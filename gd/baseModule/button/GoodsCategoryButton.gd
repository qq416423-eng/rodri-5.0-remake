class_name GoodsCategoryButton extends Control

@onready var choose_icon_node: TextureRect = $ChooseIcon
@onready var un_choose_icon_node: TextureRect = $UnChooseIcon
@onready var button_node: CommonButton = $Button

@export var choose_icon: Texture2D
@export var unchoose_icon: Texture2D
@export var value: = ""

@export var is_disabled_after_activation: = false

@export var is_switch_style_on_press: = true

var is_choose: = true

signal pressed_sign(_is_choose: bool, _value: String)

func _ready() -> void :
    if choose_icon != null:
        CommonUtils.update_texture3(choose_icon_node, choose_icon)

    if unchoose_icon != null:
        CommonUtils.update_texture3(un_choose_icon_node, unchoose_icon)

func switch(_is_choose: bool) -> void :
    if _is_choose:
        choose_icon_node.show()
        un_choose_icon_node.hide()
        if is_disabled_after_activation:
            button_node.disabled = true
    else:
        choose_icon_node.hide()
        un_choose_icon_node.show()
        if is_disabled_after_activation:
            button_node.disabled = false

    is_choose = _is_choose

func allow_click() -> void :
    button_node.disabled = false

func get_value() -> String:
    return value

func _on_button_pressed() -> void :
    if is_switch_style_on_press:
        switch( not is_choose)
    pressed_sign.emit(is_choose, value)
