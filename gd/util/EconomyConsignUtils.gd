# 经营支柱 3b: 商队寄售
#
# 托野外碰到的商队把背包里的货捎到他们的目的地城卖，商队抽三成。
# 结算走原版同一个计价函数，并把这批货写进该城货架库存（不能绕过原版压价规则）。
#
# 数据都放 WSData.economy_data（已随存档整体存取），默认值在这里懒初始化，不改 WSData.gd。
# 计时只用 WSData.system_counter；钱只走 WSData.get_player_money() / WSData.update_money()。
#
# 规则：
#   - 每支商队只托一批：记录里已经有这支队的（不管结没结算），就不再给托
#   - 勒索过的商队不给托：标记和原版同一个（team json 的 event_was_extorted_by_player）
#   - 货离手不能反悔：托出去就扣背包，没有取消入口，要等到 arrive_day
#   - 结算：按目的地城当日卖价（原版计价函数）算整单，商队抽三成，玩家拿七成；
#     这批货同时写进该城货架库存，下次别人去卖同样的货就被压价
class_name EconomyConsignUtils
extends RefCounted


const DATA_KEY_CONSIGNMENTS: String = "consignments"
# 结算日：0 = 还没结算。结算过的记录留着（给账/排查看），超过上限就丢最早的
const FIELD_SETTLED_DAY: String = "settled_day"
const FIELD_LOST: String = "lost"   # 商队半路被打掉，这批货丢了

# 每支商队最多捎几件
const MAX_UNITS_PER_CONVOY: int = 10
# 商队抽成
const CUT_RATIO: float = 0.3

# 到达日估算：直线距离 × 绕路系数 ÷ 商队速度 ÷ 一天的秒数（向上取整，至少 1 天）
const ESTIMATE_PATH_FACTOR: float = 1.3
# 拿不到商队速度（没有队伍节点、没有目的地坐标）时按固定天数估
const FALLBACK_TRAVEL_DAYS: int = 3
# 结算过的记录最多留多少条（没结算的永远留着）
const MAX_SETTLED_RECORDS: int = 50

# 对话里最近一次托货的结果。str_from_func 不能带参数，选完以后那行字靠它取
static var _last_result: Dictionary = {}


# ------------------------------------------------------------------ 存档数据

static func _get_economy_data() -> Dictionary:
    var _data: Dictionary = WSData.economy_data
    if not (_data.get(DATA_KEY_CONSIGNMENTS) is Array):
        _data[DATA_KEY_CONSIGNMENTS] = []
    return _data


static func _get_list() -> Array:
    return _get_economy_data()[DATA_KEY_CONSIGNMENTS]


# 还没结算的寄售（给追踪面板和测试看）
static func get_consignment_list() -> Array:
    var _result: Array = []
    for _record in _get_list():
        if not (_record is Dictionary):
            continue
        if int(_record.get(FIELD_SETTLED_DAY, 0)) != 0:
            continue
        _result.append(_record.duplicate(true))
    return _result


# 这支队托过了吗（结算过的也算，一支商队一辈子只托一批）
static func _has_consigned(_team_uid: String) -> bool:
    if StringUtils.is_empty(_team_uid):
        return true
    for _record in _get_list():
        if not (_record is Dictionary):
            continue
        if str(_record.get("team_uid", "")) == _team_uid:
            return true
    return false


# ------------------------------------------------------------------ 对话上下文

# 队伍 json：有队伍节点就取节点的（和原版同一个字典），没有就退回存档里的队伍数据。
# 退回是为了在无场景的测试里也能跑，不改变正常游戏里的取法。
static func _get_team_json(_team_uid: String) -> Dictionary:
    var _node = WSData.get_team_node(_team_uid)
    if _node != null and is_instance_valid(_node):
        var _json = _node.get_json()
        if _json is Dictionary:
            return _json
    var _saved = WSData.other_team_data.get(_team_uid)
    if _saved is Dictionary:
        return _saved
    return {}


# 这次对话的商队：uid、目的地城、勒索标记。拿不到就 ok=false
static func _get_convoy_context() -> Dictionary:
    var _info: Dictionary = GlobalTempData.b_team_dialogue_info
    if _info.is_empty():
        return {"ok": false, "reason": "no_dialogue"}
    var _team_uid: String = str(_info.get("uid", ""))
    if StringUtils.is_empty(_team_uid):
        return {"ok": false, "reason": "no_convoy"}

    var _json: Dictionary = _get_team_json(_team_uid)
    if _json.is_empty():
        return {"ok": false, "reason": "no_convoy"}

    if int(_json.get("team_role", -1)) != int(MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY):
        return {"ok": false, "reason": "not_convoy"}

    # 目的地：商队这次要去的城。取不到就没有城可送，不给托
    var _location_code: String = str(_json.get("target_location_code", ""))
    if StringUtils.is_empty(_location_code):
        _location_code = str(_info.get("target_location_code", ""))
    if StringUtils.is_empty(_location_code):
        return {"ok": false, "reason": "no_destination"}

    return {
        "ok": true,
        "reason": "",
        "team_uid": _team_uid,
        "team_node": WSData.get_team_node(_team_uid),
        "location_code": _location_code,
        "was_extorted": bool(_json.get(MWTeamConstants.TEAM_EVENT_LOG_FIELD_ENUM.WAS_EXTORTED_BY_PLAYER, false)),
    }


# 目的地得有杂货铺，否则没地方卖
static func _can_sell_at(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    if WSLocationData.get_city_data(_location_code).is_empty():
        return false
    return WSLocationData.get_button_type_list(_location_code).has(
        LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY
    )


# 背包里最值钱的那种货：要捎走的件数（上限 10）× 原价，挑最高的
static func _pick_goods() -> Dictionary:
    var _best: Dictionary = {}
    var _best_value: int = - 1
    for _goods_simple_json in WSData.get_player_goods():
        if not (_goods_simple_json is Dictionary):
            continue
        var _item = _goods_simple_json.get("item", {})
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        if StringUtils.is_empty(_uid) or not GoodsUtils.is_commodity(_uid):
            continue
        var _count: int = int(_goods_simple_json.get("count", 0))
        if _count <= 0:
            continue
        var _ship_count: int = mini(_count, MAX_UNITS_PER_CONVOY)
        var _value: int = _ship_count * EconomyPriceUtils.get_goods_base_price(_uid)
        if _value > _best_value:
            _best_value = _value
            _best = {"commodity_uid": _uid, "count": _ship_count}
    return _best


# 商队从这儿走到目的地大概几天。拿不到速度或坐标就按固定 3 天
static func _estimate_travel_days(_team_node, _location_code: String) -> int:
    if _team_node == null or not is_instance_valid(_team_node):
        return FALLBACK_TRAVEL_DAYS
    var _speed: float = 0.0
    if _team_node.team_info != null:
        _speed = float(_team_node.team_info.get_speed())
    if _speed <= 0.0:
        return FALLBACK_TRAVEL_DAYS
    var _location_node = LocationUtils.get_location_node(_location_code)
    if _location_node == null or not is_instance_valid(_location_node):
        return FALLBACK_TRAVEL_DAYS

    var _distance: float = _team_node.global_position.distance_to(_location_node.global_position)
    var _seconds: float = _distance * ESTIMATE_PATH_FACTOR / _speed
    return maxi(1, ceili(_seconds / float(MWConfig.ONE_DAY_SECONDS)))


# ------------------------------------------------------------------ 预览（选项文字用）

# 现在能不能托：能托就带上件数、货名、目的地、约几天。不能托带原因。
static func get_consign_preview() -> Dictionary:
    var _context: Dictionary = _get_convoy_context()
    if not bool(_context.get("ok", false)):
        return _context

    var _team_uid: String = str(_context.get("team_uid", ""))
    if _has_consigned(_team_uid):
        return {"ok": false, "reason": "already_consigned"}
    if bool(_context.get("was_extorted", false)):
        return {"ok": false, "reason": "was_extorted"}

    var _location_code: String = str(_context.get("location_code", ""))
    if not _can_sell_at(_location_code):
        return {"ok": false, "reason": "no_grocery"}

    var _pick: Dictionary = _pick_goods()
    if _pick.is_empty():
        return {"ok": false, "reason": "no_goods"}

    var _days: int = _estimate_travel_days(_context.get("team_node", null), _location_code)
    return {
        "ok": true,
        "reason": "",
        "team_uid": _team_uid,
        "count": int(_pick["count"]),
        "commodity_uid": str(_pick["commodity_uid"]),
        "commodity_name": EconomyPriceUtils.get_goods_name(str(_pick["commodity_uid"])),
        "location_code": _location_code,
        "location_name": WSLocationData.get_location_name(_location_code),
        "days": _days,
        "arrive_day": int(WSData.get_system_counter()) + _days,
    }


# 经营支柱 M4 v3: 目的城寄售抽成率按原版城镇关系档位浮动（默认关系 0 为 0.30，与 CUT_RATIO 一致）
static func get_cut_ratio(_location_code: String) -> float:
    return EconomyTrade2Utils.get_consign_cut_ratio(_location_code)


# 对话选项上的字：孩子点之前就知道要交什么、去哪儿、等多久、被抽多少
static func get_option_text() -> String:
    var _preview: Dictionary = get_consign_preview()
    if not bool(_preview.get("ok", false)):
        return ""
    var _loc: String = str(_preview["location_code"])
    var _cut_ratio: float = get_cut_ratio(_loc)
    if is_equal_approx(_cut_ratio, CUT_RATIO):
        return StringUtils.replace(EconomyTextConstants.CONSIGN_DETAIL, [
            int(_preview["count"]),
            str(_preview["commodity_name"]),
            str(_preview["location_name"]),
            int(_preview["days"]),
        ])
    var _pct: int = int(round(_cut_ratio * 100.0))
    return "捎 %d 件%s，到%s约 %d 天，抽 %d%%" % [
        int(_preview["count"]),
        str(_preview["commodity_name"]),
        str(_preview["location_name"]),
        int(_preview["days"]),
        _pct,
    ]


# 选项显示条件：不能托就不显示这条
static func can_consign_from_dialogue() -> bool:
    return bool(get_consign_preview().get("ok", false))


# 选完以后那一行字
static func get_result_text() -> String:
    if not bool(_last_result.get("ok", false)):
        return ""
    return StringUtils.replace(EconomyTextConstants.CONSIGN_DONE, [
        int(_last_result.get("count", 0)),
        str(_last_result.get("commodity_name", "")),
        str(_last_result.get("location_name", "")),
        int(_last_result.get("days", 0)),
    ])


# ------------------------------------------------------------------ 托货

# 对话里「托你们捎点货」调这个。自己从对话上下文取商队信息（目的地城、预计到达日）。
# 成功返回 {"ok": true, "count": int, "location_code": String, "arrive_day": int, "cut": int}
# 失败返回 {"ok": false, "reason": String}
# 注意 cut：托货那天还没卖，抽成要到结算日才知道，所以这里给 0，结算时写进记录。
static func consign_from_dialogue() -> Dictionary:
    var _preview: Dictionary = get_consign_preview()
    if not bool(_preview.get("ok", false)):
        _last_result = {"ok": false, "reason": str(_preview.get("reason", ""))}
        return _last_result

    var _commodity_uid: String = str(_preview["commodity_uid"])
    var _count: int = int(_preview["count"])

    # 货从背包里真扣掉（货离手不能反悔）
    var _goods_list: Array = WSData.get_player_goods()
    GoodsUtils.subtract_goods_by_uid(_goods_list, _commodity_uid, _count)
    # 经营支柱 3a: 托运走的货离开背包，买入均价只算还在手里的那些件
    EconomyIntelUtils.record_leave(_commodity_uid, _count)
    WSData.save_my_goods(_goods_list)

    var _record: Dictionary = {
        "id": str(_preview["team_uid"]) + "_" + str(int(WSData.get_system_counter())),
        "team_uid": str(_preview["team_uid"]),
        "location_code": str(_preview["location_code"]),
        "commodity_uid": _commodity_uid,
        "count": _count,
        "start_day": int(WSData.get_system_counter()),
        "arrive_day": int(_preview["arrive_day"]),
        "cut": 0,
        FIELD_SETTLED_DAY: 0,
    }
    _get_list().append(_record)
    # 追踪面板靠版本号刷新：托完货当天就要多出寄售那一行，不能等跨天
    EconomyTrackUtils.notify_changed()

    _last_result = {
        "ok": true,
        "count": _count,
        "location_code": str(_record["location_code"]),
        "arrive_day": int(_record["arrive_day"]),
        "cut": int(_record["cut"]),
        "commodity_uid": _commodity_uid,
        "commodity_name": str(_preview["commodity_name"]),
        "location_name": str(_preview["location_name"]),
        "days": int(_preview["days"]),
    }
    return _last_result


# ------------------------------------------------------------------ 每日结算

# 每日链调一次：到期的寄售按当日价结算，写该城货架库存，发消息。
# 第四阶段隔离：绑定实车（physical_bound = true）的新单严禁按日历自动结算，只走物理到站或确认损毁！
static func on_day_pass() -> void:
    var _list: Array = _get_list()
    if _list.is_empty():
        return

    var _today: int = int(WSData.get_system_counter())
    for _record in _list:
        if not (_record is Dictionary):
            continue
        if int(_record.get(FIELD_SETTLED_DAY, 0)) != 0:
            continue
        if bool(_record.get("physical_bound", false)):
            continue
        if _today < int(_record.get("arrive_day", 0)):
            continue
        if bool(_record.get(FIELD_LOST, false)):
            _settle_lost(_record)
            _record[FIELD_SETTLED_DAY] = _today
            continue
        if _settle(_record):
            _record[FIELD_SETTLED_DAY] = _today

    _prune_settled_records(_list)


# 第四阶段：登记绑定物理实车的寄售单（脱离日期结算，仅由物理到站/被劫结清）
static func register_physical_consign(
    _team_uid: String, _location_code: String, _commodity_uid: String, _count: int, _arrive_day: int
) -> Dictionary:
    if _team_uid == "" or _location_code == "" or _commodity_uid == "" or _count <= 0:
        return {"ok": false, "reason": "invalid_params"}
    var _rec: Dictionary = {
        "id": CommonUtils.generate_uuid("econ_consign_phys_"),
        "team_uid": _team_uid,
        "location_code": _location_code,
        "commodity_uid": _commodity_uid,
        "count": _count,
        "arrive_day": _arrive_day,
        "physical_bound": true,
        FIELD_LOST: false,
        FIELD_SETTLED_DAY: 0,
    }
    _get_list().append(_rec)
    return {"ok": true, "record": _rec}


# 物理实车到站交割寄售单（严格幂等：重复到站或退场不二次发钱）
static func settle_physical_consign_arrival(_team_uid: String, _location_code: String) -> Dictionary:
    if _team_uid == "":
        return {"ok": false, "settled_count": 0}
    var _today: int = maxi(int(WSData.get_system_counter()), 1)
    var _settled: int = 0
    for _record in _get_list():
        if not (_record is Dictionary):
            continue
        if not bool(_record.get("physical_bound", false)):
            continue
        if int(_record.get(FIELD_SETTLED_DAY, 0)) != 0:
            continue
        if str(_record.get("team_uid", "")) != _team_uid:
            continue
        if _location_code != "" and str(_record.get("location_code", "")) != _location_code:
            continue
        if bool(_record.get(FIELD_LOST, false)):
            _settle_lost(_record)
            _record[FIELD_SETTLED_DAY] = _today
            _settled += 1
        elif _settle(_record):
            _record[FIELD_SETTLED_DAY] = _today
            _settled += 1
    return {"ok": true, "settled_count": _settled}


# 物理实车半路被劫：立即可核销失货（不再等到期日，也不重复发钱）
static func settle_physical_consign_lost(_team_uid: String) -> Dictionary:
    if _team_uid == "":
        return {"ok": false, "lost_count": 0}
    var _today: int = maxi(int(WSData.get_system_counter()), 1)
    var _lost: int = 0
    for _record in _get_list():
        if not (_record is Dictionary):
            continue
        if not bool(_record.get("physical_bound", false)):
            continue
        if int(_record.get(FIELD_SETTLED_DAY, 0)) != 0:
            continue
        if str(_record.get("team_uid", "")) != _team_uid:
            continue
        _record[FIELD_LOST] = true
        _settle_lost(_record)
        _record[FIELD_SETTLED_DAY] = _today
        _lost += 1
    return {"ok": true, "lost_count": _lost}


# 商队被打掉了：托给它的货丢了。不给钱、不写货架，只发一条消息。
# （正常到站的商队做完买卖也会从队伍表里消失，所以不能靠「队伍还在不在」判断，只能靠战斗结束时通知）
static func _settle_lost(_record: Dictionary) -> void:
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.CONSIGN_LOST, [
        int(_record.get("count", 0)),
        EconomyPriceUtils.get_goods_name(str(_record.get("commodity_uid", ""))),
        WSLocationData.get_location_name(str(_record.get("location_code", ""))),
    ])


# 战斗结束时调一次：被打败的队伍里如果有托了货的商队，它的寄售记录标成丢货
static func mark_convoy_destroyed(_team_uid_list: Array) -> void:
    if _team_uid_list.is_empty():
        return
    for _record in _get_list():
        if not (_record is Dictionary):
            continue
        if int(_record.get(FIELD_SETTLED_DAY, 0)) != 0:
            continue
        if _team_uid_list.has(str(_record.get("team_uid", ""))):
            _record[FIELD_LOST] = true
            if bool(_record.get("physical_bound", false)):
                _settle_lost(_record)
                _record[FIELD_SETTLED_DAY] = maxi(int(WSData.get_system_counter()), 1)


# 结算一批：按目的地城当日卖价算整单，抽三成，玩家拿七成，这批货写进货架。结算成功返回 true
static func _settle(_record: Dictionary) -> bool:
    var _location_code: String = str(_record.get("location_code", ""))
    var _commodity_uid: String = str(_record.get("commodity_uid", ""))
    var _count: int = int(_record.get("count", 0))
    if StringUtils.is_empty(_location_code) or StringUtils.is_empty(_commodity_uid) or _count <= 0:
        return true

    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if _city_data.is_empty():
        # 城没了（老存档里残留的已删据点）：这批货结算不了，也不给钱，记录标成已结算免得天天重试
        return true

    # 计价走原版那一份：逐件算，第 i 件按「货架上已经有这一批前面 i 件」的价格
    # （EconomyPriceUtils.get_location_price_ratio → get_location_base_ratio
    #   → GlobalTempData.compute_commodity_discount_ratio，和货架同一公式）
    var _gross: int = 0
    for _index in range(_count):
        var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_location_code, _commodity_uid, _index)
        _gross += EconomyPriceUtils.get_sell_unit_price(_commodity_uid, _ratio)

    # 这批货真的进该城货架，下次别人卖同样的货就被压价（不写就等于绕过原版压价规则）
    _add_to_shelf(_city_data, _commodity_uid, _count)

    var _cut_ratio: float = get_cut_ratio(_location_code)
    var _cut: int = int(floor(float(_gross) * _cut_ratio))
    var _gain: int = maxi(_gross - _cut, 0)
    _record["cut"] = _cut

    if _gain > 0:
        WSData.update_money(_gain)
        # 账本仍记「货摊收入」那一行：货摊没了，寄售是它换来的东西，行名不改（老存档里也有这一行）
        EconomyUtils.record_income(_gain, EconomyConstants.CATEGORY_STALL)

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.CONSIGN_SETTLE, [
        _count,
        EconomyPriceUtils.get_goods_name(_commodity_uid),
        WSLocationData.get_location_name(_location_code),
        _gross,
        _cut,
    ])
    return true


# 结算过的记录留够用就行，太多就丢最早的
static func _prune_settled_records(_list: Array) -> void:
    var _settled_count: int = 0
    for _record in _list:
        if _record is Dictionary and int(_record.get(FIELD_SETTLED_DAY, 0)) != 0:
            _settled_count += 1
    var _index: int = 0
    while _settled_count > MAX_SETTLED_RECORDS and _index < _list.size():
        if _list[_index] is Dictionary and int(_list[_index].get(FIELD_SETTLED_DAY, 0)) != 0:
            _list.remove_at(_index)
            _settled_count -= 1
            continue
        _index += 1


# 把货写进该城货架库存：同种货就加到那一格上，没有就新开一格
static func _add_to_shelf(_city_data: Dictionary, _commodity_uid: String, _count: int) -> void:
    var _shelf = _city_data.get("goods_grocery", [])
    if not (_shelf is Array):
        _shelf = []
        _city_data["goods_grocery"] = _shelf

    for _entry in _shelf:
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item", {})
        if _item is Dictionary and str(_item.get("uid", "")) == _commodity_uid:
            _entry["count"] = int(_entry.get("count", 0)) + _count
            return

    _shelf.append({"item": {"uid": _commodity_uid}, "count": _count})
