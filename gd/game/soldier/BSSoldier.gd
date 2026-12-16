class_name BSSoldier extends CharacterBody2D

@onready var status_machine_node = $StatusMachine
@onready var action_animation_node = $Animation / ActionAnimation
@onready var collision_shape_2d_node = $CollisionShape2D
@onready var shape_node = $Shape
@onready var shape_bottom_node = $ShapeBottom
@onready var body_node = $Shape / Body
@onready var hair_node = $Shape / Hair
@onready var armour_node = $Shape / Armour
@onready var helmet_node = $Shape / Helmet
@onready var vice_weapon_node = $Shape / ViceWeapon
@onready var main_weapon_node = $Shape / MainWeapon
@onready var horse_node = $ShapeBottom / Horse
@onready var harmour_node = $ShapeBottom / Harmour
@onready var blood_node = $Shape / Blood
@onready var shadow_node = $ShapeBottom / Shadow
@onready var flyer_node = preload("res://tscn/game/soldier/Flyer.tscn")

@onready var hurt_box_node = $HurtBox
@onready var damage_label_node = preload("res://tscn/game/soldier/DamageLabel.tscn")
@onready var damage_root_node = $DamageRoot
@onready var flyer_adhering_node = preload("res://tscn/game/soldier/FlyerAdhering.tscn")
@onready var flyer_root_node = $Shape / FlyerRoot
@onready var append_animation_node = $Animation / AppendAnimation
@onready var wait_effect_node = $Animation / WaitEffect
@onready var wait_effect_animation_node = $Animation / WaitEffect / WaitEffectAnimation
@onready var body_effect_root_node = $BodyEffectRoot
@onready var soldier_body_effect_node = preload("res://tscn/game/soldier/SoldierBodyEffect.tscn")
@onready var horse_animation_node = $Animation / HorseAnimation
@onready var horse_disappear_animation_node = $Animation / HorseDisappearAnimation
# 英雄/队长头像标记的容器：原为场景常驻节点，改为英雄/队长初始化时创建
var hero_tag_node: Node2D = null
var _cavalry_position_update: Vector2 = Vector2.ZERO
# 士兵进入场景树时的渲染帧号：用于把按需创建的水花特效动画进度补到与原版一致
var _spawn_process_frame: int = 0
@onready var bs_soldier_avatar_tag_node = preload("res://tscn/game/soldier/BSSoldierAvatarTag.tscn")
@onready var choose_effect_node = $ShapeBottom / ChooseEffect
const TARGET_LINE_SCENE: PackedScene = preload("res://tscn/game/soldier/TargetLine.tscn")
const LIGHT_NO_EFFECT_MATERIAL: Material = preload("res://tres/LightNoEffect.tres")
# 致命一击特效箭: 原为战斗中 load() 同步读盘, 改为脚本级 preload
const FLYER_WITH_TRAIL_SCENE: PackedScene = preload("res://tscn/game/soldier/FlyerWithTrail.tscn")
# 指令指示线：原为场景里的常驻节点，改为首次下达带指示线的指令时创建
var target_line_node: TargetLine = null
@onready var b_shield_node = $Shape / BShield
@onready var l_shield_place_node = preload("res://tscn/game/soldier/LShieldPlace.tscn")
@onready var change_weapon_tag_root_node = $ChangeWeaponTagRoot
@onready var change_weapon_tag_node = preload("res://tscn/game/soldier/ChangeWeaponTag.tscn")
# 骑枪折断特效的位置：原为 Shape 下的 LanceBreakEffectRoot 节点（纯容器），改为直接挂到 Shape 上
const LANCE_BREAK_EFFECT_POSITION := Vector2(32, -16)
@onready var focus_effect_root_node = $ShapeBottom / FocusEffectRoot
# 逃跑计时：原为场景里的 FleeTimer 节点（10 秒单次），改为帧内倒计时
const FLEE_WAIT_TIME: float = 10.0
var _flee_time_left: float = -1.0
@onready var horse_collision_area_node = $ShapeBottom / HorseCollisionArea
@onready var horse_collision_area_node_collision_node = $ShapeBottom / HorseCollisionArea / CollisionShape2D
@onready var buff_icon_root_node = $BuffIconRoot
@onready var bmain_weapon_node = $BackShape / MainWeapon
@onready var back_shape_node = $BackShape
# 水面遮罩：原为场景常驻节点（步兵、骑兵各一套），改为初始化时按兵种只建需要的那一张
const INFANTRY_WATER_MASK_TEXTURE: Texture2D = preload("res://resource/bs/soldierPart/infantry_water_mask.png")
const CAVALRY_WATER_MASK_TEXTURE: Texture2D = preload("res://resource/bs/soldierPart/cavalry_water_mask.png")
const B_CAVALRY_WATER_MASK_TEXTURE: Texture2D = preload("res://resource/bs/soldierPart/cavalry_water_mask_b.png")
var infantry_water_mask_node: Sprite2D = null
var cavalry_water_mask_node: Sprite2D = null
var b_cavalry_water_mask_node: Sprite2D = null


# 涉水水花特效：原为 HorseRaiseDustRoot 下的常驻节点，改为首次涉水时按需创建
var infantry_water_effect_node: SoldierBodyEffect = null
var cavalry_water_effect_node: SoldierBodyEffect = null
@onready var bs_terrain_buff_handler_node: Node = $BSTerrainBuffHandler
@onready var main_sfx_node: AudioStreamPlayer2D = $SoundRoot / MainSFX
@onready var secondary_sfx_node: AudioStreamPlayer2D = $SoundRoot / SecondarySFX

# 火器弹道遮挡检测：原为场景常驻节点，改为开火时按需创建、用完释放（见 _ensure_firearm_trajectory_detect_tool）
const FIREARM_TRAJECTORY_DETECT_TOOL_SCENE = preload("res://tscn/game/common/DetectObstacleTool.tscn")
var firearm_trajectory_detect_tool_node: DetectObstacleTool = null
@onready var soldier_buff_manager_node: SoldierBuffManager = $SoldierBuffManager
@onready var chat_root_node: Node2D = $ChatRoot

const DIE_LEFT_WATER_MASK_PIC = preload("res://resource/bs/soldierPart/die_left_water_mask.png")
const BATTLE_CHAT_BUBBLE = preload("res://tscn/game/bs/BattleChatBubble.tscn")
# RND-B: 搬运 6.0x 渲染外围 —— 人群分离物理与动画帧优化器 preload
const SOLDIER_CROWD_PHYSICS = preload("res://gd/game/soldier/SoldierCrowdPhysics.gd")
const SOLDIER_ANIMATION_OPTIMIZER = preload("res://gd/game/soldier/SoldierAnimationOptimizer.gd")


@export var enemy_group_list: Array[String] = []
@export var select_collision_mask: = 1
@export var bs_bgroup: String = BSSoldierConstants.BS_BGROUP_ENUM.ALLY.code
@export var bs_group: String = BSSoldierConstants.BS_GROUP_ENUM.PLAYER_GROUP


var simple_json: Dictionary = {}


var search_physics_shape_query_parameters2d_node = PhysicsShapeQueryParameters2D.new()
var search_circle_shape = CircleShape2D.new()
var direct_space_state = null


var bs_soldier_prop: BSSoldierProp = null

var bs_soldier_avatar_tag_instance = null


var move_target: = Vector2.ZERO

var move_mode: = BSSoldierConstants.MOVE_MODE_ENUM.DIRECT_MOVE
var action_status: = BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE
var target_origin_vector: = Vector2.ZERO

var is_mobile_shooting_action: = false


var counter: int = 0

# 射线避障（原 RayDetect 节点 + 5 条 RayCast2D，改为内联查询，省 6 个节点）
# 注意：counter 与射线计数器的随机初始化都放在 _init() 里（见下），不要写成成员初始化器
const RAY_DETECT_COUNT: int = 4
const RAY_DETECT_DEFAULT_MAX_LENGTH: int = 22
const RAY_DETECT_MASK: int = 1
var _ray_vector_list: Array[Vector2] = []
var _ray_danger_list: Array[int] = []
var _ray_direction: Vector2 = Vector2.ZERO
var _ray_launch: bool = false
var _ray_counter: int = 0
var _ray_rotation: float = 0.0
var _ray_query: PhysicsRayQueryParameters2D = null
var _ray_pending_danger_list: Array[int] = []
var attack_target = null
var living_status: = BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE
var hp: = 800

var prep_change_weapon_user_type = null

var prepare_action = null

var move_direction = null

var body_direction = null




var force_direction = null
var origin_collision_mask = self.collision_mask

var knock_back_vector = Vector2.ZERO

var injured_level = BSSoldierConstants.INJURED_LEVEL_ENUM.COMMON

var stun_counter = 0

var stun_effect_node = null

# MOD: 眩晕后的速度减慢效果
var post_stun_slow_counter = 0
var post_stun_slow_ratio = 0.0

# MOD: 恐惧系统 — 恐惧值
var mod_fear_value: float = 0.0
# MOD: 恐惧系统 — 标记是否由恐惧触发的逃跑
var mod_fear_triggered_flee: bool = false

# MOD: 散华太刀 — 居合斩突进状态 (人随刀走, 类似幕府将军的居合)
var mod_iai_dashing: bool = false       # 是否正在居合突进中
var mod_iai_dir: Vector2 = Vector2.ZERO  # 突进方向
var mod_iai_mult: float = 1.0            # 攻击倍率快照
var mod_iai_is_lance: bool = false
var mod_iai_ignore_block: bool = false
var mod_iai_hit_list: Array = []         # 本次居合已命中目标 (防重复伤害)
var mod_iai_layers: Array = []           # 刀光分层节点 [辉光, 中层, 芯线]
var mod_iai_origin: Vector2 = Vector2.ZERO  # 出刀原点 (拖尾起点)
var mod_iai_bow: float = 0.0             # 刀光弧度 (真实居合的微弧轨迹)
var mod_iai_tween: Tween = null          # 突进位移tween (死亡时终止)
var mod_iai_cd_counter: int = 0          # 大居合冷却计数器 (帧, 60帧/秒; 0 = 大居合就绪)
var mod_iai_is_big: bool = true          # 本次居合是否为大居合 (影响突进距离与特效规模)
var mod_iai_fx_scale: float = 1.0        # 本次居合特效缩放 (大居合1.0, 小居合0.55)

# MOD: 撕咬 — 不笑的獠牙锁定撕咬 (skill_special_bite)
# 近战命中几率触发: 整个人贴到目标身侧, 每0.5秒咬一口近战伤害并全额吸血,
# 直至目标死亡; 自己死亡/重伤失去战斗能力/被眩晕会松口
var mod_bite_active: bool = false
var mod_bite_target = null                    # 撕咬目标
var mod_bite_counter: int = 0                 # 咬间隔帧计数
var mod_bite_offset: Vector2 = Vector2.ZERO   # 贴身相对位 (触发瞬间确定咬住目标的哪一侧)
const MOD_BITE_INTERVAL_FRAMES: int = 30      # 每口间隔 30帧 = 0.5秒
const MOD_BITE_STICK_DIST: float = 16.0       # 贴身距离 (贴在目标身侧)

# MOD: 林间飞燕 — 江的树林地利被动 (人物加强, 不碰武器数值)
# 战场树林块区(TerrainAreaForest)对江是主场:
#   1. 免疫树林减速 — 敌方步兵林中85%速/骑兵60%速, 她保持100%全速
#      (居合突进本身是位移tween不受速度乘数影响, 配合本被动她在林战中机动完全碾压)
#   2. 林间疾风 — 处于树林块区内时攻击动画速度+10% (出刀更快, 与熟练度同机制)
var _mod_forest_swallow_block_count: int = 0   # 当前身处的树林块区数 (处理块区重叠)
var _mod_forest_swallow_in_forest: bool = false  # 林间疾风是否生效中
var _mod_forest_swallow_attack_speed_origin: float = 1.0  # 加成前的攻击动画速度 (退出时恢复)
const MOD_FOREST_SWALLOW_ATTACK_SPEED_BONUS: float = 0.10  # 林间疾风攻速加成

# MOD: 燕返闪避 — 江的被击闪避被动 (人物加强, 不碰武器数值)
# 攻击命中判定通过后 50% 概率向"攻击不到自己"的地方瞬移闪避本次攻击:
#   位移原理与小居合斩相同(create_tween 位移 + 地图边界逐段收缩), 距离与小居合一致(动态取武器值)
#   优先落点: 出敌人攻击范围 / 正在出刀者的身后 / 未在攻击者够不到的位置; 全都不满足则随机侧闪
var _mod_swallow_dodge_cd_counter: int = 0  # 闪避防抖冷却 (帧; 成功闪避后0.4秒内不再闪, 防围殴下连续抽搐)
var _mod_swallow_dodge_tween: Tween = null  # 闪避位移tween引用 (居合入口据此避让位移冲突)
const MOD_SWALLOW_DODGE_PROB: float = 0.65         # 闪避概率 (每次被攻击判定; 本次提升: 50%→60%→65%)
const MOD_SWALLOW_DODGE_DIST: float = 40.5         # 闪避位移距离兜底值 (与小居合同款: 90×0.45; 实际动态取武器 iai_cut_dash×小居合比例)
const MOD_SWALLOW_DODGE_TIME: float = 0.11         # 位移时长 (与小居合完全一致)
const MOD_SWALLOW_DODGE_CD_FRAMES: int = 24        # 防抖冷却帧数 (24帧=0.4秒)
const MOD_DODGE_THREAT_SCAN_RADIUS: float = 120.0  # 落点威胁评估扫描半径 (只看近旁敌人)
const MOD_DODGE_GHOST_TINT: Color = Color(0.60, 0.80, 1.00, 0.50)  # 残影染色 (淡青蓝半透明, 区别于居合的紫白刀光)
const MOD_DODGE_GHOST_LIFE: float = 0.40           # 单个残影存活时长 (渐隐消散)
const MOD_DODGE_GHOST_TIME_FRACTIONS: Array = [0.0, 0.15, 0.35]  # 残影采样时机(占位移时长比例; 按立方缓出反解→残影沿路径近似等距铺开)

var is_charge = false

# MOD: BOSS四阶段系统
var mod_boss_phase: int = 1  # 1=一阶段(正常), 2=二阶段(4倍血), 3=三阶段(3倍攻+恐惧光环+50%无视攻击+减敌方3士气), 4=四阶段(正常攻+隐身+延续恐惧光环)
var mod_boss_invulnerable: bool = false  # 阶段转换期间无敌
var mod_boss_fear_aura_counter: int = 0  # 恐惧光环帧计数器(每60帧=1秒触发一次)
var mod_boss_original_hp_max: int = 0  # 记录原始血量上限(用于阶段切换时恢复)
var mod_boss_original_atk: int = 0  # 记录原始攻击力(用于阶段切换时设置)
var mod_boss_final_death_triggered: bool = false  # 四阶段最终死亡延迟标记
var mod_boss_invisible_timer: float = 0.0  # 四阶段隐身计时器
var mod_boss_is_invisible: bool = false  # 四阶段当前是否隐身

var l_shield_place_instance = null

var murderer_bgroup: = ""

var equipment_capture_prob: = 0.0

var want_flee: = false

var is_fleeing: = false

var horse_collision_area_collision_node_origin_position: = Vector2.ZERO

var pike_sign_node_list = []
var origin_vice_weapon_node_position = Vector2.ZERO
var in_water: = false


var enemy_attack_intent_count = 0
var dialogue_gd: BaseDialogue

# MOD: 守卫范围 - 士兵不会离开此矩形区域，Rect2(0,0,0,0) 表示不限制
var guard_rect: Rect2 = Rect2()

# ============ 性能优化: LOD分级 + 距离裁剪 (移植自他人模组并修复缺陷) ============
# LOD: 按士兵与相机的距离分三档细节(近=全细节/中=去杂项/远=只留身体), 屏幕外完全隐藏(纯视觉裁剪)
var _default_zoom: float = 1.0
var _is_out_of_range: bool = false
var _lod_level: int = -1
var _visibility_check_counter: int = 0
# 缺陷修复(边界抖动): 出界/回界判定使用不同阈值形成迟滞带——
# 出界需 dist > r_min+64, 回界需 dist <= r_min。无迟滞时停留在判定边界上的士兵
# (最小缩放时即屏幕四角)会在隐藏/显示间高频振荡, 纯属白耗且肉眼可见闪烁
const VISIBILITY_HYSTERESIS_MARGIN: float = 64.0


signal soldier_die_sign(_bs_group, _simple_json, _murderer_bgroup, _is_flee_success, _soldier_node)
signal hurt_sign()

# 只合并同一动画中相同的换帧轨道。每个部件仍由原 AnimationPlayer 同步驱动。
var _body_frame: int:
    set(value):
        _body_frame = value
        body_node.frame = value
        hair_node.frame = value
        armour_node.frame = value
        helmet_node.frame = value
        vice_weapon_node.frame = value
        b_shield_node.frame = value

var _shared_frame: int:
    set(value):
        _shared_frame = value
        _body_frame = value
        main_weapon_node.frame = value
        blood_node.frame = value
        bmain_weapon_node.frame = value

func _ready():
    SOLDIER_ANIMATION_OPTIMIZER.optimize(action_animation_node)
    _spawn_process_frame = Engine.get_process_frames()
    # MOD: 确保 collision_mask 包含 bit 1，使 StaticBody2D 障碍物能被 move_and_slide 检测
    self.collision_mask |= 1
    origin_collision_mask = self.collision_mask
    search_physics_shape_query_parameters2d_node.collide_with_areas = false
    search_physics_shape_query_parameters2d_node.collide_with_bodies = true
    direct_space_state = get_world_2d().direct_space_state
    horse_collision_area_collision_node_origin_position = horse_collision_area_node_collision_node.position
    # 性能优化: LOD — 记录初始相机缩放(作为LOD分档基准)
    var _camera = GlobalNode.battle_scene.common_camera_node if (GlobalNode.battle_scene != null and is_instance_valid(GlobalNode.battle_scene)) else null
    if _camera != null:
        _default_zoom = _camera.zoom.x

# counter 与射线计数器的随机初始化都放在 _init：
# 同一节点在实例化过程中会被重复挂脚本（基座场景根、变体场景根各一次），每次都会新建脚本实例
# 并重新执行初始化；把两个随机调用放在一起，顺序固定为「counter 在前、射线计数器在后」，
# 与原实现（counter 在根节点初始化时取随机数，RayDetect 节点随后创建时再取一次）一致。
func _init() -> void:
    counter = CommonUtils.random_num(1000)
    # 同一节点在实例化过程中会被重复挂脚本（基座场景根、变体场景根各一次），
    # 每次都会新建脚本实例并重新执行随机初始化。原实现里 RayDetect 节点的随机调用发生在
    # 第一个实例之后，所以这里只在第一个实例上取一次随机数，并存到节点 meta，
    # 后续实例不再取，保证与原实现的随机数消耗顺序完全一致。
    if not has_meta("ray_counter"):
        set_meta("ray_counter", randi() % 1000)


func _physics_process(_delta):
    if _flee_time_left > 0.0:
        _flee_time_left -= _delta
        if _flee_time_left <= 0.0:
            _flee_time_left = -1.0
            _on_flee_timer_timeout()

    _ray_detect_tick()
    counter += 1

    # 性能优化: LOD/距离裁剪检查
    # 观感修复: 屏幕外(已隐藏)士兵改为每物理帧检查——回归视野当帧即恢复显示;
    # 旧版固定10帧轮询在大战物理帧率降到15时, 士兵回到画面里最长0.67秒才现身
    # 屏幕内士兵每3物理帧检查一次LOD换档(单次检查仅一次开方+几次比较, 开销可忽略)
    _visibility_check_counter += 1
    if _is_out_of_range or _visibility_check_counter >= 3:
        _visibility_check_counter = 0
        _update_visibility_by_distance()

    # MOD: 眩晕后速度减慢计数器递减
    if post_stun_slow_counter > 0:
        post_stun_slow_counter -= 1
        if post_stun_slow_counter <= 0:
            post_stun_slow_ratio = 0.0

    # MOD: 散华太刀 — 大居合冷却递减 (0 = 大居合就绪, 下次出刀化为大居合)
    if mod_iai_cd_counter > 0:
        mod_iai_cd_counter -= 1

    # MOD: 燕返闪避 — 防抖冷却递减 (0 = 可再次闪避)
    if _mod_swallow_dodge_cd_counter > 0:
        _mod_swallow_dodge_cd_counter -= 1

    # MOD: 散华太刀 — 居合斩突进中: 更新刀光拖尾 + 斩击途中掠过的敌人
    if mod_iai_dashing:
        _mod_iai_dash_process()

    # MOD: 撕咬 — 锁定撕咬中: 贴身跟随目标 + 定时咬一口
    if mod_bite_active:
        _mod_bite_process()


    if knock_back_vector != Vector2.ZERO:
        knock_back_vector = knock_back_vector.move_toward(Vector2.ZERO, 3)
        self.velocity = knock_back_vector

        _move_and_slide_physics()




    _handle_check_flee()

    # MOD: BOSS三/四阶段 — 每秒恐惧光环叠恐惧值(按星级) + 减敌方3士气 (四阶段延续光环效果)
    if mod_boss_phase >= 3 and not mod_boss_invulnerable:
        mod_boss_fear_aura_counter += 1
        if mod_boss_fear_aura_counter >= 60:
            mod_boss_fear_aura_counter = 0
            _mod_boss_fear_aura()

    # MOD: BOSS四阶段 — 每2秒隐身1.2秒
    if mod_boss_phase == 4 and not mod_boss_invulnerable:
        mod_boss_invisible_timer += get_process_delta_time()
        if not mod_boss_is_invisible and mod_boss_invisible_timer >= 2.0:
            # 进入隐身
            mod_boss_is_invisible = true
            mod_boss_invisible_timer = 0.0
            modulate.a = 0.1
            hurt_box_node.set_deferred("monitoring", false)
        elif mod_boss_is_invisible and mod_boss_invisible_timer >= 1.2:
            # 恢复可见
            mod_boss_is_invisible = false
            mod_boss_invisible_timer = 0.0
            modulate.a = 1.0
            hurt_box_node.set_deferred("monitoring", true)












func init(
    _simple_json, _is_day: bool = true, 
    _weather: MWorldConstants.WEATHER_TYPE_ENUM = MWorldConstants.WEATHER_TYPE_ENUM.CLEAR
) -> void :
    simple_json = _simple_json


    bs_soldier_prop = SoldierUtils.get_bs_soldier_prop(_simple_json, _is_day, _weather)
    bs_soldier_prop.set_bs_group(bs_group)


    hp = bs_soldier_prop.hp

    velocity = Vector2.ZERO


    _init_all_skin()
    origin_vice_weapon_node_position = vice_weapon_node.position

    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)


    var _ray_max_length: int = RAY_DETECT_DEFAULT_MAX_LENGTH
    if is_cavalry():

        _ray_max_length = 22
        if GameConfig.OPEN_CAVALRY_IMPACT_COLLIDER:
            _open_horse_collision_area_check()



    if SoldierUtils.is_hero_or_leader2(self):
        _handle_hero()


    _ray_counter = int(get_meta("ray_counter", 0))
    _ray_create_list(_ray_max_length)
    _ray_launch = true

    # MOD: BOSS全场索敌 + 初始化阶段数据 (直接在init中设置, 不依赖_custom_init被子类覆盖)
    if simple_json.has("uid") and simple_json.uid == "mod_boss_conquest_knight":
        is_charge = true
        mod_boss_original_hp_max = bs_soldier_prop.hp_max
        mod_boss_original_atk = bs_soldier_prop.atk
        print("[Mod] BOSS征伐骑士init: is_charge=true, phase=1, hp_max=", bs_soldier_prop.hp_max, ", atk=", bs_soldier_prop.atk)

    _custom_init()

func _custom_init() -> void :
    pass

func move_to_target(_target_vector: Vector2, _show_target_line = false, _line_color: Color = CommonConstants.COLOR_ENUM.WHITE, _direction_enum = null):
    if not SoldierUtils.is_living(self.living_status):
        return



    force_direction = _direction_enum

    move_mode = BSSoldierConstants.MOVE_MODE_ENUM.DIRECT_MOVE
    set_move_target(_target_vector, _show_target_line, CommonConstants.COLOR_ENUM.MOVE_COLOR)


    if BSSoldierConstants.CANT_INTERRUPT_ACTION_STATUS_LIST.has(get_action_status()):
        return

    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE)

func set_move_target(_target_vector, _show_target_line = false, _line_color: Color = CommonConstants.COLOR_ENUM.WHITE):
    move_target = _target_vector

    if _show_target_line and _target_vector != Vector2.ZERO:
        if target_line_node == null:
            _create_target_line_node()
        target_line_node.start(_target_vector, _line_color)

func empty_move_target():
    set_move_target(Vector2.ZERO)
    set_move_target(Vector2.ZERO)


func _create_target_line_node() -> void:
    target_line_node = TARGET_LINE_SCENE.instantiate() as TargetLine
    target_line_node.visible = false
    target_line_node.modulate = Color(1, 1, 1, 0.470588)
    target_line_node.z_index = 1
    target_line_node.material = LIGHT_NO_EFFECT_MATERIAL
    add_child(target_line_node)
func play_mobile_shooting_animation():
    var _animation_name_enum = get_attack_animation_name_enum()
    self.play_attack_animation(_animation_name_enum, "", true)


func play_attack_animation(_animation_name_enum, _suffix: String = "", _is_mobile_shooting = false):
    play_animation(_animation_name_enum, _suffix, _is_mobile_shooting, bs_soldier_prop.attack_speed)

func play_animation(_animation_name_enum, _suffix: String = "", _is_mobile_shooting = false, _speed_scale = 1.0):

    var _animation_name: String = _animation_name_enum.animation_name
    var _is_need_random_frame = false


    if ["idle", "move"].has(_animation_name):
        _is_need_random_frame = true

    if is_cavalry():
        _animation_name = _animation_name_enum.h_animation_name
        var _ha_animation_name = _animation_name_enum.ha_animation_name
        if _is_mobile_shooting:
            _ha_animation_name = "move"

        if StringUtils.is_not_empty(_ha_animation_name):
            var _is_need_random_frame_ha = true
            if horse_animation_node.current_animation == _ha_animation_name:
                _is_need_random_frame_ha = false

            horse_animation_node.play(_ha_animation_name)
            horse_animation_node.speed_scale = bs_soldier_prop.horse_animation_speed

            if _is_need_random_frame_ha:

                horse_animation_node.seek(
                    CommonUtils.random_num(horse_animation_node.current_animation_length * 1000) / 1000.0, 
                )

    _animation_name += _suffix


    if _is_mobile_shooting:
        _animation_name = _animation_name_enum.mobile_shooting_animation_name

    if action_animation_node.current_animation == _animation_name:
        _is_need_random_frame = false

    action_animation_node.play(_animation_name)
    action_animation_node.speed_scale = _speed_scale

    if _is_need_random_frame:

        action_animation_node.seek(CommonUtils.random_num(action_animation_node.current_animation_length * 1000) / 1000.0)

func change_status(_action_status):
    # 性能优化配套(缺陷修复): 进入濒死状态时解除LOD隐藏与动画冻结
    # 士兵可能在屏幕外(隐藏+冻结动画)或LOD2(动画停止)状态下被打死,
    # 不恢复会导致: 尸体永久隐形 / 死亡动画不播放(画面上士兵原地定格)
    if _action_status == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIEING:
        _resume_lod_for_death()
    status_machine_node.change_status(_action_status)

func update_direction(_is_body = null):
    update_direction2(target_origin_vector, _is_body)

func update_direction2(_vector, _is_body = null):





    var _direction_enum = CommonConstants.DIRECTION_ENUM.RIGHT
    if _vector.x < 0:
        _direction_enum = CommonConstants.DIRECTION_ENUM.LEFT

    update_direction3(_direction_enum, _is_body)


func update_direction3(_direction_enum, _is_body = null):
    if _is_body == null:
        update_direction3(_direction_enum, true)
        update_direction3(_direction_enum, false)
        return

    if _is_body:
        _update_part_direction(shape_node, _direction_enum, "body_direction")

    else:
        _update_part_direction(shape_bottom_node, _direction_enum, "move_direction")


func move_and_se(_target_vector: Vector2, _show_target_line = false, _direction_enum = null):
    if not SoldierUtils.is_living(self.living_status):
        return



    force_direction = _direction_enum

    move_mode = BSSoldierConstants.MOVE_MODE_ENUM.MAS_MOVE
    set_move_target(_target_vector, _show_target_line, CommonConstants.COLOR_ENUM.ATTACK_COLOR)


    if BSSoldierConstants.CANT_INTERRUPT_ACTION_STATUS_LIST.has(get_action_status()):
        return


    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_AND_SE)

func move():
    return self.move2(move_target, BSSoldierConfig.CHECK_ARRIVE_LENGTH_SQUARED)



func move2(
    _target_position, _check_arrive_length_squared, 


):
    if knock_back_vector != Vector2.ZERO:
        return

    target_origin_vector = _target_position - global_position
    var _current_target_vector: = target_origin_vector


    if is_cavalry():
        if velocity == Vector2.ZERO:
            velocity = target_origin_vector.normalized()


        var _angle_diff: = velocity.angle_to(target_origin_vector)

        if target_origin_vector.length_squared() > 8100\
or abs(_angle_diff) < 1.57\
\
or (
                CommonUtils.is_not_null(attack_target)\
and SoldierUtils.is_attack_target_each_other(attack_target, self)\
and is_instance_valid(attack_target) and not attack_target.has_meta("is_wooden_wall")\
and attack_target.is_cavalry()
            ):
            _angle_diff = clamp(_angle_diff, -1.0, 1.0)
        else:
            _angle_diff = clamp(_angle_diff, -BSSoldierConfig.CAVALRY_NEAR_TURN_MAX_RAD, BSSoldierConfig.CAVALRY_NEAR_TURN_MAX_RAD)




        _current_target_vector = velocity.rotated(_angle_diff)


    _ray_rotation = _current_target_vector.angle()


    var _target_velocity: Vector2 = _ray_direction.rotated(_ray_rotation).normalized() * get_move_speed()

    if is_cavalry():
        velocity = velocity.move_toward(_target_velocity, BSSoldierConfig.WALK_ACCELERATION)
    else:
        velocity = _target_velocity

    var _prev_pos: Vector2 = global_position
    _move_and_slide_physics()

    # MOD: 守卫范围限制 - 远程兵不允许离开守卫区域，回退到原位避免堆在边界
    if guard_rect.has_area() and not guard_rect.has_point(global_position) and bs_soldier_prop.is_use_remote_weapon:
        global_position = _prev_pos
        velocity = Vector2.ZERO

    if is_mobile_shooting_action and _has_attack_target():
        update_direction2(velocity, false)
    else:
        update_direction2(velocity)


    if is_horse_collision_area_open:
        match move_direction:
            CommonConstants.DIRECTION_ENUM.LEFT:

                horse_collision_area_node.rotation = - velocity.angle() + PI
            CommonConstants.DIRECTION_ENUM.RIGHT:
                horse_collision_area_node.rotation = velocity.angle()



    if target_origin_vector.length_squared() < _check_arrive_length_squared:

        return true

    return false


func inertial_move(_acceleration) -> bool:
    if velocity == Vector2.ZERO:
        return true

    velocity = velocity.move_toward(Vector2.ZERO, _acceleration)

    _move_and_slide_physics()





    # INTEG: 删除重复的 return false（inertial_move 末尾不可达，review-a t22 发现，集成预备清单第 2 条第 ① 项）
    return false

# RND-B: 搬运 6.0x 移动入口 —— 人群分离物理可用时交给它，否则退回引擎 move_and_slide
func _move_and_slide_physics():
    var _crowd = SOLDIER_CROWD_PHYSICS.get_active()
    if _crowd != null:
        _crowd.move_soldier(self)
        return
    self.move_and_slide()
func handle_search_enemy() -> bool:
    var success = search_enemy()
    if success:
        if get_action_status() == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE:
            pass
        else:
            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY)
    else:
        change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)

    return success


func is_enemy(_enemy_group_list: Array):
    # 性能优化: 反转遍历方向并改用is_in_group——get_groups()每次调用都要
    # 构造数组副本, is_in_group是O(1)直接判定, 语义完全一致(交集非空即敌对)
    for _my_group_name in _enemy_group_list:
        if self.is_in_group(_my_group_name):
            return true

    return false


func attack(
    _mult = 1, 
    _is_lance_or_set_pike: = false, 
    _is_ignore_block: = false
):
    if attack_target == null:
        return

    # MOD: 撕咬锁死中 — 连咬动画的帧回调不再造成普通伤害 (咬伤由撕咬逻辑定时结算)
    if mod_bite_active:
        return

    # 攻击木质城墙/障碍物 — 所有武器类型均可
    if is_instance_valid(attack_target) and attack_target.has_meta("is_wooden_wall"):
        # 箭塔 — 仅播放攻击音效；伤害统一由 GlobalNode._mod_arrow_towers_process 处理，
        # 否则与进程内的每秒扣血叠加，冲锋时几十人集火会瞬秒箭塔
        if attack_target.has_meta("is_arrow_tower"):
            var _tparent: Node2D = attack_target.get_parent()
            if _tparent != null and is_instance_valid(_tparent):
                var _tidx: int = GlobalNode._mod_tower_nodes.find(_tparent)
                if _tidx >= 0 and GlobalNode._mod_tower_hps[_tidx] > 0:
                    _play_attack_sfx()
            return
        # 小木质城墙 — 路由到小城墙伤害（按 WallTarget 所属 Node2D 定位）
        if attack_target.has_meta("is_small_wooden_wall"):
            var _parent: Node2D = attack_target.get_parent()
            if _parent != null and is_instance_valid(_parent):
                var _idx: int = GlobalNode._mod_small_wall_nodes.find(_parent)
                if _idx >= 0 and GlobalNode._mod_small_wall_hps[_idx] > 0:
                    _play_attack_sfx()
                    GlobalNode._mod_damage_small_wall_by_arrow(_idx, get_atk() * _mult)
            return
        # 大木质城墙
        if GlobalNode._mod_is_wooden_wall_alive():
            _play_attack_sfx()
            GlobalNode._mod_damage_wooden_wall_by_arrow(get_atk() * _mult)
        return





    _play_attack_sfx()

    # MOD: 散华太刀 — 每次出刀都是居合: 平时小居合(短突进快速连斩), 冷却好时大居合(长突进宏大特效)
    # 目标由突进掠过时命中, 不预直击, 避免贴脸双段伤害
    if _try_start_iai_cut(_mult, _is_lance_or_set_pike, _is_ignore_block):
        return

    attack_target.hurt(
        get_atk() * _mult, bs_soldier_prop.get_attack_type(),

        self, 
        attack_target.global_position - self.global_position, 
        bs_soldier_prop.weapon_special_attr_dic, 
        _is_lance_or_set_pike, 
        _is_ignore_block
    )

    # MOD: 残樱 — 范围溅射伤害
    _apply_splash_damage(_mult, _is_lance_or_set_pike, _is_ignore_block)

    # MOD: 撕咬 — 近战命中后几率触发獠牙锁定撕咬 (目标这一刀没死才咬得住)
    if bs_soldier_prop.get_attack_type() == WeaponTypeConstants.ATTACK_TYPE_ENUM.CLOSE_IN\
    and bs_soldier_prop.skill_special_bite > 0\
    and is_instance_valid(attack_target)\
    and SoldierUtils.is_living_by_soldier_node(attack_target):
        if CommonUtils.prob_true(0.03 * bs_soldier_prop.skill_special_bite):
            _mod_start_savage_bite()

# MOD: 残樱 — 三层溅射伤害
# 以攻击距离150%为半径的半圆范围, 朝攻击目标方向, 分三层造成递减溅射:
#   0 ~ 50%攻击距离:  100%溅射伤害
#   50% ~ 100%攻击距离: 55%溅射伤害
#   100% ~ 150%攻击距离: 25%溅射伤害
func _apply_splash_damage(_mult, _is_lance_or_set_pike: bool, _is_ignore_block: bool) -> void:
    if not bs_soldier_prop.weapon_special_attr_dic.has("splash_damage"):
        return

    if attack_target == null or not is_instance_valid(attack_target):
        return

    var _attack_range: float = get_attack_range()
    if _attack_range <= 0:
        return

    var _splash_radius: float = _attack_range * 1.5
    var _splash_radius_sq: float = _splash_radius * _splash_radius

    # 攻击方向 (从攻击者指向目标, 归一化)
    var _attack_vec: Vector2 = attack_target.global_position - global_position
    var _attack_dir: Vector2 = _attack_vec.normalized()

    # 获取所有敌方士兵
    var _enemy_list: Array = GlobalNode.battle_scene.list_search_target_soldier_node(enemy_group_list)

    for _enemy_node in _enemy_list:
        # 跳过主目标 (已被直接攻击命中)
        if _enemy_node == attack_target:
            continue

        # 跳过已死亡敌人
        if not SoldierUtils.is_living_by_soldier_node(_enemy_node):
            continue

        var _to_enemy: Vector2 = _enemy_node.global_position - global_position
        var _dist_sq: float = _to_enemy.length_squared()

        # 超出溅射半径则跳过
        if _dist_sq > _splash_radius_sq:
            continue

        # 半圆判定: 仅对攻击方向前方180度内的敌人造成溅射
        var _dist: float = sqrt(_dist_sq)
        if _dist < 1.0:
            _dist = 1.0
        var _dot: float = _attack_dir.dot(_to_enemy) / _dist
        if _dot < 0.0:
            continue

        # 根据距离确定溅射伤害倍率 (三层递减)
        var _splash_mult: float = 0.0
        if _dist <= _attack_range * 0.5:
            _splash_mult = 1.0
        elif _dist <= _attack_range * 1.0:
            _splash_mult = 0.55
        else:
            _splash_mult = 0.25

        # 施加溅射伤害
        _enemy_node.hurt(
            get_atk() * _mult * _splash_mult,
            bs_soldier_prop.get_attack_type(),
            self,
            _to_enemy,
            bs_soldier_prop.weapon_special_attr_dic,
            _is_lance_or_set_pike,
            _is_ignore_block
        )

# MOD: 散华太刀 — 居合斩 (突进式, 人随刀走, 类似全面战争模拟器幕府将军)
# 大小居合制: 每次出刀都是居合 (普通攻击=小居合, 单手剑攻速快速连斩);
#   冷却完毕(iai_cut_cd, 默认3秒)的下一次出刀化为大居合 — 突进更远, 特效更宏大
# 攻击时人物向攻击方向高速突进一段距离, 掠过途中所有敌人并造成100%攻击伤害
# 突进距离: 大居合 = iai_cut_dash (默认90); 小居合 = iai_cut_dash × iai_cut_dash_small_ratio (默认0.45)
# 贴近地图边缘时自动缩短; 完全无突进空间时退化为普通直击
# 特效: 三层刀光(辉光/紫芒/白芯) + 微弧轨迹 + 出刀星芒/冲击环 + 花瓣纷飞
#       + 速度线 + 命中斩痕火花 + 地面斩痕 + 收刀闪光 (按大小居合整体缩放)
# 返回 true = 本次出刀已化为居合斩 (调用方跳过普通直击)
func _try_start_iai_cut(_mult, _is_lance_or_set_pike: bool, _is_ignore_block: bool) -> bool:
    if not bs_soldier_prop.weapon_special_attr_dic.has("iai_cut"):
        return false

    if mod_iai_dashing:
        return false

    # MOD: 燕返闪避位移进行中不居合 (两个tween会抢位置控制权)
    if _mod_swallow_dodge_tween != null and is_instance_valid(_mod_swallow_dodge_tween)\
    and _mod_swallow_dodge_tween.is_running():
        return false

    if attack_target == null or not is_instance_valid(attack_target):
        return false

    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return false

    var _dic: Dictionary = bs_soldier_prop.weapon_special_attr_dic

    # 大小居合判定: 冷却完毕 → 大居合并重置冷却; 否则小居合
    var _is_big: bool = mod_iai_cd_counter <= 0
    # MOD: 太刀飞鹰 — 仅小居合武器: 永不化大居合 (无冷却爆发, 每刀都是小居合短斩)
    # 判定按uid(见 _mod_is_hawk_tachi), 不依赖武器数据字段通路
    if _is_big and _mod_is_hawk_tachi():
        _is_big = false
    if _is_big:
        var _iai_cd_seconds: float = CommonUtils.get_value(_dic, "iai_cut_cd", 3.0)
        mod_iai_cd_counter = int(max(_iai_cd_seconds, 0.5) * 60)

    mod_iai_is_big = _is_big
    # 大居合特效加粗加强: 缩放 1.0 → 1.4 (刀光/星芒/斩痕宽度与长度同步放大)
    mod_iai_fx_scale = 1.4 if _is_big else 0.55

    # 突进方向 (从攻击者指向目标, 归一化)
    var _attack_dir: Vector2 = (attack_target.global_position - global_position).normalized()
    # BUG FIX: 与目标坐标重合时 normalized() 返回零向量, 回退到面朝方向
    if _attack_dir == Vector2.ZERO:
        _attack_dir = Vector2.RIGHT if force_direction == null or force_direction == CommonConstants.DIRECTION_ENUM.RIGHT else Vector2.LEFT

    # 突进距离: 大居合用 iai_cut_dash, 小居合按比例缩短
    var _dash_distance: float = 90.0
    if _dic.has("iai_cut_dash"):
        _dash_distance = float(_dic["iai_cut_dash"])
    if not _is_big:
        _dash_distance *= CommonUtils.get_value(_dic, "iai_cut_dash_small_ratio", 0.45)

    # 地图边界保护: 逐段缩短突进距离, 直到终点不出界
    var _try_dist: float = _dash_distance
    while _try_dist > 0.0 and GlobalNode.battle_scene.check_out_map_edge(global_position + _attack_dir * _try_dist):
        _try_dist -= 8.0
    if _try_dist < 10.0:
        return false  # 贴边无突进空间, 本次退化为普通攻击

    # 记录居合状态 (目标由突进掠过时命中, hit_list 从空开始)
    mod_iai_dashing = true
    mod_iai_dir = _attack_dir
    mod_iai_mult = _mult
    mod_iai_is_lance = _is_lance_or_set_pike
    mod_iai_ignore_block = _is_ignore_block
    mod_iai_hit_list = []
    mod_iai_origin = global_position
    # BUG FIX: 居合突进期间清除击退向量, 防止 Tween 覆盖 global_position 后击退残余导致的收势抖动
    knock_back_vector = Vector2.ZERO
    # 每次出刀的微弧方向随机 — 真实居合的刀轨不会是笔直激光
    mod_iai_bow = (randf() * 2.0 - 1.0) * min(_try_dist * 0.055, 7.0)

    # 创建三层刀光拖尾 + 出刀星芒 + 出刀冲击环 + 花瓣迸散 (大居合全量, 小居合轻量)
    # 太刀飞鹰同走程序刀光, 颜色由 _mod_iai_palette() 切换为银白主题
    _create_iai_trail()
    _spawn_iai_glint(global_position)
    if _is_big:
        _spawn_iai_ring(global_position)
        _spawn_iai_petals(global_position, 10)
    else:
        _spawn_iai_petals(global_position, 2)

    # 人物突进: 大居合0.16秒极速前冲, 小居合0.11秒更利落的短斩 (立方缓出)
    var _dash_time: float = 0.16 if _is_big else 0.11
    var _end_pos: Vector2 = global_position + _attack_dir * _try_dist
    mod_iai_tween = create_tween()
    mod_iai_tween.tween_property(self, "global_position", _end_pos, _dash_time)\
        .set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    mod_iai_tween.finished.connect(_finish_iai_dash)

    return true

# MOD: 散华太刀 — 居合接敌距离加成 (每次出刀都是居合, 突进本身就是接近手段)
# 大居合就绪时按大居合突进距离延伸; 冷却中按小居合突进距离延伸
# MOD: 太刀飞鹰 — 仅小居合: 接敌距离恒按小居合档 (永不按大居合延伸)
func _mod_get_iai_engage_extra_range() -> int:
    if mod_iai_dashing:
        return 0
    var _dic: Dictionary = bs_soldier_prop.weapon_special_attr_dic
    if not _dic.has("iai_cut"):
        return 0
    var _dash: float = 90.0
    if _dic.has("iai_cut_dash"):
        _dash = float(_dic["iai_cut_dash"])
    if mod_iai_cd_counter > 0 or _mod_is_hawk_tachi():
        _dash *= CommonUtils.get_value(_dic, "iai_cut_dash_small_ratio", 0.45)
    return int(_dash * 0.9)

# MOD: 散华太刀 — 居合突进每帧处理: 刀光拖尾跟随 + 斩击掠过的敌人
func _mod_iai_dash_process() -> void:
    # 死亡/重伤失去战斗能力时立即结束居合 (终止位移, 清理拖尾)
    if not SoldierUtils.is_living(living_status):
        # BUG FIX: 用 is_valid() 而非 is_instance_valid() 检查 Tween
        # 已完成的 Tween 实例仍存在但 is_valid() 返回 false, kill() 是无操作
        if mod_iai_tween != null and mod_iai_tween.is_valid():
            mod_iai_tween.kill()
        _finish_iai_dash()
        return

    # 刀光拖尾跟随人物当前位置 (带微弧的5点采样)
    _update_iai_trail()

    # 纯视觉演出: 突进路径花瓣飘散 + 身侧速度线 (大居合密度翻倍, 演出更盛)
    _spawn_iai_petals(global_position, 2 if mod_iai_is_big else 1)
    _spawn_iai_speed_lines()
    if mod_iai_is_big:
        _spawn_iai_speed_lines()

    # 斩击判定: 以人物为中心, 前方半径内的敌人被掠过即受斩 (大居合36, 小居合29)
    var _hit_radius: float = 36.0 if mod_iai_is_big else 29.0
    var _hit_radius_sq: float = _hit_radius * _hit_radius
    var _enemy_list: Array = GlobalNode.battle_scene.list_search_target_soldier_node(enemy_group_list)

    for _enemy_node in _enemy_list:
        # 跳过已命中目标
        if mod_iai_hit_list.has(_enemy_node):
            continue

        # 跳过已死亡敌人
        if not SoldierUtils.is_living_by_soldier_node(_enemy_node):
            continue

        var _to_enemy: Vector2 = _enemy_node.global_position - global_position

        # 距离超过判定半径则跳过
        if _to_enemy.length_squared() > _hit_radius_sq:
            continue

        # 只斩击突进方向前方的敌人 (身后掠过的不算)
        if mod_iai_dir.dot(_to_enemy) < 0.0:
            continue

        mod_iai_hit_list.append(_enemy_node)
        # BUG G 修复: 记录伤害前血量, hurt() 后检查是否真正掉血才播命中特效
        # hurt() 可能因未命中/燕返闪避/格挡/BOSS无敌等提前 return, 不扣血
        var _enemy_hp_before: int = _enemy_node.hp
        _enemy_node.hurt(
            get_atk() * mod_iai_mult,
            bs_soldier_prop.get_attack_type(),
            self,
            _to_enemy,
            bs_soldier_prop.weapon_special_attr_dic,
            mod_iai_is_lance,
            mod_iai_ignore_block
        )
        # 命中反馈: 斩痕闪光 + 飞溅火花 (仅当真正造成伤害时播放)
        if _enemy_node.hp < _enemy_hp_before:
            _spawn_iai_impact(_enemy_node.global_position)

# MOD: 散华太刀 — 居合突进结束: 清理状态, 刀光分层熄灭
# 芯线最快熄灭, 辉光余韵最长 — 模拟刀光消失时的光衰次序
func _finish_iai_dash() -> void:
    # 幂等保护: 已结束的居合不重复触发收势演出
    if not mod_iai_dashing:
        return

    # BUG FIX: 突进距离不足时保证攻击目标被命中 (兜底补刀)
    # 地图边界保护可能大幅缩短突进距离, 导致目标不在命中半径内
    # 注意: 必须在 mod_iai_dashing = false 之前执行, 否则 hurt() 内的
    # 居合眩晕判定 (行 2174: if _origin_soldier_node.mod_iai_dashing)
    # 会读到 false, 大居合本应必晕却走小居合规则(仅暴击才晕)
    if attack_target != null and is_instance_valid(attack_target):
        if not mod_iai_hit_list.has(attack_target):
            if SoldierUtils.is_living_by_soldier_node(attack_target):
                # BUG G 修复: 兜底补刀也检查是否真正造成伤害才播命中特效
                var _target_hp_before: int = attack_target.hp
                attack_target.hurt(
                    get_atk() * mod_iai_mult,
                    bs_soldier_prop.get_attack_type(),
                    self,
                    attack_target.global_position - global_position,
                    bs_soldier_prop.weapon_special_attr_dic,
                    mod_iai_is_lance,
                    mod_iai_ignore_block
                )
                if attack_target.hp < _target_hp_before:
                    _spawn_iai_impact(attack_target.global_position)

    mod_iai_dashing = false
    mod_iai_hit_list = []
    mod_iai_tween = null

    # 收势演出: 地面斩痕 + 收刀闪光
    _spawn_iai_ground_scar()
    _spawn_iai_finish_glint(global_position)

    var _layers: Array = mod_iai_layers
    mod_iai_layers = []
    # 大居合余韵更久: 辉光大幅滞留后缓缓熄灭, 收势余光更震撼
    var _fade_times: Array = [0.52, 0.26, 0.10] if mod_iai_is_big else [0.32, 0.18, 0.08]  # [辉光, 中层, 芯线]

    for _i in range(_layers.size()):
        var _layer = _layers[_i]
        if not is_instance_valid(_layer):
            continue
        var _tween = _layer.create_tween()
        _tween.set_parallel(true)
        _tween.tween_property(_layer, "modulate:a", 0.0, _fade_times[_i])
        _tween.tween_property(_layer, "width", _layer.width * 0.4, _fade_times[_i])
        _tween.chain().tween_callback(_layer.queue_free)

# ===== MOD: 燕返闪避 — 被击闪避被动 (hurt() 内调用) =====
# 攻击确已命中时掷骰: 按单位闪避概率向"攻击不到自己"的地方瞬移, 这一刀整体落空
#   江(mod_lord_hero_0002): 65% 燕返 (人物被动)
#   江亲卫队(regular_soldier_0055): 18% (兵种模板 mod_dodge_rate, 同机制低配版)
# 位移原理与小居合斩完全相同: create_tween 立方缓出 + 地图边界逐段收缩, 距离/时长与小居合一致
# 返回 true = 本次攻击被闪避 (hurt 直接 return, 不受伤不击退)
func _mod_swallow_dodge_try(_origin_soldier_node: BSSoldier, _attack_vector: Vector2) -> bool:
    # 解析本单位的被击闪避概率 (江/江亲卫队以外一律0, 等于不闪)
    var _dodge_prob: float = _mod_get_hurt_dodge_prob()
    if _dodge_prob <= 0.0:
        return false
    # 攻击者无效
    if _origin_soldier_node == null or not is_instance_valid(_origin_soldier_node):
        return false
    # 战场节点无效
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return false
    # 居合突进中不闪 (位移tween冲突); 防抖冷却中不闪 (围殴下防连续抽搐)
    if mod_iai_dashing or _mod_swallow_dodge_cd_counter > 0:
        return false
    # 眩晕中被点住穴道, 闪不动 (保留的弱点)
    if status_machine_node != null and is_instance_valid(status_machine_node)\
    and status_machine_node.get_action_status() == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.STUN:
        return false

    # 掷骰: 按单位概率闪避 (未中不进冷却, 保持纯粹的每刀概率)
    if not CommonUtils.prob_true(_dodge_prob):
        return false

    # 闪避距离: 与小居合突进完全一致 (动态取武器 iai_cut_dash × 小居合比例)
    var _dist: float = _mod_get_swallow_dodge_dist()

    # 闪避方向: 优先"攻击不到自己"的落点 (出攻击范围 / 出刀者身后 / 未在攻击者), 无则随机
    var _dodge_dir: Vector2 = _mod_pick_dodge_direction(_attack_vector, _dist)

    # 地图边界保护 (同小居合): 逐段缩短; 贴边无空间则这一刀认了
    var _try_dist: float = _mod_swallow_dodge_shrink(_dodge_dir, _dist)
    if _try_dist < 12.0:
        return false

    # 成功闪避: 进入防抖冷却
    _mod_swallow_dodge_cd_counter = MOD_SWALLOW_DODGE_CD_FRAMES

    # 演出: 燕返专属特效 (淡青蓝瞬身风, 与居合的紫白刀光/花瓣完全区分开)
    _spawn_dodge_wind_swirl(global_position)
    _spawn_dodge_ripple(global_position)

    # 位移: 与小居合同款 tween 立方缓出瞬移
    var _end_pos: Vector2 = global_position + _dodge_dir * _try_dist
    var _tween: Tween = create_tween()
    _tween.tween_property(self, "global_position", _end_pos, MOD_SWALLOW_DODGE_TIME)\
        .set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    _mod_swallow_dodge_tween = _tween
    # 落点余韵: 瞬身落地时一圈淡青涟漪
    _tween.finished.connect(_spawn_dodge_ripple.bind(_end_pos))

    # MOD: 残影 — 位移期间按采样时机交错留下数个分身快照, 与位移同步推进
    var _ghost_tween: Tween = create_tween()
    for _gi in range(MOD_DODGE_GHOST_TIME_FRACTIONS.size()):
        var _frac: float = MOD_DODGE_GHOST_TIME_FRACTIONS[_gi]
        if _frac > 0.0:
            _ghost_tween.tween_interval(MOD_SWALLOW_DODGE_TIME * _frac)
        _ghost_tween.tween_callback(_mod_spawn_dodge_ghost.bind(_gi))

    return true

# MOD: 燕返闪避 — 被击闪避概率解析 (按单位uid分发)
#   mod_lord_hero_0002  → 江: MOD_SWALLOW_DODGE_PROB (65%)
#   regular_soldier_0055 → 江亲卫队: 兵种模板 mod_dodge_rate (18%), 首次解析后实例缓存
#   其他单位 → 0.0 (不闪)
# 亲卫队的概率从兵种模板读取(而非硬编码), 后续调平衡只改 RegularSoldierData.gd 即可
var _mod_guard_dodge_prob_cache: float = -1.0

func _mod_get_hurt_dodge_prob() -> float:
    if simple_json == null or not simple_json.has("uid"):
        return 0.0
    var _uid: String = simple_json.uid
    if _uid == "mod_lord_hero_0002":
        return MOD_SWALLOW_DODGE_PROB
    if _uid == "regular_soldier_0055":
        if _mod_guard_dodge_prob_cache < 0.0:
            var _soldier_json: Dictionary = SoldierUtils.get_json2(simple_json)
            _mod_guard_dodge_prob_cache = float(
                CommonUtils.get_value(_soldier_json, "mod_dodge_rate", 0.0)
            )
        return _mod_guard_dodge_prob_cache
    return 0.0

# MOD: 燕返闪避 — 闪避距离: 与小居合突进一致 (武器 iai_cut_dash × 小居合比例, 兜底 40.5)
func _mod_get_swallow_dodge_dist() -> float:
    var _dic: Dictionary = bs_soldier_prop.weapon_special_attr_dic
    if not _dic.has("iai_cut"):
        return MOD_SWALLOW_DODGE_DIST
    var _dash: float = 90.0
    if _dic.has("iai_cut_dash"):
        _dash = float(_dic["iai_cut_dash"])
    return _dash * CommonUtils.get_value(_dic, "iai_cut_dash_small_ratio", 0.45)

# MOD: 燕返闪避 — 落点选择: 12 向候选, 逐个按"落点是否会被攻击到"评分, 择优
# 安全落点定义 (按用户规则):
#   1. 落点在某敌人的攻击范围之外 → 该敌人打不到 (含"未进行攻击"就够不着的情形)
#   2. 落点在某正在出刀敌人的身后 → 出刀方向够不到 (出刀中无法转身)
#   3. 落点仅在"未在攻击"敌人的范围内 → 出刀需要前摇, 短时间内打不到 (次选)
# 全部候选都处于"正在出刀者正面扇区" → 无安全落点, 退回随机侧闪 (原燕返行为)
func _mod_pick_dodge_direction(_attack_vector: Vector2, _dist: float) -> Vector2:
    var _incoming: Vector2 = _attack_vector.normalized()

    # 近旁敌人清单 (威胁评估范围)
    var _enemy_list: Array = []
    if GlobalNode.battle_scene != null and is_instance_valid(GlobalNode.battle_scene):
        _enemy_list = GlobalNode.battle_scene.list_search_target_soldier_node(enemy_group_list)

    var _best_dirs: Array = []
    var _best_score: float = -99999.0

    # 12 向候选 (每 30°, 覆盖含"穿过攻击者到其身后"在内的全面选择)
    for _i in range(12):
        var _dir: Vector2 = Vector2(cos(TAU * _i / 12.0), sin(TAU * _i / 12.0))
        var _end_pos: Vector2 = global_position + _dir * _dist
        var _score: float = 0.0
        var _in_active_front: bool = false

        for _enemy_node in _enemy_list:
            if _enemy_node == null or not is_instance_valid(_enemy_node):
                continue
            if _enemy_node == self:
                continue
            var _e_prop = _enemy_node.bs_soldier_prop
            if _e_prop == null:
                continue
            var _e_pos: Vector2 = _enemy_node.global_position
            # 只评估近旁威胁 (太远的一次 40px 闪避影响不了)
            if _e_pos.distance_to(global_position) > MOD_DODGE_THREAT_SCAN_RADIUS:
                continue
            var _dist_to_end: float = _e_pos.distance_to(_end_pos)
            # 落点在其攻击范围内: 看"是否正在出刀"与"是否在其身后"
            var _is_attacking: bool = _enemy_node.status_machine_node != null\
            and is_instance_valid(_enemy_node.status_machine_node)\
            and _enemy_node.status_machine_node.get_action_status() == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.ATTACK
            # 敌人朝向 (2D 左右镜像; move_direction 未初始化按朝右处理)
            var _facing: Vector2 = Vector2.RIGHT
            if _enemy_node.move_direction == CommonConstants.DIRECTION_ENUM.LEFT:
                _facing = Vector2.LEFT
            var _behind: bool = _facing.dot((_end_pos - _e_pos).normalized()) < -0.25

            # 规则1: 落点在其攻击范围之外 → 安全
            if _dist_to_end > _e_prop.attack_range + 12.0:
                _score += 1.0
                continue
            if _behind:
                # 规则2: 出刀方向够不到 (含"穿过攻击者到其身后"的经典燕返落点,
                # 出刀中无法转身, 即使贴身也安全 — 碰撞由引擎推出)
                _score += 0.8
            elif _dist_to_end < 16.0:
                # 落点与未出刀敌人贴身重叠 → 视觉/碰撞都不好, 轻罚
                _score -= 0.6
            elif _is_attacking:
                # 正在出刀的正面扇区 → 危险落点, 直接排除
                _in_active_front = true
            else:
                # 规则3: 未在攻击但够得着 → 次选 (出刀有前摇, 短时间打不到)
                _score -= 0.2

        if _in_active_front:
            continue
        if _score > _best_score:
            _best_score = _score
            _best_dirs = [_dir]
        elif _score == _best_score:
            _best_dirs.append(_dir)

    # 无安全落点 (全方向都在出刀者正面) → 随机侧闪兜底 (来向两侧偏转, 脱离刀锋)
    if _best_dirs.is_empty():
        var _side: float = 1.0 if randf() < 0.5 else -1.0
        return _incoming.rotated(_side * deg_to_rad(75.0 + randf() * 30.0))
    return _best_dirs.pick_random()

# MOD: 燕返闪避 — 边界收缩辅助: 从满距离起逐段缩短, 返回不超出地图的实际距离
func _mod_swallow_dodge_shrink(_dir: Vector2, _dist: float) -> float:
    var _try: float = _dist
    while _try > 0.0 and GlobalNode.battle_scene.check_out_map_edge(global_position + _dir * _try):
        _try -= 6.0
    return _try

# ===== MOD: 燕返闪避 — 残影特效 =====
# 闪避位移途中在路径上留下半透明"分身"快照: 复制江当前全部贴图部件
# (本体/头发/铠/盔/副手/主手/背盾, 含发型发色与朝向翻转), 染淡青蓝后渐隐消散
# _index = 生成序号, 越早生成的残影越淡, 层次递进
func _mod_spawn_dodge_ghost(_index: int) -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return
    if shape_node == null or not is_instance_valid(shape_node):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _ghost_root: Node2D = Node2D.new()
    _ghost_root.z_index = 90  # 高于普通单位(z0), 低于斩痕(97)/速度线(98)/花瓣(103)
    _bs.add_child(_ghost_root)
    # 残影根变换 = 当前 Shape 全局变换 (含左右朝向的镜像翻转)
    _ghost_root.global_transform = shape_node.global_transform

    # 逐个复制可视部件贴图; 不可见/无贴图的部件跳过 (背武器/盾等按需自动取舍)
    var _part_list: Array = [
        body_node, hair_node, armour_node, helmet_node,
        vice_weapon_node, main_weapon_node, b_shield_node,
    ]
    var _part_count: int = 0
    for _part in _part_list:
        if _part == null or not is_instance_valid(_part):
            continue
        if not (_part is Sprite2D):
            continue
        # BUGFIX-燕返残影: 搬 v60x 的 want_visible meta 兜底 —— 合成渲染器接管部件后 visible 被压成 false,
        # 但部件本应可见(want_visible=true); 不读 meta 的话残影会跳过所有部件, 残影整个消失。
        var _part_want_visible: bool = _part.visible
        if _part.has_meta("body_composite_want_visible"):
            _part_want_visible = bool(_part.get_meta("body_composite_want_visible"))
        if _part.has_meta("weapon_batch_want_visible"):
            _part_want_visible = bool(_part.get_meta("weapon_batch_want_visible"))
        if not _part_want_visible or _part.texture == null:
            continue
        var _gp: Sprite2D = Sprite2D.new()
        _gp.texture = _part.texture
        _gp.hframes = _part.hframes
        _gp.vframes = _part.vframes
        _gp.frame = _part.frame
        _gp.flip_h = _part.flip_h
        _gp.flip_v = _part.flip_v
        _gp.centered = _part.centered
        _gp.offset = _part.offset
        _gp.region_enabled = _part.region_enabled
        if _part.region_enabled:
            _gp.region_rect = _part.region_rect
        _gp.position = _part.position
        _gp.rotation = _part.rotation
        _gp.scale = _part.scale
        _gp.modulate = _part.modulate
        _gp.self_modulate = _part.self_modulate  # 部件自身染色 (白发色/铠甲色等, 快照保真)
        _ghost_root.add_child(_gp)
        _part_count += 1

    # 没复制到任何部件 (异常贴图状态) → 直接回收, 不留空节点
    if _part_count == 0:
        _ghost_root.queue_free()
        return

    # 残影整体染色: 淡青蓝半透明; 越早的残影越淡 (头影最实, 尾影最虚)
    var _tint: Color = MOD_DODGE_GHOST_TINT
    _tint.a *= (1.0 - 0.18 * _index)
    _ghost_root.modulate = _tint

    # 消散: 透明度缓降 + 轻微缩小, 到时销毁
    var _tween: Tween = _ghost_root.create_tween()
    _tween.set_parallel(true)
    _tween.tween_property(_ghost_root, "modulate:a", 0.0, MOD_DODGE_GHOST_LIFE)\
        .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    _tween.tween_property(_ghost_root, "scale", _ghost_root.scale * 0.94, MOD_DODGE_GHOST_LIFE)
    _tween.chain().tween_callback(_ghost_root.queue_free)

# ===== MOD: 燕返闪避 — 专属特效 (与居合的紫白刀光/花瓣/星芒完全区分) =====
# 燕返的视觉语言: 淡青蓝 + 弧线风 (居合是 紫/白 + 直线刀光 + 花瓣)

# 瞬身旋风: 起跳点绽开 3 道淡青弧形风旋 (弧线 Line2D, 旋出渐散)
# 弧形风旋与居合的直线星芒/速度线形态完全不同, 一眼可辨
func _spawn_dodge_wind_swirl(_global_pos: Vector2) -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _center: Vector2 = _global_pos - _bs.global_position

    # 3 道弧, 各自起始角度随机错开, 半径/弧长略不同
    for _i in range(3):
        var _base_a: float = randf() * TAU
        var _arc_span: float = deg_to_rad(100.0 + randf() * 60.0)  # 弧长 100°~160°
        var _radius: float = 10.0 + randf() * 4.0
        var _spin: float = 1.5 + randf() * 1.5  # 消散途中继续旋转的方向/速度

        var _arc: Line2D = Line2D.new()
        _arc.width = 2.0
        _arc.default_color = Color(0.55, 0.85, 1.0, 0.85)
        _arc.z_index = 101
        _arc.joint_mode = Line2D.LINE_JOINT_ROUND
        _arc.begin_cap_mode = Line2D.LINE_CAP_ROUND
        _arc.end_cap_mode = Line2D.LINE_CAP_ROUND
        # 沿弧线取 8 个采样点
        var _pts: PackedVector2Array = PackedVector2Array()
        for _j in range(8):
            var _a: float = _base_a + _arc_span * _j / 7.0
            _pts.append(Vector2(cos(_a), sin(_a)) * _radius)
        _arc.points = _pts
        _arc.position = _center
        _bs.add_child(_arc)

        # 旋出渐散: 半径放大 + 自旋 + 渐隐收细
        var _tween: Tween = _arc.create_tween()
        _tween.set_parallel(true)
        _tween.tween_property(_arc, "scale", Vector2(2.6, 2.6), 0.32)\
            .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        _tween.tween_property(_arc, "rotation", _arc.rotation + _spin, 0.32)
        _tween.tween_property(_arc, "modulate:a", 0.0, 0.32).set_ease(Tween.EASE_IN)
        _tween.tween_property(_arc, "width", 0.4, 0.32)
        _tween.chain().tween_callback(_arc.queue_free)

# 瞬身涟漪: 一圈细淡青圆环快速扩散 (起跳点一圈 + 落地一圈)
# 比居合冲击环更细更快更小, 颜色青蓝非紫, 区分度明显
func _spawn_dodge_ripple(_global_pos: Vector2) -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _center: Vector2 = _global_pos - _bs.global_position

    var _ring: Line2D = Line2D.new()
    _ring.width = 1.8
    _ring.default_color = Color(0.60, 0.88, 1.0, 0.70)
    _ring.z_index = 101
    _ring.joint_mode = Line2D.LINE_JOINT_ROUND
    _ring.begin_cap_mode = Line2D.LINE_CAP_ROUND
    _ring.end_cap_mode = Line2D.LINE_CAP_ROUND

    var _pts: PackedVector2Array = PackedVector2Array()
    var _seg: int = 24
    for _i in range(_seg + 1):
        var _a: float = TAU * _i / _seg
        _pts.append(Vector2(cos(_a), sin(_a)) * 7.0)
    _ring.points = _pts
    _ring.position = _center
    _bs.add_child(_ring)

    var _tween: Tween = _ring.create_tween()
    _tween.set_parallel(true)
    _tween.tween_property(_ring, "scale", Vector2(2.2, 2.2), 0.26)\
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    _tween.tween_property(_ring, "modulate:a", 0.0, 0.26).set_ease(Tween.EASE_IN)
    _tween.tween_property(_ring, "width", 0.4, 0.26)
    _tween.chain().tween_callback(_ring.queue_free)

# MOD: 散华太刀 — 三层刀光拖尾
# 外层辉光(宽/低透明) + 中层紫芒 + 白色细芯线, 宽度沿轨迹锥形收窄,
# 透明度沿轨迹渐亮 — 呈"彗尾"式拖尾而非匀粗直线
# MOD: 太刀飞鹰(th_blunt_0008)判定 — 散华太刀的4星弱化版: 仅小居合 + 纯白银刀光
# 按武器uid判定(不依赖GoodsUtils字段白名单, main_weapon_json为完整武器数据, uid必在)
func _mod_is_hawk_tachi() -> bool:
    var _w_json = bs_soldier_prop.main_weapon_json
    return _w_json != null and _w_json.get("uid", "") == "th_blunt_0008"

# MOD: 太刀飞鹰 — 居合刀光调色板 (纯白银主题, 与散华的紫白刀光彻底区分)
# 散华: 紫白刀光+樱粉花瓣 | 飞鹰: 银白刀光+白羽飞羽 — 同机制不同气质
# 取色: 三层刀光[辉光,银芒,芯线] / 冲击环 / 飞羽 / 斩痕 / 星芒 / 斩痕闪光 / 火花
func _mod_iai_palette() -> Dictionary:
    if _mod_is_hawk_tachi():
        return {
            "layers": [
                [Color(0.72, 0.80, 0.94), 0.10, 0.30, 0.48],   # 辉光: 银白
                [Color(0.90, 0.94, 1.00), 0.22, 0.52, 0.82],   # 银芒: 亮银
                [Color(1.00, 1.00, 1.00), 0.55, 0.92, 1.00],   # 芯线: 纯白
            ],
            "ring": Color(0.92, 0.96, 1.00),
            "petals": [
                Color(1.00, 1.00, 1.00, 0.95),
                Color(0.94, 0.96, 1.00, 0.92),
                Color(0.86, 0.91, 1.00, 0.90),
                Color(0.97, 0.98, 1.00, 0.88),
            ],
            "scar": Color(0.90, 0.94, 1.00),
            "glint": Color(0.97, 0.99, 1.00),
            "flash": Color(0.98, 0.99, 1.00),
            "spark": Color(0.95, 0.97, 1.00),
        }
    return {
        "layers": [
            [Color(0.58, 0.40, 0.96), 0.10, 0.30, 0.48],       # 辉光
            [Color(0.80, 0.62, 1.00), 0.22, 0.52, 0.82],       # 紫芒
            [Color(0.99, 0.96, 1.00), 0.55, 0.92, 1.00],       # 芯线
        ],
        "ring": Color(0.92, 0.85, 1.00),
        "petals": [
            Color(1.0, 0.98, 1.0, 0.95),
            Color(0.90, 0.80, 1.0, 0.92),
            Color(1.0, 0.87, 0.95, 0.90),
            Color(0.84, 0.74, 0.98, 0.88),
        ],
        "scar": Color(0.86, 0.76, 1.00),
        "glint": Color(1.00, 0.97, 0.90),
        "flash": Color(1.00, 0.98, 0.95),
        "spark": Color(1.00, 0.90, 0.72),
    }

func _create_iai_trail() -> void:
    # 清理上一次残留
    for _old_layer in mod_iai_layers:
        if is_instance_valid(_old_layer):
            _old_layer.queue_free()
    mod_iai_layers = []

    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _local_pos: Vector2 = global_position - _bs.global_position

    # 三层参数: [宽度, 颜色, 起点透明, 中段透明, 终点透明, z_index] (宽度按大小居合缩放)
    # 大居合: 透明度同步上浮约25% (上限1.0) — 刀光更实更盛, 不再是薄纱
    # MOD: 太刀飞鹰 — 颜色走调色板(银白系); 散华保持紫白系
    var _fx: float = mod_iai_fx_scale
    var _ai: float = 1.25 if mod_iai_is_big else 1.0
    var _pal: Dictionary = _mod_iai_palette()
    var _layer_specs: Array = [
        [26.0 * _fx, _pal["layers"][0][0], _pal["layers"][0][1], _pal["layers"][0][2], _pal["layers"][0][3], 99],   # 辉光
        [11.0 * _fx, _pal["layers"][1][0], _pal["layers"][1][1], _pal["layers"][1][2], _pal["layers"][1][3], 100],  # 银芒/紫芒
        [3.6 * _fx, _pal["layers"][2][0], _pal["layers"][2][1], _pal["layers"][2][2], _pal["layers"][2][3], 101],   # 芯线
    ]

    # 宽度锥形曲线: 起点极细 → 刀锋处最宽
    var _width_curve: Curve = Curve.new()
    _width_curve.add_point(Vector2(0.0, 0.05))
    _width_curve.add_point(Vector2(0.35, 0.55))
    _width_curve.add_point(Vector2(1.0, 1.0))

    for _spec in _layer_specs:
        var _line: Line2D = Line2D.new()
        _line.width = _spec[0]
        _line.default_color = _spec[1]
        _line.z_index = _spec[5]
        _line.joint_mode = Line2D.LINE_JOINT_ROUND
        _line.begin_cap_mode = Line2D.LINE_CAP_ROUND
        _line.end_cap_mode = Line2D.LINE_CAP_ROUND
        _line.width_curve = _width_curve

        # 透明度沿轨迹渐亮 (老刀光淡, 新刀光亮)
        # 注意: add_point插入中点后共3个点(0起/1中/2终), 终点用索引2
        var _grad: Gradient = Gradient.new()
        _grad.set_color(0, Color(_spec[1].r, _spec[1].g, _spec[1].b, minf(_spec[2] * _ai, 1.0)))
        _grad.add_point(0.45, Color(_spec[1].r, _spec[1].g, _spec[1].b, minf(_spec[3] * _ai, 1.0)))
        _grad.set_color(2, Color(_spec[1].r, _spec[1].g, _spec[1].b, minf(_spec[4] * _ai, 1.0)))
        _line.gradient = _grad

        _line.add_point(_local_pos)
        _line.add_point(_local_pos)
        _bs.add_child(_line)
        mod_iai_layers.append(_line)

    _update_iai_trail()

# MOD: 散华太刀 — 刀光轨迹更新 (5点采样 + 微弧)
func _update_iai_trail() -> void:
    if mod_iai_layers.is_empty():
        return

    var _pts: PackedVector2Array = _calc_iai_arc_points()
    if _pts.is_empty():
        return

    for _layer in mod_iai_layers:
        if is_instance_valid(_layer):
            _layer.points = _pts

# MOD: 散华太刀 — 计算刀光弧线采样点 (刀光拖尾与地面斩痕共用)
# 出刀原点 → 当前位置的正弦弧, 起止无偏移、中段最大 — 自然刀轨
func _calc_iai_arc_points() -> PackedVector2Array:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return PackedVector2Array()

    var _bs: Node2D = GlobalNode.battle_scene
    var _o: Vector2 = mod_iai_origin - _bs.global_position
    var _c: Vector2 = global_position - _bs.global_position
    var _vec: Vector2 = _c - _o
    if _vec.length() < 1.0:
        return PackedVector2Array()

    var _perp: Vector2 = _vec.normalized().orthogonal() * mod_iai_bow
    var _pts: PackedVector2Array = PackedVector2Array()
    for _i in range(5):
        var _t: float = _i / 4.0
        _pts.append(_o + _vec * _t + _perp * sin(_t * PI))
    return _pts

# MOD: 散华太刀 — 出刀星芒 (出刀瞬间的刀尖闪光)
func _spawn_iai_glint(_global_pos: Vector2) -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _center: Vector2 = _global_pos - _bs.global_position
    var _base_a: float = mod_iai_dir.angle()

    # 四道星芒: 主芒沿突进方向最长, 其余渐短 — 汇聚成锐利闪光 (长度按大小居合缩放)
    # 大居合: 芒线加粗30%, 闪光更夺目
    var _fx: float = mod_iai_fx_scale
    var _aw: float = 1.3 if mod_iai_is_big else 1.0
    # BUG FIX: 缓存调色板, 避免循环内重复构造 Dictionary
    var _pal_g: Dictionary = _mod_iai_palette()
    var _g_c: Color = _pal_g["glint"]
    var _streaks: Array = [
        [0.0, 26.0 * _fx, 2.2, 0.95, 0.15],
        [PI / 2.0, 11.0 * _fx, 1.6, 0.88, 0.12],
        [PI / 4.0, 8.0 * _fx, 1.3, 0.76, 0.11],
        [PI * 3.0 / 4.0, 7.0 * _fx, 1.3, 0.70, 0.11],
    ]

    for _s in _streaks:
        var _a: float = _base_a + _s[0]
        var _d: Vector2 = Vector2(cos(_a), sin(_a))
        var _glint: Line2D = Line2D.new()
        _glint.width = _s[2] * _aw
        # MOD: 太刀飞鹰 — 星芒冷白(调色板); 散华为暖白
        _glint.default_color = Color(_g_c.r, _g_c.g, _g_c.b, _s[3])
        _glint.z_index = 102
        _glint.add_point(_center - _d * _s[1])
        _glint.add_point(_center + _d * _s[1])
        _bs.add_child(_glint)

        var _tween = _glint.create_tween()
        _tween.set_parallel(true)
        _tween.tween_property(_glint, "modulate:a", 0.0, _s[4])
        _tween.tween_property(_glint, "width", _glint.width * 0.5, _s[4])
        _tween.chain().tween_callback(_glint.queue_free)

# MOD: 散华太刀 — 出刀冲击环 (出刀瞬间以出刀点为心的扩散光环)
# 大居合强化: 双环扩散 — 外环宏大, 内环紧随 — 冲击的层次感与压迫感更足
func _spawn_iai_ring(_global_pos: Vector2) -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _center: Vector2 = _global_pos - _bs.global_position
    _spawn_iai_ring_single(_bs, _center, 13.0, 3.8, 4.5, 0.30, 0.92, 0.0)
    _spawn_iai_ring_single(_bs, _center, 8.0, 3.2, 3.0, 0.26, 0.80, 0.08)

func _spawn_iai_ring_single(_bs: Node2D, _center: Vector2, _radius: float, _end_scale: float, _width: float, _life: float, _alpha: float, _delay: float) -> void:
    var _ring: Line2D = Line2D.new()
    _ring.width = _width
    # MOD: 太刀飞鹰 — 冲击环冷白(调色板); 散华为淡紫
    var _r_c: Color = _mod_iai_palette()["ring"]
    _ring.default_color = Color(_r_c.r, _r_c.g, _r_c.b, _alpha)
    _ring.z_index = 102
    _ring.joint_mode = Line2D.LINE_JOINT_ROUND
    _ring.begin_cap_mode = Line2D.LINE_CAP_ROUND
    _ring.end_cap_mode = Line2D.LINE_CAP_ROUND

    # 32段圆环, 首尾相接
    var _pts: PackedVector2Array = PackedVector2Array()
    var _seg: int = 32
    for _i in range(_seg + 1):
        var _a: float = TAU * _i / _seg
        _pts.append(Vector2(cos(_a), sin(_a)) * _radius)
    _ring.points = _pts
    _ring.position = _center
    _bs.add_child(_ring)

    var _tween = _ring.create_tween()
    if _delay > 0.0:
        # 延迟环: 先隐身等待, 到点瞬间亮起, 再进入扩散淡出
        _ring.modulate.a = 0.0
        _tween.tween_interval(_delay)
        _tween.tween_property(_ring, "modulate:a", 1.0, 0.04)
    _tween.set_parallel(true)
    _tween.tween_property(_ring, "scale", Vector2(_end_scale, _end_scale), _life)\
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    _tween.tween_property(_ring, "modulate:a", 0.0, _life)
    _tween.tween_property(_ring, "width", 0.6, _life)
    _tween.chain().tween_callback(_ring.queue_free)

# MOD: 散华太刀 — 花瓣纷飞 (呼应"散华"之名: 刀光过处花瓣般纷飞四散)
# Polygon2D 细长瓣形, 沿突进路径生成, 旋转飘散渐隐
func _spawn_iai_petals(_global_pos: Vector2, _count: int = 1) -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _perp: Vector2 = mod_iai_dir.orthogonal()

    # 花瓣色板: 近白/淡紫/樱粉/苍紫 — 统一在散华的紫白色域内
    # MOD: 太刀飞鹰 — 飞羽色板(纯白/银白系, 呼应"飞鹰"白羽); 散华保持樱紫系
    var _petal_colors: Array = _mod_iai_palette()["petals"]

    # 花瓣形: 两端尖、中段圆的细长瓣
    var _petal_shape: PackedVector2Array = PackedVector2Array([
        Vector2(0.0, -4.2), Vector2(2.0, -1.6), Vector2(1.3, 1.9),
        Vector2(0.0, 4.2), Vector2(-1.3, 1.9), Vector2(-2.0, -1.6),
    ])

    for _i in range(_count):
        var _petal: Polygon2D = Polygon2D.new()
        _petal.polygon = _petal_shape
        _petal.color = _petal_colors.pick_random()
        _petal.z_index = 103
        _petal.position = _global_pos - _bs.global_position + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
        _petal.rotation = randf() * TAU
        _petal.scale = Vector2.ONE * randf_range(0.7, 1.4)
        _bs.add_child(_petal)

        # 飘散: 向突进反方向带侧向漂移, 伴随自旋缩小与渐隐
        var _drift: Vector2 = -mod_iai_dir * randf_range(16.0, 42.0) + _perp * randf_range(-26.0, 26.0)
        var _spin: float = randf_range(-5.5, 5.5)
        var _life: float = randf_range(0.55, 0.95)

        var _tween = _petal.create_tween()
        _tween.set_parallel(true)
        _tween.tween_property(_petal, "position", _petal.position + _drift, _life)\
            .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        _tween.tween_property(_petal, "rotation", _petal.rotation + _spin, _life)
        _tween.tween_property(_petal, "modulate:a", 0.0, _life).set_ease(Tween.EASE_IN)
        _tween.tween_property(_petal, "scale", _petal.scale * 0.55, _life)
        _tween.chain().tween_callback(_petal.queue_free)

# MOD: 散华太刀 — 速度线 (人物身侧掠过的细白残速线, 强化突进速度感)
func _spawn_iai_speed_lines() -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _perp: Vector2 = mod_iai_dir.orthogonal()
    # 速度线落在人物身后, 带随机侧偏 — 不与刀光拖尾重叠
    var _anchor: Vector2 = global_position - mod_iai_dir * randf_range(8.0, 18.0)\
        + _perp * randf_range(9.0, 22.0) * (1.0 if randf() < 0.5 else -1.0)
    var _len: float = randf_range(14.0, 28.0)

    var _streak: Line2D = Line2D.new()
    _streak.width = randf_range(1.0, 1.8)
    _streak.default_color = Color(1.0, 0.97, 1.0, randf_range(0.30, 0.50))
    _streak.z_index = 98
    _streak.begin_cap_mode = Line2D.LINE_CAP_ROUND
    _streak.end_cap_mode = Line2D.LINE_CAP_ROUND
    var _local: Vector2 = _anchor - _bs.global_position
    _streak.add_point(_local - mod_iai_dir * _len * 0.5)
    _streak.add_point(_local + mod_iai_dir * _len * 0.5)
    _bs.add_child(_streak)

    var _tween = _streak.create_tween()
    _tween.set_parallel(true)
    _tween.tween_property(_streak, "modulate:a", 0.0, 0.14)
    _tween.tween_property(_streak, "width", 0.4, 0.14)
    _tween.chain().tween_callback(_streak.queue_free)

# MOD: 散华太刀 — 地面斩痕 (突进结束后留在原地的浅色刻痕, 缓缓淡去)
func _spawn_iai_ground_scar() -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _pts: PackedVector2Array = _calc_iai_arc_points()
    if _pts.size() < 2:
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _scar: Line2D = Line2D.new()
    # 大居合斩痕: 更粗更亮, 驻留更久 — 一刀过境的痕迹感
    var _is_big_scar: bool = mod_iai_is_big
    # MOD: 太刀飞鹰 — 斩痕冷白(调色板); 散华为淡紫
    var _sc_c: Color = _mod_iai_palette()["scar"]
    _scar.width = (3.0 if _is_big_scar else 1.8) * mod_iai_fx_scale
    _scar.default_color = Color(_sc_c.r, _sc_c.g, _sc_c.b, 0.72 if _is_big_scar else 0.55)
    _scar.z_index = 97
    _scar.joint_mode = Line2D.LINE_JOINT_ROUND
    _scar.begin_cap_mode = Line2D.LINE_CAP_ROUND
    _scar.end_cap_mode = Line2D.LINE_CAP_ROUND
    _scar.points = _pts
    _bs.add_child(_scar)

    var _scar_life: float = 0.85 if _is_big_scar else 0.55
    var _tween = _scar.create_tween()
    _tween.set_parallel(true)
    _tween.tween_property(_scar, "modulate:a", 0.0, _scar_life).set_ease(Tween.EASE_IN)
    _tween.tween_property(_scar, "width", 0.6, _scar_life)
    _tween.chain().tween_callback(_scar.queue_free)

# MOD: 散华太刀 — 收刀闪光 (突进止步一瞬的刀尖收势闪光)
func _spawn_iai_finish_glint(_global_pos: Vector2) -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _center: Vector2 = _global_pos - _bs.global_position
    var _base_a: float = mod_iai_dir.angle()

    # 收势三芒: 沿突进方向的主芒 + 两道侧芒 (长度按大小居合缩放; 大居合芒线加粗)
    var _fx: float = mod_iai_fx_scale
    var _aw: float = 1.3 if mod_iai_is_big else 1.0
    # BUG FIX: 缓存调色板
    var _fg_c: Color = _mod_iai_palette()["glint"]
    var _streaks: Array = [
        [0.0, 16.0 * _fx, 1.8, 0.92, 0.12],
        [PI / 3.0, 7.0 * _fx, 1.2, 0.75, 0.11],
        [-PI / 3.0, 7.0 * _fx, 1.2, 0.75, 0.11],
    ]

    for _s in _streaks:
        var _a: float = _base_a + _s[0]
        var _d: Vector2 = Vector2(cos(_a), sin(_a))
        var _glint: Line2D = Line2D.new()
        _glint.width = _s[2] * _aw
        # MOD: 太刀飞鹰 — 收势星芒冷白(调色板); 散华为暖白
        _glint.default_color = Color(_fg_c.r, _fg_c.g, _fg_c.b, _s[3])
        _glint.z_index = 102
        _glint.add_point(_center - _d * _s[1])
        _glint.add_point(_center + _d * _s[1])
        _bs.add_child(_glint)

        var _tween = _glint.create_tween()
        _tween.set_parallel(true)
        _tween.tween_property(_glint, "modulate:a", 0.0, _s[4])
        _tween.tween_property(_glint, "width", _glint.width * 0.5, _s[4])
        _tween.chain().tween_callback(_glint.queue_free)

# MOD: 散华太刀 — 命中反馈: 斩痕闪光 + 飞溅火花
func _spawn_iai_impact(_global_pos: Vector2) -> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    var _bs: Node2D = GlobalNode.battle_scene
    var _center: Vector2 = _global_pos - _bs.global_position

    # 命中演出随大小居合缩放: 大居合的斩痕更宽更长, 火花更多 (小居合保持原样)
    var _imp: float = 1.45 if mod_iai_is_big else 1.0
    # BUG FIX: 缓存调色板, 避免火花循环内重复构造 Dictionary
    var _pal_i: Dictionary = _mod_iai_palette()
    var _fl_c: Color = _pal_i["flash"]
    var _sp_c: Color = _pal_i["spark"]

    # 斩痕: 与刀向略成角度的白光, 一闪即逝
    var _cut_dir: Vector2 = mod_iai_dir.rotated(0.5)
    var _flash_len: float = 24.0 * _imp
    var _flash: Line2D = Line2D.new()
    _flash.width = 3.4 * _imp
    # MOD: 太刀飞鹰 — 命中斩痕闪光冷白(调色板); 散华为暖白
    _flash.default_color = Color(_fl_c.r, _fl_c.g, _fl_c.b, 0.98)
    _flash.z_index = 102
    _flash.add_point(_center - _cut_dir * _flash_len)
    _flash.add_point(_center + _cut_dir * _flash_len)
    _bs.add_child(_flash)
    var _flash_life: float = 0.18 if mod_iai_is_big else 0.14
    var _flash_tween = _flash.create_tween()
    _flash_tween.set_parallel(true)
    _flash_tween.tween_property(_flash, "modulate:a", 0.0, _flash_life)
    _flash_tween.tween_property(_flash, "width", 1.0, _flash_life)
    _flash_tween.chain().tween_callback(_flash.queue_free)

    # 火花: 刀刃掠过时向两侧斜向飞溅的暖白碎光 (大居合+5簇)
    var _base_a: float = mod_iai_dir.angle()
    for _i in range(8 + (5 if mod_iai_is_big else 0)):
        var _a: float = _base_a + (PI / 2.0 if randf() < 0.5 else -PI / 2.0) + randf_range(-0.7, 0.7)
        var _spd: Vector2 = Vector2(cos(_a), sin(_a))
        var _spark: Line2D = Line2D.new()
        _spark.width = 1.8 * _imp
        # MOD: 太刀飞鹰 — 火花冷白(调色板); 散华为暖金
        _spark.default_color = Color(_sp_c.r, _sp_c.g, _sp_c.b, 0.92)
        _spark.z_index = 102
        var _seg: Vector2 = _spd * randf_range(7.0, 12.0) * _imp
        var _start: Vector2 = _center + _spd * 4.0
        _spark.add_point(_start)
        _spark.add_point(_start + _seg)
        _bs.add_child(_spark)

        var _spark_life: float = 0.30 if mod_iai_is_big else 0.24
        var _spark_tween = _spark.create_tween()
        _spark_tween.set_parallel(true)
        _spark_tween.tween_property(
            _spark, "position", _spark.position + _spd * randf_range(20.0, 36.0) * _imp, _spark_life
        ).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        _spark_tween.tween_property(_spark, "modulate:a", 0.0, _spark_life)
        _spark_tween.tween_property(_spark, "width", 0.5, _spark_life)
        _spark_tween.chain().tween_callback(_spark.queue_free)

func launch():
    if check_enemy_die():


        var success = search_enemy()
        if not success:
            return


    var _flag = handle_check_allow_attack()
    if not _flag:
        change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
        return

    # MOD: 直线射击武器(床弩)使用光线即时命中，不发射弹丸，无散布误差
    if bs_soldier_prop.main_weapon_json != null and bs_soldier_prop.main_weapon_json.get("straight_shot", false):
        call_deferred("_straight_beam_attack")
        return

    # MOD: 障碍物(城墙/箭塔/尖刺)直接调用attack()，不发射flyer
    # 因为士兵可能穿透尖刺站在其中心，flyer起点终点重合无法检测碰撞
    if is_instance_valid(attack_target) and attack_target.has_meta("is_wooden_wall"):
        attack()
        return

    call_deferred("_launch_flyer")

func get_hurt_box_position() -> Vector2:
    return hurt_box_node.global_position




func firearm_shoot() -> void :
    if check_enemy_die():




        return


    var _flag = handle_check_allow_attack()
    if not _flag:
        change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
        return

    bs_soldier_prop.plus_shot_count(-1)


    var _misfire_ratio: float = bs_soldier_prop.misfire_ratio


    if CommonUtils.prob_true(_misfire_ratio):

        _play_misfire_sfx()
        _effect_add(BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.MISFIRE, change_weapon_tag_root_node)
        GlobalNode.battle_scene.create_misfire_effect(
            global_position, 
            body_direction == CommonConstants.DIRECTION_ENUM.LEFT
        )
        return

    var _target_position: Vector2
    if is_instance_valid(attack_target) and attack_target.has_meta("is_wooden_wall"):
        _target_position = attack_target.global_position
    elif is_instance_valid(attack_target):
        _target_position = attack_target.get_hurt_box_position()
    else:
        return


    var _blocker_node = _handle_firearm_shoot_blocker(
        _target_position.x > global_position.x
    )

    if CommonUtils.is_not_null(_blocker_node):
        var _start_position = _get_firearm_shoot_position()
        var _x: float = _blocker_node.global_position.x
        _target_position = Vector2(
            _x, 
            lerp(
                _start_position.y, _target_position.y, 
                (_x - _start_position.x) / (_target_position.x - _start_position.x)
            )
        )

    _play_firearm_shoot_sfx()


    _bullet_trajectory_effect(global_position, _target_position)

    if CommonUtils.is_not_null(_blocker_node):

        if _blocker_node is LShieldPlace:
            _blocker_node.hurt(get_atk())


        return


    # MOD: 火枪命中障碍物时，路由到对应的伤害函数（障碍物没有hurt方法）
    if is_instance_valid(attack_target) and attack_target.has_meta("is_wooden_wall"):
        var _atk = get_atk() * GlobalNode._mod_get_facility_damage_mult(self)
        if attack_target.has_meta("is_arrow_tower"):
            var _tidx: int = attack_target.get_meta("tower_idx", -1)
            if _tidx >= 0 and GlobalNode._mod_tower_hps[_tidx] > 0:
                GlobalNode._mod_damage_arrow_tower(_tidx, _atk)
        elif attack_target.has_meta("is_small_wooden_wall"):
            var _sidx: int = attack_target.get_meta("small_wall_idx", -1)
            if _sidx >= 0 and GlobalNode._mod_small_wall_hps[_sidx] > 0:
                GlobalNode._mod_damage_small_wall_by_arrow(_sidx, _atk)
        else:
            if GlobalNode._mod_is_wooden_wall_alive():
                GlobalNode._mod_damage_wooden_wall_by_arrow(_atk)
        return


    var _distance: int = global_position.distance_to(attack_target.global_position)
    bs_soldier_prop.update_hit_ratio_by_min_max(_distance)

    attack_target.hurt(
        get_atk(), bs_soldier_prop.get_attack_type(), 
        self, 
        attack_target.global_position - self.global_position, 
        bs_soldier_prop.weapon_special_attr_dic
    )

func handle_firearm_trajectory_detect_area() -> void :
    if check_enemy_die():
        var success = search_enemy()
        if not success:
            return

    var _traj_target: Vector2
    if is_instance_valid(attack_target) and attack_target.has_meta("is_wooden_wall"):
        _traj_target = attack_target.global_position
    else:
        _traj_target = attack_target.get_hurt_box_position()
    _ensure_firearm_trajectory_detect_tool().set_detect_area(
        _get_firearm_shoot_position(), 
        _traj_target, 
        body_direction == CommonConstants.DIRECTION_ENUM.LEFT
    )

func check_enemy_die() -> bool:
    if not is_instance_valid(attack_target):
        return true
    if attack_target is BSSoldier:
        var target: BSSoldier = attack_target
        return target.living_status != BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE
    return SoldierUtils.is_not_living_by_soldier_node(attack_target)


func handle_check_allow_attack() -> bool:
    if check_enemy_die():


        handle_search_enemy()
        return false

    # 木质城墙/障碍物：检查距离
    if attack_target != null and is_instance_valid(attack_target) and attack_target.has_meta("is_wooden_wall"):
        # MOD: 箭塔、小城墙用中心距离判定
        if attack_target.has_meta("is_arrow_tower") or attack_target.has_meta("is_small_wooden_wall"):
            var _obs_dist: float = global_position.distance_to(attack_target.global_position)
            if _obs_dist < get_attack_range():
                return true
            elif _obs_dist < get_want_attack_range():
                change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY)
                return false
            else:
                if not is_allow_mobile_shooting():
                    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
                return false
        # 大木质城墙：检查到墙面的距离而非中心（墙宽200，中心距离100）
        var _wx: float = attack_target.global_position.x
        var _dist_to_surface: float = abs(global_position.x - _wx) - 100.0
        if _dist_to_surface < get_attack_range():
            return true
        elif _dist_to_surface < get_want_attack_range():
            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY)
            return false
        else:
            if not is_allow_mobile_shooting():
                change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
            return false

    if CommonUtils.in_scope(self, attack_target, get_attack_range()):
        return true
    elif CommonUtils.not_in_scope(self, attack_target, get_attack_range())\
and CommonUtils.in_scope(self, attack_target, get_want_attack_range()):

        change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY)
        return false
    else:

        if not is_allow_mobile_shooting():
            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)

        return false



func handle_check_allow_attack_and_maybe_remote_to_close_in():

    if not bs_soldier_prop.check_shot_count_enough():

        prepare_action = BSSoldierConstants.PREPARE_ACTION_ENUM.MAIN_WEAPON_BREAK
        change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.PREPARE)
        return

    var _flag = handle_check_allow_attack()
    if _flag:

        if not is_mobile_shooting_action\
and CommonUtils.in_scope(self, attack_target, BSSoldierConfig.CHANGE_CLOSE_IN_WEAPON_DISTANCE):

            _maybe_change_weapon_remote_to_close_in()

func hurt(
    _damage, _attack_type_enum, 


    _origin_soldier_node: BSSoldier, 
    _attack_vector: Vector2, 

    _weapon_special_attr_dic = null, 

    _is_lance_or_set_pike: = false, 

    _is_ignore_block: = false
):

    # 崩溃防护(玩家反馈的打架闪退根源): 攻击者已失效(如池化箭矢被回收后的
    # 残留命中回调传入null攻击者)时直接丢弃本次伤害, 避免下方
    # _origin_soldier_node.bs_group / .get_groups() 触发空指针异常弹窗
    if _origin_soldier_node == null or not is_instance_valid(_origin_soldier_node):
        return

    _damage *= SoldierUtils.get_morale_damage_ratio(_origin_soldier_node.bs_group)

    # MOD: 村庄驻卫队对非玩家队伍造成145%伤害（玩家队伍不受此加成）
    if GlobalNode._mod_village_guard_active and _origin_soldier_node.is_in_group("bs_enemy") and not self.is_in_group("bs_player"):
        _damage = int(ceil(_damage * 1.45))

    var _origin_bs_soldier_prop = _origin_soldier_node.bs_soldier_prop
    if SoldierUtils.is_not_living_by_soldier_node(self):
        return

    # MOD: BOSS阶段转换期间无敌
    if mod_boss_invulnerable:
        return

    # MOD: BOSS三阶段 — 50%概率无视攻击
    if simple_json.has("uid") and simple_json.uid == "mod_boss_conquest_knight" and mod_boss_phase == 3:
        if CommonUtils.prob_true(0.5):
            if GlobalPlayerConfig.is_show_damage_text and counter % BattleSceneConfig.SHOW_DAMAGE_LABEL_WEIGHT == 0:
                call_deferred("_show_damage_label_miss")
            return

    if CommonUtils.prob_true(1 - _origin_bs_soldier_prop.hit_ratio):
        if GlobalPlayerConfig.is_show_damage_text and counter % BattleSceneConfig.SHOW_DAMAGE_LABEL_WEIGHT == 0:
            call_deferred("_show_damage_label_miss")

        return

    # MOD: 燕返闪避 — 江的被击闪避 (攻击确已命中她时, 50%概率侧身瞬移躲开这一刀)
    # 闪避成功: 本次攻击完全落空(显示MISS, 不受伤不击退不触发受击状态) + 位移到攻击侧翼
    if _damage > 0 and _mod_swallow_dodge_try(_origin_soldier_node, _attack_vector):
        if GlobalPlayerConfig.is_show_damage_text and counter % BattleSceneConfig.SHOW_DAMAGE_LABEL_WEIGHT == 0:
            call_deferred("_show_damage_label_miss")
        return



    if _origin_bs_soldier_prop.knock_back > 0 and SoldierUtils.is_infantry(self.bs_soldier_prop):
        be_knock_back(_attack_vector.normalized() * _origin_bs_soldier_prop.knock_back * BSSoldierConfig.WEAPON_KNOCK_BACK_MULT)


    var _is_back_attack = false
    var _attack_direction = CommonConstants.DIRECTION_ENUM.RIGHT
    if _attack_vector.x < 0:
        _attack_direction = CommonConstants.DIRECTION_ENUM.LEFT

    if _attack_direction == move_direction:
        _is_back_attack = true


    var _shield_damage_ratio: float = CommonUtils.get_value(_weapon_special_attr_dic, "shield_pierce", 1.0)

    var _is_block = false

    if not _is_back_attack and not _is_ignore_block and bs_soldier_prop.block_prob > 0 and CommonUtils.prob_true(bs_soldier_prop.block_prob):

        var _shield_damage: = int(_damage * _shield_damage_ratio)
        if CommonUtils.prob_true(CommonUtils.get_value(_weapon_special_attr_dic, "shield_break_ratio", 0.0)):
            _shield_damage = 100000


        var _is_break = bs_soldier_prop.vice_hurt_and_check_is_break(_shield_damage)
        if _is_break:

            call_deferred("_body_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.DEF_BREAK)

            bs_soldier_prop.delete_vice_weapon()
            _init_weapon_skin()
        else:

            if _shield_damage_ratio > 1.0:
                call_deferred("_body_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.SHIELD_PIERCE)
            else:
                call_deferred("_body_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.DEF)


        _is_block = true


    if _is_back_attack and not _is_ignore_block and bs_soldier_prop.b_block_prob > 0 and CommonUtils.prob_true(bs_soldier_prop.b_block_prob):

        var _shield_damage: = int(_damage * _shield_damage_ratio)
        if CommonUtils.prob_true(CommonUtils.get_value(_weapon_special_attr_dic, "shield_break_ratio", 0.0)):
            _shield_damage = 100000


        var _is_break = bs_soldier_prop.b_vice_hurt_and_check_is_break(_shield_damage)
        if _is_break:

            call_deferred("_body_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.DEF_BREAK)

            bs_soldier_prop.delete_b_vice_weapon()
            _init_weapon_skin()
        else:

            if _shield_damage_ratio > 1.0:
                call_deferred("_body_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.SHIELD_PIERCE)
            else:
                call_deferred("_body_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.DEF)


        _is_block = true


    if _weapon_special_attr_dic == null:
        _weapon_special_attr_dic = {}









    if _is_block:
        _damage = 0











    var _is_crit = false
    if CommonUtils.prob_true(_origin_bs_soldier_prop.crit_prob):
        _damage *= _origin_bs_soldier_prop.crit_atk_ratio
        _is_crit = true

    var _pre_hp: = hp


    if _damage > 0:

        var _damage_addition_ratio = 0
        if _is_back_attack:
            _damage_addition_ratio = BSSoldierConfig.BACK_ATTACK_ADDITION_RATIO


        if _weapon_special_attr_dic.has("attack_bonus_cavalvy") and SoldierUtils.is_cavalry(bs_soldier_prop):
            _damage_addition_ratio += _weapon_special_attr_dic.attack_bonus_cavalvy


        if _origin_bs_soldier_prop.melee_damage_to_stunned_target_plus > 0\
and get_action_status() == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.STUN\
and _attack_type_enum == WeaponTypeConstants.ATTACK_TYPE_ENUM.CLOSE_IN:
            _damage_addition_ratio += _origin_bs_soldier_prop.melee_damage_to_stunned_target_plus

        var _def = bs_soldier_prop.def

        if _is_crit:
            _def = bs_soldier_prop.crit_def


        if _weapon_special_attr_dic.has("ignore_def"):
            _def -= _weapon_special_attr_dic.ignore_def
            if _def < 0:
                _def = 0

        # MOD: 恐惧系统 — 恐惧武器根据目标恐惧值的2.5倍无视护甲
        if _weapon_special_attr_dic.has("mod_fear_weapon") and mod_fear_value > 0:
            _def -= int(mod_fear_value * 2.5)
            if _def < 0:
                _def = 0

        _damage = SoldierUtils.get_damage(_damage, _def)

        # MOD: 军神威压 — 江的乱军减伤被动 (人物加强, 不碰武器数值)
        # 死因对症: 居合突进必然送她进敌阵中心, 被多人锁定围攻是机制必然;
        # 纯加血治标不治本, 故改为"围攻者越多, 每刀伤害越低":
        #   围攻人数(enemy_attack_intent_count, 含近战/远程全部锁定者)
        #   ≤1 人: 无减免 — 单挑与小规模接敌完全不变, 决斗平衡不受影响
        #   2 人: 减免12%; 每多1名围攻者再+12%; 上限48% (5人及以上)
        # 与护甲乘法叠加: 护甲42.5% + 威压48% ≈ 被围时实际减伤70%,
        # 8人围殴的每秒掉血从1000+降到300左右, 居合清场速度终于追得上掉血
        # 触发对象仅限江(mod_lord_hero_0002), 无论她在领主队/玩家队/敌方
        # 士兵死亡与逃跑时攻击意图计数会正确回收, 围攻人数实时准确
        if _damage > 0 and enemy_attack_intent_count > 1\
        and simple_json.has("uid") and simple_json.uid == "mod_lord_hero_0002":
            var _mod_pressure_ratio: float = min(float(enemy_attack_intent_count - 1) * 0.12, 0.48)
            _damage = int(_damage * (1.0 - _mod_pressure_ratio))


        if _attack_type_enum == WeaponTypeConstants.ATTACK_TYPE_ENUM.REMOTE and bs_soldier_prop.remote_hurt_plus != 0.0:
            var _ratio: float = 1 + bs_soldier_prop.remote_hurt_plus
            if _ratio < 0:
                _ratio = 0
            _damage = int(_damage * _ratio)


        if _is_lance_or_set_pike and bs_soldier_prop.cavalry_charge_damage_plus > 0:
            _damage = int(_damage * (1 + bs_soldier_prop.cavalry_charge_damage_plus))
            _damage_addition_ratio = _damage_addition_ratio * (1 + bs_soldier_prop.cavalry_charge_damage_plus)

        hp -= _damage
        var _addition_damage = null
        if _damage_addition_ratio > 0:
            _addition_damage = int(_damage * _damage_addition_ratio)
            hp -= _addition_damage

        # MOD: 嗜血 — 攻击者近战命中并造成伤害后, 吸取基础力量的一部分回复自身
        if _damage > 0 and _attack_type_enum == WeaponTypeConstants.ATTACK_TYPE_ENUM.CLOSE_IN:
            if _origin_soldier_node.bs_soldier_prop.skill_special_vampire > 0:
                _origin_soldier_node._mod_apply_vampire_lifesteal()

        if GlobalPlayerConfig.is_show_damage_text:
            call_deferred("_show_damage_label", _damage, _is_crit, _addition_damage)


        var _effect_name = BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.HURT
        if _attack_type_enum == WeaponTypeConstants.ATTACK_TYPE_ENUM.REMOTE:
            _effect_name = BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.BOW_HURT

        call_deferred("_body_effect_add", _effect_name)

        if bs_soldier_avatar_tag_instance != null:
            bs_soldier_avatar_tag_instance.update_progress(bs_soldier_prop.hp_max, hp)

            hurt_sign.emit()


        call_deferred("_update_injured_effect")

    if _is_lance_or_set_pike:

        call_deferred("_body_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.LANCE_ATTACK)

    if hp > 0:

        # MOD: 恐惧系统 — 恐惧武器造成伤害时叠加恐惧值（必须在眩晕return之前执行）
        # 四件防具各占25% + 锤(恐惧武器)占25% = 125%伤害的恐惧值
        if _damage > 0 and _weapon_special_attr_dic.has("mod_fear_weapon") and CommonUtils.is_not_null(_origin_soldier_node) and is_instance_valid(_origin_soldier_node):
            var _fear_count = _mod_count_fear_equipment(_origin_soldier_node)
            # 锤本身也算1件恐惧装备
            _fear_count += 1
            if _fear_count > 0:
                var _fear_add = float(_damage) * float(_fear_count) / MOD_FEAR_SET_DAMAGE_DIVISOR
                mod_fear_value += _fear_add

        # MOD: 散华太刀 — 居合眩晕规则 (武器削弱):
        #   大居合 → 必定眩晕; 小居合 → 仅当本次斩击打出暴击时才眩晕
        # 判定依据攻击者的居合状态: 突进中按当次大小居合取规则;
        # 持居合武器但未突进(贴边退化普通直击)按小居合规则(仅暴击眩晕)
        var _mod_iai_stun_mode: int = 0
        if CommonUtils.is_not_null(_origin_soldier_node) and is_instance_valid(_origin_soldier_node)\
        and _origin_soldier_node.bs_soldier_prop.weapon_special_attr_dic.has("iai_cut"):
            if _origin_soldier_node.mod_iai_dashing:
                _mod_iai_stun_mode = 1 if _origin_soldier_node.mod_iai_is_big else 2
            else:
                _mod_iai_stun_mode = 2
        var _mod_iai_stun_ok: bool = true
        if _mod_iai_stun_mode == 2:
            _mod_iai_stun_ok = _is_crit

        if _mod_iai_stun_ok\
        and (_mod_iai_stun_mode == 1 or CommonUtils.prob_true(_origin_bs_soldier_prop.stun_prop)):
            stun_counter = _origin_bs_soldier_prop.stun_second * 60
            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.STUN)
            # MOD: 眩晕结束后施加速度减慢效果
            var _slow_ratio = CommonUtils.get_value(_weapon_special_attr_dic, "post_stun_slow_ratio", 0.0)
            var _slow_seconds = CommonUtils.get_value(_weapon_special_attr_dic, "post_stun_slow_seconds", 0.0)
            if _slow_ratio > 0.0 and _slow_seconds > 0.0:
                post_stun_slow_ratio = _slow_ratio
                post_stun_slow_counter = int((_origin_bs_soldier_prop.stun_second + _slow_seconds) * 60)
            return


        if _attack_type_enum == WeaponTypeConstants.ATTACK_TYPE_ENUM.CLOSE_IN\
\
and status_machine_node.get_action_status() != BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE:
            if _origin_soldier_node != null and SoldierUtils.is_living_by_soldier_node(_origin_soldier_node):
                var is_change_to_colse_in: = _maybe_change_weapon_remote_to_close_in()
                if is_change_to_colse_in:
                    self._set_attack_target(_origin_soldier_node)


        if _damage > 0:
            _handle_maybe_apply_panic_buff(_origin_soldier_node, _attack_type_enum)

            custom_maybe_injured_chat(hp, _pre_hp, bs_soldier_prop.hp_max)

            if CommonUtils.prob_true(_origin_soldier_node.bs_soldier_prop.armor_pen_5_seconds_rate):
                var _prop_config: Dictionary = GoodsUtils.get_prop_config("armor_pen_5_seconds_rate")
                _add_buff(_prop_config.buff_type_enum, _prop_config.buff_props)

    else:

        # MOD: BOSS阶段转换 — 一/二/三阶段死亡后进入下一阶段
        if simple_json.has("uid") and simple_json.uid == "mod_boss_conquest_knight" and mod_boss_phase < 4:
            mod_boss_phase += 1
            mod_boss_invulnerable = true
            _mod_boss_phase_transition()
            return

        # MOD: BOSS四阶段最终死亡 — 延迟5秒后真正死亡, 期间不结束战斗
        if simple_json.has("uid") and simple_json.uid == "mod_boss_conquest_knight" and mod_boss_phase >= 4 and not mod_boss_final_death_triggered:
            mod_boss_final_death_triggered = true
            mod_boss_invulnerable = true
            hp = 1  # 临时保持存活, 防止其他逻辑判定死亡
            # 记录击杀者, 供延迟后emit_die_sign使用
            if CommonUtils.is_not_null(_origin_soldier_node):
                murderer_bgroup = _origin_bs_soldier_prop.bs_group
            _set_attack_target(null)
            # 模拟死亡: 让敌方AI认为BOSS已死
            living_status = BSSoldierConstants.LIVING_STATUS_ENUM.DEATH
            _clear_enemy_targets()
            collision_shape_2d_node.set_deferred("disabled", true)
            hurt_box_node.set_deferred("monitoring", false)
            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
            print("[Mod] BOSS征伐骑士四阶段死亡, 5秒后真正死亡")
            var _death_tween = get_tree().create_tween()
            _death_tween.tween_property(self, "modulate:a", 0.0, 0.5)
            _death_tween.tween_interval(4.5)
            _death_tween.tween_callback(_mod_boss_final_death)
            return

        if CommonUtils.is_not_null(_origin_soldier_node):
            _origin_soldier_node.kill_soldier_hook(_weapon_special_attr_dic)

        custom_die_chat()

        self.hp = 0

        # MOD: 征伐骑士队伍兵种 — 不掉装备, 不可俘虏
        if SoldierUtils.is_conquest_knight_soldier(simple_json):
            equipment_capture_prob = 0.0
        else:
            equipment_capture_prob = _origin_bs_soldier_prop.capture_prob

        murderer_bgroup = _origin_bs_soldier_prop.bs_group
        change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIEING)

        # MOD: 恐惧系统 — 只有被恐惧武器击杀时才对全队加50恐惧值
        if _weapon_special_attr_dic != null and _weapon_special_attr_dic.has("mod_fear_weapon"):
            _mod_add_fear_to_team(MOD_FEAR_SET_KILL_FEAR_ADD)


        if SoldierUtils.is_hero_or_leader2(self) and CommonUtils.is_not_null(_origin_soldier_node):
            var _hero_name = ""
            if is_hero() and is_leader():

                _hero_name = get_soldier_name()

            _origin_soldier_node.custom_kill_hero_chat(_hero_name)

func get_soldier_name() -> String:
    return bs_soldier_prop.name




































































































































































































func close_collision(_close_self_collision: = true):

    if _close_self_collision:
        collision_shape_2d_node.set_deferred("disabled", true)

    _ray_launch = false
    _close_horse_collision_area_check()

func close_collision_shallow():
    self.set_deferred("collision_mask", 0)

func open_collision_shallow():
    self.set_deferred("collision_mask", origin_collision_mask)


func stop_service():
    _handle_die_water()

    # RND-B: 停摆时从人群分离物理索引里摘除
    SOLDIER_CROWD_PHYSICS.notify_soldier_stopped(self)

    hurt_box_node.set_deferred("monitoring", false)
    # 冲锋接触的物理信号内可能结算死亡，与外层碰撞体一起延后禁用。
    hurt_box_node.get_node("CollisionShape2D").set_deferred("disabled", true)
    collision_shape_2d_node.set_deferred("disabled", true)






    status_machine_node.set_physics_process(false)
    wait_effect_node.hide()
    wait_effect_animation_node.stop()
    if target_line_node != null:
        target_line_node.stop()
    _flee_time_left = -1.0

    # RND-B: 尸体登记保持 6.0 时机（stop_service 进入 DIE 那一帧登记）
    _register_corpse_cleanup()

    # 性能优化(尸体停摆): 终态士兵(阵亡尸体/逃跑成功者)把自身 _physics_process
    # 一并停掉, 省掉每帧计数/逃跑判定/LOD距离检查的空转开销。
    # 死亡动画由动画节点独立推进, 不依赖本回调, 停摆后照常播完;
    # 死亡信号/清单移除在DIEING阶段已完成, 碰撞与受击盒上方刚关闭,
    # BOSS复活走"IDLE伪装死亡"不进本函数, 均不受影响
    set_physics_process(false)

func stop_animation():
    action_animation_node.stop()


# RND-B: 搬运 6.0x 尸体登记 —— 仅阵亡/重伤终态才交给清理器淡出
func _register_corpse_cleanup()-> void:
    if living_status != BSSoldierConstants.LIVING_STATUS_ENUM.DEATH \
    and living_status != BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY:
        return
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return
    var _cleaner = GlobalNode.battle_scene.get_node_or_null("SoldierCorpseCleaner")
    if _cleaner != null:
        _cleaner.add_corpse(self)

# RND-B: 搬运 6.0x 尸体可视摘除 —— 淡出完成后把各可视子节点从树上摘下
# 5.0 基底无 animation_root_node / sound_root_node 的 @onready 变量，改用 get_node_or_null 兜底
func remove_corpse_visual()-> void:
    var _detach_nodes: Array = [
        shape_node,
        shape_bottom_node,
        back_shape_node,
        hero_tag_node,
        get_node_or_null("Animation"),
        body_effect_root_node,
        buff_icon_root_node,
        infantry_water_effect_node,
        cavalry_water_effect_node,
        target_line_node,
        chat_root_node,
        change_weapon_tag_root_node,
        damage_root_node,
        get_node_or_null("SoundRoot"),
        hurt_box_node,
        collision_shape_2d_node,
    ]
    for _node in _detach_nodes:
        _detach_node_from_tree(_node)

# RND-B: 摘下的节点统一缓存，在 _exit_tree 释放（同 6.0x）
var _light_detached_node_list: Array = []

func _exit_tree():

    for _node in _light_detached_node_list:
        if is_instance_valid(_node):
            _node.free()
    _light_detached_node_list.clear()

# RND-B: 摘节点但不立即释放，避免淡出回调途中被 free
func _detach_node_from_tree(_node: Node)-> void:
    if _node == null:
        return
    var _parent: Node = _node.get_parent()
    if _parent != null:
        _parent.remove_child(_node)
        _light_detached_node_list.append(_node)

func search_enemy():

    # MOD: 守卫范围限制 - 远程兵在守卫范围外时不搜索敌人
    if guard_rect.has_area() and not guard_rect.has_point(global_position) and bs_soldier_prop.is_use_remote_weapon:
        return false

    if GlobalNode.battle_scene.scene_mode == BattleConstants.BATTLE_SCENE_MODE_ENUM.FORMATION_MODE:
        return false

    # 玩家方士兵优先攻击木质城墙
    if (is_in_group("bs_player") or is_in_group("bs_teammate")) and GlobalNode._mod_is_wooden_wall_alive():
        var _wall_target: StaticBody2D = GlobalNode._mod_get_wooden_wall_target_node()
        if _wall_target != null:
            var _wall_pos: Vector2 = _wall_target.global_position
            var _dist_to_surface: float = abs(global_position.x - _wall_pos.x) - 100.0
            if _dist_to_surface < get_want_attack_range() or global_position.distance_to(_wall_pos) < get_want_attack_range():
                _set_attack_target(_wall_target)
                return true

    var _enemy_node = _physics_shape_search(0 if is_charge else get_want_attack_range())
    # MOD: 障碍物过滤 — 箭塔和小城墙不自动攻击（需移动攻击选中），大城墙由上方逻辑处理
    if _enemy_node != null and is_instance_valid(_enemy_node) and _enemy_node.has_meta("is_wooden_wall"):
        if _enemy_node.has_meta("is_arrow_tower") or _enemy_node.has_meta("is_small_wooden_wall"):
            _enemy_node = null
    _set_attack_target(_enemy_node)

    if _enemy_node == null:
        return false
    else:
        return true

func get_move_speed():
    var _speed = bs_soldier_prop.move_speed
    # MOD: 眩晕后的速度减慢效果（眩晕期间不减速，因为眩晕本身已阻止移动）
    if post_stun_slow_counter > 0 and stun_counter <= 0:
        _speed = _speed * (1.0 - post_stun_slow_ratio)
    return _speed

func get_atk():
    return bs_soldier_prop.atk

# MOD: 嗜血 — 近战命中造成伤害后, 吸取基础力量×2%×技能等级的生命回复自身(与武器无关)
func _mod_apply_vampire_lifesteal() -> void:
    # 已阵亡(hp<=0)不吸血, 防止互杀同帧结算时把死亡单位回血拉活
    if hp <= 0:
        return
    var _heal: int = SoldierUtils.get_vampire_lifesteal_by_strength(bs_soldier_prop)
    if _heal <= 0:
        return
    # MOD: 满血时无血可吸, 仅显示飘字提示触发(不加血)
    if hp >= bs_soldier_prop.hp_max:
        call_deferred("_show_heal_label", _heal)
        return
    hp = min(hp + _heal, bs_soldier_prop.hp_max)
    if bs_soldier_avatar_tag_instance != null:
        bs_soldier_avatar_tag_instance.update_progress(bs_soldier_prop.hp_max, hp)
    # MOD: 回血特效 — 绿色+N 飘字
    call_deferred("_show_heal_label", _heal)

# MOD: 撕咬 — 触发锁定撕咬 (整个人贴到目标身侧, 停掉移动与状态机, 位置由撕咬逻辑接管)
func _mod_start_savage_bite() -> void:
    mod_bite_target = attack_target
    mod_bite_active = true
    mod_bite_counter = 0
    # 贴身位: 保持当前相对方位, 咬住目标的这一侧
    var _dir: Vector2 = (global_position - mod_bite_target.global_position).normalized()
    if _dir == Vector2.ZERO:
        _dir = Vector2.LEFT
    mod_bite_offset = _dir * MOD_BITE_STICK_DIST
    # 清掉玩家预留的移动目标, 停止移动, 停止状态机 — 撕咬期间不可被普通走位/攻击打断
    empty_move_target()
    stop_move()
    status_machine_node.stop()
    # 咬住的第一口立即结算 (咬的动画帧回调被 attack() 的撕咬 guard 挡住, 不产生普通伤害)
    _mod_do_one_bite()

# MOD: 撕咬 — 撕咬期间每帧处理: 贴身跟随 + 解除判定 + 定时咬
func _mod_bite_process() -> void:
    # 自己死亡/重伤失去战斗能力 → 松口
    if not SoldierUtils.is_living(living_status):
        _mod_end_savage_bite()
        return
    # 被眩晕 → 硬直挣脱撕咬
    if stun_counter > 0:
        _mod_end_savage_bite()
        return
    # 目标失效/死亡 → 咬死 (或被队友抢杀) 自然松口
    if mod_bite_target == null or not is_instance_valid(mod_bite_target)\
    or not SoldierUtils.is_living_by_soldier_node(mod_bite_target):
        _mod_end_savage_bite()
        return
    # 贴身跟随: 每帧把自己钉在目标身侧 (目标是骑兵也甩不掉)
    # 目标贴墙导致贴身位出地图时, 直接叠在目标身上
    var _stick_pos: Vector2 = mod_bite_target.global_position + mod_bite_offset
    if GlobalNode.battle_scene.check_out_map_edge(_stick_pos):
        _stick_pos = mod_bite_target.global_position
    global_position = _stick_pos
    velocity = Vector2.ZERO
    # 咬住的人不可被击退 (獠牙咬死不松, 击退向量直接清零)
    knock_back_vector = Vector2.ZERO
    # 面向目标
    update_direction2(mod_bite_target.global_position - global_position)
    # 定时咬
    mod_bite_counter += 1
    if mod_bite_counter >= MOD_BITE_INTERVAL_FRAMES:
        mod_bite_counter = 0
        _mod_do_one_bite()

# MOD: 撕咬 — 咬一口: 力量×2.5近战伤害(受防御与格挡减免), 实际咬掉的血全额回复自身
func _mod_do_one_bite() -> void:
    if mod_bite_target == null or not is_instance_valid(mod_bite_target):
        _mod_end_savage_bite()
        return
    # 咬的动作演出 (播攻击动画 + 音效)
    play_attack_animation(get_attack_animation_name_enum())
    _play_attack_sfx()
    # 普通近战伤害: 基础力量 × 2.5, 受防御与格挡减免
    var _bite_damage: int = int(bs_soldier_prop.base_strength * 2.5)
    if _bite_damage <= 0:
        return
    var _pre_hp: int = mod_bite_target.hp
    mod_bite_target.hurt(
        _bite_damage, bs_soldier_prop.get_attack_type(), 
        self, 
        mod_bite_target.global_position - global_position, 
        {}, 
        false, 
        false
    )
    # 全额吸血: 实际咬掉的血全部回复自身 (hurt 内可能因未命中/减伤少扣血, 按实际扣血回)
    var _real_damage: int = _pre_hp - mod_bite_target.hp
    if _real_damage > 0 and hp > 0:
        # MOD: 满血时无血可吸, 仅飘字提示(不加血)
        if hp < bs_soldier_prop.hp_max:
            hp = min(hp + _real_damage, bs_soldier_prop.hp_max)
            if bs_soldier_avatar_tag_instance != null:
                bs_soldier_avatar_tag_instance.update_progress(bs_soldier_prop.hp_max, hp)
        # MOD: 回血特效 — 绿色+N 飘字
        call_deferred("_show_heal_label", _real_damage)

# MOD: 撕咬 — 解除撕咬: 恢复状态机
# - 被眩晕解除: 不切状态 (hurt 里已把 current 切到 STUN, start 后眩晕计时正常跑, 不可吞掉)
# - 自己死亡/重伤解除: 不切状态 (死亡/重伤流程会自行接管, 死人不可回 IDLE)
# - 其他解除: 回 IDLE 重新决策
func _mod_end_savage_bite() -> void:
    if not mod_bite_active:
        return
    mod_bite_active = false
    mod_bite_target = null
    mod_bite_counter = 0
    status_machine_node.start()
    if stun_counter > 0:
        return
    if not SoldierUtils.is_living(living_status):
        return
    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
    stop_move()

func get_attack_range():

    if is_mobile_shooting_action:
        return bs_soldier_prop.attack_range_mobile_shooting
    else:
        # MOD: 散华太刀 — 居合就绪时接敌距离延伸 (居合从远处发动, 不必贴脸)
        var _iai_extra: int = _mod_get_iai_engage_extra_range()
        if _iai_extra > 0:
            return bs_soldier_prop.attack_range + _iai_extra
        return bs_soldier_prop.attack_range

func get_want_attack_range():

    if is_charge:
        return GlobalNode.battle_scene.get_max_xy()

    if is_mobile_shooting_action:
        return bs_soldier_prop.want_attack_range_mobile_shooting
    else:
        return bs_soldier_prop.want_attack_range

func get_attack_range_square():

    if is_mobile_shooting_action:
        return bs_soldier_prop.attack_range_square_mobile_shooting
    else:




        return bs_soldier_prop.attack_range_square

func get_attack_range_small_square() -> int:
    # MOD: 散华太刀 — 居合就绪时按延伸后的接敌距离计算近身阈值 (无需走到贴脸)
    var _iai_extra: int = _mod_get_iai_engage_extra_range()
    if _iai_extra > 0:
        var _extend_range: int = bs_soldier_prop.attack_range + _iai_extra
        return int(pow(_extend_range - 10, 2))
    return bs_soldier_prop.attack_range_small_square

func get_action_status():
    return status_machine_node.get_action_status()




func get_main_weapon_json() -> Dictionary:
    return bs_soldier_prop.main_weapon_json


func handle_attack_direction():
    if attack_target == null:
        return ;

    target_origin_vector = attack_target.global_position - self.global_position
    update_direction();


func handle_attack_direction_for_body():
    if attack_target == null:
        return ;

    target_origin_vector = attack_target.global_position - self.global_position
    update_direction(true);


func flyer_root_disappear():
    append_animation_node.play("flyerRootDisappear")


func reach():
    stop_move()
    if force_direction != null:
        update_direction3(force_direction)
        force_direction = null

func stop_move():
    velocity = Vector2.ZERO

func get_attack_animation_name_enum():
    # MOD: 武器可覆盖攻击动画 (散华太刀: 普通斩击使用单手剑动作, 攻速恢复正常手感)
    # btype 默认动画(TH_ATTACK)会被类型配置强制覆盖, 故在运行时按武器字段切换
    var _anim_override: String = CommonUtils.get_value(bs_soldier_prop.main_weapon_json, "mod_attack_animation", "")
    if _anim_override != "":
        return BSSoldierConstants.ANIMATION_NAME_ENUM.get(_anim_override)
    return BSSoldierConstants.ANIMATION_NAME_ENUM.get(bs_soldier_prop.main_weapon_json.animation_name_enum)

func start_wait_effect():

    wait_effect_node.show()


    wait_effect_animation_node.play("prepare")


func prepare_finish():
    wait_effect_node.hide()

    if not SoldierUtils.is_living(living_status):
        return

    if [BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.STUN].has(get_action_status()):

        return ;



    if prepare_action == null:
        printerr("prepare_action == null")

    match prepare_action:
        BSSoldierConstants.PREPARE_ACTION_ENUM.CHANGE_WEAPON:

            _change_weapon(prep_change_weapon_user_type)
            if move_target != Vector2.ZERO and move_mode == BSSoldierConstants.MOVE_MODE_ENUM.DIRECT_MOVE:

                change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE)
            else:
                handle_search_enemy()


        BSSoldierConstants.PREPARE_ACTION_ENUM.MAIN_WEAPON_BREAK:
            var _change_weapon_result = bs_soldier_prop.delete_main_weapon_and_choose_weapon()
            var _change_weapon_uid = _get_change_weapon_uid(_change_weapon_result)

            _init_weapon_skin(_change_weapon_uid)
            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
        BSSoldierConstants.PREPARE_ACTION_ENUM.PLACE_L_SHIELD:


            var _l_shield_json = bs_soldier_prop.handle_place_l_shield_data()
            _init_weapon_skin()

            _place_l_shield(_l_shield_json)
            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.ATTACK)


        BSSoldierConstants.PREPARE_ACTION_ENUM.PICK_L_SHIELD:


            if CommonUtils.is_not_null(l_shield_place_instance):
                var _l_shield_json = l_shield_place_instance.l_shield_json

                bs_soldier_prop.pick_l_shield(_l_shield_json)
                _init_weapon_skin()

                l_shield_place_instance.disappear()
                l_shield_place_instance = null


            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)


    _prepare_finish_reset_data()

func is_cavalry():
    return bs_soldier_prop.ic_type == BSSoldierConstants.IC_TYPE.CAVALRY

func is_infantry():
    return not is_cavalry();

func horse_disappear_finish():
    horse_node.hide()
    harmour_node.hide()
    horse_animation_node.stop()
    # 观感修复配套: 马匹阵亡时同步LOD显隐备份,
    # 防止之后LOD升档(LOD2→1)或回LOD0时, 把已阵亡的马/马甲从旧备份里"复活"显示
    if not _lod_visible_backup.is_empty():
        if _lod_visible_backup.has("horse_node"):
            _lod_visible_backup["horse_node"] = false
        if _lod_visible_backup.has("harmour_node"):
            _lod_visible_backup["harmour_node"] = false

func horse_disappear():
    horse_disappear_animation_node.play("horse_disappear")

var before_mult: = 1.0



func update_speed_mult(_mult, _greater_than_before = null) -> bool:
    if _greater_than_before != null:


        if _greater_than_before and _mult < before_mult:
            return false
        elif not _greater_than_before and _mult > before_mult:
            return false

    if not SoldierUtils.is_living_by_soldier_node(self):
        return false

    bs_soldier_prop.update_speed_mult(_mult)

    if _mult > before_mult:
        bs_soldier_prop.enable_weapon(WeaponTypeConstants.STYPE_ENUM.OH_LANCE, true)
        call_deferred("_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.BUFF_ACCELERATION, buff_icon_root_node)
    elif _mult < before_mult:
        call_deferred("_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.BUFF_DECELERATION, buff_icon_root_node)

    before_mult = _mult


    if bs_soldier_prop.main_weapon_json.stype == WeaponTypeConstants.STYPE_ENUM.OH_LANCE and _mult < 1.0:
        bs_soldier_prop.enable_weapon(WeaponTypeConstants.STYPE_ENUM.OH_LANCE, false)
        _change_weapon_prepare()

    return true

func update_horse_animation_speed(_mult: float):
    horse_animation_node.speed_scale = _mult


# ===== MOD: 林间飞燕 — 江的树林地利被动 (TerrainAreaForest 调用) =====
# 进入/退出树林块区时由 TerrainAreaForest 回调; 返回 true 表示已拦截处理,
# 原版减速/恢复逻辑对她跳过 (她免疫树林减速, 也不触发减速特效图标)

func _mod_is_forest_swallow_hero() -> bool:
    return simple_json != null and simple_json.has("uid") and simple_json.uid == "mod_lord_hero_0002"

func mod_forest_swallow_enter() -> bool:
    # 江进入树林块区: 免疫减速 + 首次进入时启用林间疾风(攻速+10%)
    # 返回 true = 拦截原版减速; 返回 false = 走原版逻辑 (非江)
    if not _mod_is_forest_swallow_hero():
        return false
    _mod_forest_swallow_block_count += 1
    if _mod_forest_swallow_block_count == 1 and not _mod_forest_swallow_in_forest:
        _mod_forest_swallow_in_forest = true
        _mod_forest_swallow_attack_speed_origin = bs_soldier_prop.attack_speed
        bs_soldier_prop.attack_speed = _mod_forest_swallow_attack_speed_origin * (1.0 + MOD_FOREST_SWALLOW_ATTACK_SPEED_BONUS)
    return true

func mod_forest_swallow_exit() -> bool:
    # 江离开树林块区: 计数归零时关闭林间疾风并恢复攻速
    # 返回 true = 拦截原版 update_speed_mult(1.0) (她从未被减速, 不能重置其他来源的速度乘数)
    if not _mod_is_forest_swallow_hero():
        return false
    if _mod_forest_swallow_block_count > 0:
        _mod_forest_swallow_block_count -= 1
    if _mod_forest_swallow_block_count == 0 and _mod_forest_swallow_in_forest:
        _mod_forest_swallow_in_forest = false
        bs_soldier_prop.attack_speed = _mod_forest_swallow_attack_speed_origin
    return true

func flat_lance_finish():
    play_animation(BSSoldierConstants.ANIMATION_NAME_ENUM.LANCE_MOVE)









func be_knock_back(_knock_back_vector):
    knock_back_vector = _knock_back_vector


func lance_pack_up_finish():


    _change_weapon(WeaponTypeConstants.USER_TYPE_ENUM.CLOSE_IN_SWITCH)
    handle_search_enemy()


func add_die_blood_effect(_x: int):
    var soldier_body_effect_instance = soldier_body_effect_node.instantiate()
    shape_node.add_child(soldier_body_effect_instance)
    # 原 DieBloodRoot 是 Shape 的第一个子节点：血迹画在身体部件下面，后出现的叠在先出现的上面
    var _insert_index: int = 0
    for _child in shape_node.get_children():
        if _child is SoldierBodyEffect:
            _insert_index += 1
        else:
            break
    shape_node.move_child(soldier_body_effect_instance, _insert_index)
    soldier_body_effect_instance.position = Vector2(_x, 0) - _cavalry_position_update
    soldier_body_effect_instance.animation_play(BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.DIE_BLOOD)


func _create_water_mask_node(_name: String, _texture: Texture2D, _parent: Node2D) -> Sprite2D:
    var _mask := Sprite2D.new()
    _mask.name = _name
    _mask.texture = _texture
    _mask.modulate = Color(1, 1, 1, 0)
    _mask.self_modulate = Color(0.0117647, 0.607843, 0.898039, 0.705882)
    _mask.position = Vector2(16, -32)
    _parent.add_child(_mask)
    # 保持原场景顺序：Shape 下在 DieWaterMask 之前，ShapeBottom 下在 Horse 之前
    var _before = _parent.get_node_or_null("DieWaterMask" if _parent == shape_node else "Horse")
    if _before != null:
        _parent.move_child(_mask, _before.get_index())
    return _mask
func set_living_status(_living_status):
    living_status = _living_status


func change_weapon_to_close_in():




    _change_weapon_prepare(WeaponTypeConstants.USER_TYPE_ENUM.CLOSE_IN_SWITCH)


func show_stun_effect():




    stun_effect_node = _effect_add(
            BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.STUN, 
            damage_root_node
        )

func hide_effect():
    hide_stun_effect()
    choose_effect_node.hide()

func hide_stun_effect():
    if stun_effect_node == null:
        return

    stun_effect_node.queue_free()
    stun_effect_node = null

func hero_tag_disappear():
    if bs_soldier_avatar_tag_instance != null:
        bs_soldier_avatar_tag_instance.disappear()

func choose():
    choose_effect_node.show()

func unchoose():
    choose_effect_node.hide()


func emit_die_sign(_is_flee_success: = false):

    emit_signal("soldier_die_sign", self.bs_group, simple_json, murderer_bgroup, _is_flee_success, self)


func charge(_show_icon: bool = false) -> void :
    if want_flee:
        return

    if _show_icon:
        _create_charge_icon()


    if move_target != Vector2.ZERO:
        move_and_se(move_target)

    move_mode = BSSoldierConstants.MOVE_MODE_ENUM.MAS_MOVE
    is_charge = true

    custom_charge_chat()

func is_leader() -> bool:
    return bs_soldier_prop.is_leader


func custom_charge_chat() -> void :
    pass


func custom_move_chat() -> void :
    pass


func custom_attack_chat() -> void :
    pass


func custom_kill_hero_chat(_target_hero_name: String) -> void :
    pass

func custom_maybe_injured_chat(
    _hp: int, _pre_hp: int, 
    _hp_max: int
) -> void :
    pass

func custom_die_chat() -> void :
    pass

func custom_ai_charge_chat() -> void :
    pass

func custom_ai_defensive_chat() -> void :
    pass

func custom_ai_advancing_attack_chat() -> void :
    pass

func custom_vectory_chat() -> void :
    pass

func add_chat(_content: String) -> void :
    for _node: BattleChatBubble in chat_root_node.get_children():
        _node.chide()

    var _node: = BATTLE_CHAT_BUBBLE.instantiate()
    chat_root_node.add_child(_node)
    GlobalNode.battle_scene.connect("change_zoom_sign", _node.change_zoom)
    _node.change_zoom_by_x(GlobalNode.battle_scene.get_camera_zoom())

    _custom_init_chat_bubble(_node, _content)

func _custom_init_chat_bubble(_battle_chat_bubble_node: BattleChatBubble, _content: String) -> void :
    _battle_chat_bubble_node.init(_content, 4)

func get_star() -> int:
    return bs_soldier_prop.star

func cancel_charge() -> void :
    if is_charge:
        is_charge = false



func maybe_change_weapon_remote():
    var _flag = false
    # 性能优化: 原条件"not A or (A and not B)"按德摩根律等价于"not A or not B",
    # 原写法目标存活时A(is_living检查)会被求值两次; 存变量后只算一次,
    # 求值顺序与短路语义与原式完全一致(A为false时不再求B)
    var _target_living = SoldierUtils.is_living_by_soldier_node(attack_target)
    if not _target_living\
or not CommonUtils.in_scope(self, attack_target, BSSoldierConfig.CHANGE_CLOSE_IN_WEAPON_DISTANCE * 2):
        _flag = bs_soldier_prop.is_allow_change_weapon_remote()
        if _flag:



            _change_weapon_prepare(WeaponTypeConstants.USER_TYPE_ENUM.REMOTE_SWITCH)

    return _flag


func lance_maybe_break():
    var _prob = bs_soldier_prop.main_weapon_json.lance_break_prob
    if CommonUtils.prob_true(_prob):
        _effect_add(
            BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.LANCE_BREAK, 
            shape_node,
            false,
            LANCE_BREAK_EFFECT_POSITION
        )





        bs_soldier_prop.delete_main_weapon()

        return BSSoldierConstants.ANIMATION_NAME_ENUM.LANCE_PACK_UP_BREAK
    else:
        return BSSoldierConstants.ANIMATION_NAME_ENUM.LANCE_PACK_UP

func is_allow_mobile_shooting():
    return bs_soldier_prop.is_allow_mobile_shooting


func save():
    # MOD: hp_max已修复为按实例装备计算（不再用缓存模板值），直接保存即可
    simple_json.hp = self.hp
    simple_json.living_status = self.living_status








func handle_living_status_death():
    var _change_to_living_status = BSSoldierConstants.LIVING_STATUS_ENUM.DEATH

    # MOD: 征伐骑士队伍兵种 — 直接死亡, 不可俘虏
    if SoldierUtils.is_conquest_knight_soldier(simple_json):
        self.set_living_status(_change_to_living_status)
        return

    if SoldierUtils.is_hero(self):

        _change_to_living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY


    elif equipment_capture_prob > 0.001 and CommonUtils.prob_true(equipment_capture_prob):


        call_deferred("_effect_add_capture")

        _change_to_living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY
    else:

        if CommonUtils.prob_true(BSSoldierConfig.DEFAULT_SERIOUS_INJURY_PROP):
            _change_to_living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY

    self.set_living_status(_change_to_living_status)


func focus_effect():
    _effect_add(
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.FOCUS_EFFECT, 
        focus_effect_root_node
    )


func set_attack_target_list(_node_list: Array) -> void :
    if not SoldierUtils.is_living(living_status):
        return

    _node_list.shuffle()
    # 第一轮：检查普通敌方单位（非障碍物）— 用攻击范围
    for _node in _node_list:
        if _node == null or not is_instance_valid(_node):
            continue
        if not _node.has_meta("is_wooden_wall"):
            if CommonUtils.in_scope(self, _node, get_attack_range()):
                _set_attack_target(_node)
                return

    # 第二轮：检查障碍物（城墙/箭塔）— 用搜索范围，让士兵移动过去
    for _node in _node_list:
        if _node == null or not is_instance_valid(_node):
            continue
        if _node.has_meta("is_wooden_wall"):
            if CommonUtils.in_scope(self, _node, get_want_attack_range()):
                _set_attack_target(_node)
                change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.MOVE_TO_ENEMY)
                return

    # MOD: 没找到任何目标 — 清除旧目标，让士兵能被重新指挥移动
    _set_attack_target(null)


func handle_enter_flee():
    is_fleeing = true
    choose_effect_node.hide()
    _effect_add(BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.FLEE_EFFECT, change_weapon_tag_root_node)

    _main_weapon_disappear()

    _flee_time_left = FLEE_WAIT_TIME


func handle_flee_success():
    var _tween = get_tree().create_tween()
    _tween.tween_property(self, "modulate", Color(1, 1, 1, 0), 0.5)

    set_living_status(BSSoldierConstants.LIVING_STATUS_ENUM.FLEE_SUCCESS)
    close_collision()
    stop_service()

    # MOD: 恐惧系统 — 只有恐惧触发的逃跑才对全队增加125恐惧值
    if mod_fear_triggered_flee:
        _mod_add_fear_to_team(MOD_FEAR_SET_FLEE_FEAR_ADD)

    emit_die_sign()


func change_weapon_tag_root_disappear():
    var _tween = get_tree().create_tween()
    _tween.tween_property(change_weapon_tag_root_node, "modulate", Color(1, 1, 1, 0), 0.5)


func horse_collision_area_lance_mode():
    _open_horse_collision_area_check()



func horse_collision_area_common_mode():
    if not GameConfig.OPEN_CAVALRY_IMPACT_COLLIDER:
        _close_horse_collision_area_check()





func maybe_set_pike(_target_soldier_node: BSSoldier):
    if not bs_soldier_prop.allow_pike():
        return


    if not SoldierUtils.is_living_by_soldier_node(self):
        return
    if [
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.FLEE, 
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.STUN, 

    ].has(status_machine_node.get_action_status()):
        return

    _set_attack_target(_target_soldier_node)

    _pike_sign(_target_soldier_node)
    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.SET_PIKE)

func add_set_pike_effect():
    call_deferred("_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.SET_PIKE, buff_icon_root_node)

func add_pick_pike_effect():
    call_deferred("_effect_add", BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.PICK_PIKE, buff_icon_root_node)


func maybe_spike_hurt():
    if attack_target != null and is_instance_valid(attack_target) and not attack_target.has_meta("is_wooden_wall"):
        attack_target.maybe_spike_attack(self)


func maybe_spike_attack(_target_node: BSSoldier):

    if not status_machine_node.get_action_status() == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.SET_PIKE:
        return


    if _target_node.move_direction == move_direction:
        return

    _set_attack_target(_target_node)
    attack(BSSoldierConfig.SET_PICK_DAMAGE_MULT, true, true)

func check_pike_sign():
    for _index in range(pike_sign_node_list.size() - 1, -1, -1):
        var _node: BSSoldier = pike_sign_node_list[_index]
        if _node.get_action_status() == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIE\
\
\
\
or not [
                BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE, 
                BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_PACK_UP, 
                BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIEING, 
            ].has(_node.get_action_status()):
            pike_sign_node_list.remove_at(_index)

    return ArrayUtils.is_empty(pike_sign_node_list)

func get_uid() -> String:
    return simple_json.uid

func get_split_group_uid() -> String:
    return bs_soldier_prop.split_group_uid

func update_allow_remote(_allow_remote: bool) -> void :
    if not SoldierUtils.is_living_by_soldier_node(self):
        return

    bs_soldier_prop.update_allow_remote(_allow_remote)

    if bs_soldier_prop.is_use_remote_weapon and not _allow_remote:
        change_weapon_to_close_in()

const SOLDIER_BODY_EFFECT_SCENE: PackedScene = preload("res://tscn/game/soldier/SoldierBodyEffect.tscn")


# 涉水水花特效按需创建。原节点在 HorseRaiseDustRoot(position 0,-8) 下，这里直接挂在根节点同一位置
func _create_water_effect_node(_autoplay: String) -> SoldierBodyEffect:
    var _effect: SoldierBodyEffect = SOLDIER_BODY_EFFECT_SCENE.instantiate() as SoldierBodyEffect
    _effect.position = Vector2(0, -8)
    _effect.modulate = Color(1, 1, 1, 0)
    _effect.animation = &"infantry_walk_water"
    _effect.autoplay = _autoplay
    add_child(_effect)
    # 原版特效从士兵出生起就在循环播放；这里把动画进度补到同一位置，涉水瞬间画面与原版一致
    _sync_water_effect_progress(_effect)
    return _effect


# 把按需创建的水花特效动画进度，补到「从士兵出生起一直播放」的位置
func _sync_water_effect_progress(_effect: SoldierBodyEffect) -> void:
    var _sf: SpriteFrames = _effect.get_sprite_frames()
    if _sf == null:
        return
    var _anim: StringName = _effect.animation
    var _count: int = _sf.get_frame_count(_anim)
    var _speed: float = _sf.get_animation_speed(_anim)
    if _count <= 0 or _speed <= 0.0:
        return
    var _delta: float = get_process_delta_time()
    var _elapsed: float = float(Engine.get_process_frames() - _spawn_process_frame) * _delta
    var _unwrapped: int = int(_elapsed * _speed)
    _effect.set_frame_and_progress(_unwrapped % _count, true)
    # set_frame_and_progress 会把进度对齐到帧起点，丢掉不足一帧的余量；
    # 用一帧的 speed_scale 把余量补回去，随后恢复为 1，之后的进度与原版逐帧一致
    var _remain: float = _elapsed - float(_unwrapped) / _speed
    if _remain > 0.0 and _delta > 0.0:
        _effect.speed_scale = _remain / _delta
        get_tree().create_timer(0.0).timeout.connect(_restore_water_effect_speed.bind(_effect))


func _restore_water_effect_speed(_effect: SoldierBodyEffect) -> void:
    if is_instance_valid(_effect):
        _effect.speed_scale = 1.0


func enter_shoal() -> void :
    in_water = true

    var _tween = get_tree().create_tween()
    _tween.tween_property(shadow_node, "modulate", Color(1, 1, 1, 0), 0.4)
    _tween.parallel().tween_property(choose_effect_node, "modulate", Color(1, 1, 1, 0.6), 0.4)

    if SoldierUtils.is_cavalry(bs_soldier_prop):
        _tween.parallel().tween_property(cavalry_water_mask_node, "modulate", Color(1, 1, 1, 1), 0.4)
        _tween.parallel().tween_property(b_cavalry_water_mask_node, "modulate", Color(1, 1, 1, 1), 0.4)
        if cavalry_water_effect_node == null:
            cavalry_water_effect_node = _create_water_effect_node("cavalry_water_effect")
        _tween.parallel().tween_property(cavalry_water_effect_node, "modulate", Color(1, 1, 1, 1), 0.4)
    else:
        _tween.parallel().tween_property(infantry_water_mask_node, "modulate", Color(1, 1, 1, 1), 0.4)
        if infantry_water_effect_node == null:
            infantry_water_effect_node = _create_water_effect_node("infantry_walk_water")
        _tween.parallel().tween_property(infantry_water_effect_node, "modulate", Color(1, 1, 1, 1), 0.4)

func exit_shoal() -> void :
    if not SoldierUtils.is_living_by_soldier_node(self):
        return

    in_water = false

    var tween = get_tree().create_tween()
    tween.tween_property(shadow_node, "modulate", Color(1, 1, 1, 1), 0.4)
    tween.parallel().tween_property(choose_effect_node, "modulate", Color(1, 1, 1, 1), 0.4)

    if SoldierUtils.is_cavalry(bs_soldier_prop):
        tween.parallel().tween_property(cavalry_water_mask_node, "modulate", Color(1, 1, 1, 0), 0.4)
        tween.parallel().tween_property(b_cavalry_water_mask_node, "modulate", Color(1, 1, 1, 0), 0.4)
        if cavalry_water_effect_node != null:
            tween.parallel().tween_property(cavalry_water_effect_node, "modulate", Color(1, 1, 1, 0), 0.4)
    else:
        tween.parallel().tween_property(infantry_water_mask_node, "modulate", Color(1, 1, 1, 0), 0.4)
        if infantry_water_effect_node != null:
            tween.parallel().tween_property(infantry_water_effect_node, "modulate", Color(1, 1, 1, 0), 0.4)

func get_sort() -> int:
    return -1 if not simple_json.has("sort") else simple_json.sort

func handle_terrain_buff() -> void :

    # MOD: BOSS阶段转换期间免疫地形伤害
    if mod_boss_invulnerable:
        return

    if bs_soldier_prop.desert_resistance >= 100:
        return

    var _damage = int(
        bs_soldier_prop.hp_max * BattleSceneConfig.DESERT_BUFF_HP_DRAIN_PER_TURN_PERCENT\
* (1 - 0.01 * bs_soldier_prop.desert_resistance)
    )
    hp -= _damage
    call_deferred("_show_damage_label", _damage, false, null)
    call_deferred("_update_injured_effect")

    if bs_soldier_avatar_tag_instance != null:
        bs_soldier_avatar_tag_instance.update_progress(bs_soldier_prop.hp_max, hp)

        hurt_sign.emit()
    if hp <= 0:
        hp = 0
        change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIEING)

func open_terrain_buff_handler() -> void :
    bs_terrain_buff_handler_node.open_func()

func close_terrain_buff_handler() -> void :
    bs_terrain_buff_handler_node.close_func()

func enemy_attack_intent_count_plus() -> void :
    enemy_attack_intent_count += 1

func enemy_attack_intent_count_subtract() -> void :
    enemy_attack_intent_count -= 1


func is_use_melee_weapon() -> bool:
    return not bs_soldier_prop.is_use_remote_weapon


func is_use_remote_weapon() -> bool:
    return bs_soldier_prop.is_use_remote_weapon

func get_arms_small_type_enum() -> int:
    return bs_soldier_prop.arms_small_type_enum

func get_is_has_panic_buff_melee_attack_on_infantry() -> bool:
    return bs_soldier_prop.is_has_panic_buff_melee_attack_on_infantry

func get_is_has_panic_buff_camel_melee_attack() -> bool:
    return bs_soldier_prop.is_has_panic_buff_camel_melee_attack

func get_is_panic_buff_weapon_small_to_cavalry() -> bool:
    return bs_soldier_prop.is_has_panic_buff_weapon_small_to_cavalry

func get_is_panic_buff_weapon_big_to_cavalry() -> bool:
    return bs_soldier_prop.is_has_panic_buff_weapon_big_to_cavalry

func get_team_small_type() -> String:

    return CommonUtils.get_value(simple_json, "team_small_type", "")

func show_buff_icon(_buff_icon: Texture2D) -> void :
    var change_weapon_tag_instance: ChangeWeaponTag = change_weapon_tag_node.instantiate()
    change_weapon_tag_root_node.add_child(change_weapon_tag_instance)
    change_weapon_tag_instance.init_and_start_by_texture2d(_buff_icon)

func plus_atk_ratio(_ratio: float) -> void :
    bs_soldier_prop.plus_atk_ratio(_ratio)

func is_hero() -> bool:
    return SoldierUtils.is_hero(self)

func get_combat_power() -> int:
    if not SoldierUtils.is_living_by_soldier_node(self):
        return 0

    return bs_soldier_prop.combat_power

func get_json() -> Dictionary:
    return bs_soldier_prop.json

func get_hero_level() -> int:
    return bs_soldier_prop.level













func kill_soldier_hook(_weapon_special_attr_dic: Dictionary) -> void :
    pass

func _hero_kill_soldier_hook(_weapon_special_attr_dic: Dictionary) -> void :
    if _weapon_special_attr_dic.has("on_kill_atk_boost_30s") and _weapon_special_attr_dic.on_kill_atk_boost_30s > 0:

        var _prop_config: Dictionary = GoodsUtils.get_prop_config("on_kill_atk_boost_30s")
        var _buff_props: Dictionary = _prop_config.buff_props.duplicate(true)
        _buff_props.attack_plus_ratio = _weapon_special_attr_dic.on_kill_atk_boost_30s
        _add_buff(
            _prop_config.buff_type_enum, 
            _buff_props
        )

    if _weapon_special_attr_dic.has("kill_guaranteed_melee_hit_seconds") and _weapon_special_attr_dic.kill_guaranteed_melee_hit_seconds > 0:

        var _prop_config: Dictionary = GoodsUtils.get_prop_config("kill_guaranteed_melee_hit_seconds")
        _add_buff(
            _prop_config.buff_type_enum, 
            {
                "time_left_seconds": _weapon_special_attr_dic.kill_guaranteed_melee_hit_seconds, 
                "allow_cover": true, 
            }
        )


func armor_open() -> void :
    bs_soldier_prop.armor_open()


func armor_open_cancel() -> void :
    bs_soldier_prop.armor_open_cancel()

func melee_perfect_hit() -> void :
    bs_soldier_prop.melee_perfect_hit()

func cancel_melee_perfect_hit() -> void :
    bs_soldier_prop.cancel_melee_perfect_hit()



func _handle_maybe_apply_panic_buff(_origin_soldier_node: BSSoldier, _attack_type_enum: String) -> void :
    if _attack_type_enum == WeaponTypeConstants.ATTACK_TYPE_ENUM.REMOTE:
        return

    if _origin_soldier_node.get_is_panic_buff_weapon_big_to_cavalry()\
and bs_soldier_prop.ic_type == BSSoldierConstants.IC_TYPE.CAVALRY:
        var _prop_config: Dictionary = GoodsUtils.get_prop_config("panic_buff_weapon_big_to_cavalry")
        _add_buff(_prop_config.buff_type_enum, _prop_config.buff_props)
        return

    if _origin_soldier_node.get_is_has_panic_buff_melee_attack_on_infantry()\
and bs_soldier_prop.ic_type == BSSoldierConstants.IC_TYPE.INFANTRY:
        var _prop_config: Dictionary = GoodsUtils.get_prop_config("panic_buff_melee_attack_on_infantry")
        _add_buff(_prop_config.buff_type_enum, _prop_config.buff_props)
        return

    if _origin_soldier_node.get_is_has_panic_buff_camel_melee_attack()\
\
and bs_soldier_prop.mount_type != GoodsConstants.MOUNT_TYPE_ENUM.CAMEL:
        var _prop_config: Dictionary = GoodsUtils.get_prop_config("panic_buff_camel_melee_attack")
        _add_buff(_prop_config.buff_type_enum, _prop_config.buff_props)
        return

    if _origin_soldier_node.get_is_panic_buff_weapon_small_to_cavalry()\
and bs_soldier_prop.ic_type == BSSoldierConstants.IC_TYPE.CAVALRY:
        var _prop_config: Dictionary = GoodsUtils.get_prop_config("panic_buff_weapon_small_to_cavalry")
        _add_buff(_prop_config.buff_type_enum, _prop_config.buff_props)
        return

func _add_buff(
    _buff_type_enum: String, 
    _buff_props: Dictionary = {}
) -> void :

    if _buff_type_enum == SoldierBuffConstants.BUFF_TYPE_ENUM.PANIC and _get_soldier_traits().has("ignore_panic_buff"):
        return

    soldier_buff_manager_node.add_buff(_buff_type_enum, _buff_props)

func _get_soldier_traits() -> Dictionary:
    return CommonUtils.get_value(bs_soldier_prop.json, "soldier_traits", {})

func _get_firearm_shoot_position() -> Vector2:
    return shape_node.to_global(FirearmShootSmokeEffect.get_muzzle_rel_position())


# 飞行物（箭矢/弹丸）起点：原为 Shape 下的 FlyerStartPoint 标记点，改为坐标换算
func _get_flyer_start_position() -> Vector2:
    return shape_node.to_global(Vector2(8, -19))

# 性能优化: 士兵音效听觉范围——距相机超过可听半径的士兵不播放音效
# (屏幕外士兵成百上千, 脚步/挥砍声播了也听不见, 白耗音频处理;
# 用平方距离比较避免开方; 相机不可用时放行播放)
# 缺陷修复(画面内士兵静音): 旧版固定1600px是按默认缩放(可视半径约1100px)留的余量,
# 但最小缩放0.45时1080p屏幕半径约2450px, 2K/带鱼屏更大——拉远视野时
# 屏幕外圈三成多的士兵全程无声(挥砍/受击/脚步全静音), 与箭矢2200px裁剪同病;
# 改为与LOD裁剪同口径: 按 视口尺寸+相机最小缩放 计算"必然可见"半径,
# 并以1600为下限(小屏/拉近时不缩小原有可听范围); 并发上限仍由BattleSFX限制器兜底
func _is_sfx_within_hearing_range() -> bool :
    var camera = GlobalNode.battle_scene.common_camera_node if (GlobalNode.battle_scene != null and is_instance_valid(GlobalNode.battle_scene)) else null
    if camera == null:
        return true

    var viewport_size = get_viewport_rect().size
    var max_distance = max(1600.0, _calc_visible_radius(viewport_size, camera.min_zoom))
    var distance_sq = global_position.distance_squared_to(camera.global_position)
    return distance_sq <= max_distance * max_distance

func _play_main_sfx(_sfx_type_enum: BattleSFX.SFX_TYPE_ENUM, volume_ratio: = 1.0) -> void :
    if not _is_sfx_within_hearing_range():
        return
    var _stream = GlobalNode.battle_scene.maybe_get_sfx_steam(_sfx_type_enum)
    if CommonUtils.is_null(_stream):
        return

    main_sfx_node.stream = _stream

    main_sfx_node.volume_db = (volume_ratio * min(GlobalNode.battle_scene.get_camera_zoom() + 0.3, 1.2) - 1.0) * 40
    main_sfx_node.pitch_scale = randf_range(0.95, 1.05)
    main_sfx_node.play()

func _play_secondary_sfx(_sfx_type_enum: BattleSFX.SFX_TYPE_ENUM, volume_ratio: = 1.0) -> void :
    if not _is_sfx_within_hearing_range():
        return
    var _stream = GlobalNode.battle_scene.maybe_get_sfx_steam(_sfx_type_enum)
    if CommonUtils.is_null(_stream):
        return

    secondary_sfx_node.stream = _stream

    secondary_sfx_node.volume_db = (volume_ratio * min(GlobalNode.battle_scene.get_camera_zoom() + 0.3, 1.2) - 1.0) * 40
    secondary_sfx_node.pitch_scale = randf_range(0.95, 1.05)
    secondary_sfx_node.play()



func _handle_firearm_shoot_blocker(_is_direction_right: bool) -> Node2D:
    var _area_list: Array = []
    if is_instance_valid(firearm_trajectory_detect_tool_node):
        _area_list = firearm_trajectory_detect_tool_node.detect()
        firearm_trajectory_detect_tool_node.queue_free()
        firearm_trajectory_detect_tool_node = null

    if ArrayUtils.is_empty(_area_list):
        return null


    _area_list.sort_custom( func(a, b): return a.global_position.x < b.global_position.x)

    for _area_node: Area2D in _area_list:
        var _node = _area_node.owner
        if _node is BaseTree:


            if CommonUtils.prob_true(BattleSceneConfig.FLYER_BLOCKED_PROB):
                return _node
        elif _node is LShieldPlace:
            if _node.get_hurt_collision_mask() == hurt_box_node.collision_mask:

                continue

            if not _node.is_break:

                return _node
        elif _area_node.name == "AirWall" or _area_node.name == "WallTarget":
            # 木质城墙 — 阻挡弓箭，玩家方弓箭造成伤害
            if is_in_group("bs_player") or is_in_group("bs_teammate"):
                GlobalNode._mod_damage_wooden_wall_by_arrow(get_atk())
            return _area_node

    return null

func _bullet_trajectory_effect(_soldier_position: Vector2, _end_position: Vector2) -> void :
    GlobalNode.battle_scene.create_firearm_shoot_effect(
        _soldier_position, _end_position
    )

func _play_death_sfx() -> void :
    match bs_soldier_prop.gender:
        BSSoldierConstants.GENDER_ENUM.MALE:
            _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.MALE_DEATH, 1.0)
        _:
            _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.FEMALE_DEATH, 1.0)

func _play_body_fall_sfx() -> void :
    _play_secondary_sfx(BattleSFX.SFX_TYPE_ENUM.BODY_FALL, 0.8)

func _play_walk_sfx() -> void :
    _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.WALK, 0.8)

func _play_horse_idle_sfx() -> void :
    _play_secondary_sfx(BattleSFX.SFX_TYPE_ENUM.HORSE_IDLE, 0.8)

func _play_horse_footstep_sfx() -> void :
    _play_secondary_sfx(BattleSFX.SFX_TYPE_ENUM.HORSE_FOOTSTEP, 0.7)

func _play_camel_footstep_sfx() -> void :
    _play_secondary_sfx(BattleSFX.SFX_TYPE_ENUM.CAMEL_FOOTSTEP, 1.0)

func _play_lance_hit_sfx() -> void :
    _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.LANCE_HIT, 1.0)

func _play_pole_hit_sfx() -> void :
    _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.ATTACK_POLE, 0.9)

func _play_blunt_hit_sfx() -> void :
    _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.ATTACK_BLUNT, 0.9)

func _play_default_melee_attack_sfx() -> void :
    _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.DEFAULT_MELEE_ATTACK, 0.9)

func _play_camel_idle_sfx() -> void :
    _play_secondary_sfx(BattleSFX.SFX_TYPE_ENUM.CAMEL_IDLE, 0.7)

func _play_attack_throw_sfx() -> void :
    _play_secondary_sfx(BattleSFX.SFX_TYPE_ENUM.ATTACK_THROW, 1.0)

func _play_mount_idle_sfx() -> void :
    match bs_soldier_prop.mount_type:
        GoodsConstants.MOUNT_TYPE_ENUM.HORSE:
            _play_horse_idle_sfx()
        GoodsConstants.MOUNT_TYPE_ENUM.CAMEL:
            _play_camel_idle_sfx()

func _play_mount_footstep_sfx() -> void :
    match bs_soldier_prop.mount_type:
        GoodsConstants.MOUNT_TYPE_ENUM.HORSE:
            _play_horse_footstep_sfx()
        GoodsConstants.MOUNT_TYPE_ENUM.CAMEL:
            _play_camel_footstep_sfx()

func _play_attack_sfx() -> void :
    match bs_soldier_prop.get_main_weapon_stype():
        WeaponTypeConstants.STYPE_ENUM.OH_LANCE:
            _play_lance_hit_sfx()
        WeaponTypeConstants.STYPE_ENUM.TH_POLE, WeaponTypeConstants.STYPE_ENUM.OH_POLE:
            _play_pole_hit_sfx()
        WeaponTypeConstants.STYPE_ENUM.TH_BLUNT, WeaponTypeConstants.STYPE_ENUM.OH_BLUNT:
            _play_blunt_hit_sfx()
        _:
            _play_default_melee_attack_sfx()

func _play_firearm_shoot_sfx() -> void :


    _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.FIREARM_SHOOT, 0.8)

func _play_misfire_sfx() -> void :
    _play_main_sfx(BattleSFX.SFX_TYPE_ENUM.MISFIRE, 0.6)

func _has_attack_target() -> bool:
    return CommonUtils.is_not_null(attack_target)



func _handle_die_water() -> void :
    if not in_water:
        return













    var tween = get_tree().create_tween()
    tween.tween_property(self, "modulate", Color(1, 1, 1, 0), 3)
    if SoldierUtils.is_cavalry(bs_soldier_prop):
        tween.parallel().tween_property(cavalry_water_mask_node, "modulate", Color(1, 1, 1, 0), 0.4)
        tween.parallel().tween_property(b_cavalry_water_mask_node, "modulate", Color(1, 1, 1, 0), 0.4)
    else:
        tween.parallel().tween_property(infantry_water_mask_node, "modulate", Color(1, 1, 1, 0), 0.4)

func _change_weapon_prepare(_prep_change_weapon_user_type = null):
    prep_change_weapon_user_type = _prep_change_weapon_user_type
    prepare_action = BSSoldierConstants.PREPARE_ACTION_ENUM.CHANGE_WEAPON

    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.PREPARE)

func _main_weapon_disappear():
    var tween = get_tree().create_tween()
    tween.tween_property(main_weapon_node, "modulate", Color(1, 1, 1, 0), 0.5)
    tween.parallel().tween_property(bmain_weapon_node, "modulate", Color(1, 1, 1, 0), 0.5)

func _pike_sign(_node: BSSoldier):
    pike_sign_node_list.append(_node)


func _handle_check_flee():
    if want_flee:
        return


    if GlobalNode.battle_scene.is_battle_end:
        return

    if GlobalNode.battle_scene.scene_mode == BattleConstants.BATTLE_SCENE_MODE_ENUM.FORMATION_MODE:

        return

    if counter % 60 == 0:
        if not SoldierUtils.is_living_by_soldier_node(self):
            return

        if SoldierUtils.is_hero_or_leader2(self):

            return

        # MOD: 恐惧系统 — 恐惧值达到血量1/2时强制逃跑 (原1/2.8, 削弱征伐骑士: 需叠更多恐惧才触发)
        if mod_fear_value > 0 and bs_soldier_prop.hp_max > 0:
            var _fear_threshold = float(bs_soldier_prop.hp_max) / 2.0
            if mod_fear_value >= _fear_threshold:
                if BSSoldierConstants.CANT_INTERRUPT_ACTION_STATUS_LIST.has(get_action_status()):
                    return

                want_flee = true
                mod_fear_triggered_flee = true
                change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.FLEE)
                return

        var _flee_prob: float = SoldierUtils.get_flee_prob(bs_group, bs_soldier_prop)
        if CommonUtils.prob_true(_flee_prob):
            want_flee = true
            if BSSoldierConstants.CANT_INTERRUPT_ACTION_STATUS_LIST.has(get_action_status()):
                return

            change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.FLEE)


var is_horse_collision_area_open = false

func _open_horse_collision_area_check():
    is_horse_collision_area_open = true
    horse_collision_area_node.monitoring = true

    horse_collision_area_node_collision_node.set_deferred("disabled", false)

func _close_horse_collision_area_check():
    is_horse_collision_area_open = false
    horse_collision_area_node.monitoring = false

    horse_collision_area_node_collision_node.set_deferred("disabled", true)

func _update_part_direction(_node, _direction_enum, _field):
    # 性能优化: 方向未变时的早退改走强类型直读——本函数随move2每物理帧被调
    # 2次(身体+脚步), 大部队移动时self.get()字符串反射是高频开销;
    # 直读与get()读的是同一变量, 判定语义完全一致(方向变化时仍走下方原逻辑)
    if _field == "body_direction":
        if body_direction == _direction_enum:
            return
    elif _field == "move_direction" and move_direction == _direction_enum:
        return
    match _direction_enum:
        CommonConstants.DIRECTION_ENUM.RIGHT:
            if self.get(_field) == CommonConstants.DIRECTION_ENUM.RIGHT:
                return

            _node.scale = Vector2(1, 1)
            if _node == shape_node:
                back_shape_node.scale = Vector2(1, 1)
                if _field == "body_direction":
                    main_weapon_node.show()
                    bmain_weapon_node.hide()
                    vice_weapon_node.position = origin_vice_weapon_node_position


            self.set(_field, CommonConstants.DIRECTION_ENUM.RIGHT)
        CommonConstants.DIRECTION_ENUM.LEFT:
            if self.get(_field) == CommonConstants.DIRECTION_ENUM.LEFT:
                return

            _node.scale = Vector2(-1, 1)
            if _node == shape_node:
                back_shape_node.scale = Vector2(-1, 1)

                if _field == "body_direction" and bs_soldier_prop.is_oh_weapon():
                    main_weapon_node.hide()
                    bmain_weapon_node.show()
                    vice_weapon_node.position += Vector2(-4, 0)

            self.set(_field, CommonConstants.DIRECTION_ENUM.LEFT)

func _effect_add_capture():
    _effect_add(
        BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.CAPTURE_EFFECT, 
        damage_root_node
    )

func _create_change_weapon_tag(_uid):
    var change_weapon_tag_instance = change_weapon_tag_node.instantiate() as ChangeWeaponTag
    change_weapon_tag_root_node.add_child(change_weapon_tag_instance)
    change_weapon_tag_instance.init_and_start(_uid)

func _create_charge_icon():
    var change_weapon_tag_instance = change_weapon_tag_node.instantiate() as ChangeWeaponTag
    change_weapon_tag_root_node.add_child(change_weapon_tag_instance)
    change_weapon_tag_instance.init_and_start_charge_icon()


func _place_l_shield(_l_shield_json):
    var _l_shield_place_instance = l_shield_place_node.instantiate() as LShieldPlace

    GlobalNode.battle_scene.add_l_shield(_l_shield_place_instance)
    _l_shield_place_instance.init(
        _l_shield_json, self.global_position, 
        attack_target.global_position, hurt_box_node.collision_mask, 
        in_water
    )
    l_shield_place_instance = _l_shield_place_instance


func _handle_hero():

    _handle_hero_avatar_tag()

func _handle_hero_avatar_tag():
    if hero_tag_node == null:
        hero_tag_node = Node2D.new()
        hero_tag_node.name = "HeroTag"
        hero_tag_node.position = Vector2(0, -68) + _cavalry_position_update
        add_child(hero_tag_node)
        # 保持原场景顺序：紧跟 CollisionShape2D 之后、BackShape 之前，绘制层级不变
        move_child(hero_tag_node, collision_shape_2d_node.get_index() + 1)
    var _bs_soldier_avatar_tag_instance = bs_soldier_avatar_tag_node.instantiate()
    hero_tag_node.add_child(_bs_soldier_avatar_tag_instance)
    _bs_soldier_avatar_tag_instance.init(self)
    bs_soldier_avatar_tag_instance = _bs_soldier_avatar_tag_instance


func _body_effect_add(_effect_name_enum):



    _effect_add(_effect_name_enum, body_effect_root_node)

func _effect_add(
    _effect_name_enum, _node,
    _direction_opposite: = false,
    _position = null
) -> SoldierBodyEffect:
    # 性能优化: 特效从对象池复用(盾防/破盾/长枪等高频特效不再instantiate/queue_free)
    # flip_h无需双向设置——回池时已复位为false, 此处仅在需要时置true
    var soldier_body_effect_instance = SoldierBodyEffect.get_from_pool(soldier_body_effect_node)
    CommonUtils.reparent_if_needed(soldier_body_effect_instance, _node)
    if _position != null:
        soldier_body_effect_instance.position = _position

    if _direction_opposite:
        soldier_body_effect_instance.flip_h = true

    soldier_body_effect_instance.animation_play(_effect_name_enum)
    return soldier_body_effect_instance

func _prepare_finish_reset_data():



    if get_action_status() == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.PREPARE:
        return

    prepare_action = null
    prep_change_weapon_user_type = null

func _set_attack_target(_node):
    if _node == attack_target:
        return
    if CommonUtils.is_not_null(attack_target):
        if attack_target.has_method("enemy_attack_intent_count_subtract"):
            attack_target.enemy_attack_intent_count_subtract()

    attack_target = _node
    if CommonUtils.is_not_null(attack_target):
        if attack_target.has_method("enemy_attack_intent_count_plus"):
            attack_target.enemy_attack_intent_count_plus()


func _show_damage_label(_damage, _is_crit, addition_damage_text = null):
    if _damage <= 0:
        return

    # 性能优化: 伤害数字从对象池复用(每次命中不再instantiate/queue_free);
    # 池中数字可能还挂在上一名士兵名下(尸体整场保留), 换挂到当前士兵
    # 缺陷修复: 经CommonUtils中转取用(DamageLabel无class_name, 不能直接点名)
    var damage_label_instance = CommonUtils.node_pool_get("damage_label", damage_label_node)
    CommonUtils.reparent_if_needed(damage_label_instance, damage_root_node)
    damage_label_instance.init_and_start(
        - _damage, _is_crit, null if addition_damage_text == null else - addition_damage_text)


func _show_damage_label_miss():
    # 性能优化: 同上, MISS数字走对象池
    var damage_label_instance = CommonUtils.node_pool_get("damage_label", damage_label_node)
    CommonUtils.reparent_if_needed(damage_label_instance, damage_root_node)
    damage_label_instance.play_miss()


# MOD: 回血飘字 — 绿色+N 提示不笑吸血/嗜血回复量 (复用伤害数字对象池)
func _show_heal_label(_heal):
    if _heal <= 0:
        return
    if not GlobalPlayerConfig.is_show_damage_text:
        return
    var damage_label_instance = CommonUtils.node_pool_get("damage_label", damage_label_node)
    CommonUtils.reparent_if_needed(damage_label_instance, damage_root_node)
    damage_label_instance.play_heal("+" + str(_heal))


func _update_injured_effect():
    if hp > bs_soldier_prop.slight_wound_hp:
        return

    var _injured_level = BSSoldierConstants.INJURED_LEVEL_ENUM.COMMON
    if hp > bs_soldier_prop.severe_wound_hp and hp <= bs_soldier_prop.slight_wound_hp:
        _injured_level = BSSoldierConstants.INJURED_LEVEL_ENUM.SLIGHT_WOUND
    else:
        _injured_level = BSSoldierConstants.INJURED_LEVEL_ENUM.SEVERE_WOUND

    if injured_level != _injured_level:
        injured_level = _injured_level

        var _pic_path = ""
        match injured_level:
            BSSoldierConstants.INJURED_LEVEL_ENUM.SLIGHT_WOUND:
                _pic_path = "res://resource/bs/soldierPart/blood/blood_0001.png"
            BSSoldierConstants.INJURED_LEVEL_ENUM.SEVERE_WOUND:
                _pic_path = "res://resource/bs/soldierPart/blood/blood_0002.png"

        if is_cavalry():
            _pic_path = SoldierPartUtils.get_cavalry_t_path(_pic_path)

        CommonUtils.update_texture2(blood_node, _pic_path)
        blood_node.show()


# MOD: 直线光束攻击 — 床弩等straight_shot武器的即时命中攻击
# 不发射弹丸，直接画一条光线并造成伤害，无散布误差，类似箭塔的射击方式
func _straight_beam_attack():
    if CommonUtils.is_null(attack_target) or not is_instance_valid(attack_target):
        return
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return

    bs_soldier_prop.plus_shot_count(-1)

    var _start_pos: Vector2 = _get_flyer_start_position()
    var _target_pos: Vector2
    if attack_target.has_meta("is_wooden_wall"):
        _target_pos = attack_target.global_position
    else:
        _target_pos = attack_target.get_hurt_box_position()

    # 播放弩箭射击音效
    _play_main_sfx(2)

    # 画直线光束效果（类似箭塔的箭矢光线）
    var _line: Line2D = Line2D.new()
    _line.width = 3.0
    _line.default_color = Color(1.0, 0.85, 0.3, 0.9)
    _line.z_index = 100
    var _bs: Node2D = GlobalNode.battle_scene
    _line.add_point(_start_pos - _bs.global_position)
    _line.add_point(_target_pos - _bs.global_position)
    _bs.add_child(_line)
    var _tween = _line.create_tween()
    _tween.tween_property(_line, "modulate:a", 0.0, 0.15)
    _tween.tween_callback(_line.queue_free)

    # 即时命中 — 对障碍物/城墙
    if attack_target.has_meta("is_wooden_wall"):
        var _atk = get_atk() * GlobalNode._mod_get_facility_damage_mult(self)
        if attack_target.has_meta("is_arrow_tower"):
            var _tidx: int = attack_target.get_meta("tower_idx", -1)
            if _tidx >= 0 and _mod_tower_hps_safe(_tidx):
                GlobalNode._mod_damage_arrow_tower(_tidx, _atk)
        elif attack_target.has_meta("is_small_wooden_wall"):
            var _sidx: int = attack_target.get_meta("small_wall_idx", -1)
            if _sidx >= 0 and _mod_small_wall_hps_safe(_sidx):
                GlobalNode._mod_damage_small_wall_by_arrow(_sidx, _atk)
        else:
            if GlobalNode._mod_is_wooden_wall_alive():
                GlobalNode._mod_damage_wooden_wall_by_arrow(_atk)
        return

    # 即时命中 — 对普通士兵
    # 光束攻击无视盾牌格挡 (_is_ignore_block=true), 直线光束无法被盾牌拦截
    # 注意: 不调用 update_hit_ratio_by_min_max, 因为床弩未设 hit_ratio_min/max 会导致命中率被清零
    # 保留基础命中率(0.7), 仍可miss, 仍受防御力减伤, 不是真伤
    attack_target.hurt(
        get_atk(), bs_soldier_prop.get_attack_type(),
        self,
        attack_target.global_position - self.global_position,
        bs_soldier_prop.weapon_special_attr_dic,
        false,
        true
    )

func _mod_tower_hps_safe(_idx: int) -> bool:
    if _idx < 0 or _idx >= GlobalNode._mod_tower_hps.size():
        return false
    return GlobalNode._mod_tower_hps[_idx] > 0

func _mod_small_wall_hps_safe(_idx: int) -> bool:
    if _idx < 0 or _idx >= GlobalNode._mod_small_wall_hps.size():
        return false
    return GlobalNode._mod_small_wall_hps[_idx] > 0

func _launch_flyer():
    if CommonUtils.is_null(attack_target):
        return

    var flyer_instance: Flyer
    var _is_lethal_strike_flyer: = false
    if CommonUtils.prob_true(bs_soldier_prop.lethal_strike_5000_rate):
        # 致命一击特效箭带拖尾粒子, 不入对象池(复用易出状态残留)
        flyer_instance = FLYER_WITH_TRAIL_SCENE.instantiate()
        _is_lethal_strike_flyer = true
    else:
        # 性能优化: 普通箭矢从对象池复用
        flyer_instance = Flyer.get_from_pool(flyer_node)


    GlobalNode.battle_scene.add_flyer(flyer_instance)

    var _flyer_target: Vector2
    if is_instance_valid(attack_target) and attack_target.has_meta("is_wooden_wall"):
        _flyer_target = attack_target.global_position
    else:
        _flyer_target = attack_target.get_hurt_box_position()
    var _flyer_velocity: Vector2 = Vector2.ZERO
    if is_instance_valid(attack_target) and not attack_target.has_meta("is_wooden_wall"):
        _flyer_velocity = attack_target.velocity
    flyer_instance.init(

        _get_flyer_start_position(), 
        _flyer_target, 
        BSSoldierConstants.BS_BGROUP_ENUM.get(bs_bgroup).against, 

        _flyer_velocity, 


        self, 
        is_mobile_shooting_action
    )

    if _is_lethal_strike_flyer:
        flyer_instance.set_atk(5000)

    flyer_instance.launch()

    bs_soldier_prop.plus_shot_count(-1)
    match bs_soldier_prop.get_main_weapon_stype():
        WeaponTypeConstants.STYPE_ENUM.TH_BOW:
            _play_main_sfx(0)
        WeaponTypeConstants.STYPE_ENUM.TH_CROSSBOW:
            _play_main_sfx(2)
        WeaponTypeConstants.STYPE_ENUM.OH_THROW:
            _play_attack_throw_sfx()


func _init_all_skin():

    _handle_cavalry_sprite()

    _init_body_skin()
    _init_weapon_skin()

    _update_injured_effect()

func _handle_cavalry_sprite():
    var _vframes = BSSoldierConstants.INFANTRY_SPRITE_CONFIG.vframe
    if bs_soldier_prop.ic_type == BSSoldierConstants.IC_TYPE.INFANTRY:
        infantry_water_mask_node = _create_water_mask_node("InfantryWaterMask", INFANTRY_WATER_MASK_TEXTURE, shape_node)
    else:
        cavalry_water_mask_node = _create_water_mask_node("CavalryWaterMask", CAVALRY_WATER_MASK_TEXTURE, shape_node)
        b_cavalry_water_mask_node = _create_water_mask_node("BCavalryWaterMask", B_CAVALRY_WATER_MASK_TEXTURE, shape_bottom_node)

        _vframes = BSSoldierConstants.CAVALRY_SPRITE_CONFIG.vframe


        var _position_update: = BSSoldierConstants.CAVALRY_SPRITE_CONFIG.position_update + Vector2(0, - bs_soldier_prop.character_y_plus)
        shape_node.position += _position_update
        back_shape_node.position += _position_update
        shape_bottom_node.position += _position_update
        hurt_box_node.position += _position_update
        damage_root_node.position += _position_update
        body_effect_root_node.position += _position_update
        _cavalry_position_update = _position_update
        if hero_tag_node != null:
            hero_tag_node.position += _position_update
        change_weapon_tag_root_node.position += _position_update
        chat_root_node.position += _position_update

        shape_bottom_node.position.y += bs_soldier_prop.character_y_plus


        horse_collision_area_node.position -= _position_update
        focus_effect_root_node.position -= _position_update
        cavalry_water_mask_node.position -= _position_update
        b_cavalry_water_mask_node.position -= _position_update


        horse_node.show()
        if bs_soldier_prop.is_harmour_match:
            harmour_node.show()
        else:
            harmour_node.hide()


        CommonUtils.update_texture2(shadow_node, SoldierPartUtils.get_cavalry_t_path(shadow_node.texture.get_path()))
        CommonUtils.update_texture2(choose_effect_node, SoldierPartUtils.get_cavalry_t_path(choose_effect_node.texture.get_path()))

    body_node.vframes = _vframes
    hair_node.vframes = _vframes
    armour_node.vframes = _vframes
    helmet_node.vframes = _vframes
    vice_weapon_node.vframes = _vframes
    main_weapon_node.vframes = _vframes
    bmain_weapon_node.vframes = _vframes
    blood_node.vframes = _vframes
    horse_node.vframes = _vframes
    harmour_node.vframes = _vframes

func _init_body_skin():
    CommonUtils.update_texture(body_node, bs_soldier_prop.body_json)
    CommonUtils.update_texture(hair_node, bs_soldier_prop.hair_json)
    CommonUtils.update_texture(armour_node, bs_soldier_prop.armour_json)
    CommonUtils.update_texture(helmet_node, bs_soldier_prop.helmet_json)
    CommonUtils.update_texture(horse_node, bs_soldier_prop.horse_json)
    CommonUtils.update_texture(harmour_node, bs_soldier_prop.harmour_json)

    if SoldierUtils.is_hero(self) and not GlobalPlayerConfig.is_show_hero_helmet_in_battle_scene:
        helmet_node.hide()

func _init_weapon_skin(_change_weapon_uid = null):
    CommonUtils.update_texture(main_weapon_node, bs_soldier_prop.main_weapon_json)
    CommonUtils.update_texture(bmain_weapon_node, bs_soldier_prop.main_weapon_json)
    CommonUtils.update_texture(vice_weapon_node, bs_soldier_prop.vice_weapon_json)

    # MOD: 太刀飞鹰的战斗刀身贴图 = 其 t_path 自有文件(th_blunt_0008.png, 玩家精灵表切帧),
    # 与所有武器走完全相同的 update_texture 加载路径, 此处无需任何贴图替换/重着色逻辑

    if bs_soldier_prop.b_vice_weapon_json != null:
        CommonUtils.update_texture(b_shield_node, bs_soldier_prop.b_vice_weapon_json, "bs_t_path")
        b_shield_node.show()
        # 观感修复配套: 战斗中换武器会改变背盾显隐, 同步LOD备份,
        # 防止之后回LOD0时用降级前的旧备份覆盖新装备状态(背盾莫名消失/残留)
        if _lod_visible_backup.has("b_shield_node"):
            _lod_visible_backup["b_shield_node"] = true
        # MOD: l_shield(巨盾)类型渲染到角色前方, 避免被角色身体遮挡
        var _b_vice_stype = WeaponTypeConstants.get_stype(bs_soldier_prop.b_vice_weapon_json.get("uid", ""))
        if _b_vice_stype == "l_shield":
            b_shield_node.z_index = 5
        else:
            b_shield_node.z_index = 0
    else:
        b_shield_node.hide()
        if _lod_visible_backup.has("b_shield_node"):
            _lod_visible_backup["b_shield_node"] = false


    if _change_weapon_uid != null:
        _create_change_weapon_tag(_change_weapon_uid)

    if body_direction == CommonConstants.DIRECTION_ENUM.LEFT:
        if bmain_weapon_node.visible and bs_soldier_prop.is_th_weapon():
            main_weapon_node.show()
            bmain_weapon_node.hide()
            vice_weapon_node.position = origin_vice_weapon_node_position
        elif not bmain_weapon_node.visible and bs_soldier_prop.is_oh_weapon():
            main_weapon_node.hide()
            bmain_weapon_node.show()
            vice_weapon_node.position += Vector2(-4, 0)







# 附近两三人可以合击，更多人时把同一战线上的空闲对手让给后续士兵。
# 分值以像素为单位。真正能打到的目标始终优先，避免近战转身去追远敌。
const MELEE_LOCAL_RADIUS := 88.0
const TARGET_ENEMIES := ["bs_enemy"]
const TARGET_ALLIES := ["bs_player", "bs_teammate"]

func _nearby_melee_target(origin: Vector2, reach: float, radius: float, enemy_side: bool) -> BSSoldier:
    var battle: BattleScene = GlobalNode.battle_scene
    var grid := battle.get_melee_grid(enemy_side)
    # 只对本阵营的有效敌人保留锁定。贴身可直接出手时不再绕行。
    # 还在行军且目标在前排时，沿原方向接近。进入冲锋准备距离后重新评估。
    if is_charge and is_instance_valid(attack_target) and attack_target is BSSoldier:
        var current: BSSoldier = attack_target
        if current.living_status == BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE \
        and current.enemy_attack_intent_count <= 3 and enemy_group_list.has(current.bs_group):
            var distance := origin.distance_to(current.global_position)
            if distance < reach and current.attack_target == self:
                return current
            var front := origin.distance_to(origin.clamp(grid.bounds.position, grid.bounds.end))
            if front > BSSoldierConfig.LANCE_MOVE_MAX_DISTANCE + 60.0 \
            and distance <= front + 190.0:
                return current
    var key := Vector2i((origin / BattleScene.MeleeGrid.CELL).floor())
    # 近敌条件接近时往敌军主力一侧靠。彼此锁定的骑兵可使用现有的近距离转向规则。
    var toward_line := (grid.center - origin).normalized()
    var limit_sq := radius * radius
    var reach_sq := reach * reach
    var best: BSSoldier = null
    var best_score := INF
    for dx in range(-1, 2):
        for dy in range(-1, 2):
            var bucket = grid.cells.get(key + Vector2i(dx, dy))
            if bucket == null:
                continue
            for enemy: BSSoldier in bucket:
                if not is_instance_valid(enemy) or enemy.living_status != BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
                    continue
                var d2 := origin.distance_squared_to(enemy.global_position)
                if d2 >= limit_sq:
                    continue
                if not is_charge and ((enemy.collision_layer & select_collision_mask) == 0 or enemy.collision_shape_2d_node.disabled):
                    continue
                var same: bool = enemy == attack_target
                var others: int = enemy.enemy_attack_intent_count - int(same)
                var score := sqrt(d2)
                if d2 >= reach_sq:
                    score += MELEE_LOCAL_RADIUS * 3.0
                score -= (enemy.global_position - origin).dot(toward_line) * 0.6
                if enemy.attack_target == self:
                    score -= 38.0
                if same:
                    score -= 12.0
                if others == 1 or others == 2:
                    score -= 8.0
                elif others >= 3:
                    score += mini(others - 2, 3) * 16.0
                if score < best_score:
                    best = enemy
                    best_score = score
    return best

func _can_search_nearby(reach: int) -> bool:
    if not is_use_melee_weapon() or is_mobile_shooting_action or reach > MELEE_LOCAL_RADIUS \
    or guard_rect.has_area() or GlobalNode._mod_is_wooden_wall_alive():
        return false
    return (select_collision_mask == 32 and enemy_group_list == TARGET_ENEMIES) \
        or (select_collision_mask == 1 and enemy_group_list == TARGET_ALLIES)

# 15 Hz 下两次完整索敌相隔 4 秒。追击途中仅检查一次身边的敌人，
# 找不到时继续原目标，不扩大搜索，也不切换状态或播放动画。
func check_nearby_opponent() -> void:
    if not (attack_target is BSSoldier):
        return
    var d2 := global_position.distance_squared_to(attack_target.global_position)
    if d2 < 150.0 * 150.0 or d2 > 550.0 * 550.0:
        return
    var reach: int = get_attack_range()
    if not _can_search_nearby(reach) or get_main_weapon_json().btype == WeaponTypeConstants.WEAPON_BTYPE_ENUM.OH_LANCE:
        return
    var radius := MELEE_LOCAL_RADIUS if is_charge else minf(MELEE_LOCAL_RADIUS, get_want_attack_range())
    var opponent := _nearby_melee_target(global_position, reach, radius, select_collision_mask == 32)
    if opponent != null and opponent != attack_target:
        _set_attack_target(opponent)

func _physics_shape_search(_search_range):
    var _origin := global_position
    var _range: int = get_attack_range()
    var use_grid := _can_search_nearby(_range)
    if use_grid:
        var radius := MELEE_LOCAL_RADIUS if is_charge else minf(MELEE_LOCAL_RADIUS, _search_range)
        var local := _nearby_melee_target(_origin, _range, radius, select_collision_mask == 32)
        if local != null:
            return local

    # 近处无合适对手时，沿用原搜索范围、碰撞层与围攻人数权重。
    var candidates: Array
    if is_charge:
        var battle: BattleScene = GlobalNode.battle_scene
        if enemy_group_list == TARGET_ENEMIES:
            candidates = battle.living_enemy_soldier_node_list
        elif enemy_group_list == TARGET_ALLIES and battle.living_teammate_soldier_node_list.is_empty():
            candidates = battle.living_player_soldier_node_list
        else:
            candidates = battle.list_search_target_soldier_node(enemy_group_list)
    else:
        search_physics_shape_query_parameters2d_node.set_shape(search_circle_shape)
        search_physics_shape_query_parameters2d_node.collision_mask = select_collision_mask
        search_circle_shape.radius = _search_range
        search_physics_shape_query_parameters2d_node.transform = Transform2D(0, _origin)
        candidates = direct_space_state.intersect_shape(search_physics_shape_query_parameters2d_node, 1000)

    var toward_line := Vector2.ZERO
    if use_grid:
        var grid: BattleScene.MeleeGrid = GlobalNode.battle_scene.get_melee_grid(select_collision_mask == 32)
        toward_line = (grid.center - _origin).normalized()
    var reach_sq := _range * _range
    var best = null
    var best_score := INF
    for entry in candidates:
        var candidate = entry if is_charge else entry.collider
        var pos: Vector2
        var intent: int
        if candidate is BSSoldier:
            var unit: BSSoldier = candidate
            if unit.living_status != BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
                continue
            pos = unit.global_position
            intent = unit.enemy_attack_intent_count
        else:
            if not SoldierUtils.is_living_by_soldier_node(candidate):
                continue
            pos = candidate.global_position
            var count_value = candidate.get("enemy_attack_intent_count")
            intent = 0 if count_value == null else count_value
        var d2 := _origin.distance_squared_to(pos)
        if is_charge and d2 < reach_sq:
            return candidate
        # 围攻惩罚非负，光是距离就已不占优时跳过开方。相同整数分数保留原顺序。
        if d2 >= best_score * best_score:
            continue
        var score := int(sqrt(d2)) + maxi(0, intent - 2) * 250
        if use_grid:
            # 只给脱离主战团的追击增加代价，不缩小索敌范围。
            score += clampi(int(-(pos - _origin).dot(toward_line)), 0, 220)
        if score < best_score:
            best = candidate
            best_score = score
    return best


func _get_attack_inverse_weight(enemy_attack_intent_count: int, _position: Vector2) -> int:
    var _result: = 0
    if enemy_attack_intent_count > 2:
        _result += (enemy_attack_intent_count - 2) * 250



    return _result + global_position.distance_to(_position)

func _flyer_adhering(_flyer_node):
    # 性能优化: 插箭特效从对象池复用(每支命中箭不再instantiate/queue_free)
    var flyer_adhering_instance: FlyerAdhering = FlyerAdhering.get_from_pool(flyer_adhering_node)
    CommonUtils.reparent_if_needed(flyer_adhering_instance, flyer_root_node)
    flyer_adhering_instance.init(_flyer_node, shape_node.scale)
    _flyer_node.destory()



func _maybe_change_weapon_remote_to_close_in() -> bool:
    if not bs_soldier_prop.is_use_remote_switch and prepare_action == null:
        return false

    # MOD: 某些武器禁止切换近战（如床弩），无论距离多近都只用远程
    if bs_soldier_prop.main_weapon_json != null:
        var _melee_forbid: bool = bs_soldier_prop.main_weapon_json.get("melee_forbid", false)
        if _melee_forbid:
            return false

    change_weapon_to_close_in()




    return true

func _change_weapon(_user_type_enum = null):
    var _result = bs_soldier_prop.choose_weapon(_user_type_enum)
    var _change_weapon_uid = _get_change_weapon_uid(_result)

    _init_weapon_skin(_change_weapon_uid)

func _get_change_weapon_uid(_result):
    var _change_weapon_uid = null
    if _result.old != null and _result.old != _result.new:
        _change_weapon_uid = _result.new

    return _change_weapon_uid


func _raise_dust_effect():
    var _direction_opposite = (move_direction == CommonConstants.DIRECTION_ENUM.LEFT)
    if in_water:
        GlobalNode.battle_scene.call_deferred(
            "_add_effect", 
            BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.CAVALRY_SPLASH_EFFECT, 
            self.to_global(Vector2(0, -8)), _direction_opposite
        )
    else:
        GlobalNode.battle_scene.call_deferred("add_horse_raise_dust", self.to_global(Vector2(0, -8)), _direction_opposite)


func _raise_dust_walk_effect():
    if in_water:
        var _direction_opposite = (move_direction == CommonConstants.DIRECTION_ENUM.LEFT)
        GlobalNode.battle_scene.call_deferred(
            "_add_effect", 
            BSSoldierConstants.SOLDIER_BODY_EFFECT_NAME_ENUM.INFANTRY_SPLASH_EFFECT, 
            self.to_global(Vector2(0, -8)), 
            _direction_opposite
        )
    else:
        pass



func _on_hurt_box_area_entered(_area):
    var _flyer_node: Flyer = _area.owner
    _flyer_node.stop()

    var _direction_vector = Vector2.RIGHT
    if move_direction == CommonConstants.DIRECTION_ENUM.LEFT:
        _direction_vector = Vector2.LEFT

    hurt(
        _flyer_node.atk, WeaponTypeConstants.ATTACK_TYPE_ENUM.REMOTE, 

        _flyer_node.origin_soldier_node, 
        _flyer_node.target_point - _flyer_node.init_point, 
        _flyer_node.weapon_special_attr_dic
    )

    _flyer_adhering(_flyer_node)


func _on_flee_timer_timeout():

    if not SoldierUtils.is_living_by_soldier_node(self):
        return

    handle_flee_success()


func _on_area_2d_body_entered(body):
    # MOD修复: 布阵阶段骑兵骑枪碰撞不造成伤害
    if GlobalNode.battle_scene.scene_mode == BattleConstants.BATTLE_SCENE_MODE_ENUM.FORMATION_MODE:
        return
    var _knock_length = velocity.length() * 0.5
    if [
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_MOVE,
        BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.LANCE_PACK_UP,
    ].has(status_machine_node.get_action_status()):

        if body.get_action_status() == BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.SET_PIKE:
            pass
        else:
            _knock_length = velocity.length()

            body.hurt(
                50, WeaponTypeConstants.ATTACK_TYPE_ENUM.CLOSE_IN, 
                self, body.global_position - global_position
            )

    if SoldierUtils.is_infantry(body.bs_soldier_prop):
        body.be_knock_back((body.global_position - global_position).normalized() * _knock_length)


# ==================== MOD: 恐惧系统 ====================

# 恐惧套装装备UID列表（4件防具）
const MOD_FEAR_SET_UIDS = ["armour_0105", "helmet_0132", "shoe_0084", "shoulder_0072"]
# INTEG: 删除重复的「恐惧武器UID」注释（t16 引入，集成预备清单第 2 条第 ② 项）
# 恐惧武器UID
const MOD_FEAR_WEAPON_UID = "th_blunt_0006"

# BAL: ①征伐骑士只削数值保关系-100 — 恐惧数值削弱(5.0→6.0)：伤害转化 ÷3.5→÷8.75、击杀恐惧 50→20、逃跑恐惧 125→50
# 注意：征伐骑士现在对所有队伍完全中立（TeamUtils 的 BLACK_MOON_PAPACY 段返回 0），不会主动追击玩家
const MOD_FEAR_SET_DAMAGE_DIVISOR: = 8.75
const MOD_FEAR_SET_KILL_FEAR_ADD: = 20.0
const MOD_FEAR_SET_FLEE_FEAR_ADD: = 50.0
# 征伐骑士三阶段恐惧光环：以当前攻击目标为圆心 200 半径内，只恐惧最近的 15 个非英雄单位
const MOD_BOSS_FEAR_AURA_UNIT_LIMIT: = 15
const MOD_BOSS_FEAR_AURA_RADIUS: = 200.0

# 检查士兵是否穿有任意恐惧装备（防具、盾牌或武器）
func _mod_has_fear_equipment() -> bool:
    return _mod_count_fear_equipment(self) > 0 or _mod_has_fear_weapon() or _mod_has_fear_shield()

# 检查士兵是否持有恐惧盾牌
func _mod_has_fear_shield() -> bool:
    var _shield_uid = "oh_shield_0037"
    # 从 simple_json 检测
    if simple_json.has("vice_weapon"):
        var _equip = simple_json["vice_weapon"]
        if _equip != null and _equip is Dictionary and _equip.has("uid"):
            if _equip["uid"] == _shield_uid:
                return true
    # 从 bs_soldier_prop 补充检测
    if bs_soldier_prop != null:
        if bs_soldier_prop.vice_weapon_json != null and bs_soldier_prop.vice_weapon_json.get("uid", "") == _shield_uid:
            return true
        if bs_soldier_prop.b_vice_weapon_json != null and bs_soldier_prop.b_vice_weapon_json.get("uid", "") == _shield_uid:
            return true
    return false

# 检查士兵是否持有恐惧武器
func _mod_has_fear_weapon() -> bool:
    # 从 simple_json 检测武器
    if simple_json.has("weapon"):
        var _equip = simple_json["weapon"]
        if _equip != null and _equip is Dictionary and _equip.has("uid"):
            if _equip["uid"] == MOD_FEAR_WEAPON_UID:
                return true
    # 从 bs_soldier_prop 补充检测
    if bs_soldier_prop != null:
        if bs_soldier_prop.main_weapon_json != null and bs_soldier_prop.main_weapon_json.get("uid", "") == MOD_FEAR_WEAPON_UID:
            return true
        if bs_soldier_prop.vice_weapon_json != null and bs_soldier_prop.vice_weapon_json.get("uid", "") == MOD_FEAR_WEAPON_UID:
            return true
    return false

# 统计士兵穿戴的恐惧套装件数
# 同时检查 simple_json 和 bs_soldier_prop 两条路径，确保 shoe/shoulder 也能检测到
func _mod_count_fear_equipment(_soldier_node: BSSoldier) -> int:
    var _count = 0
    # 路径1: 从 simple_json 检测（适用于所有装备槽位）
    var _fields = ["armour", "helmet", "shoe", "shoulder", "vice_weapon"]
    for _field in _fields:
        if _soldier_node.simple_json.has(_field):
            var _equip = _soldier_node.simple_json[_field]
            if _equip != null and _equip is Dictionary and _equip.has("uid"):
                if _equip["uid"] in MOD_FEAR_SET_UIDS:
                    _count += 1
    # 路径2: 如果 simple_json 没检测到，从 bs_soldier_prop 补充检测 armour/helmet/shoe/shoulder
    if _count == 0 and _soldier_node.bs_soldier_prop != null:
        if _soldier_node.bs_soldier_prop.armour_json != null and _soldier_node.bs_soldier_prop.armour_json.get("uid", "") in MOD_FEAR_SET_UIDS:
            _count += 1
        if _soldier_node.bs_soldier_prop.helmet_json != null and _soldier_node.bs_soldier_prop.helmet_json.get("uid", "") in MOD_FEAR_SET_UIDS:
            _count += 1
        if _soldier_node.bs_soldier_prop.shoe_json != null and _soldier_node.bs_soldier_prop.shoe_json.get("uid", "") in MOD_FEAR_SET_UIDS:
            _count += 1
        if _soldier_node.bs_soldier_prop.shoulder_json != null and _soldier_node.bs_soldier_prop.shoulder_json.get("uid", "") in MOD_FEAR_SET_UIDS:
            _count += 1
    return _count

# 对同队所有存活士兵增加恐惧值
func _mod_add_fear_to_team(_amount: float):
    var _groups = ["bs_player", "bs_enemy", "bs_teammate"]
    for _group_name in _groups:
        for _node in get_tree().get_nodes_in_group(_group_name):
            if _node is BSSoldier and _node.bs_group == self.bs_group:
                if _node != self and SoldierUtils.is_living_by_soldier_node(_node):
                    _node.mod_fear_value += _amount

# ==================== BOSS三阶段系统 ====================

# BOSS阶段转换 — 模拟死亡后复活
# 一阶段死亡→4秒复活, 二阶段死亡→6秒复活
func _mod_boss_phase_transition():
    _set_attack_target(null)
    # 立即设置新血量, 防止tween期间hp=0被其他逻辑误判
    if mod_boss_phase == 2:
        hp = mod_boss_original_hp_max * 4
        bs_soldier_prop.hp_max = mod_boss_original_hp_max * 4
    elif mod_boss_phase == 3:
        hp = mod_boss_original_hp_max
        bs_soldier_prop.hp_max = mod_boss_original_hp_max
    elif mod_boss_phase == 4:
        # 四阶段: 正常血量
        hp = mod_boss_original_hp_max
        bs_soldier_prop.hp_max = mod_boss_original_hp_max
    # 模拟死亡: 设置living_status=DEATH, 让敌方AI认为BOSS已死, 不再选中/追踪
    living_status = BSSoldierConstants.LIVING_STATUS_ENUM.DEATH
    # 清除所有正以BOSS为攻击目标的敌方士兵的目标
    _clear_enemy_targets()
    # 关闭碰撞和hurt_box, 确保转换期间不被攻击且不被物理检测到
    collision_shape_2d_node.set_deferred("disabled", true)
    hurt_box_node.set_deferred("monitoring", false)
    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
    var _phase_name = "未知"
    var _resurrect_delay: float = 3.2  # 默认延迟(总时间4秒=0.4淡出+3.2间隔+0.4淡入)
    if mod_boss_phase == 2:
        _phase_name = "二阶段(血量x4)"
        _resurrect_delay = 3.2  # 总计4秒复活
    elif mod_boss_phase == 3:
        _phase_name = "三阶段(攻击x3+恐惧光环+50%无视攻击+减敌方3士气)"
        _resurrect_delay = 5.2  # 总计6秒复活
    elif mod_boss_phase == 4:
        _phase_name = "四阶段(正常状态+每2秒隐身1.2秒)"
        _resurrect_delay = 5.2  # 总计6秒复活
    print("[Mod] BOSS征伐骑士进入第", mod_boss_phase, "阶段: ", _phase_name, ", hp=", hp, ", 复活延迟=", _resurrect_delay + 0.8, "秒")
    # 隐身模拟死亡, 等待延迟后复活
    var _tween = get_tree().create_tween()
    _tween.tween_property(self, "modulate:a", 0.0, 0.4)
    _tween.tween_interval(_resurrect_delay)
    _tween.tween_property(self, "modulate:a", 1.0, 0.4)
    _tween.tween_callback(_mod_boss_apply_phase)

# BOSS应用阶段效果 — 复活并设置新属性
func _mod_boss_apply_phase():
    # 恢复存活状态: 让敌方AI重新能检测到BOSS
    living_status = BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE
    # 恢复碰撞和hurt_box
    hurt_box_node.set_deferred("monitoring", true)
    collision_shape_2d_node.set_deferred("disabled", false)
    if mod_boss_phase == 3:
        # 三阶段: 3倍攻击 (50%无视攻击在hurt函数中判定)
        bs_soldier_prop.atk = bs_soldier_prop.atk * 3
    elif mod_boss_phase == 4:
        # 四阶段: 正常攻击力 (隐身机制在_process中处理)
        bs_soldier_prop.atk = mod_boss_original_atk
    # 更新血条显示
    if bs_soldier_avatar_tag_instance != null:
        bs_soldier_avatar_tag_instance.update_progress(bs_soldier_prop.hp_max, hp)
    mod_boss_invulnerable = false
    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.IDLE)
    print("[Mod] BOSS征伐骑士复活完成, phase=", mod_boss_phase, ", hp=", hp, ", pos=", global_position)

# BOSS阶段转换时清除所有正以BOSS为目标的敌方士兵的攻击目标
# 配合living_status=DEATH, 让敌方AI彻底认为BOSS已死
func _clear_enemy_targets():
    var _groups = ["bs_player", "bs_teammate"]
    for _group_name in _groups:
        for _node in get_tree().get_nodes_in_group(_group_name):
            if _node is BSSoldier and _node.bs_group != self.bs_group:
                if _node.attack_target == self:
                    _node._set_attack_target(null)

# BOSS三/四阶段恐惧光环 — 按星级叠恐惧 + 减敌方3士气 (削弱: 原固定100恐惧/秒+减10士气)
# 五星以下士兵: 每秒叠 40~80 | 五星及以上士兵: 每秒叠 35~60
func _mod_boss_fear_aura():
    # 恐惧光环：以当前攻击目标为圆心 200 半径内只恐惧最近的 15 个非英雄单位（英雄免疫）
    if attack_target != null and is_instance_valid(attack_target) and attack_target is BSSoldier:
        var _center: Vector2 = attack_target.global_position
        var _candidate_list: Array = []
        var _groups = ["bs_player", "bs_teammate"]
        for _group_name in _groups:
            for _node in get_tree().get_nodes_in_group(_group_name):
                if not (_node is BSSoldier):
                    continue
                if _node.bs_group == self.bs_group:
                    continue
                if not SoldierUtils.is_living_by_soldier_node(_node):
                    continue
                # 英雄免疫恐惧
                if _node.is_hero():
                    continue
                if _node.global_position.distance_to(_center) > MOD_BOSS_FEAR_AURA_RADIUS:
                    continue
                _candidate_list.append(_node)

        _candidate_list.sort_custom(func(_a, _b):
            return _a.global_position.distance_squared_to(_center) < _b.global_position.distance_squared_to(_center)
        )

        var _limit: int = mini(_candidate_list.size(), MOD_BOSS_FEAR_AURA_UNIT_LIMIT)
        for _i in range(_limit):
            var _node = _candidate_list[_i]
            # 削弱征伐骑士: 恐惧值按目标星级随机叠加, 高星士兵更难被恐惧
            if _node.bs_soldier_prop.star >= 5:
                _node.mod_fear_value += randf_range(35.0, 60.0)
            else:
                _node.mod_fear_value += randf_range(40.0, 80.0)
    if GlobalNode.battle_scene != null and is_instance_valid(GlobalNode.battle_scene):
        GlobalNode.battle_scene._update_morale(BSSoldierConstants.BS_GROUP_ENUM.PLAYER_GROUP, -3.0)
        GlobalNode.battle_scene._update_morale(BSSoldierConstants.BS_GROUP_ENUM.TEAMMATE_GROUP, -3.0)

# BOSS三阶段最终死亡 — 5秒延迟后真正执行死亡流程
func _mod_boss_final_death():
    print("[Mod] BOSS征伐骑士最终死亡, 执行死亡流程")
    mod_boss_invulnerable = false
    hp = 0
    # 不掉装备不可俘虏
    equipment_capture_prob = 0.0
    change_status(BSSoldierConstants.BS_SOLDIER_ACTION_ENUM.DIEING)


# ================= 性能优化: LOD分级 + 距离裁剪 (纯视觉) =================
# 屏幕外: 完全隐藏; 屏幕内按距离三档:
#   LOD0 近距全细节 / LOD1 中距去杂项(影子血迹副武器盾) / LOD2 远距只留身体(骑兵留马)
# 动画冻结机制已整体移除: 旧实现写的属性名 playback_speed 是Godot 3旧名,
# Godot 4动画节点已改名 speed_scale, 读写当场报运行时错误——冻结从未生效,
# 只在每次进出屏幕时刷一串报错。不修复而直接移除的原因: 冻结若真正生效,
# 屏外士兵攻击动画的方法轨道("放箭"回调)将永不触发, 弓箭手离屏哑火,
# 属于削实际效果; 距离裁剪只保留隐藏与部件裁剪, 动画一律照常播放
# 加固点: LOD0恢复用"显隐备份"而非无条件show, 避免覆盖英雄头盔隐藏/骑兵马甲等特例状态

# LOD降级前的部件显隐备份(回LOD0时精确还原)
var _lod_visible_backup: Dictionary = {}
# 缺陷修复(站尸复活): 恐惧装备/征伐骑士等"死亡后整体消失"的士兵在此挂标记,
# 距离裁剪系统对其完全豁免——否则士兵移出屏幕再回来时,
# _update_visibility_by_distance 会无条件 self.visible = true,
# 把本该消失的尸体重新显示出来(冻结在阵亡姿势的"站尸")
var _mod_death_hidden: bool = false
# 可见半径缓存(视口尺寸与zoom不变时免重复开方)
var _radius_cache_zoom: float = -1.0
var _radius_cache_default_zoom: float = -1.0
var _radius_cache_viewport: Vector2 = Vector2(-1, -1)
var _radius_cache_values: Array = []

# BUGFIX-LOD: 合成渲染模式下 LOD 必须完全让位——合成器把部件 visible 全压 false 并记 want_visible,
# LOD 再直接写 visible 会触发 visibility_changed 把 want_visible 改成 false(士兵装备永久消失),
# 且 LOD 备份快照到的全是 false(备份污染)。5.0 无合成器、6.0x 无 LOD, 是本次叠加才产生的冲突。
var _mod_composite_renderer = null

func _mod_is_composite_mode() -> bool:
    if _mod_composite_renderer == null or not is_instance_valid(_mod_composite_renderer):
        if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
            return false
        _mod_composite_renderer = GlobalNode.battle_scene.get_node_or_null("SoldierBodyCompositeRenderer")
    if _mod_composite_renderer == null:
        return false
    return _mod_composite_renderer.is_runtime_enabled()

func _update_visibility_by_distance():
    # BUGFIX-LOD: 合成渲染接管后跳过 LOD(否则装备层被永久隐藏+备份污染)
    if _mod_is_composite_mode():
        return
    # 缺陷修复(站尸复活): 死亡后整体消失的士兵不再参与距离裁剪,
    # 防止移出屏幕再回来时被无条件恢复显示(见 _mod_death_hidden 注释)
    if _mod_death_hidden:
        return
    var camera = GlobalNode.battle_scene.common_camera_node if (GlobalNode.battle_scene != null and is_instance_valid(GlobalNode.battle_scene)) else null
    if camera == null:
        if _is_out_of_range:
            self.visible = true
            _is_out_of_range = false
        _apply_lod(0)
        return

    # 性能优化: 半径计算结果缓存, zoom/视口尺寸变化时才重算
    # (缺陷修复: 视口尺寸纳入缓存键——窗口中途拉大后旧半径偏小,
    #  新出现在屏幕边缘的士兵会被错误裁剪成隐形)
    var viewport_size = get_viewport_rect().size
    if _radius_cache_zoom != camera.zoom.x or _radius_cache_default_zoom != _default_zoom or _radius_cache_viewport != viewport_size:
        # 三个可见半径: 最大缩放/默认缩放/最小缩放(缩放越小视野越大, 半径越大)
        _radius_cache_values = [
            _calc_visible_radius(viewport_size, camera.max_zoom),
            _calc_visible_radius(viewport_size, _default_zoom),
            _calc_visible_radius(viewport_size, camera.min_zoom)
        ]
        _radius_cache_zoom = camera.zoom.x
        _radius_cache_default_zoom = _default_zoom
        _radius_cache_viewport = viewport_size
    var r_max = _radius_cache_values[0]
    var r_default = _radius_cache_values[1]
    var r_min = _radius_cache_values[2]

    var dist = global_position.distance_to(camera.global_position)

    # 缺陷修复(边界抖动): 迟滞带判定——已隐藏的士兵要回到 r_min 内才恢复,
    # 未隐藏的要超出 r_min+64 才隐藏; 两个阈值之间(64px带内)保持原状态,
    # 边界上的士兵不再高频显隐振荡(隐藏态每物理帧检查也只做一次距离比较)
    if _is_out_of_range:
        if dist <= r_min:
            self.visible = true
            _is_out_of_range = false
            _apply_lod_by_distance(dist, r_max, r_default)
    else:
        if dist > r_min + VISIBILITY_HYSTERESIS_MARGIN:
            # 屏幕外: 隐藏(纯视觉裁剪, 动画照常播放, 状态变化时才执行)
            self.visible = false
            _is_out_of_range = true
        else:
            # 屏幕内按距离分档
            _apply_lod_by_distance(dist, r_max, r_default)

# 按距离套用LOD档位(近=0/中=1/远=2)
func _apply_lod_by_distance(_dist: float, _r_max: float, _r_default: float):
    if _dist <= _r_max:
        _apply_lod(0)
    elif _dist <= _r_default:
        _apply_lod(1)
    else:
        _apply_lod(2)

# 视口矩形对角线一半(该距离内必然可见)
func _calc_visible_radius(_viewport_size: Vector2, _zoom_val: float) -> float:
    var half_w = (_viewport_size.x / 2) / _zoom_val
    var half_h = (_viewport_size.y / 2) / _zoom_val
    return sqrt(half_w * half_w + half_h * half_h)

func _apply_lod(level: int):
    if _lod_level == level:
        return
    _lod_level = level
    match level:
        0:
            _set_lod_0()
        1:
            _set_lod_1()
        2:
            _set_lod_2()

# LOD降级前备份部件显隐状态
# 缺陷修复: 不备份/不管理 choose_effect_node(选中圈)——它由玩家选择操作驱动
# (choose()/unchoose()), LOD恢复旧值会让已选中的士兵丢失选中圈
func _backup_lod_visible():
    if not _lod_visible_backup.is_empty():
        return
    var _node_names = ["hair_node", "armour_node", "helmet_node", "vice_weapon_node", "b_shield_node", "shadow_node", "harmour_node", "horse_node"]
    for _node_name in _node_names:
        var _node = get(_node_name)
        if _node != null:
            _lod_visible_backup[_node_name] = _node.visible

# LOD0: 按备份还原全细节(血迹按当前伤势推导, 不吃备份——降级期间受伤也要正确显示)
# 缺陷修复: 还原后清空备份——下次降级重新快照, 避免战斗中换武器/换装备后
# 恢复成降级前的旧显隐状态
func _set_lod_0():
    if _lod_visible_backup.is_empty():
        _backup_lod_visible()
    for _node_name in _lod_visible_backup.keys():
        var _node = get(_node_name)
        if is_instance_valid(_node):
            _node.visible = _lod_visible_backup[_node_name]
    _lod_visible_backup.clear()
    body_node.visible = true
    blood_node.visible = hp <= bs_soldier_prop.slight_wound_hp

# LOD1: 中距离 — 隐藏影子/血迹/副武器/盾, 身体部件保留
# (不碰 choose_effect_node, 见 _backup_lod_visible 注释)
# 观感修复(根因): LOD2→LOD1 升档时必须恢复 头发/铠甲/头盔/马甲 显示——
# LOD2 把它们全部隐藏, 而本函数原本只负责隐藏四小件、从不恢复,
# 导致士兵从屏幕外走回 LOD1 区间时"裸奔"(只有身体没有装备衣服),
# 必须继续走近到 LOD0 才重新穿回——正是"移出屏幕的士兵回到视野后,
# 装备衣服精灵表要过一段时间才显示"的根源; 按显隐备份精确还原,
# 英雄隐藏头盔/无甲单位等特例状态不会被误开
func _set_lod_1():
    _backup_lod_visible()
    for _node_name in ["hair_node", "armour_node", "helmet_node", "harmour_node"]:
        if _lod_visible_backup.has(_node_name):
            var _node = get(_node_name)
            if is_instance_valid(_node):
                _node.visible = _lod_visible_backup[_node_name]
    shadow_node.visible = false
    blood_node.visible = false
    vice_weapon_node.visible = false
    b_shield_node.visible = false

# LOD2: 远距离 — 只留身体(骑兵留马), 动画照常播放(冻结机制已移除, 见区头注释)
# (不碰 choose_effect_node, 见 _backup_lod_visible 注释)
func _set_lod_2():
    _backup_lod_visible()
    body_node.visible = true
    hair_node.visible = false
    armour_node.visible = false
    helmet_node.visible = false
    vice_weapon_node.visible = false
    b_shield_node.visible = false
    shadow_node.visible = false
    blood_node.visible = false
    # 缺陷修复(幽灵马): is_cavalry()只看兵种配置, 骑兵阵亡后不变;
    # 而马匹在死亡流程中已被 horse_disappear_finish 隐藏。旧代码无条件
    # visible=true 会把阵亡骑兵尸体的马在远处强制"复活"——拉远镜头见幽灵马,
    # 拉近又消失。改为仅当马当前仍显示(未走完消失流程)时才保留显示;
    # 马已隐藏时原样跳过, harmour 也已被死亡流程一并隐藏, 无需再动
    if is_cavalry() and horse_node.visible:
        harmour_node.visible = false

# 动画冻结/恢复体系(_freeze_animations/_stop_all_animations/
# _resume_all_animations/_animation_speed_backup)已整体移除。
# 原因: 旧实现写的属性名 playback_speed 是Godot 3的旧名, Godot 4动画节点
# 已改名 speed_scale——旧代码每次读写当场触发"Invalid get/set index"运行时
# 错误并中止函数, 冻结从未真正生效(实际起作用的只有 visible=false 那半截),
# 却在士兵每次进出屏幕/LOD换档时刷一串报错, 报错处理本身还有开销。
# 不改为 speed_scale 让冻结生效的原因: 屏外士兵的攻击动画一旦真被冻结,
# 动画方法轨道上的"放箭"回调永不触发, 弓箭手离屏就哑火——削的是实际效果。
# 按纯视觉优化原则: 动画一律照常播放, 保留的只有隐藏与部件显隐裁剪

# 缺陷修复: 死亡时解除LOD隐藏, 保证死亡动画正常播放、尸体可见
func _resume_lod_for_death():
    self.visible = true
    _is_out_of_range = false
    _apply_lod(0)

# MOD: 死亡后整体消失(恐惧装备/征伐骑士)的统一入口
# 缺陷修复(站尸复活): 原来只调 hide(), 士兵移出屏幕再回来时会被距离裁剪系统
# 无条件恢复显示; 现挂 _mod_death_hidden 豁免标记, 距离裁剪对其完全跳过
# (马匹消失动画带结束回调, 冻结体系已移除, 照常播完并触发隐藏回调)
func mod_vanish_after_death():
    hide()
    _mod_death_hidden = true
# ================= 射线避障（内联，替代原 RayDetect 节点 + 5 条 RayCast2D）=================
func _ray_create_list(_ray_max_length: int) -> void:
    var _half_count: int = int(RAY_DETECT_COUNT / 2.0)
    var _pre_angle: float = PI / (_half_count + 1)
    var _center_point: = Vector2(_ray_max_length / 3.0, 0)
    var _radius_vector: = Vector2(_ray_max_length / 1.2, 0)
    var _real_ray_count: int = _half_count * 2 + 1
    var _list: Array[Vector2] = []
    _list.append(Vector2(_ray_max_length, 0))
    for _index2 in range(_half_count):
        var _angle: float = (_index2 + 1) * _pre_angle
        _list.append(_center_point + _radius_vector.rotated(_angle))
        _list.append(_center_point + _radius_vector.rotated(- _angle))
    _ray_vector_list = _list
    _ray_danger_list.resize(_real_ray_count)
    _ray_pending_danger_list.resize(_real_ray_count)
    _ray_query = PhysicsRayQueryParameters2D.new()
    _ray_query.collision_mask = RAY_DETECT_MASK
    _ray_query.collide_with_areas = false
    _ray_query.collide_with_bodies = true
    _ray_query.hit_from_inside = false
    var _exclude: Array[RID] = [get_rid()]
    _ray_query.exclude = _exclude


func _ray_detect_tick() -> void:
    _ray_counter += 1
    if not _ray_launch:
        return
    # 与原 RayCast2D 时序对齐：原射线在「本帧所有士兵移动完」之后的物理步才更新，
    # 下一帧末才把结果写进方向。所以这里提前一帧在帧末查询，再在本帧末写入方向。
    if CommonUtils.counter_is_true(_ray_counter + 1, 10):
        call_deferred("_ray_do_query")
    if CommonUtils.counter_is_true(_ray_counter, 10):
        call_deferred("_ray_apply_direction")


func _ray_do_query() -> void:
    if not _ray_launch or _ray_query == null or direct_space_state == null:
        return
    # 帧末消息队列刷新时执行：此刻本帧移动已完成，位置与朝向就是原 RayCast2D 物理步更新时的参数
    var _origin: Vector2 = global_position
    for _index in _ray_vector_list.size():
        _ray_query.from = _origin
        _ray_query.to = _origin + _ray_vector_list[_index].rotated(_ray_rotation)
        var _hit: Dictionary = direct_space_state.intersect_ray(_ray_query)
        _ray_pending_danger_list[_index] = 0 if _hit.is_empty() else 1


func _ray_apply_direction() -> void:
    _ray_danger_list = _ray_pending_danger_list.duplicate()
    _ray_direction = _ray_get_origin_direction()


func _ray_get_origin_direction() -> Vector2:
    var _direction: Vector2 = Vector2.ZERO
    if not _ray_launch:
        return Vector2(1, 0)
    for _index in _ray_danger_list.size():
        if _ray_danger_list[_index] == 0:
            _direction += _ray_vector_list[_index]
    if _direction.y == 0:
        _direction = _ray_get_alive_ray_vector().normalized()
    else:
        _direction = _direction.normalized()
    return _direction


func _ray_get_alive_ray_vector() -> Vector2:
    var _index: int = _ray_danger_list.find(0)
    if _index == -1:
        return Vector2(0, 1)
    return _ray_vector_list[_index]


# ================= 火器弹道遮挡检测（按需创建）=================
func _ensure_firearm_trajectory_detect_tool() -> DetectObstacleTool:
    if is_instance_valid(firearm_trajectory_detect_tool_node):
        return firearm_trajectory_detect_tool_node
    var _tool := FIREARM_TRAJECTORY_DETECT_TOOL_SCENE.instantiate() as DetectObstacleTool
    _tool.collision_mask = 256
    _tool.position = FirearmShootSmokeEffect.get_muzzle_rel_position()
    shape_node.add_child(_tool)
    firearm_trajectory_detect_tool_node = _tool
    return _tool
