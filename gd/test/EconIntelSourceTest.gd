# 经营支柱 3a-1b: 三个情报来源的实测（老板娘 / 商队 / 村民）
#
# 驱动真实逻辑：真实的 WSData、真实的据点数据（WSLocationData.init_data() + 真实的货架刷新）、
# 真实的 EconomyPriceUtils 挑城、真实的 EconomyIntelUtils 情报册、真实的村庄节点。
# 核对：
#   - 老板娘：进货城记 KIND_BUY（fee 100）、销路城记 KIND_SELL（fee 150），钱引擎已扣、这里只记账，
#     城变已知，回话里有城名 / 货名 / 价
#   - 背包没货、或者没有更便宜 / 更贵的城：两条选项都问不了
#     （进货那条的显示条件是挂在 content 分支上的，true = 挡住；销路那条是挂在选项上的，true = 显示）
#   - 商队：来源城的行情免费（fee 0），比例 >= 1 记 KIND_SELL，否则记 KIND_BUY，城变已知
#   - 村民：贵 / 平 / 贱三种方向都对，price 是 -1，fee 是 0，不把城标成已知
#   - 同城同货同 kind 再问一次：条目还是一条（被覆盖）
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-r2-b3a1b \
#     res://tscn/test/EconIntelSourceTest.tscn
extends Node

const TEST_GOODS: String = "commodity_0001"
const VILLAGE_CODE: String = "MWVillage0001"
const DAY: float = 40.0

var _pass: int = 0
var _fail: int = 0
var _village: MWLocationVillage = null
var _villager_texts: Array = []


func _ready() -> void :
    _setup()
    _test_tavern_buy()
    _test_tavern_sell()
    _test_tavern_hidden()
    _test_convoy()
    _test_villager()
    _test_overwrite()
    _test_asked_today()
    _test_direct_wrong_rate()
    _test_paid_convoy()
    _test_paid_villager()
    _test_paid_no_money()
    _test_day_rollover()
    _test_old_save()
    _test_dialogue_wiring()
    _test_selected_goods()
    _test_beans_only()
    GlobalLocationData.set_location_node(VILLAGE_CODE, null)
    if is_instance_valid(_village):
        _village.free()
    print("ECON_INTEL_SOURCE_TEST pass=", _pass, " fail=", _fail)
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
    _reset_state(10000, DAY)
    # 让每个据点的货架按真实规则刷新出来（进据点时就是这么刷的）
    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])
    _check("据点数据是真实的", WSLocationData.city_data.size() > 10, "实际 " + str(WSLocationData.city_data.size()))
    _check("测试商品是商品不是装备", GoodsUtils.is_commodity(TEST_GOODS))
    _check("测试商品有底价", EconomyPriceUtils.get_goods_base_price(TEST_GOODS) > 0, "实际 " + str(EconomyPriceUtils.get_goods_base_price(TEST_GOODS)))



# ------------------------------------------------------------------ 工具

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
    GlobalTempData.b_team_dialogue_info = {}
    GlobalMessageInterface.message_list.clear()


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


# 配置表里所有商品（不含装备）
func _commodity_uid_list() -> Array:
    var _result: Array = []
    for _uid: String in GlobalBsPart.bs_part_dic.keys():
        if GoodsUtils.is_commodity(_uid):
            _result.append(_uid)
    _result.sort()
    return _result


# 找一个「当前城」，使这种货在别的据点买得更便宜（_is_buy）或卖得更贵
func _find_city_with_list(_uid: String, _is_buy: bool) -> String:
    for _code: String in WSLocationData.city_data.keys():
        if not EconomyPriceUtils.has_grocery(_code):
            continue
        if not _get_best_location_list(_code, _uid, _is_buy).is_empty():
            return _code
    return ""


# 找一个「当前城」，使这种货在别的据点没有更便宜（_is_buy）或没有更贵的
func _find_city_without_list(_uid: String, _is_buy: bool) -> String:
    for _code: String in WSLocationData.city_data.keys():
        if not EconomyPriceUtils.has_grocery(_code):
            continue
        if _get_best_location_list(_code, _uid, _is_buy).is_empty():
            return _code
    return ""


func _get_best_location_list(_code: String, _uid: String, _is_buy: bool) -> Array:
    if _is_buy:
        return EconomyPriceUtils.get_best_buy_location_list(_code, _uid, 1)
    return EconomyPriceUtils.get_best_sell_location_list(_code, _uid, 1)


# R3 修复后，销路候选必须是「城市 + 货架上有这货」，不是每种货都能问出销路。
# 找一组能问销路的「当前城 + 货」。
func _find_sell_case() -> Dictionary:
    for _uid: String in _commodity_uid_list():
        if not GoodsUtils.is_commodity(_uid):
            continue
        if EconomyPriceUtils.get_goods_base_price(_uid) <= 0:
            continue
        for _code: String in WSLocationData.city_data.keys():
            if not EconomyPriceUtils.has_grocery(_code):
                continue
            if EconomyPriceUtils.get_best_sell_location_list(_code, _uid, 1).is_empty():
                continue
            return {"code": _code, "uid": _uid}
    return {}


# 找一组「进货、销路都能问」的「当前城 + 货」（验两种 kind 并存、每天只问一次用）
func _find_both_case() -> Dictionary:
    for _uid: String in _commodity_uid_list():
        if not GoodsUtils.is_commodity(_uid):
            continue
        if EconomyPriceUtils.get_goods_base_price(_uid) <= 0:
            continue
        for _code: String in WSLocationData.city_data.keys():
            if not EconomyPriceUtils.has_grocery(_code):
                continue
            if EconomyPriceUtils.get_best_buy_location_list(_code, _uid, 1).is_empty():
                continue
            if EconomyPriceUtils.get_best_sell_location_list(_code, _uid, 1).is_empty():
                continue
            return {"code": _code, "uid": _uid}
    return {}

# 找一个城的比例落在区间里（_is_high 为真找 >= 1.0 的，否则找 < 1.0 的）
# R3 修复后：商队只在「来源城货架上真有」且比例明显偏离 1.0 的货上说行情，
# 所以这里也得按同一套条件挑来源城，否则测的就不是真实路径了。
func _find_city_by_ratio(_uid: String, _is_high: bool) -> String:
    for _code: String in WSLocationData.city_data.keys():
        if not EconomyPriceUtils.has_grocery(_code):
            continue
        if not LocationUtils.has_real_grocery_price(_code, _uid):
            continue
        var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_code, _uid)
        if absf(_ratio - 1.0) < EconomyConfig.PRICE_INFO_MIN_DIFF_RATIO:
            continue
        if _is_high and _ratio > 1.0:
            return _code
        if not _is_high and _ratio < 1.0:
            return _code
    return ""


func _other_spend() -> int:
    return int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_SPEND, 0))


func _intel_count() -> int:
    return EconomyIntelUtils.get_intel_list().size()


func _first_intel() -> Dictionary:
    var _list: Array = EconomyIntelUtils.get_intel_list()
    if _list.is_empty() or not (_list[0] is Dictionary):
        return {}
    return _list[0]


# ------------------------------------------------------------------ 1. 老板娘：进货城

func _test_tavern_buy() -> void :
    _reset_state(10000, DAY)
    _put_goods_in_bag(TEST_GOODS, 5)
    var _current: String = _find_city_with_list(TEST_GOODS, true)
    _check("找到「别的城买得更便宜」的当前城", _current != "", TEST_GOODS)
    if _current == "":
        return

    GlobalTempData.set_current_location_code(_current)
    _check("能问：挡住选项的那个条件是 false", not DialogueCustomUtils.tavern_check_price_tip_in_cooldown())

    var _expected: Array = EconomyPriceUtils.get_best_buy_location_list(_current, TEST_GOODS, 1)
    var _expect: Dictionary = _expected[0]
    var _money_before: int = WSData.get_player_money()
    var _spend_before: int = _other_spend()

    DialogueCustomUtils.tavern_generate_price_tip()

    _check("记了一条情报", _intel_count() == 1, "实际 " + str(_intel_count()))
    var _entry: Dictionary = _first_intel()
    _check("kind 是 KIND_BUY", str(_entry.get("kind", "")) == EconomyIntelUtils.KIND_BUY, str(_entry.get("kind", "")))
    _check(
        "记的是最便宜的那座城",
        str(_entry.get("location_code", "")) == str(_expect.get("location_code", "")),
        "实际 " + str(_entry.get("location_code", "")) + " 应为 " + str(_expect.get("location_code", ""))
    )
    _check("记的是背包里那种货", str(_entry.get("commodity_uid", "")) == TEST_GOODS, str(_entry.get("commodity_uid", "")))
    _check(
        "记的是买入价",
        int(_entry.get("price", 0)) == int(_expect.get("buy_price", 0)),
        "实际 " + str(_entry.get("price", 0)) + " 应为 " + str(_expect.get("buy_price", 0))
    )
    _check("fee 是 100", int(_entry.get("fee", 0)) == EconomyIntelConstants.TAVERN_BUY_FEE, "实际 " + str(_entry.get("fee", 0)))
    _check("来源是老板娘", str(_entry.get("source", "")) == EconomyIntelUtils.SOURCE_TAVERN)
    _check("hint 是空串", str(_entry.get("hint", "")) == "")
    _check("记的是今天", int(_entry.get("day", 0)) == int(DAY), "实际 " + str(_entry.get("day", 0)))
    _check("账本「其他支出」多了 100", _other_spend() == _spend_before + EconomyIntelConstants.TAVERN_BUY_FEE, "实际 " + str(_other_spend()))
    _check("函数自己不扣钱（钱由对话引擎扣）", WSData.get_player_money() == _money_before, "实际 " + str(WSData.get_player_money()))
    _check("那座城变成已知", EconomyIntelUtils.is_market_known(str(_expect.get("location_code", ""))))

    var _text: String = DialogueCustomUtils.tavern_get_price_tip_text()
    print("  [老板娘·进货] ", _text)
    _check("回话里有城名", _text.contains(str(_expect.get("name", ""))), _text)
    _check("回话里有货名", _text.contains(EconomyPriceUtils.get_goods_name(TEST_GOODS)), _text)
    _check("回话里有价", _text.contains(str(int(_expect.get("buy_price", 0)))), _text)
    _check("回话说比这儿便宜", _text.contains("便宜"), _text)


# ------------------------------------------------------------------ 2. 老板娘：销路城

func _test_tavern_sell() -> void :
    _reset_state(10000, DAY)
    # R3 修复后销路只推「城市 + 货架上有这货」，得专门找一组真能问出货的城 + 货
    var _case: Dictionary = _find_sell_case()
    var _uid: String = str(_case.get("uid", ""))
    var _current: String = str(_case.get("code", ""))
    _check("找到「别的城卖得更贵」的当前城", _current != "" and _uid != "", str(_case))
    if _current == "" or _uid == "":
        return
    _put_goods_in_bag(_uid, 5)

    GlobalTempData.set_current_location_code(_current)
    _check("显示条件：有货、有更贵的城", DialogueCustomUtils.tavern_check_can_deep_inquire())

    var _expected: Array = EconomyPriceUtils.get_best_sell_location_list(_current, _uid, 1)
    var _expect: Dictionary = _expected[0]
    var _money_before: int = WSData.get_player_money()
    var _spend_before: int = _other_spend()

    DialogueCustomUtils.tavern_generate_deep_price_tip()

    _check("记了一条情报", _intel_count() == 1, "实际 " + str(_intel_count()))
    var _entry: Dictionary = _first_intel()
    _check("kind 是 KIND_SELL", str(_entry.get("kind", "")) == EconomyIntelUtils.KIND_SELL, str(_entry.get("kind", "")))
    _check(
        "记的是卖得最贵的那座城",
        str(_entry.get("location_code", "")) == str(_expect.get("location_code", "")),
        "实际 " + str(_entry.get("location_code", "")) + " 应为 " + str(_expect.get("location_code", ""))
    )
    _check(
        "记的是收购价",
        int(_entry.get("price", 0)) == int(_expect.get("sell_price", 0)),
        "实际 " + str(_entry.get("price", 0)) + " 应为 " + str(_expect.get("sell_price", 0))
    )
    _check("fee 是 150", int(_entry.get("fee", 0)) == EconomyIntelConstants.TAVERN_SELL_FEE, "实际 " + str(_entry.get("fee", 0)))
    _check("账本「其他支出」多了 150", _other_spend() == _spend_before + EconomyIntelConstants.TAVERN_SELL_FEE, "实际 " + str(_other_spend()))
    _check("函数自己不扣钱", WSData.get_player_money() == _money_before, "实际 " + str(WSData.get_player_money()))
    _check("那座城变成已知", EconomyIntelUtils.is_market_known(str(_expect.get("location_code", ""))))

    var _text: String = DialogueCustomUtils.tavern_get_deep_price_tip_text()
    print("  [老板娘·销路] ", _text)
    _check("回话里有城名", _text.contains(str(_expect.get("name", ""))), _text)
    _check("回话里有货名", _text.contains(EconomyPriceUtils.get_goods_name(_uid)), _text)
    _check("回话里有价", _text.contains(str(int(_expect.get("sell_price", 0)))), _text)
    _check("回话说比这儿高", _text.contains("比这儿高"), _text)


# ------------------------------------------------------------------ 3. 老板娘：不该出现的时候

func _test_tavern_hidden() -> void :
    # 背包里没商品：两条都不显示
    _reset_state(10000, DAY)
    var _any_city: String = _find_city_with_list(TEST_GOODS, true)
    GlobalTempData.set_current_location_code(_any_city)
    _check("背包没货：进货被挡住", DialogueCustomUtils.tavern_check_price_tip_in_cooldown())
    _check("背包没货：销路不显示", not DialogueCustomUtils.tavern_check_can_deep_inquire())

    DialogueCustomUtils.tavern_generate_price_tip()
    DialogueCustomUtils.tavern_generate_deep_price_tip()
    _check("没货时问不出情报", _intel_count() == 0, "实际 " + str(_intel_count()))
    _check("没货时不记账", _other_spend() == 0, "实际 " + str(_other_spend()))
    _check("没货时进货回话是兜底话", DialogueCustomUtils.tavern_get_price_tip_text() == EconomyIntelConstants.MSG_TAVERN_NO_TIP)
    _check("没货时销路回话是兜底话", DialogueCustomUtils.tavern_get_deep_price_tip_text() == EconomyIntelConstants.MSG_TAVERN_NO_TIP)

    # 只有装备（不是商品）：也不算有货
    _reset_state(10000, DAY)
    _put_goods_in_bag("weapon_sword_0001", 3)
    GlobalTempData.set_current_location_code(_any_city)
    _check("背包里只有装备时不算有货（进货被挡住）", DialogueCustomUtils.tavern_check_price_tip_in_cooldown())

    # 有货，但这座城已经是买得最便宜 / 卖得最贵的：对应那条不显示
    _reset_state(10000, DAY)
    _put_goods_in_bag(TEST_GOODS, 5)
    var _cheapest: String = _find_city_without_list(TEST_GOODS, true)
    _check("找到「没有更便宜城」的当前城", _cheapest != "", TEST_GOODS)
    if _cheapest != "":
        GlobalTempData.set_current_location_code(_cheapest)
        _check("在买得最便宜的城：进货被挡住", DialogueCustomUtils.tavern_check_price_tip_in_cooldown())

    var _dearest: String = _find_city_without_list(TEST_GOODS, false)
    _check("找到「没有更贵城」的当前城", _dearest != "", TEST_GOODS)
    if _dearest != "":
        GlobalTempData.set_current_location_code(_dearest)
        _check("在卖得最贵的城：销路不显示", not DialogueCustomUtils.tavern_check_can_deep_inquire())


# ------------------------------------------------------------------ 4. 商队

func _test_convoy() -> void :
    # 4.1 第四轮：商队当天锁定一条说法（物品随机抽，直接打听 40% 编，付费必真）
    _reset_state(10000, DAY)
    var _origin: String = _find_convoy_origin()
    _check("找到来源城（有杂货铺、货架上有货的城）", _origin != "", _origin)
    if _origin == "":
        return
    _fill_bag_with_shelf(_origin)
    _set_team("test_convoy_team", _origin)
    _check("商队显示条件：来源城有杂货铺、有货、有队伍 uid", DialogueCustomUtils.can_ask_convoy_market())

    var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
        EconomyIntelConstants.ASK_KIND_CONVOY
    )
    _check("商队当天状态建出来了", not _state.is_empty(), str(_state))
    if _state.is_empty():
        return
    var _goods_uid: String = str(_state.get("goods_uid", ""))
    _check("抽的货在来源城货架上真有",
        LocationUtils.has_goods_on_grocery_shelf(_origin, _goods_uid), _goods_uid)
    _check("抽的货在玩家背包里",
        DialogueCustomUtils._econ_intel_bag_commodity_uid_list().has(_goods_uid), _goods_uid)
    _check("状态记了今天", int(_state.get("day", -1)) == int(DAY), str(_state.get("day", -1)))
    _check("状态记了来源城", str(_state.get("location_code", "")) == _origin, str(_state.get("location_code", "")))
    _check("状态里有真假两套说法",
        _state.has("real_price") and _state.has("fake_price") \
        and _state.has("is_wrong") and _state.has("paid"))

    # 4.2 直接打听：同一天两次一字不差，回话带城名 / 货名 / 价
    var _text_a: String = DialogueCustomUtils.convoy_market_direct_text()
    var _text_b: String = DialogueCustomUtils.convoy_market_direct_text()
    _check("商队同一天问两次说法不变", _text_a == _text_b, _text_a + " / " + _text_b)
    _check("商队回话不是兜底话", _text_a != EconomyIntelConstants.MSG_CONVOY_NO_TIP, _text_a)
    _check("商队回话里有城名",
        _text_a.contains(LocationUtils.get_location_name_by_location_code(_origin)), _text_a)
    _check("商队回话里有货名",
        _text_a.contains(EconomyPriceUtils.get_goods_name(_goods_uid)), _text_a)

    # 4.3 真说法就是来源城那个价；假说法在假方向那个价上下三成内
    var _real_is_sell: bool = bool(_state.get("real_is_sell", false))
    var _fake_is_sell: bool = bool(_state.get("fake_is_sell", false))
    var _real_price: int = int(_state.get("real_price", 0))
    var _fake_price: int = int(_state.get("fake_price", 0))
    var _expect_real: int = DialogueCustomUtils._econ_intel_convoy_unit_price(
        _origin, _goods_uid, _real_is_sell
    )
    _check("真价就是来源城那个价", _real_price == _expect_real,
        str(_real_price) + " 应为 " + str(_expect_real))
    var _fake_base: int = DialogueCustomUtils._econ_intel_convoy_unit_price(
        _origin, _goods_uid, _fake_is_sell
    )
    _check("假价在假方向那个价的七成到一成三之间",
        _fake_price >= int(floor(float(_fake_base) * EconomyIntelConstants.FAKE_PRICE_MIN_RATIO)) - 1 \
        and _fake_price <= int(ceil(float(_fake_base) * EconomyIntelConstants.FAKE_PRICE_MAX_RATIO)) + 1,
        str(_fake_price) + " 基准 " + str(_fake_base))

    # 4.4 问到的每一句都照原样记进情报册（编的也记），不然翻情报册就能看出真假
    _check("直接打听：记了一条情报", _intel_count() == 1, "实际 " + str(_intel_count()))
    var _entry: Dictionary = _first_intel()
    _check("记的是来源城",
        str(_entry.get("location_code", "")) == _origin, str(_entry.get("location_code", "")))
    _check("记的是抽到的那种货",
        str(_entry.get("commodity_uid", "")) == _goods_uid, str(_entry.get("commodity_uid", "")))
    _check("来源是商队", str(_entry.get("source", "")) == EconomyIntelUtils.SOURCE_CONVOY)
    _check("免费问的记 fee 0", int(_entry.get("fee", 0)) == 0, "实际 " + str(_entry.get("fee", 0)))
    var _spoken_price: int = _real_price
    if bool(_state.get("is_wrong", false)):
        _spoken_price = _fake_price
    _check("记的价就是刚才说出口的那个价",
        int(_entry.get("price", 0)) == _spoken_price,
        str(_entry.get("price", 0)) + " 说出口 " + str(_spoken_price))
    _check("问商队不把城标成已知", not EconomyIntelUtils.is_market_known(_origin))
    _check("商队情报不记账", _other_spend() == 0, "实际 " + str(_other_spend()))

    # 4.5 不该出现的时候
    _reset_state(10000, DAY)
    _put_goods_in_bag(TEST_GOODS, 3)
    _check("没有队伍 uid：商队不显示", not DialogueCustomUtils.can_ask_convoy_market())
    _set_team("test_convoy_team", "")
    _check("没有来源城：商队不显示", not DialogueCustomUtils.can_ask_convoy_market())
    _set_team("test_convoy_team", _origin)
    _put_goods_in_bag(TEST_GOODS, 0)
    _check("背包没货也可以问商队货架上的商品", DialogueCustomUtils.can_ask_convoy_market())
    _check("背包没货：商队回话是兜底话",
        DialogueCustomUtils.convoy_market_direct_text() == EconomyIntelConstants.MSG_CONVOY_NO_TIP)


# ------------------------------------------------------------------ 5. 村民

func _test_villager() -> void :
    # 5.1 第四轮：村民当天锁定一条说法，只说方向，付费后一定正确
    _reset_state(10000, DAY)
    var _owner: String = _find_convoy_origin()
    _check("找到村民所属城（有杂货铺、货架上有货的城）", _owner != "", _owner)
    if _owner == "":
        return
    if not is_instance_valid(_village):
        _village = MWLocationVillage.new()
    _village.master_location_name = _owner
    GlobalLocationData.set_location_node(VILLAGE_CODE, _village)
    _fill_bag_with_shelf(VILLAGE_CODE)
    _fill_bag_with_shelf(_owner)
    _set_team("test_villager_team", VILLAGE_CODE)
    _check("村民显示条件：有队伍 uid、有所属城、有货", DialogueCustomUtils.can_ask_villager_market())

    var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
        EconomyIntelConstants.ASK_KIND_VILLAGER
    )
    _check("村民当天状态建出来了", not _state.is_empty(), str(_state))
    if _state.is_empty():
        return
    var _goods_uid: String = str(_state.get("goods_uid", ""))
    var _is_local: bool = bool(_state.get("is_local", false))
    var _real_ratio: float = float(_state.get("real_ratio", 0.0))
    var _fake_ratio: float = float(_state.get("fake_ratio", 0.0))
    var _real_hint: String = str(_state.get("real_hint", ""))
    var _fake_hint: String = str(_state.get("fake_hint", ""))
    var _hint_list: Array = [
        EconomyIntelConstants.HINT_HIGH, EconomyIntelConstants.HINT_FLAT, EconomyIntelConstants.HINT_LOW
    ]
    _check("抽的货在玩家背包里",
        DialogueCustomUtils._econ_intel_bag_commodity_uid_list().has(_goods_uid), _goods_uid)
    _check("真实说法是贵 / 平 / 贱之一", _hint_list.has(_real_hint), _real_hint)
    _check("假说法是贵 / 平 / 贱之一", _hint_list.has(_fake_hint), _fake_hint)
    _check("真实说法按真实比例判得对",
        _real_hint == DialogueCustomUtils._econ_intel_ask_dir_hint(_is_local, _real_ratio),
        _real_hint + " 比例 " + str(_real_ratio))
    _check("假说法按浮动比例判得对",
        _fake_hint == DialogueCustomUtils._econ_intel_ask_dir_hint(_is_local, _fake_ratio),
        _fake_hint + " 比例 " + str(_fake_ratio))
    _check("假说法和真实说法不是同一个字", _fake_hint != _real_hint, _fake_hint + " / " + _real_hint)

    # 5.2 直接打听：同一天两次一字不差；只说方向，不带数字
    var _text_a: String = DialogueCustomUtils.villager_market_direct_text()
    var _text_b: String = DialogueCustomUtils.villager_market_direct_text()
    _check("村民同一天问两次说法不变", _text_a == _text_b, _text_a + " / " + _text_b)
    _check("村民回话不是兜底话", _text_a != EconomyIntelConstants.MSG_VILLAGER_NO_TIP, _text_a)
    _check("村民回话里有村名",
        _text_a.contains(LocationUtils.get_location_name_by_location_code(VILLAGE_CODE)), _text_a)
    _check("村民回话里有货名",
        _text_a.contains(EconomyPriceUtils.get_goods_name(_goods_uid)), _text_a)
    var _used_hint: String = _fake_hint
    if bool(_state.get("paid", false)) or not bool(_state.get("is_wrong", false)):
        _used_hint = _real_hint
    _check("村民回话里说的是该说的那个方向", _text_a.contains(_used_hint), _text_a)

    # 5.3 说的每个方向都记进情报册（编的也记），不把城标成已知
    _check("直接打听：记了一条方向情报", _intel_count() == 1, "实际 " + str(_intel_count()))
    var _entry: Dictionary = _first_intel()
    _check("kind 是 KIND_DIR",
        str(_entry.get("kind", "")) == EconomyIntelUtils.KIND_DIR, str(_entry.get("kind", "")))
    _check("hint 就是刚才说出口的那个方向", str(_entry.get("hint", "")) == _used_hint, str(_entry.get("hint", "")))
    _check("price 是 -1", int(_entry.get("price", 0)) == -1, str(_entry.get("price", 0)))
    _check("来源是村民", str(_entry.get("source", "")) == EconomyIntelUtils.SOURCE_VILLAGER)

    # 5.4 村民的话里不出现城堡
    var _castle_hit: int = 0
    for _code: String in WSLocationData.city_data.keys():
        if str(WSLocationData.get_city_data(_code).get("type", "")) != LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            continue
        var _castle_name: String = LocationUtils.get_location_name_by_location_code(_code)
        if StringUtils.is_empty(_castle_name) or _castle_name == WSLocationData.UNKNOWN_LOCATION_NAME:
            continue
        if _text_a.contains(_castle_name):
            _castle_hit += 1
    _check("村民的话里不出现城堡", _castle_hit == 0, "命中 " + str(_castle_hit))

    # 5.5 不该出现的时候：没有村庄节点 / 背包没货 / 没有队伍 uid
    _reset_state(10000, DAY)
    _put_goods_in_bag(TEST_GOODS, 3)
    GlobalLocationData.set_location_node(VILLAGE_CODE, null)
    _set_team("test_villager_team", VILLAGE_CODE)
    _check("没有村庄节点：村民不显示", not DialogueCustomUtils.can_ask_villager_market())
    _check("没有村庄节点：回话是兜底话",
        DialogueCustomUtils.villager_market_direct_text() == EconomyIntelConstants.MSG_VILLAGER_NO_TIP)

    GlobalLocationData.set_location_node(VILLAGE_CODE, _village)
    _put_goods_in_bag(TEST_GOODS, 0)
    _check("背包没货也可以问村民货架上的商品", DialogueCustomUtils.can_ask_villager_market())
    _put_goods_in_bag(TEST_GOODS, 3)
    _set_team("", VILLAGE_CODE)
    _check("没有队伍 uid：村民不显示", not DialogueCustomUtils.can_ask_villager_market())


# ------------------------------------------------------------------ 6. 同城同货同 kind 再问一次

func _test_overwrite() -> void :
    _reset_state(10000, DAY)
    # R3 修复后销路只推「城市 + 货架上有这货」，要验两种 kind 并存，
    # 得找一组进货、销路都能问的城 + 货
    var _case: Dictionary = _find_both_case()
    var _uid: String = str(_case.get("uid", ""))
    var _current: String = str(_case.get("code", ""))
    if _current == "" or _uid == "":
        _check("覆盖测试需要一座有更便宜城的城", false, str(_case))
        return
    _put_goods_in_bag(_uid, 5)

    GlobalTempData.set_current_location_code(_current)
    DialogueCustomUtils.tavern_generate_price_tip()
    _check("第一次问：一条", _intel_count() == 1, "实际 " + str(_intel_count()))
    var _first_price: int = int(_first_intel().get("price", 0))
    var _first_day: int = int(_first_intel().get("day", 0))

    # 第二天再问一次同一座城同一种货
    WSData.system_counter = DAY + 1.0
    DialogueCustomUtils.tavern_generate_price_tip()
    _check("再问一次：条目还是一条（被覆盖）", _intel_count() == 1, "实际 " + str(_intel_count()))
    _check("覆盖后是新的一天", int(_first_intel().get("day", 0)) == int(DAY) + 1, "实际 " + str(_first_intel().get("day", 0)))
    _check("价还是那个价", int(_first_intel().get("price", 0)) == _first_price)
    _check("第一次记的是昨天", _first_day == int(DAY))
    _check("两次都记账：其他支出 200", _other_spend() == EconomyIntelConstants.TAVERN_BUY_FEE * 2, "实际 " + str(_other_spend()))

    # 花钱买来的情报，在退钱期里不会被免费的商队情报顶掉（顶掉了到了城就退不了钱）
    _reset_state(10000, DAY)
    _put_goods_in_bag(_uid, 5)
    GlobalTempData.set_current_location_code(_current)
    DialogueCustomUtils.tavern_generate_price_tip()
    var _paid: Dictionary = _first_intel()
    var _free: Dictionary = {
        "kind": EconomyIntelUtils.KIND_BUY,
        "location_code": str(_paid.get("location_code", "")),
        "commodity_uid": _uid,
        "price": int(_paid.get("price", 0)) + 1,
        "hint": "",
        "day": int(WSData.system_counter),
        "source": EconomyIntelUtils.SOURCE_CONVOY,
        "fee": 0,
    }
    EconomyIntelUtils.add_intel(_free)
    _check("退钱期里：免费情报顶不掉花钱买来的那条",
        _intel_count() == 1 and str(_first_intel().get("source", "")) == EconomyIntelUtils.SOURCE_TAVERN,
        "实际 " + str(_first_intel()))
    WSData.system_counter = DAY + 11.0
    _free["day"] = int(WSData.system_counter)
    EconomyIntelUtils.add_intel(_free)
    _check("过了退钱期：免费情报照常覆盖",
        _intel_count() == 1 and str(_first_intel().get("source", "")) == EconomyIntelUtils.SOURCE_CONVOY,
        "实际 " + str(_first_intel()))

    # 同城同货但 kind 不同：两条并存
    DialogueCustomUtils.tavern_generate_deep_price_tip()
    var _sell_entry: Dictionary = {}
    for _item in EconomyIntelUtils.get_intel_list():
        if _item is Dictionary and str(_item.get("kind", "")) == EconomyIntelUtils.KIND_SELL:
            _sell_entry = _item
    if _sell_entry.is_empty():
        _check("这座城也有更贵的城（用来验 kind 不同并存）", false, _current)
    else:
        _check("同城同货不同 kind：两条并存", _intel_count() == 2, "实际 " + str(_intel_count()))




# 某个据点货架上真有的商品（用于验「说本村 / 说来源城」那几条分支）
func _shelf_uid_list(_location_code: String) -> Array:
    var _result: Array = []
    var _shelf = WSLocationData.get_city_data(_location_code).get("goods_grocery", [])
    if not (_shelf is Array):
        return _result
    for _goods_json in _shelf:
        if not (_goods_json is Dictionary):
            continue
        var _item = _goods_json.get("item", {})
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        if StringUtils.is_empty(_uid) or _result.has(_uid):
            continue
        if not GoodsUtils.is_commodity(_uid) or EconomyPriceUtils.get_goods_base_price(_uid) <= 0:
            continue
        _result.append(_uid)
    return _result


# ------------------------------------------------------------------ 7. 对话数据接对了

# 只改函数体的话，对话数据里那几个 func_name 必须一字不差地对上，这里按真实字典查一遍
func _test_asked_today() -> void :
    _reset_state(10000, DAY)
    # R3 修复后销路只推「城市 + 货架上有这货」，要验「每天每种只问一次」得两种都能问
    var _case: Dictionary = _find_both_case()
    var _uid: String = str(_case.get("uid", ""))
    var _current: String = str(_case.get("code", ""))
    _check("找到能问进货城的当前城", _current != "" and _uid != "", str(_case))
    if _current == "" or _uid == "":
        return
    _put_goods_in_bag(_uid, 5)
    GlobalTempData.set_current_location_code(_current)

    _check("还没问过：进货今天没问过", not DialogueCustomUtils.tavern_check_buy_asked_today())
    _check("还没问过：销路今天没问过", not DialogueCustomUtils.tavern_check_sell_asked_today())

    DialogueCustomUtils.tavern_generate_price_tip()
    _check("问过进货后：进货今天问过了", DialogueCustomUtils.tavern_check_buy_asked_today())
    _check("问过进货后：销路今天还没问过", not DialogueCustomUtils.tavern_check_sell_asked_today())

    DialogueCustomUtils.tavern_generate_deep_price_tip()
    _check("问过销路后：销路今天问过了", DialogueCustomUtils.tavern_check_sell_asked_today())

    # 商队给的情报不算老板娘问的：不能让商队的一句话把酒馆挡住
    _reset_state(10000, DAY)
    EconomyIntelUtils.add_intel({
        "kind": EconomyIntelUtils.KIND_BUY,
        "location_code": _current,
        "commodity_uid": _uid,
        "price": 100,
        "hint": "",
        "day": int(WSData.system_counter),
        "source": EconomyIntelUtils.SOURCE_CONVOY,
        "fee": 0,
    })
    _check("商队给的情报不算老板娘问过的", not DialogueCustomUtils.tavern_check_buy_asked_today())

    # 过一天：两种都能再问了
    _reset_state(10000, DAY)
    _put_goods_in_bag(TEST_GOODS, 5)
    GlobalTempData.set_current_location_code(_current)
    DialogueCustomUtils.tavern_generate_price_tip()
    DialogueCustomUtils.tavern_generate_deep_price_tip()
    WSData.system_counter = DAY + 1
    _check("过一天：进货又能问了", not DialogueCustomUtils.tavern_check_buy_asked_today())
    _check("过一天：销路又能问了", not DialogueCustomUtils.tavern_check_sell_asked_today())

    # 对话数据：5 家酒馆的进货、销路分支都接上了保护，旧文案已经清掉
    var _dialogue_text: String = FileAccess.get_file_as_string(
        "res://gd/game/dialogue/MinorHero0001Dialogue.gd"
    )
    _check("5 家酒馆进货分支接上今天问过的保护", _dialogue_text.count("tavern_check_buy_asked_today") == 5, "实际 " + str(_dialogue_text.count("tavern_check_buy_asked_today")))
    _check("5 家酒馆销路分支接上今天问过的保护", _dialogue_text.count("tavern_check_sell_asked_today") == 5, "实际 " + str(_dialogue_text.count("tavern_check_sell_asked_today")))
    _check("旧的冷却文案已经清掉", _dialogue_text.count("最近刚打听过消息") == 0, "实际 " + str(_dialogue_text.count("最近刚打听过消息")))
    _check("没货的文案 5 处", _dialogue_text.count("你手里没货，或者这儿已经是买得最便宜的地方了") == 5)
    _check("今天问过的文案 10 处", _dialogue_text.count("今天已经打听过了，明天再来。") == 10)


func _test_dialogue_wiring() -> void :
    var _convoy_list: Array = MerchantConvoyDialogue.MERCHANT_CONVOY_DIALOGUE_0001 \
        .get("next", {}).get("option_list", [])
    var _convoy_entry := _find_option(_convoy_list, "打听行情")
    _check("convoy 主菜单只留一个行情入口", not _convoy_entry.is_empty() and _find_option(_convoy_list, "直接打听").is_empty() and _find_option(_convoy_list, "付费打听").is_empty())
    _convoy_list = _convoy_entry.get("market_choices", [])
    var _convoy_direct: Dictionary = _find_option(_convoy_list, "直接打听")
    var _convoy_paid: Dictionary = _find_option(_convoy_list, "付费打听")
    _check("商队对话里有「直接打听」", not _convoy_direct.is_empty())
    _check("商队对话里有「付费打听」", not _convoy_paid.is_empty())
    _check("商队不再有旧的「打听行情」", _find_option(_convoy_list, "打听行情").is_empty())
    if not _convoy_direct.is_empty():
        _check(
            "商队直接打听的显示条件是 can_ask_convoy_market",
            str(_convoy_direct.get("custom_choose_func", {}).get("func_name", "")) == "can_ask_convoy_market"
        )
        _check("商队直接打听玩家说「帮我打听下行情吧」",
            _option_lines(_convoy_direct).contains(EconomyIntelConstants.MSG_ASK_DIRECT))
        _check(
            "商队直接打听回话用 convoy_market_direct_text + #{0}",
            _reply_func_name(_convoy_direct) == "convoy_market_direct_text" \
            and _reply_line(_convoy_direct) == "#{0}"
        )
    if not _convoy_paid.is_empty():
        _check(
            "商队付费打听的显示条件是 can_ask_convoy_market",
            str(_convoy_paid.get("custom_choose_func", {}).get("func_name", "")) == "can_ask_convoy_market"
        )
        _check("商队付费打听玩家主动给钱「这点心意你们收下」",
            _option_lines(_convoy_paid).contains(EconomyIntelConstants.MSG_ASK_PAID))
        _check("商队付费打听第一步报金额",
            _reply_func_name(_convoy_paid) == "convoy_market_paid_fee_text")
        _check("商队付费打听第一步挂了扣钱",
            _reply_custom_func_name(_convoy_paid) == "convoy_market_paid_pay")
        _check("商队付费打听第二步给正确版本",
            _second_reply_func_name(_convoy_paid) == "convoy_market_paid_text")

    var _villager_list: Array = TempDialogue.VILLAGER_DIALOGUE_0001 \
        .get("next", {}).get("option_list", [])
    var _villager_entry := _find_option(_villager_list, "打听行情")
    _check("villager 主菜单只留一个行情入口", not _villager_entry.is_empty() and _find_option(_villager_list, "直接打听").is_empty() and _find_option(_villager_list, "付费打听").is_empty())
    _villager_list = _villager_entry.get("market_choices", [])
    var _villager_direct: Dictionary = _find_option(_villager_list, "直接打听")
    var _villager_paid: Dictionary = _find_option(_villager_list, "付费打听")
    _check("村民对话里有「直接打听」", not _villager_direct.is_empty())
    _check("村民对话里有「付费打听」", not _villager_paid.is_empty())
    _check("村民不再有旧的「打听行情」", _find_option(_villager_list, "打听行情").is_empty())
    if not _villager_direct.is_empty():
        _check(
            "村民直接打听的显示条件是 can_ask_villager_market",
            str(_villager_direct.get("custom_choose_func", {}).get("func_name", "")) == "can_ask_villager_market"
        )
        _check(
            "村民直接打听回话用 villager_market_direct_text + #{0}",
            _reply_func_name(_villager_direct) == "villager_market_direct_text" \
            and _reply_line(_villager_direct) == "#{0}"
        )
    if not _villager_paid.is_empty():
        _check(
            "村民付费打听的显示条件是 can_ask_villager_market",
            str(_villager_paid.get("custom_choose_func", {}).get("func_name", "")) == "can_ask_villager_market"
        )
        _check("村民付费打听第一步报金额",
            _reply_func_name(_villager_paid) == "villager_market_paid_fee_text")
        _check("村民付费打听第一步挂了扣钱",
            _reply_custom_func_name(_villager_paid) == "villager_market_paid_pay")
        _check("村民付费打听第二步给正确版本",
            _second_reply_func_name(_villager_paid) == "villager_market_paid_text")


func _find_option(_option_list: Array, _oname: String) -> Dictionary:
    for _option in _option_list:
        if not (_option is Dictionary):
            continue
        if str(_option.get("oname", "")) == _oname:
            return _option
    return {}


func _option_lines(_option: Dictionary) -> String:
    var _result: String = ""
    for _content in _option.get("content", []):
        if not (_content is Dictionary):
            continue
        for _line in _content.get("clist", []):
            _result += str(_line) + "\n"
    return _result


func _reply_func_name(_option: Dictionary) -> String:
    for _content in _option.get("next", {}).get("content", []):
        if not (_content is Dictionary):
            continue
        var _func_list = _content.get("str_from_func", [])
        if _func_list is Array and not _func_list.is_empty():
            return str(_func_list[0].get("func_name", ""))
    return ""


func _reply_line(_option: Dictionary) -> String:
    for _content in _option.get("next", {}).get("content", []):
        if not (_content is Dictionary):
            continue
        var _lines = _content.get("clist", [])
        if _lines is Array and not _lines.is_empty():
            return str(_lines[0])
    return ""


# ------------------------------------------------------------------ 8. 直接打听的错误率

func _test_direct_wrong_rate() -> void :
    # 直接打听：40% 是编的。每支队伍各自抽一次，连抽 200 支看错的比例
    _reset_state(10000, DAY)
    var _origin: String = _find_convoy_origin()
    if _origin == "":
        _check("错误率测试需要一座有货的城", false)
        return
    _fill_bag_with_shelf(_origin)
    var _total: int = 200
    var _wrong: int = 0
    var _empty: int = 0
    for _index in range(_total):
        _set_team("wrong_rate_team_" + str(_index), _origin)
        var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
            EconomyIntelConstants.ASK_KIND_CONVOY
        )
        if _state.is_empty():
            _empty += 1
            continue
        if bool(_state.get("is_wrong", false)):
            _wrong += 1
    var _rate: float = float(_wrong) / float(_total)
    print("  [错误率] 商队直接打听 ", _wrong, "/", _total, " = ", _rate)
    _check("商队 200 支队伍都抽到了货", _empty == 0, "空 " + str(_empty))
    _check("商队直接打听错误率在 25%~55%", _rate >= 0.25 and _rate <= 0.55, str(_rate))

    # 村民也一样按 40% 编
    _reset_state(10000, DAY)
    if not is_instance_valid(_village):
        _village = MWLocationVillage.new()
    _village.master_location_name = _origin
    GlobalLocationData.set_location_node(VILLAGE_CODE, _village)
    _fill_bag_with_shelf(VILLAGE_CODE)
    _fill_bag_with_shelf(_origin)
    var _v_total: int = 100
    var _v_wrong: int = 0
    for _index in range(_v_total):
        _set_team("villager_wrong_team_" + str(_index), VILLAGE_CODE)
        var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
            EconomyIntelConstants.ASK_KIND_VILLAGER
        )
        if bool(_state.get("is_wrong", false)):
            _v_wrong += 1
    var _v_rate: float = float(_v_wrong) / float(_v_total)
    print("  [错误率] 村民直接打听 ", _v_wrong, "/", _v_total, " = ", _v_rate)
    _check("村民直接打听错误率在 25%~55%", _v_rate >= 0.25 and _v_rate <= 0.55, str(_v_rate))


# ------------------------------------------------------------------ 9. 付费打听

func _test_paid_convoy() -> void :
    _reset_state(10000, DAY)
    var _origin: String = _find_convoy_origin()
    if _origin == "":
        _check("付费测试需要一座有货的城", false)
        return
    _fill_bag_with_shelf(_origin)
    _set_team("paid_convoy_team", _origin)

    var _money_before: int = WSData.get_player_money()
    var _spend_before: int = _other_spend()
    var _fee_text: String = DialogueCustomUtils.convoy_market_paid_fee_text()
    var _fee: int = _parse_fee(_fee_text)
    print("  [付费·商队] 报金额：", _fee_text)
    _check("付费打听：对方谢过心意并说出金额", _fee_text.contains("收下"), _fee_text)
    _check("金额在 20~80 德里",
        _fee >= EconomyIntelConstants.PAID_FEE_MIN and _fee <= EconomyIntelConstants.PAID_FEE_MAX, str(_fee))
    _check("报金额这一步还没扣钱",
        WSData.get_player_money() == _money_before, "实际 " + str(WSData.get_player_money()))

    DialogueCustomUtils.convoy_market_paid_pay()
    _check("扣钱扣的就是报出来的数", WSData.get_player_money() == _money_before - _fee,
        "实际 " + str(WSData.get_player_money()) + " 应为 " + str(_money_before - _fee))
    _check("账本「其他支出」加了同样多", _other_spend() == _spend_before + _fee,
        "实际 " + str(_other_spend()))

    var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
        EconomyIntelConstants.ASK_KIND_CONVOY
    )
    _check("付费后状态记成已付费", bool(_state.get("paid", false)))
    var _goods_uid: String = str(_state.get("goods_uid", ""))
    var _is_sell: bool = bool(_state.get("real_is_sell", false))
    var _price: int = int(_state.get("real_price", 0))
    var _paid_text: String = DialogueCustomUtils.convoy_market_paid_text()
    print("  [付费·商队] 回话：", _paid_text)
    var _expect_text: String = EconomyIntelConstants.MSG_CONVOY_BUY
    if _is_sell:
        _expect_text = EconomyIntelConstants.MSG_CONVOY_SELL
    _expect_text = _expect_text.format([
        LocationUtils.get_location_name_by_location_code(_origin),
        EconomyPriceUtils.get_goods_name(_goods_uid),
        _price,
    ])
    _check("付费后给的是正确版本", _paid_text == _expect_text, _paid_text + " / " + _expect_text)
    _check("付费后再直接打听也给正确版本",
        DialogueCustomUtils.convoy_market_direct_text() == _paid_text)

    # 已付过：再点不重复收钱
    var _money_after: int = WSData.get_player_money()
    var _fee_text2: String = DialogueCustomUtils.convoy_market_paid_fee_text()
    _check("已付过：不再报金额", _fee_text2 == EconomyIntelConstants.MSG_ASK_ALREADY_PAID, _fee_text2)
    DialogueCustomUtils.convoy_market_paid_pay()
    _check("已付过：再点不扣钱",
        WSData.get_player_money() == _money_after, "实际 " + str(WSData.get_player_money()))
    _check("已付过：回话仍是正确版本", DialogueCustomUtils.convoy_market_paid_text() == _paid_text)


func _test_paid_villager() -> void :
    _reset_state(10000, DAY)
    var _owner: String = _find_convoy_origin()
    if _owner == "":
        _check("村民付费测试需要一座有货的城", false)
        return
    if not is_instance_valid(_village):
        _village = MWLocationVillage.new()
    _village.master_location_name = _owner
    GlobalLocationData.set_location_node(VILLAGE_CODE, _village)
    _fill_bag_with_shelf(VILLAGE_CODE)
    _fill_bag_with_shelf(_owner)
    _set_team("paid_villager_team", VILLAGE_CODE)

    var _money_before: int = WSData.get_player_money()
    var _spend_before: int = _other_spend()
    var _fee_text: String = DialogueCustomUtils.villager_market_paid_fee_text()
    var _fee: int = _parse_fee(_fee_text)
    _check("村民付费打听：对方谢过心意并说出金额", _fee_text.contains("收下"), _fee_text)
    _check("村民付费金额在 20~80",
        _fee >= EconomyIntelConstants.PAID_FEE_MIN and _fee <= EconomyIntelConstants.PAID_FEE_MAX, str(_fee))
    DialogueCustomUtils.villager_market_paid_pay()
    _check("村民付费扣钱正确", WSData.get_player_money() == _money_before - _fee,
        "实际 " + str(WSData.get_player_money()))
    _check("村民付费也记账", _other_spend() == _spend_before + _fee, "实际 " + str(_other_spend()))

    var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
        EconomyIntelConstants.ASK_KIND_VILLAGER
    )
    var _real_hint: String = str(_state.get("real_hint", ""))
    var _paid_text: String = DialogueCustomUtils.villager_market_paid_text()
    print("  [付费·村民] 回话：", _paid_text)
    _check("村民付费后说的是真实方向", _paid_text.contains(_real_hint), _paid_text)
    _check("村民付费后直接打听也是真实方向",
        DialogueCustomUtils.villager_market_direct_text() == _paid_text)

    # 先直接打听错了，再付费：物品不变，给同一件货的正确版本
    var _wrong_found: bool = false
    for _index in range(60):
        _set_team("villager_wrong_paid_" + str(_index), VILLAGE_CODE)
        var _s: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
            EconomyIntelConstants.ASK_KIND_VILLAGER
        )
        if _s.is_empty() or not bool(_s.get("is_wrong", false)):
            continue
        _wrong_found = true
        var _uid: String = str(_s.get("goods_uid", ""))
        var _hint: String = str(_s.get("real_hint", ""))
        WSData.update_money(1000, false)
        DialogueCustomUtils.villager_market_paid_fee_text()
        DialogueCustomUtils.villager_market_paid_pay()
        var _right_text: String = DialogueCustomUtils.villager_market_paid_text()
        var _s2: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
            EconomyIntelConstants.ASK_KIND_VILLAGER
        )
        _check("说错了再付费：物品不变", str(_s2.get("goods_uid", "")) == _uid, str(_s2.get("goods_uid", "")))
        _check("说错了再付费：给的是真实方向", _right_text.contains(_hint), _right_text)
        _check("说错了再付费：状态记成已付费", bool(_s2.get("paid", false)))
        break
    _check("60 支村民队伍里找到了一支说错的", _wrong_found)


func _test_paid_no_money() -> void :
    _reset_state(10, DAY)
    var _origin: String = _find_convoy_origin()
    if _origin == "":
        _check("钱不够测试需要一座有货的城", false)
        return
    _fill_bag_with_shelf(_origin)
    _set_team("no_money_convoy_team", _origin)
    var _fee_text: String = DialogueCustomUtils.convoy_market_paid_fee_text()
    var _fee: int = _parse_fee(_fee_text)
    print("  [付费·钱不够] ", _fee_text)
    _check("钱不够时说钱不够", _fee_text.contains("钱不够"), _fee_text)
    _check("钱不够时也说出这次要多少",
        _fee >= EconomyIntelConstants.PAID_FEE_MIN and _fee <= EconomyIntelConstants.PAID_FEE_MAX, str(_fee))
    DialogueCustomUtils.convoy_market_paid_pay()
    _check("钱不够不扣钱", WSData.get_player_money() == 10, "实际 " + str(WSData.get_player_money()))
    _check("钱不够不记账", _other_spend() == 0, "实际 " + str(_other_spend()))
    _check("钱不够不给情报",
        DialogueCustomUtils.convoy_market_paid_text() == EconomyIntelConstants.MSG_ASK_NO_MONEY_WAIT,
        DialogueCustomUtils.convoy_market_paid_text())
    var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
        EconomyIntelConstants.ASK_KIND_CONVOY
    )
    _check("钱不够状态不是已付费", not bool(_state.get("paid", false)))


# ------------------------------------------------------------------ 10. 跨天重新随机

func _test_day_rollover() -> void :
    _reset_state(10000, DAY)
    var _origin: String = _find_convoy_origin()
    if _origin == "":
        _check("跨天测试需要一座有货的城", false)
        return
    _fill_bag_with_shelf(_origin)
    _set_team("rollover_convoy_team", _origin)
    var _goods_list: Array = []
    var _text_list: Array = []
    var _day_bad: int = 0
    for _day in range(20):
        WSData.system_counter = DAY + float(_day)
        var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
            EconomyIntelConstants.ASK_KIND_CONVOY
        )
        if int(_state.get("day", -1)) != int(DAY) + _day:
            _day_bad += 1
        _goods_list.append(str(_state.get("goods_uid", "")))
        _text_list.append(DialogueCustomUtils.convoy_market_direct_text())
    _check("跨天时状态里的 day 跟着走", _day_bad == 0, "对不上的天数 " + str(_day_bad))
    var _distinct_goods: Array = []
    for _uid: String in _goods_list:
        if not _distinct_goods.has(_uid):
            _distinct_goods.append(_uid)
    _check("跨天会重新抽物品（20 天里换过）",
        _distinct_goods.size() >= 2, "只有 " + str(_distinct_goods.size()) + " 种")
    var _distinct_text: Array = []
    for _text: String in _text_list:
        if not _distinct_text.has(_text):
            _distinct_text.append(_text)
    _check("跨天会换说法", _distinct_text.size() >= 2, "只有 " + str(_distinct_text.size()) + " 种")
    # 旧记录只留当天：20 天问下来，存档里只该剩今天这一条
    _check("旧记录只留当天（存档不越攒越多）",
        DialogueCustomUtils._econ_intel_ask_map().size() == 1,
        "实际 " + str(DialogueCustomUtils._econ_intel_ask_map().size()))
    # 同一天里问三次不变
    WSData.system_counter = DAY + 3.0
    var _a: String = DialogueCustomUtils.convoy_market_direct_text()
    var _b: String = DialogueCustomUtils.convoy_market_direct_text()
    var _c: String = DialogueCustomUtils.convoy_market_direct_text()
    _check("同一天问三次不变", _a == _b and _b == _c, _a + " / " + _b + " / " + _c)


# ------------------------------------------------------------------ 11. 老存档

func _test_old_save() -> void :
    # 第三轮的存档没有 intel_ask 这个键；连 economy_data 都没有也要照常能问
    _reset_state(10000, DAY)
    var _origin: String = _find_convoy_origin()
    if _origin == "":
        _check("老存档测试需要一座有货的城", false)
        return
    _fill_bag_with_shelf(_origin)
    _set_team("old_save_convoy_team", _origin)
    WSData.economy_data = {}
    var _text: String = DialogueCustomUtils.convoy_market_direct_text()
    _check("economy_data 是空的：照样给话", _text != EconomyIntelConstants.MSG_CONVOY_NO_TIP, _text)
    _check("问完把 intel_ask 建出来了", WSData.economy_data.has("intel_ask"), str(WSData.economy_data.keys()))
    _check("intel_ask 里存了这支队伍",
        (WSData.economy_data["intel_ask"] as Dictionary).has("old_save_convoy_team"),
        str(WSData.economy_data["intel_ask"].keys()))

    # 有 economy_data 但没 intel_ask（第三轮存档）
    WSData.economy_data = {"version": 1, "accum": {}, "ledger": []}
    _set_team("old_save_convoy_team_2", _origin)
    var _text2: String = DialogueCustomUtils.convoy_market_direct_text()
    _check("有 economy_data 没 intel_ask：照样给话",
        _text2 != EconomyIntelConstants.MSG_CONVOY_NO_TIP, _text2)
    _check("没 intel_ask 时补上这个键", WSData.economy_data.has("intel_ask"))
    _check("别的键没被动过",
        WSData.economy_data.has("version") and WSData.economy_data.has("accum") \
        and WSData.economy_data.has("ledger"))

    # 村民也一样
    _reset_state(10000, DAY)
    if not is_instance_valid(_village):
        _village = MWLocationVillage.new()
    _village.master_location_name = _origin
    GlobalLocationData.set_location_node(VILLAGE_CODE, _village)
    _fill_bag_with_shelf(VILLAGE_CODE)
    _fill_bag_with_shelf(_origin)
    _set_team("old_save_villager_team", VILLAGE_CODE)
    WSData.economy_data = {}
    var _v_text: String = DialogueCustomUtils.villager_market_direct_text()
    _check("老存档：村民照样给话", _v_text != EconomyIntelConstants.MSG_VILLAGER_NO_TIP, _v_text)


# ------------------------------------------------------------------ 第四轮新增的小工具

func _set_team(_uid: String, _code: String) -> void :
    GlobalTempData.b_team_dialogue_info = {"uid": _uid, "origin_location_code": _code}


# 一座「有杂货铺、货架上有商品」的城（商队来源城 / 村民所属城都拿它）
func _find_convoy_origin() -> String:
    for _code: String in WSLocationData.city_data.keys():
        if not EconomyPriceUtils.has_grocery(_code):
            continue
        if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if _shelf_uid_list(_code).is_empty():
            continue
        return _code
    return ""


# 把某个据点货架上的商品各放 3 件进背包
func _fill_bag_with_shelf(_code: String) -> void :
    for _uid: String in _shelf_uid_list(_code):
        _put_goods_in_bag(_uid, 3)


# 从台词里抠出金额（「您太客气了，那我们就收下 55 德里。」/「您的心意我们领了，可您手头的钱不够这 55 德里。」）
func _parse_fee(_text: String) -> int:
    var _re: RegEx = RegEx.new()
    _re.compile("(\\d+)")
    var _match = _re.search(_text)
    if _match == null:
        return -1
    return int(_match.get_string(1))


# 付费选项第一步挂的 custom_func（扣钱那个）
func _reply_custom_func_name(_option: Dictionary) -> String:
    for _content in _option.get("next", {}).get("content", []):
        if not (_content is Dictionary):
            continue
        if _content.has("custom_func"):
            return str(_content.get("custom_func", {}).get("func_name", ""))
    return ""


# 付费选项第二步的 str_from_func（给正确版本那个）
func _second_reply_func_name(_option: Dictionary) -> String:
    for _content in _option.get("next", {}).get("next", {}).get("content", []):
        if not (_content is Dictionary):
            continue
        var _func_list = _content.get("str_from_func", [])
        if _func_list is Array and not _func_list.is_empty():
            return str(_func_list[0].get("func_name", ""))
    return ""


func _test_selected_goods() -> void:
    var city := _find_convoy_origin()
    _reset_state(10000, DAY)
    _set_team("snapshot", city)
    var seen := DialogueCustomUtils.observe_market(city)
    _check("出发时记录实际货架", not seen.is_empty())
    if not seen.is_empty():
        GlobalTempData.b_team_dialogue_info.market_sightings = seen
        var uid: String = seen.keys()[0]
        var price := DialogueCustomUtils._seen_price(seen[uid], seen[uid].ratio > 1.0)
        var shelf: Array = WSLocationData.get_city_data(city).goods_grocery
        WSLocationData.get_city_data(city).goods_grocery = []
        WSData.system_counter += 2
        var state := DialogueCustomUtils._econ_intel_ask_state("convoy", uid)
        _check("异地清空货架不改在途商队见闻", state.get("observed_day") == int(DAY) and state.get("real_price") == price)
        _check("未见商品没有报价", DialogueCustomUtils._econ_intel_ask_state("convoy", "unknown").is_empty())
        var quote := DialogueCustomUtils.convoy_market_paid_fee_text(uid)
        _check("核实前报价不重抽", quote == DialogueCustomUtils.convoy_market_paid_fee_text(uid))
        DialogueCustomUtils.convoy_market_paid_pay(uid)
        var paid_balance := WSData.get_player_money()
        WSData.system_counter += 1
        GlobalTempData.b_team_dialogue_info.market_sightings = bytes_to_var(var_to_bytes(seen))
        DialogueCustomUtils.convoy_market_paid_fee_text(uid)
        DialogueCustomUtils.convoy_market_paid_pay(uid)
        _check("同一见闻跨日读档后不重复收费", paid_balance < 10000 and WSData.get_player_money() == paid_balance)
        WSLocationData.get_city_data(city).goods_grocery = shelf
    for source in ["convoy", "villager"]:
        _reset_state(10000, DAY)
        _put_goods_in_bag(TEST_GOODS, 1)
        _set_team("multi_" + source, city if source == "convoy" else VILLAGE_CODE)
        var template: Dictionary = MerchantConvoyDialogue.MERCHANT_CONVOY_DIALOGUE_0001 if source == "convoy" else TempDialogue.VILLAGER_DIALOGUE_0001
        var menu := preload("res://gd/util/MarketDialogueMenu.gd").new()
        var entry := _find_option(template.next.option_list, "打听行情")
        var questions := menu.open(entry)
        _check(source + " 只带一种商品也可问当地其他货物", menu.goods.size() >= 2)
        if menu.goods.size() < 2:
            continue
        var first := menu.selected
        var page := menu.navigate({"market_action": "list"})
        _check(source + " 每页最多三件货", page.option_list.filter(func(o): return o.market_action == "pick").size() <= 3)
        menu.navigate({"market_action": "random"})
        var second := menu.selected
        _check(source + " 随机换货不重复", first != second)
        _check(source + " 浏览不扣款也不产生情报", WSData.get_player_money() == 10000 and _intel_count() == 0)
        for uid in [first, second]:
            questions = menu.navigate({"market_action": "pick", "goods": uid})
            var direct: Dictionary = questions.option_list[0].next.content[0]
            var line := DialogueUtils.handle_str_from_func("#{0}", direct.str_from_func)
            _check(source + " 说的是所选货物", line.contains(EconomyPriceUtils.get_goods_name(uid)), line)
            _check(source + " 情报册记的是所选货物", EconomyIntelUtils.get_intel_list().back().commodity_uid == uid)
        questions = menu.navigate({"market_action": "pick", "goods": first})
        var paid: Dictionary = questions.option_list[1].next
        var fee := _parse_fee(DialogueUtils.handle_str_from_func("#{0}", paid.content[0].str_from_func))
        var action: Dictionary = paid.content[0].custom_func
        for i in range(2):
            Callable(DialogueCustomUtils, action.func_name).callv(action.params)
        var verified := DialogueUtils.handle_str_from_func("#{0}", paid.next.content[0].str_from_func)
        _check(source + " 只收一次核实费", fee > 0 and WSData.get_player_money() == 10000 - fee)
        _check(source + " 核实没有串货", verified.contains(EconomyPriceUtils.get_goods_name(first)) and not DialogueCustomUtils._econ_intel_ask_state(source, second).paid)


func _test_beans_only() -> void:
    _reset_state(10000, DAY)
    _put_goods_in_bag("food_0029", 1)
    var entry := _find_option(MerchantConvoyDialogue.MERCHANT_CONVOY_DIALOGUE_0001.next.option_list, "打听行情")
    var answers := []
    var common := 0
    for city: String in WSLocationData.city_data.keys():
        if not EconomyPriceUtils.has_grocery(city) or LocationUtils.get_location_type(city) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        _set_team("bean_" + city, city)
        var menu := preload("res://gd/util/MarketDialogueMenu.gd").new()
        var questions := menu.open(entry)
        if menu.goods.size() < 2:
            continue
        if DialogueCustomUtils._econ_intel_convoy_candidate_list(city).size() == 1:
            common += 1
        var reply: Dictionary = questions.option_list[0].next.content[0]
        var line := DialogueUtils.handle_str_from_func("#{0}", reply.str_from_func)
        var label := EconomyPriceUtils.get_goods_name(menu.selected)
        _check("只带干豆，商队回答符合当地货架和选项", line.contains(label) and LocationUtils.has_goods_on_grocery_shelf(city, menu.selected), line)
        if not answers.is_empty():
            _check("换商队不连报同名商品", answers.back() != label, line)
        answers.append(label)
    print("BEAN_TEST single_candidate=", common, " answers=", answers)
    _check("只带干豆也能连续打听不同商队", answers.size() >= 3)
