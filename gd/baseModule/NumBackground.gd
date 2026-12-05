class_name NumBackground extends TextureRect

@onready var num_node = $Num
@onready var effect_root_node = $EffectRoot

@export var num: = 0
@export var active_background_texture: Texture2D = preload("res://resource/icon/num_background.png")
@export var forbid_background_texture: Texture2D = preload("res://resource/icon/num_background_forbid.png")

const NOTICE_EFFECT_NODE = preload("res://tscn/game/effect/NoticeEffect.tscn")

enum EFFECT_TYPE_ENUM{
    FORBID, 
    ACTIVE
}

var current_effect_type_enum = null

func _ready():
    update_num(num)

func update_num(_num: int, show_effect = false):
    num = _num
    CommonUtils.set_text(num_node, _num)
    if _num > 0:
        _active_effect()
    else:
        _forbid_effect()


    if show_effect:
        var notice_effect_instance = NOTICE_EFFECT_NODE.instantiate()
        effect_root_node.add_child(notice_effect_instance)
        notice_effect_instance.show_effect()

func _forbid_effect():
    if current_effect_type_enum == EFFECT_TYPE_ENUM.FORBID:
        return

    CommonUtils.update_texture3(self, forbid_background_texture)
    current_effect_type_enum = EFFECT_TYPE_ENUM.FORBID

func _active_effect():
    if current_effect_type_enum == EFFECT_TYPE_ENUM.ACTIVE:
        return

    CommonUtils.update_texture3(self, active_background_texture)
    current_effect_type_enum = EFFECT_TYPE_ENUM.ACTIVE
