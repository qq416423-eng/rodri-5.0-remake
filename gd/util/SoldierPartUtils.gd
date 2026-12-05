class_name SoldierPartUtils

const BsArmourData = preload("res://gd/data/bsPart/BSArmourData.gd")
const BsBaseData = preload("res://gd/data/bsPart/BSBaseData.gd")
const BsBodyData = preload("res://gd/data/bsPart/BSBodyData.gd")
const BsCommodityData = preload("res://gd/data/bsPart/BSCommodityData.gd")
const BsFoodData = preload("res://gd/data/bsPart/BSFoodData.gd")
const BsHairData = preload("res://gd/data/bsPart/BSHairData.gd")
const BsHarmourData = preload("res://gd/data/bsPart/BSHarmourData.gd")
const BsHelmetData = preload("res://gd/data/bsPart/BSHelmetData.gd")
const BsHorseData = preload("res://gd/data/bsPart/BSHorseData.gd")
const BslShieldData = preload("res://gd/data/bsPart/BSLShieldData.gd")
const BsOhAxeData = preload("res://gd/data/bsPart/BSOhAxeData.gd")
const BsOhBluntData = preload("res://gd/data/bsPart/BSOhBluntData.gd")
const BsOhLanceData = preload("res://gd/data/bsPart/BSOhLanceData.gd")
const BsOhPoleData = preload("res://gd/data/bsPart/BSOhPoleData.gd")
const BsOhShieldData = preload("res://gd/data/bsPart/BSOhShieldData.gd")
const BsOhSwordData = preload("res://gd/data/bsPart/BSOhSwordData.gd")
const BsOhThrowData = preload("res://gd/data/bsPart/BSOhThrowData.gd")
const BsShoeData = preload("res://gd/data/bsPart/BSShoeData.gd")
const BsShoulderData = preload("res://gd/data/bsPart/BSShoulderData.gd")
const BsThAxeData = preload("res://gd/data/bsPart/BSThAxeData.gd")
const BsThBowData = preload("res://gd/data/bsPart/BSThBowData.gd")
const BsThCrossbowData = preload("res://gd/data/bsPart/BSThCrossbowData.gd")
const BsThPoleData = preload("res://gd/data/bsPart/BSThPoleData.gd")
const BsThSwordData = preload("res://gd/data/bsPart/BSThSwordData.gd")
const BsCarriageData = preload("res://gd/data/bsPart/BSCarriageData.gd")
const BsThBluntData = preload("res://gd/data/bsPart/BSThBluntData.gd")

static func is_forbid(_part_json) -> bool:
    if _part_json == null:
        return false

    if _part_json.has("break") and _part_json.break:
        return true

    if _part_json.has("disable") and _part_json.disable:
        return _part_json.disable

    return false


static func get_cavalry_t_path(_t_path: String) -> String:

    var _name_start_neg_1 = _t_path.rfind("/")
    var _name = StringUtils.substringEnd(_t_path, _name_start_neg_1 + 1)
    return StringUtils.substringStart(_t_path, _name_start_neg_1) + "/horse/" + _name


static func get_bshield_t_path(_t_path):
    var _name_start_neg_1 = _t_path.rfind("/")
    var _name = StringUtils.substringEnd(_t_path, _name_start_neg_1 + 1)
    return StringUtils.substringStart(_t_path, _name_start_neg_1) + "/b_shield/" + _name


static func get_cover_path(_t_path: String):
    var _name_start_neg_1 = _t_path.rfind("/")
    var _name = StringUtils.substringEnd(_t_path, _name_start_neg_1 + 1)
    return StringUtils.substringStart(_t_path, _name_start_neg_1) + "/cover/" + _name


static func get_place_t_path_up(_t_path: String):
    var _name_start_neg_1 = _t_path.rfind("/")
    var _name = StringUtils.substringEnd(_t_path, _name_start_neg_1 + 1)
    return StringUtils.substringStart(_t_path, _name_start_neg_1) + "/p_shield_up/" + _name


static func get_place_t_path_down(_t_path: String):
    var _name_start_neg_1 = _t_path.rfind("/")
    var _name = StringUtils.substringEnd(_t_path, _name_start_neg_1 + 1)
    return StringUtils.substringStart(_t_path, _name_start_neg_1) + "/p_shield_down/" + _name












static func get_all_part_gd() -> Array:
    return [
        BsArmourData, BsBaseData, BsBodyData, BsCommodityData, BsFoodData, 
        BsHairData, BsHarmourData, BsHelmetData, BsHorseData, BslShieldData, 
        BsOhAxeData, BsOhBluntData, BsThBluntData, 
        BsOhLanceData, BsOhPoleData, BsOhShieldData, 
        BsOhSwordData, BsOhThrowData, BsShoeData, BsShoulderData, BsThAxeData, 
        BsThBowData, BsThCrossbowData, BsThPoleData, BsThSwordData, BSCarriageData, 
        BSThFirearmData, 
    ]
