# 经营支柱 M4 行商 2.0（v2）实拍脚本（xvfb-run + softpipe 渲染真实游戏内界面）
extends Control

const OUT_DIR: String = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/42087726-faed-4e0d-981d-50b1e7a6c665/"

var _caravan_ui: EconomyCaravanInterface = null
var _event_ui: EconomyRoadEventInterface = null


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    call_deferred("_capture")


func _wait_frames() -> void:
    for _i in range(2):
        await get_tree().process_frame


func _capture() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalTempData.set_current_location_code("")
    WSData.player_data = {
        "money": 12800,
        "team": [],
        "goods": [],
        "morale": 60.0,
        "reputation_value": 0.0,
    }
    WSData.system_counter = 22.0
    WSData.economy_data = {}

    var _cities: Array = []
    for _code in WSLocationData.city_data.keys():
        var _c: String = str(_code)
        if LocationUtils.get_location_type(_c) == LocationConstants.LOCATION_TYPE_ENUM.CITY and LocationUtils.has_resolved_location_name(_c):
            _cities.append(_c)
            if _cities.size() >= 3:
                break

    var _city_a: String = str(_cities[0])
    var _city_b: String = str(_cities[1]) if _cities.size() > 1 else _city_a
    var _city_c: String = str(_cities[2]) if _cities.size() > 2 else _city_a

    # 放一车带 4 种性格的货（点亮 2 条词条：重装大宗 + 豪赌珍货）
    WSData.save_my_goods([
        {"item": {"uid": "commodity_0001"}, "count": 4},
        {"item": {"uid": "commodity_0017"}, "count": 2},
        {"item": {"uid": "food_0001"}, "count": 2},
        {"item": {"uid": "commodity_0027"}, "count": 2},
    ])
    EconomyTrade2Utils.set_caravan_level(3)
    EconomyTrade2Utils.equip_caravan_mod("iron_wheels")
    EconomyTrade2Utils.add_city_rep(_city_a, 85, false)
    EconomyTrade2Utils.add_city_rep(_city_b, 48, false)
    EconomyTrade2Utils.add_city_rep(_city_c, 16, false)
    EconomyTrade2Utils._get_state_store()["streak"] = 3
    EconomyTrade2Utils.set_risk(64)
    EconomyTrade2Utils.get_or_refresh_boom(true)

    # 模拟复古大地图暗草底，让实拍观感贴近实机
    var _bg: ColorRect = ColorRect.new()
    _bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _bg.color = Color(0.22, 0.25, 0.17, 1.0)
    add_child(_bg)

    # 1. 车队面板 Tab 0（车队与改装）
    _caravan_ui = EconomyCaravanInterface.new()
    add_child(_caravan_ui)
    _caravan_ui.open(_city_a)
    _caravan_ui.switch_tab(0)
    await _wait_frames()
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "m4_v2_shot_caravan_tab1.png")

    # 2. 车队面板 Tab 1（货仓与商誉）
    _caravan_ui.switch_tab(1)
    await _wait_frames()
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "m4_v2_shot_caravan_tab2.png")
    _caravan_ui.close_panel()

    # 3. 路遇事件卡（石关驿站横幅 + 实时检定徽章）
    _event_ui = EconomyRoadEventInterface.new()
    add_child(_event_ui)
    EconomyTrade2Utils.trigger_road_event("patrol_contraband", _city_a)
    EconomyTrade2Utils.trigger_road_event("bandit_toll", _city_b)
    _event_ui._sync_state(true)
    await _wait_frames()
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "m4_v2_shot_event_gate.png")

    # 4. 路遇事件卡（野外官道横幅 + 响马不足红色警示徽章）
    EconomyTrade2Utils.set_caravan_level(1)
    EconomyEventUtils.clear_all()
    EconomyTrade2Utils.trigger_road_event("bandit_toll", _city_b)
    _event_ui._sync_state(true)
    await _wait_frames()
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "m4_v2_shot_event_road.png")

    # 5. 大地图右上角紧凑 HUD 状态条 + 稍后处理浮标（分别拍：先拍浮标）
    _event_ui._on_defer_pressed()
    await _wait_frames()
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "m4_v2_shot_hud_deferred.png")

    EconomyEventUtils.clear_all()
    _event_ui._sync_state(true)
    await _wait_frames()
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "m4_v2_shot_hud_status.png")

    print("ECON_TRADE2_SHOTS OK")
    get_tree().quit(0)
