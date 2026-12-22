# 经营支柱 M2: 行商 1.0 —— 特产行情展示 + 临时价格修正
#
# 规则：
#   - 计时只用 WSData.system_counter，不新建 Timer
#   - 临时价格修正放在 WSData.economy_data["price_modifiers"]，随 get_save_data() / load_save_data() 存取，
#     缺字段给默认值（老存档没有这个键就是空数组）
#   - 行情只用现有数据算：据点的 specialty_grocery（特产表）和 goods_grocery（货架）。
#     consumption_goods / excess_goods 是整个据点的汇总数字，不是按商品分开的，这里不用它们
#   - 不碰钱；这里只算价格比例和显示用的价格
#
# 价格比例的折扣公式只有一份：GlobalTempData.compute_commodity_discount_ratio()
# （特产折扣 + 库存压价，最低 GoodsConfig.COMMODITY_MIN_DISCOUNT）。
# GlobalTempData.get_commodity_price_ratio() 用它算「当前据点」，本文件用它算「别的据点」。
class_name EconomyPriceUtils


# ------------------------------------------------------------------ 临时价格修正（存档数据）

# 全部修正记录（含已到期还没清掉的）。老存档没有这个键时补一个空数组。
static func get_price_modifiers() -> Array:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyConstants.FIELD_PRICE_MODIFIERS) is Array):
        _data[EconomyConstants.FIELD_PRICE_MODIFIERS] = []
    return _data[EconomyConstants.FIELD_PRICE_MODIFIERS]


# 某个据点某个商品现在生效的修正系数。没有记录或已经到期，返回 1.0（不影响价格）。
# 到期判断：当前世界天数 >= 到期天数 就算到期（到期当天不再生效）。
static func get_temp_price_modifier_ratio(_location_code: String, _goods_uid: String) -> float:
    if StringUtils.is_empty(_location_code) or StringUtils.is_empty(_goods_uid):
        return 1.0

    var _today: int = int(WSData.get_system_counter())
    for _item in get_price_modifiers():
        if not _is_usable_record(_item, _today):
            continue
        if str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION, "")) != _location_code:
            continue
        if str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_GOODS, "")) != _goods_uid:
            continue
        return float(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_RATIO, 1.0))

    return 1.0


# 一条记录现在能不能用：必须是字典、没到期、系数是正数。
# 存档里的坏数据（不是字典、缺字段、系数是 0 或 NaN）在这里被拦掉，不会影响价格。
static func _is_usable_record(_item, _today: int) -> bool:
    if not (_item is Dictionary):
        return false
    if int(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_EXPIRE_DAY, 0)) <= _today:
        return false
    var _ratio: float = float(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_RATIO, 1.0))
    if is_nan(_ratio) or is_inf(_ratio) or _ratio <= 0.0:
        return false
    return true


# 某个据点某个商品现在生效的那条修正记录（没有或已到期返回空字典）。界面显示「还剩几天」用。
static func get_temp_price_modifier_record(_location_code: String, _goods_uid: String) -> Dictionary:
    if StringUtils.is_empty(_location_code) or StringUtils.is_empty(_goods_uid):
        return {}

    var _today: int = int(WSData.get_system_counter())
    for _item in get_price_modifiers():
        if not _is_usable_record(_item, _today):
            continue
        if str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION, "")) != _location_code:
            continue
        if str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_GOODS, "")) != _goods_uid:
            continue
        return _item.duplicate(true)

    return {}


# 把修正系数乘到价格比例上。GlobalTempData.get_commodity_price_ratio() 在最后调这个。
# 乘完夹回最低折扣（GoodsConfig.COMMODITY_MIN_DISCOUNT）：修正后价格也不能低于底价。
# 不带修正时原公式本来就有这个底线，所以夹值对没有修正的价格没有影响。
static func apply_temp_price_modifier(_location_code: String, _goods_uid: String, _price_ratio: float) -> float:
    var _bg_ratio: float = EconomyMarketBgUtils.get_price_bridge_ratio(_location_code, _goods_uid)
    var _result: float = _price_ratio * get_temp_price_modifier_ratio(_location_code, _goods_uid) * _bg_ratio
    return maxf(_result, GoodsConfig.COMMODITY_MIN_DISCOUNT)


# 加一条临时价格修正。返回是否成功。
#   _ratio          价格系数：1.3 = 涨 30%，0.8 = 跌 20%。超出配置范围会被夹回区间
#   _duration_days  持续天数：从今天起，到期天数 = 今天 + 持续天数（到期当天不再生效）
# 同一个据点同一个商品只留一条，新加的覆盖旧的。
static func add_price_modifier(
    _location_code: String, _goods_uid: String, _ratio: float,
    _duration_days: int, _reason: String = ""
) -> bool:
    if StringUtils.is_empty(_location_code) or StringUtils.is_empty(_goods_uid):
        return false
    if is_nan(_ratio) or is_inf(_ratio):
        return false
    if _duration_days <= 0:
        return false

    var _clamped_ratio: float = clampf(
        _ratio, EconomyConfig.PRICE_MODIFIER_MIN_RATIO, EconomyConfig.PRICE_MODIFIER_MAX_RATIO
    )
    var _record: Dictionary = {
        EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION: _location_code,
        EconomyConstants.PRICE_MODIFIER_FIELD_GOODS: _goods_uid,
        EconomyConstants.PRICE_MODIFIER_FIELD_RATIO: _clamped_ratio,
        EconomyConstants.PRICE_MODIFIER_FIELD_EXPIRE_DAY: int(WSData.get_system_counter()) + _duration_days,
        EconomyConstants.PRICE_MODIFIER_FIELD_REASON: _reason,
    }

    var _list: Array = get_price_modifiers()
    for _index in range(_list.size() - 1, -1, -1):
        var _item = _list[_index]
        if not (_item is Dictionary):
            continue
        if str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION, "")) == _location_code \
                and str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_GOODS, "")) == _goods_uid:
            _list.remove_at(_index)
    _list.append(_record)
    return true


# 删掉某个据点某个商品的修正（不管有没有到期）。返回有没有删到。
static func remove_price_modifier(_location_code: String, _goods_uid: String) -> bool:
    var _list: Array = get_price_modifiers()
    var _removed: bool = false
    for _index in range(_list.size() - 1, -1, -1):
        var _item = _list[_index]
        if not (_item is Dictionary):
            continue
        if str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION, "")) == _location_code \
                and str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_GOODS, "")) == _goods_uid:
            _list.remove_at(_index)
            _removed = true
    return _removed


# 清掉所有已到期的修正，返回清掉了几条。
# 每天的每日链末尾由 EconomyUtils.on_day_pass() 调一次；读价格时也会按到期天数判断，
# 所以就算某天没跑到这里，到期的修正也不会再影响价格。
static func purge_expired_price_modifiers() -> int:
    var _list: Array = get_price_modifiers()
    var _today: int = int(WSData.get_system_counter())
    var _removed_count: int = 0
    for _index in range(_list.size() - 1, -1, -1):
        var _item = _list[_index]
        if not _is_usable_record(_item, _today):
            _list.remove_at(_index)
            _removed_count += 1
    return _removed_count


# 清空所有修正（调试用）
static func clear_price_modifiers() -> void:
    get_price_modifiers().clear()


# 现在还生效的修正记录（给界面用）。_location_code 非空时只返回这个据点的。
static func get_active_price_modifier_list(_location_code: String = "") -> Array:
    var _today: int = int(WSData.get_system_counter())
    var _result: Array = []
    for _item in get_price_modifiers():
        if not _is_usable_record(_item, _today):
            continue
        if StringUtils.is_not_empty(_location_code) \
                and str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION, "")) != _location_code:
            continue
        _result.append(_item.duplicate(true))
    return _result


# ------------------------------------------------------------------ 行情（只用现有数据）

# 这个据点有没有杂货铺。没有杂货铺就不能买卖商品，不该出现在「去哪卖」的列表里。
static func has_grocery(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    if WSLocationData.get_city_data(_location_code).is_empty():
        return false
    return WSLocationData.get_button_type_list(_location_code).has(
        LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY
    )


# 所有有杂货铺的据点
static func get_grocery_location_code_list() -> Array:
    var _result: Array = []
    for _location_code: String in WSLocationData.city_data.keys():
        if has_grocery(_location_code):
            _result.append(_location_code)
    return _result


# 背包里每种货有多少件：{商品 uid: 件数}（只算货架上能买卖的货，装备不算）
# 原价 <= 0 的货（比如发霉的食物）不算：它的买卖价都是 0，算进来只会显示「0 德里」
# 情报册的「手里的货」和城头价牌都用这一份，免得两处各数一遍
static func get_carried_commodity_count_dic() -> Dictionary:
    var _result: Dictionary = {}
    var _goods_list = WSData.player_data.get("goods", [])
    if not (_goods_list is Array):
        return _result
    for _goods_json in _goods_list:
        if not (_goods_json is Dictionary):
            continue
        var _item = _goods_json.get("item", {})
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        var _count: int = int(_goods_json.get("count", 0))
        if _uid == "" or _count <= 0 or not GoodsUtils.is_commodity(_uid) or get_goods_base_price(_uid) <= 0:
            continue
        _result[_uid] = int(_result.get(_uid, 0)) + _count
    return _result


# 某个据点的原价比例：和玩家在这个据点的杂货铺里看到的一样，但不含临时价格修正。
#   _plus_count  本次还要再卖进货架几件（卖东西时用 1，和杂货铺左边的算法一致）
static func get_location_base_ratio(_location_code: String, _goods_uid: String, _plus_count: int = 0) -> float:
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if _city_data.is_empty():
        return 1.0

    var _real_production_capacity: int = 0
    var _is_in_specialty: bool = false
    var _specialty = _city_data.get("specialty_grocery", {})
    if _specialty is Dictionary and _specialty.has(_goods_uid):
        var _specialty_value = _specialty.get(_goods_uid)
        if _specialty_value is int or _specialty_value is float:
            _is_in_specialty = true
            _real_production_capacity = LocationUtils.get_real_production_capacity(
                _city_data, int(_specialty_value)
            )

    var _count: int = 0
    var _shelf = _city_data.get("goods_grocery", [])
    if _shelf is Array:
        _count = LocationUtils.get_goods_count(_shelf, _goods_uid)

    # 既不在特产表里、货架上也没有：杂货铺里按原价（和 GlobalTempData 的处理一致）
    if not _is_in_specialty and _count <= 0:
        return 1.0

    return GlobalTempData.compute_commodity_discount_ratio(_real_production_capacity, _count, _plus_count)


# 某个据点含临时价格修正的价格比例
static func get_location_price_ratio(_location_code: String, _goods_uid: String, _plus_count: int = 0) -> float:
    return apply_temp_price_modifier(
        _location_code, _goods_uid, get_location_base_ratio(_location_code, _goods_uid, _plus_count)
    )


# 特产表里这个商品的值：正数 = 产得多（便宜），负数 = 缺货（贵），0 或没有 = 普通
static func get_specialty_value(_location_code: String, _goods_uid: String) -> int:
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    var _specialty = _city_data.get("specialty_grocery", {})
    if not (_specialty is Dictionary) or not _specialty.has(_goods_uid):
        return 0
    var _value = _specialty.get(_goods_uid)
    if _value is int or _value is float:
        return int(_value)
    return 0


# 本地特产：特产表里是正数
static func is_local_specialty(_location_code: String, _goods_uid: String) -> bool:
    return has_grocery(_location_code) and get_specialty_value(_location_code, _goods_uid) > 0


# 本地紧俏：特产表里是负数（这里缺货，卖得贵）
static func is_local_shortage(_location_code: String, _goods_uid: String) -> bool:
    return has_grocery(_location_code) and get_specialty_value(_location_code, _goods_uid) < 0


# 本地特产的商品代码列表，买得最便宜的排前面
static func get_local_specialty_uid_list(_location_code: String) -> Array:
    return _get_specialty_uid_list(_location_code, true)


# 本地紧俏的商品代码列表，卖得最贵的排前面
static func get_local_shortage_uid_list(_location_code: String) -> Array:
    return _get_specialty_uid_list(_location_code, false)


static func _get_specialty_uid_list(_location_code: String, _is_positive: bool) -> Array:
    var _result: Array = []
    if not has_grocery(_location_code):
        return _result

    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    var _specialty = _city_data.get("specialty_grocery", {})
    if not (_specialty is Dictionary):
        return _result

    for _goods_uid: String in _specialty.keys():
        var _value = _specialty.get(_goods_uid)
        if not (_value is int or _value is float):
            continue
        if _is_positive and int(_value) > 0:
            _result.append(_goods_uid)
        elif not _is_positive and int(_value) < 0:
            _result.append(_goods_uid)

    # 便宜的排前面（紧俏的贵的排前面）：都按价格比例从小到大，紧俏的再反过来。
    # 排序用不含临时价格修正的比例：调试入口改了某个商品的修正后，这一行不会跳到别的位置去
    _result.sort_custom(func(_a: String, _b: String) -> bool:
        return get_location_base_ratio(_location_code, _a) < get_location_base_ratio(_location_code, _b)
    )
    if not _is_positive:
        _result.reverse()

    if EconomyConfig.PRICE_INFO_MAX_ROWS > 0 and _result.size() > EconomyConfig.PRICE_INFO_MAX_ROWS:
        _result.resize(EconomyConfig.PRICE_INFO_MAX_ROWS)
    return _result


# 别的据点里这个商品卖得更贵的几个（按收购价从高到低）。
# 每条：{location_code, name, ratio, sell_price, diff_ratio}，diff_ratio 是比本地收购价高多少。
# 本地收购价按「卖一件」算（_plus_count = 1），和杂货铺左边列表一致。
static func get_best_sell_location_list(
    _location_code: String, _goods_uid: String, _count: int = EconomyConfig.PRICE_INFO_BEST_LOCATION_COUNT
) -> Array:
    var _local_ratio: float = get_location_price_ratio(_location_code, _goods_uid, 1)
    var _min_ratio: float = _local_ratio * (1.0 + EconomyConfig.PRICE_INFO_MIN_DIFF_RATIO)
    var _result: Array = []

    for _other_code: String in get_grocery_location_code_list():
        if _other_code == _location_code:
            continue
        # R3-FIX2: 销路只推城市。村庄的 money_grocery 恒为 0（LocationUtils._refresh_money 只给 CITY 算钱），
        # 推荐玩家去村庄卖，跑过去根本卖不掉。
        if LocationUtils.get_location_type(_other_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        # R3-FIX3: 目标城对这种货必须「有真价格」（货架上有，或者特产表里有）：
        # 两样都没有时比例是默认的 1.0，不是行情。
        if not LocationUtils.has_real_grocery_price(_other_code, _goods_uid):
            continue
        # R3-FIX1: 名字都解析不出来的据点不进推荐。
        if not LocationUtils.has_resolved_location_name(_other_code):
            continue
        var _ratio: float = get_location_price_ratio(_other_code, _goods_uid, 1)
        if _ratio <= _min_ratio:
            continue
        _result.append({
            "location_code": _other_code,
            "name": WSLocationData.get_location_name(_other_code),
            "ratio": _ratio,
            "sell_price": get_sell_unit_price(_goods_uid, _ratio),
            "diff_ratio": _ratio / _local_ratio - 1.0,
        })

    _result.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        return float(_a.get("ratio", 0.0)) > float(_b.get("ratio", 0.0))
    )
    if _count > 0 and _result.size() > _count:
        _result.resize(_count)
    return _result


# 别的据点里这个商品买得更便宜的几个（按买入价从低到高）。
# 每条：{location_code, name, ratio, buy_price, diff_ratio}，diff_ratio 是比本地买入价低多少。
static func get_best_buy_location_list(
    _location_code: String, _goods_uid: String, _count: int = EconomyConfig.PRICE_INFO_BEST_LOCATION_COUNT
) -> Array:
    var _local_ratio: float = get_location_price_ratio(_location_code, _goods_uid)
    var _max_ratio: float = _local_ratio * (1.0 - EconomyConfig.PRICE_INFO_MIN_DIFF_RATIO)
    var _result: Array = []

    for _other_code: String in get_grocery_location_code_list():
        if _other_code == _location_code:
            continue
        # R3-FIX3: 进货地可以是村庄，但货架上必须真有这种货；
        # 货架上没有的据点比例是默认的 1.0，不是真价格。
        if not LocationUtils.has_goods_on_grocery_shelf(_other_code, _goods_uid):
            continue
        # R3-FIX1: 名字都解析不出来的据点不进推荐。
        if not LocationUtils.has_resolved_location_name(_other_code):
            continue
        var _ratio: float = get_location_price_ratio(_other_code, _goods_uid)
        if _ratio >= _max_ratio:
            continue
        _result.append({
            "location_code": _other_code,
            "name": WSLocationData.get_location_name(_other_code),
            "ratio": _ratio,
            "buy_price": get_buy_unit_price(_goods_uid, _ratio),
            "diff_ratio": 1.0 - _ratio / _local_ratio,
        })

    _result.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        return float(_a.get("ratio", 0.0)) < float(_b.get("ratio", 0.0))
    )
    if _count > 0 and _result.size() > _count:
        _result.resize(_count)
    return _result


# ------------------------------------------------------------------ 显示用的价格和文字

# 商品原价（配置表里的价）
# 注意：这里直接读配置表 GlobalBsPart.bs_part_dic。
# 不走 GoodsUtils.get_origin_json_by_uid()，因为那个函数对不存在的商品会返回 null 并报一条脚本错误。
static func get_goods_base_price(_goods_uid: String) -> int:
    var _json = GlobalBsPart.bs_part_dic.get(_goods_uid)
    if _json is Dictionary:
        return int(_json.get("price", 0))
    return 0


static func get_goods_name(_goods_uid: String) -> String:
    var _json = GlobalBsPart.bs_part_dic.get(_goods_uid)
    if _json is Dictionary and _json.has("name"):
        return str(_json.get("name"))
    return _goods_uid


static func get_goods_cover_path(_goods_uid: String) -> String:
    var _json = GlobalBsPart.bs_part_dic.get(_goods_uid)
    if _json is Dictionary:
        return str(_json.get("cover_path", ""))
    return ""


# 玩家队伍的交易等级带来的买卖差价（没有队伍时按 0 算）
static func get_trade_skill_ratio() -> float:
    var _team_node = WSData.get_player_team_node()
    if _team_node == null or _team_node.team_info == null:
        return 0.0
    return SkillUtils.get_skill_trade_effect_ratio(_team_node.team_info.skill_trade)


# 在杂货铺买一件的价：原价 × 价格比例。
# 和货架上显示的价一致：店铺货架上的商品不带交易等级加成（GoodsListInterface.init() 给货架商品的
# price_ratio 是 1.0），所以这里也不加。
static func get_buy_unit_price(_goods_uid: String, _price_ratio: float) -> int:
    return int(get_goods_base_price(_goods_uid) * _price_ratio)


# 在杂货铺卖一件的价：原价 × 0.7 × (1 + 交易等级加成) × 价格比例。
# 两步取整，和 GoodsUtils.get_json_by_simple_json() 的算法一致，界面上的数字才和背包里显示的一样。
static func get_sell_unit_price(_goods_uid: String, _price_ratio: float) -> int:
    var _price: int = int(
        get_goods_base_price(_goods_uid) * MWConfig.MY_COMMODITY_ITEMS_PRICE_RATIO * (1.0 + get_trade_skill_ratio())
    )
    return int(_price * _price_ratio)


# 价格趋势：比例比 1.0 高出不少算涨，低不少算跌，否则持平
static func get_price_trend(_price_ratio: float) -> int:
    if _price_ratio > 1.0 + EconomyConfig.PRICE_TREND_FLAT_RATIO:
        return EconomyConstants.PRICE_TREND_UP
    if _price_ratio < 1.0 - EconomyConfig.PRICE_TREND_FLAT_RATIO:
        return EconomyConstants.PRICE_TREND_DOWN
    return EconomyConstants.PRICE_TREND_FLAT


# 涨跌百分比整数：1.3 -> 30，0.8 -> -20
static func get_ratio_percent(_price_ratio: float) -> int:
    return int(round((_price_ratio - 1.0) * 100.0))


# 趋势对应的颜色：便宜 = 绿，贵 = 红，持平 = 灰
static func get_price_trend_color(_trend: int) -> Color:
    if _trend == EconomyConstants.PRICE_TREND_UP:
        return EconomyConfig.PRICE_COLOR_EXPENSIVE
    if _trend == EconomyConstants.PRICE_TREND_DOWN:
        return EconomyConfig.PRICE_COLOR_CHEAP
    return EconomyConfig.PRICE_COLOR_FLAT


# 趋势对应的文字：1.3 -> "涨 30%"，0.8 -> "跌 20%"
static func get_trend_text(_price_ratio: float) -> String:
    var _percent: int = absi(get_ratio_percent(_price_ratio))
    if _price_ratio > 1.0:
        return StringUtils.replace(EconomyTextConstants.MARKET_PRICE_UP, [_percent])
    if _price_ratio < 1.0:
        return StringUtils.replace(EconomyTextConstants.MARKET_PRICE_DOWN, [_percent])
    return EconomyTextConstants.MARKET_PRICE_FLAT


# ------------------------------------------------------------------ 调试入口

# 调试入口：给某个据点的某个商品加一条临时价格修正（系数和天数用配置表里的默认值）。
# 事件系统（战争、饥荒、节庆）以后直接调 add_price_modifier()，不用走这里。
static func debug_add_price_modifier(_location_code: String, _goods_uid: String, _is_up: bool) -> bool:
    var _ratio: float = EconomyConfig.DEBUG_PRICE_MODIFIER_UP_RATIO if _is_up \
        else EconomyConfig.DEBUG_PRICE_MODIFIER_DOWN_RATIO
    return add_price_modifier(
        _location_code, _goods_uid, _ratio, EconomyConfig.PRICE_MODIFIER_DEFAULT_DAYS,
        EconomyConstants.PRICE_MODIFIER_REASON_DEBUG
    )


# 调试入口：清掉某个据点的全部临时价格修正，返回清掉了几条
static func debug_clear_price_modifiers(_location_code: String) -> int:
    var _list: Array = get_price_modifiers()
    var _removed_count: int = 0
    for _index in range(_list.size() - 1, -1, -1):
        var _item = _list[_index]
        if _item is Dictionary \
                and str(_item.get(EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION, "")) == _location_code:
            _list.remove_at(_index)
            _removed_count += 1
    return _removed_count
