class_name SoldierBuffUtils

static func get_buff_type_config(_buff_type_enum: String) -> Dictionary:
    return SoldierBuffConstants.BUFF_TYPE_CONFIG.get(_buff_type_enum)

static func get_buff_preload_node(_buff_type_enum: String) -> PackedScene:
    return get_buff_type_config(_buff_type_enum).preload_node
