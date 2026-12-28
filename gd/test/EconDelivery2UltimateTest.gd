# 终极总方案 · 交付二联合验收测试：全图村间隔离+斯卡城、自建商队双领队交班、开局基础分队真实给养、小屏第9人滚动与8匹布多户单
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const D1 = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")
const CARAVAN = preload("res://gd/util/EconomySelfCaravanUtils.gd")
const SQUAD = preload("res://gd/util/EconomySquadSupplyUtils.gd")
const DLG_SCENE = preload("res://tscn/game/interface/DialogueOptionInterface.tscn")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_test_village_isolation_and_skar_and_all_locations()
	_test_self_caravan_hired_vs_hero_and_handoff_and_recall()
	_test_opening_squad_food_parity_wages_pursuit_and_9th_hero_scroll()
	_test_multi_household_8_cloth_buy_order()
	print("ECON_DELIVERY2_ULTIMATE_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, (" :: " + _detail) if not _detail.is_empty() else "")


func _test_village_isolation_and_skar_and_all_locations() -> void:
	var _s: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	# 两个共用德拉行情的普通村 MWVillage0011 与 MWVillage0014 严格隔离
	var _v11: Dictionary = D1.ensure_local_ledger(_s, "MWVillage0011")
	var _v14: Dictionary = D1.ensure_local_ledger(_s, "MWVillage0014")
	var _dela: Dictionary = D1.ensure_local_ledger(_s, C.LOC_DELA)
	var _v14_cash_before: int = int(_v14["buyers"]["public_granary"]["cash"])
	var _dela_cash_before: int = int(_dela["buyers"]["public_granary"]["cash"])

	var _c11: Dictionary = D1.commit_direct_sell(_s, "MWVillage0011", C.GOODS_BREAD, 1, {}, "public_granary", "tx_v11")
	_check("两座共用德拉行情的普通村独立记账，一村成交另一村与德拉现钱不动",
		bool(_c11["ok"]) and int(_v14["buyers"]["public_granary"]["cash"]) == _v14_cash_before
		and int(_dela["buyers"]["public_granary"]["cash"]) == _dela_cash_before
		and str(_v11["ref_market_code"]) == C.LOC_DELA and str(_v14["ref_market_code"]) == C.LOC_DELA)

	# 斯卡城独立账本：玩家市场开放，跨海 NPC 商队关闭
	_s["skar_local_source"] = {"cash":600}
	var _skar: Dictionary = D1.ensure_local_ledger(_s, D1.LOC_SKAR)
	var _c_skar: Dictionary = D1.commit_direct_sell(_s, D1.LOC_SKAR, C.GOODS_BREAD, 1, {}, "public_granary", "tx_skar")
	_check("斯卡城开放玩家直卖且跨海NPC商队标记关闭",
		bool(_skar["cross_sea_npc_blocked"]) and bool(_c_skar["ok"]) and str(_skar["ref_market_code"]) == D1.LOC_SKAR)

	# 遍历全大陆 8 城 + 39 村 + 斯卡城全部可初始化独立账本
	var _ok_count: int = 0
	for _loc in C.LOCATION_TO_NODE.keys():
		if _loc.begins_with("MWCity") or _loc.begins_with("MWVillage"):
			var _l: Dictionary = D1.ensure_local_ledger(_s, _loc)
			if str(_l.get("location_code", "")) == _loc and not _l.get("buyers", {}).is_empty():
				_ok_count += 1
	_check("全大陆8城39村（47处）全部登记独立钱货账本", _ok_count == 47, "count=%d" % _ok_count)


func _test_self_caravan_hired_vs_hero_and_handoff_and_recall() -> void:
	# 1. 普通领队无英雄/无封地组队跑商，买家被抢时守底价绝不贱卖
	var _s1: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_s1)
	# 模拟蓝旗抢先供走大车场与公仓，城里只剩杂货铺按 90 收 2 块
	D1.commit_direct_sell(_s1, C.LOC_KRISTALA, C.GOODS_WAX, 1, {}, "depot", "rival_1")
	D1.commit_direct_sell(_s1, C.LOC_KRISTALA, C.GOODS_WAX, 1, {}, "public_granary", "rival_2")

	var _ch: Dictionary = CARAVAN.create_hired_caravan(_s1, {
		"leader_name": "老车夫阿贵",
		"carts": 1,
		"working_cash": 200,
		"owned_cargo": {C.GOODS_WAX: 4},
		"dest_loc": C.LOC_KRISTALA,
		"price_floor": 90,
	})
	var _rh: Dictionary = CARAVAN.run_caravan_trip(_s1, str(_ch["caravan_id"]))
	_check("普通领队无英雄可组队，城里只收2块余2块守底价带回不贱卖",
		bool(_ch["ok"]) and int(_rh["sold_qty"]) == 2 and int(_rh["remaining_qty"]) == 2)

	# 断路检查：保住人货返回
	var _rb: Dictionary = CARAVAN.run_caravan_trip(_s1, str(_ch["caravan_id"]), {"road_blocked": true})
	_check("普通领队遇断路保住人货返回", bool(_rb.get("aborted_road_blocked", false)) and int(_rb["remaining_qty"]) == 2)

	# 2. 英雄分队带队：同一处城里只收2块，英雄绕道光村多卖1块并揽2匹回程托运布，再交班给普通领队
	var _s2: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_s2)
	D1.commit_direct_sell(_s2, C.LOC_KRISTALA, C.GOODS_WAX, 1, {}, "depot", "rival_1b")
	D1.commit_direct_sell(_s2, C.LOC_KRISTALA, C.GOODS_WAX, 1, {}, "public_granary", "rival_2b")
	var _c2: Dictionary = CARAVAN.create_hired_caravan(_s2, {
		"leader_name": "临时车夫",
		"carts": 1,
		"working_cash": 200,
		"owned_cargo": {C.GOODS_WAX: 4},
		"dest_loc": C.LOC_KRISTALA,
		"price_floor": 90,
	})
	var _squad: Dictionary = {"hero_uid": "hero_001", "hero_name": "阿岚", "status": "idle"}
	var _asg: Dictionary = CARAVAN.assign_hero_squad_to_caravan(_s2, str(_c2["caravan_id"]), _squad, "steady_profit")
	var cloth: Dictionary = _s2.local_ledgers[C.LOC_LIGHT_VILLAGE].buyers.weaver.stock
	_check("织户原有一匹布",cloth[C.GOODS_LINEN]==1)
	var _rhero: Dictionary = CARAVAN.run_caravan_trip(_s2, str(_c2["caravan_id"]))
	_check("英雄带队绕道光村多售1块蜡并按实际库存托运一匹布",
		bool(_asg["ok"]) and int(_rhero["sold_qty"]) == 3 and int(_rhero["freight_taken"]) == 1 and cloth[C.GOODS_LINEN]==0
		and str(_rhero["detoured_to"]) == C.LOC_LIGHT_VILLAGE)

	# 英雄开路交班给普通领队，英雄回空闲巡逻，原车保留熟路备选站与未完托运
	var _ho: Dictionary = CARAVAN.handoff_hero_to_hired_leader(_s2, str(_c2["caravan_id"]), _squad, "老车夫周叔")
	_check("英雄开路交班普通领队，保留熟路与托运合同且英雄恢复巡逻",
		bool(_ho["ok"]) and str(_squad["status"]) == "idle" and str(_ho["backup_loc"]) == C.LOC_LIGHT_VILLAGE
		and int(_ho["consigned_preserved"]) == 1)

	# 遇袭扣损不凭空补回 + 未交割托运阻断强拆 + 正常单队召回不重复退钱
	var _raid: Dictionary = CARAVAN.apply_caravan_raid(_s2, str(_c2["caravan_id"]), C.GOODS_WAX, 1, 50)
	var _rec_block: Dictionary = CARAVAN.recall_caravan(_s2, str(_c2["caravan_id"]), _squad, false)
	var _rec_ok: Dictionary = CARAVAN.recall_caravan(_s2, str(_c2["caravan_id"]), _squad, true)
	var _rec_dup: Dictionary = CARAVAN.recall_caravan(_s2, str(_c2["caravan_id"]), _squad, true)
	_check("商队遇袭按实扣损、召回先核托运且绝不重复退钱",
		int(_raid["lost_goods"]) == 1 and str(_rec_block["reason"]) == "pending_consigned_handoff_required"
		and bool(_rec_ok["ok"]) and not bool(_rec_dup["ok"]) and int(_rec_dup["returned_cash"]) == 0)


func _test_opening_squad_food_parity_wages_pursuit_and_9th_hero_scroll() -> void:
	# 1. 开局无墨言即可任命 12 名候选英雄（过滤 mod_ 与主角）
	var _cands: Array = []
	for _i in range(1, 13):
		_cands.append({"uid": "hero_%02d" % _i, "name": "同伴%d" % _i, "busy": false, "captured": false})
	_cands.append({"uid": "mod_hero_0002", "name": "墨言", "busy": false})
	var _app: Dictionary = SQUAD.can_appoint_basic_squad(_cands, false)
	_check("无墨言开局即可任命分队且12名候选全数保留不截断",
		bool(_app["can_appoint"]) and not bool(_app["requires_moyan"]) and int(_app["eligible_count"]) == 12)

	# 2. 同人数（40人）行军两天（4个半天）：不拆队 vs 拆成 25+15 两队总耗粮严格一致
	var _whole: Dictionary = {"headcount": 40, "wounded_count": 0, "food_units": 30, "food_fraction_acc": 0.0}
	var _part_a: Dictionary = {"headcount": 25, "wounded_count": 0, "food_units": 20, "food_fraction_acc": 0.0}
	var _part_b: Dictionary = {"headcount": 15, "wounded_count": 0, "food_units": 10, "food_fraction_acc": 0.0}
	for _step in range(4):
		SQUAD.consume_party_food_step(_whole, 1)
		SQUAD.consume_party_food_step(_part_a, 1)
		SQUAD.consume_party_food_step(_part_b, 1)
	var _whole_used: float = float(_whole["total_food_consumed_exact"])
	var _split_used: float = float(_part_a["total_food_consumed_exact"]) + float(_part_b["total_food_consumed_exact"])
	_check("40人行军2天不拆队与拆两队总耗粮严格一致",
		is_equal_approx(_whole_used, _split_used) and int(_whole["food_units"]) == (int(_part_a["food_units"]) + int(_part_b["food_units"])),
		"whole=%.2f split=%.2f" % [_whole_used, _split_used])

	# 3. 回程粮线与自动买粮（只动本地可售余量，留 1 袋保底粮不买绝）
	var _rt: Dictionary = SQUAD.evaluate_return_trip_rations(40, 12.0, 1.0, 2.0, 1.0)
	_check("回程粮线准确报出缺粮1.0天", is_equal_approx(float(_rt["shortfall_days"]), 1.0) and str(_rt["summary"]).find("还缺1.0天粮") >= 0)
	var _s_buy: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	var _sq_buy: Dictionary = {"cash": 500, "food_units": 2, "carry_cap": 20, "carry_used": 0}
	var _ab: Dictionary = SQUAD.auto_buy_rations_at_location(_s_buy, C.LOC_KRISTALA, _sq_buy, 10, 110)
	_check("路过城村限价自动买粮留1袋保底粮不买绝", bool(_ab["ok"]) and int(_ab["bought"]) == 2 and int(_ab["remaining_local_bread"]) == 1)

	# 4. 统一军饷防重（同一士兵同时出现在主队与借调记录中只结一次）
	var _sold: Dictionary = {"soldier_instance_id": "sol_99", "wage": 12}
	var _pay: Dictionary = SQUAD.settle_unified_payroll([
		{"id": "main", "soldiers": [_sold, {"soldier_instance_id": "sol_100", "wage": 8}]},
		{"id": "squad_a", "soldiers": [_sold]},
	], 7)
	_check("统一军饷同周期不跨队重复结算", int(_pay["total_wage"]) == 20 and int(_pay["unique_soldiers_paid"]) == 2)

	# 5. 队长追击前取舍：弱敌诱敌不离车追击；副手技能不叠加
	var _pursue_decoy: Dictionary = SQUAD.evaluate_captain_pursuit(
		{"order": "escort_caravan", "power": 40.0, "food_days": 3.0, "return_days": 1.0},
		{"power": 10.0, "threatening_protected": false},
		{"distance_from_squad": 20.0}
	)
	_check("护商队长识破弱敌诱饵不离车远追", not bool(_pursue_decoy["pursue"]) and str(_pursue_decoy["action"]) == "stay_with_protected")

	# 6. 小屏 12 名候选英雄在 DialogueOptionInterface 中自动启用 ScrollContainer 可点第 9 人及第 12 人
	var _dlg = DLG_SCENE.instantiate()
	add_child(_dlg)
	var _opt_list: Array = []
	for _i in range(1, 13):
		_opt_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "任命同伴%d" % _i})
	_dlg.init({"option_content": "请选择要任命的英雄", "option_list": _opt_list})
	var _scroll = _dlg.v_box_container_node.get_node_or_null("OptionScrollContainer")
	var _btn_count: int = _scroll.get_node("ScrollOptionVBox").get_child_count() if _scroll != null else 0
	_check("小屏12名候选英雄自动启用ScrollContainer且第9人与第12人全部可点", _scroll != null and _btn_count == 12, "btn_count=%d" % _btn_count)
	_dlg.queue_free()


func _test_multi_household_8_cloth_buy_order() -> void:
	var _s: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	var ledger := D1.ensure_local_ledger(_s,C.LOC_LIGHT_VILLAGE)
	var payer: Dictionary = _s.actors[C.ACTOR_BLUE_BANNER]
	payer.loc = C.LOC_LIGHT_VILLAGE
	payer.cash = 2000
	for id in ["hh_1","hh_2"]:
		ledger.buyers[id] = {"role":"households","present":true,"cash":0,"stock":{C.GOODS_LINEN:3}}
	var _ord: Dictionary = SQUAD.create_multi_household_buy_order(_s, C.LOC_LIGHT_VILLAGE, C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN, 8, 160, 5,C.ACTOR_BLUE_BANNER)
	var _oid: String = str(_ord["order_id"])

	_check("托管已扣款，假卖家不能交货",payer.cash==720 and not SQUAD.deliver_to_buy_order(_s,_oid,"nonexistent",8,2).ok)
	# 第 3 天农户甲交 3 匹，余单仍保持 open
	var _d1: Dictionary = SQUAD.deliver_to_buy_order(_s, _oid, "hh_1", 3, 3)
	# 第 5 天到期日：先让最后一户交 2 匹，再统一退还剩余 3 匹托管款 (3 * 160 = 480)
	var _eod: Dictionary = SQUAD.settle_buy_order_end_of_day(_s, _oid, 5, [{"seller_id": "hh_2", "qty": 2}])
	# 错地提货被拒，正确提货地一次提 5 匹且不能重提
	var _wrong: Dictionary = SQUAD.pickup_buy_order_goods(_s, _oid, C.LOC_KRISTALA)
	var _ok_pick: Dictionary = SQUAD.pickup_buy_order_goods(_s, _oid, C.LOC_LIGHT_VILLAGE)
	var _dup_pick: Dictionary = SQUAD.pickup_buy_order_goods(_s, _oid, C.LOC_LIGHT_VILLAGE)
	_check("8匹布多户单：到期日先结最后一户再退余款480、错地提货被拒、提货凭据仅用一次",
		bool(_d1["ok"]) and int(_eod["filled_qty"]) == 5 and int(_eod["refunded"]) == 480
		and str(_eod["status"]) == "expired" and not bool(_wrong["ok"]) and int(_ok_pick["picked_up"]) == 5
		and not bool(_dup_pick["ok"]))

	# 无人交货日到期自动全退
	var _ord2: Dictionary = SQUAD.create_multi_household_buy_order(_s, C.LOC_LIGHT_VILLAGE, C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN, 4, 150, 6,C.ACTOR_BLUE_BANNER)
	var _eod2: Dictionary = SQUAD.settle_buy_order_end_of_day(_s, str(_ord2["order_id"]), 6, [])
	_check("无人交货到期日自动全额退还托管款600", int(_eod2["refunded"]) == 600 and payer.cash==1200 and ledger.buyers.hh_1.cash==480 and ledger.buyers.hh_2.cash==320 and str(_eod2["status"]) == "expired")

	var high := EconomyMarketBgUtils.build_initial_state(1)
	var cart := CARAVAN.create_hired_caravan(high,{"leader_name":"测试","working_cash":50,"price_floor":999,"owned_cargo":{C.GOODS_WAX:4}})
	CARAVAN.assign_hero_squad_to_caravan(high,cart.caravan_id,{"hero_uid":"A"})
	var result := CARAVAN.run_caravan_trip(high,cart.caravan_id)
	_check("英雄绕道也必须遵守底价",result.sold_qty==0 and result.remaining_qty==4)
