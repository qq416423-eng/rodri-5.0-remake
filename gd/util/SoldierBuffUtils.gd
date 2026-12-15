class_name SoldierBuffUtils

static func get_buff_type_config(_buff_type_enum: String) -> Dictionary:
    return SoldierBuffConstants.BUFF_TYPE_CONFIG.get(_buff_type_enum)

static func create_buff(_buff_type_enum: String) -> BuffBase:
    # 每次复制独立的持续时间和属性，图标纹理共享。
    return get_buff_type_config(_buff_type_enum).template.duplicate() as BuffBase
