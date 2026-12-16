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
    var layers: Array[Sprite2D] = []
    var textures: Array[Texture2D] = []
    var grids: Array[Vector2i] = []
    var colors: Array = []
    var bounds: Array = []
    var drawn: Array[int] = []
    var frames: Array[int] = [-1, -1, -1, -1]
    var offsets: Array[Vector2] = [Vector2.INF, Vector2.INF]
    var on_flags: Array = []
    var any_on := -1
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

static var _empty_texture = null


static func _get_empty_texture():
    if _empty_texture == null or not is_instance_valid(_empty_texture):
        var _img: = Image.create(1, 1, false, Image.FORMAT_RGBA8)
        _img.fill(Color(0, 0, 0, 0))
        _empty_texture = ImageTexture.create_from_image(_img)
    return _empty_texture

static func _texture_ready(_texture)-> bool:
    if _texture == null or not is_instance_valid(_texture):
        return false
    var _size: Vector2 = _texture.get_size()
    if _size.x <= 0.0 or _size.y <= 0.0:
        return false
    return _texture.get_rid().is_valid()

static func _safe_texture(_texture):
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
    for _part in _entry.parts:
        if is_instance_valid(_part):
            _show_part(_part, bool(_part.get_meta("body_composite_want_visible", true)))
    for _part in[_entry.shadow, _entry.vice_weapon, _entry.main_weapon]:
        if _part != null and is_instance_valid(_part):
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

# 士兵 instance_id -> true。与 _entry_list 同步维护，让 _has_entry 从线性扫变成哈希查。
# 原来每 30 帧的全量扫描对每个士兵要线性扫两遍 _entry_list，600 名士兵约 36 万次比较。
var _entry_ids: Dictionary = {}

var _plain_soldiers: Dictionary = {}

var _scan_counter: = 0

var _refresh_phase: = 0

func setup(_battle_scene)-> void:
    _battle = _battle_scene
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
    for _index in range(_entry_list.size() - 1, -1, -1):
        var _entry: Entry = _entry_list[_index]
        var _soldier = _entry.soldier
        var _comp: Sprite2D = _entry.comp
        if _soldier == null or not is_instance_valid(_soldier) \
        or _comp == null or not is_instance_valid(_comp):
            if _comp != null and is_instance_valid(_comp):
                _comp.queue_free()
            _entry_ids.erase(_entry.id)
            _entry_list.remove_at(_index)
            continue
        if(_index % REFRESH_DIVISOR) == _phase:
            _refresh_entry(_entry)

    for _plain in _plain_soldiers.keys():
        if _plain == null or not is_instance_valid(_plain):
            _plain_soldiers.erase(_plain)
            continue
        _sync_layer_frames(_plain)

func _sync_layer_frames(_soldier)-> void:
    var _shape = _soldier.get_node_or_null("Shape")
    if _shape == null:
        return
    var _body: Sprite2D = _shape.get_node_or_null("Body")
    if _body == null:
        return
    var _frame: int = _body.frame
    var _hair: Sprite2D = _shape.get_node_or_null("Hair")
    if _hair != null and _hair.frame != _frame:
        _hair.frame = _frame
    var _armour: Sprite2D = _shape.get_node_or_null("Armour")
    if _armour != null and _armour.frame != _frame:
        _armour.frame = _frame
    var _helmet: Sprite2D = _shape.get_node_or_null("Helmet")
    if _helmet != null and _helmet.frame != _frame:
        _helmet.frame = _frame
    var _blood: Sprite2D = _shape.get_node_or_null("Blood")
    if _blood != null and _blood.frame != _frame:
        _blood.frame = _frame

func _scan_soldiers()-> void:
    if _battle == null or not is_instance_valid(_battle):
        return
    for _child in _battle.soldier_root_node.get_children():
        if not _child.is_in_group("bs_player") \
        and not _child.is_in_group("bs_enemy") \
        and not _child.is_in_group("bs_teammate"):
            continue
        if _child.has_meta("corpse_hidden"):
            continue
        _register_soldier(_child)
        if _has_entry(_child):
            _plain_soldiers.erase(_child)
        else:
            _plain_soldiers[_child] = true

func remove_soldier(_soldier)-> void:
    for _index in range(_entry_list.size() - 1, -1, -1):
        var _entry: Entry = _entry_list[_index]
        if _entry.soldier != _soldier:
            continue
        var _comp = _entry.comp
        if _comp != null and is_instance_valid(_comp):
            _comp.queue_free()
        _entry_ids.erase(_entry.id)
        _entry_list.remove_at(_index)
    if _soldier != null and is_instance_valid(_soldier):
        _entry_ids.erase(_soldier.get_instance_id())
    _plain_soldiers.erase(_soldier)
func _register_soldier(_soldier)-> void:
    if _has_entry(_soldier):
        return
    var _shape = _soldier.get_node_or_null("Shape")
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
    var _vice_weapon = _soldier.get_node_or_null("Shape/ViceWeapon")
    var _main_weapon = _soldier.get_node_or_null("Shape/MainWeapon")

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

    var _shadow: Sprite2D = _soldier.get_node_or_null("ShapeBottom/Shadow")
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
    _entry_ids[_entry.id] = true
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

func _has_entry(_soldier)-> bool:
    return _entry_ids.has(_soldier.get_instance_id())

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

# 可见层与包围盒按贴图及网格保存。这里只合并当前帧已预计算的矩形。
func _update_crop(_entry: Entry)-> void:
    var _union := Rect2()
    if _entry.crop_enabled:
        for _index in _entry.drawn:
            var _data = _entry.bounds[_index]
            if _data == null:
                _entry.crop = Rect2()
                return
            var _box: Rect2
            if _crop_per_frame:
                var _frame: int = _entry.frames[0 if _index < 5 else _index - 4]
                if _frame < 0 or _frame >= _data.rects.size():
                    continue
                _box = _data.rects[_frame]
                if _index >= 6 and _box.has_area():
                    var _off: Vector2 = _entry.offsets[_index - 6]
                    if _off != Vector2.ZERO:
                        _box = Rect2(_box.position + _off, _box.size).intersection(Rect2(Vector2.ZERO, Vector2.ONE))
            else:
                _box = _data.rect
            if _box.has_area():
                _union = _union.merge(_box) if _union.has_area() else _box
    _entry.crop = _union

func _apply_crop_rect(_entry: Entry)-> void:
    var _body: Sprite2D = _entry.body
    var _comp: Sprite2D = _entry.comp
    var _frame_size: Vector2 = _entry.body_frame_size
    if _frame_size.x <= 0.0 or _frame_size.y <= 0.0:
        return
    var _cols: int = max(1, _body.hframes)
    var _frame_index: int = max(0, _body.frame)
    var _col: int = _frame_index % _cols
    var _row: int = int(floor(float(_frame_index) / float(_cols)))
    var _origin: Vector2 = Vector2(float(_col), float(_row)) * _frame_size
    var _crop: Rect2 = _entry.crop
    var _region: Rect2
    var _offset: Vector2
    if _crop.size.x <= 0.0 or _crop.size.y <= 0.0 or not _body.centered:
        _region = Rect2(_origin, _frame_size)
        _offset = _body.offset
    else:
        var _left: float = max(0.0, floor(_crop.position.x * _frame_size.x))
        var _top: float = max(0.0, floor(_crop.position.y * _frame_size.y))
        var _right: float = min(_frame_size.x, ceil((_crop.position.x + _crop.size.x) * _frame_size.x))
        var _bottom: float = min(_frame_size.y, ceil((_crop.position.y + _crop.size.y) * _frame_size.y))
        var _w: float = max(1.0, _right - _left)
        var _h: float = max(1.0, _bottom - _top)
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
    _entry.any_on = -1
    _entry.frames.fill(-1)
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
        _entry.on_flags[i] = wanted
        var draw := wanted and (i == 5 or _layer_frame_match(layer, _entry.body, _entry.body_frame_size))
        _entry.material.set_shader_parameter(ON[i], 1.0 if draw else 0.0)
        _entry.bounds[i] = null
        if draw:
            _entry.drawn.append(i)
            if _crop_enabled:
                _entry.bounds[i] = _texture_frame_data(layer)

func _hide_all_parts(_entry: Entry)-> void:
    for _part in _entry.parts:
        _hide_part(_part)
    for _part in[_entry.shadow, _entry.vice_weapon, _entry.main_weapon]:
        if _part != null and is_instance_valid(_part):
            _hide_part(_part)

func _any_on(_entry: Entry)-> bool:
    if _entry.any_on >= 0:
        return _entry.any_on == 1
    var _flags: Array = _entry.on_flags
    var _result: bool = false
    for _index in range(_flags.size()):
        if _flags[_index]:
            _result = true
            break
    _entry.any_on = 1 if _result else 0
    return _result

# 保留原先每四帧一次的轮转频率。颜色可由 Tween/AnimationPlayer 连续写入，
# 仍在每轮读取，不能仅用 Body.frame 判断整名士兵是否需要刷新。
func _refresh_entry(_entry: Entry)-> void:
    var body := _entry.body
    var comp := _entry.comp
    var material := _entry.material
    for i in 8:
        var layer: Sprite2D = _entry.layers[i]
        if not is_instance_valid(layer):
            if _entry.textures[i] != null:
                _entry.textures[i] = null
                material.set_shader_parameter(TEX[i], _get_empty_texture())
                _entry.layout_dirty = true
            continue
        var texture := layer.texture
        var grid := Vector2i(layer.hframes, layer.vframes)
        if _entry.textures[i] != texture or _entry.grids[i] != grid:
            _entry.textures[i] = texture
            _entry.grids[i] = grid
            material.set_shader_parameter(TEX[i], _safe_texture(texture))
            _entry.layout_dirty = true
        var tint := layer.modulate * layer.self_modulate
        if _entry.colors[i] != tint:
            _entry.colors[i] = tint
            material.set_shader_parameter(TINT[i], tint)

    var recrop := _entry.layout_dirty or _entry.crop_enabled != _crop_enabled
    if recrop:
        _refresh_entry_caches(_entry)
    var size := _entry.body_frame_size
    if not _texture_ready(body.texture) or size.x <= 0.0 or size.y <= 0.0:
        comp.visible = false
        if _entry.parts_hidden:
            _restore_parts(_entry)
            _entry.parts_hidden = false
        _entry.layout_dirty = true
        return

    comp.visible = _entry.shape.visible and _any_on(_entry) and _entry.soldier.is_visible_in_tree()
    if comp.texture != body.texture:
        comp.texture = body.texture
    var align := comp.centered != body.centered or comp.flip_h != body.flip_h or comp.flip_v != body.flip_v or _entry.body_offset != body.offset
    if align:
        comp.centered = body.centered
        comp.flip_h = body.flip_h
        comp.flip_v = body.flip_v
        _entry.body_offset = body.offset
    if comp.position != body.position:
        comp.position = body.position
    if comp.rotation != body.rotation:
        comp.rotation = body.rotation
    if comp.scale != body.scale:
        comp.scale = body.scale
    if comp.skew != body.skew:
        comp.skew = body.skew

    # 身体、影子、两层装备的关键帧和相对位置可独立变化。
    for slot in 4:
        var index := 0 if slot == 0 else slot + 4
        var sprite: Sprite2D = _entry.layers[index]
        if not is_instance_valid(sprite):
            continue
        var frame := sprite.frame
        if _entry.frames[slot] != frame:
            _entry.frames[slot] = frame
            material.set_shader_parameter(FRAME_RECT[slot], _frame_rect(sprite))
            recrop = true
        if slot >= 2:
            var offset := (sprite.position - body.position) / size if sprite.centered == body.centered else Vector2.ZERO
            if _entry.offsets[slot - 2] != offset:
                _entry.offsets[slot - 2] = offset
                material.set_shader_parameter(WEAPON_OFFSET[slot - 2], offset)
                recrop = true
    if recrop:
        _update_crop(_entry)
    if recrop or align:
        _apply_crop_rect(_entry)
    if not _entry.parts_hidden and _any_on(_entry):
        _hide_all_parts(_entry)
        _entry.parts_hidden = true

func _frame_rect(_sprite: Sprite2D)-> Vector4:
    var _cols: int = max(1, _sprite.hframes)
    var _rows: int = max(1, _sprite.vframes)
    var _index: int = max(0, _sprite.frame)
    var _col: int = _index % _cols
    var _row: int = int(floor(float(_index) / float(_cols)))
    return Vector4(float(_col) / float(_cols), float(_row) / float(_rows), 1.0 / float(_cols), 1.0 / float(_rows))
