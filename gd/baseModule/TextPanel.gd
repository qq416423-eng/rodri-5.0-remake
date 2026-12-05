class_name TextPanel extends PanelContainer

@onready var text_node: Label = $Text

func update_text(_text: String) -> void :
    CommonUtils.set_text(text_node, _text)
