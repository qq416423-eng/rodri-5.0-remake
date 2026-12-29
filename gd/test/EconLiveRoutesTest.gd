extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const B = preload("res://gd/util/EconomyMarketBgUtils.gd")
const MarketMenu = preload("res://gd/util/MarketDialogueMenu.gd")
const AppointedDlg = preload("res://gd/game/dialogue/AppointedHeroDialogue.gd")
const CaravanUtils = preload("res://gd/util/EconomySelfCaravanUtils.gd")
const SquadUtils = preload("res://gd/util/EconomySquadSupplyUtils.gd")
const DirectUtils = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")

class MarketTeam extends MWTeamPlayer:
	func get_combat_power() -> int:
		return 100
	func get_nop_limit() -> int:
		return 10
var failures := 0

func verify(ok: bool, label: String) -> void:
	if not ok:
		print("FAIL ", label)
		failures += 1

func _ready() -> void:
	var profitable := 0
	var repeaters := 0
	var recovered := 0
	var traded := 0
	WSData.clear_data()
	WSLocationData.init_data()
	var _hero = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero.name = "测试玩家"
	WSData.init_player(_hero)
	WSData.economy_data = {}
	WSData.system_counter = 1
	var _state: Dictionary = B.reset_state(1, "default")
	var _team := MarketTeam.new()
	WSData.set_player_team_node(_team)
	_team.is_in_location = true
	for loc in C.ALL_NODES:
		WSData.system_counter = 1
		_state = B.reset_state(1,"default")
		_team.in_location_code = loc
		GlobalTempData.set_current_location_code(loc)
		WSData.update_money(3000 - WSData.get_player_money(), true)
		var ledger := DirectUtils.ensure_local_ledger(_state,loc)
		var order := CaravanUtils.create_hired_caravan_from_ws(loc)
		if not order.ok:
			verify(false, loc)
			continue
		var cart: Dictionary = order.caravan
		for i in range(2,32):
			WSData.system_counter = i
			B.on_day_pass()
			if cart.get("trip_completed",false):
				break
		verify(B.verify_invariants(_state).ok, loc + " 商队守恒")
		if CaravanUtils.compute_caravan_net_profit(cart).net_profit > 0:
			profitable += 1
		print("TRIP ",loc," to ",cart.dest_loc," day ", WSData.system_counter," status ",cart.status," rev ",cart.total_profit," fee ",cart.paid_expenses," bought ",cart.goods_cost," profit ",CaravanUtils.compute_caravan_net_profit(cart).net_profit," note ",cart.last_report," valid ",B.verify_invariants(_state).ok)
		if CaravanUtils.can_repeat_here(cart, loc):
			verify(CaravanUtils.enable_repeat_here(cart.caravan_id), loc + " 开启常跑")
		for day in range(WSData.system_counter + 1, 62):
			WSData.system_counter = day
			B.on_day_pass()
		verify(B.verify_invariants(_state).ok, loc + " 常跑守恒")
		if int(cart.get("trips_done", 0)) >= 2:
			repeaters += 1
		if CaravanUtils.compute_caravan_net_profit(cart).net_profit > 0:
			recovered += 1
		WSData.system_counter = 1
		_state = B.reset_state(1,"default")
		ledger = DirectUtils.ensure_local_ledger(_state,loc)
		var del := EconomyLocalEvolutionUtils.enable_location_delegation_from_ws(loc,800,30,_state)
		verify(del.ok, loc + " 托管")
		if del.ok:
			var d: Dictionary = EconomyLocalEvolutionUtils.ensure_evolution_state(_state).active_delegations[loc]
			SquadUtils.consume_village_recruit_quota(_state,loc,"militia",8,{"cash":200},25)
			WSData.system_counter = 31
			var n := B.on_day_pass()
			verify(n == 30 and d.days_run == 30 and not d.active and B.verify_invariants(_state).ok, loc + " 托管守恒")
			verify(SquadUtils.get_village_recruit_pool_status(_state,loc).remaining_pool == 7, loc + " 征募恢复")
			if d.spent > 0:
				traded += 1
			print("DELEGATE ",loc," n=",n," spend=",d.spent," earned=",d.earned," days=",d.days_run," pool=",SquadUtils.get_village_recruit_pool_status(_state,loc).remaining_pool," last=",ledger.last_sim_day," valid=",B.verify_invariants(_state).ok)
	print("REPEAT_60 repeated=", repeaters, " positive=", recovered)
	verify(repeaters >= 5 and recovered >= 4, "固定开局60日常跑与回本回归")
	verify(profitable > 0, "所有线路都亏损")
	verify(traded > 0, "所有地点都无交易")
	WSData.set_player_team_node(null)
	_team.free()
	print("LIVE_ROUTES profitable=", profitable, " traded=", traded, " fail=", failures)
	get_tree().quit(1 if failures else 0)
