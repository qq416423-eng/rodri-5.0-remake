@tool
class_name SwitchButton extends TextureButton

@onready var animation_player_node = $AnimationPlayer
@onready var icon_background_node = $SwitchRoot / IconBackground
@onready var icon_node = $SwitchRoot / Icon
@onready var icon_2_node = $SwitchRoot / Icon2
@onready var tip_root_node: Marker2D = $TipRoot

const BUBBLE_TIP_NODE = preload("res://tscn/common/BubbleTip.tscn")

@export var icon01: Texture2D:
    set(_value):
        icon01 = _value
        CommonUtils.update_texture3($SwitchRoot / Icon, _value)
@export var icon02: Texture2D:
    set(_value):
        icon02 = _value
        CommonUtils.update_texture3($SwitchRoot / Icon2, _value)
@export var color01: Color = CommonConstants.COLOR_ENUM.GREEN:
    set(_value):
        color01 = _value
        CommonUtils.update_self_color($SwitchRoot / IconBackground, _value)
@export var color02: Color = CommonConstants.COLOR_ENUM.RED
@export var tip: String = "按钮说明"
@export var tip_direction: CommonConstants.DIRECTION_ENUM = CommonConstants.DIRECTION_ENUM.RIGHT
@export var tip_position: = Vector2(96, 40)
@export var sound_type: SoundConstants.SFX_NAME = SoundConstants.SFX_NAME.BUTTON_CLICK_0004_BATTLE

var current_style_value: bool = true
var current_value: bool = true

signal change_value_sign(_current_value: bool)

func _ready():
    CommonUtils.update_self_color($SwitchRoot / IconBackground, color01)
    GlobalTimeControl.connect("time_scale_update_sign", _time_scale_update)
    tip_root_node.position = tip_position

func _time_scale_update(_time_scale: float) -> void :
    animation_player_node.speed_scale = 1.0 / _time_scale

func get_current_value() -> bool:
    return current_value

func set_default_value(_current_value: bool):
    current_style_value = _current_value
    current_value = _current_value
    _change_style_value(_current_value)


func update_value(_current_value: bool):
    current_value = _current_value
    if current_style_value != current_value and not animation_player_node.is_playing():
        animation_player_node.play("switch")

func show_tip():
    var _node: BubbleTip = BUBBLE_TIP_NODE.instantiate()
    tip_root_node.add_child(_node)
    _node.cshow(tip, tip_direction)

func _change_style_value(_value = null):
    if _value == null:
        current_style_value = not current_style_value

    if current_style_value:
        icon_node.show()
        icon_2_node.hide()
        CommonUtils.update_self_color($SwitchRoot / IconBackground, color01)
    else:
        icon_node.hide()
        icon_2_node.show()
        CommonUtils.update_self_color($SwitchRoot / IconBackground, color02)

func _animation_finish_check():
    if current_value != current_style_value:
        animation_player_node.seek(0)
        animation_player_node.play("switch")

func _on_pressed():
    animation_player_node.play("switch")
    GlobalSoundManager.play_sfx(sound_type)
    current_value = not current_value
    emit_signal("change_value_sign", current_value)
