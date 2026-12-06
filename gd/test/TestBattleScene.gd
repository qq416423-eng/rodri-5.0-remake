extends Node2D

@onready var battle_scene_node = $BattleScene as BattleScene

const B_MAP_SHOAL_0001 = preload("res://tscn/game/map/bMap/BMapForestShoal0001.tscn")
const B_MAP_PLAIN_0001 = preload("res://tscn/game/map/bMap/BMapPlain0001.tscn")
const B_MAP_DESERT_0001 = preload("res://tscn/game/map/bMap/BMapDesert0001.tscn")
const B_MAP_FOREST_0001 = preload("res://tscn/game/map/bMap/BMapForest0001.tscn")

# 用路径直接引用：新脚本的 class_name 要等编辑器扫描后才登记，不能依赖它
const STRESS_TEST_BUTTONS := preload("res://gd/game/StressTestButtons.gd")


func _ready() -> void :
    WSData.save_player_weather(MWorldConstants.WEATHER_TYPE_ENUM.CLEAR)
    GlobalNode.battle_scene = battle_scene_node

    var _is_stress: bool = STRESS_TEST_BUTTONS.auto_start_battle
    if _is_stress and STRESS_TEST_BUTTONS.stress_kind == "cavalry":
        # 骑兵场拉开两军距离，给骑枪冲刺留出跑动空间；弓兵场保持默认
        battle_scene_node.init_army_distance = STRESS_TEST_BUTTONS.CAVALRY_ARMY_DISTANCE

    battle_scene_node.init_map(B_MAP_PLAIN_0001)
    battle_scene_node.init(TestTeamData.get_player_team_json(), TestTeamData.get_enemy_team_json())
    if _is_stress:
        STRESS_TEST_BUTTONS.auto_start_battle = false
        _auto_start_battle()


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
    _button.pressed_sign.emit()


var _auto_start_wait: float = 0.0
