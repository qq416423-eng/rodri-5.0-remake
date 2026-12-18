# 经营支柱 M4 行商 2.0（v3 回归原版融合版）单元测试
#
# 核对：
#   1. 原版马市 4 档真实载具（BSCarriageData）：价格/载重/减速权衡/备注/图标、与 TeamInfo 一致
#   2. 货物 4 种特性分类与原版物品说明接入
#   3. 100% 复用原版城镇关系（4 档身份）：货铺租金/寄售抽成/情报费折扣与加价/高级订单拦截/日上限/违约扣关系声望/40天缓降底线14
#   4. 王国宣战与议和联动原版 EconomyPriceUtils 真实价格修正（剔除本城特产）
#   5. 8 路上小事件 + 1 债主回响（零凭空印钞，真实保质期衰减/真实扣粮/真实随行兵威慑/真实货值抽税）
#   6. M6 队伍单兵成本对比汇总（正式兵 + 临时雇佣兵）
#   7. v1/v2 -> v3 温和存档迁移（虚拟车队折算真实载具）、空存档兼容、RNG 隔离与扩展注册
extends Node

var _pass: int = 0
var _fail: int = 0
var _city_a: String = ""
var _city_b: String = ""
var _city_c: String = ""


func _ready() -> void:
    _setup_data()
    _test_carriages_and_bag_summary()
    _test_cargo_traits()
    _test_vanilla_city_relation_tiers()
    _test_war_peace_price_modifiers()
    _test_road_events_zero_freebie()
    _test_refugee_aid_payment()
    _test_voluntary_services()
    _test_merchant_loan_retry()
    _test_intel_without_quote()
    _test_trade_risks()
    _test_m6_unit_cost_summary()
    _test_migration_and_rng_isolation()
    print("ECON_TRADE2_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _setup_data() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "行商测试"
    WSData.init_player(_character)
    WSData.system_counter = 20.0
    WSData.economy_data = {}
    WSData.player_data.money = 30000
    WSData.player_data.goods = []
    WSData.player_data.morale = 60.0
    EconomyOrderUtils.clear_all_orders()
    EconomyTrade2Utils.clear_custom_registries()

    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])

    var _cities: Array = []
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY \
                and EconomyPriceUtils.has_grocery(_code):
            _cities.append(_code)
            if _cities.size() >= 3:
                break
    _city_a = str(_cities[0])
    _city_b = str(_cities[1])
    _city_c = str(_cities[2])
    _check("找到 3 座有杂货铺的城市", _city_a != "" and _city_b != "" and _city_c != "")


func _make_soldier(_uid: String = "regular_soldier_0039") -> Dictionary:
    return {
        "uid": _uid,
        "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
    }


func _set_city_rel(_city: String, _target: int) -> void:
    WSLocationData.get_city_data(_city)["player_relation_value"] = float(_target)


# ------------------------------------------------------------------ 1. 马市 4 档载具与载重摘要

func _test_carriages_and_bag_summary() -> void:
    var _uids: Array = [
        EconomyTrade2Constants.CARRIAGE_UID_DONKEY,
        EconomyTrade2Constants.CARRIAGE_UID_CART,
        EconomyTrade2Constants.CARRIAGE_UID_COVERED,
        EconomyTrade2Constants.CARRIAGE_UID_HEAVY,
    ]
    for _uid: String in _uids:
        var _def: Dictionary = GlobalBsPart.bs_part_dic.get(_uid, {})
        _check("马市载具已注册: " + _uid, not _def.is_empty(), str(_def))
        _check("载具归属原版载具分类: " + _uid,
            WeaponTypeConstants.get_stype(_uid) == WeaponTypeConstants.STYPE_ENUM.CARRIAGE)
        var _cover: String = str(_def.get("cover_path", ""))
        _check("载具图标资源存在: " + _uid, _cover != "" and ResourceLoader.exists(_cover), _cover)

    var _d2: Dictionary = GlobalBsPart.bs_part_dic[EconomyTrade2Constants.CARRIAGE_UID_DONKEY]
    var _d1: Dictionary = GlobalBsPart.bs_part_dic[EconomyTrade2Constants.CARRIAGE_UID_CART]
    var _d3: Dictionary = GlobalBsPart.bs_part_dic[EconomyTrade2Constants.CARRIAGE_UID_COVERED]
    var _d4: Dictionary = GlobalBsPart.bs_part_dic[EconomyTrade2Constants.CARRIAGE_UID_HEAVY]

    _check("载具价格梯度正确 (700 < 2500 < 5800 < 9500)",
        int(_d2.price) == 700 and int(_d1.price) == 2500 and int(_d3.price) == 5800 and int(_d4.price) == 9500,
        str([_d2.price, _d1.price, _d3.price, _d4.price]))
    _check("载具载重梯度正确 (120 < 300 < 480 < 850)",
        int(_d2.carrying_capacity) == 120 and int(_d1.carrying_capacity) == 300 \
        and int(_d3.carrying_capacity) == 480 and int(_d4.carrying_capacity) == 850)
    _check("载具移速权衡正确（篷布车轻快 0.10 < 马车 0.15 < 重车 0.20 < 驮驴 0.22）",
        float(_d3.speed_reduction) < float(_d1.speed_reduction) \
        and float(_d1.speed_reduction) < float(_d4.speed_reduction) \
        and float(_d4.speed_reduction) < float(_d2.speed_reduction))

    var _c3: Dictionary = GoodsUtils.get_content(_d3)
    var _c4: Dictionary = GoodsUtils.get_content(_d4)
    _check("篷布商车原版说明显示防雨特性", str(_c3.get("special_content", "")).contains("防雨"), str(_c3))
    _check("双辕重车原版说明显示重货权衡", str(_c4.get("special_content", "")).contains("载重"), str(_c4))

    # 背包无载具 → 徽章 0 档
    WSData.player_data.goods = []
    _check("空包车队外观档位为 0", EconomyTrade2Utils.get_player_carriage_tier() == 0)
    _check("无篷布车时防雨判定为 false", not bool(EconomyTrade2Utils.summarize_bag().get("has_rain_cover", false)))

    # 1 匹驮驴 (cap 120) → 1 档
    WSData.player_data.goods = [{"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_DONKEY}, "count": 1}]
    _check("带驮驴外观升至 1 档", EconomyTrade2Utils.get_player_carriage_tier() == 1)

    # 1 辆木轮马车 (cap 300) → 2 档
    WSData.player_data.goods = [{"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_CART}, "count": 1}]
    _check("带木轮马车外观升至 2 档", EconomyTrade2Utils.get_player_carriage_tier() == 2)

    # 1 辆篷布商车 + 1 匹驮驴 (cap 600) → 3 档 & 防雨 true
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_DONKEY}, "count": 1},
    ]
    _check("篷布+驮驴外观升至 3 档", EconomyTrade2Utils.get_player_carriage_tier() == 3)
    _check("带篷布商车防雨判定为 true", bool(EconomyTrade2Utils.summarize_bag().get("has_rain_cover", false)))

    # 1 篷布 + 1 重车 (cap 1330) → 4 档
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1},
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_HEAVY}, "count": 1},
    ]
    _check("篷布+重车外观升至 4 档", EconomyTrade2Utils.get_player_carriage_tier() == 4)

    # 超载判定（带 1 匹驮驴 cap=120 + 10 件重铁 weight=20*10=200）
    WSData.player_data.goods = [
        {"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_DONKEY}, "count": 1},
        {"item": {"uid": "commodity_0001"}, "count": 10},
    ]
    var _sum: Dictionary = EconomyTrade2Utils.summarize_bag()
    _check("summarize_bag 正确识别超载 (weight > cap)",
        bool(_sum.get("overloaded", false)) and int(_sum.get("carrying_capacity", 0)) == 120,
        str(_sum))


# ------------------------------------------------------------------ 2. 货物 4 特性

func _test_cargo_traits() -> void:
    _check("沙漠红宝石归为稀罕严查",
        EconomyTrade2Utils.get_goods_trait("commodity_0027") == EconomyTrade2Constants.TRAIT_CONTRABAND)
    _check("遗忘之水归为稀罕严查",
        EconomyTrade2Utils.get_goods_trait("commodity_0032") == EconomyTrade2Constants.TRAIT_CONTRABAND)
    _check("稀罕货物品提示非空且含严查说明",
        EconomyTrade2Utils.get_goods_trait_remark("commodity_0027").contains("稀罕严查"))

    var _found_heavy: bool = false
    var _found_light: bool = false
    var _found_perish: bool = false
    for _uid: String in GlobalBsPart.bs_part_dic.keys():
        var _t: String = EconomyTrade2Utils.get_goods_trait(_uid)
        if _t == EconomyTrade2Constants.TRAIT_HEAVY:
            _found_heavy = true
        elif _t == EconomyTrade2Constants.TRAIT_LIGHT:
            _found_light = true
        elif _t == EconomyTrade2Constants.TRAIT_PERISHABLE:
            _found_perish = true
    _check("商品与食物表覆盖重货/轻货/易腐 3 类特性", _found_heavy and _found_light and _found_perish,
        str([_found_heavy, _found_light, _found_perish]))


# ------------------------------------------------------------------ 3. 原版城镇关系驱动 4 档身份

func _test_vanilla_city_relation_tiers() -> void:
    # 关系 0 = 陌生人（与原版完全一致，不破坏基线）
    _set_city_rel(_city_a, 0)
    var _base_rent: int = EconomyShopUtils.get_rent_price(_city_a)
    _check("关系 0 档位为陌生人",
        EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_STRANGER)
    _check("关系 0 货铺租金系数 1.0 / 寄售抽成 0.30 / 情报费 1.0 / 允许高单",
        is_equal_approx(EconomyTrade2Utils.get_shop_rent_multiplier(_city_a), 1.0) \
        and is_equal_approx(EconomyConsignUtils.get_cut_ratio(_city_a), 0.30) \
        and is_equal_approx(EconomyTrade2Utils.get_intel_fee_multiplier(_city_a), 1.0) \
        and EconomyTrade2Utils.is_high_order_allowed(_city_a))

    # 关系 -10 = 不受欢迎（双向代价）
    _set_city_rel(_city_a, -10)
    _check("关系 -10 档位为不受欢迎",
        EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_HOSTILE)
    _check("关系 -10 情报费加价 1.50 且禁接中单/急单",
        is_equal_approx(EconomyTrade2Utils.get_intel_fee_multiplier(_city_a), 1.50) \
        and not EconomyTrade2Utils.is_high_order_allowed(_city_a))

    # 订单拦截：中单被拦截 reason="relation"，小单仍可接
    EconomyOrderUtils.get_license()["tier"] = EconomyOrderConstants.LICENSE_CARAVAN
    var _mid_order: Dictionary = {
        EconomyOrderConstants.FIELD_TIER: EconomyOrderConstants.TIER_MID,
        EconomyOrderConstants.FIELD_DEPOSIT: 50,
    }
    var _small_order: Dictionary = {
        EconomyOrderConstants.FIELD_TIER: EconomyOrderConstants.TIER_SMALL,
        EconomyOrderConstants.FIELD_DEPOSIT: 50,
    }
    _check("敌对城拦截中单返回 relation",
        EconomyOrderUtils.get_accept_block_reason(_mid_order, _city_a) == "relation",
        EconomyOrderUtils.get_accept_block_reason(_mid_order, _city_a))
    _check("敌对城小单仍允许接取",
        EconomyOrderUtils.get_accept_block_reason(_small_order, _city_a) == "")

    # 关系 15 = 熟客
    _set_city_rel(_city_a, 15)
    _check("关系 15 档位为熟客",
        EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_REGULAR)
    _check("熟客货铺租金真实打 9 折",
        EconomyShopUtils.get_rent_price(_city_a) == int(round(float(_base_rent) * 0.90)),
        str(EconomyShopUtils.get_rent_price(_city_a)) + " vs " + str(_base_rent))
    _check("熟客寄售抽成降至 24%",
        is_equal_approx(EconomyConsignUtils.get_cut_ratio(_city_a), 0.24))
    _check("熟客情报费 8 折",
        is_equal_approx(EconomyTrade2Utils.get_intel_fee_multiplier(_city_a), 0.80))

    # 关系 45 = 贵宾
    _set_city_rel(_city_a, 45)
    _check("关系 45 档位为贵宾",
        EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_VIP)
    _check("贵宾货铺租金真实打 8 折",
        EconomyShopUtils.get_rent_price(_city_a) == int(round(float(_base_rent) * 0.80)))
    _check("贵宾寄售抽成降至 20%",
        is_equal_approx(EconomyConsignUtils.get_cut_ratio(_city_a), 0.20))
    _check("贵宾情报费半价 0.50（不白嫖）",
        is_equal_approx(EconomyTrade2Utils.get_intel_fee_multiplier(_city_a), 0.50))

    # 跨城盈利结算：目的城关系 +1（每天每城限 +1，绝不凭空发钱）
    _set_city_rel(_city_b, 5)
    var _money_before: int = WSData.get_player_money()
    var _trip: Dictionary = {
        "buy_location_code": _city_a,
        "sell_location_code": _city_b,
        EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT: 400,
    }
    EconomyTrade2Utils.on_trip_settled(_trip)
    _check("盈利跑商后目的城原版关系 +1 且不凭空印钞",
        EconomyTrade2Utils.get_city_relation(_city_b) == 6 and WSData.get_player_money() == _money_before)
    EconomyTrade2Utils.on_trip_settled(_trip)
    _check("同日同城再次结算不重复刷关系",
        EconomyTrade2Utils.get_city_relation(_city_b) == 6)

    # 订单完成 +3 / 急单 +5 / 违约 -2 关系 & -1 声望（走原版 plus_player_relation_value 曲线）
    var _rel_before_ord: int = EconomyTrade2Utils.get_city_relation(_city_b)
    EconomyTrade2Utils.on_order_completed(_city_b, false)
    var _rel_after_ord: int = EconomyTrade2Utils.get_city_relation(_city_b)
    _check("完成普通订单原版关系上升", _rel_after_ord > _rel_before_ord,
        "%d -> %d" % [_rel_before_ord, _rel_after_ord])
    EconomyTrade2Utils.on_order_completed(_city_b, true)
    var _rel_after_urg: int = EconomyTrade2Utils.get_city_relation(_city_b)
    _check("完成急单原版关系继续上升且高于普通单", _rel_after_urg > _rel_after_ord,
        "%d -> %d" % [_rel_after_ord, _rel_after_urg])

    WSData.plus_player_reputation_value(10.0)
    var _rep_before: int = WSData.get_player_reputation_value_int()
    EconomyTrade2Utils.on_order_failed(_city_b)
    _check("订单违约扣目的城关系与玩家声望 -1",
        EconomyTrade2Utils.get_city_relation(_city_b) < _rel_after_urg \
        and WSData.get_player_reputation_value_int() == _rep_before - 1,
        "rel=%d<%d rep=%d" % [EconomyTrade2Utils.get_city_relation(_city_b), _rel_after_urg, WSData.get_player_reputation_value_int()])

    # 40 天宽限后每 15 天缓降 -1，止步于底线 14
    _set_city_rel(_city_c, 18)
    EconomyTrade2Utils.on_order_completed(_city_c, false) # 记录交易日 day=20
    var _rel_decay_start: int = EconomyTrade2Utils.get_city_relation(_city_c)
    # 推到 day=20+40+15=75 -> 降 1
    WSData.system_counter = 75.0
    EconomyTrade2Utils._decay_city_relations(75)
    _check("超过 40+15 天未往来关系缓降 -1", EconomyTrade2Utils.get_city_relation(_city_c) == _rel_decay_start - 1,
        "%d -> %d" % [_rel_decay_start, EconomyTrade2Utils.get_city_relation(_city_c)])
    # 连续推进到很远，确认止步在 14 不掉成负数
    for _d in range(90, 300, 15):
        EconomyTrade2Utils._decay_city_relations(_d)
    _check("关系缓降严格止步于底线 14", EconomyTrade2Utils.get_city_relation(_city_c) == 14,
        str(EconomyTrade2Utils.get_city_relation(_city_c)))
    WSData.system_counter = 20.0


# ------------------------------------------------------------------ 4. 王国战乱/停战真实价格修正

func _test_war_peace_price_modifiers() -> void:
    # 找出两个实际拥有城市的国家
    var _country_list: Array = []
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        var _cc: String = LocationUtils.get_belong_country(_code)
        if not StringUtils.is_empty(_cc) and not _country_list.has(_cc):
            _country_list.append(_cc)
            if _country_list.size() >= 2:
                break
    _check("找到 2 个拥有城市的王国", _country_list.size() == 2, str(_country_list))
    if _country_list.size() < 2:
        return

    var _c1: String = str(_country_list[0])
    var _c2: String = str(_country_list[1])
    var _war_added: int = EconomyTrade2Utils.on_country_war_started(_c1, _c2)
    _check("两国宣战写入至少 1 条战时紧缺行情", _war_added >= 1, str(_war_added))

    var _war_mods: int = 0
    var _specialty_hit: bool = false
    for _rec in EconomyPriceUtils.get_price_modifiers():
        if _rec is Dictionary and str(_rec.get(EconomyConstants.PRICE_MODIFIER_FIELD_REASON, "")) == EconomyTrade2Constants.PRICE_REASON_WAR:
            _war_mods += 1
            var _city: String = str(_rec.get(EconomyConstants.PRICE_MODIFIER_FIELD_LOCATION, ""))
            var _uid: String = str(_rec.get(EconomyConstants.PRICE_MODIFIER_FIELD_GOODS, ""))
            if EconomyPriceUtils.get_local_specialty_uid_list(_city).has(_uid):
                _specialty_hit = true
    _check("战时行情真实写入 EconomyPriceUtils 修正表且避开本城特产",
        _war_mods >= 1 and not _specialty_hit, "mods=" + str(_war_mods))

    var _peace_added: int = EconomyTrade2Utils.on_country_peace_reached(_c1, _c2)
    _check("两国议和写入战后重建行情", _peace_added >= 1, str(_peace_added))
    var _remain_war: int = 0
    var _peace_mods: int = 0
    for _rec in EconomyPriceUtils.get_price_modifiers():
        if not (_rec is Dictionary):
            continue
        var _reason: String = str(_rec.get(EconomyConstants.PRICE_MODIFIER_FIELD_REASON, ""))
        if _reason == EconomyTrade2Constants.PRICE_REASON_WAR:
            _remain_war += 1
        elif _reason == EconomyTrade2Constants.PRICE_REASON_PEACE:
            _peace_mods += 1
    _check("议和撤除战时高价并切为战后重建紧缺", _remain_war == 0 and _peace_mods >= 1,
        "war=" + str(_remain_war) + " peace=" + str(_peace_mods))


# ------------------------------------------------------------------ 5. 8 路上小事件 + 1 债主回响（零印钞）

func _test_road_events_zero_freebie() -> void:
    # 5a. 急雨淋货：选 1 冒雨赶路 -> 食物真实保质期 -3 天；有篷布商车选 0 -> 免花钱且保质期不变
    var _perish_uid: String = "food_0001"
    for _uid: String in GlobalBsPart.bs_part_dic.keys():
        if EconomyTrade2Utils.get_goods_trait(_uid) == EconomyTrade2Constants.TRAIT_PERISHABLE:
            _perish_uid = _uid
            break
    var _init_shelf: int = 12
    WSData.player_data.goods = [{
        "item": {"uid": _perish_uid},
        "count": 2,
        "detail": [
            {"consumption": 100, "shelf_life": _init_shelf},
            {"consumption": 100, "shelf_life": _init_shelf},
        ],
    }]
    EconomyTrade2Utils.trigger_road_event("damp_cargo", _city_a)
    var _res_wet: Dictionary = EconomyTrade2Utils.resolve_road_event(1)
    var _after_shelf: int = int(WSData.player_data.goods[0]["detail"][0]["shelf_life"])
    _check("无篷布商车冒雨赶路真实扣减食物保质期 (-3 天)",
        bool(_res_wet.get("ok", false)) and _after_shelf == _init_shelf - 3,
        "after=" + str(_after_shelf))

    # 装备篷布商车选 0 护货：免花钱且保质期丝毫不变
    WSData.player_data.goods.append({"item": {"uid": EconomyTrade2Constants.CARRIAGE_UID_COVERED}, "count": 1})
    var _m_rain: int = WSData.get_player_money()
    EconomyTrade2Utils.trigger_road_event("damp_cargo", _city_a)
    var _res_dry: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
    var _dry_shelf: int = int(WSData.player_data.goods[0]["detail"][0]["shelf_life"])
    _check("带篷布商车遇急雨免花钱护住保质期",
        bool(_res_dry.get("ok", false)) and _dry_shelf == _after_shelf and WSData.get_player_money() == _m_rain,
        "dry=" + str(_dry_shelf))

    # 5b. 响马拦路：同人数不同战力与货值
    WSData.player_data.team = [SoldierUtils.get_player_hero_json()]
    WSData.player_data.goods = [{"item": {"uid": "commodity_0008"}, "count": 2}]
    var _m_before_b1: int = WSData.get_player_money()
    EconomyTrade2Utils.trigger_road_event("bandit_toll", _city_a)
    var _res_b1: Dictionary = EconomyTrade2Utils.resolve_road_event(1)
    _check("兵力不足硬顶响马会吃亏扣钱",
        bool(_res_b1.get("ok", false)) and WSData.get_player_money() < _m_before_b1)

    WSData.player_data.team = []
    for _i in range(18):
        WSData.player_data.team.append(_make_soldier("regular_soldier_0001"))
    var _event := {"id":"bandit_toll", "near_city_code":_city_a}
    _check("18 名新兵无法吓退响马", EconomyTrade2Utils.evaluate_event_choices(_event)[1].status == "risk")
    WSData.player_data.team = []
    for _i in range(18):
        WSData.player_data.team.append(_make_soldier())
    _check("18 名精兵威慑成功", EconomyTrade2Utils.evaluate_event_choices(_event)[1].status == "pass")
    var _m_before_b2: int = WSData.get_player_money()
    EconomyTrade2Utils.trigger_road_event("bandit_toll", _city_a)
    var _res_b2: Dictionary = EconomyTrade2Utils.resolve_road_event(1)
    _check("满编真实士兵威慑响马平安过路且不凭空印钞",
        bool(_res_b2.get("ok", false)) and WSData.get_player_money() == _m_before_b2)

    # 5c. 落难商旅借 60，到期只收回本金 + 真实商情。
    var _m_lend: int = WSData.get_player_money()
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", _city_a)
    var _res_lend: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
    _check("借给落难同行 60 德里准确扣款",
        bool(_res_lend.get("ok", false)) and WSData.get_player_money() == _m_lend - 60)

    WSData.system_counter = 20.0 + float(EconomyTrade2Constants.ECHO_DELAY_DAYS)
    var _ev_echo: Dictionary = EconomyTrade2Utils.trigger_road_event("", _city_a)
    _check("借款到期后触发还钱回响", str(_ev_echo.get("id", "")) == "echo_merchant_repay",
        str(_ev_echo.get("id", "")))
    var _m_echo: int = WSData.get_player_money()
    var _res_echo: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
    _check("债主回响严格归还 60 本金（绝不凭空多给钱）",
        bool(_res_echo.get("ok", false)) and WSData.get_player_money() == _m_echo + 60)

    # 5d. 难民分粮：真实扣减食物 3 份，原版城镇关系上升
    WSData.player_data.goods = [{
        "item": {"uid": _perish_uid},
        "count": 5,
        "detail": [
            {"consumption": 100, "shelf_life": 10},
            {"consumption": 100, "shelf_life": 10},
            {"consumption": 100, "shelf_life": 10},
            {"consumption": 100, "shelf_life": 10},
            {"consumption": 100, "shelf_life": 10},
        ],
    }]
    _set_city_rel(_city_a, 10)
    EconomyTrade2Utils.trigger_road_event("refugee_aid", _city_a)
    var _res_ref: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
    var _food_left: int = int(WSData.player_data.goods[0]["count"])
    _check("难民分粮真实扣 3 份口粮并涨原版城镇关系",
        bool(_res_ref.get("ok", false)) and _food_left == 2 \
        and EconomyTrade2Utils.get_city_relation(_city_a) > 10,
        "food=" + str(_food_left) + " rel=" + str(EconomyTrade2Utils.get_city_relation(_city_a)))

    # 5e. 稀罕货巡逻抽税：无稀罕货时绝不被抽取；带稀罕货时按 10% 真实货值收税
    WSData.player_data.goods = [{"item": {"uid": "commodity_0001"}, "count": 2}]
    var _picked_contraband: bool = false
    for _step in range(20):
        if EconomyTrade2Utils.pick_road_event_id({}, float(_step) / 20.0) == "patrol_contraband":
            _picked_contraband = true
            break
    _check("未携带稀罕货时不会抽到巡逻严查", not _picked_contraband)

    WSData.player_data.goods = [{"item": {"uid": "commodity_0027"}, "count": 2}]
    _set_city_rel(_city_a, 0)
    EconomyOrderUtils.get_license()["tier"] = 0
    var _m_patrol: int = WSData.get_player_money()
    EconomyTrade2Utils.trigger_road_event("patrol_contraband", _city_a)
    var _res_patrol: Dictionary = EconomyTrade2Utils.resolve_road_event(1)
    _check("带稀罕货走私盘查按真实货值交税扣款",
        bool(_res_patrol.get("ok", false)) and WSData.get_player_money() < _m_patrol)

    # 5f. 暂缓 / 恢复事件
    EconomyTrade2Utils.trigger_road_event("broken_bridge", _city_a)
    EconomyTrade2Utils.set_pending_event_deferred(true)
    _check("暂缓状态标志生效", EconomyTrade2Utils.is_pending_event_deferred())
    var _res_br: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
    _check("处理暂缓事件后清空队列", bool(_res_br.get("ok", false)) and not EconomyEventUtils.has_active_event())


# ------------------------------------------------------------------ 6. M6 单兵成本对比

func _test_refugee_aid_payment() -> void:
    for _food_count in [0, 1, 2, 3]:
        for _cash in [0, 59, 60, 100]:
            _set_city_rel(_city_a, 10)
            WSData.player_data.money = _cash
            WSData.player_data.goods = []
            if _food_count > 0:
                GoodsUtils.add_goods(WSData.get_player_goods(), "food_0001", _food_count)
                FoodUtils.replace_food_detail_data(WSData.get_player_goods())
            var _rep: int = WSData.get_player_reputation_value_int()
            var _resolved: int = EconomyEventUtils.get_resolved_count()
            var _event: Dictionary = EconomyTrade2Utils.trigger_road_event("refugee_aid", _city_a)
            var _choice: Dictionary = EconomyTrade2Utils.evaluate_event_choices(_event)[0]
            var _paid: bool = _food_count >= 3 or _cash >= 60
            var _result: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
            var _left_food: int = _food_count - 3 if _food_count >= 3 else _food_count
            var _left_cash: int = _cash - 60 if _food_count < 3 and _paid else _cash
            var _relation: int = int(10.0 + ComputeUtils.compute_real_location_relation_value_plus(10.0, 2.0)) if _paid else 10
            _check("难民救助支付核对（%d 份粮，%d 德里）" % [_food_count, _cash],
                bool(_choice.get("disabled", false)) != _paid
                and bool(_result["ok"]) == _paid
                and EconomyTrade2Utils._count_edible_food() == _left_food
                and WSData.get_player_money() == _left_cash
                and WSData.get_player_reputation_value_int() == _rep + (2 if _paid else 0)
                and EconomyTrade2Utils.get_city_relation(_city_a) == _relation
                and EconomyEventUtils.get_resolved_count() == _resolved + (1 if _paid else 0)
                and EconomyEventUtils.has_active_event() != _paid)
            if not _paid:
                EconomyTrade2Utils.resolve_road_event(1)


func _test_voluntary_services() -> void:
    WSData.save_my_goods([])
    for _case: Dictionary in [{"id": "broken_bridge", "fee": 80}, {"id": "damp_cargo", "fee": 60}]:
        var _fee: int = int(_case["fee"])
        WSData.player_data.money = _fee - 1
        var _event: Dictionary = EconomyTrade2Utils.trigger_road_event(str(_case["id"]), _city_a)
        var _choice: Dictionary = EconomyTrade2Utils.evaluate_event_choices(_event)[0]
        var _rejected: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
        _check("钱不够时不能购买路遇服务 " + str(_case["id"]),
            bool(_choice["disabled"]) and not bool(_rejected["ok"])
            and WSData.get_player_money() == _fee - 1 and EconomyEventUtils.has_active_event())
        WSData.player_data.money = _fee
        var _paid: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
        _check("现金刚好足额时路遇服务按原价完成 " + str(_case["id"]),
            bool(_paid["ok"]) and WSData.get_player_money() == 0 and not EconomyEventUtils.has_active_event())


func _test_merchant_loan_retry() -> void:
    WSData.player_data.money = 120
    _check("没有借款时不能触发还款", EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", _city_a).is_empty())
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", _city_a)
    EconomyTrade2Utils.resolve_road_event(0)
    EconomyTrade2Utils.trigger_road_event("stranded_merchant", _city_a)
    EconomyTrade2Utils.resolve_road_event(0)
    _check("未还本金只扣一次", WSData.get_player_money() == 60)
    WSData.system_counter += EconomyTrade2Constants.ECHO_DELAY_DAYS
    var _repay: Dictionary = EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", _city_a)
    EconomyEventUtils.set_event_deferred(true)
    WSData.system_counter = int(_repay["expire_day"]) + 1
    EconomyEventUtils.expire_stale_events()
    _check("还款弹窗过期后仍可重新遇到商人",
        not EconomyEventUtils.has_active_event() and not EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", _city_a).is_empty())
    EconomyTrade2Utils.resolve_road_event(0)
    _check("领取后退还 60 且不能重复领取",
        WSData.get_player_money() == 120 and EconomyTrade2Utils.trigger_road_event("echo_merchant_repay", _city_a).is_empty())


func _test_intel_without_quote() -> void:
    var _cities: Dictionary = WSLocationData.city_data
    WSLocationData.city_data = {_city_a: _cities[_city_a]}
    WSData.player_data.money = 100
    EconomyTrade2Utils.trigger_road_event("peer_intel", _city_a)
    var _result: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
    _check("同行没有有效异地行情时不收费", bool(_result["ok"]) and WSData.get_player_money() == 100)
    WSLocationData.city_data = _cities


func _test_m6_unit_cost_summary() -> void:
    WSData.player_data.team = [SoldierUtils.get_player_hero_json()]
    for _i in range(5):
        WSData.player_data.team.append(_make_soldier())
    var _u: Dictionary = EconomyTrade2Utils.get_team_unit_cost_summary()
    _check("M6 单兵成本准确统计 5 名正式兵与周期军饷",
        int(_u.get("soldier_count", 0)) >= 5 \
        and int(_u.get("cycle_wage", 0)) > 0 \
        and int(_u.get("avg_per_soldier", 0)) > 0 \
        and int(_u.get("daily_breakeven", 0)) > 0,
        str(_u))


# ------------------------------------------------------------------ 7. v1/v2 -> v3 迁移与 RNG 隔离

func _test_migration_and_rng_isolation() -> void:
    # 7a. 旧 v2 存档（Lv.3 车队 + 遗留风口/独立商誉）温和折算成真实篷布商车并清遗留键
    WSData.player_data.goods = []
    WSData.economy_data = {
        EconomyTrade2Constants.LEGACY_FIELD_CARAVAN: {"level": 3, "mods": ["rain_tarp"]},
        EconomyTrade2Constants.LEGACY_FIELD_BOOM: {"city_code": _city_a},
        EconomyTrade2Constants.LEGACY_FIELD_CITY_REP: {_city_a: 35},
    }
    EconomyTrade2Utils._ensure_migrated()
    var _has_covered: bool = bool(EconomyTrade2Utils.summarize_bag().get("has_rain_cover", false))
    _check("v2 Lv.3 存档温和折算为真实篷布商车且清理遗留键",
        _has_covered \
        and int(WSData.economy_data.get(EconomyTrade2Constants.FIELD_VERSION, 0)) == EconomyTrade2Constants.DATA_VERSION \
        and not WSData.economy_data.has(EconomyTrade2Constants.LEGACY_FIELD_CARAVAN) \
        and not WSData.economy_data.has(EconomyTrade2Constants.LEGACY_FIELD_BOOM) \
        and not WSData.economy_data.has(EconomyTrade2Constants.LEGACY_FIELD_CITY_REP))

    # 幂等性：再次迁移不会重复发车
    var _count_before: int = WSData.player_data.goods.size()
    EconomyTrade2Utils._ensure_migrated()
    _check("迁移幂等：重复调用不重复发车", WSData.player_data.goods.size() == _count_before)

    # 7b. 空存档兼容
    WSData.economy_data = {}
    WSData.player_data.goods = []
    _set_city_rel(_city_a, 0)
    _check("空 economy_data 安全读档不崩",
        EconomyTrade2Utils.get_player_carriage_tier() == 0 \
        and EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_STRANGER)

    # 7c. 独立 RNG 不污染全局 randf()
    seed(424242)
    var _expected_next: float = randf()
    seed(424242)
    EconomyTrade2Utils.pick_road_event_id()
    var _actual_next: float = randf()
    _check("M4 v3 随机抽取不污染全局战斗 RNG", is_equal_approx(_expected_next, _actual_next),
        str(_expected_next) + " vs " + str(_actual_next))


func _test_trade_risks() -> void:
    var _event := {"id":"bandit_toll", "near_city_code":_city_a}
    WSData.player_data.team = [_make_soldier(), _make_soldier()]
    WSData.player_data.goods = [{"item":{"uid":"commodity_0008"}, "count":1}]
    _check("两名满血御鹰卫可护送少量盐", EconomyTrade2Utils.evaluate_event_choices(_event)[1].status == "pass")
    WSData.player_data.team[0].hp = 1
    _check("残血成员按生命折算", EconomyTrade2Utils.evaluate_event_choices(_event)[1].status == "risk")
    WSData.player_data.team[0].living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY
    _check("重伤成员不提供威慑", EconomyTrade2Utils.get_real_team_deterrence() == 335)
    WSData.player_data.team[0] = _make_soldier()
    WSData.player_data.goods[0].count = 20
    _check("同队运送较高货值提示风险", EconomyTrade2Utils.evaluate_event_choices(_event)[1].status == "risk")
    _check("极高货值有上限", EconomyTrade2Utils.get_bandit_power_required({"cargo_value":10000000}) == 1800)
    WSData.player_data.goods = [{"item":{"uid":"commodity_0027"}, "count":2}]
    for _id in ["bandit_toll", "toll_check", "patrol_contraband", "stranded_merchant"]:
        WSData.player_data.money = 1
        var _choice := 1 if _id == "stranded_merchant" else 0
        var _pending := EconomyTrade2Utils.trigger_road_event(_id, _city_a)
        _check(_id + " 缺钱禁用", EconomyTrade2Utils.evaluate_event_choices(_pending)[_choice].get("disabled", false))
        var _rejected := EconomyTrade2Utils.resolve_road_event(_choice)
        _check(_id + " 缺钱不能部分付款通关", not _rejected.ok and WSData.get_player_money() == 1 and EconomyTrade2Utils.has_pending_road_event())
        WSData.player_data.money = 1000
        var _paid := EconomyTrade2Utils.resolve_road_event(_choice)
        _check(_id + " 补足费用可继续", _paid.ok and WSData.get_player_money() < 1000 and not EconomyTrade2Utils.has_pending_road_event())
