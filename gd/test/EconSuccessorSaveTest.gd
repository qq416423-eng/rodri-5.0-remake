extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")


func _ready() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()
    var hero := CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    hero.name = "前代商主"
    WSData.init_player(hero)
    var world: MWorldScene = preload("res://tscn/game/MWorldScene.tscn").instantiate()
    GlobalNode.mworld_scene = world
    add_child(world)
    world.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    world.mw_clock_and_day_light_controller_node.stop()

    var state := EconomyMarketBgUtils.reset_state(20)
    state["partnership"] = {"trips": 5}
    WSData.economy_data["known_markets"] = {C.LOC_DELA: true}
    WSData.economy_data["tavern_receipts"] = [{"fee": 40}]
    WSData.economy_data["cost_basis"] = {C.GOODS_WAX: 75}
    WSData.economy_data["shops"] = {C.LOC_KRISTALA: {"cash": 150}}
    const S6 = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
    var polity := "pol_" + C.LOC_DELA
    S6.register_polity_fiscal(state, {"polity_id": polity, "collection_point": C.LOC_DELA, "initial_cash": 0})
    var advance := S6.execute_war_finance_action(state, polity, "ally_merchant_advance", {"lender_id": "player", "amount": 200})
    GlobalSave.save_new()
    var original_code := GlobalSave.current_save_code
    var original := GlobalSave.read_snapshot(original_code)
    var result := GlobalSave.save_economy_successor(state)
    if not result.ok:
        print("ECON_SUCCESSOR_SAVE_TEST FAIL ", result.message)
        get_tree().quit(1)
        return

    var still_original := GlobalSave.current_save_code == original_code
    var original_intact := not original.is_empty() and GlobalSave.read_snapshot(original_code) == original
    var loaded := GlobalSave.cload(result.save_code)
    var fresh_hero: bool = SoldierUtils.get_player_hero_json().name == "后来人"
    var fresh_team: bool = WSData.player_data.team.size() == 1 and WSData.player_data.goods.is_empty()
    var fresh_cash := WSData.get_player_money() == 200
    var fresh_book: bool = not WSData.economy_data[C.DATA_KEY].has("partnership")
    var successor: Dictionary = WSData.economy_data[C.DATA_KEY]
    S6.on_daily_tick(successor, 21)
    S6.on_daily_tick(successor, 22)
    var finance := S6.get_stage6_readonly(successor)
    var repaid_once: bool = finance.escrow_wallets.get("legacy_predecessor", 0) == 200
    var separate_accounts: bool = advance.ok and repaid_once and WSData.get_player_money() == 200
    for key in ["known_markets", "tavern_receipts", "cost_basis", "shops"]:
        separate_accounts = separate_accounts and not WSData.economy_data.has(key)
    var ok: bool = separate_accounts and still_original and original_intact and loaded and fresh_hero and fresh_team and fresh_cash and fresh_book
    print("ECON_SUCCESSOR_SAVE_TEST pass=", int(ok), " fail=", int(not ok))
    get_tree().quit(0 if ok else 1)
