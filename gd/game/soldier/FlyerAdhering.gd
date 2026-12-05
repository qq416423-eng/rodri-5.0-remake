class_name FlyerAdhering extends Sprite2D

# 性能优化: 插箭特效对象池(静态, 全场复用)——每支命中的箭都会instantiate+
# queue_free一个带计时器/动画的节点, 弓兵大战中节点高频创建销毁开销可观;
# 池化后仅池空时实例化, 复用走hide/show, 显示行为与原版完全一致
# (超时淡出动画结束回调_destory改为回池; 战斗结束/场景退出时clear_pool清理)
static var pool: Array = []

# 池化防重入: 同一特效被重复销毁时只回池一次
var _pooled: bool = false

@onready var destory_timer_node = $DestoryTimer
@onready var animation_player_node = $AnimationPlayer

# 池化复位: 淡出动画若只打末帧关键帧, 复用会残留上一次的透明度——
# 回池时按首实例实测的初始modulate还原(场景文件在打包资源里改不到,
# 不硬编码), position/rotation/texture每次init都会覆盖无需处理
static var _modulate_recorded: bool = false
static var _default_modulate: Color = Color.WHITE

func init(_flyer_node: Flyer, _scale: Vector2 = Vector2(1, 1)):
    if not _modulate_recorded:
        _modulate_recorded = true
        _default_modulate = self.modulate
    _pooled = false
    self.show()
    self.texture = _flyer_node.texture
    self.global_position = _flyer_node.global_position
    self.rotation = _flyer_node.rotation
    if _scale.x < 0:
        self.rotation = - self.rotation - PI

    # 池化复位: 上一次生命的淡出动画停在末尾, stop()归零位置,
    # 之后超时触发play("destory")从头播放, 复用与全新实例行为一致
    animation_player_node.stop()
    destory_timer_node.start()

func _destory():
    release_to_pool()

func _on_destory_timer_timeout():
    animation_player_node.play("destory")

# 性能优化: 回池前彻底复位状态(隐藏/停计时器/停动画/还原透明度),
# 不做remove_child——_destory可能在动画回调中触发, 回调里改树有崩溃风险。
# 计时器必须停: 否则上一任的残留计时会在复用途中触发提前淡出
# (池中节点挂在上一任父节点下: 士兵FlyerRoot/大盾FlyerRoot/树木FlyerRoot,
#  均整场保留; 盾碎时随宿主释放, get_from_pool的有效性检查会跳过;
#  复用时由CommonUtils.reparent_if_needed换挂)
func release_to_pool():
    if _pooled:
        return
    _pooled = true
    self.hide()
    destory_timer_node.stop()
    animation_player_node.stop()
    self.modulate = _default_modulate
    FlyerAdhering.pool.append(self)

# 性能优化: 优先从池中取复用节点, 池空或节点已失效时才实例化
static func get_from_pool(prefab):
    while FlyerAdhering.pool.size() > 0:
        var instance = FlyerAdhering.pool.pop_back()
        if is_instance_valid(instance):
            return instance
    return prefab.instantiate()

# 缺陷修复: 战斗结束/场景退出时清空对象池并释放节点, 防止跨战斗残留
static func clear_pool():
    for _node in FlyerAdhering.pool:
        if is_instance_valid(_node):
            _node.queue_free()
    FlyerAdhering.pool.clear()
