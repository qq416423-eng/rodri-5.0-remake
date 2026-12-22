# 经营支柱 v3.1 Phase 0 & Phase 4：全大陆 8 城 39 村后台市场核心 + 365 天零战争性能压测
#
# 核对：
#   1. 全大陆 10 节点（8 城 + 光村/翼村，39 村全映射）+ 5 核心商品 + 4 跨城商号
#   2. 零玩家、零战争连续 365 天长跑：每日资金守恒误差 == 0、货物守恒误差 == 0、无负值
#   3. 全大陆 365 天纯仿真耗时单日 < 1.5ms（手机端轻量），存档增量 < 25KB
#   4. 东西部全部 8 座城市均存在真实价格波动，5 种商品（含盐）均真实生产与消耗，4 家商号全部自主跑动
#   5. 三条无战争分化历史（default / cash_crunch / village_glut）真实分化且各自守恒
#   6. 三层需求（需要 / 买得起 / 愿意买）与幂等/跳天上限/开关保护
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_setup_env()
	_test_365_day_continent_zero_war_and_perf()
	_test_three_divergent_histories()
	_test_three_layer_demand_logic()
	_test_idempotency_catchup_and_killswitch()
	print("ECON_MARKET_BG_CORE_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		printerr("  FAIL ", _name, " ", _detail)


func _setup_env() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "全大陆后台测试"
	WSData.init_player(_character)
	WSData.system_counter = 10.0
	WSData.economy_data = {}


# ------------------------------------------------------------------ 1. 365 天全大陆零战争压测

func _test_365_day_continent_zero_war_and_perf() -> void:
	# 纯仿真性能基准（全大陆 8 城 39 村 + 4 商号连跑 365 天）
	var _bench_state: Dictionary = EconomyMarketBgUtils.build_initial_state(0, "default")
	var _t0: int = Time.get_ticks_usec()
	EconomyMarketBgUtils.step_days(_bench_state, 365)
	var _elapsed_ms: float = float(Time.get_ticks_usec() - _t0) / 1000.0
	var _ms_per_day: float = _elapsed_ms / 365.0

	var _state: Dictionary = EconomyMarketBgUtils.reset_state(0, "default")
	var _all_inv_ok: bool = true
	var _first_err: String = ""
	var _all_bp_bounded: bool = true

	var _city_min: Dictionary = {}
	var _city_max: Dictionary = {}
	var _k_linen_hist: Array[int] = []
	var _k_wax_hist: Array[int] = []
	var _idora_salt_hist: Array[int] = []

	for _c: String in C.CITY_LOCATIONS:
		_city_min[_c] = 99999
		_city_max[_c] = 0

	for _day in range(1, 366):
		EconomyMarketBgUtils.step_days(_state, 1)
		var _inv: Dictionary = EconomyMarketBgUtils.verify_invariants(_state)
		if not bool(_inv["ok"]) and _all_inv_ok:
			_all_inv_ok = false
			_first_err = "day=%d inv=%s" % [_day, str(_inv)]

		for _loc: String in C.ALL_NODES:
			for _uid: String in C.CORE_GOODS:
				var _bp: int = int(_state["nodes"][_loc]["price_bp"][_uid])
				if _bp < C.PRICE_BP_MIN or _bp > C.PRICE_BP_MAX:
					_all_bp_bounded = false
		for _c: String in C.CITY_LOCATIONS:
			for _uid: String in C.CORE_GOODS:
				var _bp2: int = int(_state["nodes"][_c]["price_bp"][_uid])
				_city_min[_c] = mini(int(_city_min[_c]), _bp2)
				_city_max[_c] = maxi(int(_city_max[_c]), _bp2)

		_k_linen_hist.append(int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN]))
		_k_wax_hist.append(int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_WAX]))
		_idora_salt_hist.append(int(_state["nodes"][C.LOC_IDORA]["price_bp"][C.GOODS_SALT]))

	var _json_bytes: int = JSON.stringify(_state).to_utf8_buffer().size()
	var _prod: Dictionary = _state["stats"]["produced"]
	var _cons: Dictionary = _state["stats"]["consumed"]
	var _modes: Dictionary = _state["stats"]["carrier_modes"]

	print("    [diag continent 365d] elapsed=%.2fms (%.3fms/day) json_bytes=%d rumors=%d offers=%d" % [
		_elapsed_ms, _ms_per_day, _json_bytes, (_state["rumor_ring"] as Array).size(), (_state["offers"] as Array).size()
	])
	print("    [diag stats 365d] produced=%s consumed=%s modes=%s" % [str(_prod), str(_cons), str(_modes)])
	print("    [diag carriers 365d] blue=%d dela=%d steppe=%d oasis=%d" % [
		int(_state["actors"][C.ACTOR_BLUE_BANNER]["trips_done"]),
		int(_state["actors"][C.ACTOR_DELA_CARRIER]["trips_done"]),
		int(_state["actors"][C.ACTOR_STEPPE_CARAVAN]["trips_done"]),
		int(_state["actors"][C.ACTOR_OASIS_GUILD]["trips_done"]),
	])

	_check("全大陆 365 天零战争每日资金与货物严格守恒且无负值", _all_inv_ok, _first_err)
	_check("全大陆 365 天全部价格压力严守 [7500, 13500] 基点区间", _all_bp_bounded)
	_check("全大陆单日纯仿真耗时 < 1.5ms（手机端性能达标）", _ms_per_day < 1.5, "ms/day=%.3f" % _ms_per_day)
	_check("全大陆 365 天后存档增量 < 25KB（有界不膨胀）", _json_bytes < 25600, "bytes=%d" % _json_bytes)

	var _active_cities: int = 0
	for _c: String in C.CITY_LOCATIONS:
		if int(_city_max[_c]) - int(_city_min[_c]) >= 1000:
			_active_cities += 1
	_check("全大陆 8 座大城全部存在真实供需波动（>= 1000 bp）", _active_cities == 8, "active=%d/8" % _active_cities)
	_check("克里斯塔拉亚麻布与蜡块均有多轮转向",
		_count_direction_turns(_k_linen_hist) >= 4 and _count_direction_turns(_k_wax_hist) >= 4,
		"linen_turns=%d wax_turns=%d" % [_count_direction_turns(_k_linen_hist), _count_direction_turns(_k_wax_hist)])
	_check("5 种核心商品（含沙漠盐）均真实生产与消耗",
		int(_prod[C.GOODS_BREAD]) > 150 and int(_prod[C.GOODS_LINEN]) > 120 \
		and int(_prod[C.GOODS_WAX]) > 120 and int(_prod[C.GOODS_TIMBER]) > 120 and int(_prod[C.GOODS_SALT]) > 80 \
		and int(_cons[C.GOODS_BREAD]) > 150 and int(_cons[C.GOODS_LINEN]) > 100 \
		and int(_cons[C.GOODS_WAX]) > 100 and int(_cons[C.GOODS_TIMBER]) > 100 and int(_cons[C.GOODS_SALT]) > 70,
		"prod=%s cons=%s" % [str(_prod), str(_cons)])
	_check("4 家跨城商号（蓝旗/德拉/草原/绿洲）全部自主跑动多趟并改线修车",
		int(_state["actors"][C.ACTOR_BLUE_BANNER]["trips_done"]) >= 20 \
		and int(_state["actors"][C.ACTOR_DELA_CARRIER]["trips_done"]) >= 20 \
		and int(_state["actors"][C.ACTOR_STEPPE_CARAVAN]["trips_done"]) >= 20 \
		and int(_state["actors"][C.ACTOR_OASIS_GUILD]["trips_done"]) >= 20 \
		and int(_modes["route_switch"]) >= 40 and int(_modes["repair"]) >= 10)
	_check("39 座村庄全量映射至所属市场枢纽节点", _check_all_39_villages_mapped())


func _check_all_39_villages_mapped() -> bool:
	for _i in range(1, 40):
		var _code: String = "MWVillage%04d" % _i
		if EconomyMarketBgUtils.resolve_node_code(_code) == "":
			return false
	return true


# ------------------------------------------------------------------ 2. 三条无战争分化历史

func _test_three_divergent_histories() -> void:
	var _s_crunch: Dictionary = EconomyMarketBgUtils.build_initial_state(0, "cash_crunch")
	var _crunch_saw_split: bool = false
	var _crunch_saw_crunch_card: bool = false
	var _crunch_peak_linen: int = 0
	var _crunch_ok: bool = true
	for _d in range(1, 61):
		EconomyMarketBgUtils.step_days(_s_crunch, 1)
		if not bool(EconomyMarketBgUtils.verify_invariants(_s_crunch)["ok"]):
			_crunch_ok = false
		_crunch_peak_linen = maxi(_crunch_peak_linen, int(_s_crunch["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN]))
		for _o in _s_crunch["offers"]:
			if _o is Dictionary:
				if str(_o.get("kind", "")) == "kristala_canopy_split":
					_crunch_saw_split = true
				if str(_o.get("type", "")) == "carrier_crunch":
					_crunch_saw_crunch_card = true

	var _crunch_modes: Dictionary = _s_crunch["stats"]["carrier_modes"]
	_check("场景 B（商号卡壳）60 天全大陆严格守恒", _crunch_ok)
	_check("场景 B 自然涌现阿岚修篷分单与商号卡壳三选一出路卡", _crunch_saw_split and _crunch_saw_crunch_card,
		"split=%s crunch=%s" % [str(_crunch_saw_split), str(_crunch_saw_crunch_card)])
	_check("场景 B 触发商号缩量/清仓/停运/修车应对",
		(int(_crunch_modes["reduced_dispatch"]) > 0 or int(_crunch_modes["liquidate"]) > 0) \
		and int(_crunch_modes["repair"]) > 0, str(_crunch_modes))

	var _s_glut: Dictionary = EconomyMarketBgUtils.build_initial_state(0, "village_glut")
	var _glut_saw_clearance: bool = false
	var _glut_min_lv_linen: int = 99999
	var _glut_early_k_linen_sum: int = 0
	var _glut_ok: bool = true
	for _d in range(1, 61):
		EconomyMarketBgUtils.step_days(_s_glut, 1)
		if not bool(EconomyMarketBgUtils.verify_invariants(_s_glut)["ok"]):
			_glut_ok = false
		_glut_min_lv_linen = mini(_glut_min_lv_linen, int(_s_glut["nodes"][C.LOC_LIGHT_VILLAGE]["price_bp"][C.GOODS_LINEN]))
		if _d <= 15:
			_glut_early_k_linen_sum += int(_s_glut["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])
		for _o in _s_glut["offers"]:
			if _o is Dictionary and str(_o.get("kind", "")) == "light_village_clearance":
				_glut_saw_clearance = true

	_check("场景 C（产区滞销）60 天全大陆严格守恒", _glut_ok)
	_check("场景 C 自然触发光村压库清仓甩卖卡", _glut_saw_clearance and _glut_min_lv_linen <= 8600)
	_check("三条无战争历史真实分化：卡壳峰值布价显著高于滞销前期均价",
		_crunch_peak_linen >= (_glut_early_k_linen_sum / 15) + 1200,
		"crunch_peak=%d glut_early_avg=%d" % [_crunch_peak_linen, _glut_early_k_linen_sum / 15])


# ------------------------------------------------------------------ 3. 三层需求区分

func _test_three_layer_demand_logic() -> void:
	var _state: Dictionary = EconomyMarketBgUtils.build_initial_state(0, "default")
	var _khh: Dictionary = _state["actors"][C.ACTOR_KRISTALA_HH]
	_khh["stock"][C.GOODS_BREAD] = 0
	_khh["stock"][C.GOODS_LINEN] = 0
	_khh["cash"] = 180

	var _buy_bread: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_KRISTALA_HH, _khh, C.LOC_KRISTALA, C.GOODS_BREAD, 120, 5
	)
	var _buy_linen_poor: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_KRISTALA_HH, _khh, C.LOC_KRISTALA, C.GOODS_LINEN, 150, 5
	)
	_check("手头紧时：仍先买刚需黑面包，暂缓买亚麻布", _buy_bread >= 1 and _buy_linen_poor == 0)

	_khh["cash"] = 1500
	var _buy_linen_overpriced: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_KRISTALA_HH, _khh, C.LOC_KRISTALA, C.GOODS_LINEN, 220, 5
	)
	var _buy_linen_fair: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_KRISTALA_HH, _khh, C.LOC_KRISTALA, C.GOODS_LINEN, 165, 5
	)
	_check("有钱时仍按意愿价决策：溢价拒买，合理价位成交", _buy_linen_overpriced == 0 and _buy_linen_fair >= 1)


# ------------------------------------------------------------------ 4. 幂等、跳天补算与开关保护

func _test_idempotency_catchup_and_killswitch() -> void:
	WSData.economy_data = {}
	WSData.system_counter = 20.0
	_check("未激活前桥接倍率恒为 1.0",
		not EconomyMarketBgUtils.has_active_state() \
		and is_equal_approx(EconomyMarketBgUtils.get_price_bridge_ratio(C.LOC_KRISTALA, C.GOODS_LINEN), 1.0))

	var _s1: int = EconomyMarketBgUtils.on_day_pass()
	var _s2: int = EconomyMarketBgUtils.on_day_pass()
	_check("同一世界日重复调用 on_day_pass 幂等", _s1 == 1 and _s2 == 0)

	WSData.system_counter = 120.0
	var _s3: int = EconomyMarketBgUtils.on_day_pass()
	var _inv: Dictionary = EconomyMarketBgUtils.verify_invariants(EconomyMarketBgUtils.get_state())
	_check("跳天 100 天受 30 天上限保护且账目守恒", _s3 == C.MAX_CATCHUP_DAYS and bool(_inv["ok"]))

	var _ticks_before: int = int(EconomyMarketBgUtils.get_state()["sim_ticks"])
	EconomyMarketBgUtils.set_enabled(false)
	WSData.system_counter = 125.0
	var _s4: int = EconomyMarketBgUtils.on_day_pass()
	_check("关闭开关后冻结推进且桥接倍率立刻回退 1.0",
		_s4 == 0 and int(EconomyMarketBgUtils.get_state()["sim_ticks"]) == _ticks_before \
		and is_equal_approx(EconomyMarketBgUtils.get_price_bridge_ratio(C.LOC_KRISTALA, C.GOODS_LINEN), 1.0))
	EconomyMarketBgUtils.set_enabled(true)


static func _count_direction_turns(_arr: Array[int]) -> int:
	var _turns: int = 0
	var _dir: int = 0
	for _i in range(1, _arr.size()):
		var _diff: int = _arr[_i] - _arr[_i - 1]
		if _diff == 0:
			continue
		var _new_dir: int = 1 if _diff > 0 else -1
		if _dir != 0 and _new_dir != _dir:
			_turns += 1
		_dir = _new_dir
	return _turns
