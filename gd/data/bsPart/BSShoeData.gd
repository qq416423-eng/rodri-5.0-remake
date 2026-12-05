class_name BSShoeData extends BSBaseData






const HEAVY_WEIGHT = 5
const LIGHT_WEIGHT = 2

const LIGHT_DEF_1 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const LIGHT_DEF_2 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const LIGHT_DEF_3 = 20
const LIGHT_DEF_4 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const LIGHT_DEF_5 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const LIGHT_DEF_6 = int(LIGHT_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const HEAVY_DEF_1 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const HEAVY_DEF_2 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const HEAVY_DEF_3 = 40
const HEAVY_DEF_4 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const HEAVY_DEF_5 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const HEAVY_DEF_6 = int(HEAVY_DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const LIGHT_PRICE_1 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const LIGHT_PRICE_2 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const LIGHT_PRICE_3 = 350
const LIGHT_PRICE_4 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const LIGHT_PRICE_5 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const LIGHT_PRICE_6 = int(LIGHT_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const HEAVY_PRICE_1 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const HEAVY_PRICE_2 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const HEAVY_PRICE_3 = 700
const HEAVY_PRICE_4 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const HEAVY_PRICE_5 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const HEAVY_PRICE_6 = int(HEAVY_PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const shoe_list = {
    "shoe_0001": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0001.png", 
        "name": "铁甲靴", 
        "def": int(1.0 * HEAVY_DEF_3), 
        "weight": HEAVY_WEIGHT, 
        "price": int(0.95 * HEAVY_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoe_0002": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0002.png", 
        "name": "罗奥弓箭手皮靴", 
        "def": int(1.0 * LIGHT_DEF_3), 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0002_02": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0026.png", 
        "name": "罗奥弓箭手皮靴", 
        "def": int(1.0 * LIGHT_DEF_3) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.05 * LIGHT_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0003": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0003.png", 
        "name": "村民布鞋", 
        "def": int(1.0 * LIGHT_DEF_1), 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_1), 
        "star": 1, 
        "remark": "赛娜村民流行的鞋子", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0004": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0004.png", 
        "name": "村民布鞋", 
        "def": int(1.0 * LIGHT_DEF_1) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_1), 
        "star": 1, 
        "remark": "罗奥村民流行的鞋子", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0005": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0005.png", 
        "name": "尖头皮质鞋", 
        "def": int(1.0 * LIGHT_DEF_1) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_1), 
        "star": 1, 
        "remark": "潮流品", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoe_0006": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0006.png", 
        "name": "牛皮靴", 
        "def": int(1.0 * LIGHT_DEF_2), 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoe_0007": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0007.png", 
        "name": "绑带牛皮靴", 
        "def": int(1.0 * LIGHT_DEF_2) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.05 * LIGHT_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "shoe_0008": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0008.png", 
        "name": "熊皮铁靴", 
        "def": int(1.0 * HEAVY_DEF_4), 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_4), 
        "star": 4, 
    }, 
    "shoe_0009": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0009.png", 
        "name": "熊皮铁靴", 
        "def": int(1.0 * HEAVY_DEF_4) + 2, 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.05 * HEAVY_PRICE_4), 
        "star": 4, 
    }, 
    "shoe_0010": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0010.png", 
        "name": "羽毛装饰轻甲靴", 
        "def": int(1.0 * LIGHT_DEF_4), 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_4), 
        "star": 4, 
    }, 
    "shoe_0011": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0011.png", 
        "name": "赛娜铁甲靴", 
        "def": int(1.0 * HEAVY_DEF_2), 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0011_02": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0023.png", 
        "name": "赛娜铁甲靴", 
        "def": int(1.0 * HEAVY_DEF_2) + 2, 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0012": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0012.png", 

        "name": "鱼鳞靴", 
        "def": int(1.0 * HEAVY_DEF_4) + 3, 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.1 * HEAVY_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0013": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0013.png", 

        "name": "皮质护卫靴", 
        "def": int(1.0 * LIGHT_DEF_2) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_2), 
        "star": 2, 
        "remark": "护卫: 看见我的靴子上秀气的镶边吗?", 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoe_0014": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0014.png", 

        "name": "皮质护卫靴", 
        "def": int(1.0 * LIGHT_DEF_2) + 2, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.05 * LIGHT_PRICE_2), 
        "star": 2, 
        "remark": "护卫: 看见我的靴子上秀气的镶边吗?", 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoe_0015": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0015.png", 
        "name": "护卫重甲靴", 
        "def": int(0.95 * HEAVY_DEF_3), 
        "weight": HEAVY_WEIGHT * 0.9, 
        "price": int(1.0 * HEAVY_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoe_0016": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0016.png", 
        "name": "护卫重甲靴", 
        "def": int(0.95 * HEAVY_DEF_3) + 2, 
        "weight": HEAVY_WEIGHT * 0.9, 
        "price": int(1.05 * HEAVY_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoe_0017": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0017.png", 
        "name": "精英护卫靴", 
        "def": int(0.95 * HEAVY_DEF_4), 
        "weight": HEAVY_WEIGHT * 0.9, 
        "price": int(1.0 * HEAVY_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoe_0018": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0018.png", 
        "name": "精英护卫靴", 
        "def": int(0.95 * HEAVY_DEF_4) + 2, 
        "weight": HEAVY_WEIGHT * 0.9, 
        "price": int(1.0 * HEAVY_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "shoe_0019": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0019.png", 

        "name": "爱丽丝女仆链甲靴", 
        "def": int(0.9 * HEAVY_DEF_5), 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(1.0 * HEAVY_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0020": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0020.png", 
        "name": "爱丽丝女仆链甲靴", 
        "def": int(0.9 * HEAVY_DEF_5), 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(1.0 * HEAVY_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0021": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0021.png", 
        "name": "幽影骑士皮靴", 
        "def": int(1.0 * LIGHT_DEF_5), 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_5), 
        "attack_speed_plus": EquipmentPropConfig.SHOE_ATTACK_SPEED_PLUS_5, 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0022": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0021.png", 
        "name": "幽影骑士皮靴", 
        "def": int(1.0 * LIGHT_DEF_5), 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_5), 
        "attack_speed_plus": EquipmentPropConfig.SHOE_ATTACK_SPEED_PLUS_5, 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0024": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0024.png", 
        "name": "艾德拉斯亲卫队战靴", 
        "def": int(1.0 * HEAVY_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(1.0 * HEAVY_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0025": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0025.png", 
        "name": "艾德拉斯亲卫队战靴", 
        "def": int(1.0 * HEAVY_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(1.0 * HEAVY_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0027": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0027.png", 
        "name": "追风者皮靴", 
        "def": int(1.0 * LIGHT_DEF_4), 
        "infantry_speed_plus": EquipmentPropConfig.SHOE_INFANTRY_SPEED_PLUS_4, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0028": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0028.png", 
        "name": "追风者皮靴", 
        "def": int(1.0 * LIGHT_DEF_4), 
        "infantry_speed_plus": EquipmentPropConfig.SHOE_INFANTRY_SPEED_PLUS_4, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0029": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0029.png", 

        "name": "罗奥战士靴", 
        "def": int(0.95 * HEAVY_DEF_3), 
        "weight": HEAVY_WEIGHT * 0.9, 
        "price": int(1.0 * HEAVY_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0030": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0030.png", 

        "name": "罗奥战士靴", 
        "def": int(0.95 * HEAVY_DEF_3) + 2, 
        "weight": HEAVY_WEIGHT * 0.9, 
        "price": int(1.0 * HEAVY_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0031": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0031.png", 
        "name": "铁血战士军用凉鞋", 
        "def": int(0.8 * LIGHT_DEF_4), 
        "weight": LIGHT_WEIGHT * 0.5, 
        "price": int(1.0 * LIGHT_PRICE_4), 
        "star": 4, 

        "desert_resistance": 30, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0032": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0032.png", 
        "name": "铁血战士军用凉鞋", 
        "def": int(0.8 * LIGHT_DEF_4) + 1, 
        "weight": LIGHT_WEIGHT * 0.5, 
        "price": int(1.0 * LIGHT_PRICE_4), 
        "star": 4, 

        "desert_resistance": 30, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0033": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0033.png", 
        "name": "露西安纳近卫队条纹战靴", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.1 * HEAVY_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0034": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0034.png", 
        "name": "高级皮革靴", 
        "def": int(0.9 * LIGHT_DEF_5), 
        "attack_speed_plus": EquipmentPropConfig.SHOE_ATTACK_SPEED_PLUS_5, 
        "weight": LIGHT_WEIGHT * 0.8, 
        "price": int(1.1 * LIGHT_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0035": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0035.png", 
        "name": "绿色高级皮革靴", 
        "def": int(1.0 * LIGHT_DEF_5), 
        "weight": LIGHT_WEIGHT * 0.8, 
        "th_bow_plus_crit_prob_ratio": EquipmentPropConfig.SHOE_LONG_RANGE_PLUS_CRIT_PROB_RATIO_5, 
        "price": int(1.3 * LIGHT_PRICE_5), 
        "star": 5, 
        "remark": "很耐磨, 很轻便, 适合在森林里活动", 
    }, 
    "shoe_0036": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0036.png", 
        "name": "海王战靴", 
        "def": int(1.1 * HEAVY_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_6, 
        "weight": HEAVY_WEIGHT * 1.2, 
        "price": int(1.5 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0037": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0037.png", 
        "name": "敢死队皮靴", 
        "def": int(0.9 * LIGHT_DEF_4), 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.2 * LIGHT_PRICE_4), 
        "attack_speed_plus": EquipmentPropConfig.SHOE_ATTACK_SPEED_PLUS_4, 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0038": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0038.png", 
        "name": "草原牧民靴", 
        "def": int(1.0 * LIGHT_DEF_1) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_1), 
        "star": 1, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoe_0039": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0039.png", 
        "name": "草原牧民靴", 
        "def": int(1.0 * LIGHT_DEF_1) + 2, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_1), 
        "star": 1, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoe_0040": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0040.png", 
        "name": "沙鲁克凉鞋", 
        "def": int(0.7 * LIGHT_DEF_1), 
        "weight": LIGHT_WEIGHT * 0.5, 
        "price": int(0.8 * LIGHT_PRICE_1), 
        "star": 1, 

        "desert_resistance": 40, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoe_0041": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0041.png", 
        "name": "草原猎手皮靴", 
        "def": int(1.0 * LIGHT_DEF_2) + 1, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.05 * LIGHT_PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoe_0042": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0042.png", 
        "name": "马尔克轻甲靴", 
        "def": int(1.0 * LIGHT_DEF_3) - 1, 
        "weight": LIGHT_WEIGHT * 0.8, 
        "price": int(1.0 * LIGHT_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoe_0043": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0043.png", 
        "name": "马尔克轻甲靴", 
        "def": int(1.0 * LIGHT_DEF_3), 
        "weight": LIGHT_WEIGHT * 0.8, 
        "price": int(1.0 * LIGHT_PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoe_0044": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0044.png", 
        "name": "马尔克重甲靴", 
        "def": int(0.95 * HEAVY_DEF_4), 
        "weight": HEAVY_WEIGHT * 0.85, 
        "price": int(1.0 * HEAVY_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoe_0045": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0045.png", 
        "name": "沙鲁克轻型战士鞋", 
        "def": int(0.8 * LIGHT_DEF_2), 
        "weight": LIGHT_WEIGHT * 0.5, 
        "price": int(1.0 * LIGHT_PRICE_2), 
        "star": 2, 

        "desert_resistance": 40, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoe_0046": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0046.png", 
        "name": "沙鲁克战士靴", 
        "def": int(0.9 * LIGHT_DEF_3), 
        "weight": LIGHT_WEIGHT * 0.8, 
        "price": int(0.9 * LIGHT_PRICE_3), 
        "star": 3, 

        "desert_resistance": 20, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoe_0047": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0047.png", 
        "name": "沙鲁克战士靴", 
        "def": int(0.9 * LIGHT_DEF_3) + 1, 
        "weight": LIGHT_WEIGHT * 0.8, 
        "price": int(0.9 * LIGHT_PRICE_3), 
        "star": 3, 

        "desert_resistance": 20, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoe_0047_2": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0049.png", 
        "name": "沙鲁克战士靴", 
        "def": int(0.9 * LIGHT_DEF_3) + 1, 
        "weight": LIGHT_WEIGHT * 0.8, 
        "price": int(0.9 * LIGHT_PRICE_3), 
        "star": 3, 

        "desert_resistance": 20, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoe_0048": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0048.png", 
        "name": "漠霆禁卫靴", 
        "def": int(0.95 * HEAVY_DEF_4), 
        "weight": HEAVY_WEIGHT * 0.8, 
        "price": int(1.05 * HEAVY_PRICE_4), 
        "star": 4, 

        "desert_resistance": 20, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoe_0050": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0050.png", 
        "name": "枷王战靴", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.1 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0051": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0051.png", 
        "name": "枷王裁决者战靴", 
        "def": int(0.97 * HEAVY_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.05, 
        "price": int(0.95 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0052": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0052.png", 
        "name": "枷王裁决者战靴", 
        "def": int(0.97 * HEAVY_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 1.05, 
        "price": int(0.95 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0053": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0053.png", 
        "name": "灼鳞蓝纱战靴", 
        "def": int(0.98 * HEAVY_DEF_5), 
        "attack_damage_plus_oh_throw": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_OH_THROW_5_LOW, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "weight": HEAVY_WEIGHT * 0.9, 
        "desert_resistance": 20, 
        "price": int(1.0 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0054": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0054.png", 
        "name": "金弩护卫靴", 
        "def": int(0.9 * HEAVY_DEF_5), 
        "attack_speed_plus_th_crossbow": EquipmentPropConfig.SHOE_WEAPON_ATTACK_SPEED_PLUS_5_LOW, 
        "weight": HEAVY_WEIGHT * 0.8, 
        "desert_resistance": 25, 
        "price": int(0.98 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0055": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0055.png", 
        "name": "烙魂教皮靴", 
        "def": int(1.0 * LIGHT_DEF_3) + 2, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.05 * LIGHT_PRICE_3), 
        "star": 3, 
    }, 
    "shoe_0056": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0056.png", 
        "name": "烙魂教大主教皮靴", 
        "def": int(1.0 * LIGHT_DEF_4), 
        "attack_speed_plus_oh_melee": EquipmentPropConfig.SHOE_WEAPON_ATTACK_SPEED_PLUS_4_LOW, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_4), 
        "star": 4, 
    }, 
    "shoe_0057": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0057.png", 
        "name": "雄鹰战靴", 
        "def": int(1.0 * HEAVY_DEF_4) - 1, 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.05 * HEAVY_PRICE_4), 
        "star": 4, 
    }, 
    "shoe_0058": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0058.png", 
        "name": "卡兰特弩手铁靴", 
        "def": int(0.8 * HEAVY_DEF_4), 
        "th_crossbow_plus_crit_prob_ratio": EquipmentPropConfig.SHOE_LONG_RANGE_PLUS_CRIT_PROB_RATIO_4, 
        "weight": HEAVY_WEIGHT * 0.7, 
        "price": int(1.05 * HEAVY_PRICE_4), 
        "star": 4, 
    }, 
    "shoe_0059": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0059.png", 
        "name": "卡兰特皮靴", 
        "def": int(1.0 * LIGHT_DEF_3), 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_3), 
        "star": 3, 
    }, 
    "shoe_0060": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0060.png", 
        "name": "黯金战靴", 
        "def": int(1.0 * HEAVY_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_6, 
        "base_strength_plus": EquipmentPropConfig.SHOE_BASE_STRENGTH_PLUS_6, 
        "weight": HEAVY_WEIGHT * 1.1, 
        "price": int(1.4 * HEAVY_PRICE_6), 
        "star": 6, 
    }, 
    "shoe_0061": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0061.png", 
        "name": "露西安纳橡影战靴", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0062": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0062.png", 
        "name": "赛娜钢制靴", 
        "def": int(1.0 * HEAVY_DEF_4) - 1, 
        "weight": HEAVY_WEIGHT, 
        "price": int(0.95 * HEAVY_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0063": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0063.png", 
        "name": "马梅里诺战靴", 
        "def": int(1.0 * HEAVY_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_6, 
        "attack_speed_plus": EquipmentPropConfig.SHOE_ATTACK_SPEED_PLUS_6, 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.2 * HEAVY_PRICE_6), 
        "star": 6, 
    }, 
    "shoe_0064": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0064.png", 
        "name": "星辰战靴", 
        "def": int(1.2 * LIGHT_DEF_6), 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_6_HIGH, 
        "weight": LIGHT_WEIGHT, 
        "price": int(1.22 * LIGHT_PRICE_6), 
        "star": 6, 
    }, 
    "shoe_0065": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0065.png", 
        "name": "海曜战靴", 
        "def": int(1.0 * HEAVY_DEF_6), 
        "base_agile_plus": EquipmentPropConfig.SHOE_BASE_AGILE_PLUS_6_HIGH, 
        "weight": HEAVY_WEIGHT * 0.9, 
        "price": int(1.24 * HEAVY_PRICE_6), 
        "star": 6, 
    }, 
    "shoe_0066": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0066.png", 
        "name": "苍穹战靴", 
        "def": int(0.9 * HEAVY_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_6, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_6, 
        "weight": 0.8 * HEAVY_WEIGHT, 
        "price": int(1.2 * HEAVY_PRICE_6), 
        "star": 6, 
    }, 
    "shoe_0067": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0067.png", 
        "name": "狼魂战靴", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_5_HIGH, 
        "price": int(1.15 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0068": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0068.png", 
        "name": "炽阳战靴", 
        "def": int(1.0 * HEAVY_DEF_6), 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "attack_damage_plus_oh_melee": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_6_HIGH, 
        "price": int(1.2 * HEAVY_PRICE_6), 
        "desert_resistance": 20, 
        "star": 6, 
    }, 
    "shoe_0069": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0069.png", 
        "name": "沙鹰战靴", 
        "def": int(1.0 * HEAVY_DEF_6), 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_6_LOW, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_6_LOW, 
        "price": int(1.2 * HEAVY_PRICE_6), 
        "desert_resistance": 20, 
        "star": 6, 
    }, 
    "shoe_0070": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0070.png", 
        "name": "金狮战靴", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "attack_damage_plus_th_melee": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_5, 
        "desert_resistance": 20, 
        "price": int(1.1 * HEAVY_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "shoe_0071": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0071.png", 
        "name": "苍穹御鹰眉战靴", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "weight": 0.8 * HEAVY_WEIGHT, 
        "th_bow_attack_plus_ratio": EquipmentPropConfig.SHOE_ATTACK_DAMAGE_PLUS_WEAPON_5_LOW, 
        "price": int(1.1 * HEAVY_PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoe_0072": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0072.png", 
        "name": "伏击者战靴", 
        "def": int(0.9 * LIGHT_DEF_5), 
        "bow_lethal_strike_5000_rate": EquipmentPropConfig.SHOE_LETHAL_STRIKE_RATE_5_PLUS, 
        "weight": 0.9 * LIGHT_WEIGHT, 
        "price": int(1.34 * LIGHT_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0073": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0073.png", 
        "name": "法典执行者战靴", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "melee_stun_second_plus": 1, 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "price": int(1.19 * HEAVY_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0074": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0074.png", 
        "name": "萨仁的特质皮革链甲靴", 
        "def": int(0.95 * HEAVY_DEF_6), 
        "attack_speed_plus_th_crossbow": EquipmentPropConfig.SHOE_WEAPON_ATTACK_SPEED_PLUS_6, 
        "weight": 0.8 * HEAVY_WEIGHT, 
        "price": int(1.19 * HEAVY_PRICE_6), 
        "star": 6, 
    }, 
    "shoe_0075": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0075.png", 
        "name": "铁律征程", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_5, 
        "desert_resistance": 10, 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "price": int(1.15 * HEAVY_PRICE_5), 
        "star": 5, 
        "remark": "只有那些呼吸与脚步从不乱序的人, 才有资格踏入胜利的终点."
    }, 
    "shoe_0076": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0076.png", 
        "name": "蔷薇皮靴", 
        "def": int(1.0 * LIGHT_DEF_5), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_5_HIGH, 
        "weight": 1.0 * LIGHT_WEIGHT, 
        "price": int(1.35 * LIGHT_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0077": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0077.png", 
        "name": "马梅里诺誓约者战靴", 
        "def": int(1.0 * HEAVY_DEF_4), 
        "base_agile_plus": EquipmentPropConfig.SHOE_BASE_AGILE_PLUS_4_LOW, 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "shoe_0078": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0078.png", 
        "name": "黑山羊骑士战靴", 
        "def": int(1.0 * HEAVY_DEF_5), 
        "buff_duration_bonus_rate": EquipmentPropConfig.BUFF_DURATION_BONUS_RATE_5, 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_5), 
        "star": 5, 
        "remark": "由多层黑漆钢片层叠铆接而成的重装战靴, 鞋尖锐利, 边缘带有微小的倒钩. 这双战靴陪伴着薇诺娜走遍了平原上最泥泞, 最血腥的战场."
    }, 
    "shoe_0079": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0079.png", 
        "name": "叶尼塞里禁卫靴", 
        "def": int(1.03 * HEAVY_DEF_4), 
        "base_physical_plus": EquipmentPropConfig.SHOE_BASE_PHYSICAL_PLUS_4_LOW, 
        "weight": 1.1 * HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "shoe_0080": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0080.png", 
        "name": "血翎神鹰皮靴", 
        "def": int(1.0 * LIGHT_DEF_5), 
        "base_strength_plus": EquipmentPropConfig.SHOE_BASE_STRENGTH_PLUS_5_HIGH, 
        "weight": 1.0 * LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_5), 
        "star": 5, 
    }, 
    "shoe_0081": {

        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0081.png", 
        "name": "海曜捍卫者战靴", 
        "def": int(1.0 * HEAVY_DEF_4), 
        "base_agile_plus": EquipmentPropConfig.SHOE_BASE_AGILE_PLUS_4_LOW, 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0082": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0082.png", 
        "name": "冥蝎战靴", 
        "def": int(1.0 * HEAVY_DEF_6), 
        "base_physical_plus": EquipmentPropConfig.HELMET_BASE_PHYSICAL_PLUS_6, 
        "weight": 1.0 * HEAVY_WEIGHT, 
        "price": int(1.0 * HEAVY_PRICE_6), 
        "star": 6, 
    }, 
    "shoe_0083": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0083.png", 
        "name": "冥途禁卫皮靴", 
        "def": int(1.0 * LIGHT_DEF_4), 
        "attack_speed_plus_th_melee": EquipmentPropConfig.SHOE_WEAPON_ATTACK_SPEED_PLUS_4, 
        "desert_resistance": 20, 
        "weight": 1.0 * LIGHT_WEIGHT, 
        "price": int(1.0 * LIGHT_PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "shoe_0084": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0084.png", 
        "name": "征伐护靴", 
        "def": int(1.0 * HEAVY_DEF_6), 
        "weight": HEAVY_WEIGHT, 
        "price": int(1.1 * HEAVY_PRICE_6), 
        "star": 6, 
        "mod_fear_set": true, 
        "remark": "坚固的战靴, 仅仅是和上身配套, 但是坚固程度也不是一般装备可以比拟的", 
    }, 
    "shoe_0085": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0031.png", 
        "name": "教廷灰铁战靴", 
        "def": int(0.8 * LIGHT_DEF_4), 
        "weight": LIGHT_WEIGHT * 0.5, 
        "price": int(1.0 * LIGHT_PRICE_4), 
        "star": 4, 
        "desert_resistance": 30,
        "color": Color(0.05, 0.05, 0.05, 1),
    },
    # MOD: 新增鞋子 — 樱花木屐 (江的木屐, 6星), 与紫阳花系列同套
    # 数值: 移速+6.5 / 防御5 / 重量0.1 (轻若无形, 几乎不占负重)
    # 注意: 江的装备品质为传说档(品质5, EXCELLENT; 原为品质4精良), 品质系数放大已有属性
    # 品质4为 def×1.25/移速×1.4; 传说档系数更高(参考截图传说盾: 属性括号加成约+28%), 最终穿戴数值相应上浮
    # MOD修正: 品质6实为神品(GOD)BOSS专属档, 不用于江的装备, 传说档取品质5
    # BSSoldierProp的infantry_speed_plus已改为float, GoodsConstants该项显示改为NORMAL, 以支持小数移速
    # 图标已用Godot 4.3导入为ctex原版格式(.import+.ctex+.md5, 见assets/.godot/imported/), PNG源文件不入包
    "shoe_0086": {
        "cover_path": "res://resource/bs/soldierPart/shoe/cover/shoe_0086.png",
        "name": "樱花木屐",
        "def": 5,
        "infantry_speed_plus": 6.5,
        "weight": 0.1,
        "price": int(1.30 * LIGHT_PRICE_6),
        "star": 6,
        "remark": "以樱木雕琢、绢绪为系的木屐, 步履轻盈, 行走间似有落英随行。",
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.ARMOUR_SHOP

static func get_data() -> Dictionary:
    return shoe_list

static func get_uid_list() -> Array:
    return get_data().keys()
