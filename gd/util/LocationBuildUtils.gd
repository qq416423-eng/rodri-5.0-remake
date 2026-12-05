class_name LocationBuildUtils


static func check_build_conditions(_build_code: String, _slot_info: Dictionary) -> bool:
    var _build_config = LocationBuildConstants.get_build_config(_build_code)
    var _allow_build: = true
    if _build_config.slot_type == LocationBuildConstants.BUILD_SLOT_TYPE_ENUM.BIG_SLOT\
and _slot_info.type == LocationBuildConstants.BUILD_SLOT_TYPE_ENUM.SMALL_SLOT:
        _allow_build = false

    return _allow_build

static func get_build_skil_require_info(_ideal_skill: Dictionary, _hero_prop: BSSoldierProp) -> Dictionary:
    var _hero_skill: = {}
    var _composite_level = 0
    var _skill_require_info_content = ""
    var _hero_skill_content = ""

    for _skill_field_name: String in _ideal_skill.keys():
        var _skill_level: int = 0
        if CommonUtils.is_not_null(_hero_prop):
                _skill_level = _hero_prop.get(_skill_field_name)

        _hero_skill[_skill_field_name] = _skill_level
        _composite_level += _skill_level * _ideal_skill.get(_skill_field_name)
        _skill_require_info_content += SkillConstants.get_skill_name(_skill_field_name) + " "\
+ ("++" if _ideal_skill.get(_skill_field_name) > 0.5 else "+") + " "
        _hero_skill_content += SkillConstants.get_skill_name(_skill_field_name) + " " + str(_skill_level) + " "

    if CommonUtils.is_null(_hero_prop):
        _hero_skill_content = "..."

    var _build_level: = int(min(max(1, (_composite_level / 2)), LocationConfig.BUILD_MAX_LEVEL))

    return {
        "build_level": _build_level, 
        "upgrade_build_level": min(_build_level + 1, LocationConfig.BUILD_MAX_LEVEL), 

        "composite_level": int(_composite_level), 
        "hero_skill": _hero_skill, 
        "skill_require_info_content": _skill_require_info_content, 
        "hero_skill_content": _hero_skill_content, 
    }


static func get_processed_build_info(
    _build_code: String, 
    _manager_hero_uid: String, 


    _build_level: = -1
) -> Dictionary:
    var _hero_prop: BSSoldierProp

    if StringUtils.is_not_empty(_manager_hero_uid):
        _hero_prop = SoldierUtils.get_bs_soldier_prop_by_uid(_manager_hero_uid)

    var _build_config: Dictionary = LocationBuildConstants.get_build_config(_build_code)

    var _skil_require_info: Dictionary = LocationBuildUtils.get_build_skil_require_info(_build_config.ideal_skill, _hero_prop)
    if _build_level <= 0:
        _build_level = _skil_require_info.build_level
    
    # MOD: PRISON_SMALL 最高只能升到2级
    var _max_level: int = LocationConfig.BUILD_MAX_LEVEL
    if _build_code == LocationBuildConstants.BUILD_CODE_ENUM.PRISON_SMALL:
        _max_level = 2
    _build_level = min(_build_level, _max_level)
    var _upgrade_build_level: int = min(_skil_require_info.upgrade_build_level, _max_level)

    var _build_spend_money: int = _build_config.build_spend_money_base + _build_level * _build_config.build_spend_money_level_plus
    var _build_spend_days: int = _build_config.build_spend_days


    var _real_value = get_build_config_value_by_build_config(_build_config, _build_level)

    var _effect_description: String = _build_config.effect_description.replace("#{value}", str(_real_value))
    var _build_upgrade_money: int = (_upgrade_build_level - _build_level) * _build_config.upgrade_spend_money_level_plus
    var _upgrade_real_value: int = _build_config.value_base + _upgrade_build_level * _build_config.value_level_plus
    var _upgrade_effect_description: String = _build_config.effect_description.replace("#{value}", str(_upgrade_real_value))

    return {
        "hero_uid": _manager_hero_uid, 
        "hero_prop": _hero_prop, 

        "skill_require_info_content": _skil_require_info.skill_require_info_content, 

        "hero_rel_skill_info_content": _skil_require_info.hero_skill_content, 
        "build_level": _build_level, 
        "upgrade_build_level": _upgrade_build_level, 
        "build_spend_money": _build_spend_money, 
        "build_upgrade_money": _build_upgrade_money, 
        "build_destory_money": int(_build_spend_money * LocationConfig.BUILD_DESTORY_REFUND_RATE), 
        "build_cancel_upgrade_refund_money": int(_build_upgrade_money * LocationConfig.BUILD_DESTORY_REFUND_RATE), 
        "build_spend_days": _build_spend_days, 
        "upgrade_spend_days": _build_config.upgrade_spend_days, 
        "slot_type": _build_config.slot_type, 
        "effect_description": _effect_description, 
        "upgrade_effect_description": _upgrade_effect_description, 
        "description": _build_config.description, 
        "name": _build_config.name, 
        "icon_path": _build_config.icon_path, 
    }

static func get_build_config_value(_build_code: String, _build_level: int) -> int:
    var _build_config: Dictionary = LocationBuildConstants.get_build_config(_build_code)
    return get_build_config_value_by_build_config(_build_config, _build_level)

static func get_build_config_value_by_build_config(_build_config: Dictionary, _build_level: int) -> int:
    return _build_config.value_base + _build_level * _build_config.value_level_plus


static func has_build(city_data: Dictionary) -> bool:
    if not city_data.has("build_info"):
        return false

    for _slot_dic: Dictionary in city_data.build_info.values():
        if _slot_dic.has("build_status")\
and [
                LocationBuildConstants.BUILD_STATUS_ENUM.BUILDING, 
                LocationBuildConstants.BUILD_STATUS_ENUM.FINISH, 
                LocationBuildConstants.BUILD_STATUS_ENUM.UPGRADE, 
            ].has(_slot_dic.build_status):
                return true

    return false


static func list_build_progress_info(city_data: Dictionary) -> Array:
    var _result = []
    if not city_data.has("build_info"):
        return _result

    for _solt_config: Dictionary in city_data.build_slot:
        if not city_data.build_info.has(_solt_config.code):
            continue

        var _slot_dic = city_data.build_info.get(_solt_config.code)

        if not [
            LocationBuildConstants.BUILD_STATUS_ENUM.BUILDING, 
            LocationBuildConstants.BUILD_STATUS_ENUM.UPGRADE
        ].has(_slot_dic.build_status):
            continue

        _result.append(
            {
                "build_status": _slot_dic.build_status, 
                "progress_percent_float": (WSData.system_counter - _slot_dic.start_time) / _slot_dic.days
            }
        )

    return _result


static func get_build_progress_percent(_build_info: Dictionary) -> int:
    var _percent: = int((WSData.system_counter - _build_info.start_time) * 100 / _build_info.days)
    if _percent > 100:
        _percent = 100

    return _percent


static func get_barracks_max_nop(_location_code: String) -> int:
    var _max_nop = 0

    var _finish_build_info_list = WSLocationData.get_finish_build_info_list(_location_code)

    for _build_info: Dictionary in _finish_build_info_list:
        match _build_info.build_code:
            LocationBuildConstants.BUILD_CODE_ENUM.BARRACKS, \
LocationBuildConstants.BUILD_CODE_ENUM.BARRACKS_SMALL:
                _max_nop += get_build_config_value(_build_info.build_code, _build_info.build_level)

    return _max_nop


static func check_has_build(_location_code: String, _build_code_list: Array) -> bool:
    var _finish_build_info_list = WSLocationData.get_finish_build_info_list(_location_code)

    for _build_info: Dictionary in _finish_build_info_list:
        if _build_code_list.has(_build_info.build_code):
            return true

    return false

static func check_has_build_barracks(_location_code: String) -> bool:
    return check_has_build(_location_code, LocationBuildConstants.BARRACKS_CODE_LIST)


static func get_barracks_nop(_location_code: String) -> int:
    var _location_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if not _location_data.has("barracks_team_info"):
        return 0

    return _location_data.barracks_team_info.size()
