# 经营支柱 · 深度润色完整验收测试：
#   1. 水晶之河八段剧情四层判定与全套反例（绝不早说复工、读话不重算、只主动说一次、伊莎贝拉/赫尔加在场校验）
#   2. 布告栏「本地市集」羊皮纸现场见闻条 + 货品像素图标 + 细听按钮（不影响 get_market_card_count）
#   3. 布告栏「合伙商路」第五/六阶段全套真实按钮点击流（立项→试探→动工→推进；四户拼棚→雨天集日；丽村养村→撤保两趟；城库立账→垫资→限期通商→回收）且全程守恒、不超 1040×680
#   4. 真实村庄厅「光村织户」与酒馆「蓝旗阿岚」NPC 卡片 + 克里斯塔拉老板娘灯会剩烛对话门禁
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconCrystalRiverPolishTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const Story = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const S6 = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const EconomyPartnershipUtils = preload("res://gd/util/EconomyPartnershipUtils.gd")
const BOUNTY_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")
const SPECIAL_BUILD_SCENE: PackedScene = preload("res://tscn/game/mwBuild/specialBuild/SpecialBuildInterface.tscn")

var _pass_count: int = 0
var _fail_count: int = 0


func _check(_label: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass_count += 1
		print("  PASS ", _label)
	else:
		_fail_count += 1
		print("  FAIL ", _label, " :: ", _detail)


func _reset_world(_day: int = 10, _money: int = 20000) -> Dictionary:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _hero: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero["name"] = "润色测试"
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


func _find_btn(_root: Node, _name: String) -> Button:
	return _root.find_child(_name, true, false) as Button


func _collect_labels(_root: Node) -> Array:
	var _out: Array = []
	for _c in _root.get_children():
		if _c is Label and not (_c as Label).text.is_empty():
			_out.append((_c as Label).text)
		_out.append_array(_collect_labels(_c))
	return _out


func _ready() -> void:
	print("=== EconCrystalRiverPolishTest START ===")
	_test_1_story_1_loom_all_branches_and_anti_early_claim()
	_test_2_stories_2_to_8_all_truth_gates_and_counterexamples()
	await _test_3_bounty_board_market_story_ribbon_and_icons()
	await _test_4_bounty_board_interactive_stage5_and_stage6()
	await _test_5_hall_weaver_tavern_alan_and_elara_lantern_gate()
	await _test_6_systemic_cross_stage_gameplay_coupling()
	print("ECON_CRYSTAL_RIVER_POLISH_TEST pass=%d fail=%d" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


# ------------------------------------------------------------------ 1. 故事一：《光村的织机为什么不响了》
func _test_1_story_1_loom_all_branches_and_anti_early_claim() -> void:
	var _st: Dictionary = _reset_world(10, 10000)
	var _lv: Dictionary = _st["actors"][C.ACTOR_LIGHT_VILLAGE]

	# 1.1 反例：磨损 >= 82（修机卡住）→ 绝不感谢玩家恢复生产，只说机子没修好
	_lv["tool_wear"] = 86
	_lv["status"] = "tool_broken"
	var _broken := Story.evaluate_story_1_loom(_st, C.LOC_LIGHT_VILLAGE)
	_check("故事1·磨损≥82说修机卡住、绝不宣称复工",
		str(_broken["phase"]) == "tool_broken" and str(_broken["line"]).contains("机子还没修好") and not bool(_broken["can_claim_resumed"]))

	# 1.2 压库停织（磨损正常，库存 >= 14）
	_lv["tool_wear"] = 20
	_lv["stock"][C.GOODS_LINEN] = 15
	_lv["status"] = "overstocked"
	Story.on_light_village_loom_tick(_st, 10, "overstocked", 20, 15, 0)
	var _over := Story.evaluate_story_1_loom(_st, C.LOC_LIGHT_VILLAGE, true)
	_check("故事1·压库停织触发门后堵死原话且读话不扣钱",
		str(_over["phase"]) == "overstocked" and str(_over["line"]).contains("门都开不开了") and not bool(_over["mutated_settlement"])
		and WSData.get_player_money() == 10000)

	# 1.3 同日刚买走腾空但下一班尚未织出新布 → 绝不早说「你一买我们就开工了」
	_lv["stock"][C.GOODS_LINEN] = 10
	_lv["status"] = "normal"
	Story.on_light_village_linen_sold(_st, 10, "player", 5, 500)
	var _same_day := Story.evaluate_story_1_loom(_st, C.LOC_LIGHT_VILLAGE)
	_check("故事1·同日刚卖出只说明早看看机子，绝不提前宣称复工",
		str(_same_day["phase"]) == "cleared_waiting_next_shift" and str(_same_day["line"]).contains("明早能不能开机") and not bool(_same_day["can_claim_resumed"]))

	# 1.4 下一班真的织出新布 → 才说「你带走那批之后，我们又开工了。新织的这匹，你摸摸。」
	_st["last_sim_day"] = 11
	Story.on_light_village_loom_tick(_st, 11, "normal", 25, 11, 1)
	var _resumed := Story.evaluate_story_1_loom(_st, C.LOC_LIGHT_VILLAGE)
	_check("故事1·下一班真织新布后触发复工摸布原话",
		str(_resumed["phase"]) == "resumed_after_player" and str(_resumed["line"]).contains("又开工了") and str(_resumed["line"]).contains("你摸摸"))

	# 1.5 外地只讲有日期的旧闻 + 只主动提一次门禁
	var _far := Story.evaluate_story_1_loom(_st, C.LOC_DELA)
	var _t1: bool = Story.mark_told(_st, "loom_resumed_11", "player", "market_ribbon")
	var _t2: bool = Story.mark_told(_st, "loom_resumed_11", "player", "market_ribbon")
	_check("故事1·外地只讲旧闻且同一事实只主动提一次",
		not bool(_far["in_person"]) and _t1 and not _t2 and Story.was_told(_st, "loom_resumed_11", "player", "market_ribbon"))

	var story := Story.get_story_readonly(_st)
	var count: int = story.facts.size()
	Story.on_light_village_loom_tick(_st, 12, "normal", 30, 12, 1)
	_check("连续织布保留首次复工日期", story.loom.resumed_produced_day == 11 and story.facts.size() == count)
	Story.on_light_village_loom_tick(_st, 13, "overstocked", 35, 14, 0)
	Story.on_light_village_loom_tick(_st, 14, "overstocked", 35, 14, 0)
	Story.compact_story_state(_st, 14)
	_check("再次停工只记首次停工日，旧消息已读标记保留", story.loom.last_stop_day == 13 and story.loom.re_stopped_after_player
		and story.facts.size() == count and Story.was_told(_st, "loom_resumed_11", "player", "market_ribbon"))


# ------------------------------------------------------------------ 2. 故事二至八真值门禁与反例
func _test_2_stories_2_to_8_all_truth_gates_and_counterexamples() -> void:
	var _st: Dictionary = _reset_world(10, 10000)

	# 故事二：认识≠做过生意；真成交后才给留客/自立抉择
	var _s2_no := Story.evaluate_story_2_keep_stock(_st, {"player_introduced": true, "they_closed_real_deal": false})
	var _s2_yes := Story.evaluate_story_2_keep_stock(_st, {"player_introduced": true, "they_closed_real_deal": true, "choice": "let_independent"})
	_check("故事2·仅认识不触发，真成交后可选让人自立", not bool(_s2_no["triggered"]) and bool(_s2_yes["triggered"]) and str(_s2_yes["result"]) == "independent_trade_unlocked")

	# 故事三：免 60 不抹 120；239 还不了 120，240 才还；抵运费未到货不冲账
	Story.setup_story_3_debts(_st, 60, 120, 239)
	var _s3_forg := Story.resolve_story_3_debt(_st, "forgive_road_60")
	var _s3_239 := Story.resolve_story_3_debt(_st, "check_house_120", {"house_cash": 239})
	var _s3_off0 := Story.resolve_story_3_debt(_st, "offset_with_freight", {"cargo_arrived": false, "offset_amount": 40})
	var _s3_off1 := Story.resolve_story_3_debt(_st, "offset_with_freight", {"cargo_arrived": true, "offset_amount": 40})
	_check("故事3·免60不抹120、239不还、抵运费到货才冲40余80",
		bool(_s3_forg["house_advance_still_open"]) and int(_s3_forg["house_advance_amount"]) == 120
		and not bool(_s3_239["repaid"]) and not bool(_s3_off0["settled_now"])
		and bool(_s3_off1["settled_now"]) and int(_s3_off1["house_advance_remaining"]) == 80)

	# 故事四：分交开两张收条，未完工不说修好；真完工才说「左边那块是你送的」
	_st["actors"][C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_WAX] = 1
	Story.on_depot_delivery(_st, 10, true, "蓝旗阿岚", 200, 200)
	var _s4_q := Story.evaluate_story_4_two_receipts(_st)
	Story.on_depot_repair_completed(_st, 11)
	var _s4_done := Story.evaluate_story_4_two_receipts(_st)
	_check("故事4·分交排队两张收条未完工不早说，真完工才说左边那块是你送的",
		not bool(_s4_q["can_say_repaired"]) and str(_s4_q["line"]).contains("两张收条")
		and bool(_s4_done["can_say_repaired"]) and str(_s4_done["line"]).contains("左边那块是你送的"))

	# 故事五：六支许宴席不能同时亮别条街；酒馆未收烛不接埃拉拉戏；收烛后严检伊莎贝拉在场（不隔空说话）
	var _s5_banq := Story.resolve_story_5_lantern(_st, {"choice": "lord_six", "candles_on_hand": 6, "leftover_delivered_to_kristala_tavern": false})
	var _s5_no_tav := Story.evaluate_tavern_elara_lantern_scene(_st)
	Story.resolve_story_5_lantern(_st, {"choice": "three_neighbors", "candles_on_hand": 6, "one_neighbor_no_show": true, "has_spare_wax_and_worker": true, "leftover_delivered_to_kristala_tavern": true, "tavern_candles_qty": 2})
	var _s5_reunion := Story.evaluate_tavern_elara_lantern_scene(_st, "with_player_in_tavern")
	var _s5_away := Story.evaluate_tavern_elara_lantern_scene(_st, "dispatched_elsewhere")
	_check("故事5·六支不双亮、未送烛不接酒馆、伊莎贝拉随队重逢/外派不隔空答话",
		bool(_s5_banq["double_lit_blocked"]) and not bool(_s5_no_tav["available"])
		and bool(_s5_reunion["available"]) and str(_s5_reunion["line"]).contains("今晚换我给你端菜")
		and bool(_s5_away["remote_speech_blocked"]))

	# 故事六：同木匠禁两家开工；按时交齐说没误期；拒绝不结死仇
	var _s6_dup := Story.evaluate_story_6_new_signboard(_st, {"worked_together_before": true, "apprentice_has_bench_and_cash": true, "same_carpenter_for_both": true, "choice": "split_4_plus_2"})
	var _s6_ok := Story.evaluate_story_6_new_signboard(_st, {"worked_together_before": true, "apprentice_has_bench_and_cash": true, "same_carpenter_for_both": false, "choice": "split_4_plus_2", "delivered_on_time": true})
	_check("故事6·同木匠互斥，分交按时获师傅没误期且无双算",
		not bool(_s6_dup["ok"]) and bool(_s6_ok["ok"]) and str(_s6_ok["line"]).contains("没让你误期") and bool(_s6_ok["double_billing_blocked"]))

	# 故事七：赫尔加不在场工程照推；在场且有旧门料才说藏铁片，仅携锤时用锤，绝不凭空找到父亲
	var _s7_abs := Story.evaluate_story_7_helga_hammer(_st, {"helga_in_party": false, "has_traceable_iron_oak_timber": true})
	var _s7_in := Story.evaluate_story_7_helga_hammer(_st, {"helga_in_party": true, "has_traceable_iron_oak_timber": true, "helga_carries_father_hammer": true, "choice": "keep_original", "replacement_timber_late": true})
	_check("故事7·赫尔加不在场工程照推，在场携锤识别铁片、替料晚到桥延期且不凭空找父",
		not bool(_s7_abs["triggered"]) and bool(_s7_abs["project_continues_normally"])
		and bool(_s7_in["triggered"]) and bool(_s7_in["hammer_used_in_scene"])
		and bool(_s7_in["bridge_delayed_carts_detour"]) and not bool(_s7_in["magically_found_father"]))

	# 故事八：商路平安不强戏、已签约谈下档期、争雇只收一头、自转后平淡收尾
	var _s8_safe := Story.evaluate_story_8_last_wagon(_st, {"route_safe_no_escort_needed": true})
	var _s8_comp := Story.evaluate_story_8_last_wagon(_st, {})
	var _s8_end := Story.evaluate_story_8_last_wagon(_st, {"route_now_self_sustaining": true, "has_passenger_ride": false})
	_check("故事8·平安无强戏、争雇只收一头、商路自转后平淡收尾",
		not bool(_s8_safe["forced_drama"]) and bool(_s8_comp["single_fee_only"])
		and str(_s8_end["phase"]) == "peaceful_ending" and str(_s8_end["line"]).contains("有东西要捎吗"))


# ------------------------------------------------------------------ 3. 布告栏「本地市集」见闻条 + 像素图标 + 细听
func _test_3_bounty_board_market_story_ribbon_and_icons() -> void:
	var _st: Dictionary = _reset_world(12, 10000)
	_st["actors"][C.ACTOR_LIGHT_VILLAGE]["tool_wear"] = 20
	_st["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 16
	_st["actors"][C.ACTOR_LIGHT_VILLAGE]["status"] = "overstocked"
	Story.on_light_village_loom_tick(_st, 12, "overstocked", 20, 16, 0)

	var _board: EconomyBountyBoardInterface = BOUNTY_SCENE.instantiate()
	add_child(_board)
	_board.init(C.LOC_LIGHT_VILLAGE)
	_board.press_tab(EconomyBountyBoardInterface.TAB_MARKET)
	await get_tree().process_frame

	var _det_btn: Button = _find_btn(_board, "StoryDetailButton")
	var _had_ribbon_before: bool = _board.find_child("CrystalRiverStoryRibbon", true, false) != null
	var _labels_before: String = " | ".join(_collect_labels(_board))
	var _money_before: int = WSData.get_player_money()
	if _det_btn != null:
		_det_btn.pressed.emit()
		await get_tree().process_frame
	var _had_ribbon_after: bool = _board.find_child("CrystalRiverStoryRibbon", true, false) != null
	var _labels_after: String = " | ".join(_collect_labels(_board))
	_check("光村本地市集展示羊皮纸织户见闻条，点「细听」展开实情且不扣钱、不撑屏",
		_had_ribbon_before and _had_ribbon_after and _labels_before.contains("光村织户") and _labels_before.contains("门都开不开了")
		and _labels_after.contains("实情：") and WSData.get_player_money() == _money_before
		and _board.panel_node.size.x <= 1040.0 and _board.panel_node.size.y <= 680.0,
		"size=%s" % str(_board.panel_node.size))
	_board.queue_free()
	await get_tree().process_frame


# ------------------------------------------------------------------ 4. 布告栏「合伙商路」第五/六阶段全套按钮交互与守恒
func _test_4_bounty_board_interactive_stage5_and_stage6() -> void:
	var _st: Dictionary = _reset_world(12, 15000)
	# 给德拉准备一笔商路管制以测试「垫资 120 签限期通商」按钮
	S6.enact_trade_restriction(_st, {"type": "blockade", "control_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "start_day": 12, "end_day": 30})

	var _board: EconomyBountyBoardInterface = BOUNTY_SCENE.instantiate()
	add_child(_board)
	_board.init(C.LOC_DELA)
	_board.press_tab(EconomyBountyBoardInterface.TAB_PARTNER)
	await get_tree().process_frame

	# 4.1 第五阶段工程完整点击流：提议 → 低成本试探 → 出资动工 → 督工2日完工
	var _b_prop := _find_btn(_board, "Partner_s5_propose")
	_check("德拉合伙页出现「提议工程：路桥」按钮且面板不超 1040×680",
		_b_prop != null and _board.panel_node.size.x <= 1040.0 and _board.panel_node.size.y <= 680.0)
	if _b_prop != null:
		_b_prop.pressed.emit()
		await get_tree().process_frame
	var _b_trial := _find_btn(_board, "Partner_s5_trial")
	if _b_trial != null:
		_b_trial.pressed.emit()
		await get_tree().process_frame
	var _b_build := _find_btn(_board, "Partner_s5_build")
	if _b_build != null:
		_b_build.pressed.emit()
		await get_tree().process_frame
	var projects: Dictionary = S5.get_stage5_readonly(_st).get("projects", {})
	var project: Dictionary = {} if projects.is_empty() else projects.values()[0]
	_check("工程只能过日施工", project.get("status") == "materials_en_route" and _find_btn(_board, "Partner_s5_advance") == null)
	if project.get("status") == "materials_en_route":
		EconomyMarketBgUtils.step_days(_st, int(project.material_day) - int(_st.last_sim_day) + int(project.build_days) + 1)
	var _proj_ok: bool = false
	for _pid: String in S5.get_stage5_readonly(_st).get("projects", {}).keys():
		if str(S5.get_stage5_readonly(_st)["projects"][_pid].get("status", "")) == "operational":
			_proj_ok = true
	_check("点击完成「提议→试探→真金实料动工→过日投用」且全程三账守恒",
		_proj_ok and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

	# 4.2 从正常入口发起拼棚。先过运输日，再过集日。
	_st.actors[C.ACTOR_LIGHT_VILLAGE].stock[C.GOODS_LINEN] = 5
	_st.actors[C.ACTOR_DELA_CARRIER].stock[C.GOODS_TIMBER] = 1
	_rebaseline(_st)
	var cloth_order := S5.start_canopy_cloth_order(_st)
	EconomyMarketBgUtils.step_days(_st, 1)
	_check("裁布完工入库", cloth_order.ok and S5.get_stage5_readonly(_st).get("ready_canopy_cloth", 0) == 1)
	var raw_before := int(_st.actors[C.ACTOR_LIGHT_VILLAGE].stock[C.GOODS_LINEN])
	var _b_cstart := _find_btn(_board, "Partner_s5_live_canopy")
	if _b_cstart != null:
		_b_cstart.pressed.emit()
		await get_tree().process_frame
	var canopy: Dictionary = S5.get_stage5_readonly(_st).get("live_canopy", {})
	_check("点击拼棚锁下真实工钱与物资，同日无集日按钮",
		not canopy.is_empty() and canopy.get("ready_day") == -1 and canopy.get("cut_cloth", false)
		and int(_st.actors[C.ACTOR_LIGHT_VILLAGE].stock[C.GOODS_LINEN]) == raw_before and _find_btn(_board, "Partner_s5_market_rain") == null
		and EconomyMarketBgUtils.verify_invariants(_st).ok)
	if not canopy.is_empty():
		EconomyMarketBgUtils.step_days(_st, int(canopy.arrival_day) - int(_st.last_sim_day) + 3)
	_check("后台到货并出摊，布款不重付，钱货守恒", canopy.get("market_count", 0) == 1
		and EconomyMarketBgUtils.verify_invariants(_st).ok, str(canopy))

	# 4.3 第六阶段财政与通商点击流：立城库账 → 垫资 200 → 签 120 限期通商 → 查垫款到期
	var _b_open := _find_btn(_board, "Partner_s6_open_fiscal")
	if _b_open != null:
		_b_open.pressed.emit()
		await get_tree().process_frame
	var _b_adv6 := _find_btn(_board, "Partner_s6_advance")
	if _b_adv6 != null:
		_b_adv6.pressed.emit()
		await get_tree().process_frame
	var _b_tr6 := _find_btn(_board, "Partner_s6_transit")
	if _b_tr6 != null:
		_b_tr6.pressed.emit()
		await get_tree().process_frame
	var _b_rep6 := _find_btn(_board, "Partner_s6_repay")
	if _b_rep6 != null:
		_b_rep6.pressed.emit()
		await get_tree().process_frame
	var _s6_after: Dictionary = S6.get_stage6_readonly(_st)
	_check("点击完成「立账→盟商垫资200→签120限期通商→限期还款」且三账守恒、尺寸合规",
		_s6_after.get("polities", {}).has("pol_" + C.LOC_DELA)
		and int(_s6_after["polities"]["pol_" + C.LOC_DELA].get("war_debt", -1)) == 200 and _b_rep6 == null
		and _s6_after.get("transit_pacts", {}).size() == 1
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"])
		and _board.panel_node.size.x <= 1040.0 and _board.panel_node.size.y <= 680.0)

	# 4.4 正常入口开工位和撤保。只有实车回款能记一趟。
	_board.init(C.LOC_WING_VILLAGE)
	_board.press_tab(EconomyBountyBoardInterface.TAB_PARTNER)
	await get_tree().process_frame
	for _act: String in ["Partner_s5_village_start", "Partner_s5_village_withdraw"]:
		var _vb := _find_btn(_board, _act)
		if _vb != null:
			_vb.pressed.emit()
			await get_tree().process_frame
	var venture := S5.get_live_village_venture(_st, C.LOC_WING_VILLAGE)
	_check("撤保证后同日不能点击增加趟数",
		venture.get("guarantee_withdrawn", false) and venture.autonomous_trips_after_withdrawal == 0
		and _find_btn(_board, "Partner_s5_village_trip") == null and EconomyMarketBgUtils.verify_invariants(_st).ok)
	_board.queue_free()
	await get_tree().process_frame


# ------------------------------------------------------------------ 5. 村庄厅光村织户 + 酒馆蓝旗阿岚 + 埃拉拉灯会门禁
func _test_5_hall_weaver_tavern_alan_and_elara_lantern_gate() -> void:
	var _st: Dictionary = _reset_world(12, 10000)

	var _hall: Control = SPECIAL_BUILD_SCENE.instantiate()
	add_child(_hall)
	_hall.init(C.LOC_LIGHT_VILLAGE, LocationConstants.CITY_LOCATION_TYPE_ENUM.MOD_VILLAGE_HALL, "")
	await get_tree().process_frame
	var _has_weaver: bool = false
	for _card in _hall.location_character_card_list_node.v_box_container_node.get_children():
		if str(_card.get_npc_info().get("npc_uid", "")) == "econ_story_weaver":
			_has_weaver = true
	var _weaver_tpl: Dictionary = Story.get_weaver_npc_dialogue_template()

	_hall.init(C.LOC_KRISTALA, LocationConstants.CITY_LOCATION_TYPE_ENUM.TAVERN, "")
	await get_tree().process_frame
	var _has_alan: bool = false
	for _card2 in _hall.location_character_card_list_node.v_box_container_node.get_children():
		if str(_card2.get_npc_info().get("npc_uid", "")) == "econ_story_alan":
			_has_alan = true
	var _alan_tpl: Dictionary = Story.get_alan_npc_dialogue_template(C.LOC_KRISTALA)
	_hall.queue_free()
	await get_tree().process_frame

	_check("光村村庄厅可见「光村织户」、克里斯塔拉酒馆可见「蓝旗阿岚」且实时模板有效",
		_has_weaver and _has_alan and _weaver_tpl.has("next") and _alan_tpl.has("next"))

	# 埃拉拉酒馆对话：未送剩烛时不出现灯会选项；送达后才出现且保留原有闲聊/点餐选项
	var _elara_gd: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid("minor_hero_0001")
	GlobalSoldierInfo.hero_dic["minor_hero_0001"]["current_dialogue_flag"] = "COMMON"
	var _tpl_before: Dictionary = _elara_gd.get_current_dialogue_template()
	var _has_opt_before: bool = false
	for _op in _tpl_before.get("next", {}).get("option_list", []):
		if str(_op.get("oname", "")) == "聊聊灯会剩烛与最后一桌":
			_has_opt_before = true
	_st.actors[C.ACTOR_LIGHT_VILLAGE].stock[C.GOODS_LINEN] = 5
	_st.actors[C.ACTOR_DELA_HH].stock[C.GOODS_TIMBER] = 2
	_rebaseline(_st)
	var opened := S5.fund_live_canopy(_st)
	_check("只在实际集日后出现托运烛的入口", opened.ok and not Story.send_market_lanterns(_st, C.LOC_DELA).ok)
	EconomyMarketBgUtils.step_days(_st, 9)
	EconomyMarketBgUtils._add_goods_to_bag(Story.LANTERN_CANDLE_UID, 2)
	var board: EconomyBountyBoardInterface = BOUNTY_SCENE.instantiate()
	add_child(board)
	board.init(C.LOC_DELA)
	board.press_tab(EconomyBountyBoardInterface.TAB_PARTNER)
	await get_tree().process_frame
	var send := _find_btn(board, "Partner_s5_tavern_lantern")
	if send != null:
		send.pressed.emit()
	_check("交实烛付运费，上路时酒馆还没有台词", send != null
		and EconomyMarketBgUtils._count_bag_goods(Story.LANTERN_CANDLE_UID) == 0
		and not Story.evaluate_tavern_elara_lantern_scene(_st).available)
	EconomyMarketBgUtils.step_days(_st, 5)
	board.queue_free()
	var _tpl_after: Dictionary = _elara_gd.get_current_dialogue_template()
	var _has_opt_after: bool = false
	for _op2 in _tpl_after.get("next", {}).get("option_list", []):
		if str(_op2.get("oname", "")) == "聊聊灯会剩烛与最后一桌":
			_has_opt_after = true
	_check("克里斯塔拉老板娘未收剩烛时不出现灯会选项，真收烛后出现且不破坏原选项",
		not _has_opt_before and _has_opt_after and EconomyMarketBgUtils.verify_invariants(_st).ok and (_tpl_after["next"]["option_list"] as Array).size() > (_tpl_before["next"]["option_list"] as Array).size())
	_elara_gd.free()


func _rebaseline(_st: Dictionary) -> void:
	_st["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_st)
	_st["player_net_cash_out"] = 0
	var _s3: Dictionary = EconomyStage3IntelPeerUtils._get_s3(_st)
	_s3["peer_income"] = 0
	_s3["peer_net_sold"] = {}
	_st["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_st)
	for _uid: String in C.CORE_GOODS:
		_st["stats"]["produced"][_uid] = 0
		_st["stats"]["consumed"][_uid] = 0
		_st["stats"]["player_net_sold"][_uid] = 0


# ------------------------------------------------------------------ 6. 跨阶段活世界系统联动实测（第五/六阶段真正改变每日商路、产销、关税与征用）
func _test_6_systemic_cross_stage_gameplay_coupling() -> void:
	# 6.1 路桥投用真省 1 天脚程、欠维护 5 天降级失效、出资修缮立即恢复且三账守恒
	var _st: Dictionary = _reset_world(12, 20000)
	var _base_days: int = EconomyMarketBgUtils._get_route_days(C.LOC_WING_VILLAGE, C.LOC_DELA, _st)
	var _br_p := S5.propose_local_project(_st, {
		"project_type": "bridge", "location_code": C.LOC_DELA, "has_waterway": false,
		"timber_req": 1, "cash_req": 50, "build_days": 2, "daily_upkeep": 5,
		"sponsors": [{"actor_id": "player", "share_cash": 50}],
	})
	var _br_id: String = str(_br_p["project"]["id"])
	S5.try_project_low_cost_workaround(_st, _br_id, true)
	S5.commit_project_construction(_st, _br_id, C.ACTOR_WING_VILLAGE)
	S5.advance_project_construction(_st, _br_id, 2, [C.ACTOR_DELA_HH])
	var _bridge_days: int = EconomyMarketBgUtils._get_route_days(C.LOC_WING_VILLAGE, C.LOC_DELA, _st)
	# 检查合伙报价是否真实带上新路桥减天数标记
	var _saw_bridge_offer: bool = false
	for _of in EconomyPartnershipUtils.offers(_st):
		if str(_of.get("origin", "")) == C.LOC_DELA or str(_of.get("dest", "")) == C.LOC_DELA:
			if int(_of.get("bridge_saved_days", 0)) >= 1:
				_saw_bridge_offer = true
	# 模拟非玩家出资方断粮欠维护 5 天 → 降级 needs_repair，路桥省时失效
	var _proj_ref: Dictionary = S5.get_stage5_readonly(_st)["projects"][_br_id]
	_proj_ref["sponsors"] = [{"actor_id": C.ACTOR_DELA_HH, "share_cash": 50}]
	var _old_dela_cash: int = int(_st["actors"][C.ACTOR_DELA_HH]["cash"])
	_st["actors"][C.ACTOR_DELA_HH]["cash"] = 0
	for _d in range(5):
		S5.on_daily_tick(_st, 13 + _d)
	_st["actors"][C.ACTOR_DELA_HH]["cash"] = _old_dela_cash
	var _degraded_status: String = str(_proj_ref.get("status", ""))
	var _days_when_broken: int = EconomyMarketBgUtils._get_route_days(C.LOC_WING_VILLAGE, C.LOC_DELA, _st)
	var _rep := S5.repair_project(_st, _br_id, "player", 30)
	var _days_repaired: int = EconomyMarketBgUtils._get_route_days(C.LOC_WING_VILLAGE, C.LOC_DELA, _st)
	_check("系统联动1·路桥投用真省1天脚程、欠维护5天降级失效、修缮后恢复且三账守恒",
		_base_days >= 2 and _bridge_days == _base_days - 1 and _saw_bridge_offer
		and _degraded_status == "needs_repair" and _days_when_broken == _base_days
		and bool(_rep.get("ok", false)) and _days_repaired == _base_days - 1
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		"base=%d br=%d offer=%s deg=%s broken=%d rep=%d inv=%s" % [_base_days, _bridge_days, str(_saw_bridge_offer), _degraded_status, _days_when_broken, _days_repaired, str(EconomyMarketBgUtils.verify_invariants(_st))])

	# 6.2 大仓 +4 抗积压上限、水渠隔日真产 +1 黑面包、城墙塔楼减 35% 遇袭风险
	var _st2: Dictionary = _reset_world(12, 20000)
	_st2["actors"][C.ACTOR_WING_VILLAGE]["stock"][C.GOODS_TIMBER] = 10
	_rebaseline(_st2)
	for _spec in [
		{"project_type": "granary_warehouse", "location_code": C.LOC_LIGHT_VILLAGE},
		{"project_type": "canal", "location_code": C.LOC_DELA},
		{"project_type": "wall_tower", "location_code": C.LOC_KRISTALA},
	]:
		var _pr := S5.propose_local_project(_st2, {
			"project_type": _spec["project_type"], "location_code": _spec["location_code"],
			"has_waterway": false, "timber_req": 1, "cash_req": 40, "build_days": 1,
			"sponsors": [{"actor_id": "player", "share_cash": 40}],
		})
		var _pid2: String = str(_pr["project"]["id"])
		S5.try_project_low_cost_workaround(_st2, _pid2, true)
		S5.commit_project_construction(_st2, _pid2, C.ACTOR_WING_VILLAGE)
		S5.advance_project_construction(_st2, _pid2, 1, [C.ACTOR_DELA_HH])
	# 光村库存设 15（超过默认 14 积压停织线，但低于大仓 18 上限），推进 2 日仍正常开工不压库
	var _lv2: Dictionary = _st2["actors"][C.ACTOR_LIGHT_VILLAGE]
	_lv2["tool_wear"] = 10
	_lv2["stock"][C.GOODS_LINEN] = 15
	_st2["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_BREAD] = 2
	_rebaseline(_st2)
	var _bread_prod_before: int = int(_st2["stats"]["produced"].get(C.GOODS_BREAD, 0))
	# 推进 2 日必经一个偶数日，触发水渠 +1 黑面包与光村大仓防压库
	EconomyMarketBgUtils.step_days(_st2, 2)
	var _bread_prod_after: int = int(_st2["stats"]["produced"].get(C.GOODS_BREAD, 0))
	_check("系统联动2·大仓抗积压(+4防15布停织)、水渠隔日真产黑面包、塔楼减35%遇袭风险且守恒",
		S5.get_node_overstock_bonus(_st2, C.LOC_LIGHT_VILLAGE) == 4
		and str(_lv2.get("status", "")) != "overstocked"
		and S5.get_operational_canal_locations(_st2).has(C.LOC_DELA)
		and _bread_prod_after > _bread_prod_before
		and S5.get_route_raid_reduction_pct(_st2, C.LOC_LIGHT_VILLAGE, C.LOC_KRISTALA) == 35
		and bool(EconomyMarketBgUtils.verify_invariants(_st2)["ok"]),
		"lv_status=%s bread=%d->%d inv=%s" % [str(_lv2.get("status", "")), _bread_prod_before, _bread_prod_after, str(EconomyMarketBgUtils.verify_invariants(_st2))])

	# 6.3 封锁驱离 NPC 商队并拦截无证玩家报价；签下限期通商证后玩家可合法通行带豁免标记
	var _st3: Dictionary = _reset_world(12, 20000)
	_st3["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 10
	_st3["nodes"][C.LOC_DELA]["deferred_need"][C.GOODS_LINEN] = 10
	_st3["actors"][C.ACTOR_DELA_HH]["cash"] = 6000
	_st3["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 0
	_rebaseline(_st3)
	S6.register_polity_fiscal(_st3, {"polity_id": "pol_" + C.LOC_DELA, "name": "德拉城库", "collection_point": C.LOC_DELA, "initial_cash": 0})
	S6.enact_trade_restriction(_st3, {
		"type": "blockade", "control_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN],
		"start_day": 12, "end_day": 30,
	})
	var _npc_plan := EconomyStage2MarketUtils.evaluate_cross_region_decision(_st3, C.ACTOR_BLUE_BANNER, _st3["actors"][C.ACTOR_BLUE_BANNER], 12, true)
	var _npc_routed_blocked: bool = false
	for _cand in _npc_plan.get("candidates", []):
		if str(_cand.get("to_loc", "")) == C.LOC_DELA and str(_cand.get("goods_uid", "")) == C.GOODS_LINEN:
			_npc_routed_blocked = true
	var _offer_blocked_seen: bool = false
	for _of3 in EconomyPartnershipUtils.offers(_st3):
		if str(_of3.get("dest", "")) == C.LOC_DELA and str(_of3.get("uid", "")) == C.GOODS_LINEN:
			_offer_blocked_seen = true
	var _eff_before := S6.get_live_route_trade_effect(_st3, C.LOC_LIGHT_VILLAGE, C.LOC_DELA, C.GOODS_LINEN, 80, 12, true)
	S6.sign_limited_transit_pact(_st3, {
		"authorized_party_agreed": true, "payer_id": "player", "payee_id": "pol_" + C.LOC_DELA,
		"route_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "advance_cash": 120,
		"start_day": 12, "end_day": 22,
	})
	var _eff_after := S6.get_live_route_trade_effect(_st3, C.LOC_LIGHT_VILLAGE, C.LOC_DELA, C.GOODS_LINEN, 80, 12, true)
	var _eff_npc_still_blocked := S6.get_live_route_trade_effect(_st3, C.LOC_LIGHT_VILLAGE, C.LOC_DELA, C.GOODS_LINEN, 80, 12, false)
	_check("系统联动3·德拉亚麻布封锁驱离NPC与无证玩家，签限期通商后玩家豁免放行且NPC仍被挡",
		not _npc_routed_blocked and not _offer_blocked_seen
		and bool(_eff_before.get("blocked", false))
		and not bool(_eff_after.get("blocked", true)) and bool(_eff_after.get("exempt_by_pact", false))
		and bool(_eff_npc_still_blocked.get("blocked", false))
		and bool(EconomyMarketBgUtils.verify_invariants(_st3)["ok"]))

	# 6.4 真实口岸关税在合伙商队成交时从卖货款直入城库，三账严守 0 漂移
	var _st4: Dictionary = _reset_world(12, 20000)
	_st4["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 10
	_st4["nodes"][C.LOC_DELA]["deferred_need"][C.GOODS_LINEN] = 10
	_st4["actors"][C.ACTOR_DELA_HH]["cash"] = 6000
	_st4["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 0
	_rebaseline(_st4)
	S6.register_polity_fiscal(_st4, {"polity_id": "pol_" + C.LOC_DELA, "name": "德拉城库", "collection_point": C.LOC_DELA, "initial_cash": 0})
	S6.enact_trade_restriction(_st4, {
		"type": "tariff", "control_location": C.LOC_DELA, "enforcer_id": "pol_" + C.LOC_DELA,
		"goods_uids": [C.GOODS_LINEN], "tariff_rate": 0.15, "start_day": 12, "end_day": 30,
	})
	var _pol_before: Dictionary = S6.get_stage6_readonly(_st4)["polities"]["pol_" + C.LOC_DELA]
	var _t_cash_before: int = int(_pol_before.get("treasury_cash", 0))
	# 构造一趟真出货的合伙商队直抵德拉（确保货物真离村、买家真扣钱）
	EconomyMarketBgUtils._move_stock_out_only(_st4["actors"][C.ACTOR_LIGHT_VILLAGE], C.GOODS_LINEN, 2)
	_st4["partnership"] = {
		"partners": {}, "branches": {}, "net": 0, "trips": 0,
		"active": {
			"carrier": C.ACTOR_BLUE_BANNER, "origin": C.LOC_LIGHT_VILLAGE, "dest": C.LOC_DELA,
			"uid": C.GOODS_LINEN, "qty": 2, "initial": 2, "cost": 100, "gross": 0,
			"eta": 12, "phase": "road", "key": "test_tariff_trip",
		},
	}
	EconomyPartnershipUtils.on_market(_st4, 12, false)
	var _pol_after: Dictionary = S6.get_stage6_readonly(_st4)["polities"]["pol_" + C.LOC_DELA]
	var _t_cash_after: int = int(_pol_after.get("treasury_cash", 0))
	var _t_collected: int = int(_pol_after.get("total_tariff_collected", 0))
	var _trip_note: String = str(_st4["partnership"]["active"].get("note", ""))
	_check("系统联动4·口岸关税从合伙商队货款真扣入德拉城库、账单注关税且三账零漂移",
		_t_cash_after > _t_cash_before and _t_collected == (_t_cash_after - _t_cash_before)
		and _trip_note.contains("实缴口岸关税") and bool(EconomyMarketBgUtils.verify_invariants(_st4)["ok"]),
		"treasury=%d->%d tariff=%d note=%s inv=%s" % [_t_cash_before, _t_cash_after, _t_collected, _trip_note, str(EconomyMarketBgUtils.verify_invariants(_st4))])

	# 6.5 战时征用民运商队同步退出民用档期与合伙报价，释放后立即恢复
	var _st5: Dictionary = _reset_world(12, 20000)
	S6.register_polity_fiscal(_st5, {"polity_id": "pol_" + C.LOC_DELA, "name": "德拉城库", "collection_point": C.LOC_DELA, "initial_cash": 0})
	S6.requisition_civilian_transport(_st5, C.ACTOR_BLUE_BANNER, "pol_" + C.LOC_DELA, 12)
	EconomyMarketBgUtils.step_days(_st5, 1)
	var _req_status: String = str(_st5["actors"][C.ACTOR_BLUE_BANNER].get("status", ""))
	var _req_in_offers: bool = false
	for _of5 in EconomyPartnershipUtils.offers(_st5):
		if str(_of5.get("carrier", "")) == C.ACTOR_BLUE_BANNER:
			_req_in_offers = true
	S6.release_requisitioned_transport(_st5, C.ACTOR_BLUE_BANNER)
	var _rel_avail: bool = S6.is_unit_available_for_civilian_schedule(_st5, C.ACTOR_BLUE_BANNER)
	_check("系统联动5·战时征用使蓝旗商队真退出民用跑单与合伙报价，释放后立即恢复可用",
		_req_status == "requisitioned" and not _req_in_offers and _rel_avail
		and bool(EconomyMarketBgUtils.verify_invariants(_st5)["ok"]),
		"status=%s in_offers=%s rel=%s" % [_req_status, str(_req_in_offers), str(_rel_avail)])

	# 6.6 布告栏纺织实业工单真实点击「开单锁料→撤单退料不毁货」且全程三账守恒
	var _st6: Dictionary = _reset_world(12, 20000)
	_st6["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 6
	_st6["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"] = 600
	_rebaseline(_st6)
	var _linen_before: int = int(_st6["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN])
	var _board6: EconomyBountyBoardInterface = BOUNTY_SCENE.instantiate()
	add_child(_board6)
	_board6.init(C.LOC_DELA)
	_board6.press_tab(EconomyBountyBoardInterface.TAB_PARTNER)
	await get_tree().process_frame
	var _btn_start := _find_btn(_board6, "Partner_s5_order_start")
	var clicked_start := is_instance_valid(_btn_start) and not _btn_start.disabled
	if clicked_start:
		_btn_start.pressed.emit()
		await get_tree().process_frame
	var _orders_after_start: int = 0
	for _oid: String in S5.get_stage5_readonly(_st6).get("orders", {}).keys():
		if str(S5.get_stage5_readonly(_st6)["orders"][_oid].get("status", "")) == "in_progress":
			_orders_after_start += 1
	var _inv_mid: bool = bool(EconomyMarketBgUtils.verify_invariants(_st6)["ok"])
	var _btn_cancel := _find_btn(_board6, "Partner_s5_order_cancel")
	var clicked_cancel := is_instance_valid(_btn_cancel) and not _btn_cancel.disabled
	if clicked_cancel:
		_btn_cancel.pressed.emit()
		await get_tree().process_frame
	var _linen_after: int = int(_st6["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN])
	var _inv_end: bool = bool(EconomyMarketBgUtils.verify_invariants(_st6)["ok"])
	_check("系统联动6·布告栏真实点击开纺织工单锁料再撤单原路退料(绝不毁货)且三账守恒",
		clicked_start and _orders_after_start == 1 and _inv_mid
		and clicked_cancel and int(_st6.actors[C.ACTOR_LIGHT_VILLAGE].cash) == 600 and _linen_after == _linen_before and _inv_end,
		"start=%s orders=%d cancel=%s linen=%d->%d inv=%s/%s" % [str(clicked_start), _orders_after_start, str(clicked_cancel), _linen_before, _linen_after, str(_inv_mid), str(_inv_end)])
	_board6.queue_free()
	await get_tree().process_frame

