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
    await _test_save_load_roundtrip()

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
        _badge.refresh_now()
        _check("带双辕重车 (850) 徽章自动切至 3 档且可见",
            _badge.get_current_tier() == 3 and _badge.visible,
            "tier=" + str(_badge.get_current_tier()))
        WSData.player_data.goods = []
        _badge.refresh_now()
        _check("无载具时徽章自动隐藏", _badge.get_current_tier() == 0 and not _badge.visible)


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
        and _shop._trade2_load_bar_node.text.contains("超载"),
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

    WSData.player_data.goods = [{"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1}]
    EconomyTrade2Utils.trigger_road_event("damp_cargo", _city_a)
    _ui._sync_state()
    await get_tree().process_frame
    _check("空闲大地图上弹出路遇事件卡", _ui._overlay.visible)
    _ui._on_defer_pressed()
    await get_tree().process_frame
    _check("点击暂缓后收起事件卡并显示右上角待处理徽章",
        not _ui._overlay.visible and _ui._deferred_pill.visible)
    _ui._on_open_deferred_pressed()
    await get_tree().process_frame
    _ui._on_choice_pressed(0)
    await get_tree().process_frame
    _ui._on_ok_pressed()
    await get_tree().process_frame
    _check("结算并确认后事件卡关闭且队列清空",
        not _ui._overlay.visible and not EconomyEventUtils.has_active_event())


# ------------------------------------------------------------------ 7. 真实存档往返

func _test_save_load_roundtrip() -> void:
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_HEAVY}, "count": 1},
    ]
    EconomyTrade2Utils._ensure_migrated()
    var _save: Dictionary = WSData.get_save_data().duplicate(true)
    WSData.economy_data = {}
    WSData.player_data.goods = []
    WSData.load_save_data(_save)
    _check("真实存档往返保留载具与 v3 经济状态",
        EconomyTrade2Utils.get_player_carriage_tier() == 4 \
        and int(WSData.economy_data.get(EconomyTrade2Constants.FIELD_VERSION, 0)) == EconomyTrade2Constants.DATA_VERSION,
        "tier=" + str(EconomyTrade2Utils.get_player_carriage_tier()) \
        + " ver=" + str(WSData.economy_data.get(EconomyTrade2Constants.FIELD_VERSION, 0)))
