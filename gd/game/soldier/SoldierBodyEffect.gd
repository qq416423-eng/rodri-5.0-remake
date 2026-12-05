class_name SoldierBodyEffect extends AnimatedSprite2D

# 性能优化: 士兵特效对象池(静态, 全场复用)——走路尘土/受击/溅射特效
# 在大战中每次触发都instantiate+queue_free, 节点高频创建销毁开销可观;
# 池化后仅池空时实例化, 复用走hide/show, 显示行为与原版完全一致
# (动画结束回调改为回池; 血迹DIE_BLOOD按原设计永久保留, 不入池;
#  战斗结束/场景退出时clear_pool清理)
static var pool: Array = []

# 池化防重入: 同一特效被重复结束时只回池一次
var _pooled: bool = false

var effect_name_enum = null

func animation_play(_effect_name_enum: String):
    _pooled = false
    self.show()
    effect_name_enum = _effect_name_enum

    match _effect_name_enum:
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.HURT:
            _effect_name_enum += str(CommonUtils.random_num(1))
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.BOW_HURT:
            _effect_name_enum += str(CommonUtils.random_num(1))
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.DIE_BLOOD:
            _effect_name_enum += str(CommonUtils.random_num(2))
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.WALK_RAISE_DUST:
            _effect_name_enum += str(CommonUtils.random_num(1))
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.INFANTRY_SPLASH_EFFECT:
            _effect_name_enum += str(CommonUtils.random_num(1))
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.CAVALRY_SPLASH_EFFECT:
            _effect_name_enum += str(CommonUtils.random_num(1))
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.ARROW_SPLASH_EFFECT:
            _effect_name_enum += str(CommonUtils.random_num(1))

    # 池化复位: 回池的动画已停在末尾, 直接play同名动画会"续播"立即结束;
    # stop()把动画位置归零后再play, 复用与全新实例行为完全一致
    # (AnimatedSprite2D的动画只驱动帧序列, 不改节点属性, 无需其他复位)
    self.stop()
    self.play(_effect_name_enum)

func _on_animation_finished():
    match effect_name_enum:
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.DIE_BLOOD:
            return


    release_to_pool()

# 性能优化: 回池(隐藏+停动画), 不做remove_child——动画结束回调中改树有崩溃风险
# (池中节点挂在上一任父节点下: 场景级effect_root/士兵BodyEffectRoot/盾牌特效根,
#  均整场保留; 复用时由CommonUtils.reparent_if_needed换挂)
# 复位说明: position与flip_h必须回池归零——尘土特效会被设世界坐标、
# 方向特效会被单向置flip_h=true, 而BSSoldier/LShieldPlace路径从不设置这两项,
# 不归零则换父复用后特效出现在错误位置/翻转方向;
# scale/rotation/modulate无任何代码路径修改, 无需处理
func release_to_pool():
    if _pooled:
        return
    _pooled = true
    self.hide()
    self.stop()
    self.flip_h = false
    self.position = Vector2.ZERO
    SoldierBodyEffect.pool.append(self)

# 性能优化: 优先从池中取复用节点, 池空或节点已失效时才实例化
static func get_from_pool(prefab):
    while SoldierBodyEffect.pool.size() > 0:
        var instance = SoldierBodyEffect.pool.pop_back()
        if is_instance_valid(instance):
            return instance
    return prefab.instantiate()

# 缺陷修复: 战斗结束/场景退出时清空对象池并释放节点, 防止跨战斗残留
static func clear_pool():
    for _node in SoldierBodyEffect.pool:
        if is_instance_valid(_node):
            _node.queue_free()
    SoldierBodyEffect.pool.clear()
