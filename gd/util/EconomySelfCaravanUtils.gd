# 经营支柱终极总方案 · 交付二核心：自建商队（普通领队 / 分队英雄开路与熟路交班）
#
# 职责：
#   1. 车、货与商队账独立归属玩家（按 caravan_id 存车马、雇员、周转款、货权、路线、合同）
#   2. 两种领队共用同一套购货/运输/验货/结算/召回引擎：
#      - 普通雇佣领队（无需英雄、封地或分号）：按固定路线、价格上下限、备选买主稳定跑商，绝不贱卖
#      - 分队英雄带队：绑定空闲分队（禁止战斗/巡逻/差事一队两用），按见闻动态绕道（如光村修机卖蜡+接回程布托运）
#   3. 熟路交班（handoff_hero_to_hired_leader）：将英雄亲自核过的买主、备选站、底价与返程联系人交给普通领队续跑，
#      英雄带原班人马回归巡逻，原车和未完合同照常运行
#   4. 单队召回、全队召回、遇袭战损与存读档核对（货权不重退，战损不凭空补回）
class_name EconomySelfCaravanUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const D1 = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")

const CARAVANS_KEY: String = "player_self_caravans"


static func ensure_caravans_store(_state: Dictionary) -> Dictionary:
	if not _state.has(CARAVANS_KEY) or not (_state[CARAVANS_KEY] is Dictionary):
		_state[CARAVANS_KEY] = {"next_id": 1, "list": {}}
	var _store: Dictionary = _state[CARAVANS_KEY]
	if not _store.has("list") or not (_store["list"] is Dictionary):
		_store["list"] = {}
	if not _store.has("next_id"):
		_store["next_id"] = 1
	return _store


# 1. 组建普通领队商队（无须封地、分号或英雄）
static func create_hired_caravan(_state: Dictionary, _params: Dictionary) -> Dictionary:
	var _store: Dictionary = ensure_caravans_store(_state)
	var _carts: int = maxi(int(_params.get("carts", 1)), 0)
	var _cash: int = maxi(int(_params.get("working_cash", 0)), 0)
	var _leader_name: String = str(_params.get("leader_name", "")).strip_edges()
	var _missing: Array = []
	if _carts <= 0:
		_missing.append("缺车马（可在货场购买或从主队拨出）")
	if _leader_name.is_empty():
		_missing.append("缺领队（可在村口找熟路车夫或货场雇行商）")
	if _cash < 50:
		_missing.append("缺周转款（至少留足返程路费与口粮）")
	if not _missing.is_empty():
		return {"ok": false, "reason": "missing_requirements", "missing": _missing}

	var _cid: String = "caravan_%d" % int(_store["next_id"])
	_store["next_id"] = int(_store["next_id"]) + 1
	var _caravan: Dictionary = {
		"caravan_id": _cid,
		"leader_type": "hired",
		"leader_uid": "hired_%s" % _cid,
		"leader_name": _leader_name,
		"bound_squad_uid": "",
		"origin_loc": str(_params.get("origin_loc", C.LOC_WING_VILLAGE)),
		"current_loc": str(_params.get("origin_loc", C.LOC_WING_VILLAGE)),
		"dest_loc": str(_params.get("dest_loc", C.LOC_KRISTALA)),
		"backup_loc": str(_params.get("backup_loc", "")),
		"carts": _carts,
		"horses": maxi(int(_params.get("horses", _carts)), _carts),
		"capacity": _carts * 8,
		"guards": maxi(int(_params.get("guards", 4)), 0),
		"daily_wage": maxi(int(_params.get("daily_wage", 12)), 1),
		"working_cash": _cash,
		"return_reserve_cash": mini(maxi(int(_params.get("return_reserve_cash", 40)), 20), _cash),
		"food_days": float(_params.get("food_days", 4.0)),
		"owned_cargo": _params.get("owned_cargo", {}).duplicate(true),
		"consigned_cargo": [], # [{"owner": String, "uid": String, "qty": int, "dest_loc": String, "freight_fee": int}]
		"price_floor": maxi(int(_params.get("price_floor", 90)), 1),
		"buy_cap": maxi(int(_params.get("buy_cap", 120)), 1),
		"standing_loop": bool(_params.get("standing_loop", false)),
		"hero_directive": "", # "steady_profit" | "protect_supply" | "find_buyers"
		"verified_route": {},
		"status": "idle", # idle | en_route | arrived | returning | raided | recalled | parked
		"last_report": "",
		"total_profit": 0,
		"recalled_settled": false,
	}
	_store["list"][_cid] = _caravan
	return {"ok": true, "caravan_id": _cid, "caravan": _caravan}


# 2. 派空闲英雄分队带商队（检查隔离，禁止一队两用）
static func assign_hero_squad_to_caravan(_state: Dictionary, _caravan_id: String, _squad: Dictionary, _directive: String = "steady_profit") -> Dictionary:
	var _store: Dictionary = ensure_caravans_store(_state)
	if not _store["list"].has(_caravan_id):
		return {"ok": false, "reason": "caravan_not_found"}
	var _status: String = str(_squad.get("status", "idle"))
	if _status in ["in_battle", "patrol", "follow", "dispatch", "lead_caravan"]:
		return {"ok": false, "reason": "squad_busy_must_handoff_first", "squad_status": _status}

	var _caravan: Dictionary = _store["list"][_caravan_id]
	var _hero_uid: String = str(_squad.get("hero_uid", ""))
	if _hero_uid.is_empty():
		return {"ok": false, "reason": "invalid_hero_uid"}

	_caravan["leader_type"] = "hero"
	_caravan["leader_uid"] = _hero_uid
	_caravan["leader_name"] = str(_squad.get("hero_name", _hero_uid))
	_caravan["bound_squad_uid"] = _hero_uid
	_caravan["hero_directive"] = _directive
	_squad["status"] = "lead_caravan"
	_squad["bound_caravan_id"] = _caravan_id
	return {"ok": true, "caravan_id": _caravan_id, "leader_uid": _hero_uid}


# 3. 执行一趟商队行程（对照：普通领队 vs 英雄开路，处理买家被抢/旧消息失效/断路/回程托运）
static func run_caravan_trip(_state: Dictionary, _caravan_id: String, _opts: Dictionary = {}) -> Dictionary:
	var _store: Dictionary = ensure_caravans_store(_state)
	if not _store["list"].has(_caravan_id):
		return {"ok": false, "reason": "caravan_not_found"}
	var _caravan: Dictionary = _store["list"][_caravan_id]
	if str(_caravan.get("status", "")) == "raided":
		return {"ok": false, "reason": "caravan_raided_needs_recovery"}

	var _dest: String = str(_caravan.get("dest_loc", C.LOC_KRISTALA))
	var _backup: String = str(_caravan.get("backup_loc", ""))
	var _goods_uid: String = str(_opts.get("goods_uid", C.GOODS_WAX))
	var _qty_have: int = int(_caravan["owned_cargo"].get(_goods_uid, 0))
	if _qty_have <= 0:
		return {"ok": false, "reason": "no_owned_cargo"}

	# 断路检查
	if bool(_opts.get("road_blocked", false)):
		_caravan["status"] = "returning"
		_caravan["last_report"] = "前方断路，保住人货原路返回，绝不硬闯。"
		return {"ok": true, "aborted_road_blocked": true, "sold_qty": 0, "remaining_qty": _qty_have, "payout": 0}

	_caravan["status"] = "en_route"
	var _floor: int = int(_caravan.get("price_floor", 90))
	var _sold_total: int = 0
	var _payout_total: int = 0
	var _detoured_to: String = ""
	var _freight_taken: int = 0
	var _report_parts: PackedStringArray = []

	# 抵达主目的地：按底价以上成交（不贱卖）
	_caravan["current_loc"] = _dest
	var _pv: Dictionary = D1.preview_direct_sell(_state, _dest, _goods_uid, _qty_have)
	var _dest_take: int = 0
	for _a in _pv.get("allocations", []):
		if int(_a.get("unit_price", 0)) >= _floor:
			var _c: Dictionary = D1.commit_direct_sell(_state, _dest, _goods_uid, int(_a["qty"]), {}, str(_a["buyer_id"]), "%s_dest_%s_%d" % [_caravan_id, str(_a["buyer_id"]), int(_state.get("last_sim_day", 0))])
			if bool(_c.get("ok", false)):
				_dest_take += int(_c["delivered_qty"])
				_sold_total += int(_c["delivered_qty"])
				_payout_total += int(_c["payout"])
	_qty_have -= _dest_take
	_caravan["owned_cargo"][_goods_uid] = _qty_have
	_caravan["working_cash"] = int(_caravan["working_cash"]) + _payout_total
	_report_parts.append("%s收%d件（%d德里）" % [D1.get_location_display_name(_dest), _dest_take, _payout_total])

	# 余货处理：普通领队只走约定备选地，无备选则守价带回；英雄领队可结合见闻绕道光村并揽回程布托运
	if _qty_have > 0:
		if str(_caravan["leader_type"]) == "hired":
			if not _backup.is_empty():
				var _pv_b: Dictionary = D1.preview_direct_sell(_state, _backup, _goods_uid, _qty_have)
				var _b_take: int = 0
				for _ab in _pv_b.get("allocations", []):
					if int(_ab.get("unit_price", 0)) >= _floor:
						var _cb: Dictionary = D1.commit_direct_sell(_state, _backup, _goods_uid, int(_ab["qty"]), {}, str(_ab["buyer_id"]), "%s_bak_%s_%d" % [_caravan_id, str(_ab["buyer_id"]), int(_state.get("last_sim_day", 0))])
						if bool(_cb.get("ok", false)):
							_b_take += int(_cb["delivered_qty"])
							_sold_total += int(_cb["delivered_qty"])
							_payout_total += int(_cb["payout"])
							_caravan["working_cash"] = int(_caravan["working_cash"]) + int(_cb["payout"])
				_qty_have -= _b_take
				_caravan["owned_cargo"][_goods_uid] = _qty_have
				_detoured_to = _backup
				_report_parts.append("备选地%s收%d件" % [D1.get_location_display_name(_backup), _b_take])
			else:
				_report_parts.append("余%d件守底价带回，绝不贱卖" % _qty_have)
		else:
			# 英雄领队：核对光村见闻（检查是否旧消息失效 + 剩余行粮 >= 2.0天 + 织户是否备好木材）
			var _rumor_stale: bool = bool(_opts.get("rumor_stale", false))
			if float(_caravan.get("food_days", 0.0)) >= 2.0 and not _rumor_stale:
				var _lv_target: String = C.LOC_LIGHT_VILLAGE if _backup.is_empty() else _backup
				var _lv_ledger: Dictionary = D1.ensure_local_ledger(_state, _lv_target)
				var _weaver: Dictionary = _lv_ledger["buyers"].get("weaver", {})
				if not _weaver.is_empty() and bool(_weaver.get("timber_ready", false)):
					var quote := D1.preview_direct_sell(_state,_lv_target,_goods_uid,_qty_have,"weaver")
					if quote.allocations.is_empty() or int(quote.allocations[0].unit_price) < _floor:
						_caravan.status = "arrived"
						return {"ok":true,"sold_qty":_sold_total,"payout":_payout_total,"remaining_qty":_qty_have,"detoured_to":"","freight_taken":0,"report":"未达底价，余货带回"}
					var _clv: Dictionary = D1.commit_direct_sell(_state, _lv_target, _goods_uid, _qty_have, {}, "weaver", "%s_hero_lv_%d" % [_caravan_id, int(_state.get("last_sim_day", 0))])
					if bool(_clv.get("ok", false)):
						var _lv_take: int = int(_clv["delivered_qty"])
						_qty_have -= _lv_take
						_sold_total += _lv_take
						_payout_total += int(_clv["payout"])
						_caravan["owned_cargo"][_goods_uid] = _qty_have
						_caravan["working_cash"] = int(_caravan["working_cash"]) + int(_clv["payout"])
						_detoured_to = _lv_target
						_caravan["current_loc"] = _lv_target
						var room := int(_caravan.capacity)
						for units in _caravan.owned_cargo.values():
							room -= int(units)
						for lot in _caravan.consigned_cargo:
							room -= int(lot.qty)
						_freight_taken = maxi(0,mini(mini(room,2),int(_weaver.stock.get(C.GOODS_LINEN,0))))
						if _freight_taken > 0:
							_weaver.stock[C.GOODS_LINEN] -= _freight_taken
							_caravan.consigned_cargo.append({"owner":"light_village_weaver","origin":_lv_target,"uid":C.GOODS_LINEN,"qty":_freight_taken,"dest_loc":_dest,"freight_fee":45})
						_caravan["verified_route"] = {
							"dest_loc": _dest,
							"backup_loc": _lv_target,
							"price_floor": _floor,
							"return_contact": "light_village_weaver",
							"verified_day": int(_state.get("last_sim_day", 0)),
						}
						_report_parts.append("绕道%s售%d件，回程托运布%d匹" % [D1.get_location_display_name(_lv_target), _lv_take,_freight_taken])
			elif _rumor_stale:
				_report_parts.append("旧消息已失效，核实无缺口后保粮带货返回")

	_caravan["status"] = "arrived"
	_caravan["total_profit"] = int(_caravan.get("total_profit", 0)) + _payout_total
	_caravan["last_report"] = "；".join(_report_parts)
	return {
		"ok": true,
		"caravan_id": _caravan_id,
		"leader_type": str(_caravan["leader_type"]),
		"sold_qty": _sold_total,
		"remaining_qty": _qty_have,
		"payout": _payout_total,
		"detoured_to": _detoured_to,
		"freight_taken": _freight_taken,
		"report": str(_caravan["last_report"]),
	}


# 4. 英雄开路后交班给普通领队续跑（保留原车、未完托运合同与已核熟路；英雄回巡逻且不复制英雄技能）
static func handoff_hero_to_hired_leader(_state: Dictionary, _caravan_id: String, _squad: Dictionary, _new_leader_name: String) -> Dictionary:
	var _store: Dictionary = ensure_caravans_store(_state)
	if not _store["list"].has(_caravan_id):
		return {"ok": false, "reason": "caravan_not_found"}
	var _caravan: Dictionary = _store["list"][_caravan_id]
	if str(_caravan.get("leader_type", "")) != "hero":
		return {"ok": false, "reason": "not_hero_led"}
	if _new_leader_name.strip_edges().is_empty():
		return {"ok": false, "reason": "missing_hired_leader_name"}

	var _verified: Dictionary = _caravan.get("verified_route", {})
	if not str(_verified.get("backup_loc", "")).is_empty():
		_caravan["backup_loc"] = str(_verified["backup_loc"])
	_caravan["leader_type"] = "hired"
	_caravan["leader_uid"] = "hired_%s_handoff" % _caravan_id
	_caravan["leader_name"] = _new_leader_name.strip_edges()
	_caravan["bound_squad_uid"] = ""
	_caravan["standing_loop"] = true
	_caravan["status"] = "idle"
	# 释放英雄分队回空闲/巡逻
	_squad["status"] = "idle"
	_squad.erase("bound_caravan_id")
	return {
		"ok": true,
		"caravan_id": _caravan_id,
		"new_leader_name": _caravan["leader_name"],
		"backup_loc": _caravan["backup_loc"],
		"consigned_preserved": _caravan["consigned_cargo"].size(),
		"hero_released": true,
	}


# 5. 遇袭战损核算（按实扣损，找回人不自动补回车货）
static func apply_caravan_raid(_state: Dictionary, _caravan_id: String, _goods_uid: String, _lost_qty: int, _lost_cash: int) -> Dictionary:
	var _store: Dictionary = ensure_caravans_store(_state)
	if not _store["list"].has(_caravan_id):
		return {"ok": false, "reason": "caravan_not_found"}
	var _caravan: Dictionary = _store["list"][_caravan_id]
	var _have: int = int(_caravan["owned_cargo"].get(_goods_uid, 0))
	var _actual_lost_goods: int = mini(maxi(_lost_qty, 0), _have)
	var _actual_lost_cash: int = mini(maxi(_lost_cash, 0), int(_caravan["working_cash"]))
	_caravan["owned_cargo"][_goods_uid] = _have - _actual_lost_goods
	_caravan["working_cash"] = int(_caravan["working_cash"]) - _actual_lost_cash
	_caravan["status"] = "raided"
	return {
		"ok": true,
		"lost_goods": _actual_lost_goods,
		"lost_cash": _actual_lost_cash,
		"remaining_goods": _caravan["owned_cargo"][_goods_uid],
		"remaining_cash": _caravan["working_cash"],
	}


# 6. 单队召回 / 全队召回（先核对代运托运货，余货与现钱只归还一次）
static func recall_caravan(_state: Dictionary, _caravan_id: String, _squad: Dictionary = {}, _settle_consigned: bool = true) -> Dictionary:
	var _store: Dictionary = ensure_caravans_store(_state)
	if not _store["list"].has(_caravan_id):
		return {"ok": false, "reason": "caravan_not_found"}
	var _caravan: Dictionary = _store["list"][_caravan_id]
	if bool(_caravan.get("recalled_settled", false)):
		return {"ok": false, "reason": "already_recalled_no_double_refund", "returned_cash": 0, "returned_cargo": {}}

	# 若仍有未交割托运货且未选择交还，则列出待交接清单并阻断强拆
	var _consigned: Array = _caravan.get("consigned_cargo", [])
	if not _consigned.is_empty() and not _settle_consigned:
		return {"ok": false, "reason": "pending_consigned_handoff_required", "pending_consigned": _consigned.duplicate(true)}

	for lot in _consigned:
		var owner: Dictionary = D1.ensure_local_ledger(_state,lot.get("origin",C.LOC_LIGHT_VILLAGE)).buyers.weaver
		owner.stock[lot.uid] = int(owner.stock.get(lot.uid,0)) + int(lot.qty)
	var _returned_cash: int = int(_caravan["working_cash"])
	var _returned_cargo: Dictionary = _caravan["owned_cargo"].duplicate(true)
	var _consigned_returned_count: int = _consigned.size()

	_caravan["working_cash"] = 0
	_caravan["owned_cargo"] = {}
	_caravan["consigned_cargo"] = []
	_caravan["status"] = "recalled"
	_caravan["recalled_settled"] = true
	if not _squad.is_empty() and str(_squad.get("bound_caravan_id", "")) == _caravan_id:
		_squad["status"] = "idle"
		_squad.erase("bound_caravan_id")

	return {
		"ok": true,
		"caravan_id": _caravan_id,
		"returned_cash": _returned_cash,
		"returned_cargo": _returned_cargo,
		"consigned_returned_to_owners": _consigned_returned_count,
	}


static func recall_all_caravans(_state: Dictionary, _squads_by_uid: Dictionary = {}) -> Dictionary:
	var _store: Dictionary = ensure_caravans_store(_state)
	var _total_cash: int = 0
	var _recalled_ids: Array = []
	for _cid in _store["list"].keys():
		var _c: Dictionary = _store["list"][_cid]
		if bool(_c.get("recalled_settled", false)):
			continue
		var _sq: Dictionary = _squads_by_uid.get(str(_c.get("bound_squad_uid", "")), {})
		var _r: Dictionary = recall_caravan(_state, _cid, _sq, true)
		if bool(_r.get("ok", false)):
			_total_cash += int(_r["returned_cash"])
			_recalled_ids.append(_cid)
	return {"ok": true, "recalled_count": _recalled_ids.size(), "recalled_ids": _recalled_ids, "total_returned_cash": _total_cash}


# 从玩家/主队真实资产实扣车马与周转款组建商队（任一校验失败全额回滚），并区分回款与净利
static func create_hired_caravan_from_assets(_state: Dictionary, _source_assets: Dictionary, _params: Dictionary) -> Dictionary:
	var _need_carts: int = maxi(int(_params.get("carts", 1)), 0)
	var _need_cash: int = maxi(int(_params.get("working_cash", 0)), 0)
	var _have_carts: int = int(_source_assets.get("carts", 0))
	var _have_cash: int = int(_source_assets.get("cash", 0))
	if _have_carts < _need_carts or _have_cash < _need_cash:
		return {"ok": false, "reason": "insufficient_source_assets", "have_carts": _have_carts, "have_cash": _have_cash}
	var _res: Dictionary = create_hired_caravan(_state, _params)
	if not bool(_res.get("ok", false)):
		return _res
	_source_assets["carts"] = _have_carts - _need_carts
	_source_assets["cash"] = _have_cash - _need_cash
	var _c: Dictionary = _res["caravan"]
	_c["purchase_cost"] = maxi(int(_params.get("purchase_cost", 0)), 0)
	_c["sales_revenue"] = 0
	_c["operating_expenses"] = 0
	_c["net_profit"] = 0
	return _res


static func compute_caravan_net_profit(_caravan: Dictionary, _days_elapsed: int = 1, _raid_loss_value: int = 0) -> Dictionary:
	var _rev: int = int(_caravan.get("total_profit", 0))
	var _buy_cost: int = int(_caravan.get("purchase_cost", 0))
	var _wages: int = int(_caravan.get("daily_wage", 12)) * maxi(_days_elapsed, 0)
	var _food_cost: int = int(_caravan.get("guards", 0)) * 2 * maxi(_days_elapsed, 0)
	var _net: int = _rev - _buy_cost - _wages - _food_cost - maxi(_raid_loss_value, 0)
	_caravan["sales_revenue"] = _rev
	_caravan["operating_expenses"] = _wages + _food_cost
	_caravan["net_profit"] = _net
	return {"sales_revenue": _rev, "purchase_cost": _buy_cost, "wages": _wages, "food_cost": _food_cost, "raid_loss": _raid_loss_value, "net_profit": _net}




static func _default_dest_for(_origin_code: String) -> String:
	if _origin_code == EconomyMarketBgConstants.LOC_KRISTALA:
		return EconomyMarketBgConstants.LOC_DELA
	return EconomyMarketBgConstants.LOC_KRISTALA


static func _is_caravan_active(_c: Dictionary) -> bool:
	return not (str(_c.get("status", "idle")) in ["recalled", "parked"])


static func create_hired_caravan_from_ws(
	_origin_code: String,
	_dest_code: String = "",
	_goods_uid: String = "",
	_capital: int = 300,
	_carts: int = 1
) -> Dictionary:
	var _state: Dictionary = EconomyMarketBgUtils.get_state()
	if not bool(_state.get("enabled", false)):
		return {"ok": false, "reason": "market_disabled"}
	var _dest: String = _dest_code if not _dest_code.is_empty() else _default_dest_for(_origin_code)
	var _goods: String = _goods_uid if not _goods_uid.is_empty() else EconomyMarketBgConstants.GOODS_WAX
	var _cart_fee: int = maxi(_carts, 1) * 50
	var _total_cost: int = maxi(_capital, 100) + _cart_fee
	var _have_cash: int = WSData.get_player_money()
	if _have_cash < _total_cost:
		return {"ok": false, "reason": "insufficient_cash", "need": _total_cost, "have": _have_cash}
	var _assets: Dictionary = {"carts": maxi(_carts, 1), "cash": _have_cash}
	var _res: Dictionary = create_hired_caravan_from_assets(_state, _assets, {
		"origin_loc": _origin_code,
		"dest_loc": _dest,
		"goods_uid": _goods,
		"working_cash": maxi(_capital, 100),
		"carts": maxi(_carts, 1),
		"guards": 2,
		"leader_name": "雇佣大车头",
		"purchase_cost": _cart_fee,
	})
	if not bool(_res.get("ok", false)):
		return _res
	if not WSData.update_money(-_total_cost, true):
		var _store: Dictionary = ensure_caravans_store(_state)
		_store["list"].erase(str(_res.get("caravan_id", "")))
		return {"ok": false, "reason": "ws_deduct_failed"}
	var _c: Dictionary = _res["caravan"]
	_c["goods_uid"] = _goods
	_c["days_elapsed"] = 0
	return _res


static func find_caravan_by_hero_uid(_hero_uid: String, _state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _list: Dictionary = ensure_caravans_store(_st)["list"]
	for _cid in _list.keys():
		var _c: Dictionary = _list[_cid]
		if _is_caravan_active(_c) and str(_c.get("leader_type", "")) == "hero" and str(_c.get("leader_uid", "")) == _hero_uid:
			return _c
	return {}


static func find_first_hired_caravan(_state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _list: Dictionary = ensure_caravans_store(_st)["list"]
	for _cid in _list.keys():
		var _c: Dictionary = _list[_cid]
		if _is_caravan_active(_c) and str(_c.get("leader_type", "")) == "hired":
			return _c
	return {}


static func assign_hero_uid_to_caravan(
	_hero_uid: String,
	_caravan_id: String = "",
	_directive: String = "steady_profit",
	_state: Dictionary = {}
) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _cid: String = _caravan_id
	if _cid.is_empty():
		var _first: Dictionary = find_first_hired_caravan(_st)
		if _first.is_empty():
			return {"ok": false, "reason": "no_hired_caravan"}
		_cid = str(_first.get("caravan_id", ""))
	var _squad: Dictionary = {"hero_uid": _hero_uid, "uid": _hero_uid, "status": "idle"}
	return assign_hero_squad_to_caravan(_st, _cid, _squad, _directive)


static func handoff_hero_uid_from_caravan(
	_hero_uid: String,
	_new_leader_name: String = "雇佣大车头",
	_state: Dictionary = {}
) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _c: Dictionary = find_caravan_by_hero_uid(_hero_uid, _st)
	if _c.is_empty():
		return {"ok": false, "reason": "hero_not_leading"}
	var _cid: String = str(_c.get("caravan_id", ""))
	var _squad: Dictionary = {"hero_uid": _hero_uid, "uid": _hero_uid, "status": "lead_caravan", "caravan_id": _cid}
	return handoff_hero_to_hired_leader(_st, _cid, _squad, _new_leader_name)


static func recall_all_caravans_to_ws(_state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _res: Dictionary = recall_all_caravans(_st, {})
	var _returned_cash: int = int(_res.get("total_returned_cash", 0))
	if _returned_cash > 0:
		WSData.update_money(_returned_cash, true)
	return _res


static func get_active_caravans_summary(_state: Dictionary = {}) -> String:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _list: Dictionary = ensure_caravans_store(_st)["list"]
	var _lines: Array = []
	for _cid in _list.keys():
		var _c: Dictionary = _list[_cid]
		if not _is_caravan_active(_c):
			continue
		var _ltype: String = "英雄领队" if str(_c.get("leader_type", "")) == "hero" else "雇佣领队"
		var _orig: String = str(_c.get("origin_loc", ""))
		var _dest: String = str(_c.get("dest_loc", _default_dest_for(_orig)))
		var _np: Dictionary = compute_caravan_net_profit(_c, maxi(int(_c.get("days_elapsed", 1)), 1), 0)
		_lines.append("%s(%s): %s->%s 现金%d 净利%d" % [
			str(_c.get("leader_name", _ltype)), _ltype, _orig, _dest,
			int(_c.get("working_cash", 0)), int(_np.get("net_profit", 0))
		])
	if _lines.is_empty():
		return "目前没有在途自建商队。"
	return "；".join(_lines)


static func on_day_pass(_state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not bool(_st.get("enabled", false)):
		return {"ok": false, "stepped": 0}
	var _list: Dictionary = ensure_caravans_store(_st)["list"]
	var _stepped: int = 0
	for _cid in _list.keys():
		var _c: Dictionary = _list[_cid]
		if not _is_caravan_active(_c):
			continue
		_c["days_elapsed"] = int(_c.get("days_elapsed", 0)) + 1
		var _orig: String = str(_c.get("origin_loc", EconomyMarketBgConstants.LOC_LIGHT_VILLAGE))
		var _dest: String = str(_c.get("dest_loc", _default_dest_for(_orig)))
		var _goods: String = str(_c.get("goods_uid", EconomyMarketBgConstants.GOODS_WAX))
		run_caravan_trip(_st, str(_cid), {
			"buy_location": _orig,
			"sell_location": _dest,
			"goods_uid": _goods,
			"qty": 1,
		})
		compute_caravan_net_profit(_c, int(_c.get("days_elapsed", 1)), 0)
		_stepped += 1
	return {"ok": true, "stepped": _stepped}
