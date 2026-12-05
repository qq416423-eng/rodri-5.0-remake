class_name BSOhAxeData extends BSBaseData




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

const HIT_RATIO: = 0.7
const CRIT_PROB: = 0.25
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 2.0
const ATTACK_RANGE = 35

const oh_axe_list = {
    "oh_axe_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0001.png", 
        "name": "赛娜战士斧", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.0 * PRICE_3), 

        "attack_range": ATTACK_RANGE, 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_axe_0001_02": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0001_02.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_axe/cover/oh_axe_0008.png", 
        "name": "赛娜战士斧", 
        "atk": int(1.02 * ATK_3), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.05 * PRICE_3), 

        "attack_range": ATTACK_RANGE, 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_axe_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0002.png", 
        "name": "猎人斧", 
        "atk": int(0.9 * ATK_2), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 0.9 * WEIGHT, 
        "price": int(0.9 * PRICE_2), 

        "attack_range": ATTACK_RANGE, 
        "remark": "拥有它, 可以在树林中披荆斩棘", 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_axe_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0003.png", 
        "name": "赛娜精英战斧", 
        "atk": int(1.0 * ATK_4), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.0 * PRICE_4), 

        "attack_range": ATTACK_RANGE, 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_axe_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0004.png", 
        "name": "爱丽丝战斧", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "attack_range": ATTACK_RANGE, 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_axe_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0005.png", 
        "name": "爱丽丝战斧", 
        "atk": int(1.02 * ATK_5), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.05 * PRICE_5), 
        "attack_range": ATTACK_RANGE, 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_axe_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0006.png", 
        "name": "赛娜步兵斧", 
        "atk": int(1.0 * ATK_2), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.0 * PRICE_2), 

        "attack_range": ATTACK_RANGE, 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_axe_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0007.png", 
        "name": "赛娜步兵斧", 
        "atk": int(1.02 * ATK_2), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.0 * PRICE_2), 

        "attack_range": ATTACK_RANGE, 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_axe_0009": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0009.png", 
        "name": "罗奥战士斧", 
        "atk": int(1.05 * ATK_2), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.1 * PRICE_2), 

        "attack_range": ATTACK_RANGE, 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_axe_0010": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0010.png", 
        "name": "罗奥战士斧", 
        "atk": int(1.07 * ATK_2), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.15 * PRICE_2), 

        "attack_range": ATTACK_RANGE, 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_axe_0011": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0011.png", 
        "name": "罗奥钢制战斧", 
        "atk": int(1.05 * ATK_4), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.1 * PRICE_4), 

        "attack_range": ATTACK_RANGE, 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_axe_0012": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0001_02.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_axe/cover/oh_axe_0012.png", 
        "name": "护卫斧", 
        "atk": int(1.0 * ATK_3) - 3, 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 0.9 * WEIGHT, 
        "price": int(0.98 * PRICE_3), 
        "color": Color.GRAY, 

        "attack_range": ATTACK_RANGE, 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "oh_axe_0013": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0013.png", 
        "name": "海曜战斧", 
        "atk": int(1.1 * ATK_5), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.2 * PRICE_5), 

        "attack_range": ATTACK_RANGE, 
        "star": 5, 
    }, 
    "oh_axe_0014": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0014.png", 
        "name": "炽阳战斧", 
        "atk": int(1.0 * ATK_6), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "shield_pierce": 6.0, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.0 * PRICE_6), 

        "attack_range": ATTACK_RANGE, 
        "star": 6, 
    }, 
    "oh_axe_0015": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0015.png", 
        "name": "苍穹御鹰战斧", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 0.8 * WEIGHT, 
        "price": int(1.05 * PRICE_5), 
        "attack_range": ATTACK_RANGE, 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "oh_axe_0016": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0016.png", 
        "name": "萨仁的钢制战斧", 
        "atk": int(0.97 * ATK_5), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB + 0.05, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "shield_pierce": 5.0, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.25 * PRICE_5), 
        "attack_range": ATTACK_RANGE, 
        "star": 5, 
    }, 
    "oh_axe_0017": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_axe/oh_axe_0017.png", 
        "name": "海曜捍卫者战斧", 
        "atk": int(1.03 * ATK_5), 
        "hit_ratio": 1.0 * HIT_RATIO, 
        "crit_prob": 1.0 * CRIT_PROB, 
        "crit_atk_ratio": 1.0 * CRIT_ATK_RATIO, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.1 * PRICE_5), 
        "attack_range": ATTACK_RANGE + 5, 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return oh_axe_list

static func get_uid_list() -> Array:
    return get_data().keys()
