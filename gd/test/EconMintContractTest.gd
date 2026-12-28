extends "res://gd/test/EconStage6StateFinanceWarTest.gd"

const PanelScript = preload("res://gd/game/mwBuild/specialBuild/ModMintInterface.gd")
const LOC := C.LOC_WING_VILLAGE

func _ready() -> void:
	var market := _reset_world()
	var w := MWorldScene.new()
	w._mod_init_mint({"mod_mint_loc_data": {LOC: {"slots": [{"ore":30,"wood":2,"coins":100}]}}})
	w._mod_mint_bind_loc(LOC)
	_check("旧档默认手动", w._mint_stage() == 0 and w._mint_report().mode == 0)
	var panel := PanelScript.new()
	add_child(panel)
	panel.update_status({"contract": w._mint_report(), "level":"big", "slots":[]})
	panel._ledger.pressed.emit()
	_check("任务簿可打开", panel._book.visible and panel._story.text.contains("初试炉火"))
	panel.contract_changed.connect(func(mode, keep): w._mint_contract = {"mode":mode,"keep":keep})
	panel._sign(2)
	_check("签约保留库存", w._mint_contract.get("mode") == 2 and w._mint_contract.keep == 10)
	var initial := WSData.get_player_money()
	w._mint_run_day(LOC, 11)
	_check("只炼一次", w._mint_stage() == 1 and w._mod_mint_slots[0].out_ingot == 30 and WSData.get_player_money() == initial)
	w._mint_run_day(LOC, 12)
	var wallets: Dictionary = EconomyStage5IndustryProjectsUtils.get_stage5_readonly(market).get("escrow_wallets", {})
	_check("接班与旧币免扣", w._mint_stage() == 3 and WSData.get_player_money() == initial + 12925)
	_check("工匠实收并守恒", wallets.get("artisan_bench_" + C.LOC_KRISTALA) == 675 and EconomyMarketBgUtils.verify_invariants(market).ok)
	var save := {"mod_mint_loc_data":w._mod_mint_export_loc_data(),"mint_contract":w._mint_contract}
	w._mod_init_mint(bytes_to_var(var_to_bytes(save)))
	w._mint_run_day(LOC, 12)
	_check("同日重读不重付", w._mint_stage() == 3 and WSData.get_player_money() == initial + 12925)
	w._mod_mine_ore_stock.copper = 48.5
	w._mod_lumber_mill_wood = 15.5
	w._mint_run_day(LOC, 13)
	EconomyMarketBgUtils.step_days(market, 3)
	_check("无产权不动库存", w._mod_mine_ore_stock.copper == 48.5)
	w._mod_mine_owned = true
	w._mod_lumber_mill_owned = true
	w._mint_run_day(LOC, 14)
	_check("双炉取料保留零头", w._mod_mine_ore_stock.copper == 10.5 and w._mod_lumber_mill_wood == 13.5)
	w._mint_run_day(LOC, 15)
	_check("自动汇款", w._mod_lumber_mill_wood == 11.5 and w._mod_mint_today_income == 17100 and EconomyMarketBgUtils.verify_invariants(market).ok)
	w._mint_contract.mode = 0
	w._mod_mine_ore_stock.copper = 99
	w._mod_mint_slots[0].ingot = 1
	w._mod_mint_slots[0].wood = 1
	EconomyMarketBgUtils.step_days(market, 3)
	w._mint_run_day(LOC, 16)
	_check("手动模式保留钱匣", w._mod_mine_ore_stock.copper == 99 and w._mod_mint_slots[0].money == 450)
	w._mint_contract.mode = 2
	w._mod_lumber_mill_wood = 10.5
	w._mint_run_day(LOC, 17)
	_check("保底木材不足不抽矿", w._mod_mine_ore_stock.copper == 99 and w._mod_lumber_mill_wood == 10.5)
	w._mod_lumber_mill_wood += 1
	w._mint_run_day(LOC, 18)
	_check("补木后自动复工", w._mod_mine_ore_stock.copper == 69 and w._mod_lumber_mill_wood == 10.5)
	w._mod_init_mint({"mod_mint_loc_data": {LOC: {"total_income":13500}}})
	_check("老厂凭业绩直接接班，默认不取料", w._mint_stage() == 3 and w._mint_contract.is_empty())
	w._mod_init_mint({"mod_mint_loc_data": {LOC: {"total_income":450, "slots":[{"out_ingot":2},{"wood":1}]}}})
	w._mint_contract.mode = 1
	w._mint_run_day(LOC, 19)
	_check("半托管选有木的炉，保留场存", w._mint_stage() == 2 and w._mod_mint_today_income == 900 and w._mod_mine_ore_stock.copper == 69)
	panel.update_status({"contract":w._mint_report(), "slots":[]})
	_check("可回看账房剧情", panel._story.text.contains("第一笔汇单"))
	w.free()
	panel.queue_free()
	print("MINT pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)
