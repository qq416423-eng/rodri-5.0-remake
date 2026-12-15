extends Line2D
class_name TargetLine

var _elapsed := 0.0
var _started := false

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
    _elapsed = 0.0
    _started = false
    set_process(true)
    self.points[1] = target_global_point - self.global_position

    self.self_modulate = _line_color

    self.show()

# 原 start 动画为线性插值，物理帧的终点更新仍独立执行。
func _process(delta: float) -> void:
    if _started:
        _elapsed += delta
    _started = true
    if _elapsed >= 1.5:
        stop()
    elif _elapsed < 1.2:
        modulate.a = lerpf(0.392157, 0.588235, _elapsed / 1.2)
    else:
        modulate.a = lerpf(0.588235, 0.0, (_elapsed - 1.2) / 0.3)

func stop():
    set_process(false)
    self.set_physics_process(false)
    self.hide()
