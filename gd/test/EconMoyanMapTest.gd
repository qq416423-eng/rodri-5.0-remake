extends "res://gd/test/EconDispatchRaidTest.gd"

const M = preload("res://gd/util/EconomyMoyanCommandUtils.gd")


func _ready() -> void:
    await _setup_world()
    await get_tree().physics_frame
    var first := EconomyDispatchRaidUtils.spawn_gang("moyan-map", _village_code)
    if not first.ok:
        push_error("未能创建测试匪队")
        get_tree().quit(1)
        return
    var enemy := WSData.get_team_node(first.team_uid)
    _create_squad(enemy.global_position - Vector2(40, 0))
    var squad: MWTeamVillager = _squad_node
    for node in [squad, enemy]:
        node.status_machine_node.stop()
        node.set_physics_process(false)
    var village := GlobalLocationData.get_location_node(_village_code)
    var market := EconomyMarketBgUtils.get_state()
    M.set_moyan_status(market, true)
    var hud: Button = _mworld._mod_moyan_cmd_btn
    var root: Control = _mworld.button_root_node
    var menu: Control = root.get_node("RTSpace/MainMenuButton")
    _check("军师令在右侧主菜单下方", hud.anchor_right == 1 and hud.get_global_rect().position.y >= menu.get_global_rect().end.y)
    _mworld._open_squad_roster()
    _check("军册可显示在外分队", is_instance_valid(_mworld._mod_moyan_actions))
    _mworld._mod_hide_moyan_actions()
    _field_orders(squad, village)
    var food: float = squad.json.food_stock_value
    EconomySquadSupplyUtils.on_day_pass(market)
    EconomySquadSupplyUtils.on_day_pass(market)
    _check("重复同步读取实粮，不重复扣除", squad.json.econ_supply_state.rations == food and squad.json.food_stock_value == food)
    DialogueCustomUtils.econ_moyan_toggle_map_mode()
    _check("对话开关同步到大地图", hud.text == "军师令: 开")
    _mworld._choose_team(squad)
    _check("选中我方分队", _mworld._mod_moyan_active_mode().get("selected_squad_uid") == SQUAD_HERO_UID)
    M.set_squad_locked(market, SQUAD_HERO_UID, true)
    _mworld._choose_team(squad)
    _check("改选锁定分队时清除旧选择", _mworld._mod_moyan_active_mode().get("selected_squad_uid") == "")
    squad.json.erase("econ_stance")
    M.apply_army_stance_from_ws(M.STANCE_CONVERGE_ASSAULT)
    _check("锁定分队不写入默认姿态", not squad.json.has("econ_stance"))
    M.set_squad_locked(market, SQUAD_HERO_UID, false)
    M.apply_army_stance_from_ws("unknown")
    _check("无效姿态不修改分队", not squad.json.has("econ_stance"))
    _auto_targets(squad, enemy)
    var before: Dictionary = squad.json.behavior_data.duplicate(true)
    _mworld._choose_team(squad)
    _mworld._choose_location(village)
    _check("城村弹窗不立即发令", is_instance_valid(_mworld._mod_moyan_actions) and squad.json.behavior_data == before)
    var stale = _button("patrol")
    _mworld._player_move_land(Vector2.ZERO)
    if is_instance_valid(stale):
        stale.pressed.emit()
    _check("空地取消后旧按钮失效", squad.json.behavior_data == before and _mworld._mod_moyan_actions == null)
    hud.pressed.emit()
    _mworld._choose_team(squad)
    _mworld._choose_location(village)
    M.set_squad_locked(market, SQUAD_HERO_UID, true)
    _press("patrol")
    _check("确认前再验锁定状态", squad.json.behavior_data == before and _mworld._mod_moyan_active_mode().is_empty())
    M.set_squad_locked(market, SQUAD_HERO_UID, false)
    hud.pressed.emit()
    _mworld._choose_team(squad)
    _mworld._choose_location(village)
    _press("avoid_lords")
    _check("避开领主的巡逻以目标村为中心", squad.json.behavior_data.get("no_attack_lords", false) and squad.json.behavior_data.patrol_origin_position == village.global_position)
    hud.pressed.emit()
    _mworld._choose_team(squad)
    enemy.show_or_hide_body_and_detect(false, true, true, false)
    _mworld._choose_team(enemy)
    _check("视野外的敌队不可点选", _mworld._mod_moyan_actions == null)
    enemy.show_or_hide_body_and_detect(true, true, true, false)
    _mworld._choose_team(enemy)
    _check("可见敌队提供两个动作", _button("pursue") != null and _button("patrol") != null)
    _press("cancel")
    _check("菜单取消后退出点选", _mworld._mod_moyan_active_mode().is_empty() and _mworld._mod_moyan_actions == null)
    hud.pressed.emit()
    _mworld._choose_team(squad)
    _mworld._choose_team(enemy)
    enemy.is_in_location = true
    _press("pursue")
    _check("目标进城后不再追击", squad.move_target_node != enemy)
    enemy.is_in_location = false
    _mworld._choose_team(enemy)
    _press("pursue")
    _check("追击绑定真实敌队并退出点选", squad.move_target_node == enemy and squad.move_type == MWTeamConstants.MOVE_TYPE_ENUM.PURSUE and _mworld._mod_moyan_active_mode().is_empty())
    squad.warning_team_list = []
    var pursuit = squad.status_machine_node.get_node("Move/Pursue")
    pursuit.action()
    _check("首帧选敌不丢失指定目标", squad.move_target_node == enemy and squad.moyan_pursuit)
    enemy.show_or_hide_body_and_detect(false, true, true, false)
    pursuit.action()
    _check("敌队离开视野时停止指令追击", not squad.moyan_pursuit and squad.move_target_node == null)
    hud.pressed.emit()
    M.set_moyan_status(market, false)
    _check("失去军师令后不拦截主队移动", _mworld._mod_moyan_active_mode().is_empty())
    await _market_assignment(squad)
    print("MOYAN_MAP pass=", _pass, " fail=", _fail)
    get_tree().quit(0 if _fail == 0 else 1)


func _button(id: String) -> Button:
    var panel = _mworld._mod_moyan_actions
    if not is_instance_valid(panel):
        return null
    return panel.find_child(id, true, false) as Button


func _press(id: String) -> void:
    var button := _button(id)
    if button != null:
        button.pressed.emit()
    else:
        _check("缺少地图按钮 " + id, false)


func _auto_targets(squad: MWTeam, enemy: MWTeam) -> void:
    var second := EconomyDispatchRaidUtils.spawn_gang("moyan-other", _village_code)
    if not second.ok:
        _check("第二支敌队生成", false)
        return
    var other := WSData.get_team_node(second.team_uid)
    other.status_machine_node.stop()
    other.set_physics_process(false)
    other.global_position = squad.global_position + Vector2(60, 0)
    squad.team_info.combat_power = 600
    enemy.team_info.combat_power = 100
    other.team_info.combat_power = 300
    squad.warning_team_list = [enemy, other]
    M.apply_army_stance_from_ws(M.STANCE_CONVERGE_ASSAULT)
    _check("围杀优先选可接战的强敌", squad.get_pursue_target_node() == other)
    other.team_info.combat_power = 510
    _check("不会自动追击战力不足以压制的目标", squad.get_pursue_target_node() == enemy)
    other.team_info.combat_power = 300
    M.apply_army_stance_from_ws(M.STANCE_PICK_ISOLATED)
    _check("专挑落单时跳过结伴敌人", squad.get_pursue_target_node() == null)
    other.global_position = squad.global_position - Vector2(75, 0)
    _check("两队分开后可追击近处落单目标", squad.get_pursue_target_node() == enemy)
    squad.json.behavior_data.patrol_origin_position = other.global_position
    M.apply_army_stance_from_ws(M.STANCE_PROTECT_TRADE_FIEF)
    _check("护商保地优先巡逻中心附近目标", squad.get_pursue_target_node() == other)
    var player: MWTeam = WSData.get_player_team_node()
    var old_pos := player.global_position
    var inside := player.is_in_location
    player.is_in_location = false
    player.global_position = enemy.global_position
    M.apply_army_stance_from_ws(M.STANCE_PIN_AND_REINFORCE)
    _check("缠敌待援优先靠近主队的目标", squad.get_pursue_target_node() == enemy)
    player.global_position = old_pos
    player.is_in_location = inside
    squad.warning_team_list = []
    other.queue_free()


func _market_assignment(squad: MWTeam) -> void:
    const Cart = preload("res://gd/util/EconomySelfCaravanUtils.gd")
    const Menu = preload("res://gd/util/MarketDialogueMenu.gd")
    const Place = EconomyMarketBgConstants.LOC_LIGHT_VILLAGE
    var player: MWTeam = WSData.get_player_team_node()
    WSData.update_money(5000 - WSData.get_player_money(), true)
    player.is_in_location = true
    player.in_location_code = Place
    GlobalTempData.set_current_location_code(Place)
    squad.global_position = GlobalLocationData.get_location_point(Place)
    squad.reset_move_target_node()
    squad.change_status_to_idle()
    var hire := Cart.create_hired_caravan_from_ws(Place)
    var menu := Menu.new()
    var option := {}
    for button in menu.navigate({"market_action":"self_caravan"}).option_list:
        if button.market_action == "self_caravan_assign":
            option = button
    _check("在出发地可从商队菜单接管", hire.ok and not option.is_empty())
    if option.is_empty():
        return
    squad.global_position += Vector2(500, 0)
    menu.navigate(option)
    _check("分队离场后旧接管按钮失效", hire.caravan.leader_type == "hired")
    squad.global_position = GlobalLocationData.get_location_point(Place)
    menu.navigate(option)
    _check("带队后暂停原巡逻与接战", Cart.is_leading_live(SQUAD_HERO_UID) and not squad.available_for_squad_battle())
    var cart: Dictionary = hire.caravan
    var market := EconomyMarketBgUtils.get_state()
    var day := int(WSData.system_counter)
    Cart.on_day_pass(market, day)
    _check("原分队接到实体行程", cart.status == "en_route" and squad.current_target_location_code == cart.dest_loc)
    if cart.status == "en_route":
        var start := squad.global_position
        squad.set_physics_process(true)
        squad.status_machine_node.start()
        for tick in range(180):
            await get_tree().physics_frame
        squad.status_machine_node.stop()
        squad.set_physics_process(false)
        _check("领队实际沿地图移动", squad.global_position.distance_to(start) > 1.0)
        Cart.on_day_pass(market, int(cart.arrival_day))
        _check("预计到达但仍在路上不能交货", cart.status == "en_route" and cart.total_profit == 0)
        squad.global_position = GlobalLocationData.get_location_point(cart.dest_loc)
        Cart.on_day_pass(market, int(cart.arrival_day) + 1)
        _check("实体到站后返程", cart.status == "returning" and squad.current_target_location_code == Place)
        Cart.on_day_pass(market, int(cart.arrival_day))
        _check("未回到出发地不能结回", cart.status == "returning")
        squad.global_position = GlobalLocationData.get_location_point(Place)
        Cart.on_day_pass(market, int(cart.arrival_day) + 1)
        _check("回到原地完成行程", cart.status == "idle" and EconomyMarketBgUtils.verify_invariants(market).ok)
    DialogueCustomUtils.recall_appointed_hero()
    _check("召回分队不撤走商队领队", WSData.get_team_node(_squad_uid) == squad and not squad.is_queued_for_deletion())
    _check("交班后可再次接战", Cart.handoff_hero_uid_from_caravan(SQUAD_HERO_UID).ok and squad.available_for_squad_battle())

func _field_orders(squad: MWTeamVillager, village: MWLocationBase) -> void:
    var copy: Dictionary = squad.json.duplicate(true)
    copy.erase("uid")
    copy.appointed_leader_uid = "test_support"
    copy.food_stock_value = 5.0
    copy.position = squad.global_position + Vector2(100, 0)
    _mworld.create_team(copy)
    var ally := WSData.get_team_node(copy.uid) as MWTeamVillager
    ally.status_machine_node.stop()
    ally.set_physics_process(false)
    ally.global_position = copy.position
    ally.show_or_hide_body_and_detect(true, true, true, false)
    _mworld._mod_on_moyan_command_btn_pressed()
    _mworld._choose_team(squad)
    _mworld._choose_team(ally)
    _press("supply")
    _check("点友队保留原执行者", squad.json.get("field_order", {}).get("target") == copy.uid)
    var food := float(squad.json.food_stock_value)
    squad._field_step()
    _check("在途不交粮", ally.json.food_stock_value == 5.0)
    ally.global_position = squad.global_position
    squad._field_step()
    _check("会面后粮食守恒", ally.json.food_stock_value > 5.0 and is_equal_approx(float(squad.json.food_stock_value + ally.json.food_stock_value), food + 5.0))
    var live := EconomyMarketBgUtils.get_state()
    var before_supply: float = squad.json.food_stock_value
    var recipient: float = ally.json.food_stock_value
    _check("重新安排送粮", squad.issue_field_order("supply", ally))
    M.set_squad_locked(live, ally.json.appointed_leader_uid, true)
    squad._field_step()
    _check("友队中途锁定不会扣粮", not squad.json.has("field_order") and squad.json.food_stock_value == before_supply and ally.json.food_stock_value == recipient)
    M.set_squad_locked(live, ally.json.appointed_leader_uid, false)
    var count := int(squad.json.team.size())
    _check("可借兵", squad.issue_field_order("lend", ally))
    squad._field_step()
    _check("调兵保留五人", squad.json.team.size() == count - 5)
    _check("可归建", ally.issue_field_order("return", squad))
    ally._field_step()
    _check("归建一次", squad.json.team.size() == count and not ally.issue_field_order("return", squad))
    var market := EconomyMarketBgUtils.get_state()
    squad.warning_team_list = []
    ally.warning_team_list = []
    ally.json.food_stock_value = 0.0
    M.apply_army_stance_from_ws(M.STANCE_PIN_AND_REINFORCE)
    M.on_day_pass()
    _check("缺粮自动调度", squad.json.get("field_order", {}).get("action") == "supply")
    squad._end_field_order()
    M.on_day_pass()
    _check("一天不重复调度", not squad.json.has("field_order"))
    ally.json.food_stock_value = 50.0
    var initial: Dictionary = squad.json.behavior_data.duplicate(true)
    M.set_moyan_status(market, true, true)
    _check("轮换先会合", squad.issue_field_order("rotate", ally))
    squad._field_step()
    _check("替班后原队休整", ally.json.get("field_order", {}).get("action") == "rest")
    if ally.json.has("field_order"):
        ally.json.field_order.arrived = true
        ally._field_step()
        _check("养好伤重逢后换回原岗", squad.json.behavior_data == initial and not ally.json.has("field_order"))
        _check("轮换两步按实地事件完成", M.ensure_moyan_state(market).chains.get(ally.json.appointed_leader_uid, {}).get("status") == "completed")
    var post: Dictionary = ally.json.behavior_data.duplicate(true)
    _check("可再次轮换", squad.issue_field_order("rotate", ally))
    squad._field_step()
    if ally.json.has("field_order"):
        ally.json.field_order.arrived = true
        ally.global_position += Vector2(90, 0)
        ally._field_step()
        _check("休整后尚未会合", ally.json.get("field_order", {}).get("action") == "resume_post")
        M.set_squad_locked(market, ally.json.appointed_leader_uid, true)
        ally.global_position = squad.global_position
        ally._field_step()
        _check("锁定后不再执行旧换岗令", squad.json.behavior_data == post and ally.json.behavior_data.get("appointed_state") == "FOLLOWING")
        _check("锁定后解除替班标记和换岗令", not squad.json.behavior_data.has("cover_for") and not ally.json.has("field_order") and M.ensure_moyan_state(market).chains[ally.json.appointed_leader_uid].status == "cancelled")
        M.set_squad_locked(market, ally.json.appointed_leader_uid, false)
    squad.json.behavior_data = initial.duplicate(true)
    ally.json.behavior_data = post.duplicate(true)
    squad.json.behavior_data.cover_for = "another_squad"
    _check("替班队不能同时再替别队换岗", not squad.diagnose_field_order("rotate", ally).ok and not squad.issue_field_order("rotate", ally))
    squad.json.behavior_data.erase("cover_for")
    _check("可安排新替班", squad.issue_field_order("rotate", ally))
    squad._field_step()
    if ally.json.has("field_order"):
        ally.json.field_order.arrived = true
        ally.json.food_stock_value = 0.0
        squad.json.behavior_data.cover_for = "another_squad"
        ally._field_step()
        _check("断粮中止时保留其他队的替班关系", squad.json.behavior_data.get("cover_for") == "another_squad" and not ally.json.has("field_order"))
        ally.json.food_stock_value = 50.0
    squad.json.behavior_data = initial
    ally.json.behavior_data = post
    var saved_pos := squad.global_position
    var saved_food: float = squad.json.food_stock_value
    var place: MWLocationBase = GlobalLocationData.get_location_node(EconomyMarketBgConstants.LOC_DELA)
    squad.global_position = place.global_position
    squad.json.food_stock_value = 0.0
    M.dispatch_batch_order("recall_low_supply", market)
    _check("批量休整按分队实际位置选择同岸城市", squad.json.get("field_order", {}).get("location") == place.get_location_code())
    squad._end_field_order()
    squad.json.food_stock_value = saved_food
    squad.global_position = saved_pos
    _check("可接防", squad.issue_field_order("relieve", ally))
    squad._field_step()
    _check("原队归随", ally.json.behavior_data.get("appointed_state") == "FOLLOWING")
    _check("可休整", squad.issue_field_order("rest", village))
    squad._end_field_order()
    _mworld._mod_close_moyan_map_mode()
    var place_code: String = EconomyMarketBgConstants.LOC_KRISTALA
    ally.is_in_location = true
    ally.in_location_code = place_code
    ally.json.food_stock_value = 0.0
    var wallet := WSData.get_player_money()
    var hs := EconomyMarketPilot1BUtils.assign_hero_squad_supply(market, ally.json.uid, 0.0, 300, "local_buy")
    var vendor: Dictionary = market.actors[EconomyMarketBgConstants.NODE_PRIMARY_ACTOR[place_code]]
    var bread: String = EconomyMarketBgConstants.GOODS_BREAD
    var stock: int = vendor.stock[bread]
    var cost := EconomyMarketBgUtils.get_node_unit_price(market, place_code, bread)
    var first := EconomySquadSupplyUtils.on_day_pass(market)
    var again := EconomySquadSupplyUtils.on_day_pass(market)
    _check("驻地只买一次实粮且只花随队款", first.auto_buys == 1 and again.auto_buys == 0 and vendor.stock[bread] == stock - 1 and hs.budget_remaining == 300 - cost and WSData.get_player_money() == wallet and ally.json.food_stock_value > 0)
    ally.queue_free()
