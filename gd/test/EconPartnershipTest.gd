# Godot 4.3 --headless --fixed-fps 60 --path . res://tscn/test/EconPartnershipTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const B = preload("res://gd/util/EconomyMarketBgUtils.gd")
const P = preload("res://gd/util/EconomyPartnershipUtils.gd")
const S = preload("res://gd/util/EconomyStage2MarketUtils.gd")

var failed := 0
var passed := 0


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var hero: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	hero["name"] = "商路测试"
	WSData.init_player(hero)
	WSData.player_data.money = 1000
	WSData.economy_data = {}
	await _board()
	_stall()
	_run_season()
	_compare_route_plans()
	print("ECON_PARTNERSHIP pass=", passed, " fail=", failed)
	get_tree().quit(1 if failed else 0)


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ", label)


func _board() -> void:
	WSData.system_counter = 0
	var state := B.reset_state(0)
	_check(P.offers(state).is_empty() and not state.has("partnership"), "无收盘价不造单")
	WSData.system_counter = 1
	B.on_day_pass()
	var offers := P.offers(state)
	_check(offers.size() == 2 and offers[0].dest != offers[1].dest, "首日两条不同商路")
	if offers.is_empty():
		return
	var o: Dictionary = offers[0]
	WSData.player_data.money = 0
	_check(not P.start(state, o.key) and not state.has("partnership"), "缺钱不开账")
	WSData.player_data.money = 1000
	var id: String = C.NODE_PRIMARY_ACTOR[o.origin]
	var n := S.get_sellable_stock(state, id, o.uid)
	S.reserve_actor_stock(state, id, o.uid, n)
	_check(not P.start(state, o.key) and WSData.get_player_money() == 1000, "重验预留和报价")
	S.release_actor_stock(state, id, o.uid, n)
	var ui: EconomyBountyBoardInterface = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn").instantiate()
	add_child(ui)
	await get_tree().process_frame
	ui.init(C.LOC_KRISTALA)
	ui.press_tab(ui.TAB_PARTNER)
	await get_tree().process_frame
	var button := ui.find_child("Partner_start", true, false) as Button
	_check(button != null and not button.disabled, "布告栏出资")
	_check(ui.panel_node.size.x <= 1040 and ui.panel_node.size.y <= 680, "面板未撑出画面")
	if button == null:
		ui.queue_free()
		return
	var inbound := S.get_node_in_transit_qty(state, o.dest, o.uid)
	button.pressed.emit()
	_check(WSData.get_player_money() == 1000 - o.cost and not P.start(state, o.key), "防重复扣款")
	_check(B.verify_invariants(state).ok and S.get_node_in_transit_qty(state, o.dest, o.uid) == inbound + o.qty, "实物在途")
	var save := var_to_bytes({"system_counter": WSData.system_counter, "player_data": WSData.player_data, "economy_data": WSData.economy_data})
	WSData.clear_data()
	WSData.load_save_data(bytes_to_var(save))
	state = B.get_state()
	WSData.system_counter += o.days
	B.on_day_pass()
	var t: Dictionary = state.partnership.active
	_check(t.phase == "sold" and t.gross > 0 and B.on_day_pass() == 0, "到达后只结算一次")
	_check(B.verify_invariants(state).ok, "托管平账")
	ui.init(C.LOC_DELA)
	ui.press_tab(ui.TAB_PARTNER)
	await get_tree().process_frame
	var branch := ui.find_child("Partner_branch", true, false) as Button
	_check(branch != null, "异地开分号")
	if branch != null:
		branch.pressed.emit()
		_check(not P.decide(state, "claim", t.key), "收款不可重入")
		_check(WSData.get_player_money() == 1000 + t.gross - o.cost - P.BRANCH_COST, "分号扣款")
		_check(P._freight(state, state.partnership, o.carrier, o.days) < o.fee, "熟客运费")
		var toggle := ui.find_child("Partner_filter", true, false) as Button
		_check(toggle != null, "开分号后可主动找新城")
		if toggle != null:
			toggle.pressed.emit()
			var expansion := P.offers(state, true)
			_check(not expansion.is_empty() and expansion.all(func(x): return x.dest != t.dest), "筛选只列未开分号城市")
			toggle.pressed.emit()
		B.step_days(state, 40)
		_check(state.partnership.branches[t.dest].supplied == P.WORK_ORDERS and B.verify_invariants(state).ok, "离开后自动补缺且有上限")
	ui.queue_free()


func _stall() -> void:
	WSData.player_data.money = 1000
	var state := B.reset_state(0)
	B.step_days(state, 1)
	var o: Dictionary = P.offers(state)[0]
	P.start(state, o.key)
	var t: Dictionary = state.partnership.active
	var before_bag := B._count_bag_goods(o.uid)
	var hh: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[t.dest]]
	var amount := int(hh.cash)
	B._transfer_cash(hh, state.actors[t.carrier], amount)
	P.on_market(state, t.eta, false)
	_check(t.phase == "stalled" and t.gross == 0, "缺现钱不印钱")
	_check(not P.decide(state, "pickup", t.key, o.origin), "不可隔空提货")
	var copy := state.duplicate(true)
	_check(P.decide(copy, "give", t.key) and B.verify_invariants(copy).ok, "赠余货平账")
	_check(P.decide(state, "wait", t.key) and not P.decide(state, "wait", t.key), "只等一次")
	P.on_market(state, t.eta, false)
	_check(not P.decide(state, "wait", t.key) and P.decide(state, "pickup", t.key, o.dest), "当地提货")
	_check(B._count_bag_goods(o.uid) == before_bag + o.qty and B.verify_invariants(state).ok, "背包与市场对账")


func _run_season() -> void:
	var state := B.reset_state(0)
	WSData.player_data.money = 10000
	var diverted := 0
	var partial := 0
	for day in range(1, 121):
		WSData.system_counter = day
		B.on_day_pass()
		var t: Dictionary = state.get("partnership", {}).get("active", {})
		if t.get("phase") == "sold":
			P.decide(state, "claim", t.key)
		elif t.get("phase") == "stalled":
			if t.gross > 0:
				partial += 1
			var route := P.redirect_offer(state)
			if route.is_empty():
				P.decide(state, "give", t.key)
			else:
				var old := WSData.get_player_money()
				var cash := int(state.actors[t.carrier].cash)
				_check(P.decide(state, "redirect", route.key), "转运")
				_check(state.actors[t.carrier].cash == cash + route.cost, "改道运费交给承运人")
				_check(t.eta > day and WSData.get_player_money() == old - route.cost and not P.decide(state, "redirect", route.key), "运费与时效")
				diverted += 1
		var offers := P.offers(state)
		if not offers.is_empty():
			P.start(state, offers.back().key)
		_check(B.verify_invariants(state).ok and WSData.get_player_money() + state.player_net_cash_out == 10000, "逐日守恒 %d" % day)
	_check(diverted > 0 and partial > 0 and state.partnership.trips > 20, "真实部分成交、改道和连续经营")

func _compare_route_plans() -> void:
	for plan in ["first", "expand", "redirect"]:
		var state := B.reset_state(0)
		WSData.player_data.money = 10000
		var destinations := {}
		var stalled := 0
		var reroutes := 0
		for day in range(1, 121):
			WSData.system_counter = day
			B.on_day_pass()
			var book: Dictionary = state.get("partnership", {})
			var trip: Dictionary = book.get("active", {})
			if trip.get("phase") == "sold":
				var can_open: bool = trip.gross >= P.BRANCH_COST and not book.branches.has(trip.dest)
				P.decide(state, "branch" if can_open else "claim", trip.key)
			elif trip.get("phase") == "stalled":
				if not trip.get("counted_stall", false):
					stalled += 1
					trip.counted_stall = true
				var redirect := P.redirect_offer(state) if plan == "redirect" else {}
				if not redirect.is_empty() and P.decide(state, "redirect", redirect.key):
					reroutes += 1
				else:
					P.decide(state, "give", trip.key)
			var chosen := P.offers(state, plan == "expand")
			if chosen.is_empty() and plan == "expand":
				chosen = P.offers(state)
			if not chosen.is_empty():
				var option: Dictionary = chosen.back() if plan == "redirect" else chosen.front()
				if P.start(state, option.key, plan == "expand" and not book.get("branches", {}).has(option.dest)):
					destinations[option.dest] = int(destinations.get(option.dest, 0)) + 1
		var book: Dictionary = state.get("partnership", {})
		print("ROUTE_PLAN ", plan, " trips=", book.get("trips", 0), " net=", book.get("net", 0), " stalls=", stalled,
			" redirects=", reroutes, " dest=", destinations)
		_check(book.get("trips", 0) > 20 and destinations.size() >= 3 and B.verify_invariants(state).ok
			and WSData.get_player_money() + state.player_net_cash_out == 10000, "120日商路对照 " + plan)
