class_name BSOhSwordData extends BSBaseData




const HIT_RATIO: = 0.7
const CRIT_PROB: = 0.25
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 2
const ATTACK_RANGE = 35

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 150
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 450
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const oh_sword_list = {
    "oh_sword_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0001.png", 
        "name": "单手剑", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
    }, 
    "oh_sword_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0002.png", 
        "name": "砍柴刀", 
        "atk": int(1.0 * ATK_1), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(1.0 * PRICE_1), 
        "star": 1, 
        "remark": "村民好帮手", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_sword_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0001.png", 
        "name": "赛娜战士单手剑", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "remark": "赛娜正规军常用武器", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0003_02": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0001_02.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_sword/cover/oh_sword_0011.png", 
        "name": "赛娜战士单手剑", 
        "atk": int(1.02 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.05 * PRICE_3), 
        "star": 3, 
        "remark": "赛娜正规军常用武器", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0004.png", 
        "name": "猎人短剑", 
        "atk": int(1.0 * ATK_2), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.0 * PRICE_2), 
        "star": 2, 
        "remark": "猎人: 打猎专用, 你用来打劫? 强盗: 打劫不也是寻找猎物吗?", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_sword_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0005.png", 
        "name": "匕首", 
        "atk": int(0.8 * ATK_1), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.3, 
        "price": int(1.0 * PRICE_1), 
        "attack_speed_plus": 0.1, 
        "star": 1, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "oh_sword_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0006.png", 
        "name": "护卫短剑", 
        "atk": int(1.05 * ATK_2), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.1 * PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "oh_sword_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0007.png", 
        "name": "护卫长剑", 
        "atk": int(0.95 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(0.95 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "oh_sword_0008": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0007.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_sword/cover/oh_sword_0008.png", 
        "name": "护卫长剑", 
        "atk": int(0.97 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "color": Color(0.75, 0.75, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity_exclude": [WSCountryData.ETHNICITY_ENUM.SHALUK]
        }, 
    }, 
    "oh_sword_0009": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0009.png", 
        "name": "赛娜短剑", 
        "atk": int(1.05 * ATK_2), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(1.1 * PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0010": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0010.png", 
        "name": "赛娜短剑", 
        "atk": int(1.07 * ATK_2), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(1.1 * PRICE_2), 
        "star": 2, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0012": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0012.png", 
        "name": "艾德拉斯亲卫队单手剑", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0013": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0013.png", 
        "name": "艾德拉斯亲卫队单手剑", 
        "atk": int(1.0 * ATK_5) + 3, 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.02 * PRICE_4), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0014": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0014.png", 
        "name": "罗奥战士单手剑", 
        "atk": int(1.03 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.05 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_sword_0015": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0015.png", 
        "name": "罗奥战士单手剑", 
        "atk": int(1.05 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_sword_0016": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0016.png", 
        "name": "罗奥赤魂短剑", 
        "atk": int(0.92 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(1.0 * PRICE_4), 
        "attack_speed_plus": 0.05, 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_sword_0017": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/oh_sword/cover/oh_sword_0017.png", 
        "name": "罗奥赤魂短剑", 
        "atk": int(0.95 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(1.05 * PRICE_4), 
        "attack_speed_plus": EquipmentPropConfig.WEAPON_ATTACK_SPEED_PLUS_4, 
        "star": 4, 
        "color": Color(0.8, 0.8, 0.8, 1), 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_sword_0018": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0018.png", 
        "name": "格洛菲斯的自制弯刀", 
        "atk": int(1.15 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 2, 
        "price": int(1.5 * PRICE_6), 
        "weight_attack_speed_debuff_double": true, 
        "star": 6, 
        "remark": "强盗头目 - 格洛菲斯的标志性物件之一: 这把银色弯刀, 不仅是他屠戮的工具. 也是他最为自豪的杰作. 除了杀人放火外, 他唯一正常的爱好就是锻造刀剑了. 每次战斗结束之后, 他都会把这把刀擦的很亮."
    }, 
    "oh_sword_0019": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0019.png", 
        "name": "赛尔科的钢制短剑", 
        "atk": int(0.96 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(1.3 * PRICE_5), 

        "attack_speed_plus": EquipmentPropConfig.WEAPON_ATTACK_SPEED_PLUS_5, 
        "star": 5, 
        "remark": "森蚺最爱的短剑, 非常适合在森林/洞穴这种复杂环境中使用"
    }, 
    "oh_sword_0020": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0020.png", 
        "name": "镰刀", 
        "atk": int(1.0 * ATK_1), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(1.0 * PRICE_1), 
        "star": 1, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0021": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0021.png", 
        "name": "马尔克弯刀", 
        "atk": int(1.0 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.05 * PRICE_3), 
        "attack_speed_plus": 0.02, 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0022": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0022.png", 
        "name": "马尔克红鹰弯刀", 
        "atk": int(0.97 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "attack_speed_plus": EquipmentPropConfig.WEAPON_ATTACK_SPEED_PLUS_4_LOW, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0023": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0023.png", 
        "name": "马尔克红鹰弯刀", 
        "atk": int(1.0 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "attack_speed_plus": EquipmentPropConfig.WEAPON_ATTACK_SPEED_PLUS_4_LOW, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0024": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0024.png", 
        "name": "黯金圣剑", 
        "atk": int(1.0 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1 * PRICE_6), 
        "star": 6, 
        "remark": ""
    }, 
    "oh_sword_0025": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0025.png", 
        "name": "露西安纳橡影剑", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1 * PRICE_5), 
        "star": 5, 
        "remark": ""
    }, 
    "oh_sword_0026": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0026.png", 
        "name": "铁誓者短剑", 
        "atk": int(0.92 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.8, 
        "price": int(1.0 * PRICE_5), 
        "attack_speed_plus": 0.05, 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_sword_0027": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0027.png", 
        "name": "马尔克晨辉弯刀", 
        "atk": int(0.97 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "attack_speed_plus": EquipmentPropConfig.WEAPON_ATTACK_SPEED_PLUS_5_LOW, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0028": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0028.png", 
        "name": "流浪骑士之剑", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": HIT_RATIO + 0.05, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.1 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_sword_0029": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0029.png", 
        "name": "赛娜战士长剑", 
        "atk": int(1.0 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE + 5, 
        "weight": WEIGHT, 
        "price": int(1.05 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "oh_sword_0030": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0030.png", 
        "name": "伏击者短剑", 
        "atk": int(0.9 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE - 5, 
        "attack_speed_plus": 0.1, 
        "weight": 0.6 * WEIGHT, 
        "price": int(1.17 * PRICE_5), 
        "star": 5, 
    }, 
    "oh_sword_0031": {

        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0031.png", 
        "name": "血蔷薇细剑", 
        "atk": int(0.85 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "attack_ignore_def_by_practise_0_5": true, 
        "weight": 1.0 * WEIGHT, 
        "price": int(1.51 * PRICE_6), 
        "star": 6, 
        "remark": "繁花公爵弗洛里安厌恶粗暴的劈砍, 使用的武器 - 血蔷薇细剑专为优雅的刺击而生, 它能精准挑开铠甲缝隙, 使敌人的防御在绝对的战斗技巧面前形同虚设."
    }, 
    "oh_sword_0032": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0032.png", 
        "name": "马梅里诺誓约者之剑", 
        "atk": int(1.02 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.0, 
        "price": int(1.05 * PRICE_5), 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "oh_sword_0033": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0033.png", 
        "name": "血翎神鹰之剑", 
        "atk": int(1.0 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "one_hand_no_shield_atk_speed_bonus": 0.1, 
        "weight": WEIGHT * 1.0,
        "price": int(1.0 * PRICE_6),
        "star": 6,
    },
    # MOD: 新增武器 — 残樱 (原名樱痕存念, 昙的故乡御神刀)
    "oh_sword_0034": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0034.png",
        "name": "残樱",
        "atk": int(1.0 * ATK_6),
        "hit_ratio": HIT_RATIO + 0.05,
        "crit_prob": CRIT_PROB,
        "crit_atk_ratio": CRIT_ATK_RATIO,
        "attack_range": ATTACK_RANGE + 5,
        "weight": WEIGHT * 0.8,
        "attack_speed_plus": 0.05,
        "stun_prop": 0.10,
        "on_kill_atk_boost_30s": 0.007,
        "splash_damage": true,
        "price": int(1.2 * PRICE_6),
        "star": 6,
        "remark": "赤色刀身、波浪刃纹的长刀. 传为出云神国献给祖神的「御神刀」, 置于樱树下, 落英触刃即碎, 故名「残樱」. 刀铭实为「见归」——被刻去的前字, 是「不」."
    },
    # MOD: 散华太刀已迁移至 BSThBluntData.gd (th_blunt_0007, 归类双手钝器: 斩击未死必眩晕1.2秒, 骑兵无法使用)
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return oh_sword_list

static func get_uid_list() -> Array:
    return get_data().keys()
