class_name BSThPoleData extends BSBaseData




const HIT_RATIO: = 0.7
const CRIT_PROB: = 0.25
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 4
const ATTACK_RANGE = 70

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 130
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 650
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const th_pole_list = {
    "th_pole_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_pole/th_pole_0001.png", 
        "name": "战士双手长矛", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
    }, 
    "th_pole_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_pole/th_pole_0002.png", 
        "name": "铁血战士长矛", 
        "atk": int(1.0 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_pole_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_pole/th_pole_0003.png", 
        "name": "铁血战士长矛", 
        "atk": int(1.0 * ATK_4) + 4, 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.05 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_pole_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_pole/th_pole_0004.png", 
        "name": "铁誓者长矛", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return th_pole_list

static func get_uid_list() -> Array:
    return get_data().keys()
