extends "res://gd/baseModule/BaseTextureButton.gd"
class_name DialogueOptionButton



signal cpressed(_option_json)
signal pressed_retract_finish()

var ani_start_position_x = 0
var ani_end_position_x = 400
var option_json
var type
const DRAG_THRESHOLD_PX := 12.0
var _press_pos: Vector2 = Vector2.ZERO
var _drag_canceled: bool = false

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            _press_pos = event.position
            _drag_canceled = false
    elif event is InputEventScreenDrag:
        if event.position.distance_to(_press_pos) > DRAG_THRESHOLD_PX:
            _drag_canceled = true
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _press_pos = event.position
            _drag_canceled = false
    elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
        if event.position.distance_to(_press_pos) > DRAG_THRESHOLD_PX:
            _drag_canceled = true

func _on_pressed():
    if _drag_canceled:
        _drag_canceled = false
        return
    var now: = Time.get_ticks_msec()
    if now - last_pressed_time < cooldown_time:

        return

    last_pressed_time = now

    self.disable()
    emit_signal("cpressed", option_json)

    GlobalSoundManager.play_sfx(sound_type)
    # 切到子菜单时旧按钮已被回收，无需再启动退场动画。
    if is_queued_for_deletion():
        return

    var _tween = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

    _tween.tween_property(self, "position:x", 120, 0.06)
    _tween.tween_callback(self._pressed_retract_finish)

func _pressed_retract_finish():
    emit_signal("pressed_retract_finish")

func init(_option_json: Dictionary) -> void :
    option_json = _option_json
    type = _option_json.otype
    var _type_config = DialogueConstants.OPTION_TYPE_CONFIG.get(type)
    if _type_config == null:
        push_error("DialogueOptionButton.init: OPTION_TYPE_CONFIG 中找不到类型: " + str(type))
        return
    var _oname = _type_config.name
    if _option_json.has("oname"):

        _oname = _option_json.oname
        if _option_json.has("str_from_func"):
            _oname = DialogueUtils.handle_str_from_func(_oname, _option_json.str_from_func)

    if name_node != null:
        CommonUtils.set_text(name_node, _oname)

    if _option_json.has("icon"):
        if icon_node != null:
            CommonUtils.update_texture2(icon_node, _option_json.icon)
    else:
        if icon_node != null:
            CommonUtils.update_texture2(icon_node, _type_config.icon)

func reset():
    self.disabled = false
    self.position.x = 0

func chide():
    var _tween = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.tween_property(self, "position:x", ani_end_position_x, 0.3)
