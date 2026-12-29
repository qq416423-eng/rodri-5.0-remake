# 经营支柱 第一阶段 1A：光村（MWVillage0013）→ 德拉（MWCity0003）→ 光村 真实村民往返委托试点
#
# 严格遵循《00-第一阶段制作任务书》与《08-玩家走远后的队伍与钱粮》：
#   - 身份与所有权：持久化 delegation_id + team_uid，跨存读档唯一绑定，不依赖节点实例号/显示名/目的城
#   - 实货、钱粮、工钱、幸存人口分离核账：预留工钱仍在原钱包内仅限制可花余额，绝不重复计账
#   - 实车物理抵达才交割：日历走到预计日若车未到绝不提前入库/拿钱；无关队伍绝不误改试点货批
#   - 回村先卸货交钱付工钱还余粮与实归人口，再退场；即使零成交仍付约定工钱
#   - 上次真实回执驱动下一次决策（等待/缩量/再走），并在光村已有市集/库存/收购意愿中体现差异
#   - 异常与旧档安全：排除英雄分队、旧车不补装货、停用只阻新单不中断在途单、缺证据记 pending_audit
class_name EconomyMarketPilot1AUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")

const PILOT_KEY: String = "pilot_1a"
const TRANSIT_MODE_1A: String = "physical_1a"
const TEAM_DELEGATION_KEY: String = "pilot_delegation_id"
const TEAM_ROLE_TAG_KEY: String = "pilot_role"
const TEAM_ROLE_TAG_VAL: String = "village_delegate_1a"

const ORIGIN_LOC: String = C.LOC_LIGHT_VILLAGE   # MWVillage0013 光村
const DEST_LOC: String = C.LOC_DELA              # MWCity0003 德拉
const OUTBOUND_GOODS: String = C.GOODS_LINEN     # commodity_0007 亚麻布
const RETURN_GOODS: String = C.GOODS_SALT        # commodity_0008 盐
const FOOD_GOODS: String = C.GOODS_BREAD         # food_0001 黑面包

const DRIVER_HH_ID: String = "light_driver_hh"
const DRIVER_CARVE_CASH: int = 85
const DRIVER_CARVE_MEMBERS: int = 3
const DEFAULT_DRIVER_WAGE: int = 30
const DEFAULT_DRIVER_BREAD_WILLING_PRICE: int = 100
const DEFAULT_RETURN_SALT_CAP: int = 1
const DEFAULT_MAX_SALT_PRICE: int = 175
const DEFAULT_HOME_LINEN_BUFFER: int = 2
const DEFAULT_VILLAGE_SALT_TARGET: int = 2
const DEFAULT_TRIP_NOP: int = 5
const FOOD_POINTS_PER_BREAD: float = 40.0
const FOOD_PER_PERSON_PER_DAY: float = 0.15
const ROUND_TRIP_DAYS_DEFAULT: int = 4
const EXTRA_FOOD_RESERVE_DAYS: int = 1
const STALE_INTEL_DAYS: int = 7
const MAX_HISTORY_RECORDS: int = 3
const MAX_CUSTODY_LOG: int = 16


# ------------------------------------------------------------------ 状态初始化与开关

static func ensure_pilot_state(_state: Dictionary, _carve_driver: bool = true) -> Dictionary:
	var _nodes: Dictionary = _state.get("nodes", {})
	if not _nodes.has(ORIGIN_LOC):
		return {}
	var _vnode: Dictionary = _nodes[ORIGIN_LOC]
	var _existing = _vnode.get(PILOT_KEY)
	if _existing is Dictionary and not (_existing as Dictionary).is_empty():
		_repair_pilot_fields(_state, _existing as Dictionary)
		return _existing as Dictionary

	var _day: int = int(_state.get("last_sim_day", 0))
	var _actors: Dictionary = _state.get("actors", {})
	var _driver_cash: int = 0
	var _carved: bool = false
	if _carve_driver and _actors.has(C.ACTOR_LIGHT_VILLAGE):
		var _lv: Dictionary = _actors[C.ACTOR_LIGHT_VILLAGE]
		var _lv_cash: int = int(_lv.get("cash", 0))
		_driver_cash = mini(DRIVER_CARVE_CASH, _lv_cash)
		_lv["cash"] = _lv_cash - _driver_cash
		_carved = true

	var _known_linen_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, DEST_LOC, OUTBOUND_GOODS)
	var _known_salt_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, DEST_LOC, RETURN_GOODS)
	var _pilot: Dictionary = {
		"version": 1,
		"enabled": true,
		"carved_driver": _carved,
		"home_linen_buffer": DEFAULT_HOME_LINEN_BUFFER,
		"village_salt_target": DEFAULT_VILLAGE_SALT_TARGET,
		"driver_wage": DEFAULT_DRIVER_WAGE,
		"village_food_pool": 0.0,
		"driver_hh": {
			"id": DRIVER_HH_ID,
			"loc": ORIGIN_LOC,
			"cash": _driver_cash,
			"members": DRIVER_CARVE_MEMBERS,
			"stock": _zero_stock(),
			"bread_needed": 1,
			"bread_willing_price": DEFAULT_DRIVER_BREAD_WILLING_PRICE,
			"last_wage_day": -1,
			"total_wages_received": 0,
			"bread_bought_count": 0,
		},
		"intel": {
			"known_dela_linen_price": _known_linen_price,
			"known_dela_linen_demand": 2,
			"known_dela_salt_price": _known_salt_price,
			"known_dela_salt_avail": 1,
			"intel_day": _day,
			"intel_source": "initial_market_word",
		},
		"last_trip": {},
		"last_decision": {},
		"delegations": {},
		"history": [],
		"stats_lost": _zero_stock(),
		"stats_lost_cash": 0,
		"pop_stats": {
			"departed_total": 0,
			"returned_total": 0,
			"casualties_total": 0,
			"out_on_trip": 0,
		},
	}
	_vnode[PILOT_KEY] = _pilot
	return _pilot


static func get_pilot_state_readonly(_state: Dictionary) -> Dictionary:
	var _nodes = _state.get("nodes")
	if not (_nodes is Dictionary) or not _nodes.has(ORIGIN_LOC):
		return {}
	var _vnode = _nodes[ORIGIN_LOC]
	if not (_vnode is Dictionary):
		return {}
	var _p = _vnode.get(PILOT_KEY)
	return _p if (_p is Dictionary) else {}


static func _repair_pilot_fields(_state: Dictionary, _pilot: Dictionary) -> void:
	if not _pilot.has("version"):
		_pilot["version"] = 1
	if not _pilot.has("enabled"):
		_pilot["enabled"] = true
	if not _pilot.has("home_linen_buffer"):
		_pilot["home_linen_buffer"] = DEFAULT_HOME_LINEN_BUFFER
	if not _pilot.has("village_salt_target"):
		_pilot["village_salt_target"] = DEFAULT_VILLAGE_SALT_TARGET
	if not _pilot.has("driver_wage"):
		_pilot["driver_wage"] = DEFAULT_DRIVER_WAGE
	if not _pilot.has("village_food_pool"):
		_pilot["village_food_pool"] = 0.0
	if not (_pilot.get("driver_hh") is Dictionary):
		_pilot["driver_hh"] = {
			"id": DRIVER_HH_ID,
			"loc": ORIGIN_LOC,
			"cash": 0,
			"members": DRIVER_CARVE_MEMBERS,
			"stock": _zero_stock(),
			"bread_needed": 1,
			"bread_willing_price": DEFAULT_DRIVER_BREAD_WILLING_PRICE,
			"last_wage_day": -1,
			"total_wages_received": 0,
			"bread_bought_count": 0,
		}
	if not (_pilot.get("intel") is Dictionary):
		_pilot["intel"] = {
			"known_dela_linen_price": EconomyMarketBgUtils.get_node_unit_price(_state, DEST_LOC, OUTBOUND_GOODS),
			"known_dela_linen_demand": 2,
			"known_dela_salt_price": EconomyMarketBgUtils.get_node_unit_price(_state, DEST_LOC, RETURN_GOODS),
			"known_dela_salt_avail": 1,
			"intel_day": int(_state.get("last_sim_day", 0)),
			"intel_source": "repaired",
		}
	if not (_pilot.get("last_trip") is Dictionary):
		_pilot["last_trip"] = {}
	if not (_pilot.get("last_decision") is Dictionary):
		_pilot["last_decision"] = {}
	if not (_pilot.get("delegations") is Dictionary):
		_pilot["delegations"] = {}
	if not (_pilot.get("history") is Array):
		_pilot["history"] = []
	if not (_pilot.get("stats_lost") is Dictionary):
		_pilot["stats_lost"] = _zero_stock()
	if not _pilot.has("stats_lost_cash"):
		_pilot["stats_lost_cash"] = 0
	if not (_pilot.get("pop_stats") is Dictionary):
		_pilot["pop_stats"] = {
			"departed_total": 0,
			"returned_total": 0,
			"casualties_total": 0,
			"out_on_trip": 0,
		}


static func is_enabled(_state: Dictionary) -> bool:
	if not bool(_state.get("enabled", true)):
		return false
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	if _pilot.is_empty():
		return true
	return bool(_pilot.get("enabled", true))


static func is_enabled_global() -> bool:
	if not EconomyMarketBgUtils.has_active_state():
		return false
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	return is_enabled(_state)


static func set_enabled(_state: Dictionary, _enabled: bool) -> void:
	var _pilot: Dictionary = ensure_pilot_state(_state)
	_pilot["enabled"] = _enabled


static func is_pilot_team_json(_team_json: Dictionary) -> bool:
	if _team_json.is_empty():
		return false
	# 先排除任命英雄分队与玩家队伍
	if str(_team_json.get("appointed_leader_uid", "")) != "":
		return false
	if int(_team_json.get("team_role", -1)) != MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER:
		return false
	return str(_team_json.get(TEAM_DELEGATION_KEY, "")) != ""


static func is_pilot_transit_item(_item: Dictionary) -> bool:
	return str(_item.get("mode", "")) == TRANSIT_MODE_1A


static func get_actor_reserved_cash(_actor: Dictionary) -> int:
	return maxi(int(_actor.get("reserved_cash", 0)), 0)


static func get_actor_spendable_cash(_actor: Dictionary, _safety_cash: int = 0) -> int:
	var _cash: int = int(_actor.get("cash", 0))
	var _res: int = get_actor_reserved_cash(_actor)
	return maxi(_cash - _res - _safety_cash, 0)


# ------------------------------------------------------------------ 消息送达（无全知：只收实际传回光村的消息）

static func deliver_market_message_to_village(
	_state: Dictionary, _day: int, _linen_price: int, _linen_demand: int,
	_salt_price: int = -1, _salt_avail: int = -1, _source: String = "new_buyer_message"
) -> void:
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _intel: Dictionary = _pilot["intel"]
	_intel["known_dela_linen_price"] = maxi(_linen_price, 1)
	_intel["known_dela_linen_demand"] = maxi(_linen_demand, 0)
	if _salt_price > 0:
		_intel["known_dela_salt_price"] = _salt_price
	if _salt_avail >= 0:
		_intel["known_dela_salt_avail"] = _salt_avail
	_intel["intel_day"] = _day
	_intel["intel_source"] = _source


# ------------------------------------------------------------------ 1. 决定是否出发（含第二趟决策）

static func evaluate_departure_decision(_state: Dictionary, _today: int, _opts: Dictionary = {}) -> Dictionary:
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _consignor_id: String = str(_opts.get("owner_actor", C.ACTOR_LIGHT_VILLAGE))
	var _actors: Dictionary = _state.get("actors", {})
	if not _actors.has(_consignor_id):
		return _record_decision(_pilot, {
			"should_depart": false, "action": "skip", "qty": 0, "return_salt_cap": 0,
			"reason": "missing_consignor", "reason_field": "actors." + _consignor_id,
		})

	if not is_enabled(_state):
		return _record_decision(_pilot, {
			"should_depart": false, "action": "skip", "qty": 0, "return_salt_cap": 0,
			"reason": "pilot_disabled", "reason_field": "pilot_1a.enabled",
		})

	if EconomyMarketPilot1BUtils.is_route_disrupted(_state, ORIGIN_LOC, DEST_LOC, _today):
		return _record_decision(_pilot, {
			"should_depart": false, "action": "skip", "qty": 0, "return_salt_cap": 0,
			"reason": "route_disrupted", "reason_field": "light_village_road",
		})

	# 已有未结清或待查行程时，不重复发车（除非隔离测试显式允许并发车次）
	var _allow_concurrent: bool = bool(_opts.get("allow_concurrent", false))
	if not _allow_concurrent and _has_blocking_delegation(_pilot):
		return _record_decision(_pilot, {
			"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": 0,
			"reason": "active_or_pending_delegation", "reason_field": "pilot_1a.delegations",
		})

	var _consignor: Dictionary = _actors[_consignor_id]
	var _home_buffer: int = int(_opts.get("home_linen_buffer", _pilot.get("home_linen_buffer", DEFAULT_HOME_LINEN_BUFFER)))
	var _linen_stock: int = EconomyStage2MarketUtils.get_sellable_stock(_state, _consignor_id, OUTBOUND_GOODS)
	var _surplus_linen: int = maxi(_linen_stock - _home_buffer, 0)
	if _surplus_linen <= 0:
		return _record_decision(_pilot, {
			"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": 0,
			"reason": "no_surplus_linen", "reason_field": "actors.%s.stock.%s" % [_consignor_id, OUTBOUND_GOODS],
			"linen_stock": _linen_stock, "home_buffer": _home_buffer,
		})

	var _intel: Dictionary = _pilot["intel"]
	var _last_trip: Dictionary = _pilot.get("last_trip", {})
	var _intel_day: int = int(_intel.get("intel_day", 0))
	var _known_price: int = int(_intel.get("known_dela_linen_price", C.REF_PRICE[OUTBOUND_GOODS]))
	var _known_demand: int = int(_intel.get("known_dela_linen_demand", 0))
	var _known_salt_price: int = int(_intel.get("known_dela_salt_price", C.REF_PRICE[RETURN_GOODS]))
	var _known_salt_avail: int = int(_intel.get("known_dela_salt_avail", 0))

	# 关键 1A 第二趟规则：上次扑空（零成交）且没有比上次返村更晚的新消息到达 → 必须等待，绝不无条件照旧发车
	if not _last_trip.is_empty():
		var _last_return_day: int = int(_last_trip.get("return_day", -1))
		var _last_sold: int = int(_last_trip.get("sold_qty", -1))
		var _last_unsold: int = int(_last_trip.get("unsold_qty", 0))
		var _last_outcome: String = str(_last_trip.get("outcome", ""))
		if (_last_outcome == "empty_handed" or (_last_sold == 0 and _last_unsold > 0)) and _intel_day <= _last_return_day:
			return _record_decision(_pilot, {
				"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": 0,
				"reason": "last_trip_empty_handed_wait_new_intel",
				"reason_field": "pilot_1a.last_trip.sold_qty=0 & intel.intel_day<=last_trip.return_day",
				"last_return_day": _last_return_day, "intel_day": _intel_day,
			})
		if _last_outcome == "raided" and _intel_day <= _last_return_day and _today - _last_return_day < 4:
			return _record_decision(_pilot, {
				"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": 0,
				"reason": "recent_raid_caution",
				"reason_field": "pilot_1a.last_trip.outcome=raided",
			})

	if _known_demand <= 0:
		return _record_decision(_pilot, {
			"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": 0,
			"intel_day": _intel_day,
			"reason": "no_known_dela_demand",
			"reason_field": "pilot_1a.intel.known_dela_linen_demand",
		})

	# 盐库存决定返程捎盐上限（甲组已捎盐后，下一次对盐的需求直接反映库存下降）
	var _salt_target: int = int(_opts.get("village_salt_target", _pilot.get("village_salt_target", DEFAULT_VILLAGE_SALT_TARGET)))
	var _salt_stock: int = int(_consignor.get("stock", {}).get(RETURN_GOODS, 0))
	var _salt_shortage: int = maxi(_salt_target - _salt_stock, 0)
	var _max_salt_cap: int = int(_opts.get("return_salt_cap", DEFAULT_RETURN_SALT_CAP))
	var _planned_salt_cap: int = mini(_salt_shortage, _max_salt_cap)
	if _known_salt_avail <= 0 and not _opts.has("force_return_salt_cap"):
		_planned_salt_cap = mini(_planned_salt_cap, 1)

	# 规划发货量（默认最多 2 匹；上次部分成交或消息过旧则主动缩量）
	var _max_load: int = int(_opts.get("max_qty", 2))
	var _planned_qty: int = mini(_surplus_linen, mini(_known_demand, _max_load))
	var _shrunk: bool = false
	var _shrink_field: String = ""
	var _intel_age: int = maxi(_today - _intel_day, 0)
	if _intel_age > STALE_INTEL_DAYS and _planned_qty > 1:
		_planned_qty = maxi(_planned_qty - 1, 1)
		_shrunk = true
		_shrink_field = "pilot_1a.intel.intel_day(stale)"
	elif not _last_trip.is_empty() and int(_last_trip.get("unsold_qty", 0)) > 0 and int(_last_trip.get("sold_qty", 0)) > 0 and _intel_day <= int(_last_trip.get("return_day", -1)) and _planned_qty > 1:
		_planned_qty = maxi(_planned_qty - 1, 1)
		_shrunk = true
		_shrink_field = "pilot_1a.last_trip.unsold_qty>0"

	if _planned_qty <= 0:
		return _record_decision(_pilot, {
			"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": _planned_salt_cap,
			"reason": "zero_planned_qty", "reason_field": "planned_qty",
		})

	# 工钱检查（货主自己赶车时 driver_actor == "" 且工钱为 0）
	var _driver_actor: String = str(_opts.get("driver_actor", DRIVER_HH_ID))
	var _driver_wage: int = 0 if _driver_actor == "" else maxi(int(_opts.get("driver_wage", _pilot.get("driver_wage", DEFAULT_DRIVER_WAGE))), 0)
	var _spendable: int = get_actor_spendable_cash(_consignor, 0)
	if _spendable < _driver_wage:
		return _record_decision(_pilot, {
			"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": _planned_salt_cap,
			"reason": "insufficient_wage_cash", "reason_field": "actors.%s.cash-reserved_cash" % _consignor_id,
			"spendable": _spendable, "driver_wage": _driver_wage,
		})

	# 本地可卖机会对比：如果在家本地就能拿到不低于去德拉扣除工钱+路损后的净收入（且不急缺盐），不必远跑
	var _local_price: int = int(_opts.get("local_sell_price", 0))
	if _local_price <= 0 and bool(_opts.get("compare_local_opportunity", true)):
		if _has_local_linen_buyer_opportunity(_state):
			_local_price = EconomyMarketBgUtils.get_node_unit_price(_state, ORIGIN_LOC, OUTBOUND_GOODS)
	var _salt_trip_saving: int = 20 if (_planned_salt_cap > 0 and _known_salt_avail > 0) else 0
	var _expected_dela_net: int = _planned_qty * _known_price - _driver_wage + _salt_trip_saving
	var _expected_local_net: int = _planned_qty * _local_price
	if _local_price > 0 and _expected_local_net >= _expected_dela_net and not bool(_opts.get("ignore_local_compare", false)):
		return _record_decision(_pilot, {
			"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": _planned_salt_cap,
			"reason": "local_sell_better_than_dela",
			"reason_field": "local_net(%d)>=dela_net(%d)" % [_expected_local_net, _expected_dela_net],
			"expected_dela_net": _expected_dela_net, "expected_local_net": _expected_local_net,
		})
	if _expected_dela_net <= 0:
		return _record_decision(_pilot, {
			"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": _planned_salt_cap,
			"reason": "unprofitable_route",
			"reason_field": "expected_dela_net<=0",
			"expected_dela_net": _expected_dela_net,
		})

	# 人手与往返口粮核验（含返程 + 1 天余量）
	var _nop: int = maxi(int(_opts.get("nop", DEFAULT_TRIP_NOP)), 1)
	var _round_days: int = maxi(int(_opts.get("round_trip_days", ROUND_TRIP_DAYS_DEFAULT)), 2)
	var _required_food_points: float = float(_nop) * FOOD_PER_PERSON_PER_DAY * float(_round_days + EXTRA_FOOD_RESERVE_DAYS)
	var _available_pop_real: int = int(_opts.get("available_nop", -1))
	if _available_pop_real >= 0 and _available_pop_real < _nop:
		return _record_decision(_pilot, {
			"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": _planned_salt_cap,
			"reason": "insufficient_villagers",
			"reason_field": "city_data.population_total",
			"available_nop": _available_pop_real, "required_nop": _nop,
		})

	var _pre_food: float = float(_opts.get("pre_provisioned_food_points", -1.0))
	if _pre_food >= 0.0:
		if _pre_food + 0.001 < _required_food_points:
			return _record_decision(_pilot, {
				"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": _planned_salt_cap,
				"reason": "insufficient_travel_food",
				"reason_field": "pre_provisioned_food_points",
				"available_food": _pre_food, "required_food": _required_food_points,
			})
	else:
		var _bread_stock: int = EconomyStage2MarketUtils.get_sellable_stock(_state, _consignor_id, FOOD_GOODS)
		var _pool_food: float = float(_pilot.get("village_food_pool", 0.0))
		var _total_avail_food: float = _pool_food + float(_bread_stock) * FOOD_POINTS_PER_BREAD
		if _total_avail_food + 0.001 < _required_food_points:
			return _record_decision(_pilot, {
				"should_depart": false, "action": "wait", "qty": 0, "return_salt_cap": _planned_salt_cap,
				"reason": "insufficient_travel_food",
				"reason_field": "actors.%s.stock.%s+village_food_pool" % [_consignor_id, FOOD_GOODS],
				"available_food": _total_avail_food, "required_food": _required_food_points,
			})

	var _action: String = "shrink_dispatch" if _shrunk else "dispatch"
	var _reason: String = "shrink_due_to_caution" if _shrunk else "profitable_dela_trip"
	var _rfield: String = _shrink_field if _shrunk else ("actors.%s.stock.%s=%d & intel.known_dela_linen_price=%d & stock.%s=%d" % [
		_consignor_id, OUTBOUND_GOODS, _linen_stock, _known_price, RETURN_GOODS, _salt_stock
	])
	return _record_decision(_pilot, {
		"should_depart": true,
		"action": _action,
		"qty": _planned_qty,
		"return_salt_cap": _planned_salt_cap,
		"salt_shortage": _salt_shortage,
		"salt_stock": _salt_stock,
		"driver_actor": _driver_actor,
		"driver_wage": _driver_wage,
		"nop": _nop,
		"round_trip_days": _round_days,
		"required_food_points": _required_food_points,
		"expected_dela_net": _expected_dela_net,
		"known_dela_linen_price": _known_price,
		"known_dela_salt_price": _known_salt_price,
		"intel_day": _intel_day,
		"reason": _reason,
		"reason_field": _rfield,
	})


static func _record_decision(_pilot: Dictionary, _dec: Dictionary) -> Dictionary:
	_pilot["last_decision"] = _dec.duplicate(true)
	return _dec


static func _has_blocking_delegation(_pilot: Dictionary) -> bool:
	var _dels: Dictionary = _pilot.get("delegations", {})
	for _did: String in _dels.keys():
		var _d = _dels[_did]
		if not (_d is Dictionary):
			continue
		var _st: String = str(_d.get("status", ""))
		if _st in ["planned", "outbound", "at_dest", "returning", "pending_audit"]:
			return true
	return false


static func _has_local_linen_buyer_opportunity(_state: Dictionary) -> bool:
	var _today: int = int(_state.get("last_sim_day", 0))
	for _o in _state.get("offers", []):
		if not (_o is Dictionary):
			continue
		if bool(_o.get("done", false)) or int(_o.get("expire_day", 0)) <= _today:
			continue
		if str(_o.get("loc", "")) == ORIGIN_LOC and str(_o.get("type", "")) == "split_deal":
			var _need = _o.get("need", {})
			if _need is Dictionary and int(_need.get(OUTBOUND_GOODS, 0)) > 0:
				return true
	return false


# ------------------------------------------------------------------ 2. 装车出村（绑定真实 MWTeamVillager 或数据层发车）

static func create_delegation_and_load(_state: Dictionary, _today: int, _opts: Dictionary = {}) -> Dictionary:
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _dec: Dictionary = evaluate_departure_decision(_state, _today, _opts)
	if not bool(_dec.get("should_depart", false)):
		return {"ok": false, "decision": _dec, "reason": str(_dec.get("reason", "declined"))}

	var _consignor_id: String = str(_opts.get("owner_actor", C.ACTOR_LIGHT_VILLAGE))
	var _consignor: Dictionary = _state["actors"][_consignor_id]
	var _qty: int = int(_dec["qty"])
	var _wage: int = int(_dec["driver_wage"])
	var _driver_actor: String = str(_dec.get("driver_actor", DRIVER_HH_ID))
	var _nop: int = int(_dec["nop"])
	var _req_food: float = float(_dec["required_food_points"])

	# Step A: 先在原钱包预留工钱（不扣现金，只限制可花余额；后续任意一步失败必须释放！）
	if _wage > 0:
		if get_actor_spendable_cash(_consignor, 0) < _wage:
			return {"ok": false, "decision": _dec, "reason": "wage_reserve_failed"}
		_consignor["reserved_cash"] = get_actor_reserved_cash(_consignor) + _wage

	# Step B: 核验并一次性扣除真实可售亚麻布（防止玩家先买走后还能超装）
	var _actual_linen: int = int(_consignor.get("stock", {}).get(OUTBOUND_GOODS, 0))
	if EconomyStage2MarketUtils.get_sellable_stock(_state, _consignor_id, OUTBOUND_GOODS) < _qty or _qty <= 0:
		_release_wage_reservation(_consignor, _wage)
		return {"ok": false, "decision": _dec, "reason": "linen_stock_changed"}

	# Step C: 核验并一次性划拨行粮（行粮与商品彻底分开！）
	var _pre_food: float = float(_opts.get("pre_provisioned_food_points", -1.0))
	var _food_units_taken: int = 0
	var _food_pool_taken: float = 0.0
	var _food_points_loaded: float = 0.0
	var _food_is_pre_provisioned: bool = false
	if _pre_food >= 0.0:
		if _pre_food + 0.001 < _req_food:
			_release_wage_reservation(_consignor, _wage)
			return {"ok": false, "decision": _dec, "reason": "pre_food_insufficient"}
		_food_is_pre_provisioned = true
		_food_points_loaded = _pre_food
	else:
		var _pool_now: float = float(_pilot.get("village_food_pool", 0.0))
		var _bread_now: int = int(_consignor.get("stock", {}).get(FOOD_GOODS, 0))
		if _pool_now + 0.001 >= _req_food:
			_food_pool_taken = _req_food
			_pilot["village_food_pool"] = maxf(_pool_now - _food_pool_taken, 0.0)
			_food_points_loaded = _food_pool_taken
		else:
			var _deficit: float = _req_food - _pool_now
			var _need_units: int = int(ceil(_deficit / FOOD_POINTS_PER_BREAD))
			if EconomyStage2MarketUtils.get_sellable_stock(_state, _consignor_id, FOOD_GOODS) < _need_units:
				_release_wage_reservation(_consignor, _wage)
				return {"ok": false, "decision": _dec, "reason": "bread_stock_changed"}
			_food_pool_taken = _pool_now
			_pilot["village_food_pool"] = 0.0
			_food_units_taken = _need_units
			_consignor["stock"][FOOD_GOODS] = _bread_now - _food_units_taken
			# 整份装车（08：容器不支持散粮就先整份装车，余量随车返回）
			_food_points_loaded = _food_pool_taken + float(_food_units_taken) * FOOD_POINTS_PER_BREAD

	# 若调用方注入模拟失败测试（验证预留回滚），在这里安全回滚一切
	if bool(_opts.get("simulate_load_abort", false)):
		if _food_units_taken > 0:
			_consignor["stock"][FOOD_GOODS] = int(_consignor["stock"].get(FOOD_GOODS, 0)) + _food_units_taken
		if _food_pool_taken > 0.0:
			_pilot["village_food_pool"] = float(_pilot.get("village_food_pool", 0.0)) + _food_pool_taken
		_release_wage_reservation(_consignor, _wage)
		return {"ok": false, "decision": _dec, "reason": "aborted_after_reserve"}

	# 正式扣减真实亚麻布库存（只扣这一次！）
	_consignor["stock"][OUTBOUND_GOODS] = _actual_linen - _qty

	var _del_id: String = _next_id(_state, "p1a_del")
	var _team_uid: String = str(_opts.get("team_uid", ""))
	if _team_uid == "":
		_team_uid = CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.TEAM)

	var _route_days: int = maxi(int(_opts.get("one_way_days", 2)), 1)
	var _lot_id: String = _next_id(_state, "tr_p1a")
	_state["in_transit"].append({
		"id": _lot_id,
		"mode": TRANSIT_MODE_1A,
		"delegation_id": _del_id,
		"team_uid": _team_uid,
		"actor": _consignor_id,
		"from": ORIGIN_LOC,
		"to": DEST_LOC,
		"goods_uid": OUTBOUND_GOODS,
		"qty": _qty,
		"direction": "outbound",
		"depart_day": _today,
		"arrive_day": _today + _route_days,
		"porter_escrow": 0,
	})

	var _pop_total_out: int = _nop * int(LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO)
	var _del: Dictionary = {
		"id": _del_id,
		"team_uid": _team_uid,
		"owner_actor": _consignor_id,
		"driver_actor": _driver_actor,
		"buyer_actor": str(_opts.get("buyer_actor", C.ACTOR_DELA_HH)),
		"salt_seller_actor": str(_opts.get("salt_seller_actor", "")),
		"origin_loc": ORIGIN_LOC,
		"dest_loc": DEST_LOC,
		"goods_uid": OUTBOUND_GOODS,
		"return_goods_uid": RETURN_GOODS,
		"return_buy_cap": int(_dec["return_salt_cap"]),
		"max_salt_unit_price": int(_opts.get("max_salt_unit_price", DEFAULT_MAX_SALT_PRICE)),
		"use_only_sale_proceeds_for_return": true,
		"status": "outbound",
		"direction": "outbound",
		"depart_day": _today,
		"eta_day": _today + _route_days,
		"dest_arrive_day": -1,
		"return_day": -1,
		"outbound_qty": _qty,
		"sold_qty": 0,
		"unsold_qty": _qty,
		"sell_unit_price": 0,
		"gross_proceeds": 0,
		"return_bought_qty": 0,
		"return_unit_price": 0,
		"return_spend": 0,
		"escrow_proceeds": 0,
		"wage_agreed": _wage,
		"wage_reserved": _wage,
		"wage_paid": false,
		"depart_nop": _nop,
		"depart_pop_total": _pop_total_out,
		"returned_nop": -1,
		"casualties_nop": 0,
		"travel_food_units": _food_units_taken,
		"travel_food_pre_provisioned": _food_is_pre_provisioned,
		"travel_food_points_start": _food_points_loaded,
		"travel_food_points_end": _food_points_loaded,
		"travel_food_consumed_points": 0.0,
		"dest_settled": false,
		"home_settled": false,
		"audit_reason": "",
		"audit_goods": _zero_stock(),
		"receipt": {},
		"custody_log": [],
	}
	_append_custody(_del, _today, "departed", "origin=%s dest=%s qty=%d wage_res=%d nop=%d food=%.1f" % [
		ORIGIN_LOC, DEST_LOC, _qty, _wage, _nop, _food_points_loaded
	])
	_pilot["delegations"][_del_id] = _del

	var _ps: Dictionary = _pilot["pop_stats"]
	_ps["departed_total"] = int(_ps.get("departed_total", 0)) + _nop
	_ps["out_on_trip"] = int(_ps.get("out_on_trip", 0)) + _nop

	return {
		"ok": true,
		"delegation_id": _del_id,
		"team_uid": _team_uid,
		"lot_id": _lot_id,
		"delegation": _del,
		"decision": _dec,
		"food_points_loaded": _food_points_loaded,
		"nop": _nop,
		"pop_total": _pop_total_out,
	}


# 从真实村庄节点 MWLocationVillage（光村）出发：扣真实人口、零抽象余货、零随机开局钱粮、队列生成真实 MWTeamVillager
static func try_dispatch_from_village(_village_node: MWLocationVillage, _opts: Dictionary = {}) -> Dictionary:
	if _village_node == null or not is_instance_valid(_village_node):
		return {"ok": false, "reason": "no_village_node"}
	if _village_node.get_location_code() != ORIGIN_LOC:
		return {"ok": false, "reason": "not_pilot_village"}
	if not EconomyMarketBgUtils.has_active_state():
		return {"ok": false, "reason": "market_bg_inactive"}

	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _today: int = int(WSData.get_system_counter())
	var _city_data: Dictionary = _village_node.city_data
	var _avail_nop: int = int(float(_city_data.get("population_total", 0)) / float(LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO))
	var _call_opts: Dictionary = _opts.duplicate(true)
	_call_opts["available_nop"] = _avail_nop

	var _res: Dictionary = create_delegation_and_load(_state, _today, _call_opts)
	if not bool(_res.get("ok", false)):
		return _res

	var _pop_total: int = int(_res["pop_total"])
	# 隔离旧抽象物资：excess_goods/consumption_goods 置 0，仅保留真实人口流程（防止旧交换记第二遍）
	var _resource_json: Dictionary = {
		"population_total": _pop_total,
		"population_working_age": _pop_total,
		"excess_goods": 0,
		"consumption_goods": 0,
	}
	var _dest_code: String = _village_node.master_location_name if StringUtils.is_not_empty(_village_node.master_location_name) else DEST_LOC
	var _spawn_pos: Vector2 = _village_node.get_near_entrance_position(GlobalLocationData.get_location_point(_dest_code))
	var _team_json: Dictionary = TeamUtils.generate_villager_team_json(
		_resource_json,
		_spawn_pos,
		_village_node.get_location_code(),
		_dest_code,
		str(_city_data.get("ethnicity", WSCountryData.ETHNICITY_ENUM.SAINA)),
		str(_city_data.get("name", "水晶之河·光村"))
	)
	# 试点不凭空拿随机开局钱粮：钱=0（回款进代管款），粮=本次真实装车行粮，固定持久化 uid + delegation_id
	_team_json["uid"] = str(_res["team_uid"])
	_team_json["money"] = 0
	_team_json["food_stock_value"] = float(_res["food_points_loaded"])
	_team_json[TEAM_DELEGATION_KEY] = str(_res["delegation_id"])
	_team_json[TEAM_ROLE_TAG_KEY] = TEAM_ROLE_TAG_VAL
	_team_json["pilot_origin_loc"] = ORIGIN_LOC
	_team_json["pilot_dest_loc"] = _dest_code

	# 村庄人口只扣一次
	_village_node.economic_system_node.subtract(_resource_json)
	TeamUtils.queue_create_team(_team_json)
	_res["team_json"] = _team_json
	return _res


# ------------------------------------------------------------------ 3. 物理抵达德拉交割（去程卖布 + 回程购盐）

static func on_team_arrive_location(_location_code: String, _team_json: Dictionary, _state_override: Dictionary = {}, _opts: Dictionary = {}) -> Dictionary:
	if not is_pilot_team_json(_team_json):
		return {"ok": false, "reason": "not_pilot_team"}

	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _del_id: String = str(_team_json.get(TEAM_DELEGATION_KEY, ""))
	var _dels: Dictionary = _pilot.get("delegations", {})
	if not _dels.has(_del_id):
		return {"ok": false, "reason": "delegation_not_found"}

	var _del: Dictionary = _dels[_del_id]
	# 身份强校验：队 uid 必须一致（防止错车串账）
	var _team_uid: String = str(_team_json.get("uid", ""))
	if str(_del.get("team_uid", "")) != "" and str(_del["team_uid"]) != _team_uid:
		return {"ok": false, "reason": "team_uid_mismatch"}
	# 必须真正到达目的城
	if _location_code != str(_del.get("dest_loc", DEST_LOC)):
		return {"ok": false, "reason": "wrong_location"}
	# 幂等保护：已交割/已回村/已终结重复进城无任何副作用
	if bool(_del.get("dest_settled", false)) or str(_del.get("status", "")) != "outbound":
		return {"ok": true, "idempotent_noop": true, "delegation": _del}

	var _today: int = int(_opts.get("day", int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))))
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]
	var _dest_loc: String = str(_del["dest_loc"])
	var _buyer_id: String = str(_del.get("buyer_actor", C.ACTOR_DELA_HH))
	var _outbound_qty: int = int(_del.get("outbound_qty", 0))
	var _sold_qty: int = 0
	var _sell_unit_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _dest_loc, OUTBOUND_GOODS)
	var _buyer_remaining_shortage_after: int = 0

	# 3.1 去程卖亚麻布：当场查买家剩余缺口、真实预算与当前价格，支持全成交、部分成交、零成交
	if _actors.has(_buyer_id) and _outbound_qty > 0:
		var _buyer: Dictionary = _actors[_buyer_id]
		var _buy_cap: int = _compute_dela_buyer_take(_state, _buyer_id, _buyer, _dest_loc, OUTBOUND_GOODS, _sell_unit_price, _outbound_qty)
		_sell_unit_price = _resolve_dela_buyer_price(_state, _buyer, _dest_loc, OUTBOUND_GOODS, _sell_unit_price)
		_sold_qty = mini(_buy_cap, _outbound_qty)
		if _sold_qty > 0:
			var _gross: int = _sold_qty * _sell_unit_price
			var _buyer_cash: int = int(_buyer.get("cash", 0))
			if _buyer_cash < _gross:
				_sold_qty = _buyer_cash / maxi(_sell_unit_price, 1)
				_gross = _sold_qty * _sell_unit_price
			if _sold_qty > 0:
				_buyer["cash"] = int(_buyer["cash"]) - _gross
				_del["escrow_proceeds"] = int(_del.get("escrow_proceeds", 0)) + _gross
				_del["gross_proceeds"] = _gross
				_add_actor_stock(_buyer, OUTBOUND_GOODS, _sold_qty)
				_reduce_buyer_shortage(_buyer, _nodes[_dest_loc], OUTBOUND_GOODS, _sold_qty)
				_nodes[_dest_loc]["daily_traded"][OUTBOUND_GOODS] = int(_nodes[_dest_loc]["daily_traded"].get(OUTBOUND_GOODS, 0)) + _sold_qty
		_buyer_remaining_shortage_after = _get_buyer_remaining_shortage(_state, _buyer_id, _buyer, _dest_loc, OUTBOUND_GOODS)

	var _unsold_qty: int = maxi(_outbound_qty - _sold_qty, 0)
	_del["sold_qty"] = _sold_qty
	_del["unsold_qty"] = _unsold_qty
	_del["sell_unit_price"] = _sell_unit_price

	# 更新在途亚麻布货批：已卖部分已转入买家库存，剩余未售部分改成返程在途；若全卖完则移除该去程货批
	_update_outbound_transit_after_sale(_state, _del_id, _unsold_qty, _today)

	# 3.2 回程采购盐：仅用本次回款（escrow_proceeds），按委托上限、村缺口和德拉卖家真实盐现货购买
	var _salt_cap: int = maxi(int(_del.get("return_buy_cap", 0)), 0)
	var _salt_bought: int = 0
	var _salt_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _dest_loc, RETURN_GOODS)
	var _salt_avail_seen: int = 0
	var _max_salt_price: int = int(_del.get("max_salt_unit_price", DEFAULT_MAX_SALT_PRICE))
	var _escrow_now: int = int(_del.get("escrow_proceeds", 0))

	var _salt_seller_id: String = _pick_dela_salt_seller(_state, _del, _dest_loc)
	if _salt_seller_id != "" and _actors.has(_salt_seller_id):
		var _seller: Dictionary = _actors[_salt_seller_id]
		_salt_avail_seen = _get_actor_sellable_salt(_state, _seller, _salt_seller_id)
		_salt_price = _resolve_salt_seller_price(_state, _seller, _dest_loc, _salt_price)
		if _salt_cap > 0 and _salt_avail_seen > 0 and _salt_price > 0 and _salt_price <= _max_salt_price and _escrow_now >= _salt_price:
			var _can_afford: int = _escrow_now / _salt_price
			_salt_bought = mini(mini(_salt_cap, _salt_avail_seen), _can_afford)
			if _salt_bought > 0:
				var _salt_spend: int = _salt_bought * _salt_price
				_del["escrow_proceeds"] = _escrow_now - _salt_spend
				_seller["cash"] = int(_seller.get("cash", 0)) + _salt_spend
				_seller["stock"][RETURN_GOODS] = int(_seller["stock"].get(RETURN_GOODS, 0)) - _salt_bought
				_del["return_bought_qty"] = _salt_bought
				_del["return_unit_price"] = _salt_price
				_del["return_spend"] = _salt_spend
				_nodes[_dest_loc]["daily_traded"][RETURN_GOODS] = int(_nodes[_dest_loc]["daily_traded"].get(RETURN_GOODS, 0)) + _salt_bought
				# 登记返程在途盐货批
				_state["in_transit"].append({
					"id": _next_id(_state, "tr_p1a_ret"),
					"mode": TRANSIT_MODE_1A,
					"delegation_id": _del_id,
					"team_uid": str(_del["team_uid"]),
					"actor": str(_del["owner_actor"]),
					"from": _dest_loc,
					"to": str(_del["origin_loc"]),
					"goods_uid": RETURN_GOODS,
					"qty": _salt_bought,
					"direction": "return",
					"depart_day": _today,
					"arrive_day": _today + 2,
					"porter_escrow": 0,
				})

	_del["dest_settled"] = true
	_del["dest_arrive_day"] = _today
	EconomyLocalEvolutionUtils.record_freight(_state, _dest_loc, _today, _del.get("team_uid", _del_id), _sold_qty)
	_del["status"] = "returning"
	_del["direction"] = "return"
	# 成交回执暂存在队伍行程单里，回村交接后才传给光村（回村前村里不知道城里刚发生的事！）
	_del["receipt"] = {
		"delegation_id": _del_id,
		"dest_arrive_day": _today,
		"outbound_qty": _outbound_qty,
		"sold_qty": _sold_qty,
		"unsold_qty": _unsold_qty,
		"sell_unit_price": _sell_unit_price,
		"gross_proceeds": int(_del.get("gross_proceeds", 0)),
		"return_bought_qty": _salt_bought,
		"return_unit_price": _salt_price,
		"return_spend": int(_del.get("return_spend", 0)),
		"cash_on_cart": int(_del.get("escrow_proceeds", 0)),
		"dela_remaining_demand": _buyer_remaining_shortage_after,
		"dela_salt_avail_after": maxi(_salt_avail_seen - _salt_bought, 0),
		"salt_seller_id": _salt_seller_id,
	}
	_append_custody(_del, _today, "dest_settled", "loc=%s sold=%d/%d price=%d salt=%d@%d escrow=%d" % [
		_dest_loc, _sold_qty, _outbound_qty, _sell_unit_price, _salt_bought, _salt_price, int(_del["escrow_proceeds"])
	])
	return {"ok": true, "delegation": _del, "sold_qty": _sold_qty, "unsold_qty": _unsold_qty, "salt_bought": _salt_bought}


# ------------------------------------------------------------------ 4. 物理回村交割（早于退场：还货、交钱、付工钱、还余粮与幸存人口、回执更新决策）

static func on_team_return_home(_location_code: String, _team_node_or_json, _state_override: Dictionary = {}, _opts: Dictionary = {}) -> Dictionary:
	var _team_json: Dictionary = {}
	var _surviving_nop: int = -1
	if _team_node_or_json is Dictionary:
		_team_json = _team_node_or_json
		_surviving_nop = _count_living_nop_from_json(_team_json)
	elif _team_node_or_json is MWTeam:
		_team_json = _team_node_or_json.json
		_surviving_nop = int(_team_node_or_json.team_info.total) if _team_node_or_json.team_info != null else _count_living_nop_from_json(_team_json)
	else:
		return {"ok": false, "reason": "bad_team_arg"}

	if not is_pilot_team_json(_team_json):
		return {"ok": false, "reason": "not_pilot_team"}

	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _del_id: String = str(_team_json.get(TEAM_DELEGATION_KEY, ""))
	var _dels: Dictionary = _pilot.get("delegations", {})
	if not _dels.has(_del_id):
		return {"ok": false, "reason": "delegation_not_found"}

	var _del: Dictionary = _dels[_del_id]
	var _team_uid: String = str(_team_json.get("uid", ""))
	if str(_del.get("team_uid", "")) != "" and str(_del["team_uid"]) != _team_uid:
		return {"ok": false, "reason": "team_uid_mismatch"}
	if _location_code != str(_del.get("origin_loc", ORIGIN_LOC)):
		return {"ok": false, "reason": "wrong_home_location"}
	if str(_del.get("status", "")) in ["pending_audit", "raided", "resolved_loss"]:
		return {"ok": false, "reason": "inactive_delegation"}
	# 严格幂等：已回村结清后再次回调或二次读档绝不重发钱粮与工钱
	if bool(_del.get("home_settled", false)) or str(_del.get("status", "")) == "returned":
		return {"ok": true, "idempotent_noop": true, "delegation": _del}

	var _today: int = int(_opts.get("day", int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))))
	var _actors: Dictionary = _state["actors"]
	var _consignor_id: String = str(_del.get("owner_actor", C.ACTOR_LIGHT_VILLAGE))
	var _consignor: Dictionary = _actors[_consignor_id]

	# 4.1 交还代管售款
	var _cash_back: int = maxi(int(_del.get("escrow_proceeds", 0)), 0)
	if _cash_back > 0:
		_consignor["cash"] = int(_consignor.get("cash", 0)) + _cash_back
		_del["escrow_proceeds"] = 0

	# 4.2 交还余布与捎回的盐（按在途货批逐批交还并清掉在途记录）
	var _returned_linen: int = 0
	var _returned_salt: int = 0
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if not (_tr is Dictionary):
			continue
		if is_pilot_transit_item(_tr) and str(_tr.get("delegation_id", "")) == _del_id:
			var _uid: String = str(_tr.get("goods_uid", ""))
			var _q: int = maxi(int(_tr.get("qty", 0)), 0)
			if _q > 0:
				_add_actor_stock(_consignor, _uid, _q)
				if _uid == OUTBOUND_GOODS:
					_returned_linen += _q
				elif _uid == RETURN_GOODS:
					_returned_salt += _q
			_transit.remove_at(_i)

	# 4.3 交还余粮并结算路上真实吃掉的口粮（与商品彻底分开）
	var _food_start: float = float(_del.get("travel_food_points_start", 0.0))
	var _food_end: float = clampf(float(_team_json.get("food_stock_value", _food_start)), 0.0, _food_start)
	if _opts.has("remaining_food_points"):
		_food_end = clampf(float(_opts["remaining_food_points"]), 0.0, _food_start)
	var _food_eaten: float = maxf(_food_start - _food_end, 0.0)
	_del["travel_food_points_end"] = _food_end
	_del["travel_food_consumed_points"] = _food_eaten
	if not bool(_del.get("travel_food_pre_provisioned", false)):
		var _units_taken: int = int(_del.get("travel_food_units", 0))
		if _units_taken > 0:
			var _whole_back: int = mini(int(floor(_food_end / FOOD_POINTS_PER_BREAD)), _units_taken)
			var _loose_back: float = _food_end - float(_whole_back) * FOOD_POINTS_PER_BREAD
			if _whole_back > 0:
				_add_actor_stock(_consignor, FOOD_GOODS, _whole_back)
			_pilot["village_food_pool"] = float(_pilot.get("village_food_pool", 0.0)) + _loose_back
			var _consumed_units: int = maxi(_units_taken - _whole_back, 0)
			if _consumed_units > 0:
				var _cons_map: Dictionary = _state["stats"]["consumed"]
				_cons_map[FOOD_GOODS] = int(_cons_map.get(FOOD_GOODS, 0)) + _consumed_units
		else:
			_pilot["village_food_pool"] = float(_pilot.get("village_food_pool", 0.0)) + _food_end

	# 4.4 支付已约定工钱给赶车人家庭（即使零成交空手而归仍须支付！）
	var _wage_agreed: int = maxi(int(_del.get("wage_agreed", 0)), 0)
	var _wage_res: int = maxi(int(_del.get("wage_reserved", 0)), 0)
	var _driver_actor_id: String = str(_del.get("driver_actor", ""))
	if _wage_res > 0:
		_release_wage_reservation(_consignor, _wage_res)
		_del["wage_reserved"] = 0
	if _wage_agreed > 0 and not bool(_del.get("wage_paid", false)):
		var _driver_target: Dictionary = _resolve_driver_wallet(_state, _pilot, _driver_actor_id)
		var _pay: int = mini(_wage_agreed, int(_consignor.get("cash", 0)))
		if _pay > 0 and not _driver_target.is_empty():
			_consignor["cash"] = int(_consignor["cash"]) - _pay
			_driver_target["cash"] = int(_driver_target.get("cash", 0)) + _pay
			_driver_target["last_wage_day"] = _today
			_driver_target["total_wages_received"] = int(_driver_target.get("total_wages_received", 0)) + _pay
		_del["wage_paid"] = true

	# 4.5 核对实际归来人口（绝不把阵亡/失踪者一起自动算回来！）
	var _depart_nop: int = int(_del.get("depart_nop", DEFAULT_TRIP_NOP))
	if _opts.has("surviving_nop"):
		_surviving_nop = int(_opts["surviving_nop"])
	if _surviving_nop < 0:
		_surviving_nop = _depart_nop
	_surviving_nop = clampi(_surviving_nop, 0, _depart_nop)
	var _casualties: int = maxi(_depart_nop - _surviving_nop, 0)
	_del["returned_nop"] = _surviving_nop
	_del["casualties_nop"] = _casualties
	var _ps: Dictionary = _pilot["pop_stats"]
	_ps["returned_total"] = int(_ps.get("returned_total", 0)) + _surviving_nop
	_ps["casualties_total"] = int(_ps.get("casualties_total", 0)) + _casualties
	_ps["out_on_trip"] = maxi(int(_ps.get("out_on_trip", 0)) - _depart_nop, 0)

	# 4.6 提交回执到光村认知与上次行程记录（驱动下一趟决策）
	var _sold_qty: int = int(_del.get("sold_qty", 0))
	var _unsold_qty: int = int(_del.get("unsold_qty", 0))
	var _outcome: String = "empty_handed"
	if _sold_qty > 0 and _unsold_qty == 0:
		_outcome = "full"
	elif _sold_qty > 0 and _unsold_qty > 0:
		_outcome = "partial"

	var _receipt: Dictionary = _del.get("receipt", {})
	var _intel: Dictionary = _pilot["intel"]
	_intel["known_dela_linen_price"] = int(_receipt.get("sell_unit_price", _intel.get("known_dela_linen_price", C.REF_PRICE[OUTBOUND_GOODS])))
	_intel["known_dela_linen_demand"] = int(_receipt.get("dela_remaining_demand", 0))
	if int(_receipt.get("return_unit_price", 0)) > 0:
		_intel["known_dela_salt_price"] = int(_receipt["return_unit_price"])
	_intel["known_dela_salt_avail"] = int(_receipt.get("dela_salt_avail_after", 0))
	_intel["intel_day"] = _today
	_intel["intel_source"] = "last_trip_receipt"

	_pilot["last_trip"] = {
		"delegation_id": _del_id,
		"depart_day": int(_del.get("depart_day", _today)),
		"dest_arrive_day": int(_del.get("dest_arrive_day", _today)),
		"return_day": _today,
		"outbound_qty": int(_del.get("outbound_qty", 0)),
		"sold_qty": _sold_qty,
		"unsold_qty": _unsold_qty,
		"sell_unit_price": int(_del.get("sell_unit_price", 0)),
		"return_bought_qty": _returned_salt,
		"return_unit_price": int(_del.get("return_unit_price", 0)),
		"cash_returned": _cash_back,
		"wage_paid": _wage_agreed,
		"depart_nop": _depart_nop,
		"returned_nop": _surviving_nop,
		"outcome": _outcome,
	}

	_del["return_day"] = _today
	_del["home_settled"] = true
	_del["status"] = "returned"
	EconomyLocalEvolutionUtils.record_freight(_state, ORIGIN_LOC, _today, _del.get("team_uid", _del_id), _returned_salt, true)
	_del["direction"] = "done"
	_append_custody(_del, _today, "home_settled", "cash_back=%d linen_back=%d salt_back=%d wage=%d nop=%d/%d food_eaten=%.2f" % [
		_cash_back, _returned_linen, _returned_salt, _wage_agreed, _surviving_nop, _depart_nop, _food_eaten
	])

	# 归档到有界历史环，并把已结清委托移出活跃表（保持存档轻量化）
	_archive_delegation(_pilot, _del)

	# 4.7 在光村已有市集/收购意愿/传闻中真实体现本趟结果
	_apply_return_market_feedback(_state, _pilot, _consignor_id, _today, _outcome, _sold_qty, _returned_linen, _returned_salt)

	# 4.8 赶车人家庭若可立刻用新领工钱买面包（除非调用方要求分步手动测试）
	var _bread_res: Dictionary = {}
	if bool(_opts.get("auto_driver_buy_bread", false)):
		_bread_res = try_driver_household_buy_bread(_state, _today, _opts)

	return {
		"ok": true,
		"delegation": _del,
		"outcome": _outcome,
		"cash_returned": _cash_back,
		"linen_returned": _returned_linen,
		"salt_returned": _returned_salt,
		"wage_paid": _wage_agreed,
		"returned_nop": _surviving_nop,
		"casualties_nop": _casualties,
		"food_eaten": _food_eaten,
		"driver_bread_trade": _bread_res,
	}


# ------------------------------------------------------------------ 5. 工钱再走一步：赶车人家庭买面包

static func try_driver_household_buy_bread(_state: Dictionary, _today: int, _opts: Dictionary = {}) -> Dictionary:
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _driver: Dictionary = _pilot["driver_hh"]
	var _seller_id: String = str(_opts.get("bread_seller_actor", C.ACTOR_LIGHT_VILLAGE))
	var _actors: Dictionary = _state.get("actors", {})
	if not _actors.has(_seller_id):
		return {"ok": false, "bought": 0, "reason": "no_seller"}
	var _seller: Dictionary = _actors[_seller_id]
	var _driver_bread: int = int(_driver.get("stock", {}).get(FOOD_GOODS, 0))
	var _need: int = maxi(int(_driver.get("bread_needed", 1)) - _driver_bread, 0)
	if _need <= 0:
		return {"ok": false, "bought": 0, "reason": "not_hungry"}
	var _seller_stock: int = int(_seller.get("stock", {}).get(FOOD_GOODS, 0))
	var _seller_keep: int = int(_opts.get("seller_bread_keep", 0))
	var _avail: int = maxi(EconomyStage2MarketUtils.get_sellable_stock(_state, _seller_id, FOOD_GOODS) - maxi(_seller_keep, 0), 0)
	if _avail <= 0:
		return {"ok": false, "bought": 0, "reason": "no_bread_stock"}
	var _price: int = int(_opts.get("bread_price", EconomyMarketBgUtils.get_node_unit_price(_state, ORIGIN_LOC, FOOD_GOODS)))
	var _willing: int = int(_driver.get("bread_willing_price", DEFAULT_DRIVER_BREAD_WILLING_PRICE))
	if _price > _willing:
		return {"ok": false, "bought": 0, "reason": "price_too_high", "price": _price, "willing": _willing}
	var _cash: int = int(_driver.get("cash", 0))
	if _cash < _price:
		return {"ok": false, "bought": 0, "reason": "insufficient_cash", "cash": _cash, "price": _price}

	_driver["cash"] = _cash - _price
	_seller["cash"] = int(_seller.get("cash", 0)) + _price
	_seller["stock"][FOOD_GOODS] = _seller_stock - 1
	_add_actor_stock(_driver, FOOD_GOODS, 1)
	_driver["bread_bought_count"] = int(_driver.get("bread_bought_count", 0)) + 1
	_state["nodes"][ORIGIN_LOC]["daily_traded"][FOOD_GOODS] = int(_state["nodes"][ORIGIN_LOC]["daily_traded"].get(FOOD_GOODS, 0)) + 1
	return {"ok": true, "bought": 1, "price": _price, "driver_cash_after": int(_driver["cash"]), "seller_cash_after": int(_seller["cash"])}


# ------------------------------------------------------------------ 6. 异常处置：遇袭、断粮、失联待查、重查与解除占用

static func on_team_raided(_team_json: Dictionary, _raider_info: Dictionary = {}, _state_override: Dictionary = {}) -> Dictionary:
	if not is_pilot_team_json(_team_json):
		return {"ok": false, "reason": "not_pilot_team"}
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _del_id: String = str(_team_json.get(TEAM_DELEGATION_KEY, ""))
	var _dels: Dictionary = _pilot.get("delegations", {})
	if not _dels.has(_del_id):
		return {"ok": false, "reason": "delegation_not_found"}
	var _del: Dictionary = _dels[_del_id]
	if str(_del.get("team_uid", "")) != "" and str(_del["team_uid"]) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	var _cur_st: String = str(_del.get("status", ""))
	if _cur_st in ["returned", "raided", "resolved_loss"]:
		return {"ok": true, "idempotent_noop": true, "delegation": _del}

	var _today: int = int(_raider_info.get("day", int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))))
	var _recipient_actor: String = str(_raider_info.get("recipient_actor", ""))
	var _confirmed_destroyed: bool = bool(_raider_info.get("confirmed_destroyed", false))
	var _actors: Dictionary = _state["actors"]

	if _cur_st == "pending_audit":
		if _recipient_actor != "" and _actors.has(_recipient_actor):
			return reaudit_delegation(_state, _del_id, "transfer_to_recipient", _raider_info)
		if _confirmed_destroyed:
			return reaudit_delegation(_state, _del_id, "confirm_loss", _raider_info)
		return {"ok": true, "idempotent_noop": true, "status": _cur_st}

	# 情况 1：有明确实际接收者（只移交实际接收者，绝不复制！）
	if _recipient_actor != "" and _actors.has(_recipient_actor):
		var _rec: Dictionary = _actors[_recipient_actor]
		var _moved: Dictionary = _drain_delegation_transit_to(_state, _del_id, _rec)
		var _esc: int = maxi(int(_del.get("escrow_proceeds", 0)), 0)
		if _esc > 0:
			_rec["cash"] = int(_rec.get("cash", 0)) + _esc
			_del["escrow_proceeds"] = 0
		_finalize_loss_people_and_wage(_state, _pilot, _del, _today, "raided", "transferred_to:%s" % _recipient_actor)
		_append_custody(_del, _today, "raided_transfer", "recipient=%s goods=%s cash=%d" % [_recipient_actor, str(_moved), _esc])
		_archive_delegation(_pilot, _del)
		return {"ok": true, "mode": "transferred", "recipient": _recipient_actor, "goods": _moved, "cash": _esc}

	# 情况 2：确有损毁证据才记损耗（逐项解释守恒！）
	if _confirmed_destroyed:
		var _lost: Dictionary = _drain_delegation_transit_to_loss(_state, _pilot, _del_id)
		var _esc_lost: int = maxi(int(_del.get("escrow_proceeds", 0)), 0)
		if _esc_lost > 0:
			_pilot["stats_lost_cash"] = int(_pilot.get("stats_lost_cash", 0)) + _esc_lost
			_del["escrow_proceeds"] = 0
		_finalize_loss_people_and_wage(_state, _pilot, _del, _today, "raided", "confirmed_destroyed")
		_append_custody(_del, _today, "raided_destroyed", "lost_goods=%s lost_cash=%d" % [str(_lost), _esc_lost])
		_archive_delegation(_pilot, _del)
		return {"ok": true, "mode": "destroyed", "lost_goods": _lost, "lost_cash": _esc_lost}

	# 情况 3：证据不足 → 保留 pending_audit 状态与原因，货物留在待查托管（仍计入守恒），不自动补发、不误罚、不反复扣人
	var _reason: String = str(_raider_info.get("reason", "raid_evidence_insufficient"))
	return _mark_pending_audit(_state, _pilot, _del, _today, _reason)


static func on_team_starved(_team_json: Dictionary, _state_override: Dictionary = {}) -> Dictionary:
	if not is_pilot_team_json(_team_json):
		return {"ok": false, "reason": "not_pilot_team"}
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _del_id: String = str(_team_json.get(TEAM_DELEGATION_KEY, ""))
	var _dels: Dictionary = _pilot.get("delegations", {})
	if not _dels.has(_del_id):
		return {"ok": false, "reason": "delegation_not_found"}
	var _del: Dictionary = _dels[_del_id]
	if str(_del.get("team_uid", "")) != "" and str(_del["team_uid"]) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	if bool(_del.get("home_settled", false)) or str(_del.get("status", "")) in ["returned", "raided", "pending_audit"]:
		return {"ok": true, "idempotent_noop": true}
	var _today: int = int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))
	return _mark_pending_audit(_state, _pilot, _del, _today, "starved_en_route")


static func on_team_deleted(_team_json: Dictionary, _state_override: Dictionary = {}) -> Dictionary:
	if not is_pilot_team_json(_team_json):
		return {"ok": false, "reason": "not_pilot_team"}
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _del_id: String = str(_team_json.get(TEAM_DELEGATION_KEY, ""))
	var _dels: Dictionary = _pilot.get("delegations", {})
	if not _dels.has(_del_id):
		return {"ok": true, "idempotent_noop": true}
	var _del: Dictionary = _dels[_del_id]
	if str(_del.get("team_uid", "")) != "" and str(_del["team_uid"]) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	if bool(_del.get("home_settled", false)) or str(_del.get("status", "")) in ["returned", "raided", "pending_audit"]:
		return {"ok": true, "idempotent_noop": true}
	var _today: int = int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))
	return _mark_pending_audit(_state, _pilot, _del, _today, "team_deleted_without_home_settlement")


# 每日巡检：已绑定实车若从大地图与存档中消失且无接运/战斗/回村记录 → 记 pending_audit（不自动补发）
static func audit_active_delegations(_state: Dictionary, _today: int) -> Array:
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	if _pilot.is_empty():
		return []
	var _flagged: Array = []
	var _dels: Dictionary = _pilot.get("delegations", {})
	for _did: String in _dels.keys():
		var _del: Dictionary = _dels[_did]
		var _st: String = str(_del.get("status", ""))
		if not (_st in ["outbound", "returning"]):
			continue
		var _tuid: String = str(_del.get("team_uid", ""))
		if _tuid == "":
			continue
		if _is_team_present_in_world(_tuid):
			continue
		_mark_pending_audit(_state, _pilot, _del, _today, "bound_team_missing_check_battle_and_exit_log")
		_flagged.append(_did)
	return _flagged


# 重查并按实证解除待查占用（支持 recover_to_origin / transfer_to_recipient / confirm_loss）
static func reaudit_delegation(_state: Dictionary, _del_id: String, _resolution: String, _opts: Dictionary = {}) -> Dictionary:
	var _pilot: Dictionary = ensure_pilot_state(_state)
	var _dels: Dictionary = _pilot.get("delegations", {})
	if not _dels.has(_del_id):
		return {"ok": false, "reason": "not_found"}
	var _del: Dictionary = _dels[_del_id]
	if str(_del.get("status", "")) != "pending_audit":
		return {"ok": false, "reason": "not_pending_audit"}
	var _today: int = int(_opts.get("day", int(_state.get("last_sim_day", 0))))
	var _actors: Dictionary = _state["actors"]
	var _consignor_id: String = str(_del.get("owner_actor", C.ACTOR_LIGHT_VILLAGE))
	var _consignor: Dictionary = _actors[_consignor_id]

	# 若重查发现实车其实重新回到了场上，直接恢复在途状态并保持原货批
	if _resolution == "recheck":
		var _tuid: String = str(_del.get("team_uid", ""))
		if _tuid != "" and _is_team_present_in_world(_tuid):
			# 失联时原货批已撤销，按托管实数恢复，兼容仅保存汇总数量的旧档。
			var _returning := bool(_del.get("dest_settled", false))
			var _held: Dictionary = _del.get("audit_goods", {})
			for _uid: String in C.CORE_GOODS:
				var _qty := maxi(int(_held.get(_uid, 0)), 0)
				if _qty <= 0:
					continue
				_state["in_transit"].append({
					"id": _next_id(_state, "tr_p1a"), "mode": TRANSIT_MODE_1A,
					"delegation_id": _del_id, "team_uid": _tuid, "actor": _consignor_id,
					"from": DEST_LOC if _returning else ORIGIN_LOC,
					"to": ORIGIN_LOC if _returning else DEST_LOC,
					"goods_uid": _uid, "qty": _qty, "direction": "return" if _returning else "outbound",
					"depart_day": _today, "arrive_day": _today + 2, "porter_escrow": 0
				})
				_held[_uid] = 0
			_del["status"] = "returning" if _returning else "outbound"
			_del["audit_reason"] = ""
			_append_custody(_del, _today, "reaudit_found_live", "team_uid=%s" % _tuid)
			return {"ok": true, "status": _del["status"], "reason": "team_found_alive"}
		return {"ok": true, "status": str(_del.get("status", "")), "reason": "still_missing", "audit_reason": str(_del.get("audit_reason", ""))}

	if _resolution == "recover_to_origin":
		var _audit_goods: Dictionary = _del.get("audit_goods", _zero_stock())
		for _uid: String in C.CORE_GOODS:
			var _q: int = maxi(int(_audit_goods.get(_uid, 0)), 0)
			if _q > 0:
				_add_actor_stock(_consignor, _uid, _q)
				_audit_goods[_uid] = 0
		_drain_delegation_transit_to(_state, _del_id, _consignor)
		var _esc: int = maxi(int(_del.get("escrow_proceeds", 0)), 0)
		if _esc > 0:
			_consignor["cash"] = int(_consignor["cash"]) + _esc
			_del["escrow_proceeds"] = 0
		_release_wage_and_close_audit(_pilot, _consignor, _del, _today, "resolved_recovered", false)
		return {"ok": true, "status": "resolved_recovered"}

	if _resolution == "transfer_to_recipient":
		var _rec_id: String = str(_opts.get("recipient_actor", ""))
		if _rec_id == "" or not _actors.has(_rec_id):
			return {"ok": false, "reason": "bad_recipient"}
		var _rec: Dictionary = _actors[_rec_id]
		var _audit_goods2: Dictionary = _del.get("audit_goods", _zero_stock())
		for _uid: String in C.CORE_GOODS:
			var _q2: int = maxi(int(_audit_goods2.get(_uid, 0)), 0)
			if _q2 > 0:
				_add_actor_stock(_rec, _uid, _q2)
				_audit_goods2[_uid] = 0
		_drain_delegation_transit_to(_state, _del_id, _rec)
		var _esc2: int = maxi(int(_del.get("escrow_proceeds", 0)), 0)
		if _esc2 > 0:
			_rec["cash"] = int(_rec["cash"]) + _esc2
			_del["escrow_proceeds"] = 0
		_release_wage_and_close_audit(_pilot, _consignor, _del, _today, "raided", true)
		return {"ok": true, "status": "raided", "recipient": _rec_id}

	if _resolution == "confirm_loss":
		var _audit_goods3: Dictionary = _del.get("audit_goods", _zero_stock())
		for _uid: String in C.CORE_GOODS:
			var _q3: int = maxi(int(_audit_goods3.get(_uid, 0)), 0)
			if _q3 > 0:
				_pilot["stats_lost"][_uid] = int(_pilot["stats_lost"].get(_uid, 0)) + _q3
				_audit_goods3[_uid] = 0
		_drain_delegation_transit_to_loss(_state, _pilot, _del_id)
		var _esc3: int = maxi(int(_del.get("escrow_proceeds", 0)), 0)
		if _esc3 > 0:
			_pilot["stats_lost_cash"] = int(_pilot.get("stats_lost_cash", 0)) + _esc3
			_del["escrow_proceeds"] = 0
		_release_wage_and_close_audit(_pilot, _consignor, _del, _today, "resolved_loss", true)
		return {"ok": true, "status": "resolved_loss"}

	return {"ok": false, "reason": "unknown_resolution"}


static func release_delegation_hold(_state: Dictionary, _del_id: String, _day: int = -1) -> Dictionary:
	return reaudit_delegation(_state, _del_id, "confirm_loss", {"day": _day if _day >= 0 else int(_state.get("last_sim_day", 0))})


# ------------------------------------------------------------------ 7. 每日辅助钩子（无随机、无跨节点扫描，保持 WorldRustTest 确定性）

static func on_daily_tick(_state: Dictionary, _day: int) -> void:
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	if _pilot.is_empty():
		return
	# 只在真实大地图运行时核查绑定的实车是否失联
	if GlobalNode.mworld_scene != null and is_instance_valid(GlobalNode.mworld_scene):
		audit_active_delegations(_state, _day)
	# 赶车人家庭若已领到工钱且缺面包，按真实余额与光村现货购买
	var _driver: Dictionary = _pilot.get("driver_hh", {})
	if int(_driver.get("total_wages_received", 0)) > 0 and int(_driver.get("stock", {}).get(FOOD_GOODS, 0)) <= 0:
		try_driver_household_buy_bread(_state, _day, {"seller_bread_keep": 2})


static func has_departed_villagers_on_trip(_state: Dictionary) -> bool:
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	if _pilot.is_empty():
		return false
	return int(_pilot.get("pop_stats", {}).get("out_on_trip", 0)) > 0


# ------------------------------------------------------------------ 8. 三账分离守恒（钱 / 货 / 人口）

static func get_pilot_extra_cash(_state: Dictionary) -> int:
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	if _pilot.is_empty():
		return 0
	var _sum: int = int(_pilot.get("driver_hh", {}).get("cash", 0))
	_sum += int(_pilot.get("stats_lost_cash", 0))
	var _dels: Dictionary = _pilot.get("delegations", {})
	for _did: String in _dels.keys():
		var _d = _dels[_did]
		if _d is Dictionary:
			# 只加车上代管售款；预留工钱仍在原钱包内，绝不再加一遍！
			_sum += int(_d.get("escrow_proceeds", 0))
	return _sum


static func get_pilot_extra_goods(_state: Dictionary) -> Dictionary:
	var _sum: Dictionary = _zero_stock()
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	if _pilot.is_empty():
		return _sum
	var _dst: Dictionary = _pilot.get("driver_hh", {}).get("stock", {})
	var _lost: Dictionary = _pilot.get("stats_lost", {})
	for _uid: String in C.CORE_GOODS:
		_sum[_uid] = int(_sum[_uid]) + int(_dst.get(_uid, 0)) + int(_lost.get(_uid, 0))
	# 在途货批已在 state["in_transit"] 中被主校验计入；这里只额外计入待查托管货（audit_goods）和尚未结算的随车整份行粮
	var _dels: Dictionary = _pilot.get("delegations", {})
	for _did: String in _dels.keys():
		var _d = _dels[_did]
		if not (_d is Dictionary):
			continue
		var _ag: Dictionary = _d.get("audit_goods", {})
		for _uid2: String in C.CORE_GOODS:
			_sum[_uid2] = int(_sum[_uid2]) + int(_ag.get(_uid2, 0))
		if not bool(_d.get("home_settled", false)) and not bool(_d.get("travel_food_pre_provisioned", false)):
			var _fu: int = maxi(int(_d.get("travel_food_units", 0)), 0)
			if _fu > 0:
				_sum[FOOD_GOODS] = int(_sum[FOOD_GOODS]) + _fu
	return _sum


static func check_pilot_negatives(_state: Dictionary) -> Array:
	var _neg: Array = []
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	if _pilot.is_empty():
		return _neg
	var _dhh: Dictionary = _pilot.get("driver_hh", {})
	if int(_dhh.get("cash", 0)) < 0:
		_neg.append("pilot_1a.driver_hh.cash")
	var _dst: Dictionary = _dhh.get("stock", {})
	for _uid: String in C.CORE_GOODS:
		if int(_dst.get(_uid, 0)) < 0:
			_neg.append("pilot_1a.driver_hh.stock.%s" % _uid)
	for _aid: String in _state.get("actors", {}).keys():
		var _a: Dictionary = _state["actors"][_aid]
		if get_actor_reserved_cash(_a) > int(_a.get("cash", 0)):
			_neg.append("actors.%s.reserved_exceeds_cash" % _aid)
	for _did: String in _pilot.get("delegations", {}).keys():
		var _d: Dictionary = _pilot["delegations"][_did]
		if int(_d.get("escrow_proceeds", 0)) < 0:
			_neg.append("pilot_1a.del.%s.escrow_proceeds" % _did)
	return _neg


static func verify_three_ledgers(_state: Dictionary, _expected_pop_total: int = -1, _current_village_pop_nop: int = -1) -> Dictionary:
	var _base: Dictionary = EconomyMarketBgUtils.verify_invariants(_state)
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	var _ps: Dictionary = _pilot.get("pop_stats", {})
	var _out_nop: int = int(_ps.get("out_on_trip", 0))
	var _cas_nop: int = int(_ps.get("casualties_total", 0))
	var _pop_ok: bool = true
	var _pop_diff: int = 0
	if _expected_pop_total >= 0 and _current_village_pop_nop >= 0:
		_pop_diff = (_current_village_pop_nop + _out_nop + _cas_nop) - _expected_pop_total
		_pop_ok = (_pop_diff == 0)
	return {
		"ok": bool(_base["ok"]) and _pop_ok,
		"cash_ok": int(_base["cash_diff"]) == 0,
		"cash_diff": int(_base["cash_diff"]),
		"goods_ok": _all_zero_dict(_base["goods_diff"]),
		"goods_diff": _base["goods_diff"],
		"pop_ok": _pop_ok,
		"pop_diff": _pop_diff,
		"pop_out": _out_nop,
		"pop_casualties": _cas_nop,
		"negatives": _base["negatives"],
	}


# ------------------------------------------------------------------ 9. 光村已有市集呈现摘要（供快照与 UI 复用）

static func get_light_village_market_summary(_state: Dictionary) -> Dictionary:
	var _pilot: Dictionary = get_pilot_state_readonly(_state)
	if _pilot.is_empty():
		return {}
	var _lv: Dictionary = _state["actors"][C.ACTOR_LIGHT_VILLAGE]
	var _salt_stock: int = int(_lv.get("stock", {}).get(RETURN_GOODS, 0))
	var _linen_stock: int = int(_lv.get("stock", {}).get(OUTBOUND_GOODS, 0))
	var _salt_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, ORIGIN_LOC, RETURN_GOODS)
	var _salt_willing_qty: int = EconomyMarketBgUtils._compute_buyer_willing_qty(
		_state, C.ACTOR_LIGHT_VILLAGE, _lv, ORIGIN_LOC, RETURN_GOODS, _salt_price, 5
	)
	return {
		"enabled": bool(_pilot.get("enabled", true)),
		"linen_stock": _linen_stock,
		"salt_stock": _salt_stock,
		"salt_willing_buy_qty": _salt_willing_qty,
		"active_delegations": _pilot.get("delegations", {}).size(),
		"last_trip": _pilot.get("last_trip", {}).duplicate(true),
		"last_decision": _pilot.get("last_decision", {}).duplicate(true),
		"driver_cash": int(_pilot.get("driver_hh", {}).get("cash", 0)),
	}


# ------------------------------------------------------------------ 10. 隔离回归试验标准起点（严格沿用 00 第 5 节与 08）

static func build_isolation_state(_opts: Dictionary = {}) -> Dictionary:
	var _day: int = int(_opts.get("day", 10))
	var _state: Dictionary = EconomyMarketBgUtils.build_initial_state(_day, "default")
	# 隔离外部无关节点与商号，聚焦四方：光村委托户、德拉买家、同行、赶车人家庭
	for _aid: String in _state["actors"].keys():
		_state["actors"][_aid]["cash"] = 0
		_state["actors"][_aid]["stock"] = _zero_stock()

	# 四方初始余额：委托户 240、德拉买家 800、同行 500、赶车人家庭 85（总计 1,625）
	var _lv: Dictionary = _state["actors"][C.ACTOR_LIGHT_VILLAGE]
	_lv["cash"] = int(_opts.get("consignor_cash", 240))
	_lv["stock"][OUTBOUND_GOODS] = int(_opts.get("consignor_linen", 2))
	_lv["stock"][RETURN_GOODS] = int(_opts.get("consignor_salt", 0))
	_lv["stock"][FOOD_GOODS] = int(_opts.get("consignor_bread", 1))
	_lv["reserved_cash"] = 0

	var _dela: Dictionary = _state["actors"][C.ACTOR_DELA_HH]
	_dela["cash"] = int(_opts.get("buyer_cash", 800))
	_dela["stock"][OUTBOUND_GOODS] = 0
	_dela["pilot_linen_shortage"] = int(_opts.get("buyer_linen_shortage", 2))
	_dela["pilot_linen_bid_price"] = int(_opts.get("buyer_linen_price", 160))
	_dela["pilot_safety_cash"] = int(_opts.get("buyer_safety_cash", 0))

	var _rival: Dictionary = _state["actors"][C.ACTOR_DELA_CARRIER]
	_rival["loc"] = DEST_LOC
	_rival["cash"] = int(_opts.get("rival_cash", 500))
	_rival["stock"][OUTBOUND_GOODS] = int(_opts.get("rival_linen", 2))
	_rival["stock"][RETURN_GOODS] = int(_opts.get("rival_salt", 1))
	_rival["pilot_salt_ask_price"] = int(_opts.get("rival_salt_price", 150))

	# 设定德拉与光村基准价（160 布 / 150 盐 / 100 面包）
	_state["nodes"][DEST_LOC]["price_bp"][OUTBOUND_GOODS] = C.BP_ONE
	_state["nodes"][DEST_LOC]["price_bp"][RETURN_GOODS] = C.BP_ONE
	_state["nodes"][ORIGIN_LOC]["price_bp"][FOOD_GOODS] = C.BP_ONE

	var _pilot: Dictionary = ensure_pilot_state(_state, false)
	_pilot["home_linen_buffer"] = 0
	_pilot["village_salt_target"] = 1
	_pilot["driver_wage"] = int(_opts.get("driver_wage", DEFAULT_DRIVER_WAGE))
	_pilot["driver_hh"]["cash"] = int(_opts.get("driver_cash", 85))
	_pilot["driver_hh"]["stock"] = _zero_stock()
	_pilot["driver_hh"]["bread_needed"] = 1
	_pilot["driver_hh"]["bread_willing_price"] = 100
	_pilot["intel"] = {
		"known_dela_linen_price": int(_opts.get("buyer_linen_price", 160)),
		"known_dela_linen_demand": int(_opts.get("buyer_linen_shortage", 2)),
		"known_dela_salt_price": int(_opts.get("rival_salt_price", 150)),
		"known_dela_salt_avail": int(_opts.get("rival_salt", 1)),
		"intel_day": _day,
		"intel_source": "isolation_start",
	}

	# 重算不变量基线（总钱 1,625，布 4，盐 1，面包 1）
	_state["sim_ticks"] = 1
	_state["escrow_cash"] = 0
	_state["player_net_cash_out"] = 0
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["produced"] = _zero_stock()
	_state["stats"]["consumed"] = _zero_stock()
	_state["stats"]["player_net_sold"] = _zero_stock()
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	return _state


# 正式路径下的同行在德拉卖布（给甲乙丙抵达顺序试验共用，绝不绕过真实缺口与现金核验）
static func execute_rival_sale_at_dela(_state: Dictionary, _rival_id: String, _offer_qty: int, _buyer_id: String = C.ACTOR_DELA_HH) -> Dictionary:
	var _actors: Dictionary = _state["actors"]
	if not _actors.has(_rival_id) or not _actors.has(_buyer_id) or _offer_qty <= 0:
		return {"ok": false, "sold": 0}
	var _rival: Dictionary = _actors[_rival_id]
	var _buyer: Dictionary = _actors[_buyer_id]
	var _have: int = int(_rival.get("stock", {}).get(OUTBOUND_GOODS, 0))
	var _try_qty: int = mini(_have, _offer_qty)
	if _try_qty <= 0:
		return {"ok": false, "sold": 0}
	var _base_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, DEST_LOC, OUTBOUND_GOODS)
	var _price: int = _resolve_dela_buyer_price(_state, _buyer, DEST_LOC, OUTBOUND_GOODS, _base_price)
	var _take: int = _compute_dela_buyer_take(_state, _buyer_id, _buyer, DEST_LOC, OUTBOUND_GOODS, _price, _try_qty)
	if _take <= 0:
		return {"ok": true, "sold": 0, "price": _price}
	var _gross: int = _take * _price
	if int(_buyer.get("cash", 0)) < _gross:
		_take = int(_buyer.get("cash", 0)) / maxi(_price, 1)
		_gross = _take * _price
	if _take <= 0:
		return {"ok": true, "sold": 0, "price": _price}
	_buyer["cash"] = int(_buyer["cash"]) - _gross
	_rival["cash"] = int(_rival["cash"]) + _gross
	_rival["stock"][OUTBOUND_GOODS] = _have - _take
	_add_actor_stock(_buyer, OUTBOUND_GOODS, _take)
	_reduce_buyer_shortage(_buyer, _state["nodes"][DEST_LOC], OUTBOUND_GOODS, _take)
	_state["nodes"][DEST_LOC]["daily_traded"][OUTBOUND_GOODS] = int(_state["nodes"][DEST_LOC]["daily_traded"].get(OUTBOUND_GOODS, 0)) + _take
	return {"ok": true, "sold": _take, "price": _price, "gross": _gross}


# ------------------------------------------------------------------ 内部辅助函数

static func _resolve_dela_buyer_price(_state: Dictionary, _buyer: Dictionary, _dest_loc: String, _uid: String, _fallback: int) -> int:
	if _buyer.has("pilot_linen_bid_price") and _uid == OUTBOUND_GOODS:
		return maxi(int(_buyer["pilot_linen_bid_price"]), 1)
	return maxi(_fallback, 1)


static func _compute_dela_buyer_take(
	_state: Dictionary, _buyer_id: String, _buyer: Dictionary,
	_dest_loc: String, _uid: String, _unit_price: int, _max_avail: int
) -> int:
	if _buyer.has("pilot_linen_shortage") and _uid == OUTBOUND_GOODS:
		var _short: int = maxi(int(_buyer["pilot_linen_shortage"]), 0)
		if _short <= 0:
			return 0
		var _price: int = _resolve_dela_buyer_price(_state, _buyer, _dest_loc, _uid, _unit_price)
		var _safety: int = maxi(int(_buyer.get("pilot_safety_cash", 0)), 0)
		var _spendable: int = get_actor_spendable_cash(_buyer, _safety)
		var _afford: int = _spendable / maxi(_price, 1)
		return mini(mini(_short, _afford), _max_avail)
	return EconomyMarketBgUtils._compute_buyer_willing_qty(_state, _buyer_id, _buyer, _dest_loc, _uid, _unit_price, _max_avail)


static func _get_buyer_remaining_shortage(_state: Dictionary, _buyer_id: String, _buyer: Dictionary, _dest_loc: String, _uid: String) -> int:
	if _buyer.has("pilot_linen_shortage") and _uid == OUTBOUND_GOODS:
		return maxi(int(_buyer["pilot_linen_shortage"]), 0)
	var _stock_now: int = int(_buyer.get("stock", {}).get(_uid, 0))
	var _def: int = int(_state["nodes"][_dest_loc]["deferred_need"].get(_uid, 0))
	return maxi(3 + mini(_def, 2) - _stock_now, 0)


static func _reduce_buyer_shortage(_buyer: Dictionary, _node: Dictionary, _uid: String, _qty: int) -> void:
	if _buyer.has("pilot_linen_shortage") and _uid == OUTBOUND_GOODS:
		_buyer["pilot_linen_shortage"] = maxi(int(_buyer["pilot_linen_shortage"]) - _qty, 0)
	var _acc: Dictionary = _buyer.get("need_acc", {})
	if _acc.has(_uid):
		_acc[_uid] = maxi(int(_acc.get(_uid, 0)) - _qty, 0)
	var _def: Dictionary = _node["deferred_need"]
	_def[_uid] = maxi(int(_def.get(_uid, 0)) - _qty, 0)


static func _pick_dela_salt_seller(_state: Dictionary, _del: Dictionary, _dest_loc: String) -> String:
	var _actors: Dictionary = _state["actors"]
	var _explicit: String = str(_del.get("salt_seller_actor", ""))
	if _explicit != "" and _actors.has(_explicit):
		return _explicit
	# 优先在德拉本地停留且手上有盐现货的商号（如德拉商队 / 蓝旗商号）
	for _cid: String in C.CARRIER_ACTORS:
		if not _actors.has(_cid):
			continue
		var _c: Dictionary = _actors[_cid]
		if str(_c.get("loc", "")) == _dest_loc and int(_c.get("stock", {}).get(RETURN_GOODS, 0)) > 0:
			return _cid
	# 次选德拉本地居民盈余盐（保留自用 2 份）
	if _actors.has(C.ACTOR_DELA_HH) and int(_actors[C.ACTOR_DELA_HH].get("stock", {}).get(RETURN_GOODS, 0)) > 2:
		return C.ACTOR_DELA_HH
	return ""


static func _get_actor_sellable_salt(_state: Dictionary, _seller: Dictionary, _seller_id: String) -> int:
	var _have: int = EconomyStage2MarketUtils.get_sellable_stock(_state, _seller_id, RETURN_GOODS)
	if _seller_id == C.ACTOR_DELA_HH:
		return maxi(_have - 2, 0)
	return _have


static func _resolve_salt_seller_price(_state: Dictionary, _seller: Dictionary, _dest_loc: String, _fallback: int) -> int:
	if _seller.has("pilot_salt_ask_price"):
		return maxi(int(_seller["pilot_salt_ask_price"]), 1)
	return maxi(_fallback, 1)


static func _update_outbound_transit_after_sale(_state: Dictionary, _del_id: String, _unsold_qty: int, _today: int) -> void:
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if not (_tr is Dictionary):
			continue
		if is_pilot_transit_item(_tr) and str(_tr.get("delegation_id", "")) == _del_id and str(_tr.get("goods_uid", "")) == OUTBOUND_GOODS:
			if _unsold_qty <= 0:
				_transit.remove_at(_i)
			else:
				_tr["qty"] = _unsold_qty
				_tr["direction"] = "return"
				_tr["from"] = DEST_LOC
				_tr["to"] = ORIGIN_LOC
				_tr["depart_day"] = _today
				_tr["arrive_day"] = _today + 2


static func _apply_return_market_feedback(
	_state: Dictionary, _pilot: Dictionary, _consignor_id: String,
	_today: int, _outcome: String, _sold_qty: int, _returned_linen: int, _returned_salt: int
) -> void:
	var _vnode: Dictionary = _state["nodes"][ORIGIN_LOC]
	var _consignor: Dictionary = _state["actors"][_consignor_id]
	var _linen_now: int = int(_consignor.get("stock", {}).get(OUTBOUND_GOODS, 0))
	var _salt_now: int = int(_consignor.get("stock", {}).get(RETURN_GOODS, 0))

	if _outcome == "empty_handed" and _returned_linen > 0:
		# 余布原样带回光村 → 村里供应增压、价格略松，并在已有「本地市集」生成真实可买甩卖单
		_vnode["price_bp"][OUTBOUND_GOODS] = clampi(int(_vnode["price_bp"][OUTBOUND_GOODS]) - 220, C.PRICE_BP_MIN, C.PRICE_BP_MAX)
		_upsert_light_village_linen_offer(_state, _consignor_id, _linen_now, _returned_linen, _today)
		EconomyMarketBgUtils._push_rumor(_state, _today, "p1a_empty_return", ORIGIN_LOC,
			"光村去德拉卖布撞上同行抢先，%d 匹亚麻布原样带回，村里正想找人脱手。" % _returned_linen)
	elif _outcome == "partial":
		_upsert_light_village_linen_offer(_state, _consignor_id, _linen_now, _returned_linen, _today)
		if _returned_salt > 0:
			_vnode["price_bp"][RETURN_GOODS] = clampi(int(_vnode["price_bp"][RETURN_GOODS]) - 180, C.PRICE_BP_MIN, C.PRICE_BP_MAX)
		EconomyMarketBgUtils._push_rumor(_state, _today, "p1a_partial_return", ORIGIN_LOC,
			"光村布车在德拉卖出 %d 匹、带回 %d 匹余布与 %d 份盐，眼下村里还留着余布。" % [_sold_qty, _returned_linen, _returned_salt])
	else:
		# 全部售出（含捎盐）：盐缸充实降低村里收盐紧迫度，更新传闻
		if _returned_salt > 0:
			_vnode["price_bp"][RETURN_GOODS] = clampi(int(_vnode["price_bp"][RETURN_GOODS]) - 260, C.PRICE_BP_MIN, C.PRICE_BP_MAX)
			EconomyMarketBgUtils._reduce_need_after_buy(_consignor, _vnode, RETURN_GOODS, _returned_salt)
		EconomyMarketBgUtils._push_rumor(_state, _today, "p1a_full_return", ORIGIN_LOC,
			"光村织户去德拉卖了 %d 匹布，捎回 %d 份盐，村里眼下盐缸宽裕了些（存盐 %d 份）。" % [_sold_qty, _returned_salt, _salt_now])


static func _upsert_light_village_linen_offer(_state: Dictionary, _seller_id: String, _linen_now: int, _returned_linen: int, _today: int) -> void:
	var _offer_qty: int = mini(_linen_now, maxi(_returned_linen, 1))
	if _offer_qty <= 0:
		return
	var _offers: Array = _state.get("offers", [])
	for _i in range(_offers.size() - 1, -1, -1):
		var _o = _offers[_i]
		if _o is Dictionary and str(_o.get("kind", "")) == "light_village_returned_linen":
			_offers.remove_at(_i)
	var _unit_p: int = maxi(int(EconomyMarketBgUtils.get_node_unit_price(_state, ORIGIN_LOC, OUTBOUND_GOODS) * 92 / 100), 1)
	EconomyMarketBgUtils._append_offer(_state, {
		"id": _next_id(_state, "off"),
		"kind": "light_village_returned_linen",
		"type": "clearance",
		"title": "光村退回余布急售",
		"loc": ORIGIN_LOC,
		"seller_actor": _seller_id,
		"goods_uid": OUTBOUND_GOODS,
		"qty": _offer_qty,
		"total_cost": _unit_p * _offer_qty,
		"created_day": _today,
		"expire_day": _today + C.OFFER_TTL_DAYS,
	})


static func _mark_pending_audit(_state: Dictionary, _pilot: Dictionary, _del: Dictionary, _today: int, _reason: String) -> Dictionary:
	var _del_id: String = str(_del["id"])
	# 把在途货批转入待查托管（仍计入总货守恒，且不再留在活跃在途车队里）
	var _transit: Array = _state["in_transit"]
	var _audit_goods: Dictionary = _del.get("audit_goods", _zero_stock())
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_pilot_transit_item(_tr) and str(_tr.get("delegation_id", "")) == _del_id:
			var _uid: String = str(_tr.get("goods_uid", ""))
			var _q: int = maxi(int(_tr.get("qty", 0)), 0)
			if _q > 0 and _audit_goods.has(_uid):
				_audit_goods[_uid] = int(_audit_goods[_uid]) + _q
			_transit.remove_at(_i)
	_del["audit_goods"] = _audit_goods
	_del["status"] = "pending_audit"
	_del["audit_reason"] = _reason
	_append_custody(_del, _today, "pending_audit", _reason)
	return {"ok": true, "status": "pending_audit", "audit_reason": _reason, "delegation": _del}


static func _finalize_loss_people_and_wage(_state: Dictionary, _pilot: Dictionary, _del: Dictionary, _today: int, _status: String, _note: String) -> void:
	var _consignor_id: String = str(_del.get("owner_actor", C.ACTOR_LIGHT_VILLAGE))
	var _consignor: Dictionary = _state["actors"][_consignor_id]
	var _wage_res: int = maxi(int(_del.get("wage_reserved", 0)), 0)
	if _wage_res > 0:
		_release_wage_reservation(_consignor, _wage_res)
		_del["wage_reserved"] = 0
	var _depart_nop: int = int(_del.get("depart_nop", 0))
	if int(_del.get("returned_nop", -1)) < 0:
		_del["returned_nop"] = 0
		_del["casualties_nop"] = _depart_nop
		var _ps: Dictionary = _pilot["pop_stats"]
		_ps["casualties_total"] = int(_ps.get("casualties_total", 0)) + _depart_nop
		_ps["out_on_trip"] = maxi(int(_ps.get("out_on_trip", 0)) - _depart_nop, 0)
	# 若随车整份面包尚未归还，也确认为损耗
	if not bool(_del.get("travel_food_pre_provisioned", false)):
		var _fu: int = maxi(int(_del.get("travel_food_units", 0)), 0)
		if _fu > 0:
			_pilot["stats_lost"][FOOD_GOODS] = int(_pilot["stats_lost"].get(FOOD_GOODS, 0)) + _fu
			_del["travel_food_units"] = 0
	_del["status"] = _status
	_del["direction"] = "done"
	_del["return_day"] = _today
	_del["home_settled"] = true
	_pilot["last_trip"] = {
		"delegation_id": str(_del["id"]),
		"depart_day": int(_del.get("depart_day", _today)),
		"return_day": _today,
		"outbound_qty": int(_del.get("outbound_qty", 0)),
		"sold_qty": int(_del.get("sold_qty", 0)),
		"unsold_qty": int(_del.get("unsold_qty", 0)),
		"outcome": "raided",
		"note": _note,
	}


static func _release_wage_and_close_audit(_pilot: Dictionary, _consignor: Dictionary, _del: Dictionary, _today: int, _final_status: String, _is_loss: bool) -> void:
	var _wage_res: int = maxi(int(_del.get("wage_reserved", 0)), 0)
	if _wage_res > 0:
		_release_wage_reservation(_consignor, _wage_res)
		_del["wage_reserved"] = 0
	var _depart_nop: int = int(_del.get("depart_nop", 0))
	if int(_del.get("returned_nop", -1)) < 0:
		var _ps: Dictionary = _pilot["pop_stats"]
		if _is_loss:
			_del["returned_nop"] = 0
			_del["casualties_nop"] = _depart_nop
			_ps["casualties_total"] = int(_ps.get("casualties_total", 0)) + _depart_nop
		else:
			_del["returned_nop"] = _depart_nop
			_del["casualties_nop"] = 0
			_ps["returned_total"] = int(_ps.get("returned_total", 0)) + _depart_nop
		_ps["out_on_trip"] = maxi(int(_ps.get("out_on_trip", 0)) - _depart_nop, 0)
	if not bool(_del.get("travel_food_pre_provisioned", false)):
		var _fu: int = maxi(int(_del.get("travel_food_units", 0)), 0)
		if _fu > 0:
			if _is_loss:
				_pilot["stats_lost"][FOOD_GOODS] = int(_pilot["stats_lost"].get(FOOD_GOODS, 0)) + _fu
			else:
				_add_actor_stock(_consignor, FOOD_GOODS, _fu)
			_del["travel_food_units"] = 0
	_del["status"] = _final_status
	_del["direction"] = "done"
	_del["audit_reason"] = ""
	_del["home_settled"] = true
	_del["return_day"] = _today
	_append_custody(_del, _today, "audit_resolved", _final_status)
	_archive_delegation(_pilot, _del)


static func _drain_delegation_transit_to(_state: Dictionary, _del_id: String, _target_actor: Dictionary) -> Dictionary:
	var _moved: Dictionary = _zero_stock()
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_pilot_transit_item(_tr) and str(_tr.get("delegation_id", "")) == _del_id:
			var _uid: String = str(_tr.get("goods_uid", ""))
			var _q: int = maxi(int(_tr.get("qty", 0)), 0)
			if _q > 0:
				_add_actor_stock(_target_actor, _uid, _q)
				_moved[_uid] = int(_moved.get(_uid, 0)) + _q
			_transit.remove_at(_i)
	return _moved


static func _drain_delegation_transit_to_loss(_state: Dictionary, _pilot: Dictionary, _del_id: String) -> Dictionary:
	var _lost: Dictionary = _zero_stock()
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_pilot_transit_item(_tr) and str(_tr.get("delegation_id", "")) == _del_id:
			var _uid: String = str(_tr.get("goods_uid", ""))
			var _q: int = maxi(int(_tr.get("qty", 0)), 0)
			if _q > 0:
				_pilot["stats_lost"][_uid] = int(_pilot["stats_lost"].get(_uid, 0)) + _q
				_lost[_uid] = int(_lost.get(_uid, 0)) + _q
			_transit.remove_at(_i)
	return _lost


static func _archive_delegation(_pilot: Dictionary, _del: Dictionary) -> void:
	var _del_id: String = str(_del.get("id", ""))
	var _hist: Array = _pilot.get("history", [])
	_hist.append({
		"id": _del_id,
		"team_uid": str(_del.get("team_uid", "")),
		"status": str(_del.get("status", "")),
		"depart_day": int(_del.get("depart_day", -1)),
		"dest_arrive_day": int(_del.get("dest_arrive_day", -1)),
		"return_day": int(_del.get("return_day", -1)),
		"outbound_qty": int(_del.get("outbound_qty", 0)),
		"sold_qty": int(_del.get("sold_qty", 0)),
		"unsold_qty": int(_del.get("unsold_qty", 0)),
		"return_bought_qty": int(_del.get("return_bought_qty", 0)),
		"wage_agreed": int(_del.get("wage_agreed", 0)),
		"depart_nop": int(_del.get("depart_nop", 0)),
		"returned_nop": int(_del.get("returned_nop", 0)),
	})
	while _hist.size() > MAX_HISTORY_RECORDS:
		_hist.pop_front()
	_pilot["history"] = _hist
	_pilot["delegations"].erase(_del_id)


static func _resolve_driver_wallet(_state: Dictionary, _pilot: Dictionary, _driver_actor_id: String) -> Dictionary:
	if _driver_actor_id == "" or _driver_actor_id == DRIVER_HH_ID:
		return _pilot["driver_hh"]
	if _state.get("actors", {}).has(_driver_actor_id):
		return _state["actors"][_driver_actor_id]
	return _pilot["driver_hh"]


static func _release_wage_reservation(_consignor: Dictionary, _amount: int) -> void:
	if _amount <= 0:
		return
	_consignor["reserved_cash"] = maxi(get_actor_reserved_cash(_consignor) - _amount, 0)


static func _is_team_present_in_world(_team_uid: String) -> bool:
	if WSData.other_team_data.has(_team_uid):
		return true
	var _node = WSData.get_team_node(_team_uid)
	if _node != null and is_instance_valid(_node):
		return true
	for _q in TeamUtils._queued_team_json_list:
		if _q is Dictionary and str(_q.get("uid", "")) == _team_uid:
			return true
	return false


static func _count_living_nop_from_json(_team_json: Dictionary) -> int:
	var _arr = _team_json.get("team", [])
	if not (_arr is Array) or _arr.is_empty():
		return -1
	var _cnt: int = 0
	for _m in _arr:
		if not (_m is Dictionary):
			continue
		var _ls = _m.get("living_status", BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE)
		if _ls != BSSoldierConstants.LIVING_STATUS_ENUM.DEATH:
			_cnt += 1
	return _cnt


static func _append_custody(_del: Dictionary, _day: int, _event: String, _detail: String) -> void:
	var _log: Array = _del.get("custody_log", [])
	_log.append({"day": _day, "event": _event, "detail": _detail})
	while _log.size() > MAX_CUSTODY_LOG:
		_log.pop_front()
	_del["custody_log"] = _log


static func _get_active_state() -> Dictionary:
	if not EconomyMarketBgUtils.has_active_state():
		return {}
	return WSData.economy_data[C.DATA_KEY]


static func _next_id(_state: Dictionary, _prefix: String) -> String:
	var _seq: int = int(_state.get("next_seq", 1))
	_state["next_seq"] = _seq + 1
	return "%s_%d" % [_prefix, _seq]


static func _add_actor_stock(_actor: Dictionary, _uid: String, _qty: int) -> void:
	if _qty <= 0:
		return
	var _st: Dictionary = _actor["stock"]
	_st[_uid] = int(_st.get(_uid, 0)) + _qty


static func _zero_stock() -> Dictionary:
	return {
		C.GOODS_BREAD: 0,
		C.GOODS_LINEN: 0,
		C.GOODS_WAX: 0,
		C.GOODS_TIMBER: 0,
		C.GOODS_SALT: 0,
	}


static func _all_zero_dict(_d: Dictionary) -> bool:
	for _k in _d.keys():
		if int(_d[_k]) != 0:
			return false
	return true


static func compact_1a_state(_state: Dictionary) -> void:
	var _p1a: Dictionary = get_pilot_state_readonly(_state)
	if _p1a.is_empty():
		return
	var _hist: Array = _p1a.get("history", [])
	while _hist.size() > MAX_HISTORY_RECORDS:
		_hist.pop_front()
