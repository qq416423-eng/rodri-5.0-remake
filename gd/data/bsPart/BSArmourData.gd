class_name BSArmourData extends BSBaseData






const HEAVY_ARMOUR_WEIGHT: = 20
const LIGHT_ARMOUR_WEIGHT: = 6


const HEAVY_ARMOUR_DEF_1: = int(HEAVY_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const HEAVY_ARMOUR_DEF_2: = int(HEAVY_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)

const HEAVY_ARMOUR_DEF_3: = 80
const HEAVY_ARMOUR_DEF_4: = int(HEAVY_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const HEAVY_ARMOUR_DEF_5: = int(HEAVY_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const HEAVY_ARMOUR_DEF_6: = int(HEAVY_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const HEAVY_ARMOUR_PRICE_1: = int(HEAVY_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const HEAVY_ARMOUR_PRICE_2: = int(HEAVY_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const HEAVY_ARMOUR_PRICE_3: = 1500
const HEAVY_ARMOUR_PRICE_4: = int(HEAVY_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const HEAVY_ARMOUR_PRICE_5: = int(HEAVY_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const HEAVY_ARMOUR_PRICE_6: = int(HEAVY_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const LIGHT_ARMOUR_DEF_1 = int(LIGHT_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const LIGHT_ARMOUR_DEF_2 = int(LIGHT_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)

const LIGHT_ARMOUR_DEF_3 = 40
const LIGHT_ARMOUR_DEF_4 = int(LIGHT_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const LIGHT_ARMOUR_DEF_5 = int(LIGHT_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const LIGHT_ARMOUR_DEF_6 = int(LIGHT_ARMOUR_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const LIGHT_ARMOUR_PRICE_1: = int(LIGHT_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const LIGHT_ARMOUR_PRICE_2: = int(LIGHT_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const LIGHT_ARMOUR_PRICE_3: = 900
const LIGHT_ARMOUR_PRICE_4: = int(LIGHT_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const LIGHT_ARMOUR_PRICE_5: = int(LIGHT_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const LIGHT_ARMOUR_PRICE_6: = int(LIGHT_ARMOUR_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const armour_list = {
    "armour_0001": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0001.png", 
        "name": "赛娜战士铁甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0001_02": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0001_02.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0012.png", 
        "name": "赛娜战士铁甲", 
        "def": int(1.05 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": int(1.0 * HEAVY_ARMOUR_WEIGHT), 
        "price": int(1.05 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0002": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0002.png", 
        "name": "罗奥皮甲", 
        "def": int(1.0 * LIGHT_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.0 * LIGHT_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0002_02": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0002.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0031.png", 
        "name": "罗奥皮甲", 
        "def": int(1.05 * LIGHT_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.05 * LIGHT_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
        "color": Color(0.59, 0.67, 0.65, 1), 
    }, 
    "armour_0003": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0003.png", 
        "name": "村民服", 
        "def": int(1.0 * LIGHT_ARMOUR_DEF_1), 
        "crit_def": 0, 
        "weight": 0.4 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.0 * LIGHT_ARMOUR_PRICE_1), 
        "star": 1, 
        "remark": "赛娜人流行的衣服", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0004": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0004.png", 
        "name": "村民服", 
        "def": int(1.1 * LIGHT_ARMOUR_DEF_1), 
        "crit_def": 0, 
        "weight": 0.4 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_1), 
        "star": 1, 
        "remark": "赛娜人流行的衣服", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0005": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0005.png", 
        "name": "村民服", 
        "def": int(1.2 * LIGHT_ARMOUR_DEF_1), 
        "crit_def": 0, 
        "weight": 0.4 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.2 * LIGHT_ARMOUR_PRICE_1), 
        "star": 1, 
        "remark": "罗奥人流行的衣服", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0006": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0006.png", 
        "name": "村民服", 
        "def": int(1.1 * LIGHT_ARMOUR_DEF_1), 
        "crit_def": 0, 
        "weight": 0.4 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_1), 
        "star": 1, 
        "remark": "罗奥人流行的衣服", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0007": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0007.png", 
        "name": "猎人皮甲", 
        "def": int(1.0 * LIGHT_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": 0.8 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.0 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "armour_0008": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0008.png", 
        "name": "盗贼皮甲", 
        "def": int(1.05 * LIGHT_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": 0.8 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.05 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 
    }, 
    "armour_0009": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0009.png", 
        "name": "赛娜链甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0009_02": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0009_02.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0010.png", 
        "name": "赛娜链甲", 
        "def": int(1.05 * HEAVY_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.05 * HEAVY_ARMOUR_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0011": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0011.png", 
        "name": "罗奥锁子甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": 0.85 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(0.9 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0011_02": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0011.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0034.png", 
        "name": "罗奥锁子甲", 
        "def": int(0.95 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": 0.85 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(0.95 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
        "color": Color(0.75, 0.8, 0.8, 1), 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0013": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0013.png", 
        "name": "熊皮锁子甲", 
        "def": int(0.8 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": int(0.15 * HEAVY_ARMOUR_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "weight": 0.85 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "remark": "为了美观, 外层使用熊皮作为装饰, 之后也出现过假冒的熊皮", 
    }, 
    "armour_0014": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0014.png", 
        "name": "熊皮锁子甲", 
        "def": int(0.8 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": int(0.15 * HEAVY_ARMOUR_DEF_4), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "weight": 0.85 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "remark": "为了美观, 外层使用熊皮作为装饰, 之后也出现过假冒的熊皮", 
    }, 
    "armour_0015": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0007.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0015.png", 
        "name": "猎人皮甲", 
        "def": int(0.95 * LIGHT_ARMOUR_DEF_2), 
        "crit_def": int(0.05 * LIGHT_ARMOUR_DEF_2), 
        "weight": 0.8 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.0 * LIGHT_ARMOUR_PRICE_2), 
        "color": Color(0.59, 0.67, 0.65, 1), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "armour_0016": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0016.png", 
        "name": "鱼鳞甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "armour_0017": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0017.png", 
        "name": "护卫皮甲", 
        "def": int(1.1 * LIGHT_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "armour_0018": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0018.png", 
        "name": "护卫皮甲", 
        "def": int(1.15 * LIGHT_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.15 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 
        "color": Color(0.75, 0.8, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "armour_0019": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0019.png", 
        "name": "护卫重甲", 
        "def": int(0.85 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": int(0.1 * HEAVY_ARMOUR_DEF_3), 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "armour_0020": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0019.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0020.png", 
        "name": "护卫重甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": int(0.1 * HEAVY_ARMOUR_DEF_3), 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
        "color": Color(0.75, 0.75, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "armour_0021": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0021.png", 
        "name": "精英护卫重甲", 
        "def": int(0.95 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": int(0.1 * HEAVY_ARMOUR_DEF_4), 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "armour_0022": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0021.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0022.png", 
        "name": "精英护卫重甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": int(0.1 * HEAVY_ARMOUR_DEF_4), 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "color": Color(0.75, 0.75, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "armour_0023": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0023.png", 
        "name": "爱丽丝战斗女仆链甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "remark": "别看外表是女仆装, 里面嵌套了一件很精致的链甲", 
        "color": Color(0.75, 0.75, 0.8, 1), 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0024": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0024.png", 
        "name": "爱丽丝战斗女仆链甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "remark": "别看外表是女仆装, 里面嵌套了一件很精致的链甲", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0025": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0025.png", 
        "name": "幽影骑士皮甲", 
        "def": int(0.95 * LIGHT_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.15 * LIGHT_ARMOUR_PRICE_5), 
        "attack_speed_plus": EquipmentPropConfig.ARMOUR_ATTACK_SPEED_PLUS_5, 
        "star": 5, 
        "remark": "老者: 幽影骑士, 最可怕的猎手", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0026": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0026.png", 
        "name": "幽影骑士皮甲", 
        "def": int(0.95 * LIGHT_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.15 * LIGHT_ARMOUR_PRICE_5), 
        "attack_speed_plus": EquipmentPropConfig.ARMOUR_ATTACK_SPEED_PLUS_5, 
        "star": 5, 
        "remark": "老者: 幽影骑士, 最可怕的猎手", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0027": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0027.png", 
        "name": "风暴骑士甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": 0, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0028": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0028.png", 
        "name": "风暴骑士甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": 0, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0029": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0029.png", 
        "name": "艾德拉斯亲卫队重甲", 
        "def": int(1.1 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.15 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.15 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0030": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0030.png", 
        "name": "艾德拉斯亲卫队重甲", 
        "def": int(1.1 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.15 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.15 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0032": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0032.png", 
        "name": "追风者皮甲", 
        "def": int(1.0 * LIGHT_ARMOUR_DEF_4), 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.0 * LIGHT_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0033": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0033.png", 
        "name": "追风者皮甲", 
        "def": int(1.05 * LIGHT_ARMOUR_DEF_4), 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.05 * LIGHT_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0035": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0035.png", 
        "name": "铁血战士之甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": int(0.15 * HEAVY_ARMOUR_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0036": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0035.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0036.png", 
        "name": "铁血战士之甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": int(0.15 * HEAVY_ARMOUR_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "color": Color(0.85, 0.85, 0.85, 1), 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0037": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0037.png", 
        "name": "露西安纳近卫队护甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "remote_hurt_plus": EquipmentPropConfig.ARMOUR_REMOTE_HURT_PLUS_5, 
        "weight": 1.2 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.15 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0038": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0038.png", 
        "name": "露西安纳近卫队遮罩护甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "remote_hurt_plus": EquipmentPropConfig.ARMOUR_REMOTE_HURT_PLUS_5, 
        "weight": 1.2 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.15 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0039": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0039.png", 
        "name": "狂风锁甲", 
        "def": int(1.05 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "weight": 0.6 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.2 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "remark": "为了减轻重量做了不少处理, 但是防御力依然兼顾", 
    }, 
    "armour_0040": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0040.png", 
        "name": "森风披甲", 
        "def": int(1.0 * LIGHT_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.ARMOUR_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.3 * LIGHT_ARMOUR_PRICE_5), 


        "star": 5, 
        "remark": "深棕色的皮甲与绿色披风完美结合, 穿戴者在林间行走时似乎能够感受到树叶的轻微震动和风向的细微变化"
    }, 
    "armour_0041": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0041.png", 
        "name": "兽王铠甲(双肩狼裘)", 
        "def": int(1.05 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6, 
        "weight": 1.15 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.4 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "remark": "双肩覆有狼裘装饰, 只有万夫莫敌的勇士才配穿这身凯甲, 比普通重甲更重但是防御性更好, 还有一个单肩狼裘版本", 
    }, 
    "armour_0042": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0042.png", 
        "name": "兽王铠甲(单肩狼裘)", 
        "def": int(1.03 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_6, 
        "weight": 1.1 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.3 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "remark": "右肩覆有狼裘装饰, 只有万夫莫敌的勇士才配穿这身凯甲, 比普通重甲更重但是防御性更好, 还有一个双肩狼裘版本", 
    }, 
    "armour_0043": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0043.png", 
        "name": "敢死队皮裤", 
        "def": int(0.5 * LIGHT_ARMOUR_DEF_4), 
        "crit_def": 0, 

        "attack_speed_plus": EquipmentPropConfig.ARMOUR_ATTACK_SPEED_PLUS_4, 

        "desert_resistance": 40, 
        "weight": 0.5 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0044": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0044.png", 
        "name": "马尔克村民服", 
        "def": int(0.8 * LIGHT_ARMOUR_DEF_1), 
        "crit_def": 0, 
        "weight": 0.4 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(0.9 * LIGHT_ARMOUR_PRICE_1), 
        "star": 1, 
        "remark": "马尔克人流行的衣服", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0045": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0045.png", 
        "name": "马尔克村民服", 
        "def": int(0.9 * LIGHT_ARMOUR_DEF_1), 
        "crit_def": 0, 
        "weight": 0.4 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(0.8 * LIGHT_ARMOUR_PRICE_1), 
        "star": 1, 
        "remark": "马尔克人流行的衣服", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0046": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0046.png", 
        "name": "沙鲁克长袍", 
        "def": int(0.7 * LIGHT_ARMOUR_DEF_1), 
        "crit_def": 0, 
        "weight": 0.4 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.0 * LIGHT_ARMOUR_PRICE_1), 
        "star": 1, 
        "remark": "沙鲁克人流行的衣服", 

        "desert_resistance": 60, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0047": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0047.png", 
        "name": "沙鲁克长袍", 
        "def": int(0.8 * LIGHT_ARMOUR_DEF_1), 
        "crit_def": 0, 
        "weight": 0.4 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_1), 
        "star": 1, 
        "remark": "沙鲁克人流行的衣服", 

        "desert_resistance": 60, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0048": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0048.png", 
        "name": "马尔克游牧长袍", 
        "def": int(1.05 * LIGHT_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": LIGHT_ARMOUR_WEIGHT * 0.8, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0049": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0049.png", 
        "name": "马尔克游牧长袍", 
        "def": int(1.1 * LIGHT_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": LIGHT_ARMOUR_WEIGHT * 0.8, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0050": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0050.png", 
        "name": "马尔克轻甲", 
        "def": int(0.95 * LIGHT_ARMOUR_DEF_3), 
        "crit_def": int(0.1 * LIGHT_ARMOUR_DEF_3), 
        "weight": LIGHT_ARMOUR_WEIGHT * 0.85, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0051": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0051.png", 
        "name": "马尔克轻甲", 
        "def": int(0.95 * LIGHT_ARMOUR_DEF_3) + 1, 
        "crit_def": int(0.13 * LIGHT_ARMOUR_DEF_3), 
        "weight": LIGHT_ARMOUR_WEIGHT * 0.85, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0052": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0052.png", 
        "name": "马尔克轻甲", 
        "def": int(0.95 * LIGHT_ARMOUR_DEF_3), 
        "crit_def": int(0.16 * LIGHT_ARMOUR_DEF_3), 
        "weight": LIGHT_ARMOUR_WEIGHT * 0.85, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0053": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0053.png", 
        "name": "马尔克轻甲", 
        "def": int(0.95 * LIGHT_ARMOUR_DEF_3) + 1, 
        "crit_def": int(0.19 * LIGHT_ARMOUR_DEF_3), 
        "weight": LIGHT_ARMOUR_WEIGHT * 0.85, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0053_02": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0053_02.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0066.png", 
        "name": "马尔克轻甲", 
        "def": int(0.95 * LIGHT_ARMOUR_DEF_3) + 1, 
        "crit_def": int(0.19 * LIGHT_ARMOUR_DEF_3), 
        "weight": LIGHT_ARMOUR_WEIGHT * 0.85, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0054": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0054.png", 
        "name": "马尔克黑鹰战甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": 0, 

        "cavalry_charge_damage_plus": EquipmentPropConfig.ARMOUR_CAVALRY_CHARGE_DAMAGE_PLUS_4, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0055": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0055.png", 
        "name": "马尔克黑鹰战甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": 0, 

        "cavalry_charge_damage_plus": EquipmentPropConfig.ARMOUR_CAVALRY_CHARGE_DAMAGE_PLUS_4, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0056": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0056.png", 
        "name": "沙鲁克战士袍", 
        "def": int(0.9 * LIGHT_ARMOUR_DEF_2), 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.0 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 

        "desert_resistance": 60, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0057": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0057.png", 
        "name": "沙鲁克战士袍", 
        "def": int(0.9 * LIGHT_ARMOUR_DEF_2) + 1, 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.05 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 

        "desert_resistance": 60, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0057_02": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0057_02.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0064.png", 
        "name": "沙鲁克战士袍", 
        "def": int(0.9 * LIGHT_ARMOUR_DEF_2) + 2, 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.1 * LIGHT_ARMOUR_PRICE_2), 
        "star": 2, 

        "desert_resistance": 60, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0058": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0058.png", 
        "name": "沙鲁克遮罩重甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0059": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0059.png", 
        "name": "沙鲁克遮罩重甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_3) + 2, 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.15 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0059_02": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0059_02.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0065.png", 
        "name": "沙鲁克遮罩重甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_3) + 2, 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.15 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 

        "desert_resistance": 40, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0060": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0060.png", 
        "name": "沙鲁克狂战士皮裤", 
        "def": int(0.4 * LIGHT_ARMOUR_DEF_4), 
        "crit_def": 0, 

        "attack_damage_plus_th_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_4_HIGH, 

        "desert_resistance": 60, 
        "weight": 0.5 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.2 * LIGHT_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0061": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0061.png", 
        "name": "沙鲁克狂战士皮裤", 
        "def": int(0.4 * LIGHT_ARMOUR_DEF_4), 
        "crit_def": 0, 

        "attack_damage_plus_th_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_4_HIGH, 

        "desert_resistance": 60, 
        "weight": 0.5 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.2 * LIGHT_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0062": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0062.png", 
        "name": "沙鲁克狂战士皮裤", 
        "def": int(0.6 * LIGHT_ARMOUR_DEF_4), 
        "crit_def": 0, 
        "weight": 0.5 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.3 * LIGHT_ARMOUR_PRICE_4), 

        "attack_damage_plus_th_melee": 0.06, 
        "star": 4, 

        "desert_resistance": 60, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0063": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0063.png", 
        "name": "漠霆禁卫重甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.2 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 

        "attack_damage_plus_oh_throw": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_OH_THROW_4, 

        "desert_resistance": 20, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0067": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0067.png", 
        "name": "枷王铠", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": int(0.1 * HEAVY_ARMOUR_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "weight": 1 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "remark": "铠甲肩刺象征统治之钉, 胸甲铭刻\"主奴契纹\", 象征不容违抗的支配意志."
    }, 
    "armour_0068": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0068.png", 
        "name": "枷王裁决者盔甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": int(0.08 * HEAVY_ARMOUR_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_4, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
    }, 
    "armour_0069": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0069.png", 
        "name": "枷王裁决者盔甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": int(0.08 * HEAVY_ARMOUR_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_4, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(0.95 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
    }, 
    "armour_0070": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0070.png", 
        "name": "灼鳞蓝纱甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "attack_damage_plus_oh_throw": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_OH_THROW_6_LOW, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "weight": 1 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "desert_resistance": 40, 
    }, 
    "armour_0071": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0071.png", 
        "name": "金弩护卫重甲", 
        "def": int(0.8 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "desert_resistance": 50, 
        "attack_speed_plus_th_crossbow": EquipmentPropConfig.ARMOUR_WEAPON_ATTACK_SPEED_PLUS_5_LOW, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(0.9 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
    }, 
    "armour_0072": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0072.png", 
        "name": "烙魂教重甲袍", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
    }, 
    "armour_0073": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0073.png", 
        "name": "烙魂教重甲袍", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_3) + 1, 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
    }, 
    "armour_0074": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0074.png", 
        "name": "雄鹰铁甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(0.95 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.ALL]
        }, 
    }, 
    "armour_0075": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0075.png", 
        "name": "雄鹰镀金钢甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_4) - 2, 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.05 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.ALL]
        }, 
    }, 
    "armour_0076": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0076.png", 
        "name": "卡兰特遮罩重甲", 
        "def": int(0.8 * HEAVY_ARMOUR_DEF_4), 
        "crit_def": 0, 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.ARMOUR_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.ARMOUR_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "weight": 0.7 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.05 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
    }, 
    "armour_0077": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0077.png", 
        "name": "卡兰特重甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_3), 
        "crit_def": 0, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_3), 
        "star": 3, 
    }, 
    "armour_0078": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0078.png", 
        "name": "黯金王铠", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6, 
        "base_strength_plus": EquipmentPropConfig.ARMOUR_BASE_STRENGTH_PLUS_6, 
        "weight": 1.1 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.3 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "remark": "", 
    }, 
    "armour_0079": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0079.png", 
        "name": "露西安纳橡影铠", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "remark": "", 
    }, 
    "armour_0080": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0080.png", 
        "name": "铁誓者战甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_5) - 2, 
        "crit_def": int(0.15 * HEAVY_ARMOUR_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0081": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0081.png", 
        "name": "赛娜钢甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_4) - 3, 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(0.9 * HEAVY_ARMOUR_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0082": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0082.png", 
        "name": "沙鲁克死斗者皮裤", 
        "def": int(0.5 * LIGHT_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "weight": 0.5 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.2 * LIGHT_ARMOUR_PRICE_5), 

        "attack_damage_plus_th_melee": 0.08, 
        "star": 5, 

        "desert_resistance": 60, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0083": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0083.png", 
        "name": "马梅里诺战甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_speed_plus": EquipmentPropConfig.ARMOUR_ATTACK_SPEED_PLUS_6_LOW, 
        "remote_hurt_plus": EquipmentPropConfig.ARMOUR_REMOTE_HURT_PLUS_5_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.19 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
    }, 
    "armour_0084": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0084.png", 
        "name": "星辰裙甲", 
        "def": int(0.75 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
    }, 
    "armour_0085": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0085.png", 
        "name": "海曜裙甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_agile_plus": EquipmentPropConfig.ARMOUR_BASE_AGILE_PLUS_6_HIGH, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.24 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
    }, 
    "armour_0086": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0086.png", 
        "name": "苍穹战铠", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.HELMET_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "cavalry_charge_damage_plus": EquipmentPropConfig.ARMOUR_CAVALRY_CHARGE_DAMAGE_PLUS_6_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
    }, 
    "armour_0087": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0087.png", 
        "name": "狼魂铠", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6_HIGH, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.11 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
    }, 
    "armour_0088": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0088.png", 
        "name": "炽阳战甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_6_HIGH, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.2 * HEAVY_ARMOUR_PRICE_6), 
        "desert_resistance": 40, 
        "star": 6, 
    }, 
    "armour_0089": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0089.png", 
        "name": "沙鹰战甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.11 * HEAVY_ARMOUR_PRICE_6), 
        "desert_resistance": 40, 
        "star": 6, 
    }, 
    "armour_0090": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0090.png", 
        "name": "星辰战甲", 
        "def": int(1.2 * LIGHT_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_6_HIGH, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.35 * LIGHT_ARMOUR_PRICE_6), 
        "star": 6, 
    }, 
    "armour_0091": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0091.png", 
        "name": "金狮战甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "desert_resistance": 20, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0092": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0092.png", 
        "name": "苍穹御鹰战甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0093": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0093.png", 
        "name": "伏击者披风甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "bow_lethal_strike_5000_rate": EquipmentPropConfig.ARMOUR_LETHAL_STRIKE_RATE_6_PLUS, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.21 * LIGHT_ARMOUR_PRICE_6), 
        "star": 6, 
    }, 
    "armour_0094": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0094.png", 
        "name": "法典执行者盔甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "melee_stun_second_plus": 1, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.25 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
    }, 
    "armour_0095": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0095.png", 
        "name": "卡兰特精致皮革甲", 
        "def": int(0.9 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "attack_speed_plus_th_crossbow": EquipmentPropConfig.ARMOUR_WEAPON_ATTACK_SPEED_PLUS_5, 
        "weight": 0.8 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.2 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
    }, 
    "armour_0096": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0096.png", 
        "name": "铁律基石", 
        "def": int(1.05 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": int(0.05 * HEAVY_ARMOUR_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6, 
        "desert_resistance": 20, 
        "weight": 1.1 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.27 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "remark": "莫尔德在带队抵御骑兵冲击时, 曾对那些试图脱离阵位, 盲目突围的士兵咆哮:\"懦夫的奔逃是在为敌人的长枪指路, 唯有站成一堵死寂的墙, 才能让死神也感到棘手.\". 当他穿上这副铠甲, 他便不再是一个肉体凡胎, 而是哈斯卡尔王国钉在沙场上的一枚永不松动的铁楔."
    }, 
    "armour_0097": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0097.png", 
        "name": "红缎蔷薇胸甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.ARMOUR_ATTACK_DAMAGE_PLUS_WEAPON_6, 
        "weight": 0.9 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.16 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "remark": "荆棘女爵塞琳娜曾冷笑着讥讽这件红缎银甲是个\"华而不实的红色捕蝇草, 连一记暗箭都挡不住\". 弗洛里安则优雅地翻了个白眼, 刻薄地回击:\"噢, 我那浑身苔藓的猎手女士, 我高贵的头盔自然会处理那些粗鄙的偷袭. 至于这面胸甲 - 它只需要在艾尔丹大王的国宴上, 负责弹开由于你举止粗鲁而溅出来的酒水就足够了."
    }, 
    "armour_0098": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0098.png", 
        "name": "马梅里诺誓约者战甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "base_agile_plus": EquipmentPropConfig.ARMOUR_BASE_AGILE_PLUS_5_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "armour_0099": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0099.png", 
        "name": "黑山羊骑士胸甲", 
        "def": int(0.95 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": int(0.05 * HEAVY_ARMOUR_DEF_6), 
        "buff_duration_bonus_rate": EquipmentPropConfig.BUFF_DURATION_BONUS_RATE_6_LOW, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "remark": "乔安娜, 爱护好你的白银甲, 那是王国的门面. 至于我...平原上的血债总得有人去背, 那些肮脏的骨头, 就由我的黑甲来碾碎."
    }, 
    "armour_0100": {

        "t_path": "res://resource/bs/soldierPart/armour/armour_0100.png", 
        "name": "叶尼塞里禁卫甲", 
        "def": int(1.03 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": 1.05 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "armour_0101": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0101.png", 
        "name": "血翎神鹰战甲", 
        "def": int(1.0 * LIGHT_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_strength_plus": EquipmentPropConfig.SHOULDER_BASE_STRENGTH_PLUS_6, 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_6, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.23 * LIGHT_ARMOUR_PRICE_6), 
        "star": 6, 
        "remark": "这件战甲见证了她十五岁时单骑冲阵, 用断刀刺瞎叛军首领的可怕战绩."
    }, 
    "armour_0102": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0102.png", 
        "name": "海曜捍卫者胸甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "base_agile_plus": EquipmentPropConfig.ARMOUR_BASE_AGILE_PLUS_5_LOW, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "armour_0103": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0103.png", 
        "name": "冥蝎战甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6, 
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
    }, 
    "armour_0104": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0104.png", 
        "name": "冥途禁卫披风", 
        "def": int(1.0 * LIGHT_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "attack_speed_plus_th_melee": EquipmentPropConfig.ARMOUR_WEAPON_ATTACK_SPEED_PLUS_5, 
        "desert_resistance": 60, 
        "weight": 1.0 * LIGHT_ARMOUR_WEIGHT, 
        "price": int(1.0 * LIGHT_ARMOUR_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "armour_0105": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0105.png", 
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0105.png", 
        "name": "征伐护甲", 
        "def": int(1.0 * HEAVY_ARMOUR_DEF_6), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6, 
        "attack_damage_plus_th_melee": 0.05, 
        "weight": HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.1 * HEAVY_ARMOUR_PRICE_6), 
        "star": 6, 
        "mod_fear_set": true, 
        "remark": "盔甲上描绘着一道道如同肋骨的花纹, 灰黑色的盔甲看着平平无奇使人们的目光不由自主的妄想那颗神人心魄的红宝石", 
    },
    "armour_0106": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0029.png", 
        "name": "教廷黑钢重甲", 
        "def": int(1.1 * HEAVY_ARMOUR_DEF_5), 
        "crit_def": 0, 
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_5, 
        "weight": 1.15 * HEAVY_ARMOUR_WEIGHT, 
        "price": int(1.15 * HEAVY_ARMOUR_PRICE_5), 
        "star": 5, 
        "color": Color(0.05, 0.05, 0.05, 1), 
    },
    "armour_0107": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0080.png",
        "name": "教廷灰铁战甲",
        "def": int(0.9 * HEAVY_ARMOUR_DEF_5) - 2,
        "crit_def": int(0.15 * HEAVY_ARMOUR_DEF_5),
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_5_LOW,
        "weight": 1.0 * HEAVY_ARMOUR_WEIGHT,
        "price": int(1.0 * HEAVY_ARMOUR_PRICE_5),
        "star": 5,
        "color": Color(0.05, 0.05, 0.05, 1),
    },
    # MOD: 新增铠甲 — 紫阳花大铠 (江的佩甲, 6星), 与紫阳花大袖同套
    # 重写数值: 防御100 / 无攻速加成 / 无远程减伤 / 力量+10 / 体力+15 / 重量12 (中量甲, 介于轻甲6与重甲20之间)
    # 力量/体力取6星铠甲标准档 (ARMOUR_BASE_STRENGTH_PLUS_6=10 / ARMOUR_BASE_PHYSICAL_PLUS_6=15)
    # 注意: 江的装备品质为传说档(品质5, EXCELLENT; 原为品质4精良), 品质系数放大已有属性
    # 品质4为 def×1.25/力量体力×1.4; 传说档系数更高(参考截图传说盾: 属性括号加成约+28%), 最终穿戴数值相应上浮
    # MOD修正: 品质6实为神品(GOD)BOSS专属档, 不用于江的装备, 传说档取品质5
    # crit_def按铠甲槽位惯例为0; 精灵表暂复用女王铠甲(armour_0084 星辰裙甲)同款, 图标为新绘
    "armour_0108": {
        "t_path": "res://resource/bs/soldierPart/armour/armour_0084.png",
        "cover_path": "res://resource/bs/soldierPart/armour/cover/armour_0108.png",
        "name": "紫阳花大铠",
        "def": 100,
        "crit_def": 0,
        "base_strength_plus": EquipmentPropConfig.ARMOUR_BASE_STRENGTH_PLUS_6,
        "base_physical_plus": EquipmentPropConfig.ARMOUR_BASE_PHYSICAL_PLUS_6,
        "weight": 12,
        "price": int(1.30 * LIGHT_ARMOUR_PRICE_6),
        "star": 6,
        "remark": "以精钢为底、黄金为缀、象牙为饰、紫绸为绳制作的大铠, 做工考究。抛弃了传统大铠以绳索固定甲片的习惯, 铆钉和锁扣才是最重要的连接部分, 而绳索仅仅是固定武器与连接栴檀板。",
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.ARMOUR_SHOP

static func get_data() -> Dictionary:
    return armour_list

static func get_uid_list() -> Array:
    return get_data().keys()
