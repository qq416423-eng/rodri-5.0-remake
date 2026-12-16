extends Node
# 压力测试按钮端到端自测。
# 默认：从开始界面找到按钮并按下去，确认切到测试战斗、兵全部生成、并自动开打。
# 环境变量：
#   STRESS_WHICH         cavalry（默认）或 archer
#   STRESS_DIRECT        非空时跳过开始界面、直接切到测试战斗场景：
#                        default=原默认队伍；stress=压力队伍并清空英雄；stress_hero=压力队伍但保留默认英雄
#   STRESS_DIRECT_COUNT  STRESS_DIRECT 模式下的每方人数（默认 20）
#   STRESS_SHOT_DIR      给了就截图到该目录
#   STRESS_START_ONLY    非空时只截开始界面就退出
#   STRESS_BATTLE_FRAMES 开打后再跑多少帧（默认 120）
#   STRESS_START_FRAME    开始界面跑多少帧后按按钮 / 拍截图（默认 360，等待片头结束）
#   STRESS_TOUCH         非空时发送屏幕触摸事件，同时检查战斗中返回菜单
#   STRESS_PRINT_EVERY   等待开打阶段每隔多少帧打印一次进度（默认 30）
#   STRESS_ABORT_FRAMES  等待开打阶段跑满这么多帧就提前结束（默认 0=不提前结束）
# 帧计数用 SceneTree.process_frame 信号、节点设成始终处理：游戏暂停或本节点被禁用时也能看出卡在哪。

var _frame := 0
var _phase := 0
var _shot_dir := ""
var _which := "cavalry"
var _battle_frames := 120
var _start_only := false
var _abort_frames := 0
var _press_msec := 0
var _direct := ""
var _direct_count := 20
var _game: Node = null
var _pos_begin := {}
var _print_every := 30
var _start_frame := 360
var _touch := OS.get_environment("STRESS_TOUCH") != ""
var _visible_reported := false
var _end_reported := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_which = OS.get_environment("STRESS_WHICH")
	if _which == "":
		_which = "cavalry"
	_shot_dir = OS.get_environment("STRESS_SHOT_DIR")
	_start_only = OS.get_environment("STRESS_START_ONLY") != ""
	_direct = OS.get_environment("STRESS_DIRECT")
	var _bf := OS.get_environment("STRESS_BATTLE_FRAMES")
	if _bf != "":
		_battle_frames = int(_bf)
	var _af := OS.get_environment("STRESS_ABORT_FRAMES")
	if _af != "":
		_abort_frames = int(_af)
	var _sf := OS.get_environment("STRESS_START_FRAME")
	if _sf != "" and int(_sf) > 0:
		_start_frame = int(_sf)
	var _pe := OS.get_environment("STRESS_PRINT_EVERY")
	if _pe != "" and int(_pe) > 0:
		_print_every = int(_pe)
	var _dc := OS.get_environment("STRESS_DIRECT_COUNT")
	if _dc != "":
		_direct_count = int(_dc)
	get_tree().process_frame.connect(_on_frame)
	_press_msec = Time.get_ticks_msec()
	if _direct == "":
		var packed := load("res://tscn/game/GameRoot2.tscn") as PackedScene
		_game = packed.instantiate()
		# 开始界面直接挂在根节点下（与真实启动结构一致），延后到本帧结束时入树；
		# 入树后再设为「当前场景」：引擎只接受父节点是根节点的场景，按钮切场景时释放的就是它
		get_tree().root.add_child.call_deferred(_game)
	else:
		# 直接切场景：先把「当前场景」清空，避免切场景时把本测试节点释放掉
		get_tree().current_scene = null
		var _stress_script = load("res://gd/game/StressTestButtons.gd")
		_stress_script.auto_start_battle = true
		if _direct != "default":
			var _soldier: Dictionary = {"uid": "regular_soldier_0006", "horse": {"uid": "horse_0001"}}
			if _which == "archer":
				_soldier = {"uid": "regular_soldier_0013", "weapon1": {"uid": "th_bow_0001"}}
			TestTeamData.soldier_json_player_list = [{"soldier": _soldier.duplicate(true), "count": _direct_count}]
			TestTeamData.soldier_json_enemy_list = [{"soldier": _soldier.duplicate(true), "count": _direct_count}]
			if _direct == "stress":
				TestTeamData.soldier_hero_list = []
				TestTeamData.soldier_hero_enemy_list = []
		print("STRESS direct=", _direct, " count=", _direct_count, " which=", _which)
		get_tree().change_scene_to_file("res://tscn/test/TestBattleScene.tscn")
		_phase = 1
		_frame = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		print("STRESS tool_freed frame=%d phase=%d" % [_frame, _phase])


func _on_frame() -> void:
	_frame += 1
	if _phase == 0:
		if _game != null and is_instance_valid(_game) and _game.is_inside_tree() and get_tree().current_scene != _game:
			get_tree().current_scene = _game
		if not _visible_reported:
			var _b1 := get_tree().root.find_child("StressCavalryButton", true, false)
			var _b2 := get_tree().root.find_child("StressArcherButton", true, false)
			if _b1 != null and _b2 != null and _b1.is_visible_in_tree() and _b2.is_visible_in_tree():
				_visible_reported = true
				var _vis: Rect2 = get_viewport().get_visible_rect()
				for _pair in [["StressCavalryButton", _b1], ["StressArcherButton", _b2]]:
					var _vr: Rect2 = (_pair[1] as Control).get_global_rect()
					var _inside := _vis.encloses(_vr)
					print("STRESS button %s frame=%d rect=%s viewport=%s inside=%s" % [
						_pair[0], _frame, str(_vr), str(_vis), str(_inside)])
					if not _inside:
						print("STRESS_FAIL 按钮不在屏幕内 ", _pair[0])
		if _frame == _start_frame:
			_shot("start")
			if _start_only:
				get_tree().quit(0)
				return
			var _button_name := "StressCavalryButton" if _which == "cavalry" else "StressArcherButton"
			var _button := get_tree().root.find_child(_button_name, true, false)
			if _button == null or not _button.is_visible_in_tree():
				print("STRESS_FAIL 找不到可见按钮 ", _button_name)
				get_tree().quit(1)
				return
			print("STRESS press ", _button_name)
			_press_msec = Time.get_ticks_msec()
			# 用真实点击（按下 + 抬起）而不是直接发信号：这样被别的控件挡住的情况也能测出来
			_real_click(_button as Control)
			_phase = 1
			_frame = 0
	elif _phase == 1:
		var _bs := _battle_scene()
		if _frame == 60 and _battle_scene() == null:
			print("STRESS_FAIL 点击没有触发按钮（可能被其它界面元素挡住）")
			get_tree().quit(1)
			return
		if _bs != null and _bs.is_ready and _bs.scene_mode == BattleConstants.BATTLE_SCENE_MODE_ENUM.BATTLE_MODE:
			if _direct.is_empty() and not _check_teams(_bs):
				get_tree().quit(1)
				return
			_record_positions()
			_report("battle_ready")
			_shot("battle_ready")
			_phase = 2
			_frame = 0
		elif _abort_frames > 0 and _frame >= _abort_frames:
			_print_wait()
			print("STRESS_ABORT 提前结束")
			get_tree().quit(2)
		elif _frame > 6000:
			print("STRESS_FAIL 超时：战斗没有开始")
			get_tree().quit(1)
		elif _frame == 1 or _frame % _print_every == 0:
			_print_wait()
	elif _phase == 2:
		var _bs2 := _battle_scene()
		if _bs2 != null and _bs2.get("is_battle_end") and not _end_reported:
			_end_reported = true
			print("STRESS battle_end_flag frame=%d sec=%.1f" % [_frame, _elapsed()])
		if _frame % _print_every == 0:
			_print_flyer_stats()
		if _frame == _battle_frames:
			_report("battle_end")
			_shot("battle_end")
			if _touch and _direct.is_empty():
				var stats := _bs2.get_node("CanvasLayer/StressStats") as Label
				print("STRESS stats ", stats.text.replace("\n", " "))
				_real_click(_bs2.back_to_main_menu_button_node)
				_phase = 3
				_frame = 0
			else:
				get_tree().quit(0)
	elif _phase == 3:
		var again := get_tree().root.find_child("StressCavalryButton", true, false)
		if again != null and again.is_visible_in_tree():
			print("STRESS returned")
			get_tree().quit(0)
		elif _frame > 600:
			print("STRESS_FAIL 未能返回菜单")
			get_tree().quit(1)


func _check_teams(battle: Node) -> bool:
	for team in [battle.living_player_soldier_node_list, battle.living_enemy_soldier_node_list]:
		if team.size() != 300:
			print("STRESS_FAIL 人数错误 ", team.size())
			return false
		for soldier in team:
			var prop = soldier.bs_soldier_prop
			if _which == "cavalry":
				if not soldier.is_cavalry() or prop.star != 5 or prop.uid != "regular_soldier_0053" or prop.weapon1_json.uid != "oh_lance_0016":
					print("STRESS_FAIL 骑兵配置错误 ", prop.uid, " star=", prop.star)
					return false
			elif prop.uid != "regular_soldier_0013" or prop.weapon1_json.uid != "th_bow_0001":
				print("STRESS_FAIL 弓兵配置错误 ", prop.uid)
				return false
	print("STRESS teams_ok ", _which, " 300 vs 300")
	return true


func _real_click(_button: Control) -> void:
	var _pos: Vector2 = get_viewport().get_final_transform() * _button.get_global_rect().get_center()
	for _is_pressed in [true, false]:
		if _touch:
			var touch := InputEventScreenTouch.new()
			touch.position = _pos
			touch.pressed = _is_pressed
			Input.parse_input_event(touch)
			continue
		var _ev := InputEventMouseButton.new()
		_ev.button_index = MOUSE_BUTTON_LEFT
		_ev.pressed = _is_pressed
		_ev.position = _pos
		_ev.global_position = _pos
		Input.parse_input_event(_ev)
	print("STRESS real_click pos=", _pos)


func _print_flyer_stats() -> void:
	var _bs := _battle_scene()
	if _bs == null:
		return
	var _root = _bs.get("flyer_root_node")
	if _root == null:
		return
	var _flying := 0
	var _alpha0 := 0
	var _z_wrong := 0
	var _anim := 0
	var _trail := 0
	for _n in _root.get_children():
		if _n is FlyerWithTrail:
			_trail += 1
		if _n is Flyer and _n.visible and _n.is_physics_processing():
			_flying += 1
			if _n.modulate.a < 0.05:
				_alpha0 += 1
			if _n.z_index != int(_n.get("_origin_z_index")):
				_z_wrong += 1
			if _n.animation_player_node.is_playing():
				_anim += 1
	var _pool := 0
	var _pool_alpha0 := 0
	for _n in Flyer.pool:
		if is_instance_valid(_n):
			_pool += 1
			if _n.modulate.a < 0.05:
				_pool_alpha0 += 1
	print("STRESS flyers frame=%d flying=%d flying_alpha0=%d flying_z_wrong=%d flying_anim_playing=%d trail_nodes=%d pool=%d pool_alpha0=%d" % [
		_frame, _flying, _alpha0, _z_wrong, _anim, _trail, _pool, _pool_alpha0])


func _battle_scene() -> Node:
	var _tbs := get_tree().root.find_child("TestBattleScene", true, false)
	if _tbs == null:
		return null
	var _bs = _tbs.get("battle_scene_node")
	if _bs == null or not is_instance_valid(_bs):
		return null
	return _bs


func _elapsed() -> float:
	return (Time.get_ticks_msec() - _press_msec) / 1000.0


func _print_wait() -> void:
	var _cs = get_tree().current_scene
	var _scene_name := "null"
	if _cs != null and is_instance_valid(_cs):
		_scene_name = str(_cs.name)
	var _bs := _battle_scene()
	if _bs == null:
		print("STRESS wait frame=%d sec=%.1f scene=%s paused=%s time_scale=%.2f bs=null" % [
			_frame, _elapsed(), _scene_name, str(get_tree().paused), Engine.time_scale])
	else:
		print("STRESS wait frame=%d sec=%.1f scene=%s paused=%s time_scale=%.2f ready=%s player=%d enemy=%d" % [
			_frame, _elapsed(), _scene_name, str(get_tree().paused), Engine.time_scale, str(_bs.is_ready),
			_bs.living_player_soldier_node_list.size(), _bs.living_enemy_soldier_node_list.size()])


func _record_positions() -> void:
	_pos_begin.clear()
	var _bs := _battle_scene()
	if _bs == null:
		return
	for _list in [_bs.living_player_soldier_node_list, _bs.living_enemy_soldier_node_list]:
		for _s in _list:
			if is_instance_valid(_s):
				_pos_begin[_s.get_instance_id()] = _s.global_position


func _count_moved() -> int:
	var _bs := _battle_scene()
	var _n := 0
	if _bs == null:
		return 0
	for _list in [_bs.living_player_soldier_node_list, _bs.living_enemy_soldier_node_list]:
		for _s in _list:
			if is_instance_valid(_s) and _pos_begin.has(_s.get_instance_id()):
				if (_s.global_position - _pos_begin[_s.get_instance_id()]).length() > 8.0:
					_n += 1
	return _n


func _start_button_visible() -> bool:
	var _bs := _battle_scene()
	if _bs == null:
		return false
	var _btn = _bs.get("battle_start_button_node")
	if _btn == null or not is_instance_valid(_btn):
		return false
	return _btn.is_visible_in_tree()


func _report(_tag: String) -> void:
	var _bs := _battle_scene()
	if _bs == null:
		return
	var _px_min := INF
	var _px_max := -INF
	var _ex_min := INF
	var _ex_max := -INF
	for _s in _bs.living_player_soldier_node_list:
		if is_instance_valid(_s):
			_px_min = min(_px_min, _s.global_position.x)
			_px_max = max(_px_max, _s.global_position.x)
	for _s in _bs.living_enemy_soldier_node_list:
		if is_instance_valid(_s):
			_ex_min = min(_ex_min, _s.global_position.x)
			_ex_max = max(_ex_max, _s.global_position.x)
	print("STRESS %s ranges player_x=[%.0f, %.0f] enemy_x=[%.0f, %.0f] front_gap=%.0f army_distance=%s" % [
		_tag, _px_min, _px_max, _ex_min, _ex_max, _ex_min - _px_max, str(_bs.get("init_army_distance"))])
	var _cavalry := 0
	var _bow := 0
	var _total := 0
	var _weapon_sample := {}
	for _list in [_bs.living_player_soldier_node_list, _bs.living_enemy_soldier_node_list]:
		for _s in _list:
			if not is_instance_valid(_s):
				continue
			_total += 1
			if _s.is_cavalry():
				_cavalry += 1
			var _uid: String = str(_s.bs_soldier_prop.weapon1_json.get("uid", ""))
			_weapon_sample[_uid] = int(_weapon_sample.get(_uid, 0)) + 1
			if _uid.begins_with("th_bow"):
				_bow += 1
	print("STRESS %s frame=%d player=%d enemy=%d alive=%d cavalry=%d bow=%d moved=%d battle_end=%s start_button_visible=%s weapon1=%s" % [
		_tag, _frame,
		_bs.living_player_soldier_node_list.size(), _bs.living_enemy_soldier_node_list.size(),
		_total, _cavalry, _bow, _count_moved(), str(_bs.get("is_battle_end")),
		str(_start_button_visible()), str(_weapon_sample)])


func _shot(_tag: String) -> void:
	if _shot_dir == "":
		return
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var path := "%s/%s_%s.png" % [_shot_dir, _which, _tag]
	img.save_png(path)
	print("STRESS_SHOT_SAVED ", path, " ", img.get_width(), "x", img.get_height())
