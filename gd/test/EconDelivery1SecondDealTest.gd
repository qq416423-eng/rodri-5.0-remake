# 经营支柱总任务清单 · 交付 1《水晶之河的第二笔生意》跨系统联合验收
# 同一起点存档分叉三条历史（旁观 / 全卖 / 分单）→ 离场两个市集周期(12天) → 三个反例 → 重逢与第二单抉择
# 运行：godot --headless --fixed-fps 60 --path . res://tscn/test/EconDelivery1SecondDealTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const S2 = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const S6 = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const Story = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
const BOUNTY_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")

var _pass: int = 0
var _fail: int = 0


func _check(_label: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _label)
	else:
		_fail += 1
		printerr("  FAIL ", _label, " :: ", _detail)


func _ready() -> void:
	print("=== EconDelivery1SecondDealTest START ===")
	var _base_snap: Dictionary = _build_common_checkpoint()
	var _res_watch: Dictionary = await _run_branch("watch", _base_snap)
	var _res_solo: Dictionary = await _run_branch("solo", _base_snap)
	var _res_split: Dictionary = await _run_branch("split", _base_snap)
	_verify_three_path_divergence(_res_watch, _res_solo, _res_split)
	_test_counterexamples()
	_test_local_trades_recheck_stock_and_carrier(_base_snap)
	print("ECON_DELIVERY1_SECOND_DEAL pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _build_common_checkpoint() -> Dictionary:
	seed(20261228)
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _hero: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero["name"] = "水晶之河测试"
	WSData.init_player(_hero)
	WSData.system_counter = 14.0
	WSData.player_data["money"] = 1000
	WSData.player_data["team"] = []
	WSData.economy_data = {}

	# 同一起点：建立真实后台市场并推进至第 20 天（sim_ticks>=1，与正常游玩一致），在第 14 天借 60、第 20 天还 60
	var _st: Dictionary = BG.reset_state(19, "cash_crunch")
	BG.step_days(_st, 1)
	var _blue: Dictionary = _st["actors"][C.ACTOR_BLUE_BANNER]
	var _depot: Dictionary = _st["actors"][C.ACTOR_KRISTALA_DEPOT]
	var _khh: Dictionary = _st["actors"][C.ACTOR_KRISTALA_HH]
	_blue["loc"] = C.LOC_KRISTALA
	_blue["status"] = "tight_cash"
	_blue["cash"] = 140
	_blue["stock"][C.GOODS_LINEN] = 1
	_blue["stock"][C.GOODS_WAX] = 0
	_blue["stock"][C.GOODS_TIMBER] = 0
	_depot["cash"] = 900
	_depot["backlog"] = 4
	_depot["stock"][C.GOODS_LINEN] = 0
	_depot["stock"][C.GOODS_WAX] = 0
	_khh["stock"][C.GOODS_LINEN] = 2
	_khh["stock"][C.GOODS_WAX] = 2
	_rebaseline(_st)

	# 路遇借 60（第 14 天）→ 还 60（第 20 天，满足 ECHO_DELAY_DAYS=6）
	EconomyTrade2Utils.trigger_road_event("stranded_merchant", C.LOC_KRISTALA)
	var _r_lend: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
	var _t2_flags: Dictionary = EconomyTrade2Utils._get_state().get("flags", {})
	_check("起点路遇借60成功并记下蓝旗阿岚旧交",
		bool(_r_lend.get("ok", false)) and str(_t2_flags.get("lent_merchant_60_actor", "")) == C.ACTOR_BLUE_BANNER)
	WSData.system_counter = 20.0
	EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", C.LOC_KRISTALA)
	var _r_repay: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
	_check("路遇还60认出阿岚并提示克里斯塔拉车场修篷料",
		bool(_r_repay.get("ok", false)) and str(_r_repay.get("summary", "")).contains("克里斯塔拉")
		and Story.get_alan_priority_hold_until(_st) == 22)

	# 玩家背包自带 2 亚麻布 + 2 蜡块（确保全卖/分单+后续卖蜡都用真实背包货）
	BG._add_goods_to_bag(C.GOODS_LINEN, 2)
	BG._add_goods_to_bag(C.GOODS_WAX, 2)
	BG._step6_update_offers_and_rumors(_st, 20)

	var _init_val: Dictionary = BG.get_second_deal_valuation_snapshot(_st, C.LOC_KRISTALA)
	print("CHECKPOINT_DAY20 player_cash=%d net_worth=%d actors=%s" % [
		int(_init_val["player_cash"]), int(_init_val["net_worth_liquid"]), str(_init_val["actors"])
	])
	_check("分单前统一存档点含光村/翼村/蓝旗/车行/居民完整账目且三账守恒",
		_init_val["actors"].has(C.ACTOR_LIGHT_VILLAGE)
		and _init_val["actors"].has(C.ACTOR_WING_VILLAGE)
		and _init_val["actors"].has(C.ACTOR_BLUE_BANNER)
		and _init_val["actors"].has(C.ACTOR_KRISTALA_DEPOT)
		and _init_val["actors"].has(C.ACTOR_KRISTALA_HH)
		and bool(BG.verify_invariants(_st)["ok"]))

	# 保存为完整序列化快照（字节级克隆，模拟同一起点读档分叉三条历史）
	return {
		"player_data": var_to_bytes(WSData.player_data),
		"economy_data": var_to_bytes(WSData.economy_data),
		"system_counter": WSData.system_counter,
	}


func _restore_checkpoint(_snap: Dictionary) -> Dictionary:
	seed(20261228)
	WSData.player_data = bytes_to_var(_snap["player_data"])
	WSData.economy_data = bytes_to_var(_snap["economy_data"])
	WSData.system_counter = float(_snap["system_counter"])
	return BG.get_state()


func _rebaseline(_st: Dictionary) -> void:
	_st["invariant_initial_cash"] = BG.get_total_cash(_st)
	_st["player_net_cash_out"] = 0
	var _s3: Dictionary = EconomyStage3IntelPeerUtils._get_s3(_st)
	_s3["peer_income"] = 0
	_s3["peer_net_sold"] = {}
	_st["stats"]["initial_goods"] = BG.get_total_goods(_st)
	for _uid: String in C.CORE_GOODS:
		_st["stats"]["produced"][_uid] = 0
		_st["stats"]["consumed"][_uid] = 0
		_st["stats"]["player_net_sold"][_uid] = 0


func _run_branch(_mode: String, _snap: Dictionary) -> Dictionary:
	var _st: Dictionary = _restore_checkpoint(_snap)
	var _ui: EconomyBountyBoardInterface = BOUNTY_SCENE.instantiate()
	add_child(_ui)
	await get_tree().process_frame
	_ui.init(C.LOC_KRISTALA)
	_ui.press_tab(EconomyBountyBoardInterface.TAB_MARKET)
	await get_tree().process_frame

	var _offers0: Array = BG.get_offers_for_location(C.LOC_KRISTALA)
	var _canopy: Dictionary = {}
	for _o in _offers0:
		if str(_o.get("kind", "")) == "kristala_canopy_split":
			_canopy = _o
			break
	_check("[%s] 起点可见阿岚修篷分单与蓝旗自家货位报价" % _mode,
		not _canopy.is_empty() and _canopy.has("joint") and str(_canopy["joint"]["supplier"]) == C.ACTOR_BLUE_BANNER)

	var _wax_followup_sold: bool = false
	var _leftover_linen_offered: bool = false
	if _mode == "solo":
		var _clicked: bool = _ui.press_market_button_by_text("交货收款")
		await get_tree().process_frame
		_check("[solo] 通过布告栏真实点击全卖交货", _clicked)
		for _o2 in BG.get_offers_for_location(C.LOC_KRISTALA):
			if str(_o2.get("kind", "")) == "alan_leftover_linen":
				_leftover_linen_offered = true
	elif _mode == "split":
		var _jpay: int = int(_canopy["joint"]["payout"])
		var _clicked_j: bool = _ui.press_market_button_by_text("合交得 %d" % _jpay)
		await get_tree().process_frame
		_check("[split] 通过布告栏真实点击合交分单", _clicked_j)
		var _has_wax_bid: bool = false
		for _o3 in BG.get_offers_for_location(C.LOC_KRISTALA):
			if str(_o3.get("kind", "")) == "alan_post_split_wax":
				_has_wax_bid = true
		_check("[split] 蓝旗回款腾位后自然挂出真金收蜡报价", _has_wax_bid)
		if _has_wax_bid:
			_wax_followup_sold = _ui.press_market_button_by_text("交货收款")
			await get_tree().process_frame
			_check("[split] 玩家顺势卖出一块蜡给蓝旗且扣蓝旗真钱", _wax_followup_sold)
	# watch 模式不点按钮直接离开

	_ui.queue_free()
	await get_tree().process_frame

	var _day0_val: Dictionary = BG.get_second_deal_valuation_snapshot(_st, C.LOC_KRISTALA)
	var _inv_all_ok: bool = bool(BG.verify_invariants(_st)["ok"])

	# 玩家离场 12 天（跨越 2 个以上市集周期，途中含一次完整存读档）
	for _d in range(1, 13):
		WSData.system_counter = 20.0 + float(_d)
		BG.on_day_pass()
		_st = BG.get_state()
		if _d == 6:
			# 途中存读档检验：绝不重复结算或丢失事实
			var _mid_bytes: PackedByteArray = var_to_bytes(WSData.economy_data)
			WSData.economy_data = bytes_to_var(_mid_bytes)
			_st = BG.get_state()
		if not bool(BG.verify_invariants(_st)["ok"]):
			_inv_all_ok = false
	_check("[%s] 离场12天(含途中存读档)每日资金货物严守守恒" % _mode, _inv_all_ok)

	var _day12_val: Dictionary = BG.get_second_deal_valuation_snapshot(_st, C.LOC_KRISTALA)
	var _brief: Dictionary = Story.get_alan_reunion_brief(_st, C.LOC_KRISTALA)
	var _tpl: Dictionary = Story.get_alan_npc_dialogue_template(C.LOC_KRISTALA)
	var _money_before_reunion: int = WSData.get_player_money()
	# 测试重逢抉择：split 继续合作、solo 换伙伴、watch 拒绝，且绝不重复发交易款
	if _mode == "split":
		DialogueCustomUtils.econ_alan_reunion_choice("partner_alan", C.LOC_KRISTALA)
	elif _mode == "solo":
		DialogueCustomUtils.econ_alan_reunion_choice("switch_partner", C.LOC_KRISTALA)
	else:
		DialogueCustomUtils.econ_alan_reunion_choice("decline", C.LOC_KRISTALA)
	var _money_after_reunion: int = WSData.get_player_money()
	_check("[%s] 重逢对话说清上次供货/当前紧俏/留位态度且选择不重复发交易款" % _mode,
		str(_brief["last_summary"]) != "" and str(_brief["shortage_line"]) != ""
		and _tpl.has("next") and (_tpl["next"]["option_list"] as Array).size() >= 4
		and _money_before_reunion == _money_after_reunion)

	var _blue_after: Dictionary = _st["actors"][C.ACTOR_BLUE_BANNER]
	var _last_outcome: Dictionary = _blue_after.get("last_deal_outcome", {})
	print("BRANCH=%s day0_cash=%d day0_net=%d day12_cash=%d day12_net=%d unsellable=%s blue_mode=%s blue_cash=%d blue_trips=%d depot_done=%s" % [
		_mode,
		int(_day0_val["player_cash"]), int(_day0_val["net_worth_liquid"]),
		int(_day12_val["player_cash"]), int(_day12_val["net_worth_liquid"]),
		str(_day12_val["unsellable_bag_goods"]),
		str(_last_outcome.get("mode", "")),
		int(_blue_after.get("cash", 0)),
		int(_blue_after.get("trips_done", 0)),
		str(Story.evaluate_story_4_two_receipts(_st).get("phase", "")),
	])
	return {
		"mode": _mode,
		"day0": _day0_val,
		"day12": _day12_val,
		"blue_mode": str(_last_outcome.get("mode", "")),
		"blue_trips": int(_blue_after.get("trips_done", 0)),
		"wax_followup_sold": _wax_followup_sold,
		"leftover_linen_offered": _leftover_linen_offered,
		"brief": _brief,
		"produced_bread": int(_st["stats"]["produced"].get(C.GOODS_BREAD, 0)),
		"consumed_bread": int(_st["stats"]["consumed"].get(C.GOODS_BREAD, 0)),
	}


func _verify_three_path_divergence(_w: Dictionary, _s: Dictionary, _p: Dictionary) -> void:
	# 1. 三条路径结果真正分化：旁观=同行自寻上家/自交(peer_self_sourced|peer_solo_filled)，全卖=player_solo，分单=joint_delivery
	_check("三条历史产生不同真实交易史(旁观自交 / 全卖独吃 / 分单合作)",
		str(_w["blue_mode"]) in ["peer_self_sourced", "peer_solo_filled"]
		and str(_s["blue_mode"]) == "player_solo"
		and str(_p["blue_mode"]) == "joint_delivery",
		"watch=%s solo=%s split=%s" % [str(_w["blue_mode"]), str(_s["blue_mode"]), str(_p["blue_mode"])])

	# 2. 全卖当天到手现钱严格高于分单与旁观（避免分单无脑全优），且全卖触发蓝旗余布现售；分单则解锁卖蜡与下轮优先让利
	_check("全卖当天现钱高于分单且触发蓝旗余布现售；分单则解锁卖蜡与下轮优先让利",
		int(_s["day0"]["player_cash"]) > int(_p["day0"]["player_cash"])
		and int(_p["day0"]["player_cash"]) > int(_w["day0"]["player_cash"])
		and bool(_s["leftover_linen_offered"])
		and bool(_p["wax_followup_sold"])
		and bool(_p["brief"]["priority_for_player"])
		and not bool(_s["brief"]["priority_for_player"])
		and not bool(_w["brief"]["priority_for_player"]))

	# 3. 离场 12 天内真实发生生产、家户买粮、商号下一次发车
	_check("离场两个市集周期内三路均真实发生生产、消耗与蓝旗后续发车",
		int(_w["produced_bread"]) > 0 and int(_w["consumed_bread"]) > 0 and int(_w["blue_trips"]) >= 1
		and int(_s["blue_trips"]) >= 1 and int(_p["blue_trips"]) >= 1)


func _test_counterexamples() -> void:
	# 反例 1：只有钱没货（玩家 0 亚麻布）→ 拒绝成交且不扣钱不改账
	var _st1: Dictionary = BG.reset_state(20, "cash_crunch")
	WSData.system_counter = 20.0
	WSData.player_data["money"] = 5000
	WSData.player_data["goods"] = []
	_st1["actors"][C.ACTOR_BLUE_BANNER]["status"] = "paused"
	BG._step6_update_offers_and_rumors(_st1, 20)
	var _off1: Dictionary = BG.get_offers_for_location(C.LOC_KRISTALA)[0]
	var _r1: Dictionary = BG.execute_offer(str(_off1["id"]), "deliver")
	_check("反例1·只有钱没货拒绝交货且钱货不变",
		not bool(_r1.get("ok", true)) and str(_r1.get("reason", "")) == "no_goods" and WSData.get_player_money() == 5000 and bool(BG.verify_invariants(_st1)["ok"]))

	# 反例 2：只有货没钱（买方现金不足 + 分单后蓝旗现金不足跳过收蜡）
	var _st2: Dictionary = BG.reset_state(20, "cash_crunch")
	WSData.system_counter = 20.0
	WSData.player_data["money"] = 1000
	WSData.player_data["goods"] = []
	BG._add_goods_to_bag(C.GOODS_LINEN, 2)
	BG._add_goods_to_bag(C.GOODS_WAX, 2)
	_st2["actors"][C.ACTOR_KRISTALA_DEPOT]["cash"] = 20
	_st2["actors"][C.ACTOR_BLUE_BANNER]["status"] = "paused"
	_rebaseline(_st2)
	BG._step6_update_offers_and_rumors(_st2, 20)
	var _off2: Dictionary = BG.get_offers_for_location(C.LOC_KRISTALA)[0]
	var _r2: Dictionary = BG.execute_offer(str(_off2["id"]), "deliver")
	_check("反例2·只有货买方没钱拒绝假成交且三账守恒",
		not bool(_r2.get("ok", true)) and str(_r2.get("reason", "")) == "buyer_cash" and bool(BG.verify_invariants(_st2)["ok"]))

	# 反例 3：旧路封锁改道（德拉封锁亚麻布后蓝旗改选其他城或避开被封线）
	var _st3: Dictionary = BG.reset_state(20, "default")
	WSData.system_counter = 20.0
	_st3["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 10
	_rebaseline(_st3)
	S6.enact_trade_restriction(_st3, {"type": "blockade", "control_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "start_day": 20, "end_day": 35})
	var _plan3: Dictionary = S2.evaluate_cross_region_decision(_st3, C.ACTOR_BLUE_BANNER, _st3["actors"][C.ACTOR_BLUE_BANNER], 20, true)
	var _hit_blocked: bool = false
	for _c in _plan3.get("candidates", []):
		if str(_c.get("to_loc", "")) == C.LOC_DELA and str(_c.get("goods_uid", "")) == C.GOODS_LINEN:
			_hit_blocked = true
	_check("反例3·旧路被封锁后商号自动避开并改道且守恒", not _hit_blocked and bool(BG.verify_invariants(_st3)["ok"]))


func _test_local_trades_recheck_stock_and_carrier(snapshot: Dictionary) -> void:
	var state := _restore_checkpoint(snapshot)
	var blue: Dictionary = state.actors[C.ACTOR_BLUE_BANNER]
	state.actors[C.ACTOR_KRISTALA_HH].stock[C.GOODS_WAX] = 4
	var offer: Dictionary = BG.get_offers_for_location(C.LOC_KRISTALA)[0]
	var trade := BG.execute_offer(offer.id, offer.joint.key)
	_check("当地有低价蜡时，蓝旗合交后不会向玩家加价收蜡",
		trade.ok and blue.last_deal_outcome.wax_followup == "skipped_cheaper_local")

	state = _restore_checkpoint(snapshot)
	blue = state.actors[C.ACTOR_BLUE_BANNER]
	var buy := {"id": "buy_audit_test", "type": "clearance", "loc": C.LOC_KRISTALA, "seller_actor": C.ACTOR_BLUE_BANNER,
		"qty": 1, "goods_uid": C.GOODS_LINEN, "total_cost": 188, "expire_day": 22}
	var sell := {"id": "sell_audit_test", "type": "split_deal", "loc": C.LOC_KRISTALA, "buyer_actor": C.ACTOR_BLUE_BANNER,
		"need": {C.GOODS_WAX: 1}, "total_payout": 99, "expire_day": 22}
	state.offers.assign([buy, sell])
	blue.loc = C.LOC_DELA
	var cash := WSData.get_player_money()
	var goods := BG._count_bag_goods(C.GOODS_WAX)
	_check("商队离城后原城不显示其单据，旧按钮不能扣货或收钱",
		BG.get_offers_for_location(C.LOC_KRISTALA).is_empty() and not BG.execute_offer(buy.id, "buy").ok
		and not BG.execute_offer(sell.id, "deliver").ok and WSData.get_player_money() == cash and BG._count_bag_goods(C.GOODS_WAX) == goods)
	blue.loc = C.LOC_KRISTALA
	blue.stock[C.GOODS_LINEN] = 0
	_check("售罄即撤清仓单，收购单仍可正常显示",
		BG.get_offers_for_location(C.LOC_KRISTALA).size() == 1)
	blue.status = "suspended_exit"
	_check("歇业后商队退出本地交易", not BG.carrier_available(state, C.ACTOR_BLUE_BANNER)
		and BG.get_offers_for_location(C.LOC_KRISTALA).is_empty())

	var depot_offer := {"kind": "kristala_canopy_split", "buyer_actor": C.ACTOR_KRISTALA_DEPOT, "loc": C.LOC_KRISTALA,
		"partner_actor": C.ACTOR_BLUE_BANNER, "need": {C.GOODS_LINEN: 2}, "total_payout": 600}
	blue.cash = 1000
	state.actors[C.ACTOR_KRISTALA_HH].stock[C.GOODS_LINEN] = 8
	var terms := BG._local_trade_terms(state, depot_offer, 20)
	_check("歇业商队不能借总部代购参与合交，也不能被战时征用",
		terms.get("actor") != C.ACTOR_BLUE_BANNER and not S6.requisition_civilian_transport(state, C.ACTOR_BLUE_BANNER, "pol_test", 20).ok)
