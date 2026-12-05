# RND-A: 搬运自v60x（rodri-src/v60x/game/soldier/SoldierPartTextureCache.gd），逻辑原样搬运，未改动。
# RND-A: 士兵部件纹理缓存：士兵部件图（res://resource/bs/soldierPart/）是逐帧小图，
#         同兵种同装备的士兵会反复加载同一张图，这里用静态 Dictionary 缓存 ImageTexture，避免重复解码。
# RND-A: 只缓存 PART_ROOT 前缀下的路径，其它纹理（武器/特效）走原版加载，不进缓存。
extends RefCounted




const PART_ROOT = "res://resource/bs/soldierPart/"

const ENABLED: = true

static var _enabled: = ENABLED

static var _cache: Dictionary = {}

static var _hit_count: = 0

static var _load_count: = 0

static func set_enabled(_value: bool)-> void:
    _enabled = _value
    if not _enabled:
        _cache.clear()

static func is_enabled()-> bool:
    return _enabled

static func get_stats()-> Dictionary:
    return {
        "enabled": _enabled,
        "cached": _cache.size(),
        "hits": _hit_count,
        "loads": _load_count,
    }

static func get_texture(_path: String):
    if not _enabled:
        return null
    if not _path.begins_with(PART_ROOT):
        return null
    if _cache.has(_path):
        _hit_count += 1
        return _cache[_path]

    var _img: = Image.new()
    if _img.load(_path) != OK:
        return null

    var _texture: = ImageTexture.create_from_image(_img)
    _cache[_path] = _texture
    _load_count += 1
    return _texture