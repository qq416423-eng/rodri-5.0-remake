# 正在坠机的修改

class_name SoldierUtils

static func is_living(_living_status) -> bool:
    if _living_status == BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
        return true

    return false

static func is_living_by_json(_simple_json: Dictionary) -> bool:
    if not _simple_json.has("living_status"):
        return true

    return is_living(_simple_json.living_status)

static func is_living_by_soldier_node(_soldier_node) -> bool:
    if _soldier_node == null:
        return false

    # 木质城墙目标 — 通过 meta 标记识别，并检查实际存活状态
    if _soldier_node.has_meta("is_wooden_wall"):
        # 箭塔 — 检查对应HP
        if _soldier_node.has_meta("is_arrow_tower"):
            var _tower_idx: int = _soldier_node.get_meta("tower_idx", -1)
            if _tower_idx >= 0 and _tower_idx < GlobalNode._mod_tower_hps.size():
                return GlobalNode._mod_tower_hps[_tower_idx] > 0
            return false
        # 小木质城墙 — 检查对应HP
        if _soldier_node.has_meta("is_small_wooden_wall"):
            var _sw_parent: Node2D = _soldier_node.get_parent()
            if _sw_parent != null and is_instance_valid(_sw_parent):
                var _sw_idx: int = GlobalNode._mod_small_wall_nodes.find(_sw_parent)
                if _sw_idx >= 0:
                    return GlobalNode._mod_small_wall_hps[_sw_idx] > 0
            return false
        # 大木质城墙
        return GlobalNode._mod_is_wooden_wall_alive()

    return is_living(_soldier_node.living_status)

static func list_living_soldier_node(_node_list: Array) -> Array:
    var _result: = []
    for _node in _node_list:
        if is_living_by_soldier_node(_node):
            _result.append(_node)

    return _result

static func is_not_living_by_soldier_node(_soldier_node) -> bool:
    return not is_living_by_soldier_node(_soldier_node)

static func soldier_formation2(
        _node_list: Array, _target_position: Vector2, 
        _direction_vector: Vector2) -> Array:
    return soldier_formation_more_info2(
        _node_list, _target_position, _direction_vector
    ).point_list















































































































static func soldier_formation_more_info2(
        _node_list: Array, _target_position: Vector2, 
        _direction_vector: Vector2) -> Dictionary:
    return soldier_formation_more_info(
        _node_list, _target_position, 
        _direction_vector, 
        BSSoldierConfig.FORMATION_SPACE_X, 
        BSSoldierConfig.FORMATION_SPACE_Y
    )

static func soldier_formation_more_info(
        _node_list: Array, _target_position: Vector2, 
        _direction_vector: Vector2, _spacing_x: float, 
        _spacing_y: float) -> Dictionary:
    if ArrayUtils.is_empty(_node_list):
        return {
            "point_list": [], 
            "width": 0, 
            "height": 0, 
        }

    if _direction_vector == Vector2.ZERO:
        _direction_vector = Vector2.RIGHT

    var _temp_size = 0


    var _is_all_cavalry: = true

    for _node in _node_list:
        if _node.is_cavalry():
            _temp_size += 3
        else:
            if _is_all_cavalry:
                _is_all_cavalry = false
            _temp_size += 1

    var _formation_lw_ratio: = BSSoldierConfig.FORMATION_LW_RATIO
    var _formation_count_low_count = BSSoldierConfig.FORMATION_COUNT_LOW_COUNT

    if _is_all_cavalry:
        _formation_lw_ratio = 2.0
        _formation_count_low_count = 1


    var _column_num = int(sqrt(_temp_size / _formation_lw_ratio) * _formation_lw_ratio)

    if _column_num <= 0:
        _column_num = 1;

    if _column_num > _node_list.size():
        _column_num = _node_list.size()


    if _node_list.size() < _formation_count_low_count:
        _column_num = 100



    var _new_arrange_json_list = []

    for _index in range(_node_list.size()):
        var _node = _node_list[_index]
        if _node.is_cavalry():
            _new_arrange_json_list.append(
                {
                    "origin_index": _index, 
                    "ic_type": BSSoldierConstants.IC_TYPE.CAVALRY, 
                }
            )
        else:
            _new_arrange_json_list.append(
                {
                    "origin_index": _index, 
                    "ic_type": BSSoldierConstants.IC_TYPE.INFANTRY, 
                }
            )



    var _used_point_dic: = {}
    var _current_point: = Vector2(0, 0)


    var _max_x = 0
    var _max_y = 0

    for _arrange_json: Dictionary in _new_arrange_json_list:
        _arrange_json.point = _current_point
        if _current_point.x > _max_x:
            _max_x = _current_point.x
        if _current_point.y > _max_y:
            _max_y = _current_point.y

        if _arrange_json.ic_type == BSSoldierConstants.IC_TYPE.CAVALRY:

            _used_point_dic[Vector2(_current_point.x, _current_point.y + 1)] = 1

            _used_point_dic[Vector2(_current_point.x + 1, _current_point.y)] = 1

            _used_point_dic[Vector2(_current_point.x + 1, _current_point.y + 1)] = 1


        _current_point = _get_next_active_point(_current_point, _used_point_dic, _column_num)



    var _direction_vector_normalized = _direction_vector.normalized()

    var _first_position = (
        _target_position + 
        (_direction_vector_normalized * (_max_y) * _spacing_x / 2) + 
        (_direction_vector_normalized.rotated( - PI / 2) * (_max_x) * _spacing_y / 2)
    )


    var soldier_position_list: Array = ArrayUtils.init(_node_list.size())
    for _arrange_json in _new_arrange_json_list:
        var _position = _get_position_by_point(_arrange_json.point, _first_position, _direction_vector, _spacing_x, _spacing_y)
        soldier_position_list[_arrange_json.origin_index] = _position

    return {
        "point_list": soldier_position_list, 

        "width": _max_y * _spacing_y, 
        "height": _max_x * _spacing_x, 
    }



static func soldier_formation_2023_07_04(
        _size: int, _target_position: Vector2, 
        _direction_vector: Vector2, _spacing_x: float, 
        _spacing_y: float, _column_num: int):

    var _row_num = _size / _column_num;
    if _row_num > 1:
        pass
    else:
        _column_num = _size


    var _direction_vector_normalized = _direction_vector.normalized()
    var _first_position = (
        _target_position + 
        (_direction_vector_normalized * (_row_num - 1) * _spacing_y / 2) + 
        (_direction_vector_normalized.rotated( - PI / 2) * (_column_num - 1) * _spacing_x / 2)
    )



    var _direction_range_90_vector = _direction_vector_normalized.rotated(PI / 2)

    var first_row_position_list = []
    for _index in range(_column_num):
        first_row_position_list.append(_first_position + (_index * _direction_range_90_vector * _spacing_x))



    var _all_position_list = []
    var _current_row_index = 0
    var _current_row_remainder_index = 0
    for _index in range(_size):
        _current_row_index = _index / _column_num
        _current_row_remainder_index = _index % _column_num
        _all_position_list.append(
            first_row_position_list[_current_row_remainder_index]
                + (_current_row_index * _spacing_y) * ( - _direction_vector_normalized)
        )


    return _all_position_list


static func get_center_position(_soldier_node_list: Array):
    var _size = 0
    var _tag_position = Vector2.ZERO

    for _soldier_node in _soldier_node_list:
        if not SoldierUtils.is_living(_soldier_node.living_status):
            continue

        _size += 1
        _tag_position += _soldier_node.global_position

    return _tag_position / _size



static func retain_combat_unit(_soldier_node_list: Array):
    var _result: = []
    for _soldier_node: BSSoldier in _soldier_node_list:
        if SoldierUtils.is_living(_soldier_node.living_status) and not _soldier_node.want_flee:
            _result.append(_soldier_node)

    return _result


static func get_damage(_damage, _def):
    var a = _def / (_def + BSSoldierConfig.COMPUTE_DAMAGE_FACTOR)
    _damage = int(_damage * (1 - a))
    if _damage < 1:
        _damage = 1
    return _damage

static func is_hero(_node: BSSoldier):
    return _node.bs_soldier_prop.htype == BSSoldierConstants.H_TYPE_ENUM.HERO

static func is_hero_by_soldier_prop(_soldier_prop: BSSoldierProp) -> bool:
    return _soldier_prop.htype == BSSoldierConstants.H_TYPE_ENUM.HERO

static func is_hero_by_simple_json(_simple_json: Dictionary) -> bool:
    return is_hero2(_simple_json)

static func is_hero2(_json: Dictionary) -> bool:
    if not _json.has("htype"):
        return false

    if _json.htype == BSSoldierConstants.H_TYPE_ENUM.HERO:
        return true
    else:
        return false

static func is_hero_or_leader(_json: Dictionary):
    return is_hero2(_json) or is_leader(_json)


static func is_leader(_json: Dictionary) -> bool:
    return _json.has("is_leader") and _json.is_leader

static func is_hero_or_leader2(_node: BSSoldier):
    return is_hero_or_leader(_node.simple_json)

static func is_soldier2(_json: Dictionary):
    return not is_hero2(_json)

# MOD: 判断兵种是否属于征伐骑士(黑月教廷)队伍
# 征伐骑士队伍兵种死亡时: 直接消失、不掉落任何东西、不可俘虏直接死亡
# 包含: mod_boss_conquest_knight(BOSS英雄)、regular_soldier_0053(教廷高级骑士)、regular_soldier_0054(教廷高级步兵)
static func is_conquest_knight_soldier(_simple_json: Dictionary) -> bool:
    if not _simple_json.has("uid"):
        return false
    var _uid: String = _simple_json.uid
    return _uid == "mod_boss_conquest_knight" \
        or _uid == "regular_soldier_0053" \
        or _uid == "regular_soldier_0054"

static func get_bs_soldier_prop_by_uid(_uid: String) -> BSSoldierProp:
    var _simple_json: = {
        "uid": _uid
    }

    repair_simple_json(_simple_json)

    return get_bs_soldier_prop(_simple_json)


static func get_bs_soldier_prop(
    _simple_json: Dictionary, 
    _is_day: bool = true, 
    _weather: MWorldConstants.WEATHER_TYPE_ENUM = MWorldConstants.WEATHER_TYPE_ENUM.CLEAR
    ) -> BSSoldierProp:
    var _bs_soldier_prop: BSSoldierProp = BSSoldierProp.new()
    _bs_soldier_prop.init(_simple_json, _is_day, _weather)
    return _bs_soldier_prop


static func get_bs_soldier_prop_by_json(_json) -> BSSoldierProp:
    var _bs_soldier_prop: BSSoldierProp = BSSoldierProp.new()
    _bs_soldier_prop.init2(_json)
    return _bs_soldier_prop

static func is_cavalry(_soldier_prop: BSSoldierProp):
    return _soldier_prop.ic_type == BSSoldierConstants.IC_TYPE.CAVALRY

static func is_infantry(_soldier_prop: BSSoldierProp):
    return _soldier_prop.ic_type == BSSoldierConstants.IC_TYPE.INFANTRY

static func get_json_by_uid(_uid) -> Dictionary:
    var _htype = BSSoldierConstants.H_TYPE_ENUM.SOLDIER
    if GlobalSoldierInfo.hero_dic.has(_uid):
        _htype = BSSoldierConstants.H_TYPE_ENUM.HERO

    return get_json2(
        {
            "uid": _uid, 
            "htype": _htype
        }
    )

static func is_hero_by_uid(_hero_uid: String) -> bool:
    return GlobalSoldierInfo.hero_dic.has(_hero_uid)

static func get_json_by_hero_uid(_hero_uid) -> Dictionary:
    return get_json2(
        {
            "uid": _hero_uid, 
            "htype": BSSoldierConstants.H_TYPE_ENUM.HERO, 
        }
    )


static func get_json2(_simple_json: Dictionary) -> Dictionary:


    var _h_type = _get_h_type(_simple_json)
    var _soldier_dic = {}
    match _h_type:
        BSSoldierConstants.H_TYPE_ENUM.SOLDIER:
            _soldier_dic = _get_soldier_json(_simple_json.uid)
        BSSoldierConstants.H_TYPE_ENUM.HERO:
            _soldier_dic = get_hero_json(_simple_json.uid)


    _soldier_dic = CommonUtils.cover_json(_simple_json, _soldier_dic)
    return _soldier_dic

static func get_price(_soldier_uid: String) -> int:
    if GlobalSoldierInfo.soldier_dic.has(_soldier_uid):
        return GlobalSoldierInfo.soldier_dic.get(_soldier_uid).price

    return 0

static func get_player_name() -> String:

    return get_player_hero_json().name

static func _get_h_type(_simple_json: Dictionary) -> BSSoldierConstants.H_TYPE_ENUM:
    if _simple_json.has("htype"):
        return _simple_json.htype

    if GlobalSoldierInfo.hero_dic.has(_simple_json.uid):
        return BSSoldierConstants.H_TYPE_ENUM.HERO




    return BSSoldierConstants.H_TYPE_ENUM.SOLDIER


static func _get_next_active_point(_current_point, _used_point_dic: Dictionary, _column_num) -> Vector2:
    var _column_max_index = _column_num - 1
    var _next_point = _current_point
    while true:
        if _next_point.x >= _column_max_index:
            _next_point = _next_point + Vector2(0, 1)
            _next_point.x = 0
        else:
            _next_point = _next_point + Vector2(1, 0)

        if not _used_point_dic.has(_next_point):

            break

    return _next_point


static func _get_position_by_point(_point: Vector2, _first_position: Vector2, _direction_vector: Vector2, _spacing_x, _spacing_y):
    var _direction_vector_normalized = _direction_vector.normalized()
    return (
        _first_position
        + _direction_vector_normalized.rotated(PI / 2) * _point.x * _spacing_x
        + _direction_vector_normalized.rotated(PI) * _point.y * _spacing_y
    )

static func _get_soldier_json(_uid):
    if StringUtils.is_empty(_uid):
        return null
    # BUG FIX: 防御性检查 — soldier_dic中找不到uid时返回空字典而非崩溃
    # 原因: null.duplicate(true)会引发运行时错误;
    # 此前若RegularSoldierData因class_name冲突未正确加载,
    # soldier_dic可能缺失regular_soldier_0053/0054等条目,
    # 导致get_json2返回无name/armour的simple_json, 士兵显示为"未命名"且无装备
    var _entry = GlobalSoldierInfo.soldier_dic.get(_uid)
    if _entry == null:
        printerr("[SoldierUtils] 警告: soldier_dic中找不到兵种UID: ", _uid, " — 士兵将显示为未命名且无装备")
        return {}
    return _entry.duplicate(true)

static func get_hero_json(_uid) -> Dictionary:
    var _hero_json = GlobalSoldierInfo.hero_dic.get(_uid)

    if _hero_json == null:
        return {}

    if not _hero_json.has("level"):
        _hero_json["level"] = 1

    if not _hero_json.has("exp"):
        _hero_json["exp"] = 0

    if not _hero_json.has("attr_point"):
        _hero_json["attr_point"] = 0

    return _hero_json


static func get_hero_json_list(_team) -> Array:
    var _result = []
    for _item_json in _team:
        if CommonUtils.get_value(_item_json, "htype", BSSoldierConstants.H_TYPE_ENUM.SOLDIER) == BSSoldierConstants.H_TYPE_ENUM.HERO:
            _result.append(_item_json)

    return _result

static func get_hero_json_dic(_team_json_list):
    var _result = {}
    for _item_json in _team_json_list:
        var _hero_json = get_json2(_item_json)
        _result[_hero_json.uid] = _hero_json

    return _result




static func get_hp_max_by_simple_json(_simple_json, _complete_json = null) -> int:
    # F2: 可选参数 _complete_json —— 传入已经用 get_json2 构建好的完整数据，
    # 同一次队伍刷新里就不必再构建一遍（私卫每件装备都要深拷贝，重复构建是主要开销）。
    # 不传（null）时行为与改动前完全一致。本函数只读 _complete_json，不修改它。

    # MOD修复(私卫装备体力白加): 缓存值来自兵种数据表基础值, 不含玩家分配的装备。
    # 私卫(mod_player_guard*)穿上加体力装备(护甲的base_physical_plus/战马的ahp)后,
    # 世界地图回血(plus_hp_percent)与血量百分比(team_info.hp_percent聚合)仍按
    # 原始上限计算 → 只回满原始上限就显示100%, 装备加的血量永远吃不到;
    # 而战斗内上限是含装备的(BSSoldierProp.equipment_base_physical_plus),
    # 战斗结算回写simple_json.hp后, 回血逻辑还会把超出原始上限的血量反向压回。
    # 修复: 私卫不走缓存, 按完整json计算(含装备加成), 与战斗内口径一致;
    # 普通士兵保留原版缓存行为(其装备为成军时随机生成, 原版即按基础值回复, 不改动)。
    if str(_simple_json.get("uid", "")).begins_with("mod_player_guard"):
        if _complete_json != null:
            return _get_guard_hp_max_cached(_complete_json)
        var _mod_guard_json: Dictionary = get_json2(_simple_json)
        return _get_guard_hp_max_cached(_mod_guard_json)

    # BUGFIX-双注册血量: 英雄不走小兵缓存 —— imperial_union_commander 同名双注册(英雄表体力300/小兵表70),
    # 缓存只由小兵表写入, 英雄在大世界命中缓存会被按小兵算(hp_max 1940 vs 实际7000, 差5060血),
    # 且战斗内上限与地图上限不一致, 回血会把血反向压回。
    if is_hero2(_simple_json):
        if _complete_json != null:
            return get_hp_max_by_complete_json(_complete_json)
        var _hero_hp_json: Dictionary = get_json2(_simple_json)
        return get_hp_max_by_complete_json(_hero_hp_json)

    if GlobalSoldierInfo.soldier_cache_info.has(_simple_json.uid):
        return GlobalSoldierInfo.soldier_cache_info.get(_simple_json.uid).hp_max

    if _complete_json != null:
        return get_hp_max_by_complete_json(_complete_json)
    var _json = get_json2(_simple_json)
    return get_hp_max_by_complete_json(_json)

# F6: 私卫体力上限的「装备版本感知」缓存。
# 为什么需要: 私卫每件装备都要 GoodsUtils 深拷贝一次(5 个槽位, 每次约 60-75us),
# 一次队伍刷新里 100 名私卫就有 30ms 左右花在重复算同一个上限上。
# 为什么不能沿用 soldier_cache_info: 那张表按兵种 uid 建键, 而私卫的 uid 全都是
# "mod_player_guard"(同 uid 多实例, 靠 sid 区分), 按 uid 缓存会让不同私卫互相串味。
# 这里按 uid#sid 建键, 并把「所有影响结果的输入」做成指纹一起存: 装备换了指纹就变,
# 缓存自动失效, 不会出现装备变了还返回旧上限的情况。
static func _get_guard_hp_max_cached(_guard_json: Dictionary) -> int:
    var _uid: String = str(CommonUtils.get_value(_guard_json, "uid", ""))
    var _sid: String = str(CommonUtils.get_value(_guard_json, "sid", ""))
    if StringUtils.is_empty(_sid):
        # 没有 sid 就分不清同 uid 的不同私卫, 宁可不缓存
        return get_hp_max_by_complete_json(_guard_json)

    var _cache_key: String = _uid + "#" + _sid
    var _version: String = _get_hp_max_version(_guard_json)
    var _cached = GlobalSoldierInfo.mod_guard_hp_max_cache.get(_cache_key)
    if _cached != null and _cached.version == _version:
        GlobalSoldierInfo.mod_guard_hp_max_cache_hit += 1
        return _cached.hp_max

    var _hp_max: int = get_hp_max_by_complete_json(_guard_json)
    GlobalSoldierInfo._handle_mod_guard_hp_max_cache_limit()
    GlobalSoldierInfo.mod_guard_hp_max_cache[_cache_key] = {"version": _version, "hp_max": _hp_max}
    return _hp_max

# 影响 get_hp_max_by_complete_json 结果的全部输入: 基础体力、技能体力、五个装备槽的实际生效数据。
# 装备槽按 _get_equipment_json 的取值规则取(显式字段优先, 其次 random_part_* 的第一个),
# 整份子字典都进指纹 —— GoodsUtils.get_json_by_simple_json 里的 cover_json 会把子字典的所有键
# 盖到装备表上, 所以子字典里任何一个键都可能影响 base_physical_plus / ahp。
static func _get_hp_max_version(_soldier_json: Dictionary) -> String:
    return var_to_str([
        CommonUtils.get_value(_soldier_json, "base_physical", 0), 
        CommonUtils.get_value(_soldier_json, "skill_physical", 0), 
        _get_equipment_input(_soldier_json, "horse"), 
        _get_equipment_input(_soldier_json, "armour"), 
        _get_equipment_input(_soldier_json, "helmet"), 
        _get_equipment_input(_soldier_json, "shoulder"), 
        _get_equipment_input(_soldier_json, "shoe"), 
    ])

static func _get_equipment_input(_soldier_json: Dictionary, _equipment_field: String):
    if _soldier_json.has(_equipment_field):
        return _soldier_json[_equipment_field]

    var _random_equipment_field: String = "random_part_" + _equipment_field
    if _soldier_json.has(_random_equipment_field) and ArrayUtils.is_not_empty(_soldier_json[_random_equipment_field]):
        return _soldier_json[_random_equipment_field][0]

    return null

static func get_hp_max_by_complete_json(_soldier_json: Dictionary) -> int:
    # FIX-A: 防御取值 — 缺 base_physical 键时按 0 计算，不再直接下标导致运行时报错
    var _base_physical = CommonUtils.get_value(_soldier_json, "base_physical", 0)
    var _ahp = 0

    var _horse_json: Dictionary = _get_equipment_json(_soldier_json, "horse")

    if not _horse_json.is_empty() and _horse_json.has("ahp"):
        _ahp = _horse_json.ahp


    var _armour_json: Dictionary = _get_equipment_json(_soldier_json, "armour")
    var _helmet_json: Dictionary = _get_equipment_json(_soldier_json, "helmet")
    var _shoulder_json: Dictionary = _get_equipment_json(_soldier_json, "shoulder")
    var _shoe_json: Dictionary = _get_equipment_json(_soldier_json, "shoe")

    var _equipment_base_physical_plus: int = CommonUtils.get_value_sum(
        [_armour_json, _helmet_json, _shoe_json, _shoulder_json], "base_physical_plus"
    )

    _base_physical += _equipment_base_physical_plus


    if _soldier_json.has("skill_physical") and _soldier_json.skill_physical > 0:
        _base_physical += _soldier_json.skill_physical * SkillConfig.SKILL_BASE_PROP_PLUS

    return get_hp_max(_base_physical, _ahp)

static func _get_equipment_json(_soldier_json: Dictionary, _equipment_field: String) -> Dictionary:
    var _random_equipment_field: String = "random_part_" + _equipment_field

    if not _soldier_json.has(_equipment_field) and not _soldier_json.has(_random_equipment_field):
        return {}

    if _soldier_json.has(_equipment_field):
        return GoodsUtils.get_json_by_simple_json(_soldier_json[_equipment_field])

    if _soldier_json.has(_random_equipment_field) and ArrayUtils.is_not_empty(_soldier_json[_random_equipment_field]):
        return GoodsUtils.get_json_by_uid(_soldier_json[_random_equipment_field][0])

    return {}


static func get_hp_max(_base_physical: int, _ahp) -> int:
    var _hp_max = BSSoldierConfig.BASE_HP + _base_physical * BSSoldierConfig.BASE_PHYSICAL_TO_HP
    _hp_max += _ahp

    return _hp_max

static func get_hp_max_by_prop(_prop: BSSoldierProp) -> int:






    var _ahp = 0
    if not _prop.cant_ride and _prop.horse_json != null and _prop.horse_json.has("ahp"):
        _ahp = _prop.horse_json.ahp

    return get_hp_max(_prop.base_physical, _ahp)


static func get_arms_type_enum(_simple_json):
    var _soldier_json = SoldierUtils.get_json2(_simple_json)





    return get_arms_type_enum_by_json(_soldier_json)

static func get_arms_type_enum_by_json(_soldier_json: Dictionary) -> int:
    if not _soldier_json.has("horse") or not _soldier_json.horse.has("uid")\
or StringUtils.is_empty(_soldier_json.horse.uid):
        return BSSoldierConstants.ARMS_TYPE_ENUM.INFANTRY
    else:
        return BSSoldierConstants.ARMS_TYPE_ENUM.CAVALRY

static func get_arms_small_type_enum_by_json(_soldier_json: Dictionary) -> int:
    var _is_remote = check_is_remote(_soldier_json)

    var _skill_special_fear_ride: int = CommonUtils.get_value(_soldier_json, "skill_special_fear_ride", 0)

    if (_skill_special_fear_ride > 0 and _skill_special_fear_ride < 10)\
or ( not _soldier_json.has("horse") or _soldier_json.horse == null or not _soldier_json.horse.has("uid")\
or StringUtils.is_empty(_soldier_json.horse.uid)):
        if _is_remote:
            return BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.INFANTRY_REMOTE
        else:
            return BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.INFANTRY_MELEE
    else:
        if _is_remote:
            return BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.CAVALRY_REMOTE
        else:
            return BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.CAVALRY_MELEE


static func check_is_remote(_soldier_json: Dictionary) -> bool:
    # FIX-A: 防御取值 — weapon1~3 可能整键缺失，用 get_value 取空字典避免下标报错
    var _weapon_simple_json_list = [
        CommonUtils.get_value(_soldier_json, "weapon1", {}),
        CommonUtils.get_value(_soldier_json, "weapon2", {}),
        CommonUtils.get_value(_soldier_json, "weapon3", {})
    ]
    for _weapon_simple_json: Dictionary in _weapon_simple_json_list:
        if not _weapon_simple_json.has("uid") or StringUtils.is_empty(_weapon_simple_json.uid):
            continue

        var _stype = WeaponTypeConstants.get_stype(_weapon_simple_json.uid)
        if WeaponTypeConstants.REMOTE_SOLDIER_WEAPON_STYPE_LIST.has(_stype):
            return true

    return false


static func json_hurt(_simple_json: Dictionary, _damage: int, _death_to_injured_ratio: float):



    if not is_living_by_json(_simple_json):
        return

    if not _simple_json.has("hp") or _simple_json.hp < 0:



        _simple_json.hp = get_hp_max_by_simple_json(_simple_json)

    _simple_json.hp -= _damage
    if _simple_json.hp <= 0:

        soldier_ineffective(_simple_json, _death_to_injured_ratio)

static func soldier_ineffective(_simple_json: Dictionary, _death_to_injured_ratio: float) -> void :

    if is_hero_by_simple_json(_simple_json):
        _simple_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY
        return

    if CommonUtils.prob_true(_death_to_injured_ratio):
        _simple_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY
    else:
        _simple_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.DEATH


static func check_has_upgradable_soldier(_simple_json_list):
    for _simple_json in _simple_json_list:
        var _has_upgradable_soldier = check_allow_upgradable_by_simple_json(_simple_json)
        if _has_upgradable_soldier:
            return true

    return false


static func check_allow_upgradable_by_simple_json(_simple_json):
    var _htype = CommonUtils.get_value(_simple_json, "htype", BSSoldierConstants.H_TYPE_ENUM.SOLDIER)
    match _htype:
        BSSoldierConstants.H_TYPE_ENUM.SOLDIER:
            var _upgrade_need_exp: int = get_upgrade_need_exp(_simple_json.uid)
            if _upgrade_need_exp == 0:
                return false
            else:
                var _exp: int = CommonUtils.get_value(_simple_json, "exp", 0)
                if _exp >= _upgrade_need_exp:
                    return true
                else:
                    return false

        BSSoldierConstants.H_TYPE_ENUM.HERO:
            var _hero_json = SoldierUtils.get_json2(_simple_json)
            var _attr_point = CommonUtils.get_value(_hero_json, "attr_point", 0)
            if _attr_point > 0:
                return true
            else:
                return false

    return false

static func get_upgrade_data(_soldier_uid: String) -> Dictionary:
    return UnitTreeConstants.unit_tree_upgrade_data(_soldier_uid)






static func get_upgrade_need_exp(_soldier_uid: String) -> int:
    return UnitTreeConstants.get_upgrade_need_exp(_soldier_uid)







static func get_upgrade_need_exp02(_soldier_uid: String, _upgrade_soldier_uid: String) -> int:
    var _solider_json: = get_json_by_uid(_soldier_uid)
    var _upgrade_soldier_json: = get_json_by_uid(_upgrade_soldier_uid)

    return BSSoldierConfig.UPGRADE_NEED_EXP_DIC.get(_upgrade_soldier_json.star)\
- BSSoldierConfig.UPGRADE_NEED_EXP_DIC.get(_solider_json.star)


static func get_upgrade_need_exp_by_level(_level):
    return int((400 + _level * 70) * BSSoldierConfig.HERO_UPGRADE_EXP_MULT)


static func compute_upgrade_price(_origin_soldier_uid: String, upgrade_soldier_uid: String) -> int:
    var _origin_soldier_json = get_json_by_uid(_origin_soldier_uid)
    var _upgrade_soldier_json = get_json_by_uid(upgrade_soldier_uid)

    return int((_upgrade_soldier_json.price - _origin_soldier_json.price) * BSSoldierConfig.UPDATE_SOLDIER_LEVEL_COST_RATIO)

# bug8-sid: 5.0 基底没有 sid, 成员身份只能靠 uid/装备等字段比较, 同 uid 同装备的两个士兵
# 会被判成同一个人 → 队伍成员被覆盖或丢失(即"存档丢失"的表象)。这里引入 sid 作为每个成员的
# 稳定唯一身份号: 由 repair_simple_json 在缺省时补发, 由 is_same_member 做精确比较。
# BUGFIX-B: bug8-sid读档重建max
# 读档时把计数器抬到存档内已有的 max(sid)。否则 static 计数器每次启动都从 1 重新开始,
# 新发的 sid 会与存档内已有成员撞号 → 不同士兵被判成同一人。
# 调用点: MWorldScene.init() 开头(读档完成之后、任何队伍落地之前), 见那边的 bug8-sid 注释。
# 身份比较语义已对齐 v60x: is_same_member() 任一方缺 sid 即返回 false(不做字典深比较)。
static var _soldier_sid_counter: int = 0

static func rebuild_sid_counter(_max_sid: int) -> void:
    _soldier_sid_counter = maxi(_soldier_sid_counter, _max_sid)

static func get_sid(_simple_json) -> int:
    if _simple_json is Dictionary:
        return int(_simple_json.get("sid", 0))

    return 0

# 身份比较: 语义与 v60x 一致 —— 只有双方都是字典且都带 sid 才比较 sid;
# 任一方缺 sid(或不是字典)一律返回 false(不相等)。
# 不照抄 v60x 首行的 is_same(_json_a, _json_b) 调用 —— 该函数在 v60x 全树未定义(命中 0),
# 是 6.0x 的潜伏运行时错误; 也刻意不用字典 == 做回退, 因为字典 == 是深比较,
# 两个内容完全相同的独立成员会被误判成同一人(即 bug8 的错法)。
static func is_same_member(_json_a, _json_b) -> bool:
    if _json_a is Dictionary and _json_b is Dictionary:
        if not _json_a.has("sid") or not _json_b.has("sid"):
            return false

        return int(_json_a.sid) == int(_json_b.sid)

    return false


static func repair_simple_json(_simple_json):
    if not _simple_json.has("htype"):

        _simple_json.htype = _get_h_type(_simple_json)

    if not _simple_json.has("living_status"):
        _simple_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE

    # bug8-sid: 缺 sid 时补发唯一身份号(计数器见 _soldier_sid_counter / rebuild_sid_counter)
    if not _simple_json.has("sid"):
        _soldier_sid_counter += 1
        _simple_json.sid = _soldier_sid_counter

    match _simple_json.htype:
        BSSoldierConstants.H_TYPE_ENUM.SOLDIER:
            if not _simple_json.has("exp"):
                _simple_json.exp = 0


            soldier_json_handle_random_part(_simple_json)
        BSSoldierConstants.H_TYPE_ENUM.HERO:
            pass

static func get_hp_by_simple_json(_simple_json, _complete_json = null):
    # F2: 同样接受已构建好的完整数据，转交给 get_hp_max_by_simple_json 复用
    var _hp_max = get_hp_max_by_simple_json(_simple_json, _complete_json)

    return get_hp_by_simple_json2(_simple_json, _hp_max)

static func get_hp_by_simple_json2(_simple_json, _hp_max: int) -> int:
    var _hp = CommonUtils.get_value(_simple_json, "hp", _hp_max)
    # 修复：限制HP不超过最大值（防止之前魔改导致的存档HP溢出）
    if _hp > _hp_max:
        _hp = _hp_max
    return _hp

static func is_leader_by_simple_json(_simple_json) -> bool:
    return CommonUtils.get_value(_simple_json, "is_leader", false)


static func plus_hp_percent(_simple_json: Dictionary, _hp_percent_pre: float) -> bool:
    if not _simple_json.has("hp"):

        return true

    var _hp_max = get_hp_max_by_simple_json(_simple_json)
    var _hp = CommonUtils.get_value(_simple_json, "hp", _hp_max)

    # 修复：如果存档HP超过最大值（之前魔改残留），直接修正为最大值
    if _hp > _hp_max:
        _hp = _hp_max
        _simple_json.hp = _hp_max
        return true

    if _hp >= _hp_max:
        return true

    _hp += _hp_max * _hp_percent_pre / 100

    var _result = false
    if _hp >= _hp_max:
        _hp = _hp_max
        _result = true

    _simple_json.hp = int(_hp)

    return _result


static func get_practise_field(_weapon_json):

    return get_practise_field2(_weapon_json.stype)

static func get_practise_field2(_field: String):
    return "practise_" + _field

static func get_equip_field_from_practise_field(_practise_field: String) -> String:
    return _practise_field.replace("practise_", "")


static func get_attack_speed(
    _weight: float, _practise_value: int, 

    _attack_speed_plus_ratio: float, 
    _weapon_json: Dictionary
):
    var _weight_effect = 0
    if _weight > 5:

        _weight_effect = (_weight - BSSoldierConfig.WEIGHT_ATTACK_SPEED_EFFECT_MIN_WEIGHT) * BSSoldierConfig.WEIGHT_ATTACK_SPEED_EFFECT_FACTOR




    if _weight_effect > 0:
        if CommonUtils.get_value(_weapon_json, "weight_attack_speed_debuff_double", false):
            _weight_effect *= 2.0


    var _result = 1.0 - _weight_effect + _practise_value * BSSoldierConfig.PRACTISE_EFFECT_ATTACK_SPEED_FACTOR
    _result *= (1 + _attack_speed_plus_ratio)
    return _result


static func practise_add_exp(_simple_json: Dictionary, _exp: int):
    if _exp <= 0:
        return

    var _hero_json = get_json2(_simple_json)
    var _skill_battle_talent = CommonUtils.get_value(_hero_json, "skill_battle_talent", 0)

    _exp = SkillUtils.get_practise_exp(_exp, _skill_battle_talent)
    var _weapon_practise_field_list: = get_weapon_practise_field_list(_hero_json)
    var _weapon_pre_exp: int = _exp / _weapon_practise_field_list.size() if not _weapon_practise_field_list.is_empty() else 0


    var _has_remote_weapon: = false
    for _weapon_practise_field in _weapon_practise_field_list:
        var _equip_field = get_equip_field_from_practise_field(_weapon_practise_field)
        if not _has_remote_weapon and WeaponTypeConstants.REMOTE_SOLDIER_WEAPON_STYPE_LIST.has(_equip_field):
            _has_remote_weapon = true

        practise_add_exp_item(_hero_json, _weapon_practise_field, _weapon_pre_exp)






    var _skill_special_fear_ride: int = CommonUtils.get_value(_hero_json, "skill_special_fear_ride", 0)

    if has_equip(_hero_json, "horse") and not (_skill_special_fear_ride > 0 and _skill_special_fear_ride < 10):
        practise_add_exp_item(_hero_json, "practise_horse", _exp / 2)

        if _has_remote_weapon:
            practise_add_exp_item(_hero_json, "practise_mobile", _exp / 2)


static func get_weapon_practise_field_list(_hero_json: Dictionary) -> Array:
    var _practise_field_list: = []
    var _field_list: = ["weapon1", "weapon2", "weapon3"]
    for _field in _field_list:
        if has_equip(_hero_json, _field):
            var _equip_json = GoodsUtils.get_json_by_simple_json(_hero_json[_field])
            var _practise_field = get_practise_field(_equip_json)
            _practise_field_list.append(_practise_field)

    return _practise_field_list


static func practise_add_exp_item(_hero_json, _practise_field, _exp):
    var _practise_exp_field = get_practise_exp_field(_practise_field)
    if not _hero_json.has(_practise_field):
        _hero_json[_practise_field] = 0
    if not _hero_json.has(_practise_exp_field):
        _hero_json[_practise_exp_field] = 0

    _hero_json[_practise_exp_field] += _exp

    var _upgrade_exp = get_upgrade_practise_need_exp(_hero_json[_practise_field])
    var _old_practise_value = _hero_json[_practise_field]

    var _practise_config = SoldierPractiseConstants.get_practise_config(_practise_field)


    while _hero_json[_practise_exp_field] >= _upgrade_exp:
        if _hero_json[_practise_field] >= _practise_config.max:

            break

        _hero_json[_practise_exp_field] -= _upgrade_exp
        _hero_json[_practise_field] += 1


    if _hero_json[_practise_field] > _old_practise_value:
        GlobalMessageInterface.add_practise_upgrade_message(
            _hero_json.name, 
            _practise_field, 
            _old_practise_value, 
            _hero_json[_practise_field]
        )


static func get_upgrade_practise_need_exp(_practise_value: int) -> int:
    _practise_value += 1
    return 100 + _practise_value * 15

static func get_practise_exp_field(_practise_field) -> String:
    return "exp_" + _practise_field

static func has_equip(_hero_json: Dictionary, _field: String) -> bool:
    var _value = _hero_json[_field]
    if _value == null:
        return false

    if not _value.has("uid"):
        return false

    if StringUtils.is_empty(_value.uid):
        return false

    return true

static func get_practise_name(_practise_field: String) -> String:
    var _type_field = _practise_field.replace("practise_", "")
    if _type_field == "horse":
        return "骑术"
    if _type_field == "mobile":
        return "骑射"

    var _name: String = WeaponTypeConstants.WEAPON_STYPE_DIC.get(_type_field).type_name
    _name = StringUtils.substringEnd(_name, _name.find("-") + 1)
    return _name


# MOD(第十六轮修复): 改成返回 bool —— 真的升了一级才返回 true，调用方据此标脏。
# 技能等级进 TeamInfo（skill_medical / skill_motility / skill_manage …），
# 不标脏的话满血队伍的技能值会一直停在旧值。
static func hero_add_learn_skill_exp(_simple_json) -> bool:
    var _prop: BSSoldierProp = get_bs_soldier_prop(_simple_json)
    var _learn_skill_name = _prop.learn_skill
    var _origin_skill_level: = _prop.get_origin_skill_level(_learn_skill_name)


    if _origin_skill_level >= _prop.get_skill_max(_learn_skill_name):
        return false

    var _hero_json = _prop.json


    var _plus_exp = SkillUtils.get_learn_skill_exp(_prop.base_intelligence, _prop.get_skill_aptitude(_learn_skill_name))
    var _exp_field = get_skill_exp_field(_learn_skill_name)
    if not _hero_json.has(_exp_field):
        _hero_json[_exp_field] = 0

    _hero_json[_exp_field] += _plus_exp


    var _upgrade_need_exp
    if _learn_skill_name == "skill_stop_leveling":
        _upgrade_need_exp = SkillConfig.SKILL_STOP_LEVELING_UPGRADE_EXP
    else:
        _upgrade_need_exp = SkillUtils.get_skill_upgrade_exp(_origin_skill_level)
    if _hero_json[_exp_field] >= _upgrade_need_exp:
        if not _hero_json.has(_learn_skill_name):
            _hero_json[_learn_skill_name] = 0

        _hero_json[_learn_skill_name] += 1
        _hero_json[_exp_field] -= _upgrade_need_exp

        GlobalMessageInterface.add_skill_upgrade_message(
            _prop.name, _learn_skill_name, 
            _prop.get_skill_level(_learn_skill_name)
        )
        return true

    return false


static func get_skill_exp_field(_skill_name):
    return "exp_" + _skill_name


static func get_morale_damage_ratio(_group: String) -> float:
    var _morale: float = GlobalTempData.get_morale(_group)
    return get_morale_damage_ratio2(_morale)

static func get_morale_damage_ratio2(_morale: float) -> float:
    if _morale > 0:
        return 1.0 + ((_morale - BattleSceneConfig.MORALE_DAMAGE_STANDARD_VALUE) * BattleSceneConfig.MORALE_DAMAGE_RATIO)
    else:
        return 0.5

static func select_node_circle(
    _search_physics_shape_query_parameters2d_node, _search_circle_shape, 
    _direct_space_state, _center_point: Vector2, _selecter_radius: int
) -> Array:
    _search_physics_shape_query_parameters2d_node.set_shape(_search_circle_shape)
    _search_circle_shape.radius = _selecter_radius
    _search_physics_shape_query_parameters2d_node.transform = Transform2D(0, _center_point)
    var _selected_list = _direct_space_state.intersect_shape(_search_physics_shape_query_parameters2d_node, 1000)
    return _selected_list

static func get_flee_prob(_group: String, bs_soldier_prop: BSSoldierProp) -> float:
    var _morale: float = GlobalTempData.get_morale(_group)

    if bs_soldier_prop.star >= BattleSceneConfig.FLEE_MAX_SOLDIER_STAR:
        return 0.0

    if _morale > BattleSceneConfig.FLEE_MORALE_MIN:
        return 0.0

    return 0.008 * (11 - (_morale / 5)) / bs_soldier_prop.star

static func get_atk_plus_ratio_by_base_strength(_base_strength) -> float:
    return 1.0 + _base_strength * BSSoldierConfig.BASE_STRENGTH_ATK_FACTOR

# MOD: 嗜血 — 吸血基数取角色基础力量值(与武器攻击无关), 按 50%×技能等级 回复
static func get_vampire_lifesteal_by_strength(_prop: BSSoldierProp) -> int:
    var _skill_level: int = _prop.skill_special_vampire
    if _skill_level <= 0 or _prop.base_strength <= 0:
        return 0
    # MOD: 吸血系数 0.5 (50%/级, 已定案)。公式: 基础力量 × 0.5 × 技能等级 (四舍五入)
    return int(_prop.base_strength * 0.5 * _skill_level + 0.5)

static func get_crit_prob_plus_ratio_by_base_agile(_base_agile: int) -> float:
    return 1.0 + _base_agile * BSSoldierConfig.BASE_AGILE_CRIT_PROB_FACTOR


# 仅供统计和随机装备读取。只复制顶层，嵌套装备不得改写或返回给外部。
static func get_unit_for_stats(simple: Dictionary) -> Dictionary:
    if _get_h_type(simple) == BSSoldierConstants.H_TYPE_ENUM.SOLDIER and not str(simple.uid).begins_with("mod_player_guard"):
        var template = GlobalSoldierInfo.soldier_dic.get(simple.uid)
        if template is Dictionary:
            var unit: Dictionary = template.duplicate()
            unit.merge(simple, true)
            return unit
    return get_json2(simple)


static func soldier_json_handle_random_part(_simple_json: Dictionary) -> void :
    if is_hero2(_simple_json):
        return

    var _soldier_json: Dictionary = get_unit_for_stats(_simple_json)
    var _keyword = "random_part_"

    for _key: String in _soldier_json.keys():
        if _key.begins_with(_keyword):
            var _field = _key.replace(_keyword, "")
            if _simple_json.has(_field):
                continue

            var _uid = ""
            if ArrayUtils.is_not_empty(_soldier_json[_key]):
                _uid = _soldier_json[_key].pick_random()
            _simple_json[_field] = {
                "uid": _uid, 
            }
        else:
            continue


    if not _simple_json.has("hair") and _soldier_json.has("random_hair_type"):
        var _hair_code_list: Array = BSHairData.get_hair_code_list(_soldier_json.random_hair_type)
        var _uid = _hair_code_list.pick_random()
        var _color: Color = BSHairData.random_hair_color(_uid)
        _simple_json.hair = {
            "uid": _uid, 
            "color": _color, 
        }


    if not _simple_json.has("body"):
        var _choose_body_uid = "body_0001"
        if _soldier_json.has("random_body") and ArrayUtils.is_not_empty(_soldier_json.random_body):
            _choose_body_uid = _soldier_json.random_body.pick_random()

        var _color = BSBodyData.random_body_color()
        _simple_json.body = {
            "uid": _choose_body_uid, 
            "color": _color, 
        }

static func get_max_star(_soldier_uid_list: Array) -> int:
    var _max_star: = 0
    for _uid in _soldier_uid_list:
        var _json = get_json_by_uid(_uid)
        var _star = CommonUtils.get_value(_json, "star", 0)
        if _star > _max_star:
            _max_star = _star

    return _max_star


static func get_star_color(_star: int):
    return GoodsUtils.get_quality_color(_star)

static func get_combat_power_and_price(_uid: String) -> Dictionary:
    var _json: Dictionary = get_json_by_uid(_uid)
    return get_combat_power_and_price_by_json(_json)





































































































































static func get_combat_power_by_json(_json: Dictionary) -> int:
    if _json.has("combat_power"):
        return _json.combat_power

    return get_combat_power_and_price_by_json(_json).combat_power

static func get_combat_power_and_price_by_json(_json: Dictionary) -> Dictionary:

    var _base_prop_total: = 0

    var _practise_total: = 0

    var _equip_price_total: = 0

    for _key: String in _json.keys():
        if _key.begins_with("base_"):
            _base_prop_total += _json.get(_key)
            continue

        if _key.begins_with("practise_"):
            _practise_total += _json.get(_key)
            continue

    var equip_field_list = [
        "armour", "helmet", "shoe", "shoulder", "weapon1", 
        "weapon2", "weapon3", "horse"]


    var _oh_lance_prob: = 0.0
    var _horse_prob: = 0.0
    var _use_long_range_weapon_prob: = 0.0
    var _oh_throw_prob: = 0.0

    for _field in equip_field_list:
        var _random_equipment_field: String = "random_part_" + _field

        if _json.has(_field):
            if _json[_field] != null and _json[_field].has("uid") and StringUtils.is_not_empty(_json[_field].uid):
                var _equip_json = GoodsUtils.get_json_by_simple_json(_json[_field])
                if _equip_json.has("price"):
                    _equip_price_total += _equip_json.price

                if _equip_json.stype == WeaponTypeConstants.STYPE_ENUM.OH_LANCE:
                    _oh_lance_prob = 1.0

                if _field == "horse":
                    _horse_prob = 1.0

                if not _use_long_range_weapon_prob == 0.0 and WeaponTypeConstants.REMOTE_SOLDIER_WEAPON_STYPE_LIST.has(_equip_json.stype):
                    _use_long_range_weapon_prob = 1.0

                if not _oh_throw_prob == 0.0 and WeaponTypeConstants.STYPE_ENUM.OH_THROW == _equip_json.stype:
                    _oh_throw_prob = 1.0

        elif _json.has(_random_equipment_field) and ArrayUtils.is_not_empty(_json[_random_equipment_field]):
            var _temp_price = 0
            var _lance_count = 0
            var _horse_count = 0
            var _long_range_weapon_count = 0
            var _oh_throw_count = 0


            for _random_equip_uid: String in _json[_random_equipment_field]:
                if StringUtils.is_empty(_random_equip_uid):
                    continue

                var _equip_json = GoodsUtils.get_json_by_uid(_random_equip_uid)
                if _equip_json.has("price"):
                    _temp_price += _equip_json.price

                if _equip_json.stype == WeaponTypeConstants.STYPE_ENUM.OH_LANCE:
                    _lance_count += 1

                if _equip_json.stype == WeaponTypeConstants.STYPE_ENUM.HORSE:
                    _horse_count += 1

                if WeaponTypeConstants.REMOTE_SOLDIER_WEAPON_STYPE_LIST.has(_equip_json.stype):
                    _long_range_weapon_count += 1

                if WeaponTypeConstants.STYPE_ENUM.OH_THROW == _equip_json.stype:
                    _oh_throw_count += 1

            _temp_price = _temp_price / _json[_random_equipment_field].size()
            _equip_price_total += _temp_price
            _oh_lance_prob += _lance_count * 1.0 / _json[_random_equipment_field].size()
            _horse_prob += _horse_count * 1.0 / _json[_random_equipment_field].size()
            _use_long_range_weapon_prob += _long_range_weapon_count * 1.0 / _json[_random_equipment_field].size()
            _oh_throw_prob += _oh_throw_count * 1.0 / _json[_random_equipment_field].size()

    var _combat_power = \
_base_prop_total * BSSoldierConfig.BASE_PROP_COMBAT_POWER_RATIO\
+ _practise_total * BSSoldierConfig.PRACTISE_COMBAT_POWER_RATIO\
+ _equip_price_total * BSSoldierConfig.EQUIP_COMBAT_POWER_RATIO

    var _cambat_power_mult = 1.0


    if _oh_lance_prob > 0:
        _cambat_power_mult += (min(_oh_lance_prob, 1.0) * (BSSoldierConfig.COMBAT_POWER_OH_LANCE_RATIO - 1))

    if _horse_prob > 0:
        _cambat_power_mult += (min(_horse_prob, 1.0) * (BSSoldierConfig.COMBAT_POWER_HORSE_RATIO - 1))

    if _use_long_range_weapon_prob > 0:
        _cambat_power_mult += (min(_use_long_range_weapon_prob, 1.0) * (BSSoldierConfig.COMBAT_POWER_LONG_RANGE_WEAPON - 1))

    if _oh_throw_prob > 0:
        _cambat_power_mult += (min(_oh_throw_prob, 1.0) * (BSSoldierConfig.COMBAT_POWER_OH_THROW - 1))

    _combat_power *= (BSSoldierConfig.COMBAT_POWER_TOTAL_RATIO * _cambat_power_mult)

    var _price: = int(
        (
            _combat_power * BSSoldierConfig.COMBAT_POWER_PRICE_RATIO + 30
            + CommonUtils.get_value(_json, "price_plus", 0)
        )
        * (1 + CommonUtils.get_value(_json, "price_plus_ratio", 0.0))
    )


    if _json.has("star"):
        match _json.star:
            1:
                _price = int(_price * 0.8)
            2:
                _price = int(_price * 0.9)
            5:
                _price = int(_price * 1.1)

    return {
        "combat_power": int(_combat_power), 
        "price": _price
    }

static func get_combat_power_total_by_simple_json_list(
    _simple_json_list: Array, 
    _consider_hp_ratio: bool = false
) -> int:
    if _consider_hp_ratio:
        return TeamUtils.get_team_info(_simple_json_list).combat_power_hp_ratio
    else:
        return TeamUtils.get_team_info(_simple_json_list).combat_power

static func get_combat_power_by_soldier_node_list(_bs_soldier_node_list: Array) -> int:
    if ArrayUtils.is_empty(_bs_soldier_node_list):
        return 0

    var _combat_power_total: int = 0
    for _soldier_node: BSSoldier in _bs_soldier_node_list:
        _combat_power_total += _soldier_node.get_combat_power()

    return _combat_power_total

static func remove_simple_json_equip_field(_simple_json: Dictionary):
    var equip_field_list = [
        "armour", "helmet", "shoe", "shoulder", "weapon1", 
        "weapon2", "weapon3", "horse", "harmour"]

    for _field in equip_field_list:
        _simple_json.erase(_field)


static func merge_soldier_json(_origin_json: Dictionary, _pending_json: Dictionary) -> Dictionary:
    var _handle_origin_json: = _origin_json.duplicate(true)
    var _handle_pending_json: = _pending_json.duplicate(true)

    for _field: String in _handle_pending_json.keys():

        if _field == "goods":
            if not _handle_origin_json.has("goods"):
                _handle_origin_json.goods = []

            _handle_origin_json.goods.append_array(_handle_pending_json.get(_field))
            continue

        if WeaponTypeConstants.SOLDIER_PART_FIELD_LIST.has(_field):

            _handle_origin_json[_field] = _handle_pending_json.get(_field)
        else:

            _handle_origin_json[_field] = CommonUtils.get_value(_handle_origin_json, _field, 0) + _handle_pending_json.get(_field)

    return _handle_origin_json


static func get_horse_hit_rate_info(
    _horse_stability: int, _practise_horse: int, _practise_mobile: int, 

    _attack_range
) -> Dictionary:

    var _melee_hit_rate: = 0.9 - (100 - _horse_stability) * 0.001 + _practise_horse * 0.0015

    var _ranged_hit_rate: = _melee_hit_rate - 0.5 + _practise_mobile * 0.005



    var _ranged_range_ratio: = _ranged_hit_rate * 0.9
    if _attack_range <= 400:

        _ranged_range_ratio = 1.0

        _ranged_hit_rate = _melee_hit_rate

    return {
        "melee_hit_rate": min(_melee_hit_rate, 1.0), 
        "ranged_hit_rate": min(_ranged_hit_rate, 1.0), 
        "ranged_range_ratio": min(_ranged_range_ratio, 1.0), 
    }

static func get_nickname(_hero_json: Dictionary) -> String:
    # FIX-A: 防御取值 — title/name 缺键时取空串，避免拼名字报错
    var _title: String = CommonUtils.get_value(_hero_json, "title", "")
    var _name: String = CommonUtils.get_value(_hero_json, "name", "")
    if StringUtils.is_not_empty(_title):

        return _title + "·" + _name
    else:
        return _name



static func get_surrender_prob(_simple_json: Dictionary, _team_skill_charisma: int) -> float:
    var _json: = get_json2(_simple_json)
    var _star: int = _json.star

    var _prob: float = 0.0










    match _star:
        1:
            _prob = 0.12 + _team_skill_charisma * 0.0148
        2:
            _prob = 0.08 + _team_skill_charisma * 0.0085
        3:
            _prob = 0.03 + _team_skill_charisma * 0.0078
        4:
            _prob = _team_skill_charisma * 0.0057
        5:
            _prob = _team_skill_charisma * 0.0019

    return _prob


static func get_prisoner_price(
    _star: int, _team_skill_trade: int, 
    is_special_slave_trader_price: = false
) -> int:
    var _ratio: = 1.0
    if is_special_slave_trader_price:

        _ratio = 1 + _star * 0.05

    return int(
        _ratio * (60 + (_star - 1) * 20) * (1 + SkillUtils.get_skill_trade_effect_ratio(_team_skill_trade))
    )

static func get_split_group_uid(_simple_json: Dictionary) -> String:
    var _split_group_uid: String = _simple_json.uid
    if _simple_json.has("split_index") and _simple_json.split_index > 0:
        _split_group_uid += "_" + str(_simple_json.split_index)

    return _split_group_uid

static func get_group_num_by_simple_json(_simple_json: Dictionary) -> int:
    return WSData.get_group_num(get_split_group_uid(_simple_json))


static func hero_busy(
    _hero_uid: String, _end_time: float, 
    _location_code: String
) -> void :
    if StringUtils.is_empty(_hero_uid):
        return

    var _position: Vector2 = GlobalLocationData.get_location_point(_location_code)

    var _hero_data: Dictionary = get_hero_json(_hero_uid)

    _hero_data.is_busy = true
    _hero_data.busy_data = {
        "end_time": _end_time, 
        "position": _position, 
        "location_code": _location_code
    }
    WSData.add_busy_hero(_hero_uid)


static func hero_busy_to_idle(_hero_uid: String) -> void :
    var _hero_data: Dictionary = get_hero_json(_hero_uid)
    _hero_data.is_busy = false
    _hero_data.busy_data = {}
    WSData.remove_busy_hero(_hero_uid)

static func cancel_busy_task(_hero_uid: String) -> void :
    var _hero_json: = get_hero_json(_hero_uid)
    if not _hero_json.is_busy:
        return

    _hero_json.busy_data.end_time = WSData.get_system_counter()


    if TeamUtils.get_player_team_current_location_code() == _hero_json.busy_data.location_code:
        hero_busy_to_idle(_hero_uid)


static func hero_is_busy(_hero_uid) -> bool:
    var _hero_data: Dictionary = get_hero_json(_hero_uid)
    return CommonUtils.get_value(_hero_data, "is_busy", false)

static func hero_is_busy_by_simple_json(_simple_json: Dictionary) -> bool:
    if is_hero2(_simple_json) and hero_is_busy(_simple_json.uid):
        return true

    return false


static func get_rejoin_days(_busy_data: Dictionary) -> float:

    var _travel_days: float = get_travel_counter_to_target(WSData.get_player_node_position(), _busy_data.position)
    return _travel_days + (_busy_data.end_time - WSData.system_counter)


static func get_travel_counter_to_target(_start_position: Vector2, _end_position: Vector2) -> float:
    return _start_position.distance_to(_end_position) / 800


static func get_busy_info(_busy_data: Dictionary) -> Dictionary:
    var _location_status_info = "未知"
    if StringUtils.is_not_empty(_busy_data.location_code):
        _location_status_info = WSLocationData.get_location_name(_busy_data.location_code)

    if WSData.get_system_counter() > _busy_data.end_time:
        _location_status_info = "归队途中"

    return {
        "location_status_info": _location_status_info, 
        "rejoin_days": get_rejoin_days(_busy_data)
    }


static func refresh_hero_busy_info() -> void :

    for _index: int in range(WSData.busy_hero_uid_list.keys().size() - 1, -1, -1):
        var _hero_uid = WSData.busy_hero_uid_list.keys()[_index]
        var _hero_json = get_hero_json(_hero_uid)
        if get_rejoin_days(_hero_json.busy_data) <= 0:
            hero_busy_to_idle(_hero_uid)


static func refill_hp(_hero_uid: String) -> void :
    var _hero_json: Dictionary = get_json_by_hero_uid(_hero_uid)
    _hero_json.erase("hp")

static func get_hero_uid_list(_team_simple_json_list: Array) -> Array:
    var _result: Array = []
    for _simple_json: Dictionary in _team_simple_json_list:
        if is_hero_by_uid(_simple_json.uid):
            _result.append(_simple_json.uid)

    return _result


static func get_random_nop_by_army_size_level(_army_size_level: int) -> int:
    return int(get_nop_by_army_size_level(_army_size_level) * CommonUtils.random_float(0.8, 1.2))

static func get_nop_by_army_size_level(_army_size_level: int) -> int:
    return 90 + _army_size_level * 15


static func is_attack_target_each_other(_bs_soldier1: BSSoldier, _bs_soldier2: BSSoldier) -> bool:
    return CommonUtils.is_not_null(_bs_soldier1.attack_target)\
and CommonUtils.is_not_null(_bs_soldier2.attack_target)\
and _bs_soldier1.attack_target == _bs_soldier2\
and _bs_soldier2.attack_target == _bs_soldier1


static func generate_simple_json_list(_uid: String, _count: int) -> Array:
    var _simple_json_list: = []

    if SoldierUtils.is_hero_by_uid(_uid):
        _simple_json_list.append(
                {
                    "uid": _uid, 
                    "htype": BSSoldierConstants.H_TYPE_ENUM.HERO
                }
            )
    else:
        for _index in range(_count):
            _simple_json_list.append(
                {
                    "uid": _uid, 
                    "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER
                }
            )

    TeamUtils.repair_simple_json(_simple_json_list, false)

    return _simple_json_list

static func generate_repair_simple_json(_soldier_uid: String) -> Dictionary:
    var _simple_json = {
        "uid": _soldier_uid, 
        "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER
    }
    repair_simple_json(_simple_json)
    return _simple_json





static func hero_respec(_hero_uid: String) -> void :
    var _hero_data: Dictionary = get_json_by_hero_uid(_hero_uid)

    if _hero_uid == CreateCharacterConstants.PLAYER_HERO_CODE:

        var _init_attr: = BSSoldierConfig.PLAYER_INIT_ATTR
        var _points_to_refund: = 0
        _points_to_refund += _hero_data.base_strength - _init_attr
        _points_to_refund += _hero_data.base_agile - _init_attr
        _points_to_refund += _hero_data.base_physical - _init_attr
        _points_to_refund += _hero_data.base_intelligence - _init_attr
        _hero_data.base_strength = _init_attr
        _hero_data.base_agile = _init_attr
        _hero_data.base_physical = _init_attr
        _hero_data.base_intelligence = _init_attr
        _hero_data.attr_point += _points_to_refund
    else:

        var _init_hero_data: Dictionary = GlobalSoldierInfo.get_init_hero_data(_hero_uid)
        if _init_hero_data.size() == 0:
            GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.HERO_CANT_BE_RESPECED)
            return

        _hero_data.base_strength = _init_hero_data.base_strength\
+ get_plus_points_by_b_aptitude_and_two_level(
                _init_hero_data.b_aptitude_base_strength, 
                _init_hero_data.level, _hero_data.level
            )
        _hero_data.base_agile = _init_hero_data.base_agile\
+ get_plus_points_by_b_aptitude_and_two_level(
                _init_hero_data.b_aptitude_base_agile, 
                _init_hero_data.level, _hero_data.level
            )
        _hero_data.base_physical = _init_hero_data.base_physical\
+ get_plus_points_by_b_aptitude_and_two_level(
                _init_hero_data.b_aptitude_base_physical, 
                _init_hero_data.level, _hero_data.level
            )
        _hero_data.base_intelligence = _init_hero_data.base_intelligence\
+ get_plus_points_by_b_aptitude_and_two_level(
                _init_hero_data.b_aptitude_base_intelligence, 
                _init_hero_data.level, _hero_data.level
            )
        _hero_data.attr_point = get_plus_points_by_b_aptitude_and_two_level(
                _init_hero_data.b_aptitude_attr_point, 
                _init_hero_data.level, _hero_data.level
            )

static func get_plus_points_by_b_aptitude(_value: int, _level: int) -> int:



    return get_plus_points_by_b_aptitude_and_two_level(_value, _level, _level + 1)

static func get_plus_points_by_b_aptitude_and_two_level(_value: int, _pre_level: int, _next_level: int) -> int:
    var _current_point_total: int = BSSoldierConfig.HERO_UPGRADE_ACQUIRE_ATTR_POINT * _pre_level * _value / 600
    var _next_point_total: int = BSSoldierConfig.HERO_UPGRADE_ACQUIRE_ATTR_POINT * _next_level * _value / 600
    return _next_point_total - _current_point_total



static func heal_soldier(_simple_json: Dictionary) -> void :
    _simple_json.erase("hp")
    _simple_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE

    if is_hero_by_simple_json(_simple_json):
        var _hero_json: Dictionary = get_hero_json(_simple_json.uid)
        _hero_json.erase("hp")
        _hero_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE

static func get_nickname_by_hero_uid(_hero_uid: String) -> String:
    var _hero_json: Dictionary = get_json_by_hero_uid(_hero_uid)
    return get_nickname(_hero_json)


static func repair_lord_json(_hero_uid: String) -> void :
    var _hero_json: = get_json_by_hero_uid(_hero_uid)
    if not _hero_json.has("warlike_level"):
        _hero_json.warlike_level = HeroConstants.WARLIKE_LEVEL_ENUM.values().pick_random()

    if not _hero_json.has("integrity_level"):
        _hero_json.integrity_level = HeroConstants.INTEGRITY_LEVEL_ENUM.values().pick_random()


    if not _hero_json.has("army_size_level"):
        _hero_json.army_size_level = CommonUtils.random_num(4)


    if not _hero_json.has("caution_level"):
        _hero_json.caution_level = HeroConstants.CAUTION_LEVEL_ENUM.values().pick_random()


static func get_owned_location_code_list(_hero_uid: String) -> Array:
    var _hero_json: Dictionary = get_json_by_hero_uid(_hero_uid)
    return CommonUtils.get_value(_hero_json, "fief_info", [])

static func get_player_hero_json() -> Dictionary:
    return get_json_by_hero_uid(get_player_hero_uid())

static func get_player_hero_uid() -> String:
    return CreateCharacterConstants.PLAYER_HERO_CODE

static func is_lord(_hero_json: Dictionary) -> bool:
    return CommonUtils.get_value(_hero_json, "is_lord", false)

static func is_lord_by_hero_uid(_hero_uid: String) -> bool:
    var _hero_json: Dictionary = get_hero_json(_hero_uid)
    return is_lord(_hero_json)

static func update_meet_time(_hero_uid: String) -> void :
    var _hero_json: Dictionary = get_json_by_hero_uid(_hero_uid)
    _hero_json.meet_time = WSData.get_system_counter()

static func get_player_belong_country() -> String:
    var _player_hero_json: Dictionary = get_player_hero_json()
    return get_belong_country(_player_hero_json)

static func get_player_belong_country_name() -> String:
    return CountryUtils.get_country_name_by_country_code(get_player_belong_country())

static func get_belong_country(_hero_json: Dictionary) -> String:
    return CommonUtils.get_value(_hero_json, "belong_country", WSCountryData.COUNTRY_NAME_ENUM.NONE)

static func get_belong_country_by_hero_uid(_hero_uid: String) -> String:
    var _hero_json: Dictionary = get_hero_json(_hero_uid)
    return get_belong_country(_hero_json)

static func get_player_banner_config() -> Dictionary:
    var _player_hero_json: Dictionary = get_player_hero_json()
    return CommonUtils.get_value(_player_hero_json, "banner_config", {})

static func save_player_banner_config(_banner_config: Dictionary) -> void :
    var _player_hero_json: Dictionary = get_player_hero_json()
    _player_hero_json.banner_config = _banner_config

static func get_unit_tree_name_by_code(_unit_tree_code: String) -> String:
    return UnitTreeConstants.UNIT_TREE_DATA.get(_unit_tree_code).name


static func unlock_country_elite_unit_tree(_country_code: String) -> void :




    var _unlock_unit_tree_code: String = WSCountryData.get_elite_unit_tree_code_by_country_code(_country_code)
    WSData.unlock_unit_tree(_unlock_unit_tree_code, true)


    GlobalMessageInterface.add_message_unlock_tree_unit(_unlock_unit_tree_code)


static func lock_country_elite_unit_tree(_country_code: String) -> void :
    var _country_unit_tree_code: String = WSCountryData.get_elite_unit_tree_code_by_country_code(_country_code)
    WSData.lock_unit_tree(_country_unit_tree_code, true)


    GlobalMessageInterface.add_message_lock_tree_unit(_country_unit_tree_code)


static func get_wages_daily(_hero_soldier_uid: String) -> float:
    if is_hero_by_uid(_hero_soldier_uid):
        var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_soldier_uid)
        if is_player_by_json(_hero_json):
            return 0.0
        else:
            return (_hero_json.level * BSSoldierConfig.WAGES_HERO_LEVEL_RATIO)
    else:
        return SoldierUtils.get_price(_hero_soldier_uid) * BSSoldierConfig.WAGES_SOLDIER_PRICE_RATIO

static func is_player_by_json(_hero_json: Dictionary) -> bool:
    return CommonUtils.get_value(_hero_json, "is_player", false)

static func is_player_by_simple_json(_simple_json: Dictionary) -> bool:
    return _simple_json.uid == get_player_hero_uid()

static func get_soldier_traits_content(_soldier_traits: Dictionary) -> String:
    var _text: = "士兵特性:\n"
    for _soldier_traits_code: String in _soldier_traits.keys():
        var _trait_content = ""
        match _soldier_traits_code:
            "ignore_panic_buff":
                _trait_content = ". 无畏 (无法被施加恐惧状态)"

        _text += _trait_content + "\n"

    return _text


static func refresh_player_world_banner() -> void :
    var _location_code_list: Array = SoldierUtils.get_owned_location_code_list(SoldierUtils.get_player_hero_uid())
    LocationUtils.refresh_banner_config(_location_code_list)

static func get_player_fief_code_list() -> Array:
    var _player_hero_json: Dictionary = get_player_hero_json()
    return CommonUtils.get_value(_player_hero_json, "fief_info", [])


static func is_player_owned_location(_location_code: String) -> bool:
    return get_player_fief_code_list().has(_location_code)


static func get_player_reputation_value_int() -> int:
    return WSData.get_player_reputation_value_int()


static func plus_player_relation_value(
    _target_hero_uid: String, 
    _relation_value_plus: float, 


    _need_update_gratitude_value_if_plus_value_is_positive: = false, 
    _relation_value_interval: = [-100, 100], 

    exclude_hero_uid_list: = []
) -> void :
    WSData.plus_hero_relation_value(
        get_player_hero_uid(), 
        _target_hero_uid, 
        _relation_value_plus, 
        _need_update_gratitude_value_if_plus_value_is_positive, 
        _relation_value_interval, 
        true, 
        exclude_hero_uid_list
    )


static func clamp_relation_value(
    _relation_value: float, 
    _relation_value_interval: Array = [-100, 100], 
) -> float:
    return clamp(_relation_value, _relation_value_interval[0], _relation_value_interval[1])

static func is_king_by_hero_uid(_hero_uid: String) -> bool:
    var _hero_json: Dictionary = get_hero_json(_hero_uid)
    return is_king(_hero_json)

static func is_king(_hero_json: Dictionary) -> bool:
    return CommonUtils.get_value(_hero_json, "is_king", false)


static func is_honorable_hero(_hero_data: Dictionary) -> bool:
    return [
        HeroConstants.INTEGRITY_LEVEL_ENUM.RIGHTEOUS, 
        HeroConstants.INTEGRITY_LEVEL_ENUM.NOBLE, 
    ].has(
        CommonUtils.get_value(_hero_data, "integrity_level", HeroConstants.INTEGRITY_LEVEL_ENUM.NEUTRAL)
    )


static func get_player_relation_value_int(_target_hero_uid: String) -> int:
    return int(get_player_relation_value(_target_hero_uid))

static func get_player_relation_value(_target_hero_uid: String) -> float:
    return WSData.get_hero_relation_value(get_player_hero_uid(), _target_hero_uid)

static func get_relation_value_info(_relation_value: int) -> Dictionary:
    var _label = "深仇"
    var _emoji_path: String = "res://resource/icon/emoji/emoji_n4.png"

    if _relation_value >= 70:
        _emoji_path = "res://resource/icon/emoji/emoji_4.png"
        _label = "崇敬"
    elif _relation_value >= 50:
        _emoji_path = "res://resource/icon/emoji/emoji_3.png"
        _label = "信赖"
    elif _relation_value >= 30:
        _emoji_path = "res://resource/icon/emoji/emoji_2.png"
        _label = "亲近"
    elif _relation_value >= 10:
        _emoji_path = "res://resource/icon/emoji/emoji_1.png"
        _label = "友善"
    elif _relation_value > -10:
        _emoji_path = "res://resource/icon/emoji/emoji_0.png"
        _label = "中立"
    elif _relation_value > -30:
        _emoji_path = "res://resource/icon/emoji/emoji_n1.png"
        _label = "戒备"
    elif _relation_value > -50:
        _emoji_path = "res://resource/icon/emoji/emoji_n2.png"
        _label = "厌恶"
    elif _relation_value > -70:
        _emoji_path = "res://resource/icon/emoji/emoji_n3.png"
        _label = "憎恨"

    return {
        "emoji_path": _emoji_path, 
        "label": _label, 
    }


static func get_player_morality_value_int() -> int:
    return int(get_player_morality_value())


static func get_player_morality_value() -> float:
    return get_player_hero_json().morality_value


static func plus_player_morality_value(
    _plus_morality_value: float
) -> void :
    WSData.plus_player_morality_value(_plus_morality_value)

static func get_reputation_value_label(_value: int) -> String:
    if _value >= 2000:
        return "名震四方"
    elif _value >= 1500:
        return "鼎鼎大名"
    elif _value >= 1000:
        return "广为流传"
    elif _value >= 600:
        return "颇有名气"
    elif _value >= 400:
        return "声名渐显"
    elif _value >= 200:
        return "初露头角"
    elif _value >= 150:
        return "偶有耳闻"
    elif _value >= 100:
        return "小有传闻"
    elif _value >= 50:
        return "鲜为人知"
    else:
        return "默默无闻"

static func get_morality_value_label(_value: int) -> String:
    if _value <= -80:
        return "罪恶滔天"
    elif _value <= -60:
        return "穷凶极恶"
    elif _value <= -40:
        return "为非作歹"
    elif _value <= -20:
        return "名声欠佳"
    elif _value <= -10:
        return "行迹可疑"
    elif _value < 10:
        return "无法揣度"
    elif _value < 20:
        return "声名尚可"
    elif _value < 40:
        return "品行端正"
    elif _value < 60:
        return "正直无私"
    elif _value < 80:
        return "德行高尚"
    else:
        return "圣洁之风"

static func get_hero_skill_level_max(_hero_uid: String, _skill_code: String) -> int:
    var _skill_max_config: Dictionary = HeroDefaultData.get_skill_max_info(_hero_uid)
    return CommonUtils.get_value(_skill_max_config, _skill_code, SkillConfig.SKILL_MAX_LEVEL)


static func is_first_meet(_hero_uid: String) -> bool:
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    return not _hero_json.has("meet_time")


static func player_is_ronin() -> bool:
    var _player_belong_country: String = get_player_belong_country()
    return _player_belong_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION

static func get_player_nickname() -> String:
    return get_nickname_by_hero_uid(get_player_hero_uid())


static func get_interval_counter_since_last_meet(_hero_uid: String) -> float:
    var _hero_json: Dictionary = get_hero_json(_hero_uid)
    if not _hero_json.has("meet_time"):
        return 1000.0

    return WSData.get_system_counter() - _hero_json.meet_time


static func is_same_with_player_country(_hero_uid: String) -> bool:
    var _belong_country: String = get_belong_country_by_hero_uid(_hero_uid)
    return _belong_country == get_player_belong_country()

static func handle_hero_is_captured_by_simlpe_json(_simple_json: Dictionary, _is_captured: bool) -> void :
    _simple_json.is_captured = _is_captured
    var _hero_json: Dictionary = get_json2(_simple_json)
    handle_hero_is_captured_by_json(_hero_json, _is_captured)

static func handle_hero_is_captured_by_json(_hero_json: Dictionary, _is_captured: bool) -> void :
    _hero_json.is_captured = _is_captured

    if _is_captured:
        _hero_json.capture_reward = {
            "ransom_amount": _compute_capture_ransom_amount(_hero_json), 

            "reward_equipment": _generate_capture_eward_equipment(_hero_json), 



            "flee_energy": _compute_hero_flee_energy(), 
        }
    else:
        _hero_json.capture_reward = {}

static func _compute_hero_flee_energy() -> int:
    return CommonUtils.random_num2(
        BSSoldierConfig.CAPTURED_HERO_FLEE_TIME_CONFIG[0], 
        BSSoldierConfig.CAPTURED_HERO_FLEE_TIME_CONFIG[1], 
    )

static func _compute_capture_ransom_amount(_hero_json: Dictionary) -> int:
    return max(
        int(
            (9800 - (200 - _hero_json.level) * 19)\
\
* CommonUtils.get_value(_hero_json, "ransom_amount_ratio", 1.0)\
\
* CommonUtils.random_float(0.8, 1.2)
        ), 
        3000
    )


static func _generate_capture_eward_equipment(_hero_json: Dictionary) -> Dictionary:
    var _prob: float = LordConfig.CAPTURED_REWARD_EQUIP_PROB

    # MOD: 江被俘虏赠送装备的概率大幅降低 (通用0.7 → 江0.08) —
    # 散华太刀等随身装备极少随俘虏赠礼流出, 主要获取途径回归战场缴获与搜刮
    # (战场缴获的掉落率调整见 GoodsUtils.random_trophy 内江专属分支)
    if _hero_json.has("uid") and _hero_json.uid == "mod_lord_hero_0002":
        _prob = 0.08

    if not CommonUtils.prob_true(_prob):
        return {}







    var _equipment_simple_json_list: Array = get_all_equipment_simple_json_list_by_json(_hero_json)
    if ArrayUtils.is_empty(_equipment_simple_json_list):
        return {}

    var _equipment_uid: String = _equipment_simple_json_list.pick_random().uid

    return {
        "uid": _equipment_uid, 

        "quality": CommonUtils.random_item_weight(LordConfig.CAPTURED_REWARD_EQUIP_QUALITY_CONFIG)
    }

static func check_is_captured(_hero_uid: String) -> bool:
    var _hero_json: Dictionary = get_hero_json(_hero_uid)
    return CommonUtils.get_value(_hero_json, "is_captured", false)

static func get_all_equipment_simple_json_list_by_json(_hero_soldier_json: Dictionary) -> Array:
    var _equipment_simple_json_list: Array = []

    var _field_list: Array = WeaponTypeConstants.EQUIPMENT_FIELD_ENUM.values()
    for _field: String in _field_list:
        if _hero_soldier_json.has(_field)\
and _hero_soldier_json[_field] != null\
and _hero_soldier_json[_field].has("uid")\
and StringUtils.is_not_empty(_hero_soldier_json[_field].uid):
            _equipment_simple_json_list.append(_hero_soldier_json[_field])

    return _equipment_simple_json_list

static func get_hero_capture_ransom_amount(_hero_uid: String) -> int:
    var _hero_json: Dictionary = get_hero_json(_hero_uid)
    if not _hero_json.has("capture_reward"):
        return 0

    if not _hero_json.capture_reward.has("ransom_amount"):
        return 0

    return _hero_json.capture_reward.ransom_amount

static func get_hero_capture_equipment_simple_json(_hero_uid: String) -> Dictionary:
    var _hero_json: Dictionary = get_hero_json(_hero_uid)

    if not _hero_json.has("capture_reward"):
        return {}

    if not _hero_json.capture_reward.has("reward_equipment"):
        return {}

    return _hero_json.capture_reward.reward_equipment

static func get_hero_capture_reward(_hero_uid: String) -> Dictionary:
    var _hero_json: Dictionary = get_hero_json(_hero_uid)
    return CommonUtils.get_value(_hero_json, "capture_reward", {})


static func limit_practise(_value: int, _practise_field: String) -> int:
    var _practise_config: = SoldierPractiseConstants.get_practise_config(_practise_field)
    return mini(_value, _practise_config.max)


# ============================================
# 盗贼好感度相关工具函数
# ============================================

# 增加玩家与盗贼的关系值
static func plus_player_robber_relation_value(
    _robber_code: String,
    _relation_value_plus: float,
    _relation_value_interval: = MWTeamConstants.ROBBER_RELATION_INTERVAL
) -> void:
    var _current_value: float = WSData.get_robber_relation(_robber_code)
    var _new_value: float = clamp(
        _current_value + _relation_value_plus,
        _relation_value_interval[0],
        _relation_value_interval[1]
    )
    WSData.save_robber_relation(_robber_code, _new_value)

    if int(_new_value) != int(_current_value):
        GlobalMessageInterface.add_robber_relation_value_change_message(
            _robber_code,
            int(_current_value),
            int(_new_value)
        )

# 获取玩家与盗贼的关系值
static func get_player_robber_relation_value(_robber_code: String) -> float:
    return WSData.get_robber_relation(_robber_code)

# 获取玩家与盗贼的关系值（整数）
static func get_player_robber_relation_value_int(_robber_code: String) -> int:
    return int(get_player_robber_relation_value(_robber_code))

# 检查玩家是否可以加入盗贼阵营（声望检查）
static func can_join_robber_faction() -> bool:
    return get_player_reputation_value_int() >= MWTeamConstants.PLAYER_JOIN_ROBBER_REPUTATION_REQUIREMENT

# 检查玩家是否已加入盗贼阵营
static func get_player_belong_robber_faction() -> bool:
    return SoldierUtils.get_player_hero_json().get("belong_robber_faction", false)

# 获取玩家加入的盗贼阵营代码
static func get_player_robber_faction_code() -> String:
    return WSData.get_player_robber_faction_code()

# 获取盗贼关系值信息（用于UI显示）
static func get_robber_relation_value_info(_relation_value: int) -> Dictionary:
    var _label = "深仇"
    var _emoji_path: String = "res://resource/icon/emoji/emoji_n4.png"

    if _relation_value >= 70:
        _emoji_path = "res://resource/icon/emoji/emoji_4.png"
        _label = "崇敬"
    elif _relation_value >= 50:
        _emoji_path = "res://resource/icon/emoji/emoji_3.png"
        _label = "信赖"
    elif _relation_value >= 30:
        _emoji_path = "res://resource/icon/emoji/emoji_2.png"
        _label = "亲近"
    elif _relation_value >= 10:
        _emoji_path = "res://resource/icon/emoji/emoji_1.png"
        _label = "友善"
    elif _relation_value > -10:
        _emoji_path = "res://resource/icon/emoji/emoji_0.png"
        _label = "中立"
    elif _relation_value > -30:
        _emoji_path = "res://resource/icon/emoji/emoji_n1.png"
        _label = "戒备"
    elif _relation_value > -50:
        _emoji_path = "res://resource/icon/emoji/emoji_n2.png"
        _label = "厌恶"
    elif _relation_value > -70:
        _emoji_path = "res://resource/icon/emoji/emoji_n3.png"
        _label = "憎恨"

    return {
        "emoji_path": _emoji_path,
        "label": _label,
    }

# 检查玩家是否可以加入特定盗贼阵营
static func can_join_specific_robber_faction(_robber_code: String) -> bool:
    if not can_join_robber_faction():
        return false

    var _relation: float = get_player_robber_relation_value(_robber_code)
    if _relation >= 25:
        return true

    return false

# 获取玩家身份标签（用于UI显示）
static func get_player_identity_label() -> String:
    var _player_hero_json: Dictionary = get_player_hero_json()

    # 检查是否加入盗贼阵营
    if _player_hero_json.get("belong_robber_faction", false):
        var _robber_code: String = WSData.get_player_robber_faction_code()
        if _robber_code != "":
            return "匪团领主"

    # 检查是否加入王国
    var _belong_country: String = _player_hero_json.get("belong_country", WSCountryData.COUNTRY_NAME_ENUM.NONE)
    if _belong_country != WSCountryData.COUNTRY_NAME_ENUM.NONE and \
       _belong_country != WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
        return CountryUtils.get_country_name_by_country_code(_belong_country) + "臣民"

    return "无势力"
