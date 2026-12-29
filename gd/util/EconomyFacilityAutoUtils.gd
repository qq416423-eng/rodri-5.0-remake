# 经营支柱 M4-Facility: 主矿场 & 主伐木场三段式演进玩法核心模块
#
# 玩法结构（易懂易上手、零挫败、强决策）：
#   1. 现场风口（每 5~7 天轮换，持续 4~6 天）：给主矿场/主伐木场带来短期窗口期博弈
#   2. 趁势赶工（120 德里 / 3 天）：风口期产出 +50%（非风口 +30%），工具损耗 1.35x
#   3. 商队快售：当场按基准价 80%（急收风口 90%）折现入账，走 WSData + 账本
#   4. 三段式减负演进：
#      - 阶段 1 手动精玩 + 可选「防停产自动补给」（告急时 115% 急购价自动补齐，杜绝忘点停产）
#      - 阶段 2 工头代管（owned && capacity >= 80，20 德里/日）：105% 自动维护 + 70% 超阈清仓，风口/矿脉耗尽留标志待拍板
#      - 阶段 3 全权托管（owned && capacity >= 150 && foreman_days >= 15，35 德里/日 + 10% 清仓抽成）：风口健康自动赶工 + 全自动维护与折现，支持随时一键接管
class_name EconomyFacilityAutoUtils
extends RefCounted

const DATA_KEY: String = "facility_auto"

const FACILITY_MINE: String = "mine"
const FACILITY_LUMBER: String = "lumber"

const MODE_MANUAL: String = "manual"
const MODE_FOREMAN: String = "foreman"
const MODE_FULL: String = "full"

# 趁势赶工参数
const SPRINT_COST: int = 120
const SPRINT_DURATION_DAYS: int = 3
const SPRINT_MULT_IN_WINDOW: float = 1.50
const SPRINT_MULT_NORMAL: float = 1.30
const SPRINT_TOOL_WEAR_MULT: float = 1.35

# 商队快售折现比例
const QUICK_SELL_BASE_RATE: float = 0.80
const QUICK_SELL_RUSH_RATE: float = 0.90
const FOREMAN_AUTO_SELL_RATE: float = 0.70

# 自动维护与托管费用
const RESERVE_COST_MULT: float = 1.15
const FOREMAN_COST_MULT: float = 1.05
const FOREMAN_DAILY_WAGE: int = 20
const FULL_AUTO_DAILY_WAGE: int = 35
const FULL_AUTO_COMMISSION_RATE: float = 0.10

# 解锁门槛
const FOREMAN_MIN_CAPACITY: int = 80
const FULL_MIN_CAPACITY: int = 150
const FULL_MIN_FOREMAN_DAYS: int = 15

# 自动维护触发阈值
const RESERVE_TOOL_THRESHOLD: float = 20.0
const RESERVE_WATER_THRESHOLD: float = 75.0
const MINE_STOP_WATER_LEVEL: float = 80.0
const RESERVE_TIMBER_THRESHOLD: float = 20.0

const FOREMAN_TOOL_THRESHOLD: float = 40.0
const FOREMAN_WATER_THRESHOLD: float = 50.0
const FOREMAN_TIMBER_THRESHOLD: float = 40.0

# 自动折现库存阈值
const FOREMAN_MINE_SELL_THRESHOLD: int = 60
const FOREMAN_LUMBER_SELL_THRESHOLD: int = 80
const FULL_MINE_SELL_THRESHOLD: int = 50
const FULL_LUMBER_SELL_THRESHOLD: int = 60

# 风口轮换周期（持续 4~6 天，间隔 1~2 天 -> 每 5~7 天轮换一次）
const WINDOW_DURATION_MIN: int = 4
const WINDOW_DURATION_MAX: int = 6
const WINDOW_COOLDOWN_MIN: int = 1
const WINDOW_COOLDOWN_MAX: int = 2

# 矿场风口定义
const MINE_WINDOWS: Dictionary = {
    "silver_fissure": {
        "id": "silver_fissure",
        "name": "富银裂隙",
        "short_desc": "银矿×2 · 总产+25%",
        "output_mult": 1.25,
        "silver_mult": 2.0,
        "water_delta_mult": 1.0,
        "tool_wear_mult": 1.0,
        "quick_sell_rate": QUICK_SELL_BASE_RATE,
    },
    "dry_strata": {
        "id": "dry_strata",
        "name": "干燥岩层",
        "short_desc": "零积水 · 采掘+30%",
        "output_mult": 1.30,
        "silver_mult": 1.0,
        "water_delta_mult": 0.0,
        "tool_wear_mult": 1.0,
        "quick_sell_rate": QUICK_SELL_BASE_RATE,
    },
    "ore_rush": {
        "id": "ore_rush",
        "name": "商队急收矿石",
        "short_desc": "商队快售90%折现",
        "output_mult": 1.0,
        "silver_mult": 1.0,
        "water_delta_mult": 1.0,
        "tool_wear_mult": 1.0,
        "quick_sell_rate": QUICK_SELL_RUSH_RATE,
    },
}

# 伐木场风口定义
const LUMBER_WINDOWS: Dictionary = {
    "sunny_window": {
        "id": "sunny_window",
        "name": "连日晴好",
        "short_desc": "伐木+40% · 工具损耗减半",
        "output_mult": 1.40,
        "tool_wear_mult": 0.50,
        "forest_drain_mult": 1.0,
        "quick_sell_rate": QUICK_SELL_BASE_RATE,
    },
    "ancient_grove": {
        "id": "ancient_grove",
        "name": "发现老林带",
        "short_desc": "木材+45% · 蓄积损耗减半",
        "output_mult": 1.45,
        "tool_wear_mult": 1.0,
        "forest_drain_mult": 0.50,
        "quick_sell_rate": QUICK_SELL_BASE_RATE,
    },
    "timber_rush": {
        "id": "timber_rush",
        "name": "商队急收原木",
        "short_desc": "商队快售90%折现",
        "output_mult": 1.0,
        "tool_wear_mult": 1.0,
        "forest_drain_mult": 1.0,
        "quick_sell_rate": QUICK_SELL_RUSH_RATE,
    },
}

# 商品基础价兜底（与 BSCommodityData.commodity_list 保持一致）
const FALLBACK_PRICES: Dictionary = {
    "commodity_0001": 150,   # 铁矿石
    "commodity_0002": 300,   # 铜矿石
    "commodity_0003": 1500,  # 银矿石
    "commodity_0013": 150,   # 木材
    "commodity_0014": 450,   # 稀有木材
}


# ------------------------------------------------------------------ 状态读写与持久化

static func _default_facility_state() -> Dictionary:
    return {
        "mode": MODE_MANUAL,
        "reserve_auto_repair": false,
        "foreman_days": 0,
        "sprint_days_left": 0,
        "window_id": "",
        "window_days_left": 0,
        "window_cooldown": 1,
        "last_window_id": "",
        "pending_decision": "",
        "pending_decision_text": "",
        "last_day_summary": "",
        "last_tick_day": -1,
        "total_quick_sold": 0,
        "total_auto_income": 0,
        "quick_sell_day": -1,
        "quick_sell_day_count": 0,
        "total_auto_spend": 0,
    }


static func _get_root() -> Dictionary:
    var _econ: Dictionary = WSData.economy_data
    if not (_econ.get(DATA_KEY) is Dictionary):
        _econ[DATA_KEY] = {}
    var _root: Dictionary = _econ[DATA_KEY]
    for _ft in [FACILITY_MINE, FACILITY_LUMBER]:
        if not (_root.get(_ft) is Dictionary):
            _root[_ft] = _default_facility_state()
        else:
            var _st: Dictionary = _root[_ft]
            var _def: Dictionary = _default_facility_state()
            for _k in _def.keys():
                if not _st.has(_k):
                    _st[_k] = _def[_k]
    return _root


static func get_facility_state(_facility_type: String) -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    return _get_root()[_ft]


static func reset_state() -> void:
    WSData.economy_data[DATA_KEY] = {
        FACILITY_MINE: _default_facility_state(),
        FACILITY_LUMBER: _default_facility_state(),
    }


static func get_save_data() -> Dictionary:
    return _get_root().duplicate(true)


static func load_save_data(_dict: Dictionary) -> void:
    reset_state()
    if not (_dict is Dictionary):
        return
    var _root: Dictionary = _get_root()
    for _ft in [FACILITY_MINE, FACILITY_LUMBER]:
        if _dict.get(_ft) is Dictionary:
            var _src: Dictionary = _dict[_ft]
            var _dst: Dictionary = _root[_ft]
            for _k in _dst.keys():
                if _src.has(_k):
                    _dst[_k] = _src[_k]


static func _normalize_facility(_facility_type: String) -> String:
    if _facility_type == FACILITY_LUMBER or _facility_type == "lumber_mill" or _facility_type == "wood":
        return FACILITY_LUMBER
    return FACILITY_MINE


static func _get_window_catalog(_facility_type: String) -> Dictionary:
    return LUMBER_WINDOWS if _normalize_facility(_facility_type) == FACILITY_LUMBER else MINE_WINDOWS


static func get_window_info(_facility_type: String, _window_id: String = "") -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    var _wid: String = _window_id
    if _wid == "":
        _wid = str(get_facility_state(_ft).get("window_id", ""))
    var _cat: Dictionary = _get_window_catalog(_ft)
    if _wid != "" and _cat.has(_wid):
        return _cat[_wid]
    return {}


static func force_window(_facility_type: String, _window_id: String, _days: int = 5) -> bool:
    var _ft: String = _normalize_facility(_facility_type)
    var _st: Dictionary = get_facility_state(_ft)
    if _window_id == "":
        _st["window_id"] = ""
        _st["window_days_left"] = 0
        _st["window_cooldown"] = maxi(_days, 5)
        return true
    var _cat: Dictionary = _get_window_catalog(_ft)
    if not _cat.has(_window_id):
        return false
    _st["window_id"] = _window_id
    _st["last_window_id"] = _window_id
    _st["window_days_left"] = maxi(_days, 1)
    _st["window_cooldown"] = 0
    return true


# ------------------------------------------------------------------ 基准价与商队快售

static func get_commodity_base_price(_uid: String) -> int:
    if BSCommodityData.commodity_list.has(_uid):
        return int(BSCommodityData.commodity_list[_uid].get("price", FALLBACK_PRICES.get(_uid, 150)))
    return int(FALLBACK_PRICES.get(_uid, 150))


static func get_quick_sell_rate(_facility_type: String) -> float:
    var _win: Dictionary = get_window_info(_facility_type)
    if not _win.is_empty():
        return float(_win.get("quick_sell_rate", QUICK_SELL_BASE_RATE))
    return QUICK_SELL_BASE_RATE


static func calc_quick_sell_value(_facility_type: String, _stock, _ratio: float = 1.0, _rate_override: float = -1.0) -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    var _r: float = clampf(_ratio, 0.0, 1.0)
    var _rate: float = _rate_override if _rate_override > 0.0 else get_quick_sell_rate(_ft)

    if _ft == FACILITY_MINE:
        var _ore: Dictionary = _stock if _stock is Dictionary else {}
        var _iron: int = int(float(_ore.get("iron", 0.0)) * _r)
        var _copper: int = int(float(_ore.get("copper", 0.0)) * _r)
        var _silver: int = int(float(_ore.get("silver", 0.0)) * _r)
        var _units: int = _iron + _copper + _silver
        var _gross: int = _iron * get_commodity_base_price("commodity_0001") \
            + _copper * get_commodity_base_price("commodity_0002") \
            + _silver * get_commodity_base_price("commodity_0003")
        var _payout: int = int(round(float(_gross) * _rate)) if _units > 0 else 0
        return {
            "facility_type": _ft,
            "units": _units,
            "iron": _iron,
            "copper": _copper,
            "silver": _silver,
            "gross_value": _gross,
            "rate": _rate,
            "payout": _payout,
        }

    # 伐木场：支持直接传 float/int 或 {"wood": float}
    var _wood_f: float = 0.0
    if _stock is Dictionary:
        _wood_f = float(_stock.get("wood", _stock.get("wood_stock", 0.0)))
    else:
        _wood_f = float(_stock)
    var _wood_int: int = int(_wood_f * _r)
    var _rare: int = _wood_int / 40
    var _normal: int = _wood_int - _rare
    var _gross_w: int = _normal * get_commodity_base_price("commodity_0013") \
        + _rare * get_commodity_base_price("commodity_0014")
    var _payout_w: int = int(round(float(_gross_w) * _rate)) if _wood_int > 0 else 0
    return {
        "facility_type": _ft,
        "units": _wood_int,
        "normal_wood": _normal,
        "rare_wood": _rare,
        "gross_value": _gross_w,
        "rate": _rate,
        "payout": _payout_w,
    }


# 现金紧张时只卖整件。先按原有矿种比例分配，再用零钱按铁、铜、银顺序补足。
# 整批重算售价，确保稀木门槛、倾销折价与佣金取整均按实际成交批次计算。
static func _affordable_lot(request: Dictionary, cash: int, dump: float, commission: float) -> Dictionary:
    var ft: String = request.facility_type
    var keys := ["iron", "copper", "silver"] if ft == FACILITY_MINE else ["wood"]
    var lot := {}
    var full_gross := roundi(request.payout * dump)
    var full_net := maxi(1, full_gross - floori(full_gross * commission))
    for key in keys:
        lot[key] = int(request.get(key, request.units)) * cash / full_net
    # 比例只用作起点。若取整后仍超预算，重新从空批次试算。
    var base := calc_quick_sell_value(ft, lot, 1.0, request.rate)
    var base_gross := roundi(base.payout * dump)
    if base_gross - floori(base_gross * commission) > cash:
        lot.clear()
    for key in keys:
        var lo := int(lot.get(key, 0))
        var hi := int(request.get(key, request.units))
        while lo < hi:
            var mid := (lo + hi + 1) / 2
            lot[key] = mid
            var quote := calc_quick_sell_value(ft, lot, 1.0, request.rate)
            var gross := roundi(quote.payout * dump)
            if gross - floori(gross * commission) <= cash:
                lo = mid
            else:
                hi = mid - 1
        lot[key] = lo
    return calc_quick_sell_value(ft, lot, 1.0, request.rate)


static func execute_quick_sell(_facility_type: String, _stock, _ratio: float = 1.0, _rate_override: float = -1.0, _commission_rate: float = 0.0) -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    var _calc: Dictionary = calc_quick_sell_value(_ft, _stock, _ratio, _rate_override)
    var _units: int = int(_calc.get("units", 0))
    if _units <= 0 or int(_calc.get("payout", 0)) <= 0:
        return {
            "ok": false,
            "reason": "no_stock",
            "units": 0,
            "gross_payout": 0,
            "commission": 0,
            "net_payout": 0,
            "rate": float(_calc.get("rate", QUICK_SELL_BASE_RATE)),
            "remaining_stock": _stock,
        }

    var _st_pre: Dictionary = get_facility_state(_ft)
    var _cur_day: int = int(WSData.system_counter) if WSData != null else 0
    if int(_st_pre.get("quick_sell_day", -1)) != _cur_day:
        _st_pre["quick_sell_day"] = _cur_day
        _st_pre["quick_sell_day_count"] = 0
    var _day_cnt: int = int(_st_pre.get("quick_sell_day_count", 0))
    # 每日快售前 3 笔按全额（80%/90%），超额倾销每笔递减 15%（最低 45%），防止无上限凭空印钱
    var _dump_mult: float = 1.0 if _day_cnt < 3 else maxf(0.45, 1.0 - 0.15 * float(_day_cnt - 2))
    var _gross_payout: int = int(round(float(_calc["payout"]) * _dump_mult))
    var _comm_r: float = clampf(_commission_rate, 0.0, 0.5)
    var _commission: int = int(floor(float(_gross_payout) * _comm_r))
    var _net_payout: int = maxi(_gross_payout - _commission, 0)

    # 先查市场活跃商行现金池（过滤已离场行商），确保零现金绝不凭空印钱、部分不足按比例折算库存且严格保持账目守恒
    var _market_cash_paid: int = 0
    var _market_cash_capped: bool = false
    var _mkt_st: Dictionary = EconomyMarketBgUtils.get_state() if EconomyMarketBgUtils != null else {}
    var _use_mkt_pool: bool = _net_payout > 0 and bool(_mkt_st.get("enabled", false)) and _mkt_st.get("actors") is Dictionary and not _mkt_st["actors"].is_empty()
    var _payers: Array = []
    var _total_avail: int = 0
    if _use_mkt_pool:
        var _actors_chk: Dictionary = _mkt_st["actors"]
        for _aid in _actors_chk.keys():
            var _a = _actors_chk[_aid]
            if _a is Dictionary and str(_a.get("status", "active")) != "suspended_exit":
                var _avail: int = EconomyMarketPilot1AUtils.get_actor_spendable_cash(_a, 50)
                if _avail > 0:
                    _payers.append({"id": _aid, "avail": _avail})
                    _total_avail += _avail
        if _total_avail < _net_payout:
            _market_cash_capped = true
            _calc = _affordable_lot(_calc, _total_avail, _dump_mult, _comm_r)
            _units = int(_calc.units)
            _gross_payout = roundi(_calc.payout * _dump_mult)
            _commission = floori(_gross_payout * _comm_r)
            _net_payout = _gross_payout - _commission
            if _units <= 0 or _net_payout <= 0:
                return {
                    "ok": false, "reason": "market_low_cash", "units": 0,
                    "gross_payout": 0, "commission": 0, "net_payout": 0,
                    "market_cash_paid": 0, "market_cash_capped": true,
                    "rate": _calc.rate, "remaining_stock": _stock, "detail": _calc,
                }
        _payers.sort_custom(func(a, b): return int(a["avail"]) > int(b["avail"]))

    _st_pre["quick_sell_day_count"] = _day_cnt + 1
    var _remaining = null
    if _ft == FACILITY_MINE:
        var _ore: Dictionary = _stock if _stock is Dictionary else {}
        _ore["iron"] = maxf(float(_ore.get("iron", 0.0)) - int(_calc["iron"]), 0.0)
        _ore["copper"] = maxf(float(_ore.get("copper", 0.0)) - int(_calc["copper"]), 0.0)
        _ore["silver"] = maxf(float(_ore.get("silver", 0.0)) - int(_calc["silver"]), 0.0)
        _remaining = _ore
    else:
        if _stock is Dictionary:
            var _key: String = "wood" if _stock.has("wood") else "wood_stock"
            var _cur: float = float(_stock.get(_key, 0.0))
            _stock[_key] = maxf(_cur - float(_units), 0.0)
            _remaining = _stock
        else:
            _remaining = maxf(float(_stock) - float(_units), 0.0)

    if _net_payout > 0:
        if _use_mkt_pool:
            var _actors: Dictionary = _mkt_st["actors"]
            var _rem_pay: int = _net_payout
            for _p in _payers:
                if _rem_pay <= 0:
                    break
                var _take_pay: int = mini(_rem_pay, int(_p["avail"]))
                _actors[_p["id"]]["cash"] = int(_actors[_p["id"]].get("cash", 0)) - _take_pay
                _rem_pay -= _take_pay
                _market_cash_paid += _take_pay
            # 同步扣减 player_net_cash_out（商户向玩家付款 = 玩家净流出减少），保持 verify_invariants() 严格守恒
            _mkt_st["player_net_cash_out"] = int(_mkt_st.get("player_net_cash_out", 0)) - _market_cash_paid
        WSData.update_money(_net_payout, false)
        EconomyUtils.record_income(_net_payout, EconomyConstants.CATEGORY_STALL)

    var _st: Dictionary = get_facility_state(_ft)
    _st["total_quick_sold"] = int(_st.get("total_quick_sold", 0)) + _units
    _st["total_auto_income"] = int(_st.get("total_auto_income", 0)) + _net_payout

    return {
        "ok": true,
        "reason": "",
        "units": _units,
        "gross_payout": _gross_payout,
        "commission": _commission,
        "net_payout": _net_payout,
        "market_cash_paid": _market_cash_paid,
        "market_cash_capped": _market_cash_capped,
        "rate": float(_calc["rate"]),
        "remaining_stock": _remaining,
        "detail": _calc,
    }


# ------------------------------------------------------------------ 趁势赶工

static func trigger_sprint(_facility_type: String) -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    var _st: Dictionary = get_facility_state(_ft)
    if int(_st.get("sprint_days_left", 0)) > 0:
        return {
            "ok": false,
            "reason": "already_sprinting",
            "msg": "已有赶工计划在执行。",
            "days_left": int(_st["sprint_days_left"]),
            "cost": 0,
        }
    if WSData.get_player_money() < SPRINT_COST:
        return {
            "ok": false,
            "reason": "insufficient_funds",
            "msg": "德里不足，赶工需要 %d 德里。" % SPRINT_COST,
            "days_left": 0,
            "cost": SPRINT_COST,
        }
    WSData.update_money(-SPRINT_COST, false)
    EconomyUtils.record_spend(SPRINT_COST, EconomyConstants.CATEGORY_OTHER_SPEND)
    _st["sprint_days_left"] = SPRINT_DURATION_DAYS
    _st["total_auto_spend"] = int(_st.get("total_auto_spend", 0)) + SPRINT_COST
    if str(_st.get("pending_decision", "")) == "window_active":
        _st["pending_decision"] = ""
        _st["pending_decision_text"] = ""
    var _in_win: bool = str(_st.get("window_id", "")) != ""
    return {
        "ok": true,
        "reason": "",
        "msg": "趁势赶工已启动。",
        "days_left": SPRINT_DURATION_DAYS,
        "cost": SPRINT_COST,
        "in_window": _in_win,
        "output_mult": SPRINT_MULT_IN_WINDOW if _in_win else SPRINT_MULT_NORMAL,
        "tool_wear_mult": SPRINT_TOOL_WEAR_MULT,
    }


# ------------------------------------------------------------------ 三段式托管与防停产开关

static func can_unlock_mode(_facility_type: String, _mode: String, _owned: bool, _capacity: int) -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    var _st: Dictionary = get_facility_state(_ft)
    match _mode:
        MODE_MANUAL:
            return {"ok": true, "reason": ""}
        MODE_FOREMAN:
            if not _owned:
                return {"ok": false, "reason": "需先永久买断设施"}
            if _capacity < FOREMAN_MIN_CAPACITY:
                return {"ok": false, "reason": "需扩建至容量≥%d（当前 %d）" % [FOREMAN_MIN_CAPACITY, _capacity]}
            return {"ok": true, "reason": ""}
        MODE_FULL:
            var _fdays: int = int(_st.get("foreman_days", 0))
            if not _owned:
                return {"ok": false, "reason": "需先永久买断设施"}
            if _capacity < FULL_MIN_CAPACITY:
                return {"ok": false, "reason": "需扩建至容量≥%d（当前 %d）" % [FULL_MIN_CAPACITY, _capacity]}
            if _fdays < FULL_MIN_FOREMAN_DAYS:
                return {"ok": false, "reason": "需工头代管满%d天（当前 %d/%d）" % [FULL_MIN_FOREMAN_DAYS, _fdays, FULL_MIN_FOREMAN_DAYS]}
            return {"ok": true, "reason": ""}
        _:
            return {"ok": false, "reason": "未知托管模式"}


static func set_mode(_facility_type: String, _mode: String, _owned: bool, _capacity: int) -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    var _chk: Dictionary = can_unlock_mode(_ft, _mode, _owned, _capacity)
    if not bool(_chk.get("ok", false)):
        return _chk
    var _st: Dictionary = get_facility_state(_ft)
    _st["mode"] = _mode
    if _mode == MODE_MANUAL:
        _st["pending_decision"] = ""
        _st["pending_decision_text"] = ""
    return {"ok": true, "mode": _mode, "reason": ""}


static func set_reserve_auto_repair(_facility_type: String, _enabled: bool) -> bool:
    var _st: Dictionary = get_facility_state(_facility_type)
    _st["reserve_auto_repair"] = _enabled
    return _enabled


static func get_mode_label(_mode: String) -> String:
    match _mode:
        MODE_FOREMAN:
            return "工头代管"
        MODE_FULL:
            return "全权托管"
        _:
            return "手动精玩"


# ------------------------------------------------------------------ 每日结算核心接口

static func _advance_window(_ft: String, _st: Dictionary) -> String:
    var _wid: String = str(_st.get("window_id", ""))
    var _days_left: int = int(_st.get("window_days_left", 0))
    if _wid != "" and _days_left > 0:
        _days_left -= 1
        _st["window_days_left"] = _days_left
        if _days_left <= 0:
            _st["window_id"] = ""
            _st["window_cooldown"] = randi_range(WINDOW_COOLDOWN_MIN, WINDOW_COOLDOWN_MAX)
            return "window_ended"
        return "window_continuing"

    var _cd: int = int(_st.get("window_cooldown", 1)) - 1
    _st["window_cooldown"] = _cd
    if _cd <= 0:
        var _cat: Dictionary = _get_window_catalog(_ft)
        var _keys: Array = _cat.keys()
        var _last_id: String = str(_st.get("last_window_id", ""))
        var _candidates: Array = []
        for _k in _keys:
            if str(_k) != _last_id:
                _candidates.append(str(_k))
        if _candidates.is_empty():
            _candidates = _keys
        var _picked: String = str(_candidates[randi() % _candidates.size()])
        _st["window_id"] = _picked
        _st["last_window_id"] = _picked
        _st["window_days_left"] = randi_range(WINDOW_DURATION_MIN, WINDOW_DURATION_MAX)
        _st["window_cooldown"] = 0
        return "window_started"
    return "window_idle"


static func _try_spend(_cost: int, _category: String) -> bool:
    if _cost <= 0:
        return true
    if WSData.get_player_money() < _cost:
        return false
    WSData.update_money(-_cost, false)
    EconomyUtils.record_spend(_cost, _category)
    return true


# state_dict 可选字段：
#   owned: bool, capacity: int, workers_count: int,
#   tool_durability: float, morale: float, food_depleted: bool,
#   [mine] water_level: float, timber_support: float, depth: int, vein_stock: float, ore_stock: Dictionary
#   [lumber] forest_stock: float, wood_stock: float
static func tick_facility_day(_facility_type: String, _state_dict: Dictionary, _current_day: int) -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    var _st: Dictionary = get_facility_state(_ft)
    if int(_st["last_tick_day"]) == _current_day:
        return {"processed": false, "day": _current_day, "total_spend": 0, "actions": [], "patches": {}}
    _st["last_tick_day"] = _current_day

    var _owned: bool = bool(_state_dict.get("owned", false))
    var _capacity: int = int(_state_dict.get("capacity", 0))
    var _workers: int = maxi(int(_state_dict.get("workers_count", 0)), 0)
    var _tool: float = float(_state_dict.get("tool_durability", 100.0))
    var _morale: float = float(_state_dict.get("morale", 50.0))
    var _food_depleted: bool = bool(_state_dict.get("food_depleted", false))
    var _water: float = float(_state_dict.get("water_level", 0.0))
    var _timber: float = float(_state_dict.get("timber_support", 100.0))
    var _depth: int = maxi(int(_state_dict.get("depth", 1)), 1)
    var _vein: float = float(_state_dict.get("vein_stock", 5000.0))

    # 若失去所有权或容量不足，自动安全回退到手动模式
    var _mode: String = str(_st.get("mode", MODE_MANUAL))
    if _mode != MODE_MANUAL:
        var _chk: Dictionary = can_unlock_mode(_ft, _mode, _owned, _capacity)
        if not bool(_chk.get("ok", false)):
            _mode = MODE_MANUAL
            _st["mode"] = MODE_MANUAL

    var _actions: Array = []
    var _notices: Array = []
    var _patches: Dictionary = {}
    var _wage_paid: int = 0
    var _repair_cost: int = 0
    var _sprint_cost: int = 0
    var _auto_sold_income: int = 0
    var _auto_sold_commission: int = 0
    var _auto_sold_units: int = 0
    var _auto_sprint_triggered: bool = false

    # 1. 今日产出、清仓、抽水按玩家看到的风口结算。
    var _win_info: Dictionary = get_window_info(_ft)
    var _in_window: bool = not _win_info.is_empty()
    var _water_mult: float = float(_win_info.get("water_delta_mult", 1.0))
    var _water_increase: float = (3.0 + float(_depth) * 2.0) * _water_mult
    # 2. 按模式执行当日工资、自动维护、自动赶工与自动清仓
    _st["pending_decision"] = ""
    _st["pending_decision_text"] = ""

    var _can_run_auto: bool = true
    if _mode == MODE_FOREMAN:
        if _try_spend(FOREMAN_DAILY_WAGE, EconomyConstants.CATEGORY_WAGE_FACILITY):
            _wage_paid = FOREMAN_DAILY_WAGE
            _st["total_auto_spend"] = int(_st.get("total_auto_spend", 0)) + _wage_paid
            _st["foreman_days"] = int(_st.get("foreman_days", 0)) + 1
        else:
            _can_run_auto = false
            _st["pending_decision"] = "low_funds"
            _st["pending_decision_text"] = "资金不足支付工头日薪(20德里)，今日暂停代管"
            _notices.append(_st["pending_decision_text"])
    elif _mode == MODE_FULL:
        if _try_spend(FULL_AUTO_DAILY_WAGE, EconomyConstants.CATEGORY_WAGE_FACILITY):
            _wage_paid = FULL_AUTO_DAILY_WAGE
            _st["total_auto_spend"] = int(_st.get("total_auto_spend", 0)) + _wage_paid
        else:
            _can_run_auto = false
            _st["pending_decision"] = "low_funds"
            _st["pending_decision_text"] = "资金不足支付托管日薪(35德里)，今日暂停托管"
            _notices.append(_st["pending_decision_text"])

    # 2a. 自动维护（防停产 115% 或 工头/全托管 105%）
    var _do_repair: bool = false
    var _cost_mult: float = 1.0
    var _tool_th: float = 0.0
    var _water_th: float = 100.0
    var _timber_th: float = 0.0

    if _mode == MODE_MANUAL and bool(_st.get("reserve_auto_repair", false)):
        _do_repair = true
        _cost_mult = RESERVE_COST_MULT
        _tool_th = RESERVE_TOOL_THRESHOLD
        _water_th = RESERVE_WATER_THRESHOLD
        _timber_th = RESERVE_TIMBER_THRESHOLD
    elif (_mode == MODE_FOREMAN or _mode == MODE_FULL) and _can_run_auto:
        _do_repair = true
        _cost_mult = FOREMAN_COST_MULT
        _tool_th = FOREMAN_TOOL_THRESHOLD
        _water_th = FOREMAN_WATER_THRESHOLD
        _timber_th = FOREMAN_TIMBER_THRESHOLD

    if _do_repair and _workers > 0:
        # 工具补给
        if _tool < _tool_th:
            var _t_cost: int = int(ceil(float(50 * _workers) * _cost_mult))
            if _try_spend(_t_cost, EconomyConstants.CATEGORY_OTHER_SPEND):
                _tool = 100.0
                _patches["tool_durability"] = 100.0
                _repair_cost += _t_cost
                _actions.append("repair_tools")
                _notices.append("自动补工具至100（-%d德里）" % _t_cost)
            else:
                _notices.append("资金不足，未能自动补工具（需%d德里）" % _t_cost)
        # 矿场专属：抽积水 & 补坑木
        if _ft == FACILITY_MINE:
            var _would_flood: bool = _water + _water_increase >= MINE_STOP_WATER_LEVEL
            if _water > 0.0 and _water_increase < MINE_STOP_WATER_LEVEL and (_water >= _water_th or _would_flood):
                var _w_cost: int = int(ceil(float(int(_water) * _depth * 150) * _cost_mult))
                if _try_spend(_w_cost, EconomyConstants.CATEGORY_OTHER_SPEND):
                    _water = 0.0
                    _patches["water_level"] = 0.0
                    _repair_cost += _w_cost
                    _actions.append("drain_water")
                    _notices.append("自动抽干积水（-%d德里）" % _w_cost)
                else:
                    _notices.append("资金不足，未能自动抽积水（需%d德里）" % _w_cost)
            if _timber < _timber_th:
                var _need_wood: int = ceili((100.0 - _timber) / 5.0)
                var _tb_cost: int = int(ceil(float(_need_wood * get_commodity_base_price("commodity_0013")) * _cost_mult))
                if _try_spend(_tb_cost, EconomyConstants.CATEGORY_OTHER_SPEND):
                    _timber = 100.0
                    _patches["timber_support"] = 100.0
                    _repair_cost += _tb_cost
                    _actions.append("refill_timber")
                    _notices.append("自动补齐坑木支撑（-%d德里）" % _tb_cost)
                else:
                    _notices.append("资金不足，未能自动补坑木（需%d德里）" % _tb_cost)
    if _repair_cost > 0:
        _st["total_auto_spend"] = int(_st.get("total_auto_spend", 0)) + _repair_cost

    # 2b. 全托管：风口期且状态健康时自动触发赶工
    if _mode == MODE_FULL and _can_run_auto and _in_window and int(_st.get("sprint_days_left", 0)) <= 0 and _workers > 0:
        var _healthy: bool = (_tool >= 50.0) and (_morale >= 40.0) and (not _food_depleted)
        if _ft == FACILITY_MINE:
            _healthy = _healthy and (_water < 60.0) and (_vein > 0.0)
        if _healthy and WSData.get_player_money() >= SPRINT_COST:
            var _sp: Dictionary = trigger_sprint(_ft)
            if bool(_sp.get("ok", false)):
                _auto_sprint_triggered = true
                _sprint_cost = int(_sp.get("cost", SPRINT_COST))
                _actions.append("auto_sprint")
                _notices.append("全权托管趁风口自动开启赶工（-%d德里）" % _sprint_cost)

    # 2c. 工头/全托管：库存超阈值自动折现
    if (_mode == MODE_FOREMAN or _mode == MODE_FULL) and _can_run_auto:
        var _sell_rate: float = FOREMAN_AUTO_SELL_RATE + (get_quick_sell_rate(_ft) - QUICK_SELL_BASE_RATE)
        var _comm_rate: float = FULL_AUTO_COMMISSION_RATE if _mode == MODE_FULL else 0.0
        if _ft == FACILITY_MINE and (_state_dict.get("ore_stock") is Dictionary):
            var _ore: Dictionary = _state_dict["ore_stock"].duplicate(true)
            var _tot_ore: int = int(float(_ore.get("iron", 0.0))) + int(float(_ore.get("copper", 0.0))) + int(float(_ore.get("silver", 0.0)))
            var _th_m: int = FULL_MINE_SELL_THRESHOLD if _mode == MODE_FULL else FOREMAN_MINE_SELL_THRESHOLD
            if _tot_ore >= _th_m:
                var _sr: Dictionary = execute_quick_sell(_ft, _ore, 1.0, _sell_rate, _comm_rate)
                if bool(_sr.get("ok", false)):
                    _auto_sold_income = int(_sr["net_payout"])
                    _auto_sold_commission = int(_sr["commission"])
                    _auto_sold_units = int(_sr["units"])
                    _patches["ore_stock"] = _sr["remaining_stock"]
                    _actions.append("auto_sell")
                    _notices.append("自动折现矿石 %d 件（+%d德里）" % [_auto_sold_units, _auto_sold_income])
        elif _ft == FACILITY_LUMBER and _state_dict.has("wood_stock"):
            var _wood_f: float = float(_state_dict.get("wood_stock", 0.0))
            var _th_w: int = FULL_LUMBER_SELL_THRESHOLD if _mode == MODE_FULL else FOREMAN_LUMBER_SELL_THRESHOLD
            if int(_wood_f) >= _th_w:
                var _sr2: Dictionary = execute_quick_sell(_ft, _wood_f, 1.0, _sell_rate, _comm_rate)
                if bool(_sr2.get("ok", false)):
                    _auto_sold_income = int(_sr2["net_payout"])
                    _auto_sold_commission = int(_sr2["commission"])
                    _auto_sold_units = int(_sr2["units"])
                    _patches["wood_stock"] = float(_sr2["remaining_stock"])
                    _actions.append("auto_sell")
                    _notices.append("自动折现木材 %d 件（+%d德里）" % [_auto_sold_units, _auto_sold_income])

    # 3. 计算当日生效倍率（在扣减 sprint_days_left 前计算，确保赶工第 1 天立刻生效）
    var _sprint_days_before: int = int(_st.get("sprint_days_left", 0))
    var _sprint_active: bool = _sprint_days_before > 0

    var _out_mult: float = float(_win_info.get("output_mult", 1.0)) if _in_window else 1.0
    var _silver_mult: float = float(_win_info.get("silver_mult", 1.0)) if _in_window else 1.0
    var _tool_wear_mult: float = float(_win_info.get("tool_wear_mult", 1.0)) if _in_window else 1.0
    var _forest_drain_mult: float = float(_win_info.get("forest_drain_mult", 1.0)) if _in_window else 1.0

    if _sprint_active:
        _out_mult *= (SPRINT_MULT_IN_WINDOW if _in_window else SPRINT_MULT_NORMAL)
        _tool_wear_mult *= SPRINT_TOOL_WEAR_MULT
        _st["sprint_days_left"] = _sprint_days_before - 1

    # 4. 所有当日倍率计算完成才轮换，下一次可操作的风口用于界面提示。
    var _win_evt: String = _advance_window(_ft, _st)
    var _next_win := get_window_info(_ft)
    if _win_evt == "window_started":
        _notices.append("风口开启：%s（%s，持续%d天）" % [str(_next_win.get("name", "")), str(_next_win.get("short_desc", "")), int(_st["window_days_left"])])

    # 5. 拍板提示（工头模式遇风口或矿脉耗尽；全托管遇矿脉耗尽）
    if _ft == FACILITY_MINE and _vein <= 0.0:
        _st["pending_decision"] = "vein_depleted"
        _st["pending_decision_text"] = "本层矿脉已耗尽，请决定是否加深矿井"
        _notices.append(_st["pending_decision_text"])
    elif _mode == MODE_FOREMAN and _can_run_auto and not _next_win.is_empty() and int(_st.get("sprint_days_left", 0)) <= 0:
        _st["pending_decision"] = "window_active"
        _st["pending_decision_text"] = "工头提示：%s（%s），待你拍板是否趁势赶工或快售" % [str(_next_win.get("name", "")), str(_next_win.get("short_desc", ""))]
        _notices.append(_st["pending_decision_text"])

    if not _notices.is_empty():
        _st["last_day_summary"] = " · ".join(_notices)
    elif _mode != MODE_MANUAL:
        _st["last_day_summary"] = "%s运行正常" % get_mode_label(_mode)

    return {
        "processed": true,
        "facility_type": _ft,
        "day": _current_day,
        "mode": _mode,
        "window_id": str(_st.get("window_id", "")),
        "window_name": str(_next_win.get("name", "")),
        "window_desc": str(_next_win.get("short_desc", "")),
        "window_days_left": int(_st.get("window_days_left", 0)),
        "sprint_active": _sprint_active,
        "sprint_days_left": int(_st.get("sprint_days_left", 0)),
        "auto_sprint_triggered": _auto_sprint_triggered,
        "output_mult": _out_mult,
        "silver_mult": _silver_mult,
        "water_delta_mult": _water_mult,
        "water_increase": _water_increase,
        "tool_wear_mult": _tool_wear_mult,
        "forest_drain_mult": _forest_drain_mult,
        "quick_sell_rate": get_quick_sell_rate(_ft),
        "wage_paid": _wage_paid,
        "repair_cost": _repair_cost,
        "sprint_cost": _sprint_cost,
        "total_spend": _wage_paid + _repair_cost + _sprint_cost,
        "auto_sold_income": _auto_sold_income,
        "auto_sold_commission": _auto_sold_commission,
        "auto_sold_units": _auto_sold_units,
        "actions": _actions,
        "patches": _patches,
        "pending_decision": str(_st.get("pending_decision", "")),
        "pending_decision_text": str(_st.get("pending_decision_text", "")),
        "notices": _notices,
        "foreman_days": int(_st.get("foreman_days", 0)),
    }


# ------------------------------------------------------------------ UI 快照（给界面一键渲染）

static func get_ui_snapshot(_facility_type: String, _owned: bool = false, _capacity: int = 0, _stock = null) -> Dictionary:
    var _ft: String = _normalize_facility(_facility_type)
    var _st: Dictionary = get_facility_state(_ft)
    var _win: Dictionary = get_window_info(_ft)
    var _foreman_chk: Dictionary = can_unlock_mode(_ft, MODE_FOREMAN, _owned, _capacity)
    var _full_chk: Dictionary = can_unlock_mode(_ft, MODE_FULL, _owned, _capacity)
    var _qs: Dictionary = calc_quick_sell_value(_ft, _stock if _stock != null else ({} if _ft == FACILITY_MINE else 0.0), 1.0)

    return {
        "facility_type": _ft,
        "mode": str(_st.get("mode", MODE_MANUAL)),
        "mode_label": get_mode_label(str(_st.get("mode", MODE_MANUAL))),
        "reserve_auto_repair": bool(_st.get("reserve_auto_repair", false)),
        "foreman_days": int(_st.get("foreman_days", 0)),
        "foreman_unlocked": bool(_foreman_chk.get("ok", false)),
        "foreman_lock_reason": str(_foreman_chk.get("reason", "")),
        "full_unlocked": bool(_full_chk.get("ok", false)),
        "full_lock_reason": str(_full_chk.get("reason", "")),
        "window_id": str(_st.get("window_id", "")),
        "window_name": str(_win.get("name", "")),
        "window_desc": str(_win.get("short_desc", "")),
        "window_days_left": int(_st.get("window_days_left", 0)),
        "window_cooldown": int(_st.get("window_cooldown", 0)),
        "sprint_days_left": int(_st.get("sprint_days_left", 0)),
        "sprint_cost": SPRINT_COST,
        "quick_sell_rate": float(_qs.get("rate", QUICK_SELL_BASE_RATE)),
        "quick_sell_payout": int(_qs.get("payout", 0)),
        "quick_sell_units": int(_qs.get("units", 0)),
        "pending_decision": str(_st.get("pending_decision", "")),
        "pending_decision_text": str(_st.get("pending_decision_text", "")),
        "last_day_summary": str(_st.get("last_day_summary", "")),
    }
