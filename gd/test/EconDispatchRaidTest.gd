# 经营支柱 M7 第 4 步: 清剿（弱匪队伍）自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconDispatchRaidTest.tscn
#
# 用真实的大地图（MWorldScene，城 / 村坐标和导航网格要它才有）、真实的分队节点
# （MWTeamVillager，由 MWorldScene.create_team 建）、真实的 EconomyDispatchUtils 派出链路
# （它用 load(RAID_UTILS_PATH) + get_script_method_list() + callv() 调本模块）。
# 覆盖（任务书第 4 步的断言 + 胜场口径修正）：
#   1. 匪队建出来 6 人、离村 300~700 像素、分队巡逻中心 = 匪队落点
#   2. 打掉匪队那一场付 150；当天 / 之后打赢的别的仗一律不算
#   3. 匪队被灭后在同一个差事里再刷下一伙（最多 3 伙），胜场基线重置
#   4. 付满 3 场（3 伙依次被灭）结束，实付 450
#   5. 20 天没打赢 → 匪队撤掉、0 德里
#   6. 刷不出来（取不到点 / 没有野外区域 / 刷满 3 伙）→ 到此为止，不补钱
#   7. 匪队随存档往返
# 不打真仗：胜场直接写分队 json 的 looting_level / battle_win_count（和 EconomyDispatchTest 一样），
# 这样每天结算的判定是确定的；真打能不能赢由探针 EconDispatchRaidProbe 实测。
extends Node


const SOLDIER_UID: String = "regular_soldier_0039"
const SQUAD_SOLDIER_COUNT: int = 10
# 分队长：用玩家自己的英雄，保证 GlobalSoldierInfo 里一定有这个人（分队要建头像）
const SQUAD_HERO_UID: String = CreateCharacterConstants.PLAYER_HERO_CODE
const PLAYER_SOLDIER_COUNT: int = 5

# 定稿 §2.4：村周围 300~700 像素刷弱匪
const VILLAGE_DISTANCE_MIN: float = 300.0
const VILLAGE_DISTANCE_MAX: float = 700.0

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _village_code: String = ""
var _village_point: Vector2 = Vector2.ZERO
var _squad_uid: String = ""
var _squad_node = null
var _gang_uid: String = ""


func _ready() -> void:
	await _setup_world()
	if _mworld == null:
		print("ECON_DISPATCH_RAID_TEST pass=", _pass, " fail=", _fail + 1)
		get_tree().quit(1)
		return

	_test_module_reachable()
	_test_spawn_gang()
	_test_pay_one_win()
	_test_other_battles_not_counted()
	_test_pay_three_wins()
	_test_spawn_next_fail_ends()
	_test_no_win_in_20_days()
	_test_save_roundtrip()

	print("ECON_DISPATCH_RAID_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 环境

func _setup_world() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()

	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "测试"
	WSData.init_player(_character)

	var _scene_res = load("res://tscn/game/MWorldScene.tscn")
	if _scene_res == null:
		_check("大地图场景能加载", false)
		return
	_check("大地图场景能加载", true)

	_mworld = _scene_res.instantiate()
	GlobalNode.mworld_scene = _mworld
	add_child(_mworld)
	_mworld.init({})
	await get_tree().process_frame
	await get_tree().process_frame

	# 停掉世界时钟，改由测试手动推进（不要 stop() 整棵树，队伍状态机要走）
	_mworld.mw_clock_and_day_light_controller_node.stop()
	get_tree().paused = false

	for _index in range(PLAYER_SOLDIER_COUNT):
		WSData.player_data.team.append(_make_soldier())
	WSData.refresh_wages()
	_mworld.player_team_node.refresh_team_info(true)

	# 第一个有坐标的村：清剿选项按「离分队最近的 3 个村」给，分队就摆在它旁边
	for _code in LocationUtils.get_location_code_list_by_type(
			LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
	):
		if GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
			_village_code = str(_code)
			break
	if _village_code != "":
		_village_point = GlobalLocationData.get_location_point(_village_code)
	_check("找到村", _village_code != "", "村代码为空")


func _make_soldier() -> Dictionary:
	return {
		"uid": SOLDIER_UID,
		"htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
		"living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
	}


# 每测一件事之前把差事、钱、分队恢复到干净状态
func _reset(_money: int = 100000) -> void:
	if _gang_uid != "":
		EconomyDispatchRaidUtils.remove_gang(_gang_uid)
		_gang_uid = ""
	WSData.player_data.money = _money
	WSData.economy_data = {}
	WSData.system_counter = 1.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	_create_squad(_village_point + Vector2(120.0, 0.0))


func _create_squad(_position: Vector2) -> void:
	_free_squad()

	var _hero_json: Dictionary = {
		"uid": SQUAD_HERO_UID,
		"htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
	}
	for _member in WSData.player_data.team:
		if _member is Dictionary and str(_member.get("uid", "")) == SQUAD_HERO_UID:
			_hero_json = _member.duplicate(true)
			break

	var _team_list: Array = [_hero_json]
	for _index in range(SQUAD_SOLDIER_COUNT):
		_team_list.append(_make_soldier())

	var _json: Dictionary = {
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"position": _position,
		"behavior_data": {
			"patrol_origin_position": _position,
			"patrol_radius": 150.0,
			"move_distance_interval": [30, 80],
		},
		"money": 100,
		"goods": [],
		"team": _team_list,
		"origin_location_code": "",
		"belong_country": "",
		"ignore_food_consume": true,
		"current_food_morale": 20,
		"food_stock_value": 100,
		"leader_uid": SQUAD_HERO_UID,
		"team_name": "测试分队",
		"appointed_leader_uid": SQUAD_HERO_UID,
		"looting_level": 1,
		"battle_win_count": 0,
	}
	_mworld.create_team(_json)
	_squad_uid = str(_json.get("uid", ""))
	_squad_node = WSData.get_team_node(_squad_uid)


func _free_squad() -> void:
	if _squad_node != null and is_instance_valid(_squad_node):
		_squad_node.queue_free()
	_squad_node = null
	_squad_uid = ""


# 派出一趟清剿，返回差事记录（失败返回空字典）
func _start_clear() -> Dictionary:
	var _options: Array = EconomyDispatchUtils.get_clear_options(SQUAD_HERO_UID)
	if _options.is_empty():
		return {}
	var _location_code: String = str(_options[0].get("location_code", ""))
	var _result: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR, _location_code
	)
	if not bool(_result.get("ok", false)):
		return {}
	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	_gang_uid = str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, ""))
	return _dispatch


# 直接把分队的累计胜场写成 _wins（等级 1、计数 _wins）
func _set_wins(_wins: int) -> void:
	if _squad_node == null or not is_instance_valid(_squad_node):
		return
	_squad_node.json["looting_level"] = 1
	_squad_node.json["battle_win_count"] = _wins


# 模拟「这伙匪队被打掉了」：撤掉节点，累计胜场 +1（真打由探针 EconDispatchRaidProbe 实测）
func _kill_gang() -> void:
	if _gang_uid != "":
		EconomyDispatchRaidUtils.remove_gang(_gang_uid)
	var _wins: int = 0
	if _squad_node != null and is_instance_valid(_squad_node):
		_wins = int(_squad_node.json.get("battle_win_count", 0))
	_set_wins(_wins + 1)

func _pass_day(_day: int) -> void:
	WSData.system_counter = float(_day)
	EconomyDispatchUtils.on_day_pass()


func _count_message(_keyword: String) -> int:
	var _count: int = 0
	for _info in GlobalMessageInterface.message_list:
		if _info is Dictionary and str(_info.get("content", "")).contains(_keyword):
			_count += 1
	return _count


func _class_path(_node: Node) -> String:
	if _node == null or not is_instance_valid(_node):
		return ""
	var _script = _node.get_script()
	return str(_script.resource_path) if _script != null else ""


# ------------------------------------------------------------------ 1. 调用链通不通

func _test_module_reachable() -> void:
	print("\n---- 1. EconomyDispatchUtils 能不能调到清剿模块 ----")
	_check("模块 load 得到", EconomyDispatchUtils.get_raid_script() != null)
	var _script: Script = EconomyDispatchUtils.get_raid_script()
	for _name: String in ["is_available", "spawn_gang", "find_gang", "remove_gang"]:
		_check("静态函数查得到: " + _name, EconomyDispatchUtils.has_static_method(_script, _name))
	_check("is_available() 为真", EconomyDispatchRaidUtils.is_available())
	_check("is_raid_open() 为真（走的是 load + callv 那条路）", EconomyDispatchUtils.is_raid_open())
	_check("没有进行中的差事时不拦", EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR) == "")


# ------------------------------------------------------------------ 2. 建匪队

func _test_spawn_gang() -> void:
	print("\n---- 2. 匪队建出来 ----")
	_reset()
	var _dispatch: Dictionary = _start_clear()
	_check("清剿派出去了", not _dispatch.is_empty())
	if _dispatch.is_empty():
		return

	_check("差事种类是清剿",
		str(_dispatch.get(EconomyDispatchConstants.FIELD_KIND, "")) == EconomyDispatchConstants.KIND_CLEAR)
	_check("记录里带了匪队 uid", _gang_uid != "", "gang_team_uid 为空")

	var _gang_node: MWTeam = EconomyDispatchRaidUtils.find_gang(_gang_uid)
	_check("匪队节点找得到", _gang_node != null)
	if _gang_node == null:
		return

	_check("匪队节点类是 MWTeamRobber", _class_path(_gang_node).contains("MWTeamRobber"),
		_class_path(_gang_node))
	_check("匪队 6 人", _gang_node.team_info.count == EconomyDispatchConstants.GANG_COUNT,
		"实际 " + str(_gang_node.team_info.count))
	_check("匪队队名是盗贼团", str(_gang_node.json.get("team_name", "")) == "盗贼团",
		str(_gang_node.json.get("team_name", "")))
	_check("匪队没有首领英雄（普通强盗队）",
		not bool(_gang_node.json.get("leader_uid", "") in [SQUAD_HERO_UID]))

	var _distance: float = _gang_node.global_position.distance_to(_village_point)
	_check("匪队离村 300~700 像素", _distance >= VILLAGE_DISTANCE_MIN and _distance <= VILLAGE_DISTANCE_MAX,
		"实际 " + str(_distance))
	_check("匪队记了有效的刷怪区（删队不会崩）",
		str(_gang_node.json.get("generate_origin", "")) != ""
		and WSData.get_wild_generate_area_node(str(_gang_node.json.get("generate_origin", ""))) != null,
		str(_gang_node.json.get("generate_origin", "")))

	var _behavior: Dictionary = _squad_node.json.get("behavior_data", {})
	var _origin: Vector2 = _behavior.get("patrol_origin_position", Vector2.ZERO)
	_check("分队巡逻中心 = 匪队落点", _origin.distance_to(_gang_node.global_position) < 1.0,
		str(_origin) + " vs " + str(_gang_node.global_position))
	_check("分队巡逻半径 = 150",
		absf(float(_behavior.get("patrol_radius", 0.0)) - EconomyDispatchConstants.RAID_PATROL_RADIUS) < 0.01,
		str(_behavior.get("patrol_radius", 0)))
	_check("分队不惹领主", bool(_behavior.get("no_attack_lords", false)))

	# 胜场口径：出发时记下基线、已经刷了 1 伙
	_check("出发时累计胜场 = 0（基线）",
		int(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_AT_START, -1)) == 0,
		str(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_AT_START, -1)))
	_check("出发时已刷 1 伙",
		int(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, -1)) == 1,
		str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, -1)))
	_check("追踪行是清剿", EconomyDispatchUtils.get_track_row_text().begins_with("清剿"),
		EconomyDispatchUtils.get_track_row_text())
	_check("发了出发消息", _count_message("的分队出发清剿了") == 1)

	# 参数不对时不建队
	var _bad: Dictionary = EconomyDispatchRaidUtils.spawn_gang("9", "")
	_check("地点为空时拒绝建队", not bool(_bad.get("ok", false)) and str(_bad.get("reason", "")) == "no_location",
		str(_bad))
	var _bad2: Dictionary = EconomyDispatchRaidUtils.spawn_gang("9", "MWNotExist")
	_check("地点不存在时拒绝建队", not bool(_bad2.get("ok", false)), str(_bad2))

	# 撤队接口对空 uid / 不存在的 uid 不崩
	EconomyDispatchRaidUtils.remove_gang("")
	EconomyDispatchRaidUtils.remove_gang("no_such_team_uid")
	_check("撤队对空 / 不存在的 uid 不崩", true)


# ------------------------------------------------------------------ 3. 打掉匪队那一场付 150

func _test_pay_one_win() -> void:
	print("\n---- 3. 打掉匪队那一场付 150 ----")
	_reset()
	var _dispatch: Dictionary = _start_clear()
	_check("清剿派出去了", not _dispatch.is_empty())
	if _dispatch.is_empty():
		return
	var _first_gang_uid: String = _gang_uid
	var _money_before: int = WSData.get_player_money()

	# 匪队还在：当天胜场涨了也不付（那是顺路打掉的别的强盗）
	_set_wins(1)
	_pass_day(2)
	_dispatch = EconomyDispatchUtils.get_active_dispatch()
	_check("匪队还在时不付钱", int(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 0,
		"实际 " + str(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)))
	_check("匪队还在时钱包不动", WSData.get_player_money() == _money_before,
		str(WSData.get_player_money() - _money_before))

	# 匪队被打掉了：只算它自己那一场，付 150
	_kill_gang()
	_pass_day(3)
	_dispatch = EconomyDispatchUtils.get_active_dispatch()
	_check("打掉匪队付了 150", int(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 150,
		"实际 " + str(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)))
	_check("已付场数 = 1", int(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_PAID, 0)) == 1)
	_check("钱包 +150", WSData.get_player_money() == _money_before + 150,
		str(_money_before) + " → " + str(WSData.get_player_money()))
	_check("发了「清剿打赢一场」消息", _count_message("清剿打赢一场") == 1)
	_check("差事还在进行", not EconomyDispatchUtils.get_active_dispatch().is_empty())

	# 同一个差事里刷出了下一伙，胜场基线重置到「现在」
	var _next_gang_uid: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, ""))
	_check("刷出了下一伙匪队", _next_gang_uid != "" and _next_gang_uid != _first_gang_uid,
		_first_gang_uid + " → " + _next_gang_uid)
	_check("已刷伙数 = 2", int(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, 0)) == 2,
		str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, 0)))
	var _next_gang: MWTeam = EconomyDispatchRaidUtils.find_gang(_next_gang_uid)
	_check("新匪队也是 6 人", _next_gang != null and _next_gang.team_info.count == 6,
		str(_next_gang.team_info.count if _next_gang != null else -1))
	_check("胜场基线重置到 2（已经攒了 2 场，只算 1 场）",
		int(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_AT_START, -1)) == 2,
		str(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_AT_START, -1)))
	var _behavior: Dictionary = _squad_node.json.get("behavior_data", {})
	var _origin: Vector2 = _behavior.get("patrol_origin_position", Vector2.ZERO)
	_check("分队巡逻中心挪到新匪队落点",
		_next_gang != null and _origin.distance_to(_next_gang.global_position) < 1.0,
		str(_origin) + " vs " + str(_next_gang.global_position if _next_gang != null else Vector2.ZERO))
	_check("巡逻半径还是 150",
		absf(float(_behavior.get("patrol_radius", 0.0)) - EconomyDispatchConstants.RAID_PATROL_RADIUS) < 0.01,
		str(_behavior.get("patrol_radius", 0)))
	_gang_uid = _next_gang_uid

	# 同一天再结算一次，不重复付
	_pass_day(3)
	_dispatch = EconomyDispatchUtils.get_active_dispatch()
	_check("同一天不重复付", int(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 150,
		"实际 " + str(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)))


# ------------------------------------------------------------------ 4. 之后打赢的别的仗不算

func _test_other_battles_not_counted() -> void:
	print("\n---- 4. 之后打赢的别的仗不算 ----")
	_reset()
	var _dispatch: Dictionary = _start_clear()
	_check("清剿派出去了", not _dispatch.is_empty())
	if _dispatch.is_empty():
		return
	# 消息列表是整个测试共用的，比增量而不是总数
	var _msg_before: int = _count_message("清剿打赢一场")

	# 先打掉第一伙（付 150，刷出第二伙）
	_kill_gang()
	_pass_day(2)
	_dispatch = EconomyDispatchUtils.get_active_dispatch()
	var _money_after_first: int = WSData.get_player_money()
	_check("第一伙付了 150", int(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 150,
		"实际 " + str(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)))
	var _gang2_uid: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, ""))
	_gang_uid = _gang2_uid

	# 第二伙一直在，分队顺手打赢了 6 场别的仗：一律不算
	for _day in range(3, 10):
		_set_wins(_day)
		_pass_day(_day)

	_dispatch = EconomyDispatchUtils.get_active_dispatch()
	_check("别的仗一分没付", int(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 150,
		"实际 " + str(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)))
	_check("已付场数还是 1", int(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_PAID, 0)) == 1,
		str(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_PAID, 0)))
	_check("钱包只多了 150", WSData.get_player_money() == _money_after_first,
		str(WSData.get_player_money() - _money_after_first))
	_check("第二伙一直没被换掉",
		str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "")) == _gang2_uid,
		str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "")))
	_check("差事还在进行", not _dispatch.is_empty())
	_check("「清剿打赢一场」只发了一次", _count_message("清剿打赢一场") - _msg_before == 1,
		str(_count_message("清剿打赢一场") - _msg_before))


# ------------------------------------------------------------------ 5. 三伙依次被灭，付满 450

func _test_pay_three_wins() -> void:
	print("\n---- 5. 三伙依次被灭，付满 450 ----")
	_reset()
	var _dispatch: Dictionary = _start_clear()
	_check("清剿派出去了", not _dispatch.is_empty())
	if _dispatch.is_empty():
		return
	# 消息列表是整个测试共用的，比增量而不是总数
	var _msg_before: int = _count_message("清剿打赢一场")

	var _gang_uid_list: Array = [_gang_uid]
	for _round in range(EconomyDispatchConstants.CLEAR_MAX_WINS):
		_kill_gang()
		_pass_day(2 + _round)
		_dispatch = EconomyDispatchUtils.get_active_dispatch()
		if _round < EconomyDispatchConstants.CLEAR_MAX_WINS - 1:
			var _new_gang_uid: String = str(
				_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "")
			)
			_check("第 " + str(_round + 1) + " 伙被灭后刷出第 " + str(_round + 2) + " 伙",
				_new_gang_uid != "" and not _gang_uid_list.has(_new_gang_uid), _new_gang_uid)
			_gang_uid_list.append(_new_gang_uid)
			_gang_uid = _new_gang_uid

	_check("没有进行中的差事了", EconomyDispatchUtils.get_active_dispatch().is_empty())
	var _history: Array = EconomyDispatchUtils.get_finished_dispatch_list()
	_check("历史里留了一条", _history.size() >= 1, "实际 " + str(_history.size()))
	if _history.is_empty():
		return
	var _record: Dictionary = _history[_history.size() - 1]
	_check("实付 450（3 场 × 150）", int(_record.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 450,
		"实际 " + str(_record.get(EconomyDispatchConstants.FIELD_PAID, 0)))
	_check("已付场数 = 3", int(_record.get(EconomyDispatchConstants.FIELD_WINS_PAID, 0)) == 3)
	_check("状态是 done",
		str(_record.get(EconomyDispatchConstants.FIELD_STATUS, "")) == EconomyDispatchConstants.STATUS_DONE)
	_check("一共刷了 3 伙", int(_record.get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, 0)) == 3,
		str(_record.get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, 0)))
	var _all_gone: bool = true
	for _uid: String in _gang_uid_list:
		if EconomyDispatchRaidUtils.find_gang(_uid) != null:
			_all_gone = false
	_check("3 伙匪队都撤掉了", _all_gone)
	_check("「清剿打赢一场」发了 3 次", _count_message("清剿打赢一场") - _msg_before == 3,
		str(_count_message("清剿打赢一场") - _msg_before))


# ------------------------------------------------------------------ 6. 刷不出下一伙 → 到此为止

func _test_spawn_next_fail_ends() -> void:
	print("\n---- 6. 刷不出下一伙 → 到此为止 ----")

	# 6.1 取不到点 / 没有野外区域：把差事的村改成空，spawn_gang 会以 no_location 失败
	_reset()
	var _dispatch: Dictionary = _start_clear()
	_check("清剿派出去了", not _dispatch.is_empty())
	if _dispatch.is_empty():
		return
	_dispatch[EconomyDispatchConstants.FIELD_LOCATION_CODE] = ""
	_kill_gang()
	var _money_before: int = WSData.get_player_money()
	_pass_day(2)
	_check("打掉这一伙的 150 照付", WSData.get_player_money() == _money_before + 150,
		str(WSData.get_player_money() - _money_before))
	_check("刷不出来就结束了", EconomyDispatchUtils.get_active_dispatch().is_empty())
	var _history: Array = EconomyDispatchUtils.get_finished_dispatch_list()
	var _record: Dictionary = _history[_history.size() - 1] if not _history.is_empty() else {}
	_check("实付就是 150，不补钱",
		int(_record.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 150,
		str(_record.get(EconomyDispatchConstants.FIELD_PAID, 0)))
	_check("付过钱就算 done",
		str(_record.get(EconomyDispatchConstants.FIELD_STATUS, "")) == EconomyDispatchConstants.STATUS_DONE,
		str(_record.get(EconomyDispatchConstants.FIELD_STATUS, "")))
	_check("发了「的差事到此为止」", _count_message("的差事到此为止") == 1,
		str(_count_message("的差事到此为止")))
	_check("匪队 uid 清空了",
		str(_record.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "x")) == "")

	# 6.2 同一差事最多 3 伙：已经刷满就不再刷
	_reset()
	_dispatch = _start_clear()
	if _dispatch.is_empty():
		return
	_dispatch[EconomyDispatchConstants.FIELD_GANG_SPAWNED] = EconomyDispatchConstants.CLEAR_MAX_WINS
	_kill_gang()
	_pass_day(2)
	_check("刷满 3 伙后不再刷", EconomyDispatchUtils.get_active_dispatch().is_empty())
	var _history2: Array = EconomyDispatchUtils.get_finished_dispatch_list()
	var _record2: Dictionary = _history2[_history2.size() - 1] if not _history2.is_empty() else {}
	_check("刷满 3 伙后也只付 1 场",
		int(_record2.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 150,
		str(_record2.get(EconomyDispatchConstants.FIELD_PAID, 0)))



# ------------------------------------------------------------------ 7. 20 天没打赢

func _test_no_win_in_20_days() -> void:
	print("\n---- 7. 20 天没打赢 ----")
	_reset()
	var _dispatch: Dictionary = _start_clear()
	_check("清剿派出去了", not _dispatch.is_empty())
	if _dispatch.is_empty():
		return
	var _due_day: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0))
	_check("期限 = 出发日 + 20", _due_day == 1 + EconomyDispatchConstants.CLEAR_TERM_DAYS,
		"实际 " + str(_due_day))

	# 一直不打赢，跑到期限前一天
	for _day in range(2, _due_day):
		_pass_day(_day)
	_check("期限前还在进行", not EconomyDispatchUtils.get_active_dispatch().is_empty())
	_check("期限前没付钱", int(EconomyDispatchUtils.get_active_dispatch().get(
		EconomyDispatchConstants.FIELD_PAID, 0)) == 0)
	_check("期限前匪队还在", EconomyDispatchRaidUtils.find_gang(_gang_uid) != null)

	_pass_day(_due_day)
	_check("到期结束了", EconomyDispatchUtils.get_active_dispatch().is_empty())
	var _history: Array = EconomyDispatchUtils.get_finished_dispatch_list()
	var _record: Dictionary = _history[_history.size() - 1] if not _history.is_empty() else {}
	_check("0 德里", int(_record.get(EconomyDispatchConstants.FIELD_PAID, 0)) == 0,
		"实际 " + str(_record.get(EconomyDispatchConstants.FIELD_PAID, 0)))
	_check("状态是 failed",
		str(_record.get(EconomyDispatchConstants.FIELD_STATUS, "")) == EconomyDispatchConstants.STATUS_FAILED)
	_check("匪队撤掉了", EconomyDispatchRaidUtils.find_gang(_gang_uid) == null)
	_check("发了「清剿期限到，没打赢」消息", _count_message("清剿期限到") == 1)


# ------------------------------------------------------------------ 8. 存档往返

func _test_save_roundtrip() -> void:
	print("\n---- 8. 匪队随存档往返 ----")
	_reset()
	var _dispatch: Dictionary = _start_clear()
	_check("清剿派出去了", not _dispatch.is_empty())
	if _dispatch.is_empty():
		return
	var _gang_node: MWTeam = EconomyDispatchRaidUtils.find_gang(_gang_uid)
	_check("存档前匪队在", _gang_node != null)

	var _save: Dictionary = WSData.get_save_data()
	var _text: String = JSON.stringify(_save)
	var _back = JSON.parse_string(_text)
	_check("存档能序列化再读回", _back is Dictionary)
	if not (_back is Dictionary):
		return

	var _other: Dictionary = _back.get("other_team_data", {})
	_check("存档里有匪队节点", _other.has(_gang_uid), "键 " + str(_other.keys().size()) + " 个")
	if _other.has(_gang_uid):
		var _gang_json: Dictionary = _other[_gang_uid]
		_check("存档里匪队还是 6 人", (_gang_json.get("team", []) as Array).size() == 6,
			str((_gang_json.get("team", []) as Array).size()))
		_check("存档里匪队还是强盗队",
			int(_gang_json.get("team_role", -1)) == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER,
			str(_gang_json.get("team_role", -1)))
		_check("存档里匪队记着刷怪区",
			str(_gang_json.get("generate_origin", "")) != "", str(_gang_json.get("generate_origin", "")))

	var _economy: Dictionary = _back.get("economy_data", {})
	var _dispatch_list: Array = _economy.get(EconomyDispatchConstants.KEY_DISPATCHES, [])
	_check("存档里有差事记录", _dispatch_list.size() == 1, "实际 " + str(_dispatch_list.size()))
	if not _dispatch_list.is_empty():
		_check("存档里差事的匪队 uid 对得上",
			str(_dispatch_list[0].get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "")) == _gang_uid,
			str(_dispatch_list[0].get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "")))
		_check("存档里记着已刷 1 伙",
			int(_dispatch_list[0].get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, -1)) == 1,
			str(_dispatch_list[0].get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, -1)))
	# 读回：把存档里的 economy_data 装回去，差事还认得那伙匪队
	WSData.economy_data = _economy
	var _active: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	_check("读回后有进行中的清剿", not _active.is_empty())
	_check("读回后匪队 uid 还是同一个",
		str(_active.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "")) == _gang_uid)
	_check("读回后匪队节点还找得到", EconomyDispatchRaidUtils.find_gang(_gang_uid) != null)
	_check("读回后追踪行还在", EconomyDispatchUtils.get_track_row_text().begins_with("清剿"),
		EconomyDispatchUtils.get_track_row_text())
