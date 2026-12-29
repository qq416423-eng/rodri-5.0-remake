# 经营支柱终极总方案 · 交付一 & 交付二核心：城村独立账本、直接买卖合收与公仓轮换
#
# 职责：
#   1. 为全大陆 8 城、39 村及斯卡城（MWCity0009）按真实 location_code 维护独立地方账本
#      （彻底区分 actual location_code 与参考行情节点 ref_market_code，共用行情的村互不串账）
#   2. 实现「卖给本城 / 卖给本村」的五问合收引擎：
#      - 按 purpose_id 去重真实缺口（扣除已分配在途货），绝不重复计需
#      - 可用现钱 = 现钱 - 锁款 - 未覆盖到期承诺 - 不可挪用储备，绝不跨账透支
#      - 按“已签合同优先 → 净到手单价降序 → 稳定编号”分配，支持全卖/公仓/指定私户
#      - 预览不扣款，确认时原子复核（少收/换主/降价要求重新确认），零吞货、零重付
#   3. 实现克里斯塔拉（大车场/城公仓灯匠/杂货铺）、光村（织户修机）、翼村（真实出库）及
#      同行替代供货的四路因果推进与公仓轮换/限量救济出售。
class_name EconomyLocalDirectTradeUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")

const LEDGERS_KEY: String = "local_ledgers"
const LOC_SKAR: String = "MWCity0009"
const MAX_TX_ID_RING: int = 24
const MAX_LOCAL_EVENTS: int = 12


static func is_city_code(_loc: String) -> bool:
	return _loc.begins_with("MWCity")


static func is_village_code(_loc: String) -> bool:
	return _loc.begins_with("MWVillage")


static func get_reference_market_code(_loc: String) -> String:
	if _loc == LOC_SKAR:
		return LOC_SKAR
	return str(C.LOCATION_TO_NODE.get(_loc, C.LOC_KRISTALA))


static func get_location_display_name(_loc: String) -> String:
	if _loc == LOC_SKAR:
		return "斯卡城"
	if C.LOCATION_LABEL.has(_loc):
		return str(C.LOCATION_LABEL[_loc])
	if WSLocationData.CITY_SYSTEM_DATA.has(_loc):
		return WSLocationData.get_location_name(_loc)
	return _loc


# 懒加载并确保指定真实地点的独立账本存在（不给未访问地点造成后台日结负担）
static func ensure_local_ledger(_state: Dictionary, _location_code: String) -> Dictionary:
	if not _state.has(LEDGERS_KEY) or not (_state[LEDGERS_KEY] is Dictionary):
		_state[LEDGERS_KEY] = {}
	var _ledgers: Dictionary = _state[LEDGERS_KEY]
	if _location_code == LOC_SKAR:
		ensure_skar_local_source(_state)
		var legacy: Dictionary = _ledgers.get(_location_code, {})
		if not legacy.is_empty() and legacy.get("tx_ids", []).is_empty() and legacy.buyers.values().all(func(b): return b.cash == 0 and b.stock.values().all(func(q): return q == 0)):
			_ledgers.erase(_location_code)
	if _ledgers.has(_location_code) and _ledgers[_location_code] is Dictionary:
		return _ledgers[_location_code]

	var _is_city: bool = is_city_code(_location_code)
	var _ref_market: String = get_reference_market_code(_location_code)
	var _day: int = int(_state.get("last_sim_day", 0))
	var _ledger: Dictionary = _build_default_ledger(_location_code, _ref_market, _is_city, _day)
	# 买家模板是需求上限。划拨必须从所属市场实际扣取，并留下周转金。
	var actors: Dictionary = _state.get("actors", {})
	for id in _ledger.buyers:
		var b: Dictionary = _ledger.buyers[id]
		var owner_id: String = C.ACTOR_KRISTALA_DEPOT if id == "depot" else C.NODE_PRIMARY_ACTOR.get(_ref_market, "")
		var owner: Dictionary = actors.get(owner_id, {})
		if _location_code == LOC_SKAR:
			owner = _state.get("skar_local_source", {})
		var desired := int(b.cash)
		if id == "shop" and _location_code in [C.LOC_LIGHT_VILLAGE,C.LOC_WING_VILLAGE]: desired = 0
		if _location_code not in [C.LOC_KRISTALA,C.LOC_LIGHT_VILLAGE,C.LOC_WING_VILLAGE]:
			desired = mini(110,get_buyer_spendable_cash(b))
			b.reserve_cash = 0
			b.due_cash = 0
		b.cash = mini(desired, EconomyMarketPilot1AUtils.get_actor_spendable_cash(owner, C.HH_SAFETY_CASH))
		if b.cash > 0:
			owner.cash -= b.cash
		for uid in b.stock:
			var need := 0
			if id == "depot" and uid == C.GOODS_LINEN: need = 2
			if id == "weaver" and uid in [C.GOODS_TIMBER,C.GOODS_LINEN]: need = 1
			if id == "wax_maker" and uid == C.GOODS_WAX: need = 2
			var free := EconomyStage2MarketUtils.get_sellable_stock(_state, owner_id, uid) if not owner_id.is_empty() else maxi(0, int(owner.get("stock", {}).get(uid, 0)))
			if id == "shop" and uid == C.GOODS_BREAD and _location_code == C.LOC_KRISTALA:
				need = mini(3, maxi(0, free - 1))
			b.stock[uid] = mini(need, free)
			if b.stock[uid] > 0:
				owner.stock[uid] -= b.stock[uid]
	var existing: Dictionary = _state.get("local_evolution", {}).get("villages", {}).get(_location_code, {})
	if existing.has("facility"):
		_ledger.landmark = existing.outcome
	_ledger["funded"] = true
	_ledgers[_location_code] = _ledger
	return _ledger


static func _build_default_ledger(_loc: String, _ref_market: String, _is_city: bool, _day: int) -> Dictionary:
	var _specialty: String = _infer_specialty(_loc)
	var _main_consume: String = C.GOODS_BREAD if _specialty != C.GOODS_BREAD else C.GOODS_SALT
	var _base_pub_cash: int = 320 if _is_city else 200
	var _base_shop_cash: int = 300 if _is_city else 180
	var _buyers: Dictionary = {}
	var _demands: Array = []

	# 1. 公仓（城库/村公款独立记账）
	_buyers["public_granary"] = {
		"id": "public_granary",
		"name": "城里公仓" if _is_city else "村里公仓",
		"role": "public_granary",
		"cash": _base_pub_cash,
		"locked_cash": 0,
		"due_cash": 160 if _is_city else 40,
		"reserve_cash": 50 if _is_city else 30,
		"wage_due": 0,
		"stock": {C.GOODS_BREAD: 4 if _is_city else 2, C.GOODS_WAX: 0, C.GOODS_LINEN: 0, C.GOODS_TIMBER: 1, C.GOODS_SALT: 1},
		"earmarked": {C.GOODS_BREAD: 2 if _is_city else 1},
		"storage_cap": 40 if _is_city else 20,
		"present": true,
		"lamp_artisan_present": _loc == C.LOC_KRISTALA,
		"lamp_wax_drawn": 0,
		"night_market_open": false,
		"night_market_half": false,
		"last_buy_day": {},
		"last_sell_day": {},
		"relief_bought_by": {},
	}

	# 2. 本地杂货铺 / 村口集市摊位
	_buyers["shop"] = {
		"id": "shop",
		"name": "街角杂货铺" if _is_city else "村口杂货摊",
		"role": "shop",
		"cash": _base_shop_cash,
		"locked_cash": 0,
		"due_cash": 0,
		"reserve_cash": 120 if _is_city else 60,
		"wage_due": 0,
		"stock": {C.GOODS_BREAD: 3, C.GOODS_LINEN: 1, C.GOODS_WAX: 0, C.GOODS_TIMBER: 1, C.GOODS_SALT: 1},
		"storage_cap": 30 if _is_city else 15,
		"present": true,
		"managed_goods": [C.GOODS_BREAD, C.GOODS_LINEN, C.GOODS_WAX, C.GOODS_TIMBER, C.GOODS_SALT],
		"resold_wax_count": 0,
		"next_order_priority": false,
	}

	# 3. 地点特色生产户 / 车场 / 合并家户账
	if _loc == C.LOC_KRISTALA:
		_buyers["depot"] = {
			"id": "depot",
			"name": "大车场",
			"role": "depot",
			"cash": 445,
			"locked_cash": 0,
			"due_cash": 0,
			"reserve_cash": 180,
			"wage_due": 85,
			"stock": {C.GOODS_LINEN: 2, C.GOODS_WAX: 0, C.GOODS_TIMBER: 1},
			"storage_cap": 20,
			"present": true,
			"awning_repaired": false,
			"worker_paid": false,
			"worker_cash": 0,
		}
		_demands.append(_make_demand("kristala_depot_awning_wax", "depot", C.GOODS_WAX, 1, 120, false, "两匹布已备，等蜡封篷"))
		_demands.append(_make_demand("kristala_granary_night_wax", "public_granary", C.GOODS_WAX, 1, 110, false, "今晚开夜市，灯匠还差一块"))
		_demands.append(_make_demand("kristala_shop_restock_wax", "shop", C.GOODS_WAX, 2, 90, false, "明早补柜"))
		_demands.append(_make_demand("kristala_depot_linen", "depot", C.GOODS_LINEN, 2, 165, false, "车篷备料"))
	elif _loc == C.LOC_LIGHT_VILLAGE:
		_buyers["weaver"] = {
			"id": "weaver",
			"name": "光村织户",
			"role": "producer",
			"cash": 350,
			"locked_cash": 0,
			"due_cash": 0,
			"reserve_cash": 160,
			"wage_due": 55, # 修机费
			"stock": {C.GOODS_LINEN: 1, C.GOODS_TIMBER: 1, C.GOODS_WAX: 0, C.GOODS_BREAD: 2},
			"storage_cap": 18,
			"present": true,
			"loom_broken": true,
			"timber_ready": true,
			"repair_fee": 55,
			"new_cloth_produced": 0,
			"next_order_offered": false,
		}
		_demands.append(_make_demand("light_weaver_loom_wax", "weaver", C.GOODS_WAX, 1, 120, false, "织机停工，缺一块蜡修梭"))
		_demands.append(_make_demand("light_granary_bread", "public_granary", C.GOODS_BREAD, 2, 95, false, "村公仓备粮"))
		_demands.append(_make_demand("light_weaver_timber", "weaver", C.GOODS_TIMBER, 1, 100, false, "修织机备木"))
	elif _loc == C.LOC_WING_VILLAGE:
		_buyers["wax_maker"] = {
			"id": "wax_maker",
			"name": "翼村采蜡户",
			"role": "producer",
			"cash": 260,
			"locked_cash": 0,
			"due_cash": 0,
			"reserve_cash": 100,
			"wage_due": 0,
			"stock": {C.GOODS_WAX: 6, C.GOODS_TIMBER: 4, C.GOODS_BREAD: 1},
			"storage_cap": 24,
			"present": true,
			"outbound_shipped_wax": 0,
		}
		_demands.append(_make_demand("wing_maker_bread", "wax_maker", C.GOODS_BREAD, 2, 105, false, "产蜡忙季缺口粮"))
		_demands.append(_make_demand("wing_granary_bread", "public_granary", C.GOODS_BREAD, 1, 95, false, "村公仓补粮"))
	else:
		# 其余城市、斯卡城与全部 37 座普通村庄：独立合并家户账 + 本地特产与刚需
		var _hh_cash: int = 380 if _is_city else 220
		var _hh_res: int = 140 if _is_city else 90
		var _hh_stock: Dictionary = {
			C.GOODS_BREAD: 2,
			C.GOODS_LINEN: 1,
			C.GOODS_WAX: 1,
			C.GOODS_TIMBER: 1,
			C.GOODS_SALT: 1,
		}
		_hh_stock[_specialty] = int(_hh_stock.get(_specialty, 0)) + (4 if not _is_city else 3)
		_buyers["households"] = {
			"id": "households",
			"name": "本地家户" if not _is_city else "城内坊户",
			"role": "household",
			"cash": _hh_cash,
			"locked_cash": 0,
			"due_cash": 0,
			"reserve_cash": _hh_res,
			"wage_due": 0,
			"stock": _hh_stock,
			"storage_cap": 24 if _is_city else 16,
			"present": true,
		}
		var _ref_p: int = int(C.REF_PRICE.get(_main_consume, 100))
		_demands.append(_make_demand("%s_hh_need_%s" % [_loc, _main_consume], "households", _main_consume, 2, _ref_p + 10, false, "本地日常采买"))
		_demands.append(_make_demand("%s_granary_%s" % [_loc, C.GOODS_BREAD], "public_granary", C.GOODS_BREAD, 1, 95, false, "公仓备荒"))
		_demands.append(_make_demand("%s_shop_%s" % [_loc, C.GOODS_WAX], "shop", C.GOODS_WAX, 1, 92, false, "铺面补柜"))

	return {
		"location_code": _loc,
		"ref_market_code": _ref_market,
		"is_city": _is_city,
		"cross_sea_npc_blocked": _loc == LOC_SKAR,
		"specialty": _specialty,
		"main_consume": _main_consume,
		"buyers": _buyers,
		"demands": _demands,
		"tx_ids": [],
		"events": [],
		"last_sim_day": _day,
		"rival_delivered": false,
		"rival_name": "",
	}


static func _infer_specialty(_loc: String) -> String:
	if _loc == C.LOC_LIGHT_VILLAGE:
		return C.GOODS_LINEN
	if _loc == C.LOC_WING_VILLAGE:
		return C.GOODS_WAX
	if _loc == LOC_SKAR:
		return C.GOODS_SALT
	var _h: int = absi(_loc.hash()) % C.CORE_GOODS.size()
	return C.CORE_GOODS[_h]


static func _make_demand(
	_purpose_id: String,
	_buyer_id: String,
	_uid: String,
	_need_qty: int,
	_unit_bid: int,
	_contracted: bool,
	_label: String
) -> Dictionary:
	return {
		"purpose_id": _purpose_id,
		"buyer_id": _buyer_id,
		"uid": _uid,
		"need_qty": maxi(_need_qty, 0),
		"assigned_in_transit": 0,
		"fulfilled_qty": 0,
		"unit_bid": maxi(_unit_bid, 1),
		"contracted": _contracted,
		"label": _label,
	}


# 第一节标准可重复对照局初始化（仅用于测试/脚本对照，正式游戏走自然演进）
static func setup_kristala_wax_scenario(_state: Dictionary) -> void:
	if _state.has(LEDGERS_KEY) and _state[LEDGERS_KEY] is Dictionary:
		_state[LEDGERS_KEY].erase(C.LOC_KRISTALA)
		_state[LEDGERS_KEY].erase(C.LOC_LIGHT_VILLAGE)
		_state[LEDGERS_KEY].erase(C.LOC_WING_VILLAGE)
	var city := ensure_local_ledger(_state, C.LOC_KRISTALA)
	# 对照局把四份现有面包拨入公仓。正常市场保留柜台供应。
	var hh: Dictionary = _state.actors[C.ACTOR_KRISTALA_HH]
	city.buyers.public_granary.stock[C.GOODS_BREAD] = hh.stock[C.GOODS_BREAD] + city.buyers.shop.stock[C.GOODS_BREAD]
	hh.stock[C.GOODS_BREAD] = 0
	city.buyers.shop.stock[C.GOODS_BREAD] = 0
	ensure_local_ledger(_state, C.LOC_LIGHT_VILLAGE)
	ensure_local_ledger(_state, C.LOC_WING_VILLAGE)


# 翼村真实出库（交付一要求：补货从翼村真实出库）
static func wing_village_dispatch_wax(_state: Dictionary, _qty: int) -> Dictionary:
	var _wing: Dictionary = ensure_local_ledger(_state, C.LOC_WING_VILLAGE)
	var _maker: Dictionary = _wing["buyers"]["wax_maker"]
	var _have: int = int(_maker["stock"].get(C.GOODS_WAX, 0))
	var _take: int = mini(maxi(_qty, 0), _have)
	if _take <= 0:
		return {"ok": false, "taken": 0, "reason": "no_wax_stock"}
	_maker["stock"][C.GOODS_WAX] = _have - _take
	_maker["outbound_shipped_wax"] = int(_maker.get("outbound_shipped_wax", 0)) + _take
	return {"ok": true, "taken": _take, "remaining_stock": _have - _take}


# 注册或更新按用途去重的需求（同一 purpose_id 共享缺口，绝不重复叠加）
static func register_or_update_demand(
	_state: Dictionary,
	_loc: String,
	_purpose_id: String,
	_buyer_id: String,
	_uid: String,
	_need_qty: int,
	_unit_bid: int,
	_contracted: bool = false,
	_label: String = ""
) -> Dictionary:
	var _ledger: Dictionary = ensure_local_ledger(_state, _loc)
	var _demands: Array = _ledger["demands"]
	for _d in _demands:
		if str(_d.get("purpose_id", "")) == _purpose_id:
			_d["need_qty"] = maxi(_need_qty, 0)
			_d["unit_bid"] = maxi(_unit_bid, 1)
			_d["contracted"] = _contracted
			if not _label.is_empty():
				_d["label"] = _label
			return _d
	var _nd: Dictionary = _make_demand(_purpose_id, _buyer_id, _uid, _need_qty, _unit_bid, _contracted, _label)
	_demands.append(_nd)
	return _nd


# 登记在途分配量（在途货减少重复订货，但未抵达前不计入实物消耗）
static func set_demand_in_transit(_state: Dictionary, _loc: String, _purpose_id: String, _in_transit_qty: int) -> bool:
	var _ledger: Dictionary = ensure_local_ledger(_state, _loc)
	for _d in _ledger["demands"]:
		if str(_d.get("purpose_id", "")) == _purpose_id:
			_d["assigned_in_transit"] = maxi(_in_transit_qty, 0)
			return true
	return false


# 计算单个买主当前可用现钱（现钱 - 锁款 - 未覆盖到期款 - 不可挪用储备 - 待付工钱/修机费）
static func get_buyer_spendable_cash(_buyer: Dictionary) -> int:
	var _cash: int = int(_buyer.get("cash", 0))
	var _locked: int = maxi(int(_buyer.get("locked_cash", 0)), 0)
	var _due: int = maxi(int(_buyer.get("due_cash", 0)), 0)
	var _reserve: int = maxi(int(_buyer.get("reserve_cash", 0)), 0)
	var _wage_due: int = maxi(int(_buyer.get("wage_due", 0)), 0)
	return maxi(_cash - _locked - _due - _reserve - _wage_due, 0)


static func _get_buyer_free_storage(_buyer: Dictionary) -> int:
	var _cap: int = int(_buyer.get("storage_cap", 20))
	var _used: int = 0
	var _st: Dictionary = _buyer.get("stock", {})
	for _k in _st.keys():
		_used += maxi(int(_st[_k]), 0)
	return maxi(_cap - _used, 0)


# 缺货按具体车次、货种和收货地登记。补货只减少加急缺口，不核销原货主的在途资产。
static func delayed_lots(state: Dictionary, loc: String, uid: String, day: int) -> Array:
	var result := []
	# 只使用逐日同步的本地缺口。不能拿离线副本修改原订单或重复领取赏金。
	var urgent: Dictionary = state.get("event_shortage", {})
	if urgent.get("to") == loc and urgent.get("goods_uid") == uid and day >= urgent.start_day and day <= urgent.until_day:
		result.append(urgent)
	for raid in state.get("road_raids", {}).values():
		if raid.get("to") == loc and raid.get("goods_uid") == uid and day >= raid.start_day and day <= raid.until_day:
			result.append(raid)
	for lot in state.get("in_transit", []):
		if lot.get("delay_day", -1) != day or lot.get("to") != loc or lot.get("goods_uid") != uid:
			continue
		if EconomyMarketPilot1BUtils.is_route_disrupted(state, lot.from, lot.to, day):
			result.append(lot)
	return result


static func _uncovered(lot: Dictionary) -> int:
	return maxi(0, int(lot.get("qty", 0)) - int(lot.get("covered", 0)))


# 预览「卖给本城 / 卖给本村」（只读，绝不扣款扣货）
static func preview_direct_sell(
	_state: Dictionary,
	_location_code: String,
	_goods_uid: String,
	_player_qty: int,
	_target_buyer_id: String = "",
	_opts: Dictionary = {}
) -> Dictionary:
	var view := _state if _state.get(LEDGERS_KEY,{}).has(_location_code) else quote_state(_state)
	var _ledger: Dictionary = ensure_local_ledger(view, _location_code)
	var _buyers: Dictionary = _ledger["buyers"]
	var _demands: Array = _ledger["demands"]
	var _qty_left: int = maxi(_player_qty, 0)
	var minimum := int(_opts.get("min_unit_price", 0))
	var _today: int = int(_state.get("last_sim_day", 0))

	# 收集符合条件的活跃需求
	var _candidates: Array = []
	var _unmet_reasons: Array = []
	for _d in _demands:
		if str(_d.get("uid", "")) != _goods_uid:
			continue
		var _bid: String = str(_d.get("buyer_id", ""))
		if not _target_buyer_id.is_empty() and _bid != _target_buyer_id:
			continue
		if not _buyers.has(_bid):
			continue
		var _buyer: Dictionary = _buyers[_bid]
		if not bool(_buyer.get("present", true)):
			_unmet_reasons.append({"buyer_id": _bid, "reason": "buyer_absent"})
			continue
		# 公仓同日清仓防套利：若当天刚低价清仓该货，不得同时高价收购
		if str(_buyer.get("role", "")) == "public_granary":
			var _last_sell: int = int(_buyer.get("last_sell_day", {}).get(_goods_uid, -999))
			if _last_sell == _today:
				_unmet_reasons.append({"buyer_id": _bid, "reason": "same_day_granary_rotation_lock"})
				continue
		var _net_need: int = maxi(
			int(_d.get("need_qty", 0)) - int(_d.get("assigned_in_transit", 0)) - int(_d.get("fulfilled_qty", 0)),
			0
		)
		if _net_need <= 0:
			continue
		_candidates.append({
			"demand": _d,
			"buyer": _buyer,
			"buyer_id": _bid,
			"net_need": _net_need,
			"unit_bid": int(_d.get("unit_bid", 1)),
			"contracted": bool(_d.get("contracted", false)),
			"purpose_id": str(_d.get("purpose_id", "")),
		})

	# 排序：已签合同优先 → 净到手单价降序 → 稳定编号升序
	_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["contracted"]) != bool(b["contracted"]):
			return bool(a["contracted"])
		if int(a["unit_bid"]) != int(b["unit_bid"]):
			return int(a["unit_bid"]) > int(b["unit_bid"])
		return str(a["purpose_id"]) < str(b["purpose_id"])
	)

	# 逐家按剩余可用钱、仓位与净缺口试算（同一买主多条需求共享同一份余额与仓位）
	var _sim_spendable: Dictionary = {}
	var _sim_storage: Dictionary = {}
	var _allocations: Array = []
	var _total_qty: int = 0
	var _total_payout: int = 0
	var shortage := 0
	var premium := 0
	if not _candidates.is_empty():
		for lot in delayed_lots(_state, _location_code, _goods_uid, _today):
			shortage += _uncovered(lot)

	for _c in _candidates:
		if _qty_left <= 0:
			break
		var _bid: String = str(_c["buyer_id"])
		var _buyer: Dictionary = _c["buyer"]
		if not _sim_spendable.has(_bid):
			_sim_spendable[_bid] = get_buyer_spendable_cash(_buyer)
		if not _sim_storage.has(_bid):
			_sim_storage[_bid] = _get_buyer_free_storage(_buyer)

		var _unit_price: int = int(_c["unit_bid"])
		var _spendable: int = int(_sim_spendable[_bid])
		var _free_cap: int = int(_sim_storage[_bid])
		var _payable_units: int = _spendable / maxi(_unit_price, 1)
		if _payable_units <= 0:
			_unmet_reasons.append({"buyer_id": _bid, "purpose_id": str(_c["purpose_id"]), "reason": "insufficient_spendable_cash", "spendable": _spendable, "unit_bid": _unit_price})
			continue
		if _free_cap <= 0:
			_unmet_reasons.append({"buyer_id": _bid, "purpose_id": str(_c["purpose_id"]), "reason": "storage_full"})
			continue

		var _take: int = mini(mini(_qty_left, int(_c["net_need"])), mini(_free_cap, _payable_units))
		if _take <= 0:
			continue

		# 已签合同照旧价。临时补货最高加一成，不占口粮、工资和原本买得起的份额。
		var urgent := mini(_take, shortage) if not _c.contracted else 0
		var bonus := 0
		if urgent > 0:
			var covered_units := mini(int(_c.net_need), mini(_free_cap, _payable_units))
			var spare := _spendable - covered_units * _unit_price
			bonus = mini(int(_unit_price / 10), int(spare / urgent))
		if bonus <= 0:
			urgent = 0
		# 商队只把达到底价的份额分给这家。低价旧约不占货量，急收加价只覆盖急需的件数。
		if _unit_price < minimum:
			if urgent <= 0 or _unit_price + bonus < minimum:
				continue
			_take = urgent
		var _pay: int = _take * _unit_price + urgent * bonus
		premium += urgent * bonus
		shortage = maxi(0, shortage - _take)
		_sim_spendable[_bid] = _spendable - _pay
		_sim_storage[_bid] = _free_cap - _take
		_qty_left -= _take
		_total_qty += _take
		_total_payout += _pay
		for rush in [true, false]:
			var amount := urgent if rush else _take - urgent
			if amount == 0:
				continue
			var price := _unit_price + (bonus if rush else 0)
			_allocations.append({
				"buyer_id": _bid,
				"buyer_name": _get_local_buyer_name(_location_code, _bid, _buyer),
				"buyer_role": str(_buyer.get("role", "")),
				"purpose_id": str(_c["purpose_id"]),
				"label": ("商路受阻，急收 · " if rush else "") + str(_c["demand"].get("label", "")),
				"qty": amount, "unit_price": price, "payout": amount * price,
			})

	# 远方见闻单列（绝不计入眼前可收的钱与数量）
	var _remote_rumor: String = ""
	if _location_code == C.LOC_KRISTALA and _goods_uid == C.GOODS_WAX and bool(_opts.get("knows_light_village", true)):
		var _lv: Dictionary = ensure_local_ledger(quote_state(_state), C.LOC_LIGHT_VILLAGE)
		var _weaver: Dictionary = _lv["buyers"].get("weaver", {})
		if bool(_weaver.get("loom_broken", false)) and int(_weaver.get("stock", {}).get(C.GOODS_WAX, 0)) <= 0:
			_remote_rumor = "昨晚过河的车夫说，光村织户还缺蜡（远方见闻，不计入本地报价）"

	var _hash_parts: PackedStringArray = []
	for _a in _allocations:
		_hash_parts.append("%s:%s:%d:%d" % [str(_a["buyer_id"]), str(_a["purpose_id"]), int(_a["qty"]), int(_a["payout"])])
	var _preview_hash: String = "|".join(_hash_parts)

	return {
		"ok": true,
		"location_code": _location_code,
		"location_name": get_location_display_name(_location_code),
		"goods_uid": _goods_uid,
		"quote_day":int(_state.last_sim_day),
		"requested_qty": maxi(_player_qty, 0),
		"deliverable_qty": _total_qty,
		"remaining_qty": maxi(_player_qty, 0) - _total_qty,
		"total_payout": _total_payout,
		"urgency_premium": premium,
		"allocations": _allocations,
		"unmet_reasons": _unmet_reasons,
		"remote_rumor": _remote_rumor,
		"preview_hash": _preview_hash,
	}


# 原子确认「卖给本城 / 卖给本村」
static func commit_direct_sell(
	_state: Dictionary,
	_location_code: String,
	_goods_uid: String,
	_player_qty: int,
	_expected_preview: Dictionary = {},
	_target_buyer_id: String = "",
	_tx_id: String = "",
	_opts: Dictionary = {}
) -> Dictionary:
	var sync := bool(_opts.get("sync_ws_player",false))
	if sync and (_location_code != current_trade_location() or _location_code.is_empty() or _expected_preview.get("location_code") != _location_code or _expected_preview.get("goods_uid") != _goods_uid or _tx_id.is_empty() or int(_expected_preview.get("quote_day",-1)) != int(_state.last_sim_day)):
		return {"ok":false,"reason":"invalid_quote"}
	var working := quote_state(_state) if sync else _state
	var _ledger: Dictionary = ensure_local_ledger(working, _location_code)
	var _tx_ids: Array = _ledger.get("tx_ids", [])
	if not _tx_id.is_empty() and _tx_ids.has(_tx_id):
		return {"ok": false, "reason": "duplicate_tx_id", "tx_id": _tx_id, "delivered_qty": 0, "payout": 0}

	var _fresh: Dictionary = preview_direct_sell(working, _location_code, _goods_uid, _player_qty, _target_buyer_id, _opts)
	if not _expected_preview.is_empty():
		var _exp_qty: int = int(_expected_preview.get("deliverable_qty", -1))
		var _exp_pay: int = int(_expected_preview.get("total_payout", -1))
		var _exp_hash: String = str(_expected_preview.get("preview_hash", ""))
		if int(_fresh["deliverable_qty"]) < _exp_qty or int(_fresh["total_payout"]) < _exp_pay or (not _exp_hash.is_empty() and str(_fresh["preview_hash"]) != _exp_hash):
			return {
				"ok": false,
				"reason": "quote_changed_reconfirm_required",
				"fresh_preview": _fresh,
				"delivered_qty": 0,
				"payout": 0,
			}

	var _allocs: Array = _fresh["allocations"]
	if _allocs.is_empty():
		return {
			"ok": false,
			"reason": "no_payable_buyer",
			"delivered_qty": 0,
			"payout": 0,
			"remaining_qty": maxi(_player_qty, 0),
			"unmet_reasons": _fresh["unmet_reasons"],
		}

	# 若开启 WSData 真实背包同步，先核实玩家背包真实件数
	var _delivered_total: int = int(_fresh["deliverable_qty"])
	var _payout_total: int = int(_fresh["total_payout"])
	if sync:
		var _bag_have: int = _count_ws_bag_goods(_goods_uid)
		if _bag_have < _delivered_total:
			return {"ok": false, "reason": "player_bag_insufficient", "have": _bag_have, "need": _delivered_total}

		if not _take_goods(_goods_uid,_delivered_total):
			return {"ok":false,"reason":"bag_changed"}
		if _location_code == LOC_SKAR or not _state.get(LEDGERS_KEY,{}).has(_location_code):
			_ledger = ensure_local_ledger(_state,_location_code)
			_tx_ids = _ledger.tx_ids
	# 原子扣减各买主现钱、入库实物、更新需求完成量
	var _buyers: Dictionary = _ledger["buyers"]
	var _demands: Array = _ledger["demands"]
	var _today: int = int(_state.get("last_sim_day", 0))
	for _a in _allocs:
		var _bid: String = str(_a["buyer_id"])
		var _pid: String = str(_a["purpose_id"])
		var _qty: int = int(_a["qty"])
		var _pay: int = int(_a["payout"])
		var _buyer: Dictionary = _buyers[_bid]
		_buyer["cash"] = int(_buyer.get("cash", 0)) - _pay
		if not _buyer.has("stock") or not (_buyer["stock"] is Dictionary):
			_buyer["stock"] = {}
		_buyer["stock"][_goods_uid] = int(_buyer["stock"].get(_goods_uid, 0)) + _qty
		if str(_buyer.get("role", "")) == "public_granary":
			if not _buyer.has("last_buy_day"):
				_buyer["last_buy_day"] = {}
			_buyer["last_buy_day"][_goods_uid] = _today
		for _d in _demands:
			if str(_d.get("purpose_id", "")) == _pid:
				_d["fulfilled_qty"] = int(_d.get("fulfilled_qty", 0)) + _qty
				break

	var filled := _delivered_total
	for lot in delayed_lots(_state, _location_code, _goods_uid, _today):
		var qty := mini(filled, _uncovered(lot))
		if qty > 0:
			lot.covered = int(lot.get("covered", 0)) + qty
			filled -= qty
		if filled <= 0:
			break
	if sync:
		WSData.update_money(_payout_total)
	if not _opts.get("internal_transfer", false):
		_state.player_net_cash_out -= _payout_total
		_state.stats.player_net_sold[_goods_uid] = int(_state.stats.player_net_sold.get(_goods_uid,0)) + _delivered_total

	if not _tx_id.is_empty():
		_tx_ids.append(_tx_id)
		while _tx_ids.size() > MAX_TX_ID_RING:
			_tx_ids.pop_front()
		_ledger["tx_ids"] = _tx_ids

	var _summary_line: String = _build_commit_summary_line(_location_code, _goods_uid, _allocs)
	if int(_fresh.urgency_premium) > 0:
		_summary_line += "，含补缺加价%d德里" % _fresh.urgency_premium
	_append_local_event(_ledger, _today, _summary_line, {
		"goods_uid": _goods_uid, "quantity": _delivered_total,
		"caravan_id": str(_opts.get("caravan_id", "")),
	})

	return {
		"ok": true,
		"location_code": _location_code,
		"goods_uid": _goods_uid,
		"delivered_qty": _delivered_total,
		"remaining_qty": maxi(_player_qty, 0) - _delivered_total,
		"payout": _payout_total,
		"allocations": _allocs,
		"summary_line": _summary_line,
		"tx_id": _tx_id,
	}


static func _get_local_buyer_name(location: String, id: String, buyer: Dictionary) -> String:
	if buyer.has("name"):
		return str(buyer.name)
	match id:
		"public_granary": return "城里公仓" if is_city_code(location) else "村里公仓"
		"shop": return "街角杂货铺" if is_city_code(location) else "村口杂货摊"
		"depot": return "大车场"
		"weaver": return "光村织户"
		"wax_maker": return "翼村蜡户"
		"households": return "本地家户"
	return "本地买家"


static func _build_commit_summary_line(_loc: String, _uid: String, _allocs: Array) -> String:
	var _gname: String = str(C.GOODS_LABEL.get(_uid, _uid))
	var _parts: PackedStringArray = []
	for _a in _allocs:
		_parts.append("%s收%d件%s（%d德里）" % [str(_a["buyer_name"]), int(_a["qty"]), _gname, int(_a["payout"])])
	return "；".join(_parts)


static func _append_local_event(_ledger: Dictionary, _day: int, _text: String, details: Dictionary = {}) -> void:
	var _ev: Array = _ledger.get("events", [])
	var event := details.duplicate()
	event.merge({"day": _day, "text": _text}, true)
	_ev.append(event)
	while _ev.size() > MAX_LOCAL_EVENTS:
		_ev.pop_front()
	_ledger["events"] = _ev


# 公仓轮换 / 救济出售（先扣备荒与已拨份额，同日禁高买低抛，救济限购防商人包圆）
static func public_granary_sell(
	_state: Dictionary,
	_location_code: String,
	_goods_uid: String,
	_qty: int,
	_buyer_id: String,
	_unit_price: int,
	_is_relief: bool = false
) -> Dictionary:
	var _ledger: Dictionary = ensure_local_ledger(_state, _location_code)
	var _granary: Dictionary = _ledger["buyers"].get("public_granary", {})
	if _granary.is_empty():
		return {"ok": false, "reason": "no_granary"}
	var _today: int = int(_state.get("last_sim_day", 0))
	if int(_granary.get("last_buy_day", {}).get(_goods_uid, -999)) == _today:
		return {"ok": false, "reason": "same_day_buy_sell_blocked"}

	var _have: int = int(_granary.get("stock", {}).get(_goods_uid, 0))
	var _earmarked: int = int(_granary.get("earmarked", {}).get(_goods_uid, 0))
	var _sellable: int = maxi(_have - _earmarked, 0)
	if _sellable <= 0:
		return {"ok": false, "reason": "no_surplus_above_earmarked"}

	var _req: int = maxi(_qty, 0)
	if _is_relief:
		var _already: int = int(_granary.get("relief_bought_by", {}).get(_buyer_id, 0))
		var _cap: int = maxi(2 - _already, 0) # 单买主救济份额上限 2 件，防商人包圆
		if _cap <= 0:
			return {"ok": false, "reason": "relief_quota_reached"}
		_req = mini(_req, _cap)

	var _sold: int = mini(_req, _sellable)
	if _sold <= 0:
		return {"ok": false, "reason": "zero_qty"}

	var _revenue: int = _sold * maxi(_unit_price, 1)
	_granary["stock"][_goods_uid] = _have - _sold
	_granary["cash"] = int(_granary.get("cash", 0)) + _revenue
	_state.player_net_cash_out += _revenue
	_state.stats.player_net_sold[_goods_uid] -= _sold
	if not _granary.has("last_sell_day"):
		_granary["last_sell_day"] = {}
	_granary["last_sell_day"][_goods_uid] = _today
	if _is_relief:
		if not _granary.has("relief_bought_by"):
			_granary["relief_bought_by"] = {}
		_granary["relief_bought_by"][_buyer_id] = int(_granary["relief_bought_by"].get(_buyer_id, 0)) + _sold

	return {"ok": true, "sold": _sold, "revenue": _revenue, "remaining_stock": _have - _sold}


# 推进本地因果结算（离开 1~2 个集日后验证：工钱支付、灯匠领蜡开夜市、光村修织机出新布、同行抢先补货）
static func advance_local_settlement_day(
	_state: Dictionary,
	_location_code: String,
	_day: int,
	_opts: Dictionary = {}
) -> Dictionary:
	var _ledger: Dictionary = ensure_local_ledger(_state, _location_code)
	var _buyers: Dictionary = _ledger["buyers"]
	var _changes: Array = []
	if int(_ledger.last_sim_day) >= _day:
		return {"ok":true,"changes":[]}
	var consumed: Dictionary = _state.stats.consumed
	var produced: Dictionary = _state.stats.produced

	# 1. 克里斯塔拉：大车场（需有蜡 + 有两匹布 + 付清 85 工钱才开工）& 公仓灯匠领蜡开夜市 & 杂货铺转卖
	if _location_code == C.LOC_KRISTALA:
		var _depot: Dictionary = _buyers.get("depot", {})
		var _shop: Dictionary = _buyers.get("shop", {})
		var _granary: Dictionary = _buyers.get("public_granary", {})

		# 若车场无蜡但杂货铺有货，车场可按 105 向杂货铺买一块转卖蜡
		if int(_depot.get("stock", {}).get(C.GOODS_WAX, 0)) <= 0 and int(_shop.get("stock", {}).get(C.GOODS_WAX, 0)) > 0:
			if get_buyer_spendable_cash(_depot) >= 105:
				_depot["cash"] = int(_depot["cash"]) - 105
				_shop["cash"] = int(_shop["cash"]) + 105
				_shop["stock"][C.GOODS_WAX] = int(_shop["stock"][C.GOODS_WAX]) - 1
				_depot["stock"][C.GOODS_WAX] = 1
				_shop["resold_wax_count"] = int(_shop.get("resold_wax_count", 0)) + 1
				_shop["next_order_priority"] = true
				_changes.append("shop_resold_wax_to_depot")

		# 大车场开工判定：2布 + 1蜡 + 实际支付 85 工钱
		if not bool(_depot.get("awning_repaired", false)):
			var _has_wax: bool = int(_depot.get("stock", {}).get(C.GOODS_WAX, 0)) >= 1
			var _has_linen: bool = int(_depot.get("stock", {}).get(C.GOODS_LINEN, 0)) >= 2
			var _wage: int = int(_depot.get("wage_due", 85))
			if _has_wax and _has_linen and int(_depot.get("cash", 0)) >= _wage:
				_depot["stock"][C.GOODS_WAX] = int(_depot["stock"][C.GOODS_WAX]) - 1
				_depot["stock"][C.GOODS_LINEN] = int(_depot["stock"][C.GOODS_LINEN]) - 2
				_depot["cash"] = int(_depot["cash"]) - _wage
				_depot["wage_due"] = 0
				_ledger["wage_day"] = _day
				_depot["worker_paid"] = true
				_depot["worker_cash"] = int(_depot.get("worker_cash", 0)) + _wage
				_depot["awning_repaired"] = true
				consumed[C.GOODS_LINEN] += 2
				consumed[C.GOODS_WAX] += 1
				_changes.append("depot_awning_repaired_and_worker_paid")

		# 城里公仓：必须灯匠在场领用蜡块后，夜市才完整点亮
		if not bool(_granary.get("night_market_open", false)):
			if int(_granary.get("stock", {}).get(C.GOODS_WAX, 0)) >= 1 and bool(_granary.get("lamp_artisan_present", false)):
				_granary["stock"][C.GOODS_WAX] = int(_granary["stock"][C.GOODS_WAX]) - 1
				_granary["lamp_wax_drawn"] = int(_granary.get("lamp_wax_drawn", 0)) + 1
				_granary["night_market_open"] = true
				_granary["night_market_half"] = false
				consumed[C.GOODS_WAX] += 1
				_changes.append("granary_lamp_artisan_lit_night_market")
			else:
				_granary["night_market_half"] = true

	# 2. 光村：织户修机判定（必须同时具备 1蜡 + 1木材/timber_ready + 支付 55 修机费）
	elif _location_code == C.LOC_LIGHT_VILLAGE:
		var _weaver: Dictionary = _buyers.get("weaver", {})
		# 若玩家没送且允许同行替代补货（且道路未断、翼村有蜡）
		if get_buyer_spendable_cash(_weaver) >= 120 and bool(_opts.get("allow_rival_supply", false)) and bool(_weaver.get("loom_broken", false)) and int(_weaver.get("stock", {}).get(C.GOODS_WAX, 0)) <= 0:
			var _wing_out: Dictionary = wing_village_dispatch_wax(_state, 1)
			if bool(_wing_out.get("ok", false)) and get_buyer_spendable_cash(_weaver) >= 120:
				_state[LEDGERS_KEY][C.LOC_WING_VILLAGE].buyers.wax_maker.cash += 120
				_weaver["cash"] = int(_weaver["cash"]) - 120
				_weaver["stock"][C.GOODS_WAX] = 1
				_ledger["rival_delivered"] = true
				_ledger["rival_name"] = str(_opts.get("rival_name", "蓝旗商号"))
				for _d in _ledger["demands"]:
					if str(_d.get("purpose_id", "")) == "light_weaver_loom_wax":
						_d["fulfilled_qty"] = int(_d.get("need_qty", 1))
				_changes.append("rival_delivered_wax_to_light_village")

		if bool(_weaver.get("loom_broken", false)):
			var _has_wax: bool = int(_weaver.get("stock", {}).get(C.GOODS_WAX, 0)) >= 1
			var _has_timber: bool = bool(_weaver.get("timber_ready", false)) and int(_weaver.get("stock", {}).get(C.GOODS_TIMBER, 0)) >= 1
			var _rfee: int = int(_weaver.get("repair_fee", 55))
			if _has_wax and _has_timber and int(_weaver.get("cash", 0)) - int(_weaver.get("reserve_cash", 160)) >= _rfee:
				_weaver["stock"][C.GOODS_WAX] = int(_weaver["stock"][C.GOODS_WAX]) - 1
				_weaver["stock"][C.GOODS_TIMBER] = int(_weaver["stock"][C.GOODS_TIMBER]) - 1
				_weaver["cash"] = int(_weaver["cash"]) - _rfee
				_weaver["wage_due"] = 0
				_ledger["wage_day"] = _day
				_weaver["loom_broken"] = false
				_weaver["stock"][C.GOODS_LINEN] = int(_weaver["stock"].get(C.GOODS_LINEN, 0)) + 2
				_weaver["new_cloth_produced"] = int(_weaver.get("new_cloth_produced", 0)) + 2
				_weaver["next_order_offered"] = true
				consumed[C.GOODS_WAX] += 1
				consumed[C.GOODS_TIMBER] += 1
				produced[C.GOODS_LINEN] += 2
				_weaver["worker_cash"] = int(_weaver.get("worker_cash",0)) + _rfee
				_changes.append("light_weaver_repaired_and_produced_cloth")
		elif _get_buyer_free_storage(_weaver) > 0:
			produced[C.GOODS_LINEN] += 1
			# 织机已修好，后续集日持续产布
			_weaver["stock"][C.GOODS_LINEN] = int(_weaver["stock"].get(C.GOODS_LINEN, 0)) + 1
			_weaver["new_cloth_produced"] = int(_weaver.get("new_cloth_produced", 0)) + 1
			_changes.append("light_weaver_regular_cloth_output")

		# 商户按实际余款补布，付过工钱的两匹订单才形成织棚履历。
		if _day % 3 == 0 and not _weaver.loom_broken:
			var local: Dictionary = _state.actors.get(C.NODE_PRIMARY_ACTOR.get(_ledger.ref_market_code, ""), {})
			var size := 3 if _ledger.get("landmark") == "weaving_shed" else 2
			var qty := mini(size, int(_weaver.stock.get(C.GOODS_LINEN, 0)) - 1)
			# 三匹新单暂时吃不下时仍可接两匹。不得挪用民运、铸币或既有合同的预留款。
			var slots := maxi(0, 12 - int(local.get("stock", {}).get(C.GOODS_LINEN, 0)))
			var capital := EconomyMarketPilot1AUtils.get_actor_spendable_cash(local, C.HH_SAFETY_CASH)
			qty = mini(qty, mini(slots, int(capital / 115)))
			if qty < 2:
				_ledger.missed_cloth_day = _day
				if slots < 2:
					_ledger.missed_cloth_reason = "布仓只余%d个空位，可收走积布腾仓" % slots
				elif capital < 230:
					_ledger.missed_cloth_reason = "村里缺%d德里收布，可来村里采购" % (230 - capital)
				else:
					_ledger.missed_cloth_reason = "织户余布不足两匹，需等下一批"
			else:
				_ledger.erase("missed_cloth_reason")
				var bill := qty * 115
				if local.cash >= C.HH_SAFETY_CASH + bill:
					local.cash -= bill
					local.stock[C.GOODS_LINEN] = int(local.stock.get(C.GOODS_LINEN, 0)) + qty
					_weaver.stock[C.GOODS_LINEN] -= qty
					_weaver.cash += bill
					EconomySquadSupplyUtils.pay_weaver(_ledger, _weaver, qty, bill, _day)
					_changes.append("paid_cloth_order")

	# 每四天本地买家供应区域工人，现金从收货方扣除。一次性工程不重开。
	if _day % 4 == 0:
		var market: Dictionary = _state.actors.get(C.NODE_PRIMARY_ACTOR.get(_ledger.ref_market_code, ""), {})
		if not market.is_empty():
			# 工人用实际发到手的工钱置办口粮，保留最初的生活费。没有余粮时不买。
			var actor_id: String = C.NODE_PRIMARY_ACTOR.get(_ledger.ref_market_code, "")
			var food_price := EconomyMarketBgUtils.get_node_unit_price(_state, _ledger.ref_market_code, C.GOODS_BREAD)
			for worker in _buyers.values():
				if int(worker.get("worker_cash", 0)) < food_price + 55 or EconomyStage2MarketUtils.get_sellable_stock(_state, actor_id, C.GOODS_BREAD) < 2:
					continue
				worker.worker_cash -= food_price
				market.cash += food_price
				market.stock[C.GOODS_BREAD] -= 1
				consumed[C.GOODS_BREAD] += 1
				_ledger.worker_meals = int(_ledger.get("worker_meals", 0)) + 1
				_changes.append("worker_bought_bread")
			for demand in _ledger.demands:
				var buyer: Dictionary = _buyers.get(demand.buyer_id, {})
				if buyer.get("role") not in ["shop", "household", "public_granary"] or demand.fulfilled_qty <= 0 or demand.uid not in [C.GOODS_BREAD, C.GOODS_SALT, C.GOODS_WAX]:
					continue
				var uid: String = demand.uid
				var price := int(demand.unit_bid) + 3
				if EconomyMarketPilot1AUtils.get_actor_spendable_cash(market, C.HH_SAFETY_CASH) < price or buyer.stock.get(uid, 0) <= buyer.get("earmarked", {}).get(uid, 0):
					continue
				# 工人消耗口粮和照明物资，不能把同一件货循环卖回给供货人。
				market.cash -= price
				consumed[uid] += 1
				buyer.cash += price
				buyer.stock[uid] -= 1
				demand.fulfilled_qty -= 1
	_ledger["last_sim_day"] = _day
	return {"ok": true, "location_code": _location_code, "day": _day, "changes": _changes}


# 面向商店与村民对话的零门槛直卖入口数据（新角色无领地/执照/分号/阿岚旧交也可直接调用）
static func build_dialogue_direct_sell_menu(_state: Dictionary, _location_code: String, _bag_counts: Dictionary) -> Dictionary:
	var _ledger: Dictionary = ensure_local_ledger(quote_state(_state), _location_code)
	var _title: String = "卖给本城（%s）" % get_location_display_name(_location_code) if bool(_ledger["is_city"]) else "卖给本村（%s）" % get_location_display_name(_location_code)
	var _items: Array = []
	for _uid in C.CORE_GOODS:
		var _have: int = int(_bag_counts.get(_uid, 0))
		if _have <= 0:
			continue
		var _pv: Dictionary = preview_direct_sell(_state, _location_code, _uid, _have)
		if int(_pv["deliverable_qty"]) > 0 or not str(_pv["remote_rumor"]).is_empty():
			_items.append({
				"goods_uid": _uid,
				"goods_name": str(C.GOODS_LABEL.get(_uid, _uid)),
				"bag_qty": _have,
				"deliverable_qty": int(_pv["deliverable_qty"]),
				"total_payout": int(_pv["total_payout"]),
				"allocations": _pv["allocations"],
				"remote_rumor": str(_pv["remote_rumor"]),
				"preview": _pv,
			})
	return {
		"title": _title,
		"location_code": _location_code,
		"is_city": bool(_ledger["is_city"]),
		"requires_license": false,
		"requires_fief": false,
		"items": _items,
	}


static func current_trade_location() -> String:
	var loc: String = GlobalTempData.get_current_location_code()
	var team = WSData.get_player_team_node()
	if not is_instance_valid(team) or not team.is_in_location or team.in_location_code != loc:
		return ""
	if loc == LOC_SKAR or (C.LOCATION_TO_NODE.has(loc) and (is_city_code(loc) or is_village_code(loc))):
		return loc
	return ""


static func _count_ws_bag_goods(_uid: String) -> int:
	return EconomyMarketBgUtils._count_bag_goods(_uid)


static func _take_goods(uid: String, qty: int) -> bool:
	var bag: Array = WSData.get_player_goods().duplicate(true)
	for i in range(bag.size()-1, -1, -1):
		var row: Dictionary = bag[i]
		if row.get("item", {}).get("uid") != uid:
			continue
		var take := mini(qty, maxi(0, int(row.get("count", 0))))
		if row.get("detail") is Array and not row.detail.is_empty():
			if row.detail.size() != int(row.count):
				return false
			row.detail.resize(row.detail.size()-take)
		row.count -= take
		qty -= take
		if row.count == 0:
			bag.remove_at(i)
		if qty == 0:
			WSData.save_my_goods(bag)
			return true
	return false


# 询价使用副本，不分走市场资金或改变存档。
static func quote_state(state: Dictionary) -> Dictionary:
	var copy := state.duplicate(false)
	if state.has("skar_local_source"):
		copy["skar_local_source"] = state.skar_local_source.duplicate(true)
	copy["stats"] = state.stats.duplicate(true)
	copy["actors"] = state.actors.duplicate(true)
	copy[LEDGERS_KEY] = state.get(LEDGERS_KEY, {}).duplicate(false)
	return copy


# 斯卡城独立本地周转金初始化（绝不从大陆城市隔空抽款，同时纳入总账守恒）
static func ensure_skar_local_source(_state: Dictionary, _initial_cash: int = 360) -> Dictionary:
	if not (_state.get("skar_local_source") is Dictionary) or _state.skar_local_source.is_empty():
		_state["skar_local_source"] = {
			"cash": maxi(_initial_cash, 0),
			"stock": {C.GOODS_BREAD: 4, C.GOODS_SALT: 6, C.GOODS_WAX: 2, C.GOODS_LINEN: 2, C.GOODS_TIMBER: 2},
			"cross_sea_npc_blocked": true,
		}
		_state["invariant_initial_cash"] = int(_state.get("invariant_initial_cash", 0)) + maxi(_initial_cash, 0)
		if _state.has("stats") and _state["stats"] is Dictionary and _state["stats"].has("initial_goods"):
			var _ig: Dictionary = _state["stats"]["initial_goods"]
			for _u in _state["skar_local_source"]["stock"].keys():
				_ig[_u] = int(_ig.get(_u, 0)) + int(_state["skar_local_source"]["stock"][_u])
	return _state["skar_local_source"]


# 无损压实地方账本（供 EconomyMarketBgUtils.compact_state_for_save 调用）
# 策略：删去零划拨且无交易的空村账本；剪除全零稀疏库存、静态文案与冗余零字段，严格保持总账现金与实物守恒不变
static func compact_local_ledgers(_state: Dictionary, _today: int = -1) -> Dictionary:
	if not _state.has(LEDGERS_KEY) or not (_state[LEDGERS_KEY] is Dictionary):
		return {"kept": 0, "pruned_empty": 0}
	var _ledgers: Dictionary = _state[LEDGERS_KEY]
	var _to_erase: Array = []
	for _loc in _ledgers.keys():
		var _l = _ledgers[_loc]
		if not (_l is Dictionary):
			_to_erase.append(_loc)
			continue
		var _buyers: Dictionary = _l.get("buyers", {})
		var _total_cash: int = 0
		var _total_stock: int = 0
		for _bid in _buyers.keys():
			var _b: Dictionary = _buyers[_bid]
			_total_cash += int(_b.get("cash", 0)) + int(_b.get("worker_cash", 0))
			var _st: Dictionary = _b.get("stock", {})
			for _uk in _st.keys():
				if int(_st[_uk]) <= 0:
					_st.erase(_uk)
				else:
					_total_stock += int(_st[_uk])
			var _em: Dictionary = _b.get("earmarked", {})
			for _ek in _em.keys():
				if int(_em[_ek]) <= 0:
					_em.erase(_ek)
			# 剥离固定可重建字段与空字典，显著降低存档体积
			_b.erase("managed_goods")
			_b.erase("name")
			for _dk in ["last_buy_day", "last_sell_day", "relief_bought_by"]:
				if _b.has(_dk) and _b[_dk] is Dictionary and _b[_dk].is_empty():
					_b.erase(_dk)
			for _zk in ["locked_cash", "due_cash", "wage_due", "resold_wax_count", "lamp_wax_drawn"]:
				if _b.has(_zk) and int(_b[_zk]) == 0:
					_b.erase(_zk)
		for _dm in _l.get("demands", []):
			if _dm is Dictionary and str(_dm.get("label", "")).is_empty():
				_dm.erase("label")
		var _txs: Array = _l.get("tx_ids", [])
		while _txs.size() > 4:
			_txs.pop_front()
		var _evs: Array = _l.get("events", [])
		while _evs.size() > 2:
			_evs.pop_front()
		# 若某普通村既无划拨现金、无实物库存、也无历史交易，可安全剪除（下次访问按需懒建）
		if _total_cash == 0 and _total_stock == 0 and _txs.is_empty() and _loc not in [C.LOC_KRISTALA, C.LOC_LIGHT_VILLAGE, C.LOC_WING_VILLAGE, LOC_SKAR]:
			_to_erase.append(_loc)
	for _k in _to_erase:
		_ledgers.erase(_k)
	return {"kept": _ledgers.size(), "pruned_empty": _to_erase.size()}

# 急单由玩家另行承接。民间补缺只对实际买得起的未签约需求加价。
static func sync_event_shortage(state: Dictionary, event: Dictionary, day: int) -> void:
	if event.is_empty() or day >= int(event.get("end_day", 0)) or day < int(event.get("start_day", 0)):
		state.erase("event_shortage")
		return
	var goods: String = event.get("goods_uid", "")
	if goods not in C.CORE_GOODS:
		goods = C.GOODS_BREAD if event.get("kind") == "famine" else C.GOODS_TIMBER
	var previous: Dictionary = state.get("event_shortage", {})
	if previous.get("start_day") == event.start_day and previous.get("to") == event.to_code and previous.get("goods_uid") == goods:
		return
	state["event_shortage"] = {"start_day":event.start_day, "until_day":int(event.end_day) - 1,
		"to":event.to_code, "goods_uid":goods, "qty":clampi(int(event.get("count", 2)), 1, 4), "covered":0, "kind":event.kind}
