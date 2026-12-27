extends "res://gd/test/EconStage6StateFinanceWarTest.gd"

const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const S2 = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const LOC := C.LOC_DELA
const HH := C.ACTOR_DELA_HH
const CART := C.ACTOR_DELA_CARRIER


func _ready() -> void:
	_reset_world()
	_tax()
	_stock()
	for industry in S5.WORKSHOP_PRODUCTS:
		_batch(industry)
	await _board()
	for war in [false, true]:
		_long_run(war)
	print("LIVE_SETTLEMENT pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count > 0 else 0)


func _tax() -> void:
	for rate in [0.0, 0.25]:
		var state := BG.reset_state(10)
		var city := S6.ensure_city_treasury(state, LOC)
		city.tax_rate = rate
		var seller: Dictionary = state.actors[CART]
		var buyer: Dictionary = state.actors[HH]
		buyer.stock[C.GOODS_BREAD] = 0
		seller.stock[C.GOODS_BREAD] = 2
		seller.stock[C.GOODS_LINEN] = 0
		seller.stock[C.GOODS_TIMBER] = 0
		buyer.cash = 1500
		buyer.reserved_cash = 1500
		var before: int = seller.cash
		BG._step4_local_clearing_and_pricing(state, 11)
		_check("无预算不征税", seller.cash == before and city.treasury_cash == 0)
		buyer.reserved_cash = 0
		BG._step4_local_clearing_and_pricing(state, 12)
		var paid := 1500 - int(buyer.cash)
		var tax := floori(float(paid) * rate * 0.2)
		_check("本地日结按实收征税", paid > 0 and city.treasury_cash == tax and seller.cash == before + paid - tax and (rate == 0 or tax > 0))
		BG._step4_local_clearing_and_pricing(state, 12)
		_check("无余货再次清算不重征", city.total_tax_collected == tax)


func _stock() -> void:
	var state := BG.reset_state(10)
	state.actors[HH].stock[C.GOODS_TIMBER] = 2
	S2.reserve_actor_stock(state, HH, C.GOODS_TIMBER, 1)
	var spec := {"industry": "forestry", "owner_id": HH, "fuel_goods": C.GOODS_TIMBER}
	var result := S5.start_production_order(state, spec)
	_check("原料燃料同货时合计检查预留", not result.ok and state.actors[HH].stock[C.GOODS_TIMBER] == 2)
	spec.fuel_goods = ""
	spec.input_qty = 2
	_check("预留库存不能用于开工", not S5.start_production_order(state, spec).ok)


func _batch(industry: String) -> void:
	var state := BG.reset_state(10)
	var city := S6.ensure_city_treasury(state, LOC)
	var cart: Dictionary = state.actors[CART]
	cart.cart_wear = 35
	var owner: Dictionary = state.actors[HH]
	owner.cash = 4000
	for uid in C.CORE_GOODS:
		owner.stock[uid] = 8
	if industry == "military_supply":
		city.treasury_cash = 500
		city.available_cash = 500
		S6.get_stage6_readonly(state).active_frontiers = {LOC: {}}
	state.invariant_initial_cash = BG.get_total_cash(state)
	state.stats.initial_goods = BG.get_total_goods(state)
	_check(industry + " 登记", S5.set_workshop(state, LOC, industry))
	if S5.SPECIAL_INPUT.has(industry):
		var raw: String = S5.SPECIAL_INPUT[industry]
		BG._add_goods_to_bag(raw, 1)
		_check(industry + " 实物交料", S5.supply_workshop(state, LOC, industry, 11) and BG._count_bag_goods(raw) == 0)
		_check("重复交料被拒", not S5.supply_workshop(state, LOC, industry, 11))
	S5.on_daily_tick(state, 11)
	var shop := S5.workshop_info(state, LOC)
	_check(industry + " 已锁料", shop.has("order"), str(shop))
	if not shop.has("order"):
		return
	cart.loc = C.LOC_ALTALIS
	if industry == "military_supply":
		S6.get_stage6_readonly(state).active_frontiers.clear()
	BG.compact_state_for_save(state, 12)
	var payload := {"system_counter": 12, "player_data": WSData.player_data, "economy_data": WSData.economy_data}
	WSData.load_save_data(bytes_to_var(var_to_bytes(payload)))
	state = BG.get_state()
	S5.on_daily_tick(state, 17)
	shop = S5.workshop_info(state, LOC)
	_check(industry + " 买家离场保留成品", shop.has("ready") and not shop.has("sales"))
	state.actors[CART].loc = LOC
	if industry == "military_supply":
		S6.get_stage6_readonly(state).active_frontiers = {LOC: {}}
	S5.on_daily_tick(state, 18)
	S5.on_daily_tick(state, 18)
	_check(industry + " 回流成交一次且守恒", shop.get("sales", 0) == 1 and not shop.has("ready") and BG.verify_invariants(state).ok, str(shop))

	if industry in ["livestock", "talent", "captives_migrants"]:
		cart = state.actors[CART]
		var capacity := int(cart.capacity)
		var wear := int(cart.cart_wear)
		var animal := industry == "livestock"
		_check("一班租畜提高装载上限", BG.carrier_load_limit(cart) == capacity + (2 if animal else 0))
		BG._dispatch_transit(state, CART, cart, LOC, C.LOC_ALTALIS, C.GOODS_TIMBER, 1, 2, 12, 18, {})
		_check("发车后租班失效且守恒", BG.carrier_load_limit(cart) == capacity and not cart.has("crew_shift")
			and cart.cart_wear == wear + C.CART_WEAR_PER_TRIP - (0 if animal else 2) and BG.verify_invariants(state).ok)


func _board() -> void:
	var state := _reset_world(12)
	var board := BOUNTY_SCENE.instantiate()
	add_child(board)
	board.init(LOC)
	board.press_tab(EconomyBountyBoardInterface.TAB_PARTNER)
	await get_tree().process_frame
	for action in ["cycle", "open", "stop"]:
		var btn := board.find_child("Partner_s5_" + action, true, false) as Button
		_check("布告栏操作 " + action, btn != null)
		if btn == null:
			break
		btn.pressed.emit()
		await get_tree().process_frame
	var shop := S5.workshop_info(state, LOC)
	_check("布告栏切换林木并停止续单", shop.get("industry") == "forestry" and not shop.active)
	board.queue_free()


func _long_run(war: bool) -> void:
	var state := BG.reset_state(0)
	for loc in C.CITY_LOCATIONS:
		S6.ensure_city_treasury(state, loc)
		S5.set_workshop(state, loc, "farming")
	var ok := true
	var peak := 0
	for day in range(1, 366):
		if war:
			var fronts := {}
			if day > 60 and day <= 240:
				fronts[LOC] = WSCountryData.COUNTRY_NAME_ENUM.LUCIANA
			S6._run_frontier_finance(state, day, fronts)
		BG.step_days(state, 1)
		if not BG.verify_invariants(state).ok:
			print("QA invariant ", day, BG.verify_invariants(state))
			ok = false
			break
		BG.compact_state_for_save(state, day)
		peak = maxi(peak, JSON.stringify(state).to_utf8_buffer().size())
		if day % 30 == 0:
			state = bytes_to_var(var_to_bytes(state))
	var sales := 0
	for loc in C.CITY_LOCATIONS:
		sales += int(S5.workshop_info(state, loc).get("sales", 0))
	print("QA war=", war, " 365d sales=", sales, " peak=", peak)
	_check("逐日压实后小于25KB", peak < 25600)
	_check("全年守恒，停战解除管制，工坊自动成交", ok and sales > 0 and S6.get_stage6_readonly(state).get("active_frontiers", {}).is_empty())
