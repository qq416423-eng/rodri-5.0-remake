# 经营支柱 M4 行商 2.0 剩余：自动化测试（驱动真实 WSData、TeamInfo、存档存取与 UI 面板）
extends Node

var _pass: int = 0
var _fail: int = 0


func _check(_name: String, _cond: bool, _detail: String = "") -> void:
    if _cond:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        print("  FAIL ", _name, " | ", _detail)


func _ready() -> void:
    call_deferred("_run_all")


func _run_all() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    WSData.player_data = {
        "money": 30000,
        "team": [],
        "goods": [],
        "morale": 60.0,
        "reputation_value": 0.0,
    }
    WSData.system_counter = 10.0
    WSData.economy_data = {}

    var _city_a: String = _pick_any_city("")
    var _city_b: String = _pick_any_city(_city_a)
    _check("真实地图至少找到两座城市", _city_a != "" and _city_b != "", "%s / %s" % [_city_a, _city_b])

    # 1. 货物性格分类（基于真实 BSCommodityData & BSFoodData）
    _check("铁矿石判定为重货", EconomyTrade2Utils.get_goods_trait("commodity_0001") == EconomyTrade2Constants.TRAIT_HEAVY)
    _check("银质工艺品判定为轻货", EconomyTrade2Utils.get_goods_trait("commodity_0017") == EconomyTrade2Constants.TRAIT_LIGHT)
    _check("黑面包判定为易腐", EconomyTrade2Utils.get_goods_trait("food_0001") == EconomyTrade2Constants.TRAIT_PERISHABLE)
    _check("遗忘之水判定为稀罕严查", EconomyTrade2Utils.get_goods_trait("commodity_0032") == EconomyTrade2Constants.TRAIT_CONTRABAND)
    _check("羊毛判定为常货", EconomyTrade2Utils.get_goods_trait("commodity_0005") == EconomyTrade2Constants.TRAIT_NORMAL)

    WSData.save_my_goods([
        {"item": {"uid": "commodity_0001"}, "count": 3},
        {"item": {"uid": "commodity_0017"}, "count": 2},
        {"item": {"uid": "food_0001"}, "count": 2},
        {"item": {"uid": "commodity_0032"}, "count": 1},
    ])
    var _bag: Dictionary = EconomyTrade2Utils.get_bag_trait_summary()
    var _counts: Dictionary = _bag.get("counts", {})
    _check("背包盘点重货=3", int(_counts.get("heavy", 0)) == 3)
    _check("背包盘点轻货=2", int(_counts.get("light", 0)) == 2)
    _check("背包盘点易腐=2", int(_counts.get("perishable", 0)) == 2)
    _check("背包盘点稀罕严查=1", int(_counts.get("contraband", 0)) == 1)
    _check("背包盘点商品总件数=6", int(_bag.get("cargo_count", 0)) == 6)
    _check("背包总重量 > 0", int(_bag.get("total_weight", 0)) > 0)

    # 2. 城市商誉（陌生人 -> 熟客 -> 贵宾 + 返点返现 + 衰减）
    _check("初始商誉=0(陌生人)", EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_STRANGER)
    EconomyTrade2Utils.add_city_rep(_city_a, 35)
    _check("加 35 后升为熟客", EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_REGULAR)
    _check("熟客返点 5%", is_equal_approx(EconomyTrade2Utils.get_rebate_ratio(_city_a), 0.05))
    var _money_before_rebate: int = WSData.get_player_money()
    var _trade_res: Dictionary = EconomyTrade2Utils.on_trade_saved(_city_a, 0, 2000)
    _check("熟客卖出 2000 返点=100", int(_trade_res.get("rebate", 0)) == 100)
    _check("现金真实增加 100", WSData.get_player_money() == _money_before_rebate + 100)

    EconomyTrade2Utils.add_city_rep(_city_a, 60)
    _check("继续累积升为贵宾", EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_VIP)
    _check("贵宾返点 10%", is_equal_approx(EconomyTrade2Utils.get_rebate_ratio(_city_a), 0.10))
    _check("贵宾情报免费", is_equal_approx(EconomyTrade2Utils.get_intel_fee_multiplier(_city_a), 0.0))

    # 商誉缓衰减测试
    var _score_before_decay: int = EconomyTrade2Utils.get_city_rep_score(_city_a)
    WSData.system_counter = 70.0
    EconomyTrade2Utils._decay_city_reputations(70)
    _check("久未光顾 60 天后商誉轻度衰减 1 点", EconomyTrade2Utils.get_city_rep_score(_city_a) == _score_before_decay - 1)
    WSData.system_counter = 10.0

    # 3. 车队 5 级可视化升级 + 贵宾 85 折 + TeamInfo 真实载重接入
    _check("初始车队等级=0", EconomyTrade2Utils.get_caravan_level() == 0)
    _check("0 级额外载重=0", EconomyTrade2Utils.get_extra_carrying_capacity() == 0)
    var _lv1_vip_cost: int = EconomyTrade2Utils.get_next_upgrade_cost(_city_a)
    _check("贵宾城升 Lv1 享 85 折 (1020)", _lv1_vip_cost == 1020, "actual=%d" % _lv1_vip_cost)
    var _m0: int = WSData.get_player_money()
    var _up1: Dictionary = EconomyTrade2Utils.upgrade_caravan(_city_a)
    _check("升级到 Lv1 成功", bool(_up1.get("ok", false)) and EconomyTrade2Utils.get_caravan_level() == 1)
    _check("升级扣钱精确一致", WSData.get_player_money() == _m0 - _lv1_vip_cost)
    _check("Lv1 额外载重=180", EconomyTrade2Utils.get_extra_carrying_capacity() == 180)
    _check("Lv1 徽章贴图可加载", EconomyCaravanBadge.get_texture_for_level(1) != null)

    # 一直升到满级 Lv4
    for _step in range(3):
        var _up_n: Dictionary = EconomyTrade2Utils.upgrade_caravan(_city_a)
        _check("升级至 Lv%d 成功" % (_step + 2), bool(_up_n.get("ok", false)))
    _check("满级 Lv4 额外载重=1200", EconomyTrade2Utils.get_extra_carrying_capacity() == 1200)
    _check("满级后不可再升", not bool(EconomyTrade2Utils.can_upgrade_caravan(_city_a).get("ok", true)))
    _check("Lv4 护卫车队徽章贴图可加载", EconomyCaravanBadge.get_texture_for_level(4) != null)

    # 真实 TeamInfo 载重验证（玩家队享受 +1200，NPC 队不享受）
    var _ti_player: TeamInfo = TeamInfo.new({"team": [], "goods": WSData.player_data.goods, "money": 0, "capture": [], "surrender": []}, true)
    _ti_player._handle_inventory_data()
    _check("玩家 TeamInfo 真实载重吸收车队 +1200", _ti_player.carrying_capacity >= 1200, "cap=%d" % _ti_player.carrying_capacity)
    var _ti_npc: TeamInfo = TeamInfo.new({"team": [], "goods": WSData.player_data.goods, "money": 0, "capture": [], "surrender": []}, false)
    _ti_npc._handle_inventory_data()
    _check("NPC TeamInfo 不受玩家车队加成影响", _ti_npc.carrying_capacity == 0, "npc_cap=%d" % _ti_npc.carrying_capacity)

    # 4. 全部 8 个路上小事件逐一触发、稍后处理、再结算
    _check("路上事件库正好 8 个", EconomyTrade2Constants.ROAD_EVENT_IDS.size() == 8)
    for _ev_id: String in EconomyTrade2Constants.ROAD_EVENT_IDS:
        var _ev: Dictionary = EconomyTrade2Utils.trigger_road_event(_ev_id, _city_a)
        _check("触发事件 " + _ev_id, str(_ev.get("id", "")) == _ev_id and EconomyTrade2Utils.has_pending_road_event())
        EconomyTrade2Utils.set_pending_event_deferred(true)
        _check("事件 %s 可稍后处理" % _ev_id, EconomyTrade2Utils.is_pending_event_deferred())
        EconomyTrade2Utils.set_pending_event_deferred(false)
        var _res: Dictionary = EconomyTrade2Utils.resolve_road_event(0)
        _check("结算事件 %s 选项0成功" % _ev_id, bool(_res.get("ok", false)) and not EconomyTrade2Utils.has_pending_road_event())

    # 额外测 Lv4 护卫车队走选项 1 逼退响马反赚 +220
    var _m_bandit: int = WSData.get_player_money()
    EconomyTrade2Utils.trigger_road_event("bandit_toll", _city_a)
    var _b_res: Dictionary = EconomyTrade2Utils.resolve_road_event(1)
    _check("Lv4 护卫车队硬顶响马反赚 220", int(_b_res.get("money_delta", 0)) == 220 and WSData.get_player_money() == _m_bandit + 220)

    # 5. M6 单兵成本估算
    var _squad: Dictionary = EconomyTrade2Utils.get_team_unit_cost_summary()
    _check("队伍单兵成本字段齐全", _squad.has("soldier_count") and _squad.has("cycle_wage") and _squad.has("daily_breakeven"))

    # 6. 存档/读档（真实 JSON 往返，含整数转浮点）+ 老存档兼容测试
    EconomyTrade2Utils.trigger_road_event("peer_intel", _city_b)
    EconomyTrade2Utils.set_pending_event_deferred(true)
    var _economy_json: Dictionary = JSON.parse_string(JSON.stringify(WSData.economy_data))
    var _save_json: Dictionary = {
        "system_counter": 10.0,
        "player_data": {"money": 10000, "team": [], "goods": [], "morale": 60.0},
        "economy_data": _economy_json,
    }
    WSData.economy_data = {}
    WSData.load_save_data(_save_json)
    _check("读档后车队等级=4保留", EconomyTrade2Utils.get_caravan_level() == 4)
    _check("读档后贵宾商誉保留", EconomyTrade2Utils.get_city_rep_tier(_city_a) == EconomyTrade2Constants.REP_TIER_VIP)
    _check("读档后稍后处理的路遇事件保留", EconomyTrade2Utils.is_pending_event_deferred() and str(EconomyTrade2Utils.get_pending_road_event().get("id", "")) == "peer_intel")

    # 老存档（无 trade2_* 键）不崩且回退默认
    var _old_save: Dictionary = {
        "system_counter": 10.0,
        "player_data": {"money": 5000, "team": [], "goods": [], "morale": 60.0},
        "economy_data": {},
    }
    WSData.load_save_data(_old_save)
    _check("老存档读取不崩且车队=0", EconomyTrade2Utils.get_caravan_level() == 0 and not EconomyTrade2Utils.has_pending_road_event())

    # 7. UI 面板实例化与基本交互不报错
    var _caravan_ui: EconomyCaravanInterface = EconomyCaravanInterface.new()
    add_child(_caravan_ui)
    _caravan_ui.open(_city_a)
    _check("车队界面打开可见", _caravan_ui.visible)
    _caravan_ui.close_panel()
    _check("车队界面关闭隐藏", not _caravan_ui.visible)

    var _ev_ui: EconomyRoadEventInterface = EconomyRoadEventInterface.new()
    add_child(_ev_ui)
    var _ev_pop: Dictionary = EconomyTrade2Utils.trigger_road_event("broken_bridge", _city_a)
    _ev_ui.open_event(_ev_pop)
    _check("路遇事件卡打开时世界暂停", get_tree().paused)
    _ev_ui._on_defer_pressed()
    _check("点稍后处理后世界恢复运行", not get_tree().paused and EconomyTrade2Utils.is_pending_event_deferred())
    _ev_ui._on_reopen_deferred_pressed()
    _check("点浮标重新打开事件卡", get_tree().paused)
    _ev_ui._on_choice_pressed(0)
    _ev_ui._on_ok_pressed()
    _check("选完点知道了恢复世界运行", not get_tree().paused and not EconomyTrade2Utils.has_pending_road_event())

    print("ECON_TRADE2_TEST pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(1 if _fail > 0 else 0)


func _pick_any_city(_exclude: String) -> String:
    for _code in WSLocationData.city_data.keys():
        var _c: String = str(_code)
        if _c != _exclude and LocationUtils.get_location_type(_c) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            return _c
    return ""
