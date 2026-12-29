# 让导航、警戒区、碰撞和原版 NPC 战斗自行推进，不手填胜负或伤亡。
extends "res://gd/test/EconRoadDefenseTest.gd"

func _ready() -> void:
    await _setup_world()
    await get_tree().physics_frame
    await _march()
    print("ROAD_MARCH pass=", _pass, " fail=", _fail)
    get_tree().quit(0 if _fail == 0 else 1)


func _march() -> void:
    seed(20261229)
    var player: MWTeam = WSData.get_player_team_node()
    WSData.update_money(5000 - WSData.get_player_money(), true)
    WSData.system_counter = 1
    var market := B.reset_state(1, "default")
    player.is_in_location = true
    player.in_location_code = Place
    GlobalTempData.set_current_location_code(Place)
    var origin: Vector2 = GlobalLocationData.get_location_point(Place)
    _create_squad(origin)
    var leader: MWTeamVillager = _squad_node
    _freeze(leader, origin)
    var copy: Dictionary = leader.json.duplicate(true)
    copy.erase("uid")
    copy.appointed_leader_uid = "road_patrol"
    copy.team_name = "巡逻护军"
    _mworld.create_team(copy)
    var guard := WSData.get_team_node(copy.uid) as MWTeamVillager
    _freeze(guard, origin)
    var cart: Dictionary = Cart.create_hired_caravan_from_ws(Place).caravan
    # 从真实布告栏按钮进入，避免漏传英雄和商队编号。
    var board := EconomyBountyBoardInterface.new()
    board.location_code = Place
    var panel := VBoxContainer.new()
    add_child(panel)
    var menu := Menu.new()
    board._show_local_management(panel, menu, "overview")
    _board_click(panel, "自建商队")
    _board_click(panel, "测试分队")
    _check("布告栏把正确的分队交给正确的车队", cart.get("map_team_uid") == leader.json.uid)
    board._show_local_management(panel, menu, "self_caravan")
    _board_click(panel, "安排分队随车护送")
    _board_click(panel, "巡逻护军")
    _check("车队和护卫同时出发", cart.get("escort_uid") == guard.json.uid)
    panel.queue_free()
    board.free()
    Cart.on_day_pass(market, 1)
    for node in [guard, leader]:
        node.set_physics_process(true)
        node.status_machine_node.start()
    var max_gap := 0.0
    for tick in range(300):
        await get_tree().physics_frame
        max_gap = maxf(max_gap, guard.global_position.distance_to(leader.global_position))
    var distance := leader.global_position.distance_to(origin)
    print("MARCH distance=",distance," max_gap=",max_gap," leader=",leader.global_position," guard=",guard.global_position," speed=",leader.velocity)
    _check("随车行进且不掉队", distance > 20 and max_gap < 32 and guard.global_position.distance_to(origin) > 5)
    var enemy := _gang("road-contact", leader.global_position + leader.velocity.normalized() * 22)
    enemy.set_physics_process(true)
    for tick in range(120):
        await get_tree().physics_frame
        if cart.has("encounter") and guard.get_current_battle_id() != "":
            break
    var id: String = leader.get_current_battle_id()
    _check("警戒区实际发现并触发拦截", cart.has("encounter") and not id.is_empty() and enemy.get_current_battle_id() == id, str(enemy.warning_team_list.size()))
    if id.is_empty():
        return
    _check("护卫自己赶到并加入", guard.get_current_battle_id() == id and guard.get_battle_team_type_enum() == leader.get_battle_team_type_enum())
    var saved: Dictionary = JSON.parse_string(JSON.stringify(WSData.get_save_data()))
    var cart_save: Dictionary = saved.economy_data[EconomyMarketBgConstants.DATA_KEY][Cart.CARAVANS_KEY].list[cart.caravan_id]
    _check("存档持有同一场交战和两队编号", saved.battle_data.has(id) and cart_save.encounter.battle == id and cart_save.escort_uid == guard.json.uid and saved.other_team_data[guard.json.uid].field_order.target == leader.json.uid)
    DialogueCustomUtils.recall_appointed_hero()
    _check("接战中不可撤掉护卫", WSData.get_team_node(guard.json.uid) == guard and not guard.is_queued_for_deletion())
    var engine := HandleNpcBattleTool.new()
    var cargo: Dictionary = cart.owned_cargo.duplicate()
    var cash: int = cart.working_cash
    var timer := 0
    while WSData.has_battle_id(id) and timer < 300:
        engine._handle_npc_battle_by_battle_id(id, 3.0)
        timer += 1
    engine.free()
    print("MARCH battle_ticks=",timer," status=",cart.status," report=",cart.last_report)
    _check("原版自动战斗结算，车货守恒", not WSData.has_battle_id(id) and not cart.has("encounter") and B.verify_invariants(market).ok)
    _check("护军守货成功", cart.status == "en_route" and cart.working_cash == cash and cart.owned_cargo == cargo)
    if cart.status == "en_route" and not leader.is_queued_for_deletion():
        var previous := leader.global_position
        for tick in range(120):
            await get_tree().physics_frame
        _check("战后继续跑商", leader.global_position.distance_to(previous) > 1 and leader.current_target_location_code == cart.dest_loc)


func _board_click(panel: Control, label: String) -> void:
    for button in panel.find_children("*", "Button", true, false):
        if button.text.begins_with(label):
            button.pressed.emit()
            return
    _check("布告栏找不到按钮 " + label, false)
