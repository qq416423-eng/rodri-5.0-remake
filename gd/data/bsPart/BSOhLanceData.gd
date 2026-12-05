class_name BSOhLanceData extends BSBaseData







const HIT_RATIO: = 0.5
const CRIT_PROB: = 0.3
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 5.0
const ATTACK_RANGE = 60
const LANCE_BREAK_PROB = 0.8

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 500
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 800
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const oh_lance_list = {
    "oh_lance_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0001.png", 
        "name": "战斗骑枪", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_lance_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0002.png", 
        "name": "护卫骑枪", 
        "atk": int(0.9 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "oh_lance_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0003.png", 
        "name": "爱丽丝战斗女仆骑枪", 
        "atk": int(0.95 * ATK_5), 
        "hit_ratio": HIT_RATIO * 1.05, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "remark": "很难想象女性也能有这么大的臂力...可想而知爱丽丝女仆骑士是经过了何等严格的训练", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_lance_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0004.png", 
        "name": "爱丽丝战斗女仆骑枪", 
        "atk": int(0.95 * ATK_5), 
        "hit_ratio": HIT_RATIO * 1.05, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "remark": "很难想象女性也能有这么大的臂力...可想而知爱丽丝女仆骑士是经过了何等严格的训练", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_lance_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0005.png", 
        "name": "风暴骑枪", 
        "atk": int(1.0 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_lance_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0006.png", 
        "name": "风暴骑枪", 
        "atk": int(1.02 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_lance_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0007.png", 
        "name": "艾德拉斯亲卫队骑枪", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB * 0.9, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_lance_0008": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0008.png", 
        "name": "轻骑枪", 
        "atk": int(0.7 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB + 0.1, 
        "weight": WEIGHT * 0.65, 
        "price": int(0.9 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_lance_0009": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0009.png", 
        "name": "奴役之枪", 
        "atk": int(0.85 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB * 0.5, 
        "capture_prob": 0.5, 
        "weight": WEIGHT * 1.0, 
        "price": int(1.2 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_lance_0010": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0010.png", 
        "name": "裁决者之枪", 
        "atk": int(0.85 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB * 0.8, 
        "capture_prob": 0.2, 
        "weight": WEIGHT * 1.0, 
        "price": int(1.1 * PRICE_4), 
        "star": 4, 
    }, 
    "oh_lance_0011": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0011.png", 
        "name": "飓风骑枪", 
        "atk": int(0.96 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT, 
        "price": int(0.85 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_lance_0012": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0012.png", 
        "name": "流浪骑士之枪", 
        "atk": int(1.05 * ATK_6), 
        "hit_ratio": HIT_RATIO * 1.2, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT, 
        "price": int(1.2 * PRICE_6), 
        "star": 6, 
    }, 
    "oh_lance_0013": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0013.png", 
        "name": "荒原黑枪", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": HIT_RATIO * 1.2, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_lance_0014": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0014.png", 
        "name": "马梅里诺誓约者骑枪", 
        "atk": int(1.02 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_lance_0015": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0015.png", 
        "name": "黑山羊之枪", 
        "atk": int(0.9 * ATK_6), 
        "hit_ratio": HIT_RATIO + 0.1, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB - 0.4, 
        "kill_guaranteed_melee_hit_seconds": 10, 
        "weight": WEIGHT, 
        "price": int(1.2 * PRICE_6), 
        "star": 6, 
        "remark": "黑山羊象征着背负污名与降下惩罚的暗夜生灵. 这柄沉重的黑铁骑枪是薇诺娜主宰黑夜的兵刃. 一旦战场上出现第一个死于此枪之下的牺牲品, 空气中弥漫的血腥味就会彻底点燃使用者的杀戮本能."
    }, 
    "oh_lance_0016": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_lance/oh_lance_0007.png", 
        "name": "教廷圣白骑枪", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "lance_break_prob": LANCE_BREAK_PROB * 0.9, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_5), 
        "star": 5, 
        "color": Color(0.95, 0.95, 0.95, 1), 
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return oh_lance_list

static func get_uid_list() -> Array:
    return get_data().keys()
