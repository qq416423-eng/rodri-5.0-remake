# 经营支柱 第五阶段完整验收测试：十二条产业、七项地方工程、四户拼棚与第二个集日、资金交接与 UI 实测
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconStage5IndustryProjectsTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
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


func _reset_world(_day: int = 10, _money: int = 30000) -> Dictionary:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _hero: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero["name"] = "第五阶段测试"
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
	print("=== EconStage5IndustryProjectsTest START ===")
	_test_1_shared_production_pipeline_and_worker_exclusivity()
	_test_2_all_12_industries_playable_decisions()
	_test_3_all_7_projects_and_bridge_economics_table()
	_test_4_four_stalls_canopy_chain_and_second_market_day()
	_test_5_self_sustaining_village_without_being_lord()
	_test_6_loans_wealth_liquidity_handover_and_legacy_migration()
	await _test_7_bounty_board_ui_save_roundtrip_and_kill_switch()
	print("ECON_STAGE5_INDUSTRY_PROJECTS_TEST pass=%d fail=%d" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


# ------------------------------------------------------------------ 1. 共用生产流程、同人互斥与停工不毁货
func _test_1_shared_production_pipeline_and_worker_exclusivity() -> void:
	var _st: Dictionary = _reset_world(10, 5000)

	# 1.1 积压且无付得起订单 → 拒绝开工并给出明确理由
	var _over: Dictionary = S5.start_production_order(_st, {
		"industry": "textile", "owner_id": C.ACTOR_LIGHT_VILLAGE, "worker_id": "w_1",
		"has_affordable_order": false, "current_output_stock": 12, "stock_cap": 10,
	})
	_check("积压且无订单时拒开工并报 overstocked", not bool(_over["ok"]) and str(_over["reason"]) == "overstocked")

	# 1.2 正常开工：锁定真实亚麻布、托管工钱、占用人手；同一人不可同时接第二份工（押车/值班/教学互斥）
	var _lv_linen_before: int = int(_st["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN])
	var _ord1: Dictionary = S5.start_production_order(_st, {
		"industry": "textile", "owner_id": C.ACTOR_LIGHT_VILLAGE, "worker_id": "artisan_alan",
		"has_affordable_order": true, "qty": 1, "wage": 40, "work_days": 1,
	})
	var _busy_try: Dictionary = S5.start_production_order(_st, {
		"industry": "talent", "owner_id": C.ACTOR_LIGHT_VILLAGE, "worker_id": "artisan_alan",
		"has_affordable_order": true, "qty": 1, "wage": 20,
	})
	_check("正常开工锁料锁人手且守恒，同一人不可同时押车/值班/教学",
		bool(_ord1["ok"]) and int(_st["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN]) == _lv_linen_before - 1
		and not bool(_busy_try["ok"]) and str(_busy_try["reason"]) == "worker_busy"
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_busy_try))

	# 1.3 停工/取消绝不销毁货，原料与未付工钱原路退回
	var _oid1: String = str(_ord1["order"]["id"])
	var _paused: Dictionary = S5.pause_or_cancel_production_order(_st, _oid1, false)
	var _canc: Dictionary = S5.pause_or_cancel_production_order(_st, _oid1, true)
	_check("停工与取消绝不销毁货，原料退回原主且工钱全退并守恒",
		bool(_paused["ok"]) and not bool(_paused["goods_destroyed"])
		and bool(_canc["ok"]) and int(_canc["refunded_wage"]) == 40
		and int(_st["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN]) == _lv_linen_before
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_canc))

	# 1.4 再次开工并完工：消耗原料、工钱实付工匠、释放人手且全程三账守恒
	var _ord2: Dictionary = S5.start_production_order(_st, {
		"industry": "textile", "owner_id": C.ACTOR_LIGHT_VILLAGE, "worker_id": "artisan_alan",
		"has_affordable_order": true, "qty": 1, "wage": 40, "work_days": 1,
	})
	var _comp: Dictionary = S5.complete_production_order(_st, str(_ord2["order"]["id"]), "artisan_alan_wallet")
	_check("完工核销消耗、工钱实付工匠并守恒",
		bool(_comp["ok"]) and int(_comp["wage_paid"]) == 40
		and int(S5.get_stage5_readonly(_st)["escrow_wallets"].get("artisan_alan_wallet", 0)) == 40
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_comp))


# ------------------------------------------------------------------ 2. 十二条产业逐项交付验证
func _test_2_all_12_industries_playable_decisions() -> void:
	var _st: Dictionary = _reset_world(10, 5000)

	var _d1 := S5.execute_industry_decision(_st, "mining_smelting", "smelt_furnace", {"ore_qty": 5, "smelt_qty": 2})
	_check("产业1·矿冶：交给铁匠的金属不可再卖(锁2余3)", bool(_d1["ok"]) and int(_d1["locked_for_smith"]) == 2 and int(_d1["sellable_raw_left"]) == 3)

	var _d2 := S5.execute_industry_decision(_st, "forestry", "urgent_cart_repair", {"timber_avail": 2, "urgent_need": 2, "woodware_need": 2})
	_check("产业2·林木：修车与木器竞同批木料，延期方可换人", bool(_d2["ok"]) and bool(_d2["repaired_cart"]) and bool(_d2["woodware_delayed"]) and bool(_d2["delayed_buyer_can_switch"]))

	var _d3 := S5.execute_industry_decision(_st, "farming", "sell_neighbor", {"grain_reserve": 10, "sell_qty": 6, "seed_qty": 4})
	_check("产业3·农耕：出售挤占储备，下季按实际留种产出", bool(_d3["ok"]) and int(_d3["sold"]) == 6 and int(_d3["seed_planted"]) == 4 and int(_d3["next_season_yield"]) == 12)

	var _d4 := S5.execute_industry_decision(_st, "livestock", "sell_livestock", {"animals": 3, "sell_qty": 1})
	_check("产业4·畜牧：售出役畜后运力下降且同一牲口不两用", bool(_d4["ok"]) and int(_d4["remaining_animals"]) == 2 and int(_d4["cart_capacity_after"]) == 4 and bool(_d4["dual_use_blocked"]))

	var _d5a := S5.execute_industry_decision(_st, "military_supply", "take_urgent_army_order", {"stock": 4, "army_qty": 3, "truce_active": false})
	var _d5b := S5.execute_industry_decision(_st, "military_supply", "take_urgent_army_order", {"stock": 4, "truce_active": true, "signed": false})
	_check("产业5·军需：城库付减民用库存，停战后未签意向消退", int(_d5a["civilian_stock_left"]) == 1 and str(_d5a["payer"]) == "city_treasury" and bool(_d5b["army_intent_faded"]))

	var _d6 := S5.execute_industry_decision(_st, "textile", "make_canopy", {"cloth_qty": 1})
	_check("产业6·纺织：同一匹布只消耗一次，制棚下集无需重买", int(_d6["cloth_consumed"]) == 1 and int(_d6["cloth_left"]) == 0 and bool(_d6["reusable_next_market"]))

	var _d7 := S5.execute_industry_decision(_st, "brewing", "take_deposit_prep", {"deposit": 40, "banquet_cancelled": true, "contract_refund": 10, "brewed_qty": 2})
	_check("产业7·酿造：宴席取消按约退定10留30且存货留待转卖", int(_d7["deposit_refunded"]) == 10 and int(_d7["deposit_kept"]) == 30 and int(_d7["stock_retained_for_resale"]) == 2)

	var _d8 := S5.execute_industry_decision(_st, "luxury", "rent_item", {"pieces": 2, "rent_qty": 1})
	_check("产业8·奢侈品：租期内排除可售库存(剩1可售)", int(_d8["rented_out"]) == 1 and int(_d8["sellable_during_rent"]) == 1)

	var _d9 := S5.execute_industry_decision(_st, "trade_pool", "pool_cart_two_households", {"h1_qty": 1, "h2_qty": 1, "h2_cancelled": true, "unit_freight": 24})
	_check("产业9·贸易：两户拼车撤单重算运费与余位", int(_d9["h1_freight"]) == 24 and int(_d9["h2_freight"]) == 0 and int(_d9["free_slots"]) == 2)

	var _d10a := S5.execute_industry_decision(_st, "talent", "veteran_teach_apprentice", {"master_id": "master_1", "course_finished": false})
	var _d10b := S5.execute_industry_decision(_st, "talent", "veteran_take_job", {"master_id": "master_1"})
	S5.release_worker_task(_st, "master_1")
	var _d10c := S5.execute_industry_decision(_st, "talent", "veteran_teach_apprentice", {"master_id": "master_1", "course_finished": true})
	_check("产业10·人才：带徒占工时不可同时接活，学成可受聘/独立/竞争",
		bool(_d10a["ok"]) and not bool(_d10b["ok"]) and bool(_d10c["apprentice_graduated"]) and (_d10c["post_grad_paths"] as Array).size() == 3)

	var _d11a := S5.execute_industry_decision(_st, "livelihood_medicine", "clinic_sit", {"healer_id": "doc_1", "herb_stock": 1, "herb_needed": 2})
	var _d11b := S5.execute_industry_decision(_st, "livelihood_medicine", "circuit_visit", {"healer_id": "doc_1", "herb_stock": 2, "herb_needed": 2})
	_check("产业11·民生医药：缺药不能完整履约，坐堂与巡诊同日互斥",
		bool(_d11a["ok"]) and not bool(_d11a["full_fulfillment"]) and not bool(_d11b["ok"]) and str(_d11b["reason"]) == "worker_busy")

	var _d12a := S5.execute_industry_decision(_st, "captives_migrants", "ransom_or_release_then_voluntary_hire", {"person_id": "cap_7", "has_housing": true, "has_wage": true, "has_food": true, "voluntary": true})
	var _d12b := S5.execute_industry_decision(_st, "captives_migrants", "ransom_or_release_then_voluntary_hire", {"person_id": "cap_7"})
	_check("产业12·俘虏移民：自愿受聘核对住所工资食物、退出旧供养且身份变更只计一次",
		bool(_d12a["ok"]) and int(_d12a["transition_count"]) == 1 and bool(_d12a["old_upkeep_exited"])
		and not bool(_d12b["ok"]) and str(_d12b["reason"]) == "identity_already_transitioned")


# ------------------------------------------------------------------ 3. 七项工程立项流程 + 桥梁精确收益表
func _test_3_all_7_projects_and_bridge_economics_table() -> void:
	var _st: Dictionary = _reset_world(10, 20000)

	# 3.1 验证全部 7 项工程均走「提瓶颈→低成本试探→施工→真实指标」，且无水路时港口自动选大集市
	var _types: Array = ["bridge", "canal", "wall_tower", "granary_warehouse", "port_or_market", "academy", "temple"]
	var _all_7_ok: bool = true
	var _market_auto_selected: bool = false
	for _pt: String in _types:
		var _pr: Dictionary = S5.propose_local_project(_st, {
			"project_type": _pt, "location_code": C.LOC_DELA, "has_waterway": false,
			"timber_req": 1, "cash_req": 50, "build_days": 2, "sponsors": [{"actor_id": "player", "share_cash": 50}],
		})
		var _pid: String = str(_pr["project"]["id"])
		if _pt == "port_or_market" and str(_pr["project"]["name"]) == "大集市":
			_market_auto_selected = true
		# 未做低成本试探前禁止直接立项施工
		var _skip_trial: Dictionary = S5.commit_project_construction(_st, _pid, C.ACTOR_WING_VILLAGE)
		if bool(_skip_trial["ok"]):
			_all_7_ok = false
		S5.try_project_low_cost_workaround(_st, _pid, true)
		_st["actors"][C.ACTOR_WING_VILLAGE]["stock"][C.GOODS_TIMBER] += 1
		_st["stats"]["produced"][C.GOODS_TIMBER] = int(_st["stats"]["produced"].get(C.GOODS_TIMBER, 0)) + 1
		var _com: Dictionary = S5.commit_project_construction(_st, _pid, C.ACTOR_WING_VILLAGE)
		var _fin: Dictionary = S5.advance_project_construction(_st, _pid, 2, [C.ACTOR_DELA_HH])
		if not bool(_com["ok"]) or str(_fin["status"]) != "operational" or int(_fin["metric_value"]) <= 0:
			_all_7_ok = false
	_check("七项工程均完成低成本试探→实扣建料→完工真实指标，无水路自动选大集市且守恒",
		_all_7_ok and _market_auto_selected and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

	# 3.2 资源不足项目明标 incomplete_insufficient_resources，绝不伪造完工
	var _short_p: Dictionary = S5.propose_local_project(_st, {
		"project_type": "bridge", "timber_req": 999, "cash_req": 50, "sponsors": [{"actor_id": "player", "share_cash": 50}],
	})
	S5.try_project_low_cost_workaround(_st, str(_short_p["project"]["id"]), true)
	var _short_res: Dictionary = S5.commit_project_construction(_st, str(_short_p["project"]["id"]), C.ACTOR_WING_VILLAGE)
	_check("缺木料工程明确标为 incomplete_insufficient_resources",
		not bool(_short_res["ok"]) and str(_short_res["reason"]) == "incomplete_insufficient_resources")

	# 3.3 05 / 00B 桥梁算例四行精确验证（旧路512 / 免费615 / 收费80→535 / 收费100→532）
	var _b_old := S5.evaluate_bridge_economics(false, 0, true, true)
	var _b_free := S5.evaluate_bridge_economics(true, 0, true, true)
	var _b_80 := S5.evaluate_bridge_economics(true, 80, true, true)
	var _b_100 := S5.evaluate_bridge_economics(true, 100, true, true)
	var _b_no_cut := S5.evaluate_bridge_economics(true, 0, false, false)
	_check("桥梁算例四行精确：旧路(272/512)、免费桥(135/615)、收费80(55/535)、收费100(292/532)",
		not bool(_b_old["blue_runs"]) and int(_b_old["blue_profit_or_est"]) == -28 and int(_b_old["player_cart_profit"]) == 272 and int(_b_old["player_with_workshop_profit"]) == 512
		and bool(_b_free["blue_runs"]) and int(_b_free["blue_profit_or_est"]) == 92 and int(_b_free["player_cart_profit"]) == 135 and int(_b_free["player_with_workshop_profit"]) == 615
		and bool(_b_80["blue_runs"]) and int(_b_80["blue_profit_or_est"]) == 12 and int(_b_80["player_cart_profit"]) == 55 and int(_b_80["player_with_workshop_profit"]) == 535
		and not bool(_b_100["blue_runs"]) and int(_b_100["blue_profit_or_est"]) == -8 and int(_b_100["player_cart_profit"]) == 292 and int(_b_100["player_with_workshop_profit"]) == 532,
		"old=%s free=%s t80=%s t100=%s" % [str(_b_old), str(_b_free), str(_b_80), str(_b_100)])
	_check("路费归独立管桥人、记录旧渡口客店流失、未缩短行程不降路费",
		bool(_b_80["toll_belongs_to_keeper_not_player"]) and int(_b_80["bridge_keeper_toll_income"]) == 160
		and int(_b_free["ferry_inn_lost_stops"]) == 2 and int(_b_no_cut["player_cart_profit"]) == 272)


# ------------------------------------------------------------------ 4. 四户拼一匹布做雨棚 + 第二个集日
func _test_4_four_stalls_canopy_chain_and_second_market_day() -> void:
	var _st: Dictionary = _reset_world(10, 5000)

	# 4.1 四种分支对照：不干预(0) / 玩家补12(0) / 租仓多回一包盐(+4, 运费96) / 四户拼棚(+12, 运费104, 精确2,500守恒!)
	var _c0 := S5.create_stall_canopy_chain(_st)
	var _r0 := S5.resolve_stall_canopy_chain(_st, str(_c0["chain"]["id"]), "no_intervention")
	var _c1 := S5.create_stall_canopy_chain(_st)
	var _r1 := S5.resolve_stall_canopy_chain(_st, str(_c1["chain"]["id"]), "player_subsidize_12")
	var _c2 := S5.create_stall_canopy_chain(_st)
	var _r2 := S5.resolve_stall_canopy_chain(_st, str(_c2["chain"]["id"]), "rent_warehouse_extra_salt")
	var _c3 := S5.create_stall_canopy_chain(_st)
	var _r3 := S5.resolve_stall_canopy_chain(_st, str(_c3["chain"]["id"]), "four_stalls_pool_canopy")

	var _b3: Dictionary = _r3["balances"]
	_check("四种商路分支精确：不干预(0)、补12(0)、租仓(运费96/净+4)、四户拼棚(净+12)",
		not bool(_r0["departed"]) and int(_r0["carrier_net"]) == 0
		and bool(_r1["departed"]) and int(_r1["player_paid"]) == 12 and int(_r1["carrier_net"]) == 0
		and bool(_r2["departed"]) and int(_r2["freight"]) == 96 and int(_r2["carrier_net"]) == 4
		and bool(_r3["departed"]) and int(_r3["carrier_net"]) == 12)
	_check("四户拼棚精确守恒2,500：光村1752+德拉560+车行148+摊户0+工匠40=2500",
		int(_b3["light_village"]) == 1752 and int(_b3["dela_coop"]) == 560
		and int(_b3["carrier"]) == 148 and int(_b3["stalls_pool"]) == 0 and int(_b3["craftsman"]) == 40
		and int(_r3["total_cash"]) == 2500, str(_b3))

	# 4.2 全套反例：缺第4户(199<200拒自动补1)、缺木架、工匠被占(40工钱释放不开市)、仓已出租、只有1匹原单、车位已满、旧棚可用
	var _e_4th := S5.create_stall_canopy_chain(_st, {"household_benefits": [75, 68, 56, 20]})
	var _re_4th := S5.resolve_stall_canopy_chain(_st, str(_e_4th["chain"]["id"]), "four_stalls_pool_canopy")
	var _e_frame := S5.create_stall_canopy_chain(_st, {"has_wood_frame": false})
	var _re_frame := S5.resolve_stall_canopy_chain(_st, str(_e_frame["chain"]["id"]), "four_stalls_pool_canopy")
	var _e_craft := S5.create_stall_canopy_chain(_st, {"craftsman_free": false})
	var _re_craft := S5.resolve_stall_canopy_chain(_st, str(_e_craft["chain"]["id"]), "four_stalls_pool_canopy")
	var _e_wh := S5.create_stall_canopy_chain(_st, {"warehouse_already_rented": true})
	var _re_wh := S5.resolve_stall_canopy_chain(_st, str(_e_wh["chain"]["id"]), "rent_warehouse_extra_salt")
	var _e_1bolt := S5.create_stall_canopy_chain(_st, {"base_linen_orders": 1})
	var _re_1bolt := S5.resolve_stall_canopy_chain(_st, str(_e_1bolt["chain"]["id"]), "four_stalls_pool_canopy")
	var _e_full := S5.create_stall_canopy_chain(_st, {"base_linen_orders": 3})
	var _re_full := S5.resolve_stall_canopy_chain(_st, str(_e_full["chain"]["id"]), "four_stalls_pool_canopy")
	_check("拼棚反例全过：缺第4户(199拒自动补1)/无木架/工匠占(退40不开市)/仓已租/单匹运费80不足/3匹满位",
		not bool(_re_4th["ok"]) and int(_re_4th["max_willing_sum"]) == 199 and bool(_re_4th["auto_fill_blocked"])
		and not bool(_re_frame["ok"]) and not bool(_re_frame["market_open"])
		and bool(_re_craft["ok"]) and not bool(_re_craft["canopy_built"]) and int(_re_craft["labor_released_to_stalls"]) == 40
		and not bool(_re_wh["ok"]) and str(_re_wh["reason"]) == "warehouse_already_rented"
		and not bool(_re_1bolt["ok"]) and int(_re_1bolt["freight"]) == 80
		and not bool(_re_full["ok"]) and str(_re_full["reason"]) == "cart_slots_full_queue_next_trip")

	# 4.3 第二个集日：棚仍在绝不重买布，不无条件增加城市总购买力，区分晴/雨/无客/玩家离开
	var _c3_id: String = str(_c3["chain"]["id"])
	var _m_sun := S5.simulate_second_market_day(_st, _c3_id, "sunny", {"city_customer_budget": 200})
	var _m_rain := S5.simulate_second_market_day(_st, _c3_id, "rainy_with_customers", {"city_customer_budget": 200})
	var _m_empty := S5.simulate_second_market_day(_st, _c3_id, "no_customers", {"borrow_requested": true, "co_owners_agreed": false})
	var _m_away := S5.simulate_second_market_day(_st, _c3_id, "player_away", {"old_shop_supplied_stall": true})
	_check("第二个集日：晴天零增量、雨天守城市预算上限不重买布、无客零自动加成且未同意禁借棚、离开只报真实事实",
		not bool(_m_sun["bought_duplicate_cloth"]) and int(_m_sun["canopy_extra_contribution"]) == 0
		and bool(_m_rain["within_existing_budget"]) and int(_m_rain["total_sales"]) == 200 and int(_m_rain["new_stall_sales"]) == 60
		and not bool(_m_empty["auto_buffs_added"]) and not bool(_m_empty["borrow_approved"])
		and str(_m_away["feedback_line"]).contains("旧店送的"))


# ------------------------------------------------------------------ 5. 不当领主养起村庄（撤保后连续两趟独立存续）
func _test_5_self_sustaining_village_without_being_lord() -> void:
	var _st: Dictionary = _reset_world(10, 5000)
	var _v := S5.start_village_self_sustaining_venture(_st, {
		"village_code": C.LOC_WING_VILLAGE, "goods_uid": C.GOODS_TIMBER, "player_guarantee": 60, "npc_seed_cash": 100, "shift_wage": 25,
	})
	var _vid: String = str(_v["venture"]["id"])
	var _w := S5.withdraw_village_guarantee(_st, _vid)
	var _t1 := S5.run_autonomous_venture_trip(_st, _vid, 95, 55) # 100 - 55 + 95 - 25 = 115 >= 25
	var _t2 := S5.run_autonomous_venture_trip(_st, _vid, 95, 55) # 115 - 55 + 95 - 25 = 130 >= 25
	_check("不当领主养村：村庄保公仓税口，撤保退60后连续两趟NPC自主闭环付得起下班工钱且守恒",
		bool(_v["venture"]["village_keeps_granary_tax_pop"]) and int(_w["refunded"]) == 60
		and int(_t1["autonomous_trips_after_withdrawal"]) == 1 and not bool(_t1["self_sustaining_verified"])
		and int(_t2["autonomous_trips_after_withdrawal"]) == 2 and bool(_t2["self_sustaining_verified"])
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))


# ------------------------------------------------------------------ 6. 借款/抵押锁、流动性50万、交店护寄存、旧产业迁移防重结
func _test_6_loans_wealth_liquidity_handover_and_legacy_migration() -> void:
	var _st: Dictionary = _reset_world(10, 10000)

	# 6.1 资产流动性（50万账面、现金2万、明付3万 → 缺口1万）
	var _liq := S5.evaluate_wealth_liquidity({"workshop": 180000, "shop": 100000, "stock": 120000, "receivables": 80000, "cash": 20000}, 30000)
	_check("资产流动性：50万账面/2万现金/明付3万→真实缺口1万",
		int(_liq["book_total"]) == 500000 and int(_liq["real_cash_gap"]) == 10000 and not bool(_liq["can_pay_from_cash"]))

	# 6.2 借款与抵押物防重复借款 + 折价了结释放抵押
	var _l1 := S5.create_working_capital_loan(_st, {
		"lender_id": "player", "borrower_id": C.ACTOR_BLUE_BANNER, "principal": 120, "collateral_id": "cart_blue_01", "due_day": 20,
	})
	var _l2_dup := S5.create_working_capital_loan(_st, {
		"lender_id": "player", "borrower_id": C.ACTOR_BLUE_BANNER, "principal": 80, "collateral_id": "cart_blue_01", "due_day": 20,
	})
	var _rep := S5.repay_loan(_st, str(_l1["loan"]["id"]), 100, true) # 双方同意折价 100 了结，释放抵押！
	var _l3_after := S5.create_working_capital_loan(_st, {
		"lender_id": "player", "borrower_id": C.ACTOR_BLUE_BANNER, "principal": 60, "collateral_id": "cart_blue_01", "due_day": 30,
	})
	_check("抵押物不可重复借款，折价了结释放担保后可再借且现金守恒",
		bool(_l1["ok"]) and not bool(_l2_dup["ok"]) and str(_l2_dup["reason"]) == "collateral_already_pledged"
		and str(_rep["status"]) == "settled_discounted" and bool(_l3_after["ok"])
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

	# 6.3 交店护寄存货：代管人绝不能私取他人寄存货，原寄存客可完整取回
	S5.handover_shop_management(_st, C.LOC_DELA, {
		"owner_id": "player", "manager_id": "steward_dela",
		"owned_stock": {C.GOODS_SALT: 3},
		"deposited_stock": {"customer_old_li": {C.GOODS_SALT: 2}},
	})
	var _steal := S5.attempt_claim_deposited_goods(_st, C.LOC_DELA, "steward_dela", "customer_old_li", C.GOODS_SALT)
	var _reclaim := S5.attempt_claim_deposited_goods(_st, C.LOC_DELA, "customer_old_li", "customer_old_li", C.GOODS_SALT)
	_check("交店护寄存：代管人禁取他人寄存货，旧客可原数取回2份盐",
		not bool(_steal["ok"]) and str(_steal["reason"]) == "manager_cannot_claim_customer_deposits"
		and bool(_reclaim["ok"]) and int(_reclaim["returned_qty"]) == 2)

	# 6.4 原产业迁入统一市场：停旧抽象结算 + 有来源一次性补偿（重复迁移不二发）
	var _mig1 := S5.migrate_fief_to_unified_market(_st, C.LOC_DELA, 500, 380, C.ACTOR_DELA_HH)
	var _mig2 := S5.migrate_fief_to_unified_market(_st, C.LOC_DELA, 500, 380, C.ACTOR_DELA_HH)
	_check("原产业迁入统一市场：关停旧抽象收益、有来源补120只发一次且守恒",
		S5.is_fief_migrated_to_unified_market(C.LOC_DELA)
		and int(_mig1["compensation_paid"]) == 120 and bool(_mig2["already_migrated"]) and int(_mig2["compensation_paid"]) == 0
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))


# ------------------------------------------------------------------ 7. 布告栏 UI 展示、存读档压实(<25KB)与停用开关
func _test_7_bounty_board_ui_save_roundtrip_and_kill_switch() -> void:
	var _st: Dictionary = _reset_world(15, 20000)
	var _pr := S5.propose_local_project(_st, {"project_type": "bridge", "location_code": C.LOC_DELA, "sponsors": [{"actor_id": "player", "share_cash": 100}]})
	S5.handover_shop_management(_st, C.LOC_DELA, {"owner_id": "player", "manager_id": "steward_dela"})

	var _board = BOUNTY_SCENE.instantiate()
	add_child(_board)
	_board.init(C.LOC_DELA)
	_board.press_tab("partner")
	await get_tree().process_frame
	var _joined: String = " | ".join(_collect_labels(_board))
	_check("布告栏合伙页展示第五阶段「产业与工程」卡（工程+交班）",
		_joined.contains("产业与工程") and _joined.contains("路桥") and _joined.contains("本城交班"), _joined)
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
	var _s5_after: Dictionary = S5.get_stage5_readonly(_st_after)
	_check("完整存读档后工程与交班无损保留、体积<25KB且守恒",
		_s5_after.get("projects", {}).has(str(_pr["project"]["id"]))
		and _s5_after.get("handovers", {}).has(C.LOC_DELA)
		and _bytes < 25600 and bool(EconomyMarketBgUtils.verify_invariants(_st_after)["ok"]),
		"bytes=%d" % _bytes)

	S5.set_enabled(_st_after, false)
	var _blk := S5.propose_local_project(_st_after, {"project_type": "canal"})
	_check("停用第五阶段开关后阻新立项，既有系统不受影响", not bool(_blk["ok"]) and str(_blk["reason"]) == "stage5_disabled")
