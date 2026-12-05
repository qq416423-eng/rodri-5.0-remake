@tool
class_name SettingSwitchButton extends TextureButton

@onready var animation_player_node: AnimationPlayer = $AnimationPlayer
@onready var open_content_node: Label = $BackgroundColor / OpenContent
@onready var close_content_node: Label = $BackgroundColor2 / CloseContent

@export var sound_type: SoundConstants.SFX_NAME = SoundConstants.SFX_NAME.BUTTON_CLICK_0003_LIST


var current_value: = true

var current_style_value: = true

signal switch_sign(_value: bool)

func update_true_tip(_value: String) -> void :
    CommonUtils.set_text($BackgroundColor / OpenContent, _value)

func update_false_tip(_value: String) -> void :
    CommonUtils.set_text($BackgroundColor2 / CloseContent, _value)

func update_value(_value: bool) -> void :
    current_value = _value
    current_style_value = _value
    var _ani_name: String = _get_ani_name(current_value)
    animation_player_node.play(_ani_name)
    animation_player_node.seek(animation_player_node.get_animation(_ani_name).length, true, true)

func _switch() -> void :
    current_value = not current_value
    if current_style_value != current_value:
        animation_player_node.play(_get_ani_name(current_value))

    switch_sign.emit(current_value)

func _change_style_value(_value: bool) -> void :
    current_style_value = _value
    if current_style_value != current_value:
        animation_player_node.play(_get_ani_name(current_value))

func _get_ani_name(_value: bool) -> String:
    if _value:
        return "right_move"
    else:
        return "left_move"

func _on_pressed() -> void :
    _switch()
    GlobalSoundManager.play_sfx(sound_type)
