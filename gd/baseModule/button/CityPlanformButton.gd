class_name CityPlanformButton extends "res://gd/baseModule/BaseTextureButton.gd"

@export var special_build_name: String

var func_type: String

signal bpressed(_node)

func _ready():
    func_type = self.name.replace("Button", "")
    CommonUtils.update_texture2(icon_node, LocationConstants.get_city_location_type_config(func_type).icon)
    if StringUtils.is_empty(content):
        content = LocationConstants.get_city_location_type_config(func_type).button_name

    CommonUtils.set_text(name_node, content)

func _on_pressed():
    GlobalSoundManager.play_sfx(sound_type)
    emit_signal("bpressed", self)
