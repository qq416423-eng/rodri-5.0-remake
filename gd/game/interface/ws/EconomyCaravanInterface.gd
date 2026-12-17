# 经营支柱 M4 行商 2.0（v2）：商队整备与行商界面
#
# 两页签 + 顶部常驻「商路风口 / 连赚 / 风声」条：
#   - 页签 1「车队与改装」：5 级车队展示与升级、载重像素进度条、M6 养兵+维护账、2 格改装槽、6 件像素改装卡
#   - 页签 2「货仓与商誉」：4 性格高对比卡、整车配货词条（自动点亮 + 下一条提示）、一键商情、各城商誉进度条
#   - 点击卡片外暗底（鼠标/触屏）均可关闭
#
# 视觉：复用 EconomyUiKit 原生皮框/石板/按钮 + trade2/ 真像素图标（全部过 UnivFD AI 感质检）。
class_name EconomyCaravanInterface
extends Control

signal close_sign()

const COLOR_AMBER: Color = Color(0.96, 0.78, 0.34, 1.0)
const COLOR_SUB: Color = Color(0.84, 0.85, 0.81, 1.0)
const COLOR_INK: Color = Color(0.14, 0.10, 0.08, 1.0)
const COLOR_TROUGH: Color = Color(0.12, 0.10, 0.08, 1.0)

var location_code: String = ""
var current_tab: int = 0

var _dim: ColorRect = null
var _panel: PanelContainer = null
var _cash_label: Label = null
var _boom_label: Label = null
var _boom_track_btn: Button = null
var _streak_label: Label = null
var _risk_label: Label = null

var _tab_caravan_btn: Button = null
var _tab_cargo_btn: Button = null
var _tab_caravan_page: VBoxContainer = null
var _tab_cargo_page: VBoxContainer = null

# Tab 0: 车队与改装
var _caravan_icon: TextureRect = null
var _caravan_name_label: Label = null
var _caravan_stats_label: Label = null
var _caravan_desc_label: Label = null
var _cap_label: Label = null
var _cap_bar_fill: ColorRect = null
var _upgrade_btn: Button = null
var _upgrade_hint_label: Label = null
var _squad_cost_label: Label = null
var _slot_row_box: HBoxContainer = null
var _mod_grid: GridContainer = null

# Tab 1: 货仓与商誉
var _weight_label: Label = null
var _trait_row_box: HBoxContainer = null
var _combo_row_box: HBoxContainer = null
var _combo_hint_label: Label = null
var _guild_intel_btn: Button = null
var _rep_list_box: VBoxContainer = null

var _toast_label: Label = null


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()
    hide()


func _make_pixel_bar(_height: float = 10.0) -> Dictionary:
    var _bg: Panel = Panel.new()
    _bg.custom_minimum_size = Vector2(0, _height)
    _bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var _sb: StyleBoxFlat = StyleBoxFlat.new()
    _sb.bg_color = COLOR_TROUGH
    _sb.set_border_width_all(1)
    _sb.border_color = COLOR_INK
    _bg.add_theme_stylebox_override("panel", _sb)
    var _fill: ColorRect = ColorRect.new()
    _fill.anchor_left = 0.0
    _fill.anchor_top = 0.0
    _fill.anchor_bottom = 1.0
    _fill.anchor_right = 0.0
    _fill.offset_left = 1.0
    _fill.offset_top = 1.0
    _fill.offset_bottom = -1.0
    _fill.offset_right = -1.0
    _fill.color = EconomyUiKit.COLOR_GOOD
    _fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bg.add_child(_fill)
    return {"root": _bg, "fill": _fill}


static func _set_bar_ratio(_fill: ColorRect, _ratio: float, _color: Color) -> void:
    if _fill == null:
        return
    var _r: float = clampf(_ratio, 0.0, 1.0)
    _fill.anchor_right = _r
    _fill.offset_right = -1.0 if _r > 0.02 else 0.0
    _fill.color = _color


static func _load_tex(_path: String) -> Texture2D:
    if not StringUtils.is_empty(_path) and ResourceLoader.exists(_path):
        return load(_path) as Texture2D
    return null


func _make_inset_style(_pad_h: float = 8.0, _pad_v: float = 6.0, _bg: Color = Color(0.22, 0.27, 0.30, 0.94)) -> StyleBoxFlat:
    var _sb: StyleBoxFlat = StyleBoxFlat.new()
    _sb.bg_color = _bg
    _sb.set_border_width_all(1)
    _sb.border_color = COLOR_INK
    _sb.content_margin_left = _pad_h
    _sb.content_margin_right = _pad_h
    _sb.content_margin_top = _pad_v
    _sb.content_margin_bottom = _pad_v
    return _sb


func _make_badge(_text: String, _bg_color: Color, _text_color: Color = EconomyUiKit.COLOR_TEXT) -> PanelContainer:
    var _pc: PanelContainer = PanelContainer.new()
    var _sb: StyleBoxFlat = StyleBoxFlat.new()
    _sb.bg_color = _bg_color
    _sb.set_border_width_all(1)
    _sb.border_color = COLOR_INK
    _sb.content_margin_left = 8.0
    _sb.content_margin_right = 8.0
    _sb.content_margin_top = 2.0
    _sb.content_margin_bottom = 2.0
    _pc.add_theme_stylebox_override("panel", _sb)
    var _lb: Label = Label.new()
    _lb.text = _text
    _lb.add_theme_font_size_override("font_size", 12)
    _lb.add_theme_color_override("font_color", _text_color)
    _pc.add_child(_lb)
    return _pc


func _build_ui() -> void:
    # 暗底遮罩：点击空白关闭（鼠标+触屏）
    _dim = ColorRect.new()
    _dim.name = "BackdropDim"
    _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dim.color = Color(0.05, 0.04, 0.03, 0.64)
    _dim.mouse_filter = Control.MOUSE_FILTER_STOP
    _dim.gui_input.connect(_on_dim_gui_input)
    add_child(_dim)

    var _center: CenterContainer = CenterContainer.new()
    _center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _center.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(_center)

    _panel = PanelContainer.new()
    _panel.name = "CaravanMainPanel"
    _panel.custom_minimum_size = Vector2(890, 640)
    _panel.mouse_filter = Control.MOUSE_FILTER_STOP
    _panel.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    _center.add_child(_panel)

    var _root_vb: VBoxContainer = VBoxContainer.new()
    _root_vb.add_theme_constant_override("separation", 6)
    _panel.add_child(_root_vb)

    # 1. 顶栏
    var _header: HBoxContainer = HBoxContainer.new()
    _header.add_theme_constant_override("separation", 10)
    _root_vb.add_child(_header)

    var _title: Label = Label.new()
    _title.text = EconomyTrade2Constants.TITLE_CARAVAN_PANEL
    _title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _title.add_theme_font_size_override("font_size", 22)
    _title.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _header.add_child(_title)

    _cash_label = Label.new()
    _cash_label.add_theme_font_size_override("font_size", 15)
    _cash_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _header.add_child(_cash_label)

    var _close_btn: Button = Button.new()
    _close_btn.text = EconomyTrade2Constants.BTN_CLOSE
    _close_btn.custom_minimum_size = Vector2(84, 34)
    EconomyUiKit.apply_button_style(_close_btn)
    _close_btn.pressed.connect(close_panel)
    _header.add_child(_close_btn)

    # 2. 常驻状态条：商路风口 + 连赚 + 风声
    var _strip: PanelContainer = PanelContainer.new()
    _strip.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(7.0))
    _root_vb.add_child(_strip)

    var _strip_hb: HBoxContainer = HBoxContainer.new()
    _strip_hb.add_theme_constant_override("separation", 8)
    _strip.add_child(_strip_hb)

    _strip_hb.add_child(EconomyUiKit.make_icon(_load_tex(EconomyTrade2Constants.ICON_BOOM), Vector2(22, 22)))
    _boom_label = Label.new()
    _boom_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _boom_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _boom_label.add_theme_font_size_override("font_size", 13)
    _boom_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _strip_hb.add_child(_boom_label)

    _boom_track_btn = Button.new()
    _boom_track_btn.text = EconomyTrade2Constants.BTN_TRACK_BOOM
    _boom_track_btn.custom_minimum_size = Vector2(96, 30)
    EconomyUiKit.apply_button_style(_boom_track_btn)
    _boom_track_btn.add_theme_font_size_override("font_size", 12)
    _boom_track_btn.pressed.connect(_on_track_boom_pressed)
    _strip_hb.add_child(_boom_track_btn)

    _strip_hb.add_child(VSeparator.new())
    _strip_hb.add_child(EconomyUiKit.make_icon(_load_tex(EconomyTrade2Constants.ICON_STREAK), Vector2(20, 20)))
    _streak_label = Label.new()
    _streak_label.add_theme_font_size_override("font_size", 13)
    _streak_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _strip_hb.add_child(_streak_label)

    _strip_hb.add_child(VSeparator.new())
    _strip_hb.add_child(EconomyUiKit.make_icon(_load_tex(EconomyTrade2Constants.ICON_RISK), Vector2(20, 20)))
    _risk_label = Label.new()
    _risk_label.add_theme_font_size_override("font_size", 13)
    _strip_hb.add_child(_risk_label)

    # 3. 页签切换栏
    var _tabs: HBoxContainer = HBoxContainer.new()
    _tabs.add_theme_constant_override("separation", 8)
    _root_vb.add_child(_tabs)

    _tab_caravan_btn = Button.new()
    _tab_caravan_btn.name = "TabCaravanButton"
    _tab_caravan_btn.text = EconomyTrade2Constants.TAB_CARAVAN
    _tab_caravan_btn.custom_minimum_size = Vector2(150, 34)
    EconomyUiKit.apply_button_style(_tab_caravan_btn)
    _tab_caravan_btn.pressed.connect(func(): switch_tab(0))
    _tabs.add_child(_tab_caravan_btn)

    _tab_cargo_btn = Button.new()
    _tab_cargo_btn.name = "TabCargoRepButton"
    _tab_cargo_btn.text = EconomyTrade2Constants.TAB_CARGO_REP
    _tab_cargo_btn.custom_minimum_size = Vector2(150, 34)
    EconomyUiKit.apply_button_style(_tab_cargo_btn)
    _tab_cargo_btn.pressed.connect(func(): switch_tab(1))
    _tabs.add_child(_tab_cargo_btn)

    var _tab_spacer: Control = Control.new()
    _tab_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _tabs.add_child(_tab_spacer)

    # 4. 页签内容区
    _build_tab_caravan(_root_vb)
    _build_tab_cargo_rep(_root_vb)

    # 5. 底部反馈行
    _toast_label = Label.new()
    _toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _toast_label.add_theme_font_size_override("font_size", 13)
    _toast_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
    _root_vb.add_child(_toast_label)

    switch_tab(0)


func _build_tab_caravan(_parent: VBoxContainer) -> void:
    _tab_caravan_page = VBoxContainer.new()
    _tab_caravan_page.name = "TabCaravanPage"
    _tab_caravan_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _tab_caravan_page.add_theme_constant_override("separation", 5)
    _parent.add_child(_tab_caravan_page)

    # 车队档位卡
    var _card: PanelContainer = PanelContainer.new()
    _card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(8.0))
    _tab_caravan_page.add_child(_card)

    var _hb: HBoxContainer = HBoxContainer.new()
    _hb.add_theme_constant_override("separation", 12)
    _card.add_child(_hb)

    _caravan_icon = EconomyUiKit.make_icon(null, Vector2(64, 64))
    _hb.add_child(_caravan_icon)

    var _info_vb: VBoxContainer = VBoxContainer.new()
    _info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _info_vb.add_theme_constant_override("separation", 3)
    _hb.add_child(_info_vb)

    _caravan_name_label = Label.new()
    _caravan_name_label.add_theme_font_size_override("font_size", 19)
    _caravan_name_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _info_vb.add_child(_caravan_name_label)

    _caravan_stats_label = Label.new()
    _caravan_stats_label.add_theme_font_size_override("font_size", 14)
    _caravan_stats_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _info_vb.add_child(_caravan_stats_label)

    _caravan_desc_label = Label.new()
    _caravan_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _caravan_desc_label.add_theme_font_size_override("font_size", 12)
    _caravan_desc_label.add_theme_color_override("font_color", COLOR_SUB)
    _info_vb.add_child(_caravan_desc_label)

    var _cap_hb: HBoxContainer = HBoxContainer.new()
    _cap_hb.add_theme_constant_override("separation", 8)
    _info_vb.add_child(_cap_hb)
    _cap_label = Label.new()
    _cap_label.add_theme_font_size_override("font_size", 12)
    _cap_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _cap_hb.add_child(_cap_label)
    var _bar: Dictionary = _make_pixel_bar(10.0)
    (_bar["root"] as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _cap_bar_fill = _bar["fill"]
    _cap_hb.add_child(_bar["root"])

    var _up_vb: VBoxContainer = VBoxContainer.new()
    _up_vb.custom_minimum_size = Vector2(204, 0)
    _up_vb.alignment = BoxContainer.ALIGNMENT_CENTER
    _up_vb.add_theme_constant_override("separation", 4)
    _hb.add_child(_up_vb)

    _upgrade_btn = Button.new()
    _upgrade_btn.custom_minimum_size = Vector2(198, 42)
    EconomyUiKit.apply_button_style(_upgrade_btn)
    _upgrade_btn.pressed.connect(_on_upgrade_pressed)
    _up_vb.add_child(_upgrade_btn)

    _upgrade_hint_label = Label.new()
    _upgrade_hint_label.custom_minimum_size = Vector2(196, 0)
    _upgrade_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _upgrade_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _upgrade_hint_label.add_theme_font_size_override("font_size", 11)
    _upgrade_hint_label.add_theme_color_override("font_color", COLOR_SUB)
    _up_vb.add_child(_upgrade_hint_label)

    # M6 养兵与维护费
    _squad_cost_label = Label.new()
    _squad_cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _squad_cost_label.add_theme_font_size_override("font_size", 12)
    _squad_cost_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _tab_caravan_page.add_child(_squad_cost_label)

    # 2 格改装槽
    var _slot_title: Label = Label.new()
    _slot_title.text = "车队改装槽（新槽首次免费装配，更换花费 %d 德里）" % EconomyTrade2Constants.MOD_SWAP_COST
    _slot_title.add_theme_font_size_override("font_size", 14)
    _slot_title.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _tab_caravan_page.add_child(_slot_title)

    _slot_row_box = HBoxContainer.new()
    _slot_row_box.add_theme_constant_override("separation", 8)
    _tab_caravan_page.add_child(_slot_row_box)

    # 6 件改装件网格
    var _mod_title: Label = Label.new()
    _mod_title.text = "可选改装件（按路线与货品自由搭配）"
    _mod_title.add_theme_font_size_override("font_size", 14)
    _mod_title.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _tab_caravan_page.add_child(_mod_title)

    var _mod_scroll: ScrollContainer = ScrollContainer.new()
    _mod_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _mod_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _tab_caravan_page.add_child(_mod_scroll)

    _mod_grid = GridContainer.new()
    _mod_grid.columns = 2
    _mod_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _mod_grid.add_theme_constant_override("h_separation", 8)
    _mod_grid.add_theme_constant_override("v_separation", 5)
    _mod_scroll.add_child(_mod_grid)


func _build_tab_cargo_rep(_parent: VBoxContainer) -> void:
    _tab_cargo_page = VBoxContainer.new()
    _tab_cargo_page.name = "TabCargoRepPage"
    _tab_cargo_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _tab_cargo_page.add_theme_constant_override("separation", 8)
    _parent.add_child(_tab_cargo_page)

    # 货物性格与配货词条
    var _trait_card: PanelContainer = PanelContainer.new()
    _trait_card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(10.0))
    _tab_cargo_page.add_child(_trait_card)

    var _tvb: VBoxContainer = VBoxContainer.new()
    _tvb.add_theme_constant_override("separation", 6)
    _trait_card.add_child(_tvb)

    var _thdr: HBoxContainer = HBoxContainer.new()
    _tvb.add_child(_thdr)
    var _ttitle: Label = Label.new()
    _ttitle.text = "手头货物性格与配货词条（自动点亮，最多 2 条）"
    _ttitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _ttitle.add_theme_font_size_override("font_size", 14)
    _ttitle.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _thdr.add_child(_ttitle)

    _weight_label = Label.new()
    _weight_label.add_theme_font_size_override("font_size", 12)
    _weight_label.add_theme_color_override("font_color", Color(0.62, 0.94, 0.58, 1.0))
    _thdr.add_child(_weight_label)

    _trait_row_box = HBoxContainer.new()
    _trait_row_box.add_theme_constant_override("separation", 8)
    _tvb.add_child(_trait_row_box)

    _combo_row_box = HBoxContainer.new()
    _combo_row_box.add_theme_constant_override("separation", 6)
    _tvb.add_child(_combo_row_box)

    _combo_hint_label = Label.new()
    _combo_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _combo_hint_label.add_theme_font_size_override("font_size", 12)
    _combo_hint_label.add_theme_color_override("font_color", COLOR_SUB)
    _tvb.add_child(_combo_hint_label)

    # 各城商誉 + 一键商情
    var _rhdr: HBoxContainer = HBoxContainer.new()
    _rhdr.add_theme_constant_override("separation", 8)
    _tab_cargo_page.add_child(_rhdr)

    var _rtitle: Label = Label.new()
    _rtitle.text = "各城商人信誉（陌生人 → 熟客 30 → 贵宾 80）"
    _rtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _rtitle.add_theme_font_size_override("font_size", 14)
    _rtitle.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _rhdr.add_child(_rtitle)

    _guild_intel_btn = Button.new()
    _guild_intel_btn.name = "GuildIntelButton"
    _guild_intel_btn.custom_minimum_size = Vector2(180, 32)
    EconomyUiKit.apply_button_style(_guild_intel_btn)
    _guild_intel_btn.add_theme_font_size_override("font_size", 12)
    _guild_intel_btn.pressed.connect(_on_guild_intel_pressed)
    _rhdr.add_child(_guild_intel_btn)

    var _scroll: ScrollContainer = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _tab_cargo_page.add_child(_scroll)

    _rep_list_box = VBoxContainer.new()
    _rep_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _rep_list_box.add_theme_constant_override("separation", 6)
    _scroll.add_child(_rep_list_box)


func open(_location_code: String) -> void:
    location_code = _location_code
    _toast_label.text = ""
    # 打开车队面板时懒初始化当前风口，让玩家立刻有奔头
    EconomyTrade2Utils.get_or_refresh_boom(true, false)
    refresh()
    show()


func close_panel() -> void:
    hide()
    close_sign.emit()


func switch_tab(_index: int) -> void:
    current_tab = clampi(_index, 0, 1)
    if _tab_caravan_page != null:
        _tab_caravan_page.visible = (current_tab == 0)
    if _tab_cargo_page != null:
        _tab_cargo_page.visible = (current_tab == 1)
    if _tab_caravan_btn != null and _tab_cargo_btn != null:
        _tab_caravan_btn.modulate = Color(1.0, 0.96, 0.80, 1.0) if current_tab == 0 else Color(0.75, 0.72, 0.68, 1.0)
        _tab_cargo_btn.modulate = Color(1.0, 0.96, 0.80, 1.0) if current_tab == 1 else Color(0.75, 0.72, 0.68, 1.0)


func _on_dim_gui_input(_event: InputEvent) -> void:
    if _event is InputEventMouseButton and _event.pressed and _event.button_index == MOUSE_BUTTON_LEFT:
        close_panel()
    elif _event is InputEventScreenTouch and _event.pressed:
        close_panel()


func _set_toast(_text: String, _is_good: bool) -> void:
    _toast_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD if _is_good else EconomyUiKit.COLOR_BAD)
    _toast_label.text = _text


func refresh() -> void:
    _cash_label.text = "现金 %d 德里" % WSData.get_player_money()
    _refresh_status_strip()
    _refresh_caravan_tab()
    _refresh_cargo_rep_tab()


func _refresh_status_strip() -> void:
    var _boom: Dictionary = EconomyTrade2Utils.get_active_boom()
    var _today: int = int(WSData.get_system_counter())
    if _boom.is_empty():
        _boom_label.text = "商路风口：暂无（出城后自动开启）"
        _boom_track_btn.disabled = true
        _boom_track_btn.text = EconomyTrade2Constants.BTN_TRACK_BOOM
    else:
        var _left: int = maxi(int(_boom.get("end_day", _today)) - _today + 1, 1)
        _boom_label.text = "风口：%s「%s」收 %s（+20%% · %d天）" % [
            str(_boom.get("city_name", "")),
            str(_boom.get("title", "")),
            EconomyTrade2Utils.get_boom_goods_text(_boom),
            _left,
        ]
        _boom_track_btn.disabled = false
        _boom_track_btn.text = EconomyTrade2Constants.BTN_UNTRACK_BOOM if EconomyTrade2Utils.is_boom_tracked() else EconomyTrade2Constants.BTN_TRACK_BOOM

    var _streak: int = EconomyTrade2Utils.get_streak()
    var _s_pct: int = int(round(EconomyTrade2Utils.get_streak_ratio(_streak) * 100.0))
    _streak_label.text = "%d连赚 +%d%%" % [_streak, _s_pct] if _s_pct > 0 else "%d连赚" % _streak

    var _risk: int = EconomyTrade2Utils.get_risk()
    _risk_label.text = "风声 %d%%" % _risk
    var _rcol: Color = EconomyUiKit.COLOR_GOOD
    if _risk >= 90:
        _rcol = EconomyUiKit.COLOR_BAD
    elif _risk >= EconomyTrade2Constants.RISK_WARN_THRESHOLD:
        _rcol = COLOR_AMBER
    _risk_label.add_theme_color_override("font_color", _rcol)


func _refresh_caravan_tab() -> void:
    var _lv: int = EconomyTrade2Utils.get_caravan_level()
    var _tier: Dictionary = EconomyTrade2Utils.get_caravan_tier_info(_lv)
    _caravan_icon.texture = _load_tex(str(_tier.get("icon", "")))

    var _extra_cap: int = EconomyTrade2Utils.get_extra_carrying_capacity()
    var _escort: int = EconomyTrade2Utils.get_caravan_escort_power()
    var _upkeep: int = EconomyTrade2Utils.get_caravan_upkeep()
    _caravan_name_label.text = "Lv.%d  %s" % [_lv, str(_tier.get("name", ""))]
    _caravan_stats_label.text = "额外载重 +%d   |   护卫威慑 %d   |   维护费 %d/周期" % [_extra_cap, _escort, _upkeep]
    _caravan_desc_label.text = str(_tier.get("desc", ""))

    # 载重进度条
    var _bag: Dictionary = EconomyTrade2Utils.get_bag_trait_summary()
    var _wt: int = int(_bag.get("total_weight", 0))
    var _total_cap: int = _extra_cap
    var _tn = WSData.get_player_team_node()
    if _tn != null and is_instance_valid(_tn) and _tn.get("team_info") != null:
        _total_cap = maxi(int(_tn.team_info.get("carrying_capacity")), _extra_cap)
    _total_cap = maxi(_total_cap, 100)
    var _ratio: float = float(_wt) / float(_total_cap)
    _cap_label.text = "负重 %d / %d" % [_wt, _total_cap]
    var _bcol: Color = EconomyUiKit.COLOR_GOOD
    if _ratio >= 1.0:
        _bcol = EconomyUiKit.COLOR_BAD
    elif _ratio >= 0.75:
        _bcol = COLOR_AMBER
    _set_bar_ratio(_cap_bar_fill, _ratio, _bcol)

    var _check: Dictionary = EconomyTrade2Utils.can_upgrade_caravan(location_code)
    if _lv >= EconomyTrade2Constants.CARAVAN_MAX_LEVEL:
        _upgrade_btn.text = EconomyTrade2Constants.BTN_MAX_LEVEL
        _upgrade_btn.disabled = true
        _upgrade_hint_label.text = "已达最高档护卫大车队"
    else:
        var _next_tier: Dictionary = EconomyTrade2Utils.get_caravan_tier_info(_lv + 1)
        var _cost: int = int(_check.get("cost", 0))
        _upgrade_btn.text = "升至 %s（%d）" % [str(_next_tier.get("short_name", "")), _cost]
        _upgrade_btn.disabled = not bool(_check.get("ok", false))
        _upgrade_hint_label.text = str(_next_tier.get("desc", "")) if bool(_check.get("ok", false)) else str(_check.get("reason", ""))

    # M6 队伍养兵 + 车队维护账
    var _sq: Dictionary = EconomyTrade2Utils.get_team_unit_cost_summary()
    var _cnt: int = int(_sq.get("soldier_count", 0))
    var _tmp: int = int(_sq.get("temp_soldier_count", 0))
    var _wage: int = int(_sq.get("cycle_wage", 0))
    var _uk: int = int(_sq.get("caravan_upkeep", 0))
    var _tot: int = int(_sq.get("total_cycle_cost", 0))
    var _daily: int = int(_sq.get("daily_breakeven", 0))
    var _tmp_str: String = "（另含 %d 名临时兵单独算租）" % _tmp if _tmp > 0 else ""
    if _tot > 0:
        _squad_cost_label.text = "周期开销：常备兵 %d 名（军饷 %d，均摊 %d/兵）+ 车队维护 %d = %d 德里 · 日均需净赚 %d%s" % [
            _cnt, _wage, int(_sq.get("avg_per_soldier", 0)), _uk, _tot, _daily, _tmp_str
        ]
    else:
        _squad_cost_label.text = "周期开销：0 军饷 + 0 维护，当前无固定开支%s" % _tmp_str

    # 2 格改装槽
    CommonUtils.clear_node(_slot_row_box)
    var _slots: int = EconomyTrade2Utils.get_mod_slot_count(_lv)
    var _equipped: Array = EconomyTrade2Utils.get_equipped_mods()
    for _i in range(2):
        var _sc: PanelContainer = PanelContainer.new()
        _sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _sc.add_theme_stylebox_override("panel", _make_inset_style(10.0, 5.0, Color(0.24, 0.29, 0.32, 0.96)))
        var _shb: HBoxContainer = HBoxContainer.new()
        _shb.add_theme_constant_override("separation", 8)
        _sc.add_child(_shb)
        if _i >= _slots:
            var _req_lv: int = 2 if _i == 0 else 4
            var _lk: Label = Label.new()
            _lk.text = "改装槽 %d：升至 Lv.%d 解锁" % [_i + 1, _req_lv]
            _lk.add_theme_font_size_override("font_size", 13)
            _lk.add_theme_color_override("font_color", COLOR_SUB)
            _shb.add_child(_lk)
        elif _i < _equipped.size():
            var _mid: String = str(_equipped[_i])
            var _def: Dictionary = EconomyTrade2Utils.get_caravan_mod_def(_mid)
            _shb.add_child(EconomyUiKit.make_icon(_load_tex(str(_def.get("icon", ""))), Vector2(28, 28)))
            var _ml: Label = Label.new()
            _ml.text = "槽 %d：%s" % [_i + 1, str(_def.get("name", ""))]
            _ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            _ml.add_theme_font_size_override("font_size", 13)
            _ml.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
            _shb.add_child(_ml)
            var _rm: Button = Button.new()
            _rm.text = "卸下"
            _rm.custom_minimum_size = Vector2(58, 28)
            EconomyUiKit.apply_button_style(_rm)
            _rm.add_theme_font_size_override("font_size", 11)
            var _slot_idx: int = _i
            _rm.pressed.connect(func(): _on_unequip_mod(_slot_idx))
            _shb.add_child(_rm)
        else:
            var _cost_hint: String = "首次免费" if EconomyTrade2Utils.get_mod_equip_cost(_i) == 0 else "装配 %d" % EconomyTrade2Constants.MOD_SWAP_COST
            var _em: Label = Label.new()
            _em.text = "槽 %d：空槽（点下方%s）" % [_i + 1, _cost_hint]
            _em.add_theme_font_size_override("font_size", 13)
            _em.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
            _shb.add_child(_em)
        _slot_row_box.add_child(_sc)

    # 6 件改装件卡
    CommonUtils.clear_node(_mod_grid)
    var _next_cost: int = EconomyTrade2Utils.get_mod_equip_cost(-1)
    for _m: Dictionary in EconomyTrade2Utils.get_all_caravan_mods():
        var _mid: String = str(_m.get("id", ""))
        var _is_eq: bool = _equipped.has(_mid)
        var _mc: PanelContainer = PanelContainer.new()
        _mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var _mbg: Color = Color(0.26, 0.32, 0.28, 0.98) if _is_eq else Color(0.22, 0.27, 0.30, 0.96)
        _mc.add_theme_stylebox_override("panel", _make_inset_style(8.0, 5.0, _mbg))
        var _mhb: HBoxContainer = HBoxContainer.new()
        _mhb.add_theme_constant_override("separation", 8)
        _mc.add_child(_mhb)
        _mhb.add_child(EconomyUiKit.make_icon(_load_tex(str(_m.get("icon", ""))), Vector2(30, 30)))
        var _mvb: VBoxContainer = VBoxContainer.new()
        _mvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _mhb.add_child(_mvb)
        var _mn: Label = Label.new()
        _mn.text = str(_m.get("name", ""))
        _mn.add_theme_font_size_override("font_size", 13)
        _mn.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT if _is_eq else EconomyUiKit.COLOR_TEXT)
        _mvb.add_child(_mn)
        var _me: Label = Label.new()
        _me.text = str(_m.get("effect", ""))
        _me.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        _me.add_theme_font_size_override("font_size", 11)
        _me.add_theme_color_override("font_color", COLOR_SUB)
        _mvb.add_child(_me)

        var _mb: Button = Button.new()
        _mb.custom_minimum_size = Vector2(78, 30)
        EconomyUiKit.apply_button_style(_mb)
        _mb.add_theme_font_size_override("font_size", 11)
        if _is_eq:
            _mb.text = "已装配"
            _mb.disabled = true
        elif _slots <= 0:
            _mb.text = "未解锁"
            _mb.disabled = true
        elif _next_cost == 0:
            _mb.text = "免费装"
        else:
            _mb.text = "装 %d" % _next_cost
            _mb.disabled = WSData.get_player_money() < _next_cost
        var _cap_id: String = _mid
        _mb.pressed.connect(func(): _on_equip_mod(_cap_id))
        _mhb.add_child(_mb)
        _mod_grid.add_child(_mc)


func _refresh_cargo_rep_tab() -> void:
    var _bag: Dictionary = EconomyTrade2Utils.get_bag_trait_summary()
    var _counts: Dictionary = _bag.get("counts", {})
    var _daily_risk: int = EconomyTrade2Utils.get_daily_risk_gain(_bag)
    _weight_label.text = "总重 %d · 车队载重 +%d · 日增风声 +%d" % [
        int(_bag.get("total_weight", 0)),
        EconomyTrade2Utils.get_extra_carrying_capacity(),
        _daily_risk,
    ]

    CommonUtils.clear_node(_trait_row_box)
    for _tk: String in EconomyTrade2Constants.TRAIT_ORDER:
        var _meta: Dictionary = EconomyTrade2Utils.get_trait_meta(_tk)
        var _cnt: int = int(_counts.get(_tk, 0))
        var _pill: PanelContainer = PanelContainer.new()
        _pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var _pbg: Color = Color(0.23, 0.28, 0.31, 0.96) if _cnt > 0 else Color(0.18, 0.21, 0.23, 0.90)
        _pill.add_theme_stylebox_override("panel", _make_inset_style(8.0, 6.0, _pbg))
        var _hb: HBoxContainer = HBoxContainer.new()
        _hb.add_theme_constant_override("separation", 6)
        _pill.add_child(_hb)
        _hb.add_child(EconomyUiKit.make_icon(_load_tex(str(_meta.get("icon", ""))), Vector2(30, 30)))
        var _vb: VBoxContainer = VBoxContainer.new()
        _vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _hb.add_child(_vb)
        var _l1: Label = Label.new()
        _l1.text = "%s ×%d" % [str(_meta.get("name", "")), _cnt]
        _l1.add_theme_font_size_override("font_size", 14)
        _l1.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT if _cnt > 0 else EconomyUiKit.COLOR_TEXT)
        _vb.add_child(_l1)
        var _l2: Label = Label.new()
        _l2.text = str(_meta.get("short", ""))
        _l2.add_theme_font_size_override("font_size", 11)
        _l2.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72) if _cnt > 0 else COLOR_SUB)
        _vb.add_child(_l2)
        _trait_row_box.add_child(_pill)

    CommonUtils.clear_node(_combo_row_box)
    var _eval: Dictionary = EconomyTrade2Utils.evaluate_combos(_counts)
    var _active: Array = _eval.get("active", [])
    if _active.is_empty():
        _combo_row_box.add_child(_make_badge("当前未点亮词条", Color(0.28, 0.25, 0.22), COLOR_SUB))
    else:
        for _cdef: Dictionary in _active:
            var _is_risky: bool = bool(_cdef.get("risky", false))
            var _bg: Color = Color(0.55, 0.18, 0.16) if _is_risky else Color(0.20, 0.44, 0.22)
            _combo_row_box.add_child(_make_badge("★ %s：%s" % [str(_cdef.get("name", "")), str(_cdef.get("effect", ""))], _bg))
    _combo_hint_label.text = str(_eval.get("next_hint", ""))

    # 一键商情按钮
    if StringUtils.is_empty(location_code):
        _guild_intel_btn.text = "查本城商情"
        _guild_intel_btn.disabled = true
    else:
        var _fee: int = EconomyTrade2Utils.get_guild_intel_fee(location_code)
        _guild_intel_btn.text = "查本城商情（免费）" if _fee == 0 else "查本城商情（%d）" % _fee
        _guild_intel_btn.disabled = _fee > WSData.get_player_money()

    # 各城商誉列表（含进度条）
    CommonUtils.clear_node(_rep_list_box)
    var _rows: Array = EconomyTrade2Utils.get_all_city_rep_rows(location_code)
    if _rows.is_empty():
        var _empty: Label = Label.new()
        _empty.text = "跨城跑商、完成订单或路上助人，即可累积商誉升为熟客、贵宾。"
        _empty.add_theme_color_override("font_color", COLOR_SUB)
        _rep_list_box.add_child(_empty)
    else:
        for _row: Dictionary in _rows:
            var _card: PanelContainer = PanelContainer.new()
            _card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(8.0))
            var _rhb: HBoxContainer = HBoxContainer.new()
            _rhb.add_theme_constant_override("separation", 10)
            _card.add_child(_rhb)
            _rhb.add_child(EconomyUiKit.make_icon(_load_tex(str(_row.get("icon", ""))), Vector2(30, 30)))

            var _rvb: VBoxContainer = VBoxContainer.new()
            _rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            _rvb.add_theme_constant_override("separation", 3)
            _rhb.add_child(_rvb)

            var _top_hb: HBoxContainer = HBoxContainer.new()
            _rvb.add_child(_top_hb)
            var _score: int = int(_row.get("score", 0))
            var _tier: int = int(_row.get("tier", 0))
            var _prefix: String = "【本城】" if bool(_row.get("is_current", false)) else ""
            var _nl: Label = Label.new()
            _nl.text = "%s%s  [%s %d/100]" % [_prefix, str(_row.get("location_name", "")), str(_row.get("tier_name", "")), _score]
            _nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            _nl.add_theme_font_size_override("font_size", 13)
            _nl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT if _tier >= 2 else EconomyUiKit.COLOR_TEXT)
            _top_hb.add_child(_nl)

            var _bl: Label = Label.new()
            _bl.text = str(_row.get("benefit", ""))
            _bl.add_theme_font_size_override("font_size", 11)
            _bl.add_theme_color_override("font_color", Color(0.62, 0.94, 0.58, 1.0) if _tier > 0 else COLOR_SUB)
            _top_hb.add_child(_bl)

            var _rbar: Dictionary = _make_pixel_bar(8.0)
            var _rcol: Color = Color(0.56, 0.50, 0.42)
            if _tier >= 2:
                _rcol = EconomyUiKit.COLOR_ACCENT
            elif _tier == 1:
                _rcol = EconomyUiKit.COLOR_GOOD
            _set_bar_ratio(_rbar["fill"], float(_score) / 100.0, _rcol)
            _rvb.add_child(_rbar["root"])

            _rep_list_box.add_child(_card)


func _on_upgrade_pressed() -> void:
    var _res: Dictionary = EconomyTrade2Utils.upgrade_caravan(location_code)
    if bool(_res.get("ok", false)):
        _set_toast("升级成功！现在是 Lv.%d %s（花 %d 德里）" % [
            int(_res.get("new_level", 0)), str(_res.get("name", "")), int(_res.get("cost", 0))
        ], true)
    else:
        _set_toast(str(_res.get("reason", "无法升级")), false)
    refresh()


func _on_equip_mod(_mod_id: String) -> void:
    var _res: Dictionary = EconomyTrade2Utils.equip_caravan_mod(_mod_id)
    if bool(_res.get("ok", false)):
        var _c: int = int(_res.get("cost", 0))
        var _c_txt: String = "首次免费" if _c == 0 else "花 %d 德里" % _c
        _set_toast("已装配「%s」（%s）" % [str(_res.get("name", "")), _c_txt], true)
    else:
        _set_toast(str(_res.get("reason", "无法装配")), false)
    refresh()


func _on_unequip_mod(_slot_idx: int) -> void:
    var _res: Dictionary = EconomyTrade2Utils.unequip_caravan_mod(_slot_idx)
    if bool(_res.get("ok", false)):
        _set_toast("已卸下槽位 %d 的改装件" % (_slot_idx + 1), true)
    refresh()


func _on_track_boom_pressed() -> void:
    var _now: bool = EconomyTrade2Utils.toggle_track_boom()
    _set_toast("已在大地图标记商路风口！" if _now else "已取消风口追踪", true)
    refresh()


func _on_guild_intel_pressed() -> void:
    var _res: Dictionary = EconomyTrade2Utils.query_guild_intel(location_code)
    _set_toast(str(_res.get("text", "")), bool(_res.get("ok", false)))
    refresh()
