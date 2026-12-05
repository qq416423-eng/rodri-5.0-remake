# 成就通知 - v4 架构
# 无 class_name, 通过 load() 由 AchievementManager 加载
# 通知从屏幕上方滑入, 停留在屏幕水平居中、上方区域

extends Control

var _card_panel: Panel
var _title_label: Label
var _desc_label: Label
var _icon_label: Label
var _name_label: Label
var _timer: float = 0.0
var _is_showing: bool = false
var _slide_state: int = 0

const CARD_W = 340.0
const CARD_H = 100.0


func _ready() -> void:
	_card_panel = Panel.new()
	_card_panel.size = Vector2(CARD_W, CARD_H)
	# 初始放在屏幕外上方
	_card_panel.position = Vector2(-9999, -9999)
	add_child(_card_panel)

	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.15, 0.95)
	sb.border_color = Color(0.85, 0.7, 0.3, 1.0)
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_card_panel.add_theme_stylebox_override("panel", sb)

	_icon_label = Label.new()
	_icon_label.text = "[!]"
	_icon_label.position = Vector2(12, 10)
	_icon_label.add_theme_font_size_override("font_size", 28)
	_icon_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_card_panel.add_child(_icon_label)

	_title_label = Label.new()
	_title_label.text = "成就解锁"
	_title_label.position = Vector2(50, 8)
	_title_label.add_theme_font_size_override("font_size", 14)
	_title_label.add_theme_color_override("font_color", Color(0.8, 0.7, 0.3))
	_card_panel.add_child(_title_label)

	_name_label = Label.new()
	_name_label.position = Vector2(50, 28)
	_name_label.add_theme_font_size_override("font_size", 18)
	_name_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_card_panel.add_child(_name_label)

	_desc_label = Label.new()
	_desc_label.position = Vector2(50, 55)
	_desc_label.add_theme_font_size_override("font_size", 12)
	_desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	_card_panel.add_child(_desc_label)

	_card_panel.visible = false


func show_notice(_achievement) -> void:
	var _name = _achievement.get("name", "???")
	var _desc = _achievement.get("desc", "")

	_name_label.text = _name
	_desc_label.text = _desc

	_card_panel.visible = true
	_slide_state = 1
	_timer = 0.0
	_is_showing = true


func _process(_delta: float) -> void:
	if not _is_showing:
		return

	var _screen_size = get_viewport().get_visible_rect().size
	# 水平居中
	var _target_x = (_screen_size.x - CARD_W) / 2.0
	# 停留在屏幕上方 (距顶部 60px)
	var _target_y = 60.0
	# 从屏幕上方滑入
	var _start_y = -CARD_H - 20.0

	match _slide_state:
		1:  # sliding in
			_timer += _delta
			var _p = min(_timer / 0.3, 1.0)
			_card_panel.position.x = _target_x
			_card_panel.position.y = lerp(_start_y, _target_y, 1.0 - (1.0 - _p) * (1.0 - _p))
			if _p >= 1.0:
				_slide_state = 2
				_timer = 0.0
		2:  # holding
			_timer += _delta
			_card_panel.position.x = _target_x
			_card_panel.position.y = _target_y
			if _timer >= 3.0:
				_slide_state = 3
				_timer = 0.0
		3:  # sliding out
			_timer += _delta
			var _p2 = min(_timer / 0.3, 1.0)
			_card_panel.position.x = _target_x
			_card_panel.position.y = lerp(_target_y, _start_y, _p2 * _p2)
			if _p2 >= 1.0:
				_slide_state = 0
				_is_showing = false
				_card_panel.visible = false


func is_idle() -> bool:
	return not _is_showing and _slide_state == 0
