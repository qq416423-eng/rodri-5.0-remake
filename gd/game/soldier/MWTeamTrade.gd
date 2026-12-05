
class_name MWTeamTrade extends MWTeam


# MOD修复：商队遇到任命分队时根据战力决定行为
# 商队战力 < 分队战力 → 逃跑
# 商队战力 >= 分队战力 → 无视（继续赶路，不攻击）
func handle_mw_team_node_collision(_meet_mw_team_node: MWTeam) -> void :
    if not self.is_player and not _meet_mw_team_node.is_player:
        # 对方是任命分队
        if _meet_mw_team_node.json.has("appointed_leader_uid") and _meet_mw_team_node.json.appointed_leader_uid != "":
            var _rel_value: int = TeamUtils.get_team_rel_value(self, _meet_mw_team_node)
            if _rel_value < 0:
                var _my_power: float = float(get_combat_power())
                var _enemy_power: float = float(_meet_mw_team_node.get_combat_power())
                if _my_power < _enemy_power:
                    # 商队战力较低，逃跑
                    change_status_to_flee()
                # else: 商队战力 >= 分队，无视，继续赶路
                return
    super.handle_mw_team_node_collision(_meet_mw_team_node)


func status_thinking_action() -> void :
    if json.ai_task.size() >= 1:
        var _task_json: Dictionary = json.ai_task[0]
        AiTaskMWTConstants.handle_task(self, _task_json)
    else:
        change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.DELETE)


func get_location_sub_status_by_thinking() -> Dictionary:
    if json.ai_task.size() >= 1:
        var _task_json: Dictionary = json.ai_task[0]
        return AiTaskMWTConstants.get_location_sub_status(self, _task_json)
    else:
        return {
            "status": MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY_SUB_DELETE, 
            "callable": Callable()
        }

func _custom_init():

    if not json.has("ai_task"):
        if json.has("ai_data") and json.ai_data.has("blackboard") and json.ai_data.blackboard.has("location_list"):

            var _location_list: Array = json.ai_data.blackboard.location_list
            json.ai_task = _tranfer_ai_task(_location_list)
        else:
            json.ai_task = _generate_ai_task()

func _generate_ai_task() -> Array:
    # FIX-A: 商队任务生成容错 — 目标/来源地点码为空则跳过对应移动任务，避免空码任务把商队带成自删
    var _task: Array = []
    var _target_location_code: String = str(json.get("target_location_code", ""))
    var _origin_location_code: String = str(json.get("origin_location_code", ""))
    if StringUtils.is_not_empty(_target_location_code):
        _task.append(
            AiTaskMWTConstants.generate_move_to_location_with_flee_task(_target_location_code)
        )
    _task.append(AiTaskMWTConstants.generate_trade_task())
    if StringUtils.is_not_empty(_origin_location_code):
        _task.append(
            AiTaskMWTConstants.generate_move_to_location_with_flee_task(_origin_location_code)
        )
    _task.append(AiTaskMWTConstants.generate_trade_settlement_task())
    _task.append(AiTaskMWTConstants.generate_delete_task())
    return _task

func _tranfer_ai_task(_location_code_list: Array) -> Array:
    var _temp_location_code_list = _location_code_list.duplicate(true)
    var _task: = []

    _task.push_front(
        AiTaskMWTConstants.generate_delete_task()
    )

    _task.push_front(
        AiTaskMWTConstants.generate_trade_settlement_task()
    )


    if _temp_location_code_list.size() >= 1:
        _task.push_front(
            AiTaskMWTConstants.generate_move_to_location_with_flee_task(
                _temp_location_code_list.pop_back()
            )
        )
    else:
        return _task


    if not CommonUtils.get_value(json, "is_trade_finish", false):
        _task.push_front(
            AiTaskMWTConstants.generate_trade_task()
        )
    else:
        return _task

    if _temp_location_code_list.size() >= 1:
        _task.push_front(
            AiTaskMWTConstants.generate_move_to_location_with_flee_task(
                _temp_location_code_list.pop_back()
            )
        )
    else:
        return _task

    return _task

func _custom_handle_ally_relation_gain_after_battle(_value_factor: float) -> void :
    LocationUtils.plus_player_relation_value(
        _get_origin_location_code(), 
        _value_factor * (1.0 + (get_active_nop() * 1.0 / 100))
    )

func _get_origin_location_code() -> String:
    return CommonUtils.get_value(json, "origin_location_code", "")
