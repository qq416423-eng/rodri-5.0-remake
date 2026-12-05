# 正在坠机的修改 - 墙壁障碍物
# 不可破坏的实体墙壁，士兵无法通过
# 类似城堡墙壁或石墙

class_name ObstacleWall extends BattleObstacleBase


func _ready() -> void:
    obstacle_type = OBSTACLE_TYPE.WALL
    obstacle_name = "墙壁"
    obstacle_color = Color(0.45, 0.42, 0.38, 0.9)
    super._ready()


func on_damage(_amount: float) -> void:
    # 墙壁不可破坏，忽略伤害
    pass