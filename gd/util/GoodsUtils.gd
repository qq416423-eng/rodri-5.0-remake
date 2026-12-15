# 正在坠机的修改

class_name GoodsUtils

static func get_content(_goods_json):
    var _str_dic_list: Array = []
    var _str_dic_special_list: Array = []

    # MOD: 排除不应在装备详情中显示的内部字段
    # mod_iai_only_small: 仅小居合武器(太刀飞鹰)的显示标记字段 — 本身不显示, 只用于下方居合文案差异化
    var _mod_exclude_fields = ["vanish_on_death", "t_path", "cover_path", "location_refresh_config", "color", "mod_attack_animation", "iai_cut_dash_small_ratio", "mod_iai_only_small"]

    for _key in _goods_json.keys():

        if GoodsConstants.EQUIPMENT_DETAIL_EXCLUDE_FIELD_LIST.has(_key):
            continue

        # MOD: 跳过内部字段
        if _mod_exclude_fields.has(_key):
            continue

        var _pass_flag = true
        for _suffix in GoodsConstants.EQUIPMENT_DETAIL_EXCLUDE_FIELD_SUFFIX_LIST:
            if _key.ends_with(_suffix):
                _pass_flag = false
                break

        if not _pass_flag:
            continue


        var _config_json = _get_detail_dictionary(_key)

        # MOD: 仅小居合武器(太刀飞鹰) — 居合属性行按"无大居合"差异化显示
        # 机制上 BSSoldier 已按uid强制其每刀小居合(无大居合冷却爆发); 这里让卡面与机制一致, 与散华卡面区分
        if _goods_json.has("mod_iai_only_small"):
            if _key == "iai_cut":
                _config_json = {
                    "name": "居合斩: 每刀皆为小居合, 人随刀走快斩一线——快而短, 一击即收; 无大居合",
                    "unit": "",
                    "c_type": GoodsConstants.COMPUTE_TYPE_ENUM.NONE,
                    "s_priority": 830,
                }
            elif _key == "iai_cut_dash":
                # 该字段为小居合突进的基数(小居合距离 = iai_cut_dash × iai_cut_dash_small_ratio), 直接换算后显示
                var _hawk_small_dash: float = float(_goods_json.get("iai_cut_dash", 90)) * float(_goods_json.get("iai_cut_dash_small_ratio", 0.45))
                _config_json = {
                    "name": "小居合突进距离: " + str(int(_hawk_small_dash * 10) / 10.0),
                    "unit": "",
                    "c_type": GoodsConstants.COMPUTE_TYPE_ENUM.NONE,
                    "s_priority": 831,
                }

        var _prefix = ""
        if _config_json.has("prefix") and StringUtils.is_not_empty(_config_json.prefix):
            _prefix = _config_json.prefix

        if _config_json.has("positive_prefix") and _goods_json.get(_key) > 0:
            _prefix = _config_json.positive_prefix


        var _str = _config_json.name
        if _config_json.c_type == GoodsConstants.COMPUTE_TYPE_ENUM.NONE:
            pass
        else:
            _str += ": " + _prefix + _get_equipment_detail_value_by_ctype(_goods_json.get(_key), _config_json) + _config_json.unit


        var _plus = 0
        var _plus_key = str(_key) + GoodsConstants.ATTRIBUTE_PLUS_FIELD_SUFFIX
        if _goods_json.has(_plus_key):
            _plus = _goods_json[_plus_key]

        if _plus != 0:
            var _plus_str = _get_equipment_detail_value_by_ctype(_plus, _config_json) + _config_json.unit

            if _plus > 0:
                _plus_str = "+" + _plus_str

            _str += " (" + _plus_str + ")"

        var _is_special = is_special_attr(_key)



        var _json = {
            "text": _str, 
            "s_priority": _config_json.s_priority, 
        }

        match _is_special:
            true:
                _str_dic_special_list.append(_json)
            false:
                _str_dic_list.append(_json)

    var _content = ""
    var _special_content = ""


    _str_dic_list.sort_custom(SortUtils.sort_by_spriority)
    _str_dic_special_list.sort_custom(SortUtils.sort_by_spriority)

    var _remark = ""

    for _str_dic in _str_dic_list:
        _content += _str_dic.text + "\n"

    _content = _content.substr(0, _content.length() - 1)

    for _str_dic in _str_dic_special_list:
        if _str_dic.text.begins_with("remark: "):
            _remark = _str_dic.text.replace("remark: ", "")
            continue

        _special_content += ". " + _str_dic.text + "\n"

    return {
        "content": _content, 
        "special_content": _special_content, 
        "remark": _remark
    }

static func get_content_old(_goods_json):
    var _str_dic_list: Array = []
    var _str_dic_special_list: Array = []

    # MOD: 排除不应在装备详情中显示的内部字段
    var _mod_exclude_fields = ["vanish_on_death", "t_path", "cover_path", "location_refresh_config", "color"]

    for _key in _goods_json.keys():

        if GoodsConstants.EQUIPMENT_DETAIL_EXCLUDE_FIELD_LIST.has(_key):
            continue

        # MOD: 跳过内部字段
        if _mod_exclude_fields.has(_key):
            continue

        var _pass_flag = true
        for _suffix in GoodsConstants.EQUIPMENT_DETAIL_EXCLUDE_FIELD_SUFFIX_LIST:
            if _key.ends_with(_suffix):
                _pass_flag = false
                break

        if not _pass_flag:
            continue


        var _config_json = _get_detail_dictionary(_key)


        var _prefix = ""
        if _config_json.has("prefix") and StringUtils.is_not_empty(_config_json.prefix):
            _prefix = _config_json.prefix


        var _str = _config_json.name
        if _config_json.c_type == GoodsConstants.COMPUTE_TYPE_ENUM.NONE:
            pass
        else:
            _str += ": " + _prefix + _get_equipment_detail_value_by_ctype(_goods_json.get(_key), _config_json) + _config_json.unit


        var _plus = 0
        var _plus_key = str(_key) + GoodsConstants.ATTRIBUTE_PLUS_FIELD_SUFFIX
        if _goods_json.has(_plus_key):
            _plus = _goods_json[_plus_key]

        if _plus != 0:
            var _plus_str = _get_equipment_detail_value_by_ctype(_plus, _config_json) + _config_json.unit

            if _plus > 0:
                _plus_str = "+" + _plus_str

            _str += " (" + _plus_str + ")"

        var _is_special = is_special_attr(_key)



        var _json = {
            "text": _str, 
            "s_priority": _config_json.s_priority, 
        }

        match _is_special:
            true:
                _str_dic_special_list.append(_json)
            false:
                _str_dic_list.append(_json)

    var _content = ""
    var _special_content = ""


    _str_dic_list.sort_custom(SortUtils.sort_by_spriority)
    _str_dic_special_list.sort_custom(SortUtils.sort_by_spriority)

    for _str_dic in _str_dic_list:
        _content += _str_dic.text + "\n"

    _content = _content.substr(0, _content.length() - 1)

    for _str_dic in _str_dic_special_list:
        if _str_dic.text.begins_with("remark: "):
            var _word_num: = 17

            var _str = _str_dic.text.replace("remark: ", "")
            var _line_num = (_str.length() - 1) / _word_num
            _str = StringUtils.line_feed(_str, _word_num)
            _special_content += _str + "\n"
            _content += "\n"
            for _index in range(_line_num):
                _content += "\n"
        else:
            _special_content += _str_dic.text + "\n"
            var _br_count = _str_dic.text.count("\n")
            _content += "\n"
            for _index in range(_br_count):
                _content += "\n"

    _content += "\n"

    return {
        "content": _content, 
        "special_content": _special_content
    }


static func is_special_attr(_attr_name):
    if GoodsConstants.WEAPON_SPECIAL_ATTR_LIST.has(_attr_name):
        return true
    # MOD: 自定义字段作为特殊属性显示
    var _mod_special_attrs = ["mod_fear_set", "mod_fear_weapon", "post_stun_slow_ratio", "post_stun_slow_seconds"]
    return _mod_special_attrs.has(_attr_name)




static func get_json_by_simple_json(_simple_json: Dictionary, _ic_type = null):
    if _simple_json.is_empty() or not _simple_json.has("uid") or StringUtils.is_empty(_simple_json.uid):
        return {}

    var _part_json = get_json_by_uid(_simple_json.uid, _ic_type)
    var _result = CommonUtils.cover_json(_simple_json, _part_json)

    _part_json.quality = CommonUtils.get_value(
        _simple_json, "quality", WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
    )

    _handle_weapon_quality(_part_json)


    _result.item_json = _simple_json

    if _result.has("price") and _simple_json.has("price_ratio"):
        _result.price = int(_result.price * _simple_json.price_ratio)

    if _result.has("price") and _simple_json.has("commodity_price_ratio"):
        _result.price = int(_result.price * _simple_json.commodity_price_ratio)

    return _result





static func get_origin_json_by_uid(_uid: String) -> Dictionary:
    return GlobalBsPart.bs_part_dic.get(_uid)



static func get_trophy_ignore_prob(_nop: int) -> float:
    var _prob_range: Array = [0.0, 0.5]

    var section = [15, 100]
    if _nop <= section[0]:
        return _prob_range[0]

    if _nop >= section[1]:
        return _prob_range[1]

    return CommonUtils.get_section_value(_prob_range, section, _nop)

static func get_quality_color(_quality) -> Color:
    if _quality > WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.size() - 1:
        return WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.get(WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.size() - 1).color

    return WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.get(_quality).color

static func get_quality_button_color(_quality):
    if _quality > WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.size() - 1:
        return WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.get(WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.size() - 1).button_color

    return WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.get(_quality).button_color

static func goods_json_equals(_goods_json1, _goods_json2) -> bool:
    if not _goods_json1.has("quality"):
        _goods_json1.quality = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
    if not _goods_json1.has("origin"):
        _goods_json1.origin = GoodsConstants.GOODS_ORIGIN_ENUM.LEFT_GOODS

    if not _goods_json2.has("quality"):
        _goods_json2.quality = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
    if not _goods_json2.has("origin"):
        _goods_json2.origin = GoodsConstants.GOODS_ORIGIN_ENUM.LEFT_GOODS

    return _goods_json1.uid == _goods_json2.uid and _goods_json1.quality == _goods_json2.quality and _goods_json1.origin == _goods_json2.origin

static func find_goods_json_equals(_list, _compare_goods_json):
    for _goods_json in _list:
        if goods_json_equals(_goods_json.item, _compare_goods_json):
            return _goods_json

    return null

static func compute_price(_goods_json_list, _origin):











    var _result = 0
    var _new_goods_json_list = get_goods_json_list(_goods_json_list, _origin)
    for _item_json in _new_goods_json_list:
        var _goods_json = get_json_by_simple_json(_item_json.item, null)
        if is_commodity(_item_json.item.uid):
            _result += commodity_price_sum(_item_json, _origin)
        else:
            _result += (_goods_json.price * _item_json.count)

    return _result

static func is_has_change_goods(_goods_json_list: Array, _origin: int) -> bool:
    var _new_goods_json_list = get_goods_json_list(_goods_json_list, _origin)
    return ArrayUtils.is_not_empty(_new_goods_json_list)

static func is_null_json(_goods_json) -> bool:
    if _goods_json == null:
        return true

    return not _goods_json.has("uid") or StringUtils.is_empty(_goods_json.uid)

static func is_not_null_json(_goods_json: Dictionary) -> bool:
    return not is_null_json(_goods_json)

static func get_goods_json_list(_goods_json_list: Array, _origin: int):
    var _result = []
    for _item_json in _goods_json_list:
        if CommonUtils.get_value(_item_json.item, "origin", GoodsConstants.GOODS_ORIGIN_ENUM.LEFT_GOODS) == _origin:
            _result.append(_item_json)

    return _result


static func commodity_price_sum(_item_json: Dictionary, _origin: int) -> float:
    var _price = 0
    for _index in range(_item_json.count):
        var _item_json_temp = _item_json.item.duplicate(true)
        var _plus_count = 0
        if _origin == GoodsConstants.GOODS_ORIGIN_ENUM.LEFT_GOODS:
            _plus_count = _index - _item_json.count + 1
        else:

            _plus_count = _item_json.count - _index

        var _commodity_price_ratio = GlobalTempData.get_commodity_price_ratio(_item_json.item.uid, _plus_count)
        _item_json_temp.commodity_price_ratio = _commodity_price_ratio
        var _goods_json = get_json_by_simple_json(_item_json_temp, null)
        _price += _goods_json.price

    return _price







































static func organize_goods(_goods_json_list: Array) -> Array:
    var _result = []
    # 归并键 -> _result 里的下标
    var _index_by_key: Dictionary = {}


    FoodUtils.replace_food_detail_data(_goods_json_list)

    for _goods_json in _goods_json_list:

        if _goods_json.count <= 0:
            continue


        _goods_json.item.erase("origin")
        _goods_json.item.erase("price_ratio")
        _goods_json.item.erase("commodity_price_ratio")

        # F3：老写法是「每来一个栈，就把 _result 里已有的逐个比一遍」，
        # 背包里东西多、同款少时是平方级（大后期晚上/天亮卡顿的主要来源之一）。
        # 改成先算归并键、用字典记下这个键在 _result 里的下标，一次查表定位。
        # 判等字段与 goods_json_equals 完全一致：uid + quality + origin。
        var _key: String = _make_goods_merge_key(_goods_json.item)
        if _index_by_key.has(_key):
            var _existing_goods_json = _result[_index_by_key[_key]]
            # 老写法里这次比较会给两边都补默认字段，保持一样的副作用
            _fill_goods_merge_defaults(_existing_goods_json.item)
            _fill_goods_merge_defaults(_goods_json.item)
            _existing_goods_json.count += _goods_json.count
            # 验证2 修复: 老写法是 if _existing_goods_json.has("detail"): append_array(_goods_json.detail)。
            # 当「先出现的栈带 detail、后出现的同 uid+quality 栈不带」时，会去取不存在的键，
            # 报 Invalid access to property or key 'detail' 并让整个 organize_goods 返回空数组 ——
            # 天黑链(FoodUtils.gd:202-203)会把空数组直接 save_my_goods 写进存档，背包清空。
            # 修法：两边都带 detail 才合并（与老写法逐字相同）；否则不动，不再报错。
            if _existing_goods_json.has("detail") and _goods_json.has("detail"):
                _existing_goods_json.detail.append_array(_goods_json.detail)
        else:
            # 老写法里只有 _result 非空才会发生比较，比较才会补默认字段。
            # 那时每来一个新栈都会先跟 _result[0] 比一次，所以两边都会被补上；
            # _result 为空（第一个栈，或前面的栈全被 count <= 0 滤掉）就不补。
            if not _result.is_empty():
                _fill_goods_merge_defaults(_result[0].item)
                _fill_goods_merge_defaults(_goods_json.item)
            _index_by_key[_key] = _result.size()
            _result.append(_goods_json)

    return _result


# organize_goods 的归并键：与 goods_json_equals 的判等字段逐字对应（uid、quality、origin）。
# 缺 quality / origin 时按 goods_json_equals 的默认值算（COMMON / LEFT_GOODS），
# 但**不写回** item —— 写回是 goods_json_equals 的副作用，改由 _fill_goods_merge_defaults
# 在真正发生比较时补，保证和老写法逐字节一致。
# uid 在本项目里只会是字母数字下划线（已核 bs_part 全部 820 个 uid），用 "|" 分隔不会撞键。
static func _make_goods_merge_key(_item: Dictionary) -> String:
    var _quality = CommonUtils.get_value(
        _item, "quality", WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
    )
    var _origin = CommonUtils.get_value(
        _item, "origin", GoodsConstants.GOODS_ORIGIN_ENUM.LEFT_GOODS
    )

    return (
        str(_item.uid)
        + "|" + _goods_merge_key_part(_quality)
        + "|" + _goods_merge_key_part(_origin)
    )


# 补 goods_json_equals 会给缺字段栈补的那两个默认值（和它内部写法一致）
static func _fill_goods_merge_defaults(_item: Dictionary) -> void :
    if not _item.has("quality"):
        _item.quality = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
    if not _item.has("origin"):
        _item.origin = GoodsConstants.GOODS_ORIGIN_ENUM.LEFT_GOODS


# 把数值转成能直接当字典键的字符串：整数值的浮点（2.0）和整数（2）算同一个键，
# 和 goods_json_equals 里用 == 比较的口径一致，不会把本该合并的栈拆开
static func _goods_merge_key_part(_value) -> String:
    if typeof(_value) == TYPE_FLOAT:
        var _float_value: float = _value
        if absf(_float_value) < 1e15 and _float_value == floorf(_float_value):
            return str(int(_float_value))
        return str(_float_value)

    return str(_value)


static func get_weapon_icon(_uid):
    if StringUtils.is_empty(_uid):
        return null

    var _stype = WeaponTypeConstants.get_stype(_uid)
    if StringUtils.is_empty(_stype):
        return null

    return "res://resource/icon/weaponIcon/weapon_type_icon_" + _stype + ".png"

static func get_weapon_special_attr_dic(_weapon_json):
    var _special_attr_dic: = {}

    for _special_attr_field in GoodsConstants.WEAPON_SPECIAL_ATTR_LIST:
        if _weapon_json.has(_special_attr_field):
            _special_attr_dic[_special_attr_field] = _weapon_json[_special_attr_field]

    # MOD: 确保自定义特殊属性被包含（即使不在 GoodsConstants.WEAPON_SPECIAL_ATTR_LIST 中）
    var _mod_extra_attrs = ["ignore_def", "post_stun_slow_ratio", "post_stun_slow_seconds", "mod_fear_weapon", "iai_cut_dash_small_ratio"]
    for _attr in _mod_extra_attrs:
        if _weapon_json.has(_attr) and not _special_attr_dic.has(_attr):
            _special_attr_dic[_attr] = _weapon_json[_attr]

    return _special_attr_dic


static func random_trophy(
        _soldier_simple_json_list, _extra_ratio = 1.0, 

        _seed_factor: = ""
    ) -> Array:

    var _ratio: = 0.0
    var _good_list = []
    var _field_list = WeaponTypeConstants.EQUIPMENT_FIELD_ENUM.values()


    var _ignore_prob: float = get_trophy_ignore_prob(_soldier_simple_json_list.size())


    var _seed_record = {}

    for _simple_json in _soldier_simple_json_list:

        if not SoldierUtils.is_hero2(_simple_json) and CommonUtils.prob_true(_ignore_prob):
            continue

        var _soldier_json = SoldierUtils.get_json2(_simple_json)


        if SoldierUtils.is_hero2(_simple_json) or _soldier_json.star >= 4:
            if StringUtils.is_not_empty(_seed_factor):
                if not _seed_record.has(_simple_json.uid):
                    _seed_record[_simple_json.uid] = 0

                seed(hash(_seed_factor + _simple_json.uid + "_" + str(_seed_record[_simple_json.uid])))
                _seed_record[_simple_json.uid] += 1

        if SoldierUtils.is_hero2(_simple_json):
            _ratio = MWConfig.HERO_TROPHY_ROB_RATIO_FROM_BODY * _extra_ratio
        elif _soldier_json.star >= 4:
            _ratio = MWConfig.AND_4_STAR_SOLDIER_ROB_RATIO_FROM_BODY * _extra_ratio
        else:
            _ratio = MWConfig.TROPHY_ROB_RATIO_FROM_BODY * _extra_ratio

        # MOD: 江的武器掉落率降低 — 散华太刀(th_blunt_0007)单独按1/4英雄基准掉落
        # (4.5%→约1.1%/场), 玩家需反复讨伐刷取; 其余装备位(甲/鞋/肩)仍按英雄基准
        var _mod_is_jiang: bool = SoldierUtils.is_hero2(_simple_json)\
and _simple_json.has("uid") and _simple_json.uid == "mod_lord_hero_0002"

        for _field in _field_list:
            var _field_ratio: float = _ratio
            if _mod_is_jiang and _field == "weapon1":
                _field_ratio = _ratio * 0.25
            if _soldier_json.has(_field)\
and _soldier_json[_field] != null\
and _soldier_json[_field].has("uid")\
and StringUtils.is_not_empty(_soldier_json[_field].uid)\
and CommonUtils.prob_true(_field_ratio):
                _good_list.append(
                    {
                        "item": {
                            "uid": _soldier_json[_field].uid, 
                            "quality": random_trophy_quality()
                        }, 
                        "count": 1
                    }
                )

    return _good_list


static func random_trophy_items(_team_node_list: Array, _ratio: float) -> Array:

    var _exchange_treasure_ratio = _ratio / MWConfig.TROPHY_ROB_RATIO_FROM_ITEMS

    var _items = []
    for _node in _team_node_list:
        if _node.json.has("exchange_treasure"):
            _items.append_array(_node.json.exchange_treasure)

        if not _node.json.has("goods"):
            continue

        for good_json in _node.json.goods:
            for _index in range(good_json.count):
                if CommonUtils.prob_true(_ratio):
                    _items.append(good_json)

    return _items


static func random_trophy_quality():
    var _random_num = CommonUtils.random_num2(1, WeaponTypeConstants.EQUIPMENT_QUALITY_DROP_WEIGHT_TOTAL)
    var _current_num = 0
    for _key in WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.keys():
        var _config_value_json = WeaponTypeConstants.EQUIPMENT_QUALITY_CONFIG.get(_key)
        _current_num += _config_value_json.drop_weight
        if _random_num <= _current_num:
            return _key

    return WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON


static func random_trophy_money(_team_node_list, _ratio) -> int:
    var result = 0
    for _node in _team_node_list:
        if not _node.json.has("money"):
            continue

        result += _node.json.money

    return int(result * _ratio)






















static func is_commodity(_uid: String) -> bool:
    return ["food", "commodity"].has(WeaponTypeConstants.get_stype(_uid))






static func repair_data(_goods_json_list: Array) -> void :
    if ArrayUtils.is_empty(_goods_json_list):
        return


    _repair_goods_data_no_uid(_goods_json_list)


    FoodUtils.replace_food_detail_data(_goods_json_list)



















static func add_goods(_goods_list: Array, _uid: String, _count: int) -> void :
    var _goods_item: Dictionary = {
        "uid": _uid, 
        "quality": WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON, 
    }
    var _assign_json: = {}
    for _json: Dictionary in _goods_list:
        if GoodsUtils.goods_json_equals(_json.item, _goods_item):
            _assign_json = _json

    if _assign_json.size() == 0:
        _goods_list.append(
            {
                "item": _goods_item, 
                "count": _count
            }
        )
    else:
        _assign_json.count += _count

static func player_add_goods_by_simple_json(_simple_json: Dictionary, _count: int) -> void :
    var _goods_list: Array = WSData.get_player_goods()

    var _assign_json: = {}
    for _json: Dictionary in _goods_list:
        if GoodsUtils.goods_json_equals(_json.item, _simple_json):
            _assign_json = _json

    if _assign_json.size() == 0:
        _goods_list.append(
            {
                "item": _simple_json, 
                "count": _count
            }
        )
    else:
        _assign_json.count += _count
        # 修复Bug: 数量减到0或以下时删除条目，防止0个物品仍显示并可分发
        if _assign_json.count <= 0:
            _goods_list.erase(_assign_json)


static func generate_npc_goods(_team_node_list: Array) -> void :
    for _team_node in _team_node_list:
        generate_npc_goods2(_team_node)


static func generate_npc_goods2(_team_node: MWTeam) -> void :
    generate_npc_goods3(_team_node.json)


static func generate_npc_goods3(_team_json: Dictionary) -> void :
    var _goods: = []

    _goods.append_array(_generate_food_json_list(_team_json.food_stock_value, TeamUtils.get_team_small_type(_team_json)))














    var _origin_json_dic: Dictionary = TeamUtils.get_npc_resource_dic(_team_json)

    for _item_json in _origin_json_dic.values():


        _goods.append_array(LocationUtils.generate_goods(_item_json.location_code, _item_json.value))

    _team_json.goods = _goods


static func _generate_food_json_list(_food_stock_value: int, _team_small_type: String) -> Array:
    if _food_stock_value <= 0:
        return []

    var _result: = []
    var food_config: Dictionary = MWTeamConstants.TEAM_SMALL_TYPE_CONFIG.get(_team_small_type).food_config
    var _temp_total: = 0
    for _value in food_config.values():
        _temp_total += _value


    var _count: = _food_stock_value / 4

    for _index in range(_count):
        var _random_num = CommonUtils.random_num2(1, _temp_total)
        var _temp_value = 0
        for _key in food_config.keys():
            _temp_value += food_config.get(_key)
            if _random_num <= _temp_value:
                _result.append(
                    {
                        "item": {
                            "uid": _key, 
                        }, 
                        "count": 1
                    }, 
                )
                break

    return _result


static func is_blunt(_stype: String) -> bool:
    return [
        WeaponTypeConstants.STYPE_ENUM.OH_BLUNT, 
        WeaponTypeConstants.STYPE_ENUM.TH_BLUNT
    ].has(_stype)


static func is_th_melee(_stype: String) -> bool:
    return [
        WeaponTypeConstants.STYPE_ENUM.TH_BLUNT, 

        WeaponTypeConstants.STYPE_ENUM.TH_POLE, 
        WeaponTypeConstants.STYPE_ENUM.TH_SWORD, 
        WeaponTypeConstants.STYPE_ENUM.TH_AXE, 
    ].has(_stype)

static func is_oh_melee(_stype: String) -> bool:
    return [
        WeaponTypeConstants.STYPE_ENUM.OH_BLUNT, 
        WeaponTypeConstants.STYPE_ENUM.OH_POLE, 
        WeaponTypeConstants.STYPE_ENUM.OH_SWORD, 
        WeaponTypeConstants.STYPE_ENUM.OH_AXE, 
    ].has(_stype)

static func get_goods_count(_goods_json_list: Array) -> int:
    var _count = 0
    for _goods_json: Dictionary in _goods_json_list:
        _count += _goods_json.count

    return _count


static func find_goods_simple_json_by_uid_and_min_quality(
    _goods_simple_json_list: Array, _goods_uid: String, 
    _min_quality: int = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
) -> Dictionary:
    var _result: = {}
    for _goods_simple_json: Dictionary in _goods_simple_json_list:
        if _goods_simple_json.item.uid == _goods_uid\
and CommonUtils.get_value(
                _goods_simple_json.item, "quality", 
                WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
            ) >= _min_quality:
            if _result.size() == 0:
                _result = _goods_simple_json
            elif _goods_simple_json.item.quality < _result.item.quality:
                _result = _goods_simple_json

    return _result



static func subtract_goods_simple_json(
    _goods_simple_json_list: Array, 
    _delete_goods_simple_json: Dictionary, 
    _count: int
) -> bool:
    for _goods_simple_json: Dictionary in _goods_simple_json_list:
        if GoodsUtils.goods_json_equals(_goods_simple_json.item, _delete_goods_simple_json):
            if _goods_simple_json.count > _count:
                _goods_simple_json.count -= _count
                return false
            else:
                _goods_simple_json_list.erase(_goods_simple_json)
                return true

    return true


static func subtract_goods_by_uid(_goods_simple_json_list: Array, _goods_uid: String, _count: int) -> void :
    var _remaining: int = _count
    var _i: int = _goods_simple_json_list.size() - 1
    while _i >= 0 and _remaining > 0:
        var _goods_simple_json: Dictionary = _goods_simple_json_list[_i]
        if _goods_simple_json.item.uid == _goods_uid:
            if _goods_simple_json.count > _remaining:
                _goods_simple_json.count -= _remaining
                _remaining = 0
            else:
                _remaining -= _goods_simple_json.count
                _goods_simple_json_list.remove_at(_i)
        _i -= 1


static func subtract_goods_simple_json_by_uid(
    _goods_simple_json_list: Array, _goods_uid: String
) -> bool:
    for _goods_simple_json: Dictionary in _goods_simple_json_list:
        if _goods_simple_json.item.uid == _goods_uid:
            if _goods_simple_json.count > 1:
                _goods_simple_json.count -= 1
            else:
                _goods_simple_json_list.erase(_goods_simple_json)

            return true

    return false


static func get_goods_name(_uid: String) -> String:
    var _goods_json: Dictionary = get_json_by_uid(_uid)
    return _goods_json.name


static func is_player_has_forgotten_water() -> bool:
    var _goods_simple_json: Dictionary = find_goods_simple_json_by_uid_and_min_quality(
        WSData.get_player_goods(), GoodsConstants.FORGOTTEN_WATER_UID
    )

    return _goods_simple_json.size() > 0

static func get_prop_config(_prop_code: String) -> Dictionary:
    return GoodsConstants.EQUIPMENT_DETAIL_DICTIONARY.get(_prop_code)


static func get_json_by_uid(_uid: String, _ic_type = null) -> Dictionary:
    if StringUtils.is_empty(_uid):
        return {}

    # MOD修复: 空值检查 — uid不存在时返回空字典, 防止null.duplicate()崩溃
    var _raw = GlobalBsPart.bs_part_dic.get(_uid)
    if _raw == null:
        print("[MOD] 警告: 物品UID不存在: ", _uid)
        return {}
    var _json = _raw.duplicate(true)

    _json = WeaponTypeConstants.replenish_info(_json)


    _handle_default_prop(_json)


    if not _json.has("cover_path"):
        _json.cover_path = SoldierPartUtils.get_cover_path(_json.t_path)


    if _json.has("utype") and [WeaponTypeConstants.USER_TYPE_ENUM.SHIELD, WeaponTypeConstants.USER_TYPE_ENUM.LARGE_SHIELD].has(_json.utype):
        _json.bs_t_path = SoldierPartUtils.get_bshield_t_path(_json.t_path)


    if _json.has("utype") and [WeaponTypeConstants.USER_TYPE_ENUM.LARGE_SHIELD].has(_json.utype):
        _json.place_t_path_up = SoldierPartUtils.get_place_t_path_up(_json.t_path)
        _json.place_t_path_down = SoldierPartUtils.get_place_t_path_down(_json.t_path)


    if _ic_type != null and _ic_type == BSSoldierConstants.IC_TYPE.CAVALRY and _json.has("t_path"):
        _json.t_path = SoldierPartUtils.get_cavalry_t_path(_json.t_path)
        if _json.has("bs_t_path"):
            _json.bs_t_path = SoldierPartUtils.get_cavalry_t_path(_json.bs_t_path)

    CommonUtils.set_default_value(_json, "price", 0)

    return _json

static func _get_detail_dictionary(_key):
    # MOD: 自定义字段的中文名称映射
    var _mod_detail_dic = {
        "mod_fear_set": {
            "name": "恐惧套装: 每件造成伤害时对目标叠加伤害1/3.5恐惧值, 目标恐惧达血量1/2.8时逃跑, 被锤击杀时死者方全队+50恐惧, 恐惧逃跑时逃跑者方全队+125恐惧",
            "unit": "",
            "c_type": GoodsConstants.COMPUTE_TYPE_ENUM.NONE,
            "s_priority": 1
        },
        "mod_fear_weapon": {
            "name": "恐惧武器: 无视与目标恐惧值2.5倍的护甲, 击杀目标时死者方全队+50恐惧",
            "unit": "",
            "c_type": GoodsConstants.COMPUTE_TYPE_ENUM.NONE,
            "s_priority": 1
        },
        "post_stun_slow_ratio": {
            "name": "眩晕结束后移速降低",
            "unit": "%",
            "c_type": GoodsConstants.COMPUTE_TYPE_ENUM.PERCENT,
            "s_priority": 2
        },
        "post_stun_slow_seconds": {
            "name": "减速持续时间",
            "unit": "秒",
            "c_type": GoodsConstants.COMPUTE_TYPE_ENUM.NORMAL,
            "s_priority": 2
        },
    }
    if _mod_detail_dic.has(_key):
        return _mod_detail_dic[_key]

    if not GoodsConstants.EQUIPMENT_DETAIL_DICTIONARY.has(_key):
        return {

            "name": _key, 
            "unit": "", 

            "c_type": GoodsConstants.COMPUTE_TYPE_ENUM.NORMAL, 
            "s_priority": 0
        }

    return GoodsConstants.EQUIPMENT_DETAIL_DICTIONARY.get(_key)

static func _get_equipment_detail_value_by_ctype(_value, _config_json):
    var _c_type = _config_json.c_type

    match _c_type:
        GoodsConstants.COMPUTE_TYPE_ENUM.NORMAL:

            if _value is String:
                return _value


            return str(int(_value * 10) / 10.0)
        GoodsConstants.COMPUTE_TYPE_ENUM.INTEGER:

            return str(int((_value + 1e-05) if _value > 0 else (_value - 1e-05)))
        GoodsConstants.COMPUTE_TYPE_ENUM.PERCENT:
            return str(int(((_value + 1e-05) if _value > 0 else (_value - 1e-05)) * 1000) / 10.0)
        GoodsConstants.COMPUTE_TYPE_ENUM.ENUM:
            return _config_json.enum_dic.get(_value).name
        GoodsConstants.COMPUTE_TYPE_ENUM.BOOL:
            return "是" if _value else "否"
        GoodsConstants.COMPUTE_TYPE_ENUM.FUNCTION:
            return WordTransitionUtils.call(_config_json.function, _value)

    return ""

static func _handle_default_prop(_json):
    if not _json.has("stype"):
        return

    var _default_prop = WeaponTypeConstants.WEAPON_STYPE_DIC[_json.stype].default_prop
    for _key in _default_prop.keys():
        if not _json.has(_key):
            _json[_key] = _default_prop[_key]


static func _handle_weapon_quality(_weapon_json):

    var _attribute_plus_ratio_dic = _get_attribute_plus_ratio_dic(_weapon_json.uid, _weapon_json.quality)
    if _attribute_plus_ratio_dic != null:
        for _key in _attribute_plus_ratio_dic.keys():

            if not _weapon_json.has(_key):
                continue

            var _value = _attribute_plus_ratio_dic.get(_key)
            var _origin_value = _weapon_json.get(_key)
            if _origin_value == null:
                _origin_value = 0

            var _plus_value = _origin_value * (_value - 1)
            var _new_key_name = _key + GoodsConstants.ATTRIBUTE_PLUS_FIELD_SUFFIX
            _weapon_json[_key] = _origin_value + _plus_value
            _weapon_json[_new_key_name] = _plus_value


    if _weapon_json.has("name"):
        var _quality_name = _get_quality_name(_weapon_json.uid, _weapon_json.quality)
        var _special_name = "(" + _quality_name + ")" + _weapon_json.name
        _weapon_json.quality_name = _quality_name
        _weapon_json.special_name = _special_name

static func _get_attribute_plus_ratio_dic(_uid, _quality):
    var _result_dic = {}
    var _stype = WeaponTypeConstants.get_stype(_uid)

    if StringUtils.is_empty(_stype) or not WeaponTypeConstants.WEAPON_STYPE_DIC[_stype].has("quality_config"):
        return

    var _plus_attribute_dic = WeaponTypeConstants.WEAPON_STYPE_DIC[_stype].quality_config
    if _plus_attribute_dic == null:
        return _result_dic

    for _key in _plus_attribute_dic.keys():
        _result_dic[_key] = _plus_attribute_dic.get(_key)[_quality]

    return _result_dic

static func _get_quality_name(_uid, _quality: int):
    var _stype = WeaponTypeConstants.get_stype(_uid)
    match _stype:
        WeaponTypeConstants.STYPE_ENUM.HORSE:
            return ["重伤", "轻伤", "普通", "良好", "精良", "传说", "神品"][_quality]

    return ["损坏", "磨损", "普通", "良好", "精良", "传说", "神品"][_quality]


static func _repair_goods_data_no_uid(_goods_json_list: Array) -> void :
    if ArrayUtils.is_empty(_goods_json_list):
        return


    for i in range(_goods_json_list.size() - 1, -1, -1):
        var _goods_json: Dictionary = _goods_json_list[i]
        if StringUtils.is_empty(CommonUtils.get_value(_goods_json.item, "uid", "")):

            _goods_json_list.remove_at(i)


static func get_real_e_hp(_base_e_hp: int, _practise_oh_shield: int) -> int:
    return int(_base_e_hp * (1 + _practise_oh_shield * GoodsConfig.PRACTISE_OH_SHIELD_EHP_RATIO))
