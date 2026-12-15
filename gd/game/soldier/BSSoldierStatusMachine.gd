extends Node

# 只为实际进入的状态创建数据对象。重复进入沿用同一实例，保留计数器。
const ACTION = BSSoldierConstants.BS_SOLDIER_ACTION_ENUM
const STATES = {
    ACTION.IDLE: preload("res://gd/game/soldier/BSSoldierStatusMachineIdle.gd"),
    ACTION.MOVE: preload("res://gd/game/soldier/BSSoldierStatusMachineMove.gd"),
    ACTION.ATTACK: preload("res://gd/game/soldier/BSSoldierStatusMachineAttack.gd"),
    ACTION.MOVE_AND_SE: preload("res://gd/game/soldier/BSSoldierStatusMachineMoveAndSE.gd"),
    ACTION.MOVE_TO_ENEMY: preload("res://gd/game/soldier/BSSoldierStatusMachineMoveToEnemy.gd"),
    ACTION.DIE: preload("res://gd/game/soldier/BSSoldierStatusMachineDie.gd"),
    ACTION.PREPARE: preload("res://gd/game/soldier/BSSoldierStatusMachinePrepare.gd"),
    ACTION.LANCE_MOVE: preload("res://gd/game/soldier/BSSoldierStatusMachineLanceMove.gd"),
    ACTION.LANCE_PACK_UP: preload("res://gd/game/soldier/BSSoldierStatusMachineLancePackUp.gd"),
    ACTION.DIEING: preload("res://gd/game/soldier/BSSoldierStatusMachineDieing.gd"),
    ACTION.STUN: preload("res://gd/game/soldier/BSSoldierStatusMachineStun.gd"),
    ACTION.FLEE: preload("res://gd/game/soldier/BSSoldierStatusMachineFlee.gd"),
    ACTION.SET_PIKE: preload("res://gd/game/soldier/BSSoldierStatusMachineSetPike.gd"),
}

var current_status_machine_node = null
var status_machine_node_dic := {}

func _ready():
    # 调试时仍可要求预先初始化所有状态。
    if OS.get_environment("LIGHT_OFF") == "1":
        for action in STATES:
            _state(action)

func _state(action):
    if not status_machine_node_dic.has(action):
        var state = STATES[action].new()
        state.soldier_node = owner
        status_machine_node_dic[action] = state
    return status_machine_node_dic[action]

# 撕咬技能暂停状态行为；终态不再恢复物理处理。
func stop() -> void:
    set_physics_process(false)

func start() -> void:
    if SoldierUtils.is_living(owner.living_status):
        set_physics_process(true)

func _physics_process(_delta):
    current_status_machine_node.action()

func get_action_status():
    return current_status_machine_node.get_action_status()

func change_status(_action_status):
    if current_status_machine_node != null:
        if current_status_machine_node.get_action_status() == _action_status:
            current_status_machine_node.enter_necessary()
            return

        var _success = current_status_machine_node.exit_status(_action_status)
        if not _success:
            return

    current_status_machine_node = _state(_action_status)
    current_status_machine_node.enter_status()
