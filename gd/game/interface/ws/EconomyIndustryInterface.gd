# 经营支柱 M11: 领地产业与劳动力调度界面（v3 三段式演进 · 原生像素精雕版）
# 100% 复用 EconomyUiKit 原生底板（background_0004 / background_0005 / message_frame / message_dark_frame / message_green_frame / button_0001）、
# 原版商品与小图标、EconomyPixelUiHelper 弹性按压与像素进度条、FloatingText 飘字与 GlobalSoundManager 音效。
class_name EconomyIndustryInterface extends Control

signal close_sign

const FLOAT_TEXT_SCENE: PackedScene = preload("res://tscn/game/interface/ws/FloatingText.tscn")
const ICON_LABOR: Texture2D = preload("res://resource/icon/economy/unit_guard.png")
const ICON_MONEY: Texture2D = preload("res://resource/icon/smallIcon/money_icon_16.png")
const ICON_WARN: Texture2D = preload("res://resource/icon/smallIcon/message_warn_icon_24.png")
const ICON_STAR: Texture2D = preload("res://resource/icon/smallIcon/star_icon_14_03.png")
const ICON_BUILD: Texture2D = preload("res://resource/icon/smallIcon/build_icon_24.png")
const ICON_ARROW_UP: Texture2D = preload("res://resource/icon/economy/arrow_up.png")
const ICON_ARROW_DOWN: Texture2D = preload("res://resource/icon/economy/arrow_down.png")

const CHAIN_SHORT_NAME: Dictionary = {
    EconomyIndustryConstants.CHAIN_FARM: "种田",
    EconomyIndustryConstants.CHAIN_WOOD: "伐木",
    EconomyIndustryConstants.CHAIN_MINE: "采矿",
}

const INTENSITY_SHORT_LABEL: Dictionary = {
    EconomyIndustryConstants.INTENSITY_REST: "慢工   免费",
    EconomyIndustryConstants.INTENSITY_NORMAL: "正常   6/队",
    EconomyIndustryConstants.INTENSITY_PUSH: "赶工   12/队",
}

var location_code: String = ""

var _font_theme: Theme = null
var _frame_red_tex: Texture2D = null
var _frame_green_tex: Texture2D = null

var _fx_layer: Control = null
var _title_label: Label = null
var _labor_pill_lbl: Label = null
var _upkeep_pill_lbl: Label = null
var _happy_pill_lbl: Label = null
var _happy_arrow_icon: TextureRect = null

# v3 金色风口横幅
var _windfall_banner: PanelContainer = null
var _windfall_title_lbl: Label = null
var _windfall_tip_lbl: Label = null
var _windfall_shift_btn: Button = null
var _quick_sell_btn: Button = null

# v3 三段式托管条
var _mode_btns: Dictionary = {}        # mode_id -> Button
var _mode_hint_lbl: Label = null
var _manual_ctrl_row: HBoxContainer = null
var _steward_policy_row: HBoxContainer = null
var _steward_days_lbl: Label = null
var _policy_btns: Dictionary = {}      # policy_id -> Button
var _full_auto_bar: PanelContainer = null
var _full_auto_status_lbl: Label = null
var _override_btn: Button = null

var _warn_bar: PanelContainer = null
var _warn_icon: TextureRect = null
var _warn_label: Label = null

var _wh_label: Label = null
var _yard_icons_row: HBoxContainer = null
var _collect_btn: Button = null
var _to_wh_btn: Button = null

var _intensity_btns: Dictionary = {}   # intensity_id -> Button
var _balanced_btn: Button
var _plan_btn: Button
var _dialog: ColorRect
var _summary_label: Label
var _chain_widgets: Dictionary = {}    # chain_id -> widgets dict
var _last_preview: Dictionary = {}


func _ready() -> void:
    _font_theme = load(EconomyIndustryConstants.UI_FONT_THEME)
    _frame_red_tex = load(EconomyIndustryConstants.UI_FRAME_RED)
    _frame_green_tex = load(EconomyIndustryConstants.UI_FRAME_GREEN)
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()


func init(_location_code: String) -> void:
    _dismiss_dialog()
    location_code = _location_code
    _last_preview = {}
    _refresh_ui(false)


func _make_label(_text: String, _size: int = 16, _color: Color = EconomyUiKit.COLOR_TEXT) -> Label:
    var _lbl: Label = Label.new()
    _lbl.text = _text
    if _font_theme != null:
        _lbl.theme = _font_theme
    _lbl.add_theme_font_size_override("font_size", _size)
    _lbl.add_theme_color_override("font_color", _color)
    _lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
    _lbl.add_theme_constant_override("shadow_offset_x", 1)
    _lbl.add_theme_constant_override("shadow_offset_y", 1)
    return _lbl


func _make_native_btn(_text: String, _min_size: Vector2, _font_size: int = 15) -> Button:
    var _btn: Button = Button.new()
    _btn.text = _text
    _btn.custom_minimum_size = _min_size
    if _font_theme != null:
        _btn.theme = _font_theme
    _btn.add_theme_font_size_override("font_size", _font_size)
    EconomyUiKit.apply_button_style(_btn)
    EconomyPixelUiHelper.wire_button_juice(_btn)
    return _btn


func _play_sfx(_sfx_name: SoundConstants.SFX_NAME) -> void:
    EconomyPixelUiHelper.play_sfx(_sfx_name)


func _punch_control(_ctrl: Control, _peak_scale: float = 1.18, _dur: float = 0.16) -> void:
    EconomyPixelUiHelper.punch(_ctrl, _peak_scale, _dur)


func _flash_control(_ctrl: Control, _flash_color: Color) -> void:
    EconomyPixelUiHelper.flash(_ctrl, _flash_color)


func _pop_float(_anchor: Control, _text: String, _trend: int = 1, _offset: Vector2 = Vector2(0, -18)) -> void:
    EconomyPixelUiHelper.pop_float(_fx_layer, _anchor, _text, _trend, _offset)


func _make_green_frame_style(_margin: float = 8.0) -> StyleBoxTexture:
    var _st: StyleBoxTexture = StyleBoxTexture.new()
    _st.texture = _frame_green_tex
    _st.texture_margin_left = 24.0
    _st.texture_margin_right = 24.0
    _st.texture_margin_top = 8.0
    _st.texture_margin_bottom = 10.0
    _st.set_content_margin_all(_margin)
    return _st


func _make_gold_banner_style(_active: bool) -> StyleBoxTexture:
    var _st: StyleBoxTexture = EconomyUiKit.dark_frame_style()
    _st.content_margin_left = 14.0
    _st.content_margin_right = 14.0
    _st.content_margin_top = 8.0
    _st.content_margin_bottom = 8.0
    if _active:
        _st.modulate_color = Color(1.36, 1.16, 0.66, 1.0)
    else:
        _st.modulate_color = Color(0.92, 0.90, 0.86, 1.0)
    return _st


func _make_card_style(_gold_highlight: bool) -> StyleBoxTexture:
    var _st: StyleBoxTexture = EconomyUiKit.slate_style(10.0)
    if _gold_highlight:
        _st.modulate_color = Color(1.34, 1.18, 0.72, 1.0)
    else:
        _st.modulate_color = Color.WHITE
    return _st


func _make_stat_pill(_icon_tex: Texture2D, _init_text: String, _text_color: Color) -> Dictionary:
    var _pill: PanelContainer = PanelContainer.new()
    var _st: StyleBoxTexture = EconomyUiKit.dark_frame_style()
    _st.content_margin_left = 10.0
    _st.content_margin_right = 10.0
    _st.content_margin_top = 4.0
    _st.content_margin_bottom = 4.0
    _pill.add_theme_stylebox_override("panel", _st)

    var _hb: HBoxContainer = HBoxContainer.new()
    _hb.add_theme_constant_override("separation", 6)
    _pill.add_child(_hb)

    var _ic: TextureRect = EconomyUiKit.make_icon(_icon_tex, Vector2(18, 18))
    _hb.add_child(_ic)

    var _lbl: Label = _make_label(_init_text, 15, _text_color)
    _hb.add_child(_lbl)
    return {"pill": _pill, "icon": _ic, "label": _lbl}


func _build_ui() -> void:
    # 柔和暗幕
    var _dim: ColorRect = ColorRect.new()
    _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dim.color = Color(0.04, 0.04, 0.03, 0.68)
    _dim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_dim)

    # 主面板：100% 原版皮框底板 EconomyUiKit.frame_style() (background_0004.png)
    var _panel: PanelContainer = PanelContainer.new()
    _panel.name = "IndustryMainFrame"
    _panel.anchor_left = 0.5
    _panel.anchor_right = 0.5
    _panel.anchor_top = 0.5
    _panel.anchor_bottom = 0.5
    _panel.offset_left = -606.0
    _panel.offset_right = 606.0
    _panel.offset_top = -345.0
    _panel.offset_bottom = 345.0
    _panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _frame_st: StyleBoxTexture = EconomyUiKit.frame_style()
    _frame_st.content_margin_left = 24.0
    _frame_st.content_margin_right = 24.0
    _frame_st.content_margin_top = 18.0
    _frame_st.content_margin_bottom = 18.0
    _panel.add_theme_stylebox_override("panel", _frame_st)
    add_child(_panel)

    var _vbox: VBoxContainer = VBoxContainer.new()
    _vbox.clip_contents = true
    _vbox.add_theme_constant_override("separation", 6)
    _panel.add_child(_vbox)

    # 1. 顶栏：据点名 + 3 枚原生图标数值胶囊 + 原生关闭按钮
    var _top_row: HBoxContainer = HBoxContainer.new()
    _top_row.add_theme_constant_override("separation", 8)
    _vbox.add_child(_top_row)

    _title_label = _make_label("领地产业", 22, EconomyUiKit.COLOR_ACCENT)
    _title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    _title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _top_row.add_child(_title_label)

    var _p_labor: Dictionary = _make_stat_pill(ICON_LABOR, "0/0 队", EconomyUiKit.COLOR_TEXT)
    _labor_pill_lbl = _p_labor["label"]
    _top_row.add_child(_p_labor["pill"])

    var _p_upkeep: Dictionary = _make_stat_pill(ICON_MONEY, "-0/日", EconomyUiKit.COLOR_ACCENT)
    _upkeep_pill_lbl = _p_upkeep["label"]
    _top_row.add_child(_p_upkeep["pill"])

    var _p_happy: Dictionary = _make_stat_pill(ICON_ARROW_UP, "幸 +0.0", EconomyUiKit.COLOR_GOOD)
    _happy_arrow_icon = _p_happy["icon"]
    _happy_pill_lbl = _p_happy["label"]
    _top_row.add_child(_p_happy["pill"])

    var _close_btn: Button = _make_native_btn("关闭", Vector2(86, 44), 17)
    _close_btn.pressed.connect(_on_close_pressed)
    _top_row.add_child(_close_btn)

    # 2. 金色风口横幅（今日机会 + 剩余天数 + 一句话建议 + 一键追风 / 商队快售大按钮）
    _windfall_banner = PanelContainer.new()
    _windfall_banner.name = "WindfallBanner"
    _windfall_banner.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _windfall_banner.add_theme_stylebox_override("panel", _make_gold_banner_style(true))
    _vbox.add_child(_windfall_banner)

    var _wf_row: HBoxContainer = HBoxContainer.new()
    _wf_row.add_theme_constant_override("separation", 10)
    _windfall_banner.add_child(_wf_row)

    _wf_row.add_child(EconomyUiKit.make_icon(ICON_STAR, Vector2(24, 24)))

    var _wf_text_col: VBoxContainer = VBoxContainer.new()
    _wf_text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _wf_text_col.add_theme_constant_override("separation", 2)
    _wf_row.add_child(_wf_text_col)

    _windfall_title_lbl = _make_label("今日机会", 17, EconomyUiKit.COLOR_ACCENT)
    _wf_text_col.add_child(_windfall_title_lbl)

    _windfall_tip_lbl = _make_label("", 15, EconomyUiKit.COLOR_TEXT)
    _wf_text_col.add_child(_windfall_tip_lbl)

    _windfall_shift_btn = _make_native_btn("优先生产", Vector2(138, 46), 16)
    _windfall_shift_btn.pressed.connect(_on_windfall_shift_pressed)
    _wf_row.add_child(_windfall_shift_btn)

    _quick_sell_btn = _make_native_btn("商队快售", Vector2(190, 46), 16)
    _quick_sell_btn.pressed.connect(_on_quick_sell_pressed)
    _wf_row.add_child(_quick_sell_btn)

    # 3. 托管模式与每日费用
    var _mode_row: HBoxContainer = HBoxContainer.new()
    _mode_row.add_theme_constant_override("separation", 8)
    _vbox.add_child(_mode_row)

    for _mid in EconomyIndustryConstants.MODE_ORDER:
        var _mcfg: Dictionary = EconomyIndustryConstants.MODE_CONFIG[_mid]
        var _label := str(_mcfg["btn_label"])
        if int(_mcfg["daily_wage"]) > 0:
            _label += " %d/日" % int(_mcfg["daily_wage"])
        var _mbtn: Button = _make_native_btn(_label, Vector2(160, 42), 16)
        _mbtn.pressed.connect(_on_mode_pressed.bind(_mid))
        _mode_row.add_child(_mbtn)
        _mode_btns[_mid] = _mbtn

    _mode_hint_lbl = _make_label("", 15, EconomyUiKit.COLOR_DIM)
    _mode_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _mode_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _mode_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _mode_row.add_child(_mode_hint_lbl)

    # 3a. 手动精玩子栏：强度三档 + 快捷预设
    _manual_ctrl_row = HBoxContainer.new()
    _manual_ctrl_row.add_theme_constant_override("separation", 8)
    _vbox.add_child(_manual_ctrl_row)

    _manual_ctrl_row.add_child(_make_label("工作强度", 16))
    for _iid in EconomyIndustryConstants.INTENSITY_ORDER:
        var _btn: Button = _make_native_btn(str(INTENSITY_SHORT_LABEL[_iid]), Vector2(140, 42), 16)
        _btn.pressed.connect(_on_intensity_pressed.bind(_iid))
        _manual_ctrl_row.add_child(_btn)
        _intensity_btns[_iid] = _btn

    var _sp: Control = Control.new()
    _sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _manual_ctrl_row.add_child(_sp)

    _balanced_btn = _make_native_btn("均衡派工", Vector2(126, 44), 16)
    _balanced_btn.pressed.connect(_on_preset_pressed.bind(EconomyIndustryConstants.PRESET_BALANCED))
    _manual_ctrl_row.add_child(_balanced_btn)
    _plan_btn = _make_native_btn("比较派工方案", Vector2(172, 44), 17)
    _plan_btn.pressed.connect(_show_plans)
    _manual_ctrl_row.add_child(_plan_btn)

    # 3b. 委任管事子栏：3 选 1 方针按钮 + 管事履职进度
    _steward_policy_row = HBoxContainer.new()
    _steward_policy_row.add_theme_constant_override("separation", 8)
    _steward_policy_row.hide()
    _vbox.add_child(_steward_policy_row)

    for _pid in EconomyIndustryConstants.POLICY_ORDER:
        var _pcfg: Dictionary = EconomyIndustryConstants.POLICY_CONFIG[_pid]
        var _pbtn: Button = _make_native_btn(str(_pcfg["btn_label"]), Vector2(140, 42), 16)
        _pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _pbtn.pressed.connect(_on_policy_pressed.bind(_pid))
        _steward_policy_row.add_child(_pbtn)
        _policy_btns[_pid] = _pbtn

    _steward_days_lbl = _make_label("管事 0/20天", 13, EconomyUiKit.COLOR_ACCENT)
    _steward_days_lbl.custom_minimum_size = Vector2(110, 0)
    _steward_days_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _steward_policy_row.add_child(_steward_days_lbl)

    # 3c. 全权托管子栏：紧凑「托管运行中」绿色状态条 + 一键接管按钮
    _full_auto_bar = PanelContainer.new()
    _full_auto_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _full_auto_bar.add_theme_stylebox_override("panel", _make_green_frame_style(6.0))
    _full_auto_bar.hide()
    _vbox.add_child(_full_auto_bar)

    var _fa_hb: HBoxContainer = HBoxContainer.new()
    _fa_hb.add_theme_constant_override("separation", 10)
    _full_auto_bar.add_child(_fa_hb)

    _fa_hb.add_child(EconomyUiKit.make_icon(ICON_STAR, Vector2(18, 18)))
    _full_auto_status_lbl = _make_label("全权托管运行中", 14, EconomyUiKit.COLOR_TEXT)
    _full_auto_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _fa_hb.add_child(_full_auto_status_lbl)

    _override_btn = _make_native_btn("一键接管", Vector2(110, 40), 16)
    _override_btn.pressed.connect(_on_override_pressed)
    _fa_hb.add_child(_override_btn)

    # 4. 三条产业链原版石板卡（background_0005.png，风口产业自动切金色高亮边框 + 风口徽章）
    var _cards_box: VBoxContainer = VBoxContainer.new()
    _cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _cards_box.add_theme_constant_override("separation", 8)
    _vbox.add_child(_cards_box)

    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        _cards_box.add_child(_build_chain_card(_cid))

    # 5. 协同/预警紧凑提示条（正常石板底 / 预警原版红框）
    _warn_bar = PanelContainer.new()
    _warn_bar.custom_minimum_size = Vector2(0, 38)
    _warn_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _warn_bar.add_theme_stylebox_override("panel", EconomyUiKit.dark_frame_style())
    _vbox.add_child(_warn_bar)

    var _whb: HBoxContainer = HBoxContainer.new()
    _whb.add_theme_constant_override("separation", 8)
    _warn_bar.add_child(_whb)

    _warn_icon = EconomyUiKit.make_icon(ICON_STAR, Vector2(18, 18))
    _whb.add_child(_warn_icon)

    _warn_label = _make_label("", 16, EconomyUiKit.COLOR_TEXT)
    _warn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _warn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _whb.add_child(_warn_label)

    # 6. 底栏：原版米色羊皮纸仓储卡 + 实景货物图标条 + 两个原生大按钮
    var _foot_panel: PanelContainer = PanelContainer.new()
    _foot_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _paper_st: StyleBoxTexture = EconomyUiKit.paper_style()
    _paper_st.content_margin_left = 16.0
    _paper_st.content_margin_right = 16.0
    _paper_st.content_margin_top = 6.0
    _paper_st.content_margin_bottom = 6.0
    _foot_panel.add_theme_stylebox_override("panel", _paper_st)
    _vbox.add_child(_foot_panel)

    var _foot_row: HBoxContainer = HBoxContainer.new()
    _foot_row.add_theme_constant_override("separation", 10)
    _foot_panel.add_child(_foot_row)

    var _foot_left: VBoxContainer = VBoxContainer.new()
    _foot_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _foot_left.add_theme_constant_override("separation", 3)
    _foot_row.add_child(_foot_left)

    var _wh_row: HBoxContainer = HBoxContainer.new()
    _wh_row.add_theme_constant_override("separation", 6)
    _foot_left.add_child(_wh_row)

    _wh_row.add_child(EconomyUiKit.make_icon(ICON_BUILD, Vector2(18, 18)))
    _wh_label = _make_label("", 15, Color(0.24, 0.16, 0.12, 1.0))
    _wh_label.remove_theme_color_override("font_shadow_color")
    _wh_row.add_child(_wh_label)
    _summary_label = _make_label("", 14, Color(0.24, 0.16, 0.12))
    _summary_label.remove_theme_color_override("font_shadow_color")
    _summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _wh_row.add_child(_summary_label)

    _yard_icons_row = HBoxContainer.new()
    _yard_icons_row.add_theme_constant_override("separation", 10)
    _foot_left.add_child(_yard_icons_row)

    _to_wh_btn = _make_native_btn("转入仓库", Vector2(110, 46), 16)
    _to_wh_btn.pressed.connect(_on_transfer_wh_pressed)
    _foot_row.add_child(_to_wh_btn)

    _collect_btn = _make_native_btn("装入背包", Vector2(130, 46), 16)
    _collect_btn.pressed.connect(_on_collect_pressed)
    _foot_row.add_child(_collect_btn)

    # 顶层飘字反馈层（非容器，防止重排）
    _fx_layer = Control.new()
    _fx_layer.name = "IndustryFxLayer"
    _fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_fx_layer)


func _build_chain_card(_cid: String) -> Control:
    var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
    var _card: PanelContainer = PanelContainer.new()
    _card.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _card.add_theme_stylebox_override("panel", _make_card_style(false))

    var _hbox: HBoxContainer = HBoxContainer.new()
    _hbox.add_theme_constant_override("separation", 12)
    _card.add_child(_hbox)

    # 左侧：原版深框商品像素图标（点击劳力时弹跳反馈）
    var _icon_box: PanelContainer = PanelContainer.new()
    _icon_box.custom_minimum_size = Vector2(64, 64)
    _icon_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _ist: StyleBoxTexture = EconomyUiKit.dark_frame_style()
    _ist.set_content_margin_all(6.0)
    _icon_box.add_theme_stylebox_override("panel", _ist)
    _hbox.add_child(_icon_box)

    var _icon: TextureRect = EconomyUiKit.make_icon(load(str(_cfg["icon_path"])), Vector2(44, 44))
    _icon_box.add_child(_icon)

    # 中间：极简标题 + 风口/地利/协同徽标 + 醒目日产数字 + 蓄产进度条
    var _mid: VBoxContainer = VBoxContainer.new()
    _mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _mid.alignment = BoxContainer.ALIGNMENT_CENTER
    _mid.add_theme_constant_override("separation", 5)
    _hbox.add_child(_mid)

    var _top_line: HBoxContainer = HBoxContainer.new()
    _top_line.add_theme_constant_override("separation", 8)
    _mid.add_child(_top_line)

    var _name_lbl: Label = _make_label(str(CHAIN_SHORT_NAME[_cid]), 20, EconomyUiKit.COLOR_ACCENT)
    _top_line.add_child(_name_lbl)

    var _wf_badge: Label = _make_label("", 14, Color(1.0, 0.90, 0.36, 1.0))
    _wf_badge.hide()
    _top_line.add_child(_wf_badge)

    var _aff_badge: Label = _make_label("", 13, EconomyUiKit.COLOR_GOOD)
    _top_line.add_child(_aff_badge)

    var _syn_badge: Label = _make_label("", 13, EconomyUiKit.COLOR_ACCENT)
    _top_line.add_child(_syn_badge)

    var _sp_mid: Control = Control.new()
    _sp_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _top_line.add_child(_sp_mid)

    var _rate_lbl: Label = _make_label("+0.00/日", 18, EconomyUiKit.COLOR_TEXT)
    _top_line.add_child(_rate_lbl)

    var _by_lbl: Label = _make_label("", 15, EconomyUiKit.COLOR_DIM)
    _top_line.add_child(_by_lbl)

    # 像素蓄产槽（带深色边框与百分比标）
    var _prog_row: HBoxContainer = HBoxContainer.new()
    _prog_row.add_theme_constant_override("separation", 8)
    _mid.add_child(_prog_row)

    var _bar_dict: Dictionary = EconomyPixelUiHelper.make_beveled_bar(0.0, EconomyUiKit.COLOR_GOOD, 16.0)
    _prog_row.add_child(_bar_dict["wrap"])
    var _prog_fill: ColorRect = _bar_dict["fill"]

    var _pct_lbl: Label = _make_label("0%", 13, EconomyUiKit.COLOR_DIM)
    _pct_lbl.custom_minimum_size = Vector2(40, 0)
    _pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _prog_row.add_child(_pct_lbl)

    # 右侧：原版米色按钮 [-] [X队] [+] + 像素小人阵列（点一下亮一个小人并弹跳）
    var _right: VBoxContainer = VBoxContainer.new()
    _right.custom_minimum_size = Vector2(226, 0)
    _right.alignment = BoxContainer.ALIGNMENT_CENTER
    _right.add_theme_constant_override("separation", 5)
    _hbox.add_child(_right)

    var _step_row: HBoxContainer = HBoxContainer.new()
    _step_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _step_row.add_theme_constant_override("separation", 8)
    _right.add_child(_step_row)

    var _minus_btn: Button = _make_native_btn("-", Vector2(62, 48), 18)
    _minus_btn.pressed.connect(_on_labor_delta.bind(_cid, -1))
    _step_row.add_child(_minus_btn)

    var _teams_lbl: Label = _make_label("0 队", 19, EconomyUiKit.COLOR_ACCENT)
    _teams_lbl.custom_minimum_size = Vector2(64, 0)
    _teams_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _step_row.add_child(_teams_lbl)

    var _plus_btn: Button = _make_native_btn("+", Vector2(62, 48), 18)
    _plus_btn.pressed.connect(_on_labor_delta.bind(_cid, 1))
    _step_row.add_child(_plus_btn)

    var _workers_row: HBoxContainer = HBoxContainer.new()
    _workers_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _workers_row.add_theme_constant_override("separation", 2)
    _right.add_child(_workers_row)

    var _worker_icons: Array = []
    for _i in range(EconomyIndustryConstants.MAX_LABOR_TEAMS):
        var _wi: TextureRect = EconomyUiKit.make_icon(ICON_LABOR, Vector2(15, 15))
        _workers_row.add_child(_wi)
        _worker_icons.append(_wi)

    _chain_widgets[_cid] = {
        "card": _card,
        "icon_box": _icon_box,
        "teams_lbl": _teams_lbl,
        "rate_lbl": _rate_lbl,
        "by_lbl": _by_lbl,
        "wf_badge": _wf_badge,
        "aff_badge": _aff_badge,
        "syn_badge": _syn_badge,
        "prog_fill": _prog_fill,
        "pct_lbl": _pct_lbl,
        "worker_icons": _worker_icons,
        "minus_btn": _minus_btn,
        "plus_btn": _plus_btn,
    }
    return _card


func _refresh_ui(_animate: bool = true) -> void:
    if location_code == "":
        return
    var _city: Dictionary = WSLocationData.get_city_data(location_code)
    var _city_name: String = str(CommonUtils.get_value(_city, "name", location_code))
    var _p: Dictionary = EconomyIndustryUtils.get_daily_preview(location_code)
    var _state: Dictionary = EconomyIndustryUtils.get_fief_state(location_code)
    var _wf: Dictionary = _p["windfall"]
    var _del: Dictionary = _p["delegation"]
    var _sellable: Dictionary = _p["sellable"]

    _title_label.text = "%s · 产业" % _city_name
    _labor_pill_lbl.text = "已派 %d/%d 队   空闲 %d" % [int(_p["used_labor"]), int(_p["total_labor"]), int(_p["idle_labor"])]
    var _total_daily_cost: int = int(_p["daily_upkeep"]) + int(_p["delegation_wage"])
    _upkeep_pill_lbl.text = "日支出 %d" % _total_daily_cost

    var _h_delta: float = float(_p["happiness_delta"])
    var _h_sign: String = "+" if _h_delta >= 0.0 else ""
    _happy_pill_lbl.text = "民心 %s%.1f/日" % [_h_sign, _h_delta]
    if _h_delta < -0.05:
        _happy_pill_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
        _happy_arrow_icon.texture = ICON_ARROW_DOWN
    elif _h_delta > 0.05:
        _happy_pill_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
        _happy_arrow_icon.texture = ICON_ARROW_UP
    else:
        _happy_pill_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
        _happy_arrow_icon.texture = ICON_STAR

    # 金色风口横幅刷新
    var _wf_active: bool = bool(_wf["active"])
    var _has_prod_wf: bool = _wf_active and str(_wf["chain_id"]) != ""
    var _is_caravan_rush: bool = _wf_active and str(_wf["id"]) == EconomyIndustryConstants.WINDFALL_CARAVAN_RUSH
    _windfall_banner.add_theme_stylebox_override("panel", _make_gold_banner_style(_wf_active))
    if _wf_active:
        _windfall_title_lbl.text = "%s  ·  %s  ·  还剩 %d 天" % [str(_wf["name"]), str(_wf["badge"]), int(_wf["days_left"])]
        _windfall_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36, 1.0))
    else:
        _windfall_title_lbl.text = "正常生产  ·  约 %d 天后有新机会" % maxi(1, int(_wf["days_until_next"]))
        _windfall_title_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _windfall_tip_lbl.text = str(_wf["short_tip"]) if _wf_active else "先点「均衡派工」，再用 + 和 - 调人。每天结算，进度满一格就收一件。"
    _windfall_shift_btn.visible = _has_prod_wf and _del["mode"] == EconomyIndustryConstants.MODE_MANUAL
    if _has_prod_wf:
        _windfall_shift_btn.text = "优先" + str(CHAIN_SHORT_NAME[_wf["chain_id"]])
    if not _wf_active and _del["mode"] != EconomyIndustryConstants.MODE_MANUAL:
        _windfall_tip_lbl.text = "每天结算工资与维护费。想亲自调人，点「自己派工」。"

    _windfall_shift_btn.disabled = not _has_prod_wf or _del["mode"] != EconomyIndustryConstants.MODE_MANUAL
    _windfall_shift_btn.modulate = Color(1.18, 1.06, 0.74, 1.0) if _has_prod_wf else Color(0.76, 0.74, 0.72, 1.0)

    var _sell_cnt: int = int(_sellable["total_count"])
    var _sell_val: int = int(_sellable["est_value"])
    if _sell_cnt > 0:
        _quick_sell_btn.text = "卖货 %d件  共%d德里" % [_sell_cnt, _sell_val]
    else:
        _quick_sell_btn.text = "暂无可卖的货"
    _quick_sell_btn.disabled = (_sell_cnt <= 0)
    if _sell_cnt > 0 and _is_caravan_rush:
        _quick_sell_btn.modulate = Color(1.22, 1.08, 0.68, 1.0)
    elif _sell_cnt > 0:
        _quick_sell_btn.modulate = Color(1.12, 1.04, 0.84, 1.0)
    else:
        _quick_sell_btn.modulate = Color(0.78, 0.76, 0.74, 1.0)

    # 三段式托管条刷新
    var _cur_mode: String = str(_del["mode"])
    var _st_unlock: Dictionary = _del["steward_unlock"]
    var _fa_unlock: Dictionary = _del["full_auto_unlock"]
    var _is_paused: bool = bool(_del["paused"])

    for _mid in EconomyIndustryConstants.MODE_ORDER:
        var _mbtn: Button = _mode_btns[_mid]
        var _locked: bool = false
        if _mid == EconomyIndustryConstants.MODE_STEWARD:
            _locked = not bool(_st_unlock["unlocked"])
        elif _mid == EconomyIndustryConstants.MODE_FULL_AUTO:
            _locked = not bool(_fa_unlock["unlocked"])
        var _config: Dictionary = EconomyIndustryConstants.MODE_CONFIG[_mid]
        _mbtn.text = ("● " if _mid == _cur_mode else ("锁 " if _locked else "")) + str(_config.btn_label)
        if _config.daily_wage > 0:
            _mbtn.text += " %d/日" % _config.daily_wage
        if _mid == _cur_mode:
            _mbtn.modulate = Color(1.18, 1.06, 0.74, 1.0) if not _is_paused else Color(1.15, 0.78, 0.72, 1.0)
        elif _locked:
            _mbtn.modulate = Color(0.62, 0.60, 0.58, 0.92)
        else:
            _mbtn.modulate = Color(0.84, 0.82, 0.80, 1.0)

    var _sell_pct_auto := roundi(EconomyIndustryConstants.STEWARD_OVERFLOW_SELL_RATIO * 100.0)
    var _fee_pct := roundi(float(_del["commission_rate"]) * 100.0)
    if _is_paused and str(_del["paused_reason"]) != "":
        _mode_hint_lbl.text = str(_del["paused_reason"])
        _mode_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
    elif _cur_mode != EconomyIndustryConstants.MODE_MANUAL:
        _mode_hint_lbl.text = "仓库放不下时按原价的%d%%卖出，另扣货款的%d%%" % [_sell_pct_auto, _fee_pct]
        if _cur_mode == EconomyIndustryConstants.MODE_STEWARD and _del.policy == EconomyIndustryConstants.POLICY_STOCKPILE:
            _mode_hint_lbl.text += "（粮食保留）"
        _mode_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    elif not bool(_st_unlock["unlocked"]):
        _mode_hint_lbl.text = "管事解锁：%s" % str(_st_unlock["reason_text"])
        _mode_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
    elif not bool(_fa_unlock["unlocked"]):
        _mode_hint_lbl.text = "全权托管：%s" % str(_fa_unlock["reason_text"])
        _mode_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
    else:
        _mode_hint_lbl.text = "可随时请管事或自己接手"
        _mode_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)

    # 根据当前模式切换子控制栏
    _manual_ctrl_row.visible = (_cur_mode == EconomyIndustryConstants.MODE_MANUAL)
    _steward_policy_row.visible = (_cur_mode == EconomyIndustryConstants.MODE_STEWARD)
    _full_auto_bar.visible = (_cur_mode == EconomyIndustryConstants.MODE_FULL_AUTO)

    # 手动模式：强度按钮高亮
    var _cur_int: String = str(_p["intensity"])
    for _iid in EconomyIndustryConstants.INTENSITY_ORDER:
        var _btn: Button = _intensity_btns[_iid]
        _btn.text = ("● " if _iid == _cur_int else "") + str(INTENSITY_SHORT_LABEL[_iid])
        if _iid == _cur_int:
            _btn.modulate = Color(1.14, 1.03, 0.78, 1.0)
        else:
            _btn.modulate = Color(0.76, 0.74, 0.72, 1.0)

    # 委任管事模式：3 选 1 方针高亮 + 履职天数
    var _cur_policy: String = str(_del["policy"])
    for _pid in EconomyIndustryConstants.POLICY_ORDER:
        var _pbtn: Button = _policy_btns[_pid]
        if _pid == _cur_policy:
            _pbtn.modulate = Color(1.16, 1.04, 0.76, 1.0)
        else:
            _pbtn.modulate = Color(0.78, 0.76, 0.74, 1.0)
    _steward_days_lbl.text = "管事 %d/%d天" % [int(_del["steward_days"]), EconomyIndustryConstants.FULL_AUTO_UNLOCK_STEWARD_DAYS]

    # 全权托管模式：运行状态条
    if _cur_mode == EconomyIndustryConstants.MODE_FULL_AUTO:
        var _note_txt: String = str(_del["last_auto_note"])
        if _is_paused:
            _full_auto_status_lbl.text = "托管暂停：%s" % str(_del["paused_reason"])
            _full_auto_bar.add_theme_stylebox_override("panel", EconomyPixelUiHelper.red_frame_style(6.0))
        else:
            _full_auto_status_lbl.text = "全权托管运行中（%d/日）%s" % [
                int(_del["daily_wage"]),
                (" · " + _note_txt) if _note_txt != "" else "",
            ]
            _full_auto_bar.add_theme_stylebox_override("panel", _make_green_frame_style(6.0))

    # 三链卡片刷新
    var _chains: Dictionary = _p["chains"]
    var _total_labor: int = int(_p["total_labor"])
    var _free_labor: int = int(_p["idle_labor"])
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
        var _ci: Dictionary = _chains[_cid]
        var _w: Dictionary = _chain_widgets[_cid]
        var _teams: int = int(_ci["teams"])
        var _rate: float = float(_ci["daily_rate"])
        var _accum: float = clampf(float(_ci["accum"]), 0.0, 1.0)
        var _aff: Dictionary = _ci["affinity"]
        var _wf_hit: bool = bool(_ci["windfall_active"])

        # 风口对应的产业卡片边框切换为金色高亮 + 显示风口徽章
        (_w["card"] as PanelContainer).add_theme_stylebox_override("panel", _make_card_style(_wf_hit))
        var _wf_badge: Label = _w["wf_badge"]
        if _wf_hit:
            _wf_badge.text = "[%s]" % str(_ci["windfall_badge"])
            _wf_badge.show()
        else:
            _wf_badge.hide()

        (_w["teams_lbl"] as Label).text = "%d 队" % _teams
        (_w["minus_btn"] as Button).disabled = (_teams <= 0 or _cur_mode != EconomyIndustryConstants.MODE_MANUAL)
        (_w["plus_btn"] as Button).disabled = (_free_labor <= 0 or _cur_mode != EconomyIndustryConstants.MODE_MANUAL)

        var _aff_badge: Label = _w["aff_badge"]
        if bool(_aff["has_affinity"]):
            _aff_badge.text = "[★%s]" % str(_aff["label"])
            _aff_badge.show()
        else:
            _aff_badge.hide()

        var _syn_badge: Label = _w["syn_badge"]
        var _syn_mult: float = float(_ci["synergy_mult"])
        if _cid == EconomyIndustryConstants.CHAIN_MINE and bool(_p["pit_prop_bonus"]):
            _syn_badge.text = "[木材充足 +20%]"
            _syn_badge.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
            _syn_badge.show()
        elif _syn_mult < 0.99:
            _syn_badge.text = "[效率%d%%]" % int(round(_syn_mult * 100.0))
            _syn_badge.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
            _syn_badge.show()
        else:
            _syn_badge.hide()

        var _rate_lbl: Label = _w["rate_lbl"]
        _rate_lbl.text = "%s +%.2f/日" % [str(_cfg["primary_name"]), _rate]
        if _teams <= 0:
            _rate_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
        elif _wf_hit:
            _rate_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36, 1.0))
        elif _syn_mult < 0.99:
            _rate_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
        elif _syn_mult > 1.01:
            _rate_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
        else:
            _rate_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)

        var _by_lbl: Label = _w["by_lbl"]
        if bool(_ci["byproduct_active"]):
            _by_lbl.text = "再产%d件得%s" % [_ci.until_bonus, _cfg.byproduct_name]
            _by_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
        else:
            _by_lbl.text = "%d队可得%s" % [int(_cfg["byproduct_min_teams"]), str(_cfg["byproduct_name"])]
            _by_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)

        # 蓄产槽平滑过渡
        var _fill: ColorRect = _w["prog_fill"]
        if _animate:
            var _tw: Tween = create_tween()
            _tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
            _tw.tween_property(_fill, "anchor_right", _accum, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        else:
            _fill.anchor_right = _accum
        (_w["pct_lbl"] as Label).text = "下件 %d%%" % int(floor(_accum * 100.0))

        if _teams <= 0:
            _fill.color = Color(0.36, 0.34, 0.30, 1.0)
        elif _wf_hit:
            _fill.color = EconomyUiKit.COLOR_ACCENT
        elif _syn_mult < 0.99:
            _fill.color = EconomyUiKit.COLOR_BAD
        elif _syn_mult > 1.01:
            _fill.color = EconomyUiKit.COLOR_ACCENT
        else:
            _fill.color = EconomyUiKit.COLOR_GOOD

        # 像素小人阵列
        var _wicons: Array = _w["worker_icons"]
        for _i in range(_wicons.size()):
            var _wi: TextureRect = _wicons[_i]
            _wi.visible = (_i < _total_labor)
            if _i < _teams:
                _wi.modulate = Color(1.0, 0.92, 0.56, 1.0)
            else:
                _wi.modulate = Color(0.28, 0.26, 0.24, 0.65)

    # 协同/预警紧凑提示条
    var _notes: Array = []
    var _has_warn: bool = false
    if _is_paused:
        _notes.append(str(_del["paused_reason"]))
        _has_warn = true
    if _p["unpaid_upkeep"]:
        _notes.append("维护费不足，产量降至60%")
        _has_warn = true
    if bool(_p["food_shortage"]):
        _notes.append("缺粮，伐木和采矿少25%%，民心-1.5。种田至少要%d队" % int(_p["req_farm"]))
        _has_warn = true
    if bool(_p["pit_prop_bonus"]):
        _notes.append("木材充足，采矿+20%")
    elif bool(_p["pit_prop_shortage"]):
        _notes.append("缺木材，采矿少20%。调一队去伐木")
        _has_warn = true
    if bool(_p["storage_full"]) and (_cur_mode == EconomyIndustryConstants.MODE_MANUAL or _is_paused):
        _has_warn = true
    if _p["hold_food"]:
        _notes.append("粮仓与堆场已满，农队暂停")
        _has_warn = true
    if not _state.get("pending_output", {}).is_empty():
        _notes.append("余货待入库")
        _has_warn = true
    if _notes.size() == 0:
        if _cur_mode == EconomyIndustryConstants.MODE_STEWARD:
            _notes.append("管事「%s」运转中" % str(_del["policy_name"]))
        elif _cur_mode == EconomyIndustryConstants.MODE_FULL_AUTO:
            _notes.append("民心低于420会休养，高于650且遇到增产机会会赶工")
        else:
            _notes.append("点「比较派工方案」选目标，也可以用 + 和 - 自己派工")

    if not _has_warn and float(_p["scale"]) < 1.0:
        _notes.append("人手越多，每队效率越低。当前 %.1f%%" % (float(_p["scale"]) * 100.0))
    if _p.storage_full and (_cur_mode == EconomyIndustryConstants.MODE_MANUAL or _is_paused):
        _notes = ["仓满停工，先卖货或把堆场的货装入背包。腾出的位置优先存放上次的余货。"]
    if _cur_mode == EconomyIndustryConstants.MODE_MANUAL and not _has_warn:
        if _free_labor == 0:
            _notes.push_front("没有空闲队，先点 - 再点 + 调人")
        if _cur_int == EconomyIndustryConstants.INTENSITY_PUSH:
            _notes.push_front("赶工增产35%，每天多耗民心")
        elif _cur_int == EconomyIndustryConstants.INTENSITY_REST:
            _notes.push_front("慢工少产20%，免维护费并恢复民心")
    _warn_label.text = "   ·   ".join(_notes)
    _warn_icon.texture = ICON_WARN if _has_warn else ICON_STAR
    if _has_warn:
        _warn_bar.add_theme_stylebox_override("panel", EconomyPixelUiHelper.red_frame_style(8.0))
    else:
        _warn_bar.add_theme_stylebox_override("panel", EconomyUiKit.dark_frame_style())

    # 底栏仓储 + 实景货物图标列表
    var _wh: Dictionary = _p["warehouse"]
    var _yard_used: int = int(_p["yard_used"])
    var _last_sum: String = str(_state.get("last_summary", ""))
    if bool(_wh["has_warehouse"]):
        _wh_label.text = "仓库 %d/%d（自存货不卖）" % [int(_wh["used"]), int(_wh["limit"])]
    else:
        _wh_label.text = "露天堆场 %d/%d（建仓库后自动入库）" % [_yard_used, int(_p["yard_cap"])]
    _summary_label.text = _last_sum

    for _ch in _yard_icons_row.get_children():
        _ch.hide()
        _ch.queue_free()

    var _yard: Dictionary = _state.get("yard", {})
    var _shown_any: bool = false
    for _uid in _yard.keys():
        var _cnt: int = int(_yard[_uid])
        if _cnt <= 0:
            continue
        _shown_any = true
        var _chip: HBoxContainer = HBoxContainer.new()
        _chip.add_theme_constant_override("separation", 4)
        var _gjson: Dictionary = GoodsUtils.get_json_by_uid(str(_uid))
        var _cpath: String = str(_gjson.get("cover_path", ""))
        if _cpath != "" and ResourceLoader.exists(_cpath):
            _chip.add_child(EconomyUiKit.make_icon(load(_cpath), Vector2(22, 22)))
        var _clbl: Label = _make_label("×%d" % _cnt, 15, Color(0.24, 0.16, 0.12, 1.0))
        _clbl.remove_theme_color_override("font_shadow_color")
        _chip.add_child(_clbl)
        _yard_icons_row.add_child(_chip)
    if not _shown_any:
        var _empty_lbl: Label = _make_label("堆场暂无待收货物", 13, Color(0.46, 0.36, 0.28, 1.0))
        _empty_lbl.remove_theme_color_override("font_shadow_color")
        _yard_icons_row.add_child(_empty_lbl)

    _collect_btn.text = "装入背包(%d)" % _yard_used if _yard_used > 0 else "装入背包"
    _collect_btn.disabled = (_yard_used <= 0)
    _collect_btn.modulate = Color(1.14, 1.04, 0.78, 1.0) if _yard_used > 0 else Color(0.84, 0.82, 0.80, 1.0)
    _to_wh_btn.disabled = (_yard_used <= 0 or not bool(_wh["has_warehouse"]) or int(_wh["free"]) <= 0)
    _last_preview = _p


# ------------------------------------------------------------------ 交互回调（全带弹性按压 + 飘字 + 原版音效）

func _on_windfall_shift_pressed() -> void:
    var _res: Dictionary = EconomyIndustryUtils.apply_windfall_shift(location_code)
    if bool(_res.get("ok", false)):
        _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
        _refresh_ui(true)
        _punch_control(_windfall_shift_btn, 1.18, 0.18)
        _pop_float(_windfall_shift_btn, str(_res.get("message", "已优先安排人手")), 1, Vector2(0, -22))
        var _tcid: String = str(_res.get("target_chain", ""))
        if _chain_widgets.has(_tcid):
            _flash_control(_chain_widgets[_tcid]["card"], Color(1.26, 1.18, 0.82, 1.0))
            _punch_control(_chain_widgets[_tcid]["teams_lbl"], 1.28, 0.20)
    else:
        _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0001)
        _pop_float(_windfall_shift_btn, str(_res.get("message", "当前无需追风")), 0, Vector2(0, -20))


func _on_quick_sell_pressed() -> void:
    var quote := EconomyIndustryUtils.get_sellable_industry_summary(location_code)
    if quote.total_count <= 0:
        _refresh_ui(false)
        return
    var box := _open_dialog("把哪些货卖给商队？", "按原价的%d%%收购仓库和堆场的产物。自己存入且有记录的货物会留下。" % roundi(quote.ratio * 100))
    var supplies := 0
    var materials := 0
    var material_value := 0
    for uid in EconomyIndustryUtils.get_industry_goods_uids():
        var count := int(quote.counts.get(uid, 0))
        if count < 1:
            continue
        var price := int(quote["values"][uid])
        if uid.begins_with("food_"):
            supplies += count
        else:
            materials += count
            material_value += price
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 18)
        box.add_child(row)
        var goods := GoodsUtils.get_json_by_uid(uid)
        row.add_child(EconomyUiKit.make_icon(load(goods.cover_path), Vector2(42, 42)))
        var item := _make_label("%s   × %d" % [goods.name, count], 19)
        item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(item)
        row.add_child(_make_label("+%d 德里" % price, 19, EconomyUiKit.COLOR_ACCENT))
        var sell := _make_native_btn("只卖这种", Vector2(152, 50), 17)
        sell.name = "Sell_" + uid
        sell.pressed.connect(_sell_confirmed.bind(quote, uid, false))
        row.add_child(sell)
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 20)
    box.add_child(actions)
    if supplies > 0 and materials > 0:
        var keep := _make_native_btn("留下粮食，卖其余货  +%d" % material_value, Vector2(340, 56), 18)
        keep.name = "KeepFood"
        keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        keep.pressed.connect(_sell_confirmed.bind(quote, "", true))
        actions.add_child(keep)
    if quote["values"].size() > 1:
        var all := _make_native_btn("全卖 %d 件  +%d" % [quote.total_count, quote.est_value], Vector2(310, 56), 18)
        all.name = "SellAll"
        all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        all.pressed.connect(_sell_confirmed.bind(quote, "", false))
        actions.add_child(all)


func _dismiss_dialog() -> void:
    if is_instance_valid(_dialog):
        _dialog.hide()
        _dialog.queue_free()
    _dialog = null


func _open_dialog(title: String, hint: String) -> VBoxContainer:
    _dismiss_dialog()
    _dialog = ColorRect.new()
    _dialog.color = Color(0.02, 0.02, 0.02, 0.81)
    _dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dialog.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_dialog)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dialog.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size.x = 960
    panel.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    panel.add_child(box)
    var top := HBoxContainer.new()
    box.add_child(top)
    var heading := _make_label(title, 23, EconomyUiKit.COLOR_ACCENT)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(heading)
    var cancel := _make_native_btn("返回", Vector2(112, 48), 17)
    cancel.name = "Cancel"
    cancel.pressed.connect(_dismiss_dialog)
    top.add_child(cancel)
    var tip := _make_label(hint, 17)
    tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(tip)
    return box


func _show_plans() -> void:
    if not _manual_ctrl_row.visible:
        return
    var box := _open_dialog("今天想让领地做什么？", "每行按今天的条件估算。先看人手、日产和花费，点「采用」才会改变派工。")
    var grid := GridContainer.new()
    grid.columns = 8
    grid.add_theme_constant_override("h_separation", 18)
    grid.add_theme_constant_override("v_separation", 13)
    box.add_child(grid)
    for title in ["目标", "种田 / 伐木 / 采矿", "面包", "木材", "铁矿", "日支出", "民心/日", ""]:
        var label := _make_label(title, 16, EconomyUiKit.COLOR_ACCENT)
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        grid.add_child(label)
    var choices := [
        ["", "当前派工"],
        [EconomyIndustryConstants.PRESET_BALANCED, "均衡生产"],
        [EconomyIndustryConstants.PRESET_FOOD, "全力备粮"],
        [EconomyIndustryConstants.PRESET_MINE_FOCUS, "优先采矿"],
        [EconomyIndustryConstants.PRESET_REST_RECOVER, "恢复民心"],
    ]
    var any_unpaid := false
    for choice in choices:
        var key: String = choice[0]
        var plan := EconomyIndustryUtils.get_daily_preview(location_code) if key == "" else EconomyIndustryUtils.preview_preset(location_code, key)
        if plan.is_empty():
            continue
        var tint := EconomyUiKit.COLOR_ACCENT if key == "" else EconomyUiKit.COLOR_TEXT
        grid.add_child(_make_label(choice[1], 18, tint))
        var chains: Dictionary = plan.chains
        grid.add_child(_make_label("  %d    /    %d    /    %d" % [chains.farm.teams, chains.wood.teams, chains.mine.teams], 18, tint))
        for cid in EconomyIndustryConstants.CHAIN_ORDER:
            grid.add_child(_make_label("%.2f" % chains[cid].daily_rate, 18, tint))
        if plan.unpaid_upkeep:
            any_unpaid = true
            grid.add_child(_make_label("钱不足", 17, EconomyUiKit.COLOR_BAD))
        else:
            grid.add_child(_make_label(str(plan.daily_upkeep), 18, tint))
        grid.add_child(_make_label("%+.1f" % plan.happiness_delta, 18, EconomyUiKit.COLOR_BAD if plan.happiness_delta < 0 else tint))
        if key == "":
            grid.add_child(_make_label("使用中", 16, EconomyUiKit.COLOR_GOOD))
        else:
            var apply := _make_native_btn("采用", Vector2(112, 48), 17)
            apply.name = "Plan_" + key
            apply.pressed.connect(_on_preset_pressed.bind(key))
            grid.add_child(apply)
    var note := "均衡生产留一队休息。恢复民心只派少量人种田，用慢工免维护费。其余方案用正常速度。"
    if _last_preview.storage_full:
        note = "库房和堆场都满了。先卖货或收货，再开工。"
    elif any_unpaid:
        note = "标有「钱不足」的方案付不起维护费，表里已按六成产量计算。选「恢复民心」可以免维护费。"
    var footer := _make_label(note, 16, EconomyUiKit.COLOR_ACCENT)
    footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(footer)


func _sell_confirmed(quote: Dictionary, uid: String, keep_food: bool) -> void:
    if not is_instance_valid(_dialog):
        return
    _dismiss_dialog()
    if not EconomyIndustryUtils.is_player_fief(location_code):
        return
    if EconomyIndustryUtils.get_sellable_industry_summary(location_code) != quote:
        _refresh_ui(false)
        _pop_float(_quick_sell_btn, "库存或价格已变，请重新选择", 0)
        return
    var _res := EconomyIndustryUtils.quick_sell_all_industry_goods(location_code, -1.0, 0.0, true) if keep_food else EconomyIndustryUtils.quick_sell_warehouse_goods(location_code, uid)
    if bool(_res.get("ok", false)):
        _play_sfx(SoundConstants.SFX_NAME.COIN_0001)
        _refresh_ui(true)
        _punch_control(_quick_sell_btn, 1.05, 0.18)
        _flash_control(_windfall_banner, Color(1.24, 1.18, 0.88, 1.0))
        _pop_float(_quick_sell_btn, "快售 %d 件 +%d 德里!" % [int(_res["sold"]), int(_res["net"])], 1, Vector2(0, -24))
    else:
        _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0001)
        _pop_float(_quick_sell_btn, "暂无可售产业货物", 0, Vector2(0, -20))


func _on_mode_pressed(_mode_id: String) -> void:
    var _btn: Button = _mode_btns.get(_mode_id, null)
    var _res: Dictionary = EconomyIndustryUtils.set_delegation_mode(location_code, _mode_id)
    if bool(_res.get("ok", false)):
        _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
        _refresh_ui(true)
        _punch_control(_btn, 1.05, 0.16)
        _pop_float(_btn, str(_res.get("message", "已切换模式")), 1, Vector2(0, -20))
        for _cid in EconomyIndustryConstants.CHAIN_ORDER:
            _punch_control(_chain_widgets[_cid]["teams_lbl"], 1.18, 0.16)
    else:
        _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0001)
        _mode_hint_lbl.text = str(_res.get("message", "尚未解锁"))
        _mode_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)


func _on_policy_pressed(_policy_id: String) -> void:
    var _btn: Button = _policy_btns.get(_policy_id, null)
    var _res: Dictionary = EconomyIndustryUtils.set_steward_policy(location_code, _policy_id)
    if bool(_res.get("ok", false)):
        _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
        _refresh_ui(true)
        _punch_control(_btn, 1.05, 0.16)
        _pop_float(_btn, str(_res.get("message", "已切换方针")), 1, Vector2(0, -20))
        for _cid in EconomyIndustryConstants.CHAIN_ORDER:
            _flash_control(_chain_widgets[_cid]["card"], Color(1.14, 1.12, 0.96, 1.0))


func _on_override_pressed() -> void:
    var _res: Dictionary = EconomyIndustryUtils.override_to_manual(location_code)
    if bool(_res.get("ok", false)):
        _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
        _refresh_ui(true)
        _punch_control(_mode_btns[EconomyIndustryConstants.MODE_MANUAL], 1.18, 0.18)
        _pop_float(_mode_btns[EconomyIndustryConstants.MODE_MANUAL], "已改为自己派工", 1, Vector2(0, -22))


func _on_labor_delta(_cid: String, _delta: int) -> void:
    var _prev_pit: bool = bool(_last_preview.get("pit_prop_bonus", false))
    var _prev_food: bool = bool(_last_preview.get("food_shortage", false))
    if not EconomyIndustryUtils.adjust_labor(location_code, _cid, _delta):
        return
    _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0001)
    _refresh_ui(true)

    var _w: Dictionary = _chain_widgets[_cid]
    var _anchor: Button = _w["plus_btn"] if _delta > 0 else _w["minus_btn"]
    _punch_control(_anchor, 1.16, 0.14)
    _punch_control(_w["icon_box"], 1.15, 0.18)
    _punch_control(_w["teams_lbl"], 1.24, 0.18)
    _flash_control(_w["rate_lbl"], Color(1.3, 1.3, 1.1))
    _flash_control(_w["card"], Color(1.16, 1.12, 0.96, 1.0) if _delta > 0 else Color(1.08, 0.92, 0.90, 1.0))
    _pop_float(_anchor, "+1 队" if _delta > 0 else "-1 队", 1 if _delta > 0 else -1)

    # 新点亮的像素小人弹跳
    var _teams: int = int(_last_preview["chains"][_cid]["teams"])
    var _wicons: Array = _w["worker_icons"]
    var _idx: int = (_teams - 1) if _delta > 0 else _teams
    if _idx >= 0 and _idx < _wicons.size():
        _punch_control(_wicons[_idx], 1.55, 0.22)

    # 协同触发/解除时的即时大飘字反馈
    if not _prev_pit and bool(_last_preview.get("pit_prop_bonus", false)):
        _pop_float(_chain_widgets[EconomyIndustryConstants.CHAIN_MINE]["card"], "木材充足，采矿+20%!", 1, Vector2(0, -10))
        _flash_control(_chain_widgets[EconomyIndustryConstants.CHAIN_MINE]["card"], Color(1.22, 1.16, 0.85, 1.0))
    elif not _prev_food and bool(_last_preview.get("food_shortage", false)):
        _pop_float(_warn_bar, "口粮偏紧! 林矿-25%", -1, Vector2(0, -12))
        _punch_control(_warn_bar, 1.03, 0.18)


func _on_intensity_pressed(_iid: String) -> void:
    if not EconomyIndustryUtils.set_intensity(location_code, _iid):
        return
    _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
    _refresh_ui(true)
    var _btn: Button = _intensity_btns[_iid]
    _punch_control(_btn, 1.05, 0.16)
    var _trend: int = 1 if _iid == EconomyIndustryConstants.INTENSITY_REST else (-1 if _iid == EconomyIndustryConstants.INTENSITY_PUSH else 0)
    var _msg: String = "慢工：产量少20%，民心+1.2" if _iid == EconomyIndustryConstants.INTENSITY_REST else ("赶工：产量多35%，民心-2.5" if _iid == EconomyIndustryConstants.INTENSITY_PUSH else "常规节奏")
    _pop_float(_btn, _msg, _trend)
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        _flash_control(_chain_widgets[_cid]["rate_lbl"], Color(1.3, 1.3, 1.1))


func _on_preset_pressed(_preset_id: String) -> void:
    if not EconomyIndustryUtils.apply_preset(location_code, _preset_id):
        return
    _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
    var _btn := _plan_btn if is_instance_valid(_dialog) else _balanced_btn
    _dismiss_dialog()
    _refresh_ui(true)
    _punch_control(_btn, 1.05, 0.16)
    _pop_float(_btn, "已按方案派工", 1)
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        _flash_control(_chain_widgets[_cid]["card"], Color(1.12, 1.10, 0.96, 1.0))
        _punch_control(_chain_widgets[_cid]["teams_lbl"], 1.22, 0.18)


func _on_collect_pressed() -> void:
    var _res: Dictionary = EconomyIndustryUtils.collect_yard_to_player(location_code)
    var _moved: int = int(_res.get("moved", 0))
    if _moved > 0:
        _play_sfx(SoundConstants.SFX_NAME.COIN_0001)
        _punch_control(_collect_btn, 1.16, 0.18)
        _pop_float(_collect_btn, "收入背包 +%d 件!" % _moved, 1, Vector2(0, -24))
    _refresh_ui(true)


func _on_transfer_wh_pressed() -> void:
    var _res: Dictionary = EconomyIndustryUtils.transfer_yard_to_warehouse(location_code)
    var _moved: int = int(_res.get("moved", 0))
    if _moved > 0:
        _play_sfx(SoundConstants.SFX_NAME.COIN_0001)
        _punch_control(_to_wh_btn, 1.16, 0.18)
        _pop_float(_to_wh_btn, "入库 +%d 件!" % _moved, 1, Vector2(0, -24))
    _refresh_ui(true)


func _on_close_pressed() -> void:
    _dismiss_dialog()
    EconomyPixelUiHelper.play_leather_close()
    self.hide()
    close_sign.emit()
