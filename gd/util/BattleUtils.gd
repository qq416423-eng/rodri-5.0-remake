class_name BattleUtils

static func check_and_handle_battle_end(_battle_id: String) -> void :
    var _team1_mw_team_node_list: Array = WSData.get_team_node_by_battle_id(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1)
    var _team2_mw_team_node_list: Array = WSData.get_team_node_by_battle_id(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2)

    var _is_battle_end: bool = false

    if TeamUtils.get_team_active_nop(_team1_mw_team_node_list) == 0\
or TeamUtils.get_team_active_nop(_team2_mw_team_node_list) == 0:
        _is_battle_end = true

    if not _is_battle_end:
        return

    var _team1_battle_result: = BattleConstants.BATTLE_RESULT_ENUM.VICTORY
    var _team2_battle_result: = BattleConstants.BATTLE_RESULT_ENUM.VICTORY


    if TeamUtils.get_team_active_nop(_team1_mw_team_node_list) == 0\
and TeamUtils.get_team_active_nop(_team2_mw_team_node_list) == 0:

        _team1_battle_result = BattleConstants.BATTLE_RESULT_ENUM.VICTORY
        _team2_battle_result = BattleConstants.BATTLE_RESULT_ENUM.VICTORY
    elif TeamUtils.get_team_active_nop(_team1_mw_team_node_list) == 0:
        _team1_battle_result = BattleConstants.BATTLE_RESULT_ENUM.DEFEAT
        _team2_battle_result = BattleConstants.BATTLE_RESULT_ENUM.VICTORY
    else:
        _team1_battle_result = BattleConstants.BATTLE_RESULT_ENUM.VICTORY
        _team2_battle_result = BattleConstants.BATTLE_RESULT_ENUM.DEFEAT


    handle_battle_end(_team1_mw_team_node_list, _team1_battle_result)
    handle_battle_end(_team2_mw_team_node_list, _team2_battle_result)

    WSData.delete_battle_data(_battle_id)

static func handle_battle_end(
    _mw_team_node_list: Array, battle_result_enum: String, 
    _ally_relation_gain_after_battle_factor: float = 0.0, 
) -> void :
    # 经营支柱 3b: 战败的队伍里如果有托了货的商队，通知寄售层标成丢货（要在结算前取，结算后队伍节点可能已删）
    if battle_result_enum == BattleConstants.BATTLE_RESULT_ENUM.DEFEAT:
        var _econ_defeated_convoy_uids: Array = []
        for _econ_team_node: MWTeam in _mw_team_node_list:
            if _econ_team_node != null and is_instance_valid(_econ_team_node) \
                    and _econ_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY:
                _econ_defeated_convoy_uids.append(_econ_team_node.get_uid())
        EconomyConsignUtils.mark_convoy_destroyed(_econ_defeated_convoy_uids)
    for _mw_team_node: MWTeam in _mw_team_node_list:
        _mw_team_node.handle_battle_end(battle_result_enum, _ally_relation_gain_after_battle_factor)

static func get_origin_team_node(_battle_id: String, _team_type_enum: String) -> MWTeam:
    var _battle_data: Dictionary = WSData.get_battle_data(_battle_id)
    var _team_node_uid: String = _battle_data.get(_team_type_enum)[0]

    return TeamUtils.get_mw_team_node_by_id(_team_node_uid)

static func add_battle_data_prop(_battle_id: String, _field: String, _value) -> void :
    var _battle_data: Dictionary = WSData.get_battle_data(_battle_id)
    _battle_data[_field] = _value

static func get_battle_data(_battle_id: String) -> Dictionary:
    return WSData.get_battle_data(_battle_id)


# 两国议和时,中止双方之间进行中的领主战斗
static func handle_country_change_to_peace_abort_active_lord_combat(
    _origin_country_code: String, _target_country_code: String
) -> void :



    for _battle_id: String in WSData.battle_data.keys():

        var _team1_belong_country_code: String = TeamUtils.get_belong_country_by_battle_data(
            _battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1
        )

        var _team2_belong_country_code: String = TeamUtils.get_belong_country_by_battle_data(
            _battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2
        )


        if StringUtils.equals(_team1_belong_country_code, _origin_country_code) \
        and StringUtils.equals(_team2_belong_country_code, _target_country_code):
            handle_battle_end_by_battle_id(_battle_id)
            continue


        if StringUtils.equals(_team2_belong_country_code, _origin_country_code) \
        and StringUtils.equals(_team1_belong_country_code, _target_country_code):
            handle_battle_end_by_battle_id(_battle_id)
            continue


# 议和中止战斗:双方判胜并删除战斗数据
static func handle_battle_end_by_battle_id(_battle_id: String) -> void :
    var _team1_mw_team_node_list: Array = WSData.get_team_node_by_battle_id(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1)
    var _team2_mw_team_node_list: Array = WSData.get_team_node_by_battle_id(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2)


    handle_battle_end(_team1_mw_team_node_list, BattleConstants.BATTLE_RESULT_ENUM.VICTORY)
    handle_battle_end(_team2_mw_team_node_list, BattleConstants.BATTLE_RESULT_ENUM.VICTORY)

    WSData.delete_battle_data(_battle_id)
