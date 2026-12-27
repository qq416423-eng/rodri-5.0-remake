# 临时真实渲染截图脚本（用 Xvfb 软件渲染截取润色后的布告栏 UI，供视觉自检与交付附图）
extends Control

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const Story = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
const S4 = preload("res://gd/util/EconomyStage4MercenaryUtils.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const S6 = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const BOUNTY_BOARD: PackedScene = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")

var _failed := false
var _out_dir: String = "/tmp/econ_polish_shots"


func _ready() -> void:
	get_window().size = Vector2i(1408, 704)
	var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
	if _env_dir != "":
		_out_dir = _env_dir
	DirAccess.make_dir_recursive_absolute(_out_dir)

	# 与城镇打开管理面板时保持一致。
	GlobalMessageInterface.set_management_view(true, true)
	var _st: Dictionary = _setup_world()
	await _shot_market_light_village(_st)
	await _shot_partner_dela_interactive(_st)
	await _shot_partner_dela_row2_scrolled(_st)
	await _shot_badges()
	print("POLISH_SHOTS_DONE dir=", _out_dir)
	get_tree().quit(1 if _failed else 0)


func _setup_world() -> Dictionary:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _hero: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero["name"] = "润色截图"
	WSData.init_player(_hero)
	WSData.system_counter = 12.0
	WSData.player_data["money"] = 12500
	WSData.economy_data = {}
	var _st: Dictionary = EconomyMarketBgUtils.reset_state(10)
	EconomyMarketBgUtils.step_days(_st, 2)

	# 准备光村压库停织现场剧情 + 清仓商情
	_st["actors"][C.ACTOR_LIGHT_VILLAGE]["tool_wear"] = 20
	_st["actors"][C.ACTOR_LIGHT_VILLAGE]["stock"][C.GOODS_LINEN] = 16
	_st["actors"][C.ACTOR_LIGHT_VILLAGE]["status"] = "overstocked"
	Story.on_light_village_loom_tick(_st, 12, "overstocked", 20, 16, 0)
	EconomyMarketBgUtils._step6_update_offers_and_rumors(_st, 12)

	# 准备德拉丰富的四～六阶段活跃内容
	var _pr := S5.propose_local_project(_st, {
		"project_type": "bridge", "location_code": C.LOC_DELA, "timber_req": 1, "cash_req": 50, "build_days": 2,
		"sponsors": [{"actor_id": "player", "share_cash": 50}],
	})
	S5.try_project_low_cost_workaround(_st, str(_pr["project"]["id"]), true)
	var _ch := S5.create_stall_canopy_chain(_st)
	S5.resolve_stall_canopy_chain(_st, str(_ch["chain"]["id"]), "four_stalls_pool_canopy")
	S6.register_polity_fiscal(_st, {
		"polity_id": "pol_" + C.LOC_DELA, "name": "德拉城库", "collection_point": C.LOC_DELA,
		"initial_cash": 600, "fund_source_actor": "player", "sync_from_location_tax": true,
	})
	S6.enact_trade_restriction(_st, {
		"type": "tariff", "control_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "start_day": 12, "end_day": 28,
	})
	return _st


func _snap(_filename: String) -> void:
	# 模拟关闭操作反馈后再核对底下的卡片。
	GlobalMessageInterface.hide_center_message()
	for frame in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	for child in get_children():
		if child is EconomyBountyBoardInterface and not child.is_queued_for_deletion():
			var size_px: Vector2 = child.panel_node.size
			print("PANEL ", _filename, " ", size_px)
			if size_px.x > 1040 or size_px.y > 680:
				_failed = true
			for control in child.cards_root_node.get_children():
				if control is ScrollContainer and not control.is_queued_for_deletion():
					var area: Rect2 = control.get_global_rect()
					print("SCROLL ", area, " ", control.scroll_vertical, " max ", control.get_v_scroll_bar().max_value)
					if _filename.begins_with("polish_shot_06"):
						var visible_cards := 0
						for card in control.find_children("*", "PanelContainer", true, false):
							var bounds: Rect2 = card.get_global_rect()
							if card.is_visible_in_tree() and area.intersects(bounds):
								visible_cards += 1
								if not area.encloses(bounds):
									push_error("滚到底仍有残缺卡片 %s" % bounds)
									_failed = true
						if visible_cards != 4:
							push_error("滚到底应恰好显示四张卡片")
							_failed = true
					for btn in control.find_children("*", "Button", true, false):
						var rect: Rect2 = btn.get_global_rect()
						if btn.is_visible_in_tree() and area.intersects(rect) and not area.encloses(rect):
							push_error("%s 按钮裁切 %s %s" % [_filename, btn.text, rect])
							_failed = true
				if control is ScrollContainer and control.get_h_scroll_bar().visible:
					push_error("合伙卡片横向越界")
					_failed = true
	var _img: Image = get_viewport().get_texture().get_image()
	var _path: String = _out_dir + "/" + _filename
	if _img.save_png(_path) != OK:
		_failed = true
		return
	print("POLISH_SHOT saved=", _path, " size=", _img.get_size())


func _shot_market_light_village(_st: Dictionary) -> void:
	var _board: EconomyBountyBoardInterface = BOUNTY_BOARD.instantiate()
	add_child(_board)
	_board.init(C.LOC_LIGHT_VILLAGE)
	_board.press_tab(EconomyBountyBoardInterface.TAB_MARKET)
	_board.show()
	await get_tree().process_frame
	var _det: Button = _board.find_child("StoryDetailButton", true, false) as Button
	if _det != null:
		_det.pressed.emit()
	await _snap("polish_shot_01_market_story.png")
	_board.queue_free()
	await get_tree().process_frame


func _shot_partner_dela_interactive(_st: Dictionary) -> void:
	var _board: EconomyBountyBoardInterface = BOUNTY_BOARD.instantiate()
	add_child(_board)
	_board.init(C.LOC_DELA)
	_board.press_tab(EconomyBountyBoardInterface.TAB_PARTNER)
	_board.show()
	await _snap("polish_shot_02_partner_top.png")
	_board.queue_free()
	await get_tree().process_frame


func _shot_partner_dela_row2_scrolled(_st: Dictionary) -> void:
	var _board: EconomyBountyBoardInterface = BOUNTY_BOARD.instantiate()
	add_child(_board)
	_board.init(C.LOC_DELA)
	_board.press_tab(EconomyBountyBoardInterface.TAB_PARTNER)
	_board.show()
	await get_tree().process_frame
	var _btn_rain: Button = _board.find_child("Partner_s5_market_rain", true, false) as Button
	if _btn_rain != null:
		_btn_rain.pressed.emit()
	await get_tree().process_frame
	var _sc: ScrollContainer = null
	for _c in _board.cards_root_node.get_children():
		if _c is ScrollContainer:
			_sc = _c
			break
	if _sc != null:
		_sc.scroll_vertical = 500
	await _snap("polish_shot_03_partner_stage56.png")
	_board.queue_free()
	await get_tree().process_frame

# 固定收盘行情和目的地，用同一条路核对投用路桥、关税与通商证的显示。
func _shot_badges() -> void:
	var st := EconomyMarketBgUtils.reset_state(12)
	var uid: String = C.GOODS_LINEN
	st.actors[C.ACTOR_LIGHT_VILLAGE].stock[uid] = 12
	st.actors[C.ACTOR_DELA_HH].stock[uid] = 0
	st.actors[C.ACTOR_DELA_HH].cash = 5000
	st.nodes[C.LOC_LIGHT_VILLAGE].price_bp[uid] = C.PRICE_BP_MIN
	st.nodes[C.LOC_DELA].price_bp[uid] = C.PRICE_BP_MAX
	st.nodes[C.LOC_DELA].deferred_need[uid] = 10
	EconomyStage2MarketUtils.publish_closing_quotes(st, 11)
	var bridge := S5.propose_local_project(st, {"project_type":"bridge","location_code":C.LOC_DELA})
	bridge.project.status = "operational"
	S6.enact_trade_restriction(st, {"type":"tariff","control_location":C.LOC_DELA,"start_day":12})
	var board: EconomyBountyBoardInterface = BOUNTY_BOARD.instantiate()
	add_child(board)
	board.init(C.LOC_DELA)
	board.press_tab(EconomyBountyBoardInterface.TAB_PARTNER)
	board.show()
	await _snap("polish_shot_04_bridge_tax.png")
	var btn := board.find_child("Partner_s6_transit", true, false) as Button
	if btn != null and not btn.disabled:
		btn.pressed.emit()
	else:
		_failed = true
	await _snap("polish_shot_05_pact.png")
	if board.find_child("Partner_s6_transit", true, false) != null:
		_failed = true
	# 只在截图夹具中补一张护运卡，覆盖四卡并存和撤单按钮。
	var s4 := S4.ensure_stage4_state(st)
	s4.escorts["preview"] = {"id":"preview", "status":"signed", "settled":false,
		"dest_loc":C.LOC_DELA, "total_reserved":100, "delivery_deadline_day":18}
	var start := board.find_child("Partner_s5_order_start", true, false) as Button
	if start == null:
		_failed = true
		return
	start.pressed.emit()
	for frame in 6:
		await get_tree().process_frame
	var cancel := board.find_child("Partner_s5_order_cancel", true, false) as Button
	var detour := board.find_child("Partner_escort_detour", true, false) as Button
	if cancel == null or detour == null:
		_failed = true
	for control in board.cards_root_node.get_children():
		if control is ScrollContainer:
			control.scroll_vertical = 9999
	await _snap("polish_shot_06_four_cards.png")
	board.queue_free()
