# 经营支柱 第二阶段：动态市场与跨区调节（供求分开、价格可解释调整、跨区全成本决策、换边留价收购）
#
# 严格遵守一套世界账与守恒纪律：
#   - 任何预留/已付未提/寄售库存均从可售量中扣除，绝不重复出售
#   - 留价收购冻结款计入 get_stage2_extra_cash，待提实物计入 get_stage2_extra_goods，全图资金与货物严格守恒
#   - 同日买卖往返受对称防抬价阻尼约束，杜绝买空立即倒卖稳赚
#   - GDScript 与 Rust world_prices 共用同一整数行情公式，固定输入逐位一致
class_name EconomyStage2MarketUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const Stage5Utils = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const Stage6Utils = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")

const STAGE2_KEY: String = "stage2"
const MAX_STANDING_SLOTS_PER_LOC: int = 2
const STALE_QUOTE_UNIT_DISCOUNT_PER_DAY: int = 4
const STALE_QUOTE_MAX_DISCOUNT: int = 24
const PLAYER_BUY_BP_PER_UNIT: int = 100
const PLAYER_BUY_BP_MAX: int = 400
const PLAYER_SELL_BP_PER_UNIT: int = 120
const PLAYER_SELL_BP_MAX: int = 500


const REASON_STABLE: int = 0
const REASON_SHORTAGE_UP: int = 1
const REASON_LOW_STOCK_UP: int = 2
const REASON_DEMAND_UP: int = 3
const REASON_ARRIVAL_DOWN: int = 4
const REASON_GLUT_DOWN: int = 5
const REASON_LOW_CASH_DOWN: int = 6
const REASON_SUPPLY_DOWN: int = 7
const REASON_ARRIVAL_FLAT: int = 8

static var _step4_prev_bp_snap: Dictionary = {}


static func ensure_stage2_state(_state: Dictionary) -> Dictionary:
	if not (_state.get(STAGE2_KEY) is Dictionary):
		_state[STAGE2_KEY] = {}
	return _state[STAGE2_KEY]


static func _ensure_rt(_state: Dictionary) -> Dictionary:
	var _s2: Dictionary = ensure_stage2_state(_state)
	if not (_s2.get("rt") is Dictionary):
		_s2["rt"] = {}
	return _s2["rt"]


static func _get_rt(_state: Dictionary) -> Dictionary:
	var _s2 = _state.get(STAGE2_KEY)
	if _s2 is Dictionary and _s2.get("rt") is Dictionary:
		return _s2["rt"]
	return {}


static func _ensure_sub_dict(_parent: Dictionary, _key: String) -> Dictionary:
	if not (_parent.get(_key) is Dictionary):
		_parent[_key] = {}
	return _parent[_key]


static func _ensure_sub_array(_parent: Dictionary, _key: String) -> Array:
	if not (_parent.get(_key) is Array):
		_parent[_key] = []
	return _parent[_key]


static func _decode_price_reason(_code: int, _arrival_note: String) -> String:
	match _code:
		REASON_SHORTAGE_UP:
			return "缺口扩大收价上行"
		REASON_LOW_STOCK_UP:
			return "现货见底收价上调"
		REASON_DEMAND_UP:
			return "买气回升微涨"
		REASON_ARRIVAL_DOWN:
			return "%s，价格回落" % _arrival_note if _arrival_note != "" else "货源充裕小幅回调"
		REASON_GLUT_DOWN:
			return "库存积压价格回落"
		REASON_LOW_CASH_DOWN:
			return "市民手头偏紧压价"
		REASON_SUPPLY_DOWN:
			return "货源充裕小幅回调"
		REASON_ARRIVAL_FLAT:
			return _arrival_note if _arrival_note != "" else "供需平稳"
		_:
			return _arrival_note if _arrival_note != "" else "供需平稳"


# ------------------------------------------------------------------ 1. 供求分开与库存隔离

# 有效付费需求：缺 5 份、单价 100、可花 220 → 至多 2
static func compute_effective_payable_demand(_real_shortage: int, _unit_price: int, _spendable_cash: int) -> int:
	if _real_shortage <= 0 or _unit_price <= 0 or _spendable_cash <= 0:
		return 0
	return mini(_real_shortage, _spendable_cash / _unit_price)


static func get_actor_reserved_stock(_state: Dictionary, _actor_id: String, _uid: String) -> int:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return 0
	var _r = _s2.get("reserved_stock")
	if not (_r is Dictionary) or not _r.has(_actor_id):
		return 0
	var _amap = _r[_actor_id]
	if not (_amap is Dictionary):
		return 0
	return maxi(int(_amap.get(_uid, 0)), 0)


static func reserve_actor_stock(_state: Dictionary, _actor_id: String, _uid: String, _qty: int) -> bool:
	if _qty <= 0 or not _state.get("actors", {}).has(_actor_id):
		return false
	var _sellable: int = get_sellable_stock(_state, _actor_id, _uid)
	if _sellable < _qty:
		return false
	var _s2: Dictionary = ensure_stage2_state(_state)
	var _r: Dictionary = _ensure_sub_dict(_s2, "reserved_stock")
	if not (_r.get(_actor_id) is Dictionary):
		_r[_actor_id] = {}
	_r[_actor_id][_uid] = int(_r[_actor_id].get(_uid, 0)) + _qty
	return true


static func release_actor_stock(_state: Dictionary, _actor_id: String, _uid: String, _qty: int) -> int:
	if _qty <= 0:
		return 0
	var _cur: int = get_actor_reserved_stock(_state, _actor_id, _uid)
	if _cur <= 0:
		return 0
	var _rel: int = mini(_cur, _qty)
	var _s2: Dictionary = ensure_stage2_state(_state)
	var _r: Dictionary = _ensure_sub_dict(_s2, "reserved_stock")
	var _left: int = _cur - _rel
	if _left <= 0:
		if _r.has(_actor_id) and _r[_actor_id] is Dictionary:
			_r[_actor_id].erase(_uid)
			if _r[_actor_id].is_empty():
				_r.erase(_actor_id)
			if _r.is_empty():
				_s2.erase("reserved_stock")
	else:
		_r[_actor_id][_uid] = _left
	return _rel


static func get_sellable_stock(_state: Dictionary, _actor_id: String, _uid: String) -> int:
	var _actors: Dictionary = _state.get("actors", {})
	if not _actors.has(_actor_id):
		return 0
	var _actor: Dictionary = _actors[_actor_id]
	var _raw: int = maxi(int(_actor.get("stock", {}).get(_uid, 0)), 0)
	if _raw == 0:
		return 0
	var _res: int = get_actor_reserved_stock(_state, _actor_id, _uid)
	return maxi(_raw - _res, 0)


static func get_node_in_transit_qty(_state: Dictionary, _loc: String, _uid: String) -> int:
	var _sum: int = 0
	if _state.has("partnership"):
		var shipment: Dictionary = _state.partnership.get("active", {})
		if shipment.get("phase") == "road" and shipment.dest == _loc and shipment.uid == _uid:
			_sum += int(shipment.qty)
	for _tr in _state.get("in_transit", []):
		if _tr is Dictionary and str(_tr.get("to", "")) == _loc and str(_tr.get("goods_uid", "")) == _uid:
			_sum += maxi(int(_tr.get("qty", 0)), 0)
	return _sum


static func get_node_pickup_ready_qty(_state: Dictionary, _loc: String, _uid: String) -> int:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return 0
	var _pr = _s2.get("pickup_ready")
	if not (_pr is Dictionary) or not _pr.has(_loc):
		return 0
	var _sum: int = 0
	var _by_bidder = _pr[_loc]
	if _by_bidder is Dictionary:
		for _bidder_id in _by_bidder.keys():
			var _gmap = _by_bidder[_bidder_id]
			if _gmap is Dictionary:
				_sum += maxi(int(_gmap.get(_uid, 0)), 0)
	return _sum


static func record_real_arrival_event(_state: Dictionary, _loc: String, _uid: String, _qty: int, _day: int) -> void:
	if _loc == "" or _uid == "" or _qty <= 0:
		return
	var _rt: Dictionary = _ensure_rt(_state)
	var _ev: Dictionary = _ensure_sub_dict(_rt, "ev")
	if not (_ev.get(_loc) is Dictionary):
		_ev[_loc] = {}
	_ev[_loc][_uid] = [_day, _qty]


static func get_arrival_event_note(_state: Dictionary, _loc: String, _uid: String, _today: int) -> String:
	var _rt: Dictionary = _get_rt(_state)
	var _ev = _rt.get("ev")
	if not (_ev is Dictionary) or not _ev.has(_loc):
		return ""
	var _lmap = _ev[_loc]
	if not (_lmap is Dictionary) or not _lmap.has(_uid):
		return ""
	var _rec = _lmap[_uid]
	var _aday: int = -999
	if _rec is Array and _rec.size() >= 1:
		_aday = int(_rec[0])
	elif _rec is Dictionary:
		_aday = int(_rec.get("day", -999))
	else:
		return ""
	var _diff: int = _today - _aday
	if _diff < 0 or _diff > 2:
		return ""
	var _gname: String = str(C.GOODS_LABEL.get(_uid, _uid))
	if _diff == 0:
		return "送%s的车今日进城" % _gname
	if _diff == 1:
		return "送%s的车昨天进城" % _gname
	return "送%s的车前天进城" % _gname


static func get_node_goods_ledger(_state: Dictionary, _loc: String, _uid: String) -> Dictionary:
	var _nodes: Dictionary = _state.get("nodes", {})
	if not _nodes.has(_loc):
		return {}
	var _node: Dictionary = _nodes[_loc]
	var _actors: Dictionary = _state.get("actors", {})
	var _today: int = int(_state.get("last_sim_day", 0))
	var _unit_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _loc, _uid)
	var _cur_bp: int = int(_node.get("price_bp", {}).get(_uid, C.BP_ONE))

	var _sellable: int = 0
	var _reserved: int = get_node_pickup_ready_qty(_state, _loc, _uid)
	for _aid: String in _actors.keys():
		var _a: Dictionary = _actors[_aid]
		if str(_a.get("loc", "")) != _loc or (_aid in C.CARRIER_ACTORS and not EconomyMarketBgUtils.carrier_available(_state, _aid)):
			continue
		var _raw: int = maxi(int(_a.get("stock", {}).get(_uid, 0)), 0)
		var _ares: int = get_actor_reserved_stock(_state, _aid, _uid)
		_sellable += maxi(_raw - _ares, 0)
		_reserved += _ares

	var _in_transit: int = get_node_in_transit_qty(_state, _loc, _uid)
	var _deferred: int = maxi(int(_node.get("deferred_need", {}).get(_uid, 0)), 0)
	var _real_shortage: int = 0
	var _payable_demand: int = 0
	var _buyer_budget: int = 0
	var _buyers: Array = EconomyMarketBgUtils._get_local_buyers_for(_loc, _uid)
	for _bid in _buyers:
		var _bid_s: String = str(_bid)
		if not _actors.has(_bid_s):
			continue
		var _b: Dictionary = _actors[_bid_s]
		var _demand := EconomyMarketBgUtils.get_buyer_demand(_state, _bid_s, _b, _loc, _uid, _unit_price)
		_real_shortage += int(_demand.need)
		_buyer_budget += int(_demand.spendable)
		_payable_demand += int(_demand.payable)
	_real_shortage = maxi(_real_shortage, _deferred)

	var _rt: Dictionary = _get_rt(_state)
	var _prev_bp: int = _cur_bp
	var _reason_code: int = REASON_STABLE
	var change := _price_change(_rt, _loc, _uid)
	if change.x > 0:
		_prev_bp = change.x
		_reason_code = change.y
	var _ref: int = int(C.REF_PRICE.get(_uid, 100))
	var _last_unit_price: int = maxi(int(round(float(_ref) * float(_prev_bp) / float(C.BP_ONE))), 1)
	var _arrival_note: String = get_arrival_event_note(_state, _loc, _uid, _today)
	var _reason: String = _decode_price_reason(_reason_code, _arrival_note)

	return {
		"loc": _loc,
		"goods_uid": _uid,
		"label": str(C.GOODS_LABEL.get(_uid, _uid)),
		"sellable_qty": _sellable,
		"reserved_qty": _reserved,
		"in_transit_qty": _in_transit,
		"real_shortage": _real_shortage,
		"payable_demand": _payable_demand,
		"buyer_budget": _buyer_budget,
		"recent_traded": maxi(int(_node.get("daily_traded", {}).get(_uid, 0)), 0),
		"unit_price": _unit_price,
		"last_unit_price": _last_unit_price,
		"price_bp": _cur_bp,
		"last_price_bp": _prev_bp,
		"price_reason": _reason,
		"quote_day": _today,
		"arrival_note": _arrival_note,
	}


# 被挤掉的买家下一步行动：本地买不到时寻访有余货的邻城，保留可追踪记录
static func record_displaced_buyer_if_squeezed(_state: Dictionary, _loc: String, _uid: String, _day: int) -> Dictionary:
	var _ledger: Dictionary = get_node_goods_ledger(_state, _loc, _uid)
	if _ledger.is_empty():
		return {}
	if int(_ledger.get("sellable_qty", 0)) > 0 or int(_ledger.get("payable_demand", 0)) <= 0:
		return {}
	var _buyers: Array = EconomyMarketBgUtils._get_local_buyers_for(_loc, _uid)
	var _buyer_id: String = str(_buyers[0]) if not _buyers.is_empty() else ""
	if _buyer_id == "":
		return {}

	var _alt_loc: String = ""
	var _alt_best_price: int = 999999
	for _n in C.CITY_NEIGHBORS.get(_loc, []):
		var _nloc: String = str(_n)
		if not _state.get("nodes", {}).has(_nloc):
			continue
		var _n_primary: String = str(C.NODE_PRIMARY_ACTOR.get(_nloc, ""))
		if _n_primary != "" and get_sellable_stock(_state, _n_primary, _uid) > 0:
			var _np: int = EconomyMarketBgUtils.get_node_unit_price(_state, _nloc, _uid)
			if _np < _alt_best_price:
				_alt_best_price = _np
				_alt_loc = _nloc

	var _action: String = "seek_alternative_source" if _alt_loc != "" else "wait_next_supply"
	var _rec: Dictionary = {
		"buyer_id": _buyer_id,
		"loc": _loc,
		"goods_uid": _uid,
		"day": _day,
		"action": _action,
		"alt_loc": _alt_loc,
		"payable_demand": int(_ledger.get("payable_demand", 0)),
	}
	var _rt: Dictionary = _ensure_rt(_state)
	var _list: Array = _ensure_sub_array(_rt, "db")
	for _i in range(_list.size() - 1, -1, -1):
		var _old = _list[_i]
		if _old is Dictionary and str(_old.get("buyer_id", "")) == _buyer_id and str(_old.get("goods_uid", "")) == _uid:
			_list.remove_at(_i)
	_list.append(_rec)
	while _list.size() > 3:
		_list.pop_front()
	return _rec


static func get_displaced_buyer_records(_state: Dictionary, _loc: String = "", _uid: String = "") -> Array:
	var _rt: Dictionary = _get_rt(_state)
	if _rt.is_empty():
		return []
	var _res: Array = []
	for _r in _rt.get("db", []):
		if not (_r is Dictionary):
			continue
		if _loc != "" and str(_r.get("loc", "")) != _loc:
			continue
		if _uid != "" and str(_r.get("goods_uid", "")) != _uid:
			continue
		_res.append(_r.duplicate(true))
	return _res


# ------------------------------------------------------------------ 2. 价格可解释调整 + 防套利 + 脚本/Rust 一致性

# 与 native/crowd/src/lib.rs: world_prices 完全一致的 GDScript 整数路径
static func compute_prices_gdscript(_rows: PackedInt64Array, _low: int, _high: int, _step: int) -> PackedInt64Array:
	var _out := PackedInt64Array()
	if _rows.size() % 6 != 0 or _low > _high or _step < 0:
		return _out
	var _i: int = 0
	while _i < _rows.size():
		var _base: int = _rows[_i]
		var _target: int = _rows[_i + 1]
		var _supply: int = _rows[_i + 2]
		var _deferred: int = _rows[_i + 3]
		var _cash_adj: int = _rows[_i + 4]
		var _cur: int = _rows[_i + 5]
		var _glut: int = -550 if _supply >= 10 else 0
		var _goal: int = clampi(
			_base + clampi((_target - _supply) * 420, -2000, 2200) + mini(_deferred * 360, 1800) + _cash_adj + _glut,
			_low, _high
		)
		var _next: int = clampi(_cur + clampi(_goal - _cur, -_step, _step), _low, _high)
		_out.append(_next)
		_i += 6
	return _out


static func verify_gdscript_rust_price_parity(_rows: PackedInt64Array, _low: int, _high: int, _step: int) -> Dictionary:
	var _gd: PackedInt64Array = compute_prices_gdscript(_rows, _low, _high, _step)
	var _has_rust: bool = GlobalLocationData.world_math != null and GlobalLocationData.world_math.has_method("world_prices")
	if not _has_rust:
		return {"has_rust": false, "match": false, "count": _gd.size(), "gd": _gd, "rust": PackedInt64Array()}
	var _rs: PackedInt64Array = GlobalLocationData.world_math.world_prices(_rows, _low, _high, _step)
	var _eq: bool = _gd.size() == _rs.size()
	if _eq:
		for _i in range(_gd.size()):
			if _gd[_i] != _rs[_i]:
				_eq = false
				break
	return {"has_rust": true, "match": _eq, "count": _gd.size(), "gd": _gd, "rust": _rs}


static func snapshot_prev_prices_before_step4(_state: Dictionary) -> void:
	_step4_prev_bp_snap.clear()
	var _nodes: Dictionary = _state.get("nodes", {})
	for _loc: String in C.ALL_NODES:
		if not _nodes.has(_loc):
			continue
		var _bp_map: Dictionary = _nodes[_loc].get("price_bp", {})
		_step4_prev_bp_snap[_loc] = _bp_map.duplicate()


# 每城按核心商品顺序成对保存旧价、原因。零价表示无变化，兼容旧档按商品名分项存储。
static func _price_change(rt: Dictionary, loc: String, uid: String) -> Vector2i:
	var row = rt.get("px", {}).get(loc)
	if row is Dictionary:
		var entry = row.get(uid)
		if entry is Array and entry.size() >= 2:
			return Vector2i(entry[0], entry[1])
	elif row is PackedInt32Array or row is Array:
		var offset := _goods_index(uid) * 2
		if offset >= 0 and offset + 1 < row.size():
			return Vector2i(row[offset], row[offset + 1])
	return Vector2i.ZERO


static func update_price_reasons_after_step4(_state: Dictionary, _day: int, supply: Dictionary = {}) -> void:
	var _nodes: Dictionary = _state.get("nodes", {})
	var _new_px: Dictionary = {}
	var events: Dictionary = _get_rt(_state).get("ev", {})
	for _loc: String in C.ALL_NODES:
		if not _nodes.has(_loc):
			continue
		var _node: Dictionary = _nodes[_loc]
		var _bp_map: Dictionary = _node.get("price_bp", {})
		var _last_sup: Dictionary = supply.get(_loc, _node.get("last_supply", {}))
		var _def_map: Dictionary = _node.get("deferred_need", {})
		var _cash: int = EconomyMarketBgUtils._get_location_consumer_cash(_state, _loc)
		var _loc_px := PackedInt32Array()
		var old_prices: Dictionary = _step4_prev_bp_snap.get(_loc, {})
		var arrivals: Dictionary = events.get(_loc, {})
		for _uid: String in C.CORE_GOODS:
			var _cur: int = int(_bp_map.get(_uid, C.BP_ONE))
			var _old: int = int(old_prices.get(_uid, _cur))
			var _delta: int = _cur - _old
			var _sup: int = int(_last_sup.get(_uid, 0))
			var _def: int = int(_def_map.get(_uid, 0))
			var _arr_note := get_arrival_event_note(_state, _loc, _uid, _day) if arrivals.has(_uid) else ""
			var _rcode: int = REASON_STABLE
			if _delta > 0:
				if _def > 0:
					_rcode = REASON_SHORTAGE_UP
				elif _sup <= 1:
					_rcode = REASON_LOW_STOCK_UP
				else:
					_rcode = REASON_DEMAND_UP
			elif _delta < 0:
				if _arr_note != "":
					_rcode = REASON_ARRIVAL_DOWN
				elif _sup >= 10:
					_rcode = REASON_GLUT_DOWN
				elif _cash < 500:
					_rcode = REASON_LOW_CASH_DOWN
				else:
					_rcode = REASON_SUPPLY_DOWN
			elif _arr_note != "":
				_rcode = REASON_ARRIVAL_FLAT
			if _delta != 0 or _rcode != REASON_STABLE:
				if _loc_px.is_empty():
					_loc_px.resize(C.CORE_GOODS.size() * 2)
				var offset := _goods_index(_uid) * 2
				_loc_px[offset] = _old
				_loc_px[offset + 1] = _rcode
		if not _loc_px.is_empty():
			_new_px[_loc] = _loc_px
	_step4_prev_bp_snap.clear()
	if not _new_px.is_empty():
		var _rt: Dictionary = _ensure_rt(_state)
		_rt["px"] = _new_px
	else:
		var _rt_old: Dictionary = _get_rt(_state)
		if not _rt_old.is_empty():
			_rt_old.erase("px")
	prune_stage2_runtime(_state, _day)


# 玩家杂货铺买卖对称阻尼回流：同日买空后立即倒卖绝不抬价套利
static func apply_player_grocery_trade_damped(
	_state: Dictionary, _node_code: String, _actor: Dictionary, _node: Dictionary,
	_sold_map: Dictionary, _bought_map: Dictionary, _today: int
) -> void:
	var _rt: Dictionary = _ensure_rt(_state)
	var _dpt: Dictionary = _ensure_sub_dict(_rt, "dpt")
	var _prev_day: int = int(_dpt.get("day", -1))
	if _prev_day != _today:
		var _carry_net: Dictionary = {}
		# 隔日保留 50% 交易冲击热度（防「今天买空、明天零点清零立刻原价倒手」套利），隔 2 天以上清零
		if _prev_day >= 0 and _today == _prev_day + 1 and (_dpt.get("net_buy") is Dictionary):
			for _k_loc in _dpt["net_buy"].keys():
				var _sub = _dpt["net_buy"][_k_loc]
				if _sub is Dictionary:
					var _decayed: Dictionary = {}
					for _k_uid in _sub.keys():
						var _v: int = int(_sub[_k_uid])
						# 单单位冲击跨日即归零，避免每日进城时 ±1 永久锁定；大额冲击保留 50% 阻尼并在数日内自然归零
						var _nv: int = int(_v / 2) if abs(_v) > 1 else 0
						if _nv != 0:
							_decayed[_k_uid] = _nv
					if not _decayed.is_empty():
						_carry_net[_k_loc] = _decayed
		_dpt.clear()
		_dpt["day"] = _today
		_dpt["base_bp"] = {}
		_dpt["net_buy"] = _carry_net
	var _base_by_loc: Dictionary = _dpt["base_bp"]
	var _net_by_loc: Dictionary = _dpt["net_buy"]
	if not (_base_by_loc.get(_node_code) is Dictionary):
		_base_by_loc[_node_code] = {}
	if not (_net_by_loc.get(_node_code) is Dictionary):
		_net_by_loc[_node_code] = {}

	var _ps: Dictionary = _state["stats"]["player_net_sold"]
	var _bp_map: Dictionary = _node["price_bp"]
	for _uid: String in C.CORE_GOODS:
		var _sold: int = maxi(int(_sold_map.get(_uid, 0)), 0)
		var _bought: int = maxi(int(_bought_map.get(_uid, 0)), 0)
		if _sold <= 0 and _bought <= 0:
			continue
		if not _base_by_loc[_node_code].has(_uid):
			_base_by_loc[_node_code][_uid] = int(_bp_map.get(_uid, C.BP_ONE))
		var _base_bp: int = int(_base_by_loc[_node_code][_uid])
		var _prev_net: int = int(_net_by_loc[_node_code].get(_uid, 0))

		# 货架可能多于后台可售量。同日转卖时，先抵消此前只从货架买走的部分。
		var _extra: Dictionary = _ensure_sub_dict(_dpt, "shelf_only")
		var _shelf: Dictionary = _ensure_sub_dict(_extra, _node_code)
		var _offset: int = mini(_sold, int(_shelf.get(_uid, 0)))
		if _offset > 0:
			_shelf[_uid] -= _offset
		var _incoming: int = _sold - _offset
		if _incoming > 0:
			EconomyMarketBgUtils._add_stock(_actor, _uid, _incoming)
			_ps[_uid] = int(_ps.get(_uid, 0)) + _incoming
			EconomyMarketBgUtils._record_node_traded(_node, _uid, _incoming)
		if _bought > 0:
			var _sellable: int = get_sellable_stock(_state, str(C.NODE_PRIMARY_ACTOR.get(_node_code, "")), _uid)
			var _take: int = mini(_bought, _sellable)
			if _take < _bought:
				_shelf[_uid] = int(_shelf.get(_uid, 0)) + _bought - _take
			if _take > 0:
				EconomyMarketBgUtils._move_stock_out_only(_actor, _uid, _take)
				_ps[_uid] = int(_ps.get(_uid, 0)) - _take
				EconomyMarketBgUtils._record_node_traded(_node, _uid, _take)

		var _new_net: int = _prev_net + _bought - _sold
		_net_by_loc[_node_code][_uid] = _new_net
		var _delta_bp: int = 0
		if _new_net > 0:
			_delta_bp = mini(_new_net * PLAYER_BUY_BP_PER_UNIT, PLAYER_BUY_BP_MAX)
		elif _new_net < 0:
			_delta_bp = -mini((-_new_net) * PLAYER_SELL_BP_PER_UNIT, PLAYER_SELL_BP_MAX)
		# 同日净买入归零或转负时，价格不得高于交易前基准（杜绝买空倒卖抬价）
		_bp_map[_uid] = clampi(_base_bp + _delta_bp, C.PRICE_BP_MIN, C.PRICE_BP_MAX)

		if _bought > 0:
			record_displaced_buyer_if_squeezed(_state, _node_code, _uid, _today)


# ------------------------------------------------------------------ 3. 跨区全成本决策与消息滞后

static func _goods_index(_uid: String) -> int:
	return C.CORE_GOODS.find(_uid)


static func record_carrier_observed_quote(
	_state: Dictionary, _carrier_id: String, _loc: String, _uid: String, _unit_price: int, _day: int
) -> void:
	var _gidx: int = _goods_index(_uid)
	if _gidx < 0:
		return
	var quotes := _ensure_sub_dict(_ensure_rt(_state), "cq")
	var row := _observation_row(quotes, _carrier_id, _loc, _day)
	if not row.is_empty():
		row[_gidx + 1] = _unit_price


# 一次记录整城报价。单品见闻使用相同的日期和淘汰规则。
static func record_local_market(state: Dictionary, day: int) -> void:
	var quotes := _ensure_sub_dict(_ensure_rt(state), "cq")
	for id in C.CARRIER_ACTORS:
		var loc := str(state.actors.get(id, {}).get("loc", ""))
		if not state.nodes.has(loc) or not EconomyMarketBgUtils.carrier_available(state, id):
			continue
		var row := _observation_row(quotes, id, loc, day)
		if row.is_empty():
			continue
		for i in C.CORE_GOODS.size():
			row[i + 1] = EconomyMarketBgUtils.get_node_unit_price(state, loc, C.CORE_GOODS[i])


static func _observation_row(quotes: Dictionary, id: String, loc: String, day: int) -> Array:
	var _cmap := _ensure_sub_dict(quotes, id)
	var row = _cmap.get(loc)
	if row is Array and row.size() == C.CORE_GOODS.size() + 1:
		if day < int(row[0]):
			return []
		if day == int(row[0]):
			return row
	# 跨日只看到一件货时，其他旧价不得刷新到今天。
	row = []
	row.resize(C.CORE_GOODS.size() + 1)
	row.fill(0)
	row[0] = day
	_cmap[loc] = row
	# 每个商队最多保留最近到访的 2 个地点见闻，防止存档膨胀
	while _cmap.size() > 2:
		var _oldest_loc: String = ""
		var _oldest_day: int = 999999999
		for _kl in _cmap.keys():
			var _r = _cmap[_kl]
			var _d: int = int(_r[0]) if (_r is Array and _r.size() >= 1) else -1
			if _d < _oldest_day:
				_oldest_day = _d
				_oldest_loc = str(_kl)
		if _oldest_loc != "":
			_cmap.erase(_oldest_loc)
		else:
			break
	return row


# 开市前封存上一轮结市价和可付件数。只保留一张全区价单，不能从当天库存反推外地买盘。
static func publish_closing_quotes(state: Dictionary, day: int) -> void:
	var bulletin := PackedInt32Array([day])
	var demand := {}
	for loc in C.ALL_NODES:
		for uid in C.CORE_GOODS:
			var bid := EconomyMarketBgUtils.wholesale_terms(state, loc, uid, demand)
			bulletin.append(bid.x)
			bulletin.append(bid.y)
	_ensure_rt(state)["close"] = bulletin


static var _node_idx_cache: Dictionary = {}
static var _goods_idx_cache: Dictionary = {}

static func _ensure_idx_caches() -> void:
	if _node_idx_cache.is_empty():
		for i in C.ALL_NODES.size():
			_node_idx_cache[C.ALL_NODES[i]] = i
		for j in C.CORE_GOODS.size():
			_goods_idx_cache[C.CORE_GOODS[j]] = j


static func route_quote(state: Dictionary, carrier: String, origin: String, dest: String, uid: String, today: int, min_net_price: int = 0) -> Dictionary:
	if _node_idx_cache.is_empty():
		_ensure_idx_caches()
	var rt := _get_rt(state)
	var quotes = rt.get("close")
	var index: int = int(_node_idx_cache.get(dest, -1))
	var g: int = int(_goods_idx_cache.get(uid, -1))
	var offset := 1 + 2 * (index * C.CORE_GOODS.size() + g)
	if index < 0 or g < 0 or not (quotes is PackedInt32Array or quotes is Array) or quotes.size() <= offset + 1:
		return {}
	var age := today - int(quotes[0])
	if age <= 0 or age > 7 or int(quotes[offset + 1]) <= 0:
		return {}
	var price := int(quotes[offset])
	var days := EconomyMarketBgUtils._get_route_days(origin, dest)
	# 亲历报价优先于更旧的转述。未经证实的异地消息另计传递时间。
	var row = rt.get("cq", {}).get(carrier, {}).get(dest)
	if row is Array and row.size() > g + 1 and int(row[g + 1]) > 0 and today - int(row[0]) <= age + days:
		price = int(row[g + 1])
		age = maxi(today - int(row[0]), 1)
	else:
		age += maxi(days - 1, 0)
	var discount := mini(age * STALE_QUOTE_UNIT_DISCOUNT_PER_DAY, STALE_QUOTE_MAX_DISCOUNT)
	if min_net_price > 0 and price - discount < min_net_price:
		return {}
	# 扣除已公开在途货批，避免多家反复追逐同一笔历史缺口。
	var remaining := int(quotes[offset + 1]) - get_node_in_transit_qty(state, dest, uid)
	if remaining <= 0:
		return {}
	return {"price": price, "qty": remaining, "discount": discount, "age": age}


# 不得读取尚未传回的异地实时买单：异地价格优先读商队已知旧报价或按路程滞后折算
static func get_carrier_known_price_info(
	_state: Dictionary, _carrier_id: String, _cur_loc: String, _target_loc: String, _uid: String, _today: int
) -> Dictionary:
	if _target_loc == _cur_loc and EconomyMarketBgUtils.carrier_available(_state, _carrier_id):
		return {
			"price": EconomyMarketBgUtils.get_node_unit_price(_state, _target_loc, _uid),
			"age_days": 0,
			"is_live": true,
		}
	var _gidx: int = _goods_index(_uid)
	var _rt: Dictionary = _get_rt(_state)
	if _gidx >= 0 and not _rt.is_empty():
		var _cq = _rt.get("cq", {}).get(_carrier_id, {})
		if _cq is Dictionary and _cq.has(_target_loc) and _cq[_target_loc] is Array:
			var _row: Array = _cq[_target_loc]
			if _row.size() > _gidx + 1 and int(_row[_gidx + 1]) > 0:
				var _age: int = maxi(_today - int(_row[0]), 1)
				return {"price": int(_row[_gidx + 1]), "age_days": _age, "is_live": false}
	# 无直接见闻时，只允许读取上一轮滞后基准价（按路程天数标记过期，禁止读取当日实时异地急单）
	var _route_days: int = EconomyMarketBgUtils._get_route_days(_cur_loc, _target_loc)
	var _ref: int = int(C.REF_PRICE.get(_uid, 100))
	# 没有上一轮报价时只能按基准价估算，不能偷读异地当天价格。
	var _prev_bp: int = C.BP_ONE
	var change := _price_change(_rt, _target_loc, _uid)
	if change.x > 0:
		_prev_bp = change.x
	var _lag_price: int = maxi(int(round(float(_ref) * float(_prev_bp) / float(C.BP_ONE))), 1)
	return {"price": _lag_price, "age_days": maxi(_route_days, 1), "is_live": false}


# 跨区选择：比较留在本地、去甲城、去乙城的预期净收入与占用天数（后台单程托运含采购、装运、维修、风险和消息过期）
static func evaluate_cross_region_decision(_state: Dictionary, _carrier_id: String, _carrier: Dictionary, _today: int, include_candidates: bool = true) -> Dictionary:
	var _actors: Dictionary = _state.get("actors", {})
	var _min_margin: int = int(_carrier.get("min_margin", 10))
	var _served: Array = C.CARRIER_SERVED_NODES.get(_carrier_id, C.ALL_NODES)
	var _cur_loc: String = str(_carrier.get("loc", C.LOC_KRISTALA))
	var _home_city: String = str(C.CARRIER_HOME_CITY.get(_carrier_id, C.LOC_KRISTALA))
	var _cap: int = maxi(EconomyMarketBgUtils.carrier_load_limit(_carrier), 1)

	# 方案 0：留在本地的预期净收入（若有现货且本地有买方）
	var _local_net: int = 0
	for _uid_l: String in C.CORE_GOODS:
		var _held: int = maxi(int(_carrier.get("stock", {}).get(_uid_l, 0)), 0)
		if _held > 0 and EconomyMarketBgUtils._has_willing_buyer_at(_state, _cur_loc, _uid_l):
			_local_net += _held * 8

	var _funds := EconomyMarketPilot1AUtils.get_actor_spendable_cash(_carrier)
	var _budget := maxi(_funds - int(_carrier.get("safety_cash", C.CARRIER_SAFETY_CASH)), 0)
	var _candidates: Array = []
	var _best_plan: Dictionary = {}
	var _best_score: int = -999999
	# 只求最优路线时，先按最低运费和满载分摊修理费排除不可能达标的报价。
	# 关税和风险均非负。界面要求完整候选列表时不做预筛。
	var _repair_wear_total := C.CART_REPAIR_FEE * C.CART_WEAR_PER_TRIP / 48
	var floor_margin := maxi(1, _min_margin) + mini(C.PORTER_WAGE_PER_UNIT_SHORT, C.PORTER_WAGE_PER_UNIT_LONG)
	floor_margin += _repair_wear_total / _cap

	# 只预筛昨天确实有买盘的地点。沿用原候选顺序与见闻，不能用异地现货预知机会。
	if _node_idx_cache.is_empty():
		_ensure_idx_caches()
	var closing = _get_rt(_state).get("close")
	var indexed: bool = (closing is PackedInt32Array or closing is Array) and closing.size() == 1 + 2 * C.ALL_NODES.size() * C.CORE_GOODS.size()
	var holds: Dictionary = _state.get(STAGE2_KEY, {}).get("reserved_stock", {})
	for _src: Dictionary in C.ROUTE_SOURCES:
		var _src_loc: String = str(_src["loc"])
		if not (_src_loc in _served):
			continue
		var _src_actor_id: String = str(_src["actor"])
		if not _actors.has(_src_actor_id):
			continue
		var _keep: int = int(_src["keep"])
		var stock: Dictionary = _actors[_src_actor_id].stock
		var reserved: Dictionary = holds.get(_src_actor_id, {})
		for _uid: String in _src["goods"]:
			var _avail: int = int(stock.get(_uid, 0)) - maxi(0, int(reserved.get(_uid, 0))) - _keep
			if _avail <= 0:
				continue
			var _buy_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _src_loc, _uid)
			var column := 2 + 2 * int(_goods_idx_cache[_uid])
			for _dloc: String in _served:
				if _dloc == _src_loc:
					continue
				if indexed and closing[column + 2 * C.CORE_GOODS.size() * int(_node_idx_cache[_dloc])] <= 0:
					continue
				var _qinfo := route_quote(_state, _carrier_id, _src_loc, _dloc, _uid, _today, 0 if include_candidates else _buy_price + floor_margin)
				if _qinfo.is_empty():
					continue
				if EconomyMarketPilot1BUtils.is_carrier_route_in_cooldown(_state, _carrier_id, _src_loc, _dloc, _today):
					continue
				var _te: Dictionary = Stage6Utils.get_live_route_trade_effect(_state, _src_loc, _dloc, _uid, _buy_price, _today, false)
				if bool(_te.get("blocked", false)):
					continue
				var _days: int = EconomyMarketBgUtils._get_route_days(_src_loc, _dloc, _state)
				var _stale_disc := int(_qinfo.discount)
				var _eff_sell_price := maxi(int(_qinfo.price) - _stale_disc, 1)
				var _porter_unit := EconomyMarketBgUtils._get_porter_unit_fee(_days)
				var _tariff_unit: int = maxi(int(_te.get("tariff_per_unit", 0)), 0)
				var _outlay := _buy_price + _porter_unit + _tariff_unit
				var _affordable := _budget / _outlay
				if _affordable == 0:
					_affordable = mini(2, maxi(_funds - 80, 0) / _outlay)
				var _batch_qty := mini(mini(_avail, _cap), mini(int(_qinfo.qty), _affordable))
				if _batch_qty <= 0:
					continue
				# 后台为单程托运，不预支未成交的返程收益。每趟分摊实际车轴修理费。
				var _risk_penalty := _estimate_route_risk_penalty(_state, _dloc)
				var _raid_cut_pct: int = Stage5Utils.get_route_raid_reduction_pct(_state, _src_loc, _dloc) if _risk_penalty > 0 else 0
				if _raid_cut_pct > 0 and _risk_penalty > 0:
					_risk_penalty = int(round(float(_risk_penalty) * float(100 - _raid_cut_pct) / 100.0))
				var _expected_net := (_eff_sell_price - _outlay) * _batch_qty - _repair_wear_total - _risk_penalty
				var _unit_margin: int = _expected_net / maxi(_batch_qty, 1)
				var _net_per_day: int = _expected_net / maxi(_days, 1)

				if include_candidates:
					_candidates.append({
						"from_loc": _src_loc,
						"to_loc": _dloc,
						"goods_uid": _uid,
						"days": _days,
						"expected_net": _expected_net,
						"net_per_day": _net_per_day,
						"return_cargo_net": 0,
						"stale_discount": _stale_disc,
						"risk_penalty": _risk_penalty,
						"tariff_per_unit": _tariff_unit,
					})

				if _unit_margin < _min_margin or _expected_net <= _local_net:
					continue
				var _home_bonus: int = 6 if _dloc == _home_city else 0
				var _score: int = _net_per_day * 10 + _expected_net + _home_bonus
				if _score > _best_score:
					_best_score = _score
					_best_plan = {
						"action": "dispatch",
						"from_actor": _src_actor_id,
						"from_loc": _src_loc,
						"to_loc": _dloc,
						"goods_uid": _uid,
						"buy_price": _buy_price,
						"sell_price": _eff_sell_price,
						"days": _days,
						"avail_qty": _batch_qty,
						"margin": _unit_margin,
						"expected_net": _expected_net,
						"net_per_day": _net_per_day,
						"return_cargo_net": 0,
						"stale_discount": _stale_disc,
						"risk_penalty": _risk_penalty,
						"tariff_per_unit": _tariff_unit,
						"levies": _te.get("levies", []),
						"tariff_polity_id": str(_te.get("tariff_polity_id", "")),
						"tariff_ctrl_loc": str(_te.get("control_location", _dloc)),
					}

	if _best_plan.is_empty():
		return {
			"action": "stay_local" if _local_net > 0 else "pause",
			"reason": "stay_local_better" if _local_net > 0 else "no_profitable_route",
			"local_net": _local_net,
			"candidates": _candidates,
		}
	_best_plan["local_net"] = _local_net
	_best_plan["candidates"] = _candidates
	return _best_plan


static func _estimate_route_risk_penalty(_state: Dictionary, _dest_loc: String) -> int:
	var _raids: int = int(_state.get("stats", {}).get("world_convoy_raids", 0))
	if _raids <= 0:
		return 0
	return mini(_raids * 6, 30)


# ------------------------------------------------------------------ 4. 换边收购 / 留价收购（第二阶段选用案例）

static func count_open_standing_bids_at(_state: Dictionary, _loc: String) -> int:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return 0
	var _cnt: int = 0
	for _b in _s2.get("standing_bids", []):
		if _b is Dictionary and str(_b.get("loc", "")) == _loc and str(_b.get("status", "")) == "open":
			_cnt += 1
	return _cnt


static func _get_bidder_cash(_state: Dictionary, _bidder_id: String) -> int:
	if _bidder_id == "player":
		return WSData.get_player_money()
	var _a = _state.get("actors", {}).get(_bidder_id)
	if _a is Dictionary:
		return EconomyMarketPilot1AUtils.get_actor_spendable_cash(_a)
	return 0


static func _deduct_bidder_cash(_state: Dictionary, _bidder_id: String, _amt: int) -> bool:
	if _amt <= 0:
		return true
	if _bidder_id == "player":
		if WSData.get_player_money() < _amt:
			return false
		if not WSData.update_money(-_amt, true):
			return false
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _amt
		return true
	var _a = _state.get("actors", {}).get(_bidder_id)
	if not (_a is Dictionary) or EconomyMarketPilot1AUtils.get_actor_spendable_cash(_a) < _amt:
		return false
	_a["cash"] = int(_a["cash"]) - _amt
	return true


static func _refund_bidder_cash(_state: Dictionary, _bidder_id: String, _amt: int) -> void:
	if _amt <= 0:
		return
	if _bidder_id == "player":
		WSData.update_money(_amt, true)
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) - _amt
		return
	var _a = _state.get("actors", {}).get(_bidder_id)
	if _a is Dictionary:
		_a["cash"] = int(_a.get("cash", 0)) + _amt


static func place_standing_bid(
	_state: Dictionary, _bidder_id: String, _loc: String, _goods_uid: String,
	_unit_price: int, _qty: int, _expire_day: int, _next_payday: int,
	_slot_cap: int = MAX_STANDING_SLOTS_PER_LOC, local_purchase: bool = false
) -> Dictionary:
	var _today: int = int(_state.get("last_sim_day", 0))
	if local_purchase:
		if _bidder_id != "player" or _loc.is_empty() or EconomyLocalDirectTradeUtils.current_trade_location() != _loc or not is_same(_state, WSData.economy_data.get(C.DATA_KEY)):
			return {"ok": false, "reason": "wrong_location"}
	elif not _state.get("nodes", {}).has(_loc):
		return {"ok": false, "reason": "invalid_args"}
	if _bidder_id == "" or not _goods_uid in C.CORE_GOODS or _unit_price <= 0 or _qty <= 0 or _expire_day < _today:
		return {"ok": false, "reason": "invalid_args"}
	var _used_slots: int = count_open_standing_bids_at(_state, _loc)
	if _used_slots >= _slot_cap:
		return {"ok": false, "reason": "counter_full", "used_slots": _used_slots, "slot_cap": _slot_cap}
	var slot := 1
	var occupied := {}
	for bid in _state.get(STAGE2_KEY, {}).get("standing_bids", []):
		if bid is Dictionary and bid.get("status") == "open" and bid.get("loc") == _loc:
			occupied[bid.get("counter_slot", 0)] = true
	while occupied.has(slot):
		slot += 1
	var _max_escrow: int = _unit_price * _qty
	if _get_bidder_cash(_state, _bidder_id) < _max_escrow:
		return {"ok": false, "reason": "insufficient_cash", "need": _max_escrow, "have": _get_bidder_cash(_state, _bidder_id)}
	if not _deduct_bidder_cash(_state, _bidder_id, _max_escrow):
		return {"ok": false, "reason": "deduct_failed"}

	var _s2: Dictionary = ensure_stage2_state(_state)
	var _seq: int = int(_s2.get("bid_seq", 1))
	_s2["bid_seq"] = _seq + 1
	var _bid_id: String = "bid_%04d" % _seq
	var _bid: Dictionary = {
		"bid_id": _bid_id,
		"seq_id": _seq,
		"bidder_id": _bidder_id,
		"loc": _loc,
		"goods_uid": _goods_uid,
		"unit_price": _unit_price,
		"qty": _qty,
		"filled_qty": 0,
		"escrow_cash": _max_escrow,
		"counter_slot": slot,
		"created_day": _today,
		"expire_day": _expire_day,
		"next_payday": _next_payday,
		"status": "open",
	}
	if local_purchase:
		_bid["local_purchase"] = true
	_ensure_sub_array(_s2, "standing_bids").append(_bid)
	return {
		"ok": true,
		"bid_id": _bid_id,
		"seq_id": _seq,
		"max_escrow": _max_escrow,
		"counter_slot": int(_bid["counter_slot"]),
		"expire_day": _expire_day,
		"pickup_loc": _loc,
		"next_payday": _next_payday,
		"available_cash_after": _get_bidder_cash(_state, _bidder_id),
	}


static func modify_standing_bid(
	_state: Dictionary, _bid_id: String, _current_loc: String, _new_unit_price: int, _new_qty: int, _today: int
) -> Dictionary:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return {"ok": false, "reason": "not_found"}
	for _b in _s2.get("standing_bids", []):
		if not (_b is Dictionary) or str(_b.get("bid_id", "")) != _bid_id:
			continue
		if str(_b.get("status", "")) != "open":
			return {"ok": false, "reason": "not_open"}
		if str(_b.get("loc", "")) != _current_loc:
			return {"ok": false, "reason": "wrong_location"}
		if _today > int(_b.get("expire_day", -1)):
			return {"ok": false, "reason": "expired"}
		var _filled: int = int(_b.get("filled_qty", 0))
		if _new_unit_price <= 0 or _new_qty < _filled or _new_qty <= 0:
			return {"ok": false, "reason": "invalid_qty_or_price"}
		var _rem_qty: int = _new_qty - _filled
		var _need_escrow: int = _rem_qty * _new_unit_price
		var _cur_escrow: int = int(_b.get("escrow_cash", 0))
		var _delta: int = _need_escrow - _cur_escrow
		var _bidder_id: String = str(_b.get("bidder_id", ""))
		if _delta > 0:
			if _get_bidder_cash(_state, _bidder_id) < _delta:
				# 改价失败：原报价与原排队顺序完全保留
				return {
					"ok": false,
					"reason": "insufficient_cash",
					"need_extra": _delta,
					"have": _get_bidder_cash(_state, _bidder_id),
					"kept_unit_price": int(_b["unit_price"]),
					"kept_seq_id": int(_b["seq_id"]),
				}
			if not _deduct_bidder_cash(_state, _bidder_id, _delta):
				return {"ok": false, "reason": "deduct_failed"}
		elif _delta < 0:
			_refund_bidder_cash(_state, _bidder_id, -_delta)
		_b["unit_price"] = _new_unit_price
		_b["qty"] = _new_qty
		_b["escrow_cash"] = _need_escrow
		if _rem_qty == 0:
			_b["status"] = "settled"
		return {
			"ok": true,
			"bid_id": _bid_id,
			"seq_id": int(_b["seq_id"]),
			"unit_price": _new_unit_price,
			"qty": _new_qty,
			"escrow_cash": _need_escrow,
			"available_cash_after": _get_bidder_cash(_state, _bidder_id),
		}
	return {"ok": false, "reason": "not_found"}


static func cancel_standing_bid(_state: Dictionary, _bid_id: String, _current_loc: String) -> Dictionary:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return {"ok": false, "reason": "not_found"}
	for _b in _s2.get("standing_bids", []):
		if not (_b is Dictionary) or str(_b.get("bid_id", "")) != _bid_id:
			continue
		if str(_b.get("status", "")) != "open":
			return {"ok": false, "reason": "already_closed"}
		if str(_b.get("loc", "")) != _current_loc:
			return {"ok": false, "reason": "wrong_location"}
		var _refund: int = maxi(int(_b.get("escrow_cash", 0)), 0)
		_b["escrow_cash"] = 0
		_b["status"] = "cancelled"
		_refund_bidder_cash(_state, str(_b.get("bidder_id", "")), _refund)
		return {"ok": true, "refund": _refund, "available_cash_after": _get_bidder_cash(_state, str(_b.get("bidder_id", "")))}
	return {"ok": false, "reason": "not_found"}


# 收市撮合：先兑现已签旧约，再按卖家净到手价降序 + 登记顺序(seq_id) + 稳定编号(bid_id) 升序成交
static func settle_standing_bids_at_close(
	_state: Dictionary, _loc: String, _goods_uid: String, _seller_id: String,
	_avail_qty: int, _today: int, _fee_per_unit: int = 0,
	_existing_contracts: Array = [], _close_unfilled: bool = true
) -> Dictionary:
	var _actors: Dictionary = _state.get("actors", {})
	if not _actors.has(_seller_id):
		return {"ok": false, "reason": "no_seller"}
	var _seller: Dictionary = _actors[_seller_id]
	if _seller.get("loc") != _loc or (_seller_id in C.CARRIER_ACTORS and not EconomyMarketBgUtils.carrier_available(_state, _seller_id)):
		return {"ok": false, "reason": "wrong_location"}
	var _left: int = mini(maxi(_avail_qty, 0), get_sellable_stock(_state, _seller_id, _goods_uid))
	return _match_seller(_state, _loc, _goods_uid, _seller_id, _seller, _left, _today, _fee_per_unit, _existing_contracts, _close_unfilled)


# 农户、商队和城内卖家共用同一队列。多户结算时，最后一家交完才退余款。
static func _match_seller(
	_state: Dictionary, _loc: String, _goods_uid: String, _seller_id: String, _seller: Dictionary,
	_left: int, _today: int, _fee_per_unit: int, _existing_contracts: Array, _close_unfilled: bool,
	floor_price: int = 0, defer_expiry: bool = false
) -> Dictionary:
	var _s2 := ensure_stage2_state(_state)
	var _actors: Dictionary = _state.actors
	_left = mini(_left, maxi(0, int(_seller.stock.get(_goods_uid, 0))))
	var _contract_filled: int = 0
	var _fills: Array = []

	# 1) 先兑现已签旧约
	for _c in _existing_contracts:
		if _left <= 0:
			break
		if not (_c is Dictionary):
			continue
		var filled := int(_c.get("filled_qty", 0))
		var _cqty: int = mini(_left, maxi(int(_c.get("qty", 0)) - filled, 0))
		var _cp: int = maxi(int(_c.get("unit_price", 0)), 0)
		var _cbidder: String = str(_c.get("bidder_id", ""))
		if _cqty <= 0 or _cp <= 0 or _cbidder == "" or _cbidder == _seller_id:
			continue
		if _deduct_bidder_cash(_state, _cbidder, _cqty * _cp):
			_seller["cash"] = int(_seller["cash"]) + _cqty * _cp
			EconomyMarketBgUtils._move_stock_out_only(_seller, _goods_uid, _cqty)
			_add_pickup_ready(_s2, _loc, _cbidder, _goods_uid, _cqty)
			_left -= _cqty
			_contract_filled += _cqty
			_c["filled_qty"] = filled + _cqty

	# 2) 收集本地该货有效留价单，按净到手降序、同价按 seq_id 升序、再按 bid_id 升序
	var _eligible: Array = []
	for _b in _s2.get("standing_bids", []):
		if not (_b is Dictionary):
			continue
		if str(_b.get("status", "")) != "open":
			continue
		if str(_b.get("loc", "")) != _loc or str(_b.get("goods_uid", "")) != _goods_uid:
			continue
		if _b.get("bidder_id") == _seller_id or int(_b.get("expire_day", -1)) < _today:
			continue
		if int(_b.get("unit_price", 0)) - _fee_per_unit < floor_price or int(_b.get("created_day", -1)) > _today:
			continue
		if int(_b.get("filled_qty", 0)) < int(_b.get("qty", 0)):
			_eligible.append(_b)

	_eligible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var _na: int = int(a.get("unit_price", 0)) - _fee_per_unit
		var _nb: int = int(b.get("unit_price", 0)) - _fee_per_unit
		if _na != _nb:
			return _na > _nb
		var _sa: int = int(a.get("seq_id", 0))
		var _sb: int = int(b.get("seq_id", 0))
		if _sa != _sb:
			return _sa < _sb
		return str(a.get("bid_id", "")) < str(b.get("bid_id", ""))
	)

	var _city_hh_id: String = EconomyMarketBgUtils._get_city_hh_for_loc(_loc)
	for _b2 in _eligible:
		if _left <= 0:
			break
		var _want: int = maxi(int(_b2.get("qty", 0)) - int(_b2.get("filled_qty", 0)), 0)
		var _take: int = mini(_left, _want)
		if _take <= 0:
			continue
		var _up: int = int(_b2.get("unit_price", 0))
		var _gross: int = _take * _up
		var _escrow_now: int = int(_b2.get("escrow_cash", 0))
		if _escrow_now < _gross:
			continue
		var _fee_total: int = mini(_take * maxi(_fee_per_unit, 0), _gross)
		var _seller_net: int = _gross - _fee_total
		_b2["escrow_cash"] = _escrow_now - _gross
		_b2["filled_qty"] = int(_b2.get("filled_qty", 0)) + _take
		_seller["cash"] = int(_seller["cash"]) + _seller_net
		if _fee_total > 0 and _actors.has(_city_hh_id):
			_actors[_city_hh_id]["cash"] = int(_actors[_city_hh_id]["cash"]) + _fee_total
		EconomyMarketBgUtils._move_stock_out_only(_seller, _goods_uid, _take)
		_add_pickup_ready(_s2, _loc, str(_b2.get("bidder_id", "")), _goods_uid, _take)
		_left -= _take
		_fills.append({
			"bid_id": str(_b2.get("bid_id", "")),
			"bidder_id": str(_b2.get("bidder_id", "")),
			"qty": _take,
			"unit_price": _up,
			"seller_net": _seller_net,
		})

	# 3) 收市解冻未用款（若到期或要求收市结清）
	var _refunds: Array = []
	for _b3 in _s2.get("standing_bids", []):
		if not (_b3 is Dictionary) or str(_b3.get("status", "")) != "open":
			continue
		if str(_b3.get("loc", "")) != _loc or str(_b3.get("goods_uid", "")) != _goods_uid:
			continue
		var _fully_filled: bool = int(_b3.get("filled_qty", 0)) >= int(_b3.get("qty", 0))
		if _close_unfilled or _fully_filled or (not defer_expiry and int(_b3.get("expire_day", -1)) <= _today):
			var _rem_escrow: int = maxi(int(_b3.get("escrow_cash", 0)), 0)
			_b3["escrow_cash"] = 0
			_b3["status"] = "settled"
			if _rem_escrow > 0:
				_refund_bidder_cash(_state, str(_b3.get("bidder_id", "")), _rem_escrow)
				_refunds.append({"bid_id": str(_b3.get("bid_id", "")), "bidder_id": str(_b3.get("bidder_id", "")), "refund": _rem_escrow})

	return {
		"ok": true,
		"contract_filled": _contract_filled,
		"fills": _fills,
		"refunds": _refunds,
		"remaining_seller_qty": _left,
	}


static func _add_pickup_ready(_s2: Dictionary, _loc: String, _bidder_id: String, _uid: String, _qty: int) -> void:
	if _qty <= 0:
		return
	var _pr: Dictionary = _ensure_sub_dict(_s2, "pickup_ready")
	if not (_pr.get(_loc) is Dictionary):
		_pr[_loc] = {}
	if not (_pr[_loc].get(_bidder_id) is Dictionary):
		_pr[_loc][_bidder_id] = {}
	_pr[_loc][_bidder_id][_uid] = int(_pr[_loc][_bidder_id].get(_uid, 0)) + _qty


static func pickup_standing_bid_goods(_state: Dictionary, _bidder_id: String, _loc: String, _goods_uid: String, limit: int = -1) -> Dictionary:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary) or not (_s2.get("pickup_ready") is Dictionary):
		return {"ok": false, "qty": 0, "paid": 0}
	var _pr: Dictionary = _s2["pickup_ready"]
	if not _pr.has(_loc) or not (_pr[_loc] is Dictionary) or not _pr[_loc].has(_bidder_id):
		return {"ok": false, "qty": 0, "paid": 0}
	var _gmap: Dictionary = _pr[_loc][_bidder_id]
	var waiting := maxi(int(_gmap.get(_goods_uid, 0)), 0)
	var _qty := waiting if limit < 0 else mini(limit, waiting)
	if _qty <= 0:
		return {"ok": false, "qty": 0, "paid": 0}
	# 先确认接收方可写并完成转移，之后才能清掉柜台记录。
	if _bidder_id == "player":
		var current: String = GlobalTempData.get_current_location_code()
		if current != _loc:
			return {"ok": false, "reason": "wrong_location", "qty": 0, "paid": 0}
		if not (WSData.player_data.get("goods") is Array):
			return {"ok": false, "reason": "bag_unavailable", "qty": 0, "paid": 0}
		var before := EconomyMarketBgUtils._count_bag_goods(_goods_uid)
		var original: Array = WSData.get_player_goods()
		EconomyMarketBgUtils._add_goods_to_bag(_goods_uid, _qty)
		if EconomyMarketBgUtils._count_bag_goods(_goods_uid) != before + _qty:
			WSData.save_my_goods(original)
			return {"ok": false, "reason": "bag_write_failed", "qty": 0, "paid": 0}
		var _ps: Dictionary = _state["stats"]["player_net_sold"]
		_ps[_goods_uid] = int(_ps.get(_goods_uid, 0)) - _qty
	elif _state.get("actors", {}).has(_bidder_id):
		EconomyMarketBgUtils._add_stock(_state["actors"][_bidder_id], _goods_uid, _qty)
	else:
		return {"ok": false, "reason": "missing_bidder", "qty": 0, "paid": 0}
	if waiting > _qty:
		_gmap[_goods_uid] = waiting - _qty
	else:
		_gmap.erase(_goods_uid)
	if _gmap.is_empty():
		_pr[_loc].erase(_bidder_id)
	if _pr[_loc].is_empty():
		_pr.erase(_loc)
	if _pr.is_empty():
		_s2.erase("pickup_ready")

	return {"ok": true, "qty": _qty, "paid": 0}


static func can_buy_spot_cheaper(_state: Dictionary, _loc: String, _goods_uid: String, _bid_unit_price: int) -> Dictionary:
	var _ledger: Dictionary = get_node_goods_ledger(_state, _loc, _goods_uid)
	if _ledger.is_empty():
		return {"cheaper_spot": false, "spot_price": 0, "sellable_qty": 0}
	var _spot_p: int = int(_ledger.get("unit_price", 0))
	var _sqty: int = int(_ledger.get("sellable_qty", 0))
	return {
		"cheaper_spot": _sqty > 0 and _spot_p > 0 and _spot_p < _bid_unit_price,
		"spot_price": _spot_p,
		"sellable_qty": _sqty,
	}


# 到期留价自动解冻（由 Step 1 每日调用，幂等）
static func settle_expired_standing_bids(_state: Dictionary, _day: int) -> void:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return
	for _b in _s2.get("standing_bids", []):
		if not (_b is Dictionary) or str(_b.get("status", "")) != "open":
			continue
		# 实地采购需在最后一个集日等所有农户交完货，由当地柜台当日收市结清。
		if not _b.get("local_purchase", false) and int(_b.get("expire_day", 999999)) < _day:
			var _rem: int = maxi(int(_b.get("escrow_cash", 0)), 0)
			_b["escrow_cash"] = 0
			_b["status"] = "expired"
			if _rem > 0:
				_refund_bidder_cash(_state, str(_b.get("bidder_id", "")), _rem)


# ------------------------------------------------------------------ 5. 守恒统计与存盘压实

static func get_stage2_extra_cash(_state: Dictionary) -> int:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return 0
	var _sum: int = 0
	for _b in _s2.get("standing_bids", []):
		if _b is Dictionary:
			_sum += maxi(int(_b.get("escrow_cash", 0)), 0)
	return _sum


static func get_stage2_extra_goods(_state: Dictionary) -> Dictionary:
	var _sum: Dictionary = {}
	for _uid: String in C.CORE_GOODS:
		_sum[_uid] = 0
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return _sum
	var _pr = _s2.get("pickup_ready")
	if _pr is Dictionary:
		for _loc in _pr.keys():
			var _by_b = _pr[_loc]
			if not (_by_b is Dictionary):
				continue
			for _bidder in _by_b.keys():
				var _gmap = _by_b[_bidder]
				if not (_gmap is Dictionary):
					continue
				for _uid2: String in C.CORE_GOODS:
					_sum[_uid2] = int(_sum[_uid2]) + maxi(int(_gmap.get(_uid2, 0)), 0)
	return _sum


static func check_stage2_negatives(_state: Dictionary) -> Array:
	var _neg: Array = []
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return _neg
	for _b in _s2.get("standing_bids", []):
		if _b is Dictionary and int(_b.get("escrow_cash", 0)) < 0:
			_neg.append("stage2.bid.%s.escrow" % str(_b.get("bid_id", "")))
	return _neg


# 每日轻量裁剪可过期运行时缓存，绝不删未结留价单、预留库存或待提实物
static func prune_stage2_runtime(_state: Dictionary, _today: int) -> void:
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return
	# 已结/已撤/已过期且 escrow=0 的留价单可回收
	var _bids = _s2.get("standing_bids")
	if _bids is Array:
		for _i in range(_bids.size() - 1, -1, -1):
			var _b = _bids[_i]
			if not (_b is Dictionary) or (str(_b.get("status", "")) != "open" and int(_b.get("escrow_cash", 0)) == 0):
				_bids.remove_at(_i)
		if _bids.is_empty():
			_s2.erase("standing_bids")
	var _rt = _s2.get("rt")
	if _rt is Dictionary:
		var _ev = _rt.get("ev")
		if _ev is Dictionary:
			for _loc in _ev.keys().duplicate():
				var _lmap = _ev[_loc]
				if _lmap is Dictionary:
					for _uid in _lmap.keys().duplicate():
						var _rec = _lmap[_uid]
						var _d: int = int(_rec[0]) if (_rec is Array and _rec.size() >= 1) else -999
						if _today - _d > 2:
							_lmap.erase(_uid)
					if _lmap.is_empty():
						_ev.erase(_loc)
			if _ev.is_empty():
				_rt.erase("ev")
		var _db = _rt.get("db")
		if _db is Array:
			for _j in range(_db.size() - 1, -1, -1):
				var _r = _db[_j]
				if not (_r is Dictionary) or _today - int(_r.get("day", -999)) > 3:
					_db.remove_at(_j)
			if _db.is_empty():
				_rt.erase("db")
		var _dpt = _rt.get("dpt")
		if _dpt is Dictionary and int(_dpt.get("day", -1)) != _today:
			_rt.erase("dpt")
		var _cq = _rt.get("cq")
		if _cq is Dictionary:
			for _cid in _cq.keys().duplicate():
				var _cmap = _cq[_cid]
				if _cmap is Dictionary:
					for _kl in _cmap.keys().duplicate():
						var _row = _cmap[_kl]
						var _cd: int = int(_row[0]) if (_row is Array and _row.size() >= 1) else -999
						if _today - _cd > 5:
							_cmap.erase(_kl)
					if _cmap.is_empty():
						_cq.erase(_cid)
			if _cq.is_empty():
				_rt.erase("cq")
		if _rt.is_empty():
			_s2.erase("rt")
	if _s2.is_empty():
		_state.erase(STAGE2_KEY)


# 压实第二阶段可重建冗余，绝不删未结留价单或待提实物
static func compact_stage2_state(_state: Dictionary, _today: int) -> void:
	prune_stage2_runtime(_state, _today)
	var _s2 = _state.get(STAGE2_KEY)
	if not (_s2 is Dictionary):
		return
	# 涨跌依据与异地见闻都无法从现价反推。px 每天整体替换，cq 在上面按年龄淘汰。
	# 旧按钮可能保留上笔编号。最后一单结清也不重用编号。
	if _s2.is_empty():
		_state.erase(STAGE2_KEY)
