class_name MWTeam extends CharacterBody2D

@onready var avatar_node = $Shape / AvatarFrame / Avatar
@onready var navigation_agent_node: NavigationAgent2D = $NavigationAgent2D
@onready var status_machine_node = $StatusMachine
@onready var shape_node = $Shape
@onready var animation_player_node = $AnimationPlayer
@onready var name_node = $InfoRoot / TopInfoRoot / Name
@onready var count_node = $InfoRoot / Count
@onready var focus_effect_node = $Shape / FocusEffect
@onready var select_effect_node = $Shape / SelectEffect
@onready var check_choose_area_node = $CheckChooseArea
@onready var click_effect_node = preload("res://tscn/game/effect/ClickEffect.tscn")


@onready var check_area_node = $AreaRoot / CheckArea
@onready var check_area_collision_shape_2d_node = $AreaRoot / CheckArea / CollisionShape2D
@onready var status_icon_node = $InfoRoot / StatusIcon as MWTeamStatusIcon
@onready var debug_info_status_node = $InfoRoot / DebugInfoStatus
@onready var debug_info_node = $InfoRoot / DebugInfo
@onready var timer_node = $Timer
@onready var role_type_icon_node = $InfoRoot / TopInfoRoot / RoleTypeIcon
@onready var view_focus_effect_node = $Shape / ViewFocusEffect
@onready var view_select_effect_node = $Shape / ViewSelectEffect
@onready var danger_tag_node: TextureRect = $InfoRoot / DangerTag
@onready var info_root_node: Node2D = $InfoRoot
@onready var lord_banner_node: LordBanner = $InfoRoot / LordBanner


@export var is_danger: bool = true

var json = {}




var npc_battle_temp_team = []
var convoy_speed_limit := INF

var npc_injured_simple_json_list: = []

var is_player = false
var move_type: = MWTeamConstants.MOVE_TYPE_ENUM.NONE

var move_need_flee: = false

var move_need_pursue: = false

# MOD: 逃跑速度倍率 — 千鹤逃跑时3.3倍速持续30秒
var flee_speed_boost_mult: = 1.0
var flee_speed_boost_counter: = 0

var move_target: = Vector2.ZERO

var move_target_node: MWTeam
var moyan_pursuit := false

var current_target_location_code: = ""
var team_info: TeamInfo

var warning_team_list = []



var ai_node: BTRoot

var living_status = MWTeamConstants.LIVING_STATUS_ENUM.ACTIVE

var gate_exit_point: Vector2

var gate_location_code: String = ""

var pre_debug_info_status = ""
var counter: int = CommonUtils.random_num(1000)

var is_show: = false

var is_open_detact: = false



var view_level: = 1



var will_attack_player = true

var will_attack_player_counter: = 0


var ignore_food_consume: = false

var is_in_location: = false

var in_location_code: = ""


var is_init_status: = false

var belong_country: = WSCountryData.COUNTRY_NAME_ENUM.NONE

var belong_robber_faction: = false

# MOD: 判断是否为村庄驻卫/守军类型
func _is_village_garrison() -> bool:
    var _uid: String = json.get("leader_uid", "")
    return _uid == "village_guard" or _uid == "village_defender"

signal player_meet_sign(_meet_node)
signal reach_point_sign()
signal choose_team_sign(_node, _is_left_click)


func _ready():
    if GameConfig.DEBUG_CONFIG_IS_AI_DEBUG:
        debug_info_status_node.show()
    if GameConfig.SHOW_TEAM_DEBUF_INFO:
        debug_info_node.show()

    CommonUtils.update_self_color(view_focus_effect_node, MWorldConstants.VIEW_FOCUS_COLOR)
    CommonUtils.update_self_color(view_select_effect_node, MWorldConstants.VIEW_SELECT_COLOR)

    # 检测山体/港口/城市碰撞层 (layer 1024)
    collision_mask |= 1024

func _physics_process(delta):
    counter += 1
    if will_attack_player_counter > 0:
        will_attack_player_counter -= 1
        if will_attack_player_counter == 0:
            will_attack_player = true

    # MOD: 逃跑速度倍率计时器 — 到时间后恢复正常速度
    if flee_speed_boost_counter > 0:
        flee_speed_boost_counter -= 1
        if flee_speed_boost_counter == 0:
            flee_speed_boost_mult = 1.0

    if is_player and counter % 12 == 0 and self == WSData.get_player_team_node():
        EconomyStage4MercenaryUtils.track_player_escort(self)

    # 分团系统：每30帧检测附近是否有敌对任命队伍（巡逻态也能触发）
    if not is_player and counter % 30 == 0:
        _check_appointed_team_nearby()

    _custom_physics_process(delta)

func init(_json):
    if not _json.has("uid"):
        _json.uid = CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.TEAM)


    WSData.save_team_node(_json.uid, self)

    if _json.has("current_target_location_code"):
        current_target_location_code = _json.current_target_location_code
    if _json.has("is_in_location"):
        is_in_location = _json.is_in_location
    if _json.has("in_location_code") and StringUtils.is_not_empty(_json.in_location_code):
        in_location_code = _json.in_location_code
    if _json.has("belong_country"):
        belong_country = _json.belong_country
    if _json.has("belong_robber_faction"):
        belong_robber_faction = _json.belong_robber_faction

    json = _json

    ignore_food_consume = CommonUtils.get_value(_json, "ignore_food_consume", false)

    self.global_position = _json.position

    # MOD(第十一轮性能): 建队时先让子类确定队伍身份（如玩家队伍），
    # 避免 init 用默认身份全量重算一遍、_custom_init 再用正确身份重算第二遍。
    _custom_prepare_team_info()

    refresh_team_info(true)

    avatar_node.init_by_json(get_leader_json())


    show_or_hide_body_and_detect(false, true, true, false)


    _custom_init()


    _custom_handle_team_info_color()



    _update_debug_info()


    status_machine_node.start()


    _init_status()




    timer_node.start()

    refresh_injured_simple_json()

    refresh_banner()


func show_or_hide_body_and_detect(
    _is_show_self: bool, _is_open_detect: bool, 
    is_force: = false, _player_animation: = true
) -> void :
    _show_or_hide_body(_is_show_self, is_force, _player_animation)
    _open_or_close_detect(_is_open_detect, is_force)

func reset_move_target_node() -> void :
    move_target_node = null

func set_move_target(_target_point: Vector2) -> void :
    move_target = _target_point
    navigation_agent_node.target_position = _target_point


func status_thinking_action() -> void :
    pass


func get_location_sub_status_by_thinking() -> Dictionary:
    return {
        "status": MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY_SUB_IN, 
        "callable": Callable()
    }

func move_to_location(
        _location_code: String, 
        _flee: = false, 
        _pursue: = false, 
        _callable: Callable = Callable()
    ) -> void :
    move_need_flee = _flee
    move_need_pursue = _pursue
    move_type = MWTeamConstants.MOVE_TYPE_ENUM.LOCATION
    current_target_location_code = _location_code

    change_status_to_move(_callable)

func move_to_target(
    _target_position: Vector2, 
    _flee: = false, 
    _pursue: = false
):
    move_need_flee = _flee
    move_need_pursue = _pursue
    move_type = MWTeamConstants.MOVE_TYPE_ENUM.FIXED
    set_move_target(_target_position)

    change_status_to_move()

func move_to_team(
    _node: MWTeam, 
    _flee: = false, 
    _pursue: = false
):
    move_need_flee = _flee
    move_need_pursue = _pursue
    move_target_node = _node
    move_type = MWTeamConstants.MOVE_TYPE_ENUM.DYNAMIC

    change_status_to_move()

func get_move_target_position() -> Vector2:
    match move_type:
        MWTeamConstants.MOVE_TYPE_ENUM.FIXED:
            return move_target
        MWTeamConstants.MOVE_TYPE_ENUM.DYNAMIC:
            if CommonUtils.is_not_null(move_target_node):
                return move_target_node.global_position
        MWTeamConstants.MOVE_TYPE_ENUM.LOCATION:
            var _loc_node = GlobalLocationData.get_location_node(current_target_location_code)
            if _loc_node:
                return _loc_node.global_position
            return global_position

    return self.global_position

func reset_flee_pursue_setting() -> void :
    move_need_flee = false
    move_need_pursue = false

func clear_move_info() -> void :
    move_type = MWTeamConstants.MOVE_TYPE_ENUM.NONE
    move_need_flee = false
    move_need_pursue = false
    move_target = Vector2.ZERO
    move_target_node = null
    current_target_location_code = ""


func reach_point() -> void :
    pass

func enter_location() -> void :
    pass


func in_location() -> void :
    pass

func reach_location() -> void :
    change_status_to_location_stay()

func exit_location_begin() -> void :
    pass

func exit_location_end() -> void :
    pass

func change_status_to_move(_callable: Callable = Callable()) -> void :
    change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.MOVE, _callable)

func change_status_to_location_stay() -> void :
    status_machine_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY)

func change_status_to_location_outside_replenish() -> void :
    status_machine_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_OUTSIDE_REPLENISH)

func change_status_to_idle():
    status_machine_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE)

func change_status(_action_status: int, _callable: Callable = Callable()) -> void :
    status_machine_node.change_status(_action_status, _callable)


func load_init_status(_action_status: int) -> void :
    status_machine_node.load_init_status(_action_status)


func change_status_to_thinking() -> void :
    status_machine_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.THINKING)

func get_status() -> MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM:
    return status_machine_node.get_action_status()


func move(_allow_offset_square: int = -1) -> bool:

    # MOD: 逃跑速度倍率 — 千鹤逃跑时3.3倍速持续30秒
    var _move_speed := minf(team_info.get_speed() * flee_speed_boost_mult, convoy_speed_limit)
    velocity = (navigation_agent_node.get_next_path_position() - self.global_position).normalized() * _move_speed
    self.move_and_slide()

    _custom_move()

    if _allow_offset_square < 0:
        return navigation_agent_node.is_navigation_finished()
    else:
        return global_position.distance_squared_to(navigation_agent_node.target_position) < _allow_offset_square




func move_stop():
    velocity = Vector2.ZERO


func handle_maybe_flee_pursue() -> bool:
    if move_need_flee:
        if check_danger():
            change_status_to_flee()

            return true

    if move_need_pursue:
        if check_has_attack_target():
            change_status_to_pursue()

            return true

    return false

func set_move_target_node(_mw_team: MWTeam) -> void :
    move_target_node = _mw_team

func get_json():
    return json


func emit_sign_reach():
    emit_signal("move_reach")



























func delete(_need_plus_power_value: = true):

    _heal_all_hero()

    # 经营支柱 第一阶段 1A：未走完回村结算却退场的试点村民队先留待查/退场记录再删队
    if not is_player and not is_appointed_squad() and EconomyMarketPilot1AUtils.is_pilot_team_json(json):
        EconomyMarketPilot1AUtils.on_team_deleted(json)
    elif not is_player and EconomyMarketPilot1BUtils.is_1b_subvillage_team_json(json):
        EconomyMarketPilot1BUtils.on_subvillage_raided(json)
    elif not is_player and EconomyMarketPilot1BUtils.is_1b_caravan_team_json(json):
        EconomyMarketPilot1BUtils.on_caravan_raided(json, {"reason": "team_deleted_without_home_settlement"})

    WSData.delete_team_data(get_uid())

    _custom_handle_delete()

    self.queue_free()









func trade() -> void :

    if json.has("is_trade_finish") and json.is_trade_finish:
        pass
    else:
        var _trade_node = GlobalLocationData.get_location_node(in_location_code)
        if _trade_node:
            _trade_node.trade(json)


























func trade_recycle():

    # 经营支柱 第一阶段 1A / 1B：回村/回城先交还实货/售款/余粮/实归人口并付工钱，再退场
    if not is_player and not is_appointed_squad():
        if EconomyMarketPilot1AUtils.is_pilot_team_json(json):
            EconomyMarketPilot1AUtils.on_team_return_home(in_location_code, self)
        elif EconomyMarketPilot1BUtils.is_1b_caravan_team_json(json):
            EconomyMarketPilot1BUtils.on_caravan_return_home(in_location_code, self)
        elif EconomyMarketPilot1BUtils.is_1b_subvillage_team_json(json):
            EconomyMarketPilot1BUtils.on_subvillage_return_home(in_location_code, self)


    var _population_total = team_info.total * LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO
    json.resource_json.population_total = _population_total

    json.resource_json.population_working_age = _population_total




    var _recycle_node = GlobalLocationData.get_location_node(in_location_code)
    if _recycle_node:
        _recycle_node.trade_recycle(json.resource_json)

func show_animation() -> void :
    animation_player_node.play("appear")

func disappear_animation() -> void :
    animation_player_node.play("diappear")


const SQUAD_SCAN_DISTANCE_SQ := 80 * 80
const TEAM_CONTACT_DISTANCE_SQ := 32 * 32


func get_effective_scan_radius() -> float:
    return 80.0


func is_appointed_squad() -> bool:
    return json.get("appointed_leader_uid", "") != ""


# 队伍节点在退场、过城门或等待回收时，可能还留在警戒列表里。
func available_for_squad_battle(attacker: MWTeam = null) -> bool:
    if not is_inside_tree() or is_queued_for_deletion() or not is_open_detact or is_in_location:
        return false
    if team_info == null or get_active_nop() <= 0 or WSData.get_team_node(json.get("uid", "")) != self:
        return false
    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK or get_current_battle_id() != "":
        return false
    if is_appointed_squad() and EconomySelfCaravanUtils.is_leading_live(str(json.appointed_leader_uid)):
        # 领队不主动出击，也不能被当作普通援军。只有路上的实体车队可遭敌军截击。
        if not can_be_raided_by(attacker):
            return false
    # 和进入 ATTACK 时的参战名单一致，不依赖可能尚未刷新的面板人数。
    for member in json.get("team", []):
        if member.get("living_status") == BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
            return true
    return false


func can_be_raided_by(attacker: MWTeam) -> bool:
    if not is_instance_valid(attacker) or attacker.is_player or attacker.is_appointed_squad() or attacker._is_village_garrison():
        return false
    if attacker.get_team_role() not in [MWTeamConstants.TEAM_ROLE_ENUM.ROBBER, MWTeamConstants.TEAM_ROLE_ENUM.LORD]:
        return false
    if not attacker.available_for_squad_battle() or attacker.global_position.distance_squared_to(global_position) > SQUAD_SCAN_DISTANCE_SQ:
        return false
    var exempt := ["mod_hero_0002", "minor_hero_0012", "mod_slave_duel_host"]
    return get_leader_uid() not in exempt and attacker.get_leader_uid() not in exempt \
        and not EconomySelfCaravanUtils.moving_cart(self).is_empty() and TeamUtils.get_team_rel_value(attacker, self) < 0


func can_target_squad_enemy(target) -> bool:
    if CommonUtils.is_null(target) or not target is MWTeam or target == self:
        return false
    if target.is_player or target.is_appointed_squad():
        return false
    var behavior: Dictionary = json.get("behavior_data", {})
    if behavior.get("appointed_state") == "FOLLOWING":
        return false
    if behavior.get("appointed_state") == "COMBAT_FOLLOW" or behavior.get("patrol_mode") == "replenish":
        var _scan_r: float = get_effective_scan_radius()
        if global_position.distance_squared_to(target.global_position) > _scan_r * _scan_r:
            return false
    if not target.available_for_squad_battle():
        return false
    # 与碰撞处理一致，跳过免战的墨言、修女和斗奴主。
    if target.get_leader_uid() in ["mod_hero_0002", "minor_hero_0012", "mod_slave_duel_host"]:
        return false
    if behavior.get("no_attack_lords", false) and target.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.LORD:
        return false
    if target._is_village_garrison():
        return behavior.get("can_attack_garrison", false)
    return TeamUtils.get_team_rel_value(self, target) < 0


func check_danger() -> bool:
    var _node_list = get_danger_node_list(false, true)
    return ArrayUtils.is_not_empty(_node_list)


func check_has_attack_target() -> bool:
    var _node_list = get_danger_node_list(true, true)
    return ArrayUtils.is_not_empty(_node_list)

func get_pursue_target_node() -> MWTeam:
    var _pursue_node_list: = get_danger_node_list(true)
    if ArrayUtils.is_empty(_pursue_node_list):
        return null

    if is_appointed_squad() and json.has("econ_stance"):
        return _squad_stance_target(_pursue_node_list)

    var _pursue_target_node
    var _nearest_distance_square = pow(100000, 2)
    var _distance_square
    for _node in _pursue_node_list:
        _distance_square = CommonUtils.get_distance_square(self, _node)
        if not is_appointed_squad() and _node.is_appointed_squad() and not EconomySelfCaravanUtils.moving_cart(_node).is_empty():
            # 在警戒圈内，同等距离优先拦截有货的目标。
            _distance_square *= 0.65
        if _distance_square < _nearest_distance_square:
            _nearest_distance_square = _distance_square
            _pursue_target_node = _node

    return _pursue_target_node



# 姿态仅影响自动选敌，不替代实距、免战和接触后的战力判断。
func _squad_stance_target(candidates: Array) -> MWTeam:
    var stance: String = json.econ_stance
    var center: Vector2 = global_position
    if stance == EconomyMoyanCommandUtils.STANCE_PROTECT_TRADE_FIEF:
        center = json.get("behavior_data", {}).get("patrol_origin_position", global_position)
    elif stance == EconomyMoyanCommandUtils.STANCE_PIN_AND_REINFORCE:
        var player: MWTeam = WSData.get_player_team_node()
        if is_instance_valid(player) and not player.is_in_location:
            center = player.global_position
    var chosen: MWTeam = null
    var best := INF
    for enemy: MWTeam in candidates:
        var score := center.distance_squared_to(enemy.global_position)
        if stance == EconomyMoyanCommandUtils.STANCE_CONVERGE_ASSAULT:
            score = -float(enemy.get_combat_power())
        if score < best:
            chosen = enemy
            best = score
    return chosen


func _squad_enemy_is_isolated(enemy: MWTeam, threats: Array) -> bool:
    for other: MWTeam in threats:
        if other != enemy and other.global_position.distance_squared_to(enemy.global_position) <= SQUAD_SCAN_DISTANCE_SQ:
            return false
    return true


func get_danger_node_list(
    _is_power_than: bool, 
    require_only_one: = false
) -> Array:

    # 正在坠机的修改 - 强寇领主追击时要求更高战力比
    var _is_villain_boss: bool = false
    if _is_power_than:
        var _npc_code: String = json.get("npc_team_code", "")
        _is_villain_boss = NpcTeamConfig.VILLAIN_BOSS_CONFIG.has(_npc_code)

    var _result = []
    var _node_list: Array
    if is_appointed_squad():
        if not available_for_squad_battle():
            return []
        _node_list = warning_team_list.filter(can_target_squad_enemy)
    else:
        _node_list = TeamUtils.get_rel_node_list(self, warning_team_list, MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE)

    for _node: MWTeam in _node_list:
        if CommonUtils.is_null(_node):
            continue

        # 正在坠机的修改 - 修女不会被任何NPC视为攻击目标
        if _node.get_leader_uid() == "minor_hero_0012":
            continue

        # MOD: 斗奴主不会被任何NPC视为攻击目标(中立主持人)
        if _node.get_leader_uid() == "mod_slave_duel_host":
            continue

        # 任命分队已在 can_target_squad_enemy 中检查攻击驻军指令。
        if _node._is_village_garrison() and not is_player and not is_appointed_squad():
            continue

        if _is_power_than and is_appointed_squad() and json.has("econ_stance"):
            if get_combat_power() <= _node.get_combat_power() * 1.2:
                continue
            if json.econ_stance == EconomyMoyanCommandUtils.STANCE_PICK_ISOLATED and not _squad_enemy_is_isolated(_node, _node_list):
                continue
        if _is_power_than and _node.is_appointed_squad():
            var cart := EconomySelfCaravanUtils.moving_cart(_node)
            if not cart.is_empty() and get_combat_power() * 1.2 <= _node.get_combat_power() + EconomySelfCaravanUtils.nearby_escort_power(cart, _node):
                continue
        if _is_power_than and TeamUtils.is_power_than(self, _node):
            # 强寇领主追击其他领主时，要求至少2倍战力才敢追
            if _is_villain_boss and _node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.LORD:
                if not TeamUtils.is_power_than(self, _node, 2.0):
                    continue

            if not will_attack_player and _node.is_player:
                continue

            # 分团系统：不攻击领主模式下跳过领主目标
            var _behavior_data: Dictionary = json.get("behavior_data", {})
            if _behavior_data.get("no_attack_lords", false)\
and _node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.LORD:
                continue


            var _will_spare_enemy_caravan: = _check_will_spare_enemy_caravan(_node)
            if _will_spare_enemy_caravan:
                continue

            _result.append(_node)
            if require_only_one:
                return _result
        elif not _is_power_than and not TeamUtils.is_power_than(self, _node):



            if _node.is_danger:
                _result.append(_node)
                if require_only_one:
                    return _result

    return _result

func unchoose():
    select_effect_node.hide()


func forbid_choose():
    check_choose_area_node.mouse_filter = Control.MouseFilter.MOUSE_FILTER_IGNORE

func allow_choose():
    check_choose_area_node.mouse_filter = Control.MouseFilter.MOUSE_FILTER_STOP

func target_effect():
    var click_effect_instance = click_effect_node.instantiate()
    shape_node.add_child(click_effect_instance)
    click_effect_instance.play_left_click03()



func join_battle(_battle_id: String, _battle_team_type_enum: String = ""):
    if StringUtils.is_empty(_battle_team_type_enum):

        _battle_team_type_enum = TeamUtils.get_ally_battle_team_type_enum(_battle_id, get_uid())

    json.current_battle_id = _battle_id
    json.battle_team_type_enum = _battle_team_type_enum
    WSData.join_battle(_battle_id, _battle_team_type_enum, get_uid())
    change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK)

func get_uid():
    return json.uid

func hurt(_atk: int) -> void :

    # 村庄驻卫者/守军在大地图NPC自动战斗中仅受 30% 伤害（障碍物防御加成）
    # 且每人单次伤害上限为 12，防止攻击力过高时一击必杀
    var _atk_actual = _atk
    if _is_village_garrison():
        _atk_actual = ceili(_atk * MWConfig.NPC_BATTLE_GARRISON_DAMAGE_MULT)

    var _hurt_nop: = CommonUtils.random_num2(
        1, 
        min(npc_battle_temp_team.size(), 20)
    )

    var _damage: = CommonUtils.random_num2(int(_atk_actual * 0.5), _atk_actual)

    var _damage_pre_nop: = int(_damage / _hurt_nop)

    # 驻卫者/守军单人伤害上限
    if _is_village_garrison():
        _damage_pre_nop = min(_damage_pre_nop, MWConfig.NPC_BATTLE_GARRISON_DAMAGE_PER_SOLDIER_MAX)

    # MOD修复: 大地图NPC自动战斗同样要应用"手术"技能
    # 原版固定使用 NPC_BATTLE_DEATH_TO_INJURED_RATIO(0.4, 恰为手术0级的基础值),
    # 导致分队/任命英雄队伍在自动交战时手术技能完全失效, 满级手术的部队士兵仍直接死亡。
    # 这里取"基础比例"与"团队手术技能换算比例"的较大值, 与玩家手操战斗的结算逻辑保持一致。
    var _death_to_injured_ratio: float = MWConfig.NPC_BATTLE_DEATH_TO_INJURED_RATIO
    if team_info != null:
        _death_to_injured_ratio = max(
            _death_to_injured_ratio, 
            SkillUtils.get_skill_operation_save_prob(team_info.skill_operation)
        )

    var _random_index_list = CommonUtils.get_random_index_list(npc_battle_temp_team.size(), _hurt_nop)
    for _index in _random_index_list:
        SoldierUtils.json_hurt(
            npc_battle_temp_team[_index], 
            _damage_pre_nop, 
            _death_to_injured_ratio
        )


    npc_battle_temp_team = TeamUtils.list_living_soldier_json(npc_battle_temp_team)



    remove_death_simple_json_and_refresh_nop_info()

    _update_info_count()

func remove_death_simple_json_and_refresh_nop_info() -> void :
    remove_death_soldier_json(true)

    refresh_nop_info()

func refresh_nop_info() -> void :
    team_info.refresh_nop_info2()


func handle_battle_end(
    _battle_result_enum: String, 

    _ally_relation_gain_after_battle_factor: float = 0.0, 
) -> void :
    if is_appointed_squad():
        EconomySelfCaravanUtils.finish_encounter(self, _battle_result_enum)
    elif not is_player and (_battle_result_enum == BattleConstants.BATTLE_RESULT_ENUM.DEFEAT or TeamUtils.list_living_soldier_json(json.team).is_empty()):
        EconomySelfCaravanUtils.clear_raider_routes(json.uid)
    # 清除战斗信息前保留仍在场的劫道者，击败同一支队伍即可提前解封。
    var raid := {"reason":"battle_defeat", "battle_result":_battle_result_enum}
    if not is_player and _battle_result_enum == BattleConstants.BATTLE_RESULT_ENUM.DEFEAT and EconomyMarketPilot1BUtils.is_1b_caravan_team_json(json):
        var battle: String = get_current_battle_id()
        if not battle.is_empty() and WSData.has_battle_id(battle):
            var opposite := TeamUtils.get_battle_team_type_opposite(get_battle_team_type_enum())
            if not opposite.is_empty():
                for uid in WSData.get_team_uid_list(battle, opposite):
                    var attacker := WSData.get_team_node(uid) as MWTeam
                    if is_instance_valid(attacker) and not attacker.is_queued_for_deletion() and attacker.get_active_nop() > 0:
                        raid.attacker = uid
                        raid.enemy_name = attacker.json.get("team_name", "沿途劫匪")
                        break
    clear_battle_data()

    if _battle_result_enum == BattleConstants.BATTLE_RESULT_ENUM.DEFEAT:
        # 分团系统：任命分队战败后重伤归队
        if json.has("appointed_leader_uid") and json.appointed_leader_uid != "":
            _handle_appointed_team_defeated()
            return
        # 经营支柱 第一阶段 1A / 1B：试点村民队或商队战败，留存战斗交割/待查记录后再退场
        if not is_player:
            if EconomyMarketPilot1AUtils.is_pilot_team_json(json):
                EconomyMarketPilot1AUtils.on_team_raided(json, {"reason": "battle_defeat", "battle_result": _battle_result_enum})
            elif EconomyMarketPilot1BUtils.is_1b_caravan_team_json(json):
                EconomyMarketPilot1BUtils.on_caravan_raided(json, raid)
            elif EconomyMarketPilot1BUtils.is_1b_subvillage_team_json(json):
                EconomyMarketPilot1BUtils.on_subvillage_raided(json, {"reason": "battle_convoy_lost", "confirmed_destroyed": true})
        change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.DELETE)
        return


    refresh_nop_info()

    if get_active_nop() == 0:
        # MOD修复: 任命分队"胜利"但全军覆没(双方同归于尽)时, 也要走重伤归队流程
        # 原版直接DELETE会导致英雄和士兵永久丢失
        if json.has("appointed_leader_uid") and json.appointed_leader_uid != "":
            _handle_appointed_team_defeated()
            return
        if not is_player:
            if EconomyMarketPilot1AUtils.is_pilot_team_json(json):
                EconomyMarketPilot1AUtils.on_team_raided(json, {"reason": "battle_mutual_wipeout", "battle_result": _battle_result_enum})
            elif EconomyMarketPilot1BUtils.is_1b_caravan_team_json(json):
                EconomyMarketPilot1BUtils.on_caravan_raided(json, {"reason": "battle_mutual_wipeout", "confirmed_destroyed": true, "battle_result": _battle_result_enum})
            elif EconomyMarketPilot1BUtils.is_1b_subvillage_team_json(json):
                EconomyMarketPilot1BUtils.on_subvillage_raided(json, {"reason": "battle_convoy_lost", "confirmed_destroyed": true})
        change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.DELETE)
        return


    _heal_all_hero()

    # 战利品系统：任命分队胜利后计算战利品
    if json.has("appointed_leader_uid") and json.appointed_leader_uid != "":
        _mod_capture_defeated_to_prison()
        _accumulate_appointed_team_loot()
        _mod_handle_looting_level_up()

    _custom_handle_ally_relation_gain_after_battle(_ally_relation_gain_after_battle_factor)

    # 清理临时战利品缓存（非任命分队胜利时不会走 _accumulate_appointed_team_loot，需在此清掉）
    json.erase("_pending_loot_enemy_team")

    change_status_to_thinking()

func get_active_nop() -> int:
    return team_info.count

func get_team_atk() -> int:
    return team_info.team_atk

# MOD: 任命英雄军队击败敌方队伍后，将8%的士兵俘虏转入玩家监狱
# 优先级：城市/城堡/特殊地点监狱 > 村庄监狱；无监狱则不触发
# 士兵俘虏进监狱后不逃跑、不消耗食物；英雄/领主不进监狱
# BUGFIX-C: 采用修法①（放开英雄俘虏），不叠加修法②（任命队 role 改 LORD）。
# 理由：上一行「英雄/领主不进监狱」的过滤正是 bug5「招募只招土匪」的根因——英雄永远进不了
# 监狱→带回 capture→招降 这条链，玩家只能招到普通士兵；t14 的「成因随分队被砍消失」结论已推翻。
# 评估：原版 BattleScene._handle_capture_hero_prepare 本就有英雄俘虏机制（HERO_CAPTURE_PROB /
# ALWAYS_CAPTURE_HERO），PrisonerListInterface 也有英雄俘虏专用 UI 与「与俘虏英雄对话」，
# 故放开英雄不新增滥用途径；征伐骑士过滤（is_conquest_knight_soldier）保留。
# INTEG: 改写 BUGFIX-A 措辞，消除与上方 BUGFIX-C 结论的矛盾（集成预备清单第 2 条第 ③ 项）
# BUGFIX-A: bug5核实——跳过英雄判断 5.0 已有；「分队已砍成因消失」旧结论已由 BUGFIX-C 推翻
func _mod_capture_defeated_to_prison() -> void:
    var _enemy_team: Array = json.get("_pending_loot_enemy_team", [])
    if _enemy_team.is_empty():
        return
    # 获取玩家建有监狱的领地（按优先级排序）
    var _prison_list: Array = WSLocationData.mod_get_player_prison_location_list()
    if _prison_list.is_empty():
        return
    # 筛选可俘虏的 simple_json（英雄与普通士兵一视同仁，仅排除征伐骑士）
    var _candidate_list: Array = []
    for _sj in _enemy_team:
        if not (_sj is Dictionary):
            continue
        # BUGFIX-C: 原「英雄跳过」判断已按修法①移除，英雄与普通士兵一同进入俘虏候选
        # MOD: 征伐骑士队伍兵种不可俘虏
        if SoldierUtils.is_conquest_knight_soldier(_sj):
            continue
        _candidate_list.append(_sj)
    if _candidate_list.is_empty():
        return
    # 8% 被击败的士兵（向下取整）
    var _capture_count: int = int(float(_candidate_list.size()) * 0.08)
    if _capture_count <= 0:
        return
    _capture_count = min(_capture_count, _candidate_list.size())
    var _to_capture: Array = _candidate_list.slice(0, _capture_count)
    # BUGFIX-俘虏标记位置: 改为在实际入狱的 _slice 上置位(见下方分配循环),
    # 原写法对 8% 抽样全集 _to_capture 置位, 监狱容量不足提前 break 时没入狱的英雄也被误标 is_captured
    # (会连带把对应 NPC 队伍永久禁复活)
    # 按优先级分配到各监狱
    var _remaining: int = _to_capture.size()
    var _captured_total: int = 0
    for _prison_info: Dictionary in _prison_list:
        if _remaining <= 0:
            break
        var _loc_code: String = _prison_info.location_code
        var _available: int = _prison_info.available
        var _take: int = min(_remaining, _available)
        if _take <= 0:
            continue
        var _slice: Array = _to_capture.slice(_captured_total, _captured_total + _take)
        var _prison_capture: Array = WSLocationData.get_prison_capture_info(_loc_code)
        # BUGFIX: 只对真正进监狱的这一批置 is_captured 标记(英雄才需要), 否则刷新池不识别→英雄既在监狱又在刷新池
        for _sj in _slice:
            if _sj is Dictionary and SoldierUtils.is_hero_by_simple_json(_sj):
                SoldierUtils.handle_hero_is_captured_by_simlpe_json(_sj, true)
        _prison_capture.append_array(_slice)
        WSLocationData.save_prison_capture_info(_loc_code, _prison_capture)
        _captured_total += _take
        _remaining -= _take
    if _captured_total > 0:
        var _hero_uid: String = json.appointed_leader_uid
        var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
        var _name: String = SoldierUtils.get_nickname(_hero_json) if not _hero_json.is_empty() else "分队"
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
            [_name + " 的分队击败敌军，共" + str(_captured_total) + "名俘虏已关入监狱"]
        )

# 分团系统：任命分队战败后重伤归队
# 战利品系统：按敌方士兵星级换算德里，存入英雄背包
# MOD: 掠夺等级每级+3%金钱
func _accumulate_appointed_team_loot() -> void :
    var _enemy_team: Array = json.get("_pending_loot_enemy_team", [])
    json.erase("_pending_loot_enemy_team")
    if _enemy_team.is_empty():
        return

    # MOD: 征伐骑士(黑月教廷)战利品 — 30~50个随机沙漠红宝石, 直接加入玩家背包
    var _is_conquest_knight: bool = false
    for _soldier in _enemy_team:
        if _soldier is Dictionary and SoldierUtils.is_conquest_knight_soldier(_soldier):
            _is_conquest_knight = true
            break
    if _is_conquest_knight:
        var _ruby_count: int = CommonUtils.random_num2(30, 50)
        var _goods: Array = WSData.get_player_goods()
        GoodsUtils.add_goods(_goods, "commodity_0027", _ruby_count)
        WSData.save_my_goods(_goods)
        var _hero_uid: String = json.appointed_leader_uid
        var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
        var _name: String = SoldierUtils.get_nickname(_hero_json) if not _hero_json.is_empty() else "分队"
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
            [_name + " 的分队击败了征伐骑士，获得" + str(_ruby_count) + "个沙漠红宝石"]
        )
        return

    # 星级→德里：1星=7, 2星=15, 3星=24, 4星=29, 5星=37
    var _star_values: Dictionary = {1: 7, 2: 15, 3: 24, 4: 29, 5: 37}
    var _total_money: int = 0
    for _soldier in _enemy_team:
        if not _soldier is Dictionary:
            continue
        # MOD: 征伐骑士队伍兵种不掉落任何东西(不产生战利品金钱)
        if SoldierUtils.is_conquest_knight_soldier(_soldier):
            continue
        var _star: int = _soldier.get("star", 1)
        if _star < 1:
            _star = 1
        if _star > 5:
            _star = 5
        _total_money += _star_values.get(_star, 7)

    if _total_money < 1:
        return

    # MOD: 掠夺等级加成 — 每级+3%金钱
    var _looting_level: int = json.get("looting_level", 1)
    var _bonus_mult: float = 1.0 + _looting_level * MWConfig.MOD_LOOTING_LEVEL_MONEY_BONUS
    _total_money = int(_total_money * _bonus_mult)

    # 存入英雄背包
    var _hero_uid: String = json.appointed_leader_uid
    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    if not _hero_json.is_empty():
        var _current: int = _hero_json.get("appointed_team_loot_money", 0)
        _hero_json["appointed_team_loot_money"] = _current + _total_money


# MOD: 掠夺等级提升 — 每5场胜利等级+1
func _mod_handle_looting_level_up() -> void:
    var _win_count: int = json.get("battle_win_count", 0) + 1
    json["battle_win_count"] = _win_count
    if _win_count >= MWConfig.MOD_LOOTING_LEVEL_UP_BATTLES:
        json["battle_win_count"] = 0
        var _current_level: int = json.get("looting_level", 1)
        json["looting_level"] = _current_level + 1
        var _hero_uid: String = json.appointed_leader_uid
        var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
        if not _hero_json.is_empty():
            var _name: String = SoldierUtils.get_nickname(_hero_json)
            GlobalMessageInterface.add_message(
                MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
                [_name + " 的分队掠夺等级提升至 " + str(_current_level + 1) + " 级！战利品获取+3%"]
            )


func _handle_appointed_team_defeated() -> void :
    var _hero_uid: String = json.appointed_leader_uid
    clear_battle_data()

    var _player_node = WSData.get_player_team_node()
    # MOD修复: player_node为null或已释放时, 不直接DELETE分队(会导致英雄永久丢失)
    # 改为: 延迟到下一帧重试, 确保英雄能安全归队
    if _player_node == null or not is_instance_valid(_player_node):
        call_deferred("_handle_appointed_team_defeated_retry", _hero_uid)
        return

    _do_appointed_team_return_to_player(_hero_uid, false)

func _handle_appointed_team_defeated_retry(_hero_uid: String) -> void :
    var _player_node = WSData.get_player_team_node()
    if _player_node == null or not is_instance_valid(_player_node):
        # 仍然无法获取玩家节点, 再延迟一帧
        # 但设置最大重试次数防止无限循环
        if not json.has("_defeated_retry_count"):
            json["_defeated_retry_count"] = 0
        json["_defeated_retry_count"] += 1
        if json["_defeated_retry_count"] < 60:
            call_deferred("_handle_appointed_team_defeated_retry", _hero_uid)
            return
        # 超过重试上限: 清除任命标记后删除分队, 至少不卡住游戏
        var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
        if not _hero_json.is_empty():
            _hero_json.erase("is_appointed_leader")
            _hero_json.erase("appointed_team_code")
        var _assigned_list: Array = json.get("assigned_heroes", [])
        for _assigned_uid in _assigned_list:
            var _assigned_hj = SoldierUtils.get_json_by_hero_uid(_assigned_uid)
            if not _assigned_hj.is_empty():
                _assigned_hj.erase("assigned_to_team")
        push_warning("[AppointedTeam] 分队" + _hero_uid + "战败归队重试超时, 已清除任命标记")
        change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.DELETE)
        return

    _do_appointed_team_return_to_player(_hero_uid, false)

# MOD: 抽取分队归队核心逻辑, 供战败归队和正常召回共用
func _do_appointed_team_return_to_player(_hero_uid: String, _is_recall: bool) -> void :
    var _player_node = WSData.get_player_team_node()

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)

    # 战败/召回统一结算战利品，避免分队消失后战利品永久卡在英雄身上
    DialogueCustomUtils._settle_appointed_team_loot(_hero_json, _player_node)
    # 经营支柱 第一阶段 1C：分队战败/解散时退回未用预算并清理登记（旧档无记录自动忽略）
    if bool(json.get("p1c_real_supply", false)) and WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY) is Dictionary and _player_node != null:
        EconomyMarketPilot1BUtils.settle_hero_squad_recall_or_disband(
            WSData.economy_data[EconomyMarketBgConstants.DATA_KEY],
            str(json.get("uid", "")), _player_node.json, "defeated"
        )

    # 清理临时战利品缓存，防止残留数据被写入存档
    json.erase("_pending_loot_enemy_team")

    # 安全检查: 确保英雄的simple_json在分队team里, 如果不在则手动补回
    var _has_hero_in_team: bool = false
    for _member in json.team:
        if _member is Dictionary and _member.get("uid", "") == _hero_uid:
            _has_hero_in_team = true
            break
    if not _has_hero_in_team:
        json.team.append({"uid": _hero_uid, "htype": BSSoldierConstants.H_TYPE_ENUM.HERO})

    # 将分队所有成员加回玩家队伍
    var _team_array: Array = json.team
    for _member in _team_array:
        if not (_member is Dictionary):
            continue
        _member.erase("is_leader")
        # 英雄标记为重伤
        if SoldierUtils.is_hero_by_simple_json(_member):
            _member["hp"] = 1
            _member["is_wounded"] = true
        _player_node.json.team.append(_member)

    _player_node.refresh_team_info(true)

    # 清除任命标记
    if not _hero_json.is_empty():
        _hero_json.erase("is_appointed_leader")
        _hero_json.erase("appointed_team_code")
    # 清除已分配英雄的标记
    var _assigned_list: Array = json.get("assigned_heroes", [])
    for _assigned_uid in _assigned_list:
        var _assigned_hj = SoldierUtils.get_json_by_hero_uid(_assigned_uid)
        if not _assigned_hj.is_empty():
            _assigned_hj.erase("assigned_to_team")
    json.erase("assigned_heroes")

    # 移除分队
    var _team_uid: String = json.uid
    json.erase("appointed_leader_uid")
    WSData.other_team_data.erase(_team_uid)
    WSData.team_node_info.erase(_team_uid)
    if is_instance_valid(self):
        queue_free()

    # 消息
    var _msg: String = ""
    if _is_recall:
        _msg = SoldierUtils.get_nickname(_hero_json) + " 已归队"
    else:
        _msg = SoldierUtils.get_nickname(_hero_json) + " 战败，重伤归队！"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
        [_msg]
    )


func clear_battle_data():
    json.current_battle_id = ""
    json.battle_team_type_enum = ""

func update_status_icon(_status_icon_type_enum: int) -> void :




    status_icon_node.update_icon(_status_icon_type_enum)

func update_status_debug_info(_text):
    if GameConfig.DEBUG_CONFIG_IS_AI_DEBUG and pre_debug_info_status != _text:
        pre_debug_info_status = _text
        if _text != null:
            CommonUtils.set_text(debug_info_status_node, "[" + _text + "]")



func remove_death_soldier_json(_keep_hero: = false):
    json.team = TeamUtils.list_living_and_injured_soldier_json(json.team, _keep_hero)


func get_combat_power() -> int:
    return team_info.combat_power

func get_combat_power_hp_ratio() -> int:
    return team_info.combat_power_hp_ratio

func to_day():


    if not ignore_food_consume\
and status_machine_node.get_action_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:

        _npc_food_consume(0.5)


    team_info.update_speed_day_night_mult(1.0)

    _custom_to_day()

func to_night():
    if not ignore_food_consume\
and status_machine_node.get_action_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:

        _npc_food_consume(0.5)


    team_info.update_speed_day_night_mult(MWConfig.SPEED_NIGHT_RATIO)

    _custom_to_night()





func handle_team_skill_operation() -> Dictionary:
    var save_prob = SkillUtils.get_skill_operation_save_prob(team_info.skill_operation)

    var _total = 0
    var _operation_nop = 0
    for _simple_json: Dictionary in json.team:
        if _simple_json.living_status == BSSoldierConstants.LIVING_STATUS_ENUM.DEATH\
\
and not CommonUtils.get_value(_simple_json, "is_operation_failed", false):
            _total += 1
            if save_prob > 0.001 and CommonUtils.prob_true(save_prob):
                _operation_nop += 1
                _simple_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY
            else:

                _simple_json.is_operation_failed = true

    return {
        "total": _total, 
        "operation_nop": _operation_nop
    }

func get_morale() -> int:


    return team_info.current_morale

# MOD(验证1修复): 队伍数据被外部改过、但改的地方没有自己刷新时的标记。
# 6 秒定时器在「满血 + 士气没变 + 人数没变」时会跳过全量重算，但 hp_percent 是上次刷新
# 算出来的缓存值：私卫换装/升级只改 hp_max，不动机动士气与人数，hp_percent 会永远停在 100，
# 医疗段就一直走满血早退，士兵再也不会回血。凡是直接改士兵数据又不想立刻全量刷新的地方，
# 必须调用 mark_team_info_dirty()，让下一次定时器照旧全量重算。
var team_info_dirty: bool = false

func mark_team_info_dirty() -> void :
    team_info_dirty = true


func refresh_team_info(_need_new = true):
    team_info_dirty = false
    if _need_new:
        team_info = TeamInfo.new(json, is_player)
        _update_team_name(team_info.team_name)
    else:
        team_info.refresh()


    _update_info_count()

    _update_debug_info()















func update_view_level_and_count_info(_level: int) -> void :
    _handle_danger_tag_style(_level)
    view_level = _level

    var _active_nop: = team_info.count
    var _total: = team_info.total

    if view_level <= 1:
        _update_count_origin(CommonUtils.get_vague_num_str(_active_nop))
    else:
        _update_count(_active_nop, _total)


func get_count():
    return team_info.count


func get_dialogue_template_old(
    _a_team_dialogue_info: Dictionary, 
    _b_team_dialogue_info: Dictionary
) -> Dictionary:
    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return TempDialogue.COMMON_BATTLE_0001


    if SoldierUtils.is_hero2(get_leader_json()):
        var _hero_uid = get_leader_uid()
        var _dialogue_template_json: Dictionary = DialogueUtils.get_hero_dialogue_template_json(_hero_uid)
        if not _dialogue_template_json.is_empty():
            return _dialogue_template_json

    match get_team_role():
        MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:

            var dialogue_file_name: = "CommonRobberDialogue"
            if [
                MWTeamConstants.TEAM_SMALL_TYPE_ENUM.EVIL_EAGLE_MERCENARY, 
                MWTeamConstants.TEAM_SMALL_TYPE_ENUM.SCORCHING_SOUL_SECT, 
                MWTeamConstants.TEAM_SMALL_TYPE_ENUM.CALANT_EXILES, 
            ].has(get_team_small_type()):
                dialogue_file_name = "Robber_" + get_team_small_type() + "_Dialogue"

            var _dialogue_node: BaseDialogue = CommonUtils.load_gd(
                DialogueUtils.get_dialogue_path(dialogue_file_name)
            )
            _dialogue_node.set_a_team_dialogue_info(_a_team_dialogue_info)
            _dialogue_node.set_b_team_dialogue_info(_b_team_dialogue_info)
            return _dialogue_node.get_current_dialogue_template()
        MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY:
            return MerchantConvoyDialogue.MERCHANT_CONVOY_DIALOGUE_0001
        MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER:
            return TempDialogue.VILLAGER_DIALOGUE_0001

    return {}

func get_dialogue_template(
    _a_team_dialogue_info: Dictionary, 
    _b_team_dialogue_info: Dictionary
) -> Dictionary:
    return {}



func get_after_battle_thank_dialogue_template(_relation_gain_after_battle_factor: float) -> Dictionary:
    return {}


func get_dialogue_info() -> Dictionary:
    var _origin_location_code: String = CommonUtils.get_value(json, "origin_location_code", "")
    var _target_location_code: String = CommonUtils.get_value(json, "target_location_code", "")

    var _origin_location_name: String = WSLocationData.get_location_name(_origin_location_code)
    var _target_location_name: String = WSLocationData.get_location_name(_target_location_code)



    return {
        "leader_uid": get_leader_uid(), 

        "leader_name": _custom_get_dialogue_leader_name(), 
        "leader_gender": CommonUtils.get_value(get_leader_json(), "gender", BSSoldierConstants.GENDER_ENUM.MALE), 
        "origin_location_name": _origin_location_name, 
        "target_location_name": _target_location_name, 
        "exchange_treasure": CommonUtils.get_value(json, "exchange_treasure", []), 
        "uid": json.uid, 
        "money": json.money, 
        "nop": team_info.count, 
        "combat_power": team_info.combat_power, 

        "market_sightings": json.get("market_sightings"),
        "origin_location_code": _origin_location_code,

        "battle_id": get_current_battle_id(), 

        "is_chase_player": CommonUtils.is_not_null(move_target_node) and move_target_node == TeamUtils.get_player_team_node()
    }

func update_exchange_treasure(_exchange_treasure: Array):
    json.exchange_treasure = _exchange_treasure

func plus_money(_plus_value: int) -> void :
    json.money += _plus_value
    if json.money < 0:
        json.money = 0

func plus_food_stock_value(_plus_value: int) -> void :
    json.food_stock_value += _plus_value
    # MOD(验证1修复): 食物存量影响 base_morale 与移速，改了就要让定时器重算
    team_info_dirty = true

func plus_additional_location_resource(_plus_json: Dictionary) -> void :
    if not json.has("additional_location_resource"):
        json["additional_location_resource"] = {}

    TeamUtils.plus_trophy_resource(
        json.additional_location_resource, 
        _plus_json
    )


func update_morale(_plus_morale: float) -> void :
    if _plus_morale != 0.0:
        json.morale += _plus_morale
        # MOD(验证1修复): 士气变了但这里是直接写 json，不标脏会被定时器的跳过条件漏掉
        team_info_dirty = true


















func check_is_need_replenish_food():
    var surplus_days = team_info.get_food_surplus_days()
    if surplus_days <= NpcAIConfig.NPC_FOOD_SUPPLY_THRESHOLD_DAYS:
        return true
    else:
        return false


func check_is_need_replenish_soldier():
    var _expect_num: int = TeamUtils.get_expect_soldier_num(json)
    var replenish_soldier_prob: float = TeamUtils.get_npc_replenish_soldier_prob(team_info.total, _expect_num)
    return CommonUtils.prob_true(replenish_soldier_prob)




func get_next_patrol_position(_should_reset_to_center_out_of_range: bool = false) -> Vector2:
    var _behavior_data: Dictionary = json.behavior_data
    # 区域巡逻模式可能没有 patrol_origin_position，用 get 兜底避免报错
    var _patrol_origin: Vector2 = _behavior_data.get("patrol_origin_position", Vector2.ZERO)

    # 区域巡逻模式：有 patrol_city_positions 时随机选一座城市作为巡逻中心
    var _city_positions: Array = _behavior_data.get("patrol_city_positions", [])
    if not _city_positions.is_empty():
        _patrol_origin = _city_positions.pick_random()

    # 正在坠机的修改 - 如果巡逻原点在左上角附近（可能是数据异常），使用当前位置代替
    if _patrol_origin.length() < 100:
        _patrol_origin = global_position
        _behavior_data.patrol_origin_position = _patrol_origin

    return TeamUtils.generate_patrol_positon(
        global_position, 
        _patrol_origin, 
        _behavior_data.get("patrol_radius", 0), 
        _behavior_data.get("move_distance_interval", [30, 80]), 
        _should_reset_to_center_out_of_range
    )


func is_out_of_patrol_range() -> bool:
    var _behavior_data: Dictionary = json.behavior_data
    # 区域巡逻模式可能没有 patrol_origin_position，用 get 兜底避免报错
    var _patrol_origin: Vector2 = _behavior_data.get("patrol_origin_position", Vector2.ZERO)

    # 区域巡逻模式：检查是否离所有城市都超出巡逻半径
    var _city_positions: Array = _behavior_data.get("patrol_city_positions", [])
    if not _city_positions.is_empty():
        var _radius_sq: float = pow(_behavior_data.get("patrol_radius", 0), 2)
        if GlobalLocationData.world_math != null and _city_positions.size() >= 4:
            var points := PackedVector2Array(_city_positions)
            var idx: int = GlobalLocationData.world_math.world_nearest(points, global_position, INF)
            return idx < 0 or global_position.distance_squared_to(points[idx]) > _radius_sq
        for _city_pos in _city_positions:
            if global_position.distance_squared_to(_city_pos) <= _radius_sq:
                return false
        return true

    # 正在坠机的修改 - 如果巡逻原点在左上角附近，永远不判定为超出范围
    if _patrol_origin.length() < 100:
        return false
    return global_position.distance_squared_to(_patrol_origin) > pow(_behavior_data.get("patrol_radius", 0), 2)

func view_mode_unchoose():
    view_focus_effect_node.hide()
    view_select_effect_node.hide()

func get_flee_target_position() -> Vector2:
    var _danger_node_list: = get_danger_node_list(false)
    if ArrayUtils.is_empty(_danger_node_list):
        return Vector2.ZERO

    return TeamUtils.get_flee_target_position(self, _danger_node_list)

func custom_on_check_area_body_entered(_body):
    pass

func custom_on_check_area_body_exited(_body):
    pass


func terrain_enter(_terrain_type: int) -> void :
    _terrain_load(_terrain_type)


func terrain_exit(_terrain_type: int) -> void :
    _terrain_load(MWorldConstants.DEFAULT_TERRAIN_TYPE)

func update_save_json():
    json.position = global_position
    json.current_target_location_code = current_target_location_code
    if CommonUtils.is_not_null(ai_node):
        json.ai_data = ai_node.get_save_data()
    json.status_machine_data = status_machine_node.get_save_data()
    json.is_in_location = is_in_location
    json.in_location_code = in_location_code
    json.belong_robber_faction = belong_robber_faction

func get_enter_exit_location_wait_frame_count() -> int:
    return 0

func get_current_battle_id():
    if json.current_battle_id == null:
        return ""

    return json.current_battle_id

func get_battle_team_type_enum():
    if json.battle_team_type_enum == null:
        return ""

    return json.battle_team_type_enum


func not_attack_player():
    will_attack_player_counter = 60 * 8
    will_attack_player = false












func heal_active_soldier_and_all_hero() -> void :
    for _simple_json: Dictionary in json.team:
        if SoldierUtils.is_living_by_json(_simple_json)\
or SoldierUtils.is_hero_by_simple_json(_simple_json):
            SoldierUtils.heal_soldier(_simple_json)

func change_status_with_step_task(_status: int) -> void :
    change_status(_status, Callable(self, "ai_task_finish_step"))

func ai_task_finish_step() -> void :
    json.ai_task.pop_front()

func change_status_to_flee() -> void :
    move_type = MWTeamConstants.MOVE_TYPE_ENUM.FLEE

    change_status_to_move()

func change_status_to_pursue() -> void :
    move_type = MWTeamConstants.MOVE_TYPE_ENUM.PURSUE

    change_status_to_move()

func change_status_to_delete() -> void :
    change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.DELETE)



func maybe_handle_mw_team_node_collision() -> void :
    # 分团系统：敌对NPC检测附近是否有任命队伍
    if not is_player:
        _check_appointed_team_nearby()
        if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
            return

    if CommonUtils.is_null(move_target_node) or not move_target_node.is_open_detact:
        change_status_to_thinking()
        return

    var _meet_mw_team_node: MWTeam = move_target_node

    # 导航到达只表示到了上一次记录的位置。对方可能已走开。
    if not is_player and not _meet_mw_team_node.is_player and (is_appointed_squad() or _meet_mw_team_node.is_appointed_squad()):
        if global_position.distance_squared_to(_meet_mw_team_node.global_position) >= TEAM_CONTACT_DISTANCE_SQ:
            set_move_target(_meet_mw_team_node.global_position)
            return

    if is_player:
        handle_mw_team_node_collision(_meet_mw_team_node)
        return

    if _meet_mw_team_node.is_player:

        if not will_attack_player:
            # 分团系统：跟随中的任命队伍不停止跟随，只是路过
            var _my_behavior: Dictionary = json.get("behavior_data", {})
            if _my_behavior.get("appointed_state", "") == "FOLLOWING":
                return
            # 墨言带路：跟随玩家去驻兵点，不触发对话
            if _my_behavior.get("following_to_garrison", false):
                return
            change_status_to_thinking()
            return

        _meet_mw_team_node.handle_mw_team_node_collision(self)
        return

    if _meet_mw_team_node.move_target_node == self\
and self.get_instance_id() > _meet_mw_team_node.get_instance_id():

        return

    handle_mw_team_node_collision(_meet_mw_team_node)


func handle_mw_team_node_collision(_meet_mw_team_node: MWTeam) -> void :


    if not self.is_player and not _meet_mw_team_node.is_player:

        # 墨言队伍免疫：任何NPC都不能攻击墨言的队伍
        if get_leader_uid() == "mod_hero_0002" or _meet_mw_team_node.get_leader_uid() == "mod_hero_0002":
            return

        # 正在坠机的修改 - 修女队伍免疫：任何NPC都不能攻击修女的队伍
        if get_leader_uid() == "minor_hero_0012" or _meet_mw_team_node.get_leader_uid() == "minor_hero_0012":
            return

        # MOD: 斗奴主队伍免疫：任何NPC都不能攻击斗奴主的队伍
        if get_leader_uid() == "mod_slave_duel_host" or _meet_mw_team_node.get_leader_uid() == "mod_slave_duel_host":
            return

        # MOD: 村庄驻卫者/守军 — 只被玩家队伍攻击，其他队伍碰撞时跳过
        if _is_village_garrison() or _meet_mw_team_node._is_village_garrison():
            if not self.is_player:
                return

        # 正在坠机的修改 - NPC碰撞时检查关系，盟友不互打
        var _rel_value: int = TeamUtils.get_team_rel_value(self, _meet_mw_team_node)
        if _rel_value >= 0:
            return

        TeamUtils.join_battle(self, _meet_mw_team_node)
        return









func refresh_injured_simple_json() -> void :
    npc_injured_simple_json_list = []
    for _simple_json: Dictionary in json.team:
        if _simple_json.living_status == BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY:
            npc_injured_simple_json_list.append(_simple_json)


    if npc_injured_simple_json_list.size() != team_info.hurt_nop:
        print_debug("error: npc_injured_simple_json_list.size() != team_info.hurt_nop")



func custom_get_replenish_prop() -> float:
    return 0.0

func save_decision_ai_data(_ai_type_enum: String) -> void :
    json.decision_ai = _ai_type_enum

func get_decision_ai_data() -> String:
    if json.has("decision_ai"):
        return json.decision_ai
    else:
        return ""

func get_replenish_soldier_speed() -> int:
    return 3

func get_plan_replenish_soldier_nop() -> int:
    return max(_get_nop_max() - team_info.total, 0)

func custom_npc_replenish_soldier(_replenish_nop: int) -> void :
    pass

func add_soldier(_simple_json_list: Array) -> void :
    TeamUtils.repair_simple_json(_simple_json_list, false)
    json.team.append_array(_simple_json_list)


func get_owned_location_code_list() -> Array:
    return SoldierUtils.get_owned_location_code_list(get_leader_uid())

func get_leader_uid() -> String:

    return team_info.leader_json.uid

func get_leader_json() -> Dictionary:
    return team_info.leader_json


func get_nop() -> int:


    return json.team.size()

func get_nop_limit() -> int:
    return team_info.nop_limit

func get_team_name() -> String:
    return team_info.team_name


func refresh_banner() -> void :
    # MOD: 黑月教廷(征伐骑士)不显示旗帜
    if json.has("npc_team_code") and json.npc_team_code == NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT:
        lord_banner_node.hide()
        return
    var leader_json: Dictionary = get_leader_json()
    if leader_json.has("banner_config"):
        lord_banner_node.show()
        lord_banner_node.init_by_banner_config(leader_json.banner_config)

func get_team_small_type() -> String:
    return TeamUtils.get_team_small_type(json)

func get_team_role() -> MWTeamConstants.TEAM_ROLE_ENUM:
    return json.team_role

func update_belong_country(_country_code: String) -> void :
    belong_country = _country_code
    json.belong_country = _country_code

func get_belong_country() -> String:
    return belong_country


func get_belong_robber_faction() -> bool:
    return belong_robber_faction

func update_belong_robber_faction(_belong: bool) -> void:
    belong_robber_faction = _belong
    json.belong_robber_faction = _belong
    if _belong:
        _update_info_color(MWTeamConstants.ROBBER_FACTION_COLOR)
    else:
        _custom_handle_team_info_color()

func get_npc_team_code() -> String:
    return json.get("npc_team_code", "")


func custom_train_start() -> void :
    pass


func custom_train_end() -> void :
    pass

func _heal_all_hero() -> void :
    for _simple_json: Dictionary in json.team:
        if SoldierUtils.is_hero_by_simple_json(_simple_json):
            SoldierUtils.heal_soldier(_simple_json)

func _get_day_night_terrain_rel_speed_mult() -> float:
    return team_info.get_day_night_terrain_rel_speed_mult()

func _custom_handle_delete() -> void :
    pass

func _get_caution_level() -> int:
    return get_leader_json().caution_level

func _get_integrity_level() -> int:
    return get_leader_json().integrity_level

func _get_warlike_level() -> int:
    return int(get_leader_json().get("warlike_level", HeroConstants.WARLIKE_LEVEL_ENUM.BALANCED))

func _get_nop_max() -> int:
    return SoldierUtils.get_nop_by_army_size_level(get_leader_json().army_size_level)

func _init_status() -> void :
    is_init_status = true

    _custom_init_status()

    is_init_status = false


func _handle_npc_recover_injured(_recover_weight: float = 1.0) -> void :
    if [
        MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK, 
        MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.DELETE
    ].has(status_machine_node.get_action_status()):
        return

    if npc_injured_simple_json_list.size() == 0:
        return

    if status_machine_node.get_action_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY:
        _recover_weight *= MWConfig.TEAM_RECOVER_SPEED_RATIO_LOCATION_STAY


    var _operation_ratio: float = _recover_weight * 2 / (npc_injured_simple_json_list.size() + 10)

    var _healed_count: = 0
    for _index: int in range(npc_injured_simple_json_list.size() - 1, -1, -1):
        var _simple_json = npc_injured_simple_json_list[_index]
        if CommonUtils.prob_true(_operation_ratio):
            SoldierUtils.heal_soldier(_simple_json)
            npc_injured_simple_json_list.remove_at(_index)
            _healed_count += 1

    if _healed_count > 0:
        team_info.count += _healed_count
        team_info.hurt_nop -= _healed_count
        _update_info_count()


func _check_will_spare_enemy_caravan(_mw_team_node: MWTeam) -> bool:

    if get_team_role() != MWTeamConstants.TEAM_ROLE_ENUM.LORD:
        return false

    if not [MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY, MWTeamConstants.TEAM_ROLE_ENUM.ROBBER]\
\
.has(_mw_team_node.get_team_role()):
        return false


    match _get_integrity_level():
        HeroConstants.INTEGRITY_LEVEL_ENUM.BRUTAL:
            # 降低领主追击村民的概率：残暴领主对村民只有极低概率追击
            if _mw_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER \
            and CommonUtils.prob_true(TeamConfig.MW_TEAM_SEARCH_ENEMY_INTERVAL_COUNTER * 0.002):
                return false
            elif _mw_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY:
                return false
            else:
                return true

        HeroConstants.INTEGRITY_LEVEL_ENUM.PETTY:
            # 非好人领主不会攻击恶势力队伍
            if _mw_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
                return true
            if _mw_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER:
                return true

        HeroConstants.INTEGRITY_LEVEL_ENUM.NEUTRAL:
            # 非好人领主不会攻击恶势力队伍（中立领主极低概率攻击）
            if _mw_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
                if CommonUtils.prob_true(TeamConfig.MW_TEAM_SEARCH_ENEMY_INTERVAL_COUNTER * 0.0025):
                    return false
                else:
                    return true
            if _mw_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY\
and CommonUtils.prob_true(TeamConfig.MW_TEAM_SEARCH_ENEMY_INTERVAL_COUNTER * 0.002):
                return false
            else:
                return true

        HeroConstants.INTEGRITY_LEVEL_ENUM.RIGHTEOUS:
            # 好人领主会攻击恶势力
            if _mw_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
                return false
            return true

        HeroConstants.INTEGRITY_LEVEL_ENUM.NOBLE:
            # 好人领主会攻击恶势力
            if _mw_team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
                return false
            return true

    return false

func _open_or_close_detect(_is_open_detect: bool, is_force: = false) -> void :
    if is_open_detact == _is_open_detect and not is_force:
        return

    is_open_detact = _is_open_detect

    if _is_open_detect:
        check_area_node.get_node("CollisionShape2D").disabled = false
        self.get_node("CollisionShape2D").disabled = false
    else:
        check_area_node.get_node("CollisionShape2D").disabled = true
        self.get_node("CollisionShape2D").disabled = true

func _custom_init_status() -> void :
    if json.has("status_machine_data"):
        if [
            MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.MOVE, 
            MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE
        ].has(json.status_machine_data.status):

            load_init_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.THINKING)
        else:

            load_init_status(json.status_machine_data.status)
    else:

        load_init_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.THINKING)

func _custom_handle_team_info_color() -> void :
    pass


func _custom_get_dialogue_leader_name() -> String:
    return team_info.leader_name

func _custom_handle_ally_relation_gain_after_battle(_value_factor: float) -> void :
    pass

func _show_or_hide_body(
    _is_show: bool, is_force: = false, 
    _player_animation: = true
) -> void :
    if is_show == _is_show and not is_force:
        return

    is_show = _is_show

    if _is_show:
        check_choose_area_node.show()
        if _player_animation:
            show_animation()
        else:
            self.show()
    else:
        check_choose_area_node.hide()
        if _player_animation:
            disappear_animation()
        else:
            self.hide()

func _custom_move() -> void :
    pass

func _handle_danger_tag_style(_level: int) -> void :

    if view_level == _level:
        pass
    else:
        var _tween = get_tree().create_tween()
        _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        if _level >= 2:
            _tween.tween_property(danger_tag_node, "modulate:a", 1.0, 0.3)
        else:
            _tween.tween_property(danger_tag_node, "modulate:a", 0.0, 0.3)


    if _level >= 2:
        var _danger_config = TeamUtils.get_danger_config_by_node(self, WSData.get_player_team_node())
        var _tween = get_tree().create_tween()
        _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _tween.tween_property(danger_tag_node, "self_modulate", _danger_config.color, 0.3)

func _terrain_load(_terrain_type: int) -> void :
    _save_terrain_type(_terrain_type)
    if not MWConfig.TERRAIN_TYPE_CONFIG.has(_terrain_type):
        return

    var _config = MWConfig.TERRAIN_TYPE_CONFIG.get(_terrain_type)
    if _config.has("speed_mult"):
        team_info.update_speed_terrain_mult(_config.speed_mult)
    if _config.has("investigation_range_mult"):
        _update_investigation_area_length_mult(_config.investigation_range_mult)

func _save_terrain_type(_terrain_type: int):

    json.pre_terrain_type = CommonUtils.get_value(json, "terrain_type", _terrain_type)
    json.terrain_type = _terrain_type
    _handle_terrain_type_change_custom(_terrain_type)


func _handle_terrain_type_change_custom(_terrain_type: int) -> void :
    pass


func _update_investigation_area_length_mult(_mult: float) -> void :
    pass


func _custom_physics_process(delta):
    pass








































func _npc_food_consume(_mult: float):
    if is_player:
        return

    var _food_stock_value = team_info.npc_food_consume(_mult)
    if _food_stock_value <= 0 and not is_player:
        if is_appointed_squad():
            # 保留英雄、士兵和供给账户，交由分队的失联行为处理。
            if bool(json.get("p1c_real_supply", false)):
                change_status_to_thinking()
            return
        if EconomyMarketPilot1AUtils.is_pilot_team_json(json):
            EconomyMarketPilot1AUtils.on_team_starved(json)
        delete(false)

func _update_debug_info():
    if not GameConfig.SHOW_TEAM_DEBUF_INFO:
        return

    var _text = "食物存量: {0}\n士气: {1}\n人数: {2}\n战斗力: {3}\n移速: {4}\n德里: {5}"
    _text = StringUtils.replace(
        _text, 
        [
            team_info.food_stock_value, int(team_info.current_morale), 
            team_info.count, team_info.combat_power, team_info.get_speed(), team_info.money
        ]
    )
    CommonUtils.set_text(debug_info_node, _text)


func _handle_morale_recover(_time: float):

    if status_machine_node.get_action_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return

    var _plus_morale: float = TeamUtils.get_plus_morale_recover(team_info.current_morale, team_info.base_morale, _time)
    if _plus_morale != 0.0:
        json.morale += _plus_morale


    if is_player and json.morale <= 0:

        var flee_soldier_record: = {}
        for _soldier_simple_json: Dictionary in json.team:
            if SoldierUtils.is_hero2(_soldier_simple_json):
                continue

            var soldier_json: Dictionary = SoldierUtils.get_json_by_uid(_soldier_simple_json.uid)

            if soldier_json.star >= BattleSceneConfig.FLEE_MAX_SOLDIER_STAR:
                continue

            var _prob: float = _time * 0.008 / soldier_json.star
            if CommonUtils.prob_true(_prob):
                if not flee_soldier_record.has(soldier_json.name):
                    flee_soldier_record[soldier_json.name] = 0

                flee_soldier_record[soldier_json.name] += 1

                json.team.erase(_soldier_simple_json)


        if flee_soldier_record.size() > 0:
            for _key in flee_soldier_record.keys():
                GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.SOLDIER_FLEE_MESSAGE, [flee_soldier_record.get(_key), _key])

func _custom_to_day():
    pass

func _custom_to_night():
    pass

func _update_info_color(_color: Color):
    CommonUtils.update_color(name_node, _color)
    CommonUtils.update_color(count_node, _color)


# MOD(第十一轮性能): 建队全量刷新之前的准备钩子，默认空实现
func _custom_prepare_team_info() -> void :
    pass


func _custom_init():
    pass




























func _update_info_count():
    if is_player:
        _update_count(team_info.count, team_info.total)
    else:
        update_view_level_and_count_info(view_level)


func _handle_medical_and_operation(_time_weight: int):
    if team_info.hp_percent >= 100:
        return

    var _skill = team_info.skill_medical



    var _hp_percent_pre: float = _time_weight * (0.3 + _skill * SkillConfig.SKILL_MEDICAL_EFFECT_WEIGHT_CONFIG)

    if status_machine_node.get_action_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.MOVE:
        pass
    elif status_machine_node.get_action_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE:
        _hp_percent_pre *= MWConfig.TEAM_RECOVER_SPEED_RATIO_IDLE
    elif status_machine_node.get_action_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY:
        _hp_percent_pre *= MWConfig.TEAM_RECOVER_SPEED_RATIO_LOCATION_STAY


    var _extra_nop = _skill
    var _extra_hp_percent = _skill * 0.1

    var _injured_simple_json_list: = []

    for _simple_json in json.team:

        if _simple_json.living_status == BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY:
            _injured_simple_json_list.append(_simple_json)
            continue

        var _is_complete_recover = SoldierUtils.plus_hp_percent(_simple_json, _hp_percent_pre)
        if not _is_complete_recover and _extra_nop > 0:

            _extra_nop -= 1
            SoldierUtils.plus_hp_percent(_simple_json, _hp_percent_pre)

    var _skill_operation_ratio: float = SkillUtils.get_skill_operation_ratio(
        self.team_info.skill_operation, _time_weight, _injured_simple_json_list.size()
    )

    self._handle_operation(_injured_simple_json_list, _skill_operation_ratio)


func _handle_operation(_injured_simple_json_list: Array, _skill_operation_ratio: float) -> void :
    if _skill_operation_ratio < 0.001:
        return

    if ArrayUtils.is_empty(_injured_simple_json_list):
        return

    for _injured_simple_json in _injured_simple_json_list:
        if CommonUtils.prob_true(_skill_operation_ratio):
            _injured_simple_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE

var escort_marked := false

func mark_escort(active: bool) -> void:
    if escort_marked == active:
        return
    escort_marked = active
    _update_team_name(get_team_name())


func _update_team_name(_name):
    CommonUtils.update_texture3(
        role_type_icon_node, 

        TeamUtils.get_team_role_type_icon(get_team_role())
    )
    CommonUtils.set_text(name_node, "【护运】" + str(_name) if escort_marked else _name)

func _update_count(_active_nop: int, _total: int) -> void :
    if _active_nop == _total:
        _update_count_origin(str(_active_nop))
    else:
        _update_count_origin(str(_active_nop) + "/" + str(_total))

func _update_count_origin(_str: String) -> void :
    CommonUtils.set_text(count_node, _str)

func _custom_timer_timeout() -> void :
    pass

func _player_color_mark() -> void :
    _update_info_color(CommonConstants.COLOR_ENUM.BLUE_LIGHT)

func _country_color_mark() -> void :
    var _color: Color = CountryUtils.get_country_color(belong_country)
    _update_info_color(_color)





























func _on_check_area_body_entered(body):
    if body == self:
        return

    warning_team_list.append(body)
    custom_on_check_area_body_entered(body)


func _on_check_area_body_exited(body):
    if body == self:
        return

    warning_team_list.erase(body)
    custom_on_check_area_body_exited(body)


func _on_check_choose_area_cancel_focus():
    focus_effect_node.hide()
    view_focus_effect_node.hide()


func _on_check_choose_area_click():
    if not GlobalNode.is_world_input_active():
        return







    emit_signal("choose_team_sign", self, true)

    if GlobalNode.is_show_mode():
        view_select_effect_node.show()
    else:
        select_effect_node.show()

func _on_check_choose_area_right_click_sign():
    if not GlobalNode.is_world_input_active():
        return

    emit_signal("choose_team_sign", self, false)

func _on_check_choose_area_focus():





    if GlobalNode.is_show_mode():
        view_focus_effect_node.show()
    else:
        focus_effect_node.show()













func _on_timer_timeout():
    _custom_timer_timeout()


func _on_navigation_agent_2d_link_reached(details: Dictionary) -> void :






    if WSLinkData.check_is_location_gate(details.rid):
        gate_exit_point = details.link_exit_position
        gate_location_code = WSLinkData.get_location_code(details.rid)
        change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ACROSS_GATE)


func _on_check_area_area_entered(area: Area2D) -> void :
    pass

func _on_check_area_area_exited(area: Area2D) -> void :
    pass



# 分团系统：检测附近是否有敌对任命队伍，有则触发战斗
func _check_appointed_team_nearby() -> void :
    if is_appointed_squad() or get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return
    # 同时接触前后两队时，先碰到谁就拦谁。警戒区回调的插入顺序不代表距离。
    var nearest: MWTeam
    var nearest_distance := 30.0 * 30.0
    for node in warning_team_list:
        if not is_instance_valid(node) or not node is MWTeam or not node.is_appointed_squad():
            continue
        var distance := global_position.distance_squared_to(node.global_position)
        if distance >= nearest_distance or not node.available_for_squad_battle(self):
            continue
        if not available_for_squad_battle():
            return
        if TeamUtils.get_team_rel_value(self, node) < 0:
            nearest = node
            nearest_distance = distance
    if nearest != null:
        handle_mw_team_node_collision(nearest)
