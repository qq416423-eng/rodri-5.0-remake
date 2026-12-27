# 经营支柱 M4: 行商订单（订单闭环 + 行商执照）
#
# 规则：
#   - 订单只发城市之间的单：起点是本城，货是本城特产，目的城用
#     EconomyPriceUtils.get_best_sell_location_list() 的第一条（和情报册「哪里卖更贵」同一套说法）
#   - 只挂不亏的单：目的城卖价 >= 货源城买价 × 1.1 才进候选（普通单和急单同一道门槛）；
#     候选先保本、再路程近；急单的缺货城优先取那条销路的头一条
#   - 赏金 = 预计卖得 × 15%，取整到 10、封顶 2000；押金 = 赏金两成，至少 20 德里；
#     赏金、件数、路程天数在挂单时锁定（普通单锁在卡上，急单锁在 urgent_event 里），
#     之后货架价变了也不改
#   - 交差只走原版杂货铺：货必须在目的城按原版价卖掉，卖够件数才另给赏金。
#     订单不碰背包、不碰货架、不改任何价格
#   - 接单先扣押金（记「其他支出」），过期或放弃押金不退
#   - 数据放在 WSData.economy_data，随 get_save_data() / load_save_data() 存取；
#     老存档没有这些键时读成默认值，不崩
#   - 计时只用 WSData.system_counter，不新建 Timer；钱只走 WSData.get_player_money() / update_money()
class_name EconomyOrderUtils


# ------------------------------------------------------------------ 读写存档里的数据

# 接过和已结完的订单（进行中的也在里面）
static func get_order_list() -> Array:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyOrderConstants.KEY_ORDERS) is Array):
        _data[EconomyOrderConstants.KEY_ORDERS] = []
    return _data[EconomyOrderConstants.KEY_ORDERS]


# 每座城的订单板：据点代码 → {round_day, slots}
static func get_board_dict() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyOrderConstants.KEY_BOARDS) is Dictionary):
        _data[EconomyOrderConstants.KEY_BOARDS] = {}
    return _data[EconomyOrderConstants.KEY_BOARDS]


# 行商执照：{tier, bought_day}。老存档没有就当场补一个行脚商
static func get_license() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyOrderConstants.KEY_LICENSE) is Dictionary):
        _data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 0, "bought_day": 0}
    var _license: Dictionary = _data[EconomyOrderConstants.KEY_LICENSE]
    if not _license.has("tier"):
        _license["tier"] = 0
    if not _license.has("bought_day"):
        _license["bought_day"] = 0
    return _license


static func get_license_tier() -> int:
    return clampi(_to_int(get_license().get("tier"), 0), 0, EconomyOrderConstants.LICENSE_MAX_TIER)


# 完成 / 作废张数
static func get_stats() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyOrderConstants.KEY_STATS) is Dictionary):
        _data[EconomyOrderConstants.KEY_STATS] = {"completed": 0, "failed": 0}
    var _stats: Dictionary = _data[EconomyOrderConstants.KEY_STATS]
    if not _stats.has("completed"):
        _stats["completed"] = 0
    if not _stats.has("failed"):
        _stats["failed"] = 0
    return _stats


static func get_completed_count() -> int:
    return maxi(_to_int(get_stats().get("completed"), 0), 0)


static func get_failed_count() -> int:
    return maxi(_to_int(get_stats().get("failed"), 0), 0)


# 累计结算过的趟数（领小商人执照要跑满 3 趟）
static func get_trip_count() -> int:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    return maxi(_to_int(_data.get(EconomyOrderConstants.KEY_TRIP_COUNT), 0), 0)


# 一趟行商结算成功时调一次（见 EconomyTripUtils.settle_trip_if_needed）
static func on_trip_settled() -> void:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    _data[EconomyOrderConstants.KEY_TRIP_COUNT] = get_trip_count() + 1


static func get_today() -> int:
    return int(WSData.get_system_counter())


# ------------------------------------------------------------------ 订单板

# 这座城市能不能挂订单：只发城市之间的单，村庄和城堡不显示「订单」页签
static func is_order_location(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    if LocationUtils.get_location_type(_location_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
        return false
    if not LocationUtils.has_resolved_location_name(_location_code):
        return false
    return EconomyPriceUtils.has_grocery(_location_code)


# 这座城现在摆着的订单板。每城每 10 天一轮；这一轮里接走的不补，摆满 10 天才换下一轮
static func get_board(_location_code: String) -> Dictionary:
    if not is_order_location(_location_code):
        return {}
    var _boards: Dictionary = get_board_dict()
    var _board = _boards.get(_location_code)
    if _board is Dictionary and _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS) is Array:
        var _round_day: int = _to_int(_board.get(EconomyOrderConstants.BOARD_FIELD_ROUND_DAY), get_today())
        if get_today() - _round_day < EconomyOrderConstants.BOARD_REFRESH_DAYS:
            return _board
    return generate_board(_location_code)


static func get_board_slots(_location_code: String) -> Array:
    var _board: Dictionary = get_board(_location_code)
    var _slots = _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, [])
    if _slots is Array:
        return _slots
    return []


# 摆一轮新的订单（每轮两张：一张小单、一张中单，货和目的城都不同；候选不够就少摆）
static func generate_board(_location_code: String) -> Dictionary:
    if not is_order_location(_location_code):
        return {}
    var _today: int = get_today()
    var _slots: Array = _make_slots(_location_code, _today)
    var _board: Dictionary = {
        EconomyOrderConstants.BOARD_FIELD_ROUND_DAY: _today,
        EconomyOrderConstants.BOARD_FIELD_SLOTS: _slots,
    }
    get_board_dict()[_location_code] = _board
    return _board


static func _make_slots(_location_code: String, _today: int) -> Array:
    var _candidates: Array = get_candidate_list(_location_code)
    var _slots: Array = []
    if _candidates.is_empty():
        return _slots

    var _used_goods: Dictionary = {}
    var _used_dest: Dictionary = {}
    # 这一轮已经用掉的 id：两张单的（货, 城）哈希取模后可能撞在一起，
    # 而 _id_exists() 只看得见已落库的板和订单，看不见同一轮里刚做出来的另一张，得自己盯
    var _used_ids: Dictionary = {}

    # 小单：路程 <= 3 天，件数最多 6 件
    for _candidate: Dictionary in _candidates:
        if int(_candidate.get("travel_days", 0)) > EconomyOrderConstants.SMALL_MAX_TRAVEL_DAYS:
            continue
        var _goods_uid: String = str(_candidate.get("goods_uid", ""))
        var _dest_code: String = str(_candidate.get("dest_location_code", ""))
        if _used_goods.has(_goods_uid) or _used_dest.has(_dest_code):
            continue
        var _count: int = mini(
            get_count_by_base_price(_goods_uid), EconomyOrderConstants.SMALL_MAX_COUNT
        )
        var _small: Dictionary = _make_order(
            _location_code, _candidate, EconomyOrderConstants.TIER_SMALL, _count, _today, _used_ids
        )
        _slots.append(_small)
        _used_ids[str(_small.get(EconomyOrderConstants.FIELD_ID, ""))] = true
        _used_goods[_goods_uid] = true
        _used_dest[_dest_code] = true
        break

    # 中单：路程 >= 2 天，件数按底价分档（3~10 件）
    for _candidate: Dictionary in _candidates:
        if int(_candidate.get("travel_days", 0)) < EconomyOrderConstants.MID_MIN_TRAVEL_DAYS:
            continue
        var _goods_uid_mid: String = str(_candidate.get("goods_uid", ""))
        var _dest_code_mid: String = str(_candidate.get("dest_location_code", ""))
        if _used_goods.has(_goods_uid_mid) or _used_dest.has(_dest_code_mid):
            continue
        var _count_mid: int = get_count_by_base_price(_goods_uid_mid)
        var _mid: Dictionary = _make_order(
            _location_code, _candidate, EconomyOrderConstants.TIER_MID, _count_mid, _today, _used_ids
        )
        _slots.append(_mid)
        _used_ids[str(_mid.get(EconomyOrderConstants.FIELD_ID, ""))] = true
        _used_goods[_goods_uid_mid] = true
        _used_dest[_dest_code_mid] = true
        break

    return _slots


# 这座城能挂单的候选：{goods_uid, dest_location_code, travel_days, buy_price, sell_price}。
# 货 = 本城特产（去掉情报册不看的那两种、底价 <= 0 的）；
# 目的城 = get_best_sell_location_list() 的第一条（只推城市、只推有真价格的城、卖价要比本城高出一截）；
# 还要过保本门槛：目的城卖价 >= 货源城买价 × 1.1，会让玩家亏钱的货根本不进候选。
# 排序：先保本（现在候选都保本，这一项留着是为了将来放宽时顺序不乱），再路程从近到远。
static func get_candidate_list(_location_code: String) -> Array:
    var _result: Array = []
    if not is_order_location(_location_code):
        return _result

    var _from_point: Vector2 = GlobalLocationData.get_location_point(_location_code)
    for _goods_uid: String in EconomyPriceUtils.get_local_specialty_uid_list(_location_code):
        if EconomyIntelConstants.INTEL_EXCLUDED_GOODS_UID_LIST.has(_goods_uid):
            continue
        if EconomyPriceUtils.get_goods_base_price(_goods_uid) <= 0:
            continue
        var _dest_list: Array = EconomyPriceUtils.get_best_sell_location_list(_location_code, _goods_uid, 1)
        if _dest_list.is_empty():
            continue
        var _dest_code: String = str(_dest_list[0].get("location_code", ""))
        if _dest_code == "" or _dest_code == _location_code:
            continue
        if not is_order_profitable(_location_code, _goods_uid, _dest_code):
            continue
        var _to_point: Vector2 = GlobalLocationData.get_location_point(_dest_code)
        _result.append({
            "goods_uid": _goods_uid,
            "dest_location_code": _dest_code,
            "travel_days": EconomyTrackUtils.estimate_travel_days(_from_point, _to_point),
            "buy_price": get_buy_unit_price(_location_code, _goods_uid),
            "sell_price": get_sell_unit_price(_dest_code, _goods_uid),
        })

    # 先保本、再路程近：亏的单一张都不留，剩下的按路程从近到远，孩子第一张单就能跑完
    _result.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        var _a_ok: bool = is_order_profitable(
            _location_code, str(_a.get("goods_uid", "")), str(_a.get("dest_location_code", "")))
        var _b_ok: bool = is_order_profitable(
            _location_code, str(_b.get("goods_uid", "")), str(_b.get("dest_location_code", "")))
        if _a_ok != _b_ok:
            return _a_ok
        return int(_a.get("travel_days", 0)) < int(_b.get("travel_days", 0))
    )
    return _result


# 这趟买卖本身不亏：目的城卖一件的价 >= 货源城买一件的价（用户拍板的保本门槛）。
# 买价用杂货铺里显示的那个数（原价 × 货源城比例），卖价用原版卖一件的算法
# （原价 × 0.7 × (1 + 交易等级) × 目的城比例），只读价格，不写价格。
# 整数比较，不靠浮点等号。
static func is_order_profitable(_from_code: String, _goods_uid: String, _to_code: String) -> bool:
    if _from_code == "" or _goods_uid == "" or _to_code == "":
        return false
    var _buy: int = get_buy_unit_price(_from_code, _goods_uid)
    var _sell: int = get_sell_unit_price(_to_code, _goods_uid)
    return _sell * EconomyOrderConstants.PROFIT_MIN_DIVISOR >= _buy * EconomyOrderConstants.PROFIT_MIN_MULTIPLIER


# 在某个据点买一件的价（和杂货铺里显示的一致，不含临时修正之外的任何加成）
static func get_buy_unit_price(_location_code: String, _goods_uid: String) -> int:
    return EconomyPriceUtils.get_buy_unit_price(
        _goods_uid, EconomyPriceUtils.get_location_price_ratio(_location_code, _goods_uid, 0))


# 在某个据点卖一件的价（和杂货铺左边「卖一件」的数字一致）
static func get_sell_unit_price(_location_code: String, _goods_uid: String) -> int:
    return EconomyPriceUtils.get_sell_unit_price(
        _goods_uid, EconomyPriceUtils.get_location_price_ratio(_location_code, _goods_uid, 0))


# 件数按底价分档：底价 >= 1000 → 3 件；400~999 → 5 件；< 400 → 10 件
static func get_count_by_base_price(_goods_uid: String) -> int:
    var _price: int = EconomyPriceUtils.get_goods_base_price(_goods_uid)
    for _step: Dictionary in EconomyOrderConstants.COUNT_BASE_PRICE_STEP_LIST:
        if _price >= int(_step.get("min_price", 0)):
            return int(_step.get("count", 10))
    return 10


static func _make_order(
    _board_location_code: String, _candidate: Dictionary, _tier: String, _count: int, _today: int,
    _taken_ids: Dictionary = {}
) -> Dictionary:
    var _goods_uid: String = str(_candidate.get("goods_uid", ""))
    var _dest_code: String = str(_candidate.get("dest_location_code", ""))
    var _travel_days: int = maxi(int(_candidate.get("travel_days", 1)), 1)
    var _expected: int = get_expected_sell_total(_goods_uid, _dest_code, _count)
    var _reward: int = make_reward(_expected)
    return {
        EconomyOrderConstants.FIELD_ID: _make_order_id(
            _board_location_code, _goods_uid, _dest_code, _today, _taken_ids
        ),
        EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE: _board_location_code,
        EconomyOrderConstants.FIELD_GOODS_UID: _goods_uid,
        EconomyOrderConstants.FIELD_DEST_LOCATION_CODE: _dest_code,
        EconomyOrderConstants.FIELD_COUNT: _count,
        EconomyOrderConstants.FIELD_SOLD: 0,
        EconomyOrderConstants.FIELD_REWARD: _reward,
        EconomyOrderConstants.FIELD_DEPOSIT: make_deposit(_reward),
        EconomyOrderConstants.FIELD_TIER: _tier,
        # 期限按天数锁在卡上，接单那天起算（见 accept_order）
        EconomyOrderConstants.FIELD_DUE_DAYS: make_due_days(_travel_days),
        EconomyOrderConstants.FIELD_TRAVEL_DAYS: _travel_days,
    }


# ------------------------------------------------------------------ 赏金、押金、期限

# 预计卖得：按目的城的卖价逐件算（和杂货铺里卖一件的算法一致，只读价格，不写价格）
static func get_expected_sell_total(_goods_uid: String, _dest_location_code: String, _count: int) -> int:
    var _total: int = 0
    for _index in range(maxi(_count, 0)):
        _total += EconomyPriceUtils.get_sell_unit_price(
            _goods_uid,
            EconomyPriceUtils.get_location_price_ratio(_dest_location_code, _goods_uid, _index)
        )
    return _total


# 赏金 = 预计卖得 × 15%，取整到 10，封顶 2000
static func make_reward(_expected_sell_total: int) -> int:
    var _raw: float = float(maxi(_expected_sell_total, 0)) * EconomyOrderConstants.REWARD_RATIO
    var _rounded: int = roundi(_raw / float(EconomyOrderConstants.REWARD_ROUND_TO)) * EconomyOrderConstants.REWARD_ROUND_TO
    return clampi(_rounded, 0, EconomyOrderConstants.REWARD_CAP)


# 押金 = 赏金两成，至少 20 德里
static func make_deposit(_reward: int) -> int:
    return maxi(roundi(float(maxi(_reward, 0)) * EconomyOrderConstants.DEPOSIT_RATIO), EconomyOrderConstants.DEPOSIT_MIN)


# 期限天数 = 路程 × 2 + 8，夹在 12~30 天
static func make_due_days(_travel_days: int) -> int:
    var _days: int = maxi(_travel_days, 1) * EconomyOrderConstants.DUE_DAYS_PER_TRAVEL_DAY \
        + EconomyOrderConstants.DUE_DAYS_BASE
    return clampi(_days, EconomyOrderConstants.DUE_DAYS_MIN, EconomyOrderConstants.DUE_DAYS_MAX)


# ------------------------------------------------------------------ 接单、放弃

static func get_order_by_id(_order_id: String) -> Dictionary:
    for _order: Dictionary in get_order_list():
        if str(_order.get(EconomyOrderConstants.FIELD_ID, "")) == _order_id:
            return _order
    return {}


static func get_order_by_track_id(_track_id: String) -> Dictionary:
    if _track_id == "":
        return {}
    for _order: Dictionary in get_order_list():
        if str(_order.get(EconomyOrderConstants.FIELD_TRACK_ID, "")) == _track_id:
            return _order
    return {}


static func get_active_orders() -> Array:
    var _result: Array = []
    for _order: Dictionary in get_order_list():
        if str(_order.get(EconomyOrderConstants.FIELD_STATUS, "")) == EconomyOrderConstants.STATUS_ACTIVE:
            _result.append(_order)
    return _result


static func get_active_order_count() -> int:
    return get_active_orders().size()


# 执照档位 → 同时能接几张
static func get_max_active_count() -> int:
    return int(EconomyOrderConstants.LICENSE_MAX_ACTIVE.get(get_license_tier(), 0))


# 这张卡现在能不能接：返回空串表示能接，否则是不能接的原因（license / relation / full / money）
static func get_accept_block_reason(_order: Dictionary, _board_location_code: String = "") -> String:
    var _tier: String = str(_order.get(EconomyOrderConstants.FIELD_TIER, ""))
    if not is_tier_allowed(_tier):
        return "license"
    if _tier == EconomyOrderConstants.TIER_MID or _tier == EconomyOrderConstants.TIER_URGENT:
        var _loc: String = _board_location_code if not StringUtils.is_empty(_board_location_code) \
            else str(_order.get(EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE, ""))
        if not StringUtils.is_empty(_loc) and not EconomyTrade2Utils.is_high_order_allowed(_loc):
            return "relation"
    if get_active_order_count() >= get_max_active_count():
        return "full"
    if WSData.get_player_money() < int(_order.get(EconomyOrderConstants.FIELD_DEPOSIT, 0)):
        return "money"
    return ""


# 接单：扣押金 → 记「其他支出」→ 加一条追踪目标 → 从板上拿下 → 记消息
static func accept_order(_board_location_code: String, _order_id: String) -> Dictionary:
    var _board: Dictionary = get_board(_board_location_code)
    var _slots = _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, [])
    if not (_slots is Array):
        return {"ok": false, "reason": "not_found", "order": {}}

    var _index: int = -1
    for _i in range(_slots.size()):
        if str(_slots[_i].get(EconomyOrderConstants.FIELD_ID, "")) == _order_id:
            _index = _i
            break
    if _index >= 0:
        return _accept_order_dict(_board_location_code, _slots[_index], false, _index)

    # 急单不在板上的 slots 里（它是单独一场事件，不占每城那两张的位置），id 对得上才接
    var _urgent: Dictionary = get_urgent_order(_board_location_code)
    if _urgent.is_empty() or str(_urgent.get(EconomyOrderConstants.FIELD_ID, "")) != _order_id:
        return {"ok": false, "reason": "not_found", "order": {}}
    return _accept_order_dict(_board_location_code, _urgent, true)


# 真正接单那一段：普通单和急单走同一套（扣押金、记「其他支出」、加追踪目标、发消息），
# 差别只在接完之后从哪里拿下来：普通单从板的 slots 里删掉，急单把整场事件撤掉
static func _accept_order_dict(
    _board_location_code: String, _slot: Dictionary, _is_urgent: bool, _slot_index: int = -1
) -> Dictionary:
    var _block: String = get_accept_block_reason(_slot, _board_location_code)
    if _block != "":
        return {"ok": false, "reason": _block, "order": _slot}

    var _deposit: int = maxi(int(_slot.get(EconomyOrderConstants.FIELD_DEPOSIT, 0)), 0)
    if not WSData.update_money( - _deposit):
        return {"ok": false, "reason": "money", "order": _slot}
    EconomyUtils.record_spend(_deposit, EconomyConstants.CATEGORY_OTHER_SPEND)

    var _today: int = get_today()
    var _order: Dictionary = _slot.duplicate(true)
    _order[EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE] = _board_location_code
    _order[EconomyOrderConstants.FIELD_SOLD] = 0
    _order[EconomyOrderConstants.FIELD_STATUS] = EconomyOrderConstants.STATUS_ACTIVE
    _order[EconomyOrderConstants.FIELD_ACCEPTED_DAY] = _today
    _order[EconomyOrderConstants.FIELD_DUE_DAY] = _today + int(
        _slot.get(EconomyOrderConstants.FIELD_DUE_DAYS, EconomyOrderConstants.DUE_DAYS_MIN)
    )
    _order[EconomyOrderConstants.FIELD_DONE_DAY] = 0

    _order[EconomyOrderConstants.FIELD_TRACK_ID] = EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_ORDER,
        EconomyTrackConstants.FIELD_TITLE: get_track_title(_order),
        EconomyTrackConstants.FIELD_LOCATION_CODE: str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, "")),
        EconomyTrackConstants.FIELD_DUE_DAY: int(_order.get(EconomyOrderConstants.FIELD_DUE_DAY, -1)),
        EconomyTrackConstants.FIELD_DETAIL: get_track_detail(_order),
    })

    if _is_urgent:
        clear_urgent_event()
    elif _slot_index >= 0:
        var _board_slots: Array = get_board_slots(_board_location_code)
        if _slot_index < _board_slots.size() \
            and str(_board_slots[_slot_index].get(EconomyOrderConstants.FIELD_ID, "")) == str(_slot.get(EconomyOrderConstants.FIELD_ID, "")):
            _board_slots.remove_at(_slot_index)
    get_order_list().append(_order)

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_ACCEPTED, [
        int(_order.get(EconomyOrderConstants.FIELD_COUNT, 0)),
        EconomyPriceUtils.get_goods_name(str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))),
        LocationUtils.get_location_name_by_location_code(str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))),
        _deposit,
    ])
    return {"ok": true, "reason": "", "order": _order}


# 放弃订单：押金不退，追踪目标消失，扣原版城镇关系与声望
static func abandon_order(_order_id: String) -> Dictionary:
    var _order: Dictionary = get_order_by_id(_order_id)
    if _order.is_empty():
        return {"ok": false, "reason": "not_found"}
    if str(_order.get(EconomyOrderConstants.FIELD_STATUS, "")) != EconomyOrderConstants.STATUS_ACTIVE:
        return {"ok": false, "reason": "not_active"}

    _order[EconomyOrderConstants.FIELD_STATUS] = EconomyOrderConstants.STATUS_ABANDONED
    _drop_track(_order)
    get_stats()["failed"] = get_failed_count() + 1
    _prune_history()
    EconomyTrade2Utils.on_order_failed(str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, "")))

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_ABANDONED, [
        int(_order.get(EconomyOrderConstants.FIELD_COUNT, 0)),
        EconomyPriceUtils.get_goods_name(str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))),
        LocationUtils.get_location_name_by_location_code(str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))),
        int(_order.get(EconomyOrderConstants.FIELD_DEPOSIT, 0)),
    ])
    return {"ok": true, "reason": ""}


# ------------------------------------------------------------------ 执照

static func get_license_name(_tier: int) -> String:
    match _tier:
        EconomyOrderConstants.LICENSE_SMALL:
            return EconomyOrderTextConstants.LICENSE_NAME_SMALL
        EconomyOrderConstants.LICENSE_CARAVAN:
            return EconomyOrderTextConstants.LICENSE_NAME_CARAVAN
    return EconomyOrderTextConstants.LICENSE_NAME_FOOT


# 下一档是几档；已经是最高档时返回 -1
static func get_next_license_tier() -> int:
    var _tier: int = get_license_tier()
    if _tier >= EconomyOrderConstants.LICENSE_MAX_TIER:
        return -1
    return _tier + 1


# 升到下一档要满足的条件：[{text, ok}]。已经是最高档时返回空数组
static func get_license_condition_list() -> Array:
    var _result: Array = []
    var _next: int = get_next_license_tier()
    if _next < 0:
        return _result

    if _next == EconomyOrderConstants.LICENSE_SMALL:
        var _trips: int = get_trip_count()
        var _need_trips: int = EconomyOrderConstants.LICENSE_SMALL_TRIP_REQUIRED
        _result.append({
            "text": EconomyOrderTextConstants.LICENSE_ROW_TRIP.format([_trips, _need_trips]),
            "ok": _trips >= _need_trips,
        })
        var _fee: int = EconomyOrderConstants.LICENSE_SMALL_FEE
        _result.append({
            "text": EconomyOrderTextConstants.LICENSE_ROW_FEE.format([_fee]),
            "ok": WSData.get_player_money() >= _fee,
        })
        return _result

    var _done: int = get_completed_count()
    var _need_done: int = EconomyOrderConstants.LICENSE_CARAVAN_ORDER_REQUIRED
    _result.append({
        "text": EconomyOrderTextConstants.LICENSE_ROW_ORDER.format([_done, _need_done]),
        "ok": _done >= _need_done,
    })
    var _fee_caravan: int = EconomyOrderConstants.LICENSE_CARAVAN_FEE
    _result.append({
        "text": EconomyOrderTextConstants.LICENSE_ROW_FEE.format([_fee_caravan]),
        "ok": WSData.get_player_money() >= _fee_caravan,
    })
    return _result


# 能不能领下一档：条件全过才算
static func can_buy_license() -> bool:
    var _conditions: Array = get_license_condition_list()
    if _conditions.is_empty():
        return false
    for _row: Dictionary in _conditions:
        if not bool(_row.get("ok", false)):
            return false
    return true


# 领执照：扣费用、记「其他支出」、升一档，屏幕中央用原版大字报一声
static func buy_license() -> Dictionary:
    var _next: int = get_next_license_tier()
    if _next < 0:
        return {"ok": false, "reason": "max"}
    if not can_buy_license():
        return {"ok": false, "reason": "condition"}

    var _fee: int = EconomyOrderConstants.LICENSE_SMALL_FEE if _next == EconomyOrderConstants.LICENSE_SMALL \
        else EconomyOrderConstants.LICENSE_CARAVAN_FEE
    if not WSData.update_money( - _fee):
        return {"ok": false, "reason": "money"}
    EconomyUtils.record_spend(_fee, EconomyConstants.CATEGORY_OTHER_SPEND)

    var _license: Dictionary = get_license()
    _license["tier"] = _next
    _license["bought_day"] = get_today()

    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    GlobalMessageInterface.show_center_message(
        EconomyOrderTextConstants.LICENSE_UP_SMALL if _next == EconomyOrderConstants.LICENSE_SMALL \
        else EconomyOrderTextConstants.LICENSE_UP_CARAVAN,
        2.0
    )
    return {"ok": true, "reason": "", "tier": _next}


# ------------------------------------------------------------------ 挂点：卖货

# 杂货铺成交后调一次（GoodsExchangeInterface._record_intel_leave）。
# _before / _after 是交易前后背包件数（货 uid → 件数），_shelf_purchase 是这一笔从货架买进的
# （货 uid → {"count", "cost"}）。卖出件数按
#   max(0, 买前件数 - 买后件数 + 这一笔从货架买的件数)
# 还原：同一笔里既买又卖同一种货时，光看件数差会少算。
static func on_goods_sold(
    _location_code: String, _before: Dictionary, _after: Dictionary, _shelf_purchase: Dictionary
) -> void:
    if StringUtils.is_empty(_location_code):
        return

    # 按接单顺序分摊本次成交。相同目的城、相同货物只能交一次。
    var _remaining: Dictionary = {}
    for _order: Dictionary in get_active_orders():
        var _dest_code: String = str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))
        if _dest_code != _location_code:
            continue
        var _goods_uid: String = str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))
        if not _remaining.has(_goods_uid):
            var _bought = _shelf_purchase.get(_goods_uid)
            var _added: int = _to_int(_bought.get("count"), 0) if _bought is Dictionary else 0
            _remaining[_goods_uid] = maxi(0, _to_int(_before.get(_goods_uid), 0) + _added - _to_int(_after.get(_goods_uid), 0))
        var _sold: int = _to_int(_order.get(EconomyOrderConstants.FIELD_SOLD), 0)
        var _required: int = _to_int(_order.get(EconomyOrderConstants.FIELD_COUNT), 0)
        var _credit: int = mini(_remaining[_goods_uid], _required - _sold)
        if _credit <= 0:
            continue
        _remaining[_goods_uid] -= _credit
        _order[EconomyOrderConstants.FIELD_SOLD] = _sold + _credit
        if _sold + _credit >= _required:
            _complete_order(_order)
            continue

        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_PROGRESS, [
            _to_int(_order.get(EconomyOrderConstants.FIELD_SOLD), 0),
            _to_int(_order.get(EconomyOrderConstants.FIELD_COUNT), 0),
            EconomyPriceUtils.get_goods_name(_goods_uid),
        ])


# 卖够件数：赏金和押金一起进钱包，发消息、响金币声、追踪目标标成已完成
static func _complete_order(_order: Dictionary) -> void:
    var _reward: int = maxi(_to_int(_order.get(EconomyOrderConstants.FIELD_REWARD), 0), 0)
    var _deposit: int = maxi(_to_int(_order.get(EconomyOrderConstants.FIELD_DEPOSIT), 0), 0)

    _order[EconomyOrderConstants.FIELD_STATUS] = EconomyOrderConstants.STATUS_DONE
    _order[EconomyOrderConstants.FIELD_DONE_DAY] = get_today()

    WSData.update_money(_reward + _deposit)
    EconomyUtils.record_income(_reward, EconomyConstants.CATEGORY_OTHER_INCOME)
    EconomyUtils.record_income(_deposit, EconomyConstants.CATEGORY_OTHER_INCOME)

    EconomyTrackUtils.set_status(
        str(_order.get(EconomyOrderConstants.FIELD_TRACK_ID, "")), EconomyTrackConstants.STATUS_DONE
    )
    get_stats()["completed"] = get_completed_count() + 1
    _prune_history()
    # 经营支柱 M4 v3: 完成订单增加目的城原版城镇关系（急单更多）
    EconomyTrade2Utils.on_order_completed(
        str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, "")),
        str(_order.get(EconomyOrderConstants.FIELD_TIER, "")) == EconomyOrderConstants.TIER_URGENT
    )

    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_COMPLETED, [_reward, _deposit])


# ------------------------------------------------------------------ 挂点：进城

# 玩家进据点时调一次（EconomyIntelUtils.on_player_enter_location）：到了目的城就提醒一句
static func on_player_enter_location(_location_code: String) -> void:
    if StringUtils.is_empty(_location_code):
        return
    for _order: Dictionary in get_active_orders():
        if str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, "")) != _location_code:
            continue
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_ARRIVED, [
            LocationUtils.get_location_name_by_location_code(_location_code),
            _to_int(_order.get(EconomyOrderConstants.FIELD_COUNT), 0),
            EconomyPriceUtils.get_goods_name(str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))),
            _to_int(_order.get(EconomyOrderConstants.FIELD_REWARD), 0),
        ])


# ------------------------------------------------------------------ 挂点：每天

# 每天调用一次（EconomyTrackUtils.on_day_pass 开头）：过了期限还没交差的订单作废，押金不退，扣城镇关系与声望
static func on_day_pass() -> void:
    var _today: int = get_today()
    var _failed: int = 0
    for _order: Dictionary in get_order_list():
        if str(_order.get(EconomyOrderConstants.FIELD_STATUS, "")) != EconomyOrderConstants.STATUS_ACTIVE:
            continue
        var _due_day: int = _to_int(_order.get(EconomyOrderConstants.FIELD_DUE_DAY), -1)
        if _due_day < 0 or _due_day >= _today:
            # 还没到期：详情里的天数跟着日子走，和同一行的「期限 N 天」对得上
            _refresh_track_detail(_order)
            continue

        _order[EconomyOrderConstants.FIELD_STATUS] = EconomyOrderConstants.STATUS_FAILED
        _drop_track(_order)
        _failed += 1
        EconomyTrade2Utils.on_order_failed(str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, "")))

        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_EXPIRED, [
            _to_int(_order.get(EconomyOrderConstants.FIELD_COUNT), 0),
            EconomyPriceUtils.get_goods_name(str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))),
            LocationUtils.get_location_name_by_location_code(str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))),
            _to_int(_order.get(EconomyOrderConstants.FIELD_DEPOSIT), 0),
        ])
    if _failed > 0:
        get_stats()["failed"] = get_failed_count() + _failed
        _prune_history()

    # 急单：先撤过期的牌，再按「每 10 天 35%」掷一场新的（只动订单，不动任何价格）
    refresh_urgent_event(_today)


# ------------------------------------------------------------------ 文案

# 追踪面板那一行的「做什么」：「卖 5 件盐」
static func get_track_title(_order: Dictionary) -> String:
    var _count: int = _to_int(_order.get(EconomyOrderConstants.FIELD_COUNT), 0)
    var _goods_name: String = EconomyPriceUtils.get_goods_name(
        str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))
    )
    # 急单在地图上和追踪面板里多一个「急」，一眼和普通单分得开（定稿 2.5 的「卖 5 件盐」不变）
    if str(_order.get(EconomyOrderConstants.FIELD_TIER, "")) == EconomyOrderConstants.TIER_URGENT:
        return EconomyOrderTextConstants.TRACK_TITLE_URGENT.format([_count, _goods_name])
    return EconomyOrderTextConstants.TRACK_TITLE.format([_count, _goods_name])


static func get_track_detail(_order: Dictionary) -> String:
    return EconomyOrderTextConstants.TRACK_DETAIL.format([
        EconomyPriceUtils.get_goods_name(str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))),
        _to_int(_order.get(EconomyOrderConstants.FIELD_COUNT), 0),
        LocationUtils.get_location_name_by_location_code(str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))),
        _to_int(_order.get(EconomyOrderConstants.FIELD_REWARD), 0),
        get_deadline_text(_order),
    ])


# 每天把追踪目标那一行和详情重写一遍：详情里的天数不刷就会停在接单那天
static func _refresh_track_detail(_order: Dictionary) -> void :
    var _track_id: String = str(_order.get(EconomyOrderConstants.FIELD_TRACK_ID, ""))
    if _track_id == "":
        return
    EconomyTrackUtils.update_text(_track_id, get_track_title(_order), get_track_detail(_order))

# 卡上的期限：还没接的单按「还剩几天」算（接单那天起算），接了的按到期日算
static func get_deadline_text(_order: Dictionary) -> String:
    var _days_left: int = get_days_left(_order)
    if _days_left > 0:
        return EconomyOrderTextConstants.DEADLINE_DAYS.format([_days_left])
    if _days_left == 0:
        return EconomyOrderTextConstants.DEADLINE_TODAY
    return EconomyOrderTextConstants.DEADLINE_DAYS.format([0])


static func get_days_left(_order: Dictionary) -> int:
    var _status: String = str(_order.get(EconomyOrderConstants.FIELD_STATUS, ""))
    if _status == EconomyOrderConstants.STATUS_ACTIVE:
        return _to_int(_order.get(EconomyOrderConstants.FIELD_DUE_DAY), 0) - get_today()
    # 还没接的单：期限从接单那天起算，卡上写这张单给多少天
    return _to_int(_order.get(EconomyOrderConstants.FIELD_DUE_DAYS), 0)


# ------------------------------------------------------------------ 给界面用

# 订单页上「进行中」那几张：按接单先后排
static func get_active_order_list() -> Array:
    return get_active_orders()


# 手头有没有正在跑的急单（急单 10 天最多一张，不叠）
static func has_active_urgent_order() -> bool:
    for _order: Dictionary in get_active_orders():
        if str(_order.get(EconomyOrderConstants.FIELD_TIER, "")) == EconomyOrderConstants.TIER_URGENT:
            return true
    return false


# 清空所有订单和订单板（测试用）
static func clear_all_orders() -> void:
    get_order_list().clear()
    get_board_dict().clear()
    get_license()["tier"] = 0
    get_license()["bought_day"] = 0
    get_stats()["completed"] = 0
    get_stats()["failed"] = 0
    EconomyUtils.get_economy_data()[EconomyOrderConstants.KEY_TRIP_COUNT] = 0
    clear_urgent_event()


# ------------------------------------------------------------------ 内部

# 把追踪目标标成已完成 / 已过期（订单作废时用，目标从面板和地图上消失）
static func _drop_track(_order: Dictionary) -> void:
    var _track_id: String = str(_order.get(EconomyOrderConstants.FIELD_TRACK_ID, ""))
    if _track_id == "":
        return
    EconomyTrackUtils.set_status(_track_id, EconomyTrackConstants.STATUS_EXPIRED)


# 已完成和作废的订单只留最近几条，进行中的一条不动
static func _prune_history() -> void:
    var _list: Array = get_order_list()
    var _history_count: int = 0
    for _order: Dictionary in _list:
        if str(_order.get(EconomyOrderConstants.FIELD_STATUS, "")) != EconomyOrderConstants.STATUS_ACTIVE:
            _history_count += 1
    while _history_count > EconomyOrderConstants.HISTORY_MAX:
        for _index in range(_list.size()):
            if str(_list[_index].get(EconomyOrderConstants.FIELD_STATUS, "")) != EconomyOrderConstants.STATUS_ACTIVE:
                _list.remove_at(_index)
                _history_count -= 1
                break


static func _make_order_id(
    _board_code: String, _goods_uid: String, _dest_code: String, _today: int, _taken_ids: Dictionary = {}
) -> String:
    # 两张单的（货, 城）哈希相加再取模可能撞车，撞了就在后面挂序号；
    # _taken_ids 是同一轮里刚做出来、还没落库的那几张的 id
    var _id: String = "ord_%d_%d_%d" % [
        abs(_board_code.hash()) % 10000, _today, abs(_goods_uid.hash() + _dest_code.hash()) % 10000
    ]
    var _serial: int = 1
    while _id_exists(_id) or _taken_ids.has(_id):
        _id = "ord_%d_%d_%d_%d" % [
            abs(_board_code.hash()) % 10000, _today, abs(_goods_uid.hash() + _dest_code.hash()) % 10000, _serial
        ]
        _serial += 1
    return _id


static func _id_exists(_order_id: String) -> bool:
    for _order: Dictionary in get_order_list():
        if str(_order.get(EconomyOrderConstants.FIELD_ID, "")) == _order_id:
            return true
    for _code: String in get_board_dict().keys():
        var _board = get_board_dict()[_code]
        if not (_board is Dictionary):
            continue
        var _slots = _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, [])
        if not (_slots is Array):
            continue
        for _slot: Dictionary in _slots:
            if str(_slot.get(EconomyOrderConstants.FIELD_ID, "")) == _order_id:
                return true
    return false


static func _to_int(_value, _default: int) -> int:
    if _value is int:
        return _value
    if _value is float:
        return int(_value)
    if _value is String and _value.is_valid_int():
        return int(_value)
    return _default


# ================================================================== 急单（第 4 步）
#
# 每 10 天 35% 概率出一场，全图同时最多 1 场：一座城办节庆 / 闹饥荒 / 打仗，急需某种货。
# 货源城的布告栏多一张急单卡（不占每城那两张的位置），赏金 ×1.40、期限更短；
# 10 天没接就撕牌，接了就跟普通单一样跑完。
# 硬约束：全程不调 EconomyPriceUtils.add_price_modifier，不动 EconomyConfig.DEBUG_PRICE_MODIFIER_ENABLED，
# 杂货铺里的价格数字一个不变——急单只多挂一张单，不改行情。

# 每日掷骰开关。正式玩法一直开着；EconOrderTest 里关掉，改成显式传掷骰值跑确定性用例。
# 这不是玩家界面的调试入口，只是一个测试用的静态开关（和 EconomyConfig.TRACK_DEBUG 那种不同）。
static var URGENT_AUTO_SPAWN: bool = true


# 这一场急单事件；没有就是 {}。老存档没有这个键、或字段不齐时读成「没有事件」，不崩
static func get_urgent_event() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyOrderConstants.KEY_URGENT) is Dictionary):
        _data[EconomyOrderConstants.KEY_URGENT] = {}
    var _event: Dictionary = _data[EconomyOrderConstants.KEY_URGENT]
    for _field: String in EconomyOrderConstants.URGENT_FIELD_LIST:
        if not _event.has(_field):
            return {}
    return _event


static func clear_urgent_event() -> void:
    EconomyUtils.get_economy_data()[EconomyOrderConstants.KEY_URGENT] = {}


# 由头那三个字（办节庆 / 闹饥荒 / 打仗）
static func get_urgent_kind_text(_kind: String) -> String:
    match _kind:
        EconomyOrderConstants.URGENT_KIND_FAMINE:
            return EconomyOrderTextConstants.URGENT_KIND_FAMINE
        EconomyOrderConstants.URGENT_KIND_WAR:
            return EconomyOrderTextConstants.URGENT_KIND_WAR
    return EconomyOrderTextConstants.URGENT_KIND_FESTIVAL


# 有布告栏订单页的据点（城市 + 有杂货铺 + 名字解析得出）。急单的货源城和缺货城都从这里挑
static func get_order_location_code_list() -> Array:
    var _result: Array = []
    for _location_code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if is_order_location(_location_code):
            _result.append(_location_code)
    _result.sort()
    return _result


# 这座城现在摆着的那张急单卡；没有、或卡不在本城、或已经过期，都返回 {}
static func get_urgent_order(_location_code: String) -> Dictionary:
    if not is_order_location(_location_code):
        return {}
    var _event: Dictionary = get_urgent_event()
    if _event.is_empty():
        return {}
    if str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, "")) != _location_code:
        return {}
    if get_today() >= _to_int(_event.get(EconomyOrderConstants.URGENT_FIELD_END_DAY), 0):
        return {}
    return _make_urgent_order(_event)



# 把一场事件拼成一张订单卡（不落库：id 由事件本身算出来，同样的日子、同样的货就是同一张单）。
# 赏金 / 件数 / 路程天数在挂单时就算好、落进事件里，之后货架价变了卡上的数字也不改
# （和普通单一样锁死；以前是每次刷布告栏都按当时价钱重算，10 天里赏金会飘）。
# 老存档里的事件没有这三个键：现算一遍，不崩。
static func _make_urgent_order(_event: Dictionary) -> Dictionary:
    var _goods_uid: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, ""))
    var _from_code: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, ""))
    var _to_code: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, ""))
    if _goods_uid == "" or _from_code == "" or _to_code == "":
        return {}

    var _travel_days: int = maxi(EconomyTrackUtils.estimate_travel_days(
        GlobalLocationData.get_location_point(_from_code),
        GlobalLocationData.get_location_point(_to_code)
    ), 1)
    var _count: int = get_count_by_base_price(_goods_uid)
    var _reward: int = make_urgent_reward(get_expected_sell_total(_goods_uid, _to_code, _count))
    # 挂单时锁定的三个数：事件里有就用事件里的（老存档没有这三个键时走上面现算的）
    if _event.has(EconomyOrderConstants.URGENT_FIELD_TRAVEL_DAYS):
        _travel_days = maxi(_to_int(_event.get(EconomyOrderConstants.URGENT_FIELD_TRAVEL_DAYS), _travel_days), 1)
    if _event.has(EconomyOrderConstants.URGENT_FIELD_COUNT):
        _count = maxi(_to_int(_event.get(EconomyOrderConstants.URGENT_FIELD_COUNT), _count), 1)
    if _event.has(EconomyOrderConstants.URGENT_FIELD_REWARD):
        _reward = maxi(_to_int(_event.get(EconomyOrderConstants.URGENT_FIELD_REWARD), _reward), 0)
    return {
        EconomyOrderConstants.FIELD_ID: _make_urgent_order_id(_event),
        EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE: _from_code,
        EconomyOrderConstants.FIELD_GOODS_UID: _goods_uid,
        EconomyOrderConstants.FIELD_DEST_LOCATION_CODE: _to_code,
        EconomyOrderConstants.FIELD_COUNT: _count,
        EconomyOrderConstants.FIELD_SOLD: 0,
        EconomyOrderConstants.FIELD_REWARD: _reward,
        EconomyOrderConstants.FIELD_DEPOSIT: make_deposit(_reward),
        EconomyOrderConstants.FIELD_TIER: EconomyOrderConstants.TIER_URGENT,
        EconomyOrderConstants.FIELD_DUE_DAYS: make_urgent_due_days(_travel_days),
        EconomyOrderConstants.FIELD_TRAVEL_DAYS: _travel_days,
    }


static func _make_urgent_order_id(_event: Dictionary) -> String:
    return "ord_urgent_%d_%d" % [
        _to_int(_event.get(EconomyOrderConstants.URGENT_FIELD_START_DAY), 0),
        abs(str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, "")).hash()
            + str(_event.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, "")).hash()
            + str(_event.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, "")).hash()) % 10000
    ]


# 急单赏金 = 预计卖得 × 15% × 1.40，取整到 10，封顶 3000
static func make_urgent_reward(_expected_sell_total: int) -> int:
    var _raw: float = float(maxi(_expected_sell_total, 0)) \
        * EconomyOrderConstants.REWARD_RATIO * EconomyOrderConstants.URGENT_REWARD_MULTIPLIER
    var _rounded: int = roundi(_raw / float(EconomyOrderConstants.REWARD_ROUND_TO)) \
        * EconomyOrderConstants.REWARD_ROUND_TO
    return clampi(_rounded, 0, EconomyOrderConstants.URGENT_REWARD_CAP)


# 急单期限 = 路程 × 1.5 + 3，夹在 8~20 天（比普通单紧）
static func make_urgent_due_days(_travel_days: int) -> int:
    var _days: float = float(maxi(_travel_days, 1)) * EconomyOrderConstants.URGENT_DUE_DAYS_PER_TRAVEL_DAY \
        + float(EconomyOrderConstants.URGENT_DUE_DAYS_BASE)
    return clampi(roundi(_days), EconomyOrderConstants.URGENT_DUE_DAYS_MIN, EconomyOrderConstants.URGENT_DUE_DAYS_MAX)


# 急单卡能不能接：急单只要求小商人（拿到执照就能跑，中单才要商队主）
static func is_tier_allowed(_tier: String) -> bool:
    if _tier == EconomyOrderConstants.TIER_URGENT:
        return get_license_tier() >= EconomyOrderConstants.LICENSE_SMALL
    var _allowed: Array = EconomyOrderConstants.LICENSE_ALLOWED_TIER.get(get_license_tier(), [])
    return _allowed.has(_tier)


# 卡上那个档位字：小单 / 中单 / 急单
static func get_tier_text(_tier: String) -> String:
    match _tier:
        EconomyOrderConstants.TIER_MID:
            return EconomyOrderTextConstants.TIER_MID
        EconomyOrderConstants.TIER_URGENT:
            return EconomyOrderTextConstants.TIER_URGENT
    return EconomyOrderTextConstants.TIER_SMALL


# 缺货城的候选：{from_code, to_code, goods_uid, travel_days, is_best, buy_price, sell_price}
# 货 = 货源城的本地特产（去掉情报册不看的那两种、底价 <= 0 的），
# 而且要真的卖得掉：缺货城必须出现在 get_best_sell_location_list(货源城, 货) 里
# （这个函数只推城市、只推有真价格的城、卖价必须比货源城高出一截）；
# 还要过和普通单同一道保本门槛：缺货城卖价 >= 货源城买价 × 1.1。
# is_best = 缺货城就是那条销路的头一条，和情报册「哪里卖更贵」是同一个答案。
static func get_urgent_candidate_list(_to_code: String) -> Array:
    var _result: Array = []
    if not is_order_location(_to_code):
        return _result

    var _to_point: Vector2 = GlobalLocationData.get_location_point(_to_code)
    for _from_code: String in get_order_location_code_list():
        if _from_code == _to_code:
            continue
        var _from_point: Vector2 = GlobalLocationData.get_location_point(_from_code)
        for _goods_uid: String in EconomyPriceUtils.get_local_specialty_uid_list(_from_code):
            if EconomyIntelConstants.INTEL_EXCLUDED_GOODS_UID_LIST.has(_goods_uid):
                continue
            if EconomyPriceUtils.get_goods_base_price(_goods_uid) <= 0:
                continue
            var _sell_list: Array = EconomyPriceUtils.get_best_sell_location_list(_from_code, _goods_uid, 0)
            if _sell_list.is_empty():
                continue
            var _is_target: bool = false
            for _row: Dictionary in _sell_list:
                if str(_row.get("location_code", "")) == _to_code:
                    _is_target = true
                    break
            if not _is_target:
                continue
            # 同样过保本门槛：急单也是要玩家自己先垫钱买货的，不能挂一张送一趟就亏的单
            if not is_order_profitable(_from_code, _goods_uid, _to_code):
                continue
            _result.append({
                "from_code": _from_code,
                "to_code": _to_code,
                "goods_uid": _goods_uid,
                "travel_days": EconomyTrackUtils.estimate_travel_days(_from_point, _to_point),
                "is_best": str(_sell_list[0].get("location_code", "")) == _to_code,
                "buy_price": get_buy_unit_price(_from_code, _goods_uid),
                "sell_price": get_sell_unit_price(_to_code, _goods_uid),
            })

    # 排一下，挑的时候只按序号取：近的单前面，是「头一条销路」的优先
    _result.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        if bool(_a.get("is_best", false)) != bool(_b.get("is_best", false)):
            return bool(_a.get("is_best", false))
        if int(_a.get("travel_days", 0)) != int(_b.get("travel_days", 0)):
            return int(_a.get("travel_days", 0)) < int(_b.get("travel_days", 0))
        return str(_a.get("goods_uid", "")) < str(_b.get("goods_uid", ""))
    )
    return _result


# 每日链里调一次：先撕过期的牌，再按「每 10 天 35%」掷一场新的
static func refresh_urgent_event(_today: int) -> void:
    var _event: Dictionary = get_urgent_event()
    if not _event.is_empty() and _today >= _to_int(_event.get(EconomyOrderConstants.URGENT_FIELD_END_DAY), 0):
        # 10 天没人接就撕牌（不另发消息，牌自己没了）
        clear_urgent_event()
        _event = {}
    if not _event.is_empty():
        return
    if not URGENT_AUTO_SPAWN:
        return
    maybe_spawn_urgent_event(_today, _urgent_roll(_today))


# 掷一场急单。_roll 是 0~1 的掷骰值，测试里显式传，正式玩法用 _urgent_roll() 算
static func maybe_spawn_urgent_event(_today: int, _roll: float) -> Dictionary:
    if _today <= 0:
        return {}
    if _today % EconomyOrderConstants.URGENT_INTERVAL_DAYS != 0:
        return {}
    if not get_urgent_event().is_empty():
        return {}
    # 行脚商领不到单，急单对他只是张点不动的卡：有了执照才出
    if get_license_tier() < EconomyOrderConstants.LICENSE_SMALL:
        return {}
    # 手头已经有一张急单在跑时不叠（10 天最多一张）
    if has_active_urgent_order():
        return {}
    if _roll < 0.0 or _roll >= EconomyOrderConstants.URGENT_CHANCE:
        return {}
    return _spawn_urgent_event(_today)


# 掷骰值：按日子算一个稳定的数（同一个日子每次都一样，读档不变、测试不会时好时坏）。
# 取 sha256 前 4 字节再对 1000 取模：每 1000 个日子正好 350 个命中，
# 不会有 String.hash() 那种「前缀相同、差值固定」的确定周期（以前前 560 天一次不中）。
static func _urgent_roll(_today: int) -> float:
    return float(_stable_u32("economy_urgent_%d" % _today) % 1000) / 1000.0


# 一段字 → 稳定的 32 位无符号数（sha256 前 4 字节）。同一天、同一段字每次算出来一样。
static func _stable_u32(_seed_text: String) -> int:
    return _seed_text.sha256_buffer().decode_u32(0)


# 真摆一场：挑缺货城 → 挑货 → 挑货源城 → 落库 → 发一条消息
static func _spawn_urgent_event(_today: int) -> Dictionary:
    var _plan: Dictionary = _pick_urgent_plan(_today)
    if _plan.is_empty():
        return {}

    var _to_code: String = str(_plan.get("to_code", ""))
    var _goods_uid: String = str(_plan.get("goods_uid", ""))
    var _kind: String = str(_plan.get("kind", EconomyOrderConstants.URGENT_KIND_FESTIVAL))
    var _from_code: String = str(_plan.get("from_code", ""))
    var _travel_days: int = maxi(_to_int(_plan.get("travel_days"), 1), 1)
    var _count: int = get_count_by_base_price(_goods_uid)
    var _reward: int = make_urgent_reward(get_expected_sell_total(_goods_uid, _to_code, _count))
    var _event: Dictionary = {
        EconomyOrderConstants.URGENT_FIELD_TO_CODE: _to_code,
        EconomyOrderConstants.URGENT_FIELD_FROM_CODE: _from_code,
        EconomyOrderConstants.URGENT_FIELD_GOODS_UID: _goods_uid,
        EconomyOrderConstants.URGENT_FIELD_KIND: _kind,
        EconomyOrderConstants.URGENT_FIELD_START_DAY: _today,
        EconomyOrderConstants.URGENT_FIELD_END_DAY: _today + EconomyOrderConstants.URGENT_DURATION_DAYS,
        # 挂单时锁定：赏金、件数、路程天数落进存档，10 天里货架价怎么变，卡上的数字都不动
        EconomyOrderConstants.URGENT_FIELD_REWARD: _reward,
        EconomyOrderConstants.URGENT_FIELD_COUNT: _count,
        EconomyOrderConstants.URGENT_FIELD_TRAVEL_DAYS: _travel_days,
    }
    EconomyUtils.get_economy_data()[EconomyOrderConstants.KEY_URGENT] = _event

    # 定稿 2.5：「维林多尔在办节庆，急需沙漠星辰地毯」
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_URGENT, [
        LocationUtils.get_location_name_by_location_code(_to_code),
        get_urgent_kind_text(_kind),
        EconomyPriceUtils.get_goods_name(_goods_uid),
    ])
    return _event


# 挑缺货城、货、货源城。全都按日子算，同一天结果固定。
# 缺货城优先取「头一条销路」（定稿 2.7 的原意：缺货城就是货源城那条销路的第一条）：
# 先把 9 座城都扫一遍找这种的，实在没有才退一步用「在销路里但不是第一条」的。
static func _pick_urgent_plan(_today: int) -> Dictionary:
    var _city_list: Array = get_order_location_code_list()
    if _city_list.size() < 2:
        return {}

    var _start: int = _pick_index("economy_urgent_city_%d" % _today, _city_list.size())
    var _fallback: Dictionary = {}
    for _offset in range(_city_list.size()):
        var _to_code: String = str(_city_list[(_start + _offset) % _city_list.size()])
        var _candidates: Array = get_urgent_candidate_list(_to_code)
        if _candidates.is_empty():
            continue
        var _picked: Dictionary = _pick_urgent_candidate(_candidates, _to_code, _today)
        if _picked.is_empty():
            continue
        if not bool(_picked.get("is_best", false)):
            if _fallback.is_empty():
                _fallback = _picked.duplicate(true)
                _fallback["to_code"] = _to_code
            continue
        _picked["to_code"] = _to_code
        _picked["kind"] = _pick_urgent_kind(_today)
        return _picked
    if _fallback.is_empty():
        return {}
    _fallback["kind"] = _pick_urgent_kind(_today)
    return _fallback


# 由头：办节庆 / 闹饥荒 / 打仗，按日子稳定取
static func _pick_urgent_kind(_today: int) -> String:
    return str(EconomyOrderConstants.URGENT_KIND_LIST[
        _pick_index("economy_urgent_kind_%d" % _today, EconomyOrderConstants.URGENT_KIND_LIST.size())
    ])


# 从候选里挑一条。优先级：
#   1. 缺货城真的缺这种货（特产表里是负数）且缺货城就是那条销路的头一条
#   2. 缺货城就是头一条销路（定稿 2.7 的原意）
#   3. 真的缺这种货
#   4. 剩下的任意一条
static func _pick_urgent_candidate(_candidates: Array, _to_code: String, _today: int) -> Dictionary:
    var _shortage: Array = []
    var _best: Array = []
    var _shortage_best: Array = []
    for _candidate: Dictionary in _candidates:
        var _is_shortage: bool = EconomyPriceUtils.is_local_shortage(_to_code, str(_candidate.get("goods_uid", "")))
        var _is_best: bool = bool(_candidate.get("is_best", false))
        if _is_shortage:
            _shortage.append(_candidate)
        if _is_best:
            _best.append(_candidate)
        if _is_shortage and _is_best:
            _shortage_best.append(_candidate)
    var _pool: Array = _candidates
    if not _shortage_best.is_empty():
        _pool = _shortage_best
    elif not _best.is_empty():
        _pool = _best
    elif not _shortage.is_empty():
        _pool = _shortage
    if _pool.is_empty():
        return {}
    var _index: int = _pick_index("economy_urgent_goods_%d" % _today, _pool.size())
    return (_pool[_index] as Dictionary).duplicate(true)


# 由一段字算出一个稳定的下标（同一个日子每次算出来一样，取 sha256 前 4 字节再取模）。
# 不能用 String.hash()：它只适合给字符串编个号，前缀相同时差值固定，
# 用它取模会让下标只在很窄的一段里按固定步长循环（阻断 1 就是这么来的）。
static func _pick_index(_seed_text: String, _size: int) -> int:
    if _size <= 0:
        return 0
    return _stable_u32(_seed_text) % _size
