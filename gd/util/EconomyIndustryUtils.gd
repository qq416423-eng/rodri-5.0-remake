# 经营支柱 M11: 领地基础产业与劳动力调度核心工具（v3 三段式演进）
#
# 设计要点：
#   - 阶段 1（前中期自己派工）：现场风口（每 5-7 天轮换、持续 4-6 天）+ 一键追风 + 过路商队快售（80%，商队急收 95%）。
#   - 阶段 2（中后期委任管事）：已建仓库 + 运营 >=2 处产业（或商队主执照）解锁；日薪 50 德里实扣记账，
#     余额不足自动暂停不白嫖；3 选 1 方针（稳健守成 / 备战囤料 / 逐利追风）；仓满溢出 65% 自动清仓入账。
#   - 阶段 3（大后期全权托管）：已建仓库 + 管事满 20 天（或 >=2 座玩家领地）解锁；日薪 100 德里 + 托管变现 15% 抽成
#     （为未来 M15 命名管理者预留 commission_exempt 免抽成）；自动追风、民心护栏（>650 逢风口冲产 / <420 休养）与一键接管。
#   - 严守红线：劳力来自原版适龄人口、金钱走 WSData、账本走 EconomyUtils、时钟走 WSData.system_counter。
class_name EconomyIndustryUtils


static func _get_root() -> Dictionary:
    var _econ: Dictionary = EconomyUtils.get_economy_data()
    if not _econ.has(EconomyIndustryConstants.DATA_KEY) or not (_econ[EconomyIndustryConstants.DATA_KEY] is Dictionary):
        _econ[EconomyIndustryConstants.DATA_KEY] = {
            "version": EconomyIndustryConstants.DATA_VERSION,
            "fiefs": {},
            "last_day": -1,
        }
    var _root: Dictionary = _econ[EconomyIndustryConstants.DATA_KEY]
    if not _root.has("fiefs") or not (_root["fiefs"] is Dictionary):
        _root["fiefs"] = {}
    return _root


# ------------------------------------------------------------------ 劳力池与地形禀赋

static func get_total_labor(_location_code: String) -> int:
    var _city: Dictionary = WSLocationData.get_city_data(_location_code)
    var _working_age: int = int(CommonUtils.get_value(_city, "population_working_age", 0))
    if _working_age <= 0:
        _working_age = int(CommonUtils.get_value(_city, "population_total", 360)) / 2
    var _teams: int = int(floor(float(_working_age) / float(EconomyIndustryConstants.POP_PER_LABOR_TEAM)))
    return clampi(_teams, EconomyIndustryConstants.MIN_LABOR_TEAMS, EconomyIndustryConstants.MAX_LABOR_TEAMS)


static func get_chain_affinity(_location_code: String, _chain_id: String) -> Dictionary:
    var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG.get(_chain_id, {})
    var _city: Dictionary = WSLocationData.get_city_data(_location_code)
    var _spec = CommonUtils.get_value(_city, "specialty_grocery_positive", {})
    var _has_affinity: bool = false
    if _spec is Dictionary:
        var _uids: Array = _cfg.get("affinity_uids", [])
        for _u in _uids:
            if _spec.has(_u) and float(_spec.get(_u, 0.0)) > 0.0:
                _has_affinity = true
                break
    # 村庄天然偏农耕（若完全没命中特产，给农耕一点地利而非空手）
    if not _has_affinity and _chain_id == EconomyIndustryConstants.CHAIN_FARM:
        var _loc_type: String = LocationUtils.get_location_type(_location_code)
        if _loc_type == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _has_affinity = true
    return {
        "has_affinity": _has_affinity,
        "mult": EconomyIndustryConstants.AFFINITY_BONUS_MULT if _has_affinity else 1.0,
        "label": str(_cfg.get("affinity_label", "")) if _has_affinity else "",
    }


# ------------------------------------------------------------------ 状态读取与默认配比（兼容老存档升级）

static func _roll_windfall_dict(_location_code: String, _today: int, _prev_id: String = "") -> Dictionary:
    var _order: Array = EconomyIndustryConstants.WINDFALL_ORDER
    var _seed: int = abs(hash("%s_%d_wf" % [_location_code, _today]))
    var _idx: int = _seed % _order.size()
    var _picked: String = str(_order[_idx])
    if _picked == _prev_id and _order.size() > 1:
        _picked = str(_order[(_idx + 1) % _order.size()])
    var _dur_span: int = EconomyIndustryConstants.WINDFALL_DURATION_MAX_DAYS - EconomyIndustryConstants.WINDFALL_DURATION_MIN_DAYS + 1
    var _rot_span: int = EconomyIndustryConstants.WINDFALL_ROTATE_MAX_DAYS - EconomyIndustryConstants.WINDFALL_ROTATE_MIN_DAYS + 1
    var _dur: int = EconomyIndustryConstants.WINDFALL_DURATION_MIN_DAYS + ((_seed / 7) % _dur_span)
    var _rot: int = EconomyIndustryConstants.WINDFALL_ROTATE_MIN_DAYS + ((_seed / 19) % _rot_span)
    if _rot < _dur:
        _rot = _dur
    return {
        "id": _picked,
        "days_left": _dur,
        "next_rotate_day": _today + _rot,
        "last_id": _picked,
    }


static func _ensure_v3_fields(_location_code: String, _state: Dictionary) -> void:
    var _today: int = int(WSData.system_counter)
    # 只补缺失或类型不符的字段，保留旧档已有的派工、库存和生产进度。
    for key in ["alloc", "accum", "produced_counter", "yard", "ext_mods", "pending_output", "personal_stock"]:
        if not _state.get(key) is Dictionary:
            _state[key] = {}
    if not EconomyIndustryConstants.INTENSITY_CONFIG.has(_state.get("intensity", "")):
        _state["intensity"] = EconomyIndustryConstants.INTENSITY_NORMAL
    if not _state.has("windfall") or not (_state["windfall"] is Dictionary):
        _state["windfall"] = _roll_windfall_dict(_location_code, _today, "")
    var _wf: Dictionary = _state["windfall"]
    if not _wf.has("id"):
        _wf["id"] = EconomyIndustryConstants.WINDFALL_NONE
    if not _wf.has("days_left"):
        _wf["days_left"] = 0
    if not _wf.has("next_rotate_day"):
        _wf["next_rotate_day"] = _today + EconomyIndustryConstants.WINDFALL_ROTATE_MIN_DAYS
    if not _wf.has("last_id"):
        _wf["last_id"] = str(_wf.get("id", ""))

    if not _state.has("delegation") or not (_state["delegation"] is Dictionary):
        _state["delegation"] = {}
    var _del: Dictionary = _state["delegation"]
    if not EconomyIndustryConstants.MODE_CONFIG.has(_del.get("mode", "")):
        _del["mode"] = EconomyIndustryConstants.MODE_MANUAL
    if not EconomyIndustryConstants.POLICY_CONFIG.has(_del.get("policy", "")):
        _del["policy"] = EconomyIndustryConstants.POLICY_STEADY
    if not _del.has("steward_days"):
        _del["steward_days"] = 0
    if not _del.has("paused"):
        _del["paused"] = false
    if not _del.has("paused_reason"):
        _del["paused_reason"] = ""
    if not _del.has("commission_exempt"):
        _del["commission_exempt"] = false
    if not _del.has("last_auto_note"):
        _del["last_auto_note"] = ""


static func get_fief_state(_location_code: String) -> Dictionary:
    var _root: Dictionary = _get_root()
    var _fiefs: Dictionary = _root["fiefs"]
    var _total: int = get_total_labor(_location_code)
    if not _fiefs.has(_location_code) or not (_fiefs[_location_code] is Dictionary):
        # 初始温和配比：留 1 队休整，优先农耕保口粮，其余给林木
        var _init_farm: int = maxi(1, int(floor(float(_total) * 0.4)))
        var _init_wood: int = maxi(0, mini(_total - _init_farm - 1, 1))
        var _init_mine: int = 0
        _fiefs[_location_code] = {
            "alloc": {
                EconomyIndustryConstants.CHAIN_FARM: _init_farm,
                EconomyIndustryConstants.CHAIN_WOOD: _init_wood,
                EconomyIndustryConstants.CHAIN_MINE: _init_mine,
            },
            "intensity": EconomyIndustryConstants.INTENSITY_NORMAL,
            "accum": {
                EconomyIndustryConstants.CHAIN_FARM: 0.0,
                EconomyIndustryConstants.CHAIN_WOOD: 0.0,
                EconomyIndustryConstants.CHAIN_MINE: 0.0,
            },
            "produced_counter": {
                EconomyIndustryConstants.CHAIN_FARM: 0,
                EconomyIndustryConstants.CHAIN_WOOD: 0,
                EconomyIndustryConstants.CHAIN_MINE: 0,
            },
            "yard": {},           # uid -> int count（露天堆场暂存）
            "ext_mods": {},       # M12 外部事件修正：source_id -> {mult, days_left, label}
            "last_summary": "",
        }
    var _state: Dictionary = _fiefs[_location_code]
    _ensure_v3_fields(_location_code, _state)
    _clamp_alloc_to_total(_state, _total)
    return _state


static func _clamp_alloc_to_total(_state: Dictionary, _total: int) -> void:
    var _alloc: Dictionary = _state.get("alloc", {})
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        _alloc[_cid] = maxi(0, int(_alloc.get(_cid, 0)))
    var _used: int = get_assigned_labor_from_alloc(_alloc)
    # 人口减少时按矿 -> 林 -> 农顺序裁减超编劳力，避免死锁
    var _trim_order: Array = [
        EconomyIndustryConstants.CHAIN_MINE,
        EconomyIndustryConstants.CHAIN_WOOD,
        EconomyIndustryConstants.CHAIN_FARM,
    ]
    for _cid in _trim_order:
        if _used <= _total:
            break
        var _cur: int = int(_alloc[_cid])
        var _cut: int = mini(_cur, _used - _total)
        _alloc[_cid] = _cur - _cut
        _used -= _cut
    _state["alloc"] = _alloc


static func get_assigned_labor_from_alloc(_alloc: Dictionary) -> int:
    var _sum: int = 0
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        _sum += maxi(0, int(_alloc.get(_cid, 0)))
    return _sum


# ------------------------------------------------------------------ 阶段 1：现场风口 & 一键追风

static func get_windfall(_location_code: String) -> Dictionary:
    var _state: Dictionary = get_fief_state(_location_code)
    var _wf: Dictionary = _state["windfall"]
    var _wf_id: String = str(_wf.get("id", EconomyIndustryConstants.WINDFALL_NONE))
    var _days_left: int = maxi(0, int(_wf.get("days_left", 0)))
    var _active: bool = (_days_left > 0) and EconomyIndustryConstants.WINDFALL_CONFIG.has(_wf_id)
    var _next_day: int = int(_wf.get("next_rotate_day", int(WSData.system_counter) + 1))
    var _days_until_next: int = maxi(0, _next_day - int(WSData.system_counter))
    if not _active:
        return {
            "id": EconomyIndustryConstants.WINDFALL_NONE,
            "active": false,
            "name": "平淡期",
            "badge": "",
            "chain_id": "",
            "output_mult": 1.0,
            "quick_sell_ratio": EconomyIndustryConstants.QUICK_SELL_BASE_RATIO,
            "days_left": 0,
            "next_rotate_day": _next_day,
            "days_until_next": _days_until_next,
            "short_tip": "正常生产，约 %d 天后会有新机会" % maxi(1, _days_until_next),
        }
    var _cfg: Dictionary = EconomyIndustryConstants.WINDFALL_CONFIG[_wf_id]
    return {
        "id": _wf_id,
        "active": true,
        "name": str(_cfg["name"]),
        "badge": str(_cfg["badge"]),
        "chain_id": str(_cfg["chain_id"]),
        "output_mult": float(_cfg["output_mult"]),
        "quick_sell_ratio": float(_cfg["quick_sell_ratio"]),
        "days_left": _days_left,
        "next_rotate_day": _next_day,
        "days_until_next": _days_until_next,
        "short_tip": str(_cfg["short_tip"]),
    }


static func set_windfall(_location_code: String, _windfall_id: String, _days_left: int = 5, _next_rotate_in: int = 6) -> void:
    var _state: Dictionary = get_fief_state(_location_code)
    var _today: int = int(WSData.system_counter)
    var _valid: bool = EconomyIndustryConstants.WINDFALL_CONFIG.has(_windfall_id) and _days_left > 0
    _state["windfall"] = {
        "id": _windfall_id if _valid else EconomyIndustryConstants.WINDFALL_NONE,
        "days_left": _days_left if _valid else 0,
        "next_rotate_day": _today + maxi(1, _next_rotate_in),
        "last_id": _windfall_id if _valid else str(_state["windfall"].get("last_id", "")),
    }


static func _advance_windfall(_location_code: String, _state: Dictionary, _today: int) -> void:
    var _wf: Dictionary = _state["windfall"]
    var _left: int = int(_wf.get("days_left", 0))
    if _left > 0:
        _left -= 1
        _wf["days_left"] = _left
        if _left <= 0:
            _wf["id"] = EconomyIndustryConstants.WINDFALL_NONE
    var _next_day: int = int(_wf.get("next_rotate_day", 0))
    if _today >= _next_day:
        var _prev: String = str(_wf.get("last_id", ""))
        _state["windfall"] = _roll_windfall_dict(_location_code, _today, _prev)


# 一键追风：把闲置/非风口产业的可用人手优先调到当前风口产业，同时保住基本口粮防亏空
static func apply_windfall_shift(_location_code: String) -> Dictionary:
    return _shift_for_windfall(_location_code, get_fief_state(_location_code), get_windfall(_location_code))


static func _shift_for_windfall(_location_code: String, _state: Dictionary, _wf: Dictionary) -> Dictionary:
    if not bool(_wf["active"]):
        return {"ok": false, "reason": "no_windfall", "message": "目前没有增产机会，按平时的安排生产即可"}
    var _target: String = str(_wf["chain_id"])
    if _target == "" or not EconomyIndustryConstants.CHAIN_CONFIG.has(_target):
        return {"ok": false, "reason": "caravan_rush", "message": "商队按原价的95%收购，点「卖货」查看报价"}

    var _total: int = get_total_labor(_location_code)
    var _alloc: Dictionary = _state["alloc"]
    if _target == EconomyIndustryConstants.CHAIN_FARM:
        _alloc[EconomyIndustryConstants.CHAIN_FARM] = _total
        _alloc[EconomyIndustryConstants.CHAIN_WOOD] = 0
        _alloc[EconomyIndustryConstants.CHAIN_MINE] = 0
    elif _target == EconomyIndustryConstants.CHAIN_WOOD:
        # 留足最低口粮队，避免重体力队口粮亏空（farm >= ceil(heavy * 0.5) => farm = ceil(total / 3)）
        var _farm: int = int(ceil(float(_total) / 3.0)) if _total >= 3 else 0
        var _wood: int = maxi(1, _total - _farm)
        _farm = maxi(0, _total - _wood)
        _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
        _alloc[EconomyIndustryConstants.CHAIN_WOOD] = _wood
        _alloc[EconomyIndustryConstants.CHAIN_MINE] = 0
    elif _target == EconomyIndustryConstants.CHAIN_MINE:
        # 留足最低口粮；若劳力 >= 4 留 1 队伐木防缺坑木，其余全压矿冶
        var _farm: int = int(ceil(float(_total) / 3.0)) if _total >= 3 else 0
        var _wood: int = 1 if _total >= 4 else 0
        var _mine: int = maxi(1, _total - _farm - _wood)
        while (_farm + _wood + _mine) > _total and _wood > 0:
            _wood -= 1
        while (_farm + _wood + _mine) > _total and _farm > 0:
            _farm -= 1
        _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
        _alloc[EconomyIndustryConstants.CHAIN_WOOD] = _wood
        _alloc[EconomyIndustryConstants.CHAIN_MINE] = _mine

    _state["alloc"] = _alloc
    var _tname: String = str(EconomyIndustryConstants.CHAIN_CONFIG[_target]["name"])
    return {
        "ok": true,
        "target_chain": _target,
        "teams": int(_alloc[_target]),
        "message": "已给%s派了 %d 队" % [_tname, int(_alloc[_target])],
    }


# ------------------------------------------------------------------ 阶段 1：过路商队快售（不挤占 M4 跑商）

static func get_industry_goods_uids() -> Array:
    var _uids: Array = []
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
        var _p: String = str(_cfg.get("primary_uid", ""))
        var _b: String = str(_cfg.get("byproduct_uid", ""))
        if _p != "" and not _uids.has(_p):
            _uids.append(_p)
        if _b != "" and not _uids.has(_b):
            _uids.append(_b)
    return _uids


static func get_goods_unit_base_price(_location_code: String, _uid: String) -> int:
    var _gjson: Dictionary = GoodsUtils.get_json_by_uid(_uid)
    var _base: int = int(_gjson.get("price", 0))
    if _base <= 0:
        _base = 20
    var _mod: float = EconomyPriceUtils.get_temp_price_modifier_ratio(_location_code, _uid)
    return maxi(1, int(round(float(_base) * _mod)))


static func get_quick_sell_ratio(_location_code: String) -> float:
    var _wf: Dictionary = get_windfall(_location_code)
    return float(_wf["quick_sell_ratio"])


# 只在玩家确认仓库交换时记录净存入量。领地产出和堆场转库不走此入口。
# 旧档没有来源标记，原有库存保留旧版快售资格。
static func record_warehouse_exchange(_location_code: String, _new_stock: Array) -> void:
    if not is_player_fief(_location_code):
        return
    var _uids := get_industry_goods_uids()
    var _before := _warehouse_counts(WSLocationData.get_location_warehouse_json(_location_code), _uids)
    var _after := _warehouse_counts(_new_stock, _uids)
    var _state := get_fief_state(_location_code)
    var _private: Dictionary = _state.get("personal_stock", {})
    for _uid in _uids:
        var _old_count := int(_before.get(_uid, 0))
        var _new_count := int(_after.get(_uid, 0))
        # 取出时优先取回自存物品。只保留数量，物品本身仍在原仓库。
        var _kept := clampi(int(_private.get(_uid, 0)) + _new_count - _old_count, 0, _new_count)
        if _kept > 0:
            _private[_uid] = _kept
        else:
            _private.erase(_uid)
    _state["personal_stock"] = _private


static func _warehouse_counts(_wh_list: Array, _uids: Array) -> Dictionary:
    var _counts: Dictionary = {}
    for _entry in _wh_list:
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item", {})
        if _item is Dictionary:
            var _u: String = str(_item.get("uid", ""))
            if _uids.has(_u):
                _counts[_u] = int(_counts.get(_u, 0)) + maxi(0, int(_entry.get("count", 0)))
    return _counts


static func _get_stock_map_for_uids(_location_code: String, _uids: Array) -> Dictionary:
    var _counts := _warehouse_counts(WSLocationData.get_location_warehouse_json(_location_code), _uids)
    var _state: Dictionary = get_fief_state(_location_code)
    var _private: Dictionary = _state.get("personal_stock", {})
    for _uid in _counts:
        _counts[_uid] = maxi(0, int(_counts[_uid]) - int(_private.get(_uid, 0)))
    var _yard: Dictionary = _state.get("yard", {})
    for _u in _yard.keys():
        var _su: String = str(_u)
        if _uids.has(_su):
            _counts[_su] = int(_counts.get(_su, 0)) + maxi(0, int(_yard[_u]))
    return _counts


static func get_sellable_industry_summary(_location_code: String) -> Dictionary:
    var _uids: Array = get_industry_goods_uids()
    var _counts: Dictionary = _get_stock_map_for_uids(_location_code, _uids)
    var _ratio: float = get_quick_sell_ratio(_location_code)
    var _total_cnt: int = 0
    var _est_value: int = 0
    var _values: Dictionary = {}
    for _u in _counts.keys():
        var _c: int = int(_counts[_u])
        if _c <= 0:
            continue
        _total_cnt += _c
        var _unit: int = get_goods_unit_base_price(_location_code, str(_u))
        _values[_u] = maxi(1, int(floor(float(_c) * float(_unit) * _ratio)))
        _est_value += int(_values[_u])
    return {
        "total_count": _total_cnt,
        "est_value": _est_value,
        "values": _values,
        "ratio": _ratio,
        "counts": _counts,
    }


static func _remove_stock_warehouse_first(_location_code: String, _uid: String, _count: int) -> int:
    if _count <= 0:
        return 0
    var _need: int = _count
    var _taken: int = 0

    var _wh_list: Array = WSLocationData.get_location_warehouse_json(_location_code)
    var _reserved: int = int(get_fief_state(_location_code).get("personal_stock", {}).get(_uid, 0))
    var _wh_changed: bool = false
    for _i in range(_wh_list.size() - 1, -1, -1):
        if _need <= 0:
            break
        var _entry = _wh_list[_i]
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item", {})
        if _item is Dictionary and str(_item.get("uid", "")) == _uid:
            var _c: int = int(_entry.get("count", 0))
            var _skip := mini(_reserved, _c)
            _reserved -= _skip
            var _take: int = mini(_c - _skip, _need)
            if _take > 0:
                _c -= _take
                _need -= _take
                _taken += _take
                _wh_changed = true
                if _c <= 0:
                    _wh_list.remove_at(_i)
                else:
                    _entry["count"] = _c
                    if _uid.begins_with("food_"):
                        FoodUtils.replace_food_detail_data(_wh_list)
    if _wh_changed:
        WSLocationData.save_warehouse_data(_location_code, _wh_list)

    if _need > 0:
        var _state: Dictionary = get_fief_state(_location_code)
        var _yard: Dictionary = _state.get("yard", {})
        var _in_yard: int = int(_yard.get(_uid, 0))
        if _in_yard > 0:
            var _take2: int = mini(_in_yard, _need)
            _in_yard -= _take2
            if _in_yard > 0:
                _yard[_uid] = _in_yard
            else:
                _yard.erase(_uid)
            _state["yard"] = _yard
            _need -= _take2
            _taken += _take2
    return _taken


# 过路商队快售（单品或传空 uid 一键快售所有产业产出）
static func quick_sell_warehouse_goods(
    _location_code: String,
    _uid: String = "",
    _count: int = -1,
    _custom_ratio: float = -1.0,
    _commission_rate: float = 0.0
) -> Dictionary:
    if _uid == "":
        return quick_sell_all_industry_goods(_location_code, _custom_ratio, _commission_rate, false)
    if not get_industry_goods_uids().has(_uid):
        return {"ok": false, "sold": 0, "net": 0, "reason": "unsupported_goods"}
    var _avail_map: Dictionary = _get_stock_map_for_uids(_location_code, [_uid])
    var _avail: int = int(_avail_map.get(_uid, 0))
    if _avail <= 0:
        return {"ok": false, "sold": 0, "gross": 0, "commission": 0, "net": 0, "ratio": get_quick_sell_ratio(_location_code), "reason": "no_stock"}
    var _want: int = _avail if _count < 0 else mini(_avail, _count)
    if _want <= 0:
        return {"ok": false, "sold": 0, "gross": 0, "commission": 0, "net": 0, "ratio": get_quick_sell_ratio(_location_code), "reason": "invalid_count"}

    var _sold: int = _remove_stock_warehouse_first(_location_code, _uid, _want)
    if _sold <= 0:
        return {"ok": false, "sold": 0, "gross": 0, "commission": 0, "net": 0, "ratio": get_quick_sell_ratio(_location_code), "reason": "no_stock"}

    var _ratio: float = _custom_ratio if _custom_ratio > 0.0 else get_quick_sell_ratio(_location_code)
    var _unit: int = get_goods_unit_base_price(_location_code, _uid)
    var _gross: int = maxi(1, int(floor(float(_sold) * float(_unit) * _ratio)))
    var _comm: int = int(floor(float(_gross) * clampf(_commission_rate, 0.0, 0.5)))
    var _net: int = maxi(1, _gross - _comm)
    WSData.update_money(_net)
    EconomyUtils.record_income(_net, EconomyConstants.CATEGORY_OTHER_INCOME)
    return {
        "ok": true,
        "sold": _sold,
        "gross": _gross,
        "commission": _comm,
        "net": _net,
        "ratio": _ratio,
    }


static func quick_sell_all_industry_goods(
    _location_code: String,
    _custom_ratio: float = -1.0,
    _commission_rate: float = 0.0,
    _exclude_food: bool = false
) -> Dictionary:
    var _uids: Array = get_industry_goods_uids()
    var _avail_map: Dictionary = _get_stock_map_for_uids(_location_code, _uids)
    var _ratio: float = _custom_ratio if _custom_ratio > 0.0 else get_quick_sell_ratio(_location_code)
    var _total_sold: int = 0
    var _total_gross: int = 0
    var _details: Array = []

    for _u in _uids:
        var _su: String = str(_u)
        if _exclude_food and _su.begins_with("food_"):
            continue
        var _cnt: int = int(_avail_map.get(_su, 0))
        if _cnt <= 0:
            continue
        var _sold: int = _remove_stock_warehouse_first(_location_code, _su, _cnt)
        if _sold <= 0:
            continue
        var _unit: int = get_goods_unit_base_price(_location_code, _su)
        var _val: int = maxi(1, int(floor(float(_sold) * float(_unit) * _ratio)))
        _total_sold += _sold
        _total_gross += _val
        _details.append({"uid": _su, "sold": _sold, "gross": _val})

    if _total_sold <= 0:
        return {"ok": false, "sold": 0, "gross": 0, "commission": 0, "net": 0, "ratio": _ratio, "details": []}

    var _comm: int = int(floor(float(_total_gross) * clampf(_commission_rate, 0.0, 0.5)))
    var _net: int = maxi(1, _total_gross - _comm)
    WSData.update_money(_net)
    EconomyUtils.record_income(_net, EconomyConstants.CATEGORY_OTHER_INCOME)
    return {
        "ok": true,
        "sold": _total_sold,
        "gross": _total_gross,
        "commission": _comm,
        "net": _net,
        "ratio": _ratio,
        "details": _details,
    }


static func _sell_overflow_units(_location_code: String, _uid: String, _count: int, _commission_rate: float) -> Dictionary:
    if _count <= 0:
        return {"sold": 0, "gross": 0, "commission": 0, "net": 0}
    var _unit: int = get_goods_unit_base_price(_location_code, _uid)
    var _fallback_unit: int = maxi(1, int(floor(float(_unit) * EconomyIndustryConstants.STEWARD_OVERFLOW_SELL_RATIO)))
    # 经营支柱 v3.1 Phase 3: 优先对接后台真实买方预算（出价不低于保底价时真钱买真货），吃不下再走保底折算
    var _real_buy: Dictionary = EconomyMarketBgUtils.try_buy_fief_overflow(_location_code, _uid, _count, _fallback_unit)
    var _real_sold: int = mini(int(_real_buy.get("sold", 0)), _count)
    var _real_gross: int = maxi(int(_real_buy.get("gross", 0)), 0)
    var _rem: int = _count - _real_sold
    var _rem_gross: int = maxi(1, int(floor(float(_rem) * float(_unit) * EconomyIndustryConstants.STEWARD_OVERFLOW_SELL_RATIO))) if _rem > 0 else 0
    var _gross: int = maxi(1, _real_gross + _rem_gross)
    var _comm: int = int(floor(float(_gross) * clampf(_commission_rate, 0.0, 0.5)))
    var _net: int = maxi(1, _gross - _comm)
    WSData.update_money(_net)
    EconomyUtils.record_income(_net, EconomyConstants.CATEGORY_OTHER_INCOME)
    return {"sold": _count, "gross": _gross, "commission": _comm, "net": _net, "real_buyer_sold": _real_sold}


# ------------------------------------------------------------------ 阶段 2/3：委任管事 & 全权托管解锁与策略

static func get_built_industry_count(_location_code: String) -> int:
    var _state: Dictionary = get_fief_state(_location_code)
    var _alloc: Dictionary = _state.get("alloc", {})
    var _active_chains: int = 0
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        if int(_alloc.get(_cid, 0)) > 0:
            _active_chains += 1
    var _non_wh_builds: int = 0
    var _fin_list: Array = WSLocationData.get_finish_build_info_list(_location_code)
    for _b in _fin_list:
        if _b is Dictionary:
            var _bc = _b.get("build_code", "")
            if _bc != LocationBuildConstants.BUILD_CODE_ENUM.WAREHOUSE and _bc != LocationBuildConstants.BUILD_CODE_ENUM.WAREHOUSE_SMALL:
                _non_wh_builds += 1
    return maxi(_active_chains, _non_wh_builds)


static func has_caravan_master_license() -> bool:
    return EconomyOrderUtils.get_license_tier() >= EconomyOrderConstants.LICENSE_CARAVAN


static func get_player_fief_count() -> int:
    return _get_player_fief_codes().size()


static func check_steward_unlock(_location_code: String) -> Dictionary:
    var _has_wh: bool = bool(get_warehouse_info(_location_code)["has_warehouse"])
    var _built_cnt: int = get_built_industry_count(_location_code)
    var _has_lic: bool = has_caravan_master_license()
    var _chain_or_lic: bool = (_built_cnt >= EconomyIndustryConstants.STEWARD_MIN_ACTIVE_CHAINS) or _has_lic
    var _unlocked: bool = _has_wh and _chain_or_lic
    var _reason: String = ""
    if not _has_wh and not _chain_or_lic:
        _reason = "先建仓库，再给两种产业派工或取得商队主执照"
    elif not _has_wh:
        _reason = "需先在本领地建造仓库"
    elif not _chain_or_lic:
        _reason = "给两种产业派工，或取得商队主执照"
    return {
        "unlocked": _unlocked,
        "has_warehouse": _has_wh,
        "built_count": _built_cnt,
        "has_license": _has_lic,
        "reason_text": _reason,
    }


static func check_full_auto_unlock(_location_code: String) -> Dictionary:
    var _state: Dictionary = get_fief_state(_location_code)
    var _del: Dictionary = _state["delegation"]
    var _has_wh: bool = bool(get_warehouse_info(_location_code)["has_warehouse"])
    var _st_days: int = int(_del.get("steward_days", 0))
    var _fief_cnt: int = get_player_fief_count()
    var _exp_or_fiefs: bool = (_st_days >= EconomyIndustryConstants.FULL_AUTO_UNLOCK_STEWARD_DAYS) or (_fief_cnt >= EconomyIndustryConstants.FULL_AUTO_UNLOCK_MIN_FIEFS)
    var _unlocked: bool = _has_wh and _exp_or_fiefs
    var _reason: String = ""
    if not _has_wh:
        _reason = "需先在本领地建造仓库"
    elif not _exp_or_fiefs:
        _reason = "需管事满%d天(已%d天)或拥有≥%d座领地" % [
            EconomyIndustryConstants.FULL_AUTO_UNLOCK_STEWARD_DAYS,
            _st_days,
            EconomyIndustryConstants.FULL_AUTO_UNLOCK_MIN_FIEFS,
        ]
    return {
        "unlocked": _unlocked,
        "has_warehouse": _has_wh,
        "steward_days": _st_days,
        "fief_count": _fief_cnt,
        "reason_text": _reason,
    }


static func get_auto_commission(_del: Dictionary, _fiefs: int) -> float:
    var _mode: String = str(_del.get("mode", EconomyIndustryConstants.MODE_MANUAL))
    if _mode == EconomyIndustryConstants.MODE_MANUAL or bool(_del.get("commission_exempt", false)):
        return 0.0
    var _admin: float = minf(EconomyIndustryConstants.ADMIN_RATE_CAP,
        maxi(0, _fiefs - 1) * EconomyIndustryConstants.ADMIN_RATE_STEP)
    return _admin + (EconomyIndustryConstants.FULL_AUTO_COMMISSION_RATE if _mode == EconomyIndustryConstants.MODE_FULL_AUTO else 0.0)


static func get_delegation_info(_location_code: String) -> Dictionary:
    var _state: Dictionary = get_fief_state(_location_code)
    var _del: Dictionary = _state["delegation"]
    var _mode: String = str(_del.get("mode", EconomyIndustryConstants.MODE_MANUAL))
    var _policy: String = str(_del.get("policy", EconomyIndustryConstants.POLICY_STEADY))
    var _mcfg: Dictionary = EconomyIndustryConstants.MODE_CONFIG.get(_mode, EconomyIndustryConstants.MODE_CONFIG[EconomyIndustryConstants.MODE_MANUAL])
    var _pcfg: Dictionary = EconomyIndustryConstants.POLICY_CONFIG.get(_policy, EconomyIndustryConstants.POLICY_CONFIG[EconomyIndustryConstants.POLICY_STEADY])
    var _unlock := check_full_auto_unlock(_location_code)
    return {
        "mode": _mode,
        "mode_name": str(_mcfg["name"]),
        "policy": _policy,
        "policy_name": str(_pcfg["name"]),
        "daily_wage": int(_mcfg["daily_wage"]),
        "steward_days": int(_del.get("steward_days", 0)),
        "paused": bool(_del.get("paused", false)),
        "paused_reason": str(_del.get("paused_reason", "")),
        "commission_exempt": bool(_del.get("commission_exempt", false)),
        "commission_rate": get_auto_commission(_del, int(_unlock["fief_count"])),
        "last_auto_note": str(_del.get("last_auto_note", "")),
        "steward_unlock": check_steward_unlock(_location_code),
        "full_auto_unlock": _unlock,
    }


static func set_delegation_mode(_location_code: String, _mode: String) -> Dictionary:
    if not EconomyIndustryConstants.MODE_CONFIG.has(_mode):
        return {"ok": false, "reason": "invalid_mode", "message": "无效托管模式"}
    var _state: Dictionary = get_fief_state(_location_code)
    if _mode == EconomyIndustryConstants.MODE_STEWARD:
        var _u: Dictionary = check_steward_unlock(_location_code)
        if not bool(_u["unlocked"]):
            return {"ok": false, "reason": "locked", "message": str(_u["reason_text"])}
    elif _mode == EconomyIndustryConstants.MODE_FULL_AUTO:
        var _u2: Dictionary = check_full_auto_unlock(_location_code)
        if not bool(_u2["unlocked"]):
            return {"ok": false, "reason": "locked", "message": str(_u2["reason_text"])}

    var _del: Dictionary = _state["delegation"]
    _del["mode"] = _mode
    _del["paused"] = false
    _del["paused_reason"] = ""
    if _mode == EconomyIndustryConstants.MODE_STEWARD:
        _apply_steward_policy_alloc(_location_code, _state)
        _del["last_auto_note"] = "管事已上任（%s）" % str(EconomyIndustryConstants.POLICY_CONFIG[_del["policy"]]["name"])
    elif _mode == EconomyIndustryConstants.MODE_FULL_AUTO:
        _apply_full_auto_rules(_location_code, _state)
        _del["last_auto_note"] = "全权托管已启动"
    else:
        _del["last_auto_note"] = ""
    return {
        "ok": true,
        "mode": _mode,
        "message": "已切换为「%s」" % str(EconomyIndustryConstants.MODE_CONFIG[_mode]["name"]),
    }


static func set_steward_policy(_location_code: String, _policy: String) -> Dictionary:
    if not EconomyIndustryConstants.POLICY_CONFIG.has(_policy):
        return {"ok": false, "reason": "invalid_policy", "message": "无效管事方针"}
    var _state: Dictionary = get_fief_state(_location_code)
    var _del: Dictionary = _state["delegation"]
    _del["policy"] = _policy
    if str(_del.get("mode", "")) == EconomyIndustryConstants.MODE_STEWARD and not bool(_del.get("paused", false)):
        _apply_steward_policy_alloc(_location_code, _state)
        _del["last_auto_note"] = "方针已切换：%s" % str(EconomyIndustryConstants.POLICY_CONFIG[_policy]["name"])
    return {
        "ok": true,
        "policy": _policy,
        "message": "管事方针：%s" % str(EconomyIndustryConstants.POLICY_CONFIG[_policy]["name"]),
    }


static func override_to_manual(_location_code: String) -> Dictionary:
    var _state: Dictionary = get_fief_state(_location_code)
    var _del: Dictionary = _state["delegation"]
    _del["mode"] = EconomyIndustryConstants.MODE_MANUAL
    _del["paused"] = false
    _del["paused_reason"] = ""
    _del["last_auto_note"] = "已切换到自己派工"
    return {"ok": true, "mode": EconomyIndustryConstants.MODE_MANUAL, "message": "已接管为自己派工"}


static func _apply_steward_policy_alloc(_location_code: String, _state: Dictionary) -> void:
    var _del: Dictionary = _state["delegation"]
    var _policy: String = str(_del.get("policy", EconomyIndustryConstants.POLICY_STEADY))
    var _total: int = get_total_labor(_location_code)
    var _alloc: Dictionary = _state["alloc"]

    match _policy:
        EconomyIndustryConstants.POLICY_STEADY:
            # 稳健守成：均分人手 + 锁定常规强度
            var _farm: int = int(ceil(float(_total) / 3.0))
            var _rem: int = maxi(0, _total - _farm)
            var _wood: int = int(ceil(float(_rem) / 2.0))
            var _mine: int = maxi(0, _rem - _wood)
            _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
            _alloc[EconomyIndustryConstants.CHAIN_WOOD] = _wood
            _alloc[EconomyIndustryConstants.CHAIN_MINE] = _mine
            _state["intensity"] = EconomyIndustryConstants.INTENSITY_NORMAL
        EconomyIndustryConstants.POLICY_STOCKPILE:
            # 备战囤料：优先满编矿/林（保留最低口粮防亏空），粮食留底不自动外售
            var _farm: int = int(ceil(float(_total) / 3.0)) if _total >= 3 else 1
            var _rem: int = maxi(0, _total - _farm)
            var _mine: int = int(ceil(float(_rem) * 0.55))
            var _wood: int = maxi(0, _rem - _mine)
            # 若矿 >= 2 且木 == 0，匀 1 队给木避免缺坑木
            if _mine >= 2 and _wood == 0:
                _mine -= 1
                _wood = 1
            _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
            _alloc[EconomyIndustryConstants.CHAIN_WOOD] = _wood
            _alloc[EconomyIndustryConstants.CHAIN_MINE] = _mine
        EconomyIndustryConstants.POLICY_WINDFALL:
            # 逐利追风：有产出风口时自动挪人手，但绝不擅自开高强压榨民心
            var _wf: Dictionary = get_windfall(_location_code)
            if bool(_wf["active"]) and str(_wf["chain_id"]) != "":
                _shift_for_windfall(_location_code, _state, _wf)
            else:
                var _farm: int = int(ceil(float(_total) / 3.0))
                var _rem: int = maxi(0, _total - _farm)
                var _wood: int = int(ceil(float(_rem) / 2.0))
                var _mine: int = maxi(0, _rem - _wood)
                _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
                _alloc[EconomyIndustryConstants.CHAIN_WOOD] = _wood
                _alloc[EconomyIndustryConstants.CHAIN_MINE] = _mine
    _state["alloc"] = _alloc


static func _apply_full_auto_rules(_location_code: String, _state: Dictionary) -> void:
    var _wf: Dictionary = get_windfall(_location_code)
    var _has_prod_wf: bool = bool(_wf["active"]) and str(_wf["chain_id"]) != ""
    if _has_prod_wf:
        _shift_for_windfall(_location_code, _state, _wf)
    else:
        var _total: int = get_total_labor(_location_code)
        var _alloc: Dictionary = _state["alloc"]
        var _farm: int = int(ceil(float(_total) / 3.0))
        var _rem: int = maxi(0, _total - _farm)
        var _wood: int = int(ceil(float(_rem) / 2.0))
        var _mine: int = maxi(0, _rem - _wood)
        _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
        _alloc[EconomyIndustryConstants.CHAIN_WOOD] = _wood
        _alloc[EconomyIndustryConstants.CHAIN_MINE] = _mine
        _state["alloc"] = _alloc

    # 民心护栏：happiness < 420 自动休养保税基；happiness > 650 且逢产出风口自动开高强冲产；其余常规
    var _city: Dictionary = WSLocationData.get_city_data(_location_code)
    var _happy: float = float(CommonUtils.get_value(_city, "happiness_level", 500.0))
    if _happy < EconomyIndustryConstants.FULL_AUTO_HAPPY_REST_THRESHOLD:
        _state["intensity"] = EconomyIndustryConstants.INTENSITY_REST
        _state["delegation"]["last_auto_note"] = "民心偏低(%.0f)，自动切休养保税基" % _happy
    elif _happy > EconomyIndustryConstants.FULL_AUTO_HAPPY_PUSH_THRESHOLD and _has_prod_wf:
        _state["intensity"] = EconomyIndustryConstants.INTENSITY_PUSH
        _state["delegation"]["last_auto_note"] = "民心高（%.0f），趁「%s」自动赶工" % [_happy, str(_wf["name"])]
    else:
        _state["intensity"] = EconomyIndustryConstants.INTENSITY_NORMAL
        _state["delegation"]["last_auto_note"] = "根据增产机会和人手自动派工"


# ------------------------------------------------------------------ 玩家操作：调拨劳力 / 切换强度 / 快捷预设

static func adjust_labor(_location_code: String, _chain_id: String, _delta: int) -> bool:
    if not EconomyIndustryConstants.CHAIN_CONFIG.has(_chain_id):
        return false
    var _state: Dictionary = get_fief_state(_location_code)
    var _total: int = get_total_labor(_location_code)
    var _alloc: Dictionary = _state["alloc"]
    var _cur: int = int(_alloc.get(_chain_id, 0))
    var _used: int = get_assigned_labor_from_alloc(_alloc)
    var _next: int = _cur + _delta
    if _next < 0:
        return false
    if _delta > 0 and (_used + _delta) > _total:
        return false
    _alloc[_chain_id] = _next
    return true


static func set_intensity(_location_code: String, _intensity_id: String) -> bool:
    if not EconomyIndustryConstants.INTENSITY_CONFIG.has(_intensity_id):
        return false
    var _state: Dictionary = get_fief_state(_location_code)
    _state["intensity"] = _intensity_id
    return true


static func apply_preset(_location_code: String, _preset_id: String) -> bool:
    return _assign_preset(get_fief_state(_location_code), get_total_labor(_location_code), _preset_id)


# 使用与日结相同的产量和维护费公式。对比方案时只改变副本，确认前不占用劳力。
static func preview_preset(_location_code: String, _preset_id: String) -> Dictionary:
    var _draft := get_fief_state(_location_code).duplicate(true)
    if _draft.delegation.mode != EconomyIndustryConstants.MODE_MANUAL:
        return {}
    if not _assign_preset(_draft, get_total_labor(_location_code), _preset_id):
        return {}
    return _get_daily_production(_location_code, _draft, WSData.get_player_money())


static func _assign_preset(_state: Dictionary, _total: int, _preset_id: String) -> bool:
    var _alloc: Dictionary = _state["alloc"]
    match _preset_id:
        EconomyIndustryConstants.PRESET_FOOD:
            _alloc[EconomyIndustryConstants.CHAIN_FARM] = _total
            _alloc[EconomyIndustryConstants.CHAIN_WOOD] = 0
            _alloc[EconomyIndustryConstants.CHAIN_MINE] = 0
            _state["intensity"] = EconomyIndustryConstants.INTENSITY_NORMAL
            return true
        EconomyIndustryConstants.PRESET_BALANCED:
            # 均衡自足：确保口粮与坑木均不亏空，保留 1 队休整
            var _work: int = maxi(1, _total - 1)
            var _farm: int = maxi(1, int(ceil(float(_work) / 3.0)))
            var _rem: int = maxi(0, _work - _farm)
            var _wood: int = int(ceil(float(_rem) / 2.0))
            var _mine: int = maxi(0, _rem - _wood)
            _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
            _alloc[EconomyIndustryConstants.CHAIN_WOOD] = _wood
            _alloc[EconomyIndustryConstants.CHAIN_MINE] = _mine
            _state["intensity"] = EconomyIndustryConstants.INTENSITY_NORMAL
            return true
        EconomyIndustryConstants.PRESET_MINE_FOCUS:
            # 重矿供木：满足 1:2 坑木与最低口粮，剩余全压矿冶
            var _mine: int = maxi(1, int(floor(float(_total) * 0.45)))
            var _wood: int = maxi(1, int(ceil(float(_mine) * 0.5)))
            var _farm: int = maxi(1, int(ceil(float(_wood + _mine) * 0.5)))
            while (_farm + _wood + _mine) > _total and _mine > 1:
                _mine -= 1
                _wood = maxi(1, int(ceil(float(_mine) * 0.5)))
                _farm = maxi(1, int(ceil(float(_wood + _mine) * 0.5)))
            while (_farm + _wood + _mine) > _total and _wood > 0:
                _wood -= 1
            while (_farm + _wood + _mine) > _total and _farm > 0:
                _farm -= 1
            _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
            _alloc[EconomyIndustryConstants.CHAIN_WOOD] = _wood
            _alloc[EconomyIndustryConstants.CHAIN_MINE] = _mine
            _state["intensity"] = EconomyIndustryConstants.INTENSITY_NORMAL
            return true
        EconomyIndustryConstants.PRESET_REST_RECOVER:
            # 休养生息：只留少量农耕保口粮，其余全部休整回幸福
            var _farm: int = mini(_total, maxi(1, int(floor(float(_total) * 0.35))))
            _alloc[EconomyIndustryConstants.CHAIN_FARM] = _farm
            _alloc[EconomyIndustryConstants.CHAIN_WOOD] = 0
            _alloc[EconomyIndustryConstants.CHAIN_MINE] = 0
            _state["intensity"] = EconomyIndustryConstants.INTENSITY_REST
            return true
    return false


# ------------------------------------------------------------------ 外部事件修正接口（预留给 M12）

static func set_external_modifier(_location_code: String, _source_id: String, _mult: float, _days: int, _label: String = "") -> void:
    var _state: Dictionary = get_fief_state(_location_code)
    var _mods: Dictionary = _state.get("ext_mods", {})
    if _days <= 0:
        _mods.erase(_source_id)
    else:
        _mods[_source_id] = {
            "mult": clampf(_mult, 0.25, 2.0),
            "days_left": _days,
            "label": _label,
        }
    _state["ext_mods"] = _mods


static func _get_external_mult(_state: Dictionary) -> float:
    var _mods: Dictionary = _state.get("ext_mods", {})
    var _mult: float = 1.0
    for _k in _mods.keys():
        var _entry = _mods[_k]
        if _entry is Dictionary and int(_entry.get("days_left", 0)) > 0:
            _mult *= float(_entry.get("mult", 1.0))
    return clampf(_mult, 0.25, 2.0)


# ------------------------------------------------------------------ 仓库与堆场查询

static func get_yard_total_count(_state: Dictionary) -> int:
    var _yard: Dictionary = _state.get("yard", {})
    var _sum: int = 0
    for _uid in _yard.keys():
        _sum += maxi(0, int(_yard[_uid]))
    return _sum


static func get_warehouse_info(_location_code: String) -> Dictionary:
    var _limit: int = WSLocationData.get_warehouse_goods_count_limit(_location_code)
    var _list: Array = WSLocationData.get_location_warehouse_json(_location_code)
    var _used: int = GoodsUtils.get_goods_count(_list)
    return {
        "has_warehouse": _limit > 0,
        "used": _used,
        "limit": _limit,
        "free": maxi(0, _limit - _used),
    }


static func _add_goods_safe(_goods_list: Array, _uid: String, _count: int) -> void:
    if _count <= 0:
        return
    GoodsUtils.add_goods(_goods_list, _uid, _count)
    if _uid.begins_with("food_"):
        FoodUtils.replace_food_detail_data(_goods_list)


static func _deposit_produced_unit(
    _location_code: String,
    _state: Dictionary,
    _uid: String,
    _count: int,
    _auto_sell_overflow: bool = false,
    _commission_rate: float = 0.0
) -> Dictionary:
    var _to_wh: int = 0
    var _to_yard: int = 0
    var _auto_sold: int = 0
    var _auto_net: int = 0
    var _auto_comm: int = 0
    var _dropped: int = 0
    if _count <= 0:
        return {"warehouse": 0, "yard": 0, "auto_sold": 0, "auto_net": 0, "auto_comm": 0, "dropped": 0}

    # 1. 优先自动入原版领地仓库
    var _wh_info: Dictionary = get_warehouse_info(_location_code)
    if _wh_info["has_warehouse"] and int(_wh_info["free"]) > 0:
        var _take_wh: int = mini(_count, int(_wh_info["free"]))
        var _wh_list: Array = WSLocationData.get_location_warehouse_json(_location_code)
        _add_goods_safe(_wh_list, _uid, _take_wh)
        WSLocationData.save_warehouse_data(_location_code, _wh_list)
        _to_wh = _take_wh
        _count -= _take_wh

    # 2. 托管模式下仓满溢出按 65% 自动交过路商队清仓入账（备战囤料方针下粮食不外售）
    if _count > 0 and _auto_sell_overflow:
        var _sres: Dictionary = _sell_overflow_units(_location_code, _uid, _count, _commission_rate)
        _auto_sold = int(_sres["sold"])
        _auto_net = int(_sres["net"])
        _auto_comm = int(_sres["commission"])
        _count = 0

    # 3. 其余进露天堆场暂存（上限 12 件）
    if _count > 0:
        var _yard_used: int = get_yard_total_count(_state)
        var _yard_free: int = maxi(0, EconomyIndustryConstants.OPEN_YARD_CAPACITY - _yard_used)
        var _take_yard: int = mini(_count, _yard_free)
        if _take_yard > 0:
            var _yard: Dictionary = _state.get("yard", {})
            _yard[_uid] = int(_yard.get(_uid, 0)) + _take_yard
            _state["yard"] = _yard
            _to_yard = _take_yard
            _count -= _take_yard

    _dropped = _count
    return {
        "warehouse": _to_wh,
        "yard": _to_yard,
        "auto_sold": _auto_sold,
        "auto_net": _auto_net,
        "auto_comm": _auto_comm,
        "dropped": _dropped,
    }


# 玩家一键收进背包
static func collect_yard_to_player(_location_code: String) -> Dictionary:
    var _state: Dictionary = get_fief_state(_location_code)
    var _yard: Dictionary = _state.get("yard", {})
    var _moved: int = 0
    var _player_goods: Array = WSData.get_player_goods()
    for _uid in _yard.keys():
        var _cnt: int = int(_yard[_uid])
        if _cnt > 0:
            _add_goods_safe(_player_goods, str(_uid), _cnt)
            _moved += _cnt
    if _moved > 0:
        WSData.save_my_goods(_player_goods)
    _state["yard"] = {}
    return {"moved": _moved}


# 玩家把堆场暂存转入原版领地仓库
static func transfer_yard_to_warehouse(_location_code: String) -> Dictionary:
    var _state: Dictionary = get_fief_state(_location_code)
    var _wh_info: Dictionary = get_warehouse_info(_location_code)
    if not _wh_info["has_warehouse"]:
        return {"moved": 0, "reason": "no_warehouse"}
    var _free: int = int(_wh_info["free"])
    if _free <= 0:
        return {"moved": 0, "reason": "warehouse_full"}
    var _wh_list: Array = WSLocationData.get_location_warehouse_json(_location_code)
    var _yard: Dictionary = _state.get("yard", {})
    var _moved: int = 0
    for _uid in _yard.keys().duplicate():
        var _cnt: int = int(_yard.get(_uid, 0))
        if _cnt <= 0 or _free <= 0:
            continue
        var _take: int = mini(_cnt, _free)
        _add_goods_safe(_wh_list, str(_uid), _take)
        _free -= _take
        _moved += _take
        var _left: int = _cnt - _take
        if _left > 0:
            _yard[_uid] = _left
        else:
            _yard.erase(_uid)
    WSLocationData.save_warehouse_data(_location_code, _wh_list)
    _state["yard"] = _yard
    return {"moved": _moved, "reason": "ok"}


# 预留给 M14 加工链 / M16 调拨令：按顺序从堆场与领地仓库扣减指定原料
static func consume_fief_stock(_location_code: String, _uid: String, _count: int) -> int:
    if _count <= 0:
        return 0
    var _need: int = _count
    var _consumed: int = 0
    var _state: Dictionary = get_fief_state(_location_code)
    var _yard: Dictionary = _state.get("yard", {})
    var _in_yard: int = int(_yard.get(_uid, 0))
    if _in_yard > 0:
        var _take: int = mini(_in_yard, _need)
        _in_yard -= _take
        if _in_yard > 0:
            _yard[_uid] = _in_yard
        else:
            _yard.erase(_uid)
        _need -= _take
        _consumed += _take
    if _need > 0:
        var _wh_list: Array = WSLocationData.get_location_warehouse_json(_location_code)
        for _i in range(_wh_list.size() - 1, -1, -1):
            if _need <= 0:
                break
            var _entry: Dictionary = _wh_list[_i]
            var _item = _entry.get("item", {})
            if _item is Dictionary and str(_item.get("uid", "")) == _uid:
                var _c: int = int(_entry.get("count", 0))
                var _take2: int = mini(_c, _need)
                _c -= _take2
                _need -= _take2
                _consumed += _take2
                if _c <= 0:
                    _wh_list.remove_at(_i)
                else:
                    _entry["count"] = _c
                    if _uid.begins_with("food_"):
                        FoodUtils.replace_food_detail_data(_wh_list)
        var _private: Dictionary = _state.get("personal_stock", {})
        if _private.has(_uid):
            var _left := int(_warehouse_counts(_wh_list, [_uid]).get(_uid, 0))
            _private[_uid] = mini(int(_private[_uid]), _left)
        WSLocationData.save_warehouse_data(_location_code, _wh_list)
    return _consumed


# ------------------------------------------------------------------ 实时产出与协同预览

# 预览和日结共用同一调度逻辑。这里只更新传入的状态，扣钱和入账由日结执行。
static func _plan_delegation(_location_code: String, _state: Dictionary) -> int:
    var _del: Dictionary = _state["delegation"]
    var _mode: String = _del["mode"]
    if _mode == EconomyIndustryConstants.MODE_MANUAL:
        return 0
    var _wage: int = EconomyIndustryConstants.MODE_CONFIG[_mode]["daily_wage"]
    var _reason := ""
    if not get_warehouse_info(_location_code)["has_warehouse"]:
        _reason = "仓库不可用，修复后自动恢复"
    elif WSData.get_player_money() < _wage:
        _reason = "资金不足（需%d德里/日），余额充足后自动恢复" % _wage
    _del["paused"] = not _reason.is_empty()
    _del["paused_reason"] = _reason
    if _del["paused"]:
        _del["last_auto_note"] = _reason
        return 0
    if _mode == EconomyIndustryConstants.MODE_STEWARD:
        _apply_steward_policy_alloc(_location_code, _state)
        _del["last_auto_note"] = "按「%s」方针调度" % str(EconomyIndustryConstants.POLICY_CONFIG[_del["policy"]]["name"])
    else:
        _apply_full_auto_rules(_location_code, _state)
    return _wage


static func get_daily_preview(_location_code: String) -> Dictionary:
    var _state := get_fief_state(_location_code).duplicate(true)
    var _wage := _plan_delegation(_location_code, _state)
    var _preview := _get_daily_production(_location_code, _state, WSData.get_player_money() - _wage)
    var _delegation := get_delegation_info(_location_code)
    for _field in ["paused", "paused_reason", "last_auto_note"]:
        _delegation[_field] = _state["delegation"][_field]
    _preview["delegation"] = _delegation
    _preview["delegation_wage"] = _wage
    _preview["sellable"] = get_sellable_industry_summary(_location_code)
    return _preview


static func _get_daily_production(_location_code: String, _state: Dictionary, _budget: int) -> Dictionary:
    var _total: int = get_total_labor(_location_code)
    var _alloc: Dictionary = _state["alloc"]
    var _farm: int = int(_alloc.get(EconomyIndustryConstants.CHAIN_FARM, 0))
    var _wood: int = int(_alloc.get(EconomyIndustryConstants.CHAIN_WOOD, 0))
    var _mine: int = int(_alloc.get(EconomyIndustryConstants.CHAIN_MINE, 0))
    var _used: int = _farm + _wood + _mine
    var _idle: int = maxi(0, _total - _used)
    var _scale := lerpf(1.0, EconomyIndustryConstants.LARGE_WORKFORCE_MULT,
        clampf(inverse_lerp(EconomyIndustryConstants.MIN_LABOR_TEAMS, EconomyIndustryConstants.MAX_LABOR_TEAMS, _used), 0.0, 1.0))

    var _intensity_id: String = str(_state.get("intensity", EconomyIndustryConstants.INTENSITY_NORMAL))
    var _int_cfg: Dictionary = EconomyIndustryConstants.INTENSITY_CONFIG.get(
        _intensity_id,
        EconomyIndustryConstants.INTENSITY_CONFIG[EconomyIndustryConstants.INTENSITY_NORMAL]
    )
    var _int_mult: float = float(_int_cfg["output_mult"])
    var _ext_mult: float = _get_external_mult(_state)
    var _wf: Dictionary = get_windfall(_location_code)

    # 协同判定
    var _heavy_teams: int = _wood + _mine
    var _req_farm: int = int(ceil(float(_heavy_teams) * 0.5)) if _heavy_teams > 0 else 0
    var _food_shortage: bool = _heavy_teams > 0 and _farm < _req_farm
    var _pit_prop_bonus: bool = _mine > 0 and _wood >= maxi(1, int(ceil(float(_mine) * 0.5)))
    var _pit_prop_shortage: bool = _mine >= 2 and _wood == 0

    # 每日维护费与幸福度变化
    var _daily_upkeep: int = _used * int(_int_cfg["upkeep_per_team"])
    var _idle_happy: float = minf(
        EconomyIndustryConstants.IDLE_TEAM_HAPPINESS_CAP,
        float(_idle) * EconomyIndustryConstants.IDLE_TEAM_HAPPINESS_BONUS
    )
    var _happy_delta: float = float(_int_cfg["happiness_delta"]) + _idle_happy
    if _food_shortage:
        _happy_delta += EconomyIndustryConstants.FOOD_SHORTAGE_HAPPINESS

    # 仓储状态
    var _wh_info: Dictionary = get_warehouse_info(_location_code)
    var _yard_used: int = get_yard_total_count(_state)
    var _del: Dictionary = _state["delegation"]
    var _active: bool = _del["mode"] != EconomyIndustryConstants.MODE_MANUAL and not _del["paused"]
    var _stockpile: bool = _active and _del["mode"] == EconomyIndustryConstants.MODE_STEWARD and _del["policy"] == EconomyIndustryConstants.POLICY_STOCKPILE
    # 预留旧批次的交货位置。可外售的余货只占仓库，其他余货还会占用堆场。
    var _wh_free := int(_wh_info["free"])
    var _yard_free := maxi(0, EconomyIndustryConstants.OPEN_YARD_CAPACITY - _yard_used)
    var _pending: Dictionary = _state.get("pending_output", {})
    if not _pending.is_empty():
        for _cid in EconomyIndustryConstants.CHAIN_ORDER:
            var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
            for _key in ["primary_uid", "byproduct_uid"]:
                var _due := maxi(0, int(_pending.get(_cfg[_key], 0)))
                var _stored := mini(_wh_free, _due)
                _wh_free -= _stored
                if not _active or (_stockpile and _cid == EconomyIndustryConstants.CHAIN_FARM):
                    _yard_free -= _due - _stored
    var _storage_full := _wh_free + _yard_free <= 0
    var _paused := _storage_full and not _active
    var _hold_food := _storage_full and _stockpile
    if _paused:
        _daily_upkeep = 0
        _happy_delta = _idle_happy
    elif _hold_food:
        _daily_upkeep -= _farm * int(_int_cfg["upkeep_per_team"])
    var _unpaid := _budget < _daily_upkeep
    if _unpaid:
        _daily_upkeep = 0
    var _chains: Dictionary = {}
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
        var _teams: int = int(_alloc.get(_cid, 0))
        var _aff: Dictionary = get_chain_affinity(_location_code, _cid)
        var _syn_mult: float = 1.0
        if _cid == EconomyIndustryConstants.CHAIN_WOOD and _food_shortage:
            _syn_mult *= EconomyIndustryConstants.FOOD_SHORTAGE_MULT
        elif _cid == EconomyIndustryConstants.CHAIN_MINE:
            if _food_shortage:
                _syn_mult *= EconomyIndustryConstants.FOOD_SHORTAGE_MULT
            if _pit_prop_bonus:
                _syn_mult *= EconomyIndustryConstants.PIT_PROP_BONUS_MULT
            elif _pit_prop_shortage:
                _syn_mult *= EconomyIndustryConstants.PIT_PROP_SHORTAGE_MULT
        var _wf_hit: bool = bool(_wf["active"]) and str(_wf["chain_id"]) == _cid
        var _wf_mult: float = float(_wf["output_mult"]) if _wf_hit else 1.0
        var _daily_rate: float = float(_teams) * float(_cfg["base_daily_per_team"]) * float(_aff["mult"]) * _int_mult * _syn_mult * _ext_mult * _wf_mult * _scale
        if _paused or (_hold_food and _cid == EconomyIndustryConstants.CHAIN_FARM):
            _daily_rate = 0.0
        elif _unpaid:
            _daily_rate *= EconomyIndustryConstants.UNPAID_UPKEEP_MULT
        _chains[_cid] = {
            "teams": _teams,
            "daily_rate": _daily_rate,
            "accum": float(_state["accum"].get(_cid, 0.0)),
            "affinity": _aff,
            "synergy_mult": _syn_mult,
            "windfall_active": _wf_hit,
            "windfall_mult": _wf_mult,
            "windfall_badge": str(_wf["badge"]) if _wf_hit else "",
            "byproduct_active": _teams >= int(_cfg["byproduct_min_teams"]),
            "until_bonus": int(_cfg["byproduct_every"]) - int(_state.get("produced_counter", {}).get(_cid, 0)) % int(_cfg["byproduct_every"]),
        }

    return {
        "location_code": _location_code,
        "total_labor": _total,
        "used_labor": _used,
        "scale": _scale,
        "hold_food": _hold_food,
        "idle_labor": _idle,
        "intensity": _intensity_id,
        "daily_upkeep": _daily_upkeep,
        "unpaid_upkeep": _unpaid,
        "idle_happiness_delta": _idle_happy,
        "happiness_delta": _happy_delta,
        "food_shortage": _food_shortage,
        "req_farm": _req_farm,
        "pit_prop_bonus": _pit_prop_bonus,
        "pit_prop_shortage": _pit_prop_shortage,
        "warehouse": _wh_info,
        "yard_used": _yard_used,
        "yard_cap": EconomyIndustryConstants.OPEN_YARD_CAPACITY,
        "storage_full": _storage_full,
        "chains": _chains,
        "ext_mult": _ext_mult,
        "windfall": _wf,
        "quick_sell_ratio": float(_wf["quick_sell_ratio"]),
    }


# ------------------------------------------------------------------ 每日结算（挂载在 MWorldScene 每日链）

static func on_day_pass() -> void:
    var _root: Dictionary = _get_root()
    var _today: int = int(WSData.system_counter)
    if int(_root.get("last_day", -1)) == _today:
        return
    _root["last_day"] = _today

    var _player_locs: Array = _get_player_fief_codes()
    for _loc_code in _player_locs:
        _settle_fief_day(str(_loc_code), _today, _player_locs.size())


static func is_player_fief(_location_code: String) -> bool:
    if _location_code == "":
        return false
    var _loc_type: String = LocationUtils.get_location_type(_location_code)
    if _loc_type == LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION:
        return false
    return LocationUtils.check_belongs_to_player(_location_code)


static func _get_player_fief_codes() -> Array:
    var _res: Array = []
    if WSLocationData == null or not (WSLocationData.city_data is Dictionary):
        return _res
    for _code in WSLocationData.city_data.keys():
        if is_player_fief(str(_code)):
            _res.append(str(_code))
    return _res


static func _settle_fief_day(_location_code: String, _today: int = -1, _fief_count: int = 1) -> void:
    if EconomyStage5IndustryProjectsUtils.is_fief_migrated_to_unified_market(_location_code):
        return
    if _today < 0:
        _today = int(WSData.system_counter)
    var _state: Dictionary = get_fief_state(_location_code)

    _produce_and_settle(_location_code, _state, _fief_count)

    # 本日按界面显示的剩余天数生产，结算结束后再换日。停产也消耗日历时间。
    # 1. 现场风口轮换推进
    _advance_windfall(_location_code, _state, _today)

    # 2. 外部事件倒计时递减
    var _mods: Dictionary = _state.get("ext_mods", {})
    for _k in _mods.keys().duplicate():
        var _entry = _mods[_k]
        if _entry is Dictionary:
            var _left: int = int(_entry.get("days_left", 0)) - 1
            if _left <= 0:
                _mods.erase(_k)
            else:
                _entry["days_left"] = _left


static func _produce_and_settle(_location_code: String, _state: Dictionary, _fief_count: int) -> void:
    var _del: Dictionary = _state["delegation"]
    var _mode: String = _del["mode"]
    var _wage := _plan_delegation(_location_code, _state)
    var _delegation_active := _wage > 0
    var _commission_rate := 0.0
    if _delegation_active:
        WSData.update_money(-_wage)
        EconomyUtils.record_spend(_wage, EconomyConstants.CATEGORY_WAGE_FACILITY)
        _del["steward_days"] = int(_del.get("steward_days", 0)) + 1
        _commission_rate = get_auto_commission(_del, _fief_count)

    var _preview := _get_daily_production(_location_code, _state, WSData.get_player_money())

    # 4. 幸福度联动原版据点 happiness_level（与 M9 税收直接咬合）
    var _city: Dictionary = WSLocationData.get_city_data(_location_code)
    var _h_delta: float = float(_preview["happiness_delta"])
    if absf(_h_delta) > 0.001 and _city.has("happiness_level"):
        _city["happiness_level"] = clampf(float(_city["happiness_level"]) + _h_delta, 0.0, 1000.0)

    var _upkeep: int = _preview["daily_upkeep"]
    if _upkeep > 0:
        WSData.update_money(-_upkeep)
        EconomyUtils.record_spend(_upkeep, EconomyConstants.CATEGORY_BUILD)

    var _produced_texts: Array = []
    var _total_auto_net: int = 0
    var _total_auto_sold: int = 0
    var _policy: String = str(_del.get("policy", EconomyIndustryConstants.POLICY_STEADY))
    var _chains: Dictionary = _preview["chains"]
    var _pending: Dictionary = _state.get("pending_output", {})
    _state["pending_output"] = _pending
    var _stockpile := _mode == EconomyIndustryConstants.MODE_STEWARD and _policy == EconomyIndustryConstants.POLICY_STOCKPILE
    # 先交付不能外售的待入库货物，避免前面的产业反复抢占空位。
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        if _pending.is_empty():
            break
        var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
        var _allow_sell: bool = _delegation_active and not (_stockpile and _cid == EconomyIndustryConstants.CHAIN_FARM)
        for _key in ["primary_uid", "byproduct_uid"]:
            var _uid: String = _cfg[_key]
            var _due: int = int(_pending.get(_uid, 0))
            if _due <= 0:
                continue
            var _retry := _deposit_produced_unit(_location_code, _state, _uid, _due, _allow_sell, _commission_rate)
            _total_auto_sold += int(_retry["auto_sold"])
            _total_auto_net += int(_retry["auto_net"])
            if _retry["dropped"] > 0:
                _pending[_uid] = _retry["dropped"]
            else:
                _pending.erase(_uid)
    if _preview["storage_full"] and not _delegation_active:
        _state["last_summary"] = "仓库与堆场均已满，产出暂歇"
        return

    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
        var _allow_sell: bool = _delegation_active and not (_stockpile and _cid == EconomyIndustryConstants.CHAIN_FARM)
        var _c_info: Dictionary = _chains[_cid]
        var _rate: float = float(_c_info["daily_rate"])
        if _rate <= 0.0:
            continue
        var _accum: float = float(_state["accum"].get(_cid, 0.0)) + _rate
        var _units: int = int(floor(_accum))
        _state["accum"][_cid] = _accum - float(_units)
        if _units <= 0:
            continue
        var _p_uid: String = str(_cfg["primary_uid"])
        var _dep: Dictionary = _deposit_produced_unit(_location_code, _state, _p_uid, _units, _allow_sell, _commission_rate)
        if _dep["dropped"] > 0:
            _pending[_p_uid] = _dep["dropped"]
        var _got: int = int(_dep["warehouse"]) + int(_dep["yard"]) + int(_dep["auto_sold"])
        _total_auto_sold += int(_dep["auto_sold"])
        _total_auto_net += int(_dep["auto_net"])
        if _got > 0:
            _produced_texts.append("%s+%d" % [str(_cfg["primary_name"]), _got])
        # 高投入副产（确定性计数，零随机白给）
        if bool(_c_info["byproduct_active"]):
            var _every: int = int(_cfg["byproduct_every"])
            var _prev_cnt: int = int(_state["produced_counter"].get(_cid, 0))
            var _new_cnt: int = _prev_cnt + _units
            var _by_units: int = int(_new_cnt / _every) - int(_prev_cnt / _every)
            _state["produced_counter"][_cid] = _new_cnt
            if _by_units > 0:
                var _b_uid: String = str(_cfg["byproduct_uid"])
                var _bdep: Dictionary = _deposit_produced_unit(_location_code, _state, _b_uid, _by_units, _allow_sell, _commission_rate)
                if _bdep["dropped"] > 0:
                    _pending[_b_uid] = _bdep["dropped"]
                var _bgot: int = int(_bdep["warehouse"]) + int(_bdep["yard"]) + int(_bdep["auto_sold"])
                _total_auto_sold += int(_bdep["auto_sold"])
                _total_auto_net += int(_bdep["auto_net"])
                if _bgot > 0:
                    _produced_texts.append("%s+%d" % [str(_cfg["byproduct_name"]), _bgot])

    var _parts: Array = []
    if _produced_texts.size() > 0:
        _parts.append("昨日产出：" + "、".join(_produced_texts))
    elif _preview["unpaid_upkeep"]:
        _parts.append("资金不足，维护降效，正在蓄产中")
    else:
        _parts.append("劳力运转中，正在蓄产下一批货物")

    if not _pending.is_empty():
        _parts.append("仓满，余货待入库")
    if _total_auto_sold > 0:
        _parts.append("溢产清仓 %d 件 +%d 德里" % [_total_auto_sold, _total_auto_net])
    if bool(_del.get("paused", false)) and str(_del.get("paused_reason", "")) != "":
        _parts.append(str(_del["paused_reason"]))

    _state["last_summary"] = " · ".join(_parts)
