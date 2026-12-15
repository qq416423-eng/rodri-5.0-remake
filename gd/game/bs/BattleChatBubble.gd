class_name BattleChatBubble extends RefCounted

# 气泡独立淡出，快速连续发言也不产生额外场景节点。
const LEFT = preload("res://tscn/game/bs/ChatLeft.tres")
const RIGHT = preload("res://tscn/game/bs/ChatRight.tres")
const THEME = preload("res://tres/fontTheme/font_2.tres")
const UNLIT = preload("res://tres/LightNoEffect.tres")

var _canvas: RID
var _origin: Vector2
var _elapsed := 0.0
var _started := false
var _duration := 0.0
var _left := false

enum LEFT_OR_RIGHT_ENUM{
    LEFT, 
    RIGHT
}

enum BACKGROUND_COLOR_ENUM{
    DEFAULT, 
    RED, 
    GREEN
}

var is_hiding := false

func _init(host: Node2D, origin: Vector2):
    _origin = origin
    _canvas = RenderingServer.canvas_item_create()
    RenderingServer.canvas_item_set_parent(_canvas, host.get_canvas_item())
    RenderingServer.canvas_item_set_z_index(_canvas, 100)
    RenderingServer.canvas_item_set_material(_canvas, UNLIT.get_rid())

func clear() -> void:
    if _canvas.is_valid():
        RenderingServer.free_rid(_canvas)
        _canvas = RID()

func change_zoom(zoom: Vector2) -> void:
    var scale := maxf(1, 1.0 / zoom.x)
    RenderingServer.canvas_item_set_transform(_canvas, Transform2D(0, Vector2.ONE * scale, 0, _origin))

func init(
    _content: String, _seconds: float, 
    _left_or_right_enum: LEFT_OR_RIGHT_ENUM = LEFT_OR_RIGHT_ENUM.LEFT, 
    _background_color_enum: BACKGROUND_COLOR_ENUM = BACKGROUND_COLOR_ENUM.DEFAULT
) -> void :
    _left = _left_or_right_enum == LEFT_OR_RIGHT_ENUM.LEFT
    _duration = _seconds
    var panel: StyleBoxTexture = (LEFT if _left else RIGHT).duplicate()
    match _background_color_enum:
        BACKGROUND_COLOR_ENUM.RED:
            panel.modulate_color = Color("FFB3B3")
        BACKGROUND_COLOR_ENUM.GREEN:
            panel.modulate_color = Color("B3FFB3")
        _:
            panel.modulate_color = Color("f0e0b0")
    var text := tr(_content)
    var font: Font = THEME.default_font
    var size: int = THEME.default_font_size
    var extent := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).ceil()
    var rect_size := (extent + panel.get_minimum_size()).max(Vector2(26 if _left else 30, 32))
    var corner := Vector2(-rect_size.x if _left else 0.0, -32)
    panel.draw(_canvas, Rect2(corner, rect_size))
    var at := corner + panel.get_offset() + Vector2(0, font.get_ascent(size) + 1)
    font.draw_multiline_string(_canvas, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, -1, Color(0.243137, 0.152941, 0.137255, 1))
    _opacity(0.0 if _left else 1.0)

func _opacity(alpha: float) -> void:
    RenderingServer.canvas_item_set_modulate(_canvas, Color(1, 1, 1, alpha))

func tick(delta: float) -> bool:
    if not _started:
        _started = true
        return false
    _elapsed += delta
    if is_hiding:
        _opacity(maxf(0, 1.0 - _elapsed / 0.2))
        return _elapsed >= 0.2
    if _elapsed >= _duration + 0.2:
        chide()
    elif _left and _elapsed < 0.25:
        _opacity(minf(1, _elapsed / 0.2))
    return false

func chide() -> void:
    if is_hiding:
        return
    is_hiding = true
    _started = false
    _elapsed = 0.0
