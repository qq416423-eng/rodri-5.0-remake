# 玩家出资租一辆车。独立于商队自营的货和行程，双方共用本地库存、买家、行情和运价。
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const Stage5Utils = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const Stage6Utils = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const BRANCH_COST := 90
const WORK_ORDERS := 3
const WAIT_DAYS := 2
const ROUTE_HISTORY_DAYS := 12


static func _freight(state: Dictionary, book: Dictionary, carrier: String, days: int) -> int:
	var known: bool = state.actors[carrier].has("last_joint") or book.get("partners", {}).has(carrier)
	return EconomyMarketBgUtils._get_porter_unit_fee(days) - (4 if known else 0)


# 产地行商报现货价，销地只用已传回的收盘价。没有行情就不伪造买主。
static func offers(state: Dictionary, new_cities_only := false, include_auto_branches := false, market_day := -1) -> Array:
	var book: Dictionary = state.get("partnership", {})
	if not state.get("enabled", true) or book.has("active"):
		return []
	var day := market_day if market_day >= 0 else int(state.last_sim_day)
	var limit := 3 if book.get("branches", {}).size() >= 2 else 2
	var choices := []
	var repeat_pressure := {}
	for record in book.get("recent_legs", []):
		if day - int(record.day) <= ROUTE_HISTORY_DAYS:
			repeat_pressure[record.dest] = int(repeat_pressure.get(record.dest, 0)) + 1
	for src in C.ROUTE_SOURCES:
		for uid in src.goods:
			var spare: int = EconomyStage2MarketUtils.get_sellable_stock(state, src.actor, uid) - int(src.keep)
			if spare < 1:
				continue
			var buy := EconomyMarketBgUtils.get_node_unit_price(state, src.loc, uid)
			for carrier in C.CARRIER_ACTORS:
				if state.actors[carrier].get("status") == "suspended_exit" or not Stage6Utils.is_unit_available_for_civilian_schedule(state, carrier):
					continue
				var area: Array = C.CARRIER_SERVED_NODES[carrier]
				if not area.has(src.loc):
					continue
				for dest in area:
					if dest == src.loc or not C.CITY_LOCATIONS.has(dest):
						continue
					if new_cities_only and book.get("branches", {}).has(dest):
						continue
					var quote := EconomyStage2MarketUtils.route_quote(state, carrier, src.loc, dest, uid, day)
					if quote.is_empty() or EconomyMarketPilot1BUtils.is_route_disrupted(state, src.loc, dest, day):
						continue
					var te := Stage6Utils.get_live_route_trade_effect(state, src.loc, dest, uid, int(quote.price), day, true)
					if bool(te.get("blocked", false)):
						continue
					var base_days := EconomyMarketBgUtils._get_route_days(src.loc, dest)
					var days := EconomyMarketBgUtils._get_route_days(src.loc, dest, state)
					var fee := _freight(state, book, carrier, days)
					var tariff_unit := maxi(int(te.get("tariff_per_unit", 0)), 0)
					var margin := int(quote.price) - buy - fee - tariff_unit
					if margin <= 0:
						continue
					var qty := mini(mini(spare, limit), int(quote.qty))
					var inbound := EconomyStage2MarketUtils.get_node_in_transit_qty(state, dest, uid)
					var demand_left := maxi(0, int(quote.qty) - inbound)
					var expected := maxi(0, margin - int(quote.discount))
					if demand_left < qty:
						expected = expected * (demand_left + 1) / (qty + 1)
					choices.append({"carrier": carrier, "origin": src.loc, "dest": dest, "uid": uid,
						"buy": buy, "fee": fee, "days": days, "bridge_saved_days": maxi(base_days - days, 0),
						"tariff_per_unit": tariff_unit, "exempt_by_pact": bool(te.get("exempt_by_pact", false)),
						"price": quote.price, "age": quote.age,
						"qty": qty, "margin": margin, "score": expected,
						"other_inbound": inbound, "recent_deliveries": int(repeat_pressure.get(dest, 0))})
	# 小单按日回报率排序，另一条按预期总利润排序。切换地点、开关面板均不重抽。
	var result := []
	for small in [true, false]:
		var best := {}
		var score := -INF
		for option in choices:
			if not result.is_empty() and option.dest == result[0].dest:
				continue
			var rating: float = float(option.score) / (option.days * (option.buy + option.fee)) if small else float(option.score * option.qty)
			# 连跑一城会更依赖旧行情。仍可选高利润老路，也让玩家看到可行的新买家。
			rating /= 1.0 + 0.35 * float(option.recent_deliveries)
			if rating > score:
				score = rating
				best = option
		if best.is_empty():
			break
		best = best.duplicate(true)
		if small:
			best.qty = 1
		best.cost = (best.buy + best.fee) * best.qty
		best.key = "%d/%s/%s/%s/%s/%d/%d/%d" % [day, best.carrier, best.origin, best.dest, best.uid, best.qty, best.cost, best.price]
		best.key += "/%d/%d" % [best.days, best.tariff_per_unit]
		result.append(best)
	# 同时为每座已有成熟分号且开启自动续发的城市补充一条专属最优路线（供后台自动续发轮询，不影响前端双卡）
	if include_auto_branches and not new_cities_only and state.get("partnership") is Dictionary:
		var _branches: Dictionary = state["partnership"].get("branches", {})
		for _bcity in _branches.keys():
			if not bool(_branches[_bcity].get("auto_dispatch", false)):
				continue
			var _already := false
			for _r in result:
				if _r.dest == _bcity:
					_already = true
					break
			if _already:
				continue
			var _best_b := {}
			var _score_b := -INF
			for option in choices:
				if option.dest != _bcity:
					continue
				var _rt_b: float = float(option.score * option.qty) / (1.0 + 0.35 * float(option.recent_deliveries))
				if _rt_b > _score_b:
					_score_b = _rt_b
					_best_b = option
			if not _best_b.is_empty():
				_best_b = _best_b.duplicate(true)
				_best_b.cost = (_best_b.buy + _best_b.fee) * _best_b.qty
				_best_b.key = "%d/%s/%s/%s/%s/%d/%d/%d" % [day, _best_b.carrier, _best_b.origin, _best_b.dest, _best_b.uid, _best_b.qty, _best_b.cost, _best_b.price]
				_best_b.key += "/%d/%d" % [_best_b.days, _best_b.tariff_per_unit]
				_best_b["auto_branch_only"] = true
				result.append(_best_b)
	return result


static func _charge(state: Dictionary, cost: int) -> bool:
	if WSData.get_player_money() < cost or not WSData.update_money(-cost, true):
		return false
	EconomyUtils.record_spend(cost, EconomyConstants.CATEGORY_OTHER_SPEND)
	state.player_net_cash_out += cost
	return true


static func start(state: Dictionary, key: String, new_cities_only := false) -> bool:
	for offer in offers(state, new_cities_only, true):
		if offer.key != key:
			continue
		return _dispatch_offer(state, offer, int(state.last_sim_day))
	return false


# 只接收本次同步询价产生的条目，界面入口仍须按 key 重验。日结时 last_sim_day 还是昨日。
static func _dispatch_offer(state: Dictionary, offer: Dictionary, day: int) -> bool:
	if not _charge(state, offer.cost):
		return false
	var seller: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[offer.origin]]
	EconomyMarketBgUtils._move_stock_out_only(seller, offer.uid, offer.qty)
	seller.cash += offer.buy * offer.qty
	state.actors[offer.carrier].cash += offer.fee * offer.qty
	if not state.has("partnership"):
		state.partnership = {"partners": {}, "branches": {}, "net": 0, "trips": 0}
	state.partnership.active = {"carrier": offer.carrier, "origin": offer.origin, "dest": offer.dest,
		"uid": offer.uid, "qty": offer.qty, "initial": offer.qty, "cost": offer.cost, "gross": 0,
		"eta": day + offer.days, "phase": "road", "key": offer.key}
	return true


# 开张费形成分号营运金，每单补缺按实支出工料费（严禁无成本凭空印货）。
static func _supply_branches(state: Dictionary, day: int) -> void:
	var book: Dictionary = state.partnership
	var trip: Dictionary = book.get("active", {})
	var order_cost: int = maxi(10, int(BRANCH_COST / WORK_ORDERS))
	for city in book.branches:
		var shop: Dictionary = book.branches[city]
		if not shop.has("fund"):
			shop["fund"] = maxi(0, (WORK_ORDERS - int(shop.get("supplied", 0))) * order_cost)
		if shop.supplied >= WORK_ORDERS or day < shop.next:
			continue
		var hh: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[city]]
		if int(shop.get("fund", 0)) < order_cost or int(hh.get("cash", 0)) < order_cost:
			continue
		# 寻觅真实工料/承运收款方，保证分号工料支出严格资金守恒
		var payee_id: String = ""
		for pid in book.get("partners", {}).keys():
			if state.actors.has(pid) and pid != C.NODE_PRIMARY_ACTOR[city]:
				payee_id = str(pid)
				break
		if payee_id.is_empty():
			for cid in C.CARRIER_ACTORS:
				if state.actors.has(cid):
					payee_id = str(cid)
					break
		if payee_id.is_empty():
			continue
		for uid in C.CORE_GOODS:
			if trip.get("dest") == city and trip.uid == uid and trip.qty > 0:
				continue
			var threshold := 3 if uid == C.GOODS_BREAD else 1
			if EconomyMarketBgUtils._get_stock(hh, uid) >= threshold:
				continue
			if not payee_id.is_empty():
				EconomyMarketBgUtils._transfer_cash(hh, state.actors[payee_id], order_cost)
			shop["fund"] = int(shop.get("fund", 0)) - order_cost
			shop["spent"] = int(shop.get("spent", 0)) + order_cost
			EconomyMarketBgUtils._produce_stock(state, hh, uid, 1)
			EconomyMarketBgUtils._reduce_need_after_buy(hh, state.nodes[city], uid, 1)
			shop.supplied += 1
			shop.next = day + 3
			shop.last = uid
			EconomyMarketBgUtils._push_rumor(state, day, "supply_" + city, city,
				"%s分号拨款%d德里雇工赶制了一份%s，已交给当地缺货的居民。" % [C.LOCATION_LABEL[city], order_cost, C.GOODS_LABEL[uid]])
			break


# 已开分号的掌柜能在开市时先接洽，其他车要等本地同行出完货。缺口和支付上限不变。
static func on_market(state: Dictionary, day: int, opening: bool, sync_player := false) -> void:
	var book: Dictionary = state.partnership
	if opening:
		_supply_branches(state, day)
		# 独立市场推演只推进货物，不能通过副本收款或动用主队钱包。
		if sync_player and is_same(state, WSData.economy_data.get(C.DATA_KEY)):
			_process_branch_auto_dispatch(state, day)
	var trip: Dictionary = book.get("active", {})
	if trip.get("phase", "") not in ["road", "wait"] or day < trip.eta or opening != book.branches.has(trip.dest):
		return
	var node: Dictionary = state.nodes[trip.dest]
	var uid: String = trip.uid
	if trip.phase == "road":
		EconomyStage2MarketUtils.record_real_arrival_event(state, trip.dest, uid, trip.qty, day)
	var bid := EconomyMarketBgUtils.wholesale_bid(state, trip.dest, uid)
	var te := Stage6Utils.get_live_route_trade_effect(state, str(trip.get("leg_origin", trip.origin)), str(trip.dest), uid, int(bid.price), day, true)
	var tariff_unit := maxi(int(te.get("tariff_per_unit", 0)), 0)
	if te.blocked:
		trip.phase = "stalled"
		trip.key += "/blocked/" + str(day)
		trip.note = "口岸封锁，货物仍在车上。可等候或改道。"
		return
	var tariff_paid_total := 0
	var earlier := int(node.daily_traded.get(uid, 0))
	var left := int(bid.qty)
	for id in EconomyMarketBgUtils._get_local_buyers_for(trip.dest, uid):
		var buyer: Dictionary = state.actors[id]
		var n := EconomyMarketBgUtils._compute_buyer_willing_qty(state, id, buyer, trip.dest, uid, bid.price, mini(left, trip.qty))
		if n <= 0:
			continue
		left -= n
		var sale_cash: int = n * int(bid.price)
		var t_cut: int = mini(n * tariff_unit, sale_cash) if tariff_unit > 0 else 0
		buyer.cash -= sale_cash
		if t_cut > 0:
			Stage6Utils.settle_route_tariffs(state, te.levies, t_cut)
			tariff_paid_total += t_cut
		trip.gross += sale_cash - t_cut
		trip.qty -= n
		EconomyMarketBgUtils._add_stock(buyer, uid, n)
		EconomyMarketBgUtils._reduce_need_after_buy(buyer, node, uid, n)
		EconomyMarketBgUtils._record_node_traded(node, uid, n)
	trip.phase = "sold" if trip.qty == 0 else "stalled"
	trip.key += "/" + str(day)
	trip.note = "分号开市先成交" if opening else "当地买家已付清"
	if trip.qty > 0:
		trip.note = "本地已成交%d件，余货压仓" % earlier if earlier > 0 else "当地肯出钱的买家不够"
		if trip.has("rival") and earlier > 0:
			trip.note = "%s先成交，余货压仓" % EconomyStage3IntelPeerUtils.local_trader_name(trip.rival)
	if tariff_paid_total > 0:
		trip.note += "（实缴口岸关税%d）" % tariff_paid_total
	trip.erase("rival")
	EconomyMarketBgUtils._push_rumor(state, day, "partner", trip.dest,
		"%s来信，%s%s，%s。" % [EconomyStage3IntelPeerUtils.local_trader_name(trip.carrier), C.LOCATION_LABEL[trip.dest], C.GOODS_LABEL[uid], trip.note])


static func redirect_offer(state: Dictionary) -> Dictionary:
	var trip: Dictionary = state.get("partnership", {}).get("active", {})
	if trip.get("phase", "") != "stalled" or trip.has("redirected"):
		return {}
	var best := {}
	var day := int(state.last_sim_day)
	for city in C.CARRIER_SERVED_NODES[trip.carrier]:
		if city in [trip.dest, trip.origin] or not C.CITY_LOCATIONS.has(city):
			continue
		var quote := EconomyStage2MarketUtils.route_quote(state, trip.carrier, trip.dest, city, trip.uid, day)
		if quote.is_empty() or EconomyMarketPilot1BUtils.is_route_disrupted(state, trip.dest, city, day):
			continue
		var te := Stage6Utils.get_live_route_trade_effect(state, str(trip.dest), city, str(trip.uid), int(quote.price), day, true)
		if bool(te.get("blocked", false)):
			continue
		var days := EconomyMarketBgUtils._get_route_days(trip.dest, city, state)
		var cost: int = _freight(state, state.partnership, trip.carrier, days) * trip.qty
		var t_est: int = maxi(int(te.get("tariff_per_unit", 0)), 0) * mini(quote.qty, trip.qty)
		var expected := int(quote.price) * mini(quote.qty, trip.qty) - cost - t_est
		if expected > int(best.get("expected", 0)):
			best = {"dest": city, "cost": cost, "days": days, "expected": expected,
				"key": "%s/%d/%s/%d/%d" % [trip.key, day, city, cost, expected]}
	return best


# 按钮只传动作和旧报价标识，钱货、去向、期限均从当前存档重算。
static func decide(state: Dictionary, action: String, key: String, location: String = "", market_day := -1) -> bool:
	var book: Dictionary = state.get("partnership", {})
	var trip: Dictionary = book.get("active", {})
	if trip.is_empty():
		return false
	if action == "redirect":
		var route := redirect_offer(state)
		if route.is_empty() or key != route.key or not _charge(state, route.cost):
			return false
		state.actors[trip.carrier].cash += route.cost
		trip.cost += route.cost
		trip.redirected = true
		trip.leg_origin = trip.dest
		trip.dest = route.dest
		trip.phase = "road"
		trip.eta = int(state.last_sim_day) + route.days
		trip.key = route.key
		return true
	if key != trip.key:
		return false
	if trip.phase == "stalled":
		if action == "wait" and not trip.has("waited"):
			trip.waited = true
			trip.phase = "wait"
			trip.eta = int(state.last_sim_day) + WAIT_DAYS
			return true
		if action != "give" and not (action == "pickup" and location == trip.dest):
			return false
	elif trip.phase != "sold" or action not in ["claim", "branch"]:
		return false
	var invest := BRANCH_COST if action == "branch" else 0
	if invest > 0 and (trip.gross < invest or book.branches.has(trip.dest)):
		return false
	var payout := int(trip.gross) - invest
	if payout > 0:
		if not WSData.update_money(payout, true):
			return false
		state.player_net_cash_out -= payout
		EconomyUtils.record_income(payout, EconomyConstants.CATEGORY_OTHER_INCOME)
	var hh: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[trip.dest]]
	if action == "pickup":
		EconomyMarketBgUtils._add_goods_to_bag(trip.uid, trip.qty)
		state.stats.player_net_sold[trip.uid] = int(state.stats.player_net_sold.get(trip.uid, 0)) - trip.qty
	elif action == "give":
		EconomyMarketBgUtils._add_stock(hh, trip.uid, trip.qty)
		EconomyMarketBgUtils._reduce_need_after_buy(hh, state.nodes[trip.dest], trip.uid, trip.qty)
	else:
		book.partners[trip.carrier] = true
	if invest > 0:
		hh.cash += invest
		book.branches[trip.dest] = {"supplied": 0, "next": int(state.last_sim_day) + 1, "fund": invest, "spent": 0}
	var recent: Array = book.get("recent_legs", [])
	recent.append({"dest": trip.dest, "day": market_day if market_day >= 0 else int(state.last_sim_day)})
	while recent.size() > 8:
		recent.pop_front()
	book.recent_legs = recent
	book.trips += 1
	book.net += payout - trip.cost
	book.last = "%s%s · %s · 净收支%+d" % [C.LOCATION_LABEL[trip.dest], C.GOODS_LABEL[trip.uid],
		{"give": "赠余货", "pickup": "提货", "branch": "开分号", "claim": "收款"}[action], payout - trip.cost]
	book.erase("active")
	return true


# 批次二：成熟分号自动续发开关（自动收款并在现金充足时续发对应分号城市商路）
static func set_branch_auto_dispatch(state: Dictionary, city: String, enabled: bool) -> Dictionary:
	var book: Dictionary = state.get("partnership", {})
	var branches: Dictionary = book.get("branches", {})
	if not branches.has(city):
		return {"ok": false, "reason": "branch_not_found"}
	branches[city]["auto_dispatch"] = enabled
	return {"ok": true, "city": city, "auto_dispatch": enabled}


static func _process_branch_auto_dispatch(state: Dictionary, day: int) -> void:
	var book: Dictionary = state.get("partnership", {})
	var branches: Dictionary = book.get("branches", {})
	if branches.is_empty():
		return
	var trip: Dictionary = book.get("active", {})
	if not trip.is_empty():
		if str(trip.get("phase", "")) == "sold" and branches.has(trip.dest) and bool(branches[trip.dest].get("auto_dispatch", false)):
			decide(state, "claim", str(trip.get("key", "")), "", day)
		elif str(trip.get("phase", "")) == "stalled" and int(trip.get("stall_notified_day", -1)) != day:
			trip["stall_notified_day"] = day
			if GlobalMessageInterface != null and GlobalMessageInterface.has_method("show_center_message"):
				GlobalMessageInterface.show_center_message("【分号预警】发往%s的合伙商队压仓或受阻，请到布告栏处理改道/提货。" % C.LOCATION_LABEL.get(trip.dest, trip.dest), 2.8)
			return
		else:
			return
	if not book.get("active", {}).is_empty():
		return
	var auto_cities: Array = []
	for city in branches.keys():
		if bool(branches[city].get("auto_dispatch", false)):
			auto_cities.append(city)
	if auto_cities.is_empty():
		return
	# 按历史自动续发次数最少优先轮询，防止多座分号开启自动续发时次优城市被饿死
	auto_cities.sort_custom(func(a, b): return int(branches[a].get("auto_dispatched_trips", 0)) < int(branches[b].get("auto_dispatched_trips", 0)))
	var avail := offers(state, false, true, day)
	for target_city in auto_cities:
		for offer in avail:
			if offer.dest == target_city and WSData.get_player_money() >= int(offer.cost) + 300:
				if _dispatch_offer(state, offer, day):
					branches[offer.dest]["auto_dispatched_trips"] = int(branches[offer.dest].get("auto_dispatched_trips", 0)) + 1
					EconomyMarketBgUtils._push_rumor(state, day, "auto_branch_" + offer.dest, offer.dest,
						"%s分号已按自动续发指令发出%s商队。" % [C.LOCATION_LABEL.get(offer.dest, offer.dest), C.GOODS_LABEL.get(offer.uid, offer.uid)])
					return
