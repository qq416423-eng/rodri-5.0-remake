extends Node
# 零代价节点优化定向验证：血迹、骑枪折断、逃跑倒计时、涉水遮罩。
# 只创建测试战斗场景并调用公开入口，不修改游戏代码。

const SCENE := "res://tscn/test/TestBattleScene.tscn"
const CAVALRY := {
	"uid": "regular_soldier_0053",
	"horse": {"uid": "horse_0001"},
	"weapon1": {"uid": "oh_lance_0016"},
}
const INFANTRY := {
	"uid": "regular_soldier_0013",
	"weapon1": {"uid": "th_bow_0001"},
}

var _battle: Node = null
var _bs: Node = null
var _frame := 0
var _done := false
var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var _team := [
		{"soldier": CAVALRY.duplicate(true), "count": 1},
		{"soldier": INFANTRY.duplicate(true), "count": 1},
	]
	TestTeamData.soldier_json_player_list = _team.duplicate(true)
	TestTeamData.soldier_json_enemy_list = _team.duplicate(true)
	TestTeamData.soldier_hero_list = []
	TestTeamData.soldier_hero_enemy_list = []
	var _packed := load(SCENE) as PackedScene
	_battle = _packed.instantiate()
	add_child(_battle)
	_bs = _battle.get_node_or_null("BattleScene")


func _process(_delta: float) -> void:
	if _done:
		return
	_frame += 1
	if _bs == null or not is_instance_valid(_bs):
		if _frame > 6000:
			print("ZERO_FAIL 战斗场景未创建")
			get_tree().quit(1)
		return
	if not _bs.is_ready or _bs.living_player_soldier_node_list.is_empty():
		if _frame > 6000:
			print("ZERO_FAIL 等待布阵超时")
			get_tree().quit(1)
		return
	_run_checks()
	_done = true
	print("ZERO_RESULT failures=%d" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _check(_ok: bool, _label: String) -> void:
	if _ok:
		print("ZERO_OK ", _label)
	else:
		_failures += 1
		print("ZERO_FAIL ", _label)


func _leading_blood_effects(_shape: Node2D) -> Array:
	var _out: Array = []
	for _child in _shape.get_children():
		if _child is SoldierBodyEffect:
			_out.append(_child)
		else:
			break
	return _out


func _run_checks() -> void:
	var _cav: BSSoldier = null
	var _inf: BSSoldier = null
	for _s in _bs.living_player_soldier_node_list:
		if _s.is_cavalry() and _cav == null:
			_cav = _s
		elif not _s.is_cavalry() and _inf == null:
			_inf = _s
	_check(_cav != null and _inf != null, "测试队包含骑兵和步兵")
	if _cav == null or _inf == null:
		return

	# 1. 旧常驻节点已删除
	_check(_cav.get_node_or_null("Shape/DieBloodRoot") == null, "DieBloodRoot 已删除")
	_check(_cav.get_node_or_null("Shape/LanceBreakEffectRoot") == null, "LanceBreakEffectRoot 已删除")
	_check(_cav.get_node_or_null("FleeTimer") == null, "FleeTimer 已删除")
	_check(_cav.get_node_or_null("Shape/CavalryWaterMask") != null, "骑兵 CavalryWaterMask 在初始化时创建")
	_check(_cav.get_node_or_null("ShapeBottom/BCavalryWaterMask") != null, "骑兵 BCavalryWaterMask 在初始化时创建")

	# 2. 涉水遮罩：父节点、位置、绘制顺序
	_cav.enter_shoal()
	_inf.enter_shoal()
	_check(_cav.cavalry_water_mask_node != null, "骑兵 CavalryWaterMask 已创建")
	_check(_cav.b_cavalry_water_mask_node != null, "骑兵 BCavalryWaterMask 已创建")
	_check(_cav.infantry_water_mask_node == null, "骑兵不创建步兵遮罩")
	_check(_inf.infantry_water_mask_node != null, "步兵 InfantryWaterMask 已创建")
	_check(_inf.cavalry_water_mask_node == null and _inf.b_cavalry_water_mask_node == null, "步兵不创建骑兵遮罩")
	if _cav.cavalry_water_mask_node != null:
		_check(_cav.cavalry_water_mask_node.get_parent() == _cav.shape_node, "骑兵水面遮罩父节点为 Shape")
		_check(_cav.cavalry_water_mask_node.position == Vector2(16, -32) - _cav._cavalry_position_update, "骑兵水面遮罩位置正确")
		var _children: Array = _cav.shape_node.get_children()
		_check(_children.find(_cav.cavalry_water_mask_node) < _children.find(_cav.shape_node.get_node("DieWaterMask")), "骑兵水面遮罩绘制顺序正确")
	if _cav.b_cavalry_water_mask_node != null:
		_check(_cav.b_cavalry_water_mask_node.get_parent() == _cav.shape_bottom_node, "骑兵底部遮罩父节点为 ShapeBottom")
		_check(_cav.b_cavalry_water_mask_node.position == Vector2(16, -32) - _cav._cavalry_position_update, "骑兵底部遮罩位置正确")
		var _children: Array = _cav.shape_bottom_node.get_children()
		_check(_children.find(_cav.b_cavalry_water_mask_node) < _children.find(_cav.shape_bottom_node.get_node("Horse")), "骑兵底部遮罩绘制顺序正确")
	if _inf.infantry_water_mask_node != null:
		_check(_inf.infantry_water_mask_node.get_parent() == _inf.shape_node, "步兵水面遮罩父节点为 Shape")
		_check(_inf.infantry_water_mask_node.position == Vector2(16, -32), "步兵水面遮罩位置正确")

	# 3. 血迹：挂在 Shape 开头，位置含骑兵偏移
	var _before: int = _leading_blood_effects(_cav.shape_node).size()
	_cav.add_die_blood_effect(10)
	var _blood: Array = _leading_blood_effects(_cav.shape_node)
	_check(_blood.size() == _before + 1, "血迹添加到 Shape 头部")
	if not _blood.is_empty():
		var _eff: SoldierBodyEffect = _blood[-1]
		_check(_eff.get_parent() == _cav.shape_node, "血迹父节点为 Shape")
		_check(_eff.position == Vector2(10, 0) - _cav._cavalry_position_update, "血迹位置包含骑兵偏移")

	# 4. 骑枪折断：直接挂 Shape，位置与原容器一致
	_cav.bs_soldier_prop.main_weapon_json.lance_break_prob = 1.0
	_cav.lance_maybe_break()
	var _break_effect: SoldierBodyEffect = null
	for _child in _cav.shape_node.get_children():
		if _child is SoldierBodyEffect and str(_child.effect_name_enum).begins_with(BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.LANCE_BREAK):
			_break_effect = _child
			break
	_check(_break_effect != null, "骑枪折断特效已创建")
	if _break_effect != null:
		_check(_break_effect.get_parent() == _cav.shape_node, "折断特效父节点为 Shape")
		_check(_break_effect.position == Vector2(32, -16), "折断特效位置正确")

	# 5. 逃跑倒计时：10 秒，归零后触发一次并复位
	_cav.handle_enter_flee()
	_check(abs(_cav._flee_time_left - 10.0) < 0.001, "逃跑倒计时为 10 秒")
	_cav._flee_time_left = 0.001
	_cav._physics_process(0.002)
	_check(_cav._flee_time_left == -1.0, "逃跑倒计时归零后复位")
