class_name ButtonAnimationEffect extends AnimatedSprite2D

func play_bs_button_animation_effect():
    play("button_effect")

func play_bs_button_animation_effect_big():
    play("button_effect_big")

func _on_animation_finished() -> void :
    queue_free()
