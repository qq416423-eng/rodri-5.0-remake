extends "res://gd/test/EconDispatchE2ETest.gd"

const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const P = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")


func _ready() -> void:
    await _setup_world()
    var state := BG.reset_state(1)
    BG.step_days(state, 1)
    WSData.system_counter = 2.0
    BG._add_goods_to_bag(C.GOODS_BREAD, 2)
    var food_before: int = FoodUtils.get_food_morale_info(WSData.player_data.goods).food_stock_value
    var cash := WSData.get_player_money()
    await _test_appoint_and_split()
    var squad = EconomyDispatchUtils.get_hero_team_node(SQUAD_HERO_UID)
    if squad == null:
        get_tree().quit(1)
        return
    var uid: String = squad.json.uid
    var accounts: Dictionary = P.get_1b_readonly(state).get("hero_squads", {})
    _check("带兵任命时按真实队号拨付150和30粮", accounts.has(uid) and WSData.get_player_money() == cash - 150 and squad.json.food_stock_value == 30.0 and not squad.ignore_food_consume,
        str([uid, accounts.keys(), WSData.get_player_money() - cash, squad.json.food_stock_value, squad.ignore_food_consume]))
    _check("主队真实背包扣除30粮", FoodUtils.get_food_morale_info(WSData.player_data.goods).food_stock_value == food_before - 30)
    DialogueCustomUtils.select_hero_for_appointment(SQUAD_HERO_UID)
    DialogueCustomUtils.appoint_selected_hero_only()
    _check("重复任命不分身、不重扣", accounts.size() == 1 and WSData.get_player_money() == cash - 150)
    DialogueCustomUtils.return_appointed_hero_to_player(SQUAD_HERO_UID)
    _check("未使用分队款和粮归还", WSData.get_player_money() == cash and FoodUtils.get_food_morale_info(WSData.player_data.goods).food_stock_value == food_before and not accounts.has(uid))
    await get_tree().process_frame
    DialogueCustomUtils.appoint_hero_only()
    squad = EconomyDispatchUtils.get_hero_team_node(SQUAD_HERO_UID)
    if squad == null:
        _check("旧任命入口仍可建队", false)
        get_tree().quit(1)
        return
    uid = squad.json.uid
    _check("旧任命入口同样拨款", accounts.has(uid) and WSData.get_player_money() == cash - 150)
    squad.json.food_stock_value = 0.0
    squad._npc_food_consume(0.5)
    _check("昼夜耗粮归零不删除队伍", not squad.is_queued_for_deletion() and WSData.other_team_data.has(uid))
    if not squad.is_queued_for_deletion():
        var seller: Dictionary = state.actors[C.ACTOR_DELA_HH]
        seller.stock[C.GOODS_BREAD] = 3
        state.nodes[C.LOC_DELA].price_bp[C.GOODS_BREAD] = roundi(1000000.0 / C.REF_PRICE[C.GOODS_BREAD])
        var seller_cash: int = seller.cash
        squad.current_target_location_code = C.LOC_DELA
        squad.reach_location()
        squad.reach_location()
        _check("两次到站只买一份面包", seller.cash == seller_cash + 100 and seller.stock[C.GOODS_BREAD] == 2 and squad.json.food_stock_value == EconomyMarketPilot1AUtils.FOOD_POINTS_PER_BREAD)
        DialogueCustomUtils.recall_appointed_hero()
        _check("召回只退50和一份面包的剩余粮", WSData.get_player_money() == cash - 100 and FoodUtils.get_food_morale_info(WSData.player_data.goods).food_stock_value == food_before - 30 + EconomyMarketPilot1AUtils.FOOD_POINTS_PER_BREAD and not accounts.has(uid))
        await get_tree().process_frame
        var balance := WSData.get_player_money()
        var hero: Dictionary = SoldierUtils.get_json_by_hero_uid(SQUAD_HERO_UID)
        hero.appointed_team_loot_money = 37
        DialogueCustomUtils.collect_loot_from_appointed_team(SQUAD_HERO_UID)
        DialogueCustomUtils.collect_loot_from_appointed_team(SQUAD_HERO_UID)
        _check("战利品领取两次只入账一次", WSData.get_player_money() == balance + 37)
        balance = WSData.get_player_money()
        DialogueCustomUtils.select_hero_for_appointment(SQUAD_HERO_UID)
        DialogueCustomUtils.appoint_selected_hero_only()
        squad = EconomyDispatchUtils.get_hero_team_node(SQUAD_HERO_UID)
        uid = squad.json.uid
        WSData.delete_team_data(uid)
        squad.queue_free()
        await get_tree().process_frame
        DialogueCustomUtils.recover_lost_appointed_heroes()
        DialogueCustomUtils.recover_lost_appointed_heroes()
        _check("找回失踪英雄仅退一次剩余拨款", WSData.get_player_money() == balance and not accounts.has(uid) and WSData.has_hero_in_team(SQUAD_HERO_UID))
    print("ECON_SQUAD_LIFECYCLE_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail else 0)
