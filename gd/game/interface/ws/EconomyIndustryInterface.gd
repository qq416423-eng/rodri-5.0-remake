# 经营支柱 M11: 领地产业与劳动力调度界面（自润色原生像素版）
# 100% 复用 EconomyUiKit 原生底板（background_0004 / background_0005 / message_frame / button_0001）、
# 原版商品与小图标、FloatingText 飘字与 GlobalSoundManager 音效，强视觉反馈、零繁琐长句。
class_name EconomyIndustryInterface extends Control

signal close_sign

const FLOAT_TEXT_SCENE: PackedScene = preload("res://tscn/game/interface/ws/FloatingText.tscn")
const ICON_LABOR: Texture2D = preload("res://resource/icon/economy/unit_guard.png")
const ICON_MONEY: Texture2D = preload("res://resource/icon/smallIcon/money_icon_16.png")
const ICON_WARN: Texture2D = preload("res://resource/icon/smallIcon/message_warn_icon_24.png")
const ICON_STAR: Texture2D = preload("res://resource/icon/smallIcon/star_icon_14_03.png")
const ICON_BUILD: Texture2D = preload("res://resource/icon/smallIcon/build_icon_24.png")
const ICON_FOOD: Texture2D = preload("res://resource/icon/smallIcon/food_icon_24.png")
const ICON_ARROW_UP: Texture2D = preload("res://resource/icon/economy/arrow_up.png")
const ICON_ARROW_DOWN: Texture2D = preload("res://resource/icon/economy/arrow_down.png")

const CHAIN_SHORT_NAME: Dictionary = {
    EconomyIndustryConstants.CHAIN_FARM: "农耕",
    EconomyIndustryConstants.CHAIN_WOOD: "林木",
    EconomyIndustryConstants.CHAIN_MINE: "矿冶",
}

const INTENSITY_SHORT_LABEL: Dictionary = {
    EconomyIndustryConstants.INTENSITY_REST: "休养 · 产0.8 幸+",
    EconomyIndustryConstants.INTENSITY_NORMAL: "常规 · 产1.0 稳",
    EconomyIndustryConstants.INTENSITY_PUSH: "赶工 · 产1.35 幸-",
}

var location_code: String = ""

var _font_theme: Theme = null
var _frame_red_tex: Texture2D = null

var _fx_layer: Control = null
var _title_label: Label = null
var _labor_pill_lbl: Label = null
var _upkeep_pill_lbl: Label = null
var _happy_pill_lbl: Label = null
var _happy_arrow_icon: TextureRect = null

var _warn_bar: PanelContainer = null
var _warn_icon: TextureRect = null
var _warn_label: Label = null

var _wh_label: Label = null
var _yard_icons_row: HBoxContainer = null
var _collect_btn: Button = null
var _to_wh_btn: Button = null

var _intensity_btns: Dictionary = {}   # intensity_id -> Button
var _preset_btns: Dictionary = {}      # preset_id -> Button
var _chain_widgets: Dictionary = {}    # chain_id -> widgets dict
var _last_preview: Dictionary = {}


func _ready() -> void:
    _font_theme = load(EconomyIndustryConstants.UI_FONT_THEME)
    _frame_red_tex = load(EconomyIndustryConstants.UI_FRAME_RED)
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()


func init(_location_code: String) -> void:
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


func _make_native_btn(_text: String, _min_size: Vector2, _font_size: int = 16) -> Button:
    var _btn: Button = Button.new()
    _btn.text = _text
    _btn.custom_minimum_size = _min_size
    if _font_theme != null:
        _btn.theme = _font_theme
    _btn.add_theme_font_size_override("font_size", _font_size)
    EconomyUiKit.apply_button_style(_btn)
    return _btn


func _play_sfx(_sfx_name: SoundConstants.SFX_NAME) -> void:
    if GlobalSoundManager != null and GlobalSoundManager.has_method("play_sfx"):
        GlobalSoundManager.play_sfx(_sfx_name)


func _punch_control(_ctrl: Control, _peak_scale: float = 1.18, _dur: float = 0.16) -> void:
    if _ctrl == null or not is_instance_valid(_ctrl):
        return
    _ctrl.pivot_offset = _ctrl.size * 0.5
    var _tw: Tween = create_tween()
    _tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tw.tween_property(_ctrl, "scale", Vector2(_peak_scale, _peak_scale), _dur * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    _tw.tween_property(_ctrl, "scale", Vector2.ONE, _dur * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _flash_control(_ctrl: Control, _flash_color: Color) -> void:
    if _ctrl == null or not is_instance_valid(_ctrl):
        return
    var _tw: Tween = create_tween()
    _tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tw.tween_property(_ctrl, "modulate", _flash_color, 0.08)
    _tw.tween_property(_ctrl, "modulate", Color.WHITE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _pop_float(_anchor: Control, _text: String, _trend: int = 1, _offset: Vector2 = Vector2(0, -18)) -> void:
    if _fx_layer == null or _anchor == null or not is_instance_valid(_anchor):
        return
    var _ft: FloatingText = FLOAT_TEXT_SCENE.instantiate() as FloatingText
    if _ft == null:
        return
    var _rect: Rect2 = _anchor.get_global_rect()
    var _pos: Vector2 = _rect.position + _rect.size * 0.5 + _offset
    _ft.pop(_fx_layer, _pos, _text, _trend)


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

    var _lbl: Label = _make_label(_init_text, 16, _text_color)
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
    _panel.offset_left = -540.0
    _panel.offset_right = 540.0
    _panel.offset_top = -325.0
    _panel.offset_bottom = 325.0
    _panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _frame_st: StyleBoxTexture = EconomyUiKit.frame_style()
    _frame_st.content_margin_left = 26.0
    _frame_st.content_margin_right = 26.0
    _frame_st.content_margin_top = 20.0
    _frame_st.content_margin_bottom = 20.0
    _panel.add_theme_stylebox_override("panel", _frame_st)
    add_child(_panel)

    var _vbox: VBoxContainer = VBoxContainer.new()
    _vbox.clip_contents = true
    _vbox.add_theme_constant_override("separation", 10)
    _panel.add_child(_vbox)

    # 1. 顶栏：据点名 + 3 枚原生图标数值胶囊 + 原生关闭按钮
    var _top_row: HBoxContainer = HBoxContainer.new()
    _top_row.add_theme_constant_override("separation", 10)
    _vbox.add_child(_top_row)

    _title_label = _make_label("领地产业", 24, EconomyUiKit.COLOR_ACCENT)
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

    var _close_btn: Button = _make_native_btn("关闭", Vector2(78, 40), 16)
    _close_btn.pressed.connect(_on_close_pressed)
    _top_row.add_child(_close_btn)

    # 2. 强度与一键方案条（全部使用原版米色像素按钮 button_0001.png）
    var _ctrl_row: HBoxContainer = HBoxContainer.new()
    _ctrl_row.add_theme_constant_override("separation", 8)
    _vbox.add_child(_ctrl_row)

    for _iid in EconomyIndustryConstants.INTENSITY_ORDER:
        var _btn: Button = _make_native_btn(str(INTENSITY_SHORT_LABEL[_iid]), Vector2(0, 40), 15)
        _btn.pressed.connect(_on_intensity_pressed.bind(_iid))
        _ctrl_row.add_child(_btn)
        _intensity_btns[_iid] = _btn

    var _sp: Control = Control.new()
    _sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _ctrl_row.add_child(_sp)

    var _presets: Array = [
        [EconomyIndustryConstants.PRESET_BALANCED, "均衡"],
        [EconomyIndustryConstants.PRESET_MINE_FOCUS, "重矿"],
        [EconomyIndustryConstants.PRESET_REST_RECOVER, "休养"],
    ]
    for _item in _presets:
        var _pb: Button = _make_native_btn(str(_item[1]), Vector2(68, 40), 15)
        _pb.pressed.connect(_on_preset_pressed.bind(str(_item[0])))
        _ctrl_row.add_child(_pb)
        _preset_btns[str(_item[0])] = _pb

    # 3. 三条产业链原版石板卡（background_0005.png）
    var _cards_box: VBoxContainer = VBoxContainer.new()
    _cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _cards_box.add_theme_constant_override("separation", 10)
    _vbox.add_child(_cards_box)

    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        _cards_box.add_child(_build_chain_card(_cid))

    # 4. 协同/预警紧凑提示条（正常石板底 / 预警原版红框）
    _warn_bar = PanelContainer.new()
    _warn_bar.custom_minimum_size = Vector2(0, 44)
    _warn_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _warn_bar.add_theme_stylebox_override("panel", EconomyUiKit.dark_frame_style())
    _vbox.add_child(_warn_bar)

    var _whb: HBoxContainer = HBoxContainer.new()
    _whb.add_theme_constant_override("separation", 8)
    _warn_bar.add_child(_whb)

    _warn_icon = EconomyUiKit.make_icon(ICON_STAR, Vector2(20, 20))
    _whb.add_child(_warn_icon)

    _warn_label = _make_label("", 15, EconomyUiKit.COLOR_TEXT)
    _warn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _whb.add_child(_warn_label)

    # 5. 底栏：原版米色羊皮纸仓储卡 + 实景货物图标条 + 两个原生大按钮
    var _foot_panel: PanelContainer = PanelContainer.new()
    _foot_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _paper_st: StyleBoxTexture = EconomyUiKit.paper_style()
    _paper_st.content_margin_left = 18.0
    _paper_st.content_margin_right = 18.0
    _paper_st.content_margin_top = 8.0
    _paper_st.content_margin_bottom = 8.0
    _foot_panel.add_theme_stylebox_override("panel", _paper_st)
    _vbox.add_child(_foot_panel)

    var _foot_row: HBoxContainer = HBoxContainer.new()
    _foot_row.add_theme_constant_override("separation", 12)
    _foot_panel.add_child(_foot_row)

    var _foot_left: VBoxContainer = VBoxContainer.new()
    _foot_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _foot_left.add_theme_constant_override("separation", 4)
    _foot_row.add_child(_foot_left)

    var _wh_row: HBoxContainer = HBoxContainer.new()
    _wh_row.add_theme_constant_override("separation", 6)
    _foot_left.add_child(_wh_row)

    _wh_row.add_child(EconomyUiKit.make_icon(ICON_BUILD, Vector2(20, 20)))
    _wh_label = _make_label("", 15, Color(0.24, 0.16, 0.12, 1.0))
    _wh_label.remove_theme_color_override("font_shadow_color")
    _wh_row.add_child(_wh_label)

    _yard_icons_row = HBoxContainer.new()
    _yard_icons_row.add_theme_constant_override("separation", 10)
    _foot_left.add_child(_yard_icons_row)

    _to_wh_btn = _make_native_btn("存仓库", Vector2(106, 44), 16)
    _to_wh_btn.pressed.connect(_on_transfer_wh_pressed)
    _foot_row.add_child(_to_wh_btn)

    _collect_btn = _make_native_btn("收背包", Vector2(126, 44), 16)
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
    var _slate: StyleBoxTexture = EconomyUiKit.slate_style(12.0)
    _card.add_theme_stylebox_override("panel", _slate)

    var _hbox: HBoxContainer = HBoxContainer.new()
    _hbox.add_theme_constant_override("separation", 14)
    _card.add_child(_hbox)

    # 左侧：原版深框商品像素图标（点击劳力时弹跳反馈）
    var _icon_box: PanelContainer = PanelContainer.new()
    _icon_box.custom_minimum_size = Vector2(72, 72)
    _icon_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _ist: StyleBoxTexture = EconomyUiKit.dark_frame_style()
    _ist.set_content_margin_all(8.0)
    _icon_box.add_theme_stylebox_override("panel", _ist)
    _hbox.add_child(_icon_box)

    var _icon: TextureRect = EconomyUiKit.make_icon(load(str(_cfg["icon_path"])), Vector2(48, 48))
    _icon_box.add_child(_icon)

    # 中间：极简标题 + 徽标 + 醒目日产数字 + 蓄产进度条
    var _mid: VBoxContainer = VBoxContainer.new()
    _mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _mid.alignment = BoxContainer.ALIGNMENT_CENTER
    _mid.add_theme_constant_override("separation", 6)
    _hbox.add_child(_mid)

    var _top_line: HBoxContainer = HBoxContainer.new()
    _top_line.add_theme_constant_override("separation", 8)
    _mid.add_child(_top_line)

    var _name_lbl: Label = _make_label(str(CHAIN_SHORT_NAME[_cid]), 22, EconomyUiKit.COLOR_ACCENT)
    _top_line.add_child(_name_lbl)

    var _aff_badge: Label = _make_label("", 14, EconomyUiKit.COLOR_GOOD)
    _top_line.add_child(_aff_badge)

    var _syn_badge: Label = _make_label("", 14, EconomyUiKit.COLOR_ACCENT)
    _top_line.add_child(_syn_badge)

    var _sp_mid: Control = Control.new()
    _sp_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _top_line.add_child(_sp_mid)

    var _rate_lbl: Label = _make_label("+0.00/日", 18, EconomyUiKit.COLOR_TEXT)
    _top_line.add_child(_rate_lbl)

    var _by_lbl: Label = _make_label("", 14, EconomyUiKit.COLOR_DIM)
    _top_line.add_child(_by_lbl)

    # 像素蓄产槽（带深色边框与百分比标）
    var _prog_row: HBoxContainer = HBoxContainer.new()
    _prog_row.add_theme_constant_override("separation", 8)
    _mid.add_child(_prog_row)

    var _prog_wrap: PanelContainer = PanelContainer.new()
    _prog_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _prog_wrap.custom_minimum_size = Vector2(0, 16)
    var _pbg: StyleBoxFlat = StyleBoxFlat.new()
    _pbg.bg_color = Color(0.10, 0.09, 0.08, 1.0)
    _pbg.border_width_left = 2
    _pbg.border_width_top = 2
    _pbg.border_width_right = 2
    _pbg.border_width_bottom = 2
    _pbg.border_color = Color(0.32, 0.27, 0.21, 1.0)
    _prog_wrap.add_theme_stylebox_override("panel", _pbg)
    _prog_row.add_child(_prog_wrap)

    var _prog_track: Control = Control.new()
    _prog_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _prog_track.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _prog_wrap.add_child(_prog_track)

    var _prog_fill: ColorRect = ColorRect.new()
    _prog_fill.anchor_left = 0.0
    _prog_fill.anchor_top = 0.0
    _prog_fill.anchor_bottom = 1.0
    _prog_fill.anchor_right = 0.0
    _prog_fill.color = EconomyUiKit.COLOR_GOOD
    _prog_track.add_child(_prog_fill)

    var _pct_lbl: Label = _make_label("0%", 14, EconomyUiKit.COLOR_DIM)
    _pct_lbl.custom_minimum_size = Vector2(42, 0)
    _pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _prog_row.add_child(_pct_lbl)

    # 右侧：原版米色按钮 [-] [X队] [+] + 像素小人阵列（点一下亮一个小人并弹跳）
    var _right: VBoxContainer = VBoxContainer.new()
    _right.custom_minimum_size = Vector2(236, 0)
    _right.alignment = BoxContainer.ALIGNMENT_CENTER
    _right.add_theme_constant_override("separation", 6)
    _hbox.add_child(_right)

    var _step_row: HBoxContainer = HBoxContainer.new()
    _step_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _step_row.add_theme_constant_override("separation", 8)
    _right.add_child(_step_row)

    var _minus_btn: Button = _make_native_btn("-", Vector2(52, 42), 20)
    _minus_btn.pressed.connect(_on_labor_delta.bind(_cid, -1))
    _step_row.add_child(_minus_btn)

    var _teams_lbl: Label = _make_label("0 队", 20, EconomyUiKit.COLOR_ACCENT)
    _teams_lbl.custom_minimum_size = Vector2(68, 0)
    _teams_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _step_row.add_child(_teams_lbl)

    var _plus_btn: Button = _make_native_btn("+", Vector2(52, 42), 20)
    _plus_btn.pressed.connect(_on_labor_delta.bind(_cid, 1))
    _step_row.add_child(_plus_btn)

    var _workers_row: HBoxContainer = HBoxContainer.new()
    _workers_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _workers_row.add_theme_constant_override("separation", 2)
    _right.add_child(_workers_row)

    var _worker_icons: Array = []
    for _i in range(EconomyIndustryConstants.MAX_LABOR_TEAMS):
        var _wi: TextureRect = EconomyUiKit.make_icon(ICON_LABOR, Vector2(16, 16))
        _workers_row.add_child(_wi)
        _worker_icons.append(_wi)

    _chain_widgets[_cid] = {
        "card": _card,
        "icon_box": _icon_box,
        "teams_lbl": _teams_lbl,
        "rate_lbl": _rate_lbl,
        "by_lbl": _by_lbl,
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

    _title_label.text = "%s · 产业" % _city_name
    _labor_pill_lbl.text = "%d/%d 队 (休%d)" % [int(_p["used_labor"]), int(_p["total_labor"]), int(_p["idle_labor"])]
    _upkeep_pill_lbl.text = "-%d/日" % int(_p["daily_upkeep"])

    var _h_delta: float = float(_p["happiness_delta"])
    var _h_sign: String = "+" if _h_delta >= 0.0 else ""
    _happy_pill_lbl.text = "幸 %s%.1f" % [_h_sign, _h_delta]
    if _h_delta < -0.05:
        _happy_pill_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
        _happy_arrow_icon.texture = ICON_ARROW_DOWN
    elif _h_delta > 0.05:
        _happy_pill_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
        _happy_arrow_icon.texture = ICON_ARROW_UP
    else:
        _happy_pill_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
        _happy_arrow_icon.texture = ICON_STAR

    # 强度按钮高亮（选中金色提亮，未选柔和暗压）
    var _cur_int: String = str(_p["intensity"])
    for _iid in EconomyIndustryConstants.INTENSITY_ORDER:
        var _btn: Button = _intensity_btns[_iid]
        if _iid == _cur_int:
            _btn.modulate = Color(1.14, 1.03, 0.78, 1.0)
        else:
            _btn.modulate = Color(0.76, 0.74, 0.72, 1.0)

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

        (_w["teams_lbl"] as Label).text = "%d 队" % _teams
        (_w["minus_btn"] as Button).disabled = (_teams <= 0)
        (_w["plus_btn"] as Button).disabled = (_free_labor <= 0)

        var _aff_badge: Label = _w["aff_badge"]
        if bool(_aff["has_affinity"]):
            _aff_badge.text = "[★%s]" % str(_aff["label"])
            _aff_badge.show()
        else:
            _aff_badge.hide()

        var _syn_badge: Label = _w["syn_badge"]
        var _syn_mult: float = float(_ci["synergy_mult"])
        if _cid == EconomyIndustryConstants.CHAIN_MINE and bool(_p["pit_prop_bonus"]):
            _syn_badge.text = "[坑木+20%]"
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
        elif _syn_mult < 0.99:
            _rate_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
        elif _syn_mult > 1.01:
            _rate_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
        else:
            _rate_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)

        var _by_lbl: Label = _w["by_lbl"]
        if bool(_ci["byproduct_active"]):
            _by_lbl.text = "+%s" % str(_cfg["byproduct_name"])
            _by_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
        else:
            _by_lbl.text = "(%d队出%s)" % [int(_cfg["byproduct_min_teams"]), str(_cfg["byproduct_name"])]
            _by_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)

        # 蓄产槽平滑过渡
        var _fill: ColorRect = _w["prog_fill"]
        if _animate:
            var _tw: Tween = create_tween()
            _tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
            _tw.tween_property(_fill, "anchor_right", _accum, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        else:
            _fill.anchor_right = _accum
        (_w["pct_lbl"] as Label).text = "%d%%" % int(round(_accum * 100.0))

        if _teams <= 0:
            _fill.color = Color(0.36, 0.34, 0.30, 1.0)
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
    if bool(_p["food_shortage"]):
        _notes.append("口粮偏紧：农耕需≥%d队（林矿-25%%，幸-1.5）" % int(_p["req_farm"]))
        _has_warn = true
    if bool(_p["pit_prop_bonus"]):
        _notes.append("坑木充沛：矿冶+20%")
    elif bool(_p["pit_prop_shortage"]):
        _notes.append("缺坑木：林木为0，矿冶-20%")
        _has_warn = true
    if bool(_p["storage_full"]):
        _notes.append("仓满暂停：请收货或建仓库")
        _has_warn = true
    if _notes.size() == 0:
        _notes.append("三链运转平稳 · 点 + / - 实时调配劳力")

    _warn_label.text = "   |   ".join(_notes)
    _warn_icon.texture = ICON_WARN if _has_warn else ICON_STAR
    if _has_warn:
        var _red_st: StyleBoxTexture = StyleBoxTexture.new()
        _red_st.texture = _frame_red_tex
        _red_st.texture_margin_left = 24.0
        _red_st.texture_margin_right = 24.0
        _red_st.texture_margin_top = 8.0
        _red_st.texture_margin_bottom = 10.0
        _red_st.set_content_margin_all(10.0)
        _warn_bar.add_theme_stylebox_override("panel", _red_st)
    else:
        _warn_bar.add_theme_stylebox_override("panel", EconomyUiKit.dark_frame_style())

    # 底栏仓储 + 实景货物图标列表
    var _wh: Dictionary = _p["warehouse"]
    var _yard_used: int = int(_p["yard_used"])
    var _last_sum: String = str(_state.get("last_summary", ""))
    if bool(_wh["has_warehouse"]):
        _wh_label.text = "领地仓库 %d/%d（自动入库）" % [int(_wh["used"]), int(_wh["limit"])]
    else:
        _wh_label.text = "露天堆场 %d/%d（建原版仓库后自动入库）" % [_yard_used, int(_p["yard_cap"])]
    if _last_sum != "":
        _wh_label.text += "  ·  " + _last_sum

    for _ch in _yard_icons_row.get_children():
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
            _chip.add_child(EconomyUiKit.make_icon(load(_cpath), Vector2(24, 24)))
        var _clbl: Label = _make_label("×%d" % _cnt, 16, Color(0.24, 0.16, 0.12, 1.0))
        _clbl.remove_theme_color_override("font_shadow_color")
        _chip.add_child(_clbl)
        _yard_icons_row.add_child(_chip)
    if not _shown_any:
        var _empty_lbl: Label = _make_label("堆场暂无待收货物", 14, Color(0.46, 0.36, 0.28, 1.0))
        _empty_lbl.remove_theme_color_override("font_shadow_color")
        _yard_icons_row.add_child(_empty_lbl)

    _collect_btn.text = "收背包(%d)" % _yard_used if _yard_used > 0 else "收背包"
    _collect_btn.disabled = (_yard_used <= 0)
    _to_wh_btn.disabled = (_yard_used <= 0 or not bool(_wh["has_warehouse"]) or int(_wh["free"]) <= 0)
    _last_preview = _p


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
    _punch_control(_w["rate_lbl"], 1.14, 0.18)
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
        _pop_float(_chain_widgets[EconomyIndustryConstants.CHAIN_MINE]["card"], "坑木协同 矿冶+20%!", 1, Vector2(0, -10))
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
    _punch_control(_btn, 1.12, 0.16)
    var _trend: int = 1 if _iid == EconomyIndustryConstants.INTENSITY_REST else (-1 if _iid == EconomyIndustryConstants.INTENSITY_PUSH else 0)
    var _msg: String = "休养模式 幸+1.2" if _iid == EconomyIndustryConstants.INTENSITY_REST else ("赶工开启 产×1.35!" if _iid == EconomyIndustryConstants.INTENSITY_PUSH else "常规节奏")
    _pop_float(_btn, _msg, _trend)
    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        _punch_control(_chain_widgets[_cid]["rate_lbl"], 1.15, 0.18)


func _on_preset_pressed(_preset_id: String) -> void:
    if not EconomyIndustryUtils.apply_preset(location_code, _preset_id):
        return
    _play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
    _refresh_ui(true)
    var _btn: Button = _preset_btns.get(_preset_id, null)
    _punch_control(_btn, 1.15, 0.16)
    _pop_float(_btn, "已切换配比", 1)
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
    if GlobalSoundManager != null and GlobalSoundManager.has_method("play_leather_click_sfx"):
        GlobalSoundManager.play_leather_click_sfx()
    self.hide()
    close_sign.emit()
