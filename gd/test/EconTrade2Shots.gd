# 经营支柱 M4 行商 2.0 实拍脚本（配合 xvfb-run + softpipe 渲染真实游戏内界面截图）
extends Control

const OUT_DIR: String = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/42087726-faed-4e0d-981d-50b1e7a6c665/"

var _caravan_ui: EconomyCaravanInterface = null
var _event_ui: EconomyRoadEventInterface = null


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    call_deferred("_capture")


func _capture() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    WSData.player_data = {
        "money": 8500,
        "team": [],
        "goods": [],
        "morale": 60.0,
        "reputation_value": 0.0,
    }
    WSData.system_counter = 18.0
    WSData.economy_data = {}

    var _city_a: String = ""
    var _city_b: String = ""
    for _code in WSLocationData.city_data.keys():
        var _c: String = str(_code)
        if LocationUtils.get_location_type(_c) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            if _city_a == "":
                _city_a = _c
            elif _city_b == "":
                _city_b = _c
                break

    WSData.save_my_goods([
        {"item": {"uid": "commodity_0001"}, "count": 4},
        {"item": {"uid": "commodity_0017"}, "count": 3},
        {"item": {"uid": "food_0001"}, "count": 2},
        {"item": {"uid": "commodity_0032"}, "count": 1},
    ])
    EconomyTrade2Utils.set_caravan_level(2)
    EconomyTrade2Utils.add_city_rep(_city_a, 85)
    if _city_b != "":
        EconomyTrade2Utils.add_city_rep(_city_b, 42)

    # 1. 拍车队整备与信誉面板
    _caravan_ui = EconomyCaravanInterface.new()
    add_child(_caravan_ui)
    _caravan_ui.open(_city_a)
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    var _img1: Image = get_viewport().get_texture().get_image()
    _img1.save_png(OUT_DIR + "m4_shot_caravan_panel.png")
    _caravan_ui.close_panel()

    # 2. 拍路上二选一事件卡（含 pixel-art-fixer 真像素化商路横幅）
    _event_ui = EconomyRoadEventInterface.new()
    add_child(_event_ui)
    var _ev: Dictionary = EconomyTrade2Utils.trigger_road_event("bandit_toll", _city_a)
    _event_ui.open_event(_ev)
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    var _img2: Image = get_viewport().get_texture().get_image()
    _img2.save_png(OUT_DIR + "m4_shot_road_event.png")
    _event_ui._on_ok_pressed()

    print("ECON_TRADE2_SHOTS OK")
    get_tree().quit(0)
