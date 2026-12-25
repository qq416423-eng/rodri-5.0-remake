extends Node

const STRESS_COMPARE := preload("res://gd/game/StressTestButtons.gd")

# RND-B: 搬运 6.0x 轻量状态机 —— 13 个状态脚本 preload（脱离 tscn 子节点，改为纯脚本对象）
const _LIGHT_STATE_IDLE = preload("res://gd/game/soldier/BSSoldierStatusMachineIdle.gd")
const _LIGHT_STATE_MOVE = preload("res://gd/game/soldier/BSSoldierStatusMachineMove.gd")
const _LIGHT_STATE_ATTACK = preload("res://gd/game/soldier/BSSoldierStatusMachineAttack.gd")
const _LIGHT_STATE_MOVE_AND_SE = preload("res://gd/game/soldier/BSSoldierStatusMachineMoveAndSE.gd")
const _LIGHT_STATE_MOVE_TO_ENEMY = preload("res://gd/game/soldier/BSSoldierStatusMachineMoveToEnemy.gd")
const _LIGHT_STATE_DIE = preload("res://gd/game/soldier/BSSoldierStatusMachineDie.gd")
const _LIGHT_STATE_PREPARE = preload("res://gd/game/soldier/BSSoldierStatusMachinePrepare.gd")
const _LIGHT_STATE_LANCE_MOVE = preload("res://gd/game/soldier/BSSoldierStatusMachineLanceMove.gd")
const _LIGHT_STATE_LANCE_PACK_UP = preload("res://gd/game/soldier/BSSoldierStatusMachineLancePackUp.gd")
const _LIGHT_STATE_DIEING = preload("res://gd/game/soldier/BSSoldierStatusMachineDieing.gd")
const _LIGHT_STATE_STUN = preload("res://gd/game/soldier/BSSoldierStatusMachineStun.gd")
const _LIGHT_STATE_FLEE = preload("res://gd/game/soldier/BSSoldierStatusMachineFlee.gd")
const _LIGHT_STATE_SET_PIKE = preload("res://gd/game/soldier/BSSoldierStatusMachineSetPike.gd")

@onready var status_machine_idle_node = $StatusMachineIdle
@onready var status_machine_move_node = $StatusMachineMove
@onready var status_machine_attack_node = $StatusMachineAttack
@onready var status_machine_move_and_se_node = $StatusMachineMoveAndSE
@onready var status_machine_move_to_enemy_node = $StatusMachineMoveToEnemy
@onready var status_machine_die_node = $StatusMachineDie
@onready var status_machine_prepare_node = $StatusMachinePrepare
@onready var status_machine_lance_move_node = $StatusMachineLanceMove
@onready var status_machine_lance_pack_up_node = $StatusMachineLancePackUp
@onready var status_machine_dieing_node = $StatusMachineDieing
@onready var status_machine_stun_node = $StatusMachineStun
@onready var status_machine_flee_node = $StatusMachineFlee
@onready var status_machine_set_pike_node = $StatusMachineSetPike

var soldier_node: BSSoldier = owner
var current_status_machine_node = null
var current_action = null
var status_machine_node_dic = {}

# RND-B: 轻量状态机开关（LIGHT_OFF=1 时退回 5.0 的 tscn 子节点方案）
var _light_mode: bool = false
var _light_state_object_list: Array = []

func _ready():
    await owner.ready

    # RND-B: 默认走轻量模式，纯脚本对象代替 13 个场景子节点
    _light_mode = OS.get_environment("LIGHT_OFF") != "1"
    if _light_mode:
        _build_light_state_objects()
        return


    status_machine_node_dic = {
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE: status_machine_idle_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE: status_machine_move_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.ATTACK: status_machine_attack_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_AND_SE: status_machine_move_and_se_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY: status_machine_move_to_enemy_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIE: status_machine_die_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.PREPARE: status_machine_prepare_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE: status_machine_lance_move_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_PACK_UP: status_machine_lance_pack_up_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIEING: status_machine_dieing_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.STUN: status_machine_stun_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.FLEE: status_machine_flee_node, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.SET_PIKE: status_machine_set_pike_node, 
    }

# RND-B: 释放场景里的 13 个状态子节点，改为纯脚本对象
func _build_light_state_objects()-> void:

    for _child in get_children():
        _child.free()

    status_machine_node_dic = {
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE: _new_light_state_object(_LIGHT_STATE_IDLE),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE: _new_light_state_object(_LIGHT_STATE_MOVE),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.ATTACK: _new_light_state_object(_LIGHT_STATE_ATTACK),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_AND_SE: _new_light_state_object(_LIGHT_STATE_MOVE_AND_SE),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY: _new_light_state_object(_LIGHT_STATE_MOVE_TO_ENEMY),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIE: _new_light_state_object(_LIGHT_STATE_DIE),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.PREPARE: _new_light_state_object(_LIGHT_STATE_PREPARE),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE: _new_light_state_object(_LIGHT_STATE_LANCE_MOVE),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_PACK_UP: _new_light_state_object(_LIGHT_STATE_LANCE_PACK_UP),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIEING: _new_light_state_object(_LIGHT_STATE_DIEING),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.STUN: _new_light_state_object(_LIGHT_STATE_STUN),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.FLEE: _new_light_state_object(_LIGHT_STATE_FLEE),
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.SET_PIKE: _new_light_state_object(_LIGHT_STATE_SET_PIKE),
    }

# RND-B: 新建状态对象（不进树，_ready 不会覆盖 soldier_node）
func _new_light_state_object(_script: Script)-> Node:
    var _state = _script.new()
    _state.soldier_node = owner
    _light_state_object_list.append(_state)
    return _state

# RND-B: 轻量模式下手工释放状态对象
func _exit_tree():
    if not _light_mode:
        return
    for _state in _light_state_object_list:
        if is_instance_valid(_state):
            _state.free()
    _light_state_object_list.clear()
    status_machine_node_dic.clear()
    current_status_machine_node = null
    current_action = null

func _physics_process(_delta):
    current_status_machine_node.action()

func get_action_status():
    if STRESS_COMPARE.use_baseline and current_status_machine_node != null:
        return current_status_machine_node.get_action_status()
    return current_action

func change_status(_action_status):
    if current_status_machine_node != null:
        if get_action_status() == _action_status:
            current_status_machine_node.enter_necessary()
            return

        var _success = current_status_machine_node.exit_status(_action_status)
        if not _success:
            return

    current_status_machine_node = status_machine_node_dic.get(_action_status)
    # enter_status 可能立刻触发收枪或换武器，必须在回调之前写入。
    current_action = _action_status
    current_status_machine_node.enter_status()
