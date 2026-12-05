class_name MapDecorate extends Node2D

@onready var body_node: Sprite2D =$Body

@export var body_png_list: Array[Texture2D]

func _ready()-> void:
    if ArrayUtils.is_not_empty(body_png_list):
        CommonUtils.update_texture3(body_node, body_png_list.pick_random())