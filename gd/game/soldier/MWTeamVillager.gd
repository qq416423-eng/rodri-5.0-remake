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
    if json.has("field_order"):
        if counter % 12 == 0 and json.field_order.action in ["support", "escort"] and available_for_squad_battle():
            _check_guard_target()
        return
    if is_appointed_squad() and EconomySelfCaravanUtils.is_leading_live(json.appointed_leader_uid):
        if counter % 12 == 0:
            _keep_convoy_pace()
        return
    convoy_speed_limit = INF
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
        var cart := EconomySelfCaravanUtils.find_caravan_by_hero_uid(json.appointed_leader_uid)
        if cart.get("map_team_uid", "") == json.uid and cart.status in ["en_route", "returning"]:
            if EconomySelfCaravanUtils._at_waypoint(cart):
                change_status_to_idle()
            return
        change_status_to_idle()
        return
    if is_appointed_squad() and _field_step():
        return
    # 换岗和伤退结束后可能已替换行为数据，本帧就按新岗位行动。
    var _behavior_data: Dictionary = json.get("behavior_data", {})
    # BUGFIX-分队卡死: 补搬 v60x 的 FOLLOWING 分支——重制版只搬了 start_follow 里「清 patrol_radius」
    # 前一半, 没搬这个分支: 清成0后巡逻分支判假→落到 super(MWTeamTrade)→TRADE 任务无 match 分支→
    # 每帧空转, 分队永久发呆(不跟随/不巡逻/不攻击)。
    # 批次三：全体任命分队通用重伤自动撤离休整（保存行为栈，休整后自动恢复原任务）
    if is_appointed_squad() and not json.has("field_order") and _try_wounded_auto_retreat():
        return
    # 批次三：全体任命分队通用缺粮自动采购/返航（移除 p1c_real_supply 门禁；保留 field_order 优先级）
    if json.has("appointed_leader_uid") and json.appointed_leader_uid != "" and not json.has("field_order") and EconomyMarketBgUtils.has_active_state():
        var _low_food_limit: float = maxf(1.0, team_info.get_npc_food_consume_day() * 2.0)
        if float(json.get("food_stock_value", 0.0)) <= _low_food_limit and float(json.get("food_stock_value", 0.0)) > 0.0:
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
        # 批次三：全体任命分队抵达有面包库存据点且余粮<2天时，自动就地采购补粮（移除 p1c_real_supply 门禁）
        if EconomyMarketBgUtils.has_active_state() and float(json.get("food_stock_value", 0.0)) < maxf(15.0, team_info.get_npc_food_consume_day() * 2.0):
            var _pkey: String = "%s@%d" % [current_target_location_code, int(WSData.get_system_counter())]
            EconomyMarketPilot1BUtils.settle_hero_squad_local_food_purchase(
                WSData.economy_data[EconomyMarketBgConstants.DATA_KEY],
                str(json.get("uid", "")), current_target_location_code, json, _pkey
            )
        if json.get("field_order", {}).get("location", "") == current_target_location_code and json.has("field_order"):
            json.field_order.arrived = true
            change_status_to_idle()
            return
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
    if is_appointed_squad() and json.has("field_order") and available_for_squad_battle():
        if WSData.get_system_counter() >= json.field_order.deadline:
            _end_field_order()
        elif get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE:
            change_status_to_thinking()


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
    if is_appointed_squad() and get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return TempDialogue.COMMON_BATTLE_0001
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
    if json.has("field_order") and (_battle_result_enum == BattleConstants.BATTLE_RESULT_ENUM.DEFEAT or TeamUtils.list_living_soldier_json(json.team).is_empty()):
        clear_field_order()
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


func get_effective_scan_radius() -> float:
    var _base: float = 80.0
    if not is_appointed_squad():
        return _base
    var _uid: String = str(json.get("appointed_leader_uid", ""))
    var _raw_h = SoldierUtils.get_json_by_hero_uid(_uid) if not _uid.is_empty() else {}
    var _hinfo: Dictionary = _raw_h if _raw_h is Dictionary else {}
    var _lv: int = int(_hinfo.get("level", 1))
    var _mg: int = int(_hinfo.get("skill_manage", 0))
    var _syn: Dictionary = EconomyMoyanCommandUtils.compute_squad_synergy_bonus(json)
    return _base + minf(40.0, float(_lv) * 2.0 + float(_mg) * 4.0) + float(_syn.get("scan_bonus", 0.0))


func _scan_squad_enemies() -> void:
    if not is_appointed_squad() or not available_for_squad_battle():
        return
    # 英雄智能援护：常规巡逻且兵力/口粮健康时，发现警戒范围内有我方商队或友方分队遇袭，主动驰援拦截
    if not json.has("field_order") and team_info != null and team_info.count > 0:
        var _healthy: bool = float(team_info.hurt_nop) < maxf(1.0, float(team_info.count) * 0.45)
        var _daily: float = team_info.get_npc_food_consume_day()
        var _fed: bool = _daily <= 0.0 or float(json.get("food_stock_value", 0.0)) >= _daily * 1.5
        if _healthy and _fed:
            var _scan_r: float = get_effective_scan_radius() * 2.5
            for _node in WSData.team_node_info.values():
                if not is_instance_valid(_node) or _node == self or not (_node is MWTeamVillager):
                    continue
                var _ally: MWTeamVillager = _node
                if not _ally.is_appointed_squad() or _ally.get_current_battle_id() == "":
                    continue
                if global_position.distance_to(_ally.global_position) <= _scan_r and _ally.field_battle_enemy() != null:
                    json.field_order = {"action": "support", "target": _ally.json.uid, "deadline": int(WSData.get_system_counter()) + 2}
                    _support_battle(_ally)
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
    if json.has("field_order") and _meet_mw_team_node.json.uid == json.field_order.get("target", ""):
        change_status_to_thinking()
        return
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
# 支援只认当前战斗中的真实敌军。不可向玩家已进入的战场追加参战名单。
func field_battle_enemy() -> MWTeam:
    var battle: String = get_current_battle_id()
    if battle.is_empty() or not WSData.has_battle_id(battle) or get_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return null
    if not is_appointed_squad() or not is_open_detact or is_in_location or is_queued_for_deletion() or WSData.get_team_node(json.uid) != self:
        return null
    var side: String = get_battle_team_type_enum()
    var opposite := TeamUtils.get_battle_team_type_opposite(side)
    if opposite.is_empty() or json.uid not in WSData.get_team_uid_list(battle, side):
        return null
    for group in [side, opposite]:
        if WSData.get_player_team_uid() in WSData.get_team_uid_list(battle, group):
            return null
    for uid in WSData.get_team_uid_list(battle, opposite):
        var enemy: MWTeam = WSData.get_team_node(uid)
        if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or enemy.is_in_location or not enemy.is_open_detact:
            continue
        if enemy.get_current_battle_id() != battle or enemy.get_battle_team_type_enum() != opposite or enemy.get_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
            continue
        if enemy.get_active_nop() <= 0 or enemy.is_appointed_squad() or enemy.is_player or enemy._is_village_garrison():
            continue
        if enemy.get_leader_uid() in ["mod_hero_0002", "minor_hero_0012", "mod_slave_duel_host"] or TeamUtils.list_living_soldier_json(enemy.json.team).is_empty():
            continue
        if global_position.distance_squared_to(enemy.global_position) < TEAM_CONTACT_DISTANCE_SQ and TeamUtils.get_team_rel_value(self, enemy) < 0:
            return enemy
    return null


func can_guard_cart(leader: MWTeamVillager, cart: Dictionary) -> bool:
    if not is_instance_valid(leader) or self == leader or not is_appointed_squad() or not available_for_squad_battle():
        return false
    if json.has("field_order") or json.behavior_data.has("cover_for") or EconomyDispatchUtils.hero_has_dispatch(json.appointed_leader_uid):
        return false
    if json.get("food_stock_value", 0.0) <= team_info.get_npc_food_consume_day() or leader.is_in_location or not leader.is_open_detact:
        return false
    if leader.is_queued_for_deletion() or not leader.is_appointed_squad() or WSData.get_team_node(leader.json.uid) != leader:
        return false
    if cart.get("map_team_uid") != leader.json.uid or cart.get("leader_uid") != leader.json.appointed_leader_uid or cart.get("leader_type") != "hero":
        return false
    if cart.has("escort_uid") or cart.get("raid_pending", false) or (global_position.y > 4000) != (leader.global_position.y > 4000):
        return false
    return cart.status in ["en_route", "returning"] or (cart.status == "idle" and not cart.get("recall_requested", false) and (not cart.get("trip_completed", false) or cart.get("standing_loop", false)))


func _advance_rotation(order: Dictionary, act: String, stop: bool = false) -> bool:
    var cid: String = order.get("rotation_chain", "")
    if cid.is_empty():
        return true
    var state := EconomyMarketBgUtils.get_state()
    var hero: String = json.appointed_leader_uid
    var chain: Dictionary = EconomyMoyanCommandUtils.ensure_moyan_state(state).chains.get(hero, {})
    if chain.get("chain_id") != cid:
        return false
    var result := EconomyMoyanCommandUtils.advance_chained_order_on_event(state, hero, {"act":act, "stop_condition_triggered":stop})
    return result.ok and not result.get("paused_for_manual_takeover", false) and not stop


func clear_field_order() -> void:
    var order: Dictionary = json.get("field_order", {})
    if order.has("rotation_chain") or order.has("replacement") or order.get("action") == "resume_post":
        _advance_rotation(order, "", true)
        var other := WSData.get_team_node(order.get("replacement", order.get("target", ""))) as MWTeamVillager
        if is_instance_valid(other) and other.json.behavior_data.get("cover_for") == json.uid:
            other.json.behavior_data.erase("cover_for")
    if order.has("cart_id"):
        var state: Dictionary = WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY, {})
        var cart: Dictionary = state.get(EconomySelfCaravanUtils.CARAVANS_KEY, {}).get("list", {}).get(order.cart_id, {})
        if cart.get("escort_uid") == json.uid:
            cart.erase("escort_uid")
    json.erase("field_order")
    # 手动改派、战败和正常休整结束都在这里清掉旧岗位快照。
    _restore_wounded_retreat_if_needed()


# 会合后车队迁就护卫的实际脚程。护卫走失或无法通行时不能一直卡住领队。
func _keep_convoy_pace() -> void:
    convoy_speed_limit = INF
    var cart := EconomySelfCaravanUtils.moving_cart(self)
    if not cart.has("escort_uid"):
        return
    var guard := WSData.get_team_node(cart.escort_uid) as MWTeamVillager
    if not is_instance_valid(guard) or guard.is_queued_for_deletion() or guard.json.get("field_order", {}).get("cart_id") != cart.caravan_id:
        cart.erase("escort_uid")
        return
    var _guard_r: float = guard.get_effective_scan_radius()
    if guard.json.field_order.get("arrived", false) and guard.available_for_squad_battle() and global_position.distance_squared_to(guard.global_position) <= _guard_r * _guard_r:
        convoy_speed_limit = maxf(1.0, guard.team_info.get_speed() * 0.92)


func _check_guard_target() -> void:
    var order: Dictionary = json.field_order
    var ally := WSData.get_team_node(order.target) as MWTeamVillager
    if not is_instance_valid(ally) or ally.is_queued_for_deletion() or not ally.is_appointed_squad() or ally.is_in_location \
            or not ally.is_open_detact or order.deadline <= WSData.get_system_counter() or EconomyDispatchUtils.hero_has_dispatch(json.appointed_leader_uid):
        _end_field_order()
        return
    if (order.action == "escort" and json.food_stock_value <= team_info.get_npc_food_consume_day()) \
            or (order.has("battle") and order.battle != ally.get_current_battle_id()):
        _end_field_order()
        return
    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE and order.action == "escort" and ally.get_current_battle_id() == "" and global_position.distance_squared_to(ally.global_position) < 18 * 18:
        return
    if get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE or ally.get_current_battle_id() != "":
        _field_step()


func _support_battle(ally: MWTeamVillager) -> void:
    var enemy := ally.field_battle_enemy()
    if not is_instance_valid(enemy) or not available_for_squad_battle():
        change_status_to_idle()
        return
    # 不能用分队首尾相接的方式隔空参战，必须同时贴近双方。
    if global_position.distance_squared_to(enemy.global_position) >= TEAM_CONTACT_DISTANCE_SQ \
            or global_position.distance_squared_to(ally.global_position) >= TEAM_CONTACT_DISTANCE_SQ:
        move_to_target((ally.global_position + enemy.global_position) * 0.5)
        return
    var battle: String = ally.get_current_battle_id()
    var side: String = ally.get_battle_team_type_enum()
    if json.uid in WSData.get_team_uid_list(battle, side) or json.uid in WSData.get_team_uid_list(battle, TeamUtils.get_battle_team_type_opposite(side)):
        return
    join_battle(battle, side)


const REGION_SPLIT_Y := 4000.0

# 诊断野战指令为何无法下达，避免大地图操作静默失败。
func _post_covered(other: MWTeamVillager) -> bool:
    return json.behavior_data.has("cover_for") or other.json.get("behavior_data", {}).has("cover_for")


func diagnose_field_order(action: String, target: Node2D) -> Dictionary:
    if not is_appointed_squad():
        return {"ok": false, "reason_cn": "非委任分队，无法接受调遣。"}
    if not available_for_squad_battle():
        return {"ok": false, "reason_cn": "该分队正在交战或不可调动。"}
    if not is_instance_valid(target) or target == self:
        return {"ok": false, "reason_cn": "目标无效或不能对自己下令。"}
    if EconomyDispatchUtils.hero_has_dispatch(json.appointed_leader_uid):
        return {"ok": false, "reason_cn": "领队正执行派遣差事，暂不能接新令。"}
    if json.get("field_order", {}).get("action") == "escort":
        return {"ok": false, "reason_cn": "该分队正在护送商队，请先结束护送。"}
    if action in ["rotate", "relieve"] and target is MWTeamVillager and _post_covered(target):
        return {"ok": false, "reason_cn": "已有分队正在替岗，请先完成这一轮换岗。"}
    if action == "escort":
        if not (target is MWTeamVillager and target.is_appointed_squad()):
            return {"ok": false, "reason_cn": "护送目标必须是友方商队分队。"}
        var cart := EconomySelfCaravanUtils.find_caravan_by_hero_uid(target.json.appointed_leader_uid)
        if not can_guard_cart(target, cart):
            return {"ok": false, "reason_cn": "口粮不足、已有护卫或该商队状态不支持护送。"}
        return {"ok": true, "reason_cn": ""}
    if action == "rest":
        return {"ok": target is MWLocationBase, "reason_cn": "" if target is MWLocationBase else "请选择一处据点休整。"}
    if target is MWTeamVillager and target.is_appointed_squad() and action in ["support", "supply", "relieve", "rotate", "lend", "return"]:
        if not (action == "support" and target.field_battle_enemy() != null):
            if target.json.has("field_order") or not target.available_for_squad_battle():
                return {"ok": false, "reason_cn": "目标分队正执行指令或不可交接。"}
        if action in ["lend", "return"] and _field_troops(target, action).is_empty():
            return {"ok": false, "reason_cn": "没有可借调或可归还的余兵（本队须留足基本人手）。"}
        if action in ["relieve", "rotate"] and target.json.behavior_data.get("patrol_radius", 0) <= 0:
            return {"ok": false, "reason_cn": "目标当前不在常规巡逻岗位，无需换防。"}
        if action == "supply" and json.get("food_stock_value", 0.0) <= team_info.get_npc_food_consume_day() * 2.0:
            return {"ok": false, "reason_cn": "本队余粮不足两天，无法分粮支援。"}
        return {"ok": true, "reason_cn": ""}
    return {"ok": false, "reason_cn": "当前目标不支持该项调遣。"}


# 只保存目标编号，保留原巡逻任务。会合前不得转移物资或替换岗位。
func issue_field_order(action: String, target: Node2D) -> bool:
    if not is_appointed_squad() or not available_for_squad_battle() or not is_instance_valid(target) or target == self:
        return false
    var order := {"action": action, "deadline": WSData.get_system_counter() + 4}
    if EconomyDispatchUtils.hero_has_dispatch(json.appointed_leader_uid) or json.get("field_order", {}).get("action") == "escort":
        return false
    if action in ["rotate", "relieve"] and target is MWTeamVillager and _post_covered(target):
        return false
    if action == "escort" and target is MWTeamVillager and target.is_appointed_squad():
        var cart := EconomySelfCaravanUtils.find_caravan_by_hero_uid(target.json.appointed_leader_uid)
        if not can_guard_cart(target, cart):
            return false
        order.target = target.json.uid
        order.cart_id = cart.caravan_id
        cart.escort_uid = json.uid
    elif action == "rest" and target is MWLocationBase:
        order.location = target.get_location_code()
    elif target is MWTeamVillager and target.is_appointed_squad() and action in ["support", "supply", "relieve", "rotate", "lend", "return"]:
        if action == "support" and target.field_battle_enemy() != null:
            order.battle = target.get_current_battle_id()
        elif target.json.has("field_order") or not target.available_for_squad_battle():
            return false
        if action in ["lend", "return"] and _field_troops(target, action).is_empty():
            return false
        if action == "rotate":
            var camps := []
            for code in EconomyMarketBgConstants.LOCATION_TO_NODE:
                if not str(code).begins_with("MWVillage"):
                    continue
                var village: MWLocationBase = GlobalLocationData.get_location_node(code)
                if not is_instance_valid(village) or (village.global_position.y > REGION_SPLIT_Y) != (target.global_position.y > REGION_SPLIT_Y):
                    continue
                if CountryUtils.get_player_country_rel_value(WSLocationData.get_belong_country(code)) >= 0:
                    camps.append(code)
            if camps.is_empty():
                return false
            order.camp = GlobalLocationData.get_nearest_location_code_by_location_code_list(target.global_position, camps, 900.0 * 900.0)
            if order.camp == "":
                return false
            order.previous = json.behavior_data.duplicate(true)
        if action in ["relieve", "rotate"] and target.json.behavior_data.get("patrol_radius", 0) <= 0:
            return false
        if action == "supply" and json.get("food_stock_value", 0.0) <= team_info.get_npc_food_consume_day() * 2.0:
            return false
        order.target = target.json.uid
    else:
        return false
    mod_replenish_state = "none"
    mod_replenish_target = ""
    if json.has("field_order"):
        clear_field_order()
    json.field_order = order
    change_status_to_thinking()
    return true

# 缺粮时优先选择随队预算买得起面包的城市。买卖仅在实际抵达时发生。
func nearest_rest_city(prefer_food: bool = false) -> MWLocationBase:
    var market: Dictionary = WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY, {})
    var best: MWLocationBase = null
    var best_dist := INF
    var has_food := false
    for code in EconomyMarketBgConstants.CITY_LOCATIONS:
        var city := GlobalLocationData.get_location_node(code) as MWLocationBase
        if not is_instance_valid(city) or city.is_queued_for_deletion() or (city.global_position.y > REGION_SPLIT_Y) != (global_position.y > REGION_SPLIT_Y):
            continue
        if CountryUtils.get_player_country_rel_value(WSLocationData.get_belong_country(code)) < 0:
            continue
        var can_buy: bool = prefer_food and market.get("enabled", false) and EconomyMarketPilot1BUtils.preview_hero_squad_out_of_contact(market, json.uid, code).action == "can_buy_local_food"
        var dist := global_position.distance_squared_to(city.global_position)
        if (can_buy and not has_food) or (can_buy == has_food and dist < best_dist):
            best = city
            best_dist = dist
            has_food = can_buy
    return best


func _try_wounded_auto_retreat() -> bool:
    # 编制未满不代表有伤兵。健康小队否则会反复接到刚结束的休整令。
    if not available_for_squad_battle() or team_info.hurt_nop <= 0:
        return false
    # 与到营后的断粮退出条件一致，避免刚结束休整就再次出发。
    if json.get("food_stock_value", 0.0) <= team_info.get_npc_food_consume_day():
        return false
    var _max_nop: int = _mod_get_team_max_nop()
    if _max_nop < 8 or float(team_info.count) >= float(_max_nop) * 0.25:
        return false
    var _best_node := nearest_rest_city()
    if _best_node == null:
        return false
    if not issue_field_order("rest", _best_node):
        return false
    var _stack: Array = json.get("saved_behavior_stack", [])
    if _stack.is_empty() and json.get("behavior_data") is Dictionary:
        _stack.append(json["behavior_data"].duplicate(true))
        json["saved_behavior_stack"] = _stack
    json["wounded_retreat_active"] = true
    return true


func _restore_wounded_retreat_if_needed() -> void:
    if not bool(json.get("wounded_retreat_active", false)):
        return
    var _stack: Array = json.get("saved_behavior_stack", [])
    if not _stack.is_empty():
        var _prev = _stack.pop_back()
        if _prev is Dictionary:
            json["behavior_data"] = _prev
        json["saved_behavior_stack"] = _stack
    json.erase("wounded_retreat_active")


func _end_field_order() -> void:
    clear_field_order()
    reset_move_target_node()
    change_status_to_thinking()

func _field_step() -> bool:
    if not json.has("field_order"):
        return false
    var order: Dictionary = json.field_order
    var day := int(WSData.get_system_counter())
    if WSData.get_system_counter() >= order.deadline or EconomyDispatchUtils.hero_has_dispatch(json.appointed_leader_uid):
        clear_field_order()
        return false
    if order.action == "rest":
        if order.get("arrived", false):
            if team_info.hurt_nop <= 0 or json.food_stock_value <= team_info.get_npc_food_consume_day():
                if order.has("replacement") and team_info.hurt_nop <= 0 and json.food_stock_value > team_info.get_npc_food_consume_day():
                    if not _advance_rotation(order, "rest"):
                        clear_field_order()
                        return false
                    json.field_order = {"rotation_chain":order.get("rotation_chain", ""), "action":"resume_post", "target":order.replacement, "previous":order.previous, "deadline":day + 4}
                    return _field_step()
                if order.has("previous") and order.previous is Dictionary:
                    json.behavior_data = order.previous.duplicate(true)
                clear_field_order()
                return false
            change_status_to_idle()
        elif is_instance_valid(GlobalLocationData.get_location_node(order.location)):
            move_to_location(order.location, true, false)
        else:
            clear_field_order()
            return false
        return true
    var ally := WSData.get_team_node(order.target) as MWTeamVillager
    if not is_instance_valid(ally) or not ally.is_appointed_squad() or ally.is_queued_for_deletion() or ally.is_in_location or not ally.is_open_detact:
        clear_field_order()
        return false
    if order.action == "escort":
        var cart := EconomySelfCaravanUtils.find_caravan_by_hero_uid(ally.json.appointed_leader_uid)
        if cart.get("caravan_id") != order.cart_id or cart.get("escort_uid") != json.uid or cart.get("map_team_uid") != ally.json.uid \
                or json.food_stock_value <= team_info.get_npc_food_consume_day():
            clear_field_order()
            return false
    elif (not order.has("battle") and EconomySelfCaravanUtils.is_leading_live(ally.json.appointed_leader_uid)) or (order.has("battle") and order.battle != ally.get_current_battle_id()):
        clear_field_order()
        return false
    if order.action in ["support", "escort"] and ally.get_current_battle_id() != "":
        _support_battle(ally)
        return true
    if order.action in ["rotate", "relieve"] and _post_covered(ally):
        clear_field_order()
        return false
    if order.action == "resume_post" and ally.json.behavior_data.get("cover_for") != json.uid:
        clear_field_order()
        return false
    # 会合前两队可能已经另接任务或被玩家锁定，不能继续调兵、扣粮或换防。
    if order.action in ["lend", "return", "supply", "rotate", "relieve", "resume_post"]:
        var market: Dictionary = WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY, {})
        var locked: Dictionary = market.get(EconomyMoyanCommandUtils.MOYAN_KEY, {}).get("locked_squads", {})
        if ally.json.has("field_order") or EconomyDispatchUtils.hero_has_dispatch(ally.json.appointed_leader_uid) \
                or locked.get(json.appointed_leader_uid, false) or locked.get(ally.json.appointed_leader_uid, false):
            clear_field_order()
            return false
    var following_distance := 18 * 18 if order.action == "escort" else TEAM_CONTACT_DISTANCE_SQ
    if global_position.distance_squared_to(ally.global_position) >= following_distance:
        move_to_team(ally, true, false)
        return true
    if order.action == "escort":
        order.arrived = true
        if not EconomySelfCaravanUtils.moving_cart(ally).is_empty():
            order.deadline = day + 4
        change_status_to_idle()
        return true
    if not ally.available_for_squad_battle():
        change_status_to_idle()
        return true
    if order.action == "support":
        if not order.has("arrived"):
            order.arrived = true
            order.deadline = day + 1
        for enemy in warning_team_list:
            if can_target_squad_enemy(enemy) and enemy.global_position.distance_to(ally.global_position) <= 60 and get_combat_power() > enemy.get_combat_power() * 1.2:
                change_status_to_pursue()
                set_move_target_node(enemy)
                set_move_target(enemy.global_position)
                return true
        change_status_to_idle()
        return true
    if order.action in ["lend", "return"]:
        var indices := _field_troops(ally, order.action)
        for index in indices:
            var member: Dictionary = json.team.pop_at(index)
            if order.action == "lend":
                member.loan_origin = json.uid
            else:
                member.erase("loan_origin")
            ally.json.team.append(member)
        refresh_team_info(true)
        ally.refresh_team_info(true)
    elif order.action == "supply":
        var amount := minf(float(json.food_stock_value) - team_info.get_npc_food_consume_day() * 2.0, ally.team_info.get_npc_food_consume_day() * 3.0)
        if amount > 0:
            # 重建两边尚未吃掉的口粮明细，归队时仍能交还原物。
            var source: Array = []
            var dest: Array = []
            FoodUtils.return_squad_rations(source, json, json.food_stock_value)
            FoodUtils.return_squad_rations(dest, ally.json, ally.json.food_stock_value)
            var parcel := {}
            var sent := FoodUtils.take_squad_rations(source, parcel, amount)
            FoodUtils.return_squad_rations(dest, parcel, sent)
            json.food_stock_value = FoodUtils.take_squad_rations(source, json, json.food_stock_value - sent)
            ally.json.food_stock_value = FoodUtils.take_squad_rations(dest, ally.json, ally.json.food_stock_value + sent)
            team_info.refresh_morale()
            ally.team_info.refresh_morale()
    elif order.action in ["relieve", "rotate", "resume_post"] and ally.json.behavior_data.get("patrol_radius", 0) > 0:
        if order.action == "rotate":
            if not is_instance_valid(GlobalLocationData.get_location_node(order.camp)) or CountryUtils.get_player_country_rel_value(WSLocationData.get_belong_country(order.camp)) < 0:
                json.erase("field_order")
                return false
        # 从休整地返回期间，玩家可能锁定了原队或下达了另一道连环令。
        if order.action == "resume_post" and not _advance_rotation(order, "resume_post"):
            clear_field_order()
            return false
        json.behavior_data = ally.json.behavior_data.duplicate(true)
        json.behavior_data.erase("cover_for")
        ally.json.behavior_data = {"appointed_state":"FOLLOWING", "patrol_radius":0}
        if order.action == "rotate":
            json.behavior_data.cover_for = ally.json.uid
            ally.json.field_order = {"action":"rest", "location":order.camp, "deadline":day + 6, "previous":order.previous, "replacement":json.uid}
            var state := EconomyMarketBgUtils.get_state()
            var hero: String = ally.json.appointed_leader_uid
            var cmd := EconomyMoyanCommandUtils.ensure_moyan_state(state)
            if cmd.get("on_duty", false) and cmd.chains.get(hero, {}).get("status") != "active":
                var chain := EconomyMoyanCommandUtils.create_chained_order(state, hero, [{"act":"rest"}, {"act":"resume_post"}], "缺粮停止换岗")
                if chain.ok:
                    ally.json.field_order.rotation_chain = chain.chain_id
        elif order.action == "resume_post":
            ally.json.behavior_data = order.previous
        ally.mod_replenish_state = "none"
        ally.change_status_to_thinking()
    elif order.action == "resume_post":
        clear_field_order()
        return false
    json.erase("field_order")
    return false

func _field_troops(ally: MWTeamVillager, action: String) -> Array:
    var slots := mini(5, ally._mod_get_team_max_nop() - ally.json.team.size() + 1)
    var indices := []
    for i in range(json.team.size() - 1, -1, -1):
        var soldier: Dictionary = json.team[i]
        if SoldierUtils.is_hero_by_simple_json(soldier) or EconomyHireUtils.is_temp_soldier(soldier):
            continue
        if soldier.living_status != BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
            continue
        if action == "return":
            if soldier.get("loan_origin", "") == ally.json.uid:
                indices.append(i)
        elif not soldier.has("loan_origin"):
            indices.append(i)
    if action == "lend":
        slots = mini(slots, indices.size() - 5)
    return indices.slice(0, maxi(0, slots))
