class_name AvatarSelectButton extends Control

@onready var avatar_node: Avatar = $Avatar
@onready var color_node: TextureRect = $Color
@onready var button_node: BaseSelectButton = $Button

var color: = Color.WHITE
var part_uid = ""

signal choose_sign(_node)

func init_hair_by_simple_json(_simple_json: Dictionary):
    avatar_node.init_hair_by_simple_json(_simple_json)
    part_uid = _simple_json.uid

func init_body_by_simple_json(_simple_json: Dictionary):
    avatar_node.init_body_by_simple_json(_simple_json)
    part_uid = _simple_json.uid

func init_color(_color: Color) -> void :
    color = _color
    avatar_node.hide()
    color_node.show()
    CommonUtils.update_color(color_node, _color)

func choose(_is_open_sound: bool = true):
    button_node.choose(_is_open_sound)

func unchoose():
    button_node.cancel()

func update_hair_color(_color: Color) -> void :
    avatar_node.update_hair_color(_color)

func update_body_color(_color: Color) -> void :
    avatar_node.update_body_color(_color)

func _on_button_b_pressed() -> void :
    choose_sign.emit(self)
