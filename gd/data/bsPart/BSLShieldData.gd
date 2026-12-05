class_name BSLShieldData extends BSBaseData

const WEIGHT = 15
const B_BLOCK_PROB = 0.4

const E_HP_1 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const E_HP_2 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const E_HP_3 = 1200
const E_HP_4 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const E_HP_5 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const E_HP_6 = int(E_HP_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 700
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const l_shield_list = {
    "l_shield_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/l_shield/l_shield_0001.png", 
        "name": "卡兰特铁壁巨盾", 
        "b_block_prob": B_BLOCK_PROB, 
        "e_hp": int(E_HP_4 * 1.0), 
        "weight": WEIGHT * 1.0, 
        "price": int(PRICE_4 * 1.0), 
        "star": 4, 
    }
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return l_shield_list

static func get_uid_list() -> Array:
    return get_data().keys()
