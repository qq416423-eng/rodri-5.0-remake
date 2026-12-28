# 终极总方案三部分收口验收测试：48处压实守恒、斯卡城独立资金、小屏滚动实点第9/12人、同村共享征兵、商队实资产净利、军师令开关、安全轻骑缠敌、事件驱动连环令与真实30天托管
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const B = preload("res://gd/util/EconomyMarketBgUtils.gd")
const D1 = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")
const CARAVAN = preload("res://gd/util/EconomySelfCaravanUtils.gd")
const SQUAD = preload("res://gd/util/EconomySquadSupplyUtils.gd")
const MOYAN = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
const EVO = preload("res://gd/util/EconomyLocalEvolutionUtils.gd")
const DLG_SCENE = preload("res://tscn/game/interface/DialogueOptionInterface.tscn")

var _pass: int = 0
var _fail: int = 0
var _picked_options: Array = []


func _ready() -> void:
	_test_48_location_compaction_skar_and_invariants()
	_test_small_screen_scroll_and_click_9th_and_12th_hero()
	_test_shared_village_recruit_and_prisoner_food_and_caravan_assets()
	_test_moyan_map_mode_safe_pin_event_chain_and_real_30d()
	print("ECON_FULL_INTEGRATION_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, (" :: " + _detail) if not _detail.is_empty() else "")


func _test_48_location_compaction_skar_and_invariants() -> void:
	var _s: Dictionary = B.build_initial_state(1, "default")
	D1.ensure_skar_local_source(_s, 360)
	for _loc in C.LOCATION_TO_NODE.keys():
		if not _loc.begins_with("MWCastle"):
			D1.ensure_local_ledger(_s, _loc)
	D1.ensure_local_ledger(_s, D1.LOC_SKAR)

	var _bytes_before: int = JSON.stringify(_s).to_utf8_buffer().size()
	B.compact_state_for_save(_s, 1)
	var _bytes_after: int = JSON.stringify(_s).to_utf8_buffer().size()
	var _inv: Dictionary = B.verify_invariants(_s)
	_check("48处全建账(含斯卡城独立周转金)压实后体积大幅下降且严守总账守恒",
		bool(_inv["ok"]) and _bytes_after < _bytes_before and _bytes_after < 60000,
		"before=%d after=%d inv=%s" % [_bytes_before, _bytes_after, str(_inv)])

	# 常规活跃档（克里斯塔拉 + 光村 + 翼村 + 斯卡城）压实后严格低于 25,600 B
	var _s_norm: Dictionary = B.build_initial_state(1, "default")
	D1.ensure_skar_local_source(_s_norm, 360)
	for _loc in [C.LOC_KRISTALA, C.LOC_LIGHT_VILLAGE, C.LOC_WING_VILLAGE, D1.LOC_SKAR]:
		D1.ensure_local_ledger(_s_norm, _loc)
	B.compact_state_for_save(_s_norm, 1)
	var _norm_bytes: int = JSON.stringify(_s_norm).to_utf8_buffer().size()
	_check("常规活跃城村存档压实后严格低于25600字节", _norm_bytes < 25600 and bool(B.verify_invariants(_s_norm)["ok"]), "bytes=%d" % _norm_bytes)


func _on_dlg_choose(_opt: Dictionary) -> void:
	_picked_options.append(str(_opt.get("oname", "")))


func _test_small_screen_scroll_and_click_9th_and_12th_hero() -> void:
	var _dlg = DLG_SCENE.instantiate()
	add_child(_dlg)
	_dlg.connect("choose", _on_dlg_choose)
	var _opt_list: Array = []
	for _i in range(1, 13):
		_opt_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "任命同伴%d" % _i})
	_dlg.init({"option_content": "请选择要任命的英雄", "option_list": _opt_list})
	var _scroll: ScrollContainer = _dlg.v_box_container_node.get_node_or_null("OptionScrollContainer")
	var _inner: VBoxContainer = _scroll.get_node("ScrollOptionVBox") if _scroll != null else null
	_picked_options.clear()
	if _scroll != null and _inner != null and _inner.get_child_count() == 12:
		# 模拟小屏滚动并实际触发第 9 人与第 12 人按钮的 cpressed 信号
		_scroll.scroll_vertical = 240
		var _btn9 = _inner.get_child(8)
		var _btn12 = _inner.get_child(11)
		_btn9.emit_signal("cpressed", _opt_list[8])
		_btn12.emit_signal("cpressed", _opt_list[11])
	_check("小屏滚动后实际点击第9人与第12人按钮均精准回传对应英雄",
		_picked_options.size() == 2 and _picked_options[0] == "任命同伴9" and _picked_options[1] == "任命同伴12",
		str(_picked_options))
	_dlg.queue_free()


func _test_shared_village_recruit_and_prisoner_food_and_caravan_assets() -> void:
	var _s: Dictionary = B.build_initial_state(1, "default")
	var _w1: Dictionary = {"cash": 500}
	var _w2: Dictionary = {"cash": 500}
	# 两队在同一村招兵共用 8 人额度：甲招 5 人，乙想招 5 人只能招剩 3 人，存读档后不恢复额度
	var _r1: Dictionary = SQUAD.consume_village_recruit_quota(_s, C.LOC_LIGHT_VILLAGE, "militia", 5, _w1, 30, 8)
	var _r2: Dictionary = SQUAD.consume_village_recruit_quota(_s, C.LOC_LIGHT_VILLAGE, "militia", 5, _w2, 30, 8)
	var _s_restored: Dictionary = JSON.parse_string(JSON.stringify(_s))
	var _r3: Dictionary = SQUAD.consume_village_recruit_quota(_s_restored, C.LOC_LIGHT_VILLAGE, "militia", 2, _w2, 30, 8)
	_check("两队同村征兵共用兵源额度、按实招扣款且读档不恢复额度",
		int(_r1["recruited"]) == 5 and int(_w1["cash"]) == 350 and int(_r2["recruited"]) == 3
		and int(_w2["cash"]) == 410 and not bool(_r3["ok"]) and int(_r3["recruited"]) == 0)

	# 俘虏耗粮纳入统一口径（20兵+4俘虏 与 拆成 12兵+2俘虏 + 8兵+2俘虏 总耗粮一致）
	var _p_all: Dictionary = {"headcount": 20, "prisoner_count": 4, "food_units": 20}
	var _p1: Dictionary = {"headcount": 12, "prisoner_count": 2, "food_units": 10}
	var _p2: Dictionary = {"headcount": 8, "prisoner_count": 2, "food_units": 10}
	SQUAD.consume_party_food_step(_p_all, 2)
	SQUAD.consume_party_food_step(_p1, 2)
	SQUAD.consume_party_food_step(_p2, 2)
	_check("含俘虏总耗粮拆队前后完全一致",
		is_equal_approx(float(_p_all["total_food_consumed_exact"]), float(_p1["total_food_consumed_exact"]) + float(_p2["total_food_consumed_exact"])))

	# 商队从真实资产实扣车马与现钱，并分离回款与净利
	var _assets: Dictionary = {"carts": 2, "cash": 500}
	var _cfail: Dictionary = CARAVAN.create_hired_caravan_from_assets(_s, _assets, {"leader_name": "阿贵", "carts": 3, "working_cash": 200})
	var _cok: Dictionary = CARAVAN.create_hired_caravan_from_assets(_s, _assets, {"leader_name": "阿贵", "carts": 1, "working_cash": 200, "purchase_cost": 300, "guards": 4, "daily_wage": 12})
	var _cobj: Dictionary = _cok["caravan"]
	_cobj["total_profit"] = 420
	var _np: Dictionary = CARAVAN.compute_caravan_net_profit(_cobj, 2, 0)
	_check("商队实扣真实资产(失败不扣)且回款420与扣成本后净利80清晰分离",
		not bool(_cfail["ok"]) and bool(_cok["ok"]) and int(_assets["carts"]) == 1 and int(_assets["cash"]) == 300
		and int(_np["sales_revenue"]) == 420 and int(_np["net_profit"]) == 80, str(_np))


func _test_moyan_map_mode_safe_pin_event_chain_and_real_30d() -> void:
	var _s: Dictionary = B.build_initial_state(1, "default")
	MOYAN.set_moyan_status(_s, true, true)

	# 1. 手机端【军师令】点选模式开关：未开启透传主角移动；开启点敌弹4令；点空白自动取消
	var _pass_thru: Dictionary = MOYAN.handle_map_tap_in_command_mode(_s, "visible_enemy", "bandit_1")
	MOYAN.enter_map_command_mode(_s, "sq_a")
	var _tap_enemy: Dictionary = MOYAN.handle_map_tap_in_command_mode(_s, "visible_enemy", "bandit_1")
	var _tap_blank: Dictionary = MOYAN.handle_map_tap_in_command_mode(_s, "blank")
	_check("手机端军师令模式开关：关闭透传移动、开启点敌弹指令、点空白取消",
		bool(_pass_thru.get("passthrough_to_player_move", false))
		and bool(_tap_enemy.get("handled_by_moyan", false)) and _tap_enemy.get("actions", []).size() == 4
		and bool(_tap_blank.get("cancelled", false)))

	# 2. 安全轻骑缠敌：先减速 0.65x 不强插战斗；重步到场后同时合战且只结 1 次战利品
	var _cav: Dictionary = {"squad_uid": "sq_cav", "power": 25.0, "distance_to_target": 40.0}
	var _heavy: Dictionary = {"squad_uid": "sq_heavy", "power": 40.0, "distance_to_target": 150.0}
	var _enemy: Dictionary = {"power": 45.0, "alive": true, "in_town": false}
	var _ph1: Dictionary = MOYAN.evaluate_safe_pin_and_simultaneous_engage(_cav, _heavy, _enemy)
	_heavy["distance_to_target"] = 50.0
	var _ph2: Dictionary = MOYAN.evaluate_safe_pin_and_simultaneous_engage(_cav, _heavy, _enemy)
	_check("安全轻骑缠敌先0.65x减速牵制，重步到场同时合战且战利品只结一次",
		str(_ph1["phase"]) == "cav_pinning_slow" and is_equal_approx(float(_ph1["enemy_speed_mult"]), 0.65)
		and str(_ph2["phase"]) == "simultaneous_joint_battle" and int(_ph2["loot_settlements"]) == 1)

	# 3. 事件驱动连环令：错误事件不推进，正确事件推进，触发收手条件立即中止
	MOYAN.create_chained_order(_s, "sq_a", [{"act": "buy_food"}, {"act": "resupply_squad"}, {"act": "garrison"}], "粮紧返航")
	var _bad_ev: Dictionary = MOYAN.advance_chained_order_on_event(_s, "sq_a", {"act": "garrison"})
	var _ok_ev: Dictionary = MOYAN.advance_chained_order_on_event(_s, "sq_a", {"act": "buy_food"})
	var _stop_ev: Dictionary = MOYAN.advance_chained_order_on_event(_s, "sq_a", {"act": "resupply_squad", "stop_condition_triggered": true, "stop_reason": "粮剩1.2天返航"})
	_check("事件驱动连环令：错事件拒绝推进、对事件推进、收手条件即时止损",
		not bool(_bad_ev["ok"]) and bool(_ok_ev["ok"]) and bool(_stop_ev.get("stopped", false)))

	# 4. 真实 30 天放权：有真实买家时依托市场推进零弹窗完成；无买家时不自动虚构收入并保住本金
	var _s_real: Dictionary = B.build_initial_state(1, "default")
	var _r_buy: Dictionary = EVO.run_real_30_day_delegation(_s_real, C.LOC_KRISTALA, {"budget": 600, "protect_floor": 200, "max_unit_price": 150, "has_real_buyers": true})
	var _r_nobuy: Dictionary = EVO.run_real_30_day_delegation(_s_real, C.LOC_WING_VILLAGE, {"budget": 600, "protect_floor": 200, "max_unit_price": 150, "has_real_buyers": false})
	_check("真实30天放权：有买家零弹窗持续经营，无买家零假收入并原样保本停业",
		bool(_r_buy["still_operating"]) and int(_r_buy["daily_confirm_popups"]) == 0
		and not bool(_r_nobuy["still_operating"]) and int(_r_nobuy["ending_cash"]) == 600)
