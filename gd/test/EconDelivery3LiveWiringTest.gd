extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const B = preload("res://gd/util/EconomyMarketBgUtils.gd")
const MarketMenu = preload("res://gd/util/MarketDialogueMenu.gd")
const AppointedDlg = preload("res://gd/game/dialogue/AppointedHeroDialogue.gd")
const MoyanDlg = preload("res://gd/game/dialogue/ModHero0002Dialogue.gd")
const MoyanUtils = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
const EvoUtils = preload("res://gd/util/EconomyLocalEvolutionUtils.gd")
const DirectUtils = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")

class MarketTeam extends MWTeamPlayer:
	func get_combat_power() -> int:
		return 100

var _pass_count: int = 0
var _fail_count: int = 0


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass_count += 1
		print("PASS: %s %s" % [_name, _detail])
	else:
		_fail_count += 1
		print("FAIL: %s %s" % [_name, _detail])


func _ready() -> void:
	_run_all()
	print("DELIVERY3_LIVE_WIRING pass=%d fail=%d" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


func _run_all() -> void:
	# 1. 初始化运行态与墨言在队状态
	WSData.clear_data()
	WSLocationData.init_data()
	var _hero = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero.name = "测试玩家"
	WSData.init_player(_hero)
	WSData.economy_data = {}
	WSData.system_counter = 1
	var _state: Dictionary = B.reset_state(1, "default")
	DirectUtils.ensure_local_ledger(_state, C.LOC_LIGHT_VILLAGE)
	var _team := MarketTeam.new()
	WSData.set_player_team_node(_team)
	_team.is_in_location = true
	_team.in_location_code = C.LOC_LIGHT_VILLAGE
	GlobalTempData.set_current_location_code(C.LOC_LIGHT_VILLAGE)

	# 模拟招募墨言 (mod_hero_0002)
	var moyan: Dictionary = SoldierUtils.get_json_by_hero_uid("mod_hero_0002")
	var old_flag: String = str(moyan.get("current_dialogue_flag", "FIRST_MEET"))
	moyan["current_dialogue_flag"] = "ARRIVED"
	_check("story_unlocks_moyan", MoyanUtils.sync_moyan_unlock_from_ws(_state))
	moyan["current_dialogue_flag"] = old_flag

	# 2. 验证墨言隐匿矿洞对话菜单包含「军师指挥令」及 4 档全军姿态
	var _cmd_menu: Dictionary = MoyanDlg._T_MOYAN_COMMAND_MENU()
	var _opts: Array = _cmd_menu.get("next", {}).get("option_list", [])
	_check("moyan_dlg_command_menu_has_stances_and_toggle", _opts.size() == 6, "opts=%d" % _opts.size())

	for i in range(4):
		var option: Dictionary = _opts[i]
		var stance: String = option.custom_func.params[0]
		DialogueCustomUtils.econ_moyan_set_stance(stance)
		_check("对话姿态 " + option.oname, MoyanUtils.STANCE_NAMES.get(stance) == option.oname and MoyanUtils.get_army_stance_from_ws(_state) == stance)

	# 3. 验证全军姿态切换回调 + 单队锁定开关（AppointedHeroDialogue）
	DialogueCustomUtils.econ_moyan_set_stance("converge_assault")
	_check("moyan_set_stance_converge", MoyanUtils.get_army_stance_from_ws(_state) == "converge_assault")

	var _dlg = AppointedDlg.new()
	_dlg.appointed_hero_uid = "hero_guard_01"
	var _lock_opt1: Dictionary = _dlg._econ_moyan_lock_option()
	_check("appointed_dlg_shows_lock_btn", str(_lock_opt1.get("oname", "")).find("锁定分队") != -1)
	DialogueCustomUtils.econ_moyan_toggle_squad_lock("hero_guard_01")
	_check("squad_lock_toggled_on", DialogueCustomUtils.econ_moyan_is_squad_locked("hero_guard_01"))
	var _lock_opt2: Dictionary = _dlg._econ_moyan_lock_option()
	_check("appointed_dlg_shows_unlock_btn", str(_lock_opt2.get("oname", "")).find("解锁分队") != -1)

	# 4. 验证手机端大地图【军师令】HUD 开关 + 点敌弹指令 + 点空白自动退出
	var _tog_on: Dictionary = MoyanUtils.toggle_map_command_mode_from_ws("hero_guard_01", _state)
	_check("hud_moyan_toggle_on", bool(_tog_on.get("active", false)) and str(_tog_on.get("label", "")) == "军师令: 开")
	var _tap_enemy: Dictionary = MoyanUtils.handle_map_tap_in_command_mode(_state, "visible_enemy", "bandit_01")
	_check("hud_map_tap_enemy_actions", bool(_tap_enemy.get("handled_by_moyan", false)) and _tap_enemy.get("actions", []).size() >= 2)
	var _tap_blank: Dictionary = MoyanUtils.handle_map_tap_in_command_mode(_state, "blank", "")
	_check("hud_map_tap_blank_exits", bool(_tap_blank.get("cancelled", false)))

	# 5. 验证 MarketDialogueMenu 地方生计与 30 天静默托管 + 每日钩子步进
	var _menu = MarketMenu.new()
	var wallet_before: int = WSData.get_player_money()
	var _del_page: Dictionary = _menu.navigate({"market_action": "local_evolution_delegate"})
	_check("market_menu_start_30d_delegation", str(_del_page.get("option_content", "")).find("30 天静默托管") != -1)

	_check("delegation_reserves_800_and_balances",WSData.get_player_money()==wallet_before-800 and B.verify_invariants(_state).ok)
	_menu.navigate({"market_action":"local_evolution_delegate"})
	_check("cannot_debit_twice",WSData.get_player_money()==wallet_before-800)

	# 连续推进 3 天真实每日钩子（MWorldScene 每日链同款调用）
	for _d in range(3):
		WSData.system_counter += 1
		MoyanUtils.on_day_pass(_state)
		EvoUtils.on_day_pass(_state)
		EvoUtils.on_day_pass(_state)

	var _summary: String = EvoUtils.get_location_evolution_summary(C.LOC_LIGHT_VILLAGE, _state)
	_check(
		"daily_evolution_and_delegation_stepped",
		_summary.contains("余 27 天") and _summary.contains("日常不弹窗") and _summary.contains("已用 0/800 德里"),
		_summary
	)

	var active: Dictionary = EvoUtils.ensure_evolution_state(_state).active_delegations[C.LOC_LIGHT_VILLAGE]
	_check("day_hook_is_idempotent_and_no_fictional_spend",int(active.days_run)==3 and int(active.spent)==0)
	var _stop_page: Dictionary = _menu.navigate({"market_action": "local_evolution_stop"})
	_check("market_menu_stop_delegation_receipt", str(_stop_page.get("option_content", "")).find("累计运行 3 天") != -1)

	_menu.navigate({"market_action": "local_evolution_stop"})
	_check("unused_budget_returned_once",WSData.get_player_money()==wallet_before and B.verify_invariants(_state).ok)
	# 翼村有余蜡且杂货摊有真实采购预算时，托管才发生买卖。
	var loc := C.LOC_WING_VILLAGE
	_team.in_location_code = loc
	GlobalTempData.set_current_location_code(loc)
	var ledger := DirectUtils.ensure_local_ledger(_state, loc)
	var producer: Dictionary = ledger.buyers.wax_maker
	var shop: Dictionary = ledger.buyers.shop
	var source: Dictionary = _state.actors[C.ACTOR_WING_VILLAGE]
	source.cash -= 250
	shop.cash += 250
	DirectUtils.register_or_update_demand(_state,loc,"delegation_wax","shop",C.GOODS_WAX,1,120)
	_menu.navigate({"market_action": "local_evolution_delegate"})
	WSData.system_counter += 1
	EvoUtils.on_day_pass(_state)
	_check("delegation_trade_uses_real_stock",producer.stock[C.GOODS_WAX]==1 and shop.stock[C.GOODS_WAX]==1)
	_menu.navigate({"market_action": "local_evolution_stop"})
	_check("delegation_refunds_net_proceeds",WSData.get_player_money()==wallet_before+20 and B.verify_invariants(_state).ok)
	WSData.set_player_team_node(null)
	_dlg.free()
	_team.free()
