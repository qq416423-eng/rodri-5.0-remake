# MOD: 采矿场经营界面（原生像素双栏重做版）
# 完整兼容 MWorldScene 全部 9 条信号与 update_status() 数据结构：
#   - 100% 复用 EconomyUiKit 原版铆钉皮框/石板灰卡/米色羊皮纸/米色浮雕按钮 + 原版矿石与小图标
#   - 双栏「现场看板 + 收货调度台」，消灭一长条滚动文字墙；详细规则默认折叠按需展开
#   - 取出矿石支持 25%/50%/75%/全部 一键快选 + 细调滑条 + 实时矿石图标预览 + 金币音效与飘字
#   - 积水/坑木/工具告急时自动高亮对应维护按钮，一眼知晓该点什么
extends Control

signal close_page_sign
signal manage_workers_sign
signal manage_food_sign
signal take_ore_confirm_sign(ratio: float)
signal supply_tools_sign
signal deepen_mine_sign
signal drain_water_sign
signal supply_timber_sign
signal talk_manager_sign

const ICON_IRON: Texture2D = preload("res://resource/bs/soldierPart/commodity/cover/commodity_0001.png")
const ICON_COPPER: Texture2D = preload("res://resource/bs/soldierPart/commodity/cover/commodity_0002.png")
const ICON_SILVER: Texture2D = preload("res://resource/bs/soldierPart/commodity/cover/commodity_0003.png")
const ICON_WARN: Texture2D = preload("res://resource/icon/smallIcon/message_warn_icon_24.png")
const ICON_STAR: Texture2D = preload("res://resource/icon/smallIcon/star_icon_14_03.png")

var _fx_layer: Control = null
var _active_body: Control = null
var _idle_card: PanelContainer = null
var _idle_hint_lbl: Label = null

var _warn_wrap: PanelContainer = null
var _warn_lbl: Label = null
var _stat_grid: GridContainer = null
var _gauge_grid: GridContainer = null
var _chip_row: HFlowContainer = null
var _detail_toggle_btn: Button = null
var _detail_panel: PanelContainer = null
var _detail_lbl: Label = null
var _detail_expanded: bool = false

var _ore_take_card: PanelContainer = null
var _ore_slider: HSlider = null
var _ore_pct_lbl: Label = null
var _ore_counts_row: HBoxContainer = null
var _ore_take_btn: Button = null
var _ore_quick_btns: Dictionary = {}   # int pct -> Button
var _ore_stock_cache: Dictionary = {"copper": 0.0, "iron": 0.0, "silver": 0.0}

var _action_btns: Dictionary = {}      # key -> Button


func _ready() -> void:
    z_index = 200
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()
    visible = false


func show_interface() -> void:
    visible = true


func hide_interface() -> void:
    visible = false


func update_status(_core, _detail = null) -> void:
    if _core is Dictionary:
        _apply_rich(_core)
    else:
        _apply_idle(str(_core))


func _build_ui() -> void:
    var _dim: ColorRect = ColorRect.new()
    _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dim.color = Color(0.04, 0.04, 0.03, 0.70)
    _dim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_dim)

    # 原版铆钉皮框外框 (background_0004.png)
    var _panel: PanelContainer = PanelContainer.new()
    _panel.name = "MineMainFrame"
    _panel.anchor_left = 0.5
    _panel.anchor_right = 0.5
    _panel.anchor_top = 0.5
    _panel.anchor_bottom = 0.5
    _panel.offset_left = -560.0
    _panel.offset_right = 560.0
    _panel.offset_top = -330.0
    _panel.offset_bottom = 330.0
    _panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _fst: StyleBoxTexture = EconomyUiKit.frame_style()
    _fst.content_margin_left = 24.0
    _fst.content_margin_right = 24.0
    _fst.content_margin_top = 18.0
    _fst.content_margin_bottom = 18.0
    _panel.add_theme_stylebox_override("panel", _fst)
    add_child(_panel)

    var _root_vb: VBoxContainer = VBoxContainer.new()
    _root_vb.clip_contents = true
    _root_vb.add_theme_constant_override("separation", 10)
    _panel.add_child(_root_vb)

    # 顶栏
    var _top: HBoxContainer = HBoxContainer.new()
    _top.add_theme_constant_override("separation", 10)
    _root_vb.add_child(_top)

    _top.add_child(EconomyUiKit.make_icon(ICON_IRON, Vector2(30, 30)))
    var _title: Label = EconomyPixelUiHelper.make_label("主矿场 · 井下调度", 24, EconomyUiKit.COLOR_ACCENT)
    _title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _top.add_child(_title)

    _detail_toggle_btn = EconomyPixelUiHelper.make_native_btn("? 详情", Vector2(88, 38), 15)
    _detail_toggle_btn.pressed.connect(_on_toggle_detail)
    _top.add_child(_detail_toggle_btn)

    var _close_btn: Button = EconomyPixelUiHelper.make_native_btn("关闭", Vector2(80, 38), 15)
    _close_btn.pressed.connect(func():
        EconomyPixelUiHelper.play_leather_close()
        close_page_sign.emit()
    )
    _top.add_child(_close_btn)

    # 空闲契约卡（未租用/未购买时显示）
    _idle_card = PanelContainer.new()
    _idle_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _idle_card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _idle_card.add_theme_stylebox_override("panel", EconomyUiKit.paper_style())
    _idle_card.hide()
    _root_vb.add_child(_idle_card)

    var _idle_vb: VBoxContainer = VBoxContainer.new()
    _idle_vb.alignment = BoxContainer.ALIGNMENT_CENTER
    _idle_vb.add_theme_constant_override("separation", 16)
    _idle_card.add_child(_idle_vb)

    var _idle_icons: HBoxContainer = HBoxContainer.new()
    _idle_icons.alignment = BoxContainer.ALIGNMENT_CENTER
    _idle_icons.add_theme_constant_override("separation", 20)
    _idle_icons.add_child(EconomyUiKit.make_icon(ICON_IRON, Vector2(56, 56)))
    _idle_icons.add_child(EconomyUiKit.make_icon(ICON_COPPER, Vector2(56, 56)))
    _idle_icons.add_child(EconomyUiKit.make_icon(ICON_SILVER, Vector2(56, 56)))
    _idle_vb.add_child(_idle_icons)

    _idle_hint_lbl = EconomyPixelUiHelper.make_label("", 20, Color(0.24, 0.16, 0.12, 1.0), false)
    _idle_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _idle_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _idle_vb.add_child(_idle_hint_lbl)

    var _idle_btn_row: HBoxContainer = HBoxContainer.new()
    _idle_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
    var _idle_talk: Button = EconomyPixelUiHelper.make_native_btn("找矿场管事洽谈租买", Vector2(240, 48), 18)
    _idle_talk.pressed.connect(func():
        EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0001)
        talk_manager_sign.emit()
    )
    _idle_btn_row.add_child(_idle_talk)
    _idle_vb.add_child(_idle_btn_row)

    # 双栏主内容区
    _active_body = HBoxContainer.new()
    _active_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    (_active_body as HBoxContainer).add_theme_constant_override("separation", 12)
    _root_vb.add_child(_active_body)

    # === 左栏 (60%): 现场看板 ===
    var _left_panel: PanelContainer = PanelContainer.new()
    _left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _left_panel.size_flags_stretch_ratio = 1.45
    _left_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _left_panel.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(12.0))
    _active_body.add_child(_left_panel)

    var _left_vb: VBoxContainer = VBoxContainer.new()
    _left_vb.add_theme_constant_override("separation", 8)
    _left_panel.add_child(_left_vb)

    # 预警红条（仅告警时显示）
    _warn_wrap = PanelContainer.new()
    _warn_wrap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _warn_wrap.add_theme_stylebox_override("panel", EconomyPixelUiHelper.red_frame_style(8.0))
    _warn_wrap.hide()
    _left_vb.add_child(_warn_wrap)

    var _warn_hb: HBoxContainer = HBoxContainer.new()
    _warn_hb.add_theme_constant_override("separation", 8)
    _warn_wrap.add_child(_warn_hb)
    _warn_hb.add_child(EconomyUiKit.make_icon(ICON_WARN, Vector2(20, 20)))
    _warn_lbl = EconomyPixelUiHelper.make_label("", 15, Color(1.0, 0.94, 0.88, 1.0))
    _warn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _warn_hb.add_child(_warn_lbl)

    # 关键数值 2 列网格
    _stat_grid = GridContainer.new()
    _stat_grid.columns = 2
    _stat_grid.add_theme_constant_override("h_separation", 8)
    _stat_grid.add_theme_constant_override("v_separation", 6)
    _left_vb.add_child(_stat_grid)

    # 16-bit 立体进度条 2 列网格（矿量/耐久/士气/坑木/积水/镇压一屏全览）
    _gauge_grid = GridContainer.new()
    _gauge_grid.columns = 2
    _gauge_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _gauge_grid.add_theme_constant_override("h_separation", 10)
    _gauge_grid.add_theme_constant_override("v_separation", 8)
    _left_vb.add_child(_gauge_grid)

    # 状态标签行
    _chip_row = HFlowContainer.new()
    _chip_row.add_theme_constant_override("h_separation", 6)
    _chip_row.add_theme_constant_override("v_separation", 4)
    _left_vb.add_child(_chip_row)

    # 可折叠详情面板（默认隐藏，绝不堆字墙）
    _detail_panel = PanelContainer.new()
    _detail_panel.add_theme_stylebox_override("panel", EconomyUiKit.dark_frame_style())
    _detail_panel.hide()
    _left_vb.add_child(_detail_panel)

    _detail_lbl = EconomyPixelUiHelper.make_label("", 13, EconomyUiKit.COLOR_DIM)
    _detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _detail_panel.add_child(_detail_lbl)

    # === 右栏 (40%): 羊皮纸取货台 + 调度按钮组 ===
    var _right_vb: VBoxContainer = VBoxContainer.new()
    _right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _right_vb.size_flags_stretch_ratio = 1.0
    _right_vb.add_theme_constant_override("separation", 10)
    _active_body.add_child(_right_vb)

    # 1. 米色羊皮纸「矿仓取货」卡
    _ore_take_card = PanelContainer.new()
    _ore_take_card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _pst: StyleBoxTexture = EconomyUiKit.paper_style()
    _pst.content_margin_left = 16.0
    _pst.content_margin_right = 16.0
    _pst.content_margin_top = 12.0
    _pst.content_margin_bottom = 12.0
    _ore_take_card.add_theme_stylebox_override("panel", _pst)
    _right_vb.add_child(_ore_take_card)

    var _ot_vb: VBoxContainer = VBoxContainer.new()
    _ot_vb.add_theme_constant_override("separation", 8)
    _ore_take_card.add_child(_ot_vb)

    var _ot_hdr: HBoxContainer = HBoxContainer.new()
    var _ot_title: Label = EconomyPixelUiHelper.make_label("矿仓提货", 18, Color(0.24, 0.15, 0.11, 1.0), false)
    _ot_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _ot_hdr.add_child(_ot_title)
    _ore_pct_lbl = EconomyPixelUiHelper.make_label("100%", 18, Color(0.56, 0.24, 0.12, 1.0), false)
    _ot_hdr.add_child(_ore_pct_lbl)
    _ot_vb.add_child(_ot_hdr)

    # 实景矿石图标预览条（铁 / 铜 / 银）
    _ore_counts_row = HBoxContainer.new()
    _ore_counts_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _ore_counts_row.add_theme_constant_override("separation", 14)
    _ot_vb.add_child(_ore_counts_row)

    # 4 枚一键比例快选按钮
    var _qrow: HBoxContainer = HBoxContainer.new()
    _qrow.add_theme_constant_override("separation", 6)
    for _pct in [25, 50, 75, 100]:
        var _qb: Button = EconomyPixelUiHelper.make_native_btn("全部" if _pct == 100 else "%d%%" % _pct, Vector2(0, 34), 14)
        _qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _qb.pressed.connect(_on_quick_pct.bind(_pct))
        _qrow.add_child(_qb)
        _ore_quick_btns[_pct] = _qb
    _ot_vb.add_child(_qrow)

    _ore_slider = HSlider.new()
    _ore_slider.min_value = 0.0
    _ore_slider.max_value = 100.0
    _ore_slider.step = 5.0
    _ore_slider.value = 100.0
    _ore_slider.value_changed.connect(_on_ore_slider_changed)
    _ot_vb.add_child(_ore_slider)

    _ore_take_btn = EconomyPixelUiHelper.make_native_btn("取出矿石入包", Vector2(0, 44), 17)
    _ore_take_btn.pressed.connect(_on_take_ore_pressed)
    _ot_vb.add_child(_ore_take_btn)

    # 2. 石板底「矿场调度」按钮区
    var _act_panel: PanelContainer = PanelContainer.new()
    _act_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _act_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _act_panel.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(12.0))
    _right_vb.add_child(_act_panel)

    var _act_vb: VBoxContainer = VBoxContainer.new()
    _act_vb.add_theme_constant_override("separation", 8)
    _act_panel.add_child(_act_vb)

    _act_vb.add_child(EconomyPixelUiHelper.make_label("现场管护与工程", 16, EconomyUiKit.COLOR_ACCENT))

    var _grid: GridContainer = GridContainer.new()
    _grid.columns = 2
    _grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _grid.add_theme_constant_override("h_separation", 8)
    _grid.add_theme_constant_override("v_separation", 8)
    _act_vb.add_child(_grid)

    _add_action_btn(_grid, "workers", "管工人", manage_workers_sign)
    _add_action_btn(_grid, "food", "管粮库", manage_food_sign)
    _add_action_btn(_grid, "tools", "补工具", supply_tools_sign)
    _add_action_btn(_grid, "timber", "补坑木", supply_timber_sign)
    _add_action_btn(_grid, "water", "抽积水", drain_water_sign)
    _add_action_btn(_grid, "deepen", "加深矿井", deepen_mine_sign)
    _add_action_btn(_grid, "manager", "找管事", talk_manager_sign)

    # 顶层飘字反馈层
    _fx_layer = Control.new()
    _fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_fx_layer)


func _add_action_btn(_grid: GridContainer, _key: String, _text: String, _sig: Signal) -> void:
    var _btn: Button = EconomyPixelUiHelper.make_native_btn(_text, Vector2(0, 44), 16)
    _btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _btn.pressed.connect(func():
        EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0001)
        EconomyPixelUiHelper.pop_float(_fx_layer, _btn, _text, 0)
        _sig.emit()
    )
    _grid.add_child(_btn)
    _action_btns[_key] = _btn


func _apply_idle(_hint: String) -> void:
    _active_body.hide()
    _detail_toggle_btn.hide()
    _idle_card.show()
    _idle_hint_lbl.text = _hint if _hint != "" else "矿场空闲，可向管事租用或买断"


func _apply_rich(_data: Dictionary) -> void:
    if bool(_data.get("idle", false)):
        _apply_idle(str(_data.get("idle_hint", "")))
        return
    _idle_card.hide()
    _active_body.show()
    _detail_toggle_btn.show()

    # 1. 警告条
    var _warns: Array = _data.get("warnings", [])
    if _warns.size() > 0:
        var _wtexts: Array = []
        for _w in _warns:
            _wtexts.append(str(_w))
        _warn_lbl.text = "  |  ".join(_wtexts)
        _warn_wrap.show()
    else:
        _warn_wrap.hide()

    # 2. 数值卡
    for _ch in _stat_grid.get_children():
        _ch.queue_free()
    for _s in _data.get("stats", []):
        var _tile: PanelContainer = PanelContainer.new()
        _tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var _dst: StyleBoxTexture = EconomyUiKit.dark_frame_style()
        _dst.content_margin_left = 10.0
        _dst.content_margin_right = 10.0
        _dst.content_margin_top = 5.0
        _dst.content_margin_bottom = 5.0
        _tile.add_theme_stylebox_override("panel", _dst)
        var _hb: HBoxContainer = HBoxContainer.new()
        _hb.add_theme_constant_override("separation", 6)
        _tile.add_child(_hb)
        var _kl: Label = EconomyPixelUiHelper.make_label(str(_s.get("k", "")), 14, EconomyUiKit.COLOR_DIM)
        _hb.add_child(_kl)
        var _vl: Label = EconomyPixelUiHelper.make_label(str(_s.get("v", "")), 15, EconomyPixelUiHelper.color_by_name(str(_s.get("c", "white"))))
        _vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        _hb.add_child(_vl)
        _stat_grid.add_child(_tile)

    # 3. 16-bit 立体进度条（合并 bars + sliders，并同步高亮告急维护按钮）
    for _ch in _gauge_grid.get_children():
        _ch.queue_free()
    var _urgent_tools: bool = false
    var _urgent_water: bool = false
    var _urgent_timber: bool = false
    var _urgent_deepen: bool = false

    for _b in _data.get("bars", []):
        var _lbl_s: String = str(_b.get("label", ""))
        var _val: float = float(_b.get("value", 0.0))
        var _mx: float = maxf(float(_b.get("max", 100.0)), 1.0)
        var _bad_high: bool = bool(_b.get("bad_high", false))
        var _ratio: float = clampf(_val / _mx, 0.0, 1.0)
        _gauge_grid.add_child(_make_gauge_cell(_lbl_s, str(_b.get("text", "")), _ratio, EconomyPixelUiHelper.bar_color(_ratio, _bad_high)))
        if _lbl_s.find("工具") != -1 and _ratio <= 0.35:
            _urgent_tools = true
        elif _lbl_s.find("积水") != -1 and _ratio >= 0.55:
            _urgent_water = true
        elif _lbl_s.find("支撑") != -1 and _ratio <= 0.40:
            _urgent_timber = true
        elif _lbl_s.find("矿量") != -1 and _ratio <= 0.15:
            _urgent_deepen = true

    for _sl in _data.get("sliders", []):
        var _val2: float = float(_sl.get("value", 0.0))
        var _mx2: float = maxf(float(_sl.get("max", 100.0)), 1.0)
        var _ratio2: float = clampf(_val2 / _mx2, 0.0, 1.0)
        var _cname: String = str(_sl.get("c", ""))
        var _col2: Color = EconomyPixelUiHelper.color_by_name(_cname) if _cname != "" else EconomyPixelUiHelper.bar_color(_ratio2, false)
        _gauge_grid.add_child(_make_gauge_cell(str(_sl.get("label", "")), str(_sl.get("text", "")), _ratio2, _col2))

    _set_btn_alert("tools", _urgent_tools, "补工具!")
    _set_btn_alert("water", _urgent_water, "急抽积水!")
    _set_btn_alert("timber", _urgent_timber, "急补坑木!")
    _set_btn_alert("deepen", _urgent_deepen, "可加深!")

    # 4. 状态标签
    for _ch in _chip_row.get_children():
        _ch.queue_free()
    for _c in _data.get("chips", []):
        var _cp: PanelContainer = PanelContainer.new()
        var _cst: StyleBoxTexture = EconomyUiKit.dark_frame_style()
        _cst.content_margin_left = 8.0
        _cst.content_margin_right = 8.0
        _cst.content_margin_top = 3.0
        _cst.content_margin_bottom = 3.0
        _cp.add_theme_stylebox_override("panel", _cst)
        _cp.add_child(EconomyPixelUiHelper.make_label(str(_c.get("text", "")), 13, EconomyPixelUiHelper.color_by_name(str(_c.get("c", "dim")))))
        _chip_row.add_child(_cp)

    _detail_lbl.text = str(_data.get("detail", ""))

    # 5. 取货卡
    if _data.has("ore_stock"):
        var _os: Dictionary = _data.get("ore_stock", {})
        _ore_stock_cache = {
            "copper": float(_os.get("copper", 0.0)),
            "iron": float(_os.get("iron", 0.0)),
            "silver": float(_os.get("silver", 0.0)),
        }
        _ore_take_card.show()
        _ore_slider.value = 100.0
        _update_ore_preview()
    else:
        _ore_take_card.hide()


func _make_gauge_cell(_label: String, _val_text: String, _ratio: float, _color: Color) -> Control:
    var _card: PanelContainer = PanelContainer.new()
    _card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var _st: StyleBoxFlat = StyleBoxFlat.new()
    _st.bg_color = Color(0.14, 0.16, 0.18, 0.72)
    _st.border_width_left = 2
    _st.border_width_top = 2
    _st.border_width_right = 2
    _st.border_width_bottom = 2
    _st.border_color = Color(0.24, 0.28, 0.31, 0.90)
    _st.content_margin_left = 10
    _st.content_margin_right = 10
    _st.content_margin_top = 8
    _st.content_margin_bottom = 8
    _card.add_theme_stylebox_override("panel", _st)

    var _vb: VBoxContainer = VBoxContainer.new()
    _vb.add_theme_constant_override("separation", 6)
    _card.add_child(_vb)
    var _row: HBoxContainer = HBoxContainer.new()
    var _l1: Label = EconomyPixelUiHelper.make_label(_label, 15, EconomyUiKit.COLOR_TEXT)
    _l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _row.add_child(_l1)
    var _l2: Label = EconomyPixelUiHelper.make_label(_val_text, 14, _color)
    _row.add_child(_l2)
    _vb.add_child(_row)
    var _bar: Dictionary = EconomyPixelUiHelper.make_beveled_bar(_ratio, _color, 18.0)
    _vb.add_child(_bar["wrap"])
    return _card


func _set_btn_alert(_key: String, _urgent: bool, _urgent_text: String) -> void:
    if not _action_btns.has(_key):
        return
    var _btn: Button = _action_btns[_key]
    var _defaults: Dictionary = {
        "tools": "补工具",
        "water": "抽积水",
        "timber": "补坑木",
        "deepen": "加深矿井",
    }
    _btn.text = _urgent_text if _urgent else str(_defaults.get(_key, _btn.text))
    _btn.modulate = Color(1.18, 0.86, 0.78, 1.0) if _urgent else Color.WHITE


func _on_quick_pct(_pct: int) -> void:
    EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
    _ore_slider.value = float(_pct)
    EconomyPixelUiHelper.punch(_ore_pct_lbl, 1.24, 0.16)


func _on_ore_slider_changed(_v: float) -> void:
    _ore_pct_lbl.text = "%d%%" % int(_v)
    _update_ore_preview()


func _update_ore_preview() -> void:
    var _ratio: float = clampf(_ore_slider.value / 100.0, 0.0, 1.0)
    var _iron: int = int(float(_ore_stock_cache.get("iron", 0.0)) * _ratio)
    var _copper: int = int(float(_ore_stock_cache.get("copper", 0.0)) * _ratio)
    var _silver: int = int(float(_ore_stock_cache.get("silver", 0.0)) * _ratio)
    var _total: int = _iron + _copper + _silver

    for _ch in _ore_counts_row.get_children():
        _ch.queue_free()
    for _pair in [[ICON_IRON, _iron], [ICON_COPPER, _copper], [ICON_SILVER, _silver]]:
        var _hb: HBoxContainer = HBoxContainer.new()
        _hb.add_theme_constant_override("separation", 4)
        _hb.add_child(EconomyUiKit.make_icon(_pair[0], Vector2(28, 28)))
        var _cl: Label = EconomyPixelUiHelper.make_label("×%d" % int(_pair[1]), 17, Color(0.24, 0.15, 0.11, 1.0) if int(_pair[1]) > 0 else Color(0.54, 0.46, 0.38, 1.0), false)
        _hb.add_child(_cl)
        _ore_counts_row.add_child(_hb)

    _ore_take_btn.disabled = (_total <= 0)
    _ore_take_btn.text = "取出矿石 (%d)" % _total if _total > 0 else "暂无整矿可取"
    _ore_take_btn.modulate = Color(1.12, 1.04, 0.80, 1.0) if _total > 0 else Color(0.82, 0.80, 0.78, 1.0)

    for _pct in _ore_quick_btns.keys():
        var _qb: Button = _ore_quick_btns[_pct]
        _qb.modulate = Color(1.14, 1.03, 0.78, 1.0) if int(_ore_slider.value) == int(_pct) else Color(0.84, 0.82, 0.78, 1.0)


func _on_take_ore_pressed() -> void:
    var _ratio: float = clampf(_ore_slider.value / 100.0, 0.0, 1.0)
    var _tot: int = int(float(_ore_stock_cache.get("iron", 0.0)) * _ratio) + int(float(_ore_stock_cache.get("copper", 0.0)) * _ratio) + int(float(_ore_stock_cache.get("silver", 0.0)) * _ratio)
    EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    EconomyPixelUiHelper.punch(_ore_counts_row, 1.16, 0.20)
    EconomyPixelUiHelper.pop_float(_fx_layer, _ore_take_btn, "取出矿石 +%d!" % _tot, 1, Vector2(0, -24))
    take_ore_confirm_sign.emit(_ratio)


func _on_toggle_detail() -> void:
    EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
    _detail_expanded = not _detail_expanded
    _detail_panel.visible = _detail_expanded and _detail_lbl.text != ""
    _detail_toggle_btn.text = "收起" if _detail_expanded else "? 详情"
