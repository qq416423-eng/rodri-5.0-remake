extends VBoxContainer
# 压力测试入口：开始界面顶部居中两个按钮，各开一场 300 对 300 的测试战斗。
# - 骑兵场：教廷高级骑士（regular_soldier_0053，五星），显式给马和骑枪（教廷圣白骑枪 oh_lance_0016）
# - 弓兵场：罗奥弓箭手（regular_soldier_0013），显式给弓，保证全员弓兵
# 只改测试队伍数据（TestTeamData 的静态列表）并切到测试战斗场景，不影响正常游戏流程。

const BUTTON_SCENE: PackedScene = preload("res://tscn/baseModule/button/StartInterfaceButton.tscn")
const TEST_BATTLE_SCENE := "res://tscn/test/TestBattleScene.tscn"
const COUNT := 300
const CAVALRY_UID := "regular_soldier_0053"
const HORSE_UID := "horse_0001"
const LANCE_UID := "oh_lance_0016"
const ARCHER_UID := "regular_soldier_0013"
const BOW_UID := "th_bow_0001"

# 点完按钮后由 TestBattleScene 自动按「开始战斗」，省一步操作
static var auto_start_battle: bool = false
# 点了哪个按钮：cavalry 或 archer；TestBattleScene 据此决定要不要拉开两军距离
static var stress_kind: String = ""
# 骑兵场两军中心间距。默认按人数自动取 1800（300 个骑兵的前排之间只剩约 1170），拉开后有足够的冲刺距离
const CAVALRY_ARMY_DISTANCE := 3000


func _ready() -> void:
	name = "StressTestButtonRoot"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 32.0
	add_theme_constant_override("separation", 8)

	var title := Label.new()
	title.theme = preload("res://tres/fontTheme/font_title.tres")
	title.text = "压力测试"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("fff1bc"))
	title.add_theme_constant_override("outline_size", 6)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	_add_button(row, "StressCavalryButton", "五星骑兵 300 vs 300", _on_cavalry_pressed)
	_add_button(row, "StressArcherButton", "弓兵 300 vs 300", _on_archer_pressed)


func _add_button(parent: Control, button_name: String, caption: String, callback: Callable) -> void:
	var button = BUTTON_SCENE.instantiate()
	button.name = button_name
	button.custom_minimum_size = button.size
	button.content = caption
	button.pressed.connect(callback)
	parent.add_child(button)


func _on_cavalry_pressed() -> void:
	_start_stress_test("cavalry", {"uid": CAVALRY_UID, "horse": {"uid": HORSE_UID}, "weapon1": {"uid": LANCE_UID}})


func _on_archer_pressed() -> void:
	_start_stress_test("archer", {"uid": ARCHER_UID, "weapon1": {"uid": BOW_UID}})


func _start_stress_test(_kind: String, _soldier_json: Dictionary) -> void:
	if auto_start_battle:
		return
	stress_kind = _kind
	TestTeamData.soldier_json_player_list = [{"soldier": _soldier_json.duplicate(true), "count": COUNT}]
	TestTeamData.soldier_json_enemy_list = [{"soldier": _soldier_json.duplicate(true), "count": COUNT}]
	TestTeamData.soldier_hero_list = []
	TestTeamData.soldier_hero_enemy_list = []
	auto_start_battle = true
	# 600 人同步创建会占用主线程，先显示已有的加载页，同时挡住重复点击。
	GlobalLoadPage.load_open()
	await get_tree().process_frame
	await get_tree().process_frame
	if get_tree().change_scene_to_file(TEST_BATTLE_SCENE) != OK:
		auto_start_battle = false
		GlobalLoadPage.load_close()
