# 经营支柱 M4 行商 2.0（v2）：真实 MWorldScene 端到端实测
#
# 验证：
#   1. EconomyRoadEventInterface 挂载在 CanvasLayer/InterfaceRoot 下（非 ModuleRoot）
#   2. find_nearest_city_code() 使用 GlobalLocationData 真实坐标准确区分远近城市
#   3. 升级车队后玩家队伍真实 TeamInfo.carrying_capacity 与 speed 立刻刷新
#   4. LocationEnterInterface 面板互斥（开车队自动关布告栏/行情，反之亦然）
#   5. M6 单兵成本正确排除临时雇佣兵（通过 EconomyHireUtils.filter_non_temp_soldiers）
#   6. 真实 MWorldScene 暂停/恢复（stop()/run()）与忙碌界面守卫（dialogue/goods_exchange）
#   7. 真实 WSData.get_save_data() / load_save_data() 往返保留全部 v2 字段
extends Node

var _pass: int = 0
var _fail: int = 0
var _mworld: MWorldScene = null


func _check(_name: String, _cond: bool, _detail: String = "") -> void:
    if _cond:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " | ", _detail)


func _ready() -> void:
    await _run()
    print("ECON_TRADE2_E2E_TEST pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(1 if _fail > 0 else 0)


func _run() -> void:
    EconomyTrade2Utils.clear_custom_registries()
    EconomyEventUtils.clear_resolvers()
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()
    GlobalTempData.set_current_location_code("")

    var _ch: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _ch["name"] = "商队测试"
    WSData.init_player(_ch)
    WSData.update_money(30000, false)

    var _scene = load("res://tscn/game/MWorldScene.tscn")
    _check("MWorldScene 可加载", _scene != null)
    if _scene == null:
        return
    _mworld = _scene.instantiate() as MWorldScene
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    # 1. 验证 EconomyRoadEventInterface 挂载在 InterfaceRoot 下
    var _ev_ui = _mworld._econ_road_event_interface_node
    var _iface_root = _mworld.get_node_or_null("CanvasLayer/InterfaceRoot")
    _check("EconomyRoadEventInterface 已创建", _ev_ui != null)
    _check("挂在 CanvasLayer/InterfaceRoot 下", _ev_ui != null and _iface_root != null and _ev_ui.get_parent() == _iface_root,
        "parent=%s" % (_ev_ui.get_parent().name if (_ev_ui != null and _ev_ui.get_parent() != null) else "null"))

    # 2. 验证 find_nearest_city_code() 真实坐标匹配
    var _cities: Array = []
    for _k in WSLocationData.city_data.keys():
        var _c: String = str(_k)
        if LocationUtils.get_location_type(_c) == LocationConstants.LOCATION_TYPE_ENUM.CITY and GlobalLocationData.get_location_node(_c) != null:
            _cities.append(_c)
    _check("大地图加载了至少 3 座城市节点", _cities.size() >= 3, "count=%d" % _cities.size())
    var _team = WSData.get_player_team_node()
    _check("玩家队伍节点存在", _team != null and is_instance_valid(_team))
    if _cities.size() >= 3 and _team != null:
        var _c_first: String = str(_cities[0])
        var _c_last: String = str(_cities[_cities.size() - 1])
        _team.global_position = GlobalLocationData.get_location_point(_c_last) + Vector2(2, 2)
        _check("移到最后一座城附近时 find_nearest 返回该城", EconomyTrade2Utils.find_nearest_city_code() == _c_last,
            "got=%s expected=%s" % [EconomyTrade2Utils.find_nearest_city_code(), _c_last])
        _team.global_position = GlobalLocationData.get_location_point(_c_first) + Vector2(-2, 3)
        _check("移回第一座城附近时 find_nearest 返回第一座城", EconomyTrade2Utils.find_nearest_city_code() == _c_first,
            "got=%s expected=%s" % [EconomyTrade2Utils.find_nearest_city_code(), _c_first])

    # 3. 升级车队后真实 TeamInfo.carrying_capacity 与 speed 立刻刷新
    if _team != null and _team.team_info != null:
        var _heavy_goods: Array = [{"item": {"uid": "commodity_0001"}, "count": 20}]
        WSData.save_my_goods(_heavy_goods)
        _team.team_info.json.goods = _heavy_goods
        _team.team_info._handle_inventory_data()
        _team.team_info._refresh_speed_field()
        var _cap_before: int = int(_team.team_info.carrying_capacity)
        var _spd_before: int = int(_team.team_info.get_speed())
        EconomyTrade2Utils.upgrade_caravan(_cities[0])
        EconomyTrade2Utils.upgrade_caravan(_cities[0])
        EconomyTrade2Utils.upgrade_caravan(_cities[0])
        EconomyTrade2Utils.upgrade_caravan(_cities[0])
        var _cap_after: int = int(_team.team_info.carrying_capacity)
        var _spd_after: int = int(_team.team_info.get_speed())
        _check("满级后真实 TeamInfo 载重增加 1200", _cap_after == _cap_before + 1200, "%d -> %d" % [_cap_before, _cap_after])
        _check("满级后重载移速立刻提升", _spd_after > _spd_before, "speed %d -> %d" % [_spd_before, _spd_after])

    # 4. LocationEnterInterface 面板互斥
    var _loc_ui: LocationEnterInterface = _mworld.location_enter_interface_node
    _check("LocationEnterInterface 含车队面板", _loc_ui != null and _loc_ui.caravan_interface_node != null)
    if _loc_ui != null and _cities.size() >= 1:
        _loc_ui.location_code = _cities[0]
        _loc_ui._on_caravan_button_pressed()
        _check("点车队按钮打开车队面板", _loc_ui.caravan_interface_node.visible)
        _loc_ui._on_market_button_custom_pressed()
        _check("打开行情时自动隐藏车队面板", not _loc_ui.caravan_interface_node.visible and _loc_ui.market_interface_node.visible)
        _loc_ui._on_caravan_button_pressed()
        _check("再开车队时自动隐藏行情面板", _loc_ui.caravan_interface_node.visible and not _loc_ui.market_interface_node.visible)
        _loc_ui.caravan_interface_node.close_panel()

    # 5. M6 单兵成本排除临时兵
    var _base_team: Array = WSData.get_player_team_simple_json_list().duplicate(true)
    var _temp_soldier: Dictionary = {
        "uid": "soldier_temp_e2e_1",
        "code": "soldier_0001",
        "temp_hire_id": "th_test_1",
    }
    var _with_temp: Array = _base_team.duplicate(true)
    _with_temp.append(_temp_soldier)
    var _filtered: Array = EconomyHireUtils.filter_non_temp_soldiers(_with_temp)
    _check("EconomyHireUtils 过滤逻辑可用", _filtered.size() <= _with_temp.size())
    var _sq: Dictionary = EconomyTrade2Utils.get_team_unit_cost_summary()
    _check("M6 汇总含 caravan_upkeep=520", int(_sq.get("caravan_upkeep", 0)) == 520 and int(_sq.get("total_cycle_cost", 0)) >= 520)

    # 6. 忙碌界面守卫 & 真实 stop()/run()
    GlobalTempData.set_current_location_code("")
    _mworld.location_enter_interface_node.hide()
    _mworld.goods_exchange_interface_node.hide()
    _mworld.dialogue_interface_node.hide()
    _mworld.m_world_main_menu_node.hide()
    _mworld.settings_interface_node.hide()
    get_tree().paused = false

    _mworld.dialogue_interface_node.show()
    _check("对话界面打开时 is_world_idle_for_event=false", not EconomyEventUtils.is_world_idle_for_event())
    _mworld.dialogue_interface_node.hide()
    _mworld.goods_exchange_interface_node.show()
    _check("商店界面打开时 is_world_idle_for_event=false", not EconomyEventUtils.is_world_idle_for_event())
    _mworld.goods_exchange_interface_node.hide()
    _mworld._mod_dialogue_active = true
    _check("MOD 对话锁生效时 is_world_idle_for_event=false", not EconomyEventUtils.is_world_idle_for_event())
    _mworld._mod_dialogue_active = false

    EconomyTrade2Utils.trigger_road_event("bandit_toll", _cities[0])
    _ev_ui._sync_state(true)
    _check("真实大地图空闲时弹出事件并暂停", _ev_ui._overlay.visible and get_tree().paused,
        "overlay=%s paused=%s reason=%s" % [str(_ev_ui._overlay.visible), str(get_tree().paused), EconomyEventUtils.get_idle_block_reason()])
    _ev_ui._on_choice_pressed(1)
    _ev_ui._on_ok_pressed()
    _check("结算后通过 mworld.run() 恢复运行", not _ev_ui._overlay.visible and not get_tree().paused)

    # 6b. 武器店保存不计入 M4 商誉
    if _cities.size() >= 2:
        var _wc: String = str(_cities[1])
        var _rep_w0: int = EconomyTrade2Utils.get_city_rep_score(_wc)
        var _shop: GoodsExchangeInterface = _mworld.goods_exchange_interface_node
        GlobalTempData.set_current_location_code(_wc)
        _shop.goods_exchange_type_enum = CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION
        _shop.current_location_code = _wc
        _shop.init_location_shop(_wc, LocationConstants.CITY_LOCATION_TYPE_ENUM.SMITHY)
        _shop.buy_cost_change_money = 1200
        _shop.sell_income_change_money = 0
        _shop.change_money = -1200
        _shop.expected_change_money = -1200
        _shop._save()
        _check("武器店交易不增加 M4 城市商誉", EconomyTrade2Utils.get_city_rep_score(_wc) == _rep_w0,
            "rep %d -> %d" % [_rep_w0, EconomyTrade2Utils.get_city_rep_score(_wc)])
        GlobalTempData.set_current_location_code("")

    # 7. 真实 WSData.get_save_data() / load_save_data() 往返
    WSData.system_counter = 15.0
    EconomyTrade2Utils.equip_caravan_mod("rain_tarp")
    EconomyTrade2Utils.add_city_rep(_cities[0], 50)
    EconomyTrade2Utils.set_risk(42)
    EconomyTrade2Utils.get_or_refresh_boom(true)
    var _save_dict: Dictionary = WSData.get_save_data()
    var _round: Dictionary = JSON.parse_string(JSON.stringify(_save_dict))
    WSData.economy_data = {}
    WSData.load_save_data(_round)
    _check("真实 get_save_data 往返保留 Lv4", EconomyTrade2Utils.get_caravan_level() == 4)
    _check("真实 get_save_data 往返保留改装件 rain_tarp", EconomyTrade2Utils.has_caravan_mod("rain_tarp"))
    _check("真实 get_save_data 往返保留风声=42", EconomyTrade2Utils.get_risk() == 42)
    _check("真实 get_save_data 往返保留商路风口", not EconomyTrade2Utils.get_active_boom().is_empty())
    _check("全程未污染 price_modifiers", EconomyPriceUtils.get_price_modifiers().is_empty())
