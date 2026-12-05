class_name BSHelmetData extends BSBaseData






const HEAVY_HELMET_WEIGHT: = 5
const LIGHT_HELMET_WEIGHT: = 2

const HEAVY_HELMET_DEF_1: = int(HEAVY_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const HEAVY_HELMET_DEF_2: = int(HEAVY_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const HEAVY_HELMET_DEF_3: = 120
const HEAVY_HELMET_DEF_4: = int(HEAVY_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const HEAVY_HELMET_DEF_5: = int(HEAVY_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const HEAVY_HELMET_DEF_6: = int(HEAVY_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const HEAVY_HELMET_PRICE_1: = int(HEAVY_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const HEAVY_HELMET_PRICE_2: = int(HEAVY_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const HEAVY_HELMET_PRICE_3: = 750
const HEAVY_HELMET_PRICE_4: = int(HEAVY_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const HEAVY_HELMET_PRICE_5: = int(HEAVY_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const HEAVY_HELMET_PRICE_6: = int(HEAVY_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const LIGHT_HELMET_DEF_1 = int(LIGHT_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const LIGHT_HELMET_DEF_2 = int(LIGHT_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const LIGHT_HELMET_DEF_3 = 60
const LIGHT_HELMET_DEF_4 = int(LIGHT_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const LIGHT_HELMET_DEF_5 = int(LIGHT_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const LIGHT_HELMET_DEF_6 = int(LIGHT_HELMET_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const LIGHT_HELMET_PRICE_1: = int(LIGHT_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const LIGHT_HELMET_PRICE_2: = int(LIGHT_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const LIGHT_HELMET_PRICE_3: = 450
const LIGHT_HELMET_PRICE_4: = int(LIGHT_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const LIGHT_HELMET_PRICE_5: = int(LIGHT_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const LIGHT_HELMET_PRICE_6: = int(LIGHT_HELMET_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const helmet_list = {
    "helmet_0001": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0001.png", 
        "name": "雄鹰铁质头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_3), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(0.95 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.ALL]
        }, 
    }, 
    "helmet_0002": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0002.png", 
        "name": "罗奥轻型头盔", 
        "def": 0, 
        "crit_def": int(1.0 * LIGHT_HELMET_DEF_3), 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0002_02": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0044.png", 
        "name": "罗奥轻型头盔", 
        "def": 0, 
        "crit_def": int(1.05 * LIGHT_HELMET_DEF_3), 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.05 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0003": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0003.png", 
        "name": "绿色兜帽", 
        "def": 0, 
        "crit_def": int(1.0 * LIGHT_HELMET_DEF_1), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_1), 
        "star": 1, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0004": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0004.png", 
        "name": "棕色围脖兜帽", 
        "def": int(0.2 * LIGHT_HELMET_DEF_1), 
        "crit_def": int(1.0 * LIGHT_HELMET_DEF_1), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.2 * LIGHT_HELMET_PRICE_1), 
        "star": 1, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0005": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0005.png", 
        "name": "白色兜帽", 
        "def": 0, 
        "crit_def": int(1.0 * LIGHT_HELMET_DEF_1), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_1), 
        "star": 1, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0006": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0006.png", 
        "name": "盗贼鹿皮帽", 
        "def": 0, 
        "crit_def": int(0.9 * LIGHT_HELMET_DEF_2), 
        "weight": 0.7 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 
        "remark": "盗贼: 很暖和", 
    }, 
    "helmet_0007": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0007.png", 
        "name": "熊头头盔", 
        "def": int(0.1 * HEAVY_HELMET_DEF_4), 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "remark": "内部是铁锁环制成, 外部使用被猎杀的熊头, 是勇士的象征, 之后也出现过假冒的熊头"
    }, 
    "helmet_0008": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0008.png", 
        "name": "锁子头盔", 
        "def": int(0.1 * HEAVY_HELMET_DEF_3), 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_3), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "remark": "有点咯头, 但是贴合性很好", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "helmet_0008_02": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0008.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0047.png", 
        "name": "锁子头盔", 
        "def": int(0.1 * HEAVY_HELMET_DEF_3), 
        "crit_def": int(0.95 * HEAVY_HELMET_DEF_3), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "remark": "有点咯头, 但是贴合性很好", 
        "color": Color(0.75, 0.8, 0.8, 1), 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "helmet_0011": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0011.png", 
        "name": "熊头头盔", 
        "def": int(0.1 * HEAVY_HELMET_DEF_4), 
        "crit_def": int(0.95 * HEAVY_HELMET_DEF_4), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "remark": "内部是铁锁环制成, 外部使用被猎杀的熊头, 是勇士的象征, 之后也出现过假冒的熊头"
    }, 
    "helmet_0012": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0012.png", 
        "name": "飞翼弓箭手头盔", 
        "def": 0, 
        "crit_def": int(0.95 * LIGHT_HELMET_DEF_4), 
        "attack_speed_plus_th_bow": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_TH_BOW_4_LOW, 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_4), 
        "star": 4, 
    }, 
    "helmet_0013": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0012.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0013.png", 
        "name": "飞翼弓箭手头盔", 
        "def": 0, 
        "crit_def": int(0.95 * LIGHT_HELMET_DEF_4), 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_4), 
        "attack_speed_plus_th_bow": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_TH_BOW_4_LOW, 
        "color": Color(0.7, 0.8, 0.8, 1), 
        "star": 4, 
    }, 
    "helmet_0014": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0014.png", 
        "name": "护眼铁盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_3), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "remark": "深受海寇们的喜爱"
    }, 
    "helmet_0015": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0015.png", 
        "name": "牛角盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "remark": "海寇憧憬的头盔"
    }, 
    "helmet_0016": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0016.png", 
        "name": "护卫轻甲盔", 
        "def": 0, 
        "crit_def": int(1.05 * LIGHT_HELMET_DEF_2), 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 
        "remark": "护卫: 保镖工资能不能给多点?", 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0017": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0017.png", 
        "name": "护卫轻甲盔", 
        "def": 0, 
        "crit_def": int(1.1 * LIGHT_HELMET_DEF_2), 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.15 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 
        "remark": "护卫: 保镖工资能不能给多点?", 
        "color": Color(0.75, 0.8, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0018": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0018.png", 
        "name": "护卫铁质头盔", 
        "def": int(0.15 * HEAVY_HELMET_DEF_3), 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_3), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0019": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0018.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0019.png", 
        "name": "护卫铁质头盔", 
        "def": int(0.2 * HEAVY_HELMET_DEF_3), 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_3), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "color": Color(0.75, 0.8, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0020": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0020.png", 
        "name": "护卫队长头盔", 
        "def": int(0.15 * HEAVY_HELMET_DEF_4), 
        "crit_def": int(0.85 * HEAVY_HELMET_DEF_4), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "remark": "护卫队长: 就露一对眼睛, 看你怎么打我?!", 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0021": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0020.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0021.png", 
        "name": "护卫队长头盔", 
        "def": int(0.15 * HEAVY_HELMET_DEF_4), 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_4), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "remark": "护卫队长: 就露一对眼睛, 看你怎么打我?!", 
        "color": Color(0.75, 0.8, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "helmet_0022": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0022.png", 
        "name": "爱丽丝战斗女仆发饰", 
        "def": 0, 
        "crit_def": int(0.2 * LIGHT_HELMET_DEF_5), 
        "attack_speed_plus": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_4, 
        "weight": 0.1 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.2 * LIGHT_HELMET_PRICE_5), 
        "star": 5, 
        "remark": "这东西, 也有防御力?!", 
        "desert_resistance": 30, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0023": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0023.png", 
        "name": "爱丽丝战斗女仆发饰", 
        "def": 0, 
        "crit_def": int(0.2 * LIGHT_HELMET_DEF_5), 
        "attack_speed_plus": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_4, 
        "weight": 0.1 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.2 * LIGHT_HELMET_PRICE_5), 
        "star": 5, 
        "remark": "这东西, 也有防御力?!", 
        "desert_resistance": 30, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0024": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0024.png", 
        "name": "爱丽丝战斗女仆发饰", 
        "def": 0, 
        "crit_def": int(0.2 * LIGHT_HELMET_DEF_5), 
        "attack_speed_plus": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_4, 
        "weight": 0.1 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.2 * LIGHT_HELMET_PRICE_5), 
        "star": 5, 
        "remark": "这东西, 也有防御力?!", 
        "desert_resistance": 30, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0025": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0025.png", 
        "name": "幽影骑士兜帽", 
        "def": int(0.5 * LIGHT_HELMET_DEF_5), 
        "crit_def": int(0.5 * LIGHT_HELMET_DEF_5), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_5), 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5, 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5, 
        "star": 5, 
        "remark": "隐藏于黑暗之中", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0026": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0026.png", 
        "name": "幽影骑士兜帽", 
        "def": int(0.5 * LIGHT_HELMET_DEF_5), 
        "crit_def": int(0.5 * LIGHT_HELMET_DEF_5), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_5), 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5, 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5, 
        "star": 5, 
        "remark": "隐藏于黑暗之中", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0027": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0027.png", 
        "name": "赛娜步兵盔", 
        "def": 0, 
        "crit_def": int(0.72 * HEAVY_HELMET_DEF_2), 
        "weight": 0.6 * HEAVY_HELMET_WEIGHT, 
        "price": int(0.8 * HEAVY_HELMET_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0028": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0028.png", 
        "name": "赛娜步兵盔", 
        "def": 0, 
        "crit_def": int(0.75 * HEAVY_HELMET_DEF_2), 
        "weight": 0.6 * HEAVY_HELMET_WEIGHT, 
        "price": int(0.85 * HEAVY_HELMET_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0029": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0029.png", 
        "name": "赛娜圣盾盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_3), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0030": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0030.png", 
        "name": "赛娜圣盾盔", 
        "def": 0, 
        "crit_def": int(1.06 * HEAVY_HELMET_DEF_3), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0031": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0031.png", 
        "name": "赛娜轻骑兵盔", 
        "def": 0, 
        "crit_def": int(0.8 * HEAVY_HELMET_DEF_2), 
        "weight": 0.65 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_2), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0032": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0032.png", 
        "name": "赛娜轻骑兵盔", 
        "def": 0, 
        "crit_def": int(0.85 * HEAVY_HELMET_DEF_2), 
        "weight": 0.65 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_2), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0033": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0033.png", 
        "name": "风暴骑兵头盔", 
        "def": int(0.15 * HEAVY_HELMET_DEF_4), 
        "crit_def": int(0.85 * HEAVY_HELMET_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": 0.9 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0034": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0034.png", 
        "name": "风暴骑兵头盔", 
        "def": int(0.15 * HEAVY_HELMET_DEF_4), 
        "crit_def": int(0.85 * HEAVY_HELMET_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": 0.9 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0035": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0035.png", 
        "name": "赛娜弩手盔", 
        "def": 0, 
        "crit_def": int(0.8 * HEAVY_HELMET_DEF_2), 
        "weight": 0.8 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0036": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0036.png", 
        "name": "赛娜弩手锅盔", 
        "def": 0, 
        "crit_def": int(0.85 * HEAVY_HELMET_DEF_3), 
        "weight": 0.8 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0037": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0036.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0037.png", 
        "color": Color(0.75, 0.8, 0.8, 1), 
        "name": "赛娜弩手锅盔", 
        "def": 0, 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_3), 
        "weight": 0.8 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0038": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0038.png", 
        "name": "艾德拉斯亲卫队巨盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.2 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.2 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0039": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0039.png", 
        "name": "艾德拉斯亲卫队带翼巨盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.2 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.2 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0040": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0040.png", 
        "name": "艾德拉斯亲卫队巨盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.2 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.2 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0041": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0041.png", 
        "name": "艾德拉斯亲卫队带翼巨盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.2 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.2 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0042": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0042.png", 
        "name": "罗奥轻甲盔", 
        "def": 0, 
        "crit_def": int(0.95 * LIGHT_HELMET_DEF_2), 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0043": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0043.png", 
        "name": "罗奥轻甲盔", 
        "def": 0, 
        "crit_def": int(0.98 * LIGHT_HELMET_DEF_2), 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0045": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0045.png", 
        "name": "风行者头盔", 
        "def": 0, 
        "crit_def": int(1.0 * LIGHT_HELMET_DEF_4), 
        "attack_speed_plus_th_bow": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_TH_BOW_4_LOW, 
        "weight": 0.9 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0046": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0046.png", 
        "name": "风行者头盔", 
        "def": 0, 
        "crit_def": int(1.0 * LIGHT_HELMET_DEF_4), 
        "attack_speed_plus_th_bow": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_TH_BOW_4_LOW, 
        "weight": 0.9 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0048": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0048.png", 
        "name": "铁血战士头盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_4), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_4, 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0049": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0048.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0049.png", 
        "name": "铁血战士头盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_4), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_4, 
        "star": 4, 
        "color": Color(0.8, 0.8, 0.8, 1), 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0050": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0050.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0050.png", 
        "name": "露西安纳近卫队头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": 1 * HEAVY_HELMET_WEIGHT, 
        "price": int(1 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0051": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0051.png", 
        "name": "格洛菲斯的面罩", 
        "def": 0, 
        "crit_def": int(0.3 * LIGHT_HELMET_DEF_5), 
        "weight": 0.15 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.5 * LIGHT_HELMET_PRICE_5), 

        "attack_speed_plus": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_5_HIGH_2, 
        "star": 5, 
        "remark": "强盗头目 - 格洛菲斯的标志性物件之一: 这块红色布巾, 是商人界噩梦的象征. 传言当商人看见一个用红色布巾遮面的身影, 都会被吓破胆, 甚至直接投降. "\
+ "\"有次我干了票大的, 有幸被格洛菲斯邀请共进晚餐, 我看见了面罩下面有一条长长的刀疤的脸\" - 来自一个资深强盗的谈资", 
    }, 
    "helmet_0052": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0052.png", 
        "name": "绿影兜帽", 
        "def": int(0.1 * LIGHT_HELMET_DEF_5), 
        "crit_def": int(0.6 * LIGHT_HELMET_DEF_5), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.5 * LIGHT_HELMET_PRICE_5), 


        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5, 
        "star": 5, 
        "remark": "与森林融为一体, 洞察一切", 
    }, 
    "helmet_0053": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0053.png", 
        "name": "金角兽王战盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_6), 
        "weight": 1.5 * HEAVY_HELMET_WEIGHT, 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
        "remark": "双头鲨凯尔最珍惜的宝物之一, 来自前海寇首领:黑潮奥斯塔, 这位曾经的海上霸主被双头鲨兄妹合力斩杀, 他的所有收藏品, 连同地位, 一并被篡位者夺走. 这顶头盔是海寇界最强战士的证明"
    }, 
    "helmet_0054": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0054.png", 
        "name": "银角兽王战盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_5), 
        "attack_damage_plus_th_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_6, 
        "weight": 1.3 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "remark": "前海寇首领: 黑潮奥斯塔珍藏的宝物之一, [金角兽王战盔]被双头鲨兄妹中的哥哥夺去, 而[银角兽王战盔]则归于妹妹莫瑞娅所有, 这顶头盔是海寇界顶级战士的证明"
    }, 
    "helmet_0055": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0055.png", 
        "name": "牧民兜帽", 
        "def": int(0.2 * LIGHT_HELMET_DEF_1), 
        "crit_def": int(1.0 * LIGHT_HELMET_DEF_1), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.2 * LIGHT_HELMET_PRICE_1), 
        "star": 1, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0056": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0056.png", 
        "name": "深色牧民兜帽", 
        "def": int(0.2 * LIGHT_HELMET_DEF_1), 
        "crit_def": int(1.0 * LIGHT_HELMET_DEF_1), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.2 * LIGHT_HELMET_PRICE_1), 
        "star": 1, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0057": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0057.png", 
        "name": "沙漠头巾", 
        "def": 0, 
        "crit_def": int(0.5 * LIGHT_HELMET_DEF_1), 
        "weight": 0.1 * LIGHT_HELMET_WEIGHT, 
        "price": int(0.5 * LIGHT_HELMET_PRICE_1), 
        "star": 1, 

        "desert_resistance": 50, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0058": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0058.png", 
        "name": "沙漠头巾", 
        "def": 0, 
        "crit_def": int(0.5 * LIGHT_HELMET_DEF_1), 
        "weight": 0.1 * LIGHT_HELMET_WEIGHT, 
        "price": int(0.5 * LIGHT_HELMET_PRICE_1), 
        "star": 1, 

        "desert_resistance": 50, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0059": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0059.png", 
        "name": "猎人厚兜帽", 
        "def": 0, 
        "crit_def": int(0.95 * LIGHT_HELMET_DEF_2), 
        "weight": 0.7 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.05 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0060": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0060.png", 
        "name": "猎人厚兜帽", 
        "def": 0, 
        "crit_def": int(0.95 * LIGHT_HELMET_DEF_2), 
        "weight": 0.7 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.05 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0061": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0061.png", 
        "name": "马尔克轻甲盔", 
        "def": 0, 
        "crit_def": int(0.6 * HEAVY_HELMET_DEF_3), 
        "weight": 0.55 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0062": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0062.png", 
        "name": "马尔克轻甲盔", 
        "def": 0, 
        "crit_def": int(0.62 * HEAVY_HELMET_DEF_3), 
        "weight": 0.55 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0063": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0063.png", 
        "name": "马尔克轻甲盔", 
        "def": 0, 
        "crit_def": int(0.6 * HEAVY_HELMET_DEF_3), 
        "weight": 0.55 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0064": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0064.png", 
        "name": "马尔克轻甲盔", 
        "def": 0, 
        "crit_def": int(0.62 * HEAVY_HELMET_DEF_3), 
        "weight": 0.55 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0065": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0065.png", 
        "name": "马尔克红鹰盔", 
        "def": 0, 
        "crit_def": int(0.72 * HEAVY_HELMET_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "weight": 0.6 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.16 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0066": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0066.png", 
        "name": "马尔克红鹰盔", 
        "def": 0, 
        "crit_def": int(0.72 * HEAVY_HELMET_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "weight": 0.6 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.16 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0067": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0067.png", 
        "name": "马尔克黑鹰盔", 
        "def": 0, 
        "crit_def": int(1.1 * HEAVY_HELMET_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": 1.1 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.2 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0068": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0067.png", 
        "name": "马尔克黑鹰盔", 
        "def": 0, 
        "crit_def": int(1.1 * HEAVY_HELMET_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": 1.1 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.2 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0069": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0069.png", 
        "name": "沙鲁克战士头巾", 
        "def": int(0.1 * LIGHT_HELMET_DEF_2), 
        "crit_def": int(0.6 * LIGHT_HELMET_DEF_2), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0070": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0070.png", 
        "name": "沙鲁克战士头巾", 
        "def": int(0.1 * LIGHT_HELMET_DEF_2), 
        "crit_def": int(0.65 * LIGHT_HELMET_DEF_2), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0070_02": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0070_02.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0080.png", 
        "name": "沙鲁克战士头巾", 
        "def": int(0.1 * LIGHT_HELMET_DEF_2), 
        "crit_def": int(0.65 * LIGHT_HELMET_DEF_2) + 1, 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_2), 
        "star": 2, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0071": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0071.png", 
        "name": "沙鲁克战士头巾", 
        "def": 0, 
        "crit_def": int(0.65 * LIGHT_HELMET_DEF_3), 
        "weight": 0.3 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0072": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0072.png", 
        "name": "沙鲁克战士头巾", 
        "def": 0, 
        "crit_def": int(0.67 * LIGHT_HELMET_DEF_3), 
        "weight": 0.3 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0073": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0073.png", 
        "name": "沙鲁克战士头巾", 
        "def": 0, 
        "crit_def": int(0.69 * LIGHT_HELMET_DEF_3), 
        "weight": 0.3 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.1 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0073_02": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0073_02.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0081.png", 
        "name": "沙鲁克战士头巾", 
        "def": 0, 
        "crit_def": int(0.69 * LIGHT_HELMET_DEF_3) - 1, 
        "weight": 0.3 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.05 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0074": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0074.png", 
        "name": "沙鲁克狂战士围脖", 
        "def": int(0.2 * LIGHT_HELMET_DEF_4), 
        "crit_def": 0, 

        "desert_resistance": 40, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4_HIGH, 
        "weight": 0.3 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0075": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0075.png", 
        "name": "沙鲁克狂战士围脖", 
        "def": int(0.2 * LIGHT_HELMET_DEF_4), 
        "crit_def": 0, 

        "desert_resistance": 40, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_4_HIGH, 
        "weight": 0.3 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0076": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0076.png", 
        "name": "漠霆禁卫头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_4, 

        "desert_resistance": 20, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.15 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0077": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0077.png", 
        "name": "苍狼钢制头盔", 
        "def": 0, 
        "crit_def": int(0.95 * HEAVY_HELMET_DEF_4), 
        "weight": 0.95 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0078": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0078.png", 
        "name": "白色苍狼头盔", 
        "def": 0, 
        "crit_def": int(1.05 * LIGHT_HELMET_DEF_3), 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.05 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0079": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0079.png", 
        "name": "红色苍狼头盔", 
        "def": 0, 
        "crit_def": int(1.05 * LIGHT_HELMET_DEF_3) + 1, 
        "weight": 1.0 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.05 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0082": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0082.png", 
        "name": "沙鲁克护卫头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_3) - 4, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 

        "desert_resistance": 20, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0083": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0083.png", 
        "name": "噩兆头盔", 
        "def": int(0.05 * HEAVY_HELMET_DEF_6), 
        "crit_def": int(0.95 * HEAVY_HELMET_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0084": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0084.png", 
        "name": "黑色巨盔", 
        "def": 0, 
        "crit_def": int(0.95 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": 1.05 * HEAVY_HELMET_WEIGHT, 
        "price": int(0.95 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
    }, 
    "helmet_0085": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0085.png", 
        "name": "黑色巨盔", 
        "def": 0, 
        "crit_def": int(0.95 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": 1.05 * HEAVY_HELMET_WEIGHT, 
        "price": int(0.95 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
    }, 
    "helmet_0086": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0086.png", 
        "name": "卡姆拉宝石头饰", 
        "def": 0, 
        "crit_def": 0, 
        "weight": 0.2 * LIGHT_HELMET_WEIGHT, 
        "price": int(2.0 * HEAVY_HELMET_PRICE_6), 
        "attack_speed_plus": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_6, 
        "star": 6, 

        "desert_resistance": 100, 
        "remark": "镶嵌着罕见红色卡姆拉宝石的头饰, 蕴藏神秘降温之力. 即便在酷热如焚的沙漠中, 也能令佩戴者保持清凉如春. 传说此石只在火焰之海中孕育, 世间流传极少, 是行走荒漠者梦寐以求的珍宝."
    }, 
    "helmet_0087": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0087.png", 
        "name": "金弩护卫盔", 
        "def": 0, 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_5), 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5_LOW, 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5_LOW, 
        "weight": 0.8 * HEAVY_HELMET_WEIGHT, 
        "price": int(0.95 * HEAVY_HELMET_PRICE_5), 
        "desert_resistance": 25, 
        "star": 5, 
    }, 
    "helmet_0088": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0088.png", 
        "name": "烙魂教兜帽", 
        "def": 0, 
        "crit_def": int(0.8 * LIGHT_HELMET_DEF_3), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 
    }, 
    "helmet_0089": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0089.png", 
        "name": "烙魂教兜帽", 
        "def": 0, 
        "crit_def": int(0.8 * LIGHT_HELMET_DEF_3) + 1, 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.02 * LIGHT_HELMET_PRICE_3), 
        "star": 3, 
    }, 
    "helmet_0090": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0090.png", 
        "name": "烙魂教铁面兜帽", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
    }, 
    "helmet_0091": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0091.png", 
        "name": "烙魂教铁面兜帽", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
    }, 
    "helmet_0092": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0092.png", 
        "name": "卡兰特护鼻盔", 
        "def": 0, 
        "crit_def": int(1.02 * HEAVY_HELMET_DEF_4), 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
    }, 
    "helmet_0093": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0093.png", 
        "name": "卡兰特战士盔", 
        "def": 0, 
        "crit_def": int(0.95 * HEAVY_HELMET_DEF_3) + 1, 
        "weight": LIGHT_HELMET_WEIGHT * 0.9, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_3), 
        "star": 3, 
    }, 
    "helmet_0094": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0094.png", 
        "name": "卡兰特带羽饰盔", 
        "def": 0, 
        "crit_def": int(1.02 * HEAVY_HELMET_DEF_4), 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
    }, 
    "helmet_0095": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0095.png", 
        "name": "黯金战盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6, 
        "base_strength_plus": EquipmentPropConfig.HELMET_BASE_STRENGTH_PLUS_6, 
        "weight": HEAVY_HELMET_WEIGHT * 1.1, 
        "price": int(1.4 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0096": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0096.png", 
        "name": "露西安纳橡影战盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_5), 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
    }, 
    "helmet_0097": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0097.png", 
        "name": "驭风者兜帽", 
        "def": 0, 
        "crit_def": int(0.5 * LIGHT_HELMET_DEF_5), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_5), 
        "attack_speed_plus_th_bow": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_TH_BOW_5, 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0098": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0098.png", 
        "name": "铁誓者头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_5) - 2, 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0099": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0099.png", 
        "name": "赛娜影盾盔", 
        "def": int(0.05 * HEAVY_HELMET_DEF_4), 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_4, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0100": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0100.png", 
        "name": "飓风骑兵盔", 
        "def": int(0.15 * HEAVY_HELMET_DEF_5), 
        "crit_def": int(0.85 * HEAVY_HELMET_DEF_5), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "weight": 0.9 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0101": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0101.png", 
        "name": "赛娜钢制锅盔", 
        "def": 0, 
        "crit_def": int(0.85 * HEAVY_HELMET_DEF_4), 
        "weight": 0.8 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_4), 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0102": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0102.png", 
        "name": "马尔克红鹰镶革盔", 
        "def": 0, 
        "crit_def": int(0.7 * HEAVY_HELMET_DEF_5), 
        "weight": 0.6 * HEAVY_HELMET_WEIGHT, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "price": int(1.15 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0103": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0103.png", 
        "name": "马尔克红鹰镶革盔", 
        "def": 0, 
        "crit_def": int(0.7 * HEAVY_HELMET_DEF_5), 
        "weight": 0.6 * HEAVY_HELMET_WEIGHT, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "price": int(1.15 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0104": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0104.png", 
        "name": "马尔克黑鹰御卫盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_5), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "weight": 1.1 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0105": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0105.png", 
        "name": "沙鲁克死斗者头巾", 
        "def": int(0.2 * LIGHT_HELMET_DEF_5), 
        "crit_def": 0, 
        "weight": 0.3 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_5), 

        "desert_resistance": 40, 
        "attack_damage_plus_th_melee": 0.05, 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0106": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0106.png", 
        "name": "沙鲁克死斗者头巾", 
        "def": int(0.2 * LIGHT_HELMET_DEF_5), 
        "crit_def": 0, 
        "weight": 0.3 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_5), 

        "desert_resistance": 40, 
        "attack_damage_plus_th_melee": 0.05, 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0107": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0107.png", 
        "name": "曜炎禁卫头盔", 
        "def": 0, 
        "crit_def": int(1.01 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 


        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0108": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0108.png", 
        "name": "马梅里诺的金盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_speed_plus": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_6_LOW, 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.23 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0109": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0109.png", 
        "name": "星辰面具", 
        "def": 0, 
        "crit_def": int(0.8 * HEAVY_HELMET_DEF_6), 
        "weight": LIGHT_HELMET_WEIGHT, 
        "price": int(0.8 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0110": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0110.png", 
        "name": "海曜之环", 
        "def": 0, 
        "crit_def": int(0.2 * LIGHT_HELMET_DEF_5), 

        "base_agile_plus": EquipmentPropConfig.HELMET_BASE_AGILE_PLUS_5, 
        "weight": 0.2 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.14 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
    }, 
    "helmet_0111": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0111.png", 
        "name": "苍穹之冕", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_6, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.22 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0112": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0112.png", 
        "name": "狼魂盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.11 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0113": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0113.png", 
        "name": "炽阳战盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_6_HIGH, 
        "price": int(1.2 * HEAVY_HELMET_PRICE_6), 
        "desert_resistance": 20, 
        "star": 6, 
    }, 
    "helmet_0114": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0114.png", 
        "name": "沙鹰战盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "price": int(1.11 * HEAVY_HELMET_PRICE_6), 
        "desert_resistance": 20, 
        "star": 6, 
    }, 
    "helmet_0115": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0115.png", 
        "name": "星辰之环", 
        "def": 0, 
        "crit_def": int(0.2 * LIGHT_HELMET_DEF_6), 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_6_HIGH, 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_6_HIGH, 
        "weight": 0.2 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.55 * LIGHT_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0116": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0116.png", 
        "name": "狮面金盔", 
        "def": int(0.1 * HEAVY_HELMET_DEF_5), 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_5), 
        "attack_damage_plus_th_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "desert_resistance": 20, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0117": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0117.png", 
        "name": "狮面金盔", 
        "def": int(0.1 * HEAVY_HELMET_DEF_5), 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_5), 
        "attack_damage_plus_th_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "desert_resistance": 20, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0118": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0118.png", 
        "name": "狮面金盔", 
        "def": int(0.1 * HEAVY_HELMET_DEF_5), 
        "crit_def": int(0.9 * HEAVY_HELMET_DEF_5), 
        "attack_damage_plus_th_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "desert_resistance": 20, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0119": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0119.png", 
        "name": "苍穹御鹰眉心坠", 
        "def": int(0.0 * LIGHT_HELMET_DEF_5), 
        "crit_def": int(0.0 * LIGHT_HELMET_DEF_5), 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5_HIGH, 
        "weight": 0.1 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.2 * LIGHT_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0120": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0120.png", 
        "name": "伏击者面罩", 
        "def": 0, 
        "crit_def": int(0.8 * LIGHT_HELMET_DEF_6), 
        "bow_lethal_strike_5000_rate": EquipmentPropConfig.HELMET_LETHAL_STRIKE_RATE_6_PLUS, 
        "weight": 0.8 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.4 * LIGHT_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0121": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0121.png", 
        "name": "法典执行者头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "melee_stun_prop_plus": 0.05, 
        "weight": 0.8 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.24 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
    }, 
    "helmet_0122": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0122.png", 
        "name": "鹫喙钢盔", 
        "def": 0, 
        "crit_def": int(0.95 * HEAVY_HELMET_DEF_5), 
        "bow_crossbow_shot_accuracy": 15, 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5_LOW, 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.HEMLET_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5_LOW, 
        "weight": 0.9 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.55 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "remark": "产自卡兰特的精密重型头盔, 萨仁将其面甲修改为鹫喙状, 让佩戴者像秃鹫锁定腐肉一般, 死死咬住目标的咽喉.", 
    }, 
    "helmet_0123": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0123.png", 
        "name": "铁律禁锢", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_6), 
        "base_agile_plus": EquipmentPropConfig.HELMET_BASE_AGILE_PLUS_6, 
        "desert_resistance": 10, 
        "weight": 1.1 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.34 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
        "remark": "莫尔德曾面对扎莉娅对其\"视野狭隘\"的嘲讽, 只是冷淡地回应:\"无序的人才会东张西望, 守律的人眼中唯有目标.\"", 
    }, 
    "helmet_0124": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0124.png", 
        "name": "蔷薇礼盔", 
        "def": 0, 
        "crit_def": int(0.98 * HEAVY_HELMET_DEF_5), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.18 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "remark": "风车骑士堂吉诃德曾对礼盔上那几根夸张且飘逸的红白羽饰赞不绝口:\"噢! 公爵! 这羽毛就像天鹅的翅膀!\"", 
    }, 
    "helmet_0125": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0125.png", 
        "name": "马梅里诺誓约者头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_5), 
        "base_agile_plus": EquipmentPropConfig.HELMET_BASE_AGILE_PLUS_5_LOW, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "helmet_0126": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0126.png", 
        "name": "黑山羊骑士头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "buff_duration_bonus_rate": EquipmentPropConfig.BUFF_DURATION_BONUS_RATE_6_LOW, 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6_LOW, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
        "remark": "这顶头盔彻底抛弃了骑士传统的羽饰与圣光徽记, 取而代之的是两具从额前破甲而出的, 布满晦暗符文的巨大黑山羊角."
    }, 
    "helmet_0127": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0127.png", 
        "name": "叶尼塞里禁卫头盔", 
        "def": 0, 
        "crit_def": int(1.03 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": 1.05 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "helmet_0128": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0128.png", 
        "name": "血翎神鹰头饰", 
        "def": 0, 
        "crit_def": int(0.5 * LIGHT_HELMET_DEF_5), 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "base_strength_plus": EquipmentPropConfig.HELMET_BASE_STRENGTH_PLUS_5_HIGH_2, 
        "price": int(1.21 * LIGHT_HELMET_PRICE_5), 
        "star": 5, 
    }, 
    "helmet_0129": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0129.png", 
        "name": "海曜捍卫者头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_5), 
        "base_agile_plus": EquipmentPropConfig.HELMET_BASE_AGILE_PLUS_5_LOW, 
        "weight": 1.0 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.0 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "helmet_0130": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0130.png", 
        "name": "冥蝎兜帽", 
        "def": 0, 
        "crit_def": int(0.5 * LIGHT_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5_HIGH_2, 
        "desert_resistance": 40, 
        "weight": 0.5 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.21 * LIGHT_HELMET_PRICE_5), 
        "star": 5, 
        "remark": "当法赫德拉下兜帽时, 就如同一个没有面孔的死神. 传闻说, 只要你在他的兜帽阴影中看到了他那双犹如毒蝎般冰冷的深褐色眼睛, 你就已经是个死人了."
    }, 
    "helmet_0131": {

        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0131.png", 
        "name": "冥途禁卫兜帽", 
        "def": 0, 
        "crit_def": int(0.9 * LIGHT_HELMET_DEF_5), 
        "attack_speed_plus_th_melee": EquipmentPropConfig.HELMET_WEAPON_ATTACK_SPEED_PLUS_5, 
        "desert_resistance": 30, 
        "weight": 0.9 * LIGHT_HELMET_WEIGHT, 
        "price": int(1.0 * LIGHT_HELMET_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "helmet_0132": {
        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0132.png", 
        "cover_path": "res://resource/bs/soldierPart/helmet/cover/helmet_0132.png", 
        "name": "惊悚头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6, 
        "attack_damage_plus_th_melee": 0.05, 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.1 * HEAVY_HELMET_PRICE_6), 
        "star": 6, 
        "vanish_on_death": true, 
        "mod_fear_set": true, 
        "remark": "狰狞的面部使得每个看到其的人都无法自拔的陷入恐惧之中, 而真正恐怖的不只是头盔还有头盔之下那个使人无法逃脱的恐怖怪物", 
    },
    "helmet_0133": {
        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0038.png", 
        "name": "教廷赤血巨盔", 
        "def": 0, 
        "crit_def": int(1.05 * HEAVY_HELMET_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.2 * HEAVY_HELMET_WEIGHT, 
        "price": int(1.2 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "color": Color(0.05, 0.05, 0.05, 1),
    },
    "helmet_0134": {
        "t_path": "res://resource/bs/soldierPart/helmet/helmet_0098.png", 
        "name": "教廷灰铁头盔", 
        "def": 0, 
        "crit_def": int(1.0 * HEAVY_HELMET_DEF_5) - 2, 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_5, 
        "weight": HEAVY_HELMET_WEIGHT, 
        "price": int(1.05 * HEAVY_HELMET_PRICE_5), 
        "star": 5, 
        "color": Color(0.05, 0.05, 0.05, 1),
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.ARMOUR_SHOP

static func get_data() -> Dictionary:
    return helmet_list

static func get_uid_list() -> Array:
    return get_data().keys()
