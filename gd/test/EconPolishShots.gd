# 临时真实渲染截图脚本（用 Xvfb 软件渲染截取润色后的布告栏 UI，供视觉自检与交付附图）
extends Control

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const Story = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
const S4 = preload("res://gd/util/EconomyStage4MercenaryUtils.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const S6 = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const BOUNTY_BOARD: PackedScene = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")

var _out_dir: String = "/tmp/econ_polish_shots"


func _ready() -> void:
	get_window().size = Vector2i(1408, 704)
	var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
	if _env_dir != "":
		_out_dir = _env_dir
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var _st: Dictionary = _setup_world()
	await _shot_market_light_village(_st)
	await _shot_partner_dela_interactive(_st)
	await _shot_partner_dela_row2_scrolled(_st)
	print("POLISH_SHOTS_DONE dir=", _out_dir)
	get_tree().quit(0)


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
	await get_tree().create_timer(0.35, true).timeout
	await RenderingServer.frame_post_draw
	var _img: Image = get_viewport().get_texture().get_image()
	var _path: String = _out_dir + "/" + _filename
	_img.save_png(_path)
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
