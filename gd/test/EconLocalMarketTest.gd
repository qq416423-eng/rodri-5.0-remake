extends Node

const Market = preload("res://gd/util/EconomyLocalMarket.gd")
const Board = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")
const CITY := Market.CITY
var passed := 0
var failed := 0


func _check(ok: bool, detail: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("  FAIL ", detail)


func _item(uid: String, n: int) -> Dictionary:
    return {"item": {"uid": uid}, "count": n}


func _prepare() -> void:
    WSData.system_counter = 20
    WSData.economy_data = {}
    WSData.player_data.money = 100
    WSData.player_data.goods = [_item(Market.CLOTH, 2), _item(Market.WAX, 1)]
    var city := WSLocationData.get_city_data(CITY)
    city.goods_grocery = []
    city.money_grocery = 10000
    city.population_total = 800
    city.happiness_level = 500
    city.specialty_grocery[Market.CLOTH] = -80
    city.specialty_grocery[Market.WAX] = 90
    GlobalTempData.set_current_location_code(CITY)
    Market.on_day_pass()


func _now() -> Dictionary:
    return WSData.economy_data[Market.KEY]


func _cash(s: Dictionary) -> int:
    return int(s.cart + s.blue + s.homes)


func _total() -> int:
    return _cash(_now()) + WSData.get_player_money()


func _go(days: int) -> void:
    WSData.system_counter += days
    Market.on_day_pass()


func _trade(action: String) -> Dictionary:
    return Market.trade(CITY, Market.preview(CITY), action)


func _simulation() -> void:
    var daily := Market.new_market(0)
    var jumped := daily.duplicate(true)
    var sound := true
    for day in range(1, 361):
        Market.advance(daily, day, Market.BID, Market.WAX_BID)
        sound = sound and _cash(daily) == 1620 and daily.woven <= 2 and daily.sources.size() <= 2
        sound = sound and daily.cart >= 0 and daily.blue >= 0 and daily.homes >= 0
    _check(sound and daily.finished > 10, "不带玩家运行 360 天，现金守恒、库存有界、可继续生产")
    Market.advance(jumped, 360, Market.BID, Market.WAX_BID)
    Market.advance(jumped, 360, Market.BID, Market.WAX_BID)
    _check(daily == jumped, "逐日、补日和同日重入一致")
    _prepare()
    var goods: Array = WSData.get_player_goods().duplicate(true)
    var shelf: Array = WSLocationData.get_city_data(CITY).goods_grocery.duplicate(true)
    GlobalTempData.set_current_location_code("")
    EconomyTrade2Utils.trigger_road_event("broken_bridge", CITY)
    WSData.system_counter += 3
    EconomyTrade2Utils.on_day_pass()
    _check(_now().sources == ["蓝旗"] and _now().cart == 200, "路遇待处理也能独立交货")
    _go(2)
    _check(_now().finished == 1 and _now().last_cover == "蓝旗和织户各一匹", "外部货源到场后修篷")
    _check(WSData.get_player_goods() == goods and WSData.get_player_money() == 100, "旁观者不扣钱货")
    _check(shelf == WSLocationData.get_city_data(CITY).goods_grocery, "不碰原货架")
    _check(_total() == 1720, "离屏正常结算")


func _recovery() -> void:
    _prepare()
    # 反复包揽，居民的 1200 全部转给了玩家。无人应凭空补钱。
    for turn in range(3):
        WSData.player_data.goods = [_item(Market.CLOTH, 2), _item(EconomyTrade2Constants.CARRIAGE_UID_DONKEY, 1)]
        _check(_trade(Market.SELF).ok, "连续供布 %d" % turn)
        _go(6)
    _check(_now().homes == 0 and _now().finished == 3 and _total() == 1720, "居民现金真实耗尽")
    _go(30)
    _check(_now().finished == 3 and not _trade(Market.SELF).ok, "没钱停工，不按日刷新")
    _check(_trade(Market.BUY_LOCAL).ok and _now().homes == 200 and _now().woven == 1, "居民出售第一匹现货")
    _check(_trade(Market.BUY_LOCAL).ok and _now().homes == 400 and _now().woven == 0, "居民售出第二匹")
    _check(not _trade(Market.BUY_LOCAL).ok and _total() == 1720, "不能超卖")
    _go(1)
    _check(_now().round == 4 and Market.preview(CITY).choices.has(Market.SPLIT), "筹够钱后下一轮自然复工")
    var discounted := Market.new_market(0)
    Market.advance(discounted, 60, 120, 75)
    _check(discounted.finished >= 4 and _cash(discounted) == 1620, "比价后由本地织户供货，现金仍守恒")
    var wax := Market.new_market(0)
    Market.advance(wax, 8, Market.BID, 90)
    _check(wax.wax_due == -1 and wax.blue == 220 and _cash(wax) == 1620, "低价蜡不会永久卡住柜台")


func _transactions() -> void:
    _prepare()
    EconomyIntelUtils.record_purchase(Market.CLOTH, 2, 300)
    EconomyIntelUtils.record_purchase(Market.WAX, 1, 90)
    var quote := Market.preview(CITY)
    var before := _now().duplicate(true)
    _check(quote == Market.preview(CITY) and before == _now(), "反复预览无副作用")
    GlobalTempData.set_current_location_code("MWCity0001")
    _check(not Market.trade(CITY, quote, Market.SELF).ok and _now() == before, "离城旧报价不能用")
    GlobalTempData.set_current_location_code(CITY)
    _check(Market.trade(CITY, quote, Market.SPLIT).ok, "分单成功")
    _check(not Market.trade(CITY, quote, Market.SPLIT).ok, "连点不能重复结算")
    _check(_now().blue == 220 and _now().counter == 0 and _now().cart == 0, "商号自己出货收钱")
    _check(WSData.get_player_money() == 300 and _total() == 1720, "分单到账一次")
    var sale := Market.preview(CITY)
    _check(sale.choices.has(Market.SELL_WAX) and Market._bag_count(WSData.get_player_goods(), Market.WAX) == 1, "拒绝卖蜡仍保留货")
    var packet: PackedByteArray = var_to_bytes(WSData.economy_data)
    WSData.economy_data = bytes_to_var(packet)
    _check(Market.trade(CITY, sale, Market.SELL_WAX).ok and not Market.trade(CITY, sale, Market.SELL_WAX).ok, "存档字段往返后，收蜡只成交一次")
    _check(WSData.get_player_money() == 440 and _now().blue == 80 and _total() == 1720, "分单接蜡实际收 340")
    _check(EconomyIntelUtils.get_carried_avg_cost(Market.WAX) == 0 and EconomyIntelUtils.get_carried_avg_cost(Market.CLOTH) == 150, "只移出实际售出部分成本")
    _check(WSData.economy_data.accum.get(EconomyConstants.CATEGORY_OTHER_INCOME, 0) == 340, "账本只入 340")
    _go(1)
    _check(_now().finished == 1 and _now().sources.is_empty() and _now().wax_paid == 0 and _total() == 1720, "材料一次消耗，运费从居民账户付")
    _prepare()
    _check(_trade(Market.SELF).amount == 400 and _now().counter == 1, "全卖保留蓝旗余货")
    _check(not _trade(Market.SELL_WAX).ok, "未腾位不收蜡")
    _go(1)
    _check(not _trade(Market.BUY_REST).ok and _total() == 1720, "载重不足不能买余货")
    WSData.player_data.goods.append(_item(EconomyTrade2Constants.CARRIAGE_UID_DONKEY, 1))
    WSData.player_data.money = 0
    _check(not _trade(Market.BUY_REST).ok and _now().counter == 1, "余额不足不扣库存")
    WSData.player_data.money = 500
    _check(_trade(Market.BUY_REST).ok and _total() == 1720 and _now().counter == 0, "次日买走真余货")
    _check(EconomyIntelUtils.get_carried_avg_cost(Market.CLOTH) == 200, "买回的成本正确")


func _impact() -> void:
    _prepare()
    Market.ask(CITY)
    _check(not _now().extra and Market._due(_now()) == 23, "差价小，日程照旧")
    _prepare()
    WSLocationData.get_city_data(CITY).goods_grocery = [_item(Market.CLOTH, 12)]
    Market.ask(CITY)
    _check(Market._foregone() == 60 and Market._due(_now()) == 24 and _now().extra, "差额刚好 60 才延后一天")
    _prepare()
    WSLocationData.get_city_data(CITY).goods_grocery = [_item(Market.CLOTH, 11)]
    Market.ask(CITY)
    _check(Market._foregone() == 57 and Market._due(_now()) == 23, "差额 57 不补偿")
    _prepare()
    Market.ask(CITY)
    _go(3)
    _check(_now().sources == ["蓝旗"], "普通问价不锁商品")
    _prepare()
    WSLocationData.get_city_data(CITY).money_grocery = 0
    Market.ask(CITY)
    _go(3)
    Market.ask(CITY)
    _check(_now().extra and Market._due(_now()) == 24 and _now().sources.is_empty(), "普通店付不起就多留一天，不能反复延期")
    _go(1)
    _check(_now().sources == ["蓝旗"] and _now().wax_due == 27, "错过后仍可以卖蜡，多等一日")
    _go(2)
    _check(_trade(Market.SELL_WAX).ok and _total() == 1720, "多留的最后一天确实能卖蜡")
    _prepare()
    Market.ask(CITY)
    _go(6)
    _check(not _trade(Market.SELL_WAX).ok and _total() == 1720, "普通情况本地蜡已成交，不能重复出售")
    _prepare()
    var old := Market.preview(CITY)
    var shop := WSLocationData.get_city_data(CITY)
    shop.goods_grocery = [_item(Market.CLOTH, 15)]
    _check(not Market.trade(CITY, old, Market.SELF).ok and _total() == 1720, "便宜供货使过时的高价失效")
    _check(Market.preview(CITY).choices.is_empty() and shop.goods_grocery[0].count == 15, "便宜货不重复消耗")
    _prepare()
    WSData.player_data.goods = [_item(Market.CLOTH, 1)]
    _check(_trade(Market.SELF).amount == 200 and _now().sources.size() == 1, "只有一匹也能交")
    _go(3)
    _check(_now().finished == 1 and _total() == 1720, "另一匹由柜台补齐")
    _prepare()
    WSData.player_data.goods = []
    _check(Market.preview(CITY).choices.is_empty(), "空手可以看行情")
    WSData.economy_data[Market.KEY] = {"schema": 1, "day": 0}
    Market.on_day_pass()
    _check(Market.preview(CITY).is_empty() and _bad_save_unchanged(), "残缺存档不补造本金")


func _bad_save_unchanged() -> bool:
    return WSData.get_player_money() == 100 and not _now().has("cart")


func _events() -> void:
    _prepare()
    WSData.player_data.money = 0
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", CITY)
    EconomyTrade2Utils.resolve_road_event(0)
    _check(_now().peer.action == "help" and WSData.get_player_money() == 0, "没钱搭手不欠债")
    _prepare()
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", CITY)
    EconomyTrade2Utils.resolve_road_event(0)
    _go(6)
    EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", CITY)
    EconomyTrade2Utils.resolve_road_event(1)
    _check(_now().peer.settled == "forgiven" and WSData.get_player_money() == 40, "免债不把钱偷偷加回")
    _prepare()
    var card := EconomyTrade2Utils.trigger_road_event("stranded_merchant", CITY)
    _check(card.get("blue_flag", false), "首个新同行属于阿岚")
    EconomyTrade2Utils.resolve_road_event(0)
    _check(_now().peer.action == "loan" and WSData.get_player_money() == 40, "旧入口扣 60 一次")
    Market.ask(CITY)
    _check(_now().priority and Market._due(_now()) == 24, "旧交多等一日")
    _go(6)
    EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", CITY)
    EconomyTrade2Utils.resolve_road_event(0)
    _check(_now().peer.settled == "paid" and WSData.get_player_money() == 100, "旧入口清账")
    _check(EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", CITY).is_empty(), "不能重复领本金")
    _check(not EconomyTrade2Utils.trigger_road_event("stranded_merchant", CITY).has("blue_flag"), "下一位断轴行商不套用阿岚的身份")
    _prepare()
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", CITY)
    EconomyTrade2Utils.resolve_road_event(0)
    WSData.economy_data.erase(Market.KEY)
    _go(6)
    EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", CITY)
    EconomyTrade2Utils.resolve_road_event(0)
    _check(_now().peer.is_empty() and WSData.get_player_money() == 100, "旧档原欠款仍可收回，不虚构旧交")
    _prepare()
    WSData.player_data.money = 315
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", CITY)
    EconomyTrade2Utils.resolve_road_event(1)
    _check(_now().peer.action == "salt" and WSData.get_player_money() == 0 and Market._bag_count(WSData.get_player_goods(), "commodity_0008") == 2, "原买盐结果不变")


func _board() -> void:
    _prepare()
    var board: EconomyBountyBoardInterface = Board.instantiate()
    add_child(board)
    board.init(CITY)
    await get_tree().process_frame
    var button := board.notice_root_node.get_node_or_null("BlueCounter") as Button
    _check(button != null, "传闻区能点蓝旗")
    if button != null:
        button.pressed.emit()
        await get_tree().process_frame
        for size in [Vector2i(1280,720), Vector2i(1408,704), Vector2i(1600,720)]:
            get_window().size = size
            await get_tree().process_frame
            board._fit_to_screen()
            await get_tree().process_frame
            await get_tree().process_frame
            var view := board.get_viewport_rect()
            var bounds := board.panel_node.get_global_rect()
            _check(view.encloses(bounds), "布告栏在屏内 %s %s %s" % [size, view, bounds])
            for node in board.notice_root_node.get_node("BlueOptions").get_children():
                _check(bounds.encloses(node.get_global_rect()) and node.size.y >= 40, "柜台按钮可见 %s" % size)
        var bar = board.notice_root_node.get_node_or_null("BlueOptions")
        _check(bar != null and bar.get_child_count() == 3, "两种卖法加返回")
        if bar != null and bar.has_node("split"):
            bar.get_node("split").pressed.emit()
            await get_tree().process_frame
            _check(WSData.get_player_money() == 300 and board.notice_root_node.has_node("BlueOptions/wax"), "分单后有单独的卖蜡按钮")
            board.notice_root_node.get_node("BlueOptions/wax").pressed.emit()
            _check(WSData.get_player_money() == 440, "卖蜡后刷新")
    board.init("MWCity0001")
    _check(not board.notice_root_node.has_node("BlueCounter"), "外地不显示蓝旗")
    board.queue_free()


func _ready() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()
    var character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    character.name = "修车测试"
    WSData.init_player(character)
    _simulation()
    _transactions()
    _impact()
    _events()
    _recovery()
    await _board()
    print("ECON_LOCAL_MARKET_TEST pass=", passed, " fail=", failed)
    get_tree().quit(1 if failed > 0 else 0)
