extends RefCounted

# 同一士兵的同层反馈共用一个 CanvasItem。伤害、图标和受击动画各自计时，
# 同时命中不合并数值、不丢帧，也不为每次命中新增场景节点。
const THEME = preload("res://tres/fontTheme/font_2.tres")
const UNLIT = preload("res://tres/LightNoEffect.tres")
enum Layer { ICON, TAG, TEXT, DAMAGE, WAIT, HIT, BUFF, FOCUS, ATTACHED }
var _layers := {}
var _host: Node2D
var _offset: Vector2
var _chats: Array[BattleChatBubble] = []
var _icons: Array[Icon] = []
var _numbers: Array[Number] = []
var _effects: Array[Effect] = []
var _attached: Array[Attachment] = []

class Attachment:
    var texture: Texture2D
    var transform: Transform2D
    var age := 0.0

var _frames: SpriteFrames
var _tag_alpha := 1.0

class Icon:
    var texture: Texture2D
    var age := 0.0
    var started := false

class Number:
    var text: String
    var tint: Color
    var critical: bool
    var age := 0.0
    var started := false
    var baseline: Vector2
    var size: int

class Effect:
    var animation: StringName
    var frame := 0
    var progress := 0.0
    var layer: int

func _init(host: Node2D, offset: Vector2, frames: SpriteFrames):
    _host = host
    _offset = offset
    _frames = frames

func _layer(order: int) -> RID:
    if not _layers.has(order):
        var canvas := RenderingServer.canvas_item_create()
        if order == Layer.FOCUS:
            # 焦点圈跟随下层镜像，在阴影后、选择圈前。
            var bottom := _host.get_node("ShapeBottom") as Node2D
            RenderingServer.canvas_item_set_parent(canvas, bottom.get_canvas_item())
            RenderingServer.canvas_item_set_draw_index(canvas, -1)
        else:
            RenderingServer.canvas_item_set_parent(canvas, _host.get_canvas_item())
            RenderingServer.canvas_item_set_draw_index(canvas, 100 + order)
        if order != Layer.HIT:
            RenderingServer.canvas_item_set_material(canvas, UNLIT.get_rid())
        _layers[order] = canvas
    return _layers[order]

func chat(origin: Vector2) -> BattleChatBubble:
    for previous in _chats:
        previous.chide()
    var bubble := BattleChatBubble.new(_host, origin)
    _chats.append(bubble)
    _host.set_process(true)
    return bubble

func clear() -> void:
    for bubble in _chats:
        bubble.clear()
    _chats.clear()
    for canvas in _layers.values():
        RenderingServer.free_rid(canvas)
    _layers.clear()
    _icons.clear()
    _numbers.clear()
    _effects.clear()
    _attached.clear()

func icon(texture: Texture2D) -> void:
    if texture == null:
        return
    var item := Icon.new()
    item.texture = texture
    _icons.append(item)
    _host.set_process(true)

func fade_tags(alpha: float) -> void:
    _tag_alpha = alpha
    for order in [Layer.ICON, Layer.TAG]:
        if _layers.has(order):
            RenderingServer.canvas_item_set_modulate(_layers[order], Color(1, 1, 1, alpha))

func number(text: String, tint: Color, critical := false) -> void:
    var item := Number.new()
    item.text = text
    item.tint = tint
    item.critical = critical
    item.size = 18 if critical else THEME.default_font_size
    var font: Font = THEME.default_font
    var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, item.size)
    # 原 Label 左上角 (-32,-12)，最小尺寸 64×26，水平垂直居中。
    item.baseline = _offset + Vector2(-32, -48) + Vector2(
        floorf(maxf(0, 64 - extent.x) * 0.5),
        floorf(maxf(0, 26 - extent.y) * 0.5) + font.get_ascent(item.size))
    _numbers.append(item)
    _host.set_process(true)
    _draw_numbers()

func _draw_numbers() -> void:
    var canvas := _layer(Layer.TEXT)
    RenderingServer.canvas_item_clear(canvas)
    var font: Font = THEME.default_font
    for item in _numbers:
        var at := item.baseline
        var y := -23.0 * item.age / 0.8
        if _host.get_viewport().gui_snap_controls_to_pixels:
            y = floorf(y + 0.5)
        RenderingServer.canvas_item_add_set_transform(canvas, Transform2D(0, Vector2(0, y)))
        if item.critical:
            font.draw_string_outline(canvas, at, item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, item.size, 4, Color(1, 0.945098, 0.462745, 1))
        font.draw_string(canvas, at, item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, item.size, item.tint)

func _draw_icons() -> void:
    var canvas := _layer(Layer.ICON)
    RenderingServer.canvas_item_clear(canvas)
    fade_tags(_tag_alpha)
    for item in _icons:
        var alpha := minf(1, minf(item.age, 1.4 - item.age) / 0.2)
        item.texture.draw(canvas, _offset + Vector2(0, -56) - item.texture.get_size() * 0.5, Color(1, 1, 1, alpha))

func effect(animation: StringName, layer: int) -> Effect:
    var item := Effect.new()
    item.animation = animation
    item.layer = layer
    _effects.append(item)
    _draw_effects(layer)
    _host.set_process(true)
    return item

func stop_effect(item: Effect) -> void:
    _effects.erase(item)
    _draw_effects(item.layer)

func _draw_effects(layer: int) -> void:
    var canvas := _layer(layer)
    RenderingServer.canvas_item_clear(canvas)
    var center := Vector2.ZERO
    match layer:
        Layer.HIT:
            center = _offset + Vector2(0, -14)
        Layer.BUFF:
            center = Vector2(0, 16)
        Layer.TAG:
            center = _offset + Vector2(0, -56)
            fade_tags(_tag_alpha)
        Layer.DAMAGE:
            center = _offset + Vector2(0, -36)
        Layer.FOCUS:
            center = -_offset
    for item in _effects:
        if item.layer == layer:
            var tex := _frames.get_frame_texture(item.animation, item.frame)
            if tex != null:
                tex.draw(canvas, center - tex.get_size() * 0.5)

func draw_wait(texture: Texture2D, frame: int) -> void:
    var canvas := _layer(Layer.WAIT)
    RenderingServer.canvas_item_clear(canvas)
    var size := texture.get_size() / Vector2(10, 1)
    texture.draw_rect_region(canvas, Rect2(Vector2(0, -44) - size * 0.5, size),
        Rect2(Vector2(frame * size.x, 0), size))

func hide_wait() -> void:
    if _layers.has(Layer.WAIT):
        RenderingServer.canvas_item_clear(_layers[Layer.WAIT])

# 命中后留在角色身上的贴图跟随 Shape 的移动和镜像。共用一层，
# 仍然逐个保留各自的位置、朝向、10 秒停留时间及 0.3 秒淡出。
func attach(shape: Node2D, texture: Texture2D, point: Vector2, angle: float) -> void:
    if texture == null:
        return
    if not _layers.has(Layer.ATTACHED):
        var canvas := RenderingServer.canvas_item_create()
        RenderingServer.canvas_item_set_parent(canvas, shape.get_canvas_item())
        RenderingServer.canvas_item_set_draw_index(canvas, 100)
        _layers[Layer.ATTACHED] = canvas
    var item := Attachment.new()
    item.texture = texture
    item.transform = Transform2D(-angle - PI if shape.scale.x < 0 else angle, shape.to_local(point))
    _attached.append(item)
    _draw_attached()
    _host.set_process(true)

func _draw_attached() -> void:
    var canvas: RID = _layers[Layer.ATTACHED]
    RenderingServer.canvas_item_clear(canvas)
    for item in _attached:
        RenderingServer.canvas_item_add_set_transform(canvas, item.transform)
        var opacity := clampf((10.3 - item.age) / 0.3, 0.0, 1.0)
        item.texture.draw(canvas, -item.texture.get_size() * 0.5, Color(1, 1, 1, opacity))

func fade_attached() -> void:
    if _layers.has(Layer.ATTACHED):
        _host.create_tween().tween_method(_set_attached_alpha, 1.0, 0.0, 0.3)

func _set_attached_alpha(alpha: float) -> void:
    if _layers.has(Layer.ATTACHED):
        RenderingServer.canvas_item_set_modulate(_layers[Layer.ATTACHED], Color(1, 1, 1, alpha))

func tick(delta: float) -> void:
    for i in range(_chats.size() - 1, -1, -1):
        if _chats[i].tick(delta):
            _chats[i].clear()
            _chats.remove_at(i)
    var redraw := false
    for i in range(_attached.size() - 1, -1, -1):
        _attached[i].age += delta
        if _attached[i].age > 10.0:
            redraw = true
            if _attached[i].age >= 10.3:
                _attached.remove_at(i)
    if redraw:
        _draw_attached()
    if not _icons.is_empty():
        for i in range(_icons.size() - 1, -1, -1):
            # 与 AnimationPlayer 一致，首次更新采样第 0 帧。
            if not _icons[i].started:
                _icons[i].started = true
                continue
            _icons[i].age += delta
            if _icons[i].age >= 1.4:
                _icons.remove_at(i)
        _draw_icons()
    if not _numbers.is_empty():
        for i in range(_numbers.size() - 1, -1, -1):
            # 与 AnimationPlayer 一致，首次更新采样第 0 帧。
            if not _numbers[i].started:
                _numbers[i].started = true
                continue
            _numbers[i].age += delta * 1.1
            if _numbers[i].age >= 0.8:
                _numbers.remove_at(i)
        _draw_numbers()
    var dirty := 0
    for i in range(_effects.size() - 1, -1, -1):
        var item := _effects[i]
        var anim := item.animation
        item.progress += delta * _frames.get_animation_speed(anim)
        while item.progress > _frames.get_frame_duration(anim, item.frame):
            item.progress -= _frames.get_frame_duration(anim, item.frame)
            dirty |= 1 << item.layer
            item.frame += 1
            if item.frame >= _frames.get_frame_count(anim):
                if _frames.get_animation_loop(anim):
                    item.frame = 0
                else:
                    _effects.remove_at(i)
                    break
    if dirty:
        for layer in [Layer.TAG, Layer.DAMAGE, Layer.HIT, Layer.BUFF, Layer.FOCUS]:
            if dirty & (1 << layer):
                _draw_effects(layer)
    if _chats.is_empty() and _icons.is_empty() and _numbers.is_empty() and _effects.is_empty() and _attached.is_empty():
        _host.set_process(false)
