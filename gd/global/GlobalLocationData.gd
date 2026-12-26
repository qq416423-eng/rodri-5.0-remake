extends Node

# Older export templates can still use the original script paths.
var world_math: RefCounted = _load_world_math()

func _load_world_math() -> RefCounted:
    if ClassDB.can_instantiate("RodriCrowd"):
        var native = ClassDB.instantiate("RodriCrowd")
        if native.has_method("world_prices") and native.has_method("world_candidates") and native.has_method("world_nearest"):
            return native
    return null

func nearby_teams(origin: Vector2, radius_sq: float) -> Array:
    var teams: Array = WSData.team_node_info.values()
    if world_math != null and teams.size() >= 16:
        var points := PackedVector2Array()
        points.resize(teams.size())
        for i in teams.size():
            var unit: Node2D = teams[i] as Node2D
            points[i] = unit.global_position if unit else Vector2.INF
        var result := []
        for idx in world_math.world_candidates(points, origin, radius_sq):
            result.append(teams[idx])
        return result
    return teams

# Fixed map locations. Invalidate on every scene registration or removal.
var _route_codes := []
var _route_points := PackedVector2Array()

func _reset_route() -> void:
    _route_codes = []
    _route_points = PackedVector2Array()

var city_node_dic = {

}













func get_location_node(_location_code: String) -> MWLocationBase:
    var _node = city_node_dic.get(_location_code)
    if _node and is_instance_valid(_node):
        return _node
    return null

func set_location_node(_location_code: String, _node: MWLocationBase):
    _reset_route()
    city_node_dic[_location_code] = _node
    if is_instance_valid(_node) and not _node.tree_exiting.is_connected(_reset_route):
        _node.tree_exiting.connect(_reset_route, CONNECT_ONE_SHOT)


func get_location_point(_location_code: String) -> Vector2:
    var _node = city_node_dic.get(_location_code)
    if _node and is_instance_valid(_node):
        return _node.global_position
    return Vector2.ZERO


func get_nearest_location_code_by_location_code_list(
    _rel_position: Vector2, _location_code_list: Array, limit: float = CommonConstants.INT_MAX
) -> String:
    if world_math != null and _location_code_list.size() >= 4:
        if _route_codes != _location_code_list:
            _route_codes = _location_code_list.duplicate()
            _route_points.resize(_route_codes.size())
            for i in _route_codes.size():
                _route_points[i] = get_location_point(_route_codes[i])
        var index: int = world_math.world_nearest(_route_points, _rel_position, limit)
        return _location_code_list[index] if index >= 0 else ""
    var _result_code: String = ""
    var _temp_distance_square := limit
    for _location_code: String in _location_code_list:
        var _distance_square: = get_location_point(_location_code).distance_squared_to(_rel_position)
        if _distance_square < _temp_distance_square:
            _temp_distance_square = _distance_square
            _result_code = _location_code

    return _result_code

func get_nearest_location_code(
    _rel_position: Vector2, 
    _belong_country: String, 

    _location_type_list: Array
) -> String:

    var _location_code_list: Array = GlobalCountryData.get_country_location_code_list(_belong_country)

    var _candidate_locaton_code: = []
    for _location_code: String in _location_code_list:
        if not _location_type_list.has(WSLocationData.get_location_type(_location_code)):

            continue

        _candidate_locaton_code.append(_location_code)

    return get_nearest_location_code_by_location_code_list(
        _rel_position, _candidate_locaton_code
    )





func refresh_location_tag(_location_code: String) -> void :
    var _node = get_location_node(_location_code)
    if _node:
        _node.refresh_location_tag()


func show_player_avatar(_location_code: String) -> void :
    var _location_node: MWLocationBase = get_location_node(_location_code)
    if _location_node:
        _location_node.show_player_avatar()

func delete_player_avatar(_location_code: String) -> void :
    var _location_node: MWLocationBase = get_location_node(_location_code)
    if _location_node:
        _location_node.delete_player_avatar()

func get_gate_exit_point(_location_code: String, enter_point: Vector2) -> Vector2:
    var _location_node: MWLocationBase = get_location_node(_location_code)
    if not _location_node or ArrayUtils.is_empty(_location_node.nav_link_points):
        return Vector2.ZERO

    var _exit_point: = enter_point
    var _temp_distance_square: = 0.0
    for _point: Vector2 in _location_node.nav_link_points:
        var _distance: = _point.distance_squared_to(enter_point)
        if _distance > _temp_distance_square:
            _temp_distance_square = _distance
            _exit_point = _point

    return _exit_point

func get_random_entrance_position(_location_code: String) -> Vector2:
    var _node = get_location_node(_location_code)
    if _node:
        return _node.get_random_entrance_position()
    return Vector2.ZERO


func get_adjacent_city_castle_code_list(_location_code: String) -> Array[String]:
    var _location_node: MWLocationBase = get_location_node(_location_code)
    if _location_node:
        return _location_node.adjacent_nodes
    return []

func handle_hero_team_enter_location(_location_code: String, _team_uid: String) -> void :
    var _location_node: MWLocationBase = get_location_node(_location_code)
    if _location_node:
        _location_node.handle_hero_team_enter_location(_team_uid)

func handle_hero_team_exit_location(_location_code: String, _team_uid: String) -> void :
    var _location_node: MWLocationBase = get_location_node(_location_code)
    if _location_node:
        _location_node.handle_hero_team_exit_location(_team_uid)

func maybe_refresh_nop_info(_location_code: String) -> void :
    var _location_node: MWLocationBase = get_location_node(_location_code)
    if _location_node:
        _location_node.maybe_refresh_nop_info()
