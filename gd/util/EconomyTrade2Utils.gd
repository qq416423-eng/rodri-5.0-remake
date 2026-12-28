# 经营支柱 M4 行商 2.0（v3 回归《罗德里》开放世界本味版）：核心逻辑
#
# 核心原则：
#   - 载重完全走原版马市真实载具（BSCarriageData 4 档），不注入虚拟载重
#   - 城市商誉完全复用原版地点关系值（LocationUtils），不建第二套好感，零凭空返现
#   - 护卫安全完全看真实随行士兵（含 M6 临时雇佣兵），不造虚拟威慑
#   - 动态行情完全复用原版 EconomyPriceUtils 临时价格修正（由国家真实宣战/停战驱动）
#   - 路上 8 小事件收益守恒：操作真实食物 shelf_life、真实货值抽税、真实食物施舍与真实兵力
#   - 独立 RandomNumberGenerator，绝不污染原版战斗/世界的全局 RNG 序列
class_name EconomyTrade2Utils
extends RefCounted

static var _rng: RandomNumberGenerator = null
static var _extra_events: Dictionary = {}


static func _get_rng() -> RandomNumberGenerator:
    if _rng == null:
        _rng = RandomNumberGenerator.new()
        _rng.randomize()
    return _rng


static func _next_randf() -> float:
    return _get_rng().randf()


static func clear_custom_registries() -> void:
    _extra_events.clear()


static func register_event_def(_def: Dictionary) -> bool:
    var _id: String = str(_def.get("id", ""))
    if StringUtils.is_empty(_id) or EconomyTrade2Constants.ROAD_EVENTS.has(_id) or _extra_events.has(_id):
        return false
    _extra_events[_id] = _def.duplicate(true)
    return true


# ================================================================== 0. 存档迁移与极简状态

static func _ensure_migrated() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    var _ver: int = int(_data.get(EconomyTrade2Constants.FIELD_VERSION, 0))
    if _ver >= EconomyTrade2Constants.DATA_VERSION and (_data.get(EconomyTrade2Constants.FIELD_V3_STATE) is Dictionary):
        return _data

    # 1. 温和迁移 v1/v2 旧测试存档的车队等级 -> 折算为真实马市载具放进背包，不亏玩家
    var _old_caravan = _data.get(EconomyTrade2Constants.LEGACY_FIELD_CARAVAN)
    if _old_caravan is Dictionary:
        var _old_lv: int = clampi(int(_old_caravan.get("level", 0)), 0, 4)
        match _old_lv:
            1:
                _add_goods_to_bag(EconomyTrade2Constants.CARRIAGE_UID_DONKEY, 1)
            2:
                _add_goods_to_bag(EconomyTrade2Constants.CARRIAGE_UID_CART, 1)
            3:
                _add_goods_to_bag(EconomyTrade2Constants.CARRIAGE_UID_COVERED, 1)
            4:
                _add_goods_to_bag(EconomyTrade2Constants.CARRIAGE_UID_COVERED, 1)
                _add_goods_to_bag(EconomyTrade2Constants.CARRIAGE_UID_HEAVY, 1)
        _data.erase(EconomyTrade2Constants.LEGACY_FIELD_CARAVAN)

    # 2. 迁移 v1 待处理路遇至共享事件队列
    var _legacy_ev = _data.get(EconomyTrade2Constants.LEGACY_FIELD_ROAD_EVENT)
    if _legacy_ev is Dictionary:
        var _pending = _legacy_ev.get("pending")
        if _pending is Dictionary and not _pending.is_empty():
            var _p_copy: Dictionary = _pending.duplicate(true)
            var _pid: String = str(_p_copy.get("id", ""))
            var _tpl: Dictionary = _get_event_def(_pid)
            if not _p_copy.has("category"):
                _p_copy["category"] = str(_tpl.get("category", EconomyEventUtils.CATEGORY_ROAD))
            if not _p_copy.has("banner"):
                _p_copy["banner"] = str(_tpl.get("banner", "road"))
            EconomyEventUtils.enqueue_event(_p_copy, true)
            if bool(_legacy_ev.get("deferred", false)):
                EconomyEventUtils.set_event_deferred(true)
        _data.erase(EconomyTrade2Constants.LEGACY_FIELD_ROAD_EVENT)

    # 清理不再使用的 v2 外挂键（保留 event_queue 与原版所有字段）
    _data.erase(EconomyTrade2Constants.LEGACY_FIELD_CITY_REP)
    _data.erase(EconomyTrade2Constants.LEGACY_FIELD_STATE)
    _data.erase(EconomyTrade2Constants.LEGACY_FIELD_BOOM)

    _data[EconomyTrade2Constants.FIELD_V3_STATE] = _init_state_dict(_data.get(EconomyTrade2Constants.FIELD_V3_STATE))
    _data[EconomyTrade2Constants.FIELD_VERSION] = EconomyTrade2Constants.DATA_VERSION
    return _data


static func _init_state_dict(_raw) -> Dictionary:
    var _s: Dictionary = _raw if (_raw is Dictionary) else {}
    if not _s.has("last_event_day"):
        _s["last_event_day"] = -100
    if not _s.has("trip_event_fired"):
        _s["trip_event_fired"] = false
    if not _s.has("daily_rel_day"):
        _s["daily_rel_day"] = -1
    if not (_s.get("daily_rel_cities") is Array):
        _s["daily_rel_cities"] = []
    if not (_s.get("rel_last_trade_day") is Dictionary):
        _s["rel_last_trade_day"] = {}
    if not (_s.get("flags") is Dictionary):
        _s["flags"] = {}
    if not _s.has("trigger_count"):
        _s["trigger_count"] = 0
    if not _s.has("resolved_count"):
        _s["resolved_count"] = 0
    return _s


static func _get_state() -> Dictionary:
    var _data: Dictionary = _ensure_migrated()
    _data[EconomyTrade2Constants.FIELD_V3_STATE] = _init_state_dict(_data.get(EconomyTrade2Constants.FIELD_V3_STATE))
    return _data[EconomyTrade2Constants.FIELD_V3_STATE]


static func _safe_add_message(_msg_enum: Dictionary, _args: Array = []) -> void:
    if GlobalMessageInterface != null and is_instance_valid(GlobalMessageInterface):
        GlobalMessageInterface.add_message(_msg_enum, _args)


# ================================================================== 1. 货物 4 性格与真实背包/载具盘点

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


# 给原版 EquipmentDetailInterface 物品详情浮窗用的 1 行性格说明（常货返回空串不打扰）
static func get_goods_trait_remark(_goods_uid: String) -> String:
    var _trait: String = get_goods_trait(_goods_uid)
    if _trait == EconomyTrade2Constants.TRAIT_NORMAL:
        return ""
    return str(get_trait_meta(_trait).get("tip", ""))


# 盘点任意物品数组（默认为玩家背包）的真实重量、真实马车载重、是否超载、防雨棚、货值与 4 性格计数
static func summarize_bag(_goods_list = null) -> Dictionary:
    var _list = _goods_list if (_goods_list is Array) else WSData.player_data.get("goods", [])
    var _counts: Dictionary = {
        EconomyTrade2Constants.TRAIT_HEAVY: 0,
        EconomyTrade2Constants.TRAIT_LIGHT: 0,
        EconomyTrade2Constants.TRAIT_PERISHABLE: 0,
        EconomyTrade2Constants.TRAIT_CONTRABAND: 0,
        EconomyTrade2Constants.TRAIT_NORMAL: 0,
    }
    var _cargo_count: int = 0
    var _cargo_value: int = 0
    var _contraband_value: int = 0
    var _total_weight: float = 0.0
    var _carrying_capacity: int = 0
    var _has_rain_cover: bool = false
    var _carriage_count: int = 0

    if _list is Array:
        for _entry in _list:
            if not (_entry is Dictionary):
                continue
            var _item = _entry.get("item")
            if not (_item is Dictionary):
                continue
            var _uid: String = str(_item.get("uid", ""))
            var _cnt: int = int(_entry.get("count", 0))
            if _cnt <= 0 or StringUtils.is_empty(_uid):
                continue
            var _json = GlobalBsPart.bs_part_dic.get(_uid)
            if not (_json is Dictionary):
                continue

            var _stype: String = WeaponTypeConstants.get_stype(_uid)
            if _stype == WeaponTypeConstants.STYPE_ENUM.HORSE or _stype == WeaponTypeConstants.STYPE_ENUM.CARRIAGE:
                var _quality: int = int(CommonUtils.get_value(_item, "quality", WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON))
                if _quality >= WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON:
                    if _json.has("carrying_capacity"):
                        _carrying_capacity += int(_json.get("carrying_capacity", 0)) * _cnt
                        _carriage_count += _cnt
                    if bool(_json.get("rain_protect_remark", false)):
                        _has_rain_cover = true
            else:
                if _json.has("weight"):
                    _total_weight += float(_json.get("weight", 0)) * float(_cnt)

            var _is_commodity: bool = BSCommodityData.commodity_list.has(_uid)
            var _is_food: bool = BSFoodData.food_list.has(_uid)
            if _is_commodity or _is_food:
                var _trait: String = get_goods_trait(_uid)
                _counts[_trait] = int(_counts.get(_trait, 0)) + _cnt
                if _is_commodity:
                    var _val: int = int(_json.get("price", 0)) * _cnt
                    _cargo_count += _cnt
                    _cargo_value += _val
                    if _trait == EconomyTrade2Constants.TRAIT_CONTRABAND:
                        _contraband_value += _val

    var _wt_int: int = int(round(_total_weight))
    return {
        "counts": _counts,
        "cargo_count": _cargo_count,
        "cargo_value": _cargo_value,
        "contraband_value": _contraband_value,
        "total_weight": _wt_int,
        "carrying_capacity": _carrying_capacity,
        "overloaded": _wt_int > _carrying_capacity and _wt_int > 0,
        "overload_amount": maxi(_wt_int - _carrying_capacity, 0),
        "has_rain_cover": _has_rain_cover,
        "carriage_count": _carriage_count,
    }


static func get_bag_trait_summary() -> Dictionary:
    return summarize_bag()


# 根据玩家背包里「真实载具的总载重」计算大地图车队随行图标档位（0..4）
static func get_player_carriage_tier(_goods_list = null) -> int:
    return get_carriage_tier_for_capacity(int(summarize_bag(_goods_list)["carrying_capacity"]))


static func get_carriage_tier_for_capacity(_capacity: int) -> int:
    var _tier: int = 0
    for _row: Dictionary in EconomyTrade2Constants.BADGE_TIERS:
        if _capacity >= int(_row.get("min_cap", 0)):
            _tier = int(_row.get("tier", 0))
    return _tier


static func get_carriage_badge_icon_path(_tier: int) -> String:
    for _row: Dictionary in EconomyTrade2Constants.BADGE_TIERS:
        if int(_row.get("tier", -1)) == _tier:
            return str(_row.get("icon", ""))
    return ""


# ================================================================== 2. 城市商人信誉（100% 复用原版地点关系值）

static func get_city_relation(_location_code: String) -> int:
    if StringUtils.is_empty(_location_code):
        return 0
    if not WSLocationData.city_data.has(_location_code):
        return 0
    return LocationUtils.get_player_relation_value_int(_location_code)


static func get_city_rep_tier(_location_code: String) -> int:
    var _rel: int = get_city_relation(_location_code)
    if _rel < 0:
        return EconomyTrade2Constants.REP_TIER_HOSTILE
    if _rel >= EconomyTrade2Constants.REP_MIN_VIP:
        return EconomyTrade2Constants.REP_TIER_VIP
    if _rel >= EconomyTrade2Constants.REP_MIN_REGULAR:
        return EconomyTrade2Constants.REP_TIER_REGULAR
    return EconomyTrade2Constants.REP_TIER_STRANGER


static func get_city_rep_tier_info(_location_code: String) -> Dictionary:
    var _tier: int = get_city_rep_tier(_location_code)
    return EconomyTrade2Constants.REP_TIERS.get(
        _tier,
        EconomyTrade2Constants.REP_TIERS[EconomyTrade2Constants.REP_TIER_STRANGER]
    )


static func get_city_rep_snapshot(_location_code: String) -> Dictionary:
    var _info: Dictionary = get_city_rep_tier_info(_location_code)
    return {
        "location_code": _location_code,
        "relation": get_city_relation(_location_code),
        "tier": int(_info.get("tier", 0)),
        "tier_name": str(_info.get("name", "陌生人")),
        "icon": str(_info.get("icon", "")),
        "benefit": str(_info.get("benefit", "")),
        "shop_rent_mult": float(_info.get("shop_rent_mult", 1.0)),
        "consign_cut_ratio": float(_info.get("consign_cut_ratio", 0.30)),
        "intel_fee_mult": float(_info.get("intel_fee_mult", 1.0)),
        "toll_mult": float(_info.get("toll_mult", 1.0)),
        "allow_high_orders": bool(_info.get("allow_high_orders", true)),
    }


static func get_shop_rent_multiplier(_location_code: String) -> float:
    return float(get_city_rep_tier_info(_location_code).get("shop_rent_mult", 1.0))


static func get_consign_cut_ratio(_location_code: String) -> float:
    return float(get_city_rep_tier_info(_location_code).get("consign_cut_ratio", 0.30))


static func get_intel_fee_multiplier(_location_code: String) -> float:
    if StringUtils.is_empty(_location_code):
        return 1.0
    return float(get_city_rep_tier_info(_location_code).get("intel_fee_mult", 1.0))


static func is_high_order_allowed(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return true
    return bool(get_city_rep_tier_info(_location_code).get("allow_high_orders", true))


static func _record_city_trade_day(_location_code: String) -> void:
    if StringUtils.is_empty(_location_code):
        return
    var _state: Dictionary = _get_state()
    var _map: Dictionary = _state.get("rel_last_trade_day", {})
    _map[_location_code] = int(WSData.get_system_counter())
    _state["rel_last_trade_day"] = _map


static func _change_city_relation(_location_code: String, _delta: float) -> void:
    if StringUtils.is_empty(_location_code) or is_zero_approx(_delta):
        return
    if not WSLocationData.city_data.has(_location_code):
        return
    LocationUtils.plus_player_relation_value(_location_code, _delta)
    if _delta > 0.0:
        _record_city_trade_day(_location_code)


# 跨城盈利一趟结算后：目的城关系 +1（每城每天上限 +1，绝不凭空发钱）
static func on_trip_settled(_summary: Dictionary) -> void:
    if _summary.is_empty():
        return
    var _state: Dictionary = _get_state()
    _state["trip_event_fired"] = false

    var _profit: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, 0))
    var _buy_city: String = str(_summary.get("buy_location_code", ""))
    var _sell_city: String = str(_summary.get("sell_location_code", ""))
    if _profit <= 0 or StringUtils.is_empty(_sell_city) or _buy_city == _sell_city:
        return

    var _today: int = int(WSData.get_system_counter())
    if int(_state.get("daily_rel_day", -1)) != _today:
        _state["daily_rel_day"] = _today
        _state["daily_rel_cities"] = []
    var _done_list: Array = _state["daily_rel_cities"]
    if _done_list.has(_sell_city):
        _record_city_trade_day(_sell_city)
        return
    _done_list.append(_sell_city)
    _state["daily_rel_cities"] = _done_list
    _change_city_relation(_sell_city, 1.0)


static func on_player_enter_location(_location_code: String) -> void:
    if StringUtils.is_empty(_location_code):
        return
    _get_state()["trip_event_fired"] = false


static func on_order_completed(_dest_location_code: String, _is_urgent: bool = false) -> void:
    if StringUtils.is_empty(_dest_location_code):
        return
    _change_city_relation(_dest_location_code, 5.0 if _is_urgent else 3.0)


# 订单违约（放弃/过期）：扣发单城或目的城关系 -2、并扣 1 点声望（仅玩家已有声望时生效，保底 0）
static func on_order_failed(_location_code: String) -> void:
    if not StringUtils.is_empty(_location_code):
        _change_city_relation(_location_code, -2.0)
    if SoldierUtils.get_player_hero_json() != null and not SoldierUtils.get_player_hero_json().is_empty():
        if WSData.get_player_reputation_value_int() > 0:
            WSData.plus_player_reputation_value(-1.0)


# 久未交易缓降（仅关系 >= 15 的熟客/贵宾，40 天不来往每 15 天 -1，最低只回落到 14，不掉负数）
static func _decay_city_relations(_today: int) -> void:
    var _state: Dictionary = _get_state()
    var _map: Dictionary = _state.get("rel_last_trade_day", {})
    for _code_k in _map.keys():
        var _code: String = str(_code_k)
        if not WSLocationData.city_data.has(_code):
            continue
        var _rel: int = get_city_relation(_code)
        if _rel < EconomyTrade2Constants.REP_MIN_REGULAR:
            continue
        var _last_day: int = int(_map.get(_code_k, _today))
        if (_today - _last_day) >= EconomyTrade2Constants.REP_DECAY_GRACE_DAYS + EconomyTrade2Constants.REP_DECAY_STEP_DAYS:
            var _new_rel: int = maxi(_rel - 1, EconomyTrade2Constants.REP_DECAY_FLOOR)
            var _diff: int = _new_rel - _rel
            if _diff < 0:
                LocationUtils.plus_player_relation_value(_code, float(_diff))
            _map[_code_k] = _last_day + EconomyTrade2Constants.REP_DECAY_STEP_DAYS
    _state["rel_last_trade_day"] = _map


# ================================================================== 3. 战时/停战动态市场价格（复用原版 EconomyPriceUtils）

static func _collect_country_cities(_country_code: String, _prefer_frontline: bool) -> Array:
    var _result: Array = []
    if _prefer_frontline and GlobalCountryData != null and is_instance_valid(GlobalCountryData):
        var _cdata = GlobalCountryData.country_data.get(_country_code)
        if _cdata is Dictionary:
            var _front = _cdata.get("frontline_own_city_castle_code_list", [])
            if _front is Array:
                for _loc in _front:
                    var _c: String = str(_loc)
                    if LocationUtils.get_location_type(_c) == LocationConstants.LOCATION_TYPE_ENUM.CITY \
                            and EconomyPriceUtils.has_grocery(_c) \
                            and LocationUtils.has_resolved_location_name(_c) \
                            and not _result.has(_c):
                        _result.append(_c)
    if _result.is_empty():
        for _k in WSLocationData.city_data.keys():
            var _c: String = str(_k)
            if LocationUtils.get_location_type(_c) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
                continue
            if LocationUtils.get_belong_country(_c) != _country_code:
                continue
            if EconomyPriceUtils.has_grocery(_c) and LocationUtils.has_resolved_location_name(_c):
                _result.append(_c)
    return _result


# 两国宣战时，给双方前线城（合计最多 3 座）写入 15 天真实军需涨价修正（避开该城自有特产）
static func on_country_war_started(_country_a: String, _country_b: String) -> int:
    if StringUtils.is_empty(_country_a) or StringUtils.is_empty(_country_b) or _country_a == _country_b:
        return 0
    var _cities: Array = _collect_country_cities(_country_a, true)
    for _c in _collect_country_cities(_country_b, true):
        if not _cities.has(_c):
            _cities.append(_c)
    if _cities.size() > 3:
        _cities.resize(3)

    var _added: int = 0
    var _city_names: Array = []
    for _city: String in _cities:
        var _city_added: int = 0
        for _uid: String in EconomyTrade2Constants.WAR_GOODS_POOL:
            if not BSCommodityData.commodity_list.has(_uid):
                continue
            # 避开该城本地特产，保证必须跨城运货
            if EconomyPriceUtils.get_specialty_value(_city, _uid) > 0:
                continue
            if EconomyPriceUtils.add_price_modifier(
                _city, _uid, EconomyTrade2Constants.WAR_MODIFIER_RATIO,
                EconomyTrade2Constants.WAR_MODIFIER_DAYS, EconomyTrade2Constants.PRICE_REASON_WAR
            ):
                _added += 1
                _city_added += 1
                if _city_added >= 2:
                    break
        if _city_added > 0:
            _city_names.append(WSLocationData.get_location_name(_city))

    if _added > 0 and not _city_names.is_empty():
        _safe_add_message(
            MessageConstants.MESSAGE_ENUM.TRADE2_WAR_MARKET,
            ["、".join(_city_names)]
        )
    return _added


# 两国停战时，撤掉双方的战时军需涨价，改为短暂的 10 天战后重建/织造温和需求
static func on_country_peace_reached(_country_a: String, _country_b: String) -> int:
    if StringUtils.is_empty(_country_a) or StringUtils.is_empty(_country_b):
        return 0
    var _cities: Array = _collect_country_cities(_country_a, false)
    for _c in _collect_country_cities(_country_b, false):
        if not _cities.has(_c):
            _cities.append(_c)

    var _list: Array = EconomyPriceUtils.get_price_modifiers()
    for _i in range(_list.size() - 1, -1, -1):
        var _rec = _list[_i]
        if not (_rec is Dictionary):
            continue
        if str(_rec.get(EconomyConstants.PRICE_MODIFIER_FIELD_REASON, "")) == EconomyTrade2Constants.PRICE_REASON_WAR \
                and _cities.has(str(_rec.get(EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION, ""))):
            _list.remove_at(_i)

    var _added: int = 0
    var _limit: int = mini(_cities.size(), 2)
    for _idx in range(_limit):
        var _city: String = str(_cities[_idx])
        for _uid: String in EconomyTrade2Constants.PEACE_GOODS_POOL:
            if EconomyPriceUtils.get_specialty_value(_city, _uid) > 0:
                continue
            if EconomyPriceUtils.add_price_modifier(
                _city, _uid, EconomyTrade2Constants.PEACE_MODIFIER_RATIO,
                EconomyTrade2Constants.PEACE_MODIFIER_DAYS, EconomyTrade2Constants.PRICE_REASON_PEACE
            ):
                _added += 1
                break
    return _added


# ================================================================== 4. 路上 8 小事件（收益守恒，无白给提款机）

static func _get_event_def(_event_id: String) -> Dictionary:
    if EconomyTrade2Constants.ROAD_EVENTS.has(_event_id):
        return EconomyTrade2Constants.ROAD_EVENTS[_event_id]
    if _extra_events.has(_event_id):
        return _extra_events[_event_id]
    return {}


static func get_event_banner_path(_event: Dictionary) -> String:
    var _key: String = str(_event.get("banner", "road"))
    if _key == "gate":
        return EconomyTrade2Constants.ROAD_EVENT_BANNER_GATE_PATH
    if _key.begins_with("res://") and ResourceLoader.exists(_key):
        return _key
    return EconomyTrade2Constants.ROAD_EVENT_BANNER_PATH


static func get_pending_road_event() -> Dictionary:
    _ensure_migrated()
    return EconomyEventUtils.get_active_event()


static func has_pending_road_event() -> bool:
    _ensure_migrated()
    return EconomyEventUtils.has_active_event()


static func is_pending_event_deferred() -> bool:
    _ensure_migrated()
    return EconomyEventUtils.is_deferred()


static func set_pending_event_deferred(_deferred: bool) -> void:
    _ensure_migrated()
    EconomyEventUtils.set_event_deferred(_deferred)


# 只看真实随行兵力（含 M6 临时雇佣兵，不看任何虚拟车队威慑）
static func get_real_team_deterrence() -> int:
    var _team_arr = WSData.player_data.get("team", [])
    if not (_team_arr is Array):
        return 0
    # 与大地图队伍战力相同，只在响马事件预览和确认时计算。忽略旧档中的无效成员。
    var _members: Array = []
    for _member in _team_arr:
        if not (_member is Dictionary) or not _member.has("uid"):
            continue
        if _member.get("living_status", -1) != BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
            continue
        if not GlobalSoldierInfo.soldier_dic.has(_member.uid) and not GlobalSoldierInfo.hero_dic.has(_member.uid):
            continue
        _members.append(_member)
    return SoldierUtils.get_combat_power_total_by_simple_json_list(_members, true)


static func get_bandit_power_required(_bag: Dictionary) -> int:
    var _value := maxi(0, int(_bag.get("cargo_value", 0)))
    return mini(EconomyTrade2Constants.BANDIT_MAX_POWER,
        EconomyTrade2Constants.BANDIT_MIN_POWER + _value / EconomyTrade2Constants.BANDIT_VALUE_PER_POWER)


static func _compute_toll_fee(_city: String, _bag: Dictionary, _ratio: float, _min_v: int, _max_v: int, _use_contraband_val: bool = false) -> int:
    var _val: int = int(_bag.get("contraband_value", 0)) if _use_contraband_val else int(_bag.get("cargo_value", 0))
    var _mult: float = float(get_city_rep_tier_info(_city).get("toll_mult", 1.0))
    var _raw: int = int(round(float(_val) * _ratio * _mult))
    return clampi(_raw, _min_v, _max_v)


static func _get_peer_intel_fee(_city: String) -> int:
    var _tier: int = get_city_rep_tier(_city)
    if _tier == EconomyTrade2Constants.REP_TIER_HOSTILE:
        return 75
    if _tier == EconomyTrade2Constants.REP_TIER_VIP:
        return 30
    if _tier == EconomyTrade2Constants.REP_TIER_REGULAR:
        return 40
    return 50


static func _pick_ready_echo_id(_today: int) -> String:
    var _flags: Dictionary = _get_state().get("flags", {})
    if _flags.has("lent_merchant_60"):
        var _set_day: int = int(_flags.get("lent_merchant_60", _today))
        if _today - _set_day >= EconomyTrade2Constants.ECHO_DELAY_DAYS:
            return "echo_merchant_repay"
    return ""


static func pick_road_event_id(_summary: Dictionary = {}, _roll: float = -1.0) -> String:
    var _bag: Dictionary = _summary if not _summary.is_empty() else summarize_bag()
    var _counts: Dictionary = _bag.get("counts", {})
    var _recent: Array = EconomyEventUtils.get_recent_ids()
    var _last_two: Array = _recent.slice(maxi(_recent.size() - 2, 0)) if _recent.size() > 0 else []

    var _all_ids: Array = EconomyTrade2Constants.ROAD_EVENT_IDS.duplicate()
    for _k in _extra_events.keys():
        if str(_extra_events[_k].get("category", "road")) == "road":
            _all_ids.append(str(_k))

    var _weighted: Array = []
    var _total_w: int = 0
    for _pass in range(2):
        _weighted.clear()
        _total_w = 0
        for _id: String in _all_ids:
            if _pass == 0 and _last_two.has(_id) and _all_ids.size() > 2:
                continue
            var _ev: Dictionary = _get_event_def(_id)
            var _bias: String = str(_ev.get("bias_trait", EconomyTrade2Constants.TRAIT_NORMAL))
            # 没带稀罕货时不抽巡逻查稀罕货
            if _id == "patrol_contraband" and int(_counts.get(EconomyTrade2Constants.TRAIT_CONTRABAND, 0)) <= 0:
                continue
            var _w: int = 1
            if _bias != EconomyTrade2Constants.TRAIT_NORMAL and int(_counts.get(_bias, 0)) > 0:
                _w = 3
            _weighted.append({"id": _id, "w": _w})
            _total_w += _w
        if _total_w > 0:
            break

    if _total_w <= 0:
        return str(EconomyTrade2Constants.ROAD_EVENT_IDS[0])
    var _r: float = _roll if _roll >= 0.0 else _next_randf()
    var _target: float = clampf(_r, 0.0, 0.999999) * float(_total_w)
    var _acc: float = 0.0
    for _item: Dictionary in _weighted:
        _acc += float(_item["w"])
        if _target < _acc:
            return str(_item["id"])
    return str(EconomyTrade2Constants.ROAD_EVENT_IDS[0])


static func find_nearest_city_code() -> String:
    var _team = WSData.get_player_team_node()
    var _has_team: bool = _team != null and is_instance_valid(_team)
    var _player_pos: Vector2 = _team.global_position if _has_team else Vector2.ZERO
    var _best_code: String = ""
    var _best_dist: float = INF
    var _fallback_code: String = ""

    for _code in WSLocationData.city_data.keys():
        var _c: String = str(_code)
        if LocationUtils.get_location_type(_c) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if StringUtils.is_empty(_fallback_code):
            _fallback_code = _c
        if _has_team and GlobalLocationData != null and is_instance_valid(GlobalLocationData):
            var _loc_node = GlobalLocationData.get_location_node(_c)
            if _loc_node != null and is_instance_valid(_loc_node):
                var _pt: Vector2 = GlobalLocationData.get_location_point(_c)
                var _d: float = _player_pos.distance_squared_to(_pt)
                if _d < _best_dist:
                    _best_dist = _d
                    _best_code = _c
    return _best_code if not StringUtils.is_empty(_best_code) else _fallback_code


static func trigger_road_event(_event_id: String = "", _near_city_code: String = "") -> Dictionary:
    _ensure_migrated()
    if EconomyEventUtils.has_active_event() and StringUtils.is_empty(_event_id):
        return EconomyEventUtils.get_active_event()
    var _today: int = int(WSData.get_system_counter())
    var _id: String = _event_id
    if StringUtils.is_empty(_id) or _get_event_def(_id).is_empty():
        var _echo_id: String = _pick_ready_echo_id(_today)
        _id = _echo_id if not StringUtils.is_empty(_echo_id) else pick_road_event_id()

    var _tpl: Dictionary = _get_event_def(_id)
    if _tpl.is_empty():
        return {}
    if _id == "echo_merchant_repay" and _pick_ready_echo_id(_today) != _id:
        return {}
    var _flag: String = str(_tpl.get("flag", ""))
    var _state: Dictionary = _get_state()
    # 还款记录要保留到领回本金或明确免债，暂缓或过期后仍能遇到对方。
    if not StringUtils.is_empty(_flag) and _id != "echo_merchant_repay":
        var _flags: Dictionary = _state.get("flags", {})
        _flags.erase(_flag)
        _state["flags"] = _flags

    var _city: String = _near_city_code if not StringUtils.is_empty(_near_city_code) else find_nearest_city_code()
    var _ev: Dictionary = {
        "id": _id,
        "category": str(_tpl.get("category", EconomyEventUtils.CATEGORY_ROAD)),
        "banner": str(_tpl.get("banner", "road")),
        "priority": int(_tpl.get("priority", 10)),
        "title": str(_tpl.get("title", "")),
        "desc": str(_tpl.get("desc", "")),
        "near_city_code": _city,
        "near_city_name": WSLocationData.get_location_name(_city) if not StringUtils.is_empty(_city) else "附近城镇",
        "day": _today,
        "expire_day": _today + EconomyEventUtils.DEFAULT_EXPIRE_DAYS,
        "choices": (_tpl.get("choices", []) as Array).duplicate(true),
    }
    var _queued: Dictionary = EconomyEventUtils.enqueue_event(_ev, false)
    _state["last_event_day"] = _today
    _state["trip_event_fired"] = true
    _state["trigger_count"] = int(_state.get("trigger_count", 0)) + 1
    return _queued


# 实时明牌检定状态：pass(绿) / cost(黄) / risk(红) / neutral(灰)
static func evaluate_event_choices(_event: Dictionary) -> Array:
    var _id: String = str(_event.get("id", ""))
    var _city: String = str(_event.get("near_city_code", ""))
    var _money: int = WSData.get_player_money()
    var _bag: Dictionary = summarize_bag()
    var _counts: Dictionary = _bag.get("counts", {})
    var _heavy: int = int(_counts.get(EconomyTrade2Constants.TRAIT_HEAVY, 0))
    var _perish: int = int(_counts.get(EconomyTrade2Constants.TRAIT_PERISHABLE, 0))
    var _overloaded: bool = bool(_bag.get("overloaded", false))
    var _has_cover: bool = bool(_bag.get("has_rain_cover", false))
    var _rep_tier: int = get_city_rep_tier(_city)
    var _has_caravan_lic: bool = EconomyOrderUtils.get_license_tier() >= EconomyOrderConstants.LICENSE_CARAVAN

    match _id:
        "broken_bridge":
            var _safe_bypass: bool = _heavy == 0 and not _overloaded
            return [
                {"status": "cost" if _money >= 80 else "risk", "badge": "花 80", "disabled": _money < 80,
                    "detail": "民夫架板平安过桥 · 附近城关系 +1" if _money >= 80 else "请民夫需要 80 德里"},
                {
                    "status": "pass" if _safe_bypass else "risk",
                    "badge": "无损" if _safe_bypass else "陷车",
                    "detail": "无重货且未超载，平安绕过！" if _safe_bypass else "重货/超载绕泥道将陷车修车 140、士气 -3",
                },
            ]
        "damp_cargo":
            return [
                {
                    "status": "pass" if _has_cover else ("cost" if _money >= 60 else "risk"),
                    "badge": "免费" if _has_cover else "花 60",
                    "disabled": not _has_cover and _money < 60,
                    "detail": "篷布商车防雨，免费护住食物！" if _has_cover else "花 60 德里租油布遮雨",
                },
                {
                    "status": "pass" if _perish == 0 else "risk",
                    "badge": "无损" if _perish == 0 else "受潮",
                    "detail": "背包无易腐食物，冒雨无损！" if _perish == 0 else "车上 %d 份易腐食物保质期将实减 3 天" % _perish,
                },
            ]
        "toll_check":
            var _fee: int = _compute_toll_fee(_city, _bag, 0.05, 60, 250, false)
            var _fine: int = _compute_toll_fee(_city, _bag, 0.10, 120, 450, false)
            var _pass_t: bool = _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP or _has_caravan_lic
            return [
                {"status": "cost", "disabled": _money < _fee, "badge": "税 %d" % _fee, "detail": "按货值 5% 照章缴税放行"},
                {
                    "status": "pass" if _pass_t else "risk",
                    "badge": "免税" if _pass_t else "不足",
                    "detail": "贵宾/商队主亮牌免税通过！" if _pass_t else "需本城贵宾(45+)或商队主执照，否则罚 %d 且关系 -2" % _fine,
                },
            ]
        "patrol_contraband":
            var _fee_c: int = _compute_toll_fee(_city, _bag, 0.10, 100, 400, true)
            var _fine_c: int = _compute_toll_fee(_city, _bag, 0.18, 180, 680, true)
            var _pass_c: bool = _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP and _has_caravan_lic
            return [
                {"status": "cost", "disabled": _money < _fee_c, "badge": "税 %d" % _fee_c, "detail": "按稀罕货值 10% 补税，不掉关系"},
                {
                    "status": "pass" if _pass_c else "risk",
                    "badge": "免罚" if _pass_c else "不足",
                    "detail": "贵宾+商队主凭证齐备，免罚过关！" if _pass_c else "需同时具备贵宾与商队主执照，否则罚 %d 且关系 -5" % _fine_c,
                },
            ]
        "bandit_toll":
            var _ransom: int = _compute_toll_fee(_city, _bag, 0.12, 120, 500, false)
            var _power := get_real_team_deterrence()
            var _required := get_bandit_power_required(_bag)
            var _pass_b := _power >= _required
            return [
                {"status": "cost", "disabled": _money < _ransom, "badge": "交 %d" % _ransom, "detail": "按随身货值 12% 破财免灾"},
                {
                    "status": "pass" if _pass_b else "risk",
                    "badge": "够硬" if _pass_b else "不足",
                    "detail": "护卫战力 %d/%d，列阵吓退响马平安过路！" % [_power, _required] if _pass_b else "护卫战力 %d/%d，硬顶会被抢 %d 且士气 -5" % [_power, _required, _ransom * 2],
                },
            ]
        "stranded_merchant":
            var _has_loan: bool = _get_state()["flags"].has("lent_merchant_60")
            var _can_lend: bool = _money >= 60 and not _has_loan
            var _lend_hint: String = "关系 +3 · 声望 +1 · %d 天后可遇到对方还本" % EconomyTrade2Constants.ECHO_DELAY_DAYS
            if not _can_lend:
                _lend_hint = "已有一笔未还借款，可搭手修车 · 关系 +1" if _has_loan else "现金不足 60，仅搭手修车 · 关系 +1"
            return [
                {"status": "cost" if _can_lend else "neutral", "badge": "借 60" if _can_lend else "修车", "detail": _lend_hint},
                {"status": "cost" if _money >= 315 else "risk", "badge": "买 315", "disabled": _money < 315, "detail": "花 315 七折买 2 袋盐（占载重 20）· 关系 -2" if _money >= 315 else "需 315 现款进货，现金不足"},
            ]
        "refugee_aid":
            var _aid: Dictionary = {"status": "risk", "badge": "钱粮不足", "detail": "需要 3 份口粮或 60 德里", "disabled": true}
            if _count_edible_food() >= 3:
                _aid = {"status": "cost", "badge": "分3粮", "detail": "分出背包 3 份口粮 · 关系 +2 · 声望 +2"}
            elif _money >= 60:
                _aid = {"status": "cost", "badge": "花 60", "detail": "背包粮少，花 60 买粮施舍 · 关系 +2 · 声望 +2"}
            return [
                _aid,
                {"status": "neutral", "badge": "绕开", "detail": "不花钱粮 · 队伍士气 -1"},
            ]
        "peer_intel":
            var _ifee: int = _get_peer_intel_fee(_city)
            return [
                {"status": "cost" if _money >= _ifee else "risk", "badge": "花 %d" % _ifee, "detail": "取得真实行情后收费" if _money >= _ifee else "现金不足 %d 德里" % _ifee},
                {"status": "neutral", "badge": "婉拒", "detail": "不花钱 · 平安无事"},
            ]
        "echo_merchant_repay":
            return [
                {"status": "pass", "badge": "还本", "detail": "收回 60 德里本金 · 1 条真行情 · 关系 +2"},
                {"status": "pass", "badge": "美名", "detail": "本金留他 · 声望 +3 · 关系 +5 · 1 条真行情"},
            ]
        _:
            var _out: Array = []
            for _c in _event.get("choices", []):
                _out.append({"status": "neutral", "badge": "选择", "detail": str(_c.get("hint", "")) if (_c is Dictionary) else ""})
            return _out


static func resolve_road_event(_choice_index: int) -> Dictionary:
    _ensure_migrated()
    return EconomyEventUtils.resolve_active_event(_choice_index)


static func _resolve_road_event_internal(_pending: Dictionary, _choice_index: int) -> Dictionary:
    var _id: String = str(_pending.get("id", ""))
    var _city: String = str(_pending.get("near_city_code", ""))
    var _city_name: String = str(_pending.get("near_city_name", "附近城镇"))
    var _bag: Dictionary = summarize_bag()
    var _counts: Dictionary = _bag.get("counts", {})
    var _today: int = int(WSData.get_system_counter())
    var _state: Dictionary = _get_state()
    var _flags: Dictionary = _state.get("flags", {})
    var _rep_tier: int = get_city_rep_tier(_city)
    var _has_caravan_lic: bool = EconomyOrderUtils.get_license_tier() >= EconomyOrderConstants.LICENSE_CARAVAN
    var _money_delta: int = 0
    var _rel_delta: float = 0.0
    var _morale_delta: float = 0.0
    var _summary: String = ""

    match _id:
        "broken_bridge":
            if _choice_index == 0:
                if WSData.get_player_money() < 80:
                    return {"ok": false, "summary": "请民夫架板需要 80 德里。"}
                _money_delta = -80
                _rel_delta = 1.0
                _summary = "付了 %d 德里请民夫架板过桥，%s关系 +1。" % [absi(_money_delta), _city_name]
            else:
                if int(_counts.get(EconomyTrade2Constants.TRAIT_HEAVY, 0)) > 0 or bool(_bag.get("overloaded", false)):
                    _money_delta = -mini(140, WSData.get_player_money())
                    _morale_delta = -3.0
                    _summary = "车重陷入泥道！请人拉出修车花了 %d 德里，队伍疲惫（士气 -3）。" % absi(_money_delta)
                else:
                    _summary = "轻装且未超载，顺着土道平稳绕过了断桥。"

        "damp_cargo":
            if _choice_index == 0:
                if bool(_bag.get("has_rain_cover", false)):
                    _summary = "篷布商车挡住了急雨！一分未花就保住了全部易腐食物。"
                else:
                    if WSData.get_player_money() < 60:
                        return {"ok": false, "summary": "租油布需要 60 德里。"}
                    _money_delta = -60
                    _summary = "花 %d 德里向驿棚租来油布遮雨，货物保质期未受影响。" % absi(_money_delta)
            else:
                var _decayed: Dictionary = _degrade_perishable_food(3)
                var _aff: int = int(_decayed.get("affected", 0))
                var _spoiled: int = int(_decayed.get("spoiled", 0))
                if _aff > 0:
                    _summary = "冒雨赶路，%d 份易腐食物保质期实减 3 天（其中 %d 份当场变质）！" % [_aff, _spoiled]
                else:
                    _summary = "车上没有怕潮的易腐食物，冒雨穿行毫无损失。"

        "toll_check":
            var _fee: int = _compute_toll_fee(_city, _bag, 0.05, 60, 250, false)
            if _choice_index == 0:
                if WSData.get_player_money() < _fee:
                    return {"ok": false, "summary": "现金不足，可选择另一种应对方式。"}
                _money_delta = -_fee
                _summary = "照章缴纳过关税 %d 德里，守卒验单放行。" % absi(_money_delta)
            else:
                if _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP or _has_caravan_lic:
                    _summary = "亮出贵宾信物/商队主执照，关卡守卒查验后免税放行。"
                else:
                    var _fine: int = _compute_toll_fee(_city, _bag, 0.10, 120, 450, false)
                    _money_delta = -mini(_fine, WSData.get_player_money())
                    _rel_delta = -2.0
                    _summary = "凭证不够被按违章补罚 %d 德里，%s关系 -2。" % [absi(_money_delta), _city_name]

        "patrol_contraband":
            var _fee_c: int = _compute_toll_fee(_city, _bag, 0.10, 100, 400, true)
            if _choice_index == 0:
                if WSData.get_player_money() < _fee_c:
                    return {"ok": false, "summary": "现金不足，可选择另一种应对方式。"}
                _money_delta = -_fee_c
                _summary = "按规补缴稀罕货查验税 %d 德里，巡逻队挥手放行。" % absi(_money_delta)
            else:
                if _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP and _has_caravan_lic:
                    _summary = "贵宾身份与商队主执照俱全，税官核对货单后免罚放行。"
                else:
                    var _fine_c: int = _compute_toll_fee(_city, _bag, 0.18, 180, 680, true)
                    _money_delta = -mini(_fine_c, WSData.get_player_money())
                    _rel_delta = -5.0
                    _summary = "周旋不成反被重罚 %d 德里，%s关系 -5。" % [absi(_money_delta), _city_name]

        "bandit_toll":
            var _ransom: int = _compute_toll_fee(_city, _bag, 0.12, 120, 500, false)
            if _choice_index == 0:
                if WSData.get_player_money() < _ransom:
                    return {"ok": false, "summary": "现金不足，可选择另一种应对方式。"}
                _money_delta = -_ransom
                _summary = "留下 %d 德里买路钱，响马收钱退入林中。" % absi(_money_delta)
            else:
                var _power := get_real_team_deterrence()
                if _power >= get_bandit_power_required(_bag):
                    WSData.plus_player_reputation_value(1)
                    _summary = "护卫列阵迎敌（战力 %d），响马掂量后不敢动手自行退走（声望 +1）。" % _power
                else:
                    _money_delta = -mini(_ransom * 2, WSData.get_player_money())
                    _morale_delta = -5.0
                    _summary = "战力不足没能镇住响马，被迫多交 %d 德里才脱身（士气 -5）。" % absi(_money_delta)

        "stranded_merchant":
            if _choice_index == 0:
                if WSData.get_player_money() >= 60 and not _flags.has("lent_merchant_60"):
                    _money_delta = -60
                    _rel_delta = 3.0
                    WSData.plus_player_reputation_value(1)
                    _flags["lent_merchant_60"] = _today
                    _flags["lent_merchant_60_actor"] = EconomyMarketBgConstants.ACTOR_BLUE_BANNER
                    _flags["lent_merchant_60_loc"] = _city
                    if EconomyMarketBgUtils.has_active_state():
                        const StoryUtils = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
                        StoryUtils.on_road_loan_recorded(EconomyMarketBgUtils.get_state(), _today, _city, 60)
                    _summary = "帮忙修车并借出 60 德里给蓝旗阿岚，%s关系 +3、声望 +1，对方约定日后奉还。" % _city_name
                else:
                    _rel_delta = 1.0
                    _summary = "你搭手帮忙抬正车轴，%s关系 +1。" % _city_name
            else:
                if WSData.get_player_money() >= 315:
                    _money_delta = -315
                    _rel_delta = -2.0
                    _add_goods_to_bag("commodity_0008", 2)
                    _summary = "花 315 德里七折收下 2 袋盐入包（请自行找高价城脱手），%s关系 -2。" % _city_name
                else:
                    return {"ok": false, "summary": "购买这批盐需要 315 德里。"}

        "refugee_aid":
            if _choice_index == 0:
                if _consume_edible_food(3):
                    _summary = "从背包分出 3 份口粮接济农人，%s关系 +2、声望 +2。" % _city_name
                elif WSData.get_player_money() >= 60:
                    _money_delta = -60
                    _summary = "留了 60 德里给农人买粮，%s关系 +2、声望 +2。" % _city_name
                else:
                    return {"ok": false, "reason": "insufficient_aid", "summary": "救助需要 3 份口粮或 60 德里。"}
                _rel_delta = 2.0
                WSData.plus_player_reputation_value(2)
            else:
                _morale_delta = -1.0
                _summary = "你挥鞭绕开人群，队伍里有人嘀咕了几句（士气 -1）。"

        "peer_intel":
            if _choice_index == 0:
                var _ifee: int = _get_peer_intel_fee(_city)
                if WSData.get_player_money() >= _ifee:
                    var _ires: Dictionary = _grant_real_road_intel(_city, _ifee)
                    if bool(_ires.get("ok", false)):
                        _money_delta = -_ifee
                        _summary = "花 %d 德里打听到真行情：%s" % [_ifee, str(_ires["text"])]
                    else:
                        _summary = "附近暂无新商情，同行没有收钱。"
                else:
                    _summary = "现金不足 %d 德里，只得目送商队远去。" % _ifee
            else:
                _summary = "谢绝了同行，省下茶水钱继续赶路。"

        "echo_merchant_repay":
            var _was_alan: bool = str(_flags.get("lent_merchant_60_actor", "")) == EconomyMarketBgConstants.ACTOR_BLUE_BANNER
            _flags.erase("lent_merchant_60")
            _flags.erase("lent_merchant_60_actor")
            _flags.erase("lent_merchant_60_loc")
            var _ires2: Dictionary = _grant_real_road_intel(_city, 0)
            var _alan_hint: String = ""
            if EconomyMarketBgUtils.has_active_state():
                var _bg: Dictionary = EconomyMarketBgUtils.get_state()
                var _depot: Dictionary = _bg.get("actors", {}).get(EconomyMarketBgConstants.ACTOR_KRISTALA_DEPOT, {})
                var _depot_need: bool = int(_depot.get("backlog", 0)) >= 2 and int(_depot.get("stock", {}).get(EconomyMarketBgConstants.GOODS_LINEN, 0)) < 2
                if _was_alan or _depot_need:
                    const StoryUtils = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
                    StoryUtils.on_alan_repay_favor_recognized(_bg, _today, _choice_index == 1)
                    if _depot_need:
                        _alan_hint = " 蓝旗阿岚顺口提到：「车轴那回多谢了。我有匹布搁在克里斯塔拉，车场正收修篷料，到城里布告栏报我名字就行。」"
            if _choice_index == 0:
                _money_delta = 60
                _rel_delta = 2.0
                _summary = "收回了当初借出的 60 德里本金，%s关系 +2；对方顺手报了行情：%s%s" % [_city_name, str(_ires2.get("text", "")), _alan_hint]
            else:
                _rel_delta = 5.0
                WSData.plus_player_reputation_value(3)
                _summary = "婉拒了 60 德里本金，声望 +3、%s关系 +5；对方报了行情：%s%s" % [_city_name, str(_ires2.get("text", "")), _alan_hint]

        _:
            _summary = "路遇已处理完毕。"

    _state["flags"] = _flags
    if _money_delta != 0:
        WSData.update_money(_money_delta, true)
        if _money_delta > 0:
            EconomyUtils.record_income(_money_delta, EconomyConstants.CATEGORY_OTHER_INCOME)
            GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
        else:
            EconomyUtils.record_spend(-_money_delta, EconomyConstants.CATEGORY_OTHER_SPEND)

    if not is_zero_approx(_rel_delta) and not StringUtils.is_empty(_city):
        _change_city_relation(_city, _rel_delta)

    if not is_zero_approx(_morale_delta):
        _apply_morale_delta(_morale_delta)

    _state["resolved_count"] = int(_state.get("resolved_count", 0)) + 1
    return {
        "ok": true,
        "id": _id,
        "choice_index": _choice_index,
        "money_delta": _money_delta,
        "rel_delta": int(_rel_delta),
        "morale_delta": _morale_delta,
        "summary": _summary,
    }


static func _apply_morale_delta(_delta: float) -> void:
    if not WSData.player_data.has("morale"):
        return
    var _next: float = clampf(float(WSData.player_data.get("morale", 60.0)) + _delta, 0.0, 100.0)
    WSData.update_player_morale(_next)


static func _add_goods_to_bag(_uid: String, _count: int) -> void:
    if StringUtils.is_empty(_uid) or _count <= 0:
        return
    var _raw = WSData.player_data.get("goods", [])
    var _copy: Array = _raw.duplicate(true) if (_raw is Array) else []
    _copy.append({"item": {"uid": _uid}, "count": _count})
    WSData.save_my_goods(GoodsUtils.organize_goods(_copy))


static func _count_edible_food() -> int:
    var _raw = WSData.player_data.get("goods", [])
    if not (_raw is Array):
        return 0
    var _total: int = 0
    for _entry in _raw:
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item")
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        if bool(BSFoodData.food_list.get(_uid, {}).get("edible", false)):
            _total += maxi(0, int(_entry.get("count", 0)))
    return _total


# 口粮足额时才提交背包变动。
static func _consume_edible_food(_need: int) -> bool:
    if _need <= 0:
        return false
    var _raw = WSData.player_data.get("goods", [])
    if not (_raw is Array):
        return false
    var _copy: Array = _raw.duplicate(true)
    var _taken: int = 0
    for _entry in _copy:
        if _taken >= _need:
            break
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item")
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        if not bool(BSFoodData.food_list.get(_uid, {}).get("edible", false)):
            continue
        var _cnt: int = int(_entry.get("count", 0))
        var _use: int = mini(_cnt, _need - _taken)
        if _use <= 0:
            continue
        _entry["count"] = _cnt - _use
        if _entry.get("detail") is Array:
            var _det: Array = _entry["detail"]
            for _k in range(_use):
                if not _det.is_empty():
                    _det.pop_back()
        _taken += _use
    if _taken == _need:
        WSData.save_my_goods(GoodsUtils.organize_goods(_copy))
        return true
    return false


# 真实减少背包内所有易腐食物的 shelf_life（遵循原版 FoodUtils 变质规则）
static func _degrade_perishable_food(_days: int) -> Dictionary:
    var _raw = WSData.player_data.get("goods", [])
    if not (_raw is Array) or _days <= 0:
        return {"affected": 0, "spoiled": 0}
    var _copy: Array = _raw.duplicate(true)
    var _affected: int = 0
    var _spoiled: int = 0
    for _entry in _copy:
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item")
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        if not BSFoodData.food_list.has(_uid):
            continue
        var _fdef: Dictionary = BSFoodData.food_list[_uid]
        var _base_sl: int = int(_fdef.get("shelf_life", -1))
        if _base_sl <= 0:
            continue
        var _cnt: int = int(_entry.get("count", 0))
        if _cnt <= 0:
            continue
        # 若旧条目没有 detail，按原版默认保质期补齐
        if not (_entry.get("detail") is Array) or (_entry["detail"] as Array).is_empty():
            var _init_det: Array = []
            for _j in range(_cnt):
                _init_det.append({"consumption": int(_fdef.get("consumption", 10)), "shelf_life": float(_base_sl)})
            _entry["detail"] = _init_det
        var _det: Array = _entry["detail"]
        for _idx in range(_det.size() - 1, -1, -1):
            var _d = _det[_idx]
            if not (_d is Dictionary):
                continue
            _affected += 1
            var _next_sl: float = float(_d.get("shelf_life", float(_base_sl))) - float(_days)
            _d["shelf_life"] = _next_sl
            if _next_sl <= 0.0:
                _spoiled += 1
                _entry["count"] = maxi(int(_entry.get("count", 0)) - 1, 0)
                _det.remove_at(_idx)
                if not GlobalPlayerConfig.is_auto_discard_expired_food and _fdef.has("expired_food"):
                    GoodsUtils.add_goods(_copy, str(_fdef["expired_food"]), 1)
    if _affected > 0:
        WSData.save_my_goods(GoodsUtils.organize_goods(_copy))
    return {"affected": _affected, "spoiled": _spoiled}


# 100% 真实行情（走 EconomyPriceUtils 校验，绝不编造假价）
static func _grant_real_road_intel(_origin_city: String, _fee: int = 0) -> Dictionary:
    var _here: String = _origin_city if not StringUtils.is_empty(_origin_city) else find_nearest_city_code()
    var _uids: Array = []
    var _carried: Dictionary = EconomyPriceUtils.get_carried_commodity_count_dic()
    for _k in _carried.keys():
        _uids.append(str(_k))
    for _k in BSCommodityData.commodity_list.keys():
        var _s: String = str(_k)
        if not _uids.has(_s):
            _uids.append(_s)

    var _best_row: Dictionary = {}
    var _best_uid: String = ""
    var _best_diff: float = -1.0
    var _kind: String = EconomyIntelUtils.KIND_SELL

    if not StringUtils.is_empty(_here):
        for _uid: String in _uids:
            for _row in EconomyPriceUtils.get_best_sell_location_list(_here, _uid, 3):
                var _diff: float = float(_row.get("diff_ratio", 0.0)) + (0.15 if _carried.has(_uid) else 0.0)
                if _diff > _best_diff:
                    _best_diff = _diff
                    _best_row = _row
                    _best_uid = _uid

    if _best_row.is_empty() and not StringUtils.is_empty(_here):
        for _uid: String in _uids:
            for _row in EconomyPriceUtils.get_best_buy_location_list(_here, _uid, 3):
                var _diff: float = float(_row.get("diff_ratio", 0.0))
                if _diff > _best_diff:
                    _best_diff = _diff
                    _best_row = _row
                    _best_uid = _uid
                    _kind = EconomyIntelUtils.KIND_BUY

    if _best_row.is_empty():
        var _best_price: int = -1
        for _c: String in EconomyPriceUtils.get_grocery_location_code_list():
            if _c == _here or LocationUtils.get_location_type(_c) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
                continue
            if not LocationUtils.has_resolved_location_name(_c):
                continue
            for _uid: String in _uids:
                if not LocationUtils.has_real_grocery_price(_c, _uid):
                    continue
                var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_c, _uid, 1)
                var _sp: int = EconomyPriceUtils.get_sell_unit_price(_uid, _ratio)
                if _sp > _best_price:
                    _best_price = _sp
                    _best_uid = _uid
                    _kind = EconomyIntelUtils.KIND_SELL
                    _best_row = {"location_code": _c, "name": WSLocationData.get_location_name(_c), "sell_price": _sp}

    if _best_row.is_empty():
        return {"ok": false, "text": "各城近期行市平稳，暂无新商情。"}

    var _target_city: String = str(_best_row.get("location_code", ""))
    var _target_name: String = str(_best_row.get("name", WSLocationData.get_location_name(_target_city)))
    var _price: int = int(_best_row.get("sell_price", 0)) if _kind == EconomyIntelUtils.KIND_SELL else int(_best_row.get("buy_price", 0))
    var _gname: String = EconomyPriceUtils.get_goods_name(_best_uid)

    EconomyIntelUtils.add_intel({
        "kind": _kind,
        "location_code": _target_city,
        "commodity_uid": _best_uid,
        "price": _price,
        "hint": "",
        "day": int(WSData.get_system_counter()),
        "source": EconomyIntelUtils.SOURCE_CONVOY,
        "fee": _fee,
    })
    EconomyIntelUtils.mark_market_known(_target_city)
    var _verb: String = "收购" if _kind == EconomyIntelUtils.KIND_SELL else "进价"
    return {
        "ok": true,
        "location_code": _target_city,
        "commodity_uid": _best_uid,
        "price": _price,
        "text": "%s %s %s %d 德里（已入情报册）" % [_target_name, _verb, _gname, _price],
    }


# 每日世界钩子（MWorldScene 每日链末尾调用，不新建 Timer）
static func on_day_pass() -> bool:
    _ensure_migrated()
    var _today: int = int(WSData.get_system_counter())
    _decay_city_relations(_today)
    EconomyEventUtils.expire_stale_events(_today)

    if EconomyEventUtils.has_active_event():
        return false
    if not EconomyEventUtils.is_world_idle_for_event():
        return false

    var _team = WSData.get_player_team_node()
    if _team == null or not is_instance_valid(_team) or not _team.is_visible_in_tree():
        return false

    # 到期还款与随机路遇独立，即使玩家已经卖掉全部货物也能收回本金。
    var _echo_id: String = _pick_ready_echo_id(_today)
    if _echo_id != "":
        return not trigger_road_event(_echo_id).is_empty()

    var _state: Dictionary = _get_state()
    if bool(_state.get("trip_event_fired", false)):
        return false
    var _last_day: int = int(_state.get("last_event_day", -100))
    if (_today - _last_day) < EconomyTrade2Constants.ROAD_EVENT_COOLDOWN_DAYS:
        return false

    var _bag: Dictionary = summarize_bag()
    if int(_bag.get("cargo_count", 0)) <= 0:
        return false

    var _chance: float = EconomyTrade2Constants.ROAD_EVENT_BASE_CHANCE
    if int((_bag.get("counts", {}) as Dictionary).get(EconomyTrade2Constants.TRAIT_CONTRABAND, 0)) > 0:
        _chance += EconomyTrade2Constants.ROAD_EVENT_CONTRABAND_BONUS
    if bool(_bag.get("overloaded", false)):
        _chance += EconomyTrade2Constants.ROAD_EVENT_OVERLOAD_BONUS

    if _next_randf() > _chance:
        return false

    trigger_road_event("", find_nearest_city_code())
    return true


# ================================================================== 5. M6 队伍单兵成本对比（嵌进原版账本明细）

static func get_team_unit_cost_summary() -> Dictionary:
    var _all = WSData.get_player_team_simple_json_list()
    var _all_arr: Array = _all if (_all is Array) else []
    var _regular_arr: Array = EconomyHireUtils.filter_non_temp_soldiers(_all_arr)
    var _count: int = _regular_arr.size()
    var _temp_count: int = maxi(_all_arr.size() - _count, 0)
    var _total_wage: int = 0
    if _count > 0:
        _total_wage = int(TeamUtils.get_wages_by_simple_json_list(_regular_arr, TeamConfig.WAGES_INTERVAL_DAYS))
    var _temp_rent: int = EconomyHireUtils.get_temp_wages_interval()
    var _avg_cost: int = int(round(float(_total_wage) / float(maxi(_count, 1)))) if _count > 0 else 0
    var _total_cycle: int = _total_wage + _temp_rent
    var _daily_breakeven: int = int(ceil(float(_total_cycle) / float(TeamConfig.WAGES_INTERVAL_DAYS))) if _total_cycle > 0 else 0
    return {
        "soldier_count": _count,
        "temp_soldier_count": _temp_count,
        "cycle_wage": _total_wage,
        "temp_rent": _temp_rent,
        "total_cycle_cost": _total_cycle,
        "avg_per_soldier": _avg_cost,
        "daily_breakeven": _daily_breakeven,
    }
