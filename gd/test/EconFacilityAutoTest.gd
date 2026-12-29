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


func _reset_world(_money: int = 100000, _day: int = 10) -> void:
    WSData.clear_data()
    WSData.player_data.money = _money
    WSData.system_counter = _day
    EconomyUtils.get_economy_data()
    EconomyFacilityAutoUtils.reset_state()


func _run() -> void:
    # =========================================================================
    # 1. 现场风口效果与自然轮换（矿场 3 种 + 伐木场 3 种）
    # =========================================================================
    _reset_world(50000, 10)

    # 矿场：富银裂隙
    _check(EconomyFacilityAutoUtils.force_window("mine", "silver_fissure", 4), "force mine silver_fissure")
    var _r_sf: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {"owned": true, "capacity": 80, "workers_count": 10}, 10)
    _check(is_equal_approx(float(_r_sf["output_mult"]), 1.25), "silver_fissure output_mult should be 1.25")
    _check(is_equal_approx(float(_r_sf["silver_mult"]), 2.0), "silver_fissure silver_mult should be 2.0")

    # 矿场：干燥岩层
    _check(EconomyFacilityAutoUtils.force_window("mine", "dry_strata", 4), "force mine dry_strata")
    var _r_ds: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {"owned": true, "capacity": 80, "workers_count": 10}, 11)
    _check(is_equal_approx(float(_r_ds["output_mult"]), 1.30), "dry_strata output_mult should be 1.30")
    _check(is_equal_approx(float(_r_ds["water_delta_mult"]), 0.0), "dry_strata water_delta_mult should be 0.0")

    # 矿场：商队急收矿石
    _check(EconomyFacilityAutoUtils.force_window("mine", "ore_rush", 4), "force mine ore_rush")
    _check(is_equal_approx(EconomyFacilityAutoUtils.get_quick_sell_rate("mine"), 0.90), "ore_rush quick_sell_rate should be 0.90")

    # 伐木场：连日晴好
    _check(EconomyFacilityAutoUtils.force_window("lumber", "sunny_window", 4), "force lumber sunny_window")
    var _r_sw: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("lumber", {"owned": true, "capacity": 80, "workers_count": 10}, 10)
    _check(is_equal_approx(float(_r_sw["output_mult"]), 1.40), "sunny_window output_mult should be 1.40")
    _check(is_equal_approx(float(_r_sw["tool_wear_mult"]), 0.50), "sunny_window tool_wear_mult should be 0.50")

    # 伐木场：发现老林带
    _check(EconomyFacilityAutoUtils.force_window("lumber", "ancient_grove", 4), "force lumber ancient_grove")
    var _r_ag: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("lumber", {"owned": true, "capacity": 80, "workers_count": 10}, 11)
    _check(is_equal_approx(float(_r_ag["output_mult"]), 1.45), "ancient_grove output_mult should be 1.45")
    _check(is_equal_approx(float(_r_ag["forest_drain_mult"]), 0.50), "ancient_grove forest_drain_mult should be 0.50")

    # 伐木场：商队急收原木
    _check(EconomyFacilityAutoUtils.force_window("lumber", "timber_rush", 4), "force lumber timber_rush")
    _check(is_equal_approx(EconomyFacilityAutoUtils.get_quick_sell_rate("lumber"), 0.90), "timber_rush quick_sell_rate should be 0.90")

    # 自然轮换 20 天：必然触发至少 2 个不同风口
    _reset_world(50000, 1)
    var _seen_windows: Dictionary = {}
    for _d in range(1, 22):
        var _t: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {"owned": false, "capacity": 30, "workers_count": 5}, _d)
        if str(_t["window_id"]) != "":
            _seen_windows[str(_t["window_id"])] = true
    _check(_seen_windows.size() >= 2, "mine windfall should rotate across at least 2 windows in 21 days, got %d" % _seen_windows.size())

    # =========================================================================
    # 2. 趁势赶工（120 德里 / 3 天 / 风口+50% / 非风口+30% / 损耗 1.35x / 记账）
    # =========================================================================
    _reset_world(500, 20)
    EconomyFacilityAutoUtils.force_window("mine", "", 0)
    var _m0: int = WSData.get_player_money()
    var _sp1: Dictionary = EconomyFacilityAutoUtils.trigger_sprint("mine")
    _check(bool(_sp1["ok"]), "trigger_sprint should succeed with 500 money")
    _check(WSData.get_player_money() == _m0 - 120, "sprint should deduct 120 money")
    _check(int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_SPEND, 0)) == 120, "sprint should record 120 spend in ledger")

    # 重复赶工被拦截
    var _sp_dup: Dictionary = EconomyFacilityAutoUtils.trigger_sprint("mine")
    _check(not bool(_sp_dup["ok"]) and str(_sp_dup["reason"]) == "already_sprinting", "duplicate sprint should be rejected")

    # 非风口赶工倍率 1.30x + 工具损耗 1.35x
    var _r_sp_norm: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {"workers_count": 5}, 20)
    _check(bool(_r_sp_norm["sprint_active"]), "sprint should be active on day 1")
    _check(is_equal_approx(float(_r_sp_norm["output_mult"]), 1.30), "non-window sprint output_mult should be 1.30, got %.3f" % float(_r_sp_norm["output_mult"]))
    _check(is_equal_approx(float(_r_sp_norm["tool_wear_mult"]), 1.35), "sprint tool_wear_mult should be 1.35")
    _check(int(_r_sp_norm["sprint_days_left"]) == 2, "sprint_days_left should drop to 2 after day 1")

    # 风口期内赶工倍率叠加：silver_fissure(1.25) * sprint(1.50) = 1.875
    EconomyFacilityAutoUtils.force_window("mine", "silver_fissure", 5)
    var _r_sp_win: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {"workers_count": 5}, 21)
    _check(is_equal_approx(float(_r_sp_win["output_mult"]), 1.25 * 1.50), "in-window sprint output_mult should be 1.875, got %.3f" % float(_r_sp_win["output_mult"]))

    # 资金不足时赶工失败
    _reset_world(80, 25)
    var _sp_poor: Dictionary = EconomyFacilityAutoUtils.trigger_sprint("lumber")
    _check(not bool(_sp_poor["ok"]) and str(_sp_poor["reason"]) == "insufficient_funds", "sprint should fail when money < 120")

    # =========================================================================
    # 3. 商队快售（常规 80% / 急收风口 90% / 记账 / 小数库存保留）
    # =========================================================================
    _reset_world(1000, 30)
    EconomyFacilityAutoUtils.force_window("mine", "", 0)
    var _ore_stock: Dictionary = {"iron": 10.6, "copper": 4.2, "silver": 1.5}
    # 基准价值 = 10*150 + 4*300 + 1*1500 = 1500 + 1200 + 1500 = 4200; 80% = 3360
    var _q_est: Dictionary = EconomyFacilityAutoUtils.calc_quick_sell_value("mine", _ore_stock, 1.0)
    _check(int(_q_est["gross_value"]) == 4200 and int(_q_est["payout"]) == 3360, "mine 80%% quick sell estimate should be 3360, got %d" % int(_q_est["payout"]))

    # 切换到急收矿石风口 -> 90% = 3780
    EconomyFacilityAutoUtils.force_window("mine", "ore_rush", 4)
    var _q_res: Dictionary = EconomyFacilityAutoUtils.execute_quick_sell("mine", _ore_stock, 1.0)
    _check(bool(_q_res["ok"]) and int(_q_res["net_payout"]) == 3780, "mine ore_rush 90%% quick sell should pay 3780, got %d" % int(_q_res["net_payout"]))
    _check(WSData.get_player_money() == 1000 + 3780, "quick sell should add money to WSData")
    _check(int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_STALL, 0)) == 3780, "quick sell should record stall income in ledger")
    _check(is_equal_approx(float(_ore_stock["iron"]), 0.6), "fractional iron remainder 0.6 should be preserved")

    # 伐木场快售：80.5 木 = 2 稀木(450) + 78 普木(150) = 900 + 11700 = 12600; 80% = 10080
    EconomyFacilityAutoUtils.force_window("lumber", "", 0)
    var _w_res: Dictionary = EconomyFacilityAutoUtils.execute_quick_sell("lumber", 80.5, 1.0)
    _check(bool(_w_res["ok"]) and int(_w_res["net_payout"]) == 10080, "lumber 80%% quick sell should pay 10080, got %d" % int(_w_res["net_payout"]))
    _check(is_equal_approx(float(_w_res["remaining_stock"]), 0.5), "fractional wood remainder 0.5 should be preserved")

    # =========================================================================
    # 4. 阶段 1：手动 + 防停产自动补给（115% 急购价）
    # =========================================================================
    _reset_world(200000, 40)
    EconomyFacilityAutoUtils.set_reserve_auto_repair("mine", true)
    var _m_before_rep: int = WSData.get_player_money()
    var _r_resv: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {
        "owned": false,
        "capacity": 30,
        "workers_count": 10,
        "tool_durability": 15.0,   # <20 -> 50*10*1.15 = 575
        "water_level": 76.0,       # >=75 -> 76*2*150*1.15 = 26220
        "timber_support": 15.0,    # <20 -> ceil(85/5)=17 wood -> 17*150*1.15 = 2933
        "depth": 2,
        "vein_stock": 3000.0,
    }, 40)
    _check(_r_resv["actions"].has("repair_tools"), "reserve should auto-repair tools when <20")
    _check(_r_resv["actions"].has("drain_water"), "reserve should auto-drain water when >=75")
    _check(_r_resv["actions"].has("refill_timber"), "reserve should auto-refill timber when <20")
    _check(int(_r_resv["repair_cost"]) == 575 + 26220 + 2933, "reserve 115%% total repair cost should be 29728, got %d" % int(_r_resv["repair_cost"]))
    _check(WSData.get_player_money() == _m_before_rep - int(_r_resv["repair_cost"]), "reserve repair should deduct real money")
    _check(is_equal_approx(float(_r_resv["patches"]["tool_durability"]), 100.0), "reserve patch sets tool=100")
    _check(is_equal_approx(float(_r_resv["patches"]["water_level"]), 0.0), "reserve patch sets water=0")
    _check(is_equal_approx(float(_r_resv["patches"]["timber_support"]), 100.0), "reserve patch sets timber=100")

    # =========================================================================
    # 5. 阶段 2：工头代管（owned && capacity >= 80, 20/日, 105%维护, 70%清仓, 风口/枯竭留拍板）
    # =========================================================================
    _reset_world(200000, 50)
    var _chk_fail1: Dictionary = EconomyFacilityAutoUtils.set_mode("mine", "foreman", false, 80)
    _check(not bool(_chk_fail1["ok"]), "foreman should require owned == true")
    var _chk_fail2: Dictionary = EconomyFacilityAutoUtils.set_mode("mine", "foreman", true, 30)
    _check(not bool(_chk_fail2["ok"]), "foreman should require capacity >= 80")
    var _chk_ok: Dictionary = EconomyFacilityAutoUtils.set_mode("mine", "foreman", true, 80)
    _check(bool(_chk_ok["ok"]), "foreman should unlock at owned=true, capacity=80")

    EconomyFacilityAutoUtils.force_window("mine", "silver_fissure", 5)
    var _r_fm: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {
        "owned": true,
        "capacity": 80,
        "workers_count": 10,
        "tool_durability": 35.0,   # <40 -> 50*10*1.05 = 525
        "water_level": 20.0,
        "timber_support": 80.0,
        "depth": 1,
        "vein_stock": 2000.0,
        "ore_stock": {"iron": 60.0, "copper": 0.0, "silver": 0.0}, # 60*150*0.70 = 6300
    }, 50)
    _check(int(_r_fm["wage_paid"]) == 20, "foreman daily wage should be 20")
    _check(int(_r_fm["foreman_days"]) == 1, "foreman_days should increment to 1")
    _check(int(_r_fm["repair_cost"]) == 525, "foreman 105%% tool repair should cost 525, got %d" % int(_r_fm["repair_cost"]))
    _check(int(_r_fm["auto_sold_income"]) == 6300 and int(_r_fm["auto_sold_commission"]) == 0, "foreman auto-sell 70% should yield 6300 with 0 commission")
    _check(str(_r_fm["pending_decision"]) == "window_active", "foreman should flag window_active for player decision")
    _check(int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_WAGE_FACILITY, 0)) == 20, "foreman wage should write to CATEGORY_WAGE_FACILITY")

    # 矿脉耗尽时优先留 vein_depleted 标志
    var _r_vein: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {
        "owned": true, "capacity": 80, "workers_count": 10, "vein_stock": 0.0,
    }, 51)
    _check(str(_r_vein["pending_decision"]) == "vein_depleted", "foreman should flag vein_depleted when vein_stock <= 0")

    # =========================================================================
    # 6. 阶段 3：全权托管（owned && capacity >= 150 && foreman_days >= 15, 35/日, 10%抽成, 自动赶工）
    # =========================================================================
    var _full_locked: Dictionary = EconomyFacilityAutoUtils.set_mode("mine", "full", true, 150)
    _check(not bool(_full_locked["ok"]), "full auto should stay locked before 15 foreman_days")

    # 再跑 13 天工头凑满 15 天
    for _fd in range(52, 65):
        EconomyFacilityAutoUtils.tick_facility_day("mine", {"owned": true, "capacity": 150, "workers_count": 10, "vein_stock": 4000.0}, _fd)
    _check(int(EconomyFacilityAutoUtils.get_facility_state("mine")["foreman_days"]) == 15, "foreman_days should reach 15")

    var _full_ok: Dictionary = EconomyFacilityAutoUtils.set_mode("mine", "full", true, 150)
    _check(bool(_full_ok["ok"]), "full auto should unlock at owned=true, capacity=150, foreman_days>=15")

    EconomyFacilityAutoUtils.force_window("mine", "dry_strata", 5)
    var _r_full: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {
        "owned": true,
        "capacity": 150,
        "workers_count": 10,
        "tool_durability": 80.0,
        "morale": 70.0,
        "food_depleted": false,
        "water_level": 10.0,
        "timber_support": 90.0,
        "depth": 2,
        "vein_stock": 3000.0,
        "ore_stock": {"iron": 60.0, "copper": 0.0, "silver": 0.0}, # gross 70% = 6300, 10% comm = 630, net = 5670
    }, 65)
    _check(int(_r_full["wage_paid"]) == 35, "full auto daily wage should be 35")
    _check(bool(_r_full["auto_sprint_triggered"]) and bool(_r_full["sprint_active"]), "full auto should auto-trigger sprint in healthy window")
    _check(int(_r_full["auto_sold_commission"]) == 630 and int(_r_full["auto_sold_income"]) == 5670, "full auto should take 10%% commission (630) and net 5670, got comm=%d net=%d" % [int(_r_full["auto_sold_commission"]), int(_r_full["auto_sold_income"])])

    # 一键接管切回手动
    var _takeover: Dictionary = EconomyFacilityAutoUtils.set_mode("mine", "manual", true, 150)
    _check(bool(_takeover["ok"]) and str(EconomyFacilityAutoUtils.get_facility_state("mine")["mode"]) == "manual", "one-click switch back to manual should succeed")

    # =========================================================================
    # 7. 存读档往返验证
    # =========================================================================
    var _saved: Dictionary = EconomyFacilityAutoUtils.get_save_data()
    EconomyFacilityAutoUtils.reset_state()
    _check(int(EconomyFacilityAutoUtils.get_facility_state("mine")["foreman_days"]) == 0, "reset_state should zero foreman_days")
    EconomyFacilityAutoUtils.load_save_data(_saved)
    _check(int(EconomyFacilityAutoUtils.get_facility_state("mine")["foreman_days"]) == 15, "load_save_data should restore foreman_days=15")
    _check(str(EconomyFacilityAutoUtils.get_facility_state("mine")["window_id"]) == "dry_strata", "load_save_data should restore window_id")

    # =========================================================================
    # 8. 界面升级与旧调用兼容测试（ModMineInterface & ModLumberMillInterface）
    # =========================================================================
    var _mine_ui: Control = Control.new()
    _mine_ui.set_script(load("res://gd/game/mwBuild/specialBuild/ModMineInterface.gd"))
    add_child(_mine_ui)
    _mine_ui.show_interface()

    # 校验矿场全部 9+4=13 条信号存在
    for _sig_name in [
        "close_page_sign", "manage_workers_sign", "manage_food_sign",
        "take_ore_confirm_sign", "supply_tools_sign", "deepen_mine_sign",
        "drain_water_sign", "supply_timber_sign", "talk_manager_sign",
        "sprint_requested", "quick_sell_requested", "auto_mode_changed", "reserve_toggle_requested"
    ]:
        _check(_mine_ui.has_signal(_sig_name), "ModMineInterface missing signal: " + _sig_name)

    # 旧格式 update_status 不传 auto_state 不崩溃且自动补全
    _mine_ui.update_status({
        "warnings": [],
        "stats": [{"k": "深度", "v": "第2层", "c": "gold"}],
        "bars": [{"label": "本层矿量", "value": 3000.0, "max": 5000.0, "text": "3000/5000"}],
        "sliders": [],
        "chips": [],
        "ore_stock": {"iron": 20.0, "copper": 5.0, "silver": 1.0},
        "owned": true,
        "capacity": 150,
    })
    _check(_mine_ui._windfall_title_lbl.text.find("干燥岩层") != -1, "Mine UI should auto-hydrate active window name from EconomyFacilityAutoUtils")

    var _evts: Dictionary = {"sprint": 0, "qs": 0, "mode": "", "reserve": false}
    _mine_ui.connect("sprint_requested", func(): _evts["sprint"] += 1)
    _mine_ui.connect("quick_sell_requested", func(): _evts["qs"] += 1)
    _mine_ui.connect("auto_mode_changed", func(m): _evts["mode"] = m)
    _mine_ui.connect("reserve_toggle_requested", func(e): _evts["reserve"] = e)
    _mine_ui._on_sprint_pressed()
    _mine_ui._on_quick_sell_pressed()
    _mine_ui._on_mode_btn_pressed("foreman")
    _mine_ui._on_reserve_toggle_pressed()
    _check(_evts["sprint"] == 1 and _evts["qs"] == 1 and _evts["mode"] == "foreman" and _evts["reserve"] == true, "Mine UI 4 new signals should fire cleanly")

    # 伐木场界面校验全部 6+4=10 条信号 + update_data 别名
    var _lumb_ui: Control = Control.new()
    _lumb_ui.set_script(load("res://gd/game/mwBuild/specialBuild/ModLumberMillInterface.gd"))
    add_child(_lumb_ui)
    _lumb_ui.show_interface()

    for _sig_name2 in [
        "close_page_sign", "manage_workers_sign", "manage_food_sign",
        "take_wood_confirm_sign", "supply_tools_sign", "talk_manager_sign",
        "sprint_requested", "quick_sell_requested", "auto_mode_changed", "reserve_toggle_requested"
    ]:
        _check(_lumb_ui.has_signal(_sig_name2), "ModLumberMillInterface missing signal: " + _sig_name2)

    EconomyFacilityAutoUtils.force_window("lumber", "ancient_grove", 4)
    _lumb_ui.update_data({
        "warnings": [],
        "stats": [{"k": "工人", "v": "15人", "c": "white"}],
        "bars": [{"label": "林木蓄积", "value": 6000.0, "max": 7000.0, "text": "6000/7000"}],
        "sliders": [],
        "chips": [],
        "wood_stock": 80.0,
        "owned": true,
        "capacity": 80,
    })
    _check(_lumb_ui._windfall_title_lbl.text.find("发现老林带") != -1, "Lumber UI should render active window name via update_data")
    var _l_evts: Dictionary = {"sprint": 0, "qs": 0, "mode": "", "reserve": false}
    _lumb_ui.connect("sprint_requested", func(): _l_evts["sprint"] += 1)
    _lumb_ui.connect("quick_sell_requested", func(): _l_evts["qs"] += 1)
    _lumb_ui.connect("auto_mode_changed", func(m): _l_evts["mode"] = m)
    _lumb_ui.connect("reserve_toggle_requested", func(e): _l_evts["reserve"] = e)
    _lumb_ui._on_sprint_pressed()
    _lumb_ui._on_quick_sell_pressed()
    _lumb_ui._on_mode_btn_pressed("foreman")
    _lumb_ui._on_reserve_toggle_pressed()
    _check(_l_evts["sprint"] == 1 and _l_evts["qs"] == 1 and _l_evts["mode"] == "foreman" and _l_evts["reserve"] == true, "Lumber UI 4 new signals should fire cleanly")

    _test_flood_forecast()
    _test_same_day_reload()
    _test_partial_quick_sell()
    _reset_world(100000, 200)
    EconomyFacilityAutoUtils.set_mode("lumber", "foreman", true, 80)
    EconomyFacilityAutoUtils.force_window("lumber", "timber_rush", 5)
    var _rush := EconomyFacilityAutoUtils.tick_facility_day("lumber", {
        "owned": true, "capacity": 80, "workers_count": 10, "wood_stock": 80.5,
        "tool_durability": 100.0, "morale": 80.0,
    }, 200)
    _check(_rush.auto_sold_income == 10080 and _rush.patches.wood_stock == 0.5, "rush auto earns 80% and preserves fractions")
    _check(_rush.auto_sold_income < EconomyFacilityAutoUtils.calc_quick_sell_value("lumber", 80.5).payout, "manual beats auto during rush")
    EconomyFacilityAutoUtils.force_window("mine", "dry_strata", 1)
    var _last := EconomyFacilityAutoUtils.tick_facility_day("mine", {"depth": 3}, 200)
    var _next := EconomyFacilityAutoUtils.tick_facility_day("mine", {"depth": 3}, 201)
    _check(is_zero_approx(_last.water_increase) and is_equal_approx(_last.output_mult, 1.30), "honor last dry day")
    _check(is_equal_approx(_next.water_increase, 9.0) and is_equal_approx(_next.output_mult, 1.0), "dry effect expires exactly once")
    print("EconFacilityAutoTest DONE: pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(0 if _fail == 0 else 1)


func _test_flood_forecast() -> void:
    var _mine: Dictionary = {"owned": true, "capacity": 150, "workers_count": 10, "water_level": 72.0, "depth": 3}
    for _case: Dictionary in [
        {"window": "silver_fissure", "reserve": true, "cash": 100000, "drain": true},
        {"window": "dry_strata", "reserve": true, "cash": 100000, "drain": false},
        {"window": "silver_fissure", "reserve": false, "cash": 100000, "drain": false},
        {"window": "silver_fissure", "reserve": true, "cash": 0, "drain": false},
    ]:
        _reset_world(int(_case["cash"]), 80)
        EconomyFacilityAutoUtils.force_window("mine", str(_case["window"]), 4)
        EconomyFacilityAutoUtils.set_reserve_auto_repair("mine", bool(_case["reserve"]))
        var _result: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", _mine, 80)
        var _expected_bill: int = 37260 if bool(_case["drain"]) else 0
        _check(_result["patches"].has("water_level") == bool(_case["drain"])
            and WSData.get_player_money() == int(_case["cash"]) - _expected_bill,
            "mine should only bill for feasible auto-drain, case %s" % str(_case))


func _test_same_day_reload() -> void:
    _reset_world(200000, 81)
    EconomyFacilityAutoUtils.set_mode("mine", "foreman", true, 150)
    var _mine: Dictionary = {"owned": true, "capacity": 150, "workers_count": 10, "ore_stock": {"iron": 65.0}}
    var _first: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", _mine, 81)
    var _cash_after: int = WSData.get_player_money()
    var _saved: Dictionary = EconomyFacilityAutoUtils.get_save_data()
    EconomyFacilityAutoUtils.load_save_data(_saved)
    var _repeat: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", _mine, 81)
    _check(bool(_first["processed"]) and int(_first["wage_paid"]) == 20 and int(_first["auto_sold_units"]) == 65
        and not bool(_repeat["processed"]) and _repeat["patches"].is_empty()
        and WSData.get_player_money() == _cash_after
        and EconomyFacilityAutoUtils.get_save_data() == _saved,
        "same-day reload must repeat neither foreman wages, quick sell nor windfall progress")


func _test_partial_quick_sell() -> void:
    _reset_world(1000, 90)
    var state := EconomyMarketBgUtils.reset_state(90)
    for row in state.actors.values():
        row.cash = 50
    var payer: Dictionary = state.actors[EconomyMarketBgConstants.ACTOR_LIGHT_VILLAGE]
    var ore := {"iron":1.5, "copper":1.0, "silver":1.0}
    payer.cash = 169
    var result := EconomyFacilityAutoUtils.execute_quick_sell("mine", ore, 1.0, 0.8)
    _check(not result.ok and result.reason == "market_low_cash" and WSData.get_player_money() == 1000 and payer.cash == 169 and ore.iron == 1.5, "差一德里不能空付矿款")
    payer.cash = 170
    result = EconomyFacilityAutoUtils.execute_quick_sell("mine", ore, 1.0, 0.8)
    _check(result.ok and result.market_cash_capped and result.units == 1 and result.detail.iron == 1 and result.detail.silver == 0 and result.net_payout == 120 and payer.cash == 50 and ore.iron == 0.5 and ore.copper == 1.0 and ore.silver == 1.0, "混矿部分成交按实际件数付款，余货和小数保留")
    payer.cash = 400
    payer.reserved_cash = 134
    result = EconomyFacilityAutoUtils.execute_quick_sell("mine", ore, 1.0, 0.8, 0.1)
    _check(result.ok and result.units == 1 and result.net_payout == 216 and result.commission == 24 and payer.cash == 184 and ore.copper == 0 and ore.silver == 1, "委托快售保留商行预留金并按成交数量重算佣金")
    _check(EconomyFacilityAutoUtils.get_facility_state("mine").quick_sell_day_count == 2 and WSData.get_player_money() == 1336, "未成交不占当日快售次数")
    var wood := {"wood":40.5}
    payer.cash = 50 + 134 + 39 * 120 + 1
    result = EconomyFacilityAutoUtils.execute_quick_sell("lumber", wood, 1.0, 0.8)
    _check(result.ok and result.units == 39 and result.net_payout == 4680 and result.detail.rare_wood == 0 and wood.wood == 1.5 and payer.cash == 185, "不足40件重算普通木价，零钱留在市场")
    result = EconomyFacilityAutoUtils.execute_quick_sell("lumber", wood, 1.0, 0.8)
    _check(not result.ok and wood.wood == 1.5 and payer.cash == 185, "买不起整件木材不扣最后一件")
