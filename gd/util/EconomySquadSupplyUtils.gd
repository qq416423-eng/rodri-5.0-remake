# 经营支柱终极总方案 · 交付二核心：开局基础分队、统一耗粮回程线、军饷防重、队长取舍与多户留价单
#
# 职责：
#   1. 开局基础分队（无墨言可用）：检查合格英雄、任命/混编/定位/召回/核查失联与 6 项基础单队令
#   2. 统一耗粮算法：与主队同口粮/同日数（保留零头 food_fraction），保证不拆队/拆队/借兵归建总消耗严格一致
#   3. 回程粮线与限价自动买粮：计算去程+驻守+返程+0.5天应急，买粮只动本地可售余量、不动村民保底粮
#   4. 统一军饷防重核算（主队/分队/商队/借调兵同一周期只结一次）
#   5. 队长追击前取舍（护车不被弱敌诱走）与副手技能协同（医疗/训练/侦查/交易，每项只算一次）
#   6. 多户凑单留价收购（延期至所有合资格卖家处理后再退余款，含0卖家到期日/错地提货/改价退款）
class_name EconomySquadSupplyUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const D1 = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")

const BASIC_ORDERS: Array[String] = [
	"follow",
	"patrol",
	"garrison",
	"escort_caravan",
	"lead_caravan",
	"recall",
]

# 与主队对齐的单位日耗粮（每人每天 0.1 份标准粮，昼夜各结半天 = 0.05/半天）
const DAILY_FOOD_PER_SOLDIER: float = 0.10
const EMERGENCY_BUFFER_DAYS: float = 0.50
const BUY_ORDERS_KEY: String = "multi_household_buy_orders"


# ------------------------------------------------------------------ 1. 开局基础分队（无须墨言）

static func can_appoint_basic_squad(_candidate_heroes: Array, _has_moyan: bool = false) -> Dictionary:
	var _eligible: Array = []
	for _h in _candidate_heroes:
		if not (_h is Dictionary):
			continue
		var _uid: String = str(_h.get("uid", ""))
		if _uid.is_empty() or _uid.begins_with("mod_") or bool(_h.get("is_player", false)):
			continue
		if bool(_h.get("busy", false)) or bool(_h.get("captured", false)):
			continue
		_eligible.append(_h)
	return {
		"can_appoint": not _eligible.is_empty(),
		"requires_moyan": false,
		"eligible_count": _eligible.size(),
		"eligible_heroes": _eligible,
		"hint": "" if not _eligible.is_empty() else "招募一名可独立带队的英雄",
	}


static func is_basic_order_allowed(_order_type: String) -> bool:
	return BASIC_ORDERS.has(_order_type)


# ------------------------------------------------------------------ 2. 统一耗粮与回程粮线

# 昼夜半天结粮（主队与分队完全同一套公式，保留小数零头，确保拆队前后总消耗完全一致）
static func consume_party_food_step(_party: Dictionary, _half_days: int = 1) -> Dictionary:
	var _headcount: int = maxi(int(_party.get("headcount", 0)) + int(_party.get("wounded_count", 0)) + int(_party.get("prisoner_count", 0)), 0)
	if _headcount <= 0 or _half_days <= 0:
		return {"consumed_units": 0, "exact_cost": 0.0, "starving": false}

	var _exact_cost: float = float(_headcount) * DAILY_FOOD_PER_SOLDIER * 0.5 * float(_half_days)
	var _acc: float = float(_party.get("food_fraction_acc", 0.0)) + _exact_cost
	var _whole_needed: int = int(floor(_acc + 0.00001))
	var _remainder: float = maxf(_acc - float(_whole_needed), 0.0)
	_party["food_fraction_acc"] = _remainder

	var _stock: int = maxi(int(_party.get("food_units", 0)), 0)
	var _consumed: int = mini(_stock, _whole_needed)
	var _deficit: int = _whole_needed - _consumed
	_party["food_units"] = _stock - _consumed
	_party["total_food_consumed_exact"] = float(_party.get("total_food_consumed_exact", 0.0)) + _exact_cost

	var _starving: bool = _deficit > 0
	if _starving:
		# 断粮仅扣士气，绝不凭空删队或无限叠罚
		_party["morale"] = maxi(int(_party.get("morale", 80)) - mini(_deficit * 2, 10), 10)
		_party["starving_days"] = int(_party.get("starving_days", 0)) + 1
	return {
		"consumed_units": _consumed,
		"exact_cost": _exact_cost,
		"deficit": _deficit,
		"remaining_food_units": int(_party["food_units"]),
		"starving": _starving,
	}


# 出发前与行军中的回程粮线估算
static func evaluate_return_trip_rations(
	_headcount: int,
	_food_units: float,
	_outbound_days: float,
	_stay_days: float,
	_return_days: float,
	_carry_weight: float = 0.0,
	_carry_cap: float = 100.0
) -> Dictionary:
	var _daily_need: float = maxf(float(maxi(_headcount, 1)) * DAILY_FOOD_PER_SOLDIER, 0.1)
	var _overweight_slow: float = 1.25 if _carry_cap > 0.0 and _carry_weight > _carry_cap else 1.0
	var _eff_outbound: float = _outbound_days * _overweight_slow
	var _eff_return: float = _return_days * _overweight_slow
	var _required_days: float = _eff_outbound + _stay_days + _eff_return
	var _recommended_days: float = _required_days + EMERGENCY_BUFFER_DAYS
	var _have_days: float = _food_units / _daily_need
	var _shortfall_days: float = maxf(_required_days - _have_days, 0.0)
	var _must_turn_back: bool = _have_days <= (_eff_return + EMERGENCY_BUFFER_DAYS)
	var _summary: String = "%d人，粮够%.1f天。去程%.1f天，守%.1f天，回来%.1f天，%s" % [
		_headcount,
		_have_days,
		_eff_outbound,
		_stay_days,
		_eff_return,
		("还缺%.1f天粮，另建议留%.1f天应急" % [_shortfall_days, EMERGENCY_BUFFER_DAYS]) if _shortfall_days > 0.0 else "余粮充足"
	]
	return {
		"daily_need_units": _daily_need,
		"have_days": _have_days,
		"required_days": _required_days,
		"recommended_days": _recommended_days,
		"shortfall_days": _shortfall_days,
		"shortfall_units": int(ceil(_shortfall_days * _daily_need)),
		"must_turn_back": _must_turn_back,
		"overweight": _overweight_slow > 1.0,
		"summary": _summary,
	}


# 路过城村按限价自动买粮（只动当地可售余量，绝不动村民保底粮，绝不透支随队经费）
static func auto_buy_rations_at_location(
	_state: Dictionary,
	_location_code: String,
	_squad: Dictionary,
	_needed_units: int,
	_max_unit_price: int
) -> Dictionary:
	if _needed_units <= 0:
		return {"ok": true, "bought": 0, "spent": 0}
	var _ledger: Dictionary = D1.ensure_local_ledger(_state, _location_code)
	var _shop: Dictionary = _ledger["buyers"].get("shop", {})
	var _shop_bread: int = int(_shop.get("stock", {}).get(C.GOODS_BREAD, 0))
	# 保留至少 1 份柜台/村内保底粮，不把本地口粮买绝
	var _sellable: int = maxi(_shop_bread - 1, 0)
	if _sellable <= 0:
		return {"ok": false, "bought": 0, "spent": 0, "reason": "local_no_surplus_bread"}

	var _unit_price: int = int(C.REF_PRICE.get(C.GOODS_BREAD, 100))
	if _unit_price > _max_unit_price:
		return {"ok": false, "bought": 0, "spent": 0, "reason": "price_above_cap", "unit_price": _unit_price}

	var _squad_cash: int = maxi(int(_squad.get("cash", 0)), 0)
	var _affordable: int = _squad_cash / maxi(_unit_price, 1)
	var _free_cap: int = maxi(int(_squad.get("carry_cap", 50)) - int(_squad.get("carry_used", 0)), 0)
	var _buy: int = mini(mini(_needed_units, _sellable), mini(_affordable, _free_cap))
	if _buy <= 0:
		return {"ok": false, "bought": 0, "spent": 0, "reason": "cash_or_capacity_insufficient"}

	var _spent: int = _buy * _unit_price
	_shop["stock"][C.GOODS_BREAD] = _shop_bread - _buy
	_shop["cash"] = int(_shop.get("cash", 0)) + _spent
	_state.player_net_cash_out += _spent
	_state.stats.player_net_sold[C.GOODS_BREAD] -= _buy
	_squad["cash"] = _squad_cash - _spent
	_squad["food_units"] = int(_squad.get("food_units", 0)) + _buy * 5 # 1 袋黑面包 = 5 标准粮点
	_squad["carry_used"] = int(_squad.get("carry_used", 0)) + _buy
	return {"ok": true, "bought": _buy, "spent": _spent, "remaining_local_bread": _shop["stock"][C.GOODS_BREAD]}


# ------------------------------------------------------------------ 3. 统一军饷防重核算

static func settle_unified_payroll(_parties: Array, _period_id: int) -> Dictionary:
	var _seen_soldier_ids: Dictionary = {}
	var _total_wage: int = 0
	var _per_party: Dictionary = {}
	for _p in _parties:
		if not (_p is Dictionary):
			continue
		var _pid: String = str(_p.get("id", ""))
		var _pwage: int = 0
		for _s in _p.get("soldiers", []):
			if not (_s is Dictionary):
				continue
			var _sid: String = str(_s.get("soldier_instance_id", ""))
			if not _sid.is_empty():
				if _seen_soldier_ids.has(_sid):
					continue # 同一周期内同一士兵（含借调/带商队）绝不重收军饷
				_seen_soldier_ids[_sid] = true
			if int(_s.get("last_wage_period", -1)) == _period_id:
				continue
			var _w: int = maxi(int(_s.get("wage", 5)), 0)
			_s["last_wage_period"] = _period_id
			_pwage += _w
			_total_wage += _w
		_per_party[_pid] = _pwage
	return {"period_id": _period_id, "total_wage": _total_wage, "per_party": _per_party, "unique_soldiers_paid": _seen_soldier_ids.size()}


# ------------------------------------------------------------------ 4. 队长追击前取舍与副手协同

static func evaluate_captain_pursuit(_squad: Dictionary, _enemy: Dictionary, _protected_target: Dictionary = {}) -> Dictionary:
	var _order: String = str(_squad.get("order", "patrol"))
	var _my_power: float = maxf(float(_squad.get("power", 10.0)), 1.0)
	var _enemy_power: float = maxf(float(_enemy.get("power", 10.0)), 1.0)
	var _dist_to_protected: float = float(_protected_target.get("distance_from_squad", 0.0))
	var _threat_to_protected: bool = bool(_enemy.get("threatening_protected", false))
	var _food_days: float = float(_squad.get("food_days", 3.0))
	var _return_days: float = float(_squad.get("return_days", 1.0))

	# 粮紧先停远追
	if _food_days <= _return_days + EMERGENCY_BUFFER_DAYS:
		return {"action": "hold_low_food", "pursue": false, "reason": "余粮贴近回程线，停止远追"}

	# 护商/护队时：若敌军并非威胁被保护车队，或是弱敌试图诱走护队，绝不离车远追
	if _order in ["escort_caravan", "follow"] and not _protected_target.is_empty():
		if not _threat_to_protected:
			return {"action": "stay_with_protected", "pursue": false, "reason": "没追诱敌，后方车队尚未安全过桥"}
		if _dist_to_protected > 120.0:
			return {"action": "return_to_protected", "pursue": false, "reason": "距保护目标过远，折返守车"}

	# 自主接敌保持 1.2 倍胜算门槛；劣势且无强攻令则规避
	if _my_power < _enemy_power * 1.2 and not bool(_squad.get("force_attack_confirmed", false)):
		return {"action": "evade_or_wait_reinforce", "pursue": false, "reason": "敌强我弱，先避险或等援军"}

	return {"action": "engage", "pursue": true, "reason": "条件满足，拦截目标"}


static func evaluate_deputy_synergy(_captain: Dictionary, _deputies: Array, _context: Dictionary = {}) -> Dictionary:
	var _skills: Dictionary = {}
	var _all_heroes: Array = [_captain]
	for _d in _deputies:
		if _all_heroes.size() >= 3:
			break # 单队含队长最多三名英雄
		_all_heroes.append(_d)

	# 每项技能取队内最高值且只结算一次，不叠加
	for _h in _all_heroes:
		if not (_h is Dictionary):
			continue
		for _sk in ["medicine", "training", "scout", "mobility", "trade", "engineering"]:
			_skills[_sk] = maxi(int(_skills.get(_sk, 0)), int(_h.get(_sk, 0)))

	var _danger_near: bool = bool(_context.get("danger_near", false))
	var _training_active: bool = int(_skills.get("training", 0)) >= 2 and not _danger_near and bool(_context.get("garrisoned", false))
	return {
		"hero_count": _all_heroes.size(),
		"max_skills": _skills,
		"can_field_triage": int(_skills.get("medicine", 0)) >= 2,
		"training_active": _training_active,
		"early_scout_bonus": int(_skills.get("scout", 0)) >= 2,
		"trade_negotiate_ready": int(_skills.get("trade", 0)) >= 2,
		"can_field_cart_repair": int(_skills.get("engineering", 0)) >= 2 and bool(_context.get("has_timber", false)),
	}


# ------------------------------------------------------------------ 5. 多户凑单留价收购（交付二：8匹布多户单）

static func _payer_present(state: Dictionary, payer_id: String, location: String) -> bool:
	if state.get("actors", {}).get(payer_id, {}).get("loc") != location:
		return false
	return payer_id not in C.CARRIER_ACTORS or EconomyMarketBgUtils.carrier_available(state, payer_id)


static func settle_expired_buy_orders(state: Dictionary, day: int) -> void:
	var orders: Dictionary = state.get(BUY_ORDERS_KEY, {}).get("orders", {})
	for id in orders:
		var order: Dictionary = orders[id]
		if order.status == "open" and day >= int(order.expiry_day) and state.actors.has(order.payer):
			settle_buy_order_end_of_day(state, id, day)


static func create_multi_household_buy_order(
	_state: Dictionary,
	_location_code: String,
	_pickup_location_code: String,
	_goods_uid: String,
	_target_qty: int,
	_unit_price: int,
	_expiry_day: int,
	payer_id: String = ""
) -> Dictionary:
	var payer: Dictionary = _state.get("actors",{}).get(payer_id,{})
	if payer.is_empty() or _target_qty <= 0 or _unit_price <= 0 or _target_qty > EconomyMarketPilot1AUtils.get_actor_spendable_cash(payer) / _unit_price or not C.CORE_GOODS.has(_goods_uid) or _expiry_day < int(_state.last_sim_day):
		return {"ok":false,"reason":"invalid_order_or_insufficient_funds"}
	if not _state.get("local_ledgers", {}).has(_location_code) or not _payer_present(_state, payer_id, _location_code):
		return {"ok": false, "reason": "payer_absent"}
	if _pickup_location_code != _location_code:
		return {"ok":false,"reason":"transport_required"}
	payer.cash -= _target_qty * _unit_price
	if not _state.has(BUY_ORDERS_KEY) or not (_state[BUY_ORDERS_KEY] is Dictionary):
		_state[BUY_ORDERS_KEY] = {"next_id": 1, "orders": {}}
	var _store: Dictionary = _state[BUY_ORDERS_KEY]
	var _oid: String = "mhbo_%d" % int(_store["next_id"])
	_store["next_id"] = int(_store["next_id"]) + 1
	var _escrow: int = maxi(_target_qty, 0) * maxi(_unit_price, 1)
	var _order: Dictionary = {
		"payer":payer_id,
		"order_id": _oid,
		"location_code": _location_code,
		"pickup_location_code": _pickup_location_code,
		"goods_uid": _goods_uid,
		"target_qty": maxi(_target_qty, 0),
		"filled_qty": 0,
		"picked_up_qty": 0,
		"unit_price": maxi(_unit_price, 1),
		"escrow_cash": _escrow,
		"refunded_cash": 0,
		"expiry_day": _expiry_day,
		"status": "open", # open | filled | cancelled | expired
		"deliveries": [],
	}
	_store["orders"][_oid] = _order
	return {"ok": true, "order_id": _oid, "order": _order}


# 单个或多个农户向同一留价单交货（不提前关闭未满余单）
static func is_household_seller(seller: Dictionary) -> bool:
	return bool(seller.get("present", false)) and seller.get("role") in ["producer", "household", "households", "shop"]


static func pay_weaver(ledger: Dictionary, seller: Dictionary, qty: int, paid: int, day: int) -> void:
	var wage := mini(paid, qty * 25)
	if qty < 1 or wage <= 0:
		return
	seller.cash -= wage
	seller.worker_cash = int(seller.get("worker_cash", 0)) + wage
	if ledger.get("shipment_day") != day:
		ledger.cloth_shipped = 0
	ledger.shipment_day = day
	ledger.wage_day = day
	ledger.cloth_shipped += qty
	if ledger.cloth_shipped >= 2:
		ledger.erase("missed_cloth_reason")
		ledger.erase("missed_cloth_day")


static func deliver_to_buy_order(_state: Dictionary, _order_id: String, _seller_id: String, _qty: int, _day: int) -> Dictionary:
	var _orders: Dictionary = _state.get(BUY_ORDERS_KEY, {}).get("orders", {})
	if not _orders.has(_order_id):
		return {"ok": false, "reason": "order_not_found"}
	var _o: Dictionary = _orders[_order_id]
	if str(_o["status"]) != "open":
		return {"ok": false, "reason": "order_not_open"}
	if maxi(_day, int(_state.last_sim_day)) > int(_o["expiry_day"]):
		return {"ok": false, "reason": "order_past_expiry"}
	var _rem: int = maxi(int(_o["target_qty"]) - int(_o["filled_qty"]), 0)
	var _take: int = mini(maxi(_qty, 0), _rem)
	if _take <= 0:
		return {"ok": false, "reason": "zero_fillable"}

	var seller: Dictionary = _state.get("local_ledgers",{}).get(_o.location_code,{}).get("buyers",{}).get(_seller_id,{})
	if not is_household_seller(seller):
		return {"ok":false,"reason":"unknown_seller"}
	var locked := maxi(0, int(seller.get("earmarked", {}).get(_o.goods_uid, 0)))
	_take = mini(_take, int(seller.stock.get(_o.goods_uid, 0)) - locked)
	var _pay: int = _take * int(_o["unit_price"])
	if _take <= 0 or _pay > int(_o.escrow_cash):
		return {"ok":false,"reason":"insufficient_goods_or_escrow"}
	seller.stock[_o.goods_uid] -= _take
	seller.cash += _pay
	if _seller_id == "weaver" and _o.goods_uid == C.GOODS_LINEN:
		pay_weaver(_state.local_ledgers[_o.location_code], seller, _take, _pay, _day)
	_o["filled_qty"] = int(_o["filled_qty"]) + _take
	_o["escrow_cash"] = int(_o["escrow_cash"]) - _pay
	_o["deliveries"].append({"seller_id": _seller_id, "qty": _take, "paid": _pay, "day": _day})
	if int(_o["filled_qty"]) >= int(_o["target_qty"]):
		_o["status"] = "filled"
	return {"ok": true, "taken": _take, "paid": _pay, "remaining_target": int(_o["target_qty"]) - int(_o["filled_qty"])}


# 到期日先处理完所有合资格卖家，再统一退还未使用托管款（含无人交货日）
static func settle_buy_order_end_of_day(_state: Dictionary, _order_id: String, _day: int, _eligible_sellers: Array = []) -> Dictionary:
	var _orders: Dictionary = _state.get(BUY_ORDERS_KEY, {}).get("orders", {})
	if not _orders.has(_order_id):
		return {"ok": false, "reason": "order_not_found"}
	var _o: Dictionary = _orders[_order_id]
	if str(_o["status"]) != "open":
		return {"ok": true, "refunded": 0, "status": str(_o["status"])}

	# 第一步：先让当日所有合资格卖家交货
	var _day_filled: int = 0
	for _s in _eligible_sellers:
		if str(_o["status"]) != "open":
			break
		var _r: Dictionary = deliver_to_buy_order(_state, _order_id, str(_s.get("seller_id", "")), int(_s.get("qty", 0)), _day)
		if bool(_r.get("ok", false)):
			_day_filled += int(_r["taken"])

	# 第二步：若已到截止日且仍有未满余量，再统一关闭并退还剩余托管款
	var _refund: int = 0
	if _day >= int(_o["expiry_day"]) and str(_o["status"]) == "open":
		_refund = int(_o["escrow_cash"])
		_o["escrow_cash"] = 0
		_o["refunded_cash"] = int(_o["refunded_cash"]) + _refund
		_state.actors[_o.payer].cash += _refund
		_o["status"] = "expired"
	return {"ok": true, "day_filled": _day_filled, "refunded": _refund, "status": str(_o["status"]), "filled_qty": int(_o["filled_qty"])}


static func cancel_buy_order(_state: Dictionary, _order_id: String) -> Dictionary:
	var _orders: Dictionary = _state.get(BUY_ORDERS_KEY, {}).get("orders", {})
	if not _orders.has(_order_id):
		return {"ok": false, "reason": "order_not_found"}
	var _o: Dictionary = _orders[_order_id]
	if str(_o["status"]) != "open":
		return {"ok": false, "reason": "already_closed", "refunded": 0}
	var _refund: int = int(_o["escrow_cash"])
	_o["escrow_cash"] = 0
	_o["refunded_cash"] = int(_o["refunded_cash"]) + _refund
	_state.actors[_o.payer].cash += _refund
	_o["status"] = "cancelled"
	return {"ok": true, "refunded": _refund, "filled_qty_kept": int(_o["filled_qty"])}


static func pickup_buy_order_goods(_state: Dictionary, _order_id: String, _at_location_code: String) -> Dictionary:
	var _orders: Dictionary = _state.get(BUY_ORDERS_KEY, {}).get("orders", {})
	if not _orders.has(_order_id):
		return {"ok": false, "reason": "order_not_found"}
	var _o: Dictionary = _orders[_order_id]
	if _at_location_code != str(_o.get("pickup_location_code", "")):
		return {"ok": false, "reason": "wrong_pickup_location", "expected": str(_o["pickup_location_code"])}
	var _avail: int = maxi(int(_o["filled_qty"]) - int(_o["picked_up_qty"]), 0)
	if _avail <= 0:
		return {"ok": false, "reason": "nothing_to_pickup"}
	var payer: Dictionary = _state.actors[_o.payer]
	if not _payer_present(_state, _o.payer, _at_location_code):
		return {"ok":false,"reason":"payer_absent"}
	payer.stock[_o.goods_uid] = int(payer.stock.get(_o.goods_uid,0)) + _avail
	_o["picked_up_qty"] = int(_o["picked_up_qty"]) + _avail
	return {"ok": true, "picked_up": _avail}


# ------------------------------------------------------------------ 6. 同村共享兵源征兵（两队同村共用额度，按实招扣款，读档不恢复）

static func consume_village_recruit_quota(
	_state: Dictionary,
	_village_code: String,
	_troop_uid: String,
	_want_count: int,
	_buyer_wallet: Dictionary,
	_unit_cost: int,
	_default_pool_size: int = 8
) -> Dictionary:
	if not _state.has("village_recruit_pools") or not (_state["village_recruit_pools"] is Dictionary):
		_state["village_recruit_pools"] = {}
	var _pools: Dictionary = _state["village_recruit_pools"]
	var _key: String = "%s::%s" % [_village_code, _troop_uid]
	if not _pools.has(_key):
		_pools[_key] = maxi(_default_pool_size, 0)
	var _avail: int = maxi(int(_pools[_key]), 0)
	var _cash: int = maxi(int(_buyer_wallet.get("cash", 0)), 0)
	var _affordable: int = _cash / maxi(_unit_cost, 1)
	var _recruited: int = mini(mini(maxi(_want_count, 0), _avail), _affordable)
	if _recruited <= 0:
		return {"ok": false, "recruited": 0, "spent": 0, "remaining_pool": _avail, "reason": "no_recruits_or_cash"}
	var _spent: int = _recruited * maxi(_unit_cost, 1)
	_pools[_key] = _avail - _recruited
	_buyer_wallet["cash"] = _cash - _spent
	return {"ok": true, "recruited": _recruited, "spent": _spent, "remaining_pool": int(_pools[_key])}


static func get_village_recruit_pool_status(_state: Dictionary, _location_code: String, _troop_uid: String = "militia", _default_pool_size: int = 8) -> Dictionary:
	if not _state.has("village_recruit_pools") or not (_state["village_recruit_pools"] is Dictionary):
		_state["village_recruit_pools"] = {}
	var _pools: Dictionary = _state["village_recruit_pools"]
	var _key: String = "%s::%s" % [_location_code, _troop_uid]
	if not _pools.has(_key):
		_pools[_key] = maxi(_default_pool_size, 0)
	return {"location_code": _location_code, "troop_uid": _troop_uid, "remaining_pool": maxi(int(_pools[_key]), 0)}


static func recruit_from_village_pool_to_ws(
	_location_code: String,
	_want_count: int = 2,
	_unit_cost: int = 25,
	_troop_uid: String = "militia",
	_state: Dictionary = {}
) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if _location_code.is_empty() or _location_code != D1.current_trade_location() or not D1.is_village_code(_location_code):
		return {"ok": false, "reason": "not_at_village"}
	var team = WSData.get_player_team_node()
	var free: int = team.get_nop_limit() - WSData.get_player_team_simple_json_list().size()
	if free <= 0:
		return {"ok": false, "reason": "team_full"}
	_want_count = mini(_want_count, free)
	var village: Dictionary = WSLocationData.get_city_data(_location_code)
	if village.is_empty() or not _st.get("enabled", false):
		return {"ok": false, "reason": "market_disabled"}
	var config: Dictionary = LocationUtils._get_recruit_config(village)
	var options := []
	for uid in config.get("common", {}):
		if GlobalSoldierInfo.get_star(uid) == 1:
			options.append(uid)
	if options.is_empty():
		return {"ok": false, "reason": "no_local_troops"}
	var _wallet: Dictionary = {"cash": WSData.get_player_money()}
	var _res: Dictionary = consume_village_recruit_quota(_st, _location_code, _troop_uid, _want_count, _wallet, _unit_cost)
	if not bool(_res.get("ok", false)):
		return _res
	var _spent: int = int(_res.get("spent", 0))
	if _spent > 0 and not WSData.update_money(-_spent, true):
		var _key: String = "%s::%s" % [_location_code, _troop_uid]
		_st["village_recruit_pools"][_key] = int(_st["village_recruit_pools"][_key]) + int(_res.get("recruited", 0))
		return {"ok": false, "reason": "ws_deduct_failed", "recruited": 0, "spent": 0}
	var recruits := []
	for index in range(int(_res.recruited)):
		recruits.append(SoldierUtils.generate_repair_simple_json(options.pick_random()))
	WSData.add_soldier(recruits)
	WSData.refresh_field_wages()
	return _res



static func on_day_pass(_state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not bool(_st.get("enabled", false)):
		return {"ok": false, "teams_processed": 0}
	# 确保斯卡尔(MWCity0009)本地本金隔离且守恒同步
	if _st.has("local_ledgers") and (_st["local_ledgers"] is Dictionary) and _st["local_ledgers"].has("MWCity0009"):
		D1.ensure_skar_local_source(_st)
	var _processed: int = 0
	var _auto_buys: int = 0
	if WSData.team_node_info is Dictionary:
		for _uid in WSData.team_node_info.keys():
			var _node = WSData.team_node_info[_uid]
			if _node == null or not is_instance_valid(_node):
				continue
			if not ("json" in _node) or not (_node.json is Dictionary):
				continue
			var _j: Dictionary = _node.json
			if str(_j.get("appointed_leader_uid", "")).is_empty():
				continue
			# 实际耗粮仍由 MWTeam 昼夜结算，抵达买粮仍使用 1C 随队款。
			if _node.team_info == null:
				continue
			var daily: float = _node.team_info.get_npc_food_consume_day()
			var rations: float = float(_j.get("food_stock_value", 0.0))
			var food_days: float = (rations / daily) if daily > 0.0 else 99.0
			# 与抵达回调共用地点、日号和随队预算，重复同步不再扣钱。无预算的旧队不隔空动用主队钱包。
			if daily > 0.0 and rations < daily * 2.0 and _node is MWTeam and _node.is_in_location and not _node.in_location_code.is_empty():
				var loc: String = _node.in_location_code
				var key := "%s@%d" % [loc, int(WSData.get_system_counter())]
				var result := EconomyMarketPilot1BUtils.settle_hero_squad_local_food_purchase(_st, _j.uid, loc, _j, key)
				if result.get("action") == "bought_local_food":
					rations = float(_j.food_stock_value)
					food_days = rations / daily
					_auto_buys += 1
			var _sev: String = "critical" if (daily > 0.0 and rations < daily) else ("low" if (daily > 0.0 and rations < daily * 2.0) else "ok")
			_j["econ_supply_state"] = {
				"rations": rations,
				"daily": daily,
				"food_days": food_days,
				"need_return": daily > 0.0 and rations < daily * 2.0,
				"severity": _sev,
			}
			_processed += 1
	return {"ok": true, "teams_processed": _processed, "auto_buys": _auto_buys}
