# 经营支柱 v3.1：全大陆后台市场经济循环核心引擎（Phase 0 ~ Phase 4 完整版）
#
# 核心目标：
#   - 即使零玩家参与、零战争，全大陆 8 座大城、39 座村庄、5 种核心民生品与 4 家跨城商号
#     也能靠真实产销、三层需求（需要/买得起/愿意买）、工资回流、工具与车轴磨损自主运转与演化
#   - 严守不变量：现金总量（15 类主体现金 + 在途托管 - 玩家净投入）每日误差恒为 0；
#     货物总量（主体库存 + 在途货物 - 累计产出 + 累计消耗 - 玩家净卖入）每日误差恒为 0
#   - 双向联动：布告栏「本地市集」原子分单/清仓/三选一替代收益、杂货铺买卖回流、
#     货架防套利均值回归抑制、大地图真实商队抵达与遇袭、玩家货铺真实客流、M11 领地真实买家接盘
class_name EconomyMarketBgUtils
extends RefCounted

const Purchases = preload("res://gd/util/EconomyLocalPurchaseUtils.gd")
const Mint = preload("res://gd/util/EconomyMintMarket.gd")
const Partnership = preload("res://gd/util/EconomyPartnershipUtils.gd")
const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const Stage6Utils = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const StoryUtils = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")


# ------------------------------------------------------------------ 存档与状态读写

static func get_state(_scenario: String = "default") -> Dictionary:
	var _econ: Dictionary = EconomyUtils.get_economy_data()
	var _state = _econ.get(C.DATA_KEY)
	if not (_state is Dictionary) or (_state as Dictionary).is_empty():
		_state = build_initial_state(int(WSData.get_system_counter()), _scenario)
		_econ[C.DATA_KEY] = _state
	else:
		# v1 -> v2 平滑升级：保留 enabled，重建全大陆闭环而不影响玩家钱包/M1/M4/M11
		if int(_state.get("schema_version", 0)) < C.SCHEMA_VERSION:
			var _was_enabled: bool = bool(_state.get("enabled", true))
			var _prev_day: int = int(_state.get("last_sim_day", int(WSData.get_system_counter())))
			_state = build_initial_state(_prev_day, "default")
			_state["enabled"] = _was_enabled
			_econ[C.DATA_KEY] = _state
		else:
			_ensure_state_fields(_state)
	return _state


# 只读检查：存档中是否已激活且至少演进过 1 天（老测试未推进前返回 false，确保 100% 零回归）
static func has_active_state() -> bool:
	if not C.FEATURE_ENABLED:
		return false
	var _econ: Dictionary = WSData.economy_data
	if not (_econ is Dictionary):
		return false
	var _state = _econ.get(C.DATA_KEY)
	if not (_state is Dictionary) or (_state as Dictionary).is_empty():
		return false
	if not bool(_state.get("enabled", true)):
		return false
	return int(_state.get("sim_ticks", 0)) > 0


static func reset_state(_start_day: int = 0, _scenario: String = "default") -> Dictionary:
	var _econ: Dictionary = EconomyUtils.get_economy_data()
	var _state: Dictionary = build_initial_state(_start_day, _scenario)
	_econ[C.DATA_KEY] = _state
	return _state


static func set_enabled(_enabled: bool) -> void:
	var _state: Dictionary = get_state()
	_state["enabled"] = _enabled


static func resolve_node_code(_location_code: String) -> String:
	return str(C.LOCATION_TO_NODE.get(_location_code, ""))


# 构造全大陆初始闭环世界（支持 default / cash_crunch / village_glut 三种无战争历史起点）
static func build_initial_state(_start_day: int = 0, _scenario: String = "default") -> Dictionary:
	var _nodes: Dictionary = {}
	for _loc: String in C.ALL_NODES:
		var _price_bp: Dictionary = {}
		var _deferred: Dictionary = {}
		for _uid: String in C.CORE_GOODS:
			_price_bp[_uid] = _get_structural_base_bp(_loc, _uid)
			_deferred[_uid] = 0
		_nodes[_loc] = {
			"price_bp": _price_bp,
			"deferred_need": _deferred,
			"daily_traded": _make_zero_stock(),
		}

	var _actors: Dictionary = {
		# 2 座河谷具名试点村（延续 v3.1 故事锚点）
		C.ACTOR_LIGHT_VILLAGE: {
			"loc": C.LOC_LIGHT_VILLAGE,
			"cash": 900,
			"stock": {C.GOODS_BREAD: 6, C.GOODS_LINEN: 7, C.GOODS_WAX: 2, C.GOODS_TIMBER: 2, C.GOODS_SALT: 2},
			"tool_wear": 18,
			"status": "normal",
			"need_acc": _make_zero_stock(),
		},
		C.ACTOR_WING_VILLAGE: {
			"loc": C.LOC_WING_VILLAGE,
			"cash": 850,
			"stock": {C.GOODS_BREAD: 3, C.GOODS_LINEN: 2, C.GOODS_WAX: 7, C.GOODS_TIMBER: 6, C.GOODS_SALT: 2},
			"tool_wear": 15,
			"status": "normal",
			"need_acc": _make_zero_stock(),
		},
		# 克里斯塔拉中枢市民与城外大车场
		C.ACTOR_KRISTALA_HH: {
			"loc": C.LOC_KRISTALA,
			"cash": 1450,
			"stock": {C.GOODS_BREAD: 4, C.GOODS_LINEN: 2, C.GOODS_WAX: 3, C.GOODS_TIMBER: 2, C.GOODS_SALT: 2},
			"unmet_days": 0,
			"status": "normal",
			"need_acc": _make_zero_stock(),
		},
		C.ACTOR_KRISTALA_DEPOT: {
			"loc": C.LOC_KRISTALA,
			"cash": 1150,
			"stock": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 2, C.GOODS_WAX: 2, C.GOODS_TIMBER: 2, C.GOODS_SALT: 0},
			"backlog": 1,
			"status": "normal",
			"need_acc": _make_zero_stock(),
		},
		# 其余 7 座大城（市民家户 + 直属腹地村庄聚合体）
		C.ACTOR_ALTALIS_HH: _make_city_actor(C.LOC_ALTALIS, 1300, {C.GOODS_BREAD: 7, C.GOODS_LINEN: 5, C.GOODS_WAX: 3, C.GOODS_TIMBER: 3, C.GOODS_SALT: 2}),
		C.ACTOR_VERINDOR_HH: _make_city_actor(C.LOC_VERINDOR, 1300, {C.GOODS_BREAD: 4, C.GOODS_LINEN: 2, C.GOODS_WAX: 6, C.GOODS_TIMBER: 7, C.GOODS_SALT: 2}),
		C.ACTOR_DELA_HH: _make_city_actor(C.LOC_DELA, 1350, {C.GOODS_BREAD: 6, C.GOODS_LINEN: 6, C.GOODS_WAX: 2, C.GOODS_TIMBER: 4, C.GOODS_SALT: 2}),
		C.ACTOR_TELEN_HH: _make_city_actor(C.LOC_TELEN, 1350, {C.GOODS_BREAD: 6, C.GOODS_LINEN: 6, C.GOODS_WAX: 3, C.GOODS_TIMBER: 3, C.GOODS_SALT: 2}),
		C.ACTOR_RANDAL_HH: _make_city_actor(C.LOC_RANDAL, 1300, {C.GOODS_BREAD: 4, C.GOODS_LINEN: 3, C.GOODS_WAX: 6, C.GOODS_TIMBER: 7, C.GOODS_SALT: 2}),
		C.ACTOR_GIRSHA_HH: _make_city_actor(C.LOC_GIRSHA, 1350, {C.GOODS_BREAD: 3, C.GOODS_LINEN: 2, C.GOODS_WAX: 5, C.GOODS_TIMBER: 2, C.GOODS_SALT: 7}),
		C.ACTOR_IDORA_HH: _make_city_actor(C.LOC_IDORA, 1400, {C.GOODS_BREAD: 3, C.GOODS_LINEN: 2, C.GOODS_WAX: 5, C.GOODS_TIMBER: 2, C.GOODS_SALT: 8}),
		# 4 家自主跨城商号
		C.ACTOR_BLUE_BANNER: _make_carrier_actor(C.LOC_KRISTALA, 1200, {C.GOODS_BREAD: 0, C.GOODS_LINEN: 1, C.GOODS_WAX: 1, C.GOODS_TIMBER: 0, C.GOODS_SALT: 0}, 20, C.CARRIER_MIN_UNIT_MARGIN_LOCAL),
		C.ACTOR_DELA_CARRIER: _make_carrier_actor(C.LOC_DELA, 1300, {C.GOODS_BREAD: 0, C.GOODS_LINEN: 1, C.GOODS_WAX: 0, C.GOODS_TIMBER: 1, C.GOODS_SALT: 0}, 12, C.CARRIER_MIN_UNIT_MARGIN_LONG),
		C.ACTOR_STEPPE_CARAVAN: _make_carrier_actor(C.LOC_TELEN, 1300, {C.GOODS_BREAD: 0, C.GOODS_LINEN: 1, C.GOODS_WAX: 0, C.GOODS_TIMBER: 0, C.GOODS_SALT: 1}, 14, C.CARRIER_MIN_UNIT_MARGIN_LOCAL),
		C.ACTOR_OASIS_GUILD: _make_carrier_actor(C.LOC_IDORA, 1350, {C.GOODS_BREAD: 0, C.GOODS_LINEN: 0, C.GOODS_WAX: 0, C.GOODS_TIMBER: 0, C.GOODS_SALT: 2}, 10, C.CARRIER_MIN_UNIT_MARGIN_LONG),
	}

	if _scenario == "cash_crunch":
		# 场景 B：蓝旗商号垫资压货手头偏紧、车轴临近大修，大车场积压修篷单
		_actors[C.ACTOR_BLUE_BANNER]["cash"] = 240
		_actors[C.ACTOR_BLUE_BANNER]["cart_wear"] = 58
		_actors[C.ACTOR_BLUE_BANNER]["stock"][C.GOODS_TIMBER] = 3
		_actors[C.ACTOR_BLUE_BANNER]["stock"][C.GOODS_LINEN] = 0
		_actors[C.ACTOR_BLUE_BANNER]["stock"][C.GOODS_WAX] = 0
		_actors[C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_LINEN] = 0
		_actors[C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_WAX] = 0
		_actors[C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_TIMBER] = 4
		_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"] = 3
		_actors[C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_TIMBER] = 4
		_actors[C.ACTOR_KRISTALA_HH]["cash"] = 1750
		_nodes[C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 11400
	elif _scenario == "village_glut":
		# 场景 C：光村织布压库滞销，克里斯塔拉市民手头紧缩暂缓买布
		_actors[C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 15
		_actors[C.ACTOR_LIGHT_VILLAGE]["cash"] = 220
		_actors[C.ACTOR_KRISTALA_HH]["cash"] = 300
		_actors[C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 5
		_actors[C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_LINEN] = 4
		_actors[C.ACTOR_DELA_HH]["cash"] = 1850
		_nodes[C.LOC_LIGHT_VILLAGE]["price_bp"][C.GOODS_LINEN] = 8200
		_nodes[C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 9200

	var _state: Dictionary = {
		"schema_version": C.SCHEMA_VERSION,
		"enabled": true,
		"last_sim_day": _start_day,
		"sim_ticks": 0,
		"next_seq": 1,
		"escrow_cash": 0,
		"player_net_cash_out": 0,
		"nodes": _nodes,
		"actors": _actors,
		"in_transit": [],
		"offers": [],
		"rumor_ring": [],
		"stats": {
			"produced": _make_zero_stock(),
			"consumed": _make_zero_stock(),
			"player_net_sold": _make_zero_stock(),
			"initial_goods": _make_zero_stock(),
			"carrier_modes": {
				"full_dispatch": 0,
				"reduced_dispatch": 0,
				"route_switch": 0,
				"liquidate": 0,
				"pause": 0,
				"repair": 0,
			},
			"world_convoy_arrivals": 0,
			"world_convoy_raids": 0,
			"player_deals": 0,
		},
		"invariant_initial_cash": 0,
	}

	_state["invariant_initial_cash"] = get_total_cash(_state)
	_state["stats"]["initial_goods"] = get_total_goods(_state)
	return _state


static func _make_city_actor(_loc: String, _cash: int, _stock: Dictionary) -> Dictionary:
	return {
		"loc": _loc,
		"cash": _cash,
		"stock": _stock,
		"unmet_days": 0,
		"status": "normal",
		"need_acc": _make_zero_stock(),
	}


static func _make_carrier_actor(_loc: String, _cash: int, _stock: Dictionary, _wear: int, _min_margin: int) -> Dictionary:
	return {
		"loc": _loc,
		"cash": _cash,
		"stock": _stock,
		"cart_wear": _wear,
		"status": "active",
		"capacity": C.CARRIER_CAPACITY,
		"safety_cash": C.CARRIER_SAFETY_CASH,
		"min_margin": _min_margin,
		"last_route": "",
		"idle_days": 0,
		"trips_done": 0,
	}


static func _ensure_state_fields(_state: Dictionary) -> void:
	if not _state.has("schema_version"):
		_state["schema_version"] = C.SCHEMA_VERSION
	if not _state.has("enabled"):
		_state["enabled"] = true
	if not _state.has("last_sim_day"):
		_state["last_sim_day"] = int(WSData.get_system_counter())
	if not _state.has("sim_ticks"):
		_state["sim_ticks"] = 0
	if not _state.has("next_seq"):
		_state["next_seq"] = 1
	if not _state.has("escrow_cash"):
		_state["escrow_cash"] = 0
	if not _state.has("player_net_cash_out"):
		_state["player_net_cash_out"] = 0
	if not (_state.get("in_transit") is Array):
		_state["in_transit"] = []
	if not (_state.get("offers") is Array):
		_state["offers"] = []
	if not (_state.get("rumor_ring") is Array):
		_state["rumor_ring"] = []
	if not (_state.get("nodes") is Dictionary) or not (_state.get("actors") is Dictionary):
		var _fresh: Dictionary = build_initial_state(int(_state.get("last_sim_day", 0)))
		_state["nodes"] = _fresh["nodes"]
		_state["actors"] = _fresh["actors"]
		_state["stats"] = _fresh["stats"]
		_state["invariant_initial_cash"] = _fresh["invariant_initial_cash"]
	elif not (_state.get("stats") is Dictionary):
		_state["stats"] = {
			"produced": _make_zero_stock(),
			"consumed": _make_zero_stock(),
			"player_net_sold": _make_zero_stock(),
			"initial_goods": get_total_goods(_state),
			"carrier_modes": {"full_dispatch": 0, "reduced_dispatch": 0, "route_switch": 0, "liquidate": 0, "pause": 0, "repair": 0},
			"world_convoy_arrivals": 0,
			"world_convoy_raids": 0,
			"player_deals": 0,
		}


static func _make_zero_stock() -> Dictionary:
	return {
		C.GOODS_BREAD: 0,
		C.GOODS_LINEN: 0,
		C.GOODS_WAX: 0,
		C.GOODS_TIMBER: 0,
		C.GOODS_SALT: 0,
	}


# ------------------------------------------------------------------ 每日主入口

static func on_day_pass() -> int:
	if not C.FEATURE_ENABLED:
		return 0
	var _today: int = int(WSData.get_system_counter())
	var _econ: Dictionary = EconomyUtils.get_economy_data()
	var _raw = _econ.get(C.DATA_KEY)
	if not (_raw is Dictionary) or (_raw as Dictionary).is_empty():
		_econ[C.DATA_KEY] = build_initial_state(_today - 1, "default")
	var _state: Dictionary = get_state()
	if not bool(_state.get("enabled", true)):
		return 0

	var _last_day: int = int(_state.get("last_sim_day", _today))
	if _today <= _last_day:
		return 0

	var initial_trip: Dictionary = _state.get("partnership", {}).get("active", {})
	var before: String = initial_trip.get("phase", "")
	var _delta: int = mini(_today - _last_day, C.MAX_CATCHUP_DAYS)
	var _start_day: int = _today - _delta + 1
	var _steps: int = 0
	var event := EconomyOrderUtils.get_urgent_event()
	for _d in range(_start_day, _today + 1):
		EconomyLocalDirectTradeUtils.sync_event_shortage(_state, event, _d)
		_simulate_single_day(_state, _d, true)
		_state["last_sim_day"] = _d
		# 实机补算逐日使用当日行情。独立推演 step_days 不动主队钱包。
		if _state.has(EconomySelfCaravanUtils.CARAVANS_KEY):
			EconomySelfCaravanUtils.on_day_pass(_state, _d)
		if _state.has("local_ledgers") or _state.has(EconomyLocalEvolutionUtils.EVO_KEY):
			EconomyLocalEvolutionUtils.on_day_pass(_state, _d)
		_steps += 1
	if before in ["road", "wait"] and is_same(initial_trip, _state.get("partnership", {}).get("active")):
		var trip := initial_trip
		if trip.phase in ["sold", "stalled"]:
			GlobalMessageInterface.add_message({
				"content": "%s来信，%s。请到布告栏查看合伙商路。" % [C.LOCATION_LABEL[trip.dest], trip.note],
				"color": MessageConstants.MESSAGE_COLOR_ENUM.COMMON,
				"type": MessageConstants.MESSAGE_TYPE_ENUM.COMMON,
			})
	return _steps


static func step_days(_state: Dictionary, _days: int) -> int:
	_ensure_state_fields(_state)
	if not bool(_state.get("enabled", true)) or _days <= 0:
		return 0
	var _cur: int = int(_state.get("last_sim_day", 0))
	for _i in range(1, _days + 1):
		_simulate_single_day(_state, _cur + _i)
		if _state.has("local_ledgers") or _state.has(EconomyLocalEvolutionUtils.EVO_KEY):
			EconomyLocalEvolutionUtils.settle_market_history(_state, _cur + _i)
	_state["last_sim_day"] = _cur + _days
	return _days


# ------------------------------------------------------------------ 每日 6 步全大陆仿真

static func _simulate_single_day(_state: Dictionary, _day: int, sync_player: bool = false) -> void:
	_state["sim_ticks"] = int(_state.get("sim_ticks", 0)) + 1
	for key in _state.get("road_raids", {}).keys():
		if int(_state.road_raids[key].until_day) < _day:
			_state.road_raids.erase(key)
	var _nodes: Dictionary = _state["nodes"]
	for _loc: String in C.ALL_NODES:
		_nodes[_loc]["daily_traded"] = {}
		if _nodes[_loc].has("mint"):
			Mint.open_day(_state, _loc, _day)

	EconomyStage2MarketUtils.publish_closing_quotes(_state, _day - 1)
	_step1_settle_arrivals_loans_and_expiries(_state, _day)
	for key in _state.get("village_recruit_pools", {}):
		if _day % 4 == 0 and str(key).ends_with("::militia") and _state.village_recruit_pools[key] < 8:
			_state.village_recruit_pools[key] += 1
	for loc in _state.get("local_ledgers",{}).keys():
		EconomyLocalDirectTradeUtils.advance_local_settlement_day(_state,loc,_day)
	_step2_consumption_and_wear(_state, _day)
	_step3_production_and_wages(_state, _day)
	Purchases.trade_local_surplus(_state, _day, sync_player)
	if _state.get(EconomyStage2MarketUtils.STAGE2_KEY, {}).has("standing_bids"):
		Purchases.settle_day(_state, _day, sync_player)
	_settle_local_competition(_state, _day)
	if _state.has("partnership"):
		Partnership.on_market(_state, _day, true, sync_player)
	_step4_local_clearing_and_pricing(_state, _day)
	if _state.has("partnership"):
		Partnership.on_market(_state, _day, false)
	EconomyStage5IndustryProjectsUtils.settle_workshops(_state, _day)
	_step5_autonomous_merchants(_state, _day)
	for city in C.CITY_LOCATIONS:
		if _nodes[city].has("mint"):
			Mint.close_day(_nodes[city], _day)
	_step6_update_offers_and_rumors(_state, _day)
	EconomyMarketPilot1BUtils.update_village_market_messages(_state, _day)
	compact_state_for_save(_state, _day)
	EconomyMarketPilot1AUtils.on_daily_tick(_state, _day)
	EconomyStage4MercenaryUtils.on_daily_tick(_state, _day)
	EconomyStage5IndustryProjectsUtils.on_daily_tick(_state, _day)
	Stage6Utils.on_daily_tick(_state, _day)
	StoryUtils.on_daily_tick(_state, _day)
	if _day >= 20 and _day % 10 == 0 and bool(_state.get("enable_long_run_stabilizer", true)):
		_apply_long_run_market_stabilizer(_state, _day)
	if _state.has(EconomySquadSupplyUtils.BUY_ORDERS_KEY):
		EconomySquadSupplyUtils.settle_expired_buy_orders(_state, _day)


# ------------------------------------------------------------------ Step 1: 在途到货、到期垫资奉还、过期机会清理

static func _step1_settle_arrivals_loans_and_expiries(_state: Dictionary, _day: int) -> void:
	var _transit: Array = _state["in_transit"]
	var _actors: Dictionary = _state["actors"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _item = _transit[_i]
		if not (_item is Dictionary):
			_transit.remove_at(_i)
			continue
		# 经营支柱 第一阶段 1A / 1B：绑定大地图实车的货批禁止按预计日期自动卸货，必须由实车物理到站交割
		if EconomyMarketPilot1AUtils.is_pilot_transit_item(_item) or EconomyMarketPilot1BUtils.is_1b_transit_item(_item):
			continue
		if int(_item.get("arrive_day", 0)) > _day:
			continue
		# 包括普通商号的在途货。封路期间保留货权和脚钱，恢复后只卸一次。
		if EconomyMarketPilot1BUtils.is_route_disrupted(_state, _item.get("from", ""), _item.get("to", ""), _day):
			_item.arrive_day = _day + 1
			_item.delay_day = _day
			if _item.has("state_cart"):
				Stage6Utils.get_stage6_readonly(_state).requisitions[_item.state_cart].release_day = _day + 1
			continue
		if _item.has("state_cart"):
			Stage6Utils.release_requisitioned_transport(_state, _item.state_cart)
		var _actor_id: String = str(_item.get("actor", ""))
		var _to_loc: String = str(_item.get("to", ""))
		var _uid: String = str(_item.get("goods_uid", ""))
		var _qty: int = maxi(int(_item.get("qty", 0)), 0)
		var _porter_escrow: int = maxi(int(_item.get("porter_escrow", 0)), 0)
		if _actors.has(_actor_id):
			var _carrier: Dictionary = _actors[_actor_id]
			_carrier["loc"] = _to_loc
			if _qty > 0:
				_add_stock(_carrier, _uid, _qty)
				EconomyStage2MarketUtils.record_real_arrival_event(_state, _to_loc, _uid, _qty, _day)
				if _actor_id in C.CARRIER_ACTORS:
					var home: String = _carrier.get("last_trading_post", "")
					EconomyLocalEvolutionUtils.record_freight(_state, _to_loc, _day, _actor_id, _qty, home == _to_loc)
					_carrier.last_trading_post = _item.get("from", "")
		if _porter_escrow > 0:
			var _porter_actor: String = _get_city_hh_for_loc(_to_loc)
			var _escrow_now: int = int(_state.get("escrow_cash", 0))
			var _pay: int = mini(_porter_escrow, _escrow_now)
			if _pay > 0 and _actors.has(_porter_actor):
				_state["escrow_cash"] = _escrow_now - _pay
				_actors[_porter_actor]["cash"] = int(_actors[_porter_actor]["cash"]) + _pay
		_transit.remove_at(_i)

	# 玩家垫资到期奉还（从商号真实钱包扣还给玩家，严格守恒，商号真没钱则延期至有钱为止）
	var _loans: Array = _state.get("player_loans", [])
	for _k in range(_loans.size() - 1, -1, -1):
		var _loan = _loans[_k]
		if not (_loan is Dictionary):
			_loans.remove_at(_k)
			continue
		if int(_loan.get("due_day", 0)) > _day:
			continue
		var _cid: String = str(_loan.get("carrier", ""))
		var _amt: int = maxi(int(_loan.get("amount", 0)), 0)
		if not _actors.has(_cid) or _amt <= 0:
			_loans.remove_at(_k)
			continue
		var _carrier: Dictionary = _actors[_cid]
		if int(_carrier.get("cash", 0)) >= _amt + 120:
			_carrier["cash"] = int(_carrier["cash"]) - _amt
			_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) - _amt
			WSData.update_money(_amt, true)
			EconomyUtils.record_income(_amt, EconomyConstants.CATEGORY_OTHER_INCOME)
			_push_rumor(_state, _day, "repay_%s" % _cid, str(_loan.get("loc", C.LOC_KRISTALA)),
				"%s周转顺了，托人把你垫的 %d 德里原额送回。" % [_get_carrier_name(_cid), _amt])
			_loans.remove_at(_k)

	# 第二阶段：到期留价收购自动解冻（幂等）
	EconomyStage2MarketUtils.settle_expired_standing_bids(_state, _day)
	EconomyStage3IntelPeerUtils.release_expired_contracts(_state, _day)

	# 清理过期或已完成机会
	var _offers: Array = _state["offers"]
	for _j in range(_offers.size() - 1, -1, -1):
		var _offer = _offers[_j]
		if not (_offer is Dictionary) or bool(_offer.get("done", false)) or int(_offer.get("expire_day", 0)) <= _day:
			_offers.remove_at(_j)


# ------------------------------------------------------------------ Step 2: 全大陆消耗与磨损

static func _step2_consumption_and_wear(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]

	# 2.1 光村 & 翼村消耗（光村有人随试点队伍出门吃行粮时，不重复在村里吃同一份口粮）
	var _lv: Dictionary = _actors[C.ACTOR_LIGHT_VILLAGE]
	var _lv_out_on_trip: bool = EconomyMarketPilot1AUtils.has_departed_villagers_on_trip(_state)
	if _day % 2 == 0 and not (_lv_out_on_trip and _day % 4 == 2):
		_consume_or_defer_household(_state, C.ACTOR_LIGHT_VILLAGE, _nodes[C.LOC_LIGHT_VILLAGE], C.GOODS_BREAD, 1)
	if _day % 6 == 0:
		_consume_or_defer_household(_state, C.ACTOR_LIGHT_VILLAGE, _nodes[C.LOC_LIGHT_VILLAGE], C.GOODS_SALT, 1)

	var _wv: Dictionary = _actors[C.ACTOR_WING_VILLAGE]
	if _day % 2 == 0:
		_consume_or_defer_household(_state, C.ACTOR_WING_VILLAGE, _nodes[C.LOC_WING_VILLAGE], C.GOODS_BREAD, 1)
	if _day % 5 == 0:
		_consume_or_defer_household(_state, C.ACTOR_WING_VILLAGE, _nodes[C.LOC_WING_VILLAGE], C.GOODS_LINEN, 1)
	if _day % 6 == 3:
		_consume_or_defer_household(_state, C.ACTOR_WING_VILLAGE, _nodes[C.LOC_WING_VILLAGE], C.GOODS_SALT, 1)

	# 2.2 全大陆 8 座大城居民消费（各城按节拍耗 5 类民生品，保证东西部各城真实呼吸）
	var _khh: Dictionary = _actors[C.ACTOR_KRISTALA_HH]
	var _knode: Dictionary = _nodes[C.LOC_KRISTALA]
	_consume_or_defer_household(_state, C.ACTOR_KRISTALA_HH, _knode, C.GOODS_BREAD, 1)
	if _day % 2 == 0:
		_consume_or_defer_household(_state, C.ACTOR_KRISTALA_HH, _knode, C.GOODS_LINEN, 1)
	if _day % 2 == 1:
		_consume_or_defer_household(_state, C.ACTOR_KRISTALA_HH, _knode, C.GOODS_WAX, 1)
	if _day % 4 == 0:
		_consume_or_defer_household(_state, C.ACTOR_KRISTALA_HH, _knode, C.GOODS_TIMBER, 1)
	if _day % 3 == 0:
		_consume_or_defer_household(_state, C.ACTOR_KRISTALA_HH, _knode, C.GOODS_SALT, 1)

	if _day % 3 == 0 and int(_khh["cash"]) > C.HH_KRISTALA_SAFETY_CASH + 500:
		if _transfer_cash(_khh, _actors[C.ACTOR_KRISTALA_DEPOT], C.TOWN_CARTING_SERVICE_FEE):
			_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"] = mini(int(_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"]) + 1, 8)

	# 其余 7 城居民消耗（按城索引错峰，避免同日同步共振）
	var _other_cities: Array[String] = [
		C.LOC_ALTALIS, C.LOC_VERINDOR, C.LOC_DELA, C.LOC_TELEN, C.LOC_RANDAL, C.LOC_GIRSHA, C.LOC_IDORA
	]
	for _idx in range(_other_cities.size()):
		var _city: String = _other_cities[_idx]
		var _hh: Dictionary = _actors[C.NODE_PRIMARY_ACTOR[_city]]
		var _cnode: Dictionary = _nodes[_city]
		var _phase: int = _day + _idx
		if _phase % 2 == 0:
			_consume_or_defer_household(_state, C.NODE_PRIMARY_ACTOR[_city], _cnode, C.GOODS_BREAD, 1)
		if _phase % 3 == 0:
			_consume_or_defer_household(_state, C.NODE_PRIMARY_ACTOR[_city], _cnode, C.GOODS_LINEN, 1)
		if _phase % 3 == 1:
			_consume_or_defer_household(_state, C.NODE_PRIMARY_ACTOR[_city], _cnode, C.GOODS_WAX, 1)
		if _phase % 3 == 2:
			_consume_or_defer_household(_state, C.NODE_PRIMARY_ACTOR[_city], _cnode, C.GOODS_TIMBER, 1)
		if _phase % 4 == 1:
			_consume_or_defer_household(_state, C.NODE_PRIMARY_ACTOR[_city], _cnode, C.GOODS_SALT, 1)

	# 2.3 克里斯塔拉大车场修篷/修轴单消耗 + 发工钱
	var _depot: Dictionary = _actors[C.ACTOR_KRISTALA_DEPOT]
	var _backlog: int = int(_depot.get("backlog", 0))
	if _backlog > 0:
		var _can_canopy: bool = EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_DEPOT, C.GOODS_LINEN) >= 2 and EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_DEPOT, C.GOODS_WAX) >= 1
		var _can_axle: bool = EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_DEPOT, C.GOODS_TIMBER) >= 1 and EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_DEPOT, C.GOODS_WAX) >= 1
		if _can_canopy and EconomyMarketPilot1AUtils.get_actor_spendable_cash(_depot) >= C.DEPOT_JOB_WORKER_WAGE:
			_consume_stock(_state, _depot, C.GOODS_LINEN, 2)
			_consume_stock(_state, _depot, C.GOODS_WAX, 1)
			_transfer_cash(_depot, _khh, C.DEPOT_JOB_WORKER_WAGE)
			_depot["backlog"] = _backlog - 1
			_depot["status"] = "normal"
			StoryUtils.on_depot_repair_completed(_state, _day)
		elif _can_axle and EconomyMarketPilot1AUtils.get_actor_spendable_cash(_depot) >= C.DEPOT_JOB_WORKER_WAGE:
			_consume_stock(_state, _depot, C.GOODS_TIMBER, 1)
			_consume_stock(_state, _depot, C.GOODS_WAX, 1)
			_transfer_cash(_depot, _khh, C.DEPOT_JOB_WORKER_WAGE)
			_depot["backlog"] = _backlog - 1
			_depot["status"] = "normal"
		else:
			_depot["status"] = "waiting_materials"
			if EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_DEPOT, C.GOODS_LINEN) < 2:
				_add_deferred_need(_knode, C.GOODS_LINEN, 1)
			if EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_DEPOT, C.GOODS_WAX) < 1:
				_add_deferred_need(_knode, C.GOODS_WAX, 1)
			if EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_DEPOT, C.GOODS_TIMBER) < 1:
				_add_deferred_need(_knode, C.GOODS_TIMBER, 1)


static func _consume_or_defer_household(
	_state: Dictionary, _actor_id: String, _node: Dictionary, _uid: String, _qty: int
) -> void:
	var _hh: Dictionary = _state["actors"][_actor_id]
	if EconomyStage2MarketUtils.get_sellable_stock(_state, _actor_id, _uid) >= _qty:
		_consume_stock(_state, _hh, _uid, _qty)
		_hh["unmet_days"] = maxi(int(_hh.get("unmet_days", 0)) - 1, 0)
	else:
		_add_need_acc(_hh, _uid, _qty)
		_add_deferred_need(_node, _uid, _qty)
		_hh["unmet_days"] = mini(int(_hh.get("unmet_days", 0)) + 1, 30)


# ------------------------------------------------------------------ Step 3: 产区排产与工资回流

static func _step3_production_and_wages(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]

	# 3.1 光村：产黑面包 + 亚麻布
	var _lv: Dictionary = _actors[C.ACTOR_LIGHT_VILLAGE]
	var _lv_wear: int = int(_lv.get("tool_wear", 0))
	if _lv_wear >= 40:
		if EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_LIGHT_VILLAGE, C.GOODS_TIMBER) >= 1 and EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_LIGHT_VILLAGE, C.GOODS_WAX) >= 1 \
				and EconomyMarketPilot1AUtils.get_actor_spendable_cash(_lv) >= C.LOOM_REPAIR_SERVICE_FEE:
			_consume_stock(_state, _lv, C.GOODS_TIMBER, 1)
			_consume_stock(_state, _lv, C.GOODS_WAX, 1)
			_transfer_cash(_lv, _actors[C.ACTOR_KRISTALA_HH], C.LOOM_REPAIR_SERVICE_FEE)
			_lv_wear = maxi(_lv_wear - 42, 0)
			_lv["tool_wear"] = _lv_wear
		else:
			if EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_LIGHT_VILLAGE, C.GOODS_TIMBER) < 1:
				_add_deferred_need(_nodes[C.LOC_LIGHT_VILLAGE], C.GOODS_TIMBER, 1)
			if EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_LIGHT_VILLAGE, C.GOODS_WAX) < 1:
				_add_deferred_need(_nodes[C.LOC_LIGHT_VILLAGE], C.GOODS_WAX, 1)

	if _get_stock(_lv, C.GOODS_BREAD) < 12:
		_produce_stock(_state, _lv, C.GOODS_BREAD, 1 if _day % 2 == 0 else 2)

	var _linen_stock: int = _get_stock(_lv, C.GOODS_LINEN)
	var _lv_overstock_cap: int = 14 + EconomyStage5IndustryProjectsUtils.get_node_overstock_bonus(_state, C.LOC_LIGHT_VILLAGE)
	var _lv_out_linen: int = 0
	if _lv_wear >= 82:
		_lv["status"] = "tool_broken"
	elif _linen_stock >= _lv_overstock_cap:
		_lv["status"] = "overstocked"
	else:
		_lv_out_linen = 2 if (_linen_stock < 9 and _lv_wear < 60) else 1
		_produce_stock(_state, _lv, C.GOODS_LINEN, _lv_out_linen)
		_lv["tool_wear"] = mini(_lv_wear + 5 * _lv_out_linen, 100)
		_lv["status"] = "normal"
	StoryUtils.on_light_village_loom_tick(_state, _day, str(_lv["status"]), int(_lv.get("tool_wear", 0)), _get_stock(_lv, C.GOODS_LINEN), _lv_out_linen)

	if int(_lv["cash"]) > 950:
		_transfer_cash(_lv, _actors[C.ACTOR_KRISTALA_HH], C.VILLAGE_CRAFT_SERVICE_FEE)
	if _day % 3 == 0 and int(_lv["cash"]) > 1300:
		_transfer_cash(_lv, _actors[C.ACTOR_DELA_HH], C.LOOM_REPAIR_SERVICE_FEE)

	# 3.2 翼村：产蜡块 + 木材（含木材应急自修防止死锁；已投用大仓提高库容上限 +4）
	var _wv: Dictionary = _actors[C.ACTOR_WING_VILLAGE]
	var _wv_wear: int = int(_wv.get("tool_wear", 0))
	if _wv_wear >= 45 and EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_WING_VILLAGE, C.GOODS_TIMBER) >= 1:
		if EconomyMarketPilot1AUtils.get_actor_spendable_cash(_wv) >= C.VILLAGE_SAFETY_CASH + C.WING_TOOL_REPAIR_FEE:
			_consume_stock(_state, _wv, C.GOODS_TIMBER, 1)
			_transfer_cash(_wv, _actors[C.ACTOR_KRISTALA_DEPOT], C.WING_TOOL_REPAIR_FEE)
			_wv_wear = maxi(_wv_wear - 45, 0)
			_wv["tool_wear"] = _wv_wear
		else:
			_consume_stock(_state, _wv, C.GOODS_TIMBER, 1)
			_wv_wear = maxi(_wv_wear - 32, 0)
			_wv["tool_wear"] = _wv_wear

	var _wv_cap: int = 12 + EconomyStage5IndustryProjectsUtils.get_node_overstock_bonus(_state, C.LOC_WING_VILLAGE)
	if _wv_wear >= 85:
		_wv["status"] = "tool_broken"
	else:
		var _wax_s: int = _get_stock(_wv, C.GOODS_WAX)
		var _tim_s: int = _get_stock(_wv, C.GOODS_TIMBER)
		var _did_work: bool = false
		if _wax_s < _wv_cap:
			_produce_stock(_state, _wv, C.GOODS_WAX, 2 if _wax_s < 8 else 1)
			_did_work = true
		if _tim_s < _wv_cap:
			_produce_stock(_state, _wv, C.GOODS_TIMBER, 2 if _tim_s < 8 else 1)
			_did_work = true
		if _did_work:
			_wv["tool_wear"] = mini(_wv_wear + 5, 100)
			_wv["status"] = "normal"
		else:
			_wv["status"] = "overstocked"

	if _day % 3 == 2 and int(_wv["cash"]) > 950:
		_transfer_cash(_wv, _actors[C.ACTOR_KRISTALA_DEPOT], C.WING_TOOL_REPAIR_FEE)

	# 3.2b 第五阶段已投用水渠：隔日为当地产出 +1 份真实黑面包（纳入产销守恒）
	if _day % 2 == 0:
		for _canal_loc: String in EconomyStage5IndustryProjectsUtils.get_operational_canal_locations(_state):
			var _c_aid: String = str(C.NODE_PRIMARY_ACTOR.get(_canal_loc, ""))
			if _c_aid != "" and _actors.has(_c_aid) and _get_stock(_actors[_c_aid], C.GOODS_BREAD) < 20:
				_produce_stock(_state, _actors[_c_aid], C.GOODS_BREAD, 1)

	var orders: bool = _state.get(EconomyStage2MarketUtils.STAGE2_KEY, {}).has("standing_bids")
	# 克城蜡坊按库存开工，余货可以卖给修篷同行，最多存两批。
	var workshop: Dictionary = _actors[C.ACTOR_KRISTALA_HH]
	if _day % 4 == 0 and _get_stock(workshop, C.GOODS_WAX) < 4:
		var before := _get_stock(workshop, C.GOODS_WAX)
		if orders:
			Purchases.produce_regional(_state, C.LOC_KRISTALA, C.GOODS_WAX, 3, _day)
		else:
			_produce_stock(_state, workshop, C.GOODS_WAX, 3)
		_reduce_need_after_buy(workshop, _nodes[C.LOC_KRISTALA], C.GOODS_WAX, _get_stock(workshop, C.GOODS_WAX) - before)

	# 3.3 其余 7 城腹地村庄聚合产出（严格按各城原版特产谱系产出，压库自动停产）
	var _hinterland_cities: Array[String] = [
		C.LOC_ALTALIS, C.LOC_VERINDOR, C.LOC_DELA, C.LOC_TELEN, C.LOC_RANDAL, C.LOC_GIRSHA, C.LOC_IDORA
	]
	for _idx in range(_hinterland_cities.size()):
		var _city: String = _hinterland_cities[_idx]
		var _prof: Dictionary = C.CITY_PRODUCTION_PROFILE[_city]
		var _hh: Dictionary = _actors[C.NODE_PRIMARY_ACTOR[_city]]
		var _p1: String = str(_prof["primary"])
		var _p2: String = str(_prof["secondary"])
		# 特产压库后让出工日。当地腹地缓慢补做久缺的民生品，不凭空增加现金。
		var phase := _day + _idx
		var node: Dictionary = _nodes[_city]
		if phase % 2 == 0:
			var surplus := _get_stock(_hh, _p1) >= 9
			if not surplus:
				var qty := 2 if _get_stock(_hh, _p1) < 8 else 1
				if orders:
					Purchases.produce_regional(_state, _city, _p1, qty, _day)
				else:
					_produce_stock(_state, _hh, _p1, qty)
			else:
				_reassign_work(_state, _hh, node, phase)
		if phase % 3 == 0 and _get_stock(_hh, _p2) < 8:
			var qty := 2 if _get_stock(_hh, _p2) < 5 else 1
			if orders:
				Purchases.produce_regional(_state, _city, _p2, qty, _day)
			else:
				_produce_stock(_state, _hh, _p2, qty)
		if phase % 2 == 1:
			_reassign_work(_state, _hh, node, phase)
		# 城市间定期行会/驿路互通费用（防止单一城市无限吸干全大陆货币，严格守恒）
		if (_day + _idx) % 4 == 0 and int(_hh["cash"]) > 1500:
			# 交给邻城承接驿路劳务，优先雇佣缺现金的邻居。避免全大陆路费只流向克城。
			var _target_hh: String = C.ACTOR_KRISTALA_HH
			var lowest := 1200
			for nearby in C.CITY_NEIGHBORS[_city]:
				if nearby not in C.CITY_LOCATIONS:
					continue
				var worker: String = C.NODE_PRIMARY_ACTOR[nearby]
				if int(_actors[worker].cash) < lowest:
					_target_hh = worker
					lowest = int(_actors[worker].cash)
			_transfer_cash(_hh, _actors[_target_hh], C.REGIONAL_UPKEEP_FEE)

	# 3.4 4 家商号伙计与车夫工钱（盈利后流回总部城市市民钱包）
	if _day % 3 == 0:
		for _cid: String in C.CARRIER_ACTORS:
			var _carrier: Dictionary = _actors[_cid]
			if int(_carrier["cash"]) > 900:
				var _home_hh: String = _get_city_hh_for_loc(str(C.CARRIER_HOME_CITY[_cid]))
				_transfer_cash(_carrier, _actors[_home_hh], C.DEPOT_JOB_WORKER_WAGE)


# 一次只转产一种，先解决累积时间最长的短缺。按城错峰处理同分，不替商队补齐目标库存。
static func _reassign_work(state: Dictionary, household: Dictionary, node: Dictionary, phase: int) -> void:
	var needs: Dictionary = household.get("need_acc", {})
	if needs.is_empty():
		return
	var best := ""
	var score := 0
	for i in C.CORE_GOODS.size():
		var uid: String = C.CORE_GOODS[(i + phase) % C.CORE_GOODS.size()]
		var missed := int(needs.get(uid, 0))
		if missed < 4 or _get_stock(household, uid) > 0:
			continue
		var weight := missed * 1000 + int(node.price_bp[uid]) - C.BP_ONE
		if weight > score:
			best = uid
			score = weight
	if best != "":
		var qty := 3 if best == C.GOODS_BREAD else 2
		_produce_stock(state, household, best, qty)
		_reduce_need_after_buy(household, node, best, qty)


# ------------------------------------------------------------------ Step 4: 本地出清与全大陆价格发现

static func _step4_local_clearing_and_pricing(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]

	# 4.1 商号在所在节点向真实有钱买方出货
	var absent := {}
	for _carrier_id: String in C.CARRIER_ACTORS:
		if not carrier_available(_state, _carrier_id):
			absent[_carrier_id] = true
			continue
		var _carrier: Dictionary = _actors[_carrier_id]
		var _loc: String = str(_carrier.get("loc", ""))
		if not _nodes.has(_loc):
			continue
		var _node: Dictionary = _nodes[_loc]
		var _liquidating: bool = str(_carrier.get("status", "")) == "liquidating"
		for _uid: String in C.CORE_GOODS:
			if _carrier.stock.get(_uid, 0) <= 0:
				continue
			var _avail: int = EconomyStage2MarketUtils.get_sellable_stock(_state, _carrier_id, _uid)
			if _avail <= 0:
				continue
			var _ask_price := int(wholesale_bid(_state, _loc, _uid).price)
			if _liquidating:
				_ask_price = maxi(int(get_node_unit_price(_state, _loc, _uid) * 86 / 100), 1)
			var _buyers: Array = _get_local_buyers_for(_loc, _uid)
			for _buyer_id in _buyers:
				if _avail <= 0:
					break
				var _bid_s: String = str(_buyer_id)
				var _buyer: Dictionary = _actors[_bid_s]
				var _buy_qty: int = _compute_buyer_willing_qty(_state, _bid_s, _buyer, _loc, _uid, _ask_price, _avail)
				if _buy_qty <= 0 and _node.has("mint") and _node.mint.has("until"):
					_buy_qty = Mint.advance(_state, _loc, _bid_s, _uid, _ask_price, _day)
				if _buy_qty <= 0:
					continue
				var _total_cost: int = _buy_qty * _ask_price
				if _transfer_cash(_buyer, _carrier, _total_cost):
					_move_stock(_carrier, _buyer, _uid, _buy_qty)
					_avail -= _buy_qty
					_record_node_traded(_node, _uid, _buy_qty)
					_reduce_need_after_buy(_buyer, _node, _uid, _buy_qty)
					Stage6Utils.collect_settled_market_levy(_state, _loc, _carrier_id, _total_cost, _day)
					if _state.has("partnership"):
						var shipment: Dictionary = _state.partnership.get("active", {})
						if shipment.get("dest") == _loc and shipment.uid == _uid and shipment.eta == _day:
							shipment.rival = _carrier_id
		if _liquidating and _get_total_actor_stock(_carrier) <= 0:
			_carrier["status"] = "active"

	for city in C.CITY_LOCATIONS:
		if _nodes[city].has("mint"):
			Mint.worker_meal(_state, city, _day)

	# 4.2 克里斯塔拉本地市民余货向车场微调撮合
	var _khh: Dictionary = _actors[C.ACTOR_KRISTALA_HH]
	var _depot: Dictionary = _actors[C.ACTOR_KRISTALA_DEPOT]
	for _uid: String in [C.GOODS_LINEN, C.GOODS_WAX, C.GOODS_TIMBER]:
		if EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_HH, _uid) >= 4 and _get_stock(_depot, _uid) < 2:
			var _p: int = get_node_unit_price(_state, C.LOC_KRISTALA, _uid)
			if _transfer_cash(_depot, _khh, _p):
				_move_stock(_khh, _depot, _uid, 1)
				_record_node_traded(_nodes[C.LOC_KRISTALA], _uid, 1)
				Stage6Utils.collect_settled_market_levy(_state, C.LOC_KRISTALA, C.ACTOR_KRISTALA_HH, _p, _day)

	# 4.3 一次 O(actors) 遍历聚合 10 节点可售库存（扣除留用/已付未提/寄售）→ 全大陆供需价格发现
	EconomyStage2MarketUtils.snapshot_prev_prices_before_step4(_state)
	var _supply_map: Dictionary = {}
	for _loc_init: String in C.ALL_NODES:
		_supply_map[_loc_init] = _make_zero_stock()
	var holds: Dictionary = _state.get(EconomyStage2MarketUtils.STAGE2_KEY, {}).get("reserved_stock", {})
	for _aid: String in _actors:
		var _a: Dictionary = _actors[_aid]
		var _aloc: String = str(_a.get("loc", ""))
		if absent.has(_aid) or not _supply_map.has(_aloc):
			continue
		var _bucket: Dictionary = _supply_map[_aloc]
		var stock: Dictionary = _a.get("stock", {})
		if holds.has(_aid):
			var reserved: Dictionary = holds[_aid]
			for _uid: String in C.CORE_GOODS:
				_bucket[_uid] += maxi(int(stock.get(_uid, 0)) - int(reserved.get(_uid, 0)), 0)
		else:
			for _uid: String in C.CORE_GOODS:
				_bucket[_uid] += maxi(int(stock.get(_uid, 0)), 0)

	if GlobalLocationData.world_math != null and _price_batch(_state, _supply_map):
		EconomyStage2MarketUtils.update_price_reasons_after_step4(_state, _day, _supply_map)
		EconomyStage2MarketUtils.record_local_market(_state, _day)
		return
	for _loc: String in C.ALL_NODES:
		var _node: Dictionary = _nodes[_loc]
		var _target_map: Dictionary = _get_node_target_map(_loc)
		var _buyer_cash: int = _get_location_consumer_cash(_state, _loc)
		var _cash_soft_bp: int = 0
		if _buyer_cash < 500:
			_cash_soft_bp = -650
		elif _buyer_cash > 1650:
			_cash_soft_bp = 300

		if _node.has("mint"):
			_cash_soft_bp += 100 * int(_node.mint.heat)
		var _loc_supply: Dictionary = _supply_map[_loc]
		var _node_def: Dictionary = _node["deferred_need"]
		var _node_bp: Dictionary = _node["price_bp"]
		for _uid: String in C.CORE_GOODS:
			var _supply: int = int(_loc_supply[_uid])
			var _target: int = int(_target_map[_uid])
			var _deferred: int = int(_node_def.get(_uid, 0))
			var _base_bp: int = _get_structural_base_bp(_loc, _uid)
			var _supply_bp: int = clampi((_target - _supply) * 420, -2000, 2200)
			var _demand_bp: int = mini(_deferred * 360, 1800)
			var _glut_cut_bp: int = -550 if _supply >= 10 else 0

			var _target_bp: int = clampi(
				_base_bp + _supply_bp + _demand_bp + _cash_soft_bp + _glut_cut_bp,
				C.PRICE_BP_MIN,
				C.PRICE_BP_MAX
			)
			var _cur_bp: int = int(_node_bp[_uid])
			var _step_delta: int = clampi(_target_bp - _cur_bp, -C.PRICE_BP_MAX_DAILY_STEP, C.PRICE_BP_MAX_DAILY_STEP)
			_node_bp[_uid] = clampi(_cur_bp + _step_delta, C.PRICE_BP_MIN, C.PRICE_BP_MAX)
	EconomyStage2MarketUtils.update_price_reasons_after_step4(_state, _day, _supply_map)
	EconomyStage2MarketUtils.record_local_market(_state, _day)


# Immutable base prices and target stocks depend only on game constants.
static var _price_template := PackedInt64Array()

static func _price_batch(state: Dictionary, supply: Dictionary) -> bool:
	if _price_template.is_empty():
		for loc in C.ALL_NODES:
			var targets := _get_node_target_map(loc)
			for uid in C.CORE_GOODS:
				_price_template.append_array(PackedInt64Array([_get_structural_base_bp(loc, uid), targets[uid], 0, 0, 0, 0]))
	var rows := _price_template.duplicate()
	var nodes: Dictionary = state.nodes
	var i := 0
	for loc in C.ALL_NODES:
		var market: Dictionary = nodes[loc]
		var stock: Dictionary = supply[loc]
		var needs: Dictionary = market.deferred_need
		var bp: Dictionary = market.price_bp
		var cash := _get_location_consumer_cash(state, loc)
		var adjustment := -650 if cash < 500 else (300 if cash > 1650 else 0)
		if market.has("mint"):
			adjustment += 100 * int(market.mint.heat)
		for uid in C.CORE_GOODS:
			rows[i + 2] = int(stock.get(uid, 0))
			rows[i + 3] = int(needs.get(uid, 0))
			rows[i + 4] = adjustment
			rows[i + 5] = int(bp.get(uid, 10000))
			i += 6
	var prices: PackedInt64Array = GlobalLocationData.world_math.world_prices(rows, C.PRICE_BP_MIN, C.PRICE_BP_MAX, C.PRICE_BP_MAX_DAILY_STEP)
	if prices.size() * 6 != rows.size():
		return false
	i = 0
	for loc in C.ALL_NODES:
		var market: Dictionary = nodes[loc]
		var bp: Dictionary = market.price_bp
		for uid in C.CORE_GOODS:
			bp[uid] = prices[i]
			i += 1
	return true


static func _get_node_target_map(_loc: String) -> Dictionary:
	if _loc == C.LOC_LIGHT_VILLAGE:
		return C.VILLAGE_LIGHT_TARGET_STOCK
	if _loc == C.LOC_WING_VILLAGE:
		return C.VILLAGE_WING_TARGET_STOCK
	return C.DEFAULT_CITY_TARGET_STOCK


static func _get_structural_base_bp(_loc: String, _uid: String) -> int:
	if _loc == C.LOC_LIGHT_VILLAGE and (_uid == C.GOODS_LINEN or _uid == C.GOODS_BREAD):
		return 9000
	if _loc == C.LOC_WING_VILLAGE and (_uid == C.GOODS_WAX or _uid == C.GOODS_TIMBER):
		return 9000
	if C.CITY_PRODUCTION_PROFILE.has(_loc):
		var _prof: Dictionary = C.CITY_PRODUCTION_PROFILE[_loc]
		if _uid == str(_prof["primary"]):
			return 9200
		if _uid == str(_prof["shortage"]):
			return 10700
	return C.BP_ONE


# 三层需求核心：需要 × 买得起 × 愿意买
static func _compute_buyer_willing_qty(
	_state: Dictionary, _buyer_id: String, _buyer: Dictionary,
	_loc: String, _uid: String, _unit_price: int, _max_avail: int
) -> int:
	if _unit_price <= 0 or _max_avail <= 0:
		return 0
	return mini(_max_avail, get_buyer_demand(_state, _buyer_id, _buyer, _loc, _uid, _unit_price).payable)


# 行情显示与实物交割共享缺口、可花余额、出价上限。
static func get_buyer_demand(
	_state: Dictionary, _buyer_id: String, _buyer: Dictionary, _loc: String, _uid: String, _unit_price: int
) -> Dictionary:
	var demand := {}
	_fill_buyer_demand(_state, _buyer_id, _buyer, _loc, _uid, _unit_price, demand)
	return demand


# 一张收市价单涉及五十种地点/货物组合，计算时重复使用当次的临时结果。
static func _fill_buyer_demand(
	_state: Dictionary, _buyer_id: String, _buyer: Dictionary, _loc: String, _uid: String, _unit_price: int, demand: Dictionary
) -> void:
	var _cash: int = int(_buyer.get("cash", 0))
	var _stock_now: int = int(_buyer.stock.get(_uid, 0))
	var _ref: int = int(C.REF_PRICE.get(_uid, 100))
	var _deferred: int = int(_state["nodes"][_loc]["deferred_need"].get(_uid, 0))

	var _want: int = 0
	var _safety_cash: int = C.HH_SAFETY_CASH
	var _willing_bp: int = 11200

	if _buyer_id == C.ACTOR_KRISTALA_DEPOT:
		_safety_cash = C.DEPOT_SAFETY_CASH
		var _backlog: int = int(_buyer.get("backlog", 0))
		if _uid == C.GOODS_LINEN:
			_want = maxi(2 + mini(_backlog, 2) - _stock_now, 0)
		elif _uid == C.GOODS_WAX or _uid == C.GOODS_TIMBER:
			_want = maxi(2 + mini(_backlog, 1) - _stock_now, 0)
		_willing_bp = 12200 + mini(_backlog * 400, 1300)
	elif _buyer_id == C.ACTOR_LIGHT_VILLAGE:
		_safety_cash = C.VILLAGE_SAFETY_CASH
		if _uid == C.GOODS_TIMBER or _uid == C.GOODS_WAX:
			var _need_cap: int = 3 if int(_buyer.get("tool_wear", 0)) >= 35 else 2
			_want = maxi(_need_cap - _stock_now, 0)
			_willing_bp = 12400 if int(_buyer.get("tool_wear", 0)) >= 50 else 11200
		elif _uid == C.GOODS_SALT:
			_want = maxi(2 - _stock_now, 0)
			_willing_bp = 11200
	elif _buyer_id == C.ACTOR_WING_VILLAGE:
		_safety_cash = C.VILLAGE_SAFETY_CASH
		if _uid == C.GOODS_BREAD:
			_safety_cash = 40
			_want = maxi(4 - _stock_now, 0)
			_willing_bp = C.PRICE_BP_MAX
		elif _uid == C.GOODS_LINEN or _uid == C.GOODS_SALT:
			_want = maxi(3 - _stock_now, 0)
			_willing_bp = 11400
	else:
		# 全大陆 8 座大城居民家户统一遵循三层需求
		var _target_hold: int = 4 if _uid == C.GOODS_BREAD else 3
		if _state["nodes"][C.LOC_DELA].has("stage5"):
			if _uid == C.GOODS_BREAD:
				_target_hold += EconomyStage5IndustryProjectsUtils.get_market_extra_sale_capacity(_state, _loc)
			_target_hold += EconomyStage5IndustryProjectsUtils.get_temple_festival_demand_bonus(_state, _loc, int(_state.get("last_sim_day", 0)), _uid)
		_want = maxi(_target_hold + mini(_deferred, 2) - _stock_now, 0)
		if _uid == C.GOODS_BREAD:
			_safety_cash = 0
			_willing_bp = C.PRICE_BP_MAX
		else:
			_willing_bp = mini(11000 + _deferred * 700, C.PRICE_BP_MAX)
			if _cash < _safety_cash + 220:
				_willing_bp -= 900

	var _willing_price: int = (_ref * _willing_bp + C.BP_ONE / 2) / C.BP_ONE
	var _spendable: int = maxi(_cash - maxi(int(_buyer.get("reserved_cash", 0)), 0) - _safety_cash, 0)
	var _payable: int = 0
	if _want > 0 and _unit_price > 0 and _unit_price <= _willing_price:
		_payable = mini(_want, _spendable / _unit_price)
	demand.need = _want
	demand.spendable = _spendable
	demand.payable = _payable
	demand.limit = _willing_price


# 买方还价只用于批发交割，零售仍按货架价。多位买家按能共同接受的报价凑批。
static func wholesale_bid(state: Dictionary, loc: String, uid: String) -> Dictionary:
	var quote := wholesale_terms(state, loc, uid, {})
	return {"price": quote.x, "qty": quote.y}


static func wholesale_terms(state: Dictionary, loc: String, uid: String, demand: Dictionary) -> Vector2i:
	var ask := get_node_unit_price(state, loc, uid)
	var price := ask
	var qty := 0
	for buyer_id in _get_local_buyers_for(loc, uid):
		_fill_buyer_demand(state, buyer_id, state.actors[buyer_id], loc, uid, ask, demand)
		var bid := mini(ask, int(demand.limit))
		if bid * 100 < ask * 85:
			continue
		var units := int(demand.payable) if bid == ask else mini(int(demand.need), int(demand.spendable) / maxi(bid, 1))
		if units > 0:
			price = mini(price, bid)
			qty += units
	return Vector2i(price, qty)


# ------------------------------------------------------------------ Step 5: 4 家商号全大陆自主经营

static func _step5_autonomous_merchants(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _modes: Dictionary = _state["stats"]["carrier_modes"]

	for _carrier_id: String in C.CARRIER_ACTORS:
		var _carrier: Dictionary = _actors[_carrier_id]
		if _has_in_transit(_state, _carrier_id):
			continue
		if EconomyMarketPilot1BUtils.should_block_bg_carrier_dispatch(_state, _carrier_id, _day):
			continue
		# 第六阶段：被战时征用的民运商队同步退出民用档期，释放后立即恢复
		if not Stage6Utils.is_unit_available_for_civilian_schedule(_state, _carrier_id):
			if _carrier.get("status") != "suspended_exit":
				_carrier["status"] = "requisitioned"
			_modes["pause"] = int(_modes.get("pause", 0)) + 1
			continue
		if _update_carrier_lifecycle(_state, _carrier_id, _carrier, _day):
			continue

		var _wear: int = int(_carrier.get("cart_wear", 0))
		if _wear >= C.CART_REPAIR_TRIGGER_WEAR:
			if _transfer_cash(_carrier, _actors[C.ACTOR_KRISTALA_DEPOT], C.CART_REPAIR_FEE):
				_carrier["cart_wear"] = maxi(_wear - 48, 0)
				_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"] = mini(int(_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"]) + 1, 8)
				_carrier["status"] = "repairing"
				_modes["repair"] = int(_modes.get("repair", 0)) + 1
				_push_rumor(_state, _day, "rep_%s" % _carrier_id, str(_carrier.get("loc", C.LOC_KRISTALA)),
					"%s车轴磨得厉害，正在克里斯塔拉大车场修车。" % _get_carrier_name(_carrier_id))
				continue
			else:
				if _get_total_actor_stock(_carrier) > 0:
					_carrier["status"] = "liquidating"
					_modes["liquidate"] = int(_modes.get("liquidate", 0)) + 1
				else:
					_carrier["status"] = "paused"
					_carrier["idle_days"] = int(_carrier.get("idle_days", 0)) + 1
					_modes["pause"] = int(_modes.get("pause", 0)) + 1
				continue

		var _held_total: int = _get_total_actor_stock(_carrier)
		var _safety: int = int(_carrier.get("safety_cash", C.CARRIER_SAFETY_CASH))
		if _held_total >= 2 and int(_carrier["cash"]) < _safety:
			_carrier["status"] = "liquidating"
			_modes["liquidate"] = int(_modes.get("liquidate", 0)) + 1
			_push_rumor(_state, _day, "liq_%s" % _carrier_id, str(_carrier.get("loc", C.LOC_KRISTALA)),
				"%s本钱吃紧，正在%s降价清仓回笼现金。" % [
					_get_carrier_name(_carrier_id),
					_get_loc_name(str(_carrier.get("loc", C.LOC_KRISTALA)))
				])
			continue

		if _held_total > 0:
			var _carry_uid: String = _pick_largest_stock_uid(_state, _carrier_id)
			if _carry_uid == "":
				continue
			var _carry_qty: int = EconomyStage2MarketUtils.get_sellable_stock(_state, _carrier_id, _carry_uid)
			var _cur_loc: String = str(_carrier.get("loc", C.LOC_KRISTALA))
			# 单程到站会改变整个商号的位置。未登记的余货不能随车越过关卡。
			if _carry_qty != _held_total or _carry_qty > carrier_load_limit(_carrier):
				_carrier["status"] = "liquidating"
				_modes["liquidate"] = int(_modes.get("liquidate", 0)) + 1
				continue
			var _best_dest: String = _pick_best_sell_destination(_state, _carrier_id, _cur_loc, _carry_uid, _day)
			if _best_dest != "" and _best_dest != _cur_loc:
				var _te_carry: Dictionary = Stage6Utils.get_live_route_trade_effect(_state, _cur_loc, _best_dest, _carry_uid, get_node_unit_price(_state, _cur_loc, _carry_uid), _day, false)
				if not bool(_te_carry.get("blocked", false)):
					var _days: int = _get_route_days(_cur_loc, _best_dest, _state)
					var _porter_fee: int = _carry_qty * _get_porter_unit_fee(_days)
					if _carry_qty > 0 and EconomyMarketPilot1AUtils.get_actor_spendable_cash(_carrier) >= _porter_fee + _carry_qty * int(_te_carry.tariff_per_unit):
						_dispatch_transit(_state, _carrier_id, _carrier, _cur_loc, _best_dest, _carry_uid, _carry_qty, _days, _porter_fee, _day, _te_carry)
						continue

			# 旧货没有可行路线时不能搭另一笔新购订单出城。
			_carrier["status"] = "liquidating"
			_modes["liquidate"] = int(_modes.get("liquidate", 0)) + 1
			continue

		var _plan := EconomyStage2MarketUtils.evaluate_cross_region_decision(_state, _carrier_id, _carrier, _day, false)
		if _plan.action != "dispatch":
			_carrier["status"] = "paused"
			_carrier["idle_days"] = int(_carrier.get("idle_days", 0)) + 1
			_modes["pause"] = int(_modes.get("pause", 0)) + 1
			continue

		var _from_actor_id: String = str(_plan["from_actor"])
		var _from_loc: String = str(_plan["from_loc"])
		var _to_loc: String = str(_plan["to_loc"])
		var _uid: String = str(_plan["goods_uid"])
		var _buy_price: int = int(_plan["buy_price"])
		var _days: int = int(_plan["days"])
		var _unit_porter: int = _get_porter_unit_fee(_days)
		var _unit_tariff: int = maxi(int(_plan.get("tariff_per_unit", 0)), 0)
		var _unit_outlay: int = _buy_price + _unit_porter + _unit_tariff
		var _avail_qty: int = int(_plan["avail_qty"])
		var _cap: int = carrier_load_limit(_carrier)

		var _cash_now: int = EconomyMarketPilot1AUtils.get_actor_spendable_cash(_carrier)
		var _budget_full: int = maxi(_cash_now - _safety, 0)
		var _qty: int = mini(mini(_avail_qty, _cap), _budget_full / _unit_outlay)
		var _is_reduced: bool = false
		if _qty <= 0:
			var _tight_budget: int = maxi(_cash_now - 80, 0)
			_qty = mini(mini(_avail_qty, 2), _tight_budget / _unit_outlay)
			_is_reduced = _qty > 0

		if _qty <= 0:
			_carrier["status"] = "paused"
			_carrier["idle_days"] = int(_carrier.get("idle_days", 0)) + 1
			_modes["pause"] = int(_modes.get("pause", 0)) + 1
			continue

		var _seller: Dictionary = _actors[_from_actor_id]
		var _goods_cost: int = _qty * _buy_price
		var _porter_total: int = _qty * _unit_porter
		if not _transfer_cash(_carrier, _seller, _goods_cost):
			_carrier["status"] = "paused"
			_modes["pause"] = int(_modes.get("pause", 0)) + 1
			continue
		_move_stock(_seller, _carrier, _uid, _qty)
		Stage6Utils.collect_settled_market_levy(_state, _from_loc, _from_actor_id, _goods_cost, _day)
		var _route_key: String = "%s->%s:%s" % [_from_loc, _to_loc, _uid]
		var _prev_route: String = str(_carrier.get("last_route", ""))
		if _prev_route != "" and _prev_route != _route_key:
			_modes["route_switch"] = int(_modes.get("route_switch", 0)) + 1
		_carrier["last_route"] = _route_key

		if _is_reduced:
			_carrier["status"] = "tight_cash"
			_modes["reduced_dispatch"] = int(_modes.get("reduced_dispatch", 0)) + 1
		else:
			_carrier["status"] = "active"
			_modes["full_dispatch"] = int(_modes.get("full_dispatch", 0)) + 1

		_dispatch_transit(_state, _carrier_id, _carrier, _from_loc, _to_loc, _uid, _qty, _days, _porter_total, _day, _plan)


static func carrier_load_limit(carrier: Dictionary) -> int:
	return int(carrier.get("capacity", C.CARRIER_CAPACITY)) + (2 if carrier.get("draft_shift", false) else 0)


# 商号盈利扩编（实付租车费给本城居民）、亏损缩线/有序退场（绝不抹债毁货）、及新入行可解释第一笔本金
static func _update_carrier_lifecycle(_state: Dictionary, _carrier_id: String, _carrier: Dictionary, _day: int) -> bool:
	var _actors: Dictionary = _state["actors"]
	var _home_loc: String = str(C.CARRIER_HOME_CITY.get(_carrier_id, C.LOC_KRISTALA))
	var _home_hh_id: String = str(C.NODE_PRIMARY_ACTOR.get(_home_loc, C.ACTOR_KRISTALA_HH))
	var _status: String = str(_carrier.get("status", "active"))
	var _cap: int = int(_carrier.get("capacity", C.CARRIER_CAPACITY))
	var _spendable: int = EconomyMarketPilot1AUtils.get_actor_spendable_cash(_carrier)

	# 1) 已退场商号：等待本城商帮/大户有盈余资金时提供可解释的第一笔启动资金（真实转账，零印钱）
	if _status == "suspended_exit":
		var _sday: int = int(_carrier.get("suspended_day", _day))
		if _day - _sday >= 8 and _actors.has(_home_hh_id) and EconomyMarketPilot1AUtils.get_actor_spendable_cash(_actors[_home_hh_id]) >= 1100:
			if _transfer_cash(_actors[_home_hh_id], _carrier, 220):
				_carrier["status"] = "active"
				_carrier["idle_days"] = 0
				_carrier["loc"] = _home_loc
				_carrier["reentry_source"] = _home_hh_id
				_carrier["reentry_capital"] = 220
				_carrier["reentry_day"] = _day
				_push_rumor(_state, _day, "reentry_%s" % _carrier_id, _home_loc,
					"%s得%s商户出资 220 德里重整车马，恢复商路跑单。" % [_get_carrier_name(_carrier_id), _get_loc_name(_home_loc)])
				return false
		return true

	# 2) 盈利积累周转金后租加货车（容量 4→6，每次向本城户主实付 180 德里，严格守恒）
	if _spendable >= 2200 and int(_carrier.get("trips_done", 0)) >= 8 and _cap < 6 and _actors.has(_home_hh_id):
		if _transfer_cash(_carrier, _actors[_home_hh_id], 180):
			_carrier["capacity"] = _cap + 1
			_carrier["expanded_carts"] = int(_carrier.get("expanded_carts", 0)) + 1
			_push_rumor(_state, _day, "expand_%s" % _carrier_id, _home_loc,
				"%s连趟盈余，花 180 德里在%s加租了一辆货车（载量增至 %d）。" % [_get_carrier_name(_carrier_id), _get_loc_name(_home_loc), _cap + 1])

	# 3) 持续停运缩线或有序退出（必须无未清货物、无未清玩家债权，且先降多余租车）
	var _idle: int = int(_carrier.get("idle_days", 0))
	if _spendable < 120 and _idle >= 10 and _cap > C.CARRIER_CAPACITY:
		_carrier["capacity"] = _cap - 1
		_carrier["idle_days"] = 0
		_push_rumor(_state, _day, "shrink_%s" % _carrier_id, _home_loc,
			"%s周转偏紧，退租了一辆货车缩减线盘（载量降至 %d）。" % [_get_carrier_name(_carrier_id), _cap - 1])
	elif _spendable < 100 and _idle >= 16 and _get_total_actor_stock(_carrier) == 0:
		var _has_debt: bool = false
		for _ln in _state.get("player_loans", []):
			if _ln is Dictionary and str(_ln.get("carrier", "")) == _carrier_id:
				_has_debt = true
				break
		if not _has_debt:
			_carrier["status"] = "suspended_exit"
			_carrier["suspended_day"] = _day
			_carrier["exit_reason"] = "sustained_cash_drain"
			_push_rumor(_state, _day, "exit_%s" % _carrier_id, _home_loc,
				"%s清完账目与存货后暂离商路歇业，待筹足本金再议。" % _get_carrier_name(_carrier_id))
			return true
	return false


static func _dispatch_transit(
	_state: Dictionary, _carrier_id: String, _carrier: Dictionary,
	_from_loc: String, _to_loc: String, _uid: String, _qty: int,
	_days: int, _porter_fee: int, _day: int, trade: Dictionary
) -> void:
	# 两条发车路径均已按可用余额预留运费与税款，只在正式发车时扣一次。
	var tax := _qty * int(trade.get("tariff_per_unit", 0))
	if tax > 0:
		_carrier.cash -= tax
		Stage6Utils.settle_route_tariffs(_state, trade.levies, tax)
	var _actual_porter: int = mini(_porter_fee, int(_carrier["cash"]))
	var _half_load: int = _actual_porter / 2
	var _half_unload: int = _actual_porter - _half_load
	if _half_load > 0:
		var _load_hh: String = _get_city_hh_for_loc(_from_loc)
		_transfer_cash(_carrier, _state["actors"][_load_hh], _half_load)
	if _half_unload > 0:
		_carrier["cash"] = int(_carrier["cash"]) - _half_unload
		_state["escrow_cash"] = int(_state.get("escrow_cash", 0)) + _half_unload

	_move_stock_out_only(_carrier, _uid, _qty)
	# 租畜和随车帮工仅在真正发车时消耗一班，预览和停运不扣。
	_carrier.erase("draft_shift")
	var wear := C.CART_WEAR_PER_TRIP
	if _carrier.erase("crew_shift"):
		wear = maxi(wear - 2, 0)
	_carrier["cart_wear"] = mini(int(_carrier.get("cart_wear", 0)) + wear, 100)
	_carrier["trips_done"] = int(_carrier.get("trips_done", 0)) + 1
	_carrier["idle_days"] = 0

	var _seq: int = int(_state.get("next_seq", 1))
	_state["next_seq"] = _seq + 1
	_state["in_transit"].append({
		"id": "tr_%d" % _seq,
		"actor": _carrier_id,
		"from": _from_loc,
		"to": _to_loc,
		"goods_uid": _uid,
		"qty": _qty,
		"porter_escrow": _half_unload,
		"depart_day": _day,
		"arrive_day": _day + _days,
	})


# ------------------------------------------------------------------ Step 6: 自然机会（全大陆）与传闻

static func _step6_update_offers_and_rumors(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]

	# 机会 A：克里斯塔拉大车场缺布缺蜡停修 + 蓝旗吃紧 → 具名“阿岚修篷分单”（2 亚麻布 + 1 蜡块）
	var _depot: Dictionary = _actors[C.ACTOR_KRISTALA_DEPOT]
	var _blue: Dictionary = _actors[C.ACTOR_BLUE_BANNER]
	var _depot_short: bool = int(_depot.get("backlog", 0)) >= 2 and _get_stock(_depot, C.GOODS_LINEN) < 2
	var _blue_stressed: bool = str(_blue.get("status", "")) in ["tight_cash", "repairing", "paused", "liquidating"]
	if _depot_short and (_blue_stressed or int(_depot.backlog) >= 4) and not _has_offer_kind_at(_state, "kristala_canopy_split", C.LOC_KRISTALA):
		var _lp: int = get_node_unit_price(_state, C.LOC_KRISTALA, C.GOODS_LINEN)
		var _wp: int = get_node_unit_price(_state, C.LOC_KRISTALA, C.GOODS_WAX)
		_append_offer(_state, {
			"id": _next_id(_state, "off"),
			"kind": "kristala_canopy_split",
			"type": "split_deal",
			"title": "大车场急收修篷料（阿岚分单）",
			"loc": C.LOC_KRISTALA,
			"buyer_actor": C.ACTOR_KRISTALA_DEPOT,
			"partner_actor": C.ACTOR_BLUE_BANNER,
			"unit_fees": {C.GOODS_LINEN: _lp + 8, C.GOODS_WAX: _wp + 8},
			"need": {C.GOODS_LINEN: 2, C.GOODS_WAX: 1},
			"total_payout": _lp * 2 + _wp + 24,
			"created_day": _day,
			"expire_day": _day + C.OFFER_TTL_DAYS,
		})
		_push_rumor(_state, _day, "depot_shortage", C.LOC_KRISTALA,
			"克里斯塔拉大车场催收修篷料，阿岚在找人凑货。到得晚，同行可能先交。")

	# 机会 B：任意商号周转卡壳/清仓/停运 → 生成 v3.1 三选一替代出路卡（折价接盘 / 转介邻城 / 垫资周转）
	for _cid: String in C.CARRIER_ACTORS:
		var _c: Dictionary = _actors[_cid]
		var _st: String = str(_c.get("status", ""))
		if not (_st in ["tight_cash", "liquidating", "paused", "repairing"]) or not carrier_available(_state, _cid):
			continue
		var _cloc: String = str(_c.get("loc", C.LOC_KRISTALA))
		if _has_offer_kind_at(_state, "carrier_crunch_%s" % _cid, _cloc):
			continue
		var _stuck_uid: String = _pick_largest_stock_uid(_state, _cid)
		var _stuck_qty: int = mini(EconomyStage2MarketUtils.get_sellable_stock(_state, _cid, _stuck_uid), 2) if _stuck_uid != "" else 0
		var _buyout_price: int = 0
		if _stuck_qty > 0:
			var _ref_p: int = int(C.REF_PRICE.get(_stuck_uid, 100))
			_buyout_price = maxi(int(_ref_p * _stuck_qty * C.BUYOUT_DISCOUNT_PCT / 100), 1)
		_append_offer(_state, {
			"id": _next_id(_state, "off"),
			"kind": "carrier_crunch_%s" % _cid,
			"type": "carrier_crunch",
			"title": "%s在%s周转吃紧" % [_get_carrier_name(_cid), _get_loc_name(_cloc)],
			"loc": _cloc,
			"carrier_actor": _cid,
			"stuck_uid": _stuck_uid,
			"stuck_qty": _stuck_qty,
			"buyout_cost": _buyout_price,
			"advance_cost": C.PLAYER_ADVANCE_AMOUNT,
			"created_day": _day,
			"expire_day": _day + C.OFFER_TTL_DAYS,
		})

	# 机会 C：光村 / 任意产区大城压库 → 真实清仓甩卖窗口（有真库存可买）
	var _lv: Dictionary = _actors[C.ACTOR_LIGHT_VILLAGE]
	var _lv_bp: int = int(_nodes[C.LOC_LIGHT_VILLAGE]["price_bp"][C.GOODS_LINEN])
	if _get_stock(_lv, C.GOODS_LINEN) >= 9 and _lv_bp <= 9000 \
			and not _has_offer_kind_at(_state, "light_village_clearance", C.LOC_LIGHT_VILLAGE):
		var _cqty: int = mini(_get_stock(_lv, C.GOODS_LINEN) - 4, 3)
		var _up: int = maxi(int(get_node_unit_price(_state, C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN) * 90 / 100), 1)
		_append_offer(_state, {
			"id": _next_id(_state, "off"),
			"kind": "light_village_clearance",
			"type": "clearance",
			"title": "光村织户压库甩卖",
			"loc": C.LOC_LIGHT_VILLAGE,
			"seller_actor": C.ACTOR_LIGHT_VILLAGE,
			"goods_uid": C.GOODS_LINEN,
			"qty": _cqty,
			"total_cost": _up * _cqty,
			"created_day": _day,
			"expire_day": _day + C.OFFER_TTL_DAYS,
		})
		_push_rumor(_state, _day, "lv_glut", C.LOC_KRISTALA,
			"光村织布积了不少货，这两天出厂价压得比往常低。")

	# 机会 D：全大陆 8 座大城自然涌现本地急缺收购 / 盈余甩卖（按日轮检，保证城城有活路）
	var _city_check: String = C.CITY_LOCATIONS[_day % C.CITY_LOCATIONS.size()]
	var _chh_id: String = C.NODE_PRIMARY_ACTOR[_city_check]
	var _chh: Dictionary = _actors[_chh_id]
	var _cnode: Dictionary = _nodes[_city_check]
	var _hot: Dictionary = _find_strongest_price_signal(_state, _city_check)
	if not _hot.is_empty():
		var _huid: String = str(_hot["uid"])
		var _hbp: int = int(_hot["bp"])
		var _cname: String = _get_loc_name(_city_check)
		var _gname: String = str(C.GOODS_LABEL.get(_huid, _huid))
		var _need_qty: int = 2
		var _unit_bid: int = get_node_unit_price(_state, _city_check, _huid) + 10
		var _can_pay := EconomyMarketPilot1AUtils.get_actor_spendable_cash(_chh) >= maxi(360, _need_qty * _unit_bid)
		if _hbp >= 11100 and _can_pay and not _has_offer_kind_at(_state, "city_short_%s_%s" % [_city_check, _huid], _city_check):
			_append_offer(_state, {
				"id": _next_id(_state, "off"),
				"kind": "city_short_%s_%s" % [_city_check, _huid],
				"type": "split_deal",
				"title": "%s急收%s" % [_cname, _gname],
				"loc": _city_check,
				"buyer_actor": _chh_id,
				"need": {_huid: _need_qty},
				"total_payout": _unit_bid * _need_qty,
				"created_day": _day,
				"expire_day": _day + C.OFFER_TTL_DAYS,
			})
			_push_rumor(_state, _day, "high_%s_%s" % [_city_check, _huid], _city_check,
				"%s这几天%s吃紧，市面卖价比平时俏不少。" % [_cname, _gname])
		elif _hbp <= 9100 and _get_stock(_chh, _huid) >= 7 and not _has_offer_kind_at(_state, "city_clear_%s_%s" % [_city_check, _huid], _city_check):
			var _sell_qty: int = mini(_get_stock(_chh, _huid) - 4, 3)
			var _unit_ask: int = maxi(int(get_node_unit_price(_state, _city_check, _huid) * 90 / 100), 1)
			_append_offer(_state, {
				"id": _next_id(_state, "off"),
				"kind": "city_clear_%s_%s" % [_city_check, _huid],
				"type": "clearance",
				"title": "%s%s积压甩卖" % [_cname, _gname],
				"loc": _city_check,
				"seller_actor": _chh_id,
				"goods_uid": _huid,
				"qty": _sell_qty,
				"total_cost": _unit_ask * _sell_qty,
				"created_day": _day,
				"expire_day": _day + C.OFFER_TTL_DAYS,
			})
			_push_rumor(_state, _day, "low_%s_%s" % [_city_check, _huid], _city_check,
				"%s的%s货头宽裕，铺子里价钱松动了不少。" % [_cname, _gname])


# ------------------------------------------------------------------ Phase 2: 玩家市集查询与原子交易（含三选一替代收益）

static func is_market_board_location(_location_code: String) -> bool:
	return _location_code == EconomyLocalDirectTradeUtils.LOC_SKAR or resolve_node_code(_location_code) != ""


# 返回该地「本地市集」面板展示所需全部白话数据
static func get_city_market_snapshot(_location_code: String) -> Dictionary:
	if _location_code == EconomyLocalDirectTradeUtils.LOC_SKAR:
		return {"node_name":"斯卡", "shortage_text":"岛内交易", "surplus_text":"独立货栈", "buying_power_text":"跨海商路未开", "offers":[]}

	var _node_code: String = resolve_node_code(_location_code)
	if _node_code == "":
		return {}
	var _state: Dictionary = get_state()
	var _node: Dictionary = _state["nodes"][_node_code]
	var _actors: Dictionary = _state["actors"]
	var _bp_map: Dictionary = _node["price_bp"]

	var _top_high_uid: String = ""
	var _top_high_bp: int = C.BP_ONE
	var _top_low_uid: String = ""
	var _top_low_bp: int = C.BP_ONE
	for _uid: String in C.CORE_GOODS:
		var _bp: int = int(_bp_map.get(_uid, C.BP_ONE))
		if _bp > _top_high_bp:
			_top_high_bp = _bp
			_top_high_uid = _uid
		if _bp < _top_low_bp:
			_top_low_bp = _bp
			_top_low_uid = _uid

	var _shortage_text: String = "暂无紧缺"
	if _top_high_uid != "" and _top_high_bp >= 10500:
		_shortage_text = "%s偏紧（涨 %d%%）" % [str(C.GOODS_LABEL[_top_high_uid]), int(round(float(_top_high_bp - C.BP_ONE) / 100.0))]
	var _surplus_text: String = "供需平稳"
	if _top_low_uid != "" and _top_low_bp <= 9500:
		_surplus_text = "%s宽裕（跌 %d%%）" % [str(C.GOODS_LABEL[_top_low_uid]), int(round(float(C.BP_ONE - _top_low_bp) / 100.0))]

	var _cash: int = _get_location_consumer_cash(_state, _node_code)
	var _power_text: String = "市民手头宽裕" if _cash >= 1300 else ("市民手头偏紧" if _cash < 550 else "市民花销平稳")

	var _goods_rows: Array = []
	for _uid_r: String in C.CORE_GOODS:
		_goods_rows.append(EconomyStage2MarketUtils.get_node_goods_ledger(_state, _node_code, _uid_r))
	var _snap: Dictionary = {
		"node_code": _node_code,
		"node_name": _get_loc_name(_node_code),
		"shortage_text": _shortage_text,
		"surplus_text": _surplus_text,
		"buying_power_text": _power_text,
		"offers": get_offers_for_location(_location_code),
		"rumor": get_top_rumor_for_location(_location_code),
		"goods_rows": _goods_rows,
		"quote_day": int(_state.get("last_sim_day", 0)),
	}
	if _node_code == C.LOC_LIGHT_VILLAGE:
		_snap["pilot_1a"] = EconomyMarketPilot1AUtils.get_light_village_market_summary(_state)
	return _snap


static func get_offers_for_location(_location_code: String) -> Array:
	var _node_code: String = resolve_node_code(_location_code)
	if _node_code == "":
		return []
	var _state: Dictionary = get_state()
	var _today: int = int(WSData.get_system_counter())
	var _res: Array = []
	for _o in _state.get("offers", []):
		if not (_o is Dictionary):
			continue
		if bool(_o.get("done", false)) or int(_o.get("expire_day", 0)) <= _today:
			continue
		if str(_o.get("loc", "")) == _node_code:
			if _o.get("type") == "carrier_crunch" and not _carrier_offer_here(_state, _o):
				continue
			if not _offer_counterparty_present(_state, _o):
				continue
			if _o.get("type") == "clearance" and EconomyStage2MarketUtils.get_sellable_stock(
				_state, str(_o.get("seller_actor", "")), str(_o.get("goods_uid", ""))
			) < maxi(1, int(_o.get("qty", 1))):
				continue
			var card: Dictionary = _o.duplicate(true)
			if _can_share(card):
				var terms := _local_trade_terms(_state, card, _today)
				if not terms.is_empty():
					card["joint"] = terms
					_res.push_front(card)
					continue
			_res.append(card)
	return _res


# 只开放尚未承诺给玩家的收购。转介单、旧式单据维持原来的交割条件。
static func _can_share(offer: Dictionary) -> bool:
	var kind := str(offer.get("kind", ""))
	return offer.get("type") == "split_deal" and (kind == "kristala_canopy_split" or kind.begins_with("city_short_"))


static func _local_sellers(state: Dictionary, offer: Dictionary) -> Array:
	var sellers := []
	for id in C.CARRIER_ACTORS:
		var actor: Dictionary = state.actors[id]
		if actor.loc == offer.loc and carrier_available(state, id):
			sellers.append(id)
	if offer.buyer_actor == C.ACTOR_KRISTALA_DEPOT:
		sellers.append(C.ACTOR_KRISTALA_HH)
	return sellers


static func _available_for_order(state: Dictionary, id: String, uid: String) -> int:
	var keep := 1 if id == C.ACTOR_KRISTALA_HH else 0
	return maxi(EconomyStage2MarketUtils.get_sellable_stock(state, id, uid) - keep, 0)


# 同一张买单允许玩家独交或与当前在场的同行当面拼货。显示报价不锁货、不重复建钱包。
static func _local_trade_terms(state: Dictionary, offer: Dictionary, day: int) -> Dictionary:
	var best := {}
	var best_score := -1
	var total := int(offer.total_payout)
	if EconomyMarketPilot1AUtils.get_actor_spendable_cash(state.actors[offer.buyer_actor]) < total:
		return {}
	var candidates := _local_sellers(state, offer)
	if offer.get("partner_actor") == C.ACTOR_BLUE_BANNER and not candidates.has(C.ACTOR_BLUE_BANNER) \
			and state.actors[C.ACTOR_BLUE_BANNER].get("status") != "suspended_exit":
		candidates.append(C.ACTOR_BLUE_BANNER)
	var pref_partner: String = str(state.get("partnership", {}).get("preferred_partner", ""))
	var declined_partner: String = str(state.get("partnership", {}).get("declined_partner", ""))
	for id in candidates:
		if declined_partner != "" and id == declined_partner and candidates.size() > 1:
			continue
		var invitation := EconomyStage3IntelPeerUtils.get_next_peer_invitation(state, id, day)
		var familiar: bool = invitation.offer_type == "priority_joint_next"
		for uid: String in offer.need:
			var unit := get_node_unit_price(state, offer.loc, uid)
			var supplier: String = id
			if state.actors[id].loc != offer.loc or (id in C.CARRIER_ACTORS and not carrier_available(state, id)) or _available_for_order(state, id, uid) < 1:
				# 阿岚可以用蓝旗在总部的本金向本地工匠现购；不动路上的货，也不透支工钱。
				if id != offer.get("partner_actor") or id != C.ACTOR_BLUE_BANNER:
					continue
				supplier = C.ACTOR_KRISTALA_HH
				if _available_for_order(state, supplier, uid) < 1 or EconomyMarketPilot1AUtils.get_actor_spendable_cash(state.actors[id]) < unit:
					continue
			var share := int(offer.get("unit_fees", {}).get(uid, total / 2))
			if offer.kind == "kristala_canopy_split" and not offer.has("unit_fees"):
				share = unit + 8
			if familiar:
				share -= 4
			var choice := EconomyStage3IntelPeerUtils.evaluate_peer_cooperation_choice(1, 2, share, unit, 0, 0)
			if choice.decision != "cooperate_joint" or share >= total:
				continue
			var score := (100 if familiar else 0) + (10 if id == offer.get("partner_actor") else 0)
			if pref_partner != "" and id == pref_partner:
				score += 40
			if offer.kind == "kristala_canopy_split" and uid == C.GOODS_LINEN:
				score += 20
			if score > best_score:
				best_score = score
				best = {"actor": id, "supplier": supplier, "unit": unit, "uid": uid, "share": share, "payout": total - share,
					"name": EconomyStage3IntelPeerUtils.local_trader_name(id),
					"last_day": int(invitation.reference_event.day) if familiar else -1,
					"key": "join/%s/%s/%d/%s/%d" % [id, uid, share, supplier, unit]}
	return best


# 日结时先让凑齐整单的到货商号比较市价；若单家货不齐，且旧交留货期已过，允许在场商号与本地上家拼单成交（旁观分支）。
static func _settle_local_competition(state: Dictionary, day: int) -> void:
	for offer in state.offers:
		if not _can_share(offer) or offer.get("done", false) or int(offer.created_day) >= day:
			continue
		var buyer: Dictionary = state.actors[offer.buyer_actor]
		var total := int(offer.total_payout)
		if EconomyMarketPilot1AUtils.get_actor_spendable_cash(buyer) < total:
			continue
		var filled := false
		for id in _local_sellers(state, offer):
			var market_value := 0
			var ready := true
			for uid: String in offer.need:
				var count := int(offer.need[uid])
				if _available_for_order(state, id, uid) < count:
					ready = false
					break
				market_value += get_node_unit_price(state, offer.loc, uid) * count
			if not ready or market_value > total:
				continue
			var seller: Dictionary = state.actors[id]
			if not _transfer_cash(buyer, seller, total):
				continue
			var node: Dictionary = state.nodes[offer.loc]
			for uid: String in offer.need:
				var count := int(offer.need[uid])
				_move_stock(seller, buyer, uid, count)
				_reduce_need_after_buy(buyer, node, uid, count)
				_record_node_traded(node, uid, count)
			Stage6Utils.collect_settled_market_levy(state, offer.loc, id, total, day)
			seller["last_deal_outcome"] = {
				"day": day, "mode": "peer_solo_filled", "loc": str(offer.loc),
				"buyer": str(offer.buyer_actor), "offer_kind": str(offer.get("kind", "")), "payout": total,
			}
			offer["done"] = true
			if offer.buyer_actor == C.ACTOR_KRISTALA_DEPOT:
				StoryUtils.on_depot_delivery_by_npc(state, day, id, "", total)
			_push_rumor(state, day, "filled_" + id, offer.loc, "%s赶在收市前交了「%s」，买家已付清货款。" % [
				EconomyStage3IntelPeerUtils.local_trader_name(id), offer.title])
			filled = true
			break
		if filled:
			continue
		# 旁观分支：单家凑不齐时，允许在场商号自寻本地上家拼单（若玩家凭旧交获阿岚多等一天，到期日之前不提前自拼）
		var hold_until: int = StoryUtils.get_alan_priority_hold_until(state) if offer.get("kind") == "kristala_canopy_split" else -1
		if hold_until >= day and day < int(offer.get("expire_day", day)) - 1:
			continue
		var sellers: Array = _local_sellers(state, offer)
		if sellers.size() < 2:
			continue
		var primary_id: String = ""
		var helper_id: String = ""
		for sid in sellers:
			if sid in C.CARRIER_ACTORS and primary_id == "":
				primary_id = str(sid)
			elif helper_id == "":
				helper_id = str(sid)
		if primary_id == "" or helper_id == "":
			continue
		var plan_moves: Array = [] # [{seller_id, uid, qty, value}]
		var primary_val := 0
		var helper_val := 0
		var co_ready := true
		for uid: String in offer.need:
			var need_q: int = int(offer.need[uid])
			var p_avail: int = _available_for_order(state, primary_id, uid)
			var take_p: int = mini(p_avail, need_q)
			var rem: int = need_q - take_p
			var h_avail: int = _available_for_order(state, helper_id, uid)
			if h_avail < rem:
				co_ready = false
				break
			var up: int = get_node_unit_price(state, offer.loc, uid)
			if take_p > 0:
				plan_moves.append({"seller_id": primary_id, "uid": uid, "qty": take_p})
				primary_val += take_p * up
			if rem > 0:
				plan_moves.append({"seller_id": helper_id, "uid": uid, "qty": rem})
				helper_val += rem * up
		var combined_val: int = primary_val + helper_val
		if not co_ready or primary_val <= 0 or helper_val <= 0 or combined_val > total:
			continue
		var p_cut: int = clampi(int(round(float(total) * float(primary_val) / float(maxi(combined_val, 1)))), 1, total - 1)
		var h_cut: int = total - p_cut
		var primary_actor: Dictionary = state.actors[primary_id]
		var helper_actor: Dictionary = state.actors[helper_id]
		buyer["cash"] = int(buyer["cash"]) - total
		primary_actor["cash"] = int(primary_actor["cash"]) + p_cut
		helper_actor["cash"] = int(helper_actor["cash"]) + h_cut
		var cnode: Dictionary = state.nodes[offer.loc]
		for mv in plan_moves:
			var s_actor: Dictionary = state.actors[str(mv["seller_id"])]
			var m_uid: String = str(mv["uid"])
			var m_qty: int = int(mv["qty"])
			_move_stock(s_actor, buyer, m_uid, m_qty)
			_reduce_need_after_buy(buyer, cnode, m_uid, m_qty)
			_record_node_traded(cnode, m_uid, m_qty)
		Stage6Utils.collect_settled_market_levy(state, offer.loc, primary_id, p_cut, day)
		Stage6Utils.collect_settled_market_levy(state, offer.loc, helper_id, h_cut, day)
		primary_actor["last_deal_outcome"] = {
			"day": day, "mode": "peer_self_sourced", "loc": str(offer.loc),
			"buyer": str(offer.buyer_actor), "partner": helper_id,
			"offer_kind": str(offer.get("kind", "")), "payout": p_cut,
		}
		offer["done"] = true
		if offer.buyer_actor == C.ACTOR_KRISTALA_DEPOT:
			StoryUtils.on_depot_delivery_by_npc(state, day, primary_id, helper_id, total)
		_push_rumor(state, day, "cofilled_" + primary_id, offer.loc, "%s等不到人搭手，自己找%s凑齐交了「%s」。" % [
			EconomyStage3IntelPeerUtils.local_trader_name(primary_id),
			EconomyStage3IntelPeerUtils.local_trader_name(helper_id),
			offer.title])


# 原子成交入口：
#   - split_deal: choice_key = "deliver"（玩家交货，真从买方钱包扣钱付给玩家）
#   - clearance:  choice_key = "buy"（玩家掏钱扫货，钱进卖家钱包，货进玩家背包）
#   - carrier_crunch:
#       choice_key = "buyout"   （替代收益 1：出钱 78 折接盘商号积压真货）
#       choice_key = "redirect" （替代收益 2：转介邻城高价急单，需跑路交货）
#       choice_key = "advance"  （替代收益 3：垫资 120 德里助商号修车复工，3 天后原额奉还 + 好感 +2 声望 +1）
# 商号可能在报价到期前离场。挂牌与交割共用在场判定。
static func _offer_counterparty_present(state: Dictionary, offer: Dictionary) -> bool:
	var id: String = str(offer.get("seller_actor" if offer.get("type") == "clearance" else "buyer_actor", ""))
	if id not in C.CARRIER_ACTORS:
		return true
	var actor: Dictionary = state.get("actors", {}).get(id, {})
	return actor.get("loc") == offer.get("loc") and carrier_available(state, id)


static func execute_offer(_offer_id: String, _choice_key: String = "") -> Dictionary:
	var _state: Dictionary = get_state()
	var _today: int = int(WSData.get_system_counter())
	var _offer: Dictionary = {}
	for _o in _state.get("offers", []):
		if _o is Dictionary and str(_o.get("id", "")) == _offer_id:
			_offer = _o
			break
	if _offer.is_empty():
		return {"ok": false, "reason": "not_found", "summary": "这笔商情已经过期或被别人接走了。"}
	if bool(_offer.get("done", false)) or int(_offer.get("expire_day", 0)) <= _today:
		return {"ok": false, "reason": "expired", "summary": "这笔商情已经到期。"}

	if not _offer_counterparty_present(_state, _offer):
		return {"ok": false, "reason": "carrier_absent", "summary": "这支商队已经离开，无法在此交割。"}
	var _otype: String = str(_offer.get("type", ""))
	if _otype == "split_deal":
		if _choice_key.begins_with("join/"):
			var terms := _local_trade_terms(_state, _offer, _today) if _can_share(_offer) else {}
			if terms.is_empty() or terms.key != _choice_key:
				return {"ok": false, "reason": "changed", "summary": "同行的货或报价变了，请重新看单。"}
			return _exec_split_deal(_state, _offer, terms)
		return _exec_split_deal(_state, _offer)
	if _otype == "clearance":
		return _exec_clearance(_state, _offer)
	if _otype == "carrier_crunch":
		return _exec_carrier_crunch(_state, _offer, _choice_key, _today)
	return {"ok": false, "reason": "unknown_type", "summary": "无法处理的商情类型。"}


static func _exec_split_deal(_state: Dictionary, _offer: Dictionary, terms: Dictionary = {}) -> Dictionary:
	var _actors: Dictionary = _state["actors"]
	var _buyer_id: String = str(_offer.get("buyer_actor", ""))
	if not _actors.has(_buyer_id):
		return {"ok": false, "reason": "no_buyer", "summary": "买家已经离开。"}
	var _buyer: Dictionary = _actors[_buyer_id]
	var _need: Dictionary = _offer.get("need", {}).duplicate()
	var total := maxi(int(_offer.get("total_payout", 0)), 1)
	var _payout := total
	if not terms.is_empty():
		_need[terms.uid] -= 1
		_payout -= int(terms.share)

	# 1) 原子前检：买方现金够不够？玩家背包货够不够？
	if EconomyMarketPilot1AUtils.get_actor_spendable_cash(_buyer) < total:
		return {"ok": false, "reason": "buyer_cash", "summary": "对方眼下现金不够，暂时吃不下这批货。"}
	for _uid: String in _need.keys():
		var _req: int = int(_need[_uid])
		if _req > 0 and _count_bag_goods(_uid) < _req:
			return {"ok": false, "reason": "no_goods", "summary": "背包里的%s数量不够。" % str(C.GOODS_LABEL.get(_uid, _uid))}

	# 2) 原子提交：扣背包 → 扣买方真钱 → 付玩家真钱 → 货入买方真实库存
	for _uid: String in _need.keys():
		var _req: int = int(_need[_uid])
		if _req > 0:
			if not _remove_goods_from_bag(_uid, _req):
				return {"ok": false, "reason": "bag_fail", "summary": "扣减背包货物失败。"}
	for _uid: String in _need.keys():
		var _req: int = int(_need[_uid])
		if _req > 0:
			_add_stock(_buyer, _uid, _req)
			var _ps: Dictionary = _state["stats"]["player_net_sold"]
			_ps[_uid] = int(_ps.get(_uid, 0)) + _req
			_reduce_need_after_buy(_buyer, _state["nodes"][str(_offer["loc"])], _uid, _req)

	var _today_i: int = int(WSData.get_system_counter())
	var message := "交货成功，实收 %d 德里，%s关系 +1。" % [_payout, _get_loc_name(str(_offer["loc"]))]
	if not terms.is_empty():
		var seller: Dictionary = _state.actors[terms.actor]
		var supplier: Dictionary = _state.actors[terms.supplier]
		if terms.supplier != terms.actor:
			_transfer_cash(seller, supplier, terms.unit)
		_move_stock(supplier, _buyer, terms.uid, 1)
		_reduce_need_after_buy(_buyer, _state.nodes[_offer.loc], terms.uid, 1)
		seller.cash += int(terms.share)
		EconomyStage3IntelPeerUtils.remember_local_delivery(seller, _today_i, terms.uid)
		seller["last_deal_outcome"] = {
			"day": _today_i, "mode": "joint_delivery", "loc": str(_offer.loc),
			"buyer": _buyer_id, "offer_kind": str(_offer.get("kind", "")),
			"uid": str(terms.uid), "share": int(terms.share), "wax_followup": "none",
		}
		message = "合交成功，你得 %d 德里，%s分得 %d。下次合交对方让利 4 德里。" % [_payout, terms.name, terms.share]
		# 分单后释放货位且实收货款：若蓝旗用自家柜上布完成合交、确有余钱且需要蜡块（无更便宜本地现货），顺势给出真金收蜡报价
		if str(terms.actor) == C.ACTOR_BLUE_BANNER and str(terms.supplier) == C.ACTOR_BLUE_BANNER and str(terms.uid) == C.GOODS_LINEN:
			var _local_wax_price := get_node_unit_price(_state, str(_offer.loc), C.GOODS_WAX)
			var _wax_bid := _local_wax_price + 8
			var _has_local_cheap_wax: bool = EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_KRISTALA_HH, C.GOODS_WAX) >= 3 \
				and _local_wax_price < _wax_bid
			if _get_stock(seller, C.GOODS_WAX) > 0:
				seller["last_deal_outcome"]["wax_followup"] = "skipped_has_wax"
			elif _has_local_cheap_wax:
				seller["last_deal_outcome"]["wax_followup"] = "skipped_cheaper_local"
			elif EconomyMarketPilot1AUtils.get_actor_spendable_cash(seller) < _wax_bid + 60:
				seller["last_deal_outcome"]["wax_followup"] = "skipped_low_cash"
			elif not _has_offer_kind_at(_state, "alan_post_split_wax", str(_offer.loc)):
				_append_offer(_state, {
					"id": _next_id(_state, "off"),
					"kind": "alan_post_split_wax",
					"type": "split_deal",
					"title": "蓝旗柜上腾空 · 急收蜡块",
					"loc": str(_offer.loc),
					"buyer_actor": C.ACTOR_BLUE_BANNER,
					"need": {C.GOODS_WAX: 1},
					"total_payout": _wax_bid,
					"created_day": _today_i,
					"expire_day": _today_i + 2,
				})
				seller["last_deal_outcome"]["wax_followup"] = "offered"
				message += " 蓝旗腾出货位，正出 %d 德里收一块蜡。" % _wax_bid
	else:
		# 全卖路径：记录同行失去本次买家；若蓝旗手里仍压着余布，次日/当前允许按实价挂出余布供玩家或同行接手
		var _pid_solo: String = str(_offer.get("partner_actor", ""))
		if _pid_solo != "" and _actors.has(_pid_solo):
			var _pa: Dictionary = _actors[_pid_solo]
			var _left_linen: int = EconomyStage2MarketUtils.get_sellable_stock(_state, _pid_solo, C.GOODS_LINEN)
			_pa["last_deal_outcome"] = {
				"day": _today_i, "mode": "player_solo", "loc": str(_offer.loc),
				"buyer": _buyer_id, "offer_kind": str(_offer.get("kind", "")), "leftover_linen": _left_linen,
			}
			if _pid_solo == C.ACTOR_BLUE_BANNER and _left_linen >= 1 and str(_pa.get("loc", "")) == str(_offer.loc) \
					and carrier_available(_state, _pid_solo) and not _has_offer_kind_at(_state, "alan_leftover_linen", str(_offer.loc)):
				var _spot_linen: int = get_node_unit_price(_state, str(_offer.loc), C.GOODS_LINEN)
				_append_offer(_state, {
					"id": _next_id(_state, "off"),
					"kind": "alan_leftover_linen",
					"type": "clearance",
					"title": "蓝旗柜上余布现售",
					"loc": str(_offer.loc),
					"seller_actor": C.ACTOR_BLUE_BANNER,
					"goods_uid": C.GOODS_LINEN,
					"qty": 1,
					"total_cost": _spot_linen,
					"created_day": _today_i,
					"expire_day": _today_i + 2,
				})
		if str(_offer.get("kind", "")) == "alan_post_split_wax" and _buyer_id == C.ACTOR_BLUE_BANNER:
			var _prev_out = _buyer.get("last_deal_outcome")
			if _prev_out is Dictionary:
				_prev_out["wax_bought_from_player"] = true
				_prev_out["wax_paid"] = _payout
	var units_delivered := 0
	for uid: String in _offer.need:
		var qty := int(_offer.need[uid])
		_record_node_traded(_state.nodes[_offer.loc], uid, qty)
		units_delivered += qty
	Mint.restore_credit_via_fulfillment(_state, Mint.city_for(_offer.loc), units_delivered)
	_buyer["cash"] = int(_buyer["cash"]) - total
	_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) - _payout
	WSData.update_money(_payout, true)
	EconomyUtils.record_income(_payout, EconomyConstants.CATEGORY_OTHER_INCOME)
	LocationUtils.plus_player_relation_value(str(_offer["loc"]), 1.0)
	_offer["done"] = true
	_state["stats"]["player_deals"] = int(_state["stats"].get("player_deals", 0)) + 1
	if _buyer_id == C.ACTOR_KRISTALA_DEPOT:
		StoryUtils.on_depot_delivery(_state, _today_i, not terms.is_empty(), str(terms.get("name", "")), _payout, int(terms.get("share", 0)))
	return {"ok": true, "payout": _payout, "summary": message}


static func _exec_clearance(_state: Dictionary, _offer: Dictionary) -> Dictionary:
	var _actors: Dictionary = _state["actors"]
	var _seller_id: String = str(_offer.get("seller_actor", ""))
	if not _actors.has(_seller_id):
		return {"ok": false, "reason": "no_seller", "summary": "卖家已收摊。"}
	var _seller: Dictionary = _actors[_seller_id]
	var _uid: String = str(_offer.get("goods_uid", ""))
	var _qty: int = maxi(int(_offer.get("qty", 0)), 0)
	var _cost: int = maxi(int(_offer.get("total_cost", 0)), 1)

	if _qty <= 0 or EconomyStage2MarketUtils.get_sellable_stock(_state, _seller_id, _uid) < _qty:
		return {"ok": false, "reason": "no_stock", "summary": "卖家这批清仓货已经被抢空了。"}
	if WSData.get_player_money() < _cost:
		return {"ok": false, "reason": "no_money", "summary": "现金不足，需要 %d 德里。" % _cost}
	if not WSData.update_money(-_cost, true):
		return {"ok": false, "reason": "money_fail", "summary": "扣款失败。"}

	EconomyUtils.record_spend(_cost, EconomyConstants.CATEGORY_OTHER_SPEND)
	_seller["cash"] = int(_seller["cash"]) + _cost
	_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _cost
	_move_stock_out_only(_seller, _uid, _qty)
	Stage6Utils.collect_settled_market_levy(_state, _offer.loc, _seller_id, _cost, int(WSData.get_system_counter()))
	var _ps: Dictionary = _state["stats"]["player_net_sold"]
	_ps[_uid] = int(_ps.get(_uid, 0)) - _qty
	_add_goods_to_bag(_uid, _qty)
	_offer["done"] = true
	_state["stats"]["player_deals"] = int(_state["stats"].get("player_deals", 0)) + 1
	if _seller_id == C.ACTOR_LIGHT_VILLAGE and _uid == C.GOODS_LINEN:
		StoryUtils.on_light_village_linen_sold(_state, int(WSData.get_system_counter()), "player", _qty, _cost)
	return {"ok": true, "cost": _cost, "summary": "花 %d 德里扫下 %d 件%s入包，可去高价城脱手。" % [_cost, _qty, str(C.GOODS_LABEL.get(_uid, _uid))]}


# 只读盘点：按当日当地真正愿意买且付得起的买家核算余货可变现额，并另列卖不掉的存货与各方钱货/空位/欠款/目的地
static func get_second_deal_valuation_snapshot(_state: Dictionary, _player_loc: String = C.LOC_KRISTALA) -> Dictionary:
	var _loc: String = resolve_node_code(_player_loc)
	if _loc == "":
		_loc = C.LOC_KRISTALA
	var _actors: Dictionary = _state.get("actors", {})
	var _cash_now: int = WSData.get_player_money()
	var _liquidatable_value: int = 0
	var _bag_detail: Dictionary = {}
	var _unsellable: Dictionary = {}
	for _uid: String in C.CORE_GOODS:
		var _bag_q: int = _count_bag_goods(_uid)
		if _bag_q <= 0:
			continue
		var _bid: Dictionary = wholesale_bid(_state, _loc, _uid)
		var _bid_p: int = int(_bid.get("price", 0))
		var _can_sell: int = 0
		if _bid_p > 0:
			for _bid_actor in _get_local_buyers_for(_loc, _uid):
				var _ba: Dictionary = _actors.get(str(_bid_actor), {})
				if _ba.is_empty():
					continue
				_can_sell += _compute_buyer_willing_qty(_state, str(_bid_actor), _ba, _loc, _uid, _bid_p, _bag_q - _can_sell)
				if _can_sell >= _bag_q:
					break
		var _val: int = _can_sell * _bid_p
		_liquidatable_value += _val
		var _left: int = maxi(_bag_q - _can_sell, 0)
		_bag_detail[_uid] = {"qty": _bag_q, "liquidatable_qty": _can_sell, "unit_bid": _bid_p, "liquidatable_value": _val, "unsellable_qty": _left}
		if _left > 0:
			_unsellable[_uid] = _left

	var _ledger: Dictionary = {}
	for _aid: String in [C.ACTOR_LIGHT_VILLAGE, C.ACTOR_WING_VILLAGE, C.ACTOR_BLUE_BANNER, C.ACTOR_KRISTALA_DEPOT, C.ACTOR_KRISTALA_HH]:
		if not _actors.has(_aid):
			continue
		var _a: Dictionary = _actors[_aid]
		var _st: Dictionary = _a.get("stock", {})
		var _cap: int = int(_a.get("capacity", 0))
		var _used: int = _get_total_actor_stock(_a)
		_ledger[_aid] = {
			"loc": str(_a.get("loc", "")),
			"cash": int(_a.get("cash", 0)),
			"linen": int(_st.get(C.GOODS_LINEN, 0)),
			"wax": int(_st.get(C.GOODS_WAX, 0)),
			"bread": int(_st.get(C.GOODS_BREAD, 0)),
			"timber": int(_st.get(C.GOODS_TIMBER, 0)),
			"free_slots": maxi(_cap - _used, 0) if _cap > 0 else 0,
			"status": str(_a.get("status", "")),
			"last_route": str(_a.get("last_route", "")),
			"trips_done": int(_a.get("trips_done", 0)),
		}
	var _t2_flags: Dictionary = EconomyTrade2Utils._get_state().get("flags", {}) if WSData.economy_data is Dictionary else {}
	var _loans: Array = _state.get("player_loans", [])
	var _partners_avail: Array = []
	for _cid: String in C.CARRIER_ACTORS:
		if carrier_available(_state, _cid):
			_partners_avail.append(_cid)
	return {
		"day": int(_state.get("last_sim_day", 0)),
		"loc": _loc,
		"player_cash": _cash_now,
		"liquidatable_bag_value": _liquidatable_value,
		"net_worth_liquid": _cash_now + _liquidatable_value,
		"bag_detail": _bag_detail,
		"unsellable_bag_goods": _unsellable,
		"road_loan_60_open": _t2_flags.has("lent_merchant_60"),
		"active_player_loans": _loans.size(),
		"available_partners": _partners_avail,
		"open_offers_here": get_offers_for_location(_loc).size(),
		"actors": _ledger,
	}


static func _carrier_offer_here(state: Dictionary, offer: Dictionary) -> bool:
	var id := str(offer.get("carrier_actor", ""))
	return id in C.CARRIER_ACTORS and state.actors.get(id, {}).get("loc") == offer.get("loc") and carrier_available(state, id)


static func _exec_carrier_crunch(_state: Dictionary, _offer: Dictionary, _choice: String, _today: int) -> Dictionary:
	var _actors: Dictionary = _state["actors"]
	var _cid: String = str(_offer.get("carrier_actor", ""))
	if not _carrier_offer_here(_state, _offer):
		return {"ok": false, "reason": "no_carrier", "summary": "商号已离开。"}
	var _carrier: Dictionary = _actors[_cid]
	var _loc: String = str(_offer.get("loc", C.LOC_KRISTALA))

	if _choice == "buyout":
		var _uid: String = str(_offer.get("stuck_uid", ""))
		var _qty: int = int(_offer.get("stuck_qty", 0))
		var _cost: int = maxi(int(_offer.get("buyout_cost", 0)), 1)
		if _uid == "" or _qty <= 0 or EconomyStage2MarketUtils.get_sellable_stock(_state, _cid, _uid) < _qty:
			return {"ok": false, "reason": "no_stuck_stock", "summary": "对方车上已无压舱余货可接盘。"}
		if WSData.get_player_money() < _cost:
			return {"ok": false, "reason": "no_money", "summary": "折价接盘需要 %d 德里。" % _cost}
		if not WSData.update_money(-_cost, true):
			return {"ok": false, "reason": "money_fail", "summary": "扣款失败。"}
		EconomyUtils.record_spend(_cost, EconomyConstants.CATEGORY_OTHER_SPEND)
		_carrier["cash"] = int(_carrier["cash"]) + _cost
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _cost
		_move_stock_out_only(_carrier, _uid, _qty)
		var _ps: Dictionary = _state["stats"]["player_net_sold"]
		_ps[_uid] = int(_ps.get(_uid, 0)) - _qty
		_add_goods_to_bag(_uid, _qty)
		_offer["done"] = true
		_state["stats"]["player_deals"] = int(_state["stats"].get("player_deals", 0)) + 1
		return {"ok": true, "summary": "花 %d 德里 78 折接下 %d 件%s，顺手救活了%s现金流。" % [_cost, _qty, str(C.GOODS_LABEL.get(_uid, _uid)), _get_carrier_name(_cid)]}

	if _choice == "redirect":
		# 替代收益 2：转介邻城真实买家（不印钱，改签为邻城高价交货单，玩家需亲自跑路交货）
		var _neighbors: Array = C.CITY_NEIGHBORS.get(_loc, [])
		var _best_city: String = ""
		var _best_uid: String = C.GOODS_LINEN
		var _best_bp: int = 0
		for _n in _neighbors:
			var _nc: String = str(_n)
			if not (_nc in C.CITY_LOCATIONS):
				continue
			for _uid: String in C.CORE_GOODS:
				var _bp: int = int(_state["nodes"][_nc]["price_bp"].get(_uid, C.BP_ONE))
				if _bp > _best_bp and int(_actors[C.NODE_PRIMARY_ACTOR[_nc]]["cash"]) >= 340:
					_best_bp = _bp
					_best_city = _nc
					_best_uid = _uid
		if _best_city == "":
			return {"ok": false, "reason": "no_neighbor_buyer", "summary": "附近邻城暂时没有合适的急单买家。"}
		var _unit_bid: int = get_node_unit_price(_state, _best_city, _best_uid) + 14
		var _new_offer: Dictionary = {
			"id": _next_id(_state, "off"),
			"kind": "redirect_%s_%s" % [_best_city, _best_uid],
			"type": "split_deal",
			"title": "转介急单：%s收%s" % [_get_loc_name(_best_city), str(C.GOODS_LABEL.get(_best_uid, _best_uid))],
			"loc": _best_city,
			"buyer_actor": C.NODE_PRIMARY_ACTOR[_best_city],
			"need": {_best_uid: 2},
			"total_payout": _unit_bid * 2,
			"created_day": _today,
			"expire_day": _today + C.OFFER_TTL_DAYS + 2,
		}
		_append_offer(_state, _new_offer)
		_offer["done"] = true
		_state["stats"]["player_deals"] = int(_state["stats"].get("player_deals", 0)) + 1
		return {
			"ok": true,
			"redirect_offer_id": str(_new_offer["id"]),
			"redirect_city": _best_city,
			"summary": "已转介给%s急收 2 件%s（总价 %d 德里），带货过去即可结算。" % [
				_get_loc_name(_best_city), str(C.GOODS_LABEL.get(_best_uid, _best_uid)), int(_new_offer["total_payout"])
			],
		}

	if _choice == "advance":
		# 替代收益 3：垫资 120 德里助商号修车周转（真实扣钱进商号钱包，3 天后原额奉还 + 好感 +2 声望 +1）
		var _amt: int = maxi(int(_offer.get("advance_cost", C.PLAYER_ADVANCE_AMOUNT)), 1)
		if WSData.get_player_money() < _amt:
			return {"ok": false, "reason": "no_money", "summary": "垫资周转需要 %d 德里现金。" % _amt}
		if not WSData.update_money(-_amt, true):
			return {"ok": false, "reason": "money_fail", "summary": "扣款失败。"}
		EconomyUtils.record_spend(_amt, EconomyConstants.CATEGORY_OTHER_SPEND)
		_carrier["cash"] = int(_carrier["cash"]) + _amt
		_carrier["cart_wear"] = maxi(int(_carrier.get("cart_wear", 0)) - 25, 0)
		_carrier["status"] = "active"
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _amt
		if not (_state.get("player_loans") is Array):
			_state["player_loans"] = []
		_state["player_loans"].append({
			"carrier": _cid,
			"loc": _loc,
			"amount": _amt,
			"due_day": _today + C.PLAYER_ADVANCE_REPAY_DAYS,
		})
		LocationUtils.plus_player_relation_value(_loc, 2.0)
		WSData.plus_player_reputation_value(1.0)
		_offer["done"] = true
		_state["stats"]["player_deals"] = int(_state["stats"].get("player_deals", 0)) + 1
		return {"ok": true, "summary": "垫出 %d 德里帮%s周转，%s关系 +2、声望 +1，3 天后原额奉还。" % [_amt, _get_carrier_name(_cid), _get_loc_name(_loc)]}

	return {"ok": false, "reason": "bad_choice", "summary": "请选择具体处理方式。"}


# ------------------------------------------------------------------ Phase 3: 杂货铺 / 货架 / 商队 / 货铺 / M11 双向桥接

# 1) 玩家在任意城市杂货铺买卖核心商品后，同步回流后台真实库存与价格压力（严守货物守恒）
static func on_player_grocery_trade(_location_code: String, _sold_map: Dictionary, _bought_map: Dictionary) -> void:
	if not has_active_state():
		return
	var _node_code: String = resolve_node_code(_location_code)
	if _node_code == "":
		return
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _primary_id: String = str(C.NODE_PRIMARY_ACTOR.get(_node_code, ""))
	if _primary_id == "" or not _state["actors"].has(_primary_id):
		return
	var _actor: Dictionary = _state["actors"][_primary_id]
	var _node: Dictionary = _state["nodes"][_node_code]
	var _today: int = int(_state.get("last_sim_day", 0))
	EconomyStage2MarketUtils.apply_player_grocery_trade_damped(
		_state, _node_code, _actor, _node, _sold_map, _bought_map, _today
	)


# 2) 原版货架 10 天均值回归防套利调节：后台真实缺货时压低期望补货数，后台过剩时提高货架量
static func adjust_expected_grocery_shelf(_location_code: String, _expect_goods_list: Array) -> void:
	if not has_active_state():
		return
	var _node_code: String = resolve_node_code(_location_code)
	if _node_code == "":
		return
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _bp_map: Dictionary = _state["nodes"][_node_code]["price_bp"]
	var _base_ratio: float = 1.0
	for _entry in _expect_goods_list:
		if not (_entry is Dictionary):
			continue
		var _item = _entry.get("item")
		if not (_item is Dictionary):
			continue
		var _uid: String = str(_item.get("uid", ""))
		if not (_uid in C.CORE_GOODS):
			continue
		var _bp: int = int(_bp_map.get(_uid, C.BP_ONE))
		var _struct: int = _get_structural_base_bp(_node_code, _uid)
		# 后台价越贵（缺货）→ 货架期望数量越少；后台价越低（过剩）→ 货架数量越多
		_base_ratio = clampf(float(_struct) / float(maxi(_bp, 1)), C.SHELF_MULT_MIN, C.SHELF_MULT_MAX)
		var _orig_cnt: int = maxi(int(_entry.get("count", 0)), 0)
		if _orig_cnt > 0:
			_entry["count"] = maxi(1, int(round(float(_orig_cnt) * _base_ratio)))


# 3) 大地图真实商队/村民抵达城市：试点村民队/1B商队按唯一ID真实交割，普通车队只匹配非试点后台货批
static func on_world_convoy_arrival(_location_code: String, _team_json: Dictionary = {}) -> void:
	if not has_active_state():
		return
	# 先排除任命英雄分队，绝不把英雄分队当普通村民/商队结算
	if str(_team_json.get("appointed_leader_uid", "")) != "":
		return
	if _team_json.has("market_sightings") or _team_json.has("origin_location_code"):
		var sightings := DialogueCustomUtils.observe_market(_location_code)
		if not (_team_json.get("market_sightings") is Dictionary):
			_team_json["market_sightings"] = {}
		_team_json.market_sightings.merge(sightings, true)
	# 经营支柱 第一阶段 1A：光村试点村民队
	if EconomyMarketPilot1AUtils.is_pilot_team_json(_team_json):
		var _state_p: Dictionary = WSData.economy_data[C.DATA_KEY]
		_state_p["stats"]["world_convoy_arrivals"] = int(_state_p["stats"].get("world_convoy_arrivals", 0)) + 1
		EconomyMarketPilot1AUtils.on_team_arrive_location(_location_code, _team_json)
		EconomyStage4MercenaryUtils.on_world_convoy_arrival(_state_p, _location_code, _team_json)
		return
	# 经营支柱 第一阶段 1B：物理商队（独立盈亏改线）与分批试点村
	if EconomyMarketPilot1BUtils.is_1b_caravan_team_json(_team_json):
		var _state_c: Dictionary = WSData.economy_data[C.DATA_KEY]
		_state_c["stats"]["world_convoy_arrivals"] = int(_state_c["stats"].get("world_convoy_arrivals", 0)) + 1
		EconomyMarketPilot1BUtils.on_caravan_arrive_dest(_location_code, _team_json)
		EconomyStage4MercenaryUtils.on_world_convoy_arrival(_state_c, _location_code, _team_json)
		EconomyConsignUtils.settle_physical_consign_arrival(str(_team_json.get("uid", "")), _location_code)
		return
	if EconomyMarketPilot1BUtils.is_1b_subvillage_team_json(_team_json):
		var _state_v: Dictionary = WSData.economy_data[C.DATA_KEY]
		_state_v["stats"]["world_convoy_arrivals"] = int(_state_v["stats"].get("world_convoy_arrivals", 0)) + 1
		EconomyMarketPilot1BUtils.on_subvillage_arrive_dest(_location_code, _team_json)
		EconomyStage4MercenaryUtils.on_world_convoy_arrival(_state_v, _location_code, _team_json)
		return
	var _node_code: String = resolve_node_code(_location_code)
	if _node_code == "":
		return
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	_state["stats"]["world_convoy_arrivals"] = int(_state["stats"].get("world_convoy_arrivals", 0)) + 1
	EconomyStage4MercenaryUtils.on_world_convoy_arrival(_state, _location_code, _team_json)
	EconomyConsignUtils.settle_physical_consign_arrival(str(_team_json.get("uid", "")), _location_code)
	# 普通非试点车队：如有正在驶向本城的纯后台在途货队（严格跳过 physical_1a / physical_1b），提前 1 天抵达
	for _tr in _state.get("in_transit", []):
		if _tr is Dictionary and not EconomyMarketPilot1AUtils.is_pilot_transit_item(_tr) \
				and not EconomyMarketPilot1BUtils.is_1b_transit_item(_tr) \
				and str(_tr.get("to", "")) == _node_code:
			_tr["arrive_day"] = maxi(int(_tr.get("arrive_day", 1)) - 1, int(_state.get("last_sim_day", 0)))
			break


# 4) 大地图商队遇袭/被劫：试点车按唯一ID处置，无关队伍绝不误伤试点货批
static func on_world_convoy_raided(_dest_location_code: String, _team_json: Dictionary = {}, _raider_info: Dictionary = {}) -> void:
	if not has_active_state():
		return
	if EconomyMarketPilot1AUtils.is_pilot_team_json(_team_json):
		var _state_r: Dictionary = WSData.economy_data[C.DATA_KEY]
		_state_r["stats"]["world_convoy_raids"] = int(_state_r["stats"].get("world_convoy_raids", 0)) + 1
		EconomyMarketPilot1AUtils.on_team_raided(_team_json, _raider_info)
		EconomyStage4MercenaryUtils.on_world_convoy_raided(_state_r, _team_json)
		return
	if EconomyMarketPilot1BUtils.is_1b_caravan_team_json(_team_json):
		var _state_cr: Dictionary = WSData.economy_data[C.DATA_KEY]
		_state_cr["stats"]["world_convoy_raids"] = int(_state_cr["stats"].get("world_convoy_raids", 0)) + 1
		EconomyMarketPilot1BUtils.on_caravan_raided(_team_json, _raider_info)
		EconomyStage4MercenaryUtils.on_world_convoy_raided(_state_cr, _team_json)
		EconomyConsignUtils.settle_physical_consign_lost(str(_team_json.get("uid", "")))
		return
	var _node_code: String = resolve_node_code(_dest_location_code)
	if _node_code == "":
		return
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	_state["stats"]["world_convoy_raids"] = int(_state["stats"].get("world_convoy_raids", 0)) + 1
	EconomyStage4MercenaryUtils.on_world_convoy_raided(_state, _team_json)
	EconomyConsignUtils.settle_physical_consign_lost(str(_team_json.get("uid", "")))
	var _node: Dictionary = _state["nodes"][_node_code]
	for _tr in _state.get("in_transit", []):
		if _tr is Dictionary and not EconomyMarketPilot1AUtils.is_pilot_transit_item(_tr) \
				and not EconomyMarketPilot1BUtils.is_1b_transit_item(_tr) \
				and str(_tr.get("to", "")) == _node_code:
			_tr["arrive_day"] = int(_tr.get("arrive_day", 0)) + 2
			var _uid: String = str(_tr.get("goods_uid", C.GOODS_LINEN))
			_add_deferred_need(_node, _uid, 2)
			_node["price_bp"][_uid] = clampi(int(_node["price_bp"][_uid]) + 350, C.PRICE_BP_MIN, C.PRICE_BP_MAX)
			break
	var _today: int = int(WSData.get_system_counter())
	_push_rumor(_state, _day_safe(_state, _today), "raid_%s" % _node_code, _node_code,
		"发往%s的商队在官道上遇了响马，城里货源一时紧张起来。" % _get_loc_name(_node_code))


# 5) 玩家货铺（M5）真实行情驱动：优先把本城后台真实紧俏品标为涨(1.5)、真实过剩品标为跌(0.6)
static func get_shop_market_override(_location_code: String, _candidate_uids: Array, _max_goods: int = 2) -> Dictionary:
	if not has_active_state() or _candidate_uids.is_empty():
		return {}
	var _node_code: String = resolve_node_code(_location_code)
	if _node_code == "":
		return {}
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _bp_map: Dictionary = _state["nodes"][_node_code]["price_bp"]
	var _best_up_uid: String = ""
	var _best_up_dev: int = 400
	var _best_down_uid: String = ""
	var _best_down_dev: int = 400
	for _u in _candidate_uids:
		var _uid: String = str(_u)
		if not (_uid in C.CORE_GOODS):
			continue
		var _bp: int = int(_bp_map.get(_uid, C.BP_ONE))
		var _base: int = _get_structural_base_bp(_node_code, _uid)
		var _diff: int = _bp - _base
		if _diff > _best_up_dev:
			_best_up_dev = _diff
			_best_up_uid = _uid
		elif -_diff > _best_down_dev:
			_best_down_dev = -_diff
			_best_down_uid = _uid
	var _res: Dictionary = {}
	if _best_up_uid != "":
		_res[_best_up_uid] = EconomyShopMarketUtils.MARKET_UP
	if _best_down_uid != "" and _res.size() < _max_goods:
		_res[_best_down_uid] = EconomyShopMarketUtils.MARKET_DOWN
	return _res


# 6) M11 领地溢产真实买家优先接盘：仅在本地真实买方愿出高于保底价且账上有真钱时成交
static func try_buy_fief_overflow(_location_code: String, _uid: String, _count: int, _fallback_unit_price: int) -> Dictionary:
	if not has_active_state() or _count <= 0 or not (_uid in C.CORE_GOODS):
		return {"sold": 0, "gross": 0}
	var _node_code: String = resolve_node_code(_location_code)
	if _node_code == "":
		return {"sold": 0, "gross": 0}
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _unit_price: int = get_node_unit_price(_state, _node_code, _uid)
	if _unit_price < _fallback_unit_price:
		return {"sold": 0, "gross": 0}
	var _buyers: Array = _get_local_buyers_for(_node_code, _uid)
	var _sold_total: int = 0
	var _gross_total: int = 0
	var _left: int = _count
	for _bid in _buyers:
		if _left <= 0:
			break
		var _bid_s: String = str(_bid)
		var _buyer: Dictionary = _state["actors"][_bid_s]
		var _take: int = _compute_buyer_willing_qty(_state, _bid_s, _buyer, _node_code, _uid, _unit_price, _left)
		if _take <= 0:
			continue
		var _cost: int = _take * _unit_price
		if int(_buyer["cash"]) < _cost:
			continue
		_buyer["cash"] = int(_buyer["cash"]) - _cost
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) - _cost
		_add_stock(_buyer, _uid, _take)
		var _ps: Dictionary = _state["stats"]["player_net_sold"]
		_ps[_uid] = int(_ps.get(_uid, 0)) + _take
		_reduce_need_after_buy(_buyer, _state["nodes"][_node_code], _uid, _take)
		_sold_total += _take
		_gross_total += _cost
		_left -= _take
	return {"sold": _sold_total, "gross": _gross_total}


# ------------------------------------------------------------------ 只读桥接与查询

static func get_price_bridge_ratio(_location_code: String, _goods_uid: String) -> float:
	if not has_active_state():
		return 1.0
	if not (_location_code in C.BRIDGE_CITY_LOCATIONS):
		return 1.0
	if not (_goods_uid in C.CORE_GOODS):
		return 1.0
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _nodes = _state.get("nodes")
	if not (_nodes is Dictionary) or not _nodes.has(_location_code):
		return 1.0
	var _price_bp_map = _nodes[_location_code].get("price_bp")
	if not (_price_bp_map is Dictionary):
		return 1.0
	var _bp: int = int(_price_bp_map.get(_goods_uid, C.BP_ONE))
	var _base_bp: int = _get_structural_base_bp(_location_code, _goods_uid)
	if _base_bp <= 0:
		return 1.0
	return clampf(float(_bp) / float(_base_bp), C.BRIDGE_RATIO_MIN, C.BRIDGE_RATIO_MAX)


static func get_top_rumor_for_location(_location_code: String) -> String:
	if not has_active_state():
		return ""
	var _node_code: String = resolve_node_code(_location_code)
	if _node_code == "":
		return ""
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _ring = _state.get("rumor_ring")
	if not (_ring is Array) or _ring.is_empty():
		return ""
	for _i in range(_ring.size() - 1, -1, -1):
		var _r = _ring[_i]
		if _r is Dictionary and str(_r.get("loc", "")) == _node_code:
			var _txt: String = str(_r.get("text", ""))
			if _txt != "":
				return _txt
	# 次选返回邻城最新一条
	var _neighbors: Array = C.CITY_NEIGHBORS.get(_node_code, [])
	for _j in range(_ring.size() - 1, -1, -1):
		var _r2 = _ring[_j]
		if _r2 is Dictionary and (str(_r2.get("loc", "")) in _neighbors):
			return str(_r2.get("text", ""))
	return ""


static func get_node_unit_price(_state: Dictionary, _loc: String, _uid: String) -> int:
	var _ref: int = int(C.REF_PRICE.get(_uid, 100))
	var _bp: int = int(_state["nodes"][_loc]["price_bp"].get(_uid, C.BP_ONE))
	return maxi((_ref * _bp + C.BP_ONE / 2) / C.BP_ONE, 1)


# ------------------------------------------------------------------ 守恒校验器

static func get_total_cash(_state: Dictionary) -> int:
	var _sum: int = int(_state.get("escrow_cash", 0))
	var _actors: Dictionary = _state.get("actors", {})
	for _id: String in _actors.keys():
		var _a = _actors[_id]
		if _a is Dictionary:
			_sum += int(_a.get("cash", 0))
	if _state.has("skar_local_source") and _state["skar_local_source"] is Dictionary:
		_sum += int(_state["skar_local_source"].get("cash", 0))
	for ledger in _state.get("local_ledgers",{}).values():
		for buyer in ledger.buyers.values():
			_sum += int(buyer.cash) + int(buyer.get("worker_cash",0))
	for order in _state.get("multi_household_buy_orders",{}).get("orders",{}).values():
		_sum += int(order.escrow_cash)
	for cart in _state.get("player_self_caravans", {}).get("list", {}).values():
		if cart.get("accounted_live", false):
			_sum += int(cart.working_cash)
	for delegation in _state.get(EconomyLocalEvolutionUtils.EVO_KEY, {}).get("active_delegations", {}).values():
		_sum += int(delegation.get("cash", 0))
	_sum += EconomyMarketPilot1AUtils.get_pilot_extra_cash(_state)
	_sum += EconomyMarketPilot1BUtils.get_1b_extra_cash(_state)
	_sum += EconomyStage2MarketUtils.get_stage2_extra_cash(_state)
	_sum += EconomyStage4MercenaryUtils.get_stage4_extra_cash(_state)
	_sum += EconomyStage5IndustryProjectsUtils.get_stage5_extra_cash(_state)
	_sum += Stage6Utils.get_stage6_extra_cash(_state)
	_sum += int(_state.get("partnership", {}).get("active", {}).get("gross", 0))
	return _sum


static func get_total_goods(_state: Dictionary) -> Dictionary:
	var _sum: Dictionary = _make_zero_stock()
	var _actors: Dictionary = _state.get("actors", {})
	for _id: String in _actors.keys():
		var _a = _actors[_id]
		if _a is Dictionary:
			var _st: Dictionary = _a.get("stock", {})
			for _uid: String in C.CORE_GOODS:
				_sum[_uid] = int(_sum[_uid]) + int(_st.get(_uid, 0))
	if _state.has("skar_local_source") and _state["skar_local_source"] is Dictionary:
		var _sks: Dictionary = _state["skar_local_source"].get("stock", {})
		for _uid: String in C.CORE_GOODS:
			_sum[_uid] = int(_sum[_uid]) + int(_sks.get(_uid, 0))
	for ledger in _state.get("local_ledgers",{}).values():
		for buyer in ledger.buyers.values():
			for uid in buyer.stock:
				_sum[uid] += int(buyer.stock[uid])
	for _tr in _state.get("in_transit", []):
		if _tr is Dictionary:
			var _uid: String = str(_tr.get("goods_uid", ""))
			if _sum.has(_uid):
				_sum[_uid] = int(_sum[_uid]) + int(_tr.get("qty", 0))
	var shipment: Dictionary = _state.get("partnership", {}).get("active", {})
	if not shipment.is_empty():
		_sum[shipment.uid] += int(shipment.qty)
	for order in _state.get("multi_household_buy_orders",{}).get("orders",{}).values():
		_sum[order.goods_uid] += int(order.filled_qty) - int(order.picked_up_qty)
	for cart in _state.get("player_self_caravans",{}).get("list",{}).values():
		if cart.get("accounted_live", false):
			for uid in cart.owned_cargo:
				if _sum.has(uid):
					_sum[uid] += int(cart.owned_cargo[uid])
		for lot in cart.consigned_cargo:
			_sum[lot.uid] += int(lot.qty)
	var _pilot_extra: Dictionary = EconomyMarketPilot1AUtils.get_pilot_extra_goods(_state)
	var _p1b_extra: Dictionary = EconomyMarketPilot1BUtils.get_1b_extra_goods(_state)
	var _s2_extra: Dictionary = EconomyStage2MarketUtils.get_stage2_extra_goods(_state)
	var _s5_extra: Dictionary = EconomyStage5IndustryProjectsUtils.get_stage5_extra_goods(_state)
	for _uid2: String in C.CORE_GOODS:
		_sum[_uid2] = int(_sum[_uid2]) + int(_pilot_extra.get(_uid2, 0)) + int(_p1b_extra.get(_uid2, 0)) + int(_s2_extra.get(_uid2, 0)) + int(_s5_extra.get(_uid2, 0))
	return _sum


static func verify_invariants(_state: Dictionary) -> Dictionary:
	var _initial_cash: int = int(_state.get("invariant_initial_cash", 0))
	var _player_net_out: int = int(_state.get("player_net_cash_out", 0))
	var _now_cash: int = get_total_cash(_state)
	var peers := EconomyStage3IntelPeerUtils._get_s3(_state)
	# 遇袭的实物和现钱退出流通，只在核账时抵扣损失。
	var caravans: Dictionary = _state.get("player_self_caravans", {})
	var _cash_diff: int = int(caravans.get("lost_cash", 0)) + (_now_cash - _player_net_out) + int(peers.get("peer_income", 0)) - _initial_cash

	var _stats: Dictionary = _state.get("stats", {})
	var _init_goods: Dictionary = _stats.get("initial_goods", _make_zero_stock())
	var _produced: Dictionary = _stats.get("produced", _make_zero_stock())
	var _consumed: Dictionary = _stats.get("consumed", _make_zero_stock())
	var _player_sold: Dictionary = _stats.get("player_net_sold", _make_zero_stock())
	var _now_goods: Dictionary = get_total_goods(_state)

	var _goods_diff: Dictionary = {}
	var _goods_ok: bool = true
	for _uid: String in C.CORE_GOODS:
		var _expected: int = int(_init_goods.get(_uid, 0)) + int(_produced.get(_uid, 0)) \
			- int(_consumed.get(_uid, 0)) + int(_player_sold.get(_uid, 0))
		_expected += int(peers.get("peer_net_sold", {}).get(_uid, 0))
		_expected -= int(caravans.get("lost_goods", {}).get(_uid, 0))
		var _diff: int = int(_now_goods.get(_uid, 0)) - _expected
		_goods_diff[_uid] = _diff
		if _diff != 0:
			_goods_ok = false

	var _negatives: Array = []
	if int(_state.get("escrow_cash", 0)) < 0:
		_negatives.append("escrow_cash")
	for _id: String in _state.get("actors", {}).keys():
		var _a: Dictionary = _state["actors"][_id]
		if int(_a.get("cash", 0)) < 0:
			_negatives.append("%s.cash" % _id)
		var _st: Dictionary = _a.get("stock", {})
		for _uid: String in C.CORE_GOODS:
			if int(_st.get(_uid, 0)) < 0:
				_negatives.append("%s.stock.%s" % [_id, _uid])
	_negatives.append_array(EconomyMarketPilot1AUtils.check_pilot_negatives(_state))
	_negatives.append_array(EconomyMarketPilot1BUtils.check_1b_negatives(_state))
	_negatives.append_array(EconomyStage2MarketUtils.check_stage2_negatives(_state))
	_negatives.append_array(EconomyStage4MercenaryUtils.check_stage4_negatives(_state))
	_negatives.append_array(EconomyStage5IndustryProjectsUtils.check_stage5_negatives(_state))
	_negatives.append_array(Stage6Utils.check_stage6_negatives(_state))

	return {
		"ok": _cash_diff == 0 and _goods_ok and _negatives.is_empty(),
		"cash_diff": _cash_diff,
		"goods_diff": _goods_diff,
		"negatives": _negatives,
	}


# ------------------------------------------------------------------ 玩家背包原子读写

static func _count_bag_goods(_uid: String) -> int:
	var _raw = WSData.player_data.get("goods", [])
	if not (_raw is Array):
		return 0
	var _total: int = 0
	for _entry in _raw:
		if not (_entry is Dictionary):
			continue
		var _item = _entry.get("item")
		if _item is Dictionary and str(_item.get("uid", "")) == _uid:
			_total += maxi(int(_entry.get("count", 0)), 0)
	return _total


static func _add_goods_to_bag(_uid: String, _count: int) -> void:
	if _uid == "" or _count <= 0:
		return
	var _raw = WSData.player_data.get("goods", [])
	var _copy: Array = _raw.duplicate(true) if (_raw is Array) else []
	_copy.append({"item": {"uid": _uid}, "count": _count})
	WSData.save_my_goods(GoodsUtils.organize_goods(_copy))


static func _remove_goods_from_bag(_uid: String, _need: int) -> bool:
	if _need <= 0:
		return true
	if _count_bag_goods(_uid) < _need:
		return false
	var _raw = WSData.player_data.get("goods", [])
	var _copy: Array = _raw.duplicate(true)
	var _left: int = _need
	for _i in range(_copy.size() - 1, -1, -1):
		if _left <= 0:
			break
		var _entry = _copy[_i]
		if not (_entry is Dictionary):
			continue
		var _item = _entry.get("item")
		if not (_item is Dictionary) or str(_item.get("uid", "")) != _uid:
			continue
		var _have: int = maxi(int(_entry.get("count", 0)), 0)
		var _take: int = mini(_have, _left)
		_have -= _take
		_left -= _take
		if _have <= 0:
			_copy.remove_at(_i)
		else:
			_entry["count"] = _have
	if _left > 0:
		return false
	WSData.save_my_goods(GoodsUtils.organize_goods(_copy))
	return true


# ------------------------------------------------------------------ 内部工具函数

static func _next_id(_state: Dictionary, _prefix: String) -> String:
	var _seq: int = int(_state.get("next_seq", 1))
	_state["next_seq"] = _seq + 1
	return "%s_%d" % [_prefix, _seq]


static func _day_safe(_state: Dictionary, _today: int) -> int:
	return maxi(_today, int(_state.get("last_sim_day", 0)))


static func _transfer_cash(_from: Dictionary, _to: Dictionary, _amount: int) -> bool:
	if _amount <= 0:
		return false
	var _bal: int = int(_from.get("cash", 0))
	var _reserved: int = EconomyMarketPilot1AUtils.get_actor_reserved_cash(_from)
	if _bal - _reserved < _amount:
		return false
	_from["cash"] = _bal - _amount
	_to["cash"] = int(_to.get("cash", 0)) + _amount
	return true


static func _get_stock(_actor: Dictionary, _uid: String) -> int:
	var _st: Dictionary = _actor.get("stock", {})
	return int(_st.get(_uid, 0))


static func _get_total_actor_stock(_actor: Dictionary) -> int:
	var _sum: int = 0
	var _st: Dictionary = _actor.get("stock", {})
	for _uid: String in C.CORE_GOODS:
		_sum += int(_st.get(_uid, 0))
	return _sum


static func _add_stock(_actor: Dictionary, _uid: String, _qty: int) -> void:
	if _qty <= 0:
		return
	var _st: Dictionary = _actor["stock"]
	_st[_uid] = int(_st.get(_uid, 0)) + _qty


static func _move_stock_out_only(_actor: Dictionary, _uid: String, _qty: int) -> void:
	if _qty <= 0:
		return
	var _st: Dictionary = _actor["stock"]
	_st[_uid] = maxi(int(_st.get(_uid, 0)) - _qty, 0)


static func _move_stock(_from: Dictionary, _to: Dictionary, _uid: String, _qty: int) -> void:
	if _qty <= 0:
		return
	_move_stock_out_only(_from, _uid, _qty)
	_add_stock(_to, _uid, _qty)


static func _produce_stock(_state: Dictionary, _actor: Dictionary, _uid: String, _qty: int) -> void:
	if _qty <= 0:
		return
	_add_stock(_actor, _uid, _qty)
	var _p: Dictionary = _state["stats"]["produced"]
	_p[_uid] = int(_p.get(_uid, 0)) + _qty


static func _consume_stock(_state: Dictionary, _actor: Dictionary, _uid: String, _qty: int) -> void:
	if _qty <= 0:
		return
	var _avail: int = _get_stock(_actor, _uid)
	var _take: int = mini(_avail, _qty)
	if _take <= 0:
		return
	_move_stock_out_only(_actor, _uid, _take)
	var _c: Dictionary = _state["stats"]["consumed"]
	_c[_uid] = int(_c.get(_uid, 0)) + _take


static func _add_need_acc(_actor: Dictionary, _uid: String, _qty: int) -> void:
	var _acc: Dictionary = _actor.get("need_acc", {})
	_acc[_uid] = mini(int(_acc.get(_uid, 0)) + _qty, 12)
	_actor["need_acc"] = _acc


static func _add_deferred_need(_node: Dictionary, _uid: String, _qty: int) -> void:
	var _def: Dictionary = _node["deferred_need"]
	_def[_uid] = mini(int(_def.get(_uid, 0)) + _qty, 12)


static func _reduce_need_after_buy(_buyer: Dictionary, _node: Dictionary, _uid: String, _qty: int) -> void:
	var _acc: Dictionary = _buyer.get("need_acc", {})
	if _acc.has(_uid):
		_acc[_uid] = maxi(int(_acc.get(_uid, 0)) - _qty, 0)
	var _def: Dictionary = _node["deferred_need"]
	_def[_uid] = maxi(int(_def.get(_uid, 0)) - _qty, 0)


static func _record_node_traded(_node: Dictionary, _uid: String, _qty: int) -> void:
	var _tr: Dictionary = _node["daily_traded"]
	_tr[_uid] = int(_tr.get(_uid, 0)) + _qty


static func _get_city_hh_for_loc(_loc: String) -> String:
	if _loc == C.LOC_LIGHT_VILLAGE or _loc == C.LOC_WING_VILLAGE:
		return C.ACTOR_KRISTALA_HH
	return str(C.NODE_PRIMARY_ACTOR.get(_loc, C.ACTOR_KRISTALA_HH))


static func _get_local_buyers_for(_loc: String, _uid: String) -> Array:
	if _loc == C.LOC_KRISTALA:
		if _uid == C.GOODS_LINEN or _uid == C.GOODS_WAX or _uid == C.GOODS_TIMBER:
			return C.LOCAL_BUYERS_KRISTALA_CRAFT
		return C.LOCAL_BUYERS_KRISTALA_FOOD
	if _loc == C.LOC_LIGHT_VILLAGE:
		return C.LOCAL_BUYERS_LIGHT
	if _loc == C.LOC_WING_VILLAGE:
		return C.LOCAL_BUYERS_WING
	return C.LOCAL_BUYERS_SINGLE.get(_loc, [])


static func _has_willing_buyer_at(_state: Dictionary, _loc: String, _uid: String, _exclude_id: String = "") -> bool:
	var _actors: Dictionary = _state["actors"]
	var _price: int = get_node_unit_price(_state, _loc, _uid)
	for _buyer_id in _get_local_buyers_for(_loc, _uid):
		var _bid: String = str(_buyer_id)
		if _bid == _exclude_id:
			continue
		if _compute_buyer_willing_qty(_state, _bid, _actors[_bid], _loc, _uid, _price, 1) > 0:
			return true
	return false


static func _get_location_consumer_cash(_state: Dictionary, _loc: String) -> int:
	var _actors: Dictionary = _state["actors"]
	if _loc == C.LOC_KRISTALA:
		return int(_actors[C.ACTOR_KRISTALA_HH]["cash"]) + int(_actors[C.ACTOR_KRISTALA_DEPOT]["cash"]) / 2
	var _pid: String = str(C.NODE_PRIMARY_ACTOR.get(_loc, ""))
	if _pid != "" and _actors.has(_pid):
		return int(_actors[_pid]["cash"])
	return 1000


# 发车后 loc 仍是出发地。空车返程可能没有在途货批，须同时核对实车任务和征用记录。
static func carrier_available(state: Dictionary, id: String) -> bool:
	var carrier: Dictionary = state.get("actors", {}).get(id, {})
	return not carrier.is_empty() and carrier.get("status") != "suspended_exit" \
		and not _has_in_transit(state, id) \
		and Stage6Utils.is_unit_available_for_civilian_schedule(state, id) \
		and not EconomyMarketPilot1BUtils._has_active_caravan_trip(EconomyMarketPilot1BUtils.get_1b_readonly(state), id)


static func _has_in_transit(_state: Dictionary, _carrier_id: String) -> bool:
	for _tr in _state.get("in_transit", []):
		if _tr is Dictionary and str(_tr.get("actor", "")) == _carrier_id:
			return true
	return false


static func _pick_largest_stock_uid(_state: Dictionary, _actor_id: String) -> String:
	var _best_uid: String = ""
	var _best_qty: int = 0
	for _uid: String in C.CORE_GOODS:
		var _q: int = EconomyStage2MarketUtils.get_sellable_stock(_state, _actor_id, _uid)
		if _q > _best_qty:
			_best_qty = _q
			_best_uid = _uid
	return _best_uid


static func _pick_best_sell_destination(_state: Dictionary, _carrier_id: String, _from_loc: String, _uid: String, _day: int) -> String:
	var _served: Array = C.CARRIER_SERVED_NODES.get(_carrier_id, C.ALL_NODES)
	var _best_loc: String = ""
	var _best_net: int = -999999
	for _loc in _served:
		var _ls: String = str(_loc)
		if _ls == _from_loc:
			continue
		if EconomyMarketPilot1BUtils.is_carrier_route_in_cooldown(_state, _carrier_id, _from_loc, _ls, _day):
			continue
		var quote := EconomyStage2MarketUtils.route_quote(_state, _carrier_id, _from_loc, _ls, _uid, _day)
		if quote.is_empty():
			continue
		var trade := Stage6Utils.get_live_route_trade_effect(_state, _from_loc, _ls, _uid, get_node_unit_price(_state, _from_loc, _uid), _day, false)
		if trade.blocked:
			continue
		var _days: int = _get_route_days(_from_loc, _ls, _state)
		var _net := int(quote.price) - int(quote.discount) - _get_porter_unit_fee(_days) - int(trade.tariff_per_unit)
		if _net > _best_net:
			_best_net = _net
			_best_loc = _ls
	return _best_loc


static func _get_route_days(_from_loc: String, _to_loc: String, _state: Dictionary = {}) -> int:
	var _base: int = 3
	var _row = C.ROUTE_DAYS.get(_from_loc)
	if _row is Dictionary:
		_base = int(_row.get(_to_loc, 3))
	if not _state.is_empty():
		var _cut: int = EconomyStage5IndustryProjectsUtils.get_route_days_reduction(_state, _from_loc, _to_loc)
		if _cut > 0:
			return maxi(_base - _cut, 1)
	return _base


static func _get_porter_unit_fee(_days: int) -> int:
	return C.PORTER_WAGE_PER_UNIT_SHORT if _days <= 2 else C.PORTER_WAGE_PER_UNIT_LONG


static func _has_offer_kind_at(_state: Dictionary, _kind: String, _loc: String) -> bool:
	for _o in _state.get("offers", []):
		if _o is Dictionary and not bool(_o.get("done", false)) \
				and str(_o.get("kind", "")) == _kind and str(_o.get("loc", "")) == _loc:
			return true
	return false


static func _append_offer(_state: Dictionary, _offer: Dictionary) -> void:
	var _offers: Array = _state["offers"]
	_offers.append(_offer)
	while _offers.size() > C.MAX_ACTIVE_OFFERS:
		var _evict_idx: int = 0
		for _i in range(_offers.size() - 1):
			var _k: String = str((_offers[_i] as Dictionary).get("kind", ""))
			if _k != "kristala_canopy_split" and not _k.begins_with("redirect_"):
				_evict_idx = _i
				break
		_offers.remove_at(_evict_idx)


static func _push_rumor(_state: Dictionary, _day: int, _tag: String, _loc: String, _text: String) -> void:
	var _ring: Array = _state["rumor_ring"]
	if not _ring.is_empty():
		var _last = _ring[_ring.size() - 1]
		if _last is Dictionary and str(_last.get("tag", "")) == _tag and _day - int(_last.get("day", -10)) < 3:
			return
	_ring.append({
		"day": _day,
		"tag": _tag,
		"loc": _loc,
		"text": _text,
	})
	while _ring.size() > C.MAX_RUMOR_RING:
		_ring.pop_front()


static func _find_strongest_price_signal(_state: Dictionary, _loc: String) -> Dictionary:
	var _node: Dictionary = _state["nodes"][_loc]
	var _best_uid: String = ""
	var _best_bp: int = C.BP_ONE
	var _best_dev: int = 0
	for _uid: String in C.CORE_GOODS:
		var _bp: int = int(_node["price_bp"].get(_uid, C.BP_ONE))
		var _dev: int = absi(_bp - C.BP_ONE)
		if _dev > _best_dev:
			_best_dev = _dev
			_best_uid = _uid
			_best_bp = _bp
	if _best_uid == "":
		return {}
	return {"uid": _best_uid, "bp": _best_bp}


static func _get_carrier_name(_carrier_id: String) -> String:
	return str(C.CARRIER_NAME.get(_carrier_id, _carrier_id))


static func _get_loc_name(_loc: String) -> String:
	return str(C.LOCATION_LABEL.get(_loc, _loc))


# 1D-1 容量治理：压缩可重建展示冗余与已结历史，绝不删在途货批、未结欠款或待查项
static func compact_state_for_save(_state: Dictionary, _today: int = -1) -> void:
	if _state.is_empty():
		return
	var _day: int = _today if _today >= 0 else int(_state.get("last_sim_day", 0))
	var _rumors: Array = _state.get("rumor_ring", [])
	while _rumors.size() > 2:
		_rumors.pop_front()
	var _ofs: Array = _state.get("offers", [])
	for _oi in range(_ofs.size() - 1, -1, -1):
		var _of = _ofs[_oi]
		if _of is Dictionary and int(_of.get("expire_day", 999999)) <= _day:
			_ofs.remove_at(_oi)
	while _ofs.size() > 6:
		_ofs.pop_front()
	# 无损压实零值稀疏表（所有读取均默认 0，不丢任何在途/未付/待查/非零状态）
	for _nk in _state.get("nodes", {}).keys():
		var _nd = _state["nodes"][_nk]
		if _nd is Dictionary:
			_nd.erase("last_supply") # 旧档中重复的当日供给快照，现由调价步骤直接传递。
			_prune_zero_ints(_nd.get("daily_traded", {}))
			_prune_zero_ints(_nd.get("deferred_need", {}))
	for _ak in _state.get("actors", {}).keys():
		var _ac = _state["actors"][_ak]
		if _ac is Dictionary and _ac.has("need_acc"):
			_prune_zero_ints(_ac["need_acc"])
	EconomyMarketPilot1AUtils.compact_1a_state(_state)
	EconomyMarketPilot1BUtils.compact_1b_state(_state, _day)
	EconomyStage2MarketUtils.compact_stage2_state(_state, _day)
	EconomyStage3IntelPeerUtils.compact_stage3_state(_state, _day)
	EconomyStage4MercenaryUtils.compact_stage4_state(_state, _day)
	EconomyStage5IndustryProjectsUtils.compact_stage5_state(_state, _day)
	Stage6Utils.compact_stage6_state(_state, _day)
	StoryUtils.compact_story_state(_state, _day)
	EconomyLocalDirectTradeUtils.compact_local_ledgers(_state, _day)
	if _state.has(EconomySelfCaravanUtils.CARAVANS_KEY):
		EconomySelfCaravanUtils.compact_settled_caravans(_state)
	var _p1a_c := EconomyMarketPilot1AUtils.get_pilot_state_readonly(_state)
	if _p1a_c is Dictionary:
		_prune_zero_ints(_p1a_c.get("stats_lost", {}))
		if _p1a_c.get("driver_hh") is Dictionary:
			_prune_zero_ints(_p1a_c["driver_hh"].get("stock", {}))
	var _p1b_c := EconomyMarketPilot1BUtils.get_1b_readonly(_state)
	if _p1b_c is Dictionary:
		_prune_zero_ints(_p1b_c.get("stats_lost", {}))
		for _svk in _p1b_c.get("subvillages", {}).keys():
			var _sv = _p1b_c["subvillages"][_svk]
			if _sv is Dictionary and _sv.get("driver_hh") is Dictionary:
				_prune_zero_ints(_sv["driver_hh"].get("stock", {}))


static func _prune_zero_ints(_d) -> void:
	if not (_d is Dictionary):
		return
	for _k in (_d as Dictionary).keys():
		if int(_d[_k]) == 0:
			_d.erase(_k)


# 长周期市场防通缩死锁稳压器（严格零印钱/零毁货守恒：仅从高盈余商户向枯竭节点做跨城流动资金拆借）
static func _apply_long_run_market_stabilizer(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state.get("actors", {})
	var _nodes: Dictionary = _state.get("nodes", {})
	for _loc: String in _nodes.keys():
		var _aid: String = str(C.NODE_PRIMARY_ACTOR.get(_loc, ""))
		if _aid == "" or not _actors.has(_aid):
			continue
		var _a: Dictionary = _actors[_aid]
		if EconomyMarketPilot1AUtils.get_actor_spendable_cash(_a) >= 450:
			continue
		var _donor_id: String = ""
		var _donor_max: int = 2200
		for _cid: String in _actors.keys():
			if _cid == _aid:
				continue
			var _cand: Dictionary = _actors[_cid]
			var _sp: int = EconomyMarketPilot1AUtils.get_actor_spendable_cash(_cand)
			if _sp > _donor_max:
				_donor_max = _sp
				_donor_id = _cid
		if not _donor_id.is_empty():
			var _amt: int = 160 if _loc.begins_with("MWCity") else 110
			_transfer_cash(_actors[_donor_id], _a, _amt)
