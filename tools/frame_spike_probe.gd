extends Node
# 帧耗时尖峰探针：走真实压力测试入口（与 tools/test_stress_button.gd 的 STRESS_DIRECT 同一路径），
# 逐帧记录帧间隔（Time.get_ticks_usec），找出「士兵/骑兵走路或冲锋时偶尔停顿几十毫秒」的尖峰落在哪。
#
# 运行（无头，固定 60 帧；固定帧率下引擎不按真实时间等待，帧间隔就是实际计算耗时）：
#   cd /root/workspace/rodri-5.0-remake && GODOT_SILENCE_ROOT_WARNING=1 \
#     /opt/godot/Godot_v4.3-stable_linux.arm64 --headless --fixed-fps 60 --path . res://tools/FrameSpikeProbe.tscn
# 去掉 --fixed-fps 就是真实时间步进（慢帧会让下一帧补跑多个物理步），用来对照。
#
# 环境变量：
#   SPIKE_WHICH        cavalry（默认）或 archer
#   SPIKE_COUNT        每方人数，默认 150
#   SPIKE_FRAMES       最多录多少帧，默认 2400
#   SPIKE_BUDGET_SEC   录制阶段真实时间预算（秒），默认 200，到点提前出报告
#   SPIKE_TOTAL_SEC    整个进程的真实时间上限（秒），默认 260，到点直接退出
#   SPIKE_WAIT_LIMIT   等战斗场景出现的最多帧数，默认 6000
#   SPIKE_FULL         1=每帧遍历士兵统计状态分布（默认）；0=只记引擎计数器，帧耗时最干净
#   SPIKE_PIN_PHYS     1=每帧把物理帧率钉回 60（默认）；0=保持游戏自己的动态物理帧率
#   SPIKE_TOP          打印最大的几个尖峰，默认 10
#   SPIKE_AROUND       每个尖峰前后打印几帧，默认 2
#   SPIKE_CSV          非空时把逐帧记录写成 CSV
#   SPIKE_TAG          标签，原样打印
#
# 只读工程：不改任何游戏代码。逐帧统计用的是引擎计数器 + 士兵公开属性，不触发任何逻辑。

const TEST_BATTLE_SCENE := "res://tscn/test/TestBattleScene.tscn"
const CAVALRY_JSON := {
	"uid": "regular_soldier_0053",
	"horse": {"uid": "horse_0001"},
	"weapon1": {"uid": "oh_lance_0016"},
}
const ARCHER_JSON := {
	"uid": "regular_soldier_0013",
	"weapon1": {"uid": "th_bow_0001"},
}
const ACT_MOVE := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE
const ACT_MOVE_TO_ENEMY := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY
const ACT_ATTACK := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.ATTACK
const ACT_LANCE_MOVE := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE


class PhysicsGuard extends Node:
	# 后置节点：每帧在 BattleScene._process 之后把物理帧率钉回 60。
	# 无头 + 固定帧率下 Engine.get_frames_per_second() 严重偏低（引擎按真实时间一秒才刷新一次，
	# 而这里帧跑得比真实时间快），BattleScene 的动态物理帧率会把物理压到 15~25，
	# 和「能稳住 60 帧的手机」不是一回事；SPIKE_PIN_PHYS=1 时用这个节点还原成 60。
	var fixed_fps := 60

	func _process(_delta: float) -> void:
		Engine.physics_ticks_per_second = fixed_fps


var _which := "cavalry"
var _count := 150
var _frames := 2400
var _budget_sec := 200.0
var _total_sec := 260.0
var _wait_limit := 6000
var _full := true
var _pin := true
var _top := 10
var _around := 2
var _csv := ""
var _tag := ""

var _frame := 0
var _phase := 0
var _start_usec := 0
var _rec_start_usec := 0
var _last_usec := 0
var _bs_cache: Node = null
var _prev_phys_fps := 0
var _prev_phys_frames := 0
var _prev_hist := {}
var _status_name_cache := {}
var _sample_usec := 0
var _hp_init := -1
var _tip_was_visible := false
var _guard: PhysicsGuard = null

# 事件首次出现的录制序号（-1 = 未出现）
var _ev_scene := -1
var _ev_press := -1
var _ev_move := -1
var _ev_lance := -1
var _ev_attack := -1
var _ev_contact := -1
var _ev_damage := -1
var _ev_flyer := -1
var _ev_steps2 := -1
var _ev_end := -1
var _events: Array = []

# 逐帧记录（下标 = 录制序号）
var _r_ms: Array = []
var _r_fps: Array = []
var _r_steps: Array = []
var _r_alive: Array = []
var _r_hp: Array = []
var _r_atk: Array = []
var _r_lance: Array = []
var _r_attack: Array = []
var _r_move: Array = []
var _r_flyer: Array = []
var _r_switch: Array = []
var _r_nodes: Array = []
var _r_pairs: Array = []
var _r_phys_ms: Array = []
var _r_proc_ms: Array = []

var _thr_battle := 0.0
var _battle_from := 0


func _env_int(_key: String, _default: int) -> int:
	var _raw := OS.get_environment(_key).strip_edges()
	if _raw == "":
		return _default
	return int(_raw)


func _env_float(_key: String, _default: float) -> float:
	var _raw := OS.get_environment(_key).strip_edges()
	if _raw == "":
		return _default
	return float(_raw)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_which = OS.get_environment("SPIKE_WHICH").strip_edges()
	if _which == "":
		_which = "cavalry"
	_count = _env_int("SPIKE_COUNT", 150)
	_frames = _env_int("SPIKE_FRAMES", 2400)
	_budget_sec = _env_float("SPIKE_BUDGET_SEC", 200.0)
	_total_sec = _env_float("SPIKE_TOTAL_SEC", 260.0)
	_wait_limit = _env_int("SPIKE_WAIT_LIMIT", 6000)
	_full = _env_int("SPIKE_FULL", 1) != 0
	_pin = _env_int("SPIKE_PIN_PHYS", 1) != 0
	_top = _env_int("SPIKE_TOP", 10)
	_around = _env_int("SPIKE_AROUND", 2)
	_csv = OS.get_environment("SPIKE_CSV").strip_edges()
	_tag = OS.get_environment("SPIKE_TAG").strip_edges()

	# 直接切场景：先把「当前场景」清空，避免切场景时把本探针节点自己释放掉
	get_tree().current_scene = null
	var _stress_script = load("res://gd/game/StressTestButtons.gd")
	_stress_script.auto_start_battle = true
	_stress_script.stress_kind = _which
	var _json: Dictionary = CAVALRY_JSON if _which == "cavalry" else ARCHER_JSON
	TestTeamData.soldier_json_player_list = [{"soldier": _json.duplicate(true), "count": _count}]
	TestTeamData.soldier_json_enemy_list = [{"soldier": _json.duplicate(true), "count": _count}]
	TestTeamData.soldier_hero_list = []
	TestTeamData.soldier_hero_enemy_list = []

	get_tree().process_frame.connect(_on_frame)
	_start_usec = Time.get_ticks_usec()
	_last_usec = _start_usec
	_prev_phys_fps = Engine.physics_ticks_per_second
	_prev_phys_frames = Engine.get_physics_frames()
	print("SPIKE config tag=%s which=%s count=%d frames=%d budget_sec=%.0f full=%s pin_phys=%s phys_fps_at_start=%d" % [
		_tag, _which, _count, _frames, _budget_sec, str(_full), str(_pin), _prev_phys_fps])
	get_tree().change_scene_to_file(TEST_BATTLE_SCENE)


func _get_bs() -> Node:
	if _bs_cache != null and is_instance_valid(_bs_cache):
		return _bs_cache
	var _tbs := get_tree().root.find_child("TestBattleScene", true, false)
	if _tbs == null:
		return null
	var _bs = _tbs.get("battle_scene_node")
	if _bs == null or not is_instance_valid(_bs):
		return null
	_bs_cache = _bs
	return _bs


func _add_guard() -> void:
	var _tbs := get_tree().root.find_child("TestBattleScene", true, false)
	var _bs: Node = _get_bs()
	if _tbs == null or _bs == null:
		return
	_guard = PhysicsGuard.new()
	_guard.name = "SpikePhysicsGuard"
	_guard.process_priority = 1000
	_tbs.add_child(_guard)
	_tbs.move_child(_guard, _bs.get_index() + 1)
	Engine.physics_ticks_per_second = 60
	print("SPIKE physics_pinned_to=60")


func _add_event(_idx: int, _text: String) -> void:
	_events.append([_idx, _text])
	print("SPIKE event rec=%d %s" % [_idx, _text])


func _on_frame() -> void:
	_frame += 1
	var _now := Time.get_ticks_usec()
	var _dt_ms := float(_now - _last_usec) / 1000.0
	_last_usec = _now
	var _elapsed := float(_now - _start_usec) / 1000000.0
	if _elapsed > _total_sec:
		print("SPIKE_FAIL 总时间超限 sec=%.1f frame=%d recorded=%d" % [_elapsed, _frame, _r_ms.size()])
		if _r_ms.size() >= 20:
			_finish()
		else:
			get_tree().quit(2)
		return
	if _phase == 0:
		if _get_bs() != null:
			_phase = 1
			_rec_start_usec = _now
			if _pin:
				_add_guard()
			print("SPIKE scene_ready frame=%d sec=%.2f" % [_frame, _elapsed])
		elif _frame > _wait_limit:
			print("SPIKE_FAIL 战斗场景一直没出现 frame=%d" % _frame)
			get_tree().quit(1)
			return
	elif _phase == 1:
		_record(_dt_ms)
		var _rec_sec := float(_now - _rec_start_usec) / 1000000.0
		if _r_ms.size() >= _frames or _rec_sec >= _budget_sec:
			_finish()


func _record(_dt_ms: float) -> void:
	var _idx: int = _r_ms.size()
	var _bs: Node = _get_bs()
	var _fps: int = Engine.physics_ticks_per_second
	var _pf: int = Engine.get_physics_frames()
	var _steps: int = _pf - _prev_phys_frames
	_prev_phys_frames = _pf
	if _fps != _prev_phys_fps:
		_add_event(_idx, "phys_fps %d->%d" % [_prev_phys_fps, _fps])
		_prev_phys_fps = _fps

	var _alive := 0
	var _hp := 0
	var _atk := 0
	var _lance := 0
	var _attack := 0
	var _move := 0
	var _flyer := 0
	var _switch := 0
	if _bs != null:
		if _ev_scene < 0:
			_ev_scene = _idx
			_add_event(_idx, "scene_created")
		if _ev_press < 0:
			var _ap = _bs.get("animation_player_node")
			if _ap != null and _ap.is_playing() and str(_ap.current_animation) == "formation_tip_hide":
				_ev_press = _idx
				_add_event(_idx, "start_pressed")
			else:
				var _tip = _bs.get("tip_node")
				if _tip != null:
					if _tip.is_visible_in_tree():
						_tip_was_visible = true
					elif _tip_was_visible:
						_ev_press = _idx
						_add_event(_idx, "start_pressed(tip_hidden)")
		if _full:
			var _t0 := Time.get_ticks_usec()
			var _hist := {}
			for _list in [_bs.living_player_soldier_node_list, _bs.living_enemy_soldier_node_list]:
				for _s in _list:
					if not is_instance_valid(_s):
						continue
					_alive += 1
					_hp += int(_s.hp)
					var _sm = _s.status_machine_node
					var _cur = _sm.current_status_machine_node if _sm != null else null
					var _st := "?"
					if _cur != null and is_instance_valid(_cur):
						var _sid := _cur.get_instance_id()
						if _status_name_cache.has(_sid):
							_st = _status_name_cache[_sid]
						else:
							var _sc: Script = _cur.get_script()
							_st = _sc.resource_path.get_file() if _sc != null else "?"
							_status_name_cache[_sid] = _st
					_hist[_st] = int(_hist.get(_st, 0)) + 1
					var _t = _s.attack_target
					if _t != null and is_instance_valid(_t):
						_atk += 1
			for _k in _hist.keys():
				_switch += absi(int(_hist[_k]) - int(_prev_hist.get(_k, 0)))
			for _k in _prev_hist.keys():
				if not _hist.has(_k):
					_switch += int(_prev_hist[_k])
			_prev_hist = _hist
			for _k in _hist.keys():
				var _nm := str(_k)
				var _c := int(_hist[_k])
				if _nm.contains("LanceMove"):
					_lance += _c
				elif _nm.contains("Attack"):
					_attack += _c
				elif _nm.contains("Move"):
					_move += _c
			_sample_usec += Time.get_ticks_usec() - _t0
		else:
			_alive = _bs.living_player_soldier_node_list.size() + _bs.living_enemy_soldier_node_list.size()
		var _fr = _bs.get("flyer_root_node")
		if _fr != null:
			_flyer = _fr.get_child_count()

	if _move + _lance + _attack > 0 and _ev_move < 0:
		_ev_move = _idx
		_add_event(_idx, "first_moving_soldier")
	if _lance > 0 and _ev_lance < 0:
		_ev_lance = _idx
		_add_event(_idx, "first_LANCE_MOVE")
	if _attack > 0 and _ev_attack < 0:
		_ev_attack = _idx
		_add_event(_idx, "first_ATTACK")
	if _atk > 0 and _ev_contact < 0:
		_ev_contact = _idx
		_add_event(_idx, "first_attack_target")
	if _hp > 0:
		if _hp_init < 0:
			_hp_init = _hp
		elif _hp < _hp_init and _ev_damage < 0:
			_ev_damage = _idx
			_add_event(_idx, "first_damage hp %d->%d" % [_hp_init, _hp])
	if _flyer > 0 and _ev_flyer < 0:
		_ev_flyer = _idx
		_add_event(_idx, "first_flyer")
	if _steps >= 2 and _ev_steps2 < 0:
		_ev_steps2 = _idx
		_add_event(_idx, "first_physics_steps>=2")
	if _bs != null and bool(_bs.get("is_battle_end")) and _ev_end < 0:
		_ev_end = _idx
		_add_event(_idx, "battle_end")

	_r_ms.append(_dt_ms)
	_r_fps.append(_fps)
	_r_steps.append(_steps)
	_r_alive.append(_alive)
	_r_hp.append(_hp)
	_r_atk.append(_atk)
	_r_lance.append(_lance)
	_r_attack.append(_attack)
	_r_move.append(_move)
	_r_flyer.append(_flyer)
	_r_switch.append(_switch)
	_r_nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	_r_pairs.append(int(Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)))
	_r_phys_ms.append(float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
	_r_proc_ms.append(float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0)


func _line(_i: int) -> String:
	return "rec=%d ms=%.2f phys_fps=%d steps=%d alive=%d lance=%d attack=%d move=%d atk_target=%d flyer=%d switch=%d nodes=%d pairs=%d phys_ms=%.2f proc_ms=%.2f hp=%d" % [
		_i, float(_r_ms[_i]), int(_r_fps[_i]), int(_r_steps[_i]), int(_r_alive[_i]),
		int(_r_lance[_i]), int(_r_attack[_i]), int(_r_move[_i]), int(_r_atk[_i]), int(_r_flyer[_i]),
		int(_r_switch[_i]), int(_r_nodes[_i]), int(_r_pairs[_i]),
		float(_r_phys_ms[_i]), float(_r_proc_ms[_i]), int(_r_hp[_i])]


func _stats(_label: String, _a: int, _b: int, _verbose: bool, _brief: bool = false) -> void:
	var _n := _b - _a
	if _n < 20:
		print("SPIKE stat %s tag=%s 样本不足 n=%d" % [_label, _tag, _n])
		return
	var _sorted: Array = []
	var _sum := 0.0
	for _i in range(_a, _b):
		_sorted.append(float(_r_ms[_i]))
		_sum += float(_r_ms[_i])
	_sorted.sort()
	var _p50 := float(_sorted[int(_n * 0.50)])
	var _p95 := float(_sorted[mini(_n - 1, int(_n * 0.95))])
	var _p99 := float(_sorted[mini(_n - 1, int(_n * 0.99))])
	var _max := float(_sorted[_n - 1])
	var _mean := _sum / float(_n)
	var _thr := _p50 * 1.5
	var _over: Array = []
	var _over_ms := 0.0
	for _i in range(_a, _b):
		if float(_r_ms[_i]) > _thr:
			_over.append(_i)
			_over_ms += float(_r_ms[_i])
	print("SPIKE stat %s tag=%s from=%d to=%d n=%d p50=%.2f p95=%.2f p99=%.2f max=%.2f mean=%.2f thr15=%.2f" % [
		_label, _tag, _a, _b - 1, _n, _p50, _p95, _p99, _max, _mean, _thr])
	print("SPIKE over15 %s tag=%s count=%d ratio=%.2f%% sum_ms=%.1f" % [
		_label, _tag, _over.size(), float(_over.size()) / float(_n) * 100.0, _over_ms])
	if _label == "battle" or _label == "fight":
		_thr_battle = _thr
		_battle_from = _a
	if _brief:
		return

	# 分段：每段看平均/最大/超阈值数，定位尖峰集中在哪个阶段
	var _bin := maxi(100, int(_n / 40))
	var _b0 := _a
	while _b0 < _b:
		var _b1 := mini(_b, _b0 + _bin)
		var _s := 0.0
		var _m := 0.0
		var _o := 0
		for _i in range(_b0, _b1):
			_s += float(_r_ms[_i])
			if float(_r_ms[_i]) > _m:
				_m = float(_r_ms[_i])
			if float(_r_ms[_i]) > _thr:
				_o += 1
		var _mid := int((_b0 + _b1) / 2)
		print("SPIKE bin %s rec=%d-%d avg=%.2f max=%.2f over15=%d alive=%d lance=%d attack=%d atk_target=%d flyer=%d phys_fps=%d nodes=%d" % [
			_label, _b0, _b1 - 1, _s / float(_b1 - _b0), _m, _o,
			int(_r_alive[_mid]), int(_r_lance[_mid]), int(_r_attack[_mid]), int(_r_atk[_mid]),
			int(_r_flyer[_mid]), int(_r_fps[_mid]), int(_r_nodes[_mid])])
		_b0 = _b1

	# 聚簇：超阈值帧号相隔 ≤3 帧算一簇
	var _clusters: Array = []
	var _ci := 0
	while _ci < _over.size():
		var _s0: int = _over[_ci]
		var _s1 := _s0
		var _cnt := 1
		var _tot := float(_r_ms[_s0])
		var _mx := float(_r_ms[_s0])
		var _j := _ci + 1
		while _j < _over.size() and int(_over[_j]) - _s1 <= 3:
			_s1 = _over[_j]
			_cnt += 1
			_tot += float(_r_ms[_s1])
			_mx = maxf(_mx, float(_r_ms[_s1]))
			_j += 1
		_clusters.append([_s0, _s1, _cnt, _tot, _mx])
		_ci = _j
	_clusters.sort_custom(func(_x, _y): return _x[3] > _y[3])
	print("SPIKE clusters %s tag=%s n=%d" % [_label, _tag, _clusters.size()])
	for _k in range(mini(10, _clusters.size())):
		var _c: Array = _clusters[_k]
		print("SPIKE cluster %s rec=%d-%d frames=%d sum_ms=%.1f max_ms=%.2f" % [
			_label, int(_c[0]), int(_c[1]), int(_c[2]), float(_c[3]), float(_c[4])])

	if not _verbose:
		return
	# 最大的几个尖峰 + 前后帧
	var _order: Array = []
	for _i in range(_a, _b):
		_order.append([_i, float(_r_ms[_i])])
	_order.sort_custom(func(_x, _y): return _x[1] > _y[1])
	for _k in range(mini(_top, _order.size())):
		var _i2: int = _order[_k][0]
		var _near: Array = []
		for _e in _events:
			if absi(int(_e[0]) - _i2) <= 10:
				_near.append("rec=%d %s" % [int(_e[0]), str(_e[1])])
		print("SPIKE top[%d] %s near_events=[%s]" % [_k, _line(_i2), ", ".join(_near)])
		for _j2 in range(maxi(_a, _i2 - _around), mini(_b, _i2 + _around + 1)):
			print("SPIKE around %s" % _line(_j2))


func _alignment() -> void:
	var _n := _r_ms.size()
	if _n < 20:
		return
	# 1) 物理帧率被调整的帧
	var _chg: Array = []
	for _e in _events:
		if str(_e[1]).begins_with("phys_fps"):
			_chg.append(int(_e[0]))
	var _chg_over := 0
	var _chg_ms := 0.0
	for _i in _chg:
		_chg_ms += float(_r_ms[_i])
		if _thr_battle > 0.0 and float(_r_ms[_i]) > _thr_battle:
			_chg_over += 1
	print("SPIKE align phys_fps_change frames=%d avg_ms=%.2f over15=%d" % [
		_chg.size(), (_chg_ms / float(_chg.size())) if _chg.size() > 0 else 0.0, _chg_over])
	# 2) 每帧物理步数 0/1/2+ 的平均帧耗时
	var _s_sum := [0.0, 0.0, 0.0]
	var _s_cnt := [0, 0, 0]
	for _i in range(_battle_from, _n):
		var _k := mini(2, int(_r_steps[_i]))
		_s_sum[_k] += float(_r_ms[_i])
		_s_cnt[_k] += 1
	for _k in range(3):
		var _avg := (float(_s_sum[_k]) / float(_s_cnt[_k])) if _s_cnt[_k] > 0 else 0.0
		print("SPIKE align phys_steps=%d frames=%d avg_ms=%.2f" % [_k, _s_cnt[_k], _avg])
	# 3) 事件帧当帧与后 5 帧的最大帧耗时
	for _e in _events:
		var _i := int(_e[0])
		if _i < _battle_from or _i >= _n:
			continue
		var _m := 0.0
		for _j in range(_i, mini(_n, _i + 6)):
			_m = maxf(_m, float(_r_ms[_j]))
		print("SPIKE align event rec=%d %s ms_at=%.2f max_next5=%.2f" % [_i, str(_e[1]), float(_r_ms[_i]), _m])
	# 4) 状态分布变化量（净）最大的几帧，看和尖峰是否重合
	var _ord: Array = []
	for _i in range(_battle_from, _n):
		_ord.append([_i, int(_r_switch[_i])])
	_ord.sort_custom(func(_x, _y): return _x[1] > _y[1])
	for _k in range(mini(8, _ord.size())):
		var _i2: int = _ord[_k][0]
		print("SPIKE align switch_top[%d] rec=%d switch=%d ms=%.2f over15=%s" % [
			_k, _i2, int(_ord[_k][1]), float(_r_ms[_i2]),
			str(_thr_battle > 0.0 and float(_r_ms[_i2]) > _thr_battle)])


func _csv_dump() -> void:
	if _csv == "":
		return
	var _f := FileAccess.open(_csv, FileAccess.WRITE)
	if _f == null:
		print("SPIKE_CSV_FAIL 无法写入 ", _csv)
		return
	_f.store_line("rec,ms,phys_fps,steps,alive,lance,attack,move,atk_target,flyer,switch,nodes,pairs,phys_ms,proc_ms,hp")
	for _i in range(_r_ms.size()):
		_f.store_line("%d,%.3f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.3f,%.3f,%d" % [
			_i, float(_r_ms[_i]), int(_r_fps[_i]), int(_r_steps[_i]), int(_r_alive[_i]),
			int(_r_lance[_i]), int(_r_attack[_i]), int(_r_move[_i]), int(_r_atk[_i]), int(_r_flyer[_i]),
			int(_r_switch[_i]), int(_r_nodes[_i]), int(_r_pairs[_i]),
			float(_r_phys_ms[_i]), float(_r_proc_ms[_i]), int(_r_hp[_i])])
	_f.close()
	print("SPIKE_CSV_SAVED ", _csv, " rows=", _r_ms.size())


func _finish() -> void:
	var _n := _r_ms.size()
	if _n < 20:
		print("SPIKE_FAIL 录制帧数不足 n=%d" % _n)
		get_tree().quit(2)
		return
	var _from := 0
	if _ev_press >= 0:
		_from = _ev_press
	elif _ev_move >= 0:
		_from = _ev_move
	print("SPIKE finish tag=%s recorded=%d press_rec=%d first_move_rec=%d sample_cost_avg_ms=%.3f" % [
		_tag, _n, _ev_press, _ev_move,
		(float(_sample_usec) / 1000.0 / float(_n)) if _full else 0.0])
	if _from > 20:
		_stats("pre", 0, _from, false, true)
	if _ev_end > _from and _ev_end - _from >= 20:
		_stats("battle", _from, _n, false, true)
		_stats("fight", _from, _ev_end, true)
	else:
		_stats("battle", _from, _n, true)
	if _ev_press >= 0 and _ev_damage > _ev_press and _ev_damage - _ev_press >= 20:
		_stats("charge", _ev_press, _ev_damage, false, true)
	if _ev_move >= 0:
		if _ev_move < _from and _from - _ev_move >= 20:
			_stats("formation_walk", _ev_move, _from, false, true)
		elif _n - _ev_move >= 20:
			_stats("walk", _ev_move, _n, false, true)
	_alignment()
	_csv_dump()
	get_tree().quit(0)
