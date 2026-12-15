# 经营支柱 M3 第三轮实测探针：悬赏（重做后）
#
# 只读跑真实逻辑，不改生产代码。驱动真实的 WSData / 配置表 / 大地图 MWorldScene /
# 原版会面对话 / 原版发起战斗入口。
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconBountyProbe.tscn
#
# 三个问题逐条判定（第三轮要修的三件事）：
#   [P1] 9 个据点各接一条悬赏：目标队伍有没有「进攻」、离据点多远、生成后动不动
#   [P2] 会面对话原文（模板层 + 真实会面界面按钮）
#   [P3] 30 天摆榜：没有海寇刷怪区的据点，海寇悬赏条数必须是 0
#   [P4] 首领悬赏队到底能不能被进攻（原版 MWTeamLord 的基座问题）
#   [P5] 附带：普通强盗悬赏不占原版首领的刷新位
extends Node


const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5

# 8 座城 + 1 个村庄 = 9 个据点
const CITY_CODE_LIST: Array = [
    "MWCity0001", "MWCity0002", "MWCity0003", "MWCity0004",
    "MWCity0005", "MWCity0006", "MWCity0007", "MWCity0008",
]

# 判据（第三轮用户要求）
const DISTANCE_MIN: float = 180.0
const DISTANCE_MAX: float = 750.0
const MOVE_MIN: float = 1.0

var _mworld: Node = null
var _location_list: Array = []

# 每条样本的判定结果：{location_code, has_attack, distance, moving, kind}
var _sample_list: Array = []


func _ready() -> void:
	print("=== ECON_BOUNTY_PROBE START ===")
	await _setup_world()
	if _mworld == null:
		print("[FATAL] 大世界没起来，后面全部跳过")
		print("=== ECON_BOUNTY_PROBE END ===")
		get_tree().quit(1)
		return

	_location_list = _collect_location_list()
	print("\n---- [P0] 环境 ----")
	print("  玩家战力 = ", EconomyBountyUtils.get_player_power())
	print("  玩家队伍速度 = ", _player_speed(), " 像素/秒")
	print("  参与实测的据点（", _location_list.size(), " 个）= ", _location_list)

	# 热身：世界刚起来时先让 AI 跑一支队伍（真实游戏里野外一直在刷，不会有「世界第一支队伍」这种情况）
	await _warm_up_team()
	await _probe_accept_nine()
	_probe_board_pirates()
	await _probe_boss_bounty()
	await _probe_spawn_entry()

	_print_summary()
	print("=== ECON_BOUNTY_PROBE END ===")
	get_tree().quit(0)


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

	# 停掉世界时钟，改由探针手动推进。
	# 注意：MWorldScene.stop() 会把整棵树 paused=true，队伍状态机（_physics_process）就不走了，
	# 所以这里只停时钟、把树恢复成不暂停（真实游戏里世界是跑着的）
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


func _collect_location_list() -> Array:
	var _result: Array = []
	for _code: String in CITY_CODE_LIST:
		if GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
			_result.append(_code)
	# 再补一个村庄，凑到 9 个据点（村庄布告栏只出村民委托）
	for _code: String in WSLocationData.city_data.keys():
		if EconomyBountyUtils.is_village_location(_code) and GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
			_result.append(_code)
			break
	return _result


func _player_speed() -> int:
	var _node = WSData.get_player_team_node()
	if _node != null and is_instance_valid(_node) and _node.team_info != null:
		return int(_node.team_info.get_speed())
	return 0


# ------------------------------------------------------------------ 工具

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


func _count_teams_by_code(_team_code: String) -> int:
	var _count: int = 0
	for _child in _mworld.team_root_node.get_children():
		if _child is MWTeam and is_instance_valid(_child) and _child.get_npc_team_code() == _team_code:
			_count += 1
	return _count


func _is_attack_name(_name: String) -> bool:
	return _name.contains("进攻") or _name.contains("迎战") or _name.contains("应战")


# 「帮助[某村村民]」也是能打的一条路：村民委托的目标落在村外，容易先和村民队打起来，
# 会面就是原版的帮助/离开模板，选「帮助」进战斗打赢，结算点照样按敌方队伍代码发赏金
func _is_help_name(_name: String) -> bool:
	return _name.contains("帮助")


# 模板层的可见选项
func _visible_option_names(_node: MWTeam) -> Dictionary:
	var _result: Dictionary = {"template_empty": true, "names": []}
	if _node == null or not is_instance_valid(_node):
		return _result
	var _a_info: Dictionary = _mworld.player_team_node.get_dialogue_info()
	var _b_info: Dictionary = _node.get_dialogue_info()
	var _template: Dictionary = _node.get_dialogue_template(_a_info, _b_info)
	_result["template_empty"] = _template.is_empty()
	if _template.is_empty():
		return _result
	var _option_step: Dictionary = _find_option_step(_template)
	if _option_step.is_empty():
		return _result
	var _turn = _option_step.get("turn", DialogueConstants.SPEAKER_ENUM.A)
	var _names: Array = []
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
	_result["names"] = _names
	return _result


# 走真实会面入口 _player_meet，把界面上的选项按钮文字读回来
func _real_meet_option_names(_node: MWTeam) -> Array:
	var _names: Array = []
	if _node == null or not is_instance_valid(_node):
		return _names
	_mworld._player_meet(_node)
	await get_tree().process_frame
	var _option_interface = _mworld.dialogue_interface_node.dialogue_option_interface_node
	for _step in range(12):
		var _count: int = 0
		if _option_interface != null:
			for _child in _option_interface.v_box_container_node.get_children():
				if _child is DialogueOptionButton:
					_count += 1
		if _count > 0:
			break
		_mworld.dialogue_interface_node._confirm()
		await get_tree().process_frame
		await get_tree().process_frame
	if _option_interface != null:
		for _child in _option_interface.v_box_container_node.get_children():
			if _child is DialogueOptionButton:
				if _child.name_node != null:
					_names.append(str(_child.name_node.text))
				else:
					_names.append("<无文本>")
	_mworld.dialogue_interface_node.immediately_hide()
	_mworld._mod_dialogue_active = false
	_mworld.player_meet_node = null
	get_tree().paused = false
	_mworld.mw_clock_and_day_light_controller_node.stop()
	await get_tree().process_frame
	return _names


# 把场上的目标队伍删掉（每条样本验完就清场，免得占住「最多同时接 2 条」和布告栏的名额）
func _drop_team(_team_code: String) -> void:
	var _node: MWTeam = EconomyBountyUtils.find_team_node(_team_code)
	if _node != null and is_instance_valid(_node):
		_node.delete(false)
	for _frame in range(30):
		if EconomyBountyUtils.find_team_node(_team_code) == null:
			return
		await get_tree().process_frame


# 把一条悬赏标成作废并清场（探针要连着接 9 条，同时只能接 2 条）
func _retire_bounty(_bounty: Dictionary) -> void:
	var _track_id: String = str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, ""))
	if _track_id != "":
		EconomyTrackUtils.set_status(_track_id, EconomyTrackConstants.STATUS_DONE)
	_bounty[EconomyBountyConstants.FIELD_STATUS] = EconomyBountyConstants.STATUS_EXPIRED
	await _drop_team(str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")))


# 摆榜：一直摆到有卡为止（村庄 60% 概率，没摆出来就往后推一个周期）
func _board_with_slots(_location_code: String) -> Dictionary:
	var _board: Dictionary = {}
	for _try in range(40):
		_board = EconomyBountyUtils.generate_board(_location_code)
		if not _board.get("slots", []).is_empty():
			return _board
		WSData.system_counter += float(EconomyConfig.BOUNTY_CYCLE_DAYS)
	return _board


# 热身：造一支队伍、等它动起来、再删掉（只为让 AI / 状态机先跑过一轮）
func _warm_up_team() -> void:
	var _bounty: Dictionary = {
		EconomyBountyConstants.FIELD_ID: "probe_warm_up",
		EconomyBountyConstants.FIELD_TEAM_CODE: NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER,
		EconomyBountyConstants.FIELD_KIND: EconomyBountyConstants.KIND_CITY,
		EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE: "MWCity0001",
		EconomyBountyConstants.FIELD_SOLDIER_COUNT: 10,
	}
	EconomyBountyUtils.ensure_team_on_map(_bounty)
	for _frame in range(120):
		await get_tree().process_frame
	await _drop_team(NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER)


# ------------------------------------------------------------------ [P1][P2] 9 个据点各接一条

func _probe_accept_nine() -> void:
	print("\n---- [P1] 9 个据点各接一条悬赏 ----")
	var _index: int = 0
	for _location_code: String in _location_list:
		_index += 1
		var _location_name: String = LocationUtils.get_location_name_by_location_code(_location_code)
		var _location_point: Vector2 = GlobalLocationData.get_location_point(_location_code)
		var _is_village: bool = EconomyBountyUtils.is_village_location(_location_code)
		print("\n  [", _index, "/", _location_list.size(), "] ", _location_code, " ", _location_name,
			("（村庄）" if _is_village else "（城）"), "  坐标 ", _location_point)

		var _board: Dictionary = _board_with_slots(_location_code)
		var _slots: Array = _board.get("slots", [])
		if _slots.is_empty():
			print("    !! 这个据点摆不出悬赏，跳过")
			continue
		var _slot: Dictionary = _slots[0]
		print("    板上：", str(_slot.get(EconomyBountyConstants.FIELD_KIND, "")), " / ",
			str(_slot.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")),
			"（", EconomyBountyUtils.get_team_name(str(_slot.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))), "）",
			" 人数 ", int(_slot.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, 0)),
			" 赏金 ", int(_slot.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0)),
			" 声望 ", int(_slot.get(EconomyBountyConstants.FIELD_REWARD_REPUTATION, 0)),
			" 关系 ", int(_slot.get(EconomyBountyConstants.FIELD_REWARD_RELATION, 0)))
		print("    接之前卡片上的位置行 = ", EconomyBountyUtils.get_position_text(_slot))

		var _result: Dictionary = EconomyBountyUtils.accept_bounty(_location_code, str(_slot.get(EconomyBountyConstants.FIELD_ID, "")))
		if not bool(_result.get("ok", false)):
			print("    !! accept_bounty 失败 reason='", str(_result.get("reason", "")), "'")
			continue
		var _bounty: Dictionary = _result.get("bounty", {})
		var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
		var _node: MWTeam = EconomyBountyUtils.find_team_node(_team_code)
		if _node == null or not is_instance_valid(_node):
			print("    !! 目标队伍没出现在地图上")
			await _retire_bounty(_bounty)
			continue

		var _distance: float = _node.global_position.distance_to(_location_point)
		print("    节点类 = ", _node_class_name(_node))
		print("    role = ", int(_node.get_team_role()), "  small_type = ", _node.get_team_small_type(),
			"  team_name = '", str(_node.json.get("team_name", "")), "'")
		print("    人数 = ", int(_node.team_info.count), "（板上写 ", int(_bounty.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, 0)), "）  英雄数 = ", _count_hero(_node))
		print("    离据点 = ", _distance, " 像素")
		print("    位置行 = ", EconomyBountyUtils.get_position_text(_bounty))

		# 上一条样本的会面/交战可能把世界暂停了：不先恢复，位移恒为 0（不是队伍卡墙）
		if get_tree().paused:
			get_tree().paused = false
			print("    [诊断] 进场时 tree.paused=true，已恢复再测位移")
			await get_tree().process_frame
		# 生成后推进几秒，确认它在动（不卡墙）
		var _start: Vector2 = _node.global_position
		var _status_start: int = int(_node.get_status())
		print("    [诊断] tree.paused=", get_tree().paused, " 队伍 process_mode=", _node.process_mode,
			" 状态机在跑=", _node.status_machine_node.is_physics_processing(),
			" uid=", _node.get_uid(), " 同代码队伍数=", _count_teams_by_code(_team_code))
		for _frame in range(240):
			await get_tree().process_frame
		var _status_end: int = int(_node.get_status()) if is_instance_valid(_node) else -1
		var _move: float = _start.distance_to(_node.global_position) if is_instance_valid(_node) else 0.0
		print("    状态 ", _status_start, " → ", _status_end, "  behavior_data = ", _node.json.get("behavior_data", {}) if is_instance_valid(_node) else {})
		print("    推进 4 秒位移 = ", _move, " 像素 → ", ("在动" if _move > MOVE_MIN else "卡住了"))

		# 会面对话
		var _visible: Dictionary = _visible_option_names(_node)
		var _template_names: Array = _visible.get("names", [])
		var _ui_names: Array = await _real_meet_option_names(_node)
		var _has_attack: bool = false
		for _name: String in _template_names:
			if _is_attack_name(str(_name)):
				_has_attack = true
		var _ui_has_attack: bool = false
		for _name: String in _ui_names:
			if _is_attack_name(str(_name)):
				_ui_has_attack = true
		var _has_help: bool = false
		for _name: String in _template_names:
			if _is_help_name(str(_name)):
				_has_help = true
		var _ui_has_help: bool = false
		for _name: String in _ui_names:
			if _is_help_name(str(_name)):
				_ui_has_help = true
		# 有进攻或有帮助，都算「打得起来」
		# 有进攻或有帮助，都算「打得起来」。帮助只认真实会面界面：目标已经和村民队打起来时，
		# 模板层只给「离开」，而玩家实际能点的是「帮助[某村村民]」
		var _can_fight: bool = (_has_attack and _ui_has_attack) or _ui_has_help
		print("    对话模板为空 = ", _visible.get("template_empty", true))
		print("    模板层可见选项 = ", _template_names, "  有「进攻」= ", _has_attack, "  有「帮助」= ", _has_help)
		print("    真实会面界面按钮 = ", _ui_names, "  有「进攻」= ", _ui_has_attack, "  有「帮助」= ", _ui_has_help)

		var _distance_ok: bool = _distance >= DISTANCE_MIN and _distance <= DISTANCE_MAX
		var _moving_ok: bool = _move > MOVE_MIN
		print("    >>> 判定：有「进攻」或有「帮助」=", _can_fight,
			"（进攻 模板 ", _has_attack, " / 界面 ", _ui_has_attack, "；帮助 模板 ", _has_help, " / 界面 ", _ui_has_help, "）",
			"  距离 ", _distance, " 在 ", DISTANCE_MIN, "~", DISTANCE_MAX, " 内=", _distance_ok,
			"  在动=", _moving_ok)

		_sample_list.append({
			"location_code": _location_code,
			"kind": str(_bounty.get(EconomyBountyConstants.FIELD_KIND, "")),
			"team_code": _team_code,
			"has_attack": _can_fight,
			"has_help": _has_help and _ui_has_help,
			"distance": _distance,
			"distance_ok": _distance_ok,
			"moving": _moving_ok,
			"template_names": _template_names,
			"ui_names": _ui_names,
		})
		await _retire_bounty(_bounty)


# ------------------------------------------------------------------ [P3] 30 天摆榜：本地强盗

func _probe_board_pirates() -> void:
	print("\n---- [P3] 30 天摆榜：没有海寇刷怪区的据点不出海寇 ----")
	var _pirate_code: String = NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER
	var _area_root: Node = _mworld.wild_soldier_generate_area_root_node
	var _bad: int = 0
	for _location_code: String in _location_list:
		var _point: Vector2 = GlobalLocationData.get_location_point(_location_code)
		var _location_name: String = LocationUtils.get_location_name_by_location_code(_location_code)
		var _local: Array = EconomyBountyUtils.get_local_team_code_list(_location_code)
		# 这个据点离最近的海寇刷怪区多远
		var _nearest_pirate: float = 1e18
		var _nearest_pirate_name: String = ""
		for _area in _area_root.get_children():
			var _small_type = _area.get("wild_team_type")
			if _small_type == null or str(_small_type) != MWTeamConstants.TEAM_SMALL_TYPE_ENUM.PIRATE:
				continue
			var _distance: float = EconomyBountyUtils.get_distance_to_area(_point, _area)
			if _distance < _nearest_pirate:
				_nearest_pirate = _distance
				_nearest_pirate_name = str(_area.name)

		var _counter: Dictionary = {}
		var _total: int = 0
		var _start_day: int = int(WSData.get_system_counter())
		for _day in range(30):
			WSData.system_counter = float(_start_day + _day)
			var _board: Dictionary = EconomyBountyUtils.generate_board(_location_code)
			for _slot: Dictionary in _board.get("slots", []):
				var _code: String = str(_slot.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
				_counter[_code] = int(_counter.get(_code, 0)) + 1
				_total += 1
		WSData.system_counter = float(_start_day)

		var _pirate_count: int = int(_counter.get(_pirate_code, 0))
		var _local_has_pirate: bool = _local.has(_pirate_code)
		var _ok: bool = _local_has_pirate or _pirate_count == 0
		if not _ok:
			_bad += 1
		print("\n  ", _location_code, " ", _location_name, "（", ("村庄" if EconomyBountyUtils.is_village_location(_location_code) else "城"), "）")
		print("    本地会出的强盗 = ", _local)
		print("    离最近的海寇刷怪区（", _nearest_pirate_name, "）= ", _nearest_pirate, " 像素")
		print("    连摇 30 次累计 ", _total, " 条（不是真实 30 天，真实是 3 轮、最多 6 张），分布 = ", _counter)
		print("    其中海寇 = ", _pirate_count, " 条（本地出海寇=", _local_has_pirate, "）")
		print("    >>> 判定：没有海寇的地方海寇数为 0 = ", _ok)
	print("\n  >>> [P3] 判定：", _location_list.size(), " 个据点里海寇判定不合格的 = ", _bad, " 个")


# ------------------------------------------------------------------ [P4] 首领悬赏队能不能被进攻

func _probe_boss_bounty() -> void:
	print("\n---- [P4] 首领悬赏：能不能被进攻 ----")
	print("  EconomyConfig.BOSS_BOUNTY_ENABLED = ", EconomyConfig.BOSS_BOUNTY_ENABLED)

	var _team_code: String = NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER
	# 用原版带首领的生成方式造一支，落在据点周围（和首领悬赏的生成方式一致）
	var _location_code: String = "MWCity0001"
	var _position: Vector2 = EconomyBountyUtils.get_near_location_position(_mworld, _location_code)
	print("  落点 = ", _position, "  离据点 = ", _position.distance_to(GlobalLocationData.get_location_point(_location_code)), " 像素")
	var _team_json: Dictionary = TeamUtils.generate_villain_boss_team_json(_team_code, _position)
	if _team_json.is_empty():
		print("  !! generate_villain_boss_team_json 返回空")
		return
	_mworld.create_team(_team_json)
	await get_tree().process_frame

	var _node: MWTeam = EconomyBountyUtils.find_team_node(_team_code)
	if _node == null or not is_instance_valid(_node):
		print("  !! 首领队没生成出来")
		return
	print("  节点类 = ", _node_class_name(_node))
	print("  role = ", int(_node.get_team_role()), "  team_name = '", str(_node.json.get("team_name", "")), "'  人数 = ", int(_node.team_info.count), "  英雄数 = ", _count_hero(_node))

	var _visible: Dictionary = _visible_option_names(_node)
	var _template_names: Array = _visible.get("names", [])
	var _ui_names: Array = await _real_meet_option_names(_node)
	print("  对话模板为空 = ", _visible.get("template_empty", true))
	print("  模板层可见选项 = ", _template_names)
	print("  真实会面界面按钮 = ", _ui_names)
	var _has_attack: bool = false
	for _name: String in _ui_names:
		if _is_attack_name(str(_name)):
			_has_attack = true
	print("  >>> 判定：首领悬赏队能被进攻 = ", _has_attack)
	if not _has_attack:
		print("  >>> 结论：首领队（MWTeamLord）在这份工程里会面对话是空的")
		print("      （gd/game/soldier/MWTeamLord.gd:520 把 BaseDialogue 赋给 LordDialogueBase 类型的变量，那行在禁改目录里）")
		print("      所以首领悬赏默认关掉（EconomyConfig.BOSS_BOUNTY_ENABLED = false），等用户决定")
	await _drop_team(_team_code)


# ------------------------------------------------------------------ [P5] 普通悬赏不占首领刷新位

func _probe_spawn_entry() -> void:
	print("\n---- [P5] 普通强盗悬赏不占原版首领的刷新位 ----")
	await _drop_team(NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER)
	var _team_code: String = NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER
	var _before: bool = bool(GlobalNpcTeamData.spawn_trigger_power_value_data.get(_team_code, {}).get("is_team_exist", false))
	var _board: Dictionary = _board_with_slots("MWCity0001")
	if _board.get("slots", []).is_empty():
		print("  !! 摆不出悬赏，跳过")
		return
	var _slot: Dictionary = _board["slots"][0]
	# 找一个本地就有的强盗，确保是普通强盗悬赏
	var _result: Dictionary = EconomyBountyUtils.accept_bounty("MWCity0001", str(_slot.get(EconomyBountyConstants.FIELD_ID, "")))
	print("  accept_bounty -> ok=", _result.get("ok", false), " reason='", _result.get("reason", ""), "'")
	if not bool(_result.get("ok", false)):
		return
	var _bounty: Dictionary = _result.get("bounty", {})
	var _code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
	var _after: bool = bool(GlobalNpcTeamData.spawn_trigger_power_value_data.get(_code, {}).get("is_team_exist", false))
	print("  接的这条 = ", str(_bounty.get(EconomyBountyConstants.FIELD_KIND, "")), " / ", _code)
	print("  is_team_exist：接之前 = ", _before, "  接之后 = ", _after)
	print("  >>> 判定：普通强盗悬赏没有把 is_team_exist 置真 = ", not _after)
	await _retire_bounty(_bounty)


# ------------------------------------------------------------------ 汇总

func _print_summary() -> void:
	print("\n---- 汇总 ----")
	var _attack_bad: int = 0
	var _distance_bad: int = 0
	var _move_bad: int = 0
	for _sample: Dictionary in _sample_list:
		if not bool(_sample.get("has_attack", false)):
			_attack_bad += 1
		if not bool(_sample.get("distance_ok", false)):
			_distance_bad += 1
		if not bool(_sample.get("moving", false)):
			_move_bad += 1
		print("  ", str(_sample.get("location_code", "")), " ", str(_sample.get("kind", "")), " ",
			str(_sample.get("team_code", "")),
			"  进攻或有帮助=", bool(_sample.get("has_attack", false)),
			"  帮助=", bool(_sample.get("has_help", false)),
			"  距离=", float(_sample.get("distance", 0.0)),
			"  在动=", bool(_sample.get("moving", false)))
	print("  样本数 = ", _sample_list.size())
	print("  既没进攻也没帮助的 = ", _attack_bad, "（问题 1 ", ("不出现" if _attack_bad == 0 else "仍然出现"), "）")
	print("  距离不在 180~750 的 = ", _distance_bad, "（问题 2 ", ("不出现" if _distance_bad == 0 else "仍然出现"), "）")
	print("  卡住不动的 = ", _move_bad)
