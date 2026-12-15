# 经营支柱 第九轮: 货铺的件数小框
#
# 点一格货弹出来，问摆几件：按钮由调用方给（摆 1 / 摆 5 / 全摆，amount 传 -1 就是全部），
# 另外可以多一个按钮（亏本清掉这类）。点小框外面就是取消。
# 底板用 EconomyUiKit 的皮框，和货铺、账本是同一套画风，不自己画色块。
class_name EconomyShopCountPopup
extends Control


signal amount_chosen(_amount: int)
# 那个额外按钮（比如「亏本清掉」）
signal extra_pressed()
signal cancelled()

@onready var frame_node: PanelContainer = $Frame
@onready var title_node: Label = $Frame/VBox/Title
@onready var button_row_node: HBoxContainer = $Frame/VBox/ButtonRow

# open 可能在小框进树前就被调，_ready 别把刚打开的小框藏回去
var _is_open: bool = false


func _ready() -> void :
    frame_node.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    # 点小框外面 = 取消（原来写了没接上）
    if not gui_input.is_connected(_on_gui_input):
        gui_input.connect(_on_gui_input)
    visible = _is_open


# _button_list 元素：{"text": "摆 1", "amount": 1}，amount 传 -1 表示全部
# _extra_text 非空时多一个按钮，按下发 extra_pressed
func open(_title: String, _button_list: Array, _extra_text: String = "") -> void :
    _is_open = true
    CommonUtils.set_text(title_node, _title)

    for _child: Node in button_row_node.get_children():
        button_row_node.remove_child(_child)
        _child.queue_free()

    for _item: Dictionary in _button_list:
        var _amount: int = int(_item.get("amount", 0))
        var _button: Button = EconomyUiKit.make_button(str(_item.get("text", "")), Vector2(96, 40))
        _button.pressed.connect(_on_amount_button_pressed.bind(_amount))
        button_row_node.add_child(_button)

    if StringUtils.is_not_empty(_extra_text):
        var _extra_button: Button = EconomyUiKit.make_button(_extra_text, Vector2(96, 40))
        _extra_button.pressed.connect(_on_extra_button_pressed)
        button_row_node.add_child(_extra_button)

    if StringUtils.is_not_empty(_extra_text):
        # 「亏本清掉」和「取消」都是 96×40，中间隔开一截，触屏上别手滑点串
        var _gap: Control = Control.new()
        _gap.custom_minimum_size = Vector2(16, 0)
        _gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button_row_node.add_child(_gap)

    # 固定的取消按钮：触屏上不能只靠「点框外」这种看不见的退出
    var _cancel_button: Button = EconomyUiKit.make_button(
        EconomyShopTextConstants.BTN_CANCEL, Vector2(96, 40)
    )
    _cancel_button.pressed.connect(_on_cancel_button_pressed)
    button_row_node.add_child(_cancel_button)

    show()


func close_popup() -> void :
    _is_open = false
    hide()


# 点小框外面 = 取消。小框自己会吃掉框里的点击，走不到这里
func _on_gui_input(_event: InputEvent) -> void :
    if not _is_open:
        return
    var _mouse_event: InputEventMouseButton = _event as InputEventMouseButton
    if _mouse_event == null:
        return
    if not _mouse_event.pressed or _mouse_event.button_index != MOUSE_BUTTON_LEFT:
        return
    if frame_node.get_global_rect().has_point(_mouse_event.global_position):
        return
    close_popup()
    cancelled.emit()


func _on_amount_button_pressed(_amount: int) -> void :
    close_popup()
    amount_chosen.emit(_amount)


func _on_extra_button_pressed() -> void :
    close_popup()
    extra_pressed.emit()


# 固定的取消按钮：只关小框，不做事
func _on_cancel_button_pressed() -> void :
    close_popup()
    cancelled.emit()
