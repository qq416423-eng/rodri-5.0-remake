extends Control

const OUT_DIR: String = "/working_dir/c_9ba41e9bc6e1241a/artifacts/file_generation/ttl=63d/output"


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var _bg: ColorRect = ColorRect.new()
    _bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _bg.color = Color(0.14, 0.17, 0.12, 1.0)
    add_child(_bg)
    call_deferred("_capture")


func _capture() -> void:
    # Syntax-verify MWorldScene.gd loads cleanly
    var _mw_script = load("res://gd/game/MWorldScene.gd")
    if _mw_script == null:
        push_error("MWorldScene.gd failed to load!")
        get_tree().quit(1)
        return
    print("[EconIndustryShots] MWorldScene.gd loaded cleanly!")

    WSData.clear_data()
    WSLocationData.init_data()
    EconomyFacilityAutoUtils.reset_state()
    var _loc: String = ""
    for _code in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(str(_code)) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _loc = str(_code)
            break
    var _city: Dictionary = WSLocationData.get_city_data(_loc)
    _city["owner_uid"] = SoldierUtils.get_player_hero_uid()
    _city["population_working_age"] = 960
    _city["population_total"] = 1920
    _city["happiness_level"] = 680.0
    _city["specialty_grocery_positive"] = {"commodity_0001": 100.0, "commodity_0013": 80.0}
    var _wh: Array = []
    GoodsUtils.add_goods(_wh, "commodity_0001", 12)
    GoodsUtils.add_goods(_wh, "commodity_0013", 10)
    WSLocationData.save_warehouse_data(_loc, _wh)
    WSData.player_data.money = 6800
    WSData.system_counter = 120
    WSData.economy_data.erase(EconomyIndustryConstants.DATA_KEY)

    # 1. M11 v3 screenshot with active windfall + steward mode
    var _st: Dictionary = EconomyIndustryUtils.get_fief_state(_loc)
    _st["alloc"][EconomyIndustryConstants.CHAIN_FARM] = 3
    _st["alloc"][EconomyIndustryConstants.CHAIN_WOOD] = 2
    _st["alloc"][EconomyIndustryConstants.CHAIN_MINE] = 2
    _st["accum"][EconomyIndustryConstants.CHAIN_FARM] = 0.72
    _st["accum"][EconomyIndustryConstants.CHAIN_WOOD] = 0.45
    _st["accum"][EconomyIndustryConstants.CHAIN_MINE] = 0.85
    _st["yard"] = {"food_0001": 3, "commodity_0013": 2, "commodity_0001": 2}
    _st["last_summary"] = "昨日产出：黑面包+2、木材+1、铁矿石+2（富矿脉加成）"
    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_RICH_VEIN, 5)
    EconomyIndustryUtils.set_intensity(_loc, EconomyIndustryConstants.INTENSITY_NORMAL)
    var _ui: EconomyIndustryInterface = EconomyIndustryInterface.new()
    add_child(_ui)
    _ui.init(_loc)
    await get_tree().process_frame
    await get_tree().process_frame
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "/ui_m11_v3_windfall.png")
    _ui.queue_free()

    # 2. ModMineInterface v3 screenshot with active silver_fissure windfall + foreman unlocked
    EconomyFacilityAutoUtils.force_window("mine", "silver_fissure", 4)
    EconomyFacilityAutoUtils.set_mode("mine", EconomyFacilityAutoUtils.MODE_FOREMAN, true, 150)
    var _mine: Control = Control.new()
    _mine.set_script(load("res://gd/game/mwBuild/specialBuild/ModMineInterface.gd"))
    add_child(_mine)
    _mine.show_interface()
    var _mine_ore: Dictionary = {"iron": 42.6, "copper": 18.2, "silver": 6.4}
    _mine.update_status({
        "warnings": ["积水 68% 影响开采", "木材支撑偏低，注意塌方风险"],
        "stats": [
            {"k": "矿井深度", "v": "第 2 层 · 铜铁伴生", "c": "gold"},
            {"k": "井下工人", "v": "14人 (兵6/俘8)", "c": "white"},
            {"k": "粮库储备", "v": "够 9 天", "c": "green"},
            {"k": "产权状态", "v": "永久拥有", "c": "blue"},
        ],
        "bars": [
            {"label": "本层矿量", "value": 3420.0, "max": 5000.0, "text": "3420/5000"},
            {"label": "工具耐久", "value": 64.0, "max": 100.0, "text": "64/100"},
            {"label": "工人士气", "value": 74.0, "max": 100.0, "text": "74/100"},
            {"label": "木材支撑", "value": 34.0, "max": 100.0, "text": "34/100"},
            {"label": "积水水位", "value": 68.0, "max": 100.0, "text": "68/100", "bad_high": true},
        ],
        "sliders": [
            {"label": "俘虏镇压", "value": 14.0, "max": 16.0, "text": "14/16 (抵扣88%)", "c": "yellow"},
        ],
        "chips": [
            {"text": "地下作业·不受天气", "c": "dim"},
            {"text": "深度产出加成 +25%", "c": "green"},
        ],
        "ore_stock": _mine_ore,
        "owned": true,
        "capacity": 150,
        "auto_state": EconomyFacilityAutoUtils.get_ui_snapshot("mine", true, 150, _mine_ore),
        "detail": "日耗 280 点粮 · 补工具 50 金/次 · 抽积水与补坑木可立解隐患",
    })
    await get_tree().process_frame
    await get_tree().process_frame
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "/ui_mine_v3.png")
    _mine.queue_free()

    # 3. ModLumberMillInterface v3 screenshot with active sunny_window windfall + reserve repair
    EconomyFacilityAutoUtils.force_window("lumber", "sunny_window", 5)
    EconomyFacilityAutoUtils.set_reserve_auto_repair("lumber", true)
    var _lumb: Control = Control.new()
    _lumb.set_script(load("res://gd/game/mwBuild/specialBuild/ModLumberMillInterface.gd"))
    add_child(_lumb)
    _lumb.show_interface()
    _lumb.update_status({
        "warnings": ["工具耐久仅余 28%，伐木效率下降"],
        "stats": [
            {"k": "林场工人", "v": "12人 (兵5/俘6/向导1)", "c": "white"},
            {"k": "日均伐木", "v": "+14.5 木/日", "c": "green"},
            {"k": "粮库储备", "v": "够 11 天", "c": "green"},
            {"k": "产权状态", "v": "永久拥有", "c": "blue"},
        ],
        "bars": [
            {"label": "工具耐久", "value": 28.0, "max": 100.0, "text": "28/100"},
            {"label": "工人士气", "value": 82.0, "max": 100.0, "text": "82/100"},
        ],
        "sliders": [
            {"label": "俘虏镇压", "value": 15.0, "max": 15.0, "text": "15/15 满额不逃", "c": "green"},
            {"label": "防走失", "value": 96.0, "max": 100.0, "text": "向导全覆盖 96%", "c": "green"},
        ],
        "chips": [
            {"text": "晴朗天气 · 伐木顺畅", "c": "green"},
            {"text": "每 40 普木附产 1 稀有木材", "c": "gold"},
        ],
        "wood_stock": 86.5,
        "owned": true,
        "capacity": 80,
        "auto_state": EconomyFacilityAutoUtils.get_ui_snapshot("lumber", true, 80, 86.5),
        "detail": "日耗 210 点粮 · 补工具 50 金/次 · 向导覆盖可压低走失率",
    })
    await get_tree().process_frame
    await get_tree().process_frame
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "/ui_lumber_v3.png")

    print("[EconIndustryShots] Saved 3 v3 screenshots (M11 + Mine + LumberMill)")
    get_tree().quit(0)
