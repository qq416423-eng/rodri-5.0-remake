# 经营支柱终极总方案 · 交付二核心：自建商队（普通领队 / 分队英雄开路与熟路交班）
#
# 职责：
#   1. 车、货与商队账独立归属玩家（按 caravan_id 存车马、雇员、周转款、货权、路线、合同）
#   2. 两种领队共用同一套购货/运输/验货/结算/召回引擎：
#      - 普通雇佣领队（无需英雄、封地或分号）：按固定路线、价格上下限、备选买主稳定跑商，绝不贱卖
#      - 分队英雄带队：绑定空闲分队（可护货自卫，不主动追敌或兼任巡逻、差事），按见闻动态绕道（如光村修机卖蜡+接回程布托运）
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
		"goods_uid": str(_params.get("goods_uid", "")),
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
		"directive": str(_params.get("directive", "steady_profit")),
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
	if _caravan.get("accounted_live", false) and EconomyDispatchUtils.hero_has_dispatch(_hero_uid):
		return {"ok": false, "reason": "squad_busy_must_handoff_first"}
	if _caravan.status != "idle" or _caravan.leader_type != "hired" or _caravan.get("recall_requested", false):
		return {"ok": false, "reason": "caravan_unavailable"}
	if not find_caravan_by_hero_uid(_hero_uid, _state).is_empty():
		return {"ok": false, "reason": "hero_already_leading"}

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
	if _caravan.get("accounted_live", false):
		return {"ok": false, "reason": "wait_for_live_arrival"}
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
	if _caravan.get("recalled_settled", false) or str(_squad.get("hero_uid", "")) != _caravan.leader_uid:
		return {"ok": false, "reason": "hero_not_leading"}
	# 已出发的实体车队不能通过交班消失，避开正在追赶或交战的敌军。
	if _new_leader_name.strip_edges().is_empty():
		return {"ok": false, "reason": "missing_hired_leader_name"}
	if _caravan.has("map_team_uid"):
		var leader: MWTeam = WSData.get_team_node(_caravan.map_team_uid)
		if _caravan.status != "idle" or not is_instance_valid(leader) or leader.get_current_battle_id() != "" or _caravan.has("encounter"):
			return {"ok": false, "reason": "wait_for_return"}
		release_escort(_caravan)

	var _verified: Dictionary = _caravan.get("verified_route", {})
	if not str(_verified.get("backup_loc", "")).is_empty():
		_caravan["backup_loc"] = str(_verified["backup_loc"])
	_caravan.erase("map_team_uid")
	_caravan["leader_type"] = "hired"
	_caravan["leader_uid"] = "hired_%s_handoff" % _caravan_id
	_caravan["leader_name"] = _new_leader_name.strip_edges()
	_caravan["bound_squad_uid"] = ""
	_caravan["standing_loop"] = true
	# 实机交班只换领队，保留当前去程、返程及预计到达日。
	if not _caravan.get("accounted_live", false):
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
	if _caravan.get("recalled_settled", false) or _caravan.status == "raided" or _caravan.get("raid_pending", false):
		return {"ok": false, "reason": "inactive_or_already_raided"}
	var _have: int = int(_caravan["owned_cargo"].get(_goods_uid, 0))
	var _actual_lost_goods: int = mini(maxi(_lost_qty, 0), _have)
	var _actual_lost_cash: int = mini(maxi(_lost_cash, 0), int(_caravan["working_cash"]))
	if _caravan.get("accounted_live", false):
		if _caravan.status not in ["en_route", "returning"]:
			return {"ok": false, "reason": "not_on_road"}
		_actual_lost_cash = mini(_actual_lost_cash, _available_trip_cash(_caravan))
		# 自购货款已经记入成本。战损另记丢失的现钱和件数，不重复扣采购价。
		_caravan["raid_pending"] = true
		_caravan["raid_cash_loss"] = int(_caravan.get("raid_cash_loss", 0)) + _actual_lost_cash
		_store["lost_cash"] = int(_store.get("lost_cash", 0)) + _actual_lost_cash
		if _actual_lost_goods > 0:
			var lost: Dictionary = _store.get("lost_goods", {})
			lost[_goods_uid] = int(lost.get(_goods_uid, 0)) + _actual_lost_goods
			_store["lost_goods"] = lost
		_caravan.last_report = "商队遇袭，请召回领取余款和剩余货物。"
	if _actual_lost_goods > 0:
		_caravan["owned_cargo"][_goods_uid] = _have - _actual_lost_goods
	_caravan["working_cash"] = int(_caravan["working_cash"]) - _actual_lost_cash
	_caravan["status"] = "raided"
	return {
		"ok": true,
		"lost_goods": _actual_lost_goods,
		"lost_cash": _actual_lost_cash,
		"remaining_goods": _have - _actual_lost_goods,
		"remaining_cash": _caravan["working_cash"],
	}


# 6. 单队召回 / 全队召回（先核对代运托运货，余货与现钱只归还一次）
static func recall_caravan(_state: Dictionary, _caravan_id: String, _squad: Dictionary = {}, _settle_consigned: bool = true) -> Dictionary:
	# 地图商队必须走到场领取流程，避免只清商队账而未把余款和余货交给玩家。
	var cart: Dictionary = ensure_caravans_store(_state).list.get(_caravan_id, {})
	if cart.get("accounted_live", false):
		return {"ok": false, "reason": "collect_at_origin"}
	return _settle_recall(_state, _caravan_id, _squad, _settle_consigned)


static func _settle_recall(_state: Dictionary, _caravan_id: String, _squad: Dictionary, _settle_consigned: bool) -> Dictionary:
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
	_buy_cost += int(_caravan.get("goods_cost", 0))
	var _wages: int = int(_caravan.get("daily_wage", 12)) * maxi(_days_elapsed, 0)
	var _food_cost: int = int(_caravan.get("guards", 0)) * 2 * maxi(_days_elapsed, 0)
	if _caravan.get("accounted_live", false):
		_wages = int(_caravan.get("paid_expenses", 0))
		_food_cost = 0
		_raid_loss_value = int(_caravan.get("raid_cash_loss", 0))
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
	if _origin_code != D1.current_trade_location() or _origin_code.is_empty() or _origin_code == D1.LOC_SKAR:
		return {"ok": false, "reason": "invalid_origin"}
	var _dest: String = _dest_code if not _dest_code.is_empty() else _default_dest_for(_origin_code)
	if _dest == _origin_code or not EconomyMarketBgConstants.CITY_LOCATIONS.has(_dest):
		return {"ok": false, "reason": "invalid_destination"}
	var _goods: String = _goods_uid if not _goods_uid.is_empty() else EconomyMarketBgConstants.GOODS_WAX
	if _goods not in C.CORE_GOODS:
		return {"ok": false, "reason": "unsupported_goods"}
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
	# 从市集自动配货的拼车线路。手工指定货品的包车按合同计价。
	_c["shared_route"] = _goods_uid.is_empty()
	if _c.shared_route:
		_c.daily_wage = 3
		_c.guards = 1
	_c["days_elapsed"] = 0
	_c["accounted_live"] = true
	_c["created_day"] = int(WSData.system_counter)
	_c["goods_cost"] = 0
	_c["paid_expenses"] = 0
	_state.player_net_cash_out += int(_c.working_cash)
	return _res


static func is_leading_live(hero_uid: String) -> bool:
	if hero_uid.is_empty():
		return false
	var state: Dictionary = WSData.economy_data.get(C.DATA_KEY, {})
	return state.has(CARAVANS_KEY) and not find_caravan_by_hero_uid(hero_uid, state).is_empty()


static func find_caravan_by_hero_uid(_hero_uid: String, _state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _list: Dictionary = _st.get(CARAVANS_KEY, {}).get("list", {})
	for _cid in _list:
		var _c: Dictionary = _list[_cid]
		if _is_caravan_active(_c) and str(_c.get("leader_type", "")) == "hero" and str(_c.get("leader_uid", "")) == _hero_uid:
			return _c
	return {}


static func find_first_hired_caravan(_state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _list: Dictionary = ensure_caravans_store(_st)["list"]
	for _cid in _list:
		var _c: Dictionary = _list[_cid]
		if _is_caravan_active(_c) and str(_c.get("leader_type", "")) == "hired":
			return _c
	return {}


static func assign_hero_uid_to_caravan(
	_hero_uid: String,
	_caravan_id: String = "",
	_directive: String = "steady_profit",
	_state: Dictionary = {},
	pause_patrol: bool = false
) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _cid: String = _caravan_id
	var loc := D1.current_trade_location()
	if loc.is_empty():
		return {"ok": false, "reason": "must_meet_at_origin"}
	if _cid.is_empty():
		for candidate in ensure_caravans_store(_st).list.values():
			if candidate.leader_type == "hired" and candidate.status == "idle" and candidate.origin_loc == loc and candidate.current_loc == loc and not candidate.get("recall_requested", false):
				_cid = candidate.caravan_id
				break
		if _cid.is_empty():
			return {"ok": false, "reason": "no_hired_caravan"}
	var caravan: Dictionary = ensure_caravans_store(_st).list.get(_cid, {})
	var squad = DialogueCustomUtils._get_appointed_team_node(_hero_uid)
	if caravan.is_empty() or not is_instance_valid(squad) or find_caravan_by_hero_uid(_hero_uid, _st).size() > 0:
		return {"ok": false, "reason": "squad_unavailable"}
	if not can_take_over_here(caravan, squad, loc, pause_patrol):
		return {"ok": false, "reason": "squad_or_caravan_busy"}
	var assignment := {"hero_uid": _hero_uid, "hero_name": squad.json.get("team_name", _hero_uid), "status": "idle"}
	var result := assign_hero_squad_to_caravan(_st, _cid, assignment, _directive)
	if result.ok:
		caravan.map_team_uid = squad.json.uid
		squad.reset_move_target_node()
		squad.change_status_to_idle()
	return result


static func can_take_over_here(cart: Dictionary, squad: MWTeam, loc: String, pause_patrol: bool) -> bool:
	if loc.is_empty() or cart.get("origin_loc") != loc or cart.get("current_loc") != loc \
			or cart.get("leader_type") != "hired" or cart.get("status") != "idle" or cart.get("recall_requested", false):
		return false
	if not is_instance_valid(squad) or squad.is_queued_for_deletion() or not squad.is_appointed_squad() or squad.get_current_battle_id() != "":
		return false
	var hero_uid: String = squad.json.appointed_leader_uid
	if squad.json.has("field_order") or is_leading_live(hero_uid) or EconomyDispatchUtils.hero_has_dispatch(hero_uid):
		return false
	var behavior: Dictionary = squad.json.get("behavior_data", {})
	if behavior.get("appointed_state") in ["FOLLOWING", "COMBAT_FOLLOW"] or behavior.get("patrol_mode") == "replenish":
		return false
	var status := squad.get_status()
	var patrol: bool = behavior.get("patrol_radius", 0) > 0
	if patrol and not pause_patrol:
		return false
	if status != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE:
		if not patrol or (status != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.THINKING \
				and not (status == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.MOVE and squad.move_type == MWTeamConstants.MOVE_TYPE_ENUM.FIXED)):
			return false
	if squad.is_in_location:
		return squad.in_location_code == loc
	var place: MWLocationBase = GlobalLocationData.get_location_node(loc)
	return is_instance_valid(place) and (squad.global_position.distance_to(place.global_position) <= 32.0 \
		or squad.global_position.distance_to(place.get_near_entrance_position(squad.global_position)) <= 32.0)


static func _resume_patrol(hero_uid: String) -> void:
	var squad = DialogueCustomUtils._get_appointed_team_node(hero_uid)
	if is_instance_valid(squad) and squad.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE \
			and squad.json.get("behavior_data", {}).get("patrol_radius", 0) > 0:
		squad.change_status_to_thinking()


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
	var result := handoff_hero_to_hired_leader(_st, _cid, _squad, _new_leader_name)
	if result.ok:
		var released = DialogueCustomUtils._get_appointed_team_node(_hero_uid)
		if is_instance_valid(released) and released.get_current_battle_id() == "":
			released.reset_move_target_node()
			released.change_status_to_thinking()
		_resume_patrol(_hero_uid)
	return result


static func can_repeat_here(cart: Dictionary, loc: String) -> bool:
	return not loc.is_empty() and cart.get("accounted_live", false) and cart.status == "idle" \
		and cart.current_loc == loc and cart.origin_loc == loc and cart.get("trip_completed", false) \
		and not cart.get("standing_loop", false) and not cart.get("recall_requested", false)


static func enable_repeat_here(id: String) -> bool:
	var state := EconomyMarketBgUtils.get_state()
	var cart: Dictionary = state.get(CARAVANS_KEY, {}).get("list", {}).get(id, {})
	if not state.get("enabled", false) or not can_repeat_here(cart, D1.current_trade_location()):
		return false
	cart.standing_loop = true
	cart.last_report = "下次过日按指定路线发车。" if cart.get("fixed_contract", false) else "下次过日重新询价选线。"
	return true


static func recall_all_caravans_to_ws(_state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var result := {"ok": true, "recalled_count": 0, "total_returned_cash": 0, "pending": 0}
	var loc := D1.current_trade_location()
	for cart in ensure_caravans_store(_st).list.values():
		if cart.get("recalled_settled", false):
			continue
		if cart.status == "raided" and cart.get("accounted_live", false):
			# 余货随车返回，不直接转入背包，也不在下一次召回时重置返程日。
			var market := D1.get_reference_market_code(cart.origin_loc)
			var days := get_effective_travel_days(cart.dest_loc, market, _st, cart)
			cart.status = "returning"
			cart.arrival_day = int(WSData.system_counter) + days
			cart.last_report = "遇袭后正带余货返程。"
		if not loc.is_empty() and loc == cart.origin_loc and cart.status in ["idle", "parked", "arrived"] and cart.current_loc == loc:
			var returned := _collect_caravan(_st, cart)
			if returned.ok:
				result.recalled_count += 1
				result.total_returned_cash += int(returned.returned_cash)
		else:
			cart["recall_requested"] = true
			result.pending += 1
	return result


static func _collect_caravan(state: Dictionary, cart: Dictionary) -> Dictionary:
	var result := _settle_recall(state, cart.caravan_id, {}, true)
	if not result.ok:
		return result
	release_escort(cart)
	if cart.get("leader_type") == "hero":
		_resume_patrol(str(cart.leader_uid))
	WSData.update_money(int(result.returned_cash))
	if cart.get("accounted_live", false):
		state.player_net_cash_out -= int(result.returned_cash)
	for uid in result.returned_cargo:
		var quantity := int(result.returned_cargo[uid])
		EconomyMarketBgUtils._add_goods_to_bag(uid, quantity)
		if cart.get("accounted_live", false):
			state.stats.player_net_sold[uid] -= quantity
	return result



static func get_active_caravans_summary(_state: Dictionary = {}) -> String:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _list: Dictionary = ensure_caravans_store(_st)["list"]
	var _lines: Array = []
	for _cid in _list:
		var _c: Dictionary = _list[_cid]
		if not _is_caravan_active(_c):
			continue
		var _ltype: String = "英雄" if str(_c.get("leader_type", "")) == "hero" else "雇佣"
		var _orig: String = str(_c.get("origin_loc", ""))
		var _dest: String = str(_c.get("dest_loc", _default_dest_for(_orig)))
		var _np: Dictionary = compute_caravan_net_profit(_c, maxi(int(_c.get("days_elapsed", 1)), 1), 0)
		var _st_tag := "[在途]"
		var _raw_status := str(_c.get("status", "idle"))
		if _raw_status == "raided":
			_st_tag = "[遇袭]"
		elif _raw_status == "idle" and _c.get("recall_requested", false):
			_st_tag = "[可领款]"
		elif _c.get("recall_requested", false):
			_st_tag = "[返程]"
		elif _raw_status == "idle" and _c.get("trip_completed", false) and not _c.get("standing_loop", false):
			_st_tag = "[可领款]"
		elif _raw_status == "idle":
			_st_tag = "[待发]"
		var _line := "%s %s(%s) %s→%s｜现金%d 净利%d" % [
			_st_tag, str(_c.get("leader_name", _ltype)), _ltype,
			D1.get_location_display_name(_orig), D1.get_location_display_name(_dest),
			int(_c.get("working_cash", 0)), int(_np.get("net_profit", 0))
		]
		if _c.has("escort_uid"):
			_line += " · 护送中"
		if not str(_c.get("last_report", "")).is_empty():
			_line += "（%s）" % str(_c.last_report)
		if _c.has("trip_strategy") and _c.trip_strategy != _c.get("directive"):
			_line += " · 新策略下趟生效"
		_line += " · 成交%d趟 · 熟练优惠%d%%" % [int(_c.get("successful_runs", 0)), mini(3, int(_c.get("successful_runs", 0)) / 3)]
		_lines.append(_line)
	if _lines.is_empty():
		return "目前没有在途自建商队。"
	return "\n".join(_lines)


static func on_day_pass(_state: Dictionary = {}, simulation_day: int = -1) -> Dictionary:
	var state := _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not state.get("enabled", false):
		return {"ok": false, "stepped": 0}
	var day: int = simulation_day if simulation_day >= 0 else int(WSData.system_counter)
	var stepped := 0
	for cart in state.get(CARAVANS_KEY, {}).get("list", {}).values():
		if day < int(cart.get("created_day", -1)) or int(cart.get("last_run_day", -1)) >= day:
			continue
		if not _is_caravan_active(cart) or cart.status == "raided":
			continue
		if cart.status == "idle" and (cart.get("recall_requested", false) or (cart.get("trip_completed", false) and not cart.get("standing_loop", false))):
			continue
		if not cart.get("accounted_live", false):
			# 旧版玩家商队本金已从主队扣除。迁移时登记一次入账。
			state.player_net_cash_out += int(cart.working_cash)
			for uid in cart.owned_cargo:
				if state.stats.player_net_sold.has(uid):
					state.stats.player_net_sold[uid] += int(cart.owned_cargo[uid])
			cart["accounted_live"] = true
		cart["last_run_day"] = day
		if cart.has("encounter"):
			continue
		if cart.has("map_team_uid") and not _at_waypoint(cart):
			cart.last_report = "等领队实际到站，尚未结算。"
			continue
		_step_live_caravan(state, cart, day)
		if cart.has("map_team_uid"):
			_at_waypoint(cart)
		stepped += 1
	return {"ok": true, "stepped": stepped}


static func _step_live_caravan(state: Dictionary, cart: Dictionary, day: int) -> void:
	var origin: String = cart.origin_loc
	var destination: String = cart.dest_loc
	var goods: String = cart.get("goods_uid", C.GOODS_WAX)
	var origin_market := D1.get_reference_market_code(origin)
	var source: Dictionary = state.actors.get(C.NODE_PRIMARY_ACTOR.get(origin_market, ""), {})
	if cart.status == "returning":
		if day >= int(cart.get("arrival_day", day)):
			if EconomyMarketPilot1BUtils.is_route_disrupted(state, destination, origin_market, day):
				cart.last_report = "返程道路中断，等待通行。"
				return
			if cart.has("backhaul") and not cart.get("recall_requested", false):
				_finish_backhaul(state, cart, day)
			cart.current_loc = origin
			cart.status = "idle"
			cart.trip_completed = true
			release_escort(cart)
			var _ov_note: String = _apply_fleet_overhead_and_directive(state, cart, day)
			cart.last_report = "已回到出发地。" + str(cart.get("return_report", "")) + _ov_note
			cart.erase("return_report")
			if not cart.get("standing_loop", false) and GlobalMessageInterface != null and GlobalMessageInterface.has_method("show_center_message"):
				GlobalMessageInterface.show_center_message("商队已返回出发地待命，可在市集「商队与托管」领款或开启自动循环。", 2.5)
		return
	if cart.status == "en_route":
		if day < int(cart.arrival_day):
			return
		if EconomyMarketPilot1BUtils.is_route_disrupted(state, origin_market, destination, day):
			cart.last_report = "道路中断，带货返程。"
		elif not cart.get("recall_requested", false):
			var _road_hazard_note: String = _resolve_hired_caravan_road_risk(state, cart, goods, day)
			# 路线按实际买方余额与库存结算。英雄接管沿用相同底价。
			var cargo := int(cart.owned_cargo.get(goods, 0))
			var opts := {"min_unit_price":int(cart.price_floor), "internal_transfer":true, "caravan_id":cart.caravan_id, "knows_light_village":false}
			var quote := D1.preview_direct_sell(state, destination, goods, cargo, "", opts)
			if quote.deliverable_qty > 0:
				var sale := D1.commit_direct_sell(state, destination, goods, cargo, quote, "", "%s_live_%d" % [cart.caravan_id, day], opts)
				if sale.ok:
					_record_route_congestion(state, origin_market, destination, goods, day)
					EconomyLocalEvolutionUtils.record_freight(state, destination, day, cart.caravan_id, sale.delivered_qty)
					cart.owned_cargo[goods] -= int(sale.delivered_qty)
					cart.working_cash += int(sale.payout)
					cart.total_profit += int(sale.payout)
					if int(sale.delivered_qty) > 0:
						cart["successful_runs"] = int(cart.get("successful_runs", 0)) + 1
					cart.last_report = sale.summary_line + (_road_hazard_note if not _road_hazard_note.is_empty() else "")
					if cart.get("shared_route", false) and not cart.get("fixed_contract", false) and (cart.leader_type == "hero" or int(cart.get("successful_runs", 0)) >= 3) and cart.owned_cargo.values().all(func(q): return q == 0):
						_load_backhaul(state, cart, day)
			else:
				cart.last_report = "抵达后没有达到底价的买家，余货带回。"
		cart.current_loc = destination
		cart.status = "returning"
		cart.arrival_day = day + get_effective_travel_days(destination, origin_market, state, cart)
		return
	if cart.get("recall_requested", false):
		return
	if cart.has("backhaul"):
		_finish_backhaul(state, cart, day)
		if cart.has("backhaul"):
			cart.last_report = "返程货暂时无人收购，可在出发地召回取货。"
			return
	# 积压的返程货卖完后再按今日资金、行情和路况选线。
	if cart.status == "idle" and cart.get("shared_route", false) and not cart.get("fixed_contract", false):
		_smart_reroute_standing_caravan(state, cart, day)
		if not cart.get("route_ready", false):
			cart.last_report = "暂无覆盖往返费用的订单，明日再询价。"
			return
		destination = cart.dest_loc
		goods = cart.goods_uid
	if source.is_empty() or not C.CORE_GOODS.has(goods) or EconomyMarketPilot1BUtils.is_route_disrupted(state, origin_market, destination, day):
		cart.last_report = "没有可用的货源或商路。"
		return
	var travel_days := get_effective_travel_days(origin_market, destination, state, cart)
	var return_days := get_effective_travel_days(destination, origin_market, state, cart)
	var operating := (int(cart.daily_wage) + int(cart.guards) * 2) * (travel_days + return_days)
	var ref_price := int(C.REF_PRICE[goods])
	var market_price := EconomyMarketBgUtils.get_node_unit_price(state, origin_market, goods) if state.get("nodes", {}).has(origin_market) else ref_price
	var floor_price := maxi(1, int(round(float(ref_price) * 0.75)))
	var price := maxi(floor_price, market_price)
	var buy := int(cart.owned_cargo.get(goods, 0)) == 0
	var quantity := 1 if buy else int(cart.owned_cargo[goods])
	var pooled: bool = cart.get("shared_route", false)
	if pooled:
		var free := EconomyStage2MarketUtils.get_sellable_stock(state, C.NODE_PRIMARY_ACTOR[origin_market], goods)
		price = wholesale_cost(market_price, ref_price, free, int(cart.get("successful_runs", 0)))
		if buy:
			quantity = mini(int(cart.capacity), maxi(0, free - 1))
	if buy and price > int(cart.get("buy_cap", price)):
		cart.last_report = "货价超过收购上限。"
		return
	var trade := EconomyStage6StateFinanceWarUtils.get_live_route_trade_effect(state, origin_market, destination, goods, price, day, true)
	if trade.blocked:
		cart.last_report = "沿线禁运，暂缓出发。"
		return
	var duty := int(trade.tariff_per_unit)
	var trip_fee := _route_fee(state, cart)
	if pooled:
		var margin := -operating - trip_fee
		var load_count := 0
		var funds := int(cart.working_cash) - int(cart.return_reserve_cash) - trip_fee
		var min_price := maxi(int(cart.price_floor), duty + (price if buy else 0) + 1)
		for offer in D1.preview_direct_sell(state, destination, goods, quantity, "", {"min_unit_price":min_price, "knows_light_village":false}).allocations:
			for i in range(offer.qty):
				if operating + (load_count + 1) * (duty + (price if buy else 0)) > funds:
					break
				margin += int(offer.unit_price) - duty - (price if buy else 0)
				load_count += 1
		if margin <= 0 or load_count == 0:
			cart.last_report = "余货、需求或差价不足，暂不发车。"
			return
		if buy:
			quantity = load_count
	var tariff := duty * quantity
	var expense := operating + tariff + (price * quantity if buy else 0)
	if buy and EconomyStage2MarketUtils.get_sellable_stock(state, C.NODE_PRIMARY_ACTOR[origin_market], goods) <= 1:
		cart.last_report = "产地暂无可售余货。"
		return
	if int(cart.working_cash) - int(cart.return_reserve_cash) < expense + trip_fee:
		cart.last_report = "周转款不足，商队停在出发地。"
		return
	if buy:
		source.stock[goods] -= quantity
		cart.owned_cargo[goods] = quantity
		cart.goods_cost = int(cart.get("goods_cost", 0)) + price * quantity
	cart.working_cash -= expense
	source.cash += expense - tariff
	EconomyStage6StateFinanceWarUtils.settle_route_tariffs(state, trade.get("levies", []), tariff)
	cart.paid_expenses = int(cart.get("paid_expenses", 0)) + operating + tariff
	# 中途切策略只影响下一趟，不改变已付行程、遇袭概率或本次应收费用。
	cart.trip_strategy = cart.get("directive", "steady_profit")
	cart.trip_fee = trip_fee
	cart.days_elapsed = int(cart.get("days_elapsed", 0)) + travel_days
	cart.current_loc = origin
	cart.arrival_day = day + travel_days
	cart.status = "en_route"
	cart.last_report = "商队已装货上路。"

# 大宗余货有折让，成交每三趟多让一点，最多三点。始终保护产地底价。
static func wholesale_cost(market: int, ref: int, free: int, runs: int = 0) -> int:
	# 积压六件以上的批次可签产地长约，零售短缺溢价只计一部分。
	if free >= 6 and market > ref:
		market = ref + (market - ref) / 3
	var discount := (24 if free >= 6 else (20 if free >= 4 else 12)) + clampi(runs / 3, 0, 3)
	return maxi(roundi(ref * 0.75), roundi(market * (100 - discount) / 100.0))


# 返程金和出发时约定、回家时才扣的费用不能用于采购或支付战损。
static func _available_trip_cash(cart: Dictionary) -> int:
	return maxi(0, int(cart.working_cash) - int(cart.return_reserve_cash) - int(cart.get("trip_fee", 0)))


static func _route_fee(state: Dictionary, cart: Dictionary) -> int:
	var strategy: String = cart.get("trip_strategy", cart.get("directive", ""))
	var fee := 6 if strategy == "express_sprint" else (8 if strategy == "safe_convoy" else 0)
	var base := maxi(4, int(cart.get("daily_wage", 3)) * 2)
	var summary := get_commercial_empire_summary(state)
	return fee + roundi(base * (float(summary.fleet_overhead_mult) - 1.0)) + int(summary.progressive_levy_per_trip)


# 仅实机接管绑定原分队，普通车夫继续按旅程日结。读档后重查实体距离。
static func _at_waypoint(cart: Dictionary) -> bool:
	var team := WSData.get_team_node(cart.map_team_uid) as MWTeamVillager
	if not is_instance_valid(team) or team.is_queued_for_deletion() or team.json.get("appointed_leader_uid") != cart.leader_uid or team.get_current_battle_id() != "":
		return false
	var code: String = cart.dest_loc if cart.status == "en_route" else cart.origin_loc
	var location := GlobalLocationData.get_location_node(code) as MWLocationBase
	if not is_instance_valid(location):
		team.change_status_to_idle()
		return false
	if team.is_in_location:
		return team.in_location_code == code
	var point := team.global_position
	if point.distance_to(location.global_position) <= 32 or point.distance_to(location.get_near_entrance_position(point)) <= 32:
		if team.get_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE:
			team.change_status_to_idle()
		return true
	if team.get_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.MOVE or team.current_target_location_code != code or team.move_type != MWTeamConstants.MOVE_TYPE_ENUM.LOCATION:
		team.move_to_location(code, false, false)
	return false

static func _load_backhaul(state: Dictionary, cart: Dictionary, day: int) -> void:
	var home := D1.get_reference_market_code(cart.origin_loc)
	if home == cart.dest_loc or EconomyMarketPilot1BUtils.is_route_disrupted(state, cart.dest_loc, home, day):
		return
	var actor: String = C.NODE_PRIMARY_ACTOR.get(cart.dest_loc, "")
	var seller: Dictionary = state.actors.get(actor, {})
	if seller.is_empty():
		return
	var available := _available_trip_cash(cart)
	var depot: bool = state.get("local_ledgers", {}).get(cart.origin_loc, {}).get("landmark") == "freight_depot"
	for uid in C.CORE_GOODS:
		if uid == cart.goods_uid:
			continue
		var free := EconomyStage2MarketUtils.get_sellable_stock(state, actor, uid) - 2
		var qty := mini(mini(free, cart.capacity), 2 if depot else 1)
		if qty <= 0:
			continue
		var price := int(C.REF_PRICE[uid] * 0.85)
		var tariff := EconomyStage6StateFinanceWarUtils.get_live_route_trade_effect(state, cart.dest_loc, home, uid, price, day, true)
		if tariff.blocked or price > available:
			continue
		var quote := D1.preview_direct_sell(state, cart.origin_loc, uid, qty)
		qty = int(quote.deliverable_qty)
		var duty := int(tariff.tariff_per_unit) * qty
		var cost := qty * price + duty
		if qty <= 0 or quote.total_payout <= cost or cost > available:
			continue
		seller.stock[uid] -= qty
		seller.cash += price * qty
		cart.working_cash -= cost
		cart.goods_cost += price * qty
		cart.paid_expenses += duty
		EconomyStage6StateFinanceWarUtils.settle_route_tariffs(state, tariff.get("levies", []), duty)
		cart.backhaul = uid
		cart.owned_cargo[uid] = qty
		cart.last_report += " 返程带回%s×%d。" % [C.GOODS_LABEL[uid], qty]
		return

static func _finish_backhaul(state: Dictionary, cart: Dictionary, day: int) -> void:
	var uid: String = cart.backhaul
	var qty: int = cart.owned_cargo.get(uid, 0)
	if qty <= 0:
		cart.erase("backhaul")
		return
	var quote := D1.preview_direct_sell(state, cart.origin_loc, uid, qty)
	if quote.deliverable_qty <= 0 or quote.total_payout < int(C.REF_PRICE[uid] * 0.85) * int(quote.deliverable_qty):
		return
	var sale := D1.commit_direct_sell(state, cart.origin_loc, uid, qty, quote, "", "%s_return_%d" % [cart.caravan_id, day], {"internal_transfer":true,"caravan_id":cart.caravan_id})
	if not sale.ok:
		return
	cart.working_cash += sale.payout
	cart.total_profit += sale.payout
	cart.owned_cargo[uid] -= sale.delivered_qty
	cart.return_report = sale.summary_line
	if cart.owned_cargo[uid] == 0:
		cart.erase("backhaul")
	var ledger: Dictionary = state.local_ledgers[cart.origin_loc]
	if ledger.get("backhaul_day", -1) != day:
		ledger.backhaul_day = day
		ledger.backhaul_qty = 0
		ledger.returned_carts = {}
	ledger.backhaul_qty += sale.delivered_qty
	ledger.returned_carts[cart.caravan_id] = true
	EconomyLocalEvolutionUtils.record_freight(state, cart.origin_loc, day, cart.caravan_id, sale.delivered_qty, true)


# 只有领队、分队和在途车号三者一致才可接战。读档后重新从编号找节点。
static func moving_cart(team: MWTeam) -> Dictionary:
	if not is_instance_valid(team) or not team.is_appointed_squad() or team.is_in_location or not team.is_open_detact \
			or team.is_queued_for_deletion() or not team.is_inside_tree() or WSData.get_team_node(team.json.uid) != team:
		return {}
	var state: Dictionary = WSData.economy_data.get(C.DATA_KEY, {})
	if not state.has(CARAVANS_KEY):
		return {}
	var cart := find_caravan_by_hero_uid(team.json.appointed_leader_uid, state)
	if cart.get("map_team_uid") != team.json.uid or not cart.get("accounted_live", false) or cart.status not in ["en_route", "returning"] or cart.get("raid_pending", false):
		return {}
	return cart


static func nearby_escort_power(cart: Dictionary, leader: MWTeam) -> int:
	var guard := WSData.get_team_node(cart.get("escort_uid", "")) as MWTeamVillager
	if not is_instance_valid(guard) or not guard.available_for_squad_battle() or not guard.is_appointed_squad():
		return 0
	var order: Dictionary = guard.json.get("field_order", {})
	if order.get("action") != "escort" or order.get("target") != leader.json.uid or order.get("cart_id") != cart.caravan_id \
			or order.get("deadline", 0) <= WSData.get_system_counter() or guard.global_position.distance_squared_to(leader.global_position) >= MWTeam.TEAM_CONTACT_DISTANCE_SQ:
		return 0
	return guard.get_combat_power()


static func release_escort(cart: Dictionary) -> void:
	if not cart.has("escort_uid"):
		return
	var guard := WSData.get_team_node(cart.escort_uid) as MWTeamVillager
	cart.erase("escort_uid")
	if is_instance_valid(guard) and not guard.is_queued_for_deletion() and guard.json.get("field_order", {}).get("cart_id") == cart.caravan_id:
		if guard.get_current_battle_id() != "":
			guard.json.erase("field_order")
		else:
			guard._end_field_order()


static func _road_message(message: String) -> void:
	GlobalMessageInterface.add_message({
		"content": message, "color": MessageConstants.MESSAGE_COLOR_ENUM.COMMON,
		"type": MessageConstants.MESSAGE_TYPE_ENUM.COMMON,
	})


static func begin_encounter(leader: MWTeam, enemy: MWTeam, battle: String) -> void:
	var cart := moving_cart(leader)
	if cart.is_empty() or cart.has("encounter") or not WSData.has_battle_id(battle) \
			or leader.get_current_battle_id() != battle or enemy.get_current_battle_id() != battle:
		return
	cart.encounter = {"battle":battle, "attacker":enemy.json.uid, "enemy_name":enemy.get_team_name()}
	cart.last_report = "%s往%s途中遭%s拦截，可派分队接应。" % [
		cart.leader_name, D1.get_location_display_name(cart.dest_loc if cart.status == "en_route" else cart.origin_loc), enemy.get_team_name()]
	_road_message(cart.last_report)


static func finish_encounter(leader: MWTeam, result: String) -> void:
	var state: Dictionary = WSData.economy_data.get(C.DATA_KEY, {})
	if not state.has(CARAVANS_KEY):
		return
	var cart := find_caravan_by_hero_uid(leader.json.appointed_leader_uid, state)
	var fight: Dictionary = cart.get("encounter", {})
	if fight.is_empty() or fight.battle != leader.get_current_battle_id() or cart.get("map_team_uid") != leader.json.uid:
		return
	cart.erase("encounter")
	var alive: bool = not TeamUtils.list_living_soldier_json(leader.json.team).is_empty()
	var saved := result == BattleConstants.BATTLE_RESULT_ENUM.VICTORY
	if saved and not alive and WSData.has_battle_id(fight.battle):
		# 玩家亲自救援获胜时，地图战斗记录已经回收，胜方由战场结果决定。
		# 自动战斗把双方同归于尽也判为胜。仅当还有在场友军才算保住货物。
		saved = false
		for ally in WSData.get_team_node_by_battle_id(fight.battle, leader.get_battle_team_type_enum()):
			if ally != leader and is_instance_valid(ally) and not TeamUtils.list_living_soldier_json(ally.json.team).is_empty():
				saved = true
				break
	if saved and alive:
		cart.last_report = "%s守住了商队，继续原行程。" % cart.leader_name
		_road_message(cart.last_report)
		return
	var day := int(WSData.get_system_counter())
	var home := D1.get_reference_market_code(cart.origin_loc)
	var delivery: String = cart.dest_loc if cart.status == "en_route" else cart.origin_loc
	if not saved:
		var uid: String = cart.get("backhaul", cart.goods_uid)
		var qty: int = cart.owned_cargo.get(uid, 0)
		var gold := _available_trip_cash(cart)
		var _safe_dir: bool = cart.get("trip_strategy", cart.get("directive", "steady_profit")) == "safe_convoy"
		var _g_ratio: float = 0.25 if _safe_dir else 0.5
		var _c_ratio: float = 0.12 if _safe_dir else 0.25
		var loss := apply_caravan_raid(state, cart.caravan_id, uid, ceili(qty * _g_ratio), ceili(gold * _c_ratio))
		if not loss.ok:
			return
		cart.last_report = "%s遇袭，损失%s%d件、%d德里。余货送回%s。" % [
			cart.leader_name, EconomyPriceUtils.get_goods_name(uid), loss.lost_goods, loss.lost_cash, D1.get_location_display_name(cart.origin_loc)]
		var enemy: MWTeam = WSData.get_team_node(fight.attacker)
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and not TeamUtils.list_living_soldier_json(enemy.json.team).is_empty():
			fight.goods_uid = uid
			fight.to = delivery
			fight.qty = loss.lost_goods
			EconomyMarketPilot1BUtils.block_raided_route(state, home, cart.dest_loc, day, fight)
			cart.last_report += "清剿%s可提前恢复通行。" % fight.enemy_name
	else:
		cart.last_report = "护军保住了%s的货物，领队伤退，车队带货返回。" % cart.leader_name
	# 战败归队发生在下一步。余货仍在原车，不能隔空返还、重新采购或重复结算。
	release_escort(cart)
	cart.erase("map_team_uid")
	cart.leader_type = "hired"
	cart.leader_uid = "hired_%s_return" % cart.caravan_id
	cart.leader_name = "返程车夫"
	cart.bound_squad_uid = ""
	cart.standing_loop = false
	cart.recall_requested = true
	cart.status = "returning"
	cart.arrival_day = day + get_effective_travel_days(cart.dest_loc, home, state, cart)
	_road_message(cart.last_report)


static func clear_raider_routes(uid: String) -> void:
	var state: Dictionary = WSData.economy_data.get(C.DATA_KEY, {})
	var raids: Dictionary = state.get("road_raids", {})
	if raids.is_empty():
		return
	var notified := {}
	for key in raids.keys():
		var raid: Dictionary = raids[key]
		if raid.attacker == uid:
			raids.erase(key)
			var route := "%s/%s" % [raid.origin, raid.destination]
			if raid.until_day >= int(WSData.get_system_counter()) and not notified.has(route):
				notified[route] = true
				_road_message("%s已被击退，%s与%s之间的劫道威胁解除。" % [
					raid.enemy_name, D1.get_location_display_name(raid.origin), D1.get_location_display_name(raid.destination)])


static func get_directive_label(directive: String) -> String:
	match directive:
		"express_sprint":
			return "急行抢市（行期-1天，调度+6/趟，低护卫风险增）"
		"safe_convoy":
			return "重甲稳运（行期+1天，护卫+8/趟，遇袭折损减半）"
		_:
			return "稳健保本（标准行期与稳妥风控）"


static func set_caravan_directive(state: Dictionary, caravan_id: String, directive: String) -> Dictionary:
	var store: Dictionary = ensure_caravans_store(state)
	var list: Dictionary = store.get("list", {})
	if not list.has(caravan_id) or not _is_caravan_active(list[caravan_id]):
		return {"ok": false, "reason": "caravan_not_found"}
	var d: String = directive if directive in ["steady_profit", "express_sprint", "safe_convoy"] else "steady_profit"
	list[caravan_id]["directive"] = d
	return {"ok": true, "directive": d, "label": get_directive_label(d)}


static func get_fleet_overhead_multiplier(state: Dictionary) -> float:
	var active_cnt: int = 0
	for _c in ensure_caravans_store(state).get("list", {}).values():
		if _c is Dictionary and _is_caravan_active(_c):
			active_cnt += 1
	return _overhead_for_count(active_cnt)


static func _overhead_for_count(active_cnt: int) -> float:
	if active_cnt <= 2:
		return 1.0
	if active_cnt == 3:
		return 1.25
	if active_cnt == 4:
		return 1.50
	return 1.85


static func _apply_fleet_overhead_and_directive(state: Dictionary, cart: Dictionary, day: int) -> String:
	var directive: String = str(cart.get("trip_strategy", cart.get("directive", "steady_profit")))
	var extra_cost := int(cart.trip_fee) if cart.has("trip_fee") else _route_fee(state, cart)
	cart.erase("trip_strategy")
	cart.erase("trip_fee")
	var notes: Array = []
	var origin_hub: String = D1.get_reference_market_code(str(cart.get("origin_loc", "")))
	var origin_aid: String = str(C.NODE_PRIMARY_ACTOR.get(origin_hub, ""))
	var dest_hub: String = D1.get_reference_market_code(str(cart.get("dest_loc", "")))
	var dest_aid: String = str(C.NODE_PRIMARY_ACTOR.get(dest_hub, ""))
	if extra_cost > 0:
		var wc: int = int(cart.get("working_cash", 0))
		# 兼容旧档中未留够策略费的在途车队。
		var paid: int = mini(maxi(0, wc - int(cart.get("return_reserve_cash", 0))), extra_cost)
		if paid > 0 and state.actors.has(origin_aid):
			cart["working_cash"] = wc - paid
			state.actors[origin_aid]["cash"] = int(state.actors[origin_aid].get("cash", 0)) + paid
			cart["paid_expenses"] = int(cart.get("paid_expenses", 0)) + paid
			cart["total_fleet_overhead"] = int(cart.get("total_fleet_overhead", 0)) + paid
			notes.append("车队调度与策略费-%d" % paid)
	# 轻量可感知沿途事件（每 5 趟触发一次顺路小单，严格从目的城真实钱包支出、绝不印钱）
	var trips: int = int(cart.get("trips_done", 0)) + 1
	cart["trips_done"] = trips
	if trips % 5 == 0 and directive != "steady_profit":
		if directive == "express_sprint" and state.actors.has(dest_aid):
			var dest_actor: Dictionary = state.actors[dest_aid]
			var bonus: int = 18
			if int(dest_actor.get("cash", 0)) >= bonus + 120:
				dest_actor["cash"] = int(dest_actor.get("cash", 0)) - bonus
				cart["working_cash"] = int(cart.get("working_cash", 0)) + bonus
				cart.total_profit += bonus
				notes.append("急行抢到集市头筹+%d" % bonus)
		elif directive == "safe_convoy":
			notes.append("沿途盘查严密，重甲护卫平稳过境")
	return ("（" + "；".join(notes) + "）") if not notes.is_empty() else ""


# 批次二：三档商队策略真实行期差异（急行抢市-1天保底1天、重卫护航+1天）
static func get_effective_travel_days(from_loc: String, to_loc: String, state: Dictionary, cart: Dictionary) -> int:
	var base_days: int = EconomyMarketBgUtils._get_route_days(from_loc, to_loc, state)
	var directive: String = str(cart.get("trip_strategy", cart.get("directive", "steady_profit")))
	if directive == "express_sprint":
		return maxi(1, base_days - 1)
	if directive == "safe_convoy":
		return base_days + 1
	return base_days


# 批次二：非英雄商队真实在途风险（第3趟起激活；重卫护航/护卫>=6/分队护航可免损；战损货计入消耗严守守恒）
static func _resolve_hired_caravan_road_risk(state: Dictionary, cart: Dictionary, goods: String, day: int) -> String:
	if str(cart.get("leader_type", "hired")) != "hired":
		return ""
	var trips_done: int = int(cart.get("trips_done", 0))
	if trips_done < 2:
		return ""
	var qty: int = int(cart.get("owned_cargo", {}).get(goods, 0))
	if qty <= 1:
		return ""
	if not str(cart.get("escort_uid", "")).is_empty():
		return ""
	var guards: int = int(cart.get("guards", 0))
	var directive: String = str(cart.get("trip_strategy", cart.get("directive", "steady_profit")))
	if guards >= 6:
		return ""
	# 确定性风险抽检：重甲稳运风险减半且3件以上才可能损1件；急行低护卫风险略高
	if directive == "safe_convoy" and qty < 3:
		return ""
	var mod_period: int = 32 if directive == "safe_convoy" else (9 if (directive == "express_sprint" and guards < 4) else 16)
	var protection := EconomyStage5IndustryProjectsUtils.get_route_raid_reduction_pct(state, D1.get_reference_market_code(cart.origin_loc), cart.dest_loc)
	mod_period = roundi(mod_period * 100.0 / (100 - protection))
	var seed_val: int = absi(int(day * 31 + str(cart.get("caravan_id", "")).hash()))
	if seed_val % mod_period != 0:
		return ""
	var lost_qty: int = 1
	cart.owned_cargo[goods] = qty - lost_qty
	if state.has("stats") and state.stats.has("consumed") and state.stats.consumed.has(goods):
		state.stats.consumed[goods] = int(state.stats.consumed[goods]) + lost_qty
	cart["raid_losses"] = int(cart.get("raid_losses", 0)) + lost_qty
	return "（沿途遇小股劫匪损货%d件，建议增配护卫或切「重卫护航」）" % lost_qty


# 日结压实已拿走全部钱货的实机空车。编号仍由 next_id 单调分配，累计调度费独立保留。
static func compact_settled_caravans(state: Dictionary) -> void:
	var store: Dictionary = state.get(CARAVANS_KEY, {})
	var carts: Dictionary = store.get("list", {})
	for id in carts.keys():
		var cart: Dictionary = carts[id]
		if cart.get("status") != "recalled" or not cart.get("recalled_settled", false) or not cart.get("accounted_live", false):
			continue
		if cart.get("working_cash", 0) != 0 or not cart.get("owned_cargo", {}).is_empty() or not cart.get("consigned_cargo", []).is_empty() or cart.has("encounter"):
			continue
		store.retired_overhead = int(store.get("retired_overhead", 0)) + int(cart.get("total_fleet_overhead", 0))
		carts.erase(id)


# 批次二：12日同线拥堵记录与查询
static func _record_route_congestion(state: Dictionary, origin_market: String, dest: String, goods: String, day: int) -> void:
	var store: Dictionary = ensure_caravans_store(state)
	var log: Array = store.get("route_congestion", [])
	var key: String = "%s>%s>%s" % [origin_market, dest, goods]
	log.append({"key": key, "day": day})
	var kept: Array = []
	for row in log:
		if row is Dictionary and day - int(row.get("day", -999)) <= 12:
			kept.append(row)
	store["route_congestion"] = kept


static func get_route_congestion_count(state: Dictionary, origin_market: String, dest: String, goods: String, day: int) -> int:
	var store: Dictionary = ensure_caravans_store(state)
	var key: String = "%s>%s>%s" % [origin_market, dest, goods]
	var cnt: int = 0
	for row in store.get("route_congestion", []):
		if row is Dictionary and str(row.get("key", "")) == key and day - int(row.get("day", -999)) <= 12:
			cnt += 1
	return cnt


# 批次二：常跑商队遇封路/拥堵(12日>=3趟)/无利时智能自动换线
# 比较可实际装车的整趟净收入；滞销货只换买家，不丢货、不重新买入。
static func _smart_reroute_standing_caravan(state: Dictionary, cart: Dictionary, day: int) -> bool:
	var origin := D1.get_reference_market_code(cart.origin_loc)
	var seller: String = C.NODE_PRIMARY_ACTOR.get(origin, "")
	var fee := _route_fee(state, cart)
	var funds := int(cart.get("working_cash", 300)) - int(cart.get("return_reserve_cash", 40))
	var wages := int(cart.get("daily_wage", 3)) + 2 * int(cart.get("guards", 1))
	var held := int(cart.owned_cargo.get(cart.goods_uid, 0))
	# 一次选线期间货源及拥堵记录不变，按货品、路段各算一次。
	var supply := {}
	for uid in C.CORE_GOODS:
		if held > 0 and uid != cart.goods_uid:
			continue
		var free := EconomyStage2MarketUtils.get_sellable_stock(state, seller, uid)
		if held == 0 and free <= 1:
			continue
		var price := wholesale_cost(EconomyMarketBgUtils.get_node_unit_price(state, origin, uid), C.REF_PRICE[uid], free, cart.get("successful_runs", 0))
		supply[uid] = {"price":price, "free":free}
	var traffic := {}
	for row in state.get(CARAVANS_KEY, {}).get("route_congestion", []):
		if row is Dictionary and day - int(row.get("day", -999)) <= 12:
			var key: String = row.get("key", "")
			traffic[key] = int(traffic.get(key, 0)) + 1
	var best := 0
	var choice := {}
	for dest in C.CITY_LOCATIONS:
		if dest == origin or EconomyMarketPilot1BUtils.is_route_disrupted(state, origin, dest, day):
			continue
		var days := get_effective_travel_days(origin, dest, state, cart) + get_effective_travel_days(dest, origin, state, cart)
		var cost := days * wages + fee
		if cost >= funds:
			continue
		var view := state
		for uid in supply:
			var free: int = supply[uid].free
			var price: int = supply[uid].price
			var trade := EconomyStage6StateFinanceWarUtils.get_live_route_trade_effect(state, origin, dest, uid, price, day, true)
			if trade.blocked:
				continue
			var unit := int(trade.tariff_per_unit) + (0 if held else price)
			var qty := held if held else mini(free - 1, mini(cart.get("capacity", 8), (funds - cost) / maxi(1, unit)))
			if qty <= 0 or cost + qty * unit > funds:
				continue
			var floor_bid := unit + 1
			var congestion := int(traffic.get("%s>%s>%s" % [origin, dest, uid], 0))
			var score := -cost - 3 * congestion
			if not view.get(D1.LEDGERS_KEY, {}).has(dest):
				view = D1.quote_state(state)
				D1.ensure_local_ledger(view, dest)
			var quote := D1.preview_direct_sell(view, dest, uid, qty, "", {"min_unit_price":floor_bid, "knows_light_village":false})
			score += int(quote.total_payout) - unit * int(quote.deliverable_qty)
			if score > best:
				best = score
				choice = {"dest":dest, "uid":uid, "floor":floor_bid, "price":price}
	cart["route_ready"] = not choice.is_empty()
	if choice.is_empty():
		return false
	var changed: bool = cart.dest_loc != choice.dest or cart.goods_uid != choice.uid
	cart.dest_loc = choice.dest
	cart.goods_uid = choice.uid
	cart.price_floor = choice.floor
	cart.buy_cap = choice.price
	if changed:
		cart["reroute_count"] = int(cart.get("reroute_count", 0)) + 1
	return changed


# 批次二：商贸规模与累进商会维持费汇总（供大地图「商贸与财政总览」与结算共用）
static func get_commercial_empire_summary(state: Dictionary) -> Dictionary:
	var active_caravans: int = 0
	var total_overhead: int = int(state.get(CARAVANS_KEY, {}).get("retired_overhead", 0))
	for _c in ensure_caravans_store(state).get("list", {}).values():
		if _c is Dictionary:
			total_overhead += int(_c.get("total_fleet_overhead", 0))
			if _is_caravan_active(_c):
				active_caravans += 1
	var active_delegations: int = 0
	var ev: Dictionary = state.get("local_evolution", {})
	for _d in ev.get("active_delegations", {}).values():
		if _d is Dictionary and bool(_d.get("active", false)):
			active_delegations += 1
	var active_branches: int = state.get("partnership", {}).get("branches", {}).size()
	var total_assets: int = active_caravans + active_delegations + active_branches
	var progressive_levy: int = mini(25, maxi(0, total_assets - 3) * 5)
	return {
		"active_caravans": active_caravans,
		"active_delegations": active_delegations,
		"active_branches": active_branches,
		"total_assets": total_assets,
		"fleet_overhead_mult": _overhead_for_count(active_caravans),
		"progressive_levy_per_trip": progressive_levy,
		"total_fleet_overhead": total_overhead,
	}
