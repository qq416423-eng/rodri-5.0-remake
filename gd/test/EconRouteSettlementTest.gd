extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const B = preload("res://gd/util/EconomyMarketBgUtils.gd")
const S2 = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const S6 = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const P = preload("res://gd/util/EconomyPartnershipUtils.gd")
const SRC = C.LOC_LIGHT_VILLAGE
const DST = C.LOC_DELA
const ITEM = C.GOODS_LINEN
const BLUE = C.ACTOR_BLUE_BANNER
var passed := 0
var failed := 0


func check(ok: bool, title: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ", title)


func market() -> Dictionary:
	var st := B.build_initial_state(12)
	for id in st.actors:
		var actor: Dictionary = st.actors[id]
		for uid in C.CORE_GOODS:
			actor.stock[uid] = 0
		if id in C.CARRIER_ACTORS:
			actor.cash = 0
	st.actors[BLUE].cash = 3000
	st.actors[BLUE].loc = SRC
	st.actors[BLUE].cart_wear = 0
	st.actors[C.ACTOR_LIGHT_VILLAGE].stock[ITEM] = 12
	st.actors[C.ACTOR_DELA_HH].cash = 5000
	st.nodes[SRC].price_bp[ITEM] = C.PRICE_BP_MIN
	st.nodes[DST].price_bp[ITEM] = C.PRICE_BP_MAX
	st.nodes[DST].deferred_need[ITEM] = 10
	S2.publish_closing_quotes(st, 11)
	S2.record_carrier_observed_quote(st, BLUE, DST, ITEM, B.get_node_unit_price(st, DST, ITEM), 11)
	st.invariant_initial_cash = B.get_total_cash(st)
	st.stats.initial_goods = B.get_total_goods(st)
	return st


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.init_player(CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true))
	WSData.system_counter = 12
	WSData.player_data.money = 10000
	var st := market()
	S6.enact_trade_restriction(st, {"type":"blockade", "control_location":DST, "start_day":13, "end_day":18})
	S6.sign_limited_transit_pact(st, {"authorized_party_agreed":true, "route_location":DST, "start_day":14, "end_day":16})
	for day in range(12, 20):
		var p := S6.get_live_route_trade_effect(st, SRC, DST, ITEM, 100, day, true)
		var npc := S6.get_live_route_trade_effect(st, SRC, DST, ITEM, 100, day, false)
		check(p.blocked == (day in [13,17,18]) and npc.blocked == (day >= 13 and day <= 18), "封锁与通商证第%d天" % day)
	var offers := P.offers(st)
	check(not offers.is_empty() and offers[0].dest == DST, "出发时未封锁")
	if not offers.is_empty() and P.start(st, offers[0].key):
		# 出发后封锁，抵达时通商证尚未生效。
		st.partnership.active.eta = 13
		P.on_market(st, 13, false)
		check(st.partnership.active.phase == "stalled" and st.partnership.active.gross == 0 and st.partnership.active.qty == offers[0].qty and B.verify_invariants(st).ok, "途中封锁不能卖货")
	else:
		check(false, "发车")
	var diverted := market()
	var offer: Dictionary = P.offers(diverted)[0]
	S6.enact_trade_restriction(diverted, {"control_location":DST,"tariff_rate":0.05,"start_day":12})
	check(not P.start(diverted, offer.key), "新关税令旧报价作废")
	var quote: Dictionary = P.offers(diverted)[0]
	check(quote.tariff_per_unit == int(quote.price * 0.05), "报价按销地收价预估实缴关税")
	if P.start(diverted, quote.key):
		var trip: Dictionary = diverted.partnership.active
		var arrival := int(trip.eta)
		P.on_market(diverted, arrival, false)
		var received := int(trip.gross)
		P.on_market(diverted, arrival, false)
		check(received == (quote.price - quote.tariff_per_unit) * quote.qty and trip.gross == received and B.verify_invariants(diverted).ok, "合伙实缴和报价一致，二次结算不重扣")
	else:
		check(false, "带税报价须能实际出资")
	for held in [false, true]:
		test_dispatch(held)
	var a := market()
	var b := a.duplicate(true)
	var canal := S5.propose_local_project(a, {"project_type":"canal","location_code":DST})
	canal.project.status = "operational"
	for day in [13,14]:
		B._step3_production_and_wages(a, day)
		B._step3_production_and_wages(b, day)
		check(a.stats.produced[C.GOODS_BREAD] - b.stats.produced[C.GOODS_BREAD] == day - 13 and B.verify_invariants(a).ok, "水渠隔日恰好多一份粮")
	canal.project.sponsors = [{"actor_id":"player","share_cash":50}]
	var cash := WSData.get_player_money()
	S5.on_daily_tick(a, 15)
	S5.on_daily_tick(a, 15)
	check(cash - WSData.get_player_money() == canal.project.daily_upkeep and B.verify_invariants(a).ok, "玩家维护同日只扣一次")
	for mode in ["normal", "bridge", "tariff", "pact"]:
		season(mode)
	print("ROUTE_SETTLEMENT pass=", passed, " fail=", failed)
	get_tree().quit(1 if failed else 0)


func test_dispatch(held: bool) -> void:
	var st := market()
	var carrier: Dictionary = st.actors[BLUE]
	if held:
		carrier.stock[ITEM] = 2
		st.stats.initial_goods = B.get_total_goods(st)
	for loc in [SRC, DST]:
		S6.register_polity_fiscal(st, {"polity_id":"pol_"+loc, "collection_point":loc, "initial_cash":0})
		S6.enact_trade_restriction(st, {"control_location":loc,"tariff_rate":0.02,"start_day":12})
	var low := st.duplicate(true)
	low.actors[BLUE].reserved_cash = 2999
	B._step5_autonomous_merchants(low, 12)
	check(low.in_transit.is_empty() and low.actors[BLUE].cash == 3000 and B.verify_invariants(low).ok, "不动预留金")
	B._step5_autonomous_merchants(st, 12)
	check(st.in_transit.size() == 1, "实际发车 held=%s" % held)
	if st.in_transit.size() != 1:
		return
	var trip: Dictionary = st.in_transit[0]
	var price := B.get_node_unit_price(st, SRC, ITEM)
	var qty := int(trip.qty)
	var tax := maxi(int(price * 0.02), 1) * qty
	var cost := qty * (B._get_porter_unit_fee(trip.arrive_day - 12) + (0 if held else price)) + 2 * tax
	B._step5_autonomous_merchants(st, 12)
	check(trip.to == DST and carrier.cash == 3000 - cost and carrier.cash >= 0 and st.in_transit.size() == 1, "发车一次且只扣一次 held=%s" % held)
	for loc in [SRC, DST]:
		var treasury: Dictionary = S6.get_stage6_readonly(st).polities["pol_"+loc]
		check(treasury.treasury_cash == tax and treasury.total_tariff_collected == tax, "两端税款分别入账 " + loc)
	check(B.verify_invariants(st).ok, "税后三账")


# 同一套出资策略，最后七天只清余货，避免把在途本金当亏损。
func season(mode: String) -> void:
	seed(12345)
	WSData.system_counter = 0
	WSData.player_data.money = 10000
	WSData.economy_data = {}
	var st := B.reset_state(0)
	if mode == "bridge":
		var bridge := S5.propose_local_project(st, {"project_type":"bridge", "location_code":DST,
			"cash_req":50, "timber_req":1, "build_days":2, "sponsors":[{"actor_id":"player","share_cash":50}]})
		S5.try_project_low_cost_workaround(st, bridge.project.id, true)
		check(S5.commit_project_construction(st, bridge.project.id, C.ACTOR_WING_VILLAGE).ok, "按布告栏条件动工")
	if mode in ["tariff", "pact"]:
		S6.enact_trade_restriction(st, {"type":"tariff", "control_location":DST, "start_day":1, "end_day":120})
	var balanced := true
	for day in range(1, 128):
		WSData.system_counter = day
		B.on_day_pass()
		if mode == "pact" and day == 1:
			check(S6.sign_limited_transit_pact(st, {"authorized_party_agreed":true, "route_location":DST, "advance_cash":120, "start_day":1, "end_day":10}).ok, "首日办证")
		var t: Dictionary = st.get("partnership", {}).get("active", {})
		if t.get("phase") == "sold":
			P.decide(st, "claim", t.key)
		elif t.get("phase") == "stalled":
			var route := P.redirect_offer(st)
			if route.is_empty():
				P.decide(st, "give", t.key)
			else:
				P.decide(st, "redirect", route.key)
		var offers := P.offers(st)
		if day <= 120 and not offers.is_empty():
			P.start(st, offers.back().key)
		if not B.verify_invariants(st).ok or WSData.get_player_money() + st.player_net_cash_out != 10000:
			balanced = false
	var book: Dictionary = st.get("partnership", {})
	check(balanced and not book.has("active") and book.get("trips", 0) > 0, mode + " 全季逐日守恒、无尾单")
	print("SEASON ", mode, " trips=", book.get("trips"), " net=", book.get("net"), " wallet=", WSData.get_player_money() - 10000)
