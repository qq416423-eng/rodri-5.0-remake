class_name BSButton extends Control

const BUTTON_ANIMATION_EFFECT_NODE = preload("res://tscn/baseModule/button/ButtonAnimationEffect.tscn")

@onready var animation_effect_root_node: Node2D = $AnimationEffectRoot
@onready var animation_player_node: AnimationPlayer = $AnimationPlayer
@onready var tip_root_node: Marker2D = $TipRoot
@onready var button_node: CommonButton = $Button

const BUBBLE_TIP_NODE = preload("res://tscn/common/BubbleTip.tscn")

@export var tip: String = "按钮说明"
@export var tip_direction: CommonConstants.DIRECTION_ENUM = CommonConstants.DIRECTION_ENUM.RIGHT
@export var tip_position: = Vector2(96, 40)
@export var sound_type: SoundConstants.SFX_NAME = SoundConstants.SFX_NAME.BUTTON_CLICK_0001

signal cpressed()

func _ready() -> void :
    GlobalTimeControl.connect("time_scale_update_sign", _time_scale_update)
    tip_root_node.position = tip_position
    button_node.sound_type = sound_type

func show_tip():
    var _node: BubbleTip = BUBBLE_TIP_NODE.instantiate()
    tip_root_node.add_child(_node)
    _node.cshow(tip, tip_direction)

func _time_scale_update(_time_scale: float) -> void :
    animation_player_node.speed_scale = 1.0 / _time_scale

func _add_effect() -> void :
    _add_background_effect()
    _icon_change_animation()

func _add_background_effect() -> void :
    var _node: ButtonAnimationEffect = BUTTON_ANIMATION_EFFECT_NODE.instantiate()
    animation_effect_root_node.add_child(_node)
    _node.play_bs_button_animation_effect()

func _icon_change_animation() -> void :
    animation_player_node.play("icon_change")

func _on_button_pressed() -> void :
    _add_effect()
    cpressed.emit()
