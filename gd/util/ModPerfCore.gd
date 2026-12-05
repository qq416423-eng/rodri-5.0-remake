# 正在坠机 - 统一性能优化核心
# 一个模块解决所有性能问题，替代之前分散的三个模块
# 原则：不改变算法逻辑，最多延迟2-3帧，玩家肉眼无感知
extends Node
class_name ModPerfCore

# ============================================================
# 第一部分：分帧轮转调度（最多延迟2-3帧）
# ============================================================
# 把"N个对象同帧执行"改成"每帧执行N/3个，3帧轮完"
# 玩家感知不到2-3帧（33-50ms）的延迟

## 分帧组：{ group_name: { "objects": Array, "index": int, "batch_div": int } }
var _stagger_groups: Dictionary = {}
var _frame_counter: int = 0

## 注册分帧组
## _batch_div: 分几帧轮完（3=每帧执行1/3，最多延迟2帧）
func stagger_register(_group_name: String, _objects: Array, _batch_div: int = 3) -> void:
	_stagger_groups[_group_name] = {
		"objects": _objects,
		"index": 0,
		"batch_div": max(1, _batch_div)
	}

## 更新分帧组的对象列表
func stagger_update(_group_name: String, _objects: Array) -> void:
	if _stagger_groups.has(_group_name):
		var _g = _stagger_groups[_group_name]
		if _g["index"] >= _objects.size():
			_g["index"] = 0
		_g["objects"] = _objects

## 注销分帧组
func stagger_unregister(_group_name: String) -> void:
	_stagger_groups.erase(_group_name)

## 判断某对象本帧是否应该执行
func stagger_should_run(_group_name: String, _obj) -> bool:
	if not _stagger_groups.has(_group_name):
		return true
	var _g = _stagger_groups[_group_name]
	var _objs = _g["objects"]
	var _n = _objs.size()
	if _n == 0:
		return false
	var _batch_div = _g["batch_div"]
	var _batch_size = int(_n / _batch_div) + 1
	var _idx = _g["index"]
	var _obj_idx = _objs.find(_obj)
	if _obj_idx < 0:
		return true
	# 本帧覆盖范围: [_idx, _idx + _batch_size)
	var _end = _idx + _batch_size
	if _end <= _n:
		return _obj_idx >= _idx and _obj_idx < _end
	else:
		# 跨末尾
		return _obj_idx >= _idx or _obj_idx < (_end - _n)

## 推进分帧组的索引（在_process中每帧调用一次）
func _stagger_tick() -> void:
	for _gname in _stagger_groups:
		var _g = _stagger_groups[_gname]
		var _n = _g["objects"].size()
		if _n == 0:
			continue
		var _batch_size = int(_n / _g["batch_div"]) + 1
		_g["index"] = (_g["index"] + _batch_size) % _n


# ============================================================
# 第二部分：DamageLabel 对象池（零影响，纯视觉）
# ============================================================
var _damage_label_pool: Array = []
var _damage_label_scene: PackedScene = null
var _damage_label_parent: Node = null
var _damage_label_pool_max: int = 100

func init_damage_label_pool(_scene: PackedScene, _parent: Node, _pre_count: int = 50) -> void:
	_damage_label_scene = _scene
	_damage_label_parent = _parent
	_damage_label_pool_max = max(_pre_count * 2, 100)
	for i in range(_pre_count):
		var _label: Label = _scene.instantiate()
		_parent.add_child(_label)
		_label.visible = false
		_label.set_process(false)
		_damage_label_pool.append(_label)

func acquire_damage_label() -> Label:
	if _damage_label_pool.size() > 0:
		var _label: Label = _damage_label_pool.pop_back()
		_label.visible = true
		_label.set_process(true)
		return _label
	var _label: Label = _damage_label_scene.instantiate()
	_damage_label_parent.add_child(_label)
	return _label

func release_damage_label(_label: Label) -> void:
	if not is_instance_valid(_label):
		return
	_label.visible = false
	_label.set_process(false)
	_label.set("theme_override_colors/font_color", Color.WHITE)
	_label.set("theme_override_font_sizes/font_size", 14)
	_label.set("theme_override_constants/outline_size", 0)
	if _label.has_node("AdditionDamageLabel"):
		var _add = _label.get_node("AdditionDamageLabel")
		if _add is Label:
			_add.text = ""
	if _damage_label_pool.size() < _damage_label_pool_max:
		_damage_label_pool.append(_label)
	else:
		_label.queue_free()


# ============================================================
# 第三部分：单例 + 初始化
# ============================================================
static var _instance: ModPerfCore = null

static func get_instance() -> ModPerfCore:
	return _instance

func _ready() -> void:
	_instance = self
	set_process(true)

func _process(_delta: float) -> void:
	_frame_counter += 1
	_stagger_tick()

## 场景切换时清理所有分帧组
func clear_all_stagger() -> void:
	_stagger_groups.clear()
