extends Node
# 帧耗时探针（作为普通场景运行，自动加载单例已注册）。
# 多人战斗 + 固定物理帧率 + 统计第 N 帧到第 M 帧的总耗时与平均每帧毫秒数。
# 用法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#       --headless --fixed-fps 60 --path . res://tools/ProbePerf.tscn
# 环境变量：
#   PROBE_TEAM         兵种 uid，默认 wild_soldier_0003；填 default 表示不改队伍
#   PROBE_COUNT        每方人数，默认 40
#   PROBE_SEED         随机种子，默认 20261206；0 表示不固定
#   PROBE_START        第几帧点击「开始战斗」，默认 30；0 表示不点
#   PROBE_FRAME_START  计时起始帧，默认 60
#   PROBE_FRAME_END    计时结束帧，默认 600
#   PROBE_TAG          标签，原样打印
#
# 固定物理帧率的做法：
#   探针建一个后置节点 PhysicsGuard，作为同级节点加在 BattleScene 之后（树顺序在 BattleScene 之后，
#   并把 process_priority 调到 1000 双保险），它的 _process 每帧先把 Engine.physics_ticks_per_second 设回 60。
#   引擎在每次主循环迭代开始时读取物理帧率来算物理步数，而 _process 在物理步之后执行，
#   所以下一轮迭代读到的永远是 60。探针同时统计窗口内实际发生的物理步数作为证据。

const SCENE := "res://tscn/test/TestBattleScene.tscn"
const FIXED_PHYSICS_FPS := 60


class PhysicsGuard extends Node:
	# 后置节点：每帧在 BattleScene._process 之后把物理帧率钉回固定值。
	var fixed_fps := 60
	var host: Node = null

	func _process(_delta: float) -> void:
		var seen := Engine.physics_ticks_per_second
		Engine.physics_ticks_per_second = fixed_fps
		if host != null and is_instance_valid(host):
			host.call("_on_guard_process", seen)

	func _physics_process(_delta: float) -> void:
		if host != null and is_instance_valid(host):
			host.call("_on_guard_physics")


var _frame := 0
var _tag := ""
var _team := ""
var _count := 40
var _seed := 20261206
var _start := 30
var _frame_start := 60
var _frame_end := 600
var _battle: Node = null
var _bs: Node = null
var _guard: PhysicsGuard = null
var _physics_ticks := 0
var _t0 := 0
var _ticks0 := 0
var _seen_min := 9999
var _seen_max := 0
var _engine_fps_min := 0
var _engine_fps_max := 0
var _nodes_begin := 0
var _soldiers_begin := 0
var _player_begin := 0
var _enemy_begin := 0


func _env_int(key: String, default_value: int) -> int:
	var raw := OS.get_environment(key).strip_edges()
	if raw == "":
		return default_value
	return int(raw)


func _ready() -> void:
	_tag = OS.get_environment("PROBE_TAG")
	_start = _env_int("PROBE_START", 30)
	_frame_start = _env_int("PROBE_FRAME_START", 60)
	_frame_end = _env_int("PROBE_FRAME_END", 600)
	_seed = _env_int("PROBE_SEED", 20261206)
	if _seed != 0:
		seed(_seed)
	_team = OS.get_environment("PROBE_TEAM").strip_edges()
	if _team == "":
		_team = "wild_soldier_0003"
	_count = _env_int("PROBE_COUNT", 40)
	if _team != "default":
		TestTeamData.soldier_json_player_list = [
			{"soldier": {"uid": _team}, "count": _count},
		]
		TestTeamData.soldier_json_enemy_list = [
			{"soldier": {"uid": _team}, "count": _count},
		]
	var packed := load(SCENE) as PackedScene
	if packed == null:
		print("PROBE_PERF_FAIL 无法加载 ", SCENE)
		get_tree().quit(1)
		return
	# 战斗场景挂在探针下（探针自身没有任何逐帧逻辑，不参与顺序问题）
	_battle = packed.instantiate()
	add_child(_battle)
	_bs = _battle.get_node_or_null("BattleScene")
	if _bs == null:
		print("PROBE_PERF_FAIL 找不到 BattleScene")
		get_tree().quit(1)
		return
	# 固定物理帧率的后置节点：作为同级节点放在 BattleScene 之后，_process 顺序在 BattleScene 之后；
	# 再把 process_priority 调大，双保险保证它最后执行
	_guard = PhysicsGuard.new()
	_guard.name = "ProbePerfPhysicsGuard"
	_guard.fixed_fps = FIXED_PHYSICS_FPS
	_guard.host = self
	_guard.process_priority = 1000
	_battle.add_child(_guard)
	_battle.move_child(_guard, _bs.get_index() + 1)
	Engine.physics_ticks_per_second = FIXED_PHYSICS_FPS
	print("PROBE_PERF config tag=%s team=%s per_side=%d seed=%d start_frame=%d frame_start=%d frame_end=%d fixed_physics_fps=%d" % [
		_tag, _team, _count, _seed, _start, _frame_start, _frame_end, FIXED_PHYSICS_FPS])


func _on_guard_physics() -> void:
	_physics_ticks += 1


func _on_guard_process(seen: int) -> void:
	_frame += 1
	if _frame >= _frame_start and _frame <= _frame_end:
		_seen_min = mini(_seen_min, seen)
		_seen_max = maxi(_seen_max, seen)
		var fps := Engine.get_frames_per_second()
		if _engine_fps_max == 0:
			_engine_fps_min = fps
			_engine_fps_max = fps
		else:
			_engine_fps_min = mini(_engine_fps_min, fps)
			_engine_fps_max = maxi(_engine_fps_max, fps)
	if _frame == _start:
		_press_start()
	if _frame == _frame_start:
		# 先做窗口外的统计，再开始计时
		_nodes_begin = _count_nodes(get_tree().root)
		_soldiers_begin = _count_soldiers(get_tree().root)
		_player_begin = _team_size("living_player_soldier_node_list")
		_enemy_begin = _team_size("living_enemy_soldier_node_list")
		print("PROBE_PERF begin tag=%s frame=%d player=%d enemy=%d soldiers=%d nodes=%d" % [
			_tag, _frame, _player_begin, _enemy_begin, _soldiers_begin, _nodes_begin])
		print("PROBE_PERF state tag=%s begin %s" % [_tag, _battle_state()])
		_t0 = Time.get_ticks_usec()
		_ticks0 = _physics_ticks
	if _frame >= _frame_end:
		_finish()


func _press_start() -> void:
	if _bs == null:
		return
	var btn: Node = _bs.get_node_or_null("CanvasLayer/BattleStartButton")
	if btn != null and btn.has_signal("pressed_sign"):
		btn.pressed_sign.emit()
		print("PROBE_PERF battle_started_at_frame=%d" % _frame)
	else:
		print("PROBE_PERF_FAIL 找不到开始战斗按钮")


func _finish() -> void:
	# 先取结束时刻，再做统计（统计不计入耗时）
	var t1 := Time.get_ticks_usec()
	var frames := _frame_end - _frame_start
	var total_ms := float(t1 - _t0) / 1000.0
	var avg_ms := total_ms / float(frames)
	var ticks := _physics_ticks - _ticks0
	var nodes_end := _count_nodes(get_tree().root)
	var soldiers_end := _count_soldiers(get_tree().root)
	var player_end := _team_size("living_player_soldier_node_list")
	var enemy_end := _team_size("living_enemy_soldier_node_list")
	var battle_end := false
	if _bs != null:
		battle_end = bool(_bs.get("is_battle_end"))
	print("PROBE_PERF result tag=%s frames=%d total_ms=%.2f avg_ms=%.4f player=%d enemy=%d soldiers_end=%d nodes_end=%d" % [
		_tag, frames, total_ms, avg_ms, player_end, enemy_end, soldiers_end, nodes_end])
	print("PROBE_PERF detail tag=%s nodes_begin=%d soldiers_begin=%d player_begin=%d enemy_begin=%d battle_end=%s" % [
		_tag, _nodes_begin, _soldiers_begin, _player_begin, _enemy_begin, str(battle_end)])
	print("PROBE_PERF state tag=%s end %s" % [_tag, _battle_state()])
	print("PROBE_PERF physics tag=%s ticks_in_window=%d ticks_per_frame=%.3f physics_fps_equiv=%.2f fixed=%d battle_scene_seen_min=%d battle_scene_seen_max=%d engine_fps_min=%d engine_fps_max=%d" % [
		_tag, ticks, float(ticks) / float(frames), float(ticks) / float(frames) * float(FIXED_PHYSICS_FPS),
		FIXED_PHYSICS_FPS, _seen_min, _seen_max, _engine_fps_min, _engine_fps_max])
	get_tree().quit(0)


func _battle_state() -> String:
	# 窗口外诊断：存活人数、有攻击目标的士兵数、双方总血量、动作状态分布（用来判断是否已接战）
	if _bs == null:
		return "no_battle_scene"
	var alive := 0
	var with_target := 0
	var player_hp := 0
	var enemy_hp := 0
	var actions := {}
	for key in ["living_player_soldier_node_list", "living_enemy_soldier_node_list"]:
		var list = _bs.get(key)
		if list == null:
			continue
		var is_player: bool = key.begins_with("living_player")
		for s in list:
			if not is_instance_valid(s):
				continue
			alive += 1
			var hp := int(s.get("hp"))
			if is_player:
				player_hp += hp
			else:
				enemy_hp += hp
			var t = s.get("attack_target")
			if t != null and is_instance_valid(t):
				with_target += 1
			var a := str(s.get("action_status"))
			actions[a] = int(actions.get(a, 0)) + 1
	var keys := actions.keys()
	keys.sort()
	var parts: Array = []
	for k in keys:
		parts.append("%s=%d" % [k, int(actions[k])])
	return "alive=%d with_attack_target=%d player_hp_sum=%d enemy_hp_sum=%d action_status=[%s]" % [
		alive, with_target, player_hp, enemy_hp, ", ".join(parts)]


func _team_size(key: String) -> int:
	if _bs == null:
		return -1
	var list = _bs.get(key)
	if list == null:
		return -1
	return list.size()


func _count_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children(true):
		c += _count_nodes(ch)
	return c


func _count_soldiers(n: Node) -> int:
	var c := 1 if n is BSSoldier else 0
	for ch in n.get_children(true):
		c += _count_soldiers(ch)
	return c
