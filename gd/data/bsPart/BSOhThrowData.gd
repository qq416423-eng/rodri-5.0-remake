class_name BSOhThrowData extends BSBaseData




const CRIT_PROB: = 0.2



const CRIT_ATK_RATIO: = 4.0

const WEIGHT: = 4
const SHOT_COUNT = 3

const SHOT_ACCURACY = 60

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 200
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 700
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const oh_throw_list = {
    "oh_throw_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_throw/oh_throw_0001.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/oh_throw/flyer/oh_throw_0001.png", 
        "name": "投掷标枪", 
        "atk": int(1.0 * ATK_3), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "shield_break_ratio": 0.1, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_throw_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_throw/oh_throw_0002.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/oh_throw/flyer/oh_throw_0002.png", 
        "name": "投掷飞斧", 
        "atk": int(1.0 * ATK_2), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "shield_break_ratio": 0.1, 
        "price": int(1.0 * PRICE_2), 

        "throw_rotate": true, 
        "flyer_speed": 40, 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_throw_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_throw/oh_throw_0003.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/oh_throw/flyer/oh_throw_0003.png", 
        "name": "铁血标枪", 
        "atk": int(1.0 * ATK_4), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_throw_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_throw/oh_throw_0003.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_throw/cover/oh_throw_0004.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/oh_throw/flyer/oh_throw_0004.png", 
        "name": "铁血标枪", 
        "atk": int(1.02 * ATK_4), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "price": int(1.05 * PRICE_4), 
        "color": Color(0.7, 0.7, 0.7, 1), 


        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_throw_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_throw/oh_throw_0005.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/oh_throw/flyer/oh_throw_0005.png", 
        "name": "沙鲁克绝命标枪", 
        "atk": int(1.2 * ATK_4), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT * 0.8, 
        "shot_count": SHOT_COUNT - 1, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "price": int(1.1 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "oh_throw_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_throw/oh_throw_0006.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/oh_throw/flyer/oh_throw_0006.png", 
        "name": "漠霆禁卫标枪", 
        "atk": int(0.95 * ATK_4), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "price": int(1.1 * PRICE_4), 
        "stun_prop": 0.3, 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "oh_throw_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_throw/oh_throw_0007.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/oh_throw/flyer/oh_throw_0007.png", 
        "name": "红牙标枪", 
        "atk": int(1.2 * ATK_3), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT * 0.7, 
        "shot_count": SHOT_COUNT - 1, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "oh_throw_0008": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_throw/oh_throw_0008.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/oh_throw/flyer/oh_throw_0008.png", 
        "name": "地狱之矛", 
        "atk": int(0.95 * ATK_6), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "stun_prop": 1.0, 
        "price": int(1.2 * PRICE_6), 
        "star": 6, 
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return oh_throw_list

static func get_uid_list() -> Array:
    return get_data().keys()
