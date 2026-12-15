# 经营支柱 第五轮: 货铺 自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path . \
#     res://tscn/test/EconShopTest.tscn
#
# 用真实的 WSData、真实的据点数据（WSLocationData.init_data() + 真实货架）、
# 真实的商品表和真实的原版计价函数，不用假字典代替游戏数据。
# 覆盖：没租的城全部被拒 / 租摊（钱、账本、上限、同城第二家）/ 存取钱 /
#       没掌柜不卖、工钱按期从钱箱扣 / 摆货取回（件数、货架满、优先取回玩家那份）/
#       每日卖货（只卖有赚头的、每种 3 件、日预算、货架 +N、钱进货箱）/
#       每日进货（钱箱、容量、该城货架三个限制、开关、没赚头不进）/
#       钱箱不够付工钱停工、存入后立刻恢复 / 存档读回、老存档没有 shops 键不崩。
# 第十五轮返工（开张账本）：开张逐笔卖完 = 被动同一天逐笔（顺序 / 单价 / 钱箱 /
#       货架 / 城货架 / 封顶）/ 卖一半停手后日结补卖仍全等 / 同一世界日连开 3 次
#       不多卖 / 从不开张 20 天仍等于基线 / 老存档清待演出账返回条数。
extends Node

const GOODS: String = "commodity_0001"

var _pass: int = 0
var _fail: int = 0

# 有杂货铺的城，_setup 里从真实数据里挑（第一个挑人口最多的，日预算够卖 3 件）
var _city: String = ""
var _city_2: String = ""
var _city_3: String = ""
var _city_4: String = ""


func _ready() -> void :
    _setup()
    _test_no_shop_rejects_all()
    _test_rent()
    _test_deposit_withdraw()
    _test_no_clerk_no_sell()
    _test_wage_every_period()
    _test_add_and_remove_goods()
    _test_daily_sell()
    _test_daily_restock()
    _test_no_cash_stop_and_recover()
    _test_save_roundtrip()
    _test_old_save_without_key()
    _test_numbers()
    _test_restock_cost_cap()
    _test_unsellable_goods()
    _test_player_only_remove()
    _test_cost_snapshot()
    _test_sell_low_cost_pool_first()
    _test_held_and_clear()
    _test_close_shop_money()
    _test_old_stock_without_new_keys()
    _test_pool_cap()
    _test_pool_wage_reset()
    _test_track_lines_two_cases()
    _test_goal_chain()
    _test_traffic_view()
    _test_old_save_new_fields()
    _test_keep_no_change_20_days()
    _test_ledger_basics()
    _test_open_equals_passive()
    _test_open_half_then_settle()
    _test_open_three_times_same_day()
    _test_clear_pending_show()
    _test_keep_old_save()
    print("ECON_SHOP_TEST pass=", _pass, " fail=", _fail)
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

    _check("据点数据是真实的", WSLocationData.city_data.size() > 10, "实际 " + str(WSLocationData.city_data.size()))

    # 从真实数据里挑 4 个有杂货铺的城，人口最多的那个当主测试城（日预算够卖 3 件）
    var _candidate_list: Array = []
    for _code in EconomyPriceUtils.get_grocery_location_code_list():
        _candidate_list.append(str(_code))
    _check("有杂货铺的城不少于 4 个", _candidate_list.size() >= 4, "实际 " + str(_candidate_list.size()))
    if _candidate_list.size() < 4:
        return

    _candidate_list.sort_custom(func(_a: String, _b: String) -> bool:
        return _population(_a) > _population(_b)
    )
    _city = _candidate_list[0]
    _city_2 = _candidate_list[1]
    _city_3 = _candidate_list[2]
    _city_4 = _candidate_list[3]
    _check("主测试城有杂货铺", EconomyPriceUtils.has_grocery(_city), _city)
    _check("主测试城日预算够卖 3 件", EconomyShopUtils._get_daily_budget(_city) >= 450,
        _city + " 预算 " + str(EconomyShopUtils._get_daily_budget(_city)))


func _population(_location_code: String) -> int:
    return int(CommonUtils.get_value(WSLocationData.get_city_data(_location_code), "population_total", 0))


# 一个干净的开局状态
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
    WSData.other_team_data = {}
    GlobalTempData.set_grocery_price_info(null)


# 该城货架重置成指定内容（价格比例跟着货架件数走，测试要可控）
func _reset_shelf(_location_code: String, _goods_uid: String, _count: int) -> void :
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    var _shelf: Array = []
    if _count > 0:
        _shelf.append({"item": {"uid": _goods_uid}, "count": _count})
    _city_data["goods_grocery"] = _shelf


func _set_goods(_uid: String, _count: int) -> void :
    WSData.player_data["goods"] = [{"item": {"uid": _uid}, "count": _count}]


func _goods_count(_uid: String) -> int:
    return LocationUtils.get_goods_count(WSData.get_player_goods(), _uid)


func _shelf_count(_location_code: String, _uid: String) -> int:
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    return LocationUtils.get_goods_count(_city_data.get("goods_grocery", []), _uid)


func _shop_stock(_location_code: String, _uid: String) -> int:
    var _stock: Dictionary = EconomyShopUtils._get_stock(EconomyShopUtils.get_shop(_location_code))
    var _entry = _stock.get(_uid)
    if _entry is Dictionary:
        return int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_COUNT, 0))
    return 0


func _shop_player_count(_location_code: String, _uid: String) -> int:
    return EconomyShopUtils._get_player_count(EconomyShopUtils.get_shop(_location_code), _uid)


# 租一间店并雇一个掌柜、存够钱（大多数测试的起点）
func _open_shop_with_clerk(_location_code: String, _clerk_level: int = 1) -> void:
    EconomyShopUtils.rent(_location_code)
    EconomyShopUtils.deposit(_location_code, 20000)
    EconomyShopUtils.hire_clerk(_location_code, _clerk_level)


# 1. 没租的城所有操作都被拒，reason 不为空
func _test_no_shop_rejects_all() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 5)

    var _op_name_list: Array = [
        "存入", "取出", "雇掌柜", "辞掌柜", "摆货", "取货", "扩货架", "退租",
    ]
    var _op_result_list: Array = [
        EconomyShopUtils.deposit(_city, 100),
        EconomyShopUtils.withdraw(_city, 100),
        EconomyShopUtils.hire_clerk(_city, 1),
        EconomyShopUtils.fire_clerk(_city),
        EconomyShopUtils.add_goods(_city, GOODS, 1),
        EconomyShopUtils.remove_goods(_city, GOODS, 1),
        EconomyShopUtils.upgrade_capacity(_city),
        EconomyShopUtils.close_shop(_city),
    ]

    for _index in range(_op_result_list.size()):
        var _result: Dictionary = _op_result_list[_index]
        var _name: String = str(_op_name_list[_index])
        _check("没租的城：" + _name + "被拒", not bool(_result.get("ok", true)), str(_result))
        _check("没租的城：" + _name + "给了原因",
            StringUtils.is_not_empty(str(_result.get("reason", ""))), str(_result))

    _check("没租的城：没有货铺", not EconomyShopUtils.has_shop(_city))
    _check("没租的城：店铺数 0", EconomyShopUtils.get_shop_count() == 0, str(EconomyShopUtils.get_shop_count()))
    _check("没租的城：摘要给默认值", int(EconomyShopUtils.get_summary(_city).get("cash", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))
    _check("没租的城：货架视图是空的", EconomyShopUtils.get_goods_view(_city).is_empty())
    _check("没租的城：追踪面板没有货铺行", EconomyShopUtils.get_track_lines().is_empty())
    _check("没租的城：钱没动", WSData.get_player_money() == 100000, str(WSData.get_player_money()))

    # set_allow_restock 是 void，没租的城调它不能崩
    EconomyShopUtils.set_allow_restock(_city, false)
    _check("没租的城：调进货开关不崩", not EconomyShopUtils.has_shop(_city))


# 2. 租摊：钱包少租金、账本记「货铺租金」、店铺数 +1、超过 3 家被拒、同城第二家被拒
func _test_rent() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 5)

    var _rent_price: int = EconomyShopUtils.get_rent_price(_city)
    _check("租金按人口分档，是正数", _rent_price > 0, str(_rent_price))
    _check("租金落在三档里",
        [EconomyShopConstants.RENT_PRICE_LOW, EconomyShopConstants.RENT_PRICE_MID,
        EconomyShopConstants.RENT_PRICE_HIGH].has(_rent_price), str(_rent_price))

    var _money_before: int = WSData.get_player_money()
    var _result: Dictionary = EconomyShopUtils.rent(_city)
    _check("租摊成功", bool(_result.get("ok", false)), str(_result))
    _check("钱包少了租金", WSData.get_player_money() == _money_before - _rent_price,
        "少了 " + str(_money_before - WSData.get_player_money()) + " 期望 " + str(_rent_price))
    _check("账本记了「货铺租金」",
        int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_SHOP_RENT, 0)) == _rent_price,
        str(EconomyUtils.get_current()))
    _check("店铺数 +1", EconomyShopUtils.get_shop_count() == 1, str(EconomyShopUtils.get_shop_count()))
    _check("这家店的租金存下来了",
        int(EconomyShopUtils.get_shop(_city).get(EconomyShopConstants.FIELD_RENT_PRICE, 0)) == _rent_price,
        str(EconomyShopUtils.get_shop(_city)))
    _check("刚租下来没雇掌柜，掌柜档位 0",
        int(EconomyShopUtils.get_shop(_city).get(EconomyShopConstants.FIELD_CLERK_LEVEL, -1)) == 0)
    _check("刚租下来货架是空的", int(EconomyShopUtils.get_summary(_city).get("stock_count", -1)) == 0)
    _check("刚租下来钱箱是空的", EconomyShopUtils.get_cash(_city) == 0)

    var _second: Dictionary = EconomyShopUtils.rent(_city)
    _check("同城第二家被拒", not bool(_second.get("ok", false)), str(_second))
    _check("同城第二家给了原因", StringUtils.is_not_empty(str(_second.get("reason", ""))), str(_second))
    _check("同城第二家没多扣钱", WSData.get_player_money() == _money_before - _rent_price,
        str(WSData.get_player_money()))

    # 再开两家，第四家因为全图上限被拒
    _check("第二家租成功", bool(EconomyShopUtils.rent(_city_2).get("ok", false)))
    _check("第三家租成功", bool(EconomyShopUtils.rent(_city_3).get("ok", false)))
    _check("现在有 3 家", EconomyShopUtils.get_shop_count() == 3, str(EconomyShopUtils.get_shop_count()))
    var _fourth: Dictionary = EconomyShopUtils.rent(_city_4)
    _check("第四家被拒（全图最多 3 家）", not bool(_fourth.get("ok", false)), str(_fourth))
    _check("第四家的原因是全图上限",
        str(_fourth.get("reason", "")) == EconomyShopConstants.REASON_TOO_MANY_SHOPS, str(_fourth))
    _check("被拒以后还是 3 家", EconomyShopUtils.get_shop_count() == 3)

    # 钱不够租
    _reset_state(10, 10.0)
    _reset_shelf(_city, GOODS, 5)
    var _poor: Dictionary = EconomyShopUtils.rent(_city)
    _check("钱不够租不了", not bool(_poor.get("ok", false)), str(_poor))
    _check("钱不够没扣钱", WSData.get_player_money() == 10, str(WSData.get_player_money()))


# 3. 存取钱：钱包和钱箱对得上，账本记「货铺本金 / 货铺取款」
func _test_deposit_withdraw() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 5)
    EconomyShopUtils.rent(_city)
    var _money_after_rent: int = WSData.get_player_money()

    var _deposit: Dictionary = EconomyShopUtils.deposit(_city, 5000)
    _check("存入成功", bool(_deposit.get("ok", false)), str(_deposit))
    _check("钱箱 5000", EconomyShopUtils.get_cash(_city) == 5000, str(EconomyShopUtils.get_cash(_city)))
    _check("钱包少了 5000", WSData.get_player_money() == _money_after_rent - 5000, str(WSData.get_player_money()))
    _check("账本记了「货铺本金」",
        int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_SHOP_DEPOSIT, 0)) == 5000,
        str(EconomyUtils.get_current()))

    var _withdraw: Dictionary = EconomyShopUtils.withdraw(_city, 2000)
    _check("取出成功", bool(_withdraw.get("ok", false)), str(_withdraw))
    _check("钱箱剩 3000", EconomyShopUtils.get_cash(_city) == 3000, str(EconomyShopUtils.get_cash(_city)))
    _check("钱包回来 2000", WSData.get_player_money() == _money_after_rent - 3000, str(WSData.get_player_money()))
    _check("账本记了「货铺取款」",
        int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_SHOP_WITHDRAW, 0)) == 2000,
        str(EconomyUtils.get_current()))

    var _too_much: Dictionary = EconomyShopUtils.withdraw(_city, 5000)
    _check("钱箱不够取不出来", not bool(_too_much.get("ok", false)), str(_too_much))
    _check("取不出来钱箱不变", EconomyShopUtils.get_cash(_city) == 3000, str(EconomyShopUtils.get_cash(_city)))

    var _too_much_deposit: Dictionary = EconomyShopUtils.deposit(_city, 999999)
    _check("钱包不够存不进去", not bool(_too_much_deposit.get("ok", false)), str(_too_much_deposit))
    _check("存不进去钱箱不变", EconomyShopUtils.get_cash(_city) == 3000)

    var _zero: Dictionary = EconomyShopUtils.deposit(_city, 0)
    _check("存 0 被拒", not bool(_zero.get("ok", true)), str(_zero))


# 4. 没雇掌柜时货摆着不卖；雇了掌柜工钱按期从钱箱扣
func _test_no_clerk_no_sell() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)
    EconomyShopUtils.deposit(_city, 20000)
    _set_goods(GOODS, 6)

    var _add: Dictionary = EconomyShopUtils.add_goods(_city, GOODS, 6)
    _check("摆货成功", bool(_add.get("ok", false)), str(_add))
    _check("货铺里有 6 件", _shop_stock(_city, GOODS) == 6, str(_shop_stock(_city, GOODS)))

    var _cash_before: int = EconomyShopUtils.get_cash(_city)
    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()

    _check("没掌柜：货还摆着 6 件", _shop_stock(_city, GOODS) == 6, str(_shop_stock(_city, GOODS)))
    _check("没掌柜：该城货架没多货", _shelf_count(_city, GOODS) == 0, str(_shelf_count(_city, GOODS)))
    _check("没掌柜：钱箱不变", EconomyShopUtils.get_cash(_city) == _cash_before,
        str(EconomyShopUtils.get_cash(_city)))
    _check("没掌柜：当天卖出 0 件",
        int(EconomyShopUtils.get_summary(_city).get("last_day_sold", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))
    _check("没掌柜：掌柜停工", not bool(EconomyShopUtils.get_summary(_city).get("is_working", true)))
    _check("没掌柜：停工原因写了「还没雇掌柜」",
        str(EconomyShopUtils.get_summary(_city).get("stop_reason", "")) == EconomyShopConstants.REASON_STOP_NO_CLERK,
        str(EconomyShopUtils.get_summary(_city)))

    # 雇 Lv1：从钱箱扣 500（不是钱包）
    var _money_before: int = WSData.get_player_money()
    var _hire_cost: int = EconomyShopUtils.get_clerk_hire_cost(_city, 1)
    _check("雇 Lv1 的价钱是 500", _hire_cost == 500, str(_hire_cost))
    var _hire: Dictionary = EconomyShopUtils.hire_clerk(_city, 1)
    _check("雇掌柜成功", bool(_hire.get("ok", false)), str(_hire))
    _check("雇掌柜的钱从钱箱扣", EconomyShopUtils.get_cash(_city) == _cash_before - 500,
        str(EconomyShopUtils.get_cash(_city)))
    _check("雇掌柜不动钱包", WSData.get_player_money() == _money_before, str(WSData.get_player_money()))
    _check("掌柜名字是「新手伙计」", EconomyShopUtils.get_clerk_name(1) == "新手伙计",
        EconomyShopUtils.get_clerk_name(1))
    _check("Lv1 一期工钱 300", EconomyShopUtils.get_clerk_wage(1) == 300, str(EconomyShopUtils.get_clerk_wage(1)))

    # 升级只补差价：1→2 补 2500，2→3 补 3000（累计雇佣 500 / 3000 / 6000）
    _check("1→2 补差价 2500", EconomyShopUtils.get_clerk_hire_cost(_city, 2) == 2500,
        str(EconomyShopUtils.get_clerk_hire_cost(_city, 2)))
    _check("升级到 2 成功", bool(EconomyShopUtils.hire_clerk(_city, 2).get("ok", false)))
    _check("2→3 补差价 3000", EconomyShopUtils.get_clerk_hire_cost(_city, 3) == 3000,
        str(EconomyShopUtils.get_clerk_hire_cost(_city, 3)))
    _check("升到同一档被拒", not bool(EconomyShopUtils.hire_clerk(_city, 2).get("ok", true)))


# 4b. 工钱每 20 天从钱箱扣一次
func _test_wage_every_period() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)
    EconomyShopUtils.deposit(_city, 20000)
    EconomyShopUtils.hire_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)

    var _cash_after_hire: int = EconomyShopUtils.get_cash(_city)

    # 差一天到期：不扣工钱
    WSData.system_counter = 29.0
    EconomyShopUtils.on_day_pass()
    _check("没到期不扣工钱", EconomyShopUtils.get_cash(_city) == _cash_after_hire,
        str(EconomyShopUtils.get_cash(_city)))

    # 正好 20 天：扣一期 300
    WSData.system_counter = 30.0
    EconomyShopUtils.on_day_pass()
    _check("到期扣一期工钱 300", EconomyShopUtils.get_cash(_city) == _cash_after_hire - 300,
        "扣了 " + str(_cash_after_hire - EconomyShopUtils.get_cash(_city)))
    _check("扣完工钱掌柜还在干活", bool(EconomyShopUtils.get_summary(_city).get("is_working", false)),
        str(EconomyShopUtils.get_summary(_city)))

    # 再差 19 天不扣，第 20 天再扣
    var _cash_after_wage: int = EconomyShopUtils.get_cash(_city)
    WSData.system_counter = 49.0
    EconomyShopUtils.on_day_pass()
    _check("下一个周期没到不扣", EconomyShopUtils.get_cash(_city) == _cash_after_wage)
    WSData.system_counter = 50.0
    EconomyShopUtils.on_day_pass()
    _check("下一个周期到了再扣 300", EconomyShopUtils.get_cash(_city) == _cash_after_wage - 300,
        "扣了 " + str(_cash_after_wage - EconomyShopUtils.get_cash(_city)))


# 5. 摆货 / 取回：件数两边对得上；货架满了摆不进去；取回优先取回玩家摆的那部分
func _test_add_and_remove_goods() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)

    _set_goods(GOODS, 30)
    var _add: Dictionary = EconomyShopUtils.add_goods(_city, GOODS, 4)
    _check("摆 4 件成功", bool(_add.get("ok", false)), str(_add))
    _check("货铺里 4 件", _shop_stock(_city, GOODS) == 4, str(_shop_stock(_city, GOODS)))
    _check("背包剩 26 件", _goods_count(GOODS) == 26, str(_goods_count(GOODS)))
    _check("玩家摆的件数记了 4", _shop_player_count(_city, GOODS) == 4, str(_shop_player_count(_city, GOODS)))
    _check("摘要里的货架件数对", int(EconomyShopUtils.get_summary(_city).get("stock_count", 0)) == 4)
    _check("货架视图有这一行", EconomyShopUtils.get_goods_view(_city).size() == 1,
        str(EconomyShopUtils.get_goods_view(_city)))

    var _remove: Dictionary = EconomyShopUtils.remove_goods(_city, GOODS, 2)
    _check("取回 2 件成功", bool(_remove.get("ok", false)), str(_remove))
    _check("取回后货铺 2 件", _shop_stock(_city, GOODS) == 2, str(_shop_stock(_city, GOODS)))
    _check("取回后背包 28 件", _goods_count(GOODS) == 28, str(_goods_count(GOODS)))
    _check("取回后玩家件数 2", _shop_player_count(_city, GOODS) == 2, str(_shop_player_count(_city, GOODS)))
    _check("背包 + 货铺 = 30 件", _goods_count(GOODS) + _shop_stock(_city, GOODS) == 30,
        str(_goods_count(GOODS)) + " + " + str(_shop_stock(_city, GOODS)))

    # 货架满：容量 20，先摆到 20，再摆 1 件被拒
    _set_goods(GOODS, 30)
    EconomyShopUtils.add_goods(_city, GOODS, 18)
    _check("摆到容量上限 20 件", _shop_stock(_city, GOODS) == 20, str(_shop_stock(_city, GOODS)))
    _check("容量是 20", EconomyShopUtils.get_capacity(_city) == 20, str(EconomyShopUtils.get_capacity(_city)))
    var _overflow: Dictionary = EconomyShopUtils.add_goods(_city, GOODS, 1)
    _check("货架满了摆不进去", not bool(_overflow.get("ok", true)), str(_overflow))
    _check("货架满的原因是「货架放不下了」",
        str(_overflow.get("reason", "")) == EconomyShopConstants.REASON_SHELF_FULL, str(_overflow))
    _check("摆不进去背包不变", _goods_count(GOODS) == 12, str(_goods_count(GOODS)))

    # 背包件数不够：不能静默少扣
    var _not_enough: Dictionary = EconomyShopUtils.add_goods(_city, GOODS, 99)
    _check("背包件数不够被拒", not bool(_not_enough.get("ok", true)), str(_not_enough))
    _check("背包件数不够：背包不变", _goods_count(GOODS) == 12, str(_goods_count(GOODS)))
    _check("背包件数不够：货铺不变", _shop_stock(_city, GOODS) == 20, str(_shop_stock(_city, GOODS)))

    # 取回优先取回玩家摆的那部分：钱箱进的货和玩家摆的货混在一起时，先减玩家那份
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _shop[EconomyShopConstants.FIELD_STOCK] = {GOODS: {
        EconomyShopConstants.STOCK_FIELD_COUNT: 3,
        EconomyShopConstants.STOCK_FIELD_COST: 210,
    }}
    _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = {GOODS: 1}
    var _money_before: int = WSData.get_player_money()
    var _mixed_remove: Dictionary = EconomyShopUtils.remove_goods(_city, GOODS, 1)
    _check("混着取 1 件成功", bool(_mixed_remove.get("ok", false)), str(_mixed_remove))
    _check("混着取：先减玩家摆的那份（剩 0）", _shop_player_count(_city, GOODS) == 0,
        str(_shop_player_count(_city, GOODS)))
    _check("混着取：货铺剩 2 件", _shop_stock(_city, GOODS) == 2, str(_shop_stock(_city, GOODS)))
    _check("混着取：不动钱包", WSData.get_player_money() == _money_before)

    var _too_many: Dictionary = EconomyShopUtils.remove_goods(_city, GOODS, 99)
    _check("取超过货铺有的件数被拒", not bool(_too_many.get("ok", true)), str(_too_many))

    # 装备不是杂货，货铺不收
    var _equip: Dictionary = EconomyShopUtils.add_goods(_city, "weapon_0001", 1)
    _check("装备不收", not bool(_equip.get("ok", true)), str(_equip))


# 6. 每日卖货：只卖卖价 ≥ 进价的；每种货每天最多 3 件；全店不超过日预算；货架 +N；钱进货箱
func _test_daily_sell() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)

    _set_goods(GOODS, 10)
    EconomyShopUtils.add_goods(_city, GOODS, 6)

    var _shelf_before: int = _shelf_count(_city, GOODS)
    var _cash_before: int = EconomyShopUtils.get_cash(_city)
    var _budget: int = EconomyShopUtils._get_daily_budget(_city)
    var _sell_price: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    var _buy_price: int = EconomyShopUtils.get_shop_buy_price(_city, GOODS, 1)
    _check("卖价比进价高（有赚头）", _sell_price > _buy_price,
        "卖 " + str(_sell_price) + " 进 " + str(_buy_price))
    _check("卖价 = 原价 × 比例 × (1 + 售价加成)",
        _sell_price == int(float(EconomyPriceUtils.get_goods_base_price(GOODS))
            * EconomyPriceUtils.get_location_price_ratio(_city, GOODS, 1) * 1.0),
        str(_sell_price))
    _check("进价 = 原价 × 0.7 × 比例",
        _buy_price == int(float(EconomyPriceUtils.get_goods_base_price(GOODS)) * 0.7
            * EconomyPriceUtils.get_location_price_ratio(_city, GOODS, 0)),
        str(_buy_price))

    var _money_before_day: int = WSData.get_player_money()
    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()

    var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
    var _sold: int = int(_summary.get("last_day_sold", 0))
    var _income: int = int(_summary.get("last_day_income", 0))
    _check("当天卖了货", _sold > 0, str(_summary))
    # 需求按格算（首格保底 3 件，第 2 格再 1 件），所以不再固定「每天最多 3 件」
    _check("首格保底每天卖得动 3 件",
        EconomyShopMarketUtils.demand_total(1, 1.0, 1.0) >= EconomyShopConstants.MAX_UNITS_PER_GOOD_PER_DAY,
        str(EconomyShopMarketUtils.demand_total(1, 1.0, 1.0)))
    # 客群那一件：没解锁（_crowd 为空）时是 0，不多卖；对口 +1，不对口不减首格那 3 件
    var _shop_now: Dictionary = EconomyShopUtils.get_shop(_city)
    var _stock_now: int = EconomyShopUtils._get_stock_count_of(_shop_now, GOODS)
    var _slots_now: int = int(ceil(float(_stock_now) / float(EconomyShopConstants.SLOT_SIZE)))
    _check("客群没解锁时不算客群那一件",
        EconomyShopUtils._get_demand(_shop_now, GOODS, {}, "")
            == EconomyShopMarketUtils.demand_total(_slots_now, 1.0, 0.0),
        str(EconomyShopUtils._get_demand(_shop_now, GOODS, {}, "")))
    _check("首格 3 件：客群对口 +1、不对口和没客群都是 3",
        EconomyShopMarketUtils.demand_total(1, 1.0, 1.0) == 4
        and EconomyShopMarketUtils.demand_total(1, 1.0, -1.0) == 3
        and EconomyShopMarketUtils.demand_total(1, 1.0, 0.0) == 3,
        str(EconomyShopMarketUtils.demand_total(1, 1.0, 1.0)))
    _check("卖掉的件数不超过货架件数", _sold <= 6, str(_sold))
    _check("当天收入是正数", _income > 0, str(_income))
    _check("当天收入不超过日预算", _income <= _budget, str(_income) + " 预算 " + str(_budget))
    _check("卖掉的件数 = 货铺少掉的件数", _shop_stock(_city, GOODS) == 6 - _sold,
        str(_shop_stock(_city, GOODS)) + " 期望 " + str(6 - _sold))
    _check("卖掉的货进了该城货架", _shelf_count(_city, GOODS) == _shelf_before + _sold,
        str(_shelf_count(_city, GOODS)) + " 期望 " + str(_shelf_before + _sold))
    _check("收入进货箱", EconomyShopUtils.get_cash(_city) == _cash_before + _income,
        str(EconomyShopUtils.get_cash(_city) - _cash_before) + " 期望 " + str(_income))
    _check("卖货不动钱包（钱只进货箱）", WSData.get_player_money() == _money_before_day,
        str(WSData.get_player_money()) + " 之前 " + str(_money_before_day))

    # 同一天再调一次不重复卖
    var _stock_after: int = _shop_stock(_city, GOODS)
    EconomyShopUtils.on_day_pass()
    _check("同一天不重复结算", _shop_stock(_city, GOODS) == _stock_after, str(_shop_stock(_city, GOODS)))

    # 只卖卖价 ≥ 进价的：这条规则本身（真实数据里货铺卖价总高于进价，用纯函数验规则）
    _check("卖价低于进价不卖", not EconomyShopUtils._is_profitable_sale(100, 120))
    _check("卖价等于进价可以卖", EconomyShopUtils._is_profitable_sale(100, 100))
    _check("卖价高于进价可以卖", EconomyShopUtils._is_profitable_sale(120, 100))
    _check("0 价货不卖", not EconomyShopUtils._is_profitable_sale(0, 0))

    # 日预算真的卡住卖货：把人口临时调小（预算 = int(人口 × 0.15)）
    _reset_state(100000, 60.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)
    _set_goods(GOODS, 10)
    EconomyShopUtils.add_goods(_city, GOODS, 6)

    var _city_data: Dictionary = WSLocationData.get_city_data(_city)
    var _population_backup: int = int(CommonUtils.get_value(_city_data, "population_total", 0))
    var _unit_price: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)

    # 预算 = 半件价：一件也卖不出去
    _city_data["population_total"] = _unit_price * 5
    WSData.system_counter = 61.0
    EconomyShopUtils.on_day_pass()
    _check("日预算不够一件：一件也不卖",
        int(EconomyShopUtils.get_summary(_city).get("last_day_sold", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)) + " 预算 " + str(EconomyShopUtils._get_daily_budget(_city)))

    # 预算 = 1.5 件价（人口 = 件价 × 10）：只卖得掉 1 件
    _city_data["population_total"] = _unit_price * 10
    WSData.system_counter = 62.0
    EconomyShopUtils.on_day_pass()
    var _summary_budget: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("日预算只够 1 件：只卖 1 件",
        int(_summary_budget.get("last_day_sold", -1)) == 1, str(_summary_budget))
    _check("日预算只够 1 件：收入不超过预算",
        int(_summary_budget.get("last_day_income", 0)) <= EconomyShopUtils._get_daily_budget(_city),
        str(_summary_budget))

    # 人口改回去，别影响后面的测试
    _city_data["population_total"] = _population_backup


# 7. 每日进货：受钱箱余额、货架容量、该城货架库存三个限制；关闭开关时不进货；没赚头的货不进
func _test_daily_restock() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 8)
    _open_shop_with_clerk(_city, 1)

    var _cash_before: int = EconomyShopUtils.get_cash(_city)
    var _shelf_before: int = _shelf_count(_city, GOODS)

    var _money_before_day: int = WSData.get_player_money()
    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()

    var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
    var _restock_count: int = int(_summary.get("last_day_restock_count", 0))
    var _restock_cost: int = int(_summary.get("last_day_restock_cost", 0))
    _check("当天进了货", _restock_count > 0, str(_summary))
    _check("补货补到每种 3 件", _shop_stock(_city, GOODS) == EconomyShopConstants.RESTOCK_TARGET_COUNT,
        str(_shop_stock(_city, GOODS)))
    _check("进货支出从钱箱扣", EconomyShopUtils.get_cash(_city) == _cash_before - _restock_cost,
        str(EconomyShopUtils.get_cash(_city) - _cash_before) + " 期望 -" + str(_restock_cost))
    _check("该城货架少了同样多的件数", _shelf_count(_city, GOODS) == _shelf_before - _restock_count,
        str(_shelf_count(_city, GOODS)) + " 期望 " + str(_shelf_before - _restock_count))
    _check("进货不动钱包（钱只从钱箱扣）", WSData.get_player_money() == _money_before_day,
        str(WSData.get_player_money()) + " 之前 " + str(_money_before_day))

    # 关闭开关：不进货
    _reset_state(100000, 20.0)
    _reset_shelf(_city, GOODS, 8)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)
    var _cash_no_restock: int = EconomyShopUtils.get_cash(_city)
    var _shelf_no_restock: int = _shelf_count(_city, GOODS)
    WSData.system_counter = 21.0
    EconomyShopUtils.on_day_pass()
    _check("关了进货开关：不进 1 件",
        int(EconomyShopUtils.get_summary(_city).get("last_day_restock_count", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))
    _check("关了进货开关：钱箱不动", EconomyShopUtils.get_cash(_city) == _cash_no_restock,
        str(EconomyShopUtils.get_cash(_city)))
    _check("关了进货开关：该城货架不动", _shelf_count(_city, GOODS) == _shelf_no_restock,
        str(_shelf_count(_city, GOODS)))

    # 该城货架没货：进不到货
    _reset_state(100000, 30.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    WSData.system_counter = 31.0
    EconomyShopUtils.on_day_pass()
    _check("该城货架没货：进不到 1 件",
        int(EconomyShopUtils.get_summary(_city).get("last_day_restock_count", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))

    # 货架满了：进不到货
    _reset_state(100000, 40.0)
    _reset_shelf(_city, GOODS, 8)
    _open_shop_with_clerk(_city, 1)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _shop[EconomyShopConstants.FIELD_STOCK] = {GOODS: {
        EconomyShopConstants.STOCK_FIELD_COUNT: EconomyShopUtils.get_capacity(_city),
        EconomyShopConstants.STOCK_FIELD_COST: 0,
    }}
    WSData.system_counter = 41.0
    EconomyShopUtils.on_day_pass()
    _check("货架满了：进不到 1 件",
        int(EconomyShopUtils.get_summary(_city).get("last_day_restock_count", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))

    # 钱箱只够买 1 件：只进 1 件，买完正好剩 1 德里（Lv1 没折扣，雇之前雇之后同价）
    _reset_state(100000, 70.0)
    _reset_shelf(_city, GOODS, 8)
    EconomyShopUtils.rent(_city)
    var _unit_buy: int = EconomyShopUtils.get_shop_buy_price(_city, GOODS, 1)
    EconomyShopUtils.deposit(_city, _unit_buy + 501)
    EconomyShopUtils.hire_clerk(_city, 1)
    _check("钱箱正好够买 1 件", EconomyShopUtils.get_cash(_city) == _unit_buy + 1,
        str(EconomyShopUtils.get_cash(_city)) + " 期望 " + str(_unit_buy + 1))
    WSData.system_counter = 71.0
    EconomyShopUtils.on_day_pass()
    _check("钱箱只够 1 件：只进 1 件",
        int(EconomyShopUtils.get_summary(_city).get("last_day_restock_count", -1)) == 1,
        str(EconomyShopUtils.get_summary(_city)))
    _check("钱箱只够 1 件：买完剩 1 德里", EconomyShopUtils.get_cash(_city) == 1,
        str(EconomyShopUtils.get_cash(_city)))

    # 没赚头的货不进（纯函数验规则：每件赚 ≥ max(10, 卖价 × 5%)）
    _check("赚 5 德里（< 10）不进", not EconomyShopUtils._is_worth_restock(100, 95))
    _check("赚 11 德里（≥ 10）进", EconomyShopUtils._is_worth_restock(100, 89))
    _check("贵货按 5% 卡：赚 49 < 50 不进", not EconomyShopUtils._is_worth_restock(1000, 951))
    _check("贵货按 5% 卡：赚 51 ≥ 50 进", EconomyShopUtils._is_worth_restock(1000, 949))


# 8. 钱箱不够付工钱 → 掌柜停工，不卖不进货；存入后立刻恢复
func _test_no_cash_stop_and_recover() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 8)
    EconomyShopUtils.rent(_city)
    EconomyShopUtils.deposit(_city, 20000)
    EconomyShopUtils.hire_clerk(_city, 1)
    _set_goods(GOODS, 10)
    EconomyShopUtils.add_goods(_city, GOODS, 5)

    # 把钱箱取空（工钱还没到期，掌柜照常干活）
    var _all_cash: int = EconomyShopUtils.get_cash(_city)
    EconomyShopUtils.withdraw(_city, _all_cash)
    _check("钱箱取空", EconomyShopUtils.get_cash(_city) == 0, str(EconomyShopUtils.get_cash(_city)))

    var _stock_before: int = _shop_stock(_city, GOODS)
    var _shelf_before: int = _shelf_count(_city, GOODS)
    WSData.system_counter = 30.0
    EconomyShopUtils.on_day_pass()

    var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("钱箱不够付工钱：掌柜停工", not bool(_summary.get("is_working", true)), str(_summary))
    _check("钱箱不够付工钱：停工原因写了",
        str(_summary.get("stop_reason", "")) == EconomyShopConstants.REASON_STOP_NO_CASH, str(_summary))
    _check("停工不卖货：货铺件数不变", _shop_stock(_city, GOODS) == _stock_before,
        str(_shop_stock(_city, GOODS)))
    _check("停工不卖货：该城货架不变", _shelf_count(_city, GOODS) == _shelf_before,
        str(_shelf_count(_city, GOODS)))
    _check("停工不进货", int(_summary.get("last_day_restock_count", -1)) == 0, str(_summary))

    # 存入够付工钱的钱：立刻恢复
    var _deposit: Dictionary = EconomyShopUtils.deposit(_city, 1000)
    _check("存入成功", bool(_deposit.get("ok", false)), str(_deposit))
    _check("存入后掌柜立刻回来干活", bool(EconomyShopUtils.get_summary(_city).get("is_working", false)),
        str(EconomyShopUtils.get_summary(_city)))
    _check("恢复后停工原因是空的", StringUtils.is_empty(str(EconomyShopUtils.get_summary(_city).get("stop_reason", ""))),
        str(EconomyShopUtils.get_summary(_city)))

    # 恢复以后下一天照常卖货、照常扣工钱
    var _cash_before: int = EconomyShopUtils.get_cash(_city)
    WSData.system_counter = 31.0
    EconomyShopUtils.on_day_pass()
    var _summary_next: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("恢复后第二天扣了工钱", EconomyShopUtils.get_cash(_city) < _cash_before + int(_summary_next.get("last_day_income", 0)),
        str(EconomyShopUtils.get_cash(_city)))
    _check("恢复后第二天卖了货", int(_summary_next.get("last_day_sold", 0)) > 0, str(_summary_next))


# 9. 存档：写进去再读回来数值一致；没有 shops 键的老存档不崩
func _test_save_roundtrip() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 8)
    _open_shop_with_clerk(_city, 2)
    _set_goods(GOODS, 10)
    EconomyShopUtils.add_goods(_city, GOODS, 4)
    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()

    var _cash: int = EconomyShopUtils.get_cash(_city)
    var _clerk_level: int = int(EconomyShopUtils.get_shop(_city).get(EconomyShopConstants.FIELD_CLERK_LEVEL, 0))
    var _stock_count: int = _shop_stock(_city, GOODS)
    var _player_count: int = _shop_player_count(_city, GOODS)
    var _last_sold: int = int(EconomyShopUtils.get_summary(_city).get("last_day_sold", 0))
    var _allow_restock: bool = bool(EconomyShopUtils.get_summary(_city).get("allow_restock", false))
    _check("存档前：掌柜 2 档", _clerk_level == 2, str(_clerk_level))
    _check("存档前：货铺有货", _stock_count > 0, str(_stock_count))

    # 存档是 JSON：整数会变成小数，读回来要照样能用
    var _economy_json: Dictionary = JSON.parse_string(JSON.stringify(WSData.economy_data))
    WSData.economy_data = {}
    _check("清空后没有货铺", EconomyShopUtils.get_shop_count() == 0, str(EconomyShopUtils.get_shop_count()))
    _check("清空后查不到这家店", EconomyShopUtils.get_shop(_city).is_empty())

    WSData.economy_data = _economy_json
    _check("读回来货铺还在", EconomyShopUtils.has_shop(_city))
    _check("读回来钱箱对得上", EconomyShopUtils.get_cash(_city) == _cash,
        str(EconomyShopUtils.get_cash(_city)) + " 期望 " + str(_cash))
    _check("读回来掌柜档位对", int(EconomyShopUtils.get_shop(_city).get(EconomyShopConstants.FIELD_CLERK_LEVEL, 0)) == _clerk_level,
        str(EconomyShopUtils.get_shop(_city)))
    _check("读回来货架件数对", _shop_stock(_city, GOODS) == _stock_count,
        str(_shop_stock(_city, GOODS)) + " 期望 " + str(_stock_count))
    _check("读回来玩家件数对", _shop_player_count(_city, GOODS) == _player_count,
        str(_shop_player_count(_city, GOODS)) + " 期望 " + str(_player_count))
    _check("读回来当天卖出件数对",
        int(EconomyShopUtils.get_summary(_city).get("last_day_sold", -1)) == _last_sold,
        str(EconomyShopUtils.get_summary(_city)))
    _check("读回来进货开关对", bool(EconomyShopUtils.get_summary(_city).get("allow_restock", not _allow_restock)) == _allow_restock,
        str(EconomyShopUtils.get_summary(_city)))

    # 读回来以后照样能日结（int 转 float 不能挡住）。这里开着进货，货卖完会被补回 3 件，
    # 所以看当天卖出件数，不看货架件数。
    var _cash_before_next: int = EconomyShopUtils.get_cash(_city)
    WSData.system_counter = 12.0
    EconomyShopUtils.on_day_pass()
    var _summary_next: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("读回来以后照样卖货", int(_summary_next.get("last_day_sold", 0)) > 0, str(_summary_next))
    _check("读回来以后照样记账",
        int(EconomyShopUtils.get_shop(_city).get(EconomyShopConstants.FIELD_LAST_DAY, 0)) == 12,
        str(EconomyShopUtils.get_shop(_city)))
    _check("读回来以后钱箱按当天收支变化",
        EconomyShopUtils.get_cash(_city) == _cash_before_next + int(_summary_next.get("last_day_income", 0))
            - int(_summary_next.get("last_day_restock_cost", 0)),
        str(EconomyShopUtils.get_cash(_city)) + " 之前 " + str(_cash_before_next))

    # 退租：货退回背包；退款 = 钱箱 − 掌柜池成本（掌柜的货也回背包）
    var _bag_before: int = _goods_count(GOODS)
    var _money_before: int = WSData.get_player_money()
    var _cash_before: int = EconomyShopUtils.get_cash(_city)
    var _clerk_cost_before: int = EconomyShopUtils._get_clerk_cost_total(EconomyShopUtils.get_shop(_city))
    var _stock_before: int = _shop_stock(_city, GOODS)
    var _close: Dictionary = EconomyShopUtils.close_shop(_city)
    _check("退租成功", bool(_close.get("ok", false)), str(_close))
    _check("退租后没有货铺", not EconomyShopUtils.has_shop(_city))
    _check("退租后货回到背包", _goods_count(GOODS) == _bag_before + _stock_before,
        str(_goods_count(GOODS)) + " 期望 " + str(_bag_before + _stock_before))
    _check("退租后钱回到钱包（扣掉掌柜池成本）",
        WSData.get_player_money() == _money_before + _cash_before - _clerk_cost_before,
        str(WSData.get_player_money() - _money_before) + " 期望 " + str(_cash_before - _clerk_cost_before))


# 9b. 老存档没有 shops 键：不崩、读成没有货铺
func _test_old_save_without_key() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 5)

    # 老存档：economy_data 里只有账本的老字段
    WSData.economy_data = {"version": 1, "accum": {}, "ledger": []}
    _check("老存档：店铺数 0", EconomyShopUtils.get_shop_count() == 0, str(EconomyShopUtils.get_shop_count()))
    _check("老存档：查不到货铺", EconomyShopUtils.get_shop(_city).is_empty())
    _check("老存档：追踪面板没有货铺行", EconomyShopUtils.get_track_lines().is_empty())
    _check("老存档：摘要给默认值", int(EconomyShopUtils.get_summary(_city).get("cash", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))
    _check("老存档：能查租金", EconomyShopUtils.get_rent_price(_city) > 0)
    _check("老存档：能查货架容量", EconomyShopUtils.get_capacity(_city) == 20)

    # 日结不能崩
    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()
    _check("老存档：日结不崩", true)

    # 老存档照样能租
    var _rent: Dictionary = EconomyShopUtils.rent(_city)
    _check("老存档：照样能租货铺", bool(_rent.get("ok", false)), str(_rent))
    _check("老存档：租完能查到", EconomyShopUtils.has_shop(_city))

    # 字段缺一半的坏记录也不能崩
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _shop.clear()
    _shop["cash"] = 300
    _check("坏记录：摘要不崩", int(EconomyShopUtils.get_summary(_city).get("cash", -1)) == 300,
        str(EconomyShopUtils.get_summary(_city)))
    _check("坏记录：货架视图不崩", EconomyShopUtils.get_goods_view(_city).is_empty())
    # 平时不出追踪行（只有掌柜停工才出）
    _check("坏记录：追踪面板没有货铺行", EconomyShopUtils.get_track_lines().is_empty(),
        str(EconomyShopUtils.get_track_lines()))
    WSData.system_counter = 12.0
    EconomyShopUtils.on_day_pass()
    _check("坏记录：日结不崩", true)


# ---------------------------------------------------------------- 第五轮后端新增
#
# 覆盖后端最终方案第 4 节的测试清单：最终数值 / 存量上限 / 卖价 ≤ 日预算 /
# 高价货可取回 / 只取回玩家件 / 成本快照和成本 0 / 卖货先卖低成本池 /
# 亏本压货和亏本清掉 / 退租扣款 / 退租拒绝和免费取回 / 老存档缺新键。


# 该城货架上有货的杂货 uid 列表（测试自己造货架用）
func _shop_goods_uid_list(_max: int = 8) -> Array:
    var _result: Array = []
    for _uid in BSCommodityData.commodity_list.keys():
        var _goods_uid: String = str(_uid)
        if not EconomyShopUtils._is_shop_goods(_goods_uid):
            continue
        _result.append(_goods_uid)
        if _result.size() >= _max:
            break
    return _result


# 货架上这一格的玩家池成本合计
func _shop_player_cost(_location_code: String, _uid: String) -> int:
    var _entry: Dictionary = EconomyShopUtils._get_stock_entry(
        EconomyShopUtils.get_shop(_location_code), _uid
    )
    return int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_PLAYER_COST, 0))


# 货架上这一格的掌柜池成本合计
func _shop_clerk_cost(_location_code: String, _uid: String) -> int:
    var _entry: Dictionary = EconomyShopUtils._get_stock_entry(
        EconomyShopUtils.get_shop(_location_code), _uid
    )
    return int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_COST, 0))


# 直接摆一格库存（造测试数据用，绕开背包和钱箱）
func _put_stock(
    _location_code: String, _uid: String, _count: int, _clerk_cost: int, _player_cost: int, _player_count: int
) -> void:
    var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
    _shop[EconomyShopConstants.FIELD_STOCK] = {_uid: {
        EconomyShopConstants.STOCK_FIELD_COUNT: _count,
        EconomyShopConstants.STOCK_FIELD_COST: _clerk_cost,
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST: _player_cost,
    }}
    if _player_count > 0:
        _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = {_uid: _player_count}
    else:
        _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = {}


# 10. 最终数值：工钱 300 / 700 / 1200，累计雇佣 500 / 3000 / 6000，日预算 int(人口 × 0.15)
func _test_numbers() -> void :
    _reset_state(100000, 10.0)

    _check("Lv1 工钱 300", EconomyShopUtils.get_clerk_wage(1) == 300, str(EconomyShopUtils.get_clerk_wage(1)))
    _check("Lv2 工钱 700", EconomyShopUtils.get_clerk_wage(2) == 700, str(EconomyShopUtils.get_clerk_wage(2)))
    _check("Lv3 工钱 1200", EconomyShopUtils.get_clerk_wage(3) == 1200, str(EconomyShopUtils.get_clerk_wage(3)))
    _check("累计雇佣 1 档 500", int(EconomyShopConstants.CLERK_TOTAL_COST.get(1, 0)) == 500,
        str(EconomyShopConstants.CLERK_TOTAL_COST))
    _check("累计雇佣 2 档 3000", int(EconomyShopConstants.CLERK_TOTAL_COST.get(2, 0)) == 3000,
        str(EconomyShopConstants.CLERK_TOTAL_COST))
    _check("累计雇佣 3 档 6000", int(EconomyShopConstants.CLERK_TOTAL_COST.get(3, 0)) == 6000,
        str(EconomyShopConstants.CLERK_TOTAL_COST))
    _check("租金三档 2000 / 5000 / 8000",
        EconomyShopConstants.RENT_PRICE_LOW == 2000
            and EconomyShopConstants.RENT_PRICE_MID == 5000
            and EconomyShopConstants.RENT_PRICE_HIGH == 8000,
        str([EconomyShopConstants.RENT_PRICE_LOW, EconomyShopConstants.RENT_PRICE_MID, EconomyShopConstants.RENT_PRICE_HIGH]))
    _check("货架 20 → 40 → 60",
        int(EconomyShopConstants.CAPACITY_BY_LEVEL.get(0, 0)) == 20
            and int(EconomyShopConstants.CAPACITY_BY_LEVEL.get(1, 0)) == 40
            and int(EconomyShopConstants.CAPACITY_BY_LEVEL.get(2, 0)) == 60,
        str(EconomyShopConstants.CAPACITY_BY_LEVEL))

    # 造 8000 和 2200 人口的城，验日预算
    var _city_data: Dictionary = WSLocationData.get_city_data(_city)
    var _backup: int = int(CommonUtils.get_value(_city_data, "population_total", 0))
    _city_data["population_total"] = 8000
    _check("8000 人口日预算 1200", EconomyShopUtils._get_daily_budget(_city) == 1200,
        str(EconomyShopUtils._get_daily_budget(_city)))
    _check("8000 人口存量上限 840", EconomyShopUtils._get_restock_cost_cap(_city) == 840,
        str(EconomyShopUtils._get_restock_cost_cap(_city)))
    _city_data["population_total"] = 2200
    _check("2200 人口日预算 330", EconomyShopUtils._get_daily_budget(_city) == 330,
        str(EconomyShopUtils._get_daily_budget(_city)))
    _check("2200 人口存量上限 231", EconomyShopUtils._get_restock_cost_cap(_city) == 231,
        str(EconomyShopUtils._get_restock_cost_cap(_city)))
    _city_data["population_total"] = _backup


# 11. 存量上限：钱箱给足、货架空，掌柜一直进到停 → cost ≤ int(预算 × 0.7)，钱箱没花光
func _test_restock_cost_cap() -> void :
    _reset_state(100000, 10.0)
    var _city_data: Dictionary = WSLocationData.get_city_data(_city)
    var _shelf_backup = _city_data.get("goods_grocery", [])

    # 该城货架摆多种货，每种 20 件，让掌柜一直有得进
    var _uid_list: Array = _shop_goods_uid_list(8)
    _check("能找到 8 种能上货架的杂货", _uid_list.size() >= 8, str(_uid_list.size()))
    var _shelf: Array = []
    for _goods_uid in _uid_list:
        _shelf.append({"item": {"uid": _goods_uid}, "count": 20})
    _city_data["goods_grocery"] = _shelf

    _open_shop_with_clerk(_city, 1)
    _check("开局货架是空的", EconomyShopUtils._get_stock_count(EconomyShopUtils.get_shop(_city)) == 0)

    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()

    var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
    var _clerk_cost: int = EconomyShopUtils._get_clerk_cost_total(EconomyShopUtils.get_shop(_city))
    var _cap: int = EconomyShopUtils._get_restock_cost_cap(_city)
    var _stock_count: int = int(_summary.get("stock_count", 0))
    _check("掌柜进了货", int(_summary.get("last_day_restock_count", 0)) > 0, str(_summary))
    _check("存量上限 = int(日预算 × 0.7)", _cap == int(EconomyShopUtils._get_daily_budget(_city) * 7 / 10),
        str(_cap) + " 预算 " + str(EconomyShopUtils._get_daily_budget(_city)))
    _check("掌柜池成本没超上限", _clerk_cost <= _cap, str(_clerk_cost) + " 上限 " + str(_cap))
    _check("钱箱没花光", EconomyShopUtils.get_cash(_city) > 0, str(EconomyShopUtils.get_cash(_city)))

    # 没装满货架时，说明是存量上限卡住的：再进一件最便宜的就会超
    if _stock_count < EconomyShopUtils.get_capacity(_city):
        var _cheapest: int = -1
        for _goods_uid in _uid_list:
            if EconomyShopUtils._get_stock_count_of(EconomyShopUtils.get_shop(_city), _goods_uid) >= 3:
                continue
            var _buy: int = EconomyShopUtils.get_shop_buy_price(_city, _goods_uid, 1)
            if _buy <= 0:
                continue
            if _cheapest < 0 or _buy < _cheapest:
                _cheapest = _buy
        _check("再进一件最便宜的就会超上限", _cheapest > 0 and _clerk_cost + _cheapest > _cap,
            str(_clerk_cost) + " + " + str(_cheapest) + " 上限 " + str(_cap))

    _city_data["goods_grocery"] = _shelf_backup


# 12. 卖价 ≤ 日预算：小城 2200（预算 330）货架上有卖价 > 330 的货 → 掌柜一件不进；
#     玩家摆 1 件这种货给提示、能取回、钱包不变
func _test_unsellable_goods() -> void :
    _reset_state(100000, 10.0)
    var _city_data: Dictionary = WSLocationData.get_city_data(_city)
    var _shelf_backup = _city_data.get("goods_grocery", [])
    var _population_backup: int = int(CommonUtils.get_value(_city_data, "population_total", 0))

    _city_data["population_total"] = 2200
    _check("小城 2200 人口日预算 330", EconomyShopUtils._get_daily_budget(_city) == 330,
        str(EconomyShopUtils._get_daily_budget(_city)))

    # 找一种卖价超过 330 的货
    var _pricey_uid: String = ""
    for _goods_uid in _shop_goods_uid_list(30):
        if EconomyShopUtils.get_shop_sell_price(_city, _goods_uid, 1) > 330:
            _pricey_uid = _goods_uid
            break
    _check("真实数据里有卖价超过 330 的货", StringUtils.is_not_empty(_pricey_uid), _pricey_uid)

    if StringUtils.is_not_empty(_pricey_uid):
        _city_data["goods_grocery"] = [{"item": {"uid": _pricey_uid}, "count": 20}]
        _open_shop_with_clerk(_city, 1)
        WSData.system_counter = 11.0
        EconomyShopUtils.on_day_pass()

        var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
        _check("卖价超过日预算：掌柜一件不进",
            int(_summary.get("last_day_restock_count", -1)) == 0, str(_summary))
        _check("卖价超过日预算：钱箱没动",
            EconomyShopUtils.get_cash(_city) > 0 and int(_summary.get("last_day_restock_cost", -1)) == 0,
            str(_summary))

        # 玩家摆 1 件这种货：给提示、照常摆上
        _set_goods(_pricey_uid, 3)
        var _money_before: int = WSData.get_player_money()
        var _add: Dictionary = EconomyShopUtils.add_goods(_city, _pricey_uid, 1)
        _check("高价货照常摆上", bool(_add.get("ok", false)), str(_add))
        _check("高价货摆货给提示", StringUtils.is_not_empty(str(_add.get("notice", ""))), str(_add))
        _check("提示里写了日预算", str(_add.get("notice", "")).contains("330"), str(_add))

        var _row: Dictionary = {}
        for _entry in EconomyShopUtils.get_goods_view(_city):
            if str(_entry.get("uid", "")) == _pricey_uid:
                _row = _entry
        _check("货架行标出卖不动", int(_row.get("sell_price", 0)) > 330, str(_row))

        # 过一天：玩家自己摆的高价货一件都不卖
        WSData.system_counter = 12.0
        EconomyShopUtils.on_day_pass()
        _check("玩家摆的高价货过一天不卖",
            _shop_stock(_city, _pricey_uid) == 1
            and int(EconomyShopUtils.get_summary(_city).get("last_day_sold", -1)) == 0,
            str(EconomyShopUtils.get_summary(_city)))

        # 取回：成功、背包 +1、钱包不变
        var _bag_before: int = _goods_count(_pricey_uid)
        var _remove: Dictionary = EconomyShopUtils.remove_goods(_city, _pricey_uid, 1)
        _check("卖不动的货能取回", bool(_remove.get("ok", false)), str(_remove))
        _check("取回后背包 +1", _goods_count(_pricey_uid) == _bag_before + 1,
            str(_goods_count(_pricey_uid)) + " 之前 " + str(_bag_before))
        _check("取回不动钱包", WSData.get_player_money() == _money_before,
            str(WSData.get_player_money()) + " 之前 " + str(_money_before))

    _city_data["goods_grocery"] = _shelf_backup
    _city_data["population_total"] = _population_backup


# 13. 只取回玩家件：玩家 1 件 + 掌柜 2 件，取 2 件 → 整笔拒绝，件数和成本都不变
func _test_player_only_remove() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)
    _put_stock(_city, GOODS, 3, 140, 300, 1)

    var _remove: Dictionary = EconomyShopUtils.remove_goods(_city, GOODS, 2)
    _check("取 2 件（玩家只有 1 件）被拒", not bool(_remove.get("ok", true)), str(_remove))
    _check("拒绝理由是「只能取回你自己摆的货」",
        str(_remove.get("reason", "")) == EconomyShopConstants.REASON_PLAYER_ONLY, str(_remove))
    _check("被拒后玩家件数不变", _shop_player_count(_city, GOODS) == 1,
        str(_shop_player_count(_city, GOODS)))
    _check("被拒后玩家池成本不变", _shop_player_cost(_city, GOODS) == 300,
        str(_shop_player_cost(_city, GOODS)))
    _check("被拒后货架件数不变", _shop_stock(_city, GOODS) == 3, str(_shop_stock(_city, GOODS)))

    # 取 1 件（正好是玩家那件）：成功，掌柜池不动
    var _one: Dictionary = EconomyShopUtils.remove_goods(_city, GOODS, 1)
    _check("取 1 件成功", bool(_one.get("ok", false)), str(_one))
    _check("取完玩家件数 0", _shop_player_count(_city, GOODS) == 0, str(_shop_player_count(_city, GOODS)))
    _check("取完玩家池成本清 0", _shop_player_cost(_city, GOODS) == 0, str(_shop_player_cost(_city, GOODS)))
    _check("取完掌柜池成本不动", _shop_clerk_cost(_city, GOODS) == 140, str(_shop_clerk_cost(_city, GOODS)))


# 14. 成本快照和成本 0：背包均价 300 摆 2 件 → 玩家池成本 600，之后背包均价变了也不动；
#     战利品（没买入记录）记 0，不按进价兜底
func _test_cost_snapshot() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)

    _set_goods(GOODS, 3)
    EconomyIntelUtils.record_purchase(GOODS, 3, 900)
    _check("背包均价 300", EconomyIntelUtils.get_avg_cost(GOODS) == 300,
        str(EconomyIntelUtils.get_avg_cost(GOODS)))

    var _add: Dictionary = EconomyShopUtils.add_goods(_city, GOODS, 2)
    _check("摆 2 件成功", bool(_add.get("ok", false)), str(_add))
    _check("玩家池成本 = 2 × 300 = 600", _shop_player_cost(_city, GOODS) == 600,
        str(_shop_player_cost(_city, GOODS)))
    _check("掌柜池成本还是 0", _shop_clerk_cost(_city, GOODS) == 0, str(_shop_clerk_cost(_city, GOODS)))

    var _row: Dictionary = EconomyShopUtils.get_goods_view(_city)[0]
    _check("货架行 your_cost 是 300", int(_row.get("your_cost", 0)) == 300, str(_row))

    # 背包均价改成 100：货架上那 2 件的快照成本不动
    EconomyIntelUtils.record_purchase(GOODS, 1, 100)
    _check("背包均价改成 100", EconomyIntelUtils.get_avg_cost(GOODS) == 100,
        str(EconomyIntelUtils.get_avg_cost(GOODS)))
    _check("摆上去的成本快照不变", _shop_player_cost(_city, GOODS) == 600,
        str(_shop_player_cost(_city, GOODS)))

    # 战利品（没有买入记录）：均价 0，记 0 成本，不按进价兜底
    var _loot_uid: String = ""
    for _goods_uid in _shop_goods_uid_list(30):
        if _goods_uid != GOODS:
            _loot_uid = _goods_uid
            break
    _set_goods(_loot_uid, 2)
    _check("战利品没有买入记录，均价 0", EconomyIntelUtils.get_avg_cost(_loot_uid) == 0,
        str(EconomyIntelUtils.get_avg_cost(_loot_uid)))
    var _loot_add: Dictionary = EconomyShopUtils.add_goods(_city, _loot_uid, 2)
    _check("摆战利品成功", bool(_loot_add.get("ok", false)), str(_loot_add))
    _check("战利品成本记 0", _shop_player_cost(_city, _loot_uid) == 0,
        str(_shop_player_cost(_city, _loot_uid)))


# 15. 卖货先卖低成本池：玩家池单件 300、掌柜池单件 70 各 1 件，卖 1 件 → 减掌柜池，玩家件数不变
func _test_sell_low_cost_pool_first() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)
    _put_stock(_city, GOODS, 2, 70, 300, 1)

    var _sell_price: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    _check("卖价比掌柜成本高，能卖", _sell_price > 70, str(_sell_price))

    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()

    var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("卖了 1 件", int(_summary.get("last_day_sold", -1)) == 1, str(_summary))
    _check("卖的是掌柜池：掌柜池成本清 0", _shop_clerk_cost(_city, GOODS) == 0,
        str(_shop_clerk_cost(_city, GOODS)))
    _check("玩家件数不变", _shop_player_count(_city, GOODS) == 1,
        str(_shop_player_count(_city, GOODS)))
    _check("玩家池成本不变", _shop_player_cost(_city, GOODS) == 300,
        str(_shop_player_cost(_city, GOODS)))
    _check("货架还剩 1 件", _shop_stock(_city, GOODS) == 1, str(_shop_stock(_city, GOODS)))


# 16. 亏本压货和亏本清掉：成本比卖价高 6 → 不点清掉一件不卖、held=true、货还在；
#     点了清掉 → 卖出、last_day_cost 记 6、指令清空
func _test_held_and_clear() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)

    var _sell_price: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    _check("卖价是正数", _sell_price > 0, str(_sell_price))
    # 玩家池单件成本 = 卖价 + 6，摆上去就是亏本压货
    _put_stock(_city, GOODS, 1, 0, _sell_price + 6, 1)

    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()

    var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("亏本压着：一件不卖", int(_summary.get("last_day_sold", -1)) == 0, str(_summary))
    _check("亏本压着：货还在", _shop_stock(_city, GOODS) == 1, str(_shop_stock(_city, GOODS)))
    var _row: Dictionary = EconomyShopUtils.get_goods_view(_city)[0]
    _check("货架行标了 held", bool(_row.get("held", false)), str(_row))
    _check("每件赚是负的", int(_row.get("profit", 0)) < 0, str(_row))
    _check("还没点清掉", not bool(_row.get("clear_on", true)), str(_row))

    # 点「亏本清掉」→ 下一天卖出，亏的钱进 last_day_cost
    var _clear: Dictionary = EconomyShopUtils.set_clear_order(_city, GOODS, true)
    _check("点亏本清掉成功", bool(_clear.get("ok", false)), str(_clear))
    _check("货架行标了 clear_on", bool(EconomyShopUtils.get_goods_view(_city)[0].get("clear_on", false)),
        str(EconomyShopUtils.get_goods_view(_city)))

    WSData.system_counter = 12.0
    EconomyShopUtils.on_day_pass()
    var _summary_2: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("点了清掉：卖出 1 件", int(_summary_2.get("last_day_sold", -1)) == 1, str(_summary_2))
    _check("亏的钱记 last_day_cost = 6", int(_summary_2.get("last_day_cost", -1)) == 6, str(_summary_2))
    _check("压货卖完指令清空",
        EconomyShopUtils._get_clear_orders(EconomyShopUtils.get_shop(_city)).is_empty(),
        str(EconomyShopUtils._get_clear_orders(EconomyShopUtils.get_shop(_city))))
    _check("压货卖完货架空了", _shop_stock(_city, GOODS) == 0, str(_shop_stock(_city, GOODS)))

    # 混合日：一件赚（掌柜池成本 10）、一件亏着清掉（玩家池成本 卖价 + 6）→ 净赚，last_day_cost 记 0
    _put_stock(_city, GOODS, 2, 10, _sell_price + 6, 1)
    EconomyShopUtils.set_clear_order(_city, GOODS, true)
    WSData.system_counter = 13.0
    EconomyShopUtils.on_day_pass()
    var _summary_3: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("混合日两件都卖了", int(_summary_3.get("last_day_sold", -1)) == 2, str(_summary_3))
    _check("混合日净赚：last_day_cost 记 0", int(_summary_3.get("last_day_cost", -1)) == 0, str(_summary_3))

    # 混合日净亏：亏的那件亏 500，赚的那件赚不回 → last_day_cost 大于 0
    _put_stock(_city, GOODS, 2, 10, _sell_price + 500, 1)
    EconomyShopUtils.set_clear_order(_city, GOODS, true)
    WSData.system_counter = 14.0
    EconomyShopUtils.on_day_pass()
    var _summary_4: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("混合日净亏：last_day_cost 大于 0", int(_summary_4.get("last_day_cost", 0)) > 0, str(_summary_4))


# 17. 退租扣款：钱箱 1000、掌柜池成本 300 → 退款只回 700，掌柜的货进背包
func _test_close_shop_money() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)
    EconomyShopUtils.deposit(_city, 1500)
    EconomyShopUtils.hire_clerk(_city, 1)
    _check("雇完掌柜钱箱 1000", EconomyShopUtils.get_cash(_city) == 1000,
        str(EconomyShopUtils.get_cash(_city)))
    _put_stock(_city, GOODS, 1, 300, 0, 0)

    var _money_before: int = WSData.get_player_money()
    var _bag_before: int = _goods_count(GOODS)
    var _close: Dictionary = EconomyShopUtils.close_shop(_city)
    _check("退租成功", bool(_close.get("ok", false)), str(_close))
    _check("退款只回 700（钱箱 1000 − 掌柜成本 300）",
        WSData.get_player_money() == _money_before + 700,
        str(WSData.get_player_money() - _money_before))
    _check("掌柜的货进背包", _goods_count(GOODS) == _bag_before + 1,
        str(_goods_count(GOODS)) + " 之前 " + str(_bag_before))

    # 退租拒绝：钱箱 100、掌柜成本 300、钱包 150 → 要补 200，还差 50，拒绝且货架和钱箱不变
    _reset_state(100000, 20.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)
    EconomyShopUtils.deposit(_city, 600)
    EconomyShopUtils.hire_clerk(_city, 1)
    _put_stock(_city, GOODS, 1, 300, 0, 0)
    _check("退租拒绝前钱箱 100", EconomyShopUtils.get_cash(_city) == 100,
        str(EconomyShopUtils.get_cash(_city)))
    WSData.player_data["money"] = 150

    var _refuse: Dictionary = EconomyShopUtils.close_shop(_city)
    _check("钱包不够：退租被拒", not bool(_refuse.get("ok", true)), str(_refuse))
    _check("拒绝理由写了还差 50 德里", str(_refuse.get("reason", "")).contains("50"), str(_refuse))
    _check("被拒后货铺还在", EconomyShopUtils.has_shop(_city))
    _check("被拒后钱箱不变", EconomyShopUtils.get_cash(_city) == 100, str(EconomyShopUtils.get_cash(_city)))
    _check("被拒后货架不变", _shop_stock(_city, GOODS) == 1, str(_shop_stock(_city, GOODS)))
    _check("被拒后钱包不变", WSData.get_player_money() == 150, str(WSData.get_player_money()))

    # 免费取回：钱箱正好够付掌柜成本时退租成功，玩家 2 件回背包且不扣钱
    _reset_state(100000, 30.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)
    EconomyShopUtils.deposit(_city, 200)
    _put_stock(_city, GOODS, 4, 200, 0, 2)
    WSData.player_data["money"] = 0

    var _bag_before_2: int = _goods_count(GOODS)
    var _free_close: Dictionary = EconomyShopUtils.close_shop(_city)
    _check("钱包 0 也能退租", bool(_free_close.get("ok", false)), str(_free_close))
    _check("退租不动钱包", WSData.get_player_money() == 0, str(WSData.get_player_money()))
    _check("4 件货全回背包", _goods_count(GOODS) == _bag_before_2 + 4,
        str(_goods_count(GOODS)) + " 之前 " + str(_bag_before_2))


# 18. 老存档：格子只有 count / cost，没有 player_cost / clear_orders / last_day_cost
func _test_old_stock_without_new_keys() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)

    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _shop[EconomyShopConstants.FIELD_STOCK] = {GOODS: {
        EconomyShopConstants.STOCK_FIELD_COUNT: 2,
        EconomyShopConstants.STOCK_FIELD_COST: 100,
    }}
    # 坏数据：player_count 比 count 还大
    _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = {GOODS: 3}
    _shop.erase(EconomyShopConstants.FIELD_CLEAR_ORDERS)
    _shop.erase(EconomyShopConstants.FIELD_LAST_COST)

    var _view: Array = EconomyShopUtils.get_goods_view(_city)
    _check("老存档：货架视图不崩", _view.size() == 1, str(_view))
    if _view.size() == 1:
        _check("老存档：player_count 按 count 夹住", int(_view[0].get("player_count", -1)) == 2, str(_view[0]))
        _check("老存档：clerk_count 是 0", int(_view[0].get("clerk_count", -1)) == 0, str(_view[0]))
        _check("老存档：held 是布尔", _view[0].get("held") is bool, str(_view[0]))
        _check("老存档：clear_on 是 false", not bool(_view[0].get("clear_on", true)), str(_view[0]))

    _check("老存档：摘要 last_day_cost 读成 0",
        int(EconomyShopUtils.get_summary(_city).get("last_day_cost", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))

    # 货照常卖
    var _sell_price: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    if _sell_price > 0:
        WSData.system_counter = 11.0
        EconomyShopUtils.on_day_pass()
        _check("老存档：货照常卖", int(EconomyShopUtils.get_summary(_city).get("last_day_sold", -1)) > 0,
            str(EconomyShopUtils.get_summary(_city)))


# ---------------------------------------------------------------- 第十四轮：封顶额度 / 追踪行 / 目标 / 客流


func _pool_of(_location_code: String) -> int:
    return EconomyShopUtils.get_pool(_location_code)


# 封顶额度：当期净利（扣工钱）× 10%、扣减、不为负、坏存档夹住；没有起步值
func _test_pool_cap() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)

    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _check("封顶：新店还没赚到钱时可用 0", _pool_of(_city) == 0, str(_pool_of(_city)))

    # 累计 2000 − 工钱 300 = 1700 → 上限 170
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 2000
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    _shop[EconomyShopConstants.FIELD_POOL] = 170
    _check("封顶：累计 2000 扣工钱后可用 170", _pool_of(_city) == 170, str(_pool_of(_city)))

    # 累计 300 正好抵掉工钱 → 0
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 300
    _shop[EconomyShopConstants.FIELD_POOL] = 0
    _check("封顶：累计刚够工钱时可用 0", _pool_of(_city) == 0, str(_pool_of(_city)))

    # 累计 2000 花掉 45 → 可用 125、已用 45
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 2000
    _shop[EconomyShopConstants.FIELD_POOL] = 170
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    var _spent: int = EconomyShopUtils._spend_pool(_shop, 45)
    _check("封顶：花掉 45", _spent == 45, str(_spent))
    _check("封顶：扣减后可用 125", _pool_of(_city) == 125, str(_pool_of(_city)))
    _check("封顶：已用 45", int(_shop.get(EconomyShopConstants.FIELD_POOL_USED, 0)) == 45,
        str(_shop.get(EconomyShopConstants.FIELD_POOL_USED, 0)))

    # 花超了只花到 0，不会变成负数
    var _over: int = EconomyShopUtils._spend_pool(_shop, 99999)
    _check("封顶：花超了只花掉剩下的 125", _over == 125, str(_over))
    _check("封顶：可用不会变成负数", _pool_of(_city) == 0, str(_pool_of(_city)))

    # 坏存档：可用比上限还大，读的时候夹住
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 0
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    _shop[EconomyShopConstants.FIELD_POOL] = 99999
    _check("封顶：可用不超过上限", _pool_of(_city) == 0, str(_pool_of(_city)))

    # 累计为负按 0 算
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = -5000
    _shop[EconomyShopConstants.FIELD_POOL] = 0
    _check("封顶：累计为负按 0 算", _pool_of(_city) == 0, str(_pool_of(_city)))

    # 定稿第 3 节的三个封顶数：实测 20 天 收入 − 进货 − 工钱 的 10%
    _shop[EconomyShopConstants.FIELD_CLERK_LEVEL] = 1
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 5681 - 4180
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    _shop[EconomyShopConstants.FIELD_POOL] = 120
    _check("封顶：小城 5681−4180−300 = 1201 → 120", _pool_of(_city) == 120, str(_pool_of(_city)))
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 22705 - 16700
    _shop[EconomyShopConstants.FIELD_POOL] = 570
    _check("封顶：大城 Lv1 22705−16700−300 = 5705 → 570", _pool_of(_city) == 570,
        str(_pool_of(_city)))
    _shop[EconomyShopConstants.FIELD_CLERK_LEVEL] = 3
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 21945 - 13389
    _shop[EconomyShopConstants.FIELD_POOL] = 735
    _check("封顶：大城金牌 21945−13389−1200 = 7356 → 735", _pool_of(_city) == 735,
        str(_pool_of(_city)))


# 封顶额度：日结按当天（收入 − 进货）累计；发工钱那天（周期切换）清零回到 0
func _test_pool_wage_reset() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)

    var _sell_price: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    var _unit_cost: int = maxi(_sell_price - 40, 1)
    EconomyShopUtils._stock_add(_shop, GOODS, 3, 3 * _unit_cost, 0)
    _shop[EconomyShopConstants.FIELD_CASH] = 5000

    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()
    var _income: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_INCOME, 0))
    var _restock: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_RESTOCK_COST, 0)
    )
    var _net: int = maxi(_income - _restock, 0)
    _check("封顶：日结后累计 = 当天收入 − 进货",
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_POOL_TOTAL, 0)) == _net,
        str(_shop.get(EconomyShopConstants.FIELD_POOL_TOTAL, 0)) + " 净利 " + str(_net))
    _check("封顶：日结后可用 = max(0, (累计 − 工钱) × 10%)",
        _pool_of(_city) == maxi(
            int(maxi(_net - EconomyShopUtils.get_clerk_wage(1), 0)
                * EconomyShopConstants.POOL_RATE_PERCENT / 100), 0
        ),
        str(_pool_of(_city)))

    # 发工钱那天（周期切换）：累计和已用清零，可用回到 0
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 9000
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 30
    _shop[EconomyShopConstants.FIELD_POOL] = 0
    _shop[EconomyShopConstants.FIELD_STOCK] = {}
    _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = {}
    _shop[EconomyShopConstants.FIELD_CASH] = 5000
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = (
        int(WSData.system_counter) - TeamConfig.WAGES_INTERVAL_DAYS
    )
    WSData.system_counter = float(int(WSData.system_counter) + 1)
    EconomyShopUtils.on_day_pass()
    _check("封顶：发工钱那天可用回到 0", _pool_of(_city) == 0,
        str(_pool_of(_city)))
    _check("封顶：发工钱那天累计清零",
        int(_shop.get(EconomyShopConstants.FIELD_POOL_TOTAL, -1)) == 0,
        str(_shop.get(EconomyShopConstants.FIELD_POOL_TOTAL, -1)))
    _check("封顶：发工钱那天已用清零",
        int(_shop.get(EconomyShopConstants.FIELD_POOL_USED, -1)) == 0,
        str(_shop.get(EconomyShopConstants.FIELD_POOL_USED, -1)))


# 追踪行：只有掌柜停工才出一行，平时空数组（第十五轮起不再提醒「攒满 3 天」）
func _test_track_lines_two_cases() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _check("追踪行：没开店时为空", EconomyShopUtils.get_track_lines().is_empty(),
        str(EconomyShopUtils.get_track_lines()))

    _open_shop_with_clerk(_city, 1)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _check("追踪行：刚开张过、没攒日子时为空", EconomyShopUtils.get_track_lines().is_empty(),
        str(EconomyShopUtils.get_track_lines()))

    # 老存档里攒着待演出账也不再提醒（开张不再回放）
    _shop[EconomyShopConstants.FIELD_PENDING_SHOW] = [
        {"day": 9, "goods_uid": GOODS, "unit_price": 100},
        {"day": 10, "goods_uid": GOODS, "unit_price": 100},
        {"day": 11, "goods_uid": GOODS, "unit_price": 100},
    ]
    _check("追踪行：攒满 3 天也不再提醒（开张不回放了）",
        EconomyShopUtils.get_track_lines().is_empty(),
        str(EconomyShopUtils.get_track_lines()))

    # 掌柜停工（钱箱不够付工钱）出一行
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = (
        int(WSData.system_counter) - TeamConfig.WAGES_INTERVAL_DAYS
    )
    _shop[EconomyShopConstants.FIELD_CASH] = 0
    var _lines: Array = EconomyShopUtils.get_track_lines()
    _check("追踪行：停工也出一行", _lines.size() == 1, str(_lines))
    if _lines.size() == 1:
        var _text_stop: String = str((_lines[0] as Dictionary).get("text", ""))
        _check("追踪行：写的是掌柜停工", _text_stop.contains("停工"), _text_stop)
        _check("追踪行：带城名", _text_stop.contains(WSLocationData.get_location_name(_city)), _text_stop)
    _check("追踪行：最多一行", _lines.size() <= 1, str(_lines.size()))


# 金色目标：雇掌柜 → 开张一次 → 扩容 40 → 掌柜 2 档 → 扩容 60 → 掌柜 3 档 → 第二间 → 第三间
func _test_goal_chain() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    EconomyShopUtils.rent(_city)
    EconomyShopUtils.deposit(_city, 30000)

    var _goal: Dictionary = EconomyShopUtils.get_goal(_city)
    _check("目标：第一步是雇掌柜",
        str(_goal.get("name", "")) == EconomyShopConstants.GOAL_NAME_HIRE_CLERK, str(_goal))
    _check("目标：雇掌柜要 500", int(_goal.get("cost", -1)) == 500, str(_goal))
    _check("目标：钱够时 remain 是 0", int(_goal.get("remain", -1)) == 0, str(_goal))

    EconomyShopUtils.hire_clerk(_city, 1)
    _goal = EconomyShopUtils.get_goal(_city)
    _check("目标：雇完掌柜是开张一次",
        str(_goal.get("name", "")) == EconomyShopConstants.GOAL_NAME_OPEN_ONCE, str(_goal))
    _check("目标：开张一次不要钱", int(_goal.get("cost", -1)) == 0, str(_goal))

    # 开张一次：begin_session 落 opened_once（这里直接落字段，绕开块 2 的规则）
    EconomyShopUtils.get_shop(_city)[EconomyShopConstants.FIELD_OPENED_ONCE] = true
    _goal = EconomyShopUtils.get_goal(_city)
    _check("目标：开张过后是扩容货架",
        str(_goal.get("name", "")) == EconomyShopConstants.GOAL_NAME_UPGRADE_CAPACITY, str(_goal))
    _check("目标：扩容 40 件要 3000", int(_goal.get("cost", -1)) == 3000, str(_goal))

    EconomyShopUtils.upgrade_capacity(_city)
    _goal = EconomyShopUtils.get_goal(_city)
    _check("目标：扩容后是升级掌柜",
        str(_goal.get("name", "")) == EconomyShopConstants.GOAL_NAME_UPGRADE_CLERK, str(_goal))
    _check("目标：升 2 档补 2500", int(_goal.get("cost", -1)) == 2500, str(_goal))

    EconomyShopUtils.hire_clerk(_city, 2)
    _goal = EconomyShopUtils.get_goal(_city)
    _check("目标：2 档后是扩容 60 件",
        str(_goal.get("name", "")) == EconomyShopConstants.GOAL_NAME_UPGRADE_CAPACITY, str(_goal))
    _check("目标：扩容 60 件要 8000", int(_goal.get("cost", -1)) == 8000, str(_goal))

    EconomyShopUtils.upgrade_capacity(_city)
    _goal = EconomyShopUtils.get_goal(_city)
    _check("目标：满容量后是升 3 档",
        str(_goal.get("name", "")) == EconomyShopConstants.GOAL_NAME_UPGRADE_CLERK, str(_goal))
    _check("目标：升 3 档补 3000", int(_goal.get("cost", -1)) == 3000, str(_goal))

    EconomyShopUtils.hire_clerk(_city, 3)
    _goal = EconomyShopUtils.get_goal(_city)
    _check("目标：3 档后是第二间",
        str(_goal.get("name", "")) == EconomyShopConstants.GOAL_NAME_OPEN_SECOND, str(_goal))
    _check("目标：第二间差的是那座城的租金", int(_goal.get("cost", -1)) > 0, str(_goal))

    # 第二间开起来之后切第三间
    var _other_code: String = ""
    for _code in EconomyPriceUtils.get_grocery_location_code_list():
        var _candidate: String = str(_code)
        if _candidate == _city or EconomyShopUtils.has_shop(_candidate):
            continue
        _other_code = _candidate
        break
    if StringUtils.is_not_empty(_other_code):
        var _rent: Dictionary = EconomyShopUtils.rent(_other_code)
        _check("目标：第二间能租下来", bool(_rent.get("ok", false)), str(_rent))
        _goal = EconomyShopUtils.get_goal(_city)
        _check("目标：两家店后是第三间",
            str(_goal.get("name", "")) == EconomyShopConstants.GOAL_NAME_OPEN_THIRD, str(_goal))


# 今日客流：只读换算，sold = 今天已卖件数，can_sell = 剩余日预算 ÷ 最低卖价
func _test_traffic_view() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    var _empty: Dictionary = EconomyShopUtils.get_traffic_view(_city)
    _check("客流：没开店是 0/0",
        int(_empty.get("sold", -1)) == 0 and int(_empty.get("can_sell", -1)) == 0, str(_empty))

    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    var _sell_price: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    EconomyShopUtils._stock_add(_shop, GOODS, 3, 3 * maxi(_sell_price - 40, 1), 0)
    var _budget: int = EconomyShopUtils._get_daily_budget(_city)

    _shop[EconomyShopConstants.FIELD_LAST_DAY] = 0
    var _view: Dictionary = EconomyShopUtils.get_traffic_view(_city)
    _check("客流：今天还没结算时已卖 0", int(_view.get("sold", -1)) == 0, str(_view))
    _check("客流：今天还没结算时还能卖 日预算 ÷ 最低卖价",
        int(_view.get("can_sell", -1)) == _budget / _sell_price,
        str(_view) + " 预算 " + str(_budget) + " 卖价 " + str(_sell_price))

    _shop[EconomyShopConstants.FIELD_LAST_DAY] = int(WSData.system_counter)
    _shop[EconomyShopConstants.FIELD_LAST_SOLD] = 2
    _shop[EconomyShopConstants.FIELD_LAST_INCOME] = 100
    _view = EconomyShopUtils.get_traffic_view(_city)
    _check("客流：今天已卖 2 件", int(_view.get("sold", -1)) == 2, str(_view))
    _check("客流：还能卖 (日预算 − 100) ÷ 最低卖价",
        int(_view.get("can_sell", -1)) == (_budget - 100) / _sell_price, str(_view))


# ------------------------------------------------------------------ 第十五轮：守店（预支日结）


# 20 个世界日的实测基线（重构前后逐项相等，抓自第十四轮代码）
const BASELINE_ROWS: Array = [
    [5, 671, 0, 37], [3, 371, 85, 65], [3, 356, 249, 76], [3, 356, 249, 87],
    [3, 356, 249, 97], [3, 356, 249, 108], [3, 356, 249, 119], [3, 356, 249, 129],
    [3, 356, 249, 140], [3, 356, 249, 151], [3, 356, 249, 162], [3, 356, 249, 172],
    [3, 356, 249, 183], [3, 356, 249, 194], [3, 356, 249, 204], [3, 356, 249, 215],
    [3, 356, 249, 226], [3, 356, 249, 236], [3, 356, 249, 247], [3, 356, 249, 0],
]
const BASELINE_NET: int = 2583


# 这间店的待演出账（只读，别改）
func _pending_list(_location_code: String) -> Array:
    return EconomyShopUtils._get_pending_show_list(EconomyShopUtils.get_shop(_location_code))


# 守店测试的统一开局：世界日 10、钱箱 20000、1 档掌柜、玩家摆 10 件、该城货架 20 件
func _keep_setup() -> void:
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 20)
    _set_goods(GOODS, 10)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.add_goods(_city, GOODS, 10)


# 不守店跑 20 个世界日，逐日返回 [卖出件数, 收入, 进货花的钱, 封顶可用]
func _run_20_days() -> Dictionary:
    _keep_setup()
    var _cash_start: int = EconomyShopUtils.get_cash(_city)
    var _rows: Array = []
    for _day in range(11, 31):
        WSData.system_counter = float(_day)
        EconomyShopUtils.on_day_pass()
        var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
        _rows.append([
            int(_summary.get("last_day_sold", 0)),
            int(_summary.get("last_day_income", 0)),
            int(_summary.get("last_day_restock_cost", 0)),
            _pool_of(_city),
        ])
    return {
        "cash_start": _cash_start,
        "cash_end": EconomyShopUtils.get_cash(_city),
        "net": EconomyShopUtils.get_cash(_city) - _cash_start,
        "rows": _rows,
    }


# 24. 不守店时 20 个世界日的净利、成交、封顶和第十四轮逐项相等
func _test_keep_no_change_20_days() -> void:
    var _result: Dictionary = _run_20_days()
    _check("守店：不守店 20 天净利仍是 2583", int(_result.get("net", 0)) == BASELINE_NET,
        str(_result.get("net")) + " 期望 " + str(BASELINE_NET))
    var _rows: Array = _result.get("rows", [])
    _check("守店：不守店 20 天逐日成交 / 封顶逐项相等", _rows == BASELINE_ROWS,
        str(_rows))
    # 逐日单独报，方便定位哪一天变了
    for _index in range(mini(_rows.size(), BASELINE_ROWS.size())):
        _check("守店：第 " + str(11 + _index) + " 天和基线一致", _rows[_index] == BASELINE_ROWS[_index],
            str(_rows[_index]) + " 期望 " + str(BASELINE_ROWS[_index]))
    _check("守店：不守店时店内日 = 世界日",
        EconomyShopUtils.get_shop_day(_city) == int(WSData.system_counter),
        str(EconomyShopUtils.get_shop_day(_city)))
    _check("守店：不守店时没提前结", EconomyShopUtils.get_day_ahead(_city) == 0,
        str(EconomyShopUtils.get_day_ahead(_city)))


# ---------------------------------------------------------------- 第十五轮返工：开张账本
#
# 开张和被动日结卖的是同一份账本（一天一份日预算），所以「开张逐笔卖完」必须和
# 「被动同一天逐笔」逐项相同：顺序、单价、钱箱、货架、城货架、封顶额度。
# 下面的 A / B 两组跑同一段时间逐日对比。


# 被动：照 on_day_pass 里那一套结一天，把逐笔成交拿回来（测试要逐笔比）
func _passive_day(_day: int) -> Array:
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    var _entries: Array = EconomyShopUtils._settle_shop_day(_shop, _day, false)
    _shop[EconomyShopConstants.FIELD_SETTLED_DAY] = _day
    return _entries


# 把账本里的件一件件卖完（模拟块 4 一位位客人上门）
func _sell_ledger_out(_day: int) -> Array:
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    var _entries: Array = []
    var _guard: int = 0
    while _guard < 1024:
        _guard += 1
        var _result: Dictionary = EconomyShopUtils.sell_next_piece(_city)
        if bool(_result.get("ok", false)):
            _entries.append({
                "day": _day,
                "goods_uid": str(_result.get("goods_uid", "")),
                "unit_price": int(_result.get("unit_price", 0)),
            })
            continue
        if EconomyShopUtils._get_ledger_pieces(_shop).is_empty():
            break
    return _entries


# 开张一天：按块 2 的 begin_session 那一套（先查工钱、再建账本），然后一件一件卖
func _open_day(_day: int) -> Array:
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    EconomyShopUtils._pay_wage_if_due(_shop, _clerk_level, _day)
    EconomyShopUtils.build_day_ledger(_city)
    return _sell_ledger_out(_day)


# 一家店此刻的对外状态：钱箱 / 货架 / 城货架 / 封顶 / 当天统计
func _state_snapshot() -> Array:
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    return [
        EconomyShopUtils.get_cash(_city),
        EconomyShopUtils._get_stock_count(_shop),
        _shelf_count(_city, GOODS),
        EconomyShopUtils.get_pool(_city),
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_DAY, 0)),
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_SOLD, 0)),
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_INCOME, 0)),
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_COST, 0)),
    ]


# 25. 开张逐笔卖完 = 被动同一天逐笔：20 天逐日比成交、比钱箱 / 货架 / 城货架 / 封顶
func _test_open_equals_passive() -> void:
    # A 组：一次也不开张，全靠日结（被动）
    _keep_setup()
    var _a_entries: Array = []
    var _a_states: Array = []
    for _day in range(11, 31):
        WSData.system_counter = float(_day)
        _a_entries.append(_passive_day(_day))
        _a_states.append(_state_snapshot())

    # B 组：同样的开局，每天在世界日 _day − 1 开张卖完，再让世界日追上来
    _keep_setup()
    var _b_entries: Array = []
    var _b_states: Array = []
    for _day in range(11, 31):
        WSData.system_counter = float(_day - 1)
        var _open_entries: Array = _open_day(_day)
        WSData.system_counter = float(_day)
        var _settle_entries: Array = _passive_day(_day)
        _b_entries.append(_open_entries + _settle_entries)
        _b_states.append(_state_snapshot())

    var _a_total: int = 0
    for _day_entries in _a_entries:
        _a_total += (_day_entries as Array).size()
    var _b_total: int = 0
    for _day_entries in _b_entries:
        _b_total += (_day_entries as Array).size()

    _check("开张：20 天有成交", _a_total > 0, str(_a_total))
    _check("开张：开张和被动成交笔数一样", _a_total == _b_total,
        str(_a_total) + " vs " + str(_b_total))
    _check("开张：开张和被动 20 天逐笔完全一致（顺序 / 货物 / 单价）",
        _a_entries == _b_entries, str(_b_entries))
    _check("开张：开张和被动 20 天状态完全一致（钱箱 / 货架 / 城货架 / 封顶 / 统计）",
        _a_states == _b_states, str(_b_states))

    # 逐日报，方便定位是哪一天变了
    for _index in range(mini(_a_entries.size(), _b_entries.size())):
        _check("开张：第 " + str(11 + _index) + " 天逐笔一致",
            _a_entries[_index] == _b_entries[_index], str(_b_entries[_index]))
        _check("开张：第 " + str(11 + _index) + " 天状态一致",
            _a_states[_index] == _b_states[_index], str(_b_states[_index]))


# 26. 卖一半停手后日结补卖，逐笔仍全等；补卖的件数记在 settled_left
func _test_open_half_then_settle() -> void:
    # A 组：被动结一天
    _keep_setup()
    WSData.system_counter = 11.0
    var _a_entries: Array = _passive_day(11)
    var _a_state: Array = _state_snapshot()
    _check("开张：被动这一天有成交", _a_entries.size() > 1, str(_a_entries.size()))

    # B 组：开张只卖一半就关面板，剩下的留给掌柜在天亮日结补卖
    _keep_setup()
    WSData.system_counter = 10.0
    EconomyShopUtils.build_day_ledger(_city)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    var _pieces_before: int = EconomyShopUtils._get_ledger_pieces(_shop).size()
    _check("开张：账本里排好了件", _pieces_before > 1, str(_pieces_before))
    _check("开张：开张中店内日 = 账本的日子（世界日还没追上来）",
        EconomyShopUtils.get_shop_day(_city) == 11,
        str(EconomyShopUtils.get_shop_day(_city)))

    var _half: int = int(_pieces_before / 2)
    var _b_entries: Array = []
    for _index in range(_half):
        var _result: Dictionary = EconomyShopUtils.sell_next_piece(_city)
        _check("开张：卖第 " + str(_index + 1) + " 件成功",
            bool(_result.get("ok", false)), str(_result))
        _b_entries.append({
            "day": 11,
            "goods_uid": str(_result.get("goods_uid", "")),
            "unit_price": int(_result.get("unit_price", 0)),
        })
    _check("开张：卖一半后账本还剩件",
        EconomyShopUtils._get_ledger_pieces(_shop).size() == _pieces_before - _half,
        str(EconomyShopUtils._get_ledger_pieces(_shop).size()))

    # 天亮：世界日追上来，掌柜把余下的卖完
    WSData.system_counter = 11.0
    _b_entries.append_array(_passive_day(11))
    _check("开张：卖一半停手后日结补卖，逐笔仍全等", _a_entries == _b_entries,
        str(_a_entries) + " vs " + str(_b_entries))
    _check("开张：卖一半停手后日结补卖，状态仍全等", _a_state == _state_snapshot(),
        str(_a_state) + " vs " + str(_state_snapshot()))
    _check("开张：日结补卖的件数记在 settled_left",
        int(EconomyShopUtils.get_summary(_city).get("settled_left", -1)) == _a_entries.size() - _half,
        str(EconomyShopUtils.get_summary(_city)) + " 期望 " + str(_a_entries.size() - _half))
    _check("开张：账本卖完清掉了", EconomyShopUtils.get_day_ledger(_city).is_empty(),
        str(EconomyShopUtils.get_day_ledger(_city)))

    # 没开张的那一天 settled_left 是 0
    WSData.system_counter = 12.0
    _passive_day(12)
    _check("开张：没开张的一天 settled_left 是 0",
        int(EconomyShopUtils.get_summary(_city).get("settled_left", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))


# 27. 同一世界日连开 3 次不多卖
func _test_open_three_times_same_day() -> void:
    _keep_setup()
    WSData.system_counter = 10.0
    var _first: Array = _open_day(11)
    var _cash_after: int = EconomyShopUtils.get_cash(_city)
    var _stock_after: int = _shop_stock(_city, GOODS)
    var _shelf_after: int = _shelf_count(_city, GOODS)
    var _sold_after: int = int(CommonUtils.get_value(
        EconomyShopUtils.get_shop(_city), EconomyShopConstants.FIELD_LAST_SOLD, 0))
    _check("开张：第一次开张卖了货", _first.size() > 0, str(_first.size()))

    for _index in range(2):
        var _ledger: Dictionary = EconomyShopUtils.build_day_ledger(_city)
        _check("开张：同一天再开张不重排（账本还是这一天的日子）",
            int(_ledger.get("day", 0)) == 11, str(_ledger))
        _check("开张：同一天再开张账本没有新件",
            EconomyShopUtils._get_ledger_pieces(EconomyShopUtils.get_shop(_city)).is_empty(),
            str(_ledger))
        var _again: Array = _sell_ledger_out(11)
        _check("开张：同一天再开张一件也不多卖", _again.is_empty(), str(_again))
        _check("开张：同一天再开张钱箱不变", EconomyShopUtils.get_cash(_city) == _cash_after,
            str(EconomyShopUtils.get_cash(_city)) + " 之前 " + str(_cash_after))
        _check("开张：同一天再开张货架不变", _shop_stock(_city, GOODS) == _stock_after,
            str(_shop_stock(_city, GOODS)))
        _check("开张：同一天再开张城货架不变", _shelf_count(_city, GOODS) == _shelf_after,
            str(_shelf_count(_city, GOODS)))
        _check("开张：同一天再开张当天成交件数不变",
            int(CommonUtils.get_value(EconomyShopUtils.get_shop(_city),
                EconomyShopConstants.FIELD_LAST_SOLD, 0)) == _sold_after,
            str(_sold_after))

    # 世界日追上来：这一天不再重复卖，账本清掉
    WSData.system_counter = 11.0
    var _settle_entries: Array = _passive_day(11)
    _check("开张：天亮日结不重复卖（一件也不补）", _settle_entries.is_empty(),
        str(_settle_entries))
    _check("开张：天亮日结后钱箱不变", EconomyShopUtils.get_cash(_city) >= _cash_after,
        str(EconomyShopUtils.get_cash(_city)))


# 28. 账本本身：建账规则 / 卖一件的四本账 / 亏本压着 / 亏本清掉 / 预算花完
func _test_ledger_basics() -> void:
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 20)
    _check("账本：没开店时没有账本", EconomyShopUtils.get_day_ledger(_city).is_empty(),
        str(EconomyShopUtils.get_day_ledger(_city)))
    _check("账本：没开店时卖一件返回 done",
        str(EconomyShopUtils.sell_next_piece(_city).get("reason", "")) == "done",
        str(EconomyShopUtils.sell_next_piece(_city)))
    _check("账本：没开店时建不了账本", EconomyShopUtils.build_day_ledger(_city).is_empty())
    _check("账本：没开店时清待演出账返回 0", EconomyShopUtils.clear_pending_show(_city) == 0,
        str(EconomyShopUtils.clear_pending_show(_city)))

    _keep_setup()
    EconomyShopUtils.set_allow_restock(_city, false)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)

    # 货架空：建不了账本
    var _stock_backup: Dictionary = (_shop[EconomyShopConstants.FIELD_STOCK] as Dictionary).duplicate(true)
    _shop[EconomyShopConstants.FIELD_STOCK] = {}
    _check("账本：货架空的店建不了账本", EconomyShopUtils.build_day_ledger(_city).is_empty(),
        str(EconomyShopUtils.build_day_ledger(_city)))
    _shop[EconomyShopConstants.FIELD_STOCK] = _stock_backup

    var _ledger: Dictionary = EconomyShopUtils.build_day_ledger(_city)
    _check("账本：建账本成功", not _ledger.is_empty(), str(_ledger))
    _check("账本：日子是已结日 + 1", int(_ledger.get("day", 0)) == 11, str(_ledger))
    _check("账本：记下了建账时的掌柜档位", int(_ledger.get("clerk_level", 0)) == 1, str(_ledger))
    _check("账本：预算 = 这座城的日预算",
        int(_ledger.get("budget", 0)) == EconomyShopUtils._get_daily_budget(_city), str(_ledger))
    _check("账本：一开始没卖（income / sold / loss 都是 0）",
        int(_ledger.get("income", -1)) == 0 and int(_ledger.get("sold", -1)) == 0
            and int(_ledger.get("loss", -1)) == 0, str(_ledger))
    _check("账本：pieces 里装的是能卖的货",
        EconomyShopUtils._get_ledger_pieces(_shop).size() > 0
            and str(EconomyShopUtils._get_ledger_pieces(_shop)[0]) == GOODS,
        str(EconomyShopUtils._get_ledger_pieces(_shop)))
    _check("账本：有账本时店内日 = 账本的日子", EconomyShopUtils.get_shop_day(_city) == 11,
        str(EconomyShopUtils.get_shop_day(_city)))

    # 卖一件：钱箱 + 卖价、货架 −1、城货架 +1、账本四本账一起动
    var _cash_before: int = EconomyShopUtils.get_cash(_city)
    var _stock_before: int = _shop_stock(_city, GOODS)
    var _shelf_before: int = _shelf_count(_city, GOODS)
    var _left_before: int = EconomyShopUtils._get_ledger_pieces(_shop).size()
    # 卖价要在卖之前取：卖一件该城货架就多一件，价会跟着降
    var _price_expect: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    var _result: Dictionary = EconomyShopUtils.sell_next_piece(_city)
    var _price: int = int(_result.get("unit_price", 0))
    _check("账本：卖一件成功", bool(_result.get("ok", false)), str(_result))
    _check("账本：卖价是正数", _price > 0, str(_price))
    _check("账本：卖价 = 卖那一刻的货铺卖价", _price == _price_expect,
        str(_price) + " 期望 " + str(_price_expect))
    _check("账本：钱箱进了卖价", EconomyShopUtils.get_cash(_city) == _cash_before + _price,
        str(EconomyShopUtils.get_cash(_city)) + " 期望 " + str(_cash_before + _price))
    _check("账本：货架少一件", _shop_stock(_city, GOODS) == _stock_before - 1,
        str(_shop_stock(_city, GOODS)))
    _check("账本：该城货架多一件", _shelf_count(_city, GOODS) == _shelf_before + 1,
        str(_shelf_count(_city, GOODS)))
    _check("账本：返回 left = 剩余件数", int(_result.get("left", -1)) == _left_before - 1,
        str(_result))
    _check("账本：账本 income / sold 累加",
        int(EconomyShopUtils.get_day_ledger(_city).get("income", -1)) == _price
            and int(EconomyShopUtils.get_day_ledger(_city).get("sold", -1)) == 1,
        str(EconomyShopUtils.get_day_ledger(_city)))
    _check("账本：当天统计跟着走（LAST_DAY / LAST_SOLD / LAST_INCOME）",
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_DAY, 0)) == 11
            and int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_SOLD, 0)) == 1
            and int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_INCOME, 0)) == _price,
        str(EconomyShopUtils.get_summary(_city)))
    _check("账本：卖货不动钱包", WSData.get_player_money() > 0)

    # 账本落存档：JSON 往返（整数会变成小数）以后日子和余下的件还在，不重排、不丢
    var _left_now: int = EconomyShopUtils._get_ledger_pieces(_shop).size()
    var _income_now: int = int(EconomyShopUtils.get_day_ledger(_city).get("income", 0))
    var _economy_json: Dictionary = JSON.parse_string(JSON.stringify(WSData.economy_data))
    WSData.economy_data = {}
    WSData.economy_data = _economy_json
    var _shop_loaded: Dictionary = EconomyShopUtils.get_shop(_city)
    _check("账本：JSON 往返以后账本还在", not EconomyShopUtils.get_day_ledger(_city).is_empty(),
        str(EconomyShopUtils.get_day_ledger(_city)))
    _check("账本：JSON 往返以后日子对",
        int(EconomyShopUtils.get_day_ledger(_city).get("day", 0)) == 11,
        str(EconomyShopUtils.get_day_ledger(_city)))
    _check("账本：JSON 往返以后余下的件数对",
        EconomyShopUtils._get_ledger_pieces(_shop_loaded).size() == _left_now,
        str(EconomyShopUtils._get_ledger_pieces(_shop_loaded).size()) + " 期望 " + str(_left_now))
    _check("账本：JSON 往返以后已卖的钱对",
        int(EconomyShopUtils.get_day_ledger(_city).get("income", 0)) == _income_now,
        str(EconomyShopUtils.get_day_ledger(_city).get("income", 0)))
    var _next_after_load: Dictionary = EconomyShopUtils.sell_next_piece(_city)
    _check("账本：JSON 往返以后接着卖得动", bool(_next_after_load.get("ok", false)),
        str(_next_after_load))

    # 亏本压着的货不排进账本；点了「亏本清掉」才排
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)
    var _sell_price: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    _put_stock(_city, GOODS, 1, 0, _sell_price + 6, 1)
    _check("账本：亏本压着的货不排进账本", EconomyShopUtils.build_day_ledger(_city).is_empty(),
        str(EconomyShopUtils.build_day_ledger(_city)))
    EconomyShopUtils.set_clear_order(_city, GOODS, true)
    var _clear_ledger: Dictionary = EconomyShopUtils.build_day_ledger(_city)
    _check("账本：点了亏本清掉才排进账本", not _clear_ledger.is_empty(), str(_clear_ledger))
    var _clear_result: Dictionary = EconomyShopUtils.sell_next_piece(_city)
    _check("账本：亏本清掉的货卖掉了", bool(_clear_result.get("ok", false)), str(_clear_result))
    _check("账本：亏的钱记 last_day_cost = 6",
        int(CommonUtils.get_value(EconomyShopUtils.get_shop(_city),
            EconomyShopConstants.FIELD_LAST_COST, 0)) == 6,
        str(EconomyShopUtils.get_summary(_city)))

    # 预算只够一件：卖完一件后剩下的件一件也放不下 → reason=budget，账本清空（今天卖完了）
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    EconomyShopUtils.set_allow_restock(_city, false)
    var _unit: int = EconomyShopUtils.get_shop_sell_price(_city, GOODS, 1)
    _put_stock(_city, GOODS, 3, 3 * maxi(_unit - 40, 1), 0, 0)
    var _city_data: Dictionary = WSLocationData.get_city_data(_city)
    var _population_backup: int = int(CommonUtils.get_value(_city_data, "population_total", 0))
    _city_data["population_total"] = _unit * 10
    _check("账本：预算被压到 1.5 件价", EconomyShopUtils._get_daily_budget(_city) < _unit * 2,
        str(EconomyShopUtils._get_daily_budget(_city)))
    EconomyShopUtils.build_day_ledger(_city)
    var _first_result: Dictionary = EconomyShopUtils.sell_next_piece(_city)
    _check("账本：预算够第一件", bool(_first_result.get("ok", false)), str(_first_result))
    var _second_result: Dictionary = EconomyShopUtils.sell_next_piece(_city)
    _check("账本：预算花完返回 reason=budget",
        str(_second_result.get("reason", "")) == "budget", str(_second_result))
    _check("账本：预算花完就是今天卖完了（账本清空）",
        EconomyShopUtils._get_ledger_pieces(EconomyShopUtils.get_shop(_city)).is_empty(),
        str(EconomyShopUtils.get_day_ledger(_city)))
    _check("账本：预算花完只卖了一件",
        int(CommonUtils.get_value(EconomyShopUtils.get_shop(_city),
            EconomyShopConstants.FIELD_LAST_SOLD, 0)) == 1,
        str(EconomyShopUtils.get_summary(_city)))
    _city_data["population_total"] = _population_backup


# 29. 老存档的待演出账：开面板时清空并返回清掉几条；日结不再写待演出账
func _test_clear_pending_show() -> void:
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _check("清账：新店没有待演出账", EconomyShopUtils.clear_pending_show(_city) == 0,
        str(EconomyShopUtils.clear_pending_show(_city)))

    _shop[EconomyShopConstants.FIELD_PENDING_SHOW] = [
        {"day": 9, "goods_uid": GOODS, "unit_price": 100},
        {"day": 10, "goods_uid": GOODS, "unit_price": 100},
        {"day": 10, "goods_uid": GOODS, "unit_price": 110},
    ]
    _check("清账：摘要里 pending_count 是 3",
        int(EconomyShopUtils.get_summary(_city).get("pending_count", -1)) == 3,
        str(EconomyShopUtils.get_summary(_city)))
    _check("清账：老存档清了 3 条", EconomyShopUtils.clear_pending_show(_city) == 3,
        str(EconomyShopUtils.clear_pending_show(_city)))
    _check("清账：清完是空的", EconomyShopUtils._get_pending_show_list(_shop).is_empty(),
        str(EconomyShopUtils._get_pending_show_list(_shop)))
    _check("清账：再清一次返回 0", EconomyShopUtils.clear_pending_show(_city) == 0)
    _check("清账：清账不动钱箱", EconomyShopUtils.get_cash(_city) > 0,
        str(EconomyShopUtils.get_cash(_city)))

    # 日结不再写待演出账（开张不再回放，待演出账只留清老存档用）
    EconomyShopUtils.set_allow_restock(_city, false)
    _set_goods(GOODS, 10)
    EconomyShopUtils.add_goods(_city, GOODS, 5)
    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()
    _check("清账：日结卖了货",
        int(EconomyShopUtils.get_summary(_city).get("last_day_sold", 0)) > 0,
        str(EconomyShopUtils.get_summary(_city)))
    _check("清账：日结不再写待演出账",
        EconomyShopUtils._get_pending_show_list(_shop).is_empty(),
        str(EconomyShopUtils._get_pending_show_list(_shop)))


# 28. 老存档（没有 settled_day）读出来等于世界日
func _test_keep_old_save() -> void:
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _shop.erase(EconomyShopConstants.FIELD_SETTLED_DAY)
    _shop.erase(EconomyShopConstants.FIELD_LAST_KEEP_DAY)

    WSData.system_counter = 37.0
    _check("守店：老存档没有 settled_day 时店内日 = 世界日",
        EconomyShopUtils.get_shop_day(_city) == 37, str(EconomyShopUtils.get_shop_day(_city)))
    _check("守店：老存档 day_ahead 是 0", EconomyShopUtils.get_day_ahead(_city) == 0,
        str(EconomyShopUtils.get_day_ahead(_city)))
    var _summary: Dictionary = EconomyShopUtils.get_summary(_city)
    _check("守店：老存档摘要 settled_day 读成 0", int(_summary.get("settled_day", -1)) == 0, str(_summary))
    _check("守店：老存档摘要 day_ahead 读成 0", int(_summary.get("day_ahead", -1)) == 0, str(_summary))
    _check("守店：老存档摘要不崩", _summary.has("market_today") and _summary.has("crowd"), str(_summary))

    # 老存档照常日结：结在世界日，不提前
    EconomyShopUtils.on_day_pass()
    _check("守店：老存档日结后 settled_day = 世界日 37",
        int(_shop.get(EconomyShopConstants.FIELD_SETTLED_DAY, 0)) == 37,
        str(_shop.get(EconomyShopConstants.FIELD_SETTLED_DAY, 0)))


# 老存档：缺第十四轮的新字段时走默认，不崩
func _test_old_save_new_fields() -> void :
    _reset_state(100000, 10.0)
    _reset_shelf(_city, GOODS, 0)
    _open_shop_with_clerk(_city, 1)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_city)
    _shop.erase(EconomyShopConstants.FIELD_POOL)
    _shop.erase(EconomyShopConstants.FIELD_POOL_TOTAL)
    _shop.erase(EconomyShopConstants.FIELD_POOL_USED)
    _shop.erase(EconomyShopConstants.FIELD_OPENED_ONCE)
    _shop.erase(EconomyShopConstants.FIELD_PENDING_SHOW)
    _shop.erase(EconomyShopConstants.FIELD_LAST_CARAVAN_DAY)
    _shop.erase(EconomyShopConstants.FIELD_DAY_LEDGER)

    _check("老存档：封顶额度读成 0", _pool_of(_city) == 0,
        str(_pool_of(_city)))
    _check("老存档：累计读成 0", EconomyShopUtils._get_pool_total(_shop) == 0,
        str(EconomyShopUtils._get_pool_total(_shop)))
    _check("老存档：已用读成 0", EconomyShopUtils._get_pool_used(_shop) == 0,
        str(EconomyShopUtils._get_pool_used(_shop)))
    _check("老存档：目标不崩",
        StringUtils.is_not_empty(str(EconomyShopUtils.get_goal(_city).get("name", ""))),
        str(EconomyShopUtils.get_goal(_city)))
    _check("老存档：追踪行不崩", EconomyShopUtils.get_track_lines().is_empty(),
        str(EconomyShopUtils.get_track_lines()))
    _check("老存档：客流不崩", EconomyShopUtils.get_traffic_view(_city).has("sold"),
        str(EconomyShopUtils.get_traffic_view(_city)))
    _check("老存档：摘要不崩", EconomyShopUtils.get_summary(_city).has("pool"),
        str(EconomyShopUtils.get_summary(_city)))
    # 第十五轮：缺 day_ledger 的老存档按「没有账本」读，不崩
    _check("老存档：没有账本时读成空字典", EconomyShopUtils.get_day_ledger(_city).is_empty(),
        str(EconomyShopUtils.get_day_ledger(_city)))
    _check("老存档：没有账本时卖一件返回 done",
        str(EconomyShopUtils.sell_next_piece(_city).get("reason", "")) == "done",
        str(EconomyShopUtils.sell_next_piece(_city)))
    _check("老存档：没有账本时 settled_left 是 0",
        int(EconomyShopUtils.get_summary(_city).get("settled_left", -1)) == 0,
        str(EconomyShopUtils.get_summary(_city)))
    _check("老存档：没有账本时店内日 = 世界日",
        EconomyShopUtils.get_shop_day(_city) == int(WSData.system_counter),
        str(EconomyShopUtils.get_shop_day(_city)))

    WSData.system_counter = 11.0
    EconomyShopUtils.on_day_pass()
    _check("老存档：日结不崩", true)
    _check("老存档：日结后封顶额度不为负", _pool_of(_city) >= 0, str(_pool_of(_city)))
