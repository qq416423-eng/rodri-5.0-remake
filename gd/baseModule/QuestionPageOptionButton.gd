class_name QuestionPageOptionButton extends Button

@export var sound_type: SoundConstants.SFX_NAME = SoundConstants.SFX_NAME.BUTTON_CLICK_0001

var origin_text = ""
var is_pressed: = false
var value: = {}

signal pressed_sign(_node)

func init(_text: String, _value: Dictionary) -> void :
    text = _text
    origin_text = _text
    value = _value

func init2(_text: String) -> void :
    text = _text
    origin_text = _text

func _on_pressed() -> void :
    if is_pressed:
        return

    is_pressed = true
    CommonUtils.update_self_color(self, CommonConstants.COLOR_ENUM.YELLOW)
    text = "=> " + origin_text + " <="

    GlobalSoundManager.play_sfx(sound_type)

    pressed_sign.emit(self)

func unchoose() -> void :
    if not is_pressed:
        return

    is_pressed = false
    CommonUtils.update_self_color(self, CommonConstants.COLOR_ENUM.WHITE)
    text = origin_text
