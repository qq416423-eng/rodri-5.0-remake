class_name BSButtonBig extends BSButton

func _add_background_effect() -> void :
    var _node: ButtonAnimationEffect = BUTTON_ANIMATION_EFFECT_NODE.instantiate()
    animation_effect_root_node.add_child(_node)
    _node.play_bs_button_animation_effect_big()
