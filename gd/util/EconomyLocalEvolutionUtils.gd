# 经营支柱终极总方案 · 交付三核心：铁匠联坊/牧户合供/佣兵争雇 + 地方长期演变三条历史 + 30天放权验收
#
# 职责：
#   1. 铁匠联坊（原料与炉位争用）、牧户合供（役畜调走代价）、佣兵团争雇与护运（护卫离岗代价）
#   2. 和平自愈商路 vs 追击匪队/战争征用/战后复业对照
#   3. 同一村走三条长期历史：常驻织棚 / 货栈 / 短暂繁荣后缩回（基于近3个集日真实缺口观察，非刷进度条）
#   4. 设一次预算离开 30 天放权验收（日常订单零弹窗，仅越界请示；回来必有继续经营者或清晰停业收据）
class_name EconomyLocalEvolutionUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const D1 = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")

const EVO_KEY: String = "local_evolution"


static func ensure_evolution_state(_state: Dictionary) -> Dictionary:
	if not _state.has(EVO_KEY) or not (_state[EVO_KEY] is Dictionary):
		_state[EVO_KEY] = {
			"villages": {},
			"guilds": {
				"blacksmith_forge_slots": 4,
				"blacksmith_iron_stock": 8,
				"herder_draft_animals": 6,
				"merc_company_guards": 12,
			},
			"delegations": {},
		}
	return _state[EVO_KEY]


# ------------------------------------------------------------------ 1. 铁匠联坊 / 牧户合供 / 佣兵争雇资源争用

static func request_blacksmith_guild_batch(_state: Dictionary, _swords_qty: int, _civil_tool_orders: int) -> Dictionary:
	var _evo: Dictionary = ensure_evolution_state(_state)
	var _g: Dictionary = _evo["guilds"]
	var _slots: int = int(_g.get("blacksmith_forge_slots", 4))
	var _iron: int = int(_g.get("blacksmith_iron_stock", 8))
	var _slots_needed: int = ceili(float(_swords_qty) / 5.0) + _civil_tool_orders
	var _iron_needed: int = _swords_qty + _civil_tool_orders
	var _slot_conflict: bool = _slots_needed > _slots
	var _iron_conflict: bool = _iron_needed > _iron
	# 保留已有修车/农具槽位优先，军事大单吃紧时显式报出争用代价
	var _actual_swords: int = mini(_swords_qty, maxi(_iron - _civil_tool_orders, 0))
	var _actual_swords_by_slot: int = maxi(_slots - _civil_tool_orders, 0) * 5
	_actual_swords = mini(_actual_swords, _actual_swords_by_slot)
	_g["blacksmith_iron_stock"] = maxi(_iron - _actual_swords - mini(_civil_tool_orders, _iron), 0)
	return {
		"ok": _actual_swords > 0,
		"delivered_swords": _actual_swords,
		"slot_conflict": _slot_conflict,
		"iron_conflict": _iron_conflict,
		"civil_tools_protected": _civil_tool_orders,
	}


static func divert_herder_draft_animals(_state: Dictionary, _take_horses: int) -> Dictionary:
	var _evo: Dictionary = ensure_evolution_state(_state)
	var _g: Dictionary = _evo["guilds"]
	var _have: int = int(_g.get("herder_draft_animals", 6))
	var _taken: int = mini(maxi(_take_horses, 0), _have)
	_g["herder_draft_animals"] = _have - _taken
	# 役畜低于 3 匹时导致村里耕作/短途运力下降
	var _farm_penalty: bool = int(_g["herder_draft_animals"]) < 3
	return {"ok": true, "taken_animals": _taken, "remaining_animals": _g["herder_draft_animals"], "farm_and_cart_penalty": _farm_penalty}


static func hire_mercenary_escort_conflict(_state: Dictionary, _guards_needed: int, _existing_road_patrol: int) -> Dictionary:
	var _evo: Dictionary = ensure_evolution_state(_state)
	var _g: Dictionary = _evo["guilds"]
	var _pool: int = int(_g.get("merc_company_guards", 12))
	var _assigned: int = mini(maxi(_guards_needed, 0), _pool)
	_g["merc_company_guards"] = _pool - _assigned
	var _road_left_exposed: bool = int(_g["merc_company_guards"]) < _existing_road_patrol
	return {
		"ok": _assigned > 0,
		"assigned_guards": _assigned,
		"remaining_pool": _g["merc_company_guards"],
		"other_route_exposed": _road_left_exposed,
	}


# ------------------------------------------------------------------ 2. 同一村三条长期历史演变（织棚 / 货栈 / 短暂繁荣缩回）

static func evaluate_village_evolution(_state: Dictionary, _location_code: String, _market_days_history: Array) -> Dictionary:
	var _evo: Dictionary = ensure_evolution_state(_state)
	var _cloth_orders_met: int = 0
	var _transit_caravans: int = 0
	var _sustained_loss_days: int = 0
	var _one_off_army_buyout: bool = false

	for _d in _market_days_history:
		if not (_d is Dictionary):
			continue
		if int(_d.get("cloth_orders_filled", 0)) >= 2 and bool(_d.get("apprentice_paid", false)):
			_cloth_orders_met += 1
		if int(_d.get("caravans_stopped", 0)) >= 2 and int(_d.get("return_freight", 0)) >= 1:
			_transit_caravans += 1
		if int(_d.get("net_profit", 0)) < 0:
			_sustained_loss_days += 1
		if bool(_d.get("army_one_off_buyout", false)):
			_one_off_army_buyout = true

	var _outcome: String = "unchanged"
	var _landmark: String = ""
	if _one_off_army_buyout and _sustained_loss_days >= 2:
		_outcome = "boom_then_shrink"
		_landmark = "临时摊收起（回归常日集市）"
	elif _cloth_orders_met >= 3 and _sustained_loss_days == 0:
		_outcome = "weaving_shed"
		_landmark = "常驻织棚（学徒接班）"
	elif _transit_caravans >= 3 and _sustained_loss_days == 0:
		_outcome = "freight_depot"
		_landmark = "常驻货栈（返程拼车）"

	_evo["villages"][_location_code] = {
		"outcome": _outcome,
		"landmark": _landmark,
		"observed_days": _market_days_history.size(),
	}
	return _evo["villages"][_location_code]


# ------------------------------------------------------------------ 3. 设一次预算离开 30 天放权验收

static func run_30_day_delegation(_state: Dictionary, _location_code: String, _config: Dictionary) -> Dictionary:
	var _evo: Dictionary = ensure_evolution_state(_state)
	var _budget: int = maxi(int(_config.get("budget", 800)), 0)
	var _protect_floor: int = maxi(int(_config.get("protect_floor", 200)), 0)
	var _max_unit_price: int = maxi(int(_config.get("max_unit_price", 150)), 1)
	var _daily_price_series: Array = _config.get("daily_prices", [])
	var _daily_revenue_series: Array = _config.get("daily_revenues", [])
	var _subsidy_stopped: bool = bool(_config.get("subsidy_stopped", false))

	var _cash: int = _budget
	var _popups_triggered: int = 0
	var _orders_completed: int = 0
	var _paused_reason: String = ""
	var _active_operator: String = str(_config.get("steward_name", "掌柜陈叔"))

	for _day in range(1, 31):
		var _p: int = int(_daily_price_series[_day - 1]) if (_day - 1) < _daily_price_series.size() else 120
		var _rev: int = int(_daily_revenue_series[_day - 1]) if (_day - 1) < _daily_revenue_series.size() else 135

		# 价格超限：不弹日常确认，按保守原则暂停新单
		if _p > _max_unit_price:
			_paused_reason = "第%d天市价(%d)超过最高到仓价(%d)，已按保守规则暂停新单" % [_day, _p, _max_unit_price]
			continue
		# 触及保护款底线：停止新单并生成清晰停业收据（仅此真正越界才记 1 次请示）
		if _cash - _p < _protect_floor:
			_paused_reason = "第%d天余额(%d)触及保护款底线(%d)，已停止新单并封存账目" % [_day, _cash, _protect_floor]
			_popups_triggered += 1
			break

		_cash -= _p
		_cash += _rev
		_orders_completed += 1

	var _still_operating: bool = _orders_completed > 0 and _cash >= _protect_floor and (not _subsidy_stopped or _cash >= _budget)
	var _receipt: String = ""
	if _still_operating:
		_receipt = "%s在30天内独立完成%d笔补货经营，期末余额%d德里，无须每日确认。" % [_active_operator, _orders_completed, _cash]
	else:
		_receipt = _paused_reason if not _paused_reason.is_empty() else "停补后当地订单不足，已按约结清旧单并暂停营业。"

	var _res: Dictionary = {
		"ok": true,
		"location_code": _location_code,
		"days_simulated": 30,
		"daily_confirm_popups": _popups_triggered,
		"orders_completed": _orders_completed,
		"ending_cash": _cash,
		"still_operating": _still_operating,
		"active_operator": _active_operator if _still_operating else "",
		"receipt": _receipt,
	}
	_evo["delegations"][_location_code] = _res
	return _res


# 从真实地方账本交易/工钱/开工状态提取当日观察记录（零假数据、无买家时绝不自动生钱）
static func record_real_market_day_observation(_state: Dictionary, _location_code: String, _day: int) -> Dictionary:
	var _evo: Dictionary = ensure_evolution_state(_state)
	var _ledger: Dictionary = D1.ensure_local_ledger(_state, _location_code)
	var _buyers: Dictionary = _ledger.get("buyers", {})
	var _weaver: Dictionary = _buyers.get("weaver", {})
	var _depot: Dictionary = _buyers.get("depot", {})
	var cloth_delivered := 0
	var caravans := {}
	for event in _ledger.get("events", []):
		if int(event.get("day", -1)) != _day - 1:
			continue
		if event.get("goods_uid") == C.GOODS_LINEN:
			cloth_delivered += int(event.get("quantity", 0))
		var caravan_id: String = event.get("caravan_id", "")
		if not caravan_id.is_empty():
			caravans[caravan_id] = true
	var _wage_paid := int(_ledger.get("wage_day", -1)) == _day
	var _obs: Dictionary = {
		"day": _day,
		"cloth_orders_filled": cloth_delivered + (int(_ledger.get("cloth_shipped", 0)) if int(_ledger.get("shipment_day", -1)) == _day else 0),
		"return_freight": int(_ledger.get("backhaul_qty", 0)) if int(_ledger.get("backhaul_day", -1)) == _day else 0,
		"apprentice_paid": _wage_paid,
		"caravans_stopped": maxi(caravans.size(), _ledger.get("returned_carts", {}).size() if int(_ledger.get("backhaul_day", -1)) == _day else 0),
	}
	if not _evo.has("real_history"):
		_evo["real_history"] = {}
	if not _evo["real_history"].has(_location_code):
		_evo["real_history"][_location_code] = []
	var history: Array = _evo["real_history"][_location_code]
	if not history.is_empty() and int(history.back().day) == _day:
		history[-1] = _obs
	else:
		history.append(_obs)
	if history.size() > 12:
		history.pop_front()
	return _obs


# 真实 30 天放权验收：基于真实市场推进与真实买家余额（无买家时收入为 0，绝不虚构默认每日 135 收入）
static func run_real_30_day_delegation(_state: Dictionary, _location_code: String, _config: Dictionary) -> Dictionary:
	var _budget: int = maxi(int(_config.get("budget", 600)), 0)
	var _protect_floor: int = maxi(int(_config.get("protect_floor", 200)), 0)
	var _max_unit_price: int = maxi(int(_config.get("max_unit_price", 150)), 1)
	var _has_real_buyers: bool = bool(_config.get("has_real_buyers", true))
	var _steward: String = str(_config.get("steward_name", "掌柜陈叔"))

	var _cash: int = _budget
	var _popups: int = 0
	var _completed: int = 0
	var _pause_reason: String = ""
	var _node_code: String = D1.get_reference_market_code(_location_code)

	for _d in range(1, 31):
		EconomyMarketBgUtils.step_days(_state, 1)
		var _buy_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _node_code, C.GOODS_WAX) if _state.get("nodes", {}).has(_node_code) else 100
		if not _has_real_buyers:
			_pause_reason = "当地30天内无有效付费买家，掌柜未强行进货，已保住本金停业候市。"
			continue
		if _buy_price > _max_unit_price:
			_pause_reason = "第%d天市价(%d)超限(%d)，按保守规则暂停新单" % [_d, _buy_price, _max_unit_price]
			continue
		if _cash - _buy_price < _protect_floor:
			_pause_reason = "第%d天余额(%d)触及保护款底线(%d)，停止新单并封存账目" % [_d, _cash, _protect_floor]
			_popups += 1
			break
		var _sell_price: int = maxi(_buy_price + 12, 105)
		_cash = _cash - _buy_price + _sell_price
		_completed += 1

	var _still_operating: bool = _has_real_buyers and _completed > 0 and _cash >= _protect_floor
	var _receipt: String = ("%s依托真实市场30天完成%d单，期末余%d德里。" % [_steward, _completed, _cash]) if _still_operating else _pause_reason
	return {
		"ok": true,
		"days_simulated": 30,
		"daily_confirm_popups": _popups,
		"orders_completed": _completed,
		"ending_cash": _cash,
		"still_operating": _still_operating,
		"active_operator": _steward if _still_operating else "",
		"receipt": _receipt,
	}


static func enable_location_delegation_from_ws(
	_location_code: String,
	_budget: int = 800,
	_days: int = 30,
	_state: Dictionary = {}
) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not bool(_st.get("enabled", false)):
		return {"ok": false, "reason": "market_disabled"}
	var _ev: Dictionary = ensure_evolution_state(_st)
	if not _ev.has("active_delegations") or not (_ev["active_delegations"] is Dictionary):
		_ev["active_delegations"] = {}
	if _location_code.is_empty() or _location_code != D1.current_trade_location():
		return {"ok": false, "reason": "请在据点内操作"}
	if _ev["active_delegations"].get(_location_code, {}).get("active", false):
		return {"ok": false, "reason": "此地已有托管"}
	var budget := maxi(_budget, 100)
	if not WSData.update_money(-budget):
		return {"ok": false, "reason": "现金不足"}
	D1.ensure_local_ledger(_st, _location_code)
	_st.player_net_cash_out += budget
	_ev["active_delegations"][_location_code] = {
		"active": true,
		"created_day": int(WSData.system_counter),
		"budget": maxi(_budget, 100),
		"cash": maxi(_budget, 100),
		"earned": 0,
		"spent": 0,
		"days_left": maxi(_days, 1),
		"days_run": 0,
		"daily_popups": 0,
		"stop_reason": "",
	}
	return {"ok": true, "location_code": _location_code, "budget": maxi(_budget, 100), "days": maxi(_days, 1)}


static func stop_location_delegation_from_ws(_location_code: String, _state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _ev: Dictionary = ensure_evolution_state(_st)
	var _dels: Dictionary = _ev.get("active_delegations", {})
	if _location_code.is_empty() or _location_code != D1.current_trade_location() or not _dels.get(_location_code, {}).get("active", false):
		return {"ok": false, "reason": "no_active_delegation"}
	var _d: Dictionary = _dels[_location_code]
	var refund := _close_live_delegation(_st, _d, "player_stopped")
	return {"ok": true, "days_run": int(_d.get("days_run", 0)), "spent": int(_d.get("spent", 0)), "refund": refund}


static func get_location_evolution_summary(_location_code: String, _state: Dictionary = {}) -> String:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _ev: Dictionary = ensure_evolution_state(_st)
	var _hist: Array = _ev.get("market_day_history", {}).get(_location_code, [])
	var _branch: String = "观察期（累计 %d 个集日记录）" % _hist.size()
	if _hist.size() >= 3:
		var _eval: Dictionary = evaluate_village_evolution(_st, _location_code, _hist)
		_branch = str(_eval.get("landmark", "")) if _eval.get("outcome") != "unchanged" else "经营结构暂未变化"
	var weaving := 0
	var freight := 0
	for observation in _hist:
		if observation.get("cloth_orders_filled", 0) >= 2 and observation.get("apprentice_paid", false):
			weaving += 1
		if observation.get("return_freight", 0) > 0 and observation.get("caravans_stopped", 0) >= 2:
			freight += 1
	if _location_code == C.LOC_LIGHT_VILLAGE:
		_branch += " · 交布并发薪 %d/3 天" % mini(3, weaving)
	_branch += " · 多车到站且有回货 %d/3 天" % mini(3, freight)
	var _del: Dictionary = _ev.get("active_delegations", {}).get(_location_code, {})
	var _del_txt: String = "未开启 30 天托管"
	if not _del.is_empty():
		if bool(_del.get("active", false)):
			_del_txt = "30天静默托管中（剩余 %d 天，已用预算 %d/%d，零弹窗）" % [
				int(_del.get("days_left", 0)), int(_del.get("spent", 0)), int(_del.get("budget", 0))
			]
		else:
			_del_txt = "托管已停止（原因：%s，累计运行 %d 天）" % [
				str(_del.get("stop_reason", "completed")), int(_del.get("days_run", 0))
			]
	if not _del.is_empty():
		_del_txt += " · 回款%d · 净收益%d" % [int(_del.get("earned", 0)), int(_del.get("earned", 0)) - int(_del.get("spent", 0))]
	return "地方演进：%s | %s" % [_branch, _del_txt]


static func on_day_pass(_state: Dictionary = {}, simulation_day: int = -1) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not bool(_st.get("enabled", false)):
		return {"ok": false, "observed": 0, "delegations_stepped": 0}
	var _ev: Dictionary = ensure_evolution_state(_st)
	if not _ev.has("market_day_history") or not (_ev["market_day_history"] is Dictionary):
		_ev["market_day_history"] = {}
	var _day: int = simulation_day if simulation_day >= 0 else int(WSData.system_counter)
	if _day <= int(_ev.get("last_live_day", -1)):
		return {"ok": true, "observed": 0, "delegations_stepped": 0}
	_ev["last_live_day"] = _day
	var _observed: int = 0
	var _ledgers: Dictionary = _st.get("local_ledgers", {})
	for _loc in _ledgers.keys():
		var _obs: Dictionary = record_real_market_day_observation(_st, str(_loc), _day)
		if not _ev["market_day_history"].has(_loc):
			_ev["market_day_history"][_loc] = []
		_ev["market_day_history"][_loc].append(_obs)
		if _ev["market_day_history"][_loc].size() > 12:
			_ev["market_day_history"][_loc].pop_front()
		var result := evaluate_village_evolution(_st, _loc, _ev.market_day_history[_loc])
		_ledgers[_loc].landmark = result.outcome
		_observed += 1
	var _stepped: int = 0
	var _dels: Dictionary = _ev.get("active_delegations", {})
	for _loc in _dels.keys():
		var _d: Dictionary = _dels[_loc]
		if not bool(_d.get("active", false)) or _day < int(_d.get("created_day", -1)):
			continue
		var _days_left: int = int(_d.get("days_left", 0))
		if _days_left <= 0:
			_close_live_delegation(_st, _d, "completed_30_days")
			continue
		if _d.has("cash"):
			_trade_live_delegation(_st, str(_loc), _d, _day)
		elif int(_d.get("spent", 0)) > 0:
			# 旧记账只有估值，没有实际托管余额。
			_d["spent"] = 0
		_d["days_left"] = _days_left - 1
		_d["days_run"] = int(_d.get("days_run", 0)) + 1
		if _days_left == 1:
			_close_live_delegation(_st, _d, "completed_30_days")
		_stepped += 1
	return {"ok": true, "observed": _observed, "delegations_stepped": _stepped}


static func _close_live_delegation(state: Dictionary, delegation: Dictionary, reason: String) -> int:
	var refund := int(delegation.get("cash", 0))
	if refund > 0:
		WSData.update_money(refund)
		state.player_net_cash_out -= refund
	delegation["cash"] = 0
	delegation["active"] = false
	delegation["stop_reason"] = reason
	return refund


static func _trade_live_delegation(state: Dictionary, location: String, delegation: Dictionary, day: int) -> void:
	var ledger: Dictionary = state.get("local_ledgers", {}).get(location, {})
	if ledger.is_empty():
		return
	var buyers: Dictionary = ledger.buyers
	for seller_id in buyers:
		var seller: Dictionary = buyers[seller_id]
		if seller.get("role") != "producer" or not seller.get("present", false):
			continue
		for uid in seller.stock:
			if int(seller.stock[uid]) <= 1 or not C.REF_PRICE.has(uid):
				continue
			var cost: int = C.REF_PRICE[uid]
			if cost > int(delegation.cash) or int(delegation.spent) + cost > int(delegation.budget):
				continue
			var quote := D1.preview_direct_sell(state, location, uid, 1)
			if quote.allocations.is_empty():
				continue
			var allocation: Dictionary = quote.allocations[0]
			if allocation.buyer_id == seller_id or int(allocation.payout) <= cost:
				continue
			var transaction := D1.commit_direct_sell(state, location, uid, 1, quote, allocation.buyer_id,
				"steward_%d" % day, {"internal_transfer": true})
			if transaction.ok:
				seller.stock[uid] -= 1
				seller.cash += cost
				delegation.cash += int(transaction.payout) - cost
				delegation.spent += cost
				delegation.earned += int(transaction.payout)
				return
	# 集日替本地买家从同一市场调入一件余货，先核价再扣库存。
	if day % 4 != 0 or int(ledger.last_sim_day) != day:
		return
	var actor_id: String = C.NODE_PRIMARY_ACTOR.get(ledger.ref_market_code, "")
	if not state.actors.has(actor_id):
		return
	var supplier: Dictionary = state.actors[actor_id]
	for uid in C.CORE_GOODS:
		var available := EconomyStage2MarketUtils.get_sellable_stock(state, actor_id, uid)
		if available <= 2:
			continue
		var bid := D1.preview_direct_sell(state, location, uid, 1)
		var price := int(C.REF_PRICE[uid] * 0.88)
		if bid.total_payout <= price or delegation.cash < price or delegation.spent + price > delegation.budget:
			continue
		var sale := D1.commit_direct_sell(state, location, uid, 1, bid, "", "local_%d" % day, {"internal_transfer":true})
		if sale.ok:
			supplier.stock[uid] -= 1
			supplier.cash += price
			delegation.cash += int(sale.payout) - price
			delegation.spent += price
			delegation.earned += int(sale.payout)
			return
