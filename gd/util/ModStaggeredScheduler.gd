# 正在坠机 - 分帧扫描优化器
# 核心思路：把"每个士兵每帧都搜索敌人"改成"每帧只搜索一部分士兵，轮转覆盖全部"
# 原理：N个士兵，每帧只处理 N/batch_size 个，batch_size帧内全部处理完一轮
# 算法逻辑完全不变，只是把"同时做"变成"分批做"，玩家肉眼感知不到延迟
#
# 适用场景（你的游戏中最可能卡的地方）：
# 1. BSSoldier.search_enemy() — 每个士兵每10帧搜索一次敌人，200个士兵=同一帧20次物理查询
# 2. BSSoldier._handle_check_flee() — 每60帧检查逃跑，200个士兵同一帧检查
# 3. MWTeam._physics_process — 每个队伍每30帧检查附近队伍
# 4. BattleSceneNpcTeamDefaultAI — AI每帧检查所有NPC队伍

extends Node
class_name ModStaggeredScheduler

# === 配置 ===
## 每批处理多少个对象（越大越均匀，但单帧波动越大）
## 建议：总对象数 / 目标帧间隔，如200士兵/10帧间隔=每帧20个
@export var batch_size: int = 20

## 是否启用调试统计
@export var enable_debug_stats: bool = false

# === 内部状态 ===
## 已注册的扫描组：{ group_name: { "objects": [WeakRef], "index": int, "last_full_scan": int } }
var _scan_groups: Dictionary = {}

## 帧计数器
var _frame_counter: int = 0

## 单例
static var _instance: ModStaggeredScheduler = null

static func get_instance() -> ModStaggeredScheduler:
	return _instance

func _ready() -> void:
	_instance = self
	set_process(true)

# === 注册扫描组 ===
## _group_name: 组名（如 "soldier_search_enemy", "soldier_flee_check"）
## _objects: 对象数组
## 注意：对象数组是引用，外部修改后这里自动同步
func register_group(_group_name: String, _objects: Array) -> void:
	_scan_groups[_group_name] = {
		"objects": _objects,
		"index": 0,
		"last_full_scan": _frame_counter
	}

# === 更新组的对象列表（对象增删后调用）===
func update_group(_group_name: String, _objects: Array) -> void:
	if _scan_groups.has(_group_name):
		var _group: Dictionary = _scan_groups[_group_name]
		# 保持索引在范围内
		if _group["index"] >= _objects.size():
			_group["index"] = 0
		_group["objects"] = _objects

# === 移除扫描组 ===
func unregister_group(_group_name: String) -> void:
	_scan_groups.erase(_group_name)

# === 核心：获取本帧应该处理的对象列表 ===
## 返回本帧需要处理的对象数组
## 调用方遍历返回的数组执行逻辑即可，算法完全不变
func get_batch_this_frame(_group_name: String) -> Array:
	if not _scan_groups.has(_group_name):
		return []

	var _group: Dictionary = _scan_groups[_group_name]
	var _objects: Array = _group["objects"]
	var _obj_count: int = _objects.size()

	if _obj_count == 0:
		return []

	var _index: int = _group["index"]

	# 计算本批的范围
	var _end: int = _index + batch_size
	var _batch: Array

	if _end >= _obj_count:
		# 跨越数组末尾，取两部分
		_batch = _objects.slice(_index, _obj_count)
		var _overflow: int = _end - _obj_count
		if _overflow > 0:
			_batch.append_array(_objects.slice(0, _overflow))
		_group["index"] = _overflow
		_group["last_full_scan"] = _frame_counter
	else:
		_batch = _objects.slice(_index, _end)
		_group["index"] = _end

	return _batch

# === 判断某个对象本帧是否应该处理 ===
## 用于"每个对象自己判断要不要执行"的模式
## _group_name: 组名
## _obj: 对象
## 返回 true 表示本帧应该处理
func should_process_this_frame(_group_name: String, _obj) -> bool:
	if not _scan_groups.has(_group_name):
		return true  # 没注册的组，默认每帧都处理

	var _group: Dictionary = _scan_groups[_group_name]
	var _objects: Array = _group["objects"]
	var _obj_count: int = _objects.size()

	if _obj_count == 0:
		return false

	var _index: int = _group["index"]
	var _obj_idx: int = _objects.find(_obj)
	if _obj_idx < 0:
		return true  # 不在组里，默认处理

	# 计算本批覆盖的索引范围
	var _end: int = (_index + batch_size) % _obj_count
	if _index < _end:
		return _obj_idx >= _index and _obj_idx < _end
	else:
		# 跨越末尾
		return _obj_idx >= _index or _obj_idx < _end

# === 获取本帧的帧号 ===
func get_frame_counter() -> int:
	return _frame_counter

func _process(_delta: float) -> void:
	_frame_counter += 1

	# 调试统计
	if enable_debug_stats and _frame_counter % 300 == 0:
		for _group_name in _scan_groups.keys():
			var _group: Dictionary = _scan_groups[_group_name]
			print("[Staggered] %s: 对象数=%d 当前索引=%d 批大小=%d 上轮完成帧=%d" % [
				_group_name, _group["objects"].size(), _group["index"],
				batch_size, _group["last_full_scan"]
			])
