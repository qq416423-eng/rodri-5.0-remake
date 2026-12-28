# 经营支柱总任务清单 · 交付 3《十二产业和七项工程要有人用》跨系统联合验收
# 覆盖：德拉四户拼棚份额拆清与单户退出、十二产业逐行决策与后果、七项工程全生命周期(含有效与无人使用反例)、赫尔加去留与商人合办/旧设施回退
# 运行：godot --headless --fixed-fps 60 --path . res://tscn/test/EconDelivery3IndustriesProjectsTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _check(_label: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _label)
	else:
		_fail += 1
		printerr("  FAIL ", _label, " :: ", _detail)


func _reset(_day: int = 10) -> Dictionary:
	seed(20260303)
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.player_data = {"money": 20000, "goods": [], "team": [], "morale": 60.0}
	WSData.system_counter = float(_day)
	WSData.economy_data = {}
	return BG.reset_state(_day, "default")


func _rebaseline(_st: Dictionary) -> void:
	_st["invariant_initial_cash"] = BG.get_total_cash(_st)
	_st["player_net_cash_out"] = 0
	var _s3: Dictionary = EconomyStage3IntelPeerUtils._get_s3(_st)
	_s3["peer_income"] = 0
	_s3["peer_net_sold"] = {}
	_st["stats"]["initial_goods"] = BG.get_total_goods(_st)
	for _uid: String in C.CORE_GOODS:
		_st["stats"]["produced"][_uid] = 0
		_st["stats"]["consumed"][_uid] = 0
		_st["stats"]["player_net_sold"][_uid] = 0


func _ready() -> void:
	print("=== EconDelivery3IndustriesProjectsTest START ===")
	_test_1_dela_four_households_share_split_and_withdraw()
	_test_2_all_twelve_industries_decisions_and_consequences()
	_test_3_all_seven_projects_live_usage_and_unused_counterexample()
	_test_4_helga_stay_leave_and_merchant_cofund_fallback()
	print("ECON_DELIVERY3_INDUSTRIES_PROJECTS pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _test_1_dela_four_households_share_split_and_withdraw() -> void:
	var _st: Dictionary = _reset(12)
	_st["actors"][C.ACTOR_DELA_HH]["cash"] = 2000
	_st["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_TIMBER] = 4
	_st["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 6
	_rebaseline(_st)
	var _cash_before: int = BG.get_total_cash(_st)
	var _fund: Dictionary = S5.fund_live_canopy(_st)
	var _canopy: Dictionary = S5.get_stage5_readonly(_st).get("live_canopy", {})
	var _hh_list: Array = _canopy.get("households", [])
	var _sum_shares: int = 0
	for _h in _hh_list:
		_sum_shares += int(_h.get("share", 0))
	var _wd: Dictionary = S5.withdraw_live_canopy_household(_st, "dela_stall_4")
	var _cash_after: int = BG.get_total_cash(_st)
	_check("德拉四户拼棚拆清四份份额(合计严格等于棚款不增总购买力)且支持单户独立退出",
		bool(_fund.get("ok", false)) and _hh_list.size() == 4
		and _sum_shares == int(_canopy.get("cost", -1))
		and bool(_wd.get("ok", false)) and int(_wd.get("active_households", 0)) == 3
		and _cash_after == _cash_before and bool(BG.verify_invariants(_st)["ok"]))


func _test_2_all_twelve_industries_decisions_and_consequences() -> void:
	var _st: Dictionary = _reset(12)
	var _cases: Array = [
		{"ind": "mining_smelting", "dec": "smith_repair_priority", "p": {"ore_stock": 4, "smith_need": 2}},
		{"ind": "forestry", "dec": "cart_repair_first", "p": {"timber_avail": 3, "urgent_need": 2}},
		{"ind": "farming", "dec": "keep_seed_and_sell_surplus", "p": {"grain_stock": 8, "seed_reserve": 3, "buyer_payable": 2}},
		{"ind": "livestock", "dec": "rent_draft_animals", "p": {"draft_animals": 2, "dispatching_now": true}},
		{"ind": "military_supply", "dec": "military_order", "p": {"treasury_cash": 600, "order_price": 300, "truce_called": false}},
		{"ind": "textile", "dec": "make_canopy", "p": {"linen_stock": 3}},
		{"ind": "brewing", "dec": "banquet_order", "p": {"brew_stock": 4, "banquet_qty": 2, "cancelled": false}},
		{"ind": "luxury", "dec": "rent_then_sell", "p": {"ware_stock": 2, "rented_out": 1}},
		{"ind": "trade_pool", "dec": "share_with_peer", "p": {"slots_total": 4, "owner_a_qty": 2, "owner_b_qty": 2, "b_cancelled": false}},
		{"ind": "talent", "dec": "train_apprentice", "p": {"master_busy_days": 2, "has_student": true}},
		{"ind": "livelihood_medicine", "dec": "mobile_clinic", "p": {"herb_stock": 3, "need_herbs": 2, "healer_free": true}},
		{"ind": "captives_migrants", "dec": "voluntary_hire", "p": {"migrant_count": 3, "housing_slots": 3, "wage_budget": 180}},
	]
	var _ok_count: int = 0
	for _c in _cases:
		var _r: Dictionary = S5.execute_industry_decision(_st, str(_c["ind"]), str(_c["dec"]), _c["p"])
		if bool(_r.get("ok", false)):
			_ok_count += 1
		else:
			printerr("  INDUSTRY_FAIL ", _c["ind"], " -> ", _r)
	_check("十二产业全套专属决策与后果校验通过(12/12)且零造钱守恒",
		_ok_count == 12 and bool(BG.verify_invariants(_st)["ok"]), "ok=%d/12" % _ok_count)


func _test_3_all_seven_projects_live_usage_and_unused_counterexample() -> void:
	var _st: Dictionary = _reset(20)
	_st["actors"][C.ACTOR_WING_VILLAGE]["stock"][C.GOODS_TIMBER] = 20
	_rebaseline(_st)
	var _types: Array = ["bridge", "canal", "wall_tower", "granary_warehouse", "port_or_market", "academy", "temple"]
	var _locs: Array = [C.LOC_DELA, C.LOC_DELA, C.LOC_KRISTALA, C.LOC_LIGHT_VILLAGE, C.LOC_KRISTALA, C.LOC_DELA, C.LOC_KRISTALA]
	var _pids: Dictionary = {}
	for _i in range(_types.size()):
		var _pt: String = str(_types[_i])
		var _loc: String = str(_locs[_i])
		var _pr: Dictionary = S5.propose_local_project(_st, {
			"project_type": _pt, "location_code": _loc, "has_waterway": false,
			"timber_req": 1, "cash_req": 40, "build_days": 1,
			"sponsors": [{"actor_id": "player", "share_cash": 40}],
		})
		var _pid: String = str(_pr.get("project", {}).get("id", ""))
		S5.try_project_low_cost_workaround(_st, _pid, true)
		S5.commit_project_construction(_st, _pid, C.ACTOR_WING_VILLAGE)
		S5.advance_project_construction(_st, _pid, 1, [])
		_pids[_pt] = _pid

	# 验证七项工程各自真实生效（桥省天、渠产粮、塔减险、仓扩容、集增购、院减训、殿节庆需求）
	var _br_cut: int = S5.get_route_days_reduction(_st, C.LOC_WING_VILLAGE, C.LOC_DELA)
	var _can_locs: Array = S5.get_operational_canal_locations(_st)
	var _wt_cut: int = S5.get_route_raid_reduction_pct(_st, C.LOC_LIGHT_VILLAGE, C.LOC_KRISTALA)
	var _wh_add: int = S5.get_node_overstock_bonus(_st, C.LOC_LIGHT_VILLAGE)
	var _mh_add: int = S5.get_market_extra_sale_capacity(_st, C.LOC_KRISTALA)
	var _ac_cut: int = S5.get_academy_apprentice_reduction(_st, C.LOC_DELA, "apprentice_1")
	var _tp_day20: int = S5.get_temple_festival_demand_bonus(_st, C.LOC_KRISTALA, 20, C.GOODS_WAX, "kristala_hh")
	var _tp_day21: int = S5.get_temple_festival_demand_bonus(_st, C.LOC_KRISTALA, 21, C.GOODS_WAX, "")
	# 反例：在穷城(无买家现钱)立一座集市 → 无实际使用者、客流指标为 0（绝非白给增益）
	var _pr_unused: Dictionary = S5.propose_local_project(_st, {
		"project_type": "port_or_market", "location_code": C.LOC_IDORA, "has_waterway": false,
		"timber_req": 1, "cash_req": 40, "build_days": 1,
		"sponsors": [{"actor_id": "player", "share_cash": 40}],
	})
	var _pid_u: String = str(_pr_unused.get("project", {}).get("id", ""))
	S5.try_project_low_cost_workaround(_st, _pid_u, true)
	S5.commit_project_construction(_st, _pid_u, C.ACTOR_WING_VILLAGE)
	S5.advance_project_construction(_st, _pid_u, 1, [])
	_st["actors"][C.ACTOR_IDORA_HH]["cash"] = 0
	_rebaseline(_st)
	var _u_proj: Dictionary = S5.get_stage5_readonly(_st)["projects"][_pid_u]
	var _u_payable: int = BG._compute_buyer_willing_qty(_st, C.ACTOR_IDORA_HH, _st["actors"][C.ACTOR_IDORA_HH], C.LOC_IDORA, C.GOODS_BREAD, 100, 5)
	_check("七项工程全部投用且各自接入真实市场联动，无买家现钱的空集市零成交(反例)",
		_br_cut == 1 and _can_locs.has(C.LOC_DELA) and _wt_cut == 35 and _wh_add == 4
		and _mh_add == 1 and _ac_cut == 1 and _tp_day20 == 1 and _tp_day21 == 0
		and (_u_proj.get("users", []) as Array).is_empty() and _u_payable == 0
		and bool(BG.verify_invariants(_st)["ok"]),
		"br=%d can=%s wt=%d wh=%d mh=%d ac=%d tp=%d/%d u_pay=%d inv=%s" % [_br_cut, str(_can_locs), _wt_cut, _wh_add, _mh_add, _ac_cut, _tp_day20, _tp_day21, _u_payable, str(BG.verify_invariants(_st))])


func _test_4_helga_stay_leave_and_merchant_cofund_fallback() -> void:
	var _st: Dictionary = _reset(12)
	var _pr: Dictionary = S5.propose_local_project(_st, {
		"project_type": "bridge", "location_code": C.LOC_DELA, "has_waterway": false,
		"timber_req": 1, "cash_req": 50, "build_days": 2, "sponsors": [],
	})
	var _pid: String = str(_pr.get("project", {}).get("id", ""))
	# 玩家不资助，蓝旗有余钱 → 商人合办
	_st["actors"][C.ACTOR_BLUE_BANNER]["cash"] = 900
	var _r1: Dictionary = S5.resolve_helga_project_link(_st, _pid, {"player_funded": false, "helga_stays": true})
	# 商人都没钱且旧设施不可用 → 工匠迁走（不伪造工程完工）
	_st["actors"][C.ACTOR_BLUE_BANNER]["cash"] = 80
	_st["actors"][C.ACTOR_DELA_CARRIER]["cash"] = 80
	var _r2: Dictionary = S5.resolve_helga_project_link(_st, _pid, {"player_funded": false, "helga_stays": false, "old_facility_usable": false})
	_check("赫尔加去留联动：玩家不资助时富商可合办，缺钱无旧设施时工匠迁走绝不伪造完工",
		str(_r1.get("outcome", "")) == "merchant_cofunded"
		and str(_r2.get("outcome", "")) == "craftsman_migrated"
		and str(S5.get_stage5_readonly(_st)["projects"][_pid].get("status", "")) == "craftsman_migrated")
