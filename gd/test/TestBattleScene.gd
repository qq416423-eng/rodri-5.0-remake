extends Node2D

@onready var battle_scene_node = $BattleScene as BattleScene

const B_MAP_SHOAL_0001 = preload("res://tscn/game/map/bMap/BMapForestShoal0001.tscn")
const B_MAP_PLAIN_0001 = preload("res://tscn/game/map/bMap/BMapPlain0001.tscn")
const B_MAP_DESERT_0001 = preload("res://tscn/game/map/bMap/BMapDesert0001.tscn")
const B_MAP_FOREST_0001 = preload("res://tscn/game/map/bMap/BMapForest0001.tscn")

# 用路径直接引用：新脚本的 class_name 要等编辑器扫描后才登记，不能依赖它
const STRESS_TEST_BUTTONS := preload("res://gd/game/StressTestButtons.gd")


const CAVALRY := {"uid":"regular_soldier_0053", "horse":{"uid":"horse_0001"}, "weapon1":{"uid":"oh_lance_0016"}}


func _ready() -> void :
    var previous_weather := WSData.get_player_weather()
    WSData.save_player_weather(MWorldConstants.WEATHER_TYPE_ENUM.CLEAR)
    GlobalNode.battle_scene = battle_scene_node

    var _is_stress: bool = STRESS_TEST_BUTTONS.auto_start_battle
    if _is_stress and STRESS_TEST_BUTTONS.stress_kind == "cavalry":
        # 骑兵场拉开两军距离，给骑枪冲刺留出跑动空间；弓兵场保持默认
        battle_scene_node.init_army_distance = STRESS_TEST_BUTTONS.CAVALRY_ARMY_DISTANCE

    battle_scene_node.init_map(B_MAP_PLAIN_0001)
    if _is_stress and (STRESS_TEST_BUTTONS.stress_kind == "cavalry" or not STRESS_TEST_BUTTONS.group_label.is_empty()):
        seed(20261206)
        battle_scene_node.init(_build_cavalry_team(), _build_cavalry_team())
        WSData.save_player_weather(previous_weather)
    else:
        battle_scene_node.init(TestTeamData.get_player_team_json(), TestTeamData.get_enemy_team_json())
    if _is_stress:
        STRESS_TEST_BUTTONS.auto_start_battle = false
        GlobalLoadPage.load_close()
        battle_scene_node.update_is_for_start_interface_battle(true)
        battle_scene_node.pause_run_button_node.hide()
        battle_scene_node.back_to_main_menu_button_node.show()
        battle_scene_node.back_to_main_menu_sign.connect(_return_to_menu, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
        if battle_scene_node.scene_mode == BattleConstants.BATTLE_SCENE_MODE_ENUM.FORMATION_MODE:
            _auto_start_battle()


func _build_cavalry_team() -> Array:
    var team: Array = []
    for index in STRESS_TEST_BUTTONS.COUNT:
        team.append(CAVALRY.duplicate(true))
    TeamUtils.repair_simple_json(team)
    return team


func _return_to_menu() -> void:
    # 本帧的动画事件可能仍在消息队列中，等音效等回调执行完再移出战场。
    await get_tree().process_frame
    if not is_inside_tree():
        return
    GlobalTimeControl.time_normal()
    STRESS_TEST_BUTTONS.reset()
    get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))


# 压力测试入口：士兵全部生成、且「开始战斗」按钮可见后自动按下去；最多等 20 秒，超时也按
func _auto_start_battle() -> void:
    var _button: Node = battle_scene_node.get_node_or_null("CanvasLayer/BattleStartButton")
    if _button == null or not _button.has_signal("pressed_sign"):
        return
    var _total: int = battle_scene_node.living_player_soldier_node_list.size()\
            + battle_scene_node.living_enemy_soldier_node_list.size()
    var _ready_to_press: bool = _button.is_visible_in_tree() and _total >= STRESS_TEST_BUTTONS.COUNT * 2
    if not _ready_to_press and _auto_start_wait < 20.0:
        _auto_start_wait += 0.25
        get_tree().create_timer(0.25).timeout.connect(_auto_start_battle)
        return
    # 直接发信号会绕过按钮的退场动画，保留它会挡住右上角的返回键。
    _button.hide()
    _button.pressed_sign.emit()


var _auto_start_wait: float = 0.0
