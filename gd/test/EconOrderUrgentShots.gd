# 经营支柱 M4 第 4 步: 急单的实拍（布告栏订单页上的急单卡 + 大地图上的标记）
#
# 拍两张：
#   44_urgent_order_page  货源城布告栏的「订单」页：板上两张单 + 多一张急单卡（档位写着「急单」）
#   45_urgent_map_marker  接下急单之后，缺货城头上的标记：那件货的图标 + 「急！卖 N 件X」
#
# 单独一个场景：EconOrderShots 那四张图在软件渲染下已经跑满 420 秒，
# 急单这两张不挤在里面，各拍各的。
#
# 用法：
#   ECON_SHOT_DIR=/root/workspace/design_round4/证据/m4-urgent \
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe GODOT_SILENCE_ROOT_WARNING=1 \
#   timeout 420 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconOrderUrgentShots.tscn
extends Control

# 进树之前先藏地图层：软件渲染下整张大地图每帧太慢（和 EconWorldShots 同一招）
const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]

var _mworld: Node = null
var _out_dir: String = "/tmp/m4_urgent_shots"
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
		print("ECON_URGENT_SHOT 失败：大地图没起来")
		get_tree().quit(1)
		return

	await _shot_urgent()

	print("ECON_URGENT_SHOT done dir=", _out_dir)
	get_tree().quit(0)


func _shot(_name: String) -> void:
	await get_tree().create_timer(_delay, true).timeout
	await RenderingServer.frame_post_draw
	var _image: Image = get_viewport().get_texture().get_image()
	var _path: String = _out_dir + "/" + _name + ".png"
	_image.save_png(_path)
	print("ECON_URGENT_SHOT saved=", _path, " size=", _image.get_size())


# ------------------------------------------------------------------ 急单

func _shot_urgent() -> void:
	# 急单要执照；商队主同时能接 2 张，接急单不会撞上「接满了」
	EconomyOrderUtils.clear_all_orders()
	EconomyTrackUtils.clear_all_targets()
	EconomyOrderUtils.get_license()["tier"] = EconomyOrderConstants.LICENSE_CARAVAN
	EconomyOrderUtils.get_license()["bought_day"] = int(WSData.system_counter)

	var _picked: Dictionary = _find_urgent_event_with_node()
	if _picked.is_empty():
		print("ECON_URGENT_SHOT 跳过：没有能摆的急单")
		return
	var _day: int = int(_picked["day"])
	var _event: Dictionary = _picked["event"]
	var _from_code: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, ""))
	var _to_code: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, ""))
	var _goods_uid: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, ""))
	print("ECON_URGENT_SHOT 急单：第 ", _day, " 天 ",
		LocationUtils.get_location_name_by_location_code(_to_code), " 急需 ",
		EconomyPriceUtils.get_goods_name(_goods_uid), "，货源城 ",
		LocationUtils.get_location_name_by_location_code(_from_code),
		"，由头 ", EconomyOrderUtils.get_urgent_kind_text(
			str(_event.get(EconomyOrderConstants.URGENT_FIELD_KIND, ""))))
	for _info in GlobalMessageInterface.message_list:
		if _info is Dictionary and str(_info.get("content", "")).contains("急需"):
			print("ECON_URGENT_SHOT 消息 = ", str(_info.get("content", "")))

	# ---------- 44：货源城布告栏的订单页（板上两张 + 一张急单）
	EconomyOrderUtils.generate_board(_from_code)
	var _enter = _mworld.location_enter_interface_node
	var _node = GlobalLocationData.get_location_node(_from_code)
	_enter.init(_node)
	_enter.show()
	_enter.bounty_button_node.pressed.emit()
	var _ui: EconomyBountyBoardInterface = _enter.bounty_board_interface_node
	_ui.refresh()
	_ui.press_tab(EconomyBountyBoardInterface.TAB_ORDER)
	await get_tree().process_frame
	await get_tree().process_frame
	print("ECON_URGENT_SHOT 订单页卡数 = ", _ui.get_order_card_count(),
		" 板上单数 = ", EconomyOrderUtils.get_board_slots(_from_code).size())
	print("ECON_URGENT_SHOT 订单页卡 = ", _ui.get_order_card_texts())
	print("ECON_URGENT_SHOT 订单页按钮 = ", _ui.get_order_button_texts())
	_check_text_fit(_ui, "急单页")
	_report_panel_fit(_ui, "急单页")
	await _shot("44_urgent_order_page")

	# ---------- 45：接下急单，看缺货城头上的标记
	var _card: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
	if _card.is_empty():
		print("ECON_URGENT_SHOT 跳过标记：板上没有急单卡")
		return
	var _count: int = int(_card.get(EconomyOrderConstants.FIELD_COUNT, 1))
	var _accept: Dictionary = EconomyOrderUtils.accept_order(
		_from_code, str(_card.get(EconomyOrderConstants.FIELD_ID, ""))
	)
	print("ECON_URGENT_SHOT 接急单 ok=", _accept.get("ok", false), " reason=", _accept.get("reason", ""))
	if not bool(_accept.get("ok", false)):
		return
	var _order: Dictionary = _accept.get("order", {})
	var _track_id: String = str(_order.get(EconomyOrderConstants.FIELD_TRACK_ID, ""))
	print("ECON_URGENT_SHOT 急单：赏金 ", _order.get(EconomyOrderConstants.FIELD_REWARD, 0),
		" 押金 ", _order.get(EconomyOrderConstants.FIELD_DEPOSIT, 0),
		" 件数 ", _count,
		" 期限 ", _order.get(EconomyOrderConstants.FIELD_DUE_DAY, 0), " 天")
	_enter.bounty_board_interface_node.hide()
	_enter.hide()

	# 按原版价买一批这货（城头价牌才有买入均价可比）：在买得最便宜的那座城买
	var _buy_code: String = str(_picked.get("buy_code", _from_code))
	if _buy_code == "":
		_buy_code = _from_code
	_buy_goods(_buy_code, _goods_uid, _count)
	EconomyIntelUtils.mark_market_known(_to_code)
	# 缺货城货架上摆上这货，价牌才挂得出来
	var _dest_city: Dictionary = WSLocationData.get_city_data(_to_code)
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

	_show_only_city(_to_code)
	_mworld._econ_price_sign_root_node.refresh()
	_mworld._econ_track_marker_root_node.refresh()
	_mworld._econ_track_panel_node.refresh()
	await get_tree().process_frame
	await get_tree().process_frame

	var _point: Vector2 = GlobalLocationData.get_location_point(_to_code)
	_focus_camera_on_point(_point + Vector2(0, -60))
	await get_tree().process_frame
	await get_tree().process_frame

	var _marker: EconomyTrackMarker = _mworld._econ_track_marker_root_node.get_marker(_track_id)
	if _marker != null:
		print("ECON_URGENT_SHOT 标记位置 = ", _marker.global_position,
			" 城头高差 = ", _point.y - _marker.global_position.y,
			" 文字 = ", _marker.get_label_text())
		var _sign = _mworld._econ_price_sign_root_node.get_sign(_to_code)
		if _sign != null:
			print("ECON_URGENT_SHOT 价牌位置 = ", _sign.global_position,
				" 标记与价牌高差 = ", absf(_marker.global_position.y - _sign.global_position.y))
	else:
		print("ECON_URGENT_SHOT 标记没建出来")
	print("ECON_URGENT_SHOT 追踪面板 = ", _mworld._econ_track_panel_node.get_row_texts())
	await _shot("45_urgent_map_marker")


# 找一个能摆急单、货源城和缺货城都有据点节点的日子。
# 优先挑「在最近的城市买、到缺货城卖还能赚钱」的那一场：这样城头价牌挂得出来，
# 才能目检标记（200 像素）有没有压住价牌（160 像素）。一条都没有就退而求其次。
func _find_urgent_event_with_node() -> Dictionary:
	var _fallback: Dictionary = {}
	for _step in range(1, 25):
		var _day: int = _step * EconomyOrderConstants.URGENT_INTERVAL_DAYS
		EconomyOrderUtils.clear_urgent_event()
		# 挑的时候会连着掷好几场，消息列表会堆一串；每次先清干净，最后只留选中那一场的那一条
		GlobalMessageInterface.message_list.clear()
		GlobalMessageInterface.current_message_info = {}
		WSData.system_counter = float(_day)
		var _event: Dictionary = EconomyOrderUtils.maybe_spawn_urgent_event(_day, 0.1)
		if _event.is_empty():
			continue
		var _from_code: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, ""))
		var _to_code: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, ""))
		if GlobalLocationData.get_location_node(_from_code) == null:
			continue
		if GlobalLocationData.get_location_node(_to_code) == null:
			continue
		var _goods_uid: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, ""))
		var _buy_code: String = _find_cheapest_buy_code(_to_code, _goods_uid)
		if _buy_code == "":
			_buy_code = _from_code
		if _fallback.is_empty():
			_fallback = {"day": _day, "event": _event, "buy_code": _buy_code}
		var _buy_price: int = EconomyPriceUtils.get_buy_unit_price(
			_goods_uid, EconomyPriceUtils.get_location_price_ratio(_buy_code, _goods_uid, 0)
		)
		var _sell_price: int = EconomyPriceUtils.get_sell_unit_price(
			_goods_uid, EconomyPriceUtils.get_location_price_ratio(_to_code, _goods_uid, 0)
		)
		if _sell_price <= _buy_price:
			continue
		print("ECON_URGENT_SHOT 挑中第 ", _day, " 天这一场：在 ", _buy_code, " 买 ", _buy_price,
			" 德里，到 ", _to_code, " 卖 ", _sell_price, " 德里")
		return {"day": _day, "event": _event, "buy_code": _buy_code}
	if not _fallback.is_empty():
		# 用的是退而求其次的那一场：把它重掷一次，消息列表里就只剩这一条
		EconomyOrderUtils.clear_urgent_event()
		GlobalMessageInterface.message_list.clear()
		GlobalMessageInterface.current_message_info = {}
		WSData.system_counter = float(_fallback["day"])
		EconomyOrderUtils.maybe_spawn_urgent_event(int(_fallback["day"]), 0.1)
	return _fallback


# 这种货在哪个据点买最便宜（要有据点节点，才能真的开杂货铺去买）
func _find_cheapest_buy_code(_to_code: String, _goods_uid: String) -> String:
	for _row: Dictionary in EconomyPriceUtils.get_best_buy_location_list(_to_code, _goods_uid, 0):
		var _code: String = str(_row.get("location_code", ""))
		if _code == "" or GlobalLocationData.get_location_node(_code) == null:
			continue
		return _code
	return ""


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
		print("ECON_URGENT_SHOT 找不到 CityRoot")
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
	print("ECON_URGENT_SHOT 只放出据点 ", _location_code, "，实际放出 ", _shown, " 个")


# 在 _code 的杂货铺按原版价买 _count 件（真实界面 + 真实 _save()，会记买入均价）
func _buy_goods(_code: String, _uid: String, _count: int) -> bool:
	var _shop: GoodsExchangeInterface = _mworld.goods_exchange_interface_node
	if _shop == null:
		return false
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
		print("ECON_URGENT_SHOT 买不到：货架上没有 ", _uid)
		return false
	var _item: Dictionary = _box.get_item_json()
	_shop.right_goods_list_interface_node.subtract(_item, _count)
	_shop.left_goods_list_interface_node.add(_item, _count)
	_shop._maybe_refresh_commodity_price(_uid)
	_shop._maybe_compute_price_and_update_node()
	var _ok: bool = _shop._save()
	_shop.hide()
	print("ECON_URGENT_SHOT 在 ", _code, " 买了 ", _count, " 件 ", _uid, " ok=", _ok)
	return _ok


# 相机平时跟着玩家队伍走。拍标记时把跟随关掉，挪到指定位置
func _focus_camera_on_point(_point: Vector2) -> void:
	var _camera: Node2D = _mworld.get_node_or_null("CommonCamera")
	if _camera == null or _point == Vector2.ZERO:
		print("ECON_URGENT_SHOT 跳过相机：没找到 CommonCamera")
		return
	_camera.set("is_trace", false)
	_camera.set("trace_node", null)
	_camera.global_position = _point
	_camera.set("target_global_position", _point)
	print("ECON_URGENT_SHOT 相机移到 ", _point)


# ------------------------------------------------------------------ 目检辅助

# 面板尺寸目检：高度超过 680、或上下边框出屏，就把数字打出来
func _report_panel_fit(_ui: EconomyBountyBoardInterface, _tag: String) -> void:
	var _size: Vector2 = _ui.panel_node.size
	var _top: float = _ui.panel_node.global_position.y
	var _view: Vector2 = get_viewport().get_visible_rect().size
	var _max_card: float = _ui.get_max_order_card_width()
	print("ECON_URGENT_SHOT 面板目检（", _tag, "）：高 ", _size.y, " 宽 ", _size.x,
		" 上 ", _top, " 下 ", _top + _size.y, " 屏 ", _view,
		" 最宽卡 ", _max_card, " → ",
		("合格" if (_size.y <= 680.0 + 0.5 and _top >= -0.5 and _top + _size.y <= _view.y + 0.5) else "不合格"))


# 每个标签：文字需要的宽度 > 标签实际宽度就是挤出去了
func _check_text_fit(_ui: EconomyBountyBoardInterface, _tag: String) -> void:
	var _bad: Array = []
	_collect_fit(_ui, _tag, _bad)
	if _bad.is_empty():
		print("ECON_URGENT_SHOT 文字目检（", _tag, "）：没有挤出框的标签")
	else:
		for _line: String in _bad:
			print("ECON_URGENT_SHOT 文字挤出框（", _tag, "）：", _line)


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
		print("ECON_URGENT_SHOT 失败：MWorldScene.tscn 加载不了")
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
	if _mworld.tip_node != null and is_instance_valid(_mworld.tip_node):
		_mworld.tip_node.hide()

	WSData.system_counter = 7.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.economy_data = {}
	var _money_now: int = WSData.get_player_money()
	if _money_now < 200000:
		WSData.update_money(200000 - _money_now, false)
