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
    WSData.clear_data()
    WSLocationData.init_data()
    var _loc: String = ""
    for _code in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(str(_code)) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _loc = str(_code)
            break
    var _city: Dictionary = WSLocationData.get_city_data(_loc)
    _city["owner_uid"] = SoldierUtils.get_player_hero_uid()
    _city["population_working_age"] = 960
    _city["population_total"] = 1920
    _city["happiness_level"] = 580.0
    _city["specialty_grocery_positive"] = {"commodity_0001": 100.0, "commodity_0013": 80.0}
    WSData.player_data.money = 6800
    WSData.system_counter = 120
    WSData.economy_data.erase(EconomyIndustryConstants.DATA_KEY)

    var _ui: EconomyIndustryInterface = EconomyIndustryInterface.new()
    add_child(_ui)

    # Shot 1: Balanced + Pit-prop synergy + goods in open yard
    var _st: Dictionary = EconomyIndustryUtils.get_fief_state(_loc)
    _st["alloc"][EconomyIndustryConstants.CHAIN_FARM] = 3
    _st["alloc"][EconomyIndustryConstants.CHAIN_WOOD] = 2
    _st["alloc"][EconomyIndustryConstants.CHAIN_MINE] = 2
    _st["accum"][EconomyIndustryConstants.CHAIN_FARM] = 0.72
    _st["accum"][EconomyIndustryConstants.CHAIN_WOOD] = 0.45
    _st["accum"][EconomyIndustryConstants.CHAIN_MINE] = 0.85
    _st["yard"] = {"food_0001": 3, "commodity_0013": 2, "commodity_0001": 2}
    _st["last_summary"] = "昨日产出：黑面包+2、木材+1、铁矿石+1"
    EconomyIndustryUtils.set_intensity(_loc, EconomyIndustryConstants.INTENSITY_NORMAL)
    _ui.init(_loc)
    await get_tree().process_frame
    await get_tree().process_frame
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "/ui_m11_industry_balanced.png")

    # Shot 2: Overdrive + Food/Pit-prop shortage warning (red frame)
    _st["alloc"][EconomyIndustryConstants.CHAIN_FARM] = 1
    _st["alloc"][EconomyIndustryConstants.CHAIN_WOOD] = 0
    _st["alloc"][EconomyIndustryConstants.CHAIN_MINE] = 6
    EconomyIndustryUtils.set_intensity(_loc, EconomyIndustryConstants.INTENSITY_PUSH)
    _ui.init(_loc)
    await get_tree().process_frame
    await get_tree().process_frame
    get_viewport().get_texture().get_image().save_png(OUT_DIR + "/ui_m11_industry_warning.png")

    print("[EconIndustryShots] Saved 2 screenshots to " + OUT_DIR)
    get_tree().quit(0)
