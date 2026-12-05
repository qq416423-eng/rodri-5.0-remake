class_name PartSelectButton extends Control

@onready var select_button_node: BaseSelectButton = $SelectButton
@onready var name_node: Label = $SelectButton / Name
@onready var cover_effect_node: NinePatchRect = $SelectButton / CoverEffect

var init_font_color = Color.WHITE
var value = ""

signal c_pressed(_node)

func _ready() -> void :
    init_font_color = name_node.modulate

func init(_name: String, _value: String) -> void :
    CommonUtils.set_text(name_node, _name)
    value = _value


func choose(_immediately: = true) -> void :
    select_button_node.is_pressed = true
    _on_select_button_b_pressed(_immediately)


func _on_select_button_b_pressed(_immediately = false) -> void :
    var _time: float = 0.15
    if _immediately:
        _time = 0.0

    var _tween = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.tween_property(select_button_node, "position:x", -32, _time)
    _tween.parallel().tween_property(cover_effect_node, "modulate:a", 1.0, _time)
    _tween.parallel().tween_property(name_node, "modulate", Color.WHITE, _time)
    c_pressed.emit(self)

func unchoose():
    select_button_node.cancel()
    var _tween = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.tween_property(select_button_node, "position:x", 0, 0.15)
    _tween.parallel().tween_property(cover_effect_node, "modulate:a", 0.0, 0.15)
    _tween.parallel().tween_property(name_node, "modulate", init_font_color, 0.15)
