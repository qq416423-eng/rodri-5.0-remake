# MOD: 采矿场经营界面（原生像素双栏 + 三段式演进玩法版）
# 完整兼容 MWorldScene 全部 9 条原有信号 + 新增 4 条托管/风口信号，兼容 update_status() / update_data()：
#   - 100% 复用 EconomyUiKit 原版铆钉皮框/石板灰卡/米色羊皮纸/米色浮雕按钮 + 原版矿石与小图标
#   - 顶部「金色风口横幅 + 一键趁势赶工 + 商队快售」：窗口期博弈一眼看懂
#   - 中部「三段式托管栏」（手动 / 防停产 / 工头 20/日 / 全托管 35/日）：一句白话说明 + 拍板提醒
#   - 双栏「现场看板 + 收货调度台」：25%/50%/75%/全部快选 + 细调滑条 + Q弹反馈/飘字/音效
extends Control

# 原有 9 条信号（完整保留）
signal close_page_sign
signal manage_workers_sign
signal manage_food_sign
signal take_ore_confirm_sign(ratio: float)
signal supply_tools_sign
signal deepen_mine_sign
signal drain_water_sign
signal supply_timber_sign
signal talk_manager_sign

# 新增 4 条三段式演进玩法信号
signal sprint_requested
signal quick_sell_requested
signal auto_mode_changed(mode: String)
signal reserve_toggle_requested(enabled: bool)

const ICON_IRON: Texture2D = preload("res://resource/bs/soldierPart/commodity/cover/commodity_0001.png")
const ICON_COPPER: Texture2D = preload("res://resource/bs/soldierPart/commodity/cover/commodity_0002.png")
const ICON_SILVER: Texture2D = preload("res://resource/bs/soldierPart/commodity/cover/commodity_0003.png")
const ICON_WARN: Texture2D = preload("res://resource/icon/smallIcon/message_warn_icon_24.png")
const ICON_STAR: Texture2D = preload("res://resource/icon/smallIcon/star_icon_14_03.png")

var _fx_layer: Control = null
var _active_wrap: VBoxContainer = null
var _active_body: Control = null
var _idle_card: PanelContainer = null
var _idle_hint_lbl: Label = null

# 风口横幅 + 赶工/快售
var _windfall_banner: PanelContainer = null
var _windfall_title_lbl: Label = null
var _windfall_desc_lbl: Label = null
var _sprint_btn: Button = null
var _quick_sell_btn: Button = null

# 三段式托管栏
var _auto_bar: PanelContainer = null
var _auto_hint_lbl: Label = null
var _mode_btns: Dictionary = {}        # "manual"/"foreman"/"full" -> Button
var _reserve_btn: Button = null
var _auto_state_cache: Dictionary = {}

# 左栏状态看板
var _warn_wrap: PanelContainer = null
var _warn_lbl: Label = null
var _stat_grid: GridContainer = null
var _gauge_grid: GridContainer = null
var _chip_row: HFlowContainer = null
var _detail_toggle_btn: Button = null
var _status_scroll: ScrollContainer
var _detail_panel: PanelContainer = null
var _detail_lbl: Label = null
var _detail_expanded: bool = false

# 右栏取货与调度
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
    _detail_expanded = false
    _detail_panel.hide()
    _detail_toggle_btn.text = "看详情"
    _status_scroll.scroll_vertical = 0
    visible = true


func hide_interface() -> void:
    visible = false


func update_data(_data) -> void:
    update_status(_data)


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
    _panel.offset_left = -575.0
    _panel.offset_right = 575.0
    _panel.offset_top = -345.0
    _panel.offset_bottom = 345.0
    _panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _fst: StyleBoxTexture = EconomyUiKit.frame_style()
    _fst.content_margin_left = 22.0
    _fst.content_margin_right = 22.0
    _fst.content_margin_top = 14.0
    _fst.content_margin_bottom = 14.0
    _panel.add_theme_stylebox_override("panel", _fst)
    add_child(_panel)

    var _root_vb: VBoxContainer = VBoxContainer.new()
    _root_vb.clip_contents = true
    _root_vb.add_theme_constant_override("separation", 8)
    _panel.add_child(_root_vb)

    # 顶栏
    var _top: HBoxContainer = HBoxContainer.new()
    _top.add_theme_constant_override("separation", 10)
    _root_vb.add_child(_top)

    _top.add_child(EconomyUiKit.make_icon(ICON_IRON, Vector2(28, 28)))
    var _title: Label = EconomyPixelUiHelper.make_label("主矿场 · 井下调度", 22, EconomyUiKit.COLOR_ACCENT)
    _title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _top.add_child(_title)

    _detail_toggle_btn = EconomyPixelUiHelper.make_native_btn("看详情", Vector2(96, 42), 16)
    _detail_toggle_btn.pressed.connect(_on_toggle_detail)
    _top.add_child(_detail_toggle_btn)

    var _close_btn: Button = EconomyPixelUiHelper.make_native_btn("关闭", Vector2(86, 42), 16)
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

    # 运行态主容器（风口横幅 + 托管栏 + 双栏内容）
    _active_wrap = VBoxContainer.new()
    _active_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _active_wrap.add_theme_constant_override("separation", 8)
    _root_vb.add_child(_active_wrap)

    # === 顶部：金色风口横幅 + 趁势赶工 + 商队快售 ===
    _windfall_banner = PanelContainer.new()
    _windfall_banner.name = "MineWindfallBanner"
    _windfall_banner.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _wf_st: StyleBoxTexture = EconomyUiKit.paper_style()
    _wf_st.content_margin_left = 14.0
    _wf_st.content_margin_right = 14.0
    _wf_st.content_margin_top = 8.0
    _wf_st.content_margin_bottom = 8.0
    _windfall_banner.add_theme_stylebox_override("panel", _wf_st)
    _active_wrap.add_child(_windfall_banner)

    var _wf_hb: HBoxContainer = HBoxContainer.new()
    _wf_hb.add_theme_constant_override("separation", 10)
    _windfall_banner.add_child(_wf_hb)

    _wf_hb.add_child(EconomyUiKit.make_icon(ICON_STAR, Vector2(26, 26)))

    var _wf_text_vb: VBoxContainer = VBoxContainer.new()
    _wf_text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _wf_text_vb.add_theme_constant_override("separation", 2)
    _wf_hb.add_child(_wf_text_vb)

    _windfall_title_lbl = EconomyPixelUiHelper.make_label("正常生产", 16, Color(0.32, 0.17, 0.08, 1.0), false)
    _wf_text_vb.add_child(_windfall_title_lbl)

    _windfall_desc_lbl = EconomyPixelUiHelper.make_label("赶工能提高产量，也会加快工具损耗。", 15, Color(0.38, 0.24, 0.14, 1.0), false)
    _windfall_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _wf_text_vb.add_child(_windfall_desc_lbl)

    _sprint_btn = EconomyPixelUiHelper.make_native_btn("趁势赶工 120金", Vector2(165, 46), 16)
    _sprint_btn.pressed.connect(_on_sprint_pressed)
    _wf_hb.add_child(_sprint_btn)

    _quick_sell_btn = EconomyPixelUiHelper.make_native_btn("全卖 (原价80%)", Vector2(230, 46), 16)
    _quick_sell_btn.pressed.connect(_on_quick_sell_pressed)
    _wf_hb.add_child(_quick_sell_btn)

    # === 中部：三段式托管栏 ===
    _auto_bar = PanelContainer.new()
    _auto_bar.name = "MineAutoBar"
    _auto_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _ab_st: StyleBoxTexture = EconomyUiKit.dark_frame_style()
    _ab_st.content_margin_left = 12.0
    _ab_st.content_margin_right = 12.0
    _ab_st.content_margin_top = 6.0
    _ab_st.content_margin_bottom = 6.0
    _auto_bar.add_theme_stylebox_override("panel", _ab_st)
    _active_wrap.add_child(_auto_bar)

    var _ab_vb: VBoxContainer = VBoxContainer.new()
    _ab_vb.add_theme_constant_override("separation", 4)
    _auto_bar.add_child(_ab_vb)

    var _ab_row: HBoxContainer = HBoxContainer.new()
    _ab_row.add_theme_constant_override("separation", 8)
    _ab_vb.add_child(_ab_row)

    var _ab_lbl: Label = EconomyPixelUiHelper.make_label("托管模式", 14, EconomyUiKit.COLOR_ACCENT)
    _ab_row.add_child(_ab_lbl)

    var _btn_manual: Button = EconomyPixelUiHelper.make_native_btn("手动", Vector2(90, 42), 16)
    _btn_manual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _btn_manual.pressed.connect(_on_mode_btn_pressed.bind(EconomyFacilityAutoUtils.MODE_MANUAL))
    _ab_row.add_child(_btn_manual)
    _mode_btns[EconomyFacilityAutoUtils.MODE_MANUAL] = _btn_manual

    _reserve_btn = EconomyPixelUiHelper.make_native_btn("防停产:关", Vector2(118, 42), 16)
    _reserve_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _reserve_btn.pressed.connect(_on_reserve_toggle_pressed)
    _ab_row.add_child(_reserve_btn)

    var _btn_foreman: Button = EconomyPixelUiHelper.make_native_btn("工头 20/日", Vector2(120, 42), 16)
    _btn_foreman.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _btn_foreman.pressed.connect(_on_mode_btn_pressed.bind(EconomyFacilityAutoUtils.MODE_FOREMAN))
    _ab_row.add_child(_btn_foreman)
    _mode_btns[EconomyFacilityAutoUtils.MODE_FOREMAN] = _btn_foreman

    var _btn_full: Button = EconomyPixelUiHelper.make_native_btn("全托管 35/日", Vector2(132, 42), 16)
    _btn_full.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _btn_full.pressed.connect(_on_mode_btn_pressed.bind(EconomyFacilityAutoUtils.MODE_FULL))
    _ab_row.add_child(_btn_full)
    _mode_btns[EconomyFacilityAutoUtils.MODE_FULL] = _btn_full

    _auto_hint_lbl = EconomyPixelUiHelper.make_label("手动精玩：亲手维护最省钱，开启「防停产」可在告急时自动急购(115%)防停工", 15, Color(0.96, 0.91, 0.78, 1.0))
    _auto_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _ab_vb.add_child(_auto_hint_lbl)

    # 双栏主内容区
    _active_body = HBoxContainer.new()
    _active_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    (_active_body as HBoxContainer).add_theme_constant_override("separation", 12)
    _active_wrap.add_child(_active_body)

    # === 左栏 (60%): 现场看板 ===
    var _left_panel: PanelContainer = PanelContainer.new()
    _left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _left_panel.size_flags_stretch_ratio = 1.45
    _left_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _left_panel.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(10.0))
    _active_body.add_child(_left_panel)

    var _left_vb: VBoxContainer = VBoxContainer.new()
    _left_vb.add_theme_constant_override("separation", 6)
    _status_scroll = EconomyPixelUiHelper.facility_scroll(_left_panel, _left_vb)

    # 预警红条（仅告警时显示）
    _warn_wrap = PanelContainer.new()
    _warn_wrap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _warn_wrap.add_theme_stylebox_override("panel", EconomyPixelUiHelper.red_frame_style(6.0))
    _warn_wrap.hide()
    _left_vb.add_child(_warn_wrap)

    var _warn_hb: HBoxContainer = HBoxContainer.new()
    _warn_hb.add_theme_constant_override("separation", 8)
    _warn_wrap.add_child(_warn_hb)
    _warn_hb.add_child(EconomyUiKit.make_icon(ICON_WARN, Vector2(18, 18)))
    _warn_lbl = EconomyPixelUiHelper.make_label("", 14, Color(1.0, 0.94, 0.88, 1.0))
    _warn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _warn_hb.add_child(_warn_lbl)

    # 关键数值 2 列网格
    _stat_grid = GridContainer.new()
    _stat_grid.columns = 2
    _stat_grid.add_theme_constant_override("h_separation", 8)
    _stat_grid.add_theme_constant_override("v_separation", 5)
    _left_vb.add_child(_stat_grid)

    # 16-bit 立体进度条 2 列网格（矿量/耐久/士气/坑木/积水/镇压一屏全览）
    _gauge_grid = GridContainer.new()
    _gauge_grid.columns = 2
    _gauge_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _gauge_grid.add_theme_constant_override("h_separation", 8)
    _gauge_grid.add_theme_constant_override("v_separation", 6)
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

    _detail_lbl = EconomyPixelUiHelper.make_label("", 15, EconomyUiKit.COLOR_TEXT)
    _detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _detail_panel.add_child(_detail_lbl)

    # === 右栏 (40%): 羊皮纸取货台 + 调度按钮组 ===
    var _right_vb: VBoxContainer = VBoxContainer.new()
    _right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _right_vb.size_flags_stretch_ratio = 1.0
    _right_vb.add_theme_constant_override("separation", 8)
    _active_body.add_child(_right_vb)

    # 1. 米色羊皮纸「矿仓取货」卡
    _ore_take_card = PanelContainer.new()
    _ore_take_card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var _pst: StyleBoxTexture = EconomyUiKit.paper_style()
    _pst.content_margin_left = 14.0
    _pst.content_margin_right = 14.0
    _pst.content_margin_top = 10.0
    _pst.content_margin_bottom = 10.0
    _ore_take_card.add_theme_stylebox_override("panel", _pst)
    _right_vb.add_child(_ore_take_card)

    var _ot_vb: VBoxContainer = VBoxContainer.new()
    _ot_vb.add_theme_constant_override("separation", 6)
    _ore_take_card.add_child(_ot_vb)

    var _ot_hdr: HBoxContainer = HBoxContainer.new()
    var _ot_title: Label = EconomyPixelUiHelper.make_label("矿仓提货", 17, Color(0.24, 0.15, 0.11, 1.0), false)
    _ot_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _ot_hdr.add_child(_ot_title)
    _ore_pct_lbl = EconomyPixelUiHelper.make_label("100%", 17, Color(0.56, 0.24, 0.12, 1.0), false)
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
        var _qb: Button = EconomyPixelUiHelper.make_native_btn("全部" if _pct == 100 else "%d%%" % _pct, Vector2(0, 40), 15)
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

    _ore_take_btn = EconomyPixelUiHelper.make_native_btn("取出矿石入包", Vector2(0, 44), 16)
    _ore_take_btn.pressed.connect(_on_take_ore_pressed)
    _ot_vb.add_child(_ore_take_btn)

    # 2. 石板底「矿场调度」按钮区
    var _act_panel: PanelContainer = PanelContainer.new()
    _act_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _act_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _act_panel.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(10.0))
    _right_vb.add_child(_act_panel)

    var _act_vb: VBoxContainer = VBoxContainer.new()
    _act_vb.add_theme_constant_override("separation", 6)
    _act_panel.add_child(_act_vb)

    _act_vb.add_child(EconomyPixelUiHelper.make_label("矿场管理", 15, EconomyUiKit.COLOR_ACCENT))

    var _grid: GridContainer = GridContainer.new()
    _grid.columns = 2
    _grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _grid.add_theme_constant_override("h_separation", 8)
    _grid.add_theme_constant_override("v_separation", 6)
    _act_vb.add_child(_grid)

    _add_action_btn(_grid, "workers", "管理工人", manage_workers_sign)
    _add_action_btn(_grid, "food", "管理粮库", manage_food_sign)
    _add_action_btn(_grid, "tools", "补给工具", supply_tools_sign)
    _add_action_btn(_grid, "timber", "补充支撑木", supply_timber_sign)
    _add_action_btn(_grid, "water", "排水", drain_water_sign)
    _add_action_btn(_grid, "deepen", "加深矿井", deepen_mine_sign)
    _add_action_btn(_grid, "manager", "找管事", talk_manager_sign)

    # 顶层飘字反馈层
    _fx_layer = Control.new()
    _fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_fx_layer)


func _add_action_btn(_grid: GridContainer, _key: String, _text: String, _sig: Signal) -> void:
    var _btn: Button = EconomyPixelUiHelper.make_native_btn(_text, Vector2(0, 40), 16)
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
    _active_wrap.hide()
    _detail_toggle_btn.hide()
    _idle_card.show()
    _idle_hint_lbl.text = _hint if _hint != "" else "矿场空闲，可向管事租用或买断"


func _apply_rich(_data: Dictionary) -> void:
    if bool(_data.get("idle", false)):
        _apply_idle(str(_data.get("idle_hint", "")))
        return
    _idle_card.hide()
    _active_wrap.show()
    _detail_toggle_btn.show()

    # 0. 读取或自动补全 auto_state，确保旧调用绝不崩溃
    var _ore_stock_in: Dictionary = {}
    if _data.has("ore_stock") and _data.get("ore_stock") is Dictionary:
        _ore_stock_in = _data.get("ore_stock", {})
    var _auto: Dictionary = {}
    if _data.has("auto_state") and _data.get("auto_state") is Dictionary:
        _auto = _data.get("auto_state", {})
    else:
        _auto = EconomyFacilityAutoUtils.get_ui_snapshot(
            EconomyFacilityAutoUtils.FACILITY_MINE,
            bool(_data.get("owned", false)),
            int(_data.get("capacity", 0)),
            _ore_stock_in
        )
    _apply_auto_state(_auto)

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
        _ch.hide()
        _ch.queue_free()
    for _s in _data.get("stats", []):
        var _tile: PanelContainer = PanelContainer.new()
        _tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var _dst: StyleBoxTexture = EconomyUiKit.dark_frame_style()
        _dst.content_margin_left = 10.0
        _dst.content_margin_right = 10.0
        _dst.content_margin_top = 4.0
        _dst.content_margin_bottom = 4.0
        _tile.add_theme_stylebox_override("panel", _dst)
        var _hb: HBoxContainer = HBoxContainer.new()
        _hb.add_theme_constant_override("separation", 6)
        _tile.add_child(_hb)
        var _kl: Label = EconomyPixelUiHelper.make_label(str(_s.get("k", "")), 14, EconomyUiKit.COLOR_DIM)
        _hb.add_child(_kl)
        var _vl: Label = EconomyPixelUiHelper.make_label(str(_s.get("v", "")), 14, EconomyPixelUiHelper.color_by_name(str(_s.get("c", "white"))))
        _vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        _vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        _hb.add_child(_vl)
        _stat_grid.add_child(_tile)

    # 3. 16-bit 立体进度条（合并 bars + sliders，并同步高亮告急维护按钮）
    for _ch in _gauge_grid.get_children():
        _ch.hide()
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

    _set_btn_alert("tools", _urgent_tools, "补给工具 !")
    _set_btn_alert("water", _urgent_water, "排水 !")
    _set_btn_alert("timber", _urgent_timber, "补充支撑木 !")
    _set_btn_alert("deepen", _urgent_deepen, "可加深!")

    # 4. 状态标签
    for _ch in _chip_row.get_children():
        _ch.hide()
        _ch.queue_free()
    for _c in _data.get("chips", []):
        var _cp: PanelContainer = PanelContainer.new()
        var _cst: StyleBoxTexture = EconomyUiKit.dark_frame_style()
        _cst.content_margin_left = 8.0
        _cst.content_margin_right = 8.0
        _cst.content_margin_top = 2.0
        _cst.content_margin_bottom = 2.0
        _cp.add_theme_stylebox_override("panel", _cst)
        _cp.add_child(EconomyPixelUiHelper.make_label(str(_c.get("text", "")), 12, EconomyPixelUiHelper.color_by_name(str(_c.get("c", "dim")))))
        _chip_row.add_child(_cp)

    _detail_lbl.text = str(_data.get("detail", ""))
    _detail_toggle_btn.visible = not _detail_lbl.text.is_empty()
    _detail_panel.visible = _detail_expanded and _detail_toggle_btn.visible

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


func _apply_auto_state(_auto: Dictionary) -> void:
    _auto_state_cache = _auto.duplicate(true)
    var _win_id: String = str(_auto.get("window_id", ""))
    var _win_name: String = str(_auto.get("window_name", ""))
    var _win_desc: String = str(_auto.get("window_desc", ""))
    var _win_days: int = int(_auto.get("window_days_left", 0))
    var _win_cd: int = int(_auto.get("window_cooldown", 0))
    var _sprint_days: int = int(_auto.get("sprint_days_left", 0))
    var _sprint_cost: int = int(_auto.get("sprint_cost", EconomyFacilityAutoUtils.SPRINT_COST))
    var _qs_rate_pct: int = int(round(float(_auto.get("quick_sell_rate", 0.80)) * 100.0))
    var _qs_payout: int = int(_auto.get("quick_sell_payout", 0))
    var _qs_units: int = int(_auto.get("quick_sell_units", 0))

    # 金色风口横幅渲染
    if _win_id != "":
        _windfall_banner.modulate = Color(1.06, 1.01, 0.88, 1.0)
        _windfall_title_lbl.text = "今日机会 · %s（剩%d天）" % [_win_name, _win_days]
        var _sub: String = _win_desc
        if _sprint_days > 0:
            _sub += "  |  赶工中（剩%d天 · 增产50%%，工具多耗35%%）" % _sprint_days
        else:
            _sub += "  |  赶工增产50%，工具多耗35%"
        _windfall_desc_lbl.text = _sub
    else:
        _windfall_banner.modulate = Color(0.92, 0.90, 0.86, 1.0)
        _windfall_title_lbl.text = "现场平稳 · 新机会约在 %d 天后" % maxi(_win_cd, 1)
        if _sprint_days > 0:
            _windfall_desc_lbl.text = "赶工中（剩%d天 · 增产30%%，工具多耗35%%）" % _sprint_days
        else:
            _windfall_desc_lbl.text = "赶工增产30%，工具多耗35%。等有机会时赶工可增产50%。"

    # 趁势赶工按钮
    if _sprint_days > 0:
        _sprint_btn.disabled = true
        _sprint_btn.text = "赶工中 剩%d天" % _sprint_days
        _sprint_btn.modulate = Color(1.08, 0.98, 0.72, 1.0)
    else:
        _sprint_btn.disabled = false
        _sprint_btn.text = "赶工3天  %d金" % _sprint_cost
        _sprint_btn.modulate = Color(1.18, 1.05, 0.74, 1.0) if _win_id != "" else Color.WHITE

    # 商队快售按钮
    _quick_sell_btn.disabled = (_qs_units <= 0)
    if _qs_units > 0:
        _quick_sell_btn.text = "全卖 +%d金 (原价%d%%)" % [_qs_payout, _qs_rate_pct]
        _quick_sell_btn.modulate = Color(1.18, 1.05, 0.72, 1.0) if _qs_rate_pct >= 90 else Color(1.06, 1.02, 0.90, 1.0)
    else:
        _quick_sell_btn.text = "暂无整件可卖"
        _quick_sell_btn.modulate = Color(0.84, 0.82, 0.80, 1.0)

    # 三段式托管按钮高亮与锁状态
    var _mode: String = str(_auto.get("mode", EconomyFacilityAutoUtils.MODE_MANUAL))
    var _reserve_on: bool = bool(_auto.get("reserve_auto_repair", false))
    var _foreman_ok: bool = bool(_auto.get("foreman_unlocked", false))
    var _full_ok: bool = bool(_auto.get("full_unlocked", false))

    var _b_manual: Button = _mode_btns[EconomyFacilityAutoUtils.MODE_MANUAL]
    var _b_foreman: Button = _mode_btns[EconomyFacilityAutoUtils.MODE_FOREMAN]
    var _b_full: Button = _mode_btns[EconomyFacilityAutoUtils.MODE_FULL]

    _b_manual.text = "● 手动" if _mode == EconomyFacilityAutoUtils.MODE_MANUAL else "手动(接管)"
    _b_manual.modulate = Color(1.16, 1.04, 0.76, 1.0) if _mode == EconomyFacilityAutoUtils.MODE_MANUAL else Color(0.86, 0.85, 0.82, 1.0)

    _reserve_btn.visible = _mode == EconomyFacilityAutoUtils.MODE_MANUAL
    _reserve_btn.text = "自动维护  开" if _reserve_on else "自动维护  关"
    _reserve_btn.modulate = Color(0.88, 1.14, 0.88, 1.0) if _reserve_on else Color(0.84, 0.84, 0.82, 1.0)

    _b_foreman.text = ("● 工头 20/日" if _mode == EconomyFacilityAutoUtils.MODE_FOREMAN else "工头 20/日") if _foreman_ok else "锁·工头 20/日"
    _b_foreman.modulate = Color(1.16, 1.04, 0.76, 1.0) if _mode == EconomyFacilityAutoUtils.MODE_FOREMAN else (Color.WHITE if _foreman_ok else Color(0.72, 0.72, 0.72, 1.0))

    _b_full.text = ("● 全托管 35/日" if _mode == EconomyFacilityAutoUtils.MODE_FULL else "全托管 35/日") if _full_ok else "锁·全托管 35/日"
    _b_full.modulate = Color(1.16, 1.04, 0.76, 1.0) if _mode == EconomyFacilityAutoUtils.MODE_FULL else (Color.WHITE if _full_ok else Color(0.72, 0.72, 0.72, 1.0))

    # 白话说明或工头拍板提醒
    var _pending: String = str(_auto.get("pending_decision", ""))
    var _pending_txt: String = str(_auto.get("pending_decision_text", ""))
    if _pending != "" and _pending_txt != "":
        _auto_hint_lbl.text = "★ " + _pending_txt
        _auto_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    else:
        _auto_hint_lbl.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78, 1.0))
        _auto_hint_lbl.text = EconomyPixelUiHelper.facility_hint(_auto, true)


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
    _st.content_margin_left = 8
    _st.content_margin_right = 8
    _st.content_margin_top = 6
    _st.content_margin_bottom = 6
    _card.add_theme_stylebox_override("panel", _st)

    var _vb: VBoxContainer = VBoxContainer.new()
    _vb.add_theme_constant_override("separation", 5)
    _card.add_child(_vb)
    var _row: HBoxContainer = HBoxContainer.new()
    var _l1: Label = EconomyPixelUiHelper.make_label(_label, 14, EconomyUiKit.COLOR_TEXT)
    _row.add_child(_l1)
    var _l2: Label = EconomyPixelUiHelper.make_label(_val_text, 13, _color)
    _l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _row.add_child(_l2)
    _vb.add_child(_row)
    var _bar: Dictionary = EconomyPixelUiHelper.make_beveled_bar(_ratio, _color, 16.0)
    _vb.add_child(_bar["wrap"])
    return _card


func _set_btn_alert(_key: String, _urgent: bool, _urgent_text: String) -> void:
    if not _action_btns.has(_key):
        return
    var _btn: Button = _action_btns[_key]
    var _defaults: Dictionary = {
        "tools": "补给工具",
        "water": "排水",
        "timber": "补充支撑木",
        "deepen": "加深矿井",
    }
    _btn.text = _urgent_text if _urgent else str(_defaults.get(_key, _btn.text))
    _btn.modulate = Color(1.18, 0.86, 0.78, 1.0) if _urgent else Color.WHITE


func _on_sprint_pressed() -> void:
    sprint_requested.emit()


func _on_quick_sell_pressed() -> void:
    quick_sell_requested.emit()


func _on_mode_btn_pressed(_mode: String) -> void:
    var _btn: Button = _mode_btns.get(_mode)
    if _mode == EconomyFacilityAutoUtils.MODE_FOREMAN and not bool(_auto_state_cache.get("foreman_unlocked", false)):
        var _reason: String = str(_auto_state_cache.get("foreman_lock_reason", "尚未解锁工头代管"))
        EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
        EconomyPixelUiHelper.pop_float(_fx_layer, _btn, _reason, -1, Vector2(0, -18))
        _auto_hint_lbl.text = "未解锁工头：" + _reason
        _auto_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
        return
    if _mode == EconomyFacilityAutoUtils.MODE_FULL and not bool(_auto_state_cache.get("full_unlocked", false)):
        var _reason2: String = str(_auto_state_cache.get("full_lock_reason", "尚未解锁全权托管"))
        EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
        EconomyPixelUiHelper.pop_float(_fx_layer, _btn, _reason2, -1, Vector2(0, -18))
        _auto_hint_lbl.text = "未解锁全托管：" + _reason2
        _auto_hint_lbl.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
        return
    auto_mode_changed.emit(_mode)


func show_auto_action_result(_action: String, _ok: bool, _message: String) -> void:
    var _button: Button = _mode_btns.get(_action)
    if _action == "sprint":
        _button = _sprint_btn
        if _ok:
            EconomyPixelUiHelper.punch(_windfall_banner, 1.05, 0.18)
            EconomyPixelUiHelper.flash(_windfall_banner, Color(1.22, 1.12, 0.78, 1.0))
    elif _action == "quick_sell":
        _button = _quick_sell_btn
    elif _ok:
        EconomyPixelUiHelper.flash(_auto_bar, Color(1.14, 1.08, 0.86, 1.0))
    if _button != null:
        EconomyPixelUiHelper.show_action_result(_fx_layer, _button, _ok, _message, _action == "sprint" or _action == "quick_sell")


func _on_reserve_toggle_pressed() -> void:
    var _next: bool = not bool(_auto_state_cache.get("reserve_auto_repair", false))
    EconomyPixelUiHelper.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
    EconomyPixelUiHelper.punch(_reserve_btn, 1.12, 0.16)
    EconomyPixelUiHelper.pop_float(_fx_layer, _reserve_btn, "自动维护已开启" if _next else "自动维护已关闭", 1 if _next else 0, Vector2(0, -18))
    reserve_toggle_requested.emit(_next)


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
        _ch.hide()
        _ch.queue_free()
    for _pair in [[ICON_IRON, _iron], [ICON_COPPER, _copper], [ICON_SILVER, _silver]]:
        var _hb: HBoxContainer = HBoxContainer.new()
        _hb.add_theme_constant_override("separation", 4)
        _hb.add_child(EconomyUiKit.make_icon(_pair[0], Vector2(26, 26)))
        var _cl: Label = EconomyPixelUiHelper.make_label("×%d" % int(_pair[1]), 16, Color(0.24, 0.15, 0.11, 1.0) if int(_pair[1]) > 0 else Color(0.54, 0.46, 0.38, 1.0), false)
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
    _detail_toggle_btn.text = "收起" if _detail_expanded else "看详情"
    if _detail_expanded:
        await get_tree().process_frame
        if is_inside_tree() and _detail_panel.visible:
            _status_scroll.ensure_control_visible(_detail_panel)
    else:
        _status_scroll.scroll_vertical = 0
