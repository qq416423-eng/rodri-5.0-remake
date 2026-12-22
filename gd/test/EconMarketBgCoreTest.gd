# 经营支柱 v3.1 Phase 0：后台市场经济循环核心验证（无头自测）
#
# 核对：
#   1. 零玩家、零战争 120 天长跑：每日资金守恒误差 == 0、货物守恒误差 == 0、无负库存/负现金
#   2. 价格不死水、不炸穿：亚麻布与蜡块存在真实波动与多次转向，且严守 [7500, 13500] 基点区间
#   3. 商号自主行为：满载发车、缩量/清仓/停运、改线、车轴大修均在真实闭环中自然发生
#   4. 三条无战争分化历史（default / cash_crunch / village_glut）呈现不同价格轨迹与自然机会
#   5. 三层需求（需要 / 买得起 / 愿意买）准确区分刚需口粮与弹性商品
#   6. 幂等防重、跳天补算上限、开关停用保护与 120 天耗时 < 50ms
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_setup_env()
	_test_120_day_zero_war_conservation_and_dynamics()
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
	_character["name"] = "后台市场测试"
	WSData.init_player(_character)
	WSData.system_counter = 10.0
	WSData.economy_data = {}


# ------------------------------------------------------------------ 1. 120 天零战争长跑

func _test_120_day_zero_war_conservation_and_dynamics() -> void:
	var _state: Dictionary = EconomyMarketBgUtils.reset_state(0, "default")
	var _all_invariants_ok: bool = true
	var _first_inv_err: String = ""
	var _all_bp_bounded: bool = true

	var _k_linen_hist: Array[int] = []
	var _k_wax_hist: Array[int] = []
	var _lv_linen_hist: Array[int] = []

	# 纯仿真耗时基准（不含测试自身的每日守恒巡检开销）
	var _bench_state: Dictionary = EconomyMarketBgUtils.build_initial_state(0, "default")
	var _t0: int = Time.get_ticks_usec()
	EconomyMarketBgUtils.step_days(_bench_state, 120)
	var _elapsed_ms: float = float(Time.get_ticks_usec() - _t0) / 1000.0

	for _day in range(1, 121):
		EconomyMarketBgUtils.step_days(_state, 1)
		var _inv: Dictionary = EconomyMarketBgUtils.verify_invariants(_state)
		if not bool(_inv["ok"]) and _all_invariants_ok:
			_all_invariants_ok = false
			_first_inv_err = "day=%d inv=%s" % [_day, str(_inv)]

		for _loc: String in C.PILOT_LOCATIONS:
			for _uid: String in C.PILOT_GOODS:
				var _bp: int = int(_state["nodes"][_loc]["price_bp"][_uid])
				if _bp < C.PRICE_BP_MIN or _bp > C.PRICE_BP_MAX:
					_all_bp_bounded = false

		_k_linen_hist.append(int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN]))
		_k_wax_hist.append(int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_WAX]))
		_lv_linen_hist.append(int(_state["nodes"][C.LOC_LIGHT_VILLAGE]["price_bp"][C.GOODS_LINEN]))

	_check("120天零战争每日资金与货物严格守恒且无负值", _all_invariants_ok, _first_inv_err)
	_check("120天全部价格压力严守 [7500, 13500] 基点区间", _all_bp_bounded)
	_check("120天纯仿真耗时 < 50ms（手机端单日 < 0.42ms）", _elapsed_ms < 50.0,
		"elapsed_ms=%.2f" % _elapsed_ms)

	var _linen_span: int = _array_max(_k_linen_hist) - _array_min(_k_linen_hist)
	var _wax_span: int = _array_max(_k_wax_hist) - _array_min(_k_wax_hist)
	var _linen_turns: int = _count_direction_turns(_k_linen_hist)
	var _wax_turns: int = _count_direction_turns(_k_wax_hist)

	print("    [diag default 120d] elapsed=%.2fms K_linen=[%d..%d] span=%d turns=%d | K_wax=[%d..%d] span=%d turns=%d | LV_linen=[%d..%d]" % [
		_elapsed_ms,
		_array_min(_k_linen_hist), _array_max(_k_linen_hist), _linen_span, _linen_turns,
		_array_min(_k_wax_hist), _array_max(_k_wax_hist), _wax_span, _wax_turns,
		_array_min(_lv_linen_hist), _array_max(_lv_linen_hist),
	])
	print("    [diag actors 120d] cash: LV=%d WV=%d KHH=%d DEP=%d DHH=%d BLUE=%d DELA=%d escrow=%d" % [
		int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]),
		int(_state["actors"][C.ACTOR_WING_VILLAGE]["cash"]),
		int(_state["actors"][C.ACTOR_KRISTALA_HH]["cash"]),
		int(_state["actors"][C.ACTOR_KRISTALA_DEPOT]["cash"]),
		int(_state["actors"][C.ACTOR_DELA_HH]["cash"]),
		int(_state["actors"][C.ACTOR_BLUE_BANNER]["cash"]),
		int(_state["actors"][C.ACTOR_DELA_CARRIER]["cash"]),
		int(_state["escrow_cash"]),
	])
	print("    [diag stats 120d] produced=%s consumed=%s modes=%s rumors=%d" % [
		str(_state["stats"]["produced"]),
		str(_state["stats"]["consumed"]),
		str(_state["stats"]["carrier_modes"]),
		(_state["rumor_ring"] as Array).size(),
	])

	_check("克里斯塔拉亚麻布存在真实波动（极差 >= 1000 bp 且转向 >= 2 次）",
		_linen_span >= 1000 and _linen_turns >= 2,
		"span=%d turns=%d" % [_linen_span, _linen_turns])
	_check("克里斯塔拉蜡块存在真实波动（极差 >= 800 bp 且转向 >= 2 次）",
		_wax_span >= 800 and _wax_turns >= 2,
		"span=%d turns=%d" % [_wax_span, _wax_turns])

	var _prod: Dictionary = _state["stats"]["produced"]
	var _cons: Dictionary = _state["stats"]["consumed"]
	_check("四类商品均有真实生产与消耗",
		int(_prod[C.GOODS_BREAD]) > 40 and int(_prod[C.GOODS_LINEN]) > 40 \
		and int(_prod[C.GOODS_WAX]) > 40 and int(_prod[C.GOODS_TIMBER]) > 40 \
		and int(_cons[C.GOODS_BREAD]) > 40 and int(_cons[C.GOODS_LINEN]) > 30 \
		and int(_cons[C.GOODS_WAX]) > 30 and int(_cons[C.GOODS_TIMBER]) > 20,
		"prod=%s cons=%s" % [str(_prod), str(_cons)])

	var _modes: Dictionary = _state["stats"]["carrier_modes"]
	_check("商号自主发生满载发车、改线与修车",
		int(_modes["full_dispatch"]) > 10 and int(_modes["route_switch"]) > 5 and int(_modes["repair"]) >= 2,
		str(_modes))
	_check("蓝旗商号与德拉商队均真实跑动多趟",
		int(_state["actors"][C.ACTOR_BLUE_BANNER]["trips_done"]) >= 10 \
		and int(_state["actors"][C.ACTOR_DELA_CARRIER]["trips_done"]) >= 8,
		"blue=%d dela=%d" % [
			int(_state["actors"][C.ACTOR_BLUE_BANNER]["trips_done"]),
			int(_state["actors"][C.ACTOR_DELA_CARRIER]["trips_done"])
		])
	_check("传闻环形缓冲区有内容且严控上限 <= 8",
		not (_state["rumor_ring"] as Array).is_empty() and (_state["rumor_ring"] as Array).size() <= C.MAX_RUMOR_RING)


# ------------------------------------------------------------------ 2. 三条无战争分化历史

func _test_three_divergent_histories() -> void:
	# 场景 B：商号周转卡壳 + 大车场缺料积压
	var _s_crunch: Dictionary = EconomyMarketBgUtils.build_initial_state(0, "cash_crunch")
	var _crunch_saw_split: bool = false
	var _crunch_peak_linen: int = 0
	var _crunch_ok: bool = true
	for _d in range(1, 61):
		EconomyMarketBgUtils.step_days(_s_crunch, 1)
		if not bool(EconomyMarketBgUtils.verify_invariants(_s_crunch)["ok"]):
			_crunch_ok = false
		_crunch_peak_linen = maxi(_crunch_peak_linen, int(_s_crunch["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN]))
		for _o in _s_crunch["offers"]:
			if _o is Dictionary and str(_o.get("kind", "")) == "kristala_canopy_split":
				_crunch_saw_split = true

	var _crunch_modes: Dictionary = _s_crunch["stats"]["carrier_modes"]
	print("    [diag cash_crunch 60d] peak_K_linen=%d saw_split=%s modes=%s" % [
		_crunch_peak_linen, str(_crunch_saw_split), str(_crunch_modes)
	])
	_check("场景 B（商号卡壳）60 天全程资金与货物严格守恒", _crunch_ok)
	_check("场景 B 自然涌现大车场修篷分单（2 布 + 1 蜡）", _crunch_saw_split)
	_check("场景 B 触发商号缩量/清仓/停运中的至少两种应对",
		(int(_crunch_modes["reduced_dispatch"]) > 0 or int(_crunch_modes["liquidate"]) > 0) \
		and (int(_crunch_modes["pause"]) > 0 or int(_crunch_modes["repair"]) > 0),
		str(_crunch_modes))

	# 场景 C：产区压库滞销 + 市民手头偏紧
	var _s_glut: Dictionary = EconomyMarketBgUtils.build_initial_state(0, "village_glut")
	var _glut_saw_clearance: bool = false
	var _glut_min_lv_linen: int = 99999
	var _glut_early_k_linen_sum: int = 0
	var _glut_ok: bool = true
	for _d in range(1, 61):
		EconomyMarketBgUtils.step_days(_s_glut, 1)
		if not bool(EconomyMarketBgUtils.verify_invariants(_s_glut)["ok"]):
			_glut_ok = false
		var _lv_bp: int = int(_s_glut["nodes"][C.LOC_LIGHT_VILLAGE]["price_bp"][C.GOODS_LINEN])
		_glut_min_lv_linen = mini(_glut_min_lv_linen, _lv_bp)
		if _d <= 15:
			_glut_early_k_linen_sum += int(_s_glut["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])
		for _o in _s_glut["offers"]:
			if _o is Dictionary and str(_o.get("kind", "")) == "light_village_clearance":
				_glut_saw_clearance = true

	print("    [diag village_glut 60d] min_LV_linen=%d early15_avg_K_linen=%d saw_clearance=%s" % [
		_glut_min_lv_linen, _glut_early_k_linen_sum / 15, str(_glut_saw_clearance)
	])
	_check("场景 C（产区滞销）60 天全程资金与货物严格守恒", _glut_ok)
	_check("场景 C 自然触发光村降价清仓窗口", _glut_saw_clearance and _glut_min_lv_linen <= 8500,
		"min_lv=%d saw=%s" % [_glut_min_lv_linen, str(_glut_saw_clearance)])
	_check("同城三条历史真实分化：卡壳峰值布价显著高于滞销前期均价",
		_crunch_peak_linen >= (_glut_early_k_linen_sum / 15) + 1200,
		"crunch_peak=%d glut_early_avg=%d" % [_crunch_peak_linen, _glut_early_k_linen_sum / 15])


# ------------------------------------------------------------------ 3. 三层需求区分

func _test_three_layer_demand_logic() -> void:
	var _state: Dictionary = EconomyMarketBgUtils.build_initial_state(0, "default")
	var _khh: Dictionary = _state["actors"][C.ACTOR_KRISTALA_HH]
	_khh["stock"][C.GOODS_BREAD] = 0
	_khh["stock"][C.GOODS_LINEN] = 0
	_khh["cash"] = 180 # 低于安全垫 240，但够买 1 份黑面包

	var _buy_bread: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_KRISTALA_HH, _khh, C.LOC_KRISTALA, C.GOODS_BREAD, 120, 5
	)
	var _buy_linen_poor: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_KRISTALA_HH, _khh, C.LOC_KRISTALA, C.GOODS_LINEN, 150, 5
	)
	_check("手头紧时：仍会先买刚需黑面包，但暂缓买弹性商品亚麻布",
		_buy_bread >= 1 and _buy_linen_poor == 0,
		"bread=%d linen=%d" % [_buy_bread, _buy_linen_poor])

	# 有钱但对方漫天要价：不愿意买；降回心理价位则立刻成交
	_khh["cash"] = 1500
	var _buy_linen_overpriced: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_KRISTALA_HH, _khh, C.LOC_KRISTALA, C.GOODS_LINEN, 220, 5
	)
	var _buy_linen_fair: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_KRISTALA_HH, _khh, C.LOC_KRISTALA, C.GOODS_LINEN, 165, 5
	)
	_check("有钱时仍按意愿价决策：溢价拒买，回归合理价位后购买",
		_buy_linen_overpriced == 0 and _buy_linen_fair >= 1,
		"overpriced=%d fair=%d" % [_buy_linen_overpriced, _buy_linen_fair])


# ------------------------------------------------------------------ 4. 幂等、跳天补算与开关保护

func _test_idempotency_catchup_and_killswitch() -> void:
	WSData.economy_data = {}
	WSData.system_counter = 20.0
	_check("未跑每日链前 has_active_state 为假，桥接倍率恒为 1.0",
		not EconomyMarketBgUtils.has_active_state() \
		and is_equal_approx(EconomyMarketBgUtils.get_price_bridge_ratio(C.LOC_KRISTALA, C.GOODS_LINEN), 1.0))

	var _s1: int = EconomyMarketBgUtils.on_day_pass()
	var _s2: int = EconomyMarketBgUtils.on_day_pass()
	_check("同一世界日重复调用 on_day_pass 幂等（首次=1，二次=0）",
		_s1 == 1 and _s2 == 0, "s1=%d s2=%d" % [_s1, _s2])

	# 跳天 100 天：最多补算 MAX_CATCHUP_DAYS (30) 天且守恒不坏
	WSData.system_counter = 120.0
	var _s3: int = EconomyMarketBgUtils.on_day_pass()
	var _inv: Dictionary = EconomyMarketBgUtils.verify_invariants(EconomyMarketBgUtils.get_state())
	_check("跳天 100 天受上限保护（<= 30 天）且账目完全守恒",
		_s3 == C.MAX_CATCHUP_DAYS and bool(_inv["ok"]), "s3=%d inv=%s" % [_s3, str(_inv)])

	# 停用开关：冻结推进，价格倍率回退 1.0，已结算数据保留
	var _ticks_before: int = int(EconomyMarketBgUtils.get_state()["sim_ticks"])
	EconomyMarketBgUtils.set_enabled(false)
	WSData.system_counter = 125.0
	var _s4: int = EconomyMarketBgUtils.on_day_pass()
	_check("关闭开关后冻结推进且桥接倍率立刻回退 1.0",
		_s4 == 0 and int(EconomyMarketBgUtils.get_state()["sim_ticks"]) == _ticks_before \
		and is_equal_approx(EconomyMarketBgUtils.get_price_bridge_ratio(C.LOC_KRISTALA, C.GOODS_LINEN), 1.0))
	EconomyMarketBgUtils.set_enabled(true)


# ------------------------------------------------------------------ 辅助统计

static func _array_min(_arr: Array[int]) -> int:
	var _m: int = _arr[0]
	for _v: int in _arr:
		if _v < _m:
			_m = _v
	return _m


static func _array_max(_arr: Array[int]) -> int:
	var _m: int = _arr[0]
	for _v: int in _arr:
		if _v > _m:
			_m = _v
	return _m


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
