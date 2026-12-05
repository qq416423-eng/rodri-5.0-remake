@tool
class_name CommonButton2 extends Button

@onready var icon_node = $Icon
@onready var text_node = $Text

@export var cicon: Texture2D
@export var ctext: String

var last_pressed_time: = -10000
var cooldown_time: = SystemConfig.BUTTON_COOLDOWN_TIME

signal custom_pressed()

func _ready():
    if cicon != null:
        CommonUtils.update_texture3(icon_node, cicon)

    if StringUtils.is_not_empty(ctext):
        CommonUtils.set_text(text_node, ctext)


    icon_node.size.y = self.size.y

    text_node.size = Vector2(self.size.x - 16, self.size.y)

func update_text(_text):
    CommonUtils.set_text(text_node, _text)

func _on_pressed() -> void :
    var now: = Time.get_ticks_msec()
    if now - last_pressed_time < cooldown_time:

        return

    last_pressed_time = now

    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0001)
    custom_pressed.emit()
