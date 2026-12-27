# 经营支柱 第四阶段真地图 + 真 UI 端到端测试
#
# 验证：
#   1. 真实 EconomyBountyBoardInterface（合伙商路页签内嵌「佣兵护运」卡）：接真实 1A 实车护运、协商绕路、显示独立团简报
#   2. 真实 EconomyMarketBgUtils.on_world_convoy_arrival 联动护运结算与幂等防重付
#   3. 真实 WagesDetailInterface 混编队单列常备饷 + 雇佣兵租金（含最近到期人数/天数）
#   4. 00B 第四阶段五局对照（和平 / 普通跑商 / 高价值急件 / 战役跨约 / 雇主断款）
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconStage4WorldE2ETest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const S4 = preload("res://gd/util/EconomyStage4MercenaryUtils.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")
const BOUNTY_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")
const WAGES_SCENE: PackedScene = preload("res://tscn/game/interface/ws/WagesDetailInterface.tscn")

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
	_hero["name"] = "第四阶段UI测试"
	WSData.init_player(_hero)
	WSData.system_counter = float(_day)
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.player_data["money"] = _money
	WSData.player_data["team"] = []
	WSData.economy_data = {}
	WSData.wages_info_interval = {"field_wages": 0, "garrison_wages": {}}
	var _st: Dictionary = EconomyMarketBgUtils.reset_state(_day - 1)
	EconomyMarketBgUtils.step_days(_st, 1)
	return _st


func _find_button_by_name(_root: Node, _name: String) -> Button:
	for _child in _root.get_children():
		if _child is Button and _child.name == _name:
			return _child as Button
		var _sub: Button = _find_button_by_name(_child, _name)
		if _sub != null:
			return _sub
	return null


func _collect_labels(_root: Node) -> Array:
	var _out: Array = []
	for _child in _root.get_children():
		if _child is Label and not (_child as Label).text.is_empty():
			_out.append((_child as Label).text)
		_out.append_array(_collect_labels(_child))
	return _out


func _ready() -> void:
	print("=== EconStage4WorldE2ETest START ===")
	await _test_1_bounty_board_escort_ui_and_convoy_arrival()
	await _test_2_wages_detail_ui_mixed_regular_and_v2_mercs()
	_test_tavern_payroll()
	_test_3_five_scenario_comparison()
	print("ECON_STAGE4_WORLD_E2E pass=%d fail=%d" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


func _test_1_bounty_board_escort_ui_and_convoy_arrival() -> void:
	var _st: Dictionary = _reset_world(10, 5000)
	# 建立一笔真实 1A 光村去德拉的在途委托 + 一支独立佣兵团
	var _del_res: Dictionary = P1A.create_delegation_and_load(_st, 10, {"qty": 2, "team_uid": "real_lv_team_01"})
	_check("创建真实1A光村在途货批成功", bool(_del_res["ok"]), str(_del_res))
	S4.register_independent_corps(_st, {
		"id": "corps_ui_01", "captain_name": "德拉护商老队", "home_loc": C.LOC_DELA, "member_count": 4, "treasury_cash": 180,
	})

	var _board = BOUNTY_SCENE.instantiate()
	add_child(_board)
	_board.init(C.LOC_DELA)
	_board.press_tab("partner")
	await get_tree().process_frame

	var _labels_before: Array = _collect_labels(_board)
	var _joined_before: String = " | ".join(_labels_before)
	_check("布告栏合伙页显示「佣兵护运」卡与独立团简报",
		_joined_before.contains("佣兵护运") and _joined_before.contains("德拉护商老队") and _joined_before.contains("180"),
		_joined_before)

	var _accept_btn: Button = _find_button_by_name(_board, "Partner_escort_accept")
	_check("布告栏出现真实车队「接护运」按钮", _accept_btn != null)
	if _accept_btn != null:
		_accept_btn.pressed.emit()
		await get_tree().process_frame

	var _s4: Dictionary = S4.get_stage4_readonly(_st)
	_check("点击「接护运」后真实建约并出现「协商绕路」按钮",
		_s4.get("escorts", {}).size() == 1 and _find_button_by_name(_board, "Partner_escort_detour") != null)

	var _detour_btn: Button = _find_button_by_name(_board, "Partner_escort_detour")
	if _detour_btn != null:
		_detour_btn.pressed.emit()
		await get_tree().process_frame

	var _eid: String = str(_s4["escorts"].keys()[0])
	var _esc: Dictionary = _s4["escorts"][_eid]
	_check("点击「协商绕路」生效并解锁多余预留", bool(_esc.get("detour_agreed", false)))

	# 对照组只在终点提交到站，不伪造集合。正例由 EconEscortMapTest 跟随实车。
	var _m_before_arr: int = WSData.get_player_money()
	var _team_json: Dictionary = {
		"uid": str(_del_res["delegation"]["team_uid"]),
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		P1A.TEAM_DELEGATION_KEY: str(_del_res["delegation"]["id"]),
		"pilot_role": "village_delegate_1a",
	}
	EconomyMarketBgUtils.on_world_convoy_arrival(C.LOC_DELA, _team_json)
	var _m_after_arr1: int = WSData.get_player_money()
	EconomyMarketBgUtils.on_world_convoy_arrival(C.LOC_DELA, _team_json)
	var _m_after_arr2: int = WSData.get_player_money()
	_check("仅终点到站不发钱，重复交接幂等守恒",
		_m_after_arr1 == _m_before_arr and _esc.refund_total == _esc.total_reserved and _m_after_arr2 == _m_after_arr1
		and bool(_esc.get("settled", false)) and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		"m0=%d m1=%d m2=%d esc=%s" % [_m_before_arr, _m_after_arr1, _m_after_arr2, str(_esc)])

	_board.queue_free()
	await get_tree().process_frame


func _test_2_wages_detail_ui_mixed_regular_and_v2_mercs() -> void:
	var _st: Dictionary = _reset_world(5, 30000)
	var _reg: Dictionary = SoldierUtils.generate_repair_simple_json("regular_soldier_0004")
	WSData.add_soldier([_reg])
	_sign_guards()
	WSData.system_counter = 20.0
	WSData.refresh_field_wages()

	var _ui = WAGES_SCENE.instantiate()
	add_child(_ui)
	_ui.init_by_wages_info(WSData.wages_info_interval)
	await get_tree().process_frame

	var _labels: Array = _collect_labels(_ui)
	var _joined: String = " | ".join(_labels)
	_check("军饷详情UI单列随行部队与雇佣兵租金(含最近到期人数/天数)",
		_joined.contains("随行部队") and _joined.contains("雇佣兵租金") and _joined.contains("4人"),
		_joined)

	_ui.queue_free()
	await get_tree().process_frame


func _test_3_five_scenario_comparison() -> void:
	# 00B 第四阶段验收：和平 / 普通跑商 / 高价值急件 / 战役跨约 / 雇主断款五局对照
	# 1) 和平：常备兵 4 人 60 天 = 636，远低于新约佣兵 2,028
	var _st: Dictionary = _reset_world(1, 50000)
	var _o_std: Dictionary = S4.get_v2_offer("wild_soldier_0010", 4, 3, {"today": 1})
	_check("五局-和平：常备636显著优于高价新约2,028", int(_o_std["regular_compare_total"]) < int(_o_std["total_cost"]))

	# 2) 普通跑商（单趟净得 36）：雇4名新约护卫需57趟才回本，小单留给常备兵
	var _small_net: int = 36
	_check("五局-普通跑商：小单单趟净得36不能覆盖新约2,028（需57趟）",
		_small_net < int(_o_std["total_cost"]) and int(ceil(float(int(_o_std["total_cost"])) / float(_small_net))) == 57)

	# 3) 高价值急件（净得 5,000，无替代兵来得及，短雇4人2,028后仍净赚>0）
	var _high_value_margin: int = 5000 - int(_o_std["total_cost"])
	_check("五局-高价值急件：高值急单5,000扣新约2,028仍净得2,972", _high_value_margin == 2972)

	# 4) 战役跨约：老队长已有2趟商约，经原雇主同意+玩家替班后成功改约承接军约
	S4.register_independent_corps(_st, {"id": "corps_cmp", "captain_name": "跨约护卫团", "home_loc": C.LOC_DELA, "member_count": 4, "treasury_cash": 100})
	var _pkg: Dictionary = S4.create_cosponsored_route_package(_st, "corps_cmp", {"trip_count": 2, "days_per_trip": 2, "start_day": 5})
	var _re: Dictionary = S4.request_schedule_reassignment(_st, "corps_cmp", str(_pkg["package"]["id"]), true, "player_cover")
	var _mil: Dictionary = S4.create_military_contract(_st, "corps_cmp", {
		"payer_id": "player", "beneficiary_id": C.ACTOR_DELA_HH, "commander_id": C.ACTOR_DELA_HH,
		"beneficiary_agreed": true, "start_day": 6, "periods": 2, "days_per_period": 10,
		"mobilization_fee": 100, "period_fee": 200, "indemnity_escrow": 100,
	})
	_check("五局-战役跨约：改期换防后成功签下整团军约", bool(_re["ok"]) and bool(_mil["ok"]))

	# 5) 雇主断款：先拒新约、宽限守原阵地、满期撤离（不倒戈），战后回流民用市场
	var _mid: String = str(_mil["mission"]["id"])
	var _d1: Dictionary = S4.handle_military_unpaid_wages(_st, _mid, 1)
	var _d2: Dictionary = S4.handle_military_unpaid_wages(_st, _mid, 1)
	var _done: Dictionary = S4.settle_military_and_return_to_civilian(_st, _mid, 0)
	_check("五局-雇主断款：宽限→撤离不倒戈→结清抚恤回流民用且全账守恒",
		str(_d1["action"]) == "grace_hold_position" and str(_d2["action"]) == "orderly_handoff_withdraw"
		and not bool(_d2["flipped_faction"]) and str(_done["corps_status"]) == "idle"
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

func _sign_guards() -> void:
	GlobalTempData.b_team_dialogue_info = {"npc_uid": "wild_soldier_0010", "soldier_count": 4, "leader_name": "雇佣护卫"}
	DialogueCustomUtils.econ_hire_do_short_hire()


func _test_tavern_payroll() -> void:
	var state := _reset_world(5, 10000)
	for config in [LocationConfig.DEFAULT_GENERATE_MERCENARY_CONFIG, LocationConfig.DEFAULT_NEAR_RESETO_GENERATE_MERCENARY_CONFIG,
			LocationConfig.MARKA_NEAR_KREVUR_GENERATE_MERCENARY_CONFIG, LocationConfig.SHALUK_GENERATE_MERCENARY_CONFIG]:
		for item in config:
			var price := EconomyHireUtils.tavern_offer(item.uid, 1)
			_check("酒馆新约覆盖 " + item.uid, price.get("contract_version", 0) == 2 and price.total_cost > price.regular_compare_total)
	var upfront := int(EconomyHireUtils.tavern_offer("wild_soldier_0010", 4).buyout_total)
	_check("四人直接买断同价入账", upfront == 2304 and EconomyHireUtils.pay_tavern_buyout("wild_soldier_0010", 4, upfront)
		and WSData.get_player_money() == 10000 - upfront and EconomyMarketBgUtils.verify_invariants(state).ok)
	state = _reset_world(5, 10000)
	_sign_guards()
	var contract: Dictionary = EconomyHireUtils.get_hires()[0]
	_check("酒馆实扣1728并签新约", S4.is_v2_contract(contract) and WSData.get_player_money() == 8272)
	var quote := EconomyHireUtils.tavern_offer("wild_soldier_0010", 4)
	_check("买断与短雇报价同源", quote.total_cost == 2028 and quote.buyout_total >= quote.conversion_floor
		and not EconomyHireUtils.pay_tavern_buyout("wild_soldier_0010", 4, 812))
	for day in [20, 40, 60, 65]:
		WSData.system_counter = day
		WSData.maybe_pay_wage()
		EconomyHireUtils.on_day_pass()
		EconomyHireUtils.on_day_pass()
		if day == 20:
			var save := var_to_bytes({"player_data": WSData.player_data, "economy_data": WSData.economy_data, "system_counter": WSData.system_counter, "last_wage_date_counter": WSData.last_wage_date_counter})
			WSData.clear_data()
			WSData.load_save_data(bytes_to_var(save))
			WSData.wages_info_interval = {"field_wages": 0, "garrison_wages": {}}
			state = EconomyMarketBgUtils.get_state()
	_check("跨档发薪到期结清一次", WSData.get_player_money() == 7972 and EconomyHireUtils.get_hires().is_empty()
		and WSData.player_data.team.size() == 1 and WSData.player_data.team[0].uid == CreateCharacterConstants.PLAYER_HERO_CODE
		and EconomyMarketBgUtils.verify_invariants(state).ok, str(WSData.get_player_money()))
	state = _reset_world(5, 1728 * 2 + 20)
	_sign_guards()
	_sign_guards()
	WSData.system_counter = 20
	WSData.maybe_pay_wage()
	EconomyHireUtils.on_day_pass()
	_check("两份合同欠薪只列入历史欠款", WSData.unpaid_wages == 130 and EconomyHireUtils.get_temp_wages_interval() == 0)
	WSData.player_data.money = 1000
	WSData.system_counter = 40
	WSData.maybe_pay_wage()
	EconomyHireUtils.on_day_pass()
	_check("补发不重复扣费", WSData.get_player_money() == 670 and WSData.unpaid_wages == 0
		and S4.get_stage4_readonly(state).merc_wallets["merc_guild_wild_soldier_0010"] == 3806)
	var id: String = EconomyHireUtils.get_hires()[0].id
	DialogueCustomUtils.econ_hire_captain_renew(id)
	_check("续签只改变新增20天", S4.get_v2_rate_for_day(EconomyHireUtils.get_contract_by_id(id), 66) == 30)
	var due := int(S4.preview_v2_convert_to_regular(id).total_due_now)
	DialogueCustomUtils.econ_hire_captain_buyout(id)
	_check("转正按显示价只结清本合同", WSData.get_player_money() == 670 - due and EconomyHireUtils.get_hires().size() == 1 and EconomyMarketBgUtils.verify_invariants(state).ok)
