# 经营支柱 M4 行商 2.0（v2）：共享事件抉择卡 + 右上角紧凑商路状态条
#
# 挂在 MWorldScene 的 CanvasLayer/InterfaceRoot 下（与原版二级界面同层，不被隐藏/遮挡）。
# process_mode = PROCESS_MODE_ALWAYS；严格遵守 EconomyEventUtils.is_world_idle_for_event()，
# 仅在持有 _owned_pause 且世界确实空闲时调用 mworld.stop()/run()，绝不破坏其他界面的暂停态。
class_name EconomyRoadEventInterface
extends Control

signal event_resolved(_result: Dictionary)

const COLOR_AMBER: Color = Color(0.92, 0.72, 0.30, 1.0)
const COLOR_INK: Color = Color(0.14, 0.10, 0.08, 1.0)

var _overlay: Control = null
var _panel: PanelContainer = null
var _banner_rect: TextureRect = null
var _category_label: Label = null
var _title_label: Label = null
var _sub_label: Label = null
var _desc_label: Label = null
var _choice_box: VBoxContainer = null
var _defer_btn: Button = null
var _queue_label: Label = null
var _result_box: VBoxContainer = null
var _result_label: Label = null
var _ok_btn: Button = null

# 右上角安全槽位（在 MainMenuButton y=16..124 正下方，y=136..178，不压中间 Tip）
var _deferred_pill: Button = null
var _hud_status_panel: PanelContainer = null
var _hud_risk_label: Label = null
var _hud_sub_label: Label = null

var _owned_pause: bool = false
var _showing_result: bool = false
var _shown_event_id: String = ""
var _hud_sync_accum: float = 0.0


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _build_ui()
    _sync_state(true)


static func _load_tex(_path: String) -> Texture2D:
    if not StringUtils.is_empty(_path) and ResourceLoader.exists(_path):
        return load(_path) as Texture2D
    return null


func _apply_top_right_slot(_ctrl: Control, _width: float, _height: float) -> void:
    _ctrl.anchor_left = 1.0
    _ctrl.anchor_right = 1.0
    _ctrl.anchor_top = 0.0
    _ctrl.anchor_bottom = 0.0
    _ctrl.offset_right = -16.0
    _ctrl.offset_left = -16.0 - _width
    _ctrl.offset_top = 136.0
    _ctrl.offset_bottom = 136.0 + _height


func _build_ui() -> void:
    # 1a. 「稍后处理」紧凑浮标（右上角安全位）
    _deferred_pill = Button.new()
    _deferred_pill.name = "DeferredRoadEventButton"
    _deferred_pill.text = EconomyTrade2Constants.BTN_OPEN_DEFERRED
    _apply_top_right_slot(_deferred_pill, 196.0, 40.0)
    EconomyUiKit.apply_button_style(_deferred_pill)
    _deferred_pill.add_theme_font_size_override("font_size", 13)
    _deferred_pill.pressed.connect(_on_reopen_deferred_pressed)
    _deferred_pill.hide()
    add_child(_deferred_pill)

    # 1b. 平时携货/有风声时的右上角微型指示条
    _hud_status_panel = PanelContainer.new()
    _hud_status_panel.name = "TradeHudStatusPanel"
    _hud_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _hud_status_panel.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(6.0))
    _apply_top_right_slot(_hud_status_panel, 206.0, 38.0)
    var _hhb: HBoxContainer = HBoxContainer.new()
    _hhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _hhb.alignment = BoxContainer.ALIGNMENT_CENTER
    _hhb.add_theme_constant_override("separation", 6)
    _hud_status_panel.add_child(_hhb)
    _hhb.add_child(EconomyUiKit.make_icon(_load_tex(EconomyTrade2Constants.ICON_RISK), Vector2(20, 20)))
    _hud_risk_label = Label.new()
    _hud_risk_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _hud_risk_label.add_theme_font_size_override("font_size", 13)
    _hhb.add_child(_hud_risk_label)
    _hud_sub_label = Label.new()
    _hud_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _hud_sub_label.add_theme_font_size_override("font_size", 12)
    _hud_sub_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _hhb.add_child(_hud_sub_label)
    _hud_status_panel.hide()
    add_child(_hud_status_panel)

    # 2. 事件弹窗遮罩 + 主卡片
    _overlay = Control.new()
    _overlay.name = "RoadEventOverlay"
    _overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    _overlay.hide()
    add_child(_overlay)

    var _dim: ColorRect = ColorRect.new()
    _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dim.color = Color(0.05, 0.04, 0.03, 0.66)
    _overlay.add_child(_dim)

    var _center: CenterContainer = CenterContainer.new()
    _center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _overlay.add_child(_center)

    _panel = PanelContainer.new()
    _panel.custom_minimum_size = Vector2(588, 452)
    _panel.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    _center.add_child(_panel)

    var _vb: VBoxContainer = VBoxContainer.new()
    _vb.add_theme_constant_override("separation", 9)
    _panel.add_child(_vb)

    # 像素横幅（双场景自动切换：官道 / 石关驿站）
    var _banner_frame: PanelContainer = PanelContainer.new()
    var _bfb: StyleBoxFlat = StyleBoxFlat.new()
    _bfb.bg_color = COLOR_INK
    _bfb.set_border_width_all(2)
    _bfb.border_color = COLOR_INK
    _bfb.set_content_margin_all(0.0)
    _banner_frame.add_theme_stylebox_override("panel", _bfb)
    _vb.add_child(_banner_frame)

    _banner_rect = TextureRect.new()
    _banner_rect.custom_minimum_size = Vector2(524, 140)
    _banner_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _banner_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    _banner_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _banner_rect.texture = _load_tex(EconomyTrade2Constants.ROAD_EVENT_BANNER_PATH)
    _banner_frame.add_child(_banner_rect)

    # 分类标签 + 标题
    var _cat_box: HBoxContainer = HBoxContainer.new()
    _cat_box.alignment = BoxContainer.ALIGNMENT_CENTER
    _vb.add_child(_cat_box)
    var _cat_pill: PanelContainer = PanelContainer.new()
    var _cpb: StyleBoxFlat = StyleBoxFlat.new()
    _cpb.bg_color = Color(0.28, 0.20, 0.14)
    _cpb.set_border_width_all(1)
    _cpb.border_color = Color(0.68, 0.54, 0.30)
    _cpb.content_margin_left = 10.0
    _cpb.content_margin_right = 10.0
    _cpb.content_margin_top = 1.0
    _cpb.content_margin_bottom = 1.0
    _cat_pill.add_theme_stylebox_override("panel", _cpb)
    _category_label = Label.new()
    _category_label.text = "官道遭遇"
    _category_label.add_theme_font_size_override("font_size", 11)
    _category_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _cat_pill.add_child(_category_label)
    _cat_box.add_child(_cat_pill)

    _title_label = Label.new()
    _title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title_label.add_theme_font_size_override("font_size", 21)
    _title_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _vb.add_child(_title_label)

    _sub_label = Label.new()
    _sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _sub_label.add_theme_font_size_override("font_size", 12)
    _sub_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
    _vb.add_child(_sub_label)

    var _desc_card: PanelContainer = PanelContainer.new()
    _desc_card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(10.0))
    _vb.add_child(_desc_card)

    _desc_label = Label.new()
    _desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _desc_label.add_theme_font_size_override("font_size", 14)
    _desc_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _desc_card.add_child(_desc_label)

    # 选项区
    _choice_box = VBoxContainer.new()
    _choice_box.add_theme_constant_override("separation", 8)
    _vb.add_child(_choice_box)

    # 底部栏：队列计数 + 稍后处理
    var _footer: HBoxContainer = HBoxContainer.new()
    _vb.add_child(_footer)

    _queue_label = Label.new()
    _queue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _queue_label.add_theme_font_size_override("font_size", 12)
    _queue_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
    _footer.add_child(_queue_label)

    _defer_btn = Button.new()
    _defer_btn.text = EconomyTrade2Constants.BTN_DEFER_EVENT
    _defer_btn.custom_minimum_size = Vector2(118, 34)
    EconomyUiKit.apply_button_style(_defer_btn)
    _defer_btn.pressed.connect(_on_defer_pressed)
    _footer.add_child(_defer_btn)

    # 结果反馈区
    _result_box = VBoxContainer.new()
    _result_box.add_theme_constant_override("separation", 10)
    _result_box.hide()
    _vb.add_child(_result_box)

    _result_label = Label.new()
    _result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _result_label.add_theme_font_size_override("font_size", 15)
    _result_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
    _result_box.add_child(_result_label)

    _ok_btn = Button.new()
    _ok_btn.text = EconomyTrade2Constants.BTN_OK
    _ok_btn.custom_minimum_size = Vector2(140, 40)
    _ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    EconomyUiKit.apply_button_style(_ok_btn)
    _ok_btn.pressed.connect(_on_ok_pressed)
    _result_box.add_child(_ok_btn)


func _process(_delta: float) -> void:
    _hud_sync_accum += _delta
    var _refresh_hud: bool = _hud_sync_accum >= 0.35
    if _refresh_hud:
        _hud_sync_accum = 0.0
    _sync_state(_refresh_hud)


func _sync_state(_refresh_hud: bool = false) -> void:
    var _idle: bool = EconomyEventUtils.is_world_idle_for_event()
    if not _idle:
        _deferred_pill.hide()
        _hud_status_panel.hide()
        if _overlay.visible:
            # 另一界面/对话框接管了前台：静默收起并释放所有权，但不强行 unpause 以免干扰对方
            _overlay.hide()
            _showing_result = false
            _owned_pause = false
        return

    if _showing_result:
        _deferred_pill.hide()
        _hud_status_panel.hide()
        return

    if not EconomyEventUtils.has_active_event():
        if _overlay.visible:
            _close_overlay()
        _deferred_pill.hide()
        _shown_event_id = ""
        if _refresh_hud:
            _update_hud_status()
        return

    var _active: Dictionary = EconomyEventUtils.get_active_event()
    if EconomyEventUtils.is_deferred():
        if _overlay.visible:
            _close_overlay()
        _hud_status_panel.hide()
        _deferred_pill.show()
        return

    _deferred_pill.hide()
    _hud_status_panel.hide()
    var _ev_id: String = str(_active.get("id", ""))
    if not _overlay.visible or _shown_event_id != _ev_id:
        open_event(_active)


func _update_hud_status() -> void:
    var _risk: int = EconomyTrade2Utils.get_risk()
    var _streak: int = EconomyTrade2Utils.get_streak()
    var _cargo: int = int(EconomyTrade2Utils.get_bag_trait_summary().get("cargo_count", 0))
    if _risk <= 0 and _streak <= 0 and _cargo <= 0:
        _hud_status_panel.hide()
        return
    _hud_risk_label.text = "风声 %d%%" % _risk
    var _col: Color = EconomyUiKit.COLOR_GOOD
    if _risk >= 90:
        _col = EconomyUiKit.COLOR_BAD
    elif _risk >= EconomyTrade2Constants.RISK_WARN_THRESHOLD:
        _col = COLOR_AMBER
    _hud_risk_label.add_theme_color_override("font_color", _col)
    if _streak > 0:
        _hud_sub_label.text = "· %d连赚" % _streak
    else:
        _hud_sub_label.text = "· 货 %d 件" % _cargo
    _hud_status_panel.show()


static func _badge_bg_for_status(_status: String) -> Color:
    match _status:
        "pass":
            return Color(0.18, 0.44, 0.20, 1.0)
        "cost":
            return Color(0.55, 0.38, 0.14, 1.0)
        "risk":
            return Color(0.56, 0.17, 0.15, 1.0)
        _:
            return Color(0.30, 0.28, 0.26, 1.0)


func open_event(_pending: Dictionary) -> void:
    if _pending.is_empty():
        return
    _showing_result = false
    _shown_event_id = str(_pending.get("id", ""))

    var _cat: String = str(_pending.get("category", EconomyEventUtils.CATEGORY_ROAD))
    _category_label.text = EconomyEventUtils.get_category_label(_cat)
    _banner_rect.texture = _load_tex(EconomyTrade2Utils.get_event_banner_path(_pending))
    _title_label.text = str(_pending.get("title", "商路遭遇"))
    _sub_label.text = "附近城池：%s  ·  第 %d 天  ·  现金 %d 德里" % [
        str(_pending.get("near_city_name", "附近城镇")),
        int(_pending.get("day", int(WSData.get_system_counter()))),
        WSData.get_player_money(),
    ]
    _desc_label.text = str(_pending.get("desc", ""))

    CommonUtils.clear_node(_choice_box)
    var _choices: Array = _pending.get("choices", [])
    var _evals: Array = EconomyTrade2Utils.evaluate_event_choices(_pending)
    for _i in range(_choices.size()):
        var _c: Dictionary = _choices[_i] if (_choices[_i] is Dictionary) else {}
        var _ev: Dictionary = _evals[_i] if (_i < _evals.size() and _evals[_i] is Dictionary) else {}
        var _status: String = str(_ev.get("status", "neutral"))
        var _badge_txt: String = str(_ev.get("badge", "选择"))
        var _detail_txt: String = str(_ev.get("detail", str(_c.get("hint", ""))))
        var _label_txt: String = str(_c.get("label", ""))

        var _btn: Button = Button.new()
        _btn.name = "ChoiceButton%d" % _i
        _btn.custom_minimum_size = Vector2(520, 62)
        _btn.text = ""
        _btn.set_meta("choice_label", _label_txt)
        _btn.set_meta("choice_status", _status)
        EconomyUiKit.apply_button_style(_btn)

        var _mg: MarginContainer = MarginContainer.new()
        _mg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        _mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _mg.add_theme_constant_override("margin_left", 14)
        _mg.add_theme_constant_override("margin_right", 14)
        _mg.add_theme_constant_override("margin_top", 6)
        _mg.add_theme_constant_override("margin_bottom", 6)
        _btn.add_child(_mg)

        var _hb: HBoxContainer = HBoxContainer.new()
        _hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _hb.add_theme_constant_override("separation", 10)
        _mg.add_child(_hb)

        var _lvb: VBoxContainer = VBoxContainer.new()
        _lvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _lvb.alignment = BoxContainer.ALIGNMENT_CENTER
        _lvb.add_theme_constant_override("separation", 1)
        _hb.add_child(_lvb)

        var _l_main: Label = Label.new()
        _l_main.text = _label_txt
        _l_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _l_main.add_theme_font_size_override("font_size", 15)
        _l_main.add_theme_color_override("font_color", EconomyUiKit.BUTTON_TEXT_COLOR)
        _lvb.add_child(_l_main)

        var _l_sub: Label = Label.new()
        _l_sub.text = _detail_txt
        _l_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _l_sub.add_theme_font_size_override("font_size", 12)
        _l_sub.add_theme_color_override(
            "font_color",
            Color(0.56, 0.14, 0.12, 1.0) if _status == "risk" else Color(0.32, 0.24, 0.18, 1.0)
        )
        _lvb.add_child(_l_sub)

        var _badge: PanelContainer = PanelContainer.new()
        _badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        var _bsb: StyleBoxFlat = StyleBoxFlat.new()
        _bsb.bg_color = _badge_bg_for_status(_status)
        _bsb.set_border_width_all(1)
        _bsb.border_color = COLOR_INK
        _bsb.content_margin_left = 10.0
        _bsb.content_margin_right = 10.0
        _bsb.content_margin_top = 4.0
        _bsb.content_margin_bottom = 4.0
        _badge.add_theme_stylebox_override("panel", _bsb)
        var _bl: Label = Label.new()
        _bl.text = _badge_txt
        _bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _bl.add_theme_font_size_override("font_size", 12)
        _bl.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
        _badge.add_child(_bl)
        _hb.add_child(_badge)

        var _idx: int = _i
        _btn.pressed.connect(func(): _on_choice_pressed(_idx))
        _choice_box.add_child(_btn)

    var _q: int = EconomyEventUtils.get_queue_size()
    _queue_label.text = "队列中还有 %d 条待办" % _q if _q > 0 else ""

    _choice_box.show()
    _defer_btn.show()
    _result_box.hide()
    _deferred_pill.hide()
    _hud_status_panel.hide()
    _overlay.show()
    _acquire_pause()


func _on_choice_pressed(_choice_index: int) -> void:
    var _res: Dictionary = EconomyEventUtils.resolve_active_event(_choice_index)
    _showing_result = true
    _choice_box.hide()
    _defer_btn.hide()
    _queue_label.text = ""
    _result_label.text = str(_res.get("summary", "已处理完毕"))
    var _delta: int = int(_res.get("money_delta", 0))
    _result_label.add_theme_color_override(
        "font_color",
        EconomyUiKit.COLOR_BAD if _delta < 0 else EconomyUiKit.COLOR_GOOD
    )
    _result_box.show()
    event_resolved.emit(_res)


func _on_defer_pressed() -> void:
    EconomyEventUtils.set_event_deferred(true)
    _close_overlay()
    _deferred_pill.show()


func _on_reopen_deferred_pressed() -> void:
    if not EconomyEventUtils.is_world_idle_for_event():
        return
    EconomyEventUtils.set_event_deferred(false)
    var _pending: Dictionary = EconomyEventUtils.get_active_event()
    if not _pending.is_empty():
        open_event(_pending)
    else:
        _deferred_pill.hide()


func _on_ok_pressed() -> void:
    _showing_result = false
    _shown_event_id = ""
    _close_overlay()
    _sync_state(true)


func _acquire_pause() -> void:
    if _owned_pause:
        return
    if get_tree() == null or get_tree().paused:
        return
    var _mworld = GlobalNode.mworld_scene
    if _mworld != null and is_instance_valid(_mworld) and _mworld.has_method("stop"):
        _mworld.stop()
        var _tip = _mworld.get("tip_node")
        if _tip != null and is_instance_valid(_tip) and _tip.has_method("chide"):
            _tip.chide()
    else:
        get_tree().paused = true
    _owned_pause = true


func _close_overlay() -> void:
    _overlay.hide()
    if not _owned_pause:
        return
    _owned_pause = false
    if not EconomyEventUtils.is_world_idle_for_event():
        return
    var _mworld = GlobalNode.mworld_scene
    if _mworld != null and is_instance_valid(_mworld) and _mworld.has_method("run"):
        _mworld.run()
    elif get_tree() != null and get_tree().paused:
        get_tree().paused = false
