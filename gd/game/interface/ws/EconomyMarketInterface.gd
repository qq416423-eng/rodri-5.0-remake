# 经营支柱 3a-2: 情报册
#
# 在据点界面和杂货铺里点「行情」打开（入口不变）。面板分两块，条目来自
# EconomyIntelUtils.get_intel_list()：
#   - 手里的货：背包里每种货一行，写已知的销路（KIND_SELL）「某城 卖 N 德里」；
#     没打听到就写「还没打听到销路」
#   - 去哪进货：KIND_BUY 写「某城 某货 买 N 德里」；KIND_DIR 只写方向「某城 某货 贵 / 平 / 贱」
#     （村民说的，没有数字）
#
# 每条带「听于第 N 天」。新鲜度三态（边界都在 EconomyIntelUtils 里）：
#   距今 ≤ FRESH_DAYS（10 天）        正常显示价
#   FRESH_DAYS < 距今 ≤ STALE_DAYS（20 天）  整行变灰，价前加「约」
#   距今 > STALE_DAYS                 条目留着，价变「???（旧消息）」，城名货名还在
#
# 行文字和新鲜度都是 static 纯函数（不进树、不读存档），测试按签名直接喂数据
# （gd/test/EconIntelBookTest.gd）。
#
# 用法：
#   var _panel := preload("res://tscn/game/interface/ws/EconomyMarketInterface.tscn").instantiate()
#   _parent.add_child(_panel)
#   _panel.open("MWCity0001")
#   _panel.close_sign.connect(_回调)
class_name EconomyMarketInterface
extends Control

signal close_sign()
# 保留给杂货铺：GoodsExchangeInterface 连着这个信号。情报册不改价格，所以不会再 emit。
signal price_modifier_changed()

const ROW_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyMarketRow.tscn")

# 情报条目的键名（和 EconomyIntelUtils 里写的一致，这里只读）
const INTEL_FIELD_KIND: String = "kind"
const INTEL_FIELD_LOCATION: String = "location_code"
const INTEL_FIELD_GOODS: String = "commodity_uid"
const INTEL_FIELD_PRICE: String = "price"
const INTEL_FIELD_HINT: String = "hint"
const INTEL_FIELD_DAY: String = "day"

# 新鲜度三态
const FRESH_NORMAL: int = 0
const FRESH_STALE: int = 1
const FRESH_OLD: int = 2

# 行颜色的三态：正常白 / 变灰 / 更暗（旧消息只剩城名货名）
const COLOR_FRESH: Color = Color(1.0, 1.0, 1.0, 1.0)
const COLOR_STALE: Color = Color(0.72, 0.72, 0.72, 1.0)
const COLOR_OLD: Color = Color(0.55, 0.55, 0.55, 1.0)

@onready var title_node: Label = $Panel / VBox / TitleRow / Title
@onready var close_button_node: Button = $Panel / VBox / TitleRow / CloseButton
@onready var hint_node: Label = $Panel / VBox / Hint
@onready var carried_title_node: Label = $Panel / VBox / Scroll / List / CarriedTitle
@onready var carried_list_node: VBoxContainer = $Panel / VBox / Scroll / List / CarriedList
@onready var buy_title_node: Label = $Panel / VBox / Scroll / List / BuyTitle
@onready var buy_list_node: VBoxContainer = $Panel / VBox / Scroll / List / BuyList

var location_code: String = ""


# 只用当前据点货架和玩家已打听的行情。试算不写存档，不补货，也不揭示外地现价。
var _examples: Array = []
var _example_idx := 0
var _example_title: Label
var _example_tip: Label
var _next_goods: Button


func _build_local_guide() -> void:
    var panel := $Panel as PanelContainer
    panel.offset_top = -286
    panel.offset_bottom = 286
    var stack := $Panel/VBox as VBoxContainer
    var line := HBoxContainer.new()
    line.add_theme_constant_override("separation", 14)
    stack.add_child(line)
    stack.move_child(line, 1)
    var text := VBoxContainer.new()
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    line.add_child(text)
    _example_title = EconomyPixelUiHelper.make_label("", 19, EconomyUiKit.COLOR_ACCENT, false)
    _example_tip = EconomyPixelUiHelper.make_label("", 17, EconomyUiKit.COLOR_TEXT, false)
    for label in [_example_title, _example_tip]:
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        text.add_child(label)
    _next_goods = EconomyPixelUiHelper.make_native_btn("换一种货", Vector2(154, 52), 17)
    _next_goods.pressed.connect(_next_example)
    line.add_child(_next_goods)
    hint_node.add_theme_font_size_override("font_size", 16)
    close_button_node.custom_minimum_size = Vector2(100, 46)


func _fill_local_guide() -> void:
    _examples.clear()
    _example_idx = 0
    if EconomyPriceUtils.has_grocery(location_code):
        var shelf: Array = WSLocationData.get_city_data(location_code).get("goods_grocery", [])
        for item in shelf:
            var uid := str(item.get("item", {}).get("uid", ""))
            if uid == "" or int(item.get("count", 0)) < 1 or not GoodsUtils.is_commodity(uid):
                continue
            var ratio := EconomyPriceUtils.get_location_price_ratio(location_code, uid)
            var cost := EconomyPriceUtils.get_buy_unit_price(uid, ratio)
            if cost > 0:
                _examples.append({"uid": uid, "cost": cost, "ratio": ratio})
    # 先展示买得起的货，同等条件下先看本地折扣最大的。
    var money: int = WSData.get_player_money() if not _examples.is_empty() else 0
    _examples.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        if (a.cost <= money) != (b.cost <= money):
            return a.cost <= money
        return a.ratio < b.ratio if a.ratio != b.ratio else a.cost < b.cost
    )
    _next_goods.visible = _examples.size() > 1
    _display_example()


func _next_example() -> void:
    if not _examples.is_empty():
        _example_idx = (_example_idx + 1) % _examples.size()
        _display_example()


func _display_example() -> void:
    if _examples.is_empty():
        _example_title.text = "第一次跑商怎么做？"
        _example_tip.text = "先去有货的杂货铺少买一件，再到别处看卖价。卖价比买价高，才有差价可赚。"
        return
    var item: Dictionary = _examples[_example_idx]
    _example_title.text = "本地杂货铺  ·  %s  先买 1 件约 %d 德里" % [EconomyPriceUtils.get_goods_name(item.uid), item.cost]
    var shortfall: int = item.cost - WSData.get_player_money()
    if shortfall > 0:
        _example_tip.text = "买一件还差 %d 德里。先看看手里的货能卖多少，记得留出军饷。" % shortfall
    else:
        _example_tip.text = "到别处卖到 %d 德里才有差价。先少买试试，路费和军饷另算。" % (item.cost + 1)


func _ready() -> void:
    _build_local_guide()
    CommonUtils.set_text(title_node, EconomyTextConstants.TITLE_INTEL_BOOK)
    close_button_node.text = (EconomyTextConstants.BTN_CLOSE)
    CommonUtils.set_text(hint_node, EconomyTextConstants.INTEL_HINT)
    CommonUtils.set_text(carried_title_node, EconomyTextConstants.TITLE_INTEL_CARRIED)
    CommonUtils.set_text(buy_title_node, EconomyTextConstants.TITLE_INTEL_WHERE_BUY)
    $Panel.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    EconomyUiKit.apply_button_style(close_button_node)
    close_button_node.pressed.connect(close_panel)
    hide()


# 打开面板并刷新
func open(_location_code: String) -> void:
    location_code = _location_code
    $Panel/VBox/Scroll.scroll_vertical = 0
    show()
    refresh()


func close_panel() -> void:
    hide()
    close_sign.emit()


func refresh() -> void:
    refresh_with_intel(EconomyIntelUtils.get_intel_list())


# 用给定的情报列表刷新（refresh() 就是这么调的；测试可以直接喂数据，不用等存档）
func refresh_with_intel(_intel_list: Array) -> void:
    CommonUtils.set_text(title_node, EconomyTextConstants.TITLE_INTEL_BOOK)
    var _today: int = int(WSData.get_system_counter())
    _fill_local_guide()
    _fill_carried_list(_intel_list, _today)
    _fill_buy_list(_intel_list, _today)


# ------------------------------------------------------------------ 两块列表

# 手里的货：背包里每种货一行（没在背包里的货一行都不列）
func _fill_carried_list(_intel_list: Array, _today: int) -> void:
    var counts := EconomyPriceUtils.get_carried_commodity_count_dic()
    var _carried_uid_list: Array = counts.keys()
    _carried_uid_list.sort()
    if _carried_uid_list.is_empty():
        _add_empty_label(carried_list_node, EconomyTextConstants.INTEL_EMPTY_CARRIED)
        return

    var by_goods: Dictionary = {}
    for entry in _intel_list:
        if not entry is Dictionary or str(entry.get(INTEL_FIELD_KIND, "")) != EconomyIntelUtils.KIND_SELL:
            continue
        var uid := str(entry.get(INTEL_FIELD_GOODS, ""))
        if not counts.has(uid):
            continue
        if not by_goods.has(uid):
            by_goods[uid] = []
        by_goods[uid].append(entry)
    var costs := EconomyIntelUtils.get_carried_costs(counts)
    _prepare_rows(carried_list_node, counts.size())
    for index in _carried_uid_list.size():
        var _goods_uid: String = _carried_uid_list[index]
        var _entry: Dictionary = pick_best_sell_entry(get_sell_entry_list(by_goods.get(_goods_uid, []), _goods_uid), _today)
        var _day: int = -1
        var _freshness: int = FRESH_NORMAL
        if not _entry.is_empty():
            _day = int(_entry.get(INTEL_FIELD_DAY, 0))
            _freshness = get_freshness(_day, _today)
        _add_row(
            carried_list_node, index, _goods_uid, build_carried_line(_goods_uid, _entry, _today), _day, _freshness, counts[_goods_uid], costs[_goods_uid]
        )


# 去哪进货：便宜的城 + 村民说的方向
func _fill_buy_list(_intel_list: Array, _today: int) -> void:
    var _entry_list: Array = get_buy_entry_list(_intel_list)
    if _entry_list.is_empty():
        _add_empty_label(buy_list_node, EconomyTextConstants.INTEL_EMPTY_WHERE)
        return

    _prepare_rows(buy_list_node, _entry_list.size())
    for index in _entry_list.size():
        var _entry: Dictionary = _entry_list[index]
        var _day: int = int(_entry.get(INTEL_FIELD_DAY, 0))
        _add_row(
            buy_list_node, index,
            str(_entry.get(INTEL_FIELD_GOODS, "")),
            build_buy_line(_entry, _today),
            _day,
            get_freshness(_day, _today)
        )


# 两个列表各自复用行，离开列表的控件立即摘下，避免残留旧标题或空行。
func _prepare_rows(list: VBoxContainer, size: int) -> void:
    for index in range(list.get_child_count() - 1, -1, -1):
        var child := list.get_child(index)
        if index >= size or not child is EconomyMarketRow:
            list.remove_child(child)
            child.queue_free()


func _add_row(
    _list_node: VBoxContainer, index: int, _goods_uid: String, _text: String, _day: int,
    _freshness: int, count: int = 0, cost: int = 0
) -> void:
    var _row: EconomyMarketRow
    if index < _list_node.get_child_count():
        _row = _list_node.get_child(index)
    else:
        _row = ROW_SCENE.instantiate()
        _list_node.add_child(_row)
    _row.init_row(_goods_uid, _text, _day, _freshness)
    if count > 0:
        var goods := "%s × %d" % [EconomyPriceUtils.get_goods_name(_goods_uid), count]
        if cost > 0:
            goods += "   买入均价 %d 德里" % cost
        var caption := _row.get_node_or_null("GoodsCaption") as Label
        if caption == null:
            caption = EconomyPixelUiHelper.make_label(goods, 16, EconomyUiKit.COLOR_TEXT, false)
            caption.name = "GoodsCaption"
            caption.custom_minimum_size.x = 312
            caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            _row.add_child(caption)
            _row.move_child(caption, 1)
        else:
            caption.text = goods


func _add_empty_label(_list_node: VBoxContainer, _text: String) -> void:
    _prepare_rows(_list_node, 0)
    var _empty_label: Label = Label.new()
    CommonUtils.set_text(_empty_label, _text)
    _empty_label.modulate = EconomyConfig.PRICE_COLOR_FLAT
    _list_node.add_child(_empty_label)


# ------------------------------------------------------------------ 规则（纯函数，测试直接用）

# 新鲜度三态。_today 和 _day 都是第几天（WSData.system_counter 取整）
static func get_freshness(_day: int, _today: int) -> int:
    var _age: int = _today - _day
    if _age <= EconomyIntelUtils.FRESH_DAYS:
        return FRESH_NORMAL
    if _age <= EconomyIntelUtils.STALE_DAYS:
        return FRESH_STALE
    return FRESH_OLD


# 价的三态写法：正常 / 加「约」/ 旧消息
static func format_price(_price: int, _freshness: int) -> String:
    if _freshness == FRESH_OLD:
        return EconomyTextConstants.INTEL_PRICE_OLD
    if _freshness == FRESH_STALE:
        return StringUtils.replace(EconomyTextConstants.INTEL_PRICE_ABOUT, [_price])
    return StringUtils.replace(EconomyTextConstants.INTEL_PRICE, [_price])


# 行颜色的三态
static func get_row_modulate(_freshness: int) -> Color:
    if _freshness == FRESH_STALE:
        return COLOR_STALE
    if _freshness == FRESH_OLD:
        return COLOR_OLD
    return COLOR_FRESH


# 背包里每种货的 uid（去重、排好序，方便测试和显示都稳定）
static func get_carried_uid_list() -> Array:
    var _result: Array = []
    var _carried_dic: Dictionary = EconomyPriceUtils.get_carried_commodity_count_dic()
    for _goods_uid: String in _carried_dic.keys():
        _result.append(_goods_uid)
    _result.sort()
    return _result


# 某种货的已知销路（KIND_SELL）。价高的排前面，同价新鲜的排前面
static func get_sell_entry_list(_intel_list: Array, _goods_uid: String) -> Array:
    var _result: Array = []
    for _entry in _intel_list:
        if not (_entry is Dictionary):
            continue
        if str(_entry.get(INTEL_FIELD_KIND, "")) != EconomyIntelUtils.KIND_SELL:
            continue
        if str(_entry.get(INTEL_FIELD_GOODS, "")) != _goods_uid:
            continue
        _result.append(_entry)
    _result.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        var _price_a: int = int(_a.get(INTEL_FIELD_PRICE, 0))
        var _price_b: int = int(_b.get(INTEL_FIELD_PRICE, 0))
        if _price_a != _price_b:
            return _price_a > _price_b
        return int(_a.get(INTEL_FIELD_DAY, 0)) > int(_b.get(INTEL_FIELD_DAY, 0))
    )
    return _result


# 手里的货一行只写一条销路：卖得最贵的那座城（写两条孩子就看不过来了）
static func pick_best_sell_entry(_sell_entry_list: Array, today: int = -1) -> Dictionary:
    # 同一档内仍按价高优先，过期高价不再挤掉新打听到的销路。
    var best := {}
    var tier := FRESH_OLD + 1
    for entry in _sell_entry_list:
        if not entry is Dictionary:
            continue
        var age := get_freshness(int(entry.get(INTEL_FIELD_DAY, 0)), today)
        if age < tier:
            best = entry
            tier = age
            if tier == FRESH_NORMAL:
                break
    return best


# 手里的货那一行的字：{城} 卖 {价}；没打听到就写「还没打听到销路」
static func build_carried_line(_goods_uid: String, _entry: Dictionary, _today: int) -> String:
    if _entry.is_empty():
        return EconomyTextConstants.INTEL_CARRIED_NO_ROUTE
    var _price_text: String = format_price(
        int(_entry.get(INTEL_FIELD_PRICE, 0)),
        get_freshness(int(_entry.get(INTEL_FIELD_DAY, 0)), _today)
    )
    return StringUtils.replace(EconomyTextConstants.INTEL_CARRIED_SELL, [
        WSLocationData.get_location_name(str(_entry.get(INTEL_FIELD_LOCATION, ""))),
        _price_text,
    ])


# 去哪进货那一行的字：KIND_BUY 带数字，KIND_DIR 只有方向
static func build_buy_line(_entry: Dictionary, _today: int) -> String:
    var _location_name: String = WSLocationData.get_location_name(str(_entry.get(INTEL_FIELD_LOCATION, "")))
    var _goods_name: String = EconomyPriceUtils.get_goods_name(str(_entry.get(INTEL_FIELD_GOODS, "")))
    var _freshness: int = get_freshness(int(_entry.get(INTEL_FIELD_DAY, 0)), _today)

    if str(_entry.get(INTEL_FIELD_KIND, "")) == EconomyIntelUtils.KIND_DIR:
        # 村民只给方向，没有数字：变灰的那一档没有「约」可加，旧的整句换成旧消息
        var _dir_text: String = get_dir_text(str(_entry.get(INTEL_FIELD_HINT, "")))
        if _freshness == FRESH_OLD:
            _dir_text = EconomyTextConstants.INTEL_PRICE_OLD
        return StringUtils.replace(EconomyTextConstants.INTEL_DIR_LINE, [_location_name, _goods_name, _dir_text])

    return StringUtils.replace(EconomyTextConstants.INTEL_BUY_LINE, [
        _location_name,
        _goods_name,
        format_price(int(_entry.get(INTEL_FIELD_PRICE, 0)), _freshness),
    ])


static func get_dir_text(_hint: String) -> String:
    if StringUtils.is_empty(_hint):
        return EconomyTextConstants.INTEL_DIR_FLAT
    return _hint


# 「去哪进货」要列的条目：KIND_BUY 按价从低到高，然后 KIND_DIR（村民说的方向）。
# 同城同货既有打听来的价、又有村民说的方向时，只留带价的那条（一个货不写两行）。
static func get_buy_entry_list(_intel_list: Array) -> Array:
    var _buy_by_key: Dictionary = {}
    var _dir_list: Array = []
    for _entry in _intel_list:
        if not (_entry is Dictionary):
            continue
        var _kind: String = str(_entry.get(INTEL_FIELD_KIND, ""))
        if _kind != EconomyIntelUtils.KIND_BUY and _kind != EconomyIntelUtils.KIND_DIR:
            continue
        if StringUtils.is_empty(str(_entry.get(INTEL_FIELD_GOODS, ""))):
            continue
        var _key: String = get_entry_key(_entry)
        if _kind == EconomyIntelUtils.KIND_DIR:
            _dir_list.append(_entry)
            continue
        # 同一个城同一个货只留最便宜的那条
        if _buy_by_key.has(_key) \
                and int(_buy_by_key[_key].get(INTEL_FIELD_PRICE, 0)) <= int(_entry.get(INTEL_FIELD_PRICE, 0)):
            continue
        _buy_by_key[_key] = _entry

    var _result: Array = _buy_by_key.values()
    _result.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        return int(_a.get(INTEL_FIELD_PRICE, 0)) < int(_b.get(INTEL_FIELD_PRICE, 0))
    )
    for _entry: Dictionary in _dir_list:
        if _buy_by_key.has(get_entry_key(_entry)):
            continue
        _result.append(_entry)
    return _result


static func get_entry_key(_entry: Dictionary) -> String:
    return str(_entry.get(INTEL_FIELD_LOCATION, "")) + "|" + str(_entry.get(INTEL_FIELD_GOODS, ""))


# 点面板外面的暗色区域 = 关闭
func _on_dim_gui_input(_event: InputEvent) -> void:
    if _event is InputEventMouseButton:
        var _mouse_event: InputEventMouseButton = _event
        if _mouse_event.pressed and _mouse_event.button_index == MOUSE_BUTTON_LEFT:
            close_panel()
