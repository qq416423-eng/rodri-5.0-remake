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


    if _dialogue_json.has("option_content"):
        var _dialogue_option_content_box_node: = DIALOGUE_OPTION_CONTENT_BOX_ADAPTIVE.instantiate()
        v_box_container_node.add_child(_dialogue_option_content_box_node)

        var _content: String = _dialogue_json.option_content
        if _dialogue_json.has("str_from_func"):
            _content = DialogueUtils.handle_str_from_func(_content, _dialogue_json.str_from_func)

            _content = _content.replace("[", "{color}")
            _content = _content.replace("]", "{/color}")
            _content = _content.replace("{color}", "[color=" + DialogueConstants.IMPORTANT_CONTENT_COLOR + "]")
            _content = _content.replace("{/color}", "[/color]")

        _dialogue_option_content_box_node.init(_content)

        self.position.y = init_position_y
    else:
        self.position.y = init_position_y + 24

    var _option_list = _dialogue_json.option_list
    var _matched_options: Array = []
    for _option_json in _option_list:
        var _is_match: bool = true if owner == null else owner.condition_match(_option_json)
        if _is_match:
            _matched_options.append(_option_json)

    # 交付二小屏修复：当候选英雄/兵种超过 6 项时自动启用 ScrollContainer，解决第 9 人及以上点不到的问题
    var _target_parent: Control = v_box_container_node
    if _matched_options.size() > 6:
        var _scroll := ScrollContainer.new()
        _scroll.name = "OptionScrollContainer"
        _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        _scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
        var _vp_h: float = get_viewport_rect().size.y if get_viewport() != null else 720.0
        _scroll.custom_minimum_size = Vector2(360.0, clampf(_vp_h * 0.58, 280.0, 520.0))
        var _inner_vbox := VBoxContainer.new()
        _inner_vbox.name = "ScrollOptionVBox"
        _inner_vbox.add_theme_constant_override("separation", 12)
        _inner_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _scroll.add_child(_inner_vbox)
        v_box_container_node.add_child(_scroll)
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
