# 经营支柱 第五轮: 货铺界面探针（布局和接口契约，跑完打印真实数值）
#
# 用法（headless 就行，不需要 Xvfb）：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#   --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconShopUiProbe.tscn
#
# 打的东西：
#   PROBE viewport / panel / body / bag_box 的矩形
#   PROBE cell         两栏货格：每栏 3 列、格子 188×72、格子里没有成本和行情
#   PROBE fields       两个取数函数的键数和键名（14 个 / 7 个）
#   PROBE clerk_count  坏数据（player_count > count）夹住后的 clerk_count
#   PROBE day_budget   顶行那句和 _get_daily_budget 对不对得上
#   PROBE page         互斥整页：开货铺后原版五个节点 visible、关闭后恢复
#   PROBE held/unsold  压着 / 卖不动 两种格子的红字小签和卖价颜色
#   PASS / FAIL 计数，有 FAIL 时退出码 1
extends Control

const SHOP_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyShopInterface.tscn")
const GOODS_CELL_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyShopGoodsCell.tscn")
const GROCERY_SCENE: PackedScene = preload("res://tscn/game/interface/ws/GoodsExchangeInterface.tscn")
# 入口断言用：据点底板（地点卡一排）、城市底板、据点界面
const PLANFORM_SCENE: PackedScene = preload("res://tscn/game/mwBuild/MWLocationPlanformBase.tscn")
const CITY_PLANFORM_SCENE: PackedScene = preload("res://tscn/game/mwBuild/city/planform/MWCity0001.tscn")
const ENTER_SCENE: PackedScene = preload("res://tscn/game/interface/ws/LocationEnterInterface.tscn")

const CITY: String = "MWCity0001"
const CITY_NOT_RENTED: String = "MWCity0003"

var _pass: int = 0
var _fail: int = 0
# 入口断言：地点卡发出的 enter_city_location（应该一直空着）和假装的杂货铺界面
var _entry_signal_types: Array = []
var _entry_grocery_node: GoodsExchangeInterface = null


func _ready() -> void:
    _setup_data()
    await get_tree().process_frame

    _check_fields()
    _check_day_budget()
    await _check_layout()
    await _check_rows()
    await _check_player_held_row()
    await _check_shop_actions()
    await _check_close_shop_shortfall()
    await _check_day_pass_held()
    await _check_init_location_shop()
    await _check_entry_shop_card()
    await _check_entry_click_through()
    await _check_round14_layout()
    await _check_open_flow()
    await _check_keep_flow()
    print("PROBE RESULT pass=", _pass, " fail=", _fail)
    get_tree().quit(0 if _fail == 0 else 1)


# ------------------------------------------------------------------ 断言

func _check(_name: String, _ok: bool, _detail: String = "") -> void:
    if _ok:
        _pass += 1
        print("PASS ", _name, " ", _detail)
    else:
        _fail += 1
        print("FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 接口契约：字段

func _check_fields() -> void:
    var _rows: Array = EconomyShopUtils.get_goods_view(CITY)
    _check("货架行至少一行", _rows.size() > 0, "rows=" + str(_rows.size()))
    if _rows.is_empty():
        return
    var _row: Dictionary = _rows[0]
    var _keys: Array = _row.keys()
    _keys.sort()
    print("PROBE fields goods_view keys=", _keys.size(), " ", _keys)
    _check("货架行 14 个键", _keys.size() == 14, "keys=" + str(_keys.size()))
    _check("货架行没有 buy_price", not _row.has("buy_price"))
    for _key: String in [
        "uid", "name", "count", "sell_price", "other_city", "other_price", "other_day",
        "your_cost", "profit", "player_count", "clerk_count", "clerk_cost", "held", "clear_on",
    ]:
        _check("货架行有 " + _key, _row.has(_key))

    var _bag_rows: Array = EconomyShopUtils.get_bag_goods_view(CITY)
    _check("背包行至少一行", _bag_rows.size() > 0, "rows=" + str(_bag_rows.size()))
    if _bag_rows.is_empty():
        return
    var _bag_keys: Array = _bag_rows[0].keys()
    _bag_keys.sort()
    print("PROBE fields bag_view keys=", _bag_keys.size(), " ", _bag_keys)
    _check("背包行 7 个键", _bag_keys.size() == 7, "keys=" + str(_bag_keys.size()))

    # clerk_count 写死 count − min(player_count, count)
    var _all_ok: bool = true
    for _item in _rows:
        var _count: int = int(_item.get("count", 0))
        var _player: int = int(_item.get("player_count", 0))
        if int(_item.get("clerk_count", 0)) != _count - mini(_player, _count):
            _all_ok = false
    _check("clerk_count = count − min(player_count, count)", _all_ok)

    # 坏数据：player_count 大于 count 不崩、clerk_count 为 0
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _player_map = _shop.get(EconomyShopConstants.FIELD_PLAYER_COUNT)
    if _player_map is Dictionary and not _player_map.is_empty():
        var _uid: String = str(_player_map.keys()[0])
        var _old: int = int(_player_map[_uid])
        _player_map[_uid] = 999
        var _bad_rows: Array = EconomyShopUtils.get_goods_view(CITY)
        var _found: bool = false
        for _item in _bad_rows:
            if str(_item.get("uid", "")) == _uid:
                _found = true
                print(
                    "PROBE clerk_count bad_data uid=", _uid, " count=", _item.get("count", 0),
                    " player_count=", _item.get("player_count", 0),
                    " clerk_count=", _item.get("clerk_count", 0)
                )
                _check("坏数据 clerk_count 为 0", int(_item.get("clerk_count", 0)) == 0)
        _check("坏数据不崩", _found)
        _player_map[_uid] = _old


# ------------------------------------------------------------------ 顶行：日预算

func _check_day_budget() -> void:
    var _summary: Dictionary = EconomyShopUtils.get_summary(CITY)
    var _budget: int = int(_summary.get("day_budget", -1))
    var _expect: int = EconomyShopUtils._get_daily_budget(CITY)
    _check("get_summary 有 day_budget", _budget >= 0, "day_budget=" + str(_budget))
    _check("day_budget 等于 _get_daily_budget", _budget == _expect, str(_budget) + " vs " + str(_expect))
    print(
        "PROBE day_budget city=", CITY, " 人口=", EconomyShopUtils._get_population(CITY),
        " day_budget=", _budget
    )


# ------------------------------------------------------------------ 布局

func _check_layout() -> void:
    var _panel: EconomyShopInterface = SHOP_SCENE.instantiate()
    add_child(_panel)
    _panel.open(CITY)
    await get_tree().process_frame
    await get_tree().process_frame

    print("PROBE viewport=", get_viewport_rect().size)
    print("PROBE panel=", _panel.panel_node.get_global_rect())
    print("PROBE body=", _panel.body_node.get_global_rect())
    var _bag_scroll: ScrollContainer = _panel.bag_grid_node.get_parent()
    print("PROBE bag_scroll=", _bag_scroll.get_global_rect())
    print("PROBE traffic_text=", _panel.traffic_label_node.text)

    # 第十四轮：日预算那句从顶行挪进「今日客流 N 位，还卖得动 M 件」，这里核这句和真值对不对得上
    var _traffic: Dictionary = EconomyShopUtils.get_traffic_view(CITY)
    _check(
        "顶行写「今日客流 N 位，还卖得动 M 件」",
        _panel.traffic_label_node.text == StringUtils.replace(
            EconomyShopTextConstants.TRAFFIC_LINE,
            [int(_traffic.get("sold", 0)), int(_traffic.get("can_sell", 0))]
        ),
        _panel.traffic_label_node.text
    )
    _check("背包栏宽 ≥ 360", _bag_scroll.size.x >= 360.0, "bag_scroll.x=" + str(_bag_scroll.size.x))

    # 两栏货格：每栏 3 列、格子 188×72、格子里没有成本 / 行情 / 每件赚
    _check("背包栏 3 列", _panel.bag_grid_node.columns == 3, str(_panel.bag_grid_node.columns))
    _check("货架栏 3 列", _panel.shelf_grid_node.columns == 3, str(_panel.shelf_grid_node.columns))
    var _bag_cell: EconomyShopGoodsCell = _panel.bag_grid_node.get_child(0)
    var _shelf_cell: EconomyShopGoodsCell = _panel.shelf_grid_node.get_child(0)
    print(
        "PROBE cell bag=", _bag_cell.get_global_rect(), " shelf=", _shelf_cell.get_global_rect(),
        " bag_grid=", _panel.bag_grid_node.get_global_rect(),
        " shelf_grid=", _panel.shelf_grid_node.get_global_rect()
    )
    _check("背包格子 188×72", _bag_cell.size.is_equal_approx(Vector2(188, 72)), str(_bag_cell.size))
    _check("货架格子 188×72", _shelf_cell.size.is_equal_approx(Vector2(188, 72)), str(_shelf_cell.size))
    var _bag_text: String = _collect_label_text(_bag_cell)
    var _shelf_text: String = _collect_label_text(_shelf_cell)
    print("PROBE cell_text bag=", _bag_text, " | shelf=", _shelf_text)
    for _word: String in ["成本", "行情", "每件赚"]:
        _check(
            "格子里没有「" + _word + "」",
            _bag_text.find(_word) < 0 and _shelf_text.find(_word) < 0, _bag_text
        )
    # 背包按每件赚从高到低排
    var _expect_profit: Array = []
    for _row in EconomyShopUtils.get_bag_goods_view(CITY):
        _expect_profit.append(int(_row.get("profit", 0)))
    _expect_profit.sort()
    _expect_profit.reverse()
    var _grid_profit: Array = []
    for _child in _panel.bag_grid_node.get_children():
        if not (_child is EconomyShopGoodsCell):
            continue
        for _row in EconomyShopUtils.get_bag_goods_view(CITY):
            if str(_row.get("uid", "")) == _child.get_uid():
                _grid_profit.append(int(_row.get("profit", 0)))
                break
    _check("背包按每件赚从高到低排", _grid_profit == _expect_profit, str(_grid_profit))

    _panel.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 入口：地点卡「货铺」→ 独立的货铺界面
# 第九轮起货铺不再挂在杂货铺界面里：有杂货铺的据点地点卡多一张「货铺」，
# 点了直接开 EconomyShopInterface，不发 enter_city_location（MWorldScene 的 match 里没有这张卡）。
# 地点卡一排里有哪些卡（调试打印用）
func _card_types(_planform: MWLocationPlanformBase) -> Array:
    var _types: Array = []
    for _card in _planform.location_card_list_node.h_box_container_node.get_children():
        if _card is LocationCard:
            _types.append((_card as LocationCard).get_type())
    return _types


func _find_card(_planform: MWLocationPlanformBase, _type: String) -> LocationCard:
    for _card in _planform.location_card_list_node.h_box_container_node.get_children():
        if _card is LocationCard and (_card as LocationCard).get_type() == _type:
            return _card
    return null


# 1) 出卡口径：有杂货铺的据点出「货铺」卡，没有的不出（非玩家城也算）
func _check_entry_shop_card() -> void:
    var _with_grocery: Array = []
    var _without_grocery: Array = []
    var _non_player_with_grocery: Array = []
    var _missing: Array = []
    var _extra: Array = []
    var _order_bad: Array = []

    for _key in WSLocationData.city_data.keys():
        var _code: String = str(_key)
        var _planform: MWLocationPlanformBase = PLANFORM_SCENE.instantiate()
        add_child(_planform)
        # 走真实入口：init_button() 里调 _mod_insert_shop_card()
        _planform.init_button(_code)
        var _types: Array = _card_types(_planform)
        var _has_grocery: bool = EconomyPriceUtils.has_grocery(_code)
        var _has_card: bool = _types.has(LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP)
        var _is_player: bool = LocationUtils.check_belongs_to_player(_code)

        if _has_grocery:
            _with_grocery.append(_code)
            if not _is_player:
                _non_player_with_grocery.append(_code)
            # 卡要插在「杂货铺」卡后面
            var _i_grocery: int = _types.find(LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
            var _i_shop: int = _types.find(LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP)
            if _i_grocery >= 0 and _i_shop != _i_grocery + 1:
                _order_bad.append(_code + " " + str(_types))
            if not _has_card:
                _missing.append(_code)
        else:
            _without_grocery.append(_code)
            if _has_card:
                _extra.append(_code)

        _planform.free()

    print(
        "PROBE entry 扫了=", _with_grocery.size() + _without_grocery.size(),
        " 有杂货铺=", _with_grocery.size(), " 没杂货铺=", _without_grocery.size(),
        " 非玩家城有杂货铺=", _non_player_with_grocery.size()
    )
    print("PROBE entry 没杂货铺的据点=", _without_grocery)
    _check(
        "扫了所有据点",
        _with_grocery.size() + _without_grocery.size() == WSLocationData.city_data.size(),
        str(_with_grocery.size() + _without_grocery.size())
    )
    _check(
        "有杂货铺的据点都出「货铺」卡", _missing.is_empty(), "缺卡=" + str(_missing)
    )
    _check(
        "没有杂货铺的据点不出「货铺」卡", _extra.is_empty(), "多卡=" + str(_extra)
    )
    _check(
        "两种据点都扫到了（有 / 没有杂货铺）",
        not _with_grocery.is_empty() and not _without_grocery.is_empty(),
        str(_with_grocery.size()) + " / " + str(_without_grocery.size())
    )
    _check(
        "非玩家城只要有杂货铺也出卡", not _non_player_with_grocery.is_empty(),
        str(_non_player_with_grocery.size()) + " 座"
    )
    _check("「货铺」卡紧跟在「杂货铺」卡后面", _order_bad.is_empty(), str(_order_bad))

    await get_tree().process_frame


# 2) 点卡之后：货铺界面开、不发 enter_city_location、杂货铺界面不开、有遮罩、关掉后卡回来
func _check_entry_click_through() -> void:
    # headless 下窗口默认是正方形（1408×1408），这里按游戏实际窗口 1408×704 验「面板在视口内」
    get_window().size = Vector2i(1408, 704)
    await get_tree().process_frame
    await get_tree().process_frame

    var _enter: LocationEnterInterface = ENTER_SCENE.instantiate()
    add_child(_enter)
    await get_tree().process_frame
    _enter.location_code = CITY

    # 把城市底板挂上去（和 init() 里做的一样：挂到 PlatformRoot、接信号、调 init_button）
    var _planform: MWLocationPlanformBase = CITY_PLANFORM_SCENE.instantiate()
    _enter.platform_root_node.add_child(_planform)
    _planform.enter_city_location.connect(_enter._on_mw_location_planform_base_enter_city_location)
    _enter.current_node = _planform
    _planform.init_button(CITY)
    await get_tree().process_frame

    _entry_signal_types.clear()
    _entry_grocery_node = null
    _enter.enter_city_location.connect(_on_probe_enter_city_location)

    var _card: LocationCard = _find_card(_planform, LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP)
    _check("城市地点卡里有「货铺」卡", _card != null, str(_card_types(_planform)))
    if _card == null:
        _enter.queue_free()
        await get_tree().process_frame
        return
    _check("卡上写「货铺」", _card.get_button_name() == "货铺", _card.get_button_name())

    # 点卡：走地点卡列表真实的 choose_sign
    _planform.location_card_list_node.choose_sign.emit(_card)
    await get_tree().process_frame

    var _shop: EconomyShopInterface = _enter.shop_interface_node
    _check("点「货铺」卡后货铺界面可见", _shop != null and _shop.visible)
    _check("没有发 enter_city_location", _entry_signal_types.is_empty(), str(_entry_signal_types))
    _check("杂货铺界面没有打开", _entry_grocery_node == null)
    if _shop == null:
        _enter.queue_free()
        await get_tree().process_frame
        return

    # 遮罩和面板
    var _viewport: Rect2 = get_viewport_rect()
    var _dim_rect: Rect2 = _shop.dim_node.get_global_rect()
    var _panel_rect: Rect2 = _shop.panel_node.get_global_rect()
    print(
        "PROBE entry viewport=", _viewport, " dim=", _dim_rect, " panel=", _panel_rect
    )
    _check("货铺界面有整屏遮罩 $Dim", _shop.dim_node.visible)
    _check(
        "$Dim 盖满整个视口", _dim_rect.size.is_equal_approx(_viewport.size),
        str(_dim_rect.size) + " vs " + str(_viewport.size)
    )
    _check(
        "面板 1280×640", _panel_rect.size.is_equal_approx(Vector2(1280, 640)), str(_panel_rect.size)
    )
    _check("面板在视口内", _viewport.encloses(_panel_rect), str(_panel_rect))

    # 点卡后地点卡收起来（hide_button 淡出 0.2 秒）
    await get_tree().create_timer(0.4, true).timeout
    _check(
        "点卡后地点卡收起来", is_equal_approx(_planform.location_card_list_node.modulate.a, 0.0),
        "a=" + str(_planform.location_card_list_node.modulate.a)
    )

    # 关闭货铺：卡要回来
    _shop.close_panel()
    await get_tree().create_timer(0.4, true).timeout
    _check("关闭后货铺界面收起", not _shop.visible)
    _check(
        "关闭货铺后地点卡的按钮能回来",
        is_equal_approx(_planform.location_card_list_node.modulate.a, 1.0),
        "a=" + str(_planform.location_card_list_node.modulate.a)
    )
    _check("关闭时也没发 enter_city_location", _entry_signal_types.is_empty(), str(_entry_signal_types))

    # 正面对照：同一套接法换成「杂货铺」卡，信号必须发得出去、杂货铺界面必须开。
    # 没有这一条的话，上面「没发信号」可能只是监听根本没接上。
    var _grocery_card: LocationCard = _find_card(
        _planform, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY
    )
    _check("城市地点卡里有「杂货铺」卡", _grocery_card != null)
    if _grocery_card != null:
        _planform.location_card_list_node.choose_sign.emit(_grocery_card)
        await get_tree().process_frame
        await get_tree().process_frame
        _check(
            "点「杂货铺」卡会发 enter_city_location（正面对照）",
            _entry_signal_types == [LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY],
            str(_entry_signal_types)
        )
        _check(
            "点「杂货铺」卡会开杂货铺界面（正面对照）",
            _entry_grocery_node != null and _entry_grocery_node.visible
        )

    if _entry_grocery_node != null:
        _entry_grocery_node.queue_free()
    _enter.queue_free()
    await get_tree().process_frame


# 照 MWorldScene 的 enter_city_location 处理：杂货铺卡会开 GoodsExchangeInterface。
# 货铺卡走的是 SHOP 分支，不发这个信号，所以这里应该一次都收不到。
func _on_probe_enter_city_location(_node: LocationCard) -> void:
    _entry_signal_types.append(_node.get_type())
    if _node.get_type() == LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY \
            and _entry_grocery_node == null:
        _entry_grocery_node = GROCERY_SCENE.instantiate()
        add_child(_entry_grocery_node)
        _prepare_grocery(_entry_grocery_node, CITY)
func _get_track_text() -> String:
    var _lines: Array = EconomyShopUtils.get_track_lines()
    if _lines.is_empty():
        return ""
    return str(_lines[0].get("text", ""))


func _get_page_visible(_shop: GoodsExchangeInterface) -> Array:
    return [
        _shop.left_goods_list_interface_node.visible,
        _shop.right_goods_list_interface_node.visible,
        _shop.hero_info_root_node.visible,
        _shop.button_root_node.visible,
        _shop.other_node.visible,
    ]


# ------------------------------------------------------------------ 压着 / 卖不动 两行

func _check_rows() -> void:
    var _grid: GridContainer = GridContainer.new()
    _grid.position = Vector2(40, 40)
    _grid.columns = 3
    _grid.add_theme_constant_override("h_separation", 4)
    _grid.add_theme_constant_override("v_separation", 4)
    add_child(_grid)

    # 1) 压着（卖价 294 < 成本 300，没超日预算 330）：小签写「压着 3」
    var _held_cell: EconomyShopGoodsCell = GOODS_CELL_SCENE.instantiate()
    _grid.add_child(_held_cell)
    _held_cell.setup("commodity_0002", 3, 294, {"is_held": true, "held_count": 3})
    # 2) 卖不动（卖价 442 > 日预算 330）：小签写「卖不动」、卖价标红
    var _unsold_cell: EconomyShopGoodsCell = GOODS_CELL_SCENE.instantiate()
    _grid.add_child(_unsold_cell)
    _unsold_cell.setup("commodity_0004", 2, 442, {"is_unsold": true})
    await get_tree().process_frame

    print(
        "PROBE held tag=", _held_cell.tag_node.text, " visible=", _held_cell.tag_node.visible,
        " sell_color=", _held_cell.goods_box_node.money_value_node.modulate,
        " | unsold tag=", _unsold_cell.tag_node.text, " sell_color=",
        _unsold_cell.goods_box_node.money_value_node.modulate
    )
    _check(
        "压着格小签写「压着 3」",
        _held_cell.tag_node.visible and _held_cell.tag_node.text == "压着 3", _held_cell.tag_node.text
    )
    _check(
        "卖不动格小签写「卖不动」",
        _unsold_cell.tag_node.visible and _unsold_cell.tag_node.text == "卖不动", _unsold_cell.tag_node.text
    )
    _check(
        "卖不动格卖价标红",
        _unsold_cell.goods_box_node.money_value_node.modulate.is_equal_approx(EconomyUiKit.COLOR_BAD),
        str(_unsold_cell.goods_box_node.money_value_node.modulate)
    )
    _check(
        "压着格卖价不标红",
        not _held_cell.goods_box_node.money_value_node.modulate.is_equal_approx(EconomyUiKit.COLOR_BAD),
        str(_held_cell.goods_box_node.money_value_node.modulate)
    )
    # 3) 追踪面板：定稿第 7 节，货铺这一行只在「生意攒满 3 天」和「掌柜停工」两种时候出现
    var _text: String = _get_track_text()
    print("PROBE track_line 无压货=", _text)
    _check("没压货时不写「压货」", _text.find("压货") < 0, _text)

    # 往货架塞一条卖价低于成本 500 的压货，再看追踪面板和货架行
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _stock: Dictionary = EconomyShopUtils._get_stock(_shop)
    _stock["commodity_0005"] = {"count": 2, "cost": 1000}
    var _text_held: String = _get_track_text()
    print("PROBE track_line 有压货=", _text_held)
    # 光有压货（卖不动的货）不出这一行
    _check("只有压货时追踪面板不出现货铺行", _text_held == "", _text_held)
    var _held_from_data: bool = false
    for _row in EconomyShopUtils.get_goods_view(CITY):
        if str(_row.get("uid", "")) == "commodity_0005" and bool(_row.get("held", false)):
            _held_from_data = true
    _check("后端把高成本货算成 held", _held_from_data)
    _stock.erase("commodity_0005")

    _grid.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 玩家货压着：「取回 + 亏本清掉」并排

func _check_player_held_row() -> void:
    var _panel: EconomyShopInterface = SHOP_SCENE.instantiate()
    add_child(_panel)
    _panel.open(CITY)
    await get_tree().process_frame

    # 玩家自己摆的 3 件压着：卖价 294 < 玩家池单件成本 300
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _stock: Dictionary = EconomyShopUtils._get_stock(_shop)
    _stock["commodity_0001"] = {
        EconomyShopConstants.STOCK_FIELD_COUNT: 3,
        EconomyShopConstants.STOCK_FIELD_COST: 0,
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 900,
    }
    EconomyShopUtils._get_player_count_map(_shop)["commodity_0001"] = 3
    _panel.refresh()
    await get_tree().process_frame

    var _cell: EconomyShopGoodsCell = _find_cell(_panel.shelf_grid_node, "commodity_0001")
    _check("货架格里有玩家自己的货", _cell != null)
    _panel._on_cell_pressed("commodity_0001", EconomyShopInterface.SIDE_SHELF)
    await get_tree().process_frame
    var _button_text: Array = []
    for _button in _panel._popup_node.button_row_node.get_children():
        # 按钮行里可能夹着纯间隔节点（「取消」和「亏本清掉」之间的空隙），只认按钮
        if _button is Button:
            _button_text.append(_button.text)
    print(
        "PROBE player_held popup=", _panel.popup_root_node.visible, " buttons=", _button_text,
        " parent=", _panel._popup_node.get_parent().name
    )
    _check("小框挂在 $PopupRoot 下", _panel._popup_node.get_parent() == _panel.popup_root_node)
    _check("点货架格弹出小框", _panel.popup_root_node.visible and _panel._popup_node.visible)
    _check("小框五个按钮（取回 1/5/全部 + 亏本清掉 + 取消）", _button_text.size() == 5, str(_button_text))
    _check(
        "小框固定有「取消」",
        _button_text.has(EconomyShopTextConstants.BTN_CANCEL), str(_button_text)
    )
    _check(
        "小框按钮写「取回 1」「取回 5」「全部」",
        _button_text.has("取回 1") and _button_text.has("取回 5") and _button_text.has("全部"),
        str(_button_text)
    )
    _check(
        "压着的货多一个「亏本清掉」",
        _button_text.has(EconomyShopTextConstants.BTN_CLEAR), str(_button_text)
    )

    # 点小框外面：只关小框，不做事
    _panel._on_popup_cancelled()
    await get_tree().process_frame
    _check("点小框外面关掉", not _panel.popup_root_node.visible)

    _panel.queue_free()
    await get_tree().process_frame



# ------------------------------------------------------------------ 货铺里的操作：清掉 / 摆货提示 / 取回背包

func _check_shop_actions() -> void:
    var _panel: EconomyShopInterface = SHOP_SCENE.instantiate()
    add_child(_panel)
    _panel.open(CITY)
    await get_tree().process_frame

    # 造玩家自己的货压着：3 件、玩家池成本 900（单件 300 > 卖价 294）
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _stock: Dictionary = EconomyShopUtils._get_stock(_shop)
    _stock["commodity_0001"] = {
        EconomyShopConstants.STOCK_FIELD_COUNT: 3,
        EconomyShopConstants.STOCK_FIELD_COST: 0,
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 900,
    }
    EconomyShopUtils._get_player_count_map(_shop)["commodity_0001"] = 3
    _panel.refresh()
    await get_tree().process_frame

    var _cell: EconomyShopGoodsCell = _find_cell(_panel.shelf_grid_node, "commodity_0001")
    _check("货架格里有玩家自己的货", _cell != null)
    _panel._on_cell_pressed("commodity_0001", EconomyShopInterface.SIDE_SHELF)
    await get_tree().process_frame
    var _button_text: Array = []
    for _button in _panel._popup_node.button_row_node.get_children():
        # 按钮行里可能夹着纯间隔节点（「取消」和「亏本清掉」之间的空隙），只认按钮
        if _button is Button:
            _button_text.append(_button.text)
    _check(
        "压着格小框出「亏本清掉」",
        _button_text.has(EconomyShopTextConstants.BTN_CLEAR), str(_button_text)
    )
    print("PROBE popup_title=", _panel._popup_node.title_node.text)
    _check(
        "小框标题写货名和压着件数",
        _panel._popup_node.title_node.text.find("压着") >= 0
        and _panel._popup_node.title_node.text.find(EconomyPriceUtils.get_goods_name("commodity_0001")) >= 0,
        _panel._popup_node.title_node.text
    )

    # 点「亏本清掉」：先弹确认框，确认后小框按钮变「取消清掉」
    _panel._on_popup_extra_pressed()
    await get_tree().process_frame
    _check(
        "点「亏本清掉」弹确认框",
        _panel.confirm_box_node.visible
        and _panel._confirm_mode == EconomyShopInterface.CONFIRM_CLEAR_ORDER,
        "visible=" + str(_panel.confirm_box_node.visible) + " mode=" + str(_panel._confirm_mode)
    )
    _panel._on_confirm_box_confirm()
    await get_tree().process_frame
    _panel._on_cell_pressed("commodity_0001", EconomyShopInterface.SIDE_SHELF)
    await get_tree().process_frame
    _button_text.clear()
    for _button in _panel._popup_node.button_row_node.get_children():
        # 按钮行里可能夹着纯间隔节点（「取消」和「亏本清掉」之间的空隙），只认按钮
        if _button is Button:
            _button_text.append(_button.text)
    _check(
        "确认后小框按钮变「取消清掉」",
        _button_text.has(EconomyShopTextConstants.BTN_CLEAR_CANCEL), str(_button_text)
    )
    _panel._on_popup_cancelled()
    await get_tree().process_frame

    # 摆货：把人口临时压到 100（日预算 15），摆上去就提示卖不动
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    var _old_population = _city_data.get("population_total", 0)
    _city_data["population_total"] = 100
    var _small_budget: int = EconomyShopUtils._get_daily_budget(CITY)
    var _uid_add: String = ""
    for _bag_row in EconomyShopUtils.get_bag_goods_view(CITY):
        if not (_bag_row is Dictionary):
            continue
        if int(_bag_row.get("count", 0)) > 0 and int(_bag_row.get("sell_price", 0)) > _small_budget:
            _uid_add = str(_bag_row.get("uid", ""))
            break
    _check("背包里有卖价超小预算的货", _uid_add != "", "budget=" + str(_small_budget))
    if _uid_add != "":
        _panel._on_cell_pressed(_uid_add, EconomyShopInterface.SIDE_BAG)
        await get_tree().process_frame
        _panel._on_popup_amount_chosen(1)
        await get_tree().process_frame
        var _expect_hint: String = StringUtils.replace(
            EconomyShopTextConstants.ADD_UNSELLABLE_HINT,
            [RollingNumberLabel.format_amount(_small_budget)]
        )
        print("PROBE add_hint text=", _panel.message_label_node.text, " expect=", _expect_hint)
        _check(
            "摆 1 后提示卖不动", _panel.message_label_node.text == _expect_hint,
            _panel.message_label_node.text
        )
    _city_data["population_total"] = _old_population

    # 取回：货架上玩家自己摆的全部回背包（刚才「摆 1」可能又摆上了一件）
    var _player_before: int = EconomyShopUtils._get_player_count(
        EconomyShopUtils.get_shop(CITY), "commodity_0001"
    )
    var _bag_before: int = _get_bag_count("commodity_0001")
    _panel._on_cell_pressed("commodity_0001", EconomyShopInterface.SIDE_SHELF)
    await get_tree().process_frame
    _panel._on_popup_amount_chosen(-1)
    await get_tree().process_frame
    var _bag_after: int = _get_bag_count("commodity_0001")
    print("PROBE remove_goods bag ", _bag_before, " → ", _bag_after)
    _check(
        "「全部」取回后背包 += 玩家摆的件数",
        _bag_after == _bag_before + _player_before,
        str(_bag_before) + " + " + str(_player_before) + " → " + str(_bag_after)
    )

    # 全摆：同样要比一次日预算，有超预算的货就提示（照 _add_goods）
    _city_data["population_total"] = 100
    var _all_budget: int = EconomyShopUtils._get_daily_budget(CITY)
    _panel._on_add_all_button_pressed()
    await get_tree().process_frame
    var _expect_all: String = StringUtils.replace(
        EconomyShopTextConstants.ADD_UNSELLABLE_HINT,
        [RollingNumberLabel.format_amount(_all_budget)]
    )
    print("PROBE add_all_hint text=", _panel.message_label_node.text, " expect=", _expect_all)
    _check(
        "全摆后也提示卖不动", _panel.message_label_node.text == _expect_all,
        _panel.message_label_node.text
    )
    _city_data["population_total"] = _old_population
    _panel.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 退租钱不够

func _check_close_shop_shortfall() -> void:
    var _panel: EconomyShopInterface = SHOP_SCENE.instantiate()
    add_child(_panel)
    _panel.open(CITY)
    await get_tree().process_frame

    # 掌柜进了一批很贵的货，钱箱空着，钱包也只剩 100 德里
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _stock: Dictionary = EconomyShopUtils._get_stock(_shop)
    _stock["commodity_0005"] = {
        EconomyShopConstants.STOCK_FIELD_COUNT: 2,
        EconomyShopConstants.STOCK_FIELD_COST: 100000,
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 0,
    }
    EconomyShopUtils._get_player_count_map(_shop).erase("commodity_0005")
    _shop[EconomyShopConstants.FIELD_CASH] = 0
    var _old_money: int = WSData.get_player_money()
    WSData.player_data["money"] = 100
    _panel.refresh()
    await get_tree().process_frame

    var _need: int = EconomyShopUtils._get_clerk_cost_total(_shop) - EconomyShopUtils.get_cash(CITY)
    var _expect: String = EconomyShopConstants.REASON_CLOSE_NEED_MONEY % maxi(_need - 100, 0)
    _panel._on_close_shop_button_pressed()
    _panel._on_confirm_box_confirm()
    await get_tree().process_frame
    print(
        "PROBE close_shop_shortfall need=", _need, " text=", _panel.message_label_node.text,
        " expect=", _expect
    )
    _check(
        "退租钱不够时提示还差多少", _panel.message_label_node.text == _expect,
        _panel.message_label_node.text
    )
    _check("退租被拒后货铺还在", EconomyShopUtils.has_shop(CITY))

    # 还原
    WSData.player_data["money"] = _old_money
    _shop[EconomyShopConstants.FIELD_CASH] = 20000
    _stock.erase("commodity_0005")
    _panel.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 过一天：压货件数变化

func _check_day_pass_held() -> void:
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _stock: Dictionary = EconomyShopUtils._get_stock(_shop)
    var _budget: int = EconomyShopUtils._get_daily_budget(CITY)

    # 找一种卖价不超日预算的货：压着的货只有这种开了「亏本清掉」才卖得动
    var _uid: String = ""
    var _sell_price: int = 0
    for _row in EconomyShopUtils.get_goods_view(CITY):
        if not (_row is Dictionary):
            continue
        var _price: int = int(_row.get("sell_price", 0))
        if _price > 0 and _price <= _budget:
            _uid = str(_row.get("uid", ""))
            _sell_price = _price
            break
    _check("货架上有卖价不超日预算的货", _uid != "", "budget=" + str(_budget))
    if _uid == "":
        return
    # 货架上只留这一种货：日预算不会被别的赚钱货先吃掉，过一天就一定卖得动一件
    _stock.clear()
    _stock[_uid] = {
        EconomyShopConstants.STOCK_FIELD_COUNT: 2,
        EconomyShopConstants.STOCK_FIELD_COST: (_sell_price + 10) * 2,
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 0,
    }
    EconomyShopUtils._get_player_count_map(_shop).erase(_uid)
    _shop[EconomyShopConstants.FIELD_CASH] = 20000
    EconomyShopUtils.set_clear_order(CITY, _uid, true)
    var _held_before: int = EconomyShopUtils._get_held_count(CITY)
    var _text_before: String = _get_track_text()

    WSData.plus_system_counter(1.0)
    EconomyShopUtils.on_day_pass()
    var _held_after: int = EconomyShopUtils._get_held_count(CITY)
    var _text_after: String = _get_track_text()
    print(
        "PROBE day_pass uid=", _uid, " sell_price=", _sell_price, " held ", _held_before,
        " → ", _held_after, " | ", _text_before, " | ", _text_after
    )
    _check(
        "过一天后压货件数变化", _held_after != _held_before,
        str(_held_before) + " → " + str(_held_after)
    )
    _check("只有压货时过一天后追踪面板仍不出现货铺行", _text_after == "", _text_after)


# ------------------------------------------------------------------ 异常路径：init_location_shop() 收起货铺

func _check_init_location_shop() -> void:
    var _shop: GoodsExchangeInterface = GROCERY_SCENE.instantiate()
    add_child(_shop)
    _prepare_grocery(_shop, CITY)
    await get_tree().process_frame

    # init_location_shop() 里 init() 要读队伍的交易等级、还要把队伍里的英雄列进装备栏；
    # 探针没真队伍节点，造一份只够走完这条入口的假队伍数据
    var _hero_list: Array = [
        {"uid": "lord_hero_0016", "htype": BSSoldierConstants.H_TYPE_ENUM.HERO},
        {
            "uid": "wild_hero_0008", "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
            "is_leader": true, "is_player": true,
        },
        {"uid": "wild_hero_0007", "htype": BSSoldierConstants.H_TYPE_ENUM.HERO},
    ]
    var _old_team = WSData.player_data.get("team", [])
    WSData.player_data["team"] = _hero_list
    var _fake_team: MWTeam = MWTeam.new()
    var _fake_info: TeamInfo = FakeTeamInfo.new()
    _fake_team.team_info = _fake_info
    WSData.set_player_team_node(_fake_team)
    await get_tree().process_frame

    # 第九轮起货铺不再挂在杂货铺界面里（搬到据点界面的地点卡），
    # 这里只验 init_location_shop() 还能走完、原版五个节点都显示
    _shop.init_location_shop(CITY, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    await get_tree().process_frame
    var _visible: Array = _get_page_visible(_shop)
    print("PROBE init_shop 调用后 visible=", _visible)
    _check(
        "init_location_shop 后原版五个节点都显示", _visible == [true, true, true, true, true],
        str(_visible)
    )

    # 还原：假队伍只在这一次入口调用里用
    WSData.player_data["team"] = _old_team
    WSData.set_player_team_node(null)
    _fake_team.free()
    _shop.queue_free()
    await get_tree().process_frame


func _find_cell(_grid: GridContainer, _goods_uid: String) -> EconomyShopGoodsCell:
    for _child in _grid.get_children():
        if _child is EconomyShopGoodsCell and _child.get_uid() == _goods_uid:
            return _child
    return null


# 一格里的所有字（验「格子里没有成本和行情」用）
func _collect_label_text(_node: Node) -> String:
    var _text: String = ""
    if _node is Label:
        _text += (_node as Label).text + " "
    for _child in _node.get_children():
        _text += _collect_label_text(_child)
    return _text


func _get_bag_count(_goods_uid: String) -> int:
    return LocationUtils.get_goods_count(WSData.get_player_goods(), _goods_uid)


# 只带交易等级的空队伍信息：探针里没有真的 MWTeam 节点，init() 只读这一个字段
class FakeTeamInfo extends TeamInfo:
    func _init() -> void:
        skill_trade = 0

# ------------------------------------------------------------------ 数据

func _prepare_grocery(_shop: GoodsExchangeInterface, _code: String) -> void:
    GlobalTempData.set_current_location_code(_code)
    var _team_data: Dictionary = {
        "money": WSData.get_player_money(),
        "goods": WSData.player_data.goods,
        "team": [
            {"uid": "lord_hero_0016", "htype": BSSoldierConstants.H_TYPE_ENUM.HERO},
            {
                "uid": "wild_hero_0008", "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
                "is_leader": true, "is_player": true,
            },
            {"uid": "wild_hero_0007", "htype": BSSoldierConstants.H_TYPE_ENUM.HERO},
        ],
    }
    _shop.init_base(
        _team_data.goods,
        WSLocationData.get_goods_json(_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY),
        _team_data
    )
    # 没有队伍节点时 init_location_shop() 走不到底（它要读队伍的交易等级），
    # 这里只把当前城和店类型设好，让界面能画出来
    _shop.current_location_code = _code
    _shop.location_type_enum = LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY
    _shop.market_button_node.visible = true
    _shop.cshow()


func _setup_data() -> void:
    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = 41.0
    WSData.economy_data = {}
    WSLocationData.init_data()
    for _code: String in [CITY, CITY_NOT_RENTED]:
        GlobalTempData.set_current_location_code(_code)
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.get_city_data(_code))
    GlobalTempData.set_current_location_code(CITY)
    WSData.player_data["goods"] = [
        {"item": {"uid": "commodity_0001"}, "count": 6},
        {"item": {"uid": "commodity_0005"}, "count": 3},
        {"item": {"uid": "commodity_0013"}, "count": 4},
        {"item": {"uid": "commodity_0033"}, "count": 2},
    ]
    # 开一家货铺：先存够钱箱（雇掌柜从钱箱扣），再雇个新手伙计，再摆点自己的货
    EconomyShopUtils.rent(CITY)
    EconomyShopUtils.deposit(CITY, 20000)
    EconomyShopUtils.hire_clerk(CITY, 1)
    EconomyShopUtils.add_goods(CITY, "commodity_0001", 2)
    EconomyShopUtils.set_allow_restock(CITY, true)
    # 让掌柜按原版规则进一天货（进不到也不影响布局断言）
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    if not _shop.is_empty() and not _city_data.is_empty():
        EconomyShopUtils._restock_one_day(CITY, _shop, _city_data, 1)


# ------------------------------------------------------------------ 第十四轮：版式

# 定稿第 6 节的硬要求：面板 1280×640、铺面 600×360、开张 160×44 且是全界面最大的按钮、
# 主数字 ≥ 22 号、金色目标行、行情按扩容档 1 起、客群按扩容档 2 起
func _check_round14_layout() -> void:
    var _panel: EconomyShopInterface = SHOP_SCENE.instantiate()
    add_child(_panel)
    _panel.open(CITY)
    await get_tree().process_frame
    await get_tree().process_frame

    print("PROBE r14 panel=", _panel.panel_node.size, " stage=", _panel.stage_box_node.size)
    _check("面板 1280×640", _panel.panel_node.size.is_equal_approx(Vector2(1280, 640)), str(_panel.panel_node.size))
    _check(
        "铺面 600×360",
        _panel.stage_box_node.size.is_equal_approx(Vector2(600, 360)),
        str(_panel.stage_box_node.size)
    )
    _check(
        "开张按钮 160×44",
        _panel.open_button_node.size.is_equal_approx(Vector2(160, 44)),
        str(_panel.open_button_node.size)
    )
    # 面板四行里最大的按钮必须是「开张」。
    # 铺面里的押价窗按钮是演到一半才弹的临时卡片，不算面板版式的按钮，这里排除 StageBox。
    var _biggest_name: String = ""
    var _biggest_area: float = 0.0
    for _button: Button in _all_buttons(_panel):
        if not _button.is_visible_in_tree():
            continue
        if _panel.stage_box_node.is_ancestor_of(_button):
            continue
        var _area: float = _button.size.x * _button.size.y
        print(
            "PROBE r14 按钮 ", _panel.get_path_to(_button), " 文字=", _button.text,
            " 面积=", _area, " 可见=", _button.is_visible_in_tree()
        )
        # 没有文字的按钮（确认框背景那种）不参与比较
        if _button.text == "":
            continue
        if _area > _biggest_area:
            _biggest_area = _area
            _biggest_name = _button.text
    print("PROBE r14 面板最大按钮=", _biggest_name, " 面积=", _biggest_area)
    _check(
        "开张是面板里最大的按钮",
        _biggest_name == EconomyShopTextConstants.BTN_OPEN_SHOW
        or _biggest_name == EconomyShopTextConstants.BTN_NO_BUSINESS,
        _biggest_name
    )
    # 主数字 ≥ 22 号
    for _pair: Array in [
        ["今天收入", _panel.today_income_node], ["钱箱", _panel.cash_number_node],
        ["货架件数", _panel.shelf_count_node],
    ]:
        var _size: int = int(_pair[1].get_theme_font_size("font_size"))
        _check(str(_pair[0]) + "字号 ≥ 22", _size >= 22, str(_size))
    # 金色目标行
    _check(
        "目标行金色",
        _panel.goal_label_node.get_theme_color("font_color").is_equal_approx(EconomyUiKit.COLOR_ACCENT),
        str(_panel.goal_label_node.get_theme_color("font_color"))
    )
    _check("目标行以「目标：」开头", _panel.goal_label_node.text.begins_with("目标："), _panel.goal_label_node.text)

    # 扩容档 0：行情和客群都不显示
    _check("档 0 不显示明日行情", not _panel.market_label_node.visible)
    _check("档 0 不显示客群行", not _panel.crowd_label_node.visible)

    # 扩到档 1（40 件）：行情出现、客群还不出现
    var _up1: Dictionary = EconomyShopUtils.upgrade_capacity(CITY)
    _check("扩到档 1 成功", bool(_up1.get("ok", false)), str(_up1))
    _panel.refresh()
    await get_tree().process_frame
    var _market_text: String = EconomyShopMarketUtils.get_market_text(
        CITY, int(WSData.get_system_counter()) + 1
    )
    print("PROBE r14 market=", _panel.market_label_node.text, " 后端=", _market_text)
    _check(
        "档 1 行情行与后端一致",
        _panel.market_label_node.visible == StringUtils.is_not_empty(_market_text),
        _panel.market_label_node.text
    )
    _check("档 1 还不显示客群行", not _panel.crowd_label_node.visible)

    # 扩到档 2（60 件）：客群出现
    var _up2: Dictionary = EconomyShopUtils.upgrade_capacity(CITY)
    _check("扩到档 2 成功", bool(_up2.get("ok", false)), str(_up2))
    _panel.refresh()
    await get_tree().process_frame
    var _today_crowd: String = EconomyShopMarketUtils.get_crowd_name(
        EconomyShopMarketUtils.get_crowd(CITY, int(WSData.get_system_counter()))
    )
    var _tomorrow_crowd: String = EconomyShopMarketUtils.get_crowd_tomorrow(
        CITY, int(WSData.get_system_counter())
    )
    print(
        "PROBE r14 crowd=", _panel.crowd_label_node.text, " visible=", _panel.crowd_label_node.visible,
        " 后端 今日=", _today_crowd, " 明天=", _tomorrow_crowd
    )
    _check(
        "档 2 客群行与后端一致",
        _panel.crowd_label_node.visible
        == (StringUtils.is_not_empty(_today_crowd) or StringUtils.is_not_empty(_tomorrow_crowd)),
        _panel.crowd_label_node.text
    )
    # 客群行压在铺面里、不超出铺面
    if _panel.crowd_label_node.visible:
        var _stage_rect: Rect2 = _panel.stage_box_node.get_global_rect()
        var _crowd_rect: Rect2 = _panel.crowd_label_node.get_global_rect()
        _check("客群行在铺面内", _stage_rect.encloses(_crowd_rect), str(_crowd_rect))

    _panel.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 第十五轮返工：开张 / 押价 / 包圆

func _check_open_flow() -> void:
    var _panel: EconomyShopInterface = SHOP_SCENE.instantiate()
    add_child(_panel)
    _panel.open(CITY)
    await get_tree().process_frame
    await get_tree().process_frame
    _check(
        "开面板时铺面钱箱显示真值",
        int(_panel.stage_node.get_cash_shown()) == EconomyShopUtils.get_cash(CITY),
        str(_panel.stage_node.get_cash_shown()) + " vs " + str(EconomyShopUtils.get_cash(CITY))
    )

    # 老存档的待演出账：开面板就清掉，并告诉玩家掌柜趁你不在卖了几件
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    _shop[EconomyShopConstants.FIELD_PENDING_SHOW] = [
        {"day": 1, "goods_uid": "commodity_0001", "unit_price": 120},
        {"day": 1, "goods_uid": "commodity_0001", "unit_price": 120},
        {"day": 1, "goods_uid": "commodity_0001", "unit_price": 120},
    ]
    _panel.open(CITY)
    await get_tree().process_frame
    print("PROBE r16 清账提示=", _panel.message_label_node.text)
    _check(
        "老存档的待演出账清掉了",
        (EconomyShopUtils.get_shop(CITY).get(EconomyShopConstants.FIELD_PENDING_SHOW, []) as Array).is_empty(),
        str(EconomyShopUtils.get_shop(CITY).get(EconomyShopConstants.FIELD_PENDING_SHOW))
    )
    _check(
        "清账时写「掌柜趁你不在卖了 3 件」",
        _panel.message_label_node.text == StringUtils.replace(
            EconomyShopTextConstants.HINT_SOLD_WHILE_AWAY, [3]
        ),
        _panel.message_label_node.text
    )

    # 造一个能开张的局面：掌柜在岗、钱箱够、封顶额度够押价、货架有货
    _shop[EconomyShopConstants.FIELD_LAST_KEEP_DAY] = 0
    _shop[EconomyShopConstants.FIELD_SETTLED_DAY] = int(WSData.get_system_counter())
    _shop[EconomyShopConstants.FIELD_CASH] = 20000
    _shop[EconomyShopConstants.FIELD_IS_WORKING] = true
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = EconomyShopUtils.get_shop_day(CITY)
    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    var _sell_price: int = EconomyShopUtils.get_shop_sell_price(CITY, "commodity_0001", _clerk_level)
    _shop[EconomyShopConstants.FIELD_STOCK] = {
        "commodity_0001": {
            EconomyShopConstants.STOCK_FIELD_COUNT: 8,
            EconomyShopConstants.STOCK_FIELD_COST: maxi(_sell_price - 40, 1) * 8,
            EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 0,
        }
    }
    _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = {}
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 5000
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    _shop.erase(EconomyShopConstants.FIELD_POOL)
    _shop.erase(EconomyShopConstants.FIELD_DAY_LEDGER)
    _panel.refresh()
    await get_tree().process_frame

    var _can: Dictionary = EconomyShopKeepUtils.can_open(CITY)
    print("PROBE r16 can_open=", _can)
    _check("造好的局面能开张", bool(_can.get("ok", false)), str(_can))
    _check(
        "能开张时按钮是可点的「开张」",
        _panel.open_button_node.text == EconomyShopTextConstants.BTN_OPEN_SHOW
        and not _panel.open_button_node.disabled,
        _panel.open_button_node.text
    )

    _panel._on_open_button_pressed()
    await get_tree().process_frame
    print(
        "PROBE r16 开张 stage_open=", _panel.stage_node.is_open(),
        " 世界=", _panel._shop_world_running, " 账本=", EconomyShopUtils.get_day_ledger(CITY)
    )
    _check("开张后铺面在开张", _panel.stage_node.is_open())
    _check("开张后面板记着「这场是我放开的」", _panel._shop_world_running)
    _check("开张后建了今天的账本", not EconomyShopUtils.get_day_ledger(CITY).is_empty())
    _check(
        "开张中按钮写「打烊」",
        _panel.open_button_node.text == EconomyShopTextConstants.BTN_CLOSE_SHOW,
        _panel.open_button_node.text
    )
    _check(
        "铺面左上角写「开张中」",
        _panel.stage_node.get_node("Stage/KeepHud/Day").text == EconomyShopTextConstants.NOTE_OPENING,
        _panel.stage_node.get_node("Stage/KeepHud/Day").text
    )
    _check("右上角写「还剩 N 秒」", _panel.open_left_node.visible, _panel.open_left_node.text)
    _check("开张中面板在跑 _process", _panel.is_processing())
    var _limit: int = (
        1 if EconomyShopUtils._get_population(CITY) < EconomyShopConstants.RENT_POPULATION_MID else 2
    )
    _check(
        "押价候选不超过上限 " + str(_limit),
        _panel._haggle_candidate_list.size() <= _limit,
        str(_panel._haggle_candidate_list.size())
    )

    # 顾客到柜台：面板当场真结算，钱箱加卖价、货架少一件、铺面钱箱数字跟着走。
    # 先把封顶额度收掉，免得这位变成贵客先弹押价窗（押价那一段单独测）。
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 0
    _panel.refresh()
    await get_tree().process_frame
    # 面板自己放第一位真客进来：顾客走到柜台发 sale_started，面板当场真结算（钱箱加卖价、货架少一件）；
    # 金币落箱时铺面钱箱数字和钱箱卡跟着走。不自己 push_slot（会和面板放的撞成两笔）。
    var _cash_before: int = EconomyShopUtils.get_cash(CITY)
    var _stock_before: int = int(EconomyShopUtils.get_summary(CITY).get("stock_count", 0))
    var _target_before: int = int(_panel.stage_node.get_cash_target())
    var _wait_frames: int = 0
    while EconomyShopUtils.get_cash(CITY) == _cash_before and _wait_frames < 1200:
        await get_tree().process_frame
        _wait_frames += 1
    var _income: int = EconomyShopUtils.get_cash(CITY) - _cash_before
    print(
        "PROBE r16 等结算用了 ", _wait_frames, " 帧 钱箱 +", _income,
        " 货架 ", _stock_before, " -> ", EconomyShopUtils.get_summary(CITY).get("stock_count", 0)
    )
    _check("第一位真客当场结算，钱箱进了卖价", _income > 0, str(_income))
    _check("真结算后货架少一件",
        int(EconomyShopUtils.get_summary(CITY).get("stock_count", 0)) == _stock_before - 1)
    # 金币落箱还要一会儿：等铺面钱箱数字跟上
    var _coin_frames: int = 0
    while int(_panel.stage_node.get_cash_target()) == _target_before and _coin_frames < 600:
        await get_tree().process_frame
        _coin_frames += 1
    _check("铺面钱箱数字跟着结算走",
        int(_panel.stage_node.get_cash_target()) == _target_before + _income,
        str(_panel.stage_node.get_cash_target()) + " vs " + str(_target_before + _income))
    _check("钱箱卡也跟着刷",
        int(_panel.cash_number_node.value) == EconomyShopUtils.get_cash(CITY),
        str(_panel.cash_number_node.value) + " vs " + str(EconomyShopUtils.get_cash(CITY)))

    # 押价：候选那件走到柜台 → 弹窗、世界停住 → 点了押 → 世界放开（只加减一份赚头）
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 5000
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    _shop.erase(EconomyShopConstants.FIELD_POOL)
    _panel.refresh()
    await get_tree().process_frame
    var _candidate: String = ""
    for _one in _panel._haggle_candidate_list:
        _candidate = str(_one)
        break
    _check("这一场有押价候选", _candidate != "", str(_panel._haggle_candidate_list))
    if _candidate != "":
        var _stock_pre: int = int(EconomyShopUtils.get_summary(CITY).get("stock_count", 0))
        _panel._on_sale_started(1, _candidate)
        _check("押价窗弹出来了", _panel.stage_node.is_haggle_open())
        _check("押价窗开着时世界停住", _panel._shop_card_paused)
        _check("押价窗开着时铺面停表", bool(_panel.stage_node.is_paused()))
        _panel.stage_node._on_haggle_pressed()
        _check("押价答完世界放开", not _panel._shop_card_paused)
        _check("押价答完铺面接着走", not bool(_panel.stage_node.is_paused()))
        _check("押价不额外多卖（货架只少结算的那一件）",
            int(EconomyShopUtils.get_summary(CITY).get("stock_count", 0)) == _stock_pre - 1,
            str(EconomyShopUtils.get_summary(CITY).get("stock_count", 0)) + " vs " + str(_stock_pre))

    # 满 30 秒：计时只在世界没暂停时累计
    var _seconds_before: float = _panel._shop_seconds
    _panel._process(1.0)
    _check("场计时在走", _panel._shop_seconds > _seconds_before,
        str(_seconds_before) + " -> " + str(_panel._shop_seconds))
    # 这里当成「卡片自己把世界停住」，不然面板会按「被别人停住」当场打烊
    _panel._shop_card_paused = true
    get_tree().paused = true
    var _seconds_paused: float = _panel._shop_seconds
    _panel._process(1.0)
    _check("世界暂停时场计时不累计", is_equal_approx(_panel._shop_seconds, _seconds_paused),
        str(_panel._shop_seconds) + " vs " + str(_seconds_paused))
    get_tree().paused = false
    _panel._shop_card_paused = false

    # 打烊：铺面停、按钮回到开张态、面板不再跑 _process
    _panel._on_open_button_pressed()
    await get_tree().process_frame
    print("PROBE r16 打烊 stage_open=", _panel.stage_node.is_open(), " 按钮=", _panel.open_button_node.text)
    _check("打烊后铺面不在开张", not _panel.stage_node.is_open())
    _check("打烊后不再是我放开的", not _panel._shop_world_running)
    _check("打烊后面板不再跑 _process", not _panel.is_processing())
    _check("打烊后右上角倒计时收掉", not _panel.open_left_node.visible)

    # 卖完：按钮写「今天卖完了」且不能再点
    _panel._sold_out = true
    _panel.refresh()
    await get_tree().process_frame
    _check(
        "卖完时按钮写「今天卖完了」且置灰",
        _panel.open_button_node.text == EconomyShopTextConstants.BTN_SOLD_OUT
        and _panel.open_button_node.disabled,
        _panel.open_button_node.text
    )
    _panel._sold_out = false

    # 开张中关面板 = 自动打烊，不崩
    _panel.refresh()
    _panel._on_open_button_pressed()
    await get_tree().process_frame
    _check("关面板前铺面在开张", _panel.stage_node.is_open())
    _panel.close_panel()
    await get_tree().process_frame
    _check("关面板后铺面停了", not _panel.stage_node.is_open())
    _check("关面板后面板收起", not _panel.visible)
    _check("关面板后不再跑 _process", not _panel.is_processing())

    # 面板被直接隐藏（离开据点）也按打烊处理
    _panel.open(CITY)
    await get_tree().process_frame
    _panel._on_open_button_pressed()
    await get_tree().process_frame
    _check("隐藏前铺面在开张", _panel.stage_node.is_open())
    _panel.hide()
    await get_tree().process_frame
    _check("面板被直接隐藏后铺面停了", not _panel.stage_node.is_open())

    _panel.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 第十五轮返工：面板侧（守店那套已删）

# 关面板前后节点数不变、同屏顾客 ≤ 6、面板闲下来 _process 零调用、行情客群按店内日取。
func _check_keep_flow() -> void:
    var _panel: EconomyShopInterface = SHOP_SCENE.instantiate()
    add_child(_panel)
    _panel.open(CITY)
    await get_tree().process_frame
    await get_tree().process_frame

    var _node_count_before: int = _count_nodes(_panel.stage_node)
    _check("面板闲下来不跑 _process", not _panel.is_processing())

    # 行情 / 客群按店内日取（账本在时按账本的 day）
    var _shop_day: int = EconomyShopUtils.get_shop_day(CITY)
    var _market_text: String = EconomyShopMarketUtils.get_market_text(CITY, _shop_day + 1)
    var _expect_market: String = ""
    if StringUtils.is_not_empty(_market_text):
        _expect_market = StringUtils.replace(
            EconomyShopTextConstants.LABEL_MARKET_TOMORROW, [_market_text]
        )
    _check("行情按店内日预告", _panel.market_label_node.text == _expect_market,
        _panel.market_label_node.text + " vs " + _expect_market)

    var _crowd_day: String = EconomyShopMarketUtils.get_crowd_name(
        EconomyShopMarketUtils.get_crowd(CITY, _shop_day)
    )
    var _crowd_tomorrow: String = EconomyShopMarketUtils.get_crowd_tomorrow(CITY, _shop_day)
    var _expect_crowd: String = ""
    if StringUtils.is_not_empty(_crowd_day):
        _expect_crowd = StringUtils.replace(
            EconomyShopTextConstants.CROWD_LINE, [_crowd_day, _crowd_tomorrow]
        )
    elif StringUtils.is_not_empty(_crowd_tomorrow):
        _expect_crowd = StringUtils.replace(
            EconomyShopTextConstants.CROWD_LINE_TOMORROW, [_crowd_tomorrow]
        )
    _check("客群按店内日取", _panel.crowd_label_node.text == _expect_crowd,
        _panel.crowd_label_node.text + " vs " + _expect_crowd)

    # 开一场再关掉：节点数不变、同屏顾客 ≤ 6
    _panel._on_open_button_pressed()
    await get_tree().process_frame
    _panel.close_panel()
    await get_tree().process_frame
    _check("开一场再关掉，铺面节点数不变",
        _count_nodes(_panel.stage_node) == _node_count_before,
        str(_count_nodes(_panel.stage_node)) + " vs " + str(_node_count_before))
    _check("同屏顾客 ≤ 6", _count_visible(_panel.stage_node.get_node("Stage/Props")) <= 6,
        str(_count_visible(_panel.stage_node.get_node("Stage/Props"))))

    _panel.queue_free()
    await get_tree().process_frame


# 铺面里所有节点数（关面板前后比，防止池子越开越多）
func _count_nodes(_node: Node) -> int:
    var _result: int = 1
    for _child in _node.get_children():
        _result += _count_nodes(_child)
    return _result


# 某个节点下可见的子节点数（同屏顾客上限用）
func _count_visible(_node: Node) -> int:
    var _result: int = 0
    for _child in _node.get_children():
        if _child is CanvasItem and (_child as CanvasItem).visible:
            _result += 1
    return _result

# 面板里所有按钮（含卡片里的），用来找最大的那个
func _all_buttons(_node: Node) -> Array:
    var _result: Array = []
    for _child in _node.get_children():
        if _child is Button:
            _result.append(_child)
        _result.append_array(_all_buttons(_child))
    return _result
