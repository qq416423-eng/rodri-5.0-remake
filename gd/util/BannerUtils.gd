class_name BannerUtils

static func get_shape_pic_path(_shape_code: String) -> String:
    return "res://resource/mw/mwTeam/lordBanner/shape/" + _shape_code + ".png"

static func get_shape_shadow_pic_path(_shape_code: String) -> String:
    return "res://resource/mw/mwTeam/lordBanner/shape/" + _shape_code + "_s.png"

static func get_emblem_pic_path(_emblem_code: String) -> String:
    return "res://resource/mw/mwTeam/lordBanner/emblem/" + _emblem_code + ".png"

static func get_shape_detail_shadow_pic_path(_shape_code: String) -> String:
    return "res://resource/mw/mwTeam/lordBanner/shape/" + _shape_code + "_d.png"

static func random_banner_config() -> Dictionary:
    var _shape_code: String = BannerData.SHAPE_DATA_DIC.keys().pick_random()
    var _shape_color: Color = BannerData.SHAPE_DATA_DIC.get(_shape_code).color.pick_random()
    var _emblem_code: String = BannerData.EMBLEM_DATA_DIC.keys().pick_random()

    var _success: = false
    while ( not _success):
        var _emblem_data: Dictionary = BannerData.EMBLEM_DATA_DIC.get(_emblem_code)
        if CommonUtils.get_value(_emblem_data, "visible", true):
            _success = true
        else:
            _emblem_code = BannerData.EMBLEM_DATA_DIC.keys().pick_random()

    var _emblem_color: Color = BannerData.EMBLEM_DATA_DIC.get(_emblem_code).color.pick_random()

    return {
        "shape_code": _shape_code, 
        "shape_color": _shape_color, 
        "emblem_code": _emblem_code, 
        "emblem_color": _emblem_color, 
    }
