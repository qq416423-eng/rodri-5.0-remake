
class_name MWLocationPlanformBase extends Control

@onready var location_button_root_node = $ButtonRoot / LocationButtonRoot
@onready var location_card_list_node: LocationCardList = $LocationCardList

var choose_node: LocationCard

signal enter_city_location(_node)

func _ready():





    pass

func init_button(_location_code: String) -> void :


    var _build_button_type_list: = LocationUtils.get_build_button_type_list(_location_code)


    var _button_type_list: = WSLocationData.get_button_type_list(_location_code)
    _build_button_type_list.append_array(_button_type_list)

    _mod_insert_shop_card(_build_button_type_list, _location_code)

    location_card_list_node.init(_build_button_type_list)


# MOD: 货铺——有杂货铺的城才出这张卡，插在「杂货铺」卡后面；找不到杂货铺就放末尾。
# 没有杂货铺的城不出这张卡。
func _mod_insert_shop_card(_type_list: Array, _location_code: String) -> void :
    if not EconomyPriceUtils.has_grocery(_location_code):
        return

    var _shop_type: String = LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP
    if _type_list.has(_shop_type):
        return

    var _insert_index: int = _type_list.size()
    for _index in range(_type_list.size()):
        if _type_list[_index] == LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY:
            _insert_index = _index + 1
            break

    _type_list.insert(_insert_index, _shop_type)






func hide_button():
    var _tween = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.tween_property(location_card_list_node, "modulate:a", 0.0, 0.2)

func show_button():
    var _tween = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.tween_property(location_card_list_node, "modulate:a", 1.0, 0.2)
    if CommonUtils.is_not_null(choose_node):
        choose_node.unchoose()
        choose_node = null

func clear():
    location_card_list_node.clear()
    choose_node = null

func _on_location_card_list_choose_sign(_node: LocationCard) -> void :
    choose_node = _node
    hide_button()
    emit_signal("enter_city_location", _node)
