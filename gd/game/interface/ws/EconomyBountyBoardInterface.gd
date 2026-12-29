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
const Stage5Utils = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const Stage6Utils = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
const StoryUtils = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
const ICON_TAG_SCARCE: Texture2D = preload("res://resource/icon/economy/tag_scarce.png")
const ICON_TAG_SPECIAL: Texture2D = preload("res://resource/icon/economy/tag_special.png")
const ICON_CARAVAN_CART: Texture2D = preload("res://resource/icon/economy/trade2/caravan_lv2_cart.png")
const ICON_CARAVAN_ESCORT: Texture2D = preload("res://resource/icon/economy/trade2/caravan_lv4_escort.png")
const ICON_REP_VIP: Texture2D = preload("res://resource/icon/economy/trade2/rep_vip.png")
const ICON_UNIT_GUARD: Texture2D = preload("res://resource/icon/economy/unit_guard.png")
const ICON_BUILD_WAREHOUSE: Texture2D = preload("res://resource/icon/buildIcon/build_warehouse_small_icon.png")
const ICON_MINT: Texture2D = preload("res://resource/icon/buildIcon/mod_mint_icon.png")
const ICON_FLAG: Texture2D = preload("res://resource/icon/economy/marker_flag.png")
const TAB_PARTNER := "partner"
const TAB_MARKET: String = "market"
const CONFIRM_BOX_SCENE: PackedScene = preload("res://tscn/game/interface/other/ConfirmBox.tscn")

var tab_row_node: HBoxContainer = null
var tab_bounty_button: Button = null
var tab_order_button: Button = null
var _new_cities_only := false
var _story_detail_open: bool = false
var tab_partner_button: Button
var tab_market_button: Button = null
var license_root_node: VBoxContainer = null
var confirm_box_node: ConfirmBox = null
# 现在停在哪个页签（bounty / order / market）
var current_tab: String = TAB_BOUNTY
# 等着确认放弃的那张订单
var _pending_abandon_id: String = ""
# 市集无损刷新状态（保留滚动位置与本地收购/托管子面板展开态）
var _market_scroll_y: int = 0
var _local_drawer_action: String = ""
var _local_drawer_choice: Dictionary = {}
var _market_guide_folded: bool = false
var _market_section_open: Dictionary = {"sell": true, "quotes": true, "story": false}


signal close_sign()

var location_code: String = ""


func _ready() -> void :
    CommonUtils.set_text(title_node, EconomyBountyTextConstants.TITLE)
    CommonUtils.set_text(hint_node, EconomyBountyTextConstants.HINT)
    close_button_node.text = EconomyBountyTextConstants.BTN_CLOSE
    # 底板是原版木板（Board 节点），面板自己不再画背景
    panel_node.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    EconomyUiKit.apply_button_variant(close_button_node, EconomyUiKit.BTN_SLATE)
    EconomyPixelUiHelper.wire_button_juice(close_button_node)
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
    _story_detail_open = false
    # 每次打开都从悬赏页开始（订单页只给城市开）
    current_tab = TAB_BOUNTY
    _pending_abandon_id = ""
    _market_scroll_y = 0
    _local_drawer_action = ""
    _local_drawer_choice = {}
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
    if current_tab == TAB_MARKET:
        for _child in cards_root_node.get_children():
            if _child is ScrollContainer:
                _market_scroll_y = (_child as ScrollContainer).scroll_vertical
                break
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
    var _button: Button = EconomyUiKit.make_variant_button(_text, EconomyUiKit.BTN_TAB_INACTIVE, Vector2(120, 40))
    _button.toggle_mode = true
    _button.button_group = _group
    EconomyPixelUiHelper.wire_button_juice(_button)
    return _button


func _sync_tab_visuals() -> void :
    var _visible_tabs: Array[Button] = []
    for _tb in [tab_bounty_button, tab_order_button, tab_market_button, tab_partner_button]:
        if _tb != null and _tb.visible:
            _visible_tabs.append(_tb)
    for _i in range(_visible_tabs.size()):
        var _tb: Button = _visible_tabs[_i]
        var _pos: String = "left" if _i == 0 else ("right" if _i == _visible_tabs.size() - 1 else "mid")
        var _var: String = EconomyUiKit.BTN_TAB_ACTIVE if _tb.button_pressed else EconomyUiKit.BTN_TAB_INACTIVE
        EconomyUiKit.apply_button_variant(_tb, _var, _pos)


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
    tab_partner_button.visible = location_code != EconomyLocalDirectTradeUtils.LOC_SKAR and _has_market and MarketNames.FEATURE_ENABLED and active_market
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
    _sync_tab_visuals()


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

    var _mscroll: ScrollContainer = ScrollContainer.new()
    _mscroll.name = "MarketScroll"
    _mscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _mscroll.scroll_deadzone = 10
    _mscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _mscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cards_root_node.add_child(_mscroll)

    var _root: VBoxContainer = VBoxContainer.new()
    _root.name = "MarketRoot"
    _root.add_theme_constant_override("separation", 8)
    _root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _root.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _mscroll.add_child(_root)

    var direct_menu = preload("res://gd/util/MarketDialogueMenu.gd").new()
    var options: Array = direct_menu.sale_options(location_code)
    if not options.is_empty():
        empty_hint_node.visible = false

    var _state: Dictionary = EconomyMarketBgUtils.get_state()
    var _can_local_trade: bool = (location_code == EconomyLocalDirectTradeUtils.current_trade_location())
    var _drawer_frame_ref: Array = [null]
    var _drawer_panel_ref: Array = [null]

    # 1. 新手智能指引 / 老手可折叠经营简报（放在最顶部，首次上手一眼知道第一步做什么）
    var _guide_strip: Control = _build_market_guide_strip(
        _state, options, _can_local_trade, direct_menu, _drawer_panel_ref, _drawer_frame_ref
    )
    if _guide_strip != null:
        _root.add_child(_guide_strip)

    # 2. 今日紧缺/清仓报价卡（保留为 MarketRoot 直接 HBoxContainer 子节点以兼容报价卡计数）
    if not _offers.is_empty():
        var _row: HBoxContainer = HBoxContainer.new()
        _row.name = "MarketOfferRow"
        _row.alignment = BoxContainer.ALIGNMENT_CENTER
        _row.add_theme_constant_override("separation", 12)
        _root.add_child(_row)
        var _shown: int = mini(_offers.size(), 3)
        for _i in range(_shown):
            _row.add_child(_build_market_offer_card(_offers[_i]))

    # 3. 经营操作工作台（紧凑两键 + 新手大白话提示 + 统一木纹收纳抽屉）
    if _can_local_trade:
        var actions_bar := HFlowContainer.new()
        actions_bar.name = "LocalActionBar"
        actions_bar.add_theme_constant_override("h_separation", 10)
        actions_bar.add_theme_constant_override("v_separation", 6)
        actions_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _root.add_child(actions_bar)

        var buy_icon: Texture2D = EconomyUiKit.small_icon("exchange_goods_icon_24")
        var purchase := EconomyUiKit.make_variant_button("本地收购与提货", EconomyUiKit.BTN_COMPACT_BUY, Vector2(184, 38), buy_icon)
        EconomyPixelUiHelper.wire_button_juice(purchase)
        var management := EconomyUiKit.make_variant_button("商队与托管", EconomyUiKit.BTN_INDIGO, Vector2(156, 38), ICON_FLAG)
        EconomyPixelUiHelper.wire_button_juice(management)

        var bar_hint := Label.new()
        bar_hint.text = "买货/压定金囤货点左，派商队/委托托管点右"
        bar_hint.add_theme_font_size_override("font_size", 13)
        bar_hint.add_theme_color_override("font_color", Color(0.88, 0.80, 0.66, 1.0))
        bar_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER

        var drawer_frame := PanelContainer.new()
        drawer_frame.name = "LocalDrawerFrame"
        drawer_frame.add_theme_stylebox_override("panel", EconomyUiKit.wood_inset_style(12.0))
        drawer_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        drawer_frame.hide()
        var panel := VBoxContainer.new()
        panel.name = "LocalDrawerBody"
        panel.add_theme_constant_override("separation", 8)
        drawer_frame.add_child(panel)
        _drawer_frame_ref[0] = drawer_frame
        _drawer_panel_ref[0] = panel

        management.pressed.connect(_show_local_management.bind(panel, direct_menu, "overview", {}, drawer_frame))
        purchase.pressed.connect(_show_local_management.bind(panel, direct_menu, "bulk", {}, drawer_frame))
        actions_bar.add_child(purchase)
        actions_bar.add_child(management)
        actions_bar.add_child(bar_hint)
        _root.add_child(drawer_frame)

        if not _local_drawer_action.is_empty():
            _show_local_management(panel, direct_menu, _local_drawer_action, _local_drawer_choice, drawer_frame)

    # 4. 可扩展可折叠业务模块注册区（收纳直卖 / 行情 / 见闻，预留未来商会合约、工坊等插槽）
    var _goods_rows: Array = _snap.get("goods_rows", [])
    var _modules: Array = _collect_market_modules(_state, options, _goods_rows, direct_menu)
    for _mod in _modules:
        var _mid: String = str(_mod.get("id", ""))
        var _is_open: bool = bool(_market_section_open.get(_mid, bool(_mod.get("default_open", false))))
        var _acc: Dictionary = EconomyUiKit.make_accordion_section(
            _mid,
            str(_mod.get("title", "")),
            str(_mod.get("badge", "")),
            str(_mod.get("subtitle", "")),
            _is_open,
            func(next_open: bool):
                _market_section_open[_mid] = next_open
        )
        var _builder: Callable = _mod.get("builder", Callable())
        if _builder.is_valid():
            _builder.call(_acc["body"])
        _root.add_child(_acc["root"])

    if _offers.is_empty() and options.is_empty():
        _root.add_child(_build_empty_signboard())

    var _saved_y := _market_scroll_y
    if _saved_y > 0:
        _mscroll.set_deferred("scroll_vertical", _saved_y)


func _build_market_guide_strip(
    _state: Dictionary,
    options: Array,
    can_local_trade: bool,
    direct_menu,
    drawer_panel_ref: Array,
    drawer_frame_ref: Array
) -> Control:
    var _buy_cls = preload("res://gd/util/EconomyLocalPurchaseUtils.gd")
    var _own_orders: Array = _buy_cls._open_at(_state, location_code)
    var _caravans: Array = []
    for _c in EconomySelfCaravanUtils.ensure_caravans_store(_state).values():
        if _c is Dictionary and EconomySelfCaravanUtils._is_caravan_active(_c):
            _caravans.append(_c)
    var _badge: String = "新手指引"
    var _title: String = ""
    var _hint: String = ""
    var _act_text: String = ""
    var _act_cb: Callable = Callable()

    if not options.is_empty():
        _badge = "新手 · 卖货"
        _title = "随身有 %d 批货本地正收，点下方「卖给...」按钮当场变现！" % options.size()
        _hint = "不想跑对话？直接在「随身货品快速直卖」里点金色买家按钮，钱货当场两清。"
        _act_text = "展开快速直卖"
        _act_cb = func():
            _market_section_open["sell"] = true
            refresh()
    elif _own_orders.is_empty() and _caravans.is_empty():
        _badge = "新手 1/2"
        _title = "第一步：低买高卖赚差价（标「↓」便宜买，带去标「↑」的城卖）"
        _hint = "点「本地收购与提货」可当场现买或压定金低价囤货；先挑下方行情里便宜的货入手。"
        if can_local_trade:
            _act_text = "去买第一批货"
            _act_cb = func():
                if drawer_panel_ref[0] != null and drawer_frame_ref[0] != null:
                    _show_local_management(drawer_panel_ref[0], direct_menu, "bulk", {}, drawer_frame_ref[0])
    else:
        _badge = "经营简报"
        _title = "在途商队 %d 支 · 进行中收购单 %d 笔 · 现钱 %d 德里" % [
            _caravans.size(), _own_orders.size(), WSData.get_player_money()
        ]
        _hint = "点「本地收购与提货」查看提货进度，或点「商队与托管」派车队自动跑商。"
        if can_local_trade:
            _act_text = "看商队与托管"
            _act_cb = func():
                if drawer_panel_ref[0] != null and drawer_frame_ref[0] != null:
                    _show_local_management(drawer_panel_ref[0], direct_menu, "overview", {}, drawer_frame_ref[0])

    return EconomyUiKit.make_guide_strip(
        _badge,
        _title,
        _hint,
        _act_text,
        _act_cb,
        _market_guide_folded,
        func():
            _market_guide_folded = not _market_guide_folded
            refresh()
    )


func _collect_market_modules(_state: Dictionary, options: Array, goods_rows: Array, direct_menu) -> Array:
    var _mods: Array = []
    if not options.is_empty():
        _mods.append({
            "id": "sell",
            "title": "随身货品快速直卖",
            "badge": "可卖 %d 笔" % options.size(),
            "subtitle": "点击下方任意买家当场卖出收钱，无需进对话",
            "default_open": true,
            "builder": func(body: VBoxContainer):
                body.name = "DirectSellPanel"
                var sales := HFlowContainer.new()
                sales.add_theme_constant_override("h_separation", 8)
                sales.add_theme_constant_override("v_separation", 6)
                sales.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                body.add_child(sales)
                for option in options:
                    var gicon: Texture2D = StoryUtils.get_goods_icon(str(option.get("goods", "")))
                    var sell := EconomyUiKit.make_variant_button("卖给 " + option.oname, EconomyUiKit.BTN_COMPACT_SELL, Vector2(216, 38), gicon)
                    EconomyPixelUiHelper.wire_button_juice(sell)
                    sell.pressed.connect(_sell_local.bind(direct_menu, option, sell))
                    sales.add_child(sell)
        })
    if not goods_rows.is_empty():
        _mods.append({
            "id": "quotes",
            "title": "今日货品行情",
            "badge": "%d 种货品" % goods_rows.size(),
            "subtitle": "点任意货品看涨跌缘由 · 标「↓」划算买，标「↑」高价卖",
            "default_open": true,
            "builder": func(body: VBoxContainer):
                body.add_child(_build_stage2_goods_strip(goods_rows))
        })
    var _live: Dictionary = StoryUtils.get_location_live_story(_state, location_code)
    if not _live.is_empty():
        _mods.append({
            "id": "story",
            "title": "驻地见闻与兴衰",
            "badge": str(_live.get("speaker", "街口见闻")),
            "subtitle": "本地车场、货栈与织棚近期风向",
            "default_open": false,
            "builder": func(body: VBoxContainer):
                var _ribbon: Control = _build_live_story_ribbon(_state)
                if _ribbon != null:
                    body.add_child(_ribbon)
        })
    return _mods


func _build_live_story_ribbon(_state: Dictionary) -> Control:
    var _live: Dictionary = StoryUtils.get_location_live_story(_state, location_code)
    if _live.is_empty():
        return null
    var _panel: PanelContainer = PanelContainer.new()
    _panel.name = "CrystalRiverStoryRibbon"
    _panel.add_theme_stylebox_override("panel", EconomyUiKit.paper_style())
    _panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

    var _vbox: VBoxContainer = VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", 4)
    _panel.add_child(_vbox)

    var _top: HBoxContainer = HBoxContainer.new()
    _top.add_theme_constant_override("separation", 10)
    _top.alignment = BoxContainer.ALIGNMENT_CENTER
    _vbox.add_child(_top)

    var _sp_tex: Texture2D = StoryUtils.get_speaker_icon(str(_live.get("speaker_role", "alan")))
    if _sp_tex != null:
        _top.add_child(EconomyUiKit.make_icon(_sp_tex, Vector2(30, 30)))

    var _sp_name: Label = Label.new()
    _sp_name.text = "【%s】" % str(_live.get("speaker", "街口见闻"))
    _sp_name.add_theme_font_size_override("font_size", 15)
    _sp_name.add_theme_color_override("font_color", Color(0.45, 0.22, 0.08, 1.0))
    _top.add_child(_sp_name)

    var _quote: Label = Label.new()
    _quote.text = "“%s”" % str(_live.get("line", ""))
    _quote.add_theme_font_size_override("font_size", 15)
    _quote.add_theme_color_override("font_color", Color(0.16, 0.11, 0.08, 1.0))
    _quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _top.add_child(_quote)

    var _detail_txt: String = str(_live.get("detail", ""))
    if not _detail_txt.is_empty():
        var _btn: Button = EconomyUiKit.make_button("收起" if _story_detail_open else "细听", Vector2(72, 32))
        _btn.name = "StoryDetailButton"
        _btn.pressed.connect(func():
            _story_detail_open = not _story_detail_open
            var _fid: String = str(_live.get("fact_id", ""))
            if _story_detail_open and not _fid.is_empty():
                StoryUtils.mark_told(_state, _fid, "player", "market_ribbon")
            refresh()
        )
        _top.add_child(_btn)
        if _story_detail_open:
            var _sep: HSeparator = HSeparator.new()
            _vbox.add_child(_sep)
            var _det: Label = Label.new()
            _det.name = "StoryDetailLabel"
            _det.text = "· 实情：%s" % _detail_txt
            _det.add_theme_font_size_override("font_size", 14)
            _det.add_theme_color_override("font_color", Color(0.28, 0.18, 0.11, 1.0))
            _det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            _vbox.add_child(_det)
    return _panel


func _build_market_offer_card(_offer: Dictionary) -> Control:
    var _vbox: VBoxContainer = _build_card_root("", 6)
    var _oid: String = str(_offer.get("id", ""))
    var _otype: String = str(_offer.get("type", ""))
    var _days_left: int = maxi(int(_offer.get("expire_day", 0)) - int(WSData.get_system_counter()), 0)

    var _head: HBoxContainer = HBoxContainer.new()
    _head.alignment = BoxContainer.ALIGNMENT_CENTER
    _head.add_theme_constant_override("separation", 6)
    var _head_icon: Texture2D = ICON_TAG_SCARCE if _otype == "split_deal" else (ICON_TAG_SPECIAL if _otype == "clearance" else ICON_CARAVAN_CART)
    if _otype == "clearance":
        var _gtex: Texture2D = StoryUtils.get_goods_icon(str(_offer.get("goods_uid", "")))
        if _gtex != null:
            _head_icon = _gtex
    elif _otype == "split_deal":
        var _need_k: Array = (_offer.get("need", {}) as Dictionary).keys()
        if not _need_k.is_empty():
            var _gtex2: Texture2D = StoryUtils.get_goods_icon(str(_need_k[0]))
            if _gtex2 != null:
                _head_icon = _gtex2
    if _head_icon != null:
        _head.add_child(EconomyUiKit.make_icon(_head_icon, Vector2(24, 24)))
    var _title: Label = _build_card_row(str(_offer.get("title", "本地商情")))
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _head.add_child(_title)
    _vbox.add_child(_head)
    _vbox.add_child(HSeparator.new())

    if _otype == "split_deal":
        var _need: Dictionary = _offer.get("need", {})
        var _parts: Array = []
        for _uid: String in _need.keys():
            var _lbl: String = str(EconomyMarketBgConstants.GOODS_LABEL.get(_uid, _uid))
            _parts.append("%s×%d" % [_lbl, int(_need[_uid])])
        _vbox.add_child(_build_card_row("交货：%s" % " + ".join(_parts)))
        var _pay_lbl: Label = _build_card_row("独自交齐得 %d 德里" % int(_offer.get("total_payout", 0)))
        _pay_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
        _vbox.add_child(_pay_lbl)
        _vbox.add_child(_build_card_row("剩余期限：%d 天" % _days_left))
        var _sp: Control = Control.new()
        _sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
        _vbox.add_child(_sp)
        var _btn: Button = EconomyUiKit.make_variant_button("交货收款", EconomyUiKit.BTN_PRIMARY, Vector2(132, 38))
        EconomyPixelUiHelper.wire_button_juice(_btn)
        _btn.pressed.connect(_on_market_offer_action.bind(_oid, "deliver"))
        var joint: Dictionary = _offer.get("joint", {})
        if not joint.is_empty():
            var item := str(EconomyMarketBgConstants.GOODS_LABEL[joint.uid])
            var prefix := "第%d天合作过 · 让利4" % int(joint.last_day) if joint.last_day >= 0 else "同行也能抢先交单"
            _vbox.add_child(_build_card_row(prefix))
            _vbox.add_child(_build_card_row("%s出1%s，分%d" % [joint.name, item, joint.share]))
            var buttons := HBoxContainer.new()
            buttons.alignment = BoxContainer.ALIGNMENT_CENTER
            var join := EconomyUiKit.make_variant_button("合交得 %d" % int(joint.payout), EconomyUiKit.BTN_GOLD, Vector2(112, 38))
            EconomyPixelUiHelper.wire_button_juice(join)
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
        var _cost_lbl: Label = _build_card_row("实付总价：%d 德里" % int(_offer.get("total_cost", 0)))
        _cost_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
        _vbox.add_child(_cost_lbl)
        _vbox.add_child(_build_card_row("剩余期限：%d 天" % _days_left))
        var _sp2: Control = Control.new()
        _sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
        _vbox.add_child(_sp2)
        var _btn2: Button = EconomyUiKit.make_variant_button("低价扫货", EconomyUiKit.BTN_PRIMARY, Vector2(136, 38))
        EconomyPixelUiHelper.wire_button_juice(_btn2)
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
            var _b1: Button = EconomyUiKit.make_variant_button("折价接盘", EconomyUiKit.BTN_PRIMARY, Vector2(136, 34))
            EconomyPixelUiHelper.wire_button_juice(_b1)
            _b1.pressed.connect(_on_market_offer_action.bind(_oid, "buyout"))
            _vbox.add_child(_b1)
        var _b2: Button = EconomyUiKit.make_variant_button("转介邻城", EconomyUiKit.BTN_SLATE, Vector2(136, 34))
        EconomyPixelUiHelper.wire_button_juice(_b2)
        _b2.pressed.connect(_on_market_offer_action.bind(_oid, "redirect"))
        _vbox.add_child(_b2)
        var _b3: Button = EconomyUiKit.make_variant_button("垫资周转", EconomyUiKit.BTN_GOLD, Vector2(136, 34))
        EconomyPixelUiHelper.wire_button_juice(_b3)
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
    return cards_root_node.find_child("MarketRoot", true, false)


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
    var _btn_row: HFlowContainer = HFlowContainer.new()
    _btn_row.alignment = FlowContainer.ALIGNMENT_CENTER
    _btn_row.add_theme_constant_override("h_separation", 6)
    _btn_row.add_theme_constant_override("v_separation", 6)
    _box.add_child(_btn_row)
    var _detail_lbl: Label = _build_card_row("点上方货品查看：可售数量、上次价与涨跌缘由（↓ 偏便宜 / ↑ 偏贵）")
    _detail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _detail_lbl.add_theme_color_override("font_color", Color(0.90, 0.84, 0.72, 1.0))
    _box.add_child(_detail_lbl)
    for _gr in _goods_rows:
        if not (_gr is Dictionary):
            continue
        var _uid: String = str(_gr.get("goods_uid", _gr.get("uid", "")))
        var _lbl: String = str(_gr.get("label", ""))
        var _p: int = int(_gr.get("unit_price", 0))
        var _lp: int = int(_gr.get("last_unit_price", _p))
        var _sq: int = int(_gr.get("sellable_qty", 0))
        var _arrow: String = "↑" if _p > _lp else ("↓" if _p < _lp else "")
        var _btn: Button = EconomyUiKit.make_variant_button("%s %d金%s · 存%d" % [_lbl, _p, _arrow, _sq], EconomyUiKit.BTN_SLATE, Vector2(174, 34))
        EconomyPixelUiHelper.wire_button_juice(_btn)
        var _gicon: Texture2D = StoryUtils.get_goods_icon(_uid)
        if _gicon != null:
            _btn.icon = _gicon
            _btn.expand_icon = true
        _btn.pressed.connect(func():
            var _arr_txt: String = str(_gr.get("arrival_note", ""))
            var _extra: String = (" · " + _arr_txt) if _arr_txt != "" else ""
            _detail_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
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


# 商路与本地市集共用布告栏。两行分组排布（上行：合伙商路与护运；下行：产业工程、四户拼棚/养村、地方财政与通商），
# 窄屏自动纵排，外包 ScrollContainer 严格锁在 1040×680 面板内。
func _refresh_partner_page() -> void:
    _refresh_notices_clear()
    empty_hint_node.visible = false
    var state := EconomyMarketBgUtils.get_state()
    var book: Dictionary = state.get("partnership", {})
    CommonUtils.set_text(hint_node, "现钱 %d 德里   ·   已结 %d 车   ·   累计收支 %+d" % [
        WSData.get_player_money(), book.get("trips", 0), book.get("net", 0)])
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cards_root_node.add_child(scroll)

    var narrow: bool = get_viewport_rect().size.x < 1010
    var stack := VBoxContainer.new()
    stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stack.add_theme_constant_override("separation", 12)
    scroll.add_child(stack)

    var row := BoxContainer.new()
    row.vertical = narrow
    row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 10)
    stack.add_child(row)

    var branches: Dictionary = book.get("branches", {})
    if branches.size() == MarketNames.CITY_LOCATIONS.size():
        _new_cities_only = false
    if book.has("active"):
        _partner_trip(row, state, book.active)
    else:
        var offers := Partnership.offers(state, _new_cities_only)
        if offers.is_empty():
            var why := "新城暂无合适价差，可切回全部。" if _new_cities_only else "今天还没找到有赚头的价差。"
            _partner_card(row, "等商队带回新消息", [why, "明天再来看收盘行情。"], ICON_CARAVAN_CART)
        for offer in offers:
            _partner_offer(row, book, offer)
    var goal := "已有两处分号，大车可装3件。" if branches.size() >= 2 else "开两处分号，大车可装3件。"
    var lines := ["一次只押一车，销地不保价。", "卖清后老搭档每件少收4德里。", goal]
    if book.has("last"):
        lines.append("上回 · " + book.last)
    for city in branches:
        var last: String = MarketNames.GOODS_LABEL.get(branches[city].get("last", ""), "待命")
        lines.append("%s · 补缺 %d/%d · %s" % [MarketNames.LOCATION_LABEL[city], branches[city].supplied, Partnership.WORK_ORDERS, last])
    var ledger := _partner_card(row, "商号账簿  ·  分号 %d/%d" % [branches.size(), MarketNames.CITY_LOCATIONS.size()], lines, ICON_REP_VIP)
    if not book.has("active") and not branches.is_empty() and branches.size() < MarketNames.CITY_LOCATIONS.size():
        _partner_button(ledger, "查看全部商路" if _new_cities_only else "只看未开分号的城市", "filter", "")

    # 第二行：第四～六阶段可交互实业、拼棚/养村、护运与财政通商卡（每行最多 3 张，不撑宽）
    var ops_row := GridContainer.new()
    ops_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    ops_row.add_theme_constant_override("h_separation", 10)
    ops_row.add_theme_constant_override("v_separation", 12)
    var ops_page := CenterContainer.new()
    ops_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stack.add_child(ops_page)
    ops_page.add_child(ops_row)

    _append_stage4_escort_card(ops_row, state)
    _append_stage5_industry_card(ops_row, state)
    _append_stage5_chain_card(ops_row, state)
    _append_stage6_fiscal_card(ops_row, state)
    var mint_city := EconomyMarketBgUtils.Mint.city_for(location_code)
    if not EconomyMarketBgUtils.Mint.book(state, mint_city).is_empty():
        _partner_card(ops_row, "铸钱厂 · 市场信用", [EconomyMarketBgUtils.Mint.describe(state, mint_city),
            "本地成交每件多补3锭，最多加15。到自有铸钱厂调整委托。"], ICON_MINT)
    var endings := Stage6Utils.evaluate_voluntary_retirement_paths(state)
    if location_code in MarketNames.CITY_LOCATIONS and not endings.available_endings.is_empty():
        var labels := {"merchant_established": "商号已立", "local_sponsor_self_sustaining": "地方工程已有成效",
            "shop_handover_apprentice": "店铺已交班"}
        var ending_lines: Array = []
        for ending: String in endings.available_endings:
            ending_lines.append(labels[ending])
        ending_lines.append("保存同一世界的副本，由新人带200德里接续。")
        var ending_card := _partner_card(ops_row, "经营谢幕", ending_lines, ICON_REP_VIP)
        _partner_button(ending_card, "另存接续档", "s6_successor", location_code)
    var count := ops_row.get_child_count()
    ops_row.columns = 1 if narrow else (2 if count >= 4 else clampi(count, 1, 3))
    if count == 0:
        ops_page.queue_free()
        return

    # 整页放不下时，让末组至少占满可视区，滚到底时上排按钮不会残留。
    var fit := _fit_partner_page.bind(scroll, row, ops_page, ops_row)
    scroll.resized.connect(fit)
    row.minimum_size_changed.connect(fit)
    ops_row.minimum_size_changed.connect(fit)
    fit.call()


func _fit_partner_page(scroll: ScrollContainer, row: BoxContainer, page: CenterContainer, grid: GridContainer) -> void:
    var gap: int = row.get_parent().get_theme_constant("separation")
    var total := row.get_combined_minimum_size().y + gap + grid.get_combined_minimum_size().y
    page.custom_minimum_size.y = scroll.size.y if total > scroll.size.y else 0.0


func _recommended_project_type_for_location() -> String:
    if location_code == MarketNames.LOC_DELA:
        return "bridge"
    if location_code == MarketNames.LOC_WING_VILLAGE:
        return "granary_warehouse"
    if location_code == MarketNames.LOC_KRISTALA:
        return "canal"
    if location_code == MarketNames.LOC_LIGHT_VILLAGE:
        return "port_or_market"
    return "port_or_market"


# 仅出售当前口岸确实需要且尚未持有的亚麻布通商证。
func _can_sign_linen_pact(state: Dictionary, loc: String) -> bool:
    var today := int(WSData.get_system_counter())
    for route in MarketNames.CITY_NEIGHBORS.get(loc, []):
        var effect := Stage6Utils.get_live_route_trade_effect(state, route, loc, MarketNames.GOODS_LINEN, 100, today, true)
        if effect.blocked or int(effect.tariff_per_unit) > 0:
            return true
    return false


func _append_stage6_fiscal_card(row: Container, state: Dictionary) -> void:
    if not Stage6Utils.is_enabled(state):
        return
    var is_city: bool = MarketNames.CITY_LOCATIONS.has(location_code)
    var s6: Dictionary = Stage6Utils.get_stage6_readonly(state)
    var polities: Dictionary = s6.get("polities", {})
    var restrictions: Dictionary = s6.get("restrictions", {})
    var pacts: Dictionary = s6.get("transit_pacts", {})
    if not is_city and polities.is_empty() and restrictions.is_empty() and pacts.is_empty():
        return

    var loc_name: String = str(MarketNames.LOCATION_LABEL.get(location_code, location_code))
    var local_pid: String = "pol_" + location_code
    var local_pol: Dictionary = polities.get(local_pid, {})
    var lines: Array = []
    for pid: String in polities.keys():
        var p: Dictionary = polities[pid]
        lines.append("财政·%s：余 %d（可用 %d · 税率 %d%%）" % [
            str(p.get("name", pid)),
            int(p.get("treasury_cash", 0)),
            int(p.get("available_cash", 0)),
            int(round(float(p.get("tax_rate", 0.0)) * 100.0)),
        ])
        if int(p.get("total_tariff_collected", 0)) > 0:
            lines.append("已实收过境关税：%d 德里" % int(p.get("total_tariff_collected", 0)))
        if int(p.get("war_debt", 0)) > 0:
            lines.append("盟商垫款余 %d 德里，第 %d 日到期，按城库余款偿还。" % [p.war_debt, int(p.get("war_debt_due_day", int(WSData.get_system_counter())))])
        if p.has("field_status"):
            lines.append(str(p.field_status))
    var today := int(WSData.get_system_counter())
    for rid: String in restrictions.keys():
        var r: Dictionary = restrictions[rid]
        if str(r.get("status", "")) == "active" and int(r.get("start_day", 0)) <= today and today <= int(r.get("end_day", 999999)):
            var rloc: String = str(r.get("control_location", ""))
            var rloc_lbl: String = str(MarketNames.LOCATION_LABEL.get(rloc, rloc))
            lines.append("商路管制·%s：地点 %s（至第%d天）" % [_restriction_type_label(str(r.get("type", ""))), rloc_lbl, int(r.get("end_day", 0))])
    for tpid: String in pacts.keys():
        var tp: Dictionary = pacts[tpid]
        if str(tp.get("status", "")) == "active" and int(tp.get("start_day", 0)) <= today and today <= int(tp.get("end_day", 0)):
            var tploc: String = str(tp.get("route_location", ""))
            var tploc_lbl: String = str(MarketNames.LOCATION_LABEL.get(tploc, tploc))
            lines.append("限期通商：%s（垫资 %d · 至第%d天）" % [tploc_lbl, int(tp.get("advance_cash", 0)), int(tp.get("end_day", 0))])
    var req_count: int = 0
    for ruid: String in s6.get("requisitions", {}).keys():
        if not bool(s6["requisitions"][ruid].get("civilian_schedule_active", true)):
            req_count += 1
    if req_count > 0:
        lines.append("战时征用民运：%d 支商队暂离民用商路" % req_count)
    if lines.is_empty():
        lines.append("%s城库税制按真实现金征收，绝不印钱。" % loc_name)
        lines.append("核查立账后可替城库周转垫款，或谈限期通商。")

    var accord_city := _linen_accord_destination(state, today)
    var accord_fee := 100
    for accord: Dictionary in s6.get("peace_accords", {}).values():
        if location_code not in [accord.city_a, accord.city_b] or int(accord.end_day) < today:
            continue
        if accord.status == "active" and accord.grant_type == "open_transit":
            lines.append("两城亚麻布免关税：%s ↔ %s · 至第%d天" % [
                MarketNames.LOCATION_LABEL.get(accord.city_a, accord.city_a),
                MarketNames.LOCATION_LABEL.get(accord.city_b, accord.city_b), accord.end_day])
        elif accord.status == "renegotiating":
            lines.append(str(accord.get("renegotiation_reason", "通商条款待重新商议。")))
    if accord_city != "":
        var terms := EconomyMarketBgUtils.Mint.get_credit_trade_terms(state, accord_city)
        lines.append("两城商议通过：指定商路的亚麻布可免关税，共 %d 天。" % int(terms.max_pact_days))
    var card := _partner_card(row, "财政与通商  ·  政权 %d" % polities.size(), lines, ICON_MINT)
    if is_city and local_pol.is_empty():
        _partner_button(card, "核查立账：%s城库" % loc_name, "s6_open_fiscal", location_code)
    elif is_city and not local_pol.is_empty():
        if int(local_pol.get("war_debt", 0)) <= 0:
            _partner_button(card, "盟商垫资 200 · 14 日", "s6_advance", local_pid, 200)
        elif local_pol.get("war_debt_lender") == "player" and today >= int(local_pol.get("war_debt_due_day", -1)) and int(local_pol.get("available_cash", 0)) > 30:
            _partner_button(card, "申请收回到期垫款", "s6_repay", local_pid)
    if accord_city != "":
        _partner_button(card, "与%s通商 · %d德里" % [MarketNames.LOCATION_LABEL[accord_city], accord_fee], "s6_accord", accord_city, accord_fee)
    if _can_sign_linen_pact(state, location_code):
        _partner_button(card, "亚麻布通商证 · 120 德里", "s6_transit", location_code, 120)


# 跨城协议由两地商誉解锁。目的地沿现有商路选取，受管制的道路不签新约。
func _linen_accord_destination(state: Dictionary, day: int) -> String:
    if location_code not in MarketNames.CITY_LOCATIONS or LocationUtils.get_player_relation_value_int(location_code) < 5:
        return ""
    var s6: Dictionary = Stage6Utils.get_stage6_readonly(state)
    for city: String in MarketNames.CITY_LOCATIONS:
        if city == location_code or LocationUtils.get_player_relation_value_int(city) < 5:
            continue
        if not s6.get("polities", {}).has("pol_" + city) or EconomyMarketPilot1BUtils.is_route_disrupted(state, location_code, city, day):
            continue
        if CountryUtils.get_country_rel_value_by_country_code(LocationUtils.get_belong_country(location_code), LocationUtils.get_belong_country(city)) < 0:
            continue
        if not Stage6Utils.active_linen_trade_accord(state, location_code, city, day).is_empty():
            continue
        var effect := Stage6Utils.get_live_route_trade_effect(state, location_code, city, MarketNames.GOODS_LINEN, 100, day, true)
        if not effect.blocked and effect.tariff_per_unit > 0:
            return city
    return ""


func _append_stage5_industry_card(row: Container, state: Dictionary) -> void:
    if not Stage5Utils.is_enabled(state):
        return
    var s5: Dictionary = Stage5Utils.get_stage5_readonly(state)
    var projs: Dictionary = s5.get("projects", {})
    var orders: Dictionary = s5.get("orders", {})
    var loans: Dictionary = s5.get("loans", {})
    var handovers: Dictionary = s5.get("handovers", {})

    var slines: Array = []
    var local_proj: Dictionary = {}
    for pid: String in projs.keys():
        var p: Dictionary = projs[pid]
        var st_label: String = _project_status_label(str(p.get("status", "")))
        var m_label: String = _project_metric_label(str(p.get("metric_name", "")))
        slines.append("工程·%s：%s（%s=%d）" % [str(p.get("name", pid)), st_label, m_label, int(p.get("metric_value", 0))])
        if str(p.get("location_code", "")) == location_code and local_proj.is_empty():
            local_proj = p
            slines.append("每日维护 %d 德里，连欠 5 天停用" % int(p.get("daily_upkeep", 0)))
            if p.status == "building":
                slines.append("已施工 %d/%d 日" % [p.days_built, p.build_days])
            elif p.status == "materials_en_route":
                slines.append("木材来自%s，预计第 %d 日到" % [MarketNames.LOCATION_LABEL.get(p.material_origin, p.material_origin), p.material_day])
            elif p.status == "operational" and p.project_type == "port_or_market":
                slines.append("集市可多接一份口粮采购，成交仍取决于货和买家的钱。")
    var active_oid: String = ""
    for oid: String in orders.keys():
        var o: Dictionary = orders[oid]
        if str(o.get("status", "")) in ["in_progress", "paused"]:
            if o.get("worker_id") == "artisan_board_1" and o.get("industry") == "textile" and o.get("owner_id") == MarketNames.ACTOR_LIGHT_VILLAGE:
                active_oid = oid
            var ind_name: String = str(Stage5Utils.INDUSTRY_CATALOG.get(str(o.get("industry", "")), {}).get("name", str(o.get("industry", ""))))
            slines.append("工单·%s：进行中（完工第%d天）" % [ind_name, int(o.get("finish_day", 0))])
    for lid: String in loans.keys():
        var ln: Dictionary = loans[lid]
        if str(ln.get("status", "")) == "active":
            slines.append("借款：余 %d 德里 · 到期第%d天" % [int(ln.get("remaining", 0)), int(ln.get("due_day", 0))])
    if handovers.has(location_code):
        var ho: Dictionary = handovers[location_code]
        slines.append("本城交班：%s（%s）" % [str(ho.get("status", "")), str(ho.get("last_event", ""))])

    var rec_type: String = _recommended_project_type_for_location()
    var rec_name: String = str(Stage5Utils.PROJECT_CATALOG.get(rec_type, {}).get("name", "地方工程"))
    if slines.is_empty():
        slines.append("可在本处推进地方工程：先试低成本办法，再实扣建料动工。")
        slines.append("推荐修建%s，投用后每天需付维护费。" % rec_name)

    if int(s5.get("ready_canopy_cloth", 0)) > 0 and s5.get("live_canopy", {}).is_empty():
        slines.append("光村已经裁好一份棚布，四户可以购买。")
    var card := _partner_card(row, "产业与工程  ·  项目 %d" % projs.size(), slines, ICON_BUILD_WAREHOUSE)
    if local_proj.is_empty():
        _partner_button(card, "提议工程：%s" % rec_name, "s5_propose", rec_type)
    else:
        var pst: String = str(local_proj.get("status", ""))
        var lpid: String = str(local_proj.get("id", ""))
        if pst == "proposed":
            _partner_button(card, "先试低成本办法", "s5_trial", lpid)
        elif pst == "trial_done" or pst == "incomplete_insufficient_resources":
            var cash_req: int = int(local_proj.get("cash_req", 50))
            _partner_button(card, "出资动工（%d德里+实木）" % cash_req, "s5_build", lpid, cash_req)
        elif pst == "needs_repair":
            _partner_button(card, "出资 30 德里修缮复工", "s5_repair", lpid, 30)
    if not active_oid.is_empty():
        _partner_button(card, "撤裁布单 · 退料退工钱", "s5_order_cancel", active_oid)
    elif location_code in [MarketNames.LOC_LIGHT_VILLAGE, MarketNames.LOC_DELA] and s5.get("live_canopy", {}).is_empty():
        if int(s5.get("ready_canopy_cloth", 0)) == 0:
            _partner_button(card, "为四户裁棚布 · 光村付工钱", "s5_order_start", location_code)

    if location_code in MarketNames.CITY_LOCATIONS:
        _append_workshop(row, state)


var _workshop_index := 0


func _append_workshop(row: Container, state: Dictionary) -> void:
    var shop := Stage5Utils.workshop_info(state, location_code)
    var options := Stage5Utils.WORKSHOP_PRODUCTS.keys()
    var busy: bool = shop.get("active", false) or shop.has("ready") or shop.has("order") or shop.has("raw_paid")
    var industry: String = shop.industry if busy else options[_workshop_index % options.size()]
    var cfg: Dictionary = Stage5Utils.INDUSTRY_CATALOG[industry]
    var raw: String = Stage5Utils.SPECIAL_INPUT.get(industry, "")
    var material: String = EconomyPriceUtils.get_goods_name(raw) if raw != "" else MarketNames.GOODS_LABEL.get(cfg.input_goods, "师傅工时")
    if cfg.fuel_goods != "":
        material += "＋木材"
    var rounds: bool = busy and shop.get("local", false) and industry == "livelihood_medicine"
    var work_days := int(cfg.work_days) + (1 if rounds else 0)
    var lines := ["%s · 工期%d天 · 家户付薪%d" % [material, work_days, cfg.wage],
        "前线城库有余款才采购" if industry == "military_supply" else "到城商队采购，缺钱或离城则压货"]
    if industry == "livestock":
        lines.append("下一趟发车可多装两件")
    elif industry in ["talent", "captives_migrants"]:
        lines.append("下一趟发车少磨损两点")
    elif industry in ["forestry", "mining_smelting"]:
        lines.append("车损达到20才采购，修复20点")
    if Stage5Utils.LOCAL_CHOICES.has(industry) and (not busy or shop.get("local", false)):
        var savings := int(Stage5Utils.get_stage5_readonly(state).get("escrow_wallets", {}).get("artisan_bench_" + location_code, 0))
        var due := Stage5Utils._workshop_price(state, location_code, industry)
        if industry == "luxury":
            due = maxi(1, due / 4)
        if shop.has("local_due"):
            lines.append("工匠已托管%d德里" % shop.local_due)
        elif not shop.has("ready"):
            lines.append("%s · 工匠积薪%d，现需%d" % [Stage5Utils.LOCAL_CHOICES[industry], savings, due])
        if busy and shop.get("local", false):
            lines[1] = "工匠预付租金，归还后卖给商队" if industry == "luxury" else "工匠预付，完工结算"
    if busy:
        lines.append(shop.note)
        var rest := Stage5Utils.FOOD_INTERVAL if industry == "farming" else Stage5Utils.WORKSHOP_INTERVAL
        if rounds:
            rest = 7
        lines.append("本城累计%d单 · 成交后歇%d天" % [int(shop.get("sales", 0)), rest])
        if int(shop.get("next_day", 0)) > int(WSData.get_system_counter()):
            lines.append("第%d天可再开工" % shop.next_day)
    var policy: Dictionary = Stage5Utils.get_stage5_readonly(state).get("steward_policies", {}).get(location_code, {})
    if policy.get("enabled", false):
        lines.append("管家留粮 %d、留款 %d，新单最多花 %d。" % [policy.reserve_bread, policy.cash_floor, policy.buy_cap])
        for warning: Dictionary in policy.get("exceptions", []):
            lines.append(str(warning.get("reason", "")))
    var box := _partner_card(row, "本城工坊 · " + Stage5Utils.WORKSHOP_PRODUCTS[industry], lines, ICON_BUILD_WAREHOUSE)
    if not busy:
        _partner_button(box, "换一种工艺", "s5_cycle", industry)
        _partner_button(box, "撮合本城常单", "s5_open", industry)
        if Stage5Utils.LOCAL_CHOICES.has(industry):
            _partner_button(box, "改接工匠常单", "s5_local", industry)
    elif shop.get("active", false):
        var managed: bool = policy.get("enabled", false)
        _partner_button(box, "关闭管家限额" if managed else "让管家留粮、限额", "s5_steward", location_code)
        if raw != "" and not shop.has("order") and not shop.has("ready") and not shop.has("raw_paid"):
            _partner_button(box, "卖一份原料 · %d德里" % EconomyPriceUtils.get_goods_base_price(raw), "s5_supply", industry)
        _partner_button(box, "停止续单 · 已开工照常结算", "s5_stop", industry)
    elif shop.has("raw_paid"):
        _partner_button(box, "用已购材料复工", "s5_open", industry)
    if shop.has("ready") and not shop.has("return_day") and not shop.has("local_due"):
        var label := "停单自用 · 无回款"
        if industry in ["military_supply", "trade_pool"]:
            label = "停单回收一匹布 · 无回款"
        elif industry == "farming":
            label = "停单留粮两份 · 无回款"
        _partner_button(box, label, "s5_reclaim", industry)


func _project_status_label(_status: String) -> String:
    match _status:
        "proposed":
            return "已提议(待试探)"
        "trial_done":
            return "已试探(可动工)"
        "materials_en_route":
            return "建材运输中"
        "building":
            return "施工中"
        "operational":
            return "已投用"
        "needs_repair":
            return "欠修停摆"
        "incomplete_insufficient_resources":
            return "缺料未成"
        _:
            return _status


func _project_metric_label(_m: String) -> String:
    match _m:
        "detour_time_saved_days":
            return "省绕路天数"
        "irrigated_plots":
            return "灌溉田块"
        "night_trade_hours":
            return "夜商时段"
        "real_storage_slots":
            return "实增仓位"
        "trade_customer_flow":
            return "集市客流"
        "independent_workers_trained":
            return "育成工匠"
        "venue_capacity_slots":
            return "节庆场次"
        _:
            return _m


func _restriction_type_label(_t: String) -> String:
    match _t:
        "tariff":
            return "关税"
        "embargo":
            return "禁运"
        "blockade":
            return "封路"
        _:
            return _t


# 第五阶段交互样板卡：德拉/光村「四户拼一匹布做雨棚 + 第二个集日」；村庄「不当领主租工位养村」
func _append_stage5_chain_card(row: Container, state: Dictionary) -> void:
    if not Stage5Utils.is_enabled(state):
        return
    var s5: Dictionary = Stage5Utils.get_stage5_readonly(state)
    if location_code in [MarketNames.LOC_DELA, MarketNames.LOC_LIGHT_VILLAGE]:
        var canopy: Dictionary = s5.get("live_canopy", {})
        var lines: Array = []
        if canopy.is_empty():
            lines.append("德拉四户商量合用雨棚。要从光村买布，在德拉备木架，再筹运费和工钱。")
        elif int(canopy.ready_day) < 0:
            lines.append("已筹 %d 德里，等光村的布到德拉。预计第 %d 日，遇断路顺延。" % [canopy.cost, canopy.arrival_day])
        else:
            lines.append("雨棚已搭好。下次出摊在第 %d 日。" % canopy.next_market)
            var last: Dictionary = canopy.last_market
            if not last.is_empty():
                lines.append("第 %d 日%s，成交面包 %d 份，实收 %d 德里。" % [last.day, "下雨" if last.rain else "晴", last.sold, last.cash])
        var story := StoryUtils.get_story_readonly(state)
        var lamp_cart: Dictionary = story.get("lantern_shipment", {})
        if not lamp_cart.is_empty():
            lines.append("两支烛已送到克里斯塔拉酒馆。" if lamp_cart.delivered else "两支烛已随车出发，预计第 %d 日到酒馆。" % lamp_cart.arrival_day)
        var card := _partner_card(row, "德拉四户拼棚", lines, ICON_TAG_SPECIAL)
        if canopy.is_empty():
            _partner_button(card, "召集四户议价", "s5_live_canopy", location_code)
        elif location_code == MarketNames.LOC_DELA and lamp_cart.is_empty() and not canopy.get("last_market", {}).is_empty() and not story.get("lantern", {}).get("tavern_candles_delivered", false):
            var fee := StoryUtils.get_lantern_carriage_fee(state)
            _partner_button(card, "托车送两支蜡烛给酒馆", "s5_tavern_lantern", location_code, fee)
        return

    if location_code != MarketNames.LOC_WING_VILLAGE:
        return
    var venture := Stage5Utils.get_live_village_venture(state, location_code)
    var lines: Array = []
    if venture.is_empty():
        lines.append("担保赶车人工钱，翼村会自己找买家，带木材或蜡块出村。")
    else:
        var owner: Dictionary = state.actors[MarketNames.ACTOR_WING_VILLAGE]
        lines.append("村庄可动用 %d 德里，担保剩余 %d。" % [EconomyMarketPilot1AUtils.get_actor_spendable_cash(owner), venture.player_guarantee_escrow])
        lines.append(str(venture.last_status))
        if venture.guarantee_withdrawn:
            lines.append("撤保后连续有盈余 %d/2 趟%s。" % [venture.autonomous_trips_after_withdrawal, "，当前已自立" if venture.self_sustaining_verified else ""])
    var card := _partner_card(row, "租工位养村 · 翼村", lines, ICON_FLAG)
    if venture.is_empty():
        _partner_button(card, "出60担保工钱", "s5_village_start", location_code, 60)
    elif not venture.guarantee_withdrawn:
        _partner_button(card, "撤回剩余担保", "s5_village_withdraw", venture.id)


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
    var elines: Array = []
    var audits: Dictionary = EconomyMarketPilot1BUtils.get_1b_readonly(state).get("caravan_trips", {})
    var waiting := 0
    for trip: Dictionary in audits.values():
        if trip.get("status") != "pending_audit" or location_code not in [trip.get("origin_loc"), trip.get("dest_loc")]:
            continue
        waiting += 1
    if waiting > 0:
        elines.append("%d 趟商队失联待查。原队归来可退货，有灭失实证才销账。" % waiting)
    if elines.is_empty() and active_escorts.is_empty() and corps_map.is_empty() and offers.is_empty():
        return
    for esc in active_escorts:
        var dname: String = str(MarketNames.LOCATION_LABEL.get(str(esc.get("dest_loc", "")), str(esc.get("dest_loc", ""))))
        elines.append("进行中：%s · 预留 %d 德里 · 截止第%d天" % [dname, int(esc.get("total_reserved", 0)), int(esc.get("delivery_deadline_day", 0))])
        if esc.status == "signed":
            elines.append("第%d天结束前追上从%s出发的车，跟车到站。" % [esc.gather_deadline_day, MarketNames.LOCATION_LABEL.get(esc.origin_loc, esc.origin_loc)])
        elif esc.status == "active":
            elines.append("已掉队，请跟上货车。" if not esc.get("in_range", true) else ("已确认同行，到站请靠近。" if esc.checkpoints_verified >= 2 else "已集合，请继续跟车。"))
    for cid: String in corps_map.keys():
        var br: Dictionary = EconomyStage4MercenaryUtils.get_corps_brief(state, cid)
        if not br.is_empty():
            elines.append("%s：%s · 余款 %d · 可出发 %d/%d" % [
                str(br["captain_name"]), str(br["next_trip"]), int(br["treasury_cash"]), int(br["fit_members"]), int(br["total_members"])
            ])
    if active_escorts.is_empty() and not offers.is_empty():
        var first_offer: Dictionary = offers[0]
        elines.append("可接护运：%s" % str(first_offer.get("label", "")))
        elines.append("沿途集合并随车交接，终点等候无报酬。")
        elines.append("按时送达最高 %d 德里 · 未集合取消得 0" % int(first_offer.get("max_payout", 0)))
    var ecard := _partner_card(row, "佣兵护运  ·  独立团 %d" % corps_map.size(), elines, ICON_UNIT_GUARD)
    if active_escorts.is_empty() and not offers.is_empty():
        var o0: Dictionary = offers[0]
        _partner_button(ecard, "接护运（最高 %d）" % int(o0.get("max_payout", 0)), "escort_accept", str(o0.get("shipment_id", "")))
    elif not active_escorts.is_empty():
        var e0: Dictionary = active_escorts[0]
        if str(e0.get("status", "")) == "signed" and not bool(e0.get("detour_agreed", false)):
            _partner_button(ecard, "协商绕路（延1天/减护费）", "escort_detour", str(e0.get("id", "")))
        if e0.status in ["signed", "active"]:
            _partner_button(ecard, "放弃护运（不收报酬）", "escort_cancel", e0.id)


func _partner_card(row: Container, heading: String, lines: Array, icon_tex: Texture2D = null) -> VBoxContainer:
    var card := _build_card_root("", 3)
    var panel := card.get_parent().get_parent()
    panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    row.add_child(panel)
    var head := HBoxContainer.new()
    head.alignment = BoxContainer.ALIGNMENT_CENTER
    head.add_theme_constant_override("separation", 6)
    if icon_tex != null:
        head.add_child(EconomyUiKit.make_icon(icon_tex, Vector2(24, 24)))
    var title := _build_card_row(heading)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 17)
    title.add_theme_color_override("font_color", Color("f4d493"))
    head.add_child(title)
    card.add_child(head)
    card.add_child(HSeparator.new())
    for line in lines:
        var label := _build_card_row(line)
        label.custom_minimum_size.x = CARD_TEXT_WIDTH
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        card.add_child(label)
    return card


func _partner_button(card: VBoxContainer, caption: String, action: String, key: String, cost := 0) -> void:
    var button := EconomyUiKit.make_button(caption, Vector2(210, 38))
    button.name = "Partner_" + action
    button.disabled = cost > WSData.get_player_money()
    button.pressed.connect(_on_partner_pressed.bind(action, key))
    card.add_child(button)


func _partner_offer(row: Container, book: Dictionary, offer: Dictionary) -> void:
    var priority: bool = book.get("branches", {}).has(offer.dest)
    var terms := "分号开市先卖" if priority else "同行先卖，可能压货"
    if int(offer.get("other_inbound", 0)) > 0:
        terms += " · 同货在途 %d" % int(offer.other_inbound)
    var freight := "熟客运费" if offer.fee < EconomyMarketBgUtils._get_porter_unit_fee(offer.days) else "运费"
    var icon_tex: Texture2D = StoryUtils.get_goods_icon(str(offer.uid))
    if icon_tex == null:
        icon_tex = ICON_CARAVAN_CART
    var olines: Array = [
        "%s  ·  %s × %d" % [EconomyStage3IntelPeerUtils.local_trader_name(offer.carrier), MarketNames.GOODS_LABEL[offer.uid], offer.qty],
        "每件进价 %d  +  %s %d" % [offer.buy, freight, offer.fee],
        "%d 天前收价 %d  ·  路程 %d 天" % [offer.age, offer.price, offer.days],
        "照旧价卖清可赚 %d 德里" % (offer.margin * offer.qty),
        terms,
    ]
    if int(offer.get("bridge_saved_days", 0)) > 0:
        olines.append("走新桥，路程缩短 %d 天" % int(offer["bridge_saved_days"]))
    if bool(offer.get("exempt_by_pact", false)):
        olines.append("通商证有效，持证口岸放行")
    if int(offer.get("tariff_per_unit", 0)) > 0:
        olines.append("预计关税每件 %d，成交时扣除" % int(offer["tariff_per_unit"]))
    var card := _partner_card(row, "%s → %s" % [MarketNames.LOCATION_LABEL[offer.origin], MarketNames.LOCATION_LABEL[offer.dest]], olines, icon_tex)
    _partner_button(card, "出资 %d 德里" % offer.cost, "start", offer.key, offer.cost)


func _partner_trip(row: Container, state: Dictionary, trip: Dictionary) -> void:
    var dest: String = MarketNames.LOCATION_LABEL[trip.dest]
    var lines := ["%s  ·  %s × %d" % [EconomyStage3IntelPeerUtils.local_trader_name(trip.carrier), MarketNames.GOODS_LABEL[trip.uid], trip.initial],
        "已投 %d  ·  已售 %d  ·  货款 %d" % [trip.cost, trip.initial - trip.qty, trip.gross]]
    if trip.phase in ["road", "wait"]:
        var next := "再次开卖" if trip.phase == "wait" else "抵达"
        lines.append("还有 %d 天%s" % [maxi(0, trip.eta - state.last_sim_day), next])
        lines.append("届时可在任一市集布告栏处理。")
        _partner_card(row, dest + " · " + ("等市" if trip.phase == "wait" else "在途"), lines, ICON_CARAVAN_ESCORT)
        return
    lines.append(trip.note)
    if trip.phase == "sold":
        lines.append("本趟盈亏 %+d 德里" % (trip.gross - trip.cost))
        var can_open: bool = not state.partnership.branches.has(trip.dest) and trip.gross >= Partnership.BRANCH_COST
        if can_open:
            lines.append("开分号后本城优先卖货，并雇工为居民补缺货%d次。" % Partnership.WORK_ORDERS)
        var card := _partner_card(row, dest + " · 已售清", lines, ICON_REP_VIP)
        _partner_button(card, "收回 %d 德里" % trip.gross, "claim", trip.key)
        if can_open:
            _partner_button(card, "留 %d 开分号，收 %d" % [Partnership.BRANCH_COST, trip.gross - Partnership.BRANCH_COST], "branch", trip.key)
        return
    lines.append("可亲赴%s提货，已售货款结单时到账。" % dest)
    var card := _partner_card(row, dest + " · 余货 %d 件" % trip.qty, lines, ICON_CARAVAN_CART)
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
    if action == "escort_cancel":
        EconomyStage4MercenaryUtils.cancel_escort_contract(state, key)
        refresh()
        return
    if action == "escort_detour":
        var res_d := EconomyStage4MercenaryUtils.negotiate_escort_detour(state, key, true)
        if not bool(res_d.get("ok", false)):
            GlobalMessageInterface.show_center_message("当前无法协商绕路。", 2.5)
        _refresh_tabs()
        refresh()
        return
    if action.begins_with("s5_") or action.begins_with("s6_"):
        _handle_stage56_partner_action(state, action, key)
        _refresh_tabs()
        refresh()
        return
    var ok := Partnership.start(state, key, _new_cities_only) if action == "start" else Partnership.decide(state, action, key, location_code)
    if not ok:
        GlobalMessageInterface.show_center_message("钱款或行情有变，请重新查看。", 2.5)
    _refresh_tabs()
    refresh()


func _handle_stage56_partner_action(state: Dictionary, action: String, key: String) -> void:
    var msg: String = ""
    match action:
        "s5_cycle":
            _workshop_index = (_workshop_index + 1) % Stage5Utils.WORKSHOP_PRODUCTS.size()
        "s5_local":
            if Stage5Utils.set_workshop(state, location_code, key, true):
                msg = "巡诊已登记，请交药材。" if key == "livelihood_medicine" else "工匠将用积薪预付。"
        "s5_reclaim":
            if Stage5Utils.reclaim_batch(state, location_code, key, int(WSData.get_system_counter())):
                msg = "家户已收回，工位已腾出。"
        "s5_open":
            if Stage5Utils.set_workshop(state, location_code, key):
                msg = "已登记，交料后开工。" if Stage5Utils.SPECIAL_INPUT.has(key) else "已登记，家户会按买讯开工。"
        "s5_stop":
            if Stage5Utils.workshop_info(state, location_code).get("industry") == key:
                Stage5Utils.set_workshop(state, location_code, "")
        "s5_supply":
            if Stage5Utils.supply_workshop(state, location_code, key, int(WSData.get_system_counter())):
                msg = "原料已交，货款已付。"
            else:
                msg = "尚未成交，请核对买家、原料和续单日期。"
        "s5_propose":
            var res := Stage5Utils.propose_local_project(state, {
                "project_type": key, "location_code": location_code, "has_waterway": false,
                "timber_req": 1, "cash_req": 50, "build_days": 2,
                "sponsors": [{"actor_id": "player", "share_cash": 50}],
            })
            msg = "已提议工程，请先试低成本办法。" if bool(res.get("ok", false)) else "当前无法立项。"
        "s5_trial":
            var res := Stage5Utils.try_project_low_cost_workaround(state, key, true)
            msg = "低成本办法已试完，瓶颈仍在，现可出资动工。" if bool(res.get("ok", false)) else "试探失败。"
        "s5_build":
            var res := Stage5Utils.commit_live_project(state, key)
            if res.ok:
                msg = "实付 %d 德里。建材预计第 %d 日到，之后按实际工期推进。" % [res.paid, res.arrival_day]
            elif res.get("reason") == "insufficient_cash":
                msg = "预算不足。木材、运费与工钱共需 %d 德里。" % res.required
            else:
                msg = "建材不够或道路中断，暂无法开工。"
        "s5_repair":
            var res := Stage5Utils.repair_project(state, key, "player", 30)
            if bool(res.get("ok", false)):
                GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
                msg = "已付 30 德里修缮工程，路桥/设施恢复投用。"
            else:
                msg = "现钱不足 30 德里，无法修缮。"
        "s5_order_start":
            var res := Stage5Utils.start_canopy_cloth_order(state)
            msg = "已锁布和工钱，次日裁成棚布，可供四户采购。" if res.ok else "暂缺新订单、余布、工钱或空闲工匠。"
        "s5_order_cancel":
            var res := Stage5Utils.pause_or_cancel_production_order(state, key, true)
            msg = "织布单已撤，布料和工钱已退给光村。" if bool(res.get("ok", false)) else "无法撤单。"
        "s5_live_canopy":
            var res := Stage5Utils.fund_live_canopy(state)
            msg = str(res.get("message", ""))
        "s5_tavern_lantern":
            msg = str(StoryUtils.send_market_lanterns(state, location_code).message)
        "s5_village_start":
            var res := Stage5Utils.start_live_village_venture(state, key)
            if res.ok:
                msg = "翼村已安排工位。村民会自己出车，担保只用于填补工钱缺口。"
            else:
                msg = "暂时开不了工位，请检查担保款。"
        "s5_village_withdraw":
            var res := Stage5Utils.withdraw_village_guarantee(state, key)
            if res.ok:
                msg = "已收回 %d 德里。从下一趟出发开始核算自主经营。" % res.refunded
        "s6_successor":
            if key != location_code:
                return
            msg = GlobalSave.save_economy_successor(state).message
        "s6_open_fiscal":
            var loc_name: String = str(MarketNames.LOCATION_LABEL.get(key, key))
            var res := Stage6Utils.register_polity_fiscal(state, {
                "polity_id": "pol_" + key, "name": loc_name + "城库", "collection_point": key,
                "initial_cash": 0, "sync_from_location_tax": true,
            })
            msg = "已核查并建立%s财政账簿（同步当地真实税率，零造钱）。" % loc_name if bool(res.get("ok", false)) else "无法立账。"
        "s6_advance":
            var res := Stage6Utils.execute_war_finance_action(state, key, "ally_merchant_advance", {"lender_id": "player", "amount": 200, "live_terms": true})
            if bool(res.get("ok", false)):
                GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
                msg = "已向城库垫资 200 德里，14 日后按城库余款偿还。"
            else:
                msg = "现金不足 200 德里。"
        "s6_repay":
            var res := Stage6Utils.execute_war_finance_action(state, key, "postwar_repay_debt", {})
            if bool(res.get("ok", false)):
                GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
                msg = "收回城库偿还垫款 %d 德里。" % int(res.get("repaid", 0))
            else:
                msg = "城库眼下无足够可还余额。"
        "s5_steward":
            if key != location_code or not Stage5Utils.workshop_info(state, key).get("active", false):
                return
            var policy: Dictionary = Stage5Utils.get_stage5_readonly(state).get("steward_policies", {}).get(key, {})
            var enabled: bool = not policy.get("enabled", false)
            Stage5Utils.configure_steward_policy(state, key, {"enabled": enabled})
            msg = "管家将留两份粮、五百德里，新单最多花两百。已接订单照约结清。" if enabled else "已关闭管家限额，按工坊原有规则续单。"
        "s6_accord":
            var day := int(WSData.get_system_counter())
            if key != _linen_accord_destination(state, day):
                return
            var res := Stage6Utils.negotiate_peaceful_trade_accord(state, {
                "authorized_signers_agreed": true, "city_a": location_code, "city_b": key,
                "consideration": "upkeep_share", "fee_cash": 100, "duration_days": 15, "start_day": day,
            })
            msg = "这条商路的亚麻布可免关税，至第 %d 天。" % int(res.accord.end_day) if res.ok else "通商未签成，请核对现钱。"
        "s6_transit":
            if key != location_code or not _can_sign_linen_pact(state, key):
                return
            var res := Stage6Utils.sign_limited_transit_pact(state, {
                "authorized_party_agreed": true, "payer_id": "player", "payee_id": "pol_" + key,
                "route_location": key, "goods_uids": [MarketNames.GOODS_LINEN], "advance_cash": 120,
                "start_day": int(WSData.get_system_counter()), "end_day": int(WSData.get_system_counter()) + 9,
            })
            if bool(res.get("ok", false)):
                GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
                msg = "本地亚麻布通商证已生效，含今天共 10 天。"
            else:
                msg = "现金不足或条件不符。"
    if not msg.is_empty():
        GlobalMessageInterface.show_center_message(msg, 2.8)

func _sell_local(menu, option: Dictionary, trigger_btn: Button = null) -> void:
    var result: String = menu.sell_quote(option)
    var ok: bool = result.begins_with("已卖出")
    if ok:
        EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    if trigger_btn != null and is_instance_valid(trigger_btn):
        EconomyPixelUiHelper.pop_float(self, trigger_btn, result, 1 if ok else -1, Vector2(0, -18))
    refresh()
    CommonUtils.set_text(hint_node, result)


func _show_local_management(panel: VBoxContainer, menu, action: String, choice: Dictionary = {}, drawer_frame: Control = null) -> void:
    var host: Control = drawer_frame if drawer_frame != null else panel
    for child in panel.get_children():
        panel.remove_child(child)
        child.queue_free()
    if location_code != EconomyLocalDirectTradeUtils.current_trade_location():
        host.hide()
        _local_drawer_action = ""
        _local_drawer_choice = {}
        return
    host.show()
    panel.show()
    # 刷新只还原浏览页，绝不重放付款、提货或调度动作。
    _local_drawer_action = action if action in ["overview", "self_caravan", "self_caravan_config", "bulk", "bulk_detail", "bulk_orders", "local_evolution", "village_recruit"] else "overview"
    _local_drawer_choice = choice.duplicate(true) if _local_drawer_action == action else {}
    var result: Dictionary
    if action == "overview":
        var choices: Array = [
            {"oname": "自建商队", "market_action": "self_caravan"},
            {"oname": "地方生计与托管", "market_action": "local_evolution"}
        ]
        if location_code == EconomyLocalDirectTradeUtils.LOC_SKAR:
            choices = [{"oname":"岛内采购", "market_action":"bulk"}]
        elif location_code in MarketNames.CITY_LOCATIONS:
            choices.append({"oname":"铁匠行会批购", "market_action":"local_evolution_forge"})
        if EconomyLocalDirectTradeUtils.is_village_code(location_code):
            choices.append({"oname": "本地募兵池", "market_action": "village_recruit"})
        result = {"option_list": choices}
    else:
        # 接管、护送和常跑都必须带回玩家点选的原车和原队编号。
        result = menu.navigate({"market_action": action} if choice.is_empty() else choice)
        if action in ["bulk_place", "bulk_collect", "bulk_cancel", "self_caravan_hire", "local_evolution_delegate", "village_recruit_commit"]:
            EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    var _tip_txt: String = ""
    if action == "bulk":
        _tip_txt = "【新手说明】先选一种货品：可按现价当场买走，也可压定金低价等本地凑齐再来提。"
    elif action == "overview":
        _tip_txt = "【新手说明】自建商队可派随行分队自动跑商；地方托管可留钱让本地持续替你收货。"
    if not _tip_txt.is_empty():
        var _tip_lbl := _build_card_row(_tip_txt)
        _tip_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
        panel.add_child(_tip_lbl)
    var body: String = result.get("option_content", "")
    if not body.is_empty():
        panel.add_child(_build_card_row(body))
    # 若正在查看挂单中的本地收购详情，附带原生像素收货进度条
    if action == "bulk_detail" and not str(choice.get("goods", "")).is_empty():
        var _buy_cls = preload("res://gd/util/EconomyLocalPurchaseUtils.gd")
        var _p: Dictionary = _buy_cls.preview(EconomyMarketBgUtils.get_state(), location_code, str(choice.get("goods", "")))
        var _own: Dictionary = _p.get("own", {})
        if not _own.is_empty() and int(_own.get("qty", 0)) > 0:
            var _ratio: float = float(_own.get("filled_qty", 0)) / maxf(1.0, float(_own.get("qty", 1)))
            var _bar := EconomyPixelUiHelper.make_beveled_bar(_ratio, EconomyUiKit.COLOR_GOOD, 16.0)
            panel.add_child(_bar["wrap"])
    var row := HFlowContainer.new()
    row.add_theme_constant_override("h_separation", 8)
    row.add_theme_constant_override("v_separation", 6)
    panel.add_child(row)
    for option in result.get("option_list", []):
        var next: String = option.get("market_action", "")
        if not (next.begins_with("bulk") or next.begins_with("self_caravan") or next.begins_with("local_evolution") or next.begins_with("village_recruit")):
            continue
        var _var := EconomyUiKit.BTN_SLATE
        if next in ["bulk_place", "bulk_collect", "self_caravan_hire", "village_recruit_commit", "local_evolution_delegate"]:
            _var = EconomyUiKit.BTN_PRIMARY
        elif next in ["bulk_cancel", "self_caravan_recall_all", "local_evolution_stop"]:
            _var = EconomyUiKit.BTN_DANGER
        elif next in ["bulk_detail", "bulk_confirm", "bulk_terms"]:
            _var = EconomyUiKit.BTN_COMPACT_BUY
        var _icon: Texture2D = StoryUtils.get_goods_icon(str(option.get("goods", ""))) if not str(option.get("goods", "")).is_empty() else null
        var button := EconomyUiKit.make_variant_button(option.oname, _var, Vector2(168, 40), _icon)
        EconomyPixelUiHelper.wire_button_juice(button)
        button.pressed.connect(_show_local_management.bind(panel, menu, next, option, drawer_frame))
        row.add_child(button)
    var _close_fn := func():
        EconomyPixelUiHelper.play_leather_close()
        host.hide()
        _local_drawer_action = ""
        _local_drawer_choice = {}
    if action in ["bulk", "overview"]:
        var close := EconomyUiKit.make_variant_button("收起", EconomyUiKit.BTN_SLATE, Vector2(88, 40))
        EconomyPixelUiHelper.wire_button_juice(close)
        close.pressed.connect(_close_fn)
        row.add_child(close)
    elif not action.begins_with("bulk"):
        var back := EconomyUiKit.make_variant_button("返回", EconomyUiKit.BTN_SLATE, Vector2(88, 40))
        EconomyPixelUiHelper.wire_button_juice(back)
        back.pressed.connect(_show_local_management.bind(panel, menu, "overview", {}, drawer_frame))
        row.add_child(back)
