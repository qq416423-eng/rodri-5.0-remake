class_name ColorSelectButton extends Control

@onready var color_node: TextureRect = $Color
@onready var button_node: BaseSelectButton = $Button

var color = Color.WHITE

signal choose_sign(node: ColorSelectButton)

func init(_color: Color) -> void :
    color = _color
    CommonUtils.update_self_color(color_node, _color)

func choose() -> void :
    button_node.choose(false)

func unchoose() -> void :
    button_node.cancel()

func _on_button_b_pressed() -> void :
    choose_sign.emit(self)
