
extends Control

signal focus()
signal cancel_focus()
signal click()
signal right_click_sign()

signal mobile_drag_sign(_relative)
signal update_camera_zoom_sign(_update_value: float)

func _on_mouse_entered():
    focus.emit()

func _on_mouse_exited():
    cancel_focus.emit()


var mobile_touch_start: = false

var mobile_touch_duration_counter: = 0
var mobile_initial_positions: = []

var mobile_two_finger_distance: float = 0.0


func _physics_process(delta: float) -> void :
    if mobile_touch_start:
        mobile_touch_duration_counter += 1

func _on_gui_input(event):
    if CommonUtils.platform_is_pc():
        _handle_pc_control(event)
    else:
        _handle_mobile_control(event)

func _handle_mobile_control(_event: InputEvent):
    if _event is InputEventScreenTouch:
        if _event.pressed:
            mobile_touch_start = true
            mobile_touch_duration_counter = 0
            if mobile_initial_positions.size() < 2:
                mobile_initial_positions.append(_event.position)




        else:
            if mobile_initial_positions.size() == 1:

                if mobile_touch_start and mobile_touch_duration_counter < MobileConfig.CLICK_TOUCH_DURATION_COUNTER\
and (_event.position - mobile_initial_positions[0]).length_squared() < MobileConfig.CLICK_DISTANCE_MAX_SQUARE:

                    mobile_touch_start = false
                    mobile_initial_positions.clear()
                    click.emit()
                    return

            if mobile_initial_positions.size() > 0:
                mobile_initial_positions.clear()
            mobile_touch_start = false






























func _handle_pc_control(_event) -> void :
    if MouseUtils.check_mouse_left_click(_event):
        click.emit()
    elif MouseUtils.check_mouse_right_click(_event):
        right_click_sign.emit()
