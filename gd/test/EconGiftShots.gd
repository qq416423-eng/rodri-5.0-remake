# 经营支柱 第四轮: 匀粮的实拍
#
# 拍四张：
#   - 村庄据点界面上的「匀粮」按钮（摆在布告栏按钮正上方）
#   - 点下去成功的那条绿色消息
#   - 同一个村 10 天内再点，白色的「刚匀过粮」提示
#   - 背包粮不够时，红色的「粮不够 5 份」提示
#
# 用法：
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe ECON_SHOT_DIR=/tmp/gift_shots \
#   ECON_SHOT_DELAY=0.4 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconGiftShots.tscn
extends Control

# 进树之前先藏地图层：软件渲染下整张大地图每帧太慢（和 EconWorldShots 同一招）
const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]
const VILLAGE_CODE: String = "MWVillage0001"
const FOOD_UID: String = "food_0001"

var _mworld: Node = null
var _out_dir: String = "/tmp/gift_shots"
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
		print("ECON_GIFT_SHOT 失败：大地图没起来")
		get_tree().quit(1)
		return

	await _shot_button()
	await _shot_done()
	await _shot_cooling()
	await _shot_no_food()

	print("ECON_GIFT_SHOT done dir=", _out_dir)
	get_tree().quit(0)


func _shot(_name: String) -> void:
	await get_tree().create_timer(_delay, true).timeout
	await RenderingServer.frame_post_draw
	var _image: Image = get_viewport().get_texture().get_image()
	var _path: String = _out_dir + "/" + _name + ".png"
	_image.save_png(_path)
	print("ECON_GIFT_SHOT saved=", _path, " size=", _image.get_size())


# ------------------------------------------------------------------ 四张图

func _open_village() -> Node:
	var _node = GlobalLocationData.get_location_node(VILLAGE_CODE)
	if _node == null:
		print("ECON_GIFT_SHOT 跳过：找不到村庄节点 ", VILLAGE_CODE)
		return null
	var _enter = _mworld.location_enter_interface_node
	_enter.init(_node)
	_enter.show()
	return _enter


func _shot_button() -> void:
	var _enter = _open_village()
	if _enter == null:
		return
	var _gift = _enter.gift_button_node
	var _bounty = _enter.bounty_button_node
	print("ECON_GIFT_SHOT 匀粮按钮 可见=", _gift.is_visible_in_tree(),
		" 矩形=", _gift.get_global_rect(),
		" 布告栏矩形=", _bounty.get_global_rect(),
		" 字=", _gift.content)
	await _shot("40_village_gift_button")


func _shot_done() -> void:
	var _enter = _open_village()
	if _enter == null:
		return
	_add_food(3)
	var _excess_before: float = _excess()
	var _result: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	print("ECON_GIFT_SHOT 匀粮结果=", _result, " 余粮 ", int(_excess_before), " → ", int(_excess()))
	await _wait_message("匀出")
	await _shot("41_gift_done")


func _shot_cooling() -> void:
	var _enter = _open_village()
	if _enter == null:
		return
	_clear_messages()
	var _result: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	print("ECON_GIFT_SHOT 冷却结果=", _result)
	await _wait_message("刚匀过粮")
	await _shot("42_gift_cooling")


func _shot_no_food() -> void:
	var _enter = _open_village()
	if _enter == null:
		return
	_clear_messages()
	# 冷却清掉，只留「粮不够」这一个原因
	EconomyDistressUtils.get_gift_dict().erase(VILLAGE_CODE)
	WSData.player_data["goods"] = []
	_mworld.player_team_node.refresh_team_info(true)
	var _result: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	print("ECON_GIFT_SHOT 粮不够结果=", _result, " 粮点数=", EconomyDistressUtils.get_player_food_points())
	await _wait_message("粮不够")
	await _shot("43_gift_no_food")


# ------------------------------------------------------------------ 杂项

func _excess() -> float:
	return float(LocationUtils.get_location_data(VILLAGE_CODE).get("excess_goods", 0.0))


func _add_food(_count: int) -> void:
	var _goods: Array = WSData.get_player_goods()
	GoodsUtils.add_goods(_goods, FOOD_UID, _count)
	WSData.save_my_goods(GoodsUtils.organize_goods(_goods))
	_mworld.player_team_node.refresh_team_info(true)


func _clear_messages(_clear_list: bool = true) -> void:
	var _root = GlobalMessageInterface.message_root_node
	if _root == null:
		return
	for _child in _root.get_children():
		if _child is MessageBox:
			_child.queue_free()
	if _clear_list:
		GlobalMessageInterface.message_list.clear()
	GlobalMessageInterface.current_message_info = {}
	GlobalMessageInterface.counter = 0


# 消息是 _physics_process 里一条一条弹出来的（间隔 SystemConfig.MESSAGE_SHOW_INTERVAL 帧），
# 匀粮会连带弹出「关系 +1」那条，所以这里要等到指定文字真的出现再拍
func _wait_message(_keyword: String) -> void:
	for _index in range(900):
		await get_tree().physics_frame
		var _root = GlobalMessageInterface.message_root_node
		if _root == null:
			continue
		var _hit: MessageBox = null
		for _child in _root.get_children():
			if not (_child is MessageBox) or not _child.is_inside_tree():
				continue
			if str(_child.content_node.text).contains(_keyword):
				_hit = _child
				break
		if _hit != null:
			# 让消息框的淡入动画跑完再拍
			for _wait_index in range(20):
				await get_tree().physics_frame
			return
		# 没等到就先清掉别的消息，免得卡在「关系 +1」那条上
		_clear_messages(false)
	print("ECON_GIFT_SHOT 等消息超时：", _keyword)


# ------------------------------------------------------------------ 搭世界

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
		print("ECON_GIFT_SHOT 失败：MWorldScene.tscn 加载不了")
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
	# 世界起来时 MWorldScene 是暂停状态（会显示「暂停中」遮罩）
	_mworld.run()
	_mworld.mw_clock_and_day_light_controller_node.stop()
	if _mworld.tip_node != null and is_instance_valid(_mworld.tip_node):
		_mworld.tip_node.hide()

	WSData.system_counter = 100.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.economy_data = {}
	var _money_now: int = WSData.get_player_money()
	if _money_now < 200000:
		WSData.update_money(200000 - _money_now, false)
