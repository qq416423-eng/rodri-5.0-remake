class_name SoldierCrowdPhysics extends Node

const STRESS_COMPARE := preload("res://gd/game/StressTestButtons.gd")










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

const NEIGHBOR_CELL_OFFSET: Array[Vector2i] = [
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
# 登记名单改变时才重建顺序快照。只缓存引用，每帧仍检查存活状态并读取实时位置。
var _roster_dirty := true
var _roster: Array = []
var _next_in_cell := PackedInt32Array()
var _tail_by_head := PackedInt32Array()

# Optional Godot 4.3 extension. Without explicit opt-in the stock path stays active.
var _native_solver: RefCounted
var _live_units: Array[CharacterBody2D] = []
var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()

var _scan_counter: int = 0

var _obstacle_grid: Dictionary = {}
var _obstacle_neighbors: Dictionary = {}

func setup(_battle_scene)-> void:
    _battle = _battle_scene
    if not _enabled:
        return
    _instance = self
    if "--rust-crowd" in OS.get_cmdline_user_args() or ProjectSettings.get_setting("rodri/rust_crowd", false):
        if ClassDB.class_exists(&"RodriCrowd") and ClassDB.can_instantiate(&"RodriCrowd"):
            _native_solver = ClassDB.instantiate(&"RodriCrowd")
        else:
            push_warning("Rust crowd extension missing, using GDScript.")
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


func move_soldier(_soldier: CharacterBody2D)-> void:
    var _id: int = _soldier.get_instance_id()
    if not _soldiers.has(_id):
        _insert_soldier(_soldier)

    var _delta: float = _soldier.get_physics_process_delta_time()
    var _step: Vector2 = _soldier.velocity * _delta
    var _step_length_squared: float = _step.length_squared()
    if _step_length_squared < 0.000001:
        return

    var _position: Vector2 = _soldier.global_position
    if STRESS_COMPARE.use_baseline:
        if _soldier.collision_mask != 0 and _baseline_is_near_obstacle(_position, sqrt(_step_length_squared) + SOLDIER_RADIUS + OBSTACLE_EXTRA_MARGIN):
            _soldier.move_and_slide()
            return
    elif not _obstacle_neighbors.is_empty() and _soldier.collision_mask != 0:
        if _is_near_obstacle(_position, _step_length_squared):
            _soldier.move_and_slide()
            return

    _soldier.global_position = _position + _step

func _scan_soldiers()-> void:
    if _battle == null or not is_instance_valid(_battle):
        return
    for _id in _soldiers.keys():
        var _soldier = _soldiers[_id]
        if not is_instance_valid(_soldier) or not SoldierUtils.is_living_by_soldier_node(_soldier):
            _soldiers.erase(_id)
            _roster_dirty = true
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
    _roster_dirty = true

func _remove_soldier(_soldier)-> void:
    if _soldier == null or not is_instance_valid(_soldier):
        return
    if _soldiers.erase(_soldier.get_instance_id()):
        _roster_dirty = true

func _separation_pass(_delta: float)-> void:
    _grid.clear()
    # 按登记顺序串起同格士兵。格子只存首位索引，避免每帧为每个格子单独创建数组。
    if _roster_dirty:
        _roster = _soldiers.values()
        _roster_dirty = false
        _next_in_cell.resize(_roster.size())
        _tail_by_head.resize(_roster.size())
    if _native_solver != null and _battle.soldier_root_node.global_transform == Transform2D.IDENTITY:
        if _separate_native():
            return
    _next_in_cell.fill(-1)
    var _units := _roster
    for _i in _units.size():
        var _soldier = _units[_i]
        if not is_instance_valid(_soldier):
            continue
        if not SoldierUtils.is_living_by_soldier_node(_soldier):
            continue
        var _position: Vector2 = _soldier.global_position
        var _cell := Vector2i(floori(_position.x / CELL_SIZE), floori(_position.y / CELL_SIZE))
        var _head: int = _grid.get(_cell, -1)
        if _head == -1:
            _grid[_cell] = _i
            _tail_by_head[_i] = _i
        else:
            _next_in_cell[_tail_by_head[_head]] = _i
            _tail_by_head[_head] = _i

    # 分离会立刻改变后续计算的位置，保持先同格再邻格的处理顺序。
    for _cell: Vector2i in _grid:
        var _head: int = _grid[_cell]
        if _next_in_cell[_head] != -1:
            _resolve_cells(_head, _head)
        for _offset in NEIGHBOR_CELL_OFFSET:
            var _other: int = _grid.get(_cell + _offset, -1)
            if _other != -1:
                _resolve_cells(_head, _other)

# Keep the live filter and all scene access here. The native solver only sees
# two ordered arrays and returns final positions. Do not reuse last frame's grid.
func _separate_native() -> bool:
    var _n := _roster.size()
    _live_units.resize(_n)
    _positions.resize(_n)
    _velocities.resize(_n)
    var _count := 0
    for _unit in _roster:
        if not is_instance_valid(_unit) or not SoldierUtils.is_living_by_soldier_node(_unit):
            continue
        var _body: CharacterBody2D = _unit
        _live_units[_count] = _body
        _positions[_count] = _body.global_position
        _velocities[_count] = _body.velocity
        _count += 1
    if _count < 2:
        return true
    _positions.resize(_count)
    _velocities.resize(_count)
    var _out: PackedVector2Array = _native_solver.separate(_positions, _velocities)
    if _out.size() != _count:
        _native_solver = null
        push_warning("Invalid crowd result, using GDScript.")
        return false
    for _i in _count:
        if _positions[_i] != _out[_i]:
            _live_units[_i].global_position = _out[_i]
    return true

func _resolve_cells(_head: int, _other: int)-> void:
    var _i := _head
    while _i != -1:
        var _a: CharacterBody2D = _roster[_i]
        var _a_position := _a.global_position
        var _j := _next_in_cell[_i] if _head == _other else _other
        while _j != -1:
            var _b: CharacterBody2D = _roster[_j]
            _j = _next_in_cell[_j]
            var _b_position := _b.global_position
            var _offset: Vector2 = _b_position - _a_position
            var _distance_squared: float = _offset.length_squared()
            if _distance_squared >= SOLDIER_MIN_DIST_SQ:
                continue
            _resolve_overlap(_a, _b, _a_position, _b_position, _offset, _distance_squared)
            _a_position = _a.global_position
        _i = _next_in_cell[_i]

func _resolve_overlap(_a: CharacterBody2D, _b: CharacterBody2D, _a_position: Vector2, _b_position: Vector2, _offset: Vector2, _distance_squared: float)-> void:
    var _distance: float = sqrt(_distance_squared)
    var _normal: Vector2 = _offset / _distance if _distance > 0.0001 else Vector2.DOWN
    var _overlap: float = SOLDIER_MIN_DIST - _distance
    var _a_weight: float = maxf(0.0, _a.velocity.dot(_normal))
    var _b_weight: float = maxf(0.0, -(_b.velocity.dot(_normal)))
    var _total: float = _a_weight + _b_weight
    if _total <= 0.000001:
        _a_weight = 0.5
        _b_weight = 0.5
        _total = 1.0
    _a.global_position = _a_position - _normal *(_overlap * _a_weight / _total)
    _b.global_position = _b_position + _normal *(_overlap * _b_weight / _total)

func _is_near_obstacle(_position: Vector2, _step_length_squared: float)-> bool:
    var cell := Vector2i(floori(_position.x / OBSTACLE_CELL_SIZE), floori(_position.y / OBSTACLE_CELL_SIZE))
    var rects = _obstacle_neighbors.get(cell)
    if rects == null:
        return false
    var radius := sqrt(_step_length_squared) + SOLDIER_RADIUS + OBSTACLE_EXTRA_MARGIN
    var radius_sq := radius * radius
    for rect: Rect2 in rects:
        var closest := _position.clamp(rect.position, rect.end)
        if _position.distance_squared_to(closest) <= radius_sq:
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
    _obstacle_neighbors.clear()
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

    if STRESS_COMPARE.use_baseline:
        _baseline_finalize_obstacles()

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
    if STRESS_COMPARE.use_baseline:
        _baseline_add_obstacle_rect(_rect)
        return
    if _rect.size.x <= 0.0 or _rect.size.y <= 0.0:
        return
    var _start_x: int = int(floor(_rect.position.x / OBSTACLE_CELL_SIZE))
    var _start_y: int = int(floor(_rect.position.y / OBSTACLE_CELL_SIZE))
    var _end_x: int = int(floor(_rect.end.x / OBSTACLE_CELL_SIZE))
    var _end_y: int = int(floor(_rect.end.y / OBSTACLE_CELL_SIZE))
    # 原来的九宫格等价于把矩形占用的格子向四周扩一格。
    # 跨多格的同一障碍在每个查询格只登记一次。
    for x in range(_start_x - 1, _end_x + 2):
        for y in range(_start_y - 1, _end_y + 2):
            var key := Vector2i(x, y)
            var rects = _obstacle_neighbors.get(key)
            if rects == null:
                _obstacle_neighbors[key] = [_rect]
            else:
                rects.append(_rect)

func _baseline_is_near_obstacle(_position: Vector2, _radius: float)-> bool:
    if _obstacle_neighbors.is_empty():
        return false
    var _cell := Vector2i(floori(_position.x / OBSTACLE_CELL_SIZE), floori(_position.y / OBSTACLE_CELL_SIZE))
    var _lists = _obstacle_neighbors.get(_cell)
    if _lists == null:
        return false
    var _radius_squared: float = _radius * _radius
    for _list: Array in _lists:
        for _rect: Rect2 in _list:
            var _closest := Vector2(
                clampf(_position.x, _rect.position.x, _rect.end.x),
                clampf(_position.y, _rect.position.y, _rect.end.y))
            if _position.distance_squared_to(_closest) <= _radius_squared:
                return true
    return false

func _baseline_finalize_obstacles() -> void:
    # 固定障碍只在建图时查九宫格。按原 dx、dy 顺序登记来源格的列表引用。
    var _cells: Array = _obstacle_grid.keys()
    for _dx in range(-1, 2):
        for _dy in range(-1, 2):
            var _offset := Vector2i(_dx, _dy)
            for _cell: Vector2i in _cells:
                var _query_cell := _cell - _offset
                var _lists = _obstacle_neighbors.get(_query_cell)
                if _lists == null:
                    _obstacle_neighbors[_query_cell] = [_obstacle_grid[_cell]]
                else:
                    _lists.append(_obstacle_grid[_cell])

func _baseline_add_obstacle_rect(_rect: Rect2)-> void:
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
