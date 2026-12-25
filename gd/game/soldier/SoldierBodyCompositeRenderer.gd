# RND-A: 搬运自v60x（rodri-src/v60x/game/soldier/SoldierBodyCompositeRenderer.gd），逻辑原样搬运，未改动。
# RND-A: 本文件是士兵身体合成渲染核心：把 Body/Hair/Armour/Helmet/Blood + 影子 + ViceWeapon/MainWeapon
#         烘焙进单个 Sprite2D 的 shader 合成层，减少每个士兵的 draw call。
# RND-A: 盾牌层降级决策（对应 6.0x 已修的白方块问题，本次搬运一并带入）：
#         真机上合成 shader 的第 9 个采样器（b_shield_tex）会取到默认白色，盾牌层因此画出白色方块。
#         所以把盾牌层整体让回原版路径（只降级这一层）：BShield 仍由原版 Sprite2D 单独绘制，
#         本文件与 SoldierBodyComposite.gdshader 都不再持有盾牌采样器（采样器数量 9 → 8）。
extends Node

const ENABLED: = true

const SHADER = preload("res://gd/game/soldier/SoldierBodyComposite.gdshader")

const BODY_PART_NAMES: Array[String] = ["Body", "Hair", "Armour", "Helmet", "Blood"]

# 顺序与 Entry.layers 一致，前五层共用 Body 帧，后三层独立取帧。
const TEX := [&"body_tex", &"hair_tex", &"armour_tex", &"helmet_tex", &"blood_tex", &"shadow_tex", &"vice_weapon_tex", &"main_weapon_tex"]
const TINT := [&"body_color", &"hair_color", &"armour_color", &"helmet_color", &"blood_color", &"shadow_color", &"vice_weapon_color", &"main_weapon_color"]
const ON := [&"body_on", &"hair_on", &"armour_on", &"helmet_on", &"blood_on", &"shadow_on", &"vice_weapon_on", &"main_weapon_on"]
const FRAME_RECT := [&"body_rect", &"shadow_rect", &"vice_weapon_rect", &"main_weapon_rect"]
const WEAPON_OFFSET := [&"vice_weapon_offset", &"main_weapon_offset"]

# 每名士兵只分配一次。保存输入值，避免给每次刷新分配临时数组或拼接哈希。
class Entry:
    var id: int
    var soldier: Node2D
    var shape: Node2D
    var body: Sprite2D
    var parts: Array
    var shadow: Sprite2D
    var vice_weapon: Sprite2D
    var main_weapon: Sprite2D
    var comp: Sprite2D
    var material: ShaderMaterial
    var probe: RefCounted
    var layers: Array[Sprite2D] = []
    var textures: Array[Texture2D] = []
    var grids: Array[Vector2i] = []
    var colors: Array = []
    var bounds: Array = []
    # 身体五层共用帧号。按当前装备缓存已用过的合并框，影子和两件装备始终独立。
    var body_bounds: Array[Array] = []
    var body_crops: Dictionary = {}
    var drawn: Array[int] = []
    var bounds_ready := true
    var frames: Array[int] = [-1, -1, -1, -1]
    var offsets: Array[Vector2] = [Vector2.INF, Vector2.INF]
    var on_flags: Array = []
    var any_on := false
    var parts_hidden := false
    var layout_dirty := true
    var crop_enabled := false
    var body_frame_size := Vector2.ZERO
    var crop := Rect2()
    var last_region := Rect2(-1, -1, -1, -1)
    var last_offset := Vector2.INF
    var body_offset := Vector2.INF

    func _init():
        textures.resize(8)
        grids.resize(8)
        colors.resize(8)
        bounds.resize(8)
        on_flags.resize(8)

const SCAN_INTERVAL: = 30


const REFRESH_DIVISOR: = 4

const MERGE_WEAPONS: = true

static var _enabled: = ENABLED

static var _skip_logged: Dictionary = {}

static var _empty_texture: Texture2D


static func _get_empty_texture()-> Texture2D:
    if _empty_texture == null or not is_instance_valid(_empty_texture):
        var _img: = Image.create(1, 1, false, Image.FORMAT_RGBA8)
        _img.fill(Color(0, 0, 0, 0))
        _empty_texture = ImageTexture.create_from_image(_img)
    return _empty_texture

static func _texture_ready(_texture: Texture2D)-> bool:
    if _texture == null or not is_instance_valid(_texture):
        return false
    var _size: Vector2 = _texture.get_size()
    if _size.x <= 0.0 or _size.y <= 0.0:
        return false
    return _texture.get_rid().is_valid()

static func _safe_texture(_texture: Texture2D)-> Texture2D:
    if not _texture_ready(_texture):
        return _get_empty_texture()
    return _texture

func _log_skip(_soldier, _reason: String)-> void:
    var _uid: String = "?"
    if _soldier != null and is_instance_valid(_soldier):
        var _json = _soldier.get("simple_json")
        if _json != null and _json.has("uid"):
            _uid = str(_json.uid)
    var _key: String = _uid + "|" + _reason
    if _skip_logged.has(_key):
        return
    _skip_logged[_key] = true
    print("[COMPOSITE] 跳过合成 uid=" + _uid + " 原因=" + _reason)

static func set_enabled(_value: bool)-> void:
    _enabled = _value


func set_runtime_enabled(_value: bool)-> void:
    _enabled = _value
    for _entry in _entry_list:
        var _comp: Sprite2D = _entry.comp
        if _comp == null or not is_instance_valid(_comp):
            continue
        if _value:
            _entry.layout_dirty = true
            _refresh_entry(_entry)
        else:
            _comp.visible = false
            _restore_parts(_entry)
            _entry.parts_hidden = false

func is_runtime_enabled()-> bool:
    return _enabled

func _restore_parts(_entry: Entry)-> void:
    _sync_layer_frames(_entry.soldier)
    for _part in _entry.layers:
        if is_instance_valid(_part):
            _show_part(_part, bool(_part.get_meta("body_composite_want_visible", true)))

# RND-A: 直接改 visible 会触发 visibility_changed，处理函数会把部件又藏回去，所以用 hiding 标记隔离。
func _show_part(_part: Sprite2D, _want: bool)-> void:


    _part.set_meta("body_composite_hiding", true)
    _part.visible = _want
    _part.set_meta("body_composite_hiding", false)

static var _crop_enabled: = true


static var _crop_per_frame: = true

static func set_crop_enabled(_value: bool)-> void:
    _crop_enabled = _value

static var _texture_bbox_cache: Dictionary = {}

var _battle = null

var _entry_list: Array[Entry] = []

# 士兵 instance_id -> Entry。与 _entry_list 同步，避免重复注册和逐个查找阵亡士兵。
var _entry_ids: Dictionary = {}

var _plain_soldiers: Dictionary = {}

var _scan_counter: = 0

var _refresh_phase: = 0

var _needs_prune := false
var _probe_enabled := false

func setup(_battle_scene)-> void:
    _battle = _battle_scene
    _probe_enabled = ProjectSettings.get_setting("rodri/rust_layers", true) and ClassDB.class_exists(&"RodriLayerProbe") and ClassDB.can_instantiate(&"RodriLayerProbe")
    _crop_per_frame = OS.get_environment("LIGHT_OFF") != "1"
    if not _enabled:
        return
    _scan_soldiers()
    set_process(true)

func _process(_delta)-> void:
    if not _enabled or _battle == null or not is_instance_valid(_battle):
        return

    _scan_counter += 1
    if _scan_counter >= SCAN_INTERVAL:
        _scan_counter = 0
        _scan_soldiers()

    var _phase: int = _refresh_phase
    _refresh_phase =(_refresh_phase + 1) % REFRESH_DIVISOR
    # 只走本轮下标。合成节点随士兵一起退树，届时才需要检查整表。
    var _last := _entry_list.size() - 1
    for _index in range(_last - posmod(_last - _phase, REFRESH_DIVISOR), -1, -REFRESH_DIVISOR):
        var _entry := _entry_list[_index]
        if is_instance_valid(_entry.soldier) and is_instance_valid(_entry.comp):
            _refresh_entry(_entry)
        else:
            _needs_prune = true
    # 先刷新、后删失效项，使轮转使用和原先倒序遍历相同的下标。
    if _needs_prune:
        _prune_entries()

    if _plain_soldiers.is_empty():
        return
    for _plain in _plain_soldiers.keys():
        if _plain == null or not is_instance_valid(_plain):
            _plain_soldiers.erase(_plain)
            continue
        _sync_layer_frames(_plain)

func _on_composite_exited()-> void:
    _needs_prune = true

func _prune_entries()-> void:
    _needs_prune = false
    for _index in range(_entry_list.size() - 1, -1, -1):
        var _entry := _entry_list[_index]
        if is_instance_valid(_entry.soldier) and is_instance_valid(_entry.comp):
            continue
        if is_instance_valid(_entry.comp):
            _entry.comp.queue_free()
        _entry_ids.erase(_entry.id)
        _entry_list.remove_at(_index)

func _sync_layer_frames(_soldier: Node)-> void:
    var _shape: Node2D = _soldier.get_node_or_null(^"Shape")
    if _shape == null:
        return
    var _body: Sprite2D = _shape.get_node_or_null(^"Body")
    if _body == null:
        return
    var _frame: int = _body.frame
    var _hair: Sprite2D = _shape.get_node_or_null(^"Hair")
    if _hair != null and _hair.frame != _frame:
        _hair.frame = _frame
    var _armour: Sprite2D = _shape.get_node_or_null(^"Armour")
    if _armour != null and _armour.frame != _frame:
        _armour.frame = _frame
    var _helmet: Sprite2D = _shape.get_node_or_null(^"Helmet")
    if _helmet != null and _helmet.frame != _frame:
        _helmet.frame = _frame
    var _blood: Sprite2D = _shape.get_node_or_null(^"Blood")
    if _blood != null and _blood.frame != _frame:
        _blood.frame = _frame

func _scan_soldiers()-> void:
    if _battle == null or not is_instance_valid(_battle):
        return
    var _root: Node = _battle.soldier_root_node
    for _child in _root.get_children():
        var _id := _child.get_instance_id()
        if _entry_ids.has(_id):
            continue
        if not _child.is_in_group("bs_player") \
        and not _child.is_in_group("bs_enemy") \
        and not _child.is_in_group("bs_teammate"):
            continue
        if _child.has_meta("corpse_hidden"):
            continue
        _register_soldier(_child)
        if _entry_ids.has(_id):
            _plain_soldiers.erase(_child)
        else:
            _plain_soldiers[_child] = true

func remove_soldier(_soldier)-> void:
    if is_instance_valid(_soldier):
        var _entry: Entry = _entry_ids.get(_soldier.get_instance_id())
        if _entry != null:
            if is_instance_valid(_entry.comp):
                _entry.comp.queue_free()
            _entry_ids.erase(_entry.id)
            _entry_list.erase(_entry)
    _plain_soldiers.erase(_soldier)

func _register_soldier(_soldier: Node2D)-> void:
    var _shape: Node2D = _soldier.get_node_or_null(^"Shape")
    if _shape == null:
        return
    var _parts: Array = []
    for _name in BODY_PART_NAMES:
        var _part = _shape.get_node_or_null(_name)
        if _part == null or not(_part is Sprite2D):
            return
        _parts.append(_part)

    var _body: Sprite2D = _parts[0]

    for _each in _parts:
        if _each.material != null or _each.use_parent_material:
            _log_skip(_soldier, "part_material")
            return
    if _body.texture == null:
        _log_skip(_soldier, "no_body_texture")
        return
    if _body.region_enabled or _body.texture is AtlasTexture:
        _log_skip(_soldier, "body_region")
        return
    var _body_frame: Vector2 = _frame_size(_body)
    if _body_frame.x <= 0.0 or _body_frame.y <= 0.0:
        return
    for _index in range(1, _parts.size()):
        var _part_check: Sprite2D = _parts[_index]
        if _part_check.texture == null:
            continue
        if _part_check.hframes != _body.hframes or _part_check.vframes != _body.vframes:
            _log_skip(_soldier, "frame_grid_mismatch:" + str(BODY_PART_NAMES[_index]))
            return
        if _frame_size(_part_check) != _body_frame:
            _log_skip(_soldier, "frame_size_mismatch:" + str(BODY_PART_NAMES[_index]))
            return
    var _vice_weapon = _shape.get_node_or_null(^"ViceWeapon")
    var _main_weapon = _shape.get_node_or_null(^"MainWeapon")

    var _comp: Sprite2D = Sprite2D.new()
    _comp.name = "BodyComposite"
    _comp.region_enabled = true
    _comp.hframes = 1
    _comp.vframes = 1
    _comp.texture = _body.texture
    _comp.centered = _body.centered
    _comp.offset = _body.offset
    _comp.flip_h = _body.flip_h
    _comp.flip_v = _body.flip_v
    _comp.position = _body.position
    _comp.rotation = _body.rotation
    _comp.scale = _body.scale
    _comp.skew = _body.skew
    _comp.z_index = _body.z_index
    _comp.z_as_relative = _body.z_as_relative
    _comp.show_behind_parent = _body.show_behind_parent

    var _material: ShaderMaterial = ShaderMaterial.new()
    _material.shader = SHADER
    var _empty_tex = _get_empty_texture()
    for _uniform_name in TEX:
        _material.set_shader_parameter(_uniform_name, _empty_tex)
    _comp.material = _material

    _shape.add_child(_comp)
    var _blood = _parts[4]
    _shape.move_child(_comp, _blood.get_index() + 1)

    var _shadow: Sprite2D = _soldier.get_node_or_null(^"ShapeBottom/Shadow")
    _vice_weapon = _merge_weapon(_vice_weapon, _body)
    _main_weapon = _merge_weapon(_main_weapon, _body)

    var _entry := Entry.new()
    _entry.id = _soldier.get_instance_id()
    _entry.soldier = _soldier
    _entry.shape = _shape
    _entry.body = _body
    _entry.parts = _parts
    _entry.shadow = _shadow
    _entry.vice_weapon = _vice_weapon
    _entry.main_weapon = _main_weapon
    _entry.comp = _comp
    _entry.material = _material
    _entry.layers.assign(_parts)
    _entry.layers.append(_shadow)
    _entry.layers.append(_vice_weapon)
    _entry.layers.append(_main_weapon)
    # 每个条目的合成层只在登记时绑定一次。帧号、偏移量和显隐仍由原逻辑同步。
    if _probe_enabled:
        _entry.probe = ClassDB.instantiate(&"RodriLayerProbe")
        if _entry.probe != null:
            for i in 8:
                if is_instance_valid(_entry.layers[i]):
                    _entry.probe.watch(i, _entry.layers[i])
                    _entry.layers[i].texture_changed.connect(_entry.probe.invalidate.bind(i))
    _comp.tree_exited.connect(_on_composite_exited)
    _entry_ids[_entry.id] = _entry
    _entry_list.append(_entry)

    var _bind_index: int = 0
    for _part in _parts:
        _bind_part(_part, _entry, _bind_index)
        _bind_index += 1
    if _shadow != null:
        _bind_part(_shadow, _entry, 5)
    if _vice_weapon != null:
        _bind_part(_vice_weapon, _entry, 6)
    if _main_weapon != null:
        _bind_part(_main_weapon, _entry, 7)


    _refresh_entry(_entry)

func _can_merge_weapon(_weapon: Sprite2D, _body: Sprite2D)-> bool:
    if _weapon == null or not is_instance_valid(_weapon):
        return false
    if _weapon.texture == null or _body.texture == null:
        return false
    if _weapon.hframes != _body.hframes or _weapon.vframes != _body.vframes:
        return false
    if _weapon.centered != _body.centered or _weapon.offset != _body.offset:
        return false
    if _weapon.flip_h != _body.flip_h or _weapon.flip_v != _body.flip_v:
        return false
    if _weapon.rotation != 0.0 or _weapon.skew != 0.0 or _weapon.scale != Vector2.ONE:
        return false
    return _frame_size(_body) == _frame_size(_weapon)

func _merge_weapon(_weapon, _body: Sprite2D)-> Sprite2D:
    if not MERGE_WEAPONS:
        return null
    if not _can_merge_weapon(_weapon, _body):
        return null
    return _weapon

func _frame_size(_sprite: Sprite2D)-> Vector2:
    if _sprite.texture == null:
        return Vector2.ZERO
    var _cols: float = max(1.0, float(_sprite.hframes))
    var _rows: float = max(1.0, float(_sprite.vframes))
    return _sprite.texture.get_size() / Vector2(_cols, _rows)


func _layer_frame_match(_layer: Sprite2D, _body: Sprite2D, _body_frame: Vector2)-> bool:
    if _layer == null or not is_instance_valid(_layer):
        return false
    if not _texture_ready(_layer.texture):
        return false
    if _layer.hframes != _body.hframes or _layer.vframes != _body.vframes:
        return false
    return _frame_size(_layer) == _body_frame

func _texture_frame_data(_sprite: Sprite2D):
    if _sprite.texture == null:
        return null
    var _cols: int = max(1, _sprite.hframes)
    var _rows: int = max(1, _sprite.vframes)
    var _key: int = _sprite.texture.get_instance_id() * 1000000 + _cols * 10000 + _rows * 100
    var _cached = _texture_bbox_cache.get(_key)
    if _cached != null and _cached.tex == _sprite.texture:
        return _cached
    var _rects = _build_texture_frame_rects(_sprite.texture, _cols, _rows)
    if _rects == null:
        return null
    var _union: Rect2 = Rect2()
    var _has: bool = false
    for _rect in _rects:
        if _rect.size.x <= 0.0 or _rect.size.y <= 0.0:
            continue
        _union = _rect if not _has else _union.merge(_rect)
        _has = true
    var _result = _union if _has else Rect2()
    var _data = {"tex": _sprite.texture, "rect": _result, "rects": _rects}
    _texture_bbox_cache[_key] = _data
    return _data

func _build_texture_frame_rects(_texture: Texture2D, _cols: int, _rows: int):
    var _img: Image = _texture.get_image()
    if _img == null:
        return null
    var _img_size: Vector2 = Vector2(_img.get_size())
    var _fw: float = _img_size.x / float(_cols)
    var _fh: float = _img_size.y / float(_rows)
    if _fw <= 0.0 or _fh <= 0.0:
        return null
    var _frame_size: Vector2 = Vector2(_fw, _fh)
    var _list: Array = []
    for _index in range(_cols * _rows):
        var _col: int = _index % _cols
        var _row: int = int(floor(float(_index) / float(_cols)))
        var _sub: Image = _img.get_region(Rect2i(int(_col * _fw), int(_row * _fh), int(_fw), int(_fh)))
        var _used: Rect2i = _sub.get_used_rect()
        if _used.size.x <= 0 or _used.size.y <= 0:
            _list.append(Rect2())
        else:
            _list.append(Rect2(Vector2(_used.position) / _frame_size, Vector2(_used.size) / _frame_size))
    return _list

# 身体各层按原绘制次序合并。不能先合并两件装备，否则浮点舍入会影响边界像素。
func _update_crop(_entry: Entry)-> void:
    if not _entry.crop_enabled or not _entry.bounds_ready:
        _entry.crop = Rect2()
        return
    if not _crop_per_frame:
        return # 全图裁剪已在重建布局时合并
    var frames := _entry.frames
    var frame := frames[0]
    var cached := _entry.body_crops
    var result: Rect2
    if cached.has(frame):
        result = cached[frame]
    else:
        for rects in _entry.body_bounds:
            if frame >= rects.size():
                continue
            var box: Rect2 = rects[frame]
            if box.has_area():
                result = result.merge(box) if result.has_area() else box
        cached[frame] = result
    var bounds := _entry.bounds
    for i in _entry.drawn:
        var rects: Array = bounds[i]
        frame = frames[i - 4]
        if frame < 0 or frame >= rects.size():
            continue
        var box: Rect2 = rects[frame]
        if i >= 6 and box.has_area():
            var off: Vector2 = _entry.offsets[i - 6]
            if off != Vector2.ZERO:
                box = Rect2(box.position + off, box.size).intersection(Rect2(Vector2.ZERO, Vector2.ONE))
        if box.has_area():
            result = result.merge(box) if result.has_area() else box
    _entry.crop = result

func _apply_crop_rect(_entry: Entry)-> void:
    var _body: Sprite2D = _entry.body
    var _comp: Sprite2D = _entry.comp
    var _frame_size: Vector2 = _entry.body_frame_size
    if _frame_size.x <= 0.0 or _frame_size.y <= 0.0:
        return
    var _origin := Vector2(_body.frame_coords) * _frame_size
    var _crop: Rect2 = _entry.crop
    var _region: Rect2
    var _offset: Vector2
    if _crop.size.x <= 0.0 or _crop.size.y <= 0.0 or not _body.centered:
        _region = Rect2(_origin, _frame_size)
        _offset = _body.offset
    else:
        var _left: float = maxf(0.0, floorf(_crop.position.x * _frame_size.x))
        var _top: float = maxf(0.0, floorf(_crop.position.y * _frame_size.y))
        var _right: float = minf(_frame_size.x, ceilf((_crop.position.x + _crop.size.x) * _frame_size.x))
        var _bottom: float = minf(_frame_size.y, ceilf((_crop.position.y + _crop.size.y) * _frame_size.y))
        var _w: float = maxf(1.0, _right - _left)
        var _h: float = maxf(1.0, _bottom - _top)
        _region = Rect2(_origin + Vector2(_left, _top), Vector2(_w, _h))
        var _cx: float = _left + _w * 0.5
        var _cy: float = _top + _h * 0.5
        var _fx: float =(_frame_size.x - _cx) if _body.flip_h else _cx
        var _fy: float =(_frame_size.y - _cy) if _body.flip_v else _cy
        _offset = Vector2(
            _body.offset.x + _fx - _frame_size.x * 0.5,
            _body.offset.y + _fy - _frame_size.y * 0.5
        )
    if _entry.last_region != _region:
        _comp.region_rect = _region
        _entry.last_region = _region
    if _entry.last_offset != _offset:
        _comp.offset = _offset
        _entry.last_offset = _offset

func _bind_part(_part: Sprite2D, _entry: Entry, _index: int)-> void:
    _part.set_meta("body_composite_want_visible", _part.visible)
    _part.set_meta("body_composite_hiding", false)
    if not _part.has_meta("body_composite_bound"):
        _part.set_meta("body_composite_bound", true)
        _part.visibility_changed.connect(_on_part_visibility_changed.bind(_part, _entry, _index))

func _on_part_visibility_changed(_part: Sprite2D, _entry: Entry, _index: int)-> void:
    if bool(_part.get_meta("body_composite_hiding", false)):
        return
    _part.set_meta("body_composite_want_visible", _part.visible)
    _entry.layout_dirty = true
    if _part.visible:
        _hide_part(_part)

# RND-A: 直接改 visible 会触发 visibility_changed，处理函数会把部件又藏回去，所以用 hiding 标记隔离。
func _hide_part(_part: Sprite2D)-> void:
    _part.set_meta("body_composite_hiding", true)
    _part.visible = false
    _part.set_meta("body_composite_hiding", false)

# 部件显隐、图集或分帧网格改变时才重建。在同一轮刷新中同步更新着色器和裁剪。
func _refresh_entry_caches(_entry: Entry)-> void:
    _entry.layout_dirty = false
    _entry.crop_enabled = _crop_enabled
    _entry.body_frame_size = _frame_size(_entry.body)
    _entry.drawn.clear()
    _entry.any_on = false
    _entry.body_bounds.clear()
    _entry.body_crops.clear()
    _entry.bounds_ready = true
    _entry.crop = Rect2()
    for i in 8:
        var layer: Sprite2D = _entry.layers[i]
        # 未合并的部件沿用着色器默认值；由原有 Sprite2D 独立显示。
        if not is_instance_valid(layer):
            if _entry.on_flags[i]:
                _entry.material.set_shader_parameter(ON[i], 0.0)
            _entry.on_flags[i] = false
            _entry.bounds[i] = null
            continue
        var wanted := layer.texture != null and bool(layer.get_meta("body_composite_want_visible", layer.visible))
        _entry.any_on = _entry.any_on or wanted
        var draw := wanted and (i == 5 or _layer_frame_match(layer, _entry.body, _entry.body_frame_size))
        if _entry.on_flags[i] != draw:
            _entry.on_flags[i] = draw
            _entry.material.set_shader_parameter(ON[i], 1.0 if draw else 0.0)
        _entry.bounds[i] = null
        if draw and _crop_enabled:
            var data = _texture_frame_data(layer)
            if data == null:
                _entry.bounds_ready = false
            elif not _crop_per_frame:
                var box: Rect2 = data.rect
                if box.has_area():
                    _entry.crop = _entry.crop.merge(box) if _entry.crop.has_area() else box
            elif i < 5:
                _entry.body_bounds.append(data.rects)
            else:
                _entry.drawn.append(i)
                _entry.bounds[i] = data.rects

func _hide_all_parts(_entry: Entry)-> void:
    for _part in _entry.layers:
        if is_instance_valid(_part):
            _hide_part(_part)

# 保留原先每四帧一次的轮转频率。颜色可由 Tween/AnimationPlayer 连续写入，
# 仍在每轮读取，不能仅用 Body.frame 判断整名士兵是否需要刷新。
func _refresh_entry(_entry: Entry)-> void:
    var body := _entry.body
    var comp := _entry.comp
    var material := _entry.material
    var layers := _entry.layers
    var textures := _entry.textures
    var grids := _entry.grids
    var colors := _entry.colors
    var frames := _entry.frames
    var changed: int = _entry.probe.changed() if _entry.probe != null else 255
    if changed:
        for i in 8:
            if not (changed & (1 << i)):
                continue
            var layer: Sprite2D = layers[i]
            if not is_instance_valid(layer):
                if textures[i] != null:
                    textures[i] = null
                    material.set_shader_parameter(TEX[i], _get_empty_texture())
                    _entry.layout_dirty = true
                continue
            var texture := layer.texture
            var grid := Vector2i(layer.hframes, layer.vframes)
            if textures[i] != texture or grids[i] != grid:
                textures[i] = texture
                if grids[i] != grid:
                    grids[i] = grid
                    if i == 0 or i >= 5:
                        frames[0 if i == 0 else i - 4] = -1
                material.set_shader_parameter(TEX[i], _safe_texture(texture))
                _entry.layout_dirty = true
            var tint := layer.modulate * layer.self_modulate
            if colors[i] != tint:
                colors[i] = tint
                material.set_shader_parameter(TINT[i], tint)

    var recrop := _entry.layout_dirty or _entry.crop_enabled != _crop_enabled
    if recrop:
        _refresh_entry_caches(_entry)
    var size := _entry.body_frame_size
    var body_texture := textures[0]
    if not _texture_ready(body_texture) or size.x <= 0.0 or size.y <= 0.0:
        comp.visible = false
        if _entry.parts_hidden:
            _restore_parts(_entry)
            _entry.parts_hidden = false
        _entry.layout_dirty = true
        return

    var visible_now := _entry.shape.visible and _entry.any_on and _entry.soldier.is_visible_in_tree()
    if comp.visible != visible_now:
        comp.visible = visible_now
    if comp.texture != body_texture:
        comp.texture = body_texture
    var align := comp.centered != body.centered or comp.flip_h != body.flip_h or comp.flip_v != body.flip_v or _entry.body_offset != body.offset
    if align:
        comp.centered = body.centered
        comp.flip_h = body.flip_h
        comp.flip_v = body.flip_v
        _entry.body_offset = body.offset
    var body_position := body.position
    if comp.position != body_position:
        comp.position = body_position
    if comp.rotation != body.rotation:
        comp.rotation = body.rotation
    if comp.scale != body.scale:
        comp.scale = body.scale
    if comp.skew != body.skew:
        comp.skew = body.skew

    # 身体、影子、两层装备的关键帧和相对位置可独立变化。
    var offsets := _entry.offsets
    for slot in 4:
        var index := 0 if slot == 0 else slot + 4
        var sprite: Sprite2D = layers[index]
        if not is_instance_valid(sprite):
            continue
        var frame := sprite.frame
        if frames[slot] != frame:
            frames[slot] = frame
            material.set_shader_parameter(FRAME_RECT[slot], _frame_rect(grids[index], frame))
            recrop = true
        if slot >= 2:
            var offset := (sprite.position - body_position) / size if sprite.centered == body.centered else Vector2.ZERO
            if offsets[slot - 2] != offset:
                offsets[slot - 2] = offset
                material.set_shader_parameter(WEAPON_OFFSET[slot - 2], offset)
                recrop = true
    if recrop:
        _update_crop(_entry)
    if recrop or align:
        _apply_crop_rect(_entry)
    if not _entry.parts_hidden and _entry.any_on:
        _hide_all_parts(_entry)
        _entry.parts_hidden = true

# 同一网格的 UV 由四个独立动画层和所有士兵共用，与贴图和装备无关。
var _frame_rects: Dictionary = {}

func _frame_rect(grid: Vector2i, frame: int)-> Vector4:
    var key := Vector3i(grid.x, grid.y, frame)
    var cached = _frame_rects.get(key)
    if cached != null:
        return cached
    var col := frame % grid.x
    @warning_ignore("integer_division")
    var row := frame / grid.x
    var rect := Vector4(float(col) / grid.x, float(row) / grid.y, 1.0 / grid.x, 1.0 / grid.y)
    _frame_rects[key] = rect
    return rect
