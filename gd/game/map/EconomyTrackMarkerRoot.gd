# 经营支柱 M3 前置: 地图标记的总管
#
# 每条「进行中」的目标对应一个标记（EconomyTrackMarker）。目标完成、过期或被删掉时，
# 对应的标记一起收掉。刷新方式：每帧比对一次「列表版本号」和「今天的世界天数」。
# 不新建 Timer，天数只用 WSData.system_counter。
class_name EconomyTrackMarkerRoot extends Node2D


const MARKER_SCENE = preload("res://tscn/game/map/EconomyTrackMarker.tscn")
# M4 第 5 步: 玩家队伍头上的执照旗子，跟着队伍走（和标记同一层，只建一面）
const FLAG_SCENE = preload("res://tscn/game/map/EconomyCaravanFlag.tscn")

var _revision: int = -1
var _day: int = -1
var _marker_by_id: Dictionary = {}
var _flag_node: EconomyCaravanFlag = null
var _caravan_badge_node: EconomyCaravanBadge = null

func _ready() -> void :
    _ensure_flag()
    _ensure_caravan_badge()


# 执照旗子只挂一面（读档重进、场景重建都复用）
func _ensure_flag() -> void :
    if _flag_node != null and is_instance_valid(_flag_node):
        return
    _flag_node = FLAG_SCENE.instantiate()
    _flag_node.name = "EconomyCaravanFlag"
    add_child(_flag_node)


# M4 行商 2.0: 大地图车队外观跟随徽章（1~4 级可见驮驴/货车/双车/护卫车队）
func _ensure_caravan_badge() -> void :
    if _caravan_badge_node != null and is_instance_valid(_caravan_badge_node):
        return
    _caravan_badge_node = EconomyCaravanBadge.new()
    _caravan_badge_node.name = "EconomyCaravanBadge"
    add_child(_caravan_badge_node)
func _process(_delta: float) -> void :
    var _revision_now: int = EconomyTrackUtils.get_revision()
    var _day_now: int = int(WSData.get_system_counter())
    if _revision_now == _revision and _day_now == _day:
        return
    refresh()


func refresh() -> void :
    _revision = EconomyTrackUtils.get_revision()
    _day = int(WSData.get_system_counter())

    var _alive: Dictionary = {}
    for _target: Dictionary in EconomyTrackUtils.get_active_targets():
        var _id: String = str(_target.get(EconomyTrackConstants.FIELD_ID, ""))
        if _id == "":
            continue
        _alive[_id] = true
        if not _marker_by_id.has(_id):
            var _marker: EconomyTrackMarker = MARKER_SCENE.instantiate()
            add_child(_marker)
            _marker_by_id[_id] = _marker
        _marker_by_id[_id].setup(_target)

    for _id: String in _marker_by_id.keys():
        if not _alive.has(_id):
            var _old: Node = _marker_by_id[_id]
            _marker_by_id.erase(_id)
            if is_instance_valid(_old):
                _old.queue_free()


# ------------------------------------------------------------------ 给测试用

func get_marker_count() -> int:
    return _marker_by_id.size()


func get_marker(_id: String) -> EconomyTrackMarker:
    return _marker_by_id.get(_id)


# 执照旗子（M4 第 5 步）：测试和实拍脚本用它量位置
func get_flag() -> EconomyCaravanFlag:
    return _flag_node


# 车队跟随徽章（M4 行商 2.0）：测试和实拍脚本用它量位置
func get_caravan_badge() -> EconomyCaravanBadge:
    return _caravan_badge_node
