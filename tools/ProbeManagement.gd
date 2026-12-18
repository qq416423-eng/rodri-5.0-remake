# Godot 4.3 --headless --fixed-fps 60 res://tools/ProbeManagement.tscn
# 使用独立的 XDG_DATA_HOME。复用行商测试的断言，使用默认初始钱和背包。
extends "res://gd/test/EconTrade2E2ETest.gd"

const BUY_DIALOGUE = preload("res://gd/game/dialogue/ModBuyVillageDialogue.gd")


func _settle() -> void:
    for frame in 5:
        await get_tree().process_frame


func _tap(button: Control) -> void:
    var pos := button.get_screen_transform() * (button.size * 0.5)
    for pressed in [true, false]:
        var touch := InputEventScreenTouch.new()
        touch.position = pos
        touch.pressed = pressed
        Input.parse_input_event(touch)
        await get_tree().process_frame
    await _settle()


func _layout(enter: LocationEnterInterface) -> void:
    var panel := enter.location_info_panel_node
    var occupied: Array[Rect2] = []
    _check("据点背景存在", enter.current_node.get_node("BackgroundRoot/PlanformPic").texture != null)
    if panel._trade_note.is_visible_in_tree():
        occupied.append(panel._trade_note.get_global_rect())
    for control in [panel.specialty_line_node, panel.merchant_rep_line_node,
            enter.location_build_summary_list_node.get_node("PanelContainer"), enter.get_node("ButtonRoot/CloseButton")]:
        if control.is_visible_in_tree():
            occupied.append(control.get_global_rect())
    for button in [enter.market_button_node, enter.build_button_node, enter.industry_button_node,
            enter.build_button_right_node, enter.gift_button_node, enter.bounty_button_node]:
        if not button.is_visible_in_tree():
            continue
        var box: Rect2 = button.get_global_rect().merge(button.name_node.get_global_rect())
        var clear := get_viewport().get_visible_rect().encloses(box)
        clear = clear and button.get_global_rect().encloses(button.name_node.get_global_rect())
        for other in occupied:
            clear = clear and not box.intersects(other)
        _check("入口及标题无重叠 " + button.name, clear, str(box))
        occupied.append(box)


func _plans(ui: EconomyIndustryInterface, code: String) -> void:
    var state := EconomyIndustryUtils.get_fief_state(code)
    var cash := WSData.get_player_money()
    var before := state.duplicate(true)
    await _tap(ui._plan_btn)
    _check("触摸打开方案", is_instance_valid(ui._dialog))
    if not is_instance_valid(ui._dialog):
        return
    await _tap(ui._dialog.find_child("Cancel", true, false))
    _check("返回未改变派工、库存或现金", state == before and WSData.get_player_money() == cash and ui._dialog == null)
    for key in ["food", "mine_focus", "rest_recover", "balanced"]:
        var preview := EconomyIndustryUtils.preview_preset(code, key)
        await _tap(ui._plan_btn)
        if not is_instance_valid(ui._dialog):
            _check("方案能再次打开", false)
            return
        await _tap(ui._dialog.find_child("Plan_" + key, true, false))
        _check("采用方案与预览一致 " + key, ui._dialog == null and ui._last_preview.chains == preview.chains and ui._last_preview.daily_upkeep == preview.daily_upkeep and ui._last_preview.happiness_delta == preview.happiness_delta)
    _check("切换方案无扣款", cash == WSData.get_player_money())


func _sales(ui: EconomyIndustryInterface, code: String) -> void:
    var state := EconomyIndustryUtils.get_fief_state(code)
    var cash := WSData.get_player_money()
    state.yard = {"food_0001":2, "food_0005":2, "commodity_0013":2, "commodity_0014":2, "commodity_0001":2, "commodity_0002":2}
    var private_stock: Array = []
    GoodsUtils.add_goods(private_stock, "commodity_0001", 5)
    EconomyIndustryUtils.record_warehouse_exchange(code, private_stock)
    WSLocationData.save_warehouse_data(code, private_stock)
    ui._refresh_ui(false)
    await _settle()
    await _tap(ui._quick_sell_btn)
    _check("触摸打开报价", is_instance_valid(ui._dialog))
    if not is_instance_valid(ui._dialog):
        return
    await _tap(ui._dialog.find_child("Cancel", true, false))
    _check("取消卖货不动货款", WSData.get_player_money() == cash and ui._dialog == null and state.yard.size() == 6)
    await _tap(ui._quick_sell_btn)
    state.yard["commodity_0013"] = 1
    await _tap(ui._dialog.find_child("SellAll", true, false))
    _check("报价失效不交易", WSData.get_player_money() == cash and state.yard.size() == 6)
    for action in ["Sell_commodity_0002", "KeepFood", "SellAll"]:
        var quote := EconomyIndustryUtils.get_sellable_industry_summary(code)
        await _tap(ui._quick_sell_btn)
        var btn: Button = ui._dialog.find_child(action, true, false)
        _check("可操作 " + action, btn != null)
        if not btn:
            return
        await _tap(btn)
        var left := EconomyIndustryUtils.get_sellable_industry_summary(code)
        cash += int(quote.est_value) - int(left.est_value)
        _check("实收与报价一致 " + action, cash == WSData.get_player_money())
        if action == "KeepFood":
            _check("只卖材料，保留面包和苹果", state.yard == {"food_0001":2, "food_0005":2})
        if action.begins_with("Sell_"):
            _check("只卖指定商品", not state.yard.has("commodity_0002") and state.yard.size() == 5)
    _check("个人物品受保护，卖完不能重复卖", ui._quick_sell_btn.disabled and LocationUtils.get_goods_count(WSLocationData.get_location_warehouse_json(code), "commodity_0001") == 5)


func _fresh_start() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()
    var character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    character.name = "新手"
    WSData.init_player(character)
    _mworld = load("res://tscn/game/MWorldScene.tscn").instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await _settle()
    _mworld.mw_clock_and_day_light_controller_node.stop()
    _mworld._hide_button_module_root()


func _visit(enter: LocationEnterInterface, code: String) -> void:
    _mworld.choose_location_node = GlobalLocationData.get_location_node(code)
    GlobalTempData.set_current_location_code(code)
    enter.init(_mworld.choose_location_node)
    _mworld.choose_location_node.refresh_goods_and_money_and_recruit()
    enter.show()
    await _settle()
    for resolution in [Vector2i(1280,720), Vector2i(1600,720), Vector2i(1408,704)]:
        get_window().size = resolution
        await _settle()
        _layout(enter)


func _check_market(enter: LocationEnterInterface) -> void:
    var market := enter.market_interface_node
    var money: int = WSData.get_player_money()
    var bag: Array = WSData.player_data.goods.duplicate(true)
    await _tap(enter.market_button_node)
    _check("行情可点开并暂停普通消息", market.visible and not GlobalMessageInterface.message_root_node.visible)
    _check("没有领地也有买卖指引", market._example_tip.text.length() > 0)
    var shelf: Array = WSLocationData.get_city_data(enter.location_code).goods_grocery
    var prices_match := true
    _mworld.goods_exchange_interface_node.current_location_code = enter.location_code
    _mworld.goods_exchange_interface_node.location_type_enum = LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY
    _mworld.goods_exchange_interface_node._handle_temp_grocery_price_info()
    for item in market._examples:
        var price: int = GoodsUtils.get_json_by_simple_json({"uid":item.uid, "commodity_price_ratio":GlobalTempData.get_commodity_price_ratio(item.uid)}).price
        prices_match = prices_match and item.cost == price and LocationUtils.get_goods_count(shelf, item.uid) > 0
    _check("逐件核对本地进货价与库存", prices_match, str(market._examples))
    if market._next_goods.visible:
        var first := market._example_title.text
        await _tap(market._next_goods)
        _check("换货试算", first != market._example_title.text)
    _check("试算不改钱和背包", money == WSData.get_player_money() and bag == WSData.player_data.goods)
    var recent := {"day":27, "price":60}
    _check("过期高价不挤掉新消息", market.pick_best_sell_entry([{"day":1, "price":200},recent], 30) == recent)
    market.close_panel()
    await _settle()
    _check("行情退出恢复消息", GlobalMessageInterface.message_root_node.visible)


func _ready() -> void:
    await _fresh_start()
    var enter: LocationEnterInterface = _mworld.location_enter_interface_node
    _check("新档没有领地", EconomyIndustryUtils.get_player_fief_count() == 0)
    for code in ["MWCity0001", "MWVillage0001"]:
        await _visit(enter, code)
        _check("普通访客无建造和产业权限", not enter.build_button_node.visible and not enter.industry_button_node.visible)
        enter._on_industry_button_pressed()
        _check("直接调用不能越权进入产业", not enter.industry_interface_node.visible)
        if enter.market_button_node.visible:
            await _check_market(enter)
        await _tap(enter.bounty_button_node)
        _check("点悬赏令打开布告栏", enter.bounty_board_interface_node.visible)
        enter.bounty_board_interface_node._on_close_button_pressed()
        await _settle()
        if code == "MWCity0001":
            _check("城里有货可试算", not enter.market_interface_node._examples.is_empty())
            enter.shop_interface_node.open(code)
            await _settle()
            _check("货铺不被消息遮挡", not GlobalMessageInterface.message_root_node.visible)
            enter.shop_interface_node.close_panel()
            await _settle()
            _check("退出货铺恢复消息", GlobalMessageInterface.message_root_node.visible)
        enter.chide()
        await _settle()
    # 从这里开始模拟入国和足够资金，使用实际国王对话的购买逻辑取得村庄。
    var country := WSCountryData.COUNTRY_NAME_ENUM.DORDAR
    SoldierUtils.get_player_hero_json().belong_country = country
    var king: String = GlobalCountryData.get_king_uid_by_country_code(country)
    var villages := BUY_DIALOGUE.get_buy_candidate_list(country, king)
    _check("本国存在可购村庄", not villages.is_empty())
    if not villages.is_empty():
        var code: String = villages[0]
        WSData.player_data.money = EconomyFiefConstants.get_buy_price(code) + 5000
        _check("通过买村逻辑获得经营权", DialogueCustomUtils.mod_buy_village_buy(code, country, king) and EconomyIndustryUtils.is_player_fief(code))
        await _visit(enter, code)
        _check("买下村庄就能派工", enter.industry_button_node.visible)
        for special in [false, true]:
            await _tap(enter.build_button_right_node if special else enter.build_button_node)
            _check("建造入口互不串页 " + str(special), enter.location_build_interface_node.visible and GlobalTempData.mod_prison_build_mode == special)
            enter.location_build_interface_node._on_close_button_pressed()
            await _settle()
        _check("关闭退出特殊建造", not GlobalTempData.mod_prison_build_mode)
        enter.market_button_node.hide()
        enter._layout_location_actions()
        _layout(enter)
        enter.chide()
        await _settle()
        # 模拟已建好仓库，检查按钮最多时的布局、混存和快售。
        var town := WSLocationData.get_city_data(code)
        town.build_slot = [{"code":"wh"}]
        town.build_info = {"wh":{"build_code":LocationBuildConstants.BUILD_CODE_ENUM.WAREHOUSE_SMALL,"build_level":1,"build_status":LocationBuildConstants.BUILD_STATUS_ENUM.FINISH}}
        await _visit(enter, code)
        await _tap(enter.industry_button_node)
        var ui := enter.industry_interface_node
        _check("进入产业，暂停普通消息", ui.visible and not GlobalMessageInterface.message_root_node.visible)
        if ui.visible:
            await _plans(ui, code)
            await _sales(ui, code)
            ui._on_close_pressed()
        enter.chide()
        await _settle()
        _check("离开恢复消息", GlobalMessageInterface.message_root_node.visible and GlobalMessageInterface.message_root_node.offset_left == 16.0)
    for kind in ["mine", "lumber"]:
        var panel
        if kind == "mine":
            _mworld._mod_mine_owned = true
            _mworld._mod_mine_capacity = 150
            _mworld._open_mine_interface()
            panel = _mworld.mod_mine_interface_node
        else:
            _mworld._mod_lumber_mill_owned = true
            _mworld._mod_lumber_mill_capacity = 150
            _mworld._open_lumber_mill_interface()
            panel = _mworld.mod_lumber_mill_interface_node
        await _settle()
        _check("空场提示派工 " + kind, panel._warn_lbl.text.contains("管理工人"))
        await _tap(panel._detail_toggle_btn)
        _check("能看详情 " + kind, panel._detail_panel.is_visible_in_tree())
        panel.hide_interface()
        _check("关闭后恢复通知 " + kind, GlobalMessageInterface.message_root_node.visible)
    print("MANAGEMENT_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)
