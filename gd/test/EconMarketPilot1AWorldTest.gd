# 经营支柱 第一阶段 1A：真实大地图往返、玩家干预对比、离开 30 天对照测试
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconMarketPilot1AWorldTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null


func _ready() -> void:
	print("=== EconMarketPilot1AWorldTest START ===")
	await _test_real_world_roundtrip_and_saveload()
	await _test_player_intervention_comparison()
	await _test_30_days_away_vs_nearby()
	print("ECON_PILOT_1A_WORLD_TEST pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, " :: ", _detail)


func _teardown_world() -> void:
	if _mworld != null and is_instance_valid(_mworld):
		remove_child(_mworld)
		_mworld.queue_free()
		_mworld = null
	GlobalNode.mworld_scene = null
	await get_tree().process_frame
	await get_tree().process_frame


func _boot_fresh_world(_start_day: int = 10) -> bool:
	await _teardown_world()
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "1A实测"
	WSData.init_player(_character)
	WSData.system_counter = float(_start_day)

	var _scene_res = load("res://tscn/game/MWorldScene.tscn")
	if _scene_res == null:
		return false
	_mworld = _scene_res.instantiate()
	GlobalNode.mworld_scene = _mworld
	add_child(_mworld)
	_mworld.init({})
	await get_tree().process_frame
	await get_tree().process_frame
	if _mworld.mw_clock_and_day_light_controller_node != null:
		_mworld.mw_clock_and_day_light_controller_node.stop()
	# 启动后台市场并推进 1 天使之处于 active 状态
	EconomyMarketBgUtils.reset_state(_start_day - 1, "default")
	WSData.system_counter = float(_start_day)
	EconomyMarketBgUtils.on_day_pass()
	return true


func _clear_hostile_teams_near_route() -> void:
	# 隔离随机土匪干扰（记录为可控起点注入），确保真实地图移动过程完整可观测
	for _uid in WSData.team_node_info.keys().duplicate():
		var _tn = WSData.get_team_node(str(_uid))
		if _tn != null and is_instance_valid(_tn) and not _tn.is_player:
			if _tn.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
				_tn.delete(false)


# ------------------------------------------------------------------ 1. 真实大地图：光村 → 德拉 → 光村 + 下一趟决策

func _test_real_world_roundtrip_and_saveload() -> void:
	print("--- [1] Real World Map Round-Trip (光村 MWVillage0013 -> 德拉 MWCity0003 -> 光村) ---")
	var _ok_boot: bool = await _boot_fresh_world(10)
	_check("真实 MWorldScene 启动成功", _ok_boot)
	if not _ok_boot:
		return

	_clear_hostile_teams_near_route()
	var _lv_node: MWLocationVillage = GlobalLocationData.get_location_node(P1A.ORIGIN_LOC) as MWLocationVillage
	var _dela_node: MWLocationBase = GlobalLocationData.get_location_node(P1A.DEST_LOC)
	_check("真实地图存在光村（MWVillage0013）与德拉（MWCity0003）且上下级一致",
		_lv_node != null and _dela_node != null and _lv_node.master_location_name == P1A.DEST_LOC,
		"master=%s" % (_lv_node.master_location_name if _lv_node != null else "null"))
	if _lv_node == null or _dela_node == null:
		return

	# 可控起点注明：为德拉居民设置明确 2 匹布缺口、德拉商队在德拉备 1 份盐现货，光村备足余布与面包（走正式地图与正式回调）
	var _state: Dictionary = EconomyMarketBgUtils.get_state()
	P1A.ensure_pilot_state(_state, true)
	_state["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 1 # 缺口 2 匹
	_state["actors"][C.ACTOR_DELA_HH]["cash"] = 1350
	_state["actors"][C.ACTOR_DELA_CARRIER]["loc"] = P1A.DEST_LOC
	_state["actors"][C.ACTOR_DELA_CARRIER]["stock"][C.GOODS_SALT] = 2
	_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 6
	_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_SALT] = 0
	_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_BREAD] = 5
	# 重新同步不变量基线（注明测试起点注入）
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["produced"] = P1A._zero_stock()
	_state["stats"]["consumed"] = P1A._zero_stock()
	_state["stats"]["player_net_sold"] = P1A._zero_stock()
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	P1A.deliver_market_message_to_village(_state, 10, 160, 2, 150, 2, "controlled_start_word")

	var _pop_before: int = int(_lv_node.city_data["population_total"])
	var _lv_cash_before: int = int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"])
	var _lv_linen_before: int = int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN])
	var _lv_salt_before: int = int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_SALT])
	var _drv_cash_before: int = int(P1A.get_pilot_state_readonly(_state)["driver_hh"]["cash"])
	var _dela_cash_before: int = int(_state["actors"][C.ACTOR_DELA_HH]["cash"])

	# 通过正式村庄发车接口出村
	var _disp: Dictionary = P1A.try_dispatch_from_village(_lv_node, {"ignore_local_compare": true})
	TeamUtils.flush_queued_teams()
	await get_tree().process_frame
	var _team_uid: String = str(_disp.get("team_uid", ""))
	var _del_id: String = str(_disp.get("delegation_id", ""))
	var _team_node: MWTeam = WSData.get_team_node(_team_uid)
	var _pop_after_depart: int = int(_lv_node.city_data["population_total"])
	var _start_pos: Vector2 = _team_node.global_position if _team_node != null else Vector2.ZERO
	print("  [真实大地图·出发] day=10 del=%s team=%s pos=%s pop:%d->%d lv_cash=%d linen:%d->%d salt=%d" % [
		_del_id, _team_uid, str(_start_pos), _pop_before, _pop_after_depart, _lv_cash_before,
		_lv_linen_before, int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN]), _lv_salt_before
	])
	_check("光村真实生成 MWTeamVillager 节点，扣人口与实布各一次、零随机开局现金",
		bool(_disp["ok"]) and _team_node != null and _team_node is MWTeamVillager \
		and _pop_after_depart < _pop_before \
		and int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN]) == _lv_linen_before - 2 \
		and int(_team_node.json.get("money", -1)) == 0 \
		and bool(P1A.verify_three_ledgers(_state)["ok"]))
	if _team_node == null:
		return

	# 推动真实物理帧（解除 MWorldScene 初始化默认暂停），观察队伍从光村真实寻路移动 → 抵达德拉（正式 trade 回调）→ 折返 → 回到光村（正式 trade_recycle 回调）→ 退场
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	var _dela_pos: Vector2 = _dela_node.global_position
	var _moved_distance: float = 0.0
	var _prev_pos: Vector2 = _start_pos
	var _saw_dest_settled: bool = false
	var _saw_return_settled: bool = false
	var _dest_log_printed: bool = false
	var _max_frames: int = 5400
	print("  [真实大地图·路线] 光村=%s -> 德拉=%s 直线距离=%.1fpx" % [str(_start_pos), str(_dela_pos), _start_pos.distance_to(_dela_pos)])
	for _f in range(_max_frames):
		await get_tree().physics_frame
		if _f == 180 and is_instance_valid(_team_node):
			# 途中真实触发一次昼夜耗粮
			_team_node.to_day()
		if _f == 360 and is_instance_valid(_team_node):
			_team_node.to_night()
		if is_instance_valid(_team_node):
			_moved_distance += _prev_pos.distance_to(_team_node.global_position)
			_prev_pos = _team_node.global_position
		var _p_now: Dictionary = P1A.get_pilot_state_readonly(_state)
		if not _saw_dest_settled and _p_now["delegations"].has(_del_id):
			var _d_now: Dictionary = _p_now["delegations"][_del_id]
			if bool(_d_now.get("dest_settled", false)):
				_saw_dest_settled = true
				if not _dest_log_printed:
					_dest_log_printed = true
					print("  [真实大地图·抵德拉] frame=%d moved=%.1fpx sold=%d/%d salt=%d escrow=%d dela_cash:%d->%d" % [
						_f, _moved_distance, int(_d_now["sold_qty"]), int(_d_now["outbound_qty"]),
						int(_d_now["return_bought_qty"]), int(_d_now["escrow_proceeds"]),
						_dela_cash_before, int(_state["actors"][C.ACTOR_DELA_HH]["cash"])
					])
		if _saw_dest_settled and not _p_now["delegations"].has(_del_id) and not _p_now["last_trip"].is_empty():
			if str(_p_now["last_trip"].get("delegation_id", "")) == _del_id:
				_saw_return_settled = true
				for _w in range(6):
					if not WSData.other_team_data.has(_team_uid):
						break
					await get_tree().physics_frame
				break
	get_tree().paused = true

	var _pop_after_return: int = int(_lv_node.city_data["population_total"])
	var _team_still_exists: bool = WSData.other_team_data.has(_team_uid)
	var _p_end: Dictionary = P1A.get_pilot_state_readonly(_state)
	var _lt: Dictionary = _p_end.get("last_trip", {})
	var _next_dec_wait: Dictionary = P1A.evaluate_departure_decision(_state, 15, {"ignore_local_compare": true})
	P1A.deliver_market_message_to_village(_state, 16, 160, 2, 150, 1, "new_dela_order_after_trip")
	var _next_dec_go: Dictionary = P1A.evaluate_departure_decision(_state, 16, {"ignore_local_compare": true})
	print("  [真实大地图·回光村] moved=%.1fpx pop:%d->%d->%d lv_cash:%d->%d drv_cash:%d->%d salt:%d->%d sold=%d next_wait=%s(%s) next_after_msg=%s(salt_stock=%d)" % [
		_moved_distance, _pop_before, _pop_after_depart, _pop_after_return,
		_lv_cash_before, int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]),
		_drv_cash_before, int(_p_end["driver_hh"]["cash"]),
		_lv_salt_before, int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_SALT]),
		int(_lt.get("sold_qty", -1)), str(_next_dec_wait.get("action", "")), str(_next_dec_wait.get("reason", "")),
		str(_next_dec_go.get("action", "")), int(_next_dec_go.get("salt_stock", -1))
	])
	_check("真实大地图移动并触发正式抵德拉与回光村回调（总移动 %.1f px）" % _moved_distance,
		_moved_distance > 50.0 and _saw_dest_settled and _saw_return_settled,
		"moved=%.1f dest=%s ret=%s" % [_moved_distance, str(_saw_dest_settled), str(_saw_return_settled)])
	_check("回村后人口先归还再退场（实归5/5人，含在途期间自然人口增长），队伍已清理且三账严格守恒",
		int(_lt.get("returned_nop", -1)) == int(_lt.get("depart_nop", 0)) \
		and _pop_after_return >= _pop_after_depart + int(_disp["pop_total"]) \
		and not _team_still_exists \
		and int(_p_end["driver_hh"]["cash"]) == _drv_cash_before + P1A.DEFAULT_DRIVER_WAGE \
		and int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_SALT]) > _lv_salt_before \
		and bool(P1A.verify_three_ledgers(_state)["ok"]),
		"pop=%d->%d->%d exists=%s inv=%s" % [_pop_before, _pop_after_depart, _pop_after_return, str(_team_still_exists), str(P1A.verify_three_ledgers(_state))])
	_check("真实往返后下一趟决策读取上次真实回执（德拉缺口填满先等待，收新买讯后结合现存盐库存再评估）",
		str(_next_dec_wait.get("action", "")) == "wait" and str(_next_dec_wait.get("reason", "")) == "no_known_dela_demand" \
		and int(_next_dec_wait.get("intel_day", -1)) >= 10 \
		and bool(_next_dec_go.get("should_depart", false)) and int(_next_dec_go.get("salt_stock", 0)) == 1 \
		and int(_lt.get("sold_qty", 0)) >= 1,
		"wait=%s go=%s" % [str(_next_dec_wait), str(_next_dec_go)])

	# 测一次真实 WSData 完整存读档体积与守恒
	var _save_dict: Dictionary = WSData.get_save_data()
	var _save_bytes: int = var_to_bytes(_save_dict).size()
	var _mbg_bytes: int = var_to_bytes(WSData.economy_data[C.DATA_KEY]).size()
	print("  [真实大地图·存档体积] total_save=%dB market_bg=%dB" % [_save_bytes, _mbg_bytes])
	_check("完整 WSData 存档中 market_bg 含 1A 仍保持轻量（< 25KB，实测 %dB）" % _mbg_bytes,
		_mbg_bytes > 500 and _mbg_bytes < 25600)


# ------------------------------------------------------------------ 2. 玩家干预对比（不管 vs 先买走余布）

func _test_player_intervention_comparison() -> void:
	print("--- [2] Player Intervention Comparison (No Action vs Buy Surplus Linen First) ---")
	# 局 A：玩家不管
	var _s_a: Dictionary = P1A.build_isolation_state({"day": 20, "consignor_linen": 2})
	WSData.economy_data[C.DATA_KEY] = _s_a
	WSData.system_counter = 20.0
	var _dep_a: Dictionary = P1A.create_delegation_and_load(_s_a, 20, {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "salt_seller_actor": C.ACTOR_DELA_CARRIER,
	})
	var _t_a: Dictionary = {
		"uid": str(_dep_a["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"food_stock_value": 15.0, "team": [], P1A.TEAM_DELEGATION_KEY: str(_dep_a["delegation_id"]),
	}
	# 在途期间玩家试图通过已有市场把光村亚麻布买走 → 库存已为 0，不能买走在途货！
	var _lv_linen_while_transit: int = int(_s_a["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN])
	EconomyMarketBgUtils.on_player_grocery_trade(P1A.ORIGIN_LOC, {}, {C.GOODS_LINEN: 2})
	var _in_transit_linen_qty: int = 0
	for _tr in _s_a["in_transit"]:
		if _tr is Dictionary and P1A.is_pilot_transit_item(_tr) and str(_tr.get("goods_uid", "")) == C.GOODS_LINEN:
			_in_transit_linen_qty += int(_tr["qty"])
	var _arr_a: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _t_a, _s_a, {"day": 22})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t_a, _s_a, {"day": 24, "surviving_nop": 5})

	# 局 B：同起点，玩家先在光村已有市场（本地市集清仓卡）买走 1 匹余布
	var _s_b: Dictionary = P1A.build_isolation_state({"day": 20, "consignor_linen": 2})
	WSData.economy_data[C.DATA_KEY] = _s_b
	WSData.system_counter = 20.0
	WSData.update_money(5000, false)
	var _bag_before: int = EconomyMarketBgUtils._count_bag_goods(C.GOODS_LINEN)
	# 挂出光村可买余布清仓卡（真实通过 execute_offer("buy") 付款入包）
	_s_b["offers"].append({
		"id": "off_player_buy_1",
		"kind": "light_village_clearance",
		"type": "clearance",
		"title": "光村织户余布出售",
		"loc": P1A.ORIGIN_LOC,
		"seller_actor": C.ACTOR_LIGHT_VILLAGE,
		"goods_uid": C.GOODS_LINEN,
		"qty": 1,
		"total_cost": 140,
		"created_day": 20,
		"expire_day": 26,
	})
	var _buy_res: Dictionary = EconomyMarketBgUtils.execute_offer("off_player_buy_1", "buy")
	var _bag_after_buy: int = EconomyMarketBgUtils._count_bag_goods(C.GOODS_LINEN)
	var _dep_b: Dictionary = P1A.create_delegation_and_load(_s_b, 20, {
		"pre_provisioned_food_points": 15.0, "nop": 5, "round_trip_days": 4,
		"ignore_local_compare": true, "salt_seller_actor": C.ACTOR_DELA_CARRIER,
	})
	var _t_b: Dictionary = {
		"uid": str(_dep_b["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"food_stock_value": 15.0, "team": [], P1A.TEAM_DELEGATION_KEY: str(_dep_b["delegation_id"]),
	}
	var _arr_b: Dictionary = P1A.on_team_arrive_location(P1A.DEST_LOC, _t_b, _s_b, {"day": 22})
	P1A.on_team_return_home(P1A.ORIGIN_LOC, _t_b, _s_b, {"day": 24, "surviving_nop": 5})
	var _bag_after_return: int = EconomyMarketBgUtils._count_bag_goods(C.GOODS_LINEN)

	print("  [玩家干预对比] 局A装车=%d 成交=%d 德拉剩缺=%d | 局B玩家先买1匹后装车=%d 成交=%d 德拉剩缺=%d 背包布:%d->%d->%d" % [
		int(_dep_a["delegation"]["outbound_qty"]), int(_arr_a["sold_qty"]), int(_s_a["actors"][C.ACTOR_DELA_HH]["pilot_linen_shortage"]),
		int(_dep_b["delegation"]["outbound_qty"]), int(_arr_b["sold_qty"]), int(_s_b["actors"][C.ACTOR_DELA_HH]["pilot_linen_shortage"]),
		_bag_before, _bag_after_buy, _bag_after_return
	])
	_check("玩家不能买走在途货（在途2匹完好）",
		_lv_linen_while_transit == 0 and _in_transit_linen_qty == 2)
	_check("同起点玩家先买走1匹布：装车量2->1、实际成交2->1、已付款物品不消失且全图守恒",
		bool(_buy_res["ok"]) and _bag_after_buy == _bag_before + 1 and _bag_after_return == _bag_after_buy \
		and int(_dep_a["delegation"]["outbound_qty"]) == 2 and int(_dep_b["delegation"]["outbound_qty"]) == 1 \
		and int(_arr_a["sold_qty"]) == 2 and int(_arr_b["sold_qty"]) == 1 \
		and int(_s_a["actors"][C.ACTOR_DELA_HH]["pilot_linen_shortage"]) == 0 \
		and int(_s_b["actors"][C.ACTOR_DELA_HH]["pilot_linen_shortage"]) == 1 \
		and bool(P1A.verify_three_ledgers(_s_a)["ok"]) and bool(P1A.verify_three_ledgers(_s_b)["ok"]))


# ------------------------------------------------------------------ 3. 离开 30 天 vs 在附近不干预对照

func _run_30_day_world_trial(_player_far_away: bool) -> Dictionary:
	var _ok: bool = await _boot_fresh_world(1)
	if not _ok:
		return {"ok": false}
	_clear_hostile_teams_near_route()
	var _lv_node: MWLocationVillage = GlobalLocationData.get_location_node(P1A.ORIGIN_LOC) as MWLocationVillage
	var _player_node: MWTeam = WSData.get_player_team_node()
	if _player_node != null and _lv_node != null:
		if _player_far_away:
			# 把玩家放在地图最远处，不打开任何市场 UI
			_player_node.global_position = GlobalLocationData.get_location_point(C.LOC_IDORA)
		else:
			_player_node.global_position = _lv_node.global_position + Vector2(80, 0)

	# 同步放置一支任命英雄分队，验证 30 天内绝不被试点误接管
	var _hero_uid: String = "test_appointed_squad_30d"
	var _hero_team_json: Dictionary = {
		"uid": _hero_uid,
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"appointed_leader_uid": "hero_0001",
		"origin_location_code": P1A.ORIGIN_LOC,
		"target_location_code": P1A.DEST_LOC,
		"position": _lv_node.global_position + Vector2(120, 40),
		"money": 100,
		"food_stock_value": 100.0,
		"team": [{"uid": "regular_soldier_0001", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER, "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE}],
	}
	WSData.save_other_team(_hero_team_json)

	var _state: Dictionary = EconomyMarketBgUtils.get_state()
	P1A.ensure_pilot_state(_state, true)
	var _t0: int = Time.get_ticks_usec()
	var _wait_days: int = 0
	var _dispatch_days: int = 0
	var _max_active_dels: int = 0
	var _dup_pilot_teams: int = 0
	var _inv_fail_days: int = 0

	for _day in range(2, 32):
		WSData.system_counter = float(_day)
		_mworld._on_mw_clock_and_day_light_controller_to_day_sign()
		# 每隔 3 天模拟一次村庄经济回合触发决策（不打开任何 UI）
		if _day % 3 == 0:
			var _d_res: Dictionary = P1A.try_dispatch_from_village(_lv_node)
			TeamUtils.flush_queued_teams()
			if bool(_d_res.get("ok", false)):
				_dispatch_days += 1
				# 推进若干帧模拟真实到站与回村（如自然地图步数不够则在到达测试已验过的基础上校验完整闭环）
				var _tuid: String = str(_d_res["team_uid"])
				var _tn = WSData.get_team_node(_tuid)
				if _tn != null and is_instance_valid(_tn):
					# 先测不重复建队
					var _pilot_cnt: int = 0
					for _k in WSData.other_team_data.keys():
						var _ot = WSData.other_team_data[_k]
						if _ot is Dictionary and P1A.is_pilot_team_json(_ot):
							_pilot_cnt += 1
					if _pilot_cnt > 1:
						_dup_pilot_teams += 1
					# 走正式到站与回村回调
					var _dela_n: MWLocationBase = GlobalLocationData.get_location_node(P1A.DEST_LOC)
					_tn.in_location_code = P1A.DEST_LOC
					_dela_n.trade(_tn.json)
					_tn.in_location_code = P1A.ORIGIN_LOC
					_tn.trade_recycle()
					_tn.delete(false)
			else:
				_wait_days += 1
		var _p_now: Dictionary = P1A.get_pilot_state_readonly(_state)
		_max_active_dels = maxi(_max_active_dels, _p_now.get("delegations", {}).size())
		if not bool(P1A.verify_three_ledgers(_state)["ok"]):
			_inv_fail_days += 1

	var _elapsed_ms: float = float(Time.get_ticks_usec() - _t0) / 1000.0
	var _save_bytes: int = var_to_bytes(WSData.get_save_data()).size()
	var _mbg_bytes: int = var_to_bytes(WSData.economy_data[C.DATA_KEY]).size()
	var _hero_untouched: bool = WSData.other_team_data.has(_hero_uid) and not P1A.is_pilot_team_json(WSData.other_team_data[_hero_uid])
	var _p_final: Dictionary = P1A.get_pilot_state_readonly(_state)
	return {
		"ok": true,
		"elapsed_ms": _elapsed_ms,
		"save_bytes": _save_bytes,
		"mbg_bytes": _mbg_bytes,
		"dispatch_days": _dispatch_days,
		"wait_days": _wait_days,
		"open_dels": _p_final.get("delegations", {}).size(),
		"max_active_dels": _max_active_dels,
		"dup_pilot_teams": _dup_pilot_teams,
		"inv_fail_days": _inv_fail_days,
		"hero_untouched": _hero_untouched,
		"lv_cash": int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]),
		"lv_linen": int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN]),
		"lv_salt": int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_SALT]),
		"driver_cash": int(_p_final["driver_hh"]["cash"]),
		"history_count": _p_final.get("history", []).size(),
	}


func _test_30_days_away_vs_nearby() -> void:
	print("--- [3] 30 Days Away vs Nearby (No Intervention) ---")
	var _away: Dictionary = await _run_30_day_world_trial(true)
	var _near: Dictionary = await _run_30_day_world_trial(false)
	print("  [离开30天] dispatch=%d wait=%d open=%d dup=%d inv_fail=%d lv_cash=%d linen=%d salt=%d drv=%d time=%.1fms mbg=%dB save=%dB" % [
		int(_away["dispatch_days"]), int(_away["wait_days"]), int(_away["open_dels"]), int(_away["dup_pilot_teams"]),
		int(_away["inv_fail_days"]), int(_away["lv_cash"]), int(_away["lv_linen"]), int(_away["lv_salt"]),
		int(_away["driver_cash"]), float(_away["elapsed_ms"]), int(_away["mbg_bytes"]), int(_away["save_bytes"])
	])
	print("  [附近30天] dispatch=%d wait=%d open=%d dup=%d inv_fail=%d lv_cash=%d linen=%d salt=%d drv=%d time=%.1fms mbg=%dB save=%dB" % [
		int(_near["dispatch_days"]), int(_near["wait_days"]), int(_near["open_dels"]), int(_near["dup_pilot_teams"]),
		int(_near["inv_fail_days"]), int(_near["lv_cash"]), int(_near["lv_linen"]), int(_near["lv_salt"]),
		int(_near["driver_cash"]), float(_near["elapsed_ms"]), int(_near["mbg_bytes"]), int(_near["save_bytes"])
	])
	_check("玩家离开30天：零未结行程、零重复队、零守恒误差、英雄分队未被误接管",
		bool(_away["ok"]) and int(_away["open_dels"]) == 0 and int(_away["dup_pilot_teams"]) == 0 \
		and int(_away["inv_fail_days"]) == 0 and bool(_away["hero_untouched"]) \
		and (int(_away["dispatch_days"]) > 0 or int(_away["wait_days"]) > 0))
	_check("离开30天与在附近不干预核心收支完全一致（观察距离不改变同一件事收支）",
		int(_away["lv_cash"]) == int(_near["lv_cash"]) and int(_away["lv_linen"]) == int(_near["lv_linen"]) \
		and int(_away["lv_salt"]) == int(_near["lv_salt"]) and int(_away["driver_cash"]) == int(_near["driver_cash"]) \
		and int(_away["dispatch_days"]) == int(_near["dispatch_days"]) and int(_away["wait_days"]) == int(_near["wait_days"]),
		"away=%s near=%s" % [str(_away), str(_near)])
	await _teardown_world()
