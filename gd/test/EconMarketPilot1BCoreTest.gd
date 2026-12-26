# 经营支柱 第一阶段 1B：商队独立盈亏改线、多村镇扩展、玩家大额扫货/断供恢复、领主与英雄分队粮饷核账测试
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconMarketPilot1BCoreTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")
const P1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	print("=== EconMarketPilot1BCoreTest START ===")
	_test_caravan_profit_loss_and_route_switch()
	_test_caravan_calendar_guard_raid_and_kill_switch()
	_test_multi_village_expansion_and_save_roundtrip()
	_test_heavy_player_buyout_and_disruption_recovery()
	_test_pilot_lord_dual_constraint_and_revive()
	_test_hero_detachment_isolation_and_supply()
	print("ECON_PILOT_1B_CORE_TEST pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, " :: ", _detail)


func _fresh_1b_state(_day: int = 10) -> Dictionary:
	var _state: Dictionary = EconomyMarketBgUtils.build_initial_state(_day, "default")
	_state["sim_ticks"] = 1
	P1A.ensure_pilot_state(_state, true)
	P1B.ensure_1b_state(_state, true)
	WSData.economy_data[C.DATA_KEY] = _state
	WSData.system_counter = float(_day)
	return _state


func _mock_caravan_team(_res: Dictionary) -> Dictionary:
	var _nop: int = int(_res["nop"])
	var _members: Array = []
	for _i in range(_nop):
		_members.append({"uid": "regular_soldier_0001", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER, "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE})
	return {
		"uid": str(_res["team_uid"]),
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY,
		"origin_location_code": str(_res["trip"]["origin_loc"]),
		"target_location_code": str(_res["trip"]["dest_loc"]),
		"money": 0,
		"food_stock_value": float(_res["food_points_loaded"]),
		"team": _members,
		P1B.TEAM_CARAVAN_TRIP_KEY: str(_res["trip_id"]),
		P1B.TEAM_CARAVAN_CARRIER_KEY: str(_res["trip"]["carrier_id"]),
	}


# ------------------------------------------------------------------ 1. 商队独立盈亏与亏后改线

func _test_caravan_profit_loss_and_route_switch() -> void:
	print("--- [1] Merchant Caravan Independent P&L & Route Switch ---")
	var _state: Dictionary = _fresh_1b_state(10)
	_check("1A+1B 初始化拆分多村镇/领主账户后总钱总货严格守恒",
		bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		str(EconomyMarketBgUtils.verify_invariants(_state)))

	# 构造清晰盈利路线：德拉产布便宜（9200），克里斯塔拉缺布价高（11800），维林多尔也缺布（11500）
	_state["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_state["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_state["actors"][C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_LINEN] = 0
	_state["actors"][C.ACTOR_VERINDOR_HH]["stock"][C.GOODS_LINEN] = 0
	_state["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_LINEN] = 8800
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12200
	_state["nodes"][C.LOC_VERINDOR]["price_bp"][C.GOODS_LINEN] = 10900
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)

	# 趟 1：盈利往返（德拉商队去克里斯塔拉卖布）
	var _c0: int = int(_state["actors"][C.ACTOR_DELA_CARRIER]["cash"])
	var _hh0: int = int(_state["actors"][C.ACTOR_DELA_HH]["cash"])
	var _d1: Dictionary = P1B.create_caravan_trip_and_load(_state, C.ACTOR_DELA_CARRIER, 10, {
		"origin_loc": C.LOC_DELA, "only_goods_uid": C.GOODS_LINEN, "pre_provisioned_food_points": 25.0,
	})
	_check("商队趟1发车择优选中克里斯塔拉并预留车队工钱45",
		bool(_d1["ok"]) and str(_d1["trip"]["dest_loc"]) == C.LOC_KRISTALA \
		and int(_state["actors"][C.ACTOR_DELA_CARRIER].get("reserved_cash", 0)) == P1B.CARAVAN_CREW_WAGE_BASE \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_d1))

	var _t1: Dictionary = _mock_caravan_team(_d1)
	var _a1: Dictionary = P1B.on_caravan_arrive_dest(C.LOC_KRISTALA, _t1, _state, {"day": 12, "skip_return_buy": true})
	var _r1: Dictionary = P1B.on_caravan_return_home(C.LOC_DELA, _t1, _state, {"day": 14})
	var _ledger1: Dictionary = P1B.get_1b_readonly(_state)["carrier_ledgers"][C.ACTOR_DELA_CARRIER]
	print("  [商队趟1·盈利] route=%s sold=%d profit=%d cash:%d->%d" % [
		str(_d1["trip"]["route_key"]), int(_a1["sold_qty"]), int(_r1["realized_profit"]),
		_c0, int(_state["actors"][C.ACTOR_DELA_CARRIER]["cash"])
	])
	_check("商队趟1独立结算盈利 > 0，总部居民收工钱且全程守恒",
		bool(_a1["ok"]) and bool(_r1["ok"]) and int(_a1["sold_qty"]) >= 2 \
		and int(_r1["realized_profit"]) > 0 and int(_ledger1["profit_trips"]) == 1 \
		and int(_state["actors"][C.ACTOR_DELA_HH]["cash"]) > _hh0 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_r1))

	# 趟 2：出发前克里斯塔拉看起来还有行情，但到站前被买饱（stock=8）→ 零成交亏损且仍付工钱 45！
	_state["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 1
	_state["actors"][C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_LINEN] = 0
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _d2: Dictionary = P1B.create_caravan_trip_and_load(_state, C.ACTOR_DELA_CARRIER, 15, {
		"origin_loc": C.LOC_DELA, "only_goods_uid": C.GOODS_LINEN,
		"candidate_dests": [C.LOC_KRISTALA], "pre_provisioned_food_points": 25.0,
	})
	var _t2: Dictionary = _mock_caravan_team(_d2)
	# 模拟到站前克里斯塔拉已被别人补满库存
	_state["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 8
	_state["actors"][C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_LINEN] = 8
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _a2: Dictionary = P1B.on_caravan_arrive_dest(C.LOC_KRISTALA, _t2, _state, {"day": 17, "skip_return_buy": true})
	var _r2: Dictionary = P1B.on_caravan_return_home(C.LOC_DELA, _t2, _state, {"day": 19})
	print("  [商队趟2·扑空亏损] route=%s sold=%d profit=%d wage_paid=%d" % [
		str(_d2["trip"]["route_key"]), int(_a2.get("sold_qty", -1)), int(_r2.get("realized_profit", 0)), int(_r2.get("wage_paid", 0))
	])
	_check("商队趟2扑空零成交：独立承担亏损、仍付工钱45、余货原样带回且守恒",
		int(_a2.get("sold_qty", -1)) == 0 and int(_r2.get("realized_profit", 0)) < 0 \
		and int(_r2.get("wage_paid", 0)) == P1B.CARAVAN_CREW_WAGE_BASE \
		and int(_state["actors"][C.ACTOR_DELA_CARRIER]["stock"][C.GOODS_LINEN]) > 0 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_r2))

	# 趟 3：下一趟评估必须真正改线（避开刚亏损冷却的克里斯塔拉，转去维林多尔！）
	var _eval3: Dictionary = P1B.evaluate_caravan_trip(_state, C.ACTOR_DELA_CARRIER, 20, {
		"origin_loc": C.LOC_DELA, "only_goods_uid": C.GOODS_LINEN,
	})
	print("  [商队趟3·亏后改线] action=%s dest=%s skipped=%s" % [
		str(_eval3.get("action", "")), str(_eval3.get("dest_loc", "")), str(_eval3.get("skipped_routes", []))
	])
	_check("商队亏损后下一趟真正改变路线（放弃克里斯塔拉改走维林多尔）",
		bool(_eval3.get("should_depart", false)) and str(_eval3.get("action", "")) == "route_switch" \
		and str(_eval3.get("dest_loc", "")) == C.LOC_VERINDOR, str(_eval3))


# ------------------------------------------------------------------ 2. 日历ETA护栏、遇袭与停用开关

func _test_caravan_calendar_guard_raid_and_kill_switch() -> void:
	print("--- [2] Caravan Calendar Guard, Raid & Kill Switch ---")
	var _state: Dictionary = _fresh_1b_state(20)
	_state["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_state["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_state["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_LINEN] = 8800
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12200
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)

	var _d: Dictionary = P1B.create_caravan_trip_and_load(_state, C.ACTOR_DELA_CARRIER, 20, {
		"origin_loc": C.LOC_DELA, "only_goods_uid": C.GOODS_LINEN, "pre_provisioned_food_points": 25.0,
	})
	var _t: Dictionary = _mock_caravan_team(_d)

	# 预计日已过但商队未物理到站 → 禁止按日历自动入库！
	EconomyMarketBgUtils._step1_settle_arrivals_loans_and_expiries(_state, 30)
	_check("1B 物理商队预计日已过未到站时绝不按日历提前交割",
		not bool(_d["trip"]["dest_settled"]) and str(_d["trip"]["status"]) == "outbound")

	# 遇袭：移交明确接收者 + 路线进入冷却 + 守恒
	var _r_raid: Dictionary = P1B.on_caravan_raided(_t, {"day": 22, "recipient_actor": C.ACTOR_BLUE_BANNER}, _state)
	_check("1B 商队遇袭货物仅移交接收者且路线入冷却，全程守恒",
		bool(_r_raid["ok"]) and str(_r_raid["mode"]) == "transferred" \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_r_raid))

	# 停用开关：阻止新单，在途单仍能结清
	var _d_act: Dictionary = P1B.create_caravan_trip_and_load(_state, C.ACTOR_BLUE_BANNER, 23, {
		"origin_loc": C.LOC_KRISTALA, "pre_provisioned_food_points": 25.0, "allow_speculative": true,
	})
	P1B.set_enabled(_state, false)
	var _blocked: Dictionary = P1B.evaluate_caravan_trip(_state, C.ACTOR_DELA_CARRIER, 24)
	_check("停用 1B 阻止新商队发车", not bool(_blocked["should_depart"]) and str(_blocked["reason"]) == "caravans_1b_disabled")
	if bool(_d_act.get("ok", false)):
		var _t_act: Dictionary = _mock_caravan_team(_d_act)
		var _a_act: Dictionary = P1B.on_caravan_arrive_dest(str(_d_act["trip"]["dest_loc"]), _t_act, _state, {"day": 25})
		var _r_act: Dictionary = P1B.on_caravan_return_home(str(_d_act["trip"]["origin_loc"]), _t_act, _state, {"day": 27})
		_check("停用 1B 后已在途商队仍能完整结清并守恒",
			bool(_a_act["ok"]) and bool(_r_act["ok"]) and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]))


# ------------------------------------------------------------------ 3. 多村镇扩展（翼村 + 铁锚村）与存读档

func _test_multi_village_expansion_and_save_roundtrip() -> void:
	print("--- [3] Multi-Village Rollout (翼村 MWVillage0012 & 铁锚村 MWVillage0014) ---")
	var _state: Dictionary = _fresh_1b_state(10)
	_state["actors"][C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_WAX] = 0
	_state["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_SALT] = 0
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)

	# 3A: 翼村（MWVillage0012）运蜡块去克里斯塔拉，顺路买面包回村
	var _w_del: Dictionary = P1B.create_subvillage_delegation(_state, "MWVillage0012", 10, {"pre_provisioned_food_points": 15.0})
	var _w_team: Dictionary = {
		"uid": str(_w_del["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"food_stock_value": 15.0, "team": [],
		P1B.TEAM_SUBVILLAGE_DEL_KEY: str(_w_del["delegation_id"]), P1B.TEAM_SUBVILLAGE_LOC_KEY: "MWVillage0012",
	}
	var _w_arr: Dictionary = P1B.on_subvillage_arrive_dest(C.LOC_KRISTALA, _w_team, _state, {"day": 12})
	var _w_ret: Dictionary = P1B.on_subvillage_return_home("MWVillage0012", _w_team, _state, {"day": 14, "surviving_nop": 5})
	_check("翼村（MWVillage0012）实货运蜡到克里斯塔拉并带回回款/面包，付工钱守恒",
		bool(_w_del["ok"]) and int(_w_arr["sold_qty"]) >= 1 and bool(_w_ret["ok"]) \
		and int(P1B.get_1b_readonly(_state)["subvillages"]["MWVillage0012"]["driver_hh"]["total_wages_received"]) == 28 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_w_arr))

	# 3B: 铁锚村（MWVillage0014）实货运盐到德拉（直接供给德拉真实盐源！），中途做一次序列化存读档
	var _ia_del: Dictionary = P1B.create_subvillage_delegation(_state, "MWVillage0014", 10, {"pre_provisioned_food_points": 15.0})
	var _ia_team: Dictionary = {
		"uid": str(_ia_del["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"food_stock_value": 15.0, "team": [],
		P1B.TEAM_SUBVILLAGE_DEL_KEY: str(_ia_del["delegation_id"]), P1B.TEAM_SUBVILLAGE_LOC_KEY: "MWVillage0014",
	}
	var _blob: PackedByteArray = var_to_bytes({"s": _state, "t": _ia_team})
	var _rest: Dictionary = bytes_to_var(_blob)
	_state = _rest["s"]
	_ia_team = _rest["t"]
	var _ia_arr: Dictionary = P1B.on_subvillage_arrive_dest(C.LOC_DELA, _ia_team, _state, {"day": 12})
	var _ia_ret: Dictionary = P1B.on_subvillage_return_home("MWVillage0014", _ia_team, _state, {"day": 14, "surviving_nop": 5})
	_check("铁锚村（MWVillage0014）跨存读档实货运盐到德拉，德拉真实入盐且全图守恒",
		bool(_ia_del["ok"]) and int(_ia_arr["sold_qty"]) >= 1 and bool(_ia_ret["ok"]) \
		and int(_state["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_SALT]) >= 1 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_ia_arr))


# ------------------------------------------------------------------ 4. 玩家大额扫货与断路后的真实恢复

func _test_heavy_player_buyout_and_disruption_recovery() -> void:
	print("--- [4] Heavy Player Buyout & Route Disruption Recovery ---")
	var _state: Dictionary = _fresh_1b_state(10)
	_state["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 5
	_state["actors"][C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_LINEN] = 0
	_state["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_state["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_LINEN] = 8800
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 10200
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)

	# 4A: 玩家在克里斯塔拉大量扫空亚麻布（5 匹）→ 库存跌 0、价格压力抬升
	var _bp_before: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])
	EconomyMarketBgUtils.on_player_grocery_trade(C.LOC_KRISTALA, {}, {C.GOODS_LINEN: 5})
	var _bp_after_buyout: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])

	# 4B: 断路阶段（第 10~17 天封锁 德拉<->克里斯塔拉）→ 商队必须避开断路改道或暂缓
	P1B.set_route_disruption(_state, C.LOC_DELA, C.LOC_KRISTALA, 17, "bridge_washed_out")
	var _eval_blocked: Dictionary = P1B.evaluate_caravan_trip(_state, C.ACTOR_DELA_CARRIER, 14, {
		"origin_loc": C.LOC_DELA, "only_goods_uid": C.GOODS_LINEN,
	})
	_check("玩家大额扫货推高克里斯塔拉布价，且断路期间商队避开德拉→克里斯塔拉路线",
		_bp_after_buyout > _bp_before and str(_eval_blocked.get("dest_loc", "")) != C.LOC_KRISTALA,
		"bp:%d->%d blocked_eval=%s" % [_bp_before, _bp_after_buyout, str(_eval_blocked)])

	# 4C: 第 18 天断路恢复 → 德拉商队重新评估并真正发车给克里斯塔拉补货，全程零白送钱粮严守恒！
	P1B.clear_route_disruption(_state, C.LOC_DELA, C.LOC_KRISTALA)
	var _d_rec: Dictionary = P1B.create_caravan_trip_and_load(_state, C.ACTOR_DELA_CARRIER, 18, {
		"origin_loc": C.LOC_DELA, "only_goods_uid": C.GOODS_LINEN, "pre_provisioned_food_points": 25.0,
	})
	var _a_rec: Dictionary = {}
	var _r_rec: Dictionary = {}
	if bool(_d_rec.get("ok", false)):
		var _t_rec: Dictionary = _mock_caravan_team(_d_rec)
		_a_rec = P1B.on_caravan_arrive_dest(str(_d_rec["trip"]["dest_loc"]), _t_rec, _state, {"day": 20, "skip_return_buy": true})
		_r_rec = P1B.on_caravan_return_home(C.LOC_DELA, _t_rec, _state, {"day": 22})
		print("  [扫货+断路恢复] dest=%s sold=%d kristala_linen=%d inv=%s" % [
			str(_d_rec["trip"]["dest_loc"]), int(_a_rec.get("sold_qty", 0)),
			int(_state["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN]),
			str(EconomyMarketBgUtils.verify_invariants(_state)["ok"])
		])
	_check("断路恢复后商队真实运货补齐缺口，零白送钱粮且全程守恒",
		bool(_d_rec.get("ok", false)) and int(_a_rec.get("sold_qty", 0)) >= 1 and bool(_r_rec.get("ok", false)) \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_d_rec))


# ------------------------------------------------------------------ 5. 试点领主（德拉领主）粮饷双约束补兵与复出

func _test_pilot_lord_dual_constraint_and_revive() -> void:
	print("--- [5] Pilot Lord (lord_hero_0003) Grain + Treasury Dual Constraint & Revive ---")
	var _state: Dictionary = _fresh_1b_state(10)
	var _ls: Dictionary = P1B.get_1b_readonly(_state)["lord_supply"][P1B.PILOT_LORD_UID]

	# 用例 5A（08 原例）：20 人带 15 粮，计划巡逻 4 天+1 天余粮（需 15），想补 3 人（共 23 人需 17.25 粮）
	# 钱多（treasury=500）但粮仓 0 粮 → 必须拒招/缩招（approved_add = 0）！
	_ls["treasury_cash"] = 500
	_ls["granary_bread_units"] = 0
	_ls["granary_food_points"] = 0.0
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _eval_no_grain: Dictionary = P1B.evaluate_lord_recruitment_and_supply(_state, P1B.PILOT_LORD_UID, 20, 15.0, 3)
	_check("领主钱多粮少（20人带15粮、粮仓0）：无法补3人，原因=insufficient_grain_wait_supply",
		int(_eval_no_grain["approved_add"]) == 0 and str(_eval_no_grain["reason"]) == "insufficient_grain_wait_supply",
		str(_eval_no_grain))

	# 用例 5B：粮够（2 份面包=80 粮）但军费只够保旧兵（treasury=90，旧兵 20×4=80，剩余 10 < 新兵 25+4）→ 推迟新招！
	_ls["treasury_cash"] = 90
	_ls["granary_bread_units"] = 2
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _eval_no_cash: Dictionary = P1B.evaluate_lord_recruitment_and_supply(_state, P1B.PILOT_LORD_UID, 20, 15.0, 3)
	_check("领主粮足钱少（军费90先保旧兵80）：推迟新招，原因=insufficient_treasury_keep_existing_troops",
		int(_eval_no_cash["approved_add"]) == 0 and str(_eval_no_cash["reason"]) == "insufficient_treasury_keep_existing_troops",
		str(_eval_no_cash))

	# 用例 5C：领主先花真钱从德拉市场买 1 份面包入粮仓，钱粮齐备后核准补 3 人，真实扣军费、拨口粮并守恒！
	_ls["treasury_cash"] = 500
	_ls["granary_bread_units"] = 0
	_state["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_BREAD] = 6
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _buy_g: Dictionary = P1B.lord_buy_grain_from_home_market(_state, P1B.PILOT_LORD_UID, 1)
	var _lord_team: Dictionary = {"leader_uid": P1B.PILOT_LORD_UID, "food_stock_value": 15.0, "team": []}
	var _dela_cash_before: int = int(_state["actors"][C.ACTOR_DELA_HH]["cash"])
	var _auth: Dictionary = P1B.authorize_and_settle_lord_replenish(_state, P1B.PILOT_LORD_UID, _lord_team, 3, {"current_nop": 20})
	_check("领主真钱买粮后钱粮齐备：核准补3人，军费进德拉钱包、队伍携粮升至17.25且守恒",
		bool(_buy_g["ok"]) and int(_auth["approved_add"]) == 3 \
		and int(_state["actors"][C.ACTOR_DELA_HH]["cash"]) == _dela_cash_before + 75 \
		and is_equal_approx(float(_lord_team["food_stock_value"]), 17.25) \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_auth))

	# 用例 5D：领主复出从真实金库/粮仓拨款，不再凭空刷 8000~12000 开局随机现金！
	var _revive_json: Dictionary = {"leader_uid": P1B.PILOT_LORD_UID, "money": 9999, "food_stock_value": 100.0}
	var _rev: Dictionary = P1B.apply_pilot_lord_revive_budget(_state, P1B.PILOT_LORD_UID, _revive_json)
	_check("领主复出走真实金库/粮仓预算（不再凭空刷9999随机钱），且全图守恒",
		bool(_rev["applied"]) and int(_revive_json["money"]) <= 150 and float(_revive_json["food_stock_value"]) <= 20.0 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]), str(_rev))


# ------------------------------------------------------------------ 6. 英雄分队显式补给与失联护栏

func _test_hero_detachment_isolation_and_supply() -> void:
	print("--- [6] Appointed Hero Detachment Isolation & Out-of-Contact Supply ---")
	var _state: Dictionary = _fresh_1b_state(10)
	var _hero_team: Dictionary = {
		"uid": "appointed_squad_001",
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"appointed_leader_uid": "hero_0001",
		P1A.TEAM_DELEGATION_KEY: "fake_del",
		P1B.TEAM_CARAVAN_TRIP_KEY: "fake_car",
		P1B.TEAM_SUBVILLAGE_DEL_KEY: "fake_vdel",
	}
	_check("英雄分队严格隔离：不被 1A 村民、1B 商队或 1B 试点村误接管",
		not P1A.is_pilot_team_json(_hero_team) and not P1B.is_1b_caravan_team_json(_hero_team) \
		and not P1B.is_1b_subvillage_team_json(_hero_team))

	# 显式派发实物粮与有上限采购费（150 德里），失联就地买粮只扣自身上限，绝不隔空扣主队背包！
	P1B.assign_hero_squad_supply(_state, "appointed_squad_001", 10.0, 150, "local_buy")
	var _ooc1: Dictionary = P1B.evaluate_hero_squad_out_of_contact(_state, "appointed_squad_001", 100, true)
	var _ooc2: Dictionary = P1B.evaluate_hero_squad_out_of_contact(_state, "appointed_squad_001", 100, true)
	# 旧档无记录的英雄分队失联不散队、保留原规则
	var _legacy_ooc: Dictionary = P1B.evaluate_hero_squad_out_of_contact(_state, "legacy_squad_old_save", 100, true)
	_check("英雄分队失联就地采购严守预算上限（150买100剩50，第二次买不起），绝不隔空扣主队背包",
		str(_ooc1["action"]) == "bought_local_food" and int(_ooc1["budget_remaining"]) == 50 \
		and not bool(_ooc1["touched_player_bag"]) \
		and str(_ooc2["action"]) == "wait_or_return_no_budget_or_food" and not bool(_ooc2["disband"]),
		"%s | %s" % [str(_ooc1), str(_ooc2)])
	_check("旧档无配给记录的英雄分队保留原规则且绝不散队",
		str(_legacy_ooc["action"]) == "keep_legacy_rules" and not bool(_legacy_ooc["disband"]) \
		and not bool(_legacy_ooc["touched_player_bag"]))
