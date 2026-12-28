# Godot 4.3 --headless --fixed-fps 60 --path . res://tscn/test/EconLivingMarketTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const B = preload("res://gd/util/EconomyMarketBgUtils.gd")
const S = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const P = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const CITY = C.LOC_KRISTALA
const LINEN = C.GOODS_LINEN
const BLUE = C.ACTOR_BLUE_BANNER

var failed := 0
var passed := 0


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.player_data = {"money": 1000, "goods": [], "team": [], "morale": 60.0}
	WSData.economy_data = {}
	_test_costs()
	await _test_cooperation()
	for scenario in ["default", "cash_crunch", "village_glut"]:
		_test_year(scenario)
	print("ECON_LIVING_MARKET pass=", passed, " fail=", failed)
	get_tree().quit(1 if failed else 0)


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ", label)


func _test_costs() -> void:
	var state := B.reset_state(10)
	P.ensure_1b_state(state)
	var id := C.ACTOR_DELA_CARRIER
	var opts := {"dest_loc": CITY, "origin_loc": C.LOC_DELA, "only_goods_uid": LINEN}
	state.actors[id].stock[LINEN] = 4
	state.actors[C.ACTOR_KRISTALA_HH].stock[LINEN] = 0
	state.actors[C.ACTOR_KRISTALA_HH].cash = 2000
	state.nodes[CITY].deferred_need[LINEN] = 3
	state.nodes[CITY].price_bp[LINEN] = 11250
	state.nodes[C.LOC_DELA].price_bp[LINEN] = 10625
	S.publish_closing_quotes(state, 9)
	_check(not P.evaluate_caravan_trip(state, id, 10, opts).should_depart, "自有货也计成本，价差10不够粮饷")
	state.nodes[C.LOC_DELA].price_bp[LINEN] = 7500
	var plan := P.evaluate_caravan_trip(state, id, 10, opts)
	_check(plan.should_depart and plan.est_profit == 4 * 60 - 45 - plan.food_cost, "同口径利润")
	state.nodes[CITY].price_bp[LINEN] = 7500
	state.actors[C.ACTOR_KRISTALA_HH].stock[LINEN] = 20
	state.actors[C.ACTOR_KRISTALA_DEPOT].stock[LINEN] = 20
	_check(P.evaluate_caravan_trip(state, id, 10, opts) == plan, "当日异地变价和补货不泄漏")
	S.publish_closing_quotes(state, 10)
	_check(not P.evaluate_caravan_trip(state, id, 11, opts).should_depart, "收到新行情后停班")


func _test_cooperation() -> void:
	WSData.system_counter = 20
	var state := B.reset_state(20, "cash_crunch")
	var blue: Dictionary = state.actors[BLUE]
	blue.status = "paused"
	var shop: Dictionary = state.actors[C.ACTOR_KRISTALA_HH]
	var depot: Dictionary = state.actors[C.ACTOR_KRISTALA_DEPOT]
	B._step6_update_offers_and_rumors(state, 20)
	var card: Dictionary = B.get_offers_for_location(CITY)[0]
	if not card.has("joint"):
		_check(false, "自然分单具有合作选择")
		return
	var terms: Dictionary = card.joint
	_check(terms.actor == BLUE and terms.supplier == C.ACTOR_KRISTALA_HH, "蓝旗本地现购")
	var uid: String = terms.uid
	var before := WSData.get_player_money()
	var cash := int(blue.cash)
	var source_cash := int(shop.cash)
	var source_stock := int(shop.stock[uid])
	var order_cash := int(depot.cash)
	_check(not B.execute_offer(card.id, terms.key).ok and blue.cash == cash, "缺货不扣同行钱")
	S.reserve_actor_stock(state, terms.supplier, uid, source_stock)
	_check(not B.execute_offer(card.id, terms.key).ok and WSData.get_player_money() == before, "已预留不可替换或重复交付")
	S.release_actor_stock(state, terms.supplier, uid, source_stock)
	for item in card.need:
		B._add_goods_to_bag(item, int(card.need[item]) - int(item == uid))
	var ui: EconomyBountyBoardInterface = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn").instantiate()
	add_child(ui)
	await get_tree().process_frame
	ui.init(CITY)
	ui.press_tab(EconomyBountyBoardInterface.TAB_MARKET)
	await get_tree().process_frame
	_check(ui.press_market_button_by_text("合交得 %d" % terms.payout), "市集真实合交按钮")
	ui.queue_free()
	_check(WSData.get_player_money() == before + terms.payout and depot.cash == order_cash - card.total_payout, "买方实付与玩家收入")
	_check(blue.cash == cash + terms.share - terms.unit and shop.cash == source_cash + terms.unit and shop.stock[uid] == source_stock - 1, "工匠与蓝旗分账")
	_check(B.verify_invariants(state).ok and not B.execute_offer(card.id, terms.key).ok, "合单守恒且不能重复领取")
	var loaded: Dictionary = bytes_to_var(var_to_bytes(state))
	loaded.actors[C.ACTOR_KRISTALA_HH].stock[uid] = source_stock
	var follow := B._local_trade_terms(loaded, card, 21)
	_check(follow.get("last_day") == 20 and follow.payout == terms.payout + 4, "读档记住上次交易，不叠加让利")
	# 玩家不进城，拥有全套货物的当地商号能用真实库存先完成订单。
	var other := B.reset_state(20, "cash_crunch")
	var merchant: Dictionary = other.actors[BLUE]
	merchant.status = "paused"
	merchant.stock[LINEN] = 2
	merchant.stock[C.GOODS_WAX] = 1
	other.stats.initial_goods = B.get_total_goods(other)
	B._step6_update_offers_and_rumors(other, 20)
	var offer: Dictionary = other.offers[0]
	B._settle_local_competition(other, 21)
	_check(offer.get("done", false) and merchant.stock[LINEN] == 0 and B.verify_invariants(other).ok, "同行独交抢先且守恒")


func _test_year(scenario: String) -> void:
	var state := B.reset_state(0, scenario)
	var peaks := {}
	var floors := {}
	var trading_cities := {}
	var ceiling_days := 0
	var deals := {}
	var plans := 0
	var matches := true
	var wins := 0
	var profit := 0
	var conserved := true
	for day in range(1, 366):
		WSData.system_counter = day
		B.step_days(state, 1)
		conserved = conserved and B.verify_invariants(state).ok
		for offer in state.offers:
			if B._can_share(offer) and not offer.get("done", false) and not B._local_trade_terms(state, offer, day).is_empty():
				deals[offer.id] = true
		if day > 180:
			for city in C.CITY_LOCATIONS:
				for uid in C.CORE_GOODS:
					var key: String = city + uid
					var bp := int(state.nodes[city].price_bp[uid])
					if int(state.nodes[city].daily_traded.get(uid, 0)) > 0:
						trading_cities[city] = true
					ceiling_days += int(bp == C.PRICE_BP_MAX)
					peaks[key] = int(peaks.get(key, 0)) + int(bp == C.PRICE_BP_MAX)
					floors[key] = int(floors.get(key, 0)) + int(bp == C.PRICE_BP_MIN)
		if scenario != "default":
			continue
		for id in C.CARRIER_ACTORS:
			var home: String = C.CARRIER_HOME_CITY[id]
			var destinations: Array = C.CITY_NEIGHBORS[home].filter(func(loc): return loc in C.CITY_LOCATIONS)
			var opts := {"origin_loc": home, "candidate_dests": destinations}
			var copy := state.duplicate(true)
			var plan := P.evaluate_caravan_trip(copy, id, day, opts)
			if not plan.should_depart:
				continue
			var result := P.create_caravan_trip_and_load(copy, id, day, opts)
			plans += 1
			matches = matches and result.ok and plan.est_profit > 0 and plan.est_profit == plan.qty * (plan.est_sell_price - plan.buy_unit_price) - plan.crew_wage - result.trip.food_cost - result.trip.tariff_paid
			if not result.ok:
				continue
			# 每一笔独立推进到货日再调用正式交割，途中其他商号仍会交易。
			var team := {"uid": result.team_uid, "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY,
				P.TEAM_CARAVAN_TRIP_KEY: result.trip_id, P.TEAM_CARAVAN_CARRIER_KEY: id,
				"food_stock_value": 0.0, "team": []}
			B.step_days(copy, plan.one_way_days)
			var arrived := P.on_caravan_arrive_dest(plan.dest_loc, team, copy, {"day": day + plan.one_way_days, "skip_return_buy": true})
			var back := P.on_caravan_return_home(home, team, copy, {"day": day + plan.one_way_days * 2})
			conserved = conserved and arrived.ok and back.ok and B.verify_invariants(copy).ok
			wins += int(back.realized_profit > 0)
			profit += int(back.realized_profit)
	var locked := peaks.values().count(185) + floors.values().count(185)
	print("YEAR ", scenario, " locked=", locked, " ceiling=", ceiling_days, "/7400 joint=", deals.size(), " cities=", trading_cities.size())
	_check(trading_cities.size() == C.CITY_LOCATIONS.size(), scenario + " 各城后半年仍有真实成交")
	_check(conserved, scenario + " 每日钱货守恒")
	_check(locked < 10, scenario + " 长期固定极价少于四分之一")
	_check(not deals.is_empty(), scenario + " 自然出现可合交订单")
	if scenario == "default":
		print("ROUTES plans=", plans, " wins=", wins, " profit=", profit)
		_check(profit > 0 and wins < plans, "允许扑空，同时保持总体正收益")
		_check(matches and plans >= 5, "实车有可装货路线且估算不漏成本")
