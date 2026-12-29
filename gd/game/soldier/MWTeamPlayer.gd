# 正在坠机的修改



class_name MWTeamPlayer extends MWTeam



@onready var rain_light_2d_node = $RainLight2D
@onready var draw_circle_node: DrawCircle = $DrawCircle
@onready var draw_circle_battle_join_node: DrawCircle = $DrawCircleBattleJoin


var investigation_area_length: = 0

# MOD(第十一轮性能): 建队时算好的"是否真正的玩家队伍"，供 _custom_init 复用
var _is_real_player_team: bool = false

var investigation_area_length_mult: = 1.0
var light_pic_size: = 512.0

var battle_join_circle_radius: float = 0

var current_battle_join_circle_radius_mult: = 1.0

signal in_location_sign()
signal enter_location_sign(_location_code: String)
signal exit_location_begin_sign(_location_code: String)
signal exit_location_end_sign(_location_code: String)
signal path_points_update_sign(_points: PackedVector2Array)

func open_weather_light2d() -> void :
    rain_light_2d_node.show()

func close_weather_light2d() -> void :
    rain_light_2d_node.hide()

func get_draw_circle_radius() -> float:
    return check_area_collision_shape_2d_node.shape.radius + 20


func handle_and_get_battle_join_check_circle_radius() -> float:
    if current_battle_join_circle_radius_mult != _get_day_night_terrain_rel_speed_mult():
        current_battle_join_circle_radius_mult = _get_day_night_terrain_rel_speed_mult()
        var _tween = get_tree().create_tween()
        _tween.tween_property(
            self, "battle_join_circle_radius", 
            TeamConfig.JOIN_PLAYER_BATTLE_RADIUS * current_battle_join_circle_radius_mult, 0.5
        )

    return battle_join_circle_radius

func custom_on_check_area_body_entered(_body: MWTeam):
    if not GlobalNode.get_is_in_battle() and _body != self:


        _body._show_or_hide_body(true)

func custom_on_check_area_body_exited(_body: MWTeam):
    # MOD: 只有真正的玩家队伍才隐藏其他队伍，mod英雄不干涉
    if is_player and not get_leader_uid().begins_with("mod_") and not GlobalNode.get_is_in_battle() and _body != self:
        _body._show_or_hide_body(false)

# MOD: 覆盖碰撞处理 - mod英雄队伍不触发任何碰撞逻辑（免疫攻击）
func maybe_handle_mw_team_node_collision() -> void :
    if get_leader_uid().begins_with("mod_"):
        return
    super.maybe_handle_mw_team_node_collision()


func handle_mw_team_node_collision(_meet_mw_team_node: MWTeam) -> void :
    # MOD: mod英雄自身不处理碰撞
    if get_leader_uid().begins_with("mod_"):
        return
    # MOD: 如果对方是mod英雄且正在跟随中，不触发对话，防止连续弹窗
    if _meet_mw_team_node.get_leader_uid().begins_with("mod_"):
        var _hero_json = SoldierUtils.get_json_by_hero_uid(_meet_mw_team_node.get_leader_uid())
        if _hero_json.get("current_dialogue_flag", "") == "FOLLOWING":
            return
    # MOD: 禁止玩家攻击同阵营的驻军/守军
    if _meet_mw_team_node._is_village_garrison():
        var _player_country: String = SoldierUtils.get_player_belong_country()
        if _player_country != WSCountryData.COUNTRY_NAME_ENUM.NONE \
        and _player_country == _meet_mw_team_node.get_belong_country():
            return
    # MOD: 村庄驻卫队/守军战斗 - 标记坐标调试
    if _meet_mw_team_node._is_village_garrison():
        GlobalNode._mod_village_guard_battle = true
        if _meet_mw_team_node.json.get("leader_uid", "") == "village_defender":
            GlobalNode._mod_village_defender_battle = true
        # 不设false：碰撞的可能是village_guard，但同一战斗中可能同时存在village_defender
        # 最终判定由BattleScene.init中的检测逻辑遍历所有队伍完成
    else:
        # 检查对方是否正在与驻卫者/守军战斗（领主支援后玩家加入时，玩家可能直接碰领主/敌人）
        # 若不是村庄战斗，清除标志，防止普通战斗误触发障碍物
        if not _check_and_set_village_guard_battle_flag(_meet_mw_team_node):
            GlobalNode._mod_village_guard_battle = false
            GlobalNode._mod_village_defender_battle = false
    # 分团系统：如果对方是已任命的分队且正在跟随，只有玩家主动点击时才触发对话
    var _meet_behavior: Dictionary = _meet_mw_team_node.json.get("behavior_data", {})
    if _meet_behavior.get("appointed_state", "") == "FOLLOWING":
        # 玩家主动移动到此队伍时才触发对话，被跟随碰撞时不触发
        if move_target_node != _meet_mw_team_node:
            return
    player_meet_sign.emit(_meet_mw_team_node)


# 检查对方是否正在与驻卫者战斗，若是则设置障碍物标志。返回true表示是村庄战斗
func _check_and_set_village_guard_battle_flag(_meet_node: MWTeam) -> bool :
    if _meet_node.get_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return false
    var _battle_id: String = _meet_node.get_current_battle_id()
    if _battle_id.is_empty():
        return false
    var _team1 = WSData.get_team_node_by_battle_id(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1)
    var _team2 = WSData.get_team_node_by_battle_id(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2)
    for _node in _team1 + _team2:
        if is_instance_valid(_node) and _node._is_village_garrison():
            GlobalNode._mod_village_guard_battle = true
            if _node.json.get("leader_uid", "") == "village_defender":
                GlobalNode._mod_village_defender_battle = true
            # 不return：继续检查所有队伍，确保同时存在guard和defender时能正确识别defender
    if GlobalNode._mod_village_guard_battle:
        return true
    return false


# MOD: 覆盖join_battle - mod英雄队伍不被任何队伍拉入战斗
func join_battle(_battle_id: String, _battle_team_type_enum: String = ""):
    if get_leader_uid().begins_with("mod_"):
        return
    super.join_battle(_battle_id, _battle_team_type_enum)


# MOD: mod英雄用team_role=99实现中立，但图标强制显示为VILLAGER
func _update_team_name(_name):
    if get_leader_uid().begins_with("mod_"):
        CommonUtils.update_texture3(
            role_type_icon_node, 
            TeamUtils.get_team_role_type_icon(MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER)
        )
        CommonUtils.set_text(name_node, _name)
    else:
        super._update_team_name(_name)

func status_thinking_action() -> void :
    change_status_to_idle()
    GlobalNode.mworld_scene.tip_cshow_camping()


func reach_point() -> void :
    reach_point_sign.emit()


func in_location() -> void :
    var _enter_node = GlobalLocationData.get_location_node(in_location_code)
    if _enter_node:
        # MOD: 区域检查 — 防止跨区域传送(主大陆y<4000, 岛屿y>4000)
        var _target_on_island = _enter_node.global_position.y > 4000.0
        var _player_on_island = self.global_position.y > 4000.0
        if _target_on_island == _player_on_island:
            self.global_position = _enter_node.global_position
    in_location_sign.emit()

func enter_location() -> void :
    GlobalLocationData.handle_hero_team_enter_location(in_location_code, get_uid())
    enter_location_sign.emit(in_location_code)

func exit_location_begin() -> void :
    exit_location_begin_sign.emit(in_location_code)

func exit_location_end() -> void :
    GlobalLocationData.handle_hero_team_exit_location(in_location_code, get_uid())
    exit_location_end_sign.emit(in_location_code)

func get_enter_exit_location_wait_frame_count() -> int:
    var _location_type: String = WSLocationData.get_location_type(in_location_code)
    match _location_type:
        LocationConstants.LOCATION_TYPE_ENUM.CITY:
            return 90
        LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            return 60
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:

            return 0
        LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION:

            return 0

    return 0

func show_animation() -> void :
    animation_player_node.play("appear_for_player")

func disappear_animation() -> void :
    animation_player_node.play("diappear_for_player")







































func get_join_battle_team_info(_meet_team_node: MWTeam) -> Dictionary:
    var _result: = {
        "left_team_node_list": [], 
        "right_team_node_list": []
    }

    if _meet_team_node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:

        var _battle_id: String = _meet_team_node.get_current_battle_id()
        _result.left_team_node_list.append_array(
            WSData.get_team_node_by_battle_id(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1)
        )
        _result.right_team_node_list.append_array(
            WSData.get_team_node_by_battle_id(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2)
        )
        if not TeamUtils.appointed_battle_side(_battle_id).is_empty():
            return _result
    else:




        _result.left_team_node_list.append(self)
        _result.right_team_node_list.append(_meet_team_node)

    var _left_origin_node: MWTeam = _result.left_team_node_list[0]
    var _right_origin_node: MWTeam = _result.right_team_node_list[0]

    var check_distance_square = battle_join_circle_radius * battle_join_circle_radius

    for _mw_team_node: MWTeam in warning_team_list:
        # 分队统一走下面的 80 像素支援判定，不走普通友军的参战半径。
        if CommonUtils.is_null(_mw_team_node) or _mw_team_node.is_appointed_squad():
            continue
        if CommonUtils.get_distance_square(self, _mw_team_node) > check_distance_square:
            continue

        if _meet_team_node == _mw_team_node:
            continue


        if _mw_team_node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
            continue

        # MOD: 村庄驻卫队/守军战斗时只允许任命分队和驻卫/守军加入，禁止其他所有非玩家队伍
        if _meet_team_node._is_village_garrison():
            if not _mw_team_node._is_village_garrison() and _mw_team_node.json.get("appointed_leader_uid", "") == "":
                continue

        var _rel_left_enum: = TeamUtils.get_team_rel_type_enum(_left_origin_node, _mw_team_node)
        var _rel_right_enum: = TeamUtils.get_team_rel_type_enum(_right_origin_node, _mw_team_node)
        match _rel_left_enum:
            MWTeamConstants.TEAM_REL_TYPE_ENUM.ALLIED:
                if _rel_right_enum == MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE:
                    _result.left_team_node_list.append(_mw_team_node)
            MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE:
                if _rel_right_enum == MWTeamConstants.TEAM_REL_TYPE_ENUM.ALLIED:
                    _result.right_team_node_list.append(_mw_team_node)

    # 领主支援系统：检查正在支援玩家的领主是否在70像素格内
    # 若在范围内，领主的军队加入玩家一同战斗
    # MOD: 村庄驻卫队/守军战斗时禁止领主加入
    if not _meet_team_node._is_village_garrison():
        _add_supporting_lords_to_battle(_result, _meet_team_node)

    # 分队系统：检查玩家的任命英雄分队是否在80像素格内，自动加入战斗
    _add_nearby_appointed_teams_to_battle(_result, _meet_team_node)

    return _result


# 将正在支援玩家且距离在88像素内的领主加入战斗
func _add_supporting_lords_to_battle(_result: Dictionary, _meet_team_node: MWTeam) -> void :
    var _support_join_distance_sq: float = 88.0 * 88.0
    
    var _all_team_nodes: Array = GlobalLocationData.nearby_teams(global_position, _support_join_distance_sq)
    for _node in _all_team_nodes:
        if _node == self:
            continue
        if _node == _meet_team_node:
            continue
        
        # 只检查领主队伍
        if not _node is MWTeamLord:
            continue
        
        var _lord_node: MWTeamLord = _node as MWTeamLord
        if not _lord_node.is_supporting_player():
            continue
        
        # 检查是否已经在结果列表中
        if _result.left_team_node_list.has(_node) or _result.right_team_node_list.has(_node):
            continue
        
        # 检查是否已经在战斗状态
        if _node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
            continue
        
        # 检查距离是否在70像素格内
        var _dist_sq: float = CommonUtils.get_distance_square(self, _node)
        if _dist_sq <= _support_join_distance_sq:
            # 支援领主加入玩家一方
            _result.left_team_node_list.append(_node)


# 分队系统：检查玩家的任命英雄分队是否在80像素格内，自动加入玩家战斗
func _add_nearby_appointed_teams_to_battle(_result: Dictionary, _meet_team_node: MWTeam) -> void :
    var _appointed_join_distance_sq := SQUAD_SCAN_DISTANCE_SQ
    
    var _all_team_nodes: Array = GlobalLocationData.nearby_teams(global_position, _appointed_join_distance_sq)
    for _node in _all_team_nodes:
        if _node == self:
            continue
        if _node == _meet_team_node:
            continue
        
        # 只检查任命英雄分队
        if CommonUtils.is_null(_node) or not _node.is_appointed_squad():
            continue
        
        # 检查是否已经在结果列表中
        if _result.left_team_node_list.has(_node) or _result.right_team_node_list.has(_node):
            continue
        
        if not _node.available_for_squad_battle() or _node.json.get("field_order", {}).get("action") == "escort":
            continue

        # 检查距离是否在80像素格内
        var _dist_sq: float = CommonUtils.get_distance_square(self, _node)
        if _dist_sq <= _appointed_join_distance_sq:
            # 任命分队加入玩家一方
            _result.left_team_node_list.append(_node)


func camping() -> void :
    change_status_to_idle()


func train() -> void :
    status_machine_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.TRAIN)


func custom_train_start() -> void :
    json.is_training = true
    json.train_start_time_counter = WSData.get_system_counter()


func custom_train_end() -> void :
    json.is_training = false


    var _train_duration_counter: float = WSData.get_system_counter() - json.train_start_time_counter

    if _train_duration_counter < 0.1:
        return

    var _exp: = SkillUtils.get_exp_by_skill_train(team_info.skill_train, team_info.total)
    _exp = int(_exp * SkillConfig.CUSTOM_TRAIN_EXP_RATIO * _train_duration_counter / 1.0)
    # MOD(第十六轮修复): 英雄升级只改 hp_max、不改当前 hp。不标脏的话 6 秒定时器
    # 会因为「hp_percent 还是 100 + 士气/人数没变」直接早退，医疗段永远早退 → 队伍不回血。
    # 只在真的有人升级时标脏，不能每 tick 无条件标（大队伍训练期会每 tick 全量重算）。
    if TeamUtils.team_add_exp(WSData.get_player_team_simple_json_list(), _exp, false):
        mark_team_info_dirty()
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ACQUIRE_EXP_EXTRA_TRAIN, [_exp])
    GlobalNode.refresh_upgrade_soldier_icon()

func _custom_init_status() -> void :
    if not json.has("status_machine_data"):
        load_init_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE)
        return

    if [

        MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY, 
        MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.TRAIN
    ].has(json.status_machine_data.status):

        load_init_status(json.status_machine_data.status)
    else:

        load_init_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE)

func _custom_physics_process(delta):
    if CommonUtils.counter_is_true(counter, 10):
        _update_surrounding_team_info()

    # MOD: 墨言跟随到驻兵点检测
    _check_garrison_arrival()

    # MOD: 村庄驻卫者系统 - 每300帧(约5秒)检查一次
    if CommonUtils.counter_is_true(counter, 300):
        DialogueCustomUtils.check_and_spawn_village_garrison_teams()

# MOD(第十一轮性能): 在 MWTeam.init 的全量刷新之前确定玩家身份。
# 原先 _custom_init 里才设 is_player=true 并再全量刷新一次，同一帧同一支队伍要算两遍；
# 提前到刷新之前后只算一遍，算出的 team_info 与原先第二次刷新完全一致。
func _custom_prepare_team_info() -> void :
    var _player_node = WSData.get_player_team_node()
    _is_real_player_team = (_player_node == null or self == _player_node)

    if _is_real_player_team:
        view_level = 3
        is_player = true


func _custom_init():
    # MOD: 判断是否为真正的玩家队伍（已在 _custom_prepare_team_info 里算好）
    var _is_real_player: bool = _is_real_player_team

    if _is_real_player:
        self.forbid_choose()
        var _investigation_area_length = SkillUtils.get_investigation_area_length(team_info.skill_investigation)
        investigation_area_length = _investigation_area_length
        check_area_collision_shape_2d_node.shape.radius = _investigation_area_length
        current_battle_join_circle_radius_mult = _get_day_night_terrain_rel_speed_mult()
        battle_join_circle_radius = TeamConfig.JOIN_PLAYER_BATTLE_RADIUS * current_battle_join_circle_radius_mult
        var _light_size_mult = _get_light_size_mult()
        rain_light_2d_node.texture_scale = _light_size_mult

    _show_or_hide_body(true)

    if _is_real_player:
        update_belong_country(SoldierUtils.get_player_belong_country())

func _custom_to_day():
    var _investigation_area_length = SkillUtils.get_investigation_area_length(team_info.skill_investigation)
    investigation_area_length = _investigation_area_length
    _change_investigation_area_length_effect()

func _change_investigation_area_length_effect():
    var _tween = get_tree().create_tween()
    _tween.tween_property(
        check_area_collision_shape_2d_node.shape, "radius", 
        investigation_area_length * investigation_area_length_mult, 0.5
    )
    var _light_size_mult = _get_light_size_mult()
    _tween.tween_property(
        rain_light_2d_node, "texture_scale", 
        _light_size_mult, 0.5
    )

func _get_light_size_mult() -> float:
    return investigation_area_length * investigation_area_length_mult * 1.2 / light_pic_size

func _custom_move() -> void :

    var _points: PackedVector2Array = [self.global_position]

    _points.append_array(navigation_agent_node.get_current_navigation_path().slice(navigation_agent_node.get_current_navigation_path_index()))
    path_points_update_sign.emit(_points)

func _custom_to_night():
    var _investigation_area_length = int(SkillUtils.get_investigation_area_length(team_info.skill_investigation) * MWConfig.INVESTIGATION_NIGHT_RATIO)
    investigation_area_length = _investigation_area_length
    _change_investigation_area_length_effect()

func _update_surrounding_team_info():
    for _node in warning_team_list:
        var _level = SkillUtils.get_view_level(_node.global_position)
        _node.update_view_level_and_count_info(_level)


func _update_investigation_area_length_mult(_mult: float) -> void :
    investigation_area_length_mult = _mult
    _change_investigation_area_length_effect()

func _handle_terrain_type_change_custom(_terrain_type: int) -> void :
    GlobalNode.mworld_scene.update_terrain_type_info(_terrain_type)


    if _terrain_type == MWorldConstants.TERRAIN_TYPE_ENUM.DESERT\
or WSData.get_player_pre_terrain_type() == MWorldConstants.TERRAIN_TYPE_ENUM.DESERT:
        GlobalNode.mworld_scene.change_weather(WSData.get_player_weather())

func _show_or_hide_body(
    _is_show: bool, is_force: = false, 
    _player_animation: = true
) -> void :
    if is_show == _is_show and not is_force:
        return

    is_show = _is_show

    if _is_show:


        show_animation()
    else:



        disappear_animation()

func _open_or_close_detect(_is_open_detect: bool, is_force: = false) -> void :
    if is_open_detact == _is_open_detect and not is_force:
        return

    is_open_detact = _is_open_detect

    if _is_open_detect:
        self.get_node("CollisionShape2D").disabled = false
    else:
        self.get_node("CollisionShape2D").disabled = true

func _custom_handle_team_info_color() -> void :
    _player_color_mark()

func _custom_timer_timeout() -> void :
    var _medical_weight: = int(timer_node.wait_time)

    # MOD(第十一轮性能): 医疗段满血会直接早退、士气段也可能不改任何值。
    # 这两段都没改动时，全量重算的结果必然与现有 team_info 相同，直接跳过。
    var _hp_percent_before: int = team_info.hp_percent
    var _morale_before: float = json.morale
    var _nop_before: int = json.team.size()

    _handle_medical_and_operation(_medical_weight)
    _handle_morale_recover(timer_node.wait_time)

    if _hp_percent_before >= 100\
and json.morale == _morale_before\
and json.team.size() == _nop_before\
and not team_info_dirty:
        return

    self.refresh_team_info(false)

func _on_check_area_area_entered(area: Area2D) -> void :
    var _location_node: MWLocationBase = area.owner

    _location_node.refresh_nop_info()

func _on_check_area_area_exited(area: Area2D) -> void :
    var _location_node: MWLocationBase = area.owner
    _location_node.disable_player_detection()


# MOD: mod英雄的对话 - 跟随中不触发，冷却1.5秒防止连续碰撞反复弹窗
func get_dialogue_template(
    _a_team_dialogue_info: Dictionary, 
    _b_team_dialogue_info: Dictionary
) -> Dictionary:
    var _leader_uid: String = get_leader_uid()
    if _leader_uid.begins_with("mod_"):
        # 跟随中不触发对话
        var _hero_json = SoldierUtils.get_json_by_hero_uid(_leader_uid)
        if _hero_json.get("current_dialogue_flag", "") == "FOLLOWING":
            return {}
        var _behavior_data: Dictionary = json.get("behavior_data", {})
        if _behavior_data.get("following_to_garrison", false):
            return {}
        # 冷却1.5秒，防止连续碰撞反复弹窗
        var _now: int = WSData.get_system_counter()
        var _last_dialogue: int = json.get("_last_dialogue_counter", 0)
        if _now - _last_dialogue < 2:
            return {}
        json["_last_dialogue_counter"] = _now
        var _dialogue_node: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(_leader_uid)
        _dialogue_node.set_a_team_dialogue_info(_a_team_dialogue_info)
        _dialogue_node.set_b_team_dialogue_info(_b_team_dialogue_info)
        return _dialogue_node.get_current_dialogue_template()
    return {}


# MOD: 覆盖get_team_role - mod英雄对外表现为中立(99)，避免被任何队伍主动攻击
func get_team_role() -> int:
    if get_leader_uid().begins_with("mod_"):
        return 99
    return super.get_team_role()


# MOD: 检查墨言是否到达驻兵点
func _check_garrison_arrival() -> void :
    if is_player:
        return

    var _behavior_data: Dictionary = json.get("behavior_data", {})
    if not _behavior_data.get("following_to_garrison", false):
        return

    var _garrison_code: String = _behavior_data.get("garrison_location", "")
    if _garrison_code == "":
        return

    var _garrison_pos: Vector2 = GlobalLocationData.get_location_point(_garrison_code)
    var _dist: float = global_position.distance_to(_garrison_pos)

    # 墨言自身距离驻兵点 <= 29 像素，或玩家已到达驻兵点附近
    var _player_node = WSData.get_player_team_node()
    var _player_near: bool = false
    if _player_node != null:
        _player_near = _player_node.global_position.distance_to(_garrison_pos) <= 29

    if _dist <= 29 or _player_near:
        # 到达驻兵点，停止跟随
        reset_move_target_node()
        change_status_to_idle()
        json["behavior_data"] = {}
        DialogueUtils.change_current_dialogue_flag("mod_hero_0002", "ARRIVED")
