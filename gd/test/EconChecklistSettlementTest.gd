extends "res://gd/test/EconSelfCaravanSettlementTest.gd"

const Evo = preload("res://gd/util/EconomyLocalEvolutionUtils.gd")
const Dispatch = preload("res://gd/util/EconomyDispatchUtils.gd")
const DC = preload("res://gd/constant/EconomyDispatchConstants.gd")
const HERO := "test_hero"


func _ready() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.init_player(CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true))
	team = MarketTeam.new()
	WSData.set_player_team_node(team)
	team.is_in_location = true
	team.in_location_code = HOME
	GlobalTempData.set_current_location_code(HOME)
	_catchup()
	_orders()
	_leader()
	_muster_and_legacy()
	_local_growth()
	WSData.set_player_team_node(null)
	team.free()
	print("CHECKLIST_SETTLEMENT pass=", _pass_count, " fail=", _fail_count)
	get_tree().quit(1 if _fail_count else 0)


func _catchup() -> void:
	var cart := _hire()
	_check("托管扣款", Evo.enable_location_delegation_from_ws(HOME, 800).ok and WSData.get_player_money() == 3150)
	var job: Dictionary = state.local_evolution.active_delegations[HOME]
	WSData.system_counter = 40
	_check("补算30天", B.on_day_pass() == 30)
	_check("商队逐日跑完一趟", cart.get("trip_completed", false) and cart.status == "idle")
	_check("托管按期完成", not job.active and job.days_run == 30 and job.days_left == 0)
	var refund := WSData.get_player_money()
	_check("余额回到主队", job.cash == 0 and refund == 3950 + job.earned - job.spent)
	_check("跳天后钱货守恒", B.verify_invariants(state).ok)
	_check("同日重入不重复结算", B.on_day_pass() == 0 and WSData.get_player_money() == refund and job.days_run == 30)
	_hire()
	WSData.system_counter = 20
	Evo.enable_location_delegation_from_ws(HOME)
	B.on_day_pass()
	_check("新托管不追算设立前的日期", state.local_evolution.active_delegations[HOME].days_run <= 1)


func _order() -> Dictionary:
	return SquadUtils.create_multi_household_buy_order(state, HOME, HOME, C.GOODS_LINEN, 4, 150, 12, C.ACTOR_BLUE_BANNER)


func _orders() -> void:
	_hire()
	var payer: Dictionary = state.actors[C.ACTOR_BLUE_BANNER]
	payer.cash = 1000
	payer.loc = DEST
	_check("异地下单不扣款", not _order().ok and payer.cash == 1000)
	payer.loc = HOME
	payer.reserved_cash = 500
	_check("预留款不可用来下单", not _order().ok and payer.cash == 1000)
	payer.reserved_cash = 0
	payer.cash = 1000
	var res := _order()
	_check("在场下单", res.ok and payer.cash == 400)
	if not res.ok:
		return
	var order: Dictionary = res.order
	state.local_ledgers[HOME].buyers.hh = {"role":"households", "present":true, "cash":0, "stock":{C.GOODS_LINEN:1}}
	_check("部分交货", SquadUtils.deliver_to_buy_order(state, res.order_id, "hh", 1, 10).ok)
	state.in_transit.append({"actor":C.ACTOR_BLUE_BANNER})
	_check("在途不可提货", not SquadUtils.pickup_buy_order_goods(state, res.order_id, HOME).ok and order.picked_up_qty == 0)
	state.in_transit.pop_back()
	B.step_days(state, 2)
	_check("日结退回未交货部分", order.status == "expired" and order.escrow_cash == 0 and order.refunded_cash == 450)
	_check("到期不重退", SquadUtils.settle_buy_order_end_of_day(state, res.order_id, 13).refunded == 0)


func _leader() -> void:
	var cart := _hire()
	var squad := {"hero_uid": HERO, "status": "idle"}
	var dispatch := {DC.FIELD_STATUS: DC.STATUS_ACTIVE, DC.FIELD_HERO_UID: HERO}
	Dispatch.get_dispatch_list().append(dispatch)
	_check("出勤中不能带队", not CaravanUtils.assign_hero_squad_to_caravan(state, cart.caravan_id, squad).ok)
	Dispatch.get_dispatch_list().erase(dispatch)
	if cart.leader_type == "hired":
		CaravanUtils.assign_hero_squad_to_caravan(state, cart.caravan_id, squad)
	_check("带队中不可另派", Dispatch.get_block_reason(HERO, DC.KIND_GUARD) != "")
	var dlg := AppointedDlg.new()
	dlg.appointed_hero_uid = HERO
	var names := []
	for option in dlg.get_current_dialogue_template().option_list:
		names.append(option.oname)
	_check("带队时保留交接并收起派遣与驻扎", "自建商队（带队中）" in names and "派遣" not in names and "分队驻扎" not in names)
	dlg.free()
	var report := DialogueCustomUtils.econ_caravan_hero_status_text(HERO)
	_check("口述行程与实际周转金一致", report.contains(C.LOCATION_LABEL[HOME]) and report.contains(C.LOCATION_LABEL[DEST]) and report.contains("1000"), report)


func _muster_and_legacy() -> void:
	const M = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
	var old := {"moyan_command": {"unlocked": true, "muster_batches": {"muster_1": {"returned": true}}}}
	var loaded: Dictionary = bytes_to_var(var_to_bytes(old))
	var m := M.ensure_moyan_state(loaded)
	_check("旧档缺失字段补齐，不丢已结批次", m.unlocked and m.has("chains") and m.muster_batches.has("muster_1"))
	var rider := {"soldier_instance_id": "a", "troop_uid": "cav"}
	var pool := {"pool_id": "home", "soldiers": [rider]}
	var squad := {"squad_uid": "away", "max_capacity": 1, "soldiers": []}
	var preview := M.preview_temp_muster(loaded, [pool], "cav", 1, 1)
	pool.soldiers.append({"soldier_instance_id": "a", "troop_uid": "cav", "severely_wounded": true})
	var result := M.commit_temp_muster(loaded, {"home":pool}, squad, preview, 10)
	_check("重号伤员不随同一人名额被调走", not result.ok and pool.soldiers.size() == 2 and squad.soldiers.is_empty())
	pool.soldiers.pop_back()
	result = M.commit_temp_muster(loaded, {"home":pool}, squad, preview, 10)
	_check("补齐序号后仍保留旧批次", result.ok and result.batch_id != "muster_1" and m.muster_batches.muster_1.returned)
	if not result.ok:
		return
	var wrong := {"pool_id": "other", "soldiers": []}
	var pending := M.return_temp_troops_to_origin(loaded, result.batch_id, squad, {"home":wrong})
	_check("原队映射失配时保留待归建人员", pending.pending_return.size() == 1 and wrong.soldiers.is_empty() and squad.soldiers.size() == 1)
	var returned := M.return_temp_troops_to_origin(loaded, result.batch_id, squad, {"home":pool})
	_check("原队恢复后可归建一次", returned.ok and squad.soldiers.is_empty() and pool.soldiers.size() == 1)


func _local_growth() -> void:
	var cart := _hire()
	var seller: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[DEST]]
	seller.stock[C.GOODS_BREAD] = 6
	state.stats.initial_goods = B.get_total_goods(state)
	var cash: int = cart.working_cash
	# 只给面包留余货，分别验证发车时已承诺的费用和真正可用的现金。
	var limited := state.duplicate(true)
	var tight: Dictionary = limited.player_self_caravans.list[cart.caravan_id]
	var stock: Dictionary = limited.actors[C.NODE_PRIMARY_ACTOR[DEST]].stock
	for uid in C.CORE_GOODS:
		if uid != C.GOODS_BREAD:
			stock[uid] = 0
	limited.stats.initial_goods = B.get_total_goods(limited)
	tight.trip_fee = 8
	tight.return_reserve_cash = cash - int(C.REF_PRICE[C.GOODS_BREAD] * 0.85)
	CaravanUtils._load_backhaul(limited, tight, 10)
	_check("回货采购不能动用待付策略费", not tight.has("backhaul") and tight.working_cash == cash and stock[C.GOODS_BREAD] == 6)
	tight.return_reserve_cash -= 8
	CaravanUtils._load_backhaul(limited, tight, 10)
	_check("预留策略费后刚好够一件回货", tight.get("backhaul") == C.GOODS_BREAD and tight.working_cash == tight.return_reserve_cash + 8 and B.verify_invariants(limited).ok)
	CaravanUtils._load_backhaul(state, cart, 10)
	_check("回程实付进货", cart.has("backhaul") and cart.working_cash < cash and B.verify_invariants(state).ok)
	if cart.has("backhaul"):
		# 到家当天无人收货，下一天卖掉回货后也要重新按当日行情选线。
		cart.shared_route = true
		cart.standing_loop = true
		cart.trip_completed = true
		cart.route_ready = true
		for dest in C.CITY_LOCATIONS:
			ROAD.set_route_disruption(state, HOME, dest, 12)
		_advance(11)
		_check("回程实际交割", not cart.has("backhaul") and cart.working_cash > cash and B.verify_invariants(state).ok)
		_check("卖完积存的回货后重新选线，不沿用旧报价", cart.status == "idle" and not cart.route_ready)
	_hire()
	var ledger: Dictionary = state.local_ledgers[HOME]
	var local: Dictionary = state.actors[SELLER]
	local.stock[WAX] -= 1
	ledger.buyers.weaver.stock[WAX] += 1
	local.stock[C.GOODS_LINEN] = 0
	# 模拟商人带来订单预款，先从实际城镇余额转出，保留无钱时停工的约束。
	state.actors[C.ACTOR_KRISTALA_HH].cash -= 700
	local.cash += 700
	state.stats.initial_goods = B.get_total_goods(state)
	for day in range(11, 21):
		DirectUtils.advance_local_settlement_day(state, HOME, day)
		Evo.on_day_pass(state, day)
	_check("实际订单和发薪推动织棚", ledger.get("landmark") == "weaving_shed" and ledger.buyers.weaver.worker_cash > 55, str(ledger.get("landmark")))
	_check("织棚交货守恒", B.verify_invariants(state).ok)
	var before: int = ledger.buyers.weaver.worker_cash
	DirectUtils.advance_local_settlement_day(state, HOME, 20)
	_check("重进不重付", ledger.buyers.weaver.worker_cash == before)
