# 正在坠机的修改

class_name BSOhPoleData extends BSBaseData




const HIT_RATIO: = 0.7
const CRIT_PROB: = 0.25
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 2.5
const ATTACK_RANGE = 50

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 130
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 400
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const oh_pole_list = {
    "oh_pole_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0001.png", 
        "name": "战士长矛", 
        "atk": int(ATK_3 * 1.0), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(PRICE_3 * 1.0), 
        "color": CommonConstants.COLOR_ENUM.GRAY, 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_pole_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_pole/cover/oh_pole_0002.png", 
        "name": "长矛", 
        "atk": int(ATK_2 * 0.9), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.85, 
        "price": int(PRICE_2 * 0.9), 
        "star": 2, 
        "remark": "民兵使用武器", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_pole_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0003.png", 
        "name": "护卫长矛", 
        "atk": int(ATK_2 * 1.0), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(PRICE_2 * 1.0), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "oh_pole_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0004.png", 
        "name": "精钢长矛", 
        "atk": int(ATK_4 * 1.0), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(PRICE_4 * 1.0), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_pole_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0005.png", 
        "name": "木矛", 
        "atk": int(ATK_1 * 1.0), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(PRICE_1 * 1.0), 
        "star": 1, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "oh_pole_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0006.png", 
        "name": "木矛", 
        "atk": int(ATK_1 * 1.03), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(PRICE_1 * 1.0), 
        "star": 1, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "oh_pole_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0007.png", 
        "name": "马尔克黑鹰长矛", 
        "atk": int(ATK_4 * 1.12), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(PRICE_4 * 1.1), 
        "attack_bonus_cavalvy": 0.65, 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "oh_pole_0008": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0008.png", 
        "name": "马尔克黑鹰长矛", 
        "atk": int(ATK_4 * 1.15), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(PRICE_4 * 1.1), 
        "attack_bonus_cavalvy": 0.65, 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "oh_pole_0009": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0009.png", 
        "name": "漠霆禁卫长矛", 
        "atk": int(ATK_4 * 1.06), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.2, 
        "price": int(PRICE_4 * 1.15), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "oh_pole_0010": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0010.png", 
        "name": "燎骨金刺", 
        "atk": int(ATK_5 * 1.08), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "attack_bonus_cavalvy": 0.6, 
        "weight": WEIGHT, 
        "price": int(PRICE_5 * 1.3), 
        "star": 5, 
    }, 
    "oh_pole_0011": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0011.png", 
        "name": "马尔克黑鹰御卫长矛", 
        "atk": int(ATK_5 * 1.35), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(PRICE_5 * 1.1), 
        "attack_bonus_cavalvy": 0.65, 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "oh_pole_0012": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_pole/oh_pole_0012.png", 
        "name": "天鹰之矛", 
        "atk": int(ATK_6 * 0.98), 
        "hit_ratio": HIT_RATIO + 0.05, 
        "crit_prob": CRIT_PROB + 0.05, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(PRICE_6 * 1.3), 
        "star": 6, 
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return oh_pole_list

static func get_uid_list() -> Array:
    return get_data().keys()
