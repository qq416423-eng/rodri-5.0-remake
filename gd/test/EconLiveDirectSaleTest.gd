extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const B = preload("res://gd/util/EconomyMarketBgUtils.gd")
const D = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")
const Menu = preload("res://gd/util/MarketDialogueMenu.gd")
class MarketTeam extends MWTeamPlayer:
	func get_combat_power() -> int:
		return 100

var failures := 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		print("FAIL ",label)

func _ready():
	WSData.clear_data()
	WSLocationData.init_data()
	var hero = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	hero.name = "测试"
	WSData.init_player(hero)
	WSData.economy_data = {}
	WSData.system_counter = 1
	var state = B.reset_state(1,"default")
	var team := MarketTeam.new()
	WSData.set_player_team_node(team)
	team.is_in_location = true
	team.in_location_code = C.LOC_KRISTALA
	GlobalTempData.set_current_location_code(C.LOC_KRISTALA)
	WSData.save_my_goods([])
	GoodsUtils.add_goods(WSData.get_player_goods(),C.GOODS_WAX,4)
	var menu = Menu.new()
	var opts: Array = menu.sale_options(C.LOC_KRISTALA)
	check(opts.size() == 5 and not state.has("local_ledgers"),"quote")
	if opts.is_empty():
		get_tree().quit(1)
		return
	var cash: int = WSData.get_player_money()
	team.is_in_location = false
	menu.sell_quote(opts[0])
	check(WSData.get_player_money() == cash,"outside")
	team.is_in_location = true
	var board = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn").instantiate()
	add_child(board)
	await get_tree().process_frame
	board.init(C.LOC_KRISTALA)
	board.press_tab(EconomyBountyBoardInterface.TAB_MARKET)
	await get_tree().process_frame
	check(board.press_market_button_by_text("卖给 "+opts[0].oname),"board button")
	check(board.cards_root_node.get_child_count()==1,"single market")
	check(board.press_market_button_by_text("商队与托管"),"management entry")
	check(board.press_market_button_by_text("地方生计与托管"),"delegation entry")
	board.queue_free()
	menu.sell_quote(opts[0])
	check(WSData.get_player_money()==cash+410 and D._count_ws_bag_goods(C.GOODS_WAX)==0,"sale")
	B.step_days(state,3)
	var buyers = state.local_ledgers[C.LOC_KRISTALA].buyers
	check(buyers.depot.awning_repaired and buyers.public_granary.night_market_open,"day")
	var inv = B.verify_invariants(state)
	check(inv.ok,str(inv))
	state = B.reset_state(4,"default")
	WSData.system_counter = 4
	GoodsUtils.add_goods(WSData.get_player_goods(),C.GOODS_WAX,1)
	team.in_location_code = C.LOC_LIGHT_VILLAGE
	GlobalTempData.set_current_location_code(C.LOC_LIGHT_VILLAGE)
	var second: Array = menu.sale_options(C.LOC_LIGHT_VILLAGE)
	check(not second.is_empty(),"village quote")
	if not second.is_empty():
		menu.sell_quote(second[0])
		B.step_days(state,2)
		check(not state.local_ledgers[C.LOC_LIGHT_VILLAGE].buyers.weaver.loom_broken,"loom")
		check(B.verify_invariants(state).ok,"village invariant")
	var whole = B.build_initial_state(1)
	for loc in C.LOCATION_TO_NODE:
		if not loc.begins_with("MWCastle"):
			D.ensure_local_ledger(whole,loc)
	D.ensure_local_ledger(whole,D.LOC_SKAR)
	check(B.verify_invariants(whole).ok,"ledger")
	whole.local_ledgers[C.LOC_KRISTALA].buyers.shop.cash += 1
	check(not B.verify_invariants(whole).ok,"tamper")
	team.in_location_code = C.LOC_KRISTALA
	GlobalTempData.set_current_location_code(C.LOC_KRISTALA)
	state = B.reset_state(5,"default")
	WSData.save_my_goods([])
	GoodsUtils.add_goods(WSData.get_player_goods(),C.GOODS_WAX,4)
	opts = menu.sale_options(C.LOC_KRISTALA)
	var keep: Dictionary = opts.back()
	state.last_sim_day = 6
	menu.sell_quote(keep)
	check(D._count_ws_bag_goods(C.GOODS_WAX)==4,"expired")
	cash = WSData.get_player_money()
	menu.sell_quote(menu.sale_options(C.LOC_KRISTALA).back())
	check(D._count_ws_bag_goods(C.GOODS_WAX)==1 and WSData.get_player_money()==cash+320,"keep")
	WSData.set_player_team_node(null)
	team.free()
	print("LIVE_SALE fail=",failures)
	get_tree().quit(int(failures>0))
