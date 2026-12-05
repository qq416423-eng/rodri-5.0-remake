extends Line2D
class_name TargetLine

@onready var animation_player_node = $AnimationPlayer

var target_global_point: Vector2

func _ready():
    stop()

func _physics_process(_delta):
    # 性能优化(索敌线降频, 已撤销): 曾改为每6物理帧更新一次终点(省points写入)。
    # 指示线只在下达指令后短暂存在且数量极少(一次指挥最多几十条, 存活几秒),
    # 降频省下的开销微不足道; 而线尾滞后在骑兵疾驰/镜头快速拖动时肉眼可辨,
    # 且物理帧率被动态下调时滞后被进一步放大(6物理帧/15帧率=0.4秒)。
    # 恢复原版逐帧更新——收益小风险高, 不值
    self.points[1] = target_global_point - self.global_position

func start(_target_global_point: Vector2, _line_color: Color = CommonConstants.COLOR_ENUM.WHITE):
    target_global_point = _target_global_point
    self.set_physics_process(true)
    animation_player_node.seek(0)
    animation_player_node.play("start")
    self.points[1] = target_global_point - self.global_position

    self.self_modulate = _line_color

    self.show()

func stop():
    self.set_physics_process(false)
    self.hide()
