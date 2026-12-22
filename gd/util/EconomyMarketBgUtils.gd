# 经营支柱 v3.1 第一阶段：后台市场经济循环核心引擎（Phase 0 / Phase 1）
#
# 纪律：
#   - 计时只用 WSData.system_counter 的整数日，不新建 Timer、不挂 _process、不增 Autoload
#   - 存档放在 EconomyUtils.get_economy_data()["market_bg"]，老存档缺键时懒初始化，不碰 M4 trade2_version
#   - 严格守恒：无玩家介入时，全系统（7 类主体现金 + 在途托管现金）每日总和误差恒为 0；
#     每笔商品流转均对应真实产耗与库存增减，绝不凭空印钱或刷货
#   - 零战争自转：不依赖国家宣战/停战，仅靠居民三层需求（需要/买得起/愿意买）、作坊排产、
#     工具与车轴磨损、商号周转金约束与跨城运力竞争，即可产生多周期波动与真实经营机会
class_name EconomyMarketBgUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")


# ------------------------------------------------------------------ 存档与状态读写

# 返回运行态字典（不存在时按默认场景懒初始化；用于需要推进或读取完整状态的场合）
static func get_state(_scenario: String = "default") -> Dictionary:
	var _econ: Dictionary = EconomyUtils.get_economy_data()
	var _state = _econ.get(C.DATA_KEY)
	if not (_state is Dictionary) or (_state as Dictionary).is_empty():
		_state = build_initial_state(int(WSData.get_system_counter()), _scenario)
		_econ[C.DATA_KEY] = _state
	else:
		_ensure_state_fields(_state)
	return _state


# 只读检查：存档里是否已经有已初始化且至少跑过一天的后台市场数据
# （老测试直接清 economy_data = {} 后查价格时不会触发懒初始化，保证 100% 零回归）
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


# 重置试点后台市场（供无头测试/三态分化验证使用，可切换场景参数）
static func reset_state(_start_day: int = 0, _scenario: String = "default") -> Dictionary:
	var _econ: Dictionary = EconomyUtils.get_economy_data()
	var _state: Dictionary = build_initial_state(_start_day, _scenario)
	_econ[C.DATA_KEY] = _state
	return _state


static func set_enabled(_enabled: bool) -> void:
	var _state: Dictionary = get_state()
	_state["enabled"] = _enabled


# 构造初始闭环世界（支持 3 种自然分化预设：default / cash_crunch / village_glut）
static func build_initial_state(_start_day: int = 0, _scenario: String = "default") -> Dictionary:
	var _nodes: Dictionary = {}
	for _loc: String in C.PILOT_LOCATIONS:
		var _price_bp: Dictionary = {}
		var _deferred: Dictionary = {}
		for _uid: String in C.PILOT_GOODS:
			_price_bp[_uid] = C.BP_ONE
			_deferred[_uid] = 0
		_nodes[_loc] = {
			"price_bp": _price_bp,
			"deferred_need": _deferred,
			"daily_traded": _make_zero_stock(),
			"last_supply": _make_zero_stock(),
		}

	# 反映原版特产倾斜的初始价格锚（克里斯塔拉缺布稍贵、产区略便宜）
	_nodes[C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 10800
	_nodes[C.LOC_KRISTALA]["price_bp"][C.GOODS_WAX] = 9600
	_nodes[C.LOC_LIGHT_VILLAGE]["price_bp"][C.GOODS_LINEN] = 8800
	_nodes[C.LOC_LIGHT_VILLAGE]["price_bp"][C.GOODS_BREAD] = 9000
	_nodes[C.LOC_WING_VILLAGE]["price_bp"][C.GOODS_WAX] = 8800
	_nodes[C.LOC_WING_VILLAGE]["price_bp"][C.GOODS_TIMBER] = 8800
	_nodes[C.LOC_DELA]["price_bp"][C.GOODS_LINEN] = 10400
	_nodes[C.LOC_DELA]["price_bp"][C.GOODS_WAX] = 10500

	var _actors: Dictionary = {
		C.ACTOR_LIGHT_VILLAGE: {
			"loc": C.LOC_LIGHT_VILLAGE,
			"cash": 900,
			"stock": {C.GOODS_BREAD: 6, C.GOODS_LINEN: 7, C.GOODS_WAX: 2, C.GOODS_TIMBER: 2},
			"tool_wear": 18,
			"status": "normal",
			"need_acc": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 0, C.GOODS_WAX: 0, C.GOODS_TIMBER: 0},
		},
		C.ACTOR_WING_VILLAGE: {
			"loc": C.LOC_WING_VILLAGE,
			"cash": 850,
			"stock": {C.GOODS_BREAD: 3, C.GOODS_LINEN: 2, C.GOODS_WAX: 7, C.GOODS_TIMBER: 6},
			"tool_wear": 15,
			"status": "normal",
			"need_acc": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 0, C.GOODS_WAX: 0, C.GOODS_TIMBER: 0},
		},
		C.ACTOR_KRISTALA_HH: {
			"loc": C.LOC_KRISTALA,
			"cash": 1450,
			"stock": {C.GOODS_BREAD: 4, C.GOODS_LINEN: 2, C.GOODS_WAX: 2, C.GOODS_TIMBER: 2},
			"unmet_days": 0,
			"status": "normal",
			"need_acc": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 0, C.GOODS_WAX: 0, C.GOODS_TIMBER: 0},
		},
		C.ACTOR_KRISTALA_DEPOT: {
			"loc": C.LOC_KRISTALA,
			"cash": 1150,
			"stock": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 2, C.GOODS_WAX: 2, C.GOODS_TIMBER: 2},
			"backlog": 1,
			"status": "normal",
			"need_acc": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 0, C.GOODS_WAX: 0, C.GOODS_TIMBER: 0},
		},
		C.ACTOR_DELA_HH: {
			"loc": C.LOC_DELA,
			"cash": 1350,
			"stock": {C.GOODS_BREAD: 5, C.GOODS_LINEN: 3, C.GOODS_WAX: 2, C.GOODS_TIMBER: 4},
			"unmet_days": 0,
			"status": "normal",
			"need_acc": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 0, C.GOODS_WAX: 0, C.GOODS_TIMBER: 0},
		},
		C.ACTOR_BLUE_BANNER: {
			"loc": C.LOC_KRISTALA,
			"cash": 1200,
			"stock": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 1, C.GOODS_WAX: 1, C.GOODS_TIMBER: 0},
			"cart_wear": 20,
			"status": "active",
			"capacity": C.CARRIER_CAPACITY_BLUE,
			"safety_cash": C.CARRIER_SAFETY_CASH_BLUE,
			"min_margin": C.CARRIER_MIN_UNIT_MARGIN_BLUE,
			"last_route": "",
			"idle_days": 0,
			"trips_done": 0,
		},
		C.ACTOR_DELA_CARRIER: {
			"loc": C.LOC_DELA,
			"cash": 1300,
			"stock": {C.GOODS_BREAD: 0, C.GOODS_LINEN: 1, C.GOODS_WAX: 0, C.GOODS_TIMBER: 1},
			"cart_wear": 12,
			"status": "active",
			"capacity": C.CARRIER_CAPACITY_DELA,
			"safety_cash": C.CARRIER_SAFETY_CASH_DELA,
			"min_margin": C.CARRIER_MIN_UNIT_MARGIN_DELA,
			"last_route": "",
			"idle_days": 0,
			"trips_done": 0,
		},
	}

	# 三种无需战争、仅由真实生计初始条件引发的历史分化场景
	if _scenario == "cash_crunch":
		# 场景 B：蓝旗商号前期垫资压货手头偏紧、车轴临近大修，大车场积压修篷单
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
		# 场景 C：光村织布丰产压库，克里斯塔拉市民刚买完粮手头紧缩，被迫暂缓买布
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
		"pilot_region_id": C.PILOT_REGION_ID,
		"scenario": _scenario,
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
		},
		"invariant_initial_cash": 0,
	}

	_state["invariant_initial_cash"] = get_total_cash(_state)
	_state["stats"]["initial_goods"] = get_total_goods(_state)
	return _state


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
	if not (_state.get("nodes") is Dictionary):
		_state["nodes"] = build_initial_state(int(_state.get("last_sim_day", 0)))["nodes"]
	if not (_state.get("actors") is Dictionary):
		_state["actors"] = build_initial_state(int(_state.get("last_sim_day", 0)))["actors"]
	if not (_state.get("in_transit") is Array):
		_state["in_transit"] = []
	if not (_state.get("offers") is Array):
		_state["offers"] = []
	if not (_state.get("rumor_ring") is Array):
		_state["rumor_ring"] = []
	if not (_state.get("stats") is Dictionary):
		_state["stats"] = {
			"produced": _make_zero_stock(),
			"consumed": _make_zero_stock(),
			"player_net_sold": _make_zero_stock(),
			"initial_goods": get_total_goods(_state),
			"carrier_modes": {
				"full_dispatch": 0,
				"reduced_dispatch": 0,
				"route_switch": 0,
				"liquidate": 0,
				"pause": 0,
				"repair": 0,
			},
		}
	if not _state.has("invariant_initial_cash"):
		_state["invariant_initial_cash"] = get_total_cash(_state)


static func _make_zero_stock() -> Dictionary:
	return {
		C.GOODS_BREAD: 0,
		C.GOODS_LINEN: 0,
		C.GOODS_WAX: 0,
		C.GOODS_TIMBER: 0,
	}


# ------------------------------------------------------------------ 每日入口

# 每天由 MWorldScene 每日链调用一次（放于货铺/领地之前）。
# 幂等：同一世界日重复调用不会双算；若跳过多天则按日补算（上限 MAX_CATCHUP_DAYS）。
static func on_day_pass() -> int:
	if not C.FEATURE_ENABLED:
		return 0
	var _today: int = int(WSData.get_system_counter())
	var _econ: Dictionary = EconomyUtils.get_economy_data()
	var _raw = _econ.get(C.DATA_KEY)
	if not (_raw is Dictionary) or (_raw as Dictionary).is_empty():
		# 首次触发（含老存档冷启动）：以昨天为起点初始化，使得当天立即演进 1 天
		_econ[C.DATA_KEY] = build_initial_state(_today - 1, "default")
	var _state: Dictionary = _econ[C.DATA_KEY]
	_ensure_state_fields(_state)
	if not bool(_state.get("enabled", true)):
		return 0

	var _last_day: int = int(_state.get("last_sim_day", _today))
	if _today <= _last_day:
		return 0

	var _delta: int = mini(_today - _last_day, C.MAX_CATCHUP_DAYS)
	var _start_day: int = _today - _delta + 1
	var _steps: int = 0
	for _d in range(_start_day, _today + 1):
		_simulate_single_day(_state, _d)
		_steps += 1
	_state["last_sim_day"] = _today
	return _steps


# 显式推进指定天数（供 Phase 0 离线长跑与三态测试调用）
static func step_days(_state: Dictionary, _days: int) -> int:
	_ensure_state_fields(_state)
	if not bool(_state.get("enabled", true)) or _days <= 0:
		return 0
	var _cur: int = int(_state.get("last_sim_day", 0))
	for _i in range(1, _days + 1):
		_simulate_single_day(_state, _cur + _i)
	_state["last_sim_day"] = _cur + _days
	return _days


# ------------------------------------------------------------------ 每日 6 步闭环仿真

static func _simulate_single_day(_state: Dictionary, _day: int) -> void:
	_state["sim_ticks"] = int(_state.get("sim_ticks", 0)) + 1
	_reset_daily_node_counters(_state)

	# Step 1: 在途商队到货入库 & 过期机会清理
	_step1_settle_arrivals_and_expiries(_state, _day)

	# Step 2: 居民消费、工具/车架磨损与大车场接单消耗（区分需要/买得起/愿意买）
	_step2_consumption_and_wear(_state, _day)

	# Step 3: 产区与作坊排产（查原料/工具/现金 → 发真实工钱 → 产出真实库存）
	_step3_production_and_wages(_state, _day)

	# Step 4: 本地市场撮合与供需价格发现（有钱的真实买单 vs 真实库存）
	_step4_local_clearing_and_pricing(_state, _day)

	# Step 5: 商号与跨城同行自主经营（算净利与安全垫 → 满载/缩量/改线/清仓/停运/修车）
	_step5_autonomous_merchants(_state, _day)

	# Step 6: 态势整理、自然分单衍生与 1 句可读传闻
	_step6_update_offers_and_rumors(_state, _day)


static func _reset_daily_node_counters(_state: Dictionary) -> void:
	var _nodes: Dictionary = _state["nodes"]
	for _loc: String in C.PILOT_LOCATIONS:
		var _node: Dictionary = _nodes[_loc]
		_node["daily_traded"] = _make_zero_stock()


# ------------------------------------------------------------------ Step 1: 到货与清理

static func _step1_settle_arrivals_and_expiries(_state: Dictionary, _day: int) -> void:
	var _transit: Array = _state["in_transit"]
	var _actors: Dictionary = _state["actors"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _item = _transit[_i]
		if not (_item is Dictionary):
			_transit.remove_at(_i)
			continue
		if int(_item.get("arrive_day", 0)) > _day:
			continue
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
		# 到货搬运工钱从在途托管池转入目的城居民钱包（严格守恒）
		if _porter_escrow > 0:
			var _porter_actor: String = C.ACTOR_DELA_HH if _to_loc == C.LOC_DELA else C.ACTOR_KRISTALA_HH
			var _escrow_now: int = int(_state.get("escrow_cash", 0))
			var _pay: int = mini(_porter_escrow, _escrow_now)
			if _pay > 0:
				_state["escrow_cash"] = _escrow_now - _pay
				_actors[_porter_actor]["cash"] = int(_actors[_porter_actor]["cash"]) + _pay
		_transit.remove_at(_i)

	# 清理过期机会（不影响任何已完成交易）
	var _offers: Array = _state["offers"]
	for _j in range(_offers.size() - 1, -1, -1):
		var _offer = _offers[_j]
		if not (_offer is Dictionary) or int(_offer.get("expire_day", 0)) <= _day:
			_offers.remove_at(_j)


# ------------------------------------------------------------------ Step 2: 消耗、磨损与三层需求

static func _step2_consumption_and_wear(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]

	# 2.1 光村织户/农户：每 2 天吃 1 份黑面包（优先吃自产库存）
	var _lv: Dictionary = _actors[C.ACTOR_LIGHT_VILLAGE]
	if _day % 2 == 0:
		if _get_stock(_lv, C.GOODS_BREAD) > 0:
			_consume_stock(_state, _lv, C.GOODS_BREAD, 1)
		else:
			_add_need_acc(_lv, C.GOODS_BREAD, 1)

	# 2.2 翼村蜡户/林户：每 2 天需 1 份黑面包，每 5 天需 1 匹亚麻布
	var _wv: Dictionary = _actors[C.ACTOR_WING_VILLAGE]
	if _day % 2 == 0:
		if _get_stock(_wv, C.GOODS_BREAD) > 0:
			_consume_stock(_state, _wv, C.GOODS_BREAD, 1)
		else:
			_add_need_acc(_wv, C.GOODS_BREAD, 1)
			_add_deferred_need(_nodes[C.LOC_WING_VILLAGE], C.GOODS_BREAD, 1)
	if _day % 5 == 0:
		if _get_stock(_wv, C.GOODS_LINEN) > 0:
			_consume_stock(_state, _wv, C.GOODS_LINEN, 1)
		else:
			_add_need_acc(_wv, C.GOODS_LINEN, 1)
			_add_deferred_need(_nodes[C.LOC_WING_VILLAGE], C.GOODS_LINEN, 1)

	# 2.3 克里斯塔拉市民家户：日耗口粮，周期耗布/蜡/木
	var _khh: Dictionary = _actors[C.ACTOR_KRISTALA_HH]
	var _knode: Dictionary = _nodes[C.LOC_KRISTALA]
	_consume_or_defer_household(_state, _khh, _knode, C.GOODS_BREAD, 1)
	if _day % 2 == 0:
		_consume_or_defer_household(_state, _khh, _knode, C.GOODS_LINEN, 1)
	if _day % 2 == 1:
		_consume_or_defer_household(_state, _khh, _knode, C.GOODS_WAX, 1)
	if _day % 4 == 0:
		_consume_or_defer_household(_state, _khh, _knode, C.GOODS_TIMBER, 1)

	# 市民手头宽裕时，每 3 天向大车场付一笔城内短驳/车轮修补费（资金回流作坊）
	if _day % 3 == 0 and int(_khh["cash"]) > C.HH_KRISTALA_SAFETY_CASH + 500:
		if _transfer_cash(_khh, _actors[C.ACTOR_KRISTALA_DEPOT], C.TOWN_CARTING_SERVICE_FEE):
			_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"] = mini(int(_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"]) + 1, 8)

	# 2.4 德拉市民与作坊聚合户（邻城消费循环）
	var _dhh: Dictionary = _actors[C.ACTOR_DELA_HH]
	var _dnode: Dictionary = _nodes[C.LOC_DELA]
	if _day % 2 == 1:
		_consume_or_defer_household(_state, _dhh, _dnode, C.GOODS_BREAD, 1)
	if _day % 3 == 0:
		_consume_or_defer_household(_state, _dhh, _dnode, C.GOODS_LINEN, 1)
	if _day % 3 == 1:
		_consume_or_defer_household(_state, _dhh, _dnode, C.GOODS_WAX, 1)
	if _day % 4 == 2:
		_consume_or_defer_household(_state, _dhh, _dnode, C.GOODS_TIMBER, 1)

	# 2.5 克里斯塔拉大车场：有积压修篷/修轴单时，消耗真实材料并给市民伙计发工钱
	var _depot: Dictionary = _actors[C.ACTOR_KRISTALA_DEPOT]
	var _backlog: int = int(_depot.get("backlog", 0))
	if _backlog > 0:
		# 修篷单需要 2 匹亚麻布 + 1 块蜡（对齐 v3.1），修轴单需要 1 木材 + 1 蜡块
		var _can_canopy: bool = _get_stock(_depot, C.GOODS_LINEN) >= 2 and _get_stock(_depot, C.GOODS_WAX) >= 1
		var _can_axle: bool = _get_stock(_depot, C.GOODS_TIMBER) >= 1 and _get_stock(_depot, C.GOODS_WAX) >= 1
		if _can_canopy and int(_depot["cash"]) >= C.DEPOT_JOB_WORKER_WAGE:
			_consume_stock(_state, _depot, C.GOODS_LINEN, 2)
			_consume_stock(_state, _depot, C.GOODS_WAX, 1)
			_transfer_cash(_depot, _khh, C.DEPOT_JOB_WORKER_WAGE)
			_depot["backlog"] = _backlog - 1
			_depot["status"] = "normal"
		elif _can_axle and int(_depot["cash"]) >= C.DEPOT_JOB_WORKER_WAGE:
			_consume_stock(_state, _depot, C.GOODS_TIMBER, 1)
			_consume_stock(_state, _depot, C.GOODS_WAX, 1)
			_transfer_cash(_depot, _khh, C.DEPOT_JOB_WORKER_WAGE)
			_depot["backlog"] = _backlog - 1
			_depot["status"] = "normal"
		else:
			# 缺料停修：推高城里对应缺口需求
			_depot["status"] = "waiting_materials"
			if _get_stock(_depot, C.GOODS_LINEN) < 2:
				_add_deferred_need(_knode, C.GOODS_LINEN, 1)
			if _get_stock(_depot, C.GOODS_WAX) < 1:
				_add_deferred_need(_knode, C.GOODS_WAX, 1)
			if _get_stock(_depot, C.GOODS_TIMBER) < 1:
				_add_deferred_need(_knode, C.GOODS_TIMBER, 1)


static func _consume_or_defer_household(
	_state: Dictionary, _hh: Dictionary, _node: Dictionary, _uid: String, _qty: int
) -> void:
	if _get_stock(_hh, _uid) >= _qty:
		_consume_stock(_state, _hh, _uid, _qty)
		_hh["unmet_days"] = maxi(int(_hh.get("unmet_days", 0)) - 1, 0)
	else:
		_add_need_acc(_hh, _uid, _qty)
		_add_deferred_need(_node, _uid, _qty)
		_hh["unmet_days"] = mini(int(_hh.get("unmet_days", 0)) + 1, 30)


# ------------------------------------------------------------------ Step 3: 产区与作坊排产

static func _step3_production_and_wages(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]

	# 3.1 光村：产黑面包 + 亚麻布；织机磨损需木材 + 蜡块 + 修机工钱（流向克里斯塔拉/德拉工匠）
	var _lv: Dictionary = _actors[C.ACTOR_LIGHT_VILLAGE]
	var _lv_wear: int = int(_lv.get("tool_wear", 0))
	if _lv_wear >= 40:
		if _get_stock(_lv, C.GOODS_TIMBER) >= 1 and _get_stock(_lv, C.GOODS_WAX) >= 1 \
				and int(_lv["cash"]) >= C.LOOM_REPAIR_SERVICE_FEE:
			_consume_stock(_state, _lv, C.GOODS_TIMBER, 1)
			_consume_stock(_state, _lv, C.GOODS_WAX, 1)
			_transfer_cash(_lv, _actors[C.ACTOR_KRISTALA_HH], C.LOOM_REPAIR_SERVICE_FEE)
			_lv_wear = maxi(_lv_wear - 42, 0)
			_lv["tool_wear"] = _lv_wear
		else:
			if _get_stock(_lv, C.GOODS_TIMBER) < 1:
				_add_deferred_need(_nodes[C.LOC_LIGHT_VILLAGE], C.GOODS_TIMBER, 1)
			if _get_stock(_lv, C.GOODS_WAX) < 1:
				_add_deferred_need(_nodes[C.LOC_LIGHT_VILLAGE], C.GOODS_WAX, 1)

	# 口粮产出：稳定维持基础生计
	if _get_stock(_lv, C.GOODS_BREAD) < 12:
		_produce_stock(_state, _lv, C.GOODS_BREAD, 1 if _day % 2 == 0 else 2)

	# 亚麻布排产：滞销压库自动降产，织机坏了停产
	var _linen_stock: int = _get_stock(_lv, C.GOODS_LINEN)
	if _lv_wear >= 82:
		_lv["status"] = "tool_broken"
	elif _linen_stock >= 14:
		_lv["status"] = "overstocked"
	else:
		var _out_linen: int = 2 if (_linen_stock < 9 and _lv_wear < 60) else 1
		_produce_stock(_state, _lv, C.GOODS_LINEN, _out_linen)
		_lv["tool_wear"] = mini(_lv_wear + 5 * _out_linen, 100)
		_lv["status"] = "normal"

	# 光村织户资金宽裕时，向城里磨坊/铁匠/行会付常规加工与器具费，避免货币单向沉淀在产区
	if int(_lv["cash"]) > 950:
		_transfer_cash(_lv, _actors[C.ACTOR_KRISTALA_HH], C.VILLAGE_CRAFT_SERVICE_FEE)
	if _day % 3 == 0 and int(_lv["cash"]) > 1300:
		_transfer_cash(_lv, _actors[C.ACTOR_DELA_HH], C.LOOM_REPAIR_SERVICE_FEE)

	# 3.2 翼村：产蜡块 + 木材；工具磨损有钱请城外车场精修，手头紧也能用自产木材应急修补不致永久停产
	var _wv: Dictionary = _actors[C.ACTOR_WING_VILLAGE]
	var _wv_wear: int = int(_wv.get("tool_wear", 0))
	if _wv_wear >= 45 and _get_stock(_wv, C.GOODS_TIMBER) >= 1:
		if int(_wv["cash"]) >= C.VILLAGE_SAFETY_CASH + C.WING_TOOL_REPAIR_FEE:
			_consume_stock(_state, _wv, C.GOODS_TIMBER, 1)
			_transfer_cash(_wv, _actors[C.ACTOR_KRISTALA_DEPOT], C.WING_TOOL_REPAIR_FEE)
			_wv_wear = maxi(_wv_wear - 45, 0)
			_wv["tool_wear"] = _wv_wear
		else:
			_consume_stock(_state, _wv, C.GOODS_TIMBER, 1)
			_wv_wear = maxi(_wv_wear - 32, 0)
			_wv["tool_wear"] = _wv_wear

	if _wv_wear >= 85:
		_wv["status"] = "tool_broken"
	else:
		var _wax_s: int = _get_stock(_wv, C.GOODS_WAX)
		var _tim_s: int = _get_stock(_wv, C.GOODS_TIMBER)
		var _did_work: bool = false
		if _wax_s < 12:
			_produce_stock(_state, _wv, C.GOODS_WAX, 2 if _wax_s < 8 else 1)
			_did_work = true
		if _tim_s < 12:
			_produce_stock(_state, _wv, C.GOODS_TIMBER, 2 if _tim_s < 8 else 1)
			_did_work = true
		if _did_work:
			_wv["tool_wear"] = mini(_wv_wear + 5, 100)
			_wv["status"] = "normal"
		else:
			_wv["status"] = "overstocked"

	if _day % 3 == 2 and int(_wv["cash"]) > 950:
		_transfer_cash(_wv, _actors[C.ACTOR_KRISTALA_DEPOT], C.WING_TOOL_REPAIR_FEE)

	# 3.3 德拉：邻城具备基础面包与木材小额产出，资金宽裕时给克里斯塔拉车场/市民发中转服务费
	var _dhh: Dictionary = _actors[C.ACTOR_DELA_HH]
	if _day % 2 == 0 and _get_stock(_dhh, C.GOODS_BREAD) < 10:
		_produce_stock(_state, _dhh, C.GOODS_BREAD, 1)
	if _day % 3 == 0 and _get_stock(_dhh, C.GOODS_TIMBER) < 9:
		_produce_stock(_state, _dhh, C.GOODS_TIMBER, 1)
	if _day % 4 == 0 and int(_dhh["cash"]) > 1400:
		_transfer_cash(_dhh, _actors[C.ACTOR_KRISTALA_DEPOT], C.DELA_GUILD_UPKEEP_FEE)
	if _day % 4 == 2 and int(_dhh["cash"]) > 1550:
		_transfer_cash(_dhh, _actors[C.ACTOR_KRISTALA_HH], C.DELA_GUILD_UPKEEP_FEE)

	# 3.4 商号伙计与车夫工钱（对齐 v3.0 资金闭环：蓝旗商号盈利后给伙计发工钱回流市民钱包）
	if _day % 3 == 0:
		var _blue: Dictionary = _actors[C.ACTOR_BLUE_BANNER]
		if int(_blue["cash"]) > 850:
			_transfer_cash(_blue, _actors[C.ACTOR_KRISTALA_HH], C.DEPOT_JOB_WORKER_WAGE)
		var _dc: Dictionary = _actors[C.ACTOR_DELA_CARRIER]
		if int(_dc["cash"]) > 900:
			_transfer_cash(_dc, _actors[C.ACTOR_DELA_HH], C.DEPOT_JOB_WORKER_WAGE)


# ------------------------------------------------------------------ Step 4: 本地撮合与供需定价

static func _step4_local_clearing_and_pricing(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]

	# 4.1 商号在当前所在城镇向本地买方真实出货（严格检验买方的需要 / 买得起 / 愿意买）
	for _carrier_id: String in C.CARRIER_ACTORS:
		var _carrier: Dictionary = _actors[_carrier_id]
		var _loc: String = str(_carrier.get("loc", ""))
		if not _nodes.has(_loc):
			continue
		var _node: Dictionary = _nodes[_loc]
		var _liquidating: bool = str(_carrier.get("status", "")) == "liquidating"
		for _uid: String in C.PILOT_GOODS:
			var _avail: int = _get_stock(_carrier, _uid)
			if _avail <= 0:
				continue
			var _ask_price: int = get_node_unit_price(_state, _loc, _uid)
			if _liquidating:
				_ask_price = maxi(int(_ask_price * 86 / 100), 1)
			var _buyers: Array[String] = _get_local_buyers_for(_loc, _uid)
			for _buyer_id: String in _buyers:
				_avail = _get_stock(_carrier, _uid)
				if _avail <= 0:
					break
				var _buyer: Dictionary = _actors[_buyer_id]
				var _buy_qty: int = _compute_buyer_willing_qty(_state, _buyer_id, _buyer, _loc, _uid, _ask_price, _avail)
				if _buy_qty <= 0:
					continue
				var _total_cost: int = _buy_qty * _ask_price
				if _transfer_cash(_buyer, _carrier, _total_cost):
					_move_stock(_carrier, _buyer, _uid, _buy_qty)
					_record_node_traded(_node, _uid, _buy_qty)
					_reduce_need_after_buy(_buyer, _node, _uid, _buy_qty)
		if _liquidating and _get_total_actor_stock(_carrier) <= 0:
			_carrier["status"] = "active"

	# 4.2 同一地点的本地直接撮合（例如光村/翼村之间无直通，但克里斯塔拉内市民若有余粮/余木可给车场）
	var _khh: Dictionary = _actors[C.ACTOR_KRISTALA_HH]
	var _depot: Dictionary = _actors[C.ACTOR_KRISTALA_DEPOT]
	for _uid: String in [C.GOODS_LINEN, C.GOODS_WAX, C.GOODS_TIMBER]:
		if _get_stock(_khh, _uid) >= 4 and _get_stock(_depot, _uid) < 2:
			var _p: int = get_node_unit_price(_state, C.LOC_KRISTALA, _uid)
			if _transfer_cash(_depot, _khh, _p):
				_move_stock(_khh, _depot, _uid, 1)
				_record_node_traded(_nodes[C.LOC_KRISTALA], _uid, 1)

	# 4.3 每日价格发现（一次遍历汇总各地实时库存，避免 O(locations × goods × actors) 重复扫描）
	var _supply_map: Dictionary = {}
	for _loc_init: String in C.PILOT_LOCATIONS:
		_supply_map[_loc_init] = {
			C.GOODS_BREAD: 0,
			C.GOODS_LINEN: 0,
			C.GOODS_WAX: 0,
			C.GOODS_TIMBER: 0,
		}
	for _aid: String in _actors.keys():
		var _a: Dictionary = _actors[_aid]
		var _aloc: String = str(_a.get("loc", ""))
		if not _supply_map.has(_aloc):
			continue
		var _bucket: Dictionary = _supply_map[_aloc]
		var _ast: Dictionary = _a["stock"]
		for _uid: String in C.PILOT_GOODS:
			_bucket[_uid] = int(_bucket[_uid]) + int(_ast.get(_uid, 0))

	for _loc: String in C.PILOT_LOCATIONS:
		var _node: Dictionary = _nodes[_loc]
		var _target_map: Dictionary = C.NODE_TARGET_STOCK[_loc]
		var _buyer_cash: int = _get_location_consumer_cash(_state, _loc)
		var _cash_soft_bp: int = 0
		if _buyer_cash < 500:
			# 居民手头紧：购买力压低成交意愿价
			_cash_soft_bp = -650
		elif _buyer_cash > 1600:
			_cash_soft_bp = 300

		var _loc_supply: Dictionary = _supply_map[_loc]
		var _node_def: Dictionary = _node["deferred_need"]
		var _node_bp: Dictionary = _node["price_bp"]
		var _node_last: Dictionary = _node["last_supply"]
		for _uid: String in C.PILOT_GOODS:
			var _supply: int = int(_loc_supply[_uid])
			_node_last[_uid] = _supply
			var _target: int = int(_target_map[_uid])
			var _deferred: int = int(_node_def[_uid])

			# 基准特产偏置（产区天生成本略低，消费城略高）
			var _base_bp: int = _get_structural_base_bp(_loc, _uid)
			var _supply_bp: int = clampi((_target - _supply) * 420, -2000, 2200)
			var _demand_bp: int = mini(_deferred * 360, 1800)

			# 产区压库且现金吃紧时，主动再降出厂价求变现
			var _glut_cut_bp: int = 0
			if _loc == C.LOC_LIGHT_VILLAGE and _uid == C.GOODS_LINEN and _supply >= 10:
				_glut_cut_bp = -550
			elif _loc == C.LOC_WING_VILLAGE and (_uid == C.GOODS_WAX or _uid == C.GOODS_TIMBER) and _supply >= 10:
				_glut_cut_bp = -500

			var _target_bp: int = clampi(
				_base_bp + _supply_bp + _demand_bp + _cash_soft_bp + _glut_cut_bp,
				C.PRICE_BP_MIN,
				C.PRICE_BP_MAX
			)
			var _cur_bp: int = int(_node_bp[_uid])
			var _step_delta: int = clampi(_target_bp - _cur_bp, -C.PRICE_BP_MAX_DAILY_STEP, C.PRICE_BP_MAX_DAILY_STEP)
			_node_bp[_uid] = clampi(_cur_bp + _step_delta, C.PRICE_BP_MIN, C.PRICE_BP_MAX)


static func _get_structural_base_bp(_loc: String, _uid: String) -> int:
	if _loc == C.LOC_LIGHT_VILLAGE and (_uid == C.GOODS_LINEN or _uid == C.GOODS_BREAD):
		return 9000
	if _loc == C.LOC_WING_VILLAGE and (_uid == C.GOODS_WAX or _uid == C.GOODS_TIMBER):
		return 9000
	if _loc == C.LOC_KRISTALA and _uid == C.GOODS_LINEN:
		return 10600
	if _loc == C.LOC_DELA and (_uid == C.GOODS_LINEN or _uid == C.GOODS_WAX):
		return 10300
	return C.BP_ONE


# 三层需求核心判定：需要（Need）× 买得起（Affordability）× 愿意买（Willingness）
static func _compute_buyer_willing_qty(
	_state: Dictionary, _buyer_id: String, _buyer: Dictionary,
	_loc: String, _uid: String, _unit_price: int, _max_avail: int
) -> int:
	if _unit_price <= 0 or _max_avail <= 0:
		return 0
	var _cash: int = int(_buyer.get("cash", 0))
	var _stock_now: int = _get_stock(_buyer, _uid)
	var _ref: int = int(C.REF_PRICE.get(_uid, 100))
	var _deferred: int = int(_state["nodes"][_loc]["deferred_need"].get(_uid, 0))

	# 1) 需要层（Need）：确定期望补货量
	var _want: int = 0
	var _safety_cash: int = C.HH_KRISTALA_SAFETY_CASH
	var _willing_bp: int = 11200

	if _buyer_id == C.ACTOR_KRISTALA_DEPOT:
		_safety_cash = C.DEPOT_SAFETY_CASH
		var _backlog: int = int(_buyer.get("backlog", 0))
		if _uid == C.GOODS_LINEN:
			_want = maxi(2 + mini(_backlog, 2) - _stock_now, 0)
		elif _uid == C.GOODS_WAX or _uid == C.GOODS_TIMBER:
			_want = maxi(2 + mini(_backlog, 1) - _stock_now, 0)
		_willing_bp = 12200 + mini(_backlog * 400, 1300)
	elif _buyer_id == C.ACTOR_KRISTALA_HH or _buyer_id == C.ACTOR_DELA_HH:
		_safety_cash = C.HH_KRISTALA_SAFETY_CASH if _buyer_id == C.ACTOR_KRISTALA_HH else C.HH_DELA_SAFETY_CASH
		var _target_hold: int = 4 if _uid == C.GOODS_BREAD else 3
		_want = maxi(_target_hold + mini(_deferred, 2) - _stock_now, 0)
		if _uid == C.GOODS_BREAD:
			# 口粮刚需：只要买得起，即便涨价也会先买 1~2 份保命
			_safety_cash = 0
			_willing_bp = C.PRICE_BP_MAX
		else:
			# 非口粮：结合被压抑需求与手头宽裕程度决定意愿上限
			_willing_bp = 11000 + mini(_deferred * 350, 1500)
			if _cash < _safety_cash + 220:
				_willing_bp -= 900
	elif _buyer_id == C.ACTOR_LIGHT_VILLAGE:
		_safety_cash = C.VILLAGE_SAFETY_CASH
		if _uid == C.GOODS_TIMBER or _uid == C.GOODS_WAX:
			var _need_cap: int = 3 if int(_buyer.get("tool_wear", 0)) >= 35 else 2
			_want = maxi(_need_cap - _stock_now, 0)
			_willing_bp = 12400 if int(_buyer.get("tool_wear", 0)) >= 50 else 11200
	elif _buyer_id == C.ACTOR_WING_VILLAGE:
		_safety_cash = C.VILLAGE_SAFETY_CASH
		if _uid == C.GOODS_BREAD:
			_safety_cash = 40
			_want = maxi(4 - _stock_now, 0)
			_willing_bp = C.PRICE_BP_MAX
		elif _uid == C.GOODS_LINEN:
			_want = maxi(3 - _stock_now, 0)
			_willing_bp = 11400

	if _want <= 0:
		return 0

	# 2) 愿意买层（Willingness）：超出心理价位则暂缓或减量
	var _willing_price: int = int(round(float(_ref) * float(_willing_bp) / float(C.BP_ONE)))
	if _unit_price > _willing_price:
		return 0

	# 3) 买得起层（Affordability）：留出安全垫现金后能买几件
	var _spendable: int = maxi(_cash - _safety_cash, 0)
	var _afford: int = _spendable / _unit_price
	if _afford <= 0:
		return 0

	return mini(mini(_want, _afford), _max_avail)


# ------------------------------------------------------------------ Step 5: 商人自主经营

static func _step5_autonomous_merchants(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _modes: Dictionary = _state["stats"]["carrier_modes"]

	for _carrier_id: String in C.CARRIER_ACTORS:
		var _carrier: Dictionary = _actors[_carrier_id]

		# 若该商号已有货物在途，本轮等待到货（单车队不影分身）
		if _has_in_transit(_state, _carrier_id):
			continue

		# 5.1 车轴磨损大修判定：真掏钱给大车场，没钱修则先清仓或停运
		var _wear: int = int(_carrier.get("cart_wear", 0))
		if _wear >= C.CART_REPAIR_TRIGGER_WEAR:
			if int(_carrier["cash"]) >= C.CART_REPAIR_FEE:
				_transfer_cash(_carrier, _actors[C.ACTOR_KRISTALA_DEPOT], C.CART_REPAIR_FEE)
				_carrier["cart_wear"] = maxi(_wear - 48, 0)
				_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"] = mini(int(_actors[C.ACTOR_KRISTALA_DEPOT]["backlog"]) + 1, 8)
				_carrier["status"] = "repairing"
				_modes["repair"] = int(_modes.get("repair", 0)) + 1
				_push_rumor(_state, _day, _carrier_id, C.LOC_KRISTALA,
					"%s车轴磨得厉害，停在克里斯塔拉大车场修车。" % _get_carrier_name(_carrier_id))
				continue
			else:
				# 钱不够修车：手里有货就折价清仓换现金，没货就停运
				if _get_total_actor_stock(_carrier) > 0:
					_carrier["status"] = "liquidating"
					_modes["liquidate"] = int(_modes.get("liquidate", 0)) + 1
				else:
					_carrier["status"] = "paused"
					_carrier["idle_days"] = int(_carrier.get("idle_days", 0)) + 1
					_modes["pause"] = int(_modes.get("pause", 0)) + 1
				continue

		# 5.2 如果手里压着未卖掉的库存且现金吃紧，优先折价清仓回笼本钱
		var _held_total: int = _get_total_actor_stock(_carrier)
		var _safety: int = int(_carrier.get("safety_cash", 260))
		if _held_total >= 2 and int(_carrier["cash"]) < _safety:
			_carrier["status"] = "liquidating"
			_modes["liquidate"] = int(_modes.get("liquidate", 0)) + 1
			_push_rumor(_state, _day, _carrier_id, str(_carrier.get("loc", C.LOC_KRISTALA)),
				"%s手头本钱吃紧，正在%s降价清仓回笼现金。" % [
					_get_carrier_name(_carrier_id),
					_get_loc_name(str(_carrier.get("loc", C.LOC_KRISTALA)))
				])
			continue

		# 5.3 若手里已有 1 件以上旧货，先评估直接运往出价最高的城/村脱手
		if _held_total > 0:
			var _carry_uid: String = _pick_largest_stock_uid(_carrier)
			var _carry_qty: int = _get_stock(_carrier, _carry_uid)
			var _cur_loc: String = str(_carrier.get("loc", C.LOC_KRISTALA))
			var _best_dest: String = _pick_best_sell_destination(_state, _cur_loc, _carry_uid)
			if _best_dest != "" and _best_dest != _cur_loc:
				var _days: int = _get_route_days(_cur_loc, _best_dest)
				var _porter_fee: int = _carry_qty * (_get_porter_unit_fee(_days))
				if int(_carrier["cash"]) >= _porter_fee:
					_dispatch_transit(_state, _carrier_id, _carrier, _cur_loc, _best_dest, _carry_uid, _carry_qty, _days, _porter_fee, _day)
					continue

		# 5.4 扫描全部可达商路（起点产区 → 终点买方），择优发车
		var _plan: Dictionary = _evaluate_best_trade_route(_state, _carrier_id, _carrier)
		if _plan.is_empty():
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
		var _unit_outlay: int = _buy_price + _unit_porter
		var _avail_qty: int = int(_plan["avail_qty"])
		var _cap: int = int(_carrier.get("capacity", 4))

		# 现金安全垫决定：满载发车 vs 缩量周转
		var _cash_now: int = int(_carrier["cash"])
		var _budget_full: int = maxi(_cash_now - _safety, 0)
		var _qty: int = mini(mini(_avail_qty, _cap), _budget_full / _unit_outlay)
		var _is_reduced: bool = false
		if _qty <= 0:
			# 动用部分安全垫做 1~2 件小单周转（但至少保留 80 德里底线）
			var _tight_budget: int = maxi(_cash_now - 80, 0)
			_qty = mini(mini(_avail_qty, 2), _tight_budget / _unit_outlay)
			_is_reduced = _qty > 0

		if _qty <= 0:
			_carrier["status"] = "paused"
			_carrier["idle_days"] = int(_carrier.get("idle_days", 0)) + 1
			_modes["pause"] = int(_modes.get("pause", 0)) + 1
			continue

		# 真实向产区/卖方买货（钱直接转入产区钱包）
		var _seller: Dictionary = _actors[_from_actor_id]
		var _goods_cost: int = _qty * _buy_price
		var _porter_total: int = _qty * _unit_porter
		if not _transfer_cash(_carrier, _seller, _goods_cost):
			_carrier["status"] = "paused"
			_modes["pause"] = int(_modes.get("pause", 0)) + 1
			continue
		_move_stock(_seller, _carrier, _uid, _qty)

		# 记录是否发生了改线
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

		_dispatch_transit(_state, _carrier_id, _carrier, _from_loc, _to_loc, _uid, _qty, _days, _porter_total, _day)


static func _dispatch_transit(
	_state: Dictionary, _carrier_id: String, _carrier: Dictionary,
	_from_loc: String, _to_loc: String, _uid: String, _qty: int,
	_days: int, _porter_fee: int, _day: int
) -> void:
	# 搬运费拆为出发装车费（立付起点或最近城镇居民）+ 到货卸车费（进在途托管池）
	var _actual_porter: int = mini(_porter_fee, int(_carrier["cash"]))
	var _half_load: int = _actual_porter / 2
	var _half_unload: int = _actual_porter - _half_load
	if _half_load > 0:
		var _load_hh: String = C.ACTOR_DELA_HH if _from_loc == C.LOC_DELA else C.ACTOR_KRISTALA_HH
		_transfer_cash(_carrier, _state["actors"][_load_hh], _half_load)
	if _half_unload > 0:
		_carrier["cash"] = int(_carrier["cash"]) - _half_unload
		_state["escrow_cash"] = int(_state.get("escrow_cash", 0)) + _half_unload

	_move_stock_out_only(_carrier, _uid, _qty)
	_carrier["cart_wear"] = mini(int(_carrier.get("cart_wear", 0)) + C.CART_WEAR_PER_TRIP, 100)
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


static func _evaluate_best_trade_route(_state: Dictionary, _carrier_id: String, _carrier: Dictionary) -> Dictionary:
	var _actors: Dictionary = _state["actors"]
	var _min_margin: int = int(_carrier.get("min_margin", 10))
	var _best: Dictionary = {}
	var _best_score: int = -999999

	# 候选货源主体（只从有真实余货的主体进货，保证产区留出自身最低周转底量）
	for _src: Dictionary in C.ROUTE_SOURCES:
		var _src_actor_id: String = str(_src["actor"])
		var _src_loc: String = str(_src["loc"])
		var _seller: Dictionary = _actors[_src_actor_id]
		var _keep: int = int(_src["keep"])
		for _uid: String in _src["goods"]:
			var _avail: int = maxi(_get_stock(_seller, _uid) - _keep, 0)
			if _avail <= 0:
				continue
			var _buy_price: int = get_node_unit_price(_state, _src_loc, _uid)
			for _dest_loc: String in C.PILOT_LOCATIONS:
				if _dest_loc == _src_loc:
					continue
				if not _has_willing_buyer_at(_state, _dest_loc, _uid):
					continue
				var _days: int = _get_route_days(_src_loc, _dest_loc)
				var _sell_price: int = get_node_unit_price(_state, _dest_loc, _uid)
				var _porter: int = _get_porter_unit_fee(_days)
				# 德拉商队偏好跨城或大差价，蓝旗偏好克里斯塔拉周边短线
				var _wear_est: int = 8 if _days <= 2 else 12
				var _margin: int = _sell_price - _buy_price - _porter - _wear_est
				if _margin < _min_margin:
					continue
				var _urgency_bonus: int = mini(int(_state["nodes"][_dest_loc]["deferred_need"].get(_uid, 0)) * 8, 40)
				var _home_bonus: int = 0
				if _carrier_id == C.ACTOR_BLUE_BANNER and _dest_loc == C.LOC_KRISTALA:
					_home_bonus = 6
				elif _carrier_id == C.ACTOR_DELA_CARRIER and _dest_loc == C.LOC_DELA:
					_home_bonus = 6
				# 按本金回报率（ROI）叠加缺货紧迫度评分，避免单价高的布永远压死低单价刚需（蜡/木/粮）
				var _roi: int = int(_margin * 100 / maxi(_buy_price, 1))
				var _score: int = _roi * mini(_avail, 4) + _urgency_bonus + _home_bonus
				if _score > _best_score:
					_best_score = _score
					_best = {
						"from_actor": _src_actor_id,
						"from_loc": _src_loc,
						"to_loc": _dest_loc,
						"goods_uid": _uid,
						"buy_price": _buy_price,
						"sell_price": _sell_price,
						"days": _days,
						"avail_qty": _avail,
						"margin": _margin,
					}
	return _best


# ------------------------------------------------------------------ Step 6: 自然机会与可读传闻

static func _step6_update_offers_and_rumors(_state: Dictionary, _day: int) -> void:
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]
	var _depot: Dictionary = _actors[C.ACTOR_KRISTALA_DEPOT]
	var _blue: Dictionary = _actors[C.ACTOR_BLUE_BANNER]
	var _lv: Dictionary = _actors[C.ACTOR_LIGHT_VILLAGE]

	# 自然衍生机会 1：大车场缺布缺蜡停修 + 蓝旗现金偏紧/停修 → 生成真实分单（对应 v3.1 阿岚场景）
	var _depot_short_linen: bool = int(_depot.get("backlog", 0)) >= 2 and _get_stock(_depot, C.GOODS_LINEN) < 2
	var _blue_stressed: bool = str(_blue.get("status", "")) in ["tight_cash", "repairing", "paused", "liquidating"]
	if _depot_short_linen and _blue_stressed and not _has_offer_kind(_state, "kristala_canopy_split"):
		var _seq: int = int(_state.get("next_seq", 1))
		_state["next_seq"] = _seq + 1
		var _linen_p: int = get_node_unit_price(_state, C.LOC_KRISTALA, C.GOODS_LINEN)
		var _wax_p: int = get_node_unit_price(_state, C.LOC_KRISTALA, C.GOODS_WAX)
		_append_offer(_state, {
			"id": "off_%d" % _seq,
			"kind": "kristala_canopy_split",
			"loc": C.LOC_KRISTALA,
			"buyer_actor": C.ACTOR_KRISTALA_DEPOT,
			"partner_actor": C.ACTOR_BLUE_BANNER,
			"need": {C.GOODS_LINEN: 2, C.GOODS_WAX: 1},
			"unit_offer": {C.GOODS_LINEN: _linen_p + 12, C.GOODS_WAX: _wax_p + 8},
			"created_day": _day,
			"expire_day": _day + C.OFFER_TTL_DAYS,
		})
		_push_rumor(_state, _day, "depot_shortage", C.LOC_KRISTALA,
			"克里斯塔拉城外大车场缺亚麻布和蜡块修篷，蓝旗商号眼下周转偏紧。")

	# 自然衍生机会 2：光村压库降价清仓 → 面向长途行商的低价窗口
	var _lv_linen_bp: int = int(_nodes[C.LOC_LIGHT_VILLAGE]["price_bp"].get(C.GOODS_LINEN, C.BP_ONE))
	if _get_stock(_lv, C.GOODS_LINEN) >= 10 and _lv_linen_bp <= 8800 and not _has_offer_kind(_state, "light_village_clearance"):
		var _seq2: int = int(_state.get("next_seq", 1))
		_state["next_seq"] = _seq2 + 1
		_append_offer(_state, {
			"id": "off_%d" % _seq2,
			"kind": "light_village_clearance",
			"loc": C.LOC_LIGHT_VILLAGE,
			"seller_actor": C.ACTOR_LIGHT_VILLAGE,
			"goods_uid": C.GOODS_LINEN,
			"qty": mini(_get_stock(_lv, C.GOODS_LINEN) - 4, 4),
			"unit_price": get_node_unit_price(_state, C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN),
			"created_day": _day,
			"expire_day": _day + C.OFFER_TTL_DAYS,
		})
		_push_rumor(_state, _day, "lv_glut", C.LOC_KRISTALA,
			"光村织布积了不少货，这两天出厂价压得比往常低。")

	# 常规行情传闻（每 3 天按克里斯塔拉/德拉最显眼的涨跌发 1 句，去重不刷屏）
	if _day % 3 == 0:
		for _city: String in C.BRIDGE_CITY_LOCATIONS:
			var _hot: Dictionary = _find_strongest_price_signal(_state, _city)
			if _hot.is_empty():
				continue
			var _uid: String = str(_hot["uid"])
			var _bp: int = int(_hot["bp"])
			var _cname: String = _get_loc_name(_city)
			var _gname: String = str(C.GOODS_LABEL.get(_uid, _uid))
			if _bp >= 11000:
				_push_rumor(_state, _day, "high_%s_%s" % [_city, _uid], _city,
					"%s这几天%s吃紧，市面卖价比平时俏不少。" % [_cname, _gname])
			elif _bp <= 9100:
				_push_rumor(_state, _day, "low_%s_%s" % [_city, _uid], _city,
					"%s的%s货头宽裕，铺子里价钱松动了不少。" % [_cname, _gname])


# ------------------------------------------------------------------ Phase 1 只读桥接与查询 API

# 返回试点城市某商品的后台价格压力倍率（用于 EconomyPriceUtils 只读桥接）。
# 未激活、非试点城或非 4 种核心商品时严格返回 1.0，零副作用。
static func get_price_bridge_ratio(_location_code: String, _goods_uid: String) -> float:
	if not has_active_state():
		return 1.0
	if not (_location_code in C.BRIDGE_CITY_LOCATIONS):
		return 1.0
	if not (_goods_uid in C.PILOT_GOODS):
		return 1.0
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _nodes = _state.get("nodes")
	if not (_nodes is Dictionary) or not _nodes.has(_location_code):
		return 1.0
	var _node: Dictionary = _nodes[_location_code]
	var _price_bp_map = _node.get("price_bp")
	if not (_price_bp_map is Dictionary):
		return 1.0
	var _bp: int = int(_price_bp_map.get(_goods_uid, C.BP_ONE))
	var _base_bp: int = _get_structural_base_bp(_location_code, _goods_uid)
	if _base_bp <= 0:
		return 1.0
	# 用相对结构基准的偏离度作为平滑倍率，避免与原版特产折扣重复叠加
	var _ratio: float = float(_bp) / float(_base_bp)
	return clampf(_ratio, C.BRIDGE_RATIO_MIN, C.BRIDGE_RATIO_MAX)


# 供告示牌传闻区（EconomyBountyUtils.get_notice_lines）读取 0~1 条最相关的实时市场传闻
static func get_top_rumor_for_location(_location_code: String) -> String:
	if not has_active_state():
		return ""
	if not (_location_code in C.PILOT_LOCATIONS):
		return ""
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _ring = _state.get("rumor_ring")
	if not (_ring is Array) or _ring.is_empty():
		return ""
	# 优先找直接提到本城/本村的最新一条
	for _i in range(_ring.size() - 1, -1, -1):
		var _r = _ring[_i]
		if _r is Dictionary and str(_r.get("loc", "")) == _location_code:
			var _txt: String = str(_r.get("text", ""))
			if _txt != "":
				return _txt
	# 次选返回区域内最新一条
	var _last = _ring[_ring.size() - 1]
	if _last is Dictionary:
		return str(_last.get("text", ""))
	return ""


# 查询某节点某商品当前后台批发单价（整数德里）
static func get_node_unit_price(_state: Dictionary, _loc: String, _uid: String) -> int:
	var _ref: int = int(C.REF_PRICE.get(_uid, 100))
	var _bp: int = int(_state["nodes"][_loc]["price_bp"].get(_uid, C.BP_ONE))
	return maxi(int(round(float(_ref) * float(_bp) / float(C.BP_ONE))), 1)


# ------------------------------------------------------------------ 守恒校验器（Invariant Checks）

# 当前后台闭环内总现金 = 全部主体现金之和 + 在途托管现金
static func get_total_cash(_state: Dictionary) -> int:
	var _sum: int = int(_state.get("escrow_cash", 0))
	var _actors: Dictionary = _state.get("actors", {})
	for _id: String in _actors.keys():
		var _a = _actors[_id]
		if _a is Dictionary:
			_sum += int(_a.get("cash", 0))
	return _sum


# 当前后台闭环内全量商品库存 = 主体库存 + 在途货物
static func get_total_goods(_state: Dictionary) -> Dictionary:
	var _sum: Dictionary = _make_zero_stock()
	var _actors: Dictionary = _state.get("actors", {})
	for _id: String in _actors.keys():
		var _a = _actors[_id]
		if _a is Dictionary:
			var _st: Dictionary = _a.get("stock", {})
			for _uid: String in C.PILOT_GOODS:
				_sum[_uid] = int(_sum[_uid]) + int(_st.get(_uid, 0))
	for _tr in _state.get("in_transit", []):
		if _tr is Dictionary:
			var _uid: String = str(_tr.get("goods_uid", ""))
			if _sum.has(_uid):
				_sum[_uid] = int(_sum[_uid]) + int(_tr.get("qty", 0))
	return _sum


# 严格校验资金守恒 + 货物守恒 + 非负约束。返回 {"ok": bool, "cash_diff": int, "goods_diff": Dictionary, "negatives": Array}
static func verify_invariants(_state: Dictionary) -> Dictionary:
	var _initial_cash: int = int(_state.get("invariant_initial_cash", 0))
	var _player_net_out: int = int(_state.get("player_net_cash_out", 0))
	var _now_cash: int = get_total_cash(_state)
	var _cash_diff: int = (_now_cash - _player_net_out) - _initial_cash

	var _stats: Dictionary = _state.get("stats", {})
	var _init_goods: Dictionary = _stats.get("initial_goods", _make_zero_stock())
	var _produced: Dictionary = _stats.get("produced", _make_zero_stock())
	var _consumed: Dictionary = _stats.get("consumed", _make_zero_stock())
	var _player_sold: Dictionary = _stats.get("player_net_sold", _make_zero_stock())
	var _now_goods: Dictionary = get_total_goods(_state)

	var _goods_diff: Dictionary = {}
	var _goods_ok: bool = true
	for _uid: String in C.PILOT_GOODS:
		var _expected: int = int(_init_goods.get(_uid, 0)) + int(_produced.get(_uid, 0)) \
			- int(_consumed.get(_uid, 0)) + int(_player_sold.get(_uid, 0))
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
		for _uid: String in C.PILOT_GOODS:
			if int(_st.get(_uid, 0)) < 0:
				_negatives.append("%s.stock.%s" % [_id, _uid])

	return {
		"ok": _cash_diff == 0 and _goods_ok and _negatives.is_empty(),
		"cash_diff": _cash_diff,
		"goods_diff": _goods_diff,
		"negatives": _negatives,
	}


# ------------------------------------------------------------------ 内部工具函数

static func _transfer_cash(_from: Dictionary, _to: Dictionary, _amount: int) -> bool:
	if _amount <= 0:
		return false
	var _bal: int = int(_from.get("cash", 0))
	if _bal < _amount:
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
	for _uid: String in C.PILOT_GOODS:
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


static func _get_local_buyers_for(_loc: String, _uid: String) -> Array[String]:
	if _loc == C.LOC_KRISTALA:
		if _uid == C.GOODS_LINEN or _uid == C.GOODS_WAX or _uid == C.GOODS_TIMBER:
			return C.LOCAL_BUYERS_KRISTALA_CRAFT
		return C.LOCAL_BUYERS_KRISTALA_FOOD
	if _loc == C.LOC_DELA:
		return C.LOCAL_BUYERS_DELA
	if _loc == C.LOC_LIGHT_VILLAGE:
		return C.LOCAL_BUYERS_LIGHT
	if _loc == C.LOC_WING_VILLAGE:
		return C.LOCAL_BUYERS_WING
	return []


static func _has_willing_buyer_at(_state: Dictionary, _loc: String, _uid: String) -> bool:
	var _actors: Dictionary = _state["actors"]
	var _price: int = get_node_unit_price(_state, _loc, _uid)
	for _buyer_id: String in _get_local_buyers_for(_loc, _uid):
		if _compute_buyer_willing_qty(_state, _buyer_id, _actors[_buyer_id], _loc, _uid, _price, 1) > 0:
			return true
	return false


static func _get_location_available_supply(_state: Dictionary, _loc: String, _uid: String) -> int:
	var _sum: int = 0
	var _actors: Dictionary = _state["actors"]
	for _id: String in _actors.keys():
		var _a: Dictionary = _actors[_id]
		if str(_a.get("loc", "")) == _loc:
			_sum += _get_stock(_a, _uid)
	return _sum


static func _get_location_consumer_cash(_state: Dictionary, _loc: String) -> int:
	var _actors: Dictionary = _state["actors"]
	if _loc == C.LOC_KRISTALA:
		return int(_actors[C.ACTOR_KRISTALA_HH]["cash"]) + int(_actors[C.ACTOR_KRISTALA_DEPOT]["cash"]) / 2
	if _loc == C.LOC_DELA:
		return int(_actors[C.ACTOR_DELA_HH]["cash"])
	if _loc == C.LOC_LIGHT_VILLAGE:
		return int(_actors[C.ACTOR_LIGHT_VILLAGE]["cash"])
	if _loc == C.LOC_WING_VILLAGE:
		return int(_actors[C.ACTOR_WING_VILLAGE]["cash"])
	return 1000


static func _has_in_transit(_state: Dictionary, _carrier_id: String) -> bool:
	for _tr in _state.get("in_transit", []):
		if _tr is Dictionary and str(_tr.get("actor", "")) == _carrier_id:
			return true
	return false


static func _pick_largest_stock_uid(_actor: Dictionary) -> String:
	var _best_uid: String = ""
	var _best_qty: int = 0
	for _uid: String in C.PILOT_GOODS:
		var _q: int = _get_stock(_actor, _uid)
		if _q > _best_qty:
			_best_qty = _q
			_best_uid = _uid
	return _best_uid


static func _pick_best_sell_destination(_state: Dictionary, _from_loc: String, _uid: String) -> String:
	var _best_loc: String = ""
	var _best_net: int = -999999
	for _loc: String in C.PILOT_LOCATIONS:
		if _loc == _from_loc:
			continue
		if not _has_willing_buyer_at(_state, _loc, _uid):
			continue
		var _days: int = _get_route_days(_from_loc, _loc)
		var _net: int = get_node_unit_price(_state, _loc, _uid) - _get_porter_unit_fee(_days)
		if _net > _best_net:
			_best_net = _net
			_best_loc = _loc
	return _best_loc


static func _get_route_days(_from_loc: String, _to_loc: String) -> int:
	var _row = C.ROUTE_DAYS.get(_from_loc)
	if _row is Dictionary:
		return int(_row.get(_to_loc, 2))
	return 2


static func _get_porter_unit_fee(_days: int) -> int:
	return C.PORTER_WAGE_PER_UNIT_SHORT if _days <= 2 else C.PORTER_WAGE_PER_UNIT_LONG


static func _has_offer_kind(_state: Dictionary, _kind: String) -> bool:
	for _o in _state.get("offers", []):
		if _o is Dictionary and str(_o.get("kind", "")) == _kind:
			return true
	return false


static func _append_offer(_state: Dictionary, _offer: Dictionary) -> void:
	var _offers: Array = _state["offers"]
	_offers.append(_offer)
	while _offers.size() > C.MAX_ACTIVE_OFFERS:
		_offers.pop_front()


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
	for _uid: String in C.PILOT_GOODS:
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
	if _carrier_id == C.ACTOR_BLUE_BANNER:
		return "蓝旗商号"
	if _carrier_id == C.ACTOR_DELA_CARRIER:
		return "德拉商队"
	return _carrier_id


static func _get_loc_name(_loc: String) -> String:
	return str(C.LOCATION_LABEL.get(_loc, _loc))
