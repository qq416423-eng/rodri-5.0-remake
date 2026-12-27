# 复用光村实车场景。只移动玩家主队，不写集合、跟车、交接或结算字段。
extends "res://gd/test/EconMarketPilot1AWorldTest.gd"

const S4 = preload("res://gd/util/EconomyStage4MercenaryUtils.gd")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if await _boot_fresh_world(10):
		_clear_hostile_teams_near_route()
		await _follow()
	else:
		_check("大地图启动", false)
	print("ECON_ESCORT_MAP pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail else 0)


func _follow() -> void:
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
	var village := GlobalLocationData.get_location_node(P1A.ORIGIN_LOC) as MWLocationVillage
	var trip := P1A.try_dispatch_from_village(village, {"ignore_local_compare": true})
	TeamUtils.flush_queued_teams()
	await get_tree().process_frame
	var cart: MWTeam = WSData.get_team_node(str(trip.get("team_uid", "")))
	_check("实车发车", is_instance_valid(cart), str(trip))
	if not is_instance_valid(cart):
		return
	var ui := preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn").instantiate()
	add_child(ui)
	ui.init(C.LOC_LIGHT_VILLAGE)
	ui.press_tab("partner")
	var button := ui.find_child("Partner_escort_accept", true, false) as Button
	_check("光村布告栏护运入口", button != null)
	if not button:
		return
	button.pressed.emit()
	ui.queue_free()
	var jobs: Dictionary = S4.get_stage4_readonly(_state).escorts
	var job: Dictionary = jobs.values()[0]
	var before: int = WSData.get_player_money()
	var wait_at_dest := "--wait-at-dest" in OS.get_cmdline_user_args()
	var player: MWTeam = WSData.get_player_team_node()
	var dest: Vector2 = GlobalLocationData.get_location_point(C.LOC_DELA)
	print("ESCORT start ",cart.global_position," dest ",dest," player ",player.global_position)
	get_tree().paused = false
	for frame in range(3600):
		if job.settled or not is_instance_valid(cart):
			break
		player.global_position = dest if wait_at_dest else cart.global_position + Vector2(0, 12)
		await get_tree().physics_frame
		if frame % 300 == 0 and is_instance_valid(cart):
			print("ESCORT frame ", frame," ",cart.global_position," check ",job.checkpoints_verified)
	print("ESCORT result ",job)
	if wait_at_dest:
		_check("终点等待未集合", not job.gathered)
		_check("未跟车无酬", job.settled and job.refund_total == job.total_reserved and WSData.get_player_money() == before)
	else:
		_check("按实车距离自动集合及同行", job.gathered and job.checkpoints_verified >= 2)
		_check("无战斗到站发全款", job.settled and job.payout_total == job.total_reserved and WSData.get_player_money() == before + job.total_reserved)
	_check("护运结算守恒", EconomyMarketBgUtils.verify_invariants(_state).ok)
