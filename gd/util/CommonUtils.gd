class_name CommonUtils

static func random_num(maxNum: int) -> int:

    return random_num2(0, maxNum)

static func random_num2(minNum: int, maxNum: int) -> int:
    if maxNum <= minNum:
        return minNum

    return randi_range(minNum, maxNum)

static func random_count(_total: int, _prob: float) -> int:
    if _prob <= 0:
        return 0
    else:
        var _count = 0
        for _index in range(_total):
            if CommonUtils.prob_true(_prob):
                _count += 1

        return _count

static func random_float(_float: float, _float2: float) -> float:
    return randf_range(_float, _float2)

static func random_float2(_float_list: Array) -> float:
    return random_float(_float_list[0], _float_list[1])


static func counter_is_true(_counter: int, _interval: int):



    return _counter % _interval == 0


static func not_in_scope(_node, _node2, _check_distance):
    return not in_scope(_node, _node2, _check_distance)


static func in_scope(_node, _node2, _check_distance: int):
    if _node.global_position.distance_squared_to(_node2.global_position) < _check_distance * _check_distance:
        return true

    return false

static func get_distance_square(_node, _node2):
    return _node.global_position.distance_squared_to(_node2.global_position)

static func get_distance(_vector: Vector2, _vector2: Vector2) -> float:
    return _vector.distance_to(_vector2)

static func get_distance_square2(_vector: Vector2, _vector2: Vector2):
    return _vector.distance_squared_to(_vector2)

static func get_value(_json, _field_name: String, _default_value):
    if _json == null or not _json.has(_field_name):
        return _default_value

    return _json.get(_field_name)

static func get_value2(_json, _field_name, _field_name2, _default_value):
    return get_value(get_value(_json, _field_name, null), _field_name2, _default_value)

static func get_value_sum(_json_list, _field_name):
    var _result = 0
    for _json in _json_list:
        if _json != null and _json.has(_field_name):
            _result += _json.get(_field_name)

    return _result


static func set_default_value(_json: Dictionary, _field_name: String, _default_value):
    if _json.has(_field_name):
        return

    _json[_field_name] = _default_value


# 性能优化: 贴图缓存字典
# 只缓存 res:// 路径(打包资源不变, 可安全复用);
# user:// 自定义贴图可能被玩家运行时替换, 不缓存以保持即时生效
static var _texture_cache: = {}


static func update_texture(_node, _weapon_json, _field_name = "t_path"):
    var _path = "res://resource/bs/soldierPart/empty.png"
    if _weapon_json != null and _weapon_json.has(_field_name):
        _path = _weapon_json.get(_field_name)
    # 支持自定义贴图路径
    if _weapon_json != null and _weapon_json.has("rodri_texture_path") and StringUtils.is_not_empty(str(_weapon_json.get("rodri_texture_path"))):
        _path = str(_weapon_json.get("rodri_texture_path"))

    _node.texture = _load_texture_cached(_path)
    if _weapon_json != null and _weapon_json.has("color"):


        update_self_color(_node, _weapon_json.color)
    else:

        update_self_color(_node, Color(1, 1, 1, 1))


static func update_texture2(_node, _path: String):
    _node.texture = _load_texture_cached(_path)


static func update_texture3(_node, _texture2d: Texture2D):
    _node.texture = _texture2d


# 带缓存的贴图加载: res:// 走缓存, 其余(user:///绝对路径)每次现读
static func _load_texture_cached(_path: String):
    if _path.begins_with("res://") and _texture_cache.has(_path):
        return _texture_cache[_path]
    var _texture = _load_texture(_path)
    if _path.begins_with("res://") and _texture != null:
        _texture_cache[_path] = _texture
    return _texture


# 性能优化(对象池配套): 池化节点复用时按需换父节点——
# 池中节点仍挂在上一任父节点下(回池不做remove_child, 规避回调上下文改树的崩溃风险),
# 复用给新主人时先从旧父节点摘除再挂载; 新节点(无父)直接挂载; 父节点相同则不动。
# 与 Flyer 池的 add_flyer 重挂载逻辑同源(该模式已在物理回调上下文生产验证)
static func reparent_if_needed(_node: Node, _new_parent: Node) -> void:
    var _old_parent = _node.get_parent()
    if _old_parent == _new_parent:
        return
    if _old_parent != null:
        _old_parent.remove_child(_node)
    _new_parent.add_child(_node)


# 性能优化(对象池中转站): 部分池化脚本(如DamageLabel)没有class_name注册,
# 其他脚本直接"点名"调用其静态方法会在打包游戏里解析失败(Identifier未声明),
# 导致引用它的战斗场景脚本整体编译失败——进战斗只剩灰屏。
# 因此所有对象池统一经本类(原版全局类, 打包缓存必定收录)中转, 按字符串键存取。
# 语义与原 static 池完全一致: 取用时跳过已失效节点, 池空则实例化
static var _node_pools: Dictionary = {}

static func node_pool_get(_pool_key: String, _prefab):
    var _pool: Array = _node_pools.get(_pool_key, [])
    while _pool.size() > 0:
        var _instance = _pool.pop_back()
        if is_instance_valid(_instance):
            _node_pools[_pool_key] = _pool
            return _instance
    _node_pools[_pool_key] = _pool
    return _prefab.instantiate()

static func node_pool_release(_pool_key: String, _node) -> void:
    var _pool: Array = _node_pools.get(_pool_key, [])
    _pool.append(_node)
    _node_pools[_pool_key] = _pool

static func node_pool_clear(_pool_key: String) -> void:
    var _pool: Array = _node_pools.get(_pool_key, [])
    for _node in _pool:
        if is_instance_valid(_node):
            _node.queue_free()
    _node_pools[_pool_key] = []


# 优先用 Image.load() 直接读 PNG，失败回退 load() (CTEX)
static func _load_texture(_path: String):
    if StringUtils.is_empty(_path):
        return null
    # 性能: res:// 优先用引擎的导入资源，不再每次现读 PNG 解码。
    # 实测(无头、直接跑工程目录)同一张 1280x768 精灵图: 现读解码 13.4 毫秒，导入资源 1.6~2.0 毫秒，
    # 该图两种方式解码后的像素逐字节一致。正式安装包不带 PNG 源文件，两种写法结果相同。
    # 导入资源不是贴图或没导入过的文件，再退回原来的现读 PNG，行为不变。
    if _path.begins_with("res://"):
        var _imported: Resource = load(_path)
        if _imported is Texture2D:
            return _imported
        var _raw := Image.new()
        if _raw.load(_path) == OK:
            return ImageTexture.create_from_image(_raw)
        return _imported
    # user:// 或绝对路径：直接用 Image.load()
    if _path.begins_with("user://") or _path.begins_with("/") or _path.find(":/") >= 0:
        var _img := Image.new()
        if _img.load(_path) == OK:
            return ImageTexture.create_from_image(_img)
    return load(_path)

static func update_color(_node, _color: Color):
    _node.modulate = _color

static func update_color_a(_node, _a: float):
    _node.modulate.a = _a

static func update_self_color(_node, _color: Color):
    _node.self_modulate = _color


static func cover_json(_cover_json, _origin_json, _exclude_field_list = []) -> Dictionary:
    if _origin_json == null:
        _origin_json = {}

    for _key in _cover_json.keys():
        if _exclude_field_list.has(_key):
            continue

        _origin_json[_key] = _cover_json.get(_key)

    return _origin_json




static func get_section_value(_value_section: Array, _assist_section: Array, _value):
    var _temp_scale = (_value_section[0] - _value_section[1]) * 1.0 / (_assist_section[0] - _assist_section[1])
    return _value_section[0] + (_value - _assist_section[0]) * _temp_scale


static func random_position(_start_position: Vector2, _end_position: Vector2):
    return Vector2(randf_range(_start_position.x, _end_position.x), randf_range(_start_position.y, _end_position.y))


static func prob_true(_prob: float) -> bool:
    if _prob < 0.0001:
        return false

    var _random_num = randi() % 10000
    if _random_num < _prob * 10000:
        return true

    return false


static func group_by(_json_list: Array, _field: String) -> Dictionary:
    var _result = {}
    for _item_json in _json_list:
        if _result.has(_item_json.get(_field)):
            _result[_item_json.get(_field)].append(_item_json)
        else:
            _result[_item_json.get(_field)] = [_item_json]

    return _result

static func set_text(
    _node: Label, _text, _color = null
) -> void :

    _node.set_text(str(_text))
    if _color != null:
        _node.modulate = _color

static func update_text(
    _node: Label, _text, _color = null
) -> void :
    set_text(_node, _text, _color)


static func camel_to_underscore(_input_string: String) -> String:
    var _output_string = ""

    for _char in _input_string:
        if _char.to_upper() == _char:
            if _output_string != "":
                _output_string += "_"
            _output_string += _char.to_lower()
        else:
            _output_string += _char

    return _output_string


static func clear_node(_node):
    for _child in _node.get_children():
        delete_node(_child)

static func delete_node(_node):
    _node.hide()
    _node.queue_free()


static func get_limit_increment(_current, _max, _increment):
    if _increment < 0:
        return _increment

    if _current > _max:
        _increment = 0
    elif _current > _max * 0.875:
        _increment = _increment / 10.0
    elif _current > _max * 0.75:
        _increment = _increment / 6.0
    elif _current > _max * 0.5:
        _increment = _increment / 3
    elif _current > _max * 0.25:
        _increment = _increment / 1.5

    return _increment



static func get_random_index_list(_total, _take_num) -> Array:
    var _store_index_list: = []
    for _index in range(_total):
        _store_index_list.append(_index)

    if _total <= _take_num:
        return _store_index_list

    if _take_num > _total / 2:

        for _index in range(_total - _take_num):
            _store_index_list.remove_at(CommonUtils.random_num(_store_index_list.size() - 1))

        return _store_index_list
    else:

        var _result = []
        for _index in _take_num:
            var _item = _store_index_list.pick_random()
            _store_index_list.erase(_item)
            _result.append(_item)

        return _result

static func generate_uuid(_prefix: String) -> String:

    return _prefix + str(get_system_timestamp()) + "_" + str(random_num(1000000))


static func get_nearest_point(_point_list: Array[Vector2], refer_point: Vector2) -> Vector2:
    var _min_distance_square = CommonConstants.INT_MAX
    var _result_point = null

    for _point in _point_list:
        var _distance_square = CommonUtils.get_distance_square2(_point, refer_point)
        if _distance_square < _min_distance_square:
            _result_point = _point
            _min_distance_square = _distance_square

    return _result_point


static func get_ratio_list(_count: int, _dif_mult: float) -> Array[float]:
    var _temp_mult: = 1.0
    var _total_mult: = 1.0
    if _count == 1:
        return [_total_mult]

    for _index in range(_count - 1):
        _temp_mult *= _dif_mult
        _total_mult += _temp_mult

    var _base: float = 1.0 / _total_mult
    var _result: Array[float] = [_base]

    for _index in range(_count - 1):
        _base *= _dif_mult
        _result.push_front(_base)

    return _result

static func format_float(_float: float, _num: int) -> float:
    var _temp_num: = pow(10, _num)
    return int(_float * _temp_num) / _temp_num

static func num_to_str(_num, _need_symbol: bool) -> String:
    if not _need_symbol:
        return str(_num)

    if _num >= 0:
        return "+" + num_to_str(_num, false)
    else:
        return num_to_str(_num, false)


static func get_opposite_direction(_direction):
    if _direction == CommonConstants.DIRECTION_ENUM.LEFT:
        return CommonConstants.DIRECTION_ENUM.RIGHT
    else:
        return CommonConstants.DIRECTION_ENUM.LEFT



static func random_item_weight(_weight_config: Dictionary):
    var total = 0

    for _value: int in _weight_config.values():
        total += _value

    var _random_num = CommonUtils.random_num2(1, total)
    var _current_num = 0
    for _key in _weight_config.keys():
        _current_num += _weight_config.get(_key)
        if _random_num <= _current_num:
            return _key

    return _weight_config.keys()[0]


static func get_vague_num_str(_count: int) -> String:
    var _temp_count = (_count / 10) * 10
    if _temp_count == 0:
        _temp_count = 1

    return str(_temp_count) + "+"

static func random_enum(_enum) -> int:

    return random_num(_enum.size() - 1)

static func is_not_null(_node) -> bool:
    return is_instance_valid(_node) and not _node.is_queued_for_deletion()

static func is_null(_node) -> bool:
    return not is_not_null(_node)


static func get_system_timestamp() -> int:
    return int(Time.get_unix_time_from_system() * 1000)

static func timestamp_to_string(_timestamp: int, _show_seconds: = true) -> String:
    var bias: int = Time.get_time_zone_from_system().bias
    _timestamp /= 1000
    _timestamp += bias * 60

    var _time_str: String = Time.get_datetime_string_from_unix_time(_timestamp, true)
    if _show_seconds:
        return _time_str
    else:
        return StringUtils.substringStart(_time_str, _time_str.length() - 3)

static func get_children_not_null(_parent_node: Node) -> Array:
    var _node_list: = []
    for _node in _parent_node.get_children():
        if is_not_null(_node):
            _node_list.append(_node)

    return _node_list


static func platform_is_mobile() -> bool:
    return GameConfig.PLATFORM == CommonConstants.PLATFORM_ENUM.MOBILE

static func platform_is_pc() -> bool:
    return GameConfig.PLATFORM == CommonConstants.PLATFORM_ENUM.PC

static func get_json_field(_json: Dictionary, _field_list: Array, _default_value):
    var _result = _default_value

    var temp_json = _json
    for _field: String in _field_list:
        if temp_json.has(_field):
            temp_json = temp_json.get(_field)
        else:
            return _result

    return temp_json



static func split_equal_num(_total: int, _part_count: int) -> Array:
    var _result: = []

    if _part_count > _total:
        _part_count = _total

    var _average_int = _total / _part_count
    for _index in range(_part_count):
        _result.append(_average_int)

    var _remainder = _total % _part_count

    for _index in range(_remainder):
        _result[_index] += 1

    return _result

static func load(_path: String) -> Resource:





    return load(_path)

static func load_gd(_path: String):
    var _node = load(_path)
    if CommonUtils.is_null(_node):
        return null

    return _node.new()

static func random_by_weight(_ele_list: Array, _weight_field: = "weight") -> Dictionary:
    var _total = 0
    for _ele_dic: Dictionary in _ele_list:
        _total += _ele_dic[_weight_field]

    var _random_num = CommonUtils.random_num2(1, _total)
    var _current_num = 0
    for _ele_dic: Dictionary in _ele_list:
        _current_num += _ele_dic[_weight_field]
        if _random_num <= _current_num:
            return _ele_dic

    return _ele_list[0]

static func get_node_list_active_first(_node_list: Array):
    for _node in _node_list:
        if CommonUtils.is_not_null(_node):
            return _node

    return null

static func get_center_position(_node_list: Array) -> Vector2:
    var _total_vector: Vector2 = Vector2.ZERO
    if ArrayUtils.is_empty(_node_list):
        return _total_vector

    for _node in _node_list:
        _total_vector += _node.global_position

    return _total_vector / _node_list.size()

static func get_direction_enum_by_vector(_vector: Vector2) -> CommonConstants.DIRECTION_ENUM:
    if _vector.x >= 0:
        return CommonConstants.DIRECTION_ENUM.RIGHT
    else:
        return CommonConstants.DIRECTION_ENUM.LEFT
