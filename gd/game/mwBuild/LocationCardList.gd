class_name LocationCardList extends Control

@onready var h_box_container_node: HBoxContainer = $HBoxContainer
const LOCATION_CARD = preload("res://tscn/game/mwBuild/LocationCard.tscn")

signal choose_sign(_node: LocationCard)

# 经营支柱 M5: 这一排按钮设计时的宽度和高度（场景里写死的偏移量：1272 x 180）
const ROW_DESIGN_WIDTH: float = 1272.0
const ROW_DESIGN_HEIGHT: float = 180.0

func init(_type_list: Array) -> void :
    var _index: = 0
    for _type: String in _type_list:
        var _node = LOCATION_CARD.instantiate()
        h_box_container_node.add_child(_node)
        _node.connect("pressed_sign", _choose)
        _node.init(_type, 0 if _index % 2 == 0 else -6)
        _index += 1
    _fit_row_to_width()


# 经营支柱 M5: 按钮太多一排放不下时，整排等比缩小，保证每个按钮都点得到。
# 放得下时什么都不做（缩放保持 1），所以平时据点的按钮排版和原来一模一样。
func _fit_row_to_width() -> void :
    h_box_container_node.scale = Vector2.ONE
    var _count: int = h_box_container_node.get_child_count()
    if _count <= 0:
        return
    var _card_width: float = (h_box_container_node.get_child(0) as Control).custom_minimum_size.x
    var _separation: float = float(h_box_container_node.get_theme_constant("separation"))
    var _row_width: float = float(_count) * _card_width + float(_count - 1) * _separation
    if _row_width <= ROW_DESIGN_WIDTH:
        return
    var _ratio: float = ROW_DESIGN_WIDTH / _row_width
    # 以这一排的左下角为缩放中心：左边和底边不动，右边收进画面里
    h_box_container_node.pivot_offset = Vector2(0.0, ROW_DESIGN_HEIGHT)
    h_box_container_node.scale = Vector2(_ratio, _ratio)


func clear() -> void :
    CommonUtils.clear_node(h_box_container_node)

func _choose(_node: LocationCard):
    choose_sign.emit(_node)
