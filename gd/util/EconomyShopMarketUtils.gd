# 经营支柱 第十四轮: 货铺的行情、客群、需求、押价成功率、商人包圆（纯规则）
#
# 这个文件只算数，不读存档、不存随机数、不写任何数据。
# 同一天同一座城的结果由 location_code 和 day 推出来，读档重放不变。
# 货从该城杂货铺货架里能进货铺卖的货中挑（判定照 EconomyShopUtils._is_shop_goods）。
#
# 定稿第 4 节：
#   需求件数 = 首格 3 件保底 + 第 2 格 1 件 + 行情 ±1 + 客群 ±1（后三项合计为负按 0 算）
#   行情涨 +1 件、跌 -1 件；客群对口 +1 件、不对口 -1 件；客群为空不加不减
#   押价成功率 = 0.50 + 行情涨 0.20 / 行情跌 -0.10 + 客群对口 0.15，夹在 0.40~0.85
#   行情和客群都只改件数，不改卖价。
class_name EconomyShopMarketUtils
extends RefCounted


# ---------------------------------------------------------------- 客群
#
# 五类客群，每天一座城只有一种，按日期自动定，不手动切。
# 客群 token 和货物类别 token 是同一套：一种货的类别就是它对口的那类客群。
const CROWD_ORE: String = "ore"          # 矿石客：矿石
const CROWD_TEXTILE: String = "textile"  # 纺织客：纺织
const CROWD_MATERIAL: String = "material" # 原料客：原料
const CROWD_CRAFT: String = "craft"      # 工艺品客：工艺品
const CROWD_EXOTIC: String = "exotic"    # 异域客：异域货

const CROWD_LIST: Array = [CROWD_ORE, CROWD_TEXTILE, CROWD_MATERIAL, CROWD_CRAFT, CROWD_EXOTIC]

# 客群显示名（界面上直接印这个）
const CROWD_NAME_DIC: Dictionary = {
    CROWD_ORE: "矿石客",
    CROWD_TEXTILE: "纺织客",
    CROWD_MATERIAL: "原料客",
    CROWD_CRAFT: "工艺品客",
    CROWD_EXOTIC: "异域客",
}

# 33 种货的类别对照表（uid → 客群 / 类别 token）。
# 定稿说写进 EconomyShopConstants，但那个文件归块 1b，为避免两块改同一文件，放这里。
# 货名和原价见 gd/data/bsPart/BSCommodityData.gd。
const GOODS_CATEGORY_DIC: Dictionary = {
    # 矿石客
    "commodity_0001": CROWD_ORE,      # 铁矿石 150
    "commodity_0002": CROWD_ORE,      # 铜矿石 300
    "commodity_0003": CROWD_ORE,      # 银矿石 1500
    # 纺织客
    "commodity_0005": CROWD_TEXTILE,  # 羊毛 165
    "commodity_0007": CROWD_TEXTILE,  # 亚麻布 240
    "commodity_0016": CROWD_TEXTILE,  # 丝绸 300
    "commodity_0025": CROWD_TEXTILE,  # 鹰羽皮革 600
    "commodity_0026": CROWD_TEXTILE,  # 草原毡布 330
    # 原料客
    "commodity_0004": CROWD_MATERIAL, # 蜡块 150
    "commodity_0006": CROWD_MATERIAL, # 皮革 270
    "commodity_0008": CROWD_MATERIAL, # 盐 225
    "commodity_0013": CROWD_MATERIAL, # 木材 150
    "commodity_0014": CROWD_MATERIAL, # 稀有木材 450
    "commodity_0015": CROWD_MATERIAL, # 香薰蜡烛 225
    # 工艺品客
    "commodity_0009": CROWD_CRAFT,    # 瓷器 300
    "commodity_0010": CROWD_CRAFT,    # 瓷器 300
    "commodity_0011": CROWD_CRAFT,    # 瓷器 300
    "commodity_0012": CROWD_CRAFT,    # 瓷器 750
    "commodity_0017": CROWD_CRAFT,    # 银质工艺品 750
    "commodity_0018": CROWD_CRAFT,    # 银质工艺品 1050
    "commodity_0019": CROWD_CRAFT,    # 银质工艺品 900
    "commodity_0020": CROWD_CRAFT,    # 木质工艺品 600
    "commodity_0021": CROWD_CRAFT,    # 木质工艺品 750
    "commodity_0023": CROWD_CRAFT,    # 草原香草精华 375
    "commodity_0024": CROWD_CRAFT,    # 草原牛角饰品 450
    # 异域客
    "commodity_0022": CROWD_EXOTIC,   # 草原银丝羊毛 180
    "commodity_0027": CROWD_EXOTIC,   # 沙漠红宝石 1500
    "commodity_0028": CROWD_EXOTIC,   # 沙漠之花香油 600
    "commodity_0029": CROWD_EXOTIC,   # 沙漠星辰地毯 2250
    "commodity_0030": CROWD_EXOTIC,   # 太阳琉璃 1500
    "commodity_0031": CROWD_EXOTIC,   # 椰枣编织席 750
    "commodity_0032": CROWD_EXOTIC,   # 遗忘之水 3000
    "commodity_0033": CROWD_EXOTIC,   # 铜锭 300
}


# ---------------------------------------------------------------- 行情
#
# 每天只挑 1~2 种货涨或跌，其余按 1.0；涨 ×1.5、跌 ×0.6。持续 1 天。
const MARKET_UP: float = 1.5
const MARKET_DOWN: float = 0.6
# 一天最多几种货有行情
const MARKET_MAX_GOODS: int = 2
# 一种货最多连跌几天，连跌到顶第二天必涨
const MARKET_MAX_DOWN_DAYS: int = 2

# 行情显示用词（界面直接印「羊毛 涨」）
const MARKET_TEXT_UP: String = "涨"
const MARKET_TEXT_DOWN: String = "跌"
const MARKET_TEXT_SPLIT: String = "、"


# ---------------------------------------------------------------- 需求
#
# 首格 3 件保底（= EconomyShopConstants.MAX_UNITS_PER_GOOD_PER_DAY），第 2 格多卖 1 件，
# 第 3 格起卖不动；行情涨/跌、客群对口/不对口各 ±1 件，这三项合计为负按 0 算。
const DEMAND_SECOND_SLOT: int = 1


# ---------------------------------------------------------------- 押价
#
# 成功率 = 0.50 + 0.20（行情涨）+ 0.15（客群对口）- 0.10（行情跌），夹在 0.40~0.85。
# 客群不对口不扣。
const HAGGLE_BASE: float = 0.50
const HAGGLE_MARKET_UP: float = 0.20
const HAGGLE_MARKET_DOWN: float = -0.10
const HAGGLE_CROWD_MATCH: float = 0.15
const HAGGLE_MIN: float = 0.40
const HAGGLE_MAX: float = 0.85


# ---------------------------------------------------------------- 商人包圆
#
# 每场 40% 出现，没有冷却；同一天最多来一次
const CARAVAN_CHANCE: float = 0.40
const CARAVAN_COOLDOWN_DAYS: int = 0


# ------------------------------------------------------------------ 行情


# 当天行情：{goods_uid: float}，只列涨或跌的 1~2 种货，其余按 1.0。
# 货从该城杂货铺货架的货里挑（能进货铺卖的）。连跌 2 天的货今天不许再跌。
static func get_market(_location_code: String, _day: int) -> Dictionary:
    var _result: Dictionary = {}
    if StringUtils.is_empty(_location_code):
        return _result

    var _candidate_list: Array = _get_candidate_uid_list(_location_code)
    if _candidate_list.is_empty():
        return _result

    var _want_count: int = mini(
        1 + _rand_int(_location_code, _day, "market_count", MARKET_MAX_GOODS),
        mini(MARKET_MAX_GOODS, _candidate_list.size())
    )
    var _rest_list: Array = _candidate_list.duplicate()
    # 经营支柱 v3.1 Phase 3: 后台市场激活时，优先反映该城真实紧俏(涨)与真实过剩(跌)商品
    var _bg_override: Dictionary = EconomyMarketBgUtils.get_shop_market_override(_location_code, _candidate_list, _want_count)
    for _bg_uid: String in _bg_override.keys():
        if _result.size() >= _want_count:
            break
        _result[_bg_uid] = float(_bg_override[_bg_uid])
        _rest_list.erase(_bg_uid)
    while _result.size() < _want_count and not _rest_list.is_empty():
        var _pick_index: int = _rand_int(
            _location_code, _day, "market_pick_" + str(_result.size()), _rest_list.size()
        )
        var _goods_uid: String = str(_rest_list[_pick_index])
        _rest_list.remove_at(_pick_index)
        _result[_goods_uid] = _market_mult_of(_location_code, _day, _goods_uid)
    return _result


# 明天的行情（= 明天的 get_market）
static func get_market_tomorrow(_location_code: String, _day: int) -> Dictionary:
    return get_market(_location_code, _day + 1)


# 行情显示文字，例「羊毛 涨」；两种货用「、」连起来，例「羊毛 涨、盐 跌」。
# 没有行情（城不在、没杂货铺）返回空串。
static func get_market_text(_location_code: String, _day: int) -> String:
    var _market: Dictionary = get_market(_location_code, _day)
    if _market.is_empty():
        return ""
    var _uid_list: Array = _market.keys()
    _uid_list.sort()
    var _part_list: Array = []
    for _goods_uid: String in _uid_list:
        var _goods_name: String = EconomyPriceUtils.get_goods_name(_goods_uid)
        if StringUtils.is_empty(_goods_name):
            continue
        var _word: String = MARKET_TEXT_UP if float(_market[_goods_uid]) > 1.0 else MARKET_TEXT_DOWN
        _part_list.append(_goods_name + " " + _word)
    return MARKET_TEXT_SPLIT.join(_part_list)


# 一种货某一天的行情倍数（涨 1.5 / 跌 0.6）。只看自己那几天的哈希，不看别的货，
# 所以不会递归、也不会因为货架里别的货变了而跟着变。
# 连跌 2 天必涨：前两天原始方向都是跌时，今天就算摇到跌也改成涨。
static func _market_mult_of(_location_code: String, _day: int, _goods_uid: String) -> float:
    if not _raw_down(_location_code, _day, _goods_uid):
        return MARKET_UP
    if (
        _raw_down(_location_code, _day - 1, _goods_uid)
        and _raw_down(_location_code, _day - 2, _goods_uid)
    ):
        return MARKET_UP
    return MARKET_DOWN


# 这一天的原始方向是不是跌（只看哈希，不算连跌修正）
static func _raw_down(_location_code: String, _day: int, _goods_uid: String) -> bool:
    return _rand_unit(_location_code, _day, "market_dir_" + _goods_uid) >= 0.5


# 该城杂货铺货架上、货铺能卖的货，按 uid 排序（顺序固定，同一天结果才固定）
static func _get_candidate_uid_list(_location_code: String) -> Array:
    var _result: Array = []
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if _city_data.is_empty():
        return _result
    var _shelf = _city_data.get("goods_grocery", [])
    if not (_shelf is Array):
        return _result
    for _entry in _shelf:
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item", {})
        if not (_item is Dictionary):
            continue
        var _goods_uid: String = str(CommonUtils.get_value(_item, "uid", ""))
        if StringUtils.is_empty(_goods_uid) or _result.has(_goods_uid):
            continue
        if int(CommonUtils.get_value(_entry, "count", 0)) <= 0:
            continue
        if not _is_shop_goods(_goods_uid):
            continue
        _result.append(_goods_uid)
    _result.sort()
    return _result


# 照 EconomyShopUtils._is_shop_goods：杂货类商品、原价大于 0
static func _is_shop_goods(_goods_uid: String) -> bool:
    if StringUtils.is_empty(_goods_uid):
        return false
    if not GoodsUtils.is_commodity(_goods_uid):
        return false
    return EconomyPriceUtils.get_goods_base_price(_goods_uid) > 0


# ------------------------------------------------------------------ 客群


# 当天客群：返回 CROWD_* 之一（城不在或没有杂货铺时返回空串）
static func get_crowd(_location_code: String, _day: int) -> String:
    if StringUtils.is_empty(_location_code):
        return ""
    if WSLocationData.get_city_data(_location_code).is_empty():
        return ""
    return str(CROWD_LIST[_rand_int(_location_code, _day, "crowd", CROWD_LIST.size())])


# 客群显示名，例「矿石客」；空客群返回空串
static func get_crowd_name(_crowd: String) -> String:
    if StringUtils.is_empty(_crowd):
        return ""
    return str(CROWD_NAME_DIC.get(_crowd, ""))


# 明天的客群名（界面预告用），例「纺织客」
static func get_crowd_tomorrow(_location_code: String, _day: int) -> String:
    return get_crowd_name(get_crowd(_location_code, _day + 1))


# 这种货是不是这个客群要的。_base_price 留着只为不改签名，客群不再按价分；
# _category 收三种写法：类别 token（ore/textile/...）、货物 uid、货物名。
static func crowd_matches(_crowd: String, _base_price: int, _category: String) -> bool:
    if StringUtils.is_empty(_crowd):
        return false
    var _goods_category: String = _resolve_category(_category)
    if StringUtils.is_empty(_goods_category):
        return false
    return _crowd == _goods_category


# 客群带来的需求增减：对口 +1 件，不对口 -1 件，客群为空或货没类别 0。
# 名字还叫 mult 是为了不改签名，返回的是件数增减不是倍数。
static func crowd_mult(_crowd: String, _base_price: int, _category: String) -> float:
    if StringUtils.is_empty(_crowd):
        return 0.0
    if StringUtils.is_empty(_resolve_category(_category)):
        return 0.0
    return 1.0 if crowd_matches(_crowd, _base_price, _category) else -1.0


# 这种货的类别（= 它对口的那类客群 token）。不是 33 种货之一返回空串。
static func get_goods_category(_goods_uid: String) -> String:
    if StringUtils.is_empty(_goods_uid):
        return ""
    # 食品（food_0001 起，杂货铺货架上有、货铺也卖）一律归原料客
    if _goods_uid.begins_with("food_"):
        return CROWD_MATERIAL
    return str(GOODS_CATEGORY_DIC.get(_goods_uid, ""))


# 把调用方传来的「类别」认成类别 token：先当 token，再当 uid，最后当货物名。
# 都认不出来返回空串（老调用方传 WeaponTypeConstants.get_stype 会走到这里）。
static func _resolve_category(_category: String) -> String:
    if StringUtils.is_empty(_category):
        return ""
    if CROWD_LIST.has(_category):
        return _category
    if GOODS_CATEGORY_DIC.has(_category):
        return str(GOODS_CATEGORY_DIC[_category])
    for _goods_uid: String in GOODS_CATEGORY_DIC.keys():
        if EconomyPriceUtils.get_goods_name(_goods_uid) == _category:
            return str(GOODS_CATEGORY_DIC[_goods_uid])
    return ""


# ------------------------------------------------------------------ 需求


# 行情带来的需求增减：倍数 > 1 记 +1 件，< 1 记 -1 件，等于 1 不加不减
static func _market_delta_of(_market_mult: float) -> int:
    if _market_mult > 1.0:
        return 1
    if _market_mult < 1.0:
        return -1
    return 0


# 客群带来的需求增减：对口 +1 件，不对口 -1 件（超出 -1~1 的按边界算）
static func _crowd_delta_of(_crowd_mult: float) -> int:
    return clampi(int(round(_crowd_mult)), -1, 1)


# 首格保底件数（= EconomyShopConstants.MAX_UNITS_PER_GOOD_PER_DAY，现在 3）
static func _first_slot_count() -> int:
    return maxi(EconomyShopConstants.MAX_UNITS_PER_GOOD_PER_DAY, 0)


# 一格货今天能卖几件（不算日预算封顶）。
# 第 1 格：3 件保底 + 行情和客群多给的（减不到这 3 件）；
# 第 2 格：1 件，行情和客群减的从这 1 件里扣，扣到 0 为止；
# 第 3 格起：0 件。
static func demand_count(_slot_index: int, _market_mult: float, _crowd_mult: float) -> int:
    var _slot: int = maxi(_slot_index, 0)
    var _delta: int = _market_delta_of(_market_mult) + _crowd_delta_of(_crowd_mult)
    if _slot <= 0:
        return _first_slot_count() + maxi(_delta, 0)
    if _slot == 1:
        return maxi(DEMAND_SECOND_SLOT - maxi(-_delta, 0), 0)
    return 0


# 一种货今天一共能卖几件：首格 3 件 + 第 2 格 1 件 + 行情 ±1 + 客群 ±1，后三项合计为负按 0 算。
# 所以行情跌 + 客群不对口时仍是 3 件，被动玩家每种货每天至少卖 3 件。
static func demand_total(_slot_count: int, _market_mult: float, _crowd_mult: float) -> int:
    var _slot_count_fixed: int = maxi(_slot_count, 1)
    var _bonus: int = _market_delta_of(_market_mult) + _crowd_delta_of(_crowd_mult)
    if _slot_count_fixed >= 2:
        _bonus += DEMAND_SECOND_SLOT
    return _first_slot_count() + maxi(_bonus, 0)


# ------------------------------------------------------------------ 押价


# 押价成功率，夹在 HAGGLE_MIN ~ HAGGLE_MAX
static func haggle_chance(_market_mult: float, _crowd_matched: bool) -> float:
    var _chance: float = HAGGLE_BASE
    if _market_mult > 1.0:
        _chance += HAGGLE_MARKET_UP
    elif _market_mult < 1.0:
        _chance += HAGGLE_MARKET_DOWN
    if _crowd_matched:
        _chance += HAGGLE_CROWD_MATCH
    return clampf(_chance, HAGGLE_MIN, HAGGLE_MAX)


# ------------------------------------------------------------------ 商人包圆


# 商人包圆：今天有没有商人来。同一天已经来过就不再掷。
static func caravan_comes(_location_code: String, _day: int, _last_caravan_day: int) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    if _last_caravan_day > 0:
        var _gap: int = _day - _last_caravan_day
        if _gap >= 0 and _gap <= CARAVAN_COOLDOWN_DAYS:
            return false
    return _rand_unit(_location_code, _day, "caravan") < CARAVAN_CHANCE


# ------------------------------------------------------------------ 固定随机
#
# 不存随机数、不用随机种子：同一座城同一天由字符串哈希推出来，读档重放不变。
# 用自己写的 FNV-1a，不依赖引擎版本里的 hash 实现。

static func _hash32(_text: String) -> int:
    var _hash: int = 2166136261
    for _index in range(_text.length()):
        _hash = _hash ^ _text.unicode_at(_index)
        _hash = (_hash * 16777619) & 0xFFFFFFFF
    return _mix32(_hash)


# 再打散一遍（murmur3 的 fmix32）。FNV-1a 最后几步的雪崩不够，直接取模会让
# 「40% 出现率」实测只有 38.8%；打散之后 5000 天实测正好 40.0%。
static func _mix32(_value: int) -> int:
    var _hash: int = _value & 0xFFFFFFFF
    _hash = (_hash ^ (_hash >> 16)) & 0xFFFFFFFF
    _hash = (_hash * 2246822507) & 0xFFFFFFFF
    _hash = (_hash ^ (_hash >> 13)) & 0xFFFFFFFF
    _hash = (_hash * 3266489909) & 0xFFFFFFFF
    _hash = (_hash ^ (_hash >> 16)) & 0xFFFFFFFF
    return _hash

# 0 ≤ 结果 < 1
static func _rand_unit(_location_code: String, _day: int, _salt: String) -> float:
    var _key: String = _location_code + "|" + str(_day) + "|" + _salt
    return float(_hash32(_key) % 1000000) / 1000000.0


# 0 ≤ 结果 < _max_value
static func _rand_int(_location_code: String, _day: int, _salt: String, _max_value: int) -> int:
    if _max_value <= 0:
        return 0
    return _hash32(_location_code + "|" + str(_day) + "|" + _salt) % _max_value
