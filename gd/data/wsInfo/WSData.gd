extends Node




var system_counter: = 0.0


var player_data: = {}




var other_team_data: = {}


var formation_config: = {}


var group_icon_config: = INIT_GROUP_ICON_CONFIG.duplicate(true)


var unit_tree_unlock_data: = []





var battle_data: = {}




var team_node_info: = {}



var wages_info_interval: = {

    "field_wages": 0, 

    "garrison_wages": {

    }, 
}


var unpaid_wages: int = 0

var last_wage_date_counter: = 0.0


var player_team_node: MWTeam


var wild_area_node_info = {}


var init_world_data = {}




var seed_info: = {}


var achievement_meta_data = {}


var formation_mode_data = {}


var busy_hero_uid_list = {}


var hide_category_list: = []


var custom_battle_left_simple_json_list: = []
var custom_battle_right_simple_json_list: = []
var custom_battle_map_key: = "random"
var custom_battle_weather_key: = "random"







var lord_data = {}




var defeated_lord_data = {}



var hero_relation_value_data: = {}


# MOD迁移标志: 记录一次性存档迁移是否已完成 (持久化到存档)
var mod_migration_flags: = {}

# MOD: 一次性迁移执行后置位, 由 MWorldScene.init() 结束后延迟强制存档把结果持久化
var mod_migration_pending_save: bool = false

# MOD: 斗奴场战绩
var mod_duel_host_data: = {}

# FIX-B: 弩车任务进度存 WSData —— static var 不参与存档序列化，读档后进度归零
var mod_crossbow_quest_data: = {}

# 经营支柱: 账本等经营数据（见 util/EconomyUtils.gd）。老存档没有这个键，读取时给空字典
var economy_data: = {}








var fix_lord_disappear_bug_wait_list: Array[String] = []

# 盗贼关系数据存储
var robber_relation_data: = {}
var player_robber_faction_code: = ""

const INIT_GROUP_ICON_CONFIG = {
    1: {
        "code": "oh_axe_0001", 
        "color": Color(1.0, 0.93, 0.34, 1), 
    }, 
    2: {
        "code": "oh_shield_0001", 
        "color": Color(0.68, 0.83, 0.5, 1), 
    }, 
    3: {
        "code": "horse_0001", 
        "color": Color(0.3, 0.76, 0.96, 1), 
    }, 
    4: {
        "code": "oh_pole_0001", 
        "color": Color(0.94, 0.38, 0.57, 1), 
    }, 
    5: {
        "code": "th_bow_0001", 
        "color": Color(0.72, 0.4, 0.78, 1), 
    }, 
    6: {
        "code": "th_crossbow_0001", 
        "color": Color(0.55, 0.43, 0.38, 1), 
    }, 
}


func clear_data():
    system_counter = 0.0
    player_data = {}
    economy_data = {}
    other_team_data = {}
    unit_tree_unlock_data = []
    battle_data = {}
    team_node_info = {}
    wages_info_interval = {

        "field_wages": 0, 

        "garrison_wages": {

        }, 
    }
    unpaid_wages = 0
    last_wage_date_counter = 0.0
    player_team_node = null
    wild_area_node_info = {}
    init_world_data = {}
    seed_info = {}

    achievement_meta_data = {}
    formation_mode_data = {}
    busy_hero_uid_list = {}
    hide_category_list = []
    lord_data = {}
    defeated_lord_data = {}
    hero_relation_value_data = {}

    # 盗贼阵营数据清空
    robber_relation_data = {}
    player_robber_faction_code = ""

    # MOD: 清空迁移标志
    mod_migration_flags = {}
    mod_migration_pending_save = false

    # MOD: 清空斗奴场战绩
    mod_duel_host_data = {}

    # FIX-B: 读档/新游戏时清空弩车任务进度
    mod_crossbow_quest_data = {}

    clear_formation_data()

func clear_formation_data() -> void :
    formation_config = {}
    group_icon_config = INIT_GROUP_ICON_CONFIG.duplicate(true)

func add_busy_hero(_hero_uid: String) -> void :
    busy_hero_uid_list[_hero_uid] = 1

func remove_busy_hero(_hero_uid: String) -> void :
    busy_hero_uid_list.erase(_hero_uid)

func create_battle() -> String:
    var _battle_id = CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.BATTLE)
    battle_data[_battle_id] = {
        MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1: [], 
        MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2: [], 
    }

    return _battle_id


# MOD: 奴隶对决战斗 — 走原生两队对战: teammate_team=队友组(你的俘虏/你押的队, 盟军AI驱动),
# enemy_team=敌组; duel_spectator恒为true: 玩家组留空, 玩家全程观战不可操作;
# load_by_team_node=false: 不从大地图队伍节点加载; mod_slave_duel标志供BattleScene识别
func create_mod_slave_duel_battle(
    _ally_team: Array,
    _enemy_team: Array,
    _teammate_team: Array = [],
    _duel_spectator: bool = false
) -> String:
    var _battle_id = CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.BATTLE)
    battle_data[_battle_id] = {
                "load_by_team_node": false,
                "mod_slave_duel": true,
                "duel_spectator": _duel_spectator,
                "ally_team": _ally_team,
                "enemy_team": _enemy_team,
                "teammate_team": _teammate_team,
                # team1/team2留空: BattleScene.init的驻卫检查会按队伍uid列表读取,
                # 缺键会中断初始化; 对决双方均非地图队伍, 空列表即可安全跳过
                "team1": [],
                "team2": [],
                "need_auto_save": false,
                "trophy_money": 0,
            }

    return _battle_id









func create_battle_by_ememy_team_json(
    _agg_enemy_team: Array, 
    _trophy_money: int, 
) -> String:
    var _battle_id = CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.BATTLE)

    var _enemy_team: Array = TeamUtils.get_team_simple_json_list_by_agg_data(_agg_enemy_team)

    battle_data[_battle_id] = {
        "load_by_team_node": false, 
        "enemy_team": _enemy_team, 
        "trophy_money": _trophy_money, 
        "need_auto_save": false, 
        # BUG修复: 补空team1/team2 — BattleScene.init的驻卫检查会按键读取队伍uid列表,
        # 缺键会中断初始化导致战斗卡死(与create_mod_slave_duel_battle同款防护)
        "team1": [], 
        "team2": [], 
    }

    return _battle_id

func create_battle_by_dialogue_json(
    _dialogue_json: Dictionary
) -> String:
    var _battle_id = CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.BATTLE)
    battle_data[_battle_id] = _dialogue_json.duplicate(true)
    if _dialogue_json.has("enemy_team"):
        battle_data[_battle_id].enemy_team = TeamUtils.get_team_simple_json_list_by_agg_data(_dialogue_json.enemy_team)
        battle_data[_battle_id].load_by_team_node = false
        # BUG修复: 对话事件战斗(如隐匿矿洞首战)补空team1/team2 —
        # BattleScene.init的驻卫检查按键读取队伍uid列表, 缺键会在初始化中段
        # 运行时报错中断, 表现为进入战斗直接卡死(无AI驱动/无兵力条/无法结算)
        if not battle_data[_battle_id].has("team1"):
            battle_data[_battle_id].team1 = []
        if not battle_data[_battle_id].has("team2"):
            battle_data[_battle_id].team2 = []




    return _battle_id

func has_battle_id(_battle_id: String) -> bool:
    return battle_data.has(_battle_id)

func get_battle_data(_battle_id: String) -> Dictionary:
    return battle_data.get(_battle_id)

func join_battle(_battle_id: String, _battle_team_type_enum: String, _team_uid: String) -> void :
    if not battle_data[_battle_id][_battle_team_type_enum].has(_team_uid):
        battle_data[_battle_id][_battle_team_type_enum].append(_team_uid)

func get_team_node_by_battle_id(_battle_id: String, _battle_team_type_enum: String) -> Array:
    return get_team_node_by_uid_list(get_team_uid_list(_battle_id, _battle_team_type_enum))

func get_team_uid_list(_battle_id, _battle_team_type_enum) -> Array:
    if not battle_data.has(_battle_id):
        return []

    # BUG修复: 部分战斗的battle_data没有team1/team2键(如隐匿矿洞首战走
    # create_battle_by_dialogue_json创建), 直接下标取键得到null,
    # 上层get_team_node_by_uid_list对null做for遍历会运行时报错,
    # 中断BattleScene.init后半段初始化 → 战斗场景卡死(无AI/无结算)
    var _uid_list = battle_data[_battle_id].get(_battle_team_type_enum, [])
    if _uid_list is Array:
        return _uid_list
    return []

func battle_is_end(_battle_id) -> bool:
    if not battle_data.has(_battle_id):
        return true

    return false










func delete_battle_data(_battle_id: String) -> void :
    battle_data.erase(_battle_id)




func get_battle_team_type_info(_battle_id: String, _team_uid: String) -> Dictionary:
    var _belong_team_type = MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1

    var _team1_uid_list: Array = battle_data[_battle_id][MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1].duplicate(true)
    if _team1_uid_list.has(_team_uid):
        _team1_uid_list.erase(_team_uid)

    var _team1_node_list = get_team_node_by_uid_list(_team1_uid_list)

    var _team2_uid_list = battle_data[_battle_id][MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2].duplicate(true)
    if _team2_uid_list.has(_team_uid):
        _belong_team_type = MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2
        _team2_uid_list.erase(_team_uid)

    var _team2_node_list = get_team_node_by_uid_list(_team2_uid_list)

    if _belong_team_type == MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1:
        return {
            "enemy": _team2_node_list, 
            "ally": _team1_node_list
        }
    else:
        return {
            "enemy": _team1_node_list, 
            "ally": _team2_node_list
        }

func save_team_node(_uid: String, _node: MWTeam) -> void :
    team_node_info[_uid] = _node

func delete_team_data(_uid: String) -> void :
    other_team_data.erase(_uid)
    team_node_info.erase(_uid)

func get_team_node(_uid: String) -> MWTeam:
    return team_node_info.get(_uid)

func get_team_node_by_uid_list(_team_uid_list) -> Array:
    var _result = []
    for _team_uid in _team_uid_list:

        var _mw_team_node: = get_team_node(_team_uid)
        if CommonUtils.is_not_null(_mw_team_node):
            _result.append(get_team_node(_team_uid))

    return _result

func add_my_goods(_simple_json_list: Array):
    if ArrayUtils.is_empty(_simple_json_list):
        return

    player_data.goods.append_array(_simple_json_list)
    GoodsUtils.organize_goods(player_data.goods)
    save_my_goods(player_data.goods)


func save_my_goods(_json):
    player_data.goods = _json
    # MOD(第十六轮修复): 背包重量影响移速，改完要标脏，否则满血队伍这一 tick 早退、移速停在旧值
    mark_player_team_info_dirty()


func add_soldier(_json_list: Array, _new_soldier_morale = null):
    if _new_soldier_morale == null:
        _new_soldier_morale = TeamConfig.NEW_SOLDIER_MORALE

    var _origin_nop = player_data.team.size()

    for _simple_json: Dictionary in _json_list:
        _simple_json.erase("is_leader")

    player_data.team.append_array(_json_list)
    # MOD(第十六轮修复): 队伍人数进 TeamInfo（人数/上限/战力都读），定时器的人数比较是 tick 内前后比，
    # 看不见外部追加，所以这里无条件标脏
    mark_player_team_info_dirty()

    if player_data.morale < _new_soldier_morale:
        pass
    else:
        update_player_morale((player_data.morale * _origin_nop + _new_soldier_morale * _json_list.size()) / player_data.team.size())


func update_money(_plus_money: int, _need_send_message: = false) -> bool:
    if player_data.money + _plus_money < 0:
        if _need_send_message:
            GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.INSUFFICIENT_FUNDS)

        return false

    player_data.money += _plus_money

    if _need_send_message:
        var _str = str(_plus_money)
        if _plus_money > 0:
            _str = "+" + str(_plus_money)

        if _plus_money != 0:
            GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.PLUS_MONEY, [_str])

    return true

func set_player_team_node(_node):
    player_team_node = _node

func get_player_team_node() -> MWTeam:
    return player_team_node

# MOD(第十六轮修复): 队伍信息漏标脏的统一入口。
# 6 秒定时器在「hp_percent >= 100 且士气没变且人数没变且没标脏」时会跳过全量重算，
# 所以凡是直接改 TeamInfo 读的输入（背包、士气、声望、俘虏…）的写入点，写完都要调这里，
# 让下一次定时器照旧全量重算。玩家队伍节点还没建时安全跳过。
func mark_player_team_info_dirty() -> void :
    if is_instance_valid(player_team_node):
        player_team_node.mark_team_info_dirty()

func get_player_team_info() -> TeamInfo:
    return player_team_node.team_info

func get_player_team_simple_json_list() -> Array:
    return player_data.team

func get_player_money() -> int:
    return int(player_data.get("money", 0))


func get_player_data() -> Dictionary:
    return player_data

func plus_system_counter(_plus_counter: float) -> void :
    system_counter += _plus_counter
    system_counter = snapped(system_counter, 0.1)

func get_system_counter() -> float:
    return system_counter

func update_player_morale(_morale: float):
    player_data.morale = _morale
    # MOD(第十六轮修复): 这里是直接写 morale，绕过了 MWTeam.update_morale 的标脏；
    # 定时器的「士气没变」比较是 tick 内前后比，看不见外部写入，所以要自己标脏
    mark_player_team_info_dirty()


func register_wild_generate_area(_node_list: Array) -> void :
    for _node: WildSoldierGenerateArea in _node_list:
        wild_area_node_info[_node.name] = _node

func get_wild_generate_area_node(_name: String) -> WildSoldierGenerateArea:
    return wild_area_node_info.get(_name)

func get_group_num(_split_group_uid: String) -> int:
    if formation_config.has(_split_group_uid):
        return formation_config.get(_split_group_uid).num
    else:
        return -1

func get_group_icon_config(_group_num: int) -> Dictionary:
    if not group_icon_config.has(_group_num):
        var _default_code = "default"
        return {
            "code": _default_code, 
            "color": Color(0.74, 0.74, 0.74, 1), 
            "icon_path": GroupConstants.GROUP_ICON_CONFIG.get(_default_code).path
        }

    var _result: Dictionary = group_icon_config.get(_group_num).duplicate(true)
    _result["icon_path"] = GroupConstants.GROUP_ICON_CONFIG.get(_result.code).path
    return _result

func update_group_icon_config(_group_num: int, _icon_code, _color):
    if _group_num == -1:
        return

    if group_icon_config.has(_group_num):
        pass
    else:
        group_icon_config[_group_num] = {
            "code": "default", 
            "color": GroupConstants.GROUP_ICON_BACKGROUND_COLOR_LIST[0], 
        }

    if _icon_code != null:
        group_icon_config[_group_num].code = _icon_code

    if _color != null:
        group_icon_config[_group_num].color = _color

func save_group_num(_split_group_uid: String, _group_num: int):
    if formation_config.has(_split_group_uid):
        formation_config[_split_group_uid].num = _group_num
    else:
        formation_config[_split_group_uid] = {
            "num": _group_num
        }

func unit_tree_is_unlock(_unit_tree_code: String) -> bool:
    return unit_tree_unlock_data.has(_unit_tree_code)\
\
or UnitTreeConstants.get_unit_tree_data(_unit_tree_code).default_unlock

func get_player_terrain_type() -> int:
    return CommonUtils.get_value(player_data, "terrain_type", MWorldConstants.DEFAULT_TERRAIN_TYPE)

func get_player_pre_terrain_type() -> int:
    return CommonUtils.get_value(player_data, "pre_terrain_type", MWorldConstants.DEFAULT_TERRAIN_TYPE)

func save_player_weather(_weather: MWorldConstants.WEATHER_TYPE_ENUM) -> void :
    get_player_data().weather = _weather

func get_player_weather() -> MWorldConstants.WEATHER_TYPE_ENUM:
    return CommonUtils.get_value(get_player_data(), "weather", MWorldConstants.WEATHER_TYPE_ENUM.CLEAR)


func init_player(_player_hero_json: Dictionary):
    var _player_hero_code = CreateCharacterConstants.PLAYER_HERO_CODE

    var _init_team_json = CreateCharacterConstants.INIT_TEAM_JSON.duplicate(true)


    if _player_hero_json.has("money"):
        _init_team_json.money += _player_hero_json.money
        _player_hero_json.erase("money")

    if _player_hero_json.has("goods"):
        _init_team_json.goods.append_array(_player_hero_json.goods)
        _player_hero_json.erase("goods")


    if _player_hero_json.has("siblings_gender"):
        _init_team_json.team.append(
            {
                "uid": CreateCharacterConstants.get_siblings_uid(_player_hero_json.siblings_gender), 
                "htype": BSSoldierConstants.H_TYPE_ENUM.HERO, 
            }
        )
        _player_hero_json.erase("siblings_gender")


    GlobalSoldierInfo.add_hero(_player_hero_code, _player_hero_json)

    player_data = _init_team_json

func update_player_save_data() -> void :

    _update_save_json(player_data)

    var _player_hero_json: Dictionary = SoldierUtils.get_json_by_uid(CreateCharacterConstants.PLAYER_HERO_CODE)
    var _info_json: = SoldierUtils.get_combat_power_and_price_by_json(_player_hero_json)
    _player_hero_json["combat_power"] = _info_json.combat_power

func update_team_save_data() -> void :
    for _team_data in other_team_data.values():
        _update_save_json(_team_data)

func save_other_team(_team_json: Dictionary) -> void :
    other_team_data[_team_json.uid] = _team_json


func get_save_data() -> Dictionary:
    update_player_save_data()
    update_team_save_data()
    if EconomyMarketBgUtils.has_active_state():
        EconomyMarketBgUtils.compact_state_for_save(economy_data[EconomyMarketBgConstants.DATA_KEY])

    return {
        "system_counter": system_counter, 
        "player_data": player_data, 
        "other_team_data": other_team_data, 
        "formation_config": formation_config, 
        "group_icon_config": group_icon_config, 
        "unit_tree_unlock_data": unit_tree_unlock_data, 
        "battle_data": battle_data, 
        "world_data": GlobalNode.mworld_scene.get_save_data(), 

        "seed_info": seed_info, 
        "achievement_meta_data": achievement_meta_data, 
        "formation_mode_data": formation_mode_data, 
        "busy_hero_uid_list": busy_hero_uid_list, 
        "hide_category_list": hide_category_list, 
        "lord_data": lord_data, 
        "defeated_lord_data": defeated_lord_data, 
        "unpaid_wages": unpaid_wages, 
        "last_wage_date_counter": last_wage_date_counter, 
        "hero_relation_value_data": hero_relation_value_data, 

        "robber_relation_data": robber_relation_data, 
        "player_robber_faction_code": player_robber_faction_code, 

        # MOD: 迁移标志 (持久化, 防止一次性修复重复执行)
        "mod_migration_flags": mod_migration_flags,

        # MOD: 斗奴场战绩
        "mod_duel_host_data": mod_duel_host_data,

        # FIX-B: 弩车任务进度入存档
        "mod_crossbow_quest_data": mod_crossbow_quest_data,

        # 经营支柱: 账本等经营数据
        "economy_data": economy_data,
    }



var cheat_tool_soldier_uid = "regular_soldier_0039"


var cheat_tool_soldier_nop = 10
var chect_tool_is_add_soldier: = false

func load_save_data(_save_json: Dictionary) -> void :
    system_counter = CommonUtils.get_value(_save_json, "system_counter", 0.0)
    system_counter = snapped(system_counter, 0.1)

    player_data = CommonUtils.get_value(_save_json, "player_data", {})
    # 旧版召回时误写到主队数值字段，玩家实际只吃背包食物。迁移一次后移除旧字段。
    if player_data.has("food_stock_value") and player_data.get("goods") is Array:
        FoodUtils.return_squad_rations(player_data.goods, {}, float(player_data.food_stock_value))
        player_data.erase("food_stock_value")
    other_team_data = CommonUtils.get_value(_save_json, "other_team_data", {})



    formation_config = CommonUtils.get_value(_save_json, "formation_config", {})
    group_icon_config = CommonUtils.get_value(_save_json, "group_icon_config", INIT_GROUP_ICON_CONFIG.duplicate(true))
    unit_tree_unlock_data = CommonUtils.get_value(_save_json, "unit_tree_unlock_data", [])
    battle_data = CommonUtils.get_value(_save_json, "battle_data", {})
    init_world_data = CommonUtils.get_value(_save_json, "world_data", {})

    seed_info = CommonUtils.get_value(_save_json, "seed_info", {})
    if _save_json.has("achievement_meta_data"):
        achievement_meta_data = _save_json.achievement_meta_data
    else:
        achievement_meta_data = {}

    formation_mode_data = CommonUtils.get_value(_save_json, "formation_mode_data", {})
    busy_hero_uid_list = CommonUtils.get_value(_save_json, "busy_hero_uid_list", {})
    hide_category_list = CommonUtils.get_value(_save_json, "hide_category_list", [])

    lord_data = CommonUtils.get_value(_save_json, "lord_data", {})
    defeated_lord_data = CommonUtils.get_value(_save_json, "defeated_lord_data", {})
    unpaid_wages = CommonUtils.get_value(_save_json, "unpaid_wages", 0)
    last_wage_date_counter = CommonUtils.get_value(_save_json, "last_wage_date_counter", 0.0)
    last_wage_date_counter = snapped(last_wage_date_counter, 0.1)
    hero_relation_value_data = CommonUtils.get_value(_save_json, "hero_relation_value_data", {})

    # 盗贼阵营数据加载
    robber_relation_data = CommonUtils.get_value(_save_json, "robber_relation_data", {})
    player_robber_faction_code = CommonUtils.get_value(_save_json, "player_robber_faction_code", "")

    # MOD: 加载迁移标志 (用于一次性存档修复, 如清零测试按钮误加的昙好感)
    mod_migration_flags = CommonUtils.get_value(_save_json, "mod_migration_flags", {})

    # MOD: 加载斗奴场战绩
    var _mod_duel_data = CommonUtils.get_value(_save_json, "mod_duel_host_data", {})
    if _mod_duel_data is Dictionary:
        mod_duel_host_data = _mod_duel_data
    else:
        mod_duel_host_data = {}

    # FIX-B: 读档恢复弩车任务进度
    var _mod_crossbow_data = CommonUtils.get_value(_save_json, "mod_crossbow_quest_data", {})
    if _mod_crossbow_data is Dictionary:
        mod_crossbow_quest_data = _mod_crossbow_data
    else:
        mod_crossbow_quest_data = {}

    # 经营支柱: 读档恢复账本等经营数据（老存档没有这个键时是空字典）
    var _economy_data = CommonUtils.get_value(_save_json, "economy_data", {})
    if _economy_data is Dictionary:
        economy_data = _economy_data
    else:
        economy_data = {}



    if GameConfig.TEST_ADD_SOLDIER and not chect_tool_is_add_soldier:
        chect_tool_is_add_soldier = true
        for _index in range(cheat_tool_soldier_nop):
            player_data.team.append(
                {
                    "uid": cheat_tool_soldier_uid
                }
            )


    _repair_save_data()

    # MOD: 加载存档时自动清理重复英雄（只保留等级最高的）
    mod_cleanup_duplicate_heroes()


func change_custom_seed(_seed_key: String) -> void :
    seed_info[_seed_key] += 1

func get_custom_seed(_seed_key: String) -> int:
    if not seed_info.has(_seed_key):
        seed_info[_seed_key] = CommonUtils.random_num(100000)

    return hash(_seed_key + str(seed_info[_seed_key]))


func add_hero(_hero_uid: String) -> void :
    # MOD: 防止重复招募 — 如果英雄已在队伍中，直接返回
    if has_hero_in_team(_hero_uid):
        return
    var _simple_json: = {
        "uid": _hero_uid,
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO
    }
    SoldierUtils.repair_simple_json(_simple_json)
    add_soldier([_simple_json])


    WSLocationData.remove_hero_location(_hero_uid)

    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.HERO_JOIN_TEAM, [_hero_json.name])

# MOD: 检查英雄是否已在玩家队伍中
func has_hero_in_team(_hero_uid: String) -> bool:
    if not player_data.has("team"):
        return false
    for _member in player_data.team:
        if _member is Dictionary and _member.get("uid", "") == _hero_uid:
            return true
        elif _member is String and _member == _hero_uid:
            return true
    return false

# MOD: 强制清理重复英雄 — 对每个英雄uid只保留等级最高的一个
func mod_cleanup_duplicate_heroes() -> void:
    if not player_data.has("team"):
        return
    var _team: Array = player_data.team
    # 记录每个英雄uid出现的索引: uid -> [index1, index2, ...]
    var _hero_indices: Dictionary = {}
    for _i in range(_team.size()):
        var _member = _team[_i]
        # 只处理Dictionary类型的队伍成员
        if not (_member is Dictionary):
            continue
        var _uid: String = _member.get("uid", "")
        if _uid == "":
            continue
        # 只对英雄类型去重，跳过普通士兵
        if _member.get("htype", -1) != BSSoldierConstants.H_TYPE_ENUM.HERO:
            continue
        if not _hero_indices.has(_uid):
            _hero_indices[_uid] = []
        _hero_indices[_uid].append(_i)
    # 找出需要删除的索引
    var _indices_to_remove: Array = []
    for _uid in _hero_indices.keys():
        var _indices: Array = _hero_indices[_uid]
        if _indices.size() <= 1:
            continue
        # 有重复 — 同一uid的英雄共享全局数据，等级一致，保留第一个出现的
        for _i_idx in range(1, _indices.size()):
            _indices_to_remove.append(_indices[_i_idx])
    # 从大到小排序删除，避免索引偏移
    _indices_to_remove.sort()
    _indices_to_remove.reverse()
    for _idx in _indices_to_remove:
        _team.remove_at(_idx)
    if _indices_to_remove.size() > 0:
        print("[MOD] 清理重复英雄: 删除了 ", _indices_to_remove.size(), " 个重复英雄")

# MOD: 一次性迁移 — 清零昙好感
# 测试版误发测试按钮 "加100昙好感", 玩家可借此把好感刷到100
# 方案: 首次加载存档时清零 player<->mod_lord_hero_0001 的好感, 并用 mod_migration_flags 持久化标记
# 正常游玩中获得的好感不受影响 (迁移只执行一次)
func _mod_migrate_reset_chihiro_test_relation() -> void:
    var _flag_key: String = "chihiro_test_relation_reset"
    if mod_migration_flags.get(_flag_key, false):
        return

    var _player_uid: String = CreateCharacterConstants.PLAYER_HERO_CODE
    var _chihiro_uid: String = "mod_lord_hero_0001"

    var _cleared: bool = false

    # 清除 玩家->昙 方向
    if hero_relation_value_data.has(_player_uid) and hero_relation_value_data[_player_uid].has(_chihiro_uid):
        hero_relation_value_data[_player_uid][_chihiro_uid] = {
            "relation_value": 0.0,
            "gratitude_value": 0
        }
        _cleared = true
    # 清除 昙->玩家 方向
    if hero_relation_value_data.has(_chihiro_uid) and hero_relation_value_data[_chihiro_uid].has(_player_uid):
        hero_relation_value_data[_chihiro_uid][_player_uid] = {
            "relation_value": 0.0,
            "gratitude_value": 0
        }
        _cleared = true

    # 置位迁移标志 (无论是否清除了数据都标记为已完成, 避免重复执行)
    mod_migration_flags[_flag_key] = true
    mod_migration_pending_save = true

    if _cleared:
        print("[ModMigration] 昙好感已清零 (一次性迁移, 修复测试按钮误发问题)")


# MOD: 一次性迁移 — 清掉旧存档里残留的不笑队伍
# 旧版击败征伐骑士后不笑会刷新在玩家周围; 现在改为征伐骑士对话获得, 场上不再有她的队伍
func _mod_migrate_remove_legacy_buxiao_team() -> void:
    var _flag_key: String = "buxiao_legacy_team_removed"
    if mod_migration_flags.get(_flag_key, false):
        return

    var _remove_keys: Array = []
    for _team_uid: String in other_team_data.keys():
        var _team_json = other_team_data.get(_team_uid, {})
        if not(_team_json is Dictionary):
            continue
        var _code: String = str(_team_json.get("npc_team_code", ""))
        var _small_type: String = str(_team_json.get("team_small_type", ""))
        var _leader_uid: String = str(_team_json.get("leader_uid", ""))
        if _code == NpcTeamConstants.NPC_TEAM_CODE.BUXIAO \
        or _small_type == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BUXIAO \
        or _leader_uid == "mod_hero_0003":
            _remove_keys.append(_team_uid)

    for _team_uid: String in _remove_keys:
        other_team_data.erase(_team_uid)

    mod_migration_flags[_flag_key] = true
    mod_migration_pending_save = true
    print("[ModMigration] 旧存档“不笑”队伍已清理: ", _remove_keys.size())


func _repair_save_data():

    # 安全修复: 确保player_data是Dictionary, 防止存档损坏导致崩溃
    if not (player_data is Dictionary):
        push_warning("[SaveRepair] player_data不是Dictionary, 使用空字典")
        player_data = {}

    # 安全修复: 确保关键字段存在且类型正确
    if not player_data.has("team") or not (player_data.team is Array):
        player_data["team"] = []
    if not player_data.has("goods") or not (player_data.goods is Array):
        player_data["goods"] = []
    if not player_data.has("morale") or not (player_data.morale is float):
        player_data["morale"] = TeamConfig.DEFAULT_MORALE
    if not player_data.has("money") or not (player_data.money is int):
        player_data["money"] = 0
    if not player_data.has("position") or not (player_data.position is Vector2):
        player_data["position"] = Vector2(1000, 800)
    if not player_data.has("uid") or not (player_data.uid is String):
        player_data["uid"] = "team_" + str(CommonUtils.get_system_timestamp())
    if not player_data.has("team_role"):
        player_data["team_role"] = MWTeamConstants.TEAM_ROLE_ENUM.RONIN
    if not player_data.has("weather"):
        player_data["weather"] = MWorldConstants.WEATHER_TYPE_ENUM.CLEAR

    # 修复异常morale值 (截断FLOAT产生的极小值如8.5e-314)
    if player_data.morale is float and abs(player_data.morale) > 0.0 and abs(player_data.morale) < 1e-200:
        player_data.morale = TeamConfig.DEFAULT_MORALE

    if player_data.morale > TeamConfig.MORALE_MAX:
        player_data.morale = TeamConfig.MORALE_MAX

    # 安全修复: 清理team数组中的无效条目 (非Dictionary、缺少uid的条目)
    var _clean_team: Array = []
    for _simple_json in player_data.team:
        if _simple_json is Dictionary and _simple_json.has("uid"):
            if not _simple_json.has("living_status"):
                SoldierUtils.repair_simple_json(_simple_json)
            _clean_team.append(_simple_json)
        else:
            push_warning("[SaveRepair] 移除无效的team条目: " + str(_simple_json))
    player_data.team = _clean_team

    # 安全修复: 清理goods数组中的无效条目
    var _clean_goods: Array = []
    for _goods_item in player_data.goods:
        if _goods_item is Dictionary and _goods_item.has("item") and _goods_item.has("count"):
            _clean_goods.append(_goods_item)
    player_data.goods = _clean_goods

    # 安全修复: 确保team里至少有玩家英雄
    var _has_player_hero: bool = false
    for _simple_json in player_data.team:
        if _simple_json.get("uid", "") == CreateCharacterConstants.PLAYER_HERO_CODE:
            _has_player_hero = true
            break
    if not _has_player_hero:
        player_data.team.append({
            "uid": CreateCharacterConstants.PLAYER_HERO_CODE,
            "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
            "is_leader": true,
            "is_player": true,
        })

    # 安全修复: system_counter异常值 (0或极小值, 但有大量游戏数据)
    if system_counter < 1.0:
        var _has_progress: bool = not lord_data.is_empty() or player_data.team.size() > 5
        if _has_progress:
            system_counter = 15.0
            if last_wage_date_counter < 1.0:
                last_wage_date_counter = 15.0

    # 安全修复: 经营数据缺字段时补默认值（老存档兼容）
    if not (economy_data is Dictionary):
        economy_data = {}
    if not economy_data.has("version"):
        economy_data["version"] = EconomyConfig.LEDGER_VERSION
    if not (economy_data.get("accum") is Dictionary):
        economy_data["accum"] = {}
    if not (economy_data.get("ledger") is Array):
        economy_data["ledger"] = []

    # 安全修复: other_team_data中无效队伍清理
    var _clean_other_team_keys: Array = []
    for _team_uid: String in other_team_data.keys():
        var _team_json = other_team_data[_team_uid]
        if _team_json is Dictionary and _team_json.has("uid") and _team_json.has("team"):
            if not (_team_json.team is Array):
                _clean_other_team_keys.append(_team_uid)
        else:
            _clean_other_team_keys.append(_team_uid)
    for _bad_key: String in _clean_other_team_keys:
        other_team_data.erase(_bad_key)

    # 安全修复: 确保lord_data条目有效, 防止_handle_lord_disappear_bug崩溃
    # 如果lord_data条目损坏, 领主队伍恢复机制根本无法运行
    var _clean_lord_keys: Array = []
    for _lord_hero_uid: String in lord_data.keys():
        var _lord_dic = lord_data[_lord_hero_uid]
        if not (_lord_dic is Dictionary):
            _clean_lord_keys.append(_lord_hero_uid)
            continue
        if not _lord_dic.has("living_status"):
            _lord_dic["living_status"] = HeroConstants.LORD_DATA_LIVING_STATUS_ENUM.ACTIVE
        if not _lord_dic.has("team_uid"):
            _lord_dic["team_uid"] = ""
    for _bad_key: String in _clean_lord_keys:
        lord_data.erase(_bad_key)

    # 安全修复: 确保defeated_lord_data条目有效, 防止handle_lord_revive崩溃
    var _clean_defeated_keys: Array = []
    for _lord_hero_uid: String in defeated_lord_data.keys():
        var _defeated_dic = defeated_lord_data[_lord_hero_uid]
        if not (_defeated_dic is Dictionary):
            _clean_defeated_keys.append(_lord_hero_uid)
            continue
        if not _defeated_dic.has("revive_location_code"):
            _defeated_dic["revive_location_code"] = ""
        if not _defeated_dic.has("is_revival_allowed"):
            _defeated_dic["is_revival_allowed"] = true
        if not _defeated_dic.has("revive_system_counter"):
            _defeated_dic["revive_system_counter"] = 0.0
        if not _defeated_dic.has("defeated_position"):
            _defeated_dic["defeated_position"] = Vector2.ZERO
        if not _defeated_dic.has("flee_time_counter"):
            _defeated_dic["flee_time_counter"] = system_counter
    for _bad_key: String in _clean_defeated_keys:
        defeated_lord_data.erase(_bad_key)

    _handle_lord_disappear_bug()

    # MOD: 一次性迁移 — 清零测试按钮误加的昙好感 (只执行一次, 之后用flag持久化)
    _mod_migrate_reset_chihiro_test_relation()

    # MOD: 一次性迁移 — 清掉旧存档里残留的不笑队伍 (不笑改为征伐骑士对话获得)
    _mod_migrate_remove_legacy_buxiao_team()


func _handle_lord_disappear_bug() -> void :

    for _lord_hero_uid: String in defeated_lord_data.keys():
        if not SoldierUtils.is_hero_by_uid(_lord_hero_uid):
            defeated_lord_data.erase(_lord_hero_uid)

    fix_lord_disappear_bug_wait_list = []

    for _lord_hero_uid: String in lord_data.keys():
        var _lord_data_dic: Dictionary = lord_data.get(_lord_hero_uid)
        if _lord_data_dic.living_status == HeroConstants.LORD_DATA_LIVING_STATUS_ENUM.ACTIVE:

            if not other_team_data.has(_lord_data_dic.get("team_uid")):




                fix_lord_disappear_bug_wait_list.append(_lord_hero_uid)
            else:

                pass


func _update_save_json(_team_data: Dictionary) -> void :
    # 地图切换、旧档或分队已解散时，保留最后一份数据。
    var _uid := str(_team_data.get("uid", ""))
    if _uid.is_empty():
        return
    var _node = get_team_node(_uid)
    if is_instance_valid(_node) and not _node.is_queued_for_deletion():
        _node.update_save_json()


func delete_goods_count_ge(_count: int) -> void :
    if not player_data.has("goods"):
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.DELETE_GOODS_FAILED_NEED_LOAD_GAME)
        return

    for _index in range(player_data.goods.size() - 1, -1, -1):
        if player_data.goods[_index].count >= _count:
            player_data.goods.remove_at(_index)

    # MOD(第十六轮修复): 这里是就地删 goods、不经过 save_my_goods，重量变了要标脏
    mark_player_team_info_dirty()
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.DELETE_GOODS_SUCCESS)


func capture_enemy(_simple_json_list: Array) -> void :
    var _player_json: = get_player_data()
    if not _player_json.has("capture"):
        _player_json.capture = []

    _player_json.capture.append_array(_simple_json_list)
    # MOD(第十六轮修复): 俘虏数进 TeamInfo（移速/吃粮都读），这里没走 update_capture 的刷新，要标脏
    mark_player_team_info_dirty()


func surrender_enemy(_simple_json_list: Array) -> void :

    var _remaining_troop_capacity_nop: int = get_player_remaining_troop_capacity_nop()
    if _remaining_troop_capacity_nop < _simple_json_list.size():
        GlobalMessageInterface.add_message_exceeded_troop_limit()
        if _remaining_troop_capacity_nop <= 0:
            return

        _simple_json_list = _simple_json_list.slice(0, _remaining_troop_capacity_nop)


    for _simple_json: Dictionary in _simple_json_list:
        _simple_json.living_status = BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE
        _simple_json.hp = 1

    var _player_json: = get_player_data()
    if not _player_json.has("team"):
        _player_json.team = []

    add_soldier(_simple_json_list, TeamConfig.NEW_SURRENDER_MORALE)

func get_capture_count() -> int:
    if not player_data.has("capture"):
        return 0
    else:
        return player_data.capture.size()

func get_capture() -> Array:
    if not player_data.has("capture"):
        return []
    else:
        return player_data.capture


func handle_deleted_capture() -> int:
    var _count: = 0
    if not player_data.has("capture"):
        return _count

    var _simple_json = {}
    for _index in range(player_data.capture.size() - 1, -1, -1):
        _simple_json = player_data.capture[_index]

        if _simple_json.has("is_deleted") and _simple_json.is_deleted:
            player_data.capture.remove_at(_index)
            _count += 1
            continue


        if _simple_json.has("sell_money"):
            player_data.capture.remove_at(_index)
            _count += 1
            continue
    # MOD(第十六轮修复): 真删了俘虏 → 俘虏数进 TeamInfo（移速/吃粮都读），要标脏
    if _count > 0:
        mark_player_team_info_dirty()

    return _count



func handle_prisoner_surrend_invalid():
    if not player_data.has("capture"):
        return

    var _flag = false
    for _simple_json: Dictionary in player_data.capture:
        if _simple_json.has("is_surrend") and _simple_json.is_surrend:
            continue

        if SoldierUtils.is_hero_by_simple_json(_simple_json):
            continue

        var _surrend_prob: = SoldierUtils.get_surrender_prob(
            _simple_json, get_player_team_info().skill_charisma
        ) * BSSoldierConfig.DAILY_SURREND_MULT

        if CommonUtils.prob_true(_surrend_prob):
            _simple_json.is_surrend = true
            _flag = true

    if _flag:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.NEW_SURRENDER)

func handle_prisoner_surrend_and_flee() -> void :
    if not player_data.has("capture"):
        return


    var _surrend_flag = false

    var _flee_soldier_count: = 0

    var _is_anyone_flee: bool = false


    var _player_team_info: TeamInfo = TeamUtils.get_player_team_node().team_info
    var _soldier_flee_prob: float = _compute_soldier_flee_prob(
        _player_team_info.capture_count, _player_team_info.count
    )

    for _simple_json: Dictionary in player_data.capture:
        if SoldierUtils.is_hero_by_simple_json(_simple_json):

            var _capture_reward: Dictionary = SoldierUtils.get_hero_capture_reward(_simple_json.uid)
            if _capture_reward.is_empty():
                _simple_json.is_flee = true
                continue

            _capture_reward.flee_energy -= 1
            if _capture_reward.flee_energy <= 0:

                captured_hero_released_or_flee(_simple_json.uid)
                _simple_json.is_flee = true
                GlobalMessageInterface.add_captured_hero_flee_message(_simple_json.uid)
                if not _is_anyone_flee:
                    _is_anyone_flee = true

            continue


        if CommonUtils.prob_true(_soldier_flee_prob):
            _flee_soldier_count += 1
            _simple_json.is_flee = true
            if not _is_anyone_flee:
                _is_anyone_flee = true
            continue

        if _simple_json.has("is_surrend") and _simple_json.is_surrend:

            continue

        var _surrend_prob: = SoldierUtils.get_surrender_prob(
            _simple_json, get_player_team_info().skill_charisma
        ) * BSSoldierConfig.DAILY_SURREND_MULT

        if CommonUtils.prob_true(_surrend_prob):
            _simple_json.is_surrend = true
            _surrend_flag = true

    if _surrend_flag:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.NEW_SURRENDER)

    if _is_anyone_flee:
        var _flee_removed_count: = 0
        for _index: int in range(player_data.capture.size() - 1, -1, -1):
            var _simple_json: Dictionary = player_data.capture[_index]
            if CommonUtils.get_value(_simple_json, "is_flee", false):
                player_data.capture.remove_at(_index)
                _flee_removed_count += 1

        # MOD(第十六轮修复): 逃跑真删了俘虏 → 俘虏数进 TeamInfo（移速/吃粮都读），要标脏
        if _flee_removed_count > 0:
            mark_player_team_info_dirty()

        if _flee_soldier_count > 0:
            GlobalMessageInterface.add_captured_soldier_flee_message(_flee_soldier_count)


func _compute_soldier_flee_prob(_captured_nop: int, active_soldier_nop: int) -> float:
    return 0.005 * _captured_nop / max(active_soldier_nop, 1)

func get_surrender_count() -> int:
    var _surrender_recruitment_count = 0
    if not player_data.has("capture"):
        return _surrender_recruitment_count

    for _simple_json: Dictionary in player_data.capture:
        if _simple_json.has("is_surrend") and _simple_json.is_surrend:
            _surrender_recruitment_count += 1

    return _surrender_recruitment_count

func update_capture(_simple_json_list: Array) -> void :
    get_player_data().capture = _simple_json_list
    # MOD: 通知队伍节点刷新状态 (capture_count等缓存值需要同步)
    if is_instance_valid(player_team_node):
        player_team_node.refresh_team_info(false)



func update_formation_mode_data(
    _refer_point: Vector2, 
    _group_num_list: Array, 
    _real_point: Vector2, 
    _direction_vector: Vector2 = Vector2.RIGHT
    ) -> void :
    _group_num_list.erase(-1)















    var _data: = {
        "relative_point": _real_point - _refer_point, 
        "direction_vector": _direction_vector, 
    }

    formation_mode_data.erase(_group_num_list)
    formation_mode_data[_group_num_list] = _data










func get_player_node_position() -> Vector2:
    return get_player_team_node().global_position

func save_hide_category_list(_hide_category_list: Array) -> void :
    hide_category_list = _hide_category_list

func get_save_hide_category_list() -> Array:
    return hide_category_list


func get_player_goods() -> Array:
    return WSData.player_data.goods

func save_lord_data(_hero_uid: String, _team_uid: String) -> void :
    if WSData.lord_data.has(_hero_uid):
        WSData.lord_data[_hero_uid].team_uid = _team_uid
        WSData.lord_data[_hero_uid].living_status = HeroConstants.LORD_DATA_LIVING_STATUS_ENUM.ACTIVE
    else:
        WSData.lord_data[_hero_uid] = {
            "team_uid": _team_uid, 
            "living_status": HeroConstants.LORD_DATA_LIVING_STATUS_ENUM.ACTIVE
        }







































func handle_lord_defeated(_lord_hero_uid: String, _defeated_position: Vector2) -> void :
    lord_data.get(_lord_hero_uid).team_uid = ""
    lord_data.get(_lord_hero_uid).living_status = HeroConstants.LORD_DATA_LIVING_STATUS_ENUM.DEFEATED


    var _revive_system_counter: float = 0

    var _is_revival_allowed: = true

    var _hero_captured_data: = {}


    var _hero_uid_list: Array = GlobalNpcTeamData.get_hero_uid_list_by_lord_hero_uid(_lord_hero_uid)
    for _hero_uid_item: String in _hero_uid_list:
        var _is_captured: bool = SoldierUtils.check_is_captured(_hero_uid_item)
        if _is_captured:
            if _is_revival_allowed:
                _is_revival_allowed = false

            _hero_captured_data[_hero_uid_item] = _is_captured


    var _revive_location_code: String = LocationUtils.get_lord_revive_location_code(_lord_hero_uid, _defeated_position)

    if StringUtils.is_not_empty(_revive_location_code):
        _revive_system_counter = get_system_counter()\
+ int(LocationUtils.get_travel_counter_to_target(_defeated_position, _revive_location_code))\
+ 5
    else:

        pass


    defeated_lord_data[_lord_hero_uid] = {

        "revive_system_counter": _revive_system_counter, 

        "revive_location_code": _revive_location_code, 


        "defeated_position": _defeated_position, 

        "is_revival_allowed": _is_revival_allowed, 

        "hero_captured_data": _hero_captured_data, 

        "flee_time_counter": get_system_counter(), 
    }

    # MOD: 成就追踪 — 领主击杀计数
    AchievementMetaDataUtils.plus_lord_kill_count(1)

    # MOD: 吾乃吕布 — 检查击败的领主是否属于玩家曾加入的势力
    var _lu_bu_country = AchievementMetaDataUtils.get_lu_bu_joined_country()
    if _lu_bu_country != "" and AchievementMetaDataUtils.get_lu_bu_left_country():
        var _lord_country = SoldierUtils.get_belong_country_by_hero_uid(_lord_hero_uid)
        if _lord_country == _lu_bu_country:
            var _ach_data = achievement_meta_data
            if not _ach_data.has("ach_unlocked"):
                _ach_data["ach_unlocked"] = {}
            if not _ach_data["ach_unlocked"].has("lu_bu"):
                _ach_data["ach_unlocked"]["lu_bu"] = true





















func handle_lord_revive() -> void :
    var _revive_success_hero_uid_list: = []
    for _hero_uid: String in defeated_lord_data.keys():
        var _defeated_lord_data_value: Dictionary = defeated_lord_data.get(_hero_uid)
        var _revive_location_code: String = _defeated_lord_data_value.revive_location_code

        if not CommonUtils.get_value(_defeated_lord_data_value, "is_revival_allowed", true):

            continue

        if StringUtils.is_empty(_revive_location_code):

            _defeated_lord_data_value.is_revival_allowed = false
            continue

        if _defeated_lord_data_value.revive_system_counter > get_system_counter():

            continue


        var _location_country_code: String = LocationUtils.get_belong_country(_revive_location_code)
        var _hero_belong_country_code: String = SoldierUtils.get_belong_country_by_hero_uid(_hero_uid)
        if _location_country_code == _hero_belong_country_code:
            pass
        else:

            _revive_location_code = LocationUtils.get_lord_revive_location_code(_hero_uid, _defeated_lord_data_value.defeated_position)
            if StringUtils.is_empty(_revive_location_code):

                _defeated_lord_data_value.is_revival_allowed = false
                continue

            _defeated_lord_data_value.revive_location_code = _revive_location_code


            defeated_lord_data.revive_system_counter = _defeated_lord_data_value.flee_time_counter\
+ int(LocationUtils.get_travel_counter_to_target(_defeated_lord_data_value.defeated_position, _revive_location_code))\
+ 5


            return

        var _team_json: Dictionary = TeamUtils.generate_revive_lord_team_json(
            _hero_uid, _revive_location_code
        )
        # 性能(第十一轮): 复活建队改走排队(每帧一支), 只改执行时机。
        # 复活判定/复活日期/复活地点/队伍数据都在本帧算好, 与原来一致。
        GlobalNode.mworld_scene.queue_create_lord_team(_team_json)

        _revive_success_hero_uid_list.append(_hero_uid)

    for _hero_uid: String in _revive_success_hero_uid_list:
        defeated_lord_data.erase(_hero_uid)

func get_player_combat_power() -> int:
    return get_player_team_node().get_combat_power()

func get_player_combat_power_hp_ratio() -> int:
    return get_player_team_node().get_combat_power_hp_ratio()


func plus_player_reputation_value(_plus_reputation_value: float) -> void :



    # 经营支柱: 老存档和新开局英雄可能没有 reputation_value，先补 0 再加，否则这里会报脚本错误
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    _player_hero_json["reputation_value"] = CommonUtils.get_value(_player_hero_json, "reputation_value", 0) + _plus_reputation_value

    # MOD(第十六轮修复): 声望进 TeamInfo.nop_limit（人数上限），改了要标脏
    mark_player_team_info_dirty()

    if _plus_reputation_value > 1:

        GlobalMessageInterface.add_plus_reputation_value_message(
            _plus_reputation_value, 
        )

func get_player_active_nop() -> int:
    return get_player_team_node().get_count()

func get_player_reputation_value_int() -> int:
    # 经营支柱: 缺字段时按 0 读，老存档不报错
    return int(CommonUtils.get_value(SoldierUtils.get_player_hero_json(), "reputation_value", 0))

func get_player_nop() -> int:
    return get_player_team_node().get_nop()

func get_player_nop_limit() -> int:
    return get_player_team_node().get_nop_limit()


func get_player_remaining_troop_capacity_nop() -> int:
    var _player_team_node: MWTeam = get_player_team_node()
    return _player_team_node.get_nop_limit() - _player_team_node.get_nop()


func player_join_kingdom(_country_code: String) -> void :
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()

    _player_hero_json.belong_country = _country_code
    get_player_team_node().update_belong_country(_country_code)


    SoldierUtils.unlock_country_elite_unit_tree(_country_code)

    GlobalMessageInterface.add_message_join_kingdom(_country_code)
    GlobalMessageInterface.add_important_message(ImportantMessageData.MESSAGE_TYPE_ENUM.JOIN_KINGDOM)

    # MOD: 吾乃吕布 — 记录加入的势力
    AchievementMetaDataUtils.set_lu_bu_joined_country(_country_code)
    AchievementMetaDataUtils.set_lu_bu_left_country(false)

func handle_player_leave_country() -> void :
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()


    GlobalMessageInterface.add_leave_country_message(_player_hero_json.belong_country)


    SoldierUtils.lock_country_elite_unit_tree(_player_hero_json.belong_country)


    player_return_fief_to_kingdom(_player_hero_json.belong_country)


    CountryUtils.record_player_leave_country_counter(_player_hero_json.belong_country)

    var _new_belong_country: = WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION

    _player_hero_json.belong_country = _new_belong_country
    get_player_team_node().update_belong_country(_new_belong_country)

    # MOD: 吾乃吕布 — 记录退出势力
    AchievementMetaDataUtils.set_lu_bu_left_country(true)


func player_get_fief(_fief_code: String) -> void :
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    if not _player_hero_json.has("fief_info"):
        _player_hero_json.fief_info = []

    _player_hero_json.fief_info.append(_fief_code)
    LocationUtils.update_owner_uid(_fief_code, SoldierUtils.get_player_hero_uid())

    GlobalMessageInterface.add_message_get_fief(_fief_code)


    LocationUtils.reset_pending_income(_fief_code)


    LocationUtils.refresh_banner_config([_fief_code])
    GlobalLocationData.refresh_location_tag(_fief_code)



func player_return_fief_to_kingdom(_target_country_code: String) -> void :
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    if not _player_hero_json.has("fief_info"):
        _player_hero_json.fief_info = []

    var _target_king_uid: String = CountryUtils.get_king_uid_by_country_code(_target_country_code)

    # MOD: 区分国王赐予的封地和玩家攻占的村庄
    # 攻占的村庄belong_country为PLAYER_FACTION，不归还给国王
    var _returned_fiefs: Array = []
    var _kept_fiefs: Array = []

    for _fief_code: String in _player_hero_json.fief_info:
        var _fief_country: String = LocationUtils.get_belong_country(_fief_code)
        if _fief_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
            # 攻占的村庄：保留给玩家
            _kept_fiefs.append(_fief_code)
        else:
            # 国王赐予的封地：归还给国王
            LocationUtils.reset_pending_income(_fief_code)
            LocationUtils.update_owner_uid(_fief_code, _target_king_uid)
            GlobalLocationData.refresh_location_tag(_fief_code)
            _returned_fiefs.append(_fief_code)

    if not _returned_fiefs.is_empty():
        LocationUtils.refresh_banner_config(_returned_fiefs)

    # 保留攻占的村庄，清空归还的封地
    _player_hero_json.fief_info = _kept_fiefs


    GlobalMessageInterface.add_message_player_return_fief()


func unlock_unit_tree(_unit_tree_code: String, _need_refresh_unit_tree_upgrade_data: = true) -> void :
    if unit_tree_unlock_data.has(_unit_tree_code):
        return

    unit_tree_unlock_data.append(_unit_tree_code)

    if _need_refresh_unit_tree_upgrade_data:
        UnitTreeConstants.handle_unit_tree_upgrade_data()

func lock_unit_tree(_unit_tree_code: String, _need_refresh_unit_tree_upgrade_data: = true) -> void :
    if not unit_tree_unlock_data.has(_unit_tree_code):
        return

    unit_tree_unlock_data.erase(_unit_tree_code)

    if _need_refresh_unit_tree_upgrade_data:
        UnitTreeConstants.handle_unit_tree_upgrade_data()


func refresh_wages() -> void :
    refresh_field_wages()
    refresh_all_garrison_wages()


func refresh_field_wages() -> void :
    # 经营支柱 M6: 临时兵的军饷不按普通士兵算（他们按合同付费，见 EconomyHireUtils）
    wages_info_interval.field_wages = TeamUtils.get_wages_by_simple_json_list(
        EconomyHireUtils.filter_non_temp_soldiers(get_player_team_simple_json_list()), TeamConfig.WAGES_INTERVAL_DAYS
    )

func get_field_wages_interval() -> float:
    var _total: float = wages_info_interval.field_wages
    # 分团系统：任命分队的士兵也需要付军饷
    if not team_node_info.is_empty():
        for _uid in team_node_info:
            var _node = team_node_info[_uid]
            if is_instance_valid(_node) and _node is MWTeam:
                if _node.json.get("appointed_leader_uid", "") != "":
                    if not _node.is_queued_for_deletion():
                        _total += TeamUtils.get_wages_by_simple_json_list(
                            _node.json.team, TeamConfig.WAGES_INTERVAL_DAYS
                        )
    # 经营支柱 M6: 临时雇佣兵的费用随军饷一起结算（按合同实时算，人死了就不再算）
    _total += EconomyHireUtils.get_temp_wages_interval()
    return _total

func get_garrison_wages_interval() -> int:
    var _garrison_wages_interval: = 0.0
    for _item_wages_interval: int in wages_info_interval.garrison_wages.values():
        _garrison_wages_interval += _item_wages_interval

    return _garrison_wages_interval

func get_total_wages_interval() -> int:
    return int(get_field_wages_interval() + get_garrison_wages_interval())


func refresh_all_garrison_wages() -> void :

    var location_code_list: Array = SoldierUtils.get_player_fief_code_list()
    for _location_code: String in location_code_list:
        refresh_garrison_wages_interval_by_location_code(_location_code)


    var _specal_location_code_list: Array = LocationUtils.get_location_code_list_by_type(
        LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION
    )

    for _location_code: String in _specal_location_code_list:
        refresh_garrison_wages_interval_by_location_code(_location_code)

func refresh_garrison_wages_interval_by_location_code(_location_code: String) -> void :
    var _simple_json_list: Array = LocationUtils.get_barracks_team_info(_location_code)
    wages_info_interval.garrison_wages[_location_code] = int(TeamUtils.get_wages_by_simple_json_list(_simple_json_list, TeamConfig.WAGES_INTERVAL_DAYS) * TeamConfig.WAGES_GARRISON_FIELD)

func get_unpaid_wages() -> int:
    return unpaid_wages


func maybe_pay_wage() -> void :
    if int(system_counter) % TeamConfig.WAGES_INTERVAL_DAYS != 0:
        return

    if system_counter - last_wage_date_counter < TeamConfig.WAGES_INTERVAL_DAYS:
        return

    last_wage_date_counter = system_counter
    var _pay_value: int = int(get_total_wages_interval() + get_unpaid_wages())
    if _pay_value <= 0:
        return


    if WSData.get_player_money() < _pay_value:
        unpaid_wages = _pay_value - WSData.get_player_money()
        _pay_value = WSData.get_player_money()
    else:
        unpaid_wages = 0

    WSData.update_money( - _pay_value)
    GlobalMessageInterface.add_message_pay_wage(_pay_value, unpaid_wages)

func get_player_team_uid() -> String:
    return get_player_team_node().get_uid()



func plus_hero_relation_value(
    _origin_hero_uid: String, 
    _target_hero_uid: String, 
    _relation_value_plus: float, 


    _need_update_gratitude_value_if_plus_value_is_positive: bool, 
    _relation_value_interval: Array = [-100, 100], 
    _need_send_message: = true, 

    exclude_hero_uid_list: = []
) -> void :
    if exclude_hero_uid_list.has(_target_hero_uid):
        return

    if _relation_value_plus == 0:
        return

    if _target_hero_uid == _origin_hero_uid:
        return

    if _relation_value_plus > 15.0:
        _relation_value_plus = 15.0

    if not hero_relation_value_data.has(_origin_hero_uid):
        hero_relation_value_data[_origin_hero_uid] = {}

    if not hero_relation_value_data[_origin_hero_uid].has(_target_hero_uid):
        hero_relation_value_data[_origin_hero_uid][_target_hero_uid] = {
            "relation_value": 0.0, 
            "gratitude_value": 0
        }

    if not hero_relation_value_data.has(_target_hero_uid):
        hero_relation_value_data[_target_hero_uid] = {}

    if not hero_relation_value_data[_target_hero_uid].has(_origin_hero_uid):
        hero_relation_value_data[_target_hero_uid][_origin_hero_uid] = {
            "relation_value": 0.0, 
            "gratitude_value": 0
        }


    var _origin_target_relation_value: float = get_hero_relation_value(_origin_hero_uid, _target_hero_uid)


    if _origin_target_relation_value > _relation_value_interval[1] and _relation_value_plus > 0:
        return


    if _origin_target_relation_value < _relation_value_interval[0] and _relation_value_plus < 0:
        return


    var _real_relation_value_plus: float = ComputeUtils.compute_real_location_relation_value_plus(
        _origin_target_relation_value, _relation_value_plus
    )

    var _pre_relation_value_int: int = int(hero_relation_value_data[_origin_hero_uid][_target_hero_uid].relation_value)
    hero_relation_value_data[_origin_hero_uid][_target_hero_uid].relation_value += _real_relation_value_plus
    hero_relation_value_data[_origin_hero_uid][_target_hero_uid].relation_value = SoldierUtils.clamp_relation_value(
        hero_relation_value_data[_origin_hero_uid][_target_hero_uid].relation_value, _relation_value_interval
    )

    if _need_send_message:
        var _current_relation_value_int: int = int(hero_relation_value_data[_origin_hero_uid][_target_hero_uid].relation_value)
        if _current_relation_value_int - _pre_relation_value_int != 0:
            GlobalMessageInterface.add_hero_relation_value_change_message(
                _target_hero_uid, _pre_relation_value_int, _current_relation_value_int
            )

    if _need_update_gratitude_value_if_plus_value_is_positive and _relation_value_plus > 0:
        hero_relation_value_data[_origin_hero_uid][_target_hero_uid].gratitude_value += _relation_value_plus
    elif _relation_value_plus < 0:

        hero_relation_value_data[_origin_hero_uid][_target_hero_uid].gratitude_value += _relation_value_plus * 0.3
        if hero_relation_value_data[_origin_hero_uid][_target_hero_uid].gratitude_value < 0:
            hero_relation_value_data[_origin_hero_uid][_target_hero_uid].gratitude_value = 0


    hero_relation_value_data[_target_hero_uid][_origin_hero_uid].relation_value = \
hero_relation_value_data[_origin_hero_uid][_target_hero_uid].relation_value

func get_hero_relation_value(_origin_hero_uid: String, target_hero_uid: String) -> float:
    if _origin_hero_uid == target_hero_uid:
        return 100.0

    if not hero_relation_value_data.has(_origin_hero_uid):
        return 0.0

    if not hero_relation_value_data[_origin_hero_uid].has(target_hero_uid):
        return 0.0

    return hero_relation_value_data[_origin_hero_uid][target_hero_uid].relation_value

func plus_player_morality_value(_plus_morality_value: float) -> void :
    var _pre_morality_value: float = SoldierUtils.get_player_morality_value()
    var _real_plus_morality_value: float = ComputeUtils.compute_real_location_relation_value_plus(
        _pre_morality_value, _plus_morality_value
    )

    var _current_morality_value: float = SoldierUtils.get_player_hero_json().morality_value + _real_plus_morality_value
    _current_morality_value = SoldierUtils.clamp_relation_value(_current_morality_value, [-100, 100])
    SoldierUtils.get_player_hero_json().morality_value = _current_morality_value

    if int(_current_morality_value) != int(_pre_morality_value):
        GlobalMessageInterface.add_player_morality_value_change_message(
            int(_pre_morality_value), int(_current_morality_value)
        )



func captured_hero_released_or_flee(_hero_uid: String) -> void :
    var _hero_json: Dictionary = SoldierUtils.get_hero_json(_hero_uid)

    SoldierUtils.handle_hero_is_captured_by_json(_hero_json, false)

    var _team_code_data: Dictionary = GlobalNpcTeamData.get_hero_uid_rel_team_code_data(_hero_uid)
    var _team_data: Dictionary = {}

    if _team_code_data.is_lord:
        _team_data = defeated_lord_data.get(_team_code_data.team_code)
        _team_data.hero_captured_data[_hero_uid] = false

        var _is_all_released: = true

        for _is_captured: bool in _team_data.hero_captured_data.values():
            if _is_captured:
                _is_all_released = false
                break

        if _is_all_released and not _team_data.is_revival_allowed:
            _team_data.is_revival_allowed = true


            _team_data.defeated_position = TeamUtils.get_player_team_node().global_position
            _team_data.flee_time_counter = get_system_counter()
            if StringUtils.is_not_empty(_team_data.revive_location_code):
                _team_data.revive_system_counter = get_system_counter()\
+ int(LocationUtils.get_travel_counter_to_target(_team_data.defeated_position, _team_data.revive_location_code))\
+ 5
    else:
        _team_data = GlobalNpcTeamData.spawn_trigger_power_value_data.get(_team_code_data.team_code)
        _team_data.hero_captured_data[_hero_uid] = false

        var _is_all_released: = true

        for _is_captured: bool in _team_data.hero_captured_data.values():
            if _is_captured:
                _is_all_released = false
                break

        if _is_all_released and not _team_data.is_revival_allowed:
            _team_data.is_revival_allowed = true

# 盗贼阵营系统

# 保存盗贼关系值
func save_robber_relation(_robber_code: String, _relation_value: float) -> void:
    if not robber_relation_data.has(_robber_code):
        robber_relation_data[_robber_code] = {
            "relation_value": 0.0,
            "is_joined": false
        }
    robber_relation_data[_robber_code].relation_value = _relation_value

# 获取盗贼关系值
func get_robber_relation(_robber_code: String) -> float:
    if robber_relation_data.has(_robber_code):
        return robber_relation_data[_robber_code].relation_value
    return 0.0

# 设置盗贼已加入
func set_robber_joined(_robber_code: String) -> void:
    if not robber_relation_data.has(_robber_code):
        robber_relation_data[_robber_code] = {
            "relation_value": 0.0,
            "is_joined": false
        }
    robber_relation_data[_robber_code].is_joined = true

# 检查盗贼是否已加入
func is_robber_joined(_robber_code: String) -> bool:
    if robber_relation_data.has(_robber_code):
        return robber_relation_data[_robber_code].is_joined
    return false

# 获取玩家加入的盗贼阵营代码
func get_player_robber_faction_code() -> String:
    return player_robber_faction_code

# 玩家加入盗贼阵营（同时设置BLACK_FANG国家以兼容现有系统）
func player_join_robber_faction(_robber_code: String) -> void:
    player_robber_faction_code = _robber_code
    set_robber_joined(_robber_code)

    var _player_team_node: MWTeam = get_player_team_node()
    if _player_team_node != null:
        _player_team_node.update_belong_robber_faction(true)
        _player_team_node.update_belong_country(WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG)

    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    _player_hero_json.belong_country = WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG

    GlobalMessageInterface.add_message_join_robber_faction(_robber_code)

# 玩家离开盗贼阵营
func player_leave_robber_faction() -> void:
    if player_robber_faction_code != "":
        if robber_relation_data.has(player_robber_faction_code):
            robber_relation_data[player_robber_faction_code].is_joined = false

        player_robber_faction_code = ""

        var _player_team_node: MWTeam = get_player_team_node()
        if _player_team_node != null:
            _player_team_node.update_belong_robber_faction(false)
            _player_team_node.update_belong_country(WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION)

        var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()
        _player_hero_json.belong_country = WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION

        GlobalMessageInterface.add_message_leave_robber_faction()
