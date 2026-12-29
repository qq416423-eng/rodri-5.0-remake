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
		# 每15天模拟玩家真实双边跨城套利（产区扫货+异地高卖），高强度抽血压力下检验市场自稳
		if d % 15 == 0:
			var act_k: Dictionary = st_b.actors[EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[loc_k]]
			var nd_k: Dictionary = st_b.nodes[loc_k]
			var sellable_wax: int = EconomyStage2MarketUtils.get_sellable_stock(st_b, EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[loc_k], EconomyMarketBgConstants.GOODS_WAX)
			if sellable_wax >= 2:
				EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st_b, loc_k, act_k, nd_k, {}, {EconomyMarketBgConstants.GOODS_WAX: 2}, d)
				var act_d: Dictionary = st_b.actors[EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[loc_d]]
				var nd_d: Dictionary = st_b.nodes[loc_d]
				EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st_b, loc_d, act_d, nd_d, {EconomyMarketBgConstants.GOODS_WAX: 2}, {}, d)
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

	# 9. 批次二专项回归：商队三档真实行期、12日拥堵智能换线、累进商会维持费、收购单自动续签、分号自动续发
	var d_fast: int = EconomySelfCaravanUtils.get_effective_travel_days(loc_k, loc_d, st_a, {"directive": "express_sprint"})
	var d_mid: int = EconomySelfCaravanUtils.get_effective_travel_days(loc_k, loc_d, st_a, {"directive": "steady_profit"})
	var d_safe: int = EconomySelfCaravanUtils.get_effective_travel_days(loc_k, loc_d, st_a, {"directive": "safe_convoy"})
	_check("商队三档策略产生真实行期差异(急行<=稳健<重卫)", d_fast <= d_mid and d_mid < d_safe, "fast=%d mid=%d safe=%d" % [d_fast, d_mid, d_safe])

	EconomySelfCaravanUtils._record_route_congestion(st_a, loc_k, loc_d, EconomyMarketBgConstants.GOODS_WAX, 369)
	EconomySelfCaravanUtils._record_route_congestion(st_a, loc_k, loc_d, EconomyMarketBgConstants.GOODS_WAX, 369)
	EconomySelfCaravanUtils._record_route_congestion(st_a, loc_k, loc_d, EconomyMarketBgConstants.GOODS_WAX, 369)
	var cong_cnt: int = EconomySelfCaravanUtils.get_route_congestion_count(st_a, loc_k, loc_d, EconomyMarketBgConstants.GOODS_WAX, 369)
	_check("12日同线拥堵记录准确累计", cong_cnt >= 3, "cong=%d" % cong_cnt)
	# 单独构造有货有买家的出发地，不依赖365天后特定城市恰好存在套利空间。
	var fixture := EconomyMarketBgUtils.build_initial_state(1, "default")
	var wing := EconomyMarketBgConstants.LOC_WING_VILLAGE
	var wax := EconomyMarketBgConstants.GOODS_WAX
	for i in range(3):
		EconomySelfCaravanUtils._record_route_congestion(fixture, wing, loc_d, wax, 1)
	var reroute_cart: Dictionary = {"origin_loc":wing, "dest_loc":loc_d, "goods_uid":wax, "working_cash":40, "return_reserve_cash":40, "standing_loop":true, "status":"idle", "owned_cargo":{}}
	_check("返程金不可动用，无可执行订单不空换", not EconomySelfCaravanUtils._smart_reroute_standing_caravan(fixture, reroute_cart, 1) and not reroute_cart.route_ready)
	reroute_cart.working_cash = 300
	var did_reroute: bool = EconomySelfCaravanUtils._smart_reroute_standing_caravan(fixture, reroute_cart, 1)
	_check("常跑商队遇同线拥堵自动智能换线", did_reroute and (str(reroute_cart.dest_loc) != loc_d or str(reroute_cart.goods_uid) != EconomyMarketBgConstants.GOODS_WAX), "new_dest=%s new_goods=%s" % [str(reroute_cart.dest_loc), str(reroute_cart.goods_uid)])

	var emp_sum: Dictionary = EconomySelfCaravanUtils.get_commercial_empire_summary(st_a)
	_check("帝国商贸资产>=4触发累进商会维持费防后期通胀", int(emp_sum.get("total_assets", 0)) >= 4 and int(emp_sum.get("progressive_levy_per_trip", 0)) > 0, str(emp_sum))

	var lp = load("res://gd/util/EconomyLocalPurchaseUtils.gd")
	var bid_board: Dictionary = lp._board(st_a)
	if not bid_board.has("standing_bids"): bid_board["standing_bids"] = []
	bid_board["standing_bids"].append({"bid_id": "test_auto_bid", "bidder_id": "player", "loc": loc_k, "goods_uid": EconomyMarketBgConstants.GOODS_WAX, "unit_price": 220, "qty": 4, "filled_qty": 0, "escrow_cash": 880, "created_day": 360, "expire_day": 369, "status": "open", "local_purchase": true})
	var ar_bid: Dictionary = lp.set_bid_auto_renew(st_a, "test_auto_bid", true)
	lp.settle_day(st_a, 369, false)
	var renewed_bid: Dictionary = bid_board["standing_bids"].back()
	_check("常驻收购单开启auto_renew到期自动续期", ar_bid.ok and int(renewed_bid.get("renewed_count", 0)) == 1 and int(renewed_bid.get("expire_day", 0)) > 369)

	if not st_a.has("partnership"): st_a["partnership"] = {"partners": {}, "branches": {}, "net": 0, "trips": 0}
	st_a["partnership"]["branches"][loc_d] = {"supplied": 0, "next": 370, "fund": 90, "spent": 0}
	var br_auto: Dictionary = P.set_branch_auto_dispatch(st_a, loc_d, true)
	_check("成熟合伙分号支持开启自动续发开关", br_auto.ok and bool(st_a.partnership.branches[loc_d].get("auto_dispatch", false)))

	# 10. 批次三&四专项回归：副将协同加成、旧档迁移向后兼容（缺新字段零崩溃且严格守恒）
	var syn_res: Dictionary = EconomyMoyanCommandUtils.compute_squad_synergy_bonus({"appointed_leader_uid": "test_hero", "deputy_hero_uid": "test_deputy", "econ_stance": EconomyMoyanCommandUtils.STANCE_CONVERGE_ASSAULT})
	_check("副将协同接入分队侦察半径加成(>0px)", float(syn_res.get("scan_bonus", 0.0)) >= 12.0, str(syn_res))

	# 旧档迁移兼容：真实键名 "lumber" 缺失新字段时平滑补全且保留旧字段
	EconomyFacilityAutoUtils.load_save_data({"lumber": {"mode": "foreman", "foreman_days": 12}})
	var mig_saved: Dictionary = EconomyFacilityAutoUtils.get_save_data()
	var mig_qs := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 5.0}, 10, 0.0)
	_check("旧档设施数据无新字段时平滑迁移、保留旧模式并可正常快售", mig_qs.ok and int(mig_qs.gross_payout) > 0 and str(mig_saved.get("lumber", {}).get("mode", "")) == "foreman" and int(mig_saved.get("lumber", {}).get("foreman_days", 0)) == 12)

	var legacy_st: Dictionary = EconomyMarketBgUtils.reset_state(1, "default")
	legacy_st["partnership"] = {"partners": {}, "branches": {loc_d: {"supplied": 1, "next": 2}}, "net": 0, "trips": 1}
	P._supply_branches(legacy_st, 3)
	_check("旧档分号缺fund字段时自动按剩余工单补全营运金且零崩溃", legacy_st.partnership.branches[loc_d].has("fund"))

	# 11. 补齐复审扣分项专项实测：护航escort_uid免损、单件阻尼保底、托管续签累计净利、悬赏上限1200、一键合围
	var esc_cart: Dictionary = {"caravan_id": "esc_test", "leader_type": "hired", "trips_done": 5, "guards": 2, "escort_uid": "team_hero_1", "owned_cargo": {EconomyMarketBgConstants.GOODS_WAX: 4}, "directive": "express_sprint"}
	var esc_note: String = EconomySelfCaravanUtils._resolve_hired_caravan_road_risk(st_a, esc_cart, EconomyMarketBgConstants.GOODS_WAX, 370)
	_check("护航分队(escort_uid)真实免除雇佣商队在途劫损", esc_note.is_empty() and int(esc_cart.owned_cargo[EconomyMarketBgConstants.GOODS_WAX]) == 4)

	EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st_a, loc_k, act, nd, {}, {EconomyMarketBgConstants.GOODS_BREAD: 1, EconomyMarketBgConstants.GOODS_WAX: 4}, 370)
	EconomyStage2MarketUtils.apply_player_grocery_trade_damped(st_a, loc_k, act, nd, {}, {}, 371)
	var single_dpt: int = int(EconomyStage2MarketUtils._ensure_rt(st_a).get("dpt", {}).get("net_buy", {}).get(loc_k, {}).get(EconomyMarketBgConstants.GOODS_BREAD, 0))
	var multi_dpt: int = int(EconomyStage2MarketUtils._ensure_rt(st_a).get("dpt", {}).get("net_buy", {}).get(loc_k, {}).get(EconomyMarketBgConstants.GOODS_WAX, 0))
	_check("单件净买入次日自然归零(防每日进城永锁±1)且大额保留50%阻尼", single_dpt == 0 and multi_dpt == 2, "single=%d multi=%d" % [single_dpt, multi_dpt])

	# 12. 第六轮深化专项实测：设施快售从市场现金池扣减、孤行商队实时军情预警
	var _live_mkt: Dictionary = EconomyMarketBgUtils.get_state()
	var _mkt_before: int = 0
	for _aid in _live_mkt.get("actors", {}).keys():
		_mkt_before += int(_live_mkt.actors[_aid].get("cash", 0))
	var qs_mkt := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, {"wood": 4.0}, 1.0, -1.0, 0.0)
	var _mkt_after: int = 0
	for _aid in _live_mkt.get("actors", {}).keys():
		_mkt_after += int(_live_mkt.actors[_aid].get("cash", 0))
	var _inv_after_qs: Dictionary = EconomyMarketBgUtils.verify_invariants(_live_mkt)
	_check("设施快售接入全市场商行现金池真实扣减且账目守恒(verify_invariants=ok)", qs_mkt.ok and int(qs_mkt.get("market_cash_paid", 0)) == int(qs_mkt.net_payout) and (_mkt_before - _mkt_after) == int(qs_mkt.net_payout) and bool(_inv_after_qs.get("ok", false)), "before=%d after=%d paid=%d inv=%s" % [_mkt_before, _mkt_after, int(qs_mkt.get("market_cash_paid", 0)), str(_inv_after_qs)])

	var _saved_cash: Dictionary = {}
	for _aid in _live_mkt.get("actors", {}).keys():
		_saved_cash[_aid] = int(_live_mkt.actors[_aid].get("cash", 0))
		_live_mkt.actors[_aid]["cash"] = 30
	var _dry_stock := {"wood": 4.0}
	var qs_dry := EconomyFacilityAutoUtils.execute_quick_sell(EconomyFacilityAutoUtils.FACILITY_LUMBER, _dry_stock, 1.0, -1.0, 0.0)
	for _aid in _saved_cash.keys():
		_live_mkt.actors[_aid]["cash"] = _saved_cash[_aid]
	_check("市场现金池干涸时设施快售拒单且不扣货不凭空印钱", (not qs_dry.ok) and str(qs_dry.get("reason", "")) == "market_low_cash" and is_equal_approx(float(_dry_stock["wood"]), 4.0) and int(qs_dry.net_payout) == 0, str(qs_dry))

	var _cstore := EconomySelfCaravanUtils.ensure_caravans_store(st_a)
	_cstore["list"]["test_unescorted"] = {"caravan_id": "test_unescorted", "active": true, "status": "en_route", "dest_loc": loc_d, "escort_uid": ""}
	var _alerts_s6 := EconomyMoyanCommandUtils.collect_tactical_alerts(st_a)
	var _has_unescorted := false
	for _al in _alerts_s6:
		if str(_al.get("type", "")) == "unescorted_caravan": _has_unescorted = true
	_check("墨言军情预警覆盖无护航在途商队", _has_unescorted, str(_alerts_s6))

	_check("地方托管续签后总投入与当期支出分离(不虚高净利)", int(del_after.get("total_spent", 0)) == 280 and int(del_after.get("total_earned", 0)) == 320 and int(del_after.get("spent", 0)) == 0 and int(del_after.get("earned", 0)) == 0)
	_check("悬赏上限进一步收紧对齐商贸体系(<=1200)", EconomyConfig.BOUNTY_REWARD_PER_POWER <= 0.30 and EconomyConfig.BOUNTY_REWARD_MAX <= 1200)
	var conv_batch := EconomyMoyanCommandUtils.dispatch_batch_order("converge_nearby", st_a)
	_check("墨言一键附近合围指令可正常执行返回中文摘要", conv_batch.has("summary") and not str(conv_batch.summary).is_empty())

	print("LONG_RUN_MARKET pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
