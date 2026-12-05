@tool
class_name BaseTextureSelectButton extends TextureButton

@onready var select_effect_node = $SelectEffect


@export var allow_repeat = false

@export var select_effect = true

@export var is_toggle: = false
@export var button_name: = "兵种树":
    set(_value):
        button_name = _value
        CommonUtils.set_text($Name, _value)
@export var need_reset_select_effect_size: = true
@export var sound_type: SoundConstants.SFX_NAME = SoundConstants.SFX_NAME.BUTTON_CLICK_0003_LIST
@export var is_open_sound: = true

var is_pressed = false

signal b_pressed()
signal b_pressed2_sign(_node)

func _ready():
    if need_reset_select_effect_size:
        select_effect_node.size = self.size

    _custom_ready()

func cancel():
    if not is_pressed:
        return

    is_pressed = false
    if select_effect:
        select_effect_node.hide()

func choose(_is_open_sound: bool = true):
    _on_pressed(_is_open_sound)

func pressed():
    _on_pressed()


func set_use_select_effect(_select_effect):
    if _select_effect == null:
        return

    select_effect = _select_effect

func show_select_effect():
    is_pressed = true
    select_effect_node.show()

func _custom_ready():
    pass

func _on_pressed(_is_open_sound: bool = true):
    if not is_toggle and is_pressed and not allow_repeat:
        return

    if is_toggle:
        is_pressed = not is_pressed
    else:
        is_pressed = true

    if is_pressed:
        if select_effect:
            select_effect_node.show()
    else:
        if select_effect:
            select_effect_node.hide()

    if _is_open_sound and is_open_sound:
        GlobalSoundManager.play_sfx(sound_type)

    emit_signal("b_pressed")
    emit_signal("b_pressed2_sign", self)
