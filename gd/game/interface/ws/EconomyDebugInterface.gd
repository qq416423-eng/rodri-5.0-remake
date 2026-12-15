# 经营支柱 M0.5: 经营调试面板
#
# 热键呼出（EconomyDebugConfig.TOGGLE_KEY），受 EconomyDebugConstants.ECONOMY_DEBUG 控制；
# 开关是 false 时面板不出现、按键没反应，调试操作也会被 EconomyDebugUtils 拒绝。
#
# 面板只调 EconomyDebugUtils（它再调正式接口），自己不写任何结算逻辑。
# 界面用代码搭，图标用色块占位，不引用图片。
# 文字全部来自 EconomyDebugTextConstants，数值来自 EconomyDebugConfig。

class_name EconomyDebugInterface extends Control


const FONT_THEME = preload("res://tres/fontTheme/font_3.tres")
const FLOATING_TEXT = preload("res://tscn/game/interface/ws/FloatingText.tscn")


var _panel_node: PanelContainer = null
var _status_node: Label = null
var _warn_node: Label = null
var _result_node: Label = null
var _entry_button_node: Button = null
var _refresh_accum: float = 0.0


func _ready() -> void :
    theme = FONT_THEME
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    if not EconomyDebugUtils.is_enabled():
        visible = false
        set_process_unhandled_input(false)
        set_process(false)
        return

    _build_panel()
    _build_entry()
    _refresh()
    set_process(false)


# ------------------------------------------------------------------ 开关

func _unhandled_input(_event: InputEvent) -> void :
    if not EconomyDebugUtils.is_enabled():
        return

    if _event is InputEventKey and _event.pressed and not _event.echo:
        if _event.keycode == EconomyDebugConfig.TOGGLE_KEY:
            toggle()
            get_viewport().set_input_as_handled()


func toggle() -> void :
    if not EconomyDebugUtils.is_enabled() or _panel_node == null:
        return

    _panel_node.visible = not _panel_node.visible
    set_process(_panel_node.visible)
    if _panel_node.visible:
        _refresh()


func is_panel_open() -> bool:
    return _panel_node != null and _panel_node.visible


# 面板开着时定时刷新读数（用 _process 累加，不新建 Timer）
func _process(_delta: float) -> void :
    _refresh_accum += _delta
    if _refresh_accum < EconomyDebugConfig.REFRESH_INTERVAL:
        return

    _refresh_accum = 0.0
    _refresh()


# ------------------------------------------------------------------ 读数

func _refresh() -> void :
    if _status_node == null:
        return

    var _status: Dictionary = EconomyDebugUtils.get_status()
    var _lines: Array = [
        StringUtils.replace(
            EconomyDebugTextConstants.STATUS_DAY, [_status["day"], int(_status["period_index"]) + 1]
        ),
        StringUtils.replace(EconomyDebugTextConstants.STATUS_DAYS_LEFT, [_status["days_left"]]),
        StringUtils.replace(
            EconomyDebugTextConstants.STATUS_EXPECTED_INCOME,
            [RollingNumberLabel.format_amount(int(_status["expected_income"]))]
        ),
        StringUtils.replace(
            EconomyDebugTextConstants.STATUS_EXPECTED_WAGES,
            [RollingNumberLabel.format_amount(int(_status["expected_wages"]))]
        ),
        StringUtils.replace(
            EconomyDebugTextConstants.STATUS_MONEY,
            [RollingNumberLabel.format_amount(int(_status["money"]))]
        ),
        StringUtils.replace(EconomyDebugTextConstants.STATUS_REPUTATION, [_status["reputation"]]),
        StringUtils.replace(
            EconomyDebugTextConstants.STATUS_RECORDED,
            [
                RollingNumberLabel.format_amount(int(_status["income_recorded"])),
                RollingNumberLabel.format_amount(int(_status["spend_recorded"])),
            ]
        ),
    ]
    _status_node.text = "\n".join(PackedStringArray(_lines))

    var _shortage: int = int(_status["shortage"])
    _warn_node.visible = _shortage > 0
    if _shortage > 0:
        _warn_node.text = StringUtils.replace(
            EconomyDebugTextConstants.STATUS_WARN_SHORTAGE,
            [RollingNumberLabel.format_amount(_shortage)]
        )


# ------------------------------------------------------------------ 按钮

func _on_add_money_pressed(_amount: int) -> void :
    if EconomyDebugUtils.add_money(_amount):
        _show_result(
            StringUtils.replace(
                EconomyDebugTextConstants.RESULT_ADD_MONEY_OK,
                [RollingNumberLabel.format_amount(_amount)]
            ),
            _amount
        )
    else:
        _show_result(EconomyDebugTextConstants.RESULT_FAILED)

    _refresh()


func _on_spend_money_pressed(_amount: int) -> void :
    if EconomyDebugUtils.spend_money(_amount):
        _show_result(
            StringUtils.replace(
                EconomyDebugTextConstants.RESULT_SPEND_MONEY_OK,
                [RollingNumberLabel.format_amount(_amount)]
            ),
            - _amount
        )
    else:
        _show_result(EconomyDebugTextConstants.RESULT_SPEND_MONEY_FAIL)

    _refresh()


func _on_add_reputation_pressed(_value: int) -> void :
    if EconomyDebugUtils.add_reputation(float(_value)):
        _show_result(StringUtils.replace(EconomyDebugTextConstants.RESULT_ADD_REPUTATION_OK, [_value]))
    else:
        _show_result(EconomyDebugTextConstants.RESULT_ADD_REPUTATION_FAIL)

    _refresh()


func _on_clear_debug_data_pressed() -> void :
    var _count: int = EconomyDebugUtils.clear_debug_data()
    if _count > 0:
        _show_result(StringUtils.replace(EconomyDebugTextConstants.RESULT_CLEARED, [_count]))
    else:
        _show_result(EconomyDebugTextConstants.RESULT_CLEARED_EMPTY)

    _refresh()


# 结果行：有钱变化时响金币声并飘字（复用 M1 的 FloatingText）
func _show_result(_text: String, _amount: int = 0) -> void :
    if _result_node == null:
        return

    _result_node.text = _text
    if _amount == 0:
        return

    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    var _float_node: FloatingText = FLOATING_TEXT.instantiate()
    _float_node.theme = FONT_THEME
    _float_node.pop_amount(
        self,
        _result_node.global_position + Vector2(_result_node.size.x * 0.5, -4),
        _amount,
        EconomyTextConstants.NET_PROFIT_FLOAT_SUFFIX
    )


# ------------------------------------------------------------------ 搭界面

func _build_panel() -> void :
    _panel_node = PanelContainer.new()
    _panel_node.name = "DebugPanel"
    _panel_node.visible = false
    _panel_node.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
    _panel_node.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _panel_node.grow_vertical = Control.GROW_DIRECTION_BOTH
    _panel_node.custom_minimum_size = Vector2(EconomyDebugConfig.PANEL_MIN_WIDTH, 0)
    _panel_node.offset_right = -EconomyDebugConfig.PANEL_MARGIN
    _panel_node.add_theme_stylebox_override("panel", _flat_style(Color(0.05, 0.06, 0.08, 0.92), 12, 6))
    add_child(_panel_node)

    var _vbox: = VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", 6)
    _panel_node.add_child(_vbox)

    _vbox.add_child(_make_label(EconomyDebugTextConstants.TITLE_PANEL, CommonConstants.COLOR_ENUM.YELLOW, 18))
    _vbox.add_child(_make_label(EconomyDebugTextConstants.HINT_TOGGLE, CommonConstants.COLOR_ENUM.GREY))

    # 本周期读数
    _vbox.add_child(_make_label(EconomyDebugTextConstants.TITLE_STATUS, CommonConstants.COLOR_ENUM.YELLOW))
    _status_node = _make_label("", CommonConstants.COLOR_ENUM.WHITE)
    _status_node.name = "Status"
    _vbox.add_child(_status_node)
    _warn_node = _make_label("", CommonConstants.COLOR_ENUM.RED)
    _warn_node.name = "Warn"
    _warn_node.visible = false
    _vbox.add_child(_warn_node)

    # 钱
    _vbox.add_child(_make_label(EconomyDebugTextConstants.TITLE_MONEY, CommonConstants.COLOR_ENUM.YELLOW))
    var _money_row: = _make_row()
    _vbox.add_child(_money_row)
    for _amount: int in EconomyDebugConfig.MONEY_STEP_LIST:
        _money_row.add_child(_make_button(
            StringUtils.replace(
                EconomyDebugTextConstants.BTN_ADD_MONEY, [EconomyDebugUtils.format_step(_amount)]
            ),
            _on_add_money_pressed.bind(_amount),
            "AddMoney_" + str(_amount)
        ))
    for _amount: int in EconomyDebugConfig.MONEY_STEP_LIST:
        _money_row.add_child(_make_button(
            StringUtils.replace(
                EconomyDebugTextConstants.BTN_SPEND_MONEY, [EconomyDebugUtils.format_step(_amount)]
            ),
            _on_spend_money_pressed.bind(_amount),
            "SpendMoney_" + str(_amount)
        ))

    # 声望
    _vbox.add_child(_make_label(EconomyDebugTextConstants.TITLE_REPUTATION, CommonConstants.COLOR_ENUM.YELLOW))
    var _reputation_row: = _make_row()
    _vbox.add_child(_reputation_row)
    for _value: int in EconomyDebugConfig.REPUTATION_STEP_LIST:
        _reputation_row.add_child(_make_button(
            StringUtils.replace(EconomyDebugTextConstants.BTN_ADD_REPUTATION, [_value]),
            _on_add_reputation_pressed.bind(_value),
            "AddReputation_" + str(_value)
        ))

    # 未开放：按钮是灰的，下面写明原因
    _vbox.add_child(_make_label(EconomyDebugTextConstants.TITLE_RESERVED, CommonConstants.COLOR_ENUM.GREY))
    var _reserved_row: = _make_row()
    _vbox.add_child(_reserved_row)
    _reserved_row.add_child(_make_button(
        EconomyDebugTextConstants.BTN_FAST_FORWARD, Callable(), "FastForward", true
    ))
    _reserved_row.add_child(_make_button(
        EconomyDebugTextConstants.BTN_REFRESH_BOUNTY, Callable(), "RefreshBounty", true
    ))
    _reserved_row.add_child(_make_button(
        EconomyDebugTextConstants.BTN_PRICE_MODIFIER, Callable(), "PriceModifier", true
    ))
    _vbox.add_child(_make_label(EconomyDebugTextConstants.NOTE_FAST_FORWARD, CommonConstants.COLOR_ENUM.GREY))
    _vbox.add_child(_make_label(EconomyDebugTextConstants.NOTE_BOUNTY, CommonConstants.COLOR_ENUM.GREY))
    _vbox.add_child(_make_label(EconomyDebugTextConstants.NOTE_PRICE_MODIFIER, CommonConstants.COLOR_ENUM.GREY))

    # 清除调试数据、关闭
    var _action_row: = _make_row()
    _vbox.add_child(_action_row)
    _action_row.add_child(_make_button(
        EconomyDebugTextConstants.BTN_CLEAR_DEBUG_DATA, _on_clear_debug_data_pressed, "ClearDebugData"
    ))
    _action_row.add_child(_make_button(EconomyDebugTextConstants.BTN_CLOSE, toggle, "ClosePanel"))

    _result_node = _make_label("", CommonConstants.COLOR_ENUM.WHITE)
    _result_node.name = "Result"
    _result_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _vbox.add_child(_result_node)


# 手机上没有键盘，再放一个色块入口（只在调试开关打开时才有）
func _build_entry() -> void :
    if not EconomyDebugConfig.SHOW_TOUCH_ENTRY:
        return

    _entry_button_node = Button.new()
    _entry_button_node.name = "DebugEntry"
    _entry_button_node.text = EconomyDebugTextConstants.ENTRY_BUTTON
    _entry_button_node.focus_mode = Control.FOCUS_NONE
    _entry_button_node.custom_minimum_size = Vector2(EconomyDebugConfig.ENTRY_SIZE, EconomyDebugConfig.ENTRY_SIZE)
    _entry_button_node.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _entry_button_node.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _entry_button_node.grow_vertical = Control.GROW_DIRECTION_BEGIN
    _entry_button_node.offset_right = -EconomyDebugConfig.PANEL_MARGIN
    _entry_button_node.offset_bottom = -EconomyDebugConfig.PANEL_MARGIN

    var _style: = _flat_style(Color(0.9, 0.6, 0.1, 0.85), 0, 4)
    _entry_button_node.add_theme_stylebox_override("normal", _style)
    _entry_button_node.add_theme_stylebox_override("hover", _style)
    _entry_button_node.add_theme_stylebox_override("pressed", _style)
    _entry_button_node.pressed.connect(toggle)
    add_child(_entry_button_node)


func _make_row() -> HBoxContainer:
    var _row: = HBoxContainer.new()
    _row.add_theme_constant_override("separation", 6)
    return _row


func _make_label(_text: String, _color: Color, _font_size: int = 0) -> Label:
    var _node: = Label.new()
    _node.text = _text
    _node.add_theme_color_override("font_color", _color)
    if _font_size > 0:
        _node.add_theme_font_size_override("font_size", _font_size)

    return _node


func _make_button(_text: String, _callback: Callable, _node_name: String, _disabled: bool = false) -> Button:
    var _button: = Button.new()
    _button.name = _node_name
    _button.text = _text
    _button.disabled = _disabled
    # 不抢键盘焦点：空格是游戏里的「暂停 / 继续」，不能让按钮吃掉
    _button.focus_mode = Control.FOCUS_NONE
    if not _disabled:
        _button.pressed.connect(_callback)

    return _button


func _flat_style(_color: Color, _margin: int, _radius: int) -> StyleBoxFlat:
    var _style: = StyleBoxFlat.new()
    _style.bg_color = _color
    _style.set_content_margin_all(_margin)
    _style.set_corner_radius_all(_radius)
    return _style
