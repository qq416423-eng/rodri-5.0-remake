class_name SoldierInfoInterface extends Control

@onready var soldier_equipment_adjusted_interface_node: SoldierEquipmentAdjustedInterface =$InfoRoot / SoldierEquipmentAdjustedInterface
@onready var soldier_prop_interface_node: SoldierPropInterface =$InfoRoot / PropInterface / BaseScrollContainer / SoldierPropInterface

func init_by_simple_json(_simple_json: Dictionary)-> void:
    var _soldier_prop: BSSoldierProp = SoldierUtils.get_bs_soldier_prop(_simple_json)
    init_by_soldier_prop(_soldier_prop)

func init_by_uid(_uid: String)-> void:
    var _soldier_prop: BSSoldierProp = SoldierUtils.get_bs_soldier_prop_by_uid(_uid)
    init_by_soldier_prop(_soldier_prop)

func init_by_soldier_prop(_soldier_prop: BSSoldierProp)-> void:
    soldier_equipment_adjusted_interface_node.init(_soldier_prop)
    soldier_prop_interface_node.init(_soldier_prop)

func cshow()-> void:
    self.show()

func _clear()-> void:
    soldier_equipment_adjusted_interface_node.clear()

func _chide()-> void:
    self.hide()
    _clear()

func _on_close_button_pressed()-> void:
    _chide()