class_name MWTeamVillager extends MWTeamTrade

# MOD: 补兵系统字段
# mod_replenish_target: 当前补兵目标地点code，空表示未在补兵
# mod_replenish_last_time: 上次补充一个士兵的system_counter天数
# mod_replenish_state: "none"=未补兵, "moving"=前往中, "replenishing"=补兵中
# mod_replenish_cooldown: {location_code: 补完时的天数} 每个村庄30天冷却
var mod_replenish_target: String = ""
var mod_replenish_last_time: float = 0.0
var mod_replenish_state: String = "none"
var mod_replenish_cooldown: Dictionary = {}
# MOD: 战斗结束后标记暂停补兵，需要玩家重新下达指令才恢复
var mod_replenish_paused: bool = false

# 补兵配置
# 补兵间隔（天）：1天=30真实秒，2秒=2/30天，3.8秒=3.8/30天
const MOD_REPLENISH_CAPTURED_INTERVAL: float = 2.0 / 30.0
const MOD_REPLENISH_GRANTED_INTERVAL: float = 3.8 / 30.0
# 一个村庄30天内只能补一次
const MOD_REPLENISH_COOLDOWN_DAYS: float = 30.0


# MOD: 读档后恢复补兵冷却记录，防止通过读档绕过村庄30天冷却
func _custom_init():
    super._custom_init()
    var _saved_cooldown = json.get("mod_replenish_cooldown", {})
    if _saved_cooldown is Dictionary:
        mod_replenish_cooldown = _saved_cooldown


func _custom_physics_process(delta):
    # MOD: 墨言跟随到驻兵点检测
    _check_garrison_arrival()
    # MOD: 补兵巡逻模式下，兵力低于最大15%时优先补兵，不扫描敌人
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    if _behavior_data.get("patrol_mode", "") == "replenish":
        var _max_nop: int = _mod_get_team_max_nop()
        var _cur_nop: int = team_info.count
        if _max_nop > 0 and float(_cur_nop) < float(_max_nop) * 0.15:
            # 兵力低于15%，优先补兵，跳过敌人扫描
            pass
        else:
            # 兵力充足，攻击优先于补兵
            _combat_follow_scan_enemies()
            _replenish_patrol_scan_enemies()
    else:
        _combat_follow_scan_enemies()
    # MOD: 补兵系统——补兵中时按间隔逐个补充
    _mod_handle_replenish()


# 分团系统：任命队伍的行为逻辑
func status_thinking_action() -> void :
    if is_appointed_squad() and EconomySelfCaravanUtils.is_leading_live(json.appointed_leader_uid):
        change_status_to_idle()
        return
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    # BUGFIX-分队卡死: 补搬 v60x 的 FOLLOWING 分支——重制版只搬了 start_follow 里「清 patrol_radius」
    # 前一半, 没搬这个分支: 清成0后巡逻分支判假→落到 super(MWTeamTrade)→TRADE 任务无 match 分支→
    # 每帧空转, 分队永久发呆(不跟随/不巡逻/不攻击)。
    # 经营支柱 第一阶段 1C：英雄分队缺粮且失联时执行真实地图动作（返主队或原地待命），绝不隔空扣主队背包
    if json.has("appointed_leader_uid") and json.appointed_leader_uid != "" and bool(json.get("p1c_real_supply", false)) and EconomyMarketBgUtils.has_active_state():
        if float(json.get("food_stock_value", 0.0)) <= 1.0:
            var _ooc_prev: Dictionary = EconomyMarketPilot1BUtils.preview_hero_squad_out_of_contact(
                WSData.economy_data[EconomyMarketBgConstants.DATA_KEY], str(json.get("uid", "")), current_target_location_code
            )
            var _ooc_act: String = str(_ooc_prev.get("action", ""))
            if _ooc_act == "hold_for_orders":
                change_status_to_idle()
                return
            elif _ooc_act == "can_buy_local_food" and GlobalLocationData.get_location_node(current_target_location_code) != null:
                move_to_location(current_target_location_code, true, false)
                return
            elif _ooc_act in ["return_to_player", "wait_or_return_no_budget_or_food", "can_buy_local_food"]:
                var _pn = WSData.get_player_team_node()
                if _pn != null and is_instance_valid(_pn):
                    not_attack_player()
                    move_to_team(_pn)
                    return
                change_status_to_idle()
                return
    if _behavior_data.get("appointed_state", "") == "FOLLOWING":
        var _player_node = WSData.get_player_team_node()
        if _player_node != null:
            will_attack_player = false
            will_attack_player_counter = -1
            move_to_team(_player_node)
        return
    # 跟随作战模式：战斗结束后继续跟随玩家
    if _behavior_data.get("appointed_state", "") == "COMBAT_FOLLOW":
        var _player_node = WSData.get_player_team_node()
        if _player_node != null:
            will_attack_player = false
            will_attack_player_counter = -1
            move_to_team(_player_node)
        return
    # MOD: 补兵巡逻模式——兵力不满时前往最近玩家领地把兵补满
    if _behavior_data.get("patrol_mode", "") == "replenish":
        # MOD: 兵力低于最大15%时优先补兵——即使打完仗也自动重新补兵
        var _max_nop: int = _mod_get_team_max_nop()
        var _is_critical_low: bool = _max_nop > 0 and float(team_info.count) < float(_max_nop) * 0.15
        # 兵力危急时清除暂停标记，强制补兵
        if _is_critical_low:
            mod_replenish_paused = false
        if _is_critical_low and mod_replenish_state == "none" and not mod_replenish_paused:
            # 兵力危急，自动启动补兵
            if _mod_try_start_replenish():
                return
        if mod_replenish_state == "replenishing" and mod_replenish_target != "":
            # 还在补兵流程中（没打过仗），继续补兵
            mod_replenish_state = "moving"
            move_to_location(mod_replenish_target, true, false)
            return
        # 非危急状态：如果被暂停（刚打完仗），不自动启动补兵，原地巡逻
        if not mod_replenish_paused:
            if _mod_try_start_replenish():
                return
    if _behavior_data.get("patrol_radius", 0) > 0:
        var _patrol_target_position: Vector2 = get_next_patrol_position()
        move_to_target(_patrol_target_position, true, true)
    elif get_leader_uid() == "minor_hero_0012":
        # 正在坠机的修改 - 修女像商队一样在罗奥和塞娜之间往返行走(不进城不交易)
        _nun_thinking_action()
    elif get_leader_uid().begins_with("mod_"):
        # mod英雄初始无任务时原地待命，不交给贸易AI处理（避免被删除）
        pass
    else:
        super.status_thinking_action()


# MOD: 重写 reach_location——任命分队到达地点后不进 LOCATION_STAY（避免被删除）
# 补兵目标到达后切到 IDLE 停下来，由 _mod_handle_replenish 逐个补兵
func reach_location() -> void :
    # 正在坠机的修改 - 修女到达城市后不进城，直接掉头去另一个城市
    if get_leader_uid() == "minor_hero_0012":
        _nun_switch_target()
        change_status_to_thinking()
        return
    if json.has("appointed_leader_uid") and json.appointed_leader_uid != "":
        # 经营支柱 第一阶段 1C：真实抵达有面包库存的城市/村庄且缺粮时，正式就地扣预算采购（幂等）
        if bool(json.get("p1c_real_supply", false)) and EconomyMarketBgUtils.has_active_state() and float(json.get("food_stock_value", 0.0)) < 15.0:
            var _pkey: String = "%s@%d" % [current_target_location_code, int(WSData.get_system_counter())]
            EconomyMarketPilot1BUtils.settle_hero_squad_local_food_purchase(
                WSData.economy_data[EconomyMarketBgConstants.DATA_KEY],
                str(json.get("uid", "")), current_target_location_code, json, _pkey
            )
        if mod_replenish_state == "moving" and current_target_location_code == mod_replenish_target:
            # 到达补兵目标，切到 IDLE 停下，进入补兵状态
            mod_replenish_state = "replenishing"
            mod_replenish_last_time = WSData.get_system_counter()
            change_status_to_idle()
            update_status_icon(MWTeamConstants.STATUS_ICON_TYPE_ENUM.REST)
            return
        change_status_to_thinking()
        return
    super.reach_location()


# MOD: 补兵执行——补兵状态下且停在IDLE时按间隔逐个补充，直到队伍满员
func _mod_handle_replenish() -> void:
    if mod_replenish_state != "replenishing":
        return
    # 只在IDLE状态补兵，移动中不补
    if get_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE:
        return
    # 队伍已满，结束补兵
    var _max_nop: int = _mod_get_team_max_nop()
    if team_info.count >= _max_nop:
        _mod_finish_replenish()
        return
    # 判断村庄类型：攻占的（owner_uid==玩家）还是分封的（属于玩家阵营但owner_uid!=玩家）
    var _is_captured: bool = _mod_is_captured_village(mod_replenish_target)
    var _interval: float = MOD_REPLENISH_CAPTURED_INTERVAL if _is_captured else MOD_REPLENISH_GRANTED_INTERVAL
    var _cur_time: float = WSData.get_system_counter()
    if _cur_time - mod_replenish_last_time < _interval:
        return
    mod_replenish_last_time = _cur_time
    # 生成一个士兵并加入队伍
    var _soldier_uid: String = _mod_generate_local_soldier(mod_replenish_target, _is_captured)
    if _soldier_uid != "":
        var market := EconomyMarketBgUtils.get_state()
        if market.get("enabled", false):
            var wallet := {"cash": WSData.get_player_money()}
            var allocation := EconomySquadSupplyUtils.consume_village_recruit_quota(
                market, mod_replenish_target, "militia", 1, wallet, 25
            )
            if not allocation.ok:
                _mod_finish_replenish()
                return
            WSData.update_money(-int(allocation.spent))
        var _simple_json: Dictionary = SoldierUtils.generate_repair_simple_json(_soldier_uid)
        add_soldier([_simple_json])
        refresh_nop_info()


# MOD: 补兵系统——兵力不满时前往最近玩家领地补兵
func _mod_try_start_replenish() -> bool:
    if not json.has("appointed_leader_uid") or json.appointed_leader_uid == "":
        return false
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    if _behavior_data.get("appointed_state", "") == "COMBAT_FOLLOW":
        return false
    if mod_replenish_state != "none":
        return false
    # 兵力不满才补兵
    var _max_nop: int = _mod_get_team_max_nop()
    if team_info.count >= _max_nop:
        return false
    # 找最近的玩家领地
    var _target_code: String = _mod_find_nearest_replenish_location()
    if _target_code == "":
        return false
    mod_replenish_target = _target_code
    mod_replenish_state = "moving"
    move_to_location(_target_code, true, false)
    return true


# MOD: 结束补兵——记录村庄冷却时间，回到巡逻
func _mod_finish_replenish() -> void:
    if mod_replenish_target != "":
        mod_replenish_cooldown[mod_replenish_target] = WSData.get_system_counter()
        # MOD: 持久化冷却记录，防止读档绕过冷却
        json["mod_replenish_cooldown"] = mod_replenish_cooldown
        mod_replenish_target = ""
    mod_replenish_state = "none"
    update_status_icon(MWTeamConstants.STATUS_ICON_TYPE_ENUM.NONE)
    change_status_to_thinking()


# MOD: 获取任命分队最大人数 = 英雄管理技能×9 + 35
func _mod_get_team_max_nop() -> int:
    var _hero_uid: String = json.get("appointed_leader_uid", "")
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _skill_manage: int = CommonUtils.get_value(_hero_json, "skill_manage", 0)
    return _skill_manage * SkillConfig.HERO_MANAGE_SKILL_NOP_LIMIT_PER_LEVEL + SkillConfig.HERO_MANAGE_SKILL_NOP_LIMIT_BASE


# MOD: 找最近的村庄补兵（攻占的优先，分封的次之）
# 攻占的村庄：belong_country == PlayerFaction
# 分封的村庄：在玩家fief_info里但 belong_country != PlayerFaction（国王赐予的封地）
# 排除30天内已补过兵的村庄
func _mod_find_nearest_replenish_location() -> String:
    var _player_uid: String = SoldierUtils.get_player_hero_uid()
    var _player_fief_list: Array = SoldierUtils.get_player_fief_code_list()
    var _cur_time: float = WSData.get_system_counter()
    var _captured_candidates: Array = []
    var _granted_candidates: Array = []
    for _loc_code in _player_fief_list:
        # 只找村庄
        if WSLocationData.get_location_type(_loc_code) != LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            continue
        # 排除30天冷却中的村庄
        if mod_replenish_cooldown.has(_loc_code):
            if _cur_time - mod_replenish_cooldown[_loc_code] < MOD_REPLENISH_COOLDOWN_DAYS:
                continue
        var _belong_country: String = WSLocationData.get_belong_country(_loc_code)
        if _belong_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
            # 攻占的村庄
            _captured_candidates.append(_loc_code)
        else:
            # 国王赐予的封地（分封的）
            _granted_candidates.append(_loc_code)
    # 优先攻占的，其次分封的
    var _best: String = _mod_nearest_in_list(_captured_candidates)
    if _best != "":
        return _best
    return _mod_nearest_in_list(_granted_candidates)


# MOD: 判断村庄是否为玩家攻占的（belong_country == PlayerFaction）
func _mod_is_captured_village(_location_code: String) -> bool:
    return WSLocationData.get_belong_country(_location_code) == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION


# MOD: 从地点列表中找离分队最近的
func _mod_nearest_in_list(_loc_list: Array) -> String:
    return GlobalLocationData.get_nearest_location_code_by_location_code_list(global_position, _loc_list, 1e18)


# MOD: 根据地点生成当地士兵uid
# 攻占的村庄：随机2星或3星；分封的村庄：随机1星或2星
func _mod_generate_local_soldier(_location_code: String, _is_captured: bool) -> String:
    var _loc_data: Dictionary = WSLocationData.get_city_data(_location_code)
    var _recruit_config: Dictionary = LocationUtils._get_recruit_config(_loc_data)
    if _recruit_config.is_empty():
        return ""
    var _all_uids: Array = []
    if _recruit_config.has("common"):
        _all_uids.append_array(_recruit_config.common.keys())
    if _recruit_config.has("addition"):
        _all_uids.append_array(_recruit_config.addition.keys())
    if _all_uids.is_empty():
        return ""
    var _target_stars: Array = [2, 3] if _is_captured else [1, 2]
    var _filtered: Array = []
    for _uid in _all_uids:
        var _star: int = GlobalSoldierInfo.get_star(_uid)
        if _star in _target_stars:
            _filtered.append(_uid)
    if _filtered.is_empty():
        _filtered = _all_uids
    return _filtered[randi() % _filtered.size()]


func _custom_handle_team_info_color() -> void :
    # MOD: mod队伍使用玩家颜色，普通村民保持country颜色
    var _leader_uid: String = get_leader_uid()
    if _leader_uid.begins_with("mod_"):
        _player_color_mark()
    else:
        _country_color_mark()

func _custom_timer_timeout() -> void :
    _handle_npc_recover_injured(timer_node.wait_time / 4.0)


func _custom_get_dialogue_leader_name() -> String:
    return team_info.team_name


func get_after_battle_thank_dialogue_template(_relation_gain_after_battle_factor: float) -> Dictionary:
    var _dialogue_node: BaseDialogue = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path("VillagerDialogue")
    )
    return _dialogue_node.get_after_battle_thank_dialogue_template(_relation_gain_after_battle_factor)


func get_dialogue_template(
    _a_team_dialogue_info: Dictionary, 
    _b_team_dialogue_info: Dictionary
) -> Dictionary:
    # MOD: 支持mod英雄的对话系统
    var _leader_uid: String = get_leader_uid()
    if _leader_uid.begins_with("mod_"):
        var _dialogue_node: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(_leader_uid)
        _dialogue_node.set_a_team_dialogue_info(_a_team_dialogue_info)
        _dialogue_node.set_b_team_dialogue_info(_b_team_dialogue_info)
        return _dialogue_node.get_current_dialogue_template()

    # 正在坠机的修改 - 中立修女NPC使用专属对话
    if _leader_uid == "minor_hero_0012":
        var _dialogue_node: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(_leader_uid)
        _dialogue_node.set_a_team_dialogue_info(_a_team_dialogue_info)
        _dialogue_node.set_b_team_dialogue_info(_b_team_dialogue_info)
        return _dialogue_node.get_current_dialogue_template()

    # 分团系统：被任命的英雄队伍使用专属对话
    if json.has("appointed_leader_uid") and json.appointed_leader_uid != "":
        var _dialogue_node: BaseDialogue = CommonUtils.load_gd("res://gd/game/dialogue/AppointedHeroDialogue.gd")
        _dialogue_node.set_a_team_dialogue_info(_a_team_dialogue_info)
        _dialogue_node.set_b_team_dialogue_info(_b_team_dialogue_info)
        _dialogue_node.appointed_hero_uid = json.appointed_leader_uid
        _dialogue_node.is_in_battle = (get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK)
        var template: Dictionary = _dialogue_node.get_current_dialogue_template()
        _dialogue_node.free()
        return template

    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return TempDialogue.COMMON_BATTLE_0001

    return TempDialogue.VILLAGER_DIALOGUE_0001


# MOD: 检查墨言是否到达驻兵点
func _check_garrison_arrival() -> void :
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    if not _behavior_data.get("following_to_garrison", false):
        return

    var _garrison_code: String = _behavior_data.get("garrison_location", "")
    if _garrison_code == "":
        return

    var _garrison_pos: Vector2 = GlobalLocationData.get_location_point(_garrison_code)
    var _dist: float = global_position.distance_to(_garrison_pos)

    if _dist <= 50:
        reset_move_target_node()
        change_status_to_idle()
        json["behavior_data"] = {}
        DialogueUtils.change_current_dialogue_flag("mod_hero_0002", "ARRIVED")


# MOD: 战斗结束后清空补兵状态——打完一队后不再自动回去补兵，需要玩家重新下达指令
func handle_battle_end(
    _battle_result_enum: String,
    _ally_relation_gain_after_battle_factor: float = 0.0,
) -> void :
    # 战斗结束，清空补兵状态并标记暂停
    if mod_replenish_state == "replenishing" or mod_replenish_state == "moving":
        mod_replenish_state = "none"
        mod_replenish_target = ""
        update_status_icon(MWTeamConstants.STATUS_ICON_TYPE_ENUM.NONE)
    # 标记暂停：非危急状态下不自动补兵，等玩家重新下达指令
    mod_replenish_paused = true
    super.handle_battle_end(_battle_result_enum, _ally_relation_gain_after_battle_factor)


# MOD: 补兵巡逻模式下的敌人扫描——攻击优先于补兵
var _replenish_scan_counter: int = 0
func _replenish_patrol_scan_enemies() -> void :
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    # 只在补兵巡逻模式下扫描
    if _behavior_data.get("patrol_mode", "") != "replenish":
        return
    # 战斗中不扫描
    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return
    # 正在追击中，不重复扫描
    if move_type == MWTeamConstants.MOVE_TYPE_ENUM.PURSUE:
        return

    _replenish_scan_counter += 1
    if _replenish_scan_counter % 15 != 0:
        return

    _scan_squad_enemies()


# 分团系统：任命队伍巡逻时战力对比——只有高20%才攻击，否则逃跑
# 跟随作战：每15帧扫描80px内敌人，发现则追击
var _combat_follow_scan_counter: int = 0

func _combat_follow_scan_enemies() -> void :
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    if _behavior_data.get("appointed_state", "") != "COMBAT_FOLLOW":
        return
    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return
    # 正在追击中，不重复扫描
    if move_type == MWTeamConstants.MOVE_TYPE_ENUM.PURSUE:
        return

    _combat_follow_scan_counter += 1
    if _combat_follow_scan_counter % 15 != 0:
        return

    _scan_squad_enemies()


func _scan_squad_enemies() -> void:
    if not is_appointed_squad() or not available_for_squad_battle():
        return
    # 已下达姿态的分队从第一次扫描起就按同一规则选敌。
    if json.has("econ_stance"):
        var target := get_pursue_target_node()
        if target != null:
            set_move_target_node(target)
            change_status_to_pursue()
        return
    for node in warning_team_list:
        if can_target_squad_enemy(node):
            set_move_target_node(node)
            change_status_to_pursue()
            return


func handle_mw_team_node_collision(_meet_mw_team_node: MWTeam) -> void :
    # 正在坠机的修改 - 修女不主动攻击任何队伍，也不被任何NPC队伍攻击
    if get_leader_uid() == "minor_hero_0012":
        return
    # MOD: 斗奴主不主动攻击任何队伍(中立主持人, 只等玩家来找她开赛)
    if get_leader_uid() == "mod_slave_duel_host":
        return
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    # 巡逻模式或跟随作战模式下才做战力对比
    var _is_combat_mode: bool = _behavior_data.get("patrol_radius", 0) > 0 or _behavior_data.get("appointed_state", "") == "COMBAT_FOLLOW"
    if _is_combat_mode and not self.is_player and not _meet_mw_team_node.is_player:
        if is_appointed_squad():
            if not available_for_squad_battle() or not can_target_squad_enemy(_meet_mw_team_node):
                return
        elif TeamUtils.get_team_rel_value(self, _meet_mw_team_node) >= 0:
            # MOD: can_attack_garrison 模式下允许攻击同国驻卫者/守军
            if not (_behavior_data.get("can_attack_garrison", false) and _meet_mw_team_node._is_village_garrison()):
                return
        # 战力对比：自身战力需要比对方高 20%
        var _my_power: float = float(get_combat_power())
        var _enemy_power: float = float(_meet_mw_team_node.get_combat_power())
        if _my_power > _enemy_power * 1.2:
            # 战利品系统：保存敌方队伍数据
            if not TeamUtils.join_battle(self, _meet_mw_team_node).is_empty():
                json["_pending_loot_enemy_team"] = _meet_mw_team_node.json.team.duplicate(true)
        else:
            # 战力不足，逃跑
            change_status_to_flee()
        return
    super.handle_mw_team_node_collision(_meet_mw_team_node)

# 正在坠机的修改 - 修女移动逻辑：在罗奥(MWCity0001)和塞娜(MWCity0003)之间往返行走
const NUN_CITY_A: = "MWCity0001"
const NUN_CITY_B: = "MWCity0003"

func _nun_thinking_action() -> void :
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    var _current_target: String = _behavior_data.get("nun_current_target", "")
    if _current_target == "":
        _current_target = NUN_CITY_A
        _behavior_data["nun_current_target"] = _current_target
    move_to_location(_current_target, true, false)

func _nun_switch_target() -> void :
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    var _current_target: String = _behavior_data.get("nun_current_target", NUN_CITY_A)
    if _current_target == NUN_CITY_A:
        _behavior_data["nun_current_target"] = NUN_CITY_B
    else:
        _behavior_data["nun_current_target"] = NUN_CITY_A