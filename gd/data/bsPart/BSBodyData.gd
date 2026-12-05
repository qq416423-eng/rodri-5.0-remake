class_name BSBodyData extends BSBaseData

const BODY_COLOR_LIST = [
    {
        "color": Color(0.94, 0.84, 0.74, 1), 
        "weight": 300, 
    }, 
    {
        "color": Color(0.95, 0.87, 0.83, 1), 
        "weight": 300, 
    }, 
    {
        "color": Color(0.85, 0.75, 0.67, 1), 
        "weight": 200, 
    }, 
    {
        "color": Color(0.96, 0.71, 0.6, 1), 
        "weight": 200, 
    }, 
    {
        "color": Color(0.85, 0.67, 0.54, 1), 
        "weight": 200, 
    }, 
    {
        "color": Color(0.67, 0.54, 0.45, 1), 
        "weight": 100, 
    }, 
    {
        "color": Color(0.66, 0.43, 0.31, 1), 
        "weight": 50, 
    }, 
    {
        "color": Color(0.7, 0.44, 0.25, 1), 
        "weight": 50, 
    }, 
    {
        "color": Color(0.5, 0.39, 0.3, 1), 
        "weight": 200, 
    }, 
    {
        "color": Color(0.47, 0.25, 0.1, 1), 
        "weight": 50, 
    }, 
    {
        "color": Color(0.29, 0.18, 0.08, 1), 
        "weight": 50, 
    }, 
]

static var BODY_COLOR_WEIGHT_TOTAL: int = 0

const body_list = {
    "body_0001": {

        "t_path": "res://resource/bs/soldierPart/body/body_0001.png", 

        "color_list": BODY_COLOR_LIST, 
















    }, 

    "body_0002": {

        "t_path": "res://resource/bs/soldierPart/body/body_0002.png", 

        "color_list": BODY_COLOR_LIST, 
















    }
}

static func init_body_data() -> void :
    var _total: = 0
    for _body_color_json: Dictionary in BODY_COLOR_LIST:
        _total += _body_color_json.weight

    BODY_COLOR_WEIGHT_TOTAL = _total


static func random_body_color() -> Color:
    var _random_num = CommonUtils.random_num2(1, BODY_COLOR_WEIGHT_TOTAL)
    var _current_num = 0
    for _body_color_json: Dictionary in BODY_COLOR_LIST:
        _current_num += _body_color_json.weight
        if _random_num <= _current_num:
            return _body_color_json.color

    return BODY_COLOR_LIST[0].color

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.OTHER

static func get_data() -> Dictionary:
    return body_list

static func get_uid_list() -> Array:
    return get_data().keys()
