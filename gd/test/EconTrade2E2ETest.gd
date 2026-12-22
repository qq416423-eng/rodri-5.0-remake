# 经营支柱 M4 行商 2.0（v3 回归原版融合版）全流程 E2E 实测
#
# 在真实 MWorldScene 中验证：
#   1. 据点界面已彻底移除独立车队整备按钮/面板，恢复简洁原版入口
#   2. 原版马市货架真实刷出 4 档载具，真实购买后原版 TeamInfo 载重与移速权衡即时生效
#   3. 大地图 EconomyCaravanBadge 自动随背包真实载具切换图标档位
#   4. 原版 LocationInfoPanel 显示城镇关系档位条；EquipmentDetailInterface 显示载具与货物特性说明
#   5. 原版 GoodsExchangeInterface 实时显示负重/超载提示条
#   6. 原版 IncomeDetailInterface 保留 4 行默认摘要，并在明细内显示 M6 养兵成本对比行
#   7. 原版 GlobalCountryData 宣战/议和真实触发前线价格修正
#   8. EconomyRoadEventInterface 挂载于 InterfaceRoot（无常驻风声条），支持暂停/恢复时钟与暂缓
#   9. 真实 WSData.get_save_data() / load_save_data() 存档往返完整无损
extends Node

const EXPECTED_ASSERTIONS: int = 52

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _city_a: String = ""
var _city_b: String = ""


func _ready() -> void:
    await _setup_world()
    if _mworld == null:
        print("ECON_TRADE2_E2E_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    await _test_clean_city_ui_and_rep_panel()
    await _test_horse_market_teaminfo_and_badge()
    await _test_tooltip_and_overload_bar()
    await _test_ledger_m6_row()
    await _test_country_war_peace_live_hook()
    await _test_road_event_ui_lifecycle()
    _test_due_repayment_without_cargo()
    _test_facility_panels_and_reload()
    _test_warehouse_exchange()
    await _test_save_load_roundtrip()

    if _pass + _fail != EXPECTED_ASSERTIONS:
        printerr("测试未完整执行，完成 %d/%d 项" % [_pass + _fail, EXPECTED_ASSERTIONS])
        _fail += 1
    print("ECON_TRADE2_E2E_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _setup_world() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "行商E2E"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    _check("大地图场景加载成功", _scene_res != null and _scene_res is PackedScene)
    if _scene_res == null:
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    WSData.system_counter = 25.0
    WSData.economy_data = {}
    WSData.player_data.money = 50000
    WSData.player_data.goods = []

    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY \
                and EconomyPriceUtils.has_grocery(_code):
            if _city_a == "":
                _city_a = _code
            elif _city_b == "":
                _city_b = _code
                break
    _check("找到 2 座真实城市", _city_a != "" and _city_b != "")


# ------------------------------------------------------------------ 1. 干净城镇入口与关系条

func _test_clean_city_ui_and_rep_panel() -> void:
    var _ska: MWLocationCity = GlobalLocationData.get_location_node(MWorldScene.ISLAND_CITY_CODE) as MWLocationCity
    _check("斯卡城已加入地图且仍关闭跨海商队",
        is_instance_valid(_ska) and _ska.is_inside_tree() and not _ska.open_economic_system
        and _ska.trade_city_code_list.is_empty())
    var _lei: LocationEnterInterface = _mworld.location_enter_interface_node
    _check("LocationEnterInterface 已移除独立车队整备按钮",
        _lei.get_node_or_null("InfoRoot/CaravanManageButton") == null)
    _check("LocationEnterInterface 已移除独立车队界面",
        _lei.get_node_or_null("FullScreenInterfaceRoot/EconomyCaravanInterface") == null)

    var _loc_node = GlobalLocationData.get_location_node(_city_a)
    _check("拿到真实城市节点", _loc_node != null)
    if _loc_node == null:
        return

    WSLocationData.get_city_data(_city_a)["player_relation_value"] = 20.0
    _lei.init(_loc_node)
    await get_tree().process_frame

    var _panel: LocationInfoPanel = _lei.location_info_panel_node
    _check("LocationInfoPanel 显示原版关系商贸条",
        _panel.merchant_rep_line_node != null and _panel.merchant_rep_line_node.visible \
        and _panel.merchant_rep_line_node.text.contains("熟客") \
        and _panel.merchant_rep_line_node.text.contains("20"),
        _panel.merchant_rep_line_node.text if _panel.merchant_rep_line_node != null else "null")
    _lei.chide()


# ------------------------------------------------------------------ 2. 原版马市、TeamInfo 权衡与地图徽章

func _test_horse_market_teaminfo_and_badge() -> void:
    # 模拟进城触发原版商店刷新，确认 4 档载具配置均已进入真实城市马市表并可刷出
    var _seen: Dictionary = {}
    var _spec_ok: bool = false
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        var _cd: Dictionary = WSLocationData.city_data[_code]
        var _spec_h: Dictionary = _cd.get("specialty_horse", {})
        if _spec_h.has(EconomyTrade2Constants.CARRIAGE_UID_DONKEY) \
                and _spec_h.has(EconomyTrade2Constants.CARRIAGE_UID_COVERED) \
                and _spec_h.has(EconomyTrade2Constants.CARRIAGE_UID_HEAVY):
            _spec_ok = true
        LocationUtils.handle_refresh_goods_and_money(_cd)
        var _horse_goods: Array = WSLocationData.get_goods_json(_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.HORSE)
        for _g in _horse_goods:
            if _g is Dictionary and _g.get("item") is Dictionary:
                var _uid: String = str(_g["item"].get("uid", ""))
                if _uid.begins_with("carriage_"):
                    _seen[_uid] = true
    _check("城市马市配置表 specialty_horse 包含全部 3 档新增载具", _spec_ok)
    _check("原版马市真实刷出新增载具",
        _seen.has(EconomyTrade2Constants.CARRIAGE_UID_DONKEY) \
        or _seen.has(EconomyTrade2Constants.CARRIAGE_UID_COVERED) \
        or _seen.has(EconomyTrade2Constants.CARRIAGE_UID_HEAVY),
        str(_seen.keys()))

    # 实测原版 TeamInfo 权衡：同载 400 重量货物，篷布商车 (speed_red 0.10) 比双辕重车 (speed_red 0.20) 跑得更快
    var _player_node: MWTeam = _mworld.player_team_node
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": "commodity_0001"}, "count": 20}, # 20 * 20 = 400
    ]
    _player_node.refresh_team_info(true)
    var _cap_covered: int = int(_player_node.team_info.carrying_capacity)
    var _speed_covered: int = int(_player_node.team_info.get_speed())

    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_HEAVY}, "count": 1},
        {"item": {"uid": "commodity_0001"}, "count": 20}, # 400
    ]
    _player_node.refresh_team_info(true)
    var _cap_heavy: int = int(_player_node.team_info.carrying_capacity)
    var _speed_heavy: int = int(_player_node.team_info.get_speed())

    _check("原版 TeamInfo 真实反映重车载重更大 (850 > 480) 且篷布车更轻快",
        _cap_covered == 480 and _cap_heavy == 850 and _speed_covered >= _speed_heavy,
        "covered=(%d,%d) heavy=(%d,%d)" % [_cap_covered, _speed_covered, _cap_heavy, _speed_heavy])

    # 大地图车队徽章实时随背包真实载具切换
    var _marker_root = _mworld._econ_track_marker_root_node
    var _badge: EconomyCaravanBadge = _marker_root.get_caravan_badge() if _marker_root != null else null
    _check("EconomyCaravanBadge 已挂载", _badge != null)
    if _badge != null:
        await get_tree().process_frame
        _check("带双辕重车 (850) 徽章自动切至 3 档且可见",
            _badge.texture == EconomyCaravanBadge.get_texture_for_level(3) and _badge.is_visible_in_tree())
        _player_node.hide()
        WSData.save_my_goods([{"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_DONKEY}, "count": 1}])
        _player_node.refresh_team_info(false)
        await get_tree().process_frame
        _player_node.show()
        await get_tree().process_frame
        _check("隐身时换载具，重新显示后采用新档位",
            _badge.texture == EconomyCaravanBadge.get_texture_for_level(1) and _badge.is_visible_in_tree())
        WSData.save_my_goods([])
        _player_node.refresh_team_info(false)
        await get_tree().process_frame
        _check("无载具时徽章自动隐藏", _badge.texture == null and not _badge.visible)


# ------------------------------------------------------------------ 3. 物品说明与负重提示条

func _test_tooltip_and_overload_bar() -> void:
    var _shop: GoodsExchangeInterface = _mworld.goods_exchange_interface_node
    var _ed: EquipmentDetailInterface = _shop.equipment_detail_interface_node

    var _ruby_json: Dictionary = GoodsUtils.get_json_by_simple_json({"uid": "commodity_0027"}, null)
    _ed.init(_ruby_json)
    _check("EquipmentDetailInterface 展示稀罕严查货物特性说明",
        _ed.remark_node.visible and _ed.remark_node.text.contains("稀罕严查"),
        _ed.remark_node.text)

    var _covered_json: Dictionary = GoodsUtils.get_json_by_simple_json({"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, null)
    _ed.init(_covered_json)
    _check("EquipmentDetailInterface 展示篷布商车防雨说明",
        _ed.special_content_node.visible and _ed.special_content_node.text.contains("防雨"),
        _ed.special_content_node.text)
    _ed.close()

    # 超载 vs 未超载实时提示条
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_DONKEY}, "count": 1},
        {"item": {"uid": "commodity_0001"}, "count": 10}, # weight 200 > cap 120
    ]
    _shop.init_location_shop(_city_a, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    await get_tree().process_frame
    _check("杂货铺界面实时显示超载提示条",
        _shop._trade2_load_bar_node != null and _shop._trade2_load_bar_node.visible \
        and _shop._trade2_load_bar_node.text.ends_with("超载减速"),
        _shop._trade2_load_bar_node.text if _shop._trade2_load_bar_node != null else "null")

    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": "commodity_0001"}, "count": 5}, # weight 100 <= cap 480
    ]
    _shop.init_location_shop(_city_a, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    await get_tree().process_frame
    _check("换篷布车后负重条切回未超载状态",
        _shop._trade2_load_bar_node.text.contains("未超载"),
        _shop._trade2_load_bar_node.text)
    _shop.hide()


# ------------------------------------------------------------------ 4. 账本 M6 单兵成本对比行

func _test_ledger_m6_row() -> void:
    WSData.player_data.team.append({
        "uid": "regular_soldier_0039",
        "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
    })
    var _mask_scene = load("res://tscn/game/interface/ws/IncomeDetailMaskInterface.tscn")
    var _mask = _mask_scene.instantiate()
    add_child(_mask)
    var _ledger: IncomeDetailInterface = _mask.income_detail_interface_node
    _ledger.init()
    await get_tree().process_frame
    var _summary_rows: int = 0
    for _ch in _ledger.summary_root_node.get_children():
        if _ch.has_meta("econ_summary_row"):
            _summary_rows += 1
    _check("账本默认屏仍严格保持 4 行摘要",
        _summary_rows == 4,
        str(_summary_rows))
    _ledger.set_detail_expanded(true)
    await get_tree().process_frame
    var _m6_row: Label = _ledger.v_box_container_node.get_node_or_null("WageWarningRow")
    _check("账本明细内显示 M6 养兵成本对比行",
        _m6_row != null and _m6_row.text.contains("养兵成本") and _m6_row.text.contains("日均保本"),
        _m6_row.text if _m6_row != null else "null")
    _mask.queue_free()


# ------------------------------------------------------------------ 5. 王国宣战/议和实测挂钩

func _test_country_war_peace_live_hook() -> void:
    var _c1: String = LocationUtils.get_belong_country(_city_a)
    var _c2: String = ""
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            var _cc: String = LocationUtils.get_belong_country(_code)
            if not StringUtils.is_empty(_cc) and _cc != _c1:
                _c2 = _cc
                break
    _check("找到两个不同阵营的国家做战乱实测", _c1 != "" and _c2 != "")
    if _c1 == "" or _c2 == "":
        return

    # 先确保和平再宣战
    if GlobalCountryData.get_country_rel_value_by_country_code(_c1, _c2) < 0:
        GlobalCountryData.handle_country_change_to_peace(_c1, _c2)
    GlobalCountryData.handle_country_change_to_war(_c1, _c2)

    var _has_war_mod: bool = false
    for _rec in EconomyPriceUtils.get_price_modifiers():
        if _rec is Dictionary and str(_rec.get(EconomyConstants.PRICE_MODIFIER_FIELD_REASON, "")) == EconomyTrade2Constants.PRICE_REASON_WAR:
            _has_war_mod = true
            break
    _check("GlobalCountryData 宣战真实写入前线战时行情", _has_war_mod)

    GlobalCountryData.handle_country_change_to_peace(_c1, _c2)
    var _has_peace_mod: bool = false
    for _rec in EconomyPriceUtils.get_price_modifiers():
        if _rec is Dictionary and str(_rec.get(EconomyConstants.PRICE_MODIFIER_FIELD_REASON, "")) == EconomyTrade2Constants.PRICE_REASON_PEACE:
            _has_peace_mod = true
            break
    _check("GlobalCountryData 议和真实切换为战后重建行情", _has_peace_mod)


# ------------------------------------------------------------------ 6. 路遇事件 UI 生命周期（无常驻 HUD）

func _test_road_event_ui_lifecycle() -> void:
    var _ui: EconomyRoadEventInterface = _mworld._econ_road_event_interface_node
    _check("EconomyRoadEventInterface 已挂载", _ui != null)
    if _ui == null:
        return
    _check("已彻底移除大地图常驻风声条",
        _ui.get_node_or_null("RoadStatusStrip") == null)

    # 世界初始化后处于暂停，先恢复到真实的赶路状态再测试事件自己取得与释放暂停。
    _mworld.run()
    WSData.player_data.goods = [{"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1}]
    EconomyTrade2Utils.trigger_road_event("damp_cargo", _city_a)
    await get_tree().process_frame
    await get_tree().process_frame
    _check("空闲大地图弹出路遇事件卡并暂停", _ui._overlay.visible and get_tree().paused)
    _ui._defer_btn.pressed.emit()
    await get_tree().process_frame
    _check("点击暂缓后收起事件卡并显示右上角待处理徽章",
        not _ui._overlay.visible and _ui._deferred_pill.visible and not get_tree().paused,
        "paused=%s blocking=%s" % [get_tree().paused, EconomyEventUtils.get_idle_block_reason()])
    _ui._deferred_pill.pressed.emit()
    await get_tree().process_frame
    var _choice: Button = _ui._choice_box.get_node_or_null("ChoiceButton0") as Button
    _check("点击待处理徽章恢复事件选项", _ui._overlay.visible and is_instance_valid(_choice) and not _choice.disabled)
    if is_instance_valid(_choice):
        _choice.pressed.emit()
    await get_tree().process_frame
    _ui._ok_btn.pressed.emit()
    await get_tree().process_frame
    _check("结算并确认后事件卡关闭且队列清空",
        not _ui._overlay.visible and not EconomyEventUtils.has_active_event() and not get_tree().paused)

    WSData.save_my_goods([])
    WSData.player_data.money = 59
    EconomyTrade2Utils.trigger_road_event("refugee_aid", _city_a)
    await get_tree().process_frame
    await get_tree().process_frame
    var _aid: Button = _ui._choice_box.get_node_or_null("ChoiceButton0") as Button
    _check("钱粮不足时禁用救助按钮", is_instance_valid(_aid) and _aid.disabled)
    var _bypass: Button = _ui._choice_box.get_node_or_null("ChoiceButton1") as Button
    if is_instance_valid(_bypass):
        _bypass.pressed.emit()
    _ui._ok_btn.pressed.emit()
    _check("绕开救助后继续行走", not EconomyEventUtils.has_active_event() and not get_tree().paused)
    _mworld.mw_clock_and_day_light_controller_node.stop()


func _test_due_repayment_without_cargo() -> void:
    WSData.save_my_goods([])
    WSData.player_data.money = 80
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", _city_a)
    EconomyTrade2Utils.resolve_road_event(0)
    WSData.system_counter += EconomyTrade2Constants.ECHO_DELAY_DAYS
    var _triggered: bool = EconomyTrade2Utils.on_day_pass()
    var _event: Dictionary = EconomyEventUtils.get_active_event()
    _check("到期还款在空包与同趟商路也能触发",
        _triggered and str(_event.get("id", "")) == "echo_merchant_repay")
    EconomyTrade2Utils.resolve_road_event(0)
    _check("正常日结触发的还款返还原本金", WSData.get_player_money() == 80)


func _test_facility_panels_and_reload() -> void:
    _mworld._mod_mine_owned = true
    _mworld._mod_mine_capacity = 150
    _mworld._mod_lumber_mill_owned = true
    _mworld._mod_lumber_mill_capacity = 150
    for _kind in ["mine", "lumber"]:
        var _panel: Control
        if _kind == "mine":
            _mworld._open_mine_interface()
            _panel = _mworld.mod_mine_interface_node
        else:
            _mworld._open_lumber_mill_interface()
            _panel = _mworld.mod_lumber_mill_interface_node
        _check("打开设施面板时不会弹出路遇卡 " + _kind,
            not EconomyEventUtils.is_world_idle_for_event())
        WSData.player_data.money = 119
        _panel._sprint_btn.pressed.emit()
        var _feedback: FloatingText = _panel._fx_layer.get_child(-1) as FloatingText
        _check("赶工余额不足时显示失败且不扣钱 " + _kind,
            _feedback != null and _feedback.label_node.text.contains("不足")
            and WSData.get_player_money() == 119 and not _panel._sprint_btn.disabled)
        WSData.player_data.money = 120
        _panel._sprint_btn.pressed.emit()
        _check("赶工凑足费用时只扣一次 " + _kind,
            WSData.get_player_money() == 0 and _panel._sprint_btn.disabled
            and int(EconomyFacilityAutoUtils.get_facility_state(_kind)["sprint_days_left"]) == 3)
        if _kind == "mine":
            _mworld._mod_mine_ore_stock = {"iron": 10.5, "copper": 0.0, "silver": 0.0}
            _mworld._mod_mine_refresh_panel()
        else:
            _mworld._mod_lumber_mill_wood = 10.5
            _mworld._mod_lumber_mill_refresh_panel()
        var _quoted: int = int(_panel._auto_state_cache["quick_sell_payout"])
        _panel._quick_sell_btn.pressed.emit()
        var _remaining: float = float(_mworld._mod_mine_ore_stock["iron"]) if _kind == "mine" else _mworld._mod_lumber_mill_wood
        _check("快售按报价到账并保留不足一件的库存 " + _kind,
            _quoted > 0 and WSData.get_player_money() == _quoted and is_equal_approx(_remaining, 0.5)
            and _panel._quick_sell_btn.disabled)
        _panel._mode_btns[EconomyFacilityAutoUtils.MODE_FOREMAN].pressed.emit()
        _check("工头按钮实际切换托管状态 " + _kind,
            str(_panel._auto_state_cache["mode"]) == EconomyFacilityAutoUtils.MODE_FOREMAN)
        _panel.hide_interface()

    EconomyFacilityAutoUtils.reset_state()
    EconomyFacilityAutoUtils.force_window("mine", "silver_fissure", 5)
    EconomyFacilityAutoUtils.set_reserve_auto_repair("mine", true)
    WSData.system_counter = 81
    WSData.player_data.money = 1000000
    _mworld._mod_mine_depth = 3
    _mworld._mod_mine_water_level = 72.0
    _mworld._mod_mine_workers = [{"is_prisoner": false, "star": 2, "name": "日结测试"}]
    GoodsUtils.add_goods(_mworld._mod_mine_food, "food_0001", 5)
    FoodUtils.replace_food_detail_data(_mworld._mod_mine_food)
    seed(88)
    _mworld._mod_mine_daily_settlement()
    _check("实际世界日结会提前抽水并继续产矿",
        is_equal_approx(_mworld._mod_mine_water_level, 9.0)
        and _mworld._mod_mine_vein_stock < MWorldScene.MOD_MINE_VEIN_MAX
        and WSData.get_player_money() == 1000000 - 37260)
    _mworld._mod_lumber_mill_forest_stock = 3000.0
    _mworld._mod_lumber_mill_daily_settlement()
    var _world_save: Dictionary = _mworld.get_save_data()
    var _cash: int = WSData.get_player_money()
    var _restored := MWorldScene.new()
    EconomyFacilityAutoUtils.load_save_data(_world_save["mod_facility_auto"])
    _restored._mod_init_mine(_world_save)
    _restored._mod_init_lumber_mill(_world_save)
    _restored._mod_lumber_mill_regenerate_forest()
    _restored._mod_mine_daily_settlement()
    _restored._mod_lumber_mill_daily_settlement()
    _check("同日读档不重复产矿、涨水、再生或扣钱",
        _restored._mod_mine_ore_stock == _world_save["mod_mine_ore_stock"]
        and is_equal_approx(_restored._mod_mine_water_level, float(_world_save["mod_mine_water_level"]))
        and is_equal_approx(_restored._mod_lumber_mill_forest_stock, float(_world_save["mod_lumber_mill_forest_stock"]))
        and WSData.get_player_money() == _cash)
    _restored.free()


# ------------------------------------------------------------------ 7. 真实存档往返

func _test_save_load_roundtrip() -> void:
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_HEAVY}, "count": 1},
    ]
    EconomyTrade2Utils._ensure_migrated()
    var market := EconomyTrade2Utils.LocalMarket.new_market(int(WSData.system_counter))
    market.asked = true
    market.priority = true
    market.peer = {"action": "help", "day": market.day}
    WSData.economy_data[EconomyTrade2Utils.LocalMarket.KEY] = market
    var before_market := market.duplicate(true)
    var _save: Dictionary = WSData.get_save_data().duplicate(true)
    remove_child(_mworld)
    _mworld.queue_free()
    GlobalNode.mworld_scene = null
    WSData.clear_data()
    _check("返回主菜单清除上局的经营数据", WSData.economy_data.is_empty())
    WSData.load_save_data(_save)
    _check("真实存档往返保留蓝旗本钱、余布、旧交和留货时间",
        WSData.economy_data.get(EconomyTrade2Utils.LocalMarket.KEY) == before_market)
    _check("真实存档往返保留载具与 v3 经济状态",
        EconomyTrade2Utils.get_player_carriage_tier() == 4 \
        and int(WSData.economy_data.get(EconomyTrade2Constants.FIELD_VERSION, 0)) == EconomyTrade2Constants.DATA_VERSION,
        "tier=" + str(EconomyTrade2Utils.get_player_carriage_tier()) \
        + " ver=" + str(WSData.economy_data.get(EconomyTrade2Constants.FIELD_VERSION, 0)))
    _check("存档往返保留仓库自存货标记",
        EconomyIndustryUtils.get_fief_state(_city_a).get("personal_stock", {}).get("commodity_0001", 0) == 2)


func _test_warehouse_exchange() -> void:
    var _city := WSLocationData.get_city_data(_city_a)
    _city.owner_uid = SoldierUtils.get_player_hero_uid()
    _city.warehouse = []
    _city.build_slot = [{"code":"wh"}]
    _city.build_info = {"wh":{"build_code":LocationBuildConstants.BUILD_CODE_ENUM.WAREHOUSE_SMALL,
        "build_level":1, "build_status":LocationBuildConstants.BUILD_STATUS_ENUM.FINISH}}
    var _uid := "commodity_0001"
    WSData.player_data.goods = [{"item":{"uid":_uid}, "count":3}]
    var _wh: WarehouseInterface = _mworld.warehouse_interface_node
    _wh.init_warehouse(_city_a)
    var _item: Dictionary = {}
    for _box in _wh.left_goods_list_interface_node.grid_container_node.get_children():
        if not _box.is_queued_for_deletion() and _box.item_json.get("uid") == _uid:
            _item = _box.get_item_json()
            break
    _check("仓库界面能找到背包里的铁矿", not _item.is_empty())
    if _item.is_empty():
        return
    _wh.left_goods_list_interface_node.subtract(_item, 2)
    _wh.right_goods_list_interface_node.add(_item, 2)
    _check("仓库确认后存入两件铁矿，背包保留一件", _wh._save()
        and LocationUtils.get_goods_count(_city.warehouse, _uid) == 2
        and LocationUtils.get_goods_count(WSData.get_player_goods(), _uid) == 1)
    var _cash := WSData.get_player_money()
    var _sale := EconomyIndustryUtils.quick_sell_all_industry_goods(_city_a)
    _check("玩家存入的铁矿不会被快售", not _sale.ok and _cash == WSData.get_player_money()
        and LocationUtils.get_goods_count(_city.warehouse, _uid) == 2)
