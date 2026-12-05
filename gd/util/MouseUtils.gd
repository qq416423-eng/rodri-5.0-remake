class_name MouseUtils


static func check_mouse_left_click(_event):
    if _event is InputEventMouseButton and _event.button_index == MOUSE_BUTTON_LEFT and _event.pressed:
        return true

    return false


static func check_mouse_left_release(_event):
    if _event is InputEventMouseButton and _event.button_index == MOUSE_BUTTON_LEFT and not _event.pressed:
        return true

    return false


static func check_mouse_right_click(_event):
    if _event is InputEventMouseButton and _event.button_index == MOUSE_BUTTON_RIGHT and _event.pressed:
        return true

    return false


static func check_mouse_right_release(_event):
    if _event is InputEventMouseButton and _event.button_index == MOUSE_BUTTON_RIGHT and not _event.pressed:
        return true

    return false


static func check_press_udlr() -> Vector2:
    var _control_vector = Vector2.ZERO

    if Input.is_action_pressed("ui_left"):
        _control_vector += Vector2.LEFT
    elif Input.is_action_pressed("ui_right"):
        _control_vector += Vector2.RIGHT

    if Input.is_action_pressed("ui_up"):
        _control_vector += Vector2.UP
    elif Input.is_action_pressed("ui_down"):
        _control_vector += Vector2.DOWN

    return _control_vector


static func check_mouse_scroll() -> float:
    if Input.is_action_just_released("ui_mouse_wheel_up"):
        return 1.0
    elif Input.is_action_just_released("ui_mouse_wheel_down"):
        return -1.0

    return 0.0
