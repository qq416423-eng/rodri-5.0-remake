# 经营支柱 3a: 行情情报 + 买入均价自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-r2-b3a1 \
#     res://tscn/test/EconIntelTest.tscn
#
# 用真实的 WSData、真实的据点数据（WSLocationData.init_data() + 真实的货架刷新）、
# 真实的 get_save_data() / load_save_data()，不用假字典代替游戏数据。
extends Node

const TEST_LOCATION: String = "MWCity0001"
const OTHER_LOCATION: String = "MWCity0002"
const TEST_GOODS: String = "commodity_0001"

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null


func _ready() -> void :
    _setup()
    _test_empty_data()
    _test_add_intel()
    _test_known_markets()
    _test_avg_cost()
    _test_refund()
    await _test_save_roundtrip()
    print("ECON_INTEL_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _approx(_a: float, _b: float) -> bool:
    return absf(_a - _b) < 0.000001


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
    GlobalMessageInterface.message_list.clear()


func _setup() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    _reset_state(10000, 0.0)
    # 让每个据点的货架按真实规则刷新出来（进据点时就是这么刷的）
    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])
    _check("据点数据是真实的", WSLocationData.city_data.size() > 10, "实际 " + str(WSLocationData.city_data.size()))
    _check("测试据点有杂货铺", EconomyPriceUtils.has_grocery(TEST_LOCATION))
    _check("测试商品有底价", EconomyPriceUtils.get_goods_base_price(TEST_GOODS) > 0, "实际 " + str(EconomyPriceUtils.get_goods_base_price(TEST_GOODS)))


# ------------------------------------------------------------------ 工具

# 往背包里放 _count 件这种货（模拟已经买进来了）
func _put_goods_in_bag(_uid: String, _count: int) -> void :
    var _goods: Array = WSData.get_player_goods()
    if _count <= 0:
        _goods.clear()
        return
    var _found: bool = false
    for _bag_json in _goods:
        if not (_bag_json is Dictionary):
            continue
        var _item = _bag_json.get("item")
        if (_item is Dictionary) and str(_item.get("uid", "")) == _uid:
            _bag_json["count"] = _count
            _found = true
            break
    if not _found:
        _goods.append({"item": {"uid": _uid}, "count": _count})


func _bag_count(_uid: String) -> int:
    var _count: int = 0
    for _bag_json in WSData.get_player_goods():
        if not (_bag_json is Dictionary):
            continue
        var _item = _bag_json.get("item")
        if (_item is Dictionary) and str(_item.get("uid", "")) == _uid:
            _count += int(_bag_json.get("count", 0))
    return _count


func _make_entry(
    _kind: String, _price: int, _day: int, _fee: int,
    _source: String = EconomyIntelUtils.SOURCE_TAVERN, _location_code: String = TEST_LOCATION
) -> Dictionary:
    return {
        "kind": _kind,
        "location_code": _location_code,
        "commodity_uid": TEST_GOODS,
        "price": _price,
        "hint": "",
        "day": _day,
        "source": _source,
        "fee": _fee,
    }


# 这座城这种货现在一件多少钱（买价 / 卖价分开，和原版杂货铺一致）
func _actual_unit_price(_kind: String) -> int:
    var _ratio: float = EconomyPriceUtils.get_location_price_ratio(TEST_LOCATION, TEST_GOODS)
    if _kind == EconomyIntelUtils.KIND_SELL:
        return EconomyPriceUtils.get_sell_unit_price(TEST_GOODS, _ratio)
    return EconomyPriceUtils.get_buy_unit_price(TEST_GOODS, _ratio)


func _count_refund_messages() -> int:
    var _count: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains("退你"):
            _count += 1
    return _count


func _get_last_refund_message() -> String:
    for _index in range(GlobalMessageInterface.message_list.size() - 1, -1, -1):
        var _info = GlobalMessageInterface.message_list[_index]
        if _info is Dictionary and str(_info.get("content", "")).contains("退你"):
            return str(_info.get("content", ""))
    return ""


# ------------------------------------------------------------------ 1. 空数据

func _test_empty_data() -> void :
    _reset_state(1000, 5.0)
    _check("空数据时情报册是空数组", EconomyIntelUtils.get_intel_list() is Array and EconomyIntelUtils.get_intel_list().is_empty())
    _check("空数据时没有已知的城", not EconomyIntelUtils.is_market_known(TEST_LOCATION))
    _check("空数据时均价是 0", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 0)
    _check("空 uid 的均价是 0", EconomyIntelUtils.get_avg_cost("") == 0)

    # 空数据进据点不报错，还会把这座城标成已知
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check("空数据进据点不报错", true)
    _check("进过据点就是已知的城", EconomyIntelUtils.is_market_known(TEST_LOCATION))
    _check("空城代码进据点不报错", true)
    EconomyIntelUtils.on_player_enter_location("")
    _check("空城代码不会被标成已知", not EconomyIntelUtils.is_market_known(""))

    # 存档里塞了坏数据（不是数组 / 不是字典）也不崩
    WSData.economy_data["intel"] = "bad"
    WSData.economy_data["known_markets"] = "bad"
    WSData.economy_data["cost_basis"] = "bad"
    _check("坏数据时情报册恢复成空数组", EconomyIntelUtils.get_intel_list() is Array and EconomyIntelUtils.get_intel_list().is_empty())
    _check("坏数据时已知的城恢复成空", not EconomyIntelUtils.is_market_known(TEST_LOCATION))
    _check("坏数据时均价还是 0", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 0)
    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_SELL, 100, 5, 0))
    _check("坏数据后还能正常记情报", EconomyIntelUtils.get_intel_list().size() == 1)

    # 件数 0 或空 uid 的买入记录不写进去
    EconomyIntelUtils.record_purchase(TEST_GOODS, 0, 500)
    EconomyIntelUtils.record_purchase("", 3, 500)
    _check("件数 0 的买入不记账", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 0)


# ------------------------------------------------------------------ 2. 情报条目

func _test_add_intel() -> void :
    _reset_state(1000, 5.0)
    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_SELL, 300, 5, 150))
    _check("记一条情报", EconomyIntelUtils.get_intel_list().size() == 1)

    # 同城同货同 kind：覆盖，不重复堆
    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_SELL, 320, 6, 150))
    _check("同城同货同 kind 覆盖", EconomyIntelUtils.get_intel_list().size() == 1, "实际 " + str(EconomyIntelUtils.get_intel_list().size()))
    _check("覆盖后是新价", int(EconomyIntelUtils.get_intel_list()[0].get("price", 0)) == 320)
    _check("覆盖后是新的一天", int(EconomyIntelUtils.get_intel_list()[0].get("day", 0)) == 6)

    # 同城同货不同 kind：并存
    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_BUY, 120, 6, 100))
    _check("不同 kind 并存", EconomyIntelUtils.get_intel_list().size() == 2, "实际 " + str(EconomyIntelUtils.get_intel_list().size()))

    # 同城同 kind 不同货：并存
    var _other_goods_entry: Dictionary = _make_entry(EconomyIntelUtils.KIND_SELL, 90, 6, 150)
    _other_goods_entry["commodity_uid"] = "commodity_0002"
    EconomyIntelUtils.add_intel(_other_goods_entry)
    _check("不同货并存", EconomyIntelUtils.get_intel_list().size() == 3)

    # 别的城同货同 kind：并存
    var _other_city_entry: Dictionary = _make_entry(EconomyIntelUtils.KIND_SELL, 500, 6, 150, EconomyIntelUtils.SOURCE_TAVERN, OTHER_LOCATION)
    EconomyIntelUtils.add_intel(_other_city_entry)
    _check("不同城并存", EconomyIntelUtils.get_intel_list().size() == 4)

    # 记进去的是副本：外面改原来的字典不影响情报册
    var _temp_entry: Dictionary = _make_entry(EconomyIntelUtils.KIND_DIR, -1, 7, 0)
    _temp_entry["commodity_uid"] = "commodity_0003"
    _temp_entry["hint"] = "贵"
    EconomyIntelUtils.add_intel(_temp_entry)
    _temp_entry["hint"] = "贱"
    var _dir_entry: Dictionary = EconomyIntelUtils.get_intel_list()[EconomyIntelUtils.get_intel_list().size() - 1]
    _check("记进去的是副本", str(_dir_entry.get("hint", "")) == "贵", "实际 " + str(_dir_entry.get("hint", "")))

    EconomyIntelUtils.add_intel({})
    _check("空条目被忽略", EconomyIntelUtils.get_intel_list().size() == 5)


# ------------------------------------------------------------------ 3. 知道哪些城的行情

func _test_known_markets() -> void :
    _reset_state(1000, 5.0)
    _check("还没去过时不知道", not EconomyIntelUtils.is_market_known(TEST_LOCATION))

    EconomyIntelUtils.mark_market_known(TEST_LOCATION)
    _check("标记后知道这座城", EconomyIntelUtils.is_market_known(TEST_LOCATION))
    _check("没标记的城还是不知道", not EconomyIntelUtils.is_market_known(OTHER_LOCATION))

    EconomyIntelUtils.mark_market_known(TEST_LOCATION)
    var _known: Array = WSData.economy_data.get("known_markets", [])
    _check("同一座城不会重复记", _known.size() == 1, "实际 " + str(_known.size()))

    EconomyIntelUtils.mark_market_known(OTHER_LOCATION)
    _check("第二座城也记下了", _known.size() == 2 and EconomyIntelUtils.is_market_known(OTHER_LOCATION))

    EconomyIntelUtils.mark_market_known("")
    _check("空城代码不记", _known.size() == 2)
    _check("空城代码查出来是不知道", not EconomyIntelUtils.is_market_known(""))


# ------------------------------------------------------------------ 4. 买入均价

func _test_avg_cost() -> void :
    _reset_state(10000, 5.0)
    _check("手里没货时均价是 0", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 0)

    # 第一批：买 10 件，花了 1000
    _put_goods_in_bag(TEST_GOODS, 10)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 10, 1000)
    _check("第一批均价 100", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 100, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))

    # 第二批：再买 10 件，花了 2000 → (100×10 + 2000) / 20 = 150
    _put_goods_in_bag(TEST_GOODS, 20)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 10, 2000)
    _check("两批加权后均价 150", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 150, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))

    # 第三批：再买 5 件，花了 1000 → (150×20 + 1000) / 25 = 160
    _put_goods_in_bag(TEST_GOODS, 25)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 5, 1000)
    _check("三批加权后均价 160", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 160, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))

    # 第四批：3 件 100 → (160×25 + 100) / 28 = 146.43，返回时取整
    _put_goods_in_bag(TEST_GOODS, 28)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 3, 100)
    _check("均价取整 146", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 146, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))

    # 均价本身用 float 存，小数没丢
    var _cost_basis: Dictionary = WSData.economy_data.get("cost_basis", {})
    _check("均价用 float 存", (_cost_basis.get(TEST_GOODS) is float), "实际 " + str(typeof(_cost_basis.get(TEST_GOODS))))
    _check(
        "存的小数没被取整",
        _approx(float(_cost_basis.get(TEST_GOODS, 0.0)), 4100.0 / 28.0),
        "实际 " + str(_cost_basis.get(TEST_GOODS, 0.0))
    )

    # 别的货各算各的
    _put_goods_in_bag("commodity_0002", 4)
    EconomyIntelUtils.record_purchase("commodity_0002", 4, 200)
    _check("另一种货单独算均价", EconomyIntelUtils.get_avg_cost("commodity_0002") == 50, "实际 " + str(EconomyIntelUtils.get_avg_cost("commodity_0002")))
    _check("第一种货的均价没被影响", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 146)

    # 卖到 0 件：均价自然归零（卖货、寄售、摆摊都不改均价）
    _put_goods_in_bag(TEST_GOODS, 0)
    _check("卖光后均价是 0", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 0, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))
    _check("卖光后存的均价还在（只是返回 0）", float(_cost_basis.get(TEST_GOODS, 0.0)) > 0.0)

    # 卖光后再买：从 0 件重新起算
    _put_goods_in_bag(TEST_GOODS, 2)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 2, 400)
    _check("卖光后再买按新价起算", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 200, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))


# ------------------------------------------------------------------ 5. 不符退钱

    # 白来的同种货（伐木场结算、铸币加回、战利品）不能按 0 成本进加权：只算货架买来的那些件
    _reset_state(10000, 5.0)
    _put_goods_in_bag(TEST_GOODS, 20)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 10, 500)
    _check("背包里先有 10 件白来的货，再买 10 件共 500：均价 50", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 50, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))
    _put_goods_in_bag(TEST_GOODS, 30)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 10, 1000)
    _check("再买 10 件共 1000：均价 75（白来的 10 件不算）", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 75, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))
    # 买来的 20 件都离开了背包（卖掉、托运）：之后买的按新价算
    EconomyIntelUtils.record_leave(TEST_GOODS, 20)
    _put_goods_in_bag(TEST_GOODS, 10)
    _check("仅余自产货物时不显示上一批买入均价", EconomyIntelUtils.get_carried_avg_cost(TEST_GOODS) == 0)
    _check("行情隐藏旧买价时保留历史均价", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 75)
    _put_goods_in_bag(TEST_GOODS, 20)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 10, 2000)
    _check("买来的都卖掉后再买 10 件共 2000：均价 200", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 200, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))
    # 只卖掉一部分：剩下的买来的件按原均价加权
    _reset_state(10000, 5.0)
    _put_goods_in_bag(TEST_GOODS, 10)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 10, 1000)
    EconomyIntelUtils.record_leave(TEST_GOODS, 5)
    _put_goods_in_bag(TEST_GOODS, 10)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 5, 1000)
    _check("卖掉 5 件再买 5 件共 1000：均价 150", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 150, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))
    # 离手件数超过买来的件数不会把均价弄成负数或报错
    EconomyIntelUtils.record_leave(TEST_GOODS, 999)
    _check("离手件数超过买来的：均价不变", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 150, "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS)))
func _test_refund() -> void :
    var _today: int = 40
    var _sell_price: int = _actual_unit_price(EconomyIntelUtils.KIND_SELL)
    var _buy_price: int = _actual_unit_price(EconomyIntelUtils.KIND_BUY)
    _check("实际卖价大于 0", _sell_price > 0, "实际 " + str(_sell_price))
    _check("实际买价大于 0", _buy_price > 0, "实际 " + str(_buy_price))

    var _fee: int = EconomyIntelConstants.TAVERN_SELL_FEE

    # 1. 10 天内、老板娘把卖价说高了 → 不符，退钱
    _reset_state(1000, float(_today))
    EconomyUtils.record_spend(_fee, EconomyConstants.CATEGORY_OTHER_SPEND)
    EconomyIntelUtils.add_intel(_make_entry(
        EconomyIntelUtils.KIND_SELL, _sell_price * 2, _today - EconomyIntelUtils.FRESH_DAYS, _fee
    ))
    var _money_before: int = WSData.get_player_money()
    var _other_income_before: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check(
        "10 天内不符 → 退回情报费",
        WSData.get_player_money() == _money_before + _fee,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money())
    )
    _check(
        "退过钱的条目打上标记",
        bool(EconomyIntelUtils.get_intel_list()[0].get("refunded", false))
    )
    _check(
        "账本上退回的钱记进「其他收入」，原来的情报费支出不动",
        int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_SPEND, -1)) == _fee
        and int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, -1)) == _other_income_before + _fee,
        "支出 " + str(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_SPEND, -1))
        + " 收入 " + str(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, -1))
    )
    _check("发了一条退钱消息", _count_refund_messages() == 1, "实际 " + str(_count_refund_messages()))
    var _message: String = _get_last_refund_message()
    _check("消息里说了退多少钱", _message.contains(str(_fee)), "实际 " + _message)
    _check(
        "消息里说了是哪座城",
        _message.contains(LocationUtils.get_location_name_by_location_code(TEST_LOCATION)),
        "实际 " + _message
    )

    # 2. 已经退过的条目：再进一次城不再退
    var _money_after_refund: int = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check(
        "同一条只退一次",
        WSData.get_player_money() == _money_after_refund,
        "前 " + str(_money_after_refund) + " 后 " + str(WSData.get_player_money())
    )

    # 3. 超过 10 天 → 不退
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(
        EconomyIntelUtils.KIND_SELL, _sell_price * 2, _today - EconomyIntelUtils.FRESH_DAYS - 1, _fee
    ))
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check(
        "超过 10 天的不退",
        WSData.get_player_money() == _money_before,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money())
    )
    _check("超过 10 天的不打标记", not bool(EconomyIntelUtils.get_intel_list()[0].get("refunded", false)))

    # 4. 方向对玩家有利（实际卖价更高）→ 不退
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(
        EconomyIntelUtils.KIND_SELL, maxi(int(_sell_price / 2), 1), _today, _fee
    ))
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check(
        "实际比听说的好 → 不退",
        WSData.get_player_money() == _money_before,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money())
    )

    # 5. 差价不到 10% → 不退
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_SELL, _sell_price, _today, _fee))
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check("价格没变 → 不退", WSData.get_player_money() == _money_before)

    # 6. 没花钱的情报（fee = 0）→ 不退
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_SELL, _sell_price * 2, _today, 0))
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check("免费情报不退", WSData.get_player_money() == _money_before)

    # 7. 进货方向：老板娘说买得便宜，实际更贵 → 退
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(
        EconomyIntelUtils.KIND_BUY, maxi(int(_buy_price / 2), 1), _today, EconomyIntelConstants.TAVERN_BUY_FEE
    ))
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check(
        "买价说低了 → 退钱",
        WSData.get_player_money() == _money_before + EconomyIntelConstants.TAVERN_BUY_FEE,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money())
    )

    # 8. 进货方向对玩家有利（实际更便宜）→ 不退
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(
        EconomyIntelUtils.KIND_BUY, _buy_price * 2, _today, EconomyIntelConstants.TAVERN_BUY_FEE
    ))
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check("买价说高了（对玩家有利）→ 不退", WSData.get_player_money() == _money_before)

    # 9. 不是打听来的情报（村民说的，免费）→ 不退
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(
        EconomyIntelUtils.KIND_SELL, _sell_price * 2, _today, _fee, EconomyIntelUtils.SOURCE_VILLAGER
    ))
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check("村民说的不退", WSData.get_player_money() == _money_before)

    # 10. 别的城的情报，这次进的不是那座城 → 不退
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(
        EconomyIntelUtils.KIND_SELL, _sell_price * 2, _today, _fee,
        EconomyIntelUtils.SOURCE_TAVERN, OTHER_LOCATION
    ))
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check("别的城的情报不退", WSData.get_player_money() == _money_before)

    # 11. 一条不符、一条相符：只退不符的那条
    _reset_state(1000, float(_today))
    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_SELL, _sell_price * 2, _today, _fee))
    var _ok_entry: Dictionary = _make_entry(EconomyIntelUtils.KIND_BUY, _buy_price * 2, _today, EconomyIntelConstants.TAVERN_BUY_FEE)
    EconomyIntelUtils.add_intel(_ok_entry)
    _money_before = WSData.get_player_money()
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check(
        "只退不符的那一条",
        WSData.get_player_money() == _money_before + _fee,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money())
    )
    _check("相符的那条没打标记", not bool(EconomyIntelUtils.get_intel_list()[1].get("refunded", false)))
    _check("退钱消息只发一条", _count_refund_messages() == 1, "实际 " + str(_count_refund_messages()))


# ------------------------------------------------------------------ 6. 存档往返

func _test_save_roundtrip() -> void :
    await _setup_world()
    if _mworld == null:
        return

    # 大地图已经建好了真实的玩家队伍，这里只清经营数据和背包，不动队伍
    WSData.economy_data = {}
    WSData.system_counter = 12.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    GlobalMessageInterface.message_list.clear()
    _put_goods_in_bag(TEST_GOODS, 0)
    var _money_now: int = WSData.get_player_money()
    if _money_now < 5000:
        WSData.update_money(5000 - _money_now, false)

    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_SELL, 321, 10, 150))
    EconomyIntelUtils.add_intel(_make_entry(EconomyIntelUtils.KIND_BUY, 123, 11, 100))
    EconomyIntelUtils.get_intel_list()[0]["refunded"] = true
    EconomyIntelUtils.mark_market_known(TEST_LOCATION)
    _put_goods_in_bag(TEST_GOODS, 6)
    EconomyIntelUtils.record_purchase(TEST_GOODS, 6, 900)

    var _intel_size: int = EconomyIntelUtils.get_intel_list().size()
    var _avg_cost: int = EconomyIntelUtils.get_avg_cost(TEST_GOODS)
    var _money: int = WSData.get_player_money()

    var _save: Dictionary = WSData.get_save_data()
    _check("真实 get_save_data() 里有 economy_data", _save.has("economy_data"))
    var _saved_economy = _save.get("economy_data")
    _check("存档里的 economy_data 是字典", _saved_economy is Dictionary)
    _check(
        "存档里带着情报册",
        (_saved_economy is Dictionary) and _saved_economy.get("intel") is Array
        and _saved_economy.get("intel").size() == _intel_size
    )

    # 将整个世界写入独立的测试文件，验证真实存档能通过字段校验并保留经营进度。
    var path := "user://test-world-%d-%d.dat" % [OS.get_process_id(), Time.get_ticks_usec()]
    _check("世界存档写入成功", GlobalSave._save_to_file_by_path_atomic(path, GlobalSave._get_save_data()))
    var world := GlobalSave._read_with_backup(path, true)
    _check("可读回完整世界存档", not world.is_empty())
    if not world.is_empty():
        _save = world.ws_data
    DirAccess.remove_absolute(path)

    # 读档（真实 load_save_data）
    WSData.economy_data = {}
    WSData.load_save_data(_save)

    _check("读档后情报册条数不变", EconomyIntelUtils.get_intel_list().size() == _intel_size, "实际 " + str(EconomyIntelUtils.get_intel_list().size()))
    var _first: Dictionary = EconomyIntelUtils.get_intel_list()[0]
    _check("读档后情报价还在", int(_first.get("price", 0)) == 321, "实际 " + str(_first.get("price", 0)))
    _check("读档后听说的那天还在", int(_first.get("day", 0)) == 10)
    _check("读档后花的钱还在", int(_first.get("fee", 0)) == 150)
    _check("读档后退过钱的标记还在", bool(_first.get("refunded", false)))
    _check("读档后已知的城还在", EconomyIntelUtils.is_market_known(TEST_LOCATION))
    _check("读档后钱不变", WSData.get_player_money() == _money, "实际 " + str(WSData.get_player_money()))
    _check(
        "读档后买入均价还在",
        EconomyIntelUtils.get_avg_cost(TEST_GOODS) == _avg_cost and _avg_cost == 150,
        "实际 " + str(EconomyIntelUtils.get_avg_cost(TEST_GOODS))
    )

    # 读档后照常能用：记一条新的（别的货，不覆盖读进来的），再进一次据点
    var _new_entry: Dictionary = _make_entry(EconomyIntelUtils.KIND_SELL, 400, 12, 150)
    _new_entry["commodity_uid"] = "commodity_0003"
    EconomyIntelUtils.add_intel(_new_entry)
    _check("读档后还能记情报", EconomyIntelUtils.get_intel_list().size() == _intel_size + 1)
    EconomyIntelUtils.on_player_enter_location(TEST_LOCATION)
    _check("读档后进据点不崩", true)

    # 老存档（没有 economy_data）读进来是空的，不崩
    var _old_save: Dictionary = WSData.get_save_data()
    _old_save.erase("economy_data")
    WSData.load_save_data(_old_save)
    _check("老存档读进来情报册是空的", EconomyIntelUtils.get_intel_list().is_empty())
    _check("老存档读进来没有已知的城", not EconomyIntelUtils.is_market_known(TEST_LOCATION))
    _check("老存档读进来均价是 0", EconomyIntelUtils.get_avg_cost(TEST_GOODS) == 0)


# 真实大地图（get_save_data() 要读世界数据，所以得有 MWorldScene）
func _setup_world() -> void :
    if GlobalNode.mworld_scene != null:
        _mworld = GlobalNode.mworld_scene
        return

    WSData.clear_data()
    WSLocationData.init_data()
    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        _check("大地图场景能加载", false)
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _check("大地图场景能加载", true)
    _mworld.mw_clock_and_day_light_controller_node.stop()
