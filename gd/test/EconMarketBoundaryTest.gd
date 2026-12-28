# Godot 4.3 --headless --path . res://tscn/test/EconMarketBoundaryTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const P = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const S = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const I = preload("res://gd/util/EconomyIntelUtils.gd")
const D = preload("res://gd/util/DialogueCustomUtils.gd")
const O = preload("res://gd/util/EconomyOrderUtils.gd")
const K = preload("res://gd/constant/EconomyOrderConstants.gd")
const GOODS = C.GOODS_LINEN
const CITY = C.LOC_KRISTALA

var passed := 0
var failed := 0


func _ready() -> void:
    seed(72)
    WSData.clear_data()
    WSLocationData.init_data()
    _reset()
    for code in WSLocationData.city_data:
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[code])
    _prices()
    _shop()
    _tips()
    _wages()
    _villages()
    _rations()
    print("ECON_BOUNDARY_TEST pass=", passed, " fail=", failed)
    get_tree().quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("  FAIL ", label)


func _reset() -> Dictionary:
    WSData.system_counter = 40
    WSData.player_data = {"money": 10000, "goods": [], "team": [], "morale": 60.0}
    WSData.economy_data = {}
    return BG.reset_state(40)


func _prices() -> void:
    var state := _reset()
    var changes := 0
    var total := 0
    for day in range(41, 61):
        var old: Dictionary = state.nodes.duplicate(true)
        WSData.system_counter = day
        BG.on_day_pass()
        for town in C.CITY_LOCATIONS:
            for row in BG.get_city_market_snapshot(town).goods_rows:
                total += 1
                var item: String = row.goods_uid
                var prev: int = old[town].price_bp[item]
                var label := "%d %s %s" % [day, town, item]
                if prev != row.price_bp:
                    changes += 1
                _check("跨日保留前价 " + label, row.last_price_bp == prev)
                var qty := 0
                for buyer in BG._get_local_buyers_for(town, item):
                    qty += BG._compute_buyer_willing_qty(state, buyer, state.actors[buyer], town, item, row.unit_price, 999)
                _check("有效需求等于愿付数量 " + label, row.payable_demand == qty)
    print("QA prices rows=", total, " changes=", changes)
    _check("价格矩阵实际运行", changes > 0 and total == 800)
    # 第60天可能已在德拉获得更新的实价。先记当日见闻，再验证迟到的旧消息不能覆盖它。
    S.record_carrier_observed_quote(state, C.ACTOR_BLUE_BANNER, C.LOC_DELA, GOODS, 123, 60)
    S.record_carrier_observed_quote(state, C.ACTOR_BLUE_BANNER, C.LOC_DELA, GOODS, 99, 59)
    BG.compact_state_for_save(state, 60)
    state = bytes_to_var(var_to_bytes(state))
    for bp in [7500, 13500]:
        state.nodes[C.LOC_DELA].price_bp[GOODS] = bp
        var quote := S.get_carrier_known_price_info(state, C.ACTOR_BLUE_BANNER, CITY, C.LOC_DELA, GOODS, 61)
        _check("异地只见旧报价", not quote.is_live and quote.age_days == 1 and quote.price == 123)


func _shop() -> void:
    var state := _reset()
    BG.step_days(state, 1)
    var actor: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[CITY]]
    actor.stock[GOODS] = 0
    var price: int = state.nodes[CITY].price_bp[GOODS]
    var ui := GoodsExchangeInterface.new()
    ui.goods_exchange_type_enum = CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION
    ui.current_location_code = CITY
    ui._record_intel_leave({}, [{"item": {"uid": GOODS}, "count": 4}], {GOODS: {"count": 4, "cost": 400}})
    _check("货架成交触发价格反馈", state.nodes[CITY].price_bp[GOODS] > price)
    BG.compact_state_for_save(state, 41)
    ui._record_intel_leave({GOODS: 4}, [], {})
    _check("同日买回卖回不增加后台库存", state.nodes[CITY].price_bp[GOODS] == price and actor.stock[GOODS] == 0 and state.stats.player_net_sold[GOODS] == 0)
    _reset()
    WSData.economy_data[K.KEY_LICENSE] = {"tier": 2, "bought_day": 1}
    var orders: Array = []
    for city in [C.LOC_ALTALIS, C.LOC_DELA]:
        var order := O._make_order(city, {"goods_uid": GOODS, "dest_location_code": CITY, "travel_days": 2}, K.TIER_SMALL, 4, 40)
        var result := O._accept_order_dict(city, order, false)
        _check("可同时接同货订单", result.ok)
        orders.append(result.order)
    var cash := WSData.get_player_money()
    ui._record_intel_leave({GOODS: 4}, [], {})
    _check("首次卖4仅交第一单", orders[0].sold == 4 and orders[1].sold == 0 and O.get_completed_count() == 1)
    _check("只退一次押金且只发一份赏金", WSData.get_player_money() == cash + orders[0].reward + orders[0].deposit)
    ui._record_intel_leave({GOODS: 5}, [], {})
    _check("超额卖出按剩余需求封顶", orders[1].sold == 4 and O.get_completed_count() == 2)
    ui.free()


func _tips() -> void:
    for observed_day in [39, 40]:
        _reset()
        var actual := I._get_actual_unit_price(CITY, GOODS, I.KIND_BUY)
        WSData.update_money(-100)
        D._econ_intel_save_tip({"location_code": CITY, "commodity_uid": GOODS, "price": int(actual * 0.8)}, I.KIND_BUY, 100)
        var intel := {GOODS: {"uid": GOODS, "code": CITY, "observed_day": observed_day, "ratio": 0.9, "sell_ratio": 0.88}}
        GlobalTempData.b_team_dialogue_info = {"uid": "trader", "origin_location_code": CITY, "market_sightings": intel}
        D.convoy_market_paid_fee_text(GOODS)
        D.convoy_market_paid_pay(GOODS)
        D.convoy_market_paid_text(GOODS)
        WSData.economy_data = bytes_to_var(var_to_bytes(WSData.economy_data))
        _check("旧闻不顶掉新价且同日限问保留", I.get_intel_list().size() == 1 and I.get_intel_list()[0].day == 40 and D.tavern_check_buy_asked_today())
        var before := WSData.get_player_money()
        I.on_player_enter_location(CITY)
        I.on_player_enter_location(CITY)
        _check("旧闻或同日报价替换后只退一次", WSData.get_player_money() == before + 100)


func _wages() -> void:
    var state := _reset()
    var owner: Dictionary = state.actors[C.ACTOR_ALTALIS_HH]
    owner.stock[GOODS] = 8
    owner.stock[C.GOODS_BREAD] = 5
    owner.cash = 380
    for item in C.CORE_GOODS:
        state.nodes[C.LOC_ALTALIS].price_bp[item] = 11100 if item == GOODS else 10000
    BG._add_goods_to_bag(GOODS, 2)
    BG._step6_update_offers_and_rumors(state, 40)
    var trip := P.create_subvillage_delegation(state, "MWVillage0001", 40)
    var checked := false
    for offer in state.offers:
        if offer.get("buyer_actor") == C.ACTOR_ALTALIS_HH:
            var result := BG._exec_split_deal(state, offer)
            checked = trip.ok and not result.ok and result.reason == "buyer_cash"
    _check("预留工资后旧报价必须重新核款", checked and owner.cash == 380 and owner.reserved_cash == 24 and BG._count_bag_goods(GOODS) == 2)


func _villages() -> void:
    var count := 0
    var state := _reset()
    for vi in range(1, 40):
        var v := "MWVillage%04d" % vi
        var cfg := P.resolve_subvillage_config(v)
        if cfg.is_empty():
            continue
        var sv := P.ensure_subvillage_entry(state, v)
        var owner := P._get_subvillage_owner_wallet(state, sv, cfg)
        var buyers := BG._get_local_buyers_for(cfg.dest_loc, cfg.outbound_goods)
        var independent := false
        for buyer in buyers:
            independent = independent or not is_same(owner, state.actors[buyer])
            state.actors[buyer].stock[cfg.outbound_goods] = 8
        _check(v + " 有独立买家", independent)
        owner.stock[cfg.outbound_goods] = 8
        owner.stock[C.GOODS_BREAD] = 5
        owner.cash = 1000
        var initial: int = sv.driver_hh.cash
        var cash := BG.get_total_cash(state)
        var goods := BG.get_total_goods(state)
        var trip := P.create_subvillage_delegation(state, v, 40)
        _check(v + " 派车", trip.ok)
        if not trip.ok:
            continue
        var team := {"uid": trip.team_uid, "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
            P.TEAM_SUBVILLAGE_DEL_KEY: trip.delegation_id, P.TEAM_SUBVILLAGE_LOC_KEY: v,
            "food_stock_value": trip.food_points_loaded}
        var arrival := P.on_subvillage_arrive_dest(cfg.dest_loc, team, state, {"day": 42})
        var home := P.on_subvillage_return_home(v, team, state, {"day": 44, "surviving_nop": trip.nop})
        _check(v + " 空跑仍付全额工钱", arrival.ok and home.ok and home.delegation.sold_qty == 0
            and sv.driver_hh.cash == initial + cfg.driver_wage and owner.cash == 1000 - cfg.driver_wage)
        BG.compact_state_for_save(state, 44)
        _check(v + " 钱货守恒", BG.get_total_cash(state) == cash and BG.get_total_goods(state) == goods)
        var retry := P.create_subvillage_delegation(state, v, 45)
        _check(v + " 等待买讯", not retry.ok and retry.reason == "last_trip_empty_handed_wait_new_intel")
        count += 1
    BG.compact_state_for_save(state, 44)
    var size := JSON.stringify(state).to_utf8_buffer().size()
    print("QA villages count=", count, " bytes=", size)
    _check("38村循环后保留工钱及空跑记录，存档小于25KB", count == 38 and size < 25600)
    var long_run := state.duplicate(true)
    long_run.last_sim_day = 44
    long_run.invariant_initial_cash = BG.get_total_cash(long_run)
    long_run.stats.initial_goods = BG.get_total_goods(long_run)
    BG.step_days(long_run, 365)
    var length := JSON.stringify(long_run).to_utf8_buffer().size()
    print("QA villages after 365 days bytes=", length)
    _check("38村跨年后保留钱货且存档小于25KB", length < 25600 and BG.verify_invariants(long_run).ok)
    for v in ["MWVillage0001", "MWVillage0012", "MWVillage0014"]:
        var loaded: Dictionary = bytes_to_var(var_to_bytes(state))
        var cfg := P.resolve_subvillage_config(v)
        var sv := P.ensure_subvillage_entry(loaded, v)
        var owner := P._get_subvillage_owner_wallet(loaded, sv, cfg)
        var uid: String = cfg.outbound_goods
        owner.stock[uid] = 8
        owner.stock[C.GOODS_BREAD] = 5
        for buyer in BG._get_local_buyers_for(cfg.dest_loc, uid):
            loaded.actors[buyer].stock[uid] = 0
            loaded.actors[buyer].cash = 2000
        loaded.nodes[cfg.dest_loc].price_bp[uid] = 9000
        P.update_village_market_messages(loaded, 45)
        loaded = bytes_to_var(var_to_bytes(loaded))
        P.update_village_market_messages(loaded, 46)
        _check(v + " 传递中读档未提前出发", not P.create_subvillage_delegation(loaded, v, 46).ok)
        P.update_village_market_messages(loaded, 47)
        _check(v + " 买讯传回可重发", P.create_subvillage_delegation(loaded, v, 47).ok)


func _rations() -> void:
    var state := _reset()
    var food := FoodUtils.get_detail(C.GOODS_BREAD)
    food.shelf_life = 3.5
    food.consumption = 3125
    var player := {"goods": [{"item": {"uid": C.GOODS_BREAD}, "count": 1, "detail": [food]}], "money": 500}
    var squad := {"uid": "squad_test", "goods": []}
    var result := P.provision_hero_squad_from_player(state, squad, player)
    _check("口粮按百分之一计", result.food_allocated == 30 and food.consumption == 125)
    squad = bytes_to_var(var_to_bytes(squad))
    squad.food_stock_value -= 9.25
    D._merge_squad_money_goods_to_player(squad, player)
    D._merge_squad_money_goods_to_player(squad, player)
    _check("剩粮归队不补满、不加件、不重置保质期", player.goods.size() == 1 and player.goods[0].count == 1
        and food.consumption == 2200 and food.shelf_life == 3.5 and not player.has("food_stock_value"))
    var old := {"player_data": {"goods": [], "food_stock_value": 40.25, "money": 500}}
    WSData.load_save_data(old)
    WSData.load_save_data(bytes_to_var(var_to_bytes({"player_data": WSData.player_data})))
    var edible: Array = FoodUtils.get_food_list_info(WSData.player_data.goods).collect
    _check("旧档隐藏余额只迁移一次", not WSData.player_data.has("food_stock_value") and FoodUtils._get_food_consumption_total(edible) == 4025)
