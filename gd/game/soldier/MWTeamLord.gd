# 正在坠机的修改


class_name MWTeamLord extends MWTeam

@onready var lord_decision_ai_node: Node = $LordDecisionAI

# MOD: 保存守军被击败时的战斗信息，供capture_village判断击败方
# 技术必要性：super.handle_battle_end()会调用clear_battle_data()清空current_battle_id，
# 之后触发的delete()备份路径无法获取战斗ID，需要提前保存
var _mod_defender_battle_id: String = ""
var _mod_defender_battle_team_type: String = ""
# MOD: 标记守军是否因战败而被删除（区分战败删除和互灭后删除）
var _mod_defender_was_defeated: bool = false


# MOD: 村庄驻卫者/守军队伍 - 覆盖get_leader_uid()，因为TeamInfo从士兵列表构建leader_json
# 导致get_leader_uid()返回士兵UID而非"village_guard"/"village_defender"
func get_leader_uid() -> String:
    if json.get("leader_uid", "") == "village_guard":
        return "village_guard"
    if json.get("leader_uid", "") == "village_defender":
        return "village_defender"
    return super.get_leader_uid()


# 判断是否为村庄驻卫/守军类型
func _is_village_garrison() -> bool:
    var _uid: String = json.get("leader_uid", "")
    return _uid == "village_guard" or _uid == "village_defender"


# ==================== 村庄驻卫者领主支援系统 ====================

# 驻卫者被攻击时搜索同国领主的半径（像素）
const GARRISON_SUPPORT_LORD_SEARCH_RADIUS: = 1200.0
# 驻卫者支援领主检查间隔（帧）
const GARRISON_SUPPORT_SCAN_INTERVAL: = 90
# 领主直接参战距离（像素），在此距离内直接加入战斗，超出则先移动到驻卫者附近
const GARRISON_SUPPORT_JOIN_DIRECT_RADIUS: = 40.0


# MOD: 覆盖join_battle - 驻卫者被攻击时同王国领主赶来支援
func join_battle(_battle_id: String, _battle_team_type_enum: String = ""):
    super.join_battle(_battle_id, _battle_team_type_enum)

    # 领主到达战场后清除支援行军标记
    if json.has("behavior_data"):
        json.behavior_data.erase("is_moving_to_support_garrison")

    if _is_village_garrison():
        _call_nearby_lords_to_support(_battle_id)


func _call_nearby_lords_to_support(_battle_id: String) -> void :
    var _country: String = get_belong_country()
    if _country == WSCountryData.COUNTRY_NAME_ENUM.NONE:
        return
    var _search_radius_sq: float = GARRISON_SUPPORT_LORD_SEARCH_RADIUS * GARRISON_SUPPORT_LORD_SEARCH_RADIUS
    var _join_direct_sq: float = GARRISON_SUPPORT_JOIN_DIRECT_RADIUS * GARRISON_SUPPORT_JOIN_DIRECT_RADIUS

    for _node in WSData.team_node_info.values():
        if not is_instance_valid(_node):
            continue
        if _node == self:
            continue
        if not _node is MWTeamLord:
            continue
        if _node._is_village_garrison():
            continue
        if _node.get_belong_country() != _country:
            continue
        if _node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
            continue
        # 已经命令过移动支援的领主不再重复命令
        if _node.json.get("behavior_data", {}).get("is_moving_to_support_garrison", false):
            continue
        var _dist_sq: float = CommonUtils.get_distance_square(self, _node)
        if _dist_sq > _search_radius_sq:
            continue

        if _dist_sq <= _join_direct_sq:
            # 足够近，直接加入战斗
            _node.join_battle(_battle_id)
        else:
            # 距离远，先移动到驻卫者附近，由碰撞系统自然触发参战
            if not _node.json.has("behavior_data"):
                _node.json.behavior_data = {}
            _node.json.behavior_data.is_moving_to_support_garrison = true
            _node.move_to_team(self, false, true)


# MOD: 村庄驻卫者/守军 - 在init流程中设置王国旗帜到leader_json
# 技术必要性：驻军和守军都没有hero_json，无法通过正常流程获取旗帜
func _custom_init() -> void :
    if _is_village_garrison():
        var _country_code: String = json.get("belong_country", "")
        var _banner_config: Dictionary = _get_kingdom_banner_config(_country_code)
        if not _banner_config.is_empty():
            if not team_info.leader_json.has("banner_config"):
                team_info.leader_json.banner_config = _banner_config
    super._custom_init()


func _get_kingdom_banner_config(_country_code: String) -> Dictionary:
    match _country_code:
        WSCountryData.COUNTRY_NAME_ENUM.LUCIANA:
            return {"shape_code": "shape_0021", "shape_color": Color("1d3248"), "emblem_code": "emblem_0054", "emblem_color": Color("cf9f3e")}
        WSCountryData.COUNTRY_NAME_ENUM.EDRAS:
            return {"shape_code": "shape_0022", "shape_color": Color("4c2e5d"), "emblem_code": "emblem_0056", "emblem_color": Color("bdbdbd")}
        WSCountryData.COUNTRY_NAME_ENUM.DORDAR:
            return {"shape_code": "shape_0017", "shape_color": Color("5189ab"), "emblem_code": "emblem_0058", "emblem_color": Color("e1a815")}
        WSCountryData.COUNTRY_NAME_ENUM.HASKAL:
            return {"shape_code": "shape_0013", "shape_color": Color("b69037"), "emblem_code": "emblem_0060", "emblem_color": Color("8d3332")}
    return {}


func status_thinking_action() -> void :
    # MOD: 村庄驻卫者/守军不执行AI决策（不巡逻/不逃跑/不主动攻击）
    if _is_village_garrison():
        return
    lord_decision_ai_node.action()


# ==================== 领主支援玩家系统 ====================

# 支援常量
const SUPPORT_DURATION_MSEC: = 32000
const SUPPORT_HALF_RELATION_EXTRA_MSEC: = 15000
const SUPPORT_FOLLOW_MAX_DISTANCE: = 140
const SUPPORT_BATTLE_JOIN_DISTANCE: = 88
const SUPPORT_LOST_TRACK_WAIT_MSEC: = 8000


func is_supporting_player() -> bool:
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    return _behavior_data.get("is_supporting_player", false)


func _is_in_half_relation_period() -> bool:
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    if not _behavior_data.get("is_supporting_player", false):
        var _half_end_time: int = _behavior_data.get("support_half_relation_end_time_msec", 0)
        if _half_end_time > 0:
            return Time.get_ticks_msec() < _half_end_time
    return false


func start_support_player() -> void :
    if not json.has("behavior_data"):
        json.behavior_data = {}
    
    var _player_node: MWTeam = TeamUtils.get_player_team_node()
    if _player_node == null:
        return
    
    var _current_time_msec: int = Time.get_ticks_msec()
    
    # 保存原始巡逻原点
    var _original_patrol_origin: Vector2 = json.behavior_data.get("patrol_origin_position", self.global_position)
    
    # 设置支援状态数据
    json.behavior_data.is_supporting_player = true
    json.behavior_data.support_start_time_msec = _current_time_msec
    json.behavior_data.support_original_patrol_origin = _original_patrol_origin
    json.behavior_data.support_half_relation_end_time_msec\
= _current_time_msec + SUPPORT_DURATION_MSEC + SUPPORT_HALF_RELATION_EXTRA_MSEC
    
    # 设置AI类型
    json.behavior_data.ai_data = HeroConstants.LORD_DECISION_AI_TYPE_ENUM.FOLLOW_PLAYER
    
    # 开始跟随玩家（不使用pursue/flee，避免触发追击状态）
    move_to_team(_player_node, false, false)


func _end_support_player() -> void :
    if not json.has("behavior_data"):
        return
    
    var _current_time_msec: int = Time.get_ticks_msec()
    
    # 标记支援结束，设置好感度半效截止时间
    json.behavior_data.is_supporting_player = false
    json.behavior_data.support_half_relation_end_time_msec\
= _current_time_msec + SUPPORT_HALF_RELATION_EXTRA_MSEC
    
    # 重设AI为巡逻
    json.behavior_data.ai_data = HeroConstants.LORD_DECISION_AI_TYPE_ENUM.NONE
    
    # 恢复原始巡逻原点
    if json.behavior_data.has("support_original_patrol_origin"):
        json.behavior_data.patrol_origin_position = json.behavior_data.support_original_patrol_origin
    
    # 停用队友追踪
    reset_move_target_node()
    
    # 就近寻找敌对势力
    _find_enemy_or_return_to_patrol()


func _find_enemy_or_return_to_patrol() -> void :
    var _enemy_node: MWTeam = _find_nearest_hostile_team()
    
    if _enemy_node != null:
        # 找到敌对势力，追击
        move_to_team(_enemy_node, true, true)
    else:
        # 没有找到敌对势力，返回原巡逻地
        var _behavior_data: Dictionary = json.behavior_data
        var _patrol_origin: Vector2 = _behavior_data.get("patrol_origin_position", self.global_position)
        
        var _random_offset: Vector2 = Vector2(
            CommonUtils.random_num2(-100, 100),
            CommonUtils.random_num2(-100, 100)
        )
        
        move_to_target(_patrol_origin + _random_offset, true, true)


func _find_nearest_hostile_team() -> MWTeam:
    var _nearest_node: MWTeam = null
    var _nearest_distance_sq: float = INF
    var _search_radius: float = 500.0
    
    var _all_team_nodes: Array = GlobalLocationData.nearby_teams(global_position, _search_radius * _search_radius)
    for _node in _all_team_nodes:
        if _node == self:
            continue
        if _node == TeamUtils.get_player_team_node():
            continue
        
        var _dist_sq: float = CommonUtils.get_distance_square(self, _node)
        if _dist_sq > _search_radius * _search_radius:
            continue
        
        if _dist_sq < _nearest_distance_sq:
            var _rel_enum = TeamUtils.get_team_rel_type_enum(self, _node)
            if _rel_enum == MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE:
                _nearest_distance_sq = _dist_sq
                _nearest_node = _node
    
    return _nearest_node


# 支援跟随专用的跟随距离（像素），比默认32更紧密
const SUPPORT_FOLLOW_OFFSET_SQUARE: = 20 * 20


# 压制支援期间的碰撞检测，避免重复弹出对话
func maybe_handle_mw_team_node_collision() -> void :
    if is_supporting_player():
        return
    # MOD: 征伐骑士完全中立 — 不追击任何队伍: 到达目标后直接停下,
    #      不再把碰撞转交给对方(否则会追着玩家反复弹对话)。
    #      旧存档里已经在追击的队伍, 走到玩家身边时也会在这里终止。
    if get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BLACK_MOON_PAPACY:
        if CommonUtils.is_not_null(move_target_node):
            reset_move_target_node()
            change_status_to_thinking()
        return
    super.maybe_handle_mw_team_node_collision()


# 每帧检查支援状态（距离、时间），并紧跟在玩家身后
func _custom_physics_process(delta) -> void :
    # 村庄驻卫者/守军：持续扫描同国领主支援（join_battle 一次性触发不可靠）
    if _is_village_garrison():
        if counter % GARRISON_SUPPORT_SCAN_INTERVAL == 0:
            var _battle_id: String = get_current_battle_id()
            if not _battle_id.is_empty() and get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
                _call_nearby_lords_to_support(_battle_id)
        return

    # 领主支援驻卫者/守军行军：检查驻卫/守军是否还在战斗，若已结束则停止行军
    if json.get("behavior_data", {}).get("is_moving_to_support_garrison", false):
        var _garrison_still_fighting: bool = false
        for _node in WSData.team_node_info.values():
            if is_instance_valid(_node) and _node is MWTeamLord and _node._is_village_garrison()\
            and _node.get_belong_country() == get_belong_country()\
            and _node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
                _garrison_still_fighting = true
                break
        if not _garrison_still_fighting:
            json.behavior_data.erase("is_moving_to_support_garrison")
            reset_move_target_node()
            change_status_to_idle()

    if not is_supporting_player():
        return
    
    var _current_time_msec: int = Time.get_ticks_msec()
    var _start_time_msec: int = json.behavior_data.get("support_start_time_msec", 0)
    
    # 检查时间是否超过32秒
    if _current_time_msec - _start_time_msec >= SUPPORT_DURATION_MSEC:
        _end_support_player()
        return
    
    # 检查距离：
    #   ≤ 140px: 紧跟随
    #   > 140px: 原地等待8秒，期间玩家回到140px内则重连，超时结束支援
    var _player_node: MWTeam = TeamUtils.get_player_team_node()
    if _player_node != null:
        var _distance_sq: float = CommonUtils.get_distance_square(self, _player_node)
        var _lost_track_start: int = json.behavior_data.get("support_lost_track_start_msec", 0)
        
        if _distance_sq <= SUPPORT_FOLLOW_MAX_DISTANCE * SUPPORT_FOLLOW_MAX_DISTANCE:
            # 在跟随范围内
            if _lost_track_start != 0:
                # 玩家回来了，清除等待标记，重新跟随
                json.behavior_data.support_lost_track_start_msec = 0
                move_to_team(_player_node, false, false)
            if move_type == MWTeamConstants.MOVE_TYPE_ENUM.DYNAMIC:
                set_move_target(_player_node.global_position)
            return
        
        # 超出140px
        if _lost_track_start == 0:
            # 刚开始脱队，记录开始等待时间，停在原地
            json.behavior_data.support_lost_track_start_msec = _current_time_msec
            move_to_target(self.global_position, false, false)
            return
        
        # 检查等待是否超过8秒
        if _current_time_msec - _lost_track_start >= SUPPORT_LOST_TRACK_WAIT_MSEC:
            _end_support_player()
            return


# 支援期间和结束后15秒内共同战斗的好感度减半
# 支援期间领主队伍损伤过高时扣减好感
func _custom_handle_ally_relation_gain_after_battle(_value_factor: float) -> void :
    var _current_time_msec: int = Time.get_ticks_msec()
    var _behavior_data: Dictionary = json.get("behavior_data", {})

    # 支援期间根据领主队伍损伤程度扣减好感
    if _behavior_data.get("is_supporting_player", false):
        var _damage_percent: int = 100 - team_info.hp_percent
        if _damage_percent >= 95:
            SoldierUtils.plus_player_relation_value(get_leader_uid(), -4.0, true)
            return
        elif _damage_percent >= 80:
            SoldierUtils.plus_player_relation_value(get_leader_uid(), -2.0, true)
            return
        elif _damage_percent >= 66:
            SoldierUtils.plus_player_relation_value(get_leader_uid(), -1.0, true)
            return
        elif _damage_percent >= 55:
            # 不加好感也不扣好感
            return

    # 判断是否在好感度半效期
    var _is_half_relation: bool = false

    if _behavior_data.get("is_supporting_player", false):
        # 正在支援中（损伤 < 55%）
        _is_half_relation = true
    else:
        var _half_end_time: int = _behavior_data.get("support_half_relation_end_time_msec", 0)
        if _half_end_time > 0 and _current_time_msec < _half_end_time:
            # 支援结束后15秒内
            _is_half_relation = true

    var _adjusted_value: float = _value_factor
    if _is_half_relation:
        _adjusted_value = _value_factor / 2.0
        # 半效期间不应用2.2.12好感度乘数，保持魔改版支援系统半效逻辑
    else:
        # 2.2.12: 增加帮助领主战斗后的好感度值（约2倍乘数，仅非支援时生效）
        var _multiplier: float = 2.0
        if _adjusted_value > 0.0:
            _multiplier = clampf(2.0 - (_adjusted_value / 10.0), 1.0, 2.0)
            _adjusted_value = _multiplier * _adjusted_value

    SoldierUtils.plus_player_relation_value(
        get_leader_uid(), _adjusted_value,
        true
    )

func handle_patrol_origin_position() -> void :

    # MOD: 村庄驻卫者/守军已经预设了patrol数据，跳过
    if _is_village_garrison():
        return

    # 正在坠机的修改 - 有自定义出生坐标的领主, 以出生坐标为巡逻原点(防止离开岛屿)
    var _lord_config: Dictionary = LordConfig.LORD_CONFIG.get(json.get("leader_uid", ""), {})
    if _lord_config.has("custom_spawn_position"):
        json.behavior_data.patrol_origin_position = _lord_config.custom_spawn_position
        return

    var _lord_patrol_strategy_enum: MWTeamConstants.LORD_PATROL_STRATEGY_ENUM = \
_get_lord_patrol_strategy()


    json.behavior_data.patrol_origin_position = \
_generate_patrol_origin_position(_lord_patrol_strategy_enum)

    # 正在坠机的修改 - 无领地Boss(如强寇)巡逻原点为(0,0)时，使用当前位置
    if json.behavior_data.patrol_origin_position.length() < 100:
        json.behavior_data.patrol_origin_position = self.global_position


func custom_get_replenish_prop() -> float:
    # MOD: 村庄驻卫者/守军不补充兵力
    if _is_village_garrison():
        return 0.0
    # 正在坠机的修改 - 非真正领主(如强寇Boss)不补充兵力
    var _npc_code: String = json.get("npc_team_code", "")
    if NpcTeamConfig.VILLAIN_BOSS_CONFIG.has(_npc_code):
        return 0.0
    # 正在坠机的修改 - 固定兵力上限的领主达到上限后不补充
    var _lord_config: Dictionary = LordConfig.LORD_CONFIG.get(json.get("leader_uid", ""), {})
    if _lord_config.has("fixed_max_troop"):
        if team_info.count >= _lord_config.fixed_max_troop:
            return 0.0

    var _army_ratio: float = team_info.count * 1.0 / _get_nop_max()
    var _army_ratio_min_max: = []

    match _get_caution_level():
        HeroConstants.CAUTION_LEVEL_ENUM.CAUTIOUS:
            _army_ratio_min_max = [0.5, 0.6]
        HeroConstants.CAUTION_LEVEL_ENUM.NEUTRAL:
            _army_ratio_min_max = [0.4, 0.55]
        HeroConstants.CAUTION_LEVEL_ENUM.RECKLESS:
            _army_ratio_min_max = [0.3, 0.5]

    if _army_ratio < _army_ratio_min_max[0]:
        return 1.0

    return CommonUtils.get_section_value([0.3, 0.05], _army_ratio_min_max, _army_ratio)


func get_location_sub_status_by_thinking() -> Dictionary:
    match get_decision_ai_data():
        HeroConstants.LORD_DECISION_AI_TYPE_ENUM.REPLENISH_TROOPS:
            return {
                "status": MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY_SUB_NPC_REPLENISH, 
                "callable": Callable()
            }

    return {
        "status": MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY_SUB_EXIT, 
        "callable": Callable()
    }


func custom_npc_replenish_soldier(_replenish_nop: int) -> void :
    var _lord_config: Dictionary = LordConfig.LORD_CONFIG.get(json.leader_uid)
    # 正在坠机的修改 - 固定兵力上限的领主补充时不超过上限
    if _lord_config.has("fixed_max_troop"):
        var _max_add: int = _lord_config.fixed_max_troop - team_info.count
        _replenish_nop = clampi(_replenish_nop, 0, _max_add)
        if _replenish_nop <= 0:
            return
    # 经营支柱 第一阶段 1C：领主补兵拆分「预留 → 按实际招到人数扣款/扣粮 → 退还多预留余额」（覆盖全部标准领主）
    var _p1c_resv: Dictionary = {}
    var _luid_1c: String = str(json.get("leader_uid", ""))
    if EconomyMarketPilot1BUtils.is_eligible_1c_lord(_luid_1c) and EconomyMarketBgUtils.has_active_state():
        _p1c_resv = EconomyMarketPilot1BUtils.reserve_lord_replenish_budget(
            WSData.economy_data[EconomyMarketBgConstants.DATA_KEY],
            _luid_1c, json, _replenish_nop, {"current_nop": team_info.count}
        )
        if not bool(_p1c_resv.get("bypassed", true)):
            _replenish_nop = int(_p1c_resv.get("approved_add", 0))
            if _replenish_nop <= 0:
                return
    var _simple_json_list: Array = TeamUtils.generate_team_json_list_by_team_config(
        _lord_config.team_config, _replenish_nop, true, false
    )

    add_soldier(_simple_json_list)
    if not _p1c_resv.is_empty() and not bool(_p1c_resv.get("bypassed", true)) and EconomyMarketBgUtils.has_active_state():
        EconomyMarketPilot1BUtils.finalize_lord_replenish_actual(
            WSData.economy_data[EconomyMarketBgConstants.DATA_KEY],
            _luid_1c, json, _p1c_resv, _simple_json_list.size()
        )


    WSLocationData.plus_population_working_age_by_nop(
        in_location_code, 
        - _simple_json_list.size(), 

        LocationConfig.POPULATION_WORKING_AGE_LORD_CONSCRIPTION_DISCOUNT
    )

    refresh_nop_info()

# 正在坠机的修改 - 领主补兵速度翻2.5倍
func get_replenish_soldier_speed() -> int:
    return int(3 * 2.5)

func reach_location() -> void :
    # 经营支柱 第一阶段 1C：领主真实抵达城市/村庄补给时，用领地军费从当地市场实购面包（无粮绝不强提）
    var _luid_r: String = str(json.get("leader_uid", ""))
    if get_decision_ai_data() == HeroConstants.LORD_DECISION_AI_TYPE_ENUM.REPLENISH_TROOPS and EconomyMarketPilot1BUtils.is_eligible_1c_lord(_luid_r) and EconomyMarketBgUtils.has_active_state():
        var _st_r: Dictionary = WSData.economy_data[EconomyMarketBgConstants.DATA_KEY]
        var _p1b_r: Dictionary = EconomyMarketPilot1BUtils.get_1b_readonly(_st_r)
        if _luid_r == EconomyMarketPilot1BUtils.PILOT_LORD_UID or _p1b_r.get("lord_supply", {}).has(_luid_r):
            var _ls_r: Dictionary = EconomyMarketPilot1BUtils.ensure_lord_supply_entry(_st_r, _luid_r)
            if not _ls_r.is_empty() and int(_ls_r.get("granary_bread_units", 0)) < 2:
                EconomyMarketPilot1BUtils.lord_buy_grain_from_market(_st_r, _luid_r, current_target_location_code, 2)

    if get_decision_ai_data() == HeroConstants.LORD_DECISION_AI_TYPE_ENUM.REPLENISH_TROOPS\
and WSLocationData.get_location_type(current_target_location_code) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
        change_status_to_location_outside_replenish()
        return

    change_status_to_location_stay()

func exit_location_end() -> void :
    GlobalLocationData.handle_hero_team_exit_location(in_location_code, get_uid())

func enter_location() -> void :
    GlobalLocationData.handle_hero_team_enter_location(in_location_code, get_uid())



func get_after_battle_thank_dialogue_template(_relation_gain_after_battle_factor: float) -> Dictionary:
    var _dialogue_gd_path: String = _dialogue_gd_path()
    # MOD修复: 空路径检查
    if _dialogue_gd_path.is_empty():
        return {}
    var _dialogue_node: BaseDialogue = CommonUtils.load_gd(_dialogue_gd_path)
    # MOD修复: 空值检查
    if _dialogue_node == null or not is_instance_valid(_dialogue_node):
        return {}
    return _dialogue_node.get_after_battle_thank_dialogue_template(_relation_gain_after_battle_factor)

func get_dialogue_template(
    _a_team_dialogue_info: Dictionary, 
    _b_team_dialogue_info: Dictionary
) -> Dictionary:
    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return TempDialogue.COMMON_BATTLE_0001

    # MOD: 村庄驻卫者/守军对话路由
    # 技术必要性：驻军和守军都没有hero_json，无法走正常领主对话流程
    if _is_village_garrison():
        var _dialogue_node: BaseDialogue = CommonUtils.load_gd(DialogueUtils.get_dialogue_path("VillageGuardDialogue"))
        _dialogue_node.set_a_team_dialogue_info(_a_team_dialogue_info)
        _dialogue_node.set_b_team_dialogue_info(_b_team_dialogue_info)
        return _dialogue_node.get_current_dialogue_template()

    var _dialogue_gd: LordDialogueBase = DialogueUtils.get_dialogue_gd_by_hero_uid(get_leader_uid())

    # MOD修复: 空值检查 — 如果领主没有对话文件, 返回通用对话模板防止崩溃
    if _dialogue_gd == null or not is_instance_valid(_dialogue_gd):
        print("[MOD] 警告: 领主 ", get_leader_uid(), " 无对话GD文件, 使用通用对话模板")
        return TempDialogue.COMMON_BATTLE_0001

    _dialogue_gd.set_a_team_dialogue_info(_a_team_dialogue_info)
    _dialogue_gd.set_b_team_dialogue_info(_b_team_dialogue_info)

    return _dialogue_gd.get_current_dialogue_template()

# MOD: handle_battle_end — 主触发路径，战斗系统直接调用，最可靠
func handle_battle_end(_battle_result_enum: String, _ally_relation_gain_after_battle_factor: float = 0.0) -> void :
    var _is_guard: bool = json.get("leader_uid", "") == "village_guard"
    var _is_defender: bool = json.get("leader_uid", "") == "village_defender"
    var _location_code: String = ""
    var _country_code: String = ""
    if _is_guard and _battle_result_enum == BattleConstants.BATTLE_RESULT_ENUM.DEFEAT:
        _location_code = json.get("garrison_location_code", "")
        _country_code = json.get("belong_country", "")
    
    # MOD: 守军被击败 → 攻占村庄
    var _defender_location: String = ""
    if _is_defender and _battle_result_enum == BattleConstants.BATTLE_RESULT_ENUM.DEFEAT:
        _defender_location = json.get("garrison_location_code", "")
        # 在super清除战斗数据之前保存战斗ID和队伍类型，供判断击败方使用
        _mod_defender_battle_id = json.get("current_battle_id", "")
        _mod_defender_battle_team_type = json.get("battle_team_type_enum", "")
        _mod_defender_was_defeated = true
    
    super.handle_battle_end(_battle_result_enum, _ally_relation_gain_after_battle_factor)
    
    if _is_guard and _location_code != "":
        # 检查除自己外是否还有其他驻卫者存活（self可能已被delete移除，也可能还在）
        # 排除已进入DELETE状态的节点（同时被击败的guard状态已是DELETE但还没真正queue_free）
        var _other_alive: int = 0
        for _node in WSData.team_node_info.values():
            if not is_instance_valid(_node) or _node == self:
                continue
            if _node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.DELETE:
                continue
            if _node.json.get("leader_uid", "") == "village_guard"\
            and _node.json.get("garrison_location_code", "") == _location_code:
                _other_alive += 1
        if _other_alive == 0:
            DialogueCustomUtils.check_and_spawn_defender_for_village(_location_code, _country_code, get_uid())
    
    # MOD: 守军被击败后攻占村庄 — 谁击败守军村庄属于谁
    if _is_defender and _defender_location != "":
        DialogueCustomUtils.capture_village(
            _defender_location, _mod_defender_battle_id, _mod_defender_battle_team_type
        )
        _mod_defender_battle_id = ""
        _mod_defender_battle_team_type = ""


# MOD: 重写 delete() — 备份路径
# 父类 delete() 流程: WSData.delete_team_data() → _custom_handle_delete() → queue_free()
func delete(_need_plus_power_value: = true):
    var _is_guard: bool = json.get("leader_uid", "") == "village_guard"
    var _is_defender: bool = json.get("leader_uid", "") == "village_defender"
    var _location_code: String = ""
    var _country_code: String = ""
    var _defender_location: String = ""
    if _is_guard:
        _location_code = json.get("garrison_location_code", "")
        _country_code = json.get("belong_country", "")
    if _is_defender:
        _defender_location = json.get("garrison_location_code", "")
    
    super.delete(_need_plus_power_value)
    
    if _is_guard and _location_code != "":
        DialogueCustomUtils.check_and_spawn_defender_for_village(_location_code, _country_code)
    
    # MOD: 守军被击败后攻占村庄（备份路径）— 谁击败守军村庄属于谁
    # 仅在战败时触发，避免互灭（双方同归于尽）时错误占领
    if _is_defender and _defender_location != "" and _mod_defender_was_defeated:
        DialogueCustomUtils.capture_village(
            _defender_location, _mod_defender_battle_id, _mod_defender_battle_team_type
        )
        _mod_defender_battle_id = ""
        _mod_defender_battle_team_type = ""
        _mod_defender_was_defeated = false


func _custom_handle_delete() -> void :
    # MOD: 村庄驻卫者/守军队伍被消灭后直接移除
    # 技术必要性：驻军和守军都没有hero_json，handle_lord_defeated会崩溃
    if json.get("leader_uid", "") == "village_guard"\
    or json.get("leader_uid", "") == "village_defender":
        return
    # 正在坠机的修改 - 强寇Boss不属于lord_data，走npc_team死亡处理
    var _npc_code: String = json.get("npc_team_code", "")
    if NpcTeamConfig.VILLAIN_BOSS_CONFIG.has(_npc_code):
        GlobalNpcTeamData.npc_team_die(_npc_code)
        return
    
    WSData.handle_lord_defeated(get_leader_uid(), self.global_position)


func _custom_timer_timeout() -> void :

    _handle_npc_recover_injured(timer_node.wait_time / 4.0)


func _get_lord_patrol_strategy() -> MWTeamConstants.LORD_PATROL_STRATEGY_ENUM:

    match _get_warlike_level():
        HeroConstants.WARLIKE_LEVEL_ENUM.AVOIDANT:
            return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.HOMELAND

        HeroConstants.WARLIKE_LEVEL_ENUM.CAUTIOUS:
            if CommonUtils.prob_true(0.5):
                return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_OWN
            if CommonUtils.prob_true(1.0):
                return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.HOMELAND

        HeroConstants.WARLIKE_LEVEL_ENUM.BALANCED:
            if CommonUtils.prob_true(0.5):
                return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_ENEMY
            if CommonUtils.prob_true(1.0):
                return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_OWN

        HeroConstants.WARLIKE_LEVEL_ENUM.AGGRESSIVE:
            if CommonUtils.prob_true(0.3):
                return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_OWN
            if CommonUtils.prob_true(1.0):
                return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_ENEMY

        HeroConstants.WARLIKE_LEVEL_ENUM.AGGRESSIVE:
            return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_ENEMY

    return MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.HOMELAND


func _generate_patrol_origin_position(_lord_patrol_strategy_enum: MWTeamConstants.LORD_PATROL_STRATEGY_ENUM) -> Vector2:
    var _belong_country: String = str(json.get("belong_country", ""))
    var _country_data: Dictionary = GlobalCountryData.country_data.get(_belong_country, {})
    if _country_data.is_empty():
        return self.global_position
    var _patrol_location_code: String = ""

    while (StringUtils.is_empty(_patrol_location_code)):
        match _lord_patrol_strategy_enum:
            MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.HOMELAND:
                if ArrayUtils.is_not_empty(_country_data.city_castle_code_list):
                    _patrol_location_code = _country_data.city_castle_code_list.pick_random()

                break

            MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_OWN:
                if ArrayUtils.is_not_empty(_country_data.frontline_own_city_castle_code_list):
                    _patrol_location_code = _country_data.frontline_own_city_castle_code_list.pick_random()
                else:
                    _lord_patrol_strategy_enum = MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.HOMELAND

            MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_ENEMY:
                if ArrayUtils.is_not_empty(_country_data.frontline_enemy_city_castle_code_list):
                    _patrol_location_code = _country_data.frontline_enemy_city_castle_code_list.pick_random()
                else:
                    _lord_patrol_strategy_enum = MWTeamConstants.LORD_PATROL_STRATEGY_ENUM.FRONTLINE_OWN

    if StringUtils.is_not_empty(_patrol_location_code):
        return GlobalLocationData.get_location_point(_patrol_location_code)

    return Vector2.ZERO

func _custom_handle_team_info_color() -> void :
    # MOD: 黑月教廷(征伐骑士)使用阵营颜色而非国家颜色
    if get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BLACK_MOON_PAPACY:
        var _config: Dictionary = MWTeamConstants.TEAM_SMALL_TYPE_CONFIG.get(get_team_small_type(), {})
        if _config.has("info_color"):
            _update_info_color(_config.info_color)
            return
    _country_color_mark()


func _dialogue_gd_path() -> String:
    # MOD: 村庄驻卫者/守军没有hero_json
    # 技术必要性：get_json_by_hero_uid会崩溃
    if _is_village_garrison():
        return ""
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(get_leader_uid())
    return DialogueUtils.get_lord_generic_dialogue_gd_path(_hero_json)

func _get_nop_max() -> int:
    # MOD: 村庄驻卫者固定80人
    if json.get("leader_uid", "") == "village_guard":
        return 80
    # MOD: 村庄守军固定300人
    if json.get("leader_uid", "") == "village_defender":
        return 300
    # 正在坠机的修改 - 支持固定兵力上限
    var _lord_config: Dictionary = LordConfig.LORD_CONFIG.get(json.get("leader_uid", ""), {})
    if _lord_config.has("fixed_max_troop"):
        return _lord_config.fixed_max_troop
    return SoldierUtils.get_nop_by_army_size_level(get_leader_json().army_size_level) * 2
