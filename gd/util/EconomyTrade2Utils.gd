# 经营支柱 M4 行商 2.0（v2 重置润色版）：核心逻辑
#
# 硬规则：
#   - 所有持久化数据放 WSData.economy_data（v2 懒迁移，兼容空老存档与 v1 存档，不改 WSData.gd）
#   - 计时只用 WSData.system_counter，不新建 Timer，不新增 autoload
#   - 钱只走 WSData.get_player_money() / WSData.update_money()
#   - 绝不调用全局 randf()/randi()（独立 RandomNumberGenerator，零污染战斗 RNG 序列）
#   - 绝不向 EconomyPriceUtils.get_price_modifiers() 写入风口（保护原版/EconTradeE2ETest 基线）
#   - 所有返点/连赚/配货词条/风口加成仅在「跨城盈利一趟结算」时按净利发放并封顶，杜绝原地刷钱
class_name EconomyTrade2Utils
extends RefCounted

# 独立随机器，避免影响原版战斗/世界的全局 RNG 序列
static var _rng: RandomNumberGenerator = null

# 可扩展注册表（供后续 M14/M16/M18 动态挂载新改装件或新事件）
static var _extra_mods: Array = []
static var _extra_events: Dictionary = {}


static func _get_rng() -> RandomNumberGenerator:
    if _rng == null:
        _rng = RandomNumberGenerator.new()
        _rng.randomize()
    return _rng


static func _next_randf() -> float:
    return _get_rng().randf()


static func _next_randi_range(_from: int, _to: int) -> int:
    if _to <= _from:
        return _from
    return _get_rng().randi_range(_from, _to)


# 供测试重置运行时扩展注册表（不影响存档）
static func clear_custom_registries() -> void:
    _extra_mods.clear()
    _extra_events.clear()


static func register_caravan_mod(_def: Dictionary) -> bool:
    var _id: String = str(_def.get("id", ""))
    if StringUtils.is_empty(_id) or not get_caravan_mod_def(_id).is_empty():
        return false
    _extra_mods.append(_def.duplicate(true))
    return true


static func register_event_def(_def: Dictionary) -> bool:
    var _id: String = str(_def.get("id", ""))
    if StringUtils.is_empty(_id) or EconomyTrade2Constants.ROAD_EVENTS.has(_id) or _extra_events.has(_id):
        return false
    _extra_events[_id] = _def.duplicate(true)
    return true


# ================================================================== 0. 存档迁移与基础读取

static func _ensure_migrated() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    var _ver: int = int(_data.get(EconomyTrade2Constants.FIELD_VERSION, 0))
    var _has_legacy_pending: bool = false
    var _legacy_ev = _data.get(EconomyTrade2Constants.FIELD_ROAD_EVENT)
    if _legacy_ev is Dictionary and _legacy_ev.get("pending") is Dictionary and not (_legacy_ev["pending"] as Dictionary).is_empty():
        _has_legacy_pending = true

    if _ver >= EconomyTrade2Constants.DATA_VERSION and not _has_legacy_pending:
        return _data

    var _now_period: int = EconomyUtils.get_period_index()

    # 1. 车队结构补齐（老存档不补扣历史维护费）
    if not (_data.get(EconomyTrade2Constants.FIELD_CARAVAN) is Dictionary):
        _data[EconomyTrade2Constants.FIELD_CARAVAN] = {}
    var _caravan: Dictionary = _data[EconomyTrade2Constants.FIELD_CARAVAN]
    _caravan[EconomyTrade2Constants.CARAVAN_KEY_LEVEL] = clampi(
        int(_caravan.get(EconomyTrade2Constants.CARAVAN_KEY_LEVEL, 0)),
        0, EconomyTrade2Constants.CARAVAN_MAX_LEVEL
    )
    if not (_caravan.get(EconomyTrade2Constants.CARAVAN_KEY_MODS) is Array):
        _caravan[EconomyTrade2Constants.CARAVAN_KEY_MODS] = []
    if not _caravan.has(EconomyTrade2Constants.CARAVAN_KEY_FREE_FILLED):
        _caravan[EconomyTrade2Constants.CARAVAN_KEY_FREE_FILLED] = (_caravan[EconomyTrade2Constants.CARAVAN_KEY_MODS] as Array).size()
    if not _caravan.has(EconomyTrade2Constants.CARAVAN_KEY_LAST_UPKEEP_PERIOD):
        _caravan[EconomyTrade2Constants.CARAVAN_KEY_LAST_UPKEEP_PERIOD] = _now_period
    _data[EconomyTrade2Constants.FIELD_CARAVAN] = _caravan

    # 2. 状态结构补齐
    var _state: Dictionary = _init_state_dict(_data.get(EconomyTrade2Constants.FIELD_STATE))

    # 3. 迁移 v1 的 trade2_road_event -> EconomyEventUtils 共享队列
    if _legacy_ev is Dictionary:
        if _legacy_ev.has("last_day") and int(_state.get("last_event_day", -100)) == -100:
            _state["last_event_day"] = int(_legacy_ev.get("last_day", -100))
        if int(_legacy_ev.get("trigger_count", 0)) > int(_state.get("trigger_count", 0)):
            _state["trigger_count"] = int(_legacy_ev.get("trigger_count", 0))
        if int(_legacy_ev.get("resolved_count", 0)) > int(_state.get("resolved_count", 0)):
            _state["resolved_count"] = int(_legacy_ev.get("resolved_count", 0))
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
            _legacy_ev["pending"] = {}
            _legacy_ev["deferred"] = false
            _data[EconomyTrade2Constants.FIELD_ROAD_EVENT] = _legacy_ev

    _data[EconomyTrade2Constants.FIELD_STATE] = _state
    _data[EconomyTrade2Constants.FIELD_VERSION] = EconomyTrade2Constants.DATA_VERSION
    return _data


static func _init_state_dict(_raw) -> Dictionary:
    var _s: Dictionary = _raw if (_raw is Dictionary) else {}
    if not _s.has("risk"):
        _s["risk"] = 0
    if not (_s.get("risk_cool_day") is Dictionary):
        _s["risk_cool_day"] = {}
    if not _s.has("streak"):
        _s["streak"] = 0
    if not _s.has("best_streak"):
        _s["best_streak"] = 0
    if not _s.has("last_buy_city"):
        _s["last_buy_city"] = ""
    if not _s.has("last_sell_city"):
        _s["last_sell_city"] = ""
    if not _s.has("total_bonus_earned"):
        _s["total_bonus_earned"] = 0
    if not _s.has("total_trips_won"):
        _s["total_trips_won"] = 0
    if not (_s.get("trip_snapshot") is Dictionary):
        _s["trip_snapshot"] = {}
    if not (_s.get("trip_sold_goods") is Dictionary):
        _s["trip_sold_goods"] = {}
    if not _s.has("hidden_box_used"):
        _s["hidden_box_used"] = false
    if not (_s.get("flags") is Dictionary):
        _s["flags"] = {}
    if not (_s.get("guild_intel_day") is Dictionary):
        _s["guild_intel_day"] = {}
    if not _s.has("last_event_day"):
        _s["last_event_day"] = -100
    if not _s.has("trigger_count"):
        _s["trigger_count"] = 0
    if not _s.has("resolved_count"):
        _s["resolved_count"] = 0
    if not (_s.get("last_bonus_info") is Dictionary):
        _s["last_bonus_info"] = {}
    return _s


static func _get_caravan_store() -> Dictionary:
    var _data: Dictionary = _ensure_migrated()
    if not (_data.get(EconomyTrade2Constants.FIELD_CARAVAN) is Dictionary):
        _data[EconomyTrade2Constants.FIELD_CARAVAN] = {
            EconomyTrade2Constants.CARAVAN_KEY_LEVEL: 0,
            EconomyTrade2Constants.CARAVAN_KEY_MODS: [],
            EconomyTrade2Constants.CARAVAN_KEY_FREE_FILLED: 0,
            EconomyTrade2Constants.CARAVAN_KEY_LAST_UPKEEP_PERIOD: EconomyUtils.get_period_index(),
        }
    return _data[EconomyTrade2Constants.FIELD_CARAVAN]


static func _get_state_store() -> Dictionary:
    var _data: Dictionary = _ensure_migrated()
    _data[EconomyTrade2Constants.FIELD_STATE] = _init_state_dict(_data.get(EconomyTrade2Constants.FIELD_STATE))
    return _data[EconomyTrade2Constants.FIELD_STATE]


static func _get_rep_store() -> Dictionary:
    var _data: Dictionary = _ensure_migrated()
    if not (_data.get(EconomyTrade2Constants.FIELD_CITY_REP) is Dictionary):
        _data[EconomyTrade2Constants.FIELD_CITY_REP] = {}
    return _data[EconomyTrade2Constants.FIELD_CITY_REP]


static func _safe_add_message(_msg_enum: Dictionary, _args: Array = []) -> void:
    if GlobalMessageInterface != null and is_instance_valid(GlobalMessageInterface):
        GlobalMessageInterface.add_message(_msg_enum, _args)


# ================================================================== 1. 货物性格与整车配货词条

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


static func _empty_trait_counts() -> Dictionary:
    return {
        EconomyTrade2Constants.TRAIT_HEAVY: 0,
        EconomyTrade2Constants.TRAIT_LIGHT: 0,
        EconomyTrade2Constants.TRAIT_PERISHABLE: 0,
        EconomyTrade2Constants.TRAIT_CONTRABAND: 0,
        EconomyTrade2Constants.TRAIT_NORMAL: 0,
    }


static func summarize_goods_array(_goods_list) -> Dictionary:
    var _counts: Dictionary = _empty_trait_counts()
    var _total_cargo_count: int = 0
    var _total_weight: float = 0.0
    if _goods_list is Array:
        for _entry in _goods_list:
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
            var _json = GlobalBsPart.bs_part_dic.get(_uid)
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


static func summarize_uid_count_dic(_uid_counts: Dictionary) -> Dictionary:
    var _counts: Dictionary = _empty_trait_counts()
    var _total_cargo_count: int = 0
    var _total_weight: float = 0.0
    for _k in _uid_counts.keys():
        var _uid: String = str(_k)
        var _cnt: int = int(_uid_counts.get(_k, 0))
        if _cnt <= 0 or StringUtils.is_empty(_uid):
            continue
        var _is_commodity: bool = BSCommodityData.commodity_list.has(_uid)
        var _is_food: bool = BSFoodData.food_list.has(_uid)
        var _json = GlobalBsPart.bs_part_dic.get(_uid)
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


static func get_bag_trait_summary() -> Dictionary:
    return summarize_goods_array(WSData.player_data.get("goods", []))


# 评估当前（或给定）货物性格计数点亮的配货词条（最多 2 条）与最接近的下一条提示
static func evaluate_combos(_counts: Dictionary) -> Dictionary:
    var _heavy: int = int(_counts.get(EconomyTrade2Constants.TRAIT_HEAVY, 0))
    var _light: int = int(_counts.get(EconomyTrade2Constants.TRAIT_LIGHT, 0))
    var _perish: int = int(_counts.get(EconomyTrade2Constants.TRAIT_PERISHABLE, 0))
    var _contra: int = int(_counts.get(EconomyTrade2Constants.TRAIT_CONTRABAND, 0))
    var _distinct: int = 0
    if _heavy > 0:
        _distinct += 1
    if _light > 0:
        _distinct += 1
    if _perish > 0:
        _distinct += 1
    if _contra > 0:
        _distinct += 1

    var _matched: Array = []
    var _best_missing: int = 99
    var _next_hint: String = ""

    for _def: Dictionary in EconomyTrade2Constants.COMBO_DEFS:
        var _cid: String = str(_def.get("id", ""))
        var _ok: bool = false
        var _missing: int = 99
        var _hint: String = ""
        match _cid:
            EconomyTrade2Constants.COMBO_SMUGGLER_BET:
                _ok = _contra >= 2
                _missing = maxi(2 - _contra, 0)
                if _contra > 0 and not _ok:
                    _hint = "再带 %d 件稀罕货点亮「豪赌珍货」（+16%% 净利）" % _missing
            EconomyTrade2Constants.COMBO_FRESH_RUSH:
                _ok = _perish >= 3
                _missing = maxi(3 - _perish, 0)
                if _perish > 0 and not _ok:
                    _hint = "再带 %d 件易腐货点亮「鲜货急送」（5 天内 +10%%）" % _missing
            EconomyTrade2Constants.COMBO_HEAVY_BULK:
                _ok = _heavy >= 4
                _missing = maxi(4 - _heavy, 0)
                if not _ok:
                    _hint = "再带 %d 件重货点亮「重装大宗」（+6%% 净利）" % _missing
            EconomyTrade2Constants.COMBO_GRAND_VARIETY:
                _ok = _distinct >= 3
                _missing = maxi(3 - _distinct, 0)
                if _distinct > 0 and not _ok:
                    _hint = "再凑 %d 种不同性格点亮「百货全席」（商誉 +50%%）" % _missing
            EconomyTrade2Constants.COMBO_SWIFT_SILK:
                _ok = _light >= 3 and _heavy == 0
                if _heavy == 0:
                    _missing = maxi(3 - _light, 0)
                    if not _ok:
                        _hint = "再带 %d 件轻货点亮「轻骑快马」（商誉 +25%%）" % _missing
        if _ok:
            _matched.append(_def)
        elif not StringUtils.is_empty(_hint) and _missing < _best_missing:
            _best_missing = _missing
            _next_hint = _hint

    if _matched.size() > EconomyTrade2Constants.MAX_ACTIVE_COMBOS:
        _matched.resize(EconomyTrade2Constants.MAX_ACTIVE_COMBOS)
    if _matched.size() >= EconomyTrade2Constants.MAX_ACTIVE_COMBOS:
        _next_hint = "已点满 2 条配货词条！"
    elif StringUtils.is_empty(_next_hint):
        _next_hint = "带上 4 件重货或 3 件轻货即可自动点亮配货词条"
    return {"active": _matched, "next_hint": _next_hint}


static func get_active_combos(_counts: Dictionary = {}) -> Array:
    var _c: Dictionary = _counts if not _counts.is_empty() else get_bag_trait_summary().get("counts", {})
    return evaluate_combos(_c).get("active", [])


static func has_active_combo(_combo_id: String, _counts: Dictionary = {}) -> bool:
    for _def in get_active_combos(_counts):
        if _def is Dictionary and str(_def.get("id", "")) == _combo_id:
            return true
    return false


# ================================================================== 2. 车队升级、改装件与维护费

static func get_caravan_level() -> int:
    var _lv: int = int(_get_caravan_store().get(EconomyTrade2Constants.CARAVAN_KEY_LEVEL, 0))
    return clampi(_lv, 0, EconomyTrade2Constants.CARAVAN_MAX_LEVEL)


static func set_caravan_level(_level: int) -> void:
    var _store: Dictionary = _get_caravan_store()
    _store[EconomyTrade2Constants.CARAVAN_KEY_LEVEL] = clampi(_level, 0, EconomyTrade2Constants.CARAVAN_MAX_LEVEL)
    _refresh_player_team_inventory()


static func get_caravan_tier_info(_level: int = -1) -> Dictionary:
    var _lv: int = get_caravan_level() if _level < 0 else clampi(_level, 0, EconomyTrade2Constants.CARAVAN_MAX_LEVEL)
    return EconomyTrade2Constants.CARAVAN_TIERS[_lv]


static func get_all_caravan_mods() -> Array:
    var _out: Array = []
    for _m in EconomyTrade2Constants.CARAVAN_MODS:
        _out.append(_m)
    for _m in _extra_mods:
        _out.append(_m)
    return _out


static func get_caravan_mod_def(_mod_id: String) -> Dictionary:
    for _m in EconomyTrade2Constants.CARAVAN_MODS:
        if str(_m.get("id", "")) == _mod_id:
            return _m
    for _m in _extra_mods:
        if str(_m.get("id", "")) == _mod_id:
            return _m
    return {}


static func get_mod_slot_count(_level: int = -1) -> int:
    return int(get_caravan_tier_info(_level).get("mod_slots", 0))


static func get_equipped_mods() -> Array:
    var _raw = _get_caravan_store().get(EconomyTrade2Constants.CARAVAN_KEY_MODS, [])
    var _slots: int = get_mod_slot_count()
    var _out: Array = []
    if _raw is Array:
        for _id in _raw:
            var _s: String = str(_id)
            if not StringUtils.is_empty(_s) and not get_caravan_mod_def(_s).is_empty() and not _out.has(_s):
                _out.append(_s)
            if _out.size() >= _slots:
                break
    return _out


static func has_caravan_mod(_mod_id: String) -> bool:
    return get_equipped_mods().has(_mod_id)


static func get_mod_equip_cost(_slot_index: int = -1) -> int:
    var _store: Dictionary = _get_caravan_store()
    var _slots: int = get_mod_slot_count()
    if _slots <= 0:
        return -1
    var _mods: Array = get_equipped_mods()
    var _free_filled: int = int(_store.get(EconomyTrade2Constants.CARAVAN_KEY_FREE_FILLED, 0))
    var _target: int = _slot_index if _slot_index >= 0 else (_mods.size() if _mods.size() < _slots else 0)
    if _target >= _mods.size() and _free_filled < _slots:
        return 0
    return EconomyTrade2Constants.MOD_SWAP_COST


static func equip_caravan_mod(_mod_id: String, _slot_index: int = -1) -> Dictionary:
    var _def: Dictionary = get_caravan_mod_def(_mod_id)
    if _def.is_empty():
        return {"ok": false, "reason": "未知改装件"}
    var _slots: int = get_mod_slot_count()
    if _slots <= 0:
        return {"ok": false, "reason": "升至 Lv.2 木轮货车解锁第 1 个改装槽"}
    var _store: Dictionary = _get_caravan_store()
    var _mods: Array = get_equipped_mods()
    if _mods.has(_mod_id):
        return {"ok": false, "reason": "已装配该改装件"}
    var _target: int = _slot_index if _slot_index >= 0 else (_mods.size() if _mods.size() < _slots else 0)
    if _target < 0 or _target >= _slots:
        return {"ok": false, "reason": "槽位编号无效"}

    var _cost: int = get_mod_equip_cost(_target)
    if _cost > 0:
        if WSData.get_player_money() < _cost:
            return {"ok": false, "reason": "更换需 %d 德里，现金不足" % _cost, "cost": _cost}
        if not WSData.update_money(-_cost, true):
            return {"ok": false, "reason": "扣款失败", "cost": _cost}
        EconomyUtils.record_spend(_cost, EconomyConstants.CATEGORY_OTHER_SPEND)
    else:
        _store[EconomyTrade2Constants.CARAVAN_KEY_FREE_FILLED] = int(
            _store.get(EconomyTrade2Constants.CARAVAN_KEY_FREE_FILLED, 0)
        ) + 1

    if _target < _mods.size():
        _mods[_target] = _mod_id
    else:
        _mods.append(_mod_id)
    _store[EconomyTrade2Constants.CARAVAN_KEY_MODS] = _mods
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    _refresh_player_team_inventory()
    return {
        "ok": true,
        "mod_id": _mod_id,
        "name": str(_def.get("name", "")),
        "slot": _target,
        "cost": _cost,
    }


static func unequip_caravan_mod(_slot_index: int) -> Dictionary:
    var _store: Dictionary = _get_caravan_store()
    var _mods: Array = get_equipped_mods()
    if _slot_index < 0 or _slot_index >= _mods.size():
        return {"ok": false, "reason": "该槽位为空"}
    var _removed: String = str(_mods[_slot_index])
    _mods.remove_at(_slot_index)
    _store[EconomyTrade2Constants.CARAVAN_KEY_MODS] = _mods
    _refresh_player_team_inventory()
    return {"ok": true, "removed": _removed}


static func get_extra_carrying_capacity() -> int:
    var _base: int = int(get_caravan_tier_info().get("extra_capacity", 0))
    if has_caravan_mod(EconomyTrade2Constants.MOD_IRON_WHEELS):
        _base += 200
    return _base


static func get_caravan_speed_reduction() -> float:
    return float(get_caravan_tier_info().get("speed_reduction", 0.25))


static func get_caravan_escort_power() -> int:
    var _base: int = int(get_caravan_tier_info().get("escort_power", 0))
    if has_caravan_mod(EconomyTrade2Constants.MOD_CROSSBOW_RACK):
        _base += 35
    return _base


static func get_caravan_upkeep() -> int:
    var _base: int = int(get_caravan_tier_info().get("upkeep", 0))
    if _base <= 0:
        return 0
    if has_caravan_mod(EconomyTrade2Constants.MOD_ABACUS_BOX):
        return int(round(float(_base) * 0.6))
    return _base


# 供后续 M16 远征商队等模块读取的只读车队画像
static func get_caravan_profile() -> Dictionary:
    var _lv: int = get_caravan_level()
    var _tier: Dictionary = get_caravan_tier_info(_lv)
    return {
        "level": _lv,
        "name": str(_tier.get("name", "")),
        "extra_capacity": get_extra_carrying_capacity(),
        "speed_reduction": get_caravan_speed_reduction(),
        "escort_power": get_caravan_escort_power(),
        "upkeep_per_cycle": get_caravan_upkeep(),
        "mod_slots": get_mod_slot_count(_lv),
        "mods": get_equipped_mods(),
        "rep_gain_mult": get_rep_gain_multiplier(),
        "risk_gain_mult": get_risk_mod_multiplier(),
    }


static func get_rep_gain_multiplier() -> float:
    var _mult: float = 1.0
    if get_caravan_level() >= 3:
        _mult += 0.30
    if has_caravan_mod(EconomyTrade2Constants.MOD_GUILD_SIGN):
        _mult += 0.35
    return _mult


static func get_risk_mod_multiplier() -> float:
    if has_caravan_mod(EconomyTrade2Constants.MOD_RAIN_TARP):
        return 0.75
    return 1.0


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
    return LocationUtils.get_location_type(_location_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY


static func _refresh_player_team_inventory() -> void:
    WSData.mark_player_team_info_dirty()
    var _team_node = WSData.get_player_team_node()
    if _team_node != null and is_instance_valid(_team_node):
        var _ti = _team_node.get("team_info")
        if _ti != null:
            if _ti.has_method("_handle_inventory_data"):
                _ti._handle_inventory_data()
            if _ti.has_method("_refresh_speed_field"):
                _ti._refresh_speed_field()


static func _charge_upkeep_if_needed() -> int:
    var _store: Dictionary = _get_caravan_store()
    var _now_period: int = EconomyUtils.get_period_index()
    var _last_period: int = int(_store.get(EconomyTrade2Constants.CARAVAN_KEY_LAST_UPKEEP_PERIOD, _now_period))
    if _now_period <= _last_period:
        return 0
    _store[EconomyTrade2Constants.CARAVAN_KEY_LAST_UPKEEP_PERIOD] = _now_period
    var _upkeep: int = get_caravan_upkeep()
    if _upkeep <= 0:
        return 0
    var _paid: int = mini(_upkeep, WSData.get_player_money())
    if _paid <= 0:
        return 0
    WSData.update_money(-_paid, false)
    EconomyUtils.record_spend(_paid, EconomyConstants.CATEGORY_OTHER_SPEND)
    _safe_add_message(
        MessageConstants.MESSAGE_ENUM.TRADE2_UPKEEP,
        [str(get_caravan_tier_info().get("name", "车队")), _paid]
    )
    return _paid


# ================================================================== 3. 城市商人信誉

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
    var _tier: int = get_city_rep_tier(_location_code)
    var _base: float = float(get_city_rep_tier_info(_location_code).get("rebate_ratio", 0.0))
    if _tier >= EconomyTrade2Constants.REP_TIER_REGULAR and has_caravan_mod(EconomyTrade2Constants.MOD_GUILD_SIGN):
        _base += 0.02
    return _base


static func get_intel_fee_multiplier(_location_code: String) -> float:
    if StringUtils.is_empty(_location_code):
        return 1.0
    return float(get_city_rep_tier_info(_location_code).get("intel_fee_mult", 1.0))


# 供后续 M10/M13/M18 读取的只读城市商誉快照
static func get_city_rep_snapshot(_location_code: String) -> Dictionary:
    var _info: Dictionary = get_city_rep_tier_info(_location_code)
    return {
        "location_code": _location_code,
        "location_name": WSLocationData.get_location_name(_location_code) if not StringUtils.is_empty(_location_code) else "",
        "score": get_city_rep_score(_location_code),
        "tier": int(_info.get("tier", 0)),
        "tier_name": str(_info.get("name", "陌生人")),
        "rebate_ratio": get_rebate_ratio(_location_code),
        "intel_fee_mult": get_intel_fee_multiplier(_location_code),
        "upgrade_cost_mult": float(_info.get("upgrade_cost_mult", 1.0)),
    }


static func add_city_rep(_location_code: String, _delta: int, _apply_mult: bool = true) -> Dictionary:
    if StringUtils.is_empty(_location_code):
        return {"old_score": 0, "new_score": 0, "old_tier": 0, "new_tier": 0, "real_delta": 0}
    var _store: Dictionary = _get_rep_store()
    var _entry: Dictionary = _store.get(_location_code, {})
    if not (_entry is Dictionary):
        _entry = {}
    var _old_score: int = clampi(int(_entry.get(EconomyTrade2Constants.REP_KEY_SCORE, 0)), 0, EconomyTrade2Constants.REP_MAX_SCORE)
    var _old_tier: int = get_city_rep_tier(_location_code)
    var _real_delta: int = _delta
    if _delta > 0 and _apply_mult:
        _real_delta = int(ceil(float(_delta) * get_rep_gain_multiplier()))
    var _new_score: int = clampi(_old_score + _real_delta, 0, EconomyTrade2Constants.REP_MAX_SCORE)
    _entry[EconomyTrade2Constants.REP_KEY_SCORE] = _new_score
    _entry[EconomyTrade2Constants.REP_KEY_LAST_DAY] = int(WSData.get_system_counter())
    if _delta > 0:
        _entry[EconomyTrade2Constants.REP_KEY_TOTAL_TRADES] = int(_entry.get(EconomyTrade2Constants.REP_KEY_TOTAL_TRADES, 0)) + 1
    _store[_location_code] = _entry
    var _new_tier: int = get_city_rep_tier(_location_code)
    if _new_tier > _old_tier:
        var _tname: String = str(EconomyTrade2Constants.REP_TIERS[_new_tier].get("name", ""))
        _safe_add_message(
            MessageConstants.MESSAGE_ENUM.TRADE2_REP_TIER_UP,
            [WSLocationData.get_location_name(_location_code), _tname]
        )
    return {
        "old_score": _old_score,
        "new_score": _new_score,
        "old_tier": _old_tier,
        "new_tier": _new_tier,
        "real_delta": _new_score - _old_score,
    }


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


# 兼容旧调用签名（转发到 on_grocery_trade_saved）
static func on_trade_saved(_location_code: String, _buy_cost: int, _sell_income: int) -> Dictionary:
    return on_grocery_trade_saved(_location_code, _buy_cost, _sell_income, {}, [], {})


# 仅由 GoodsExchangeInterface._save() 在 GROCERY 杂货铺保存后调用：
#   - 绝不在柜台返现（杜绝同城买进卖出刷钱漏洞，且保证 EconomyTripUtils 现金账 100% 精确）
#   - 同城单日柜台商誉封顶 DAILY_GROCERY_REP_CAP（+5/城/天），大头商誉来自跨城跑商/订单/路遇
#   - 为当前趟快照货舱性格（卖光再出城也能吃到配货词条）并记录实际卖出件数（供风口匹配）
static func on_grocery_trade_saved(
    _location_code: String,
    _buy_cost: int,
    _sell_income: int,
    _bag_before: Dictionary = {},
    _after_list: Array = [],
    _shelf_purchase: Dictionary = {}
) -> Dictionary:
    if StringUtils.is_empty(_location_code):
        return {"rep_gain": 0, "capped": false}
    var _volume: int = maxi(_buy_cost, 0) + maxi(_sell_income, 0)
    if _volume <= 0:
        return {"rep_gain": 0, "capped": false}

    var _today: int = int(WSData.get_system_counter())
    var _rep_store: Dictionary = _get_rep_store()
    var _entry: Dictionary = _rep_store.get(_location_code, {})
    if not (_entry is Dictionary):
        _entry = {}
    if int(_entry.get(EconomyTrade2Constants.REP_KEY_DAILY_DAY, -1)) != _today:
        _entry[EconomyTrade2Constants.REP_KEY_DAILY_DAY] = _today
        _entry[EconomyTrade2Constants.REP_KEY_DAILY_GAINED] = 0
        _rep_store[_location_code] = _entry

    var _already: int = int(_entry.get(EconomyTrade2Constants.REP_KEY_DAILY_GAINED, 0))
    var _remain: int = maxi(EconomyTrade2Constants.DAILY_GROCERY_REP_CAP - _already, 0)
    var _raw_gain: int = clampi(int(_volume / 300), 1, EconomyTrade2Constants.DAILY_GROCERY_REP_CAP)
    var _grant: int = mini(_raw_gain, _remain)
    var _rep_res: Dictionary = {}
    if _grant > 0:
        # 柜台单日上限按实际写入封顶，不让倍率绕过每日上限
        _rep_res = add_city_rep(_location_code, _grant, false)
        var _e2: Dictionary = _rep_store.get(_location_code, {})
        _e2[EconomyTrade2Constants.REP_KEY_DAILY_DAY] = _today
        _e2[EconomyTrade2Constants.REP_KEY_DAILY_GAINED] = _already + _grant
        _rep_store[_location_code] = _e2

    # 更新当前趟的货舱快照与卖出清单
    var _state: Dictionary = _get_state_store()
    var _trip: Dictionary = EconomyTripUtils.get_trip()
    if not _trip.is_empty():
        var _buy_city: String = str(_trip.get(EconomyConstants.TRIP_FIELD_BUY_LOCATION, ""))
        var _snap: Dictionary = _state.get("trip_snapshot", {})
        if _buy_cost > 0 and (_snap.is_empty() or _location_code == _buy_city or str(_snap.get("buy_city", "")) != _buy_city):
            var _sum_after: Dictionary = summarize_goods_array(_after_list) if not _after_list.is_empty() else get_bag_trait_summary()
            _state["trip_snapshot"] = {
                "buy_city": _buy_city,
                "counts": _sum_after.get("counts", _empty_trait_counts()),
                "cargo_count": int(_sum_after.get("cargo_count", 0)),
            }
            if str(_snap.get("buy_city", "")) != _buy_city:
                _state["hidden_box_used"] = false
                _state["trip_sold_goods"] = {}
        elif _sell_income > 0 and _snap.is_empty() and not _bag_before.is_empty():
            var _sum_before: Dictionary = summarize_uid_count_dic(_bag_before)
            _state["trip_snapshot"] = {
                "buy_city": _buy_city,
                "counts": _sum_before.get("counts", _empty_trait_counts()),
                "cargo_count": int(_sum_before.get("cargo_count", 0)),
            }

        # 记录跨城实际卖出件数（供风口加成判定）
        if _sell_income > 0 and _location_code != _buy_city and not _bag_before.is_empty():
            var _after_dic: Dictionary = {}
            for _row in _after_list:
                if not (_row is Dictionary):
                    continue
                var _it = _row.get("item")
                if _it is Dictionary:
                    var _uid: String = str(_it.get("uid", ""))
                    if not StringUtils.is_empty(_uid):
                        _after_dic[_uid] = int(_after_dic.get(_uid, 0)) + int(_row.get("count", 0))
            var _sold_map: Dictionary = _state.get("trip_sold_goods", {})
            var _city_sold: Dictionary = _sold_map.get(_location_code, {})
            for _uid_k in _bag_before.keys():
                var _uid: String = str(_uid_k)
                if not BSCommodityData.commodity_list.has(_uid) and not BSFoodData.food_list.has(_uid):
                    continue
                var _bought_cnt: int = 0
                var _p_row = _shelf_purchase.get(_uid)
                if _p_row is Dictionary:
                    _bought_cnt = int(_p_row.get("count", 0))
                var _sold_cnt: int = int(_bag_before.get(_uid, 0)) + _bought_cnt - int(_after_dic.get(_uid, 0))
                if _sold_cnt > 0:
                    _city_sold[_uid] = int(_city_sold.get(_uid, 0)) + _sold_cnt
            _sold_map[_location_code] = _city_sold
            _state["trip_sold_goods"] = _sold_map

    return {
        "rep_gain": _grant,
        "capped": _remain == 0,
        "new_score": int(_rep_res.get("new_score", get_city_rep_score(_location_code))),
    }


static func on_order_completed(_dest_location_code: String, _reward: int = 0, _is_urgent: bool = false) -> Dictionary:
    if StringUtils.is_empty(_dest_location_code):
        return {}
    var _gain: int = 14 if _is_urgent else 8
    return add_city_rep(_dest_location_code, _gain, true)


# ================================================================== 4. 跨城连赚、商路风口与结算加成

static func get_streak() -> int:
    return int(_get_state_store().get("streak", 0))


static func get_best_streak() -> int:
    return int(_get_state_store().get("best_streak", 0))


static func get_streak_ratio(_streak: int = -1) -> float:
    var _s: int = get_streak() if _streak < 0 else _streak
    if _s < 2:
        return 0.0
    var _base: float = 0.0
    match _s:
        2:
            _base = 0.04
        3:
            _base = 0.08
        4:
            _base = 0.12
        _:
            _base = 0.16
    if has_caravan_mod(EconomyTrade2Constants.MOD_ABACUS_BOX):
        _base += 0.04
    return _base


# 商路风口（独立存于 WSData.economy_data["trade2_boom"]，不污染 EconomyPriceUtils）
static func get_active_boom() -> Dictionary:
    var _data: Dictionary = _ensure_migrated()
    var _boom = _data.get(EconomyTrade2Constants.FIELD_BOOM)
    if not (_boom is Dictionary) or _boom.is_empty():
        return {}
    var _today: int = int(WSData.get_system_counter())
    if _today > int(_boom.get("end_day", -1)):
        return {}
    return _boom


# 获取或按 15 天周期刷新商路风口。_force_init=false 时第 0 天不主动生成（保护第 0 天测试基线）。
static func get_or_refresh_boom(_force_init: bool = false, _announce: bool = false) -> Dictionary:
    var _cur: Dictionary = get_active_boom()
    if not _cur.is_empty():
        return _cur
    var _today: int = int(WSData.get_system_counter())
    if not _force_init and _today < 1:
        return {}
    return _roll_new_boom(_today, _announce)


static func _roll_new_boom(_today: int, _announce: bool) -> Dictionary:
    var _data: Dictionary = _ensure_migrated()
    var _prev_city: String = ""
    var _prev_id: String = ""
    if _data.get(EconomyTrade2Constants.FIELD_BOOM) is Dictionary:
        _prev_city = str(_data[EconomyTrade2Constants.FIELD_BOOM].get("city_code", ""))
        _prev_id = str(_data[EconomyTrade2Constants.FIELD_BOOM].get("id", ""))

    var _cities: Array = []
    for _k in WSLocationData.city_data.keys():
        var _c: String = str(_k)
        if LocationUtils.get_location_type(_c) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if not LocationUtils.has_resolved_location_name(_c):
            continue
        _cities.append(_c)
    if _cities.is_empty():
        return {}

    var _candidates: Array = []
    for _c: String in _cities:
        if _cities.size() > 1 and _c == _prev_city:
            continue
        _candidates.append(_c)
    if _candidates.is_empty():
        _candidates = _cities
    var _city: String = str(_candidates[_next_randi_range(0, _candidates.size() - 1)])

    var _themes: Array = []
    for _t: Dictionary in EconomyTrade2Constants.BOOM_THEMES:
        if EconomyTrade2Constants.BOOM_THEMES.size() > 1 and str(_t.get("id", "")) == _prev_id:
            continue
        _themes.append(_t)
    if _themes.is_empty():
        _themes = EconomyTrade2Constants.BOOM_THEMES
    var _theme: Dictionary = _themes[_next_randi_range(0, _themes.size() - 1)]

    var _goods: Array = []
    for _u in _theme.get("goods", []):
        var _uid: String = str(_u)
        if not BSCommodityData.commodity_list.has(_uid):
            continue
        # 跳过该城自身特产，鼓励真正跨城运货
        if EconomyPriceUtils.get_specialty_value(_city, _uid) > 0:
            continue
        _goods.append(_uid)
        if _goods.size() >= 3:
            break
    if _goods.is_empty():
        for _u in _theme.get("goods", []):
            var _uid: String = str(_u)
            if BSCommodityData.commodity_list.has(_uid):
                _goods.append(_uid)
                if _goods.size() >= 2:
                    break
    if _goods.is_empty():
        return {}

    var _boom: Dictionary = {
        "id": str(_theme.get("id", "")),
        "title": str(_theme.get("title", "商路风口")),
        "desc": str(_theme.get("desc", "")),
        "city_code": _city,
        "city_name": WSLocationData.get_location_name(_city),
        "goods_uids": _goods,
        "start_day": _today,
        "end_day": _today + EconomyTrade2Constants.BOOM_CYCLE_DAYS - 1,
    }
    _data[EconomyTrade2Constants.FIELD_BOOM] = _boom
    if EconomyTrackUtils.has_target(EconomyTrade2Constants.BOOM_TRACK_ID):
        EconomyTrackUtils.remove_target(EconomyTrade2Constants.BOOM_TRACK_ID)
    if _announce:
        _safe_add_message(
            MessageConstants.MESSAGE_ENUM.TRADE2_BOOM_NEW,
            [_boom["city_name"], _boom["title"], get_boom_goods_text(_boom)]
        )
    return _boom


static func get_boom_goods_text(_boom: Dictionary) -> String:
    var _names: Array = []
    for _u in _boom.get("goods_uids", []):
        _names.append(EconomyPriceUtils.get_goods_name(str(_u)))
    return " / ".join(_names)


static func is_boom_tracked() -> bool:
    return EconomyTrackUtils.has_target(EconomyTrade2Constants.BOOM_TRACK_ID)


static func toggle_track_boom() -> bool:
    if is_boom_tracked():
        EconomyTrackUtils.remove_target(EconomyTrade2Constants.BOOM_TRACK_ID)
        return false
    var _boom: Dictionary = get_or_refresh_boom(true, false)
    if _boom.is_empty():
        return false
    EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_ID: EconomyTrade2Constants.BOOM_TRACK_ID,
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_ORDER,
        EconomyTrackConstants.FIELD_TITLE: "风口：%s（+20%%净利）" % str(_boom.get("title", "")),
        EconomyTrackConstants.FIELD_LOCATION_CODE: str(_boom.get("city_code", "")),
        EconomyTrackConstants.FIELD_DUE_DAY: int(_boom.get("end_day", EconomyTrackConstants.NO_DUE_DAY)),
        EconomyTrackConstants.FIELD_DETAIL: "跨城卖出 %s 可享额外 +20%% 净利与 +6 商誉" % get_boom_goods_text(_boom),
    })
    return true


# 由 EconomyTripUtils.on_player_leave_location() 在 settle_trip_if_needed() 之后调用
static func on_trip_settled(_summary: Dictionary) -> Dictionary:
    var _state: Dictionary = _get_state_store()
    if _summary.is_empty():
        return {"bonus": 0}

    var _profit: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, 0))
    var _days: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_DAYS, 0))
    var _buy_city: String = str(_summary.get("buy_location_code", ""))
    var _sell_city: String = str(_summary.get("sell_location_code", ""))
    var _snap: Dictionary = _state.get("trip_snapshot", {})
    var _sold_map: Dictionary = _state.get("trip_sold_goods", {})

    # 清理本趟临时追踪状态
    _state["trip_snapshot"] = {}
    _state["trip_sold_goods"] = {}
    _state["hidden_box_used"] = false

    if StringUtils.is_empty(_buy_city) or StringUtils.is_empty(_sell_city) or _buy_city == _sell_city:
        return {"bonus": 0}

    if _profit <= 0:
        _state["streak"] = 0
        var _loss_info: Dictionary = {"bonus": 0, "streak": 0, "tags": []}
        _state["last_bonus_info"] = _loss_info
        return _loss_info

    # 1. 连赚热度（防 A↔B 往返刷连赚，鼓励 A→B→C 三角线）
    var _last_buy: String = str(_state.get("last_buy_city", ""))
    var _last_sell: String = str(_state.get("last_sell_city", ""))
    var _is_ping_pong: bool = (_buy_city == _last_sell and _sell_city == _last_buy)
    var _streak: int = 1 if _is_ping_pong else clampi(int(_state.get("streak", 0)) + 1, 1, 99)
    _state["streak"] = _streak
    if _streak > int(_state.get("best_streak", 0)):
        _state["best_streak"] = _streak
    _state["last_buy_city"] = _buy_city
    _state["last_sell_city"] = _sell_city
    _state["total_trips_won"] = int(_state.get("total_trips_won", 0)) + 1

    # 2. 拆解各项加成比例
    var _tags: Array = []
    var _rebate_ratio: float = get_rebate_ratio(_sell_city)
    if _rebate_ratio > 0.0:
        _tags.append(str(get_city_rep_tier_info(_sell_city).get("name", "熟客")))

    var _streak_ratio: float = get_streak_ratio(_streak)
    if _streak_ratio > 0.0:
        _tags.append("%d连赚" % _streak)

    var _city_sold: Dictionary = {}
    var _raw_city_sold = _sold_map.get(_sell_city, {})
    if _raw_city_sold is Dictionary:
        _city_sold = _raw_city_sold
    var _has_sold_detail: bool = not _city_sold.is_empty()
    var _sold_summary: Dictionary = summarize_uid_count_dic(_city_sold) if _has_sold_detail else {}
    var _sold_counts: Dictionary = _sold_summary.get("counts", {})
    var _sold_total: int = 0
    for _sk in _city_sold.keys():
        _sold_total += int(_city_sold.get(_sk, 0))

    var _combo_profit_ratio: float = 0.0
    var _combo_rep_ratio: float = 0.0
    var _snap_counts: Dictionary = _snap.get("counts", {}) if (_snap is Dictionary) else {}
    if not _snap_counts.is_empty():
        for _def: Dictionary in get_active_combos(_snap_counts):
            var _max_days: int = int(_def.get("max_days", -1))
            if _max_days >= 0 and _days > _max_days:
                continue
            if _has_sold_detail:
                # 防止在包里常备几块军粮/珍货不卖，却靠卖 1 件常货白嫖词条加成
                var _cid: String = str(_def.get("id", ""))
                var _ok_sold: bool = _sold_total >= 2
                if _cid == EconomyTrade2Constants.COMBO_FRESH_RUSH:
                    _ok_sold = _ok_sold and int(_sold_counts.get(EconomyTrade2Constants.TRAIT_PERISHABLE, 0)) >= 1
                elif _cid == EconomyTrade2Constants.COMBO_SMUGGLER_BET:
                    _ok_sold = _ok_sold and int(_sold_counts.get(EconomyTrade2Constants.TRAIT_CONTRABAND, 0)) >= 1
                elif _cid == EconomyTrade2Constants.COMBO_HEAVY_BULK:
                    _ok_sold = _ok_sold and int(_sold_counts.get(EconomyTrade2Constants.TRAIT_HEAVY, 0)) >= 1
                elif _cid == EconomyTrade2Constants.COMBO_SWIFT_SILK:
                    _ok_sold = _ok_sold and int(_sold_counts.get(EconomyTrade2Constants.TRAIT_LIGHT, 0)) >= 1
                if not _ok_sold:
                    continue
            var _pr: float = float(_def.get("profit_ratio", 0.0))
            var _rr: float = float(_def.get("rep_ratio", 0.0))
            if _pr > 0.0 or _rr > 0.0:
                _combo_profit_ratio += _pr
                _combo_rep_ratio += _rr
                _tags.append(str(_def.get("name", "")))

    var _boom_ratio: float = 0.0
    var _boom_matched: int = 0
    var _boom_rep: int = 0
    var _boom: Dictionary = get_active_boom()
    if not _boom.is_empty() and str(_boom.get("city_code", "")) == _sell_city and _has_sold_detail:
        for _u in _boom.get("goods_uids", []):
            _boom_matched += int(_city_sold.get(str(_u), 0))
        if _boom_matched > 0:
            _boom_ratio = EconomyTrade2Constants.BOOM_PROFIT_RATIO
            _boom_rep = EconomyTrade2Constants.BOOM_REP_BONUS
            _tags.append("商路风口")

    # 3. 合并并严格封顶（绝不超过净利本身，防止任何套利）
    var _raw_ratio: float = _rebate_ratio + _streak_ratio + _combo_profit_ratio + _boom_ratio
    var _capped_ratio: float = minf(_raw_ratio, EconomyTrade2Constants.TRIP_BONUS_MAX_RATIO)
    var _bonus: int = int(round(float(_profit) * _capped_ratio))
    if _boom_matched > 0 and _profit >= 20:
        var _boom_floor: int = mini(_boom_matched * 60, mini(_profit, 400))
        _bonus = maxi(_bonus, _boom_floor)
    _bonus = clampi(_bonus, 0, mini(EconomyTrade2Constants.TRIP_BONUS_MAX_MONEY, _profit))

    if _bonus > 0:
        WSData.update_money(_bonus, false)
        EconomyUtils.record_income(_bonus, EconomyConstants.CATEGORY_OTHER_INCOME)
        GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
        _state["total_bonus_earned"] = int(_state.get("total_bonus_earned", 0)) + _bonus
        _safe_add_message(
            MessageConstants.MESSAGE_ENUM.TRADE2_TRIP_BONUS,
            [_bonus, " / ".join(_tags)]
        )

    # 4. 跨城盈利商誉（大头来源）
    var _base_rep: int = clampi(2 + int(_profit / 250), 2, 10) + _boom_rep
    var _rep_total: int = int(ceil(float(_base_rep) * (1.0 + _combo_rep_ratio)))
    var _rep_res: Dictionary = add_city_rep(_sell_city, _rep_total, true)

    var _info: Dictionary = {
        "bonus": _bonus,
        "ratio": _capped_ratio,
        "streak": _streak,
        "ping_pong": _is_ping_pong,
        "tags": _tags,
        "boom_matched": _boom_matched,
        "rep_delta": int(_rep_res.get("real_delta", 0)),
    }
    _state["last_bonus_info"] = _info
    return _info


# ================================================================== 5. 透明风声条与进城冷却

static func get_risk() -> int:
    return clampi(int(_get_state_store().get("risk", 0)), 0, EconomyTrade2Constants.RISK_MAX)


static func set_risk(_value: int) -> void:
    _get_state_store()["risk"] = clampi(_value, 0, EconomyTrade2Constants.RISK_MAX)


static func get_daily_risk_gain(_bag: Dictionary = {}) -> int:
    var _b: Dictionary = _bag if not _bag.is_empty() else get_bag_trait_summary()
    if int(_b.get("cargo_count", 0)) <= 0:
        return 0
    var _counts: Dictionary = _b.get("counts", {})
    var _heavy: int = int(_counts.get(EconomyTrade2Constants.TRAIT_HEAVY, 0))
    var _light: int = int(_counts.get(EconomyTrade2Constants.TRAIT_LIGHT, 0))
    var _perish: int = int(_counts.get(EconomyTrade2Constants.TRAIT_PERISHABLE, 0))
    var _contra: int = int(_counts.get(EconomyTrade2Constants.TRAIT_CONTRABAND, 0))
    var _contra_w: int = 3 if has_caravan_mod(EconomyTrade2Constants.MOD_HIDDEN_BOX) else 6
    var _raw: float = 14.0 + float(_heavy) + float(_light) * 2.0 + ceil(float(_perish) * 1.5) + float(_contra * _contra_w)
    _raw = clampf(_raw, 10.0, 42.0)
    _raw *= get_risk_mod_multiplier()
    if has_active_combo(EconomyTrade2Constants.COMBO_SMUGGLER_BET, _counts):
        _raw *= 1.25
    return clampi(int(round(_raw)), 8, 52)


# 进据点冷却风声（每城每天仅生效 1 次，防止门口反复进出白洗风声）
static func on_player_enter_location(_location_code: String) -> int:
    if StringUtils.is_empty(_location_code):
        return 0
    var _state: Dictionary = _get_state_store()
    var _today: int = int(WSData.get_system_counter())
    var _cool_map: Dictionary = _state.get("risk_cool_day", {})
    if int(_cool_map.get(_location_code, -1)) == _today:
        return 0
    _cool_map[_location_code] = _today
    while _cool_map.size() > 24:
        _cool_map.erase(_cool_map.keys()[0])
    _state["risk_cool_day"] = _cool_map

    var _old: int = get_risk()
    if _old <= 0:
        return 0
    var _new: int = maxi(_old - EconomyTrade2Constants.RISK_ENTER_CITY_COOL, 0)
    _state["risk"] = _new
    return _old - _new


# ================================================================== 6. 路上 8 核心 + 3 回响事件（委托 EconomyEventUtils）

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


static func _pick_ready_echo_id(_today: int) -> String:
    var _state: Dictionary = _get_state_store()
    var _flags: Dictionary = _state.get("flags", {})
    for _eid: String in EconomyTrade2Constants.ROAD_ECHO_IDS:
        var _tpl: Dictionary = EconomyTrade2Constants.ROAD_EVENTS.get(_eid, {})
        var _flag: String = str(_tpl.get("flag", ""))
        if StringUtils.is_empty(_flag) or not _flags.has(_flag):
            continue
        var _set_day: int = int(_flags.get(_flag, _today))
        if _today - _set_day >= EconomyTrade2Constants.ECHO_DELAY_DAYS:
            return _eid
    return ""


static func pick_road_event_id(_summary: Dictionary = {}, _roll: float = -1.0) -> String:
    var _bag: Dictionary = _summary if not _summary.is_empty() else get_bag_trait_summary()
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
            var _w: int = 1
            if _bias != EconomyTrade2Constants.TRAIT_NORMAL and int(_counts.get(_bias, 0)) > 0:
                _w = 3
            _weighted.append({"id": _id, "w": _w})
            _total_w += _w
        if _total_w > 0:
            break

    var _r: float = _roll if _roll >= 0.0 else _next_randf()
    var _target: float = clampf(_r, 0.0, 0.999999) * float(_total_w)
    var _acc: float = 0.0
    for _item: Dictionary in _weighted:
        _acc += float(_item["w"])
        if _target < _acc:
            return str(_item["id"])
    return str(EconomyTrade2Constants.ROAD_EVENT_IDS[0])


# 使用 GlobalLocationData 真实世界坐标找离玩家最近的城市（跳过未加载节点，防 (0,0) 误判）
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
    # 若是回响事件，消费对应 flag 避免重复刷同一条
    var _flag: String = str(_tpl.get("flag", ""))
    var _state: Dictionary = _get_state_store()
    if not StringUtils.is_empty(_flag):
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
    _state["trigger_count"] = int(_state.get("trigger_count", 0)) + 1
    return _queued


static func _estimate_player_combat_deterrence() -> int:
    var _team_arr = WSData.player_data.get("team", [])
    var _soldier_count: int = _team_arr.size() if (_team_arr is Array) else 0
    return _soldier_count * 2 + get_caravan_escort_power()


static func _get_peer_intel_fee(_rep_tier: int) -> int:
    if _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP:
        return 0
    if _rep_tier >= EconomyTrade2Constants.REP_TIER_REGULAR:
        return 30
    return 60


# 为 UI 实时计算每个选项的明牌检定状态：pass(绿) / cost(黄) / risk(红) / neutral(灰)
static func evaluate_event_choices(_event: Dictionary) -> Array:
    var _id: String = str(_event.get("id", ""))
    var _city: String = str(_event.get("near_city_code", ""))
    var _money: int = WSData.get_player_money()
    var _lv: int = get_caravan_level()
    var _rep_tier: int = get_city_rep_tier(_city)
    var _bag: Dictionary = get_bag_trait_summary()
    var _counts: Dictionary = _bag.get("counts", {})
    var _heavy: int = int(_counts.get(EconomyTrade2Constants.TRAIT_HEAVY, 0))
    var _perish: int = int(_counts.get(EconomyTrade2Constants.TRAIT_PERISHABLE, 0))
    var _power: int = _estimate_player_combat_deterrence()
    var _state: Dictionary = _get_state_store()
    var _hidden_ready: bool = has_caravan_mod(EconomyTrade2Constants.MOD_HIDDEN_BOX) and not bool(_state.get("hidden_box_used", false))

    match _id:
        "refugee_aid":
            return [
                {"status": "cost" if _money >= 80 else "neutral", "badge": "稳妥" if _money >= 80 else "干粮", "detail": "花 80 · 商誉 +8 · 声望 +2" if _money >= 80 else "现金不足，改赠干粮 · 商誉 +2"},
                {"status": "neutral", "badge": "平安", "detail": "不花钱 · 无事发生"},
            ]
        "peer_intel":
            var _fee: int = _get_peer_intel_fee(_rep_tier)
            var _c0: Dictionary
            if _fee == 0:
                _c0 = {"status": "pass", "badge": "免费", "detail": "贵宾免茶水钱 · 写入 1 条真实销路"}
            elif _money >= _fee:
                _c0 = {"status": "cost", "badge": "花 %d" % _fee, "detail": "写入 1 条真实销路情报"}
            else:
                _c0 = {"status": "risk", "badge": "不足", "detail": "需 %d / 当前 %d 德里" % [_fee, _money]}
            return [_c0, {"status": "neutral", "badge": "省钱", "detail": "不花钱 · 风声 -10"}]
        "toll_check":
            var _pass_toll: bool = _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP or _lv >= 3
            return [
                {"status": "cost", "badge": "稳妥", "detail": "交 100 · 商誉 +3"},
                {"status": "pass" if _pass_toll else "risk", "badge": "已满足" if _pass_toll else "不足", "detail": "贵宾/Lv3+ 免税放行！" if _pass_toll else "需贵宾或 Lv.3（当前 Lv.%d），否则修车 120" % _lv},
            ]
        "broken_bridge":
            var _pass_br: bool = _heavy == 0 or _lv >= 3 or has_caravan_mod(EconomyTrade2Constants.MOD_IRON_WHEELS) or has_active_combo(EconomyTrade2Constants.COMBO_SWIFT_SILK, _counts)
            return [
                {"status": "cost", "badge": "稳妥", "detail": "花 90 · 商誉 +5"},
                {"status": "pass" if _pass_br else "risk", "badge": "已满足" if _pass_br else "不足", "detail": "无重货/铁轮/Lv3+/轻骑，免费绕过！" if _pass_br else "带 %d 件重货，绕道陷车赔 130" % _heavy},
            ]
        "stranded_merchant":
            return [
                {"status": "cost", "badge": "善缘", "detail": "花 50 · 商誉 +12 · 赠 1 袋盐"},
                {"status": "cost", "badge": "获利", "detail": "+160 德里 · 商誉 -4 · 有后续回响"},
            ]
        "damp_cargo":
            var _free_rain: bool = _lv >= 2 or has_caravan_mod(EconomyTrade2Constants.MOD_RAIN_TARP)
            var _no_perish: bool = _perish == 0
            return [
                {"status": "pass" if _free_rain else "cost", "badge": "免费" if _free_rain else "稳妥", "detail": "油布已备齐，免费护货！" if _free_rain else "花 70 租油布保货"},
                {"status": "pass" if _no_perish else "risk", "badge": "无损" if _no_perish else "受潮", "detail": "未带易腐货，冒雨无损！" if _no_perish else "带 %d 件易腐货，硬冲赔 120" % _perish},
            ]
        "patrol_contraband":
            var _big_pass: bool = _lv >= 4 or _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP
            var _c1: Dictionary
            if _big_pass:
                _c1 = {"status": "pass", "badge": "反赚", "detail": "Lv4/贵宾震慑，免罚反赚 +180！"}
            elif _hidden_ready:
                _c1 = {"status": "pass", "badge": "暗格", "detail": "暗格夹层生效，本趟免罚 1 次！"}
            else:
                _c1 = {"status": "risk", "badge": "不足", "detail": "需 Lv4/贵宾/暗格（当前 Lv.%d），否则罚 240" % _lv}
            return [{"status": "cost", "badge": "稳妥", "detail": "补缴 150 · 商誉不掉"}, _c1]
        "bandit_toll":
            var _pass_b: bool = _power >= EconomyTrade2Constants.BANDIT_DETERRENCE_REQ or _lv >= 4
            return [
                {"status": "cost", "badge": "稳妥", "detail": "交 180 · 保住连赚"},
                {"status": "pass" if _pass_b else "risk", "badge": "已满足" if _pass_b else "不足", "detail": "威慑 %d/%d，吓退捡 +220！" % [_power, EconomyTrade2Constants.BANDIT_DETERRENCE_REQ] if _pass_b else "威慑 %d/%d，不够被抢 260 且断连赚" % [_power, EconomyTrade2Constants.BANDIT_DETERRENCE_REQ]},
            ]
        "echo_grateful_merchant":
            return [
                {"status": "pass", "badge": "厚礼", "detail": "+260 德里 · 1 匹丝绸 · 商誉 +6"},
                {"status": "pass", "badge": "商情", "detail": "商誉 +12 · 写入 1 条真实高价情报"},
            ]
        "echo_rival_tipoff":
            var _pass_r: bool = _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP or has_caravan_mod(EconomyTrade2Constants.MOD_GUILD_SIGN)
            return [
                {"status": "cost", "badge": "稳妥", "detail": "认罚 180 · 商誉不掉"},
                {"status": "pass" if _pass_r else "risk", "badge": "已满足" if _pass_r else "不足", "detail": "贵宾/金字牌免罚！" if _pass_r else "需贵宾或金字牌，否则罚 220 商誉 -10"},
            ]
        "echo_refugee_blessing":
            return [
                {"status": "pass", "badge": "近道", "detail": "+120 德里 · 风声 -40 · 商誉 +8"},
                {"status": "pass", "badge": "美名", "detail": "声望 +6 · 商誉 +15"},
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
    var _bag: Dictionary = get_bag_trait_summary()
    var _counts: Dictionary = _bag.get("counts", {})
    var _lv: int = get_caravan_level()
    var _rep_tier: int = get_city_rep_tier(_city)
    var _today: int = int(WSData.get_system_counter())
    var _state: Dictionary = _get_state_store()
    var _flags: Dictionary = _state.get("flags", {})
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
                    _flags["aided_refugees"] = _today
                    _summary = "施舍了 80 德里，农人们千恩万谢，%s商誉 +8、声望 +2！" % _city_name
                else:
                    _rep_delta = 2
                    _summary = "囊中羞涩，分了点干粮应急，%s商誉 +2。" % _city_name
            else:
                _summary = "你挥鞭绕开人群，车队按原计划赶路。"

        "peer_intel":
            if _choice_index == 0:
                var _fee: int = _get_peer_intel_fee(_rep_tier)
                if WSData.get_player_money() >= _fee:
                    _money_delta = -_fee
                    var _intel_res: Dictionary = _grant_road_intel(_city, _fee)
                    var _prefix: String = "贵宾免茶水钱！" if _fee == 0 else "花 %d 德里打听到真行情：" % _fee
                    _summary = _prefix + str(_intel_res.get("text", "附近暂无新商情。"))
                else:
                    _summary = "手里现金不够 %d 德里，只得目送同行远去。" % _fee
            else:
                set_risk(get_risk() - 10)
                _summary = "谢绝了同行，顺便打听了路况，风声微降 10。"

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
                var _heavy: int = int(_counts.get(EconomyTrade2Constants.TRAIT_HEAVY, 0))
                var _immune: bool = _heavy == 0 or _lv >= 3 or has_caravan_mod(EconomyTrade2Constants.MOD_IRON_WHEELS) or has_active_combo(EconomyTrade2Constants.COMBO_SWIFT_SILK, _counts)
                if not _immune:
                    _money_delta = -mini(130, WSData.get_player_money())
                    _summary = "车上重货太沉，泥道陷车请人拉出，花了 %d 德里。" % absi(_money_delta)
                else:
                    _summary = "轻松绕走土道避开断桥，分文未花！"

        "stranded_merchant":
            if _choice_index == 0:
                _money_delta = -mini(50, WSData.get_player_money())
                _rep_delta = 12
                _flags["helped_merchant"] = _today
                _add_bonus_commodity("commodity_0008", 1)
                _summary = "热心帮修好货车，对方硬塞给你 1 袋盐当谢礼，%s商誉 +12！" % _city_name
            else:
                _money_delta = 160
                _rep_delta = -4
                _flags["exploited_merchant"] = _today
                _summary = "趁机低价盘走一批急售货转手赚了 160 德里，但%s商誉 -4。" % _city_name

        "damp_cargo":
            if _choice_index == 0:
                if _lv >= 2 or has_caravan_mod(EconomyTrade2Constants.MOD_RAIN_TARP):
                    _summary = "防雨油布早已备齐！一分没花就严严实实保住了整车货物！"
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
                elif has_caravan_mod(EconomyTrade2Constants.MOD_HIDDEN_BOX) and not bool(_state.get("hidden_box_used", false)):
                    _state["hidden_box_used"] = true
                    _summary = "稀罕货藏在暗格夹层里滴水不漏！巡逻队一无所获，本趟免罚 1 次！"
                else:
                    _money_delta = -mini(240, WSData.get_player_money())
                    _rep_delta = -3
                    _summary = "周旋不成反被加重罚银 %d 德里，%s商誉 -3。" % [absi(_money_delta), _city_name]

        "bandit_toll":
            if _choice_index == 0:
                _money_delta = -mini(180, WSData.get_player_money())
                _summary = "留下 %d 德里买路钱，悍匪收钱让开官道（连赚热度保住了）。" % absi(_money_delta)
            else:
                var _power: int = _estimate_player_combat_deterrence()
                if _power >= EconomyTrade2Constants.BANDIT_DETERRENCE_REQ or _lv >= 4:
                    _money_delta = 220
                    WSData.plus_player_reputation_value(3)
                    _summary = "车队护卫与兵锋列阵逼退响马！捡回对方丢下的财物 +220 德里、声望 +3！"
                else:
                    _money_delta = -mini(260, WSData.get_player_money())
                    _state["streak"] = 0
                    _summary = "人手不足没能吓退响马，被迫多交 %d 德里，连赚热度也断了。" % absi(_money_delta)

        "echo_grateful_merchant":
            if _choice_index == 0:
                _money_delta = 260
                _rep_delta = 6
                _add_bonus_commodity("commodity_0016", 1)
                _summary = "老同行感激不尽！你收下 +260 德里与 1 匹丝绸，%s商誉 +6！" % _city_name
            else:
                _rep_delta = 12
                var _ires: Dictionary = _grant_road_intel(_city, 0)
                _summary = "婉拒了金银，%s商誉 +12！他还告知了真行情：%s" % [_city_name, str(_ires.get("text", "暂无新商情"))]

        "echo_rival_tipoff":
            if _choice_index == 0:
                _money_delta = -mini(180, WSData.get_player_money())
                _summary = "花 %d 德里平息了行会执事的质询，商誉得以保住。" % absi(_money_delta)
            else:
                if _rep_tier >= EconomyTrade2Constants.REP_TIER_VIP or has_caravan_mod(EconomyTrade2Constants.MOD_GUILD_SIGN):
                    _summary = "亮出商号金字牌/贵宾令，执事核验后拱手致歉免罚放行！"
                else:
                    _money_delta = -mini(220, WSData.get_player_money())
                    _rep_delta = -10
                    _summary = "理亏被执事重罚 %d 德里，%s商誉 -10。" % [absi(_money_delta), _city_name]

        "echo_refugee_blessing":
            if _choice_index == 0:
                _money_delta = 120
                _rep_delta = 8
                set_risk(get_risk() - 40)
                _summary = "收下 +120 德里谢礼并沿秘径绕行，风声直降 40，%s商誉 +8！" % _city_name
            else:
                _rep_delta = 15
                WSData.plus_player_reputation_value(6)
                _summary = "善举很快传遍邻城！声望 +6，%s商誉 +15！" % _city_name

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

    if _rep_delta != 0 and not StringUtils.is_empty(_city):
        add_city_rep(_city, _rep_delta, true)

    _state["resolved_count"] = int(_state.get("resolved_count", 0)) + 1
    return {
        "ok": true,
        "id": _id,
        "choice_index": _choice_index,
        "money_delta": _money_delta,
        "rep_delta": _rep_delta,
        "summary": _summary,
    }


# 100% 真实行情（遵守 R3-FIX1/2/3，绝不编造虚假价格）
static func _grant_road_intel(_origin_city: String, _fee: int = 0) -> Dictionary:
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

    # 1. 优先用 EconomyPriceUtils.get_best_sell_location_list 找真实溢价销路
    if not StringUtils.is_empty(_here):
        for _uid: String in _uids:
            var _list: Array = EconomyPriceUtils.get_best_sell_location_list(_here, _uid, 3)
            for _row in _list:
                var _diff: float = float(_row.get("diff_ratio", 0.0))
                if _carried.has(_uid):
                    _diff += 0.15  # 优先推荐手头已有货
                if _diff > _best_diff:
                    _best_diff = _diff
                    _best_row = _row
                    _best_uid = _uid

    # 2. 若无明显溢价销路，找真实便宜进货地
    if _best_row.is_empty() and not StringUtils.is_empty(_here):
        for _uid: String in _uids:
            var _blist: Array = EconomyPriceUtils.get_best_buy_location_list(_here, _uid, 3)
            for _row in _blist:
                var _diff: float = float(_row.get("diff_ratio", 0.0))
                if _diff > _best_diff:
                    _best_diff = _diff
                    _best_row = _row
                    _best_uid = _uid
                    _kind = EconomyIntelUtils.KIND_BUY

    # 3. 仍为空则放宽阈值，在所有「名字可解析且有真实杂货价」的城市里取最高真实收购价
    if _best_row.is_empty():
        var _best_price: int = -1
        for _c: String in EconomyPriceUtils.get_grocery_location_code_list():
            if _c == _here:
                continue
            if LocationUtils.get_location_type(_c) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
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
                    _best_row = {
                        "location_code": _c,
                        "name": WSLocationData.get_location_name(_c),
                        "sell_price": _sp,
                    }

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
        "kind": _kind,
        "location_code": _target_city,
        "commodity_uid": _best_uid,
        "price": _price,
        "text": "%s %s %s %d 德里（已入情报册）" % [_target_name, _verb, _gname, _price],
    }


# 车队面板一键打听商情（每城每天 1 次；陌生人 80 / 熟客 40 / 贵宾免费）
static func get_guild_intel_fee(_location_code: String) -> int:
    return int(round(float(EconomyTrade2Constants.GUILD_INTEL_BASE_FEE) * get_intel_fee_multiplier(_location_code)))


static func query_guild_intel(_location_code: String) -> Dictionary:
    if StringUtils.is_empty(_location_code):
        return {"ok": false, "text": "请先进入城市据点"}
    var _state: Dictionary = _get_state_store()
    var _today: int = int(WSData.get_system_counter())
    var _day_map: Dictionary = _state.get("guild_intel_day", {})
    if int(_day_map.get(_location_code, -1)) == _today:
        return {"ok": false, "text": "今天已在本城商行打听过行情，明天再来"}

    var _fee: int = get_guild_intel_fee(_location_code)
    if _fee > 0 and WSData.get_player_money() < _fee:
        return {"ok": false, "text": "需 %d 德里打听费，现金不足" % _fee, "fee": _fee}

    var _res: Dictionary = _grant_road_intel(_location_code, _fee)
    if not bool(_res.get("ok", false)):
        return _res

    if _fee > 0:
        WSData.update_money(-_fee, true)
        EconomyUtils.record_spend(_fee, EconomyConstants.CATEGORY_OTHER_SPEND)
    _day_map[_location_code] = _today
    _state["guild_intel_day"] = _day_map
    var _prefix: String = "贵宾免费！" if _fee == 0 else "花 %d 德里：" % _fee
    _res["fee"] = _fee
    _res["text"] = _prefix + str(_res.get("text", ""))
    return _res


static func _add_bonus_commodity(_uid: String, _count: int) -> void:
    if StringUtils.is_empty(_uid) or _count <= 0:
        return
    var _raw = WSData.player_data.get("goods", [])
    var _copy: Array = _raw.duplicate(true) if (_raw is Array) else []
    _copy.append({"item": {"uid": _uid}, "count": _count})
    WSData.save_my_goods(GoodsUtils.organize_goods(_copy))


# 每日世界钩子（MWorldScene 每日链末尾调用，不新建 Timer）
static func on_day_pass() -> bool:
    _ensure_migrated()
    var _today: int = int(WSData.get_system_counter())
    _decay_city_reputations(_today)
    EconomyEventUtils.expire_stale_events(_today)
    _charge_upkeep_if_needed()

    var _idle: bool = EconomyEventUtils.is_world_idle_for_event()
    var _has_world: bool = GlobalNode.mworld_scene != null and is_instance_valid(GlobalNode.mworld_scene)
    if _today >= 1:
        get_or_refresh_boom(false, _has_world and _idle)

    if EconomyEventUtils.has_active_event():
        return false
    if not _idle:
        return false

    var _team = WSData.get_player_team_node()
    if _team == null or not is_instance_valid(_team) or not _team.is_visible_in_tree():
        return false

    var _bag: Dictionary = get_bag_trait_summary()
    if int(_bag.get("cargo_count", 0)) <= 0:
        return false

    var _gain: int = get_daily_risk_gain(_bag)
    var _new_risk: int = clampi(get_risk() + _gain, 0, EconomyTrade2Constants.RISK_MAX)
    set_risk(_new_risk)

    var _state: Dictionary = _get_state_store()
    var _last_day: int = int(_state.get("last_event_day", -100))
    if _new_risk >= EconomyTrade2Constants.RISK_MAX and (_today - _last_day) >= EconomyTrade2Constants.ROAD_EVENT_MIN_GAP_DAYS:
        set_risk(EconomyTrade2Constants.RISK_RESET_AFTER_EVENT)
        trigger_road_event("", find_nearest_city_code())
        return true
    return false


# ================================================================== 7. M6 队伍单兵成本对比（排除临时兵 + 含车队维护费）

static func get_team_unit_cost_summary() -> Dictionary:
    var _all = WSData.get_player_team_simple_json_list()
    var _all_arr: Array = _all if (_all is Array) else []
    var _regular_arr: Array = EconomyHireUtils.filter_non_temp_soldiers(_all_arr)
    var _count: int = _regular_arr.size()
    var _temp_count: int = maxi(_all_arr.size() - _count, 0)
    var _total_wage: int = 0
    if _count > 0:
        _total_wage = int(TeamUtils.get_wages_by_simple_json_list(_regular_arr, TeamConfig.WAGES_INTERVAL_DAYS))
    var _upkeep: int = get_caravan_upkeep()
    var _total_cycle: int = _total_wage + _upkeep
    var _avg_cost: int = int(round(float(_total_wage) / float(maxi(_count, 1)))) if _count > 0 else 0
    var _daily_breakeven: int = int(ceil(float(_total_cycle) / float(TeamConfig.WAGES_INTERVAL_DAYS))) if _total_cycle > 0 else 0
    return {
        "soldier_count": _count,
        "temp_soldier_count": _temp_count,
        "cycle_wage": _total_wage,
        "caravan_upkeep": _upkeep,
        "total_cycle_cost": _total_cycle,
        "avg_per_soldier": _avg_cost,
        "daily_breakeven": _daily_breakeven,
    }
