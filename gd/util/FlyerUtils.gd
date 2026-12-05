class_name FlyerUtils



static func get_precision_vector_scope(_shot_accuracy) -> Array[Vector2]:
    if _shot_accuracy > 100:
        _shot_accuracy = 100

    return [CommonUtils.get_section_value(
        BSSoldierConfig.PRECISION_VECTOR_SCOPE_CONFIG, [0, 100], _shot_accuracy
    ), Vector2(10, 10)]
