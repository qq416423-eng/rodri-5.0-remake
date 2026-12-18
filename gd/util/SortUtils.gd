class_name SortUtils

static func sort_by_spriority(_a, _b) -> bool:
    if _a.s_priority > _b.s_priority:
        return true

    return false

static func save_time_sort_desc(_a, _b) -> bool:
    return _a.save_time > _b.save_time

static func sort_by_int_desc(_a, _b) -> bool:
    return _a > _b

static func sort_by_unit_detail_type(_a, _b) -> bool:
    return _a.unit_detail_type > _b.unit_detail_type

static func sort_by_price_desc(_good_simple_json1: Dictionary, _good_simple_json2: Dictionary) -> bool:
    var _good_json1 = GoodsUtils.get_json_by_simple_json(_good_simple_json1.item)
    var _good_json2 = GoodsUtils.get_json_by_simple_json(_good_simple_json2.item)
    return _good_json1.price > _good_json2.price

static func sort_by_weapon_dic_price_desc(_a, _b) -> bool:
    return _a.weapon_dic.price > _b.weapon_dic.price

static func sort_by_shortcut_asc(_a, _b):
    return _a.shortcut < _b.shortcut

static func sort_by_instance_id_asc(_a, _b) -> bool:
    return _b.get_instance_id() > _a.get_instance_id()

static func sort_by_sort_desc(_a: BSSoldier, _b: BSSoldier) -> bool:
    return _a.get_sort() < _b.get_sort()

static func living_status_sort(_a: Dictionary, _b: Dictionary):
    var _sort_living_status_list = [
        BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY, 
        BSSoldierConstants.LIVING_STATUS_ENUM.DEATH, 
        BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE
    ]
    var _sort_unit_type_list = [
        BSSoldierConstants.H_TYPE_ENUM.HERO, 
        BSSoldierConstants.H_TYPE_ENUM.SOLDIER
    ]



    if _a.soldier.htype != _b.soldier.htype:
            return _sort_unit_type_list.find(_a.soldier.htype)\
< _sort_unit_type_list.find(_b.soldier.htype)

    return _sort_living_status_list.find(_a.living_status)\
< _sort_living_status_list.find(_b.living_status)

static func group_num_asc(_a: Dictionary, _b: Dictionary) -> bool:
    return _a.group_num < _b.group_num


static func recruit_sort(_a: Dictionary, _b: Dictionary) -> bool:
    var _a_soldier_json = SoldierUtils.get_json_by_uid(_a.uid)
    var _b_soldier_json = SoldierUtils.get_json_by_uid(_b.uid)




    return _a_soldier_json.price > _b_soldier_json.price

static func soldier_simple_info_sort(_a: Dictionary, _b: Dictionary) -> bool:
    var _a_star = CommonUtils.get_value(_a, "star", 1000)
    var _b_star = CommonUtils.get_value(_b, "star", 1000)

    if _a.get("is_leader", false):
        _a_star += 1000
    if _b.get("is_leader", false):
        _b_star += 1000

    if _a.htype == BSSoldierConstants.H_TYPE_ENUM.HERO:
        _a_star += 1000
    if _b.htype == BSSoldierConstants.H_TYPE_ENUM.HERO:
        _b_star += 1000

    return _a_star > _b_star

static func sort_by_hp(_a: Dictionary, _b: Dictionary) -> bool:
    if not _a.has("hp"):
        return false

    if not _b.has("hp"):
        return true

    return _a.hp < _b.hp

static func speed_reduction_sort(_a: Dictionary, _b: Dictionary) -> bool:
    return _a.speed_reduction < _b.speed_reduction

static func sort_by_is_surrend_desc(_a: Dictionary, _b: Dictionary) -> bool:
    if _a.has("is_surrend") and _a.is_surrend:
        return true

    if _b.has("is_surrend") and _b.is_surrend:
        return false

    return false

static func soldier_star_sort_desc(_soldier_uid1: String, _soldier_uid2: String) -> bool:


    var _star1: = 0
    if SoldierUtils.is_hero_by_uid(_soldier_uid1):
        _star1 = 10
    else:
        _star1 = GlobalSoldierInfo.get_star(_soldier_uid1)

    var _star2: = 0
    if SoldierUtils.is_hero_by_uid(_soldier_uid2):
        _star2 = 10
    else:
        _star2 = GlobalSoldierInfo.get_star(_soldier_uid2)

    return _star1 < _star2

static func location_code_sort_by_type_desc(_location_code1: String, _location_code2: String) -> bool:
    return LocationConstants.LOCATION_TYPE_ENUM.values().find(
        LocationUtils.get_location_type(_location_code1)
    ) < LocationConstants.LOCATION_TYPE_ENUM.values().find(
        LocationUtils.get_location_type(_location_code2)
    )
