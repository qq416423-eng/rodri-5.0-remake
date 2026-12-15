# 经营支柱 M3 修「悬赏队伍全是原版首领」的实测探针
#
# 只读跑真实逻辑，不改生产代码。驱动真实的 WSData / 配置表 / 大地图 MWorldScene / 原版会面对话。
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconBountyBossFixProbe.tscn
#
# 逐条判定：
#   [A] 城市悬赏接单后出现的队伍：节点类 / team_name / leader_uid / npc_team_code / 人数 / 对话选项
#   [B] 村民委托接单后出现的队伍：同上
#   [C] 队伍不是原版首领：节点类不是 MWTeamRobberBoss、代码不在 VILLAIN_BOSS_CONFIG、不带英雄
#   [D] 人数和布告栏上写的一致
#   [E] 会面对话里有「进攻」
#   [F] 不占原版首领的刷新位（is_team_exist 没被置真）
extends Node


const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5
const BATTLE_ID: String = "econ_bounty_bossfix_probe_battle"
const CITY_CODE_LIST: Array = [
	"MWCity0001", "MWCity0002", "MWCity0003", "MWCity0004",
	"MWCity0005", "MWCity0006", "MWCity0007", "MWCity0008",
]

var _mworld: Node = null
var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	print("=== ECON_BOUNTY_BOSSFIX_PROBE START ===")
	await _setup_world()
	if _mworld == null:
		print("[FATAL] 大世界没起来，后面全部跳过")
		print("=== ECON_BOUNTY_BOSSFIX_PROBE END ===")
		get_tree().quit(1)
		return

	var _city_code: String = _find_city_code()
	var _village_code: String = _find_village_code()
	print("\n---- [环境] ----")
	print("  城市据点 = ", _city_code, "   村庄据点 = ", _village_code)
	print("  玩家战力 = ", EconomyBountyUtils.get_player_power())
	print("  BOSS_BOUNTY_ENABLED = ", EconomyConfig.BOSS_BOUNTY_ENABLED)

	await _probe_one(_city_code, EconomyBountyConstants.KIND_CITY, "[A] 城市悬赏")
	await _probe_one(_village_code, EconomyBountyConstants.KIND_VILLAGER, "[B] 村民委托")

	print("\n---- 汇总：通过 ", _pass, " 项，失败 ", _fail, " 项 ----")
	print("=== ECON_BOUNTY_BOSSFIX_PROBE END ===")
	get_tree().quit(0 if _fail == 0 else 1)


# ------------------------------------------------------------------ 搭真实大世界

func _setup_world() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()

	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "探针"
	WSData.init_player(_character)

	var _scene_res = load("res://tscn/game/MWorldScene.tscn")
	if _scene_res == null:
		print("[FATAL] MWorldScene.tscn 加载失败")
		return
	_mworld = _scene_res.instantiate()
	GlobalNode.mworld_scene = _mworld
	add_child(_mworld)
	_mworld.init({})
	await get_tree().process_frame
	await get_tree().process_frame

	# 只停时钟，树保持不暂停（队伍状态机要跑）
	_mworld.mw_clock_and_day_light_controller_node.stop()
	get_tree().paused = false

	for _index in range(SOLDIER_COUNT):
		WSData.player_data.team.append(_make_soldier())
	WSData.refresh_wages()
	_mworld.player_team_node.refresh_team_info(true)

	var _hero: Dictionary = SoldierUtils.get_player_hero_json()
	if not _hero.has("reputation_value"):
		_hero["reputation_value"] = 0

	WSData.system_counter = 0.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	var _money_now: int = WSData.get_player_money()
	if _money_now < 100000:
		WSData.update_money(100000 - _money_now, false)
	WSData.economy_data = {}
	EconomyTrackUtils.clear_all_targets()


func _make_soldier() -> Dictionary:
	return {
		"uid": SOLDIER_UID,
		"htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
		"living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
	}


func _find_city_code() -> String:
	for _code: String in CITY_CODE_LIST:
		if GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
			return _code
	return ""


func _find_village_code() -> String:
	for _code: String in WSLocationData.city_data.keys():
		if EconomyBountyUtils.is_village_location(_code) and GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
			return _code
	return ""


# ------------------------------------------------------------------ 工具

func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("    [PASS] ", _name, ("  " + _detail) if _detail != "" else "")
	else:
		_fail += 1
		print("    [FAIL] ", _name, ("  " + _detail) if _detail != "" else "")


func _node_class_name(_node: Node) -> String:
	var _script = _node.get_script()
	if _script != null:
		return str(_script.resource_path)
	return _node.get_class()


func _count_hero(_team_node: MWTeam) -> int:
	var _count: int = 0
	for _simple in _team_node.json.get("team", []):
		if not (_simple is Dictionary):
			continue
		if int(_simple.get("htype", -1)) == BSSoldierConstants.H_TYPE_ENUM.HERO:
			_count += 1
	return _count


func _find_option_step(_template: Dictionary) -> Dictionary:
	var _step: Dictionary = _template
	for _index in range(10):
		if _step.is_empty():
			return {}
		if int(_step.get("step_type", -1)) == DialogueConstants.STEP_TYPE_ENUM.OPTION:
			return _step
		if _step.has("next") and _step.get("next") is Dictionary:
			_step = _step.get("next")
		else:
			return {}
	return {}


# 模板层的可见选项名
func _visible_option_names(_node: MWTeam) -> Array:
	var _names: Array = []
	if _node == null or not is_instance_valid(_node):
		return _names
	var _a_info: Dictionary = _mworld.player_team_node.get_dialogue_info()
	var _b_info: Dictionary = _node.get_dialogue_info()
	var _template: Dictionary = _node.get_dialogue_template(_a_info, _b_info)
	if _template.is_empty():
		return _names
	var _option_step: Dictionary = _find_option_step(_template)
	if _option_step.is_empty():
		return _names
	var _turn = _option_step.get("turn", DialogueConstants.SPEAKER_ENUM.A)
	for _option in _option_step.get("option_list", []):
		if not (_option is Dictionary):
			continue
		var _oname: String = str(_option.get("oname", ""))
		if _option.has("str_from_func"):
			_oname = DialogueUtils.handle_str_from_func(_oname, _option.get("str_from_func"))
		if _oname == "":
			var _type_config = DialogueConstants.OPTION_TYPE_CONFIG.get(_option.get("otype", ""))
			if _type_config != null:
				_oname = str(_type_config.get("name", ""))
		if DialogueUtils.condition_match(_option, _turn, _a_info, _b_info):
			_names.append(_oname)
	return _names


# 等目标队伍真的从场上消失（原有结算里队伍是先改状态、之后几帧才删掉）
func _wait_team_gone(_team_code: String, _max_frames: int = 600) -> bool:
	for _frame in range(_max_frames):
		if EconomyBountyUtils.find_team_node(_team_code) == null:
			return true
		await get_tree().process_frame
	return EconomyBountyUtils.find_team_node(_team_code) == null


# 用大地图已有的战斗结算函数结算一场「玩家打赢」
func _fight_and_win(_enemy_node: MWTeam) -> void:
	WSData.battle_data[BATTLE_ID] = {
		MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1: [WSData.get_player_team_node().get_uid()],
		MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2: [_enemy_node.get_uid()],
	}
	GlobalTempData.current_battle_uid = BATTLE_ID
	GlobalTempData.player_battle_result = BattleConstants.BATTLE_RESULT_ENUM.VICTORY
	_mworld._handle_player_battle_end()

# 摆榜：一直摆到有卡为止（村庄 60% 概率，没摆出来就往后推一个周期）
func _board_with_slots(_location_code: String) -> Dictionary:
	var _board: Dictionary = {}
	for _try in range(40):
		_board = EconomyBountyUtils.generate_board(_location_code)
		if not _board.get("slots", []).is_empty():
			return _board
		WSData.system_counter += float(EconomyConfig.BOUNTY_CYCLE_DAYS)
	return _board


# ------------------------------------------------------------------ 主测

func _probe_one(_location_code: String, _want_kind: String, _title: String) -> void:
	print("\n---- ", _title, "  据点 ", _location_code, " ----")
	if _location_code == "":
		_check(_title + "：找到据点", false)
		return

	var _board: Dictionary = _board_with_slots(_location_code)
	var _slots: Array = _board.get("slots", [])
	var _slot: Dictionary = {}
	for _candidate: Dictionary in _slots:
		if str(_candidate.get(EconomyBountyConstants.FIELD_KIND, "")) == _want_kind:
			_slot = _candidate
			break
	if _slot.is_empty():
		print("    板上没有 ", _want_kind, " 类的卡，板上 kinds = ",
			_slots.map(func(_s: Dictionary) -> String: return str(_s.get(EconomyBountyConstants.FIELD_KIND, ""))))
		_check(_title + "：板上有这一类的悬赏", false)
		return

	var _template_code: String = str(_slot.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
	var _want_count: int = int(_slot.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, 0))
	print("    板上：kind=", _want_kind, " 模板队伍代码=", _template_code,
		"（", EconomyBountyUtils.get_team_name(_template_code), "） 人数=", _want_count,
		" 赏金=", int(_slot.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0)))

	var _result: Dictionary = EconomyBountyUtils.accept_bounty(
		_location_code, str(_slot.get(EconomyBountyConstants.FIELD_ID, ""))
	)
	if not bool(_result.get("ok", false)):
		_check(_title + "：接单成功", false, "reason=" + str(_result.get("reason", "")))
		return
	var _bounty: Dictionary = _result.get("bounty", {})
	var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
	var _node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
	if _node == null or not is_instance_valid(_node):
		_check(_title + "：目标队伍出现在地图上", false, "spawn_code=" + _spawn_code)
		return

	# ---- 要求里点名要打印的六项 ----
	var _class_name: String = _node_class_name(_node)
	var _team_name: String = str(_node.json.get("team_name", ""))
	var _leader_uid: String = _node.get_leader_uid()
	var _npc_team_code: String = _node.get_npc_team_code()
	var _count: int = int(_node.team_info.count)
	var _options: Array = _visible_option_names(_node)
	print("    节点类      = ", _class_name)
	print("    team_name   = '", _team_name, "'")
	print("    leader_uid  = ", _leader_uid)
	print("    npc_team_code = ", _npc_team_code)
	print("    人数        = ", _count, "（板上写 ", _want_count, "）  英雄数 = ", _count_hero(_node))
	print("    对话选项    = ", _options)
	print("    small_type  = ", _node.get_team_small_type(),
		"  generate_origin = ", str(_node.json.get("generate_origin", "")),
		"  generate_enery = ", str(_node.json.get("generate_enery", "")))

	# ---- 判定 ----
	_check("节点类是普通强盗 MWTeamRobber（不是 MWTeamRobberBoss）",
		_class_name.ends_with("MWTeamRobber.gd"), _class_name)
	_check("队伍代码不在原版首领配置里",
		not NpcTeamConfig.VILLAIN_BOSS_CONFIG.has(_npc_team_code), _npc_team_code)
	_check("队伍代码是本条悬赏自己的",
		_npc_team_code.begins_with(EconomyBountyConstants.SPAWN_CODE_PREFIX), _npc_team_code)
	_check("不带英雄", _count_hero(_node) == 0, "英雄数 " + str(_count_hero(_node)))
	var _boss_leader: String = str(
		NpcTeamConfig.get_villain_boss_config(_template_code).get("leader_uid", "")
	)
	_check("头领不是原版首领英雄", _leader_uid != _boss_leader, "头领 " + _leader_uid + " / 首领 " + _boss_leader)
	_check("队名是原版那伙强盗的名字",
		_team_name == NpcTeamConfig.get_npc_team_name_by_code(_template_code),
		"'" + _team_name + "'")
	_check("人数和布告栏上写的一致", _count == _want_count, str(_count) + " / " + str(_want_count))
	_check("会面对话里有「进攻」", _options.has("进攻"), str(_options))

	# ---- 不占原版首领的刷新位 ----
	var _entry: Dictionary = GlobalNpcTeamData.spawn_trigger_power_value_data.get(_template_code, {})
	_check("没把原版首领的「已在场」标记置真",
		not bool(_entry.get("is_team_exist", false)),
		"is_team_exist=" + str(_entry.get("is_team_exist", false)))

	# ---- 回归：接单后过一天，悬赏不能被当成「目标队伍已不在场」作废 ----
	var _voided: int = EconomyBountyUtils.on_day_pass()
	_check("接单后过一天：悬赏没被作废",
		_voided == 0 and str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_ACCEPTED,
		"作废 " + str(_voided) + " 条，状态 " + str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")))

	# ---- 回归：打赢后能结账 ----
	var _reward: int = int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0))
	var _money_before: int = WSData.get_player_money()
	_fight_and_win(_node)
	var _gone: bool = await _wait_team_gone(_spawn_code)
	_check("打赢后目标队伍被清掉", _gone)
	_check("打赢后结账：钱多了正好是赏金",
		WSData.get_player_money() == _money_before + _reward
		and str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_COMPLETED,
		"前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()) + " 赏金 " + str(_reward))
	_check("结账后自己那条账本条目删掉了",
		not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_spawn_code))
