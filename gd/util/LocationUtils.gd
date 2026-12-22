extends Node
class_name LocationUtils



static func get_planform_node_path(_node_path: String):
    var _last_temp_index = _node_path.rfind("/")
    var _str = StringUtils.substringStart(_node_path, _last_temp_index) + "/planform" + StringUtils.substringEnd(_node_path, _last_temp_index)

    return _str


static func handle_refresh_goods_and_money(_city_data: Dictionary):
    var _need_refresh_goods_and_money: = false

    if WSData.system_counter - _city_data.goods_refresh_time >= LocationConfig.INCREMENTAL_REFRESH_GOODS_DAYS:
        _need_refresh_goods_and_money = true
    elif abs(_city_data.refresh_goods_current_excess_goods - _city_data.excess_goods) >= LocationConfig.REFRESH_GOODS_ALLOW_EXCESS_GOODS_CHANGE:

        _need_refresh_goods_and_money = true

    if _need_refresh_goods_and_money:
        _refresh_goods_and_money(_city_data)


static func handle_refresh_recruit(_city_data: Dictionary):













    var _nop_dic = get_replenish_soldier_nop_dic(_city_data.location_code)

    _recruit_list_change(_city_data.location_code, _nop_dic)















static func generate_new_recruit_array(_location_code: String, _count: int) -> Array:
    var _location_data: Dictionary = WSLocationData.get_city_data(_location_code)
    var _recruit_config = _get_recruit_config(_location_data)

    var _random_config: = {}
    if _recruit_config.has("common"):
        for _key in _recruit_config.common.keys():
            _random_config[_key] = _recruit_config.common.get(_key)

    if _recruit_config.has("addition"):
        var _mult: float = get_recruit_plus_score(_location_data) * LocationConfig.RECRUIT_SCORE_REL_HIGH_LEVEL_SOLDIER_FACTOR
        for _key in _recruit_config.addition.keys():
            _random_config[_key] = int(_recruit_config.addition.get(_key) * _mult)

    var _result: = []
    for _index in range(_count):
        var _soldier_uid = CommonUtils.random_item_weight(_random_config)
        if _soldier_uid != null:
            _result.append(_soldier_uid)

    return _result


static func get_replenish_soldier_nop_dic(_location_code: String) -> Dictionary:
    var _city_data = WSLocationData.get_city_data(_location_code)

    var _expect_nop = _get_recruit_expect_nop(_city_data)
    var _dif_nop = (
            WSData.system_counter - TeamUtils.get_refresh_time_recruit(TeamUtils.get_player_team_json(), _location_code)
        )\
* _expect_nop / LocationConfig.COMPLETE_REFRESH_RECRUIT_DAYS
    _dif_nop = min(_dif_nop, _expect_nop)

    return {

        "dif_nop": _dif_nop, 
        "expect_nop": _expect_nop, 
    }

static func get_real_production_capacity(_city_data: Dictionary, _production_capacity: int) -> int:


    return _production_capacity * _city_data.population_total * _city_data.happiness_level / (800 * 500)


static func generate_goods(_location_code: String, _resource_value: int) -> Array:
    var _location_data = WSLocationData.get_city_data(_location_code)
    var _temp_location_data = {

        "specialty_grocery_positive": _location_data.specialty_grocery_positive, 
        "goods_grocery": [], 
        "goods_refresh_time": -100, 
        "excess_goods": _resource_value, 
        "population_total": _location_data.population_total, 
        "happiness_level": _location_data.happiness_level, 
    }
    _refresh_goods(
        _temp_location_data, "specialty_grocery_positive", 
        "goods_grocery", _temp_location_data.excess_goods
    )

    return _temp_location_data.goods_grocery


static func find_replenish_location(_team_json: Dictionary, _position: Vector2):
    var _result_code = ""
    var _max_weight = -100
    for _location_code in WSLocationData.city_data.keys():
        var _weight = _get_replenish_location_weight(_team_json, _position, _location_code)
        if _weight > -100 and _weight > _max_weight:
            _result_code = _location_code
            _max_weight = _weight

    return _result_code

static func subtract_resource(_location_code: String, _resource: Dictionary) -> void :
    var _sub_node = GlobalLocationData.get_location_node(_location_code)
    if _sub_node:
        _sub_node.subtract_resource(_resource)


static func get_belong_country(_location_code: String) -> String:


    return WSLocationData.get_belong_country(_location_code)

static func get_belong_country_by_city_data(_city_data: Dictionary) -> String:
    return WSLocationData.get_belong_country_by_city_data(_city_data)


static func _refresh_goods_and_money(_city_data: Dictionary):
    var _seed_key = CommonConstants.SEED_KEY_ENUM.REFRESH_GOODS + _city_data.location_code
    seed(WSData.get_custom_seed(_seed_key))



    _refresh_goods(_city_data, "specialty_grocery_positive", "goods_grocery", _city_data.excess_goods * 1.5, false)

    if _city_data.type == LocationConstants.LOCATION_TYPE_ENUM.CITY:
        var _expect_num = 20
        var _stock_value = _city_data.population_total / 100
        _refresh_goods(_city_data, "specialty_smithy", "goods_smithy", _stock_value, true, _expect_num)
        _refresh_goods(_city_data, "specialty_armour", "goods_armour", _stock_value, true, _expect_num)
        _refresh_goods(_city_data, "specialty_horse", "goods_horse", _stock_value * 1.5, true, _expect_num)


    _refresh_money(_city_data)

    _city_data.goods_refresh_time = WSData.system_counter
    _city_data.refresh_goods_current_excess_goods = _city_data.excess_goods

    WSData.change_custom_seed(_seed_key)


static func _refresh_goods(
    _city_data: Dictionary, _specialty_field: String, 
    _goods_field: String, 

    _stock_value: int, 

    _need_price_sort: = false, 

    _expect_categories_num: = -1
) -> void :

    var _expect_goods_list: = _get_location_expect_goods_list(_city_data[_specialty_field], _stock_value, _expect_categories_num)
    # 经营支柱 v3.1 Phase 2: 后台市场激活时，按真实供需压力调节核心民生品期望货架，抑制 10 天均值回归套利
    if _goods_field == "goods_grocery" and _city_data.has("location_code"):
        EconomyMarketBgUtils.adjust_expected_grocery_shelf(str(_city_data.location_code), _expect_goods_list)

    var _real_goods_list: = _get_location_real_goods_list(
        _city_data[_goods_field], _expect_goods_list, 
        WSData.system_counter - _city_data.goods_refresh_time
    )


    if _need_price_sort and ArrayUtils.is_not_empty(_real_goods_list):
        _real_goods_list.sort_custom(SortUtils.sort_by_price_desc)

    _city_data[_goods_field] = _real_goods_list

static func _get_recruit_config(_city_data: Dictionary):
    if _city_data.has("recruit_config"):
        return _city_data.recruit_config

    match _city_data.ethnicity:
        WSCountryData.ETHNICITY_ENUM.ROAO:
            return WSLocationData.DEFAULT_ROAO_RECRUIT_CONFIG
        WSCountryData.ETHNICITY_ENUM.SAINA:
            return WSLocationData.DEFAULT_SAINA_RECRUIT_CONFIG
        WSCountryData.ETHNICITY_ENUM.MARKA:
            return WSLocationData.DEFAULT_MARKA_RECRUIT_CONFIG
        WSCountryData.ETHNICITY_ENUM.SHALUK:
            return WSLocationData.DEFAULT_SHALUK_RECRUIT_CONFIG

    return {}











static func _get_recruit_expect_nop(_city_data: Dictionary) -> int:
    var _population_working_age = _city_data.population_working_age
    var _threshold_value = 500

    if _population_working_age > _threshold_value:
        _population_working_age = int(_threshold_value + (_population_working_age - _threshold_value) / 3)

    return max(
        int(
            _population_working_age\
* (1 + get_recruit_plus_score(_city_data) * 0.002)\
* LocationConfig.RECRUIT_NOP_POPULATION_WORKING_AGE_FACTOR
        ), 
        0
    )


static func get_recruit_plus_score(_city_data: Dictionary) -> int:
    return get_recruit_plus_score_info(_city_data, false).score

static func get_recruit_plus_score_description(_city_data: Dictionary) -> String:
    return get_recruit_plus_score_info(_city_data, true).description







static func get_recruit_plus_score_info(_city_data: Dictionary, _need_description: bool) -> Dictionary:

    var _diplomatic_stance_factor: = 0
    var _player_belong_country: String = SoldierUtils.get_player_belong_country()
    if _player_belong_country == WSCountryData.COUNTRY_NAME_ENUM.NONE:
        pass
    else:
        match CountryUtils.get_team_rel_type_enum_by_belong_country(
            _player_belong_country, get_belong_country_by_city_data(_city_data)
        ):
            MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE:
                _diplomatic_stance_factor = -1
            MWTeamConstants.TEAM_REL_TYPE_ENUM.NEUTRAL:
                _diplomatic_stance_factor = 0
            MWTeamConstants.TEAM_REL_TYPE_ENUM.ALLIED:
                _diplomatic_stance_factor = 1


    var _location_owner_hero_uid = get_location_owner_uid(_city_data)
    var _owner_hero_relation_value_int: = SoldierUtils.get_player_relation_value_int(_location_owner_hero_uid)


    var _location_relation_value_int: = get_player_relation_value_int(_city_data.location_code)

    var _player_reputation_int: = SoldierUtils.get_player_reputation_value_int()

    var _factor_01: = 150
    var _factor_02: = 50
    var _factor_03: = 1.5
    var _factor_04: = 2
    var _factor_05: = 3

    var _score: = int(
        _diplomatic_stance_factor * _factor_01\
+ (_owner_hero_relation_value_int - _factor_02) * _factor_03\
+ _location_relation_value_int * _factor_04\
+ sqrt(_player_reputation_int) * _factor_05
    )

    # MOD: 玩家自己领地的村庄招兵加成大幅提升（免费+更多可招士兵）
    var _city_belong_country = get_belong_country_by_city_data(_city_data)
    if _city_belong_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
        _score += 500

    var _description: String = ""
    if _need_description:
        _description = ". [加成指数] 对 [可招募士兵的数量/质量] 有一定的加成, 分数越高, 加成效果越明显, 负数则代表减益.\n"\
+ ". 加成分数的计算公式为:\n"\
+ "(是否是同盟/中立/敌对国家的领地(1/0/-1) * " + str(_factor_01) + ") "\
+ "+ ((玩家与地点统治者的关系值 - " + str(_factor_02) + ") * " + str(_factor_03) + ") "\
+ "+ (玩家与地点的关系值 * " + str(_factor_04) + ") + (sqrt(玩家声望) * " + str(_factor_05) + ")\n"\
+ ". 代入具体数值的公式: " + str(_diplomatic_stance_factor) + " * " + str(_factor_01)\
+ " + (" + str(_owner_hero_relation_value_int) + " - " + str(_factor_02) + ") * "\
+ str(_factor_03) + " + " + str(_location_relation_value_int) + " * " + str(_factor_04)\
+ " + sqrt(" + str(_player_reputation_int) + ") * " + str(_factor_05) + " = " + str(_score) + "\n"\
+ ". 如果是玩家的领地, 则[玩家与地点统治者的关系值] = 100.\n"\
+ ". 关于为什么要\"玩家与地点统治者的关系值 - " + str(_factor_02) + "\": 因为在他人领地征兵，会被视为挑衅行为从而不被允许."

    return {
        "score": _score, 
        "description": _description, 
    }


static func _recruit_list_change(_location_code: String, _nop_dic: Dictionary) -> void :
    var _expect_nop: int = _nop_dic.expect_nop
    var _dif_nop: int = _nop_dic.dif_nop
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    var _existing_nop: int = _city_data.recruit.size()
    var _remove_nop: = 0
    var _plus_nop: = _dif_nop
    if _expect_nop - _existing_nop >= _dif_nop:
        _remove_nop = 0
    else:
        _remove_nop = _existing_nop - _expect_nop + _dif_nop

    if _remove_nop > 0 or _plus_nop > 0:
        ArrayUtils.remove_random(_city_data.recruit, _plus_nop)
        var _new_recruit_array: Array = generate_new_recruit_array(_location_code, _plus_nop)
        WSLocationData.recruit_add(_city_data.location_code, _new_recruit_array)

        TeamUtils.update_refresh_time_recruit(_location_code)



static func _get_location_expect_goods_list(
    _goods_config: Dictionary, _stock_value: int, 

    _expect_categories_num: = -1
) -> Array:
    var _result: = []
    var _key_list = []
    if _expect_categories_num > 0:
        _key_list = ArrayUtils.random_ele_list(_goods_config.keys(), _expect_categories_num)
    else:
        _key_list = _goods_config.keys()


    for _key: String in _key_list:
        var _count = _goods_config.get(_key) * _stock_value * 1.0 / 13000
        if _count < 1.0:
            if CommonUtils.prob_true(_count):
                _count = 1.0
            else:
                _count = 0.0

        if _count >= 1.0:
            _result.append({
                "item": {
                    "uid": _key, 
                }, 
                "count": int(_count), 
            })

    return _result

static func _get_location_real_goods_list(
    _current_goods_list: Array, _expect_goods_list: Array, 
    _days: float
) -> Array:
    var _refresh_all_days: = LocationConfig.COMPLETE_REFRESH_GOODS_DAYS
    if _days >= _refresh_all_days:
        return _expect_goods_list


    var _current_goods_dic: = {}
    for _current_good_json: Dictionary in _current_goods_list:
        if _current_goods_dic.has(_current_good_json.item.uid):
            _current_goods_dic[_current_good_json.item.uid] += _current_good_json.count
        else:
            _current_goods_dic[_current_good_json.item.uid] = _current_good_json.count

    var _result = []
    for _good_json: Dictionary in _expect_goods_list:
        var _uid: String = _good_json.item.uid

        var _real_count = 0
        var _current_count = 0
        if _current_goods_dic.has(_uid):
            _current_count = _current_goods_dic.get(_uid)

        if _current_count >= _good_json.count:

            _real_count = _good_json.count
        else:

            var _change_count = _get_good_change_count(_good_json.count, _days, _refresh_all_days)

            _real_count = min(_current_count + _change_count, _good_json.count)

        if _real_count > 0:
            _result.append({
                "item": {
                    "uid": _uid, 
                }, 
                "count": _real_count, 
            })


        _current_goods_dic.erase(_uid)


    for _key in _current_goods_dic.keys():
        var _change_count: = _get_good_change_count(_current_goods_dic.get(_key), _days, _refresh_all_days)
        var _real_count = _current_goods_dic.get(_key) - _change_count
        if _real_count > 0:
            _result.append({
                "item": {
                    "uid": _key, 
                }, 
                "count": _real_count, 
            })

    return _result

static func _get_good_change_count(_expect_count: int, _day: float, _refresh_all_days: float) -> int:
    if _day >= _refresh_all_days:
        return _expect_count

    var _result_count: float = _expect_count * _day / _refresh_all_days

    if _result_count > 1.0:
        return int(_result_count)
    else:
        if CommonUtils.prob_true(_result_count):
            return 1
        else:
            return 0











































static func _refresh_money(_city_data):

    var _target_money_origin: = 0
    if _city_data.type == LocationConstants.LOCATION_TYPE_ENUM.CITY:
        _target_money_origin = _city_data.consumption_goods * LocationConfig.CONSUMPTION_GOODS_SHOP_MONEY_RATIO

    for _money_field in LocationConstants.SHOP_MONEY_FIELD_LIST:
        var _random_ratio: float = CommonUtils.random_num2(
            LocationConfig.SHOP_MONEY_MAX_RANDOM_FACTOR[0], 
            LocationConfig.SHOP_MONEY_MAX_RANDOM_FACTOR[1]
        ) / 1000.0
        var _money_max: = int(_target_money_origin * _random_ratio)
        var _allow_plus_money: = int(_money_max * (WSData.system_counter - _city_data.goods_refresh_time) / LocationConfig.COMPLETE_REFRESH_GOODS_DAYS)
        if _money_max < _city_data[_money_field]:
            _city_data[_money_field] = _money_max
        else:
            if abs(_money_max - _city_data[_money_field]) <= _allow_plus_money:
                _city_data[_money_field] = _money_max
            else:
                _city_data[_money_field] += (1 if _money_max > _city_data[_money_field] else -1) * _allow_plus_money

static func _get_random_goods_num_max(_real_production_capacity: int, _excess_goods: int) -> int:
    var _min_ratio: = LocationConfig.LOCATION_GOODS_OUTPUT_RATIO_CONFIG[0]
    var _max_ratio: = LocationConfig.LOCATION_GOODS_OUTPUT_RATIO_CONFIG[1]

    var _max = _real_production_capacity * _excess_goods / LocationConfig.PRODUCTION_CAPACITY_GOODS_NUM_RATIO
    var _min = int(_max * _min_ratio)
    _max = int(_max * _max_ratio)
    if _max == 0 and _real_production_capacity > 0:
        var _count_one_prob: float = _real_production_capacity / 100.0
        if CommonUtils.prob_true(_count_one_prob):
            _min = 1
            _max = 1
            if CommonUtils.prob_true(_count_one_prob / 4):
                _max += 1

    return CommonUtils.random_num2(_min, _max)


static func _get_replenish_location_weight(
    _team_json: Dictionary, _position: Vector2, _location_code: String
) -> int:
    var _city_data = WSLocationData.get_city_data(_location_code)

    if _city_data.belong_country != _team_json.belong_country:
        return -100

    var _weight: = 0.0


    var _refresh_time = TeamUtils.get_refresh_time_recruit(_team_json, _location_code)
    var _interval_time = min(WSData.system_counter - _refresh_time, LocationConfig.COMPLETE_REFRESH_RECRUIT_DAYS)
    if _interval_time <= 3.0:
        return -100


    var _loc_node_536 = GlobalLocationData.get_location_node(_location_code)
    if not _loc_node_536:
        return 999999.0
    var _distance = CommonUtils.get_distance(_position, _loc_node_536.get_near_entrance_position(_position))
    _weight -= _distance / 80


    _weight += _city_data.population_working_age / 400

    return int(_weight * _interval_time)

static func _get_random_goods_num_plus(_random_num_max: int, _time_num: float, _max_time_num: float) -> int:
    return int(_random_num_max * _time_num / _max_time_num)

static func get_goods_count(goods_json_list: Array, _uid) -> int:
    for _goods_json in goods_json_list:
        if _goods_json.item.uid == _uid:
            return _goods_json.count

    return 0


# R3-FIX3: 这个据点的杂货铺货架上有没有这种货。
# 货架上没有的货，EconomyPriceUtils.get_location_base_ratio() 会兜底返回 1.0（原价），
# 那不是真行情。情报推荐、村民推荐、城头价牌都得先过这一关，
# 否则「没有数据」会被当成「能卖原价」而排到候选第一。
static func has_goods_on_grocery_shelf(_location_code: String, _goods_uid: String) -> bool:
    if StringUtils.is_empty(_location_code) or StringUtils.is_empty(_goods_uid):
        return false
    var _shelf = WSLocationData.get_city_data(_location_code).get("goods_grocery", [])
    if not (_shelf is Array):
        return false
    for _goods_json in _shelf:
        if not (_goods_json is Dictionary):
            continue
        var _item = _goods_json.get("item", {})
        if not (_item is Dictionary):
            continue
        if str(_item.get("uid", "")) == _goods_uid:
            return true
    return false


# R3-FIX1: 据点名解析得出来（不是空、不是「未知地点」）的据点才进推荐。
static func has_resolved_location_name(_location_code: String) -> bool:
    var _name: String = WSLocationData.get_location_name(_location_code)
    if StringUtils.is_empty(_name):
        return false
    return _name != WSLocationData.UNKNOWN_LOCATION_NAME


# R3-FIX3b: 这个据点对这种货有没有「真价格」。
# EconomyPriceUtils.get_location_base_ratio() 只在「既不在特产表、货架也没有」时才返回默认的 1.0，
# 那个 1.0 不是行情。所以「有真价格」= 货架上有，或者在特产表里（正数 = 产得多便宜，
# 负数 = 缺货贵）。卖得贵的城基本都是「紧俏」（负数），它们本来就不上货架，
# 只看货架会把「哪里卖得贵」整个堵死。
static func has_real_grocery_price(_location_code: String, _goods_uid: String) -> bool:
    if StringUtils.is_empty(_location_code) or StringUtils.is_empty(_goods_uid):
        return false
    if has_goods_on_grocery_shelf(_location_code, _goods_uid):
        return true
    var _specialty = WSLocationData.get_city_data(_location_code).get("specialty_grocery", {})
    if not (_specialty is Dictionary):
        return false
    return _specialty.has(_goods_uid)


static func location_data_repair(_city_data: Dictionary) -> void :
    if _city_data.population_total > _city_data.location_size_max:
        _city_data.population_total = _city_data.location_size_max
    if _city_data.population_working_age > _city_data.location_size_max:
        _city_data.population_working_age = _city_data.location_size_max
    if _city_data.consumption_goods > _city_data.location_size_max:
        _city_data.consumption_goods = _city_data.location_size_max
    if _city_data.excess_goods > _city_data.location_size_max:
        _city_data.excess_goods = _city_data.location_size_max




    var _min_value: = 100



    if _city_data.population_total < _min_value:
        _city_data.population_total = _min_value
    if _city_data.population_working_age < _min_value:
        _city_data.population_working_age = _min_value
    if _city_data.consumption_goods < _min_value:
        _city_data.consumption_goods = _min_value






static func get_build_button_type_list(_location_code: String) -> Array:
    var _result: = {}
    var _is_belongs_to_player: = check_belongs_to_player(_location_code)
    if not _is_belongs_to_player:
        return _result.keys()

    # MOD: 玩家占领的村庄自动添加"村庄厅堂"卡片
    var _loc_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if _loc_data.type == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
        var _belong_country = WSLocationData.get_belong_country(_location_code)
        if _belong_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
            _result[LocationConstants.CITY_LOCATION_TYPE_ENUM.MOD_VILLAGE_HALL] = 1
            _result[LocationConstants.CITY_LOCATION_TYPE_ENUM.MOD_ARMORY] = 1

    var _finish_build_info_list: Array = WSLocationData.get_finish_build_info_list(_location_code)
    for _finish_build_info: Dictionary in _finish_build_info_list:
        match _finish_build_info.build_code:
            LocationBuildConstants.BUILD_CODE_ENUM.BARRACKS:
                _result[LocationConstants.CITY_LOCATION_TYPE_ENUM.BARRACKS] = 1
            LocationBuildConstants.BUILD_CODE_ENUM.BARRACKS_SMALL:
                _result[LocationConstants.CITY_LOCATION_TYPE_ENUM.BARRACKS] = 1
            LocationBuildConstants.BUILD_CODE_ENUM.WAREHOUSE:
                _result[LocationConstants.CITY_LOCATION_TYPE_ENUM.WAREHOUSE] = 1
            LocationBuildConstants.BUILD_CODE_ENUM.WAREHOUSE_SMALL:
                _result[LocationConstants.CITY_LOCATION_TYPE_ENUM.WAREHOUSE] = 1
            # MOD: 监狱建完后显示"监狱"地点按钮
            LocationBuildConstants.BUILD_CODE_ENUM.PRISON, \
LocationBuildConstants.BUILD_CODE_ENUM.PRISON_SMALL:
                _result[LocationConstants.CITY_LOCATION_TYPE_ENUM.PRISON] = 1
            # MOD: 铸钱厂建完后显示"铸钱厂"地点按钮
            LocationBuildConstants.BUILD_CODE_ENUM.MINT, \
LocationBuildConstants.BUILD_CODE_ENUM.MINT_SMALL:
                _result[LocationConstants.CITY_LOCATION_TYPE_ENUM.MINT] = 1

    return _result.keys()

static func check_belongs_to_player(_location_code: String) -> bool:
    var _location_data: Dictionary = WSLocationData.get_city_data(_location_code)

    if _location_data.type == LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION:
        return true

    if _location_data.owner_uid == SoldierUtils.get_player_hero_uid():
        return true

    return false


static func get_travel_counter_to_target(_start_position: Vector2, _target_location_code: String) -> float:

    return SoldierUtils.get_travel_counter_to_target(
        _start_position, 
        GlobalLocationData.get_location_point(_target_location_code)
    )

static func filter_location_code_city_and_castle(_location_code_list: Array) -> Array:
    return filter_location_code_by_type_list(
        _location_code_list, 
        [
            LocationConstants.LOCATION_TYPE_ENUM.CASTLE, 
            LocationConstants.LOCATION_TYPE_ENUM.CITY, 
        ]
    )

static func filter_location_code_by_type_list(
    _location_code_list: Array, 
    _location_type_list: Array
) -> Array:
    var _result: Array = []
    for _location_code: String in _location_code_list:
        var _location_data: Dictionary = WSLocationData.get_location_data(_location_code)
        if _location_type_list.has(_location_data.type):
            _result.append(_location_code)

    return _result

static func get_location_type(_location_code: String) -> String:
    return WSLocationData.get_location_type(_location_code)

static func get_location_name_by_location_code(_location_code: String) -> String:
    return WSLocationData.get_location_name(_location_code)

static func get_barracks_team_info(_location_code: String) -> Array:
    var _location_data: Dictionary = get_location_data(_location_code)
    return CommonUtils.get_value(_location_data, "barracks_team_info", [])

static func get_location_data(_location_code: String) -> Dictionary:
    return WSLocationData.get_location_data(_location_code)

static func get_location_code_list_by_type(_location_type: String) -> Array:
    var _result: Array = []
    for _location_data: Dictionary in WSLocationData.city_data.values():
        if _location_data.type == _location_type:
            _result.append(_location_data.location_code)

    return _result


static func reset_pending_income(_location_code: String) -> int:
    var _location_data: Dictionary = get_location_data(_location_code)
    var _pending_income: int = CommonUtils.get_value(_location_data, "pending_income", 0)

    _location_data.pending_income = 0
    _location_data.settlement_income_pre = 0

    # 经营支柱 M9: 上期幸福度也清掉，新拿到的领地不显示旧箭头
    _location_data.erase("settlement_happiness_pre")

    return _pending_income


static func handle_pending_income(_location_code: String) -> void :
    var _location_data: Dictionary = get_location_data(_location_code)
    var _pending_income_daily: int = get_pending_income_daily(_location_data)
    if not _location_data.has("pending_income"):
        _location_data.pending_income = 0

    _location_data.pending_income += _pending_income_daily


static func get_pending_income_daily(_location_data: Dictionary) -> int:

    # 经营支柱 M9: 人口 × 基础值 × 税率系数 × 幸福系数（公式在 EconomyTaxUtils，参数在 EconomyConfig）
    # 旧的「玩家势力 ×2」已去掉
    return EconomyTaxUtils.get_income_daily(_location_data)


static func reset_pending_income_and_save_pre(_location_code: String) -> int:
    var _location_data: Dictionary = get_location_data(_location_code)

    if not _location_data.has("pending_income"):
        _location_data.pending_income = 0

    _location_data.settlement_income_pre = _location_data.pending_income

    # 经营支柱 M9: 记下结算时的幸福度，界面用它显示涨跌箭头
    _location_data.settlement_happiness_pre = EconomyTaxUtils.get_happiness_level(_location_data)
    _location_data.pending_income = 0
    return _location_data.settlement_income_pre


static func refresh_banner_config(_location_code_list: Array) -> void :
    if ArrayUtils.is_empty(_location_code_list):
        return

    for _location_code: String in _location_code_list:
        var _location_node: MWLocationBase = get_location_node(_location_code)
        if _location_node:
            _location_node.refresh_banner()

static func get_location_node(_location_code: String) -> MWLocationBase:
    return GlobalLocationData.get_location_node(_location_code)

static func update_owner_uid(_location_code: String, _owner_hero_uid: String) -> void :
    var _location_data: Dictionary = get_location_data(_location_code)
    _location_data.owner_uid = _owner_hero_uid

# MOD: 更新地点的归属国家
static func update_belong_country(_location_code: String, _belong_country: String) -> void :
    var _location_data: Dictionary = get_location_data(_location_code)
    _location_data.belong_country = _belong_country

# MOD: 刷新地点的国家显示（旗帜颜色+区域底色）
static func refresh_country_display(_location_code: String) -> void :
    var _location_node: MWLocationBase = get_location_node(_location_code)
    if _location_node == null or not is_instance_valid(_location_node):
        return
    _location_node.refresh_country_display()

static func get_location_owner_or_king_uid(_location_code: String) -> String:
    var _location_data: Dictionary = get_location_data(_location_code)
    var _owner_uid: String = get_location_owner_uid(_location_data)
    if StringUtils.is_not_empty(_owner_uid):
        return _owner_uid


    return CountryUtils.get_king_uid_by_country_code(_location_data.belong_country)

static func get_location_owner_uid(_location_data: Dictionary) -> String:
    return CommonUtils.get_value(_location_data, "owner_uid", "")


static func handle_location_and_owner_relation_change(
    _location_code: String, 

    _location_relation_value_plus: int, 

    _owner_relation_value_plus: int, 

    _owner_relation_value_interval: Array = [-100, 100], 
) -> String:

    plus_player_relation_value(_location_code, _location_relation_value_plus)

    var _owner_or_king_hero_uid: String = get_location_owner_or_king_uid(_location_code)


    SoldierUtils.plus_player_relation_value(
        _owner_or_king_hero_uid, _owner_relation_value_plus, 
        false, 
        _owner_relation_value_interval
    )

    return _owner_or_king_hero_uid


static func plus_player_relation_value(_location_code: String, _location_relation_value_plus: float) -> void :
    if _location_relation_value_plus == 0.0:
        return

    if _location_relation_value_plus > 15.0:
        _location_relation_value_plus = 15.0

    var _location_data: Dictionary = get_location_data(_location_code)
    var _pre_player_relation_value: float = _location_data.player_relation_value

    var _real_location_relation_value_plus: float = ComputeUtils.compute_real_location_relation_value_plus(
        _location_data.player_relation_value, _location_relation_value_plus
    )

    _location_data.player_relation_value += _real_location_relation_value_plus
    _location_data.player_relation_value = SoldierUtils.clamp_relation_value(_location_data.player_relation_value)


    var _relation_value_change_int: int = int(_location_data.player_relation_value) - int(_pre_player_relation_value)
    if _relation_value_change_int != 0:
        GlobalMessageInterface.add_location_relation_value_change_message(
            _location_data.name, 
            int(_pre_player_relation_value), 
            int(_location_data.player_relation_value)
        )

static func get_player_relation_value_int(_location_code: String) -> int:
    var _location_data: Dictionary = get_location_data(_location_code)
    return int(_location_data.player_relation_value)


static func get_lord_revive_location_code(_hero_uid: String, _origin_position: Vector2) -> String:
    var _revive_location_code: = ""

    var _owned_location_code_list: Array = SoldierUtils.get_owned_location_code_list(_hero_uid)
    var _owned_city_castle_location_code_list: = LocationUtils.filter_location_code_city_and_castle(_owned_location_code_list)
    if ArrayUtils.is_not_empty(_owned_city_castle_location_code_list):

        _revive_location_code = GlobalLocationData.get_nearest_location_code_by_location_code_list(
            _origin_position, 
            _owned_city_castle_location_code_list
        )
    else:

        var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
        _revive_location_code = GlobalLocationData.get_nearest_location_code(
            _origin_position, _hero_json.belong_country, 
            [LocationConstants.LOCATION_TYPE_ENUM.CITY, LocationConstants.LOCATION_TYPE_ENUM.CASTLE]
        )

    return _revive_location_code
