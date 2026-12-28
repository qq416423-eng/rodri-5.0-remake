extends StatusMachineSubBase

var team_node: MWTeam = owner
var counter: = 0
var target_update_counter: = 0



const MOVE_TO_TARGET_NODE_ALLOW_OFFSET_SQUARE := MWTeam.TEAM_CONTACT_DISTANCE_SQ
const TARGET_UPDATE_INTERVAL: = 10

func _ready():
    team_node = owner

func enter_status() -> void :
    counter = 0
    target_update_counter = 0
    if CommonUtils.is_not_null(team_node.move_target_node):
        team_node.set_move_target(team_node.move_target_node.global_position)

func action() -> void :
    var squad := team_node.is_appointed_squad()
    # 普通巡逻第一次进入追击时尚未指定目标，允许首帧选敌。
    if team_node.moyan_pursuit and (not is_instance_valid(team_node.move_target_node) or not team_node.move_target_node.is_visible_in_tree()):
        team_node.change_status_to_thinking()
        return
    if squad and (counter > 0 or team_node.move_target_node != null):
        if not team_node.available_for_squad_battle() or not team_node.can_target_squad_enemy(team_node.move_target_node):
            team_node.change_status_to_thinking()
            return

    if CommonUtils.counter_is_true(counter, 20):

        if team_node.check_danger():
            team_node.change_status_to_flee()
            return

        # 军师手动指定的目标不参与每 20 帧的自动换敌。
        if not team_node.moyan_pursuit:
            team_node.set_move_target_node(team_node.get_pursue_target_node())

    if CommonUtils.is_null(team_node.move_target_node):
        team_node.change_status_to_thinking()
        return

    if CommonUtils.counter_is_true(target_update_counter, TARGET_UPDATE_INTERVAL):
        team_node.set_move_target(team_node.move_target_node.global_position)

    var _is_reach: = team_node.move(MOVE_TO_TARGET_NODE_ALLOW_OFFSET_SQUARE)
    if squad and CommonUtils.is_not_null(team_node.move_target_node):
        var pos := team_node.move_target_node.global_position
        var in_contact := team_node.global_position.distance_squared_to(pos) < MOVE_TO_TARGET_NODE_ALLOW_OFFSET_SQUARE
        if _is_reach and not in_contact:
            team_node.set_move_target(pos)
        _is_reach = in_contact
    if _is_reach:
        team_node.maybe_handle_mw_team_node_collision()

    counter += 1
    target_update_counter += 1

func exit_status(_next_status: int) -> bool:
    team_node.moyan_pursuit = false
    team_node.set_move_target_node(null)
    return true

func get_action_status_str() -> String:
    return "PURSUE"
