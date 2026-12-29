# 真实世界地图与分队，手动放置在接触边界，通过原版战斗名单与战后回调结算。
extends "res://gd/test/EconMoyanMapTest.gd"

const Cart = preload("res://gd/util/EconomySelfCaravanUtils.gd")
const B = preload("res://gd/util/EconomyMarketBgUtils.gd")
const Menu = preload("res://gd/util/MarketDialogueMenu.gd")
const Pilot = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const Place = EconomyMarketBgConstants.LOC_LIGHT_VILLAGE

func _ready() -> void:
    await _setup_world()
    await get_tree().physics_frame
    _exercise()
    print("ROAD_DEFENSE pass=", _pass, " fail=", _fail)
    get_tree().quit(0 if _fail == 0 else 1)


func _freeze(node: MWTeam, point: Vector2) -> void:
    node.status_machine_node.stop()
    node.set_physics_process(false)
    node.global_position = point
    node.show_or_hide_body_and_detect(true, true, true, false)
    node.change_status_to_idle()


func _gang(key: String, point: Vector2) -> MWTeam:
    var gang := EconomyDispatchRaidUtils.spawn_gang(key, _village_code)
    var enemy: MWTeam = WSData.get_team_node(gang.team_uid)
    _freeze(enemy, point)
    return enemy


func _defeat(node: MWTeam) -> void:
    for member in node.json.team:
        member.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY
    node.refresh_nop_info()
    BattleUtils.check_and_handle_battle_end(node.get_current_battle_id())


func _exercise() -> void:
    var player: MWTeam = WSData.get_player_team_node()
    WSData.update_money(5000 - WSData.get_player_money(), true)
    WSData.system_counter = 1
    var market := B.reset_state(1, "default")
    player.is_in_location = true
    player.in_location_code = Place
    GlobalTempData.set_current_location_code(Place)
    var origin: Vector2 = GlobalLocationData.get_location_point(Place)
    _create_squad(origin)
    var leader: MWTeamVillager = _squad_node
    _freeze(leader, origin)
    var copy: Dictionary = leader.json.duplicate(true)
    copy.erase("uid")
    copy.appointed_leader_uid = "road_guard"
    copy.team_name = "护卫队"
    _mworld.create_team(copy)
    var guard := WSData.get_team_node(copy.uid) as MWTeamVillager
    _freeze(guard, origin)
    var enemy := _gang("road-1", origin)
    var cart: Dictionary = Cart.create_hired_caravan_from_ws(Place).caravan
    _check("接管待发商队", Cart.assign_hero_uid_to_caravan(SQUAD_HERO_UID, cart.caravan_id, "steady_profit", market, true).ok)
    _check("停在原地的商队不可打劫", TeamUtils.join_battle(enemy, leader).is_empty())
    var menu := Menu.new()
    var choose := {}
    for option in menu.navigate({"market_action":"self_caravan"}).option_list:
        if option.market_action == "self_caravan_guard":
            choose = menu.navigate(option).option_list[0]
    _check("没有军师可在出发地安排护送", choose.has("guard_uid") and not M.is_moyan_unlocked(market))
    if not choose.has("guard_uid"):
        return
    guard.global_position += Vector2(200, 0)
    menu.navigate(choose)
    _check("旧按钮不能隔空派遣", not guard.json.has("field_order"))
    guard.global_position = origin
    menu.navigate(choose)
    _check("两队分别承担领队与护卫", cart.get("escort_uid") == guard.json.uid and guard.json.get("field_order", {}).get("action") == "escort")
    guard._end_field_order()
    _check("取消护送释放名额", not cart.has("escort_uid"))
    Cart.on_day_pass(market, 1)
    _check("已实际装载", cart.status == "en_route" and not Cart.moving_cart(leader).is_empty())
    if cart.status != "en_route":
        return
    M.set_moyan_status(market, true)
    var batch := M.dispatch_batch_order("auto_escort_caravans", market)
    _check("批量护航绑定真实在途车和护卫", batch.get("count") == 1 and cart.get("escort_uid") == guard.json.uid and guard.json.get("field_order", {}).get("cart_id") == cart.caravan_id)
    _check("重复护航不重复派队", M.dispatch_batch_order("auto_escort_caravans", market).count == 0)
    var food: float = guard.json.food_stock_value
    guard.json.food_stock_value = 0.0
    M.dispatch_batch_order("recall_low_supply", market)
    _check("批量休整不覆盖护航令", guard.json.get("field_order", {}).get("action") == "escort" and cart.get("escort_uid") == guard.json.uid)
    guard.json.food_stock_value = food
    guard._end_field_order()
    var road := origin + Vector2(220, 0)
    leader.global_position = road
    leader.team_info.combat_power = 100
    enemy.team_info.combat_power = 140
    guard.team_info.combat_power = 500
    enemy.warning_team_list = [leader]
    enemy.global_position = road + Vector2(81, 0)
    _check("不能隔空发现商队", enemy.get_pursue_target_node() == null)
    enemy.global_position = road + Vector2(40, 0)
    _check("匪军主动选择弱车队", enemy.get_pursue_target_node() == leader)
    _check("交接不能消去路上实体", not Cart.handoff_hero_uid_from_caravan(SQUAD_HERO_UID).ok)
    M.set_moyan_status(market, true)
    _mworld._mod_on_moyan_command_btn_pressed()
    _mworld._choose_team(guard)
    _mworld._choose_team(leader)
    _check("军师令可选行驶中的商队", _button("escort") != null and _button("lend") == null)
    _press("escort")
    _check("远方护卫不能隔空威慑", cart.get("escort_uid") == guard.json.uid and enemy.get_pursue_target_node() == leader)
    guard.global_position = road
    _check("护卫赶到可威慑小股强盗", enemy.get_pursue_target_node() == null)
    guard.global_position += Vector2(-80, 0)
    enemy.global_position = road + Vector2(32, 0)
    _check("32像素不能截击", TeamUtils.join_battle(enemy, leader).is_empty())
    leader.is_in_location = true
    enemy.global_position = road + Vector2(15, 0)
    _check("进城不能截击", TeamUtils.join_battle(enemy, leader).is_empty())
    leader.is_in_location = false
    var before := int(cart.working_cash)
    var load_before: Dictionary = cart.owned_cargo.duplicate()
    enemy._check_appointed_team_nearby()
    var fight: String = leader.get_current_battle_id()
    _check("近身截击只开一场战斗", not fight.is_empty() and enemy.get_current_battle_id() == fight and cart.get("encounter", {}).get("battle") == fight)
    if fight.is_empty():
        return
    var original_info: Dictionary = GlobalTempData.b_team_dialogue_info
    GlobalTempData.b_team_dialogue_info = {"battle_id":fight}
    _check("玩家只能援助自己商队一方", DialogueCustomUtils.allow_battle_help_team(leader.get_battle_team_type_enum()) and not DialogueCustomUtils.allow_battle_help_team(enemy.get_battle_team_type_enum()))
    _check("战斗入口不显示分队调兵菜单", leader.get_dialogue_template({}, {}) == TempDialogue.COMMON_BATTLE_0001)
    GlobalTempData.b_team_dialogue_info = original_info
    Cart.on_day_pass(market, 2)
    _check("战中不结算、不交班", cart.working_cash == before and cart.status == "en_route" and not Cart.handoff_hero_uid_from_caravan(SQUAD_HERO_UID).ok)
    guard._field_step()
    _check("远方支援不提前参战", guard.get_current_battle_id().is_empty())
    guard.global_position = road - Vector2(24, 0)
    guard._field_step()
    _check("只靠近同伴没有靠近敌人仍未参战", guard.get_current_battle_id().is_empty())
    guard.global_position = road
    guard._field_step()
    var side: String = leader.get_battle_team_type_enum()
    var participants := WSData.get_team_uid_list(fight, side)
    _check("实到后两队协同作战", guard.get_current_battle_id() == fight and participants.size() == 2 and participants.count(guard.json.uid) == 1)
    _check("援军进入原版伤害计算", TeamUtils.get_team_active_nop(WSData.get_team_node_by_battle_id(fight, side)) == leader.get_active_nop() + guard.get_active_nop())
    _defeat(enemy)
    _check("守住后按原价续跑", not cart.has("encounter") and not WSData.has_battle_id(fight) and cart.working_cash == before and cart.owned_cargo == load_before and B.verify_invariants(market).ok)
    guard._end_field_order()
    var day := maxi(3, int(cart.arrival_day))
    WSData.system_counter = day
    leader.global_position = GlobalLocationData.get_location_point(cart.dest_loc)
    Cart.on_day_pass(market, day)
    _check("到站才能卖货并装回货", cart.status == "returning" and cart.total_profit > 0 and cart.has("backhaul"))
    leader.global_position = road
    guard.global_position = road + Vector2(100, 0)
    M.apply_army_stance_from_ws(M.STANCE_PROTECT_TRADE_FIEF)
    M.set_squad_locked(market, guard.json.appointed_leader_uid, true)
    M.on_day_pass(market)
    _check("军师不派锁定队", not guard.json.has("field_order"))
    M.set_squad_locked(market, guard.json.appointed_leader_uid, false)
    WSData.system_counter = day + 1
    M.on_day_pass(market)
    _check("护商姿态自动调附近巡逻队", cart.get("escort_uid") == guard.json.uid)
    guard.json.food_stock_value = 0
    guard._check_guard_target()
    _check("断粮时退出护送", not guard.json.has("field_order") and not cart.has("escort_uid"))
    var raider := _gang("road-2", road + Vector2(7, 0))
    var raid := TeamUtils.join_battle(raider, leader)
    _check("返程也能遭遇敌人", not raid.is_empty())
    if raid.is_empty():
        return
    var goods: String = cart.get("backhaul", cart.goods_uid)
    var qty: int = cart.owned_cargo.get(goods, 0)
    var funds: int = cart.working_cash
    Cart.set_caravan_directive(market, cart.caravan_id, "safe_convoy")
    _check("途中改重甲仅影响下趟，当前仍为稳健", cart.trip_strategy == "steady_profit" and cart.directive == "safe_convoy")
    player.is_in_location = false
    player.global_position = road
    player.join_battle(raid)
    _check("主队支援阵营正确", player.get_battle_team_type_enum() == leader.get_battle_team_type_enum())
    GlobalTempData.current_battle_uid = raid
    GlobalTempData.player_battle_result = BattleConstants.BATTLE_RESULT_ENUM.DEFEAT
    _mworld._handle_player_battle_end()
    player.is_in_location = true
    _check("救援失败敌军可以继续行动", not WSData.has_battle_id(raid) and raider.get_current_battle_id().is_empty())
    _check("战败后原车保留且英雄伤退", not Cart.is_leading_live(SQUAD_HERO_UID) and not cart.has("map_team_uid") and cart.get("recall_requested", false) and cart.status == "returning")
    _check("战损只扣实有回货和非预留现金", cart.owned_cargo[goods] == qty - ceili(qty * 0.5) and cart.working_cash == funds - ceili(maxi(0, funds - int(cart.return_reserve_cash)) * 0.25))
    _check("同笔战损不重扣并且守恒", not Cart.apply_caravan_raid(market, cart.caravan_id, goods, 1, 1).ok and B.verify_invariants(market).ok)
    var home := EconomyLocalDirectTradeUtils.get_reference_market_code(Place)
    _check("劫匪影响双向通行且有时限", Pilot.is_route_disrupted(market, home, cart.dest_loc, day+1) and Pilot.is_route_disrupted(market, cart.dest_loc, home, day+2) and not Pilot.is_route_disrupted(market, home, cart.dest_loc, day+4))
    var wallet := WSData.get_player_money()
    Cart.recall_all_caravans_to_ws(market)
    _check("幸存车马不瞬移回款", WSData.get_player_money() == wallet)
    Pilot.set_route_disruption(market, home, cart.dest_loc, day + 3, "story")
    guard.global_position = road
    _check("护卫可追剿原匪队", not TeamUtils.join_battle(guard, raider).is_empty())
    _defeat(raider)
    _check("清剿后独立事件封路仍生效", market.get("road_raids", {}).is_empty() and Pilot.is_route_disrupted(market, home, cart.dest_loc, day + 2))
    Pilot.clear_route_disruption(market, home, cart.dest_loc)
    _check("路上已无劫匪", not Pilot.is_route_disrupted(market, home, cart.dest_loc, day + 2))
    WSData.system_counter = cart.arrival_day
    Cart.on_day_pass(market)
    var expected := int(cart.working_cash)
    var collect := Cart.recall_all_caravans_to_ws(market)
    var again := Cart.recall_all_caravans_to_ws(market)
    _check("返乡一次领取余款余货", collect.recalled_count == 1 and again.recalled_count == 0 and WSData.get_player_money() == wallet + expected and B.verify_invariants(market).ok)
