extends Button

@export var sound_type: SoundConstants.SFX_NAME = SoundConstants.SFX_NAME.BUTTON_CLICK_0001

func _on_pressed() -> void :
    GlobalSoundManager.play_sfx(sound_type)
