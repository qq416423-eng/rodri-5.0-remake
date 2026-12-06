extends Node
# 骑枪冲刺探针：验证「骑兵压力测试」配置下 LANCE_MOVE 是否真的会触发。
#
# 走真实入口：先 load 压力测试按钮脚本、设 auto_start_battle / stress_kind="cavalry"，
# 再 change_scene_to_file 到 TestBattleScene —— 两军间距（3000）和自动按「开始战斗」
# 都由 TestBattleScene 自己处理，和正式测试完全一致。
# 兵种数据与压力测试骑兵场一致：教廷高级骑士 regular_soldier_0053 + 马 horse_0001 + 教廷圣白骑枪 oh_lance_0016。
# 每方 60 人（人少跑得快），英雄列表清空。
#
# 帧计数用 SceneTree.process_frame 信号、节点设成始终处理：
# 游戏暂停或本节点被禁用时也能看出卡在哪。
# 开打后每 30 帧打印一行，跑满 2400 帧退出。
#
# 运行（无头，固定 60 帧）：
#   cd /root/workspace/rodri-5.0-remake && GODOT_SILENCE_ROOT_WARNING=1 \
#     /opt/godot/Godot_v4.3-stable_linux.arm64 --headless --fixed-fps 60 --path . res://tools/ProbeLance.tscn

const COUNT := 60
const SOLDIER_JSON := {
	"uid": "regular_soldier_0053",
	"horse": {"uid": "horse_0001"},
	"weapon1": {"uid": "oh_lance_0016"},
}
const PRINT_EVERY := 30
const BATTLE_FRAMES := 2400
const WAIT_LIMIT := 6000
const LANCE_MOVE := BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE
const BATTLE_MODE := BattleConstants.BATTLE_SCENE_MODE_ENUM.BATTLE_MODE

var _frame := 0
var _battle_frame := 0
var _phase := 0

# 统计
var _first_lance_frame := -1
var _peak_lance := 0
var _peak_lance_frame := -1
var _peak_lance_player := 0
var _peak_lance_enemy := 0
var _speed_avg_max := 0.0
var _speed_avg_max_frame := -1
var _speed_sum_all := 0.0
var _speed_samples := 0
var _gap_first := INF
var _gap_last := INF
var _gap_min := INF
var _gap_min_frame := -1
var _gap_contact_frame := -1
var _lines := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 直接切场景：先把「当前场景」清空，避免切场景时把本探针节点自己释放掉
	get_tree().current_scene = null
	var _stress_script = load("res://gd/game/StressTestButtons.gd")
	_stress_script.auto_start_battle = true
	_stress_script.stress_kind = "cavalry"
	TestTeamData.soldier_json_player_list = [{"soldier": SOLDIER_JSON.duplicate(true), "count": COUNT}]
	TestTeamData.soldier_json_enemy_list = [{"soldier": SOLDIER_JSON.duplicate(true), "count": COUNT}]
	TestTeamData.soldier_hero_list = []
	TestTeamData.soldier_hero_enemy_list = []
	print("PROBE_START count=%d soldier=%s" % [COUNT, str(SOLDIER_JSON)])
	get_tree().change_scene_to_file("res://tscn/test/TestBattleScene.tscn")
	get_tree().process_frame.connect(_on_frame)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		print("PROBE tool_freed frame=%d battle_frame=%d phase=%d" % [_frame, _battle_frame, _phase])


func _on_frame() -> void:
	_frame += 1
	if _phase == 0:
		var _bs = _battle_scene()
		# 注意：BattleScene.is_ready 是「布阵阶段就绪」（BattleScene.gd:2693），
		# 真正的开打是 scene_mode 变成 BATTLE_MODE（BattleScene.gd:2404-2408）
		if _bs != null and _bs.is_ready and _bs.scene_mode == BATTLE_MODE:
			_phase = 1
			_battle_frame = 0
			print("PROBE_BATTLE_START tree_frame=%d waited=%d player=%d enemy=%d army_distance=%s" % [
				_frame, _frame, _bs.living_player_soldier_node_list.size(),
				_bs.living_enemy_soldier_node_list.size(), str(_bs.get("init_army_distance"))])
		elif _frame > WAIT_LIMIT:
			print("PROBE_FAIL 等待开打超时 tree_frame=%d" % _frame)
			get_tree().quit(1)
		elif _frame == 1 or _frame % PRINT_EVERY == 0:
			if _bs == null:
				print("PROBE_WAIT tree_frame=%d battle_scene=null" % _frame)
			else:
				print("PROBE_WAIT tree_frame=%d is_ready=%s scene_mode=%s start_button_visible=%s player=%d enemy=%d" % [
					_frame, str(_bs.is_ready), str(_bs.scene_mode), str(_start_button_visible()),
					_bs.living_player_soldier_node_list.size(), _bs.living_enemy_soldier_node_list.size()])
		return

	_battle_frame += 1
	if _battle_frame % PRINT_EVERY == 0:
		_print_line()
	if _battle_frame >= BATTLE_FRAMES:
		_print_summary()
		get_tree().quit(0)


func _start_button_visible() -> bool:
	var _bs := _battle_scene()
	if _bs == null:
		return false
	var _btn = _bs.get("battle_start_button_node")
	if _btn == null or not is_instance_valid(_btn):
		return false
	return _btn.is_visible_in_tree()


func _battle_scene() -> Node:
	var _tbs := get_tree().root.find_child("TestBattleScene", true, false)
	if _tbs == null:
		return null
	var _bs = _tbs.get("battle_scene_node")
	if _bs == null or not is_instance_valid(_bs):
		return null
	return _bs


# 统计一方的兵：存活数、LANCE_MOVE 人数、x 范围、冲刺骑兵速度之和
func _collect(_list: Array) -> Dictionary:
	var _alive := 0
	var _lance := 0
	var _x_min := INF
	var _x_max := -INF
	var _speed_sum := 0.0
	for _s in _list:
		if _s == null or not is_instance_valid(_s):
			continue
		_alive += 1
		var _x: float = _s.global_position.x
		_x_min = min(_x_min, _x)
		_x_max = max(_x_max, _x)
		if _s.get_action_status() == LANCE_MOVE:
			_lance += 1
			_speed_sum += _s.velocity.length()
	return {
		"alive": _alive,
		"lance": _lance,
		"x_min": _x_min,
		"x_max": _x_max,
		"speed_sum": _speed_sum,
	}


func _print_line() -> void:
	var _bs := _battle_scene()
	if _bs == null:
		print("PROBE f=%04d battle_scene=null" % _battle_frame)
		return
	var _p := _collect(_bs.living_player_soldier_node_list)
	var _e := _collect(_bs.living_enemy_soldier_node_list)
	var _lance_total: int = _p.lance + _e.lance
	var _speed_sum: float = _p.speed_sum + _e.speed_sum
	var _speed_avg := 0.0
	if _lance_total > 0:
		_speed_avg = _speed_sum / _lance_total

	# 前排水平间距：敌方最小 x 减我方最大 x
	var _gap := INF
	if _p.alive > 0 and _e.alive > 0:
		_gap = _e.x_min - _p.x_max

	print("PROBE f=%04d lance_p=%d lance_e=%d lance=%d alive_p=%d alive_e=%d gap=%.1f speed_avg=%.1f speed_p=%.1f speed_e=%.1f battle_end=%s" % [
		_battle_frame, _p.lance, _e.lance, _lance_total, _p.alive, _e.alive, _gap,
		_speed_avg,
		(_p.speed_sum / _p.lance) if _p.lance > 0 else 0.0,
		(_e.speed_sum / _e.lance) if _e.lance > 0 else 0.0,
		str(_bs.get("is_battle_end"))])
	_lines += 1

	# 累计统计
	if _lance_total > 0:
		if _first_lance_frame < 0:
			_first_lance_frame = _battle_frame
		if _lance_total > _peak_lance:
			_peak_lance = _lance_total
			_peak_lance_frame = _battle_frame
		if _speed_avg > _speed_avg_max:
			_speed_avg_max = _speed_avg
			_speed_avg_max_frame = _battle_frame
		_speed_sum_all += _speed_avg
		_speed_samples += 1
	_peak_lance_player = max(_peak_lance_player, _p.lance)
	_peak_lance_enemy = max(_peak_lance_enemy, _e.lance)
	if _gap != INF:
		if _gap_first == INF:
			_gap_first = _gap
		_gap_last = _gap
		if _gap < _gap_min:
			_gap_min = _gap
			_gap_min_frame = _battle_frame
		if _gap_contact_frame < 0 and _gap <= 0.0:
			_gap_contact_frame = _battle_frame


func _print_summary() -> void:
	print("PROBE_SUMMARY frames=%d lines=%d" % [_battle_frame, _lines])
	print("PROBE_SUMMARY lance_first_frame=%d lance_peak=%d lance_peak_frame=%d peak_player=%d peak_enemy=%d" % [
		_first_lance_frame, _peak_lance, _peak_lance_frame, _peak_lance_player, _peak_lance_enemy])
	print("PROBE_SUMMARY speed_avg_max=%.1f speed_avg_max_frame=%d speed_avg_mean=%.1f" % [
		_speed_avg_max, _speed_avg_max_frame,
		(_speed_sum_all / _speed_samples) if _speed_samples > 0 else 0.0])
	print("PROBE_SUMMARY gap_first=%.1f gap_last=%.1f gap_min=%.1f gap_min_frame=%d gap_contact_frame=%d" % [
		_gap_first, _gap_last, _gap_min, _gap_min_frame, _gap_contact_frame])
	if _first_lance_frame < 0:
		print("PROBE_RESULT 2400 帧内没有任何骑兵进入 LANCE_MOVE")
	else:
		print("PROBE_RESULT 骑枪冲刺已触发（首次 f=%d，峰值 %d 人 @ f=%d）" % [
			_first_lance_frame, _peak_lance, _peak_lance_frame])
