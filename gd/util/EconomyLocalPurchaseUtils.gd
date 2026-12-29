# 城村采购共用第二阶段的柜台、竞价顺序、托管款和待提货仓。
# 报价只返回数量和编号，实际付款时再从同一地点的货主重新取账。
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const D = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")
const S = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const H = preload("res://gd/util/EconomySquadSupplyUtils.gd")
const V = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const TERM_DAYS := 6
const LOT_SIZE := 8


static func _board(state: Dictionary) -> Dictionary:
	return state.get(S.STAGE2_KEY, {})


static func _ask(state: Dictionary, loc: String, uid: String) -> int:
	var node := D.get_reference_market_code(loc)
	var ref: int = C.REF_PRICE[uid]
	if not state.get("nodes", {}).has(node):
		return ref
	return maxi(ref * 9 / 10, EconomyMarketBgUtils.get_node_unit_price(state, node, uid))


static func _open_at(state: Dictionary, loc: String, uid: String = "") -> Array:
	var result := []
	for bid in _board(state).get("standing_bids", []):
		if bid.status == "open" and bid.loc == loc and (uid.is_empty() or bid.goods_uid == uid):
			result.append(bid)
	return result


static func _specialty(loc: String) -> String:
	if loc == C.LOC_LIGHT_VILLAGE:
		return C.GOODS_LINEN
	if D.is_village_code(loc):
		return V.resolve_subvillage_config(loc).get("outbound_goods", "")
	if loc == D.LOC_SKAR:
		return C.GOODS_SALT
	return C.CITY_PRODUCTION_PROFILE.get(loc, {}).get("primary", "")


# 腹地生产本就计入城市总量。有约在先的村子可在本地留下当批的一件，
# 其余仍入城。不会从城市旧库存倒送到村口，也不会改动全区总产出。
static func produce_regional(state: Dictionary, city: String, uid: String, qty: int, day: int) -> void:
	var household: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[city]]
	var best: Dictionary = {}
	for bid in _board(state).get("standing_bids", []):
		if bid.status != "open" or not bid.get("regional", false) or bid.goods_uid != uid:
			continue
		if bid.created_day >= day or bid.expire_day < day or D.get_reference_market_code(bid.loc) != city:
			continue
		var ledger: Dictionary = state.get(D.LEDGERS_KEY, {}).get(bid.loc, {})
		var family: Dictionary = ledger.get("buyers", {}).get("households", {})
		if not H.is_household_seller(family) or D._get_buyer_free_storage(family) < 1 or bid.unit_price < _ask(state, bid.loc, uid):
			continue
		if ledger.get("harvest_day") == day or family.stock.get(uid, 0) >= 3:
			continue
		if best.is_empty() or bid.unit_price > best.unit_price or (bid.unit_price == best.unit_price and bid.seq_id < best.seq_id):
			best = bid
	if not best.is_empty() and qty > 0:
		var ledger: Dictionary = state.local_ledgers[best.loc]
		ledger.harvest_day = day
		EconomyMarketBgUtils._produce_stock(state, ledger.buyers.households, uid, 1)
		qty -= 1
	EconomyMarketBgUtils._produce_stock(state, household, uid, qty)


static func _offer(list: Array, id: String, label: String, seller: Dictionary, available: int, actual: bool) -> void:
	if available < 1:
		return
	var item := {"id": id, "label": label, "qty": available}
	if actual:
		item.wallet = seller
	list.append(item)


static func _suppliers(state: Dictionary, loc: String, uid: String, actual: bool) -> Array:
	var result := []
	var ledger: Dictionary = state.get(D.LEDGERS_KEY, {}).get(loc, {})
	# 城村统筹户先卖积货。普通村庄没有城市库存的提货权。
	var owner: String = C.NODE_PRIMARY_ACTOR.get(loc, "")
	var local: Dictionary = state.actors.get(owner, {})
	if not local.is_empty() and local.get("loc") == loc:
		var keep := 2 if uid == C.GOODS_BREAD or loc == C.LOC_LIGHT_VILLAGE else 1
		var available := S.get_sellable_stock(state, owner, uid) - keep
		_offer(result, owner, "村中货栈" if D.is_village_code(loc) else "城内货栈", local, available, actual)
	if loc == D.LOC_SKAR:
		var island: Dictionary = state.get("skar_local_source", {})
		_offer(result, "island", "岛上货栈", island, int(island.get("stock", {}).get(uid, 0)) - 1, actual)
	var village: Dictionary = V.get_1b_readonly(state).get("subvillages", {}).get(loc, {})
	if village.get("separate_owner", false) and uid == village.get("outbound_goods"):
		var farm: Dictionary = village.owner_wallet
		_offer(result, "farm", "本村盐户", farm, int(farm.stock.get(uid, 0)) - 1, actual)
	for id in ledger.get("buyers", {}):
		var seller: Dictionary = ledger.buyers[id]
		if not H.is_household_seller(seller):
			continue
		if seller.role == "producer" and not ((id == "weaver" and uid == C.GOODS_LINEN) or (id == "wax_maker" and uid == C.GOODS_WAX)):
			continue
		var locked := maxi(0, int(seller.get("earmarked", {}).get(uid, 0)))
		for demand in ledger.get("demands", []):
			if demand.buyer_id == id and demand.uid == uid:
				locked += int(demand.fulfilled_qty)
		# 新产的村货可交付，其余家户留一件自用。工程材料、公仓和已承诺的订单均不出售。
		var keep := 0 if (seller.role == "household" and D.is_village_code(loc) and uid == ledger.get("order_crop")) else 1
		_offer(result, id, seller.get("name", "本地家户"), seller, int(seller.stock.get(uid, 0)) - locked - keep, actual)
	for carrier in C.CARRIER_ACTORS:
		var merchant: Dictionary = state.actors.get(carrier, {})
		if merchant.get("loc") == loc and EconomyMarketBgUtils.carrier_available(state, carrier):
			_offer(result, carrier, C.CARRIER_NAME[carrier], merchant, S.get_sellable_stock(state, carrier, uid), actual)
	return result


static func _pickup_qty(state: Dictionary, loc: String, uid: String) -> int:
	return int(_board(state).get("pickup_ready", {}).get(loc, {}).get("player", {}).get(uid, 0))


static func preview(state: Dictionary, loc: String, uid: String) -> Dictionary:
	if not state.get("enabled", false) or uid not in C.CORE_GOODS or not (loc == D.LOC_SKAR or C.LOCATION_TO_NODE.has(loc) and (D.is_village_code(loc) or D.is_city_code(loc))):
		return {}
	var view := state
	var farm: bool = V.SUBVILLAGE_CONFIG.get(loc, {}).get("separate_owner", false) and uid == C.GOODS_SALT
	if farm and V.get_1b_readonly(state).is_empty():
		view = D.quote_state(state)
		view.nodes = state.nodes.duplicate(true)
		V.ensure_1b_state(view)
	if not state.get(D.LEDGERS_KEY, {}).has(loc):
		if is_same(state, view):
			view = D.quote_state(state)
		D.ensure_local_ledger(view, loc)
	var sources := _suppliers(view, loc, uid, false)
	var offered := 0
	for source in sources:
		offered += int(source.qty)
	var price := _ask(state, loc, uid)
	var competition := 0
	var own := {}
	var entries := _open_at(state, loc)
	var day: int = state.last_sim_day
	for bid in entries:
		if bid.goods_uid != uid:
			continue
		if bid.bidder_id == "player":
			own = bid.duplicate(true)
		elif bid.unit_price >= price and bid.expire_day >= day:
			competition += maxi(0, bid.qty - bid.filled_qty)
	var config := V.resolve_subvillage_config(loc) if D.is_village_code(loc) else {}
	var regional: bool = config.get("generic_1d", false) and config.get("outbound_goods") == uid
	var salt_works: bool = farm and V.get_1b_readonly(view).get("subvillages", {}).get(loc, {}).get("owner_wallet", {}).get("stock", {}).get(C.GOODS_BREAD, 0) > 1
	var can_supply: bool = offered > 0 or regional or salt_works or (loc == C.LOC_LIGHT_VILLAGE and uid in [C.GOODS_BREAD, C.GOODS_LINEN]) or (loc == C.LOC_WING_VILLAGE and uid in [C.GOODS_WAX, C.GOODS_TIMBER]) or (loc in C.CITY_LOCATIONS)
	return {"loc":loc, "uid":uid, "day":day, "serial":int(_board(state).get("bid_seq", 1)),
		"price":price, "sources":sources, "offered":offered, "competition":competition,
		"spot":maxi(0, offered - competition), "ready":_pickup_qty(state, loc, uid),
		"own":own, "full":entries.size() >= S.MAX_STANDING_SLOTS_PER_LOC, "regional":regional, "farm":farm,
		"can_supply":can_supply, "express":(price * 11 + 9) / 10, "expiry":day + TERM_DAYS}


static func _match(state: Dictionary, loc: String, uid: String, day: int, after_close: bool = false) -> Dictionary:
	var sold := {}
	var ask := _ask(state, loc, uid)
	var ledger: Dictionary = state.local_ledgers[loc]
	for source in _suppliers(state, loc, uid, true):
		var seller: Dictionary = source.wallet
		var result := S._match_seller(state, loc, uid, source.id, seller, source.qty, day, 0, [], false, ask, true)
		var turnover := 0
		var qty := 0
		for fill in result.fills:
			turnover += int(fill.seller_net)
			qty += int(fill.qty)
			if fill.bidder_id == "player":
				sold[source.label] = int(sold.get(source.label, 0)) + int(fill.qty)
		if qty == 0:
			continue
		if source.id == "weaver" and uid == C.GOODS_LINEN:
			# 日结以后成交的货款立即转给织户，下一次日结再记实绩。
			# 本日已经交足两匹并结过工钱时，不能靠分开下单多算一天。
			var counted: bool = ledger.get("shipment_day") == day and ledger.get("cloth_shipped", 0) >= 2 and ledger.get("late_order_day") != day
			H.pay_weaver(ledger, seller, qty, turnover, day)
			if after_close and not counted:
				ledger.late_order_day = day
				ledger.late_order_qty = ledger.cloth_shipped
		if state.nodes.has(loc):
			EconomyMarketBgUtils._record_node_traded(state.nodes[loc], uid, qty)
		if state.actors.has(source.id):
			EconomyStage6StateFinanceWarUtils.collect_settled_market_levy(state, loc, source.id, turnover, day)
		D._append_local_event(ledger, day, "%s交了%d件%s，收到%d德里。" % [source.label, qty, C.GOODS_LABEL[uid], turnover])
	return sold


static func _authenticated(state: Dictionary, loc: String) -> bool:
	return state.get("enabled", false) and not loc.is_empty() and loc == D.current_trade_location() and is_same(state, WSData.economy_data.get(C.DATA_KEY))


static func collect(state: Dictionary, loc: String, uid: String) -> Dictionary:
	if not _authenticated(state, loc) or uid not in C.CORE_GOODS:
		return {"ok":false, "reason":"wrong_location"}
	return S.pickup_standing_bid_goods(state, "player", loc, uid)


static func cancel(state: Dictionary, loc: String, id: String) -> Dictionary:
	if _authenticated(state, loc):
		for bid in _open_at(state, loc):
			if bid.bidder_id == "player" and bid.bid_id == id and bid.get("local_purchase", false):
				return S.cancel_standing_bid(state, id, loc)
	return {"ok":false, "reason":"invalid_bid"}


static func place(state: Dictionary, quote: Dictionary, choice: String) -> Dictionary:
	var loc: String = quote.get("loc", "")
	var uid: String = quote.get("uid", "")
	if not _authenticated(state, loc) or quote != preview(state, loc, uid):
		return {"ok":false, "reason":"stale"}
	if quote.full or not quote.own.is_empty() or quote.ready > 0 or not quote.can_supply:
		return {"ok":false, "reason":"counter_busy"}
	if choice not in ["one", "four", "spot", "small", "standard", "express"]:
		return {"ok":false, "reason":"bad_choice"}
	var immediate := choice in ["one", "four", "spot"]
	var qty := quantity(quote, choice)
	if qty <= 0 or (immediate and qty > quote.spot):
		return {"ok":false, "reason":"sold_out"}
	var price: int = quote.express if choice == "express" else quote.price
	var expiry: int = quote.day if immediate else quote.expiry
	var placed := S.place_standing_bid(state, "player", loc, uid, price, qty, expiry, expiry, S.MAX_STANDING_SLOTS_PER_LOC, true)
	if not placed.ok:
		return placed
	if quote.farm:
		V.ensure_1b_state(state)
	var ledger := D.ensure_local_ledger(state, loc)
	var bid: Dictionary = _board(state).standing_bids.back()
	if quote.farm:
		bid.farm = true
	if quote.regional:
		bid.regional = true
		ledger.order_crop = uid
	var sellers := _match(state, loc, uid, quote.day, true)
	var refund := 0
	if immediate and bid.status == "open":
		refund = int(S.cancel_standing_bid(state, bid.bid_id, loc).get("refund", 0))
	var taken := 0
	if immediate and bid.filled_qty > 0:
		taken = int(collect(state, loc, uid).get("qty", 0))
	return {"ok":true, "bid_id":placed.bid_id, "filled":bid.filled_qty, "taken":taken,
		"held":bid.escrow_cash, "paid":placed.max_escrow - refund - int(bid.escrow_cash),
		"refund":refund, "sellers":sellers, "expiry":expiry}


# 离线推演只结算副本。其到期余款仍在原单，载入真实世界再统一退款。
static func settle_day(state: Dictionary, day: int, live: bool) -> void:
	var sync := live and is_same(state, WSData.economy_data.get(C.DATA_KEY))
	for bid in _board(state).get("standing_bids", []):
		if not bid.get("local_purchase", false) or bid.bidder_id != "player" or bid.status not in ["open", "refund_pending"]:
			continue
		if bid.created_day >= day:
			continue
		if bid.status == "open" and day <= bid.expire_day and state.get(D.LEDGERS_KEY, {}).has(bid.loc):
			if bid.get("farm", false) and day % 3 == 0 and bid.unit_price >= _ask(state, bid.loc, C.GOODS_SALT):
				var wallet: Dictionary = V.get_1b_readonly(state).get("subvillages", {}).get(bid.loc, {}).get("owner_wallet", {})
				# 村里的盐工从独立盐户领口粮，只拿余粮开工，不挪用主城或村公仓。
				if wallet.get("stock", {}).get(C.GOODS_BREAD, 0) > 1 and wallet.stock.get(C.GOODS_SALT, 0) <= 1 and wallet.get("harvest_day") != day:
					wallet.harvest_day = day
					EconomyMarketBgUtils._consume_stock(state, wallet, C.GOODS_BREAD, 1)
					EconomyMarketBgUtils._produce_stock(state, wallet, C.GOODS_SALT, 1)
			_match(state, bid.loc, bid.goods_uid, day)
		if bid.status == "settled":
			if sync:
				_receipt(state, bid, day, 0)
			continue
		if day < bid.expire_day:
			continue
		if bool(bid.get("auto_renew", false)) and bid.status == "open" and int(bid.get("escrow_cash", 0)) >= int(bid.get("unit_price", 1)):
			if int(bid.get("unit_price", 0)) >= _ask(state, str(bid.loc), str(bid.goods_uid)):
				bid.expire_day = day + TERM_DAYS
				bid["renewed_count"] = int(bid.get("renewed_count", 0)) + 1
				continue
			else:
				bid["auto_renew"] = false
		if sync:
			var refund: int = bid.escrow_cash
			bid.escrow_cash = 0
			bid.status = "expired"
			S._refund_bidder_cash(state, "player", refund)
			_receipt(state, bid, day, refund)
		else:
			bid.status = "refund_pending"


static func quantity(quote: Dictionary, choice: String) -> int:
	match choice:
		"one": return 1
		"four", "small": return 4
		"spot": return int(quote.spot)
	return LOT_SIZE


static func _receipt(state: Dictionary, bid: Dictionary, day: int, refund: int) -> void:
	var message := "%s收购结清，%s已收%d/%d件。" % [D.get_location_display_name(bid.loc), C.GOODS_LABEL[bid.goods_uid], bid.filled_qty, bid.qty]
	if refund > 0:
		message += "退回%d德里。" % refund
	var ready := _pickup_qty(state, bid.loc, bid.goods_uid)
	if ready > 0:
		message += "尚有%d件在当地待提。" % ready
	if state.get(D.LEDGERS_KEY, {}).has(bid.loc):
		D._append_local_event(state.local_ledgers[bid.loc], day, message)
	GlobalMessageInterface.add_message({"content":message, "color":MessageConstants.MESSAGE_COLOR_ENUM.COMMON, "type":MessageConstants.MESSAGE_TYPE_ENUM.COMMON})


# 从托管单与未提实物生成一份清单，已领钱货不另存副本。
static func list_orders(state: Dictionary) -> Array:
	var rows := {}
	for bid in _board(state).get("standing_bids", []):
		if bid.get("bidder_id") != "player" or bid.status != "open":
			continue
		var key: String = bid.loc + "/" + bid.goods_uid
		rows[key] = {"loc":bid.loc, "uid":bid.goods_uid, "ready":0, "held":bid.escrow_cash, "expiry":bid.expire_day}
	var pickup: Dictionary = _board(state).get("pickup_ready", {})
	for loc in pickup:
		var stock: Dictionary = pickup[loc].get("player", {})
		for uid in stock:
			if stock[uid] <= 0:
				continue
			var key: String = loc + "/" + uid
			if not rows.has(key):
				rows[key] = {"loc":loc, "uid":uid, "held":0}
			rows[key].ready = stock[uid]
	return rows.values()


static func set_bid_auto_renew(state: Dictionary, bid_id: String, enabled: bool) -> Dictionary:
	for bid in _board(state).get("standing_bids", []):
		if bid is Dictionary and bid.get("bid_id") == bid_id and bid.get("bidder_id") == "player" \
				and bid.get("status") == "open" and bid.get("local_purchase", false):
			bid["auto_renew"] = enabled
			return {"ok": true, "bid_id": bid_id, "auto_renew": enabled}
	return {"ok": false, "reason": "bid_not_found"}


# 轮到的车行只在实际停靠点争购一件余货，当日提货，不占隔日柜台。
static func trade_local_surplus(state: Dictionary, day: int, live: bool = false) -> void:
	if day % 3 != 0:
		return
	var id: String = C.CARRIER_ACTORS[(day / 3) % C.CARRIER_ACTORS.size()]
	if not EconomyMarketBgUtils.carrier_available(state, id):
		return
	var carrier: Dictionary = state.actors[id]
	var loc: String = carrier.loc
	var seller: String = C.NODE_PRIMARY_ACTOR.get(loc, "")
	if seller.is_empty() or not state.nodes.has(loc) or S.count_open_standing_bids_at(state, loc) >= S.MAX_STANDING_SLOTS_PER_LOC:
		return
	if EconomyMarketBgUtils._get_total_actor_stock(carrier) >= EconomyMarketBgUtils.carrier_load_limit(carrier):
		return
	var best := 0
	var goods := ""
	for uid in C.CORE_GOODS:
		var surplus := S.get_sellable_stock(state, seller, uid) - 3
		if surplus <= 0 or int(carrier.stock.get(uid, 0)) >= 2:
			continue
		var score := mini(5, surplus) + (6 if not _open_at(state, loc, uid).is_empty() else 0)
		if score > best:
			best = score
			goods = uid
	if goods.is_empty():
		return
	var ask := _ask(state, loc, goods)
	var price := ask + 1
	if price > int(C.REF_PRICE[goods] * 1.15) or S._get_bidder_cash(state, id) < 2 * price:
		return
	var placed := S.place_standing_bid(state, id, loc, goods, price, 1, day, day)
	if not placed.ok:
		return
	var result := S._match_seller(state, loc, goods, seller, state.actors[seller], 1, day, 0, [], false, ask, true)
	# 本轮只有一件。按成交单号确定赢家，柜台里可能还有上轮待提的货。
	if result.fills.is_empty() or result.fills[0].bid_id != placed.bid_id:
		S.cancel_standing_bid(state, placed.bid_id, loc)
	if result.fills.is_empty():
		return
	var fill: Dictionary = result.fills[0]
	if fill.bid_id == placed.bid_id:
		S.pickup_standing_bid_goods(state, id, loc, goods, fill.qty)
		state.stats["carrier_bid_fills"] = int(state.stats.get("carrier_bid_fills", 0)) + 1
	elif fill.bidder_id == "player" and live and is_same(state, WSData.economy_data.get(C.DATA_KEY)):
		for bid in _board(state).standing_bids:
			if bid.bid_id == fill.bid_id and bid.status == "settled" and bid.get("local_purchase", false):
				_receipt(state, bid, day, 0)
				break
	EconomyMarketBgUtils._record_node_traded(state.nodes[loc], goods, fill.qty)
	EconomyStage6StateFinanceWarUtils.collect_settled_market_levy(state, loc, seller, fill.seller_net, day)
	var ledger: Dictionary = state.get(D.LEDGERS_KEY, {}).get(loc, {})
	if not ledger.is_empty():
		var winner: String = "主队" if fill.bidder_id == "player" else C.CARRIER_NAME.get(fill.bidder_id, "本地买家")
		D._append_local_event(ledger, day, "%s以%d德里竞得一件%s。" % [winner, fill.unit_price, C.GOODS_LABEL[goods]])
