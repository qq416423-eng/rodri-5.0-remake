# 正在坠机的修改 - 领主支援玩家系统
# 支援结束后的决策：就近寻找敌对势力，找不到则返回原巡逻地

extends DecisionAIBase

var mw_team_node: MWTeamLord = owner


func _ready() -> void :
    mw_team_node = owner


func should_execute() -> bool:
    # 此决策仅在支援结束时使用，由 MWTeamLord._end_support_player 直接调用
    return false


func action() -> void :
    _find_enemy_or_return_to_patrol()


func get_ai_type_enum() -> String:
    return HeroConstants.LORD_DECISION_AI_TYPE_ENUM.FOLLOW_PLAYER


# 在支援结束后，就近寻找敌对势力
func _find_enemy_or_return_to_patrol() -> void :
    var _enemy_node: MWTeam = _find_nearest_hostile_team()
    
    if _enemy_node != null:
        # 找到敌对势力，追击
        mw_team_node.move_to_team(_enemy_node, true, true)
    else:
        # 没有找到敌对势力，返回原巡逻地
        _return_to_patrol_origin()


# 在附近寻找最近的敌对队伍
func _find_nearest_hostile_team() -> MWTeam:
    var _nearest_node: MWTeam = null
    var _nearest_distance_sq: float = INF
    var _search_radius: float = 500.0  # 搜索半径500像素
    
    # 通过WSData获取所有活跃的队伍节点
    var _all_team_nodes: Array = GlobalLocationData.nearby_teams(mw_team_node.global_position, _search_radius * _search_radius)
    for _node in _all_team_nodes:
        if _node == mw_team_node:
            continue
        if _node == TeamUtils.get_player_team_node():
            continue
        
        var _dist_sq: float = CommonUtils.get_distance_square(mw_team_node, _node)
        if _dist_sq > _search_radius * _search_radius:
            continue
        
        if _dist_sq < _nearest_distance_sq:
            var _rel_enum = TeamUtils.get_team_rel_type_enum(mw_team_node, _node)
            if _rel_enum == MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE:
                _nearest_distance_sq = _dist_sq
                _nearest_node = _node
    
    return _nearest_node


# 返回原巡逻地
func _return_to_patrol_origin() -> void :
    var _behavior_data: Dictionary = mw_team_node.json.behavior_data
    var _patrol_origin: Vector2 = _behavior_data.get("patrol_origin_position", mw_team_node.global_position)
    
    var _random_offset: Vector2 = Vector2(
        CommonUtils.random_num2(-100, 100),
        CommonUtils.random_num2(-100, 100)
    )
    
    mw_team_node.move_to_target(_patrol_origin + _random_offset, true, true)