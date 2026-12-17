# 经营支柱 M4 行商 2.0（v2）：全面单元测试（覆盖所有新增玩法 + 已修 BUG 回归）
extends Node

var _pass: int = 0
var _fail: int = 0


func _check(_name: String, _cond: bool, _detail: String = "") -> void:
    if _cond:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " | ", _detail)


func _ready() -> void:
    call_deferred("_run_all")


func _reset_world(_money: int = 40000, _day: float = 10.0) -> void:
    EconomyTrade2Utils.clear_custom_registries()
    EconomyEventUtils.clear_resolvers()
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalTempData.set_current_location_code("")
    WSData.player_data = {
        "money": _money,
        "team": [],
        "goods": [],
        "morale": 60.0,
        "reputation_value": 0.0,
    }
    WSData.system_counter = _day
    WSData.economy_data = {}


func _pick_city(_excludes: Array) -> String:
    for _code in WSLocationData.city_data.keys():
        var _c: String = str(_code)
        if _excludes.has(_c):
            continue
        if LocationUtils.get_location_type(_c) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if not LocationUtils.has_resolved_location_name(_c):
            continue
        return _c
    return ""


func _run_all() -> void:
    _reset_world()
    var _city_a: String = _pick_city([])
    var _city_b: String = _pick_city([_city_a])
    var _city_c: String = _pick_city([_city_a, _city_b])
    _check("真实地图至少找到 3 座可解析城市", _city_a != "" and _city_b != "" and _city_c != "")

    _test_traits_and_combos()
    _test_caravan_mods_and_upkeep(_city_a)
    _test_rep_anti_exploit_and_order(_city_a, _city_b, _city_c)
    _test_boom_and_tracking(_city_a, _city_b)
    _test_risk_meter_and_cooldown(_city_a, _city_b)
    _test_event_queue_and_11_events(_city_a, _city_b)
    _test_real_intel_and_discount(_city_a)
    _test_ledger_other_income_fix()
    _test_rng_isolation_and_extensibility(_city_a)
    _test_save_migration_and_roundtrip(_city_a, _city_b)
    _test_ui_panels(_city_a, _city_b)

    print("ECON_TRADE2_TEST pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(1 if _fail > 0 else 0)


func _test_traits_and_combos() -> void:
    _check("铁矿石=重货", EconomyTrade2Utils.get_goods_trait("commodity_0001") == EconomyTrade2Constants.TRAIT_HEAVY)
    _check("银质工艺品=轻货", EconomyTrade2Utils.get_goods_trait("commodity_0017") == EconomyTrade2Constants.TRAIT_LIGHT)
    _check("黑面包=易腐", EconomyTrade2Utils.get_goods_trait("food_0001") == EconomyTrade2Constants.TRAIT_PERISHABLE)
    _check("遗忘之水=稀罕严查", EconomyTrade2Utils.get_goods_trait("commodity_0032") == EconomyTrade2Constants.TRAIT_CONTRABAND)
    _check("羊毛=常货", EconomyTrade2Utils.get_goods_trait("commodity_0005") == EconomyTrade2Constants.TRAIT_NORMAL)

    # 1. 重装大宗
    var _e1: Dictionary = EconomyTrade2Utils.evaluate_combos({"heavy": 4, "light": 0, "perishable": 0, "contraband": 0})
    _check("重货>=4 触发重装大宗", EconomyTrade2Utils.has_active_combo("heavy_bulk", {"heavy": 4}))
    _check("重货=3 给出下一条提示", str(EconomyTrade2Utils.evaluate_combos({"heavy": 3}).get("next_hint", "")).contains("重装大宗"))

    # 2. 轻骑快马（需无重货）
    _check("轻货=3且无重货 触发轻骑快马", EconomyTrade2Utils.has_active_combo("swift_silk", {"light": 3, "heavy": 0}))
    _check("轻货=3但有重货 不触发轻骑快马", not EconomyTrade2Utils.has_active_combo("swift_silk", {"light": 3, "heavy": 1}))

    # 3. 鲜货急送
    _check("易腐>=3 触发鲜货急送", EconomyTrade2Utils.has_active_combo("fresh_rush", {"perishable": 3}))

    # 4. 百货全席
    _check("3种性格各>=1 触发百货全席", EconomyTrade2Utils.has_active_combo("grand_variety", {"heavy": 1, "light": 1, "perishable": 1}))

    # 5. 豪赌珍货 & 上限最多 2 条
    var _all_on: Dictionary = {"heavy": 4, "light": 3, "perishable": 3, "contraband": 2}
    var _active_all: Array = EconomyTrade2Utils.get_active_combos(_all_on)
    _check("同时满足多条时最多生效 2 条", _active_all.size() == 2, "size=%d" % _active_all.size())
    _check("豪赌珍货优先级高且生效", EconomyTrade2Utils.has_active_combo("smuggler_bet", _all_on))
    _check("单件商品不触发任何词条", EconomyTrade2Utils.get_active_combos({"heavy": 1}).is_empty())
    _check("评估字典含 active/next_hint", _e1.has("active") and _e1.has("next_hint"))


func _test_caravan_mods_and_upkeep(_city_a: String) -> void:
    _check("Lv0 改装槽=0", EconomyTrade2Utils.get_mod_slot_count() == 0)
    _check("Lv0 不能装改装件", not bool(EconomyTrade2Utils.equip_caravan_mod("iron_wheels").get("ok", true)))
    _check("Lv0 维护费=0", EconomyTrade2Utils.get_caravan_upkeep() == 0)

    EconomyTrade2Utils.add_city_rep(_city_a, 85)
    var _m0: int = WSData.get_player_money()
    _check("贵宾升 Lv1 85折=1020", EconomyTrade2Utils.get_next_upgrade_cost(_city_a) == 1020)
    _check("升 Lv1 成功", bool(EconomyTrade2Utils.upgrade_caravan(_city_a).get("ok", false)))
    _check("升 Lv1 扣款精确", WSData.get_player_money() == _m0 - 1020)
    _check("升 Lv2 成功", bool(EconomyTrade2Utils.upgrade_caravan(_city_a).get("ok", false)))
    _check("Lv2 改装槽=1", EconomyTrade2Utils.get_mod_slot_count() == 1)
    _check("Lv2 维护费=120", EconomyTrade2Utils.get_caravan_upkeep() == 120)

    # 新槽首次免费
    var _m_mod: int = WSData.get_player_money()
    var _eq1: Dictionary = EconomyTrade2Utils.equip_caravan_mod("iron_wheels")
    _check("Lv2 首次装铁包车轮免费", bool(_eq1.get("ok", false)) and int(_eq1.get("cost", -1)) == 0)
    _check("首次装不扣钱", WSData.get_player_money() == _m_mod)
    _check("铁包车轮载重 +200 (420+200=620)", EconomyTrade2Utils.get_extra_carrying_capacity() == 620)
    _check("重复装同一改装件被拒", not bool(EconomyTrade2Utils.equip_caravan_mod("iron_wheels").get("ok", true)))

    # 卸下再重装不能白嫖更换费
    EconomyTrade2Utils.unequip_caravan_mod(0)
    _check("卸下后仍需付 150 更换费防白嫖", EconomyTrade2Utils.get_mod_equip_cost(0) == 150)
    var _eq2: Dictionary = EconomyTrade2Utils.equip_caravan_mod("abacus_box")
    _check("装账房算盘匣扣 150", bool(_eq2.get("ok", false)) and int(_eq2.get("cost", 0)) == 150)
    _check("账房算盘匣维护费 -40% (120->72)", EconomyTrade2Utils.get_caravan_upkeep() == 72, "actual=%d" % EconomyTrade2Utils.get_caravan_upkeep())

    # 跨周期扣维护费且只扣 1 次
    WSData.system_counter = 21.0
    var _m_uk: int = WSData.get_player_money()
    EconomyTrade2Utils.on_day_pass()
    _check("跨周期自动扣车队维护费 72", WSData.get_player_money() == _m_uk - 72, "diff=%d" % (_m_uk - WSData.get_player_money()))
    EconomyTrade2Utils.on_day_pass()
    _check("同周期再调 on_day_pass 不重复扣维护费", WSData.get_player_money() == _m_uk - 72)

    # 升满 Lv4 解锁 2 槽
    EconomyTrade2Utils.upgrade_caravan(_city_a)
    EconomyTrade2Utils.upgrade_caravan(_city_a)
    _check("Lv4 改装槽=2", EconomyTrade2Utils.get_mod_slot_count() == 2)
    var _eq3: Dictionary = EconomyTrade2Utils.equip_caravan_mod("crossbow_rack")
    _check("第 2 新槽首次免费装弩手护卫棚", bool(_eq3.get("ok", false)) and int(_eq3.get("cost", -1)) == 0)
    _check("弩手护卫棚威慑 +35 (65+35=100)", EconomyTrade2Utils.get_caravan_escort_power() == 100)
    _check("满级不可再升", not bool(EconomyTrade2Utils.can_upgrade_caravan(_city_a).get("ok", true)))

    # TeamInfo 玩家享受/NPC 不享受
    EconomyTrade2Utils.equip_caravan_mod("iron_wheels", 0)
    var _ti_p: TeamInfo = TeamInfo.new({"team": [], "goods": [], "money": 0, "capture": [], "surrender": []}, true)
    _ti_p._handle_inventory_data()
    _check("玩家 TeamInfo 吸收 Lv4+铁轮=1400", _ti_p.carrying_capacity == 1400, "cap=%d" % _ti_p.carrying_capacity)
    var _ti_n: TeamInfo = TeamInfo.new({"team": [], "goods": [], "money": 0, "capture": [], "surrender": []}, false)
    _ti_n._handle_inventory_data()
    _check("NPC TeamInfo 仍为 0", _ti_n.carrying_capacity == 0)

    # 只读画像 API
    var _prof: Dictionary = EconomyTrade2Utils.get_caravan_profile()
    _check("get_caravan_profile 字段齐全", int(_prof.get("level", -1)) == 4 and int(_prof.get("mod_slots", 0)) == 2 and (_prof.get("mods", []) as Array).size() == 2)


func _test_rep_anti_exploit_and_order(_city_a: String, _city_b: String, _city_c: String) -> void:
    _reset_world(20000, 10.0)
    # 1. 同城单日商誉封顶 +5 且绝不在柜台返现
    EconomyTrade2Utils.add_city_rep(_city_a, 85) # 贵宾
    var _rep_start: int = EconomyTrade2Utils.get_city_rep_score(_city_a)
    var _m_start: int = WSData.get_player_money()
    for _i in range(5):
        EconomyTrade2Utils.on_grocery_trade_saved(_city_a, 5000, 5000, {}, [], {})
    _check("同城贵宾柜台买卖绝不直接返现（封死刷钱漏洞）", WSData.get_player_money() == _m_start)
    _check("同城单日柜台商誉封顶 +5", EconomyTrade2Utils.get_city_rep_score(_city_a) == _rep_start + 5,
        "actual_gain=%d" % (EconomyTrade2Utils.get_city_rep_score(_city_a) - _rep_start))

    # 2. 跨城盈利第 1 趟（陌生人+1件无词条+无风口）-> 0 加成，连赚=1
    _reset_world(20000, 10.0)
    var _m1: int = WSData.get_player_money()
    EconomyTripUtils.on_trade_saved(_city_a, 500, 0, _m1)
    EconomyTrade2Utils.on_grocery_trade_saved(_city_a, 500, 0, {}, [{"item": {"uid": "commodity_0008"}, "count": 1}], {"commodity_0008": {"count": 1, "cost": 500}})
    EconomyTripUtils.on_trade_saved(_city_b, 0, 1500, _m1)
    EconomyTrade2Utils.on_grocery_trade_saved(_city_b, 0, 1500, {"commodity_0008": 1}, [], {})
    var _sum1: Dictionary = EconomyTripUtils.settle_trip_if_needed(_city_b, _m1 + 1000)
    var _b1: Dictionary = EconomyTrade2Utils.on_trip_settled(_sum1)
    _check("第 1 趟陌生人 1 件无额外加成", int(_b1.get("bonus", -1)) == 0)
    _check("第 1 趟连赚=1", EconomyTrade2Utils.get_streak() == 1)
    _check("跨城盈利结算增加目的城商誉", EconomyTrade2Utils.get_city_rep_score(_city_b) > 0)

    # 3. 往返 ping-pong B->A 不递增连赚
    var _b_pp: Dictionary = EconomyTrade2Utils.on_trip_settled({"profit": 1000, "days": 2, "buy_location_code": _city_b, "sell_location_code": _city_a})
    _check("B->A 往返触发防 ping-pong 连赚保持 1", int(_b_pp.get("streak", 0)) == 1 and bool(_b_pp.get("ping_pong", false)))

    # 4. 三角线 A->C 递增到 2 连赚并给 +4%
    var _m2: int = WSData.get_player_money()
    var _b2: Dictionary = EconomyTrade2Utils.on_trip_settled({"profit": 1000, "days": 2, "buy_location_code": _city_a, "sell_location_code": _city_c})
    _check("三角线 A->C 升至 2 连赚", int(_b2.get("streak", 0)) == 2)
    _check("2 连赚净利 1000 返 +40", int(_b2.get("bonus", 0)) == 40 and WSData.get_player_money() == _m2 + 40, "bonus=%d" % int(_b2.get("bonus", 0)))

    # 5. 亏损断连赚
    EconomyTrade2Utils.on_trip_settled({"profit": -200, "days": 1, "buy_location_code": _city_c, "sell_location_code": _city_b})
    _check("亏损后连赚清零", EconomyTrade2Utils.get_streak() == 0)

    # 6. 词条快照 + 封顶 <= 40% 且 <= 2500
    EconomyTrade2Utils.add_city_rep(_city_c, 90) # 10%
    EconomyTrade2Utils.set_caravan_level(4)
    EconomyTrade2Utils.equip_caravan_mod("guild_sign") # +2% = 12%
    EconomyTrade2Utils.equip_caravan_mod("abacus_box") # streak +4%
    EconomyTrade2Utils._get_state_store()["streak"] = 4 # next=5 -> 16+4=20%
    EconomyTripUtils.on_trade_saved(_city_a, 10000, 0, WSData.get_player_money())
    var _bag_heavy: Array = [
        {"item": {"uid": "commodity_0001"}, "count": 4},
        {"item": {"uid": "commodity_0032"}, "count": 2},
    ]
    EconomyTrade2Utils.on_grocery_trade_saved(_city_a, 10000, 0, {}, _bag_heavy, {})
    EconomyTrade2Utils.on_grocery_trade_saved(_city_c, 0, 30000, {"commodity_0001": 4, "commodity_0032": 2}, [], {})
    var _b_cap: Dictionary = EconomyTrade2Utils.on_trip_settled({"profit": 20000, "days": 2, "buy_location_code": _city_a, "sell_location_code": _city_c})
    _check("叠加总比例封顶 40%", is_equal_approx(float(_b_cap.get("ratio", 0.0)), 0.40), "ratio=%f" % float(_b_cap.get("ratio", 0.0)))
    _check("单趟总加成封顶 2500 德里", int(_b_cap.get("bonus", 0)) == 2500, "bonus=%d" % int(_b_cap.get("bonus", 0)))

    # 7. 口袋囤军粮不卖，不能靠卖 1 件盐白嫖鲜货急送
    _reset_world(10000, 10.0)
    EconomyTripUtils.on_trade_saved(_city_a, 200, 0, 10000)
    EconomyTrade2Utils.on_grocery_trade_saved(_city_a, 200, 0, {}, [{"item": {"uid": "food_0001"}, "count": 5}, {"item": {"uid": "commodity_0008"}, "count": 1}], {})
    EconomyTrade2Utils.on_grocery_trade_saved(_city_b, 0, 600, {"food_0001": 5, "commodity_0008": 1}, [{"item": {"uid": "food_0001"}, "count": 5}], {})
    var _b_cheese: Dictionary = EconomyTrade2Utils.on_trip_settled({"profit": 400, "days": 1, "buy_location_code": _city_a, "sell_location_code": _city_b})
    _check("囤 5 块军粮只卖 1 袋盐不白嫖鲜货急送", int(_b_cheese.get("bonus", -1)) == 0, "tags=%s" % str(_b_cheese.get("tags", [])))

    # 8. 订单完成增加目的城商誉
    var _rc0: int = EconomyTrade2Utils.get_city_rep_score(_city_c)
    EconomyTrade2Utils.on_order_completed(_city_c, 300, false)
    _check("普通订单完成 +8 商誉", EconomyTrade2Utils.get_city_rep_score(_city_c) == _rc0 + 8)
    EconomyTrade2Utils.on_order_completed(_city_c, 500, true)
    _check("急单完成 +14 商誉", EconomyTrade2Utils.get_city_rep_score(_city_c) == _rc0 + 22)


func _test_boom_and_tracking(_city_a: String, _city_b: String) -> void:
    _reset_world(10000, 0.0)
    _check("第 0 天风口不自动生成（保护第 0 天测试基线）", EconomyTrade2Utils.get_or_refresh_boom(false).is_empty())
    WSData.system_counter = 5.0
    var _boom: Dictionary = EconomyTrade2Utils.get_or_refresh_boom(false)
    _check("第 5 天自动生成商路风口", not _boom.is_empty() and (_boom.get("goods_uids", []) as Array).size() >= 1)
    _check("风口绝不污染 EconomyPriceUtils.get_price_modifiers()", EconomyPriceUtils.get_price_modifiers().is_empty())

    var _on: bool = EconomyTrade2Utils.toggle_track_boom()
    _check("一键追踪风口写入追踪列表", _on and EconomyTrade2Utils.is_boom_tracked() and EconomyTrackUtils.has_target("trade2_boom"))
    var _off: bool = EconomyTrade2Utils.toggle_track_boom()
    _check("再点一次取消追踪", (not _off) and (not EconomyTrade2Utils.is_boom_tracked()))

    # 命中风口卖出获得 +20% 净利 +6 商誉
    var _bc: String = str(_boom.get("city_code", _city_b))
    var _bg: String = str((_boom.get("goods_uids", ["commodity_0008"]) as Array)[0])
    var _src: String = _city_a if _city_a != _bc else _city_b
    var _rep_b0: int = EconomyTrade2Utils.get_city_rep_score(_bc)
    EconomyTripUtils.on_trade_saved(_src, 1000, 0, 10000)
    EconomyTrade2Utils.on_grocery_trade_saved(_bc, 0, 2000, {_bg: 2}, [], {})
    var _res: Dictionary = EconomyTrade2Utils.on_trip_settled({"profit": 1000, "days": 2, "buy_location_code": _src, "sell_location_code": _bc})
    _check("命中风口净利 1000 返 +200", int(_res.get("bonus", 0)) == 200 and (_res.get("tags", []) as Array).has("商路风口"), "res=%s" % str(_res))
    _check("命中风口额外 +6 商誉", EconomyTrade2Utils.get_city_rep_score(_bc) >= _rep_b0 + 12)


func _test_risk_meter_and_cooldown(_city_a: String, _city_b: String) -> void:
    _reset_world(10000, 10.0)
    _check("空包日增风声=0", EconomyTrade2Utils.get_daily_risk_gain() == 0)
    WSData.save_my_goods([{"item": {"uid": "commodity_0032"}, "count": 2}])
    var _g_base: int = EconomyTrade2Utils.get_daily_risk_gain()
    _check("带 2 件稀罕货日增风声 > 20", _g_base > 20, "gain=%d" % _g_base)
    EconomyTrade2Utils.set_caravan_level(2)
    EconomyTrade2Utils.equip_caravan_mod("rain_tarp")
    var _g_tarp: int = EconomyTrade2Utils.get_daily_risk_gain()
    _check("防雨油布棚降低日增风声", _g_tarp < _g_base, "%d -> %d" % [_g_base, _g_tarp])

    EconomyTrade2Utils.set_risk(80)
    var _cool1: int = EconomyTrade2Utils.on_player_enter_location(_city_a)
    _check("首次进城 A 降风声 35 (80->45)", _cool1 == 35 and EconomyTrade2Utils.get_risk() == 45)
    var _cool2: int = EconomyTrade2Utils.on_player_enter_location(_city_a)
    _check("同天再进城 A 不再降风声（防门口刷冷却）", _cool2 == 0 and EconomyTrade2Utils.get_risk() == 45)
    var _cool_b: int = EconomyTrade2Utils.on_player_enter_location(_city_b)
    _check("同天进另一座城 B 可降风声 35 (45->10)", _cool_b == 35 and EconomyTrade2Utils.get_risk() == 10)


func _test_event_queue_and_11_events(_city_a: String, _city_b: String) -> void:
    _reset_world(20000, 10.0)
    _check("核心路遇=8", EconomyTrade2Constants.ROAD_EVENT_IDS.size() == 8)
    _check("回响事件=3", EconomyTrade2Constants.ROAD_ECHO_IDS.size() == 3)

    # 逐一触发+评估+结算全部 8+3 事件
    var _all_11: Array = EconomyTrade2Constants.ROAD_EVENT_IDS.duplicate()
    _all_11.append_array(EconomyTrade2Constants.ROAD_ECHO_IDS)
    for _eid: String in _all_11:
        EconomyEventUtils.clear_all()
        var _ev: Dictionary = EconomyTrade2Utils.trigger_road_event(_eid, _city_a)
        var _evals: Array = EconomyTrade2Utils.evaluate_event_choices(_ev)
        _check("事件 %s 有 2 条实时检定标签" % _eid, _evals.size() == 2)
        var _res: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
        _check("事件 %s 结算成功" % _eid, bool(_res.get("ok", false)))

    # 暗格夹层免 1 次巡逻罚银
    EconomyTrade2Utils.set_caravan_level(2)
    EconomyTrade2Utils.equip_caravan_mod("hidden_box")
    var _mp: int = WSData.get_player_money()
    EconomyTrade2Utils.trigger_road_event("patrol_contraband", _city_a)
    var _pr1: Dictionary = EconomyTrade2Utils.resolve_road_event(1)
    _check("暗格夹层首次免巡逻罚银", int(_pr1.get("money_delta", -1)) == 0 and WSData.get_player_money() == _mp)
    EconomyTrade2Utils.trigger_road_event("patrol_contraband", _city_a)
    var _pr2: Dictionary = EconomyTrade2Utils.resolve_road_event(1)
    _check("同趟第二次巡逻暗格已用完需罚 240", int(_pr2.get("money_delta", 0)) == -240)

    # 铁包车轮免断桥重货陷车
    WSData.save_my_goods([{"item": {"uid": "commodity_0001"}, "count": 4}])
    EconomyTrade2Utils.equip_caravan_mod("iron_wheels")
    EconomyTrade2Utils.trigger_road_event("broken_bridge", _city_a)
    var _br: Dictionary = EconomyTrade2Utils.resolve_road_event(1)
    _check("铁包车轮重货绕断桥免损", int(_br.get("money_delta", -1)) == 0)

    # 连环回响延迟触发
    _reset_world(10000, 10.0)
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", _city_a)
    EconomyTrade2Utils.resolve_road_event(0)
    _check("帮落难行商写下 helped_merchant 标记", EconomyTrade2Utils._get_state_store()["flags"].has("helped_merchant"))
    WSData.system_counter = 12.0
    _check("仅过 2 天不触发回响", EconomyTrade2Utils._pick_ready_echo_id(12) == "")
    WSData.system_counter = 16.0
    _check("过 6 天触发故人报恩回响", EconomyTrade2Utils._pick_ready_echo_id(16) == "echo_grateful_merchant")
    var _echo_ev: Dictionary = EconomyTrade2Utils.trigger_road_event("", _city_b)
    _check("自动触发优先选中回响事件并消费标记", str(_echo_ev.get("id", "")) == "echo_grateful_merchant" and not EconomyTrade2Utils._get_state_store()["flags"].has("helped_merchant"))
    EconomyEventUtils.clear_all()

    # 队列优先级 + 过期 + 自定义 resolver
    var _custom_called: Array = [false]
    EconomyEventUtils.register_resolver("fief", func(_e: Dictionary, _idx: int) -> Dictionary:
        _custom_called[0] = true
        return {"ok": true, "summary": "领地决议完成", "money_delta": 0}
    )
    EconomyEventUtils.enqueue_event({"id": "low_ev", "category": "road", "priority": 10, "day": 16, "expire_day": 20})
    EconomyEventUtils.enqueue_event({"id": "fief_ev", "category": "fief", "priority": 50, "day": 16, "expire_day": 26})
    _check("队列排队计数=1", EconomyEventUtils.get_queue_size() == 1)
    EconomyEventUtils.resolve_active_event(0)
    _check("低优结算后高优 fief 自动顶上", str(EconomyEventUtils.get_active_event().get("id", "")) == "fief_ev")
    EconomyEventUtils.resolve_active_event(0)
    _check("自定义 fief resolver 被调用", bool(_custom_called[0]))

    EconomyEventUtils.enqueue_event({"id": "exp_ev", "category": "road", "day": 16, "expire_day": 20})
    EconomyEventUtils.set_event_deferred(true)
    var _exp_n: int = EconomyEventUtils.expire_stale_events(21)
    _check("稍后处理超时 10 天/过期自动清理", _exp_n == 1 and not EconomyEventUtils.has_active_event())


func _test_real_intel_and_discount(_city_a: String) -> void:
    _reset_world(5000, 10.0)
    # 1. 一键商情（陌生人 80）
    var _r1: Dictionary = EconomyTrade2Utils.query_guild_intel(_city_a)
    _check("一键商情返回结果且不崩溃", _r1.has("ok") and _r1.has("text"))
    if bool(_r1.get("ok", false)):
        _check("陌生人扣 80 德里", int(_r1.get("fee", -1)) == 80 and WSData.get_player_money() == 4920)
        var _tcity: String = str(_r1.get("location_code", ""))
        var _tuid: String = str(_r1.get("commodity_uid", ""))
        _check("推荐城名可解析", LocationUtils.has_resolved_location_name(_tcity))
        _check("推荐城有真实杂货价（非编造 base*1.25）", LocationUtils.has_real_grocery_price(_tcity, _tuid))
        var _r_dup: Dictionary = EconomyTrade2Utils.query_guild_intel(_city_a)
        _check("同城当天不能重复查商情", not bool(_r_dup.get("ok", true)))

    # 2. 酒馆 _econ_intel_save_tip 熟客半价退款 + 记净费
    _reset_world(1000, 10.0)
    GlobalTempData.set_current_location_code(_city_a)
    EconomyTrade2Utils.add_city_rep(_city_a, 35) # 熟客 0.5
    DialogueCustomUtils._econ_intel_save_tip({
        "location_code": _city_a,
        "commodity_uid": "commodity_0008",
        "price": 250,
        "source": EconomyIntelUtils.SOURCE_TAVERN,
    }, EconomyIntelUtils.KIND_SELL, 150)
    _check("酒馆熟客退回 75 德里情报费", WSData.get_player_money() == 1075, "money=%d" % WSData.get_player_money())
    var _ilist: Array = EconomyIntelUtils.get_intel_list()
    _check("情报条目记录净费 75（防后续超额退款）", not _ilist.is_empty() and int(_ilist[-1].get("fee", -1)) == 75)
    GlobalTempData.set_current_location_code("")


func _test_ledger_other_income_fix() -> void:
    _reset_world(1000, 0.0)
    var _ed: Dictionary = EconomyUtils.get_economy_data()
    _ed["period_start_money"] = 1000
    WSData.update_money(500, false)
    EconomyUtils.record_income(200, EconomyConstants.CATEGORY_OTHER_INCOME)
    # 剩下 300 为未记账差额，_close_period 应累加成 500 而不是覆盖成 300
    WSData.system_counter = 21.0
    EconomyUtils.close_period_if_needed()
    var _ledger: Array = EconomyUtils.get_ledger()
    _check("账本 _close_period 不覆盖已记 OTHER_INCOME (200+300=500)", not _ledger.is_empty() and int(_ledger[-1].get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) == 500,
        "actual=%s" % str(_ledger[-1] if not _ledger.is_empty() else {}))


func _test_rng_isolation_and_extensibility(_city_a: String) -> void:
    seed(123456)
    var _expected: float = randf()
    seed(123456)
    EconomyTrade2Utils.pick_road_event_id()
    EconomyTrade2Utils.get_or_refresh_boom(true)
    var _actual: float = randf()
    _check("独立 RNG 不污染全局 randf() 序列", is_equal_approx(_expected, _actual), "%f vs %f" % [_expected, _actual])

    _check("动态注册新改装件成功", EconomyTrade2Utils.register_caravan_mod({"id": "test_m16_sail", "name": "风帆", "effect": "测试"}))
    _check("重复注册同 id 被拒", not EconomyTrade2Utils.register_caravan_mod({"id": "test_m16_sail", "name": "重复"}))
    _check("动态注册新事件成功", EconomyTrade2Utils.register_event_def({"id": "test_m16_ev", "category": "road", "title": "测试", "desc": "测试", "choices": []}))
    EconomyTrade2Utils.clear_custom_registries()

    var _snap: Dictionary = EconomyTrade2Utils.get_city_rep_snapshot(_city_a)
    _check("get_city_rep_snapshot 字段齐全", _snap.has("tier") and _snap.has("rebate_ratio") and _snap.has("intel_fee_mult"))


func _test_save_migration_and_roundtrip(_city_a: String, _city_b: String) -> void:
    # v1 存档自动迁移
    _reset_world(5000, 30.0)
    WSData.economy_data = {
        "trade2_caravan": {"level": 3},
        "trade2_city_rep": {_city_a: {"score": 45, "last_day": 28, "total_trades": 3}},
        "trade2_road_event": {
            "last_day": 29,
            "pending": {"id": "toll_check", "title": "旧路遇", "desc": "测试", "near_city_code": _city_a, "day": 29, "choices": []},
            "deferred": true,
            "trigger_count": 4,
            "resolved_count": 3,
        },
    }
    _check("v1 迁移保留车队等级=3", EconomyTrade2Utils.get_caravan_level() == 3)
    _check("v1 迁移保留商誉=45", EconomyTrade2Utils.get_city_rep_score(_city_a) == 45)
    _check("v1 迁移把 pending 迁入共享队列并保留稍后处理", EconomyEventUtils.is_deferred() and str(EconomyEventUtils.get_active_event().get("id", "")) == "toll_check")
    _check("v1 迁移不补扣历史维护费", EconomyTrade2Utils._charge_upkeep_if_needed() == 0 and WSData.get_player_money() == 5000)

    # JSON 往返
    EconomyTrade2Utils.equip_caravan_mod("guild_sign")
    EconomyTrade2Utils._get_state_store()["streak"] = 3
    EconomyTrade2Utils.set_risk(65)
    var _raw: String = JSON.stringify(WSData.economy_data)
    WSData.economy_data = {}
    WSData.load_save_data({"system_counter": 30.0, "player_data": {"money": 5000, "team": [], "goods": [], "morale": 60.0}, "economy_data": JSON.parse_string(_raw)})
    _check("JSON 往返保留改装件", EconomyTrade2Utils.has_caravan_mod("guild_sign"))
    _check("JSON 往返保留连赚=3 与风声=65", EconomyTrade2Utils.get_streak() == 3 and EconomyTrade2Utils.get_risk() == 65)
    _check("JSON 往返保留事件队列", str(EconomyEventUtils.get_active_event().get("id", "")) == "toll_check")

    # 空老存档
    WSData.load_save_data({"system_counter": 10.0, "player_data": {"money": 5000, "team": [], "goods": [], "morale": 60.0}, "economy_data": {}})
    _check("空老存档安全归零不崩", EconomyTrade2Utils.get_caravan_level() == 0 and EconomyTrade2Utils.get_risk() == 0 and not EconomyEventUtils.has_active_event())
    _check("city_b 有效", _city_b != "")


func _test_ui_panels(_city_a: String, _city_b: String) -> void:
    _reset_world(10000, 15.0)
    var _cui: EconomyCaravanInterface = EconomyCaravanInterface.new()
    add_child(_cui)
    _cui.open(_city_a)
    _check("车队界面打开且默认页签 0", _cui.visible and _cui.current_tab == 0)
    _cui.switch_tab(1)
    _check("车队界面切换页签 1", _cui.current_tab == 1 and _cui._tab_cargo_page.visible and not _cui._tab_caravan_page.visible)
    var _touch: InputEventScreenTouch = InputEventScreenTouch.new()
    _touch.pressed = true
    _cui._on_dim_gui_input(_touch)
    _check("触屏点暗底遮罩关闭车队界面", not _cui.visible)
    _cui.open(_city_a)
    var _click: InputEventMouseButton = InputEventMouseButton.new()
    _click.pressed = true
    _click.button_index = MOUSE_BUTTON_LEFT
    _cui._on_dim_gui_input(_click)
    _check("鼠标左键点暗底遮罩关闭车队界面", not _cui.visible)
    _cui.queue_free()

    var _eui: EconomyRoadEventInterface = EconomyRoadEventInterface.new()
    add_child(_eui)
    # 忙碌守卫：在据点内时绝不自动弹出
    GlobalTempData.set_current_location_code(_city_a)
    EconomyTrade2Utils.trigger_road_event("toll_check", _city_b)
    _eui._sync_state(true)
    _check("据点内不弹路遇卡且不暂停树", not _eui._overlay.visible and not get_tree().paused)
    # 离开据点后自动弹出并暂停
    GlobalTempData.set_current_location_code("")
    _eui._sync_state(true)
    _check("离城空闲后自动弹出路遇卡并暂停树", _eui._overlay.visible and get_tree().paused)
    _eui._on_defer_pressed()
    _check("稍后处理恢复运行并显示右上浮标", not get_tree().paused and _eui._deferred_pill.visible)
    _check("右上浮标位于安全区 offset_top=136", is_equal_approx(_eui._deferred_pill.offset_top, 136.0))
    # 外部已暂停时不篡夺所有权
    _eui._on_reopen_deferred_pressed()
    _eui._on_choice_pressed(0)
    _eui._on_ok_pressed()
    _check("结算点知道了恢复运行", not get_tree().paused and not EconomyEventUtils.has_active_event())
    get_tree().paused = true
    EconomyTrade2Utils.trigger_road_event("refugee_aid", _city_a)
    _eui._sync_state(true)
    _eui._on_defer_pressed()
    _check("外部已暂停时收起事件卡不误解暂停", get_tree().paused)
    get_tree().paused = false
    EconomyEventUtils.clear_all()
    _eui.queue_free()
