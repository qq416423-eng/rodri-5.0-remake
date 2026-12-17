# M4 v3 实机 UI 截图脚本（Xvfb 真引擎渲染，用于肉眼视觉验收与 AI 感质检）
extends Node

const OUT_DIR: String = "/tmp/m4_v3_shots"
var _mworld: Node = null
var _city_a: String = ""


func _ready() -> void:
    DirAccess.make_dir_recursive_absolute(OUT_DIR)
    await _setup_world()
    if _mworld == null:
        get_tree().quit(1)
        return

    # 1. 马市界面：4 档真实载具 + 篷布商车防雨说明 + 正常载重条
    await _shot_horse_market()
    # 2. 杂货铺界面：红字超载提示条 + 稀罕严查货物特性说明
    await _shot_grocery_overload()
    # 3. 城市据点入口：LocationInfoPanel 原版关系商贸条（无多余车队按钮）
    await _shot_city_entry()
    # 4. 账本明细：M6 单兵养兵成本对比行
    await _shot_ledger_m6()
    # 5. 重构后的零印钞路遇事件卡（响马拦路·真实随行兵威慑明牌）
    await _shot_road_event()

    print("M4_V3_SHOTS_DONE dir=", OUT_DIR)
    get_tree().quit(0)


func _setup_world() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "行商实拍"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await _wait_frames(3)
    _mworld.mw_clock_and_day_light_controller_node.stop()

    WSData.system_counter = 32.0
    WSData.economy_data = {}
    WSData.player_data.money = 28500

    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY \
                and EconomyPriceUtils.has_grocery(_code):
            _city_a = _code
            break


func _wait_frames(_n: int = 3) -> void:
    for _i in range(_n):
        await get_tree().process_frame


func _capture(_name: String) -> void:
    await RenderingServer.frame_post_draw
    var _img: Image = get_viewport().get_texture().get_image()
    var _path: String = OUT_DIR + "/" + _name
    _img.save_png(_path)
    print("  SAVED ", _path, " ", _img.get_width(), "x", _img.get_height())


func _shot_horse_market() -> void:
    # 让马市货架包含全部 4 档载具方便一次看清
    var _shelf: Array = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_DONKEY}, "count": 2},
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_CART}, "count": 2},
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_HEAVY}, "count": 1},
    ]
    WSLocationData.save_city_goods(_city_a, LocationConstants.CITY_LOCATION_TYPE_ENUM.HORSE, _shelf)
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": "commodity_0001"}, "count": 6},
    ]
    var _shop: GoodsExchangeInterface = _mworld.goods_exchange_interface_node
    _shop.init_location_shop(_city_a, LocationConstants.CITY_LOCATION_TYPE_ENUM.HORSE)
    _shop.cshow()
    var _ed: EquipmentDetailInterface = _shop.equipment_detail_interface_node
    _ed.init(GoodsUtils.get_json_by_simple_json({"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, null))
    _ed.ishow(_shop.right_show_equipment_detail_interface_point_node.global_position)
    await _wait_frames(4)
    await _capture("m4_v3_shot_horse_market.png")
    _ed.close()
    _shop.hide()


func _shot_grocery_overload() -> void:
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_DONKEY}, "count": 1},
        {"item": {"uid": "commodity_0001"}, "count": 12},
        {"item": {"uid": "commodity_0027"}, "count": 2},
    ]
    var _shop: GoodsExchangeInterface = _mworld.goods_exchange_interface_node
    _shop.init_location_shop(_city_a, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    _shop.cshow()
    var _ed: EquipmentDetailInterface = _shop.equipment_detail_interface_node
    _ed.init(GoodsUtils.get_json_by_simple_json({"uid": "commodity_0027"}, null))
    _ed.ishow(_shop.left_show_equipment_detail_interface_point_node.global_position)
    await _wait_frames(4)
    await _capture("m4_v3_shot_grocery_overload.png")
    _ed.close()
    _shop.hide()


func _shot_city_entry() -> void:
    WSLocationData.get_city_data(_city_a)["player_relation_value"] = 24.0
    var _loc_node = GlobalLocationData.get_location_node(_city_a)
    var _lei: LocationEnterInterface = _mworld.location_enter_interface_node
    _lei.init(_loc_node)
    _lei.show()
    await _wait_frames(5)
    await _capture("m4_v3_shot_city_entry.png")
    _lei.chide()


func _shot_ledger_m6() -> void:
    WSData.player_data.team = [SoldierUtils.get_player_hero_json()]
    for _i in range(8):
        WSData.player_data.team.append({
            "uid": "regular_soldier_0039",
            "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
            "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
        })
    WSData.refresh_wages()
    var _mask_scene = load("res://tscn/game/interface/ws/IncomeDetailMaskInterface.tscn")
    var _mask = _mask_scene.instantiate()
    _mworld.get_node("CanvasLayer").add_child(_mask)
    var _ledger: IncomeDetailInterface = _mask.income_detail_interface_node
    _ledger.init()
    _ledger.set_detail_expanded(true)
    _mask.show()
    await _wait_frames(3)
    _ledger.detail_scroll_node.scroll_vertical = 180
    await _wait_frames(2)
    await _capture("m4_v3_shot_ledger_m6.png")
    _mask.queue_free()


func _shot_road_event() -> void:
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": "commodity_0027"}, "count": 2},
    ]
    EconomyTrade2Utils.trigger_road_event("bandit_toll", _city_a)
    var _ui: EconomyRoadEventInterface = _mworld._econ_road_event_interface_node
    _ui._sync_state()
    await _wait_frames(4)
    await _capture("m4_v3_shot_road_event.png")
    _ui._on_choice_pressed(1)
    await _wait_frames(2)
    _ui._on_ok_pressed()
