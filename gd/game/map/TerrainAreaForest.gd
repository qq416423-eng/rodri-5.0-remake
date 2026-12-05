class_name TerrainAreaForest extends TerrainArea


@export var cavalry_deceleration_ratio = 0.4

@export var infantry_deceleration_ratio = 0.15

func _custom_body_enter(_node: BSSoldier):
	# MOD: 林间飞燕 — 江进入树林: 免疫减速 + 林间疾风(攻速+10%)
	# mod_forest_swallow_enter 返回 true 时已拦截处理, 跳过原版减速
	if _node != null and _node.has_method("mod_forest_swallow_enter")\
	and _node.mod_forest_swallow_enter():
		return

	var _deceleration_ratio = cavalry_deceleration_ratio
	if SoldierUtils.is_infantry(_node.bs_soldier_prop):
		_deceleration_ratio = infantry_deceleration_ratio

	_node.update_speed_mult(1.0 - _deceleration_ratio)

func _custom_body_exit(_node: BSSoldier):
	# MOD: 林间飞燕 — 江离开树林: 恢复林间疾风前的攻速
	# 返回 true 时跳过原版 update_speed_mult(1.0) (她从未被减速)
	if _node != null and _node.has_method("mod_forest_swallow_exit")\
	and _node.mod_forest_swallow_exit():
		return

	_node.update_speed_mult(1.0)
