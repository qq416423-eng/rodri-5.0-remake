class_name FoodUtils extends Node

static func get_food_morale_info(_goods: Array):

    var _food_list_info: Dictionary = get_food_list_info(_goods)
    var _staple_food_morale_info: Dictionary = _get_food_morale_info(_food_list_info.staple)
    var _accompaniment_food_morale_info: Dictionary = _get_food_morale_info(_food_list_info.accompaniment)

    var _food_consumption_total: int = _get_food_consumption_total(_food_list_info.collect)


    var _food_variety_morale = _food_list_info.collect.size()

    return {
        "food_stock_value": _food_consumption_total / 100, 
        "food_morale_staple_1": _staple_food_morale_info.food_morale_1, 
        "food_morale_staple_2": _staple_food_morale_info.food_morale_2, 
        "food_morale_staple_3": _staple_food_morale_info.food_morale_3, 
        "food_morale_accompaniment_1": _accompaniment_food_morale_info.food_morale_1, 
        "food_morale_accompaniment_2": _accompaniment_food_morale_info.food_morale_2, 
        "food_morale_accompaniment_3": _accompaniment_food_morale_info.food_morale_3, 
        "food_variety_morale": _food_variety_morale
    }


static func _get_food_consumption_total(_goods_list: Array) -> int:
    var _result: int = 0
    for _goods_json in _goods_list:
        if _goods_json.has("detail"):
            for _detail in _goods_json.detail:
                if _detail.has("consumption"):
                    _result += _detail.consumption

    return _result

static func _get_food_morale_info(food_list: Array) -> Dictionary:
    if ArrayUtils.is_empty(food_list):
        return {
            "food_morale_1": 0.0, 
            "food_morale_2": 0.0, 
            "food_morale_3": 0.0, 
        }

    var _group_by_morale_dic: Dictionary = _group_by_morale(food_list)
    return {
        "food_morale_1": _get_food_morale(_group_by_morale_dic, _get_food_consume_way_ratio(FoodConstants.FOOD_CONSUME_TYPE_ENUM.FRUGALNESS)), 
        "food_morale_2": _get_food_morale(_group_by_morale_dic, _get_food_consume_way_ratio(FoodConstants.FOOD_CONSUME_TYPE_ENUM.COMMON)), 
        "food_morale_3": _get_food_morale(_group_by_morale_dic, _get_food_consume_way_ratio(FoodConstants.FOOD_CONSUME_TYPE_ENUM.LUXURIOUS)), 
    }

static func _get_food_consume_way_ratio(_food_consume_type_enum: String) -> float:
    return FoodConstants.FOOD_CONSUME_TYPE_ENUM_CONFIG.get(_food_consume_type_enum).ratio

static func _get_food_morale(_group_by_morale: Dictionary, _dif_mult: float) -> float:
    var _result: = 0.0
    var _keys: Array = _group_by_morale.keys()
    var _ratio_list: Array[float] = CommonUtils.get_ratio_list(_keys.size(), _dif_mult)
    for _index in range(_ratio_list.size()):
        _result += _keys[_index] * _ratio_list[_index]

    return _result

static func _group_by_morale(_food_list: Array) -> Dictionary:
    var _result: = {}
    for _item_json: Dictionary in _food_list:
        var _json = GoodsUtils.get_json_by_simple_json(_item_json.item)
        if not _result.has(_json.morale_impact):
            _result[_json.morale_impact] = [_item_json]
        else:
            _result[_json.morale_impact].append(_item_json)


    var _key_list_sort: = _result.keys()
    _key_list_sort.sort()

    var _new_result: = {}
    for _index in range(_key_list_sort.size()):
        _new_result[_key_list_sort[_index]] = _result.get(_key_list_sort[_index])

    return _new_result


static func get_food_list_info(_goods: Array) -> Dictionary:
    var _staple_list: = []
    var _accompaniment_list: = []
    for goods_item_json: Dictionary in _goods:
        var _stype = WeaponTypeConstants.get_stype(goods_item_json.item.uid)
        if _stype != "food":
            continue

        var _food_json = GoodsUtils.get_json_by_simple_json(goods_item_json.item)
        if not (_food_json.has("edible") and _food_json.edible):
            continue

        match _food_json.food_type:
            FoodConstants.FOOD_TYPE_ENUM.STAPLE:
                _staple_list.append(goods_item_json)
            FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT:
                _accompaniment_list.append(goods_item_json)

    var _collect_array: = []
    _collect_array.append_array(_staple_list)
    _collect_array.append_array(_accompaniment_list)

    return {
        "staple": _staple_list, 
        "accompaniment": _accompaniment_list, 
        "collect": _collect_array, 
    }


static func get_detail(_uid: String) -> Dictionary:
    var _json = GoodsUtils.get_json_by_uid(_uid)
    return {
        "shelf_life": _json.shelf_life, 
        "consumption": _json.consumption_total, 
    }


static func replace_food_detail_data(_goods: Array) -> void :
    var _edible_food_list: Array = FoodUtils.get_food_list_info(_goods).collect
    for _edible_food: Dictionary in _edible_food_list:
        if _edible_food.has("detail"):
            if _edible_food.detail.size() == _edible_food.count:
                continue

            var _detail_item_json = null
            # 验证2 修复: 原来条件是 detail.size() != count。count < 0 时 size 永远追不上 count，
            # pop_front 到空后 0 > -1 仍成立，死循环卡死游戏。改成目标条数 max(count, 0)：
            # count >= 0 时与原来逐字等价，只有 count < 0 的脏数据会直接清空 detail 后退出。
            var _target_detail_size: int = maxi(_edible_food.count, 0)
            while (_edible_food.detail.size() != _target_detail_size):
                if _edible_food.detail.size() > _target_detail_size:
                    _edible_food.detail.pop_front()
                else:
                    if _detail_item_json == null:
                        _detail_item_json = FoodUtils.get_detail(_edible_food.item.uid)

                    _edible_food.detail.append(_detail_item_json.duplicate(true))
        else:
            var _detail_item_json = FoodUtils.get_detail(_edible_food.item.uid)
            var _detail: = []
            for _index in range(_edible_food.count):
                _detail.append(_detail_item_json.duplicate(true))

            _edible_food["detail"] = _detail




# 玩家背包按每件食物的百分之一粮计量，分队按粮点消耗。保留原物品和保质期，
# 归队时先还原未吃完的拨粮，不能把半件食物补成一整件。
static func take_squad_rations(_goods: Array, _squad: Dictionary, _points: float) -> float:
    var _left := maxi(roundi(_points * 100.0), 0)
    var _taken := 0
    var _portions: Array = []
    if _left > 0:
        replace_food_detail_data(_goods)
    for _stack: Dictionary in get_food_list_info(_goods).collect:
        if _left <= 0:
            break
        var _details: Array = _stack.get("detail", [])
        for _i in range(_details.size() - 1, -1, -1):
            if _left <= 0:
                break
            var _detail: Dictionary = _details[_i]
            var _amount := mini(int(_detail.get("consumption", 0)), _left)
            if _amount <= 0:
                continue
            var _part := _detail.duplicate(true)
            _part["consumption"] = _amount
            _portions.append({"item": _stack.item.duplicate(true), "detail": _part})
            _detail.consumption -= _amount
            if _detail.consumption == 0:
                _details.remove_at(_i)
                _stack.count -= 1
            _left -= _amount
            _taken += _amount
        if _stack.count == 0:
            _goods.erase(_stack)
    if not _portions.is_empty():
        _squad["p1c_rations"] = _portions
    return _taken / 100.0


static func _put_ration(_goods: Array, _item: Dictionary, _detail: Dictionary) -> void:
    var _stack = GoodsUtils.find_goods_json_equals(_goods, _item)
    if _stack == null:
        _stack = {"item": _item, "count": 0, "detail": []}
        _goods.append(_stack)
    var _full := int(get_detail(_item.uid).consumption)
    if int(_detail.consumption) < _full:
        for _existing in _stack.detail:
            if _existing.shelf_life != _detail.shelf_life:
                continue
            var _space := maxi(_full - int(_existing.consumption), 0)
            var _fill := mini(_space, int(_detail.consumption))
            _existing.consumption += _fill
            _detail.consumption -= _fill
            if _detail.consumption == 0:
                return
    _stack.detail.append(_detail)
    _stack.count += 1


static func return_squad_rations(_goods: Array, _squad: Dictionary, _points: float) -> void:
    var _left := maxi(roundi(_points * 100.0), 0)
    if _left > 0:
        replace_food_detail_data(_goods)
    # 先吃出发时的粮，后买的面包在最后。没有明细的旧档余额也按黑面包折回。
    var _parts: Array = _squad.get("p1c_rations", [])
    var _bread := mini(_left, int(_squad.get("p1c_bread_units", 0)) * int(get_detail(EconomyMarketBgConstants.GOODS_BREAD).consumption))
    for _i in range(_parts.size() - 1, -1, -1):
        if _left <= _bread:
            break
        var _part: Dictionary = _parts[_i]
        var _detail: Dictionary = _part.detail
        _detail.consumption = mini(int(_detail.consumption), _left - _bread)
        _left -= int(_detail.consumption)
        _put_ration(_goods, _part.item, _detail)
    while _left > 0:
        var _detail := get_detail(EconomyMarketBgConstants.GOODS_BREAD)
        _detail.consumption = mini(int(_detail.consumption), _left)
        _left -= int(_detail.consumption)
        _put_ration(_goods, {"uid": EconomyMarketBgConstants.GOODS_BREAD}, _detail)
    _squad.erase("p1c_rations")
    _squad.erase("p1c_bread_units")


static func handle_food_consume_alteration(
    _goods_list: Array, _days: float, 
    _food_consume_type: String, nop: int
) -> bool:

    var edible_food_list_dic: Dictionary = get_food_list_info(_goods_list)
    var _staple_food_list: Array = edible_food_list_dic.staple
    var _accompaniment_food_list: Array = edible_food_list_dic.accompaniment
    if ArrayUtils.is_empty(_staple_food_list) and ArrayUtils.is_empty(_accompaniment_food_list):
        return true


    _handle_food_consume(
        _staple_food_list, _days, 
        _food_consume_type, nop
    )

    _handle_food_consume(
        _accompaniment_food_list, _days, 
        _food_consume_type, nop
    )


    var _edible_food_list: Array = edible_food_list_dic.collect



    if GameConfig.ENABLE_FOOD_EXPIRY:
        for _food_json in _edible_food_list:
            var _json = GoodsUtils.get_json_by_uid(_food_json.item.uid)
            if _json.shelf_life == -1:

                continue

            if _food_json.count <= 0:
                continue


            for _index in range(_food_json.detail.size() - 1, -1, -1):
                var _detail_item_json = _food_json.detail[_index]
                _detail_item_json.shelf_life -= _days
                if _detail_item_json.shelf_life <= 0.0:

                    _food_json.count -= 1

                    _food_json.detail.remove_at(_index)




                    if not GlobalPlayerConfig.is_auto_discard_expired_food:
                        GoodsUtils.add_goods(_goods_list, _json.expired_food, 1)



    _goods_list = GoodsUtils.organize_goods(_goods_list)
    WSData.save_my_goods(_goods_list)

    _edible_food_list = get_food_list_info(_goods_list).collect
    if ArrayUtils.is_empty(_edible_food_list):
        return true

    return false


static func _handle_food_consume(
    _food_list: Array, _days: float, 
    _food_consume_type: String, nop: int
):
    var _group_by_morale_dic: Dictionary = _group_by_morale(_food_list)

    var _ratio_list: Array = CommonUtils.get_ratio_list(_group_by_morale_dic.keys().size(), _get_food_consume_way_ratio(_food_consume_type))
    var _consume_total: int = _get_consume_total(nop, _days)

    _food_consume(_group_by_morale_dic, _ratio_list, _consume_total)

static func _get_consume_total(_nop: int, _days: float) -> int:
    return int(_nop * _days * FoodConfig.CONSUME_RATIO_CONFIG)


static func _food_consume(
    _group_by_morale_dic: Dictionary, 
    _ratio_list: Array, 
    _consume_total: int):
    for _index in _group_by_morale_dic.values().size():
        var _consume = int(_consume_total * _ratio_list[_index])
        var _foods_list: Array = _group_by_morale_dic.values()[_index]
        _food_consume2(_foods_list, _consume)


static func _food_consume2(_food_list: Array, _consume: int):
    _food_list.shuffle()
    for _food_json: Dictionary in _food_list:
        for _index in range(_food_json.detail.size() - 1, -1, -1):
            var _detail_item = _food_json.detail[_index]
            if _detail_item.consumption > _consume:
                _detail_item.consumption -= _consume
                return
            else:
                _consume -= _detail_item.consumption
                _food_json.detail.remove_at(_index)
                _food_json.count -= 1
