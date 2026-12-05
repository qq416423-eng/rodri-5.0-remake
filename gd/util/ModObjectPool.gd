# 正在坠机 - 对象池系统
# 核心思路：不改变任何算法逻辑，只把"每次instantiate+queue_free"改成"取用+归还"
# 原理：预创建一批节点放在池子里，需要时取出、用完归还，避免频繁实例化/销毁
# 适用：伤害数字(DamageLabel)、飞行物(Flyer)、特效节点等高频创建销毁的对象

extends Node
class_name ModObjectPool

# === 池子配置 ===
## 每种对象池的默认大小
@export var default_pool_size: int = 30

## 战斗时池子大小（战斗中飞行物和伤害数字更多）
@export var battle_pool_size: int = 80

# === 内部状态 ===
## 对象池字典：{ pool_name: { "scene": PackedScene, "free": [Node], "in_use": [Node], "parent": Node } }
var _pools: Dictionary = {}

## 单例
static var _instance: ModObjectPool = null

static func get_instance() -> ModObjectPool:
	return _instance

func _ready() -> void:
	_instance = self

# === 注册对象池 ===
## 注册一个新的对象池
## _pool_name: 池子名称（如 "damage_label", "flyer"）
## _scene: 要池化的 PackedScene
## _parent: 节点挂载的父节点
## _preload_count: 预创建数量
func register_pool(_pool_name: String, _scene: PackedScene, _parent: Node, _preload_count: int = -1) -> void:
	if _pools.has(_pool_name):
		return

	if _preload_count < 0:
		_preload_count = default_pool_size

	var _pool_data: Dictionary = {
		"scene": _scene,
		"free": [],
		"in_use": [],
		"parent": _parent,
		"max_size": _preload_count
	}

	# 预创建节点
	for i in range(_preload_count):
		var _node: Node = _scene.instantiate()
		_parent.add_child(_node)
		_node.set_process(false)
		_node.set_physics_process(false)
		_node.visible = false
		_pool_data["free"].append(_node)

	_pools[_pool_name] = _pool_data

# === 从池中获取对象 ===
## 取出一个对象，如果池空了则现场创建一个
func acquire(_pool_name: String) -> Node:
	if not _pools.has(_pool_name):
		push_error("[ObjectPool] 未注册的池子: " + _pool_name)
		return null

	var _pool: Dictionary = _pools[_pool_name]
	var _node: Node

	if _pool["free"].size() > 0:
		# 池中有空闲对象，直接取用
		_node = _pool["free"].pop_back()
	else:
		# 池空了，创建新的（不扩大池子，归还时会自动回收）
		_node = _pool["scene"].instantiate()
		_pool["parent"].add_child(_node)

	_node.set_process(true)
	_node.set_physics_process(true)
	_node.visible = true
	_pool["in_use"].append(_node)

	return _node

# === 归还对象到池中 ===
## 用完后归还，而不是 queue_free
func release(_pool_name: String, _node: Node) -> void:
	if not _pools.has(_pool_name):
		# 没注册过的池子，直接销毁
		if is_instance_valid(_node):
			_node.queue_free()
		return

	var _pool: Dictionary = _pools[_pool_name]

	# 从 in_use 移除
	var _idx: int = _pool["in_use"].find(_node)
	if _idx >= 0:
		_pool["in_use"].pop_at(_idx)

	if not is_instance_valid(_node):
		return

	# 重置节点状态
	_node.set_process(false)
	_node.set_physics_process(false)
	_node.visible = false

	# 如果池子还没满，放回去；满了就销毁
	if _pool["free"].size() < _pool["max_size"]:
		_pool["free"].append(_node)
	else:
		_node.queue_free()

# === 清空指定池子 ===
func clear_pool(_pool_name: String) -> void:
	if not _pools.has(_pool_name):
		return

	var _pool: Dictionary = _pools[_pool_name]
	for _node in _pool["free"]:
		if is_instance_valid(_node):
			_node.queue_free()
	for _node in _pool["in_use"]:
		if is_instance_valid(_node):
			_node.queue_free()

	_pool["free"].clear()
	_pool["in_use"].clear()

# === 清空所有池子 ===
func clear_all() -> void:
	for _pool_name in _pools.keys():
		clear_pool(_pool_name)
	_pools.clear()

# === 获取池子状态 ===
func get_pool_stats(_pool_name: String) -> Dictionary:
	if not _pools.has(_pool_name):
		return {}
	var _pool: Dictionary = _pools[_pool_name]
	return {
		"free": _pool["free"].size(),
		"in_use": _pool["in_use"].size(),
		"max_size": _pool["max_size"]
	}

# === 调试：打印所有池子状态 ===
func print_all_stats() -> void:
	for _pool_name in _pools.keys():
		var _stats: Dictionary = get_pool_stats(_pool_name)
		print("[ObjectPool] %s: 空闲=%d 使用中=%d 上限=%d" % [
			_pool_name, _stats["free"], _stats["in_use"], _stats["max_size"]
		])
