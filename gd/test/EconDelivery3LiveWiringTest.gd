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
	MoyanUtils.set_moyan_status(_state, true, true)

	# 2. 验证墨言隐匿矿洞对话菜单包含「军师指挥令」及 4 档全军姿态
	var _cmd_menu: Dictionary = MoyanDlg._T_MOYAN_COMMAND_MENU()
	var _opts: Array = _cmd_menu.get("next", {}).get("option_list", [])
	_check("moyan_dlg_command_menu_has_stances_and_toggle", _opts.size() == 6, "opts=%d" % _opts.size())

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
	var _del_page: Dictionary = _menu.navigate({"market_action": "local_evolution_delegate"})
	_check("market_menu_start_30d_delegation", str(_del_page.get("option_content", "")).find("30 天静默托管") != -1)

	# 连续推进 3 天真实每日钩子（MWorldScene 每日链同款调用）
	for _d in range(3):
		WSData.system_counter += 1
		MoyanUtils.on_day_pass(_state)
		EvoUtils.on_day_pass(_state)

	var _summary: String = EvoUtils.get_location_evolution_summary(C.LOC_LIGHT_VILLAGE, _state)
	_check(
		"daily_evolution_and_delegation_stepped",
		_summary.find("剩余 27 天") != -1 and _summary.find("零弹窗") != -1,
		_summary
	)

	var _stop_page: Dictionary = _menu.navigate({"market_action": "local_evolution_stop"})
	_check("market_menu_stop_delegation_receipt", str(_stop_page.get("option_content", "")).find("累计静默运行 3 天") != -1)
