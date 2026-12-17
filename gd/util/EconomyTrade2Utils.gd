# 经营支柱 M4 行商 2.0 剩余：货物性格、城市商誉、车队升级、路上 8 小事件与单兵成本估算
#
# 硬规则：
#   - 所有持久化数据放 WSData.economy_data（懒初始化，不改 WSData.gd，老存档零崩溃）
#   - 计时只用 WSData.system_counter，不新建 Timer，不新增自动加载
#   - 钱只走 WSData.get_player_money() / WSData.update_money()，不直接改 player_data.money
#   - 不改原版货架价格公式与买卖界面，不破坏现有任何 Econ*Test 基线
class_name EconomyTrade2Utils
extends RefCounted


# ================================================================== 1. 货物性格

# 返回商品/食物的性格键：heavy / light / perishable / contraband / normal
static func get_goods_trait(_goods_uid: String) -> String:
    if StringUtils.is_empty(_goods_uid):
        return EconomyTrade2Constants.TRAIT_NORMAL
    if EconomyTrade2Constants.CONTRABAND_UID_LIST.has(_goods_uid):
        return EconomyTrade2Constants.TRAIT_CONTRABAND

    if BSFoodData.food_list.has(_goods_uid):
        var _food: Dictionary = BSFoodData.food_list[_goods_uid]
        if int(_food.get("shelf_life", 0)) > 0:
            return EconomyTrade2Constants.TRAIT_PERISHABLE
        return EconomyTrade2Constants.TRAIT_NORMAL

    if BSCommodityData.commodity_list.has(_goods_uid):
        var _item: Dictionary = BSCommodityData.commodity_list[_goods_uid]
        var _weight: int = int(_item.get("weight", 0))
        var _price: int = int(_item.get("price", 0))
        if _weight >= EconomyTrade2Constants.HEAVY_WEIGHT_MIN:
            return EconomyTrade2Constants.TRAIT_HEAVY
        if _weight <= EconomyTrade2Constants.LIGHT_WEIGHT_MAX and _price >= EconomyTrade2Constants.LIGHT_PRICE_MIN:
            return EconomyTrade2Constants.TRAIT_LIGHT
    return EconomyTrade2Constants.TRAIT_NORMAL


static func get_trait_meta(_trait_key: String) -> Dictionary:
    return EconomyTrade2Constants.TRAIT_META.get(
        _trait_key,
        EconomyTrade2Constants.TRAIT_META[EconomyTrade2Constants.TRAIT_NORMAL]
    )


# 盘点玩家背包里各类性格的货物数量、总件数与总重量
static func get_bag_trait_summary() -> Dictionary:
    var _counts: Dictionary = {
        EconomyTrade2Constants.TRAIT_HEAVY: 0,
        EconomyTrade2Constants.TRAIT_LIGHT: 0,
        EconomyTrade2Constants.TRAIT_PERISHABLE: 0,
        EconomyTrade2Constants.TRAIT_CONTRABAND: 0,
        EconomyTrade2Constants.TRAIT_NORMAL: 0,
    }
    var _total_cargo_count: int = 0
    var _total_weight: float = 0.0

    var _my_goods = WSData.player_data.get("goods", [])
    if _my_goods is Array:
        for _entry in _my_goods:
            if not (_entry is Dictionary):
                continue
            var _item = _entry.get("item")
            if not (_item is Dictionary):
                continue
            var _uid: String = str(_item.get("uid", ""))
            var _cnt: int = int(_entry.get("count", 0))
            if _cnt <= 0 or StringUtils.is_empty(_uid):
                continue
            var _is_commodity: bool = BSCommodityData.commodity_list.has(_uid)
            var _is_food: bool = BSFoodData.food_list.has(_uid)
            var _json = GoodsUtils.get_json_by_uid(_uid)
            if _json is Dictionary and _json.has("weight"):
                _total_weight += float(_json.get("weight", 0)) * float(_cnt)
            if _is_commodity or _is_food:
                var _trait: String = get_goods_trait(_uid)
                _counts[_trait] = int(_counts.get(_trait, 0)) + _cnt
                if _is_commodity:
                    _total_cargo_count += _cnt

    return {
        "counts": _counts,
        "cargo_count": _total_cargo_count,
        "total_weight": int(round(_total_weight)),
    }


# ================================================================== 2. 车队升级（5 级）

static func _get_caravan_store() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyTrade2Constants.FIELD_CARAVAN) is Dictionary):
        _data[EconomyTrade2Constants.FIELD_CARAVAN] = {
            EconomyTrade2Constants.CARAVAN_KEY_LEVEL: 0,
        }
    return _data[EconomyTrade2Constants.FIELD_CARAVAN]


static func get_caravan_level() -> int:
    var _lv: int = int(_get_caravan_store().get(EconomyTrade2Constants.CARAVAN_KEY_LEVEL, 0))
    return clampi(_lv, 0, EconomyTrade2Constants.CARAVAN_MAX_LEVEL)


static func set_caravan_level(_level: int) -> void:
    _get_caravan_store()[EconomyTrade2Constants.CARAVAN_KEY_LEVEL] = clampi(
        _level, 0, EconomyTrade2Constants.CARAVAN_MAX_LEVEL
    )
    _refresh_player_team_inventory()


static func get_caravan_tier_info(_level: int = -1) -> Dictionary:
    var _lv: int = get_caravan_level() if _level < 0 else clampi(_level, 0, EconomyTrade2Constants.CARAVAN_MAX_LEVEL)
    return EconomyTrade2Constants.CARAVAN_TIERS[_lv]


static func get_extra_carrying_capacity() -> int:
    return int(get_caravan_tier_info().get("extra_capacity", 0))


static func get_caravan_speed_reduction() -> float:
    return float(get_caravan_tier_info().get("speed_reduction", 0.25))


static func get_caravan_escort_power() -> int:
    return int(get_caravan_tier_info().get("escort_power", 0))


# 下一级升级价格（应用当前城市的商誉折扣，满级返回 0）
static func get_next_upgrade_cost(_location_code: String = "") -> int:
    var _lv: int = get_caravan_level()
    if _lv >= EconomyTrade2Constants.CARAVAN_MAX_LEVEL:
        return 0
    var _base_cost: int = int(EconomyTrade2Constants.CARAVAN_TIERS[_lv + 1].get("cost", 0))
    var _mult: float = 1.0
    if not StringUtils.is_empty(_location_code):
        _mult = float(get_city_rep_tier_info(_location_code).get("upgrade_cost_mult", 1.0))
    return int(round(float(_base_cost) * _mult))


static func can_upgrade_caravan(_location_code: String = "") -> Dictionary:
    var _lv: int = get_caravan_level()
    if _lv >= EconomyTrade2Constants.CARAVAN_MAX_LEVEL:
        return {"ok": false, "reason": "车队已升至最高级", "cost": 0}
    var _cost: int = get_next_upgrade_cost(_location_code)
    var _money: int = WSData.get_player_money()
    if _money < _cost:
        return {
            "ok": false,
            "reason": "现金不足（还差 %d 德里）" % (_cost - _money),
            "cost": _cost,
        }
    return {"ok": true, "reason": "", "cost": _cost}


static func upgrade_caravan(_location_code: String = "") -> Dictionary:
    var _check: Dictionary = can_upgrade_caravan(_location_code)
    if not bool(_check.get("ok", false)):
        return _check
    var _cost: int = int(_check.get("cost", 0))
    if not WSData.update_money(-_cost, true):
        return {"ok": false, "reason": "扣款失败", "cost": _cost}
    EconomyUtils.record_spend(_cost, EconomyConstants.CATEGORY_OTHER_SPEND)
    var _new_lv: int = get_caravan_level() + 1
    set_caravan_level(_new_lv)
    if not StringUtils.is_empty(_location_code):
        add_city_rep(_location_code, 6)
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    var _tier: Dictionary = get_caravan_tier_info(_new_lv)
    return {
        "ok": true,
        "new_level": _new_lv,
        "name": str(_tier.get("name", "")),
        "cost": _cost,
    }


static func has_horse_market(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    var _city_data = WSLocationData.city_data.get(_location_code)
    if not (_city_data is Dictionary):
        return false
    # 城市且包含马市即可整备车队
    if LocationUtils.get_location_type(_location_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
        return true
    return false


static func _refresh_player_team_inventory() -> void:
    WSData.mark_player_team_info_dirty()
    var _team_node = WSData.get_player_team_node()
    if _team_node != null and is_instance_valid(_team_node):
        if _team_node.get("team_info") != null and _team_node.team_info.has_method("_handle_inventory_data"):
            _team_node.team_info._handle_inventory_data()


# ================================================================== 3. 城市商人信誉（陌生人/熟客/贵宾）

static func _get_rep_store() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyTrade2Constants.FIELD_CITY_REP) is Dictionary):
        _data[EconomyTrade2Constants.FIELD_CITY_REP] = {}
    return _data[EconomyTrade2Constants.FIELD_CITY_REP]


static func get_city_rep_score(_location_code: String) -> int:
    if StringUtils.is_empty(_location_code):
        return 0
    var _entry = _get_rep_store().get(_location_code)
    if not (_entry is Dictionary):
        return 0
    return clampi(int(_entry.get(EconomyTrade2Constants.REP_KEY_SCORE, 0)), 0, EconomyTrade2Constants.REP_MAX_SCORE)


static func get_city_rep_tier(_location_code: String) -> int:
    var _score: int = get_city_rep_score(_location_code)
    var _tier: int = EconomyTrade2Constants.REP_TIER_STRANGER
    for _info: Dictionary in EconomyTrade2Constants.REP_TIERS:
        if _score >= int(_info.get("min_score", 0)):
            _tier = int(_info.get("tier", 0))
    return _tier


static func get_city_rep_tier_info(_location_code: String) -> Dictionary:
    var _tier: int = get_city_rep_tier(_location_code)
    return EconomyTrade2Constants.REP_TIERS[clampi(_tier, 0, EconomyTrade2Constants.REP_TIERS.size() - 1)]


static func get_rebate_ratio(_location_code: String) -> float:
    return float(get_city_rep_tier_info(_location_code).get("rebate_ratio", 0.0))


static func get_intel_fee_multiplier(_location_code: String) -> float:
    return float(get_city_rep_tier_info(_location_code).get("intel_fee_mult", 1.0))


# 增减某城商誉，返回 {"old_score", "new_score", "old_tier", "new_tier"}
static func add_city_rep(_location_code: String, _delta: int) -> Dictionary:
    if StringUtils.is_empty(_location_code):
        return {"old_score": 0, "new_score": 0, "old_tier": 0, "new_tier": 0}
    var _store: Dictionary = _get_rep_store()
    var _entry: Dictionary = _store.get(_location_code, {})
    if not (_entry is Dictionary):
        _entry = {}
    var _old_score: int = clampi(int(_entry.get(EconomyTrade2Constants.REP_KEY_SCORE, 0)), 0, EconomyTrade2Constants.REP_MAX_SCORE)
    var _old_tier: int = get_city_rep_tier(_location_code)
    var _real_delta: int = _delta
    # Lv3+ 双车商旅：正向商誉增长 +30%
    if _delta > 0 and get_caravan_level() >= 3:
        _real_delta = int(ceil(float(_delta) * 1.3))
    var _new_score: int = clampi(_old_score + _real_delta, 0, EconomyTrade2Constants.REP_MAX_SCORE)
    _entry[EconomyTrade2Constants.REP_KEY_SCORE] = _new_score
    _entry[EconomyTrade2Constants.REP_KEY_LAST_DAY] = int(WSData.get_system_counter())
    if _delta > 0:
        _entry[EconomyTrade2Constants.REP_KEY_TOTAL_TRADES] = int(_entry.get(EconomyTrade2Constants.REP_KEY_TOTAL_TRADES, 0)) + 1
    _store[_location_code] = _entry
    var _new_tier: int = get_city_rep_tier(_location_code)
    return {
        "old_score": _old_score,
        "new_score": _new_score,
        "old_tier": _old_tier,
        "new_tier": _new_tier,
    }


# 每次在杂货铺交易保存后调用：累积本城商誉 + 熟客/贵宾返点返现
# 不改原版货架价格，完全兼容 EconTradeTest
static func on_trade_saved(_location_code: String, _buy_cost: int, _sell_income: int) -> Dictionary:
    if StringUtils.is_empty(_location_code):
        return {"rep_gain": 0, "rebate": 0}
    var _volume: int = maxi(_buy_cost, 0) + maxi(_sell_income, 0)
    if _volume <= 0:
        return {"rep_gain": 0, "rebate": 0}

    # 先按当前等级给熟客/贵宾返点（只对成交额返现，不改货架标价）
    var _rebate_ratio: float = get_rebate_ratio(_location_code)
    var _rebate: int = 0
    if _rebate_ratio > 0.0 and _sell_income > 0:
        _rebate = int(round(float(_sell_income) * _rebate_ratio))
        if _rebate > 0:
            WSData.update_money(_rebate, true)
            EconomyUtils.record_income(_rebate, EconomyConstants.CATEGORY_OTHER_INCOME)
            GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)

    # 每 250 德里交易额 +1 商誉（单次交易至少 +1，最多 +15）
    var _rep_gain: int = clampi(int(_volume / 250), 1, 15)
    var _rep_res: Dictionary = add_city_rep(_location_code, _rep_gain)
    return {
        "rep_gain": _rep_gain,
        "rebate": _rebate,
        "old_tier": int(_rep_res.get("old_tier", 0)),
        "new_tier": int(_rep_res.get("new_tier", 0)),
        "new_score": int(_rep_res.get("new_score", 0)),
    }


# 列出所有已知/有信誉记录的城市（按商誉从高到低）
static func get_all_city_rep_rows(_focus_location_code: String = "") -> Array:
    var _store: Dictionary = _get_rep_store()
    var _codes: Array = []
    if not StringUtils.is_empty(_focus_location_code):
        _codes.append(_focus_location_code)
    for _k in _store.keys():
        var _c: String = str(_k)
        if not StringUtils.is_empty(_c) and not _codes.has(_c):
            _codes.append(_c)

    var _rows: Array = []
    for _code: String in _codes:
        var _info: Dictionary = get_city_rep_tier_info(_code)
        _rows.append({
            "location_code": _code,
            "location_name": WSLocationData.get_location_name(_code),
            "score": get_city_rep_score(_code),
            "tier": int(_info.get("tier", 0)),
            "tier_name": str(_info.get("name", "陌生人")),
            "icon": str(_info.get("icon", "")),
            "benefit": str(_info.get("benefit", "")),
            "is_current": _code == _focus_location_code,
        })
    _rows.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        if bool(_a.get("is_current", false)) != bool(_b.get("is_current", false)):
            return bool(_a.get("is_current", false))
        return int(_a.get("score", 0)) > int(_b.get("score", 0))
    )
    return _rows


static func _decay_city_reputations(_today: int) -> void:
    var _store: Dictionary = _get_rep_store()
    for _code in _store.keys():
        var _entry = _store[_code]
        if not (_entry is Dictionary):
            continue
        var _score: int = int(_entry.get(EconomyTrade2Constants.REP_KEY_SCORE, 0))
        if _score <= 0:
            continue
        var _last_day: int = int(_entry.get(EconomyTrade2Constants.REP_KEY_LAST_DAY, _today))
        var _idle_days: int = _today - _last_day
        if _idle_days >= EconomyTrade2Constants.REP_DECAY_GRACE_DAYS + EconomyTrade2Constants.REP_DECAY_STEP_DAYS:
            _entry[EconomyTrade2Constants.REP_KEY_SCORE] = maxi(_score - 1, 0)
            _entry[EconomyTrade2Constants.REP_KEY_LAST_DAY] = _last_day + EconomyTrade2Constants.REP_DECAY_STEP_DAYS
            _store[_code] = _entry


# ================================================================== 4. 路上 8 个二选一小事件

static func _get_event_store() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyTrade2Constants.FIELD_ROAD_EVENT) is Dictionary):
        _data[EconomyTrade2Constants.FIELD_ROAD_EVENT] = {
            EconomyTrade2Constants.EVENT_KEY_LAST_DAY: -100,
            EconomyTrade2Constants.EVENT_KEY_PENDING: {},
            EconomyTrade2Constants.EVENT_KEY_DEFERRED: false,
            EconomyTrade2Constants.EVENT_KEY_TRIGGER_COUNT: 0,
            EconomyTrade2Constants.EVENT_KEY_RESOLVED_COUNT: 0,
        }
    return _data[EconomyTrade2Constants.FIELD_ROAD_EVENT]


static func get_pending_road_event() -> Dictionary:
    var _p = _get_event_store().get(EconomyTrade2Constants.EVENT_KEY_PENDING, {})
    if _p is Dictionary and not _p.is_empty():
        return _p
    return {}


static func has_pending_road_event() -> bool:
    return not get_pending_road_event().is_empty()


static func is_pending_event_deferred() -> bool:
    return has_pending_road_event() and bool(_get_event_store().get(EconomyTrade2Constants.EVENT_KEY_DEFERRED, false))


static func set_pending_event_deferred(_deferred: bool) -> void:
    _get_event_store()[EconomyTrade2Constants.EVENT_KEY_DEFERRED] = _deferred


# 根据背包货物性格加权挑选事件（同性格事件权重 ×3，让「装什么货」真正决定路遇）
static func pick_road_event_id(_summary: Dictionary = {}, _roll: float = -1.0) -> String:
    var _bag: Dictionary = _summary if not _summary.is_empty() else get_bag_trait_summary()
    var _counts: Dictionary = _bag.get("counts", {})
    var _weighted: Array = []
    var _total_w: int = 0

    for _id: String in EconomyTrade2Constants.ROAD_EVENT_IDS:
        var _ev: Dictionary = EconomyTrade2Constants.ROAD_EVENTS[_id]
        var _bias: String = str(_ev.get("bias_trait", EconomyTrade2Constants.TRAIT_NORMAL))
        var _w: int = 1
        if _bias != EconomyTrade2Constants.TRAIT_NORMAL and int(_counts.get(_bias, 0)) > 0:
            _w = 3
        _weighted.append({"id": _id, "w": _w})
        _total_w += _w

    var _r: float = _roll if _roll >= 0.0 else randf()
    var _target: float = clampf(_r, 0.0, 0.999999) * float(_total_w)
    var _acc: float = 0.0
    for _item: Dictionary in _weighted:
        _acc += float(_item["w"])
        if _target < _acc:
            return str(_item["id"])
    return str(EconomyTrade2Constants.ROAD_EVENT_IDS[0])


# 找离玩家最近的城市（用于给商誉/情报/贵宾判定）
static func find_nearest_city_code() -> String:
    var _best_code: String = ""
    var _best_dist: float = INF
    var _team = WSData.get_player_team_node()
    var _player_pos: Vector2 = _team.global_position if (_team != null and is_instance_valid(_team)) else Vector2.ZERO

    for _code in WSLocationData.city_data.keys():
        var _c: String = str(_code)
        if LocationUtils.get_location_type(_c) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if _team == null or not is_instance_valid(_team):
            return _c
        var _loc_node = WSLocationData.get_location_node(_c) if WSLocationData.has_method("get_location_node") else null
        if _loc_node != null and is_instance_valid(_loc_node):
            var _d: float = _player_pos.distance_squared_to(_loc_node.global_position)
            if _d < _best_dist:
                _best_dist = _d
                _best_code = _c
        elif StringUtils.is_empty(_best_code):
            _best_code = _c
    return _best_code


# 手动或自动触发一条路上事件（写入存档，若已有未处理事件则不叠加）
static func trigger_road_event(_event_id: String = "", _near_city_code: String = "") -> Dictionary:
    if has_pending_road_event():
        return get_pending_road_event()
    var _id: String = _event_id if EconomyTrade2Constants.ROAD_EVENTS.has(_event_id) else pick_road_event_id()
    var _tpl: Dictionary = EconomyTrade2Constants.ROAD_EVENTS[_id]
    var _city: String = _near_city_code if not StringUtils.is_empty(_near_city_code) else find_nearest_city_code()
    var _today: int = int(WSData.get_system_counter())
    var _pending: Dictionary = {
        "id": _id,
        "title": str(_tpl.get("title", "")),
        "desc": str(_tpl.get("desc", "")),
        "near_city_code": _city,
        "near_city_name": WSLocationData.get_location_name(_city) if not StringUtils.is_empty(_city) else "附近城镇",
        "day": _today,
        "choices": _tpl.get("choices", []).duplicate(true),
    }
    var _store: Dictionary = _get_event_store()
    _store[EconomyTrade2Constants.EVENT_KEY_PENDING] = _pending
    _store[EconomyTrade2Constants.EVENT_KEY_DEFERRED] = false
    _store[EconomyTrade2Constants.EVENT_KEY_LAST_DAY] = _today
    _store[EconomyTrade2Constants.EVENT_KEY_TRIGGER_COUNT] = int(_store.get(EconomyTrade2Constants.EVENT_KEY_TRIGGER_COUNT, 0)) + 1
    return _pending


# 结算玩家在路上事件中的二选一（choice_index: 0 或 1），返回结果字典用于 UI 反馈
static func resolve_road_event(_choice_index: int) -> Dictionary:
    var _pending: Dictionary = get_pending_road_event()
    if _pending.is_empty():
        return {"ok": false, "summary": "没有待处理的路遇事件"}

    var _id: String = str(_pending.get("id", ""))
    var _city: String = str(_pending.get("near_city_code", ""))
    var _city_name: String = str(_pending.get("near_city_name", "附近城镇"))
    var _bag: Dictionary = get_bag_trait_summary()
    var _counts: Dictionary = _bag.get("counts", {})
    var _lv: int = get_caravan_level()
    var _rep_tier: int = get_city_rep_tier(_city)
    var _money_delta: int = 0
    var _rep_delta: int = 0
    var _summary: String = ""

    match _id:
        "refugee_aid":
            if _choice_index == 0:
                if WSData.get_player_money() >= 80:
                    _money_delta = -80
                    _rep_delta = 8
                    WSData.plus_player_reputation_value(2)
                    _summary = "施舍了 80 德里，农人们千恩万谢，%s商誉 +8、声望 +2！" % _city_name
                else:
                    _rep_delta = 2
                    _summary = "囊中羞涩，分了点干粮应急，%s商誉 +2。" % _city_name
            else:
                _summary = "你挥鞭绕开人群，车队按原计划赶路。"

        "peer_intel":
            if _choice_index == 0:
                var _fee: int = 0 if _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP else 60
                if WSData.get_player_money() >= _fee:
                    _money_delta = -_fee
                    var _intel_text: String = _grant_road_intel(_city)
                    _summary = ("贵宾免茶水钱！" if _fee == 0 else "花 60 德里打听到真行情：") + _intel_text
                else:
                    _summary = "手里现金不够 60 德里，只得目送同行远去。"
            else:
                _summary = "谢绝了同行，省下 60 德里盘缠。"

        "toll_check":
            if _choice_index == 0:
                _money_delta = -mini(100, WSData.get_player_money())
                _rep_delta = 3
                _summary = "照章交了 %d 德里过关税，守卒放行，%s商誉 +3。" % [absi(_money_delta), _city_name]
            else:
                if _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP:
                    _rep_delta = 2
                    _summary = "亮出%s贵宾腰牌！守关官吏笑着拱手免税放行！" % _city_name
                elif _lv >= 3:
                    _summary = "双车商旅经验老道，轻车熟路绕小道避开税关，一分没花！"
                else:
                    _money_delta = -mini(120, WSData.get_player_money())
                    _summary = "抄小路颠坏了车辕，花 %d 德里修车才重新上路。" % absi(_money_delta)

        "broken_bridge":
            if _choice_index == 0:
                _money_delta = -mini(90, WSData.get_player_money())
                _rep_delta = 5
                _summary = "出 %d 德里请民夫搭好木板，车队平稳过桥，%s商誉 +5。" % [absi(_money_delta), _city_name]
            else:
                if int(_counts.get(EconomyTrade2Constants.TRAIT_HEAVY, 0)) > 0 and _lv < 3:
                    _money_delta = -mini(130, WSData.get_player_money())
                    _summary = "车上重货太沉，泥道陷车请人拉出，花了 %d 德里。" % absi(_money_delta)
                else:
                    _summary = "轻装绕走土道，顺利绕过断桥，分文未花！"

        "stranded_merchant":
            if _choice_index == 0:
                _money_delta = -mini(50, WSData.get_player_money())
                _rep_delta = 12
                _add_bonus_commodity("commodity_0008", 1) # 赠 1 袋盐
                _summary = "热心帮修好货车，对方硬塞给你 1 袋盐当谢礼，%s商誉 +12！" % _city_name
            else:
                _money_delta = 160
                _rep_delta = -4
                _summary = "趁机低价盘走一批急售货转手赚了 160 德里，但%s商誉 -4。" % _city_name

        "damp_cargo":
            if _choice_index == 0:
                if _lv >= 2:
                    _summary = "木货车自带防雨油布！一分没花就严严实实保住了整车货物！"
                else:
                    _money_delta = -mini(70, WSData.get_player_money())
                    _summary = "花 %d 德里租来油布遮雨，货物干爽无损。" % absi(_money_delta)
            else:
                if int(_counts.get(EconomyTrade2Constants.TRAIT_PERISHABLE, 0)) > 0:
                    _money_delta = -mini(120, WSData.get_player_money())
                    _summary = "易腐货受潮发霉，折损处理赔了 %d 德里。" % absi(_money_delta)
                else:
                    _summary = "车上没有怕潮易腐货，冒雨冲出雨区毫无损失！"

        "patrol_contraband":
            if _choice_index == 0:
                _money_delta = -mini(150, WSData.get_player_money())
                _summary = "补缴 %d 德里查验费，巡逻队挥手放行。" % absi(_money_delta)
            else:
                if _lv >= 4 or _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP:
                    _money_delta = 180
                    _rep_delta = 4
                    _summary = "亮出护卫大车队/贵宾腰牌！税官不但放行还牵线转卖，反赚 +180 德里！"
                else:
                    _money_delta = -mini(240, WSData.get_player_money())
                    _rep_delta = -3
                    _summary = "周旋不成反被加重罚银 %d 德里，%s商誉 -3。" % [absi(_money_delta), _city_name]

        "bandit_toll":
            if _choice_index == 0:
                _money_delta = -mini(180, WSData.get_player_money())
                _summary = "留下 %d 德里买路钱，悍匪收钱让开官道。" % absi(_money_delta)
            else:
                var _power: int = _estimate_player_combat_deterrence()
                if _power >= 50 or _lv >= 4:
                    _money_delta = 220
                    WSData.plus_player_reputation_value(3)
                    _summary = "车队护卫与兵锋列阵逼退响马！捡回对方丢下的财物 +220 德里、声望 +3！"
                else:
                    _money_delta = -mini(260, WSData.get_player_money())
                    _summary = "人手不足没能吓退响马，被迫多交了 %d 德里才脱身。" % absi(_money_delta)

        _:
            _summary = "路遇已处理完毕。"

    if _money_delta != 0:
        WSData.update_money(_money_delta, true)
        if _money_delta > 0:
            EconomyUtils.record_income(_money_delta, EconomyConstants.CATEGORY_OTHER_INCOME)
            GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
        else:
            EconomyUtils.record_spend(-_money_delta, EconomyConstants.CATEGORY_OTHER_SPEND)

    if _rep_delta != 0 and not StringUtils.is_empty(_city):
        add_city_rep(_city, _rep_delta)

    var _store: Dictionary = _get_event_store()
    _store[EconomyTrade2Constants.EVENT_KEY_PENDING] = {}
    _store[EconomyTrade2Constants.EVENT_KEY_DEFERRED] = false
    _store[EconomyTrade2Constants.EVENT_KEY_RESOLVED_COUNT] = int(_store.get(EconomyTrade2Constants.EVENT_KEY_RESOLVED_COUNT, 0)) + 1

    return {
        "ok": true,
        "id": _id,
        "choice_index": _choice_index,
        "money_delta": _money_delta,
        "rep_delta": _rep_delta,
        "summary": _summary,
    }


static func _grant_road_intel(_exclude_city: String) -> String:
    var _target_city: String = ""
    for _code in WSLocationData.city_data.keys():
        var _c: String = str(_code)
        if LocationUtils.get_location_type(_c) == LocationConstants.LOCATION_TYPE_ENUM.CITY and _c != _exclude_city:
            _target_city = _c
            break
    if StringUtils.is_empty(_target_city):
        _target_city = _exclude_city
    if StringUtils.is_empty(_target_city):
        return "附近暂无新商情。"

    var _best_uid: String = "commodity_0008"
    var _best_price: int = 260
    var _carried: Dictionary = EconomyPriceUtils.get_carried_commodity_count_dic()
    if not _carried.is_empty():
        _best_uid = str(_carried.keys()[0])
    var _base: Dictionary = BSCommodityData.commodity_list.get(_best_uid, {})
    _best_price = int(round(float(_base.get("price", 200)) * 1.25))

    EconomyIntelUtils.add_intel({
        "kind": EconomyIntelUtils.KIND_SELL,
        "location_code": _target_city,
        "commodity_uid": _best_uid,
        "price": _best_price,
        "hint": "",
        "day": int(WSData.get_system_counter()),
        "source": EconomyIntelUtils.SOURCE_CONVOY,
        "fee": 0,
    })
    return "%s 收 %s 约 %d 德里（已记入情报册）" % [
        WSLocationData.get_location_name(_target_city),
        EconomyPriceUtils.get_goods_name(_best_uid),
        _best_price,
    ]


static func _add_bonus_commodity(_uid: String, _count: int) -> void:
    if StringUtils.is_empty(_uid) or _count <= 0:
        return
    WSData.add_my_goods([{
        "item": {"uid": _uid},
        "count": _count,
    }])


static func _estimate_player_combat_deterrence() -> int:
    var _team_arr = WSData.player_data.get("team", [])
    var _soldier_count: int = _team_arr.size() if (_team_arr is Array) else 0
    return _soldier_count * 2 + get_caravan_escort_power()


# 每日世界钩子（由 MWorldScene 每日链末尾调用，不新建 Timer）
# 返回是否触发了新路上事件（界面层轮询 has_pending_road_event() 自动弹出）
static func on_day_pass() -> bool:
    var _today: int = int(WSData.get_system_counter())
    _decay_city_reputations(_today)

    if has_pending_road_event():
        return false

    # 必须玩家队伍真正在大地图上且不在据点里、且带了商品才触发路上事件
    var _team = WSData.get_player_team_node()
    if _team == null or not is_instance_valid(_team) or not _team.is_visible_in_tree():
        return false
    var _mworld = GlobalNode.mworld_scene
    if _mworld != null and is_instance_valid(_mworld):
        if _mworld.get("location_enter_interface_node") != null and _mworld.location_enter_interface_node.visible:
            return false

    var _store: Dictionary = _get_event_store()
    var _last_day: int = int(_store.get(EconomyTrade2Constants.EVENT_KEY_LAST_DAY, -100))
    if _today - _last_day < EconomyTrade2Constants.ROAD_EVENT_COOLDOWN_DAYS:
        return false

    var _bag: Dictionary = get_bag_trait_summary()
    if int(_bag.get("cargo_count", 0)) <= 0:
        return false

    if randf() > EconomyTrade2Constants.ROAD_EVENT_TRIGGER_CHANCE:
        return false

    trigger_road_event("", find_nearest_city_code())
    return true


# ================================================================== 5. M6 队伍单兵成本对比提示

# 计算当前随行队伍每周期（20天）军饷、单兵均摊成本与每日需赚盈亏线
static func get_team_unit_cost_summary() -> Dictionary:
    var _team_arr = WSData.get_player_team_simple_json_list()
    var _count: int = _team_arr.size() if (_team_arr is Array) else 0
    var _total_wage: int = 0
    if _count > 0:
        _total_wage = int(TeamUtils.get_wages_by_simple_json_list(_team_arr, TeamConfig.WAGES_INTERVAL_DAYS))
    var _avg_cost: int = int(round(float(_total_wage) / float(maxi(_count, 1)))) if _count > 0 else 0
    var _daily_breakeven: int = int(ceil(float(_total_wage) / float(TeamConfig.WAGES_INTERVAL_DAYS))) if _total_wage > 0 else 0
    return {
        "soldier_count": _count,
        "cycle_wage": _total_wage,
        "avg_per_soldier": _avg_cost,
        "daily_breakeven": _daily_breakeven,
    }
