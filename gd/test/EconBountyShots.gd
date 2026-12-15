# 经营支柱 第三轮: 悬赏的实拍（村庄布告栏 / 首领悬赏卡 / 接悬赏后的追踪面板）
#
# 现有的 EconWorldShots 只拍城市布告栏，这里补拍第三轮新做的两块：
#   - 村庄布告栏（只有村民委托，没有档位星星）
#   - 首领悬赏卡（首领悬赏默认关着，这里往板里塞一条首领悬赏看卡片样子）
#   - 接一条悬赏之后的追踪面板（一行里带方位和大概几天）
#
# 用法：
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe ECON_SHOT_DIR=/tmp/bounty_fix_shots \
#   ECON_SHOT_DELAY=0.4 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconBountyShots.tscn
extends Control

# 进树之前先藏地图层：软件渲染下整张大地图每帧太慢（和 EconWorldShots 同一招）
const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]

var _mworld: Node = null
var _out_dir: String = "/tmp/bounty_fix_shots"
var _delay: float = 0.4


func _ready() -> void:
	get_window().size = Vector2i(1408, 704)

	var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
	if _env_dir != "":
		_out_dir = _env_dir
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var _env_delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
	if _env_delay > 0.0:
		_delay = _env_delay

	await _setup_world()
	if _mworld == null:
		print("ECON_BOUNTY_SHOT 失败：大地图没起来")
		get_tree().quit(1)
		return

	await _shot_village_board()
	await _shot_boss_board()
	await _shot_track_panel()
	await _shot_track_panel_expanded()

	print("ECON_BOUNTY_SHOT done dir=", _out_dir)
	get_tree().quit(0)


func _shot(_name: String) -> void:
	await get_tree().create_timer(_delay, true).timeout
	await RenderingServer.frame_post_draw
	var _image: Image = get_viewport().get_texture().get_image()
	var _path: String = _out_dir + "/" + _name + ".png"
	_image.save_png(_path)
	print("ECON_BOUNTY_SHOT saved=", _path, " size=", _image.get_size())


# ------------------------------------------------------------------ 村庄布告栏

func _shot_village_board() -> void:
	var _village_code: String = _find_village_code()
	if _village_code == "":
		print("ECON_BOUNTY_SHOT 跳过村庄：没找到村庄据点")
		return
	# 村庄 60% 概率出村民委托，摆到有卡为止
	var _board: Dictionary = {}
	for _try in range(40):
		_board = EconomyBountyUtils.generate_board(_village_code)
		if not _board.get("slots", []).is_empty():
			break
		WSData.system_counter += float(EconomyConfig.BOUNTY_CYCLE_DAYS)
	print("ECON_BOUNTY_SHOT 村庄 ", _village_code, " 板上有 ", _board.get("slots", []).size(), " 条")

	var _node = GlobalLocationData.get_location_node(_village_code)
	if _node == null:
		print("ECON_BOUNTY_SHOT 跳过村庄：据点节点为空")
		return
	var _enter = _mworld.location_enter_interface_node
	_enter.init(_node)
	_enter.show()
	_enter.bounty_button_node.pressed.emit()
	await _shot("30_village_bounty")


# ------------------------------------------------------------------ 首领悬赏卡

func _shot_boss_board() -> void:
	# 首领悬赏默认关着（原版首领队的会面对话是空的，见报告）。
	# 这里往城市布告栏里塞一条首领悬赏，只看卡片长什么样，不改任何开关。
	var _location_code: String = _find_city_code()
	if _location_code == "":
		return
	var _enter = _mworld.location_enter_interface_node
	_enter.bounty_board_interface_node.hide()
	var _node = GlobalLocationData.get_location_node(_location_code)
	if _node == null:
		return

	var _team_code: String = NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER
	var _boss_slot: Dictionary = {
		EconomyBountyConstants.FIELD_ID: "shot_boss_bounty",
		EconomyBountyConstants.FIELD_TEAM_CODE: _team_code,
		EconomyBountyConstants.FIELD_TEAM_SMALL_TYPE: MWTeamConstants.TEAM_SMALL_TYPE_ENUM.ROBBER,
		EconomyBountyConstants.FIELD_KIND: EconomyBountyConstants.KIND_BOSS,
		EconomyBountyConstants.FIELD_TIER: EconomyBountyConstants.TIER_STRONG,
		EconomyBountyConstants.FIELD_REWARD_MONEY: 2400,
		EconomyBountyConstants.FIELD_REWARD_REPUTATION: 24,
		EconomyBountyConstants.FIELD_REWARD_RELATION: 0,
		EconomyBountyConstants.FIELD_SOLDIER_COUNT: EconomyBountyUtils.get_boss_soldier_count(_team_code),
		EconomyBountyConstants.FIELD_POWER_ESTIMATE: 4000,
		EconomyBountyConstants.FIELD_DUE_DAY: int(WSData.get_system_counter()) + 30,
		EconomyBountyConstants.FIELD_STATUS: EconomyBountyConstants.STATUS_AVAILABLE,
		EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE: _location_code,
		EconomyBountyConstants.FIELD_TRACK_ID: "",
		EconomyBountyConstants.FIELD_CREATED_DAY: int(WSData.get_system_counter()),
		EconomyBountyConstants.FIELD_ACCEPTED_DAY: -1,
	}
	EconomyBountyUtils.get_board_dict()[_location_code] = {
		"day": int(WSData.get_system_counter()),
		"power": EconomyBountyUtils.get_player_power(),
		EconomyBountyConstants.BOARD_FIELD_CYCLE_START_DAY: int(WSData.get_system_counter()),
		EconomyBountyConstants.BOARD_FIELD_ROUND_INDEX: 1,
		EconomyBountyConstants.BOARD_FIELD_ROUND_DAY: int(WSData.get_system_counter()),
		"slots": [_boss_slot],
	}
	_enter.init(_node)
	_enter.show()
	_enter.bounty_button_node.pressed.emit()
	print("ECON_BOUNTY_SHOT 首领悬赏卡：", _enter.bounty_board_interface_node.get_card_texts())
	await _shot("31_boss_bounty")


# ------------------------------------------------------------------ 接悬赏后的追踪面板

func _shot_track_panel() -> void:
	var _enter = _mworld.location_enter_interface_node
	_enter.bounty_board_interface_node.hide()
	_enter.hide()

	# 换回正常摆的城市悬赏，接一条，看追踪面板那一行
	var _location_code: String = _find_city_code()
	var _board: Dictionary = {}
	for _try in range(20):
		WSData.system_counter += float(EconomyConfig.BOUNTY_CYCLE_DAYS)
		_board = EconomyBountyUtils.generate_board(_location_code)
		if not _board.get("slots", []).is_empty():
			break
	if _board.get("slots", []).is_empty():
		print("ECON_BOUNTY_SHOT 跳过追踪面板：摆不出悬赏")
		return
	var _result: Dictionary = EconomyBountyUtils.accept_bounty(
		_location_code, str(_board["slots"][0].get(EconomyBountyConstants.FIELD_ID, ""))
	)
	print("ECON_BOUNTY_SHOT 接悬赏 ok=", _result.get("ok", false), " reason=", _result.get("reason", ""))
	var _bounty: Dictionary = _result.get("bounty", {})
	print("ECON_BOUNTY_SHOT 位置行 = ", EconomyBountyUtils.get_position_text(_bounty))

	_mworld._econ_track_panel_node.refresh()
	var _panel = _mworld._econ_track_panel_node
	print("ECON_BOUNTY_SHOT 追踪面板行 = ", _panel.get_row_texts())
	await _shot("32_track_panel")


# ------------------------------------------------------------------ 追踪面板展开详情

# 展开详情那一行：详情文字比行区宽，看面板会不会被撑宽、文字会不会被截断
func _shot_track_panel_expanded() -> void:
	var _panel = _mworld._econ_track_panel_node
	if _panel == null:
		print("ECON_BOUNTY_SHOT 跳过展开详情：追踪面板没建起来")
		return
	_panel.refresh()
	var _targets: Array = EconomyTrackUtils.get_active_targets()
	if _targets.is_empty():
		print("ECON_BOUNTY_SHOT 跳过展开详情：没有进行中的目标")
		return
	var _width_before: float = _panel.panel_node.size.x
	_panel._expanded_id = str(_targets[0].get(EconomyTrackConstants.FIELD_ID, ""))
	_panel.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	var _detail: Label = null
	for _child in _panel.rows_root_node.get_children():
		if _child is Label:
			_detail = _child
			break
	var _width_after: float = _panel.panel_node.size.x
	print("ECON_BOUNTY_SHOT 展开详情：面板宽 ", _width_before, " → ", _width_after,
		"  行区宽 ", _panel.rows_root_node.size.x)
	if _detail == null:
		print("ECON_BOUNTY_SHOT 展开详情：没找到详情标签")
	else:
		print("ECON_BOUNTY_SHOT 展开详情：换行模式 ", _detail.autowrap_mode,
			"  最小宽 ", _detail.get_minimum_size().x,
			"  实际宽 ", _detail.size.x, "  实际高 ", _detail.size.y,
			"  文字 ", _detail.text)
		# 截断判据：换行后内容高度不能超过标签实际高度（超出就是被裁掉了）
		var _font: Font = _detail.get_theme_font("font")
		var _font_size: int = _detail.get_theme_font_size("font_size")
		var _need_height: float = _font.get_multiline_string_size(
			_detail.text, HORIZONTAL_ALIGNMENT_LEFT, _detail.size.x, _font_size
		).y
		print("ECON_BOUNTY_SHOT 展开详情：文字需要高 ", _need_height,
			"  标签实际高 ", _detail.size.y,
			"  没被截断 = ", _need_height <= _detail.size.y + 1.0)
	await _shot("33_track_panel_expanded")


# ------------------------------------------------------------------ 搭世界

func _find_village_code() -> String:
	for _code: String in WSLocationData.city_data.keys():
		if EconomyBountyUtils.is_village_location(_code) and GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
			return _code
	return ""


func _find_city_code() -> String:
	for _code: String in ["MWCity0001", "MWCity0002", "MWCity0003", "MWCity0007"]:
		if GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
			return _code
	return ""


func _setup_world() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()

	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "截图"
	WSData.init_player(_character)

	var _scene_res = load("res://tscn/game/MWorldScene.tscn")
	if _scene_res == null:
		print("ECON_BOUNTY_SHOT 失败：MWorldScene.tscn 加载不了")
		return
	_mworld = _scene_res.instantiate()
	for _node_name: String in HIDE_BEFORE_TREE:
		var _node: Node = _mworld.get_node_or_null(_node_name)
		if _node != null and _node is CanvasItem:
			_node.visible = false
	GlobalNode.mworld_scene = _mworld
	add_child(_mworld)
	_mworld.init({})
	await get_tree().process_frame
	await get_tree().process_frame
	# 世界起来时 MWorldScene 是暂停状态（会显示「暂停中」遮罩）。
	# 先 run() 把暂停状态收干净，再只停时钟（截图不需要时间流逝）
	_mworld.run()
	_mworld.mw_clock_and_day_light_controller_node.stop()
	# run() 只取消暂停，不清 stop() 留下的「暂停中」提示；截图时把它藏掉（真实游戏里由暂停按钮自己刷新）
	if _mworld.tip_node != null and is_instance_valid(_mworld.tip_node):
		_mworld.tip_node.hide()

	WSData.system_counter = 7.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.economy_data = {}
	var _money_now: int = WSData.get_player_money()
	if _money_now < 200000:
		WSData.update_money(200000 - _money_now, false)
