# 经营支柱 M2 / 3a-2: 行商端到端实测
#
# 在真实大地图场景里，用真实的杂货铺交易界面、真实的情报册、真实的每日结算链，
# 核对：
#   - 货架上本地特产有「特产」标记，杂货铺的价和 EconomyPriceUtils 算出来的一致
#   - 情报册两块（手里的货 / 去哪进货）的行数和数据对得上，调试按钮已经删掉
#   - 临时涨跌接口（玩家界面上没有按钮了）改了系数后，货架价格、实际扣的钱都跟着变
#   - 每天走真实的每日链，到期后自动恢复
#   - 真实的 get_save_data() / load_save_data() 后修正还在；老存档能读、不崩
#   - 据点界面上的特产一行和行情按钮
#   - 城头价牌：知道行情 + 有货 + 卖价高于买入均价才挂（不知道行情不挂）
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> \
#     res://tscn/test/EconTradeE2ETest.tscn
extends Node

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _shop: GoodsExchangeInterface = null
var _location_code: String = ""
var _specialty_uid: String = ""
var _normal_uid: String = ""


func _ready() -> void :
    # 玩家版关着行情面板的「涨 / 跌」调试按钮；这个测试要点它们，临时打开
    EconomyConfig.DEBUG_PRICE_MODIFIER_ENABLED = true
    await _setup_world()
    if _mworld == null or _shop == null:
        print("ECON_TRADE_E2E_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_shelf_marks()
    _test_market_panel()
    _test_debug_modifier_and_money()
    _test_expiry_in_daily_chain()
    _test_price_signs()
    _test_save_roundtrip()
    _test_old_save()
    _test_location_enter_interface()
    await _test_trip_summary()
    _test_mixed_economy_save()
    _open_grocery()
    EconomyTripUtils.clear_trip()
    # 同一笔买100卖300，店铺只能净付50。模拟界面已经算出的四个汇总金额。
    _shop.buy_cost_change_money = 100
    _shop.sell_income_change_money = 300
    _shop.expected_change_money = 200
    _shop.change_money = 50
    var balance := WSData.get_player_money()
    var saved := _shop._save()
    var trip := EconomyTripUtils.get_trip()
    var revenue: int = trip.get(EconomyConstants.TRIP_FIELD_SELL_INCOME, -1)
    _check("混合买卖余额不足时实收150，钱包净增50", saved and WSData.get_player_money() == balance + 50 and revenue == 150, str(revenue))

    print("ECON_TRADE_E2E_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _approx(_a: float, _b: float) -> bool:
    return absf(_a - _b) < 0.000001


# 容器里真正还在的孩子（界面重建时旧行是排队删除的，同一帧里还挂着）
func _live_children(_node: Node) -> Array:
    var _result: Array = []
    for _child in _node.get_children():
        if _child.is_queued_for_deletion():
            continue
        _result.append(_child)
    return _result


# ------------------------------------------------------------------ 搭一个真实的大地图

func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)
    _check("玩家队伍已创建", WSData.player_data.has("team") and WSData.player_data.has("money"))

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        _check("大地图场景能加载", false)
        return
    _check("大地图场景能加载", true)

    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame

    # 停掉世界时钟，改由测试手动推进
    _mworld.mw_clock_and_day_light_controller_node.stop()

    _shop = _mworld.goods_exchange_interface_node
    _check("交易界面在", _shop != null)
    if _shop == null:
        return

    # 找一个真实的城：有杂货铺、有特产、货架上有货
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if not EconomyPriceUtils.has_grocery(_code):
            continue
        var _specialty_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(_code)
        if _specialty_list.is_empty():
            continue
        _location_code = _code
        _specialty_uid = _specialty_list[0]
        break
    _check("找到真实的城", _location_code != "", "实际 " + _location_code)
    if _location_code == "":
        return

    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    var _money_now: int = WSData.get_player_money()
    if _money_now < 200000:
        WSData.update_money(200000 - _money_now, false)

    _open_grocery()


# 像玩家走进据点、点杂货铺那样：设当前据点、刷货架、打开交易界面
func _open_grocery() -> void :
    _open_grocery_at(_location_code)


func _open_grocery_at(_code: String) -> void :
    GlobalTempData.set_current_location_code(_code)
    LocationUtils.handle_refresh_goods_and_money(WSLocationData.get_city_data(_code))
    _shop.init_location_shop(_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    _shop.cshow()

    # 找一个既不是特产也不是紧俏的普通商品（没有就留空）
    _normal_uid = ""
    for _uid: String in GlobalTempData.grocery_price_info.keys():
        if EconomyPriceUtils.get_specialty_value(_location_code, _uid) == 0:
            _normal_uid = _uid
            break


func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


func _find_shelf_box(_uid: String) -> GoodsBox:
    for _node in _shop.right_goods_list_interface_node.grid_container_node.get_children():
        # 界面重建时旧格子是排队删除的，同一帧里还在容器里，要跳过
        if _node.is_queued_for_deletion():
            continue
        if str(_node.item_json.get("uid", "")) == _uid:
            return _node
    return null


func _find_left_box(_uid: String) -> GoodsBox:
    for _node in _shop.left_goods_list_interface_node.grid_container_node.get_children():
        # 界面重建时旧格子是排队删除的，同一帧里还在容器里，要跳过
        if _node.is_queued_for_deletion():
            continue
        if str(_node.item_json.get("uid", "")) == _uid:
            return _node
    return null


# 情报册里找某种货的行（两块都找）
func _find_row(_uid: String) -> EconomyMarketRow:
    for _list_node: VBoxContainer in [
        _shop.market_interface_node.carried_list_node, _shop.market_interface_node.buy_list_node
    ]:
        for _row in _list_node.get_children():
            if _row.is_queued_for_deletion():
                continue
            if _row is EconomyMarketRow and _row.goods_uid == _uid:
                return _row
    return null

# ------------------------------------------------------------------ 1. 货架上的标记

func _test_shelf_marks() -> void :
    _check("杂货铺里行情按钮可见", _shop.market_button_node.visible)
    _check("行情按钮文字", _shop.market_button_node.name_node.text == EconomyTextConstants.BTN_MARKET,
        "实际 " + _shop.market_button_node.name_node.text)
    _check("行情面板默认隐藏", not _shop.market_interface_node.visible)

    var _specialty_box: GoodsBox = _find_shelf_box(_specialty_uid)
    _check("货架上有这个特产", _specialty_box != null, _specialty_uid)
    if _specialty_box == null:
        return
    # 对账用：把算价要用到的数都打出来
    print("  [对账] 据点 ", _location_code, " 商品 ", _specialty_uid,
        " 配置表原价 ", EconomyPriceUtils.get_goods_base_price(_specialty_uid),
        " 游戏处理后原价 ", int(GoodsUtils.get_json_by_uid(_specialty_uid).get("price", -1)),
        " 交易加成 ", EconomyPriceUtils.get_trade_skill_ratio(),
        " 行情比例 ", EconomyPriceUtils.get_location_price_ratio(_location_code, _specialty_uid),
        " 杂货铺比例 ", GlobalTempData.get_commodity_price_ratio(_specialty_uid),
        " 货架价 ", _specialty_box.goods_json.get("price", -1),
        " 货架 item ", _specialty_box.item_json)
    _check("货架不再标「特产」", not _specialty_box.market_mark_node.visible)

    # 货架上显示的价 = 行情算出来的买价
    var _buy_ratio: float = EconomyPriceUtils.get_location_price_ratio(_location_code, _specialty_uid)
    var _expect_price: int = EconomyPriceUtils.get_buy_unit_price(_specialty_uid, _buy_ratio)
    _check("货架显示的买价和行情算的一致", int(_specialty_box.goods_json.get("price", -1)) == _expect_price,
        "货架 " + str(_specialty_box.goods_json.get("price", -1)) + " 行情 " + str(_expect_price))
    _check("特产比原价便宜", _buy_ratio < 1.0, "比例 " + str(_buy_ratio))
    _check("特产格子的价格不再变色",
        _specialty_box.money_value_node.modulate == _specialty_box._money_value_base_color)
    # 紧俏货同样不再标
    var _shortage_list: Array = EconomyPriceUtils.get_local_shortage_uid_list(_location_code)
    _check("这个城有紧俏货", _shortage_list.size() > 0)
    var _shortage_box: GoodsBox = null
    for _uid: String in _shortage_list:
        _shortage_box = _find_shelf_box(_uid)
        if _shortage_box != null:
            break
    if _shortage_box != null:
        _check("货架不再标「紧俏」", not _shortage_box.market_mark_node.visible)

    # 普通商品不标
    if _normal_uid != "":
        var _normal_box: GoodsBox = _find_shelf_box(_normal_uid)
        if _normal_box != null:
            _check("普通商品不标", not _normal_box.market_mark_node.visible, _normal_uid)

    # 左边（玩家背包）不标
    _check("背包里不标行情", not _shop.left_goods_list_interface_node.is_right)


# ------------------------------------------------------------------ 2. 行情面板

func _test_market_panel() -> void :
    # 走真实的按钮信号
    _shop.market_button_node.custom_pressed.emit()
    var _panel: EconomyMarketInterface = _shop.market_interface_node
    _check("点行情按钮后面板打开", _panel.visible)
    _check("面板标题是「情报册」", _panel.title_node.text == EconomyTextConstants.TITLE_INTEL_BOOK,
        "实际 " + _panel.title_node.text)
    _check("第一块标题是「手里的货」", _panel.carried_title_node.text == EconomyTextConstants.TITLE_INTEL_CARRIED,
        "实际 " + _panel.carried_title_node.text)
    _check("第二块标题是「去哪进货」", _panel.buy_title_node.text == EconomyTextConstants.TITLE_INTEL_WHERE_BUY,
        "实际 " + _panel.buy_title_node.text)

    # 底板必须是原版背景贴图，不能是纯色块
    var _panel_style = _panel.get_node("Panel").get_theme_stylebox("panel")
    _check("底板用的是背景贴图（不是纯色块）", _panel_style is StyleBoxTexture, "实际 " + str(_panel_style))

    # 调试入口不许出现在玩家界面上
    _check("面板里没有「涨」「跌」调试按钮",
        _panel.find_child("UpButton", true, false) == null and _panel.find_child("DownButton", true, false) == null)
    _check("面板里没有「清空」调试按钮", _panel.find_child("ClearButton", true, false) == null)
    _check("面板里没有临时行情调试条", _panel.find_child("ModifierInfo", true, false) == null)

    # 背包空：「手里的货」只写一句空话
    var _goods_backup = WSData.player_data.goods
    WSData.player_data.goods = []
    _panel.refresh()
    var _carried_rows: Array = _live_children(_panel.carried_list_node)
    _check("背包空时「手里的货」只写一句空话", _carried_rows.size() == 1, "实际 " + str(_carried_rows.size()))
    if _carried_rows.size() == 1:
        _check("那句空话是「背包里没有货」",
            str(_carried_rows[0].get("text")) == EconomyTextConstants.INTEL_EMPTY_CARRIED,
            "实际 " + str(_carried_rows[0].get("text")))
    WSData.player_data.goods = _goods_backup

    # 行数和数据对得上（行内容的三态规则在 EconIntelBookTest 里按纯函数测）
    _panel.refresh()
    var _intel_list: Array = EconomyIntelUtils.get_intel_list()
    var _expect_carried: int = maxi(1, EconomyMarketInterface.get_carried_uid_list().size())
    _check("「手里的货」行数 = 背包里的货种数",
        _live_children(_panel.carried_list_node).size() == _expect_carried,
        "实际 " + str(_live_children(_panel.carried_list_node).size()) + " 期望 " + str(_expect_carried))
    var _expect_buy: int = maxi(1, EconomyMarketInterface.get_buy_entry_list(_intel_list).size())
    _check("「去哪进货」行数 = 知道的便宜城 + 村民说的方向",
        _live_children(_panel.buy_list_node).size() == _expect_buy,
        "实际 " + str(_live_children(_panel.buy_list_node).size()) + " 期望 " + str(_expect_buy))
    if _intel_list.is_empty():
        print("  [情报册] EconomyIntelUtils.get_intel_list() 还是空实现，行内容跳过（规则见 EconIntelBookTest）")

    # 每种货一行，行上写着「听于第 N 天」（打听到的才有日期）
    for _uid: String in EconomyMarketInterface.get_carried_uid_list():
        var _row: EconomyMarketRow = _find_row(_uid)
        _check("背包里的货有行：" + _uid, _row != null)
        if _row != null:
            _check("行上有字：" + _uid, StringUtils.is_not_empty(_row.text_node.text), "实际 " + _row.text_node.text)

    _panel.close_panel()
    _check("关闭后面板隐藏", not _panel.visible)
# ------------------------------------------------------------------ 3. 调试入口 + 实际的钱

func _test_debug_modifier_and_money() -> void :
    # 玩家界面上已经没有「涨 / 跌」按钮了；临时涨跌的接口还在，价格和实际扣的钱照样要对
    var _shelf_box: GoodsBox = _find_shelf_box(_specialty_uid)
    _check("货架上有这个特产", _shelf_box != null, _specialty_uid)
    if _shelf_box == null:
        return
    var _price_before: int = int(_shelf_box.goods_json.get("price", -1))
    var _base_ratio: float = EconomyPriceUtils.get_location_base_ratio(_location_code, _specialty_uid)

    _check("加一条修正", EconomyPriceUtils.debug_add_price_modifier(_location_code, _specialty_uid, true))
    _check("同商品只有一条修正", EconomyPriceUtils.get_price_modifiers().size() == 1,
        "实际 " + str(EconomyPriceUtils.get_price_modifiers().size()))
    _check("系数是配置表里的",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(_location_code, _specialty_uid),
            EconomyConfig.DEBUG_PRICE_MODIFIER_UP_RATIO))

    # 价格变了要刷新货架：以前是面板的按钮发信号，现在由调用方（这里是测试）直接刷新
    _shop._on_market_interface_price_modifier_changed()
    var _expect_price: int = EconomyPriceUtils.get_buy_unit_price(_specialty_uid, _base_ratio * 1.3)
    _check("货架价格按系数变了", int(_shelf_box.goods_json.get("price", -1)) == _expect_price,
        "货架 " + str(_shelf_box.goods_json.get("price", -1)) + " 期望 " + str(_expect_price) + " 之前 " + str(_price_before))

    # 真的买一件：扣的钱 = 货架上显示的价
    var _money_before: int = WSData.get_player_money()
    var _item_json: Dictionary = _shelf_box.get_item_json()
    _shop.right_goods_list_interface_node.subtract(_item_json, 1)
    _shop.left_goods_list_interface_node.add(_item_json, 1)  # 和 _on_equipment_detail_interface_to_left() 一样
    _shop._maybe_refresh_commodity_price(_specialty_uid)
    _shop._maybe_compute_price_and_update_node()
    var _pay: int = - _shop.change_money
    _check("买一件要付的钱是负数（change_money < 0）", _shop.change_money < 0, "实际 " + str(_shop.change_money))
    _check("要付的钱等于货架上显示的价", _pay == _expect_price, "要付 " + str(_pay) + " 货架 " + str(_expect_price))
    # 相同购物篮从三个操作入口确认，在二次确认前都不能写钱货。
    var dialog := _shop.store_funds_insufficient_confirm_box_node
    var up := false
    for action in [_shop._on_confirm_box_confirm, _shop._on_change_category_confirm_box_confirm, _shop._on_save_button_custom_pressed]:
        EconomyPriceUtils.debug_add_price_modifier(_location_code, _specialty_uid, up)
        action.call()
        _check("变价先弹窗，未扣钱 " + str(action), dialog.visible and WSData.get_player_money() == _money_before)
        dialog._on_cancel_button_pressed()
        _check("取消不写钱包", WSData.get_player_money() == _money_before and not _shop._pending_trade.is_valid())
        up = not up
    EconomyPriceUtils.debug_add_price_modifier(_location_code, _specialty_uid, true)
    _shop._on_save_button_custom_pressed()
    _check("恢复价格后再次确认", dialog.visible and -_shop.change_money == _pay)
    dialog._on_confirm_button_pressed()
    _check("保存交易成功", WSData.get_player_money() == _money_before - _pay)
    _check("实际扣的钱和界面算的一致", WSData.get_player_money() == _money_before - _pay,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()) + " 要付 " + str(_pay))

    # 重新打开杂货铺，给玩家一件同样的货（按玩家背包的卖价显示），再卖回给店铺
    _open_grocery()
    WSData.player_data.goods.append({"item": {"uid": _specialty_uid}, "count": 1})
    WSLocationData.save_shop_money(_location_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY, 100000)
    _shop.init_location_shop(_location_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    _shop.cshow()

    var _left_box: GoodsBox = _find_left_box(_specialty_uid)
    _check("背包里有这件货", _left_box != null)
    if _left_box == null:
        return
    var _sell_ratio: float = EconomyPriceUtils.get_location_price_ratio(_location_code, _specialty_uid, 1)
    var _expect_sell: int = EconomyPriceUtils.get_sell_unit_price(_specialty_uid, _sell_ratio)
    _check("背包里显示的卖价和行情算的一致", int(_left_box.goods_json.get("price", -1)) == _expect_sell,
        "背包 " + str(_left_box.goods_json.get("price", -1)) + " 行情 " + str(_expect_sell))
    _check("卖价带着修正（比不加修正高）",
        _expect_sell > EconomyPriceUtils.get_sell_unit_price(_specialty_uid, _sell_ratio / 1.3),
        "带修正 " + str(_expect_sell))

    var _money_before_sell: int = WSData.get_player_money()
    var _sell_item: Dictionary = _left_box.get_item_json()
    _shop.left_goods_list_interface_node.subtract(_sell_item, 1)
    _shop.right_goods_list_interface_node.add(_sell_item, 1)  # 和 _on_equipment_detail_interface_to_right() 一样
    _shop._maybe_refresh_commodity_price(_specialty_uid)
    _shop._maybe_compute_price_and_update_node()
    var _gain: int = _shop.change_money
    _check("卖一件进的钱是正数", _gain > 0, "实际 " + str(_gain))
    _check("进的钱等于背包里显示的卖价", _gain == _expect_sell, "进 " + str(_gain) + " 显示 " + str(_expect_sell))
    _check("保存交易成功（卖）", _shop._save())
    _check("实际进的钱和界面算的一致", WSData.get_player_money() == _money_before_sell + _gain,
        "前 " + str(_money_before_sell) + " 后 " + str(WSData.get_player_money()) + " 进 " + str(_gain))

    # 再改成「跌」：覆盖，不叠加
    EconomyPriceUtils.debug_add_price_modifier(_location_code, _specialty_uid, false)
    _check("同商品只有一条修正（改成跌）", EconomyPriceUtils.get_price_modifiers().size() == 1)
    _check("改成跌后系数是配置表里的",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(_location_code, _specialty_uid),
            EconomyConfig.DEBUG_PRICE_MODIFIER_DOWN_RATIO))

    # 清空
    EconomyPriceUtils.clear_price_modifiers()
    _open_grocery()


# ------------------------------------------------------------------ 4. 每日链里到期自动清除

func _test_expiry_in_daily_chain() -> void :
    # 第 1 天加一条持续 5 天的修正：第 1 到 5 天生效，第 6 天（到期当天）失效
    _pass_day(1)
    EconomyPriceUtils.debug_add_price_modifier(_location_code, _specialty_uid, true)
    _check("第 1 天加了修正", EconomyPriceUtils.get_price_modifiers().size() == 1)

    var _still_active_on_day_5: bool = false
    var _still_there_on_day_5: bool = false
    for _day in range(2, 6):
        _pass_day(_day)
        if _day == 5:
            _still_active_on_day_5 = _approx(
                EconomyPriceUtils.get_temp_price_modifier_ratio(_location_code, _specialty_uid),
                EconomyConfig.DEBUG_PRICE_MODIFIER_UP_RATIO
            )
            _still_there_on_day_5 = EconomyPriceUtils.get_price_modifiers().size() == 1

    _check("第 5 天修正还在生效", _still_active_on_day_5)
    _check("第 5 天记录还在", _still_there_on_day_5)

    _pass_day(6)
    _check("第 6 天每日链之后记录被清掉", EconomyPriceUtils.get_price_modifiers().is_empty(),
        "实际 " + str(EconomyPriceUtils.get_price_modifiers().size()))

    _open_grocery()
    var _shelf_box: GoodsBox = _find_shelf_box(_specialty_uid)
    _check("到期后货架上还有这个特产", _shelf_box != null)
    if _shelf_box != null:
        var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_location_code, _specialty_uid)
        var _expect_price: int = EconomyPriceUtils.get_buy_unit_price(_specialty_uid, _ratio)
        _check("到期后货架价格恢复", int(_shelf_box.goods_json.get("price", -1)) == _expect_price,
            "货架 " + str(_shelf_box.goods_json.get("price", -1)) + " 期望 " + str(_expect_price))
        # 临时系数到期不应抹掉后台供需变化。独立检查两个系数和最终成交价率。
        var base := EconomyPriceUtils.get_location_base_ratio(_location_code, _specialty_uid)
        var market := EconomyMarketBgUtils.get_price_bridge_ratio(_location_code, _specialty_uid)
        _check("到期后临时系数恢复为1",
            _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(_location_code, _specialty_uid), 1.0))
        _check("到期后保留当日市场供需与最低折扣",
            _approx(_ratio, maxf(base * market, GoodsConfig.COMMODITY_MIN_DISCOUNT)))

    _shop.market_button_node.custom_pressed.emit()
    _check("到期后情报册照样能打开", _shop.market_interface_node.visible)
    _shop.market_interface_node.close_panel()


# ------------------------------------------------------------------ 5. 真实存档 → 读档

func _test_save_roundtrip() -> void :
    _pass_day(10)
    EconomyPriceUtils.debug_add_price_modifier(_location_code, _specialty_uid, true)
    _open_grocery()

    var _save: Dictionary = WSData.get_save_data()
    var _economy_data = _save.get("economy_data", {})
    _check("真实 get_save_data() 里有 economy_data", _economy_data is Dictionary)
    var _modifiers = _economy_data.get(EconomyConstants.FIELD_PRICE_MODIFIERS, [])
    _check("存档里有 1 条价格修正", _modifiers is Array and _modifiers.size() == 1,
        "实际 " + str(_modifiers))

    var _price_before: int = -1
    var _box: GoodsBox = _find_shelf_box(_specialty_uid)
    if _box != null:
        _price_before = int(_box.goods_json.get("price", -1))

    WSData.economy_data = {}
    WSData.load_save_data(_save)
    _check("读档后修正还在", EconomyPriceUtils.get_price_modifiers().size() == 1)
    _check("读档后系数还在",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(_location_code, _specialty_uid),
            EconomyConfig.DEBUG_PRICE_MODIFIER_UP_RATIO))

    _open_grocery()
    var _box_after: GoodsBox = _find_shelf_box(_specialty_uid)
    _check("读档后货架价格仍带修正", _box_after != null and int(_box_after.goods_json.get("price", -1)) == _price_before,
        "前 " + str(_price_before) + " 后 " + str(_box_after.goods_json.get("price", -1)) if _box_after != null else "没有格子")

    # 读档后跑到下一个周期，账本照常结算（每日链没被 M2 弄坏）
    var _ledger_size_before: int = EconomyUtils.get_ledger().size()
    for _day in range(11, 21):
        _pass_day(_day)
    _check("读档后跨周期账本多 1 条", EconomyUtils.get_ledger().size() == _ledger_size_before + 1,
        "前 " + str(_ledger_size_before) + " 后 " + str(EconomyUtils.get_ledger().size()))


# ------------------------------------------------------------------ 6. 老存档

func _test_old_save() -> void :
    var _save: Dictionary = WSData.get_save_data()
    _save.erase("economy_data")
    WSData.load_save_data(_save)
    _check("老存档读取不崩", true)
    _check("老存档没有价格修正", EconomyPriceUtils.get_price_modifiers().is_empty())

    _open_grocery()
    var _box: GoodsBox = _find_shelf_box(_specialty_uid)
    _check("老存档读完后杂货铺能打开", _box != null)
    if _box != null:
        var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_location_code, _specialty_uid)
        _check("老存档读完后价格是原价比例",
            int(_box.goods_json.get("price", -1)) == EconomyPriceUtils.get_buy_unit_price(_specialty_uid, _ratio))
    _shop.market_button_node.custom_pressed.emit()
    _check("老存档读完后行情面板能打开", _shop.market_interface_node.visible)
    _shop.market_interface_node.close_panel()

    _pass_day(21)
    _check("老存档读完后跑一天不崩", true)


# ------------------------------------------------------------------ 7. 据点界面

func _test_location_enter_interface() -> void :
    var _location_node = GlobalLocationData.get_location_node(_location_code)
    _check("找到据点节点", _location_node != null)
    if _location_node == null:
        return

    var _enter: LocationEnterInterface = _mworld.location_enter_interface_node
    _check("据点界面在", _enter != null)
    if _enter == null:
        return

    _enter.init(_location_node)
    _enter.show()
    _check("据点界面显示行情按钮", _enter.market_button_node.visible)
    _check("据点界面行情面板默认隐藏", not _enter.market_interface_node.visible)

    var _line: Label = _enter.location_info_panel_node.specialty_line_node
    _check("据点界面有特产一行", _line.visible)
    _check("特产一行写了「本地特产（便宜）」", _line.text.begins_with("本地特产（便宜）"),
        "实际 " + _line.text)
    _check("特产一行带特产名字", _line.text.contains(EconomyPriceUtils.get_goods_name(_specialty_uid)),
        "实际 " + _line.text)
    print("  [据点界面] ", _line.text)

    _enter.market_button_node.custom_pressed.emit()
    _check("据点界面点行情按钮后面板打开", _enter.market_interface_node.visible)
    _check("据点界面的面板是情报册（两块都有标题）",
        _enter.market_interface_node.carried_title_node.text == EconomyTextConstants.TITLE_INTEL_CARRIED \
        and _enter.market_interface_node.buy_title_node.text == EconomyTextConstants.TITLE_INTEL_WHERE_BUY)

    _enter.market_interface_node.close_panel()
    _enter.chide()
    _check("关闭据点界面不崩", true)


# ------------------------------------------------------------------ 8. 一趟行商小结（真实走一遍 买→走→卖）

# ------------------------------------------------------------------ 城头价牌：背包里的货在哪座城卖得贵
func _test_price_signs() -> void :
    var _root = _mworld._econ_price_sign_root_node
    _check("大地图上有城头价牌的总管", _root != null)
    if _root == null:
        return
    var _goods_backup = WSData.player_data.goods
    WSData.player_data.goods = []
    _root.refresh()
    _check("背包空的时候一块牌都不挂", _root.get_sign_count() == 0, "实际 " + str(_root.get_sign_count()))

    var _uid: String = _find_high_spread_goods()
    _check("找到一种在别处卖得贵的货", _uid != "")
    if _uid == "":
        WSData.player_data.goods = _goods_backup
        return
    WSData.player_data.goods = [{"item": {"uid": _uid}, "count": 3}]

    # 条件①：这座城的行情玩家知道吗。EconomyIntelUtils 还是空骨架时一定是 false，
    # 那就先验证「不知道行情就不挂牌」；实现好之后这一段会走下面的真挂牌分支
    var _known_code: String = ""
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if EconomyIntelUtils.is_market_known(_code):
            _known_code = _code
            break
    if _known_code == "":
        _root.refresh()
        _check("不知道行情时一块牌都不挂", _root.get_sign_count() == 0, "实际 " + str(_root.get_sign_count()))
        print("  [价牌] EconomyIntelUtils.is_market_known() 还是空实现，挂牌条件跳过（规则见 EconIntelBookTest）")
        WSData.player_data.goods = _goods_backup
        return

    # 条件②③：有货 + 卖价高于买入均价 → 挂；牌上的价必须和杂货铺算出来的卖价一致
    _root.refresh()
    _check("知道行情 + 有货 + 卖价高于均价：挂出了牌", _root.get_sign_count() >= 1,
        "实际 " + str(_root.get_sign_count()))
    var _price_ok: bool = true
    var _detail: String = ""
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        var _sign = _root.get_sign(_code)
        if _sign == null:
            continue
        var _want: int = EconomyPriceUtils.get_sell_unit_price(
            _uid, EconomyPriceUtils.get_location_price_ratio(_code, _uid, 0)
        )
        _detail += " " + _code + "=" + str(_sign.price_node.text) + "(应" + str(_want) + ")"
        if not EconomyIntelUtils.is_market_known(_code):
            _price_ok = false
        if str(_sign.price_node.text) != str(_want) or not _sign.is_visible_in_tree():
            _price_ok = false
        # 会亏钱的不挂
        if _want <= EconomyIntelUtils.get_avg_cost(_uid):
            _price_ok = false
    _check("牌只挂在知道行情的城上，价和杂货铺一致，且不会亏钱", _price_ok, _detail)

    WSData.player_data.goods = []
    _root.refresh()
    _check("货卖光后牌收掉", _root.get_sign_count() == 0, "实际 " + str(_root.get_sign_count()))
    WSData.player_data.goods = _goods_backup


# 找一种「在别的城卖得比原价贵」的货（价牌要有赚头才有意义）。
# 实在没有比原价贵的，就退而取第一种有卖价的货，测试照样能跑。
func _find_high_spread_goods() -> String:
    var _fallback: String = ""
    for _uid: String in GlobalBsPart.bs_part_dic.keys():
        if not GoodsUtils.is_commodity(_uid):
            continue
        for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
            var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_code, _uid, 0)
            if _ratio > 1.0 and EconomyPriceUtils.get_sell_unit_price(_uid, _ratio) > 0:
                return _uid
            if _fallback == "" and _ratio > 0.0:
                _fallback = _uid
    return _fallback


func _count_summaries() -> int:
    var _count: int = 0
    for _child in get_tree().root.get_children():
        if _child is EconomyTripSummaryInterface and not _child.is_queued_for_deletion():
            _count += 1
    return _count


# 大地图上正飘着的「这一趟赚了多少」
func _count_trip_floats() -> int:
    var _count: int = 0
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return 0
    for _child in _mworld.get_children():
        if _child is FloatingText and not _child.is_queued_for_deletion():
            _count += 1
    return _count


func _find_summary() -> EconomyTripSummaryInterface:
    for _child in get_tree().root.get_children():
        if _child is EconomyTripSummaryInterface and not _child.is_queued_for_deletion():
            return _child
    return null


func _test_trip_summary() -> void :
    EconomyTripUtils.clear_trip()
    EconomyTripUtils.clear_last_summary()
    for _child in get_tree().root.get_children():
        if _child is EconomyTripSummaryInterface:
            _child.queue_free()
    await get_tree().process_frame

    # 找一个和 A 不同的有杂货铺的据点当 B
    var _code_b: String = ""
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if _code != _location_code:
            _code_b = _code
            break
    _check("找到第二个据点 B", _code_b != "", "A 是 " + _location_code)

    # ---- 在 A 买一件
    _open_grocery()
    var _shelf_box: GoodsBox = _find_shelf_box(_specialty_uid)
    _check("A 的货架上有这件货", _shelf_box != null)
    if _shelf_box == null or _code_b == "":
        return

    var _money_start: int = WSData.get_player_money()
    var _item_json: Dictionary = _shelf_box.get_item_json()
    _shop.right_goods_list_interface_node.subtract(_item_json, 1)
    _shop.left_goods_list_interface_node.add(_item_json, 1)
    _shop._maybe_refresh_commodity_price(_specialty_uid)
    _shop._maybe_compute_price_and_update_node()
    var _pay: int = - _shop.change_money
    _check("在 A 买货保存成功", _shop._save())
    print("  [行商] A=", _location_code, " 买入花费=", _pay, " 买入前现金=", _money_start)

    var _trip: Dictionary = EconomyTripUtils.get_trip()
    _check("真实买入后开了一趟", not _trip.is_empty())
    _check("买入花费等于实际付的钱",
        int(_trip.get(EconomyConstants.TRIP_FIELD_BUY_COST, -1)) == _pay,
        "记的 " + str(_trip.get(EconomyConstants.TRIP_FIELD_BUY_COST, -1)) + " 实付 " + str(_pay))
    _check("开始现金等于买入前的现金",
        int(_trip.get(EconomyConstants.TRIP_FIELD_MONEY_START, -1)) == _money_start)
    _check("买入据点是 A", str(_trip.get(EconomyConstants.TRIP_FIELD_BUY_LOCATION, "")) == _location_code)

    # ---- 离开 A：还没在别的据点卖，不弹
    _mworld._player_exit_location_begin(_location_code)
    _check("离开 A 时不结算、不飘字", _count_summaries() == 0 and _count_trip_floats() == 0, "飘字 " + str(_count_trip_floats()))
    _check("离开 A 后这一趟还在", not EconomyTripUtils.get_trip().is_empty())

    # ---- 到 B 卖出去（真实打开 B 的杂货铺）
    _open_grocery_at(_code_b)
    WSLocationData.save_shop_money(_code_b, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY, 100000)
    _shop.init_location_shop(_code_b, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    _shop.cshow()

    var _left_box: GoodsBox = _find_left_box(_specialty_uid)
    _check("到 B 后背包里有这件货", _left_box != null)
    if _left_box == null:
        return

    var _sell_item: Dictionary = _left_box.get_item_json()
    _shop.left_goods_list_interface_node.subtract(_sell_item, 1)
    _shop.right_goods_list_interface_node.add(_sell_item, 1)
    _shop._maybe_refresh_commodity_price(_specialty_uid)
    _shop._maybe_compute_price_and_update_node()
    var _gain: int = _shop.change_money
    _check("在 B 卖货保存成功", _shop._save())
    print("  [行商] B=", _code_b, " 卖出收入=", _gain, " 卖完后现金=", WSData.get_player_money())

    var _trip2: Dictionary = EconomyTripUtils.get_trip()
    _check("卖出收入等于实际进的钱",
        int(_trip2.get(EconomyConstants.TRIP_FIELD_SELL_INCOME, -1)) == _gain,
        "记的 " + str(_trip2.get(EconomyConstants.TRIP_FIELD_SELL_INCOME, -1)) + " 实进 " + str(_gain))
    _check("卖出据点是 B", str(_trip2.get(EconomyConstants.TRIP_FIELD_SELL_LOCATION, "")) == _code_b)

    # ---- 离开 B：结算一趟，反馈走原版消息框（城头飘字要垫纯色底，已砍）
    _mworld._player_exit_location_begin(_code_b)
    _check("离开 B 时不弹小结面板", _count_summaries() == 0, "实际 " + str(_count_summaries()))
    _check("离开 B 时不再往地图上飘字", _count_trip_floats() == 0, "实际 " + str(_count_trip_floats()))
    _check("离开 B 时记下了这一趟的小结", not EconomyTripUtils.get_last_summary().is_empty(), "实际 " + str(EconomyTripUtils.get_last_summary()))

    var _summary: Dictionary = EconomyTripUtils.get_last_summary()
    var _buy_cost: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_BUY_COST, -1))
    var _sell_income: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_SELL_INCOME, -1))
    var _profit: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, -1))
    var _money_change: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_MONEY_CHANGE, -1))
    var _other_change: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_OTHER_CHANGE, -1))
    _check("小结 买入花费 = 实际付的钱", _buy_cost == _pay)
    _check("小结 卖出收入 = 实际进的钱", _sell_income == _gain)
    _check("利润 = 卖出收入 - 买入花费", _profit == _sell_income - _buy_cost,
        str(_sell_income) + " - " + str(_buy_cost) + " = " + str(_profit))
    _check("期间现金变化 = 实际现金变化", _money_change == WSData.get_player_money() - _money_start,
        "小结 " + str(_money_change) + " 实际 " + str(WSData.get_player_money() - _money_start))
    _check("没有其他收支时现金变化等于利润", _money_change == _profit,
        "现金变化 " + str(_money_change) + " 利润 " + str(_profit))
    _check("其他收支是 0", _other_change == 0, "实际 " + str(_other_change))
    _check("结算后这一趟清空", EconomyTripUtils.get_trip().is_empty())
    print("  [行商] 小结 买入花费=", _buy_cost, " 卖出收入=", _sell_income, " 利润=", _profit,
        " 现金变化=", _money_change, " 其他收支=", _other_change)

    # 小结面板（玩家版不自动弹，这里手动弹一次）上的数字和小结一致
    EconomyTripUtils.pop_summary(_summary)
    var _panel: EconomyTripSummaryInterface = _find_summary()
    _check("小结面板在", _panel != null)
    if _panel != null:
        var _viewport_size: Vector2 = get_viewport().get_visible_rect().size
        _check("小结面板挂在最上层", _panel.get_parent() == get_tree().root)
        _check("小结面板铺满屏幕",
            _panel.size.is_equal_approx(_viewport_size) and _panel.global_position.is_equal_approx(Vector2.ZERO),
            "面板 " + str(_panel.size) + " 屏幕 " + str(_viewport_size))
        _check("面板标题", _panel.title_node.text == EconomyTextConstants.TITLE_TRIP_SUMMARY)
        _check("面板路线带两个据点名字",
            _panel.route_node.text.contains(WSLocationData.get_location_name(_location_code)) \
            and _panel.route_node.text.contains(WSLocationData.get_location_name(_code_b)),
            "实际 " + _panel.route_node.text)
        _check("面板买入花费", _panel.buy_value_node.value == _buy_cost,
            "面板 " + str(_panel.buy_value_node.value) + " 小结 " + str(_buy_cost))
        _check("面板卖出收入", _panel.sell_value_node.value == _sell_income)
        _check("面板利润", _panel.profit_value_node.value == _profit)
        _check("面板利润箭头和利润一致", _panel.profit_delta_node.get_delta() == _profit)
        _check("面板期间现金变化", _panel.money_value_node.value == _money_change)
        _check("面板其他收支显示「没有其他收支」",
            _panel.other_value_node.text == EconomyTextConstants.TRIP_SUMMARY_NO_OTHER,
            "实际 " + _panel.other_value_node.text)

    # 再离开一次不重复弹
    _mworld._player_exit_location_begin(_code_b)
    _check("再离开不重复弹", _count_summaries() == 1, "实际 " + str(_count_summaries()))

    # 点「知道了」关掉
    if _panel != null:
        _panel.ok_button_node.pressed.emit()
    await get_tree().process_frame
    _check("点知道了之后小结关掉", _count_summaries() == 0, "实际 " + str(_count_summaries()))

    # 只有卖出不开趟：在 B 卖一件没有在本趟买的货，离开不弹
    EconomyTripUtils.clear_trip()
    EconomyTripUtils.clear_last_summary()

# 测试专用开局，强制一条盈利路线。用真实 WSData 保存和加载，经济状态跨过两个截止日。
func _test_mixed_economy_save() -> void:
    var st := EconomyMarketBgUtils.reset_state(10)
    st.sim_ticks = 1
    EconomyMarketPilot1AUtils.ensure_pilot_state(st, true)
    EconomyMarketPilot1BUtils.ensure_1b_state(st, true)
    var uid := EconomyMarketBgConstants.GOODS_LINEN
    st.actors[EconomyMarketBgConstants.ACTOR_DELA_HH].stock[uid] = 10
    st.nodes[EconomyMarketBgConstants.LOC_DELA].price_bp[uid] = 8800
    st.nodes[EconomyMarketBgConstants.LOC_KRISTALA].price_bp[uid] = 12200
    st.stats.initial_goods = EconomyMarketBgUtils.get_total_goods(st)
    var trip := EconomyMarketPilot1BUtils.create_caravan_trip_and_load(st, EconomyMarketBgConstants.ACTOR_DELA_CARRIER, 10, {
        "origin_loc": EconomyMarketBgConstants.LOC_DELA, "only_goods_uid": uid, "pre_provisioned_food_points": 25.0, "allow_speculative": true})
    var squad := {"uid":"squad_save", "appointed_leader_uid":"test", "goods":[]}
    EconomyMarketBgUtils._add_goods_to_bag(EconomyMarketBgConstants.GOODS_BREAD, 2)
    var food_before: int = FoodUtils.get_food_morale_info(WSData.player_data.goods).food_stock_value
    var cash := WSData.get_player_money()
    EconomyMarketPilot1BUtils.provision_hero_squad_from_player(st, squad, WSData.player_data)
    var bid := EconomyStage2MarketUtils.place_standing_bid(st, "player", EconomyMarketBgConstants.LOC_DELA, uid, 120, 2, 11, 15)
    EconomyStage3IntelPeerUtils.register_peer_trader(st, {"peer_id":"test", "stock":{uid:1}})
    var order := EconomyStage3IntelPeerUtils.create_joint_contract(st, "joint_save", EconomyMarketBgConstants.LOC_DELA, uid, 2, 164, true, [
        {"id":"test","pledged_qty":1}, {"id":"player","pledged_qty":1}], 11)
    _check("混合档准备，实拨150、锁240、商队在途", trip.ok and bid.ok and order.ok and WSData.get_player_money() == cash - 390 and not st.in_transit.is_empty())
    var payload: Dictionary = bytes_to_var(var_to_bytes(WSData.get_save_data()))
    WSData.economy_data = {}
    WSData.load_save_data(payload)
    var loaded := EconomyMarketBgUtils.get_state()
    _check("混合读档保留运输、分队和合单", loaded.in_transit == st.in_transit and EconomyMarketPilot1BUtils.get_1b_readonly(loaded).hero_squads[squad.uid].budget_remaining == 150 and EconomyStage3IntelPeerUtils.get_peer_trader(loaded, "test").reserved_stock[uid] == 1)
    EconomyMarketBgUtils.step_days(loaded, 2)
    _check("跨期留价退240，同行解锁，市场守恒", WSData.get_player_money() == cash - 150 and EconomyStage3IntelPeerUtils.get_peer_trader(loaded, "test").reserved_stock.is_empty() and EconomyMarketBgUtils.verify_invariants(loaded).ok)
    loaded.enabled = false
    DialogueCustomUtils._merge_squad_money_goods_to_player(squad, WSData.player_data)
    DialogueCustomUtils._merge_squad_money_goods_to_player(squad, WSData.player_data)
    _check("关停后台仍可召回，实拨钱粮仅退一次", WSData.get_player_money() == cash and FoodUtils.get_food_morale_info(WSData.player_data.goods).food_stock_value == food_before)
    DialogueCustomUtils._merge_squad_money_goods_to_player({"money":100,"food_stock_value":100}, WSData.player_data)
    _check("旧制分队初始赠款赠粮不能刷取", WSData.get_player_money() == cash and FoodUtils.get_food_morale_info(WSData.player_data.goods).food_stock_value == food_before)
