class_name BSThAxeData extends BSBaseData




const HIT_RATIO: = 0.7
const CRIT_PROB: = 0.25
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 4
const ATTACK_RANGE = 40

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 260
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 700
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const th_axe_list = {
    "th_axe_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0001.png", 
        "name": "双手斧", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_axe_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0002.png", 
        "name": "赛娜双手战斧", 
        "atk": int(1.0 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.1, 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "remark": "你怕是扛不住我一击", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "th_axe_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0003.png", 
        "name": "幽影骑士双手战斧", 
        "atk": int(0.93 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.85, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_axe_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0004.png", 
        "name": "幽影骑士双手战斧", 
        "atk": int(0.93 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.85, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_axe_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0005.png", 
        "name": "铁血战士双手战斧", 
        "atk": int(0.95 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB + 0.05, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.85, 
        "price": int(1.05 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_axe_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0005.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/th_axe/cover/th_axe_0006.png", 
        "name": "铁血战士双手战斧", 
        "atk": int(0.95 * ATK_4) + 5, 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB + 0.05, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.85, 
        "price": int(1.1 * PRICE_4), 
        "star": 4, 
        "color": Color(0.8, 0.8, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_axe_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0007.png", 
        "name": "露西安纳近卫队战戟", 
        "atk": int(1.02 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO + 0.2, 
        "attack_range": ATTACK_RANGE + 5, 
        "weight": WEIGHT * 1.3, 
        "price": int(1.5 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_axe_0008": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0008.png", 
        "name": "血鲨", 
        "atk": int(1.1 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.5, 
        "price": int(1.7 * PRICE_5), 
        "stun_prop": 0.2, 
        "star": 5, 
        "remark": "手柄使用红木制作, 并经过特殊加固剂处理, 斧刃的形状仿照了鲨鱼鳍, 身形巨大威力无比, 外形很有震慑力"
    }, 
    "th_axe_0009": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0009.png", 
        "name": "沙鲁克狂战士之斧", 
        "atk": int(1.05 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.2 * PRICE_4), 

        "shield_pierce": 5.0, 
        "star": 4, 
        "weight_attack_speed_debuff_double": true, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_axe_0010": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0010.png", 
        "name": "沙鲁克狂战士之斧", 
        "atk": int(1.07 * ATK_4) + 5, 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.23 * PRICE_4), 

        "shield_pierce": 5.0, 
        "star": 4, 
        "weight_attack_speed_debuff_double": true, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_axe_0011": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0011.png", 
        "name": "沙鲁克狂战士双刃斧", 
        "atk": int(1.13 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.2 * PRICE_4), 
        "star": 4, 
        "weight_attack_speed_debuff_double": true, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_axe_0012": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0012.png", 
        "name": "沙鲁克狂战士双刃斧", 
        "atk": int(1.13 * ATK_4) + 5, 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.23 * PRICE_4), 
        "star": 4, 
        "weight_attack_speed_debuff_double": true, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_axe_0013": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0013.png", 
        "name": "掠夺者大斧", 
        "atk": int(1.0 * ATK_2), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_axe_0014": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0014.png", 
        "name": "吞噬者大斧", 
        "atk": int(0.95 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.95, 
        "price": int(0.95 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_axe_0015": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0015.png", 
        "name": "沙鲁克绝命之斧", 
        "atk": int(1.02 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.2 * PRICE_5), 

        "shield_pierce": 5.0, 
        "star": 5, 
        "weight_attack_speed_debuff_double": true, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_axe_0016": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0016.png", 
        "name": "狼魂战斧", 
        "atk": int(1.05 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_6), 
        "star": 6, 
    }, 
    "th_axe_0017": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0017.png", 
        "name": "烈阳战斧", 
        "atk": int(0.97 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_speed_plus": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_5, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.05 * PRICE_5), 
        "star": 5, 
    }, 
    "th_axe_0018": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0018.png", 
        "name": "冥蝎战镰", 
        "atk": int(0.9 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "on_kill_atk_boost_30s": 0.04, 
        "weight": WEIGHT * 1.0, 
        "price": int(1.0 * PRICE_6), 
        "star": 6, 
    }, 
    "th_axe_0019": {
        "t_path": "res://resource/bs/soldierPart/weapon/th_axe/th_axe_0019.png", 
        "name": "冥途禁卫战镰", 
        "atk": int(1.03 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.0, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return th_axe_list

static func get_uid_list() -> Array:
    return get_data().keys()
