# 自定义障碍物数据示例
# 该文件展示了如何定义自定义障碍物布局
# 你可以复制此文件并修改为你自己的布局

# ============================================================
# 障碍物类型说明：
#   wall       - 不可破坏的石墙
#   barricade  - 可破坏的木栅（需要设置 hp 属性）
#   spike      - 尖刺陷阱（经过时受到伤害，需要设置 damage_per_second）
#   terrain    - 地形障碍（经过时减速，需要设置 cavalry_slow 和 infantry_slow）
#
# 通用属性：
#   name       - 障碍物名称（调试用）
#   position   - 位置 Vector2(x, y)，相对于地图中心
#   width      - 宽度（像素）
#   height     - 高度（像素）
#   rotation   - 旋转角度（度）
#   color      - 显示颜色（调试/可视化用）
# ============================================================

# 自定义布局示例：峡谷战场
static func my_canyon_layout() -> Array:
    return [
        # 上侧崖壁（不可破坏）
        {
            "type": "wall",
            "name": "北侧崖壁",
            "position": Vector2(0, -300),
            "width": 1000,
            "height": 40,
            "rotation": 0,
            "color": Color(0.4, 0.38, 0.35, 0.9),
        },
        # 下侧崖壁（不可破坏）
        {
            "type": "wall",
            "name": "南侧崖壁",
            "position": Vector2(0, 300),
            "width": 1000,
            "height": 40,
            "rotation": 0,
            "color": Color(0.4, 0.38, 0.35, 0.9),
        },
        # 中间可破坏的木栅
        {
            "type": "barricade",
            "name": "峡谷路障",
            "position": Vector2(0, 0),
            "width": 200,
            "height": 25,
            "rotation": 0,
            "hp": 600,
            "color": Color(0.55, 0.35, 0.15, 0.85),
        },
        # 峡谷中的尖刺
        {
            "type": "spike",
            "name": "峡谷陷阱",
            "position": Vector2(0, 100),
            "width": 180,
            "height": 30,
            "rotation": 0,
            "damage_per_second": 15,
            "color": Color(0.7, 0.1, 0.1, 0.4),
        },
        # 峡谷泥沼
        {
            "type": "terrain",
            "name": "峡谷泥沼",
            "position": Vector2(0, 200),
            "width": 400,
            "height": 60,
            "rotation": 0,
            "cavalry_slow": 0.5,
            "infantry_slow": 0.25,
            "color": Color(0.2, 0.5, 0.2, 0.3),
        },
    ]