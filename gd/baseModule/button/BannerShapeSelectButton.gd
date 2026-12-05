class_name BannerShapeSelectButton extends Control

@onready var shape_node: TextureRect = $Shape
@onready var button_node: BaseSelectButton = $Button

var shape_code: = ""

signal choose_sign(node: BannerShapeSelectButton)

func init(_shape_code: String) -> void :
    shape_code = _shape_code
    var _shape_pic_path: String = BannerUtils.get_shape_pic_path(_shape_code)
    CommonUtils.update_texture2(shape_node, _shape_pic_path)

func update_color(_color: Color) -> void :
    CommonUtils.update_self_color(shape_node, _color)

func choose() -> void :
    button_node.choose(false)

func unchoose() -> void :
    button_node.cancel()

func _on_button_b_pressed() -> void :
    choose_sign.emit(self)
