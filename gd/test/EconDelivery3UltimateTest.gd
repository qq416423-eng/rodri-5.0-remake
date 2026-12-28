# 终极总方案 · 交付三联合验收测试：墨言全能大地图军师体系 + 隐匿矿洞临时点兵归建 + 联坊/牧户/佣兵争雇 + 30天放权演变
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const MOYAN = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
const EVO = preload("res://gd/util/EconomyLocalEvolutionUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_test_capability_layering_and_no_wilderness_hiding()
	_test_combat_coord_logistics_chain_scout_interdict_and_stances()
	_test_hidden_mine_temp_muster_22_cav_and_template_replenish()
	_test_guilds_three_histories_and_30_day_delegation()
	print("ECON_DELIVERY3_ULTIMATE_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, (" :: " + _detail) if not _detail.is_empty() else "")


func _test_capability_layering_and_no_wilderness_hiding() -> void:
	var _s: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	# 无墨言：基础单队令可用，五大积木锁定
	_check("无墨言时基础单队令可用且墨言高阶令未解锁",
		MOYAN.is_order_available(_s, "patrol") and MOYAN.is_order_available(_s, "escort_caravan")
		and not MOYAN.is_order_available(_s, "pincer_attack") and not MOYAN.is_order_available(_s, "shadow_track"))

	# 招到墨言后解锁全能指挥，且手机端地图点令不含任何“野外躲藏疗伤”项
	MOYAN.set_moyan_status(_s, true, true)
	var _acts_friend: Array = MOYAN.get_map_tap_actions(_s, "friendly_squad")
	var _acts_loc: Array = MOYAN.get_map_tap_actions(_s, "location_or_chokepoint")
	var _has_wild_hide: bool = false
	for _a in _acts_friend + _acts_loc:
		if str(_a.get("label", "")).find("躲藏") >= 0 or str(_a.get("label", "")).find("养伤") >= 0:
			_has_wild_hide = true
	_check("招到墨言后解锁五大积木且大地图点令无野外躲藏疗伤",
		MOYAN.is_order_available(_s, "pincer_attack") and MOYAN.is_order_available(_s, "interdict_enemy_trade")
		and _acts_friend.size() == 4 and _acts_loc.size() == 4 and not _has_wild_hide)


func _test_combat_coord_logistics_chain_scout_interdict_and_stances() -> void:
	var _s: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	MOYAN.set_moyan_status(_s, true, true)

	# 1. 协同作战硬边界：>80px 禁止隔空参战；轻骑缠敌降速；重步赶到现场(<=80px)合击过 1.2 倍门槛；目标入城清追击
	var _cav: Dictionary = {"squad_uid": "sq_cav", "order": "pin_and_slow", "power": 30.0, "distance_to_target": 120.0}
	var _enemy: Dictionary = {"power": 40.0, "alive": true, "in_town": false, "truce_protected": false}
	var _far: Dictionary = MOYAN.evaluate_coordinated_engagement(_cav, _enemy)
	_check("距离>80px禁止隔空参战", not bool(_far["can_engage"]) and str(_far["reason"]) == "must_arrive_physically_no_remote_combat")

	_cav["distance_to_target"] = 50.0
	var _pin: Dictionary = MOYAN.evaluate_coordinated_engagement(_cav, _enemy)
	_check("轻骑到场单队劣势先缠敌降速等重步合围", bool(_pin.get("pinning_enemy", false)) and float(_pin.get("enemy_speed_mult", 1.0)) < 0.8)

	var _heavy: Dictionary = {"squad_uid": "sq_heavy", "power": 35.0, "distance_to_target": 45.0, "in_battle": false}
	_check("警戒范围不能代替接敌",not MOYAN.evaluate_coordinated_engagement(_cav,_enemy,[_heavy]).can_engage)
	_cav.distance_to_target = 20.0
	_heavy.distance_to_target = 25.0
	var _pincer: Dictionary = MOYAN.evaluate_coordinated_engagement(_cav, _enemy, [_heavy])
	_check("重步实到现场后合击战力65>=48成功物理接战", bool(_pincer["can_engage"]) and int(_pincer["joined_allies"].size()) == 1)

	_enemy["in_town"] = true
	var _in_town: Dictionary = MOYAN.evaluate_coordinated_engagement(_cav, _enemy)
	_check("目标入城立即清除追击无空锁", not bool(_in_town["can_engage"]) and bool(_in_town["clear_pursuit"]))

	# 2. 后勤输血（物理会面校验 + 送粮留回程粮 + 押走俘虏与战利品）
	var _supply_sq: Dictionary = {"food_units": 20, "return_reserve_food": 6, "cash": 300, "prisoners": 0, "loot_value": 0}
	var _front_sq: Dictionary = {"food_units": 2, "cash": 50, "prisoners": 5, "loot_value": 420}
	var _far_log: Dictionary = MOYAN.execute_logistics_rendezvous(_supply_sq, _front_sq, {"food_units": 18}, 95.0)
	var _ok_log: Dictionary = MOYAN.execute_logistics_rendezvous(_supply_sq, _front_sq, {"food_units": 18, "cash": 100, "pickup_prisoners": 5, "pickup_loot_value": 420}, 30.0)
	_check("后勤会面送粮保留6份回程粮并接走5名俘虏与420战利品（远距被拒）",
		not bool(_far_log["ok"]) and bool(_ok_log["ok"]) and int(_ok_log["transferred_food"]) == 14
		and int(_supply_sq["food_units"]) == 6 and int(_front_sq["food_units"]) == 16
		and int(_supply_sq["prisoners"]) == 5 and int(_front_sq["prisoners"]) == 0 and int(_supply_sq["loot_value"]) == 420)

	# 3. 侦查只盯不打（离视野标旧闻禁透视） + 敌后破交拉高敌城物价
	var _sc1: Dictionary = MOYAN.update_scout_shadow_report(_s, "lord_enemy_1", true, C.LOC_DELA, 95, 5)
	var _sc2: Dictionary = MOYAN.update_scout_shadow_report(_s, "lord_enemy_1", false, C.LOC_KRISTALA, 95, 6)
	_check("无车不能破交",not MOYAN.execute_trade_interdiction(_s,C.LOC_DELA,C.GOODS_BREAD,3).ok)
	_s.in_transit.append({"id":"raid1","to":C.LOC_DELA,"goods_uid":C.GOODS_BREAD,"qty":3,"hostile_at_war":true,"interception_confirmed":true})
	var _intd: Dictionary = MOYAN.execute_trade_interdiction(_s,C.LOC_DELA,C.GOODS_BREAD,3,"raid1")
	_check("不能重复破交",not MOYAN.execute_trade_interdiction(_s,C.LOC_DELA,C.GOODS_BREAD,3,"raid1").ok)
	_check("轻骑盯梢离视野自动标旧闻且敌后破交真实拉高敌城粮价",
		bool(_sc1["in_sight"]) and not bool(_sc2["in_sight"]) and bool(_sc2["stale"])
		and int(_intd["price_bp_after"]) > int(_intd["price_bp_before"]))

	# 4. 连环令 + 4档全军姿态 + 单队锁定 + 墨言离岗暂停
	MOYAN.set_squad_locked(_s, "sq_guard", true)
	var _sq_a: Dictionary = {"squad_uid": "sq_a"}
	var _sq_g: Dictionary = {"squad_uid": "sq_guard"}
	var _st: Dictionary = MOYAN.set_army_stance(_s, MOYAN.STANCE_CONVERGE_ASSAULT, [_sq_a, _sq_g])
	_check("切换全军姿态同步更新未锁定分队并严格跳过已锁定留守队",
		bool(_st["ok"]) and _st["updated_squads"].has("sq_a") and _st["skipped_locked"].has("sq_guard"))

	var _ch_lock: Dictionary = MOYAN.create_chained_order(_s, "sq_guard", [{"act": "buy"}, {"act": "deliver"}])
	var _ch_ok: Dictionary = MOYAN.create_chained_order(_s, "sq_a", [
		{"act": "buy_food", "loc": C.LOC_KRISTALA},
		{"act": "resupply_squad", "target": "sq_front"},
		{"act": "escort_loot_prisoners", "loc": C.LOC_DELA},
	], "粮剩1.5天返航")
	var _step1: Dictionary = MOYAN.advance_chained_order(_s, "sq_a")
	MOYAN.set_moyan_status(_s, true, false) # 墨言离岗
	var _step2: Dictionary = MOYAN.advance_chained_order(_s, "sq_a")
	_check("连环令受单队锁定保护，墨言离岗时完成当前步后转手动接管",
		not bool(_ch_lock["ok"]) and bool(_ch_ok["ok"]) and not bool(_step1["chain_completed"])
		and bool(_step2.get("paused_for_manual_takeover", false)))


func _test_hidden_mine_temp_muster_22_cav_and_template_replenish() -> void:
	var _s: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	MOYAN.set_moyan_status(_s, true, true)

	# 构造 22 名轻骑：甲队12(留守4->最多抽8)、乙队8(留守6->最多抽2)、兵营2(留守0->最多抽2)
	var _pool_a: Dictionary = {"pool_id": "squad_a", "min_keep_count": 4, "max_capacity": 20, "soldiers": []}
	var _pool_b: Dictionary = {"pool_id": "squad_b", "min_keep_count": 6, "max_capacity": 20, "soldiers": []}
	var _pool_bar: Dictionary = {"pool_id": "barracks", "min_keep_count": 0, "max_capacity": 20, "soldiers": []}
	for _i in range(12):
		_pool_a["soldiers"].append({"soldier_instance_id": "a_%d" % _i, "troop_uid": "light_cav", "xp": 100 + _i})
	for _i in range(8):
		_pool_b["soldiers"].append({"soldier_instance_id": "b_%d" % _i, "troop_uid": "light_cav", "xp": 50 + _i})
	for _i in range(2):
		_pool_bar["soldiers"].append({"soldier_instance_id": "bar_%d" % _i, "troop_uid": "light_cav", "xp": 20 + _i})

	var _pv: Dictionary = MOYAN.preview_temp_muster(_s, [_pool_a, _pool_b, _pool_bar], "light_cav", 12, 12)
	_check("临时点兵预览准确算出甲8+乙2+营2=12且不提前动兵",
		bool(_pv["ok"]) and int(_pv["planned_total"]) == 12 and _pool_a["soldiers"].size() == 12)

	var _raid_sq: Dictionary = {"squad_uid": "sq_raid", "soldiers": []}
	var _pools_map: Dictionary = {"squad_a": _pool_a, "squad_b": _pool_b, "barracks": _pool_bar}
	var _cm: Dictionary = MOYAN.commit_temp_muster(_s, _pools_map, _raid_sq, _pv, 10)
	_check("确认点兵后按原士兵记录转移12人，甲剩4、乙剩6、营剩0",
		bool(_cm["ok"]) and _raid_sq["soldiers"].size() == 12 and _pool_a["soldiers"].size() == 4
		and _pool_b["soldiers"].size() == 6 and _pool_bar["soldiers"].size() == 0)

	# 模拟战损：甲队借调者阵亡2人、1人升级加经验，再经 JSON 存读档往返后归建
	var _removed: int = 0
	var _survivors: Array = []
	for _sol in _raid_sq["soldiers"]:
		if str(_sol.get("origin_pool_id", "")) == "squad_a" and _removed < 2:
			_removed += 1
			continue
		if str(_sol.get("soldier_instance_id", "")) == "a_2":
			_sol["xp"] = 999
			_sol["troop_uid"] = "elite_cav"
		_survivors.append(_sol)
	_raid_sq["soldiers"] = _survivors
	var _raid_restored: Dictionary = JSON.parse_string(JSON.stringify(_raid_sq))

	_raid_restored.soldiers[0]["captured"] = true
	var partial := MOYAN.return_temp_troops_to_origin(_s,_cm.batch_id,_raid_restored,_pools_map)
	_check("俘虏留待获释",partial.missing_or_captured.size()==1 and _raid_restored.soldiers.size()==1)
	_raid_restored.soldiers[0].captured = false
	var _ret: Dictionary = MOYAN.return_temp_troops_to_origin(_s, str(_cm["batch_id"]), _raid_restored, _pools_map)
	var _ret_dup: Dictionary = MOYAN.return_temp_troops_to_origin(_s, str(_cm["batch_id"]), _raid_restored, _pools_map)
	var _found_upgraded: bool = false
	for _sol in _pool_a["soldiers"]:
		if str(_sol.get("soldier_instance_id", "")) == "a_2" and int(_sol.get("xp", 0)) == 999:
			_found_upgraded = true
	_check("战后归建（甲收6共10含升级老兵、乙收2共8、营收2共2）且防重复归建",
		bool(_ret["ok"]) and _pool_a["soldiers"].size() == 10 and _pool_b["soldiers"].size() == 8
		and _pool_bar["soldiers"].size() == 2 and _found_upgraded and not bool(_ret_dup["ok"]))

	# 单队按原编制补缺：缺6名弓手、营里只有4名 -> 补4名并报仍缺2名
	var _single_sq: Dictionary = {"soldiers": [{"troop_uid": "archer"}, {"troop_uid": "archer"}]}
	var _bar_archers: Dictionary = {"soldiers": [{"troop_uid": "archer"}, {"troop_uid": "archer"}, {"troop_uid": "archer"}, {"troop_uid": "archer"}]}
	var _rep: Dictionary = MOYAN.replenish_squad_by_template(_single_sq, {"archer": 8}, _bar_archers)
	_check("单队按原编制补缺：缺6补4并明确报仍缺2名",
		int(_rep["added"].get("archer", 0)) == 4 and int(_rep["still_short"].get("archer", 0)) == 2 and _single_sq["soldiers"].size() == 6)


func _test_guilds_three_histories_and_30_day_delegation() -> void:
	var _s: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")

	# 1. 铁匠联坊、牧户合供、佣兵争雇资源争用代价显性可见
	var _bs: Dictionary = EVO.request_blacksmith_guild_batch(_s, 10, 2)
	var _hd: Dictionary = EVO.divert_herder_draft_animals(_s, 4)
	var _mc: Dictionary = EVO.hire_mercenary_escort_conflict(_s, 8, 6)
	_check("铁匠联坊/牧户合供/佣兵争雇显式呈现原料炉位、役畜与护卫离岗代价",
		bool(_bs["iron_conflict"]) and bool(_hd["farm_and_cart_penalty"]) and bool(_mc["other_route_exposed"]))

	# 2. 同一村走三条长期历史：织棚 / 货栈 / 短暂繁荣后缩回
	var _e1: Dictionary = EVO.evaluate_village_evolution(_s, C.LOC_LIGHT_VILLAGE, [
		{"cloth_orders_filled": 2, "apprentice_paid": true, "net_profit": 40},
		{"cloth_orders_filled": 3, "apprentice_paid": true, "net_profit": 55},
		{"cloth_orders_filled": 2, "apprentice_paid": true, "net_profit": 35},
	])
	var _e2: Dictionary = EVO.evaluate_village_evolution(_s, C.LOC_LIGHT_VILLAGE, [
		{"caravans_stopped": 2, "return_freight": 1, "net_profit": 30},
		{"caravans_stopped": 3, "return_freight": 2, "net_profit": 45},
		{"caravans_stopped": 2, "return_freight": 1, "net_profit": 25},
	])
	var _e3: Dictionary = EVO.evaluate_village_evolution(_s, C.LOC_LIGHT_VILLAGE, [
		{"army_one_off_buyout": true, "net_profit": 200},
		{"net_profit": -20},
		{"net_profit": -25},
	])
	_check("同一光村依真实集日记录分化出织棚、货栈与短暂繁荣后缩回三条历史",
		str(_e1["outcome"]) == "weaving_shed" and str(_e2["outcome"]) == "freight_depot" and str(_e3["outcome"]) == "boom_then_shrink")

	# 3. 设一次预算离开 30 天放权验收：日常零弹窗，返回继续经营者；停补亏损则给清晰停业收据
	var _del_ok: Dictionary = EVO.run_30_day_delegation(_s, C.LOC_LIGHT_VILLAGE, {
		"budget": 800, "protect_floor": 200, "max_unit_price": 150, "steward_name": "掌柜陈叔"
	})
	var _del_stop: Dictionary = EVO.run_30_day_delegation(_s, C.LOC_WING_VILLAGE, {
		"budget": 300, "protect_floor": 200, "max_unit_price": 150,
		"daily_prices": [120, 120, 120], "daily_revenues": [40, 40, 40], "subsidy_stopped": true
	})
	_check("30天放权验收：顺境零日常弹窗且掌柜持续经营，逆境触底线停止新单并附停业收据",
		int(_del_ok["daily_confirm_popups"]) == 0 and bool(_del_ok["still_operating"]) and not str(_del_ok["active_operator"]).is_empty()
		and not bool(_del_stop["still_operating"]) and str(_del_stop["receipt"]).find("保护款底线") >= 0)
