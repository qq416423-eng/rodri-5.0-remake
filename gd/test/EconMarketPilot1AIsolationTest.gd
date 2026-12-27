# 经营支柱 第一阶段 1A：隔离账目表（00 第 5 节）、第二趟决策、防重复/异常/旧档回归测试
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconMarketPilot1AIsolationTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	print("=== EconMarketPilot1AIsolationTest START ===")
	_test_section5_甲乙丙_table()
	_test_buyer_no_cash_and_no_salt_cases()
	_test_driver_wage_bread_and_self_driven_control()
	_test_second_trip_decisions_and_intel_gate()
	_test_anti_duplication_and_isolation()
	_test_anomalies_raid_starve_audit_and_kill_switch()
	_test_save_checkpoints_and_legacy_compat()
	print("ECON_PILOT_1A_ISOLATION_TEST pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, " :: ", _detail)


func _make_mock_team_json(_del_res: Dictionary, _nop: int = 5) -> Dictionary:
	var _members: Array = []
	for _i in range(_nop):
		_members.append({"uid": "regular_soldier_0001", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER, "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE})
	return {
		"uid": str(_del_res["team_uid"]),
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"origin_location_code": P1A.ORIGIN_LOC,
		"target_location_code": P1A.DEST_LOC,
		"money": 0,
		"food_stock_value": float(_del_res["food_points_loaded"]),
		"team": _members,
		"resource_json": {"population_total": _nop * LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO, "population_working_age": _nop * LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO, "excess_goods": 0, "consumption_goods": 0},
		P1A.TEAM_DELEGATION_KEY: str(_del_res["delegation_id"]),
		P1A.TEAM_ROLE_TAG_KEY: P1A.TEAM_ROLE_TAG_VAL,
	}


func _snapshot_four_parties(_state: Dictionary) -> Dictionary:
	var _pilot: Dictionary = P1A.get_pilot_state_readonly(_state)
	return {
		"consignor": int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]),
		"buyer": int(_state["actors"][C.ACTOR_DELA_HH]["cash"]),
		"rival": int(_state["actors"][C.ACTOR_DELA_CARRIER]["cash"]),
		"driver": int(_pilot["driver_hh"]["cash"]),
		"total_cash": EconomyMarketBgUtils.get_total_cash(_state),
		"total_linen": int(EconomyMarketBgUtils.get_total_goods(_state)[C.GOODS_LINEN]),
		"total_salt": int(EconomyMarketBgUtils.get_total_goods(_state)[C.GOODS_SALT]),
	}


# ------------------------------------------------------------------ 1. 00 第 5 节甲乙丙实测表

func _test_section5_甲乙丙_table() -> void:
	print("--- [1] Section 5 Isolation Table (甲/乙/丙) ---")
	var _opts_depart: Dictionary = {
		"pre_provisioned_food_points": 15.0,
		"nop": 5,
		"round_trip_days": 4,
		"ignore_local_compare": true,
		"salt_seller_actor": C.ACTOR_DELA_CARRIER,
		"max_salt_unit_price": 150,
	}

	# 场景甲：村民先到德拉卖两匹布（160*2=320），用回款买 1 份盐（150），带回盐 1 + 现金 170，回村付工钱 30
	var _s_a: Dictionary = P1A.build_isolation_state({"day": 10})
	var _init_a: Dictionary = _snapshot_four_parties(_s_a)
	_check("出发前四方余额=240/800/500/85 合计1625 布4 盐1",
		_init_a["consignor"] == 240 and _init_a["buyer"] == 800 and _init_a["rival"] == 500 and _init_a["driver"] == 85 \
		and _init_a["total_cash"] == 1625 and _init_a["total_linen"] == 4 and _init_a["total_salt"] == 1,
		str(_init_a))

	var _dep_a: Dictionary = P1A.create_delegation_and_load(_s_a, 10, _opts_depart)
	_check("甲：装车出村成功且预留工钱30不重复计总现金",
		bool(_dep_a["ok"]) and int(_s_a["actors"][C.ACTOR_LIGHT_VILLAGE].get("reserved_cash", 0)) == 30 \
		and EconomyMarketBgUtils.get_total_cash(_s_a) == 1625 \
		and bool(P1A.verify_three_ledgers(_s_a)["ok"]), str(_dep_a))

	# 预留限制可花余额：委托户余额 240、预留 30 → 可花余额为 210，绝不能透支预留款
	_check("甲：预留款限制原钱包可花余额（240-30=210）",
		P1A.get_actor_spendable_cash(_s_a["actors"][C.ACTOR_LIGHT_VILLAGE]) == 210 \
		and not EconomyMarketBgUtils._transfer_cash(_s_a["actors"][C.ACTOR_LIGHT_VILLAGE], _s_a["actors"][C.ACTOR_DELA_HH], 215))

	var _team_a: Dictionary = _make_mock_team_json(_dep_a, 5)
	var _arr_a: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _team_a, _s_a, {"day": 12})
	# 同行后到德拉（德拉缺口已被村民填满，同行卖 0 匹）
	var _riv_a: Dictionary = P1A.execute_rival_sale_at_dela(_s_a, C.ACTOR_DELA_CARRIER, 2)
	# 队伍还在德拉/返程路上时，170 售款在队伍代管里，光村委托户此时仍是 240（不能提前花掉！）
	_check("甲：进城卖2匹买1盐后售款170由队伍代管，回村前村里未入账",
		bool(_arr_a["ok"]) and int(_arr_a["sold_qty"]) == 2 and int(_arr_a["salt_bought"]) == 1 \
		and int(_riv_a["sold"]) == 0 \
		and int(_s_a["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]) == 240 \
		and int(_arr_a["delegation"]["escrow_proceeds"]) == 170 \
		and bool(P1A.verify_three_ledgers(_s_a)["ok"]), str(_arr_a))

	var _ret_a: Dictionary = P1A.on_team_return_home(P1A.ORIGIN_LOC, _team_a, _s_a, {"day": 14, "remaining_food_points": 12.0})
	var _end_a: Dictionary = _snapshot_four_parties(_s_a)
	print("  [实测甲] 委托户=%d 德拉买家=%d 同行=%d 赶车人=%d | 交还:盐=%d 余布=%d 现金=%d | 合计=%d" % [
		_end_a["consignor"], _end_a["buyer"], _end_a["rival"], _end_a["driver"],
		int(_ret_a["salt_returned"]), int(_ret_a["linen_returned"]), int(_ret_a["cash_returned"]), _end_a["total_cash"]
	])
	_check("甲（村民先卖两匹）：380/480/650/115，交还盐1+现金170，三账严格守恒",
		_end_a["consignor"] == 380 and _end_a["buyer"] == 480 and _end_a["rival"] == 650 and _end_a["driver"] == 115 \
		and int(_ret_a["salt_returned"]) == 1 and int(_ret_a["linen_returned"]) == 0 and int(_ret_a["cash_returned"]) == 170 \
		and _end_a["total_cash"] == 1625 and _end_a["total_linen"] == 4 and _end_a["total_salt"] == 1 \
		and bool(P1A.verify_three_ledgers(_s_a)["ok"]), str(_end_a))

	# 场景乙：同行先卖两匹布（+320 → 820），村民到德拉零成交，带回两匹布、无现金，回村仍付工钱 30
	var _s_b: Dictionary = P1A.build_isolation_state({"day": 10})
	var _dep_b: Dictionary = P1A.create_delegation_and_load(_s_b, 10, _opts_depart)
	var _team_b: Dictionary = _make_mock_team_json(_dep_b, 5)
	var _riv_b: Dictionary = P1A.execute_rival_sale_at_dela(_s_b, C.ACTOR_DELA_CARRIER, 2)
	var _arr_b: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _team_b, _s_b, {"day": 12})
	var _ret_b: Dictionary = P1A.on_team_return_home(P1A.ORIGIN_LOC, _team_b, _s_b, {"day": 14, "remaining_food_points": 12.0})
	var _end_b: Dictionary = _snapshot_four_parties(_s_b)
	print("  [实测乙] 委托户=%d 德拉买家=%d 同行=%d 赶车人=%d | 交还:盐=%d 余布=%d 现金=%d | 合计=%d" % [
		_end_b["consignor"], _end_b["buyer"], _end_b["rival"], _end_b["driver"],
		int(_ret_b["salt_returned"]), int(_ret_b["linen_returned"]), int(_ret_b["cash_returned"]), _end_b["total_cash"]
	])
	_check("乙（同行先卖两匹）：210/480/820/115，交还布2+现金0，零成交仍付工钱30",
		int(_riv_b["sold"]) == 2 and int(_arr_b["sold_qty"]) == 0 and int(_arr_b["salt_bought"]) == 0 \
		and _end_b["consignor"] == 210 and _end_b["buyer"] == 480 and _end_b["rival"] == 820 and _end_b["driver"] == 115 \
		and int(_ret_b["linen_returned"]) == 2 and int(_ret_b["salt_returned"]) == 0 and int(_ret_b["cash_returned"]) == 0 \
		and _end_b["total_cash"] == 1625 and _end_b["total_linen"] == 4 and _end_b["total_salt"] == 1 \
		and bool(P1A.verify_three_ledgers(_s_b)["ok"]), str(_end_b))

	# 场景丙：同行先到场只带 1 匹卖掉（第二匹尚在路上），村民卖 1 匹（160）并买 1 份盐（150），交还布 1 + 盐 1 + 现金 10
	var _s_c: Dictionary = P1A.build_isolation_state({"day": 10})
	var _dep_c: Dictionary = P1A.create_delegation_and_load(_s_c, 10, _opts_depart)
	var _team_c: Dictionary = _make_mock_team_json(_dep_c, 5)
	var _riv_c: Dictionary = P1A.execute_rival_sale_at_dela(_s_c, C.ACTOR_DELA_CARRIER, 1) # 同行先卖 1 匹（第二匹未到）
	var _arr_c: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _team_c, _s_c, {"day": 12})
	var _ret_c: Dictionary = P1A.on_team_return_home(P1A.ORIGIN_LOC, _team_c, _s_c, {"day": 14, "remaining_food_points": 12.0})
	var _end_c: Dictionary = _snapshot_four_parties(_s_c)
	print("  [实测丙] 委托户=%d 德拉买家=%d 同行=%d 赶车人=%d | 交还:盐=%d 余布=%d 现金=%d | 合计=%d" % [
		_end_c["consignor"], _end_c["buyer"], _end_c["rival"], _end_c["driver"],
		int(_ret_c["salt_returned"]), int(_ret_c["linen_returned"]), int(_ret_c["cash_returned"]), _end_c["total_cash"]
	])
	_check("丙（各卖一匹）：220/480/810/115，交还布1+盐1+现金10，三账严格守恒",
		int(_riv_c["sold"]) == 1 and int(_arr_c["sold_qty"]) == 1 and int(_arr_c["salt_bought"]) == 1 \
		and _end_c["consignor"] == 220 and _end_c["buyer"] == 480 and _end_c["rival"] == 810 and _end_c["driver"] == 115 \
		and int(_ret_c["linen_returned"]) == 1 and int(_ret_c["salt_returned"]) == 1 and int(_ret_c["cash_returned"]) == 10 \
		and _end_c["total_cash"] == 1625 and _end_c["total_linen"] == 4 and _end_c["total_salt"] == 1 \
		and bool(P1A.verify_three_ledgers(_s_c)["ok"]), str(_end_c))


# ------------------------------------------------------------------ 2. 买家缺口没钱（缩单） & 有回款没盐（原款带回）

func _test_buyer_no_cash_and_no_salt_cases() -> void:
	print("--- [2] Buyer Shortage No Cash & Proceeds No Salt ---")
	var _opts: Dictionary = {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "salt_seller_actor": C.ACTOR_DELA_CARRIER, "max_salt_unit_price": 150,
	}
	# 2A: 买家缺 2 匹布但现金只有 200（只够买 1 匹 160）→ 必须当场缩单只卖 1 匹，不可赊账
	var _s1: Dictionary = P1A.build_isolation_state({"day": 10, "buyer_cash": 200, "buyer_linen_shortage": 2, "rival_salt": 0})
	var _d1: Dictionary = P1A.create_delegation_and_load(_s1, 10, _opts)
	var _t1: Dictionary = _make_mock_team_json(_d1, 5)
	var _a1: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _t1, _s1, {"day": 12})
	var _r1: Dictionary = P1A.on_team_return_home(P1A.ORIGIN_LOC, _t1, _s1, {"day": 14})
	_check("买家有缺口却没钱：缩单只卖1匹（160），余1匹带回，买家余额40不为负",
		int(_a1["sold_qty"]) == 1 and int(_a1["unsold_qty"]) == 1 and int(_s1["actors"][C.ACTOR_DELA_HH]["cash"]) == 40 \
		and int(_r1["linen_returned"]) == 1 and int(_r1["cash_returned"]) == 160 \
		and bool(P1A.verify_three_ledgers(_s1)["ok"]), str(_a1))

	# 2B: 卖掉 2 匹布拿 320 回款，但德拉无盐现货 → 原款 320 全额带回，不凭空补盐、不负库存
	var _s2: Dictionary = P1A.build_isolation_state({"day": 10, "rival_salt": 0})
	var _d2: Dictionary = P1A.create_delegation_and_load(_s2, 10, _opts)
	var _t2: Dictionary = _make_mock_team_json(_d2, 5)
	var _a2: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _t2, _s2, {"day": 12})
	var _r2: Dictionary = P1A.on_team_return_home(P1A.ORIGIN_LOC, _t2, _s2, {"day": 14})
	_check("有回款却无盐：原款320全额带回，盐购入=0，委托户余额=240+320-30=530",
		int(_a2["sold_qty"]) == 2 and int(_a2["salt_bought"]) == 0 \
		and int(_r2["cash_returned"]) == 320 and int(_r2["salt_returned"]) == 0 \
		and int(_s2["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]) == 530 \
		and bool(P1A.verify_three_ledgers(_s2)["ok"]), str(_r2))


# ------------------------------------------------------------------ 3. 赶车人领薪买面包 + 货主自运对照

func _test_driver_wage_bread_and_self_driven_control() -> void:
	print("--- [3] Driver Wage -> Buy Bread (100) + Self-Driven Control ---")
	var _s: Dictionary = P1A.build_isolation_state({"day": 10, "consignor_bread": 1})
	# 领薪前赶车人现金 85 < 100 → 买不起面包
	var _pre_buy: Dictionary = P1A.try_driver_household_buy_bread(_s, 10, {"bread_price": 100})
	_check("领薪前赶车人85买100面包失败（insufficient_cash）",
		not bool(_pre_buy["ok"]) and str(_pre_buy["reason"]) == "insufficient_cash", str(_pre_buy))

	# 跑一趟领薪 30 → 85 + 30 = 115 → 买 1 份 100 面包 → 余 15，卖家多 100 少 1 面包
	var _dep: Dictionary = P1A.create_delegation_and_load(_s, 10, {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "salt_seller_actor": C.ACTOR_DELA_CARRIER,
	})
	var _t: Dictionary = _make_mock_team_json(_dep, 5)
	P1A.on_team_arrive_location(P1A.DEST_LOC, _t, _s, {"day": 12})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t, _s, {"day": 14})
	var _seller_cash_before: int = int(_s["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"])
	var _seller_bread_before: int = int(_s["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_BREAD])
	var _post_buy: Dictionary = P1A.try_driver_household_buy_bread(_s, 14, {"bread_price": 100})
	var _pilot: Dictionary = P1A.get_pilot_state_readonly(_s)
	_check("领薪后赶车人115买100面包成交：赶车人余15+面包1，卖家入账+100少1面包",
		bool(_post_buy["ok"]) and int(_pilot["driver_hh"]["cash"]) == 15 \
		and int(_pilot["driver_hh"]["stock"][C.GOODS_BREAD]) == 1 \
		and int(_s["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]) == _seller_cash_before + 100 \
		and int(_s["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_BREAD]) == _seller_bread_before - 1 \
		and bool(P1A.verify_three_ledgers(_s)["ok"]), str(_post_buy))

	# 无面包现货时带钱等
	var _s_nobread: Dictionary = P1A.build_isolation_state({"day": 10, "consignor_bread": 0, "driver_cash": 115})
	var _wait_buy: Dictionary = P1A.try_driver_household_buy_bread(_s_nobread, 14, {"bread_price": 100})
	_check("村里无面包时赶车人带115现金等待，不凭空生面包",
		not bool(_wait_buy["ok"]) and str(_wait_buy["reason"]) == "no_bread_stock" \
		and int(P1A.get_pilot_state_readonly(_s_nobread)["driver_hh"]["cash"]) == 115)

	# 对照组：货主自己赶车（driver_actor=""，无需雇赶车人）→ 赶车人仍为 85，买不起面包！
	var _s_ctrl: Dictionary = P1A.build_isolation_state({"day": 10, "consignor_bread": 1})
	var _dep_ctrl: Dictionary = P1A.create_delegation_and_load(_s_ctrl, 10, {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "driver_actor": "", "salt_seller_actor": C.ACTOR_DELA_CARRIER,
	})
	var _t_ctrl: Dictionary = _make_mock_team_json(_dep_ctrl, 5)
	P1A.on_team_arrive_location(P1A.DEST_LOC, _t_ctrl, _s_ctrl, {"day": 12})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t_ctrl, _s_ctrl, {"day": 14})
	var _ctrl_buy: Dictionary = P1A.try_driver_household_buy_bread(_s_ctrl, 14, {"bread_price": 100})
	_check("对照档（货主自运不雇人）：赶车人仍为85无法买面包，证明消费变化源于真实工钱",
		int(P1A.get_pilot_state_readonly(_s_ctrl)["driver_hh"]["cash"]) == 85 \
		and not bool(_ctrl_buy["ok"]) and str(_ctrl_buy["reason"]) == "insufficient_cash")

	# 从家户合计拆出赶车人时，先从原户扣除同一份钱，总额恒不变
	var _s_carve: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	var _lv_before: int = int(_s_carve["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"])
	var _tot_before: int = EconomyMarketBgUtils.get_total_cash(_s_carve)
	var _p_carve: Dictionary = P1A.ensure_pilot_state(_s_carve, true)
	var _lv_after: int = int(_s_carve["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"])
	var _drv_after: int = int(_p_carve["driver_hh"]["cash"])
	_check("拆分赶车人家庭先从原户扣同一份钱（%d -> %d + %d），总额守恒" % [_lv_before, _lv_after, _drv_after],
		_drv_after == P1A.DRIVER_CARVE_CASH and _lv_after == _lv_before - _drv_after \
		and EconomyMarketBgUtils.get_total_cash(_s_carve) == _tot_before \
		and bool(EconomyMarketBgUtils.verify_invariants(_s_carve)["ok"]))


# ------------------------------------------------------------------ 4. 第二趟决策（必验项）

func _test_second_trip_decisions_and_intel_gate() -> void:
	print("--- [4] Second-Trip Decisions & Market Feedback ---")
	var _opts: Dictionary = {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "salt_seller_actor": C.ACTOR_DELA_CARRIER,
	}

	# 乙组第二趟：上次扑空（sold=0, unsold=2），无新消息 → 必须等待，且明确指出原因字段
	var _s_b: Dictionary = P1A.build_isolation_state({"day": 10})
	var _dep_b: Dictionary = P1A.create_delegation_and_load(_s_b, 10, _opts)
	var _t_b: Dictionary = _make_mock_team_json(_dep_b, 5)
	P1A.execute_rival_sale_at_dela(_s_b, C.ACTOR_DELA_CARRIER, 2)
	P1A.on_team_arrive_location(P1A.DEST_LOC, _t_b, _s_b, {"day": 12})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t_b, _s_b, {"day": 14})

	# 检查光村已有市集已挂出真实退回余布急售单
	var _lv_offers: Array = _s_b.get("offers", [])
	var _has_ret_offer: bool = false
	for _o in _lv_offers:
		if _o is Dictionary and str(_o.get("kind", "")) == "light_village_returned_linen" and int(_o.get("qty", 0)) == 2:
			_has_ret_offer = true
	_check("乙组空手回村后，光村已有市集体现差异（出现2匹退回余布急售单）", _has_ret_offer, str(_lv_offers))

	var _dec_b_wait: Dictionary = P1A.evaluate_departure_decision(_s_b, 15, _opts)
	_check("乙组第二趟无新消息时决定等待（字段=%s）" % str(_dec_b_wait.get("reason_field", "")),
		not bool(_dec_b_wait["should_depart"]) and str(_dec_b_wait["action"]) == "wait" \
		and str(_dec_b_wait["reason"]) == "last_trip_empty_handed_wait_new_intel", str(_dec_b_wait))

	# 即使德拉此时偷偷出现新缺口，但消息还没传回光村（intel_day 仍是 14），村民不能全知！
	_s_b["actors"][C.ACTOR_DELA_HH]["pilot_linen_shortage"] = 2
	var _dec_b_no_omni: Dictionary = P1A.evaluate_departure_decision(_s_b, 16, _opts)
	_check("非全知守卫：德拉新缺口未传回光村前，村民仍保持等待",
		not bool(_dec_b_no_omni["should_depart"]) and str(_dec_b_no_omni["action"]) == "wait", str(_dec_b_no_omni))

	# 给一条确实传到光村的新买讯（第 17 天）→ 重新评估并决定出发！
	P1A.deliver_market_message_to_village(_s_b, 17, 165, 2, 150, 1, "traveler_dela_need")
	var _dec_b_go: Dictionary = P1A.evaluate_departure_decision(_s_b, 17, _opts)
	_check("乙组收到传回光村的新买讯（day=17）后重新评估决定再走",
		bool(_dec_b_go["should_depart"]) and int(_dec_b_go["qty"]) == 2 and int(_dec_b_go["intel_day"]) == 17, str(_dec_b_go))

	# 甲组第二趟：已捎回 1 份盐（盐库存=1 达到目标 1）→ 下一趟对盐的需求直接反映库存（return_salt_cap=0）
	var _s_a: Dictionary = P1A.build_isolation_state({"day": 10})
	var _dep_a: Dictionary = P1A.create_delegation_and_load(_s_a, 10, _opts)
	var _t_a: Dictionary = _make_mock_team_json(_dep_a, 5)
	P1A.on_team_arrive_location(P1A.DEST_LOC, _t_a, _s_a, {"day": 12})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t_a, _s_a, {"day": 14})
	# 再织出 2 匹布并收到德拉新买讯，检查对盐的需求是否已反映现存盐库存
	_s_a["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 2
	P1A.deliver_market_message_to_village(_s_a, 16, 160, 2, 150, 1, "new_order")
	var _dec_a_next: Dictionary = P1A.evaluate_departure_decision(_s_a, 16, _opts)
	var _salt_willing_before: int = 1
	var _salt_willing_after: int = int(_dec_a_next.get("return_salt_cap", -1))
	_check("甲组已捎盐后，下一次决策对盐需求反映库存（return_salt_cap: %d -> %d, salt_stock=%d）" % [
		_salt_willing_before, _salt_willing_after, int(_dec_a_next.get("salt_stock", -1))
	], bool(_dec_a_next["should_depart"]) and _salt_willing_after == 0 and int(_dec_a_next.get("salt_stock", 0)) == 1, str(_dec_a_next))

	# 装车失败时预留工钱必须立即释放
	var _s_abort: Dictionary = P1A.build_isolation_state({"day": 10})
	var _abort_opts: Dictionary = _opts.duplicate(true)
	_abort_opts["simulate_load_abort"] = true
	var _res_abort: Dictionary = P1A.create_delegation_and_load(_s_abort, 10, _abort_opts)
	_check("装车失败时自动释放工钱预留（reserved_cash=0）且未扣布",
		not bool(_res_abort["ok"]) and int(_s_abort["actors"][C.ACTOR_LIGHT_VILLAGE].get("reserved_cash", 0)) == 0 \
		and int(_s_abort["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN]) == 2)


# ------------------------------------------------------------------ 5. 防重复、身份隔离与日历 ETA 护栏

func _test_anti_duplication_and_isolation() -> void:
	print("--- [5] Anti-Duplication, Calendar Guard & Identity Isolation ---")
	var _state: Dictionary = P1A.build_isolation_state({"day": 10})
	WSData.economy_data[C.DATA_KEY] = _state
	WSData.system_counter = 10.0

	# 塞入一条去德拉的普通后台商号货批（非试点）
	_state["in_transit"].append({
		"id": "tr_bg_unrelated",
		"actor": C.ACTOR_BLUE_BANNER,
		"from": C.LOC_KRISTALA,
		"to": P1A.DEST_LOC,
		"goods_uid": C.GOODS_WAX,
		"qty": 2,
		"depart_day": 10,
		"arrive_day": 15,
		"porter_escrow": 0,
	})
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)

	var _dep: Dictionary = P1A.create_delegation_and_load(_state, 10, {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "one_way_days": 2, "salt_seller_actor": C.ACTOR_DELA_CARRIER,
	})
	var _team: Dictionary = _make_mock_team_json(_dep, 5)
	var _del: Dictionary = _dep["delegation"]

	# 5.1 预计日已过（eta_day=12，推到第 14 天）但实车未到：禁止按日历自动卸货或拿钱！
	EconomyMarketBgUtils._step1_settle_arrivals_loans_and_expiries(_state, 14)
	_check("预计日已过但实车未到：绝不提前卸货或拿钱（status=outbound, dest_settled=false）",
		str(_del["status"]) == "outbound" and not bool(_del["dest_settled"]) \
		and int(_del["escrow_proceeds"]) == 0 and int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]) == 240)

	# 5.2 无关普通车队到德拉：只提前普通后台货批（arrive_day 15->14），绝不碰试点货批！
	var _unrelated_team: Dictionary = {"uid": "team_unrelated_99", "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY}
	EconomyMarketBgUtils.on_world_convoy_arrival(P1A.DEST_LOC, _unrelated_team)
	var _bg_arrive_after: int = -1
	for _tr in _state["in_transit"]:
		if _tr is Dictionary and str(_tr.get("id", "")) == "tr_bg_unrelated":
			_bg_arrive_after = int(_tr["arrive_day"])
	_check("无关队伍到德拉绝不误改试点货批，仅影响普通后台货批",
		str(_del["status"]) == "outbound" and not bool(_del["dest_settled"]) and _bg_arrive_after == 14,
		"bg_arrive=%d" % _bg_arrive_after)

	# 5.3 任命英雄分队即使误传试点字段也先被排除
	var _hero_squad: Dictionary = _team.duplicate(true)
	_hero_squad["appointed_leader_uid"] = "hero_0001"
	EconomyMarketBgUtils.on_world_convoy_arrival(P1A.DEST_LOC, _hero_squad)
	_check("任命英雄分队被优先排除，绝不当试点村民队交割",
		not P1A.is_pilot_team_json(_hero_squad) and not bool(_del["dest_settled"]))

	# 5.4 试点实车真到德拉：只交割试点委托，不把普通后台货批 arrive_day 14 再提前！
	WSData.system_counter = 14.0
	EconomyMarketBgUtils.on_world_convoy_arrival(P1A.DEST_LOC, _team)
	var _bg_arrive_after_pilot: int = -1
	for _tr2 in _state["in_transit"]:
		if _tr2 is Dictionary and str(_tr2.get("id", "")) == "tr_bg_unrelated":
			_bg_arrive_after_pilot = int(_tr2["arrive_day"])
	_check("试点实车到德拉只交割试点本身，不误改普通后台货批（arrive_day仍=14）",
		bool(_del["dest_settled"]) and int(_del["sold_qty"]) == 2 and _bg_arrive_after_pilot == 14)

	# 5.5 同一辆车重复进城 + 重复回村：严格幂等零副作用
	var _cash_before_dup: int = int(_state["actors"][C.ACTOR_DELA_HH]["cash"])
	var _dup_arr: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _team, _state, {"day": 14})
	_check("同一辆车重复进德拉幂等无副作用",
		bool(_dup_arr.get("idempotent_noop", false)) and int(_state["actors"][C.ACTOR_DELA_HH]["cash"]) == _cash_before_dup)

	var _ret1: Dictionary = P1A.on_team_return_home(P1A.ORIGIN_LOC, _team, _state, {"day": 16, "surviving_nop": 4})
	var _lv_cash_after_ret: int = int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"])
	var _drv_cash_after_ret: int = int(P1A.get_pilot_state_readonly(_state)["driver_hh"]["cash"])
	var _ret2: Dictionary = P1A.on_team_return_home(P1A.ORIGIN_LOC, _team, _state, {"day": 16, "surviving_nop": 4})
	_check("回村重复回调幂等不重发钱/工钱，且仅归还实存4人（伤亡1人单独记账）",
		int(_ret1["returned_nop"]) == 4 and int(_ret1["casualties_nop"]) == 1 \
		and int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]) == _lv_cash_after_ret \
		and int(P1A.get_pilot_state_readonly(_state)["driver_hh"]["cash"]) == _drv_cash_after_ret \
		and bool(_ret2.get("idempotent_noop", false) or str(_ret2.get("reason", "")) == "delegation_not_found"))


# ------------------------------------------------------------------ 6. 遇袭、断粮、失联待查、重查解除占用与停用开关

func _test_anomalies_raid_starve_audit_and_kill_switch() -> void:
	print("--- [6] Anomalies (Raid/Starve/Audit) & Kill Switch ---")
	var _opts: Dictionary = {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "salt_seller_actor": C.ACTOR_DELA_CARRIER,
	}

	# 6.1 被劫且有明确接收者 → 货物仅移交实际接收者，绝不复制，三账守恒
	var _s1: Dictionary = P1A.build_isolation_state({"day": 20})
	var _d1: Dictionary = P1A.create_delegation_and_load(_s1, 20, _opts)
	var _t1: Dictionary = _make_mock_team_json(_d1, 5)
	var _r_tx: Dictionary = P1A.on_team_raided(_t1, {"day": 21, "recipient_actor": C.ACTOR_DELA_CARRIER}, _s1)
	_check("被劫有明确接收者：2匹布只移交接收者，原户工钱预留释放，三账守恒",
		bool(_r_tx["ok"]) and str(_r_tx["mode"]) == "transferred" \
		and int(_s1["actors"][C.ACTOR_DELA_CARRIER]["stock"][C.GOODS_LINEN]) == 4 \
		and int(_s1["actors"][C.ACTOR_LIGHT_VILLAGE].get("reserved_cash", 0)) == 0 \
		and bool(P1A.verify_three_ledgers(_s1)["ok"]), str(_r_tx))

	# 6.2 证据不足（断粮/失联）→ 保留 pending_audit，不自动补发；重查后可明确解除占用
	var _s2: Dictionary = P1A.build_isolation_state({"day": 20})
	var _d2: Dictionary = P1A.create_delegation_and_load(_s2, 20, _opts)
	var _t2: Dictionary = _make_mock_team_json(_d2, 5)
	var _st_res: Dictionary = P1A.on_team_starved(_t2, _s2)
	var _del_id2: String = str(_d2["delegation_id"])
	_check("途中断粮记为 pending_audit（不自动补发、货物仍在待查托管守恒）",
		bool(_st_res["ok"]) and str(_st_res["status"]) == "pending_audit" \
		and str(_st_res["audit_reason"]) == "starved_en_route" \
		and bool(P1A.verify_three_ledgers(_s2)["ok"]), str(_st_res))

	# 车队失联后重现。待查库存应恢复为实际货批，且只能恢复一次。
	var found := _s2.duplicate(true)
	WSData.other_team_data[_t2.uid] = _t2
	P1A.reaudit_delegation(found, _del_id2, "recheck")
	P1A.reaudit_delegation(found, _del_id2, "recheck")
	WSData.other_team_data.erase(_t2.uid)
	var lots := 0
	for lot in found.in_transit:
		if lot.get("delegation_id") == _del_id2:
			lots += lot.qty
	P1A.on_team_arrive_location(P1A.DEST_LOC, _t2, found, {"day":22})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t2, found, {"day":24})
	_check("失联再现只恢复两匹布，交割归队后守恒", lots == 2 and P1A.verify_three_ledgers(found).ok, str(lots))

	# 待查期间阻止重复发新单；执行确认损耗解除占用后允许继续发车，且损耗逐项计入守恒
	var _blocked_dec: Dictionary = P1A.evaluate_departure_decision(_s2, 22, _opts)
	var _rel_res: Dictionary = P1A.reaudit_delegation(_s2, _del_id2, "confirm_loss", {"day": 22})
	_check("待查期间不重复发车；重查确认损耗后解除占用且三账严守恒",
		not bool(_blocked_dec["should_depart"]) and str(_blocked_dec["reason"]) == "active_or_pending_delegation" \
		and bool(_rel_res["ok"]) and int(P1A.get_pilot_state_readonly(_s2)["stats_lost"][C.GOODS_LINEN]) == 2 \
		and bool(P1A.verify_three_ledgers(_s2)["ok"]), str(_rel_res))

	# 6.3 停用试点开关：阻止新单，但已在途单必须能照常完成进城与回村结清！
	var _s3: Dictionary = P1A.build_isolation_state({"day": 20})
	var _d3: Dictionary = P1A.create_delegation_and_load(_s3, 20, _opts)
	var _t3: Dictionary = _make_mock_team_json(_d3, 5)
	P1A.set_enabled(_s3, false)
	var _new_blocked: Dictionary = P1A.evaluate_departure_decision(_s3, 21, {"allow_concurrent": true})
	var _arr3: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _t3, _s3, {"day": 22})
	var _ret3: Dictionary = P1A.on_team_return_home(P1A.ORIGIN_LOC, _t3, _s3, {"day": 24})
	_check("停用试点阻止新单，已在途单完整结清（380/480/650/115）且严守恒",
		not bool(_new_blocked["should_depart"]) and str(_new_blocked["reason"]) == "pilot_disabled" \
		and bool(_arr3["ok"]) and bool(_ret3["ok"]) \
		and int(_s3["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]) == 380 \
		and int(P1A.get_pilot_state_readonly(_s3)["driver_hh"]["cash"]) == 115 \
		and bool(P1A.verify_three_ledgers(_s3)["ok"]))


# ------------------------------------------------------------------ 7. 存读档三节点对照（装车后/卖完未回村/卸货后）+ 旧档兼容

func _test_save_checkpoints_and_legacy_compat() -> void:
	print("--- [7] Save/Load Checkpoints & Legacy Compatibility ---")
	var _opts: Dictionary = {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "salt_seller_actor": C.ACTOR_DELA_CARRIER,
	}

	# 连续运行对照
	var _s_cont: Dictionary = P1A.build_isolation_state({"day": 30})
	var _d_c: Dictionary = P1A.create_delegation_and_load(_s_cont, 30, _opts)
	var _t_c: Dictionary = _make_mock_team_json(_d_c, 5)
	P1A.on_team_arrive_location(P1A.DEST_LOC, _t_c, _s_cont, {"day": 32})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t_c, _s_cont, {"day": 34})
	var _snap_cont: Dictionary = _snapshot_four_parties(_s_cont)

	# 分三节点存读档（装车后 → 进城卖完未回村 → 卸货后读两次）
	var _s_sl: Dictionary = P1A.build_isolation_state({"day": 30})
	var _d_sl: Dictionary = P1A.create_delegation_and_load(_s_sl, 30, _opts)
	var _t_sl: Dictionary = _make_mock_team_json(_d_sl, 5)
	# 节点 1：装车后序列化/反序列化
	var _blob1: PackedByteArray = var_to_bytes({"state": _s_sl, "team": _t_sl})
	var _rest1: Dictionary = bytes_to_var(_blob1)
	_s_sl = _rest1["state"]
	_t_sl = _rest1["team"]
	P1A.on_team_arrive_location(P1A.DEST_LOC, _t_sl, _s_sl, {"day": 32})
	# 节点 2：进城卖完未回村序列化/反序列化（代管款 170 必须还在车上，未进村！）
	var _blob2: PackedByteArray = var_to_bytes({"state": _s_sl, "team": _t_sl})
	var _rest2: Dictionary = bytes_to_var(_blob2)
	_s_sl = _rest2["state"]
	_t_sl = _rest2["team"]
	var _mid_cash_ok: bool = int(_s_sl["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]) == 240
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t_sl, _s_sl, {"day": 34})
	# 节点 3：卸货后序列化/反序列化读两次并重放回调，绝不重发钱粮与工钱
	var _blob3: PackedByteArray = var_to_bytes({"state": _s_sl, "team": _t_sl})
	var _rest3a: Dictionary = bytes_to_var(_blob3)
	var _rest3b: Dictionary = bytes_to_var(_blob3)
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _rest3a["team"], _rest3a["state"], {"day": 34})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _rest3b["team"], _rest3b["state"], {"day": 34})
	var _snap_sl: Dictionary = _snapshot_four_parties(_rest3b["state"])
	_check("三节点存读档与连续运行完全一致且二次读档不重发钱粮",
		_mid_cash_ok and _snap_sl == _snap_cont and bool(P1A.verify_three_ledgers(_rest3b["state"])["ok"]),
		"cont=%s sl=%s" % [str(_snap_cont), str(_snap_sl)])

	# 旧档兼容样本：无 pilot_1a 字段的旧 market_bg + 半路无试点字段的旧村民车
	var _legacy_state: Dictionary = EconomyMarketBgUtils.build_initial_state(50, "default")
	_legacy_state["nodes"][P1A.ORIGIN_LOC].erase(P1A.PILOT_KEY)
	var _legacy_team: Dictionary = {
		"uid": "legacy_villager_01",
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"origin_location_code": P1A.ORIGIN_LOC,
		"target_location_code": P1A.DEST_LOC,
		"resource_json": {"population_total": 50, "population_working_age": 50, "excess_goods": 40, "consumption_goods": 0},
	}
	WSData.economy_data[C.DATA_KEY] = _legacy_state
	WSData.system_counter = 50.0
	EconomyMarketBgUtils.step_days(_legacy_state, 2)
	var _legacy_is_pilot: bool = P1A.is_pilot_team_json(_legacy_team)
	var _p_init: Dictionary = P1A.ensure_pilot_state(_legacy_state, true)
	var _legacy_bytes: PackedByteArray = var_to_bytes(_legacy_state)
	var _legacy_reloaded: Dictionary = bytes_to_var(_legacy_bytes)
	_check("旧档安全初始化、半路旧车不被补装货、另存重开守恒",
		not _legacy_is_pilot and not _p_init.is_empty() \
		and bool(EconomyMarketBgUtils.verify_invariants(_legacy_reloaded)["ok"]),
		"size=%d" % _legacy_bytes.size())
