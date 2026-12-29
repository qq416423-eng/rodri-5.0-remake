extends Node

const P = preload("res://gd/util/EconomyPartnershipUtils.gd")

var _pass: int = 0
var _fail: int = 0

func _check(label: String, cond: bool, extra: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS ", label, (" " + extra) if not extra.is_empty() else "")
	else:
		_fail += 1
		print("  FAIL ", label, (" " + extra) if not extra.is_empty() else "")


func _measure_market_health(st: Dictionary) -> Dictionary:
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
	for aid in EconomyMarketBgConstants.CARRIER_ACTORS:
		if st.actors.has(aid) and str(st.actors[aid].get("status", "")) != "suspended_exit":
			alive_carriers += 1
	city_cashes.sort()
	var min_city_cash: int = city_cashes[0] if not city_cashes.is_empty() else 0
	var median_city_cash: int = city_cashes[city_cashes.size() / 2] if not city_cashes.is_empty() else 0
	var pegged_ratio: float = float(pegged_quotes) / float(maxi(1, total_quotes))
	return {
		"min_city_cash": min_city_cash,
		"median_city_cash": median_city_cash,
		"alive_carriers": alive_carriers,
		"total_carriers": EconomyMarketBgConstants.CARRIER_ACTORS.size(),
		"pegged_quotes": pegged_quotes,
		"total_quotes": total_quotes,
		"pegged_ratio": pegged_ratio,
		"inv": EconomyMarketBgUtils.verify_invariants(st), "invariants_ok": bool(EconomyMarketBgUtils.verify_invariants(st).get("ok", false)),
	}


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	var hero = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	hero.name = "长跑测试"
	WSData.init_player(hero)
	WSData.update_money(20000, false)
	WSData.economy_data = {}
	WSData.system_counter = 1

	# 1. 场景A：365天零干预自然演化压力测试
	var st_a: Dictionary = EconomyMarketBgUtils.reset_state(1, "default")
	for d in range(2, 367):
		WSData.system_counter = d
		EconomyMarketBgUtils.on_day_pass()
	var ha := _measure_market_health(st_a)
	_check("场景A-365天自然演化所有城市现金未归零死锁", ha.min_city_cash > 0, "min=%d median=%d" % [ha.min_city_cash, ha.median_city_cash])
	_check("场景A-365天自然演化NPC车行存活率>=50%", ha.alive_carriers * 2 >= ha.total_carriers, "alive=%d/%d" % [ha.alive_carriers, ha.total_carriers])
	_check("场景A-365天自然演化极值锁死报价<35%", ha.pegged_ratio < 0.35, "pegged=%d/%d (%.1f%%)" % [ha.pegged_quotes, ha.total_quotes, ha.pegged_ratio * 100.0])
	_check("场景A-365天自然演化资金与实物严格守恒", ha.invariants_ok)

	# 2. 场景B：365天玩家高强度套利+多商队抽血压力测试
	WSData.update_money(20000 - WSData.get_player_money(), false)
	WSData.economy_data = {}
	WSData.system_counter = 1
	var st_b: Dictionary = EconomyMarketBgUtils.reset_state(1, "default")
	var loc_k := EconomyMarketBgConstants.LOC_KRISTALA
	var loc_d := EconomyMarketBgConstants.LOC_DELA
	var loc_e := EconomyMarketBgConstants.CITY_LOCATIONS[0]
	var sc1 := EconomySelfCaravanUtils.create_hired_caravan(st_b, {"origin_loc": loc_k, "dest_loc": loc_d, "goods_uid": EconomyMarketBgConstants.GOODS_WAX, "working_cash": 450, "leader_name": "熟路车夫", "standing_loop": true})
	var sc2 := EconomySelfCaravanUtils.create_hired_caravan(st_b, {"origin_loc": loc_d, "dest_loc": loc_k, "goods_uid": EconomyMarketBgConstants.GOODS_BREAD, "working_cash": 450, "leader_name": "熟路车夫", "standing_loop": true})
	var sc3 := EconomySelfCaravanUtils.create_hired_caravan(st_b, {"origin_loc": loc_e, "dest_loc": loc_d, "goods_uid": EconomyMarketBgConstants.GOODS_LINEN, "working_cash": 450, "leader_name": "熟路车夫", "standing_loop": true})
	var arb_trades: int = 0
	for d in range(2, 367):
		WSData.system_counter = d
		EconomyMarketBgUtils.on_day_pass()
		# 每15天模拟玩家跨城高频扫货套利，测试抽血压力下市场自稳能力
		if d % 15 == 0:
			var act_k: Dictionary = st_b.actors[EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[loc_k]]
			var nd_k: Dictionary = st_b.nodes[loc_k]
			var sellable_wax: int = EconomyStage2MarketUtils.get_sellable_stock(st_b, EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[loc_k], EconomyMarketBgConstants.GOODS_WAX)
			if sellable_wax >= 2:
				EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st_b, loc_k, act_k, nd_k, {}, {EconomyMarketBgConstants.GOODS_WAX: 2}, d)
				arb_trades += 1
	var hb := _measure_market_health(st_b)
	_check("场景B-365天高强度套利+3商队抽血后所有城市现金>0", hb.min_city_cash > 0, "min=%d median=%d arb=%d" % [hb.min_city_cash, hb.median_city_cash, arb_trades])
	_check("场景B-365天高强度套利后NPC车行存活率>=50%", hb.alive_carriers * 2 >= hb.total_carriers, "alive=%d/%d" % [hb.alive_carriers, hb.total_carriers])
	_check("场景B-365天高强度套利后极值锁死报价<35%", hb.pegged_ratio < 0.35, "pegged=%d/%d (%.1f%%)" % [hb.pegged_quotes, hb.total_quotes, hb.pegged_ratio * 100.0])
	_check("场景B-365天高强度套利后资金与实物严格守恒", hb.invariants_ok, str(hb.inv))

	# 3. 批次一漏洞封堵专项回归：分号补缺资金门禁、工坊比例利润、悬赏锚点
	var st_c: Dictionary = EconomyMarketBgUtils.reset_state(1, "default")
	st_c["partnership"] = {"partners": {}, "branches": {loc_d: {"supplied": 0, "next": 1, "fund": 0, "spent": 0}}, "net": 0, "trips": 0}
	var hh_d: Dictionary = st_c.actors[EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[loc_d]]
	hh_d.stock[EconomyMarketBgConstants.GOODS_BREAD] = 0
	P._supply_branches(st_c, 2)
	_check("合伙分号营运金归零时严禁无成本凭空印货", int(st_c.partnership.branches[loc_d].get("supplied", 0)) == 0)

	var ws_lux_price: int = EconomyStage5IndustryProjectsUtils._workshop_price(st_c, loc_k, "luxury")
	var ws_lux_base: int = int(EconomyStage5IndustryProjectsUtils.INDUSTRY_CATALOG["luxury"].wage) + EconomyMarketBgUtils.get_node_unit_price(st_c, loc_k, EconomyMarketBgConstants.GOODS_WAX)
	_check("高价值工坊按成本比例加成(打破固定+12割裂)", ws_lux_price >= ws_lux_base + 16 and ws_lux_price > ws_lux_base + 12, "base=%d price=%d" % [ws_lux_base, ws_lux_price])
	_check("悬赏赏金锚点已与商贸体系对齐(<=1800)", EconomyConfig.BOUNTY_REWARD_PER_POWER <= 0.4 and EconomyConfig.BOUNTY_REWARD_MAX <= 1800, "per_pow=%.2f max=%d" % [EconomyConfig.BOUNTY_REWARD_PER_POWER, EconomyConfig.BOUNTY_REWARD_MAX])

	# 4. 设施快售每日递减（防无限凭空印钱）
	EconomyFacilityAutoUtils.reset_state()
	var r1 := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 10.0}, 1, 0.0)
	var _r2 := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 10.0}, 1, 0.0)
	var _r3 := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 10.0}, 1, 0.0)
	var r4 := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 10.0}, 1, 0.0)
	_check("设施快售第4单起触发递减收益防止无限印钱", r1.ok and r4.ok and int(r4.gross_payout) < int(r1.gross_payout), "r1=%d r4=%d" % [int(r1.gross_payout), int(r4.gross_payout)])

	# 5. 杂货铺交易阻尼隔日50%衰减（防跨日零点套利）
	var act: Dictionary = st_a.actors[EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[loc_k]]
	var nd: Dictionary = st_a.nodes[loc_k]
	EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st_a, loc_k, act, nd, {}, {EconomyMarketBgConstants.GOODS_WAX: 4}, 367)
	EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st_a, loc_k, act, nd, {}, {}, 368)
	var dpt_net: int = int(EconomyStage2MarketUtils._ensure_rt(st_a).get("dpt", {}).get("net_buy", {}).get(loc_k, {}).get(EconomyMarketBgConstants.GOODS_WAX, 0))
	_check("交易阻尼次日保留50%热度不瞬间清零", dpt_net == 2, "carried_net=%d" % dpt_net)

	# 6. 商队三档策略切换与车队规模边际管理费递增
	var c1 := EconomySelfCaravanUtils.create_hired_caravan(st_a, {"origin_loc": loc_k, "dest_loc": loc_e, "goods_uid": EconomyMarketBgConstants.GOODS_WAX, "working_cash": 300, "leader_name": "熟路车夫"})
	var c2 := EconomySelfCaravanUtils.create_hired_caravan(st_a, {"origin_loc": loc_k, "dest_loc": loc_e, "goods_uid": EconomyMarketBgConstants.GOODS_WAX, "working_cash": 300, "leader_name": "熟路车夫"})
	var m2: float = EconomySelfCaravanUtils.get_fleet_overhead_multiplier(st_a)
	var c3 := EconomySelfCaravanUtils.create_hired_caravan(st_a, {"origin_loc": loc_k, "dest_loc": loc_e, "goods_uid": EconomyMarketBgConstants.GOODS_WAX, "working_cash": 300, "leader_name": "熟路车夫"})
	var m3: float = EconomySelfCaravanUtils.get_fleet_overhead_multiplier(st_a)
	var dir_res := EconomySelfCaravanUtils.set_caravan_directive(st_a, str(c1.get("caravan", {}).get("caravan_id", "")), "express_sprint")
	_check("多商队边际管理费随规模递增", c1.ok and c2.ok and c3.ok and m3 > m2, "m2=%.2f m3=%.2f" % [m2, m3])
	_check("商队可切换急行抢市策略", dir_res.ok and str(dir_res.get("directive", "")) == "express_sprint")

	# 7. 地方托管30天自动续签
	var evo := EconomyLocalEvolutionUtils.ensure_evolution_state(st_a)
	if not evo.has("active_delegations"): evo["active_delegations"] = {}
	evo["active_delegations"][loc_k] = {
		"active": true, "budget": 400, "cash": 120, "spent": 280, "earned": 320,
		"days_left": 1, "days_run": 29, "created_day": 335, "auto_renew": false,
	}
	EconomyLocalEvolutionUtils.set_delegation_auto_renew(st_a, loc_k, true)
	EconomyLocalEvolutionUtils.on_day_pass(st_a, 369)
	var del_after: Dictionary = evo["active_delegations"][loc_k]
	_check("地方托管到期开启auto_renew自动续签30天", bool(del_after.get("active", false)) and int(del_after.get("renewed_count", 0)) == 1 and int(del_after.get("days_left", 0)) == 30)

	# 8. 墨言军情预警 & 一键批量调度
	EconomyMoyanCommandUtils.set_moyan_status(st_a, true)
	var alerts := EconomyMoyanCommandUtils.collect_tactical_alerts(st_a)
	_check("墨言军情扫描器可正常产出结构化预警列表", alerts is Array)
	var batch := EconomyMoyanCommandUtils.dispatch_batch_order("recall_low_supply", st_a)
	_check("墨言一键批量调度返回完整中文反馈", batch.has("summary") and not str(batch.summary).is_empty())

	print("LONG_RUN_MARKET pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
