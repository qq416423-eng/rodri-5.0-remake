extends "res://gd/test/EconLocalPurchaseTest.gd"


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.init_player(CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true))
	team = MarketTeam.new()
	WSData.set_player_team_node(team)
	_contract_buttons()
	_auction()
	_renewal()
	WSData.set_player_team_node(null)
	team.free()
	print("MARKET_FOLLOWUP pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)


func _contract_buttons() -> void:
	_fresh(DEST)
	var menu := MarketMenu.new()
	var page := menu.navigate({"market_action":"self_caravan_config"})
	var sign: Dictionary = page.option_list[4]
	var other: Dictionary = menu.navigate(page.option_list[1]).option_list[4]
	menu.navigate(sign)
	var carts: Dictionary = state.player_self_caravans.list
	_check("指定商队按确认金额扣一次", carts.size() == 1 and WSData.get_player_money() == 4650)
	MarketMenu.new().navigate(sign.duplicate(true))
	_check("重绘后再次触发旧确认不会多买一辆", carts.size() == 1 and WSData.get_player_money() == 4650)
	menu.navigate(other)
	_check("同一批旧配置已失效", carts.size() == 1 and WSData.get_player_money() == 4650)
	menu.navigate(menu.navigate({"market_action":"self_caravan_config"}).option_list[4])
	_check("玩家主动重新确认仍可增购", carts.size() == 2 and WSData.get_player_money() == 4300 and B.verify_invariants(state).ok)
	_fresh(HOME)
	page = menu.navigate({"market_action":"self_caravan"})
	var hire: Dictionary = page.option_list[0]
	_here(DEST)
	menu.navigate(hire)
	_check("离开原地后不能在异地误雇商队", WSData.get_player_money() == 5000)
	_here(HOME)
	WSData.system_counter += 1
	menu.navigate(hire)
	_check("次日不会沿用昨天的确认", WSData.get_player_money() == 5000)
	hire = menu.navigate({"market_action":"self_caravan"}).option_list[0]
	menu.navigate(hire)
	menu.navigate(hire)
	_check("连按快捷雇车只扣一次", WSData.get_player_money() == 4650 and state.player_self_caravans.list.size() == 1)


func _auction() -> void:
	_fresh(HOME)
	var ledger := DirectUtils.ensure_local_ledger(state, HOME)
	var id: String = C.CARRIER_ACTORS[0]
	var carrier: Dictionary = state.actors[id]
	var seller: Dictionary = state.actors[SELLER]
	carrier.loc = HOME
	for uid in C.CORE_GOODS:
		carrier.stock[uid] = 0
		seller.stock[uid] = 0
	seller.stock[CLOTH] = 8
	state.nodes[HOME].price_bp[CLOTH] = C.BP_ONE
	state.stats.initial_goods = B.get_total_goods(state)
	var ask := Buy._ask(state, HOME, CLOTH)
	var old := MARKET.place_standing_bid(state, id, HOME, CLOTH, ask, 1, 13, 13)
	MARKET._match_seller(state, HOME, CLOTH, SELLER, seller, 1, 1, 0, [], false, ask, true)
	_check("车行前一单留货待提", old.ok and state.stage2.pickup_ready[HOME][id][CLOTH] == 1)
	var prior_cash: int = carrier.cash
	var order := MARKET.place_standing_bid(state, "player", HOME, CLOTH, ask + 10, 1, 13, 13, MARKET.MAX_STANDING_SLOTS_PER_LOC, true)
	var before: int = state.nodes[HOME].daily_traded.get(CLOTH,0)
	Buy.trade_local_surplus(state, 12, true)
	Buy.settle_day(state, 12, true)
	var receipts: Array = ledger.events.filter(func(event): return event.text.contains("收购结清"))
	_check("玩家竞得后只发一张结清收据", receipts.size() == 1)
	_check("竞价高的玩家收到一匹", order.ok and Buy._pickup_qty(state, HOME, CLOTH) == 1)
	_check("车行落选后不会把旧单的货当作本次成交", int(state.stats.get("carrier_bid_fills",0)) == 0)
	_check("车行落选即退回本轮货款，不占柜台", carrier.cash == prior_cash and Buy._open_at(state, HOME, CLOTH).is_empty())
	_check("车行旧单仍留在柜台", state.stage2.get("pickup_ready", {}).get(HOME, {}).get(id, {}).get(CLOTH, 0) == 1)
	_check("成交只记一次且钱货守恒", state.nodes[HOME].daily_traded.get(CLOTH,0) == before + 1 and B.verify_invariants(state).ok)
	Buy.trade_local_surplus(state, 24)
	_check("车行竞得一件只提一件", carrier.stock[CLOTH] == 1 and state.stage2.get("pickup_ready", {}).get(HOME, {}).get(id, {}).get(CLOTH, 0) == 1 and B.verify_invariants(state).ok)
	state.last_sim_day = 25
	WSData.system_counter = 25
	var lower := MARKET.place_standing_bid(state, "player", HOME, CLOTH, ask, 1, 37, 37, MARKET.MAX_STANDING_SLOTS_PER_LOC, true)
	Buy.trade_local_surplus(state, 36)
	var pending := Buy._open_at(state, HOME, CLOTH)
	_check("车行出价高时成交，原玩家单保留", lower.ok and carrier.stock[CLOTH] == 2 and pending.size() == 1 and pending[0].bid_id == lower.bid_id and B.verify_invariants(state).ok)


func _renewal() -> void:
	_fresh()
	var placed := Buy.place(state, Buy.preview(state, HOME, CLOTH), "standard")
	var id: String = placed.bid_id
	_check("本人能设置余单续期", Buy.set_bid_auto_renew(state, id, true).ok)
	_here(DEST)
	_check("大地图总览能异地关闭原单续期", Buy.set_bid_auto_renew(state, id, false).ok)
	_here(HOME)
	Buy.cancel(state, HOME, id)
	_check("撤单后旧按钮不能再报告续期成功", not Buy.set_bid_auto_renew(state, id, true).ok)
