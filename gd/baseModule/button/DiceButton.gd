class_name DiceButton extends CommonButton

@onready var dice_animation_node: AnimatedSprite2D = $DiceAnimation

signal pressed_sign()

func _ready() -> void :
    _on_dice_animation_animation_finished()


func action(_play_animation: = true) -> void :
    _on_pressed(_play_animation)

func _on_pressed(_play_animation: = true) -> void :
    if _play_animation:
        dice_animation_node.stop()
        dice_animation_node.play("dice")
        GlobalSoundManager.play_sfx(sound_type)

    pressed_sign.emit()

func _on_dice_animation_animation_finished() -> void :
    dice_animation_node.frame = CommonUtils.random_num(dice_animation_node.sprite_frames.get_frame_count("dice") - 1)
