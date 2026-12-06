extends Node
# 丢帧位移探针：统计骑兵在「接近阶段」里，位移突然为 0 的物理帧有多少落在索敌帧上。
#
# 背景：BSSoldierStatusMachineMoveToEnemy / LanceMove 的 action() 在
# 「目标死亡或 counter % 60 == 0」时先索敌再 return，当帧不调用 move2。
# 这会丢一帧位移；物理帧率被调低后一帧就是几十毫秒，表现为「偶尔顿一下」。
#
# 统计所有处于 MOVE_TO_ENEMY / LANCE_MOVE 的我方骑兵，逐物理帧比较：
#   索敌帧（counter % 60 == 0）里「上一帧在走、这一帧位移为 0」的比例
#   其余帧里同样情况的比例（被队友挤住等）
# 两者的差就是索敌丢帧的贡献。
#
# 运行（无头，固定 60 帧）：
#   cd /root/workspace/rodri-5.0-remake && GODOT_SILENCE_ROOT_WARNING=1 \
#     /opt/godot/Godot_v4.3-stable_linux.arm64 --headless --fixed-fps 60 --path . res://tools/ProbeDrop.tscn

const COUNT := 60
const SOLDIER_JSON := {
	"uid": "regular_soldier_0053",
	"horse": {"uid": "horse_0001"},
	"weapon1": {"uid": "oh_lance_0016"},
}
const MAX_FRAMES := 2400
const WAIT_LIMIT := 6000
const MOVE_TO_ENEMY := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY
const LANCE_MOVE := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE
const BATTLE_MODE := BattleConstants.BATTLE_SCENE_MODE_ENUM.BATTLE_MODE

var _frame := 0
var _battle_frame := -1
var _prev_x: Dictionary = {}
var _prev_d: Dictionary = {}
var _tracked := 0
var _search_frames := 0
var _search_stops := 0
var _other_frames := 0
var _other_stops := 0
var _search_d_sum := 0.0
var _other_d_sum := 0.0
var _finished := false
var _contact_logged := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	var _stress_script = load("res://gd/game/StressTestButtons.gd")
	_stress_script.auto_start_battle = true
	_stress_script.stress_kind = "cavalry"
	TestTeamData.soldier_json_player_list = [{"soldier": SOLDIER_JSON.duplicate(true), "count": COUNT}]
	TestTeamData.soldier_json_enemy_list = [{"soldier": SOLDIER_JSON.duplicate(true), "count": COUNT}]
	TestTeamData.soldier_hero_list = []
	TestTeamData.soldier_hero_enemy_list = []
	get_tree().change_scene_to_file("res://tscn/test/TestBattleScene.tscn")
	get_tree().physics_frame.connect(_on_physics)


func _battle_scene() -> Node:
	var _tbs := get_tree().root.find_child("TestBattleScene", true, false)
	if _tbs == null:
		return null
	var _bs = _tbs.get("battle_scene_node")
	if _bs == null or not is_instance_valid(_bs):
		return null
	return _bs


func _finish(_why: String) -> void:
	if _finished:
		return
	_finished = true
	print("DROP_RESULT why=%s frames=%d tracked=%d search_frames=%d search_stops=%d other_frames=%d other_stops=%d search_d_avg=%.3f other_d_avg=%.3f" % [
		_why, _battle_frame, _tracked, _search_frames, _search_stops, _other_frames, _other_stops,
		(_search_d_sum / _search_frames) if _search_frames > 0 else 0.0,
		(_other_d_sum / _other_frames) if _other_frames > 0 else 0.0])
	get_tree().quit(0)


func _on_physics() -> void:
	if _finished:
		return
	_frame += 1
	var _bs := _battle_scene()
	if _bs == null:
		return
	if _battle_frame < 0:
		if _bs.is_ready and _bs.scene_mode == BATTLE_MODE:
			_battle_frame = 0
		elif _frame > WAIT_LIMIT:
			print("DROP_FAIL 等待开打超时")
			get_tree().quit(1)
		return
	_battle_frame += 1

	var _players: Array = _bs.living_player_soldier_node_list
	var _enemies: Array = _bs.living_enemy_soldier_node_list
	var _front_x := -INF
	var _enemy_front_x := INF
	for _s in _players:
		if _s != null and is_instance_valid(_s):
			_front_x = max(_front_x, _s.global_position.x)
	for _e in _enemies:
		if _e != null and is_instance_valid(_e):
			_enemy_front_x = min(_enemy_front_x, _e.global_position.x)
	if _front_x == -INF or _enemy_front_x == INF:
		return
	if _enemy_front_x - _front_x <= 0.0 and not _contact_logged:
		# 接战后继续统计：近战里不断有兵换目标重新追击，索敌帧样本主要来自这一段
		_contact_logged = true
		print("DROP_CONTACT frame=%d tracked=%d search_frames=%d search_stops=%d other_frames=%d other_stops=%d" % [
			_battle_frame, _tracked, _search_frames, _search_stops, _other_frames, _other_stops])

	var _seen: Dictionary = {}
	for _s in _players:
		if _s == null or not is_instance_valid(_s):
			continue
		var _st = _s.get_action_status()
		if _st != MOVE_TO_ENEMY and _st != LANCE_MOVE:
			continue
		var _id: int = _s.get_instance_id()
		_seen[_id] = true
		var _sx: float = _s.global_position.x
		var _d: float = 0.0
		if _prev_x.has(_id):
			_d = abs(_sx - float(_prev_x[_id]))
			var _pd: float = float(_prev_d[_id])
			var _stopped: bool = _pd > 0.5 and _d < 0.05
			_tracked += 1
			if CommonUtils.counter_is_true(_s.counter, 60):
				_search_frames += 1
				_search_d_sum += _d
				if _stopped:
					_search_stops += 1
			else:
				_other_frames += 1
				_other_d_sum += _d
				if _stopped:
					_other_stops += 1
		_prev_x[_id] = _sx
		_prev_d[_id] = _d
	for _id in _prev_x.keys():
		if not _seen.has(_id):
			_prev_x.erase(_id)
			_prev_d.erase(_id)

	if _battle_frame >= MAX_FRAMES:
		_finish("timeout")
