# M1 UI 组件 3/3: 飘字
#
# 在指定位置飘出一段文字，约 1 秒后上浮、淡出、自毁。涨绿跌红。
# 做法参考 BubbleTip（播完自己 queue_free），但不继承它：
#   - 用 Tween 驱动，不用 AnimationPlayer（场景文件更简单）
#   - 文字居中在飘字原点，调用方给的就是「文字中心落在哪」
#   - 金额自带千分位和正负号
# 场景根节点是 Control，本脚本 extends Control —— 必须从 .tscn 实例化。
#
# 用法（每次飘字 instantiate 一个新的，播完自毁）：
#   const FLOATING = preload("res://tscn/game/interface/ws/FloatingText.tscn")
#   var _node := FLOATING.instantiate()
#   _node.pop_amount(_layer, _target.global_position, 240)    # 绿 +240
#   _node.pop_amount(_layer, _target.global_position, -1250)  # 红 -1,250
#   _node.pop(_layer, _pos, "军饷已发", 0)                     # 灰，文字自己给
#
# _layer 必须是非容器节点（Control / CanvasLayer / 界面根）。
# 容器（VBoxContainer 等）会重排子节点位置，飘字会被挤走。
class_name FloatingText
extends Control

## 播完（已经淡出完、即将自毁）
signal finished

## 总时长（秒）。仓库里已有 EconomyConfig.FLOAT_TEXT_DURATION = 1.0
@export var lifetime: float = 1.0
## 淡出时长（秒），从 lifetime - fade_time 开始淡
@export var fade_time: float = 0.4
## 上浮距离（像素）
@export var rise_distance: float = 40.0
## 金额是否加千分位
@export var use_thousands_separator: bool = true
## 是否给文字垫一块半透明底（飘在地图上时用；飘在深色面板里不需要）
@export var show_background: bool = false
@export var background_color: Color = Color(0.05, 0.06, 0.08, 0.7)
## 涨：CommonConstants.COLOR_ENUM.GREEN
@export var color_up: Color = Color(0.25, 0.74, 0.25, 1)
## 跌：CommonConstants.COLOR_ENUM.RED
@export var color_down: Color = Color(0.9, 0.27, 0.35, 1)
## 平：CommonConstants.COLOR_ENUM.GRAY
@export var color_flat: Color = Color(0.74, 0.74, 0.74, 1)

@onready var label_node: Label = $Label

var _tween: Tween = null


## 飘出文字。_trend: 1=涨（绿），-1=跌（红），0=平（灰）。
func pop(_parent: Node, _global_pos: Vector2, _text: String, _trend: int = 1) -> void:
	if _parent == null:
		push_warning("FloatingText.pop: _parent 为空，飘字不显示")
		queue_free()
		return
	_parent.add_child(self)
	global_position = _global_pos
	label_node.text = _text
	label_node.modulate = _pick_color(_trend)
	if show_background:
		label_node.add_theme_stylebox_override("normal", _flat(background_color))
	_start()


## 飘出金额：正数带 + 号，负数带 - 号，千分位分隔；颜色按正负自动取。
func pop_amount(_parent: Node, _global_pos: Vector2, _amount: int, _suffix: String = "") -> void:
	var _sign: String = "+" if _amount > 0 else ""
	var _text: String = _sign + _format_amount(_amount) + _suffix
	var _trend: int = 1 if _amount > 0 else (-1 if _amount < 0 else 0)
	pop(_parent, _global_pos, _text, _trend)


func _start() -> void:
	_tween = create_tween()
	# 界面打开时游戏会暂停，飘字必须照常走（和 Tip.gd 一致）
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.set_parallel(true)
	_tween.tween_property(self, "position:y", position.y - rise_distance, lifetime) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 0.0, minf(fade_time, lifetime)) \
			.set_delay(maxf(lifetime - fade_time, 0.0))
	_tween.chain().tween_callback(_on_finished)


func _on_finished() -> void:
	_tween = null
	finished.emit()
	queue_free()


func _pick_color(_trend: int) -> Color:
	if _trend > 0:
		return color_up
	if _trend < 0:
		return color_down
	return color_flat


func _flat(_bg: Color) -> StyleBoxFlat:
	var _sb: StyleBoxFlat = StyleBoxFlat.new()
	_sb.bg_color = _bg
	_sb.set_corner_radius_all(4)
	_sb.content_margin_left = 6
	_sb.content_margin_right = 6
	_sb.content_margin_top = 2
	_sb.content_margin_bottom = 2
	return _sb


# 金额格式：千分位分隔，负数带减号（和 RollingNumberLabel.format_amount 相同。
# 各组件自带一份，组件之间不互相引用，单独拷走也能用）
static func _format_amount(_amount: int) -> String:
	var _digits: String = str(_amount)
	var _negative: bool = _digits.begins_with("-")
	if _negative:
		_digits = _digits.substr(1)
	var _out: String = ""
	var _count: int = 0
	for _i in range(_digits.length() - 1, -1, -1):
		if _count > 0 and _count % 3 == 0:
			_out = "," + _out
		_out = _digits[_i] + _out
		_count += 1
	return ("-" + _out) if _negative else _out
