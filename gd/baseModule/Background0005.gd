class_name Background0005 extends NinePatchRect

@onready var title_node = $Title

@export var title: = ""

func _ready():
    CommonUtils.set_text(title_node, title)
    title_node.size.x = size.x
