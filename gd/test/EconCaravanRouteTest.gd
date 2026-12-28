extends "res://gd/test/EconStage6StateFinanceWarTest.gd"

const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const P = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const S2 = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const HOME := C.LOC_DELA
const DEST := C.LOC_KRISTALA
const CART := C.ACTOR_DELA_CARRIER
const GOODS := C.GOODS_LINEN
const HH := C.ACTOR_DELA_HH
const OPTS := {"origin_loc": HOME, "dest_loc": DEST, "goods_uid": GOODS, "qty": 4,
	"crew_wage": 40, "skip_travel_food": true, "allow_speculative": true}


func _ready() -> void:
	_reset_world()
	var old := {"px": {HOME: {GOODS: [9300, S2.REASON_SHORTAGE_UP]}}}
	_check("旧存档保留旧价和原因", S2._price_change(old, HOME, GOODS) == Vector2i(9300, S2.REASON_SHORTAGE_UP))
	_limits()
	_tax()
	_freight()
	_background()
	_mixed_budget()
	_route_parity()
	for mode in ["free", "blockade", "tariff"]:
		_return_buy(mode)
	print("CARAVAN_ROUTE pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)


func _setup() -> Dictionary:
	var s := BG.reset_state(10)
	P.ensure_1b_state(s)
	for loc in [HOME, DEST]:
		S6.ensure_city_treasury(s, loc)
	var cart: Dictionary = s.actors[CART]
	cart.cash = 2000
	for uid in C.CORE_GOODS:
		cart.stock[uid] = 0
	cart.stock[GOODS] = 4
	s.actors[HH].stock[GOODS] = 10
	var buyer: Dictionary = s.actors[C.ACTOR_KRISTALA_HH]
	buyer.stock[GOODS] = 0
	buyer.cash = 3000
	buyer.stock[C.GOODS_TIMBER] = 10
	s.nodes[DEST].price_bp[C.GOODS_TIMBER] = 7000
	s.nodes[DEST].deferred_need[GOODS] = 4
	S2.record_carrier_observed_quote(s, CART, HOME, C.GOODS_TIMBER, 300, 10)
	s.invariant_initial_cash = BG.get_total_cash(s)
	s.stats.initial_goods = BG.get_total_goods(s)
	return s


func _rule(s: Dictionary, loc: String, kind: String, goods: String = GOODS) -> void:
	S6.enact_trade_restriction(s, {"type": kind, "control_location": loc,
		"goods_uids": [goods], "tariff_rate": 0.1, "start_day": 10, "end_day": 20})


func _limits() -> void:
	var s := _setup()
	s.actors[CART].loc = C.LOC_ALTALIS
	_check("异地商队不能从总部发车", not P.evaluate_caravan_trip(s, CART, 10, OPTS).should_depart)
	s.actors[CART].loc = HOME
	s.actors[CART].capacity = 2
	_check("按实际车容量限量", P.evaluate_caravan_trip(s, CART, 10, OPTS).get("qty", 0) == 2)
	_rule(s, HOME, "blockade")
	_check("封锁到期恢复", P.evaluate_caravan_trip(s, CART, 21, OPTS).should_depart)
	var order := P.create_caravan_trip_and_load(s, CART, 10, OPTS)
	_check("封锁阻止装车并保留工钱", not order.ok and s.in_transit.is_empty() and s.actors[CART].get("reserved_cash", 0) == 0)


func _tax() -> void:
	var s := _setup()
	var price := BG.get_node_unit_price(s, HOME, GOODS)
	var unit := floori(price * 0.1)
	var base := P.evaluate_caravan_trip(s, CART, 10, OPTS)
	_rule(s, HOME, "tariff")
	_rule(s, DEST, "tariff")
	var city := S6.ensure_city_treasury(s, HOME)
	var other := S6.ensure_city_treasury(s, DEST)
	var after := P.evaluate_caravan_trip(s, CART, 10, OPTS)
	_check("预估扣除两端关税且预览不动账", after.est_profit == base.est_profit - unit * 8 and city.treasury_cash == 0)
	s.actors[CART].cash = 40 + unit * 2
	_check("自带货也要留出工钱和关税", P.evaluate_caravan_trip(s, CART, 10, OPTS).get("qty", 0) == 1)
	s.actors[CART].cash = 2000
	var order := P.create_caravan_trip_and_load(s, CART, 10, OPTS)
	_check("发车按件分缴两地且账目守恒", order.ok and s.actors[CART].cash == 2000 - unit * 8 and city.treasury_cash == unit * 4 and other.treasury_cash == unit * 4 and BG.verify_invariants(s).ok)
	if not order.ok:
		return
	BG.compact_state_for_save(s, 11)
	WSData.load_save_data(bytes_to_var(var_to_bytes({"system_counter": 11, "player_data": WSData.player_data, "economy_data": WSData.economy_data})))
	s = BG.get_state()
	var team := _team(order)
	var arrival := P.on_caravan_arrive_dest(DEST, team, s, {"day": 12, "skip_return_buy": true})
	var result := P.on_caravan_return_home(HOME, team, s, {"day": 14})
	_check("读档归队后净利包含两端税款", result.ok and arrival.ok and result.realized_profit == arrival.gross - arrival.sold_qty * price - 40 - unit * 8 and BG.verify_invariants(s).ok, str(result.get("realized_profit")))


func _team(order: Dictionary) -> Dictionary:
	return {"uid": order.team_uid, "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY,
		P.TEAM_CARAVAN_TRIP_KEY: order.trip_id, P.TEAM_CARAVAN_CARRIER_KEY: CART}


func _freight() -> void:
	for mode in ["blockade", "overload", "self", "tariff"]:
		var s := _setup()
		var owner := CART if mode == "self" else HH
		if mode in ["blockade", "tariff"]:
			_rule(s, HOME, mode)
		var before: int = s.actors[owner].cash
		var order := P.create_freight_consignment_trip(s, CART, owner, HOME, DEST, GOODS, 5 if mode == "overload" else 2, 30, 10, 10)
		if mode == "tariff":
			var tax := floori(BG.get_node_unit_price(s, HOME, GOODS) * 0.1) * 2
			_check("代运由货主缴税，商队只收运费", order.ok and s.actors[owner].cash == before - 30 - tax and s.actors[CART].cash == 2030 and BG.verify_invariants(s).ok)
		else:
			_check("拒绝无效代运 " + mode, not order.ok and s.actors[owner].cash == before and s.in_transit.is_empty())


func _return_buy(mode: String) -> void:
	var s := _setup()
	s.actors[CART].capacity = 1
	s.actors[CART].stock[GOODS] = 1
	s.stats.initial_goods = BG.get_total_goods(s)
	if mode != "free":
		_rule(s, DEST, mode, C.GOODS_TIMBER)
	var opts := OPTS.duplicate()
	opts.qty = 1
	var order := P.create_caravan_trip_and_load(s, CART, 10, opts)
	var team := _team(order)
	var arrival := P.on_caravan_arrive_dest(DEST, team, s, {"day": 12})
	var trip: Dictionary = order.trip
	var qty := 0 if mode == "blockade" else 1
	var price := BG.get_node_unit_price(s, DEST, C.GOODS_TIMBER)
	var tax := floori(price * 0.1) if mode == "tariff" else 0
	var city := S6.ensure_city_treasury(s, DEST)
	P.on_caravan_arrive_dest(DEST, team, s, {"day": 12})
	_check("返程限载、管制与重复到站 " + mode, arrival.sold_qty == 1 and trip.return_bought_qty == qty and city.treasury_cash == tax and trip.escrow_proceeds == arrival.gross - price * qty - tax and BG.verify_invariants(s).ok, str([arrival.sold_qty, trip.return_goods_uid, trip.return_bought_qty, trip.escrow_proceeds, price, arrival.gross]))


func _background() -> void:
	for mode in ["mixed", "excess", "standard"]:
		var s := _setup()
		var cart: Dictionary = s.actors[CART]
		if mode == "mixed":
			cart.stock[GOODS] = 2
			cart.stock[C.GOODS_TIMBER] = 1
			_rule(s, HOME, "blockade", C.GOODS_TIMBER)
		if mode == "excess":
			cart.capacity = 2
		s.stats.initial_goods = BG.get_total_goods(s)
		S2.publish_closing_quotes(s, 9)
		BG._step5_autonomous_merchants(s, 10)
		var sent := 0
		for lot in s.in_transit:
			if lot.get("actor") == CART:
				sent += lot.qty
		BG._step1_settle_arrivals_loans_and_expiries(s, 20)
		if mode == "standard":
			_check("普通满车可正常发运", sent == 4 and cart.loc != HOME and BG.verify_invariants(s).ok)
		else:
			_check("后台未装车货物不能随位置迁移 " + mode, sent == 0 and cart.loc == HOME and BG.verify_invariants(s).ok, str([sent, cart.loc]))


func _mixed_budget() -> void:
	var s := _setup()
	var cart: Dictionary = s.actors[CART]
	cart.stock[GOODS] = 1
	var price := BG.get_node_unit_price(s, HOME, GOODS)
	var unit := floori(price * 0.1)
	_rule(s, HOME, "tariff")
	cart.cash = 40 + price + unit * 2
	s.invariant_initial_cash = BG.get_total_cash(s)
	s.stats.initial_goods = BG.get_total_goods(s)
	var order := P.create_caravan_trip_and_load(s, CART, 10, OPTS)
	_check("自带一件加现购一件恰好留足工钱", order.ok and order.trip.outbound_qty == 2 and cart.cash == 40 and cart.reserved_cash == 40 and BG.verify_invariants(s).ok)


func _route_parity() -> void:
	var s := BG.reset_state(0)
	var matches := true
	var departures := 0
	_rule(s, HOME, "tariff")
	for day in range(1, 61):
		BG.step_days(s, 1)
		for id in C.CARRIER_ACTORS:
			var full := S2.evaluate_cross_region_decision(s, id, s.actors[id], day, true)
			var fast := S2.evaluate_cross_region_decision(s, id, s.actors[id], day, false)
			full.erase("candidates")
			fast.erase("candidates")
			matches = matches and full == fast
			departures += int(full.action == "dispatch")
	_check("60天四家商号预筛与完整比价一致", matches and departures > 0, str(departures))
