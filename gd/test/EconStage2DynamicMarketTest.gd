# 经营支柱 第二阶段：动态市场与跨区调节 联合验收测试
#
# 严格对照 docs/经营支柱-v3/00B-第二至六阶段制作细则.md 第二阶段 + 换边收购细则：
#   1) 供求分开（有效付费需求 5/100/220->2；留用/已付未提不可重售；在途不计可售）
#   2) GDScript 与 Rust world_prices 固定输入逐位一致
#   3) 反套利红线（关闭生产同地买空倒卖绝不稳赚；开关页面不变价；无限供货不持续涨价）
#   4) 7 组固定对照（不操作/一次买空/分批购买/开关页面/低预算缺货/真实补货/封路）+ 被挤掉买家下一步行动
#   5) 跨区全成本决策（留在本地 vs 甲/乙城、禁止读取未传回实时异地买单、无利停班）
#   6) 换边收购 / 留价收购（300->60 改价160失败保原序、只买1件退120得180免费取货、同行4局矩阵、现货更便宜）
#   7) 市集货行可读性、真实到货台词门控与存盘压实/旧档兼容
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const P1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const S2 = preload("res://gd/util/EconomyStage2MarketUtils.gd")

var _pass_count: int = 0
var _fail_count: int = 0


func _ready() -> void:
	print("=== EconStage2DynamicMarketTest START ===")
	_test_1_supply_demand_and_reservation()
	_test_2_gdscript_rust_parity()
	_test_3_anti_arbitrage_and_abundant_supply()
	_test_4_seven_scenarios_and_displaced_buyer()
	_test_5_cross_region_costs_and_stale_info()
	_test_6_standing_bid_and_peer_matrix()
	_test_7_ui_readability_and_save_compat()
	_test_bid_lifecycle()
	print("=== EconStage2DynamicMarketTest END: PASS=%d FAIL=%d ===" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


func _assert(_cond: bool, _msg: String) -> void:
	if _cond:
		_pass_count += 1
		print("  PASS %s" % _msg)
	else:
		_fail_count += 1
		push_error("  FAIL %s" % _msg)
		print("  FAIL %s" % _msg)


func _reset_world(_start_day: int = 10, _player_money: int = 1000) -> Dictionary:
	WSData.system_counter = _start_day
	WSData.player_data["money"] = _player_money
	WSData.player_data["goods"] = []
	WSData.economy_data = {}
	var _st: Dictionary = BG.reset_state(_start_day, "default")
	WSData.economy_data[C.DATA_KEY] = _st
	return _st


func _set_actor_stock(_state: Dictionary, _actor_id: String, _uid: String, _qty: int) -> void:
	var _st: Dictionary = _state["actors"][_actor_id]["stock"]
	var _old: int = int(_st.get(_uid, 0))
	var _delta: int = _qty - _old
	_st[_uid] = _qty
	if _delta > 0:
		_state["stats"]["produced"][_uid] = int(_state["stats"]["produced"].get(_uid, 0)) + _delta
	elif _delta < 0:
		_state["stats"]["consumed"][_uid] = int(_state["stats"]["consumed"].get(_uid, 0)) + (-_delta)


func _test_1_supply_demand_and_reservation() -> void:
	var _state: Dictionary = _reset_world(10, 1000)
	# 缺 5 份、单价 100、可花 220 → 有效购买量至多 2
	var _eff: int = S2.compute_effective_payable_demand(5, 100, 220)
	var _eff0: int = S2.compute_effective_payable_demand(5, 100, 90)
	_assert(_eff == 2 and _eff0 == 0, "供求分开：缺5单价100可花220有效购买量=%d(期望2)，可花90=%d(期望0)" % [_eff, _eff0])

	# 留用/寄存库存从可售量中扣除，绝不能再次出售；在途只计 in_transit_qty 不计可售量
	var _dela_hh: Dictionary = _state["actors"][C.ACTOR_DELA_HH]
	_dela_hh["stock"][C.GOODS_SALT] = 6
	var _before_sellable: int = S2.get_sellable_stock(_state, C.ACTOR_DELA_HH, C.GOODS_SALT)
	var _res_ok: bool = S2.reserve_actor_stock(_state, C.ACTOR_DELA_HH, C.GOODS_SALT, 4)
	var _res_over: bool = S2.reserve_actor_stock(_state, C.ACTOR_DELA_HH, C.GOODS_SALT, 3)
	var _after_sellable: int = S2.get_sellable_stock(_state, C.ACTOR_DELA_HH, C.GOODS_SALT)
	_state["in_transit"].append({
		"id": "tr_test_s2",
		"actor": C.ACTOR_DELA_CARRIER,
		"from": C.LOC_IDORA,
		"to": C.LOC_DELA,
		"goods_uid": C.GOODS_SALT,
		"qty": 5,
		"porter_escrow": 0,
		"depart_day": 10,
		"arrive_day": 14,
	})
	var _ledger: Dictionary = S2.get_node_goods_ledger(_state, C.LOC_DELA, C.GOODS_SALT)
	_assert(
		_before_sellable == 6 and _res_ok and not _res_over and _after_sellable == 2
		and int(_ledger["reserved_qty"]) == 4 and int(_ledger["in_transit_qty"]) == 5
		and int(_ledger["sellable_qty"]) == _after_sellable + int(_state["actors"][C.ACTOR_DELA_CARRIER]["stock"].get(C.GOODS_SALT, 0)),
		"库存隔离：留用4件后可售6->2、二次超额预留拦截、在途5件仅计预期不混入可售"
	)


func _test_2_gdscript_rust_parity() -> void:
	var _rows := PackedInt64Array([
		10000, 4, 0, 5, 300, 10000,
		9200, 4, 12, 0, -650, 10500,
		10700, 4, 1, 3, 0, 13200,
		9000, 3, 15, 0, -650, 7700,
		10000, 4, 4, 1, 300, 9999,
		10000, 4, 10, 2, 0, 11000,
	])
	var _res: Dictionary = S2.verify_gdscript_rust_price_parity(_rows, C.PRICE_BP_MIN, C.PRICE_BP_MAX, C.PRICE_BP_MAX_DAILY_STEP)
	_assert(_res.gd.size() == 6, "脚本价格输出六项")
	if _res.has_rust:
		print("  [Parity] gd=", _res.gd, " rust=", _res.rust)
		_assert(_res.match and _res.rust.size() == 6, "原生 Rust 与脚本价格逐位一致")
	else:
		print("  SKIP 未加载 Rust，未进行原生价格对照")


func _test_3_anti_arbitrage_and_abundant_supply() -> void:
	var _state: Dictionary = _reset_world(10, 5000)
	var _khh: Dictionary = _state["actors"][C.ACTOR_KRISTALA_HH]
	_khh["stock"][C.GOODS_SALT] = 6
	var _pre_bp: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_SALT])
	var _pre_price: int = BG.get_node_unit_price(_state, C.LOC_KRISTALA, C.GOODS_SALT)

	# 1) 反复开关页面/查行情不成交：价格零变化
	for _i in range(10):
		var _snap: Dictionary = BG.get_city_market_snapshot(C.LOC_KRISTALA)
		var _r: float = BG.get_price_bridge_ratio(C.LOC_KRISTALA, C.GOODS_SALT)
		assert(not _snap.is_empty() and _r > 0.0)
	var _after_peek_bp: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_SALT])
	_assert(_after_peek_bp == _pre_bp, "防刷价：反复开关市集与查行情10次价格零变动（bp=%d）" % _after_peek_bp)

	# 2) 同地买空再立即倒卖往返（关闭生产与外部事件）：价格不得高于买前基准，且往返无正套利
	var _buy_cost: int = 0
	var _sell_rev: int = 0
	for _cycle in range(3):
		var _bp_before_buy: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_SALT])
		var _unit_buy: int = BG.get_node_unit_price(_state, C.LOC_KRISTALA, C.GOODS_SALT)
		_buy_cost += _unit_buy * 4
		BG.on_player_grocery_trade(C.LOC_KRISTALA, {}, {C.GOODS_SALT: 4})
		# 立即原城倒卖回货架（原版卖出价折算 0.85x，加上对称阻尼后价格不得高于买前）
		BG.on_player_grocery_trade(C.LOC_KRISTALA, {C.GOODS_SALT: 4}, {})
		var _unit_sell: int = int(floor(float(BG.get_node_unit_price(_state, C.LOC_KRISTALA, C.GOODS_SALT)) * 0.85))
		_sell_rev += _unit_sell * 4
		var _bp_after_rt: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_SALT])
		if _bp_after_rt > _bp_before_buy:
			_assert(false, "同日往返抬价漏洞：%d -> %d" % [_bp_before_buy, _bp_after_rt])
			return
	var _rt_bp: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_SALT])
	_assert(_rt_bp <= _pre_bp and _sell_rev < _buy_cost, "反套利红线：同地连续3轮买空立即倒卖 bp=%d<=%d 且净收益=%d<0（绝不无成本稳赚）" % [_rt_bp, _pre_bp, _sell_rev - _buy_cost])

	# 3) 无限供货（持续大量供给）必须回落，绝不持续涨价
	var _state2: Dictionary = _reset_world(10, 5000)
	_state2["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12000
	var _bp_start: int = 12000
	for _d in range(1, 6):
		_set_actor_stock(_state2, C.ACTOR_KRISTALA_HH, C.GOODS_LINEN, 20)
		_state2["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 0
		BG._step4_local_clearing_and_pricing(_state2, 10 + _d)
	var _bp_end: int = int(_state2["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])
	_assert(_bp_end < _bp_start, "反膨胀红线：充足/无限供货5日后布价压力回落（%d -> %d，绝不持续涨价）" % [_bp_start, _bp_end])


func _run_scenario_snapshot(_state: Dictionary, _label: String) -> Dictionary:
	var _lk: Dictionary = S2.get_node_goods_ledger(_state, C.LOC_KRISTALA, C.GOODS_SALT)
	var _ld: Dictionary = S2.get_node_goods_ledger(_state, C.LOC_DELA, C.GOODS_LINEN)
	var _inv: Dictionary = BG.verify_invariants(_state)
	var _out: Dictionary = {
		"label": _label,
		"k_salt_p": int(_lk["unit_price"]),
		"k_salt_s": int(_lk["sellable_qty"]),
		"k_budget": int(_lk["buyer_budget"]),
		"d_linen_p": int(_ld["unit_price"]),
		"d_linen_s": int(_ld["sellable_qty"]),
		"d_budget": int(_ld["buyer_budget"]),
		"inv_ok": bool(_inv["ok"]),
	}
	print("  [7-Case %s] k_salt(p=%d,s=%d,bud=%d) d_linen(p=%d,s=%d,bud=%d) inv=%s" % [
		_label, _out["k_salt_p"], _out["k_salt_s"], _out["k_budget"],
		_out["d_linen_p"], _out["d_linen_s"], _out["d_budget"], str(_out["inv_ok"])
	])
	return _out


func _test_4_seven_scenarios_and_displaced_buyer() -> void:
	# 1) 不操作基线
	var _s1: Dictionary = _reset_world(9, 3000)
	BG.step_days(_s1, 1)
	_set_actor_stock(_s1, C.ACTOR_KRISTALA_HH, C.GOODS_SALT, 3)
	_set_actor_stock(_s1, C.ACTOR_DELA_HH, C.GOODS_SALT, 5)
	BG.step_days(_s1, 10)
	var _r1: Dictionary = _run_scenario_snapshot(_s1, "1_noop")

	# 2) 一次买空（玩家买空克城盐 → 价格抬升 + 被挤掉买家转寻邻城替代来源）
	var _s2: Dictionary = _reset_world(9, 3000)
	BG.step_days(_s2, 1)
	_set_actor_stock(_s2, C.ACTOR_KRISTALA_HH, C.GOODS_SALT, 3)
	_set_actor_stock(_s2, C.ACTOR_DELA_HH, C.GOODS_SALT, 5)
	var _p_before_buyout: int = BG.get_node_unit_price(_s2, C.LOC_KRISTALA, C.GOODS_SALT)
	BG.on_player_grocery_trade(C.LOC_KRISTALA, {}, {C.GOODS_SALT: 3})
	var _p_after_buyout: int = BG.get_node_unit_price(_s2, C.LOC_KRISTALA, C.GOODS_SALT)
	var _disp: Array = S2.get_displaced_buyer_records(_s2, C.LOC_KRISTALA, C.GOODS_SALT)
	BG.step_days(_s2, 10)
	var _r2: Dictionary = _run_scenario_snapshot(_s2, "2_buyout")
	_assert(
		_p_after_buyout > _p_before_buyout and not _disp.is_empty()
		and str(_disp[0].get("action", "")) == "seek_alternative_source" and str(_disp[0].get("alt_loc", "")) != "",
		"情景2 一次买空：盐价抬升(%d->%d)且被挤掉买家记录下一步寻源(%s)" % [_p_before_buyout, _p_after_buyout, str(_disp[0].get("alt_loc", "")) if not _disp.is_empty() else "none"]
	)

	# 3) 分批购买（分 3 天各买 1 件）
	var _s3: Dictionary = _reset_world(9, 3000)
	BG.step_days(_s3, 1)
	_set_actor_stock(_s3, C.ACTOR_KRISTALA_HH, C.GOODS_SALT, 3)
	_set_actor_stock(_s3, C.ACTOR_DELA_HH, C.GOODS_SALT, 5)
	for _d in range(3):
		BG.on_player_grocery_trade(C.LOC_KRISTALA, {}, {C.GOODS_SALT: 1})
		BG.step_days(_s3, 1)
	BG.step_days(_s3, 7)
	var _r3: Dictionary = _run_scenario_snapshot(_s3, "3_batch_buy")

	# 4) 开关页面不成交（应与情景1完全一致）
	var _s4: Dictionary = _reset_world(9, 3000)
	BG.step_days(_s4, 1)
	_set_actor_stock(_s4, C.ACTOR_KRISTALA_HH, C.GOODS_SALT, 3)
	_set_actor_stock(_s4, C.ACTOR_DELA_HH, C.GOODS_SALT, 5)
	for _k in range(5):
		BG.get_city_market_snapshot(C.LOC_KRISTALA)
	BG.step_days(_s4, 10)
	var _r4: Dictionary = _run_scenario_snapshot(_s4, "4_peek_only")
	_assert(_r4["k_salt_p"] == _r1["k_salt_p"] and _r4["d_linen_p"] == _r1["d_linen_p"], "情景4 开关页面不成交与情景1基线完全一致")

	# 5) 低预算缺货（买方现金压低至 300 → 消费力偏紧，有效需求受预算限制）
	var _s5: Dictionary = _reset_world(10, 3000)
	_set_actor_stock(_s5, C.ACTOR_KRISTALA_HH, C.GOODS_SALT, 0)
	var _hh_excess: int = int(_s5["actors"][C.ACTOR_KRISTALA_HH]["cash"]) - 300
	if _hh_excess > 0:
		_s5["actors"][C.ACTOR_KRISTALA_HH]["cash"] = 300
		_s5["actors"][C.ACTOR_DELA_HH]["cash"] = int(_s5["actors"][C.ACTOR_DELA_HH]["cash"]) + _hh_excess
	var _l5_before: Dictionary = S2.get_node_goods_ledger(_s5, C.LOC_KRISTALA, C.GOODS_SALT)
	BG.step_days(_s5, 5)
	var _r5: Dictionary = _run_scenario_snapshot(_s5, "5_low_budget")
	_assert(int(_l5_before["payable_demand"]) < int(_l5_before["real_shortage"]) and _r5["inv_ok"], "情景5 低预算缺货：有效付费需求(%d)<真实缺口(%d)且全图守恒" % [int(_l5_before["payable_demand"]), int(_l5_before["real_shortage"])])

	# 6) 真实补货（到货前不显示“昨天进城”，真实到货后次日才显示且库存回补）
	var _s6: Dictionary = _reset_world(10, 3000)
	_set_actor_stock(_s6, C.ACTOR_KRISTALA_HH, C.GOODS_SALT, 0)
	var _note_before: String = S2.get_arrival_event_note(_s6, C.LOC_KRISTALA, C.GOODS_SALT, 10)
	_s6["in_transit"].append({
		"id": "tr_s6_salt",
		"actor": C.ACTOR_OASIS_GUILD,
		"from": C.LOC_IDORA,
		"to": C.LOC_KRISTALA,
		"goods_uid": C.GOODS_SALT,
		"qty": 4,
		"porter_escrow": 0,
		"depart_day": 10,
		"arrive_day": 11,
	})
	_s6["stats"]["produced"][C.GOODS_SALT] = int(_s6["stats"]["produced"].get(C.GOODS_SALT, 0)) + 4
	BG.step_days(_s6, 1) # day 11 arrives
	BG.step_days(_s6, 1) # day 12 -> yesterday arrived
	var _note_after: String = S2.get_arrival_event_note(_s6, C.LOC_KRISTALA, C.GOODS_SALT, 12)
	var _r6: Dictionary = _run_scenario_snapshot(_s6, "6_real_restock")
	_assert(_note_before == "" and _note_after == "送盐的车昨天进城" and _r6["inv_ok"], "情景6 真实补货：未到货不虚报，真实到货次日准确显示'%s'" % _note_after)

	# 7) 封路（德拉->克里斯塔拉封路冷却期间商队绕开克城，解封后恢复）
	var _s7: Dictionary = _reset_world(10, 3000)
	P1B.ensure_1b_state(_s7)
	P1B.set_route_disruption(_s7, C.LOC_DELA, C.LOC_KRISTALA, 18, "road_blocked")
	var _dec_blocked: Dictionary = S2.evaluate_cross_region_decision(_s7, C.ACTOR_DELA_CARRIER, _s7["actors"][C.ACTOR_DELA_CARRIER], 12)
	var _dest_blocked: String = str(_dec_blocked.get("to_loc", ""))
	BG.step_days(_s7, 10)
	var _r7: Dictionary = _run_scenario_snapshot(_s7, "7_road_blocked")
	_assert(_dest_blocked != C.LOC_KRISTALA and _r7["inv_ok"] and _r1["inv_ok"] and _r2["inv_ok"] and _r3["inv_ok"], "情景7 封路对照：封路期间商队避开克城(实际=%s)且全部7组对照守恒通过" % (_dest_blocked if _dest_blocked != "" else str(_dec_blocked.get("action", "pause"))))


func _test_5_cross_region_costs_and_stale_info() -> void:
	var _state: Dictionary = _reset_world(20, 2000)
	var _cid: String = C.ACTOR_DELA_CARRIER
	var _carrier: Dictionary = _state["actors"][_cid]
	_carrier["loc"] = C.LOC_DELA
	# 记录第 17 天德拉商队在克城见到的旧价（150），第 20 天克城突发实时暴涨到 216
	S2.record_carrier_observed_quote(_state, _cid, C.LOC_KRISTALA, C.GOODS_LINEN, 150, 17)
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 13500 # 实时价 216
	var _known: Dictionary = S2.get_carrier_known_price_info(_state, _cid, C.LOC_DELA, C.LOC_KRISTALA, C.GOODS_LINEN, 20)
	_assert(
		int(_known["price"]) == 150 and int(_known["age_days"]) == 3 and not bool(_known["is_live"]),
		"跨区信息边界：商队绝不偷读未传回的异地当日实时暴涨价(216)，仍用已知旧价(%d, 滞后%d天)" % [int(_known["price"]), int(_known["age_days"])]
	)

	# 所有异地线路都不值时允许停班（pause）
	for _loc: String in C.ALL_NODES:
		for _uid: String in C.CORE_GOODS:
			_state["nodes"][_loc]["price_bp"][_uid] = C.BP_ONE
			S2.record_carrier_observed_quote(_state, _cid, _loc, _uid, int(C.REF_PRICE[_uid]), 18)
	var _dec_flat: Dictionary = S2.evaluate_cross_region_decision(_state, _cid, _carrier, 20)
	_assert(
		str(_dec_flat.get("action", "")) in ["pause", "stay_local"],
		"跨区成本核算：各城平价扣去搬运/粮饷/磨损/消息过期后无利可图，商队允许停班或留本地（action=%s）" % str(_dec_flat.get("action", ""))
	)


func _test_6_standing_bid_and_peer_matrix() -> void:
	# 固定算例（00B 第140行）：现金 300，按 120 留 2 件蜡块 -> 可用 60；改 160 需补 80 失败保旧价与原序；只买 1 件退 120 得 180、免费取货
	var _state: Dictionary = _reset_world(10, 300)
	_set_actor_stock(_state, C.ACTOR_DELA_HH, C.GOODS_WAX, 5)
	var _r_place: Dictionary = S2.place_standing_bid(_state, "player", C.LOC_DELA, C.GOODS_WAX, 120, 2, 12, 15)
	_assert(
		bool(_r_place["ok"]) and int(_r_place["max_escrow"]) == 240
		and int(_r_place["available_cash_after"]) == 60
		and int(_r_place["counter_slot"]) == 1 and int(_r_place["next_payday"]) == 15
		and bool(BG.verify_invariants(_state)["ok"]),
		"换边收购下单：现金300按120留2件蜡块，冻结240剩可用60，返回柜位/截止日/发饷日且守恒"
	)

	var _bid_id: String = str(_r_place["bid_id"])
	var _orig_seq: int = int(_r_place["seq_id"])
	var _r_mod_fail: Dictionary = S2.modify_standing_bid(_state, _bid_id, C.LOC_DELA, 160, 2, 10)
	_assert(
		not bool(_r_mod_fail["ok"]) and str(_r_mod_fail["reason"]) == "insufficient_cash"
		and int(_r_mod_fail["kept_unit_price"]) == 120 and int(_r_mod_fail["kept_seq_id"]) == _orig_seq,
		"换边收购改价失败：改160需补80>60被拒，保留原价120与原排队序(%d)" % _orig_seq
	)

	# 收市只到 1 件可售蜡块 -> 玩家成交 1 件，解冻 120 后可用 180，柜台留 1 件，取货不再付款
	var _r_settle: Dictionary = S2.settle_standing_bids_at_close(_state, C.LOC_DELA, C.GOODS_WAX, C.ACTOR_DELA_HH, 1, 10, 0, [], true)
	var _r_settle_dup: Dictionary = S2.settle_standing_bids_at_close(_state, C.LOC_DELA, C.GOODS_WAX, C.ACTOR_DELA_HH, 1, 10, 0, [], true)
	var _cash_after_settle: int = WSData.get_player_money()
	var _pickup_qty_before: int = S2.get_node_pickup_ready_qty(_state, C.LOC_DELA, C.GOODS_WAX)
	GlobalTempData.set_current_location_code(C.LOC_KRISTALA)
	var remote := S2.pickup_standing_bid_goods(_state, "player", C.LOC_DELA, C.GOODS_WAX)
	_assert(not remote.ok and S2.get_node_pickup_ready_qty(_state, C.LOC_DELA, C.GOODS_WAX) == 1, "异地不能提货")
	GlobalTempData.set_current_location_code(C.LOC_DELA)
	var bag = WSData.player_data.goods
	WSData.player_data.goods = null
	var failed_pick := S2.pickup_standing_bid_goods(_state, "player", C.LOC_DELA, C.GOODS_WAX)
	WSData.player_data.goods = bag
	_assert(not failed_pick.ok and S2.get_node_pickup_ready_qty(_state, C.LOC_DELA, C.GOODS_WAX) == 1, "背包不可写时待提货保留")
	var _r_pick: Dictionary = S2.pickup_standing_bid_goods(_state, "player", C.LOC_DELA, C.GOODS_WAX)
	GlobalTempData.set_current_location_code("")
	var _cash_after_pick: int = WSData.get_player_money()
	_assert(
		bool(_r_settle["ok"]) and (_r_settle["fills"] as Array).size() == 1
		and (_r_settle_dup["fills"] as Array).is_empty()
		and _cash_after_settle == 180 and _pickup_qty_before == 1
		and bool(_r_pick["ok"]) and int(_r_pick["qty"]) == 1 and int(_r_pick["paid"]) == 0
		and _cash_after_pick == 180 and bool(BG.verify_invariants(_state)["ok"]),
		"换边收购收市与取货：只买1件结后可用180、二次结算幂等、柜台留1件免费取走且全图守恒"
	)

	# 同行竞争 4 局矩阵（00B 第141行）：玩家出 120，同行愿出 140；(20/220) x (空柜/满柜) 仅(220, 空柜)一局同行胜
	var _peer_wins: int = 0
	var _matrix: Array = [
		{"cash": 20,  "cap": 2, "expect_peer": false},
		{"cash": 20,  "cap": 1, "expect_peer": false},
		{"cash": 220, "cap": 1, "expect_peer": false},
		{"cash": 220, "cap": 2, "expect_peer": true},
	]
	var _matrix_ok: bool = true
	for _case in _matrix:
		var _ms: Dictionary = _reset_world(10, 300)
		_set_actor_stock(_ms, C.ACTOR_DELA_HH, C.GOODS_WAX, 3)
		_ms["actors"][C.ACTOR_BLUE_BANNER]["cash"] = int(_case["cash"])
		var _p_res: Dictionary = S2.place_standing_bid(_ms, "player", C.LOC_DELA, C.GOODS_WAX, 120, 1, 12, 15, int(_case["cap"]))
		var _peer_res: Dictionary = S2.place_standing_bid(_ms, C.ACTOR_BLUE_BANNER, C.LOC_DELA, C.GOODS_WAX, 140, 1, 12, 15, int(_case["cap"]))
		var _set_res: Dictionary = S2.settle_standing_bids_at_close(_ms, C.LOC_DELA, C.GOODS_WAX, C.ACTOR_DELA_HH, 1, 10, 0, [], true)
		var _fills: Array = _set_res.get("fills", [])
		var _winner: String = str(_fills[0].get("bidder_id", "")) if not _fills.is_empty() else ""
		var _peer_won: bool = _winner == C.ACTOR_BLUE_BANNER
		if _peer_won:
			_peer_wins += 1
		if not bool(_p_res["ok"]) or _peer_won != bool(_case["expect_peer"]):
			_matrix_ok = false
	_assert(_matrix_ok and _peer_wins == 1, "同行竞争4局矩阵：(20/220)x(空柜/满柜) 仅钱够且有空柜一局同行胜出（peer_wins=%d）" % _peer_wins)

	# 若另有现货更便宜，允许直接买现货
	var _s_spot: Dictionary = _reset_world(10, 300)
	_set_actor_stock(_s_spot, C.ACTOR_DELA_HH, C.GOODS_WAX, 4)
	_s_spot["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_WAX] = 9000 # 90 < 120
	var _spot_chk: Dictionary = S2.can_buy_spot_cheaper(_s_spot, C.LOC_DELA, C.GOODS_WAX, 120)
	_assert(bool(_spot_chk["cheaper_spot"]) and int(_spot_chk["spot_price"]) == 90, "现货更便宜检查：本地现货90<留价120时允许直接买现货")


func _test_7_ui_readability_and_save_compat() -> void:
	var _state: Dictionary = _reset_world(10, 1000)
	var _snap: Dictionary = BG.get_city_market_snapshot(C.LOC_DELA)
	var _rows: Array = _snap.get("goods_rows", [])
	var _has_fields: bool = _rows.size() == C.CORE_GOODS.size()
	if _has_fields:
		var _r0: Dictionary = _rows[0]
		_has_fields = _r0.has("sellable_qty") and _r0.has("last_unit_price") and _r0.has("price_reason") and _r0.has("quote_day") and str(_r0.get("arrival_note", "")) == ""
	_assert(_has_fields, "市集货行可读性：返回5种货的可售量/上次价/变化缘由/行情日，且无真实到货时不虚报到货台词")

	# 旧档缺 stage2 键无痛读取 + 存盘压实不删未结留价单
	_state.erase("stage2")
	BG.step_days(_state, 3)
	S2.place_standing_bid(_state, "player", C.LOC_DELA, C.GOODS_WAX, 110, 1, 20, 22)
	BG.compact_state_for_save(_state, 13)
	var _open_after_compact: int = S2.count_open_standing_bids_at(_state, C.LOC_DELA)
	var _json_bytes: int = JSON.stringify(_state).to_utf8_buffer().size()
	_assert(
		_open_after_compact == 1 and _json_bytes < 25600 and bool(BG.verify_invariants(_state)["ok"]),
		"旧档兼容与存盘压实：缺stage2旧档推演正常，压实保留未结留价单，体积=%dB<25600B且守恒" % _json_bytes
	)

func _test_bid_lifecycle() -> void:
	var st := _reset_world(10, 600)
	var loc := C.LOC_DELA
	var uid := C.GOODS_WAX
	var locked := st.duplicate(true)
	var carrier: Dictionary = locked.actors[C.ACTOR_BLUE_BANNER]
	var total := int(carrier.cash)
	carrier.reserved_cash = total
	var bid := S2.place_standing_bid(locked, C.ACTOR_BLUE_BANNER, loc, uid, 140, 1, 12, 15, 2)
	_assert(total >= 140 and not bid.ok and carrier.cash == total, "留价单不能冻结车夫的工钱")
	var a := S2.place_standing_bid(st, "player", loc, uid, 100, 1, 11, 15, 2)
	var b := S2.place_standing_bid(st, "player", loc, uid, 100, 1, 11, 15, 2)
	S2.cancel_standing_bid(st, a.bid_id, loc)
	var c := S2.place_standing_bid(st, "player", loc, uid, 100, 1, 11, 15, 2)
	_assert(c.counter_slot == a.counter_slot and c.counter_slot != b.counter_slot, "撤单只复用空柜位")
	BG.step_days(st, 1)
	_assert(S2.count_open_standing_bids_at(st, loc) == 2 and WSData.get_player_money() == 400, "截止日收市前不提前解冻")
	BG.step_days(st, 1)
	_assert(S2.count_open_standing_bids_at(st, loc) == 0 and WSData.get_player_money() == 600 and BG.verify_invariants(st).ok, "过期仅退一次")
