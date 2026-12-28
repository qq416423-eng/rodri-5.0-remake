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
    var ok: bool = still_original and original_intact and loaded and fresh_hero and fresh_team and fresh_cash and fresh_book
    print("ECON_SUCCESSOR_SAVE_TEST pass=", int(ok), " fail=", int(not ok))
    get_tree().quit(0 if ok else 1)
