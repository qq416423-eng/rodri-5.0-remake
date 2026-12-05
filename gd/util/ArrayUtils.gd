class_name ArrayUtils

static func is_empty(list) -> bool:
    if list == null or list.size() == 0:
        return true

    return false

static func is_not_empty(list) -> bool:
    return not is_empty(list)

static func init(_size: int) -> Array:
    var _result = []
    for _index in range(_size):
        _result.append(null)

    return _result


static func random_ele(_list):
    if ArrayUtils.is_empty(_list):
        return null

    return _list.pick_random()










static func distinct(_list: Array):
    var _dic = {}
    for _item in _list:
        _dic[_item] = 1

    return _dic.keys()

static func remove_random(_array: Array, _count: int) -> void :
    if _count <= 0:
        return

    if ArrayUtils.is_empty(_array):
        return

    if _array.size() <= _count:
        _array.clear()
        return

    for _index in range(_count):
        _array.erase(_array.pick_random())

static func random_ele_list(_list: Array, _count: int) -> Array:
    if ArrayUtils.is_empty(_list) or _count <= 0:
        return []

    if _list.size() <= _count:
        return _list

    var _temp_index_dic = {}
    while (_temp_index_dic.size() < _count):
        var _random_index = CommonUtils.random_num(_list.size() - 1)
        _temp_index_dic[_random_index] = 0

    var _result = []
    for _index in _temp_index_dic.keys():
        _result.append(_list[_index])

    return _result

static func get_total(_num_list: Array):
    return _num_list.reduce( func(_a, _b): return _a + _b)

static func remove_ele(_origin_list: Array, _remove_ele_list: Array) -> void :
    for _ele in _remove_ele_list:
        _origin_list.erase(_ele)


static func split_evenly(_list: Array, _split_count: int) -> Array:
    var _result: Array = []
    if _split_count <= 0:
        return _result

    var n: = _list.size()
    if n == 0:
        return _result

    var base_size: = n / _split_count
    var remainder: = n % _split_count

    var start: = 0
    for i in range(_split_count):
        var group_size: = int(base_size)
        if i < remainder:
            group_size += 1
        var end: = start + group_size
        _result.append(_list.slice(start, end))
        start = end

    return _result

static func append_to_new_list(
    _list1: Array, 
    _list2: Array
) -> Array:
    var _result: = []
    if is_not_empty(_list1):
        _result.append_array(_list1)

    if is_not_empty(_list2):
        _result.append_array(_list2)

    return _result
