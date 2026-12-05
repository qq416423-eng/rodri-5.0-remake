# 正在坠机的修改

class_name BSThCrossbowData extends BSBaseData






const SHOT_ACCURACY = 80
const CRIT_PROB: = 0.08
const CRIT_ATK_RATIO: = 1.8
const WEIGHT: = 4.5
const SHOT_COUNT = 55

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)


const ATK_3 = int(165 * (1 + 80 * BSSoldierConfig.BASE_STRENGTH_ATK_FACTOR))
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 800
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const th_crossbow_list = {
    "th_crossbow_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_crossbow/th_crossbow_0001.png", 
        "name": "战士弩", 
        "atk": int(1.0 * ATK_3), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.ALL]
        }, 
    }, 
    "th_crossbow_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_crossbow/th_crossbow_0002.png", 
        "name": "猎人弩", 
        "atk": int(1.0 * ATK_2), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "price": int(1.0 * PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "th_crossbow_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_crossbow/th_crossbow_0003.png", 
        "name": "巨弩", 
        "atk": int(1.1 * ATK_4), 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT * 1.2, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "cavalvy_forbid": true, 
        "price": int(1.2 * PRICE_4), 
        "star": 4, 
    }, 
    "th_crossbow_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_crossbow/th_crossbow_0004.png", 
        "name": "卡兰特重弩", 
        "atk": int(1.0 * ATK_4) + 4, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "weight": WEIGHT * 1.1, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY * 1.0), 
        "price": int(1.02 * PRICE_4), 
        "star": 4, 
    }, 
    "th_crossbow_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_crossbow/th_crossbow_0005.png", 
        "flyer_path": "res://resource/bs/soldierPart/weapon/th_crossbow/flyer/th_crossbow_0005.png", 
        "name": "萨仁的狙击弩", 
        "atk": int(1.0 * ATK_6), 
        "crit_prob": CRIT_PROB + 0.05, 
        "crit_atk_ratio": CRIT_ATK_RATIO + 0.5, 
        "cavalvy_forbid": true, 
        "weight": WEIGHT * 1.2, 
        "shot_count": SHOT_COUNT, 
        "shot_accuracy": int(SHOT_ACCURACY + 10), 
        "shot_radian": 10, 
        "want_attack_range": 1050, 
        "flyer_speed": 90, 
        "attack_range": 1050, 
        "price": int(1.12 * PRICE_6), 
        "star": 6, 
        "remark": "卡兰特工匠技术的极致体现. 通过对绞弦材质的改进与弩臂弧度的几何校准, 彻底打破了普通弩射程的瓶颈. 对于萨仁来说, 只要眼睛看得到的地方, 就是这把弩的行刑场."
    },
    "th_crossbow_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_crossbow/th_crossbow_0006.png",
        "name": "白银手弩",
        "atk": int(0.95 * ATK_5),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "practise_mobile": 20,
        "weight": WEIGHT * 0.8,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.0),
        "price": int(1.36 * PRICE_4),
        "star": 5,
        "remark": "得益于近乎严苛的轻量化设计, 它极其适合在飞驰的骏马背上单手平稳端起, 优雅地扣动扳机. 弩身通体采用纯银镀层, 美轮美奂, 也是公爵用来彰显高贵身份的工艺品."
    },
    # MOD: 新增床弩 — 四族共通升级兵种的专属武器
    "th_crossbow_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_crossbow/th_crossbow_0007.png",
        "name": "床弩",
        "atk": int(6.0 * ATK_3),
        "crit_prob": 0.3,
        "crit_atk_ratio": 3.5,
        "attack_speed_plus": -0.75,
        "weight": WEIGHT * 2.0,
        "shot_count": 25,
        "shot_accuracy": int(SHOT_ACCURACY * 1.3),
        "want_attack_range": 1070,
        "flyer_speed": 70,
        "attack_range": 1070,
        "wall_damage_mult": 10.0,
        "wall_crit_atk_ratio": 5.6,
        "cavalvy_forbid": true,
        "melee_forbid": true,
        "straight_shot": true,
        "price": int(3.0 * PRICE_3),
        "star": 3,
        "remark": "一种安装在支架上的大型弩, 需要脚踩上弦. 射程可与火枪媲美, 威力巨大, 一箭可贯穿重甲. 虽然射速缓慢且无法在马背上使用, 但对城墙有着毁灭性的破坏力(1000%加成)."
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return th_crossbow_list

static func get_uid_list() -> Array:
    return get_data().keys()
