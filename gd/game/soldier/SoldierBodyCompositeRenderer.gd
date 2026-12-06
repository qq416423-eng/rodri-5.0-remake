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

const BODY_UNIFORM_TEX: Array[String] = ["body_tex", "hair_tex", "armour_tex", "helmet_tex", "blood_tex"]

const BODY_UNIFORM_COLOR: Array[String] = ["body_color", "hair_color", "armour_color", "helmet_color", "blood_color"]

const BODY_UNIFORM_ON: Array[String] = ["body_on", "hair_on", "armour_on", "helmet_on", "blood_on"]

const WEAPON_SLOTS: Array = [
    {
        "path": "Shape/ViceWeapon",
        "tex": "vice_weapon_tex",
        "color": "vice_weapon_color",
        "on": "vice_weapon_on",
        "rect": "vice_weapon_rect",
        "offset": "vice_weapon_offset",
    },
    {
        "path": "Shape/MainWeapon",
        "tex": "main_weapon_tex",
        "color": "main_weapon_color",
        "on": "main_weapon_on",
        "rect": "main_weapon_rect",
        "offset": "main_weapon_offset",
    },
]

const SCAN_INTERVAL: = 30


const REFRESH_DIVISOR: = 4

const MERGE_WEAPONS: = true

const TEXTURE_UNIFORM_LIST: Array[String] = [
    "shadow_tex", "body_tex", "hair_tex", "armour_tex", "helmet_tex",
    "blood_tex", "vice_weapon_tex", "main_weapon_tex",
]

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
            _refresh_entry(_entry)
        else:
            _comp.visible = false
            _restore_parts(_entry)
            _entry.parts_hidden = false

func is_runtime_enabled()-> bool:
    return _enabled

func _restore_parts(_entry: Dictionary)-> void:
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

var _entry_list: Array = []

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
        var _entry: Dictionary = _entry_list[_index]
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
        var _entry: Dictionary = _entry_list[_index]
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
    var _vice_weapon = _soldier.get_node_or_null(WEAPON_SLOTS[0].path)
    var _main_weapon = _soldier.get_node_or_null(WEAPON_SLOTS[1].path)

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
    for _uniform_name in TEXTURE_UNIFORM_LIST:
        _material.set_shader_parameter(_uniform_name, _empty_tex)
    _comp.material = _material

    _shape.add_child(_comp)
    var _blood = _parts[4]
    _shape.move_child(_comp, _blood.get_index() + 1)

    var _shadow: Sprite2D = _soldier.get_node_or_null("ShapeBottom/Shadow")
    _vice_weapon = _merge_weapon(_vice_weapon, _body)
    _main_weapon = _merge_weapon(_main_weapon, _body)

    var _on_flags: Array = []
    for _part in _parts:
        _on_flags.append(bool(_part.visible) and _part.texture != null)
    _on_flags.append(_shadow != null and bool(_shadow.visible) and _shadow.texture != null)
    _on_flags.append(_vice_weapon != null and bool(_vice_weapon.visible) and _vice_weapon.texture != null)
    _on_flags.append(_main_weapon != null and bool(_main_weapon.visible) and _main_weapon.texture != null)

    _entry_ids[_soldier.get_instance_id()] = true
    _entry_list.append({
        "id": _soldier.get_instance_id(),
        "soldier": _soldier,
        "shape": _shape,
        "body": _body,
        "parts": _parts,
        "shadow": _shadow,
        "vice_weapon": _vice_weapon,
        "main_weapon": _main_weapon,
        "comp": _comp,
        "material": _material,
        "on_flags": _on_flags,
        "any_on": -1,
        "last_texture": [null, null, null, null, null],
        "last_color": [null, null, null, null, null],
        "last_on": [-1.0, -1.0, -1.0, -1.0, -1.0],
        "last_body_rect": Vector4(-1, -1, -1, -1),
        "last_shadow_tex": null,
        "last_shadow_color": null,
        "last_shadow_on": -1.0,
        "last_shadow_rect": Vector4(-1, -1, -1, -1),
        "last_vice_tex": null,
        "last_vice_color": null,
        "last_vice_on": -1.0,
        "last_vice_rect": Vector4(-1, -1, -1, -1),
        "last_vice_offset": Vector2(999999, 999999),
        "last_main_tex": null,
        "last_main_color": null,
        "last_main_on": -1.0,
        "last_main_rect": Vector4(-1, -1, -1, -1),
        "last_main_offset": Vector2(999999, 999999),
        "crop": Rect2(),
        "crop_ready": false,
        "crop_texture_key": 0,
        "last_region": Rect2(-1, -1, -1, -1),
        "last_offset": Vector2(999999, 999999),
        "last_flip": Vector2(-1, -1),
        "parts_hidden": false,
        "grid_key": -1,
        "layer_match": [false, false, false, false, false, false, false, false],
        "body_frame_size": Vector2.ZERO,
        "flags_texture_key": -1,
        "flags_ready": false,
        "cache_tick": 0,
        "last_centered": false,
        "last_comp_position": Vector2(999999, 999999),
        "last_comp_rotation": 999999.0,
        "last_comp_scale": Vector2(999999, 999999),
        "last_comp_skew": 999999.0,
    })
    var _entry: Dictionary = _entry_list[_entry_list.size() - 1]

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

func _texture_bbox(_sprite: Sprite2D):
    var _data = _texture_frame_data(_sprite)
    if _data == null:
        return null
    return _data.rect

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

# RND-A: O2 裁剪：默认按当前帧的包围盒裁剪；LIGHT_OFF=1 时退回按全部帧并集裁剪
#         （低配机可关掉逐帧 bbox 计算，避免每帧重算 8 层纹理的包围盒）。
func _update_crop(_entry: Dictionary)-> void:
    var _layers: Array = [
        _entry.body,
        _entry.parts[1],
        _entry.parts[2],
        _entry.parts[3],
        _entry.parts[4],
        _entry.shadow,
        _entry.vice_weapon,
        _entry.main_weapon,
    ]
    var _key: int = 0
    var _body: Sprite2D = _entry.body
    var _body_frame_index: int = max(0, _body.frame)
    var _body_frame_size: Vector2 = _entry.body_frame_size
    var _drawn: Array = []
    for _index in range(_layers.size()):
        var _layer = _layers[_index]
        var _is_drawn: bool = _layer != null and is_instance_valid(_layer) and _layer.texture != null and bool(_entry.on_flags[_index])
        if _is_drawn and _index != 5:

            _is_drawn = _entry.layer_match[_index]
        _drawn.append(_is_drawn)
        if not _is_drawn:
            continue
        _key =(_key * 31 + _layer.texture.get_instance_id()) % 1000000007
        if _crop_per_frame:
            var _crop_frame: int = _body_frame_index
            if _index >= 5:
                _crop_frame = max(0, _layer.frame)
            _key =(_key * 31 + _crop_frame) % 1000000007
            if _index >= 6:

                var _off_key: Vector2 = _weapon_offset(_layer, _body)
                _key =(_key * 31 + int(round(_off_key.x * 100.0))) % 1000000007
                _key =(_key * 31 + int(round(_off_key.y * 100.0))) % 1000000007
    if _entry.crop_ready and _entry.crop_texture_key == _key and _crop_enabled:
        return
    _entry.crop_texture_key = _key
    _entry.crop_ready = true
    if not _crop_enabled:
        _entry.crop = Rect2()
        return
    var _union: Rect2 = Rect2()
    var _has: bool = false
    for _index in range(_layers.size()):
        if not _drawn[_index]:
            continue
        var _layer = _layers[_index]
        var _bbox
        if _crop_per_frame:
            var _data = _texture_frame_data(_layer)
            if _data == null:
                _entry.crop = Rect2()
                return
            var _crop_frame: int = _body_frame_index
            if _index >= 5:
                _crop_frame = max(0, _layer.frame)
            if _crop_frame >= _data.rects.size():
                continue
            _bbox = _data.rects[_crop_frame]
            if _index >= 6 and _bbox.size.x > 0.0 and _bbox.size.y > 0.0:
                var _off: Vector2 = _weapon_offset(_layer, _body)
                if _off != Vector2.ZERO:
                    _bbox = Rect2(_bbox.position + _off, _bbox.size).intersection(Rect2(Vector2.ZERO, Vector2.ONE))
        else:
            _bbox = _texture_bbox(_layer)
            if _bbox == null:
                _entry.crop = Rect2()
                return
        if _bbox.size.x <= 0.0 or _bbox.size.y <= 0.0:
            continue
        _union = _bbox if not _has else _union.merge(_bbox)
        _has = true
    _entry.crop = _union if _has else Rect2()

func _apply_crop_rect(_entry: Dictionary)-> void:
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

func _weapon_offset(_weapon: Sprite2D, _body: Sprite2D)-> Vector2:
    var _size: Vector2 = _frame_size(_body)
    if _size.x <= 0.0 or _size.y <= 0.0:
        return Vector2.ZERO
    if _weapon.centered != _body.centered:
        return Vector2.ZERO
    return(_weapon.position - _body.position) / _size

func _bind_part(_part: Sprite2D, _entry: Dictionary, _index: int)-> void:
    _part.set_meta("body_composite_want_visible", _part.visible)
    _part.set_meta("body_composite_hiding", false)
    if not _part.has_meta("body_composite_bound"):
        _part.set_meta("body_composite_bound", true)
        _part.visibility_changed.connect(_on_part_visibility_changed.bind(_part, _entry, _index))

func _on_part_visibility_changed(_part: Sprite2D, _entry: Dictionary, _index: int)-> void:
    if bool(_part.get_meta("body_composite_hiding", false)):
        return
    _part.set_meta("body_composite_want_visible", _part.visible)
    _entry.on_flags[_index] = bool(_part.visible) and _part.texture != null
    _entry.any_on = -1
    if _part.visible:
        _hide_part(_part)

# RND-A: 直接改 visible 会触发 visibility_changed，处理函数会把部件又藏回去，所以用 hiding 标记隔离。
func _hide_part(_part: Sprite2D)-> void:
    _part.set_meta("body_composite_hiding", true)
    _part.visible = false
    _part.set_meta("body_composite_hiding", false)

func _refresh_entry_caches(_entry: Dictionary)-> void:
    _entry.cache_tick = int(_entry.cache_tick) + 1


    if _entry.cache_tick <= 10 or(_entry.cache_tick % 120) == 0:
        _entry.grid_key = -1
        _entry.flags_ready = false
    var _body: Sprite2D = _entry.body
    var _key: int = _texture_grid_key(_body)
    var _flags_key: int = _texture_ref_key(_body)
    var _parts: Array = _entry.parts
    for _index in range(_parts.size()):
        _key =(_key * 1000003 + _texture_grid_key(_parts[_index])) & 0
        _flags_key =(_flags_key * 1000003 + _texture_ref_key(_parts[_index])) & 0
    var _weapons: Array = [_entry.shadow, _entry.vice_weapon, _entry.main_weapon]
    for _index2 in range(_weapons.size()):
        _key =(_key * 1000003 + _texture_grid_key(_weapons[_index2])) & 0
        _flags_key =(_flags_key * 1000003 + _texture_ref_key(_weapons[_index2])) & 0
    if _key != _entry.grid_key:
        _entry.grid_key = _key
        _entry.body_frame_size = _frame_size(_body)
        for _index3 in range(_parts.size()):
            _entry.layer_match[_index3] = _layer_frame_match(_parts[_index3], _body, _entry.body_frame_size)
        _entry.layer_match[5] = _entry.shadow != null and _texture_ready(_entry.shadow.texture)
        _entry.layer_match[6] = _layer_frame_match(_entry.vice_weapon, _body, _entry.body_frame_size)
        _entry.layer_match[7] = _layer_frame_match(_entry.main_weapon, _body, _entry.body_frame_size)
    if not _entry.flags_ready or _flags_key != _entry.flags_texture_key:
        _entry.flags_texture_key = _flags_key
        _entry.flags_ready = true
        _refresh_on_flags(_entry)

func _texture_ref_key(_sprite: Sprite2D)-> int:
    if _sprite == null or not is_instance_valid(_sprite) or _sprite.texture == null:
        return 0
    return _sprite.texture.get_instance_id()

func _texture_grid_key(_sprite: Sprite2D)-> int:
    if _sprite == null or not is_instance_valid(_sprite) or _sprite.texture == null:
        return 0
    var _size: Vector2 = _sprite.texture.get_size()
    return(_sprite.texture.get_instance_id() * 1000003 \
    + max(1, _sprite.hframes) * 10007 + max(1, _sprite.vframes) * 101 \
    + int(_size.x) * 13 + int(_size.y)) & 0

func _refresh_on_flags(_entry: Dictionary)-> void:
    var _parts: Array = _entry.parts
    for _index in range(_parts.size()):
        var _part: Sprite2D = _parts[_index]
        var _want: bool = bool(_part.get_meta("body_composite_want_visible", _part.visible))
        _entry.on_flags[_index] = _want and _part.texture != null
    var _weapons: Array = [_entry.shadow, _entry.vice_weapon, _entry.main_weapon]
    for _index in range(_weapons.size()):
        var _weapon = _weapons[_index]
        if _weapon == null or not is_instance_valid(_weapon):
            _entry.on_flags[5 + _index] = false
            continue
        var _weapon_want: bool = bool(_weapon.get_meta("body_composite_want_visible", _weapon.visible))
        _entry.on_flags[5 + _index] = _weapon_want and _weapon.texture != null
    _entry.any_on = -1

func _hide_all_parts(_entry: Dictionary)-> void:
    for _part in _entry.parts:
        _hide_part(_part)
    for _part in[_entry.shadow, _entry.vice_weapon, _entry.main_weapon]:
        if _part != null and is_instance_valid(_part):
            _hide_part(_part)

func _any_on(_entry: Dictionary)-> bool:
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

func _refresh_entry(_entry: Dictionary)-> void:

    _refresh_entry_caches(_entry)
    var _parts: Array = _entry.parts
    var _comp: Sprite2D = _entry.comp
    var _material: ShaderMaterial = _entry.material
    var _body: Sprite2D = _entry.body

    var _body_frame: Vector2 = _entry.body_frame_size
    if not _texture_ready(_body.texture) or _body_frame.x <= 0.0 or _body_frame.y <= 0.0:

        _comp.visible = false
        if _entry.parts_hidden:
            _restore_parts(_entry)
            _entry.parts_hidden = false
        return

    _comp.visible = _entry.shape.visible and _any_on(_entry) and bool(_entry.soldier.is_visible_in_tree())

    if _comp.texture != _body.texture:
        _comp.texture = _body.texture

    var _body_rect: Vector4 = _frame_rect(_body)
    if _entry.last_body_rect != _body_rect:
        _material.set_shader_parameter("body_rect", _body_rect)
        _entry.last_body_rect = _body_rect

    _comp.centered = _body.centered
    if _entry.last_flip != Vector2(1.0 if _body.flip_h else 0.0, 1.0 if _body.flip_v else 0.0):
        _entry.last_flip = Vector2(1.0 if _body.flip_h else 0.0, 1.0 if _body.flip_v else 0.0)
        _comp.flip_h = _body.flip_h
        _comp.flip_v = _body.flip_v
    if _entry.last_comp_position != _body.position:
        _entry.last_comp_position = _body.position
        _comp.position = _body.position
    if _entry.last_comp_rotation != _body.rotation:
        _entry.last_comp_rotation = _body.rotation
        _comp.rotation = _body.rotation
    if _entry.last_comp_scale != _body.scale:
        _entry.last_comp_scale = _body.scale
        _comp.scale = _body.scale
    if _entry.last_comp_skew != _body.skew:
        _entry.last_comp_skew = _body.skew
        _comp.skew = _body.skew

    _update_crop(_entry)
    _apply_crop_rect(_entry)

    for _index in range(BODY_PART_NAMES.size()):
        var _part: Sprite2D = _parts[_index]
        if _entry.last_texture[_index] != _part.texture:
            _material.set_shader_parameter(BODY_UNIFORM_TEX[_index], _safe_texture(_part.texture))
            _entry.last_texture[_index] = _part.texture

        var _color: Color = _part.modulate * _part.self_modulate
        if _entry.last_color[_index] != _color:
            _material.set_shader_parameter(BODY_UNIFORM_COLOR[_index], _color)
            _entry.last_color[_index] = _color

        var _on: float = 1.0 if _entry.on_flags[_index] and _entry.layer_match[_index] else 0.0
        if _entry.last_on[_index] != _on:
            _material.set_shader_parameter(BODY_UNIFORM_ON[_index], _on)
            _entry.last_on[_index] = _on

    var _shadow: Sprite2D = _entry.shadow
    if _shadow != null and is_instance_valid(_shadow):
        if _entry.last_shadow_tex != _shadow.texture:
            _material.set_shader_parameter("shadow_tex", _safe_texture(_shadow.texture))
            _entry.last_shadow_tex = _shadow.texture
        var _shadow_color: Color = _shadow.modulate * _shadow.self_modulate
        if _entry.last_shadow_color != _shadow_color:
            _material.set_shader_parameter("shadow_color", _shadow_color)
            _entry.last_shadow_color = _shadow_color
        var _shadow_on: float = 1.0 if _entry.on_flags[5] else 0.0
        if _shadow.texture == null:
            _shadow_on = 0.0
        if _entry.last_shadow_on != _shadow_on:
            _material.set_shader_parameter("shadow_on", _shadow_on)
            _entry.last_shadow_on = _shadow_on
        var _shadow_rect: Vector4 = _frame_rect(_shadow)
        if _entry.last_shadow_rect != _shadow_rect:
            _material.set_shader_parameter("shadow_rect", _shadow_rect)
            _entry.last_shadow_rect = _shadow_rect

    var _vice: Sprite2D = _entry.vice_weapon
    if _vice != null and is_instance_valid(_vice):
        var _slot: Dictionary = WEAPON_SLOTS[0]
        if _entry.last_vice_tex != _vice.texture:
            _material.set_shader_parameter(_slot.tex, _safe_texture(_vice.texture))
            _entry.last_vice_tex = _vice.texture
        var _vice_color: Color = _vice.modulate * _vice.self_modulate
        if _entry.last_vice_color != _vice_color:
            _material.set_shader_parameter(_slot.color, _vice_color)
            _entry.last_vice_color = _vice_color
        var _vice_on: float = 1.0 if _entry.on_flags[6] and _entry.layer_match[6] else 0.0
        if _entry.last_vice_on != _vice_on:
            _material.set_shader_parameter(_slot.on, _vice_on)
            _entry.last_vice_on = _vice_on
        var _vice_rect: Vector4 = _frame_rect(_vice)
        if _entry.last_vice_rect != _vice_rect:
            _material.set_shader_parameter(_slot.rect, _vice_rect)
            _entry.last_vice_rect = _vice_rect
        var _vice_offset: Vector2 = _weapon_offset(_vice, _body)
        if _entry.last_vice_offset != _vice_offset:
            _material.set_shader_parameter(_slot.offset, _vice_offset)
            _entry.last_vice_offset = _vice_offset

    var _main: Sprite2D = _entry.main_weapon
    if _main != null and is_instance_valid(_main):
        var _slot: Dictionary = WEAPON_SLOTS[1]
        if _entry.last_main_tex != _main.texture:
            _material.set_shader_parameter(_slot.tex, _safe_texture(_main.texture))
            _entry.last_main_tex = _main.texture
        var _main_color: Color = _main.modulate * _main.self_modulate
        if _entry.last_main_color != _main_color:
            _material.set_shader_parameter(_slot.color, _main_color)
            _entry.last_main_color = _main_color
        var _main_on: float = 1.0 if _entry.on_flags[7] and _entry.layer_match[7] else 0.0
        if _entry.last_main_on != _main_on:
            _material.set_shader_parameter(_slot.on, _main_on)
            _entry.last_main_on = _main_on
        var _main_rect: Vector4 = _frame_rect(_main)
        if _entry.last_main_rect != _main_rect:
            _material.set_shader_parameter(_slot.rect, _main_rect)
            _entry.last_main_rect = _main_rect
        var _main_offset: Vector2 = _weapon_offset(_main, _body)
        if _entry.last_main_offset != _main_offset:
            _material.set_shader_parameter(_slot.offset, _main_offset)
            _entry.last_main_offset = _main_offset




    if not _entry.parts_hidden and _body.texture != null and _any_on(_entry):
        _hide_all_parts(_entry)
        _entry.parts_hidden = true

func _frame_rect(_sprite: Sprite2D)-> Vector4:
    var _cols: int = max(1, _sprite.hframes)
    var _rows: int = max(1, _sprite.vframes)
    var _index: int = max(0, _sprite.frame)
    var _col: int = _index % _cols
    var _row: int = int(floor(float(_index) / float(_cols)))
    return Vector4(float(_col) / float(_cols), float(_row) / float(_rows), 1.0 / float(_cols), 1.0 / float(_rows))