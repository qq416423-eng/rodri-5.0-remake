extends StatusMachineBase

const STRESS_COMPARE := preload("res://gd/game/StressTestButtons.gd")

var soldier_node: BSSoldier = null

func _ready():
    soldier_node = owner


func may_lance_move_interrupt() -> bool:
    if STRESS_COMPARE.use_baseline:
        return _baseline_lance_interrupt()

    if soldier_node.bs_soldier_prop.main_weapon_json.btype != WeaponTypeConstants.WEAPON_BTYPE_ENUM.OH_LANCE:
        return false
    # 和原 in_scope 一样，两处边界仍按严格小于处理。
    var d2 := soldier_node.global_position.distance_squared_to(soldier_node.attack_target.global_position)
    if d2 >= BSSoldierConfig.LANCE_MOVE_MAX_DISTANCE * BSSoldierConfig.LANCE_MOVE_MAX_DISTANCE:
        return false
    if d2 >= BSSoldierConfig.LANCE_MOVE_MIN_DISTANCE * BSSoldierConfig.LANCE_MOVE_MIN_DISTANCE:
        soldier_node.change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE)
    else:
        soldier_node.change_weapon_to_close_in()
    return true

func enter_status():











    if may_lance_move_interrupt():
        return

    soldier_node.play_animation(BSSoldierConstants.ANIMATION_NAME_ENUM.MOVE)


func action():

    var phase: int = soldier_node.counter % BSSoldierConfig.SEARCH_ENEMY_INTERVAL
    if soldier_node.check_enemy_die() or phase == 0:

        soldier_node.handle_search_enemy()
        soldier_node.maybe_change_weapon_remote()
        # 索敌/切武器可能已经切走状态；仍在本状态才继续走位，避免每 60 帧丢一帧
        if soldier_node.get_action_status() != BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY:
            return
    elif phase == BSSoldierConfig.SEARCH_ENEMY_INTERVAL / 2 and Engine.physics_ticks_per_second <= 30:
        soldier_node.check_nearby_opponent()

    if may_lance_move_interrupt():
        return

    var _target_position: Vector2 = soldier_node.attack_target.global_position
    if soldier_node.is_cavalry():

        _target_position += ((_target_position - soldier_node.global_position).normalized().rotated(-1.57) * 10)

    var is_reach = soldier_node.move2(
        _target_position, 


        soldier_node.get_attack_range_small_square()
    )



    if is_reach:


        soldier_node.change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.ATTACK)

func exit_status(_next_status) -> bool:

    return true

func get_action_status():
    return BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY


func _baseline_lance_interrupt() -> bool:

    if soldier_node.get_main_weapon_json().btype == WeaponTypeConstants.WEAPON_BTYPE_ENUM.OH_LANCE:
        if CommonUtils.not_in_scope(soldier_node, soldier_node.attack_target, BSSoldierConfig.LANCE_MOVE_MAX_DISTANCE):
            return false
        if CommonUtils.not_in_scope(soldier_node, soldier_node.attack_target, BSSoldierConfig.LANCE_MOVE_MIN_DISTANCE):
            soldier_node.change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE)
            return true
        else:

            soldier_node.change_weapon_to_close_in()
            return true

    return false
