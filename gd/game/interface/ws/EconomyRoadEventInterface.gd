# 经营支柱 M4 行商 2.0：大地图路上 8 个二选一小事件面板（含「稍后处理」浮标）
#
# 设计要点（对标《王权》/《冰汽时代》抉择卡 + 第 29 章弹窗规则）：
#   - 挂在 MWorldScene 的 module_root_node 下，process_mode = PROCESS_MODE_ALWAYS
#   - 轮询 EconomyTrade2Utils.has_pending_road_event()，只在玩家真正在大地图上、
#     且未处于「稍后处理」状态时弹出，并暂停世界树；选完或点「稍后处理」立刻恢复世界
#   - 顶部展示经过 pixel-art-fixer 真像素化 + aidetect AI 感质检的复古像素商路横幅
#   - 选项按钮用绿涨/红跌大白话明牌标出代价与预期收益，12~13 岁玩家 2 秒看懂
class_name EconomyRoadEventInterface
extends Control

signal event_resolved(_result: Dictionary)

var _overlay: Control = null
var _panel: PanelContainer = null
var _banner_rect: TextureRect = null
var _title_label: Label = null
var _sub_label: Label = null
var _desc_label: Label = null
var _choice_box: VBoxContainer = null
var _defer_btn: Button = null
var _result_box: VBoxContainer = null
var _result_label: Label = null
var _ok_btn: Button = null

# 「稍后处理」时的角落小浮标（不遮原版底部/右上按钮）
var _deferred_pill: Button = null

var _owned_pause: bool = false
var _showing_result: bool = false
var _shown_event_id: String = ""


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _build_ui()
    _sync_state()


func _build_ui() -> void:
    # 1. 稍后处理浮标（平时隐藏，收起事件卡后挂左上/中上不压原版元素）
    _deferred_pill = Button.new()
    _deferred_pill.name = "DeferredRoadEventButton"
    _deferred_pill.text = EconomyTrade2Constants.BTN_OPEN_DEFERRED
    _deferred_pill.custom_minimum_size = Vector2(210, 40)
    _deferred_pill.anchor_left = 0.5
    _deferred_pill.anchor_right = 0.5
    _deferred_pill.anchor_top = 0.0
    _deferred_pill.anchor_bottom = 0.0
    _deferred_pill.offset_left = -105.0
    _deferred_pill.offset_right = 105.0
    _deferred_pill.offset_top = 72.0
    _deferred_pill.offset_bottom = 112.0
    EconomyUiKit.apply_button_style(_deferred_pill)
    _deferred_pill.pressed.connect(_on_reopen_deferred_pressed)
    _deferred_pill.hide()
    add_child(_deferred_pill)

    # 2. 弹窗遮罩 + 主卡片
    _overlay = Control.new()
    _overlay.name = "RoadEventOverlay"
    _overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    _overlay.hide()
    add_child(_overlay)

    var _dim: ColorRect = ColorRect.new()
    _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dim.color = Color(0.05, 0.04, 0.03, 0.64)
    _overlay.add_child(_dim)

    var _center: CenterContainer = CenterContainer.new()
    _center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _overlay.add_child(_center)

    _panel = PanelContainer.new()
    _panel.custom_minimum_size = Vector2(560, 420)
    _panel.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    _center.add_child(_panel)

    var _vb: VBoxContainer = VBoxContainer.new()
    _vb.add_theme_constant_override("separation", 10)
    _panel.add_child(_vb)

    # 复古像素商路横幅（方法 4 生成 + pixel-art-fixer 真像素化 + aidetect 过检）
    _banner_rect = TextureRect.new()
    _banner_rect.custom_minimum_size = Vector2(500, 126)
    _banner_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _banner_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    _banner_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    if ResourceLoader.exists(EconomyTrade2Constants.ROAD_EVENT_BANNER_PATH):
        _banner_rect.texture = load(EconomyTrade2Constants.ROAD_EVENT_BANNER_PATH) as Texture2D
    _vb.add_child(_banner_rect)

    _title_label = Label.new()
    _title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title_label.add_theme_font_size_override("font_size", 22)
    _title_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _vb.add_child(_title_label)

    _sub_label = Label.new()
    _sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _sub_label.add_theme_font_size_override("font_size", 13)
    _sub_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
    _vb.add_child(_sub_label)

    var _desc_card: PanelContainer = PanelContainer.new()
    _desc_card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(10.0))
    _vb.add_child(_desc_card)

    _desc_label = Label.new()
    _desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _desc_label.add_theme_font_size_override("font_size", 15)
    _desc_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _desc_card.add_child(_desc_label)

    # 选项区
    _choice_box = VBoxContainer.new()
    _choice_box.add_theme_constant_override("separation", 8)
    _vb.add_child(_choice_box)

    # 底部「稍后处理」按钮
    var _footer: HBoxContainer = HBoxContainer.new()
    _footer.alignment = BoxContainer.ALIGNMENT_END
    _vb.add_child(_footer)

    _defer_btn = Button.new()
    _defer_btn.text = EconomyTrade2Constants.BTN_DEFER_EVENT
    _defer_btn.custom_minimum_size = Vector2(120, 36)
    EconomyUiKit.apply_button_style(_defer_btn)
    _defer_btn.pressed.connect(_on_defer_pressed)
    _footer.add_child(_defer_btn)

    # 结果反馈区（选完后短暂展示结果，点「知道了」收起）
    _result_box = VBoxContainer.new()
    _result_box.add_theme_constant_override("separation", 10)
    _result_box.hide()
    _vb.add_child(_result_box)

    _result_label = Label.new()
    _result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _result_label.add_theme_font_size_override("font_size", 16)
    _result_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
    _result_box.add_child(_result_label)

    _ok_btn = Button.new()
    _ok_btn.text = EconomyTrade2Constants.BTN_OK
    _ok_btn.custom_minimum_size = Vector2(140, 42)
    _ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    EconomyUiKit.apply_button_style(_ok_btn)
    _ok_btn.pressed.connect(_on_ok_pressed)
    _result_box.add_child(_ok_btn)


func _process(_delta: float) -> void:
    _sync_state()


func _sync_state() -> void:
    if _showing_result:
        return
    if not EconomyTrade2Utils.has_pending_road_event():
        if _overlay.visible:
            _close_overlay()
        _deferred_pill.hide()
        _shown_event_id = ""
        return

    var _pending: Dictionary = EconomyTrade2Utils.get_pending_road_event()
    if EconomyTrade2Utils.is_pending_event_deferred():
        if _overlay.visible:
            _close_overlay()
        _deferred_pill.show()
        return

    _deferred_pill.hide()
    var _ev_id: String = str(_pending.get("id", ""))
    if not _overlay.visible or _shown_event_id != _ev_id:
        open_event(_pending)


func open_event(_pending: Dictionary) -> void:
    if _pending.is_empty():
        return
    _showing_result = false
    _shown_event_id = str(_pending.get("id", ""))
    _title_label.text = str(_pending.get("title", "商路遭遇"))
    _sub_label.text = "附近城池：%s  ·  第 %d 天  ·  现金 %d 德里" % [
        str(_pending.get("near_city_name", "附近城镇")),
        int(_pending.get("day", int(WSData.get_system_counter()))),
        WSData.get_player_money(),
    ]
    _desc_label.text = str(_pending.get("desc", ""))

    CommonUtils.clear_node(_choice_box)
    var _choices: Array = _pending.get("choices", [])
    for _i in range(_choices.size()):
        var _c: Dictionary = _choices[_i]
        var _btn: Button = Button.new()
        _btn.custom_minimum_size = Vector2(480, 56)
        _btn.text = "%s\n（%s）" % [str(_c.get("label", "")), str(_c.get("hint", ""))]
        EconomyUiKit.apply_button_style(_btn)
        var _idx: int = _i
        _btn.pressed.connect(func(): _on_choice_pressed(_idx))
        _choice_box.add_child(_btn)

    _choice_box.show()
    _defer_btn.show()
    _result_box.hide()
    _deferred_pill.hide()
    _overlay.show()
    _acquire_pause()


func _on_choice_pressed(_choice_index: int) -> void:
    var _res: Dictionary = EconomyTrade2Utils.resolve_road_event(_choice_index)
    _showing_result = true
    _choice_box.hide()
    _defer_btn.hide()
    _result_label.text = str(_res.get("summary", "已处理完毕"))
    var _delta: int = int(_res.get("money_delta", 0))
    _result_label.add_theme_color_override(
        "font_color",
        EconomyUiKit.COLOR_BAD if _delta < 0 else EconomyUiKit.COLOR_GOOD
    )
    _result_box.show()
    event_resolved.emit(_res)


func _on_defer_pressed() -> void:
    EconomyTrade2Utils.set_pending_event_deferred(true)
    _close_overlay()
    _deferred_pill.show()


func _on_reopen_deferred_pressed() -> void:
    EconomyTrade2Utils.set_pending_event_deferred(false)
    var _pending: Dictionary = EconomyTrade2Utils.get_pending_road_event()
    if not _pending.is_empty():
        open_event(_pending)
    else:
        _deferred_pill.hide()


func _on_ok_pressed() -> void:
    _showing_result = false
    _shown_event_id = ""
    _close_overlay()


func _acquire_pause() -> void:
    if _owned_pause:
        return
    if get_tree() != null and not get_tree().paused:
        get_tree().paused = true
        _owned_pause = true


func _close_overlay() -> void:
    _overlay.hide()
    if _owned_pause:
        _owned_pause = false
        if get_tree() != null and get_tree().paused:
            get_tree().paused = false
