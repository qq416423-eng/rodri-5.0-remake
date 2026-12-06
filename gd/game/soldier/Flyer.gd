extends Sprite2D
class_name Flyer

# 性能优化: 箭矢对象池(静态, 全场复用, 避免高频instantiate/queue_free)
# 缺陷修复: 提供 clear_pool 供战斗结束时彻底释放, 防止脱离场景的节点跨战斗累积(内存泄漏)
static var pool: Array = []

@onready var hit_box_node = $HitBox
@onready var destory_timer_node = $DestoryTimer
@onready var animation_player_node = $AnimationPlayer


@export var high_factor_scope = [0.5, 0.2]

@export var high_factor_distance_scope = [800, 200]
@export var precision_distance_scope = [800, 0]

# 性能优化(帧跳过, 已撤销): 曾改为每2物理帧计算一次弹道并按倍量补偿位移。
# 撤销原因: 命中依赖 HitBox(Area2D) 每物理帧一次的离散采样, 步长×2后
# 受击盒窄于步长的箭会从敌人身体正中间穿过且不结算伤害——
# 这就是"弓箭手优化后变垃圾"的元凶之一, 属于削实际效果而非削视觉。
# 恢复原版逐帧计算; 箭矢现仅保留对象池(纯内存)与远处隐藏(纯视觉)两项优化

# 性能优化: 距相机超过动态可见半径(视口+最小缩放计算, 见 _update_visibility_by_distance)的箭矢隐藏(每15帧检查一次)
var _visibility_check_counter: int = 0
var _out_of_range: bool = false

# 池化防重入: 同一支箭在同一物理帧命中两个目标(密集人群)时,
# 两个命中回调都会调用 destory(); 不加标志会把同一节点重复入池,
# 之后被两名弓箭手同时"持有"——箭矢凭空改道/消失
var _pooled: bool = false

# 池化安全: 记录tscn初始状态, 复用时恢复(_ready仅首次进树执行, 池中节点不会重新触发)
var _origin_z_index: int = 0
var _origin_y_sort_enabled: bool = false
var _origin_monitorable: bool = true
var _origin_collision_layer: int = 0

var init_point = Vector2.ZERO

var target_point = Vector2.ZERO

var speed = 0
var atk = 0


var precision_vector_scope: Array[Vector2] = []



var peak_point = Vector2.ZERO

var time_speed: = 0.0


var current_time: = 0.0

var damage_open_time: = 1.0

var end_time: = 1.0
var is_stop = false
var is_open_damage = false


var origin_soldier_node = null

var shoot_direction

var weapon_special_attr_dic

var throw_rotate = false
var target_bgroup: String = BSSoldierConstants.BS_BGROUP_ENUM.ALLY.code
var in_water: = false

func _ready():
    _origin_z_index = z_index
    _origin_y_sort_enabled = y_sort_enabled
    _origin_monitorable = hit_box_node.monitorable
    _origin_collision_layer = hit_box_node.collision_layer
    self.hide()
    set_physics_process(false)

func _physics_process(_delta):
    # 帧跳过已撤销: 每物理帧计算弹道并更新位置, 命中采样精度与原版完全一致
    _fly()
    _custom_process()

    # 远处箭矢隐藏判定每15物理帧一次(纯视觉裁剪, 不碰弹道与命中)
    _visibility_check_counter += 1
    if _visibility_check_counter >= 15:
        _visibility_check_counter = 0
        _update_visibility_by_distance()

func init(
    _init_point, _target_point, _target_bgroup,

    _attack_move_vector,

    _origin_soldier_node: BSSoldier,

    is_mobile_shooting_action = false
):
    target_bgroup = _target_bgroup
    origin_soldier_node = _origin_soldier_node
    var _bs_soldier_prop = _origin_soldier_node.bs_soldier_prop

    var _atk = _bs_soldier_prop.atk




    var _shot_accuracy = _bs_soldier_prop.shot_accuracy

    if is_mobile_shooting_action:
        _shot_accuracy = int(_shot_accuracy * BattleSceneConfig.MOBILE_SHOOT_SHOT_ACCURACY_RATIO)



    # MOD: 直线射击时起点沿射击方向前移5像素，避免从人物眼睛位置射出
    if _bs_soldier_prop.main_weapon_json != null:
        if _bs_soldier_prop.main_weapon_json.get("straight_shot", false):
            var _shot_dir = (_target_point - _init_point).normalized()
            _init_point = _init_point + _shot_dir * 15

    var _track_vector: Vector2 = (_target_point - _init_point)
    var _track_length = _track_vector.length()



    target_point = _target_point + _attack_move_vector / (800.0 / int(_track_length))

    precision_vector_scope = FlyerUtils.get_precision_vector_scope(_shot_accuracy)

    # MOD: 直线射击武器大幅缩小散布范围（±15px → ±2px），大幅提升命中率
    if _bs_soldier_prop.main_weapon_json != null:
        if _bs_soldier_prop.main_weapon_json.get("straight_shot", false):
            for _i in range(precision_vector_scope.size()):
                precision_vector_scope[_i] = precision_vector_scope[_i] * 0.13

    target_point = _random_position(target_point, int(_track_length))

    init_point = _init_point

    speed = 65
    if _bs_soldier_prop.flyer_speed > 0:
        speed = _bs_soldier_prop.flyer_speed

    atk = _atk
    self.global_position = _init_point
    # 修复5: 淡出动画(destory)播完后 modulate 的 alpha 停在 0; 复用时不停动画、不还原透明度的话,
    # 复用出来的箭是全透明的(伤害照常结算, 画面上看不见)
    animation_player_node.stop()
    self.modulate = Color.WHITE
    self.show()

    # 池化复用状态重置(修复: 对方实现遗漏is_stop重置会导致箭矢永不停止;
    # 碰撞/渲染状态残留会导致隐形箭或提前开碰撞)
    is_stop = false
    is_open_damage = false
    current_time = 0.0
    in_water = false
    _visibility_check_counter = 0
    _out_of_range = false
    _pooled = false
    z_index = _origin_z_index
    y_sort_enabled = _origin_y_sort_enabled
    hit_box_node.set_deferred("monitorable", _origin_monitorable)
    hit_box_node.collision_layer = _origin_collision_layer
    if not destory_timer_node.is_stopped():
        destory_timer_node.stop()








    var _shot_radian_ratio = 1.0
    if _bs_soldier_prop.main_weapon_json.has("shot_radian"):
        _shot_radian_ratio = _bs_soldier_prop.main_weapon_json.shot_radian / 100.0

    # MOD: 支持直线弹道（如床弩直射），控制点落在线段中点上时贝塞尔曲线退化为直线
    var _is_straight_shot: bool = false
    if _bs_soldier_prop.main_weapon_json != null:
        _is_straight_shot = _bs_soldier_prop.main_weapon_json.get("straight_shot", false)

    if _is_straight_shot:
        peak_point = _init_point + (_track_vector / 2)
        time_speed = (speed * 1.0) / (_track_length * 5)
        end_time = 1.0
    else:
        high_factor_scope = [high_factor_scope[0] * _shot_radian_ratio, high_factor_scope[1] * _shot_radian_ratio]


        var _mid_up_vector = Vector2(0, _track_length * CommonUtils.get_section_value(high_factor_scope, high_factor_distance_scope, _track_length))
        peak_point = _init_point + (_track_vector / 2) - _mid_up_vector
        time_speed = (speed * 1.0) / (_track_length * 5)
        end_time = 1 + 8.0 / _mid_up_vector.y

    damage_open_time = (_track_length - 30) * 1.0 / _track_length
    weapon_special_attr_dic = _bs_soldier_prop.weapon_special_attr_dic


    if StringUtils.is_not_empty(_bs_soldier_prop.flyer_texture_path):
        CommonUtils.update_texture2(self, _bs_soldier_prop.flyer_texture_path)


    throw_rotate = _bs_soldier_prop.throw_rotate


func launch():
    set_physics_process(true)

func set_atk(_atk: int) -> void :
    atk = _atk

func stop():
    if is_stop:
        return

    is_stop = true
    set_physics_process(false)

    hit_box_node.set_deferred("monitorable", false)

    # 延迟到帧末执行; 改用带判断的方法调用: 同一物理帧内这支箭可能已被回池并重新 init(),
    # 那样这里的延迟写入会覆盖 init() 刚还原的层级, 让新一程的箭画在士兵身后
    _apply_stop_sort.call_deferred()

    destory_timer_node.start()
    _custom_stop()

# 性能优化: 销毁改为回收入池, 而不是queue_free
func destory():
    release_to_pool()

# 性能优化: 回池前彻底复位状态
# 修复1: 不清空texture(对方实现置null会导致未配置贴图的箭复用后隐形)
# 修复2: FlyerWithTrail等子类(带拖尾特效)不入池, 直接释放, 防止特效箭混入池中被当普通箭复用
# 修复3: 不在物理回调中remove_child(箭命中发生在area信号回调中), 复用时由add_flyer处理重挂载
# 修复4(崩溃根因): 不清空 atk / origin_soldier_node / weapon_special_attr_dic——
#   原版 destory() 用 queue_free 是帧末才真正释放, 同一物理帧内后续的命中回调
#   (密集人群中一支箭同帧穿过两名士兵)、大盾伤害(LShieldPlace在destory后读atk)、
#   城墙拦截(GlobalNode读origin_soldier_node)都能读到有效数据;
#   池化版若立即置null, 第二个命中回调会把null攻击者传进BSSoldier.hurt() →
#   空指针异常弹窗闪退(大量玩家反馈"一打架就闪退"的根源)。
#   引用保留到下次init()覆盖为止, 池中节点物理已停用无人读取, 无泄漏风险
# 修复5: 淡出动画(destory)播完后 modulate 的 alpha 停在 0, 回池和复用都要停动画并还原透明度
func release_to_pool():
    if _pooled:
        return
    if self is FlyerWithTrail or self.is_queued_for_deletion():
        self.queue_free()
        return
    _pooled = true
    # 修复5: 同 init(), 回池时停掉淡出动画并还原透明度
    animation_player_node.stop()
    self.modulate = Color.WHITE
    self.hide()
    self.set_physics_process(false)
    self.is_stop = true
    self.is_open_damage = false
    self.current_time = 0.0
    # 不重置 position/rotation——同帧第二次命中的插箭特效(FlyerAdhering)
    # 在 destory 之后读取箭矢位置/角度, 重置会让特效出现在地图原点
    # (原版queue_free从不重置; 复用时init()会覆盖位置, _fly()会覆盖角度)
    self.scale = Vector2.ONE
    self.hit_box_node.set_deferred("monitorable", false)
    if not destory_timer_node.is_stopped():
        destory_timer_node.stop()
    Flyer.pool.append(self)


func _apply_stop_sort() -> void:
    # 只在本箭仍是「已停下、且没有回池」时生效; 已被复用的箭(is_stop 已被 init 重置)不要动它的层级
    if not is_stop or _pooled:
        return
    y_sort_enabled = true
    z_index = 0


# 性能优化: 优先从池中取复用节点, 池空或节点已失效时才实例化
static func get_from_pool(prefab):
    while Flyer.pool.size() > 0:
        var instance = Flyer.pool.pop_back()
        if is_instance_valid(instance):
            return instance
    return prefab.instantiate()


# 缺陷修复: 战斗结束时清空对象池并释放节点, 防止脱离场景的箭矢跨战斗累积占用内存
# (只queue_free不remove_child——queue_free延迟到帧末执行且自动脱离父节点,
#  在_exit_tree等退出传播过程中调用也安全; remove_child在退出传播中修改树结构有崩溃风险)
static func clear_pool():
    for _node in Flyer.pool:
        if is_instance_valid(_node):
            _node.queue_free()
    Flyer.pool.clear()


# 性能优化: 距相机超过"任何缩放下都必然在屏外"半径的箭矢隐藏(每15物理帧检查一次, 状态变化时才写入visible)
# 崩溃修复: battle_scene 判空+有效性校验——战斗结束拆卸场景时箭矢物理仍在跑,
# 直接访问 GlobalNode.battle_scene.common_camera_node 会在空/已释放实例上报错弹窗
# 缺陷修复(画面内箭矢消失): 旧版固定2200px在低倍缩放下小于屏幕可视半径——
# 1080p最小缩放(0.45)时屏幕角落距相机中心约2450px, 2K约3260px, 21:9带鱼屏更大,
# 箭矢明明在画面里却被隐藏; 改为与士兵LOD裁剪同口径: 按 视口尺寸+相机最小缩放
# 动态计算必然屏外半径, 静态缓存全场箭矢共享, 视口/缩放下限变化时才重算
static var _cull_radius_cache: float = 0.0
static var _cull_zoom_min_cache: float = -1.0
static var _cull_viewport_cache: Vector2 = Vector2(-1, -1)

func _update_visibility_by_distance():
    var camera = GlobalNode.battle_scene.common_camera_node if (GlobalNode.battle_scene != null and is_instance_valid(GlobalNode.battle_scene)) else null
    if camera == null:
        self.visible = true
        return
    var viewport_size = get_viewport_rect().size
    if _cull_viewport_cache != viewport_size or _cull_zoom_min_cache != camera.min_zoom or _cull_radius_cache <= 0.0:
        _cull_viewport_cache = viewport_size
        _cull_zoom_min_cache = camera.min_zoom
        var _half_w = (viewport_size.x / 2) / camera.min_zoom
        var _half_h = (viewport_size.y / 2) / camera.min_zoom
        # +64px余量与士兵裁剪的迟滞带一致, 抵消浮点误差并避免屏幕角落临界闪烁
        _cull_radius_cache = sqrt(_half_w * _half_w + _half_h * _half_h) + 64.0
    var dist_sq = global_position.distance_squared_to(camera.global_position)
    var max_dist = _cull_radius_cache
    var should_hide = dist_sq > max_dist * max_dist
    if should_hide and not _out_of_range:
        self.visible = false
        _out_of_range = true
    elif not should_hide and _out_of_range:
        self.visible = true
        _out_of_range = false

func set_in_water(_in_water: bool) -> void :
    in_water = _in_water

func _custom_process() -> void :
    pass

func _custom_stop() -> void :
    pass


func _fly():
    var q0 = init_point.lerp(peak_point, current_time)
    var q1 = peak_point.lerp(target_point, current_time)

    var r = q0.lerp(q1, current_time)


    self.global_position = r

    if throw_rotate:
        self.rotation += 0.6 * GlobalTimeControl.current_time_scale
    else:
        self.rotation = q0.direction_to(q1).angle()

    current_time += time_speed * GlobalTimeControl.current_time_scale

    if current_time > end_time:
        stop()

        if in_water:
            # 崩溃修复: battle_scene 判空——战斗结束拆卸期间箭矢落水,
            # 对空/已释放实例 call_deferred 会报错弹窗
            var _battle_scene = GlobalNode.battle_scene
            if _battle_scene != null and is_instance_valid(_battle_scene):
                _battle_scene.call_deferred(
                    "_add_effect",
                    BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.ARROW_SPLASH_EFFECT,
                    hit_box_node.global_position
                )

            _on_destory_timer_timeout()
    elif current_time > damage_open_time:
        _damage_open()

func _damage_open():
    if is_open_damage:
        return

    is_open_damage = true


    match target_bgroup:
        BSSoldierConstants.BS_BGROUP_ENUM.ALLY.code:
            hit_box_node.collision_layer = 2
        BSSoldierConstants.BS_BGROUP_ENUM.ENEMY.code:
            hit_box_node.collision_layer = 4


func _random_position(_target_point, _distance):
    var _precision_vector = CommonUtils.get_section_value(precision_vector_scope, precision_distance_scope, _distance)

    return CommonUtils.random_position(_target_point - _precision_vector, _target_point + _precision_vector)

func _on_destory_timer_timeout():
    animation_player_node.play("destory")
