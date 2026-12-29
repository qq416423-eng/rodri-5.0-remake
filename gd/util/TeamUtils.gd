# 正在坠机的修改

class_name TeamUtils extends Node

const MW_TEAM_PLAYER_NODE = preload("res://tscn/game/soldier/MWTeamPlayer.tscn")
const MW_TEAM_VILLAGER_NODE = preload("res://tscn/game/soldier/MWTeamVillager.tscn")
const MW_TEAM_ROBBER_NODE = preload("res://tscn/game/soldier/MWTeamRobber.tscn")
const MW_TEAM_MERCHANT_CONVOY_NODE = preload("res://tscn/game/soldier/MWTeamMerchantConvoy.tscn")
const MW_TEAM_LORD_NODE = preload("res://tscn/game/soldier/MWTeamLord.tscn")
const MW_TEAM_ROBBER_BOSS_NODE = preload("res://tscn/game/soldier/MWTeamRobberBoss.tscn")
const MERCHANT_CONVOY_ICON_PIC = preload("res://resource/icon/teamRoleTypeIcon/merchant_convoy.png")
const ROBBER_ICON_PIC = preload("res://resource/icon/teamRoleTypeIcon/robber.png")
const RONIN_ICON_PIC = preload("res://resource/icon/teamRoleTypeIcon/ronin.png")
const VILLAGER_ICON_PIC = preload("res://resource/icon/teamRoleTypeIcon/villager.png")
const LORD_ICON_PIC = preload("res://resource/icon/teamRoleTypeIcon/lord.png")

const B_APTITUDE_FIELD_LIST: = [
    "b_aptitude_base_strength", "b_aptitude_base_agile", "b_aptitude_base_physical", 
    "b_aptitude_base_intelligence", "b_aptitude_attr_point"
]

static func get_leader_simple_json(_team: Array):
    for _team_item_json in _team:
        if CommonUtils.get_value(_team_item_json, "is_leader", false):
            return _team_item_json

    return _team[0]

static func generate_team_json(_team_role: int, _team_list: Array, _origin_position: Vector2):
    var _result = {
        "team_role": _team_role, 
        "position": _origin_position, 

        "behavior_data": _generate_behavior_data(_team_role, _origin_position), 
        "money": 0, 
        "goods": [], 
        "team": _team_list, 
    }


    TeamUtils.repair_mw_team_json(_result)

    return _result


static func generate_villager_team_json(
    _resource_json: Dictionary, _origin_position: Vector2, 
    _origin_location_code: String, _target_location_code: String, 

    _ethnicity: String, 
    _location_name: String, 
) -> Dictionary:
    var _team_type: String = WSCountryData.ETHNICITY_CONFIG.get(_ethnicity).team_type
    var _team_type_config: Dictionary = MWTeamConstants.TEAM_SMALL_TYPE_CONFIG.get(_team_type)
    var _soldier_code_list: Array = _team_type_config.soldier_list
    var _team: = []
    for _index in range(_resource_json.population_total / LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO):
        _team.append(
            {
                "uid": ArrayUtils.random_ele(_soldier_code_list), 
                "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER, 
            }
        )

    var _result = {
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, 
        "team_small_type": _team_type, 
        "position": _origin_position, 
        "money": MWTeamConstants.get_random_money(_team_type_config, _team.size()), 
        "resource_json": _resource_json, 

        "self_location_resource": {
            "value": _resource_json.excess_goods, 
            "location_code": _origin_location_code
        }, 
        "market_sightings": DialogueCustomUtils.observe_market(_origin_location_code),
        "origin_location_code": _origin_location_code,
        "target_location_code": _target_location_code, 
        "goods": [], 
        "team": _team, 
        "team_name": _location_name + "村民", 
        "current_food_morale": MWTeamConstants.get_npc_random_morale(_team_type_config), 
        "food_stock_value": MWTeamConstants.get_npc_random_food_stock_value(_team_type_config, _team.size()), 

        "belong_country": LocationUtils.get_belong_country(_origin_location_code), 
    }






    return _result


static func generate_merchant_convoy_team_json(
    _resource_json: Dictionary, _origin_position: Vector2, 
    _origin_location_code: String, _target_location_code: String, 
    _location_name: String, 
) -> Dictionary:
    var _team_small_type: = MWTeamConstants.TEAM_SMALL_TYPE_ENUM.MERCHANT_CONVOY

    if ["MWCity0007", "MWCity0008"].has(_origin_location_code):
        _team_small_type = MWTeamConstants.TEAM_SMALL_TYPE_ENUM.DESERT_CARAVAN

    var _nop = CommonUtils.random_num2(25, 80)
    var _config: Dictionary = MWTeamConstants.TEAM_SMALL_TYPE_CONFIG.get(_team_small_type)
    var _soldier_code_list: Array = _config.soldier_list
    var _prob_list: = [1, 0.65, 0.35]

    var _team: = generate_team_json_list(_nop, _prob_list, _soldier_code_list, true)

    var _result = {
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY, 
        "team_small_type": _team_small_type, 
        "position": _origin_position, 
        "money": MWTeamConstants.get_random_money(_config, _nop), 
        "resource_json": _resource_json, 

        "self_location_resource": {
            "value": _resource_json.excess_goods, 
            "location_code": _origin_location_code
        }, 
        "market_sightings": DialogueCustomUtils.observe_market(_origin_location_code),
        "origin_location_code": _origin_location_code,
        "target_location_code": _target_location_code, 

        "exchange_treasure": [














        ], 
        "goods": [], 
        "team": _team, 
        "team_name": _location_name + "商队", 
        "current_food_morale": MWTeamConstants.get_npc_random_morale(_config), 

        "food_stock_value": MWTeamConstants.get_npc_random_food_stock_value(_config, _nop), 
        "belong_country": LocationUtils.get_belong_country(_origin_location_code), 
    }






    return _result

static func generate_villain_boss_team_json(_npc_team_code: String, _position: Vector2) -> Dictionary:
    var _villain_boss_config: = NpcTeamConfig.get_villain_boss_config(_npc_team_code)




    # 正在坠机的修改 - 帝国联盟军使用固定370人
    var _leader_uid: String = CommonUtils.get_value(_villain_boss_config, "leader_uid", "")
    var _is_imperial_union: bool = _villain_boss_config.team_small_type == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.IMPERIAL_UNION_ARMY

    # 正在坠机的修改 - 修女NPC只有她自己，无士兵
    var _is_neutral_nun: bool = _villain_boss_config.team_small_type == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.NEUTRAL_NUN

    # MOD: 斗奴主只有她自己，无士兵(中立主持人)
    var _is_slave_duel_host: bool = _villain_boss_config.team_small_type == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.SLAVE_DUEL_HOST

    # MOD: 不笑只有她自己，无士兵(可招募中立单人)
    var _is_buxiao: bool = _villain_boss_config.team_small_type == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BUXIAO

    # 正在坠机的修改 - 征伐骑士BOSS固定200人(99骑士+100步兵+1英雄)
    var _is_conquest_knight: bool = _npc_team_code == NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT

    var _team_data: Array
    if _is_imperial_union:
        # 正在坠机的修改 - 帝国联盟军固定430人，允许生成英雄领袖
        _team_data = TeamUtils.generate_team_json_list_by_team_config(
            _villain_boss_config.team_config, 
            430, 
            true, 
            true
        )
    elif _is_neutral_nun:
        # 正在坠机的修改 - 修女NPC只有她自己，无士兵
        _team_data = TeamUtils.generate_team_json_list_by_team_config(
            _villain_boss_config.team_config, 
            0, 
            true, 
            true
        )
    elif _is_slave_duel_host:
        # MOD: 斗奴主只有她自己，无士兵
        _team_data = TeamUtils.generate_team_json_list_by_team_config(
            _villain_boss_config.team_config, 
            0, 
            true, 
            true
        )
    elif _is_buxiao:
        # MOD: 不笑只有她自己，无士兵
        _team_data = TeamUtils.generate_team_json_list_by_team_config(
            _villain_boss_config.team_config, 
            0, 
            true, 
            true
        )
    elif _is_conquest_knight:
        # 正在坠机的修改 - 征伐骑士: 1英雄 + 99教廷高级骑士 + 100教廷高级步兵
        _team_data = [
            {"uid": "mod_boss_conquest_knight", "htype": BSSoldierConstants.H_TYPE_ENUM.HERO}
        ]
        for _i in range(99):
            _team_data.append({"uid": "regular_soldier_0053", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
        for _i in range(100):
            _team_data.append({"uid": "regular_soldier_0054", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    elif _leader_uid == "":
        _team_data = TeamUtils.generate_team_json_list_by_team_config(
            _villain_boss_config.team_config, 
            280, 
            true, 
            false
        )
    else:
        var _leader_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_leader_uid)
        _team_data = TeamUtils.generate_team_json_list_by_team_config(
            _villain_boss_config.team_config, 
            SoldierUtils.get_random_nop_by_army_size_level(_leader_json.army_size_level) * 1.65
        )
    var _team_json: Dictionary = TeamUtils.generate_team_json(
        _villain_boss_config.team_role, _team_data, _position
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100
    _team_json.team_small_type = _villain_boss_config.team_small_type
    _team_json.money = _team_data.size() * 50
    _team_json.npc_team_code = _npc_team_code

    # 正在坠机的修改 - 保存leader_uid到json，使关系判定和碰撞免疫检查能正确识别
    if _leader_uid != "":
        _team_json.leader_uid = _leader_uid

    # 正在坠机的修改 - 保存原始刷新点,用于传送回刷新点限制
    _team_json.behavior_data.spawn_origin_position = _position

    # 正在坠机的修改 - 写入belong_country使boss与国家关系正确生效
    # BUG FIX: 改用安全取值 — 配置缺失该键时点访问会中止整个函数返回空字典,
    # 导致NPC刷新失败; 空字符串=无国家(中立), 与NONE语义一致
    _team_json.belong_country = CommonUtils.get_value(_villain_boss_config, "belong_country", "")

    # 正在坠机的修改 - 帝国联盟军使用固定队伍名
    if _is_imperial_union:
        var _small_type_config: Dictionary = MWTeamConstants.TEAM_SMALL_TYPE_CONFIG.get(_villain_boss_config.team_small_type)
        _team_json.team_name = CommonUtils.get_value(_small_type_config, "team_name", "帝国联盟军")
    elif _is_neutral_nun:
        # 正在坠机的修改 - 修女队伍名
        _team_json.team_name = "多明尼卡教·褐斯修女"
    elif _is_slave_duel_host:
        # MOD: 斗奴主队伍名
        _team_json.team_name = "斗奴主·薇拉"
    elif _is_buxiao:
        # MOD: 不笑队伍名
        _team_json.team_name = "不笑"
    elif _is_conquest_knight:
        # 正在坠机的修改 - 征伐骑士队伍名
        _team_json.team_name = "黑月教廷·征伐骑士"
    elif _leader_uid == "":
        var _small_type_config: Dictionary = MWTeamConstants.TEAM_SMALL_TYPE_CONFIG.get(_villain_boss_config.team_small_type)
        _team_json.team_name = CommonUtils.get_value(_small_type_config, "team_name", "帝国联盟军")
    else:
        var _hero_json: = SoldierUtils.get_json_by_hero_uid(_leader_uid)
        _team_json.team_name = SoldierUtils.get_nickname(_hero_json)

    return _team_json

static func generate_lord_team_json(
    _hero_uid: String, _need_generate_soldier: = true
) -> Dictionary:
    var _lord_config: Dictionary = LordConfig.LORD_CONFIG.get(_hero_uid)

    var _hero_json: = SoldierUtils.get_json_by_hero_uid(_hero_uid)

    # 正在坠机的修改 - 支持自定义出生坐标
    var _birth_position: Vector2
    if _lord_config.has("custom_spawn_position"):
        _birth_position = _lord_config.custom_spawn_position
    else:
        _birth_position = _get_lord_birth_position_by_hero_json(_hero_json)

    # 正在坠机的修改 - 支持固定兵力上限
    var _nop: int
    if _lord_config.has("fixed_max_troop"):
        _nop = _lord_config.fixed_max_troop if _need_generate_soldier else 0
    else:
        _nop = SoldierUtils.get_random_nop_by_army_size_level(_hero_json.army_size_level) *2 if _need_generate_soldier else 0

    var _team_data: Array = TeamUtils.generate_team_json_list_by_team_config(
        _lord_config.team_config, 
        _nop
    )
    var _team_json: Dictionary = TeamUtils.generate_team_json(
        MWTeamConstants.TEAM_ROLE_ENUM.LORD, _team_data, _birth_position
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100

    _team_json.money = CommonUtils.random_num2(160, 240) * 50
    _team_json.leader_uid = _hero_uid
    _team_json.belong_country = _hero_json.belong_country





    return _team_json

static func generate_revive_lord_team_json(_hero_uid: String, _location_code: String) -> Dictionary:
    var _team_json: Dictionary = generate_lord_team_json(_hero_uid, false)
    _team_json.position = GlobalLocationData.get_location_point(_location_code)

    _team_json.status_machine_data = {
        "status": MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.LOCATION_STAY
    }
    _team_json.decision_ai = HeroConstants.LORD_DECISION_AI_TYPE_ENUM.REPLENISH_TROOPS
    _team_json.is_in_location = true
    _team_json.in_location_code = _location_code
    # 经营支柱 第一阶段 1B：试点领主复出从真实领地金库/粮仓拨款，不再凭空刷随机开局资金
    if EconomyMarketPilot1BUtils.is_eligible_1c_lord(_hero_uid) and EconomyMarketBgUtils.has_active_state():
        EconomyMarketPilot1BUtils.apply_pilot_lord_revive_budget(
            WSData.economy_data[EconomyMarketBgConstants.DATA_KEY], _hero_uid, _team_json
        )
    return _team_json




static func get_rel_node_list(_my_team_node, other_team_node_list, _team_rel_type_enum):
    var _result = []
    for _node in other_team_node_list:
        if CommonUtils.is_null(_node):
            continue
        if _node.is_appointed_squad() and not _node.available_for_squad_battle(_my_team_node):
            continue
        var _rel_value = get_team_rel_value(_my_team_node, _node)
        match _team_rel_type_enum:
            MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE:
                if _rel_value < 0:
                    _result.append(_node)
            MWTeamConstants.TEAM_REL_TYPE_ENUM.NEUTRAL:
                if _rel_value == 0:
                    _result.append(_node)
            MWTeamConstants.TEAM_REL_TYPE_ENUM.ALLIED:
                if _rel_value > 0:
                    _result.append(_node)

    return _result

static func get_team_rel_type_enum(_team_node1: MWTeam, _team_node2: MWTeam) -> MWTeamConstants.TEAM_REL_TYPE_ENUM:












    var _rel_value: = TeamUtils.get_team_rel_value(_team_node1, _team_node2)
    return get_rel_type_enum_by_rel_value(_rel_value)

static func get_rel_type_enum_by_rel_value(_rel_value: int) -> MWTeamConstants.TEAM_REL_TYPE_ENUM:
    if _rel_value > 0:
        return MWTeamConstants.TEAM_REL_TYPE_ENUM.ALLIED
    elif _rel_value < 0:
        return MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE
    else:
        return MWTeamConstants.TEAM_REL_TYPE_ENUM.NEUTRAL

static func get_role_is_danger(_origin_node: MWTeam, _other_node: MWTeam) -> bool:
    var _temp_info: Dictionary = MWTeamConstants.TEAM_ROLE_REL_INFO.get(

        _origin_node.get_team_role()
    )
    if _temp_info.has(

        _other_node.get_team_role()
    ):
        return CommonUtils.get_value(

            _temp_info.get(_other_node.get_team_role()), 
            "is_danger", true
        )

    return false


static func get_team_rel_value(_mw_team_node1: MWTeam, _mw_team_node2: MWTeam) -> int:
    var _rel_value: = 0

    # 分团系统：如果队伍是已任命的分队，将其视为玩家队伍来计算关系
    if _mw_team_node1.json.get("appointed_leader_uid", "") != "":
        var _player_node = WSData.get_player_team_node()
        if _player_node != null:
            _mw_team_node1 = _player_node
    if _mw_team_node2.json.get("appointed_leader_uid", "") != "":
        var _player_node = WSData.get_player_team_node()
        if _player_node != null:
            _mw_team_node2 = _player_node

    # 正在坠机的修改 - 修女队伍对所有队伍保持中立(通过leader_uid判断)
    if _mw_team_node1.get_leader_uid() == "minor_hero_0012":
        return 0
    if _mw_team_node2.get_leader_uid() == "minor_hero_0012":
        return 0

    # MOD: 斗奴主对所有队伍保持中立(奴隶对决主持人不参与任何阵营冲突)
    if _mw_team_node1.get_leader_uid() == "mod_slave_duel_host":
        return 0
    if _mw_team_node2.get_leader_uid() == "mod_slave_duel_host":
        return 0

    # MOD: 不笑对所有队伍保持中立(可招募中立单人, 其他队伍不会攻击她)
    if _mw_team_node1.get_leader_uid() == "mod_hero_0003":
        return 0
    if _mw_team_node2.get_leader_uid() == "mod_hero_0003":
        return 0

    # MOD: 黑月教廷(征伐骑士)对所有队伍完全中立
    # 需求: 征伐骑士不追击任何敌人(包括玩家), 也不会被任何队伍攻击。
    # 原来对所有非同阵营队伍返回 -100(敌对): 领主 AI 会把玩家当 hostile 目标追击,
    # 追上后把碰撞转交给玩家队伍 → 反复弹出对话, 玩家被围住走不掉。
    # 想开战仍可通过碰撞对话里的「应战」(join_battle 直接把双方放到对立两侧, 不看关系值)。
    var _node1_is_black_moon: bool = _mw_team_node1.get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BLACK_MOON_PAPACY
    var _node2_is_black_moon: bool = _mw_team_node2.get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BLACK_MOON_PAPACY
    if _node1_is_black_moon or _node2_is_black_moon:
        return 0

    # 盗贼阵营关系判断（belong_robber_faction系统）
    var _node1_robber_faction: bool = _mw_team_node1.get_belong_robber_faction()
    var _node2_robber_faction: bool = _mw_team_node2.get_belong_robber_faction()

    # 如果双方都加入了盗贼阵营，友好
    if _node1_robber_faction and _node2_robber_faction:
        return 100

    # 如果玩家加入了盗贼阵营，检查目标是否为已加入的盗贼Boss
    if _node1_robber_faction and _mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
        var _npc_team_code: String = _mw_team_node2.get_npc_team_code()
        if NpcTeamConfig.VILLAIN_BOSS_CONFIG.keys().has(_npc_team_code):
            if WSData.get_player_robber_faction_code() == _npc_team_code:
                return 100
            if WSData.is_robber_joined(_npc_team_code):
                return 100

    if _node2_robber_faction and _mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
        var _npc_team_code: String = _mw_team_node1.get_npc_team_code()
        if NpcTeamConfig.VILLAIN_BOSS_CONFIG.keys().has(_npc_team_code):
            if WSData.get_player_robber_faction_code() == _npc_team_code:
                return 100
            if WSData.is_robber_joined(_npc_team_code):
                return 100

    # 如果玩家加入了盗贼阵营，对所有王国势力敌对
    # 但排除玩家自己占领的村庄(PLAYER_FACTION)，不能打自己村庄的村民
    if _node1_robber_faction and _mw_team_node2.get_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.NONE:
        if _mw_team_node2.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
            return 100
        if _mw_team_node2.get_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return -100

    if _node2_robber_faction and _mw_team_node1.get_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.NONE:
        if _mw_team_node1.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
            return 100
        if _mw_team_node1.get_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return -100

    # 正在坠机的修改 - 帝国联盟军关系覆盖
    # 如果任一队伍的team_small_type是IMPERIAL_UNION_ARMY，使用IMPERIAL_UNION的关系表
    var _node1_is_imperial_union: bool = _mw_team_node1.get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.IMPERIAL_UNION_ARMY
    var _node2_is_imperial_union: bool = _mw_team_node2.get_team_small_type() == MWTeamConstants.TEAM_SMALL_TYPE_ENUM.IMPERIAL_UNION_ARMY

    if _node1_is_imperial_union and _node2_is_imperial_union:
        return 100

    if _node1_is_imperial_union:
        var _imperial_rel_info = MWTeamConstants.TEAM_ROLE_REL_INFO.get(MWTeamConstants.TEAM_ROLE_ENUM.IMPERIAL_UNION)
        if _imperial_rel_info != null and _imperial_rel_info.has(_mw_team_node2.get_team_role()):
            return _imperial_rel_info.get(_mw_team_node2.get_team_role()).rel
        # 帝国联盟军对玩家敌对
        if _mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.RONIN:
            return -100
        return 0

    if _node2_is_imperial_union:
        var _imperial_rel_info = MWTeamConstants.TEAM_ROLE_REL_INFO.get(MWTeamConstants.TEAM_ROLE_ENUM.IMPERIAL_UNION)
        if _imperial_rel_info != null and _imperial_rel_info.has(_mw_team_node1.get_team_role()):
            return _imperial_rel_info.get(_mw_team_node1.get_team_role()).rel
        # 玩家对帝国联盟军敌对
        if _mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.RONIN:
            return -100
        return 0


    if _mw_team_node1.get_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.NONE\
and _mw_team_node2.get_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.NONE:

        if _mw_team_node1.get_belong_country() == _mw_team_node2.get_belong_country():
            return 100

        return GlobalCountryData.get_country_rel_value_by_country_code(
            _mw_team_node1.get_belong_country(), _mw_team_node2.get_belong_country()
        )




    # 强寇阵营修改：玩家加入强寇后与盗贼势力为盟友
    if _mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.RONIN and \
_mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
        if _mw_team_node1.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return 100
    if _mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.RONIN and \
_mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
        if _mw_team_node2.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return 100

    # 强寇阵营修改：玩家加入强寇后与强寇领主(Boss)为盟友
    if _mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.RONIN and \
_mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.LORD:
        if _mw_team_node1.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG and \
_mw_team_node2.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return 100
    if _mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.RONIN and \
_mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.LORD:
        if _mw_team_node2.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG and \
_mw_team_node1.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return 100

    # 强寇阵营修改：强寇领主（盗贼boss）与普通盗贼为盟友，防止boss打自己人
    if _mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.LORD and \
_mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
        if _mw_team_node1.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return 100
    if _mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.LORD and \
_mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
        if _mw_team_node2.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return 100


    if _mw_team_node1.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER and \
_mw_team_node2.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
        if _mw_team_node1.get_team_small_type() == _mw_team_node2.get_team_small_type():
            return 100
        else:
            return 0





    if MWTeamConstants.TEAM_ROLE_REL_INFO.has(_mw_team_node1.get_team_role()):
        var _temp_info = MWTeamConstants.TEAM_ROLE_REL_INFO.get(_mw_team_node1.get_team_role())
        if _temp_info.has(_mw_team_node2.get_team_role()):
            _rel_value = _temp_info.get(_mw_team_node2.get_team_role()).rel

    return _rel_value


static func generate_patrol_positon(
    _origin_position: Vector2, 
    _patrol_origin_position: Vector2, 
    _patrol_radius, 
    _move_distance_interval, 
    _should_reset_to_center_out_of_range,
    _patrol_step: int = 0
) -> Vector2:
    # 超出巡逻半径，先回到原点再随机选点
    if _origin_position.distance_to(_patrol_origin_position) > _patrol_radius:
        return _patrol_origin_position

    # 在巡逻半径内随机选一个点，大步直接走过去
    var _random_angle: float = randf() * TAU
    var _random_dist: float = _patrol_radius * sqrt(randf())  # sqrt 保证面积均匀分布
    var _offset: Vector2 = Vector2(cos(_random_angle), sin(_random_angle)) * _random_dist

    return _patrol_origin_position + _offset














static func get_mw_team_node(_team_json: Dictionary) -> Resource:
    match _team_json.team_role:
        MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER:
            return MW_TEAM_VILLAGER_NODE
        MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
            var _npc_team_code = CommonUtils.get_value(_team_json, "npc_team_code", "")
            if NpcTeamConfig.VILLAIN_BOSS_CONFIG.keys().has(_npc_team_code):
                return MW_TEAM_ROBBER_BOSS_NODE

            return MW_TEAM_ROBBER_NODE
        MWTeamConstants.TEAM_ROLE_ENUM.RONIN:
            return MW_TEAM_PLAYER_NODE
        MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY:
            return MW_TEAM_MERCHANT_CONVOY_NODE
        MWTeamConstants.TEAM_ROLE_ENUM.LORD:
            return MW_TEAM_LORD_NODE

    return MW_TEAM_ROBBER_NODE




static func is_power_than(_origin_node: MWTeam, _node: MWTeam, _plus_ratio: = 1.2):

    return _origin_node.get_combat_power() * _plus_ratio > _node.get_combat_power()


static func get_flee_target_position(_origin_node: MWTeam, _danger_node_list: Array):
    var _fear_team_overall_vector = Vector2.ZERO

    for _node in _danger_node_list:
        _fear_team_overall_vector += _node.global_position - _origin_node.global_position

    return _origin_node.global_position + ( - _fear_team_overall_vector.normalized() * 200)


static func list_living_soldier_json(_simple_json_list: Array):






    return list_simple_json_by_living_status(_simple_json_list, [BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE])


static func list_living_and_injured_soldier_json(_simple_json_list: Array, _keep_hero = false):
    return list_simple_json_by_living_status(
        _simple_json_list, 
        [
            BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE, 
            BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY
        ], 
        _keep_hero
    )


static func list_simple_json_by_living_status(
    _simple_json_list: Array, 
    _living_status_list: Array, 
    _keep_hero: = false
) -> Array:
    var _result = []
    for _item_json in _simple_json_list:
        if _keep_hero and SoldierUtils.is_hero2(_item_json):
            _result.append(_item_json)
            continue

        if _living_status_list.has(_item_json.living_status):
            _result.append(_item_json)

    return _result

static func list_living_and_not_busy_simple_json(_simple_json_list: Array) -> Array:
    var _result: = []
    for _simple_json: Dictionary in _simple_json_list:
        if SoldierUtils.hero_is_busy_by_simple_json(_simple_json):
            continue

        if _simple_json.living_status != BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
            continue

        _result.append(_simple_json)

    return _result


static func get_battle_team_type_opposite(_battle_team_type_enum: String) -> String:
    match _battle_team_type_enum:
        MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1:
            return MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2
        MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2:
            return MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1

    return ""




static func join_battle(_node1: MWTeam, _node2: MWTeam) -> String:
    # 仅限制分队在大地图上直接交战，玩家对话和援军另有规则。
    if CommonUtils.is_null(_node1) or CommonUtils.is_null(_node2) or _node1 == _node2:
        return ""
    if not _node1.is_player and not _node2.is_player and (_node1.is_appointed_squad() or _node2.is_appointed_squad()):
        if _node1.global_position.distance_squared_to(_node2.global_position) >= MWTeam.TEAM_CONTACT_DISTANCE_SQ:
            return ""
        if not _node1.available_for_squad_battle() or not _node2.available_for_squad_battle(_node1):
            return ""
    var _battle_id = _node1.get_current_battle_id()
    if StringUtils.is_not_empty(_battle_id)\
and WSData.has_battle_id(_battle_id)\
and _node1.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:


        _node2.join_battle(_battle_id)
        return _battle_id

    _battle_id = _node2.get_current_battle_id()
    if StringUtils.is_not_empty(_battle_id)\
and WSData.has_battle_id(_battle_id)\
and _node2.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:


        _node1.join_battle(_battle_id)
        return _battle_id


    _battle_id = WSData.create_battle()
    _node1.join_battle(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1)
    _node2.join_battle(_battle_id, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2)
    if _node2.is_appointed_squad() and not _node1.is_player:
        EconomySelfCaravanUtils.begin_encounter(_node2, _node1, _battle_id)
    return _battle_id

static func join_battle_by_player_allied_hostile_team_node_list(
    _battle_id: String, 
    _player_allied_team_node_list: Array, 
    _player_hostile_team_node_list: Array
) -> void :
    var _player_allied_team_type = ""
    var _battle_data: Dictionary = WSData.get_battle_data(_battle_id)
    for _team_uid: String in _battle_data.get(MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1):
        if _team_uid == WSData.get_player_team_uid():
            _player_allied_team_type = MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1

    if StringUtils.is_empty(_player_allied_team_type):
        for _team_uid: String in _battle_data.get(MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2):
            if _team_uid == WSData.get_player_team_uid():
                _player_allied_team_type = MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2

    if StringUtils.is_empty(_player_allied_team_type):
        return

    var _player_hostile_team_type: = TeamUtils.get_battle_team_type_opposite(_player_allied_team_type)

    var _all_team_uid_list: Array = []
    _all_team_uid_list.append_array(_battle_data.get(MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1))
    _all_team_uid_list.append_array(_battle_data.get(MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2))

    for _team_node: MWTeam in _player_allied_team_node_list:
        if _all_team_uid_list.has(_team_node.get_uid()):
            continue

        _battle_data.get(_player_allied_team_type).append(_team_node.get_uid())

    for _team_node: MWTeam in _player_hostile_team_node_list:
        if _all_team_uid_list.has(_team_node.get_uid()):
            continue

        _battle_data.get(_player_hostile_team_type).append(_team_node.get_uid())

static func get_simple_json_list(_team_node_list: Array):
    var _result = []
    if ArrayUtils.is_empty(_team_node_list):
        return _result

    for _team_node: MWTeam in _team_node_list:
        _result.append_array(_team_node.json.team)




        for _simple_json: Dictionary in _team_node.json.team:
            if SoldierUtils.is_leader_by_simple_json(_simple_json):
                _simple_json.team_small_type = _team_node.get_team_small_type()

    return _result;


static func get_combat_power_total(
    _node_list: Array, 
    _consider_hp_ratio: = false
) -> int:
    var _combat_power_total = 0
    for _node: MWTeam in _node_list:
        if not _consider_hp_ratio:
            _combat_power_total += _node.get_combat_power()
        else:
            _combat_power_total += _node.get_combat_power_hp_ratio()

    return _combat_power_total



static func team_add_exp_old(_team_json: Array, _exp: int, _injured_allow = true):
    if _exp <= 0:
        return

    var _handle_nop: = _team_json.size()
    for _simple_json: Dictionary in _team_json:
        if _simple_json.htype == BSSoldierConstants.H_TYPE_ENUM.HERO and SoldierUtils.hero_is_busy(_simple_json.uid):
            _handle_nop -= 1

    if _handle_nop <= 0:
        return
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ACQUIRE_EXP, [_exp])
    var _pre_exp = _exp / _handle_nop

    for _simple_json: Dictionary in _team_json:
        match _simple_json.htype:
            BSSoldierConstants.H_TYPE_ENUM.HERO:

                if SoldierUtils.hero_is_busy(_simple_json.uid):
                    continue


                SoldierUtils.practise_add_exp(_simple_json, _pre_exp)

                var _hero_json = SoldierUtils.get_json2(_simple_json)


                if _hero_json.level >= BSSoldierConfig.HERO_LEVEL_MAX:
                    continue

                # 正在坠机的修改 - 停止升级技能升满后等级上限变为100
                if _hero_json.level >= 100:
                    var _player_team = WSData.get_player_team_simple_json_list()
                    var _stopped: bool = false
                    for _pj in _player_team:
                        if _pj.htype == BSSoldierConstants.H_TYPE_ENUM.HERO:
                            var _ph = SoldierUtils.get_json2(_pj)
                            if CommonUtils.get_value(_ph, "skill_stop_leveling", 0) >= 1:
                                _stopped = true
                                break
                    if _stopped:
                        continue

                _hero_json.exp += _pre_exp


                var _upgrade_exp = SoldierUtils.get_upgrade_need_exp_by_level(_hero_json.level)

                while _hero_json.exp >= _upgrade_exp:

                    _hero_json.exp -= _upgrade_exp


                    _handle_hero_upgrade_points(_hero_json)

                    _upgrade_exp = SoldierUtils.get_upgrade_need_exp_by_level(_hero_json.level)

                    GlobalMessageInterface.add_hero_upgrade_message(_hero_json.name, _hero_json.level)

            BSSoldierConstants.H_TYPE_ENUM.SOLDIER:
                if not _simple_json.has("exp"):
                    _simple_json["exp"] = 0

                _simple_json.exp += _pre_exp




# F4：队伍里有没有「停止升级」技能已经升满的英雄（skill_stop_leveling >= 1）。
# 判据和原来循环里那段逐字一致：扫 WSData 的玩家队伍，只看英雄。
# team_add_exp 一次调用里结果不会变，所以只查一次就够，不用每个满级英雄扫一遍。
static func _has_hero_stop_leveling() -> bool:
    var _player_team = WSData.get_player_team_simple_json_list()
    for _pj in _player_team:
        if _pj.htype == BSSoldierConstants.H_TYPE_ENUM.HERO:
            var _ph = SoldierUtils.get_json2(_pj)
            if CommonUtils.get_value(_ph, "skill_stop_leveling", 0) >= 1:
                return true

    return false


static func team_add_exp(
    _team_json: Array, 
    _exp: int, 
    _need_message: = true
) -> bool:
    # MOD(第十六轮修复): 返回值 = 这次有没有英雄升级。
    # 升级只改 hp_max、不改当前 hp，队伍信息必须重算；两个训练调用方靠这个返回值
    # 决定要不要 mark_team_info_dirty()。不能无条件标脏，否则大队伍训练期每 tick 全量重算。
    var _any_upgraded: bool = false

    if _exp <= 0:
        return false

    var _handle_nop: = _team_json.size()
    for _simple_json: Dictionary in _team_json:
        if _simple_json.htype == BSSoldierConstants.H_TYPE_ENUM.HERO and SoldierUtils.hero_is_busy(_simple_json.uid):
            _handle_nop -= 1

    if _handle_nop <= 0:
        return false
    if _need_message:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ACQUIRE_EXP, [_exp])
    var _pre_exp = _exp / _handle_nop

    # F4：满级英雄的「队伍里有没有停止升级英雄」检查，整个函数只查一次（null = 还没查过）
    var _hero_stopped_cache = null

    var _group_soldier_simple_json_dic = {}

    for _simple_json: Dictionary in _team_json:
        match _simple_json.htype:
            BSSoldierConstants.H_TYPE_ENUM.HERO:

                if SoldierUtils.hero_is_busy(_simple_json.uid):
                    continue


                SoldierUtils.practise_add_exp(_simple_json, _pre_exp)

                var _hero_json = SoldierUtils.get_json2(_simple_json)


                if _hero_json.level >= BSSoldierConfig.HERO_LEVEL_MAX:
                    continue

                # 正在坠机的修改 - 停止升级技能升满后等级上限变为100
                if _hero_json.level >= 100:
                    # F4：这段原来在循环里，每个满级英雄都重扫一遍全队。
                    # skill_stop_leveling 在整个 team_add_exp 期间不会变（唯一写入点是
                    # SoldierUtils 学技能那条路径，这里不会走到），所以扫一次缓存起来就够。
                    # 缓存是本函数内的局部变量，不跨帧、不跨调用。
                    if _hero_stopped_cache == null:
                        _hero_stopped_cache = _has_hero_stop_leveling()
                    if _hero_stopped_cache:
                        continue

                _hero_json.exp += _pre_exp

                var _upgrade_exp = SoldierUtils.get_upgrade_need_exp_by_level(_hero_json.level)

                while _hero_json.exp >= _upgrade_exp:

                    _hero_json.exp -= _upgrade_exp


                    _handle_hero_upgrade_points(_hero_json)
                    _any_upgraded = true

                    _upgrade_exp = SoldierUtils.get_upgrade_need_exp_by_level(_hero_json.level)

                    GlobalMessageInterface.add_hero_upgrade_message(_hero_json.name, _hero_json.level)

            BSSoldierConstants.H_TYPE_ENUM.SOLDIER:

                if not _group_soldier_simple_json_dic.has(_simple_json.uid):
                    _group_soldier_simple_json_dic[_simple_json.uid] = [
                        _simple_json
                    ]
                else:
                    _group_soldier_simple_json_dic[_simple_json.uid].append(_simple_json)


    for _soldier_uid: String in _group_soldier_simple_json_dic.keys():
        var _upgrade_exp: int = SoldierUtils.get_upgrade_need_exp(_soldier_uid)
        if _upgrade_exp == 0:

            continue

        var _simple_json_list: Array = _group_soldier_simple_json_dic.get(_soldier_uid)
        var _total_get_exp: int = _simple_json_list.size() * _pre_exp

        for _simple_json: Dictionary in _simple_json_list:
            var _exp_to_level_up: int = _upgrade_exp - _simple_json.exp
            if _exp_to_level_up <= 0:
                continue

            if _total_get_exp >= _exp_to_level_up:
                _simple_json.exp += _exp_to_level_up
                _total_get_exp -= _exp_to_level_up
            else:
                _simple_json.exp += _total_get_exp
                _total_get_exp = 0

            if _total_get_exp <= 0:
                break

    return _any_upgraded


static func _handle_hero_upgrade_points(_hero_json: Dictionary) -> void :

    if _hero_json.level >= BSSoldierConfig.HERO_LEVEL_MAX:
        return

    # 正在坠机的修改 - 停止升级技能升满后等级上限变为100
    if _hero_json.level >= 100:
        var _player_team = WSData.get_player_team_simple_json_list()
        var _stopped3: bool = false
        for _pj in _player_team:
            if _pj.htype == BSSoldierConstants.H_TYPE_ENUM.HERO:
                var _ph = SoldierUtils.get_json2(_pj)
                if CommonUtils.get_value(_ph, "skill_stop_leveling", 0) >= 1:
                    _stopped3 = true
                    break
        if _stopped3:
            return

    if CommonUtils.get_value(_hero_json, "is_player", false):
        _hero_json.attr_point += BSSoldierConfig.HERO_UPGRADE_ACQUIRE_ATTR_POINT
    else:
        for _field: String in B_APTITUDE_FIELD_LIST:
            var _plus_points: int = SoldierUtils.get_plus_points_by_b_aptitude(
                CommonUtils.get_value(_hero_json, _field, 100), _hero_json.level
            )
            var _real_field = _field.replace("b_aptitude_", "")
            if not _hero_json.has(_real_field):
                _hero_json[_real_field] = 0

            _hero_json[_real_field] += _plus_points

    _hero_json.level += 1


static func get_team_info(_simple_json_list: Array) -> Dictionary:

    var _nop = 0

    var _hurt_nop = 0


    var _hp: = 0
    var _hp_max: = 0
    var _leader_name: = ""



    var _cavalry_count: = 0

    var _infantry_count: = 0

    var _cavalry_remote_count: = 0

    var _cavalry_melee_count: = 0

    var _infantry_remote_count: = 0

    var _infantry_melee_count: = 0
    var _cavalry_count_include_injury: = 0
    var _infantry_count_include_injury: = 0


    var _combat_power: = 0.0

    var _combat_power_hp_ratio: = 0.0


    var _team_atk: = 0.0
    var _hp_percent: = 0
    var _soldier_simple_info_list: = []


    var _arms_small_type_enum = null
    var _hp_item: = 0
    var _hp_max_item: = 0
    var _combat_power_item: = 0
    var _soldier_simple_info_dic: = {}


    var _leader_simple_json: Dictionary = {}
    if ArrayUtils.is_not_empty(_simple_json_list):



        for _simple_json: Dictionary in _simple_json_list:
            if CommonUtils.get_value(_simple_json, "is_leader", false):
                _leader_simple_json = _simple_json


            if SoldierUtils.hero_is_busy_by_simple_json(_simple_json):
                continue

            var _unit_json = SoldierUtils.get_unit_for_stats(_simple_json)
            _arms_small_type_enum = SoldierUtils.get_arms_small_type_enum_by_json(_unit_json)

            match _simple_json.living_status:
                BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:

                    # F1+F2: 上限只算一次再交给 get_hp_by_simple_json2（原来 get_hp_by_simple_json
                    # 内部会再算一遍上限）；完整数据 _unit_json 在循环开头已构建，直接传进去复用。
                    _hp_max_item = SoldierUtils.get_hp_max_by_simple_json(_simple_json, _unit_json)
                    _hp_item = SoldierUtils.get_hp_by_simple_json2(_simple_json, _hp_max_item)

                    _nop += 1
                    _hp += _hp_item
                    _hp_max += _hp_max_item

                    _combat_power_item = SoldierUtils.get_combat_power_by_json(_unit_json)

                    _combat_power_hp_ratio += _combat_power_item * _hp_item * 1.0 / _hp_max_item
                    _combat_power += _combat_power_item

                    _team_atk += _combat_power_item


                    match _arms_small_type_enum:
                        BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.CAVALRY_REMOTE:
                            _cavalry_count += 1
                            _cavalry_remote_count += 1
                            _cavalry_count_include_injury += 1
                        BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.CAVALRY_MELEE:
                            _cavalry_count += 1
                            _cavalry_melee_count += 1
                            _cavalry_count_include_injury += 1
                        BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.INFANTRY_REMOTE:
                            _infantry_count += 1
                            _infantry_remote_count += 1
                            _infantry_count_include_injury += 1
                        BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.INFANTRY_MELEE:
                            _infantry_count += 1
                            _infantry_melee_count += 1
                            _infantry_count_include_injury += 1

                    if _soldier_simple_info_dic.has(_unit_json.uid):
                        _soldier_simple_info_dic.get(_unit_json.uid).nop += 1
                    else:
                        # BUGFIX-A: bug18-name默认值
                        var _bugfix_a_name: String = CommonUtils.get_value(_unit_json, "name", "")
                        if not StringUtils.is_not_empty(_bugfix_a_name):
                            _bugfix_a_name = CommonUtils.get_value(SoldierUtils.get_json_by_uid(CommonUtils.get_value(_unit_json, "uid", "")), "name", "")
                        if not StringUtils.is_not_empty(_bugfix_a_name):
                            _bugfix_a_name = "未知兵种"
                        _soldier_simple_info_dic[_unit_json.uid] = {
                            "uid": _unit_json.uid, 
                            "htype": _unit_json.htype, 
                            "star": CommonUtils.get_value(_unit_json, "star", -1), 
                            "nop": 1, 
                            "name": _bugfix_a_name, 
                            "is_leader": CommonUtils.get_value(_unit_json, "is_leader", false), 
                        }

                BSSoldierConstants.LIVING_STATUS_ENUM.SERIOUS_INJURY:
                    _hurt_nop += 1
                    var _hurt_hp_max: int = SoldierUtils.get_hp_max_by_simple_json(_simple_json, _unit_json)
                    _hp += SoldierUtils.get_hp_by_simple_json2(_simple_json, _hurt_hp_max)
                    _hp_max += _hurt_hp_max

                    match _arms_small_type_enum:
                        BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.CAVALRY_REMOTE:
                            _cavalry_count_include_injury += 1
                        BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.CAVALRY_MELEE:
                            _cavalry_count_include_injury += 1
                        BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.INFANTRY_REMOTE:
                            _infantry_count_include_injury += 1
                        BSSoldierConstants.ARMS_SMALL_TYPE_ENUM.INFANTRY_MELEE:
                            _infantry_count_include_injury += 1

        if _hp_max > 0:
            _hp_percent = int(_hp * 100 / _hp_max)





        _soldier_simple_info_list = _soldier_simple_info_dic.values()
        _soldier_simple_info_list.sort_custom(SortUtils.soldier_simple_info_sort)

        if _leader_simple_json.is_empty():
            _leader_simple_json = _simple_json_list[0]

    var _leader_json = {}
    if not _leader_simple_json.is_empty():
        _leader_json = SoldierUtils.get_json2(_leader_simple_json)

    if _leader_json.size() > 0:
        _leader_name = SoldierUtils.get_nickname(_leader_json)

    return {
        "hp_percent": _hp_percent, 
        "nop": _nop, 
        "hurt_nop": _hurt_nop, 
        "leader_name": _leader_name, 

        "leader_json": _leader_json, 
        "cavalry_nop": _cavalry_count, 
        "infantry_nop": _infantry_count, 
        "combat_power": int(_combat_power), 
        "combat_power_hp_ratio": int(_combat_power_hp_ratio), 
        "team_atk": int(_team_atk * MWConfig.NPC_ATTACK_COMBAT_POWER_RATIO), 
        "cavalry_remote_count": _cavalry_remote_count, 
        "cavalry_melee_count": _cavalry_melee_count, 
        "infantry_remote_count": _infantry_remote_count, 
        "infantry_melee_count": _infantry_melee_count, 
        "soldier_simple_info_list": _soldier_simple_info_list, 

        "cavalry_count_include_injury": _cavalry_count_include_injury, 
        "infantry_count_include_injury": _infantry_count_include_injury, 
    }

static func repair_mw_team_json(_mw_team_json: Dictionary):
    repair_simple_json(_mw_team_json.team)




    if not _mw_team_json.has("food_consume_type"):

        _mw_team_json.food_consume_type = FoodConstants.FOOD_CONSUME_TYPE_ENUM.FRUGALNESS

    if not _mw_team_json.has("additional_location_resource"):
        _mw_team_json.additional_location_resource = {}
    if not _mw_team_json.has("self_location_resource"):
        _mw_team_json.self_location_resource = {}
    if not _mw_team_json.has("resource_json"):
        _mw_team_json.resource_json = {}
    if not _mw_team_json.has("money"):
        _mw_team_json.money = 0
    if not _mw_team_json.has("goods"):
        _mw_team_json.goods = []
    if not _mw_team_json.has("current_battle_id"):
        _mw_team_json.current_battle_id = ""
    if not _mw_team_json.has("battle_team_type_enum"):
        _mw_team_json.battle_team_type_enum = ""


    GoodsUtils.repair_data(_mw_team_json.goods)


    if [
        MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY
    ].has(_mw_team_json.team_role)\
and not _mw_team_json.has("belong_country"):
        _mw_team_json.belong_country = LocationUtils.get_belong_country(str(_mw_team_json.get("origin_location_code", "")))

static func repair_simple_json(_simple_json_list: Array, _need_set_leader: = true):
    if ArrayUtils.is_empty(_simple_json_list):
        return

    if _need_set_leader:
        var _has_leader: = false
        for _simple_json: Dictionary in _simple_json_list:
            if CommonUtils.get_value(_simple_json, "is_leader", false):
                _has_leader = true
                break

        if not _has_leader:
            _simple_json_list[0].is_leader = true

    for _simple_json in _simple_json_list:
        SoldierUtils.repair_simple_json(_simple_json)







static func list_hero_simple_json(_simple_json_list: Array):
    var _result: Array = []
    for _simple_json in _simple_json_list:
        if SoldierUtils.is_hero2(_simple_json):
            _result.append(_simple_json)

    return _result

static func list_hero_json(_simple_json_list: Array) -> Array:
    var _result: Array = []
    for _simple_json in _simple_json_list:
        if SoldierUtils.is_hero2(_simple_json):
            _result.append(
                SoldierUtils.get_json2(_simple_json)
            )

    return _result

static func list_active_hero_json(_simple_json_list: Array) -> Array:
    var _result: Array = []
    for _simple_json in _simple_json_list:
        if SoldierUtils.is_hero2(_simple_json)\
and not SoldierUtils.hero_is_busy(_simple_json.uid)\
and SoldierUtils.is_living_by_json(_simple_json):
            _result.append(
                SoldierUtils.get_json2(_simple_json)
            )

    return _result

static func list_active_hero_prop(
    _simple_json_list: Array, 

    _exclude_injured: = true
) -> Array:
    var _result: Array = []
    for _simple_json in _simple_json_list:
        if SoldierUtils.is_hero2(_simple_json)\
and not SoldierUtils.hero_is_busy(_simple_json.uid)\
and (
                SoldierUtils.is_living_by_json(_simple_json)
                or not _exclude_injured
            ):
            _result.append(
                SoldierUtils.get_bs_soldier_prop(_simple_json)
            )

    return _result


static func get_team_skill_level(_hero_json_list: Array, _skill_field: String) -> int:
    var _skill_level_list: Array[int] = []
    for _hero_json in _hero_json_list:
        if _hero_json.has(_skill_field):
            _skill_level_list.append(_hero_json[_skill_field])
        else:
            _skill_level_list.append(0)


    _skill_level_list.sort()

    var _result_level: = 0.0

    for _factor in MWConfig.TEAM_SKILL_LEVEL_COMPUTE_FACTOR:
        if ArrayUtils.is_empty(_skill_level_list):
            break

        _result_level += (_skill_level_list.pop_back() * _factor)

    return int(_result_level)


static func get_team_skill_level_by_prop_list(_hero_prop_list: Array, _skill_field: String, _custom_weights: Array = []) -> int:
    var _skill_level_list: Array[int] = []
    for _hero_prop: BSSoldierProp in _hero_prop_list:
        _skill_level_list.append(_hero_prop.get_skill_level(_skill_field))


    _skill_level_list.sort()

    var _result_level: = 0.0

    # MOD: 支持自定义权重（英雄分配系统）
    var _factors: Array = MWConfig.TEAM_SKILL_LEVEL_COMPUTE_FACTOR
    if _custom_weights.size() > 0:
        _factors = _custom_weights

    for _factor in _factors:
        if ArrayUtils.is_empty(_skill_level_list):
            break

        _result_level += (_skill_level_list.pop_back() * _factor)

    return int(_result_level)


static func get_team_skill_level_sum_by_prop_list(_hero_prop_list: Array, _skill_field: String) -> int:
    var _result: = 0
    for _hero_prop: BSSoldierProp in _hero_prop_list:
        _result += _hero_prop.get_skill_level(_skill_field)

    return _result


static func get_team_skill_level_sum(_hero_json_list: Array, _skill_field) -> int:
    var _result: = 0
    for _hero_json in _hero_json_list:
        _result += CommonUtils.get_value(_hero_json, _skill_field, 0)

    return _result


static func player_team_add_learn_skill_exp():
    var _hero_simple_json = list_hero_simple_json(WSData.get_player_team_simple_json_list())
    # MOD(第十六轮修复): 有人升了技能等级才标脏，不能每次都标（否则每 tick 全量重算）
    var _is_skill_upgraded: = false
    for _simple_json in _hero_simple_json:


        if SoldierUtils.hero_is_busy(_simple_json.uid)\
or not SoldierUtils.is_living_by_json(_simple_json):
            continue

        if SoldierUtils.hero_add_learn_skill_exp(_simple_json):
            _is_skill_upgraded = true

    if _is_skill_upgraded:
        WSData.mark_player_team_info_dirty()


static func get_morale_value(_node_list: Array) -> int:
    if ArrayUtils.is_empty(_node_list):
        return TeamConfig.DEFAULT_MORALE

    var _value = 0
    for _node in _node_list:

        if _node == null:
            return TeamConfig.DEFAULT_MORALE

        _value += _node.get_morale()

    return int(_value / _node_list.size())



static func get_team_morale(_skill_manage: int, _total: int) -> float:








    return int(BattleSceneConfig.MORALE_DEFAULT + _skill_manage * SkillConfig.MANAGE_SKILL_EFFECT_MORALE_FACTOR)


static func get_plus_morale_recover(_current_morale: float, _base_morale: float, _time: float) -> float:
    var _dif_value: float = abs(_current_morale - _base_morale)
    if _dif_value < 0.01:
        return 0.0


    var _result = _dif_value * _time / TeamConfig.MORALE_RECOVER_FACTOR
    if _result < _time:
        _result = _time

    if _result > _dif_value:
        _result = _dif_value

    if _current_morale > _base_morale:
        _result *= -1
    else:

        _result *= 0.5

    return _result


static func generate_team_json_list(
    _nop: int, _prob_list: Array, 
    _soldier_code_list: Array, 

    _is_all_have: = false
) -> Array:
    var _team: = []
    var _temp_nop_list: Array[int] = []
    for _index in range(_prob_list.size()):
        _temp_nop_list.append(0)



    var _temp_last_index = 0
    for _index in range(_prob_list.size() - 1, -1, -1):
        if not CommonUtils.prob_true(_prob_list[_index]) and not _is_all_have:
            _temp_nop_list[_index] = 0
            continue

        _temp_last_index = _index
        _temp_nop_list[_index] = CommonUtils.random_num2(1, min(int(_nop * _prob_list[_index]), 1) + 2)
        if _temp_nop_list[_index] > _nop:
            _temp_nop_list[_index] = _nop

        break

    if _temp_last_index == 0:
        _temp_nop_list[_temp_last_index] = _nop
    else:
        var _surplus_nop = _nop - _temp_nop_list[_temp_last_index]
        var _temp_index = _temp_last_index
        while _surplus_nop > 0 and _temp_index > 0:
            _temp_index -= 1
            _temp_nop_list[_temp_index] = CommonUtils.random_num(_surplus_nop * _prob_list[_temp_index])
            _surplus_nop -= _temp_nop_list[_temp_index]

        if _surplus_nop > 0:
            _temp_nop_list[0] += _surplus_nop

    for _index in range(_temp_nop_list.size() - 1, -1, -1):
        for _index2 in range(_temp_nop_list[_index]):
            _team.append(
                {
                    "uid": _soldier_code_list[_index], 
                    "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER, 
                }
            )

    return _team
























static func generate_team_json_list_by_team_config(
    _team_config: Dictionary, 
    _nop: int, 

    _add_randomness: = true, 


    _allow_generate_hero: = true
) -> Array:
    var _result: = []





    var _team_config_temp: = _team_config.duplicate(true)
    var _weight_total: int = 0
    var _uid_count_dic: = {}
    var _weight_dic: = {}
    for _soldier_hero_uid: String in _team_config_temp.keys():
        var _team_config_value_dic: Dictionary = _team_config_temp.get(_soldier_hero_uid)
        if CommonUtils.get_value(_team_config_value_dic, "is_hero", false):
            _uid_count_dic[_soldier_hero_uid] = _team_config_value_dic
        else:

            if _add_randomness:
                _team_config_value_dic.weight = int(_team_config_value_dic.weight * CommonUtils.random_float(0.8, 1.2))

            _weight_total += _team_config_value_dic.weight
            _uid_count_dic[_soldier_hero_uid] = {"count": 0}
            _weight_dic[_soldier_hero_uid] = _team_config_value_dic.weight


    var _generated_count = 0
    for _soldier_hero_uid: String in _team_config_temp.keys():
        var _team_config_value_dic: Dictionary = _team_config_temp.get(_soldier_hero_uid)
        if CommonUtils.get_value(_team_config_value_dic, "is_hero", false):
            pass
        else:
            var _count = int(_nop * _team_config_value_dic.weight / _weight_total)
            _uid_count_dic[_soldier_hero_uid].count += _count
            _generated_count += _count


    if _generated_count < _nop:
        for _index: int in range(_nop - _generated_count):
            var _new_soldier_uid: String = CommonUtils.random_item_weight(_weight_dic)
            _uid_count_dic[_new_soldier_uid].count += 1


    for _uid: String in _uid_count_dic.keys():
        var _uid_count_dic_value_dic: Dictionary = _uid_count_dic.get(_uid)
        if CommonUtils.get_value(_uid_count_dic_value_dic, "is_hero", false):
            if not _allow_generate_hero:
                continue

            _result.append(
                {
                    "uid": _uid, 
                    "htype": BSSoldierConstants.H_TYPE_ENUM.HERO, 
                    "is_leader": CommonUtils.get_value(_uid_count_dic_value_dic, "is_leader", false)
                }
            )
        else:
            for _index: int in range(_uid_count_dic_value_dic.count):
                _result.append(
                    {
                        "uid": _uid, 
                        "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER, 
                    }
                )

    return _result

static func get_team_role_type_icon(_team_role_type: int) -> Resource:
    match _team_role_type:
        MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER:
            return VILLAGER_ICON_PIC
        MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
            return ROBBER_ICON_PIC
        MWTeamConstants.TEAM_ROLE_ENUM.RONIN:
            return RONIN_ICON_PIC
        MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY:
            return MERCHANT_CONVOY_ICON_PIC
        MWTeamConstants.TEAM_ROLE_ENUM.LORD:
            return LORD_ICON_PIC

    return null


static func get_npc_battle_damage(_combat_power: int, _morale: float) -> int:
    return _combat_power * SoldierUtils.get_morale_damage_ratio2(_morale)










static func plus_trophy_resource(
    _origin_json_dic: Dictionary, 
    _plus_json: Dictionary, 
    _ratio: float = 1.0
) -> void :
    for _key: String in _plus_json:
        if _origin_json_dic.has(_key):
            _origin_json_dic[_key].value += _plus_json[_key].value * _ratio
        else:
            _origin_json_dic[_key] = {
                "value": _plus_json[_key].value * _ratio, 
                "location_code": _key, 
            }
    pass













static func get_npc_resource_dic(_team_json) -> Dictionary:
    var _origin_json_dic = {}
    if _team_json.self_location_resource.has("location_code"):
        _origin_json_dic = {
            _team_json.self_location_resource.location_code: _team_json.self_location_resource.duplicate(true)
        }

    TeamUtils.plus_trophy_resource(
        _origin_json_dic, 
        _team_json.additional_location_resource
    )

    return _origin_json_dic


static func get_npc_replenish_soldier_prob(_current_num: int, _expect_num: int):
    var _ratio: float = _current_num * 1.0 / _expect_num
    if _ratio < 0.4:
        return 1.0

    if _ratio > 0.6:
        return 0.0

    return (1 - _ratio) * 0.1


static func add_soldier(_json: Dictionary, _soldier_uid_list: Array, _location_code: String):
    if ArrayUtils.is_empty(_soldier_uid_list):
        return

    var _team_plus_array: = []
    for _soldier_uid: String in _soldier_uid_list:
        _team_plus_array.append(
            {
                "uid": _soldier_uid
            }
        )

    repair_simple_json(_team_plus_array, false)
    _json.team.append_array(_team_plus_array)

    WSLocationData.plus_population_working_age_by_nop(_location_code, - _soldier_uid_list.size())

static func get_refresh_time_recruit(_team_json: Dictionary, _location_code: String) -> float:
    if not _team_json.has("recruit_refresh_time"):
        return -100.0

    if not _team_json.recruit_refresh_time.has(_location_code):
        return -100.0

    return _team_json.recruit_refresh_time.get(_location_code)

static func update_refresh_time_recruit(_location_code: String):
    var _player_team_json: Dictionary = get_player_team_json()

    if not _player_team_json.has("recruit_refresh_time"):
        _player_team_json["recruit_refresh_time"] = {}

    _player_team_json.recruit_refresh_time[_location_code] = WSData.system_counter

static func get_expect_soldier_num(_team_json: Dictionary) -> int:
    return 40 + int(_team_json.reputation * TeamConfig.REPUTATION_EXPECT_SOLDIER_NUM_RATIO)

static func check_npc_nop_enough(_team_json: Dictionary) -> bool:
    var _expect_num: = get_expect_soldier_num(_team_json)
    return _team_json.team.size() >= _expect_num

static func get_team_small_type(_team_json: Dictionary) -> String:
    if _team_json.has("team_small_type"):
        return _team_json.team_small_type

    if _team_json.team_role == MWTeamConstants.TEAM_ROLE_ENUM.LORD:
        match _team_json.belong_country:
            WSCountryData.COUNTRY_NAME_ENUM.LUCIANA:
                return MWTeamConstants.TEAM_SMALL_TYPE_ENUM.LUCIANA_LORD
            WSCountryData.COUNTRY_NAME_ENUM.EDRAS:
                return MWTeamConstants.TEAM_SMALL_TYPE_ENUM.EDRAS_LORD
            WSCountryData.COUNTRY_NAME_ENUM.DORDAR:
                return MWTeamConstants.TEAM_SMALL_TYPE_ENUM.DORDAR_LORD
            WSCountryData.COUNTRY_NAME_ENUM.HASKAL:
                return MWTeamConstants.TEAM_SMALL_TYPE_ENUM.HASKAL_LORD

        return MWTeamConstants.TEAM_SMALL_TYPE_ENUM.COMMON_LORD

    return ""




static func get_danger_config(_self_value: int, _refer_value: int) -> Dictionary:
    var _config: Dictionary = MWTeamConstants.DANGER_CONFIG.values()[MWTeamConstants.DANGER_CONFIG.values().size() - 1]


    var _value: float = _self_value * 1.0 / _refer_value
    var _compare_value: = 0.0
    for _index: int in range(MWTeamConstants.DANGER_CONFIG.size()):
        _compare_value = MWTeamConstants.DANGER_CONFIG.keys()[_index]
        if _value < _compare_value:
            _config = MWTeamConstants.DANGER_CONFIG.get(_compare_value)
            break

    return _config

static func get_danger_config_by_node(_self_node1: MWTeam, _refer_node2: MWTeam) -> Dictionary:
    return get_danger_config(_self_node1.get_combat_power(), _refer_node2.get_combat_power())


static func get_morale_plus_speed_ratio(_morale: float) -> float:
    var _morale_plus_speed_ratio = (_morale - 60) * MWConfig.SPEED_MORALE_PLUS_FACTOR
    _morale_plus_speed_ratio = minf(_morale_plus_speed_ratio, 0.5)
    _morale_plus_speed_ratio = maxf(_morale_plus_speed_ratio, -0.5)

    return _morale_plus_speed_ratio


# 同一场战斗的发起方可能是劫匪。玩家支援时以分队实际所在一侧为准。
static func appointed_battle_side(battle_id: String) -> String:
    for side in [MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2]:
        for uid in WSData.get_team_uid_list(battle_id, side):
            var squad: MWTeam = WSData.get_team_node(uid)
            if is_instance_valid(squad) and not squad.is_queued_for_deletion() and squad.is_appointed_squad() and squad.get_current_battle_id() == battle_id:
                return side
    return ""


static func get_ally_battle_team_type_enum(_battle_id: String, _team_uid_ref: String) -> String:
    var _team_node_ref: MWTeam = WSData.get_team_node(_team_uid_ref)
    if _team_node_ref.is_player:
        var side := appointed_battle_side(_battle_id)
        if side != "":
            return side
    # 战斗数据还含持续时间和对话标记，仅遍历两侧参战名单。
    for _team_type_enum in [MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1, MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2]:
        for _team_uid: String in WSData.get_team_uid_list(_battle_id, _team_type_enum):
            var _team_node: MWTeam = WSData.get_team_node(_team_uid)
            if is_instance_valid(_team_node) and get_team_rel_value(_team_node_ref, _team_node) < 0:
                return get_battle_team_type_opposite(_team_type_enum)

    return MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1
























static func delete_soldier(
    _simple_json_list: Array, 
    _split_group_uid: String, 
    _count: int
) -> void :
    if _count <= 0:
        return

    var _candidate_delete_soldier_simple_json_list: = []
    for _simple_json: Dictionary in _simple_json_list:

        if SoldierUtils.get_split_group_uid(_simple_json) == _split_group_uid:
            _candidate_delete_soldier_simple_json_list.append(_simple_json)


    if _candidate_delete_soldier_simple_json_list.size() == 0:
        return

    if _candidate_delete_soldier_simple_json_list.size() <= _count:

        pass
    else:
        _candidate_delete_soldier_simple_json_list.sort_custom(SortUtils.sort_by_hp)

    for _index in range(_count):
        _simple_json_list.erase(_candidate_delete_soldier_simple_json_list[_index])

static func get_player_team_current_location_code() -> String:
    if CommonUtils.is_null(GlobalNode.mworld_scene.choose_location_node):
        return ""

    return GlobalNode.mworld_scene.choose_location_node.get_location_code()

static func get_team_simple_json_list_by_agg_data(_agg_team_data: Array) -> Array:
    var _result = []

    for _json: Dictionary in _agg_team_data:
        for _index in range(_json.count):
            _result.append(_json.soldier.duplicate(true))

    TeamUtils.repair_simple_json(_result)

    return _result

static func random_soldier_team(_money: int) -> Array:

    var _category_count = CommonUtils.random_num2(2, 3)
    var _uid_list: Array = ArrayUtils.random_ele_list(
        GlobalSoldierInfo.action_soldier_uid_list, 
        _category_count)
    var _simple_json_count_dic_list: = []
    _money = _money / _category_count
    for _uid in _uid_list:
        # 菜单演示只抽普通兵。英雄与兵种可能同 UID，取价和生成时都明确使用兵种。
        var _price := SoldierUtils.get_price(_uid)
        if _price <= 0:
            continue
        _simple_json_count_dic_list.append(
            {
                "soldier": {
                    "uid": _uid,
                    "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER
                },
                "count": _money / _price
            }
        )

    var _simple_json_list = []

    for _json: Dictionary in _simple_json_count_dic_list:
        for _index in range(_json.count):
            _simple_json_list.append(_json.soldier.duplicate(true))

    repair_simple_json(_simple_json_list)

    return _simple_json_list

static func get_team_active_nop(_mw_team_node_list: Array) -> int:
    var _total: = 0
    for _mw_team_node: MWTeam in _mw_team_node_list:
        _total += _mw_team_node.get_active_nop()

    return _total

static func get_team_atk(_mw_team_node_list: Array) -> int:
    var _atk_total: = 0
    for _mw_team_node: MWTeam in _mw_team_node_list:
        _atk_total += _mw_team_node.get_team_atk()

    return _atk_total

static func get_active_nop_by_team_uid_list(_team_uid_list: Array) -> int:
    var _result: = 0
    for _team_uid: String in _team_uid_list:
        var _team_node: MWTeam = WSData.get_team_node(_team_uid)
        _result += _team_node.get_count()

    return _result

static func get_active_nop(_team_node_list: Array) -> int:
    var _result: = 0
    for _team_node: MWTeam in _team_node_list:
        _result += _team_node.get_count()

    return _result


static func _get_lord_birth_position(_hero_uid: String) -> Vector2:
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    return _get_lord_birth_position_by_hero_json(_hero_json)

static func _get_lord_birth_position_by_hero_json(_hero_json: Dictionary) -> Vector2:
    if _hero_json.has("fief_info") and ArrayUtils.is_not_empty(_hero_json.fief_info):

        return GlobalLocationData.get_random_entrance_position(_hero_json.fief_info.pick_random())

    return Vector2.ZERO

static func _generate_behavior_data(_team_role: int, _origin_position: Vector2) -> Dictionary:
    match _team_role:
        MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
            return {
                "patrol_origin_position": _origin_position, 
                "patrol_radius": 600, 

                "move_distance_interval": [50, 150], 
            }
        MWTeamConstants.TEAM_ROLE_ENUM.LORD:
            return {
                "patrol_origin_position": _origin_position, 
                "patrol_radius": 400, 

                "move_distance_interval": [50, 150], 
            }

    return {}



static func get_wages_by_simple_json_list(_simple_json_list: Array, days: int) -> int:
    var _field_wages: float = 0
    for _simple_json: Dictionary in _simple_json_list:

        _field_wages += int(SoldierUtils.get_wages_daily(_simple_json.uid) * days)

    return int(_field_wages)

enum SOLDIER_PICK_MODE_ENUM{

    GROUP, 

    SOLDIER_UID
}


static func get_turn_sides_soldier_info(
    _nop_limit: int, 
    _player_simple_json_list, 
    _ally_simple_json_list, 
    _enemy_simple_json_list
) -> Dictionary:

    var _nop_info: Dictionary = get_turn_sides_soldier_nop_info(
        _nop_limit, 
        _player_simple_json_list.size(), 
        _ally_simple_json_list.size(), 
        _enemy_simple_json_list.size()
    )

    return {
        "player_simple_json_list": get_simple_json_list_by_count(
            _player_simple_json_list, 
            _nop_info.player_nop, 
            SOLDIER_PICK_MODE_ENUM.GROUP
        ), 
        "ally_simple_json_list": get_simple_json_list_by_count(
            _ally_simple_json_list, 
            _nop_info.ally_nop, 
            SOLDIER_PICK_MODE_ENUM.SOLDIER_UID
        ), 
        "enemy_simple_json_list": get_simple_json_list_by_count(
            _enemy_simple_json_list, 
            _nop_info.enemy_nop, 
            SOLDIER_PICK_MODE_ENUM.SOLDIER_UID
        ), 
    }


static func get_turn_sides_soldier_nop_info(
    _nop_limit: int, _player_nop: int, 
    _ally_nop: int, _enemy_nop: int
) -> Dictionary:
    var _total_nop: int = _player_nop + _ally_nop + _enemy_nop

    if _total_nop <= _nop_limit:
        return {
            "player_nop": _player_nop, 
            "ally_nop": _ally_nop, 
            "enemy_nop": _enemy_nop, 
        }

    var _result_player_ally_nop: = 0
    var _result_enemy_nop: = 0

    if _player_nop + _ally_nop > _enemy_nop:

        var _enemy_ratio: float = _enemy_nop * 1.0 / _total_nop
        if _enemy_ratio < BattleSceneConfig.MULT_TURN_BATTLE_LESS_SIDE_RATIO:

            _result_enemy_nop = _nop_limit * BattleSceneConfig.MULT_TURN_BATTLE_LESS_SIDE_RATIO
            if _result_enemy_nop > _enemy_nop:
                _result_enemy_nop = _enemy_nop
        else:
            _result_enemy_nop = _nop_limit * _enemy_ratio

        _result_player_ally_nop = _nop_limit - _result_enemy_nop
    else:

        var _player_ally_ratio: float = (_player_nop + _ally_nop) * 1.0 / _total_nop
        if _player_ally_ratio < BattleSceneConfig.MULT_TURN_BATTLE_LESS_SIDE_RATIO:

            _result_player_ally_nop = _nop_limit * BattleSceneConfig.MULT_TURN_BATTLE_LESS_SIDE_RATIO
            if _result_player_ally_nop > _player_nop + _ally_nop:
                _result_player_ally_nop = _player_nop + _ally_nop
        else:
            _result_player_ally_nop = _nop_limit * _player_ally_ratio

        _result_enemy_nop = _nop_limit - _result_player_ally_nop


    var _result_player_nop: = 0
    var _result_ally_nop: = 0
    var _player_ratio: float = _player_nop * 1.0 / (_player_nop + _ally_nop)
    _result_player_nop = int(_result_player_ally_nop * _player_ratio)
    _result_ally_nop = _result_player_ally_nop - _result_player_nop

    return {
        "player_nop": _result_player_nop, 
        "ally_nop": _result_ally_nop, 
        "enemy_nop": _result_enemy_nop, 
    }


static func get_simple_json_list_by_count(
    _simle_json_list: Array, 
    _nop: int, 
    _pick_mode_enum: SOLDIER_PICK_MODE_ENUM
) -> Array:
    if _nop > _simle_json_list.size():
        return _simle_json_list


    var _simple_json_group_dic = {}

    match _pick_mode_enum:
        SOLDIER_PICK_MODE_ENUM.GROUP:
            for _simple_json: Dictionary in _simle_json_list:
                var _group_num: int = SoldierUtils.get_group_num_by_simple_json(_simple_json)
                if _simple_json_group_dic.has(_group_num):
                    _simple_json_group_dic[_group_num].append(_simple_json)
                else:
                    _simple_json_group_dic[_group_num] = [_simple_json]

        SOLDIER_PICK_MODE_ENUM.SOLDIER_UID:
            _simple_json_group_dic = CommonUtils.group_by(_simle_json_list, "uid")

    var _result: = []


    var _select_nop: = 0
    for _simple_json_list_by_group: Array in _simple_json_group_dic.values():
        var _temp_nop = int(_nop * (_simple_json_list_by_group.size() * 1.0 / _simle_json_list.size()))
        if _temp_nop > 0:
            for _index: int in range(_temp_nop):
                _result.append(_simple_json_list_by_group.pop_front())

            _select_nop += _temp_nop

    if _select_nop < _nop:
        for _simple_json_list_by_group: Array in _simple_json_group_dic.values():
            if ArrayUtils.is_not_empty(_simple_json_list_by_group):
                _result.append(_simple_json_list_by_group.pop_front())
                _select_nop += 1
                if _select_nop >= _nop:
                    break

    return _result

static func group_bs_soldier_node_by_arms_small_type_enum(_soldier_node_list: Array) -> Dictionary:
    var _soldier_node_list_dic: = {}

    for _soldier_node: BSSoldier in _soldier_node_list:
        if _soldier_node_list_dic.has(_soldier_node.get_arms_small_type_enum()):
            _soldier_node_list_dic.get(_soldier_node.get_arms_small_type_enum()).append(_soldier_node)
        else:
            _soldier_node_list_dic[_soldier_node.get_arms_small_type_enum()] = [_soldier_node]

    return _soldier_node_list_dic

static func get_team_rel_enum(
    _battle_id: String, compare_team_node: MWTeam, 
    _team_type_enum: String
) -> MWTeamConstants.TEAM_REL_TYPE_ENUM:
    var _target_team_node: MWTeam = BattleUtils.get_origin_team_node(_battle_id, _team_type_enum)
    return TeamUtils.get_team_rel_type_enum(compare_team_node, _target_team_node)

static func get_mw_team_node_by_id(_node_id: String) -> MWTeam:
    return WSData.get_team_node(_node_id)

static func get_player_team_node() -> MWTeam:
    return WSData.get_player_team_node()

static func get_player_team_json() -> Dictionary:
    return WSData.get_player_data()

static func plus_team_money(_team_uid: String, _plus_money: int) -> void :
    TeamUtils.get_mw_team_node_by_id(_team_uid).plus_money(_plus_money)


static func event_log_was_extorted_by_player(_team_uid: String) -> void :
    var _team_json: Dictionary = get_team_json(_team_uid)
    _team_json[MWTeamConstants.TEAM_EVENT_LOG_FIELD_ENUM.WAS_EXTORTED_BY_PLAYER] = true


static func event_log_update_last_meet_time(_team_uid: String) -> void :
    var _team_json: Dictionary = get_team_json(_team_uid)
    _team_json[MWTeamConstants.TEAM_EVENT_LOG_FIELD_ENUM.LAST_MEET_TIME_COUNTER] = WSData.get_system_counter()

static func get_team_json(_uid: String) -> Dictionary:
    return get_mw_team_node_by_id(_uid).get_json()


static func has_met_player_before(_team_uid: String) -> bool:

    var _team_json: Dictionary = get_team_json(_team_uid)
    return _team_json.has(MWTeamConstants.TEAM_EVENT_LOG_FIELD_ENUM.LAST_MEET_TIME_COUNTER)


static func was_extorted_by_player(_team_uid: String) -> bool:
    var _team_json: Dictionary = get_team_json(_team_uid)
    return CommonUtils.get_value(_team_json, MWTeamConstants.TEAM_EVENT_LOG_FIELD_ENUM.WAS_EXTORTED_BY_PLAYER, false)

static func simple_json_recovery(_simple_json_list: Array) -> void :
    for _simple_json: Dictionary in _simple_json_list:
        SoldierUtils.heal_soldier(_simple_json)


static func get_player_morale() -> float:
    return get_player_team_node().get_morale()

static func get_player_action_status() -> MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM:
    return get_player_team_node().get_status()


static func is_hostile(_team_node1: MWTeam, _team_node2: MWTeam) -> bool:
    var _rel_value: int = get_team_rel_value(_team_node1, _team_node2)
    return _rel_value < 0

static func get_belong_country_by_battle_data(
    _battle_id: String,
    _battle_team_type_enum: String
) -> String:
    var _target_team_node: MWTeam = BattleUtils.get_origin_team_node(_battle_id, _battle_team_type_enum)
    return _target_team_node.get_belong_country()

# ===================== MOD: 斗奴主/不笑 NPC生成·位置逻辑(自 MWorldScene.gd 迁出, 行为保持不变) =====================
# 职责: 生成决策、防重刷、导航找点; 世界落点仍由 MWorldScene.spawn_npc_team/create_team 完成
# _mworld_scene 由调用方传入(MWorldScene 初始化处传 self); 为空时回退 GlobalNode.mworld_scene

# 斗奴主生成重试计数(城市节点未就绪时延迟重试, 最多10次)
static var _slave_duel_host_spawn_retries: int = 0

# ---------- 斗奴主NPC(奴隶对决主持人) ----------
# 常驻阿尔塔利斯(MWCity0001)城外: 不移动/不被任何队伍攻击/不耗粮
# 刷新位置: 城市节点外围300~400像素随机方向, 保证在城外且不出地图边界
static func generate_slave_duel_host_if_not_exist(_mworld_scene = null) -> void:
    if _mworld_scene == null:
        _mworld_scene = GlobalNode.mworld_scene
    if _mworld_scene == null or not is_instance_valid(_mworld_scene):
        return
    var _npc_team_code: String = NpcTeamConstants.NPC_TEAM_CODE.SLAVE_DUEL_HOST
    if not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_npc_team_code):
        GlobalNpcTeamData.spawn_trigger_power_value_data[_npc_team_code] = {
            "current_value": 0,
            "is_team_exist": false,
        }
    var _data: Dictionary = GlobalNpcTeamData.spawn_trigger_power_value_data.get(_npc_team_code)
    if _data.is_team_exist:
        # 旧存档修复: 早期版本可能刷在山上/过远处, 延迟到导航就绪后校验搬迁
        _repair_duel_host_position(_mworld_scene)
        # 重进修复: 刷新标记is_team_exist=true但斗奴主节点实际不存在(重进游戏/读档丢队伍)
        # → 延迟校验后重置标记重新生成, 保证NPC始终在场可对话开赛
        _verify_duel_host_node_deferred(_mworld_scene)
        return
    var _success: bool = _generate_slave_duel_host_team(_mworld_scene)
    if _success:
        _data.is_team_exist = true
        _slave_duel_host_spawn_retries = 0
    elif _slave_duel_host_spawn_retries < 10:
        # 城市节点可能尚未就绪, 延迟0.5秒重试(最多10次)
        _slave_duel_host_spawn_retries += 1
        var _tree: SceneTree = Engine.get_main_loop() as SceneTree
        if _tree == null:
            return
        await _tree.create_timer(0.5).timeout
        generate_slave_duel_host_if_not_exist(_mworld_scene)

static func _generate_slave_duel_host_team(_mworld_scene) -> bool:
    var _npc_team_code: String = NpcTeamConstants.NPC_TEAM_CODE.SLAVE_DUEL_HOST
    var _config: = NpcTeamConfig.get_villain_boss_config(_npc_team_code)
    if _config == null or _config.is_empty():
        return false

    # 定位阿尔塔利斯城节点; 未见就绪则返回false由调用方重试
    var _city_node = LocationUtils.get_location_node("MWCity0001")
    if _city_node == null or not is_instance_valid(_city_node):
        return false
    var _city_pos: Vector2 = _city_node.global_position

    var _position: Vector2 = _pick_duel_host_position(_mworld_scene, _city_pos)

    _position.x = clampf(_position.x, 50, _mworld_scene.map_size.x - 50)
    _position.y = clampf(_position.y, 50, _mworld_scene.map_size.y - 50)

    var _team_json: Dictionary = TeamUtils.generate_villain_boss_team_json(_npc_team_code, _position)
    _team_json.origin_location_code = "MWCity0001"

    _mworld_scene.spawn_npc_team(_team_json)
    print("[MapMod] 斗奴主已刷新在阿尔塔利斯城外: ", _position)
    return true

# ---------- 不笑(mod_hero_0003)中立可招募NPC ----------
# 击败征伐骑士后刷新在玩家周围: 中立(不被攻击)/不移动/单英雄/对话招募
# 入口带防重检查: 已招募不刷、已在场不刷、重进丢队伍后补刷
static func generate_buxiao_team_if_not_exist(_mworld_scene = null) -> void:
    # 已废弃：不笑改为征伐骑士对话获得，禁止再调用
    return
    if _mworld_scene == null:
        _mworld_scene = GlobalNode.mworld_scene
    if _mworld_scene == null or not is_instance_valid(_mworld_scene):
        return
    var _npc_team_code: String = NpcTeamConstants.NPC_TEAM_CODE.BUXIAO
    # 已招募进队 -> 永不刷新
    if WSData.has_hero_in_team("mod_hero_0003"):
        return
    # 已在场上且节点真实存活 -> 跳过
    if CommonUtils.get_value(
        GlobalNpcTeamData.spawn_trigger_power_value_data.get(_npc_team_code, {}), "is_team_exist", false
    ) and _mworld_scene.is_npc_team_alive(_npc_team_code):
        return
    var _success: bool = _generate_buxiao_team(_mworld_scene)
    if _success:
        if not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_npc_team_code):
            GlobalNpcTeamData.spawn_trigger_power_value_data[_npc_team_code] = {}
        GlobalNpcTeamData.spawn_trigger_power_value_data[_npc_team_code]["is_team_exist"] = true

static func _generate_buxiao_team(_mworld_scene) -> bool:
    var _npc_team_code: String = NpcTeamConstants.NPC_TEAM_CODE.BUXIAO
    var _config: = NpcTeamConfig.get_villain_boss_config(_npc_team_code)
    if _config == null or _config.is_empty():
        return false

    # 出生在玩家当前位置周围(战斗归来即附近), 兜底用玩家初始出生地
    var _player_pos: Vector2 = Vector2(1000, 800)
    if _mworld_scene.player_team_node != null and is_instance_valid(_mworld_scene.player_team_node):
        _player_pos = _mworld_scene.player_team_node.global_position
    var _position: Vector2 = _pick_buxiao_position(_mworld_scene, _player_pos)
    _position.x = clampf(_position.x, 50, _mworld_scene.map_size.x - 50)
    _position.y = clampf(_position.y, 50, _mworld_scene.map_size.y - 50)

    var _team_json: Dictionary = TeamUtils.generate_villain_boss_team_json(_npc_team_code, _position)
    _mworld_scene.spawn_npc_team(_team_json)
    GlobalMessageInterface.show_center_message("不笑出现在了附近", 3.0)
    print("[MapMod] 不笑已刷新在玩家周围: ", _position)
    return true

# 玩家周围找可落脚点: 环形逐角度尝试
# 1) 候选点吸附到导航网格(山体/障碍不在网格内, 吸附偏差大=不可走)
# 2) 从玩家当前位置到吸附点必须有导航路径(保证玩家能走到NPC面前)
# 全部失败时退回纯环形随机(保留旧兜底)
static func _pick_buxiao_position(_mworld_scene, _player_pos: Vector2) -> Vector2:
    if _mworld_scene != null and is_instance_valid(_mworld_scene) \
    and _mworld_scene.get_world_2d() != null:
        var _nav_map: RID = _mworld_scene.get_world_2d().navigation_map
        NavigationServer2D.map_force_update(_nav_map)
        var _angle_start: float = deg_to_rad(CommonUtils.random_num2(0, 359))
        for _distance in [250, 320, 400]:
            for i in 12:
                var _angle: float = _angle_start + deg_to_rad(i * 30.0)
                var _candidate: Vector2 = _player_pos + Vector2.RIGHT.rotated(_angle) * _distance
                _candidate.x = clampf(_candidate.x, 50, _mworld_scene.map_size.x - 50)
                _candidate.y = clampf(_candidate.y, 50, _mworld_scene.map_size.y - 50)
                var _snapped: Vector2 = NavigationServer2D.map_get_closest_point(_nav_map, _candidate)
                if _snapped == Vector2.ZERO and _candidate != Vector2.ZERO:
                    continue
                if _snapped.distance_to(_candidate) > 60:
                    continue
                var _path: PackedVector2Array = NavigationServer2D.map_get_path(_nav_map, _player_pos, _snapped, false)
                if _path.size() < 2:
                    continue
                return _snapped
    # 兜底: 纯随机环形
    var _random_angle: float = deg_to_rad(CommonUtils.random_num2(0, 360))
    var _random_distance: float = CommonUtils.random_num2(250, 400)
    var _result: Vector2 = _player_pos + Vector2.RIGHT.rotated(_random_angle) * _random_distance
    return _result

# 城外找可落脚点: 距城心200~300的环形, 逐角度尝试
# 1) 候选点吸附到导航网格(山体/障碍不在导航网格内, 吸附偏差大=该点不可走)
# 2) 从玩家当前位置到吸附点必须有导航路径(保证玩家能走到NPC面前)
# 3) 吸附点距城心不小于180(不刷进城内), 不大于360(不要太远)
# 全部失败时退回纯环形随机(保留旧兜底)
static func _pick_duel_host_position(_mworld_scene, _city_pos: Vector2) -> Vector2:
    if _mworld_scene == null or not is_instance_valid(_mworld_scene) \
    or _mworld_scene.get_world_2d() == null:
        return _random_ring_position(_city_pos, 300, 400)
    var _nav_map: RID = _mworld_scene.get_world_2d().navigation_map
    NavigationServer2D.map_force_update(_nav_map)

    var _player_start: Vector2 = Vector2.INF
    if _mworld_scene.player_team_node != null and is_instance_valid(_mworld_scene.player_team_node):
        _player_start = _mworld_scene.player_team_node.global_position

    # 固定顺序扫描12个方向, 起始角随机(分布均匀且不过分随机); 距离从近到远
    var _angle_start: float = deg_to_rad(CommonUtils.random_num2(0, 359))
    for _distance in [220, 260, 300]:
        for i in 12:
            var _angle: float = _angle_start + deg_to_rad(i * 30.0)
            var _candidate: Vector2 = _city_pos + Vector2.RIGHT.rotated(_angle) * _distance
            _candidate.x = clampf(_candidate.x, 50, _mworld_scene.map_size.x - 50)
            _candidate.y = clampf(_candidate.y, 50, _mworld_scene.map_size.y - 50)

            # 吸附到导航网格: 偏差>60说明候选点在山体/障碍/水域上
            var _snapped: Vector2 = NavigationServer2D.map_get_closest_point(_nav_map, _candidate)
            if _snapped == Vector2.ZERO and _candidate != Vector2.ZERO:
                continue
            if _snapped.distance_to(_candidate) > 60:
                continue

            # 距城心限制: 出城但不偏远
            var _city_distance: float = _snapped.distance_to(_city_pos)
            if _city_distance < 180.0 or _city_distance > 360.0:
                continue

            # 玩家可达性校验: 能从玩家位置走到NPC(导航地图就绪后路径点数>=2)
            if _player_start != Vector2.INF:
                var _path: PackedVector2Array = NavigationServer2D.map_get_path(
                    _nav_map, _player_start, _snapped, false
                )
                if _path.size() < 2:
                    continue

            return _snapped

    return _random_ring_position(_city_pos, 260, 320)

# 旧兜底: 城外环形随机点
static func _random_ring_position(_center_pos: Vector2, _min_distance: int, _max_distance: int) -> Vector2:
    var _random_angle: float = deg_to_rad(CommonUtils.random_num2(0, 360))
    var _random_distance: float = CommonUtils.random_num2(_min_distance, _max_distance)
    return _center_pos + Vector2.RIGHT.rotated(_random_angle) * _random_distance

# 旧存档位置修复: 斗奴主已存在时, 若当前位置不可落脚(山上/障碍)或距城过远, 搬到新城外可达点
# 异步执行: 延迟0.6秒等导航服务器就绪(与init的导航延迟保护一致)
static func _repair_duel_host_position(_mworld_scene) -> void:
    var _tree: SceneTree = Engine.get_main_loop() as SceneTree
    if _tree == null:
        return
    await _tree.create_timer(0.6).timeout
    _tree = Engine.get_main_loop() as SceneTree
    if _tree == null:
        return
    if _mworld_scene == null or not is_instance_valid(_mworld_scene):
        return
    var _city_node = LocationUtils.get_location_node("MWCity0001")
    if _city_node == null or not is_instance_valid(_city_node):
        return
    var _city_pos: Vector2 = _city_node.global_position

    # 找到斗奴主队伍节点
    var _duel_host_node: MWTeam = null
    for _child in _mworld_scene.team_root_node.get_children():
        if _child is MWTeam and is_instance_valid(_child) \
        and _child.get_leader_uid() == "mod_slave_duel_host":
            _duel_host_node = _child
            break
    if _duel_host_node == null:
        return

    # 位置有效性校验: 吸附导航网格偏差大=不可落脚; 距城>360=过远
    var _need_move: bool = false
    if _mworld_scene.get_world_2d() != null:
        var _nav_map: RID = _mworld_scene.get_world_2d().navigation_map
        NavigationServer2D.map_force_update(_nav_map)
        var _snapped: Vector2 = NavigationServer2D.map_get_closest_point(_nav_map, _duel_host_node.global_position)
        if _snapped == Vector2.ZERO and _duel_host_node.global_position != Vector2.ZERO:
            _need_move = true
        elif _snapped.distance_to(_duel_host_node.global_position) > 60:
            _need_move = true
    if _duel_host_node.global_position.distance_to(_city_pos) > 360:
        _need_move = true
    if not _need_move:
        return

    # 搬迁到新城外可达点(同步节点位置与存档json)
    var _old_pos: Vector2 = _duel_host_node.global_position
    var _new_pos: Vector2 = _pick_duel_host_position(_mworld_scene, _city_pos)
    _duel_host_node.global_position = _new_pos
    if _duel_host_node.json.has("position"):
        _duel_host_node.json.position = _new_pos
    if WSData.other_team_data.has(str(_duel_host_node.get_uid())):
        WSData.other_team_data[str(_duel_host_node.get_uid())].position = _new_pos
    print("[MapMod] 斗奴主位置修复: ", _old_pos, " → ", _new_pos)


# 重进修复: 刷新标记is_team_exist=true但斗奴主节点实际不存在(重进游戏/读档丢队伍)时,
# 重置标记并重新生成, 保证NPC始终在场可对话开赛
static func _verify_duel_host_node_deferred(_mworld_scene) -> void:
    var _tree: SceneTree = Engine.get_main_loop() as SceneTree
    if _tree == null:
        return
    await _tree.create_timer(2.0).timeout
    _tree = Engine.get_main_loop() as SceneTree
    if _tree == null:
        return
    if _mworld_scene == null or not is_instance_valid(_mworld_scene):
        return
    for _child in _mworld_scene.team_root_node.get_children():
        if _child is MWTeam and is_instance_valid(_child) \
        and _child.get_leader_uid() == "mod_slave_duel_host":
            return
    var _npc_team_code: String = NpcTeamConstants.NPC_TEAM_CODE.SLAVE_DUEL_HOST
    if GlobalNpcTeamData.spawn_trigger_power_value_data.has(_npc_team_code):
        GlobalNpcTeamData.spawn_trigger_power_value_data[_npc_team_code].is_team_exist = false
    print("[MapMod] 斗奴主节点丢失, 重置标记后重新生成")
    _slave_duel_host_spawn_retries = 0
    generate_slave_duel_host_if_not_exist(_mworld_scene)


# 性能(第十轮): 各据点的经济定时器和野怪区定时器是同时启动的, 到点时会在同一帧连建好几支队伍。
# 建一支队伍要十几毫秒, 叠在一帧里就是一次明显卡顿(实测每 2 秒卡 100~235 毫秒)。
# 这里给"建完就不再立刻操作"的队伍排队: 同一帧的第一支当场建, 后面的排进队列, 之后每帧最多建一支。
# 先入先出, 顺序不变, 队伍只是晚几帧出现。读档和需要马上操作队伍的地方仍然走原来的 create_team。
static var _queued_team_json_list: Array = []
static var _queued_team_pump_ready: bool = false
static var _queued_team_create_frame: int = -1

# 性能(第十一轮): 有些建队调用方的「生成队伍数据」本身也很贵(帝国联盟军 430 人), 光排队建队不够,
# 生成也要挪到后续帧。这里收「建队工厂」(Callable), 每帧只执行一个, 工厂内部自己做
# 「生成 json + 建队 + 后续登记」, 执行顺序与原来完全一致, 只是晚几帧。
static var _queued_team_factory_list: Array = []

static func queue_team_factory(_factory: Callable) -> void:
    var _mworld_scene: Node = GlobalNode.mworld_scene
    if _mworld_scene == null or not is_instance_valid(_mworld_scene):
        return
    _queued_team_factory_list.append(_factory)
    _connect_team_queue_pump()

static func queue_create_team(_team_json: Dictionary) -> void:
    var _mworld_scene: Node = GlobalNode.mworld_scene
    if _mworld_scene == null or not is_instance_valid(_mworld_scene):
        return
    # 这一帧还没建过: 当场建; 这一帧已经建过一支: 排队
    if _queued_team_json_list.is_empty() and _queued_team_create_frame != Engine.get_process_frames():
        _queued_team_create_frame = Engine.get_process_frames()
        _mworld_scene.create_team(_team_json)
        _connect_team_queue_pump()
        return
    _queued_team_json_list.append(_team_json)

static func _connect_team_queue_pump() -> void:
    if _queued_team_pump_ready:
        return
    var _tree: SceneTree = Engine.get_main_loop() as SceneTree
    if _tree == null:
        return
    _tree.process_frame.connect(_pump_queued_team)
    _queued_team_pump_ready = true

static func has_pending_team_factories() -> bool:
    return not _queued_team_factory_list.is_empty()


static func _pump_queued_team() -> void:
    if _queued_team_factory_list.is_empty() and _queued_team_json_list.is_empty():
        return
    var _mworld_scene: Node = GlobalNode.mworld_scene
    if _mworld_scene == null or not is_instance_valid(_mworld_scene):
        _queued_team_factory_list.clear()
        _queued_team_json_list.clear()
        return
    _queued_team_create_frame = Engine.get_process_frames()
    # 工厂优先: 工厂里通常就是一次完整的「生成 + 建队」, 先入先出
    if not _queued_team_factory_list.is_empty():
        var _factory: Callable = _queued_team_factory_list.pop_front()
        _factory.call()
        return
    _mworld_scene.create_team(_queued_team_json_list.pop_front())


# 存档前把队列里还没建的队伍全部建完: 入队的队伍在 create_team 之前不在存档数据里，
# 而调用方已经扣过物资，不排空的话这几帧内存档会少队伍、读回后物资凭空消失。
static func flush_queued_teams() -> void:
    if _queued_team_factory_list.is_empty() and _queued_team_json_list.is_empty():
        return
    var _mworld_scene: Node = GlobalNode.mworld_scene
    if _mworld_scene == null or not is_instance_valid(_mworld_scene):
        _queued_team_factory_list.clear()
        _queued_team_json_list.clear()
        return
    while not _queued_team_factory_list.is_empty():
        var _factory: Callable = _queued_team_factory_list.pop_front()
        _factory.call()
    while not _queued_team_json_list.is_empty():
        _mworld_scene.create_team(_queued_team_json_list.pop_front())
