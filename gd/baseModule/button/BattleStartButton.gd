class_name BattleStartButton extends Control

@onready var button_node: CommonButton = $Button



signal pressed_sign()

func _on_button_pressed() -> void :





    button_node.disabled

    pressed_sign.emit()

    var _tween = get_tree().create_tween()
    _tween.tween_property(button_node, "position:x", 248, 0.2)
