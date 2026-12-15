# M1 UI 组件 2/3: 变化量标签（箭头 + 变化量，可带「上期 X → 本期 Y」）
#
# 涨绿跌红。箭头是 Polygon2D 画的三角形，不依赖图片，也不依赖字体里有没有 ▲▼ 字形。
# 场景根节点是 HBoxContainer，本脚本 extends HBoxContainer —— 必须从 .tscn 实例化。
#
# 用法：
#   const DELTA = preload("res://tscn/game/interface/ws/DeltaLabel.tscn")
#   var _node := DELTA.instantiate()
#   _row.add_child(_node)
#   _node.set_compare(1440, 1200)     # 本期 1,440，上期 1,200 -> 绿 ▲ +240
#   _node.set_delta(-300)             # 只给变化量 -> 红 ▼ -300
#   _node.show_compare = true         # 加上「上期 1,200 → 本期 1,440」
#   _node.invert_color = true         # 支出行用：涨=红、跌=绿
#   _node.clear()                     # 预留行没有数据：整行隐藏
class_name DeltaLabel
extends HBoxContainer

## 是否显示箭头
@export var show_arrow: bool = true
## 是否显示「上期 X → 本期 Y」（只在 set_compare 之后才有内容）
@export var show_compare: bool = false
## 数字是否加千分位
@export var use_thousands_separator: bool = true
## 反色：支出行用，涨=红、跌=绿。默认涨=绿、跌=红。
@export var invert_color: bool = false
## 变化量为 0 时显示的文字
@export var flat_text: String = "持平"
## 变化量数字后面的后缀，例如 "%"（持平时不用后缀）
@export var suffix: String = ""
## 对比行模板，{0}=上期，{1}=本期
@export var compare_template: String = "上期 {0} → 本期 {1}"
## 涨：CommonConstants.COLOR_ENUM.GREEN
@export var color_up: Color = Color(0.25, 0.74, 0.25, 1)
## 跌：CommonConstants.COLOR_ENUM.RED
@export var color_down: Color = Color(0.9, 0.27, 0.35, 1)
## 平：CommonConstants.COLOR_ENUM.GRAY
@export var color_flat: Color = Color(0.74, 0.74, 0.74, 1)
## 对比行文字色：CommonConstants.COLOR_ENUM.SHALLOW_WHITE
@export var color_compare: Color = Color(0.8, 0.8, 0.8, 1)

@onready var arrow_node: Control = $Arrow
@onready var triangle_node: Polygon2D = $Arrow/Triangle
@onready var delta_node: Label = $Delta
@onready var compare_node: Label = $Compare

var _delta: int = 0
var _current: int = 0
var _previous: int = 0
var _has_compare: bool = false


## 只给变化量
func set_delta(_delta_value: int) -> void:
	_delta = _delta_value
	_has_compare = false
	show()
	_refresh()


## 给本期和上期，变化量自己算；show_compare 为真时显示「上期 X → 本期 Y」
func set_compare(_current_value: int, _previous_value: int) -> void:
	_delta = _current_value - _previous_value
	_current = _current_value
	_previous = _previous_value
	_has_compare = true
	show()
	_refresh()


## 没有数据（预留行）：整行隐藏
func clear() -> void:
	_delta = 0
	_has_compare = false
	hide()


## 当前变化量
func get_delta() -> int:
	return _delta


func _refresh() -> void:
	var _color: Color = _pick_color(_delta)
	arrow_node.visible = show_arrow
	triangle_node.color = _color
	triangle_node.polygon = _arrow_points(_delta)
	delta_node.text = _format_delta(_delta)
	delta_node.modulate = _color
	compare_node.visible = show_compare and _has_compare
	if compare_node.visible:
		compare_node.text = _format_compare()
		compare_node.modulate = color_compare


func _pick_color(_delta_value: int) -> Color:
	if _delta_value == 0:
		return color_flat
	if _delta_value > 0:
		return color_down if invert_color else color_up
	return color_up if invert_color else color_down


func _format_delta(_delta_value: int) -> String:
	if _delta_value == 0:
		return flat_text
	var _sign: String = "+" if _delta_value > 0 else ""
	return _sign + _format_amount(_delta_value) + suffix


func _format_compare() -> String:
	# 用 {0} {1} 占位符，和 MessageConstants / StringUtils.replace 的写法一致。
	# 不用 GDScript 的 % 格式化：那是 %s / %d 语法，不认 {0}。
	return compare_template.replace("{0}", _format_amount(_previous)) \
			.replace("{1}", _format_amount(_current))

## 箭头三角形：涨=朝上，跌=朝下，平=横条。尺寸取 Arrow 节点的最小尺寸。
func _arrow_points(_delta_value: int) -> PackedVector2Array:
	var _w: float = maxf(arrow_node.custom_minimum_size.x, 1.0)
	var _h: float = maxf(arrow_node.custom_minimum_size.y, 1.0)
	if _delta_value > 0:
		return PackedVector2Array([Vector2(_w * 0.5, 0.0), Vector2(_w, _h), Vector2(0.0, _h)])
	if _delta_value < 0:
		return PackedVector2Array([Vector2(0.0, 0.0), Vector2(_w, 0.0), Vector2(_w * 0.5, _h)])
	return PackedVector2Array([
		Vector2(0.0, _h * 0.35), Vector2(_w, _h * 0.35),
		Vector2(_w, _h * 0.65), Vector2(0.0, _h * 0.65),
	])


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
