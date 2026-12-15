# 经营支柱 第十四轮: 货铺行情 / 客群 / 需求 / 押价 / 包圆 的纯规则测试（块 1a）
#
# 跑法（包文件锁，一次只开一个）：
#   timeout 900 flock -w 600 /tmp/r14-godot.lock env GODOT_SILENCE_ROOT_WARNING=1 \
#     /opt/godot/Godot_v4.3-stable_linux.arm64 --headless --fixed-fps 60 --path . \
#     res://tscn/test/EconShopMarketTest.tscn
#
# 用真实的 WSLocationData（真实城货架）和真实的商品表，不用假字典代替游戏数据。
# 断言的是定稿第 4 节：五类客群、33 种货都有类别、需求 3+1±1±1、押价 0.40~0.85、包圆 40%。
extends Node

const GOODS_ORE: String = "commodity_0001"      # 铁矿石 150
const GOODS_TEXTILE: String = "commodity_0005"  # 羊毛 165
const GOODS_MATERIAL: String = "commodity_0014" # 稀有木材 450
const GOODS_CRAFT: String = "commodity_0017"    # 银质工艺品 750
const GOODS_EXOTIC: String = "commodity_0022"   # 草原银丝羊毛 180

var _pass: int = 0
var _fail: int = 0

var _city_a: String = ""
var _city_b: String = ""


func _ready() -> void :
    _setup()
    _test_goods_category_table()
    _test_crowd_five()
    _test_crowd_names()
    _test_crowd_matches()
    _test_demand()
    _test_haggle_chance()
    _test_market_shape()
    _test_market_down_streak()
    _test_market_text()
    _test_same_day_fixed()
    _test_day_changes()
    _test_caravan_cooldown()
    _test_caravan_rate()
    _test_no_city()
    _print_30_days()
    print("ECON_SHOP_MARKET_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _setup() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])

    # 挑两座有杂货铺、货架上至少有 2 种货铺能卖的货的城
    var _candidate_list: Array = []
    for _code in EconomyPriceUtils.get_grocery_location_code_list():
        var _candidate: String = str(_code)
        if _shelf_goods_count(_candidate) >= 2:
            _candidate_list.append(_candidate)
    _candidate_list.sort()
    _check("至少有两座城货架上有 2 种货铺能卖的货", _candidate_list.size() >= 2, "实际 " + str(_candidate_list.size()))
    if _candidate_list.size() >= 1:
        _city_a = str(_candidate_list[0])
    if _candidate_list.size() >= 2:
        _city_b = str(_candidate_list[1])


func _shelf_goods_count(_location_code: String) -> int :
    var _count: int = 0
    for _goods_uid: String in _shelf_uid_list(_location_code):
        if _is_shop_goods(_goods_uid):
            _count += 1
    return _count


func _shelf_uid_list(_location_code: String) -> Array :
    var _result: Array = []
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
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
        _result.append(_goods_uid)
    return _result


func _is_shop_goods(_goods_uid: String) -> bool :
    if not GoodsUtils.is_commodity(_goods_uid):
        return false
    return EconomyPriceUtils.get_goods_base_price(_goods_uid) > 0


# ---------------------------------------------------------------- 33 种货的类别

# 商品表里每一种货都必须有类别，而且对照表不能多也不能少
func _test_goods_category_table() -> void :
    var _all_goods: Dictionary = BSCommodityData.get_data()
    var _table: Dictionary = EconomyShopMarketUtils.GOODS_CATEGORY_DIC
    _check("商品表正好 33 种货", _all_goods.size() == 33, "实际 " + str(_all_goods.size()))
    _check("类别对照表也是 33 条", _table.size() == 33, "实际 " + str(_table.size()))

    var _missing_list: Array = []
    var _extra_list: Array = []
    for _goods_uid: String in _all_goods.keys():
        if not _table.has(_goods_uid):
            _missing_list.append(_goods_uid)
    for _goods_uid: String in _table.keys():
        if not _all_goods.has(_goods_uid):
            _extra_list.append(_goods_uid)
    _check("没有漏掉的货", _missing_list.is_empty(), str(_missing_list))
    _check("没有多出来的货", _extra_list.is_empty(), str(_extra_list))

    # 逐个断言：每种货的类别都在五类里
    var _bad_list: Array = []
    var _count_dic: Dictionary = {}
    for _goods_uid: String in _all_goods.keys():
        var _category: String = EconomyShopMarketUtils.get_goods_category(_goods_uid)
        if not EconomyShopMarketUtils.CROWD_LIST.has(_category):
            _bad_list.append(_goods_uid + "=" + _category)
            continue
        _count_dic[_category] = int(_count_dic.get(_category, 0)) + 1
        var _goods_name: String = EconomyPriceUtils.get_goods_name(_goods_uid)
        _check(
            "类别 " + _goods_name + "(" + _goods_uid + ") = " + _category,
            _category == str(_table[_goods_uid])
        )
    _check("33 种货的类别都在五类里", _bad_list.is_empty(), str(_bad_list))
    _check("矿石客 3 种", int(_count_dic.get(EconomyShopMarketUtils.CROWD_ORE, 0)) == 3, str(_count_dic))
    _check("纺织客 5 种", int(_count_dic.get(EconomyShopMarketUtils.CROWD_TEXTILE, 0)) == 5, str(_count_dic))
    _check("原料客 6 种", int(_count_dic.get(EconomyShopMarketUtils.CROWD_MATERIAL, 0)) == 6, str(_count_dic))
    _check("工艺品客 11 种", int(_count_dic.get(EconomyShopMarketUtils.CROWD_CRAFT, 0)) == 11, str(_count_dic))
    _check("异域客 8 种", int(_count_dic.get(EconomyShopMarketUtils.CROWD_EXOTIC, 0)) == 8, str(_count_dic))
    _check("不是货铺的货没有类别", StringUtils.is_empty(EconomyShopMarketUtils.get_goods_category("no_such_goods")))


# ---------------------------------------------------------------- 客群

# 每天一种，只会是五类之一，五类都会轮到
func _test_crowd_five() -> void :
    var _ok: bool = true
    var _count_dic: Dictionary = {}
    for _code: String in [_city_a, _city_b]:
        if StringUtils.is_empty(_code):
            continue
        for _day in range(1, 181):
            var _crowd: String = EconomyShopMarketUtils.get_crowd(_code, _day)
            if not EconomyShopMarketUtils.CROWD_LIST.has(_crowd):
                _ok = false
            _count_dic[_crowd] = int(_count_dic.get(_crowd, 0)) + 1
    _check("客群只会是五类之一", _ok)
    _check("五类客群都出现过", _count_dic.size() == 5, str(_count_dic))

    # 每天一种，不重复不混用
    var _one_per_day: bool = true
    for _day in range(1, 61):
        var _crowd: String = EconomyShopMarketUtils.get_crowd(_city_a, _day)
        if _crowd != EconomyShopMarketUtils.get_crowd(_city_a, _day):
            _one_per_day = false
    _check("同一座城同一天客群调两次一样", _one_per_day)


func _test_crowd_names() -> void :
    _check("矿石客的名字", EconomyShopMarketUtils.get_crowd_name(EconomyShopMarketUtils.CROWD_ORE) == "矿石客")
    _check("纺织客的名字", EconomyShopMarketUtils.get_crowd_name(EconomyShopMarketUtils.CROWD_TEXTILE) == "纺织客")
    _check("原料客的名字", EconomyShopMarketUtils.get_crowd_name(EconomyShopMarketUtils.CROWD_MATERIAL) == "原料客")
    _check("工艺品客的名字", EconomyShopMarketUtils.get_crowd_name(EconomyShopMarketUtils.CROWD_CRAFT) == "工艺品客")
    _check("异域客的名字", EconomyShopMarketUtils.get_crowd_name(EconomyShopMarketUtils.CROWD_EXOTIC) == "异域客")
    _check("空客群没有名字", StringUtils.is_empty(EconomyShopMarketUtils.get_crowd_name("")))

    var _ok: bool = true
    for _day in range(1, 31):
        var _tomorrow: String = EconomyShopMarketUtils.get_crowd_tomorrow(_city_a, _day)
        if _tomorrow != EconomyShopMarketUtils.get_crowd_name(EconomyShopMarketUtils.get_crowd(_city_a, _day + 1)):
            _ok = false
    _check("明天的客群名 = 明天那种客群的名字", _ok)
    _check("明天的客群名是五类之一的名字",
        ["矿石客", "纺织客", "原料客", "工艺品客", "异域客"].has(
            EconomyShopMarketUtils.get_crowd_tomorrow(_city_a, 1)))


func _test_crowd_matches() -> void :
    var _ore: String = EconomyShopMarketUtils.CROWD_ORE
    var _textile: String = EconomyShopMarketUtils.CROWD_TEXTILE
    var _exotic: String = EconomyShopMarketUtils.CROWD_EXOTIC

    _check("矿石客要铁矿石", EconomyShopMarketUtils.crowd_matches(_ore, 150, GOODS_ORE))
    _check("矿石客不要羊毛", not EconomyShopMarketUtils.crowd_matches(_ore, 165, GOODS_TEXTILE))
    _check("纺织客要羊毛", EconomyShopMarketUtils.crowd_matches(_textile, 165, GOODS_TEXTILE))
    _check("纺织客不要铁矿石", not EconomyShopMarketUtils.crowd_matches(_textile, 150, GOODS_ORE))
    _check("异域客要草原银丝羊毛", EconomyShopMarketUtils.crowd_matches(_exotic, 180, GOODS_EXOTIC))
    _check("空客群谁都不对口", not EconomyShopMarketUtils.crowd_matches("", 150, GOODS_ORE))

    # 类别参数也认类别 token 和货物名（老调用方这么传）
    _check("传类别 token 也认", EconomyShopMarketUtils.crowd_matches(_ore, 0, EconomyShopMarketUtils.CROWD_ORE))
    _check("传货物名也认", EconomyShopMarketUtils.crowd_matches(_ore, 0, "铁矿石"))
    _check("认不出的类别算不对口", not EconomyShopMarketUtils.crowd_matches(_ore, 150, "commodity"))

    # 客群只改件数：对口 +1，不对口 -1，空 0，货没类别 0
    _check("对口 +1 件", is_equal_approx(EconomyShopMarketUtils.crowd_mult(_ore, 150, GOODS_ORE), 1.0))
    _check("不对口 -1 件", is_equal_approx(EconomyShopMarketUtils.crowd_mult(_ore, 165, GOODS_TEXTILE), -1.0))
    _check("空客群 0 件", is_equal_approx(EconomyShopMarketUtils.crowd_mult("", 150, GOODS_ORE), 0.0))
    _check("货没类别 0 件", is_equal_approx(EconomyShopMarketUtils.crowd_mult(_ore, 150, "commodity"), 0.0))


# ---------------------------------------------------------------- 需求

func _test_demand() -> void :
    var _up: float = EconomyShopMarketUtils.MARKET_UP
    var _down: float = EconomyShopMarketUtils.MARKET_DOWN
    var _match: float = 1.0
    var _mismatch: float = -1.0
    var _flat: float = 0.0

    _check("首格保底是 3 件", EconomyShopConstants.MAX_UNITS_PER_GOOD_PER_DAY == 3,
        str(EconomyShopConstants.MAX_UNITS_PER_GOOD_PER_DAY))
    _check("1 格 3 件", EconomyShopMarketUtils.demand_total(1, 1.0, _flat) == 3,
        str(EconomyShopMarketUtils.demand_total(1, 1.0, _flat)))
    _check("2 格 4 件（第 2 格多 1 件）", EconomyShopMarketUtils.demand_total(2, 1.0, _flat) == 4,
        str(EconomyShopMarketUtils.demand_total(2, 1.0, _flat)))
    _check("3 格也是 4 件（第 3 格起卖不动）", EconomyShopMarketUtils.demand_total(3, 1.0, _flat) == 4,
        str(EconomyShopMarketUtils.demand_total(3, 1.0, _flat)))
    _check("格数 0 按 1 格算", EconomyShopMarketUtils.demand_total(0, 1.0, _flat) == 3,
        str(EconomyShopMarketUtils.demand_total(0, 1.0, _flat)))

    _check("行情涨 +1 件", EconomyShopMarketUtils.demand_total(1, _up, _flat) == 4,
        str(EconomyShopMarketUtils.demand_total(1, _up, _flat)))
    _check("客群对口 +1 件", EconomyShopMarketUtils.demand_total(1, 1.0, _match) == 4,
        str(EconomyShopMarketUtils.demand_total(1, 1.0, _match)))
    _check("涨 + 对口 = 5 件", EconomyShopMarketUtils.demand_total(1, _up, _match) == 5,
        str(EconomyShopMarketUtils.demand_total(1, _up, _match)))
    _check("2 格 + 涨 + 对口 = 6 件", EconomyShopMarketUtils.demand_total(2, _up, _match) == 6,
        str(EconomyShopMarketUtils.demand_total(2, _up, _match)))

    # 定稿的硬条款：跌 + 不对口时需求仍是 3
    _check("跌 + 不对口 1 格仍是 3 件", EconomyShopMarketUtils.demand_total(1, _down, _mismatch) == 3,
        str(EconomyShopMarketUtils.demand_total(1, _down, _mismatch)))
    _check("跌 + 不对口 2 格仍是 3 件", EconomyShopMarketUtils.demand_total(2, _down, _mismatch) == 3,
        str(EconomyShopMarketUtils.demand_total(2, _down, _mismatch)))
    _check("只跌 1 格仍是 3 件", EconomyShopMarketUtils.demand_total(1, _down, _flat) == 3,
        str(EconomyShopMarketUtils.demand_total(1, _down, _flat)))
    _check("只不对口 1 格仍是 3 件", EconomyShopMarketUtils.demand_total(1, 1.0, _mismatch) == 3,
        str(EconomyShopMarketUtils.demand_total(1, 1.0, _mismatch)))

    # 被动玩家：每种货每天至少卖 3 件，不管行情和客群怎么走
    var _worst: int = 999
    for _market: float in [_down, 1.0, _up]:
        for _crowd: float in [_mismatch, _flat, _match]:
            _worst = mini(_worst, EconomyShopMarketUtils.demand_total(1, _market, _crowd))
    _check("被动玩家每种货每天至少 3 件", _worst >= 3, "最少 " + str(_worst))

    # 按格拆开：每格加起来的和等于总数
    var _sum_ok: bool = true
    for _slots in range(1, 5):
        for _market: float in [_down, 1.0, _up]:
            for _crowd: float in [_mismatch, _flat, _match]:
                var _sum: int = 0
                for _slot_index in range(_slots):
                    _sum += EconomyShopMarketUtils.demand_count(_slot_index, _market, _crowd)
                if _sum != EconomyShopMarketUtils.demand_total(_slots, _market, _crowd):
                    _sum_ok = false
    _check("每格加起来等于总数", _sum_ok)

    _check("第 1 格涨 + 对口 5 件", EconomyShopMarketUtils.demand_count(0, _up, _match) == 5,
        str(EconomyShopMarketUtils.demand_count(0, _up, _match)))
    _check("第 2 格涨 + 对口 1 件", EconomyShopMarketUtils.demand_count(1, _up, _match) == 1,
        str(EconomyShopMarketUtils.demand_count(1, _up, _match)))
    _check("第 2 格跌 + 不对口 0 件", EconomyShopMarketUtils.demand_count(1, _down, _mismatch) == 0,
        str(EconomyShopMarketUtils.demand_count(1, _down, _mismatch)))
    _check("第 3 格永远是 0 件", EconomyShopMarketUtils.demand_count(2, _up, _match) == 0,
        str(EconomyShopMarketUtils.demand_count(2, _up, _match)))
    _check("第 1 格永远不为负", EconomyShopMarketUtils.demand_count(0, _down, _mismatch) >= 0)


# ---------------------------------------------------------------- 押价

func _test_haggle_chance() -> void :
    _check("基础 0.50", is_equal_approx(EconomyShopMarketUtils.haggle_chance(1.0, false), 0.50),
        str(EconomyShopMarketUtils.haggle_chance(1.0, false)))
    _check("行情涨 0.70", is_equal_approx(EconomyShopMarketUtils.haggle_chance(1.5, false), 0.70),
        str(EconomyShopMarketUtils.haggle_chance(1.5, false)))
    _check("行情跌 0.40（下界）", is_equal_approx(EconomyShopMarketUtils.haggle_chance(0.6, false), 0.40),
        str(EconomyShopMarketUtils.haggle_chance(0.6, false)))
    _check("客群对口 0.65", is_equal_approx(EconomyShopMarketUtils.haggle_chance(1.0, true), 0.65),
        str(EconomyShopMarketUtils.haggle_chance(1.0, true)))
    _check("涨 + 对口 0.85（上界）", is_equal_approx(EconomyShopMarketUtils.haggle_chance(1.5, true), 0.85),
        str(EconomyShopMarketUtils.haggle_chance(1.5, true)))
    _check("跌 + 对口 0.55", is_equal_approx(EconomyShopMarketUtils.haggle_chance(0.6, true), 0.55),
        str(EconomyShopMarketUtils.haggle_chance(0.6, true)))
    _check("跌 + 不对口不额外扣", is_equal_approx(EconomyShopMarketUtils.haggle_chance(0.6, false), 0.40),
        str(EconomyShopMarketUtils.haggle_chance(0.6, false)))

    var _in_range: bool = true
    for _market: float in [0.0, 0.6, 1.0, 1.5, 2.0]:
        for _matched: bool in [true, false]:
            var _chance: float = EconomyShopMarketUtils.haggle_chance(_market, _matched)
            if _chance < 0.40 - 0.0001 or _chance > 0.85 + 0.0001:
                _in_range = false
    _check("成功率都夹在 0.40~0.85", _in_range)
    _check("下界常量 0.40", is_equal_approx(EconomyShopMarketUtils.HAGGLE_MIN, 0.40))
    _check("上界常量 0.85", is_equal_approx(EconomyShopMarketUtils.HAGGLE_MAX, 0.85))


# ---------------------------------------------------------------- 行情

# 行情表最多 2 种货，倍数只有 1.5 或 0.6；两座城都查
func _test_market_shape() -> void :
    var _too_many: int = 0
    var _bad_mult: int = 0
    var _empty_days: int = 0
    for _code: String in [_city_a, _city_b]:
        if StringUtils.is_empty(_code):
            continue
        for _day in range(1, 121):
            var _market: Dictionary = EconomyShopMarketUtils.get_market(_code, _day)
            if _market.size() > 2:
                _too_many += 1
            if _market.is_empty():
                _empty_days += 1
            for _goods_uid: String in _market.keys():
                var _mult: float = float(_market[_goods_uid])
                if not (is_equal_approx(_mult, EconomyShopMarketUtils.MARKET_UP)
                        or is_equal_approx(_mult, EconomyShopMarketUtils.MARKET_DOWN)):
                    _bad_mult += 1
    _check("行情表最多 2 种货", _too_many == 0, "超标 " + str(_too_many) + " 天")
    _check("行情倍数只有 1.5 或 0.6", _bad_mult == 0, "异常 " + str(_bad_mult) + " 条")
    _check("有杂货铺的城每天都有行情", _empty_days == 0, "空 " + str(_empty_days) + " 天")


# 连跌 2 天后，第 3 天不许再跌
func _test_market_down_streak() -> void :
    var _bad_streak: int = 0
    var _checked: int = 0
    for _code: String in [_city_a, _city_b]:
        if StringUtils.is_empty(_code):
            continue
        for _day in range(1, 121):
            var _today: Dictionary = EconomyShopMarketUtils.get_market(_code, _day)
            for _goods_uid: String in _today.keys():
                if not is_equal_approx(float(_today[_goods_uid]), EconomyShopMarketUtils.MARKET_DOWN):
                    continue
                var _next: Dictionary = EconomyShopMarketUtils.get_market(_code, _day + 1)
                if not _next.has(_goods_uid):
                    continue
                if not is_equal_approx(float(_next[_goods_uid]), EconomyShopMarketUtils.MARKET_DOWN):
                    continue
                # 已经连跌 2 天，第 3 天必须不是跌
                var _third: Dictionary = EconomyShopMarketUtils.get_market(_code, _day + 2)
                _checked += 1
                if _third.has(_goods_uid) and is_equal_approx(float(_third[_goods_uid]), EconomyShopMarketUtils.MARKET_DOWN):
                    _bad_streak += 1
    _check("连跌 2 天后第 3 天不再跌", _bad_streak == 0, "越界 " + str(_bad_streak) + " 次 / 共查 " + str(_checked) + " 组")
    _check("测试期内确实出现过连跌 2 天", _checked > 0, "共查 " + str(_checked) + " 组")


func _test_market_text() -> void :
    var _ok: bool = true
    var _shown: int = 0
    for _day in range(1, 61):
        var _market: Dictionary = EconomyShopMarketUtils.get_market(_city_a, _day)
        var _text: String = EconomyShopMarketUtils.get_market_text(_city_a, _day)
        if _market.is_empty():
            if StringUtils.is_not_empty(_text):
                _ok = false
            continue
        if StringUtils.is_empty(_text):
            _ok = false
            continue
        if not (_text.contains(EconomyShopMarketUtils.MARKET_TEXT_UP)
                or _text.contains(EconomyShopMarketUtils.MARKET_TEXT_DOWN)):
            _ok = false
        # 只有一种货时文字必须正好是「货名 涨 / 跌」
        if _market.size() == 1:
            var _only_uid: String = str(_market.keys()[0])
            var _want_word: String = (
                EconomyShopMarketUtils.MARKET_TEXT_UP
                if float(_market[_only_uid]) > 1.0
                else EconomyShopMarketUtils.MARKET_TEXT_DOWN
            )
            var _want: String = EconomyPriceUtils.get_goods_name(_only_uid) + " " + _want_word
            if _text != _want:
                _ok = false
                printerr("    行情文字对不上：", _text, " ≠ ", _want)
        _shown += 1
    _check("行情文字每天都有且带涨/跌", _ok, "看了 " + str(_shown) + " 天")
    _check("没有行情的城文字为空", StringUtils.is_empty(EconomyShopMarketUtils.get_market_text("", 1)))
    _check("不存在的城文字为空", StringUtils.is_empty(EconomyShopMarketUtils.get_market_text("NO_SUCH_CITY", 1)))


# 同一天同一座城调两次，结果必须一模一样
func _test_same_day_fixed() -> void :
    var _same_market: bool = true
    for _day in range(1, 61):
        if EconomyShopMarketUtils.get_market(_city_a, _day) != EconomyShopMarketUtils.get_market(_city_a, _day):
            _same_market = false
    _check("同一座城同一天行情调两次一样", _same_market)
    var _ok: bool = true
    for _day in range(1, 31):
        if EconomyShopMarketUtils.get_market_tomorrow(_city_a, _day) != EconomyShopMarketUtils.get_market(_city_a, _day + 1):
            _ok = false
    _check("明天的行情等于第二天的行情", _ok)


# 换一天结果会变
func _test_day_changes() -> void :
    var _market_changed: int = 0
    var _crowd_changed: int = 0
    var _last_market: Dictionary = EconomyShopMarketUtils.get_market(_city_a, 1)
    var _last_crowd: String = EconomyShopMarketUtils.get_crowd(_city_a, 1)
    for _day in range(2, 61):
        var _market: Dictionary = EconomyShopMarketUtils.get_market(_city_a, _day)
        var _crowd: String = EconomyShopMarketUtils.get_crowd(_city_a, _day)
        if _market != _last_market:
            _market_changed += 1
        if _crowd != _last_crowd:
            _crowd_changed += 1
        _last_market = _market
        _last_crowd = _crowd
    _check("换一天行情会变", _market_changed >= 10, "变了 " + str(_market_changed) + " 次 / 59 天")
    _check("换一天客群会变", _crowd_changed >= 10, "变了 " + str(_crowd_changed) + " 次 / 59 天")


# ---------------------------------------------------------------- 包圆

func _test_caravan_cooldown() -> void :
    _check("包圆概率常量 0.40", is_equal_approx(EconomyShopMarketUtils.CARAVAN_CHANCE, 0.40))
    # 定稿第 4 节：每场开张 40% 出现，没有冷却；同一天最多来一次
    _check("包圆没有冷却", EconomyShopMarketUtils.CARAVAN_COOLDOWN_DAYS == 0)
    var _last_day: int = 20
    _check("同一天不来第二次",
        not EconomyShopMarketUtils.caravan_comes(_city_a, _last_day, _last_day))
    var _any_after: bool = false
    for _day in range(_last_day + 1, _last_day + 60):
        if EconomyShopMarketUtils.caravan_comes(_city_a, _day, _last_day):
            _any_after = true
    _check("第二天起照常掷 40%", _any_after)


func _test_caravan_rate() -> void :
    # 裸概率该接近 40%；单城 300 天噪声大（±3%），所以把有杂货铺的城全算进来
    var _total: int = 0
    var _hit: int = 0
    for _code in EconomyPriceUtils.get_grocery_location_code_list():
        var _city: String = str(_code)
        for _day in range(1, 301):
            _total += 1
            if EconomyShopMarketUtils.caravan_comes(_city, _day, 0):
                _hit += 1
    var _rate: float = float(_hit) / float(maxi(_total, 1))
    print("  包圆裸概率 ", _hit, "/", _total, " = ", snappedf(_rate * 100.0, 0.1), "%")
    _check("包圆裸概率约 40%（36%~44%）", _rate >= 0.36 and _rate <= 0.44,
        "实际 " + str(snappedf(_rate * 100.0, 0.1)) + "%")
    _check("包圆裸概率不是 0 也不是 100%", _hit > 0 and _hit < _total)

    # 按「来过就记 last_day」真跑一遍：没有冷却，60 天应落在 40%（24 次）上下
    var _count: int = 0
    var _last_day: int = 0
    for _day in range(1, 61):
        if EconomyShopMarketUtils.caravan_comes(_city_a, _day, _last_day):
            _count += 1
            _last_day = _day
    print("  包圆 60 天 = ", _count, " 次")
    _check("60 天来 14~34 次（40% 上下）", _count >= 14 and _count <= 34, "实际 " + str(_count) + " 次")


func _test_no_city() -> void :
    _check("空城行情是空表", EconomyShopMarketUtils.get_market("", 1).is_empty())
    _check("空城客群是空串", StringUtils.is_empty(EconomyShopMarketUtils.get_crowd("", 1)))
    _check("不存在的城行情是空表", EconomyShopMarketUtils.get_market("NO_SUCH_CITY", 1).is_empty())
    _check("空城不来商人", not EconomyShopMarketUtils.caravan_comes("", 1, 0))


# 打印两座城连续 30 天的行情和客群，肉眼看看分布均不均
func _print_30_days() -> void :
    for _code: String in [_city_a, _city_b]:
        if StringUtils.is_empty(_code):
            continue
        print("=== ", _code, " 连续 30 天 ===")
        var _crowd_count: Dictionary = {}
        for _day in range(1, 31):
            var _crowd: String = EconomyShopMarketUtils.get_crowd(_code, _day)
            _crowd_count[_crowd] = int(_crowd_count.get(_crowd, 0)) + 1
            print(
                "  day ", _day,
                " 行情[", EconomyShopMarketUtils.get_market_text(_code, _day), "]",
                " 今天 ", EconomyShopMarketUtils.get_crowd_name(_crowd),
                " 明天 ", EconomyShopMarketUtils.get_crowd_tomorrow(_code, _day)
            )
        print("  客群分布 ", _crowd_count)
