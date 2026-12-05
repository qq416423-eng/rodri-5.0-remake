class_name CountryUtils

static func get_country_name_by_country_code(_country_code: String) -> String:
    if StringUtils.is_empty(_country_code):
        return "未知国家"

    return WSCountryData.get_country_name(_country_code)

static func get_country_name_by_hero_uid(_hero_uid: String) -> String:
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    if not _hero_json.has("belong_country"):
        return "未知国家"

    return get_country_name_by_country_code(_hero_json.belong_country)

static func get_country_code_by_hero_uid(_hero_uid: String) -> String:
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    return CommonUtils.get_value(_hero_json, "belong_country", "")

static func get_team_rel_type_enum_by_belong_country(
    _belong_country1: String, _belong_country2: String
) -> MWTeamConstants.TEAM_REL_TYPE_ENUM:
    var _rel_value: int = GlobalCountryData.get_country_rel_value_by_country_code(
        _belong_country1, _belong_country2
    )
    return TeamUtils.get_rel_type_enum_by_rel_value(_rel_value)

static func get_required_reputation_to_join_country(_country_code: String) -> int:
    return WSCountryData.get_required_reputation_to_join_country(_country_code)

static func get_king_uid_by_country_code(_country_code: String) -> String:
    return GlobalCountryData.get_king_uid_by_country_code(_country_code)



static func handle_player_country_npc_relation_change(
    _country_code: String, 

    _king_or_honorable_lord_relation_value_plus: int, 

    _exclude_hero_uid_list: Array, 

    _relation_value_interval: Array
) -> void :
    var _king_or_honorable_lord_uid_list: Array = list_king_or_honorable_lord_uid_list(_country_code)

    for _hero_uid: String in _king_or_honorable_lord_uid_list:
        if _exclude_hero_uid_list.has(_hero_uid):
            continue

        SoldierUtils.plus_player_relation_value(
            _hero_uid, _king_or_honorable_lord_relation_value_plus, false, _relation_value_interval
        )



static func list_king_or_honorable_lord_uid_list(_country_code: String) -> Array:
    var _hero_uid_list: Array = list_lord_uid_by_country_code(_country_code)

    var _result_hero_uid_list = []

    for _hero_uid: String in _hero_uid_list:
        var _hero_json: Dictionary = SoldierUtils.get_hero_json(_hero_uid)
        if SoldierUtils.is_king(_hero_json) or SoldierUtils.is_honorable_hero(_hero_json):
            _result_hero_uid_list.append(_hero_uid)

    return _result_hero_uid_list


static func list_lord_uid_by_country_code(_country_code: String) -> Array:
    var result_hero_uid_list: Array = []
    for _hero_data: Dictionary in GlobalSoldierInfo.hero_dic.values():
        if SoldierUtils.is_lord(_hero_data) and SoldierUtils.get_belong_country(_hero_data) == _country_code:
            result_hero_uid_list.append(_hero_data.uid)

    return result_hero_uid_list

static func get_country_rel_value(_mw_team_node1: MWTeam, _mw_team_node2: MWTeam) -> int:
    return get_country_rel_value_by_country_code(
        _mw_team_node1.get_belong_country(), _mw_team_node2.get_belong_country()
    )

static func get_player_country_rel_type_enum(_target_country_code: String) -> MWTeamConstants.TEAM_REL_TYPE_ENUM:
    return get_team_rel_type_enum_by_belong_country(SoldierUtils.get_player_belong_country(), _target_country_code)

static func get_player_country_rel_value(_target_country_code: String) -> int:
    return get_country_rel_value_by_country_code(SoldierUtils.get_player_belong_country(), _target_country_code)

static func get_country_rel_value_by_country_code(_country_code1: String, _country_code2: String) -> int:
    return GlobalCountryData.get_country_rel_value_by_country_code(_country_code1, _country_code2)

static func update_country_relation_to_hostile(_country_code1: String, _country_code2: String) -> void :
    update_country_relation_value(_country_code1, _country_code2, -10, true)

static func handle_country_change_to_war(_origin_country_code: String, _target_country_code: String) -> void :
    GlobalCountryData.handle_country_change_to_war(_origin_country_code, _target_country_code)

static func get_country_lord_warlike_score(_country_code: String) -> int:
    var _lord_uid_list: Array = list_lord_uid_by_country_code(_country_code)

    if ArrayUtils.is_empty(_lord_uid_list):
        return 0


    var _lord_json_list: Array = []
    for _lord_uid: String in _lord_uid_list:
        if StringUtils.equals(_lord_uid, SoldierUtils.get_player_hero_uid()):
            continue

        _lord_json_list.append(SoldierUtils.get_hero_json(_lord_uid))

    _lord_json_list.sort_custom(
        func(_json1: Dictionary, _json2: Dictionary) -> bool:
            return _json1.level < _json2.level
    )

    var _total_weighted_score: float = 0.0
    var _total_weights: float = 0.0


    for i in range(_lord_json_list.size()):
        var _warlike_level: int = CommonUtils.get_value(_lord_json_list[i], "warlike_level", 0)



        var _weight = i + 1

        _total_weighted_score += _warlike_level * _weight
        _total_weights += _weight


    return int(_total_weighted_score * 10 / _total_weights)

static func update_country_relation_value(
    _country_code1: String, _country_code2: String, 
    _value: int, 

    _is_sync_update: bool
) -> void :
    GlobalCountryData.update_country_relation_value(
        _country_code1, _country_code2, _value, _is_sync_update
    )










static func plus_player_with_country_lord_relation_value(
    _country_code: String, 
    integrity_level_enum_list: Array, 
    _plus_value: int, 
    _is_include_king: bool, 

    _exclude_hero_uid_list: = []
) -> void :
    var _hero_uid_list: Array = list_lord_uid_by_country_code(_country_code)
    for _hero_uid: String in _hero_uid_list:
        if _exclude_hero_uid_list.has(_hero_uid):
            continue

        var _hero_json: Dictionary = SoldierUtils.get_hero_json(_hero_uid)
        if not _is_include_king and SoldierUtils.is_king(_hero_json):
            continue

        if integrity_level_enum_list.has(_hero_json.integrity_level):
            SoldierUtils.plus_player_relation_value(_hero_uid, _plus_value, false)

static func plus_player_with_country_lord_relation_value_combination(
    _country_code: String, _integrity_level_plus_value_dic_list: Array, 
    _is_include_king: bool, _exclude_hero_uid_list: = []
) -> void :
    if ArrayUtils.is_empty(_integrity_level_plus_value_dic_list):
        return

    for _integrity_level_plus_value_dic: Dictionary in _integrity_level_plus_value_dic_list:
        plus_player_with_country_lord_relation_value(
            _country_code, [_integrity_level_plus_value_dic.integrity_level], 
            _integrity_level_plus_value_dic.value, _is_include_king, 
            _exclude_hero_uid_list
        )

static func get_country_color(_country_code: String) -> Color:
    return WSCountryData.get_country_color(_country_code)

static func player_join_kingdom(_country_code: String) -> void :
    WSData.player_join_kingdom(_country_code)

static func handle_player_leave_country() -> void :
    WSData.handle_player_leave_country()

static func record_player_leave_country_counter(_country_code: String) -> void :
    GlobalCountryData.record_player_leave_country_counter(_country_code)

static func get_player_leave_country_counter(_country_code: String) -> float:
    return GlobalCountryData.get_player_leave_country_counter(_country_code)
