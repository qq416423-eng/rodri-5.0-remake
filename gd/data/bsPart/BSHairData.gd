class_name BSHairData extends BSBaseData

const HAIR_COLOR_LIST = [

    {
        "color": Color(0.2, 0.2, 0.2, 1), 
        "weight": 200, 
    }, 
    {
        "color": Color("424242"), 
        "weight": 200, 
    }, 

    {
        "color": Color(0.56, 0.56, 0.56, 1), 
        "weight": 150, 
    }, 

    {
        "color": Color(0.83, 0.83, 0.83, 1), 
        "weight": 150, 
    }, 

    {
        "color": Color("3e2723"), 
        "weight": 200, 
    }, 

    {
        "color": Color("5d4037"), 
        "weight": 200, 
    }, 

    {
        "color": Color(0.57, 0.42, 0.37, 1), 
        "weight": 200, 
    }, 

    {
        "color": Color("6f2d14"), 
        "weight": 200, 
    }, 

    {
        "color": Color("8E3A1A"), 
        "weight": 200, 
    }, 

    {
        "color": Color("a94620"), 
        "weight": 200, 
    }, 

    {
        "color": Color("ffee58"), 
        "weight": 150, 
    }, 

    {
        "color": Color(0.96, 0.93, 0.74, 1), 
        "weight": 150, 
    }, 

    {
        "color": Color("FFA500"), 
        "weight": 5, 
    }, 

    {
        "color": Color("E4D9C3"), 
        "weight": 150, 
    }, 

    {
        "color": Color("840f09"), 
        "weight": 50, 
    }, 

    {
        "color": Color("4dd0e1"), 
        "weight": 5, 
    }, 
    {
        "color": Color("4682B4"), 
        "weight": 5, 
    }, 

    {
        "color": Color("101650"), 
        "weight": 20, 
    }, 

    {
        "color": Color("f48fb1"), 
        "weight": 5, 
    }, 

    {
        "color": Color("72d572"), 
        "weight": 5, 
    }, 

    {
        "color": Color("9400D3"), 
        "weight": 5, 
    }, 
    {
        "color": Color("800080"), 
        "weight": 5, 
    }, 
]

static var HAIR_COLOR_WEIGHT_TOTAL: int = 0

static var MALE_HAIR_CODE_LIST: = []

static var FEMALE_HAIR_CODE_LIST: = []
static var ALL_HAIR_CODE_LIST: = []

const MALE_DORDAR_ROYAL_GUARD_HAIR_CODE_LIST = [
    "hair_0031", "hair_0032", "hair_0033", 
    "hair_0034", "hair_0035", "hair_0036"
]


enum RANDOM_HAIR_TYPE_ENUM{

    MALE, 

    FEMALE, 

    MALE_DORDAR_ROYAL_GUARD, 
}


static func random_hair_color(_hair_code: String) -> Color:
    var _random_num = CommonUtils.random_num2(1, HAIR_COLOR_WEIGHT_TOTAL)
    var _current_num = 0
    for _hair_color_json: Dictionary in HAIR_COLOR_LIST:
        _current_num += _hair_color_json.weight
        if _random_num <= _current_num:
            return _hair_color_json.color

    return HAIR_COLOR_LIST[0].color

static func init_hair_data() -> void :
    for _key: String in hair_list.keys():
        ALL_HAIR_CODE_LIST.append(_key)

        if hair_list.get(_key).gender_list.has(BSSoldierConstants.GENDER_ENUM.MALE):
            MALE_HAIR_CODE_LIST.append(_key)

        if hair_list.get(_key).gender_list.has(BSSoldierConstants.GENDER_ENUM.FEMALE):
            FEMALE_HAIR_CODE_LIST.append(_key)

    var _total: = 0
    for hair_color_json: Dictionary in HAIR_COLOR_LIST:
        _total += hair_color_json.weight

    HAIR_COLOR_WEIGHT_TOTAL = _total

static func get_hair_code_list(_random_hair_type: int) -> Array:
    match _random_hair_type:
        RANDOM_HAIR_TYPE_ENUM.MALE:
            return MALE_HAIR_CODE_LIST
        RANDOM_HAIR_TYPE_ENUM.FEMALE:
            return FEMALE_HAIR_CODE_LIST
        RANDOM_HAIR_TYPE_ENUM.MALE_DORDAR_ROYAL_GUARD:
            return MALE_DORDAR_ROYAL_GUARD_HAIR_CODE_LIST

    return ALL_HAIR_CODE_LIST

const hair_list: = {
    "hair_0011": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0011.png", 
        "name": "寸头", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0001": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0001.png", 
        "name": "寸头和络腮胡", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0002": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0002.png", 
        "name": "背头(短发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0016": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0016.png", 
        "name": "小刘海中分(短发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0020": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0020.png", 
        "name": "凌乱短发", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0003": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0003.png", 
        "name": "背头(短发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0015": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0015.png", 
        "name": "前刺(短发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0024": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0024.png", 
        "name": "背头 + 山羊胡", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0021": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0021.png", 
        "name": "凌乱短发+络腮胡", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0022": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0022.png", 
        "name": "凌乱背头+络腮胡", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0023": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0023.png", 
        "name": "长中分+络腮胡", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0014": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0014.png", 
        "name": "背头狼尾(中长发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0004": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0004.png", 
        "name": "中分(长发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0005": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0005.png", 
        "name": "斜刘海(中长发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0006": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0006.png", 
        "name": "一束(中长发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0017": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0017.png", 
        "name": "凌乱卷发(中长发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0012": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0012.png", 
        "name": "遮眼(中长发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE, BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0013": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0013.png", 
        "name": "斜刘海(中长发)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE, BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0019": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0019.png", 
        "name": "凌乱长发", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE, BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0018": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0018.png", 
        "name": "凌乱长发(带发箍)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE, BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0026": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0026.png", 
        "name": "凌乱长发02", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE, BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0027": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0027.png", 
        "name": "凌乱长发02 + 胡子", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0028": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0028.png", 
        "name": "背头小辫", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE, BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0029": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0029.png", 
        "name": "背头小辫 + 胡子", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0009": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0009.png", 
        "name": "分发小辫", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0008": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0008.png", 
        "name": "马尾", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0010": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0010.png", 
        "name": "双马尾", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0025": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0025.png", 
        "name": "长直发", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0007": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0007.png", 
        "name": "长发", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0030": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0030.png", 
        "name": "大丸子(尾部)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0032": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0032.png", 
        "name": "背头玉米须", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0031": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0031.png", 
        "name": "大胡子背头玉米须", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0034": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0034.png", 
        "name": "小辫(后脑上部)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0033": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0033.png", 
        "name": "大胡子小辫", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0036": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0036.png", 
        "name": "背头(凌乱)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0035": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0035.png", 
        "name": "大胡子背头(凌乱)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0037": {

        "t_path": "res://resource/bs/soldierPart/hair/hair_0037.png", 
        "name": "大丸子头(-45度)", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0038": {
        "t_path": "res://resource/bs/soldierPart/hair/hair_0038.png", 
        "name": "简洁背头", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0039": {
        "t_path": "res://resource/bs/soldierPart/hair/hair_0039.png", 
        "name": "长发大丸子头", 

        "gender_list": [BSSoldierConstants.GENDER_ENUM.FEMALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0040": {
        "t_path": "res://resource/bs/soldierPart/hair/hair_0040.png", 
        "name": "女士短发", 
        "gender_list": [BSSoldierConstants.GENDER_ENUM.MALE], 
        "color_list": HAIR_COLOR_LIST
    }, 
    "hair_0041": {
        "t_path": "res://resource/bs/soldierPart/hair/hair_0041.png", 
        "name": "女士脏辫(乌仁图娅专属)", 
        "gender_list": [], 
        "color_list": HAIR_COLOR_LIST, 
        "visible": false, 
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.OTHER

static func get_data() -> Dictionary:
    return hair_list

static func get_uid_list() -> Array:
    return get_data().keys()
