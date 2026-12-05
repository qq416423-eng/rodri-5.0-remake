class_name BSThSwordData extends BSBaseData




const HIT_RATIO: = 0.7
const CRIT_PROB: = 0.25
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 4.5
const ATTACK_RANGE = 45

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 300
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 750
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const th_sword_list = {
    "th_sword_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0001.png", 
        "name": "罗奥双手剑", 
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
    "th_sword_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0002.png", 
        "name": "爱丽丝巨剑", 
        "atk": int(1.0 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.0 * PRICE_5), 
        "star": 5, 
        "remark": "海寇: 我\"有幸\"遇到过爱丽丝女仆骑士, 她就是拿着这把可怕的巨剑向我冲来, 我当时吓尿了, 被砍伤后装死才捡回一条命", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "th_sword_0003": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0003.png", 
        "name": "爱丽丝巨剑", 
        "atk": int(1.0 * ATK_5) + 3, 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.02 * PRICE_5), 
        "star": 5, 
        "remark": "海寇: 我\"有幸\"遇到过爱丽丝女仆骑士, 她就是拿着这把可怕的巨剑向我冲来, 我当时吓尿了, 被砍伤后装死才捡回一条命", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "th_sword_0004": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0004.png", 
        "name": "露西安纳近卫队巨剑", 
        "atk": int(1.2 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE + 5, 
        "weight": WEIGHT * 1.5, 
        "price": int(1.4 * PRICE_5), 
        "attack_speed_plus": -0.15, 
        "cavalvy_forbid": true, 
        "stun_prop": 0.2, 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "th_sword_0005": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0005.png", 
        "name": "红鳞巨牙", 
        "atk": int(1.0 * ATK_6), 
        "hit_ratio": HIT_RATIO + 0.05, 
        "crit_prob": CRIT_PROB + 0.05, 
        "crit_atk_ratio": CRIT_ATK_RATIO + 0.5, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.2, 
        "price": int(1.0 * PRICE_6), 
        "star": 6, 
        "remark": "这把巨剑出自传奇铁匠 - 沃丹, 一个不折不扣的疯子, 癖好是做一些丧心病狂的实验. \"平日里的莫瑞娅就像深海中的黑珍珠，冷静优雅, 是我的心目中的女神, 然而, 当她挥舞这把血红巨剑时, 便会化身深渊恶魔, 令人不寒而栗\" - 来自一位资深海寇的感慨"
    }, 
    "th_sword_0006": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0006.png", 
        "name": "狂战士之刃", 
        "atk": int(1.13 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.2 * PRICE_4), 
        "weight_attack_speed_debuff_double": true, 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
    }, 
    "th_sword_0007": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0007.png", 
        "name": "沙鲁克狂怒之刃", 
        "atk": int(1.07 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB + 0.05, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.2 * PRICE_4), 
        "weight_attack_speed_debuff_double": true, 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_sword_0008": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0008.png", 
        "name": "掠夺者弯刀", 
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
    "th_sword_0009": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0009.png", 
        "name": "割喉者弯刀", 
        "atk": int(1.07 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB - 0.05, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.9, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_sword_0010": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0010.png", 
        "name": "金羽大剑", 
        "atk": int(1.02 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.0, 
        "price": int(1.0 * PRICE_4), 
        "star": 4, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "th_sword_0011": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0011.png", 
        "name": "沙鲁克绝命之刃", 
        "atk": int(1.05 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB + 0.05, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT, 
        "price": int(1.2 * PRICE_5), 
        "weight_attack_speed_debuff_double": true, 
        "star": 5, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "th_sword_0012": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0012.png", 
        "name": "星辰巨剑", 
        "atk": int(1.1 * ATK_6), 
        "hit_ratio": HIT_RATIO + 0.05, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.3, 
        "price": int(1.32 * PRICE_6), 
        "star": 6, 
    }, 
    "th_sword_0013": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0013.png", 
        "name": "帝王之影", 
        "atk": int(1.05 * ATK_5), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE - 5, 
        "weight": WEIGHT * 1.1, 
        "price": int(1.2 * PRICE_5), 
        "star": 5, 
    }, 
    "th_sword_0014": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0014.png", 
        "name": "法典执行者巨剑", 
        "atk": int(0.95 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "stun_prop": 0.15, 
        "melee_damage_to_stunned_target_plus": 0.4, 
        "weight": WEIGHT * 1.1, 
        "price": int(1.38 * PRICE_6), 
        "star": 6, 
    }, 
    "th_sword_0015": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_sword/th_sword_0015.png", 
        "name": "黑山羊之刃", 
        "atk": int(1.1 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "stun_prop": 0.01, 
        "weight": WEIGHT * 1.0, 
        "price": int(1.0 * PRICE_6), 
        "star": 6, 
        "remark": "这柄漆黑长刃, 是艾德拉斯王国中最锋利的“污名之剑”. 当埃里克的法典无法审判狡猾的叛徒, 当乔安娜的重盾因顾及平民而无法推进时, 薇诺娜便会手持此刃自黑夜中降临. 它摒弃了所有无意义的防守与试探, 其超乎寻常的锋利, 只为了以最快的速度, 最恐怖的破坏力, 为塞瑞雅女王清除一切王座下的阻碍."
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return th_sword_list

static func get_uid_list() -> Array:
    return get_data().keys()
