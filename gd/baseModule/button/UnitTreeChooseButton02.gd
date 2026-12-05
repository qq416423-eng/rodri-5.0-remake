class_name UnitTreeChooseButton02 extends BaseSelectButton

@onready var name_node = $Name
@onready var unlock_icon_node = $TagRoot / UnlockIcon
@onready var lock_icon_node = $TagRoot / LockIcon
@onready var star_value_node = $Control / StarRoot / Value
@onready var star_value_02_node = $Control / StarRoot02 / Value
@onready var star_root_node = $Control / StarRoot
@onready var star_root_02_node = $Control / StarRoot02

var data = {}

func init(_unit_tree_code: String):
    var _data = UnitTreeConstants.get_unit_tree_data(_unit_tree_code)

    data = _data

    CommonUtils.set_text(name_node, _data.name)
    CommonUtils.set_text(star_value_node, _data.max_star)
    CommonUtils.set_text(star_value_02_node, _data.max_star)
    if _data.max_star >= 5:
        CommonUtils.update_self_color(self, CommonConstants.COLOR_ENUM.LIGHT_VIOLET)
        star_root_node.hide()
        star_root_02_node.show()

func get_code():
    return data.code

func get_unit_tree_name():
    return data.name

func get_max_star():
    return data.max_star

func refresh_data():

    if WSData.unit_tree_is_unlock(get_code()):
        unlock_icon_node.show()
        lock_icon_node.hide()
    else:
        unlock_icon_node.hide()
        lock_icon_node.show()
