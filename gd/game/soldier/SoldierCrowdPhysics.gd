class_name SoldierCrowdPhysics extends Node










const ENABLED: bool = true

const SOLDIER_RADIUS: float = 6.0
const SOLDIER_MIN_DIST: float = 12.0
const SOLDIER_MIN_DIST_SQ: float = 144.0
const CELL_SIZE: float = 16.0
const OBSTACLE_CELL_SIZE: float = 64.0
const OBSTACLE_EXTRA_MARGIN: float = 6.0
const SCAN_INTERVAL: int = 60

const SOLDIER_BODY_LAYER_MASK: int = 17
const SOLDIER_GROUP_LIST: Array[String] = ["bs_player", "bs_enemy", "bs_teammate"]

const NEIGHBOR_CELL_OFFSET: Array = [
    Vector2i(1, 0),
    Vector2i(1, 1),
    Vector2i(0, 1),
    Vector2i(-1, 1),
]

static var _enabled: bool = ENABLED

static func set_enabled(_value: bool)-> void:
    _enabled = _value

static var _instance = null

static func get_active():
    if not _enabled:
        return null
    return _instance

static func notify_soldier_stopped(_soldier)-> void:
    if _instance != null:
        _instance._remove_soldier(_soldier)

var _battle = null

var _grid: Dictionary = {}
var _soldiers: Dictionary = {}

var _scan_counter: int = 0

var _obstacle_grid: Dictionary = {}

func setup(_battle_scene)-> void:
    _battle = _battle_scene
    if not _enabled:
        return
    _instance = self
    _scan_soldiers()
    _rebuild_obstacle_grid()
    set_process(false)
    set_physics_process(true)

func _exit_tree()-> void:
    if _instance == self:
        _instance = null

func _physics_process(_delta)-> void:
    if not _enabled or _battle == null or not is_instance_valid(_battle):
        return
    _scan_counter += 1
    if _scan_counter >= SCAN_INTERVAL:
        _scan_counter = 0
        _scan_soldiers()
    _separation_pass(_delta)


func move_soldier(_soldier)-> void:
    var _id: int = _soldier.get_instance_id()
    if not _soldiers.has(_id):
        _insert_soldier(_soldier)

    var _delta: float = _soldier.get_physics_process_delta_time()
    var _step: Vector2 = _soldier.velocity * _delta
    var _step_length_squared: float = _step.length_squared()
    if _step_length_squared < 0.000001:
        return

    if _soldier.collision_mask != 0 \
    and _is_near_obstacle(_soldier.global_position, sqrt(_step_length_squared) + SOLDIER_RADIUS + OBSTACLE_EXTRA_MARGIN):
        _soldier.move_and_slide()
        return

    _soldier.global_position += _step

func _scan_soldiers()-> void:
    if _battle == null or not is_instance_valid(_battle):
        return
    for _id in _soldiers.keys():
        var _soldier = _soldiers[_id]
        if not is_instance_valid(_soldier) or not SoldierUtils.is_living_by_soldier_node(_soldier):
            _soldiers.erase(_id)
    for _child in _battle.soldier_root_node.get_children():
        if not _is_soldier_node(_child):
            continue
        if not SoldierUtils.is_living_by_soldier_node(_child):
            continue
        if _soldiers.has(_child.get_instance_id()):
            continue
        _insert_soldier(_child)

func _is_soldier_node(_node)-> bool:
    for _group_name in SOLDIER_GROUP_LIST:
        if _node.is_in_group(_group_name):
            return true
    return false

func _insert_soldier(_soldier)-> void:
    if _soldier == null or not is_instance_valid(_soldier):
        return
    if not SoldierUtils.is_living_by_soldier_node(_soldier):
        return
    _soldiers[_soldier.get_instance_id()] = _soldier

func _remove_soldier(_soldier)-> void:
    if _soldier == null or not is_instance_valid(_soldier):
        return
    _soldiers.erase(_soldier.get_instance_id())

func _cell_of(_position: Vector2)-> Vector2i:
    return Vector2i(int(floor(_position.x / CELL_SIZE)), int(floor(_position.y / CELL_SIZE)))

func _separation_pass(_delta: float)-> void:
    _grid.clear()
    for _id in _soldiers:
        var _soldier = _soldiers[_id]
        if not is_instance_valid(_soldier):
            continue
        if not SoldierUtils.is_living_by_soldier_node(_soldier):
            continue
        var _cell: Vector2i = _cell_of(_soldier.global_position)
        var _list = _grid.get(_cell)
        if _list == null:
            _grid[_cell] = [_soldier]
        else:
            _list.append(_soldier)

    for _cell in _grid.keys():
        var _list = _grid[_cell]
        _resolve_same_cell(_list, _delta)
        for _offset in NEIGHBOR_CELL_OFFSET:
            var _other_list = _grid.get(_cell + _offset)
            if _other_list == null:
                continue
            _resolve_cross_cell(_list, _other_list, _delta)

func _resolve_same_cell(_list: Array, _delta: float)-> void:
    var _size: int = _list.size()
    if _size <= 1:
        return
    for _index in range(_size - 1):
        var _a = _list[_index]
        for _other_index in range(_index + 1, _size):
            _resolve_pair(_a, _list[_other_index], _delta)

func _resolve_cross_cell(_list: Array, _other_list: Array, _delta: float)-> void:
    for _a in _list:
        for _b in _other_list:
            _resolve_pair(_a, _b, _delta)

func _resolve_pair(_a, _b, _delta: float)-> void:
    var _offset: Vector2 = _b.global_position - _a.global_position
    var _distance_squared: float = _offset.length_squared()
    if _distance_squared >= SOLDIER_MIN_DIST_SQ:
        return
    var _distance: float = sqrt(_distance_squared)
    var _normal: Vector2 = _offset / _distance if _distance > 0.0001 else Vector2.DOWN
    var _overlap: float = SOLDIER_MIN_DIST - _distance
    var _a_weight: float = max(0.0, _a.velocity.dot(_normal))
    var _b_weight: float = max(0.0, -(_b.velocity.dot(_normal)))
    var _total: float = _a_weight + _b_weight
    if _total <= 0.000001:
        _a_weight = 0.5
        _b_weight = 0.5
        _total = 1.0
    _a.global_position -= _normal *(_overlap * _a_weight / _total)
    _b.global_position += _normal *(_overlap * _b_weight / _total)

func _is_near_obstacle(_position: Vector2, _radius: float)-> bool:
    if _obstacle_grid.is_empty():
        return false
    var _cell_x: int = int(floor(_position.x / OBSTACLE_CELL_SIZE))
    var _cell_y: int = int(floor(_position.y / OBSTACLE_CELL_SIZE))
    var _radius_squared: float = _radius * _radius
    for _dx in range(-1, 2):
        for _dy in range(-1, 2):
            var _list = _obstacle_grid.get(Vector2i(_cell_x + _dx, _cell_y + _dy))
            if _list == null:
                continue
            for _rect in _list:
                var _closest: Vector2 = Vector2(
                    clamp(_position.x, _rect.position.x, _rect.end.x),
                    clamp(_position.y, _rect.position.y, _rect.end.y))
                if _position.distance_squared_to(_closest) <= _radius_squared:
                    return true
    return false

# BUGFIX-障碍网格过期: 公开刷新入口 —— 村庄驻卫战每回合重建木墙/尖刺后,
# 由 GlobalNode._mod_recreate_obstacles 调用此方法同步快照, 否则第2回合起新障碍不进网格(穿墙)、
# 被摧毁的旧障碍仍在快照里(幽灵墙)。
func refresh_obstacle_grid()-> void:
    if _battle == null or not is_instance_valid(_battle):
        return
    _rebuild_obstacle_grid()

func _rebuild_obstacle_grid()-> void:
    _obstacle_grid.clear()
    if _battle == null or not is_instance_valid(_battle):
        return
    var _stack: Array = [_battle]
    while _stack.size() > 0:
        var _node = _stack.pop_back()
        if _node is PhysicsBody2D:
            if not _is_soldier_node(_node) and _node.collision_layer != 0 \
            and(_node.collision_layer & SOLDIER_BODY_LAYER_MASK) != 0:
                _collect_body_rects(_node)
            continue
        for _child in _node.get_children():
            _stack.append(_child)

func _collect_body_rects(_body)-> void:
    for _child in _body.get_children():
        if _child is CollisionShape2D:
            if _child.disabled or _child.shape == null:
                continue
            _add_obstacle_rect(_shape_world_rect(_child.shape, _child.global_transform))
        elif _child is CollisionPolygon2D:
            if _child.disabled:
                continue
            _add_obstacle_rect(_polygon_world_rect(_child))

func _shape_world_rect(_shape: Shape2D, _transform: Transform2D)-> Rect2:
    var _rect: Rect2 = _shape.get_rect()
    var _origin: Vector2 = _transform.origin
    return Rect2(_rect.position + _origin, _rect.size)

func _polygon_world_rect(_polygon: CollisionPolygon2D)-> Rect2:
    var _points: PackedVector2Array = _polygon.polygon
    if _points.size() <= 0:
        return Rect2()
    var _world: Rect2 = Rect2(_polygon.global_transform * _points[0], Vector2.ZERO)
    for _index in range(1, _points.size()):
        _world = _world.expand(_polygon.global_transform * _points[_index])
    return _world

func _add_obstacle_rect(_rect: Rect2)-> void:
    if _rect.size.x <= 0.0 or _rect.size.y <= 0.0:
        return
    var _start_x: int = int(floor(_rect.position.x / OBSTACLE_CELL_SIZE))
    var _start_y: int = int(floor(_rect.position.y / OBSTACLE_CELL_SIZE))
    var _end_x: int = int(floor(_rect.end.x / OBSTACLE_CELL_SIZE))
    var _end_y: int = int(floor(_rect.end.y / OBSTACLE_CELL_SIZE))
    for _cell_x in range(_start_x, _end_x + 1):
        for _cell_y in range(_start_y, _end_y + 1):
            var _key: Vector2i = Vector2i(_cell_x, _cell_y)
            var _list = _obstacle_grid.get(_key)
            if _list == null:
                _obstacle_grid[_key] = [_rect]
            else:
                _list.append(_rect)