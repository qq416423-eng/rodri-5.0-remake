class_name SmallHammerPercentPlugin extends Control

@onready var texture_progress_bar_node: TextureProgressBar = $TextureProgressBar

func update_value(_value) -> void :
    texture_progress_bar_node.value = int(_value)
