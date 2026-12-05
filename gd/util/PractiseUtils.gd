class_name PractiseUtils






static func get_practise_oh_lance_effect_ratio(_practise_oh_lance: int) -> float:

    return _practise_oh_lance * BSSoldierConfig.PRACTISE_OH_LANCE_EFFECT_FACTOR


static func get_practise_oh_shield_effect_ratio(_practise_oh_shield: int) -> float:

    return _practise_oh_shield * BSSoldierConfig.PRACTISE_OH_SHIELD_EFFECT_FACTOR
