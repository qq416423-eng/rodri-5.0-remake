# 主队真实钱包、背包与柜台。库存分配与买断都通过生产脚本。
extends "res://gd/test/EconChecklistSettlementTest.gd"

const Buy = preload("res://gd/util/EconomyLocalPurchaseUtils.gd")
const CLOTH := C.GOODS_LINEN


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.init_player(CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true))
	team = MarketTeam.new()
	WSData.set_player_team_node(team)
	_contracts()
	_spot()
	_competition()
	_expiry()
	_hinterland()
	_locations()
	_salt()
	await _real_buttons()
	WSData.set_player_team_node(null)
	team.free()
	print("LOCAL_PURCHASE pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)


func _here(loc: String) -> void:
	team.is_in_location = true
	team.in_location_code = loc
	GlobalTempData.set_current_location_code(loc)


func _fresh(loc: String = HOME) -> void:
	WSData.system_counter = 1
	state = B.reset_state(1, "default")
	WSData.update_money(5000 - WSData.get_player_money(), true)
	WSData.save_my_goods([])
	_here(loc)


func _spot() -> void:
	_fresh()
	var snapshot := state.duplicate(true)
	var q := Buy.preview(state, HOME, CLOTH)
	_check("询价不会给本地预拨款或占货", snapshot == state and q.spot == 4, str(q))
	team.is_in_location = false
	_check("离开村庄不能隔空购买", not Buy.place(state, q, "spot").ok and state == snapshot)
	_here(HOME)
	WSData.update_money(-4900, true)
	_check("钱不够不扣钱、不新建账本", not Buy.place(state, q, "standard").ok and WSData.get_player_money() == 100 and state == snapshot)
	WSData.update_money(4900, true)
	MARKET.reserve_actor_stock(state, SELLER, CLOTH, 2)
	_check("报价后他人订走部分，旧单失效", not Buy.place(state, q, "spot").ok and WSData.get_player_money() == 5000)
	q = Buy.preview(state, HOME, CLOTH)
	var spot := Buy.place(state, q, "spot")
	_check("现买扣钱入包，不动留用布和已签约的两匹", spot.ok and spot.get("taken") == 2 and B._count_bag_goods(CLOTH) == 2 and WSData.get_player_money() == 5000 - q.price * 2 and MARKET.get_sellable_stock(state, SELLER, CLOTH) == 2 and B.verify_invariants(state).ok, str(spot))
	_check("旧按钮不重复收货", not Buy.place(state, q, "spot").ok)
	var seller: Dictionary = state.local_ledgers[HOME].buyers.weaver
	_check("织机修理木料、公仓口粮均不当货物出售", seller.stock[C.GOODS_TIMBER] == 1 and Buy.preview(state, HOME, C.GOODS_TIMBER).offered == 0)
	_fresh()
	var ledger := DirectUtils.ensure_local_ledger(state, HOME)
	B._move_stock(state.actors[SELLER], ledger.buyers.weaver, CLOTH, 3)
	var cart: Dictionary = state.actors[C.ACTOR_BLUE_BANNER]
	cart.loc = HOME
	q = Buy.preview(state, HOME, CLOTH)
	_check("同地统筹货、织户和有现货的商队显示三个卖家", q.sources.size() == 3 and q.offered == 5, str(q.sources))
	var goods := Buy.place(state, q, "standard")
	_check("多人首轮按真实余货交五件", goods.ok and goods.get("filled") == 5 and goods.get("sellers", {}).size() == 3 and goods.held == 3 * q.price and B.verify_invariants(state).ok, str(goods))
	_check("采购使织户实发三匹工钱", ledger.buyers.weaver.get("worker_cash") == 75 and ledger.get("cloth_shipped") == 3 and ledger.get("wage_day") == 1)
	Evo.on_day_pass(state, 2)
	var history := Evo.market_history(state.local_evolution, HOME)
	_check("日结后成交只在次日算一次发薪交布", history.size() == 1 and history[0].cloth_orders_filled == 3 and history[0].apprentice_paid)
	_check("重复下单不重复扣托管", not Buy.place(state, q, "standard").ok and WSData.get_player_money() == 5000 - q.price * 8)
	_here(DEST)
	var report := MarketMenu.new().navigate({"market_action":"bulk_orders"})
	_check("外地可查收购单但没有远程提货按钮", report.option_content.contains("待提5件") and report.option_list.size() == 1)
	_check("提货与撤单都要本人在原柜台", not Buy.collect(state, HOME, CLOTH).ok and not Buy.cancel(state, HOME, goods.bid_id).ok)
	_here(HOME)
	_check("提走部分货物后还可保留余单", Buy.collect(state, HOME, CLOTH).ok and B._count_bag_goods(CLOTH) == 5 and Buy.preview(state, HOME, CLOTH).own.escrow_cash == q.price * 3)
	var stop := Buy.cancel(state, HOME, goods.bid_id)
	_check("只退未付部分，一单只退一次", stop.ok and stop.refund == 3 * q.price and not Buy.cancel(state, HOME, goods.bid_id).ok and not Buy.collect(state, HOME, CLOTH).ok and B.verify_invariants(state).ok)


func _competition() -> void:
	_fresh()
	var carrier: Dictionary = state.actors[C.ACTOR_BLUE_BANNER]
	carrier.loc = HOME
	B._move_stock(carrier, state.actors[SELLER], CLOTH, 1)
	var price := Buy._ask(state, HOME, CLOTH)
	var rival := MARKET.place_standing_bid(state, C.ACTOR_BLUE_BANNER, HOME, CLOTH, price, 3, 5, 5)
	var q := Buy.preview(state, HOME, CLOTH)
	_check("同价先登记者有优先权", rival.ok and q.competition == 3 and q.spot == 2, str(q))
	var left := Buy.place(state, q, "spot")
	_check("五匹只付五匹，同行三匹主队两匹", left.ok and left.taken == 2 and state.stage2.pickup_ready[HOME][C.ACTOR_BLUE_BANNER][CLOTH] == 3 and B.verify_invariants(state).ok)
	_fresh()
	carrier = state.actors[C.ACTOR_BLUE_BANNER]
	carrier.loc = HOME
	B._move_stock(carrier, state.actors[SELLER], CLOTH, 1)
	MARKET.place_standing_bid(state, C.ACTOR_BLUE_BANNER, HOME, CLOTH, price, 3, 5, 5)
	q = Buy.preview(state, HOME, CLOTH)
	var express := Buy.place(state, q, "express")
	_check("提价可以争取有限现货，但多付的价钱由主队承担", express.ok and express.filled == 5 and express.paid == q.express * 5 and q.express > price and B.verify_invariants(state).ok)
	_fresh()
	carrier = state.actors[C.ACTOR_BLUE_BANNER]
	carrier.loc = HOME
	_check("在场商号可卖货", Buy.preview(state, HOME, CLOTH).offered == 5)
	B._dispatch_transit(state, C.ACTOR_BLUE_BANNER, carrier, HOME, DEST, WAX, 1, 2, 3, 1, {})
	_check("出车后不会因为原地标没变而继续隔空卖余货", Buy.preview(state, HOME, CLOTH).offered == 4 and B.verify_invariants(state).ok)


func _expiry() -> void:
	_fresh()
	var ledger := DirectUtils.ensure_local_ledger(state, HOME)
	var seller: Dictionary = state.actors[SELLER]
	var cart: Dictionary = state.actors[C.ACTOR_BLUE_BANNER]
	B._move_stock(seller, cart, CLOTH, 4)
	var q := Buy.preview(state, HOME, CLOTH)
	var order := Buy.place(state, q, "standard")
	_check("无现货预订，货款留在柜台", order.ok and order.filled == 0 and order.held == q.price * 8 and B.verify_invariants(state).ok)
	_here(DEST)
	B._move_stock(cart, seller, CLOTH, 2)
	B._move_stock(cart, ledger.buyers.weaver, CLOTH, 2)
	var original_bp: int = state.nodes[HOME].price_bp[CLOTH]
	state.nodes[HOME].price_bp[CLOTH] = 13500
	Buy.settle_day(state, 2, true)
	_check("行情高过出价，卖主不会被强买", Buy._pickup_qty(state, HOME, CLOTH) == 0)
	state.nodes[HOME].price_bp[CLOTH] = original_bp
	var copy: Dictionary = bytes_to_var(var_to_bytes(state))
	var cash: int = WSData.get_player_money()
	Buy.settle_day(copy, q.expiry, true)
	_check("副本到期不动真钱包，也不吞托管款", WSData.get_player_money() == cash and B.verify_invariants(copy).ok and copy.stage2.standing_bids[0].escrow_cash == q.price * 4)
	state = bytes_to_var(var_to_bytes(state))
	WSData.economy_data[C.DATA_KEY] = state
	Buy.settle_day(state, q.expiry, true)
	Buy.settle_day(state, q.expiry, true)
	_check("到期最后一户交完再退款，离村也只退款一次", Buy._pickup_qty(state, HOME, CLOTH) == 4 and WSData.get_player_money() == cash + q.price * 4 and B._count_bag_goods(CLOTH) == 0 and B.verify_invariants(state).ok)
	B.compact_state_for_save(state, q.expiry)
	_here(HOME)
	_check("过期单压缩后实货仍可提取，且不能重领", Buy.collect(state, HOME, CLOTH).ok and not Buy.collect(state, HOME, CLOTH).ok and B._count_bag_goods(CLOTH) == 4 and B.verify_invariants(state).ok)


func _hinterland() -> void:
	var loc := "MWVillage0001"
	_fresh(loc)
	var q := Buy.preview(state, loc, CLOTH)
	_check("普通村不显示母城的库存", q.regional and q.spot == 0 and state.actors[C.ACTOR_ALTALIS_HH].stock[CLOTH] > 0)
	var order := Buy.place(state, q, "express")
	_check("村里能够预订本地特产", order.ok and order.held > 0 and order.filled == 0, str(order))
	if not order.ok:
		return
	var baseline := state.duplicate(true)
	# 对照组先从同一份初始状态单独生产，避免通过撤销复制出来的单据动到真钱包。
	baseline.stage2.standing_bids[0].status = "refund_pending"
	B._step3_production_and_wages(baseline, 3)
	var control: int = baseline.actors[C.ACTOR_ALTALIS_HH].stock[CLOTH]
	B._step3_production_and_wages(state, 3)
	Buy.settle_day(state, 3, true)
	_check("一匹留村就少一匹进城，产量不变", control == state.actors[C.ACTOR_ALTALIS_HH].stock[CLOTH] + 1 and baseline.stats.produced == state.stats.produced and Buy._pickup_qty(state, loc, CLOTH) == 1 and B.verify_invariants(state).ok)
	_fresh(loc)
	var deposit := Buy.place(state, Buy.preview(state, loc, CLOTH), "express")
	_here(DEST)
	WSData.system_counter = 10
	B.on_day_pass()
	var delivered := Buy._pickup_qty(state, loc, CLOTH)
	_check("异地过日，农户按新产量凑货并自动退未用款", delivered > 0 and delivered < 8 and Buy._open_at(state, loc).is_empty() and WSData.get_player_money() == 5000 - delivered * int(deposit.held / 8) and B.verify_invariants(state).ok, str([delivered, WSData.get_player_money(), B.verify_invariants(state)]))
	print("HINTERLAND purchased=", delivered, " held=", deposit.held, " wallet=", WSData.get_player_money())


func _locations() -> void:
	_fresh()
	var places := 0
	var snapshot := state.duplicate(true)
	var count := 0
	for loc in C.LOCATION_TO_NODE.keys() + [DirectUtils.LOC_SKAR]:
		if not (DirectUtils.is_city_code(loc) or DirectUtils.is_village_code(loc)):
			continue
		places += 1
		var specialty := Buy._specialty(loc)
		for uid in C.CORE_GOODS:
			var p := Buy.preview(state, loc, uid)
			if not p.is_empty() and p.can_supply and uid == specialty:
				count += 1
	_check("39村、8城及斯卡轮询不改世界账", count == 48 and places == 48 and state == snapshot and B.verify_invariants(state).ok, "可接特产单%d/%d" % [count,places])


func _salt() -> void:
	var loc := "MWVillage0014"
	_fresh(loc)
	var q := Buy.preview(state, loc, C.GOODS_SALT)
	var order := Buy.place(state, q, "standard")
	_check("铁锚村独立盐户按现有余盐交货", order.ok and order.get("filled") == 1 and B.verify_invariants(state).ok, str(order))
	if not order.ok:
		return
	var owner: Dictionary = ROAD.get_1b_readonly(state).subvillages[loc].owner_wallet
	var total := B.get_total_goods(state)
	state.nodes[C.LOC_DELA].price_bp[C.GOODS_SALT] = 10000
	Buy.settle_day(state, 3, true)
	var after := B.get_total_goods(state)
	_check("盐户耗一份余粮才多交一份盐", after[C.GOODS_SALT] == total[C.GOODS_SALT] + 1 and after[C.GOODS_BREAD] == total[C.GOODS_BREAD] - 1 and owner.stock[C.GOODS_BREAD] == 1 and B.verify_invariants(state).ok, str(owner))
	Buy.settle_day(state, 6, true)
	_check("自留口粮不能继续换盐", B.get_total_goods(state) == after)
	_fresh(loc)
	var account: Dictionary = state.actors[C.ACTOR_DELA_HH]
	MARKET.reserve_actor_stock(state, C.ACTOR_DELA_HH, C.GOODS_SALT, account.stock[C.GOODS_SALT])
	_check("已签的城内存盐不能再拨给盐户", Buy.preview(state, loc, C.GOODS_SALT).offered == 0)


func _real_buttons() -> void:
	_fresh()
	var q := Buy.preview(state, HOME, CLOTH)
	var board = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn").instantiate()
	add_child(board)
	await get_tree().process_frame
	board.init(HOME)
	board.press_tab(EconomyBountyBoardInterface.TAB_MARKET)
	await get_tree().process_frame
	for label in ["本地收购与提货", "亚麻布 · 现货4", "现买4件", "支付%d德里" % (4 * q.price)]:
		if not board.press_market_button_by_text(label):
			_check("布告栏能点击 " + label, false)
			break
	_check("真实布告栏现买入包", B._count_bag_goods(CLOTH) == 4 and WSData.get_player_money() == 5000 - 4 * q.price and B.verify_invariants(state).ok)
	_fresh()
	for label in ["本地收购与提货", "亚麻布 · 现货4", "留价，分批凑货", "按市价凑八件", "托管%d德里" % (8 * q.price)]:
		if not board.press_market_button_by_text(label):
			_check("布告栏下单按钮 " + label, false)
			break
	_check("柜台先收四匹，托管剩余四匹的价款", Buy._pickup_qty(state, HOME, CLOTH) == 4 and WSData.get_player_money() == 5000 - 8 * q.price and B.verify_invariants(state).ok)
	for label in ["返回收购", "我的收购单", "办理亚麻布", "提走4件", "查看这笔货", "撤回余单，退%d" % (4 * q.price)]:
		if not board.press_market_button_by_text(label):
			_check("柜台办理按钮 " + label, false)
			break
	_check("从实际收购单提货撤余单，钱货分开结清", Buy.list_orders(state).is_empty() and B._count_bag_goods(CLOTH) == 4 and WSData.get_player_money() == 5000 - 4 * q.price and B.verify_invariants(state).ok)
	board.queue_free()
	await get_tree().process_frame

func _contracts() -> void:
	_fresh(C.LOC_KRISTALA)
	var event := {"kind":"famine", "to_code":C.LOC_KRISTALA, "goods_uid":C.GOODS_BREAD, "start_day":1, "end_day":4, "count":2}
	DirectUtils.sync_event_shortage(state, event, 1)
	state.event_shortage.covered = 1
	DirectUtils.sync_event_shortage(state, event, 2)
	_check("饥荒补缺不重复刷新", DirectUtils._uncovered(state.event_shortage) == 1 and DirectUtils.delayed_lots(state, C.LOC_KRISTALA, C.GOODS_BREAD, 2).size() == 1)
	DirectUtils.sync_event_shortage(state, event, 4)
	_check("撤牌日清除临时缺口", not state.has("event_shortage"))
	var m := preload("res://gd/util/MarketDialogueMenu.gd").new()
	var config := m.navigate({"market_action":"self_caravan_config"})
	for i in range(4):
		config = m.navigate(config.option_list[i])
	var sign: Dictionary = config.option_list[4]
	m.navigate(sign)
	var carts: Dictionary = state.get("player_self_caravans", {}).get("list", {})
	_check("四项定制签约扣费一次", carts.size() == 1 and WSData.get_player_money() == 4350 and B.verify_invariants(state).ok)
	if not carts.is_empty():
		var cart: Dictionary = carts.values()[0]
		_check("定制路线和策略保持", cart.dest_loc == sign.dest and cart.goods_uid == sign.cargo and cart.fixed_contract and cart.directive == "express_sprint")
	var forge := m.navigate({"market_action":"local_evolution_forge"})
	m.navigate(forge.option_list[0])
	m.navigate(forge.option_list[0])
	_check("行会交货且本旬限一批", B._count_bag_goods("oh_sword_0001") == 3 and WSData.get_player_money() == 3000 and B.verify_invariants(state).ok)
	WSData.system_counter = 11
	m.navigate(forge.option_list[0])
	_check("跨旬复工且货款归城", B._count_bag_goods("oh_sword_0001") == 6 and WSData.get_player_money() == 1650 and B.verify_invariants(state).ok)
	_fresh(C.LOC_KRISTALA)
	WSData.system_counter = 31
	B.on_day_pass()
	_check("无人手工注入时车行会竞购提货", int(state.stats.get("carrier_bid_fills", 0)) > 0 and B.verify_invariants(state).ok)
