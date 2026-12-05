# 正在坠机的修改

class_name BSThFirearmData extends BSBaseData






const CRIT_PROB: = 0.1
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 8
const SHOT_COUNT = 20

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 800
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 1200
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const th_firearm_list = {
    "th_firearm_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_firearm/th_firearm_0001.png",
        "name": "火绳枪",
        "atk": int(1.0 * ATK_4),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "hit_ratio_min": 0.3,
        "hit_ratio_max": 0.8,

        "misfire_ratio_rain_min": 0.3,
        "misfire_ratio_rain_max": 0.7,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "price": int(1.0 * PRICE_4),
        "star": 4,
        "remark": "重型火绳枪, 附带木质支架"
    },
    "th_firearm_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_firearm/th_firearm_0001.png",
        "name": "自制火绳枪",
        "atk": 640,
        "crit_prob": 0.08,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "hit_ratio_min": 0.3,
        "hit_ratio_max": 0.8,

        "misfire_ratio_rain_min": 0.3,
        "misfire_ratio_rain_max": 0.7,
        "weight": 10,
        "shot_count": SHOT_COUNT,
        "price": int(1.0 * PRICE_3),
        "star": 3,
        "remark": "自制火绳枪"
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return th_firearm_list

static func get_uid_list() -> Array:
    return get_data().keys()
