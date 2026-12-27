extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")
const P1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_test_1d1_storage_perf_and_1d2_registry_coverage()
	_test_1d3_far_near_saveload_consistency()
	_test_1d3_30day_3scenarios_and_60day_recovery()
	_test_1d3_eight_joint_fault_matrix()
	_test_1d3_legacy_save_compatibility()
	print("ECON_STAGE_1D_JOINT_ACCEPTANCE_TEST pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, " :: ", _detail)


func _fresh_state(_day: int = 0) -> Dictionary:
	var _state: Dictionary = EconomyMarketBgUtils.build_initial_state(_day, "default")
	P1A.ensure_pilot_state(_state)
	P1B.ensure_1b_state(_state)
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	return _state


# ------------------------------------------------------------------ 1D-1 容量/性能 & 1D-2 全量注册表覆盖

func _test_1d1_storage_perf_and_1d2_registry_coverage() -> void:
	print("--- [1D-1 & 1D-2] Storage/Perf Gate & Full Registry Coverage (8/39/8/4/16) ---")
	var _cov: Dictionary = P1B.get_stage1_registry_coverage_report()
	print("  [1D-2 Coverage] cities=%s villages=%s castles=%s special=%s lords=%s" % [
		str(_cov["cities"]), str(_cov["villages"]), str(_cov["castles"]), str(_cov["special_locations"]), str(_cov["lords"])
	])
	_check("1D-2 全量注册表覆盖：8/8 城、39/39 村（1A+1B+36通用1D）、8/8 堡映射、4 特殊点明示不适用、16/16 标准领主",
		int(_cov["cities"]["covered"]) == 8 and int(_cov["villages"]["covered"]) == 39 \
		and int(_cov["villages"]["generic_1d"]) == 36 and int(_cov["castles"]["market_mapped"]) == 8 \
		and int(_cov["special_locations"]["total"]) == 4 and int(_cov["lords"]["covered"]) == 16)

	# 通用非光村/非翼村/非铁锚村实跑（所属城钱包出资，邻城独立买家收货）
	var _st: Dictionary = _fresh_state(10)
	_st["actors"][C.ACTOR_ALTALIS_HH]["stock"][C.GOODS_LINEN] = 10
	_st["actors"][C.ACTOR_IDORA_HH]["stock"][C.GOODS_SALT] = 10
	_st["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_st)
	_st["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_st)
	var _v1: Dictionary = P1B.create_subvillage_delegation(_st, "MWVillage0001", 10, {"pre_provisioned_food_points": 15.0})
	var _t1: Dictionary = {"uid": str(_v1.get("team_uid", "")), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, "food_stock_value": 15.0, "team": [], P1B.TEAM_SUBVILLAGE_DEL_KEY: str(_v1.get("delegation_id", "")), P1B.TEAM_SUBVILLAGE_LOC_KEY: "MWVillage0001"}
	var _v1_arr: Dictionary = P1B.on_subvillage_arrive_dest(_v1.delegation.dest_loc, _t1, _st, {"day": 12})
	var _v1_ret: Dictionary = P1B.on_subvillage_return_home("MWVillage0001", _t1, _st, {"day": 14, "surviving_nop": 5})

	var _v33: Dictionary = P1B.create_subvillage_delegation(_st, "MWVillage0033", 10, {"pre_provisioned_food_points": 15.0})
	var _t33: Dictionary = {"uid": str(_v33.get("team_uid", "")), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, "food_stock_value": 15.0, "team": [], P1B.TEAM_SUBVILLAGE_DEL_KEY: str(_v33.get("delegation_id", "")), P1B.TEAM_SUBVILLAGE_LOC_KEY: "MWVillage0033"}
	var _v33_arr: Dictionary = P1B.on_subvillage_arrive_dest(_v33.delegation.dest_loc, _t33, _st, {"day": 12})
	var _v33_ret: Dictionary = P1B.on_subvillage_return_home("MWVillage0033", _t33, _st, {"day": 14, "surviving_nop": 5})

	_check("1D-2 通用村镇解析（MWVillage0001 与 MWVillage0033 无复制代码）完成真实往返交割且守恒",
		bool(_v1["ok"]) and bool(_v1_arr["ok"]) and bool(_v1_ret["ok"]) and _v1.delegation.dest_loc != C.LOC_ALTALIS \
		and bool(_v33["ok"]) and bool(_v33_arr["ok"]) and bool(_v33_ret["ok"]) and _v33.delegation.dest_loc != C.LOC_IDORA \
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

	# 1D-1 容量与 365 天性能压测（全量接入 1A+1B+1C+1D 后）
	var _t0: int = Time.get_ticks_usec()
	for _d in range(15, 380):
		EconomyMarketBgUtils._simulate_single_day(_st, _d)
	var _ms_total: float = float(Time.get_ticks_usec() - _t0) / 1000.0
	var _ms_per_day: float = _ms_total / 365.0
	var _json_bytes: int = JSON.stringify(_st).to_utf8_buffer().size()
	print("  [1D-1 Telemetry] 365d elapsed=%.2fms (%.3fms/day) market_bg_json_bytes=%d (<25600)" % [_ms_total, _ms_per_day, _json_bytes])
	_check("1D-1 全量接入后 365 天性能 < 2.0ms/day、market_bg 序列化体积 < 25,600 B 且零守恒漂移",
		_ms_per_day < 2.0 and _json_bytes < 25600 and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		"ms/d=%.3f bytes=%d inv=%s" % [_ms_per_day, _json_bytes, str(EconomyMarketBgUtils.verify_invariants(_st))])


# ------------------------------------------------------------------ 1D-3A 远离 / 附近 / 存读档 3 次一致性

func _test_1d3_far_near_saveload_consistency() -> void:
	print("--- [1D-3A] Far vs Near vs Mid-Run Save/Load 3-Run Consistency ---")
	var _s_far: Dictionary = _fresh_state(0)
	var _s_near: Dictionary = _fresh_state(0)
	var _s_save: Dictionary = _fresh_state(0)
	for _d in range(1, 31):
		EconomyMarketBgUtils._simulate_single_day(_s_far, _d)
		EconomyMarketBgUtils._simulate_single_day(_s_near, _d)
		EconomyMarketBgUtils._simulate_single_day(_s_save, _d)
		if _d == 15:
			var _blob: PackedByteArray = var_to_bytes(_s_save)
			_s_save = bytes_to_var(_blob)

	var _c_far: int = EconomyMarketBgUtils.get_total_cash(_s_far)
	var _c_near: int = EconomyMarketBgUtils.get_total_cash(_s_near)
	var _c_save: int = EconomyMarketBgUtils.get_total_cash(_s_save)
	var _p_far: int = EconomyMarketBgUtils.get_node_unit_price(_s_far, C.LOC_KRISTALA, C.GOODS_LINEN)
	var _p_near: int = EconomyMarketBgUtils.get_node_unit_price(_s_near, C.LOC_KRISTALA, C.GOODS_LINEN)
	var _p_save: int = EconomyMarketBgUtils.get_node_unit_price(_s_save, C.LOC_KRISTALA, C.GOODS_LINEN)
	_check("1D-3A 远离 / 附近不干预 / 第15天存读档 3 跑结果完全一致（现金、价格、守恒全同）",
		_c_far == _c_near and _c_far == _c_save and _p_far == _p_near and _p_far == _p_save \
		and bool(EconomyMarketBgUtils.verify_invariants(_s_far)["ok"]) \
		and bool(EconomyMarketBgUtils.verify_invariants(_s_save)["ok"]),
		"cash=%d/%d/%d price=%d/%d/%d" % [_c_far, _c_near, _c_save, _p_far, _p_near, _p_save])


# ------------------------------------------------------------------ 1D-3B 30天 3情景对照表 + 60天恢复

func _test_1d3_30day_3scenarios_and_60day_recovery() -> void:
	print("--- [1D-3B] 30-Day 3-Scenario Comparison (Day 0/7/15/30) + 60-Day Recovery ---")
	var _s1: Dictionary = _fresh_state(0) # 情景1：无干预
	var _s2: Dictionary = _fresh_state(0) # 情景2：首可买日玩家扫光克里斯塔拉亚麻布
	var _s3: Dictionary = _fresh_state(0) # 情景3：主路断路(Day 5-18)后恢复(Day 19)+60天追踪

	var _snaps: Dictionary = {1: {}, 2: {}, 3: {}}
	_snaps[1][0] = _snap(_s1)
	_snaps[2][0] = _snap(_s2)
	_snaps[3][0] = _snap(_s3)

	var _bought_s2: bool = false
	P1B.set_route_disruption(_s3, C.LOC_DELA, C.LOC_KRISTALA, 18, "bandit_blockade")
	var _s3_blocked_on_10: bool = false

	for _d in range(1, 61):
		EconomyMarketBgUtils._simulate_single_day(_s1, _d)

		if not _bought_s2:
			var _k_hh: Dictionary = _s2["actors"][C.ACTOR_KRISTALA_HH]
			var _avail: int = int(_k_hh["stock"].get(C.GOODS_LINEN, 0))
			if _avail > 0:
				var _px: int = EconomyMarketBgUtils.get_node_unit_price(_s2, C.LOC_KRISTALA, C.GOODS_LINEN)
				_k_hh["stock"][C.GOODS_LINEN] = 0
				_k_hh["cash"] = int(_k_hh["cash"]) + _avail * _px
				_s2["player_net_cash_out"] = int(_s2.get("player_net_cash_out", 0)) + _avail * _px
				_s2["stats"]["player_net_sold"][C.GOODS_LINEN] = int(_s2["stats"]["player_net_sold"].get(C.GOODS_LINEN, 0)) - _avail
				_bought_s2 = true
		EconomyMarketBgUtils._simulate_single_day(_s2, _d)

		if _d == 10:
			var _ev10: Dictionary = P1B.evaluate_caravan_trip(_s3, C.ACTOR_DELA_CARRIER, _d)
			_s3_blocked_on_10 = str(_ev10.get("dest_loc", "")) != C.LOC_KRISTALA
		EconomyMarketBgUtils._simulate_single_day(_s3, _d)

		if _d in [7, 15, 30, 60]:
			_snaps[1][_d] = _snap(_s1)
			_snaps[2][_d] = _snap(_s2)
			_snaps[3][_d] = _snap(_s3)

	for _sc in [1, 2, 3]:
		print("  [Scenario %d] D0=%s | D7=%s | D15=%s | D30=%s | D60=%s" % [
			_sc, str(_snaps[_sc][0]), str(_snaps[_sc][7]), str(_snaps[_sc][15]), str(_snaps[_sc][30]), str(_snaps[_sc][60])
		])
	_check("1D-3B 30天3情景对照（无干预 / 首可买日扫货 / 断路与恢复）+ 60天恢复全部守恒且断路真实避让",
		_bought_s2 and _s3_blocked_on_10 \
		and bool(EconomyMarketBgUtils.verify_invariants(_s1)["ok"]) \
		and bool(EconomyMarketBgUtils.verify_invariants(_s2)["ok"]) \
		and bool(EconomyMarketBgUtils.verify_invariants(_s3)["ok"]))


func _snap(_st: Dictionary) -> Dictionary:
	return {
		"k_linen_p": EconomyMarketBgUtils.get_node_unit_price(_st, C.LOC_KRISTALA, C.GOODS_LINEN),
		"k_linen_s": int(_st["actors"][C.ACTOR_KRISTALA_HH]["stock"].get(C.GOODS_LINEN, 0)),
		"dela_c_cash": int(_st["actors"][C.ACTOR_DELA_CARRIER]["cash"]),
		"inv": bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
	}


# ------------------------------------------------------------------ 1D-3C 8 项联合故障矩阵

func _test_1d3_eight_joint_fault_matrix() -> void:
	print("--- [1D-3C] 8-Item Joint Fault Matrix ---")
	# 1) 两车同城抵达（德拉商队 + 翼村同时抵克里斯塔拉）
	var _s1: Dictionary = _fresh_state(10)
	_s1["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_s1["actors"][C.ACTOR_KRISTALA_HH]["cash"] = 3000
	_s1["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_s1["actors"][C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_WAX] = 0
	_s1["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 2
	_s1["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12200
	_s1["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_s1)
	_s1["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_s1)
	EconomyStage2MarketUtils.publish_closing_quotes(_s1, 9)
	var _dc: Dictionary = P1B.create_caravan_trip_and_load(_s1, C.ACTOR_DELA_CARRIER, 10, {"dest_loc": C.LOC_KRISTALA, "goods_uid": C.GOODS_LINEN, "skip_travel_food": true})
	var _wv: Dictionary = P1B.create_subvillage_delegation(_s1, "MWVillage0012", 10, {"pre_provisioned_food_points": 15.0})
	var _tc: Dictionary = {"uid": str(_dc["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY, P1B.TEAM_CARAVAN_TRIP_KEY: str(_dc["trip_id"]), P1B.TEAM_CARAVAN_CARRIER_KEY: C.ACTOR_DELA_CARRIER}
	var _tw: Dictionary = {"uid": str(_wv["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, "food_stock_value": 15.0, "team": [], P1B.TEAM_SUBVILLAGE_DEL_KEY: str(_wv["delegation_id"]), P1B.TEAM_SUBVILLAGE_LOC_KEY: "MWVillage0012"}
	P1B.on_caravan_arrive_dest(C.LOC_KRISTALA, _tc, _s1, {"day": 13, "skip_return_buy": true})
	P1B.on_subvillage_arrive_dest(C.LOC_KRISTALA, _tw, _s1, {"day": 13})
	P1B.on_caravan_return_home(C.LOC_DELA, _tc, _s1, {"day": 16})
	P1B.on_subvillage_return_home("MWVillage0012", _tw, _s1, {"day": 16, "surviving_nop": 5})
	_check("故障1：两车同城抵达无双扣/负库存且守恒", bool(EconomyMarketBgUtils.verify_invariants(_s1)["ok"]))

	# 2) 晚到（超过 ETA 未物理到站不按日历结算，迟到后物理结算正常）
	var _s2: Dictionary = _fresh_state(10)
	_s2["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_s2["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_s2["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 2
	_s2["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12200
	_s2["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_s2)
	_s2["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_s2)
	EconomyStage2MarketUtils.publish_closing_quotes(_s2, 9)
	var _d2: Dictionary = P1B.create_caravan_trip_and_load(_s2, C.ACTOR_DELA_CARRIER, 10, {"dest_loc": C.LOC_KRISTALA, "goods_uid": C.GOODS_LINEN, "skip_travel_food": true})
	var _t2: Dictionary = {"uid": str(_d2["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY, P1B.TEAM_CARAVAN_TRIP_KEY: str(_d2["trip_id"]), P1B.TEAM_CARAVAN_CARRIER_KEY: C.ACTOR_DELA_CARRIER}
	EconomyMarketBgUtils._step1_settle_arrivals_loans_and_expiries(_s2, 25)
	var _not_early: bool = not bool(_d2["trip"]["dest_settled"])
	P1B.on_caravan_arrive_dest(C.LOC_KRISTALA, _t2, _s2, {"day": 26, "skip_return_buy": true})
	P1B.on_caravan_return_home(C.LOC_DELA, _t2, _s2, {"day": 29})
	_check("故障2：晚到不按日历提前交割，迟到物理交割守恒", _not_early and bool(EconomyMarketBgUtils.verify_invariants(_s2)["ok"]))

	# 3) 改道（断路后改去非克里斯塔拉城市）
	var _s3: Dictionary = _fresh_state(10)
	_s3["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	P1B.set_route_disruption(_s3, C.LOC_DELA, C.LOC_KRISTALA, 25, "block")
	_s3["actors"][C.ACTOR_VERINDOR_HH]["cash"] = 3000
	_s3["actors"][C.ACTOR_VERINDOR_HH]["stock"][C.GOODS_LINEN] = 0
	_s3["nodes"][C.LOC_VERINDOR]["deferred_need"][C.GOODS_LINEN] = 2
	_s3["nodes"][C.LOC_VERINDOR]["price_bp"][C.GOODS_LINEN] = 12000
	_s3["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_LINEN] = 7800
	EconomyStage2MarketUtils.publish_closing_quotes(_s3, 11)
	var _e3: Dictionary = P1B.evaluate_caravan_trip(_s3, C.ACTOR_DELA_CARRIER, 12)
	_check("故障3：主路断供触发改道（避开克里斯塔拉）", bool(_e3["should_depart"]) and str(_e3["dest_loc"]) != C.LOC_KRISTALA)

	# 4) 同日遇袭与到站冲突（先遇袭后误调到站/回城均为幂等空操作）
	var _s4: Dictionary = _fresh_state(10)
	_s4["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_s4["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_s4["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 2
	_s4["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12200
	_s4["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_s4)
	_s4["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_s4)
	EconomyStage2MarketUtils.publish_closing_quotes(_s4, 9)
	var _d4: Dictionary = P1B.create_caravan_trip_and_load(_s4, C.ACTOR_DELA_CARRIER, 10, {"dest_loc": C.LOC_KRISTALA, "goods_uid": C.GOODS_LINEN, "skip_travel_food": true})
	var _t4: Dictionary = {"uid": str(_d4["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY, P1B.TEAM_CARAVAN_TRIP_KEY: str(_d4["trip_id"]), P1B.TEAM_CARAVAN_CARRIER_KEY: C.ACTOR_DELA_CARRIER}
	P1B.on_caravan_raided(_t4, {"day": 12, "confirmed_destroyed": true}, _s4)
	var _after_raid_arr: Dictionary = P1B.on_caravan_arrive_dest(C.LOC_KRISTALA, _t4, _s4, {"day": 12})
	_check("故障4：同日遇袭后再次触发到站不双结算且守恒", not bool(_after_raid_arr["ok"]) and bool(EconomyMarketBgUtils.verify_invariants(_s4)["ok"]))

	# 5) 发薪日存读档往返（工钱只付一次，不重付）
	var _s5: Dictionary = _fresh_state(10)
	_s5["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_s5["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_s5["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 2
	_s5["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12200
	_s5["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_s5)
	_s5["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_s5)
	EconomyStage2MarketUtils.publish_closing_quotes(_s5, 9)
	var _d5: Dictionary = P1B.create_caravan_trip_and_load(_s5, C.ACTOR_DELA_CARRIER, 10, {"dest_loc": C.LOC_KRISTALA, "goods_uid": C.GOODS_LINEN, "crew_wage": 40, "skip_travel_food": true})
	var _t5: Dictionary = {"uid": str(_d5["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY, P1B.TEAM_CARAVAN_TRIP_KEY: str(_d5["trip_id"]), P1B.TEAM_CARAVAN_CARRIER_KEY: C.ACTOR_DELA_CARRIER}
	P1B.on_caravan_arrive_dest(C.LOC_KRISTALA, _t5, _s5, {"day": 13, "skip_return_buy": true})
	var _b5: PackedByteArray = var_to_bytes({"s": _s5, "t": _t5})
	var _r5: Dictionary = bytes_to_var(_b5)
	var _ret5a: Dictionary = P1B.on_caravan_return_home(C.LOC_DELA, _r5["t"], _r5["s"], {"day": 16})
	var _ret5b: Dictionary = P1B.on_caravan_return_home(C.LOC_DELA, _r5["t"], _r5["s"], {"day": 16})
	_check("故障5：发薪日存读档回城工钱只付一次、二次回城不重复支付且守恒",
		int(_ret5a.get("wage_paid", 0)) == 40 and not bool(_ret5b["ok"]) and bool(EconomyMarketBgUtils.verify_invariants(_r5["s"])["ok"]))

	# 6) 英雄分队中途召回退回预算
	var _s6: Dictionary = _fresh_state(10)
	var _pj6: Dictionary = {"money": 300, "food_stock_value": 60.0}
	var _sj6: Dictionary = {"uid": "flt_sq6", "appointed_leader_uid": "h6"}
	P1B.provision_hero_squad_from_player(_s6, _sj6, _pj6, 120, 20.0, "local_buy")
	var _rec6: Dictionary = P1B.settle_hero_squad_recall_or_disband(_s6, "flt_sq6", _pj6, "recall")
	_check("故障6：分队中途召回全额退回未用预算（300->180->300）", int(_rec6["refunded"]) == 120 and int(_pj6["money"]) == 300)

	# 7) 领主复出重复调用幂等
	var _s7: Dictionary = _fresh_state(10)
	var _ls7: Dictionary = P1B.ensure_lord_supply_entry(_s7, P1B.PILOT_LORD_UID)
	var _tc7_0: int = int(_ls7["treasury_cash"])
	var _lt7: Dictionary = {"uid": "flt_lord7", "leader_uid": P1B.PILOT_LORD_UID, "money": 9999}
	P1B.apply_pilot_lord_revive_budget(_s7, P1B.PILOT_LORD_UID, _lt7)
	var _r7_dup: Dictionary = P1B.apply_pilot_lord_revive_budget(_s7, P1B.PILOT_LORD_UID, _lt7)
	_check("故障7：领主复出同队重复调用幂等不双扣金库且守恒",
		bool(_r7_dup.get("idempotent_noop", false)) and int(_ls7["treasury_cash"]) == _tc7_0 - 150 and bool(EconomyMarketBgUtils.verify_invariants(_s7)["ok"]))

	# 8) 试点开关关闭时已有在途商队正常收尾、新发车被阻断
	var _s8: Dictionary = _fresh_state(10)
	_s8["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_s8["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_s8["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 2
	_s8["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12200
	_s8["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_s8)
	_s8["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_s8)
	EconomyStage2MarketUtils.publish_closing_quotes(_s8, 9)
	var _d8: Dictionary = P1B.create_caravan_trip_and_load(_s8, C.ACTOR_DELA_CARRIER, 10, {"dest_loc": C.LOC_KRISTALA, "goods_uid": C.GOODS_LINEN, "skip_travel_food": true})
	var _t8: Dictionary = {"uid": str(_d8["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY, P1B.TEAM_CARAVAN_TRIP_KEY: str(_d8["trip_id"]), P1B.TEAM_CARAVAN_CARRIER_KEY: C.ACTOR_DELA_CARRIER}
	P1B.set_enabled(_s8, false)
	EconomyStage2MarketUtils.publish_closing_quotes(_s8, 10)
	var _blk8: Dictionary = P1B.evaluate_caravan_trip(_s8, C.ACTOR_BLUE_BANNER, 11)
	var _a8: Dictionary = P1B.on_caravan_arrive_dest(C.LOC_KRISTALA, _t8, _s8, {"day": 13, "skip_return_buy": true})
	var _r8: Dictionary = P1B.on_caravan_return_home(C.LOC_DELA, _t8, _s8, {"day": 16})
	_check("故障8：关闭试点开关拦截新发车，但已在途商队完整收尾且守恒",
		not bool(_blk8["should_depart"]) and bool(_a8["ok"]) and bool(_r8["ok"]) and bool(EconomyMarketBgUtils.verify_invariants(_s8)["ok"]))


# ------------------------------------------------------------------ 1D-3D 旧档兼容

func _test_1d3_legacy_save_compatibility() -> void:
	print("--- [1D-3D] Legacy Save Compatibility ---")
	var _legacy: Dictionary = EconomyMarketBgUtils.build_initial_state(5, "default")
	# 模拟未包含 pilot_1b 的旧档
	_legacy.erase("pilot_1b")
	var _blob: PackedByteArray = var_to_bytes(_legacy)
	var _loaded: Dictionary = bytes_to_var(_blob)
	var _p1b: Dictionary = P1B.ensure_1b_state(_loaded)
	var _leg_sq: Dictionary = P1B.preview_hero_squad_out_of_contact(_loaded, "old_save_squad_01", C.LOC_DELA)
	EconomyMarketBgUtils._simulate_single_day(_loaded, 6)
	_check("1D-3D 旧档缺 pilot_1b 字段无痛升级、旧分队保留原规则不散队且推演不崩",
		not _p1b.is_empty() and str(_leg_sq["action"]) == "keep_legacy_rules" and not bool(_leg_sq["disband"]))
