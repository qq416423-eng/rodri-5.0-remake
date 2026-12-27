class_name CenterMessageInterface extends NinePatchRect

@onready var content_node = $Content
@onready var center_message_timer_node = $CenterMessageTimer
@onready var animation_player_node = $AnimationPlayer

signal show_timeout()

func show_center_message(_str, _seconds):
    center_message_timer_node.stop()
    animation_player_node.stop()
    CommonUtils.set_text(content_node, _str)
    cshow()
    if _seconds > 0:
        center_message_timer_node.start(_seconds)

func cshow():
    self.show()
    self.modulate = Color(1, 1, 1, 1)

func chide():
    self.hide()


# disappear 的末帧回调可能延迟到下一条消息已经显示后。
func hide2() -> void:
    if is_zero_approx(modulate.a):
        chide()


func _on_center_message_timer_timeout():
    animation_player_node.play("disappear")
    emit_signal("show_timeout")
