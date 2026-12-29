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
			"guilds": {}, # 各行会首次承接订单时读取默认余量。
			"delegations": {},
		}
	return _state[EVO_KEY]


# ------------------------------------------------------------------ 1. 铁匠联坊 / 牧户合供 / 佣兵争雇资源争用

static func request_blacksmith_guild_batch(_state: Dictionary, _swords_qty: int, _civil_tool_orders: int, city: String = "") -> Dictionary:
	var _evo: Dictionary = ensure_evolution_state(_state)
	var _g: Dictionary = _evo["guilds"]
	if not city.is_empty():
		if city not in C.CITY_LOCATIONS:
			return {"ok":false, "delivered_swords":0}
		var period := maxi(0, int(WSData.system_counter) - 1) / 10
		var key := "forge_" + city
		if not _g.has(key) or _g[key].period < period:
			_g[key] = {"period":period, "blacksmith_iron_stock":5, "blacksmith_forge_slots":3}
		_g = _g[key]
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


# 到货时登记实体编号，一辆车分多笔卸货只算一车。日结读取刚结束的一天，
# 以免白天到站的队伍被漏掉，也不为未到访的地方预支经营本金。
static func record_freight(state: Dictionary, loc: String, day: int, carrier: String, qty: int, backhaul: bool = false) -> void:
	if loc.is_empty() or carrier.is_empty() or qty <= 0:
		return
	var ev := ensure_evolution_state(state)
	if not ev.has("traffic"):
		ev.traffic = {}
	if not ev.traffic.has(loc):
		ev.traffic[loc] = {}
	var days: Dictionary = ev.traffic[loc]
	for key in days.keys():
		if int(key) < day - 1:
			days.erase(key)
	if not days.has(str(day)):
		days[str(day)] = {}
	var arrivals: Dictionary = days[str(day)]
	# 返程必须是实载回货。未售退回不算另一趟生意。
	arrivals[carrier] = maxi(int(arrivals.get(carrier, 0)), qty if backhaul else 0)


static func record_real_market_day_observation(state: Dictionary, loc: String, day: int) -> Dictionary:
	var ev := ensure_evolution_state(state)
	var ledger: Dictionary = state.get("local_ledgers", {}).get(loc, {})
	var arrivals: Dictionary = ev.get("traffic", {}).get(loc, {}).get(str(day - 1), {}).duplicate()
	var backhaul := 0
	for qty in arrivals.values():
		backhaul += int(qty)
	# 兼容更新前刚成交的在途车队，和新收据按编号去重。
	for event in ledger.get("events", []):
		var uid: String = event.get("caravan_id", "")
		if not uid.is_empty() and int(event.get("day", -1)) == day - 1 and not arrivals.has(uid):
			arrivals[uid] = 0
	if int(ledger.get("backhaul_day", -1)) == day - 1:
		for uid in ledger.get("returned_carts", {}):
			if not arrivals.has(uid):
				arrivals[uid] = 0
		if backhaul == 0:
			backhaul = int(ledger.get("backhaul_qty", 0))
	var was_blocked := false
	for raid in state.get("road_raids", {}).values():
		if loc in [raid.origin, raid.destination] and day >= int(raid.start_day) and day <= int(raid.until_day):
			was_blocked = true
			break
	for lot in state.get("in_transit", []):
		if int(lot.get("delay_day", -1)) == day and loc in [lot.get("from"), lot.get("to")]:
			was_blocked = true
			break
	var late := int(ledger.get("late_order_qty", 0)) if int(ledger.get("late_order_day", -2)) == day - 1 else 0
	var cloth := int(ledger.get("cloth_shipped", 0)) if int(ledger.get("shipment_day", -1)) == day and ledger.get("late_order_day") != day else 0
	return {
		"day": day, "caravans_stopped": arrivals.size(), "return_freight": backhaul,
		"cloth_orders_filled": cloth + late,
		"apprentice_paid": int(ledger.get("wage_day", -1)) == day or late > 0,
		"road_blocked": was_blocked, "missed_order": int(ledger.get("missed_cloth_day", -1)) == day and late < 2,
	}


# 盛衰只在日结改变。已有织棚或货栈不会因为第十三天挤掉一条老收据就消失。
static func _settle_landmark(state: Dictionary, loc: String, history: Array, obs: Dictionary) -> void:
	var ev := ensure_evolution_state(state)
	var old: Dictionary = ev.villages.get(loc, {})
	var ledger: Dictionary = state.get("local_ledgers", {}).get(loc, {})
	var kind: String = old.get("facility", old.get("outcome", ledger.get("landmark", "")))
	if kind not in ["weaving_shed", "freight_depot"]:
		var result := evaluate_village_evolution(state, loc, history)
		kind = result.outcome
		if kind not in ["weaving_shed", "freight_depot"]:
			return
		old = {"last_work":obs.day}
	var weaving := kind == "weaving_shed"
	var working := bool(obs.apprentice_paid and obs.cloth_orders_filled >= 2) if weaving else int(obs.return_freight) > 0
	var paused: bool = old.get("paused", false)
	var missed := int(old.get("missed", 0))
	var restored := int(old.get("restored", 0))
	var last_work := int(old.get("last_work", obs.day))
	if working:
		last_work = obs.day
		missed = 0
		if paused:
			restored += 1
			if restored >= 2:
				paused = false
				restored = 0
	elif (weaving and obs.missed_order) or (not weaving and obs.road_blocked and obs.caravans_stopped == 0):
		missed += 1
		restored = 0
	if not paused and (missed >= (2 if weaving else 3) or obs.day - last_work >= 12):
		paused = true
		restored = 0
	var active := "suspended" if paused else kind
	ev.villages[loc] = {
		"outcome":active, "facility":kind, "paused":paused, "last_work":last_work, "missed":missed,
		"restored":restored, "observed_days":history.size(), "landmark":"常驻织棚" if weaving else "常驻货栈",
	}
	if not ledger.is_empty():
		ledger.landmark = active


# 一个有效集日只存四列，依次为日期、实际到站车数、回货件数、付过工钱的布匹数。
# 路阻与误工当天就结入设施状态。空日不占一条历史，但仍参与停工与十二天过期判断。
const DAY_COLUMNS := 4
const HISTORY_DAYS := 12


static func _add_day(rows: PackedInt32Array, obs: Dictionary) -> void:
	var arrivals := int(obs.get("caravans_stopped", 0))
	var cloth := int(obs.get("cloth_orders_filled", 0)) if obs.get("apprentice_paid", false) else 0
	if arrivals > 0 or cloth > 0:
		rows.append(int(obs.day))
		rows.append(arrivals)
		rows.append(int(obs.get("return_freight", 0)))
		rows.append(cloth)


static func _history_rows(raw) -> PackedInt32Array:
	if raw is PackedInt32Array:
		return raw
	var rows := PackedInt32Array()
	if raw is Array:
		for entry in raw:
			if entry is Dictionary and entry.has("day"):
				_add_day(rows, entry)
			elif entry is int or entry is float:
				rows.append(int(entry))
	return rows if rows.size() % DAY_COLUMNS == 0 else PackedInt32Array()


static func market_history(ev: Dictionary, loc: String) -> Array:
	var rows := _history_rows(ev.get("market_day_history", ev.get("real_history", {})).get(loc))
	var history := []
	for i in range(0, rows.size(), DAY_COLUMNS):
		history.append({"day":rows[i], "caravans_stopped":rows[i + 1], "return_freight":rows[i + 2],
			"cloth_orders_filled":rows[i + 3], "apprentice_paid":rows[i + 3] > 0})
	return history


static func settle_market_history(state: Dictionary, day: int) -> int:
	var ev := ensure_evolution_state(state)
	if int(ev.get("last_history_day", -1)) >= day:
		return 0
	ev.last_history_day = day
	if not ev.get("market_day_history") is Dictionary:
		ev.market_day_history = ev.get("real_history", {})
	ev.erase("real_history")
	var locations: Dictionary = state.get("local_ledgers", {}).duplicate(false)
	locations.merge(ev.get("traffic", {}))
	locations.merge(ev.get("villages", {}))
	locations.merge(ev.market_day_history)
	for loc in locations:
		var obs := record_real_market_day_observation(state, loc, day)
		var rows := _history_rows(ev.market_day_history.get(loc))
		while not rows.is_empty() and rows[0] <= day - HISTORY_DAYS:
			rows = rows.slice(DAY_COLUMNS)
		if rows.is_empty() or rows[rows.size() - DAY_COLUMNS] < day:
			_add_day(rows, obs)
		if rows.is_empty():
			ev.market_day_history.erase(loc)
		else:
			ev.market_day_history[loc] = rows
		var existing: Dictionary = ev.villages.get(loc, {})
		if existing.get("outcome") == "unchanged":
			ev.villages.erase(loc)
		var known: bool = ev.villages.has(loc) or state.get("local_ledgers", {}).get(loc, {}).has("landmark")
		if known or (rows.size() >= 3 * DAY_COLUMNS and (obs.cloth_orders_filled >= 2 or obs.return_freight > 0)):
			_settle_landmark(state, loc, market_history(ev, loc), obs)
			if ev.villages.get(loc, {}).get("outcome") == "unchanged":
				ev.villages.erase(loc)
		var days: Dictionary = ev.get("traffic", {}).get(loc, {})
		for key in days.keys():
			if int(key) < day:
				days.erase(key)
		if days.is_empty() and ev.has("traffic"):
			ev.traffic.erase(loc)
	return locations.size()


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
		# 按真实市场买单预览报价结算（扣真实脚力费），无真实正价差买家时不虚构收益
		var _best_net_sell: int = 0
		var _candidate_cities: Array = C.CITY_LOCATIONS if not C.CITY_LOCATIONS.is_empty() else [_node_code]
		for _cid in _candidate_cities:
			var _preview: Dictionary = D1.preview_direct_sell(_state, str(_cid), C.GOODS_WAX, 1)
			var _allocs: Array = _preview.get("allocations", [])
			if _allocs.is_empty():
				continue
			var _unit_p: int = int(_allocs[0].get("unit_price", 0))
			var _freight: int = 0 if str(_cid) == _node_code else 6
			_best_net_sell = maxi(_best_net_sell, _unit_p - _freight)
		if _best_net_sell <= _buy_price:
			_pause_reason = "第%d天各城实单收购价(%d)扣运费后不抵进价(%d)，暂停候市" % [_d, _best_net_sell, _buy_price]
			continue
		_cash = _cash - _buy_price + _best_net_sell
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
	var _ev: Dictionary = _st.get(EVO_KEY, {})
	var _hist := market_history(_ev, _location_code)
	var _branch: String = "近12天有 %d 天到货或交布" % _hist.size()
	var saved: Dictionary = _ev.get("villages", {}).get(_location_code, {})
	if saved.get("facility", "") != "":
		_branch = saved.landmark
		if saved.get("paused", false):
			var job := "交足两匹布并发薪" if saved.facility == "weaving_shed" else "带货返乡"
			_branch += "暂歇，%s可复业（%d/2 天）" % [job, saved.restored]
		elif saved.get("missed", 0) > 0:
			_branch += " · 近期误工 %d 次" % saved.missed
	elif _hist.size() >= 3:
		_branch = "经营结构暂未变化"
	var shortage: String = _st.get("local_ledgers", {}).get(_location_code, {}).get("missed_cloth_reason", "")
	if not shortage.is_empty():
		_branch += " · 上个集日" + shortage
	var weaving := 0
	var freight := 0
	var traffic := 0
	var returning := 0
	for observation in _hist:
		traffic += int(observation.get("caravans_stopped", 0))
		returning += int(observation.get("return_freight", 0))
		if observation.get("cloth_orders_filled", 0) >= 2 and observation.get("apprentice_paid", false):
			weaving += 1
		if observation.get("return_freight", 0) > 0 and observation.get("caravans_stopped", 0) >= 2:
			freight += 1
	if _location_code == C.LOC_LIGHT_VILLAGE:
		_branch += " · 交布并发薪 %d/3 天" % mini(3, weaving)
	_branch += " · 多车到站且有回货 %d/3 天" % mini(3, freight)
	if traffic > 0:
		_branch += " · 近12天到站%d车，回货%d件" % [traffic, returning]
	var _del: Dictionary = _ev.get("active_delegations", {}).get(_location_code, {})
	var _reason_map := {
		"player_stopped": "你已主动停用",
		"completed_30_days": "30天期满结清",
		"completed": "已结清",
		"budget_exhausted": "预算用尽",
		"market_disabled": "市场暂未开放",
		"no_active_delegation": "当前无运行中托管",
	}
	var _del_txt: String = "未开启 30 天托管"
	if not _del.is_empty():
		if bool(_del.get("active", false)):
			_del_txt = "30天静默托管中（余 %d 天，已用 %d/%d 德里，日常不弹窗）" % [
				int(_del.get("days_left", 0)), int(_del.get("spent", 0)), int(_del.get("budget", 0))
			]
		else:
			var _raw_reason := str(_del.get("stop_reason", "completed"))
			var _cn_reason: String = str(_reason_map.get(_raw_reason, "已结束"))
			_del_txt = "托管已停止（%s，共运行 %d 天）" % [_cn_reason, int(_del.get("days_run", 0))]
		var _tot_earned: int = int(_del.get("total_earned", 0)) + int(_del.get("earned", 0))
		var _tot_spent: int = int(_del.get("total_spent", 0)) + int(_del.get("spent", 0))
		_del_txt += " · 累计回款%d · 累计净收益%d" % [_tot_earned, _tot_earned - _tot_spent]
	return "地方演进：%s\n托管状态：%s" % [_branch, _del_txt]


static func on_day_pass(_state: Dictionary = {}, simulation_day: int = -1) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not bool(_st.get("enabled", false)):
		return {"ok": false, "observed": 0, "delegations_stepped": 0}
	var _ev: Dictionary = ensure_evolution_state(_st)
	var _day: int = simulation_day if simulation_day >= 0 else int(WSData.system_counter)
	if _day <= int(_ev.get("last_live_day", -1)):
		return {"ok": true, "observed": 0, "delegations_stepped": 0}
	_ev["last_live_day"] = _day
	var _observed := settle_market_history(_st, _day)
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


static func set_delegation_auto_renew(state: Dictionary, location: String, enabled: bool) -> Dictionary:
	var _evo: Dictionary = ensure_evolution_state(state)
	var _dels: Dictionary = _evo.get("active_delegations", {})
	if not _dels.has(location) or not (_dels[location] is Dictionary):
		return {"ok": false, "reason": "no_active_delegation"}
	_dels[location]["auto_renew"] = enabled
	return {"ok": true, "auto_renew": enabled}


static func _close_live_delegation(state: Dictionary, delegation: Dictionary, reason: String) -> int:
	# 支持大后期自动续签：到期时若开启 auto_renew 且玩家现钱足以补齐预算，自动续跑 30 天并通知
	if reason == "completed_30_days" and bool(delegation.get("auto_renew", false)):
		var _budget: int = int(delegation.get("budget", 0))
		var _cur_cash: int = int(delegation.get("cash", 0))
		var _need: int = maxi(0, _budget - _cur_cash)
		if _budget > 0 and WSData != null and WSData.get_player_money() >= _need:
			if _need > 0:
				WSData.update_money(-_need)
				state.player_net_cash_out = int(state.get("player_net_cash_out", 0)) + _need
			delegation["total_spent"] = int(delegation.get("total_spent", 0)) + int(delegation.get("spent", 0))
			delegation["total_earned"] = int(delegation.get("total_earned", 0)) + int(delegation.get("earned", 0))
			delegation["cash"] = _cur_cash + _need
			delegation["days_left"] = 30
			delegation["spent"] = 0
			delegation["earned"] = 0
			delegation["active"] = true
			delegation["renewed_count"] = int(delegation.get("renewed_count", 0)) + 1
			if GlobalMessageInterface != null and GlobalMessageInterface.has_method("show_center_message"):
				GlobalMessageInterface.show_center_message("地方托管到期已自动续签 30 天（补资 %d 德里）。" % _need, 2.5)
			return 0
	var refund := int(delegation.get("cash", 0))
	if refund > 0:
		WSData.update_money(refund)
		state.player_net_cash_out -= refund
	delegation["cash"] = 0
	delegation["active"] = false
	delegation["stop_reason"] = reason
	if reason == "completed_30_days" and GlobalMessageInterface != null and GlobalMessageInterface.has_method("show_center_message"):
		GlobalMessageInterface.show_center_message("一处地方托管已满 30 天结清，退回余款 %d 德里。" % refund, 2.5)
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
		var _ref_p: int = EconomyMarketBgUtils.get_node_unit_price(state, ledger.ref_market_code, uid)
		var _freight: int = 6
		var price: int = EconomySelfCaravanUtils.wholesale_cost(_ref_p, C.REF_PRICE[uid], available)
		var total_cost: int = price + _freight
		if bid.total_payout <= total_cost or delegation.cash < total_cost or delegation.spent + total_cost > delegation.budget:
			continue
		var sale := D1.commit_direct_sell(state, location, uid, 1, bid, "", "local_%d" % day, {"internal_transfer":true})
		if sale.ok:
			supplier.stock[uid] -= 1
			supplier.cash += price
			# 脚力费实付给活跃车行（无车行时归入当地主账），杜绝运费现金蒸发
			var _freight_paid: bool = false
			for _cid_actor in C.CARRIER_ACTORS:
				if state.actors.has(_cid_actor) and str(state.actors[_cid_actor].get("status", "")) != "suspended_exit":
					state.actors[_cid_actor]["cash"] = int(state.actors[_cid_actor].get("cash", 0)) + _freight
					_freight_paid = true
					break
			if not _freight_paid:
				supplier.cash += _freight
			delegation.cash += int(sale.payout) - total_cost
			delegation.spent += total_cost
			delegation.earned += int(sale.payout)
			var _max_daily: int = 2 if int(delegation.get("budget", 0)) >= 500 else 1
			delegation["_day_trades"] = int(delegation.get("_day_trades", 0)) + 1
			if int(delegation["_day_trades"]) >= _max_daily:
				delegation["_day_trades"] = 0
				return
