# 正在坠机的修改 - 战斗场景障碍物基类
# 所有障碍物类型都继承自此基类
# 使用 StaticBody2D + CollisionPolygon2D 实现物理碰撞
# 士兵的 CharacterBody2D 会自然与其碰撞

class_name BattleObstacleBase extends Node2D


# 障碍物类型枚举
enum OBSTACLE_TYPE {
    WALL,        # 墙壁 - 不可破坏
    BARRICADE,   # 木栅 - 可破坏，有HP
    SPIKE,       # 尖刺陷阱 - 经过时造成伤害
    TERRAIN,     # 地形障碍 - 经过时减速
}


# ============ 可配置属性 ============

# 障碍物显示名称
@export var obstacle_name: String = "障碍物"

# 障碍物类型
@export var obstacle_type: OBSTACLE_TYPE = OBSTACLE_TYPE.WALL

# 障碍物宽度（像素）
@export var obstacle_width: float = 100.0

# 障碍物高度（像素）
@export var obstacle_height: float = 20.0

# 旋转角度（度）
@export var rotation_degrees_val: float = 0.0

# 是否为矩形（false则为多边形）
@export var is_rectangle: bool = true

# 自定义多边形顶点（当 is_rectangle=false 时使用）
@export var custom_polygon: PackedVector2Array = []

# 是否显示碰撞区域（调试用）
@export var show_collision_debug: bool = false

# 颜色（用于显示）
@export var obstacle_color: Color = Color(0.5, 0.35, 0.2, 1.0)


# ============ 内部节点引用 ============

var static_body_node: StaticBody2D
var collision_polygon_node: CollisionPolygon2D
var sprite_node: ColorRect


# ============ 生命周期 ============

func _ready() -> void:
    _create_static_body()
    _create_collision_polygon()
    _create_visual()
    _apply_config()


# 创建静态碰撞体
func _create_static_body() -> void:
    static_body_node = StaticBody2D.new()
    static_body_node.name = "StaticBody"
    static_body_node.collision_layer = 1  # 与地图墙壁同层
    static_body_node.collision_mask = 0
    add_child(static_body_node)


# 创建碰撞多边形
func _create_collision_polygon() -> void:
    collision_polygon_node = CollisionPolygon2D.new()
    collision_polygon_node.name = "CollisionPolygon"
    static_body_node.add_child(collision_polygon_node)


# 创建可视化外观
func _create_visual() -> void:
    sprite_node = ColorRect.new()
    sprite_node.name = "Visual"
    sprite_node.color = obstacle_color
    sprite_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(sprite_node)


# 应用配置
func _apply_config() -> void:
    rotation_degrees = rotation_degrees_val

    if is_rectangle:
        _build_rectangle()
    else:
        _build_polygon()

    if not show_collision_debug:
        sprite_node.visible = false


# 构建矩形碰撞体
func _build_rectangle() -> void:
    var _half_w: float = obstacle_width / 2.0
    var _half_h: float = obstacle_height / 2.0

    collision_polygon_node.polygon = PackedVector2Array([
        Vector2(-_half_w, -_half_h),
        Vector2(_half_w, -_half_h),
        Vector2(_half_w, _half_h),
        Vector2(-_half_w, _half_h),
    ])

    sprite_node.size = Vector2(obstacle_width, obstacle_height)
    sprite_node.position = Vector2(-_half_w, -_half_h)


# 构建自定义多边形碰撞体
func _build_polygon() -> void:
    if custom_polygon.is_empty():
        _build_rectangle()
        return
    collision_polygon_node.polygon = custom_polygon

    # 计算包围盒
    var _min_x: float = INF
    var _min_y: float = INF
    var _max_x: float = -INF
    var _max_y: float = -INF
    for _v in custom_polygon:
        _min_x = min(_min_x, _v.x)
        _min_y = min(_min_y, _v.y)
        _max_x = max(_max_x, _v.x)
        _max_y = max(_max_y, _v.y)
    sprite_node.size = Vector2(_max_x - _min_x, _max_y - _min_y)
    sprite_node.position = Vector2(_min_x, _min_y)


# ============ 公共接口 ============

# 士兵进入障碍物区域时调用（子类覆盖）
func on_soldier_enter(_soldier: BSSoldier) -> void:
    pass


# 士兵离开障碍物区域时调用（子类覆盖）
func on_soldier_exit(_soldier: BSSoldier) -> void:
    pass


# 障碍物受到攻击时调用（子类覆盖）
func on_damage(_amount: float) -> void:
    pass


# 从配置数据初始化障碍物
func init_from_config(_config: Dictionary) -> void:
    obstacle_name = _config.get("name", "障碍物")
    obstacle_type = _config.get("type", OBSTACLE_TYPE.WALL)
    obstacle_width = _config.get("width", 100.0)
    obstacle_height = _config.get("height", 20.0)
    rotation_degrees_val = _config.get("rotation", 0.0)
    obstacle_color = _config.get("color", Color(0.5, 0.35, 0.2, 1.0))
    is_rectangle = _config.get("is_rectangle", true)
    if _config.has("polygon"):
        custom_polygon = _config["polygon"]
        is_rectangle = false
    show_collision_debug = _config.get("show_debug", false)