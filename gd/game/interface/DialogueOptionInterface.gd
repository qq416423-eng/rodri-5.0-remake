extends Control
class_name DialogueOptionInterface

@onready var v_box_container_node = $VBoxContainer
@onready var dialogue_option_button_node = preload("res://tscn/baseModule/button/DialogueOptionButton.tscn")

const DIALOGUE_OPTION_CONTENT_BOX_ADAPTIVE = preload("res://tscn/game/interface/ws/DialogueOptionContentBoxAdaptive.tscn")

var _market_menu := preload("res://gd/util/MarketDialogueMenu.gd").new()
var _market_parent: Dictionary = {}

var init_postion_x: = 400
var init_position_y: = 0

# BUG FIX: 面板滑入/滑出竞态防护 — 世代计数器 + Tween 引用
# 每次 cshow/chide 自增，旧 Tween 的 finished 回调发现世代过期则放弃 self.hide()
# 解决：快速点击对话时，上一个选项按钮的 pressed_retract_finish 信号延迟 0.26s 触发
# chide()，其 _chide2() 把刚刚为下一个选项步骤重新 cshow 的面板 hide() 掉，
# 导致 is_making_choice 永久卡住、界面点击全部失效（看门狗因 visible=true 不触发）
var _panel_generation: int = 0
var _active_tween: Tween = null

signal choose(_option_json)

func _ready():
    init_position_y = self.position.y








func init(
    _dialogue_json: Dictionary, market_page := false
):
    if not market_page:
        _market_parent = _dialogue_json
    clear()


    var _content_box_node: Control = null
    if _dialogue_json.has("option_content"):
        _content_box_node = DIALOGUE_OPTION_CONTENT_BOX_ADAPTIVE.instantiate()
        v_box_container_node.add_child(_content_box_node)

        var _content: String = _dialogue_json.option_content
        if _dialogue_json.has("str_from_func"):
            _content = DialogueUtils.handle_str_from_func(_content, _dialogue_json.str_from_func)

            _content = _content.replace("[", "{color}")
            _content = _content.replace("]", "{/color}")
            _content = _content.replace("{color}", "[color=" + DialogueConstants.IMPORTANT_CONTENT_COLOR + "]")
            _content = _content.replace("{/color}", "[/color]")

        _content_box_node.init(_content)

        self.position.y = init_position_y
    else:
        self.position.y = init_position_y + 24

    var _option_list = _dialogue_json.option_list
    var _matched_options: Array = []
    for _option_json in _option_list:
        var _is_match: bool = true if owner == null else owner.condition_match(_option_json)
        if _is_match:
            _matched_options.append(_option_json)

    # 动态安全高度：严格停在底部 DialogueNameFrameRight (vp_h - 256) 上方，绝不砸穿对话框、绝不右溢
    var _vp_h: float = get_viewport_rect().size.y if get_viewport() != null else 704.0
    var _header_h: float = 0.0
    if _content_box_node != null:
        _header_h = maxf(64.0, _content_box_node.get_combined_minimum_size().y) + 12.0
    var _safe_bottom: float = _vp_h - 268.0
    var _avail_h: float = maxf(148.0, _safe_bottom - self.position.y - _header_h - 24.0)
    var _estimated_list_h: float = float(_matched_options.size()) * 84.0
    var _need_scroll: bool = _matched_options.size() > 6 or _estimated_list_h > _avail_h

    var _target_parent: Control = v_box_container_node
    var _scroll_ref: ScrollContainer = null
    var _more_hint: Label = null
    if _need_scroll:
        _scroll_ref = ScrollContainer.new()
        _scroll_ref.name = "OptionScrollContainer"
        _scroll_ref.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        _scroll_ref.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
        _scroll_ref.scroll_deadzone = 10
        _scroll_ref.custom_minimum_size = Vector2(336.0, minf(_avail_h, 420.0))
        _scroll_ref.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
        var _inner_vbox := VBoxContainer.new()
        _inner_vbox.name = "ScrollOptionVBox"
        _inner_vbox.add_theme_constant_override("separation", 10)
        _inner_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _scroll_ref.add_child(_inner_vbox)
        v_box_container_node.add_child(_scroll_ref)

        _more_hint = EconomyPixelUiHelper.make_label("▼ 下方还有更多选项", 14, EconomyUiKit.COLOR_ACCENT, true)
        _more_hint.name = "MoreOptionsHint"
        _more_hint.custom_minimum_size = Vector2(336.0, 20.0)
        _more_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v_box_container_node.add_child(_more_hint)
        var _vbar := _scroll_ref.get_v_scroll_bar()
        var _sync_hint := func(_v = 0.0):
            if not is_instance_valid(_more_hint) or not is_instance_valid(_vbar):
                return
            _more_hint.visible = (_vbar.max_value - _vbar.page > 2.0) and (_vbar.value < _vbar.max_value - _vbar.page - 2.0)
        _vbar.value_changed.connect(_sync_hint)
        _vbar.changed.connect(_sync_hint)
        _sync_hint.call_deferred()
        _target_parent = _inner_vbox

    for _option_json in _matched_options:
        var dialogue_option_button_instance = dialogue_option_button_node.instantiate() as DialogueOptionButton
        _target_parent.add_child(dialogue_option_button_instance)
        dialogue_option_button_instance.init(_option_json)
        if not _option_json.has("market_source") and not _option_json.has("market_action"):
            dialogue_option_button_instance.connect("pressed_retract_finish", chide)
        dialogue_option_button_instance.connect("cpressed", _choose)

func _choose(_option_json):
    if _option_json.has("market_source"):
        init(_market_menu.open(_option_json), true)
    elif _option_json.has("market_action"):
        init(_market_parent if _option_json.market_action == "back" else _market_menu.navigate(_option_json), true)
    else:
        emit_signal("choose", _option_json)
        return
    cshow()

func clear():
    CommonUtils.clear_node(v_box_container_node)

func chide():



    # BUG FIX: 递增世代并杀掉旧Tween，防止滑入/滑出动画互相打架
    _panel_generation += 1
    var _my_generation: int = _panel_generation
    if _active_tween != null and _active_tween.is_valid():
        _active_tween.kill()
    _active_tween = get_tree().create_tween()
    _active_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _active_tween.tween_property(v_box_container_node, "position:x", init_postion_x, 0.2)
    # BUG FIX: 用 bind 绑定当前世代，回调时校验世代是否已过期
    _active_tween.connect("finished", _chide2.bind(_my_generation))

func cshow():



    # BUG FIX: 递增世代 + 杀旧Tween + 强制可见，确保面板处于"显示中"状态
    _panel_generation += 1
    if _active_tween != null and _active_tween.is_valid():
        _active_tween.kill()
    self.show()
    v_box_container_node.position.x = init_postion_x
    _active_tween = get_tree().create_tween()
    _active_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _active_tween.tween_property(v_box_container_node, "position:x", 0, 0.2)

func _chide2(_generation: int) -> void :
    # BUG FIX: 如果期间发生过新的 cshow/chide（世代已前进），说明这次 hide 是过期回调，直接放弃
    if _generation != _panel_generation:
        return
    self.hide()
