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
	print("DELIVERY2_LIVE_WIRING pass=%d fail=%d" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


func _run_all() -> void:
	# 1. 初始化真实运行态市场与玩家资金/位置
	WSData.clear_data()
	WSLocationData.init_data()
	var _hero = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero.name = "测试玩家"
	WSData.init_player(_hero)
	WSData.economy_data = {}
	WSData.system_counter = 1
	var _state: Dictionary = B.reset_state(1, "default")
	DirectUtils.ensure_local_ledger(_state, C.LOC_LIGHT_VILLAGE)
	DirectUtils.ensure_local_ledger(_state, C.LOC_KRISTALA)
	DirectUtils.ensure_local_ledger(_state, "MWCity0009")

	var _team := MarketTeam.new()
	WSData.set_player_team_node(_team)
	_team.is_in_location = true
	_team.in_location_code = C.LOC_LIGHT_VILLAGE
	GlobalTempData.set_current_location_code(C.LOC_LIGHT_VILLAGE)
	WSData.update_money(2000 - WSData.get_player_money(), true)

	# 2. 通过真实 MarketDialogueMenu 雇佣领队组建自建商队
	var _menu = MarketMenu.new()
	var _money_before: int = WSData.get_player_money()
	var _hire_page: Dictionary = _menu.navigate({"market_action": "self_caravan_hire"})
	var _money_after_hire: int = WSData.get_player_money()
	_check(
		"market_menu_hire_caravan",
		_money_after_hire == _money_before - 350 and str(_hire_page.get("option_content", "")).find("已由雇佣领队") != -1,
		"before=%d after=%d" % [_money_before, _money_after_hire]
	)

	# 3. 通过真实 AppointedHeroDialogue 菜单让英雄接管商队并交接回普通领队
	var _dlg = AppointedDlg.new()
	_dlg.appointed_hero_uid = "hero_live_test_01"
	var _opt1: Dictionary = _dlg._econ_caravan_entry_option()
	_check("appointed_dlg_shows_takeover", str(_opt1.get("oname", "")) == "接管自建商队", str(_opt1.get("oname", "")))

	DialogueCustomUtils.econ_caravan_assign_hero("hero_live_test_01")
	_check("hero_is_now_leading_caravan", DialogueCustomUtils.econ_caravan_hero_is_leading("hero_live_test_01"))

	var _opt2: Dictionary = _dlg._econ_caravan_entry_option()
	_check("appointed_dlg_shows_leading_and_handoff", str(_opt2.get("oname", "")) == "自建商队（带队中）", str(_opt2.get("oname", "")))

	# 4. 触发真实每日钩子（MWorldScene 每日链同款调用）
	var _day_caravan: Dictionary = CaravanUtils.on_day_pass()
	var _day_squad: Dictionary = SquadUtils.on_day_pass()
	_check(
		"daily_hooks_step_caravan_and_skar",
		bool(_day_caravan.get("ok", false)) and int(_day_caravan.get("stepped", 0)) == 1 and bool(_day_squad.get("ok", false)) and _state.has("skar_local_source"),
		"stepped=%d has_skar=%s" % [int(_day_caravan.get("stepped", 0)), str(_state.has("skar_local_source"))]
	)

	# 5. 交接回雇佣领队，英雄恢复自由
	DialogueCustomUtils.econ_caravan_handoff_to_hired("hero_live_test_01")
	_check(
		"hero_handoff_back_to_hired",
		not DialogueCustomUtils.econ_caravan_hero_is_leading("hero_live_test_01") and DialogueCustomUtils.econ_caravan_has_hired_available()
	)

	# 6. 村庄共享募兵池真实菜单点击与扣款/扣配额
	var _m_rec_before: int = WSData.get_player_money()
	var _rec_page: Dictionary = _menu.navigate({"market_action": "village_recruit_commit"})
	var _pool_info: Dictionary = SquadUtils.get_village_recruit_pool_status(_state, C.LOC_LIGHT_VILLAGE)
	_check(
		"market_menu_village_recruit_pool",
		WSData.get_player_money() == _m_rec_before - 50 and int(_pool_info.get("remaining_pool", -1)) == 6 and str(_rec_page.get("option_content", "")).find("已招募 2 人") != -1,
		"rem=%d" % int(_pool_info.get("remaining_pool", -1))
	)

	# 7. 召回全部自建商队并返还余款到玩家真实钱包
	var _m_recall_before: int = WSData.get_player_money()
	var _recall_page: Dictionary = _menu.navigate({"market_action": "self_caravan_recall_all"})
	_check(
		"market_menu_recall_all_caravans",
		WSData.get_player_money() > _m_recall_before and str(_recall_page.get("option_content", "")).find("已召回 1 支商队") != -1,
		"before=%d after=%d" % [_m_recall_before, WSData.get_player_money()]
	)
