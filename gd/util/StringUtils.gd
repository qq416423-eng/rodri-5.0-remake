class_name StringUtils

static func is_empty(obj) -> bool:
    if obj == null or obj == "":
        return true

    return false

static func is_not_empty(obj) -> bool:
    return not is_empty(obj)

static func equals(str1, str2) -> bool:
    if str1 == null or str2 == null:
        return false

    if str1 == str2:
        return true

    return false

static func substring(_str: String, _start, _end) -> String:
    return _str.substr(_start, _end - _start)

static func substringEnd(_str: String, _start_index) -> String:
    return substring(_str, _start_index, _str.length())


static func substringStart(_str: String, _end_index = 0) -> String:
    return substring(_str, 0, _end_index)

static func replace(_str: String, replace_str_list: Array, _replace_prefix: String = ""):
    for _index in range(replace_str_list.size()):
        var _keyword = _replace_prefix + "{" + str(_index) + "}"
        _str = _str.replace(_keyword, str(replace_str_list[_index]))

    return _str

static func get_percent_str(_float: float) -> String:
    return str(int(_float * 100)) + "%"

static func line_feed(_str: String, _count: int) -> String:
    var _new_str = ""
    while (_str.length() > _count):
        _new_str += substring(_str, 0, _count)
        _new_str += "\n"
        _str = substringEnd(_str, _count)

    _new_str += _str

    return _new_str


static func is_positive_integer(_str: String) -> bool:
    return _str.is_valid_int() and int(_str) > 0
