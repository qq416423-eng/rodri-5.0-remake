# 经营支柱 M3: 布告栏界面
#
# 据点界面里点「布告栏」打开。板面只留悬赏（一个据点 30 天最多 3 轮、每轮 1~2 条），
# 每张卡写着目标队伍、所在位置、大致强度、赏金、期限，点「接下悬赏」后目标进追踪面板和大地图标记。
# 空榜不空白：板顶一行「这阵子没人挂悬赏，路上去问问」，下面是一块原版木牌。
# 底板用原版木板（tscn/game/interface/base/BoardBackground.tscn，resource/interface/board_background.png），
# 不用纯色块，也不在代码里画扁平底板。
# 数据全部来自 util/EconomyBountyUtils.gd 和 constant/EconomyBountyConstants.gd，这里只负责显示。
class_name EconomyBountyBoardInterface extends Control


@onready var panel_node: PanelContainer = $Panel
@onready var mask_node: ColorRect = $Mask
@onready var title_node: Label = $Panel / Margin / VBox / TitleRow / Title
@onready var hint_node: Label = $Panel / Margin / VBox / Hint
@onready var empty_hint_node: Label = $Panel / Margin / VBox / EmptyHint
@onready var cards_root_node: HBoxContainer = $Panel / Margin / VBox / CardsRoot
@onready var close_button_node: Button = $Panel / Margin / VBox / TitleRow / CloseButton

# 告示区：挂在 CardsRoot 下面，代码里建，不用改 tscn
var notice_root_node: VBoxContainer = null

# 空榜时那块木牌，和原版公告牌（GameAnnouncement）用的是同一张图
const SIGNBOARD_TEXTURE: Texture2D = preload("res://resource/illustration/wooden_signboard.png")

# 订单卡里一行字能用多宽：卡 300 - 边距 12×2 - 底板内边距 12×2 = 252。
# 三张卡（急单 + 板上两张）并排时每张都只有 300 宽，长名字得在这个宽度里摆下
const CARD_TEXT_WIDTH: float = EconomyConfig.BOUNTY_CARD_WIDTH - 24.0 - 24.0
# 卡里正文的字号小一档：18 号字一行只能放 15 个字，「赏金：2000 德里 · 押金：400 德里」
# 这种 18 个字的一行会把卡撑到 345 宽，三张并排就出屏了
const CARD_FONT_SIZE: int = 15

# 经营支柱 M4 / v3.1: 订单页与本地市集页的页签、执照条和放弃确认框（都在代码里建，不改 tscn）
const TAB_BOUNTY: String = "bounty"
const TAB_ORDER: String = "order"
const Partnership = preload("res://gd/util/EconomyPartnershipUtils.gd")
const MarketNames = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const TAB_PARTNER := "partner"
const TAB_MARKET: String = "market"
const CONFIRM_BOX_SCENE: PackedScene = preload("res://tscn/game/interface/other/ConfirmBox.tscn")

var tab_row_node: HBoxContainer = null
var tab_bounty_button: Button = null
var tab_order_button: Button = null
var _new_cities_only := false
var tab_partner_button: Button
var tab_market_button: Button = null
var license_root_node: VBoxContainer = null
var confirm_box_node: ConfirmBox = null
# 现在停在哪个页签（bounty / order / market）
var current_tab: String = TAB_BOUNTY
# 等着确认放弃的那张订单
var _pending_abandon_id: String = ""


signal close_sign()

var location_code: String = ""


func _ready() -> void :
    CommonUtils.set_text(title_node, EconomyBountyTextConstants.TITLE)
    CommonUtils.set_text(hint_node, EconomyBountyTextConstants.HINT)
    close_button_node.text = EconomyBountyTextConstants.BTN_CLOSE
    # 底板是原版木板（Board 节点），面板自己不再画背景
    panel_node.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    EconomyUiKit.apply_button_style(close_button_node)
    notice_root_node = VBoxContainer.new()
    notice_root_node.name = "NoticeRoot"
    notice_root_node.add_theme_constant_override("separation", 4)
    cards_root_node.get_parent().add_child(notice_root_node)
    _build_tabs()
    _build_license_root()
    _build_confirm_box()
    _fit_to_screen()


func init(_location_code: String) -> void :
    location_code = _location_code
    _new_cities_only = false
    # 每次打开都从悬赏页开始（订单页只给城市开）
    current_tab = TAB_BOUNTY
    _pending_abandon_id = ""
    if confirm_box_node != null:
        confirm_box_node.hide()
    _refresh_tabs()
    # 每次打开都把面板大小摆回原位。上次被内容撑大后尺寸会残留，再打开就变成巨大的面板、关闭按钮被顶到屏幕外
    _fit_to_screen()
    refresh()


# 面板大小跟着屏幕走，并清掉上次残留的尺寸。订单页内容多，多给一点高度
func _fit_to_screen() -> void :
    var _view: Vector2 = get_viewport_rect().size
    var _width: float = clampf(_view.x - 24.0, 320.0, 1040.0)
    var _height_cap: float = 680.0 if (current_tab in [TAB_ORDER, TAB_MARKET, TAB_PARTNER]) else 500.0
    var _height: float = clampf(_view.y - 24.0, 240.0, _height_cap)
    panel_node.offset_left = -_width * 0.5
    panel_node.offset_top = -_height * 0.5
    panel_node.offset_right = _width * 0.5
    panel_node.offset_bottom = _height * 0.5


# ------------------------------------------------------------------ 刷新

func refresh() -> void :
    _clear_cards()
    if current_tab == TAB_PARTNER:
        _refresh_partner_page()
        return
    if current_tab == TAB_ORDER:
        _refresh_order_page()
        return
    if current_tab == TAB_MARKET:
        _refresh_market_page()
        return
    _refresh_bounty_page()


func _clear_cards() -> void :
    for _child in cards_root_node.get_children():
        cards_root_node.remove_child(_child)
        _child.queue_free()


# 悬赏页（原版内容，一行不改）
func _refresh_bounty_page() -> void :
    # 悬赏页自己的提示（订单页会把它换成订单说明，切回来要换回来）
    CommonUtils.set_text(hint_node, EconomyBountyTextConstants.HINT)
    var _board: Dictionary = EconomyBountyUtils.get_board(location_code)
    var _slots: Array = _board.get("slots", [])
    for _bounty: Dictionary in _slots:
        cards_root_node.add_child(_build_card(_bounty))
    _refresh_notices()
    # 空榜：板顶一行提示，下面挂一块原版木牌，不留三张空卡
    empty_hint_node.text = EconomyBountyTextConstants.EMPTY_BOARD_HINT
    empty_hint_node.visible = _slots.is_empty()
    if _slots.is_empty():
        cards_root_node.add_child(_build_empty_signboard())


func _build_card(_bounty: Dictionary) -> Control:
    var _tier: String = str(_bounty.get(EconomyBountyConstants.FIELD_TIER, ""))
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    var _vbox: VBoxContainer = _build_card_root(_tier)

    _vbox.add_child(_build_tier_row(_bounty))

    var _name_label: Label = Label.new()
    _name_label.text = EconomyBountyUtils.get_team_name(_team_code)
    _name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _vbox.add_child(_name_label)

    _vbox.add_child(_build_row(EconomyBountyUtils.get_position_text(_bounty)))
    _vbox.add_child(_build_row(EconomyBountyTextConstants.ROW_STRENGTH.format([EconomyBountyUtils.get_strength(_bounty)])))
    _vbox.add_child(_build_row(EconomyBountyTextConstants.ROW_REWARD.format([int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0))])))
    _vbox.add_child(_build_row(EconomyBountyTextConstants.ROW_DEADLINE.format([_get_deadline_text(_bounty)])))
    # 卡片被拉满高度时，按钮留在卡片底部，上面留白，不让按钮悬在半空
    var _spacer: Control = Control.new()
    _spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _vbox.add_child(_spacer)

    var _accept_button: Button = EconomyUiKit.make_button(EconomyBountyTextConstants.BTN_ACCEPT, Vector2(120, 40))
    _accept_button.pressed.connect(_on_accept_pressed.bind(str(_bounty.get(EconomyBountyConstants.FIELD_ID, ""))))
    _vbox.add_child(_accept_button)
    return _vbox.get_parent().get_parent()


# 传闻：标题一行 + 2~3 条小故事（第三轮把人口/余粮/强盗三行数字换掉了）
func _refresh_notices() -> void:
    for _child in notice_root_node.get_children():
        notice_root_node.remove_child(_child)
        _child.queue_free()
    var _lines: Array = EconomyBountyUtils.get_notice_lines(location_code)
    if _lines.is_empty():
        return
    var _title: Label = _build_row(EconomyBountyTextConstants.NOTICE_TITLE)
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice_root_node.add_child(_title)
    for _line: String in _lines:
        var _label: Label = _build_row(_line)
        _label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        notice_root_node.add_child(_label)


# 空榜时板面不空白：原版木牌（resource/illustration/wooden_signboard.png，和 GameAnnouncement 同一张）
func _build_empty_signboard() -> Control:
    var _signboard: TextureRect = TextureRect.new()
    _signboard.texture = SIGNBOARD_TEXTURE
    _signboard.custom_minimum_size = Vector2(SIGNBOARD_TEXTURE.get_width(), SIGNBOARD_TEXTURE.get_height())
    _signboard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _signboard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _signboard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _signboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _signboard.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    _signboard.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    return _signboard


# 一张卡：面板 → 边距 → 竖排
func _build_card_root(_tier: String, _separation: int = 8) -> VBoxContainer:
    var _panel: PanelContainer = PanelContainer.new()
    _panel.custom_minimum_size = Vector2(EconomyConfig.BOUNTY_CARD_WIDTH, 0)
    _panel.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(12.0))
    # 卡就 300 宽，不随面板拉伸（只有一条悬赏时也不会拉成一整条横幅）
    _panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    var _margin: MarginContainer = MarginContainer.new()
    _margin.add_theme_constant_override("margin_left", 12)
    _margin.add_theme_constant_override("margin_top", 10)
    _margin.add_theme_constant_override("margin_right", 12)
    _margin.add_theme_constant_override("margin_bottom", 10)
    _panel.add_child(_margin)
    var _vbox: VBoxContainer = VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", _separation)
    _margin.add_child(_vbox)
    return _vbox


# 档位行：城市/首领悬赏用星星（弱 1 颗、中 2 颗、强 3 颗）加档位字；
# 村民委派没有档位，直接写「村民委托」
func _build_tier_row(_bounty: Dictionary) -> Control:
    var _tier: String = str(_bounty.get(EconomyBountyConstants.FIELD_TIER, ""))
    var _kind: String = str(_bounty.get(EconomyBountyConstants.FIELD_KIND, EconomyBountyConstants.KIND_CITY))
    var _hbox: HBoxContainer = HBoxContainer.new()
    _hbox.alignment = BoxContainer.ALIGNMENT_CENTER
    _hbox.add_theme_constant_override("separation", 2)
    if _kind == EconomyBountyConstants.KIND_VILLAGER:
        var _kind_label: Label = Label.new()
        _kind_label.text = EconomyBountyTextConstants.KIND_VILLAGER
        _hbox.add_child(_kind_label)
        return _hbox
    var _star_count: int = maxi(EconomyBountyConstants.TIER_LIST.find(_tier) + 1, 1)
    var _star_color: Color = EconomyConfig.BOUNTY_TIER_COLOR.get(_tier, CommonConstants.COLOR_ENUM.GREY)
    var _star_texture: Texture2D = EconomyUiKit.icon("tier_star", "star_icon_14_03")
    for _index in range(_star_count):
        var _star: TextureRect = EconomyUiKit.make_icon(_star_texture, Vector2(28, 28))
        _star.modulate = _star_color
        _hbox.add_child(_star)
    var _label: Label = Label.new()
    if _kind == EconomyBountyConstants.KIND_BOSS:
        _label.text = EconomyBountyTextConstants.KIND_BOSS
    else:
        _label.text = EconomyBountyUtils.get_tier_text(_tier)
    _hbox.add_child(_label)
    return _hbox


func _build_row(_text: String) -> Label:
    var _label: Label = Label.new()
    _label.text = _text
    # 不能开自动换行：标签宽度还是 0 时算最小高度，会把整块面板撑到屏幕外
    return _label


# 卡上那一行「到 X 卖 N 件货」。城名 + 货名太长时在「件」后面换行，
# 不让它在货名中间断开（「到 阿尔塔利斯 卖 5 件大型的粗糙干」+「豆」这种）
func _make_dest_text(_city: String, _count: int, _goods_name: String) -> String:
    var _text: String = EconomyOrderTextConstants.ROW_DEST.format([_city, _count, _goods_name])
    var _need: float = get_theme_font("font").get_string_size(
        _text, HORIZONTAL_ALIGNMENT_LEFT, -1, CARD_FONT_SIZE
    ).x
    if _need <= CARD_TEXT_WIDTH:
        return _text
    return EconomyOrderTextConstants.ROW_DEST.format([_city, _count, ""]) + "\n" + _goods_name


# 订单卡里的一行字：字号小一档（见 CARD_FONT_SIZE），三张卡才并排得下
func _build_card_row(_text: String) -> Label:
    var _label: Label = _build_row(_text)
    _label.add_theme_font_size_override("font_size", CARD_FONT_SIZE)
    return _label


# 期限只写还剩几天：板上是「期限：6 天」，不是「期限：还剩 6 天」（后者是追踪面板的说法）
func _get_deadline_text(_bounty: Dictionary) -> String:
    var _due_day: int = int(_bounty.get(EconomyBountyConstants.FIELD_DUE_DAY, -1))
    if _due_day < 0:
        return EconomyBountyTextConstants.DEADLINE_NO_LIMIT
    var _days_left: int = _due_day - int(WSData.get_system_counter())
    if _days_left > 0:
        return EconomyBountyTextConstants.DEADLINE_DAYS.format([_days_left])
    if _days_left == 0:
        return EconomyBountyTextConstants.DEADLINE_TODAY
    return EconomyBountyTextConstants.DEADLINE_OVERDUE


# ------------------------------------------------------------------ 接悬赏

func _on_accept_pressed(_bounty_id: String) -> void :
    var _result: Dictionary = EconomyBountyUtils.accept_bounty(location_code, _bounty_id)
    if not bool(_result.get("ok", false)):
        match str(_result.get("reason", "")):
            "too_many":
                GlobalMessageInterface.add_message(
                    MessageConstants.MESSAGE_ENUM.BOUNTY_REJECT_FULL, [EconomyConfig.BOUNTY_MAX_ACCEPTED]
                )
            "already_accepted":
                GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.BOUNTY_REJECT_ALREADY)
            "already_on_map":
                GlobalMessageInterface.add_message(MessageConstants.BOUNTY_REJECT_ON_MAP)
            "spawn_failed":
                GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.BOUNTY_REJECT_SPAWN)
    refresh()


func _on_close_button_pressed() -> void :
    hide()
    emit_signal("close_sign")


# 点面板外面的暗色区域也能关
func _on_mask_gui_input(_event: InputEvent) -> void :
    if _event is InputEventMouseButton:
        var _mouse_event: InputEventMouseButton = _event
        if _mouse_event.pressed and _mouse_event.button_index == MOUSE_BUTTON_LEFT:
            _on_close_button_pressed()


# ------------------------------------------------------------------ 给测试用

# 板上的悬赏卡数（空榜时是 0；空榜那块木牌不算卡）
func get_card_count() -> int:
    var _count: int = 0
    for _child in cards_root_node.get_children():
        if _child is PanelContainer:
            _count += 1
    return _count


# 空榜时是不是挂了一块原版木牌
func has_empty_signboard() -> bool:
    for _child in cards_root_node.get_children():
        if _child is TextureRect:
            return true
    return false


# 空榜提示那一行现在显示不显示
func is_empty_hint_visible() -> bool:
    return empty_hint_node.visible


func get_card_texts() -> Array:
    var _result: Array = []
    for _card in cards_root_node.get_children():
        var _texts: Array = []
        _collect_texts(_card, _texts)
        _result.append(_texts)
    return _result


func _collect_texts(_node: Node, _result: Array) -> void :
    if _node is Label:
        _result.append(str(_node.text))
    elif _node is Button:
        _result.append(str(_node.text))
    for _child in _node.get_children():
        _collect_texts(_child, _result)


# 模拟点第几张卡上的「接下悬赏」（测试用）
func press_accept(_index: int) -> void :
    var _buttons: Array = []
    for _card in cards_root_node.get_children():
        for _child in _card.get_children():
            _collect_buttons(_child, _buttons)
    if _index < 0 or _index >= _buttons.size():
        return
    _buttons[_index].pressed.emit()


func _collect_buttons(_node: Node, _result: Array) -> void :
    if _node is Button:
        _result.append(_node)
    for _child in _node.get_children():
        _collect_buttons(_child, _result)


# ------------------------------------------------------------------ M4 订单页

# 页签行：只有城市布告栏才有「订单」页。代码里建，不改 tscn
func _build_tabs() -> void :
    var _vbox: VBoxContainer = cards_root_node.get_parent()
    tab_row_node = HBoxContainer.new()
    tab_row_node.name = "TabRow"
    tab_row_node.alignment = BoxContainer.ALIGNMENT_CENTER
    tab_row_node.add_theme_constant_override("separation", 8)
    var _group: ButtonGroup = ButtonGroup.new()
    tab_bounty_button = _make_tab_button(EconomyOrderTextConstants.TAB_BOUNTY, _group)
    tab_bounty_button.pressed.connect(_on_tab_pressed.bind(TAB_BOUNTY))
    tab_order_button = _make_tab_button(EconomyOrderTextConstants.TAB_ORDER, _group)
    tab_order_button.pressed.connect(_on_tab_pressed.bind(TAB_ORDER))
    tab_market_button = _make_tab_button("本地市集", _group)
    tab_market_button.pressed.connect(_on_tab_pressed.bind(TAB_MARKET))
    tab_row_node.add_child(tab_bounty_button)
    tab_row_node.add_child(tab_order_button)
    tab_row_node.add_child(tab_market_button)
    tab_partner_button = _make_tab_button("合伙商路", _group)
    tab_partner_button.pressed.connect(_on_tab_pressed.bind(TAB_PARTNER))
    tab_row_node.add_child(tab_partner_button)
    _vbox.add_child(tab_row_node)
    _vbox.move_child(tab_row_node, 1)


func _make_tab_button(_text: String, _group: ButtonGroup) -> Button:
    var _button: Button = EconomyUiKit.make_button(_text, Vector2(120, 40))
    _button.toggle_mode = true
    _button.button_group = _group
    return _button


# 执照条：现在的档位 + 下一档的条件 + 「领执照」按钮
func _build_license_root() -> void :
    var _vbox: VBoxContainer = cards_root_node.get_parent()
    license_root_node = VBoxContainer.new()
    license_root_node.name = "LicenseRoot"
    license_root_node.visible = false
    license_root_node.add_theme_constant_override("separation", 4)
    _vbox.add_child(license_root_node)
    _vbox.move_child(license_root_node, cards_root_node.get_index())


func _build_confirm_box() -> void :
    confirm_box_node = CONFIRM_BOX_SCENE.instantiate()
    confirm_box_node.name = "AbandonConfirmBox"
    confirm_box_node.visible = false
    add_child(confirm_box_node)
    confirm_box_node.confirm.connect(_on_abandon_confirmed)
    confirm_box_node.cancel.connect(_on_abandon_canceled)


# 页签显示不显示：村庄、城堡没有订单页；本地市集覆盖全大陆 8 城与 39 村枢纽
func _refresh_tabs() -> void :
    var _has_order: bool = EconomyOrderUtils.is_order_location(location_code)
    var _has_market: bool = EconomyMarketBgUtils.is_market_board_location(location_code)
    if tab_order_button != null:
        tab_order_button.visible = _has_order
    if tab_market_button != null:
        tab_market_button.visible = _has_market
    if current_tab == TAB_ORDER and not _has_order:
        current_tab = TAB_BOUNTY
    var market = WSData.economy_data.get(MarketNames.DATA_KEY)
    var active_market := not (market is Dictionary) or bool(market.get("enabled", true))
    tab_partner_button.visible = _has_market and MarketNames.FEATURE_ENABLED and active_market
    tab_partner_button.button_pressed = current_tab == TAB_PARTNER and tab_partner_button.visible
    var phase: String = market.get("partnership", {}).get("active", {}).get("phase", "") if market is Dictionary else ""
    tab_partner_button.text = "商路 · 待办" if phase in ["sold", "stalled"] else "合伙商路"
    if current_tab == TAB_PARTNER and not tab_partner_button.visible:
        current_tab = TAB_BOUNTY
    if current_tab == TAB_MARKET and not _has_market:
        current_tab = TAB_BOUNTY
    if tab_bounty_button != null:
        tab_bounty_button.button_pressed = current_tab == TAB_BOUNTY
    if tab_order_button != null:
        tab_order_button.button_pressed = current_tab == TAB_ORDER
    if tab_market_button != null:
        tab_market_button.button_pressed = current_tab == TAB_MARKET
    if license_root_node != null:
        license_root_node.visible = current_tab == TAB_ORDER


func _on_tab_pressed(_tab: String) -> void :
    if current_tab == _tab:
        return
    current_tab = _tab
    _refresh_tabs()
    _fit_to_screen()
    refresh()


# 订单页：执照条 + 板上的订单卡 + 进行中的订单卡
func _refresh_order_page() -> void :
    # 板顶那一行：订单自己的说明（定稿 2.2 第 2 条），不是悬赏那句
    CommonUtils.set_text(hint_node, EconomyOrderTextConstants.HINT_ORDER)
    empty_hint_node.visible = false
    _refresh_notices_clear()
    _refresh_license_bar()

    var _slots: Array = EconomyOrderUtils.get_board_slots(location_code)
    # 急单只有货源城才有（第 4 步）；它和板上那两张并排，不单独占一行
    var _urgent: Dictionary = EconomyOrderUtils.get_urgent_order(location_code)
    var _active: Array = EconomyOrderUtils.get_active_order_list()

    var _root: VBoxContainer = VBoxContainer.new()
    _root.name = "OrderRoot"
    _root.add_theme_constant_override("separation", 8)
    _root.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cards_root_node.add_child(_root)

    # 急单卡和板上那两张并排一行（急单排最前面，一眼看得见）。
    # 急单自己占一行时，「急单 + 板上两张 + 进行中」三行加起来约 820 像素，
    # 超过 704 的屏高，面板被撑出屏外、「关闭」和「放弃订单」都点不到。
    if not _urgent.is_empty() or not _slots.is_empty():
        var _board_row: HBoxContainer = HBoxContainer.new()
        _board_row.alignment = BoxContainer.ALIGNMENT_CENTER
        _board_row.add_theme_constant_override("separation", 16)
        _root.add_child(_board_row)
        if not _urgent.is_empty():
            _board_row.add_child(_build_order_card(_urgent, false))
        for _order: Dictionary in _slots:
            _board_row.add_child(_build_order_card(_order, false))

    if _slots.is_empty() and _urgent.is_empty():
        empty_hint_node.text = EconomyOrderTextConstants.EMPTY_ORDER_HINT
        empty_hint_node.visible = true

    if not _active.is_empty():
        var _active_row: HBoxContainer = HBoxContainer.new()
        _active_row.alignment = BoxContainer.ALIGNMENT_CENTER
        _active_row.add_theme_constant_override("separation", 16)
        _root.add_child(_active_row)
        for _order: Dictionary in _active:
            _active_row.add_child(_build_order_card(_order, true))

    # 一张单都摆不出来时，板面不空白：挂一块原版木牌
    if _slots.is_empty() and _active.is_empty() and _urgent.is_empty():
        _root.add_child(_build_empty_signboard())


func _refresh_notices_clear() -> void :
    for _child in notice_root_node.get_children():
        notice_root_node.remove_child(_child)
        _child.queue_free()


func _refresh_license_bar() -> void :
    for _child in license_root_node.get_children():
        license_root_node.remove_child(_child)
        _child.queue_free()

    var _tier: int = EconomyOrderUtils.get_license_tier()
    var _name: String = EconomyOrderUtils.get_license_name(_tier)

    var _head: HBoxContainer = HBoxContainer.new()
    _head.alignment = BoxContainer.ALIGNMENT_CENTER
    _head.add_theme_constant_override("separation", 12)
    var _next_tier: int = EconomyOrderUtils.get_next_license_tier()
    var _name_label: Label = Label.new()
    if _next_tier < 0:
        _name_label.text = EconomyOrderTextConstants.LICENSE_MAX.format([_name])
    else:
        _name_label.text = EconomyOrderTextConstants.LICENSE_CURRENT_NEXT.format([
            _name, EconomyOrderUtils.get_license_name(_next_tier)
        ])
    _head.add_child(_name_label)

    if _next_tier >= 0:
        var _button: Button = EconomyUiKit.make_button(EconomyOrderTextConstants.BTN_LICENSE, Vector2(110, 40))
        _button.disabled = not EconomyOrderUtils.can_buy_license()
        _button.pressed.connect(_on_license_pressed)
        _head.add_child(_button)
    license_root_node.add_child(_head)

    if _next_tier < 0:
        return
    for _row: Dictionary in EconomyOrderUtils.get_license_condition_list():
        var _label: Label = Label.new()
        _label.text = str(_row.get("text", ""))
        _label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _label.add_theme_color_override(
            "font_color",
            EconomyUiKit.COLOR_GOOD if bool(_row.get("ok", false)) else EconomyUiKit.COLOR_DIM
        )
        license_root_node.add_child(_label)


# 一张订单卡（和悬赏卡同款底，300 宽）。_is_active 为真时是「进行中」那张：写已卖几件、带放弃按钮
func _build_order_card(_order: Dictionary, _is_active: bool) -> Control:
    var _vbox: VBoxContainer = _build_card_root(str(_order.get(EconomyOrderConstants.FIELD_TIER, "")), 6)

    var _head: HBoxContainer = HBoxContainer.new()
    _head.alignment = BoxContainer.ALIGNMENT_CENTER
    _head.add_theme_constant_override("separation", 6)
    var _goods_uid: String = str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))
    var _path: String = EconomyPriceUtils.get_goods_cover_path(_goods_uid)
    if _path != "" and ResourceLoader.exists(_path):
        _head.add_child(EconomyUiKit.make_icon(load(_path), Vector2(32, 32)))
    var _tier_label: Label = Label.new()
    _tier_label.text = EconomyOrderUtils.get_tier_text(
        str(_order.get(EconomyOrderConstants.FIELD_TIER, ""))
    )
    # 急单的档位字用红色，和两张普通单一眼分得开（只改字色，不加新节点、不加新美术）
    if str(_order.get(EconomyOrderConstants.FIELD_TIER, "")) == EconomyOrderConstants.TIER_URGENT:
        _tier_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
    _head.add_child(_tier_label)
    _vbox.add_child(_head)

    var _dest_city: String = LocationUtils.get_location_name_by_location_code(
        str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))
    )
    var _dest_count: int = int(_order.get(EconomyOrderConstants.FIELD_COUNT, 0))
    var _dest_goods: String = EconomyPriceUtils.get_goods_name(_goods_uid)
    var _dest_label: Label = _build_card_row(_make_dest_text(_dest_city, _dest_count, _dest_goods))
    _dest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    # 城名 + 货名长的单（到 阿尔塔利斯 卖 5 件大型的粗糙干豆）在卡里换行，不把卡撑到 360 宽。
    # 宽度必须先定死：自动换行的标签在宽度还是 0 时算最小高度，会把整块面板撑到屏幕外
    _dest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _dest_label.custom_minimum_size = Vector2(CARD_TEXT_WIDTH, 0)
    _vbox.add_child(_dest_label)

    # 赏金和押金一行、期限和已卖一行：两张卡同屏时面板压到 680 以内
    if not _is_active:
        _vbox.add_child(_build_card_row(EconomyOrderTextConstants.ROW_REWARD_DEPOSIT.format([
            int(_order.get(EconomyOrderConstants.FIELD_REWARD, 0)),
            int(_order.get(EconomyOrderConstants.FIELD_DEPOSIT, 0)),
        ])))
        _vbox.add_child(_build_card_row(EconomyOrderTextConstants.ROW_DEADLINE.format([
            EconomyOrderUtils.get_deadline_text(_order)
        ])))
    else:
        _vbox.add_child(_build_card_row(EconomyOrderTextConstants.ROW_DEADLINE_SOLD.format([
            EconomyOrderUtils.get_deadline_text(_order),
            int(_order.get(EconomyOrderConstants.FIELD_SOLD, 0)),
            int(_order.get(EconomyOrderConstants.FIELD_COUNT, 0)),
        ])))

    var _spacer: Control = Control.new()
    _spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _vbox.add_child(_spacer)

    var _order_id: String = str(_order.get(EconomyOrderConstants.FIELD_ID, ""))
    if _is_active:
        var _abandon_button: Button = EconomyUiKit.make_button(
            EconomyOrderTextConstants.BTN_ABANDON, Vector2(120, 40)
        )
        _abandon_button.pressed.connect(_on_abandon_pressed.bind(_order_id))
        _vbox.add_child(_abandon_button)
        return _vbox.get_parent().get_parent()

    var _block: String = EconomyOrderUtils.get_accept_block_reason(_order, location_code)
    var _button_text: String = EconomyOrderTextConstants.BTN_ACCEPT
    if _block == "license":
        _button_text = EconomyOrderTextConstants.BTN_NEED_LICENSE
    elif _block == "relation":
        _button_text = "城内关系差"
    elif _block == "money":
        _button_text = EconomyOrderTextConstants.BTN_NEED_MONEY
    elif _block == "full":
        _button_text = EconomyOrderTextConstants.BTN_IS_FULL

    var _accept_button: Button = EconomyUiKit.make_button(_button_text, Vector2(120, 40))
    _accept_button.disabled = _block != ""
    _accept_button.pressed.connect(_on_accept_order_pressed.bind(_order_id))
    _vbox.add_child(_accept_button)
    return _vbox.get_parent().get_parent()


func _on_accept_order_pressed(_order_id: String) -> void :
    var _result: Dictionary = EconomyOrderUtils.accept_order(location_code, _order_id)
    if not bool(_result.get("ok", false)):
        match str(_result.get("reason", "")):
            "money":
                GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.INSUFFICIENT_FUNDS)
            "full":
                GlobalMessageInterface.add_message(
                    MessageConstants.MESSAGE_ENUM.ORDER_REJECT_FULL,
                    [EconomyOrderUtils.get_max_active_count()]
                )
    refresh()


func _on_license_pressed() -> void :
    EconomyOrderUtils.buy_license()
    refresh()


# 放弃订单要再确认一次（押金不退）
func _on_abandon_pressed(_order_id: String) -> void :
    _pending_abandon_id = _order_id
    confirm_box_node.update_content(EconomyOrderTextConstants.CONFIRM_ABANDON)
    confirm_box_node.confirm_button_node.update_text(EconomyOrderTextConstants.CONFIRM_ABANDON_OK)
    confirm_box_node.open()


func _on_abandon_confirmed() -> void :
    if _pending_abandon_id == "":
        return
    EconomyOrderUtils.abandon_order(_pending_abandon_id)
    _pending_abandon_id = ""
    refresh()


func _on_abandon_canceled() -> void :
    _pending_abandon_id = ""


# ------------------------------------------------------------------ 订单页给测试用

func get_tab_count() -> int:
    if tab_row_node == null:
        return 0
    var _count: int = 0
    for _child in tab_row_node.get_children():
        if _child is Button and _child.visible:
            _count += 1
    return _count


func has_order_tab() -> bool:
    return tab_order_button != null and tab_order_button.visible


# 板顶那一行提示（订单页和悬赏页各一句，切页时要跟着换）
func get_hint_text() -> String:
    return str(hint_node.text)


func has_market_tab() -> bool:
    return tab_market_button != null and tab_market_button.visible


func press_tab(_tab: String) -> void :
    if _tab == TAB_PARTNER:
        if tab_partner_button.visible:
            _on_tab_pressed(TAB_PARTNER)
        return
    if _tab == TAB_ORDER:
        if tab_order_button != null and tab_order_button.visible:
            _on_tab_pressed(TAB_ORDER)
        return
    if _tab == TAB_MARKET:
        if tab_market_button != null and tab_market_button.visible:
            _on_tab_pressed(TAB_MARKET)
        return
    _on_tab_pressed(TAB_BOUNTY)


# 订单页上的卡：板上能接的几张 + 进行中的几张
func get_order_card_count() -> int:
    var _root: Node = _get_order_root()
    if _root == null:
        return 0
    var _count: int = 0
    for _row in _root.get_children():
        if not (_row is HBoxContainer):
            continue
        for _child in _row.get_children():
            if _child is PanelContainer:
                _count += 1
    return _count


# 订单页上最宽的那张卡：卡被长城名撑宽时能量出来（实拍目检用）
func get_max_order_card_width() -> float:
    var _result: float = 0.0
    var _root: Node = _get_order_root()
    if _root == null:
        return _result
    for _row in _root.get_children():
        if not (_row is HBoxContainer):
            continue
        for _child in _row.get_children():
            if _child is Control:
                _result = maxf(_result, (_child as Control).size.x)
    return _result


func get_order_card_texts() -> Array:
    var _result: Array = []
    var _root: Node = _get_order_root()
    if _root == null:
        return _result
    for _row in _root.get_children():
        if not (_row is HBoxContainer):
            continue
        for _card in _row.get_children():
            var _texts: Array = []
            _collect_texts(_card, _texts)
            _result.append(_texts)
    return _result


func _get_order_root() -> Node:
    for _child in cards_root_node.get_children():
        if _child.name == "OrderRoot":
            return _child
    return null


# 执照条上现在显示的几行字
func get_license_texts() -> Array:
    var _result: Array = []
    if license_root_node == null:
        return _result
    _collect_texts(license_root_node, _result)
    return _result


func get_license_button() -> Button:
    if license_root_node == null:
        return null
    var _buttons: Array = []
    _collect_buttons(license_root_node, _buttons)
    if _buttons.is_empty():
        return null
    return _buttons[0]


# 模拟点订单页上的第 _index 个按钮（接单 / 放弃订单）
func press_order_button(_index: int) -> void :
    var _root: Node = _get_order_root()
    if _root == null:
        return
    var _buttons: Array = []
    _collect_buttons(_root, _buttons)
    if _index < 0 or _index >= _buttons.size():
        return
    _buttons[_index].pressed.emit()


func get_order_button_count() -> int:
    var _root: Node = _get_order_root()
    if _root == null:
        return 0
    var _buttons: Array = []
    _collect_buttons(_root, _buttons)
    return _buttons.size()


func get_order_button_texts() -> Array:
    var _result: Array = []
    var _root: Node = _get_order_root()
    if _root == null:
        return _result
    var _buttons: Array = []
    _collect_buttons(_root, _buttons)
    for _button in _buttons:
        _result.append(str(_button.text))
    return _result


# 按按钮上的字点（接单 / 放弃订单 / 要执照 / 钱不够 / 接满了）
func press_order_button_by_text(_text: String) -> bool:
    var _root: Node = _get_order_root()
    if _root == null:
        return false
    var _buttons: Array = []
    _collect_buttons(_root, _buttons)
    for _button in _buttons:
        if str(_button.text) == _text:
            _button.pressed.emit()
            return true
    return false


func is_abandon_confirm_visible() -> bool:
    return confirm_box_node != null and confirm_box_node.visible


func press_abandon_confirm() -> void :
    if confirm_box_node == null:
        return
    confirm_box_node.confirm_button_node.pressed.emit()


# ------------------------------------------------------------------ v3.1 本地市集页

func _refresh_market_page() -> void :
    _refresh_notices_clear()
    var _snap: Dictionary = EconomyMarketBgUtils.get_city_market_snapshot(location_code)
    if _snap.is_empty():
        CommonUtils.set_text(hint_node, "此地暂无市集行情。")
        empty_hint_node.text = "眼下城里供需平稳，暂无急单，过两天再来看看"
        empty_hint_node.visible = true
        cards_root_node.add_child(_build_empty_signboard())
        return

    CommonUtils.set_text(hint_node, "%s市况：%s · %s · %s" % [
        str(_snap.get("node_name", "")),
        str(_snap.get("shortage_text", "")),
        str(_snap.get("surplus_text", "")),
        str(_snap.get("buying_power_text", "")),
    ])

    var _offers: Array = _snap.get("offers", [])
    empty_hint_node.text = "眼下供需平稳，暂无紧缺分单或清仓货，过两天再来看看"
    empty_hint_node.visible = _offers.is_empty()

    var _root: VBoxContainer = VBoxContainer.new()
    _root.name = "MarketRoot"
    _root.add_theme_constant_override("separation", 8)
    _root.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cards_root_node.add_child(_root)

    # 第二阶段：现有市集页内嵌入紧凑货行（点选展开当前可售量、上次价、变化缘由、行情日与真实到货记录）
    var _goods_rows: Array = _snap.get("goods_rows", [])
    if not _goods_rows.is_empty():
        _root.add_child(_build_stage2_goods_strip(_goods_rows))

    if _offers.is_empty():
        _root.add_child(_build_empty_signboard())
        return

    var _row: HBoxContainer = HBoxContainer.new()
    _row.alignment = BoxContainer.ALIGNMENT_CENTER
    _row.add_theme_constant_override("separation", 14)
    _root.add_child(_row)
    var _shown: int = mini(_offers.size(), 3)
    for _i in range(_shown):
        _row.add_child(_build_market_offer_card(_offers[_i]))


func _build_market_offer_card(_offer: Dictionary) -> Control:
    var _vbox: VBoxContainer = _build_card_root("", 6)
    var _oid: String = str(_offer.get("id", ""))
    var _otype: String = str(_offer.get("type", ""))
    var _days_left: int = maxi(int(_offer.get("expire_day", 0)) - int(WSData.get_system_counter()), 0)

    var _title: Label = _build_card_row(str(_offer.get("title", "本地商情")))
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _vbox.add_child(_title)

    if _otype == "split_deal":
        var _need: Dictionary = _offer.get("need", {})
        var _parts: Array = []
        for _uid: String in _need.keys():
            var _lbl: String = str(EconomyMarketBgConstants.GOODS_LABEL.get(_uid, _uid))
            _parts.append("%s×%d" % [_lbl, int(_need[_uid])])
        _vbox.add_child(_build_card_row("交货：%s" % " + ".join(_parts)))
        _vbox.add_child(_build_card_row("独自交齐得 %d 德里" % int(_offer.get("total_payout", 0))))
        _vbox.add_child(_build_card_row("剩余期限：%d 天" % _days_left))
        var _sp: Control = Control.new()
        _sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
        _vbox.add_child(_sp)
        var _btn: Button = EconomyUiKit.make_button("交货收款", Vector2(140, 38))
        _btn.pressed.connect(_on_market_offer_action.bind(_oid, "deliver"))
        var joint: Dictionary = _offer.get("joint", {})
        if not joint.is_empty():
            var item := str(EconomyMarketBgConstants.GOODS_LABEL[joint.uid])
            var prefix := "第%d天合作过 · 让利4" % int(joint.last_day) if joint.last_day >= 0 else "同行也能抢先交单"
            _vbox.add_child(_build_card_row(prefix))
            _vbox.add_child(_build_card_row("%s出1%s，分%d" % [joint.name, item, joint.share]))
            var buttons := HBoxContainer.new()
            buttons.alignment = BoxContainer.ALIGNMENT_CENTER
            var join := EconomyUiKit.make_button("合交得 %d" % int(joint.payout), Vector2(112, 38))
            join.pressed.connect(_on_market_offer_action.bind(_oid, joint.key))
            _btn.custom_minimum_size.x = 112
            buttons.add_child(_btn)
            buttons.add_child(join)
            _vbox.add_child(buttons)
        else:
            _vbox.add_child(_btn)
    elif _otype == "clearance":
        var _uid: String = str(_offer.get("goods_uid", ""))
        var _lbl: String = str(EconomyMarketBgConstants.GOODS_LABEL.get(_uid, _uid))
        _vbox.add_child(_build_card_row("甩卖：%s × %d" % [_lbl, int(_offer.get("qty", 0))]))
        _vbox.add_child(_build_card_row("实付总价：%d 德里" % int(_offer.get("total_cost", 0))))
        _vbox.add_child(_build_card_row("剩余期限：%d 天" % _days_left))
        var _sp2: Control = Control.new()
        _sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
        _vbox.add_child(_sp2)
        var _btn2: Button = EconomyUiKit.make_button("低价扫货", Vector2(140, 38))
        _btn2.pressed.connect(_on_market_offer_action.bind(_oid, "buy"))
        _vbox.add_child(_btn2)
    elif _otype == "carrier_crunch":
        var _suid: String = str(_offer.get("stuck_uid", ""))
        var _sqty: int = int(_offer.get("stuck_qty", 0))
        if _suid != "" and _sqty > 0:
            _vbox.add_child(_build_card_row("压货：%s×%d（%d 德里）" % [
                str(EconomyMarketBgConstants.GOODS_LABEL.get(_suid, _suid)), _sqty, int(_offer.get("buyout_cost", 0))
            ]))
        else:
            _vbox.add_child(_build_card_row("商号周转吃紧，可转介或垫资"))
        _vbox.add_child(_build_card_row("期限：%d 天 · 三选一出路" % _days_left))
        var _sp3: Control = Control.new()
        _sp3.size_flags_vertical = Control.SIZE_EXPAND_FILL
        _vbox.add_child(_sp3)
        if _suid != "" and _sqty > 0:
            var _b1: Button = EconomyUiKit.make_button("折价接盘", Vector2(140, 34))
            _b1.pressed.connect(_on_market_offer_action.bind(_oid, "buyout"))
            _vbox.add_child(_b1)
        var _b2: Button = EconomyUiKit.make_button("转介邻城", Vector2(140, 34))
        _b2.pressed.connect(_on_market_offer_action.bind(_oid, "redirect"))
        _vbox.add_child(_b2)
        var _b3: Button = EconomyUiKit.make_button("垫资周转", Vector2(140, 34))
        _b3.pressed.connect(_on_market_offer_action.bind(_oid, "advance"))
        _vbox.add_child(_b3)

    return _vbox.get_parent().get_parent()


func _on_market_offer_action(_offer_id: String, _choice_key: String) -> void :
    var _res: Dictionary = EconomyMarketBgUtils.execute_offer(_offer_id, _choice_key)
    if bool(_res.get("ok", false)):
        GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    var _msg: String = str(_res.get("summary", ""))
    if _msg != "":
        GlobalMessageInterface.show_center_message(_msg, 2.5)
    refresh()


func _get_market_root() -> Node:
    for _child in cards_root_node.get_children():
        if _child.name == "MarketRoot":
            return _child
    return null


func get_market_card_count() -> int:
    var _root: Node = _get_market_root()
    if _root == null:
        return 0
    var _count: int = 0
    for _row in _root.get_children():
        if not (_row is HBoxContainer):
            continue
        for _child in _row.get_children():
            if _child is PanelContainer:
                _count += 1
    return _count


func press_market_button_by_text(_text: String) -> bool:
    var _root: Node = _get_market_root()
    if _root == null:
        return false
    var _buttons: Array = []
    _collect_buttons(_root, _buttons)
    for _button in _buttons:
        if str(_button.text) == _text:
            _button.pressed.emit()
            return true
    return false



func _build_stage2_goods_strip(_goods_rows: Array) -> Control:
    var _box: VBoxContainer = VBoxContainer.new()
    _box.name = "Stage2GoodsStrip"
    _box.add_theme_constant_override("separation", 4)
    var _btn_row: HBoxContainer = HBoxContainer.new()
    _btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _btn_row.add_theme_constant_override("separation", 8)
    _box.add_child(_btn_row)
    var _detail_lbl: Label = _build_card_row("点选上方货品查看：当前可售、上次价、变化缘由与行情日")
    _detail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _box.add_child(_detail_lbl)
    for _gr in _goods_rows:
        if not (_gr is Dictionary):
            continue
        var _lbl: String = str(_gr.get("label", ""))
        var _p: int = int(_gr.get("unit_price", 0))
        var _sq: int = int(_gr.get("sellable_qty", 0))
        var _btn: Button = EconomyUiKit.make_button("%s %d(%d)" % [_lbl, _p, _sq], Vector2(128, 32))
        _btn.pressed.connect(func():
            var _arr_txt: String = str(_gr.get("arrival_note", ""))
            var _extra: String = (" · " + _arr_txt) if _arr_txt != "" else ""
            _detail_lbl.text = "%s：可售%d份(留用%d) · 现价%d(上次%d) · %s · 第%d日%s" % [
                _lbl,
                int(_gr.get("sellable_qty", 0)),
                int(_gr.get("reserved_qty", 0)),
                int(_gr.get("unit_price", 0)),
                int(_gr.get("last_unit_price", 0)),
                str(_gr.get("price_reason", "供需平稳")),
                int(_gr.get("quote_day", 0)),
                _extra,
            ]
        )
        _btn_row.add_child(_btn)
    return _box


# 商路与本地市集共用布告栏。窄屏纵排，滚动区域不挤走标题与关闭按钮。
func _refresh_partner_page() -> void:
    _refresh_notices_clear()
    empty_hint_node.visible = false
    var state := EconomyMarketBgUtils.get_state()
    var book: Dictionary = state.get("partnership", {})
    CommonUtils.set_text(hint_node, "现钱 %d 德里   ·   已结 %d 车   ·   累计收支 %+d" % [
        WSData.get_player_money(), book.get("trips", 0), book.get("net", 0)])
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cards_root_node.add_child(scroll)
    var row := BoxContainer.new()
    row.vertical = get_viewport_rect().size.x < 1010
    row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 10)
    scroll.add_child(row)
    var branches: Dictionary = book.get("branches", {})
    if branches.size() == MarketNames.CITY_LOCATIONS.size():
        _new_cities_only = false
    if book.has("active"):
        _partner_trip(row, state, book.active)
    else:
        var offers := Partnership.offers(state, _new_cities_only)
        if offers.is_empty():
            var why := "新城暂无合适价差，可切回全部。" if _new_cities_only else "今天还没找到有赚头的价差。"
            _partner_card(row, "等商队带回新消息", [why, "明天再来看收盘行情。"])
        for offer in offers:
            _partner_offer(row, book, offer)
    var goal := "已有两处分号，大车可装3件。" if branches.size() >= 2 else "开两处分号，大车可装3件。"
    var lines := ["一次只押一车，销地不保价。", "卖清后老搭档每件少收4德里。", goal]
    if book.has("last"):
        lines.append("上回 · " + book.last)
    for city in branches:
        var last: String = MarketNames.GOODS_LABEL.get(branches[city].get("last", ""), "待命")
        lines.append("%s · 补缺 %d/%d · %s" % [MarketNames.LOCATION_LABEL[city], branches[city].supplied, Partnership.WORK_ORDERS, last])
    var ledger := _partner_card(row, "商号账簿  ·  分号 %d/%d" % [branches.size(), MarketNames.CITY_LOCATIONS.size()], lines)
    if not book.has("active") and not branches.is_empty() and branches.size() < MarketNames.CITY_LOCATIONS.size():
        _partner_button(ledger, "查看全部商路" if _new_cities_only else "只看未开分号的城市", "filter", "")
    _append_stage4_escort_card(row, state)
    _append_stage5_industry_card(row, state)
    _append_stage6_fiscal_card(row, state)


func _append_stage6_fiscal_card(row: Container, state: Dictionary) -> void:
    const Stage6Utils = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
    if not Stage6Utils.is_enabled(state):
        return
    var s6: Dictionary = Stage6Utils.get_stage6_readonly(state)
    if s6.is_empty():
        return
    var polities: Dictionary = s6.get("polities", {})
    var restrictions: Dictionary = s6.get("restrictions", {})
    var pacts: Dictionary = s6.get("transit_pacts", {})
    if polities.is_empty() and restrictions.is_empty() and pacts.is_empty():
        return
    var lines: Array = []
    for pid: String in polities.keys():
        var p: Dictionary = polities[pid]
        lines.append("财政·%s：余 %d（可用 %d · 税率 %d%%）" % [
            str(p.get("name", pid)),
            int(p.get("treasury_cash", 0)),
            int(p.get("available_cash", 0)),
            int(round(float(p.get("tax_rate", 0.0)) * 100.0)),
        ])
    for rid: String in restrictions.keys():
        var r: Dictionary = restrictions[rid]
        if str(r.get("status", "")) == "active":
            lines.append("商路管制·%s：地点 %s（至第%d天）" % [str(r.get("type", "")), str(r.get("control_location", "")), int(r.get("end_day", 0))])
    for tpid: String in pacts.keys():
        var tp: Dictionary = pacts[tpid]
        if str(tp.get("status", "")) == "active":
            lines.append("限期通商：%s（垫资 %d · 至第%d天）" % [str(tp.get("route_location", "")), int(tp.get("advance_cash", 0)), int(tp.get("end_day", 0))])
    if lines.is_empty():
        return
    _partner_card(row, "财政与通商  ·  政权 %d" % polities.size(), lines)


func _append_stage5_industry_card(row: Container, state: Dictionary) -> void:
    if not EconomyStage5IndustryProjectsUtils.is_enabled(state):
        return
    var s5: Dictionary = EconomyStage5IndustryProjectsUtils.get_stage5_readonly(state)
    if s5.is_empty():
        return
    var projs: Dictionary = s5.get("projects", {})
    var orders: Dictionary = s5.get("orders", {})
    var loans: Dictionary = s5.get("loans", {})
    var handovers: Dictionary = s5.get("handovers", {})
    if projs.is_empty() and orders.is_empty() and loans.is_empty() and handovers.is_empty():
        return
    var slines: Array = []
    for pid: String in projs.keys():
        var p: Dictionary = projs[pid]
        slines.append("工程·%s：%s（%s=%d）" % [str(p.get("name", pid)), str(p.get("status", "")), str(p.get("metric_name", "")), int(p.get("metric_value", 0))])
    for oid: String in orders.keys():
        var o: Dictionary = orders[oid]
        if str(o.get("status", "")) in ["in_progress", "paused"]:
            slines.append("工单·%s：%s（完工第%d天）" % [str(o.get("industry", "")), str(o.get("status", "")), int(o.get("finish_day", 0))])
    for lid: String in loans.keys():
        var ln: Dictionary = loans[lid]
        if str(ln.get("status", "")) == "active":
            slines.append("借款：余 %d 德里 · 到期第%d天" % [int(ln.get("remaining", 0)), int(ln.get("due_day", 0))])
    if handovers.has(location_code):
        var ho: Dictionary = handovers[location_code]
        slines.append("本城交班：%s（%s）" % [str(ho.get("status", "")), str(ho.get("last_event", ""))])
    if slines.is_empty():
        return
    _partner_card(row, "产业与工程  ·  项目 %d" % projs.size(), slines)


func _append_stage4_escort_card(row: Container, state: Dictionary) -> void:
    if not EconomyStage4MercenaryUtils.is_enabled(state):
        return
    var s4: Dictionary = EconomyStage4MercenaryUtils.get_stage4_readonly(state)
    var active_escorts: Array = []
    for eid: String in s4.get("escorts", {}).keys():
        var esc: Dictionary = s4["escorts"][eid]
        if not bool(esc.get("settled", false)):
            active_escorts.append(esc)
    var corps_map: Dictionary = s4.get("corps", {})
    var offers: Array = EconomyStage4MercenaryUtils.get_board_escort_offers(state, location_code)
    if active_escorts.is_empty() and corps_map.is_empty() and offers.is_empty():
        return
    var elines: Array = []
    for esc in active_escorts:
        var dname: String = str(MarketNames.LOCATION_LABEL.get(str(esc.get("dest_loc", "")), str(esc.get("dest_loc", ""))))
        elines.append("进行中：%s · 预留 %d 德里 · 截止第%d天" % [dname, int(esc.get("total_reserved", 0)), int(esc.get("delivery_deadline_day", 0))])
    for cid: String in corps_map.keys():
        var br: Dictionary = EconomyStage4MercenaryUtils.get_corps_brief(state, cid)
        if not br.is_empty():
            elines.append("%s：%s · 余款 %d · 可出发 %d/%d" % [
                str(br["captain_name"]), str(br["next_trip"]), int(br["treasury_cash"]), int(br["fit_members"]), int(br["total_members"])
            ])
    if active_escorts.is_empty() and not offers.is_empty():
        var first_offer: Dictionary = offers[0]
        elines.append("可接护运：%s" % str(first_offer.get("label", "")))
        elines.append("按时送达最高 %d 德里 · 未集合取消得 0" % int(first_offer.get("max_payout", 0)))
    var ecard := _partner_card(row, "佣兵护运  ·  独立团 %d" % corps_map.size(), elines)
    if active_escorts.is_empty() and not offers.is_empty():
        var o0: Dictionary = offers[0]
        _partner_button(ecard, "接护运（最高 %d）" % int(o0.get("max_payout", 0)), "escort_accept", str(o0.get("shipment_id", "")))
    elif not active_escorts.is_empty():
        var e0: Dictionary = active_escorts[0]
        if str(e0.get("status", "")) == "signed" and not bool(e0.get("detour_agreed", false)):
            _partner_button(ecard, "协商绕路（延1天/减护费）", "escort_detour", str(e0.get("id", "")))


func _partner_card(row: Container, heading: String, lines: Array) -> VBoxContainer:
    var card := _build_card_root("", 7)
    var panel := card.get_parent().get_parent()
    panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    row.add_child(panel)
    var title := _build_card_row(heading)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color("f4d493"))
    card.add_child(title)
    card.add_child(HSeparator.new())
    for line in lines:
        var label := _build_card_row(line)
        label.custom_minimum_size.x = CARD_TEXT_WIDTH
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        card.add_child(label)
    return card


func _partner_button(card: VBoxContainer, caption: String, action: String, key: String, cost := 0) -> void:
    var button := EconomyUiKit.make_button(caption, Vector2(200, 42))
    button.name = "Partner_" + action
    button.disabled = cost > WSData.get_player_money()
    button.pressed.connect(_on_partner_pressed.bind(action, key))
    card.add_child(button)


func _partner_offer(row: Container, book: Dictionary, offer: Dictionary) -> void:
    var priority: bool = book.get("branches", {}).has(offer.dest)
    var terms := "分号开市先卖" if priority else "同行先卖，可能压货"
    var freight := "熟客运费" if offer.fee < EconomyMarketBgUtils._get_porter_unit_fee(offer.days) else "运费"
    var card := _partner_card(row, "%s → %s" % [MarketNames.LOCATION_LABEL[offer.origin], MarketNames.LOCATION_LABEL[offer.dest]], [
        "%s  ·  %s × %d" % [EconomyStage3IntelPeerUtils.local_trader_name(offer.carrier), MarketNames.GOODS_LABEL[offer.uid], offer.qty],
        "每件进价 %d  +  %s %d" % [offer.buy, freight, offer.fee],
        "%d 天前收价 %d  ·  路程 %d 天" % [offer.age, offer.price, offer.days],
        "照旧价卖清可赚 %d 德里" % (offer.margin * offer.qty), terms])
    _partner_button(card, "出资 %d 德里" % offer.cost, "start", offer.key, offer.cost)


func _partner_trip(row: Container, state: Dictionary, trip: Dictionary) -> void:
    var dest: String = MarketNames.LOCATION_LABEL[trip.dest]
    var lines := ["%s  ·  %s × %d" % [EconomyStage3IntelPeerUtils.local_trader_name(trip.carrier), MarketNames.GOODS_LABEL[trip.uid], trip.initial],
        "已投 %d  ·  已售 %d  ·  货款 %d" % [trip.cost, trip.initial - trip.qty, trip.gross]]
    if trip.phase in ["road", "wait"]:
        var next := "再次开卖" if trip.phase == "wait" else "抵达"
        lines.append("还有 %d 天%s" % [maxi(0, trip.eta - state.last_sim_day), next])
        lines.append("届时可在任一市集布告栏处理。")
        _partner_card(row, dest + " · " + ("等市" if trip.phase == "wait" else "在途"), lines)
        return
    lines.append(trip.note)
    if trip.phase == "sold":
        lines.append("本趟盈亏 %+d 德里" % (trip.gross - trip.cost))
        var can_open: bool = not state.partnership.branches.has(trip.dest) and trip.gross >= Partnership.BRANCH_COST
        if can_open:
            lines.append("开分号后本城优先卖货，并雇工为居民补缺货%d次。" % Partnership.WORK_ORDERS)
        var card := _partner_card(row, dest + " · 已售清", lines)
        _partner_button(card, "收回 %d 德里" % trip.gross, "claim", trip.key)
        if can_open:
            _partner_button(card, "留 %d 开分号，收 %d" % [Partnership.BRANCH_COST, trip.gross - Partnership.BRANCH_COST], "branch", trip.key)
        return
    lines.append("可亲赴%s提货，已售货款结单时到账。" % dest)
    var card := _partner_card(row, dest + " · 余货 %d 件" % trip.qty, lines)
    if not trip.has("waited"):
        _partner_button(card, "等 %d 天再卖一次" % Partnership.WAIT_DAYS, "wait", trip.key)
    var route := Partnership.redirect_offer(state)
    if not route.is_empty():
        card.add_child(_build_card_row("按旧价转卖，扣新运费可收 %d" % route.expected))
        _partner_button(card, "转%s · %d天 · 付%d" % [MarketNames.LOCATION_LABEL[route.dest], route.days, route.cost], "redirect", route.key, route.cost)
    if location_code == trip.dest:
        _partner_button(card, "余货装入背包并结单", "pickup", trip.key)
    else:
        _partner_button(card, "赠余货给居民并结单", "give", trip.key)


func _on_partner_pressed(action: String, key: String) -> void:
    if current_tab != TAB_PARTNER or not tab_partner_button.visible:
        return
    var state := EconomyMarketBgUtils.get_state()
    if action == "filter":
        _new_cities_only = not _new_cities_only
        refresh()
        return
    if action == "escort_accept":
        var offers := EconomyStage4MercenaryUtils.get_board_escort_offers(state, location_code)
        var ok_esc := false
        for o in offers:
            if str(o.get("shipment_id", "")) == key:
                ok_esc = bool(EconomyStage4MercenaryUtils.create_escort_contract(state, o).get("ok", false))
                break
        if not ok_esc:
            GlobalMessageInterface.show_center_message("该护运单已变动，请重新查看。", 2.5)
        _refresh_tabs()
        refresh()
        return
    if action == "escort_detour":
        var res_d := EconomyStage4MercenaryUtils.negotiate_escort_detour(state, key, true)
        if not bool(res_d.get("ok", false)):
            GlobalMessageInterface.show_center_message("当前无法协商绕路。", 2.5)
        _refresh_tabs()
        refresh()
        return
    var ok := Partnership.start(state, key, _new_cities_only) if action == "start" else Partnership.decide(state, action, key, location_code)
    if not ok:
        GlobalMessageInterface.show_center_message("钱款或行情有变，请重新查看。", 2.5)
    _refresh_tabs()
    refresh()
