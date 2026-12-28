extends "res://gd/test/EconStage6StateFinanceWarTest.gd"

const M = preload("res://gd/util/EconomyMintMarket.gd")
const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const UI = preload("res://gd/game/mwBuild/specialBuild/ModMintInterface.gd")
const TOWN := C.LOC_DELA
const A := "MWVillage0011"
const B := "MWVillage0014"

func _ready() -> void:
	_reset_world()
	_test_credit()
	_test_issue()
	_test_fuel()
	_test_meal()
	await _test_interface()
	_test_regions()
	for rush in [false, true]:
		_run_year(rush)
	print("MINT_MARKET pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)


func _base(state: Dictionary) -> void:
	state.invariant_initial_cash = BG.get_total_cash(state)
	state.stats.initial_goods = BG.get_total_goods(state)


func _test_credit() -> void:
	var state := BG.reset_state(10)
	var hh: Dictionary = state.actors[C.ACTOR_DELA_HH]
	var seller: Dictionary = state.actors[C.ACTOR_DELA_CARRIER]
	seller.loc = TOWN
	seller.stock = {C.GOODS_BREAD: 1}
	hh.stock[C.GOODS_BREAD] = 0
	hh.cash = 15
	hh.reserved_cash = 10
	_base(state)
	var before := WSData.get_player_money()
	M.toggle(state, TOWN, "fund")
	var b := M.book(state, TOWN)
	_check("预留上限且不能重复", M.deposit(state, TOWN, 11, 500) == 180 and M.deposit(state, TOWN, 11, 500) == 0)
	var inactive := state.duplicate(true)
	M.toggle(inactive, TOWN, "fund")
	_check("取消退回且守恒", WSData.get_player_money() == before + 180 and BG.verify_invariants(inactive).ok)
	var timeout := state.duplicate(true)
	M.open_day(timeout, TOWN, 17)
	M.open_day(timeout, TOWN, 17)
	_check("空单到期退一次", WSData.get_player_money() == before + 360 and BG.verify_invariants(timeout).ok)
	state.in_transit.append({"actor":C.ACTOR_DELA_CARRIER, "qty":0, "goods_uid":C.GOODS_BREAD})
	BG._step4_local_clearing_and_pricing(state, 11)
	_check("商队不在场不垫钱", b.has("until") and hh.stock[C.GOODS_BREAD] == 0)
	state.in_transit.clear()
	var ask := BG.get_node_unit_price(state, TOWN, C.GOODS_BREAD)
	BG._step4_local_clearing_and_pricing(state, 12)
	_check("只补实际差价并保留预留款", b.has("due") and hh.cash == 10 and hh.stock[C.GOODS_BREAD] == 1 and BG.verify_invariants(state).ok, str(b))
	if not b.has("due"):
		return
	var gap := ask - 5
	_check("未用余款返还，按缺口计息", b.due == gap + gap / 10 and WSData.get_player_money() == before + 540 - gap)
	var bad := bytes_to_var(var_to_bytes(state)) as Dictionary
	M.open_day(bad, TOWN, 33)
	_check("坏账停贷，安全线不动", not M.book(bad, TOWN).has("fund") and not M.book(bad, TOWN).has("due") and BG.verify_invariants(bad).ok)
	BG._transfer_cash(seller, hh, 500)
	M.open_day(state, TOWN, 18)
	_check("未到期不扣款", b.has("due"))
	M.open_day(state, TOWN, 19)
	M.open_day(state, TOWN, 19)
	_check("到期还本付息一次", not b.has("due") and WSData.get_player_money() == before + 540 + gap / 10 and BG.verify_invariants(state).ok)


func _test_issue() -> void:
	var state := BG.reset_state(10)
	var world := MWorldScene.new()
	world._mod_init_mint({"mod_mint_loc_data":{A:{"slots":[{"ingot":30,"wood":1},{"ingot":30,"wood":1}]}, B:{"slots":[{"ingot":30,"wood":2}]}}})
	world._mint_run_day(A,11)
	world._mint_run_day(B,11)
	var b := M.book(state, TOWN)
	_check("同城共享，额度耗尽不烧木不吞锭", b.room == 0 and world._mod_mint_slots[0].wood == 2 and world._mod_mint_slots[0].ingot == 30)
	var control := state.duplicate(true)
	M.toggle(state, TOWN, "rush")
	world._mint_run_day(B,12)
	_check("急铸一次且不得连续透支", world._mod_mint_today_income == 15300 and b.heat == 12 and not M.toggle(state, TOWN, "rush"))
	var higher := false
	for day in range(12, 18):
		BG._step4_local_clearing_and_pricing(control, day)
		BG._step4_local_clearing_and_pricing(state, day)
		for uid in C.CORE_GOODS:
			if BG.get_node_unit_price(state,TOWN,uid) > BG.get_node_unit_price(control,TOWN,uid):
				higher = true
		M.close_day(state.nodes[TOWN], day)
		M.close_day(control.nodes[TOWN], day)
		if day == 12:
			_check("急铸少补12锭", b.room + 12 == M.book(control,TOWN).room)
	_check("行情真实响应且六日后恢复信用", higher and b.heat == 0 and M.toggle(state,TOWN,"rush"))
	_check("余量不越上限", b.room == M.CAP)
	world.free()


func _test_fuel() -> void:
	var state := BG.reset_state(10)
	var hh: Dictionary = state.actors[C.ACTOR_DELA_HH]
	hh.stock[C.GOODS_TIMBER] = 4
	state.nodes[TOWN].price_bp[C.GOODS_TIMBER] = 10000
	_base(state)
	var world := MWorldScene.new()
	world._mod_init_mint({"mod_mint_loc_data":{A:{"total_income":13500}}, "mint_contract":{"mode":2}})
	world._mod_mine_owned = true
	world._mod_mine_ore_stock.copper = 70
	M.toggle(state, TOWN, "wood")
	EconomyStage2MarketUtils.reserve_actor_stock(state,C.ACTOR_DELA_HH,C.GOODS_TIMBER,1)
	world._mint_run_day(A,11)
	_check("预留木材不动", world._mod_mine_ore_stock.copper == 70)
	hh.stock[C.GOODS_TIMBER] += 1
	state.stats.initial_goods = BG.get_total_goods(state)
	var cash := WSData.get_player_money()
	world._mint_run_day(A,12)
	_check("一日一木，实付实烧", cash == WSData.get_player_money()+100 and world._mod_mine_ore_stock.copper == 40 and hh.stock[C.GOODS_TIMBER] == 4 and BG.verify_invariants(state).ok)
	world.free()


func _test_interface() -> void:
	var state := BG.reset_state(10)
	var loc := WSLocationData.get_city_data(A)
	loc.build_slot = [{"code":"fixture"}]
	loc.build_info = {"fixture":{"build_status":LocationBuildConstants.BUILD_STATUS_ENUM.FINISH,"build_code":LocationBuildConstants.BUILD_CODE_ENUM.MINT,"build_level":0}}
	var hero := SoldierUtils.get_player_hero_json()
	hero.fief_info = [A]
	GlobalTempData.set_current_location_code(A)
	var world := MWorldScene.new()
	world._mod_mint_bind_loc(A)
	var panel := UI.new()
	add_child(panel)
	world.mod_mint_interface_node = panel
	panel.mint_policy.connect(world._mint_policy)
	world._mod_mint_refresh_panel()
	panel._ledger.pressed.emit()
	panel._market_tab.pressed.emit()
	panel._policy_buttons.fund.pressed.emit()
	await get_tree().process_frame
	_check("市场页实际点击启用垫款", panel._market_box.visible and M.book(state,TOWN).has("fund") and panel._contract.fund)
	var edit := panel._take_money_edit
	edit.text = "0"
	_check("误填零不取空", panel._parse_amount(edit) < 0)
	edit.text = "abc"
	_check("误填文字不取空", panel._parse_amount(edit) < 0)
	edit.text = ""
	_check("留空才取全部", panel._parse_amount(edit) == 0)
	hero.fief_info = []
	_check("领地丢失立即失权", not world._mod_mint_slot_valid(0))
	panel.queue_free()
	world.free()


func _run_year(rush: bool) -> void:
	var state := BG.reset_state(0)
	var w := MWorldScene.new()
	w._mod_init_mint({"mod_mint_loc_data":{A:{"total_income":13500}}, "mint_contract":{"mode":2}})
	w._mod_mine_owned = true
	w._mod_lumber_mill_owned = true
	w._mod_mine_ore_stock.copper = 50000
	w._mod_lumber_mill_wood = 50000
	M.toggle(state, TOWN, "fund")
	var gross := 0
	var qty := 0
	var peak := 0
	var ok := true
	for day in range(1,366):
		if rush and not M.book(state,TOWN).has("rush"):
			M.toggle(state,TOWN,"rush")
		for village in ([A,B] if day%2 else [B,A]):
			w._mint_run_day(village,day)
			gross += w._mod_mint_today_income
		BG.step_days(state,1)
		ok = ok and BG.verify_invariants(state).ok
		peak = maxi(peak, JSON.stringify(state).to_utf8_buffer().size())
		if day%30 == 0:
			WSData.economy_data[C.DATA_KEY] = bytes_to_var(var_to_bytes(state))
			state = BG.get_state()
	qty = 50000 - int(w._mod_mine_ore_stock.copper)
	for plant in w._mod_mint_loc_data.values():
		for slot in plant.slots:
			qty -= int(slot.ore+slot.ingot+slot.out_ingot)
	print("MINT_YEAR rush=",rush," gross=",gross," qty=",qty," peak=",peak," book=",M.book(state,TOWN))
	_check("全年钱货守恒，铜量与铸额一致", ok and M.book(state,TOWN).get("meals", 0) > 0 and qty > 0 and gross >= qty * 450 and gross <= qty * 510 and peak < 25600)
	w.free()


func _test_meal() -> void:
	var state := BG.reset_state(10)
	var b := M._ensure(state,TOWN)
	var hh: Dictionary = state.actors[C.ACTOR_DELA_HH]
	var wallets: Dictionary = EconomyStage5IndustryProjectsUtils.ensure_stage5_state(state).escrow_wallets
	var key := "artisan_bench_" + TOWN
	wallets[key] = 200
	b.shift = 11
	state.nodes[TOWN].price_bp[C.GOODS_BREAD] = 10000
	for id in C.CARRIER_ACTORS:
		state.actors[id].stock[C.GOODS_BREAD] = 0
	hh.stock[C.GOODS_BREAD] = 3
	M.worker_meal(state,TOWN,11)
	_check("家户三份保底", not b.has("meal") and wallets[key] == 200)
	hh.stock[C.GOODS_BREAD] = 4
	_base(state)
	M.worker_meal(state,TOWN,12)
	M.worker_meal(state,TOWN,12)
	_check("工匠用工资买一份，不重复扣粮", wallets[key] == 100 and b.meals == 1 and hh.stock[C.GOODS_BREAD] == 3 and BG.verify_invariants(state).ok)


func _test_regions() -> void:
	var state := BG.reset_state(0)
	for city in C.CITY_LOCATIONS:
		M.toggle(state, city, "fund")
		M.toggle(state, city, "wood")
		M.deposit(state, city, 1, 500)
		M.strike(M.book(state,city), 10)
	M.toggle(state, TOWN, "rush")
	M.strike(M.book(state,TOWN), 30)
	var snapshot := {"system_counter": 1, "player_data": WSData.player_data, "economy_data":WSData.economy_data}
	WSData.load_save_data(bytes_to_var(var_to_bytes(snapshot)))
	state = BG.get_state()
	_check("八城存档分别保留托管与压力", M.book(state,TOWN).heat == 12 and M.book(state,C.LOC_ALTALIS).heat == 0 and M.book(state,TOWN).until == 6 and BG.verify_invariants(state).ok)
	var ok := true
	for day in range(1,31):
		BG.step_days(state,1)
		ok = ok and BG.verify_invariants(state).ok
	_check("八城托管读档后持续守恒", ok and M.book(state,TOWN).heat == 0 and JSON.stringify(state).to_utf8_buffer().size() < 25600)
