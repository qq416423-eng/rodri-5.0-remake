# 经营支柱 M4: 行商订单的实拍（布告栏订单页 + 大地图上的订单标记）
#
# 拍四张：
#   40_order_page       城市布告栏的「订单」页：页签、执照条（行脚商）、两张订单卡（按钮写着「要执照」）
#   41_order_page_ready 领了小商人执照、接了一张单之后的订单页：能接的卡 + 进行中的卡（已卖 0/N 件）
#   42_map_marker       大地图上的订单标记：目的城头上挂那件货的图标，看有没有压住城名牌和价牌
#   43_map_marker_zoom  同一块地方放大看（标记、价牌、城名三者的相对位置）
#
# 用法：
#   ECON_SHOT_DIR=/root/workspace/design_round4/证据/m4-order \
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe GODOT_SILENCE_ROOT_WARNING=1 \
#   timeout 420 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconOrderShots.tscn
extends Control

# 进树之前先藏地图层：软件渲染下整张大地图每帧太慢（和 EconWorldShots 同一招）
const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]

var _mworld: Node = null
var _out_dir: String = "/tmp/m4_order_shots"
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
		print("ECON_ORDER_SHOT 失败：大地图没起来")
		get_tree().quit(1)
		return

	await _shot_order_page()
	await _shot_order_page_ready()
	await _shot_map_marker()

	print("ECON_ORDER_SHOT done dir=", _out_dir)
	get_tree().quit(0)


func _shot(_name: String) -> void:
	await get_tree().create_timer(_delay, true).timeout
	await RenderingServer.frame_post_draw
	var _image: Image = get_viewport().get_texture().get_image()
	var _path: String = _out_dir + "/" + _name + ".png"
	_image.save_png(_path)
	print("ECON_ORDER_SHOT saved=", _path, " size=", _image.get_size())


# ------------------------------------------------------------------ 订单页（行脚商）

func _shot_order_page() -> void:
	var _city: String = _find_city_code()
	if _city == "":
		print("ECON_ORDER_SHOT 跳过订单页：没找到城市")
		return

	# 摆一块满的订单板（两张）
	var _board: Dictionary = {}
	for _try in range(10):
		_board = EconomyOrderUtils.generate_board(_city)
		if _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, []).size() >= 2:
			break
		WSData.system_counter += float(EconomyOrderConstants.BOARD_REFRESH_DAYS)
	print("ECON_ORDER_SHOT 订单板 ", _city, " 摆了 ", _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, []).size(), " 张")

	var _enter = _mworld.location_enter_interface_node
	var _node = GlobalLocationData.get_location_node(_city)
	if _node == null:
		print("ECON_ORDER_SHOT 跳过订单页：据点节点为空")
		return
	_enter.init(_node)
	_enter.show()
	_enter.bounty_button_node.pressed.emit()
	var _ui: EconomyBountyBoardInterface = _enter.bounty_board_interface_node
	_ui.press_tab(EconomyBountyBoardInterface.TAB_ORDER)
	await get_tree().process_frame
	await get_tree().process_frame
	print("ECON_ORDER_SHOT 页签状态 悬赏=", _ui.tab_bounty_button.button_pressed,
		"（", _ui.tab_bounty_button.get_draw_mode(), "） 订单=", _ui.tab_order_button.button_pressed,
		"（", _ui.tab_order_button.get_draw_mode(), "）")
	print("ECON_ORDER_SHOT 执照条 = ", _ui.get_license_texts())
	print("ECON_ORDER_SHOT 订单卡 = ", _ui.get_order_card_texts())
	print("ECON_ORDER_SHOT 按钮 = ", _ui.get_order_button_texts())
	print("ECON_ORDER_SHOT 板顶提示 = ", _ui.get_hint_text())
	_check_text_fit(_ui, "订单页")
	_report_panel_fit(_ui, "订单页")
	await _shot("40_order_page")


# ------------------------------------------------------------------ 订单页（领了执照、接了一张）

func _shot_order_page_ready() -> void:
	var _enter = _mworld.location_enter_interface_node
	var _ui: EconomyBountyBoardInterface = _enter.bounty_board_interface_node
	var _city: String = _ui.location_code
	if _city == "":
		return

	# 跑满 3 趟 + 1000 德里 → 小商人；再摆一块满板、接一张，看「进行中」那张卡
	for _index in range(EconomyOrderConstants.LICENSE_SMALL_TRIP_REQUIRED):
		EconomyOrderUtils.on_trip_settled()
	var _money_now: int = WSData.get_player_money()
	if _money_now < 10000:
		WSData.update_money(10000 - _money_now, false)
	var _license_result: Dictionary = EconomyOrderUtils.buy_license()
	print("ECON_ORDER_SHOT 领执照 ok=", _license_result.get("ok", false), " 档位=", EconomyOrderUtils.get_license_tier())
	# 升级那一句原版大字（2 秒）单独拍一张
	print("ECON_ORDER_SHOT 中央大字 = ", GlobalMessageInterface.center_message_interface_node.content_node.text)
	await _shot("41a_license_center_message")
	# 等大字消失再拍订单页，免得挡住卡片
	await get_tree().create_timer(2.2, true).timeout

	EconomyOrderUtils.generate_board(_city)
	var _slots: Array = EconomyOrderUtils.get_board_slots(_city)
	if _slots.is_empty():
		print("ECON_ORDER_SHOT 跳过接单：板上一张单都没有")
		return
	var _first: Dictionary = _slots[0]
	var _accept: Dictionary = EconomyOrderUtils.accept_order(
		_city, str(_first.get(EconomyOrderConstants.FIELD_ID, ""))
	)
	print("ECON_ORDER_SHOT 接单 ok=", _accept.get("ok", false), " reason=", _accept.get("reason", ""))
	_ui.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	print("ECON_ORDER_SHOT 接单后卡 = ", _ui.get_order_card_texts())
	print("ECON_ORDER_SHOT 接单后按钮 = ", _ui.get_order_button_texts())
	print("ECON_ORDER_SHOT 板顶提示 = ", _ui.get_hint_text())
	_check_text_fit(_ui, "订单页（接单后）")
	_report_panel_fit(_ui, "订单页（接单后）")
	await _shot("41_order_page_ready")


# ------------------------------------------------------------------ 大地图标记

func _shot_map_marker() -> void:
	var _enter = _mworld.location_enter_interface_node
	_enter.bounty_board_interface_node.hide()
	_enter.hide()

	var _order: Dictionary = {}
	for _candidate: Dictionary in EconomyOrderUtils.get_active_orders():
		_order = _candidate
		break
	if _order.is_empty():
		print("ECON_ORDER_SHOT 跳过地图标记：没有进行中的订单")
		return

	var _dest_code: String = str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))
	var _goods_uid: String = str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))
	var _point: Vector2 = GlobalLocationData.get_location_point(_dest_code)

	# ① 先真的买一批这货（走真实的 record_purchase），城头价牌才有买入均价可比
	var _board_city: String = str(_order.get(EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE, ""))
	_buy_goods(_board_city, _goods_uid, 5)
	print("ECON_ORDER_SHOT 买入均价 = ", EconomyIntelUtils.get_avg_cost(_goods_uid),
		"  背包件数 = ", EconomyIntelUtils._count_goods_in_bag(_goods_uid))

	# ② 知道目的城的行情，价牌才挂
	EconomyIntelUtils.mark_market_known(_dest_code)
	print("ECON_ORDER_SHOT 目的城行情已知 = ", EconomyIntelUtils.is_market_known(_dest_code))

	# ③ 目的城货架上摆上这货（原版每天补货，这里直接摆），城头价牌才挂得出来
	var _dest_city: Dictionary = WSLocationData.get_city_data(_dest_code)
	var _dest_shelf = _dest_city.get("goods_grocery", [])
	if not (_dest_shelf is Array):
		_dest_shelf = []
		_dest_city["goods_grocery"] = _dest_shelf
	var _on_shelf: bool = false
	for _row in _dest_shelf:
		if _row is Dictionary and str(_row.get("item", {}).get("uid", "")) == _goods_uid:
			_on_shelf = true
	if not _on_shelf:
		_dest_shelf.append({"item": {"uid": _goods_uid}, "count": 20})
	print("ECON_ORDER_SHOT 目的城货架上有这货 = ", LocationUtils.has_goods_on_grocery_shelf(_dest_code, _goods_uid))

	# ④ 只放出目的城这一个据点：整张地图每帧太慢，软件渲染跑不完；
	#    要目检的是「标记有没有压住城名牌和价牌」，只留这一座城就够看
	_show_only_city(_dest_code)

	_mworld._econ_price_sign_root_node.refresh()
	_mworld._econ_track_marker_root_node.refresh()
	_mworld._econ_track_panel_node.refresh()
	await get_tree().process_frame
	await get_tree().process_frame

	# 镜头摆在「城头往上 60 像素」：标记（城头 -200）、价牌（城头 -160）、城名牌同框
	_focus_camera_on_point(_point + Vector2(0, -60))
	await get_tree().process_frame
	await get_tree().process_frame

	var _sign = _mworld._econ_price_sign_root_node.get_sign(_dest_code)
	var _marker: EconomyTrackMarker = _mworld._econ_track_marker_root_node.get_marker(
		str(_order.get(EconomyOrderConstants.FIELD_TRACK_ID, ""))
	)
	print("ECON_ORDER_SHOT 价牌数 = ", _mworld._econ_price_sign_root_node.get_sign_count())
	if _sign != null:
		print("ECON_ORDER_SHOT 价牌位置 = ", _sign.global_position,
			"  城头高差 = ", _point.y - _sign.global_position.y)
	if _marker != null:
		print("ECON_ORDER_SHOT 标记位置 = ", _marker.global_position,
			"  城头高差 = ", _point.y - _marker.global_position.y,
			"  文字 = ", _marker.get_label_text())
		var _city_node: MWLocationBase = GlobalLocationData.get_location_node(_dest_code)
		var _plate: Node2D = null
		if _city_node != null:
			_plate = _city_node.get_node_or_null("Shape/InfoRoot")
		if _plate != null:
			print("ECON_ORDER_SHOT 城名牌位置 = ", _plate.global_position,
				"  与标记的高差 = ", absf(_plate.global_position.y - _marker.global_position.y))
			if _sign != null:
				print("ECON_ORDER_SHOT 标记与价牌的高差 = ",
					absf(_marker.global_position.y - _sign.global_position.y))
	print("ECON_ORDER_SHOT 追踪面板 = ", _mworld._econ_track_panel_node.get_row_texts())
	await _shot("42_map_marker")
	# 同一块地方放大一张（43 图）：看标记、价牌、城名三者的相对位置
	await _shot_map_marker_zoom()


# 只把一座城的据点节点放出来（其余据点、树、地表都藏着，软件渲染才跑得动）
func _show_only_city(_location_code: String) -> void:
	var _object_root: Node = _mworld.get_node_or_null("ObjectRoot")
	if _object_root != null and _object_root is CanvasItem:
		_object_root.visible = true
	var _map_object_root: Node = _mworld.get_node_or_null("ObjectRoot/MapObjectRoot")
	if _map_object_root != null:
		for _child in _map_object_root.get_children():
			if _child is CanvasItem:
				_child.visible = str(_child.name) == "CityRoot"
	var _city_root: Node = _mworld.get_node_or_null("ObjectRoot/MapObjectRoot/CityRoot")
	if _city_root == null:
		print("ECON_ORDER_SHOT 找不到 CityRoot")
		return
	var _shown: int = 0
	for _child in _city_root.get_children():
		if not (_child is CanvasItem):
			continue
		var _code: String = ""
		if _child.has_method("get_location_code"):
			_code = str(_child.get_location_code())
		_child.visible = _code == _location_code
		if _child.visible:
			_shown += 1
	print("ECON_ORDER_SHOT 只放出据点 ", _location_code, "，实际放出 ", _shown, " 个")


# 在 _code 的杂货铺按原版价买 _count 件（真实界面 + 真实 _save()，会记买入均价）
func _buy_goods(_code: String, _uid: String, _count: int) -> bool:
	var _shop: GoodsExchangeInterface = _mworld.goods_exchange_interface_node
	if _shop == null:
		return false
	# 货架备够件数（原版货架按特产随机生成，件数不一定够）
	var _city: Dictionary = WSLocationData.get_city_data(_code)
	var _shelf = _city.get("goods_grocery", [])
	if not (_shelf is Array):
		_shelf = []
		_city["goods_grocery"] = _shelf
	var _has_row: bool = false
	for _row in _shelf:
		if _row is Dictionary and str(_row.get("item", {}).get("uid", "")) == _uid:
			_row["count"] = maxi(int(_row.get("count", 0)), _count + 5)
			_has_row = true
	if not _has_row:
		_shelf.append({"item": {"uid": _uid}, "count": _count + 5})

	GlobalTempData.set_current_location_code(_code)
	LocationUtils.handle_refresh_goods_and_money(WSLocationData.get_city_data(_code))
	_shop.init_location_shop(_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
	_shop.cshow()
	var _box: GoodsBox = null
	for _node in _shop.right_goods_list_interface_node.grid_container_node.get_children():
		if _node.is_queued_for_deletion():
			continue
		if str(_node.item_json.get("uid", "")) == _uid:
			_box = _node
			break
	if _box == null:
		print("ECON_ORDER_SHOT 买不到：货架上没有 ", _uid)
		return false
	var _item: Dictionary = _box.get_item_json()
	_shop.right_goods_list_interface_node.subtract(_item, _count)
	_shop.left_goods_list_interface_node.add(_item, _count)
	_shop._maybe_refresh_commodity_price(_uid)
	_shop._maybe_compute_price_and_update_node()
	var _ok: bool = _shop._save()
	_shop.hide()
	print("ECON_ORDER_SHOT 在 ", _code, " 买了 ", _count, " 件 ", _uid, " ok=", _ok)
	return _ok


# 放大：镜头再近一点，看标记和价牌有没有叠在一起
func _shot_map_marker_zoom() -> void:
	var _camera: Node2D = _mworld.get_node_or_null("CommonCamera")
	if _camera == null:
		print("ECON_ORDER_SHOT 跳过放大图：没有相机")
		return
	_camera.set("zoom", Vector2(2.0, 2.0))
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("43_map_marker_zoom")


# 相机平时跟着玩家队伍走。拍标记时把跟随关掉，挪到指定位置
func _focus_camera_on_point(_point: Vector2) -> void:
	var _camera: Node2D = _mworld.get_node_or_null("CommonCamera")
	if _camera == null or _point == Vector2.ZERO:
		print("ECON_ORDER_SHOT 跳过相机：没找到 CommonCamera")
		return
	_camera.set("is_trace", false)
	_camera.set("trace_node", null)
	_camera.global_position = _point
	_camera.set("target_global_position", _point)
	print("ECON_ORDER_SHOT 相机移到 ", _point)


# ------------------------------------------------------------------ 目检辅助：文字有没有挤出框

# 面板尺寸目检：高度超过 680、或上下边框出屏，就把数字打出来（审核 S1 就靠这个量）
func _report_panel_fit(_ui: EconomyBountyBoardInterface, _tag: String) -> void:
	var _size: Vector2 = _ui.panel_node.size
	var _top: float = _ui.panel_node.global_position.y
	var _view: Vector2 = get_viewport().get_visible_rect().size
	var _max_card: float = _ui.get_max_order_card_width()
	print("ECON_ORDER_SHOT 面板目检（", _tag, "）：高 ", _size.y, " 宽 ", _size.x,
		" 上 ", _top, " 下 ", _top + _size.y, " 屏 ", _view,
		" 最宽卡 ", _max_card, " → ",
		("合格" if (_size.y <= 680.0 + 0.5 and _top >= -0.5 and _top + _size.y <= _view.y + 0.5) else "不合格"))


# 每个标签：文字需要的宽度 > 标签实际宽度就是挤出去了（换行标签按多行高度算）
func _check_text_fit(_ui: EconomyBountyBoardInterface, _tag: String) -> void:
	var _bad: Array = []
	_collect_fit(_ui, _tag, _bad)
	if _bad.is_empty():
		print("ECON_ORDER_SHOT 文字目检（", _tag, "）：没有挤出框的标签")
	else:
		for _line: String in _bad:
			print("ECON_ORDER_SHOT 文字挤出框（", _tag, "）：", _line)


func _collect_fit(_node: Node, _tag: String, _bad: Array) -> void:
	if _node is Label:
		var _label: Label = _node
		if _label.text != "" and _label.is_visible_in_tree():
			var _font: Font = _label.get_theme_font("font")
			var _font_size: int = _label.get_theme_font_size("font_size")
			var _need: Vector2 = _font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size)
			if _need.x > _label.size.x + 1.0:
				_bad.append("「" + _label.text + "」需要宽 " + str(_need.x) + " 实际 " + str(_label.size.x))
	for _child in _node.get_children():
		_collect_fit(_child, _tag, _bad)


# ------------------------------------------------------------------ 搭世界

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
		print("ECON_ORDER_SHOT 失败：MWorldScene.tscn 加载不了")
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
