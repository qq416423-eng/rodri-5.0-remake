extends Node
# 画面比对探针：真实渲染（Xvfb + softpipe）下截图，用来对比改动前后画面是否一致。
# 会主动触发三类按需节点：指令指示线、涉水水花特效、英雄头像标记。
# 环境变量：
#   PROBE_SHOT_DIR       截图输出目录（默认 /tmp）
#   PROBE_TRIGGER        触发效果的帧号（默认 150）
#   PROBE_LAST           结束帧（默认 300）
#   PROBE_SEED           随机种子（默认 20261206）
#   PROBE_PHYSICS_REPLAY 每帧一个整数的物理帧率序列文件，按帧重放，保证可复现

const SCENE := "res://tscn/test/TestBattleScene.tscn"


class PhysicsGuard extends Node:
	var replay: PackedInt32Array = PackedInt32Array()
	var values: PackedInt32Array = PackedInt32Array()

	func _process(_delta: float) -> void:
		values.append(Engine.physics_ticks_per_second)
		if replay.size() > 0:
			var _i: int = values.size() - 1
			Engine.physics_ticks_per_second = replay[mini(_i, replay.size() - 1)]


var _frame := 0
var _battle: Node = null
var _bs: Node = null
var _guard: PhysicsGuard = null
var _soldiers: Array = []
var _shot_dir := "/tmp"
var _trigger := 150
var _last := 300
var _shot_frames: Array = []


func _ready() -> void:
	var env_seed := OS.get_environment("PROBE_SEED")
	seed(int(env_seed) if env_seed != "" else 20261206)
	var env_dir := OS.get_environment("PROBE_SHOT_DIR")
	if env_dir != "":
		_shot_dir = env_dir
	var env_trigger := OS.get_environment("PROBE_TRIGGER")
	if env_trigger != "":
		_trigger = int(env_trigger)
	var env_last := OS.get_environment("PROBE_LAST")
	if env_last != "":
		_last = int(env_last)
	_shot_frames = [_trigger + 8, _trigger + 40, _last]

	var packed := load(SCENE) as PackedScene
	if packed == null:
		print("PROBE_FAIL 无法加载 ", SCENE)
		get_tree().quit(1)
		return
	_battle = packed.instantiate()
	add_child(_battle)
	_bs = _battle.get_node_or_null("BattleScene")
	_guard = PhysicsGuard.new()
	_guard.name = "ProbeVisualPhysicsGuard"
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
	_battle.add_child(_guard)
	_battle.move_child(_guard, _bs.get_index() + 1)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 30 and _bs != null:
		var btn: Node = _bs.get_node_or_null("CanvasLayer/BattleStartButton")
		if btn != null and btn.has_signal("pressed_sign"):
			btn.pressed_sign.emit()
			print("PROBE battle_started_at_frame=", _frame)
		else:
			print("PROBE_FAIL 找不到开始战斗按钮")
	if _frame == _trigger:
		_do_trigger()
	if _frame > _trigger:
		_focus_camera()
	if _shot_frames.has(_frame):
		_fingerprint()
		_shot(_frame)
	if _frame >= _last:
		get_tree().quit(0)


func _is_soldier(n: Node) -> bool:
	return n is BSSoldier


func _collect(n: Node, out: Array) -> void:
	if _is_soldier(n):
		out.append(n)
	for ch in n.get_children(true):
		_collect(ch, out)


func _do_trigger() -> void:
	_collect(get_tree().root, _soldiers)
	print("PROBE trigger frame=%d soldiers=%d" % [_frame, _soldiers.size()])
	if _soldiers.is_empty():
		return
	# 1) 指令指示线：给第一个士兵下达带指示线的移动指令
	var _s0 = _soldiers[0]
	_s0.move_to_target(_s0.global_position + Vector2(90, -20), true, CommonConstants.COLOR_ENUM.MOVE_COLOR, CommonConstants.DIRECTION_ENUM.RIGHT)
	# 2) 涉水水花：让前两个士兵进入涉水状态
	for _i in range(mini(2, _soldiers.size())):
		_soldiers[_i].enter_shoal()


func _focus_camera() -> void:
	if _bs == null or _soldiers.is_empty():
		return
	var _cam = _bs.get("common_camera_node")
	if _cam == null or not is_instance_valid(_cam):
		return
	var _center := Vector2.ZERO
	var _n := 0
	for s in _soldiers:
		if is_instance_valid(s):
			_center += s.global_position
			_n += 1
	if _n == 0:
		return
	_cam.position = _center / _n
	_cam.zoom = Vector2(2.5, 2.5)


func _fingerprint() -> void:
	var _i := 0
	for s in _soldiers:
		if not is_instance_valid(s):
			continue
		print("PROBE frame=%d soldier[%d] hp=%d pos=%d,%d" % [_frame, _i, s.hp, int(s.global_position.x), int(s.global_position.y)])
		_i += 1


func _shot(_f: int) -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null:
		print("PROBE_SHOT_FAIL frame=", _f)
		return
	var path := "%s/shot_%04d.png" % [_shot_dir, _f]
	img.save_png(path)
	print("PROBE_SHOT_SAVED ", path, " ", img.get_width(), "x", img.get_height())
