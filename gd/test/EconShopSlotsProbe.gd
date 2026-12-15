# 经营支柱 第十四轮 块 2b: 货架按格显示的探针
#
# 用法（headless 就行，不需要 Xvfb）：
#   timeout 900 flock -w 600 /tmp/r14-godot.lock env GODOT_SILENCE_ROOT_WARNING=1 \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --headless --fixed-fps 60 --path . \
#   res://tscn/test/EconShopSlotsProbe.tscn
#
# 打的东西：
#   PROBE slots    12 件自己的货 → 3 格，件数 5 / 5 / 2，格序号 0 / 1 / 2
#   PROBE tags     第 1 格不标；第 2 格「需求 ×0.55」；第 3 格起「需求 ×0.30」
#   PROBE keep     背包栏不拆格、格子 188×72、货架栏 3 列（契约：尺寸列数不动）
#   PROBE popup    点自己的货的格子 → 取回 1 / 取回 5 / 全部；点掌柜的货的格子 → 没有取回
#   PROBE title    小框标题不出现「赚 会亏」，每件赚一律写数字
#   PASS / FAIL 计数，有 FAIL 时退出码 1
extends Control

const SHOP_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyShopInterface.tscn")

const CITY: String = "MWCity0001"
# 玩家自己摆 12 件（要拆成 5 / 5 / 2 三格）
const UID_PLAYER: String = "commodity_0001"
# 掌柜进的 2 件（玩家池 0，不给取回）
const UID_CLERK: String = "commodity_0005"
# 背包里会亏的一件（成本拉高，小框标题要写「每件赚 -N」）
const UID_BAG_LOSS: String = "commodity_0002"
# 货架一格几件（和 EconomyShopGoodsCell.SLOT_SIZE 同一个数）
const SLOT_SIZE: int = 5

var _pass: int = 0
var _fail: int = 0
var _panel: EconomyShopInterface = null


func _ready() -> void:
    _setup_data()
    await get_tree().process_frame
    await _open_panel()
    _check_slots()
    _check_tags()
    _check_keep()
    await _check_popups()
    _check_title()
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


# ------------------------------------------------------------------ 数据

func _setup_data() -> void:
    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = 41.0
    WSData.economy_data = {}
    WSLocationData.init_data()
    GlobalTempData.set_current_location_code(CITY)
    LocationUtils.handle_refresh_goods_and_money(WSLocationData.get_city_data(CITY))
    WSData.player_data["goods"] = [
        {"item": {"uid": UID_PLAYER}, "count": 6},
        {"item": {"uid": UID_CLERK}, "count": 3},
        {"item": {"uid": UID_BAG_LOSS}, "count": 2},
        {"item": {"uid": "commodity_0013"}, "count": 4},
    ]
    # 背包里这件买贵了：卖价低于均价 → 会亏（小框标题以前会印「赚 会亏」）
    EconomyIntelUtils.record_purchase(UID_BAG_LOSS, 2, 100000)

    EconomyShopUtils.rent(CITY)
    EconomyShopUtils.deposit(CITY, 20000)
    EconomyShopUtils.hire_clerk(CITY, 1)

    # 货架：自己的 12 件 + 掌柜的 2 件（直接写库存，不经过进货流程）
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _stock: Dictionary = EconomyShopUtils._get_stock(_shop)
    _stock[UID_PLAYER] = {
        EconomyShopConstants.STOCK_FIELD_COUNT: 12,
        EconomyShopConstants.STOCK_FIELD_COST: 1260,
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 1260,
    }
    EconomyShopUtils._get_player_count_map(_shop)[UID_PLAYER] = 12
    _stock[UID_CLERK] = {
        EconomyShopConstants.STOCK_FIELD_COUNT: 2,
        EconomyShopConstants.STOCK_FIELD_COST: 600,
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 0,
    }


func _open_panel() -> void:
    _panel = SHOP_SCENE.instantiate()
    add_child(_panel)
    _panel.open(CITY)
    await get_tree().process_frame
    await get_tree().process_frame


# ------------------------------------------------------------------ 按格显示

func _shelf_cells(_goods_uid: String) -> Array:
    var _list: Array = []
    for _child in _panel.shelf_grid_node.get_children():
        if _child is EconomyShopGoodsCell and (_child as EconomyShopGoodsCell).get_uid() == _goods_uid:
            _list.append(_child)
    return _list


func _check_slots() -> void:
    var _cells: Array = _shelf_cells(UID_PLAYER)
    var _counts: Array = []
    var _indexes: Array = []
    var _shown: Array = []
    for _cell: EconomyShopGoodsCell in _cells:
        _counts.append(_cell.get_count())
        _indexes.append(_cell.get_slot_index())
        _shown.append(_cell.goods_box_node.count_value_node.text)
    var _shelf_count: int = -1
    for _row in EconomyShopUtils.get_goods_view(CITY):
        if _row is Dictionary and str(_row.get("uid", "")) == UID_PLAYER:
            _shelf_count = int(_row.get("count", -1))
    print(
        "PROBE slots uid=", UID_PLAYER, " 货架件数=", _shelf_count,
        " 格数=", _cells.size(), " 每格件数=", _counts, " 格序号=", _indexes, " 格子写的件数=", _shown
    )
    _check("货架件数 12", _shelf_count == 12, str(_shelf_count))
    _check("12 件拆成 3 格", _cells.size() == 3, str(_cells.size()))
    _check("每格件数 5 / 5 / 2", _counts == [5, 5, 2], str(_counts))
    _check("格序号 0 / 1 / 2", _indexes == [0, 1, 2], str(_indexes))
    _check("格子里写的是这一格的件数", _shown == ["5", "5", "2"], str(_shown))
    _check("一格最多 5 件", SLOT_SIZE == EconomyShopGoodsCell.SLOT_SIZE, str(EconomyShopGoodsCell.SLOT_SIZE))


func _check_tags() -> void:
    var _cells: Array = _shelf_cells(UID_PLAYER)
    if _cells.size() < 3:
        _check("三格都在才验标记", false, str(_cells.size()))
        return
    var _texts: Array = []
    var _visibles: Array = []
    for _cell: EconomyShopGoodsCell in _cells:
        _texts.append(_cell.slot_tag_node.text if _cell.slot_tag_node.visible else "")
        _visibles.append(_cell.slot_tag_node.visible)
    print("PROBE tags 三格标记=", _texts, " visible=", _visibles)
    _check("第 1 格不标需求", not _visibles[0], str(_visibles[0]))
    _check(
        "第 2 格标「需求 ×0.55」",
        _visibles[1] and _texts[1] == "需求 ×0.55", _texts[1]
    )
    _check(
        "第 3 格标「需求 ×0.30」",
        _visibles[2] and _texts[2] == "需求 ×0.30", _texts[2]
    )
    # 第 4 格起也写 ×0.30
    _check(
        "第 4 格起仍是「需求 ×0.30」",
        EconomyShopGoodsCell.get_slot_demand_text(3) == "需求 ×0.30"
        and EconomyShopGoodsCell.get_slot_demand_text(9) == "需求 ×0.30"
    )
    # 卖不动 / 压着 的小签还在（同一格上两块签各占一行）
    print(
        "PROBE tags 卖不动签=", _cells[0].tag_node.text, " visible=", _cells[0].tag_node.visible
    )
    _check(
        "需求标记不挤掉原来的小签位置",
        _cells[0].slot_tag_node.get_global_rect().position.y
        >= _cells[0].tag_node.get_global_rect().position.y + _cells[0].tag_node.size.y - 1.0,
        str(_cells[0].slot_tag_node.get_global_rect()) + " vs " + str(_cells[0].tag_node.get_global_rect())
    )


# ------------------------------------------------------------------ 不许动的部分

func _check_keep() -> void:
    _check("货架栏还是 3 列", _panel.shelf_grid_node.columns == 3, str(_panel.shelf_grid_node.columns))
    _check("背包栏还是 3 列", _panel.bag_grid_node.columns == 3, str(_panel.bag_grid_node.columns))
    var _cell: EconomyShopGoodsCell = _shelf_cells(UID_PLAYER)[0]
    _check("格子还是 188×72", _cell.size.is_equal_approx(Vector2(188, 72)), str(_cell.size))

    # 背包栏不拆格：一件货一格
    var _bag_rows: Array = EconomyShopUtils.get_bag_goods_view(CITY)
    var _bag_cells: int = 0
    for _child in _panel.bag_grid_node.get_children():
        if _child is EconomyShopGoodsCell:
            _bag_cells += 1
    print("PROBE keep 背包行=", _bag_rows.size(), " 背包格=", _bag_cells)
    _check("背包栏一件货一格（不拆）", _bag_cells == _bag_rows.size(), str(_bag_cells))
    for _cell_bag in _panel.bag_grid_node.get_children():
        if _cell_bag is EconomyShopGoodsCell:
            _check(
                "背包格不带需求标记",
                not (_cell_bag as EconomyShopGoodsCell).slot_tag_node.visible,
                (_cell_bag as EconomyShopGoodsCell).slot_tag_node.text
            )
            break


# ------------------------------------------------------------------ 点格子弹小框

func _popup_buttons() -> Array:
    var _list: Array = []
    for _button in _panel._popup_node.button_row_node.get_children():
        # 按钮行里可能夹着纯间隔节点（「取消」和「亏本清掉」之间的空隙），只认按钮
        if _button is Button:
            _list.append((_button as Button).text)
    return _list


func _check_popups() -> void:
    # 1) 自己的货：取回 1 / 取回 5 / 全部（第 2、3 格点的也是这件货的小框）
    var _cells: Array = _shelf_cells(UID_PLAYER)
    for _slot: int in range(mini(_cells.size(), 3)):
        _panel._on_cell_pressed(UID_PLAYER, EconomyShopInterface.SIDE_SHELF)
        await get_tree().process_frame
        var _buttons: Array = _popup_buttons()
        print(
            "PROBE popup 第", _slot + 1, "格 buttons=", _buttons,
            " title=", _panel._popup_node.title_node.text
        )
        _check("点第 " + str(_slot + 1) + " 格弹出小框", _panel.popup_root_node.visible)
        _check(
            "第 " + str(_slot + 1) + " 格小框是取回 1 / 取回 5 / 全部",
            _buttons.has("取回 1") and _buttons.has("取回 5") and _buttons.has("全部"),
            str(_buttons)
        )
        _check(
            "第 " + str(_slot + 1) + " 格小框标题写货名",
            _panel._popup_node.title_node.text.find(EconomyPriceUtils.get_goods_name(UID_PLAYER)) >= 0,
            _panel._popup_node.title_node.text
        )
        _panel._on_popup_cancelled()
        await get_tree().process_frame

    # 2) 掌柜的货：不给取回。压着的货有「亏本清掉」入口才弹小框；
    #    没有入口就只写一句原因，不弹框（第十八轮：弹了就是没有按钮的死框）
    var _clear_text: String = _panel._get_clear_button_text(UID_CLERK)
    _panel._on_cell_pressed(UID_CLERK, EconomyShopInterface.SIDE_SHELF)
    await get_tree().process_frame
    var _clerk_buttons: Array = _popup_buttons()
    var _has_take: bool = false
    for _text: String in _clerk_buttons:
        if _text.find("取回") >= 0:
            _has_take = true
    print(
        "PROBE popup 掌柜的货 clear_text=", _clear_text, " buttons=", _clerk_buttons,
        " visible=", _panel.popup_root_node.visible
    )
    _check("掌柜的货的小框没有取回选项", not _has_take, str(_clerk_buttons))
    if StringUtils.is_empty(_clear_text):
        _check("掌柜的货没有清掉入口时不弹小框", not _panel.popup_root_node.visible)
        _check(
            "底部写「只能取回你自己摆的货」",
            _panel.message_label_node.text == EconomyShopConstants.REASON_PLAYER_ONLY,
            _panel.message_label_node.text
        )
    else:
        _check(
            "掌柜的压着的货有「亏本清掉」入口，照样弹小框",
            _panel.popup_root_node.visible and _panel._popup_node.visible
        )
        _check(
            "小框里有「取消」",
            _clerk_buttons.has(EconomyShopTextConstants.BTN_CANCEL), str(_clerk_buttons)
        )
        _panel._on_popup_cancelled()
        await get_tree().process_frame


# ------------------------------------------------------------------ 小框标题不再印「赚 会亏」

func _check_title() -> void:
    var _bad: Array = []
    for _row in EconomyShopUtils.get_goods_view(CITY):
        if not (_row is Dictionary):
            continue
        var _title: String = _panel._get_popup_title(
            str(_row.get("uid", "")), EconomyShopInterface.SIDE_SHELF
        )
        print("PROBE title 货架 ", _row.get("uid", ""), " = ", _title)
        if _title.find("赚 会亏") >= 0:
            _bad.append(_title)
    for _row in EconomyShopUtils.get_bag_goods_view(CITY):
        if not (_row is Dictionary):
            continue
        var _title: String = _panel._get_popup_title(
            str(_row.get("uid", "")), EconomyShopInterface.SIDE_BAG
        )
        print("PROBE title 背包 ", _row.get("uid", ""), " = ", _title)
        if _title.find("赚 会亏") >= 0:
            _bad.append(_title)
        _check(
            "背包小框标题写「每件赚」加数字（" + str(_row.get("uid", "")) + "）",
            _title.find(EconomyShopTextConstants.HEADER_PROFIT) >= 0,
            _title
        )
    _check("小框标题里没有「赚 会亏」", _bad.is_empty(), str(_bad))

    # 会亏的那件：标题写「每件赚 -N」，不再写「会亏」
    var _loss_title: String = _panel._get_popup_title(UID_BAG_LOSS, EconomyShopInterface.SIDE_BAG)
    print("PROBE title 会亏的货 = ", _loss_title)
    _check(
        "会亏的货写「每件赚 -N」",
        _loss_title.find(EconomyShopTextConstants.HEADER_PROFIT + " -") >= 0, _loss_title
    )
    _check("会亏的货不再写「会亏」", _loss_title.find("会亏") < 0, _loss_title)
