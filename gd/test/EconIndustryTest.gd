extends Node

var _pass: int = 0
var _fail: int = 0


func _check(_cond: bool, _msg: String) -> void:
    if _cond:
        _pass += 1
    else:
        _fail += 1
        push_error("[FAIL] " + _msg)
        print("[FAIL] " + _msg)


func _ready() -> void:
    call_deferred("_run")


func _pick_test_village() -> String:
    for _code in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(str(_code)) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            return str(_code)
    return str(WSLocationData.city_data.keys()[0])


func _run() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    var _loc: String = _pick_test_village()
    var _city: Dictionary = WSLocationData.get_city_data(_loc)
    _city["owner_uid"] = SoldierUtils.get_player_hero_uid()
    _city["population_working_age"] = 720
    _city["population_total"] = 1440
    _city["happiness_level"] = 500.0
    _city["warehouse"] = []
    _city["specialty_grocery_positive"] = {"commodity_0001": 100.0, "commodity_0013": 80.0}
    WSData.player_data.money = 5000
    WSData.player_data.goods = []
    WSData.system_counter = 100
    WSData.economy_data.erase(EconomyIndustryConstants.DATA_KEY)

    # 1. Labor pool from real working-age pop (720 / 120 = 6 teams)
    var _total: int = EconomyIndustryUtils.get_total_labor(_loc)
    _check(_total == 6, "total labor should be 6 for 720 working_age, got %d" % _total)

    # 2. Affinity from real specialty
    var _aff_mine: Dictionary = EconomyIndustryUtils.get_chain_affinity(_loc, EconomyIndustryConstants.CHAIN_MINE)
    var _aff_wood: Dictionary = EconomyIndustryUtils.get_chain_affinity(_loc, EconomyIndustryConstants.CHAIN_WOOD)
    _check(bool(_aff_mine["has_affinity"]) and is_equal_approx(float(_aff_mine["mult"]), 1.25), "mine affinity should be active 1.25")
    _check(bool(_aff_wood["has_affinity"]), "wood affinity should be active")

    # 3. Synergies: food shortage & pit prop shortage vs bonus
    var _st: Dictionary = EconomyIndustryUtils.get_fief_state(_loc)
    _st["alloc"][EconomyIndustryConstants.CHAIN_FARM] = 0
    _st["alloc"][EconomyIndustryConstants.CHAIN_WOOD] = 0
    _st["alloc"][EconomyIndustryConstants.CHAIN_MINE] = 3
    var _p_bad: Dictionary = EconomyIndustryUtils.get_daily_preview(_loc)
    _check(bool(_p_bad["food_shortage"]), "0 farm with 3 mine should trigger food_shortage")
    _check(bool(_p_bad["pit_prop_shortage"]), "0 wood with 3 mine should trigger pit_prop_shortage")
    _check(float(_p_bad["chains"][EconomyIndustryConstants.CHAIN_MINE]["synergy_mult"]) < 0.70, "mine synergy_mult should combine both penalties")

    # Apply balanced / pit-prop bonus setup: farm=3, wood=1, mine=2 -> req_farm=ceil(3*0.5)=2 <= 3; wood=1 >= ceil(2*0.5)=1
    _st["alloc"][EconomyIndustryConstants.CHAIN_FARM] = 3
    _st["alloc"][EconomyIndustryConstants.CHAIN_WOOD] = 1
    _st["alloc"][EconomyIndustryConstants.CHAIN_MINE] = 2
    var _p_good: Dictionary = EconomyIndustryUtils.get_daily_preview(_loc)
    _check(not bool(_p_good["food_shortage"]), "3 farm with 3 heavy should not trigger food_shortage")
    _check(bool(_p_good["pit_prop_bonus"]), "1 wood with 2 mine should trigger pit_prop_bonus")
    _check(is_equal_approx(float(_p_good["chains"][EconomyIndustryConstants.CHAIN_MINE]["synergy_mult"]), 1.20), "mine synergy_mult should be 1.20")

    # 4. Labor bounds check
    _check(not EconomyIndustryUtils.adjust_labor(_loc, EconomyIndustryConstants.CHAIN_FARM, 1), "cannot exceed total labor 6")
    _check(EconomyIndustryUtils.adjust_labor(_loc, EconomyIndustryConstants.CHAIN_MINE, -1), "can decrease mine by 1")
    _check(EconomyIndustryUtils.adjust_labor(_loc, EconomyIndustryConstants.CHAIN_WOOD, 1), "can increase wood by 1")

    # 5. Intensity push drains happiness & doubles upkeep
    EconomyIndustryUtils.set_intensity(_loc, EconomyIndustryConstants.INTENSITY_PUSH)
    var _p_push: Dictionary = EconomyIndustryUtils.get_daily_preview(_loc)
    _check(int(_p_push["daily_upkeep"]) == 6 * 12, "push upkeep should be 72, got %d" % int(_p_push["daily_upkeep"]))
    _check(float(_p_push["happiness_delta"]) < -2.0, "push happiness_delta should be negative")

    # 6. Run 5 days without warehouse -> produces into open yard, deducts real money, updates happiness
    var _money_before: int = WSData.get_player_money()
    var _happy_before: float = float(_city["happiness_level"])
    for _d in range(5):
        WSData.system_counter += 1
        EconomyIndustryUtils.on_day_pass()
    _check(WSData.get_player_money() < _money_before, "daily upkeep should deduct real player money")
    _check(float(_city["happiness_level"]) < _happy_before, "push intensity should lower real city happiness")
    var _yard_cnt: int = EconomyIndustryUtils.get_yard_total_count(EconomyIndustryUtils.get_fief_state(_loc))
    _check(_yard_cnt > 0 and _yard_cnt <= EconomyIndustryConstants.OPEN_YARD_CAPACITY, "yard should hold produced goods within cap, got %d" % _yard_cnt)

    # 7. Collect yard to player backpack (food items get valid detail)
    var _col: Dictionary = EconomyIndustryUtils.collect_yard_to_player(_loc)
    _check(int(_col["moved"]) == _yard_cnt, "collect should move all yard goods")
    _check(EconomyIndustryUtils.get_yard_total_count(EconomyIndustryUtils.get_fief_state(_loc)) == 0, "yard should be empty after collect")
    var _has_valid_food: bool = false
    for _g in WSData.get_player_goods():
        if str(_g.get("item", {}).get("uid", "")) == "food_0001":
            _has_valid_food = _g.has("detail") and _g["detail"].size() == int(_g["count"])
    _check(_has_valid_food, "produced food_0001 in player backpack should have valid detail array")

    # 8. Presets & M12 external modifier & M14 stock consume hook
    _check(EconomyIndustryUtils.apply_preset(_loc, EconomyIndustryConstants.PRESET_REST_RECOVER), "rest preset works")
    var _p_rest: Dictionary = EconomyIndustryUtils.get_daily_preview(_loc)
    _check(int(_p_rest["daily_upkeep"]) == 0 and float(_p_rest["happiness_delta"]) > 1.0, "rest preset has 0 upkeep & positive happiness")

    EconomyIndustryUtils.set_external_modifier(_loc, "m12_harvest", 1.5, 2, "丰收")
    var _p_ext: Dictionary = EconomyIndustryUtils.get_daily_preview(_loc)
    _check(is_equal_approx(float(_p_ext["ext_mult"]), 1.5), "M12 external modifier should apply")

    # Put 3 iron ore in yard and consume 2 via M14 hook
    EconomyIndustryUtils.get_fief_state(_loc)["yard"]["commodity_0001"] = 3
    var _taken: int = EconomyIndustryUtils.consume_fief_stock(_loc, "commodity_0001", 2)
    _check(_taken == 2 and int(EconomyIndustryUtils.get_fief_state(_loc)["yard"].get("commodity_0001", 0)) == 1, "M14 consume_fief_stock should consume 2 leaving 1")

    # 9. UI instantiation smoke test
    var _ui: EconomyIndustryInterface = EconomyIndustryInterface.new()
    add_child(_ui)
    _ui.init(_loc)
    _check(_ui._title_label.text.find("产业") != -1, "UI title should render fief name")
    _ui._on_labor_delta(EconomyIndustryConstants.CHAIN_MINE, 1)
    _check(_ui._fx_layer.get_child_count() > 0, "Clicking + should spawn FloatingText visual feedback")


    # 10. Overhauled ModMineInterface & ModLumberMillInterface smoke & signal tests
    var _mine_ui: Control = Control.new()
    _mine_ui.set_script(load("res://gd/game/mwBuild/specialBuild/ModMineInterface.gd"))
    add_child(_mine_ui)
    _mine_ui.show_interface()
    var _mine_taken: Array = [0.0]
    _mine_ui.connect("take_ore_confirm_sign", func(r): _mine_taken[0] = r)
    _mine_ui.update_status({
        "warnings": ["积水偏高，开采降效"],
        "stats": [{"k": "深度", "v": "第2层", "c": "gold"}, {"k": "粮库", "v": "够8天", "c": "green"}],
        "bars": [{"label": "本层矿量", "value": 3200.0, "max": 5000.0, "text": "3200/5000"}, {"label": "积水", "value": 68.0, "max": 100.0, "text": "68/100", "bad_high": true}],
        "sliders": [{"label": "镇压值", "value": 12.0, "max": 15.0, "text": "12/15", "c": "yellow"}],
        "chips": [{"text": "地下作业·不受天气", "c": "dim"}],
        "ore_stock": {"iron": 42.5, "copper": 18.0, "silver": 3.2},
        "detail": "测试详情",
    })
    _mine_ui._on_quick_pct(50)
    _mine_ui._on_take_ore_pressed()
    _check(is_equal_approx(float(_mine_taken[0]), 0.5), "ModMineInterface quick 50% + take emits 0.5")

    var _lumb_ui: Control = Control.new()
    _lumb_ui.set_script(load("res://gd/game/mwBuild/specialBuild/ModLumberMillInterface.gd"))
    add_child(_lumb_ui)
    _lumb_ui.show_interface()
    var _wood_taken: Array = [0.0]
    _lumb_ui.connect("take_wood_confirm_sign", func(r): _wood_taken[0] = r)
    _lumb_ui.update_status({
        "warnings": [],
        "stats": [{"k": "工人", "v": "12人", "c": "white"}, {"k": "粮库", "v": "够11天", "c": "green"}],
        "bars": [{"label": "工具耐久", "value": 28.0, "max": 100.0, "text": "28/100"}, {"label": "士气", "value": 78.0, "max": 100.0, "text": "78/100"}],
        "sliders": [{"label": "防走失", "value": 92.0, "max": 100.0, "text": "92%"}],
        "chips": [{"text": "晴天作业+10%", "c": "green"}],
        "wood_stock": 85.4,
        "detail": "伐木详情",
    })
    _lumb_ui._on_quick_pct(75)
    _lumb_ui._on_take_wood_pressed()
    _check(is_equal_approx(float(_wood_taken[0]), 0.75), "ModLumberMillInterface quick 75% + take emits 0.75")

    print("[EconIndustryTest] PASS=%d FAIL=%d" % [_pass, _fail])
    get_tree().quit(0 if _fail == 0 else 1)
