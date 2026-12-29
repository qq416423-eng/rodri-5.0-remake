extends "res://gd/test/EconDelivery2LiveWiringTest.gd"

const HOME := C.LOC_LIGHT_VILLAGE
const DEST := C.LOC_KRISTALA
const SELLER := C.ACTOR_LIGHT_VILLAGE
const WAX := C.GOODS_WAX
const WAR = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const MARKET = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const ROAD = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")

var state: Dictionary
var team: MarketTeam


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.init_player(CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true))
	team = MarketTeam.new()
	WSData.set_player_team_node(team)
	team.is_in_location = true
	team.in_location_code = HOME
	GlobalTempData.set_current_location_code(HOME)
	_archive()
	_floor()
	_dispatch()
	_fee_budget()
	_cycle()
	_handoff()
	_raid()
	WSData.set_player_team_node(null)
	team.free()
	print("SELF_CARAVAN_SETTLEMENT pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)


func _hire() -> Dictionary:
	WSData.system_counter = 10
	WSData.economy_data = {}
	WSData.update_money(5000 - WSData.get_player_money(), true)
	state = B.reset_state(10)
	DirectUtils.ensure_local_ledger(state, HOME)
	DirectUtils.ensure_local_ledger(state, DEST)
	state.actors[SELLER].stock[WAX] = 5
	state.stats.initial_goods = B.get_total_goods(state)
	return CaravanUtils.create_hired_caravan_from_ws(HOME, DEST, WAX, 1000).caravan


func _advance(day: int) -> void:
	WSData.system_counter = day
	CaravanUtils.on_day_pass(state)


func _dispatch() -> void:
	var cart := _hire()
	MARKET.reserve_actor_stock(state, SELLER, WAX, 5)
	_advance(10)
	_check("已预留蜡不能装车", cart.status == "idle" and cart.working_cash == 1000 and state.actors[SELLER].stock[WAX] == 5)
	cart = _hire()
	cart.buy_cap = 99
	_advance(10)
	_check("不得超出收购限价", cart.status == "idle" and cart.working_cash == 1000)
	cart = _hire()
	WAR.enact_trade_restriction(state, {"type":"blockade","control_location":DEST,"goods_uids":[WAX],"start_day":10,"end_day":11})
	_advance(10)
	_check("禁运期间不装货不扣款", cart.status == "idle" and cart.working_cash == 1000)
	_advance(12)
	_check("禁运到期可以发车", cart.status == "en_route")
	cart = _hire()
	var city := WAR.ensure_city_treasury(state, DEST)
	WAR.enact_trade_restriction(state, {"type":"tariff","control_location":DEST,"goods_uids":[WAX],"tariff_rate":0.1,"start_day":10,"end_day":20})
	_advance(10)
	var operating := 16 * (B._get_route_days(HOME, DEST, state) + B._get_route_days(DEST, HOME, state))
	_advance(10)
	_check("实付关税仅一次且进入城库", cart.working_cash == 890 - operating and city.treasury_cash == 10 and B.verify_invariants(state).ok)
	_check("利润计入关税", CaravanUtils.compute_caravan_net_profit(cart).net_profit == -160 - operating)
	cart = _hire()
	WAR.enact_trade_restriction(state, {"type":"blockade","control_location":DEST,"goods_uids":[WAX],"start_day":10,"end_day":20})
	WAR.sign_limited_transit_pact(state, {"authorized_party_agreed":true, "route_location":DEST, "goods_uids":[WAX], "start_day":10,"end_day":11})
	_advance(10)
	_check("限期通商协议放行玩家车队", cart.status == "en_route" and B.verify_invariants(state).ok)
	_check("实机车队不能调用即时交易跳过行程", not CaravanUtils.run_caravan_trip(state, cart.caravan_id).ok and cart.status == "en_route")


func _cycle() -> void:
	var cart := _hire()
	_advance(10)
	_advance(cart.arrival_day)
	_check("到站后进入返程", cart.status == "returning")
	var day := int(cart.arrival_day)
	ROAD.set_route_disruption(state, DEST, HOME, day + 1)
	_advance(day)
	_check("断路期间不能隔空回家", cart.status == "returning" and cart.current_loc == DEST)
	_advance(day + 2)
	var before: int = cart.working_cash
	_advance(day + 3)
	_check("默认一趟结束不再扣款", cart.status == "idle" and cart.current_loc == HOME and cart.working_cash == before)
	_check("往返钱货守恒", B.verify_invariants(state).ok)
	var menu := MarketMenu.new()
	var page := menu.navigate({"market_action":"self_caravan"})
	var button := {}
	for option in page.option_list:
		if option.market_action == "self_caravan_repeat":
			button = option
	_check("出发地菜单可选择常跑", button.get("caravan_id") == cart.caravan_id)
	if button.is_empty():
		return
	team.is_in_location = false
	menu.navigate(button)
	_check("离场旧按钮不能安排常跑", not cart.standing_loop)
	team.is_in_location = true
	menu.navigate(button)
	_check("常跑只改指令，菜单不扣钱", cart.standing_loop and cart.working_cash == before)
	_advance(day + 4)
	_check("常跑次日装车且账目守恒", cart.status == "en_route" and cart.working_cash < before and B.verify_invariants(state).ok)


func _handoff() -> void:
	var cart := _hire()
	var squad := {"hero_uid":"hero_test", "status":"idle"}
	CaravanUtils.assign_hero_squad_to_caravan(state, cart.caravan_id, squad)
	_advance(10)
	var eta: int = cart.arrival_day
	var before: int = cart.working_cash
	var wrong := CaravanUtils.handoff_hero_to_hired_leader(state, cart.caravan_id, {"hero_uid":"other"}, "车夫")
	_check("其他英雄不能代为交班", not wrong.ok and cart.leader_type == "hero")
	var transfer := CaravanUtils.handoff_hero_to_hired_leader(state, cart.caravan_id, squad, "车夫")
	_check("交班不重置在途状态", transfer.ok and cart.status == "en_route" and cart.arrival_day == eta)
	_advance(11)
	_check("交班次日不重扣运费", cart.working_cash == before and cart.arrival_day == eta)


func _fee_budget() -> void:
	var cart := _hire()
	cart.directive = "safe_convoy"
	_advance(10)
	var fee: int = cart.trip_fee
	var remaining: int = cart.working_cash
	_check("重卫行程有待结费用", fee > 0 and cart.status == "en_route")
	cart = _hire()
	cart.directive = "safe_convoy"
	cart.return_reserve_cash = remaining - fee + 1
	var stock: int = state.actors[SELLER].stock[WAX]
	_advance(10)
	_check("差一德里策略费时保留库存和周转金", cart.status == "idle" and cart.working_cash == 1000 and state.actors[SELLER].stock[WAX] == stock)
	cart = _hire()
	cart.directive = "safe_convoy"
	cart.return_reserve_cash = remaining - fee
	_advance(10)
	_check("恰好够策略费可发车", cart.status == "en_route" and cart.working_cash == remaining)
	var loss := CaravanUtils.apply_caravan_raid(state, cart.caravan_id, WAX, 1, 50)
	_check("遭袭保留返程金和待付策略费", loss.ok and loss.lost_cash == 0 and cart.working_cash == remaining)
	CaravanUtils.recall_all_caravans_to_ws(state)
	state = bytes_to_var(var_to_bytes(state))
	WSData.economy_data[C.DATA_KEY] = state
	cart = state.player_self_caravans.list[cart.caravan_id]
	_advance(cart.arrival_day)
	_check("读档返程仅扣一次策略费且保留返程金", cart.working_cash == cart.return_reserve_cash and cart.total_fleet_overhead == fee and B.verify_invariants(state).ok)


func _raid() -> void:
	var cart := _hire()
	_advance(10)
	var before: int = cart.working_cash
	_check("在途直接结算不能清空玩家资产", not CaravanUtils.recall_caravan(state, cart.caravan_id).ok and cart.working_cash == before)
	var loss := CaravanUtils.apply_caravan_raid(state, cart.caravan_id, WAX, 1, 20)
	_check("遇袭损失计入总账", loss.ok and cart.working_cash == before - 20 and cart.owned_cargo[WAX] == 0 and B.verify_invariants(state).ok)
	var again := CaravanUtils.apply_caravan_raid(state, cart.caravan_id, WAX, 1, 20)
	_check("同次战损不重扣", not again.ok and cart.working_cash == before - 20)
	var wallet := WSData.get_player_money()
	var first := CaravanUtils.recall_all_caravans_to_ws(state)
	_check("途中遇袭不立即返款", first.pending == 1 and WSData.get_player_money() == wallet)
	var eta: int = cart.arrival_day
	WSData.system_counter += 1
	CaravanUtils.recall_all_caravans_to_ws(state)
	_check("反复请求不推迟返程日", cart.arrival_day == eta)
	state = bytes_to_var(var_to_bytes(state))
	WSData.economy_data[C.DATA_KEY] = state
	_advance(30)
	_advance(40)
	var returned := CaravanUtils.recall_all_caravans_to_ws(state)
	_check("读档后可收回战损余款", returned.total_returned_cash == before - 20 and WSData.get_player_money() == wallet + before - 20 and B.verify_invariants(state).ok)
	_check("重复召回不重复返款", CaravanUtils.recall_all_caravans_to_ws(state).total_returned_cash == 0)


func _floor() -> void:
	var cart := _hire()
	_advance(10)
	var ledger: Dictionary = state.local_ledgers[DEST]
	var low := DirectUtils._make_demand("low", "shop", WAX, 1, 60, true, "低价旧约")
	var high := DirectUtils._make_demand("high", "depot", WAX, 1, 120, false, "当日需求")
	ledger.demands = [low, high]
	var before: int = cart.working_cash
	var normal := DirectUtils.preview_direct_sell(state, DEST, WAX, 1)
	_check("普通直售仍优先履行原合同", normal.total_payout == 60)
	_advance(cart.arrival_day)
	_check("商队跳过低于底价的旧约，按合格买家实价成交", low.fulfilled_qty == 0 and high.fulfilled_qty == 1 and cart.working_cash == before + 120 and cart.owned_cargo[WAX] == 0)
	_check("选择买家后钱货守恒", B.verify_invariants(state).ok)


func _archive() -> void:
	var cart := _hire()
	cart.directive = "express_sprint"
	_advance(10)
	_advance(cart.arrival_day)
	_advance(cart.arrival_day)
	var fees: int = cart.total_fleet_overhead
	var id: String = cart.caravan_id
	CaravanUtils.recall_all_caravans_to_ws(state)
	var cash := WSData.get_player_money()
	_check("已领款旧按钮不能再切策略", not CaravanUtils.set_caravan_directive(state, id, "safe_convoy").ok)
	var active: Dictionary = CaravanUtils.create_hired_caravan_from_ws(HOME, DEST, WAX, 1000).caravan
	_advance(int(WSData.system_counter) + 1)
	var remaining: int = active.working_cash
	var next_id: int = state.player_self_caravans.next_id
	for i in range(2):
		B.compact_state_for_save(state)
		state = bytes_to_var(var_to_bytes(state))
		WSData.economy_data[C.DATA_KEY] = state
	var store: Dictionary = state.player_self_caravans
	var live: Dictionary = store.list[active.caravan_id]
	_check("压实仅移除已领清空车，保留在途货物和编号", not store.list.has(id) and live.working_cash == remaining and live.owned_cargo[WAX] == 1 and store.next_id == next_id)
	_check("多次存读档保留累计调度费，不再给钱", fees > 0 and CaravanUtils.get_commercial_empire_summary(state).total_fleet_overhead == fees and WSData.get_player_money() == cash - 1050 and B.verify_invariants(state).ok)
