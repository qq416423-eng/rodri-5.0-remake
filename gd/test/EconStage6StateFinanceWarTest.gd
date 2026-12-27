# 经营支柱 第六阶段完整验收测试：国家财政、战争动员、商业压力、战后恢复、六类收尾与 UI/存档实测
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconStage6StateFinanceWarTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const S6 = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const BOUNTY_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")

var _pass_count: int = 0
var _fail_count: int = 0


func _check(_label: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass_count += 1
		print("  PASS ", _label)
	else:
		_fail_count += 1
		print("  FAIL ", _label, " :: ", _detail)


func _reset_world(_day: int = 10, _money: int = 50000) -> Dictionary:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _hero: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero["name"] = "第六阶段测试"
	WSData.init_player(_hero)
	WSData.system_counter = float(_day)
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.player_data["money"] = _money
	WSData.player_data["team"] = []
	WSData.economy_data = {}
	var _st: Dictionary = EconomyMarketBgUtils.reset_state(_day - 1)
	EconomyMarketBgUtils.step_days(_st, 1)
	return _st


func _collect_labels(_root: Node) -> Array:
	var _out: Array = []
	for _child in _root.get_children():
		if _child is Label and not (_child as Label).text.is_empty():
			_out.append((_child as Label).text)
		_out.append_array(_collect_labels(_child))
	return _out


func _ready() -> void:
	print("=== EconStage6StateFinanceWarTest START ===")
	_test_1_daily_fiscal_anti_minting_and_remit()
	_test_2_treasury_2100_renewal_and_battle_deficit()
	_test_3_war_cashflow_150k_schedules_and_six_actions()
	_test_4_six_org_modes_and_civilian_requisition()
	_test_5_trade_pressure_blockade_isolation_and_transit_pact()
	_test_6_six_scenario_comparison_recovery_and_legacy_endings()
	await _test_7_bounty_board_ui_save_roundtrip_and_kill_switch()
	_test_8_same_start_six_scenarios_and_cross_stage_contrast()
	_test_live_bids_and_credit()
	print("ECON_STAGE6_STATE_FINANCE_WAR_TEST pass=%d fail=%d" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


# ------------------------------------------------------------------ 1. 日常财政、防改税率造钱、城库上解不重计税
func _test_1_daily_fiscal_anti_minting_and_remit() -> void:
	var _st: Dictionary = _reset_world(10, 20000)

	# 1.1 拒绝无资金来源凭空建城库
	var _no_src := S6.register_polity_fiscal(_st, {"polity_id": "bad_city", "initial_cash": 1000})
	_check("无资金来源立城库被拒（禁凭空造钱）", not bool(_no_src["ok"]) and str(_no_src["reason"]) == "missing_cash_source_no_money_printing")

	# 1.2 合法立城库与国库（资金来自真实主体，全部字段齐备）
	var _city := S6.register_polity_fiscal(_st, {
		"polity_id": "city_dela", "name": "德拉城库", "collection_point": C.LOC_DELA,
		"tax_rate": 0.20, "initial_cash": 500, "fund_source_actor": "player", "committed_spend": 100,
	})
	var _crown := S6.register_polity_fiscal(_st, {
		"polity_id": "crown_north", "name": "王室国库", "collection_point": C.LOC_DELA,
		"tax_rate": 0.15, "initial_cash": 1000, "fund_source_actor": "player",
	})
	_check("政权台账字段完整且可动用余额=城库-已承诺(400)",
		bool(_city["ok"]) and bool(_crown["ok"])
		and int(_city["polity"]["available_cash"]) == 400
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

	# 1.3 未到期订单不可用于发饷
	var _unsettled := S6.assess_and_collect_trade_tax(_st, "city_dela", {
		"taxpayer_id": C.ACTOR_BLUE_BANNER, "turnover": 1000, "cost": 600, "is_settled_cash": false,
	})
	_check("未到期订单/在途货款实收税为0且不可用于发饷",
		int(_unsettled["turnover"]) == 1000 and int(_unsettled["profit"]) == 400
		and int(_unsettled["tax_due"]) == 80 and int(_unsettled["tax_collected"]) == 0
		and not bool(_unsettled["spendable_for_wages"]))

	# 1.4 区分营业额/利润/应税额/应收/实收；把税率拉到 80% 仍严格受纳税人真实现金封顶，绝不造钱
	var _bb_cash_before: int = int(_st["actors"][C.ACTOR_BLUE_BANNER]["cash"])
	var _high_tax := S6.assess_and_collect_trade_tax(_st, "city_dela", {
		"taxpayer_id": C.ACTOR_BLUE_BANNER, "turnover": 50000, "cost": 10000,
		"override_tax_rate": 0.80, "is_settled_cash": true,
	})
	_check("调高税率受真实现金封顶、绝不凭空造钱且三账守恒",
		int(_high_tax["minted_money"]) == 0 and bool(_high_tax["capped_by_real_cash"])
		and int(_high_tax["tax_collected"]) == _bb_cash_before
		and int(_st["actors"][C.ACTOR_BLUE_BANNER]["cash"]) == 0
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_high_tax))

	# 1.5 城库上解国库是一笔转移，绝不计为国库新增税收
	var _remit := S6.remit_city_to_national_treasury(_st, "city_dela", "crown_north", 200)
	_check("城库上解国库记为转移而不计新增税，且三账守恒",
		bool(_remit["ok"]) and not bool(_remit["remit_counted_as_new_tax"])
		and int(_remit["national_cash_after"]) == 1200
		and int(_remit["national_total_tax_collected"]) == 0
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

	# 1.6 支出优先顺序：先核对军饷/口粮/守备/工程维护/已签合同，忽略未到期订单与在途货款
	var _bud := S6.evaluate_budget_and_pay_priority(_st, "crown_north", {
		"military_wages": 500, "rations": 300, "garrison_upkeep": 200,
		"project_upkeep": 150, "signed_contracts": 200, # 合计 1,350 > 1,200
		"unmatured_orders": 5000, "in_transit_receivables": 5000,
	})
	_check("先扣五项硬性开支且未到期/在途不入可用资金，赤字时禁扩军",
		not bool(_bud["unmatured_used_for_wages"]) and int(_bud["surplus_or_deficit"]) == -150
		and not bool(_bud["can_recruit_more"]) and str(_bud["recommended_action"]) == "must_borrow_cut_or_truce")


# ------------------------------------------------------------------ 2. 00B 城库 2,100 续期算例 + 胜仗不自动填赤字
func _test_2_treasury_2100_renewal_and_battle_deficit() -> void:
	var _st: Dictionary = _reset_world(10, 20000)

	# 城库 2,100，签约 1,728，预留三期 300，余 72；续期报价 120：新实收 60 足够（余 12），新实收 30 缺 18；未付抚恤/口粮另扣
	var _ok60 := S6.run_treasury_renewal_case(2100, 1728, 300, 120, 60, 0, 0)
	var _short30 := S6.run_treasury_renewal_case(2100, 1728, 300, 120, 30, 0, 0)
	var _with_indem := S6.run_treasury_renewal_case(2100, 1728, 300, 120, 60, 20, 10)
	_check("00B 城库 2,100 续期算例精确：余72；新收60够(余12)；新收30缺18；另扣抚恤20+口粮10后缺18",
		int(_ok60["remaining_after_sign_and_reserve"]) == 72 and bool(_ok60["can_renew"]) and int(_ok60["remaining_after_renewal"]) == 12
		and not bool(_short30["can_renew"]) and int(_short30["deficit"]) == 18
		and not bool(_with_indem["can_renew"]) and int(_with_indem["deficit"]) == 18)

	# 战斗胜利绝不自动填平财政赤字
	S6.register_polity_fiscal(_st, {
		"polity_id": "war_lord", "initial_cash": 400, "fund_source_actor": "player", "unpaid_wages": 500,
	})
	var _win := S6.resolve_battle_outcome_on_budget(_st, "war_lord", true, 120, 80)
	_check("战斗胜利绝不自动填平赤字，伤亡抚恤与口粮继续计入真实欠账",
		bool(_win["won_battle"]) and not bool(_win["victory_auto_filled_deficit"])
		and int(_win["treasury_after"]) == 400 and int(_win["net_fiscal_position"]) == -300)


# ------------------------------------------------------------------ 3. 战前/战中/战后 15 万现金流排期 + 六大动作
func _test_3_war_cashflow_150k_schedules_and_six_actions() -> void:
	var _st: Dictionary = _reset_world(10, 50000)

	var _cf_collect := S6.simulate_war_cashflow_periods(150000, 25000, 75000, 4, "collect_first", {"inventory_value": 60000, "promised_aid": 40000})
	var _cf_pay := S6.simulate_war_cashflow_periods(150000, 25000, 75000, 4, "pay_first", {"inventory_value": 60000, "promised_aid": 40000})
	var _rc: Array = _cf_collect["rows"]
	var _rp: Array = _cf_pay["rows"]
	_check("先收后付三期末余 10万/5万/0、第四期缺 5万；库存/胜仗/承诺援款不可先花且富有不触灾",
		int(_rc[0]["cash_end"]) == 100000 and int(_rc[1]["cash_end"]) == 50000 and int(_rc[2]["cash_end"]) == 0
		and int(_cf_collect["first_deficit_period"]) == 4 and int(_cf_collect["first_deficit_amount"]) == 50000
		and not bool(_cf_collect["inventory_spendable"]) and not bool(_cf_collect["victory_spendable"])
		and not bool(_cf_collect["promised_aid_spendable"]) and not bool(_cf_collect["wealth_triggers_disaster"]))
	_check("先付后收第三次付款前仅 5万、当场缺 2.5万",
		int(_rp[2]["cash_before_pay"]) == 50000 and int(_cf_pay["first_deficit_period"]) == 3 and int(_cf_pay["first_deficit_amount"]) == 25000)

	# 六大应对动作全部真金白银且守恒
	S6.register_polity_fiscal(_st, {
		"polity_id": "front_state", "initial_cash": 500, "fund_source_actor": "player", "unpaid_wages": 200,
	})
	var _a1 := S6.execute_war_finance_action(_st, "front_state", "sell_inventory_early", {"buyer_id": "player", "sale_price": 300})
	var _a2 := S6.execute_war_finance_action(_st, "front_state", "ally_merchant_advance", {"lender_id": "player", "amount": 400})
	var _a3 := S6.execute_war_finance_action(_st, "front_state", "shorten_frontline", {"old_payable": 75000, "cut_amount": 30000})
	var _a4 := S6.execute_war_finance_action(_st, "front_state", "negotiate_truce", {"both_sides_agreed": true, "trade_route_restored": true})
	var _a5 := S6.execute_war_finance_action(_st, "front_state", "handover_withdraw_corps", {"corps_wallet_id": "mercs_home"})
	var _a6 := S6.execute_war_finance_action(_st, "front_state", "postwar_repay_debt", {"amount": 400})
	_check("战前/战中/战后六大动作全通（提前卖货/盟商垫款/缩线/停战/交接撤团/战后还债）且守恒",
		bool(_a1["ok"]) and bool(_a2["ok"]) and int(_a3["new_payable"]) == 45000
		and bool(_a4["truce_has_long_term_value"]) and bool(_a5["clean_handover"]) and int(_a5["arrears_paid"]) == 200
		and int(_a6["repaid"]) == 400 and int(_a6["remaining_war_debt"]) == 0
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))


# ------------------------------------------------------------------ 4. 六种组织方式同路对照 + 民用车马征用退出民用档期
func _test_4_six_org_modes_and_civilian_requisition() -> void:
	var _st: Dictionary = _reset_world(10, 20000)

	var _six := S6.evaluate_six_org_modes_same_route({"starting_cash": 2000, "deadline_days": 10, "route_days": 3, "horses_on_hand": 60, "peace_periods": 4})
	var _m: Dictionary = _six["modes"]
	_check("六种组织方式共用规则可混用，全部六组对照实验成立且未到场队不参战",
		bool(_six["shared_rules"]) and bool(_six["composable_not_hardcoded_factions"]) and not bool(_six["late_arriving_force_can_fight"])
		and not bool(_m["commercial_republic"]["can_renew_full_force"])
		and bool(_m["citizen_levy"]["output_dropped"]) and int(_m["citizen_levy"]["post_cycle_real_output"]) == 65
		and bool(_m["feudal_league"]["home_emergency_can_withdraw"]) and bool(_m["feudal_league"]["handover_required_before_leaving"])
		and int(_m["steppe_horde"]["remount_cut_max_riders"]) == 30
		and bool(_m["standing_army"]["crowds_out_other_spending"]) and int(_m["standing_army"]["peace_fixed_wage_drag"]) == 1920
		and bool(_m["city_state_league"]["single_force_not_cloned"]) and str(_m["city_state_league"]["priority_city"]) == "city_a")

	# 战时征用民用车马同步退出民用档期，战后归还才恢复
	var _req := S6.requisition_civilian_transport(_st, "cart_light_01", "front_state", 10)
	var _civ_during: bool = S6.is_unit_available_for_civilian_schedule(_st, "cart_light_01")
	var _rel := S6.release_requisitioned_transport(_st, "cart_light_01")
	var _civ_after: bool = S6.is_unit_available_for_civilian_schedule(_st, "cart_light_01")
	_check("征用民用车马同步退出民用档期，释放后恢复",
		bool(_req["ok"]) and not _civ_during and bool(_rel["ok"]) and _civ_after)


# ------------------------------------------------------------------ 5. 商业压力（局部生效/不扣敌库/改道替代/限期通商到期恢复）
func _test_5_trade_pressure_blockade_isolation_and_transit_pact() -> void:
	var _st: Dictionary = _reset_world(10, 20000)

	# 德拉口岸封锁亚麻布（第 10–25 天）
	S6.enact_trade_restriction(_st, {
		"type": "blockade", "enforcer_id": "duke_dela", "control_location": C.LOC_DELA,
		"goods_uids": [C.GOODS_LINEN], "start_day": 10, "end_day": 25,
	})
	# 无关路线（不经过德拉）绝对不受影响
	var _unrelated := S6.evaluate_trade_route_under_pressure(_st, {
		"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_WING_VILLAGE], "goods_uid": C.GOODS_LINEN, "day": 12,
	})
	# 经过德拉但无绕路无替代 → 被拦且绝不直接扣对方国库
	var _blocked := S6.evaluate_trade_route_under_pressure(_st, {
		"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 12,
	})
	# 第三方改道 / 当地替代生产均可行
	var _reroute := S6.evaluate_trade_route_under_pressure(_st, {
		"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 12,
		"has_alternative_route": true, "alt_detour_cost": 35,
	})
	var _local_sub := S6.evaluate_trade_route_under_pressure(_st, {
		"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 12,
		"has_local_substitute": true,
	})
	_check("封锁只影响经过控制点交易：无关城市不受影响、不直接扣敌库、支持改道与当地替代",
		not bool(_unrelated["affected"]) and bool(_unrelated["delivered"])
		and bool(_blocked["blocked"]) and not bool(_blocked["delivered"]) and int(_blocked["direct_enemy_treasury_deduct"]) == 0
		and str(_reroute["resolution"]) == "third_party_reroute" and int(_reroute["extra_cost"]) == 35 and bool(_reroute["delivered"])
		and str(_local_sub["resolution"]) == "local_substitute_production" and bool(_local_sub["delivered"]))

	# 限期通商协议：禁止花钱强改全国外交、须有权当事方同意；生效期内放行，到期恢复原规则
	var _nat_reject := S6.sign_limited_transit_pact(_st, {"authorized_party_agreed": true, "force_national_diplomacy": true})
	var _no_auth := S6.sign_limited_transit_pact(_st, {"authorized_party_agreed": false})
	var _pact := S6.sign_limited_transit_pact(_st, {
		"authorized_party_agreed": true, "payer_id": "player", "payee_id": "duke_dela",
		"route_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "advance_cash": 150, "start_day": 10, "end_day": 15,
	})
	var _during_pact := S6.evaluate_trade_route_under_pressure(_st, {
		"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 14,
	})
	S6.on_daily_tick(_st, 16) # 协议第 15 天到期
	var _after_pact := S6.evaluate_trade_route_under_pressure(_st, {
		"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 16,
	})
	_check("限期通商禁买全国外交、须有权方同意、期内免拦、到期自动恢复原封锁且守恒",
		not bool(_nat_reject["ok"]) and str(_nat_reject["reason"]) == "cannot_buy_national_diplomacy"
		and not bool(_no_auth["ok"]) and bool(_pact["ok"])
		and bool(_during_pact["delivered"]) and not bool(_during_pact["blocked"])
		and bool(_after_pact["blocked"]) and not bool(_after_pact["delivered"])
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))


# ------------------------------------------------------------------ 6. 战后恢复、不参战商路影响与六类世界事实收尾
func _test_6_six_scenario_comparison_recovery_and_legacy_endings() -> void:
	var _st: Dictionary = _reset_world(10, 20000)

	# 战后恢复：归还民用车、按真金修路、列明欠薪与期限、某地繁荣不强制他地衰落
	S6.register_polity_fiscal(_st, {
		"polity_id": "south_city", "initial_cash": 800, "fund_source_actor": "player", "unpaid_wages": 150,
	})
	S6.requisition_civilian_transport(_st, "cart_s_1", "south_city", 10)
	var _rec := S6.run_postwar_recovery(_st, "south_city", {"road_repair_cost": 200, "arrear_deadline_day": 30})
	_check("战后恢复列明欠薪期限、归还民用车、真金修路、某地繁荣不强制他地衰落且守恒",
		int(_rec["arrears_due"]) == 150 and int(_rec["arrear_deadline_day"]) == 30
		and int(_rec["returned_civilian_units"]) == 1 and bool(_rec["road_repaired"])
		and not bool(_rec["prosperity_forces_other_decline"])
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

	# 不参战靠供货或停资改变远征能走到哪里；富国仍有运力上限、穷国仍有四条出路
	var _sup := S6.evaluate_non_combat_trade_impact_on_expedition({"base_supply_days": 10, "player_supplied_days": 12, "transport_cap_days": 18})
	var _cut := S6.evaluate_non_combat_trade_impact_on_expedition({"base_supply_days": 10, "player_supplied_days": 12, "player_refused_renewal": true, "transport_cap_days": 18})
	_check("不参战贸易/停资改变远征距离（18天 vs 10天），富国受运力上限且穷国有四条出路",
		not bool(_sup["player_fought_in_battle"]) and int(_sup["effective_reach_days"]) == 18 and bool(_sup["supply_cap_still_applies_to_rich"])
		and int(_cut["effective_reach_days"]) == 10 and (_cut["poor_polity_escape_options"] as Array).size() == 4)

	# 六种世界事实收尾（无成就条、同档可换目标继续生活）
	var _end := S6.evaluate_world_legacy_endings({
		"route_runs_without_player_advance": true, "unfamiliar_caravans_use_route": true,
		"requires_fief": false, "independent_apprentice_trained": true, "apprentice_goods_sold_in_other_city": true,
		"former_starved_village_buys_grain": true,
		"voluntary_transit_pact_honored": true, "caravan_actually_passed": true, "guarantee_released": true,
		"player_fought": false, "supply_or_refusal_changed_expedition": true,
		"relief_completed": true, "wages_cleared": true, "survivors_returned": true, "next_employer_willing": true,
	})
	_check("六类世界事实收尾全部可验证，无强制成就条且同档可继续生活",
		int(_end["achieved_count"]) == 6 and not bool(_end["uses_mandatory_achievement_bar"])
		and bool(_end["can_switch_goal_and_continue_living"]))


# ------------------------------------------------------------------ 7. 布告栏 UI、完整存读档压实(<25KB)与停用开关
func _test_7_bounty_board_ui_save_roundtrip_and_kill_switch() -> void:
	var _st: Dictionary = _reset_world(15, 20000)
	S6.register_polity_fiscal(_st, {"polity_id": "dela_council", "name": "德拉议会", "initial_cash": 600, "fund_source_actor": "player"})
	S6.enact_trade_restriction(_st, {"type": "tariff", "control_location": C.LOC_DELA, "start_day": 15, "end_day": 30})
	S6.sign_limited_transit_pact(_st, {"authorized_party_agreed": true, "payer_id": "player", "payee_id": "dela_council", "route_location": C.LOC_DELA, "advance_cash": 100, "start_day": 15, "end_day": 25})

	var _board = BOUNTY_SCENE.instantiate()
	add_child(_board)
	_board.init(C.LOC_DELA)
	_board.press_tab("partner")
	await get_tree().process_frame
	var _joined: String = " | ".join(_collect_labels(_board))
	_check("布告栏合伙页展示第六阶段「财政与通商」卡（不增顶层页签）",
		_joined.contains("财政与通商") and _joined.contains("德拉议会") and _joined.contains("限期通商"), _joined)
	_board.queue_free()
	await get_tree().process_frame

	EconomyMarketBgUtils.compact_state_for_save(_st, 15)
	var _bytes: int = JSON.stringify(_st).to_utf8_buffer().size()
	var _payload: Dictionary = {
		"system_counter": WSData.system_counter,
		"player_data": WSData.player_data.duplicate(true),
		"economy_data": WSData.economy_data.duplicate(true),
	}
	var _loaded: Dictionary = bytes_to_var(var_to_bytes(_payload))
	WSData.clear_data()
	WSData.load_save_data(_loaded)
	var _st_after: Dictionary = EconomyMarketBgUtils.get_state()
	var _s6_after: Dictionary = S6.get_stage6_readonly(_st_after)
	_check("完整存读档后政权财政与通商协议无损保留、体积<25KB且守恒",
		_s6_after.get("polities", {}).has("dela_council")
		and int(_s6_after["polities"]["dela_council"]["treasury_cash"]) == 700
		and _bytes < 25600 and bool(EconomyMarketBgUtils.verify_invariants(_st_after)["ok"]),
		"bytes=%d" % _bytes)

	S6.set_enabled(_st_after, false)
	var _blk := S6.register_polity_fiscal(_st_after, {"polity_id": "blocked_pol", "initial_cash": 0})
	_check("停用第六阶段开关后阻新政权立账，既有系统不受影响", not bool(_blk["ok"]) and str(_blk["reason"]) == "stage6_disabled")


# ------------------------------------------------------------------ 8. 00B 同开局六局对照（和平/常备军/商业雇军/断路/替代路线/停战恢复）与跨阶段「不介入 vs 介入」
func _test_8_same_start_six_scenarios_and_cross_stage_contrast() -> void:
	# 8.1 同开局六局对照：比较两地实收、在场兵力、民间到货、欠款与恢复时间
	# 局A 和平：两地正常通商，零军债，民间到货
	var _st_peace: Dictionary = _reset_world(10, 20000)
	S6.register_polity_fiscal(_st_peace, {"polity_id": "dela_p", "initial_cash": 1000, "fund_source_actor": "player"})
	S6.register_polity_fiscal(_st_peace, {"polity_id": "other_p", "initial_cash": 1000, "fund_source_actor": "player"})
	var _p_tax := S6.assess_and_collect_trade_tax(_st_peace, "dela_p", {"taxpayer_id": C.ACTOR_BLUE_BANNER, "turnover": 400, "cost": 200})
	var _p_net: int = int(S6.get_stage6_readonly(_st_peace)["polities"]["dela_p"]["treasury_cash"])

	# 局B 常备军动员 vs 局C 商业雇军：同样起薪 2,000 下到场与成本可对比，且战争并不自动比和平赚钱
	var _six := S6.evaluate_six_org_modes_same_route({"starting_cash": 2000, "deadline_days": 10, "peace_periods": 2})
	var _st_war: Dictionary = _reset_world(10, 20000)
	S6.register_polity_fiscal(_st_war, {"polity_id": "dela_w", "initial_cash": 1000, "fund_source_actor": "player", "unpaid_wages": 300})
	var _w_after := S6.resolve_battle_outcome_on_budget(_st_war, "dela_w", true, 120, 80)

	# 局D 断路 vs 局E 替代路线 vs 局F 停战恢复：断一路绝不令无关城同步崩溃
	var _st_blk: Dictionary = _reset_world(10, 20000)
	S6.register_polity_fiscal(_st_blk, {"polity_id": "dela_b", "initial_cash": 1000, "fund_source_actor": "player"})
	S6.enact_trade_restriction(_st_blk, {"type": "blockade", "control_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "start_day": 10, "end_day": 20})
	var _d_hit := S6.evaluate_trade_route_under_pressure(_st_blk, {"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 12})
	var _d_other := S6.evaluate_trade_route_under_pressure(_st_blk, {"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_WING_VILLAGE], "goods_uid": C.GOODS_LINEN, "day": 12})
	var _e_alt := S6.evaluate_trade_route_under_pressure(_st_blk, {"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 12, "has_alternative_route": true, "alt_detour_cost": 30})
	var _f_truce := S6.execute_war_finance_action(_st_blk, "dela_b", "negotiate_truce", {"both_sides_agreed": true, "trade_route_restored": true})

	_check("同开局六局对照：和平净账高于胜仗赤字（战争不必然更赚），断路不致他地同崩，替代路线与停战恢复成立",
		int(_p_tax["tax_collected"]) > 0 and _p_net > int(_w_after["net_fiscal_position"])
		and int(_six["modes"]["standing_army"]["arrival_days"]) < int(_six["modes"]["commercial_republic"]["arrival_days"])
		and not bool(_d_hit["delivered"]) and bool(_d_other["delivered"])
		and bool(_e_alt["delivered"]) and bool(_f_truce["truce_has_long_term_value"]))

	# 8.2 跨阶段「玩家什么也不做 vs 玩家主动介入」因果对照（谁少了一件货、谁多了一笔钱、谁下次改变决定）
	var _st_idle: Dictionary = _reset_world(10, 20000)
	S6.register_polity_fiscal(_st_idle, {"polity_id": "dela_ctrl", "initial_cash": 500, "fund_source_actor": "player"})
	S6.enact_trade_restriction(_st_idle, {"type": "blockade", "control_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "start_day": 10, "end_day": 20})
	var _idle_res := S6.evaluate_trade_route_under_pressure(_st_idle, {"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 12})
	var _idle_cash: int = int(S6.get_stage6_readonly(_st_idle)["polities"]["dela_ctrl"]["treasury_cash"])

	var _st_act: Dictionary = _reset_world(10, 20000)
	S6.register_polity_fiscal(_st_act, {"polity_id": "dela_ctrl", "initial_cash": 500, "fund_source_actor": "player"})
	S6.enact_trade_restriction(_st_act, {"type": "blockade", "control_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "start_day": 10, "end_day": 20})
	S6.sign_limited_transit_pact(_st_act, {
		"authorized_party_agreed": true, "payer_id": "player", "payee_id": "dela_ctrl",
		"route_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "advance_cash": 120, "start_day": 10, "end_day": 18,
	})
	var _act_res := S6.evaluate_trade_route_under_pressure(_st_act, {"route_locations": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA], "goods_uid": C.GOODS_LINEN, "day": 12})
	var _act_cash: int = int(S6.get_stage6_readonly(_st_act)["polities"]["dela_ctrl"]["treasury_cash"])
	_check("同开局因果对照：不介入商队被拦(城库500)，介入签限期通商后城库+120(620)且商队通过并守恒",
		not bool(_idle_res["delivered"]) and _idle_cash == 500
		and bool(_act_res["delivered"]) and _act_cash == 620
		and bool(EconomyMarketBgUtils.verify_invariants(_st_act)["ok"]))


func _test_live_bids_and_credit() -> void:
	var state := _reset_world(21, 20000)
	var dela := S6.ensure_city_treasury(state, C.LOC_DELA)
	dela.tax_rate = 0.25
	S6.collect_settled_market_levy(state, C.LOC_DELA, C.ACTOR_DELA_CARRIER, 200, 21)
	_check("实际成交入城库", dela.treasury_cash == 10 and dela.total_tax_collected == 10)
	var advance := S6.execute_war_finance_action(state, dela.polity_id, "ally_merchant_advance",
		{"lender_id": "player", "amount": 200, "live_terms": true})
	var early := S6.execute_war_finance_action(state, dela.polity_id, "postwar_repay_debt")
	_check("当日垫款不能当日收回", advance.ok and early.reason == "not_due")
	var locs := [C.LOC_DELA, C.LOC_KRISTALA]
	var factions := [WSCountryData.COUNTRY_NAME_ENUM.LUCIANA, WSCountryData.COUNTRY_NAME_ENUM.EDRAS]
	for i in range(locs.size()):
		var city := S6.ensure_city_treasury(state, locs[i])
		var stake := 450 if i == 0 else 350
		S6._deduct_cash(state, "player", stake)
		S6._credit_cash(state, city.polity_id, stake)
		var household: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[locs[i]]]
		# Test fixture only. Redistribute existing bread between households to make both bids eligible.
		var farmer: Dictionary = state.actors[C.ACTOR_ALTALIS_HH]
		var transfer := clampi(3 - int(household.stock[C.GOODS_BREAD]), 0, int(farmer.stock[C.GOODS_BREAD]))
		EconomyMarketBgUtils._move_stock(farmer, household, C.GOODS_BREAD, transfer)
	var fronts := {C.LOC_DELA: factions[0], C.LOC_KRISTALA: factions[1]}
	S6._run_frontier_finance(state, 21, fronts)
	var fiscal := S6.get_stage6_readonly(state)
	var contract: Dictionary = EconomyStage4MercenaryUtils.get_stage4_readonly(state).get("missions", {}).get(fiscal.get("field_mission", ""), {})
	_check("两座前线城市可竞价，国库资金支付胜出合同", not contract.is_empty() and contract.target_loc == C.LOC_DELA
		and fiscal.polities["army_" + factions[1]].field_status.contains("另一城"), str(fiscal))
	S6._run_frontier_finance(state, 22, {})
	_check("议和撤除实际关税管制并结清军约", fiscal.active_frontiers.is_empty()
		and fiscal.restrictions.is_empty() and contract.get("indemnity_settled", false)
		and EconomyMarketBgUtils.verify_invariants(state).ok)
