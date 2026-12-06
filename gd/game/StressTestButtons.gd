extends Node
# 压力测试入口：开始界面顶部居中两个按钮，各开一场 300 对 300 的测试战斗。
# - 骑兵场：赛娜骑兵（regular_soldier_0006），显式给马，保证全员骑兵
# - 弓兵场：罗奥弓箭手（regular_soldier_0013），显式给弓，保证全员弓兵
# 只改测试队伍数据（TestTeamData 的静态列表）并切到测试战斗场景，不影响正常游戏流程。

const BUTTON_SCENE: PackedScene = preload("res://tscn/baseModule/button/StartInterfaceButton.tscn")
const TEST_BATTLE_SCENE := "res://tscn/test/TestBattleScene.tscn"
const COUNT := 300
const CAVALRY_UID := "regular_soldier_0006"
const HORSE_UID := "horse_0001"
const ARCHER_UID := "regular_soldier_0013"
const BOW_UID := "th_bow_0001"

# 点完按钮后由 TestBattleScene 自动按「开始战斗」，省一步操作
static var auto_start_battle: bool = false


func _ready() -> void:
	var _root := Control.new()
	_root.name = "StressTestButtonRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 铺满视口，这样按钮的锚点能跟着屏幕尺寸走
	_root.anchor_left = 0.0
	_root.anchor_top = 0.0
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.offset_left = 0.0
	_root.offset_top = 0.0
	_root.offset_right = 0.0
	_root.offset_bottom = 0.0
	add_child(_root)
	# 画在最上层。点击按节点顺序从上往下派发，排在后面的全屏控件（BattleSceneMask 等）会先拿到点击，
	# 所以场景文件里本节点必须放在 CanvasLayer 的最后一个子节点（见 StartInterface.tscn）；这里再把绘制层级调高
	_root.z_index = 100
	# 位置：屏幕顶部居中，离上边和左右两边都远，不压左侧菜单，也不落在手机曲面和手势区
	_add_button(_root, "StressCavalryButton", "骑兵 300 对 300", -266.0, 72.0, _on_cavalry_pressed)
	_add_button(_root, "StressArcherButton", "弓兵 300 对 300", 10.0, 72.0, _on_archer_pressed)


func _add_button(_parent: Control, _node_name: String, _text: String, _left: float, _top: float, _callback: Callable) -> void:
	var _button: TextureButton = BUTTON_SCENE.instantiate() as TextureButton
	_button.name = _node_name
	_button.content = _text
	_parent.add_child(_button)
	# 锚点放在父节点顶部正中，偏移量决定位置。
	# 不用 position / set_anchors_preset：后者默认保持原有矩形不动，容易把按钮放到屏幕外
	_button.anchor_left = 0.5
	_button.anchor_right = 0.5
	_button.anchor_top = 0.0
	_button.anchor_bottom = 0.0
	_button.offset_left = _left
	_button.offset_right = _left + 256.0
	_button.offset_top = _top
	_button.offset_bottom = _top + 56.0
	_button.pressed.connect(_callback)


func _on_cavalry_pressed() -> void:
	_start_stress_test({"uid": CAVALRY_UID, "horse": {"uid": HORSE_UID}})


func _on_archer_pressed() -> void:
	_start_stress_test({"uid": ARCHER_UID, "weapon1": {"uid": BOW_UID}})


func _start_stress_test(_soldier_json: Dictionary) -> void:
	TestTeamData.soldier_json_player_list = [{"soldier": _soldier_json.duplicate(true), "count": COUNT}]
	TestTeamData.soldier_json_enemy_list = [{"soldier": _soldier_json.duplicate(true), "count": COUNT}]
	TestTeamData.soldier_hero_list = []
	TestTeamData.soldier_hero_enemy_list = []
	auto_start_battle = true
	get_tree().change_scene_to_file(TEST_BATTLE_SCENE)
