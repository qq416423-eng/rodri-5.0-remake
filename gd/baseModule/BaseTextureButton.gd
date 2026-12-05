@tool
class_name CommonButton extends TextureButton

@onready var icon_node = $Icon
@onready var name_node = $Name
@onready var tip_root_node: Marker2D = $TipRoot

const BUBBLE_TIP_NODE = preload("res://tscn/common/BubbleTip.tscn")

@export var icon: Texture
@export var content: String
@export var need_reset_icon_size = true

@export var int_list: Array[int] = []
@export var show_icon: = true
@export var sound_type: SoundConstants.SFX_NAME = SoundConstants.SFX_NAME.BUTTON_CLICK_0001
@export var tip: = "tip"
@export var custom_tip_position: = false
@export var tip_positon: Vector2 = Vector2(0, 0)
@export var font_color: Color = Color.WHITE

var last_pressed_time: = -10000
var cooldown_time: = SystemConfig.BUTTON_COOLDOWN_TIME

signal custom_pressed()

func _ready():
    if icon_node != null and icon != null:
        icon_node.texture = icon
        if need_reset_icon_size:
            icon_node.size = self.size

    if StringUtils.is_not_empty(content):
        CommonUtils.set_text(name_node, content)

    if not show_icon and icon_node != null:
        icon_node.hide()

    if custom_tip_position:
        tip_root_node.position = tip_positon

    CommonUtils.update_self_color(name_node, font_color)

    _custom_ready()

func enable(_enable: bool) -> void :
    self.disabled = not _enable

func disable():
    enable(false)

func cancel_disable():
    enable(true)

func update_icon(_path: String):
    if icon_node != null:
        CommonUtils.update_texture2(icon_node, _path)

func show_tip():
    var _node: BubbleTip = BUBBLE_TIP_NODE.instantiate()
    tip_root_node.add_child(_node)
    _node.cshow(tip, CommonConstants.DIRECTION_ENUM.RIGHT)

func _custom_ready():
    pass

func _on_pressed() -> void :
    var now: = Time.get_ticks_msec()
    if now - last_pressed_time < cooldown_time:

        return

    last_pressed_time = now

    GlobalSoundManager.play_sfx(sound_type)
    custom_pressed.emit()
