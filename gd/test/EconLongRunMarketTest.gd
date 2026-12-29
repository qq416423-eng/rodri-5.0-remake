extends Node

var _pass: int = 0
var _fail: int = 0

func _check(label: String, cond: bool, extra: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS ", label, (" " + extra) if not extra.is_empty() else "")
	else:
		_fail += 1
		print("  FAIL ", label, (" " + extra) if not extra.is_empty() else "")


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	var hero = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	hero.name = "长跑测试"
	WSData.init_player(hero)
	WSData.update_money(20000, false)
	WSData.economy_data = {}
	WSData.system_counter = 1

	# 1. 180 天真实后台市场长周期演化测试
	var st: Dictionary = EconomyMarketBgUtils.reset_state(1, "default")
	for d in range(2, 182):
		WSData.system_counter = d
		EconomyMarketBgUtils.on_day_pass()

	var city_cashes: Array = []
	var alive_carriers: int = 0
	var pegged_quotes: int = 0
	var total_quotes: int = 0
	for cid in EconomyMarketBgConstants.CITY_LOCATIONS:
		var aid: String = str(EconomyMarketBgConstants.NODE_PRIMARY_ACTOR.get(cid, ""))
		if st.actors.has(aid):
			city_cashes.append(int(st.actors[aid].get("cash", 0)))
		var node: Dictionary = st.nodes.get(cid, {})
		var bp_map: Dictionary = node.get("price_bp", {})
		for uid in EconomyMarketBgConstants.CORE_GOODS:
			total_quotes += 1
			var bp: int = int(bp_map.get(uid, 10000))
			if bp <= EconomyMarketBgConstants.PRICE_BP_MIN or bp >= EconomyMarketBgConstants.PRICE_BP_MAX:
				pegged_quotes += 1
	for aid in st.actors.keys():
		var a: Dictionary = st.actors[aid]
		if aid in EconomyMarketBgConstants.CARRIER_ACTORS and str(a.get("status", "")) != "suspended_exit":
			alive_carriers += 1
	city_cashes.sort()
	var min_city_cash: int = city_cashes[0] if not city_cashes.is_empty() else 0
	var median_city_cash: int = city_cashes[city_cashes.size() / 2] if not city_cashes.is_empty() else 0
	_check("180天演化所有城市现金未归零死锁", min_city_cash > 0, "min=%d median=%d" % [min_city_cash, median_city_cash])
	_check("180天演化NPC车行保持运转未全灭", alive_carriers > 0, "alive=%d" % alive_carriers)
	_check("180天演化市场价格未全线锁死极值", pegged_quotes < total_quotes, "pegged=%d/%d" % [pegged_quotes, total_quotes])

	# 2. 设施快售每日递减（防无限凭空印钱）
	EconomyFacilityAutoUtils.reset_state()
	var r1 := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 10.0}, 1, 0.0)
	var _r2 := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 10.0}, 1, 0.0)
	var _r3 := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 10.0}, 1, 0.0)
	var r4 := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 10.0}, 1, 0.0)
	_check("设施快售第4单起触发递减收益防止无限印钱", r1.ok and r4.ok and int(r4.gross_payout) < int(r1.gross_payout), "r1=%d r4=%d" % [int(r1.gross_payout), int(r4.gross_payout)])

	# 3. 杂货铺交易阻尼隔日50%衰减（防跨日零点套利）
	var loc := EconomyMarketBgConstants.LOC_KRISTALA
	var act: Dictionary = st.actors[EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[loc]]
	var nd: Dictionary = st.nodes[loc]
	EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st, loc, act, nd, {}, {EconomyMarketBgConstants.GOODS_WAX: 4}, 181)
	EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st, loc, act, nd, {}, {}, 182)
	var dpt_net: int = int(EconomyStage2MarketUtils._ensure_rt(st).get("dpt", {}).get("net_buy", {}).get(loc, {}).get(EconomyMarketBgConstants.GOODS_WAX, 0))
	_check("交易阻尼次日保留50%热度不瞬间清零", dpt_net == 2, "carried_net=%d" % dpt_net)

	# 4. 商队三档策略切换与车队规模边际管理费递增
	var c1 := EconomySelfCaravanUtils.create_hired_caravan(st, {"origin_loc": loc, "dest_loc": EconomyMarketBgConstants.CITY_LOCATIONS[0], "goods_uid": EconomyMarketBgConstants.GOODS_WAX, "working_cash": 300, "leader_name": "熟路车夫"})
	var c2 := EconomySelfCaravanUtils.create_hired_caravan(st, {"origin_loc": loc, "dest_loc": EconomyMarketBgConstants.CITY_LOCATIONS[0], "goods_uid": EconomyMarketBgConstants.GOODS_WAX, "working_cash": 300, "leader_name": "熟路车夫"})
	var m2: float = EconomySelfCaravanUtils.get_fleet_overhead_multiplier(st)
	var c3 := EconomySelfCaravanUtils.create_hired_caravan(st, {"origin_loc": loc, "dest_loc": EconomyMarketBgConstants.CITY_LOCATIONS[0], "goods_uid": EconomyMarketBgConstants.GOODS_WAX, "working_cash": 300, "leader_name": "熟路车夫"})
	var m3: float = EconomySelfCaravanUtils.get_fleet_overhead_multiplier(st)
	var dir_res := EconomySelfCaravanUtils.set_caravan_directive(st, str(c1.get("caravan", {}).get("caravan_id", "")), "express_sprint")
	_check("多商队边际管理费随规模递增", c1.ok and c2.ok and c3.ok and m3 > m2, "m2=%.2f m3=%.2f" % [m2, m3])
	_check("商队可切换急行抢市策略", dir_res.ok and str(dir_res.get("directive", "")) == "express_sprint")

	# 5. 地方托管30天自动续签
	var evo := EconomyLocalEvolutionUtils.ensure_evolution_state(st)
	if not evo.has("active_delegations"): evo["active_delegations"] = {}
	evo["active_delegations"][loc] = {
		"active": true, "budget": 400, "cash": 120, "spent": 280, "earned": 320,
		"days_left": 1, "days_run": 29, "created_day": 150, "auto_renew": false,
	}
	EconomyLocalEvolutionUtils.set_delegation_auto_renew(st, loc, true)
	EconomyLocalEvolutionUtils.on_day_pass(st, 183)
	var del_after: Dictionary = evo["active_delegations"][loc]
	_check("地方托管到期开启auto_renew自动续签30天", bool(del_after.get("active", false)) and int(del_after.get("renewed_count", 0)) == 1 and int(del_after.get("days_left", 0)) == 30)

	# 6. 墨言军情预警 & 一键批量调度
	EconomyMoyanCommandUtils.set_moyan_status(st, true)
	var alerts := EconomyMoyanCommandUtils.collect_tactical_alerts(st)
	_check("墨言军情扫描器可正常产出结构化预警列表", alerts is Array)
	var batch := EconomyMoyanCommandUtils.dispatch_batch_order("recall_low_supply", st)
	_check("墨言一键批量调度返回完整中文反馈", batch.has("summary") and not str(batch.summary).is_empty())

	print("LONG_RUN_MARKET pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
