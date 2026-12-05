class_name BSOhShieldData extends BSBaseData









const BLOCK_PROB = 0.4



const B_BLOCK_PROB = 0.25

const WEIGHT = 4

const DEF_1 = int(DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const DEF_2 = int(DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const DEF_3 = 40
const DEF_4 = int(DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const DEF_5 = int(DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const DEF_6 = int(DEF_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const E_HP_1 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const E_HP_2 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const E_HP_3 = 1000
const E_HP_4 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const E_HP_5 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const E_HP_6 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 400
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const oh_shield_list = {
    "oh_shield_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0001.png", 
        "name": "大圆盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_3), 
        "crit_def": int(1.0 * DEF_3), 
        "e_hp": int(1.0 * E_HP_3), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_shield_0001_02": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_shield/cover/oh_shield_0013.png", 
        "name": "大圆盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_3), 
        "crit_def": int(1.0 * DEF_3), 
        "e_hp": int(1.05 * E_HP_3), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "color": Color(0.75, 0.75, 0.8, 1), 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_shield_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0002.png", 
        "name": "小圆盾", 
        "block_prob": BLOCK_PROB * 0.8, 
        "b_block_prob": B_BLOCK_PROB * 0.8, 
        "def": int(1.0 * DEF_2), 
        "crit_def": int(1.0 * DEF_2), 
        "e_hp": int(1.0 * E_HP_2), 
        "weight": WEIGHT * 0.6, 
        "price": int(1.0 * PRICE_2), 
        "remark": "很灵活的盾牌", 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_shield_0002_02": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0002_02.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_shield/cover/oh_shield_0008.png", 
        "name": "小圆盾", 
        "block_prob": BLOCK_PROB * 0.8, 
        "b_block_prob": B_BLOCK_PROB * 0.8, 
        "def": int(1.0 * DEF_2), 
        "crit_def": int(1.0 * DEF_2), 
        "e_hp": int(1.05 * E_HP_2), 
        "weight": WEIGHT * 0.6, 
        "price": int(1.05 * PRICE_2), 
        "remark": "很灵活的盾牌", 
        "star": 2, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_shield_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0003.png", 
        "name": "小钢盾", 
        "block_prob": BLOCK_PROB * 0.8, 
        "b_block_prob": B_BLOCK_PROB * 0.8, 
        "def": int(1.1 * DEF_3), 
        "crit_def": int(1.0 * DEF_3), 
        "e_hp": int(1.1 * E_HP_3), 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_shield_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0004.png", 
        "name": "护卫方盾", 
        "block_prob": BLOCK_PROB * 1.05, 
        "b_block_prob": B_BLOCK_PROB * 1.05, 
        "def": int(1.0 * DEF_3), 
        "crit_def": int(1.0 * DEF_3), 
        "e_hp": int(1.0 * E_HP_3), 
        "weight": WEIGHT * 1.1, 
        "price": int(1.1 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "oh_shield_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0004.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_shield/cover/oh_shield_0005.png", 
        "name": "护卫方盾", 
        "block_prob": BLOCK_PROB * 1.05, 
        "b_block_prob": B_BLOCK_PROB * 1.05, 
        "def": int(1.0 * DEF_3), 
        "crit_def": int(1.0 * DEF_3), 
        "e_hp": int(1.05 * E_HP_3), 
        "weight": WEIGHT * 1.1, 
        "price": int(1.15 * PRICE_3), 
        "star": 3, 
        "color": Color(0.75, 0.75, 0.8, 1), 
        "location_refresh_config": {

            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "oh_shield_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0006.png", 
        "name": "爱丽丝之盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(0.98 * DEF_5), 
        "crit_def": int(0.98 * DEF_5), 
        "e_hp": int(0.95 * E_HP_5), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_shield_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0006.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_shield/cover/oh_shield_0007.png", 
        "name": "爱丽丝之盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(0.98 * DEF_5), 
        "crit_def": int(0.98 * DEF_5), 
        "e_hp": int(0.95 * E_HP_5), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "color": Color(0.75, 0.75, 0.8, 1), 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_shield_0009": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0009.png", 
        "name": "赛娜圣之盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.02 * DEF_4), 
        "crit_def": int(1.02 * DEF_4), 
        "e_hp": int(1.05 * E_HP_4), 
        "weight": WEIGHT * 1.2, 
        "price": int(1.15 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_shield_0010": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0010.png", 
        "name": "赛娜圣之盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_4), 
        "crit_def": int(1.0 * DEF_4), 
        "e_hp": int(1.08 * E_HP_4), 
        "weight": WEIGHT * 1.2, 
        "price": int(1.25 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_shield_0011": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0011.png", 
        "name": "艾德拉斯亲卫队十字盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.0 * E_HP_5), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_shield_0012": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0012.png", 
        "name": "艾德拉斯亲卫队十字盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.03 * E_HP_5), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_shield_0014": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0014.png", 
        "name": "罗奥战士盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_4), 
        "crit_def": int(1.0 * DEF_4), 
        "e_hp": int(0.95 * E_HP_4), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_shield_0015": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0015.png", 
        "name": "罗奥战士盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_4), 
        "crit_def": int(1.0 * DEF_4), 
        "e_hp": int(0.97 * E_HP_4), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_shield_0016": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0016.png", 
        "name": "铁血战士之盾", 
        "block_prob": BLOCK_PROB * 1.05, 
        "b_block_prob": B_BLOCK_PROB * 1.05, 
        "def": int(1.0 * DEF_4), 
        "crit_def": int(1.0 * DEF_4), 
        "e_hp": int(1.05 * E_HP_4), 
        "weight": WEIGHT * 1.5, 
        "price": int(1.1 * PRICE_4), 
        "star": 4, 
        "cavalvy_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_shield_0017": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_shield/cover/oh_shield_0017.png", 
        "name": "铁血战士之盾", 
        "block_prob": BLOCK_PROB * 1.05, 
        "b_block_prob": B_BLOCK_PROB * 1.05, 
        "def": int(1.0 * DEF_4), 
        "crit_def": int(1.0 * DEF_4), 
        "e_hp": int(1.07 * E_HP_4), 
        "weight": WEIGHT * 1.5, 
        "price": int(1.15 * PRICE_4), 
        "star": 4, 
        "color": Color(0.8, 0.8, 0.8, 1), 
        "cavalvy_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_shield_0018": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0018.png", 
        "name": "小钢盾(改)", 
        "block_prob": BLOCK_PROB * 0.8, 
        "b_block_prob": B_BLOCK_PROB * 0.8, 
        "def": int(1.1 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.1 * E_HP_5), 
        "weight": WEIGHT * 1.05, 
        "price": int(1.3 * PRICE_5), 
        "star": 5, 
        "remark": "强盗头目 - 格洛菲斯改造的盾牌", 
    }, 
    "oh_shield_0019": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0019.png", 
        "name": "沙鲁克战士盾", 
        "block_prob": BLOCK_PROB * 0.8, 
        "b_block_prob": B_BLOCK_PROB * 0.8, 
        "def": int(1.0 * DEF_3), 
        "crit_def": int(1.0 * DEF_3), 
        "e_hp": int(1.0 * E_HP_3), 
        "weight": WEIGHT * 0.6, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "oh_shield_0020": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0020.png", 
        "name": "沙鲁克战士盾", 
        "block_prob": BLOCK_PROB * 0.8, 
        "b_block_prob": B_BLOCK_PROB * 0.8, 
        "def": int(1.0 * DEF_3), 
        "crit_def": int(1.0 * DEF_3), 
        "e_hp": int(1.02 * E_HP_3), 
        "weight": WEIGHT * 0.6, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "oh_shield_0021": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0021.png", 
        "name": "铁面盾", 
        "block_prob": BLOCK_PROB * 1.02, 
        "b_block_prob": B_BLOCK_PROB * 1.02, 
        "def": int(1.0 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.05 * E_HP_5), 
        "weight": WEIGHT * 1.1, 
        "price": int(1.2 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_shield_0022": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0022.png", 
        "name": "蓝宝石镀金钢盾", 
        "block_prob": BLOCK_PROB * 0.95, 
        "b_block_prob": B_BLOCK_PROB * 0.9, 
        "def": int(1.0 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.0 * E_HP_5), 
        "weight": WEIGHT * 0.8, 
        "price": int(2.5 * PRICE_5), 
        "star": 5, 
        "remark": "价格远超其实际性能, 主要是突出使用者的身份象征", 
    }, 
    "oh_shield_0023": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0023.png", 
        "name": "烙魂教镀金方盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_4), 
        "crit_def": int(1.0 * DEF_4), 
        "e_hp": int(1.05 * E_HP_4), 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_4), 
        "star": 4, 
    }, 
    "oh_shield_0024": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0024.png", 
        "name": "黯金圣徽", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_6), 
        "crit_def": int(1.0 * DEF_6), 
        "e_hp": int(1.0 * E_HP_6), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_6), 
        "star": 6, 
        "remark": "", 
    }, 
    "oh_shield_0025": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0025.png", 
        "name": "露西安纳橡影盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.0 * E_HP_5), 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "remark": "", 
    }, 
    "oh_shield_0026": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0026.png", 
        "name": "赛娜影之盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.0 * E_HP_5), 
        "weight": WEIGHT * 1.1, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_shield_0027": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0027.png", 
        "name": "精钢盾", 
        "block_prob": BLOCK_PROB * 0.8, 
        "b_block_prob": B_BLOCK_PROB * 0.8, 
        "def": int(1.1 * DEF_4), 
        "crit_def": int(1.0 * DEF_4), 
        "e_hp": int(1.1 * E_HP_4), 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_shield_0028": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0028.png", 
        "name": "马梅里诺之盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.05 * DEF_5), 
        "crit_def": int(1.05 * DEF_5), 
        "e_hp": int(1.05 * E_HP_5), 
        "weight": WEIGHT * 1.0, 
        "price": int(1.1 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_shield_0029": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0029.png", 
        "name": "海曜之盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.1 * DEF_5), 
        "crit_def": int(1.1 * DEF_5), 
        "e_hp": int(1.0 * E_HP_5), 
        "weight": WEIGHT * 1.0, 
        "price": int(1.14 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_shield_0030": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0030.png", 
        "name": "金羽之盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.15 * E_HP_5), 
        "weight": WEIGHT * 1.0, 
        "price": int(1.2 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_shield_0031": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0031.png", 
        "name": "炽阳盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.05 * DEF_6), 
        "crit_def": int(1.05 * DEF_6), 
        "e_hp": int(1.1 * E_HP_6), 
        "weight": WEIGHT * 1.0, 
        "price": int(1.2 * PRICE_6), 
        "star": 6, 
    }, 
    "oh_shield_0032": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0032.png", 
        "name": "御鹰卫轻型盾", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(0.7 * DEF_5), 
        "crit_def": int(0.7 * DEF_5), 
        "e_hp": int(0.8 * E_HP_5), 
        "weight": WEIGHT * 0.5, 
        "price": int(1.05 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "oh_shield_0033": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0033.png", 
        "name": "蔷薇手盾", 
        "block_prob": BLOCK_PROB - 0.1, 
        "b_block_prob": 0, 
        "def": int(0.5 * DEF_5), 
        "crit_def": int(0.5 * DEF_5), 
        "e_hp": int(0.7 * E_HP_5), 
        "weight": WEIGHT * 0.25, 
        "price": int(1.21 * PRICE_5), 
        "star": 5, 
        "disable_back_equip": true, 
        "remark": "繁花公爵专属的奢华手盾. 与其说是为了防范致命伤, 不如说是为了挡住战场上的泥水, 血迹和粗鄙之人的臭汗. 公爵本人曾傲慢地表示:\"让这些脏东西碰到我的缎子衣服, 比杀了我还难受.\"", 
    }, 
    "oh_shield_0034": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0034.png", 
        "name": "马梅里诺誓约者之盾", 
        "block_prob": BLOCK_PROB * 1.05, 
        "b_block_prob": B_BLOCK_PROB * 1.05, 
        "def": int(1.0 * DEF_4), 
        "crit_def": int(1.0 * DEF_4), 
        "e_hp": int(1.0 * E_HP_4), 
        "weight": WEIGHT * 1.0, 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.ROAO]
        }, 
    }, 
    "oh_shield_0035": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0035.png", 
        "name": "叶尼塞里禁卫盾", 
        "block_prob": BLOCK_PROB * 0.8, 
        "b_block_prob": B_BLOCK_PROB * 0.8, 
        "def": int(0.8 * DEF_5), 
        "crit_def": int(0.8 * DEF_5), 
        "e_hp": int(1.1 * E_HP_5), 
        "weight": WEIGHT * 0.7, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.MARKA]
        }, 
    }, 
    "oh_shield_0036": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0036.png", 
        "name": "海曜捍卫者之盾", 
        "block_prob": BLOCK_PROB * 1.0, 
        "b_block_prob": B_BLOCK_PROB * 1.0, 
        "def": int(1.0 * DEF_5), 
        "crit_def": int(1.0 * DEF_5), 
        "e_hp": int(1.03 * E_HP_5), 
        "weight": WEIGHT * 1.0, 
        "price": int(1.05 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SAINA]
        }, 
    }, 
    "oh_shield_0037": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_shield/oh_shield_0037.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_shield/cover/oh_shield_0037.png", 
        "name": "瞑目", 
        "block_prob": BLOCK_PROB, 
        "b_block_prob": B_BLOCK_PROB, 
        "def": int(1.0 * DEF_6), 
        "crit_def": int(1.0 * DEF_6), 
        "e_hp": int(1.0 * E_HP_6), 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_6), 
        "star": 6, 
        "remark": "盾牌上描绘着教派的标志, 一把宝剑插在了一颗诡异的大脑上, 那颗眼睛似乎在看着你", 
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return oh_shield_list

static func get_uid_list() -> Array:
    return get_data().keys()
