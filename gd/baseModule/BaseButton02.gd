extends Button

@export var sound_type: SoundConstants.SFX_NAME = SoundConstants.SFX_NAME.BUTTON_CLICK_0001

var last_pressed_time: = -10000
var cooldown_time: = SystemConfig.BUTTON_COOLDOWN_TIME

signal custom_pressed()

func _on_pressed() -> void :
    var now: = Time.get_ticks_msec()
    if now - last_pressed_time < cooldown_time:

        return

    last_pressed_time = now

    GlobalSoundManager.play_sfx(sound_type)
    custom_pressed.emit()
