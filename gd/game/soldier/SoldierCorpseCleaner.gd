extends Node






const CORPSE_FADE_DELAY: float = 8.0
const CORPSE_FADE_DURATION: float = 2.0
const CORPSE_MAX_COUNT: int = 120
const CORPSE_FAST_FADE_DURATION: float = 1.0

const PRUNE_INTERVAL: int = 30

var _battle: Node = null
var _corpse_list: Array = []
var _process_counter: int = 0

func setup(_battle_scene)-> void:
    _battle = _battle_scene
    set_process(true)

func reset()-> void:
    _corpse_list.clear()
    _process_counter = 0

func add_corpse(_soldier)-> void:
    if OS.get_environment("CORPSE_OFF") == "1":
        return
    if _soldier == null or not is_instance_valid(_soldier):
        return
    if _soldier.has_meta("corpse_hidden"):
        return
    for _item in _corpse_list:
        if is_instance_valid(_item.node) and _item.node == _soldier:
            return

    var _item: Dictionary = {"node": _soldier, "fading": false, "done": false, "tween": null}
    _corpse_list.append(_item)

    var _tween: Tween = _soldier.create_tween()
    _tween.tween_interval(CORPSE_FADE_DELAY)
    _tween.tween_callback(_start_fade.bind(_item, CORPSE_FADE_DURATION))
    _item.tween = _tween

    _trim_count()

func _trim_count()-> void:
    _prune_list()
    if _corpse_list.size() <= CORPSE_MAX_COUNT:
        return
    for _item in _corpse_list:
        if _item.done or _item.fading:
            continue
        if not is_instance_valid(_item.node):
            continue
        _start_fade(_item, CORPSE_FAST_FADE_DURATION)
        return

func _prune_list()-> void:
    for _index in range(_corpse_list.size() - 1, -1, -1):
        var _item: Dictionary = _corpse_list[_index]
        if _item.done or not is_instance_valid(_item.node):
            _corpse_list.remove_at(_index)

func _start_fade(_item: Dictionary, _duration: float)-> void:
    if _item.done or _item.fading:
        return
    var _node = _item.node
    if _node == null or not is_instance_valid(_node):
        _item.done = true
        return
    _item.fading = true

    var _old_tween = _item.tween
    if _old_tween != null and _old_tween.is_valid():
        _old_tween.kill()

    var _tween: Tween = _node.create_tween()
    _tween.tween_property(_node, "modulate:a", 0.0, _duration)
    _tween.tween_callback(_finish_fade.bind(_item))
    _item.tween = _tween

func _finish_fade(_item: Dictionary)-> void:
    if _item.done:
        return
    _item.done = true
    var _node = _item.node
    if _node == null or not is_instance_valid(_node):
        return
    _hide_corpse(_node)

func _hide_corpse(_node)-> void:
    _node.set_meta("corpse_hidden", true)
    if _node.has_method("remove_corpse_visual"):
        _node.remove_corpse_visual()



    if _battle != null and is_instance_valid(_battle):
        var _renderer = _battle.get_node_or_null("SoldierBodyCompositeRenderer")
        if _renderer != null and _renderer.has_method("remove_soldier"):
            _renderer.remove_soldier(_node)

func _process(_delta: float)-> void:
    _process_counter += 1
    if _process_counter < PRUNE_INTERVAL:
        return
    _process_counter = 0
    _prune_list()