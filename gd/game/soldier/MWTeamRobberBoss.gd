class_name MWTeamRobberBoss extends MWTeamRobber

func _custom_handle_delete() -> void :

    GlobalNpcTeamData.npc_team_die(json.npc_team_code)


func status_thinking_action() -> void :

    # 正在坠机的修改 - 帝国联盟军主动追击玩家
    if get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.IMPERIAL_UNION_ARMY:
        _imperial_union_chase_player()
        return

    if CommonUtils.prob_true(custom_get_replenish_prop()):
        change_status_to_delete()
        return


    var _patrol_target_position: Vector2 = get_next_patrol_position(true)
    move_to_target(
        _patrol_target_position, 
        true, true
    )


# 正在坠机的修改 - 帝国联盟军追击玩家
func _imperial_union_chase_player() -> void :
    # 正在坠机的修改 - 帝国联盟军兵力过低时撤退（不使用custom_get_replenish_prop，因为领袖无caution_level）
    if team_info.count * 1.0 / 430 < 0.3:
        change_status_to_delete()
        return

    var _player_node: MWTeam = WSData.get_player_team_node()
    if _player_node == null:
        var _patrol_target_position: Vector2 = get_next_patrol_position(true)
        move_to_target(_patrol_target_position, true, true)
        return

    var _distance: float = global_position.distance_to(_player_node.global_position)
    # BAL: ②追击保持800/true,true — 四国联盟军追击半径保持 5.0 的 800（6.0 改为 3500 会使全图被追），且 move_to_target 第三参保持 true（允许中途重算目标）
    if _distance < 800:
        # 在追击范围内，直接向玩家移动
        move_to_target(_player_node.global_position, true, true)
    else:
        # 超出追击范围，随机巡逻
        var _patrol_target_position: Vector2 = get_next_patrol_position(true)
        move_to_target(_patrol_target_position, true, true)



func custom_get_replenish_prop() -> float:
    # 盗贼boss不会被补充机制删除
    # boss应通过正常死亡/重生机制管理，而不是因为兵力不足被自动删除
    return 0.0

func get_dialogue_template(
    _a_team_dialogue_info: Dictionary, 
    _b_team_dialogue_info: Dictionary
) -> Dictionary:
    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return TempDialogue.COMMON_BATTLE_0001

    # 正在坠机的修改 - 帝国联盟军使用专属对话
    if get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.IMPERIAL_UNION_ARMY:
        var _dialogue_file_name: = "ImperialUnionDialogue"
        var _dialogue_node: BaseDialogue = CommonUtils.load_gd(
            DialogueUtils.get_dialogue_path(_dialogue_file_name)
        )
        _dialogue_node.set_a_team_dialogue_info(_a_team_dialogue_info)
        _dialogue_node.set_b_team_dialogue_info(_b_team_dialogue_info)
        return _dialogue_node.get_current_dialogue_template()

    var _dialogue_gd: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(get_leader_uid())

    _dialogue_gd.set_a_team_dialogue_info(_a_team_dialogue_info)
    _dialogue_gd.set_b_team_dialogue_info(_b_team_dialogue_info)

    return _dialogue_gd.get_current_dialogue_template()

# 正在坠机的修改 - 帝国联盟军对话显示队伍名而非领袖名
func _custom_get_dialogue_leader_name() -> String:
    if get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.IMPERIAL_UNION_ARMY:
        return CommonUtils.get_value(json, "team_name", "帝国联盟军")
    return team_info.leader_name
