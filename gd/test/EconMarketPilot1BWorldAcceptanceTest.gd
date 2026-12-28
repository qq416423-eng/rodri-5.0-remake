# 经营支柱 第一阶段 1B & 第一阶段整体验收：真实大地图商队实走往返 + 多地多队 30 天对照 + 60 天断路恢复验收
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconMarketPilot1BWorldAcceptanceTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")
const P1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null


func _ready() -> void:
	print("=== EconMarketPilot1BWorldAcceptanceTest START ===")
	await _test_real_world_caravan_roundtrip()
	await _test_real_world_lord_replenish_constraint()
	await _test_stage1_30_day_multi_entity_acceptance()
	await _test_60_day_no_war_disruption_and_recovery()
	print("ECON_PILOT_1B_WORLD_ACCEPTANCE_TEST pass=%d fail=%d" % [_pass, _fail])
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
	_character["name"] = "1B整体验收"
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
	EconomyMarketBgUtils.reset_state(_start_day - 1, "default")
	WSData.system_counter = float(_start_day)
	EconomyMarketBgUtils.on_day_pass()
	var _st: Dictionary = EconomyMarketBgUtils.get_state()
	P1A.ensure_pilot_state(_st, true)
	P1B.ensure_1b_state(_st, true)
	return true


func _clear_robbers() -> void:
	for _uid in WSData.team_node_info.keys().duplicate():
		var _tn = WSData.get_team_node(str(_uid))
		if _tn != null and is_instance_valid(_tn) and not _tn.is_player:
			if _tn.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
				_tn.delete(false)


# ------------------------------------------------------------------ 1. 真实大地图商队往返（德拉 -> 克里斯塔拉 -> 德拉）

func _test_real_world_caravan_roundtrip() -> void:
	print("--- [1] Real World Map Merchant Caravan Round-Trip (德拉 -> 克里斯塔拉 -> 德拉) ---")
	var _ok: bool = await _boot_fresh_world(10)
	_check("真实 MWorldScene 启动成功", _ok)
	if not _ok:
		return
	_clear_robbers()

	var _dela_city: MWLocationCity = GlobalLocationData.get_location_node(C.LOC_DELA) as MWLocationCity
	var _kris_city: MWLocationCity = GlobalLocationData.get_location_node(C.LOC_KRISTALA) as MWLocationCity
	var _state: Dictionary = EconomyMarketBgUtils.get_state()
	_state["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_LINEN] = 10
	_state["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_state["actors"][C.ACTOR_KRISTALA_DEPOT]["stock"][C.GOODS_LINEN] = 0
	_state["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_LINEN] = 8800
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12200
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["produced"] = P1A._zero_stock()
	_state["stats"]["consumed"] = P1A._zero_stock()
	_state["stats"]["player_net_sold"] = P1A._zero_stock()
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)

	var _car_cash0: int = int(_state["actors"][C.ACTOR_DELA_CARRIER]["cash"])
	EconomyStage2MarketUtils.publish_closing_quotes(_state, int(WSData.get_system_counter()) - 1)
	var _disp: Dictionary = P1B.try_dispatch_caravan_from_city(_dela_city, {
		"only_goods_uid": C.GOODS_LINEN,
		"candidate_dests": [C.LOC_KRISTALA],
		"pre_provisioned_food_points": 30.0,
	})
	TeamUtils.flush_queued_teams()
	await get_tree().process_frame
	var _team_uid: String = str(_disp.get("team_uid", ""))
	var _trip_id: String = str(_disp.get("trip_id", ""))
	var _tn: MWTeam = WSData.get_team_node(_team_uid)
	_check("德拉真实生成 MWTeamMerchantConvoy 节点且绑定唯一 trip_id",
		bool(_disp["ok"]) and _tn != null and _tn is MWTeamMerchantConvoy \
		and int(_tn.json.get("money", -1)) == 0 and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]))
	if _tn == null:
		return

	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	var _moved: float = 0.0
	var _prev_pos: Vector2 = _tn.global_position
	var _saw_dest: bool = false
	var _saw_home: bool = false
	for _f in range(7200):
		await get_tree().physics_frame
		if is_instance_valid(_tn):
			_moved += _prev_pos.distance_to(_tn.global_position)
			_prev_pos = _tn.global_position
		var _p1b: Dictionary = P1B.get_1b_readonly(_state)
		if not _saw_dest and _p1b["caravan_trips"].has(_trip_id):
			if bool(_p1b["caravan_trips"][_trip_id].get("dest_settled", false)):
				_saw_dest = true
				print("  [真实商队·抵克里斯塔拉] frame=%d moved=%.1fpx sold=%d escrow=%d" % [
					_f, _moved, int(_p1b["caravan_trips"][_trip_id]["sold_qty"]), int(_p1b["caravan_trips"][_trip_id]["escrow_proceeds"])
				])
		if _saw_dest and not _p1b["caravan_trips"].has(_trip_id):
			_saw_home = true
			for _w in range(6):
				if not WSData.other_team_data.has(_team_uid):
					break
				await get_tree().physics_frame
			break
	get_tree().paused = true

	var _p1b_end: Dictionary = P1B.get_1b_readonly(_state)
	var _led: Dictionary = _p1b_end["carrier_ledgers"][C.ACTOR_DELA_CARRIER]
	print("  [真实商队·回德拉] moved=%.1fpx cash:%d->%d total_profit=%d trips=%d inv=%s" % [
		_moved, _car_cash0, int(_state["actors"][C.ACTOR_DELA_CARRIER]["cash"]),
		int(_led["total_profit"]), int(_led["profit_trips"]) + int(_led["loss_trips"]),
		str(EconomyMarketBgUtils.verify_invariants(_state)["ok"])
	])
	_check("真实商队大地图往返克里斯塔拉并完成盈利结算、工钱支付与退场清理",
		_moved > 100.0 and _saw_dest and _saw_home and not WSData.other_team_data.has(_team_uid) \
		and int(_led["profit_trips"]) >= 1 and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		"moved=%.1f dest=%s home=%s" % [_moved, str(_saw_dest), str(_saw_home)])


# ------------------------------------------------------------------ 2. 真实 MWTeamLord 节点补兵粮饷实测

func _test_real_world_lord_replenish_constraint() -> void:
	print("--- [2] Real MWTeamLord (lord_hero_0003) Replenish Hook ---")
	var _state: Dictionary = EconomyMarketBgUtils.get_state()
	var _ls: Dictionary = P1B.get_1b_readonly(_state)["lord_supply"][P1B.PILOT_LORD_UID]
	var _lord_node: MWTeamLord = null
	for _tn in WSData.team_node_info.values():
		if _tn is MWTeamLord and is_instance_valid(_tn) and str(_tn.json.get("leader_uid", "")) == P1B.PILOT_LORD_UID:
			_lord_node = _tn
			break
	if _lord_node == null:
		var _ljson: Dictionary = TeamUtils.generate_lord_team_json(P1B.PILOT_LORD_UID, true)
		_mworld.create_team(_ljson)
		_lord_node = WSData.get_team_node(str(_ljson["uid"])) as MWTeamLord
	_check("真实大地图存在德拉领主节点（lord_hero_0003）", _lord_node != null)
	if _lord_node == null:
		return

	_lord_node.in_location_code = C.LOC_DELA
	# 地图战斗后可能有伤兵。口粮和旧兵军饷按全部存活人数准备，新增人数仍按现役核验。
	if _lord_node.team_info.count == _lord_node.team_info.total:
		for member in _lord_node.json.team:
			if member.htype == BSSoldierConstants.H_TYPE_ENUM.SOLDIER and member.living_status == BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
				member.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY
				break
		_lord_node.refresh_nop_info()
	var _nop_before: int = _lord_node.team_info.count
	var _living: int = _lord_node.team_info.total
	_check("补兵场景含伤兵且口粮按全员计", _living > _nop_before and _living == P1A._count_living_nop_from_json(_lord_node.json))
	print("  [德拉补兵] 现役=%d 存活=%d" % [_nop_before, _living])
	_lord_node.json["food_stock_value"] = float(_living) * 0.15 * 5.0 # 刚好只够旧兵
	_ls["treasury_cash"] = _living * 4 + 400 # 充足军费（覆盖旧兵 4 天军饷 + 新招），单测粮约束
	_ls["granary_bread_units"] = 0
	_ls["granary_food_points"] = 0.0
	_state["invariant_initial_cash"] = EconomyMarketBgUtils.get_total_cash(_state)
	_state["stats"]["produced"] = P1A._zero_stock()
	_state["stats"]["consumed"] = P1A._zero_stock()
	_state["stats"]["player_net_sold"] = P1A._zero_stock()
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)

	# 粮仓无余粮 → 调真实 MWTeamLord.custom_npc_replenish_soldier(3) 必须被粮约束拦住（人数不增！）
	_lord_node.custom_npc_replenish_soldier(3)
	var _nop_after_blocked: int = _lord_node.team_info.count
	_check("真实领主节点粮仓无粮时补兵被真实拦截（人数保持 %d）" % _nop_before,
		_nop_after_blocked == _nop_before, "before=%d after=%d" % [_nop_before, _nop_after_blocked])

	# 补入真实面包进粮仓，再次调用真实补兵 → 成功补足 3 人并真扣军费！
	_ls["granary_bread_units"] = 2
	_state["stats"]["initial_goods"] = EconomyMarketBgUtils.get_total_goods(_state)
	var _t_before: int = int(_ls["treasury_cash"])
	_lord_node.custom_npc_replenish_soldier(3)
	var _nop_after_ok: int = _lord_node.team_info.count
	_check("真实领主节点补粮后成功补兵 +3，真实扣领地军费且全图守恒",
		_nop_after_ok == _nop_before + 3 and int(_ls["treasury_cash"]) == _t_before - 75 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		"nop=%d->%d treasury=%d->%d" % [_nop_before, _nop_after_ok, _t_before, int(_ls["treasury_cash"])])


# ------------------------------------------------------------------ 3. 第一阶段整体验收：多地多队 30 天（远离 vs 附近不干预）

func _run_30_day_multi_entity(_player_far: bool) -> Dictionary:
	var _ok: bool = await _boot_fresh_world(1)
	if not _ok:
		return {"ok": false}
	_clear_robbers()
	var _lv: MWLocationVillage = GlobalLocationData.get_location_node(P1A.ORIGIN_LOC) as MWLocationVillage
	var _wv: MWLocationVillage = GlobalLocationData.get_location_node("MWVillage0012") as MWLocationVillage
	var _iav: MWLocationVillage = GlobalLocationData.get_location_node("MWVillage0014") as MWLocationVillage
	var _dela: MWLocationCity = GlobalLocationData.get_location_node(C.LOC_DELA) as MWLocationCity
	var _kris: MWLocationCity = GlobalLocationData.get_location_node(C.LOC_KRISTALA) as MWLocationCity
	var _player: MWTeam = WSData.get_player_team_node()
	if _player != null:
		_player.global_position = GlobalLocationData.get_location_point(C.LOC_IDORA if _player_far else C.LOC_DELA)

	var _state: Dictionary = EconomyMarketBgUtils.get_state()
	var _t0: int = Time.get_ticks_usec()
	var _v_trips: int = 0
	var _c_trips: int = 0
	var _inv_fails: int = 0

	for _day in range(2, 32):
		WSData.system_counter = float(_day)
		_mworld._on_mw_clock_and_day_light_controller_to_day_sign()

		if _day % 4 == 0:
			# 光村 / 翼村 / 铁锚村分别决策与正式交割
			for _vpair in [[_lv, "1a"], [_wv, "1b"], [_iav, "1b"]]:
				var _vn: MWLocationVillage = _vpair[0]
				if _vn == null:
					continue
				var _mode: String = str(_vpair[1])
				var _dr: Dictionary = P1A.try_dispatch_from_village(_vn) if _mode == "1a" else P1B.try_dispatch_subvillage(_vn)
				TeamUtils.flush_queued_teams()
				if bool(_dr.get("ok", false)):
					_v_trips += 1
					var _tn = WSData.get_team_node(str(_dr["team_uid"]))
					if _tn != null and is_instance_valid(_tn):
						var _dest_c: String = str(_tn.json["target_location_code"])
						var _dn: MWLocationBase = GlobalLocationData.get_location_node(_dest_c)
						_tn.in_location_code = _dest_c
						if _dn != null:
							_dn.trade(_tn.json)
						_tn.in_location_code = _vn.get_location_code()
						_tn.trade_recycle()
						_tn.delete(false)

		if _day % 5 == 0:
			# 德拉 / 克里斯塔拉商队决策与正式交割
			for _cn in [_dela, _kris]:
				if _cn == null:
					continue
				var _cr: Dictionary = P1B.try_dispatch_caravan_from_city(_cn)
				TeamUtils.flush_queued_teams()
				if bool(_cr.get("ok", false)):
					_c_trips += 1
					var _ctn = WSData.get_team_node(str(_cr["team_uid"]))
					if _ctn != null and is_instance_valid(_ctn):
						var _dc: String = str(_ctn.json["target_location_code"])
						var _dcn: MWLocationBase = GlobalLocationData.get_location_node(_dc)
						_ctn.in_location_code = _dc
						if _dcn != null:
							_dcn.trade(_ctn.json)
						_ctn.in_location_code = _cn.get_location_code()
						_ctn.trade_recycle()
						_ctn.delete(false)

		if not bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]):
			_inv_fails += 1

	var _ms: float = float(Time.get_ticks_usec() - _t0) / 1000.0
	var _mbg_bytes: int = var_to_bytes(WSData.economy_data[C.DATA_KEY]).size()
	var _p1b: Dictionary = P1B.get_1b_readonly(_state)
	return {
		"ok": true,
		"ms": _ms,
		"mbg_bytes": _mbg_bytes,
		"v_trips": _v_trips,
		"c_trips": _c_trips,
		"inv_fails": _inv_fails,
		"open_caravans": _p1b["caravan_trips"].size(),
		"open_1a": P1A.get_pilot_state_readonly(_state)["delegations"].size(),
		"dela_cash": int(_state["actors"][C.ACTOR_DELA_HH]["cash"]),
		"kris_cash": int(_state["actors"][C.ACTOR_KRISTALA_HH]["cash"]),
		"lv_cash": int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]),
		"wv_cash": int(_state["actors"][C.ACTOR_WING_VILLAGE]["cash"]),
		"blue_cash": int(_state["actors"][C.ACTOR_BLUE_BANNER]["cash"]),
		"dela_car_cash": int(_state["actors"][C.ACTOR_DELA_CARRIER]["cash"]),
	}


func _test_stage1_30_day_multi_entity_acceptance() -> void:
	print("--- [3] Stage 1 Full Acceptance: 30-Day Multi-City/Multi-Squad (Away vs Nearby) ---")
	var _away: Dictionary = await _run_30_day_multi_entity(true)
	var _near: Dictionary = await _run_30_day_multi_entity(false)
	print("  [多地多队30天·远离] v_trips=%d c_trips=%d open=%d/%d inv_fail=%d time=%.1fms mbg=%dB | dela=%d kris=%d lv=%d wv=%d" % [
		int(_away["v_trips"]), int(_away["c_trips"]), int(_away["open_1a"]), int(_away["open_caravans"]),
		int(_away["inv_fails"]), float(_away["ms"]), int(_away["mbg_bytes"]),
		int(_away["dela_cash"]), int(_away["kris_cash"]), int(_away["lv_cash"]), int(_away["wv_cash"])
	])
	print("  [多地多队30天·附近] v_trips=%d c_trips=%d open=%d/%d inv_fail=%d time=%.1fms mbg=%dB | dela=%d kris=%d lv=%d wv=%d" % [
		int(_near["v_trips"]), int(_near["c_trips"]), int(_near["open_1a"]), int(_near["open_caravans"]),
		int(_near["inv_fails"]), float(_near["ms"]), int(_near["mbg_bytes"]),
		int(_near["dela_cash"]), int(_near["kris_cash"]), int(_near["lv_cash"]), int(_near["wv_cash"])
	])
	_check("多地多队离开30天：村民与商队多线运转、零未结行程、零守恒误差、存档轻量（<30KB）",
		bool(_away["ok"]) and int(_away["v_trips"]) >= 1 and int(_away["c_trips"]) >= 1 \
		and int(_away["open_1a"]) == 0 and int(_away["open_caravans"]) == 0 \
		and int(_away["inv_fails"]) == 0 and int(_away["mbg_bytes"]) < 30720)
	_check("多地多队30天：玩家远离与在附近不干预核心余额/行程数完全一致",
		int(_away["v_trips"]) == int(_near["v_trips"]) and int(_away["c_trips"]) == int(_near["c_trips"]) \
		and int(_away["dela_cash"]) == int(_near["dela_cash"]) and int(_away["kris_cash"]) == int(_near["kris_cash"]) \
		and int(_away["lv_cash"]) == int(_near["lv_cash"]) and int(_away["wv_cash"]) == int(_near["wv_cash"]) \
		and int(_away["blue_cash"]) == int(_near["blue_cash"]) and int(_away["dela_car_cash"]) == int(_near["dela_car_cash"]))


# ------------------------------------------------------------------ 4. 08 第五步：无战争 60 天 + 断路与恢复

func _test_60_day_no_war_disruption_and_recovery() -> void:
	print("--- [4] 60-Day No-War Simulation with Disruption & Organic Recovery ---")
	var _state: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	_state["sim_ticks"] = 1
	P1A.ensure_pilot_state(_state, true)
	P1B.ensure_1b_state(_state, true)
	WSData.economy_data[C.DATA_KEY] = _state

	var _inv_fails: int = 0
	var _pauses: int = 0
	var _switches: int = 0
	var _trips_done: int = 0
	var _recovered_after_disrupt: bool = false
	var next_day := {}

	for _day in range(2, 62):
		WSData.system_counter = float(_day)
		EconomyMarketBgUtils.step_days(_state, 1)
		# 第 20~28 天：封锁德拉<->克里斯塔拉主道，观察商队绕道或停班
		if _day == 20:
			P1B.set_route_disruption(_state, C.LOC_DELA, C.LOC_KRISTALA, 28, "flood_block")
		if _day == 29:
			P1B.clear_route_disruption(_state, C.LOC_DELA, C.LOC_KRISTALA)
		# 后台在途时实车不能重复发车，逐日观察实际空档。模拟归队前不再派同一辆车。
		for _cid in [C.ACTOR_DELA_CARRIER, C.ACTOR_BLUE_BANNER]:
			if _day < next_day.get(_cid, 0):
				continue
			var _d: Dictionary = P1B.create_caravan_trip_and_load(_state, _cid, _day, {"pre_provisioned_food_points": 25.0})
			if bool(_d.get("ok", false)):
				next_day[_cid] = _day + 3
				_trips_done += 1
				if str(_d["plan"].get("action", "")) == "route_switch":
					_switches += 1
				if _day >= 30 and str(_d["trip"]["dest_loc"]) in [C.LOC_KRISTALA, C.LOC_DELA]:
					_recovered_after_disrupt = true
				var _t: Dictionary = {
					"uid": str(_d["team_uid"]), "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY,
					"food_stock_value": 25.0, "team": [],
					P1B.TEAM_CARAVAN_TRIP_KEY: str(_d["trip_id"]), P1B.TEAM_CARAVAN_CARRIER_KEY: _cid,
				}
				P1B.on_caravan_arrive_dest(str(_d["trip"]["dest_loc"]), _t, _state, {"day": _day + 1})
				P1B.on_caravan_return_home(str(_d["trip"]["origin_loc"]), _t, _state, {"day": _day + 2, "surviving_nop": 12})
			else:
				_pauses += 1
		if not bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]):
			_inv_fails += 1

	print("  [60天无战断路恢复] trips=%d switches=%d pauses=%d recovered=%s inv_fails=%d" % [
		_trips_done, _switches, _pauses, str(_recovered_after_disrupt), _inv_fails
	])
	_check("60天无战仿真含断路与恢复：有真实发车/改道或停班、断路后复工、全程60天零守恒误差",
		_inv_fails == 0 and _trips_done >= 2 and (_switches >= 1 or _pauses >= 1) and _recovered_after_disrupt)
	await _teardown_world()
