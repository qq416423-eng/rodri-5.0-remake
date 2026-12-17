# 经营支柱 M11: 领地产业与劳动力调度界面
# 100% 路径 1（原版素材复用）：message_dark_frame / message_red_frame 九宫格 + fusion-pixel 字体 + 原版商品封面图
class_name EconomyIndustryInterface extends Control

signal close_sign

var location_code: String = ""

var _font_theme: Theme = null
var _frame_dark_tex: Texture2D = null
var _frame_red_tex: Texture2D = null

var _title_label: Label = null
var _labor_summary_label: Label = null
var _storage_summary_label: Label = null
var _synergy_bg: NinePatchRect = null
var _synergy_label: Label = null
var _yard_label: Label = null
var _toast_label: Label = null
var _collect_btn: Button = null
var _to_wh_btn: Button = null

var _intensity_btns: Dictionary = {}   # intensity_id -> Button
var _chain_widgets: Dictionary = {}    # chain_id -> {teams_lbl, rate_lbl, aff_lbl, prog_fill, blocks, minus_btn, plus_btn}


func _ready() -> void:
    _font_theme = load(EconomyIndustryConstants.UI_FONT_THEME)
    _frame_dark_tex = load(EconomyIndustryConstants.UI_FRAME_DARK)
    _frame_red_tex = load(EconomyIndustryConstants.UI_FRAME_RED)
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()


func init(_location_code: String) -> void:
    location_code = _location_code
    if _toast_label != null:
        _toast_label.text = ""
    _refresh_ui()


func _make_pixel_btn(_text: String, _min_size: Vector2, _accent: Color = Color(0.24, 0.20, 0.16, 1.0)) -> Button:
    var _btn: Button = Button.new()
    _btn.text = _text
    _btn.custom_minimum_size = _min_size
    if _font_theme != null:
        _btn.theme = _font_theme
    _btn.add_theme_font_size_override("font_size", 16)
    _btn.add_theme_color_override("font_color", Color(0.95, 0.91, 0.80, 1.0))
    _btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.85, 1.0))
    _btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.48, 1.0))
    var _sb_n: StyleBoxFlat = StyleBoxFlat.new()
    _sb_n.bg_color = _accent
    _sb_n.border_width_left = 2
    _sb_n.border_width_top = 2
    _sb_n.border_width_right = 2
    _sb_n.border_width_bottom = 2
    _sb_n.border_color = Color(0.58, 0.48, 0.34, 1.0)
    _sb_n.content_margin_left = 8
    _sb_n.content_margin_right = 8
    _sb_n.content_margin_top = 4
    _sb_n.content_margin_bottom = 4
    var _sb_h: StyleBoxFlat = _sb_n.duplicate()
    _sb_h.bg_color = _accent.lightened(0.14)
    _sb_h.border_color = Color(0.86, 0.72, 0.44, 1.0)
    var _sb_p: StyleBoxFlat = _sb_n.duplicate()
    _sb_p.bg_color = _accent.darkened(0.16)
    var _sb_d: StyleBoxFlat = _sb_n.duplicate()
    _sb_d.bg_color = Color(0.16, 0.14, 0.12, 0.85)
    _sb_d.border_color = Color(0.32, 0.28, 0.24, 0.85)
    _btn.add_theme_stylebox_override("normal", _sb_n)
    _btn.add_theme_stylebox_override("hover", _sb_h)
    _btn.add_theme_stylebox_override("pressed", _sb_p)
    _btn.add_theme_stylebox_override("disabled", _sb_d)
    return _btn


func _make_label(_text: String, _size: int = 16, _color: Color = Color(0.95, 0.91, 0.80, 1.0)) -> Label:
    var _lbl: Label = Label.new()
    _lbl.text = _text
    if _font_theme != null:
        _lbl.theme = _font_theme
    _lbl.add_theme_font_size_override("font_size", _size)
    _lbl.add_theme_color_override("font_color", _color)
    _lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
    _lbl.add_theme_constant_override("shadow_offset_x", 1)
    _lbl.add_theme_constant_override("shadow_offset_y", 1)
    return _lbl


func _make_nine_patch(_tex: Texture2D) -> NinePatchRect:
    var _np: NinePatchRect = NinePatchRect.new()
    _np.texture = _tex
    _np.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _np.patch_margin_left = 18
    _np.patch_margin_top = 14
    _np.patch_margin_right = 18
    _np.patch_margin_bottom = 16
    return _np


func _build_ui() -> void:
    # 半透明遮罩
    var _dim: ColorRect = ColorRect.new()
    _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dim.color = Color(0.05, 0.04, 0.03, 0.72)
    _dim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_dim)

    # 主面板居中（适配 1280x720 及主流横屏手机）
    var _panel_root: Control = Control.new()
    _panel_root.name = "IndustryPanelRoot"
    _panel_root.anchor_left = 0.5
    _panel_root.anchor_right = 0.5
    _panel_root.anchor_top = 0.5
    _panel_root.anchor_bottom = 0.5
    _panel_root.offset_left = -560.0
    _panel_root.offset_right = 560.0
    _panel_root.offset_top = -325.0
    _panel_root.offset_bottom = 325.0
    add_child(_panel_root)

    var _main_bg: NinePatchRect = _make_nine_patch(_frame_dark_tex)
    _main_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _panel_root.add_child(_main_bg)

    var _vbox: VBoxContainer = VBoxContainer.new()
    _vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _vbox.offset_left = 26.0
    _vbox.offset_top = 20.0
    _vbox.offset_right = -26.0
    _vbox.offset_bottom = -22.0
    _vbox.clip_contents = true
    _vbox.add_theme_constant_override("separation", 10)
    _panel_root.add_child(_vbox)

    # 1. 顶栏：标题 + 劳力概况 + 关闭按钮
    var _top_row: HBoxContainer = HBoxContainer.new()
    _top_row.add_theme_constant_override("separation", 14)
    _vbox.add_child(_top_row)

    _title_label = _make_label("领地产业调度", 24, Color(0.98, 0.88, 0.58, 1.0))
    _title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _top_row.add_child(_title_label)

    _labor_summary_label = _make_label("劳力 0/0 队", 18, Color(0.86, 0.94, 0.78, 1.0))
    _top_row.add_child(_labor_summary_label)

    var _close_btn: Button = _make_pixel_btn("关闭", Vector2(84, 38), Color(0.42, 0.18, 0.16, 1.0))
    _close_btn.pressed.connect(_on_close_pressed)
    _top_row.add_child(_close_btn)

    # 2. 劳动强度栏 + 快捷预设
    var _ctrl_row: HBoxContainer = HBoxContainer.new()
    _ctrl_row.add_theme_constant_override("separation", 8)
    _vbox.add_child(_ctrl_row)

    var _int_lbl: Label = _make_label("劳作强度:", 16, Color(0.85, 0.80, 0.70, 1.0))
    _ctrl_row.add_child(_int_lbl)

    for _iid in EconomyIndustryConstants.INTENSITY_ORDER:
        var _icfg: Dictionary = EconomyIndustryConstants.INTENSITY_CONFIG[_iid]
        var _btn: Button = _make_pixel_btn(
            "%s(%s)" % [str(_icfg["name"]), str(_icfg["short_desc"])],
            Vector2(0, 34),
            Color(0.22, 0.19, 0.15, 1.0)
        )
        _btn.add_theme_font_size_override("font_size", 14)
        _btn.pressed.connect(_on_intensity_pressed.bind(_iid))
        _ctrl_row.add_child(_btn)
        _intensity_btns[_iid] = _btn

    var _spacer: Control = Control.new()
    _spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _ctrl_row.add_child(_spacer)

    var _p_bal: Button = _make_pixel_btn("均衡", Vector2(64, 34), Color(0.18, 0.28, 0.22, 1.0))
    _p_bal.add_theme_font_size_override("font_size", 14)
    _p_bal.pressed.connect(_on_preset_pressed.bind(EconomyIndustryConstants.PRESET_BALANCED))
    _ctrl_row.add_child(_p_bal)

    var _p_mine: Button = _make_pixel_btn("重矿", Vector2(64, 34), Color(0.28, 0.22, 0.16, 1.0))
    _p_mine.add_theme_font_size_override("font_size", 14)
    _p_mine.pressed.connect(_on_preset_pressed.bind(EconomyIndustryConstants.PRESET_MINE_FOCUS))
    _ctrl_row.add_child(_p_mine)

    var _p_rest: Button = _make_pixel_btn("休养", Vector2(64, 34), Color(0.18, 0.24, 0.30, 1.0))
    _p_rest.add_theme_font_size_override("font_size", 14)
    _p_rest.pressed.connect(_on_preset_pressed.bind(EconomyIndustryConstants.PRESET_REST_RECOVER))
    _ctrl_row.add_child(_p_rest)

    # 3. 三条基础产业链卡片（农 / 林 / 矿）
    var _cards_box: VBoxContainer = VBoxContainer.new()
    _cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _cards_box.add_theme_constant_override("separation", 10)
    _vbox.add_child(_cards_box)

    for _cid in EconomyIndustryConstants.CHAIN_ORDER:
        _cards_box.add_child(_build_chain_card(_cid))

    # 4. 协同与取舍状态条（正常暗框 / 预警红框）
    var _syn_wrap: Control = Control.new()
    _syn_wrap.custom_minimum_size = Vector2(0, 52)
    _vbox.add_child(_syn_wrap)

    _synergy_bg = _make_nine_patch(_frame_dark_tex)
    _synergy_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _syn_wrap.add_child(_synergy_bg)

    _synergy_label = _make_label("", 15, Color(0.95, 0.91, 0.80, 1.0))
    _synergy_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _synergy_label.offset_left = 18.0
    _synergy_label.offset_right = -18.0
    _synergy_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _syn_wrap.add_child(_synergy_label)

    # 5. 底栏：仓储状态 + 露天堆场取货按钮
    var _foot_row: HBoxContainer = HBoxContainer.new()
    _foot_row.add_theme_constant_override("separation", 10)
    _vbox.add_child(_foot_row)

    var _foot_left: VBoxContainer = VBoxContainer.new()
    _foot_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _foot_left.add_theme_constant_override("separation", 2)
    _foot_row.add_child(_foot_left)

    _storage_summary_label = _make_label("", 15, Color(0.84, 0.88, 0.94, 1.0))
    _foot_left.add_child(_storage_summary_label)

    _yard_label = _make_label("", 14, Color(0.94, 0.86, 0.66, 1.0))
    _foot_left.add_child(_yard_label)

    _toast_label = _make_label("", 14, Color(0.62, 0.94, 0.62, 1.0))
    _foot_row.add_child(_toast_label)

    _to_wh_btn = _make_pixel_btn("转入领地仓库", Vector2(138, 42), Color(0.20, 0.27, 0.34, 1.0))
    _to_wh_btn.pressed.connect(_on_transfer_wh_pressed)
    _foot_row.add_child(_to_wh_btn)

    _collect_btn = _make_pixel_btn("一键收入背包", Vector2(138, 42), Color(0.24, 0.34, 0.20, 1.0))
    _collect_btn.pressed.connect(_on_collect_pressed)
    _foot_row.add_child(_collect_btn)


func _build_chain_card(_cid: String) -> Control:
    var _cfg: Dictionary = EconomyIndustryConstants.CHAIN_CONFIG[_cid]
    var _card: PanelContainer = PanelContainer.new()
    _card.size_flags_vertical = Control.SIZE_EXPAND_FILL

    var _sb: StyleBoxFlat = StyleBoxFlat.new()
    _sb.bg_color = Color(0.15, 0.13, 0.11, 0.94)
    _sb.border_width_left = 2
    _sb.border_width_top = 2
    _sb.border_width_right = 2
    _sb.border_width_bottom = 2
    _sb.border_color = Color(0.45, 0.38, 0.28, 1.0)
    _sb.content_margin_left = 14
    _sb.content_margin_right = 14
    _sb.content_margin_top = 10
    _sb.content_margin_bottom = 10
    _card.add_theme_stylebox_override("panel", _sb)

    var _hbox: HBoxContainer = HBoxContainer.new()
    _hbox.add_theme_constant_override("separation", 14)
    _card.add_child(_hbox)

    # 左侧：原版商品像素图标
    var _icon_frame: PanelContainer = PanelContainer.new()
    _icon_frame.custom_minimum_size = Vector2(64, 64)
    var _isb: StyleBoxFlat = StyleBoxFlat.new()
    _isb.bg_color = Color(0.09, 0.08, 0.07, 1.0)
    _isb.border_width_left = 2
    _isb.border_width_top = 2
    _isb.border_width_right = 2
    _isb.border_width_bottom = 2
    _isb.border_color = Color(0.52, 0.44, 0.32, 1.0)
    _icon_frame.add_theme_stylebox_override("panel", _isb)
    _hbox.add_child(_icon_frame)

    var _icon: TextureRect = TextureRect.new()
    _icon.texture = load(str(_cfg["icon_path"]))
    _icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _icon_frame.add_child(_icon)

    # 中间：名称 + 地利徽标 + 产出与进度条
    var _mid: VBoxContainer = VBoxContainer.new()
    _mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _mid.add_theme_constant_override("separation", 4)
    _hbox.add_child(_mid)

    var _name_row: HBoxContainer = HBoxContainer.new()
    _name_row.add_theme_constant_override("separation", 10)
    _mid.add_child(_name_row)

    var _name_lbl: Label = _make_label(str(_cfg["name"]), 20, Color(0.98, 0.92, 0.76, 1.0))
    _name_row.add_child(_name_lbl)

    var _role_lbl: Label = _make_label(str(_cfg["role_hint"]), 14, Color(0.74, 0.70, 0.62, 1.0))
    _name_row.add_child(_role_lbl)

    var _aff_lbl: Label = _make_label("", 14, Color(0.56, 0.92, 0.64, 1.0))
    _name_row.add_child(_aff_lbl)

    var _rate_lbl: Label = _make_label("", 15, Color(0.94, 0.88, 0.72, 1.0))
    _mid.add_child(_rate_lbl)

    # 直角像素蓄产进度条
    var _prog_wrap: ColorRect = ColorRect.new()
    _prog_wrap.custom_minimum_size = Vector2(0, 12)
    _prog_wrap.color = Color(0.06, 0.05, 0.04, 1.0)
    _mid.add_child(_prog_wrap)

    var _prog_fill: ColorRect = ColorRect.new()
    _prog_fill.anchor_left = 0.0
    _prog_fill.anchor_top = 0.0
    _prog_fill.anchor_bottom = 1.0
    _prog_fill.anchor_right = 0.0
    _prog_fill.offset_left = 2.0
    _prog_fill.offset_top = 2.0
    _prog_fill.offset_bottom = -2.0
    _prog_fill.color = Color(0.42, 0.76, 0.36, 1.0)
    _prog_wrap.add_child(_prog_fill)

    # 右侧：劳力队步进器 [-] [X队] [+] + 像素格条
    var _right: VBoxContainer = VBoxContainer.new()
    _right.custom_minimum_size = Vector2(210, 0)
    _right.alignment = BoxContainer.ALIGNMENT_CENTER
    _right.add_theme_constant_override("separation", 6)
    _hbox.add_child(_right)

    var _step_row: HBoxContainer = HBoxContainer.new()
    _step_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _step_row.add_theme_constant_override("separation", 8)
    _right.add_child(_step_row)

    var _minus_btn: Button = _make_pixel_btn("-", Vector2(46, 38), Color(0.32, 0.20, 0.18, 1.0))
    _minus_btn.add_theme_font_size_override("font_size", 20)
    _minus_btn.pressed.connect(_on_labor_delta.bind(_cid, -1))
    _step_row.add_child(_minus_btn)

    var _teams_lbl: Label = _make_label("0 队", 20, Color(1.0, 0.94, 0.74, 1.0))
    _teams_lbl.custom_minimum_size = Vector2(72, 0)
    _teams_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _step_row.add_child(_teams_lbl)

    var _plus_btn: Button = _make_pixel_btn("+", Vector2(46, 38), Color(0.20, 0.32, 0.22, 1.0))
    _plus_btn.add_theme_font_size_override("font_size", 20)
    _plus_btn.pressed.connect(_on_labor_delta.bind(_cid, 1))
    _step_row.add_child(_plus_btn)

    # 最多 12 格劳力像素方块
    var _blocks_row: HBoxContainer = HBoxContainer.new()
    _blocks_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _blocks_row.add_theme_constant_override("separation", 3)
    _right.add_child(_blocks_row)

    var _blocks: Array = []
    for _i in range(EconomyIndustryConstants.MAX_LABOR_TEAMS):
        var _blk: ColorRect = ColorRect.new()
        _blk.custom_minimum_size = Vector2(12, 10)
        _blk.color = Color(0.18, 0.16, 0.14, 1.0)
        _blocks_row.add_child(_blk)
        _blocks.append(_blk)

    _chain_widgets[_cid] = {
        "teams_lbl": _teams_lbl,
        "rate_lbl": _rate_lbl,
        "aff_lbl": _aff_lbl,
        "prog_fill": _prog_fill,
        "blocks": _blocks,
        "minus_btn": _minus_btn,
        "plus_btn": _plus_btn,
    }
    return _card


func _refresh_ui() -> void:
    if location_code == "":
        return
    var _city: Dictionary = WSLocationData.get_city_data(location_code)
    var _city_name: String = str(CommonUtils.get_value(_city, "name", location_code))
    var _p: Dictionary = EconomyIndustryUtils.get_daily_preview(location_code)
    var _state: Dictionary = EconomyIndustryUtils.get_fief_state(location_code)

    _title_label.text = "%s · 领地产业调度" % _city_name
    _labor_summary_label.text = "已派 %d / %d 队 · 休整 %d 队" % [
        int(_p["used_labor"]),
        int(_p["total_labor"]),
        int(_p["idle_labor"]),
    ]

    # 强度按钮高亮
    var _cur_int: String = str(_p["intensity"])
    for _iid in EconomyIndustryConstants.INTENSITY_ORDER:
        var _btn: Button = _intensity_btns[_iid]
        var _sb: StyleBoxFlat = _btn.get_theme_stylebox("normal").duplicate()
        if _iid == _cur_int:
            _sb.bg_color = Color(0.42, 0.31, 0.16, 1.0)
            _sb.border_color = Color(0.96, 0.80, 0.42, 1.0)
        else:
            _sb.bg_color = Color(0.20, 0.18, 0.15, 1.0)
            _sb.border_color = Color(0.46, 0.40, 0.30, 1.0)
        _btn.add_theme_stylebox_override("normal", _sb)

    # 三链卡片更新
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

        var _aff_lbl: Label = _w["aff_lbl"]
        if bool(_aff["has_affinity"]):
            _aff_lbl.text = "[%s ×1.25]" % str(_aff["label"])
            _aff_lbl.show()
        else:
            _aff_lbl.hide()

        var _by_txt: String = ""
        if bool(_ci["byproduct_active"]):
            _by_txt = " · 副产%s(每%d件+1)" % [str(_cfg["byproduct_name"]), int(_cfg["byproduct_every"])]
        else:
            _by_txt = " · %d队解锁副产%s" % [int(_cfg["byproduct_min_teams"]), str(_cfg["byproduct_name"])]
        (_w["rate_lbl"] as Label).text = "预计日产：%s +%.2f/日%s" % [
            str(_cfg["primary_name"]),
            _rate,
            _by_txt,
        ]

        var _fill: ColorRect = _w["prog_fill"]
        _fill.anchor_right = _accum
        if _teams <= 0:
            _fill.color = Color(0.35, 0.32, 0.28, 1.0)
        elif float(_ci["synergy_mult"]) < 0.99:
            _fill.color = Color(0.84, 0.42, 0.24, 1.0)
        elif float(_ci["synergy_mult"]) > 1.01:
            _fill.color = Color(0.92, 0.78, 0.30, 1.0)
        else:
            _fill.color = Color(0.40, 0.76, 0.36, 1.0)

        var _blocks: Array = _w["blocks"]
        for _i in range(_blocks.size()):
            var _blk: ColorRect = _blocks[_i]
            _blk.visible = (_i < _total_labor)
            if _i < _teams:
                _blk.color = Color(0.90, 0.74, 0.36, 1.0)
            else:
                _blk.color = Color(0.22, 0.20, 0.17, 1.0)

    # 协同与收支状态栏
    var _notes: Array = []
    var _has_warn: bool = false
    if bool(_p["food_shortage"]):
        _notes.append("⚠ 口粮偏紧(需农耕≥%d队：林矿-25%% 幸福-1.5/日)" % int(_p["req_farm"]))
        _has_warn = true
    if bool(_p["pit_prop_bonus"]):
        _notes.append("✓ 坑木充沛(矿冶+20%)")
    elif bool(_p["pit_prop_shortage"]):
        _notes.append("⚠ 缺木隐患(林木为0：矿冶-20%)")
        _has_warn = true
    if bool(_p["storage_full"]):
        _notes.append("⚠ 仓库与堆场全满，产出暂停")
        _has_warn = true
    if _notes.size() == 0:
        _notes.append("✓ 劳力配比稳妥")

    var _h_delta: float = float(_p["happiness_delta"])
    var _h_sign: String = "+" if _h_delta >= 0.0 else ""
    _notes.append("维护 -%d德里/日" % int(_p["daily_upkeep"]))
    _notes.append("幸福 %s%.1f/日" % [_h_sign, _h_delta])
    _synergy_label.text = "  |  ".join(_notes)
    _synergy_bg.texture = _frame_red_tex if _has_warn else _frame_dark_tex

    # 仓储与堆场
    var _wh: Dictionary = _p["warehouse"]
    var _last_sum: String = str(_state.get("last_summary", ""))
    var _wh_txt: String = ""
    if bool(_wh["has_warehouse"]):
        _wh_txt = "自动入库：领地仓库 %d/%d 件" % [int(_wh["used"]), int(_wh["limit"])]
    else:
        _wh_txt = "未建领地仓库（建造原版仓库后将自动入库，当前仅用露天堆场）"
    if _last_sum != "":
        _wh_txt += " · " + _last_sum
    _storage_summary_label.text = _wh_txt

    var _yard: Dictionary = _state.get("yard", {})
    var _yard_used: int = int(_p["yard_used"])
    var _yard_items: Array = []
    for _uid in _yard.keys():
        var _c: int = int(_yard[_uid])
        if _c > 0:
            _yard_items.append("%s×%d" % [GoodsUtils.get_goods_name(str(_uid)), _c])
    if _yard_items.size() > 0:
        _yard_label.text = "露天堆场(%d/%d)：%s" % [_yard_used, int(_p["yard_cap"]), "  ".join(_yard_items)]
    else:
        _yard_label.text = "露天堆场(0/%d)：暂无暂存货物" % int(_p["yard_cap"])

    _collect_btn.disabled = (_yard_used <= 0)
    _to_wh_btn.disabled = (_yard_used <= 0 or not bool(_wh["has_warehouse"]) or int(_wh["free"]) <= 0)


func _on_labor_delta(_cid: String, _delta: int) -> void:
    if EconomyIndustryUtils.adjust_labor(location_code, _cid, _delta):
        _toast_label.text = ""
        _refresh_ui()


func _on_intensity_pressed(_iid: String) -> void:
    if EconomyIndustryUtils.set_intensity(location_code, _iid):
        _toast_label.text = ""
        _refresh_ui()


func _on_preset_pressed(_preset_id: String) -> void:
    if EconomyIndustryUtils.apply_preset(location_code, _preset_id):
        _toast_label.text = "已应用快捷方案"
        _refresh_ui()


func _on_collect_pressed() -> void:
    var _res: Dictionary = EconomyIndustryUtils.collect_yard_to_player(location_code)
    if int(_res.get("moved", 0)) > 0:
        _toast_label.text = "已收入背包 %d 件" % int(_res["moved"])
    _refresh_ui()


func _on_transfer_wh_pressed() -> void:
    var _res: Dictionary = EconomyIndustryUtils.transfer_yard_to_warehouse(location_code)
    if int(_res.get("moved", 0)) > 0:
        _toast_label.text = "已转入仓库 %d 件" % int(_res["moved"])
    _refresh_ui()


func _on_close_pressed() -> void:
    self.hide()
    close_sign.emit()
