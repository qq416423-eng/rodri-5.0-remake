class_name HeartAvatarButton extends CommonButton

@onready var content_node: Label = $Content

func _custom_ready():
    var _version = ProjectSettings.get("application/config/version")
    CommonUtils.set_text(content_node, content_node.text.replace("#{version}", _version))
