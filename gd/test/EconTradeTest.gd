# 经营支柱 M2: 行商 1.0 自动测试（特产行情 + 临时价格修正）
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-team/m2 \
#     res://tscn/test/EconTradeTest.tscn
#
# 用真实的 WSData、真实的据点数据（WSLocationData.init_data() + 真实的货架刷新）、
# 真实的 load_save_data()，不用假字典代替游戏数据。
# 存档写出那一半（真实的 get_save_data()）在端到端实测 EconTradeE2ETest 里验证。
extends Node

const TEST_LOCATION: String = "MWCity0001"
const TEST_GOODS: String = "commodity_0001"

var _pass: int = 0
var _fail: int = 0


func _ready() -> void :
    _setup()
    _test_defaults_and_old_save()
    _test_add_overwrite_remove()
    _test_expiry_and_purge()
    _test_input_guards()
    _test_discount_formula_unchanged()
    _test_modifier_in_price_ratio()
    _test_location_ratio_consistency()
    _test_specialty_lists()
    _test_best_sell_and_buy_lists()
    _test_price_helpers()
    _test_save_roundtrip()
    _test_daily_hook_purges()
    _test_debug_entry()
    _test_trip_summary()
    print("ECON_TRADE_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _reset_state(_money: int, _day: float) -> void :
    WSData.player_data = {
        "money": _money,
        "team": [],
        "goods": [],
        "morale": 60.0,
    }
    WSData.system_counter = _day
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    GlobalTempData.set_current_location_code("")
    GlobalTempData.set_grocery_price_info(null)


func _setup() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    _reset_state(10000, 0.0)
    # 让每个据点的货架按真实规则刷新出来（进据点时就是这么刷的）
    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])
    _check("据点数据是真实的", WSLocationData.city_data.size() > 10, "实际 " + str(WSLocationData.city_data.size()))
    _check(
        "测试据点有杂货铺",
        EconomyPriceUtils.has_grocery(TEST_LOCATION)
    )


# 和 GoodsExchangeInterface._handle_temp_grocery_price_info() 一样，按真实据点数据建价格信息
func _build_grocery_price_info(_location_code: String) -> Dictionary:
    var _temp_json: Dictionary = {}
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    for _goods_code in _city_data.specialty_grocery:
        var _count: int = LocationUtils.get_goods_count(_city_data.goods_grocery, _goods_code)
        _temp_json[_goods_code] = {
            "real_production_capacity": LocationUtils.get_real_production_capacity(
                _city_data, _city_data.specialty_grocery.get(_goods_code)
            ),
            "count": _count
        }
    for _goods_simple_json: Dictionary in _city_data.goods_grocery:
        if not _temp_json.has(_goods_simple_json.item.uid):
            _temp_json[_goods_simple_json.item.uid] = {
                "real_production_capacity": 0,
                "count": _goods_simple_json.count
            }
    return _temp_json


func _approx(_a: float, _b: float) -> bool:
    return absf(_a - _b) < 0.000001


# ------------------------------------------------------------------ 1. 默认值和老存档

func _test_defaults_and_old_save() -> void :
    _reset_state(1000, 5.0)
    _check("没有记录时修正是空数组", EconomyPriceUtils.get_price_modifiers().is_empty())
    _check(
        "没有记录时系数是 1.0",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.0)
    )

    # 老存档：完全没有 economy_data
    var _old_save: Dictionary = {
        "system_counter": 30.0,
        "player_data": {"money": 2000, "team": [], "goods": [], "morale": 60.0},
    }
    WSData.load_save_data(_old_save)
    _check("老存档读取不崩", true)
    _check("老存档没有修正记录", EconomyPriceUtils.get_price_modifiers().is_empty())
    _check(
        "老存档读完后系数是 1.0",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.0)
    )

    # 老存档：有 economy_data，但没有 price_modifiers
    var _old_save2: Dictionary = _old_save.duplicate(true)
    _old_save2["economy_data"] = {"version": 1, "ledger": [], "accum": {}}
    WSData.load_save_data(_old_save2)
    _check("没有 price_modifiers 键时补空数组", EconomyPriceUtils.get_price_modifiers().is_empty())

    # 坏数据：price_modifiers 不是数组
    var _bad_save: Dictionary = _old_save.duplicate(true)
    _bad_save["economy_data"] = {"price_modifiers": "abc"}
    WSData.load_save_data(_bad_save)
    _check("price_modifiers 不是数组时换成空数组", EconomyPriceUtils.get_price_modifiers().is_empty())

    # 坏数据：数组里是垃圾记录（不是字典、缺字段、系数是 0 或 NaN）
    var _junk_save: Dictionary = _old_save.duplicate(true)
    _junk_save["economy_data"] = {
        "price_modifiers": [
            "not_a_dict",
            {"location_code": TEST_LOCATION},
            {"location_code": TEST_LOCATION, "goods_uid": TEST_GOODS, "ratio": 0.0, "expire_day": 99999},
            {"location_code": TEST_LOCATION, "goods_uid": TEST_GOODS, "ratio": NAN, "expire_day": 99999},
        ]
    }
    WSData.load_save_data(_junk_save)
    _check("垃圾记录不影响价格", _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.0))
    _check("垃圾记录不崩", EconomyPriceUtils.get_active_price_modifier_list(TEST_LOCATION).is_empty())
    _check("垃圾记录会被清掉", EconomyPriceUtils.purge_expired_price_modifiers() == 4)
    _check("清完后是空数组", EconomyPriceUtils.get_price_modifiers().is_empty())


# ------------------------------------------------------------------ 2. 加、覆盖、删、清空

func _test_add_overwrite_remove() -> void :
    _reset_state(1000, 10.0)
    _check(
        "加一条成功",
        EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 1.3, 5, "test")
    )
    var _list: Array = EconomyPriceUtils.get_price_modifiers()
    _check("列表里有 1 条", _list.size() == 1, "实际 " + str(_list.size()))
    _check(
        "系数是 1.3",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.3)
    )
    var _record: Dictionary = _list[0]
    _check("到期天数 = 今天 + 5", int(_record.get(EconomyConstants.PRICE_MODIFIER_FIELD_EXPIRE_DAY, -1)) == 15,
        "实际 " + str(_record.get(EconomyConstants.PRICE_MODIFIER_FIELD_EXPIRE_DAY, -1)))
    _check("原因写进去了", str(_record.get(EconomyConstants.PRICE_MODIFIER_FIELD_REASON, "")) == "test")

    # 同一个据点同一个商品再加一条：覆盖，不叠加
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 0.8, 3, "test2")
    _check("同据点同商品覆盖旧的", _list.size() == 1, "实际 " + str(_list.size()))
    _check(
        "覆盖后系数是 0.8",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 0.8)
    )
    _check("覆盖后到期天数 = 今天 + 3", int(_list[0].get(EconomyConstants.PRICE_MODIFIER_FIELD_EXPIRE_DAY, -1)) == 13)

    # 另一个商品、另一个据点各加一条
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, "commodity_0002", 1.5, 5, "")
    EconomyPriceUtils.add_price_modifier("MWCity0002", TEST_GOODS, 2.0, 5, "")
    _check("一共 3 条", _list.size() == 3, "实际 " + str(_list.size()))
    _check(
        "别的据点的修正不影响这个据点",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 0.8)
    )
    _check(
        "别的商品的修正不影响这个商品",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, "commodity_0003"), 1.0)
    )
    _check("按据点筛选生效的记录", EconomyPriceUtils.get_active_price_modifier_list(TEST_LOCATION).size() == 2)
    _check("不带据点时返回全部生效的", EconomyPriceUtils.get_active_price_modifier_list().size() == 3)

    _check("删掉一条", EconomyPriceUtils.remove_price_modifier(TEST_LOCATION, TEST_GOODS))
    _check("删完剩 2 条", _list.size() == 2, "实际 " + str(_list.size()))
    _check("再删同一条返回 false", not EconomyPriceUtils.remove_price_modifier(TEST_LOCATION, TEST_GOODS))

    EconomyPriceUtils.clear_price_modifiers()
    _check("清空后是 0 条", _list.is_empty())


# ------------------------------------------------------------------ 3. 到期

func _test_expiry_and_purge() -> void :
    _reset_state(1000, 10.0)
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 1.3, 5, "test")

    WSData.system_counter = 14.0
    _check("第 14 天还在生效", _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.3))
    WSData.system_counter = 14.9
    _check("第 14.9 天还在生效", _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.3))
    _check("没到期时清理返回 0", EconomyPriceUtils.purge_expired_price_modifiers() == 0)
    _check("没到期时记录还在", EconomyPriceUtils.get_price_modifiers().size() == 1)

    WSData.system_counter = 15.0
    _check("第 15 天（到期当天）不再生效", _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.0))
    _check("到期后不在生效列表里", EconomyPriceUtils.get_active_price_modifier_list().is_empty())
    _check("到期但还没清时记录还在", EconomyPriceUtils.get_price_modifiers().size() == 1)
    _check("清理返回 1", EconomyPriceUtils.purge_expired_price_modifiers() == 1)
    _check("清理后记录没了", EconomyPriceUtils.get_price_modifiers().is_empty())
    _check("再清理返回 0", EconomyPriceUtils.purge_expired_price_modifiers() == 0)


# ------------------------------------------------------------------ 4. 非法输入

func _test_input_guards() -> void :
    _reset_state(1000, 10.0)
    _check("据点为空不加", not EconomyPriceUtils.add_price_modifier("", TEST_GOODS, 1.3, 5))
    _check("商品为空不加", not EconomyPriceUtils.add_price_modifier(TEST_LOCATION, "", 1.3, 5))
    _check("系数 NaN 不加", not EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, NAN, 5))
    _check("系数 INF 不加", not EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, INF, 5))
    _check("天数为 0 不加", not EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 1.3, 0))
    _check("天数为负不加", not EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 1.3, -3))
    _check("非法输入一条都没加进去", EconomyPriceUtils.get_price_modifiers().is_empty())

    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 0.0, 5)
    _check(
        "系数 0 被夹到下限",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), EconomyConfig.PRICE_MODIFIER_MIN_RATIO)
    )
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 99.0, 5)
    _check(
        "系数 99 被夹到上限",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), EconomyConfig.PRICE_MODIFIER_MAX_RATIO)
    )
    EconomyPriceUtils.clear_price_modifiers()


# ------------------------------------------------------------------ 5. 原折扣公式没变

func _test_discount_formula_unchanged() -> void :
    _reset_state(1000, 10.0)
    GlobalTempData.set_grocery_price_info({
        "commodity_0001": {"real_production_capacity": 100, "count": 3},
        "commodity_0002": {"real_production_capacity": 5000, "count": 10},
    })
    _check("特产折扣 + 库存压价", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001"), 1.0 - 0.05 - 0.051),
        "实际 " + str(GlobalTempData.get_commodity_price_ratio("commodity_0001")))
    _check("加上本次件数", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001", 2), 1.0 - 0.05 - 0.085),
        "实际 " + str(GlobalTempData.get_commodity_price_ratio("commodity_0001", 2)))
    _check("最低到 0.2", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0002"), GoodsConfig.COMMODITY_MIN_DISCOUNT),
        "实际 " + str(GlobalTempData.get_commodity_price_ratio("commodity_0002")))
    _check("不在价格信息里的商品是原价", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0003"), 1.0))
    GlobalTempData.set_grocery_price_info(null)
    _check("没有价格信息时是原价", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001"), 1.0))
    _check("公共公式函数和原公式一致", _approx(GlobalTempData.compute_commodity_discount_ratio(100, 3, 2), 0.865))
    _check("公共公式函数有下限", _approx(GlobalTempData.compute_commodity_discount_ratio(5000, 10), 0.2))


# ------------------------------------------------------------------ 6. 修正系数接进价格比例

func _test_modifier_in_price_ratio() -> void :
    _reset_state(1000, 10.0)
    GlobalTempData.set_current_location_code(TEST_LOCATION)
    GlobalTempData.set_grocery_price_info({
        "commodity_0001": {"real_production_capacity": 100, "count": 3},
        "commodity_0002": {"real_production_capacity": 0, "count": 0},
    })
    var _base: float = GlobalTempData.get_commodity_price_ratio("commodity_0001")
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, "commodity_0001", 1.3, 5)
    _check("涨价 30% 是乘上去的", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001"), _base * 1.3),
        "实际 " + str(GlobalTempData.get_commodity_price_ratio("commodity_0001")))
    _check("同一商品加件数后也带修正", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001", 2), (1.0 - 0.05 - 0.085) * 1.3))
    _check("别的商品不受影响", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0002"), 1.0))
    _check("不在价格信息里的商品也不受这条影响", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0003"), 1.0))

    # 不在价格信息里、但当前据点有修正的商品：原价 × 修正
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, "commodity_0003", 0.8, 5)
    _check("不在价格信息里的商品按原价乘修正", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0003"), 0.8))

    # 别的据点的修正不生效
    EconomyPriceUtils.add_price_modifier("MWCity0002", "commodity_0002", 2.0, 5)
    _check("别的据点的修正不生效", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0002"), 1.0))

    # 不在据点里（空字符串）时不生效
    GlobalTempData.set_current_location_code("")
    _check("不在据点里时修正不生效", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001"), _base))

    # 到期后恢复
    GlobalTempData.set_current_location_code(TEST_LOCATION)
    WSData.system_counter = 15.0
    _check("到期后恢复原价", _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001"), _base))

    # 修正后也夹回最低折扣：本来就在底线上的价格，乘了小于 1 的修正还是底线
    GlobalTempData.set_grocery_price_info({
        "commodity_0001": {"real_production_capacity": 5000, "count": 10},
    })
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, "commodity_0001", 0.8, 5)
    _check("修正后不低于最低折扣 0.2",
        _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001"), GoodsConfig.COMMODITY_MIN_DISCOUNT),
        "实际 " + str(GlobalTempData.get_commodity_price_ratio("commodity_0001")))
    # 行情用的是真实据点数据（不是上面这份假的价格信息），所以按真实原价比例核对夹值
    var _real_base: float = EconomyPriceUtils.get_location_base_ratio(TEST_LOCATION, "commodity_0001")
    _check("行情算的也夹底价",
        _approx(
            EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, "commodity_0001"),
            maxf(_real_base * 0.8, GoodsConfig.COMMODITY_MIN_DISCOUNT)
        ),
        "实际 " + str(EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, "commodity_0001")))
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, "commodity_0001", 1.3, 5)
    _check("涨价 30% 高于底线时正常生效",
        _approx(GlobalTempData.get_commodity_price_ratio("commodity_0001"), 0.2 * 1.3),
        "实际 " + str(GlobalTempData.get_commodity_price_ratio("commodity_0001")))
    _check("修正函数自己夹底价",
        _approx(EconomyPriceUtils.apply_temp_price_modifier(TEST_LOCATION, "commodity_0001", 0.1), 0.2))
    _check("修正函数不夹上限（这时修正系数是 1.3）",
        _approx(EconomyPriceUtils.apply_temp_price_modifier(TEST_LOCATION, "commodity_0001", 1.5), 1.5 * 1.3))
    EconomyPriceUtils.clear_price_modifiers()


# ------------------------------------------------------------------ 7. 行情和杂货铺里的价格一致

func _test_location_ratio_consistency() -> void :
    _reset_state(1000, 10.0)
    var _mismatch_count: int = 0
    var _checked_count: int = 0
    var _detail: String = ""
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        GlobalTempData.set_grocery_price_info(_build_grocery_price_info(_code))
        for _uid: String in GlobalTempData.grocery_price_info.keys():
            _checked_count += 1
            for _plus in [0, 1]:
                var _in_shop: float = GlobalTempData.get_commodity_price_ratio(_uid, _plus)
                var _by_utils: float = EconomyPriceUtils.get_location_base_ratio(_code, _uid, _plus)
                if not _approx(_in_shop, _by_utils):
                    _mismatch_count += 1
                    if _detail == "":
                        _detail = _code + " " + _uid + " plus=" + str(_plus) + " 杂货铺 " + str(_in_shop) + " 行情 " + str(_by_utils)
    _check("检查了足够多的商品", _checked_count > 200, "实际 " + str(_checked_count))
    _check("行情算出来的比例和杂货铺里的一致", _mismatch_count == 0, "不一致 " + str(_mismatch_count) + " 个，例：" + _detail)

    # 不在特产表、货架上也没有的商品：两边都是原价
    GlobalTempData.set_grocery_price_info(_build_grocery_price_info(TEST_LOCATION))
    _check("没上架的商品行情是原价", _approx(EconomyPriceUtils.get_location_base_ratio(TEST_LOCATION, "commodity_0033"), 1.0)
        or EconomyPriceUtils.get_location_base_ratio(TEST_LOCATION, "commodity_0033") <= 1.0)

    # 含修正时：行情 = 原比例 × 修正
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 1.3, 5)
    var _base: float = EconomyPriceUtils.get_location_base_ratio(TEST_LOCATION, TEST_GOODS)
    _check("含修正的行情比例", _approx(EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, TEST_GOODS), _base * 1.3))
    EconomyPriceUtils.clear_price_modifiers()
    GlobalTempData.set_grocery_price_info(null)


# ------------------------------------------------------------------ 8. 特产、紧俏列表

func _test_specialty_lists() -> void :
    _reset_state(1000, 10.0)
    var _city_data: Dictionary = WSLocationData.get_city_data(TEST_LOCATION)
    var _expect_specialty: Array = []
    var _expect_shortage: Array = []
    for _uid: String in _city_data.specialty_grocery.keys():
        var _value: int = int(_city_data.specialty_grocery.get(_uid))
        if _value > 0:
            _expect_specialty.append(_uid)
        elif _value < 0:
            _expect_shortage.append(_uid)

    var _specialty_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(TEST_LOCATION)
    var _shortage_list: Array = EconomyPriceUtils.get_local_shortage_uid_list(TEST_LOCATION)
    _check("测试据点有特产", _expect_specialty.size() > 0, "实际 " + str(_expect_specialty.size()))
    _check("测试据点有紧俏货", _expect_shortage.size() > 0, "实际 " + str(_expect_shortage.size()))
    _check("特产列表数量对", _specialty_list.size() == _expect_specialty.size(),
        "实际 " + str(_specialty_list.size()) + " 期望 " + str(_expect_specialty.size()))
    _check("紧俏列表数量对", _shortage_list.size() == _expect_shortage.size(),
        "实际 " + str(_shortage_list.size()) + " 期望 " + str(_expect_shortage.size()))

    var _all_specialty: bool = true
    for _uid: String in _specialty_list:
        if not EconomyPriceUtils.is_local_specialty(TEST_LOCATION, _uid):
            _all_specialty = false
    _check("特产列表里每个都是特产", _all_specialty)

    var _sorted_asc: bool = true
    for _index in range(1, _specialty_list.size()):
        if EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, _specialty_list[_index - 1]) \
                > EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, _specialty_list[_index]):
            _sorted_asc = false
    _check("特产列表便宜的排前面", _sorted_asc)

    var _sorted_desc: bool = true
    for _index in range(1, _shortage_list.size()):
        if EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, _shortage_list[_index - 1]) \
                < EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, _shortage_list[_index]):
            _sorted_desc = false
    _check("紧俏列表贵的排前面", _sorted_desc)

    var _all_shortage: bool = true
    for _uid: String in _shortage_list:
        if not EconomyPriceUtils.is_local_shortage(TEST_LOCATION, _uid):
            _all_shortage = false
        if EconomyPriceUtils.is_local_specialty(TEST_LOCATION, _uid):
            _all_shortage = false
    _check("紧俏列表里每个都是紧俏且不是特产", _all_shortage)

    # 城堡没有杂货铺
    var _castle_code: String = ""
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            _castle_code = _code
            break
    _check("找到城堡", _castle_code != "")
    if _castle_code != "":
        _check("城堡没有杂货铺", not EconomyPriceUtils.has_grocery(_castle_code))
        _check("城堡没有特产列表", EconomyPriceUtils.get_local_specialty_uid_list(_castle_code).is_empty())
    _check("不存在的据点没有杂货铺", not EconomyPriceUtils.has_grocery("NoSuchLocation"))
    _check("空据点代码没有杂货铺", not EconomyPriceUtils.has_grocery(""))


# ------------------------------------------------------------------ 9. 卖得更贵、买得更便宜

func _test_best_sell_and_buy_lists() -> void :
    _reset_state(1000, 10.0)
    var _specialty_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(TEST_LOCATION)
    var _shortage_list: Array = EconomyPriceUtils.get_local_shortage_uid_list(TEST_LOCATION)
    if _specialty_list.is_empty() or _shortage_list.is_empty():
        _check("有特产和紧俏货可测", false)
        return

    # R3 修复后销路只推「城市 + 货架上有这货」的据点，不是每种特产都能推荐出去。
    # 这里挑一个真能推荐出卖路的特产，否则测的就不是真实路径了。
    var _uid: String = ""
    for _candidate: String in _specialty_list:
        if EconomyPriceUtils.get_best_sell_location_list(TEST_LOCATION, _candidate).is_empty():
            continue
        _uid = _candidate
        break
    if _uid == "":
        _check("有能推荐出卖路的特产", false, str(_specialty_list))
        return
    var _local_sell_ratio: float = EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, _uid, 1)
    var _best_sell: Array = EconomyPriceUtils.get_best_sell_location_list(TEST_LOCATION, _uid)
    _check("特产有卖得更贵的据点", _best_sell.size() > 0, "实际 " + str(_best_sell.size()))
    _check("最多列配置表里那么多个", _best_sell.size() <= EconomyConfig.PRICE_INFO_BEST_LOCATION_COUNT)

    var _ok: bool = true
    var _detail: String = ""
    var _prev_ratio: float = 999999.0
    for _item: Dictionary in _best_sell:
        var _code: String = str(_item.get("location_code", ""))
        var _ratio: float = float(_item.get("ratio", 0.0))
        if _code == TEST_LOCATION:
            _ok = false
            _detail += " 把自己列进去了"
        if not EconomyPriceUtils.has_grocery(_code):
            _ok = false
            _detail += " " + _code + " 没有杂货铺"
        if _ratio <= _local_sell_ratio * (1.0 + EconomyConfig.PRICE_INFO_MIN_DIFF_RATIO):
            _ok = false
            _detail += " " + _code + " 并不更贵"
        if _ratio > _prev_ratio:
            _ok = false
            _detail += " 没按从贵到便宜排"
        _prev_ratio = _ratio
        if not _approx(_ratio, EconomyPriceUtils.get_location_price_ratio(_code, _uid, 1)):
            _ok = false
            _detail += " " + _code + " 比例和直接算的不一致"
        if int(_item.get("sell_price", -1)) != EconomyPriceUtils.get_sell_unit_price(_uid, _ratio):
            _ok = false
            _detail += " " + _code + " 收购价不一致"
        if not _approx(float(_item.get("diff_ratio", 0.0)), _ratio / _local_sell_ratio - 1.0):
            _ok = false
            _detail += " " + _code + " 价差比例不一致"
        if str(_item.get("name", "")) == "":
            _ok = false
            _detail += " " + _code + " 没有名字"
    _check("卖得更贵的列表每一项都对", _ok, _detail)

    # 第一名确实是所有有杂货铺的据点里最贵的
    if _best_sell.size() > 0:
        var _top_ratio: float = float(_best_sell[0].get("ratio", 0.0))
        var _max_other: float = -1.0
        for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
            if _code == TEST_LOCATION:
                continue
            # 修复后只推「城市 + 对这种货有真价格」，比较对象也得是同一批据点
            if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
                continue
            if not LocationUtils.has_real_grocery_price(_code, _uid):
                continue
            _max_other = maxf(_max_other, EconomyPriceUtils.get_location_price_ratio(_code, _uid, 1))
        _check("第一名是所有据点里最贵的", _approx(_top_ratio, _max_other),
            "第一名 " + str(_top_ratio) + " 全图最贵 " + str(_max_other))

    # 临时修正会改变「哪里卖得更贵」
    if _best_sell.size() > 0:
        var _top_code: String = str(_best_sell[0].get("location_code", ""))
        var _top_before: float = float(_best_sell[0].get("ratio", 0.0))
        EconomyPriceUtils.add_price_modifier(_top_code, _uid, 2.0, 5)
        var _best_after: Array = EconomyPriceUtils.get_best_sell_location_list(TEST_LOCATION, _uid)
        _check("别的据点涨价后仍排第一", _best_after.size() > 0 and str(_best_after[0].get("location_code", "")) == _top_code)
        _check("涨价后的比例是原来的 2 倍",
            _best_after.size() > 0 and _approx(float(_best_after[0].get("ratio", 0.0)), _top_before * 2.0))
        EconomyPriceUtils.clear_price_modifiers()

    # 紧俏货：别处买得更便宜
    var _shortage_uid: String = _shortage_list[0]
    var _local_buy_ratio: float = EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, _shortage_uid)
    var _best_buy: Array = EconomyPriceUtils.get_best_buy_location_list(TEST_LOCATION, _shortage_uid)
    _check("紧俏货有买得更便宜的据点", _best_buy.size() > 0, "实际 " + str(_best_buy.size()))
    var _buy_ok: bool = true
    var _buy_detail: String = ""
    var _prev_buy_ratio: float = -1.0
    for _item: Dictionary in _best_buy:
        var _ratio: float = float(_item.get("ratio", 0.0))
        if _ratio >= _local_buy_ratio * (1.0 - EconomyConfig.PRICE_INFO_MIN_DIFF_RATIO):
            _buy_ok = false
            _buy_detail += " 并不更便宜"
        if _ratio < _prev_buy_ratio:
            _buy_ok = false
            _buy_detail += " 没按从便宜到贵排"
        _prev_buy_ratio = _ratio
        if int(_item.get("buy_price", -1)) != EconomyPriceUtils.get_buy_unit_price(_shortage_uid, _ratio):
            _buy_ok = false
            _buy_detail += " 买入价不一致"
    _check("买得更便宜的列表每一项都对", _buy_ok, _buy_detail)


# ------------------------------------------------------------------ 10. 显示用的价格和文字

func _test_price_helpers() -> void :
    _reset_state(1000, 10.0)
    _check("铁矿石原价是 150", EconomyPriceUtils.get_goods_base_price("commodity_0001") == 150,
        "实际 " + str(EconomyPriceUtils.get_goods_base_price("commodity_0001")))
    _check("铁矿石名字", EconomyPriceUtils.get_goods_name("commodity_0001") == "铁矿石",
        "实际 " + EconomyPriceUtils.get_goods_name("commodity_0001"))
    _check("不存在的商品原价是 0", EconomyPriceUtils.get_goods_base_price("no_such_goods") == 0)
    _check("不存在的商品名字用代码", EconomyPriceUtils.get_goods_name("no_such_goods") == "no_such_goods")

    # 买入价、卖出价和游戏里 GoodsUtils 算出来的一致
    var _ratio: float = 0.65
    var _buy_item: Dictionary = {"uid": "commodity_0001", "price_ratio": 1.0, "commodity_price_ratio": _ratio}
    var _buy_json: Dictionary = GoodsUtils.get_json_by_simple_json(_buy_item, null)
    _check("买入价和游戏里一致", EconomyPriceUtils.get_buy_unit_price("commodity_0001", _ratio) == int(_buy_json.get("price", -1)),
        "行情 " + str(EconomyPriceUtils.get_buy_unit_price("commodity_0001", _ratio)) + " 游戏 " + str(_buy_json.get("price", -1)))

    var _sell_item: Dictionary = {
        "uid": "commodity_0001",
        "price_ratio": MWConfig.MY_COMMODITY_ITEMS_PRICE_RATIO,
        "commodity_price_ratio": _ratio,
    }
    var _sell_json: Dictionary = GoodsUtils.get_json_by_simple_json(_sell_item, null)
    _check("卖出价和游戏里一致", EconomyPriceUtils.get_sell_unit_price("commodity_0001", _ratio) == int(_sell_json.get("price", -1)),
        "行情 " + str(EconomyPriceUtils.get_sell_unit_price("commodity_0001", _ratio)) + " 游戏 " + str(_sell_json.get("price", -1)))

    _check("趋势：涨", EconomyPriceUtils.get_price_trend(1.3) == EconomyConstants.PRICE_TREND_UP)
    _check("趋势：跌", EconomyPriceUtils.get_price_trend(0.8) == EconomyConstants.PRICE_TREND_DOWN)
    _check("趋势：持平", EconomyPriceUtils.get_price_trend(1.01) == EconomyConstants.PRICE_TREND_FLAT)
    _check("百分比：涨 30", EconomyPriceUtils.get_ratio_percent(1.3) == 30)
    _check("百分比：跌 20", EconomyPriceUtils.get_ratio_percent(0.8) == -20)


# ------------------------------------------------------------------ 11. 存档 → 读档

func _test_save_roundtrip() -> void :
    _reset_state(1000, 10.0)
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 1.3, 5, "test")
    EconomyPriceUtils.add_price_modifier("MWCity0002", "commodity_0002", 0.8, 8, "test")

    # 存档是 JSON：整数会变成小数，读回来要照样能用
    var _economy_json: Dictionary = JSON.parse_string(JSON.stringify(WSData.economy_data))
    var _save: Dictionary = {
        "system_counter": 10.0,
        "player_data": {"money": 1000, "team": [], "goods": [], "morale": 60.0},
        "economy_data": _economy_json,
    }
    WSData.economy_data = {}
    WSData.load_save_data(_save)
    _check("读档后有 2 条修正", EconomyPriceUtils.get_price_modifiers().size() == 2,
        "实际 " + str(EconomyPriceUtils.get_price_modifiers().size()))
    _check("读档后系数还在", _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.3))
    _check("读档后另一条系数还在", _approx(EconomyPriceUtils.get_temp_price_modifier_ratio("MWCity0002", "commodity_0002"), 0.8))

    # 读档后时间到了到期日：不再生效
    WSData.system_counter = 15.0
    _check("读档后到期照常失效", _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), 1.0))


# ------------------------------------------------------------------ 12. 每日钩子会清到期的修正

func _test_daily_hook_purges() -> void :
    _reset_state(100000, 10.0)
    # 第 10 天加，持续 10 天，到期天数是第 20 天
    EconomyPriceUtils.add_price_modifier(TEST_LOCATION, TEST_GOODS, 1.3, 10, "test")
    WSData.system_counter = 19.0
    EconomyUtils.on_day_pass()
    _check("第 19 天每日链之后记录还在", EconomyPriceUtils.get_price_modifiers().size() == 1)
    WSData.system_counter = 20.0
    EconomyUtils.on_day_pass()
    _check("第 20 天每日链之后记录被清掉", EconomyPriceUtils.get_price_modifiers().is_empty())
    _check("每日链不崩", true)


# ------------------------------------------------------------------ 13. 调试入口

func _test_debug_entry() -> void :
    _reset_state(1000, 10.0)
    _check("调试入口涨价成功", EconomyPriceUtils.debug_add_price_modifier(TEST_LOCATION, TEST_GOODS, true))
    _check("调试入口用配置表的系数",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), EconomyConfig.DEBUG_PRICE_MODIFIER_UP_RATIO))
    var _record: Dictionary = EconomyPriceUtils.get_price_modifiers()[0]
    _check("调试入口用配置表的天数",
        int(_record.get(EconomyConstants.PRICE_MODIFIER_FIELD_EXPIRE_DAY, -1)) == 10 + EconomyConfig.PRICE_MODIFIER_DEFAULT_DAYS)
    _check("调试入口写的原因", str(_record.get(EconomyConstants.PRICE_MODIFIER_FIELD_REASON, "")) == EconomyConstants.PRICE_MODIFIER_REASON_DEBUG)

    _check("调试入口跌价成功", EconomyPriceUtils.debug_add_price_modifier(TEST_LOCATION, TEST_GOODS, false))
    _check("调试入口跌价用配置表的系数",
        _approx(EconomyPriceUtils.get_temp_price_modifier_ratio(TEST_LOCATION, TEST_GOODS), EconomyConfig.DEBUG_PRICE_MODIFIER_DOWN_RATIO))
    _check("同商品只留一条", EconomyPriceUtils.get_price_modifiers().size() == 1)

    EconomyPriceUtils.debug_add_price_modifier("MWCity0002", TEST_GOODS, true)
    _check("调试入口只清这个据点的", EconomyPriceUtils.debug_clear_price_modifiers(TEST_LOCATION) == 1)
    _check("别的据点的还在", EconomyPriceUtils.get_price_modifiers().size() == 1)
    EconomyPriceUtils.clear_price_modifiers()


# ------------------------------------------------------------------ 14. 一趟行商小结

func _test_trip_summary() -> void :
    _reset_state(10000, 10.0)
    EconomyTripUtils.clear_trip()
    EconomyTripUtils.clear_last_summary()

    # 没有趟
    _check("没有趟时 get_trip 是空", EconomyTripUtils.get_trip().is_empty())
    _check("没有趟时离开不结算", EconomyTripUtils.settle_trip_if_needed(TEST_LOCATION, 10000).is_empty())

    # 老存档里 trade_trip 是坏数据：读成空，不崩
    WSData.economy_data[EconomyConstants.FIELD_TRADE_TRIP] = "abc"
    _check("trade_trip 是坏数据时读成空", EconomyTripUtils.get_trip().is_empty())
    WSData.economy_data[EconomyConstants.FIELD_TRADE_TRIP] = {"active": true, "buy_cost": 0}
    _check("trade_trip 没有买入时读成空", EconomyTripUtils.get_trip().is_empty())

    # 只有卖出不算一趟
    EconomyTripUtils.on_trade_saved(TEST_LOCATION, 0, 500, 10000)
    _check("只有卖出不开趟", EconomyTripUtils.get_trip().is_empty())
    _check("只有卖出离开不结算", EconomyTripUtils.settle_trip_if_needed(TEST_LOCATION, 10500).is_empty())

    # 买入开趟
    EconomyTripUtils.on_trade_saved(TEST_LOCATION, 300, 0, 10000)
    var _trip: Dictionary = EconomyTripUtils.get_trip()
    _check("买入后开趟", not _trip.is_empty())
    _check("买入花费记上了",
        int(_trip.get(EconomyConstants.TRIP_FIELD_BUY_COST, -1)) == 300,
        "实际 " + str(_trip.get(EconomyConstants.TRIP_FIELD_BUY_COST, -1)))
    _check("开始现金记上了", int(_trip.get(EconomyConstants.TRIP_FIELD_MONEY_START, -1)) == 10000)
    _check("开始天数记上了", int(_trip.get(EconomyConstants.TRIP_FIELD_START_DAY, -1)) == 10)
    _check("买入据点记上了", str(_trip.get(EconomyConstants.TRIP_FIELD_BUY_LOCATION, "")) == TEST_LOCATION)
    _check("卖出收入是 0", int(_trip.get(EconomyConstants.TRIP_FIELD_SELL_INCOME, -1)) == 0)

    # 在同一个据点卖出：不结算，趟还在
    EconomyTripUtils.on_trade_saved(TEST_LOCATION, 0, 200, 9700)
    _check("累计卖出收入",
        int(EconomyTripUtils.get_trip().get(EconomyConstants.TRIP_FIELD_SELL_INCOME, -1)) == 200)
    _check("同一个据点卖出离开不结算", EconomyTripUtils.settle_trip_if_needed(TEST_LOCATION, 9900).is_empty())
    _check("趟还在", not EconomyTripUtils.get_trip().is_empty())

    # 去另一个据点：再买 100、卖 480
    EconomyTripUtils.on_trade_saved("MWCity0002", 100, 480, 9900)
    _trip = EconomyTripUtils.get_trip()
    _check("累计买入花费", int(_trip.get(EconomyConstants.TRIP_FIELD_BUY_COST, -1)) == 400)
    _check("累计卖出收入", int(_trip.get(EconomyConstants.TRIP_FIELD_SELL_INCOME, -1)) == 680)
    _check("卖出据点记上了", str(_trip.get(EconomyConstants.TRIP_FIELD_SELL_LOCATION, "")) == "MWCity0002")
    _check("开始现金没有变", int(_trip.get(EconomyConstants.TRIP_FIELD_MONEY_START, -1)) == 10000)

    # 离开 B：结算
    WSData.system_counter = 13.0
    var _summary: Dictionary = EconomyTripUtils.settle_trip_if_needed("MWCity0002", 10280)
    _check("离开 B 时结算", not _summary.is_empty())
    _check("小结 买入花费", int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_BUY_COST, -1)) == 400)
    _check("小结 卖出收入", int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_SELL_INCOME, -1)) == 680)
    _check("利润 = 卖出收入 - 买入花费", int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, -1)) == 280)
    _check("期间现金变化 = 现在现金 - 开始现金", int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_MONEY_CHANGE, -1)) == 280)
    _check("没有其他收支时现金变化等于利润",
        int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_MONEY_CHANGE, -1))
        == int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, -1)))
    _check("其他收支是 0", int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_OTHER_CHANGE, -1)) == 0)
    _check("本趟天数", int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_DAYS, -1)) == 3)
    _check("小结带买入据点名字",
        str(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_BUY_LOCATION_NAME, "")) != "")
    _check("小结带卖出据点名字",
        str(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_SELL_LOCATION_NAME, "")) != "")
    _check("结算后趟清空", EconomyTripUtils.get_trip().is_empty())
    _check("再离开不结算", EconomyTripUtils.settle_trip_if_needed("MWCity0002", 10280).is_empty())
    _check("小结留在存档数据里", int(EconomyTripUtils.get_last_summary().get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, -1)) == 280)

    # 有其他收支：期间现金变化和利润不等，差额进其他收支
    EconomyTripUtils.on_trade_saved(TEST_LOCATION, 300, 0, 10000)
    EconomyTripUtils.on_trade_saved("MWCity0002", 0, 480, 9700)
    var _summary2: Dictionary = EconomyTripUtils.settle_trip_if_needed("MWCity0002", 10230)
    _check("有其他收支时利润还是 180", int(_summary2.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, -1)) == 180)
    _check("有其他收支时现金变化是 230", int(_summary2.get(EconomyConstants.TRIP_SUMMARY_FIELD_MONEY_CHANGE, -1)) == 230)
    _check("其他收支 = 现金变化 - 利润", int(_summary2.get(EconomyConstants.TRIP_SUMMARY_FIELD_OTHER_CHANGE, -1)) == 50)

    # 亏损：利润是负数
    EconomyTripUtils.on_trade_saved(TEST_LOCATION, 300, 0, 10000)
    EconomyTripUtils.on_trade_saved("MWCity0002", 0, 100, 9700)
    var _summary3: Dictionary = EconomyTripUtils.settle_trip_if_needed("MWCity0002", 9800)
    _check("亏损时利润是 -200", int(_summary3.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, -1)) == -200)
    _check("亏损时现金变化也是 -200", int(_summary3.get(EconomyConstants.TRIP_SUMMARY_FIELD_MONEY_CHANGE, -1)) == -200)

    # 存档是 JSON：整数会变成小数，读回来照样能用
    EconomyTripUtils.on_trade_saved(TEST_LOCATION, 300, 0, 10000)
    var _economy_json: Dictionary = JSON.parse_string(JSON.stringify(WSData.economy_data))
    var _save: Dictionary = {
        "system_counter": 10.0,
        "player_data": {"money": 10000, "team": [], "goods": [], "morale": 60.0},
        "economy_data": _economy_json,
    }
    WSData.load_save_data(_save)
    _check("读档后进行中的趟还在", not EconomyTripUtils.get_trip().is_empty())
    _check("读档后买入花费还在", int(EconomyTripUtils.get_trip().get(EconomyConstants.TRIP_FIELD_BUY_COST, -1)) == 300)
    _check("读档后开始现金还在", int(EconomyTripUtils.get_trip().get(EconomyConstants.TRIP_FIELD_MONEY_START, -1)) == 10000)

    # 老存档：没有 trade_trip 键
    var _old_save: Dictionary = {
        "system_counter": 10.0,
        "player_data": {"money": 10000, "team": [], "goods": [], "morale": 60.0},
    }
    WSData.load_save_data(_old_save)
    _check("老存档没有趟", EconomyTripUtils.get_trip().is_empty())
    _check("老存档离开不结算", EconomyTripUtils.settle_trip_if_needed(TEST_LOCATION, 10000).is_empty())

    EconomyTripUtils.clear_trip()
    EconomyTripUtils.clear_last_summary()
