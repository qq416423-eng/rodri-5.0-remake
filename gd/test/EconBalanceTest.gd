# 独立经济对照。使用真实日结算，固定产地、初始资金和工作强度。
# 只比较产业现金流，不计税收、库存价值、建设、战损与军粮。
extends Node

const CAPITAL = 1000000
var towns: Array[String] = []
var passed := 0
var failed := 0

func check(ok: bool, label: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        push_error("FAIL " + label)

func _ready() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()
    WSData.init_player(CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true))
    for code in WSLocationData.city_data:
        if LocationUtils.get_location_type(code) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            towns.append(code)
    for uid in ["regular_soldier_0001", "regular_soldier_0039", "wild_soldier_0010"]:
        var info: Dictionary = GlobalSoldierInfo.soldier_dic[uid]
        print("POWER ", uid, " ", info.name, " ", info.star, " ", SoldierUtils.get_combat_power_by_json(info), " daily=", SoldierUtils.get_wages_daily(uid))
    for size in [3, 6, 9, 12]:
        var manual := simulate(size, 1, EconomyIndustryConstants.MODE_MANUAL, 20)
        var steward := simulate(size, 1, EconomyIndustryConstants.MODE_STEWARD, 20)
        var delegated := simulate(size, 1, EconomyIndustryConstants.MODE_FULL_AUTO, 20)
        check(manual > steward and steward > delegated and delegated > 0, "income order for %d teams" % size)
    var lord := simulate(12, 1, EconomyIndustryConstants.MODE_STEWARD, 1000)
    var king := simulate(12, 8, EconomyIndustryConstants.MODE_STEWARD, 1000)
    check(king > lord and king < lord * 8, "declining returns")
    edge_cases()
    print("ECON_BALANCE_TEST pass=%d fail=%d" % [passed, failed])
    get_tree().quit(1 if failed else 0)

func setup(size: int, count: int, mode: String) -> void:
    WSData.system_counter = 0
    WSData.economy_data = {}
    WSData.player_data.money = CAPITAL
    for index in range(towns.size()):
        var code := towns[index]
        var city: Dictionary = WSLocationData.get_city_data(code)
        if index >= count:
            city.owner_uid = ""
            continue
        city.owner_uid = SoldierUtils.get_player_hero_uid()
        city.population_working_age = size * 120
        city.specialty_grocery_positive = {}
        city.happiness_level = 500.0
        city.build_slot = [{"code":"wh"}]
        city.build_info = {"wh":{"build_code":LocationBuildConstants.BUILD_CODE_ENUM.WAREHOUSE_SMALL,
            "build_level":1, "build_status":LocationBuildConstants.BUILD_STATUS_ENUM.FINISH}}
        city.warehouse = []
        if mode != EconomyIndustryConstants.MODE_MANUAL:
            GoodsUtils.add_goods(city.warehouse, "commodity_0003", EconomyIndustryUtils.get_warehouse_info(code).free)
        var state := EconomyIndustryUtils.get_fief_state(code)
        state.alloc = {"farm":size / 3, "wood":size / 3, "mine":size / 3}
        state.delegation.steward_days = 20
        EconomyIndustryUtils.set_windfall(code, "", 0, 2000)
        check(EconomyIndustryUtils.set_delegation_mode(code, mode).ok, "unlock " + mode)

func simulate(size: int, count: int, mode: String, days: int) -> int:
    setup(size, count, mode)
    for day in range(1, days + 1):
        WSData.system_counter = day
        EconomyIndustryUtils.on_day_pass()
        if mode == EconomyIndustryConstants.MODE_MANUAL:
            EconomyIndustryUtils.quick_sell_all_industry_goods(towns[0])
        if day in [20, 100, 300, 1000]:
            print("BAL ", size, " ", count, " ", mode, " ", day, " ", WSData.get_player_money() - CAPITAL)
    return WSData.get_player_money() - CAPITAL

func edge_cases() -> void:
    setup(6, 1, EconomyIndustryConstants.MODE_MANUAL)
    var code := towns[0]
    var state := EconomyIndustryUtils.get_fief_state(code)
    EconomyIndustryUtils.set_windfall(code, EconomyIndustryConstants.WINDFALL_RICH_VEIN, 1, 6)
    EconomyIndustryUtils.set_external_modifier(code, "harvest", 1.5, 1)
    var p := EconomyIndustryUtils.get_daily_preview(code)
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    for id in EconomyIndustryConstants.CHAIN_ORDER:
        var uid: String = EconomyIndustryConstants.CHAIN_CONFIG[id].primary_uid
        var got: float = EconomyIndustryUtils.get_sellable_industry_summary(code).counts.get(uid, 0) + state.accum[id]
        check(is_equal_approx(got, p.chains[id].daily_rate), "last day multiplier " + id)
    check(not EconomyIndustryUtils.get_windfall(code).active and state.ext_mods.is_empty(), "expiry")
    setup(6, 1, EconomyIndustryConstants.MODE_STEWARD)
    EconomyIndustryUtils.set_steward_policy(code, EconomyIndustryConstants.POLICY_STOCKPILE)
    state = EconomyIndustryUtils.get_fief_state(code)
    state.yard = {"food_0001":EconomyIndustryConstants.OPEN_YARD_CAPACITY}
    state.accum.farm = 0.9
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(is_equal_approx(state.accum.farm, 0.9), "no loss of farm progress when stockpile full")

    # 同一仓内三种来源：旧库存、自存货、堆场。预览、成交与存档必须一致。
    setup(6, 1, EconomyIndustryConstants.MODE_MANUAL)
    var city: Dictionary = WSLocationData.get_city_data(code)
    var uid := "commodity_0001"
    GoodsUtils.add_goods(city.warehouse, uid, 2)
    var deposited: Array = city.warehouse.duplicate(true)
    GoodsUtils.add_goods(deposited, uid, 5)
    EconomyIndustryUtils.record_warehouse_exchange(code, deposited)
    WSLocationData.save_warehouse_data(code, deposited)
    state = EconomyIndustryUtils.get_fief_state(code)
    state.yard = {uid:3}
    WSData.economy_data = JSON.parse_string(JSON.stringify(WSData.economy_data))
    var quote := EconomyIndustryUtils.get_sellable_industry_summary(code)
    var sale := EconomyIndustryUtils.quick_sell_all_industry_goods(code)
    check(quote.total_count == 5 and sale.sold == 5 and sale.net == quote.est_value, "exclude private stock")
    check(LocationUtils.get_goods_count(city.warehouse, uid) == 5 and not EconomyIndustryUtils.quick_sell_all_industry_goods(code).ok, "no repeated sale")
    EconomyIndustryUtils.record_warehouse_exchange(code, [])
    WSLocationData.save_warehouse_data(code, [])
    GoodsUtils.add_goods(city.warehouse, uid, 1)
    check(EconomyIndustryUtils.quick_sell_warehouse_goods(code, uid).sold == 1, "withdrawal clears reserve")

    # 仅剩一个空位，保留首日未入库的面包和苹果，不能重复交付或继续收费。
    setup(12, 1, EconomyIndustryConstants.MODE_MANUAL)
    state = EconomyIndustryUtils.get_fief_state(code)
    state.alloc = {"farm":12, "wood":0, "mine":0}
    state.produced_counter.farm = 3
    state.yard = {"commodity_0001":11}
    GoodsUtils.add_goods(city.warehouse, "commodity_0003", EconomyIndustryUtils.get_warehouse_info(code).free)
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(state.pending_output.get("food_0001") == 4 and state.pending_output.get("food_0005") == 2, "partial batch preserves main and byproducts")
    var cash := WSData.get_player_money()
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(WSData.get_player_money() == cash and state.pending_output.food_0001 == 4, "full storage freezes progress")
    WSData.economy_data = JSON.parse_string(JSON.stringify(WSData.economy_data))
    state = EconomyIndustryUtils.get_fief_state(code)
    state.alloc.farm = 0
    state.yard = {}
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(state.pending_output.is_empty() and state.yard.food_0001 == 4 and state.yard.food_0005 == 2, "retry exactly once after reload")

    setup(6, 1, EconomyIndustryConstants.MODE_STEWARD)
    city.build_info.clear()
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(EconomyIndustryUtils.get_delegation_info(code).paused and EconomyIndustryUtils.get_fief_state(code).delegation.steward_days == 20, "no steward without warehouse")
    check(not TeamUtils.team_add_exp([], 10, false), "empty squad cannot gain XP")
    WSData._update_save_json({})
    WSData._update_save_json({"uid":"removed_squad"})
    check(EconomyIndustryUtils.get_auto_commission({"mode":"full_auto"}, 100) < 0.30, "commission cap")
    check(is_zero_approx(EconomyIndustryUtils.get_auto_commission({"mode":"manual"}, 100)), "no manual admin fee")
    regression_cases(code)
    route_controls()

func regression_cases(code: String) -> void:
    # 读档后只取走一件。旧批次应先交货，不能用新批次抢走空位或为停工扣费。
    setup(12, 1, EconomyIndustryConstants.MODE_MANUAL)
    var city := WSLocationData.get_city_data(code)
    GoodsUtils.add_goods(city.warehouse, "commodity_0003", EconomyIndustryUtils.get_warehouse_info(code).free)
    var state := EconomyIndustryUtils.get_fief_state(code)
    state.pending_output = {"commodity_0001":2}
    state.yard = {"food_0001":11}
    var before: Dictionary = state.accum.duplicate(true)
    var p := EconomyIndustryUtils.get_daily_preview(code)
    check(p.daily_upkeep == 0 and p.chains.farm.daily_rate == 0.0, "one slot reserved for old delivery")
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(state.yard.get("commodity_0001") == 1 and state.pending_output.get("commodity_0001") == 1, "old ore before new bread")
    check(state.accum == before and WSData.get_player_money() == CAPITAL, "delivery alone costs no upkeep")
    state.yard.food_0001 -= 1
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(state.pending_output.is_empty() and state.yard.get("commodity_0001") == 2 and WSData.get_player_money() == CAPITAL, "last delivery exactly fills storage")

    setup(6, 1, EconomyIndustryConstants.MODE_STEWARD)
    state = EconomyIndustryUtils.get_fief_state(code)
    state.yard = {"food_0001":12}
    WSData.player_data.money = 1
    p = EconomyIndustryUtils.get_daily_preview(code)
    check(p.delegation.paused and p.delegation_wage == 0 and p.daily_upkeep == 0, "pause before settlement when funds missing")
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    WSData.player_data.money = 50
    p = EconomyIndustryUtils.get_daily_preview(code)
    check(not p.delegation.paused and p.delegation_wage == 50 and p.daily_upkeep == 0, "wage takes priority when funds recover")
    check(state.delegation.paused and WSData.get_player_money() == 50, "preview cannot resume or charge real steward")
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(is_equal_approx(state.accum.farm, fposmod(p.chains.farm.daily_rate, 1.0)), "preview includes unpaid maintenance penalty")

    setup(6, 1, EconomyIndustryConstants.MODE_FULL_AUTO)
    state = EconomyIndustryUtils.get_fief_state(code)
    city.happiness_level = 700
    EconomyIndustryUtils.set_windfall(code, EconomyIndustryConstants.WINDFALL_RICH_VEIN, 1, 5)
    var original := state.duplicate(true)
    p = EconomyIndustryUtils.get_daily_preview(code)
    check(state == original, "preview never reallocates real workers")
    check(p.intensity == EconomyIndustryConstants.INTENSITY_PUSH and p.chains.mine.teams == 3, "new windfall reallocates preview")
    WSData.system_counter += 1
    EconomyIndustryUtils.on_day_pass()
    check(state.intensity == p.intensity and state.alloc.mine == p.chains.mine.teams, "auto settlement matches preview")
    city.happiness_level = 400
    p = EconomyIndustryUtils.get_daily_preview(code)
    check(p.intensity == EconomyIndustryConstants.INTENSITY_REST and p.daily_upkeep == 0, "expired windfall and low morale")


# 对照模型。每五天运 20 袋盐，产地与销地按固定库存重置；每十天完成一张战力 2500 的悬赏。
# 按周期扣发军饷；不预测实际路程、战损、食物、装备与随机事件。
func route_controls() -> void:
    var margin := 0
    for i in range(20):
        var buy := GlobalTempData.compute_commodity_discount_ratio(200, 35 - i, 0)
        var sell := GlobalTempData.compute_commodity_discount_ratio(-400, i, 1)
        margin += EconomyPriceUtils.get_sell_unit_price("commodity_0008", sell) - EconomyPriceUtils.get_buy_unit_price("commodity_0008", buy)
    var bounty := EconomyBountyUtils.get_reward_for_power(2500)
    var escorts: Array = []
    var fighters: Array = []
    for i in range(24):
        escorts.append({"uid":"wild_soldier_0010"})
        fighters.append({"uid":"regular_soldier_0039"})
    var escort_pay := TeamUtils.get_wages_by_simple_json_list(escorts, TeamConfig.WAGES_INTERVAL_DAYS)
    var fighter_pay := TeamUtils.get_wages_by_simple_json_list(fighters, TeamConfig.WAGES_INTERVAL_DAYS)
    var merchant := 0
    var mercenary := 0
    for day in range(1, 1001):
        if day % 5 == 0:
            merchant += margin
        if day % 10 == 0:
            mercenary += bounty
        if day % TeamConfig.WAGES_INTERVAL_DAYS == 0:
            merchant -= escort_pay
            mercenary -= fighter_pay
        if day in [100, 300, 1000]:
            print("ROUTES day=", day, " merchant=", merchant, " mercenary=", mercenary)
    check(merchant > 0 and mercenary > 0, "controlled active routes cover wages")
