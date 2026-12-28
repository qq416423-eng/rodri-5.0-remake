extends RefCounted

# 每个市场一份铸额，旧档、未开厂地区不预建账本。与铸厂的熔炉库存分开。
const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const CAP := 60
const BASE := 24
const BONUS := 3
const MAX_TRADE := 5
const EMERGENCY := 510
const STANDARD := 450
const FLOAT_LIMIT := 180
const WOOD_LIMIT := 135
const CASH_FLOOR := 1000


static func city_for(loc: String) -> String:
	var city: String = C.LOCATION_TO_NODE.get(loc, "")
	return C.LOC_KRISTALA if city in [C.LOC_LIGHT_VILLAGE, C.LOC_WING_VILLAGE] else city


static func active(state: Dictionary, city: String) -> bool:
	return C.FEATURE_ENABLED and city in C.CITY_LOCATIONS and state.get("enabled", false) and state.get("nodes", {}).has(city) and EconomyStage5IndustryProjectsUtils.is_enabled(state)


static func book(state: Dictionary, city: String) -> Dictionary:
	return state.get("nodes", {}).get(city, {}).get("mint", {})


static func _ensure(state: Dictionary, city: String) -> Dictionary:
	var node: Dictionary = state.nodes[city]
	if not node.has("mint"):
		node.mint = {"room": CAP, "heat": 0}
	return node.mint


static func _refill(b: Dictionary) -> int:
	return BASE + BONUS * mini(MAX_TRADE, int(b.get("sold", 0))) - int(b.get("heat", 0))


static func describe(state: Dictionary, city: String) -> String:
	if not active(state, city):
		return "市场未启用，沿用手动铸价"
	var b := book(state, city)
	var msg := "%s · 同城余量%d/%d锭 · 预计补%d（上次成交%d件）\n信用%d · 物价压力＋%d%%" % [
		C.LOCATION_LABEL[city], b.get("room", CAP), CAP, _refill(b), b.get("sold", 0),
		100 - int(b.get("heat", 0)) * 3, b.get("heat", 0)]
	if b.has("rush"):
		msg += " · 下炉急铸"
	if b.has("due"):
		msg += " · 家户欠款%d，第%d天到期" % [b.due, b.start + 7]
	elif b.has("until"):
		msg += " · 周转金待用至第%d天" % b.until
	if b.has("meal"):
		msg += "\n" + str(b.meal)
	if b.has("event"):
		msg += "\n" + str(b.event)
	return msg


static func toggle(state: Dictionary, city: String, key: String) -> bool:
	if not active(state, city) or key not in ["rush", "fund", "wood"]:
		return false
	var b := _ensure(state, city)
	if b.erase(key):
		if key == "fund":
			_refund(state, city, b)
		return true
	if key == "rush" and int(b.heat) > 0:
		return false
	b[key] = true
	return true


# 急铸只授权下一炉，透支市场信用。足色铸额用尽时留锭停火，不吞燃料。
static func strike(b: Dictionary, qty: int) -> int:
	if qty <= 0:
		return 0
	if b.is_empty():
		return qty * STANDARD
	if b.erase("rush"):
		b.heat = mini(12, ceili(float(qty) * 0.4))
		return qty * EMERGENCY
	b.room -= qty
	return qty * STANDARD


static func limit(b: Dictionary) -> int:
	return 30 if b.is_empty() or b.has("rush") else int(b.room)


static func _wallets(state: Dictionary) -> Dictionary:
	return EconomyStage5IndustryProjectsUtils.ensure_stage5_state(state).escrow_wallets


# 只从当日新铸款截留，钱匣旧款、玩家钱包不补款。每城同时一笔。
static func deposit(state: Dictionary, city: String, day: int, net: int) -> int:
	var b := book(state, city)
	if net < FLOAT_LIMIT or not b.has("fund") or b.has("due") or b.has("until") or int(b.heat) > 0 or day < int(b.get("retry", 0)):
		return 0
	var wallets := _wallets(state)
	wallets["mint_" + city] = FLOAT_LIMIT
	state.player_net_cash_out += FLOAT_LIMIT
	b.until = day + 5
	return FLOAT_LIMIT


static func _pay_player(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	WSData.update_money(amount, false)
	state.player_net_cash_out -= amount
	EconomyUtils.record_income(amount)


static func _refund(state: Dictionary, city: String, b: Dictionary) -> void:
	if not b.erase("until"):
		return
	var wallets := _wallets(state)
	_pay_player(state, int(wallets.get("mint_" + city, 0)))
	wallets.erase("mint_" + city)


# 在既有商队当场交货路径里仅补一件的现金缺口。拒绝替无需求、超报价、已能付款的买家垫资。
static func advance(state: Dictionary, city: String, buyer_id: String, uid: String, price: int, day: int) -> int:
	var b := book(state, city)
	if not active(state, city) or not b.has("until") or day > b.until or buyer_id != C.NODE_PRIMARY_ACTOR[city] or price <= 0:
		return 0
	var buyer: Dictionary = state.actors[buyer_id]
	var need := EconomyMarketBgUtils.get_buyer_demand(state, buyer_id, buyer, city, uid, price)
	var gap := price - int(need.spendable)
	if need.need < 1 or price > need.limit or gap < 1 or gap > FLOAT_LIMIT:
		return 0
	var test := buyer.duplicate()
	test.cash += gap
	if EconomyMarketBgUtils.get_buyer_demand(state, buyer_id, test, city, uid, price).payable < 1:
		return 0
	var wallets := _wallets(state)
	if wallets.get("mint_" + city, 0) != FLOAT_LIMIT:
		return 0
	wallets["mint_" + city] -= gap
	buyer.cash += gap
	_refund(state, city, b)
	b.due = gap + gap / 10
	b.start = day
	b.event = "第%d天垫%d，家户购入%s" % [day, gap, C.GOODS_LABEL[uid]]
	return 1


# 日结前归还，只动用家户安全线以上、未预留的现钱。逾期两周核销，不给玩家虚补。
static func open_day(state: Dictionary, city: String, day: int) -> void:
	var b := book(state, city)
	if b.is_empty() or int(b.get("day", -1)) >= day:
		return
	b.day = day
	if b.has("until") and day > b.until:
		_refund(state, city, b)
		b.retry = day + 2
	if not b.has("due") or day < b.start + 7:
		return
	var buyer: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[city]]
	var safe := C.HH_KRISTALA_SAFETY_CASH if city == C.LOC_KRISTALA else C.HH_SAFETY_CASH
	var paid := mini(int(b.due), EconomyMarketPilot1AUtils.get_actor_spendable_cash(buyer, safe))
	if paid > 0:
		buyer.cash -= paid
		b.due -= paid
		_pay_player(state, paid)
		b.event = "第%d天家户还款%d" % [day, paid]
	if b.due == 0 or day >= b.start + 21:
		if b.due > 0:
			b.event = "第%d天坏账%d，暂停垫款" % [day, b.due]
			b.erase("fund")
		b.erase("due")
		b.erase("start")


static func close_day(node: Dictionary, day: int) -> void:
	var b: Dictionary = node.mint
	if int(b.get("closed", -1)) >= day:
		return
	b.closed = day
	var sold := 0
	for qty in node.daily_traded.values():
		sold += int(qty)
	b.sold = sold
	b.room = mini(CAP, int(b.room) + _refill(b))
	b.heat = maxi(0, int(b.heat) - 2)


# 市集兜底采购只在本城有实物余量时启用，每城每日一木，成交即烧。
static func buy_wood(state: Dictionary, city: String, day: int) -> int:
	var b := book(state, city)
	if not active(state, city) or not b.has("wood") or int(b.get("bought", -1)) >= day:
		return 0
	var id: String = C.NODE_PRIMARY_ACTOR[city]
	var price := EconomyMarketBgUtils.get_node_unit_price(state, city, C.GOODS_TIMBER)
	if WSData.get_player_money() - mini(price, WOOD_LIMIT) < CASH_FLOOR:
		return 0
	if EconomyStage2MarketUtils.get_sellable_stock(state, id, C.GOODS_TIMBER) <= 3:
		_order_market_wood(state, city, day, b)
		return 0
	if price > WOOD_LIMIT:
		return 0
	if not WSData.update_money(-price, false):
		return 0
	var seller: Dictionary = state.actors[id]
	seller.cash += price
	state.player_net_cash_out += price
	EconomyUtils.record_spend(price)
	EconomyMarketBgUtils._consume_stock(state, seller, C.GOODS_TIMBER, 1)
	EconomyStage6StateFinanceWarUtils.collect_settled_market_levy(state, city, id, price, day)
	b.bought = day
	return price


# 工匠有铸款工资才开伙。先让家户成交，再买在场车队的余粮或家户第四份粮。
static func worker_meal(state: Dictionary, city: String, day: int) -> void:
	var b := book(state, city)
	if not b.has("shift") or not active(state, city) or int(b.shift) > day or int(b.get("meal_day", -1)) >= day:
		return
	if day > int(b.shift) + 2:
		b.erase("shift")
		return
	var price := EconomyMarketBgUtils.get_node_unit_price(state, city, C.GOODS_BREAD)
	var key := "artisan_bench_" + city
	var wallets := _wallets(state)
	if int(wallets.get(key, 0)) < price or price > 140:
		return
	var sellers := C.CARRIER_ACTORS.duplicate()
	sellers.append(C.NODE_PRIMARY_ACTOR[city])
	for id: String in sellers:
		var merchant := id in C.CARRIER_ACTORS
		var actor: Dictionary = state.actors[id]
		if merchant and (actor.loc != city or not EconomyMarketBgUtils.carrier_available(state, id)):
			continue
		if EconomyStage2MarketUtils.get_sellable_stock(state, id, C.GOODS_BREAD) <= (0 if merchant else 3):
			continue
		wallets[key] -= price
		actor.cash += price
		EconomyMarketBgUtils._consume_stock(state, actor, C.GOODS_BREAD, 1)
		EconomyMarketBgUtils._record_node_traded(state.nodes[city], C.GOODS_BREAD, 1)
		EconomyStage6StateFinanceWarUtils.collect_settled_market_levy(state, city, id, price, day)
		b.meal_day = day
		b.meals = int(b.get("meals", 0)) + 1
		b.erase("shift")
		b.meal = "第%d天工匠向%s买粮，付%d" % [day, C.CARRIER_NAME.get(id, "家户"), price]
		return


# 地区信用分数（100 - 3*heat）：决定商号愿预付比例、是否要担保、以及通商协议最长天数
static func get_city_credit(state: Dictionary, city: String) -> int:
	var b := book(state, city)
	if b.is_empty():
		return 100
	return clampi(100 - int(b.get("heat", 0)) * 3, 40, 100)


static func get_credit_trade_terms(state: Dictionary, city: String) -> Dictionary:
	var credit := get_city_credit(state, city)
	if credit >= 92:
		return {"credit": credit, "max_pact_days": 15, "require_collateral": false, "prepay_cap_pct": 100}
	if credit >= 80:
		return {"credit": credit, "max_pact_days": 10, "require_collateral": false, "prepay_cap_pct": 75}
	return {"credit": credit, "max_pact_days": 5, "require_collateral": true, "prepay_cap_pct": 40}


# 真实商贸履约恢复地区信用（每实交 2 件降 1 点热压，绝不靠重开界面消除）
static func restore_credit_via_fulfillment(state: Dictionary, city: String, fulfilled_units: int) -> Dictionary:
	var b := book(state, city)
	if b.is_empty() or fulfilled_units < 2:
		return {"ok": false, "credit": get_city_credit(state, city)}
	var old_heat := int(b.get("heat", 0))
	var cut := mini(old_heat, fulfilled_units / 2)
	b["heat"] = old_heat - cut
	return {"ok": true, "heat_reduced": cut, "credit": get_city_credit(state, city)}


# 矿林到铸厂原料调拨：明确区分同地搬运(local_carry)与异地车队运输(caravan_haul)，二者互斥且守恒
# 铸钱厂开启市集采购后，家户可从有余木的市场进货补仓。
static func _order_market_wood(state: Dictionary, city: String, day: int, mint: Dictionary) -> void:
	if int(mint.get("wood_order_day", -1)) >= day:
		return
	mint["wood_order_day"] = day
	for shipment in state.get("in_transit", []):
		if shipment.get("mint_haul", false) and shipment.get("to") == city and shipment.get("goods_uid") == C.GOODS_TIMBER:
			return
	var sources: Array = C.NODE_PRIMARY_ACTOR.keys().filter(func(loc): return loc != city and state.nodes.has(loc))
	sources.sort_custom(func(a, b): return EconomyMarketBgUtils._get_route_days(a, city, state) < EconomyMarketBgUtils._get_route_days(b, city, state))
	for from_loc: String in sources:
		var source: String = C.NODE_PRIMARY_ACTOR[from_loc]
		if EconomyStage2MarketUtils.get_sellable_stock(state, source, C.GOODS_TIMBER) < 7:
			continue
		var result := dispatch_mint_material_transfer(state, from_loc, city, C.GOODS_TIMBER, 3, day, true)
		if result.ok:
			mint["event"] = "家户从%s补购3木，预计第%d天到货。" % [C.LOCATION_LABEL.get(from_loc, from_loc), result.get("arrive_day", day)]
			return


static func dispatch_mint_material_transfer(
	state: Dictionary, from_loc: String, to_city: String, goods_uid: String, qty: int, day: int, purchase := false
) -> Dictionary:
	if qty <= 0 or not state.get("nodes", {}).has(from_loc) or not state.get("nodes", {}).has(to_city):
		return {"ok": false, "reason": "invalid_transfer"}
	var src_actor_id: String = str(C.NODE_PRIMARY_ACTOR.get(from_loc, ""))
	var dst_actor_id: String = str(C.NODE_PRIMARY_ACTOR.get(to_city, ""))
	if not state.get("actors", {}).has(src_actor_id) or not state.get("actors", {}).has(dst_actor_id):
		return {"ok": false, "reason": "actor_missing"}
	if EconomyStage2MarketUtils.get_sellable_stock(state, src_actor_id, goods_uid) < qty:
		return {"ok": false, "reason": "insufficient_source_stock"}
	var src_actor: Dictionary = state["actors"][src_actor_id]
	var dst_actor: Dictionary = state["actors"][dst_actor_id]
	var local := city_for(from_loc) == to_city
	if not local and EconomyMarketPilot1BUtils.is_route_disrupted(state, from_loc, to_city, day):
		return {"ok": false, "reason": "route_disrupted"}
	var unit_price := EconomyMarketBgUtils.get_node_unit_price(state, from_loc, goods_uid) if purchase else 0
	var trade := EconomyStage6StateFinanceWarUtils.get_live_route_trade_effect(state, from_loc, to_city, goods_uid, unit_price, day) if purchase else {}
	if trade.get("blocked", false):
		return {"ok": false, "reason": "trade_blocked"}
	var days := 0 if local else EconomyMarketBgUtils._get_route_days(from_loc, to_city, state)
	var freight := 0 if local else qty * EconomyMarketBgUtils._get_porter_unit_fee(days)
	var tariff := qty * int(trade.get("tariff_per_unit", 0))
	var price := qty * unit_price
	if purchase and goods_uid == C.GOODS_TIMBER and price + freight + tariff > qty * WOOD_LIMIT:
		return {"ok": false, "reason": "over_market_budget"}
	var reserve := C.HH_SAFETY_CASH if purchase else 0
	if EconomyMarketPilot1AUtils.get_actor_spendable_cash(dst_actor, reserve) < price + freight + tariff:
		return {"ok": false, "reason": "insufficient_freight_cash", "freight": freight}
	if price > 0:
		EconomyMarketBgUtils._transfer_cash(dst_actor, src_actor, price)
		EconomyStage6StateFinanceWarUtils.collect_settled_market_levy(state, from_loc, src_actor_id, price, day)
	if tariff > 0:
		dst_actor.cash -= tariff
		EconomyStage6StateFinanceWarUtils.settle_route_tariffs(state, trade.levies, tariff)
	if local:
		EconomyMarketBgUtils._move_stock(src_actor, dst_actor, goods_uid, qty)
		return {"ok": true, "mode": "local_carry", "days": 0, "freight": 0, "qty": qty}
	var half_load: int = freight / 2
	var half_unload: int = freight - half_load
	if half_load > 0:
		EconomyMarketBgUtils._transfer_cash(dst_actor, src_actor, half_load)
	if half_unload > 0:
		dst_actor["cash"] = int(dst_actor["cash"]) - half_unload
		state["escrow_cash"] = int(state.get("escrow_cash", 0)) + half_unload
	EconomyMarketBgUtils._move_stock_out_only(src_actor, goods_uid, qty)
	var seq: int = int(state.get("next_seq", 1))
	state["next_seq"] = seq + 1
	state["in_transit"].append({
		"id": "mint_haul_%d" % seq,
		"actor": dst_actor_id,
		"from": from_loc,
		"to": to_city,
		"goods_uid": goods_uid,
		"qty": qty,
		"porter_escrow": half_unload,
		"depart_day": day,
		"arrive_day": day + days,
		"mint_haul": true,
	})
	return {"ok": true, "mode": "caravan_haul", "days": days, "freight": freight, "qty": qty, "arrive_day": day + days}

