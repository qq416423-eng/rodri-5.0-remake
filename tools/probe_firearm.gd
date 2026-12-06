extends Node
# 火器弹道遮挡检测的定向验证（确定性，不依赖 AI 行为）：
# 在战斗场景里放一个位置已知的遮挡区（名为 AirWall 的 Area2D，碰撞层 256），
# 直接调用士兵的 handle_firearm_trajectory_detect_area() 与 _handle_firearm_shoot_blocker()，
# 打印检测区参数和返回的遮挡物。基线与当前版本的结果应逐行一致。
# 用法：godot --headless --fixed-fps 60 --path . res://tools/ProbeFirearm.tscn

const SCENE := "res://tscn/test/TestBattleScene.tscn"

var _battle: Node = null
var _bs: Node = null
var _frame := 0
var _started := false


func _ready() -> void:
	seed(20261206)
	_battle = (load(SCENE) as PackedScene).instantiate()
	add_child(_battle)
	_bs = _battle.get_node_or_null("BattleScene")


func _physics_process(_delta: float) -> void:
	_frame += 1
	if _frame == 5 and not _started:
		_started = true
		_run()


func _collect(n: Node, out: Array) -> void:
	if n is BSSoldier:
		out.append(n)
	for ch in n.get_children(true):
		_collect(ch, out)


func _make_dummy() -> Area2D:
	var a := Area2D.new()
	a.name = "AirWall"
	a.collision_layer = 256
	a.collision_mask = 0
	a.monitoring = false
	a.monitorable = true
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(4, 40)
	cs.shape = rect
	a.add_child(cs)
	_bs.add_child(a)
	return a


func _shot(s, tag: String) -> void:
	s.handle_firearm_trajectory_detect_area()
	var tool = s.firearm_trajectory_detect_tool_node
	if tool == null:
		print("FA %s tool=null" % tag)
	else:
		print("FA %s tool pos=%d,%d rot=%.4f size=%.2f" % [
			tag, int(tool.global_position.x), int(tool.global_position.y),
			tool.rotation, tool.collision_shape_2d_node.shape.size.x])
	for i in range(6):
		await get_tree().physics_frame
	var r = s._handle_firearm_shoot_blocker(s.body_direction == CommonConstants.DIRECTION_ENUM.LEFT)
	if r == null:
		print("FA %s result=null" % tag)
	else:
		print("FA %s result=%s name=%s pos=%d,%d" % [
			tag, r.get_class(), r.name, int(r.global_position.x), int(r.global_position.y)])


func _run() -> void:
	var soldiers: Array = []
	_collect(get_tree().root, soldiers)
	if soldiers.size() < 3:
		print("FA_FAIL 士兵数量不足: ", soldiers.size())
		get_tree().quit(1)
		return
	var s = soldiers[2]
	var t = soldiers[0]
	s.attack_target = t
	print("FA tool_before is_null=%s" % str(s.firearm_trajectory_detect_tool_node == null))
	var muzzle = s._get_firearm_shoot_position()
	var target = t.get_hurt_box_position()
	print("FA muzzle=%d,%d target=%d,%d" % [int(muzzle.x), int(muzzle.y), int(target.x), int(target.y)])
	var dummy := _make_dummy()
	dummy.global_position = (muzzle + target) / 2.0
	await _shot(s, "a_mid")
	dummy.global_position += Vector2(0, 600)
	await _shot(s, "b_far")
	dummy.global_position = (muzzle + target) / 2.0
	s.body_direction = CommonConstants.DIRECTION_ENUM.LEFT
	await _shot(s, "c_left")
	s.body_direction = CommonConstants.DIRECTION_ENUM.RIGHT
	await _shot(s, "d_again")
	print("FA tool_after is_null=%s" % str(s.firearm_trajectory_detect_tool_node == null))
	get_tree().quit(0)
