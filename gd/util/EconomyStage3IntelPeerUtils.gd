# 经营支柱 第三阶段：可信情报、同行竞争与人物关系
#
# 严格纪律：
#   - 零热膨胀：stage3 仅在发生真实情报/同行/契约事件时懒初始化；空容器自动回收
#   - 精准货品过滤：区分大类/品质/具体商品，指定货品先过滤再排序；无消息直说并给相近货自选，绝不静默改第一项
#   - 世界事实幂等：同一来源×地点×货品重复询问不重抽世界事实；过期仍可追问且明确标注；付费前显费用与范围，绝不重扣
#   - 独立同行竞争：至少两家独立交易者（本金/行程/目标/履约记录），支持蓝旗先买、织户先卖、合单（整批解锁/分批逐结）、同行抢先、玩家不来
#   - 人物关系由真实履约事实驱动：下一次邀请可追溯上次事实；无固定宿敌；绝不为玩家专留订单
class_name EconomyStage3IntelPeerUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")

const STAGE3_KEY: String = "stage3"
const FRESH_DAYS: int = 10
const DEFAULT_INTEL_FEE: int = 24

const GOODS_CATEGORY_MAP: Dictionary = {
	C.GOODS_BREAD: "粮油食物",
	C.GOODS_LINEN: "纺织布匹",
	C.GOODS_TIMBER: "工料建材",
	C.GOODS_WAX: "日用工艺",
	C.GOODS_SALT: "调味盐糖",
	"food_0029": "粮油食物",
}

const GOODS_QUALITY_MAP: Dictionary = {
	C.GOODS_BREAD: "普通",
	C.GOODS_LINEN: "精良",
	C.GOODS_TIMBER: "普通",
	C.GOODS_WAX: "精良",
	C.GOODS_SALT: "普通",
	"food_0029": "粗糙",
}


static func _ensure_s3(_state: Dictionary) -> Dictionary:
	if not (_state.get(STAGE3_KEY) is Dictionary):
		_state[STAGE3_KEY] = {}
	return _state[STAGE3_KEY]


static func _get_s3(_state: Dictionary) -> Dictionary:
	var _s3 = _state.get(STAGE3_KEY)
	return _s3 if _s3 is Dictionary else {}


static func _ensure_sub_dict(_parent: Dictionary, _key: String) -> Dictionary:
	if not (_parent.get(_key) is Dictionary):
		_parent[_key] = {}
	return _parent[_key]


static func _ensure_sub_array(_parent: Dictionary, _key: String) -> Array:
	if not (_parent.get(_key) is Array):
		_parent[_key] = []
	return _parent[_key]


# ------------------------------------------------------------------ 1. 货品分类与相近货推荐

static func classify_goods_spec(_uid: String) -> Dictionary:
	var _cat: String = str(GOODS_CATEGORY_MAP.get(_uid, ""))
	var _qual: String = str(GOODS_QUALITY_MAP.get(_uid, ""))
	var _name: String = str(C.GOODS_LABEL.get(_uid, ""))
	if _name == "":
		_name = EconomyPriceUtils.get_goods_name(_uid)
	if _cat == "":
		if _uid.begins_with("food_") or _name.contains("豆") or _name.contains("粮") or _name.contains("麦") or _name.contains("鱼") or _name.contains("奶酪"):
			_cat = "粮油食物"
		elif _name.contains("布") or _name.contains("绸") or _name.contains("麻") or _name.contains("毯"):
			_cat = "纺织布匹"
		elif _name.contains("木") or _name.contains("矿") or _name.contains("铁") or _name.contains("石"):
			_cat = "工料建材"
		elif _name.contains("盐") or _name.contains("糖") or _name.contains("椒"):
			_cat = "调味盐糖"
		else:
			_cat = "日用工艺"
	if _qual == "":
		if _name.contains("粗糙"):
			_qual = "粗糙"
		elif _name.contains("精") or _name.contains("星辰") or _name.contains("瓷"):
			_qual = "精良"
		else:
			_qual = "普通"
	return {
		"uid": _uid,
		"name": _name,
		"category": _cat,
		"quality": _qual,
	}


static func get_similar_goods(_uid: String, _available_uids: Array) -> Array:
	var _target_cat: String = str(classify_goods_spec(_uid).get("category", ""))
	var _same_cat: Array = []
	var _others: Array = []
	for _cand in _available_uids:
		var _cid: String = str(_cand)
		if _cid == "" or _cid == _uid:
			continue
		if str(classify_goods_spec(_cid).get("category", "")) == _target_cat:
			if not _same_cat.has(_cid):
				_same_cat.append(_cid)
		else:
			if not _others.has(_cid):
				_others.append(_cid)
	if not _same_cat.is_empty():
		return _same_cat
	return _others.slice(0, 3)


# ------------------------------------------------------------------ 2. 真实见闻采集与可信情报查询

# 商队/村民/市场写入一条真实世界见闻（同 source_id + loc + uid 更新同一世界事实，不重复堆叠）
static func record_intel_fact(_state: Dictionary, _fact: Dictionary) -> Dictionary:
	var _source_id: String = str(_fact.get("source_id", ""))
	var _loc: String = str(_fact.get("location_code", ""))
	var _uid: String = str(_fact.get("goods_uid", ""))
	if _source_id == "" or _loc == "" or _uid == "":
		return {}
	var _spec: Dictionary = classify_goods_spec(_uid)
	var _fact_id: String = "%s|%s|%s" % [_source_id, _loc, _uid]
	var _today: int = int(_fact.get("observed_day", int(_state.get("last_sim_day", 0))))
	var _rec: Dictionary = {
		"fact_id": _fact_id,
		"source_id": _source_id,
		"source_type": str(_fact.get("source_type", "convoy")),
		"source_name": str(_fact.get("source_name", _source_id)),
		"location_code": _loc,
		"observed_day": _today,
		"goods_uid": _uid,
		"goods_name": str(_spec["name"]),
		"category": str(_spec["category"]),
		"quality": str(_spec["quality"]),
		"price_min": int(_fact.get("price_min", 0)),
		"price_max": int(_fact.get("price_max", 0)),
		"qty_min": int(_fact.get("qty_min", 0)),
		"qty_max": int(_fact.get("qty_max", 0)),
		"evidence": str(_fact.get("evidence", "实地见闻")),
		"fee": maxi(int(_fact.get("fee", DEFAULT_INTEL_FEE)), 0),
		"paid": bool(_fact.get("paid", false)),
		"mentioned_once": bool(_fact.get("mentioned_once", false)),
		"ask_count": int(_fact.get("ask_count", 0)),
		"buyer_id": str(_fact.get("buyer_id", "")),
		"unsold_qty": maxi(int(_fact.get("unsold_qty", 0)), 0),
	}
	var _s3: Dictionary = _ensure_s3(_state)
	var _facts: Dictionary = _ensure_sub_dict(_s3, "facts")
	# 保留已付费与已提及标记（若同日同价未变）
	if _facts.has(_fact_id) and _facts[_fact_id] is Dictionary:
		var _old: Dictionary = _facts[_fact_id]
		if int(_old.get("observed_day", -1)) == _today:
			_rec["paid"] = bool(_old.get("paid", false)) or bool(_rec["paid"])
			_rec["mentioned_once"] = bool(_old.get("mentioned_once", false)) or bool(_rec["mentioned_once"])
			_rec["ask_count"] = int(_old.get("ask_count", 0))
	_facts[_fact_id] = _rec
	return _rec.duplicate(true)


# 为商队登记其真实路线与见闻（经过的城、实际见价、车上卖不掉的余货）
static func record_convoy_route_observation(
	_state: Dictionary, _convoy_id: String, _convoy_name: String,
	_visited_cities: Array, _unsold_stock: Dictionary, _day: int
) -> Array:
	var _created: Array = []
	for _city in _visited_cities:
		var _loc: String = str(_city)
		if not _state.get("nodes", {}).has(_loc):
			continue
		for _uid: String in C.CORE_GOODS:
			var _ledger: Dictionary = EconomyStage2MarketUtils.get_node_goods_ledger(_state, _loc, _uid)
			if _ledger.is_empty():
				continue
			var _p: int = int(_ledger.get("unit_price", 0))
			var _sq: int = int(_ledger.get("sellable_qty", 0))
			var _unsold: int = maxi(int(_unsold_stock.get(_uid, 0)), 0)
			if _p <= 0 and _unsold <= 0:
				continue
			var _ev_text: String = "%s第%d天途经%s亲见市集价%d" % [_convoy_name, _day, _loc, _p]
			if _unsold > 0:
				_ev_text += "，车上尚余%d件未售出" % _unsold
			_created.append(record_intel_fact(_state, {
				"source_id": _convoy_id,
				"source_type": "convoy",
				"source_name": _convoy_name,
				"location_code": _loc,
				"observed_day": _day,
				"goods_uid": _uid,
				"price_min": maxi(_p - 5, 1),
				"price_max": _p + 5,
				"qty_min": _sq,
				"qty_max": _sq + _unsold,
				"evidence": _ev_text,
				"unsold_qty": _unsold,
			}))
	return _created


# 为本地村民登记其真实见闻（本村生产、最近来客、亲历成交）
static func record_villager_observation(
	_state: Dictionary, _villager_id: String, _villager_name: String, _village_loc: String,
	_goods_uid: String, _qty: int, _unit_price: int, _buyer_id: String, _buyer_name: String, _day: int
) -> Dictionary:
	var _ev_text: String = "%s第%d天在%s亲历：%s收走%d件%s（单价约%d）" % [
		_villager_name, _day, _village_loc, _buyer_name, _qty,
		str(classify_goods_spec(_goods_uid)["name"]), _unit_price
	]
	return record_intel_fact(_state, {
		"source_id": _villager_id,
		"source_type": "villager",
		"source_name": _villager_name,
		"location_code": _village_loc,
		"observed_day": _day,
		"goods_uid": _goods_uid,
		"price_min": maxi(_unit_price - 4, 1),
		"price_max": _unit_price + 4,
		"qty_min": _qty,
		"qty_max": _qty,
		"evidence": _ev_text,
		"fee": 0,
		"buyer_id": _buyer_id,
	})


static func _decorate_fact(_raw: Dictionary, _today: int) -> Dictionary:
	var _out: Dictionary = _raw.duplicate(true)
	var _obs_day: int = int(_out.get("observed_day", _today))
	var _age: int = maxi(_today - _obs_day, 0)
	var _expired: bool = _age > FRESH_DAYS
	_out["age_days"] = _age
	_out["is_expired"] = _expired
	_out["stale_label"] = "已过期（%d天前旧闻）" % _age if _expired else ("当日见闻" if _age == 0 else "%d天前见闻" % _age)
	return _out


# 1) 问指定货：先按 goods_uid 精准过滤再排序；无消息直说并给相近货自选，绝不静默改列表第一项
static func query_specific_goods_intel(
	_state: Dictionary, _source_id: String, _goods_uid: String, _today: int,
	_pay_now: bool = false, _player_loc: String = ""
) -> Dictionary:
	var _s3: Dictionary = _get_s3(_state)
	var _facts: Dictionary = _s3.get("facts", {}) if (_s3.get("facts") is Dictionary) else {}
	var _matched: Array = []
	var _source_available_uids: Array = []

	for _fid in _facts.keys():
		var _f = _facts[_fid]
		if not (_f is Dictionary):
			continue
		if _source_id != "" and str(_f.get("source_id", "")) != _source_id:
			continue
		var _fuid: String = str(_f.get("goods_uid", ""))
		if _fuid != "" and not _source_available_uids.has(_fuid):
			_source_available_uids.append(_fuid)
		if _fuid == _goods_uid:
			_matched.append(_f)

	if _matched.is_empty():
		var _similar: Array = get_similar_goods(_goods_uid, _source_available_uids)
		return {
			"found": false,
			"requested_goods": _goods_uid,
			"returned_goods": "",
			"reason": "no_intel_for_goods",
			"message": "我没听说过「%s」的消息，要不改问相近的货？" % str(classify_goods_spec(_goods_uid)["name"]),
			"similar_goods": _similar,
			"fee_preview": 0,
			"charged": 0,
			"known_scope": _source_available_uids,
		}

	# 排序：先新鲜度（observed_day 降序），再距离（近优先），再稳定 fact_id 升序（重复询问结果完全确定，不重抽）
	_matched.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var _da: int = int(a.get("observed_day", -1))
		var _db: int = int(b.get("observed_day", -1))
		if _da != _db:
			return _da > _db
		if _player_loc != "":
			var _dist_a: int = EconomyMarketBgUtils._get_route_days(_player_loc, str(a.get("location_code", "")))
			var _dist_b: int = EconomyMarketBgUtils._get_route_days(_player_loc, str(b.get("location_code", "")))
			if _dist_a != _dist_b:
				return _dist_a < _dist_b
		return str(a.get("fact_id", "")) < str(b.get("fact_id", ""))
	)

	var _best_ref: Dictionary = _matched[0]
	var _fee: int = maxi(int(_best_ref.get("fee", 0)), 0)
	var _charged: int = 0
	var _already_paid: bool = bool(_best_ref.get("paid", false))
	if _pay_now and _fee > 0 and not _already_paid:
		if WSData.get_player_money() >= _fee and WSData.update_money(-_fee, true):
			_best_ref["paid"] = true
			_charged = _fee
		else:
			return {
				"found": true,
				"paid": false,
				"reason": "insufficient_cash",
				"requested_goods": _goods_uid,
				"returned_goods": _goods_uid,
				"fee_preview": _fee,
				"charged": 0,
				"known_scope": [str(_best_ref.get("location_code", ""))],
			}
	_best_ref["ask_count"] = int(_best_ref.get("ask_count", 0)) + 1
	var _dec: Dictionary = _decorate_fact(_best_ref, _today)
	return {
		"found": true,
		"paid": bool(_best_ref.get("paid", false)),
		"requested_goods": _goods_uid,
		"returned_goods": str(_dec["goods_uid"]),
		"fact": _dec,
		"fee_preview": 0 if bool(_best_ref.get("paid", false)) else _fee,
		"charged": _charged,
		"known_scope": [str(_dec["location_code"])],
	}


# 2) 无指定商品查询（问这一路 / 问最近缺什么）：按相关性、新鲜度、距离、近期重复度选 2~3 条；缺候选允许仅 1 条
static func query_general_intel(
	_state: Dictionary, _source_id: String, _mode: String, _today: int,
	_player_loc: String = "", _focus_goods: Array = [], _max_count: int = 3
) -> Dictionary:
	var _s3: Dictionary = _get_s3(_state)
	var _facts: Dictionary = _s3.get("facts", {}) if (_s3.get("facts") is Dictionary) else {}
	var _scored: Array = []

	for _fid in _facts.keys():
		var _f = _facts[_fid]
		if not (_f is Dictionary):
			continue
		if _source_id != "" and str(_f.get("source_id", "")) != _source_id:
			continue
		var _loc: String = str(_f.get("location_code", ""))
		var _uid: String = str(_f.get("goods_uid", ""))
		var _age: int = maxi(_today - int(_f.get("observed_day", _today)), 0)
		var _dist: int = EconomyMarketBgUtils._get_route_days(_player_loc, _loc) if _player_loc != "" else 1
		var _ask_cnt: int = int(_f.get("ask_count", 0))
		var _rel_bonus: int = 30 if _focus_goods.has(_uid) else 0
		if _mode == "shortage":
			var _ledger: Dictionary = EconomyStage2MarketUtils.get_node_goods_ledger(_state, _loc, _uid)
			var _short: int = int(_ledger.get("real_shortage", 0))
			if _short <= 0 and int(_f.get("qty_max", 0)) > 2:
				continue
			_rel_bonus += _short * 25
		elif _mode == "route":
			_rel_bonus += 15 if int(_f.get("unsold_qty", 0)) > 0 else 0
		# 新鲜度 - 距离惩罚 - 近期重复惩罚
		var _score: int = 100 + _rel_bonus - _age * 8 - _dist * 6 - mini(_ask_cnt * 15, 45)
		_scored.append({"score": _score, "ref": _f})

	if _scored.is_empty():
		return {
			"found": false,
			"mode": _mode,
			"items": [],
			"message": "这一路暂无可靠行情。",
		}

	_scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return str(a["ref"].get("fact_id", "")) < str(b["ref"].get("fact_id", ""))
	)

	var _limit: int = mini(maxi(_max_count, 1), _scored.size())
	var _items: Array = []
	for _i in range(_limit):
		var _ref: Dictionary = _scored[_i]["ref"]
		_ref["ask_count"] = int(_ref.get("ask_count", 0)) + 1
		_ref["mentioned_once"] = true
		_items.append(_decorate_fact(_ref, _today))

	return {
		"found": true,
		"mode": _mode,
		"items": _items,
	}


# 对话收口：同一条主动消息只提一次；离开 10 天再回来只报仍影响当下决定的变化（未交货/欠款/定金必可查）
static func get_returning_updates(_state: Dictionary, _source_id: String, _today: int, _days_away: int) -> Dictionary:
	var _s3: Dictionary = _get_s3(_state)
	var _fresh_proactive: Array = []
	var _facts: Dictionary = _s3.get("facts", {}) if (_s3.get("facts") is Dictionary) else {}
	for _fid in _facts.keys():
		var _f = _facts[_fid]
		if not (_f is Dictionary):
			continue
		if _source_id != "" and str(_f.get("source_id", "")) != _source_id:
			continue
		var _age: int = maxi(_today - int(_f.get("observed_day", _today)), 0)
		# 同一条消息只主动提一次；离开10天以上过期传闻不主动刷屏
		if bool(_f.get("mentioned_once", false)):
			continue
		if _days_away >= FRESH_DAYS and _age > FRESH_DAYS:
			continue
		_f["mentioned_once"] = true
		_fresh_proactive.append(_decorate_fact(_f, _today))

	# 未交货合同、欠款、定金无论离开多少天必须继续查得到
	var _open_obligations: Array = []
	for _c in _s3.get("contracts", []):
		if not (_c is Dictionary):
			continue
		var _st: String = str(_c.get("status", ""))
		var _debt: int = int(_c.get("unpaid_debt", 0))
		var _dep: int = int(_c.get("deposit_cash", 0))
		if _st == "open" or _debt > 0 or _dep > 0:
			_open_obligations.append(_c.duplicate(true))

	return {
		"proactive_intel": _fresh_proactive,
		"open_obligations": _open_obligations,
	}


# ------------------------------------------------------------------ 3. 独立同行竞争、合单契约与人物关系记忆

static func register_peer_trader(_state: Dictionary, _peer: Dictionary) -> Dictionary:
	var _pid: String = str(_peer.get("peer_id", ""))
	if _pid == "" or _pid == "player":
		return {}
	var _s3: Dictionary = _ensure_s3(_state)
	var _peers: Dictionary = _ensure_sub_dict(_s3, "peers")
	if _peers.has(_pid):
		return _peers[_pid].duplicate(true)
	var _rec: Dictionary = {
		"peer_id": _pid,
		"name": str(_peer.get("name", _pid)),
		"role": str(_peer.get("role", "merchant")),
		"loc": str(_peer.get("loc", C.LOC_KRISTALA)),
		"route": _peer.get("route", []).duplicate(),
		"goal_goods": str(_peer.get("goal_goods", C.GOODS_LINEN)),
		"goal_loc": str(_peer.get("goal_loc", C.LOC_DELA)),
		"cash": maxi(int(_peer.get("cash", 400)), 0),
		"stock": _peer.get("stock", {}).duplicate(true),
		"reserved_stock": {},
		"history": _peer.get("history", []).duplicate(true),
		"relation": int(_peer.get("relation", 0)),
	}
	_peers[_pid] = _rec
	return _rec.duplicate(true)


static func get_peer_trader(_state: Dictionary, _peer_id: String) -> Dictionary:
	var _s3: Dictionary = _get_s3(_state)
	var _peers = _s3.get("peers")
	if _peers is Dictionary and _peers.has(_peer_id) and _peers[_peer_id] is Dictionary:
		return _peers[_peer_id]
	return {}


static func _peer_sellable_stock(_peer: Dictionary, _uid: String) -> int:
	var _raw: int = maxi(int(_peer.get("stock", {}).get(_uid, 0)), 0)
	var _res: int = maxi(int(_peer.get("reserved_stock", {}).get(_uid, 0)), 0)
	return maxi(_raw - _res, 0)


static func _append_peer_history(
	_peer: Dictionary, _day: int, _event: String, _goods_uid: String, _qty: int, _outcome: String, _counterpart: String
) -> void:
	var _hist: Array = _ensure_sub_array(_peer, "history")
	_hist.append({
		"day": _day,
		"event": _event,
		"goods_uid": _goods_uid,
		"qty": _qty,
		"outcome": _outcome,
		"counterpart": _counterpart,
	})
	while _hist.size() > 8:
		_hist.pop_front()


# 局面 1 & 4：同行（蓝旗/其他同行）先买现货（真扣同行本金、转库存、写成交与村民见闻，绝不为玩家专留）
static func peer_buy_spot_from_seller(
	_state: Dictionary, _buyer_peer_id: String, _seller_peer_id: String,
	_loc: String, _goods_uid: String, _qty: int, _unit_price: int, _day: int,
	_witness_villager_id: String = "", _witness_name: String = "本地织户"
) -> Dictionary:
	var _buyer: Dictionary = get_peer_trader(_state, _buyer_peer_id)
	var _seller: Dictionary = get_peer_trader(_state, _seller_peer_id)
	if _buyer.is_empty() or _seller.is_empty() or _qty <= 0 or _unit_price <= 0:
		return {"ok": false, "reason": "invalid_args"}
	var _avail: int = _peer_sellable_stock(_seller, _goods_uid)
	if _avail < _qty:
		return {"ok": false, "reason": "seller_out_of_stock", "avail": _avail}
	var _cost: int = _qty * _unit_price
	if int(_buyer.get("cash", 0)) < _cost:
		return {"ok": false, "reason": "buyer_insufficient_cash", "need": _cost, "have": int(_buyer.get("cash", 0))}
	_buyer["cash"] = int(_buyer["cash"]) - _cost
	_seller["cash"] = int(_seller["cash"]) + _cost
	_seller["stock"][_goods_uid] = int(_seller["stock"].get(_goods_uid, 0)) - _qty
	_buyer["stock"][_goods_uid] = int(_buyer["stock"].get(_goods_uid, 0)) + _qty
	_append_peer_history(_buyer, _day, "bought_spot", _goods_uid, _qty, "filled", _seller_peer_id)
	_append_peer_history(_seller, _day, "sold_spot", _goods_uid, _qty, "filled", _buyer_peer_id)
	if _witness_villager_id != "":
		record_villager_observation(
			_state, _witness_villager_id, _witness_name, _loc,
			_goods_uid, _qty, _unit_price, _buyer_peer_id, str(_buyer.get("name", _buyer_peer_id)), _day
		)
	return {
		"ok": true,
		"buyer_id": _buyer_peer_id,
		"seller_id": _seller_peer_id,
		"goods_uid": _goods_uid,
		"qty": _qty,
		"total_cost": _cost,
		"seller_remaining": _peer_sellable_stock(_seller, _goods_uid),
	}


# 同行钱包和货物独立于后台 actors，与市场的净交换单列，不能混入玩家账。
static func _receive_goods(state: Dictionary, buyer: Dictionary, uid: String, qty: int, price: int, player_qty: int) -> void:
	buyer.cash -= qty * price
	EconomyMarketBgUtils._add_stock(buyer, uid, qty)
	if qty > player_qty:
		var s3 := _ensure_s3(state)
		var sold := _ensure_sub_dict(s3, "peer_net_sold")
		sold[uid] = int(sold.get(uid, 0)) + qty - player_qty
		s3.peer_income = int(s3.get("peer_income", 0)) + (qty - player_qty) * price
	if player_qty > 0:
		state.player_net_cash_out -= player_qty * price
		var net: Dictionary = state.stats.player_net_sold
		net[uid] = int(net.get(uid, 0)) + player_qty


# 局面 2：织户不等玩家、直接先卖给本地市场（真扣库存、增现金、绝不为玩家专留）
static func peer_sell_direct_to_market(
	_state: Dictionary, _seller_peer_id: String, _loc: String, _goods_uid: String, _qty: int, _unit_price: int, _day: int
) -> Dictionary:
	var _seller: Dictionary = get_peer_trader(_state, _seller_peer_id)
	if _seller.is_empty() or _qty <= 0 or _unit_price <= 0:
		return {"ok": false, "reason": "invalid_args"}
	var _avail: int = _peer_sellable_stock(_seller, _goods_uid)
	if _avail < _qty:
		return {"ok": false, "reason": "out_of_stock"}
	var _rev: int = _qty * _unit_price
	var buyer: Dictionary = _state.actors.get(C.NODE_PRIMARY_ACTOR.get(_loc, ""), {})
	if buyer.is_empty() or EconomyMarketPilot1AUtils.get_actor_spendable_cash(buyer) < _rev:
		return {"ok": false, "reason": "buyer_unavailable"}
	_receive_goods(_state, buyer, _goods_uid, _qty, _unit_price, 0)
	_seller["stock"][_goods_uid] = int(_seller["stock"].get(_goods_uid, 0)) - _qty
	_seller["cash"] = int(_seller["cash"]) + _rev
	_append_peer_history(_seller, _day, "sold_direct_market", _goods_uid, _qty, "filled", _loc)
	return {
		"ok": true,
		"seller_id": _seller_peer_id,
		"qty": _qty,
		"revenue": _rev,
		"seller_remaining": _peer_sellable_stock(_seller, _goods_uid),
	}


# 局面 3 & 5：创建合单契约（支持整批合同 all_or_nothing=true 与分批合同 all_or_nothing=false）
# participants: Array of {"id": "player" or peer_id, "pledged_qty": int, "delivered_qty": 0}
static func create_joint_contract(
	_state: Dictionary, _contract_id: String, _loc: String, _goods_uid: String,
	_target_qty: int, _unit_price: int, _all_or_nothing: bool,
	_participants: Array, _deadline_day: int, _deposit_cash: int = 0
) -> Dictionary:
	if _contract_id == "" or _target_qty <= 0 or _unit_price <= 0 or _participants.is_empty():
		return {"ok": false, "reason": "invalid_args"}
	var _s3: Dictionary = _ensure_s3(_state)
	var _contracts: Array = _ensure_sub_array(_s3, "contracts")
	var _parts: Array = []
	if not C.NODE_PRIMARY_ACTOR.has(_loc) or not _goods_uid in C.CORE_GOODS or _deadline_day < int(_state.get("last_sim_day", 0)):
		return {"ok": false, "reason": "invalid_contract"}
	for old in _contracts:
		if old is Dictionary and old.get("contract_id") == _contract_id:
			return {"ok": false, "reason": "duplicate_contract"}
	# 全部通过再占货。玩家在交付时核对真实背包。
	var seen := {}
	var total := 0
	for part in _participants:
		if not part is Dictionary:
			return {"ok": false, "reason": "invalid_participant"}
		var pid := str(part.get("id", ""))
		var qty := int(part.get("pledged_qty", 0))
		if pid.is_empty() or seen.has(pid) or qty <= 0 or qty > _target_qty - total:
			return {"ok": false, "reason": "invalid_participant"}
		seen[pid] = true
		total += qty
		if pid != "player" and _peer_sellable_stock(get_peer_trader(_state, pid), _goods_uid) < qty:
			return {"ok": false, "reason": "peer_stock_short", "peer_id": pid}
		_parts.append({"id": pid, "pledged_qty": qty, "delivered_qty": 0, "paid_cash": 0})
	if total != _target_qty:
		return {"ok": false, "reason": "quantity_mismatch"}
	for part in _parts:
		if part.id != "player":
			var reserved: Dictionary = get_peer_trader(_state, part.id).reserved_stock
			reserved[_goods_uid] = int(reserved.get(_goods_uid, 0)) + part.pledged_qty
	var _rec: Dictionary = {
		"contract_id": _contract_id,
		"loc": _loc,
		"goods_uid": _goods_uid,
		"target_qty": _target_qty,
		"unit_price": _unit_price,
		"all_or_nothing": _all_or_nothing,
		"participants": _parts,
		"deadline_day": _deadline_day,
		"deposit_cash": maxi(_deposit_cash, 0),
		"unpaid_debt": 0,
		"status": "open",
	}
	_contracts.append(_rec)
	return {"ok": true, "contract": _rec.duplicate(true)}


# 结算合单：整批合同不凑齐就解除全部预留；分批合同逐人按实际交货量结清
# deliveries: Dictionary {participant_id: actual_delivered_qty}
static func settle_joint_contract(
	_state: Dictionary, _contract_id: String, _deliveries: Dictionary, _day: int
) -> Dictionary:
	var _s3: Dictionary = _get_s3(_state)
	var _contracts: Array = _s3.get("contracts", []) if (_s3.get("contracts") is Array) else []
	var _c: Dictionary = {}
	for _item in _contracts:
		if _item is Dictionary and str(_item.get("contract_id", "")) == _contract_id:
			_c = _item
			break
	if _c.is_empty() or str(_c.get("status", "")) != "open":
		return {"ok": false, "reason": "contract_not_open"}

	var uid: String = _c.goods_uid
	var price: int = _c.unit_price
	var buyer: Dictionary = _state.actors.get(C.NODE_PRIMARY_ACTOR.get(_c.loc, ""), {})
	var expired: bool = _day > _c.deadline_day
	var available := {}
	var missing := []
	var total := 0
	# 先核对全部实物和买方余额，再一次性交割。旧档重复参与人也不能重复领款。
	var invalid := false
	for part in _c.participants:
		var pid: String = part.id
		if available.has(pid):
			invalid = true
		var qty := clampi(int(_deliveries.get(pid, 0)), 0, part.pledged_qty)
		if pid == "player":
			qty = mini(qty, EconomyMarketBgUtils._count_bag_goods(uid))
		else:
			var peer := get_peer_trader(_state, pid)
			var reserved := int(peer.get("reserved_stock", {}).get(uid, 0))
			var stock := int(peer.get("stock", {}).get(uid, 0))
			qty = mini(qty, mini(reserved, maxi(0, stock - maxi(0, reserved - part.pledged_qty))))
		available[pid] = qty
		total += qty
		if qty < part.pledged_qty:
			missing.append(pid)
	var reason := ""
	if invalid or total > _c.target_qty:
		reason = "invalid_contract"
	elif expired:
		reason = "expired"
	elif total == 0 or (_c.all_or_nothing and total < _c.target_qty):
		reason = "unfilled"
	elif buyer.is_empty() or price <= 0 or total > EconomyMarketPilot1AUtils.get_actor_spendable_cash(buyer) / price:
		reason = "buyer_unavailable"
	var player_qty := int(available.get("player", 0))
	if reason.is_empty() and not EconomyMarketBgUtils._remove_goods_from_bag(uid, player_qty):
		reason = "bag_unavailable"
	var settled := reason.is_empty()
	var payouts := {}
	_c.status = "released_unfilled"
	if settled:
		_c.status = "settled_full" if total == _c.target_qty else "settled_partial"
		_receive_goods(_state, buyer, uid, total, price, player_qty)
	for part in _c.participants:
		var pid: String = part.id
		var qty := int(available[pid]) if settled else 0
		part.delivered_qty = qty
		part.paid_cash = qty * price
		if settled:
			payouts[pid] = part.paid_cash
		if pid == "player":
			continue
		var peer := get_peer_trader(_state, pid)
		if peer.is_empty():
			continue
		var left := int(peer.reserved_stock.get(uid, 0)) - int(part.pledged_qty)
		if left > 0:
			peer.reserved_stock[uid] = left
		else:
			peer.reserved_stock.erase(uid)
		if qty > 0:
			peer.stock[uid] -= qty
			peer.cash += part.paid_cash
			_append_peer_history(peer, _day, "joint_delivery", uid, qty, "settled", "player")
			peer.relation += 1
		elif settled:
			_append_peer_history(peer, _day, "partial_missed", uid, part.pledged_qty, "zero_fill", "player")
		elif reason in ["unfilled", "expired"] and missing.has("player"):
			_append_peer_history(peer, _day, "partner_no_show", uid, part.pledged_qty, "released", "player")
			peer.relation -= 1
		else:
			_append_peer_history(peer, _day, "contract_unfilled", uid, part.pledged_qty, "released", "player")
	if settled and player_qty > 0:
		WSData.update_money(player_qty * price, true)
	return {"ok": true, "settled": settled, "status": _c.status, "reason": reason,
		"total_delivered": total if settled else 0, "no_shows": missing, "payouts": payouts}


static func release_expired_contracts(state: Dictionary, day: int) -> void:
	for contract in _get_s3(state).get("contracts", []):
		if contract is Dictionary and contract.get("status") == "open" and day > int(contract.get("deadline_day", day)):
			settle_joint_contract(state, contract.contract_id, {}, day)


# 同价局 vs 价差局行为可解释性评估（无任务箭头、无首通奖励，纯按收益与运费/门槛决定合单或抢先单卖）
static func evaluate_peer_cooperation_choice(
	_peer_stock_qty: int, _contract_target_qty: int,
	_joint_unit_price: int, _solo_unit_price: int,
	_solo_trip_cost: int, _shared_trip_cost: int
) -> Dictionary:
	var _solo_net: int = _peer_stock_qty * _solo_unit_price - _solo_trip_cost
	var _joint_net: int = _peer_stock_qty * _joint_unit_price - _shared_trip_cost
	var _can_solo_fill: bool = _peer_stock_qty >= _contract_target_qty
	if _joint_net > _solo_net or (not _can_solo_fill and _joint_net >= _solo_net):
		return {
			"decision": "cooperate_joint",
			"joint_net": _joint_net,
			"solo_net": _solo_net,
			"reason": "单人货量不足或拼车省运费，合单净得(%d)优于单卖(%d)" % [_joint_net, _solo_net],
		}
	return {
		"decision": "sell_solo_first",
		"joint_net": _joint_net,
		"solo_net": _solo_net,
		"reason": "单卖价差净得(%d)高于合单(%d)，抢先单卖更划算" % [_solo_net, _joint_net],
	}


# 已有商号和城内工匠直接使用原账户。每人仅保留最近一次当面履约。
static func local_trader_name(id: String) -> String:
	if id == C.ACTOR_BLUE_BANNER:
		return "蓝旗阿岚"
	return str(C.CARRIER_NAME.get(id, "城内工匠"))


static func remember_local_delivery(actor: Dictionary, day: int, uid: String) -> void:
	actor["last_joint"] = {"day": day, "event": "joint_delivery", "goods_uid": uid, "qty": 1}


# 下一次邀请必须能追溯到上次发生的真实事实（无固定宿敌；旧档无历史则中性常规报价）
static func get_next_peer_invitation(_state: Dictionary, _peer_id: String, _today: int) -> Dictionary:
	var _peer: Dictionary = get_peer_trader(_state, _peer_id)
	var memory = _state.get("actors", {}).get(_peer_id, {}).get("last_joint")
	if memory is Dictionary and memory.has("day"):
		_peer = {"name": local_trader_name(_peer_id), "history": [memory]}
	if _peer.is_empty():
		return {"has_history": false, "offer_type": "none", "text": "", "reference_event": {}}
	var _hist: Array = _peer.get("history", [])
	if _hist.is_empty():
		return {
			"has_history": false,
			"offer_type": "standard_neutral",
			"require_deposit": false,
			"text": "%s：初次打交道，按市价现结做一笔试试。" % str(_peer.get("name", _peer_id)),
			"reference_event": {},
		}
	var _last: Dictionary = _hist[_hist.size() - 1]
	var _ev: String = str(_last.get("event", ""))
	var _gname: String = str(classify_goods_spec(str(_last.get("goods_uid", "")))["name"])
	var _lday: int = int(_last.get("day", _today))
	var _lqty: int = int(_last.get("qty", 0))
	var _pname: String = str(_peer.get("name", _peer_id))
	match _ev:
		"joint_delivery":
			return {
				"has_history": true,
				"offer_type": "priority_joint_next",
				"require_deposit": false,
				"text": "%s：第%d天咱们合交%d件%s很顺手，下趟大单还一起拼车分摊路费。" % [_pname, _lday, _lqty, _gname],
				"reference_event": _last.duplicate(true),
			}
		"partner_no_show":
			return {
				"has_history": true,
				"offer_type": "deposit_required_next",
				"require_deposit": true,
				"text": "%s：第%d天约好合交%s你没到场，这次合作得先押定金再留货。" % [_pname, _lday, _gname],
				"reference_event": _last.duplicate(true),
			}
		"bought_spot":
			return {
				"has_history": true,
				"offer_type": "post_preempt_collab",
				"require_deposit": false,
				"text": "%s：第%d天那%d件%s被我先收走了，回程正好空半车，下趟可合伙带货。" % [_pname, _lday, _lqty, _gname],
				"reference_event": _last.duplicate(true),
			}
		_:
			return {
				"has_history": true,
				"offer_type": "normal_followup",
				"require_deposit": false,
				"text": "%s：第%d天刚清完%d件%s，下趟按最新市价再谈。" % [_pname, _lday, _lqty, _gname],
				"reference_event": _last.duplicate(true),
			}


# ------------------------------------------------------------------ 4. 存盘压实（绝不删未结契约/欠款/定金/履约记录）

static func compact_stage3_state(_state: Dictionary, _today: int) -> void:
	var _s3 = _state.get(STAGE3_KEY)
	if not (_s3 is Dictionary):
		return
	var _facts = _s3.get("facts")
	if _facts is Dictionary:
		for _fid in _facts.keys().duplicate():
			var _f = _facts[_fid]
			if not (_f is Dictionary) or (_today - int(_f.get("observed_day", _today)) > 30 and not bool(_f.get("paid", false))):
				_facts.erase(_fid)
		if _facts.is_empty():
			_s3.erase("facts")
	var _contracts = _s3.get("contracts")
	if _contracts is Array:
		for _i in range(_contracts.size() - 1, -1, -1):
			var _c = _contracts[_i]
			if not (_c is Dictionary):
				_contracts.remove_at(_i)
				continue
			var _st: String = str(_c.get("status", ""))
			if _st != "open" and int(_c.get("unpaid_debt", 0)) == 0 and int(_c.get("deposit_cash", 0)) == 0:
				_contracts.remove_at(_i)
		if _contracts.is_empty():
			_s3.erase("contracts")
	if _s3.is_empty():
		_state.erase(STAGE3_KEY)
