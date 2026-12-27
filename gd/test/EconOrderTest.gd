# 经营支柱 M4: 行商订单的实测
#
# 驱动真实逻辑：真实的 WSData、真实的配置表、真实的据点数据、真实的杂货铺交易界面
# （GoodsExchangeInterface._save()，订单的钩子就挂在里面）、真实的每日结算链
# （MWorldScene._on_mw_clock_and_day_light_controller_to_day_sign()）、
# 真实的 get_save_data() / load_save_data()、真实的大地图标记。核对：
#   - 8 座城各生成一块订单板：只发城市之间的单，货是本城特产，目的城是「卖得更贵」的那座
#   - 件数按底价分档、小单路程 <= 3 天、赏金 = 预计卖得 × 15%（封顶 2000）、押金 = 两成
#   - 没执照接不了单；跑满 3 趟 + 1000 德里领小商人执照；完成 5 张 + 3000 德里升商队主
#   - 接单扣押金、加追踪目标、从板上拿下；卖够件数交差，赏金和押金一起进钱包
#   - 一趟卖货同时够两张同货订单时两张一起交差
#   - 过了期限作废、押金不退；主动放弃押金也不退
#   - 存档 → 读档后执照、订单、已卖件数都在；老存档能读，不崩
#   - 布告栏订单页：页签、执照条、订单卡、按钮上的原因；村庄没有订单页
#   - 大地图标记：目的城头上挂那件货的图标，比价牌更高（200 像素）
#   - 订单门槛：每张单都满足「目的城卖价 >= 货源城买价（保本）」，按公式手算不亏；没有城空板
#   - 急单掷骰的分布：前 600 天命中率 20%~50%、三种由头都出现、缺货城覆盖 >= 7 座
#   - 急单的赏金 / 件数 / 路程天数挂单时锁定，货架价变了、读档回来都不改
#   - 执照旗子（第 5 步）：没执照不挂；小商人绿旗、商队主金旗；跟着队伍走；不压头像和名字
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconOrderTest.tscn
extends Node


const BOARD_SCENE = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")
const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5
# 抽查几座城：定稿要求「8 座城各生成一块板」
const CITY_SAMPLE_COUNT: int = 8

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _shop: GoodsExchangeInterface = null
var _city_codes: Array = []
var _village_code: String = ""
# 上一次真实卖货实际进的钱（_save() 之前读，_save() 之后会被清成 0）
var _last_trade_gain: int = 0


func _ready() -> void :
    # 急单的每日掷骰先关掉：下面每一节自己显式传掷骰值，结果可复现
    EconomyOrderUtils.URGENT_AUTO_SPAWN = false
    _test_formula()

    await _setup_world()
    if _mworld == null:
        print("ECON_ORDER_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_board_generation()
    _test_board_coverage()
    _test_board_round()
    _test_license_gate()
    _test_buy_license()
    await _test_accept_and_track()
    await _test_sell_completes()
    _test_two_orders_same_goods()
    await _test_mixed_buy_and_sell_real_shop()
    await _test_track_detail_refreshes_daily()
    _test_caravan_tier_and_limit()
    _test_expire()
    _test_abandon()
    _test_save_roundtrip()
    _test_old_save()
    await _test_board_ui()
    _test_marker()
    await _test_flag()

    _test_urgent_formula()
    _test_urgent_spawn()
    await _test_urgent_board_and_accept()
    await _test_urgent_complete()
    _test_urgent_expire()
    _test_urgent_no_price_change()
    _test_urgent_save_roundtrip()
    _test_urgent_roll_distribution()
    _test_profit_gate()
    _test_urgent_lock()

    print("ECON_ORDER_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 1. 公式和配置表（不依赖大地图）

func _test_formula() -> void :
    # 赏金 = 预计卖得 × 15%，取整到 10，封顶 2000
    _check("赏金 8508 → 1280（×15% 取整到 10）", EconomyOrderUtils.make_reward(8508) == 1280,
        "实际 " + str(EconomyOrderUtils.make_reward(8508)))
    _check("赏金 4428 → 660", EconomyOrderUtils.make_reward(4428) == 660,
        "实际 " + str(EconomyOrderUtils.make_reward(4428)))
    _check("赏金 3720 → 560", EconomyOrderUtils.make_reward(3720) == 560,
        "实际 " + str(EconomyOrderUtils.make_reward(3720)))
    _check("赏金封顶 2000", EconomyOrderUtils.make_reward(1000000) == 2000,
        "实际 " + str(EconomyOrderUtils.make_reward(1000000)))
    _check("预计卖得为 0 时赏金 0", EconomyOrderUtils.make_reward(0) == 0)

    # 押金 = 赏金两成，至少 20
    _check("押金 1280 → 256", EconomyOrderUtils.make_deposit(1280) == 256,
        "实际 " + str(EconomyOrderUtils.make_deposit(1280)))
    _check("押金至少 20 德里", EconomyOrderUtils.make_deposit(50) == 20,
        "实际 " + str(EconomyOrderUtils.make_deposit(50)))

    # 期限 = 路程 × 2 + 8，夹在 12~30
    _check("路程 1 天 → 期限 12 天（下限）", EconomyOrderUtils.make_due_days(1) == 12,
        "实际 " + str(EconomyOrderUtils.make_due_days(1)))
    _check("路程 3 天 → 期限 14 天", EconomyOrderUtils.make_due_days(3) == 14,
        "实际 " + str(EconomyOrderUtils.make_due_days(3)))
    _check("路程 20 天 → 期限 30 天（上限）", EconomyOrderUtils.make_due_days(20) == 30,
        "实际 " + str(EconomyOrderUtils.make_due_days(20)))

    # 件数按底价分档
    _check("底价 2250 的货 → 3 件", EconomyOrderUtils.get_count_by_base_price("commodity_0029") == 3,
        "实际 " + str(EconomyOrderUtils.get_count_by_base_price("commodity_0029")) + " 底价 "
        + str(EconomyPriceUtils.get_goods_base_price("commodity_0029")))

    # 执照三档
    _check("执照三档：0 不能接、1 只能小单、2 小单中单都行",
        (EconomyOrderConstants.LICENSE_MAX_ACTIVE[0] == 0)
        and (EconomyOrderConstants.LICENSE_ALLOWED_TIER[1] == [EconomyOrderConstants.TIER_SMALL])
        and (EconomyOrderConstants.LICENSE_ALLOWED_TIER[2].size() == 2))
    _check("小商人要跑满 3 趟 + 1000 德里",
        EconomyOrderConstants.LICENSE_SMALL_TRIP_REQUIRED == 3 and EconomyOrderConstants.LICENSE_SMALL_FEE == 1000)
    _check("商队主要完成 5 张 + 3000 德里",
        EconomyOrderConstants.LICENSE_CARAVAN_ORDER_REQUIRED == 5 and EconomyOrderConstants.LICENSE_CARAVAN_FEE == 3000)
    _check("订单标记挂得比价牌（160）高", EconomyOrderConstants.MARKER_OFFSET_Y > EconomyConfig.PRICE_SIGN_OFFSET_Y,
        "订单 " + str(EconomyOrderConstants.MARKER_OFFSET_Y) + " 价牌 " + str(EconomyConfig.PRICE_SIGN_OFFSET_Y))

    # 存档键名和定稿一致
    _check("存档键名和定稿一致",
        EconomyOrderConstants.KEY_ORDERS == "trade_orders"
        and EconomyOrderConstants.KEY_BOARDS == "order_boards"
        and EconomyOrderConstants.KEY_LICENSE == "trade_license"
        and EconomyOrderConstants.KEY_STATS == "order_stats"
        and EconomyOrderConstants.KEY_TRIP_COUNT == "trade_trip_count")


# ------------------------------------------------------------------ 搭一个真实的大地图

func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)
    _check("玩家队伍已创建", WSData.player_data.has("team") and WSData.player_data.has("money"))

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    _check("大地图场景能加载", _scene_res != null and _scene_res is PackedScene)
    if _scene_res == null:
        return

    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame

    # 停掉世界时钟，改由测试手动推进
    _mworld.mw_clock_and_day_light_controller_node.stop()

    _shop = _mworld.goods_exchange_interface_node
    _check("杂货铺交易界面在", _shop != null)

    for _index in range(SOLDIER_COUNT):
        WSData.player_data.team.append(_make_soldier())
    WSData.refresh_wages()
    _mworld.player_team_node.refresh_team_info(true)
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    if not _hero.has("reputation_value"):
        _hero["reputation_value"] = 0

    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    _set_money(200000)
    WSData.economy_data = {}
    EconomyTrackUtils.clear_all_targets()
    EconomyOrderUtils.clear_all_orders()

    # 找有杂货铺、有特产的城市（订单只发城市之间的单）
    _city_codes = []
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if not EconomyPriceUtils.has_grocery(_code):
            continue
        if not LocationUtils.has_resolved_location_name(_code):
            continue
        if EconomyPriceUtils.get_local_specialty_uid_list(_code).is_empty():
            continue
        _city_codes.append(_code)
        if _city_codes.size() >= CITY_SAMPLE_COUNT:
            break
    _check("找到 8 座有杂货铺和特产的城市", _city_codes.size() == CITY_SAMPLE_COUNT,
        "实际 " + str(_city_codes.size()))

    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _village_code = _code
            break
    _check("找到一个村庄", _village_code != "")


func _make_soldier() -> Dictionary:
    return {
        "uid": SOLDIER_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
    }


func _set_money(_money: int) -> void:
    var _now: int = WSData.get_player_money()
    WSData.update_money(_money - _now, false)


func _pass_day(_day: int) -> void:
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


# 清空消息列表和去重状态：原版 add_message 会把「和当前显示那条一模一样」的消息吞掉，
# 不清就数不准（连着接同样一张单时，第二条「已接单」根本不会进列表）
func _clear_messages() -> void:
    GlobalMessageInterface.message_list.clear()
    GlobalMessageInterface.current_message_info = {}
    GlobalMessageInterface.counter = 0.0


func _count_messages(_keyword: String) -> int:
    var _count: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains(_keyword):
            _count += 1
    return _count


func _accum(_category: String) -> int:
    var _accum_dic: Dictionary = EconomyUtils.get_economy_data().get("accum", {})
    return int(_accum_dic.get(_category, 0))


func _set_license_tier(_tier: int) -> void:
    EconomyOrderUtils.get_license()["tier"] = _tier
    EconomyOrderUtils.get_license()["bought_day"] = EconomyOrderUtils.get_today()


func _set_completed_count(_count: int) -> void:
    EconomyOrderUtils.get_stats()["completed"] = _count


# ------------------------------------------------------------------ 2. 8 座城各生成一块板

func _test_board_generation() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()

    var _cities_with_cards: int = 0
    var _small_count: int = 0
    var _mid_count: int = 0
    var _bad_detail: String = ""

    for _code: String in _city_codes:
        var _board: Dictionary = EconomyOrderUtils.generate_board(_code)
        var _slots: Array = _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, [])
        if not _slots.is_empty():
            _cities_with_cards += 1
        _check("城市 " + _code + " 摆出的单不超过 2 张", _slots.size() <= 2, "实际 " + str(_slots.size()))

        var _used_goods: Dictionary = {}
        var _used_dest: Dictionary = {}
        var _used_ids: Dictionary = {}
        for _order: Dictionary in _slots:
            var _goods_uid: String = str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))
            var _dest_code: String = str(_order.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))
            var _count: int = int(_order.get(EconomyOrderConstants.FIELD_COUNT, 0))
            var _reward: int = int(_order.get(EconomyOrderConstants.FIELD_REWARD, 0))
            var _deposit: int = int(_order.get(EconomyOrderConstants.FIELD_DEPOSIT, 0))
            var _due_days: int = int(_order.get(EconomyOrderConstants.FIELD_DUE_DAYS, 0))
            var _travel_days: int = int(_order.get(EconomyOrderConstants.FIELD_TRAVEL_DAYS, 0))
            var _tier: String = str(_order.get(EconomyOrderConstants.FIELD_TIER, ""))

            if not EconomyPriceUtils.get_local_specialty_uid_list(_code).has(_goods_uid):
                _bad_detail += " 货不是本城特产:" + _code + "/" + _goods_uid
            if LocationUtils.get_location_type(_dest_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
                _bad_detail += " 目的城不是城市:" + _dest_code
            if not LocationUtils.has_real_grocery_price(_dest_code, _goods_uid):
                _bad_detail += " 目的城没有这货的真价格:" + _dest_code + "/" + _goods_uid
            if _count < 3 or _count > 10:
                _bad_detail += " 件数不在 3~10:" + str(_count)
            if _reward <= 0 or _reward > EconomyOrderConstants.REWARD_CAP:
                _bad_detail += " 赏金越界:" + str(_reward)
            if _deposit < EconomyOrderConstants.DEPOSIT_MIN:
                _bad_detail += " 押金低于下限:" + str(_deposit)
            if _due_days < EconomyOrderConstants.DUE_DAYS_MIN or _due_days > EconomyOrderConstants.DUE_DAYS_MAX:
                _bad_detail += " 期限越界:" + str(_due_days)

            if _tier == EconomyOrderConstants.TIER_SMALL:
                _small_count += 1
                if _count > EconomyOrderConstants.SMALL_MAX_COUNT:
                    _bad_detail += " 小单件数超过 6:" + str(_count)
                if _travel_days > EconomyOrderConstants.SMALL_MAX_TRAVEL_DAYS:
                    _bad_detail += " 小单路程超过 3 天:" + str(_travel_days)
            elif _tier == EconomyOrderConstants.TIER_MID:
                _mid_count += 1
                if _travel_days < EconomyOrderConstants.MID_MIN_TRAVEL_DAYS:
                    _bad_detail += " 中单路程不足 2 天:" + str(_travel_days)
            else:
                _bad_detail += " 档位不对:" + _tier

            if _used_goods.has(_goods_uid):
                _bad_detail += " 同一轮两张单货相同:" + _goods_uid
            if _used_dest.has(_dest_code):
                _bad_detail += " 同一轮两张单目的城相同:" + _dest_code
            var _order_id_now: String = str(_order.get(EconomyOrderConstants.FIELD_ID, ""))
            if _used_ids.has(_order_id_now):
                _bad_detail += " 同一轮两张单 id 撞了:" + _order_id_now
            _used_ids[_order_id_now] = true
            _used_goods[_goods_uid] = true
            _used_dest[_dest_code] = true

            print("  [订单] ", _code, " → ", _dest_code, " ", _count, " 件 ", _goods_uid,
                "（", _tier, "，路程 ", _travel_days, " 天，赏金 ", _reward, "，押金 ", _deposit, "，期限 ", _due_days, " 天）")

    _check("8 座城的单：货是本城特产、目的城是有真价格的城市、件数 3~10、赏金押金期限都在范围内、同一轮货和城都不同",
        _bad_detail == "", _bad_detail)
    # 加了保本门槛之后不保证每座城都有单：没有一张不亏的货的城就空板（走现成的「这阵子没新订单」）
    _check("8 座城里至少 5 座能摆出订单", _cities_with_cards >= 5,
        "实际 " + str(_cities_with_cards) + " 座")
    print("  [订单] 8 座城里 ", _cities_with_cards, " 座摆出了单：小单 ", _small_count, " 张，中单 ", _mid_count, " 张")

    # 村庄和城堡不发单
    var _village_board: Dictionary = EconomyOrderUtils.generate_board(_village_code)
    _check("村庄不摆订单", _village_board.is_empty(), str(_village_board))
    _check("村庄不算订单据点", not EconomyOrderUtils.is_order_location(_village_code))
    _check("城市算订单据点", EconomyOrderUtils.is_order_location(_city_codes[0]))


# ------------------------------------------------------------------ 2b. 9 座城的覆盖（门槛之后哪座空板）

# 开局状态下把 9 座订单城都摆一遍：有候选的城一定摆得出单，空板的城把「为什么空」打出来。
# 加了保本门槛之后，个别城这一轮可能一张单都摆不出来（走现成的「这阵子没新订单」）。
func _test_board_coverage() -> void :
    EconomyOrderUtils.clear_all_orders()
    WSData.system_counter = 0.0
    var _city_list: Array = EconomyOrderUtils.get_order_location_code_list()
    var _empty: Array = []
    var _cards: int = 0
    var _invariant_bad: String = ""
    for _code: String in _city_list:
        var _board: Dictionary = EconomyOrderUtils.generate_board(_code)
        var _slots: Array = _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, [])
        var _candidates: Array = EconomyOrderUtils.get_candidate_list(_code)
        _cards += _slots.size()
        if _candidates.is_empty() != _slots.is_empty():
            _invariant_bad += " " + _code
        if not _slots.is_empty():
            continue
        _empty.append(_code)
        print("  [覆盖] 空板 ", _code, " ", LocationUtils.get_location_name_by_location_code(_code),
            "：本城特产里没有一张能保本的货")
        for _goods: String in EconomyPriceUtils.get_local_specialty_uid_list(_code):
            if EconomyIntelConstants.INTEL_EXCLUDED_GOODS_UID_LIST.has(_goods):
                continue
            var _dest_list: Array = EconomyPriceUtils.get_best_sell_location_list(_code, _goods, 1)
            if _dest_list.is_empty():
                print("    ", _goods, "：没有销路")
                continue
            var _dest: String = str(_dest_list[0].get("location_code", ""))
            var _buy: int = EconomyOrderUtils.get_buy_unit_price(_code, _goods)
            var _sell: int = EconomyOrderUtils.get_sell_unit_price(_dest, _goods)
            print("    ", _goods, " → ", _dest, " 买 ", _buy, " 卖 ", _sell, " 比值 ",
                snappedf(float(_sell) / float(maxi(_buy, 1)), 0.001), "（门槛 1.1）")
    print("  [覆盖] ", _city_list.size(), " 座订单城共 ", _cards, " 张单，空板 ", _empty.size(), " 座：", _empty)
    _check("有候选的城都摆得出单、空板的城都是真没候选", _invariant_bad == "", _invariant_bad)


# ------------------------------------------------------------------ 3. 每城每 10 天一轮

func _test_board_round() -> void :
    EconomyOrderUtils.clear_all_orders()
    WSData.system_counter = 0.0
    var _code: String = _city_codes[0]
    var _board: Dictionary = EconomyOrderUtils.generate_board(_code)
    var _ids_before: Array = _slot_ids(_board)

    WSData.system_counter = 5.0
    var _board_same: Dictionary = EconomyOrderUtils.get_board(_code)
    _check("10 天之内同一座城的单不变", _slot_ids(_board_same) == _ids_before,
        str(_slot_ids(_board_same)) + " vs " + str(_ids_before))

    WSData.system_counter = 10.0
    var _board_next: Dictionary = EconomyOrderUtils.get_board(_code)
    _check("满 10 天换下一轮（round_day 更新到今天）",
        int(_board_next.get(EconomyOrderConstants.BOARD_FIELD_ROUND_DAY, -1)) == 10,
        "实际 " + str(_board_next.get(EconomyOrderConstants.BOARD_FIELD_ROUND_DAY, -1)))
    WSData.system_counter = 0.0


func _slot_ids(_board: Dictionary) -> Array:
    var _result: Array = []
    for _order: Dictionary in _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, []):
        _result.append(str(_order.get(EconomyOrderConstants.FIELD_ID, "")))
    return _result


# ------------------------------------------------------------------ 4. 没执照接不了单

func _test_license_gate() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0
    _set_money(200000)

    var _found: Dictionary = _find_slot_of_tier(EconomyOrderConstants.TIER_SMALL)
    _check("找到一张小单", not _found.is_empty(), str(_found))
    if _found.is_empty():
        return

    _check("行脚商（0 档）接小单的原因是「要执照」",
        EconomyOrderUtils.get_accept_block_reason(_found["order"]) == "license",
        "实际 " + EconomyOrderUtils.get_accept_block_reason(_found["order"]))
    var _money_before: int = WSData.get_player_money()
    var _result: Dictionary = EconomyOrderUtils.accept_order(str(_found["city"]), str(_found["order"].get(EconomyOrderConstants.FIELD_ID, "")))
    _check("没执照接单失败", not bool(_result.get("ok", false)))
    _check("没执照接单失败的原因是要执照", str(_result.get("reason", "")) == "license", str(_result.get("reason", "")))
    _check("没执照接单不扣钱", WSData.get_player_money() == _money_before)
    _check("没执照接单不进行中的订单", EconomyOrderUtils.get_active_order_count() == 0)


# ------------------------------------------------------------------ 5. 领小商人执照

func _test_buy_license() -> void :
    EconomyOrderUtils.clear_all_orders()
    WSData.system_counter = 0.0
    _set_money(200000)

    _check("开局是行脚商", EconomyOrderUtils.get_license_tier() == 0)
    _check("一趟都没跑：领不了执照", not EconomyOrderUtils.can_buy_license())
    var _conditions: Array = EconomyOrderUtils.get_license_condition_list()
    _check("执照条上写着两行条件（跑满 3 趟 / 交 1000 德里）", _conditions.size() == 2, str(_conditions))
    _check("条件行是「跑满 3 趟行商（0/3）」",
        str(_conditions[0].get("text", "")).contains("跑满 3 趟行商（0/3）"), str(_conditions[0].get("text", "")))
    _check("条件行是「交 1000 德里」",
        str(_conditions[1].get("text", "")).contains("交 1000 德里"), str(_conditions[1].get("text", "")))

    # 跑满 3 趟（真实接口：一趟行商结算时加一）
    for _index in range(3):
        EconomyOrderUtils.on_trip_settled()
    _check("跑满 3 趟后趟数记到 3", EconomyOrderUtils.get_trip_count() == 3, str(EconomyOrderUtils.get_trip_count()))
    _check("跑满 3 趟且有钱：能领执照", EconomyOrderUtils.can_buy_license())

    # 钱不够时领不了
    _set_money(500)
    _check("钱不够时领不了执照", not EconomyOrderUtils.can_buy_license())
    var _fail_result: Dictionary = EconomyOrderUtils.buy_license()
    _check("钱不够时领执照失败", not bool(_fail_result.get("ok", false)), str(_fail_result))
    _check("钱不够时没升档", EconomyOrderUtils.get_license_tier() == 0)

    # 钱够了领执照：扣 1000、升到小商人、记「其他支出」、屏幕中央一句大字
    _set_money(200000)
    var _spend_before: int = _accum(EconomyConstants.CATEGORY_OTHER_SPEND)
    var _money_before: int = WSData.get_player_money()
    var _result: Dictionary = EconomyOrderUtils.buy_license()
    _check("领小商人执照成功", bool(_result.get("ok", false)), str(_result))
    _check("领执照扣了 1000 德里", WSData.get_player_money() == _money_before - 1000,
        "领前 " + str(_money_before) + " 领后 " + str(WSData.get_player_money()))
    _check("领执照记进「其他支出」", _accum(EconomyConstants.CATEGORY_OTHER_SPEND) == _spend_before + 1000)
    _check("领完是小商人", EconomyOrderUtils.get_license_tier() == 1)
    _check("屏幕中央报了「你现在是小商人了」",
        str(GlobalMessageInterface.center_message_interface_node.content_node.text) == EconomyOrderTextConstants.LICENSE_UP_SMALL,
        str(GlobalMessageInterface.center_message_interface_node.content_node.text))
    _check("已经是最高档以外：还能再升", EconomyOrderUtils.get_next_license_tier() == 2)


# ------------------------------------------------------------------ 6. 接单：扣押金、追踪目标、下板

func _test_accept_and_track() -> void :
    await _prepare_accepted_small_order()


# 接一张小单（后面几节都用它），返回 {} 表示没接成
func _prepare_accepted_small_order() -> Dictionary:
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0
    _set_money(200000)
    EconomyOrderUtils.on_trip_settled()
    EconomyOrderUtils.on_trip_settled()
    EconomyOrderUtils.on_trip_settled()
    EconomyOrderUtils.buy_license()

    var _found: Dictionary = _find_slot_of_tier(EconomyOrderConstants.TIER_SMALL)
    _check("小商人能接小单：找到一张小单", not _found.is_empty(), str(_found))
    if _found.is_empty():
        return {}

    var _city: String = str(_found["city"])
    var _slot: Dictionary = _found["order"]
    var _order_id: String = str(_slot.get(EconomyOrderConstants.FIELD_ID, ""))
    var _deposit: int = int(_slot.get(EconomyOrderConstants.FIELD_DEPOSIT, 0))
    var _reward: int = int(_slot.get(EconomyOrderConstants.FIELD_REWARD, 0))
    var _count: int = int(_slot.get(EconomyOrderConstants.FIELD_COUNT, 0))
    var _goods_uid: String = str(_slot.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))
    var _dest_code: String = str(_slot.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))

    _check("小商人接小单不再提示要执照",
        EconomyOrderUtils.get_accept_block_reason(_slot) == "",
        "实际 " + EconomyOrderUtils.get_accept_block_reason(_slot))

    var _money_before: int = WSData.get_player_money()
    var _spend_before: int = _accum(EconomyConstants.CATEGORY_OTHER_SPEND)
    _clear_messages()
    var _result: Dictionary = EconomyOrderUtils.accept_order(_city, _order_id)
    _check("接单成功", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    if not bool(_result.get("ok", false)):
        return {}

    var _order: Dictionary = _result.get("order", {})
    _check("接单扣了押金 " + str(_deposit) + " 德里", WSData.get_player_money() == _money_before - _deposit,
        "接前 " + str(_money_before) + " 接后 " + str(WSData.get_player_money()))
    _check("押金记进「其他支出」", _accum(EconomyConstants.CATEGORY_OTHER_SPEND) == _spend_before + _deposit)
    _check("订单状态是进行中",
        str(_order.get(EconomyOrderConstants.FIELD_STATUS, "")) == EconomyOrderConstants.STATUS_ACTIVE)
    _check("订单记着在哪个城接的", str(_order.get(EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE, "")) == _city)
    _check("订单已卖件数是 0", int(_order.get(EconomyOrderConstants.FIELD_SOLD, -1)) == 0)
    _check("订单到期日 = 今天 + 这张单给的天数",
        int(_order.get(EconomyOrderConstants.FIELD_DUE_DAY, -1))
        == int(_order.get(EconomyOrderConstants.FIELD_DUE_DAYS, -2)),
        "到期 " + str(_order.get(EconomyOrderConstants.FIELD_DUE_DAY, -1))
        + " 天数 " + str(_order.get(EconomyOrderConstants.FIELD_DUE_DAYS, -2)))
    var _board_after: Dictionary = EconomyOrderUtils.get_board(_city)
    _check("接完这一张后板上少了一张",
        not _slot_ids(_board_after).has(_order_id),
        "id " + _order_id + " 板上 " + str(_slot_ids(_board_after))
        + " round_day " + str(_board_after.get(EconomyOrderConstants.BOARD_FIELD_ROUND_DAY, -1))
        + " today " + str(EconomyOrderUtils.get_today()))

    # 追踪目标
    var _track_id: String = str(_order.get(EconomyOrderConstants.FIELD_TRACK_ID, ""))
    _check("接单加了一条追踪目标", _track_id != "" and EconomyTrackUtils.has_target(_track_id))
    var _target: Dictionary = EconomyTrackUtils.get_target(_track_id)
    _check("追踪目标是订单类型",
        str(_target.get(EconomyTrackConstants.FIELD_TYPE, "")) == EconomyTrackConstants.TYPE_ORDER)
    _check("追踪目标写在目的城", str(_target.get(EconomyTrackConstants.FIELD_LOCATION_CODE, "")) == _dest_code)
    _check("追踪目标写「卖 N 件货」",
        str(_target.get(EconomyTrackConstants.FIELD_TITLE, ""))
        == EconomyOrderTextConstants.TRACK_TITLE.format([_count, EconomyPriceUtils.get_goods_name(_goods_uid)]),
        str(_target.get(EconomyTrackConstants.FIELD_TITLE, "")))
    _check("追踪面板那一行带目的城、卖几件、期限",
        EconomyTrackUtils.get_row_text(_target).contains(
            LocationUtils.get_location_name_by_location_code(_dest_code)
        ) and EconomyTrackUtils.get_row_text(_target).contains("卖 " + str(_count) + " 件"),
        EconomyTrackUtils.get_row_text(_target))
    _check("接单只发一条「已接单」消息", _count_messages("已接单") == 1,
        "实际 " + str(_count_messages("已接单")))

    return {
        "city": _city, "order": _order, "order_id": _order_id,
        "goods_uid": _goods_uid, "dest_code": _dest_code, "count": _count,
        "reward": _reward, "deposit": _deposit, "track_id": _track_id,
    }


# 在所有城的板上找一张指定档位的单
func _find_slot_of_tier(_tier: String) -> Dictionary:
    for _code: String in _city_codes:
        var _board: Dictionary = EconomyOrderUtils.get_board(_code)
        for _slot: Dictionary in _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, []):
            if str(_slot.get(EconomyOrderConstants.FIELD_TIER, "")) == _tier:
                return {"city": _code, "order": _slot}
    # 换一轮再看看
    for _code: String in _city_codes:
        var _board: Dictionary = EconomyOrderUtils.generate_board(_code)
        for _slot: Dictionary in _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, []):
            if str(_slot.get(EconomyOrderConstants.FIELD_TIER, "")) == _tier:
                return {"city": _code, "order": _slot}
    return {}


# ------------------------------------------------------------------ 7. 卖够件数交差（走真实杂货铺）

func _test_sell_completes() -> void :
    var _accepted: Dictionary = await _prepare_accepted_small_order()
    if _accepted.is_empty():
        return

    var _city: String = str(_accepted["city"])
    var _dest_code: String = str(_accepted["dest_code"])
    var _goods_uid: String = str(_accepted["goods_uid"])
    var _count: int = int(_accepted["count"])
    var _reward: int = int(_accepted["reward"])
    var _deposit: int = int(_accepted["deposit"])
    var _track_id: String = str(_accepted["track_id"])
    var _order_id: String = str(_accepted["order_id"])

    _set_money(200000)

    # 在起点的杂货铺按原版价买够件数
    var _bought: bool = _buy_goods(_city, _goods_uid, _count)
    _check("在 " + _city + " 按原版价买到 " + str(_count) + " 件", _bought)
    if not _bought:
        return
    _check("背包里有了这 " + str(_count) + " 件货", _bag_count(_goods_uid) >= _count,
        "实际 " + str(_bag_count(_goods_uid)))

    # 到目的城卖：先卖一半，看进度；再卖完，交差
    var _half: int = maxi(_count / 2, 1)
    var _sold_ok: bool = _sell_goods(_dest_code, _goods_uid, _half)
    _check("在目的城卖掉 " + str(_half) + " 件", _sold_ok)
    var _order_mid: Dictionary = EconomyOrderUtils.get_order_by_id(_order_id)
    _check("卖了一半：订单还在进行中",
        str(_order_mid.get(EconomyOrderConstants.FIELD_STATUS, "")) == EconomyOrderConstants.STATUS_ACTIVE)
    _check("卖了一半：已卖件数记到 " + str(_half),
        int(_order_mid.get(EconomyOrderConstants.FIELD_SOLD, -1)) == _half,
        "实际 " + str(_order_mid.get(EconomyOrderConstants.FIELD_SOLD, -1)))
    _check("卖了一半：发了进度消息", _count_messages("已卖 " + str(_half) + "/") >= 1)

    var _money_before_done: int = WSData.get_player_money()
    var _income_before: int = _accum(EconomyConstants.CATEGORY_OTHER_INCOME)
    var _completed_before: int = EconomyOrderUtils.get_completed_count()
    var _done_msg_before: int = _count_messages("订单完成")
    var _sold_rest: bool = _sell_goods(_dest_code, _goods_uid, _count - _half)
    _check("在目的城卖掉剩下的 " + str(_count - _half) + " 件", _sold_rest)
    # 卖货的钱照原版算、照原版压价，订单一分钱不补；赏金和押金另外加上去
    var _sell_income: int = _last_trade_gain

    var _order_done: Dictionary = EconomyOrderUtils.get_order_by_id(_order_id)
    _check("卖够件数：订单完成",
        str(_order_done.get(EconomyOrderConstants.FIELD_STATUS, "")) == EconomyOrderConstants.STATUS_DONE,
        str(_order_done.get(EconomyOrderConstants.FIELD_STATUS, "")))
    _check("卖够件数：赏金 + 押金一起进钱包（卖货的钱另算）",
        WSData.get_player_money() == _money_before_done + _sell_income + _reward + _deposit,
        "钱 " + str(WSData.get_player_money()) + " 应得 "
        + str(_money_before_done + _sell_income + _reward + _deposit)
        + "（卖货 " + str(_sell_income) + " 赏金 " + str(_reward) + " 押金 " + str(_deposit) + "）")
    _check("赏金和押金记进「其他收入」",
        _accum(EconomyConstants.CATEGORY_OTHER_INCOME) == _income_before + _reward + _deposit)
    _check("完成张数 +1", EconomyOrderUtils.get_completed_count() == _completed_before + 1,
        "前 " + str(_completed_before) + " 后 " + str(EconomyOrderUtils.get_completed_count()))
    _check("追踪目标标成已完成",
        str(EconomyTrackUtils.get_target(_track_id).get(EconomyTrackConstants.FIELD_STATUS, ""))
        == EconomyTrackConstants.STATUS_DONE)
    _check("发了「订单完成」消息", _count_messages("订单完成") == _done_msg_before + 1,
        "前 " + str(_done_msg_before) + " 后 " + str(_count_messages("订单完成")))
    print("  [订单] 完成：赏金 ", _reward, " 押金 ", _deposit, "，赏金是预计卖得的 15%")

    # 交差之后这条目标不再占追踪面板
    _mworld._econ_track_panel_node.refresh()
    _check("完成后追踪面板不再显示这条", _mworld._econ_track_panel_node.get_row_count() == 0,
        "实际 " + str(_mworld._econ_track_panel_node.get_row_count()))


# 在 _code 的杂货铺按原版价买 _count 件（真实界面 + 真实 _save()）
func _buy_goods(_code: String, _uid: String, _count: int) -> bool:
    _ensure_shelf(_code, _uid, _count + 5)
    _open_grocery_at(_code)
    var _box: GoodsBox = _find_shelf_box(_uid)
    if _box == null:
        return false
    var _item: Dictionary = _box.get_item_json()
    _shop.right_goods_list_interface_node.subtract(_item, _count)
    _shop.left_goods_list_interface_node.add(_item, _count)
    _shop._maybe_refresh_commodity_price(_uid)
    _shop._maybe_compute_price_and_update_node()
    return _shop._save()


# 在 _code 的杂货铺卖掉 _count 件（真实界面 + 真实 _save()，订单钩子就在 _save() 里）
func _sell_goods(_code: String, _uid: String, _count: int) -> bool:
    WSLocationData.save_shop_money(_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY, 500000)
    _open_grocery_at(_code)
    var _box: GoodsBox = _find_left_box(_uid)
    if _box == null:
        return false
    var _item: Dictionary = _box.get_item_json()
    _shop.left_goods_list_interface_node.subtract(_item, _count)
    _shop.right_goods_list_interface_node.add(_item, _count)
    _shop._maybe_refresh_commodity_price(_uid)
    _shop._maybe_compute_price_and_update_node()
    _last_trade_gain = _shop.change_money
    return _shop._save()


func _open_grocery_at(_code: String) -> void :
    GlobalTempData.set_current_location_code(_code)
    LocationUtils.handle_refresh_goods_and_money(WSLocationData.get_city_data(_code))
    _shop.init_location_shop(_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    _shop.cshow()


# 货架上备够件数（测试准备：原版货架按特产随机生成，件数不一定够一张单）
func _ensure_shelf(_code: String, _uid: String, _count: int) -> void:
    var _city: Dictionary = WSLocationData.get_city_data(_code)
    var _shelf = _city.get("goods_grocery", [])
    if not (_shelf is Array):
        _shelf = []
        _city["goods_grocery"] = _shelf
    for _row in _shelf:
        if not (_row is Dictionary):
            continue
        var _item = _row.get("item", {})
        if _item is Dictionary and str(_item.get("uid", "")) == _uid:
            _row["count"] = maxi(int(_row.get("count", 0)), _count)
            return
    _shelf.append({"item": {"uid": _uid}, "count": _count})


# 货架上某种货现在有几件（读）/ 改回几件（写）：锁赏金的用例要临时改货架价，改完得还原
func _shelf_count(_code: String, _uid: String) -> int:
    var _city: Dictionary = WSLocationData.get_city_data(_code)
    var _shelf = _city.get("goods_grocery", [])
    if not (_shelf is Array):
        return 0
    for _row in _shelf:
        if not (_row is Dictionary):
            continue
        var _item = _row.get("item", {})
        if _item is Dictionary and str(_item.get("uid", "")) == _uid:
            return int(_row.get("count", 0))
    return 0


func _set_shelf_count(_code: String, _uid: String, _count: int) -> void:
    var _city: Dictionary = WSLocationData.get_city_data(_code)
    var _shelf = _city.get("goods_grocery", [])
    if not (_shelf is Array):
        return
    for _row in _shelf:
        if not (_row is Dictionary):
            continue
        var _item = _row.get("item", {})
        if _item is Dictionary and str(_item.get("uid", "")) == _uid:
            _row["count"] = maxi(_count, 0)
            return


func _find_shelf_box(_uid: String) -> GoodsBox:
    for _node in _shop.right_goods_list_interface_node.grid_container_node.get_children():
        if _node.is_queued_for_deletion():
            continue
        if str(_node.item_json.get("uid", "")) == _uid:
            return _node
    return null


func _find_left_box(_uid: String) -> GoodsBox:
    for _node in _shop.left_goods_list_interface_node.grid_container_node.get_children():
        if _node.is_queued_for_deletion():
            continue
        if str(_node.item_json.get("uid", "")) == _uid:
            return _node
    return null


func _bag_count(_uid: String) -> int:
    var _count: int = 0
    for _json in WSData.get_player_goods():
        if not (_json is Dictionary):
            continue
        var _item = _json.get("item")
        if not (_item is Dictionary):
            continue
        if str(_item.get("uid", "")) == _uid:
            _count += int(_json.get("count", 0))
    return _count


# ------------------------------------------------------------------ 8. 一趟卖货同时够两张同货订单

func _test_two_orders_same_goods() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0
    _set_money(200000)

    var _dest_code: String = _city_codes[1]
    var _goods_uid: String = EconomyPriceUtils.get_local_specialty_uid_list(_city_codes[0])[0]
    var _reward: int = 100
    var _deposit: int = 20
    for _index in range(2):
        EconomyOrderUtils.get_order_list().append({
            EconomyOrderConstants.FIELD_ID: "ord_test_same_" + str(_index),
            EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE: _city_codes[0],
            EconomyOrderConstants.FIELD_GOODS_UID: _goods_uid,
            EconomyOrderConstants.FIELD_DEST_LOCATION_CODE: _dest_code,
            EconomyOrderConstants.FIELD_COUNT: 1,
            EconomyOrderConstants.FIELD_SOLD: 0,
            EconomyOrderConstants.FIELD_REWARD: _reward,
            EconomyOrderConstants.FIELD_DEPOSIT: _deposit,
            EconomyOrderConstants.FIELD_TIER: EconomyOrderConstants.TIER_SMALL,
            EconomyOrderConstants.FIELD_STATUS: EconomyOrderConstants.STATUS_ACTIVE,
            EconomyOrderConstants.FIELD_ACCEPTED_DAY: 0,
            EconomyOrderConstants.FIELD_DUE_DAY: 30,
            EconomyOrderConstants.FIELD_DUE_DAYS: 30,
            EconomyOrderConstants.FIELD_TRAVEL_DAYS: 1,
            EconomyOrderConstants.FIELD_TRACK_ID: "",
        })

    var _money_before: int = WSData.get_player_money()
    EconomyOrderUtils.on_goods_sold(_dest_code, {_goods_uid: 2}, {_goods_uid: 0}, {})
    _check("一趟卖够两张同货订单：两张都完成",
        EconomyOrderUtils.get_active_order_count() == 0, str(EconomyOrderUtils.get_active_order_count()))
    _check("两张一起交差，赏金和押金各给两份",
        WSData.get_player_money() == _money_before + (_reward + _deposit) * 2,
        "实际 " + str(WSData.get_player_money() - _money_before))

    # 同一笔里既买又卖同一种货：件数差会少算，钩子按「买前 − 买后 + 这一笔从货架买的」还原
    EconomyOrderUtils.clear_all_orders()
    EconomyOrderUtils.get_order_list().append({
        EconomyOrderConstants.FIELD_ID: "ord_test_mix",
        EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE: _city_codes[0],
        EconomyOrderConstants.FIELD_GOODS_UID: _goods_uid,
        EconomyOrderConstants.FIELD_DEST_LOCATION_CODE: _dest_code,
        EconomyOrderConstants.FIELD_COUNT: 3,
        EconomyOrderConstants.FIELD_SOLD: 0,
        EconomyOrderConstants.FIELD_REWARD: _reward,
        EconomyOrderConstants.FIELD_DEPOSIT: _deposit,
        EconomyOrderConstants.FIELD_TIER: EconomyOrderConstants.TIER_SMALL,
        EconomyOrderConstants.FIELD_STATUS: EconomyOrderConstants.STATUS_ACTIVE,
        EconomyOrderConstants.FIELD_ACCEPTED_DAY: 0,
        EconomyOrderConstants.FIELD_DUE_DAY: 30,
        EconomyOrderConstants.FIELD_DUE_DAYS: 30,
        EconomyOrderConstants.FIELD_TRAVEL_DAYS: 1,
        EconomyOrderConstants.FIELD_TRACK_ID: "",
    })
    # 买前 2 件、买后 1 件、这一笔从货架买了 2 件 → 实际卖出 3 件
    EconomyOrderUtils.on_goods_sold(_dest_code, {_goods_uid: 2}, {_goods_uid: 1}, {_goods_uid: {"count": 2, "cost": 100}})
    _check("同一笔里既买又卖：件数按「买前 − 买后 + 货架买入」还原，卖够 3 件就交差",
        str(EconomyOrderUtils.get_order_by_id("ord_test_mix").get(EconomyOrderConstants.FIELD_STATUS, ""))
        == EconomyOrderConstants.STATUS_DONE,
        str(EconomyOrderUtils.get_order_by_id("ord_test_mix").get(EconomyOrderConstants.FIELD_SOLD, -1)))


# 同一笔里既买又卖同款货：走真实杂货铺 _save() 钩子，不用手写字典
# 背包带 N 件到目的城，同一笔里从货架买 1 件、卖掉背包里那 N 件：
# 「买前 − 买后」只能算到 N−1，钩子靠「这一笔从货架买了几件」补回 N，订单才够数
func _test_mixed_buy_and_sell_real_shop() -> void :
    var _accepted: Dictionary = await _prepare_accepted_small_order()
    if _accepted.is_empty():
        return

    var _city: String = str(_accepted["city"])
    var _dest_code: String = str(_accepted["dest_code"])
    var _goods_uid: String = str(_accepted["goods_uid"])
    var _count: int = int(_accepted["count"])
    var _order_id: String = str(_accepted["order_id"])
    _set_money(200000)

    var _bought: bool = _buy_goods(_city, _goods_uid, _count)
    _check("既买又卖：先在起点买够 " + str(_count) + " 件", _bought and _bag_count(_goods_uid) >= _count,
        "背包 " + str(_bag_count(_goods_uid)))
    if not _bought or _bag_count(_goods_uid) < _count:
        return

    # 目的城：货架备 3 件（只买 1 件），左栏里应该有背包带来的那几件
    _ensure_shelf(_dest_code, _goods_uid, 3)
    WSLocationData.save_shop_money(_dest_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY, 500000)
    _open_grocery_at(_dest_code)
    var _shelf_box: GoodsBox = _find_shelf_box(_goods_uid)
    var _bag_box: GoodsBox = _find_left_box_by_origin(_goods_uid, GoodsConstants.GOODS_ORIGIN_ENUM.LEFT_GOODS)
    _check("既买又卖：目的城货架上有这件货", _shelf_box != null)
    _check("既买又卖：左栏里有背包带来的那件货", _bag_box != null)
    if _shelf_box == null or _bag_box == null:
        return

    var _bag_before: int = _bag_count(_goods_uid)
    # 同一笔：买 1 件进货架 → 左栏，再把背包里那 N 件卖出去
    var _shelf_item: Dictionary = _shelf_box.get_item_json()
    _shop.right_goods_list_interface_node.subtract(_shelf_item, 1)
    _shop.left_goods_list_interface_node.add(_shelf_item, 1)
    var _bag_item: Dictionary = _bag_box.get_item_json()
    _shop.left_goods_list_interface_node.subtract(_bag_item, _count)
    _shop.right_goods_list_interface_node.add(_bag_item, _count)
    _shop._maybe_refresh_commodity_price(_goods_uid)
    _shop._maybe_compute_price_and_update_node()

    var _saved: bool = _shop._save()
    _check("既买又卖：真实杂货铺 _save() 成功", _saved)
    _check("既买又卖：背包件数 = 买前 − 卖出 + 买入 1 件",
        _bag_count(_goods_uid) == _bag_before - _count + 1,
        "买前 " + str(_bag_before) + " 买后 " + str(_bag_count(_goods_uid)))
    var _done: Dictionary = EconomyOrderUtils.get_order_by_id(_order_id)
    _check("既买又卖：已卖件数算到 " + str(_count) + " 件（不是少算一件的 " + str(_count - 1) + " 件）",
        int(_done.get(EconomyOrderConstants.FIELD_SOLD, -1)) == _count,
        "实际 " + str(_done.get(EconomyOrderConstants.FIELD_SOLD, -1)))
    _check("既买又卖：订单交差",
        str(_done.get(EconomyOrderConstants.FIELD_STATUS, "")) == EconomyOrderConstants.STATUS_DONE,
        str(_done.get(EconomyOrderConstants.FIELD_STATUS, "")))


# 左栏里指定来源（背包 / 货架）的那一格。同一款货会分两行：背包带的、这一笔从货架买的
func _find_left_box_by_origin(_uid: String, _origin: int) -> GoodsBox:
    for _node in _shop.left_goods_list_interface_node.grid_container_node.get_children():
        if _node.is_queued_for_deletion():
            continue
        if str(_node.item_json.get("uid", "")) != _uid:
            continue
        if int(_node.item_json.get("origin", GoodsConstants.GOODS_ORIGIN_ENUM.LEFT_GOODS)) == _origin:
            return _node
    return null


# ------------------------------------------------------------------ 8b. 追踪详情里的天数每天跟着走

# 详情里的天数是接单那一刻算的，之后不刷新就会停在接单那天，和同一行的「期限 N 天」对不上
func _test_track_detail_refreshes_daily() -> void :
    var _accepted: Dictionary = await _prepare_accepted_small_order()
    if _accepted.is_empty():
        return

    var _track_id: String = str(_accepted["track_id"])
    var _order_id: String = str(_accepted["order_id"])
    var _due_days: int = int(
        EconomyOrderUtils.get_order_by_id(_order_id).get(EconomyOrderConstants.FIELD_DUE_DAYS, 0)
    )
    var _detail_day0: String = str(
        EconomyTrackUtils.get_target(_track_id).get(EconomyTrackConstants.FIELD_DETAIL, "")
    )
    _check("追踪详情写着「期限：」", _detail_day0.contains("期限："), _detail_day0)
    _check("接单当天详情写期限 " + str(_due_days) + " 天",
        _detail_day0.contains("期限：" + str(_due_days) + " 天"), _detail_day0)

    # 过 2 天走一次每日链：详情里的天数要跟着少 2，和面板那一行对得上
    WSData.system_counter = 2.0
    EconomyTrackUtils.on_day_pass()
    var _target: Dictionary = EconomyTrackUtils.get_target(_track_id)
    var _detail_day2: String = str(_target.get(EconomyTrackConstants.FIELD_DETAIL, ""))
    var _left: int = _due_days - 2
    _check("过了 2 天详情改成期限 " + str(_left) + " 天",
        _detail_day2.contains("期限：" + str(_left) + " 天"), _detail_day2)
    _check("详情里的天数和追踪面板那一行一致",
        EconomyTrackUtils.get_row_text(_target).contains("期限 " + str(_left) + " 天"),
        EconomyTrackUtils.get_row_text(_target) + " / " + _detail_day2)
    _check("每日刷新没把订单改坏（还是进行中）",
        str(EconomyOrderUtils.get_order_by_id(_order_id).get(EconomyOrderConstants.FIELD_STATUS, ""))
        == EconomyOrderConstants.STATUS_ACTIVE)
    WSData.system_counter = 0.0


# ------------------------------------------------------------------ 9. 商队主：中单、同时两张

func _test_caravan_tier_and_limit() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0
    _set_money(200000)
    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)
    _set_completed_count(0)

    var _mid: Dictionary = _find_slot_of_tier(EconomyOrderConstants.TIER_MID)
    _check("找到一张中单", not _mid.is_empty(), str(_mid))
    if _mid.is_empty():
        return
    _check("小商人接中单的原因是「要执照」",
        EconomyOrderUtils.get_accept_block_reason(_mid["order"]) == "license",
        EconomyOrderUtils.get_accept_block_reason(_mid["order"]))

    # 完成 5 张 + 3000 德里 → 商队主
    _check("只完成 0 张时升不了商队主", not EconomyOrderUtils.can_buy_license())
    _set_completed_count(EconomyOrderConstants.LICENSE_CARAVAN_ORDER_REQUIRED)
    _check("完成 5 张且有钱：能升商队主", EconomyOrderUtils.can_buy_license())
    var _money_before: int = WSData.get_player_money()
    var _result: Dictionary = EconomyOrderUtils.buy_license()
    _check("升到商队主成功", bool(_result.get("ok", false)), str(_result))
    _check("升商队主扣了 3000 德里", WSData.get_player_money() == _money_before - 3000,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()))
    _check("现在是商队主", EconomyOrderUtils.get_license_tier() == 2)
    _check("商队主能接中单", EconomyOrderUtils.get_accept_block_reason(_mid["order"]) == "",
        EconomyOrderUtils.get_accept_block_reason(_mid["order"]))

    # 同时最多两张
    var _accept_mid: Dictionary = EconomyOrderUtils.accept_order(str(_mid["city"]), str(_mid["order"].get(EconomyOrderConstants.FIELD_ID, "")))
    _check("商队主接了第一张（中单）", bool(_accept_mid.get("ok", false)), str(_accept_mid.get("reason", "")))
    var _small: Dictionary = _find_slot_of_tier(EconomyOrderConstants.TIER_SMALL)
    if not _small.is_empty():
        var _accept_small: Dictionary = EconomyOrderUtils.accept_order(str(_small["city"]), str(_small["order"].get(EconomyOrderConstants.FIELD_ID, "")))
        _check("商队主接了第二张（小单）", bool(_accept_small.get("ok", false)), str(_accept_small.get("reason", "")))
    _check("商队主同时进行中的订单是 2 张", EconomyOrderUtils.get_active_order_count() == 2,
        str(EconomyOrderUtils.get_active_order_count()))

    var _third: Dictionary = _find_slot_of_tier(EconomyOrderConstants.TIER_SMALL)
    if not _third.is_empty():
        _check("接满两张后第三张的原因是「接满了」",
            EconomyOrderUtils.get_accept_block_reason(_third["order"]) == "full",
            EconomyOrderUtils.get_accept_block_reason(_third["order"]))
        var _accept_third: Dictionary = EconomyOrderUtils.accept_order(str(_third["city"]), str(_third["order"].get(EconomyOrderConstants.FIELD_ID, "")))
        _check("接满两张后第三张接不了", not bool(_accept_third.get("ok", false)) and str(_accept_third.get("reason", "")) == "full")


# ------------------------------------------------------------------ 10. 过期：押金不退

func _test_expire() -> void :
    var _accepted: Dictionary = await _prepare_accepted_small_order()
    if _accepted.is_empty():
        return

    var _order_id: String = str(_accepted["order_id"])
    var _track_id: String = str(_accepted["track_id"])
    var _deposit: int = int(_accepted["deposit"])
    var _due_day: int = int(EconomyOrderUtils.get_order_by_id(_order_id).get(EconomyOrderConstants.FIELD_DUE_DAY, 0))
    var _money_before: int = WSData.get_player_money()
    var _failed_before: int = EconomyOrderUtils.get_failed_count()

    # 到期当天还有效，过了才算过期
    WSData.system_counter = float(_due_day)
    EconomyTrackUtils.on_day_pass()
    _check("到期当天订单还有效",
        str(EconomyOrderUtils.get_order_by_id(_order_id).get(EconomyOrderConstants.FIELD_STATUS, ""))
        == EconomyOrderConstants.STATUS_ACTIVE)

    WSData.system_counter = float(_due_day + 1)
    EconomyTrackUtils.on_day_pass()
    _check("过了期限：订单作废",
        str(EconomyOrderUtils.get_order_by_id(_order_id).get(EconomyOrderConstants.FIELD_STATUS, ""))
        == EconomyOrderConstants.STATUS_FAILED,
        str(EconomyOrderUtils.get_order_by_id(_order_id).get(EconomyOrderConstants.FIELD_STATUS, "")))
    _check("过期不退押金", WSData.get_player_money() == _money_before,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()) + " 押金 " + str(_deposit))
    _check("作废张数 +1", EconomyOrderUtils.get_failed_count() == _failed_before + 1)
    _check("过期后追踪目标标成已过期",
        str(EconomyTrackUtils.get_target(_track_id).get(EconomyTrackConstants.FIELD_STATUS, ""))
        == EconomyTrackConstants.STATUS_EXPIRED)
    _check("发了「订单过期」消息", _count_messages("订单过期") >= 1)

    # 每日链上真的挂了这一钩：走真实的每日链，另一张单也会过期
    WSData.system_counter = 0.0
    var _accepted2: Dictionary = await _prepare_accepted_small_order()
    if _accepted2.is_empty():
        return
    var _order_id2: String = str(_accepted2["order_id"])
    var _due_day2: int = int(EconomyOrderUtils.get_order_by_id(_order_id2).get(EconomyOrderConstants.FIELD_DUE_DAY, 0))
    _pass_day(_due_day2 + 1)
    _check("真实每日链走到：订单过期",
        str(EconomyOrderUtils.get_order_by_id(_order_id2).get(EconomyOrderConstants.FIELD_STATUS, ""))
        == EconomyOrderConstants.STATUS_FAILED,
        str(EconomyOrderUtils.get_order_by_id(_order_id2).get(EconomyOrderConstants.FIELD_STATUS, "")))
    WSData.system_counter = 0.0


# ------------------------------------------------------------------ 11. 放弃：押金也不退

func _test_abandon() -> void :
    var _accepted: Dictionary = await _prepare_accepted_small_order()
    if _accepted.is_empty():
        return

    var _order_id: String = str(_accepted["order_id"])
    var _track_id: String = str(_accepted["track_id"])
    var _money_before: int = WSData.get_player_money()
    var _failed_before: int = EconomyOrderUtils.get_failed_count()

    var _result: Dictionary = EconomyOrderUtils.abandon_order(_order_id)
    _check("放弃订单成功", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    _check("放弃后订单状态是已放弃",
        str(EconomyOrderUtils.get_order_by_id(_order_id).get(EconomyOrderConstants.FIELD_STATUS, ""))
        == EconomyOrderConstants.STATUS_ABANDONED)
    _check("放弃不退押金", WSData.get_player_money() == _money_before,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()))
    _check("放弃后追踪目标消失",
        str(EconomyTrackUtils.get_target(_track_id).get(EconomyTrackConstants.FIELD_STATUS, ""))
        == EconomyTrackConstants.STATUS_EXPIRED)
    _check("放弃也算一张没送到", EconomyOrderUtils.get_failed_count() == _failed_before + 1)
    _check("发了「已放弃订单」消息", _count_messages("已放弃订单") >= 1)
    _check("放弃后不再占同时接单名额", EconomyOrderUtils.get_active_order_count() == 0)


# ------------------------------------------------------------------ 12. 存档往返

func _test_save_roundtrip() -> void :
    var _accepted: Dictionary = await _prepare_accepted_small_order()
    if _accepted.is_empty():
        return
    var _order_id: String = str(_accepted["order_id"])
    _set_license_tier(EconomyOrderConstants.LICENSE_CARAVAN)
    EconomyOrderUtils.get_order_by_id(_order_id)[EconomyOrderConstants.FIELD_SOLD] = 1

    var _trip_before: int = EconomyOrderUtils.get_trip_count()
    var _save: Dictionary = WSData.get_save_data()
    var _saved_economy = _save.get("economy_data", {})
    _check("真实 get_save_data() 里有 trade_orders 数组",
        _saved_economy.get(EconomyOrderConstants.KEY_ORDERS) is Array)
    _check("真实 get_save_data() 里有 order_boards 字典",
        _saved_economy.get(EconomyOrderConstants.KEY_BOARDS) is Dictionary)
    _check("真实 get_save_data() 里有 trade_license",
        _saved_economy.get(EconomyOrderConstants.KEY_LICENSE) is Dictionary)
    _check("真实 get_save_data() 里有 trade_trip_count",
        _saved_economy.has(EconomyOrderConstants.KEY_TRIP_COUNT))

    WSData.economy_data = {}
    _check("清空后进行中的订单是 0 张", EconomyOrderUtils.get_active_order_count() == 0)
    WSData.load_save_data(_save)

    var _loaded: Dictionary = EconomyOrderUtils.get_order_by_id(_order_id)
    _check("读档后进行中的订单还在",
        str(_loaded.get(EconomyOrderConstants.FIELD_STATUS, "")) == EconomyOrderConstants.STATUS_ACTIVE)
    _check("读档后已卖件数还在", int(_loaded.get(EconomyOrderConstants.FIELD_SOLD, -1)) == 1)
    _check("读档后执照还是商队主", EconomyOrderUtils.get_license_tier() == 2)
    _check("读档后趟数还是存档里那几趟", 
        EconomyOrderUtils.get_trip_count() == _trip_before and _trip_before >= 3,
        "存前 " + str(_trip_before) + " 读后 " + str(EconomyOrderUtils.get_trip_count()))
    _check("读档后追踪目标还在", EconomyTrackUtils.has_target(str(_accepted["track_id"])))
    _check("读档后订单板还在", not EconomyOrderUtils.get_board_dict().is_empty())


# ------------------------------------------------------------------ 13. 老存档

func _test_old_save() -> void :
    var _save: Dictionary = WSData.get_save_data()
    _save.erase("economy_data")
    WSData.load_save_data(_save)
    # 没有 economy_data 时账本字段全部补回默认值（不是只「不报错」）
    var _econ: Dictionary = EconomyUtils.get_economy_data()
    _check("老存档（没有 economy_data）读档后账本字段补回默认值",
        int(_econ.get("version", -1)) == EconomyConfig.LEDGER_VERSION
        and _econ.get("accum") is Dictionary and _econ.get("ledger") is Array
        and _econ.has("period_index") and _econ.has("period_start_money"),
        str(_econ.keys()))
    _check("老存档的订单列表是空数组",
        EconomyOrderUtils.get_order_list() is Array and EconomyOrderUtils.get_order_list().is_empty())
    _check("老存档的订单板是空字典", EconomyOrderUtils.get_board_dict().is_empty())
    _check("老存档默认是行脚商", EconomyOrderUtils.get_license_tier() == 0)
    _check("老存档接不了单",
        EconomyOrderUtils.get_accept_block_reason(_any_slot()) == "license")
    var _board: Dictionary = EconomyOrderUtils.get_board(_city_codes[0])
    _check("老存档打开布告栏会现摆订单，不报错",
        _board.has(EconomyOrderConstants.BOARD_FIELD_SLOTS))

    var _save2: Dictionary = WSData.get_save_data()
    _save2["economy_data"] = {"version": 1, "accum": {}, "ledger": []}
    WSData.load_save_data(_save2)
    # 有账本、没订单键：账本原样留着，订单那几个键各自补空
    var _econ2: Dictionary = EconomyUtils.get_economy_data()
    _check("老存档（有账本、没有订单键）读档后账本没被清掉",
        int(_econ2.get("version", -1)) == 1
        and _econ2.get("accum") == {} and _econ2.get("ledger") == [],
        str(_econ2))
    _check("老存档 2 的订单列表是空数组", EconomyOrderUtils.get_order_list().is_empty())
    _check("老存档 2 默认是行脚商", EconomyOrderUtils.get_license_tier() == 0)

    var _save3: Dictionary = WSData.get_save_data()
    _save3["economy_data"] = {
        "version": 1,
        "trade_orders": "坏数据",
        "order_boards": ["坏数据"],
        "trade_license": "坏数据",
        "order_stats": 5,
        "trade_trip_count": "坏数据",
    }
    WSData.load_save_data(_save3)
    _check("订单键是坏数据时读成空的",
        EconomyOrderUtils.get_order_list().is_empty() and EconomyOrderUtils.get_board_dict().is_empty())
    _check("执照键是坏数据时按行脚商算", EconomyOrderUtils.get_license_tier() == 0)
    _check("趟数键是坏数据时按 0 算", EconomyOrderUtils.get_trip_count() == 0)


func _any_slot() -> Dictionary:
    for _code: String in _city_codes:
        var _slots: Array = EconomyOrderUtils.get_board_slots(_code)
        if not _slots.is_empty():
            return _slots[0]
    return {}


# ------------------------------------------------------------------ 16. 急单（第 4 步）

# 急单公式：赏金 ×15%×1.40 封顶 3000、期限 clamp(路程×1.5+3, 8, 20)
func _test_urgent_formula() -> void :
    _check("急单赏金 8508 → 1790（×15%×1.40 取整到 10）",
        EconomyOrderUtils.make_urgent_reward(8508) == 1790,
        "实际 " + str(EconomyOrderUtils.make_urgent_reward(8508)))
    _check("急单赏金 4428 → 930",
        EconomyOrderUtils.make_urgent_reward(4428) == 930,
        "实际 " + str(EconomyOrderUtils.make_urgent_reward(4428)))
    _check("急单赏金封顶 3000",
        EconomyOrderUtils.make_urgent_reward(1000000) == EconomyOrderConstants.URGENT_REWARD_CAP,
        "实际 " + str(EconomyOrderUtils.make_urgent_reward(1000000)))
    _check("同一张单的急单赏金比普通单高",
        EconomyOrderUtils.make_urgent_reward(8508) > EconomyOrderUtils.make_reward(8508))
    _check("急单期限 路程 1 天 → 8 天（下限）",
        EconomyOrderUtils.make_urgent_due_days(1) == 8,
        "实际 " + str(EconomyOrderUtils.make_urgent_due_days(1)))
    _check("急单期限 路程 10 天 → 18 天",
        EconomyOrderUtils.make_urgent_due_days(10) == 18,
        "实际 " + str(EconomyOrderUtils.make_urgent_due_days(10)))
    _check("急单期限 路程 20 天 → 20 天（上限）",
        EconomyOrderUtils.make_urgent_due_days(20) == 20,
        "实际 " + str(EconomyOrderUtils.make_urgent_due_days(20)))
    _check("同一段路程，急单期限比普通单紧",
        EconomyOrderUtils.make_urgent_due_days(10) < EconomyOrderUtils.make_due_days(10))
    _check("急单常量：35% 概率 / 每 10 天一场 / 持续 10 天",
        is_equal_approx(EconomyOrderConstants.URGENT_CHANCE, 0.35)
        and EconomyOrderConstants.URGENT_INTERVAL_DAYS == 10
        and EconomyOrderConstants.URGENT_DURATION_DAYS == 10)
    _check("急单卡上的档位字是「急单」",
        EconomyOrderUtils.get_tier_text(EconomyOrderConstants.TIER_URGENT) == EconomyOrderTextConstants.TIER_URGENT,
        EconomyOrderUtils.get_tier_text(EconomyOrderConstants.TIER_URGENT))
    _check("急单由头就那三种（办节庆 / 闹饥荒 / 打仗）",
        EconomyOrderConstants.URGENT_KIND_LIST.size() == 3
        and EconomyOrderUtils.get_urgent_kind_text(EconomyOrderConstants.URGENT_KIND_FESTIVAL) == "办节庆"
        and EconomyOrderUtils.get_urgent_kind_text(EconomyOrderConstants.URGENT_KIND_FAMINE) == "闹饥荒"
        and EconomyOrderUtils.get_urgent_kind_text(EconomyOrderConstants.URGENT_KIND_WAR) == "打仗")


# 摆一场急单（后面几节都用它）。返回 {from_code, to_code, goods_uid, event}
func _prepare_urgent_event(_day: int) -> Dictionary:
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = float(_day - EconomyOrderConstants.URGENT_INTERVAL_DAYS)
    _set_money(200000)
    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)
    WSData.system_counter = float(_day)
    var _event: Dictionary = EconomyOrderUtils.maybe_spawn_urgent_event(_day, 0.1)
    if _event.is_empty():
        _check("第 " + str(_day) + " 天掷中 0.1：出一场急单", false)
        return {}
    return {
        "event": _event,
        "from_code": str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, "")),
        "to_code": str(_event.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, "")),
        "goods_uid": str(_event.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, "")),
    }


# 出事件：10 天一场、35% 概率、全图最多 1 场、缺货城 / 货源城 / 货都对得上
func _test_urgent_spawn() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0
    _set_money(200000)
    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)

    _check("不是第 10 的整数倍的日子不掷急单",
        EconomyOrderUtils.maybe_spawn_urgent_event(11, 0.0).is_empty())
    _check("掷骰值 0.9 超过 35%，不出急单",
        EconomyOrderUtils.maybe_spawn_urgent_event(10, 0.9).is_empty())
    _set_license_tier(EconomyOrderConstants.LICENSE_FOOT)
    _check("行脚商不出急单（出了也是张点不动的卡）",
        EconomyOrderUtils.maybe_spawn_urgent_event(10, 0.0).is_empty())

    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)
    _clear_messages()
    var _plan: Dictionary = _prepare_urgent_event(10)
    if _plan.is_empty():
        return

    var _event: Dictionary = _plan["event"]
    var _from_code: String = str(_plan["from_code"])
    var _to_code: String = str(_plan["to_code"])
    var _goods_uid: String = str(_plan["goods_uid"])
    print("  [急单] 第 10 天：", LocationUtils.get_location_name_by_location_code(_to_code),
        " 急需 ", EconomyPriceUtils.get_goods_name(_goods_uid), "，货源城 ",
        LocationUtils.get_location_name_by_location_code(_from_code))

    _check("急单记着缺货城 / 货源城 / 货 / 由头 / 起止日",
        _from_code != "" and _to_code != "" and _goods_uid != ""
        and EconomyOrderConstants.URGENT_KIND_LIST.has(
            str(_event.get(EconomyOrderConstants.URGENT_FIELD_KIND, "")))
        and int(_event.get(EconomyOrderConstants.URGENT_FIELD_START_DAY, -1)) == 10,
        str(_event))
    _check("缺货城是有杂货铺的城市", EconomyOrderUtils.is_order_location(_to_code), _to_code)
    _check("货源城是有布告栏订单页的城市", EconomyOrderUtils.is_order_location(_from_code), _from_code)
    _check("货源城和缺货城不是同一座", _from_code != _to_code)
    _check("缺货城对这种货有真价格", LocationUtils.has_real_grocery_price(_to_code, _goods_uid))
    var _sell_list: Array = EconomyPriceUtils.get_best_sell_location_list(_from_code, _goods_uid, 0)
    var _in_route: bool = false
    for _row: Dictionary in _sell_list:
        if str(_row.get("location_code", "")) == _to_code:
            _in_route = true
            break
    _check("缺货城在货源城那条销路里（卖得掉）", _in_route,
        str(_sell_list.size()) + " 条 " + str(_sell_list))
    _check("急单的货是货源城的本地特产", EconomyPriceUtils.is_local_specialty(_from_code, _goods_uid))
    _check("急单持续 10 天（撤牌日 = 出现日 + 10）",
        int(_event.get(EconomyOrderConstants.URGENT_FIELD_END_DAY, -1)) == 20)
    _check("出了急单发一条「急需」消息", _count_messages("急需") == 1,
        "实际 " + str(_count_messages("急需")))

    # 全图同时最多 1 场
    _check("已经有一场时不再出第二场",
        EconomyOrderUtils.maybe_spawn_urgent_event(20, 0.1).is_empty())
    _check("存档里只有一场急单",
        not EconomyOrderUtils.get_urgent_event().is_empty()
        and str(EconomyOrderUtils.get_urgent_event().get(EconomyOrderConstants.URGENT_FIELD_START_DAY, -1)) == "10")

    # 同一天重掷结果固定（存档反复读回来事件不变，测试也不会时好时坏）
    EconomyOrderUtils.clear_urgent_event()
    var _again: Dictionary = EconomyOrderUtils.maybe_spawn_urgent_event(10, 0.1)
    _check("同一天重掷出同一场急单",
        str(_again.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, "")) == _to_code
        and str(_again.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, "")) == _from_code
        and str(_again.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, "")) == _goods_uid,
        str(_again))


# 急单卡：只挂在货源城，不占板上那两张；小商人才能接
func _test_urgent_board_and_accept() -> void :
    var _plan: Dictionary = _prepare_urgent_event(10)
    if _plan.is_empty():
        return
    var _from_code: String = str(_plan["from_code"])
    var _to_code: String = str(_plan["to_code"])
    var _goods_uid: String = str(_plan["goods_uid"])

    var _card: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
    _check("货源城的布告栏有急单卡", not _card.is_empty())
    if _card.is_empty():
        return
    var _count: int = int(_card.get(EconomyOrderConstants.FIELD_COUNT, 0))
    var _reward: int = int(_card.get(EconomyOrderConstants.FIELD_REWARD, 0))
    var _deposit: int = int(_card.get(EconomyOrderConstants.FIELD_DEPOSIT, 0))
    print("  [急单] 卡：赏金 ", _reward, " 押金 ", _deposit, " 件数 ", _count)

    _check("急单卡档位是急单",
        str(_card.get(EconomyOrderConstants.FIELD_TIER, "")) == EconomyOrderConstants.TIER_URGENT)
    _check("急单卡写着送去缺货城",
        str(_card.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, "")) == _to_code)
    # 下面四条都按公式手算（不用生产代码的同一个函数再算一遍，那种写法永远为真）
    var _base_price: int = EconomyPriceUtils.get_goods_base_price(_goods_uid)
    var _expect_count: int = 3 if _base_price >= 1000 else (5 if _base_price >= 400 else 10)
    _check("急单件数按底价 " + str(_base_price) + " 手算 = " + str(_expect_count) + " 件",
        _count == _expect_count, "实际 " + str(_count))

    var _expected: int = 0
    for _index in range(_count):
        _expected += EconomyPriceUtils.get_sell_unit_price(
            _goods_uid, EconomyPriceUtils.get_location_price_ratio(_to_code, _goods_uid, _index))
    var _expect_reward: int = clampi(roundi(float(_expected) * 0.15 * 1.4 / 10.0) * 10, 0, 3000)
    _check("急单赏金 = 手算（预计卖得 " + str(_expected) + " ×15%×1.40 取整到 10）= " + str(_expect_reward),
        _reward == _expect_reward, "实际 " + str(_reward))
    _check("急单押金 = 赏金两成（至少 20 德里）",
        _deposit == maxi(roundi(float(_reward) * 0.2), 20),
        "押金 " + str(_deposit) + " 赏金 " + str(_reward))

    var _travel_days: int = int(_card.get(EconomyOrderConstants.FIELD_TRAVEL_DAYS, 1))
    var _due_days: int = int(_card.get(EconomyOrderConstants.FIELD_DUE_DAYS, 0))
    var _normal_due_days: int = clampi(_travel_days * 2 + 8, 12, 30)
    _check("急单期限 " + str(_due_days) + " 天比同路程普通单 " + str(_normal_due_days) + " 天紧",
        _due_days == clampi(roundi(float(_travel_days) * 1.5 + 3.0), 8, 20) and _due_days < _normal_due_days,
        "路程 " + str(_travel_days) + " 天，急单 " + str(_due_days) + " 普通 " + str(_normal_due_days))

    # 不占板上那两张的位置
    var _slot_ids: Array = _slot_ids(EconomyOrderUtils.get_board(_from_code))
    _check("急单不占板上那两张的位置",
        not _slot_ids.has(str(_card.get(EconomyOrderConstants.FIELD_ID, ""))), str(_slot_ids))
    _check("别的城布告栏看不到这张急单卡", EconomyOrderUtils.get_urgent_order(_to_code).is_empty())

    # 行脚商接不了，小商人能接
    var _card_id: String = str(_card.get(EconomyOrderConstants.FIELD_ID, ""))
    _set_license_tier(EconomyOrderConstants.LICENSE_FOOT)
    _check("行脚商接急单写着「要执照」",
        EconomyOrderUtils.get_accept_block_reason(_card) == "license")
    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)
    _check("小商人能接急单", EconomyOrderUtils.get_accept_block_reason(_card) == "",
        EconomyOrderUtils.get_accept_block_reason(_card))

    var _money_before: int = WSData.get_player_money()
    var _spend_before: int = _accum(EconomyConstants.CATEGORY_OTHER_SPEND)
    _clear_messages()
    var _result: Dictionary = EconomyOrderUtils.accept_order(_from_code, _card_id)
    _check("接急单成功", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    if not bool(_result.get("ok", false)):
        return
    _check("接急单扣了押金 " + str(_deposit) + " 德里",
        WSData.get_player_money() == _money_before - _deposit,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()))
    _check("急单押金记进「其他支出」",
        _accum(EconomyConstants.CATEGORY_OTHER_SPEND) == _spend_before + _deposit)
    _check("接了之后板上那张急单卡就没了", EconomyOrderUtils.get_urgent_order(_from_code).is_empty())

    var _order: Dictionary = EconomyOrderUtils.get_order_by_id(_card_id)
    _check("急单接完变成一张进行中的订单",
        str(_order.get(EconomyOrderConstants.FIELD_STATUS, "")) == EconomyOrderConstants.STATUS_ACTIVE
        and str(_order.get(EconomyOrderConstants.FIELD_TIER, "")) == EconomyOrderConstants.TIER_URGENT)
    var _track_id: String = str(_order.get(EconomyOrderConstants.FIELD_TRACK_ID, ""))
    _check("急单加了一条追踪目标", _track_id != "" and EconomyTrackUtils.has_target(_track_id))
    var _title: String = str(EconomyTrackUtils.get_target(_track_id).get(EconomyTrackConstants.FIELD_TITLE, ""))
    _check("急单的追踪行和地图标记多一个「急」", _title.contains("急") and _title.contains("卖 " + str(_count) + " 件"),
        _title)
    _check("接急单只发一条「已接单」消息", _count_messages("已接单") == 1,
        "实际 " + str(_count_messages("已接单")))

    # 接完之后不再出新的急单（10 天最多一张）
    EconomyOrderUtils.clear_urgent_event()
    WSData.system_counter = 20.0
    _check("手头有急单在跑时不再出第二张",
        EconomyOrderUtils.maybe_spawn_urgent_event(20, 0.1).is_empty())


# 急单交差：卖够件数，赏金（×1.40）和押金一起进钱包
func _test_urgent_complete() -> void :
    var _plan: Dictionary = _prepare_urgent_event(10)
    if _plan.is_empty():
        return
    var _from_code: String = str(_plan["from_code"])
    var _to_code: String = str(_plan["to_code"])
    var _goods_uid: String = str(_plan["goods_uid"])

    var _card: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
    if _card.is_empty():
        _check("货源城的布告栏有急单卡", false)
        return
    var _card_id: String = str(_card.get(EconomyOrderConstants.FIELD_ID, ""))
    var _count: int = int(_card.get(EconomyOrderConstants.FIELD_COUNT, 0))
    var _reward: int = int(_card.get(EconomyOrderConstants.FIELD_REWARD, 0))
    var _deposit: int = int(_card.get(EconomyOrderConstants.FIELD_DEPOSIT, 0))
    var _accept: Dictionary = EconomyOrderUtils.accept_order(_from_code, _card_id)
    if not bool(_accept.get("ok", false)):
        _check("接急单成功", false, str(_accept.get("reason", "")))
        return

    _set_money(200000)
    var _bought: bool = _buy_goods(_from_code, _goods_uid, _count)
    _check("在货源城按原版价买到 " + str(_count) + " 件", _bought)
    if not _bought:
        return

    var _money_before: int = WSData.get_player_money()
    var _income_before: int = _accum(EconomyConstants.CATEGORY_OTHER_INCOME)
    var _completed_before: int = EconomyOrderUtils.get_completed_count()
    var _sold: bool = _sell_goods(_to_code, _goods_uid, _count)
    _check("在缺货城卖掉 " + str(_count) + " 件", _sold)
    if not _sold:
        return
    var _sell_income: int = _last_trade_gain

    var _order: Dictionary = EconomyOrderUtils.get_order_by_id(_card_id)
    _check("急单卖够件数：完成",
        str(_order.get(EconomyOrderConstants.FIELD_STATUS, "")) == EconomyOrderConstants.STATUS_DONE,
        str(_order.get(EconomyOrderConstants.FIELD_STATUS, "")))
    _check("急单：赏金 + 押金一起进钱包（卖货的钱另算）",
        WSData.get_player_money() == _money_before + _sell_income + _reward + _deposit,
        "钱 " + str(WSData.get_player_money()) + " 应得 "
        + str(_money_before + _sell_income + _reward + _deposit)
        + "（卖货 " + str(_sell_income) + " 赏金 " + str(_reward) + " 押金 " + str(_deposit) + "）")
    _check("急单赏金和押金记进「其他收入」",
        _accum(EconomyConstants.CATEGORY_OTHER_INCOME) == _income_before + _reward + _deposit)
    _check("急单完成张数 +1", EconomyOrderUtils.get_completed_count() == _completed_before + 1)
    _check("发了「订单完成」消息", _count_messages("订单完成") >= 1)


# 急单 10 天没接就撕牌（走真实每日链）
func _test_urgent_expire() -> void :
    var _plan: Dictionary = _prepare_urgent_event(10)
    if _plan.is_empty():
        return
    var _from_code: String = str(_plan["from_code"])

    _check("第 19 天急单卡还在", not EconomyOrderUtils.get_urgent_order(_from_code).is_empty())
    _pass_day(19)
    _check("第 19 天还没到撤牌日，卡还在",
        not EconomyOrderUtils.get_urgent_order(_from_code).is_empty())

    _pass_day(20)
    _check("第 20 天走真实每日链：急单牌撤了",
        EconomyOrderUtils.get_urgent_order(_from_code).is_empty())
    # 测试里 URGENT_AUTO_SPAWN 关着，所以第 20 天只能是「撤了」，不可能换成新的
    _check("撤牌之后存档里那一场急单也清了",
        EconomyOrderUtils.get_urgent_event().is_empty(),
        str(EconomyOrderUtils.get_urgent_event()))
    _check("撤牌之后 9 座城的布告栏都看不到急单卡", _count_urgent_cards() == 0,
        "还有 " + str(_count_urgent_cards()) + " 张")


# 硬约束：急单全程不碰价格，杂货铺的价格数字一个不变
func _test_urgent_no_price_change() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0

    var _before: Array = _price_fingerprint()
    var _modifier_count_before: int = EconomyPriceUtils.get_price_modifiers().size()

    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)
    WSData.system_counter = 10.0
    var _event: Dictionary = EconomyOrderUtils.maybe_spawn_urgent_event(10, 0.1)
    _check("出急单时价格指纹没变", _before == _price_fingerprint(),
        "前 " + str(_before.size()) + " 后 " + str(_price_fingerprint().size()))
    _check("出急单没有新增任何价格修正",
        EconomyPriceUtils.get_price_modifiers().size() == _modifier_count_before
        and _modifier_count_before == 0)
    _check("DEBUG_PRICE_MODIFIER_ENABLED 还是 false", not EconomyConfig.DEBUG_PRICE_MODIFIER_ENABLED)
    _check("ECONOMY_DEBUG / TRACK_DEBUG 还是 false",
        not EconomyDebugConstants.ECONOMY_DEBUG and not EconomyConfig.TRACK_DEBUG)

    # 接了、卖完，价格照样不动
    if not _event.is_empty():
        var _from_code: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, ""))
        var _card: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
        if not _card.is_empty():
            EconomyOrderUtils.accept_order(_from_code, str(_card.get(EconomyOrderConstants.FIELD_ID, "")))
            _check("接完急单价格指纹还是没变", _before == _price_fingerprint())
            _check("接完急单还是没有价格修正", EconomyPriceUtils.get_price_modifiers().is_empty())


# 每个据点的每种货：买价比例、卖价比例、卖一件的单价。急单前后必须一模一样
func _price_fingerprint() -> Array:
    var _goods_set: Dictionary = {}
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        for _goods_uid: String in EconomyPriceUtils.get_local_specialty_uid_list(_code):
            _goods_set[_goods_uid] = true
    var _goods_list: Array = _goods_set.keys()
    _goods_list.sort()
    var _result: Array = []
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        for _goods_uid: String in _goods_list:
            var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_code, _goods_uid, 0)
            _result.append([
                _code, _goods_uid, snappedf(_ratio, 0.0001),
                EconomyPriceUtils.get_sell_unit_price(_goods_uid, _ratio),
                EconomyPriceUtils.get_sell_unit_price(
                    _goods_uid, EconomyPriceUtils.get_location_price_ratio(_code, _goods_uid, 1)
                ),
            ])
    return _result


# 急单进存档：存档 → 读档后事件还在；老存档没有这个键时不崩
func _test_urgent_save_roundtrip() -> void :
    var _plan: Dictionary = _prepare_urgent_event(10)
    if _plan.is_empty():
        return
    var _event: Dictionary = _plan["event"]
    var _from_code: String = str(_plan["from_code"])

    var _save: Dictionary = WSData.get_save_data()
    var _saved_economy = _save.get("economy_data", {})
    _check("真实 get_save_data() 里有 urgent_event",
        _saved_economy.get(EconomyOrderConstants.KEY_URGENT) is Dictionary)

    WSData.economy_data = {}
    _check("清空后没有急单", EconomyOrderUtils.get_urgent_event().is_empty())
    WSData.load_save_data(_save)
    _check("读档后急单事件还在", not EconomyOrderUtils.get_urgent_event().is_empty())
    _check("读档后急单卡还在货源城布告栏",
        not EconomyOrderUtils.get_urgent_order(_from_code).is_empty())
    _check("读档后急单的货和城都对得上",
        str(EconomyOrderUtils.get_urgent_event().get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, ""))
        == str(_event.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, "")))

    # 老存档：没有 urgent_event 这个键
    var _old_save: Dictionary = WSData.get_save_data()
    var _old_economy = _old_save.get("economy_data", {})
    _old_economy.erase(EconomyOrderConstants.KEY_URGENT)
    _old_save["economy_data"] = _old_economy
    WSData.load_save_data(_old_save)
    _check("老存档（没有 urgent_event）读档后当成没有急单",
        EconomyOrderUtils.get_urgent_event().is_empty())
    var _old_slots: Array = EconomyOrderUtils.get_board_slots(_from_code)
    var _old_board_ok: bool = not _old_slots.is_empty()
    for _old_slot: Dictionary in _old_slots:
        if str(_old_slot.get(EconomyOrderConstants.FIELD_ID, "")) == "":
            _old_board_ok = false
        if not EconomyOrderUtils.is_order_profitable(
            _from_code,
            str(_old_slot.get(EconomyOrderConstants.FIELD_GOODS_UID, "")),
            str(_old_slot.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))):
            _old_board_ok = false
    _check("老存档读档后照样能摆订单板（摆出来的卡有 id 且过保本门槛）",
        _old_board_ok, str(_old_slots))

    # 老存档（上一个版本写的）：事件里有定稿 2.6 那 6 个字段，但没有这次加的「锁定三键」。
    # 不能崩，也不能当成没有急单：卡照挂，赏金现算（只有这种老存档会现算）
    var _lockless: Dictionary = {}
    for _field: String in EconomyOrderConstants.URGENT_FIELD_LIST:
        _lockless[_field] = _event.get(_field)
    var _lockless_save: Dictionary = WSData.get_save_data()
    var _lockless_economy = _lockless_save.get("economy_data", {})
    _lockless_economy[EconomyOrderConstants.KEY_URGENT] = _lockless
    _lockless_save["economy_data"] = _lockless_economy
    WSData.load_save_data(_lockless_save)
    var _lockless_card: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
    _check("老存档（事件里没有锁定三键）读档后卡还在，不崩", not _lockless_card.is_empty(),
        str(EconomyOrderUtils.get_urgent_event()))
    _check("老存档的卡现算赏金（大于 0）且两次读出来一样",
        int(_lockless_card.get(EconomyOrderConstants.FIELD_REWARD, 0)) > 0
        and int(_lockless_card.get(EconomyOrderConstants.FIELD_REWARD, 0))
        == int(EconomyOrderUtils.get_urgent_order(_from_code).get(EconomyOrderConstants.FIELD_REWARD, 0)),
        str(_lockless_card.get(EconomyOrderConstants.FIELD_REWARD, 0)))

    # 坏数据：urgent_event 不是字典 / 字段不齐
    var _bad_save: Dictionary = WSData.get_save_data()
    var _bad_economy = _bad_save.get("economy_data", {})
    _bad_economy[EconomyOrderConstants.KEY_URGENT] = "坏数据"
    _bad_save["economy_data"] = _bad_economy
    WSData.load_save_data(_bad_save)
    _check("urgent_event 是坏数据时当成没有急单", EconomyOrderUtils.get_urgent_event().is_empty())

    var _half_save: Dictionary = WSData.get_save_data()
    var _half_economy = _half_save.get("economy_data", {})
    _half_economy[EconomyOrderConstants.KEY_URGENT] = {"to_code": "MWCity0001"}
    _half_save["economy_data"] = _half_economy
    WSData.load_save_data(_half_save)
    _check("urgent_event 字段不齐时当成没有急单，不崩",
        EconomyOrderUtils.get_urgent_event().is_empty())
    EconomyOrderUtils.clear_urgent_event()


# ------------------------------------------------------------------ 17. 急单掷骰的分布（阻断 1）

# 前 600 天（第 10…600 天，共 60 次）跑真实出事件链，量三件事：
#   - 命中率在 20%~50% 之间（35% 的掷骰不该有任何确定周期）
#   - 三种由头（办节庆 / 闹饥荒 / 打仗）都出现过
#   - 缺货城覆盖 >= 7 座
# 以前用 String.hash() 取模：前 560 天一次不中、缺货城只在 6 座城里循环、一种由头 600 天没出现。
func _test_urgent_roll_distribution() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0
    _set_money(200000)
    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)

    var _hits: int = 0
    var _hits_in_560: int = 0
    var _hit_days: Array = []
    var _kinds: Dictionary = {}
    var _cities: Dictionary = {}
    var _plans: Dictionary = {}
    for _index in range(1, 61):
        var _day: int = _index * EconomyOrderConstants.URGENT_INTERVAL_DAYS
        WSData.system_counter = float(_day)
        # 每一轮先撕牌：量的是「这一天掷不掷得中」，不是「上一场还在不在」
        EconomyOrderUtils.clear_urgent_event()
        var _event: Dictionary = EconomyOrderUtils.maybe_spawn_urgent_event(
            _day, EconomyOrderUtils._urgent_roll(_day))
        if _event.is_empty():
            continue
        _hits += 1
        _hit_days.append(_day)
        if _day <= 560:
            _hits_in_560 += 1
        _kinds[str(_event.get(EconomyOrderConstants.URGENT_FIELD_KIND, ""))] = true
        _cities[str(_event.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, ""))] = true
        _plans[str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, "")) + "→"
            + str(_event.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, "")) + " "
            + str(_event.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, ""))] = true
    var _rate: float = float(_hits) / 60.0
    print("  [急单] 前 600 天命中 ", _hits, " 次（", snappedf(_rate * 100.0, 0.1), "%），命中日 ", _hit_days)
    print("  [急单] 由头 ", _kinds.keys(), "，缺货城 ", _cities.size(), " 座：", _cities.keys())
    print("  [急单] 不同的（货源城→缺货城 货）组合 ", _plans.size(), " 种")

    _check("前 600 天命中率在 20%~50%（实测 " + str(snappedf(_rate * 100.0, 0.1)) + "%，"
        + str(_hits) + "/60）", _rate >= 0.2 and _rate <= 0.5, str(_hits) + "/60")
    _check("前 600 天三种由头都出现过（办节庆 / 闹饥荒 / 打仗）", _kinds.size() == 3, str(_kinds.keys()))
    _check("前 600 天缺货城覆盖 >= 7 座", _cities.size() >= 7, str(_cities.size()) + " 座")
    _check("前 600 天不是同一场在循环（不同组合 >= 5 种）", _plans.size() >= 5, str(_plans.size()) + " 种")
    var _first_hit: int = int(_hit_days[0]) if not _hit_days.is_empty() else -1
    _check("第一次出急单不晚于第 100 天（以前要等 570 天）",
        _first_hit > 0 and _first_hit <= 100, "第一次第 " + str(_first_hit) + " 天")
    _check("前 560 天（56 次）至少中 5 次（以前是 0 次）", _hits_in_560 >= 5, str(_hits_in_560) + " 次")
    EconomyOrderUtils.clear_urgent_event()


# ------------------------------------------------------------------ 18. 订单门槛：每张单按公式手算都不亏

# 普通单和急单都只在「目的城卖价 >= 货源城买价（保本）」时才生成。
# 这里逐张单用两个价格函数手算一遍，并把空板的城记下来。
func _test_profit_gate() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0
    _set_money(200000)

    var _city_list: Array = EconomyOrderUtils.get_order_location_code_list()
    var _cards: int = 0
    var _empty_cities: Array = []
    var _bad_order: String = ""
    var _bad_sort: String = ""
    for _code: String in _city_list:
        var _board: Dictionary = EconomyOrderUtils.generate_board(_code)
        var _slots: Array = _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, [])
        if _slots.is_empty():
            _empty_cities.append(_code)
        for _slot: Dictionary in _slots:
            _cards += 1
            var _goods: String = str(_slot.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))
            var _dest: String = str(_slot.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, ""))
            var _buy: int = EconomyOrderUtils.get_buy_unit_price(_code, _goods)
            var _sell: int = EconomyOrderUtils.get_sell_unit_price(_dest, _goods)
            # 手算：卖价 >= 买价（保本）
            if _sell < _buy:
                _bad_order += " " + _code + "→" + _dest + " " + _goods
            print("  [门槛] ", _code, " → ", _dest, " ", _goods, " 买 ", _buy, " 卖 ", _sell,
                " 比值 ", snappedf(float(_sell) / float(maxi(_buy, 1)), 0.001))

        # 候选：全部过门槛，且按路程从近到远
        var _candidates: Array = EconomyOrderUtils.get_candidate_list(_code)
        var _last_travel: int = -1
        for _candidate: Dictionary in _candidates:
            var _c_goods: String = str(_candidate.get("goods_uid", ""))
            var _c_dest: String = str(_candidate.get("dest_location_code", ""))
            if not EconomyOrderUtils.is_order_profitable(_code, _c_goods, _c_dest):
                _bad_order += " 候选不过门槛:" + _code + "→" + _c_dest
            var _travel: int = int(_candidate.get("travel_days", 0))
            if _last_travel >= 0 and _travel < _last_travel:
                _bad_sort += " " + _code
            _last_travel = _travel

    print("  [门槛] ", _city_list.size(), " 座订单城共 ", _cards, " 张单，空板城 ", _empty_cities.size(), " 座：", _empty_cities)
    _check("每张普通单按公式手算都不亏（目的城卖价 >= 货源城买价（保本））",
        _cards > 0 and _bad_order == "", "卡数 " + str(_cards) + _bad_order)
    _check("候选里没有不过门槛的货", _bad_order == "", _bad_order)
    _check("候选按路程从近到远排", _bad_sort == "", _bad_sort)
    # 空板只能出现在「一张保本的货都没有」的城；有候选却摆不出单才是 bug
    var _empty_with_candidates: Array = []
    for _code: String in _empty_cities:
        if not EconomyOrderUtils.get_candidate_list(_code).is_empty():
            _empty_with_candidates.append(_code)
    _check("空板的城都是因为没有保本的候选（空板 " + str(_empty_cities.size()) + " 座，其中不该空的 "
        + str(_empty_with_candidates.size()) + " 座）", _empty_with_candidates.is_empty(), str(_empty_with_candidates))

    # 急单候选也过门槛；缺货城优先取头一条销路
    var _urgent_rows: int = 0
    var _urgent_best_rows: int = 0
    var _urgent_bad: String = ""
    for _to: String in _city_list:
        for _row: Dictionary in EconomyOrderUtils.get_urgent_candidate_list(_to):
            _urgent_rows += 1
            if bool(_row.get("is_best", false)):
                _urgent_best_rows += 1
            if not EconomyOrderUtils.is_order_profitable(
                str(_row.get("from_code", "")), str(_row.get("goods_uid", "")), _to):
                _urgent_bad += " " + str(_row.get("from_code", "")) + "→" + _to
    print("  [门槛] 急单候选 ", _urgent_rows, " 条，其中头一条销路 ", _urgent_best_rows, " 条")
    _check("急单候选全部过门槛", _urgent_rows > 0 and _urgent_bad == "", _urgent_bad)

    # 真摆 60 场：每场的缺货城都应该是那条销路的头一条
    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)
    var _not_best: Array = []
    var _checked: int = 0
    for _index in range(1, 61):
        var _day: int = _index * EconomyOrderConstants.URGENT_INTERVAL_DAYS
        WSData.system_counter = float(_day)
        EconomyOrderUtils.clear_urgent_event()
        var _event: Dictionary = EconomyOrderUtils.maybe_spawn_urgent_event(
            _day, EconomyOrderUtils._urgent_roll(_day))
        if _event.is_empty():
            continue
        _checked += 1
        var _from: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, ""))
        var _to: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_TO_CODE, ""))
        var _goods: String = str(_event.get(EconomyOrderConstants.URGENT_FIELD_GOODS_UID, ""))
        var _sell_list: Array = EconomyPriceUtils.get_best_sell_location_list(_from, _goods, 0)
        if _sell_list.is_empty() or str(_sell_list[0].get("location_code", "")) != _to:
            _not_best.append(_day)
        # 急单卡也过门槛
        if not EconomyOrderUtils.is_order_profitable(_from, _goods, _to):
            _not_best.append(_day)
    print("  [门槛] 急单 ", _checked, " 场，缺货城不是头一条销路的日子：", _not_best)
    _check("急单的缺货城都是那条销路的头一条（" + str(_checked - _not_best.size()) + "/" + str(_checked) + " 场）",
        _checked > 0 and _not_best.is_empty(), str(_not_best))
    EconomyOrderUtils.clear_urgent_event()


# ------------------------------------------------------------------ 19. 急单赏金挂单时锁定

# 挂单那一刻把赏金 / 件数 / 路程天数算好落进 urgent_event；之后货架价怎么变，卡上的数字都不动。
func _test_urgent_lock() -> void :
    var _plan: Dictionary = _prepare_urgent_event(10)
    if _plan.is_empty():
        return
    var _event: Dictionary = _plan["event"]
    var _from_code: String = str(_plan["from_code"])
    var _to_code: String = str(_plan["to_code"])
    var _goods_uid: String = str(_plan["goods_uid"])

    _check("urgent_event 里落了赏金 / 件数 / 路程天数",
        _event.has(EconomyOrderConstants.URGENT_FIELD_REWARD)
        and _event.has(EconomyOrderConstants.URGENT_FIELD_COUNT)
        and _event.has(EconomyOrderConstants.URGENT_FIELD_TRAVEL_DAYS),
        str(_event))

    var _card: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
    if _card.is_empty():
        _check("货源城的布告栏有急单卡", false)
        return
    var _reward: int = int(_card.get(EconomyOrderConstants.FIELD_REWARD, 0))
    var _count: int = int(_card.get(EconomyOrderConstants.FIELD_COUNT, 0))
    var _travel: int = int(_card.get(EconomyOrderConstants.FIELD_TRAVEL_DAYS, 0))
    _check("卡上的赏金 / 件数 / 路程天数就是事件里落库的那三个数",
        _reward == int(_event.get(EconomyOrderConstants.URGENT_FIELD_REWARD, -1))
        and _count == int(_event.get(EconomyOrderConstants.URGENT_FIELD_COUNT, -1))
        and _travel == int(_event.get(EconomyOrderConstants.URGENT_FIELD_TRAVEL_DAYS, -1)),
        str(_event))

    # 落库的赏金和公式手算一致（预计卖得 × 15% × 1.40）
    var _expected: int = 0
    for _index in range(_count):
        _expected += EconomyPriceUtils.get_sell_unit_price(
            _goods_uid, EconomyPriceUtils.get_location_price_ratio(_to_code, _goods_uid, _index))
    _check("落库的赏金 = 手算（预计卖得 " + str(_expected) + " ×15%×1.40）",
        _reward == clampi(roundi(float(_expected) * 0.15 * 1.4 / 10.0) * 10, 0, 3000),
        "落库 " + str(_reward))

    # 把缺货城的货架加满 20 件：按当时的价钱重算的话，赏金会掉一大截
    var _shelf_count_before: int = _shelf_count(_to_code, _goods_uid)
    _ensure_shelf(_to_code, _goods_uid, _count + 20)
    var _card_after: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
    _check("缺货城货架多 20 件之后，卡上的赏金还是那个数（不再飘）",
        int(_card_after.get(EconomyOrderConstants.FIELD_REWARD, 0)) == _reward,
        "前 " + str(_reward) + " 后 " + str(_card_after.get(EconomyOrderConstants.FIELD_REWARD, 0)))
    _check("货架变了件数和路程天数也不动",
        int(_card_after.get(EconomyOrderConstants.FIELD_COUNT, 0)) == _count
        and int(_card_after.get(EconomyOrderConstants.FIELD_TRAVEL_DAYS, 0)) == _travel)

    # 存档往返之后还是同一个数
    var _save: Dictionary = WSData.get_save_data()
    WSData.economy_data = {}
    WSData.load_save_data(_save)
    var _card_reload: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
    _check("读档后卡上的赏金还是那个数",
        int(_card_reload.get(EconomyOrderConstants.FIELD_REWARD, 0)) == _reward,
        "读档后 " + str(_card_reload.get(EconomyOrderConstants.FIELD_REWARD, 0)))
    _set_shelf_count(_to_code, _goods_uid, _shelf_count_before)
    EconomyOrderUtils.clear_urgent_event()


# 9 座城里现在有几座城挂着急单卡（撤牌之后应该是 0）
func _count_urgent_cards() -> int :
    var _count: int = 0
    for _code: String in EconomyOrderUtils.get_order_location_code_list():
        if not EconomyOrderUtils.get_urgent_order(_code).is_empty():
            _count += 1
    return _count


# ------------------------------------------------------------------ 14. 布告栏订单页

func _test_board_ui() -> void :
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    WSData.system_counter = 0.0
    _set_money(200000)
    # 挑一座真的有单的城：加了保本门槛之后，个别城这一轮可能空板
    var _city: String = ""
    for _code: String in _city_codes:
        EconomyOrderUtils.generate_board(_code)
        if not EconomyOrderUtils.get_board_slots(_code).is_empty():
            _city = _code
            break
    _check("找到一座有单的城市（界面测试用）", _city != "", str(_city_codes))
    if _city == "":
        return
    var _slots: Array = EconomyOrderUtils.get_board_slots(_city)
    _check("城市板上有单（界面测试用）", not _slots.is_empty(), str(_slots.size()))

    var _ui: EconomyBountyBoardInterface = BOARD_SCENE.instantiate()
    add_child(_ui)
    _ui.init(_city)

    _check("城市布告栏有悬赏、订单、本地市集", _ui.get_tab_count() == 3 and _ui.has_market_tab() and _ui.tab_market_button.text == "本地市集", str(_ui.get_tab_count()))
    _check("城市布告栏有「订单」页签", _ui.has_order_tab())
    _check("打开时停在悬赏页", _ui.current_tab == EconomyBountyBoardInterface.TAB_BOUNTY)
    # 悬赏页顶上是悬赏自己的说明，卡要么有内容要么挂木牌（不留空页）
    _check("悬赏页顶上那行是悬赏说明",
        _ui.get_hint_text() == EconomyBountyTextConstants.HINT, _ui.get_hint_text())
    var _bounty_texts: Array = _ui.get_card_texts()
    var _bounty_ok: bool = true
    var _bounty_detail: String = ""
    for _texts: Array in _bounty_texts:
        var _joined_card: String = " | ".join(_texts)
        for _keyword: String in ["位置：", "强度：", "赏金：", "期限："]:
            if not _joined_card.contains(_keyword):
                _bounty_ok = false
                _bounty_detail += " 缺「" + _keyword + "」：" + _joined_card
    _check("悬赏页的卡还是原样（位置 / 强度 / 赏金 / 期限）",
        _bounty_ok and (not _bounty_texts.is_empty() or _ui.has_empty_signboard()),
        _bounty_detail + " 卡数 " + str(_bounty_texts.size()))
    # 切到订单页：行脚商 + 两行条件 + 灰色的「领执照」+ 卡片写着「要执照」
    _ui.press_tab(EconomyBountyBoardInterface.TAB_ORDER)
    _check("切到订单页", _ui.current_tab == EconomyBountyBoardInterface.TAB_ORDER)
    # B1: 板顶那一行必须是订单自己的说明（定稿 2.2 第 2 条），不是悬赏那句
    _check("订单页顶上那行是订单说明",
        _ui.get_hint_text() == EconomyOrderTextConstants.HINT_ORDER, _ui.get_hint_text())
    _check("订单页顶上那行不是悬赏说明",
        _ui.get_hint_text() != EconomyBountyTextConstants.HINT, _ui.get_hint_text())
    var _license_texts: Array = _ui.get_license_texts()
    var _license_joined: String = " | ".join(_license_texts)
    print("  [文案] 执照条：", _license_joined)
    _check("执照条写着「行商执照：行脚商」", _license_joined.contains("行商执照：行脚商"), _license_joined)
    _check("执照条写着下一档的条件（跑满 3 趟行商（0/3）、交 1000 德里）",
        _license_joined.contains("跑满 3 趟行商（0/3）") and _license_joined.contains("交 1000 德里"), _license_joined)
    var _license_button: Button = _ui.get_license_button()
    _check("有「领执照」按钮且条件没达成时是灰的",
        _license_button != null and str(_license_button.text) == EconomyOrderTextConstants.BTN_LICENSE
        and _license_button.disabled)

    _check("订单页的卡数等于板上的单数", _ui.get_order_card_count() == _slots.size(),
        "板上 " + str(_slots.size()) + " 界面 " + str(_ui.get_order_card_count()))
    var _order_texts: Array = _ui.get_order_card_texts()
    var _card_ok: bool = true
    var _card_detail: String = ""
    for _index in range(_order_texts.size()):
        var _joined: String = " | ".join(_order_texts[_index])
        print("  [文案] 订单卡 ", _index, "：", _joined)
        for _keyword: String in ["到 ", "卖 ", "赏金：", "押金：", "期限："]:
            if not _joined.contains(_keyword):
                _card_ok = false
                _card_detail += " 卡片" + str(_index) + "缺「" + _keyword + "」"
    _check("每张订单卡写着去哪、卖几件、赏金、押金、期限", _card_ok, _card_detail)
    var _button_texts: Array = _ui.get_order_button_texts()
    _check("没执照时按钮写着「要执照」",
        _button_texts.has(EconomyOrderTextConstants.BTN_NEED_LICENSE), str(_button_texts))

    # 领执照后按钮变成「接单」，点它能接
    EconomyOrderUtils.on_trip_settled()
    EconomyOrderUtils.on_trip_settled()
    EconomyOrderUtils.on_trip_settled()
    _ui.refresh()
    _check("条件达成后「领执照」按钮不再灰", not _ui.get_license_button().disabled)
    _ui.get_license_button().pressed.emit()
    _check("点「领执照」后变成小商人", EconomyOrderUtils.get_license_tier() == 1)
    _check("领完执照后按钮写着「接单」",
        _ui.get_order_button_texts().has(EconomyOrderTextConstants.BTN_ACCEPT), str(_ui.get_order_button_texts()))

    var _money_before: int = WSData.get_player_money()
    var _deposit: int = int(EconomyOrderUtils.get_board_slots(_city)[0].get(EconomyOrderConstants.FIELD_DEPOSIT, 0))
    var _pressed: bool = _ui.press_order_button_by_text(EconomyOrderTextConstants.BTN_ACCEPT)
    _check("点「接单」成功", _pressed and EconomyOrderUtils.get_active_order_count() == 1,
        "进行中 " + str(EconomyOrderUtils.get_active_order_count()))
    _check("点「接单」后扣了押金", WSData.get_player_money() == _money_before - _deposit,
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()) + " 押金 " + str(_deposit))

    # 进行中的订单卡：已卖 0/N 件 + 放弃订单（要再确认一次）
    var _active_texts: Array = _ui.get_order_card_texts()
    var _has_sold_row: bool = false
    for _texts: Array in _active_texts:
        if (" | ".join(_texts)).contains("已卖 0/"):
            _has_sold_row = true
    _check("进行中的订单卡写着「已卖 0/N 件」", _has_sold_row, str(_active_texts))
    _check("进行中的订单卡有「放弃订单」按钮",
        _ui.get_order_button_texts().has(EconomyOrderTextConstants.BTN_ABANDON), str(_ui.get_order_button_texts()))
    # 面板高度靠「并成一行」压下来：赏金和押金同一行、期限和已卖同一行。
    # 这里不断言绝对高度：测试里这块界面没挂在真实布告栏的父节点下，拿不到那套主题，
    # 字号比真实界面大一档（标签 36 vs 28、按钮 62 vs 40），量出来的数不能代表屏幕。
    # 真实屏幕上的高度在实拍脚本里量（EconOrderShots._report_panel_fit）。
    var _reward_deposit_same_row: bool = false
    var _deadline_sold_same_row: bool = false
    for _texts: Array in _active_texts:
        for _line: String in _texts:
            if _line.contains("赏金：") and _line.contains("押金："):
                _reward_deposit_same_row = true
            if _line.contains("期限：") and _line.contains("已卖 "):
                _deadline_sold_same_row = true
    _check("板上卡的赏金和押金并成一行", _reward_deposit_same_row, str(_active_texts))
    _check("进行中卡的期限和已卖并成一行", _deadline_sold_same_row, str(_active_texts))
    _ui.press_order_button_by_text(EconomyOrderTextConstants.BTN_ABANDON)
    _check("点「放弃订单」先弹确认框", _ui.is_abandon_confirm_visible())
    _ui.press_abandon_confirm()
    _check("确认放弃后订单作废", EconomyOrderUtils.get_active_order_count() == 0)
    _check("确认放弃后不再显示放弃按钮",
        not _ui.get_order_button_texts().has(EconomyOrderTextConstants.BTN_ABANDON), str(_ui.get_order_button_texts()))

    # 切回悬赏页：执照条收起，还是原来的悬赏内容
    _ui.press_tab(EconomyBountyBoardInterface.TAB_BOUNTY)
    _check("切回悬赏页", _ui.current_tab == EconomyBountyBoardInterface.TAB_BOUNTY)
    _check("切回悬赏页后板顶换回悬赏说明",
        _ui.get_hint_text() == EconomyBountyTextConstants.HINT, _ui.get_hint_text())
    _ui._on_close_button_pressed()
    _check("点关闭后界面隐藏", not _ui.visible)
    _ui.queue_free()

    # 村庄布告栏：没有订单页签
    if _village_code != "":
        var _village_ui: EconomyBountyBoardInterface = BOARD_SCENE.instantiate()
        add_child(_village_ui)
        _village_ui.init(_village_code)
        _check("村庄布告栏没有「订单」页签", not _village_ui.has_order_tab())
        _check("村庄布告栏有悬赏和本地市集", _village_ui.get_tab_count() == 2 and _village_ui.has_market_tab() and _village_ui.tab_market_button.text == "本地市集", str(_village_ui.get_tab_count()))
        _village_ui.queue_free()


# ------------------------------------------------------------------ 15. 大地图标记

func _test_marker() -> void :
    var _accepted: Dictionary = await _prepare_accepted_small_order()
    if _accepted.is_empty():
        return

    var _dest_code: String = str(_accepted["dest_code"])
    var _goods_uid: String = str(_accepted["goods_uid"])
    var _count: int = int(_accepted["count"])
    var _track_id: String = str(_accepted["track_id"])

    _mworld._econ_track_marker_root_node.refresh()
    var _marker: EconomyTrackMarker = _mworld._econ_track_marker_root_node.get_marker(_track_id)
    _check("接单后大地图上出现这条目标的标记", _marker != null)
    if _marker == null:
        return

    var _point: Vector2 = GlobalLocationData.get_location_point(_dest_code)
    _check("标记挂在目的城头上方 200 像素（比价牌 160 高）",
        _marker.global_position.is_equal_approx(_point + Vector2(0, -EconomyOrderConstants.MARKER_OFFSET_Y)),
        str(_marker.global_position) + " 城 " + str(_point))
    _check("标记上写着「卖 N 件货」和大概几天",
        _marker.get_label_text().contains("卖 " + str(_count) + " 件"),
        _marker.get_label_text())
    var _cover_path: String = EconomyPriceUtils.get_goods_cover_path(_goods_uid)
    _check("标记图标换成那件货的图标",
        _marker.icon_node.texture != null and _marker.icon_node.texture.resource_path == _cover_path,
        str(_marker.icon_node.texture.resource_path if _marker.icon_node.texture != null else "null"))
    _check("货物图标缩到 32（64 的图 ×0.5）",
        is_equal_approx(_marker.icon_node.scale.x, EconomyOrderConstants.MARKER_ICON_SCALE),
        str(_marker.icon_node.scale))


# ------------------------------------------------------------------ 20. 大地图上的执照旗子（M4 第 5 步）

func _test_flag() -> void :
    var _root: EconomyTrackMarkerRoot = _mworld._econ_track_marker_root_node
    var _flag: EconomyCaravanFlag = _root.get_flag()
    _check("标记总管里挂了一面执照旗子", _flag != null and is_instance_valid(_flag))
    if _flag == null:
        return
    # 只挂一面：refresh() 反复跑也不会多长出来
    _root.refresh()
    var _flag_count: int = 0
    for _child in _root.get_children():
        if _child is EconomyCaravanFlag:
            _flag_count += 1
    _check("旗子只挂一面（不重复挂）", _flag_count == 1, str(_flag_count))

    var _team: MWTeam = WSData.get_player_team_node()
    _check("玩家队伍在", _team != null)
    if _team == null:
        return
    # 测试世界不走「出城」那套流程，队伍默认可能是藏着的；旗子只在队伍在图上时挂
    _team.show()

    # ① 没执照：不显示
    _set_license_tier(EconomyOrderConstants.LICENSE_FOOT)
    _flag.update_flag()
    _check("没执照时旗子不显示", not _flag.visible)

    # ② 小商人：绿旗
    _set_license_tier(EconomyOrderConstants.LICENSE_SMALL)
    _flag.update_flag()
    _check("小商人时旗子显示", _flag.visible)
    _check("小商人用 banner_24_02.png",
        _flag.texture != null and _flag.texture.resource_path.contains("banner_24_02"),
        str(_flag.texture.resource_path if _flag.texture != null else "null"))

    # ③ 商队主：金旗
    _set_license_tier(EconomyOrderConstants.LICENSE_CARAVAN)
    _flag.update_flag()
    _check("商队主时旗子显示", _flag.visible)
    _check("商队主用 banner_24_03.png",
        _flag.texture != null and _flag.texture.resource_path.contains("banner_24_03"),
        str(_flag.texture.resource_path if _flag.texture != null else "null"))

    # ④ 跟着玩家队伍走：挪一下队伍，下一帧旗子跟到新位置
    var _team_pos: Vector2 = _team.global_position
    _flag.update_flag()
    _check("旗子挂在队伍头上（队伍位置 + 偏移）",
        _flag.global_position.is_equal_approx(_team_pos + EconomyCaravanFlag.OFFSET),
        str(_flag.global_position) + " 队伍 " + str(_team_pos))
    _team.global_position = _team_pos + Vector2(37, 11)
    await get_tree().process_frame
    _check("队伍挪了旗子跟着挪",
        _flag.global_position.is_equal_approx(_team.global_position + EconomyCaravanFlag.OFFSET),
        str(_flag.global_position) + " 队伍 " + str(_team.global_position))
    _team.global_position = _team_pos
    await get_tree().process_frame

    # ⑤ 不压队伍头像和名字：旗子的矩形和名字行、头像框都不相交
    var _name_row: Control = _team.get_node_or_null("InfoRoot/TopInfoRoot")
    var _avatar: Control = _team.get_node_or_null("Shape/AvatarFrame")
    _check("找得到队伍名字行和头像框", _name_row != null and _avatar != null)
    if _name_row == null or _avatar == null:
        return
    var _flag_rect: Rect2 = _flag.get_world_rect()
    var _name_rect: Rect2 = _name_row.get_global_rect()
    var _avatar_rect: Rect2 = _avatar.get_global_rect()
    print("  [旗子] 旗子 ", _flag_rect, " 名字行 ", _name_rect, " 头像框 ", _avatar_rect)
    _check("旗子不压队伍名字", not _flag_rect.intersects(_name_rect),
        str(_flag_rect) + " vs " + str(_name_rect))
    _check("旗子不压队伍头像", not _flag_rect.intersects(_avatar_rect),
        str(_flag_rect) + " vs " + str(_avatar_rect))
    _check("旗子整面在名字行上方", _flag_rect.end.y <= _name_rect.position.y,
        str(_flag_rect.end.y) + " vs " + str(_name_rect.position.y))
    _check("旗子整面在头像框上方", _flag_rect.end.y <= _avatar_rect.position.y,
        str(_flag_rect.end.y) + " vs " + str(_avatar_rect.position.y))

    # ⑥ 队伍不在图上（进城）时旗子收起来
    _team.hide()
    _flag.update_flag()
    _check("队伍藏起来（进城）时旗子也收起", not _flag.visible)
    _team.show()
    _flag.update_flag()
