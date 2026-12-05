class_name GameInfoInterface extends Control

@onready var unit_tree_interface_node =$SubPageRoot / UnitTreeInterface
@onready var part_select_button_list_for_scroll_node: PartSelectButtonList =$MenuRoot / MenuScrollRoot / PartSelectButtonListForScroll

signal close_page_sign()
signal view_info_sign(_soldier_prop: BSSoldierProp)

func init():
    unit_tree_interface_node.init()
    part_select_button_list_for_scroll_node.select(0, true)

func _on_close_button_pressed():
    hide()
    unit_tree_interface_node.clear()
    close_page_sign.emit()
    self.queue_free()

func _on_unit_tree_interface_view_info_sign(_soldier_prop: BSSoldierProp)-> void:
    view_info_sign.emit(_soldier_prop)