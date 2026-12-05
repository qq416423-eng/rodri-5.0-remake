# 正在坠机的修改

class_name BSThBowData extends BSBaseData




const SHOT_ACCURACY = 75
const CRIT_PROB: = 0.08
const CRIT_ATK_RATIO: = 1.8
const WEIGHT: = 4
const SHOT_COUNT = 55

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 115
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 700
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const th_bow_list = {
    "th_bow_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0001.png",
        "name": "罗奥弓",
        "atk": int(1.5 * ATK_3),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.0 * PRICE_3),
        "star": 3,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO,
        },
    },
    "th_bow_0001_02": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0001.png",
        "cover_path": "res://resource/bs/soldierPart/weapon/th_bow/cover/th_bow_0006.png",
        "name": "罗奥弓",
        "atk": int(1.5 * ATK_3) + 4,
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.05 * PRICE_3),
        "star": 3,
        "color": Color(0.75, 0.75, 0.8, 1),
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO,
        },
    },
    "th_bow_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0002.png",
        "flyer_path": "res://resource/bs/soldierPart/weapon/th_bow/flyer/th_bow_0002.png",
        "name": "玛门的财富猎取者",
        "atk": int(1.62 * ATK_6),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.3),
        "price": int(1.0 * PRICE_6),
        "attack_speed_plus": 0.05,
        "capture_prob": 0.4,
        "knock_back": 20,
        "star": 6,
    },
    "th_bow_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0001.png",
        "name": "猎人弓",
        "atk": int(1.5 * ATK_2),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT - 5,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.0 * PRICE_2),
        "remark": "打猎必备",
        "star": 2,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL,
        },
    },
    "th_bow_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0004.png",
        "flyer_path": "res://resource/bs/soldierPart/weapon/th_bow/flyer/th_bow_0004.png",
        "name": "幽影骑士弓",
        "atk": int(1.68 * ATK_5),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 1.2,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.1 * PRICE_5),
        "remark": "大力士想要拉开这弓都费力",
        "cavalvy_forbid": true,
        "star": 5,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO,
        },
    },
    "th_bow_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0005.png",
        "flyer_path": "res://resource/bs/soldierPart/weapon/th_bow/flyer/th_bow_0005.png",
        "name": "幽影骑士弓",
        "atk": int(1.68 * ATK_5),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 1.2,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.1 * PRICE_5),
        "remark": "大力士想要拉开这弓都费力",
        "cavalvy_forbid": true,
        "star": 5,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO,
        },
    },
    "th_bow_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0007.png",
        "name": "追风者",
        "atk": int(1.62 * ATK_4),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.05 * PRICE_4),
        "star": 4,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO,
        },
    },
    "th_bow_0008": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0008.png",
        "name": "追风者",
        "atk": int(1.62 * ATK_4) + 4,
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.1 * PRICE_4),
        "star": 4,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO,
        },
    },
    "th_bow_0009": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0009.png",
        "name": "银月弓",
        "atk": int(1.8 * ATK_6),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT - 10,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.0 * PRICE_6),
        "remark": "这把弓由传奇制弓师 - 罗兰亲手打造，传说其灵感来自于夜空中的银月, 至于为何会落入森蚺手中, 无人知晓, 或许是因为这把武器, 才让赛尔科成为了森蚺?",
        "star": 6,
    },
    "th_bow_0010": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0010.png",
        "name": "马尔克轻型弓",
        "atk": int(1.48 * ATK_3),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 0.8,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.05 * PRICE_3),
        "star": 3,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA,
        },
    },
    "th_bow_0011": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0011.png",
        "name": "马尔克轻型弓",
        "atk": int(1.47 * ATK_3) + 3,
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 0.8,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.1 * PRICE_3),
        "star": 3,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA,
        },
    },
    "th_bow_0012": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0012.png",
        "name": "马尔克红鹰弓",
        "atk": int(1.65 * ATK_4),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 0.7,
        "shot_count": SHOT_COUNT - 8,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.05 * PRICE_4),
        "star": 4,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA,
        },
    },
    "th_bow_0013": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0013.png",
        "name": "马尔克红鹰弓",
        "atk": int(1.65 * ATK_4) + 4,
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 0.7,
        "shot_count": SHOT_COUNT - 8,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.05 * PRICE_4),
        "star": 4,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA,
        },
    },
    "th_bow_0014": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0014.png",
        "name": "沙鲁克战士弓",
        "atk": int(1.45 * ATK_3),
        "crit_prob": CRIT_PROB + 0.03,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.05 * PRICE_3),
        "star": 3,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK,
        },
    },
    "th_bow_0015": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0015.png",
        "name": "沙鲁克战士弓",
        "atk": int(1.45 * ATK_3) + 3,
        "crit_prob": CRIT_PROB + 0.03,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.1 * PRICE_3),
        "star": 3,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK,
        },
    },
    "th_bow_0016": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0016.png",
        "name": "驭风者",
        "atk": int(1.5 * ATK_5) - 2,
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(0.95 * PRICE_5),
        "star": 5,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO,
        },
    },
    "th_bow_0017": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0017.png",
        "name": "马尔克红鹰远袭弓",
        "atk": int(1.62 * ATK_5),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 0.7,
        "shot_count": SHOT_COUNT - 8,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.0 * PRICE_5),
        "star": 5,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA,
        },
    },
    "th_bow_0018": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0018.png",
        "flyer_path": "res://resource/bs/soldierPart/weapon/th_bow/flyer/th_bow_0018.png",
        "name": "星辰弓",
        "atk": int(1.62 * ATK_6),
        "crit_prob": CRIT_PROB + 0.05,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.1 * PRICE_6),
        "star": 6,
    },
    "th_bow_0019": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0019.png",
        "name": "苍穹御鹰弓",
        "atk": int(1.63 * ATK_5),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 1.0,
        "shot_count": SHOT_COUNT + 5,
        "shot_accuracy": int(SHOT_ACCURACY * 1.2),
        "price": int(1.05 * PRICE_5),
        "star": 5,
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA,
        },
    },
    "th_bow_0020": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0020.png",
        "flyer_path": "res://resource/bs/soldierPart/weapon/th_bow/flyer/th_bow_0020.png",
        "name": "血饲黑棘",
        "atk": int(1.4 * ATK_6),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "weight": WEIGHT * 1.0,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.4),
        "on_kill_atk_boost_30s": 0.15,
        "price": int(1.52 * PRICE_6),
        "star": 6,
    },
    "th_bow_0021": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_bow/th_bow_0021.png",
        "flyer_path": "res://resource/bs/soldierPart/weapon/th_bow/flyer/th_bow_0021.png",
        "name": "血翎神鹰",
        "atk": int(1.0 * ATK_6),
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "stun_prop": 0.1,
        "stun_second": 3.0,
        "weight": WEIGHT * 1.0,
        "shot_count": SHOT_COUNT,
        "shot_accuracy": int(SHOT_ACCURACY * 1.0),
        "price": int(1.0 * PRICE_6),
        "star": 6,
        "remark": "\"逃跑，只是在浪费你最后的体力\" - 乌仁图娅"
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return th_bow_list

static func get_uid_list() -> Array:
    return get_data().keys()
