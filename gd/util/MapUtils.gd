class_name MapUtils


static func get_map_info(_terrain_type: int, _nop: int) -> Dictionary:
    var _default_map_size = Vector2(6000, 3600)
    var _map_size = _default_map_size
    var _left_top = Vector2(0, 0)
    if _nop < 150:
        _map_size = Vector2(4400, 2640)










        if _map_size != _default_map_size:
            _left_top = Vector2(
                CommonUtils.random_num(_default_map_size.x - _map_size.x), 
                CommonUtils.random_num(_default_map_size.y - _map_size.y)
            )

    return {
        "map_node": load(MapConstants.MAP_NODE_CONFIG.get(_terrain_type).pick_random()),
        "offset": {
            "left": _left_top.x, 
            "right": _left_top.x + _map_size.x, 
            "top": _left_top.y, 
            "bottom": _left_top.y + _map_size.y, 
        }, 
        "map_size": _map_size, 
        "left_top_point": _left_top, 
        "corner_positions": [
            _left_top, 
            _left_top + Vector2(_map_size.x, 0), 
            _left_top + _map_size, 
            _left_top + Vector2(0, _map_size.y)
        ]
    }


static func random_map_node() -> Resource:
    return load(MapConstants.MAP_NODE_CONFIG.values().pick_random().pick_random())
