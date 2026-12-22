# 克里斯塔拉车行。日结只动本地三家的账，打开界面、读档、结算路遇均不会自动卖玩家的货。
extends RefCounted

const KEY := "local_trade_pilot"
const CITY := "MWCity0004"
const CLOTH := "commodity_0007"
const WAX := "commodity_0004"
const BID := 200
const WAX_BID := 140
const REPAIR := 2 * BID
const BIG_GAP := 60
const SLOT := 10
const SELF := "cloth"
const SPLIT := "split"
const SELL_WAX := "wax"
const BUY_REST := "buy_rest"
const BUY_LOCAL := "buy_local"


static func _today() -> int:
    return int(WSData.get_system_counter())


# 一次性开业资产。居民包括本地用车人、织户和蜡户，车行和蓝旗按实收的运费周转。
static func new_market(day: int) -> Dictionary:
    return {
        "schema": 1, "day": day, "revision": 0, "round": 1, "opened": day,
        "cart": REPAIR, "blue": 20, "homes": 1200,
        "counter": 1, "woven": 0, "wax_stock": 0, "wax_due": -1, "wax_paid": 0,
        "sources": [], "finished": 0, "reopen": -1, "last_cover": "",
        "asked": false, "extra": false, "priority": false, "peer": {},
    }


static func _state() -> Dictionary:
    var data: Dictionary = WSData.economy_data
    if not data.has(KEY):
        data[KEY] = new_market(_today())
    var s = data[KEY]
    # 无法识别的记录不重放初始资产，也不影响旧版交易。
    if not (s is Dictionary) or s.get("schema") != 1:
        return {}
    if not (s.get("sources") is Array) or not (s.get("peer") is Dictionary):
        return {}
    for k in ["day", "revision", "round", "opened", "cart", "blue", "homes", "counter",
              "woven", "wax_stock", "wax_due", "wax_paid", "finished", "reopen"]:
        if not (s.get(k) is int or s.get(k) is float):
            return {}
    if s.day < 0 or s.opened < 0 or s.counter < 0 or s.counter > 1 or s.woven < 0 or s.woven > 2:
        return {}
    if s.sources.size() > 2 or s.cart < 0 or s.blue < 0 or s.homes < 0:
        return {}
    if not s.has_all(["priority", "extra", "asked", "last_cover"]):
        return {}
    return s


static func _has_local_data() -> bool:
    return not WSLocationData.get_city_data(CITY).is_empty()


# 只用真实货架比价。原店、原订单、玩家货铺和本地织户的货各归其主。
static func _local_price(uid: String, cap: int) -> int:
    if not LocationUtils.has_goods_on_grocery_shelf(CITY, uid):
        return cap
    var ratio := EconomyPriceUtils.get_location_price_ratio(CITY, uid)
    return clampi(EconomyPriceUtils.get_buy_unit_price(uid, ratio), 1, cap)


static func _cheaper(uid: String, cap: int) -> bool:
    return _local_price(uid, cap) < cap


static func _due(s: Dictionary) -> int:
    return int(s.opened) + 3 + int(s.priority or s.extra)


static func _need(s: Dictionary) -> int:
    return 0 if s.reopen >= 0 else 2 - s.sources.size()


static func _can_buy_wax(s: Dictionary) -> bool:
    return s.wax_due >= 0 and s.counter == 0 and s.blue >= WAX_BID and s.wax_paid == 0


static func _take_cloth(s: Dictionary, source: String, cost: int = BID) -> void:
    s.cart -= cost
    s.sources.append(source)


static func _blue_sells(s: Dictionary, day: int) -> void:
    _take_cloth(s, "蓝旗")
    s.counter -= 1
    s.blue += BID
    # 让出一匹后，柜上才腾得出这一格。大幅落价时，额外留一日收蜡。
    s.wax_due = day + 2 + int(s.extra)


static func _take_wax(s: Dictionary, cost: int = WAX_BID) -> void:
    s.blue -= cost
    s.wax_paid = cost
    s.wax_due = -1


static func _open_next(s: Dictionary, day: int) -> void:
    if s.reopen < 0 or day < s.reopen:
        return
    # 用自有现金进货。即使用车人暂时缺钱，织户也能靠卖布收回现钱。
    if s.counter == 0 and s.wax_due < 0 and s.wax_paid == 0 and s.blue >= BID and s.woven > 0:
        s.blue -= BID
        s.homes += BID
        s.woven -= 1
        s.counter = 1
    if s.homes < REPAIR:
        return
    s.round += 1
    s.opened = day
    s.reopen = -1
    s.asked = false
    s.extra = false
    s.priority = false


static func _finish_cover(s: Dictionary, day: int) -> void:
    if s.reopen >= 0 or s.sources.size() != 2 or s.homes < REPAIR:
        return
    s.last_cover = "%s和%s各一匹" % s.sources if s.sources[0] != s.sources[1] else "%s供了两匹" % s.sources[0]
    s.sources.clear()
    s.finished += 1
    # 两匹布做成篷，本地居民按次付运费。用过一段时间才再次磨损。
    var cost := REPAIR - int(s.cart)
    s.homes -= cost
    s.cart += cost
    s.reopen = day + 5


# 纯日结。织户每三天产一匹，蜡户每四天产一块，库存满时停工。
# 店价低时让出当天的高价交易机会，后备供货只扣织户、蜡户自己的库存。
static func advance(s: Dictionary, today: int, cloth_price: int, wax_price: int) -> void:
    for day in range(int(s.day) + 1, today + 1):
        s.day = day
        s.revision += 1
        if day % 3 == 0:
            s.woven = mini(2, int(s.woven) + 1)
        if day % 4 == 0:
            s.wax_stock = 1
        _open_next(s, day)
        if _need(s) > 0 and s.cart >= BID:
            if s.counter > 0 and day >= _due(s) and cloth_price == BID:
                _blue_sells(s, day)
            if _need(s) > 0 and s.cart >= BID and day >= s.opened + 5 and s.woven > 0:
                _take_cloth(s, "织户", cloth_price)
                s.woven -= 1
                s.homes += cloth_price
        if _can_buy_wax(s) and day >= s.wax_due and s.wax_stock > 0:
            _take_wax(s, wax_price)
            s.wax_stock -= 1
            s.homes += wax_price
        _finish_cover(s, day)
        # 蓝旗用蜡封好货，承接防潮货运。先预留在修的车篷运费，钱不够就等。
        var reserved := REPAIR if s.reopen < 0 else 0
        if s.wax_paid > 0 and s.homes >= reserved + s.wax_paid:
            s.homes -= s.wax_paid
            s.blue += s.wax_paid
            s.wax_paid = 0


static func on_day_pass() -> void:
    if not _has_local_data():
        return
    var s := _state()
    if s.is_empty() or s.day >= _today():
        return
    advance(s, _today(), _local_price(CLOTH, BID), _local_price(WAX, WAX_BID))


# 只有新标记的这一次路遇属于阿岚。旧档中的未还借款沿原入口结清。
static func can_meet_peer() -> bool:
    var s := _state()
    return not s.is_empty() and s.peer.is_empty()


static func remember(city: String, decision: String) -> void:
    var s := _state()
    if not s.is_empty() and s.peer.is_empty():
        s.peer = {"city": city, "day": _today(), "action": decision}
        s.revision += 1


static func settle_loan(forgiven: bool) -> String:
    var s := _state()
    if s.is_empty() or s.peer.get("action") != "loan" or s.peer.has("settled"):
        return ""
    s.peer["settled"] = "forgiven" if forgiven else "paid"
    s.revision += 1
    if _need(s) > 0 and s.counter > 0 and not _cheaper(CLOTH, BID):
        return "阿岚说，克里斯塔拉车行正收布，去布告栏找蓝旗。"
    return "阿岚请你路过克里斯塔拉时看看蓝旗柜台。"


static func _at_counter(city: String) -> bool:
    return city == CITY and GlobalTempData.get_current_location_code() == CITY and _has_local_data()


static func _bag_count(bag: Array, uid: String) -> int:
    var result := 0
    for item in bag:
        if item is Dictionary and item.get("item") is Dictionary and item.item.get("uid") == uid:
            result += maxi(0, int(item.get("count", 0)))
    return result


# 估算蓝旗先交一匹后，相对原店少收的金额。旧店不够钱时也要看能否真的变现。
static func _foregone() -> int:
    var price := EconomyPriceUtils.get_sell_unit_price(CLOTH, EconomyPriceUtils.get_location_price_ratio(CITY, CLOTH))
    var wallet := int(WSLocationData.get_city_data(CITY).get("money_grocery", 0))
    return maxi(0, BID - price) if wallet >= price else BID


# 看传闻不留货。玩家主动来问才记一次，来回开关不能续期。
static func ask(city: String) -> void:
    if not _at_counter(city):
        return
    on_day_pass()
    var s := _state()
    if s.is_empty() or s.asked or _need(s) != 2 or s.counter <= 0 or _cheaper(CLOTH, BID):
        return
    s.asked = true
    # 刚帮过阿岚的人多等一天。对随身确有两匹、错过一匹损失较大的人也给一次机会。
    s.priority = s.peer.get("action", "") in ["loan", "help"]
    s.extra = _bag_count(WSData.get_player_goods(), CLOTH) >= 2 and _foregone() >= BIG_GAP
    s.revision += 1


static func _can_buy_rest(s: Dictionary) -> bool:
    return s.counter == 1 and s.reopen >= 0


# 只返回可见文案和报价。按钮使用本次版本提交，不能靠一张旧预览越过余额和库存检查。
static func preview(city: String) -> Dictionary:
    if not _at_counter(city) or not WSData.economy_data.has(KEY):
        return {}
    var s := _state()
    if s.is_empty() or s.day != _today():
        return {}
    var bag: Array = WSData.get_player_goods()
    var count := _bag_count(bag, CLOTH)
    var want := _need(s)
    var choices := {}
    var hint := ""
    var line := ""
    if want > 0:
        if _cheaper(CLOTH, BID):
            line = "杂货铺布便宜，车行暂缓收布"
        else:
            line = "车行还收 %d 匹亚麻布，每匹 %d 德里" % [want, BID]
            if s.cart >= BID and count > 0:
                var n := mini(mini(count, want), int(s.cart / BID))
                choices[SELF] = "卖 %d 匹 · 得 %d" % [n, n * BID]
                if want == 2 and s.counter == 1 and s.cart >= REPAIR and count >= 2:
                    choices[SPLIT] = "各卖一匹 · 我得 %d" % BID
            if s.counter == 1:
                hint = "蓝旗第 %d 天交一匹" % _due(s)
                if s.extra:
                    hint = "给你多留一天，第 %d 天再交。收蜡也多等一天" % _due(s)
                elif s.priority:
                    hint = "阿岚记得你帮他修车，第 %d 天再交" % _due(s)
                elif s.peer.get("action") == "salt":
                    hint = "上回买盐的客人，蓝旗第 %d 天交布" % _due(s)
                if choices.has(SPLIT) and not _cheaper(WAX, WAX_BID):
                    hint += " · 分单后可收蜡 %d" % WAX_BID
            else:
                hint = "织户第 %d 天起送布" % (int(s.opened) + 5)
    elif s.reopen < 0:
        line = "两匹布收齐了，明天修篷"
    else:
        line = "新车篷用的布，%s" % s.last_cover
        if s.homes < REPAIR:
            hint = "用车人凑不齐下一趟运费，车行先歇工"
        else:
            hint = "下次修篷最快第 %d 天" % s.reopen
    if s.reopen >= 0 and s.homes < REPAIR and s.woven > 0:
        hint = "用车人缺运费。织户卖一匹余布，%d 德里，重 %d" % [BID, SLOT]
        choices[BUY_LOCAL] = "买织户的布 · 付 %d" % BID
    elif _can_buy_wax(s):
        if not _cheaper(WAX, WAX_BID):
            hint = "蓝旗腾出货位，收一块蜡 %d 德里" % WAX_BID
            if s.wax_due > s.day:
                hint += "，第 %d 天前有效" % s.wax_due
            else:
                hint += "，蜡户供货后就收摊"
            if _bag_count(bag, WAX) > 0:
                choices[SELL_WAX] = "卖一块蜡 · 得 %d" % WAX_BID
        else:
            hint = "城里有更便宜的蜡，蓝旗暂不收蜡"
    elif _can_buy_rest(s):
        hint = "蓝旗还剩一匹布，%d 德里，重 %d" % [BID, SLOT]
        choices[BUY_REST] = "买余布 · 付 %d" % BID
    return {"line": line, "hint": hint, "choices": choices, "revision": int(s.revision)}


static func _error(message: String) -> Dictionary:
    return {"ok": false, "message": message}


static func trade(city: String, quote: Dictionary, action: String) -> Dictionary:
    var fresh := preview(city)
    if fresh.is_empty() or fresh != quote or not fresh.choices.has(action):
        return _error("买卖有变，请看新报价")
    var s := _state()
    var staged: Dictionary = s.duplicate(true)
    var bag: Array = WSData.get_player_goods().duplicate(true)
    var uid := WAX if action == SELL_WAX else CLOTH
    var quantity := mini(_need(s), _bag_count(bag, CLOTH)) if action == SELF else 1
    var delta := BID * quantity
    if action in [BUY_REST, BUY_LOCAL]:
        delta = -BID
        GoodsUtils.add_goods(bag, CLOTH, 1)
        if EconomyTrade2Utils.summarize_bag(bag).overloaded:
            return _error("腾出 10 载重再来买布")
        if action == BUY_LOCAL:
            staged.woven -= 1
            staged.homes += BID
        else:
            staged.blue += BID
            staged.counter -= 1
    else:
        var before := _bag_count(bag, uid)
        if quantity <= 0 or before < quantity:
            return _error("背包里的货不够了")
        GoodsUtils.subtract_goods_by_uid(bag, uid, quantity)
        if _bag_count(bag, uid) != before - quantity:
            return _error("请重新核对背包")
        if action == SELL_WAX:
            delta = WAX_BID
            _take_wax(staged)
        else:
            for i in range(quantity):
                _take_cloth(staged, "你")
            if action == SPLIT:
                _blue_sells(staged, _today())
    if staged.cart < 0 or staged.blue < 0 or staged.counter < 0 or staged.sources.size() > 2:
        return _error("柜台请你稍后再来")
    # 先完成所有校验，提交时不让出控制。版本跟着存档走，双击只结一次。
    if not WSData.update_money(delta):
        return _error("德里不够，没买这匹布")
    staged.revision += 1
    WSData.economy_data[KEY] = staged
    WSData.save_my_goods(bag)
    if delta > 0:
        EconomyIntelUtils.record_leave(uid, quantity)
        EconomyUtils.record_income(delta)
    else:
        EconomyIntelUtils.record_purchase(uid, quantity, -delta)
        EconomyUtils.record_spend(-delta)
    var message := "收到 %d 德里" % delta if delta > 0 else "付 %d 德里，买到一匹布" % -delta
    return {"ok": true, "message": message, "amount": delta}
