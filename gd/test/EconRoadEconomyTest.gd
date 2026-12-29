# 从同一份已经发车的世界状态开始，对照畅通、受阻、补货和提前恢复。
extends "res://gd/test/EconChecklistSettlementTest.gd"


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.init_player(CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true))
	team = MarketTeam.new()
	WSData.set_player_team_node(team)
	team.is_in_location = true
	team.in_location_code = DEST
	GlobalTempData.set_current_location_code(DEST)
	_reserves()
	_blockage()
	_separate_raids()
	_traffic()
	_workshop()
	WSData.set_player_team_node(null)
	team.free()
	print("ROAD_ECONOMY pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)


func _restore(snapshot: Dictionary, day: int) -> void:
	state = snapshot.duplicate(true)
	WSData.economy_data[C.DATA_KEY] = state
	WSData.system_counter = day


func _settle(day: int) -> void:
	WSData.system_counter = day
	state.last_sim_day = day
	B._step1_settle_arrivals_loans_and_expiries(state, day)


func _reserves() -> void:
	state = B.reset_state(1)
	var village: Dictionary = state.actors[SELLER]
	village.reserved_cash = village.cash
	var timber: int = village.stock[C.GOODS_TIMBER]
	EconomyStage2MarketUtils.reserve_actor_stock(state, SELLER, C.GOODS_TIMBER, timber)
	var local := DirectUtils.ensure_local_ledger(state, HOME)
	_check("首次访问不会动用已签约的周转金和木料", village.cash == village.reserved_cash and village.stock[C.GOODS_TIMBER] == timber and local.buyers.weaver.stock[C.GOODS_TIMBER] == 0 and B.verify_invariants(state).ok)


func _separate_raids() -> void:
	state = B.reset_state(10)
	WSData.system_counter = 11
	var first := {"attacker":"gang", "enemy_name":"河湾匪队", "battle":"first", "goods_uid":WAX, "qty":3}
	ROAD.block_raided_route(state, HOME, DEST, 10, first)
	var lots := DirectUtils.delayed_lots(state, DEST, WAX, 10)
	lots[0].covered = 1
	ROAD.block_raided_route(state, HOME, DEST, 11, first)
	lots = DirectUtils.delayed_lots(state, DEST, WAX, 11)
	_check("同一场遇袭重复回报不重置补缺和封路期限", lots.size() == 1 and DirectUtils._uncovered(lots[0]) == 2 and lots[0].until_day == 12)
	var second := {"attacker":"gang", "enemy_name":"河湾匪队", "trip_id":"second", "goods_uid":C.GOODS_BREAD, "qty":1}
	ROAD.block_raided_route(state, HOME, DEST, 11, second)
	_check("同一伙劫匪在同一路线拦两车，缺货分别登记", DirectUtils.delayed_lots(state, DEST, WAX, 11).size() == 1 and DirectUtils.delayed_lots(state, DEST, C.GOODS_BREAD, 11).size() == 1)
	_check("先遇袭的货物独立到期", DirectUtils.delayed_lots(state, DEST, WAX, 13).is_empty() and DirectUtils.delayed_lots(state, DEST, C.GOODS_BREAD, 13).size() == 1)
	CaravanUtils.clear_raider_routes("gang")
	_check("清剿后同一伙劫匪的两批记录均移除", state.road_raids.is_empty() and not ROAD.is_route_disrupted(state, HOME, DEST, 11))


func _blockage() -> void:
	WSData.system_counter = 10
	state = B.reset_state(10)
	DirectUtils.ensure_local_ledger(state, DEST)
	var blue: Dictionary = state.actors[C.ACTOR_BLUE_BANNER]
	blue.loc = HOME
	blue.stock[WAX] = int(blue.stock.get(WAX, 0)) + 1
	state.stats.initial_goods = B.get_total_goods(state)
	B._dispatch_transit(state, C.ACTOR_BLUE_BANNER, blue, HOME, DEST, WAX, 1, 2, 12, 10, {})
	var batch: String = state.in_transit.back().id
	var stock_before := int(blue.stock[WAX])
	var held := int(state.escrow_cash)
	var snapshot: Dictionary = state.duplicate(true)
	_check("同一批货已发车且脚钱托管", held > 0 and B.verify_invariants(state).ok)
	_settle(12)
	var base := DirectUtils.preview_direct_sell(state, DEST, WAX, 1)
	_check("畅通时卸货并结清脚钱", blue.stock[WAX] == stock_before + 1 and state.escrow_cash == 0 and base.urgency_premium == 0 and B.verify_invariants(state).ok)
	_restore(snapshot, 11)
	ROAD.block_raided_route(state, HOME, DEST, 11, {"attacker":"test_gang","enemy_name":"河湾匪队"})
	_settle(12)
	var delayed: Dictionary = state.in_transit[0]
	_check("受阻时保留原批次、货权和脚钱", delayed.id == batch and delayed.qty == 1 and delayed.arrive_day == 13 and state.escrow_cash == held and state.actors[C.ACTOR_BLUE_BANNER].stock[WAX] == stock_before)
	var suspended := state.duplicate(true)
	var quote := DirectUtils.preview_direct_sell(state, DEST, WAX, 1)
	var elsewhere := DirectUtils.preview_direct_sell(state, C.LOC_VERINDOR, WAX, 1)
	var other := DirectUtils.preview_direct_sell(state, DEST, C.GOODS_BREAD, 1)
	_check("急收只对受影响地点和货种加价", quote.total_payout > base.total_payout and quote.urgency_premium <= base.total_payout * 0.1 and other.urgency_premium == 0 and elsewhere.urgency_premium == 0, str(quote))
	_check("报价不改变世界账或原货物", state == suspended)
	var borrowed := DirectUtils.preview_direct_sell(state, DEST, WAX, 4)
	_check("一件压货不能让所有收购单加价", borrowed.urgency_premium == quote.urgency_premium)
	CaravanUtils.clear_raider_routes("test_gang")
	var stale := DirectUtils.commit_direct_sell(state, DEST, WAX, 1, quote, "", "expired")
	_check("提前通路使原加价报价失效", not stale.ok and DirectUtils.preview_direct_sell(state, DEST, WAX, 1).total_payout == base.total_payout)
	_settle(13)
	_settle(14)
	_check("清路后只卸一次货、只付一次脚钱", state.actors[C.ACTOR_BLUE_BANNER].stock[WAX] == stock_before + 1 and state.escrow_cash == 0 and B.verify_invariants(state).ok)
	_restore(suspended, 12)
	B._add_goods_to_bag(WAX, 1)
	var before := WSData.get_player_money()
	var store: Dictionary = state.local_ledgers[DEST].buyers.depot
	var funds := int(store.cash)
	var sale := DirectUtils.commit_direct_sell(state, DEST, WAX, 1, quote, "", "relief", {"sync_ws_player":true})
	_check("不参战也可按急价补货，钱由原买家实付", sale.ok and WSData.get_player_money() == before + quote.total_payout and store.cash == funds - quote.total_payout and B.verify_invariants(state).ok)
	_check("补缺不复制原货或多付赏钱", state.in_transit[0].qty == 1 and state.in_transit[0].get("covered", 0) == 1 and DirectUtils.preview_direct_sell(state, DEST, WAX, 2).urgency_premium == 0)
	_settle(13)
	_check("封路持续时脚钱仍未付", state.escrow_cash == held and state.in_transit[0].arrive_day == 14)
	_settle(14)
	_check("到期恢复，不依赖剿匪", state.escrow_cash == 0 and B.verify_invariants(state).ok)
	print("ROAD_COMPARISON base=", base.total_payout, " blocked=", quote.total_payout, " held=", held, " delivery_days=12/14/13")


func _traffic() -> void:
	state = B.reset_state(1)
	var carrier_a: Dictionary = state.actors[C.ACTOR_BLUE_BANNER]
	var carrier_b: Dictionary = state.actors[C.ACTOR_DELA_CARRIER]
	for truck in [carrier_a, carrier_b]:
		truck.loc = HOME
		truck.stock[WAX] = int(truck.stock.get(WAX, 0)) + 1
	state.stats.initial_goods = B.get_total_goods(state)
	var day := 1
	for cycle in range(3):
		for route in [[HOME, DEST], [DEST, HOME]]:
			for id in [C.ACTOR_BLUE_BANNER, C.ACTOR_DELA_CARRIER]:
				B._dispatch_transit(state, id, state.actors[id], route[0], route[1], WAX, 1, 2, 8, day, {})
			for wait in range(2):
				day += 1
				_settle(day)
				Evo.on_day_pass(state, day)
	day += 1
	Evo.on_day_pass(state, day)
	var ev := Evo.ensure_evolution_state(state)
	var obs: Dictionary = Evo.market_history(ev, HOME).back()
	_check("两家实车回货可在未访问地点形成货栈", obs.caravans_stopped == 2 and obs.return_freight == 2 and ev.villages[HOME].outcome == "freight_depot" and not state.get("local_ledgers", {}).has(HOME))
	var ledger := DirectUtils.ensure_local_ledger(state, HOME)
	_check("首次到访继承当地经营成果", ledger.get("landmark") == "freight_depot" and B.verify_invariants(state).ok)
	var snapshot: Dictionary = state.duplicate(true)
	Evo.get_location_evolution_summary(HOME, state)
	Evo.on_day_pass(state, day)
	_check("浏览和重复日结不修改地方状态", snapshot == state)
	ROAD.block_raided_route(state, HOME, DEST, day + 1, {"attacker":"test_gang", "enemy_name":"河湾匪队"})
	for d in range(day + 1, day + 3):
		Evo.on_day_pass(state, d)
	_check("短暂停运不抹掉历史", ledger.get("landmark") == "freight_depot")
	Evo.on_day_pass(state, day + 3)
	_check("连续三天误运时缩减经营", ledger.get("landmark") == "suspended")
	for d in range(day + 3, day + 5):
		Evo.record_freight(state, HOME, d, "one", 1, true)
		Evo.record_freight(state, HOME, d, "one", 1, true)
		Evo.on_day_pass(state, d + 1)
		_check("同一车次不能重复计数", Evo.market_history(ev, HOME).back().caravans_stopped == 1 and Evo.market_history(ev, HOME).back().return_freight == 1)
	_check("恢复两次实载回货复业", ledger.get("landmark") == "freight_depot" and Evo.market_history(ev, HOME).front().day > day + 5 - 12)


func _workshop() -> void:
	state = B.reset_state(1)
	var ledger := DirectUtils.ensure_local_ledger(state, HOME)
	var seller: Dictionary = state.actors[SELLER]
	seller.stock[C.GOODS_LINEN] = 0
	seller.stock[C.GOODS_BREAD] = 8
	ledger.buyers.weaver.stock[WAX] = 1
	var lender: Dictionary = state.actors[C.ACTOR_KRISTALA_HH]
	lender.cash -= 900
	seller.cash += 900
	state.stats.initial_goods = B.get_total_goods(state)
	for day in range(2, 13):
		DirectUtils.advance_local_settlement_day(state, HOME, day)
		Evo.on_day_pass(state, day)
	_check("连续实付布单形成织棚", ledger.get("landmark") == "weaving_shed" and ledger.get("worker_meals", 0) > 0 and B.verify_invariants(state).ok, str(ledger.get("worker_meals", 0)))
	var wages := int(ledger.buyers.weaver.worker_cash)
	seller.reserved_cash = seller.cash
	for d in range(13, 19):
		DirectUtils.advance_local_settlement_day(state, HOME, d)
		Evo.on_day_pass(state, d)
	_check("锁定资金不可用来垫付工钱", ledger.get("landmark") == "suspended" and int(ledger.buyers.weaver.worker_cash) <= wages)
	seller.reserved_cash = 0
	lender.cash -= 500
	seller.cash += 500
	for d in range(19, 25):
		DirectUtils.advance_local_settlement_day(state, HOME, d)
		Evo.on_day_pass(state, d)
	_check("村中有钱但布仓积压，不会虚构新单", seller.stock[C.GOODS_LINEN] == 11 and ledger.landmark == "suspended" and "腾仓" in Evo.get_location_evolution_summary(HOME, state))
	team.in_location_code = HOME
	GlobalTempData.set_current_location_code(HOME)
	WSData.system_counter = 24
	state.last_sim_day = 24
	WSData.update_money(5000 - WSData.get_player_money(), true)
	var quote := B.Purchases.preview(state, HOME, C.GOODS_LINEN)
	var trade := B.Purchases.place(state, quote, "four")
	_check("玩家到村收走四匹积布，村仓腾出位置", trade.ok and trade.taken == 4 and seller.stock[C.GOODS_LINEN] == 7 and WSData.get_player_money() == 5000 - trade.paid)
	for d in range(25, 31):
		DirectUtils.advance_local_settlement_day(state, HOME, d)
		Evo.on_day_pass(state, d)
	_check("新交货后不再报旧日积压", "腾仓" not in Evo.get_location_evolution_summary(HOME, state))
	_check("周转恢复后真实订单带动复工", ledger.get("landmark") == "weaving_shed" and B.verify_invariants(state).ok, str(state.local_evolution.villages[HOME]))
