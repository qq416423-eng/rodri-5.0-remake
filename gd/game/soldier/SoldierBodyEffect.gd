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

    stop()
    play(variant_name(_effect_name_enum))

# 批量绘制和独立特效共用相同的变体选择，随机数调用次数保持一致。
static func variant_name(_effect_name_enum: String) -> String:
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

    return _effect_name_enum

func _on_animation_finished():
    match effect_name_enum:
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.DIE_BLOOD:
            return


    release_to_pool()

# 回调返回后再摘出池内空闲项，若同帧已复用则保留新父节点。
# 复位说明: position与flip_h必须回池归零——尘土特效会被设世界坐标、
# 方向特效会被单向置flip_h=true, 而BSSoldier/LShieldPlace路径从不设置这两项,
# 不归零则换父复用后特效出现在错误位置/翻转方向;

func release_to_pool():
    if _pooled:
        return
    _pooled = true
    self.hide()
    self.stop()
    self.flip_h = false
    self.position = Vector2.ZERO
    SoldierBodyEffect.pool.append(self)
    _detach_if_idle.call_deferred()

func _detach_if_idle() -> void:
    if _pooled and get_parent() != null:
        get_parent().remove_child(self)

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
