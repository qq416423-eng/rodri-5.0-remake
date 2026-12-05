# 正在坠机的修改 - 自定义战斗场景
# 继承原 BattleScene，添加可配置的障碍物系统
# 支持从预设布局或自定义数据加载障碍物
#
# 使用方法：
# 1. 用预设布局：scene_node.init_with_preset("castle_gate")
# 2. 用自定义数据：scene_node.init_with_obstacles(my_config_array)
# 3. 在原 init 基础上加障碍物：先 init()，再 load_obstacles()

class_name CustomBattleScene extends BattleScene


# ============ 障碍物系统 ============

# 当前加载的障碍物列表
var obstacle_list: Array[BattleObstacleBase] = []

# 障碍物根节点
var obstacle_root_node: Node2D

# 是否启用障碍物系统
@export var obstacle_enabled: bool = true


# ============ 初始化函数 ============

# 使用预设布局初始化战斗
func init_with_preset(
    _player_simple_json_list: Array,
    _enemy_simple_json_list: Array,
    _preset_name: String,
    _ally_simple_json_list: Array = [],
) -> void:
    # 先正常初始化战斗
    init(_player_simple_json_list, _enemy_simple_json_list, _ally_simple_json_list)

    # 加载预设障碍物布局
    if obstacle_enabled:
        load_obstacles_from_preset(_preset_name)


# 使用自定义障碍物数据初始化战斗
func init_with_obstacles(
    _player_simple_json_list: Array,
    _enemy_simple_json_list: Array,
    _obstacle_configs: Array,
    _ally_simple_json_list: Array = [],
) -> void:
    # 先正常初始化战斗
    init(_player_simple_json_list, _enemy_simple_json_list, _ally_simple_json_list)

    # 加载自定义障碍物
    if obstacle_enabled:
        load_obstacles(_obstacle_configs)


# 在原 init 基础上，通过 init_by_team_node 后加载障碍物
func init_by_team_node_with_preset(
    _enemy_team_node_list,
    _ally_team_node_list,
    _preset_name: String,
) -> void:
    init_by_team_node(_enemy_team_node_list, _ally_team_node_list)
    if obstacle_enabled:
        load_obstacles_from_preset(_preset_name)


# ============ 障碍物加载 ============

# 从预设名称加载障碍物
func load_obstacles_from_preset(_preset_name: String) -> void:
    var _configs: Array = ObstacleConfig.get_preset_layout(_preset_name)
    if _configs.is_empty():
        push_warning("[CustomBattleScene] 预设布局 '%s' 不存在或为空" % _preset_name)
        return
    load_obstacles(_configs)


# 从配置数组加载障碍物
func load_obstacles(_configs: Array) -> void:
    _ensure_obstacle_root()

    # 清除现有障碍物
    clear_obstacles()

    # 根据地图中心偏移调整位置
    var _map_offset: Vector2 = _get_map_center_offset()

    for _config in _configs:
        var _obstacle: BattleObstacleBase = ObstacleConfig.create_obstacle(_config)

        # 偏移到地图中心
        if _config.has("position"):
            var _pos: Vector2 = _config.position
            _obstacle.global_position = _map_offset + _pos

        obstacle_root_node.add_child(_obstacle)
        obstacle_list.append(_obstacle)


# 清除所有障碍物
func clear_obstacles() -> void:
    for _obs in obstacle_list:
        if is_instance_valid(_obs):
            _obs.queue_free()
    obstacle_list.clear()


# 确保障碍物根节点存在
func _ensure_obstacle_root() -> void:
    if obstacle_root_node == null:
        obstacle_root_node = Node2D.new()
        obstacle_root_node.name = "ObstacleRoot"
        obstacle_root_node.z_index = 5  # 在士兵上方但在UI下方
        get_parent().add_child.call_deferred(obstacle_root_node)


# 获取地图中心偏移
func _get_map_center_offset() -> Vector2:
    if common_camera_node != null:
        return common_camera_node.get_screen_center_position()
    return Vector2(960, 540)  # 默认 1920x1080 中心


# ============ 障碍物管理 ============

# 运行时添加单个障碍物
func add_obstacle(_config: Dictionary) -> BattleObstacleBase:
    _ensure_obstacle_root()
    var _obstacle: BattleObstacleBase = ObstacleConfig.create_obstacle(_config)
    if _config.has("position"):
        _obstacle.global_position = _config.position
    obstacle_root_node.add_child(_obstacle)
    obstacle_list.append(_obstacle)
    return _obstacle


# 移除指定障碍物
func remove_obstacle(_obstacle: BattleObstacleBase) -> void:
    var _idx: int = obstacle_list.find(_obstacle)
    if _idx >= 0:
        obstacle_list.remove_at(_idx)
    if is_instance_valid(_obstacle):
        _obstacle.queue_free()


# 获取所有障碍物
func get_all_obstacles() -> Array[BattleObstacleBase]:
    return obstacle_list


# 获取指定类型的障碍物
func get_obstacles_by_type(_type: int) -> Array[BattleObstacleBase]:
    var _result: Array[BattleObstacleBase] = []
    for _obs in obstacle_list:
        if _obs.obstacle_type == _type:
            _result.append(_obs)
    return _result


# ============ 可用的预设布局列表 ============

static func get_available_presets() -> PackedStringArray:
    return PackedStringArray([
        "castle_gate",
        "field_battle",
        "ambush",
        "defense_line",
        "village_garrison",
    ])