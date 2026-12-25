extends Node2D
# DamageRoot follows the rider even on dismount. Only the glyph layout is shared.
const THEME = preload("res://tres/fontTheme/font_2.tres")
const DURATION := 0.8
const SPEED := 1.1
const OUTLINE := Color(1, 0.945098, 0.462745, 1)
const CRIT := Color("FF4500")
static var _layouts: Dictionary = {}
var _items: Array[RID] = []
var _times: Array[float] = []

func _ready() -> void:
    set_process(false)

func damage(amount, crit, extra) -> void:
    var msg := str(-amount)
    if extra != null:
        msg += str(-extra)
    popup(msg, CRIT if crit else Color.WHITE, crit)

func popup(msg: String, tint: Color, crit := false) -> void:
    # A hit can be deferred until after the corpse cleaner detaches this root.
    if not is_inside_tree():
        return
    var key := ("!" + msg) if crit else msg
    var line: TextLine = _layouts.get(key)
    if line == null:
        line = TextLine.new()
        line.add_string(msg, THEME.default_font, 18 if crit else THEME.default_font_size)
        if _layouts.size() >= 512:
            _layouts.clear()
        _layouts[key] = line
    # Original label has a centered 64 x 26 minimum box and grows to fit long text.
    var size := line.get_size()
    var origin := Vector2(maxf(0, floorf((64 - size.x) * 0.5)), maxf(0, (26 - size.y) * 0.5))
    var item := RenderingServer.canvas_item_create()
    RenderingServer.canvas_item_set_parent(item, get_canvas_item())
    RenderingServer.canvas_item_set_use_parent_material(item, true)
    RenderingServer.canvas_item_set_transform(item, Transform2D(0, Vector2(-32, -12)))
    if crit:
        line.draw_outline(item, origin, 4, OUTLINE)
    line.draw(item, origin, tint)
    _items.append(item)
    _times.append(0.0)
    set_process(true)

func _process(delta: float) -> void:
    for i in range(_items.size() - 1, -1, -1):
        var t := _times[i] + delta * SPEED
        if t >= DURATION:
            RenderingServer.free_rid(_items[i])
            _items.remove_at(i)
            _times.remove_at(i)
        else:
            _times[i] = t
            var pos := Vector2(-32, floorf(lerpf(-12, -35, t / DURATION) + 0.5))
            RenderingServer.canvas_item_set_transform(_items[i], Transform2D(0, pos))
    if _items.is_empty():
        set_process(false)

func _exit_tree() -> void:
    for item in _items:
        RenderingServer.free_rid(item)
    _items.clear()
    _times.clear()
    set_process(false)
