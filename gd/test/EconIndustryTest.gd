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


func _pick_test_villages(_count: int = 2) -> Array:
    var _res: Array = []
    for _code in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(str(_code)) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _res.append(str(_code))
            if _res.size() >= _count:
                break
    return _res


func _install_warehouse(_location_code: String) -> void:
    var _city: Dictionary = WSLocationData.get_city_data(_location_code)
    if not _city.has("build_slot") or not (_city["build_slot"] is Array) or _city["build_slot"].is_empty():
        _city["build_slot"] = [{"code": "test_slot_wh"}]
    if not _city.has("build_info") or not (_city["build_info"] is Dictionary):
        _city["build_info"] = {}
    var _slot_code: String = str(_city["build_slot"][0]["code"])
    _city["build_info"][_slot_code] = {
        "build_code": LocationBuildConstants.BUILD_CODE_ENUM.WAREHOUSE_SMALL,
        "build_level": 1,
        "build_status": LocationBuildConstants.BUILD_STATUS_ENUM.FINISH,
    }


func _fill_warehouse_to_cap(_location_code: String, _filler_uid: String = "commodity_0003") -> void:
    var _wh_info: Dictionary = EconomyIndustryUtils.get_warehouse_info(_location_code)
    var _free: int = int(_wh_info["free"])
    if _free > 0:
        var _wh_list: Array = WSLocationData.get_location_warehouse_json(_location_code)
        GoodsUtils.add_goods(_wh_list, _filler_uid, _free)
        WSLocationData.save_warehouse_data(_location_code, _wh_list)


func _run() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    var _villages: Array = _pick_test_villages(2)
    var _loc: String = str(_villages[0])
    var _loc2: String = str(_villages[1]) if _villages.size() > 1 else ""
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

    # 旧存档可能只有部分产业字段。补齐缺失值，保留已有派工、库存和生产进度。
    var legacy := {"alloc": {"farm": 2}, "yard": {"commodity_0001": 3}, "accum": {"farm": 0.4}}
    EconomyIndustryUtils._get_root()["fiefs"][_loc] = legacy
    var restored := EconomyIndustryUtils.get_fief_state(_loc)
    _check(restored.get("produced_counter") is Dictionary, "旧档补齐副产计数")
    _check(restored.get("intensity") == EconomyIndustryConstants.INTENSITY_NORMAL, "旧档默认常规强度")
    _check(restored.alloc.farm == 2 and restored.yard.commodity_0001 == 3 and restored.accum.farm == 0.4, "保留派工、库存和生产进度")
    legacy.erase("accum")
    restored = EconomyIndustryUtils.get_fief_state(_loc)
    _check(restored.get("accum") is Dictionary, "旧档补齐生产进度")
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

    var _yard_before: Dictionary = _st["yard"]
    _st["yard"] = {"commodity_0013": EconomyIndustryConstants.OPEN_YARD_CAPACITY}
    var _full_preview: Dictionary = EconomyIndustryUtils.get_daily_preview(_loc)
    _check(float(_full_preview["happiness_delta"]) == 0.0 and int(_full_preview["daily_upkeep"]) == 0,
        "warehouse full preview should show no active push cost or happiness loss")
    var _full_money: int = WSData.get_player_money()
    var _full_happiness: float = float(_city["happiness_level"])
    var _accum_before: Dictionary = _st["accum"].duplicate()
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    _check(WSData.get_player_money() == _full_money
        and is_equal_approx(float(_city["happiness_level"]), _full_happiness)
        and _st["accum"] == _accum_before, "paused production should leave the wallet, happiness and progress intact")
    _st["yard"] = _yard_before

    # 7. Collect yard to player backpack (food items get valid detail)
    var _team := MWTeamPlayer.new()
    WSData.set_player_team_node(_team)
    var _col: Dictionary = EconomyIndustryUtils.collect_yard_to_player(_loc)
    _check(_team.team_info_dirty, "collecting from the yard should mark the player's weight for refresh")
    WSData.set_player_team_node(null)
    _team.free()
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

    # ------------------------------------------------------------------ v3 Tests

    # 9. Stage 1: Windfall multipliers, rotation, & one-click windfall shift
    EconomyIndustryUtils.set_external_modifier(_loc, "m12_harvest", 1.0, 0)
    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_RICH_VEIN, 4, 6)
    var _wf_rv: Dictionary = EconomyIndustryUtils.get_windfall(_loc)
    _check(bool(_wf_rv["active"]) and is_equal_approx(float(_wf_rv["output_mult"]), 1.45), "rich_vein windfall should grant +45% mult")
    var _shift_rv: Dictionary = EconomyIndustryUtils.apply_windfall_shift(_loc)
    _check(bool(_shift_rv["ok"]) and str(_shift_rv["target_chain"]) == EconomyIndustryConstants.CHAIN_MINE, "windfall shift should target mine")
    var _p_rv: Dictionary = EconomyIndustryUtils.get_daily_preview(_loc)
    _check(bool(_p_rv["chains"][EconomyIndustryConstants.CHAIN_MINE]["windfall_active"]), "mine card should show windfall_active")
    _check(int(_p_rv["chains"][EconomyIndustryConstants.CHAIN_MINE]["teams"]) >= 3 and not bool(_p_rv["food_shortage"]), "mine windfall shift should prioritize mine without food shortage")

    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_ANCIENT_FOREST, 4, 6)
    var _shift_af: Dictionary = EconomyIndustryUtils.apply_windfall_shift(_loc)
    _check(bool(_shift_af["ok"]) and str(_shift_af["target_chain"]) == EconomyIndustryConstants.CHAIN_WOOD, "ancient_forest shift should target wood")
    _check(is_equal_approx(float(EconomyIndustryUtils.get_daily_preview(_loc)["chains"][EconomyIndustryConstants.CHAIN_WOOD]["windfall_mult"]), 1.45), "ancient_forest mult should be 1.45")

    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_BUMPER_HARVEST, 4, 6)
    var _shift_bh: Dictionary = EconomyIndustryUtils.apply_windfall_shift(_loc)
    _check(bool(_shift_bh["ok"]) and int(EconomyIndustryUtils.get_fief_state(_loc)["alloc"][EconomyIndustryConstants.CHAIN_FARM]) == 6, "bumper_harvest shift should allocate all 6 teams to farm")
    _check(is_equal_approx(float(EconomyIndustryUtils.get_daily_preview(_loc)["chains"][EconomyIndustryConstants.CHAIN_FARM]["windfall_mult"]), 1.40), "bumper_harvest mult should be 1.40")

    # Windfall rotation over 7 days
    var _wf_before_id: String = str(EconomyIndustryUtils.get_windfall(_loc)["id"])
    for _d2 in range(7):
        WSData.system_counter += 1
        EconomyIndustryUtils.on_day_pass()
    var _wf_after: Dictionary = EconomyIndustryUtils.get_windfall(_loc)
    _check(bool(_wf_after["active"]) and str(_wf_after["id"]) != _wf_before_id, "windfall should rotate to a new windfall within 5-7 days")

    # 10. Stage 1: Quick sell at 80% normal vs 95% caravan_rush + real money & ledger
    _install_warehouse(_loc)
    _check(bool(EconomyIndustryUtils.get_warehouse_info(_loc)["has_warehouse"]), "test warehouse should be installed")
    var _wh_list: Array = WSLocationData.get_location_warehouse_json(_loc)
    GoodsUtils.add_goods(_wh_list, "commodity_0001", 10)
    WSLocationData.save_warehouse_data(_loc, _wh_list)

    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_RICH_VEIN, 4, 6)
    var _m_qs1: int = WSData.get_player_money()
    var _inc_qs1: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    var _qs_norm: Dictionary = EconomyIndustryUtils.quick_sell_warehouse_goods(_loc, "commodity_0001", 5)
    _check(bool(_qs_norm["ok"]) and int(_qs_norm["sold"]) == 5 and is_equal_approx(float(_qs_norm["ratio"]), 0.80), "normal quick sell should use 80% ratio")
    _check(WSData.get_player_money() == _m_qs1 + int(_qs_norm["net"]), "quick sell should credit real WSData money")
    _check(int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) == _inc_qs1 + int(_qs_norm["net"]), "quick sell should record real EconomyUtils income")

    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_CARAVAN_RUSH, 4, 6)
    var _shift_cr: Dictionary = EconomyIndustryUtils.apply_windfall_shift(_loc)
    _check(not bool(_shift_cr["ok"]), "caravan_rush should not shift production labor")
    var _qs_rush: Dictionary = EconomyIndustryUtils.quick_sell_warehouse_goods(_loc, "commodity_0001", 5)
    _check(bool(_qs_rush["ok"]) and is_equal_approx(float(_qs_rush["ratio"]), 0.95), "caravan_rush quick sell should use 95% ratio")
    _check(int(_qs_rush["net"]) > int(_qs_norm["net"]), "caravan_rush 95% payout should exceed 80% normal payout")

    # 11. Stage 2: Steward unlock, 50/day real wage, 3 policies, overflow 65% sell, & insufficient funds pause
    EconomyIndustryUtils.get_fief_state(_loc)["alloc"] = {
        EconomyIndustryConstants.CHAIN_FARM: 2,
        EconomyIndustryConstants.CHAIN_WOOD: 0,
        EconomyIndustryConstants.CHAIN_MINE: 0,
    }
    EconomyOrderUtils.get_license()["tier"] = 0
    _check(not bool(EconomyIndustryUtils.check_steward_unlock(_loc)["unlocked"]), "steward should be locked with only 1 active chain and no caravan license")
    EconomyOrderUtils.get_license()["tier"] = EconomyOrderConstants.LICENSE_CARAVAN
    _check(bool(EconomyIndustryUtils.check_steward_unlock(_loc)["unlocked"]), "steward should unlock with warehouse + caravan master license")
    EconomyOrderUtils.get_license()["tier"] = 0
    EconomyIndustryUtils.adjust_labor(_loc, EconomyIndustryConstants.CHAIN_WOOD, 1)
    _check(bool(EconomyIndustryUtils.check_steward_unlock(_loc)["unlocked"]), "steward should unlock with warehouse + >=2 active chains")

    var _set_st: Dictionary = EconomyIndustryUtils.set_delegation_mode(_loc, EconomyIndustryConstants.MODE_STEWARD)
    _check(bool(_set_st["ok"]), "switching to steward mode should succeed")
    EconomyIndustryUtils.set_intensity(_loc, EconomyIndustryConstants.INTENSITY_PUSH)
    EconomyIndustryUtils.set_steward_policy(_loc, EconomyIndustryConstants.POLICY_STEADY)
    _check(str(EconomyIndustryUtils.get_fief_state(_loc)["intensity"]) == EconomyIndustryConstants.INTENSITY_NORMAL, "steady policy should lock intensity to normal")

    # Windfall policy: shifts to windfall chain but never turns on push intensity
    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_RICH_VEIN, 4, 6)
    _city["happiness_level"] = 800.0
    EconomyIndustryUtils.set_steward_policy(_loc, EconomyIndustryConstants.POLICY_WINDFALL)
    _check(int(EconomyIndustryUtils.get_fief_state(_loc)["alloc"][EconomyIndustryConstants.CHAIN_MINE]) >= 3, "windfall policy should auto-shift to mine")
    _check(str(EconomyIndustryUtils.get_fief_state(_loc)["intensity"]) != EconomyIndustryConstants.INTENSITY_PUSH, "windfall policy must NOT auto-enable push intensity")

    # Stockpile policy: full warehouse -> non-food overflow auto-sells at 65%, food stays in yard (not auto-sold)
    EconomyIndustryUtils.set_steward_policy(_loc, EconomyIndustryConstants.POLICY_STOCKPILE)
    EconomyIndustryUtils.get_fief_state(_loc)["yard"] = {}
    EconomyIndustryUtils.get_fief_state(_loc)["accum"] = {
        EconomyIndustryConstants.CHAIN_FARM: 0.99,
        EconomyIndustryConstants.CHAIN_WOOD: 0.99,
        EconomyIndustryConstants.CHAIN_MINE: 0.99,
    }
    _fill_warehouse_to_cap(_loc)
    WSData.player_data.money = 1000
    var _wage_spend_before: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_WAGE_FACILITY, 0))
    var _inc_before_ov: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    _check(int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_WAGE_FACILITY, 0)) == _wage_spend_before + 50, "steward should deduct 50/day to CATEGORY_WAGE_FACILITY")
    _check(int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) > _inc_before_ov, "steward stockpile should auto-sell non-food overflow")
    _check(int(EconomyIndustryUtils.get_fief_state(_loc)["yard"].get("food_0001", 0)) > 0, "steward stockpile should retain food in yard instead of auto-selling")

    # Insufficient funds pauses steward without going negative
    WSData.player_data.money = 10
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    var _del_paused: Dictionary = EconomyIndustryUtils.get_delegation_info(_loc)
    _check(bool(_del_paused["paused"]) and str(_del_paused["paused_reason"]) != "", "steward should auto-pause when money < 50")
    _check(WSData.get_player_money() >= 0, "money must never go negative when steward wage cannot be paid")

    WSData.player_data.money = 1000
    var _before_resume: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_WAGE_FACILITY, 0))
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    EconomyIndustryUtils.on_day_pass()
    _check(not bool(EconomyIndustryUtils.get_delegation_info(_loc)["paused"])
        and int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_WAGE_FACILITY, 0)) == _before_resume + 50,
        "a funded steward should resume automatically and bill once on the new day")

    # 12. Stage 3: Full auto unlock (20 steward days OR >=2 player fiefs), 100/day, 15% commission, happiness guardrails, override
    WSData.player_data.money = 5000
    _check(not bool(EconomyIndustryUtils.check_full_auto_unlock(_loc)["unlocked"]), "full auto should be locked before 20 steward days and with only 1 fief")
    if _loc2 != "":
        var _city2: Dictionary = WSLocationData.get_city_data(_loc2)
        _city2["owner_uid"] = SoldierUtils.get_player_hero_uid()
        _check(EconomyIndustryUtils.get_player_fief_count() >= 2, "should count >= 2 player fiefs")
        _check(bool(EconomyIndustryUtils.check_full_auto_unlock(_loc)["unlocked"]), "full auto should unlock with warehouse + >=2 player fiefs")
        _city2["owner_uid"] = ""
    EconomyIndustryUtils.get_fief_state(_loc)["delegation"]["steward_days"] = 20
    _check(bool(EconomyIndustryUtils.check_full_auto_unlock(_loc)["unlocked"]), "full auto should unlock with warehouse + 20 steward days")

    # Happiness guardrail: > 650 + windfall => push; < 420 => rest
    _city["happiness_level"] = 720.0
    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_RICH_VEIN, 4, 6)
    var _set_fa: Dictionary = EconomyIndustryUtils.set_delegation_mode(_loc, EconomyIndustryConstants.MODE_FULL_AUTO)
    _check(bool(_set_fa["ok"]), "switching to full auto should succeed")
    _check(str(EconomyIndustryUtils.get_fief_state(_loc)["intensity"]) == EconomyIndustryConstants.INTENSITY_PUSH, "full auto should enable push when happiness > 650 and windfall active")

    _city["happiness_level"] = 380.0
    WSData.system_counter += 1
    var _fa_wage_before: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_WAGE_FACILITY, 0))
    EconomyIndustryUtils.on_day_pass()
    _check(int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_WAGE_FACILITY, 0)) == _fa_wage_before + 100, "full auto should deduct 100/day to CATEGORY_WAGE_FACILITY")
    _check(str(EconomyIndustryUtils.get_fief_state(_loc)["intensity"]) == EconomyIndustryConstants.INTENSITY_REST, "full auto should switch to rest when happiness < 420")

    # 15% commission vs M15 commission_exempt
    var _ov_comm: Dictionary = EconomyIndustryUtils._sell_overflow_units(_loc, "commodity_0001", 10, EconomyIndustryConstants.FULL_AUTO_COMMISSION_RATE)
    _check(int(_ov_comm["commission"]) > 0 and int(_ov_comm["net"]) == int(_ov_comm["gross"]) - int(_ov_comm["commission"]), "full auto overflow sell should deduct 15% commission")
    var _ov_exempt: Dictionary = EconomyIndustryUtils._sell_overflow_units(_loc, "commodity_0001", 10, 0.0)
    _check(int(_ov_exempt["commission"]) == 0 and int(_ov_exempt["net"]) == int(_ov_exempt["gross"]), "M15 commission_exempt should waive commission")

    # Override back to manual
    var _ovr: Dictionary = EconomyIndustryUtils.override_to_manual(_loc)
    _check(bool(_ovr["ok"]) and str(EconomyIndustryUtils.get_delegation_info(_loc)["mode"]) == EconomyIndustryConstants.MODE_MANUAL, "override_to_manual should restore manual mode")

    # 13. UI instantiation & v3 interaction smoke test
    EconomyIndustryUtils.set_windfall(_loc, EconomyIndustryConstants.WINDFALL_RICH_VEIN, 4, 6)
    var _ui: EconomyIndustryInterface = EconomyIndustryInterface.new()
    add_child(_ui)
    _ui.init(_loc)
    _check(_ui._title_label.text.find("产业") != -1, "UI title should render fief name")
    _check(_ui._windfall_title_lbl.text.find("富矿脉") != -1, "UI windfall banner should show active windfall name")
    _check((_ui._chain_widgets[EconomyIndustryConstants.CHAIN_MINE]["wf_badge"] as Label).visible, "UI windfall chain card should show windfall badge")
    _ui._on_windfall_shift_pressed()
    _ui._on_mode_pressed(EconomyIndustryConstants.MODE_STEWARD)
    _check(_ui._steward_policy_row.visible, "UI should show 3 policy buttons in steward mode")
    _ui._on_policy_pressed(EconomyIndustryConstants.POLICY_WINDFALL)
    _ui._on_mode_pressed(EconomyIndustryConstants.MODE_FULL_AUTO)
    _check(_ui._full_auto_bar.visible, "UI should show full auto status bar")
    _ui._on_override_pressed()
    _check(_ui._manual_ctrl_row.visible, "UI override button should return to manual controls")
    _ui._on_labor_delta(EconomyIndustryConstants.CHAIN_MINE, -1)
    _ui._on_labor_delta(EconomyIndustryConstants.CHAIN_MINE, 1)
    _check(_ui._fx_layer.get_child_count() > 0, "Clicking + should spawn FloatingText visual feedback")

    # 14. Overhauled ModMineInterface & ModLumberMillInterface smoke & signal tests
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
