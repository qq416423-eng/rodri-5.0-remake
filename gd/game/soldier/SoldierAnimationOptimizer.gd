extends Node

const STEP_PROPERTY_PATH = ".:anim_frame_step"

static var _library_cache: Dictionary = {}




static func optimize(_player: AnimationPlayer)-> Dictionary:
    if _player == null or not is_instance_valid(_player):
        return {}
    var _lib: AnimationLibrary = _player.get_animation_library("")
    if _lib == null:
        return {}
    var _key: int = _lib.get_instance_id()
    var _cached = _library_cache.get(_key)
    if _cached == null:
        _cached = _build_library(_lib)
        _library_cache[_key] = _cached
    if _player.has_animation_library(""):
        _player.remove_animation_library("")
    _player.add_animation_library("", _cached.lib)
    return _cached.tables

static func _build_library(_lib: AnimationLibrary)-> Dictionary:
    var _new_lib: = AnimationLibrary.new()
    var _tables: Dictionary = {}
    for _name in _lib.get_animation_list():
        if String(_name).begins_with("die") or _name == "RESET":
            _new_lib.add_animation(_name, _lib.get_animation(_name))
            continue
        var _source: Animation = _lib.get_animation(_name)
        var _anim: Animation = _source.duplicate(true)
        var _frame_tracks: Array = []
        for _track in range(_anim.get_track_count()):
            if _anim.track_get_type(_track) != Animation.TYPE_VALUE:
                continue
            var _path: String = str(_anim.track_get_path(_track))
            if not _path.ends_with(":frame"):
                continue
            var _part: int = _frame_part_index(_path)
            if _part < 0:
                continue
            _frame_tracks.append({"track": _track, "part": _part})
        if _frame_tracks.is_empty():
            _new_lib.add_animation(_name, _anim)
            continue

        var _times: Array = []
        for _item in _frame_tracks:
            var _track: int = _item.track
            for _k in range(_anim.track_get_key_count(_track)):
                var _t: float = _anim.track_get_key_time(_track, _k)
                if _times.is_empty() or absf(float(_times[_times.size() - 1]) - _t) > 0.000001:
                    _times.append(_t)
        _times.sort()

        var _rows: Array = []
        for _t in _times:
            var _row: Array = [-1, -1, -1, -1, -1, -1]
            for _item in _frame_tracks:
                var _track: int = _item.track
                var _part: int = _item.part
                var _value: int = -1
                for _k in range(_anim.track_get_key_count(_track)):
                    if _anim.track_get_key_time(_track, _k) <= _t + 0.000001:
                        _value = int(_anim.track_get_key_value(_track, _k))
                    else:
                        break
                _row[_part] = _value
            _rows.append(_row)
        _tables[_name] = _rows

        for _i in range(_frame_tracks.size() - 1, -1, -1):
            _anim.remove_track(_frame_tracks[_i].track)

        _anim.add_track(Animation.TYPE_VALUE, 0)
        _anim.track_set_path(0, NodePath(STEP_PROPERTY_PATH))
        _anim.value_track_set_update_mode(0, Animation.UPDATE_DISCRETE)
        for _i in range(_times.size()):
            _anim.track_insert_key(0, _times[_i], _i)

        _new_lib.add_animation(_name, _anim)
    return {"lib": _new_lib, "tables": _tables}

static func _frame_part_index(_path: String)-> int:
    if _path == "Shape/Body:frame":
        return 0
    if _path == "Shape/ViceWeapon:frame":
        return 1
    if _path == "Shape/MainWeapon:frame":
        return 2
    if _path == "Shape/BShield:frame":
        return 3
    if _path == "BackShape/MainWeapon:frame":
        return 4
    if _path == "Shape/Blood:frame":
        return 5
    return -1