extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")
const P1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_test_1c1_hero_squad_real_entry_and_idempotency()
	_test_1c2_lord_six_cases_and_generic_isolation()
	_test_1c3_carrier_3cases_villager_self_and_role_policy()
	print("ECON_STAGE_1C_SUPPLY_TEST pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, " :: ", _detail)


func _fresh_state(_day: int = 10) -> Dictionary:
	var _state: Dictionary = EconomyMarketBgUtils.build_initial_state(_day, "default")
	P1A.ensure_pilot_state(_state)
	P1B.ensure_1b_state(_state)
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	return _state


# ------------------------------------------------------------------ 1C-1 英雄分队真实入口闭环

func _test_1c1_hero_squad_real_entry_and_idempotency() -> void:
	print("--- [1C-1] Hero Squad Real Appointment, Local Buy, Recall & Legacy Compat ---")
	var _state: Dictionary = _fresh_state(10)
	var _player_json: Dictionary = {"uid": "player_0", "money": 500, "food_stock_value": 100.0, "goods": []}
	var _squad_json: Dictionary = {"uid": "squad_1c_01", "appointed_leader_uid": "hero_001", "money": 100, "food_stock_value": 100.0, "goods": []}

	# 1) 真实委派：从玩家真钱包扣 150、真粮扣 30，不再凭空生成 100/100
	var _prov: Dictionary = P1B.provision_hero_squad_from_player(_state, _squad_json, _player_json, 150, 30.0, "local_buy")
	_check("1C-1 委派真实扣玩家现金与粮食（500->350, 100->70），分队不凭空生钱粮",
		bool(_prov["ok"]) and int(_player_json["money"]) == 350 and is_equal_approx(float(_player_json["food_stock_value"]), 70.0) \
		and int(_squad_json["money"]) == 0 and is_equal_approx(float(_squad_json["food_stock_value"]), 30.0) \
		and bool(_squad_json.get("p1c_real_supply", false)) and not bool(_squad_json.get("ignore_food_consume", true)),
		"player=%s squad=%s" % [str(_player_json), str(_squad_json)])

	# 2) 只读预判不改余额/卖家/粮食
	var _seller: Dictionary = _state["actors"][C.ACTOR_DELA_HH]
	var _base_bread: int = maxi(int(C.REF_PRICE.get(C.GOODS_BREAD, 80)), 1)
	_state["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_BREAD] = int(round(100.0 * 10000.0 / float(_base_bread)))
	_seller["stock"][C.GOODS_BREAD] = 3
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _sc0: int = int(_seller["cash"])
	var _sb0: int = int(_seller["stock"][C.GOODS_BREAD])
	var _prev: Dictionary = P1B.preview_hero_squad_out_of_contact(_state, "squad_1c_01", C.LOC_DELA)
	_check("1C-1 只读预判不改预算、卖家现金/库存与分队口粮",
		str(_prev["action"]) == "can_buy_local_food" and int(_seller["cash"]) == _sc0 and int(_seller["stock"][C.GOODS_BREAD]) == _sb0 \
		and int(P1B.get_1b_readonly(_state)["hero_squads"]["squad_1c_01"]["budget_remaining"]) == 150)

	EconomyStage2MarketUtils.reserve_actor_stock(_state, C.ACTOR_DELA_HH, C.GOODS_BREAD, 3)
	var blocked := P1B.settle_hero_squad_local_food_purchase(_state, _squad_json.uid, C.LOC_DELA, _squad_json, "reserved")
	_check("预留面包不可采购", not blocked.ok and _seller.stock[C.GOODS_BREAD] == 3)
	EconomyStage2MarketUtils.release_actor_stock(_state, C.ACTOR_DELA_HH, C.GOODS_BREAD, 3)

	# 3) 真实抵达德拉正式采购：150->50，卖家+100/-1面包，分队+15粮，同键幂等不双扣，绝不碰玩家背包，全程守恒
	var _buy1: Dictionary = P1B.settle_hero_squad_local_food_purchase(_state, "squad_1c_01", C.LOC_DELA, _squad_json, "MWCity0003@12")
	P1B.provision_hero_squad_from_player(_state, _squad_json, _player_json)
	_check("同队重入不重拨且保留余款", _player_json.money == 350 and _player_json.food_stock_value == 70.0 and P1B.get_1b_readonly(_state).hero_squads[_squad_json.uid].budget_remaining == 50)
	var _buy1_dup: Dictionary = P1B.settle_hero_squad_local_food_purchase(_state, "squad_1c_01", C.LOC_DELA, _squad_json, "MWCity0003@12")
	var _buy2_over: Dictionary = P1B.settle_hero_squad_local_food_purchase(_state, "squad_1c_01", C.LOC_DELA, _squad_json, "MWCity0003@13")
	_check("1C-1 实抵有粮城正式购粮（150->50，卖家+100/-1面包，同键幂等，第二次超预算拦截，绝不扣玩家背包，守恒）",
		bool(_buy1["ok"]) and int(_buy1["budget_remaining"]) == 50 \
		and int(_seller["cash"]) == _sc0 + 100 and int(_seller["stock"][C.GOODS_BREAD]) == _sb0 - 1 \
		and is_equal_approx(float(_squad_json["food_stock_value"]), 30.0 + P1A.FOOD_POINTS_PER_BREAD) \
		and bool(_buy1_dup.get("idempotent_noop", false)) \
		and not bool(_buy2_over["ok"]) and str(_buy2_over["reason"]) == "insufficient_budget" \
		and int(_player_json["money"]) == 350 and is_equal_approx(float(_player_json["food_stock_value"]), 70.0) \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		"b1=%s dup=%s b2=%s inv=%s" % [str(_buy1), str(_buy1_dup), str(_buy2_over), str(EconomyMarketBgUtils.verify_invariants(_state))])

	# 4) 召回/解散退回未用预算（50 退回玩家 350->400），且幂等；旧档无记录保留原规则不散队
	var _rec1: Dictionary = P1B.settle_hero_squad_recall_or_disband(_state, "squad_1c_01", _player_json, "recall")
	var _rec2: Dictionary = P1B.settle_hero_squad_recall_or_disband(_state, "squad_1c_01", _player_json, "recall")
	var _legacy_p: Dictionary = P1B.preview_hero_squad_out_of_contact(_state, "legacy_squad_99", C.LOC_DELA)
	_check("1C-1 召回/解散退回剩余预算（350->400）且幂等，旧档无记录不散队",
		int(_rec1["refunded"]) == 50 and int(_player_json["money"]) == 400 \
		and int(_rec2["refunded"]) == 0 and bool(_rec2["legacy"]) \
		and str(_legacy_p["action"]) == "keep_legacy_rules" and not bool(_legacy_p["disband"]))


# ------------------------------------------------------------------ 1C-2 领主 6 组对照 + 预留/实招 + 通用多领主隔离

func _test_1c2_lord_six_cases_and_generic_isolation() -> void:
	print("--- [1C-2] Lord 6-Case Comparison, Reserve/Finalize, Revive Idempotency & Multi-Lord Isolation ---")
	var _state: Dictionary = _fresh_state(10)
	var _l3: String = P1B.PILOT_LORD_UID
	var _ls3: Dictionary = P1B.ensure_lord_supply_entry(_state, _l3)

	# Case 1: 钱够粮少 -> 拦截补兵
	_ls3["treasury_cash"] = 600
	_ls3["granary_bread_units"] = 0
	_ls3["granary_food_points"] = 0.0
	var _t_lord: Dictionary = {"uid": "lord_t3", "leader_uid": _l3, "food_stock_value": 15.0, "money": 0}
	var _c1: Dictionary = P1B.evaluate_lord_recruitment_and_supply(_state, _l3, 20, 15.0, 3)

	# Case 2: 粮够钱少 -> 先保旧兵、推迟新招
	_ls3["treasury_cash"] = 85
	_ls3["granary_bread_units"] = 4
	var _c2: Dictionary = P1B.evaluate_lord_recruitment_and_supply(_state, _l3, 20, 15.0, 3)

	# Case 3: 两者均足 + 拆分「预留 3 人 → 实际仅招到 2 人 → 退还多预留 1 人军费」
	_ls3["treasury_cash"] = 600
	_ls3["granary_bread_units"] = 4
	_ls3["granary_food_points"] = 0.0
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _resv: Dictionary = P1B.reserve_lord_replenish_budget(_state, _l3, _t_lord, 3, {"current_nop": 20})
	var _fin: Dictionary = P1B.finalize_lord_replenish_actual(_state, _l3, _t_lord, _resv, 2)
	var _unit_c: int = int(_ls3.get("recruit_cost", P1B.LORD_RECRUIT_COST_PER_SOLDIER))
	_check("1C-2 领主前三组（钱够粮少拦截 / 粮够钱少保旧兵 / 预留3实招2退还1人军费且守恒）",
		int(_c1["approved_add"]) == 0 and str(_c1["reason"]) == "insufficient_grain_wait_supply" \
		and int(_c2["approved_add"]) == 0 and str(_c2["reason"]) == "insufficient_treasury_keep_existing_troops" \
		and int(_resv["approved_add"]) == 3 and int(_fin["actual_added"]) == 2 \
		and int(_fin["actual_cost"]) == 2 * _unit_c and int(_fin["refund_cash"]) == _unit_c \
		and int(_ls3["reserved_recruit_cash"]) == 0 and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		"c1=%s c2=%s fin=%s inv=%s" % [str(_c1["reason"]), str(_c2["reason"]), str(_fin), str(EconomyMarketBgUtils.verify_invariants(_state))])

	var replay_state := _state.duplicate(true)
	var replay_team := _t_lord.duplicate(true)
	P1B.finalize_lord_replenish_actual(replay_state, _l3, replay_team, _resv.duplicate(true), 2)
	_check("重复补兵结算不重复发钱、退款、拨粮或计人", replay_state == _state and replay_team == _t_lord)

	# Case 4: 城库与个人预算不同（城库2000 vs 领主军费50 -> 领主不能挪用城库买粮；城无面包时绝不强提；有粮有钱留下可追凭据）
	var _dela_hh: Dictionary = _state["actors"][C.ACTOR_DELA_HH]
	_dela_hh["cash"] = 2000
	_dela_hh["stock"][C.GOODS_BREAD] = 2 # <= 2 保留线，无余粮可卖
	_ls3["treasury_cash"] = 500
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _buy_empty: Dictionary = P1B.lord_buy_grain_from_market(_state, _l3, C.LOC_DELA, 1)
	_dela_hh["stock"][C.GOODS_BREAD] = 6
	_ls3["treasury_cash"] = 10 # 个人预算不足买 1 份面包，尽管城库有 2000
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _buy_poor: Dictionary = P1B.lord_buy_grain_from_market(_state, _l3, C.LOC_DELA, 1)
	_ls3["treasury_cash"] = 500
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	var _buy_ok: Dictionary = P1B.lord_buy_grain_from_market(_state, _l3, C.LOC_DELA, 1)
	_check("1C-2 领主第4组（城库与个人预算分离、空仓绝不强提、实购留可追溯凭据且守恒）",
		not bool(_buy_empty["ok"]) and str(_buy_empty["reason"]) == "no_market_bread" \
		and not bool(_buy_poor["ok"]) and str(_buy_poor["reason"]) == "insufficient_treasury" \
		and bool(_buy_ok["ok"]) and int(_buy_ok["bought"]) == 1 \
		and str(_ls3.get("last_receipt", {}).get("seller", "")) == C.ACTOR_DELA_HH \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]))

	# Case 5: 失去原领地 -> 不能再从原领地提粮
	P1B.set_lord_home_city(_state, _l3, "")
	var _buy_lost: Dictionary = P1B.lord_buy_grain_from_home_market(_state, _l3, 1)
	P1B.set_lord_home_city(_state, _l3, C.LOC_DELA)

	# Case 6: 战败复出真扣金库进 field_cash_escrow，且同队重复调用 100% 幂等，全图守恒
	var _t_before_rev: int = int(_ls3["treasury_cash"])
	var _rev_team: Dictionary = {"uid": "rev_lord_t3", "leader_uid": _l3, "money": 9999, "food_stock_value": 100.0}
	var _r1: Dictionary = P1B.apply_pilot_lord_revive_budget(_state, _l3, _rev_team)
	var _r2: Dictionary = P1B.apply_pilot_lord_revive_budget(_state, _l3, _rev_team)
	_check("1C-2 领主第5/6组（失地禁提原领地粮仓 / 复出真扣金库进托管且幂等、绝不刷9999、守恒）",
		not bool(_buy_lost["ok"]) and str(_buy_lost["reason"]) == "lost_home_fief" \
		and bool(_r1["applied"]) and int(_rev_team["money"]) == 150 \
		and int(_ls3["treasury_cash"]) == _t_before_rev - 150 \
		and int(_ls3["field_cash_escrow"]) == 150 \
		and bool(_r2.get("idempotent_noop", false)) and int(_ls3["treasury_cash"]) == _t_before_rev - 150 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]))

	# 通用多领主扩展：lord_hero_0001 与 lord_hero_0007 懒初始化零印钱、互不共账
	var _ls1: Dictionary = P1B.ensure_lord_supply_entry(_state, "lord_hero_0001")
	var _ls7: Dictionary = P1B.ensure_lord_supply_entry(_state, "lord_hero_0007")
	var _ls7_cash0: int = int(_ls7["treasury_cash"])
	_ls1["treasury_cash"] = maxi(int(_ls1["treasury_cash"]) - 50, 0)
	_state["actors"][C.NODE_PRIMARY_ACTOR[_ls1["home_city"]]]["cash"] += 50
	_check("1C-2 通用扩展至多领主（lord_hero_0001/0007 懒初始化零印钱、独立分账互不串账）",
		not _ls1.is_empty() and not _ls7.is_empty() \
		and str(_ls1["home_city"]) != str(_ls7["home_city"]) \
		and int(_ls7["treasury_cash"]) == _ls7_cash0 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]))


# ------------------------------------------------------------------ 1C-3 商队3组 + 村民自运 + 全角色豁免表

func _test_1c3_carrier_3cases_villager_self_and_role_policy() -> void:
	print("--- [1C-3] Carrier 3-Case, Villager Self-Transport & All TEAM_ROLE_ENUM Policy ---")
	# 商队 3 组对照：只减粮 / 只减本金 / 只改路程
	var _s_a: Dictionary = _fresh_state(10)
	_s_a["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_s_a["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_BREAD] = 0 # 只减粮
	_s_a["actors"][C.ACTOR_KRISTALA_HH]["cash"] = 3000
	_s_a["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_s_a["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 2
	_s_a["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12000
	EconomyStage2MarketUtils.publish_closing_quotes(_s_a, 9)
	var _res_no_food: Dictionary = P1B.create_caravan_trip_and_load(_s_a, C.ACTOR_DELA_CARRIER, 10, {"dest_loc": C.LOC_KRISTALA, "goods_uid": C.GOODS_LINEN})

	var _s_b: Dictionary = _fresh_state(10)
	_s_b["actors"][C.ACTOR_DELA_CARRIER]["cash"] = 20 # 只减本金
	EconomyStage2MarketUtils.publish_closing_quotes(_s_b, 9)
	var _res_no_cash: Dictionary = P1B.evaluate_caravan_trip(_s_b, C.ACTOR_DELA_CARRIER, 10)

	var _s_c: Dictionary = _fresh_state(10)
	_s_c["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_s_c["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_s_c["actors"][C.ACTOR_TELEN_HH]["stock"][C.GOODS_LINEN] = 0
	_s_c["actors"][C.ACTOR_KRISTALA_HH]["cash"] = 3000
	_s_c["actors"][C.ACTOR_TELEN_HH]["cash"] = 3000
	_s_c["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 2
	_s_c["nodes"][C.LOC_TELEN]["deferred_need"][C.GOODS_LINEN] = 2
	_s_c["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_LINEN] = 8800
	_s_c["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12000
	_s_c["nodes"][C.LOC_TELEN]["price_bp"][C.GOODS_LINEN] = 12000
	EconomyStage2MarketUtils.publish_closing_quotes(_s_c, 9)
	var _short_eval: Dictionary = P1B.evaluate_caravan_trip(_s_c, C.ACTOR_DELA_CARRIER, 10, {"dest_loc": C.LOC_KRISTALA, "goods_uid": C.GOODS_LINEN})
	var _long_eval: Dictionary = P1B.evaluate_caravan_trip(_s_c, C.ACTOR_DELA_CARRIER, 10, {"dest_loc": C.LOC_TELEN, "goods_uid": C.GOODS_LINEN})
	_check("1C-3 商队 3 组对照：只减粮阻断 / 只减本金停运 / 只改远路提高行粮需求",
		not bool(_res_no_food["ok"]) and str(_res_no_food["reason"]) == "insufficient_food_or_cash" \
		and not bool(_res_no_cash["should_depart"]) and str(_res_no_cash["reason"]) == "insufficient_wage_cash" \
		and bool(_short_eval["should_depart"]) and bool(_long_eval["should_depart"]) \
		and float(_long_eval["required_food_points"]) > float(_short_eval["required_food_points"]),
		"nf=%s nc=%s s=%s l=%s" % [str(_res_no_food.get("reason", "")), str(_res_no_cash.get("reason", "")), str(_short_eval.get("required_food_points", -1)), str(_long_eval)])

	# 村民本人自运（driver_wage = 0 -> 不产生额外工资支出）
	var _s_v: Dictionary = _fresh_state(10)
	var _sv: Dictionary = P1B.get_1b_readonly(_s_v)["subvillages"]["MWVillage0012"]
	var _dw0: int = int(_sv["driver_hh"]["total_wages_received"])
	var _vd: Dictionary = P1B.create_subvillage_delegation(_s_v, "MWVillage0012", 10, {"driver_wage": 0, "pre_provisioned_food_points": 15.0})
	var _vt: Dictionary = {"uid": str(_vd["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, "food_stock_value": 15.0, "team": [], P1B.TEAM_SUBVILLAGE_DEL_KEY: str(_vd["delegation_id"]), P1B.TEAM_SUBVILLAGE_LOC_KEY: "MWVillage0012"}
	P1B.on_subvillage_arrive_dest(C.LOC_KRISTALA, _vt, _s_v, {"day": 12})
	P1B.on_subvillage_return_home("MWVillage0012", _vt, _s_v, {"day": 14, "surviving_nop": 5})
	_check("1C-3 村民本人自运（driver_wage=0）不产生额外工资且全图守恒",
		bool(_vd["ok"]) and int(_sv["driver_hh"]["total_wages_received"]) == _dw0 \
		and bool(EconomyMarketBgUtils.verify_invariants(_s_v)["ok"]))

	# 全部 TEAM_ROLE_ENUM + minor_hero_0012 修女豁免清单核对
	var _pol: Array = P1B.get_npc_role_supply_policy()
	var _roles_seen: Dictionary = {}
	var _has_nun: bool = false
	for _item in _pol:
		_roles_seen[str(_item["role"])] = true
		if str(_item["sub_type"]) == "minor_hero_0012_nun":
			_has_nun = true
	var _all_roles_ok: bool = true
	for _rname: String in MWTeamConstants.TEAM_ROLE_ENUM.keys():
		if not _roles_seen.has(_rname):
			_all_roles_ok = false
	_check("1C-3 全量 TEAM_ROLE_ENUM（6类）与修女 minor_hero_0012 均已明确登记供养源或豁免理由",
		_all_roles_ok and _has_nun and _pol.size() >= 8, str(_roles_seen.keys()))
