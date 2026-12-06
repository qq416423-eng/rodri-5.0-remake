extends Node
# 人物节点统计探针（作为普通场景运行，自动加载单例已注册）。
# 用法：
#   godot --headless --fixed-fps 60 --path <项目> res://tools/Probe.tscn
# 环境变量：
#   PROBE_CHECKS   逗号分隔的检查点帧号，默认 60,300,600,900
#   PROBE_START    第几帧点击「开始战斗」，默认 30；0 表示不点
#   PROBE_SEED     随机种子，默认 20261206；0 表示不固定
#   PROBE_DUMP     非空时打印一个士兵的完整节点树
#   PROBE_DEBUG    非空时打印调试信息
#   PROBE_SHOT     非空时在最后一个检查点保存视口截图（需要真实渲染，不能 --headless）

const SCENE := "res://tscn/test/TestBattleScene.tscn"
# 物理帧率守卫：
#   BattleScene._update_dynamic_physics_fps() 会按实测渲染帧率改 Engine.physics_ticks_per_second，
#   机器一忙，物理步数就变，同一份代码两次运行的结果会不同。
#   - PROBE_PHYSICS_RECORD 指向文件：守卫每帧录下当前物理帧率（录制时用基线代码在空闲机器上跑）。
#   - PROBE_PHYSICS_REPLAY 指向文件：守卫每帧把物理帧率设成文件里对应帧的值，
#     于是无论机器负载如何，物理步数都与录制时完全一致，指纹可复现。
#   两个都不设时守卫不干预（保持工程原行为）。
class PhysicsGuard extends Node:
	var replay: PackedInt32Array = PackedInt32Array()
	var record_path: String = ""
	var values: PackedInt32Array = PackedInt32Array()

	func _process(_delta: float) -> void:
		values.append(Engine.physics_ticks_per_second)
		if replay.size() > 0:
			var _i: int = values.size() - 1
			Engine.physics_ticks_per_second = replay[mini(_i, replay.size() - 1)]

	func flush() -> void:
		if record_path == "":
			return
		var _f: FileAccess = FileAccess.open(record_path, FileAccess.WRITE)
		if _f == null:
			return
		for _v in values:
			_f.store_line(str(_v))
		_f.close()

var _frame := 0
var _checks: Array = []
var _last := 0
var _start := 30
var _battle: Node = null
var _bs: Node = null
var _guard: PhysicsGuard = null


func _ready() -> void:
	var raw := OS.get_environment("PROBE_CHECKS")
	if raw == "":
		raw = "60,300,600,900"
	for part in raw.split(","):
		if part.strip_edges() != "":
			_checks.append(int(part.strip_edges()))
	_last = _checks[_checks.size() - 1]
	var env_start := OS.get_environment("PROBE_START")
	_start = int(env_start) if env_start != "" else 30
	var env_seed := OS.get_environment("PROBE_SEED")
	var sd := int(env_seed) if env_seed != "" else 20261206
	if sd != 0:
		seed(sd)
	# 场景化验证：PROBE_TEAM=firearm 时改用火器兵对射（双方都有火器兵，会阵亡），其余流程不变
	if OS.get_environment("PROBE_TEAM") == "firearm":
		TestTeamData.soldier_json_player_list = [
			{"soldier": {"uid": "wild_soldier_0034"}, "count": 5},
		]
		TestTeamData.soldier_json_enemy_list = [
			{"soldier": {"uid": "wild_soldier_0034"}, "count": 3},
			{"soldier": {"uid": "wild_soldier_0003"}, "count": 3},
		]
	var packed := load(SCENE) as PackedScene
	if packed == null:
		print("PROBE_FAIL 无法加载 ", SCENE)
		get_tree().quit(1)
		return
	_battle = packed.instantiate()
	add_child(_battle)
	_bs = _battle.get_node_or_null("BattleScene")
	# 物理帧率守卫：作为同级节点放在 BattleScene 之后，再把 process_priority 调大，双保险保证最后执行
	_guard = PhysicsGuard.new()
	_guard.name = "ProbePhysicsGuard"
	_guard.process_priority = 1000
	var _replay_path: String = OS.get_environment("PROBE_PHYSICS_REPLAY")
	if _replay_path != "" and FileAccess.file_exists(_replay_path):
		var _rf: FileAccess = FileAccess.open(_replay_path, FileAccess.READ)
		if _rf != null:
			while not _rf.eof_reached():
				var _line: String = _rf.get_line().strip_edges()
				if _line != "":
					_guard.replay.append(int(_line))
			_rf.close()
	_guard.record_path = OS.get_environment("PROBE_PHYSICS_RECORD")
	_battle.add_child(_guard)
	_battle.move_child(_guard, _bs.get_index() + 1)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == _start and _bs != null:
		var btn: Node = _bs.get_node_or_null("CanvasLayer/BattleStartButton")
		if btn != null and btn.has_signal("pressed_sign"):
			btn.pressed_sign.emit()
			print("PROBE battle_started_at_frame=", _frame)
		else:
			print("PROBE_FAIL 找不到开始战斗按钮")
	if _checks.has(_frame):
		_report()
		var shot := OS.get_environment("PROBE_SHOT")
		if shot != "" and _frame == _last:
			var img := get_viewport().get_texture().get_image()
			if img != null:
				img.save_png(shot)
				print("PROBE_SHOT_SAVED ", shot, " ", img.get_width(), "x", img.get_height())
	if _frame >= _last:
		_guard.flush()
		get_tree().quit(0)


func _is_soldier(n: Node) -> bool:
	return n is BSSoldier


func _collect(n: Node, out: Array) -> void:
	if _is_soldier(n):
		out.append(n)
	for ch in n.get_children(true):
		_collect(ch, out)


func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children(true):
		c += _count(ch)
	return c


func _by_class(n: Node, acc: Dictionary) -> void:
	var key: String = n.get_class()
	var s: Script = n.get_script()
	if s != null and s.resource_path != "":
		key += " <" + s.resource_path.get_file() + ">"
	acc[key] = int(acc.get(key, 0)) + 1
	for ch in n.get_children(true):
		_by_class(ch, acc)


func _dump(n: Node, depth: int, lines: Array) -> void:
	if lines.size() >= 400:
		return
	var s: Script = n.get_script()
	var tail := ""
	if s != null and s.resource_path != "":
		tail = " <" + s.resource_path.get_file() + ">"
	var extra := ""
	if n is CanvasItem:
		extra = " vis=%s z=%d" % [str(n.visible), n.z_index]
	lines.append("  ".repeat(depth) + n.name + " [" + n.get_class() + "]" + tail + extra)
	for ch in n.get_children(true):
		_dump(ch, depth + 1, lines)


func _script_hist(n: Node, acc: Dictionary) -> void:
	var s: Script = n.get_script()
	if s != null and s.resource_path != "":
		acc[s.resource_path] = int(acc.get(s.resource_path, 0)) + 1
	for ch in n.get_children(true):
		_script_hist(ch, acc)


func _debug() -> void:
	var hist := {}
	_script_hist(get_tree().root, hist)
	var keys := hist.keys()
	keys.sort_custom(func(a, b): return int(hist[a]) > int(hist[b]))
	var parts: Array = []
	for i in range(mini(keys.size(), 12)):
		parts.append("%s=%d" % [keys[i], int(hist[keys[i]])])
	print("PROBE_DEBUG script_hist ", ", ".join(parts))


func _fingerprint(soldiers: Array) -> void:
	if _bs == null:
		return
	print("PROBE battle is_ready=%s living_player=%d living_enemy=%d" % [
		str(_bs.is_ready), _bs.living_player_soldier_node_list.size(), _bs.living_enemy_soldier_node_list.size()])
	var i := 0
	for s in soldiers:
		if not is_instance_valid(s):
			continue
		var st := "?"
		var sm = s.status_machine_node
		if sm != null and sm.current_status_machine_node != null:
			var sc: Script = sm.current_status_machine_node.get_script()
			st = sc.resource_path.get_file().replace("BSSoldierStatusMachine", "").replace(".gd", "")
		print("PROBE soldier[%d] hp=%d living=%s action=%s state=%s pos=%d,%d" % [
			i, s.hp, str(s.living_status), str(s.action_status), st,
			int(s.global_position.x), int(s.global_position.y)])
		i += 1


func _report() -> void:
	var soldiers: Array = []
	_collect(get_tree().root, soldiers)
	var whole := _count(get_tree().root)
	print("PROBE frame=%d soldiers=%d whole_tree_nodes=%d" % [_frame, soldiers.size(), whole])
	if OS.get_environment("PROBE_DEBUG") != "":
		_debug()
	_fingerprint(soldiers)
	if soldiers.is_empty():
		return
	var total := 0
	var minc := 999999
	var maxc := 0
	var acc := {}
	for s in soldiers:
		var c := _count(s)
		total += c
		minc = mini(minc, c)
		maxc = maxi(maxc, c)
		_by_class(s, acc)
	print("PROBE soldier_nodes min=%d max=%d avg=%.2f total=%d" % [minc, maxc, float(total) / soldiers.size(), total])
	var keys := acc.keys()
	keys.sort()
	var parts: Array = []
	for k in keys:
		parts.append("%s=%d" % [k, int(acc[k])])
	print("PROBE by_class ", ", ".join(parts))
	if OS.get_environment("PROBE_DUMP") != "":
		var lines: Array = []
		_dump(soldiers[0], 0, lines)
		print("PROBE_DUMP_BEGIN")
		for l in lines:
			print(l)
		print("PROBE_DUMP_END")
