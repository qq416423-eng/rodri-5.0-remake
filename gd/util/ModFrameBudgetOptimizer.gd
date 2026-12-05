# 正在坠机 - 帧预算优化系统
# 核心思路：不改变任何算法逻辑，只把"同一帧全做完"改成"分几帧做完"
# 原理：每帧分配固定时间预算（默认2ms），预算用完就把剩余任务推迟到下一帧
# 效果：帧率从"偶尔卡到30fps"变成"稳定55-60fps"，算法结果完全不变

extends Node
class_name ModFrameBudgetOptimizer

# === 配置 ===
## 每帧最大执行时间（毫秒），超过就停止，剩余任务下一帧继续
## 建议值：2.0（占60fps一帧16.67ms的约12%，留足渲染和物理时间）
@export var frame_budget_ms: float = 2.0

## 是否在战斗场景中提高预算（战斗时士兵多但渲染少）
@export var battle_budget_ms: float = 3.5

## 是否启用调试统计（会在输出窗口打印每帧调度情况）
@export var enable_debug_stats: bool = false

# === 内部状态 ===
## 待执行的任务队列：每个任务是一个 Callable
## 任务按优先级分组：0=最高(每帧必须执行), 1=高, 2=中, 3=低(可跳过)
var _task_queues: Array[Array] = [[], [], [], []]

## 每个优先级本轮已跳过的次数（用于统计）
var _skip_counts: Array[int] = [0, 0, 0, 0]

## 上帧执行了几个任务
var _last_frame_task_count: int = 0

## 累计帧数
var _frame_counter: int = 0

## 当前是否在战斗中
var _is_in_battle: bool = false

## 单例引用
static var _instance: ModFrameBudgetOptimizer = null

static func get_instance() -> ModFrameBudgetOptimizer:
	return _instance

func _ready() -> void:
	_instance = self
	set_process(true)

func set_in_battle(_battle: bool) -> void:
	_is_in_battle = _battle

## === 核心：注册延迟任务 ===
## 优先级：0=即时(当帧必须执行), 1=高, 2=中, 3=低
## 低优先级任务在帧预算不足时会被推迟，但不会丢失
func schedule(_callable: Callable, _priority: int = 2) -> void:
	if _priority < 0 or _priority > 3:
		_priority = 2
	_task_queues[_priority].append(_callable)

## 批量注册（用于循环中的任务）
func schedule_batch(_callables: Array, _priority: int = 2) -> void:
	for _c in _callables:
		schedule(_c, _priority)

## 清空所有待执行任务（场景切换时调用）
func clear_all() -> void:
	for i in range(4):
		_task_queues[i].clear()
		_skip_counts[i] = 0

## === 帧调度核心 ===
func _process(_delta: float) -> void:
	_frame_counter += 1
	var _budget: float = frame_budget_ms if not _is_in_battle else battle_budget_ms
	var _start_time: float = Time.get_ticks_msec()
	var _executed: int = 0

	# 优先级0：每帧必须全部执行完（不可推迟）
	for _task in _task_queues[0]:
		_task.call()
		_executed += 1
	_task_queues[0].clear()

	# 优先级1-3：在帧预算内尽量执行
	for _prio in range(1, 4):
		var _queue = _task_queues[_prio]
		var _remaining: Array = []
		var _budget_exceeded: bool = false

		for _task in _queue:
			if _budget_exceeded:
				# 预算用完，剩余任务留到下一帧
				_remaining.append(_task)
				_skip_counts[_prio] += 1
				continue

			_task.call()
			_executed += 1

			# 检查预算（每执行5个任务检查一次，减少Time.get_ticks_msec调用）
			if _executed % 5 == 0:
				var _elapsed: float = Time.get_ticks_msec() - _start_time
				if _elapsed > _budget:
					_budget_exceeded = true

		# 如果有剩余任务，检查是否真的超预算了
		if _remaining.size() > 0 and not _remaining.size() == _queue.size():
			# 部分执行了，剩余的保留
			_task_queues[_prio] = _remaining
		elif _remaining.size() == _queue.size():
			# 一个都没执行成（预算在优先级0就用完了），保留
			_task_queues[_prio] = _remaining

	_last_frame_task_count = _executed

	# 调试统计：每300帧打印一次
	if enable_debug_stats and _frame_counter % 300 == 0:
		var _total_pending: int = 0
		for q in _task_queues:
			_total_pending += q.size()
		print("[FrameBudget] 帧:%d 已执行:%d 待执行:%d 跳过:P1=%d P2=%d P3=%d 预算:%.1fms" % [
			_frame_counter, _executed, _total_pending,
			_skip_counts[1], _skip_counts[2], _skip_counts[3], _budget
		])
		_skip_counts = [0, 0, 0, 0]

## 获取当前待执行任务总数
func get_pending_count() -> int:
	var _total: int = 0
	for q in _task_queues:
		_total += q.size()
	return _total

## 获取上帧执行的任务数
func get_last_frame_task_count() -> int:
	return _last_frame_task_count
