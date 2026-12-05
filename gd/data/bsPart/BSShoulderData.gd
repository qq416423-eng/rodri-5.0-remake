class_name BSShoulderData extends BSBaseData






const HEAVY_WEIGHT = 4
const LIGHT_WEIGHT = 2

const LIGHT_DEF_1 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const LIGHT_DEF_2 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const LIGHT_DEF_3 = 15
const LIGHT_DEF_4 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const LIGHT_DEF_5 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const LIGHT_DEF_6 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const HEAVY_DEF_1 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const HEAVY_DEF_2 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const HEAVY_DEF_3 = 30
const HEAVY_DEF_4 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const HEAVY_DEF_5 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const HEAVY_DEF_6 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const LIGHT_PRICE_1 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const LIGHT_PRICE_2 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const LIGHT_PRICE_3 = 300
const LIGHT_PRICE_4 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const LIGHT_PRICE_5 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const LIGHT_PRICE_6 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const HEAVY_PRICE_1 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const HEAVY_PRICE_2 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const HEAVY_PRICE_3 = 550
const HEAVY_PRICE_4 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const HEAVY_PRICE_5 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const HEAVY_PRICE_6 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const shoulder_list = {
    "shoulder_0001": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0001.png", 
        "name": "铁质肩甲", 
        "def": int(HEAVY_DEF_3 * 1.0), 
        "crit_def": int(HEAVY_DEF_3 * 1.0), 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 0.95), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoulder_0001_02": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0019.png", 
        "name": "铁质肩甲", 
        "def": int(HEAVY_DEF_3 * 1.0) + 1, 
        "crit_def": int(HEAVY_DEF_3 * 1.0) + 1, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 1.05), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoulder_0002": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0002.png", 
        "name": "皮质肩甲", 
        "def": int(LIGHT_DEF_3 * 1.0), 
        "crit_def": int(LIGHT_DEF_3 * 1.0), 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_3 * 1.0), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoulder_0002_02": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0022.png", 
        "name": "皮质肩甲", 
        "def": int(LIGHT_DEF_3 * 1.0) + 1, 
        "crit_def": int(LIGHT_DEF_3 * 1.0) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_3 * 1.0), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoulder_0003": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0003.png", 
        "name": "牛皮肩甲", 
        "def": int(LIGHT_DEF_2 * 1.0), 
        "crit_def": int(LIGHT_DEF_2 * 1.0), 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_2 * 1.0), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoulder_0004": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0004.png", 
        "name": "牛皮铁质肩甲", 
        "def": int(HEAVY_DEF_3 * 0.9), 
        "crit_def": int(HEAVY_DEF_3 * 0.9), 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(HEAVY_PRICE_3 * 1.0), 
        "star": 3, 
        "remark": "即保暖, 又抗揍", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoulder_0005": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0005.png", 
        "name": "轻型铁质肩甲", 
        "def": int(HEAVY_DEF_2 * 1.0), 
        "crit_def": int(HEAVY_DEF_2 * 1.0), 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_2 * 1.0), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoulder_0006": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0006.png", 
        "name": "鱼鳞肩甲", 
        "def": int(HEAVY_DEF_4 * 1.0), 
        "crit_def": int(HEAVY_DEF_4 * 1.0), 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_4 * 1.0), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoulder_0007": {
        "name": "皮质护卫肩甲", 
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0007.png", 
        "def": int(LIGHT_DEF_2 * 1.0) + 1, 
        "crit_def": int(LIGHT_DEF_2 * 1.0) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_2 * 1.1), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoulder_0008": {
        "name": "皮质护卫肩甲", 
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0008.png", 
        "def": int(LIGHT_DEF_2 * 1.0) + 2, 
        "crit_def": int(LIGHT_DEF_2 * 1.0) + 2, 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_2 * 1.15), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoulder_0009": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0009.png", 
        "name": "铁质护卫肩甲", 
        "def": int(HEAVY_DEF_3 * 1.0) - 2, 
        "crit_def": int(HEAVY_DEF_3 * 1.0) - 2, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 0.9), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoulder_0010": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0010.png", 
        "name": "铁质护卫肩甲", 
        "def": int(HEAVY_DEF_3 * 1.0) - 1, 
        "crit_def": int(HEAVY_DEF_3 * 1.0) - 1, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 0.95), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoulder_0011": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0011.png", 
        "name": "精英护卫肩甲", 
        "def": int(HEAVY_DEF_4 * 1.0), 
        "crit_def": int(HEAVY_DEF_4 * 1.0) - 1, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_4 * 0.9), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoulder_0012": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0012.png", 
        "name": "精英护卫肩甲", 
        "def": int(HEAVY_DEF_4 * 1.0) - 1, 
        "crit_def": int(HEAVY_DEF_4 * 1.0), 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_4 * 0.95), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoulder_0013": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0014.png", 
        "name": "爱丽丝遮罩肩甲", 
        "def": int(HEAVY_DEF_5 * 0.9), 
        "crit_def": int(HEAVY_DEF_5 * 0.9), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(HEAVY_PRICE_5 * 1.2), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoulder_0014": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0013.png", 
        "name": "爱丽丝遮罩肩甲", 
        "def": int(HEAVY_DEF_5 * 0.9), 
        "crit_def": int(HEAVY_DEF_5 * 0.9), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(HEAVY_PRICE_5 * 1.2), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoulder_0015": {
        "name": "幽影骑士肩甲", 
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0015.png", 
        "def": int(LIGHT_DEF_5 * 0.9), 
        "crit_def": int(LIGHT_DEF_5 * 0.9), 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": LIGHT_WEIGHT * 0.8, 
        "price": int(LIGHT_PRICE_5 * 1.0), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0016": {
        "name": "幽影骑士肩甲", 
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0016.png", 
        "def": int(LIGHT_DEF_5 * 0.9), 
        "crit_def": int(LIGHT_DEF_5 * 0.9), 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": LIGHT_WEIGHT * 0.8, 
        "price": int(LIGHT_PRICE_5 * 1.0), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0017": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0017.png", 
        "name": "圣盾战士肩甲", 
        "def": int(HEAVY_DEF_3 * 1.0) + 1, 
        "crit_def": int(HEAVY_DEF_3 * 1.0), 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 1.0), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoulder_0018": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0018.png", 
        "name": "圣盾战士肩甲", 
        "def": int(HEAVY_DEF_3 * 1.0), 
        "crit_def": int(HEAVY_DEF_3 * 1.0) + 1, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 1.05), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoulder_0020": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0020.png", 
        "name": "艾德拉斯亲卫队护肩", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(HEAVY_PRICE_5 * 1.0), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoulder_0021": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0021.png", 
        "name": "艾德拉斯亲卫队护肩", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(HEAVY_PRICE_5 * 1.0), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoulder_0023": {
        "name": "追风者肩甲", 
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0023.png", 
        "def": int(LIGHT_DEF_4 * 1.0), 
        "crit_def": int(LIGHT_DEF_4 * 1.0), 
        "attack_speed_plus_th_bow": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_TH_BOW_4_LOW, 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_4 * 1.0), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0024": {
        "name": "追风者肩甲", 
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0024.png", 
        "def": int(LIGHT_DEF_4 * 1.0), 
        "crit_def": int(LIGHT_DEF_4 * 1.0), 
        "attack_speed_plus_th_bow": EquipmentPropConfig.HEMLET_ATTACK_SPEED_PLUS_TH_BOW_4_LOW, 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_4 * 1.0), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0025": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0025.png", 
        "name": "罗奥战士肩罩", 
        "def": int(HEAVY_DEF_3 * 1.0) + 1, 
        "crit_def": int(HEAVY_DEF_3 * 1.0), 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 1.0), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0026": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0026.png", 
        "name": "罗奥战士肩罩", 
        "def": int(HEAVY_DEF_3 * 1.0) + 2, 
        "crit_def": int(HEAVY_DEF_3 * 1.0) + 1, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 1.05), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0027": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0027.png", 
        "name": "铁血战士护肩", 
        "def": int(HEAVY_DEF_4 * 1.0) + 1, 
        "crit_def": int(HEAVY_DEF_4 * 1.0) + 1, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_4 * 1.05), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0028": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0027.png", 
        "name": "铁血战士护肩", 
        "def": int(HEAVY_DEF_4 * 1.0) + 2, 
        "crit_def": int(HEAVY_DEF_4 * 1.0) + 2, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_4 * 1.1), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0029": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0029.png", 
        "name": "露西安纳近卫队肩甲", 
        "def": int(HEAVY_DEF_5 * 1.02), 
        "crit_def": int(HEAVY_DEF_5 * 1.02), 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(HEAVY_PRICE_5 * 1.2), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0030": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0030.png", 
        "name": "格洛菲斯的轻量改造护肩", 
        "def": int(HEAVY_DEF_5 * 1.02), 
        "crit_def": int(HEAVY_DEF_5 * 1.02), 
        "weight": HEAVY_WEIGHT * 0.6, 
        "price": int(HEAVY_PRICE_5 * 1.3), 
        "star": 5, 
        "remark": "为了减轻重量做了一些处理", 
    }, 
    "shoulder_0031": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0031.png", 
        "name": "轻型钢制护肩", 
        "def": int(HEAVY_DEF_5 * 1.0) - 2, 
        "crit_def": int(HEAVY_DEF_5 * 1.0) - 2, 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_5, 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(HEAVY_PRICE_5 * 0.95), 
        "star": 5, 
    }, 
    "shoulder_0032": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0032.png", 
        "name": "黑帆守护", 
        "def": int(HEAVY_DEF_5 * 1.0) + 5, 
        "crit_def": int(HEAVY_DEF_5 * 1.0) + 5, 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_6, 
        "weight": HEAVY_WEIGHT * 1.05, 
        "price": int(HEAVY_PRICE_5 * 1.6), 
        "star": 5, 
    }, 
    "shoulder_0033": {
        "name": "马尔克红鹰肩甲", 
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0033.png", 
        "def": int(LIGHT_DEF_3 * 0.9), 
        "crit_def": int(LIGHT_DEF_3 * 0.9), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "weight": LIGHT_WEIGHT * 0.7, 
        "price": int(LIGHT_PRICE_3 * 1.05), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoulder_0034": {
        "name": "马尔克红鹰肩甲", 
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0034.png", 
        "def": int(LIGHT_DEF_3 * 0.9), 
        "crit_def": int(LIGHT_DEF_3 * 0.9), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_4_LOW, 
        "weight": LIGHT_WEIGHT * 0.7, 
        "price": int(LIGHT_PRICE_3 * 1.05), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoulder_0035": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0035.png", 
        "name": "马尔克黑鹰肩甲", 
        "def": int(HEAVY_DEF_4 * 1.0), 
        "crit_def": int(HEAVY_DEF_4 * 1.0), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": HEAVY_WEIGHT * 0.9, 
        "price": int(HEAVY_PRICE_4 * 1.1), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoulder_0036": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0036.png", 
        "name": "漠霆禁卫肩甲", 
        "def": int(HEAVY_DEF_4 * 1.0) + 2, 
        "crit_def": int(HEAVY_DEF_4 * 1.0) + 2, 
        "attack_damage_plus_oh_throw": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_OH_THROW_4, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(HEAVY_PRICE_4 * 1.15), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoulder_0037": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0037.png", 
        "name": "狼皮肩甲", 
        "def": int(LIGHT_DEF_2 * 1.0) + 1, 
        "crit_def": int(LIGHT_DEF_2 * 1.0) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_2 * 1.1), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoulder_0038": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0038.png", 
        "name": "狼皮肩甲", 
        "def": int(LIGHT_DEF_2 * 1.0) + 2, 
        "crit_def": int(LIGHT_DEF_2 * 1.0) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(LIGHT_PRICE_2 * 1.15), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoulder_0039": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0039.png", 
        "name": "枷王肩甲", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_5 * 1.2), 
        "star": 5, 
    }, 
    "shoulder_0040": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0040.png", 
        "name": "枷王裁决者肩甲", 
        "def": int(HEAVY_DEF_5 * 0.95), 
        "crit_def": int(HEAVY_DEF_5 * 0.95), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_4, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": HEAVY_WEIGHT * 1, 
        "price": int(HEAVY_PRICE_5 * 0.95), 
        "star": 5, 
    }, 
    "shoulder_0041": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0041.png", 
        "name": "枷王裁决者肩甲", 
        "def": int(HEAVY_DEF_5 * 0.95), 
        "crit_def": int(HEAVY_DEF_5 * 0.95), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_4, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_4, 
        "weight": HEAVY_WEIGHT * 1, 
        "price": int(HEAVY_PRICE_5 * 0.95), 
        "star": 5, 
    }, 
    "shoulder_0042": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0042.png", 
        "name": "灼鳞肩甲", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "attack_damage_plus_oh_throw": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_OH_THROW_5_LOW, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_5 * 1.1), 
        "star": 5, 
    }, 
    "shoulder_0043": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0043.png", 
        "name": "金弩护卫肩甲", 
        "def": int(HEAVY_DEF_5 * 0.9), 
        "crit_def": int(HEAVY_DEF_5 * 0.9), 
        "attack_speed_plus_th_crossbow": EquipmentPropConfig.SHOULDER_WEAPON_ATTACK_SPEED_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(HEAVY_PRICE_5 * 0.98), 
        "star": 5, 
    }, 
    "shoulder_0044": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0044.png", 
        "name": "烙魂教传教士护肩", 
        "def": int(HEAVY_DEF_3 * 1.0), 
        "crit_def": int(HEAVY_DEF_3 * 1.0), 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_3 * 1.0), 
        "star": 3, 
    }, 
    "shoulder_0045": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0045.png", 
        "name": "烙魂教大主教护肩", 
        "def": int(HEAVY_DEF_4 * 1.0), 
        "crit_def": int(HEAVY_DEF_4 * 1.0), 
        "attack_speed_plus_oh_melee": EquipmentPropConfig.SHOULDER_WEAPON_ATTACK_SPEED_PLUS_4_LOW, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_4 * 1.0), 
        "star": 4, 
    }, 
    "shoulder_0046": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0046.png", 
        "name": "雄鹰镀金肩甲", 
        "def": int(HEAVY_DEF_4 * 1.0) - 2, 
        "crit_def": int(HEAVY_DEF_4 * 1.0) - 2, 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": HEAVY_WEIGHT, 
        "price": int(HEAVY_PRICE_4 * 1.05), 
        "star": 4, 
    }, 
    "shoulder_0047": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0047.png", 
        "name": "卡兰特弩手钢质轻型肩甲", 
        "def": int(HEAVY_DEF_4 * 0.8), 
        "crit_def": int(HEAVY_DEF_4 * 0.8), 
        "weight": HEAVY_WEIGHT * 0.7, 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.SHOULDER_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "price": int(HEAVY_PRICE_4 * 1.05), 
        "star": 4, 
    }, 
    "shoulder_0048": {

        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0048.png", 
        "name": "卡兰特铁质轻型肩甲", 
        "def": int(HEAVY_DEF_3 * 0.8), 
        "crit_def": int(HEAVY_DEF_3 * 0.8), 
        "weight": HEAVY_WEIGHT * 0.7, 
        "price": int(HEAVY_PRICE_3 * 0.9), 
        "star": 3, 
    }, 
    "shoulder_0049": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0049.png", 
        "name": "黯金肩甲", 
        "def": int(HEAVY_DEF_6 * 1.0), 
        "crit_def": int(HEAVY_DEF_6 * 1.0), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_6, 
        "base_strength_plus": EquipmentPropConfig.SHOULDER_BASE_STRENGTH_PLUS_6, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(HEAVY_PRICE_6 * 1.4), 
        "star": 6, 
    }, 
    "shoulder_0050": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0050.png", 
        "name": "露西安纳橡影护肩", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_5 * 1.0), 
        "star": 5, 
    }, 
    "shoulder_0051": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0051.png", 
        "name": "马梅里诺护肩", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_5, 
        "attack_speed_plus": EquipmentPropConfig.SHOULDER_ATTACK_SPEED_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_5 * 1.28), 
        "star": 5, 
    }, 
    "shoulder_0052": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0052.png", 
        "name": "星辰护肩", 
        "def": int(LIGHT_DEF_6 * 1.05), 
        "crit_def": int(LIGHT_DEF_6 * 1.05), 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_6_HIGH, 
        "weight": LIGHT_WEIGHT * 1.0, 
        "price": int(LIGHT_PRICE_6 * 1.34), 
        "star": 6, 
    }, 
    "shoulder_0053": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0053.png", 
        "name": "海曜护肩", 
        "def": int(HEAVY_DEF_6 * 1.0), 
        "crit_def": int(HEAVY_DEF_6 * 1.0), 
        "base_agile_plus": EquipmentPropConfig.SHOULDER_BASE_AGILE_PLUS_6_HIGH, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_6 * 1.24), 
        "star": 6, 
    }, 
    "shoulder_0054": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0054.png", 
        "name": "苍穹护肩", 
        "def": int(HEAVY_DEF_6 * 1.0), 
        "crit_def": int(HEAVY_DEF_6 * 1.0), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_6, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_6, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_6 * 1.22), 
        "star": 6, 
    }, 
    "shoulder_0055": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0055.png", 
        "name": "狼魂护肩", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_HIGH, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_5 * 1.11), 
        "star": 5, 
    }, 
    "shoulder_0056": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0056.png", 
        "name": "炽阳护肩", 
        "def": int(HEAVY_DEF_6 * 1.0), 
        "crit_def": int(HEAVY_DEF_6 * 1.0), 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_6_HIGH, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_6 * 1.2), 
        "star": 6, 
    }, 
    "shoulder_0057": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0057.png", 
        "name": "沙鹰护肩", 
        "def": int(HEAVY_DEF_6 * 1.0), 
        "crit_def": int(HEAVY_DEF_6 * 1.0), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_6, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_6 * 1.11), 
        "star": 6, 
    }, 
    "shoulder_0058": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0058.png", 
        "name": "金狮护肩", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_5 * 1.1), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoulder_0059": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0059.png", 
        "name": "苍穹御鹰护肩", 
        "def": int(HEAVY_DEF_5 * 0.9), 
        "crit_def": int(HEAVY_DEF_5 * 0.9), 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.SHOULDER_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(HEAVY_PRICE_5 * 1.1), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoulder_0060": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0060.png", 
        "name": "伏击者护肩", 
        "def": int(LIGHT_DEF_5 * 0.9), 
        "crit_def": int(LIGHT_DEF_5 * 0.9), 
        "bow_lethal_strike_5000_rate": EquipmentPropConfig.SHOULDER_LETHAL_STRIKE_RATE_5_PLUS, 
        "weight": LIGHT_WEIGHT * 0.9, 
        "price": int(LIGHT_PRICE_5 * 1.25), 
        "star": 5, 
    }, 
    "shoulder_0061": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0061.png", 
        "name": "法典执行者护肩", 
        "def": int(HEAVY_DEF_6 * 1.0), 
        "crit_def": int(HEAVY_DEF_6 * 1.0), 
        "melee_damage_to_stunned_target_plus": 0.15, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_6 * 1.53), 
        "star": 6, 
    }, 
    "shoulder_0062": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0062.png", 
        "name": "萨仁的特质皮革护肩", 
        "def": int(HEAVY_DEF_6 * 0.95), 
        "crit_def": int(HEAVY_DEF_6 * 0.95), 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.SHOULDER_LONG_RANGE_PLUS_CRIT_PROB_RATIO_6, 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.SHOULDER_LONG_RANGE_PLUS_CRIT_PROB_RATIO_6, 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(HEAVY_PRICE_6 * 1.34), 
        "star": 6, 
    }, 
    "shoulder_0063": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0063.png", 
        "name": "铁律壁垒", 
        "def": int(HEAVY_DEF_5 * 1.05), 
        "crit_def": int(HEAVY_DEF_5 * 1.05), 
        "base_agile_plus": EquipmentPropConfig.SHOULDER_BASE_AGILE_PLUS_5, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(HEAVY_PRICE_5 * 1.31), 
        "star": 5, 
        "remark": "每当战火蔓延, 士兵们总会下意识地寻找这两道宽阔的钢铁轮廓. 莫尔德曾对那些在战斗准备时瑟瑟发抖的部下训诫道:\"慌乱只会让刀锋更顺滑地切开你的甲缝, 唯有钢铁般的意志才能让你活到下一次校准.\"", 
    }, 
    "shoulder_0064": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0064.png", 
        "name": "蔷薇护肩", 
        "def": int(HEAVY_DEF_6 * 0.95), 
        "crit_def": int(HEAVY_DEF_6 * 0.95), 
        "practise_oh_sword": 20, 
        "practise_oh_axe": 20, 
        "practise_oh_pole": 20, 
        "practise_oh_blunt": 20, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_6 * 1.38), 
        "star": 6, 
        "remark": "专为单手武器大师打造的精美护肩. 通体由镀金蔷薇花瓣层叠而成. 其独特的设计在保护关节的同时, 能极大程度地优化单手发力. 这是弗洛里安公爵\"优雅剑术\"的核心秘密, 也是美学与杀戮的完美结合."
    }, 
    "shoulder_0065": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0065.png", 
        "name": "马梅里诺誓约者护肩", 
        "def": int(HEAVY_DEF_4 * 1.0), 
        "crit_def": int(HEAVY_DEF_4 * 1.0), 
        "base_agile_plus": EquipmentPropConfig.SHOULDER_BASE_AGILE_PLUS_4_LOW, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_4 * 1.0), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoulder_0066": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0066.png", 
        "name": "黑山羊骑士肩甲", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "buff_duration_bonus_rate": EquipmentPropConfig.BUFF_DURATION_BONUS_RATE_5, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_5 * 1.0), 
        "star": 5, 
        "remark": "陛下, 您是星辰之女, 您的双手不能沾染哪怕一粒世俗尘埃. 所有的恶名我来担. 只要是您的剑锋所指, 我甘愿为您冲碎一切阴谋."
    }, 
    "shoulder_0067": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0067.png", 
        "name": "叶尼塞里禁卫护肩", 
        "def": int(HEAVY_DEF_4 * 1.03), 
        "crit_def": int(HEAVY_DEF_4 * 1.03), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(HEAVY_PRICE_4 * 1.1), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoulder_0068": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0068.png", 
        "name": "血翎神鹰肩甲", 
        "def": int(LIGHT_DEF_5 * 1.0), 
        "crit_def": int(LIGHT_DEF_5 * 1.0), 
        "base_strength_plus": EquipmentPropConfig.SHOULDER_BASE_STRENGTH_PLUS_5_HIGH, 
        "weight": LIGHT_WEIGHT * 1.0, 
        "price": int(LIGHT_PRICE_5 * 1.0), 
        "star": 5, 
    }, 
    "shoulder_0069": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0069.png", 
        "name": "海曜捍卫者护肩", 
        "def": int(HEAVY_DEF_4 * 1.0), 
        "crit_def": int(HEAVY_DEF_4 * 1.0), 
        "base_agile_plus": EquipmentPropConfig.SHOULDER_BASE_AGILE_PLUS_4_LOW, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_4 * 1.0), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoulder_0070": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0070.png", 
        "name": "冥蝎肩甲", 
        "def": int(HEAVY_DEF_5 * 1.0), 
        "crit_def": int(HEAVY_DEF_5 * 1.0), 
        "base_physical_plus": EquipmentPropConfig.SHOULDER_BASE_AGILE_PLUS_5, 
        "weight": HEAVY_WEIGHT * 1.0, 
        "price": int(HEAVY_PRICE_5 * 1.0), 
        "star": 5, 
    }, 
    "shoulder_0071": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0071.png", 
        "name": "冥途禁卫肩甲", 
        "def": int(LIGHT_DEF_4 * 1.0), 
        "crit_def": int(LIGHT_DEF_4 * 1.0), 
        "attack_speed_plus_th_melee": EquipmentPropConfig.SHOULDER_WEAPON_ATTACK_SPEED_PLUS_4, 
        "weight": LIGHT_WEIGHT * 1.0, 
        "price": int(LIGHT_PRICE_4 * 1.0), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoulder_0072": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0072.png", 
        "name": "征伐肩甲", 
        "def": int(1.0 * HEAVY_DEF_6), 
        "crit_def": int(1.0 * HEAVY_DEF_6), 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.1 * HEAVY_PRICE_6), 
        "star": 6, 
        "mod_fear_set": true, 
        "remark": "由鲜血浸泡的皮革散发着血腥的气味, 与金属交织锻造形成了完美的防护", 
    }, 
    "shoulder_0073": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0027.png",
        "name": "教廷灰铁护肩",
        "def": int(HEAVY_DEF_4 * 1.0) + 1,
        "crit_def": int(HEAVY_DEF_4 * 1.0) + 1,
        "weight": HEAVY_WEIGHT,
        "price": int(HEAVY_PRICE_4 * 1.05),
        "star": 4,
        "color": Color(0.05, 0.05, 0.05, 1),
    },
    # MOD: 新增肩甲 — 紫阳花大袖 (江的佩甲, 6星)
    # 大袖如幕拂开箭雨: 受到的远程伤害-75%; 轻若布帛不滞刀势: 攻速+5%
    # 注意: 品质4(精良, 江的装备品质)会按系数放大已有属性 (def/crit_def×1.25, attack_speed_plus×1.4, remote_hurt_plus×1.2)
    # 故基值预除系数, 使品质4后的最终值精确为: 防御35 / 暴击防御35 / 远程伤害-75% / 攻速+5%
    # 防御35介于轻甲6星(22)与重甲6星(45)之间; 重量轻(2); 无身体精灵表, 仅有图标
    "shoulder_0074": {
        "cover_path": "res://resource/bs/soldierPart/shoulder/cover/shoulder_0074.png",
        "name": "紫阳花大袖",
        "def": 28,
        "crit_def": 28,
        "remote_hurt_plus": -0.625,
        "attack_speed_plus": 0.03571428571428571,
        "weight": LIGHT_WEIGHT,
        "price": int(LIGHT_PRICE_6 * 1.30),
        "star": 6,
        "remark": "以紫阳花汁染就的大袖, 箭矢掠袖, 如穿雾霭。",
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.ARMOUR_SHOP

static func get_data() -> Dictionary:
    return shoulder_list

static func get_uid_list() -> Array:
    return get_data().keys()
