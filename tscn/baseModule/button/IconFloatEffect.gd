class_name IconFloatEffect extends Node2D

@onready var icon_node =$Icon
@onready var animation_player_node =$AnimationPlayer

func init_and_start(_texture: Texture2D):
    CommonUtils.update_texture3(icon_node, _texture)
    animation_player_node.play("float")