extends Node
# 交战集中度探针：统计双方接战后的阵型紧凑程度，分两个阶段汇总。
#
# 指标（我方单独统计 + 双方合并）：
#   rg     回转半径 = sqrt(平均(|p - 质心|²))，整体越集中越小
#   nn     士兵到最近队友的平均距离
#   ystd   纵向（战线宽度）标准差
#   xstd   横向（纵深）标准差
#   dE     士兵到最近敌人的平均距离（封顶 400），越小说明咬得越紧
#   eng    处于 ATTACK / MOVE_TO_ENEMY / LANCE_MOVE 的比例
#   tgt    被选中的不同攻击目标数 / 敌方存活数（越低说明越扎堆打同一个人）
#   rgB    双方全体的回转半径（整场战斗的紧凑度）
#
# 阶段：A = 接战后 0~600 帧（真正的交战期），B = 600~1200 帧（追击期）。
#
# 运行（无头，固定 60 帧）：
#   cd /root/workspace/rodri-5.0-remake && GODOT_SILENCE_ROOT_WARNING=1 \
#     SPREAD_KIND=infantry SPREAD_COUNT=60 SPREAD_SEED=1 \
#     /opt/godot/Godot_v4.3-stable_linux.arm64 --headless --fixed-fps 60 --path . res://tools/ProbeSpread.tscn

const MAX_FRAMES_DEFAULT := 1200
const PHASE_SPLIT := 600
const SAMPLE_EVERY := 60
const WAIT_LIMIT := 6000
const BATTLE_MODE := BattleConstants.BATTLE_SCENE_MODE_ENUM.BATTLE_MODE
const ATTACK := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.ATTACK
const MOVE_TO_ENEMY := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY
const LANCE_MOVE := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE
const FLEE := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.FLEE
const KEYS := ["rg", "nn", "ystd", "xstd", "dE", "eng", "tgt", "rgB", "alive"]

var _kind := "infantry"
var _count := 60
var _max_frames := MAX_FRAMES_DEFAULT
var _frame := 0
var _battle_frame := -1
var _finished := false
var _contact_frame := -1
var _sums_a := {}
var _sums_b := {}
var _n_a := 0
var _n_b := 0
var _trace := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kind = OS.get_environment("SPREAD_KIND")
	if _kind == "":
		_kind = "infantry"
	var _c := OS.get_environment("SPREAD_COUNT")
	if _c != "":
		_count = int(_c)
	var _f := OS.get_environment("SPREAD_FRAMES")
	if _f != "":
		_max_frames = int(_f)
	var _seed := OS.get_environment("SPREAD_SEED")
	if _seed != "":
		seed(int(_seed))
	_trace = OS.get_environment("SPREAD_TRACE") != ""
	get_tree().current_scene = null
	var _stress_script = load("res://gd/game/StressTestButtons.gd")
	_stress_script.auto_start_battle = true
	var _soldier: Dictionary = {"uid": "regular_soldier_0054", "weapon1": {"uid": "oh_sword_0026"}, "weapon2": {"uid": "oh_shield_0016"}}
	if _kind == "cavalry":
		_soldier = {"uid": "regular_soldier_0053", "horse": {"uid": "horse_0001"}, "weapon1": {"uid": "oh_lance_0016"}}
	elif _kind == "archer":
		_soldier = {"uid": "regular_soldier_0013", "weapon1": {"uid": "th_bow_0001"}}
	TestTeamData.soldier_json_player_list = [{"soldier": _soldier.duplicate(true), "count": _count}]
	TestTeamData.soldier_json_enemy_list = [{"soldier": _soldier.duplicate(true), "count": _count}]
	TestTeamData.soldier_hero_list = []
	TestTeamData.soldier_hero_enemy_list = []
	print("SPREAD start kind=%s count=%d frames=%d" % [_kind, _count, _max_frames])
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


func _fmt(_sums: Dictionary, _n: int) -> String:
	if _n <= 0:
		return "n=0"
	var _parts: Array = []
	for _key in KEYS:
		_parts.append("%s=%.1f" % [_key, float(_sums.get(_key, 0.0)) / _n])
	return "n=%d %s" % [_n, " ".join(_parts)]


func _finish(_why: String) -> void:
	if _finished:
		return
	_finished = true
	print("SPREAD_AVG why=%s kind=%s count=%d contact=%d A[%s] B[%s]" % [
		_why, _kind, _count, _contact_frame, _fmt(_sums_a, _n_a), _fmt(_sums_b, _n_b)])
	get_tree().quit(0)


func _nearest_enemy_distance(_s, _enemy_list: Array) -> float:
	var _best := 160000.0
	for _e in _enemy_list:
		var _dd: float = _s.global_position.distance_squared_to(_e.global_position)
		if _dd < _best:
			_best = _dd
	return min(400.0, sqrt(_best))


func _team_stats(_list: Array, _enemy_list: Array) -> Dictionary:
	var _n: int = _list.size()
	if _n == 0:
		return {}
	var _cx := 0.0
	var _cy := 0.0
	for _s in _list:
		_cx += _s.global_position.x
		_cy += _s.global_position.y
	_cx /= _n
	_cy /= _n
	var _d2 := 0.0
	var _sy := 0.0
	var _sx := 0.0
	var _nn_sum := 0.0
	var _de_sum := 0.0
	var _eng := 0
	var _targets := {}
	var _state_counts := {}
	var _dt_sum := 0.0
	var _dt_n := 0
	var _flee_tgt := 0
	for _s in _list:
		var _px: float = _s.global_position.x
		var _py: float = _s.global_position.y
		_d2 += (_px - _cx) * (_px - _cx) + (_py - _cy) * (_py - _cy)
		_sy += (_py - _cy) * (_py - _cy)
		_sx += (_px - _cx) * (_px - _cx)
		var _best := INF
		for _o in _list:
			if _o == _s:
				continue
			var _dd: float = _s.global_position.distance_squared_to(_o.global_position)
			if _dd < _best:
				_best = _dd
		_nn_sum += sqrt(_best) if _best < INF else 0.0
		_de_sum += _nearest_enemy_distance(_s, _enemy_list)
		var _st = _s.get_action_status()
		_state_counts[_st] = int(_state_counts.get(_st, 0)) + 1
		if _st == ATTACK or _st == MOVE_TO_ENEMY or _st == LANCE_MOVE:
			var _t2 = _s.get("attack_target")
			if _t2 != null and is_instance_valid(_t2):
				_dt_sum += _s.global_position.distance_to(_t2.global_position)
				_dt_n += 1
				if _t2.has_method("get_action_status") and _t2.get_action_status() == FLEE:
					_flee_tgt += 1
		if _st == ATTACK or _st == MOVE_TO_ENEMY or _st == LANCE_MOVE:
			_eng += 1
		var _t = _s.get("attack_target")
		if _t != null and is_instance_valid(_t):
			_targets[_t.get_instance_id()] = true
	return {
		"alive": float(_n),
		"rg": sqrt(_d2 / _n),
		"nn": _nn_sum / _n,
		"ystd": sqrt(_sy / _n),
		"xstd": sqrt(_sx / _n),
		"dE": _de_sum / _n,
		"eng": float(_eng) / _n,
		"tgt": float(_targets.size()) / max(1.0, float(_enemy_list.size())),
		"states": _state_counts,
		"dt": _dt_sum / _dt_n if _dt_n > 0 else 0.0,
		"flee_tgt": float(_flee_tgt),
	}


func _union_rg(_a: Array, _b: Array) -> float:
	var _n: int = _a.size() + _b.size()
	if _n == 0:
		return 0.0
	var _cx := 0.0
	var _cy := 0.0
	for _s in _a:
		_cx += _s.global_position.x
		_cy += _s.global_position.y
	for _s in _b:
		_cx += _s.global_position.x
		_cy += _s.global_position.y
	_cx /= _n
	_cy /= _n
	var _d2 := 0.0
	for _s in _a:
		_d2 += _s.global_position.distance_squared_to(Vector2(_cx, _cy))
	for _s in _b:
		_d2 += _s.global_position.distance_squared_to(Vector2(_cx, _cy))
	return sqrt(_d2 / _n)


func _any_attacking(_list: Array) -> bool:
	for _s in _list:
		if _s.get_action_status() == ATTACK:
			return true
	return false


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
			print("SPREAD battle_start frame=%d" % _frame)
		elif _frame > WAIT_LIMIT:
			print("SPREAD_FAIL 等待开打超时")
			get_tree().quit(1)
		return
	_battle_frame += 1

	var _players: Array = _bs.living_player_soldier_node_list
	var _enemies: Array = _bs.living_enemy_soldier_node_list
	if _players.is_empty() or _enemies.is_empty():
		_finish("one_side_empty")
		return
	if _contact_frame < 0:
		var _front := -INF
		var _enemy_front := INF
		for _s in _players:
			_front = max(_front, _s.global_position.x)
		for _e in _enemies:
			_enemy_front = min(_enemy_front, _e.global_position.x)
		if _enemy_front - _front <= 0.0 or _any_attacking(_players) or _any_attacking(_enemies):
			_contact_frame = _battle_frame
			print("SPREAD contact frame=%d" % _battle_frame)
		return

	var _since: int = _battle_frame - _contact_frame
	if _since > 0 and _since % SAMPLE_EVERY == 0:
		var _p := _team_stats(_players, _enemies)
		if _p.is_empty():
			_finish("one_side_empty")
			return
		_p["rgB"] = _union_rg(_players, _enemies)
		var _sums: Dictionary = _sums_a if _since < PHASE_SPLIT else _sums_b
		for _key in KEYS:
			_sums[_key] = float(_sums.get(_key, 0.0)) + float(_p[_key])
		if _trace:
			var _names := ""
			for _name in BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.keys():
				var _cnt: int = int(_p["states"].get(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM[_name], 0))
				if _cnt > 0:
					_names += "%s:%d " % [_name, _cnt]
			print("SPREAD t=%d n=%d rg=%.1f nn=%.1f ystd=%.1f xstd=%.1f dE=%.1f eng=%.2f tgt=%.2f rgB=%.1f dt=%.0f ft=%d | %s" % [
				_since, int(_p["alive"]), _p["rg"], _p["nn"], _p["ystd"], _p["xstd"], _p["dE"], _p["eng"], _p["tgt"], _p["rgB"], _p["dt"], int(_p["flee_tgt"]), _names.strip_edges()])
		if _since < PHASE_SPLIT:
			_n_a += 1
		else:
			_n_b += 1

	if _battle_frame >= _max_frames:
		_finish("timeout")
