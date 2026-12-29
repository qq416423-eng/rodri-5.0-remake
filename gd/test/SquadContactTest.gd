# 复用真实的大地图、分队和清剿匪队。手动推进追击帧以稳定复现导航坐标滞后。
extends "res://gd/test/EconDispatchRaidTest.gd"


func _ready() -> void:
    await _setup_world()
    await get_tree().physics_frame
    var first := EconomyDispatchRaidUtils.spawn_gang("contact-a", _village_code)
    var second := EconomyDispatchRaidUtils.spawn_gang("contact-b", _village_code)
    if not first.ok or not second.ok:
        push_error("未能创建测试匪队")
        get_tree().quit(1)
        return
    var enemy := WSData.get_team_node(first.team_uid)
    var other := WSData.get_team_node(second.team_uid)
    var origin := enemy.global_position - Vector2(40, 0)
    _create_squad(origin)
    var squad: MWTeamVillager = _squad_node
    var player: MWTeamPlayer = _mworld.player_team_node
    for node in [squad, enemy, other]:
        node.status_machine_node.stop()
        node.set_physics_process(false)
    squad.team_info.combat_power = 5000
    enemy.team_info.combat_power = 100
    other.team_info.combat_power = 100
    squad.warning_team_list = [enemy, other]
    # 领队等级、管理和协同影响索敌距离，主队接战支援仍为固定 80 像素。
    var radius := squad.get_effective_scan_radius()
    other.global_position = origin + Vector2(radius + 50, 0)
    squad.json.behavior_data = {"appointed_state": "COMBAT_FOLLOW"}
    squad.change_status_to_thinking()
    squad.status_thinking_action()
    var pursuit = squad.status_machine_node.get_node("Move/Pursue")
    var active := MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK

    # 只有真实接触才能开战。对调双方也不能绕过限制。
    enemy.global_position = origin + Vector2(32, 0)
    _check("32 像素边界不触发", TeamUtils.join_battle(squad, enemy).is_empty())
    _check("敌方发起也要接触", TeamUtils.join_battle(enemy, squad).is_empty())
    _check("健康小队不会因编制未满被迫休整", not squad.json.has("field_order") and squad.move_target_node == player)
    squad.team_info.hurt_nop = 1
    _check("低兵力且有伤兵时仍能自动休整", squad._try_wounded_auto_retreat())
    squad.team_info.hurt_nop = 0
    if squad.json.has("field_order"):
        squad.json.field_order.arrived = true
        squad.status_thinking_action()
    _check("伤愈后恢复跟随且不重复休整", not squad.json.has("field_order") and not squad.json.has("wounded_retreat_active") and squad.move_target_node == player)
    squad.team_info.hurt_nop = 1
    _check("第二次伤退可正常启动", squad._try_wounded_auto_retreat())
    squad.clear_field_order()
    squad.json.behavior_data = {"patrol_radius": 450}
    _check("手动改派时清除伤退快照", not squad.json.has("wounded_retreat_active") and squad.json.get("saved_behavior_stack", []).is_empty())
    var rations: float = squad.json.food_stock_value
    squad.json.food_stock_value = squad.team_info.get_npc_food_consume_day()
    _check("仅剩一天口粮不循环发起伤退", not squad._try_wounded_auto_retreat())
    squad.json.food_stock_value = rations
    _check("新巡逻岗位可再次伤退", squad._try_wounded_auto_retreat())
    squad.team_info.hurt_nop = 0
    squad._end_field_order()
    _check("再次伤愈恢复新巡逻岗位", squad.json.behavior_data.get("patrol_radius") == 450)
    squad.json.behavior_data = {"appointed_state":"COMBAT_FOLLOW"}
    squad.status_thinking_action()
    enemy.global_position = origin + Vector2(radius + 1, 0)
    _check("跟随作战拒绝警戒圈外一像素目标", squad.get_pursue_target_node() == null)
    enemy.global_position = origin + Vector2(radius, 0)
    _check("跟随作战在警戒边界允许发现", radius >= 80 and squad.get_pursue_target_node() == enemy)
    enemy.is_open_detact = false
    _scan(squad)
    _check("关闭检测时不锁定", squad.move_target_node == player)
    enemy.is_open_detact = true
    enemy.is_in_location = true
    _check("城内目标不锁定", squad.get_pursue_target_node() == null)
    enemy.is_in_location = false
    var leader_uid := enemy.get_leader_uid()
    enemy.team_info.leader_json.uid = "mod_hero_0002"
    _check("免战队伍不会被追击", not squad.can_target_squad_enemy(enemy))
    enemy.team_info.leader_json.uid = leader_uid
    var roster: Array = enemy.json.team
    enemy.json.team = []
    _scan(squad)
    _check("人数缓存未更新时也跳过空队", squad.move_target_node == player)
    enemy.json.team = [{"living_status": BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY}]
    _check("全员重伤不能接战", squad.get_pursue_target_node() == null)
    enemy.json.team = roster
    squad.json.behavior_data = {"patrol_mode": "replenish", "patrol_radius": 300}
    enemy.global_position = origin + Vector2(radius + 15, 0)
    squad._replenish_scan_counter = 14
    squad._replenish_patrol_scan_enemies()
    _check("补兵巡逻不超范围追击", squad.move_target_node == player and squad.get_pursue_target_node() == null)
    squad.json.behavior_data = {"patrol_radius": 300}
    _check("普通巡逻保留警戒范围", squad.get_pursue_target_node() == enemy)
    squad.json.behavior_data = {"appointed_state": "COMBAT_FOLLOW"}
    enemy.global_position = origin + Vector2(40, 0)
    _scan(squad)
    _check("发现真实敌人", squad.move_target_node == enemy)
    pursuit.action()
    squad.global_position = origin + Vector2(12, 0)
    enemy.global_position = origin + Vector2(50, 0)
    pursuit.action()
    _check("抵达旧位置时不提前开战", squad.get_current_battle_id() == "" and squad.move_target_node == enemy)
    _check("刷新导航位置", squad.navigation_agent_node.target_position == enemy.global_position)
    enemy.global_position = origin + Vector2(412, 0)
    pursuit.action()
    _check("目标远离时解锁，不转追远处第二队", squad.move_target_node == null and squad.get_current_battle_id() == "")
    _check("没有虚假战利品", not squad.json.has("_pending_loot_enemy_team"))
    squad.status_machine_node.current_status_machine_node.action()
    _check("解除追击后继续跟随", squad.move_target_node == player)
    enemy.global_position = squad.global_position + Vector2(48, 0)
    _scan(squad)
    enemy.json.team = []
    pursuit.action()
    _check("追击中敌人变为空队立即解锁", squad.move_target_node == null and squad.get_current_battle_id() == "")
    enemy.json.team = roster
    squad.status_machine_node.current_status_machine_node.action()
    _scan(squad)
    enemy.queue_free()
    pursuit.action()
    _check("目标退场后不再追击", squad.move_target_node == null and squad.get_status() != active)
    squad.status_machine_node.current_status_machine_node.action()

    player.warning_team_list = [squad, other]
    squad.global_position = player.global_position + Vector2(81, 0)
    var allies := player.get_join_battle_team_info(other)
    _check("主队 81 像素外不支援", not allies.left_team_node_list.has(squad))
    squad.global_position = player.global_position + Vector2(80, 0)
    allies = player.get_join_battle_team_info(other)
    _check("主队 80 像素内支援", allies.left_team_node_list.count(squad) == 1)

    squad.global_position = other.global_position - Vector2(20, 0)
    squad.warning_team_list = [other]
    _scan(squad)
    pursuit.action()
    var battle_id: String = squad.get_current_battle_id()
    _check("接触后双方进入同一场战斗", WSData.has_battle_id(battle_id) and other.get_current_battle_id() == battle_id and squad.get_status() == active)
    _check("成功接战才记录战利品", squad.json.has("_pending_loot_enemy_team"))
    _check("重复碰撞不能重建战斗", TeamUtils.join_battle(other, squad).is_empty() and squad.get_current_battle_id() == battle_id)
    var market := EconomyMarketBgUtils.get_state()
    EconomyMoyanCommandUtils.set_moyan_status(market,true,true)
    _mworld._mod_on_moyan_command_btn_pressed()
    _check("军师令可进入点选模式",not _mworld._mod_moyan_active_mode().is_empty())
    _mworld._player_move_land(player.global_position)
    _check("空地点按退出军师令",_mworld._mod_moyan_active_mode().is_empty())
    print("SQUAD_CONTACT_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(0 if _fail == 0 else 1)


func _scan(squad: MWTeamVillager) -> void:
    squad._combat_follow_scan_counter = 14
    squad._combat_follow_scan_enemies()
