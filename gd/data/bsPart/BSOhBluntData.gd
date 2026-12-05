class_name BSOhBluntData extends BSBaseData

const HIT_RATIO: = 0.7
const CRIT_PROB: = 0.25
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 2.0
const ATTACK_RANGE = 30

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 130
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 450
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const oh_blunt_list = {
    "oh_blunt_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_blunt/oh_blunt_0001.png", 
        "name": "军士钝器", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
    }, 
    "oh_blunt_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_blunt/oh_blunt_0002.png", 
        "name": "棒槌", 
        "atk": int(1.0 * ATK_1), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_1), 
        "star": 1, 
        "remark": "我这一棒槌下去你可能扛不住", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_blunt_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_blunt/oh_blunt_0003.png", 
        "name": "图格的狼牙锤", 
        "atk": int(0.95 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "capture_prob": 0.7, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_blunt_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_blunt/oh_blunt_0004.png", 
        "name": "惩戒之锤", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
    }, 
    "oh_blunt_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_blunt/oh_blunt_0005.png", 
        "name": "烙魂之锤", 
        "atk": int(1.05 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.2 * PRICE_4), 
        "star": 4, 
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return oh_blunt_list

static func get_uid_list() -> Array:
    return get_data().keys()
