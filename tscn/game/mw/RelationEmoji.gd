class_name RelationEmoji extends Control

@onready var bubble_tip_node: BubbleTip =$BubbleTip02
@onready var emoji_pic_node: TextureRect =$EmojiPic

@export var tip_direction = CommonConstants.DIRECTION_ENUM.TOP

func _ready()-> void:
    bubble_tip_node.update_direction(tip_direction)
    match tip_direction:
        CommonConstants.DIRECTION_ENUM.DOWN:
            bubble_tip_node.position = Vector2(32, 58)

func init(_relation_value: int)-> void:
    var _relation_value_info: Dictionary = SoldierUtils.get_relation_value_info(_relation_value)

    CommonUtils.update_texture2(emoji_pic_node, _relation_value_info.emoji_path)
    bubble_tip_node.update_text("关系值: " + str(_relation_value) + " (" + _relation_value_info.label + ")")

func hide_tip()-> void:
    bubble_tip_node.chide()

func _on_emoji_button_custom_pressed()-> void:
    if bubble_tip_node.visible:

        hide_tip()
    else:
        bubble_tip_node.cshow02()