extends "res://gd/test/EconStage6StateFinanceWarTest.gd"

const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const P = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const S2 = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const LOC := C.LOC_DELA
const HH := C.ACTOR_DELA_HH
const CART := C.ACTOR_DELA_CARRIER
const FOOD := C.GOODS_BREAD


func _ready() -> void:
	_reset_world()
	for mode in ["transit", "army", "return"]:
		var state := BG.reset_state(10)
		var carrier: Dictionary = state.actors[CART]
		carrier.stock[FOOD] = 2
		carrier.stock[C.GOODS_LINEN] = 0
		carrier.stock[C.GOODS_TIMBER] = 0
		var buyer: Dictionary = state.actors[HH]
		buyer.stock[FOOD] = 0
		if mode == "transit":
			carrier.stock[C.GOODS_TIMBER] = 1
			BG._dispatch_transit(state, CART, carrier, LOC, C.LOC_ALTALIS, C.GOODS_TIMBER, 1, 2, 12, 10, {})
		elif mode == "army":
			S6.requisition_civilian_transport(state, CART, "test", 10)
		else:
			P.ensure_1b_state(state).caravan_trips["trip"] = {"carrier_id": CART, "status": "returning"}
		_check(mode + " 不读取出发地实时价", not S2.get_carrier_known_price_info(state, CART, LOC, LOC, FOOD, 11).is_live)
		var ledger := S2.get_node_goods_ledger(state, LOC, FOOD)
		_check(mode + " 不列入当地可售", ledger.sellable_qty == 0, str(ledger.sellable_qty))
		var cash: int = carrier.cash
		BG._step4_local_clearing_and_pricing(state, 11)
		_check(mode + " 不得隔空卖货", carrier.stock[FOOD] == 2 and carrier.cash == cash, str(carrier.cash - cash))
		var order := P.create_freight_consignment_trip(state, CART, HH, LOC, C.LOC_ALTALIS, C.GOODS_LINEN, 1, 20, 10, 11)
		_check(mode + " 不能再接代运", not order.ok, str(order.get("reason")))
	_stale()
	_capacity()
	print("CARRIER_AVAILABILITY pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)


func _stale() -> void:
	var state := BG.reset_state(10)
	var cart: Dictionary = state.actors[CART]
	cart.status = "paused"
	BG._step6_update_offers_and_rumors(state, 10)
	var id := ""
	for offer in state.offers:
		if offer.get("carrier_actor") == CART:
			id = offer.id
	_check("真实清仓报价已挂出", not id.is_empty())
	cart.loc = C.LOC_ALTALIS
	var cash := WSData.get_player_money()
	var result := BG.execute_offer(id, "buyout")
	_check("离城后旧报价不能扣款", not result.ok and WSData.get_player_money() == cash, str(result))


func _capacity() -> void:
	var state := BG.reset_state(10)
	var cart: Dictionary = state.actors[CART]
	cart.stock[FOOD] = cart.capacity
	cart.stock[C.GOODS_LINEN] = 0
	cart.stock[C.GOODS_TIMBER] = 0
	S5.set_workshop(state, LOC, "farming")
	S5.on_daily_tick(state, 11)
	S5.on_daily_tick(state, 16)
	_check("满载商队不能装入新粮", cart.stock[FOOD] == cart.capacity, str(cart.stock[FOOD]))
	cart.stock[FOOD] = 0
	S5.on_daily_tick(state, 17)
	var shop := S5.workshop_info(state, LOC)
	_check("腾空后可以开工", shop.has("order"), str(shop))
	cart.stock[C.GOODS_TIMBER] = cart.capacity
	S5.on_daily_tick(state, 23)
	_check("生产期间装满木材则保留成品", shop.has("ready") and cart.stock[FOOD] == 0, str(shop))
	cart.stock[C.GOODS_TIMBER] -= 2
	S5.on_daily_tick(state, 24)
	S5.on_daily_tick(state, 24)
	_check("腾出两格后仅交付一次", shop.get("sales", 0) == 1 and cart.stock[FOOD] == 2 and not shop.has("ready"), str(shop))
