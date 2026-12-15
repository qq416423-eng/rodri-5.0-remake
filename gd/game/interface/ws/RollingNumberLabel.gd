# M1 UI 组件 1/3: 数字滚动标签
#
# 金额从旧值滚到新值（默认 0.8 秒），整数、千分位分隔、负数带减号。
# 场景根节点是 Label，本脚本 extends Label —— 必须从 .tscn 实例化，不要用 .new()。
#
# 用法：
#   const ROLLING = preload("res://tscn/game/interface/ws/RollingNumberLabel.tscn")
#   var _node := ROLLING.instantiate()
#   _parent.add_child(_node)
#   _node.suffix = " 德里"
#   _node.set_value(1240)              # 从当前显示值滚到 1,240
#   _node.set_value_instant(1240)      # 不滚动，直接落值（首次显示用）
#   _node.roll_finished.connect(func(_v): print("滚完了 ", _v))
#
# 颜色走 modulate，和 EGMoneyInterface / CommonUtils.set_text 的做法一致。
class_name RollingNumberLabel
extends Label

## 滚动结束（参数是最终值）。set_value_instant 不发这个信号。
signal roll_finished(value: int)

## 目标值。场景里摆的是初始值；运行中用 set_value() / set_value_instant() 改。
@export var value: int = 0
## 前缀（放在正负号之后），例如 "" 或 "现金 "
@export var prefix: String = ""
## 后缀，例如 " 德里"
@export var suffix: String = ""
## 滚动时长（秒）。仓库里已有 EconomyConfig.ROLL_DURATION = 0.8，集成时可在场景里覆盖。
@export var duration: float = 0.8
## 数字是否加千分位
@export var use_thousands_separator: bool = true
## 正数是否显示 + 号
@export var show_plus_sign: bool = false
## 按正负自动上色：正=color_up，负=color_down，0=进树时标签自己的颜色
@export var color_by_sign: bool = false
## 涨/赚：CommonConstants.COLOR_ENUM.GREEN
@export var color_up: Color = Color(0.25, 0.74, 0.25, 1)
## 跌/亏：CommonConstants.COLOR_ENUM.RED
@export var color_down: Color = Color(0.9, 0.27, 0.35, 1)

## 屏幕上当前显示的数（滚动中是中间值）
var _display_value: float = 0.0
var _tween: Tween = null
var _base_color: Color = Color.WHITE


func _ready() -> void:
	_base_color = modulate
	_display_value = float(value)
	_refresh()


## 滚到新值。
## 在树里、值有变化、duration > 0 时才滚动；
## 不在树里（比如 add_child 之前调用）直接落值，不建 Tween。
func set_value(_new_value: int) -> void:
	var _from: float = _display_value
	value = _new_value
	_kill_tween()
	if not is_inside_tree() or duration <= 0.0 or is_equal_approx(_from, float(_new_value)):
		_display_value = float(_new_value)
		_refresh()
		roll_finished.emit(value)
		return
	# 先按目标值上色（数字还在旧值，下一帧才开始滚）
	_refresh()
	_tween = create_tween()
	# 界面打开时游戏会暂停，滚动必须照常走（和 Tip.gd / LocationEnterInterface.gd 一致）
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_method(_on_roll_step, _from, float(_new_value), duration) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_roll_finished)


## 不滚动，直接落值（首次显示、列表重建时用）。不发 roll_finished。
func set_value_instant(_new_value: int) -> void:
	_kill_tween()
	value = _new_value
	_display_value = float(_new_value)
	_refresh()


## 是否正在滚
func is_rolling() -> bool:
	return _tween != null and _tween.is_valid()


## 手动上色；之后不再按正负自动变色
func set_color(_color: Color) -> void:
	color_by_sign = false
	modulate = _color


func _on_roll_step(_step_value) -> void:
	_display_value = float(_step_value)
	_refresh()


func _on_roll_finished() -> void:
	_tween = null
	_display_value = float(value)
	_refresh()
	roll_finished.emit(value)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _refresh() -> void:
	var _shown: int = int(round(_display_value))
	var _sign: String = "+" if show_plus_sign and _shown > 0 else ""
	text = _sign + prefix + format_amount(_shown, use_thousands_separator) + suffix
	if color_by_sign:
		# 颜色跟目标值走，不跟滚动中的中间值走，避免中途闪色
		_apply_sign_color(value)


func _apply_sign_color(_signed_value: int) -> void:
	if _signed_value > 0:
		modulate = color_up
	elif _signed_value < 0:
		modulate = color_down
	else:
		modulate = _base_color


## 金额格式：千分位分隔，负数带减号。
## 1234567 -> "1,234,567"；-1240 -> "-1,240"；0 -> "0"
static func format_amount(_amount: int, _use_separator: bool = true) -> String:
	var _digits: String = str(_amount)
	var _negative: bool = _digits.begins_with("-")
	if _negative:
		_digits = _digits.substr(1)
	var _out: String = ""
	var _count: int = 0
	for _i in range(_digits.length() - 1, -1, -1):
		if _use_separator and _count > 0 and _count % 3 == 0:
			_out = "," + _out
		_out = _digits[_i] + _out
		_count += 1
	return ("-" + _out) if _negative else _out
