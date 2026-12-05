class_name BannerEmblemSelectButton extends Control

@onready var lord_banner_for_select_node: LordBanner = $LordBannerForSelect
@onready var button_node: BaseSelectButton = $Button

var banner_config: = {}

signal choose_sign(node: BannerEmblemSelectButton)

func init(_banner_config: Dictionary) -> void :
    banner_config = _banner_config
    lord_banner_for_select_node.init_by_banner_config(_banner_config)

func update_emblem_color(_color: Color) -> void :
    lord_banner_for_select_node.update_emblem_color(_color)

func get_emblem_code() -> String:
    return banner_config.emblem_code

func choose() -> void :
    button_node.choose(false)

func unchoose() -> void :
    button_node.cancel()

func _on_button_b_pressed() -> void :
    choose_sign.emit(self)
