class_name SliderButton extends Control

@onready var value_node: Label = $HBoxContainer / Value
@onready var slider_button_node: HSlider = $HBoxContainer / SliderButton
@onready var content_node: Label = $HBoxContainer / Content

@export var setting_field: = ""
@export var title: = "音效音量"
@export var length_px: = 256

@export var value_get_method_name: = "_get_percent_value_str"

signal change_end_sign(_field: String, _value: int)

func _ready() -> void :
    slider_button_node.custom_minimum_size.x = length_px
    CommonUtils.set_text(content_node, title)

func update_value(_value: int):
    slider_button_node.value = _value
    _on_slider_button_value_changed(_value)


func _on_slider_button_value_changed(_value: float) -> void :

    CommonUtils.set_text(
        value_node, 
        call(value_get_method_name, _value)
    )

func _get_percent_value_str(_value: float) -> String:
    return str(int(_value)) + "%"

func _get_battle_unit_limit_num(_value: float) -> String:
    return str(BattleSceneUtils.get_battle_unit_limit(_value)) + "人"


func _on_slider_button_drag_ended(_value_changed: bool) -> void :
    change_end_sign.emit(setting_field, int(slider_button_node.value))
