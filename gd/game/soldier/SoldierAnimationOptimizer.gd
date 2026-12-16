extends RefCounted

# 同一动作内逐帧完全相同的精灵才共享一条离散轨道。
# 另外三层常有独立的帧号或时间表，任一不同时保留三条原轨道。
const CORE_PATHS := [
    ^"Shape/Body:frame", ^"Shape/Hair:frame", ^"Shape/Armour:frame",
    ^"Shape/Helmet:frame", ^"Shape/ViceWeapon:frame", ^"Shape/BShield:frame",
]
const EXTRA_PATHS := [^"Shape/MainWeapon:frame", ^"Shape/Blood:frame", ^"BackShape/MainWeapon:frame"]

static var _source: AnimationLibrary
static var _optimized: AnimationLibrary

static func optimize(player: AnimationPlayer) -> void:
    if not player.has_animation_library(&""):
        return
    var source := player.get_animation_library(&"")
    if source == null or source == _optimized:
        return
    if _source != source:
        _source = source
        _optimized = AnimationLibrary.new()
        for key in source.get_animation_list():
            var clip := source.get_animation(key)
            if key != &"RESET" and not String(key).begins_with("die"):
                clip = _merge_clip(clip)
            _optimized.add_animation(key, clip)
    player.remove_animation_library(&"")
    player.add_animation_library(&"", _optimized)

static func _merge_clip(clip: Animation) -> Animation:
    # 自定义资源有重名属性轨道时，沿用原库的混合顺序。
    var paths := {}
    for index in clip.get_track_count():
        if clip.track_get_type(index) != Animation.TYPE_VALUE:
            continue
        var path := clip.track_get_path(index)
        if paths.has(path):
            return clip
        paths[path] = index

    var core: Array[int] = []
    var extras: Array[int] = []
    for path in CORE_PATHS:
        var track: int = paths.get(path, -1)
        if track < 0 or not _matches(clip, track, track if core.is_empty() else core[0]):
            return clip
        core.append(track)
    for path in EXTRA_PATHS:
        var track: int = paths.get(path, -1)
        if track < 0 or not _matches(clip, track, core[0]):
            break
        extras.append(track)

    var merged := clip.duplicate() as Animation
    var full := extras.size() == EXTRA_PATHS.size()
    merged.track_set_path(core.pop_front(), ^".:_shared_frame" if full else ^".:_body_frame")
    if full:
        core.append_array(extras)
    core.sort()
    for i in range(core.size() - 1, -1, -1):
        merged.remove_track(core[i])
    return merged

static func _matches(clip: Animation, track: int, reference: int) -> bool:
    if not clip.track_is_enabled(track) or clip.value_track_get_update_mode(track) != Animation.UPDATE_DISCRETE:
        return false
    if clip.track_get_key_count(track) != clip.track_get_key_count(reference) \
    or clip.track_get_interpolation_type(track) != clip.track_get_interpolation_type(reference) \
    or clip.track_get_interpolation_loop_wrap(track) != clip.track_get_interpolation_loop_wrap(reference):
        return false
    for index in clip.track_get_key_count(track):
        var frame = clip.track_get_key_value(track, index)
        if typeof(frame) != TYPE_INT or frame != clip.track_get_key_value(reference, index) \
        or clip.track_get_key_time(track, index) != clip.track_get_key_time(reference, index) \
        or clip.track_get_key_transition(track, index) != clip.track_get_key_transition(reference, index):
            return false
    return true
