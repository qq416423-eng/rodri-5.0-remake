# 经营支柱 M11: 领地基础产业与劳动力调度核心工具（农 / 林 / 矿三链）
#
# 设计要点：
#   - 劳力总量直接来自原版据点适龄人口 population_working_age，绝不造第二套人口。
#   - 产出优先自动存入原版领地仓库（WSLocationData.get_location_warehouse_json / get_warehouse_goods_count_limit）；
#     未建仓库或仓满时暂存至小型露天堆场（上限 12 件），满载暂停产出，倒逼玩家建设原版仓库或定期取货。
#   - 三链互相咬合：农耕供口粮、林木供坑木、矿冶出重货；三档劳动强度（休养/常规/赶工）联动 M9 幸福度与真实维护费。
#   - 预留 M12（外部事件效率修正）与 M14/M16（原料消耗/调拨）公共接口。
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


# ------------------------------------------------------------------ 状态读取与默认配比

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
    var _state: Dictionary = get_fief_state(_location_code)
    var _total: int = get_total_labor(_location_code)
    var _alloc: Dictionary = _state["alloc"]
    match _preset_id:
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


static func _deposit_produced_unit(_location_code: String, _state: Dictionary, _uid: String, _count: int) -> Dictionary:
    var _to_wh: int = 0
    var _to_yard: int = 0
    var _dropped: int = 0
    if _count <= 0:
        return {"warehouse": 0, "yard": 0, "dropped": 0}

    # 1. 优先自动入原版领地仓库
    var _wh_info: Dictionary = get_warehouse_info(_location_code)
    if _wh_info["has_warehouse"] and int(_wh_info["free"]) > 0:
        var _take_wh: int = mini(_count, int(_wh_info["free"]))
        var _wh_list: Array = WSLocationData.get_location_warehouse_json(_location_code)
        _add_goods_safe(_wh_list, _uid, _take_wh)
        WSLocationData.save_warehouse_data(_location_code, _wh_list)
        _to_wh = _take_wh
        _count -= _take_wh

    # 2. 其余进露天堆场暂存（上限 12 件）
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
    return {"warehouse": _to_wh, "yard": _to_yard, "dropped": _dropped}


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
        WSLocationData.save_warehouse_data(_location_code, _wh_list)
    return _consumed


# ------------------------------------------------------------------ 实时产出与协同预览

static func get_daily_preview(_location_code: String) -> Dictionary:
    var _state: Dictionary = get_fief_state(_location_code)
    var _total: int = get_total_labor(_location_code)
    var _alloc: Dictionary = _state["alloc"]
    var _farm: int = int(_alloc.get(EconomyIndustryConstants.CHAIN_FARM, 0))
    var _wood: int = int(_alloc.get(EconomyIndustryConstants.CHAIN_WOOD, 0))
    var _mine: int = int(_alloc.get(EconomyIndustryConstants.CHAIN_MINE, 0))
    var _used: int = _farm + _wood + _mine
    var _idle: int = maxi(0, _total - _used)

    var _intensity_id: String = str(_state.get("intensity", EconomyIndustryConstants.INTENSITY_NORMAL))
    var _int_cfg: Dictionary = EconomyIndustryConstants.INTENSITY_CONFIG.get(
        _intensity_id,
        EconomyIndustryConstants.INTENSITY_CONFIG[EconomyIndustryConstants.INTENSITY_NORMAL]
    )
    var _int_mult: float = float(_int_cfg["output_mult"])
    var _ext_mult: float = _get_external_mult(_state)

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
    var _storage_full: bool = (int(_wh_info["free"]) <= 0) and (_yard_used >= EconomyIndustryConstants.OPEN_YARD_CAPACITY)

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
        var _daily_rate: float = float(_teams) * float(_cfg["base_daily_per_team"]) * float(_aff["mult"]) * _int_mult * _syn_mult * _ext_mult
        _chains[_cid] = {
            "teams": _teams,
            "daily_rate": _daily_rate,
            "accum": float(_state["accum"].get(_cid, 0.0)),
            "affinity": _aff,
            "synergy_mult": _syn_mult,
            "byproduct_active": _teams >= int(_cfg["byproduct_min_teams"]),
        }

    return {
        "location_code": _location_code,
        "total_labor": _total,
        "used_labor": _used,
        "idle_labor": _idle,
        "intensity": _intensity_id,
        "daily_upkeep": _daily_upkeep,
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
        _settle_fief_day(str(_loc_code))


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


static func _settle_fief_day(_location_code: String) -> void:
    var _state: Dictionary = get_fief_state(_location_code)
    var _preview: Dictionary = get_daily_preview(_location_code)

    # 1. 外部事件倒计时递减
    var _mods: Dictionary = _state.get("ext_mods", {})
    for _k in _mods.keys().duplicate():
        var _entry = _mods[_k]
        if _entry is Dictionary:
            var _left: int = int(_entry.get("days_left", 0)) - 1
            if _left <= 0:
                _mods.erase(_k)
            else:
                _entry["days_left"] = _left

    # 2. 幸福度联动原版据点 happiness_level（与 M9 税收直接咬合）
    var _city: Dictionary = WSLocationData.get_city_data(_location_code)
    var _h_delta: float = float(_preview["happiness_delta"])
    if absf(_h_delta) > 0.001 and _city.has("happiness_level"):
        _city["happiness_level"] = clampf(float(_city["happiness_level"]) + _h_delta, 0.0, 1000.0)

    # 3. 仓储全满时暂停产出（不收维护费、不凭空丢货）
    if bool(_preview["storage_full"]):
        _state["last_summary"] = "仓库与堆场均已满，产出暂歇"
        return

    # 4. 扣减真实工具/补给维护费（现金不足则降效 40%，绝不扣成负数或卡死）
    var _upkeep: int = int(_preview["daily_upkeep"])
    var _pay_mult: float = 1.0
    if _upkeep > 0:
        if WSData.get_player_money() >= _upkeep:
            WSData.update_money(-_upkeep)
            EconomyUtils.record_spend(_upkeep, EconomyConstants.CATEGORY_BUILD)
        else:
            _pay_mult = EconomyIndustryConstants.UNPAID_UPKEEP_MULT

    # 5. 推进三条基础链累计并入库
    var _produced_texts: Array = []
    var _chains: Dictionary = _preview["chains"]
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        var _c_info: Dictionary = _chains[_cid]
        var _rate: float = float(_c_info["daily_rate"]) * _pay_mult
        if _rate <= 0.0:
            continue
        var _accum: float = float(_state["accum"].get(_cid, 0.0)) + _rate
        var _units: int = int(floor(_accum))
        _state["accum"][_cid] = _accum - float(_units)
        if _units <= 0:
            continue
        var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
        var _dep: Dictionary = _deposit_produced_unit(_location_code, _state, str(_cfg["primary_uid"]), _units)
        var _got: int = int(_dep["warehouse"]) + int(_dep["yard"])
        if _got > 0:
            _produced_texts.append("%s+%d" % [str(_cfg["primary_name"]), _got])
            # 高投入副产（确定性计数，零随机白给）
            if bool(_c_info["byproduct_active"]):
                var _every: int = int(_cfg["byproduct_every"])
                var _prev_cnt: int = int(_state["produced_counter"].get(_cid, 0))
                var _new_cnt: int = _prev_cnt + _got
                var _by_units: int = int(_new_cnt / _every) - int(_prev_cnt / _every)
                _state["produced_counter"][_cid] = _new_cnt
                if _by_units > 0:
                    var _bdep: Dictionary = _deposit_produced_unit(_location_code, _state, str(_cfg["byproduct_uid"]), _by_units)
                    var _bgot: int = int(_bdep["warehouse"]) + int(_bdep["yard"])
                    if _bgot > 0:
                        _produced_texts.append("%s+%d" % [str(_cfg["byproduct_name"]), _bgot])

    if _produced_texts.size() > 0:
        _state["last_summary"] = "昨日产出：" + "、".join(_produced_texts)
    elif _pay_mult < 1.0:
        _state["last_summary"] = "资金不足，维护降效，正在蓄产中"
    else:
        _state["last_summary"] = "劳力运转中，正在蓄产下一批货物"
