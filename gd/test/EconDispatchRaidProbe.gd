# 经营支柱 M7 第 4 步探针: 清剿能不能打起来 + 计钱口径对不对
#
# 跑法（默认 10 人分队，5 星苍穹御鹰卫）：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconDispatchRaidProbe.tscn
# 跑法（最弱分队：5 名最弱的兵 + 1 英雄，见 tscn/test/EconDispatchRaidWeakProbe.tscn）：
#   ... res://tscn/test/EconDispatchRaidWeakProbe.tscn
#
# 问题（定稿 §1.4 / 任务书第 4 步）：
#   - 分队 20 天内能不能打赢匪队、分队会不会被灭
#   - 胜场口径修正后：只认「打掉这一趟刷出来的那伙匪队」那一场；
#     匪队被灭后在同一个差事里接着刷下一伙（最多 3 伙），3 伙依次被灭 = 付满 450
#
# 走的是真实链路，不用假对象：
#   - 真 MWorldScene（城 / 村坐标、导航网格、原版巡逻、原版战斗都在）
#   - 真分队节点 MWTeamVillager（appointed_leader_uid，兵 + 1 英雄）
#   - 真 EconomyDispatchUtils.start_dispatch(KIND_CLEAR) → 它用 load() + callv() 调
#     EconomyDispatchRaidUtils.spawn_gang() 刷 6 人弱匪，顺便验证那条调用路真的通
#   - 真每日链 _on_mw_clock_and_day_light_controller_to_day_sign()（含 EconomyDispatchUtils.on_day_pass）
#   - 每天给满 30 秒游戏时间（MWConfig.ONE_DAY_SECONDS），分队真的走、真的打
#
# 判定：20 天内累计胜场 >= 1 且分队节点还在、人没死光 = 通过。
extends Node


# 分队配置（弱探针在 tscn 里覆盖）
@export var probe_tag: String = "10 人分队（5 星苍穹御鹰卫）"
@export var squad_soldier_count: int = 10
@export var soldier_uid: String = "regular_soldier_0039"
# 为真时自动挑「战力最低」的兵种，soldier_uid 被覆盖（并打印候选排名）
@export var pick_weakest_soldier: bool = false
@export var days: int = 20

# 分队长：用玩家自己的英雄，保证 GlobalSoldierInfo 里一定有这个人（分队要建头像）
const SQUAD_HERO_UID: String = CreateCharacterConstants.PLAYER_HERO_CODE
const PLAYER_SOLDIER_COUNT: int = 5

# 每天 30 秒游戏时间（MWConfig.ONE_DAY_SECONDS），--fixed-fps 60
const FRAMES_PER_DAY: int = 1800

var _mworld: Node = null
var _squad_uid: String = ""
var _squad_node = null
var _gang_uid: String = ""
var _village_code: String = ""
var _gang_position: Vector2 = Vector2.ZERO
var _start_wins: int = 0
var _max_wins: int = 0
var _squad_dead_day: int = -1
var _squad_min_count: int = 99999
var _battle_days: Array = []
# 每一伙匪队：uid → {spawn_day, start_count, last_count, death_day, killed_by_us}
var _gang_info: Dictionary = {}
# 每一场领到钱的记录：{day, wins, gang_uid, gang_alive, wins_now}
var _paid_log: Array = []
var _squad_combat_power: int = 0


func _ready() -> void:
	print("=== ECON_DISPATCH_RAID_PROBE START ===")
	print("  探针：", probe_tag)
	await _setup_world()
	if _mworld == null:
		print("[FATAL] 大世界没起来")
		print("=== ECON_DISPATCH_RAID_PROBE END ===")
		get_tree().quit(1)
		return

	var _ok: bool = await _probe()
	print("=== ECON_DISPATCH_RAID_PROBE END ===")
	get_tree().quit(0 if _ok else 1)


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

	# 只停世界时钟，不 stop() 整棵树（队伍状态机要走）
	_mworld.mw_clock_and_day_light_controller_node.stop()
	get_tree().paused = false

	for _index in range(PLAYER_SOLDIER_COUNT):
		WSData.player_data.team.append(_make_soldier())
	WSData.refresh_wages()
	_mworld.player_team_node.refresh_team_info(true)

	var _hero: Dictionary = SoldierUtils.get_player_hero_json()
	if not _hero.has("reputation_value"):
		_hero["reputation_value"] = 0

	WSData.system_counter = 1.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	var _money_now: int = WSData.get_player_money()
	if _money_now < 100000:
		WSData.update_money(100000 - _money_now, false)
	WSData.economy_data = {}
	EconomyTrackUtils.clear_all_targets()


func _make_soldier() -> Dictionary:
	return {
		"uid": soldier_uid,
		"htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
		"living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
	}


# 按真实战力（SoldierUtils.get_combat_power_and_price）从低到高排，取最弱的
func _pick_weakest_soldier() -> String:
	var _list: Array = []
	for _uid: String in RegularSoldierData.regular_soldier_list.keys():
		var _config: Dictionary = RegularSoldierData.regular_soldier_list[_uid]
		var _power: int = int(SoldierUtils.get_combat_power_and_price(_uid).get("combat_power", 0))
		_list.append({
			"uid": _uid,
			"name": str(_config.get("name", "")),
			"star": int(_config.get("star", 0)),
			"power": _power,
		})
	_list.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
		return int(_a["power"]) < int(_b["power"]))
	print("\n---- [P0-1] 最弱的兵（按 SoldierUtils.get_combat_power_and_price 排序）----")
	for _index in range(mini(8, _list.size())):
		var _item: Dictionary = _list[_index]
		print("  ", _index + 1, ". ", _item["uid"], "  ", _item["name"],
			"  ", _item["star"], " 星  战力 ", _item["power"])
	if _list.is_empty():
		return ""
	print("  → 选中：", _list[0]["uid"], " ", _list[0]["name"], "（战力 ", _list[0]["power"], "）")
	return str(_list[0]["uid"])


func _create_squad(_position: Vector2) -> void:
	var _hero_json: Dictionary = {
		"uid": SQUAD_HERO_UID,
		"htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
	}
	for _member in WSData.player_data.team:
		if _member is Dictionary and str(_member.get("uid", "")) == SQUAD_HERO_UID:
			_hero_json = _member.duplicate(true)
			break

	var _team_list: Array = [_hero_json]
	for _index in range(squad_soldier_count):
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
		"team_name": "探针分队",
		"appointed_leader_uid": SQUAD_HERO_UID,
		"looting_level": 1,
		"battle_win_count": 0,
	}
	_mworld.create_team(_json)
	_squad_uid = str(_json.get("uid", ""))
	_squad_node = WSData.get_team_node(_squad_uid)


# ------------------------------------------------------------------ 探针主体

func _probe() -> bool:
	print("\n---- [P0] 环境 ----")
	if pick_weakest_soldier:
		soldier_uid = _pick_weakest_soldier()
	print("  分队配置：", squad_soldier_count, " 兵 + 1 英雄，兵种 = ", soldier_uid)
	print("  is_raid_open() = ", EconomyDispatchUtils.is_raid_open())
	var _raid_script: Script = EconomyDispatchUtils.get_raid_script()
	print("  清剿模块 load 到 = ", _raid_script != null,
		"（", (str(_raid_script.resource_path) if _raid_script != null else "<无>"), "）")
	if not EconomyDispatchUtils.is_raid_open():
		print("  [FATAL] 清剿没开放（模块没 load 到，或 is_available() 为 false），探针没法跑")
		return false

	# 分队摆在第一个村旁边：清剿选项按「离分队最近的 3 个村」给
	var _village_list: Array = LocationUtils.get_location_code_list_by_type(
		LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
	)
	for _code in _village_list:
		if GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
			_village_code = str(_code)
			break
	if _village_code == "":
		print("  [FATAL] 找不到可用的村")
		return false

	var _village_point: Vector2 = GlobalLocationData.get_location_point(_village_code)
	_create_squad(_village_point + Vector2(120.0, 0.0))
	if _squad_node == null or not is_instance_valid(_squad_node):
		print("  [FATAL] 分队没建出来")
		return false
	_squad_combat_power = _squad_node.get_combat_power()
	print("  分队 uid = ", _squad_uid, "  人数 = ", _squad_node.team_info.count,
		"  战力 = ", _squad_combat_power)

	print("\n---- [P1] 派清剿 ----")
	print("  村 = ", _village_code, " ", LocationUtils.get_location_name_by_location_code(_village_code),
		"  坐标 = ", _village_point)
	var _options: Array = EconomyDispatchUtils.get_clear_options(SQUAD_HERO_UID)
	print("  清剿选项 = ", _options.size(), " 个")
	if _options.is_empty():
		print("  [FATAL] 没有可选的村")
		return false
	var _option: Dictionary = _options[0]
	print("  选中的村 = ", str(_option.get("location_code", "")), " ", str(_option.get("name", "")),
		"  列表文字 = ", str(_option.get("text", "")))

	var _start: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR, str(_option.get("location_code", ""))
	)
	print("  start_dispatch -> ok=", bool(_start.get("ok", false)), " reason='", str(_start.get("reason", "")), "'")
	if not bool(_start.get("ok", false)):
		print("  [FATAL] 清剿派不出去")
		return false

	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	_gang_uid = str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, ""))
	_gang_position = Vector2.ZERO
	_start_wins = EconomyDispatchUtils.get_wins(_squad_node)
	print("  差事 = ", _dispatch)
	print("  匪队 uid = ", _gang_uid)
	if _gang_uid == "":
		print("  [FATAL] 匪队没建出来")
		return false

	var _gang_node: MWTeam = EconomyDispatchRaidUtils.find_gang(_gang_uid)
	if _gang_node == null:
		print("  [FATAL] 匪队节点找不到")
		return false
	_gang_position = _gang_node.global_position
	_track_gang(_gang_uid, 1)
	print("  匪队节点类 = ", _class_name_of(_gang_node))
	print("  匪队人数 = ", _gang_node.team_info.count, "  离村 = ",
		_gang_position.distance_to(_village_point), " 像素")
	print("  匪队战力 = ", _gang_node.get_combat_power())
	print("  战力对比：分队 ", _squad_combat_power, " / 匪队 ", _gang_node.get_combat_power(),
		" = ", (float(_squad_combat_power) / maxf(float(_gang_node.get_combat_power()), 1.0)),
		"（原版要求 > 1.2 才主动开打）")
	print("  分队巡逻中心 = ", _squad_node.json.get("behavior_data", {}).get("patrol_origin_position", Vector2.ZERO),
		"  半径 = ", _squad_node.json.get("behavior_data", {}).get("patrol_radius", 0))
	print("  追踪行 = ", EconomyDispatchUtils.get_track_row_text())
	print("  出发时累计胜场 = ", _start_wins)

	print("\n---- [P2] 跑 ", days, " 天（每天 ", FRAMES_PER_DAY, " 帧 = ",
		MWConfig.ONE_DAY_SECONDS, " 秒游戏时间） ----")
	var _day_start_msec: int = Time.get_ticks_msec()
	for _index in range(days):
		var _day: int = 2 + _index
		var _before: Dictionary = _dispatch_snapshot()
		WSData.system_counter = float(_day)
		_mworld._on_mw_clock_and_day_light_controller_to_day_sign()
		var _after: Dictionary = _dispatch_snapshot()
		_log_settlement(_day, _before, _after)
		for _frame in range(FRAMES_PER_DAY):
			await get_tree().physics_frame
			# 每天扫一遍有没有在打仗（战斗当天就打完，只看天边界会漏）
			if _frame % 30 == 0 and _squad_node != null and is_instance_valid(_squad_node):
				if str(_squad_node.get_current_battle_id()) != "" and not _battle_days.has(_day):
					_battle_days.append(_day)
		_print_day(_day)
	var _total_msec: int = Time.get_ticks_msec() - _day_start_msec
	print("  ", days, " 天实跑耗时 = ", _total_msec, " 毫秒（", (_total_msec / 1000.0), " 秒）")
	return _print_summary()


# 差事 + 匪队的一眼快照（结算前后各取一次，用来判断「那一场是不是打匪队赢的」）
func _dispatch_snapshot() -> Dictionary:
	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	if _dispatch.is_empty():
		# 差事已经结束：拿最近一条结束记录，否则最后那一场的钱会被漏记
		var _finished: Array = EconomyDispatchUtils.get_finished_dispatch_list()
		if _finished.is_empty():
			return {"active": false, "wins_paid": 0, "paid": 0, "gang_uid": "",
				"gang_alive": false, "gang_spawned": 0, "wins": -1, "status": ""}
		_dispatch = _finished[0]
	var _gang_uid_now: String = str(
		_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "")
	)
	return {
		"active": true,
		"wins_paid": int(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_PAID, 0)),
		"paid": int(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)),
		"gang_uid": _gang_uid_now,
		"gang_alive": EconomyDispatchRaidUtils.find_gang(_gang_uid_now) != null,
		"gang_spawned": int(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, 0)),
		"wins": (EconomyDispatchUtils.get_wins(_squad_node)
				if (_squad_node != null and is_instance_valid(_squad_node)) else -1),
		"status": str(_dispatch.get(EconomyDispatchConstants.FIELD_STATUS, "")),
	}


# 每一场领到钱的时间 + 结算时那一伙匪队还在不在
func _log_settlement(_day: int, _before: Dictionary, _after: Dictionary) -> void:
	var _wins_before: int = int(_before.get("wins_paid", 0))
	var _wins_after: int = int(_after.get("wins_paid", 0))
	if _wins_after > _wins_before:
		var _delta: int = _wins_after - _wins_before
		print("  [第 ", _day, " 天结算] 第 ", (_wins_before + 1), " 场 → 领到 ",
			(int(_after.get("paid", 0)) - int(_before.get("paid", 0))), " 德里",
			"  |  结算时那一伙（", str(_before.get("gang_uid", "")), "）还在 = ",
			bool(_before.get("gang_alive", false)),
			"  累计胜场 = ", int(_after.get("wins", -1)))
		_paid_log.append({
			"day": _day,
			"wins": _delta,
			"gang_uid": str(_before.get("gang_uid", "")),
			"gang_alive": bool(_before.get("gang_alive", false)),
			"wins_now": int(_after.get("wins", -1)),
		})
	var _old_gang: String = str(_before.get("gang_uid", ""))
	var _new_gang: String = str(_after.get("gang_uid", ""))
	if _old_gang != _new_gang:
		if _old_gang != "":
			_mark_gang_death(_old_gang, _day)
		if _new_gang != "":
			_track_gang(_new_gang, _day)
			print("  [第 ", _day, " 天结算] 换伙 → 第 ",
				int(_after.get("gang_spawned", 0)), " 伙（uid = ", _new_gang, "）")


func _track_gang(_uid: String, _day: int) -> void:
	if _uid == "" or _gang_info.has(_uid):
		return
	var _node: MWTeam = EconomyDispatchRaidUtils.find_gang(_uid)
	_gang_info[_uid] = {
		"spawn_day": _day,
		"start_count": (_node.team_info.count if _node != null else 0),
		"last_count": (_node.team_info.count if _node != null else 0),
		"death_day": -1,
	}


func _mark_gang_death(_uid: String, _day: int) -> void:
	if _uid == "" or not _gang_info.has(_uid):
		return
	if int(_gang_info[_uid].get("death_day", -1)) < 0:
		_gang_info[_uid]["death_day"] = _day


func _print_day(_day: int) -> void:
	var _squad_alive: bool = _squad_node != null and is_instance_valid(_squad_node) \
		and not _squad_node.is_queued_for_deletion()
	var _snapshot: Dictionary = _dispatch_snapshot()
	var _gang_uid_now: String = str(_snapshot.get("gang_uid", ""))
	var _gang_node: MWTeam = EconomyDispatchRaidUtils.find_gang(_gang_uid_now)
	var _wins: int = EconomyDispatchUtils.get_wins(_squad_node) if _squad_alive else -1
	if _wins > _max_wins:
		_max_wins = _wins
	if _squad_alive:
		var _count: int = _squad_node.team_info.count
		if _count < _squad_min_count:
			_squad_min_count = _count
	if not _squad_alive and _squad_dead_day < 0:
		_squad_dead_day = _day

	# 匪队人数 / 死亡日记账
	if _gang_uid_now != "":
		if not _gang_info.has(_gang_uid_now):
			_track_gang(_gang_uid_now, _day)
		if _gang_node != null:
			_gang_info[_gang_uid_now]["last_count"] = _gang_node.team_info.count
		else:
			_mark_gang_death(_gang_uid_now, _day)
	for _uid: String in _gang_info.keys():
		if EconomyDispatchRaidUtils.find_gang(_uid) == null:
			_mark_gang_death(_uid, _day)

	print("  第 ", _day, " 天：分队", ("在" if _squad_alive else "不在"),
		"  人数 = ", (_squad_node.team_info.count if _squad_alive else 0),
		"  位置 = ", (_squad_node.global_position if _squad_alive else Vector2.ZERO),
		"  状态 = ", (_squad_node.get_status() if _squad_alive else "<无>"),
		"  |  匪队", ("在" if _gang_node != null else "不在"),
		"  人数 = ", (_gang_node.team_info.count if _gang_node != null else 0),
		"  第 ", int(_snapshot.get("gang_spawned", 0)), " 伙",
		"  |  累计胜场 = ", _wins,
		"  已付 = ", int(_snapshot.get("paid", 0)),
		"  差事状态 = ", str(_snapshot.get("status", "<无>")))


func _print_summary() -> bool:
	var _squad_alive: bool = _squad_node != null and is_instance_valid(_squad_node) \
		and not _squad_node.is_queued_for_deletion()
	var _squad_count: int = (_squad_node.team_info.count if _squad_alive else 0)
	var _wins: int = _max_wins

	print("\n---- 汇总（", probe_tag, "）----")
	print("  分队：", squad_soldier_count, " 兵 + 1 英雄（", soldier_uid, "）  战力 ", _squad_combat_power)
	print("  跑了 ", days, " 天（第 2 天到第 ", (1 + days), " 天）")
	print("  累计胜场：出发 ", _start_wins, " → 最高 ", _wins, "（净胜 ", maxi(_wins - _start_wins, 0), " 场）")
	print("  打过仗的天 = ", _battle_days)
	print("  分队：", ("还在" if _squad_alive else "没了"),
		"  人数 ", (squad_soldier_count + 1), " → ", _squad_count, "（最低 ", _squad_min_count, "）",
		("  第 " + str(_squad_dead_day) + " 天没了" if _squad_dead_day >= 0 else ""))
	# 分队节点没了就看主队：活着的会回主队（原版行为，M7 不改）
	var _hero_count: int = 0
	for _member in WSData.player_data.team:
		if _member is Dictionary \
				and int(_member.get("htype", 0)) == BSSoldierConstants.H_TYPE_ENUM.HERO:
			_hero_count += 1
	print("  主队现在：", WSData.player_data.team.size(), " 人（其中英雄 ", _hero_count, " 个）")
	print("  分队 json 里：", (_squad_node.json.get("team", []).size() if _squad_alive else 0), " 人")
	print("\n  匪队逐伙账：")
	for _uid: String in _gang_info.keys():
		var _info: Dictionary = _gang_info[_uid]
		var _death: int = int(_info.get("death_day", -1))
		print("    ", _uid, "  第 ", int(_info.get("spawn_day", 0)), " 天刷出",
			"  人数 ", int(_info.get("start_count", 0)), " → ", int(_info.get("last_count", 0)),
			"  ", ("第 " + str(_death) + " 天起就不在了" if _death >= 0 else "20 天里一直还在"))

	print("\n  每一场领钱（时间 + 当时匪队还在不在）：")
	if _paid_log.is_empty():
		print("    一场都没领到")
	for _item: Dictionary in _paid_log:
		print("    第 ", int(_item["day"]), " 天：赢 ", int(_item["wins"]), " 场",
			"  那一伙 = ", str(_item["gang_uid"]),
			"  结算时匪队还在 = ", bool(_item["gang_alive"]),
			"  当时累计胜场 = ", int(_item["wins_now"]))

	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	print("\n  差事记录 = ", (_dispatch if not _dispatch.is_empty() else "（已结束）"))
	print("  历史记录 = ", EconomyDispatchUtils.get_finished_dispatch_list())
	print("  钱包 = ", WSData.get_player_money())

	# 口径检查：每一场都必须发生在「那一伙已经被打掉」的时候
	var _all_by_gang: bool = true
	for _item: Dictionary in _paid_log:
		if bool(_item["gang_alive"]):
			_all_by_gang = false
	var _win_ok: bool = (_wins - _start_wins) >= 1
	var _alive_ok: bool = _squad_alive and _squad_count > 0
	print("\n  >>> 判定：", days, " 天内至少打赢 1 场 = ", _win_ok, "  分队没被灭 = ", _alive_ok)
	print("  >>> 口径：每一场都是打匪队赢的 = ", _all_by_gang,
		"（领钱 ", _paid_log.size(), " 次）")
	print("  >>> 探针", ("通过" if (_win_ok and _alive_ok and _all_by_gang) else "不通过"))
	return _win_ok and _alive_ok and _all_by_gang


func _class_name_of(_node: Node) -> String:
	var _script = _node.get_script()
	if _script != null:
		return str(_script.resource_path)
	return _node.get_class()
