class_name IconFloatButton extends CommonButton

@onready var icon_float_effect_node = preload("res://tscn/baseModule/button/IconFloatEffect.tscn")
@onready var effect_root_node = $EffectRoot

signal c_pressed()

func _on_pressed():
    var now: = Time.get_ticks_msec()
    if now - last_pressed_time < cooldown_time:

        return

    last_pressed_time = now

    c_pressed.emit()

    var icon_float_effect_instance = icon_float_effect_node.instantiate() as IconFloatEffect
    effect_root_node.add_child(icon_float_effect_instance)
    icon_float_effect_instance.init_and_start(icon_node.texture)
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
