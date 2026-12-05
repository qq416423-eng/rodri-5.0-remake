class_name UpgradeIcon extends TextureRect

@onready var animation_player_node = $AnimationPlayer

func show_effect():
    self.show()
    animation_player_node.play("show_effect")

func chide():
    animation_player_node.stop()
    self.hide()
