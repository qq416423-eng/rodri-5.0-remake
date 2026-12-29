# 正在坠机的修改


class_name DialogueCustomUtils


const MORALITY_VALUE_EVIL_THRESHOLD = -30

# MOD: 昙(领主英雄)的UID, 统一引用避免硬编码散落各处
const MOD_LORD_HERO_UID: String = "mod_lord_hero_0001"

# MOD: 昙与江(斯卡姊妹, 玩家伙伴/异乡漂流者)的UID列表
# 两人在王国战争恩怨惩罚中需一并排除, 否则玩家在其所属国(EDRAS)时
# 打任何国家都会因"本国正直领主惩罚"扣她们的好感
const MOD_LORD_HERO_UID_LIST: Array = ["mod_lord_hero_0001", "mod_lord_hero_0002"]

# 分团系统：临时存储巡逻区域选择
static var _temp_region_ethnicity: String = ""

# MOD: 标记玩家刚刚加入的王国code(用于对话过程中弹出对应CG, 空字符串=无)
static var _mod_just_joined_country: String = ""

# MOD: 赌物人 — 对话里选了"猜装备价格"后留下的"待开界面标记"
# 由 ModAppraiserDialogue.gd 的选项 custom_func 置位, MWorldScene 在对话结束后消费并打开赌局界面。
# 只存城市code, 不存任何界面/节点状态(与 duel_host_* 同套路)。
static var _mod_appraiser_pending_city: String = ""


# 赌物人对话选了"猜装备价格": 记下当前城市, 留给 MWorldScene 开界面
static func appraiser_request_open() -> void:
    _mod_appraiser_pending_city = GlobalTempData.get_current_location_code()


static func appraiser_has_pending_open() -> bool:
    return StringUtils.is_not_empty(_mod_appraiser_pending_city)


# 取走待开标记(读后即清, 避免下次对话误开)
static func appraiser_consume_pending_open() -> String:
    var _city: String = _mod_appraiser_pending_city
    _mod_appraiser_pending_city = ""
    return _city


static func set_temp_region_patrol_ethnicity(_ethnicity: String) -> void :
    _temp_region_ethnicity = _ethnicity


static func check_game_day_reach_60() -> bool:
    return WSData.get_system_counter() >= 60


static func check_player_has_hero(_hero_uid: String) -> bool:
    return SoldierUtils.get_json_by_hero_uid(_hero_uid).has("belong_team_code")


static func check_player_not_has_hero(_hero_uid: String) -> bool:
    return not check_player_has_hero(_hero_uid)


static func check_player_has_item_min_count(_item_uid: String, _min_count: int) -> bool:
    var _goods_list: Array = WSData.get_player_goods()
    var _total_count: int = 0
    for _goods_simple_json: Dictionary in _goods_list:
        if _goods_simple_json.item.uid == _item_uid:
            _total_count += _goods_simple_json.count
    return _total_count >= _min_count


static func get_arjes_location_name() -> String:
    var _hero_json: Dictionary = SoldierUtils.get_hero_json("minor_hero_0010")
    return WSLocationData.get_location_name(
        _hero_json.wandering_info.current_location.split(":")[0]
    )

static func update_hero_wandering_info_has_been_inquired_location(_hero_code: String, _result: bool) -> void :
    var _hero_json: Dictionary = SoldierUtils.get_hero_json(_hero_code)
    _hero_json.wandering_info.has_been_inquired_location = _result


static func has_asked_arjes_location() -> bool:
    var _hero_json: Dictionary = SoldierUtils.get_hero_json("minor_hero_0010")
    return CommonUtils.get_value(_hero_json.wandering_info, "has_been_inquired_location", false)


static func is_same_location(
    hero_uid1: String, hero_uid2: String
) -> bool:
    var _location_code_type_code1: String = WSLocationData.get_location_code_type_code(hero_uid1)
    if StringUtils.is_empty(_location_code_type_code1):
        return false

    var _location_code_type_code2: String = WSLocationData.get_location_code_type_code(hero_uid2)
    if StringUtils.is_empty(_location_code_type_code2):
        return false

    return _location_code_type_code1 == _location_code_type_code2


static func get_player_name() -> String:
    return SoldierUtils.get_player_name()


static func check_has_goods_min_quality(_goods_uid: String, _min_quality: int) -> bool:
    var _goods_simple_json_list: Array = WSData.get_player_goods()
    for _goods_simple_json: Dictionary in _goods_simple_json_list:
        if _goods_simple_json.item.uid == _goods_uid\
and CommonUtils.get_value(
                _goods_simple_json.item, "quality", 
                WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
            ) >= _min_quality:
            return true

    return false



static func find_and_get_goods_name_min_quality(_goods_uid: String, _min_quality: int) -> String:
    var _goods_simple_json: Dictionary = \
GoodsUtils.find_goods_simple_json_by_uid_and_min_quality(
            WSData.get_player_goods(), _goods_uid, _min_quality
        )
    if _goods_simple_json.size() == 0:
        return ""

    var _goods_json: Dictionary = GoodsUtils.get_json_by_simple_json(_goods_simple_json.item)
    return _goods_json.name + "·" + _goods_json.quality_name + "级"


static func exchange_forgotten_water_by_helmet_0086() -> void :

    var _pay_goods_uid: = "helmet_0086"
    var _pay_goods_simple_json: Dictionary = GoodsUtils.find_goods_simple_json_by_uid_and_min_quality(
        WSData.get_player_goods(), _pay_goods_uid, 
        WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON
    )
    if _pay_goods_simple_json.size() == 0:
        return


    GoodsUtils.subtract_goods_simple_json(
        WSData.get_player_goods(), _pay_goods_simple_json.item, 1
    )
    GlobalMessageInterface.add_lost_goods_message(_pay_goods_uid)


    GoodsUtils.add_goods(
        WSData.get_player_goods(), 
        GoodsConstants.FORGOTTEN_WATER_UID, 1
    )
    GlobalMessageInterface.add_add_goods_message(GoodsConstants.FORGOTTEN_WATER_UID)


static func exchange_forgotten_water_by_money(_cost_money: int) -> void :

    var _success = WSData.update_money( - _cost_money, true)
    if not _success:
        return


    GoodsUtils.add_goods(
        WSData.get_player_goods(), 
        GoodsConstants.FORGOTTEN_WATER_UID, 1
    )
    GlobalMessageInterface.add_add_goods_message(GoodsConstants.FORGOTTEN_WATER_UID)

static func get_b_country_name() -> String:
    var _leader_uid: String = get_b_leader_uid()
    # 强寇阵营 - 强盗boss的belong_country在存档中可能为空，直接返回名称
    if _leader_uid in ["wild_hero_0008", "wild_hero_0009", "wild_hero_0010", "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"]:
        return "强寇阵营"
    # MOD: 黑月教廷(征伐骑士) — 无国家归属, 返回阵营名
    if _leader_uid == "mod_boss_conquest_knight":
        return "黑月教廷"
    return CountryUtils.get_country_name_by_hero_uid(
        _leader_uid
    )

static func get_b_country_king_name() -> String:
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(

        get_b_leader_uid()
    )

    return SoldierUtils.get_nickname_by_hero_uid(
        CountryUtils.get_king_uid_by_country_code(_hero_json.belong_country)
    )

static func check_b_is_not_king() -> bool:
    return not check_b_is_king()

static func check_b_is_king() -> bool:
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(

        get_b_leader_uid()
    )

    return SoldierUtils.is_king(_hero_json)

static func check_player_reputation_not_enough_to_join_country() -> bool:
    return not check_player_reputation_enough_to_join_country()


static func check_player_rel_bad_to_join_country() -> bool:

    var _king_uid: String = get_b_leader_uid()
    return SoldierUtils.get_player_relation_value_int(_king_uid) <= -30


static func check_player_reputation_enough_to_join_country() -> bool:
    var _country_code: String = get_b_country_code()

    # 强寇阵营 - 固定声望要求15（兼容存档中无belong_country的情况）
    if _country_code == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
        return WSData.get_player_reputation_value_int() >= 15
    
    # 存档兼容 - 如果belong_country为空，检查是否是强盗首领
    if StringUtils.is_empty(_country_code):
        var _b_leader_uid: String = get_b_leader_uid()
        if _b_leader_uid in ["wild_hero_0008", "wild_hero_0009", "wild_hero_0010", "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"]:
            return WSData.get_player_reputation_value_int() >= 15

    var _require_reputation_value: int = CountryUtils.get_required_reputation_to_join_country(_country_code)

    return WSData.get_player_reputation_value_int() >= _require_reputation_value


static func player_join_b_kingdom() -> void :
    var _country_code: String = get_b_country_code()
    var _king_uid: String = get_b_leader_uid()

    # MOD: 黑月教廷(征伐骑士)不允许加入
    if _king_uid == "mod_boss_conquest_knight":
        return

    # 强寇阵营 - 强盗boss没有国王机制，belong_country可能为空，强制使用BLACK_FANG
    if _king_uid in ["wild_hero_0008", "wild_hero_0009", "wild_hero_0010", "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"]:
        _country_code = WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG

    CountryUtils.player_join_kingdom(_country_code)

    # 强寇阵营 - 加入后与所有王国关系设为敌对(-50)
    if _country_code == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
        for _kingdom_code in [
            WSCountryData.COUNTRY_NAME_ENUM.LUCIANA, 
            WSCountryData.COUNTRY_NAME_ENUM.EDRAS, 
            WSCountryData.COUNTRY_NAME_ENUM.DORDAR, 
            WSCountryData.COUNTRY_NAME_ENUM.HASKAL
        ]:
            GlobalCountryData.update_country_relation_value(_country_code, _kingdom_code, -50, true)

    # MOD: 标记刚刚加入的王国, 对话过程中弹出对应CG
    if _country_code in [
        WSCountryData.COUNTRY_NAME_ENUM.LUCIANA,
        WSCountryData.COUNTRY_NAME_ENUM.HASKAL,
        WSCountryData.COUNTRY_NAME_ENUM.DORDAR,
    ]:
        _mod_just_joined_country = _country_code

    SoldierUtils.plus_player_relation_value(
        _king_uid, 10
    )


    CountryUtils.plus_player_with_country_lord_relation_value_combination(
        _country_code, [
            {
                "integrity_level": HeroConstants.INTEGRITY_LEVEL_ENUM.NOBLE, 
                "value": 5, 
            }, 
            {
                "integrity_level": HeroConstants.INTEGRITY_LEVEL_ENUM.RIGHTEOUS, 
                "value": 5, 
            }, 
            {
                "integrity_level": HeroConstants.INTEGRITY_LEVEL_ENUM.NEUTRAL, 
                "value": 5, 
            }, 
        ], 
        false
    )


static func handle_player_leave_country() -> void :
    var _king_uid: String = get_b_leader_uid()
    var _player_origin_country: = SoldierUtils.get_player_belong_country()


    CountryUtils.handle_player_leave_country()


    SoldierUtils.plus_player_relation_value(
        _king_uid, -20
    )


    CountryUtils.plus_player_with_country_lord_relation_value_combination(
        _player_origin_country, [
            {
                "integrity_level": HeroConstants.INTEGRITY_LEVEL_ENUM.NOBLE, 
                "value": -15, 
            }, 
            {
                "integrity_level": HeroConstants.INTEGRITY_LEVEL_ENUM.RIGHTEOUS, 
                "value": -10, 
            }, 
            {
                "integrity_level": HeroConstants.INTEGRITY_LEVEL_ENUM.NEUTRAL, 
                "value": -5, 
            }, 
        ], 
        false
    )



# 经营支柱 M8: 受封选村规则
# 1. 国王自己封地列表里还有村庄（露西安纳照旧从自己的列表里挑），
#    但已经封给玩家的村庄不再封第二次。
# 2. 没有：从「本国无主村庄」里挑离国王城最近的一座。
#    别国的村、有小领主的村、已经是玩家的村，都不进候选。
# 候选规则本体在 EconomyFiefConstants（受封和买村共用一套），这里只拿结果并落 GlobalTempData。
static func check_b_king_has_extra_fief() -> bool:
    var _country_code: String = get_b_country_code()

    var _king_hero_uid: String = GlobalCountryData.get_king_uid_by_country_code(_country_code)
    if StringUtils.is_empty(_king_hero_uid):
        return false

    var _own_village_code_list: Array = EconomyFiefConstants.get_king_own_free_village_code_list(
        _king_hero_uid
    )
    if ArrayUtils.is_not_empty(_own_village_code_list):
        var _extra_fief_code: String = _own_village_code_list.pick_random()
        GlobalTempData.set_player_prep_fief_code(_extra_fief_code)
        return true

    var _free_village_code: String = EconomyFiefConstants.get_nearest_free_village_code(
        _country_code, _king_hero_uid
    )
    if StringUtils.is_empty(_free_village_code):
        return false

    GlobalTempData.set_player_prep_fief_code(_free_village_code)

    return true


static func player_get_fief() -> String:
    if StringUtils.is_empty(GlobalTempData.player_prep_fief_code):
        return ""

    var _fief_code: String = GlobalTempData.player_prep_fief_code

    WSData.player_get_fief(_fief_code)


    GlobalMessageInterface.add_important_message(ImportantMessageData.MESSAGE_TYPE_ENUM.GET_FIEF)

    return LocationUtils.get_location_name_by_location_code(_fief_code)

static func get_player_prep_fief_name() -> String:
    var _fief_code: String = GlobalTempData.player_prep_fief_code
    return LocationUtils.get_location_name_by_location_code(_fief_code)

# 经营支柱 M8: 买村的副作用入口
# 对话系统只能调 DialogueCustomUtils 的 static 函数（DialogueUtils / DialogueInterface 里
# custom_func 一律是 Callable(DialogueCustomUtils, ...)），所以买村从这里转发一次；
# 逻辑本体在 gd/game/dialogue/ModBuyVillageDialogue.gd，数值和文案在 EconomyFiefConstants.gd。
const MOD_BUY_VILLAGE_DIALOGUE = preload("res://gd/game/dialogue/ModBuyVillageDialogue.gd")


static func mod_buy_village_buy(
    _location_code: String, _country_code: String, _king_hero_uid: String
) -> bool:
    return MOD_BUY_VILLAGE_DIALOGUE.buy_village(_location_code, _country_code, _king_hero_uid)


# MOD: 买村成交后国王那句台词 — 买成了才说「归你了」；没买成不说
static func mod_buy_village_done_text(
    _location_code: String, _country_code: String
) -> String:
    var _bought_code: String = EconomyFiefConstants.get_bought_village_code(_country_code)
    if _bought_code == _location_code:
        var _village_name: String = LocationUtils.get_location_name_by_location_code(_location_code)
        var _price: int = EconomyFiefConstants.get_buy_price(_location_code)
        return EconomyFiefConstants.MSG_BUY_VILLAGE_DONE.format([_village_name, str(_price)])
    if StringUtils.is_not_empty(_bought_code):
        var _bought_name: String = LocationUtils.get_location_name_by_location_code(_bought_code)
        return EconomyFiefConstants.MSG_BUY_VILLAGE_LIMIT.format([_bought_name])
    return EconomyFiefConstants.MSG_BUY_VILLAGE_FAILED


# MOD: 攻占村庄 — 谁击败守军村庄属于谁，玩家分队击败则属于玩家
static func capture_village(_location_code: String, _battle_id: String, _defender_team_type: String) -> void :
    if StringUtils.is_empty(_location_code):
        return
    # 防止重复占领：使用持久化标记 mod_garrison_defeated（随存档保存）
    # 不使用 _spawned_defender_villages，因为它是 static var，存档加载后会重置为空
    var _guard_loc_data: Dictionary = LocationUtils.get_location_data(_location_code)
    if not _guard_loc_data.get("mod_garrison_defeated", false):
        return

    # 确定击败方
    var _winner_info: Dictionary = _find_battle_winner(_battle_id, _defender_team_type)

    if _winner_info.get("is_player", true):
        _capture_village_to_player_impl(_location_code)
    else:
        _capture_village_to_lord(
            _location_code,
            _winner_info.get("leader_uid", ""),
            _winner_info.get("country", "")
        )


# 查找战斗中的获胜方信息
# 返回 {"is_player": true} 或 {"is_player": false, "leader_uid": "xxx", "country": "yyy"}
static func _find_battle_winner(_battle_id: String, _defender_team_type: String) -> Dictionary:
    # 没有战斗信息时默认归属玩家（玩家战斗路径中battle_data已被删除）
    if StringUtils.is_empty(_battle_id) or not WSData.battle_data.has(_battle_id):
        return {"is_player": true}

    # 获取获胜方队伍类型
    var _winner_team_type: String = TeamUtils.get_battle_team_type_opposite(_defender_team_type)
    if StringUtils.is_empty(_winner_team_type):
        return {"is_player": true}

    var _battle_data: Dictionary = WSData.get_battle_data(_battle_id)
    var _winner_uid_list: Array = _battle_data.get(_winner_team_type, [])

    var _player_team_uid: String = ""
    var _player_node: MWTeam = WSData.get_player_team_node()
    if _player_node != null and is_instance_valid(_player_node):
        _player_team_uid = _player_node.get_uid()

    # 第一轮：检查是否有玩家或玩家分队
    for _team_uid in _winner_uid_list:
        if _team_uid == _player_team_uid:
            return {"is_player": true}
        var _team_node: MWTeam = WSData.get_team_node(_team_uid)
        if _team_node != null and is_instance_valid(_team_node):
            if _team_node.json.get("appointed_leader_uid", "") != "":
                return {"is_player": true}

    # 第二轮：找第一个非驻卫/守军的领主队伍
    for _team_uid in _winner_uid_list:
        var _team_node: MWTeam = WSData.get_team_node(_team_uid)
        if _team_node == null or not is_instance_valid(_team_node):
            continue
        if not (_team_node is MWTeamLord):
            continue
        if _team_node._is_village_garrison():
            continue
        var _leader_uid: String = _team_node.get_leader_uid()
        var _country: String = _team_node.get_belong_country()
        if not StringUtils.is_empty(_leader_uid):
            return {"is_player": false, "leader_uid": _leader_uid, "country": _country}

    # 默认归属玩家
    return {"is_player": true}


# 玩家占领村庄的内部实现
static func _capture_village_to_player_impl(_location_code: String) -> void :
    var _player_hero_uid: String = SoldierUtils.get_player_hero_uid()
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()

    # 加入玩家封地列表
    if not _player_hero_json.has("fief_info"):
        _player_hero_json.fief_info = []
    if not _player_hero_json.fief_info.has(_location_code):
        _player_hero_json.fief_info.append(_location_code)

    # 设置归属权和归属国家
    LocationUtils.update_owner_uid(_location_code, _player_hero_uid)
    LocationUtils.update_belong_country(_location_code, WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION)

    # 重置待领取收入
    LocationUtils.reset_pending_income(_location_code)

    # 刷新旗帜、国家显示、地点标签
    LocationUtils.refresh_banner_config([_location_code])
    LocationUtils.refresh_country_display(_location_code)
    GlobalLocationData.refresh_location_tag(_location_code)

    # 显示攻占消息
    GlobalMessageInterface.add_message_capture_village(_location_code)
    # MOD: 守军已被击败、村庄被攻占，重置标记
    _spawned_defender_villages.erase(_location_code)
    var _captured_loc_data: Dictionary = LocationUtils.get_location_data(_location_code)
    _captured_loc_data["mod_garrison_defeated"] = false

    # MOD: 占领后初始化城市招募列表和刷新时间
    _init_recruit_list_for_village(_location_code)


# 领主占领村庄的内部实现
# _take_back = true 时是「国王按守则收回买下的村」，消息换成「国王收回了 XX 村」
static func _capture_village_to_lord(
    _location_code: String, _lord_uid: String, _country: String, _take_back: = false
) -> void :
    # 从玩家封地列表中移除（如果之前属于玩家）
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    if _player_hero_json.has("fief_info") and _player_hero_json.fief_info.has(_location_code):
        _player_hero_json.fief_info.erase(_location_code)

    # 加入领主封地列表
    if not StringUtils.is_empty(_lord_uid):
        var _lord_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_lord_uid)
        if not _lord_json.has("fief_info"):
            _lord_json.fief_info = []
        if not _lord_json.fief_info.has(_location_code):
            _lord_json.fief_info.append(_location_code)

    # 设置归属权和归属国家（过滤空国家和NONE）
    LocationUtils.update_owner_uid(_location_code, _lord_uid)
    if not StringUtils.is_empty(_country) and _country != WSCountryData.COUNTRY_NAME_ENUM.NONE:
        LocationUtils.update_belong_country(_location_code, _country)

    # 重置待领取收入
    LocationUtils.reset_pending_income(_location_code)

    # 刷新旗帜、国家显示、地点标签
    LocationUtils.refresh_banner_config([_location_code])
    LocationUtils.refresh_country_display(_location_code)
    GlobalLocationData.refresh_location_tag(_location_code)

    # 显示消息: 守则收回走「国王收回了 XX 村」，其他情况还是攻占
    if _take_back:
        GlobalMessageInterface.add_message_king_take_back_village(_location_code)
    else:
        GlobalMessageInterface.add_message_capture_village(_location_code)
    # MOD: 守军已被击败、村庄被攻占，重置标记
    _spawned_defender_villages.erase(_location_code)
    var _captured_loc_data: Dictionary = LocationUtils.get_location_data(_location_code)
    _captured_loc_data["mod_garrison_defeated"] = false

    # MOD: 初始化城市招募列表（领主占领后也需要正常招募列表）
    _init_recruit_list_for_village(_location_code)


# 村庄占领后初始化招募列表
static func _init_recruit_list_for_village(_location_code: String) -> void :
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    # 清除可能残留的私卫
    var _clean_recruit: Array = []
    if _city_data.has("recruit"):
        for _entry in _city_data["recruit"]:
            if _entry is Dictionary and _entry.get("uid", "") == "mod_player_guard":
                continue
            # MOD修复: 治愈历史残留的白板招募条目（缺少 living_status/装备等字段，
            # 导致显示为无装备白板且招募后不进队伍）。repair_simple_json 只补缺失字段，安全。
            if _entry is Dictionary and not _entry.has("living_status"):
                SoldierUtils.repair_simple_json(_entry)
            _clean_recruit.append(_entry)
    # 如果招募列表为空，生成初始士兵
    if _clean_recruit.is_empty():
        var _recruit_config = LocationUtils._get_recruit_config(_city_data)
        var _random_config: Dictionary = {}
        if _recruit_config.has("common"):
            for _key in _recruit_config.common.keys():
                _random_config[_key] = _recruit_config.common.get(_key)
        for _i in range(10):
            var _soldier_uid = CommonUtils.random_item_weight(_random_config)
            if _soldier_uid != null:
                # MOD修复: 必须调用 repair_simple_json 物化 random_part 装备、
                # 设置 living_status/htype/hair/body，否则士兵会显示为无装备白板，
                # 且因缺少 living_status 而不会出现在队伍列表中（与 WSLocationData.recruit_add 一致）
                var _item_json: Dictionary = {"uid": _soldier_uid}
                SoldierUtils.repair_simple_json(_item_json)
                _clean_recruit.append(_item_json)
    _city_data["recruit"] = _clean_recruit
    # 重置招募刷新时间，让下次刷新从头开始
    var _player_team_json: Dictionary = TeamUtils.get_player_team_json()
    # MOD修复: 原代码字段名写反了("refresh_time_recruit"应为"recruit_refresh_time")，
    # 导致 has() 永远返回 false，刷新时间从未被记录。
    if not _player_team_json.has("recruit_refresh_time"):
        _player_team_json["recruit_refresh_time"] = {}
    _player_team_json["recruit_refresh_time"][_location_code] = WSData.system_counter


static func update_meet_time() -> void :

    var _meet_hero_uid: String = get_b_leader_uid()
    SoldierUtils.update_meet_time(_meet_hero_uid)


static func check_is_first_meet() -> bool:

    var _meet_hero_uid: String = get_b_leader_uid()
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_meet_hero_uid)
    return not _hero_json.has("meet_time")

static func get_player_country_name() -> String:
    var _country_code: String = SoldierUtils.get_player_belong_country()
    return CountryUtils.get_country_name_by_country_code(_country_code)


static func get_player_country_rel_elite_unit_tree_name() -> String:
    var _country_code: String = SoldierUtils.get_player_belong_country()
    var _elite_unit_tree_code: = WSCountryData.get_elite_unit_tree_code_by_country_code(_country_code)
    return SoldierUtils.get_unit_tree_name_by_code(_elite_unit_tree_code)


static func is_b_lord() -> bool:
    var _b_origin_location_code: String = GlobalTempData.b_team_dialogue_info.origin_location_code
    return SoldierUtils.is_player_owned_location(_b_origin_location_code)

static func allow_battle_help_team(_team_type_enum: String) -> bool:
    var _battle_id: String = GlobalTempData.b_team_dialogue_info.battle_id
    if not WSData.has_battle_id(_battle_id):
        return false
    var side := TeamUtils.appointed_battle_side(_battle_id)
    if side != "":
        return side == _team_type_enum

    # 强寇阵营修改：玩家加入强寇后，只能加入盗贼方或强寇领主(Boss)方战斗
    if player_is_in_black_fang():
        var _team_node = BattleUtils.get_origin_team_node(_battle_id, _team_type_enum)
        if _team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER:
            return true
        if _team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.LORD and \
_team_node.get_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
            return true
        return false

    var _team1_rel_enum: MWTeamConstants.TEAM_REL_TYPE_ENUM\
= TeamUtils.get_team_rel_enum(
            _battle_id, TeamUtils.get_player_team_node(), 
            MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1
        )
    var _team2_rel_enum: MWTeamConstants.TEAM_REL_TYPE_ENUM\
= TeamUtils.get_team_rel_enum(
            _battle_id, TeamUtils.get_player_team_node(), 
            MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2
        )

    if _team1_rel_enum == _team2_rel_enum:
        return false

    var _compare_rel_enum: = _team2_rel_enum
    if _team_type_enum == MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2:
        _compare_rel_enum = _team1_rel_enum

    return _compare_rel_enum == MWTeamConstants.TEAM_REL_TYPE_ENUM.HOSTILE

static func get_team_name_by_battle_team_type_enum(_team_type_enum: String) -> String:
    var _battle_id: String = GlobalTempData.b_team_dialogue_info.battle_id
    return BattleUtils.get_origin_team_node(_battle_id, _team_type_enum).get_team_name()


static func player_no_belong_country() -> bool:
    var _belong_country: String = SoldierUtils.get_player_belong_country()
    if not (StringUtils.is_empty(_belong_country) or _belong_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION):
        return false
    # MOD: 黑月教廷(征伐骑士)不允许加入
    if get_b_leader_uid() == "mod_boss_conquest_knight":
        return false
    return true


static func player_can_join_black_fang() -> bool:
    var _belong_country: String = SoldierUtils.get_player_belong_country()
    # 没有阵营 或 只有玩家派系标记，可以加入
    if StringUtils.is_empty(_belong_country) \
    or _belong_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION \
    or _belong_country == WSCountryData.COUNTRY_NAME_ENUM.NONE:
        return true
    # 已经在强寇阵营，不能重复加入
    if _belong_country == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
        return false
    # 已经有其他阵营，不能加入
    return false

static func player_is_in_black_fang() -> bool:
    var _belong_country: String = SoldierUtils.get_player_belong_country()
    return _belong_country == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG

static func player_leave_black_fang() -> void:
    var _king_uid: String = get_b_leader_uid()
    var _player_origin_country: String = SoldierUtils.get_player_belong_country()
    
    # 只有当前在强寇阵营才能退出
    if _player_origin_country != WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
        return
    
    CountryUtils.handle_player_leave_country()
    
    # 与当前首领减关系
    SoldierUtils.plus_player_relation_value(_king_uid, -20)
    
    # 与所有强寇阵营首领减关系
    for _hero_uid in ["wild_hero_0008", "wild_hero_0009", "wild_hero_0010", "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"]:
        if _hero_uid != _king_uid:
            SoldierUtils.plus_player_relation_value(_hero_uid, -10, false)


static func get_player_reputation_value_int() -> int:
    return SoldierUtils.get_player_reputation_value_int()


static func get_join_country_need_reputation_value() -> int:
    var _country_code: String = get_b_country_code()

    # 强寇阵营 - 固定声望要求15（兼容存档中无belong_country的情况）
    if _country_code == WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG:
        return 15
    
    # 存档兼容 - 如果belong_country为空，检查是否是强盗首领
    if StringUtils.is_empty(_country_code):
        var _b_leader_uid: String = get_b_leader_uid()
        if _b_leader_uid in ["wild_hero_0008", "wild_hero_0009", "wild_hero_0010", "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"]:
            return 15

    return CountryUtils.get_required_reputation_to_join_country(_country_code)


static func compute_extort_amount() -> int:
    return int(GlobalTempData.b_team_dialogue_info.money)


static func get_b_origin_location_owner_or_king_nickname() -> String:
    var _location_code: String = GlobalTempData.b_team_dialogue_info.origin_location_code
    return SoldierUtils.get_nickname_by_hero_uid(LocationUtils.get_location_owner_or_king_uid(_location_code))


static func player_receive_extort_amount() -> void :
    var _money: int = compute_extort_amount()
    WSData.update_money(_money, true)


    TeamUtils.plus_team_money(GlobalTempData.b_team_dialogue_info.uid, - _money)


static func is_player_weaker_than_b_team() -> bool:





    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(
        GlobalTempData.b_team_dialogue_info.uid
    )

    return TeamUtils.is_power_than(_b_team_node, TeamUtils.get_player_team_node())



static func handle_player_extort_hostility_relation_change() -> void :
    var _origin_location_code: String = GlobalTempData.b_team_dialogue_info.origin_location_code
    LocationUtils.handle_location_and_owner_relation_change(
        _origin_location_code, 

        -5, 

        -5, 

        [-20, 20]
    )


    TeamUtils.event_log_was_extorted_by_player(GlobalTempData.b_team_dialogue_info.uid)


    SoldierUtils.plus_player_morality_value(-2)




static func handle_player_attack_caravan_hostility_relation_change() -> void :
    var _origin_location_code: String = GlobalTempData.b_team_dialogue_info.origin_location_code
    var _location_owner_hero_uid: String = LocationUtils.handle_location_and_owner_relation_change(
        _origin_location_code, -10, -10, [-40, 40]
    )


    var _location_country_code: String = LocationUtils.get_belong_country(_origin_location_code)
    # 排除斯卡姊妹(昙/江) — 玩家伙伴/异乡漂流者不参与本地王国恩怨
    # (她们正直等级RIGHTEOUS属honorable名单, 否则打EDRAS商队也会扣其好感)
    CountryUtils.handle_player_country_npc_relation_change(
        _location_country_code, -3, [_location_owner_hero_uid] + MOD_LORD_HERO_UID_LIST, [-20, 20]
    )


    SoldierUtils.plus_player_morality_value(-5)

static func event_log_last_meet_time() -> void :
    TeamUtils.event_log_update_last_meet_time(GlobalTempData.b_team_dialogue_info.uid)


static func has_met_player_before() -> bool:
    return TeamUtils.has_met_player_before(GlobalTempData.b_team_dialogue_info.uid)


static func was_extorted_by_player() -> bool:
    return TeamUtils.was_extorted_by_player(GlobalTempData.b_team_dialogue_info.uid)

static func has_not_been_extorted_by_player() -> bool:
    return not was_extorted_by_player()


static func is_same_country_as_player() -> bool:
    var _player_belong_country: String = TeamUtils.get_player_team_node().get_belong_country()
    if _player_belong_country == WSCountryData.COUNTRY_NAME_ENUM.NONE:
        return false

    return _player_belong_country == TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid).get_belong_country()

static func is_not_same_country_as_player() -> bool:
    return not is_same_country_as_player()


static func can_show_gift_equipment_option() -> bool:
    if not is_same_country_as_player():
        return false
    var _goods_list: Array = WSData.get_player_goods()
    for _goods_simple_json: Dictionary in _goods_list:
        var _item_json: Dictionary = _goods_simple_json.item
        if _item_json.has("lock") and _item_json.lock:
            continue
        var _goods_data: Dictionary = GoodsUtils.get_json_by_simple_json(_item_json, null)
        if not _goods_data.has("star"):
            continue
        if _goods_data.star >= 5:
            return true
    return false


static func handle_gift_equipment_to_lord() -> void:
    var _target_hero_uid: String = ""
    if GlobalTempData.b_team_dialogue_info.has("leader_uid"):
        _target_hero_uid = GlobalTempData.b_team_dialogue_info.leader_uid
    elif GlobalTempData.b_team_dialogue_info.has("uid"):
        _target_hero_uid = GlobalTempData.b_team_dialogue_info.uid
    
    if StringUtils.is_empty(_target_hero_uid):
        return
    
    var _goods_list: Array = WSData.get_player_goods()
    var _available_equipments: Array = []
    
    for _goods_simple_json: Dictionary in _goods_list:
        var _item_json: Dictionary = _goods_simple_json.item
        if _item_json.has("lock") and _item_json.lock:
            continue
        var _goods_data: Dictionary = GoodsUtils.get_json_by_simple_json(_item_json, null)
        if not _goods_data.has("star"):
            continue
        if _goods_data.star >= 5:
            _available_equipments.append({
                "goods_simple_json": _goods_simple_json, 
                "star": _goods_data.star, 
                "name": _goods_data.name, 
            })
    
    if _available_equipments.size() == 0:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.GIFT_FAILED)
        return
    
    var _selected: Dictionary = _available_equipments.pick_random()
    var _star: int = _selected.star
    var _relation_plus: int = 4 if _star == 5 else 9
    
    GoodsUtils.subtract_goods_by_uid(_goods_list, _selected.goods_simple_json.item.uid, 1)
    WSData.save_my_goods(_goods_list)
    
    var _pre_relation: int = SoldierUtils.get_player_relation_value_int(_target_hero_uid)
    SoldierUtils.plus_player_relation_value(_target_hero_uid, _relation_plus)
    var _current_relation: int = SoldierUtils.get_player_relation_value_int(_target_hero_uid)
    
    GlobalMessageInterface.add_hero_relation_value_change_message(_target_hero_uid, _pre_relation, _current_relation)

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.GIFT_EQUIPMENT_TO_LORD_SUCCESS)


static func can_show_gift_money_to_merchant() -> bool:
    return is_same_country_as_player()


static func handle_gift_money_to_merchant() -> void:
    if WSData.get_money() < 2500:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.INSUFFICIENT_FUNDS)
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.GIFT_FAILED)
        return
    
    WSData.update_money(-2500, true)
    
    var _meet_team_uid: String = GlobalTempData.b_team_dialogue_info.uid
    var _meet_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(_meet_team_uid)
    var _origin_location_code: String = _meet_team_node.get_origin_location_code()
    
    LocationUtils.plus_player_relation_value(_origin_location_code, 1)

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.GIFT_MONEY_SUCCESS)


static func can_show_gift_equipment_to_villager() -> bool:
    return is_same_country_as_player()


static func handle_gift_equipment_to_villager() -> void:
    var _goods_list: Array = WSData.get_player_goods()
    var _available_equipments: Array = []
    
    for _goods_simple_json: Dictionary in _goods_list:
        var _item_json: Dictionary = _goods_simple_json.item
        if _item_json.has("lock") and _item_json.lock:
            continue
        var _goods_data: Dictionary = GoodsUtils.get_json_by_simple_json(_item_json, null)
        if not _goods_data.has("star"):
            continue
        if _goods_data.star == 3:
            _available_equipments.append({
                "goods_simple_json": _goods_simple_json, 
                "name": _goods_data.name, 
            })
    
    if _available_equipments.size() < 6:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.INSUFFICIENT_GOODS)
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.GIFT_FAILED)
        return
    
    _available_equipments.shuffle()
    var _gift_count: int = 6
    
    for _i in range(_gift_count):
        var _selected: Dictionary = _available_equipments[_i]
        GoodsUtils.subtract_goods_by_uid(_goods_list, _selected.goods_simple_json.item.uid, 1)
    
    WSData.save_my_goods(_goods_list)
    
    var _player_belong_country: String = TeamUtils.get_player_team_node().get_belong_country()
    var _city_code_list: Array = WSLocationData.get_city_code_list()
    for _city_code: String in _city_code_list:
        if LocationUtils.get_belong_country(_city_code) == _player_belong_country:
            LocationUtils.plus_player_relation_value(_city_code, 1)

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.GIFT_EQUIPMENT_TO_VILLAGER_SUCCESS)


static func has_not_been_extorted_by_player_and_not_same_country() -> bool:
    return has_not_been_extorted_by_player() and is_not_same_country_as_player()


static func is_player_infamous() -> bool:
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    return _player_hero_json.morality_value <= MORALITY_VALUE_EVIL_THRESHOLD and _player_hero_json.reputation_value >= 200

static func has_met_player_before_and_player_infamous() -> bool:
    return has_met_player_before() and is_player_infamous()


static func relation_value_le(_value: int) -> bool:
    var _meet_team_uid: String = GlobalTempData.b_team_dialogue_info.uid
    var _meet_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(_meet_team_uid)
    var _team_role: MWTeamConstants.TEAM_ROLE_ENUM = _meet_team_node.get_team_role()

    var _relation_value: int = 0.0

    if [
        MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, 
        MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY
    ].has(_team_role):
        _relation_value = LocationUtils.get_player_relation_value_int(
            _meet_team_node.get_origin_location_code()
        )
    elif _team_role == MWTeamConstants.TEAM_ROLE_ENUM.LORD:
        _relation_value = SoldierUtils.get_player_relation_value(_meet_team_node.get_leader_uid())

    return _relation_value <= _value


static func get_player_attack_lord_content(_meet_lord_type_enum: LordConstants.MEET_LORD_TYPE_ENUM) -> String:
    var _morality_value = SoldierUtils.get_player_morality_value_int()
    match _meet_lord_type_enum:
        LordConstants.MEET_LORD_TYPE_ENUM.MEET_BY_ATTENDANT:
            if _morality_value < 0:
                return [
                    "告诉你的主子, 既然他不愿张嘴说话, 那就让他/她用惨叫声来代替吧. 兄弟们, 上!", 
                    "兄弟们, 这次的目标是马车里的金币和那颗高傲的头颅.", 
                    "你主子的这身甲胄真漂亮, 可惜很快就要被血染红了."
                ].pick_random()
            else:
                return [
                    "你的主子很快就会后悔没有亲自来接见我, 弟兄们，把那面傲慢的旗帜给我扯下来!", 
                    "你的主子在高位上坐得太久了, 已经忘了鲜血是什么颜色. 我来帮他/她回忆一下.", 
                ].pick_random()
        LordConstants.MEET_LORD_TYPE_ENUM.MEET_PERSONALLY:
            if _morality_value < 0:
                return [
                    "别怪我, 要怪就怪你这颗脑袋太值钱了. 动手!", 
                ].pick_random()
            else:
                return [
                    "你的废话太多了. 兄弟们, 送他们上路.", 
                    "在罗德里, 只有强者能活下去. 得罪了."
                ].pick_random()

    return "准备受死吧"


static func handle_player_attack_lord() -> void :
    var _target_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    var _player_team_node: MWTeam = TeamUtils.get_player_team_node()

    var _country_rel_value: int = CountryUtils.get_country_rel_value(_player_team_node, _target_team_node)

    # MOD: 无阵营目标(如黑月教廷)不触发宣战机制
    var _target_country: String = _target_team_node.get_belong_country()
    if StringUtils.is_empty(_target_country):
        return

    if _country_rel_value >= 0:



        CountryUtils.handle_country_change_to_war(
            _target_team_node.get_belong_country(), _player_team_node.get_belong_country()
        )

        GlobalMessageInterface.add_message_player_become_hostile_to_country(
            _target_team_node.get_belong_country()
        )


        if _player_team_node.get_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:

            var _player_country_king_uid: String = CountryUtils.get_king_uid_by_country_code(_player_team_node.get_belong_country())
            SoldierUtils.plus_player_relation_value(
                _player_country_king_uid, -20
            )


            CountryUtils.plus_player_with_country_lord_relation_value(
                _player_team_node.get_belong_country(), 
                [
                    HeroConstants.INTEGRITY_LEVEL_ENUM.NOBLE, 
                    HeroConstants.INTEGRITY_LEVEL_ENUM.RIGHTEOUS, 
                    HeroConstants.INTEGRITY_LEVEL_ENUM.NEUTRAL
                ], 
                -10, false, MOD_LORD_HERO_UID_LIST
            )


        SoldierUtils.plus_player_relation_value(
            _target_team_node.get_leader_uid(), -30
        )
        # 排除斯卡姊妹(昙/江) — 玩家伙伴/异乡漂流者, 不参与本地王国战争恩怨
        var _exclude_hero_uid_list: = [_target_team_node.get_leader_uid()] + MOD_LORD_HERO_UID_LIST


        var _target_country_king_uid: String = CountryUtils.get_king_uid_by_country_code(_target_team_node.get_belong_country())
        SoldierUtils.plus_player_relation_value(
            _target_country_king_uid, -20, 
            true, [-100, 100], 
            _exclude_hero_uid_list
        )


        CountryUtils.plus_player_with_country_lord_relation_value(
            _target_team_node.get_belong_country(), 
            [
                HeroConstants.INTEGRITY_LEVEL_ENUM.NOBLE, 
                HeroConstants.INTEGRITY_LEVEL_ENUM.RIGHTEOUS, 
                HeroConstants.INTEGRITY_LEVEL_ENUM.NEUTRAL
            ], 
            -10, false, _exclude_hero_uid_list
        )



    else:

        SoldierUtils.plus_player_relation_value(
            _target_team_node.get_leader_uid(), -5
        )


# MOD: 攻击驻卫者/守军 — 代价与攻击国王一样
# 与攻击领主区别: 王好感-50(非-20), 普通领主-20(非-10), 无target leader关系变化
# 惩罚只在"和平→战争"首次进攻时触发(与原版handle_player_attack_lord结构一致)。
# 之前惩罚在宣战判断外面, 已处战争状态时每次进攻仍重复扣
# (本国王-50/目标国王-50/两国全部正直领主-20 ×N次 → 全国领主关系瞬间清底, 扣除异常)。
# 驻卫对话触发条件本就是"与王国敌对/声望低"(几乎总是已宣战状态), 故修复影响明显。
# 战争状态下每次进攻仍扣被攻打方国王-40(敌意随进攻加深);
# 全国领主仍只在首次宣战时扣一次。
# 巫女(昙)是玩家伙伴/异乡漂流者(mod_lord_hero_0001, integrity=RIGHTEOUS),
# 不参与本地王国战争恩怨 — 从两国领主惩罚中排除, 否则玩家在其所属国(EDRAS)时
# 打任何国家都会因"本国正直领主惩罚"扣她好感(和谁打都扣巫女的根源)。
static func handle_player_attack_guard() -> void :
    var _target_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    var _player_team_node: MWTeam = TeamUtils.get_player_team_node()

    if _target_team_node == null or not is_instance_valid(_target_team_node):
        return
    if _player_team_node == null or not is_instance_valid(_player_team_node):
        return

    # MOD: 无阵营目标(如黑月教廷)不触发宣战机制
    var _target_country: String = _target_team_node.get_belong_country()
    if StringUtils.is_empty(_target_country):
        return

    var _country_rel_value: int = CountryUtils.get_country_rel_value(_player_team_node, _target_team_node)

    if _country_rel_value >= 0:
        # 和平→战争 首次进攻: 宣战 + 全额惩罚(只此一次)
        CountryUtils.handle_country_change_to_war(
            _target_team_node.get_belong_country(), _player_team_node.get_belong_country()
        )
        GlobalMessageInterface.add_message_player_become_hostile_to_country(
            _target_team_node.get_belong_country()
        )

        # 玩家本国惩罚 (如果玩家有本国)
        if _player_team_node.get_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
            var _player_country_king_uid: String = CountryUtils.get_king_uid_by_country_code(_player_team_node.get_belong_country())
            SoldierUtils.plus_player_relation_value(_player_country_king_uid, -50)
            CountryUtils.plus_player_with_country_lord_relation_value(
                _player_team_node.get_belong_country(), 
                [
                    HeroConstants.INTEGRITY_LEVEL_ENUM.NOBLE, 
                    HeroConstants.INTEGRITY_LEVEL_ENUM.RIGHTEOUS, 
                    HeroConstants.INTEGRITY_LEVEL_ENUM.NEUTRAL
                ], 
                -20, false, MOD_LORD_HERO_UID_LIST
            )

        # 目标国惩罚
        var _target_country_king_uid: String = CountryUtils.get_king_uid_by_country_code(_target_team_node.get_belong_country())
        SoldierUtils.plus_player_relation_value(_target_country_king_uid, -50, true, [-100, 100])
        CountryUtils.plus_player_with_country_lord_relation_value(
            _target_team_node.get_belong_country(), 
            [
                HeroConstants.INTEGRITY_LEVEL_ENUM.NOBLE, 
                HeroConstants.INTEGRITY_LEVEL_ENUM.RIGHTEOUS, 
                HeroConstants.INTEGRITY_LEVEL_ENUM.NEUTRAL
            ], 
            -20, false, MOD_LORD_HERO_UID_LIST
        )

    else:
        # 战争状态下每次进攻仍扣被攻打方国王-40(敌意随进攻加深)
        var _target_king_uid_at_war: String = CountryUtils.get_king_uid_by_country_code(_target_team_node.get_belong_country())
        SoldierUtils.plus_player_relation_value(_target_king_uid_at_war, -40, true, [-100, 100])


static func handle_player_cancel_attack_lord() -> void :
    SoldierUtils.plus_player_relation_value(

        get_b_leader_uid(), 
        -5
    )


# MOD: 昙逃跑机制 - 玩家选择进攻时, 昙以3.3倍速逃跑(30秒)
static func handle_mod_lord_flee_from_player() -> void :
    var _target_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    var _player_team_node: MWTeam = TeamUtils.get_player_team_node()

    if _target_team_node == null or not is_instance_valid(_target_team_node):
        return
    if _player_team_node == null or not is_instance_valid(_player_team_node):
        return

    # 防止领主立即回头攻击玩家
    _target_team_node.will_attack_player_counter = 60 * 30
    _target_team_node.will_attack_player = false

    # MOD: 逃跑速度3.3倍, 持续30秒
    _target_team_node.flee_speed_boost_mult = 3.3
    _target_team_node.flee_speed_boost_counter = 60 * 30

    print("[ModFlee] 昙逃跑: 速度3.3倍, 持续30秒")


# MOD: 昙闲聊 — 每2天可闲聊一次
static var _mod_last_chat_day: float = -999.0
static var _mod_chat_round_count: int = 0
const MOD_CHAT_MAX_ROUNDS: int = 3

# MOD: 话题池轮换 — 每次闲聊切换到不同的话题池
# Pool A(0): 斯卡城近况/海与灯塔/守城岁月/你我之间/心意
# Pool B(1): 天气与季节/渔港见闻/茶与闲话/剑与往事/灯下心事
# Pool C(2): 城墙夜话/海鸥与信/节庆与日常/你眼中的我/未说出口
static var _mod_chat_pool_index: int = 2  # 初始为2, 第一次闲聊advance后变为0(Pool A)

# 保留此变量声明以确保向后兼容(旧版MWorldScene.gd可能引用它)
# 新版闲聊逻辑在ModLordHero0001Dialogue.gd中直接处理, 不再使用此flag
static var _mod_chat_pending: bool = false

# 检查是否可以闲聊(距上次闲聊>=2天)
static func can_mod_chihiro_chat() -> bool:
    return WSData.system_counter - _mod_last_chat_day >= 2.0


# MOD: 获取当前话题池索引 (0=A, 1=B, 2=C)
static func get_mod_chat_pool_index() -> int:
    return _mod_chat_pool_index


# MOD: 闲聊入口 — 结算基础+1关系值并刷新冷却
# c 修复: 原为空操作(no-op), 导致"深入聊聊"零成本预览漏洞
# 玩家点击"闲聊"即锁定本轮冷却(+1基础好感), 子选项仅叠加delta值
# 防止原来"闲聊按钮+告辞"双重结算+1的bug, 同时堵住零成本预览漏洞
static func mod_chihiro_chat_enter() -> void:
    # 不再在入口+1, 好感完全由选项的_value决定
    # 冷却锁定防止同一天重复聊天
    if not can_mod_chihiro_chat():
        return
    _mod_last_chat_day = WSData.system_counter
    _mod_chat_round_count = 0
    # 每次新闲聊切换话题池 A→B→C→A...
    _mod_chat_pool_index = (_mod_chat_pool_index + 1) % 3


# MOD: 闲聊结束时切换到下一个话题池
# 每次闲聊结束后, 池索引+1, 循环: A→B→C→A→B→C...
static func advance_mod_chat_pool() -> void:
    _mod_chat_pool_index = (_mod_chat_pool_index + 1) % 3


# MOD: 闲聊完成 — 结算基础+1关系值并刷新冷却
# 用于"告辞"选项, 确保每次闲聊(每2天)只加一次基础好感
# 注意: 只在冷却结束后才+1, 避免同一轮多次触发
static func mod_chihiro_chat_complete_with_base() -> void:
    if not can_mod_chihiro_chat():
        return
    SoldierUtils.plus_player_relation_value(MOD_LORD_HERO_UID, 1.0)
    _mod_last_chat_day = WSData.system_counter


# MOD: 闲聊分支选项通用回调 — 调整昙好感度(支持正负值)
# 通过params传入: [_value] 如 [-2] 表示扣2好感, [+5] 表示加5好感
# 用于各话题分支中"隐性扣好感"和"加好感"选项的统一处理
# 数值约定: +5(高质量选项) / +3(优质选项) / +1(普通正向) / 0(中性) / -1(隐性轻度扣分) / -2(隐性重度扣分)
# 注意: 不再判断冷却, 仅由选项触发, 冷却由本函数统一控制
static func mod_chihiro_chat_option_adjust_relation(_value: float) -> void:
    SoldierUtils.plus_player_relation_value(MOD_LORD_HERO_UID, _value)


# MOD: 检查是否可以继续深入聊聊
# e: 移除轮次限制, 玩家可以无限聊天, 由冷却(2天)控制节奏
static func can_mod_chihiro_continue_chat() -> bool:
    return true


# MOD: 闲聊分支选项结算 — 调整好感度(支持正负值)并自动结算基础+1
# c: 已弃用, 保留向后兼容 — 新流程由 mod_chihiro_chat_enter 锁定基础+1,
# 子选项改用 mod_chihiro_chat_option_adjust_relation 仅叠加delta
# 旧流程: 一次闲聊选一个子选项, 触发: 基础+1 + 子选项值, 冷却由本函数管理
static func mod_chihiro_chat_option_settle(_value: float) -> void:
    if not can_mod_chihiro_chat():
        return
    # 基础+1 (闲聊奖励)
    SoldierUtils.plus_player_relation_value(MOD_LORD_HERO_UID, 1.0)
    # 子选项加减 (可能为负数)
    mod_chihiro_chat_option_adjust_relation(_value)
    # 刷新冷却
    _mod_last_chat_day = WSData.system_counter


# 保留旧函数名以确保向后兼容(老调用方可能还在引用)
# 新版逻辑统一用 mod_chihiro_chat_complete_with_base / mod_chihiro_chat_option_settle
static func mod_chihiro_chat_increase_relation() -> void:
    mod_chihiro_chat_complete_with_base()


# MOD: 好感阶段衔接
# 玩家跨过 10/30/45/60/70/80/100 好感阈值时, 下一次闲聊开场插入"昙的微妙变化"独白
# 升级: 从 4 档(30/60/80/100) 扩为 7 档, 让阶段起伏更细腻、衔接更自然
# 用静态变量记录上次已播报的最高档位
# 10 档: 昙开始记住玩家, 多说一两句
# 30 档: 昙变得容易脸红, 说话更带情绪
# 45 档: 昙的傲娇+嘴硬心软成形, 口头禅固定
# 60 档: 昙开始有肢体距离感变化(走近/退后/盯)
# 70 档: 昙嘴里拒绝但行动接受(比如等你来/给你留位置)
# 80 档: 昙开始"默认你在身边"+暧昧肢体暗示+吃醋暗示
# 100 档: 昙主动靠近, 恋人未满感拉满
static var _mod_last_announced_stage: int = 0

# 返回当前应该播报的阶段独白, 若无需播报则返回空数组
# 调用方传入当前好感度, 内部比对 _mod_last_announced_stage
static func get_mod_chat_stage_intro_clist(_current_rel: int) -> Array:
    var _current_stage: int = _resolve_stage(_current_rel)
    if _current_stage <= _mod_last_announced_stage:
        return []
    _mod_last_announced_stage = _current_stage
    # 跨过哪一档, 就播报那一档的独白
    if _current_stage == 10:
        return [
            "(听见脚步声, 我抬眼看了看你, 又低下头) ...哦, 来了。茶温着, 坐吧。",
        ]
    elif _current_stage == 30:
        return [
            "(今天看见你来, 我...我居然有点紧张? ...啧, 一定是海风太凉, 让我有点不正常。下次你慢点走, 我好...好准备茶。)",
        ]
    elif _current_stage == 45:
        return [
            "(听见你的声音, 我不自觉地摸了摸耳根) ...啧, 你来得越来越勤了。才、才不是期待你来, 是茶喝不完! 你少得意!",
        ]
    elif _current_stage == 60:
        return [
            "(今天你又来了。啧, 我发现我...开始数日子了。从哪天开始数的, 我不说。...你别用那种眼神看我! 我只是闲着没事, 数数而已! 茶温着, 坐下。)",
        ]
    elif _current_stage == 70:
        return [
            "(看着你走近, 我往后退了半步, 又停住了) ...你今天来得太近了! 我没躲! ...行吧, 坐。茶我刚才泡的, 不是为你, 是我自己要喝。...哼, 别笑。)",
        ]
    elif _current_stage == 80:
        return [
            "(看着你, 我愣了一下, 然后把茶推到你常坐的位置) ...这个位置, 以后就是你的。我、我不是特意的! 是那里风水好! ...啧, 今天风有点凉, 你...你过来一点, 坐近些, 我好...好倒茶。)",
        ]
    elif _current_stage == 100:
        return [
            "(看见你的瞬间, 我没说话, 走过去轻轻拉了一下你的袖子) ...你来了。茶一直在等你。哼, 不是我等, 是茶等。...你坐这里。)",
        ]
    return []


# 解析当前好感度对应的"阶段"
# 阶段以跨过阈值的最大值计: 0/10/30/45/60/70/80/100
static func _resolve_stage(_rel: int) -> int:
    if _rel >= 100:
        return 100
    if _rel >= 80:
        return 80
    if _rel >= 70:
        return 70
    if _rel >= 60:
        return 60
    if _rel >= 45:
        return 45
    if _rel >= 30:
        return 30
    if _rel >= 10:
        return 10
    return 0


# 重置阶段播报(用于迁移/重置)
static func reset_mod_chat_stage_announcement() -> void:
    _mod_last_announced_stage = 0


# MOD: 获取当前好感阶段(0/10/30/45/60/70/80/100), 用于选项回复差异化
static func get_mod_chat_stage(_current_rel: int) -> int:
    return _resolve_stage(_current_rel)


# MOD: 昙床弩制作任务
# 状态: 0=未触发, 1=已提交材料制作中, 2=已完成(可领取)
# FIX-B: 弩车任务进度改存 WSData.mod_crossbow_quest_data ——
# static var 不参与存档序列化，旧写法每次读档都回到 0=未触发，任务进度归零
static func _crossbow_data() -> Dictionary:
    if not(WSData.mod_crossbow_quest_data is Dictionary):
        WSData.mod_crossbow_quest_data = {}
    return WSData.mod_crossbow_quest_data

static func get_mod_crossbow_quest_state() -> int:
    return int(_crossbow_data().get("state", 0))

static func get_mod_crossbow_quest_start_day() -> float:
    return float(_crossbow_data().get("start_day", -999.0))

static func set_mod_crossbow_quest_state(_state: int) -> void :
    _crossbow_data()["state"] = _state

static func set_mod_crossbow_quest_start_day(_day: float) -> void :
    _crossbow_data()["start_day"] = _day

const MOD_CROSSBOW_QUEST_NEED_DAY: float = 10.0
const MOD_CROSSBOW_SOLDIER_UID: String = "regular_soldier_0052"
const MOD_CROSSBOW_NEED_WOOD: int = 30
const MOD_CROSSBOW_NEED_COPPER: int = 2
const MOD_CROSSBOW_NEED_IRON: int = 2
const MOD_CROSSBOW_NEED_MONEY: int = 800
const MOD_CROSSBOW_WOOD_UID: String = "commodity_0013"
const MOD_CROSSBOW_COPPER_UID: String = "commodity_0001"
const MOD_CROSSBOW_IRON_UID: String = "commodity_0002"

# 检查玩家是否有足够的材料
static func mod_check_crossbow_materials() -> bool:
    if not check_player_has_item_min_count(MOD_CROSSBOW_WOOD_UID, MOD_CROSSBOW_NEED_WOOD):
        return false
    if not check_player_has_item_min_count(MOD_CROSSBOW_COPPER_UID, MOD_CROSSBOW_NEED_COPPER):
        return false
    if not check_player_has_item_min_count(MOD_CROSSBOW_IRON_UID, MOD_CROSSBOW_NEED_IRON):
        return false
    if WSData.get_player_money() < MOD_CROSSBOW_NEED_MONEY:
        return false
    return mod_check_has_2star_regular_soldier()

# 检查队伍中是否有二星正规军士兵
static func mod_check_has_2star_regular_soldier() -> bool:
    var _team_list: Array = WSData.get_player_team_simple_json_list()
    for _simple_json in _team_list:
        if SoldierUtils.is_hero_by_simple_json(_simple_json):
            continue
        var _soldier_json: Dictionary = SoldierUtils.get_json_by_uid(_simple_json.uid)
        if _soldier_json.is_empty():
            continue
        if int(_soldier_json.get("star", 0)) == 2:
            return true
    return false

# 扣除所有材料
static func mod_consume_crossbow_materials() -> void:
    var _goods_list: Array = WSData.get_player_goods()
    GoodsUtils.subtract_goods_by_uid(_goods_list, MOD_CROSSBOW_WOOD_UID, MOD_CROSSBOW_NEED_WOOD)
    GoodsUtils.subtract_goods_by_uid(_goods_list, MOD_CROSSBOW_COPPER_UID, MOD_CROSSBOW_NEED_COPPER)
    GoodsUtils.subtract_goods_by_uid(_goods_list, MOD_CROSSBOW_IRON_UID, MOD_CROSSBOW_NEED_IRON)
    WSData.save_my_goods(_goods_list)
    WSData.update_money(-MOD_CROSSBOW_NEED_MONEY, true)
    # 移除一个二星正规军士兵
    var _player_node: MWTeam = WSData.get_player_team_node()
    var _team_array: Array = _player_node.json.team
    var _i: int = _team_array.size() - 1
    while _i >= 0:
        var _member: Dictionary = _team_array[_i]
        if not SoldierUtils.is_hero_by_simple_json(_member):
            var _sj: Dictionary = SoldierUtils.get_json_by_uid(_member.uid)
            if not _sj.is_empty() and int(_sj.get("star", 0)) == 2:
                _team_array.remove_at(_i)
                _player_node.refresh_team_info(true)
                break
        _i -= 1

# 开始制作任务
static func mod_start_crossbow_quest() -> void:
    set_mod_crossbow_quest_state(1)
    set_mod_crossbow_quest_start_day(WSData.system_counter)

# 检查是否可以领取(已过10天)
static func mod_can_receive_crossbow() -> bool:
    return get_mod_crossbow_quest_state() == 1 and \
        WSData.system_counter - get_mod_crossbow_quest_start_day() >= MOD_CROSSBOW_QUEST_NEED_DAY

# 领取床弩兵
static func mod_receive_crossbow_soldier() -> void:
    var _player_node: MWTeam = WSData.get_player_team_node()
    _player_node.add_soldier([{"uid": MOD_CROSSBOW_SOLDIER_UID}])
    _player_node.refresh_team_info(true)
    set_mod_crossbow_quest_state(0)
    set_mod_crossbow_quest_start_day(-999.0)

# custom_func回调: 玩家点击"交出材料"时调用
static func mod_submit_crossbow_quest() -> void:
    if get_mod_crossbow_quest_state() != 0:
        return
    if not mod_check_crossbow_materials():
        return
    mod_consume_crossbow_materials()
    mod_start_crossbow_quest()
    print("[ModCrossbow] 床弩任务开始, day=", WSData.system_counter)

# custom_func回调: 玩家点击领取床弩兵时调用
static func mod_claim_crossbow_soldier() -> void:
    if not mod_can_receive_crossbow():
        return
    mod_receive_crossbow_soldier()
    print("[ModCrossbow] 床弩兵已领取, day=", WSData.system_counter)


# MOD: 昙好感满100赠送残樱
const MOD_GIFT_WEAPON_UID: String = "oh_sword_0034"
static var _mod_gift_given: bool = false

# 检查是否满足赠送条件: 好感>=100 且尚未赠送
static func can_mod_chihiro_gift_weapon() -> bool:
    if _mod_gift_given:
        return false
    var _rel: int = SoldierUtils.get_player_relation_value_int(MOD_LORD_HERO_UID)
    return _rel >= 100

# 检查是否已经赠送过
static func has_mod_chihiro_gifted_weapon() -> bool:
    return _mod_gift_given

# custom_choose_func: 控制赠送选项是否显示
static func check_mod_chihiro_can_gift_weapon() -> bool:
    return can_mod_chihiro_gift_weapon()

# custom_func: 执行赠送武器
static func handle_mod_chihiro_gift_weapon() -> void:
    if not can_mod_chihiro_gift_weapon():
        return
    var _simple_json = {
        "uid": MOD_GIFT_WEAPON_UID,
    }
    GoodsUtils.player_add_goods_by_simple_json(_simple_json, 1)
    WSData.save_my_goods(WSData.get_player_goods())
    GlobalMessageInterface.add_add_goods_message(MOD_GIFT_WEAPON_UID)
    _mod_gift_given = true
    print("[ModGift] 昙赠送残樱, day=", WSData.system_counter)

static func mod_test_add_chihiro_relation_100() -> void:
    if not OS.is_debug_build():
        push_warning("[ModTest] release构建下已禁用 mod_test_add_chihiro_relation_100")
        return
    var _current: int = SoldierUtils.get_player_relation_value_int(MOD_LORD_HERO_UID)
    var _need: int = 100 - _current
    if _need <= 0:
        GlobalMessageInterface.show_center_message("昙好感已满(当前: %d)" % _current, 3.0)
        print("[ModTest] 昙好感已满(当前: %d)" % _current)
        return
    var _remaining: float = float(_need)
    while _remaining > 0:
        var _step: float = min(_remaining, 15.0)
        SoldierUtils.plus_player_relation_value(MOD_LORD_HERO_UID, _step)
        _remaining -= _step
    var _after: int = SoldierUtils.get_player_relation_value_int(MOD_LORD_HERO_UID)
    GlobalMessageInterface.show_center_message("昙好感+%d (当前: %d)" % [_need, _after], 3.0)
    print("[ModTest] 昙好感+%d, 当前: %d" % [_need, _after])


# ==================== MOD: 领主好感满100 随机赠随身装备 ====================
# 规则:
#   1. 只对"领主本人"生效(在领主对话里插选项, 侍从对话不插)。
#   2. 玩家与该领主好感达到 100(满值) 时, 对话选项里出现"赠礼"。
#   3. 赠礼内容 = 从【领主自己身上穿戴的装备】里随机抽一件交给玩家。
#   4. 每名领主终身只送一次: 送过就在领主数据上永久打标, 选项不再出现。
#
# 与已有内容的关系:
#   昙(mod_lord_hero_0001)在好感满100时已自带专属赠礼(固定御神刀「残樱」),
#   为避免同一名领主同时抛出两份赠礼, 这里把他排除在通用赠礼之外。
const MOD_LORD_GIFT_RELATION: int = 100
const MOD_LORD_GIFT_FLAG_FIELD: String = "mod_lord_gift_equipment_received"
const MOD_LORD_GIFT_EXCLUDE_UID_LIST: Array = ["mod_lord_hero_0001"]

# 本次对话里"已经抽好、但玩家还没点收下"的那件装备。
# 缓存它的目的是让【台词里念出的那件】和【真正发到手里的那件】是同一件 ——
# 对话模板里取文本是每次重算的, 不缓存就会各抽各的。
static var _mod_lord_gift_pending_lord_uid: String = ""
static var _mod_lord_gift_pending_uid: String = ""
static var _mod_lord_gift_pending_quality: int = -1


# 当前正在交谈的领主 uid(不是领主对话时为空)
static func mod_lord_gift_get_lord_uid() -> String:
    return get_b_leader_uid()


# 该领主是否已经送过(读领主自身数据上的永久标记)
static func mod_lord_gift_is_received(_lord_uid: String) -> bool:
    if StringUtils.is_empty(_lord_uid):
        return false
    var _hero_json: Dictionary = SoldierUtils.get_hero_json(_lord_uid)
    return bool(CommonUtils.get_value(_hero_json, MOD_LORD_GIFT_FLAG_FIELD, false))


# 领主身上穿着的装备, 统一成 {uid, quality} 的 simple_json
static func _mod_lord_gift_equipment_list(_lord_uid: String) -> Array:
    var _result: Array = []
    var _hero_json: Dictionary = SoldierUtils.get_hero_json(_lord_uid)
    if _hero_json.is_empty():
        return _result
    for _equipment_json in SoldierUtils.get_all_equipment_simple_json_list_by_json(_hero_json):
        var _uid: String = str(CommonUtils.get_value(_equipment_json, "uid", ""))
        if StringUtils.is_empty(_uid):
            continue
        _result.append({
            "uid": _uid,
            "quality": int(CommonUtils.get_value(_equipment_json, "quality", WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON)),
        })
    return _result


# 抽定"这一次要送的那件"; 同一位领主本次对话内已抽过就直接复用
static func _mod_lord_gift_roll(_lord_uid: String) -> Dictionary:
    if _mod_lord_gift_pending_lord_uid == _lord_uid and StringUtils.is_not_empty(_mod_lord_gift_pending_uid):
        return {"uid": _mod_lord_gift_pending_uid, "quality": _mod_lord_gift_pending_quality}
    var _equipment_list: Array = _mod_lord_gift_equipment_list(_lord_uid)
    if _equipment_list.is_empty():
        return {}
    var _picked: Dictionary = _equipment_list.pick_random()
    _mod_lord_gift_pending_lord_uid = _lord_uid
    _mod_lord_gift_pending_uid = _picked.uid
    _mod_lord_gift_pending_quality = _picked.quality
    return _picked


static func _mod_lord_gift_clear_pending() -> void:
    _mod_lord_gift_pending_lord_uid = ""
    _mod_lord_gift_pending_uid = ""
    _mod_lord_gift_pending_quality = -1


# custom_choose_func: 是否给当前领主插"赠礼"选项
static func can_mod_lord_gift_equipment() -> bool:
    var _lord_uid: String = mod_lord_gift_get_lord_uid()
    if StringUtils.is_empty(_lord_uid):
        return false
    if MOD_LORD_GIFT_EXCLUDE_UID_LIST.has(_lord_uid):
        return false
    if not SoldierUtils.is_hero_by_uid(_lord_uid):
        return false
    if mod_lord_gift_is_received(_lord_uid):
        return false
    if SoldierUtils.get_player_relation_value_int(_lord_uid) < MOD_LORD_GIFT_RELATION:
        return false
    return not _mod_lord_gift_equipment_list(_lord_uid).is_empty()


# str_from_func: 台词里念出"他要送你的那件"的名字
static func get_mod_lord_gift_equipment_name() -> String:
    return _mod_lord_gift_display_name(_mod_lord_gift_roll(mod_lord_gift_get_lord_uid()))


# 装备显示名: "名字(N星)", 取不到就退回 uid
static func _mod_lord_gift_display_name(_picked: Dictionary) -> String:
    if _picked.is_empty():
        return "一件随身之物"
    var _goods_json: Dictionary = GoodsUtils.get_json_by_simple_json(
        {"uid": _picked.uid, "quality": _picked.quality}, null
    )
    var _name: String = str(CommonUtils.get_value(_goods_json, "name", _picked.uid))
    var _star: int = int(CommonUtils.get_value(_goods_json, "star", 0))
    if _star <= 0:
        return _name
    return _name + "(" + str(_star) + "星)"


# custom_func: 玩家点"收下"时真正发出这件装备, 并打上终身一次标记
static func handle_mod_lord_gift_equipment() -> void:
    var _lord_uid: String = mod_lord_gift_get_lord_uid()
    if not can_mod_lord_gift_equipment():
        return
    var _picked: Dictionary = _mod_lord_gift_roll(_lord_uid)
    if _picked.is_empty():
        return
    var _display_name: String = _mod_lord_gift_display_name(_picked)

    var _simple_json: Dictionary = {"uid": _picked.uid, "quality": _picked.quality}
    GoodsUtils.player_add_goods_by_simple_json(_simple_json, 1)
    WSData.save_my_goods(WSData.get_player_goods())
    GlobalMessageInterface.add_add_goods_message(_picked.uid)

    # 终身一次: 标记写在领主自己的数据上(hero_data 随存档持久化), 重开档也不会再送
    var _hero_json: Dictionary = SoldierUtils.get_hero_json(_lord_uid)
    _hero_json[MOD_LORD_GIFT_FLAG_FIELD] = true

    _mod_lord_gift_clear_pending()
    GlobalMessageInterface.show_center_message(_display_name + " —— 已归你所有", 4.0)
    print("[ModLordGift] ", _lord_uid, " 赠出 ", _picked.uid, " x1, day=", WSData.system_counter)



static func is_player_attack_lord_need_confirm() -> bool:
    var _target_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)

    # MOD: 无阵营目标(如黑月教廷)不需要宣战确认
    if StringUtils.is_empty(_target_team_node.get_belong_country()):
        return false

    var _rel_value: int = CountryUtils.get_country_rel_value_by_country_code(
        SoldierUtils.get_player_belong_country(), 
        _target_team_node.get_belong_country()
    )

    if _rel_value >= 0:
        return true

    return false



static func get_player_attack_lord_need_confirm_word() -> String:

    var _target_lord_hero_uid: String = get_b_leader_uid()


    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    var _str_list: Array = []


    if SoldierUtils.get_player_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
        _str_list = _lord_dialogue_gd.get_player_attack_lord_need_confirm_word_when_player_is_ronin()
    else:
        _str_list = _lord_dialogue_gd.get_player_attack_lord_need_confirm_word_when_player_is_lord()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_lord_hero_uid)


static func player_attack_lord_reply_word() -> String:

    var _target_lord_hero_uid: String = get_b_leader_uid()
    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    var _str_list: Array = _lord_dialogue_gd.get_player_attack_lord_reply_word()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_lord_hero_uid)

static func player_cancel_attack_lord_word() -> String:

    var _target_lord_hero_uid: String = get_b_leader_uid()


    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    var _str_list: Array = []


    if SoldierUtils.get_player_belong_country() == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
        _str_list = _lord_dialogue_gd.get_player_cancel_attack_lord_word_when_player_is_ronin()
    else:
        _str_list = _lord_dialogue_gd.get_player_cancel_attack_lord_word_when_player_is_lord()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_lord_hero_uid)


static func get_lord_meet_player_content() -> String:

    var _lord_hero_uid: String = get_b_leader_uid()
    var _lord_team_node: MWTeamLord = TeamUtils.get_mw_team_node_by_id(
        GlobalTempData.b_team_dialogue_info.uid
    )
    var _player_team_node: MWTeamPlayer = TeamUtils.get_player_team_node()
    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_lord_hero_uid)
    )
    var _is_first_meet: bool = SoldierUtils.is_first_meet(_lord_hero_uid)

    var _lord_content_list: = ["这次, 你带来了什么消息?"]
    if _lord_team_node.move_target_node == _player_team_node:

        if SoldierUtils.player_is_ronin():
            _lord_content_list = _lord_dialogue_gd.lord_meet_player_content_lord_proactive_player_is_ronin(_is_first_meet)
        else:
            _lord_content_list = _lord_dialogue_gd.lord_meet_player_content_lord_proactive_player_is_lord(_is_first_meet)
    else:

        if TeamUtils.is_hostile(_player_team_node, _lord_team_node):

            if SoldierUtils.player_is_ronin():
                _lord_content_list = _lord_dialogue_gd.lord_meet_player_content_player_proactive_hostile_player_is_ronin(_is_first_meet)
            else:
                _lord_content_list = _lord_dialogue_gd.lord_meet_player_content_player_proactive_hostile_player_is_lord(_is_first_meet)
        else:

            if SoldierUtils.player_is_ronin():
                _lord_content_list = _lord_dialogue_gd.lord_meet_player_content_player_proactive_neutral_player_is_ronin(_is_first_meet)
            else:
                _lord_content_list = _lord_dialogue_gd.lord_meet_player_content_player_proactive_neutral_player_is_lord(_is_first_meet)


    return DialogueUtils.choose_content_by_rel_value(_lord_content_list, _lord_hero_uid)

static func ask_king_for_permission_lines_content() -> String:

    var _target_lord_hero_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    return _lord_dialogue_gd.ask_king_for_permission_lines_content().pick_random()

static func king_reject_join_rel_bad_dialogue() -> String:

    var _target_lord_hero_uid: String = get_b_leader_uid()

    # 强寇阵营 - 直接返回拒绝文本
    if _target_lord_hero_uid in ["wild_hero_0008", "wild_hero_0009", "wild_hero_0010", "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"]:
        return "哼，你的名声在江湖上可不太好，老子不收你这种人."

    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    return _lord_dialogue_gd.king_reject_join_rel_bad_dialogue().pick_random()


static func allow_show_leave_country_option() -> bool:
    var _player_belong_country: = SoldierUtils.get_player_belong_country()

    if _player_belong_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
        return false

    return CountryUtils.get_king_uid_by_country_code(_player_belong_country) == get_b_leader_uid()

static func get_b_leader_uid() -> String:
    return GlobalTempData.b_team_dialogue_info.leader_uid


static func get_leave_country_king_confirm_response_content() -> String:
    var _king_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_king_uid)
    )

    var _str_list = _lord_dialogue_gd.get_leave_country_king_confirm_response_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _king_uid)

static func get_leave_country_king_response_content() -> String:
    var _king_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_king_uid)
    )

    var _str_list = _lord_dialogue_gd.get_leave_country_king_response_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _king_uid)

static func get_leave_country_cancel_king_response_content() -> String:
    var _king_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_king_uid)
    )

    var _str_list = _lord_dialogue_gd.get_leave_country_cancel_king_response_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _king_uid)


static func handle_player_cancel_leave_country() -> void :
    var _king_uid: String = get_b_leader_uid()


    SoldierUtils.plus_player_relation_value(
        _king_uid, -5
    )


static func check_player_recent_leave_country_refuse_join_country() -> bool:
    var _target_country_code: String = get_b_country_code()

    var _last_leave_country_counter: float = CountryUtils.get_player_leave_country_counter(_target_country_code)
    return _last_leave_country_counter > 0\
and WSData.get_system_counter() - _last_leave_country_counter < 100

static func get_b_country_code() -> String:
    var _leader_uid: String = get_b_leader_uid()
    # 强寇阵营 - 强盗boss的belong_country在存档中可能为空，直接返回BLACK_FANG
    if _leader_uid in ["wild_hero_0008", "wild_hero_0009", "wild_hero_0010", "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"]:
        return WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG
    return CountryUtils.get_country_code_by_hero_uid(
        _leader_uid
    )

static func king_reject_join_recent_leave_country_dialogue() -> String:
    var _target_lord_hero_uid: String = get_b_leader_uid()

    # 强寇阵营 - 直接返回拒绝文本
    if _target_lord_hero_uid in ["wild_hero_0008", "wild_hero_0009", "wild_hero_0010", "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"]:
        return "你刚从别的阵营跑出来就想入伙? 老子觉得你靠不住."

    var _lord_dialogue_gd: LordDialogueBase = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    var _str_list = _lord_dialogue_gd.king_reject_join_recent_leave_country_dialogue()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_lord_hero_uid)

static func get_captured_dialogue_after_battle_player_content() -> String:
    var _target_hero_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: BaseDialogue = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_hero_uid)
    )

    var _str_list: = _lord_dialogue_gd.get_captured_dialogue_after_battle_player_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_hero_uid)

static func get_captured_dialogue_after_battle_content() -> String:
    var _target_hero_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: BaseDialogue = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_hero_uid)
    )

    var _str_list: = _lord_dialogue_gd.get_captured_dialogue_after_battle_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_hero_uid)

static func get_hero_wait_for_release_dialogue_content() -> String:
    var _target_hero_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: BaseDialogue = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_hero_uid)
    )

    var _str_list: = _lord_dialogue_gd.get_hero_wait_for_release_dialogue_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_hero_uid)

static func get_hero_released_by_ransom_content() -> String:
    var _target_lord_hero_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: BaseDialogue = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    var _str_list: = _lord_dialogue_gd.get_hero_released_by_ransom_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_lord_hero_uid)

static func get_release_hero_ransom_amount() -> int:
    var _target_hero_uid: String = get_b_leader_uid()
    return SoldierUtils.get_hero_capture_ransom_amount(_target_hero_uid)


static func player_released_hero_choose_ransom() -> void :
    var _target_hero_uid: String = get_b_leader_uid()
    var _ransom_amout: int = get_release_hero_ransom_amount()

    WSData.update_money(_ransom_amout, true)


    WSData.captured_hero_released_or_flee(_target_hero_uid)
    GlobalMessageInterface.add_hero_released_message(_target_hero_uid)



    if SoldierUtils.is_lord_by_hero_uid(_target_hero_uid):
        SoldierUtils.plus_player_relation_value(_target_hero_uid, -2)

    GlobalNode.mworld_scene.player_release_hero_hook(_target_hero_uid)


# MOD角色刷新系统

static func check_game_day_reach_40_and_mod_hero_not_spawned() -> bool:
    if WSData.get_system_counter() < 40:
        return false

    if not GlobalSoldierInfo.hero_dic.has("mod_hero_0002"):
        return false

    var _hero_data: Dictionary = SoldierUtils.get_json_by_hero_uid("mod_hero_0002")

    if _hero_data.has("belong_team_code"):
        return false

    if _hero_data.has("current_dialogue_flag"):
        return false

    return true


static func spawn_mod_hero_0002_team_near_lantan_lake() -> void :
    var _hero_uid: String = "mod_hero_0002"

    if not GlobalSoldierInfo.hero_dic.has(_hero_uid):
        return

    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)

    # 防止重复生成
    if _hero_json.has("belong_team_code") and _hero_json.belong_team_code != "":
        return

    # 以蓝潭村位置为基准，向南侧陆地偏移（避开湖北面的水域）
    # 蓝潭村在湖南岸，向北是湖，所以只取南半圆方向: 60°(东) ~ 200°(西南)
    var _village_pos: Vector2 = GlobalLocationData.get_location_point("MWVillage0016")
    var _random_angle: float = deg_to_rad(CommonUtils.random_num2(60, 200))
    var _random_distance: float = CommonUtils.random_num2(150, 350)
    var _position: Vector2 = _village_pos + Vector2.RIGHT.rotated(_random_angle) * _random_distance

    # 不超过地图边界
    var _map_size: Vector2 = GlobalNode.mworld_scene.map_size
    _position.x = clampf(_position.x, 50, _map_size.x - 50)
    _position.y = clampf(_position.y, 50, _map_size.y - 50)

    # 创建只有英雄一人的队伍
    var _team_list: Array = [
        {
            "uid": _hero_uid, 
            "htype": BSSoldierConstants.H_TYPE_ENUM.HERO, 
        }
    ]
    var _team_json: Dictionary = TeamUtils.generate_team_json(
        MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, _team_list, _position
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100
    _team_json.leader_uid = _hero_uid
    _team_json.belong_country = ""
    _team_json.team_name = SoldierUtils.get_nickname(_hero_json)
    _team_json.money = CommonUtils.random_num2(200, 400)

    # 初始状态：原地待命，不巡逻（由玩家对话触发巡逻）
    GlobalNode.mworld_scene.create_team(_team_json)

    # 记录队伍uid到英雄数据
    _hero_json["belong_team_code"] = _team_json.uid

    # 设置对话标记
    DialogueUtils.change_current_dialogue_flag("mod_hero_0002", "FIRST_MEET")

    # 世界消息
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        ["流浪的军师·墨言"]
    )


# 征伐骑士(BOSS)

# 生成征伐骑士BOSS队伍 (单人队伍, 属于黑月之子教廷)
static func spawn_mod_boss_conquest_knight() -> void:
    var _hero_uid: String = "mod_boss_conquest_knight"

    # 检查英雄是否已注册
    if not GlobalSoldierInfo.hero_dic.has(_hero_uid):
        print("[MapMod] 征伐骑士未注册, 无法生成")
        return

    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)

    # 防止重复生成
    if _hero_json.has("belong_team_code") and _hero_json.belong_team_code != "":
        print("[MapMod] 征伐骑士已生成, 跳过")
        return

    # 在玩家附近随机位置生成
    var _player_node = WSData.get_player_team_node()
    var _position: Vector2
    if _player_node != null and is_instance_valid(_player_node):
        var _random_angle: float = deg_to_rad(CommonUtils.random_num2(0, 360))
        var _random_distance: float = CommonUtils.random_num2(300, 600)
        _position = _player_node.global_position + Vector2.RIGHT.rotated(_random_angle) * _random_distance
    else:
        _position = Vector2(1000, 800)

    # 不超过地图边界
    var _map_size: Vector2 = GlobalNode.mworld_scene.map_size
    _position.x = clampf(_position.x, 50, _map_size.x - 50)
    _position.y = clampf(_position.y, 50, _map_size.y - 50)

    # 创建BOSS队伍: BOSS + 200变种兵(80教廷高级骑士 + 120教廷高级步兵)
    var _team_list: Array = [
        {"uid": _hero_uid, "htype": BSSoldierConstants.H_TYPE_ENUM.HERO}
    ]
    for _i in range(99):
        _team_list.append({"uid": "regular_soldier_0053", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    for _i in range(100):
        _team_list.append({"uid": "regular_soldier_0054", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    var _team_json: Dictionary = TeamUtils.generate_team_json(
        MWTeamConstants.TEAM_ROLE_ENUM.LORD, _team_list, _position
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100
    _team_json.leader_uid = _hero_uid
    _team_json.belong_country = ""
    _team_json.team_name = "黑月之子教廷·征伐骑士"
    _team_json.money = CommonUtils.random_num2(200, 400)
    _team_json.team_small_type = MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BLACK_MOON_PAPACY
    _team_json.npc_team_code = NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT

    _team_json.behavior_data = {
        "patrol_origin_position": _position,
        "patrol_radius": 200,
        "move_distance_interval": [50, 120],
    }

    GlobalNode.mworld_scene.create_team(_team_json)

    _hero_json["belong_team_code"] = _team_json.uid

    # BUG FIX: 同步更新spawn_trigger_power_value_data, 否则npc_team_die不会被调用,
    # 导致复活机制失效(每日power_value积累被is_team_exist=true跳过)
    var _ck_code: String = NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT
    if not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_ck_code):
        GlobalNpcTeamData.spawn_trigger_power_value_data[_ck_code] = {
            "current_value": 0,
            "is_team_exist": false,
            "is_revival_allowed": true,
        }
    GlobalNpcTeamData.spawn_trigger_power_value_data[_ck_code].is_team_exist = true
    GlobalNpcTeamData.spawn_trigger_power_value_data[_ck_code].current_value = 0

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
        ["黑月之子教廷·征伐骑士"]
    )
    print("[MapMod] 征伐骑士BOSS已生成于: ", _position)


# 贴脸刷新征伐骑士BOSS到玩家面前 (测试用, 可重复调用)
static func spawn_mod_boss_conquest_knight_in_front() -> void:
    var _hero_uid: String = "mod_boss_conquest_knight"

    # 检查英雄是否已注册
    if not GlobalSoldierInfo.hero_dic.has(_hero_uid):
        print("[MapMod] 征伐骑士未注册, 无法生成")
        return

    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)

    # 如果已存在BOSS队伍, 先移除旧队伍再重新生成
    if _hero_json.has("belong_team_code") and _hero_json.belong_team_code != "":
        var _old_team_uid: String = _hero_json.belong_team_code
        if WSData.team_node_info.has(_old_team_uid):
            var _old_node = WSData.team_node_info[_old_team_uid]
            if _old_node != null and is_instance_valid(_old_node):
                # BUG FIX: 先通过npc_team_die清理spawn数据, 否则is_team_exist残留true
                # 阻止新队伍的复活机制正常工作
                # 加固: npc_team_die内部直接访问.get()结果的成员, entry缺失会崩溃,
                # 故需同时确认VILLAIN_BOSS_CONFIG与spawn_trigger_power_value_data都有该条目
                var _old_npc_code: String = _old_node.json.get("npc_team_code", "")
                if _old_npc_code != "" and NpcTeamConfig.VILLAIN_BOSS_CONFIG.has(_old_npc_code) \
                and GlobalNpcTeamData.spawn_trigger_power_value_data.has(_old_npc_code):
                    GlobalNpcTeamData.npc_team_die(_old_npc_code)
                WSData.other_team_data.erase(_old_team_uid)
                WSData.team_node_info.erase(_old_team_uid)
                _old_node.queue_free()
                print("[MapMod] 已移除旧的征伐骑士队伍")
        _hero_json.erase("belong_team_code")

    # 在玩家正前方近距离生成 (80像素)
    var _player_node = WSData.get_player_team_node()
    var _position: Vector2
    if _player_node != null and is_instance_valid(_player_node):
        _position = _player_node.global_position + Vector2(0, -80)
    else:
        _position = Vector2(1000, 800)

    # 不超过地图边界
    var _map_size: Vector2 = GlobalNode.mworld_scene.map_size
    _position.x = clampf(_position.x, 50, _map_size.x - 50)
    _position.y = clampf(_position.y, 50, _map_size.y - 50)

    # 创建BOSS队伍: BOSS + 200变种兵(80教廷高级骑士 + 120教廷高级步兵)
    var _team_list: Array = [
        {"uid": _hero_uid, "htype": BSSoldierConstants.H_TYPE_ENUM.HERO}
    ]
    for _i in range(99):
        _team_list.append({"uid": "regular_soldier_0053", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    for _i in range(100):
        _team_list.append({"uid": "regular_soldier_0054", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    var _team_json: Dictionary = TeamUtils.generate_team_json(
        MWTeamConstants.TEAM_ROLE_ENUM.LORD, _team_list, _position
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100
    _team_json.leader_uid = _hero_uid
    _team_json.belong_country = ""
    _team_json.team_name = "黑月之子教廷·征伐骑士"
    _team_json.money = CommonUtils.random_num2(200, 400)
    _team_json.team_small_type = MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BLACK_MOON_PAPACY
    _team_json.npc_team_code = NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT

    _team_json.behavior_data = {
        "patrol_origin_position": _position,
        "patrol_radius": 200,
        "move_distance_interval": [50, 120],
    }

    GlobalNode.mworld_scene.create_team(_team_json)

    _hero_json["belong_team_code"] = _team_json.uid

    # BUG FIX: 同步更新spawn_trigger_power_value_data
    var _ck_code: String = NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT
    if not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_ck_code):
        GlobalNpcTeamData.spawn_trigger_power_value_data[_ck_code] = {
            "current_value": 0,
            "is_team_exist": false,
            "is_revival_allowed": true,
        }
    GlobalNpcTeamData.spawn_trigger_power_value_data[_ck_code].is_team_exist = true
    GlobalNpcTeamData.spawn_trigger_power_value_data[_ck_code].current_value = 0

    print("[MapMod] 征伐骑士BOSS已贴脸刷新于: ", _position)


# MOD修复: 征伐骑士交易系统 — 红宝石换装备
# 对话模板中引用的 custom_func 和 str_from_func 函数
const MOD_RUBY_UID: String = "commodity_0027"
static var _mod_last_exchange_result: String = ""

# custom_func: 用红宝石换装备
static func exchange_ruby_for_conquest_equipment(_equip_uid: String, _cost: int) -> void:
    var _goods: Array = WSData.get_player_goods()
    var _ruby_count: int = 0
    # BUG修复: 玩家背包结构是 {item: {uid, quality}, count}, uid嵌在item里;
    # 旧代码直接读_g.uid永远取不到, 导致有红宝石也显示0个换不了
    for _g in _goods:
        if not (_g is Dictionary):
            continue
        var _item = _g.get("item", {})
        if _item is Dictionary and str(_item.get("uid", "")) == MOD_RUBY_UID:
            _ruby_count += int(_g.get("count", 0))
    if _ruby_count < _cost:
        _mod_last_exchange_result = "红宝石不足。需要" + str(_cost) + "个，你只有" + str(_ruby_count) + "个。"
        return
    # 扣除红宝石
    GoodsUtils.subtract_goods_by_uid(_goods, MOD_RUBY_UID, _cost)
    # 添加装备
    GoodsUtils.add_goods(_goods, _equip_uid, 1)
    WSData.save_my_goods(_goods)
    var _equip_json: Dictionary = GoodsUtils.get_json_by_uid(_equip_uid)
    var _equip_name: String = _equip_json.get("name", _equip_uid) if not _equip_json.is_empty() else _equip_uid
    _mod_last_exchange_result = "交易成功！消耗" + str(_cost) + "个沙漠红宝石，获得" + _equip_name + "。"
    print("[MOD] 征伐骑士交易: 消耗", _cost, "红宝石, 获得", _equip_uid)

# str_from_func: 获取上次交易结果文本
static func get_conquest_exchange_result() -> String:
    if _mod_last_exchange_result.is_empty():
        return "交易完成。"
    return _mod_last_exchange_result


# 墨言(军师) 辅助函数

# 检查玩家队伍中是否有至少2人同时拥有手术7级+医疗5级
static func check_player_has_dual_skill_heroes() -> bool:
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return false

    var _team_json = _player_node.json
    if not _team_json.has("team"):
        return false

    var _hero_prop_list = TeamUtils.list_active_hero_prop(_team_json.team, false)
    var _count: int = 0
    for _prop in _hero_prop_list:
        if _prop.get_skill_level("skill_operation") >= 7\
        and _prop.get_skill_level("skill_medical") >= 5:
            _count += 1

    return _count >= 2


# 检查玩家是否已拿下隐匿矿洞
static func check_player_has_garrison_point() -> bool:
    if not GlobalSoldierInfo.hero_dic.has("wild_hero_0007"):
        return false
    var _hero_json = GlobalSoldierInfo.hero_dic["wild_hero_0007"]
    return _hero_json.has("belong_team_code")


# 让墨言队伍跟随玩家前往隐匿矿洞
static func start_follow_to_garrison() -> void :
    var _mod_hero_uid: String = "mod_hero_0002"
    var _mod_team_node = null

    # 方法1: 通过 belong_team_code 查找
    if GlobalSoldierInfo.hero_dic.has(_mod_hero_uid):
        var _hero_json = GlobalSoldierInfo.hero_dic[_mod_hero_uid]
        var _team_uid: String = _hero_json.get("belong_team_code", "")
        if _team_uid != "":
            _mod_team_node = WSData.get_team_node(_team_uid)

    # 方法2: 扫描所有队伍节点, 根据 leader_uid 匹配
    if _mod_team_node == null:
        for _uid in WSData.team_node_info:
            var _node = WSData.team_node_info[_uid]
            if is_instance_valid(_node) and _node is MWTeam and _node.json.get("leader_uid", "") == _mod_hero_uid:
                _mod_team_node = _node
                break

    if _mod_team_node == null:
        return

    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return

    # 设置跟随标记，禁止触碰玩家触发对话
    _mod_team_node.will_attack_player = false
    _mod_team_node.will_attack_player_counter = -1
    _mod_team_node.json["behavior_data"] = {
        "following_to_garrison": true, 
        "garrison_location": "MWSpecialLocation0001", 
    }

    # 跟随玩家
    _mod_team_node.move_to_team(_player_node, false, false)


# 强寇阵营招募功能
const ROBBER_RECRUIT_SOLDIER_MAP: Dictionary = {
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.ROBBER: "wild_soldier_0001", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.FOREST_BANDIT: "wild_soldier_0004", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.PIRATE: "wild_soldier_0007", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.DESERT_BANDITS: "wild_soldier_0020", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.MARKA_CRIMSON_WARBAND: "wild_soldier_0017", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.SCORCHING_SOUL_SECT: "wild_soldier_0028", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.CALANT_EXILES: "wild_soldier_0035", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.EVIL_EAGLE_MERCENARY: "wild_soldier_0030", 
}

const ROBBER_RECRUIT_COST_MAP: Dictionary = {
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.PIRATE: 185, 
}

const BOSS_ELITE_SOLDIER_MAP: Dictionary = {
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.ROBBER: "wild_soldier_0003", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.FOREST_BANDIT: "wild_soldier_0006", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.PIRATE: "wild_soldier_0009", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.DESERT_BANDITS: "wild_soldier_0022", 
    MWTeamConstants.TEAM_SMALL_TYPE_ENUM.MARKA_CRIMSON_WARBAND: "wild_soldier_0019", 
}


static func can_recruit_robber() -> bool:
    if not player_is_in_black_fang():
        return false
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    if _b_team_node == null:
        return false
    if _b_team_node.team_info.count < 20:
        return false
    # 玩家队伍必须有空位
    if WSData.get_player_remaining_troop_capacity_nop() <= 0:
        return false
    return true


static func get_robber_recruit_cost() -> Array:
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    if _b_team_node == null:
        return ["260"]
    var _team_small_type: String = _b_team_node.get_team_small_type()
    var _base_cost: int = 130
    if ROBBER_RECRUIT_COST_MAP.has(_team_small_type):
        _base_cost = ROBBER_RECRUIT_COST_MAP[_team_small_type]
    # 强寇阵营招募费用翻倍
    return [str(_base_cost * 2)]


static func handle_robber_recruit() -> void:
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    if _b_team_node == null:
        return
    var _player_team: MWTeam = TeamUtils.get_player_team_node()
    if _player_team == null:
        return
    # 检查玩家容量
    if WSData.get_player_remaining_troop_capacity_nop() <= 0:
        GlobalMessageInterface.add_message_exceeded_troop_limit()
        return
    var _team_small_type: String = _b_team_node.get_team_small_type()
    var _base_cost: int = 130
    if ROBBER_RECRUIT_COST_MAP.has(_team_small_type):
        _base_cost = ROBBER_RECRUIT_COST_MAP[_team_small_type]
    # 强寇阵营招募费用翻倍
    var _cost: int = _base_cost * 2
    if not WSData.update_money(-_cost, true):
        return
    var _soldier_id: String = ROBBER_RECRUIT_SOLDIER_MAP.get(_team_small_type, "wild_soldier_0001")
    var _simple_json_list: Array = SoldierUtils.generate_simple_json_list(_soldier_id, 10)
    _player_team.add_soldier(_simple_json_list)
    # 从土匪队伍中移除对应数量的士兵
    _remove_soldiers_from_team(_b_team_node, 10)
    b_team_walk_away()


static func can_recruit_boss_elite() -> bool:
    if not player_is_in_black_fang():
        return false
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    if _b_team_node == null:
        return false
    if _b_team_node.team_info.count < 40:
        return false
    # 玩家队伍必须有足够空位 (至少20个)
    if WSData.get_player_remaining_troop_capacity_nop() < 20:
        return false
    return true


static func get_boss_recruit_cost() -> Array:
    # 强寇阵营招募费用翻倍
    return ["1100"]


static func handle_boss_recruit_elite() -> void:
    # 强寇阵营招募费用翻倍
    if not WSData.update_money(-1100, true):
        return
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    if _b_team_node == null:
        return
    var _player_team: MWTeam = TeamUtils.get_player_team_node()
    if _player_team == null:
        return
    # 检查玩家容量
    if WSData.get_player_remaining_troop_capacity_nop() < 20:
        GlobalMessageInterface.add_message_exceeded_troop_limit()
        return
    var _team_small_type: String = _b_team_node.get_team_small_type()
    var _soldier_id: String = BOSS_ELITE_SOLDIER_MAP.get(_team_small_type, "wild_soldier_0003")
    var _simple_json_list: Array = SoldierUtils.generate_simple_json_list(_soldier_id, 20)
    _player_team.add_soldier(_simple_json_list)
    # 从Boss队伍中移除对应数量的士兵
    _remove_soldiers_from_team(_b_team_node, 20)
    b_team_walk_away()


# 从队伍中移除指定数量的非英雄士兵
static func _remove_soldiers_from_team(_team_node: MWTeam, _count: int) -> void:
    if _team_node == null or _count <= 0:
        return
    var _removed: int = 0
    var _team_array: Array = _team_node.json.team
    var _i: int = _team_array.size() - 1
    while _i >= 0 and _removed < _count:
        var _simple_json: Dictionary = _team_array[_i]
        if not SoldierUtils.is_hero_by_simple_json(_simple_json):
            _team_array.remove_at(_i)
            _removed += 1
        _i -= 1
    _team_node.refresh_team_info(true)


static func b_team_walk_away() -> void :
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    var _player_node: MWTeam = TeamUtils.get_player_team_node()
    if _b_team_node == null or _player_node == null:
        return
    
    # 修复：让boss回到巡逻原点，而不是随机走开500像素（会跑海里/山里）
    var _behavior_data: Dictionary = _b_team_node.json.behavior_data
    var _patrol_origin: Vector2 = _behavior_data.get("patrol_origin_position", _b_team_node.global_position)
    
    # 在巡逻原点附近随机一个位置，确保回到正常活动范围
    var _random_offset: Vector2 = Vector2(
        CommonUtils.random_num2(-100, 100),
        CommonUtils.random_num2(-100, 100)
    )
    var _target_pos: Vector2 = _patrol_origin + _random_offset
    
    _b_team_node.move_to_target(_target_pos, false, false)


# 领主支援玩家系统

const LORD_SUPPORT_DURATION_MSEC: = 32000
const LORD_SUPPORT_HALF_RELATION_EXTRA_MSEC: = 15000
const LORD_SUPPORT_FOLLOW_MAX_DISTANCE: = 100
const LORD_SUPPORT_BATTLE_JOIN_DISTANCE: = 70


static func can_request_support() -> bool:
    if not is_same_country_as_player():
        return false
    
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    if _b_team_node == null:
        return false
    
    if not _b_team_node is MWTeamLord:
        return false
    
    var _lord_node: MWTeamLord = _b_team_node as MWTeamLord
    
    if _lord_node.is_supporting_player():
        return false
    
    if _lord_node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        return false
    
    # 如果领主正在补兵状态，拒绝支援
    if _lord_node.get_decision_ai_data() == HeroConstants.LORD_DECISION_AI_TYPE_ENUM.REPLENISH_TROOPS:
        return false
    
    return true


static func handle_request_support() -> void :
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    if _b_team_node == null:
        return
    
    if not _b_team_node is MWTeamLord:
        return
    
    var _lord_node: MWTeamLord = _b_team_node as MWTeamLord
    _lord_node.start_support_player()


static func is_supporting_player() -> bool:
    var _b_team_node: MWTeam = TeamUtils.get_mw_team_node_by_id(GlobalTempData.b_team_dialogue_info.uid)
    if _b_team_node == null:
        return false
    
    if not _b_team_node is MWTeamLord:
        return false
    
    var _lord_node: MWTeamLord = _b_team_node as MWTeamLord
    return _lord_node.is_supporting_player()


static func player_released_hero_choose_equipment() -> void :
    var _target_hero_uid: String = get_b_leader_uid()


    var _equipment_simple_json: Dictionary = SoldierUtils.get_hero_capture_equipment_simple_json(_target_hero_uid)
    if not _equipment_simple_json.is_empty():
        GoodsUtils.player_add_goods_by_simple_json(
            _equipment_simple_json, 1
        )

        var _equipment_data: Dictionary = GoodsUtils.get_json_by_simple_json(_equipment_simple_json)


        GlobalMessageInterface.add_add_goods_message_by_name(
            _equipment_data.name + ", " + _equipment_data.quality_name + "级"
        )


    WSData.captured_hero_released_or_flee(_target_hero_uid)
    GlobalMessageInterface.add_hero_released_message(_target_hero_uid)


    if SoldierUtils.is_lord_by_hero_uid(_target_hero_uid):
        SoldierUtils.plus_player_relation_value(_target_hero_uid, -2)

    GlobalNode.mworld_scene.player_release_hero_hook(_target_hero_uid)


static func check_hero_use_equipment_for_release() -> bool:
    var _target_hero_uid: String = get_b_leader_uid()
    var _equipment_simple_json: Dictionary = SoldierUtils.get_hero_capture_equipment_simple_json(_target_hero_uid)
    return not _equipment_simple_json.is_empty()


static func get_release_hero_equipment_info() -> String:
    var _target_hero_uid: String = get_b_leader_uid()
    var _equipment_simple_json: Dictionary = SoldierUtils.get_hero_capture_equipment_simple_json(_target_hero_uid)
    if _equipment_simple_json.is_empty():
        return "无"

    var _equipment_data: Dictionary = GoodsUtils.get_json_by_simple_json(_equipment_simple_json)

    return _equipment_data.name + " (" + _equipment_data.type_name + ", " + str(_equipment_data.star) + "星, " + _equipment_data.quality_name + "级)"


static func check_hero_is_lord() -> bool:
    var _target_hero_uid: String = get_b_leader_uid()
    return SoldierUtils.is_lord_by_hero_uid(_target_hero_uid)

static func get_prisoner_earn_release_content() -> String:
    if check_hero_use_equipment_for_release():
        return "对方愿意用 [赎金] 或 [宝物] 换取自由"
    else:
        return "对方愿意用 [赎金] 换取自由"

static func get_direct_release_confirmation_content() -> String:
    var _target_lord_hero_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: BaseDialogue = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    var _str_list: = _lord_dialogue_gd.get_direct_release_confirmation_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_lord_hero_uid)

static func get_hero_released_freely_content() -> String:
    var _target_lord_hero_uid: String = get_b_leader_uid()

    var _lord_dialogue_gd: BaseDialogue = CommonUtils.load_gd(
        DialogueUtils.get_dialogue_path_by_hero_uid(_target_lord_hero_uid)
    )

    var _str_list: = _lord_dialogue_gd.get_hero_released_freely_content()

    return DialogueUtils.choose_content_by_rel_value(_str_list, _target_lord_hero_uid)


static func player_released_hero_freely() -> void :
    var _target_hero_uid: String = get_b_leader_uid()


    WSData.captured_hero_released_or_flee(_target_hero_uid)
    GlobalMessageInterface.add_hero_released_message(_target_hero_uid)


    if SoldierUtils.is_lord_by_hero_uid(_target_hero_uid):
        SoldierUtils.plus_player_relation_value(_target_hero_uid, 10)

    GlobalNode.mworld_scene.player_release_hero_hook(_target_hero_uid)

# 分团系统

# 检查玩家队伍中是否有可任命为分队长的英雄（不能是主角，取队伍中排在最后面的英雄）
# 按 UI 界面排序获取队伍列表（与左边部队界面显示顺序一致）
static func _get_ui_sorted_team(_player_node: MWTeam) -> Array:
    var _team_data: Array = _player_node.json.team.duplicate(true)
    # 修复 is_leader 标记：确保 leader 标记正确
    var _leader_uid: String = _player_node.get_leader_uid()
    for _member in _team_data:
        if _member.get("uid", "") == _leader_uid:
            _member.is_leader = true
    _team_data.sort_custom(SortUtils.soldier_simple_info_sort)
    return _team_data


# 暂存玩家选择的英雄 uid（用于多步任命流程）
static var _temp_selected_hero_uid: String = ""


# 获取可任命英雄列表（返回 [{uid, name}, ...]）
static func get_appointable_hero_list() -> Array:
    var _result: Array = []
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return _result
    var _player_leader_uid: String = _player_node.get_leader_uid()
    var _sorted_team: Array = _get_ui_sorted_team(_player_node)
    for _member in _sorted_team:
        if _member.get("htype") == BSSoldierConstants.H_TYPE_ENUM.HERO:
            if _member.uid == _player_leader_uid:
                continue
            if _member.uid.begins_with("mod_"):
                continue
            var _hero_json = SoldierUtils.get_json_by_hero_uid(_member.uid)
            if _hero_json.get("is_appointed_leader", false):
                continue
            # FIX-B: 任命判定顺序 —— 忙碌/被俘/非存活英雄不能进可任命列表，否则任命后会变成失踪队伍
            if _hero_json.get("is_busy", false) or _hero_json.get("is_captured", false):
                continue
            if SoldierUtils.hero_is_busy_by_simple_json(_member):
                continue
            var _member_status = _member.get("living_status", _hero_json.get("living_status", BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE))
            if int(_member_status) != BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE:
                continue
            _result.append({
                "uid": _member.uid, 
                "name": SoldierUtils.get_nickname(_hero_json)
            })
    return _result


# 获取可分配士兵列表（返回 [{uid, name, nop}, ...]）
static func get_appointable_soldier_list() -> Array:
    var _result: Array = []
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return _result
    var _team_data: Array = _player_node.json.team
    # 按 uid 合并，计数条目（json.team 中每个士兵是独立条目）
    var _merged: Dictionary = {}
    for _member in _team_data:
        if not SoldierUtils.is_hero_by_simple_json(_member):
            var _uid: String = _member.uid
            if not _merged.has(_uid):
                var _soldier_name: String = _uid
                if GlobalSoldierInfo.soldier_dic.has(_uid):
                    _soldier_name = GlobalSoldierInfo.soldier_dic.get(_uid).name
                _merged[_uid] = {"uid": _uid, "name": _soldier_name, "count": 0}
            _merged[_uid].count += 1
    # 只保留有兵力的，按名称排序
    for _entry in _merged.values():
        if _entry.count > 0:
            _result.append(_entry)
    for _i in range(_result.size()):
        for _j in range(_i + 1, _result.size()):
            if _result[_i].name > _result[_j].name:
                var _tmp = _result[_i]
                _result[_i] = _result[_j]
                _result[_j] = _tmp
    return _result


# 选择英雄（暂存 uid）
static func select_hero_for_appointment(_hero_uid: String) -> void :
    _temp_selected_hero_uid = _hero_uid


# 仅任命已选英雄（不带兵）
static func appoint_selected_hero_only() -> void :
    if _temp_selected_hero_uid == "":
        return
    _do_appoint_hero(_temp_selected_hero_uid)
    _temp_selected_hero_uid = ""


# 任命已选英雄 + 指定士兵类型（_count 为期望数量，默认10）
static func appoint_selected_hero_with_soldier(_soldier_uid: String, _count: int = 10) -> void :
    if _temp_selected_hero_uid == "":
        return
    if _do_appoint_hero(_temp_selected_hero_uid):
        _do_split_soldier_type(_temp_selected_hero_uid, _soldier_uid, _count)
    _temp_selected_hero_uid = ""


# 核心任命逻辑（创建英雄分队的公共函数）
static func _do_appoint_hero(_hero_uid: String) -> bool:
    var _player_node = WSData.get_player_team_node()
    if _player_node == null or _get_appointed_team_node(_hero_uid) != null:
        return false
    # 对话打开后可能已换队、被俘或被其他指令占用。
    if not get_appointable_hero_list().any(func(entry): return entry.uid == _hero_uid):
        return false

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)

    # FIX-B: 深拷贝 —— 原写法只带 uid/htype 建队，会丢掉英雄 simple_json 里的 hp/装备/技能等字段
    var _hero_simple_json: Dictionary = {
        "uid": _hero_uid,
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
    }
    for _member in _player_node.json.team:
        if _member is Dictionary and _member.get("uid", "") == _hero_uid:
            _hero_simple_json = _member.duplicate(true)
            break
    _hero_simple_json["htype"] = BSSoldierConstants.H_TYPE_ENUM.HERO

    # 从玩家队伍中移除英雄
    _remove_hero_from_player_team(_hero_uid)

    # 创建新队伍（只有英雄一人）
    var _team_list: Array = [
        _hero_simple_json
    ]

    var _position: Vector2 = _player_node.global_position + Vector2(
        CommonUtils.random_num2(-50, 50), 
        CommonUtils.random_num2(-50, 50)
    )

    var _team_json: Dictionary = TeamUtils.generate_team_json(
        MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, _team_list, _position
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100
    _team_json.leader_uid = _hero_uid
    _team_json.belong_country = ""
    _team_json.team_name = SoldierUtils.get_nickname(_hero_json) + "的分队"
    _team_json.money = 100
    _team_json.appointed_leader_uid = _hero_uid
    # MWTeam.init 原本在 create_team 后才生成编号，拨款必须在此之前绑定同一个编号。
    _team_json.uid = CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.TEAM)
    if EconomyMarketBgUtils.has_active_state():
        EconomyMarketPilot1BUtils.provision_hero_squad_from_player(
            WSData.economy_data[EconomyMarketBgConstants.DATA_KEY],
            _team_json, _player_node.json, 150, 30.0, "local_buy"
        )
        _player_node.refresh_team_info(true)
    # MOD: 初始化掠夺等级和战斗胜利计数
    _team_json.looting_level = 1
    _team_json.battle_win_count = 0

    _team_json.behavior_data = {
        "patrol_origin_position": _position, 
        "patrol_radius": 150, 
        "move_distance_interval": [30, 80], 
    }

    GlobalNode.mworld_scene.create_team(_team_json)

    _hero_json["is_appointed_leader"] = true
    _hero_json["appointed_team_code"] = _team_json.uid

    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 已被任命为分队长"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )
    return true


# 分指定类型士兵给已任命的分队
# _count: 期望分配的数量(10/50/100), 实际受可用士兵数和英雄带兵上限限制
static func _do_split_soldier_type(_hero_uid: String, _soldier_uid: String, _count: int = 10) -> void :
    if _count <= 0:
        return
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return

    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return

    # 获取英雄的管理技能，计算带兵上限
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _hero_skill_manage: int = CommonUtils.get_value(_hero_json, "skill_manage", 0)
    var _hero_nop_limit: int = _hero_skill_manage * SkillConfig.HERO_MANAGE_SKILL_NOP_LIMIT_PER_LEVEL\
+ SkillConfig.HERO_MANAGE_SKILL_NOP_LIMIT_BASE

    # 统计目标队伍中已有的士兵数量（非英雄）
    var _current_soldier_count: int = 0
    for _member in _target_team_node.json.team:
        if not SoldierUtils.is_hero_by_simple_json(_member):
            _current_soldier_count += 1

    # 计算可用容量
    var _available_slots: int = _hero_nop_limit - _current_soldier_count
    if _available_slots <= 0:
        var _hero_name: String = SoldierUtils.get_nickname(_hero_json)
        var _msg: String = _hero_name + " 的带兵已达上限(" + str(_hero_nop_limit) + ")，无法再分配士兵"
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
            [_msg]
        )
        return

    # 统计该类型士兵数量（json.team 中每个士兵是独立条目）
    var _team_data: Array = _player_node.json.team
    var _soldier_count: int = 0
    for _member in _team_data:
        if _member.uid == _soldier_uid and not SoldierUtils.is_hero_by_simple_json(_member):
            _soldier_count += 1

    if _soldier_count <= 0:
        return

    # 分 _count 名士兵（不足则全分），同时受英雄带兵上限限制
    var _split_count: int = min(max(1, _count), _soldier_count)
    _split_count = min(_split_count, _available_slots)

    # 从玩家队伍移除指定类型的士兵（从后往前取）
    var _remaining: int = _split_count
    var _split_list: Array = []
    var _i: int = _team_data.size() - 1
    while _i >= 0 and _remaining > 0:
        var _member: Dictionary = _team_data[_i]
        if _member.uid == _soldier_uid and not SoldierUtils.is_hero_by_simple_json(_member):
            _member.erase("is_leader")
            _split_list.append(_member)
            _team_data.remove_at(_i)
            _remaining -= 1
        _i -= 1

    # 添加到分队长队伍
    _target_team_node.json.team.append_array(_split_list)
    _target_team_node.refresh_team_info(true)
    _player_node.refresh_team_info(true)

    var _soldier_name: String = _soldier_uid
    if GlobalSoldierInfo.soldier_dic.has(_soldier_uid):
        _soldier_name = GlobalSoldierInfo.soldier_dic.get(_soldier_uid).name
    var _msg: String = "已向分队长分配 " + str(_split_count) + " 名" + _soldier_name
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 向已任命的分队分配指定类型的士兵（_count 为期望数量，默认10）
static func split_specific_soldier_to_appointed_team(_hero_uid: String, _soldier_uid: String, _count: int = 10) -> void :
    _do_split_soldier_type(_hero_uid, _soldier_uid, _count)


# 让任命分队当前地点驻守巡视（半径100格），攻击所有玩家敌对势力
static func start_patrol_appointed_team(_hero_uid: String) -> void :
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return

    # 设置巡逻行为数据
    _team_node.json["behavior_data"] = {
        "patrol_origin_position": _team_node.global_position, 
        "patrol_radius": 450, 
        "move_distance_interval": [30, 80], 
    }

    # 清空 ai_task，防止贸易行为接管
    _team_node.json["ai_task"] = []

    # 切换到 THINKING 状态，触发巡逻
    _team_node.change_status_to_thinking()

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 开始在当前位置驻守巡视，攻击一切敌对势力"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 让任命分队当前地点驻守巡视，不攻击领主
static func start_patrol_appointed_team_no_lord(_hero_uid: String) -> void :
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return

    # 设置巡逻行为数据，标记不攻击领主
    _team_node.json["behavior_data"] = {
        "patrol_origin_position": _team_node.global_position, 
        "patrol_radius": 450, 
        "move_distance_interval": [30, 80], 
        "no_attack_lords": true, 
    }

    # 清空 ai_task，防止贸易行为接管
    _team_node.json["ai_task"] = []

    # 切换到 THINKING 状态，触发巡逻
    _team_node.change_status_to_thinking()

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 开始在当前位置驻守巡视，不会攻击领主"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 让任命分队当前地点驻守巡视，优先攻击村庄驻卫队
static func start_patrol_appointed_team_attack_garrison(_hero_uid: String) -> void :
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return

    # 设置巡逻行为数据，标记可攻击驻卫队
    _team_node.json["behavior_data"] = {
        "patrol_origin_position": _team_node.global_position, 
        "patrol_radius": 450, 
        "move_distance_interval": [30, 80], 
        "can_attack_garrison": true, 
    }

    # 清空 ai_task，防止贸易行为接管
    _team_node.json["ai_task"] = []

    # 切换到 THINKING 状态，触发巡逻
    _team_node.change_status_to_thinking()

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 开始在当前位置驻守巡视，优先攻击村庄驻卫队"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 区域巡逻：根据 ethnicity 获取该区域主要城市位置列表
# 每个区域有 2 座主要城市，全大陆有 8 座
static func _get_patrol_city_positions(_ethnicity: String) -> Array:
    var _city_codes: Array = []
    match _ethnicity:
        "":  # 全大陆
            _city_codes = ["MWCity0001", "MWCity0002", "MWCity0003", "MWCity0004", "MWCity0005", "MWCity0006", "MWCity0007", "MWCity0008"]
        WSCountryData.ETHNICITY_ENUM.ROAO:
            _city_codes = ["MWCity0001", "MWCity0002"]
        WSCountryData.ETHNICITY_ENUM.SAINA:
            _city_codes = ["MWCity0003", "MWCity0004"]
        WSCountryData.ETHNICITY_ENUM.MARKA:
            _city_codes = ["MWCity0005", "MWCity0006"]
        WSCountryData.ETHNICITY_ENUM.SHALUK:
            _city_codes = ["MWCity0007", "MWCity0008"]
    
    var _points: Array = []
    for _code in _city_codes:
        if GlobalLocationData.city_node_dic.has(_code):
            _points.append(GlobalLocationData.get_location_point(_code))
    return _points


# 区域巡逻基础配置
const PATROL_CITY_RADIUS: = 650.0


# 区域巡逻：根据 ethnicity 获取该区域所有地点，计算中心点，设置大范围巡逻
static func start_region_patrol(_hero_uid: String, _ethnicity: String) -> void :
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return

    var _city_positions: Array = _get_patrol_city_positions(_ethnicity)
    if _city_positions.is_empty():
        return

    # 设置巡逻行为数据：以区域主要城市为中心，650 半径
    _team_node.json["behavior_data"] = {
        "patrol_city_positions": _city_positions, 
        "patrol_radius": PATROL_CITY_RADIUS, 
        "move_distance_interval": [30, 80], 
        "patrol_ethnicity": _ethnicity, 
    }

    # 清空 ai_task，防止贸易行为接管
    _team_node.json["ai_task"] = []

    # 切换到 THINKING 状态，触发巡逻
    _team_node.change_status_to_thinking()

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _region_name: String = _get_region_display_name(_ethnicity)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 开始在" + _region_name + "区域巡视，攻击一切敌对势力"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 区域巡逻（不攻击领主）
static func start_region_patrol_no_lord(_hero_uid: String, _ethnicity: String) -> void :
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return

    var _city_positions: Array = _get_patrol_city_positions(_ethnicity)
    if _city_positions.is_empty():
        return

    # 设置巡逻行为数据：以区域主要城市为中心，650 半径，不攻击领主
    _team_node.json["behavior_data"] = {
        "patrol_city_positions": _city_positions, 
        "patrol_radius": PATROL_CITY_RADIUS, 
        "move_distance_interval": [30, 80], 
        "patrol_ethnicity": _ethnicity, 
        "no_attack_lords": true, 
    }

    # 清空 ai_task，防止贸易行为接管
    _team_node.json["ai_task"] = []

    # 切换到 THINKING 状态，触发巡逻
    _team_node.change_status_to_thinking()

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _region_name: String = _get_region_display_name(_ethnicity)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 开始在" + _region_name + "区域巡视，不会攻击领主"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 区域巡逻（优先攻击驻卫队）
static func start_region_patrol_attack_garrison(_hero_uid: String, _ethnicity: String) -> void :
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return

    var _city_positions: Array = _get_patrol_city_positions(_ethnicity)
    if _city_positions.is_empty():
        return

    # 设置巡逻行为数据：以区域主要城市为中心，650 半径，可攻击驻卫队
    _team_node.json["behavior_data"] = {
        "patrol_city_positions": _city_positions, 
        "patrol_radius": PATROL_CITY_RADIUS, 
        "move_distance_interval": [30, 80], 
        "patrol_ethnicity": _ethnicity, 
        "can_attack_garrison": true, 
    }

    # 清空 ai_task，防止贸易行为接管
    _team_node.json["ai_task"] = []

    # 切换到 THINKING 状态，触发巡逻
    _team_node.change_status_to_thinking()

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _region_name: String = _get_region_display_name(_ethnicity)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 开始在" + _region_name + "区域巡视，优先攻击村庄驻卫队"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# MOD: 补兵巡逻——在当前位置驻守巡视，人数不满时自动前往玩家领地补兵
static func start_replenish_patrol_appointed_team(_hero_uid: String) -> void :
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return

    # 设置巡逻行为数据，标记补兵模式
    _team_node.json["behavior_data"] = {
        "patrol_origin_position": _team_node.global_position, 
        "patrol_radius": 450, 
        "move_distance_interval": [30, 80], 
        "patrol_mode": "replenish", 
    }

    # 清空 ai_task，防止贸易行为接管
    _team_node.json["ai_task"] = []

    # 清空补兵进度（保留 mod_replenish_cooldown，防止重复下达指令绕过村庄冷却）
    _team_node.mod_replenish_target = ""
    _team_node.mod_replenish_state = "none"
    # MOD: 玩家重新下达补兵指令，清除暂停标记
    _team_node.mod_replenish_paused = false

    # 切换到 THINKING 状态，触发巡逻
    _team_node.change_status_to_thinking()

    var _hero_json2 = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _msg: String = SoldierUtils.get_nickname(_hero_json2) + " 开始补兵巡逻，将自动前往己方领地补充兵力"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# MOD: 区域补兵巡逻——在指定区域巡视，人数不满时自动前往玩家领地补兵
static func start_replenish_region_patrol_appointed_team(_hero_uid: String, _ethnicity: String) -> void :
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return

    var _city_positions: Array = _get_patrol_city_positions(_ethnicity)
    if _city_positions.is_empty():
        return

    _team_node.json["behavior_data"] = {
        "patrol_city_positions": _city_positions, 
        "patrol_radius": PATROL_CITY_RADIUS, 
        "move_distance_interval": [30, 80], 
        "patrol_ethnicity": _ethnicity, 
        "patrol_mode": "replenish", 
    }

    _team_node.json["ai_task"] = []
    # 清空补兵进度（保留 mod_replenish_cooldown，防止重复下达指令绕过村庄冷却）
    _team_node.mod_replenish_target = ""
    _team_node.mod_replenish_state = "none"
    # MOD: 玩家重新下达补兵指令，清除暂停标记
    _team_node.mod_replenish_paused = false
    _team_node.change_status_to_thinking()

    var _hero_json2 = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _region_name: String = _get_region_display_name(_ethnicity)
    var _msg: String = SoldierUtils.get_nickname(_hero_json2) + " 开始在" + _region_name + "区域补兵巡逻，将自动前往己方领地补充兵力"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 获取区域显示名称
static func _get_region_display_name(_ethnicity: String) -> String:
    match _ethnicity:
        WSCountryData.ETHNICITY_ENUM.ROAO:
            return "罗奥"
        WSCountryData.ETHNICITY_ENUM.SAINA:
            return "塞娜"
        WSCountryData.ETHNICITY_ENUM.MARKA:
            return "马尔科"
        WSCountryData.ETHNICITY_ENUM.SHALUK:
            return "沙鲁克"
        _:
            return "罗德里"


static func has_appointable_hero() -> bool:
    return not get_appointable_hero_list().is_empty()


# 沿用面板从后往前的选择顺序，建队、资格检查和拨款共用同一入口。
static func appoint_hero_only() -> void:
    var candidates := get_appointable_hero_list()
    if not candidates.is_empty():
        _do_appoint_hero(candidates.back().uid)


# 从已任命英雄处：分兵（从玩家队伍分士兵给该英雄的队伍）
static func split_soldiers_to_appointed_team(_hero_uid: String) -> void :
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return

    # 找到该英雄的任命队伍
    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return

    # 获取英雄的管理技能，计算带兵上限
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _hero_skill_manage: int = CommonUtils.get_value(_hero_json, "skill_manage", 0)
    var _hero_nop_limit: int = _hero_skill_manage * SkillConfig.HERO_MANAGE_SKILL_NOP_LIMIT_PER_LEVEL\
+ SkillConfig.HERO_MANAGE_SKILL_NOP_LIMIT_BASE

    # 统计目标队伍中已有的士兵数量（非英雄）
    var _current_soldier_count: int = 0
    for _member in _target_team_node.json.team:
        if not SoldierUtils.is_hero_by_simple_json(_member):
            _current_soldier_count += 1

    # 计算可用容量
    var _available_slots: int = _hero_nop_limit - _current_soldier_count
    if _available_slots <= 0:
        var _hero_name: String = SoldierUtils.get_nickname(_hero_json)
        var _msg: String = _hero_name + " 的带兵已达上限(" + str(_hero_nop_limit) + ")，无法再分配士兵"
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
            [_msg]
        )
        return

    # 统计玩家队伍中的士兵数量（非英雄）
    var _team_data: Array = _player_node.json.team
    var _soldier_count: int = 0
    for _member in _team_data:
        if not SoldierUtils.is_hero_by_simple_json(_member):
            _soldier_count += 1

    if _soldier_count <= 0:
        return

    # 分10名士兵（不足则全分），同时受英雄带兵上限限制
    var _split_count: int = min(10, _soldier_count)
    _split_count = min(_split_count, _available_slots)

    # 从玩家队伍中移除士兵
    var _split_soldiers: Array = _remove_soldiers_from_player_team_v2(_player_node, _split_count)

    # 添加到分队长队伍
    _target_team_node.json.team.append_array(_split_soldiers)
    _target_team_node.refresh_team_info(true)

    var _msg: String = "已向 " + SoldierUtils.get_nickname(_hero_json) + " 的队伍分配 " + str(_split_count) + " 名士兵"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 从已任命英雄处：归队（英雄和士兵返回玩家队伍）
static func return_appointed_hero_to_player(_hero_uid: String) -> void :
    if EconomySelfCaravanUtils.is_leading_live(_hero_uid):
        GlobalMessageInterface.show_center_message("请先交接自建商队，再让领队归队。", 3.0)
        return
    var _player_node = WSData.get_player_team_node()
    if _player_node == null or not is_instance_valid(_player_node):
        return

    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)

    if _target_team_node.get_current_battle_id() != "":
        GlobalMessageInterface.show_center_message("分队正在接战，战后才能召回。", 3.0)
        return
    if _target_team_node is MWTeamVillager:
        _target_team_node.clear_field_order()
    # 战利品：归队前先结算，避免分队消失后战利品永久卡在英雄身上
    _settle_appointed_team_loot(_hero_json, _player_node)

    # BUGFIX: 单英雄归队漏合并——与 recall_appointed_hero 对齐，归队前把分队钱/货/粮并回主队，否则随节点销毁消失
    _merge_squad_money_goods_to_player(_target_team_node.json, _player_node.json)
    # 先取出已分配英雄列表（节点会在下面被释放，必须提前读取）
    var _assigned_list: Array = _target_team_node.json.get("assigned_heroes", [])

    # 将分队的所有成员加回玩家队伍（清除 is_leader 标记，防止篡改主角位置）
    var _team_array: Array = _target_team_node.json.team
    for _member in _team_array:
        _member.erase("is_leader")
        _player_node.json.team.append(_member)

    _player_node.refresh_team_info(true)

    # 移除分队
    var _team_uid: String = _target_team_node.json.uid
    _target_team_node.json.erase("appointed_leader_uid")
    _target_team_node.json.erase("assigned_heroes")
    WSData.other_team_data.erase(_team_uid)
    WSData.team_node_info.erase(_team_uid)
    if is_instance_valid(_target_team_node):
        _target_team_node.queue_free()

    # 清除标记
    _hero_json.erase("is_appointed_leader")
    _hero_json.erase("appointed_team_code")
    # MOD: 清除已分配英雄的标记（使用提前取出的列表）
    for _assigned_uid in _assigned_list:
        var _assigned_hj = SoldierUtils.get_json_by_hero_uid(_assigned_uid)
        if not _assigned_hj.is_empty():
            _assigned_hj.erase("assigned_to_team")

    # 消息
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 已归队"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 检查是否有已任命的分队
static func has_appointed_team() -> bool:
    for _uid in WSData.team_node_info:
        var _node = WSData.team_node_info[_uid]
        if is_instance_valid(_node) and _node is MWTeam and _node.json.get("appointed_leader_uid", "") != "":
            if is_instance_valid(_node) and not _node.is_queued_for_deletion():
                return true
    return false


# 召回所有分队长（通过墨言）
static func recall_appointed_hero() -> void :
    var _player_node = WSData.get_player_team_node()
    if _player_node == null or not is_instance_valid(_player_node):
        return

    # 收集所有已任命的分队（避免在遍历时修改字典）
    var _to_recall: Array = []
    var skipped_caravan := false
    for _uid in WSData.team_node_info:
        var _node = WSData.team_node_info[_uid]
        if is_instance_valid(_node) and _node is MWTeam and _node.json.get("appointed_leader_uid", "") != "":
            if is_instance_valid(_node) and not _node.is_queued_for_deletion():
                if _node.get_current_battle_id() != "" or EconomySelfCaravanUtils.is_leading_live(_node.json.appointed_leader_uid):
                    skipped_caravan = true
                    continue
                _to_recall.append({"node": _node, "uid": _uid, "hero_uid": _node.json.appointed_leader_uid})

    if skipped_caravan:
        GlobalMessageInterface.show_center_message("已保留接战或带队行商的分队，战后或交班后可召回。", 3.0)
    if _to_recall.is_empty():
        return

    var _hero_name_list: Array = []
    for _info in _to_recall:
        var _team_node = _info.node
        if _team_node is MWTeamVillager:
            _team_node.clear_field_order()
        var _hero_uid: String = _info.hero_uid
        var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)

        # 战利品：归队前先结算，避免分队消失后战利品永久卡在英雄身上
        _settle_appointed_team_loot(_hero_json, _player_node)

        # 先取出已分配英雄列表（节点会在下面被释放，必须提前读取）
        var _assigned_list2: Array = _team_node.json.get("assigned_heroes", [])

        # 将分队的所有成员加回玩家队伍（清除 is_leader 标记，防止篡改主角位置）
        var _team_array: Array = _team_node.json.team
        for _member in _team_array:
            _member.erase("is_leader")
            _player_node.json.team.append(_member)

        # FIX-B: 钱货合并 —— 分队节点释放前，把分队自己持有的钱/货/粮并回玩家主队，
        # 否则这部分钱货会随节点销毁凭空消失（5.0 的召回只搬人不搬钱货）
        _merge_squad_money_goods_to_player(_team_node.json, _player_node.json)

        # 移除分队
        _team_node.json.erase("appointed_leader_uid")
        _team_node.json.erase("assigned_heroes")
        WSData.other_team_data.erase(_info.uid)
        WSData.team_node_info.erase(_info.uid)
        if is_instance_valid(_team_node):
            _team_node.queue_free()

        # 清除标记
        _hero_json.erase("is_appointed_leader")
        _hero_json.erase("appointed_team_code")
        # MOD: 清除已分配英雄的标记（使用提前取出的列表）
        for _assigned_uid in _assigned_list2:
            var _assigned_hj = SoldierUtils.get_json_by_hero_uid(_assigned_uid)
            if not _assigned_hj.is_empty():
                _assigned_hj.erase("assigned_to_team")

        _hero_name_list.append(SoldierUtils.get_nickname(_hero_json))

    _player_node.refresh_team_info(true)

    # 消息
    var _msg: String = ", ".join(_hero_name_list) + " 已全部归队"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# FIX-B: 清巡逻字段 —— 分队从巡逻切到跟随/停止跟随时，旧巡逻参数必须清掉，
# 否则 behavior_data 里残留 patrol_radius/patrol_origin_position 等键，队伍会一边跟随一边往旧巡逻点跑
static func _clear_appointed_patrol_fields(_behavior_data: Dictionary) -> void :
    _behavior_data.erase("patrol_radius")
    _behavior_data.erase("patrol_origin_position")
    _behavior_data.erase("patrol_city_positions")
    _behavior_data.erase("patrol_ethnicity")
    _behavior_data.erase("move_distance_interval")


# FIX-B: 钱货合并 —— 把分队 json 的 money/goods/food 并入主队 json，分队侧置空
# BUGFIX-刷钱: 任命分队创建时(_do_appoint_hero等)白送 100金/100粮 作启动补贴。合并必须扣除该初始补贴、只并「战斗/经营净增」——
# 否则「任命(白得100)+召回/归队(并回100)」可无限刷钱
const APPOINTED_SQUAD_INITIAL_MONEY: = 100
const APPOINTED_SQUAD_INITIAL_FOOD: = 100

static func _merge_squad_money_goods_to_player(_squad_json: Dictionary, _main_json: Dictionary) -> void :
    var _is_1c_real: bool = bool(_squad_json.get("p1c_real_supply", false))
    if _is_1c_real and WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY) is Dictionary:
        EconomyMarketPilot1BUtils.settle_hero_squad_recall_or_disband(
            WSData.economy_data[EconomyMarketBgConstants.DATA_KEY],
            str(_squad_json.get("uid", "")), _main_json, "recall"
        )
    var _deduct: int = 0 if _is_1c_real else APPOINTED_SQUAD_INITIAL_MONEY
    var _squad_money: int = int(_squad_json.get("money", 0)) - _deduct
    if _squad_money > 0:
        _main_json["money"] = int(_main_json.get("money", 0)) + _squad_money
        _squad_json["money"] = 0

    var _squad_goods: Array = _squad_json.get("goods", [])
    if not _squad_goods.is_empty():
        var _main_goods: Array = _main_json.get("goods", [])
        for _squad_entry in _squad_goods:
            if not(_squad_entry is Dictionary) or not _squad_entry.has("item"):
                continue
            var _count: int = int(_squad_entry.get("count", 0))
            if _count <= 0:
                continue
            var _target_json = GoodsUtils.find_goods_json_equals(_main_goods, _squad_entry.item)
            if _target_json == null:
                _target_json = {"item": _squad_entry.item.duplicate(true), "count": _count}
                _main_goods.append(_target_json)
            else:
                _target_json["count"] = int(_target_json.get("count", 0)) + _count
            if _squad_entry.has("detail"):
                if not _target_json.has("detail"):
                    _target_json["detail"] = []
                _target_json.detail.append_array(_squad_entry.detail)
        _main_json["goods"] = _main_goods
        _squad_json["goods"] = []

    # 实拨粮食属于主队，只有旧制分队需要扣除初始赠粮。
    var _squad_food: float = float(_squad_json.get("food_stock_value", 0)) - (0 if _is_1c_real else APPOINTED_SQUAD_INITIAL_FOOD)
    if _squad_food > 0:
        if _main_json.has("food_stock_value") or not (_main_json.get("goods") is Array):
            _main_json["food_stock_value"] = float(_main_json.get("food_stock_value", 0)) + _squad_food
        else:
            FoodUtils.return_squad_rations(_main_json.goods, _squad_json, _squad_food)
        _squad_json["food_stock_value"] = 0


# 辅助函数：根据英雄uid找到已任命的分队节点
static func _get_appointed_team_node(_hero_uid: String):
    for _uid in WSData.team_node_info:
        var _node = WSData.team_node_info[_uid]
        if is_instance_valid(_node) and _node is MWTeam and _node.json.get("appointed_leader_uid", "") == _hero_uid:
            if is_instance_valid(_node) and not _node.is_queued_for_deletion():
                return _node
    return null


# 检查是否有丢失的英雄（标记了is_appointed_leader或assigned_to_team但分队已不存在）
static func has_lost_appointed_heroes() -> bool:
    var _player_node = WSData.get_player_team_node()
    if _player_node == null or not is_instance_valid(_player_node):
        return false

    # 收集所有活跃分队的英雄uid
    var _active_uids: Array = []
    for _uid in WSData.team_node_info:
        var _node = WSData.team_node_info[_uid]
        if is_instance_valid(_node) and _node is MWTeam and not _node.is_queued_for_deletion():
            var _leader_uid: String = _node.json.get("appointed_leader_uid", "")
            if _leader_uid != "":
                _active_uids.append(_leader_uid)
            for _assigned_uid in _node.json.get("assigned_heroes", []):
                _active_uids.append(_assigned_uid)

    # 检查所有英雄
    var _hero_data: Dictionary = GlobalSoldierInfo.hero_dic
    for _hero_uid in _hero_data.keys():
        var _hero_json: Dictionary = _hero_data[_hero_uid]
        var _is_appointed: bool = _hero_json.get("is_appointed_leader", false)
        var _is_assigned: bool = _hero_json.get("assigned_to_team", "") != ""
        if not _is_appointed and not _is_assigned:
            continue
        if _active_uids.has(_hero_uid):
            continue
        return true  # 发现丢失的英雄

    return false


# 恢复丢失的英雄（通过墨言"寻人"功能）
# 找到标记了is_appointed_leader/assigned_to_team但分队不存在的英雄
# 清除标记，加回玩家队伍
static func recover_lost_appointed_heroes() -> void:
    var _player_node = WSData.get_player_team_node()
    if _player_node == null or not is_instance_valid(_player_node):
        return

    # 收集所有活跃分队的英雄uid
    var _active_uids: Array = []
    for _uid in WSData.team_node_info:
        var _node = WSData.team_node_info[_uid]
        if is_instance_valid(_node) and _node is MWTeam and not _node.is_queued_for_deletion():
            var _leader_uid: String = _node.json.get("appointed_leader_uid", "")
            if _leader_uid != "":
                _active_uids.append(_leader_uid)
            for _assigned_uid in _node.json.get("assigned_heroes", []):
                _active_uids.append(_assigned_uid)

    var _recovered_names: Array = []
    var _hero_data: Dictionary = GlobalSoldierInfo.hero_dic
    for _hero_uid in _hero_data.keys():
        var _hero_json: Dictionary = _hero_data[_hero_uid]
        var _is_appointed: bool = _hero_json.get("is_appointed_leader", false)
        var _is_assigned: bool = _hero_json.get("assigned_to_team", "") != ""
        if not _is_appointed and not _is_assigned:
            continue
        if _active_uids.has(_hero_uid):
            continue

        # 失踪后只有独立记录的未花预算可退，随队钱货和粮食不能凭空补发。
        var lost_uid := str(_hero_json.get("appointed_team_code", ""))
        var market = WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY)
        if _is_appointed and not lost_uid.is_empty() and market is Dictionary and not WSData.other_team_data.has(lost_uid):
            EconomyMarketPilot1BUtils.settle_hero_squad_recall_or_disband(market, lost_uid, _player_node.json, "recovered")
        # 丢失的英雄 — 恢复
        _hero_json.erase("is_appointed_leader")
        _hero_json.erase("appointed_team_code")
        _hero_json.erase("assigned_to_team")

        # 检查是否已在玩家队伍中
        var _already_in_team: bool = false
        for _member in _player_node.json.team:
            if _member is Dictionary and _member.get("uid", "") == _hero_uid:
                _already_in_team = true
                break

        if not _already_in_team:
            var recovered := {"uid": _hero_uid, "htype": BSSoldierConstants.H_TYPE_ENUM.HERO}
            SoldierUtils.repair_simple_json(recovered)
            _player_node.json.team.append(recovered)

        _recovered_names.append(SoldierUtils.get_nickname(_hero_json))

    if not _recovered_names.is_empty():
        _player_node.refresh_team_info(true)
        var _msg: String = "已寻回失踪的将领：" + "、".join(_recovered_names)
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
            [_msg]
        )


# 从玩家队伍中移除指定英雄
static func _remove_hero_from_player_team(_hero_uid: String) -> void :
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return
    var _team_array: Array = _player_node.json.team
    var _i: int = _team_array.size() - 1
    while _i >= 0:
        var _member: Dictionary = _team_array[_i]
        if _member.get("uid") == _hero_uid:
            _team_array.remove_at(_i)
            _player_node.refresh_team_info(true)
            break
        _i -= 1


# 从玩家队伍中移除指定数量的士兵，返回移除的士兵列表
static func _remove_soldiers_from_player_team_v2(_player_node: MWTeam, _count: int) -> Array:
    var _result: Array = []
    if _player_node == null or _count <= 0:
        return _result
    var _team_array: Array = _player_node.json.team
    var _removed: int = 0
    var _i: int = _team_array.size() - 1
    while _i >= 0 and _removed < _count:
        var _member: Dictionary = _team_array[_i]
        if not SoldierUtils.is_hero_by_simple_json(_member):
            _result.append(_member.duplicate(true))
            _team_array.remove_at(_i)
            _removed += 1
        _i -= 1
    _player_node.refresh_team_info(true)
    return _result# 让已任命的分队跟随玩家
static func start_follow_appointed_team(_hero_uid: String) -> void :
    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return

    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return

    # 设置跟随玩家，并永久禁止分队主动碰撞玩家（防止连续弹窗）
    _target_team_node.move_to_team(_player_node)
    _target_team_node.will_attack_player = false
    _target_team_node.will_attack_player_counter = -1

    # 标记跟随状态
    var _behavior_data: Dictionary = _target_team_node.json.get("behavior_data", {})
    # FIX-B: 清巡逻字段 —— 跟随前清掉旧巡逻半径/原点，否则会跟着旧巡逻点跑
    _clear_appointed_patrol_fields(_behavior_data)
    _behavior_data["appointed_state"] = "FOLLOWING"
    _target_team_node.json["behavior_data"] = _behavior_data

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 的队伍开始跟随你"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 让已任命的分队停止跟随玩家
static func stop_follow_appointed_team(_hero_uid: String) -> void :
    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return

    # 停止跟随
    _target_team_node.reset_move_target_node()
    _target_team_node.change_status_to_idle()

    # 清除跟随标记，恢复攻击玩家状态，回到巡逻
    # BUGFIX-永久免战: 原写法 counter=-1 让恢复机制彻底失效(唯一恢复路径是 _physics_process 里
    # counter>0 倒数到 0 才置 true), 分队变成永久无敌友军。改为与 not_attack_player() 同款的 60*8,
    # 即停止跟随后 8 秒内不打玩家(避免立即弹窗), 之后恢复正常敌对。
    _target_team_node.will_attack_player = false
    _target_team_node.will_attack_player_counter = 60 * 8
    var _behavior_data: Dictionary = _target_team_node.json.get("behavior_data", {})
    _behavior_data.erase("appointed_state")
    # BUGFIX: 停止跟随后回到巡逻——重建巡逻参数（patrol_radius 在 start_follow 时已清，此处须重建，否则 patrol_radius=0 巡逻分支为假、分队原地发呆）
    _behavior_data["patrol_radius"] = 150
    _behavior_data["patrol_origin_position"] = _target_team_node.global_position
    _behavior_data["move_distance_interval"] = [30, 80]
    _target_team_node.json["behavior_data"] = _behavior_data

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 的队伍停止跟随"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 检查已任命的分队是否正在跟随玩家
static func is_appointed_team_following(_hero_uid: String) -> bool:
    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return false
    var _behavior_data: Dictionary = _target_team_node.json.get("behavior_data", {})
    return _behavior_data.get("appointed_state", "") == "FOLLOWING"

# 检查已任命的分队是否没有在跟随玩家
static func is_appointed_team_not_following(_hero_uid: String) -> bool:
    return not is_appointed_team_following(_hero_uid)

# 战利品收缴系统

# 检查任命英雄是否有战利品可收缴（从英雄背包读取）
static func has_loot_for_appointed_team(_hero_uid: String) -> bool:
    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    if _hero_json.is_empty():
        return false
    return _hero_json.get("appointed_team_loot_money", 0) > 0


# 结算任命分队英雄身上累积的战利品到玩家（归队/召回/战败时统一调用）
# 返回实际结算的金额；无战利品或玩家队伍无效时返回0
static func _settle_appointed_team_loot(_hero_json: Dictionary, _player_node) -> int:
    if _hero_json.is_empty() or _player_node == null or not is_instance_valid(_player_node):
        return 0
    var _money: int = _hero_json.get("appointed_team_loot_money", 0)
    if _money <= 0:
        return 0
    _player_node.json.money = _player_node.json.get("money", 0) + _money
    _hero_json["appointed_team_loot_money"] = 0
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
        ["从" + SoldierUtils.get_nickname(_hero_json) + "处收缴了" + str(_money) + "德里战利品。"])
    return _money


# 收缴任命英雄的战利品（从英雄背包转移到玩家）
static func collect_loot_from_appointed_team(_hero_uid: String) -> void:
    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    if _hero_json.is_empty():
        return
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return
    _settle_appointed_team_loot(_hero_json, _player_node)


# 英雄分配系统

# 获取可分配到分队的英雄列表（从玩家队伍中选取）
# 排除：主角、已任命为分队长的英雄、MOD角色、已分配到其他分队的英雄
static func get_assignable_hero_list_for_appointed_team() -> Array:
    var _result: Array = []
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return _result
    var _player_leader_uid: String = _player_node.get_leader_uid()
    var _sorted_team: Array = _get_ui_sorted_team(_player_node)
    for _member in _sorted_team:
        if _member.get("htype") != BSSoldierConstants.H_TYPE_ENUM.HERO:
            continue
        if _member.uid == _player_leader_uid:
            continue
        if _member.uid.begins_with("mod_"):
            continue
        var _hero_json = SoldierUtils.get_json_by_hero_uid(_member.uid)
        if _hero_json.is_empty():
            continue
        # 排除已任命为分队长的英雄
        if _hero_json.get("is_appointed_leader", false):
            continue
        # 排除已分配到其他分队的英雄
        if _hero_json.has("assigned_to_team"):
            continue
        _result.append({ "uid": _member.uid, "name": SoldierUtils.get_nickname(_hero_json) })
    return _result

# 检查是否有可分配的英雄
static func has_assignable_hero_for_appointed_team() -> bool:
    return get_assignable_hero_list_for_appointed_team().size() > 0

# 获取分队当前英雄数量（含队长）
static func get_appointed_team_hero_count(_hero_uid: String) -> int:
    var _team_node = _get_appointed_team_node(_hero_uid)
    if _team_node == null:
        return 0
    var _count: int = 0
    for _member in _team_node.json.team:
        if SoldierUtils.is_hero_by_simple_json(_member):
            _count += 1
    return _count

# 检查分队英雄位是否已满（最多3人含队长）
static func is_appointed_team_hero_slots_full(_hero_uid: String) -> bool:
    return get_appointed_team_hero_count(_hero_uid) >= MWConfig.MOD_APPOINTED_TEAM_MAX_HEROES

# 将英雄分配到分队
static func assign_hero_to_appointed_team(_target_hero_uid: String, _assigned_hero_uid: String) -> void:
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return
    var _target_team_node = _get_appointed_team_node(_target_hero_uid)
    if _target_team_node == null:
        return
    # 检查英雄位是否已满
    if is_appointed_team_hero_slots_full(_target_hero_uid):
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
            ["英雄位已满，无法再分配英雄"]
        )
        return
    var _assigned_hero_json = SoldierUtils.get_json_by_hero_uid(_assigned_hero_uid)
    if _assigned_hero_json.is_empty():
        return
    # 从玩家队伍中获取英雄的完整simple_json并移除
    var _hero_simple_json: Dictionary = {}
    var _team_array: Array = _player_node.json.team
    var _i: int = _team_array.size() - 1
    while _i >= 0:
        var _member: Dictionary = _team_array[_i]
        if _member.get("uid") == _assigned_hero_uid:
            _hero_simple_json = _member.duplicate(true)
            _team_array.remove_at(_i)
            break
        _i -= 1
    if _hero_simple_json.is_empty():
        return
    # 清除is_leader标记，防止篡改主角位置
    _hero_simple_json.erase("is_leader")
    # 添加到分队（使用完整的simple_json，保留hp等字段）
    _target_team_node.json.team.append(_hero_simple_json)
    # 记录分配关系
    var _assigned_list: Array = _target_team_node.json.get("assigned_heroes", [])
    _assigned_list.append(_assigned_hero_uid)
    _target_team_node.json["assigned_heroes"] = _assigned_list
    _assigned_hero_json["assigned_to_team"] = _target_team_node.json.uid
    # 刷新队伍信息（触发技能重算）
    _target_team_node.refresh_team_info(true)
    _player_node.refresh_team_info(true)
    var _target_name: String = SoldierUtils.get_nickname(SoldierUtils.get_json_by_hero_uid(_target_hero_uid))
    var _assigned_name: String = SoldierUtils.get_nickname(_assigned_hero_json)
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
        [_assigned_name + " 已分配到 " + _target_name + " 的分队"]
    )


# 跟随作战系统

# 开始跟随作战：跟随玩家，80px内有敌人自动攻击
static func start_combat_follow_appointed_team(_hero_uid: String) -> void :
    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return

    _target_team_node.move_to_team(_player_node)
    _target_team_node.will_attack_player = false
    _target_team_node.will_attack_player_counter = -1

    var _behavior_data: Dictionary = _target_team_node.json.get("behavior_data", {})
    # FIX-B: 清巡逻字段 —— 跟随作战前清掉旧巡逻参数
    _clear_appointed_patrol_fields(_behavior_data)
    _behavior_data["appointed_state"] = "COMBAT_FOLLOW"
    _target_team_node.json["behavior_data"] = _behavior_data

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 的队伍开始跟随你作战"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 停止跟随作战
static func stop_combat_follow_appointed_team(_hero_uid: String) -> void :
    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return

    var _behavior_data: Dictionary = _target_team_node.json.get("behavior_data", {})
    _behavior_data.erase("appointed_state")
    # BUGFIX: 停止跟随作战后回到巡逻——重建巡逻参数（patrol_radius 在 start_combat_follow 时已清，此处须重建，否则分队原地发呆）
    _behavior_data["patrol_radius"] = 150
    _behavior_data["patrol_origin_position"] = _target_team_node.global_position
    _behavior_data["move_distance_interval"] = [30, 80]
    _target_team_node.json["behavior_data"] = _behavior_data
    # FIX-B: 清残留移动目标 —— 不清会直接往跟随时的旧目标点跑
    _target_team_node.clear_move_info()

    _target_team_node.change_status_to_thinking()

    var _hero_json = SoldierUtils.get_json_by_hero_uid(_hero_uid)
    var _msg: String = SoldierUtils.get_nickname(_hero_json) + " 的队伍停止跟随作战"
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_msg]
    )


# 检查是否在跟随作战
static func is_appointed_team_combat_following(_hero_uid: String) -> bool:
    var _target_team_node = _get_appointed_team_node(_hero_uid)
    if _target_team_node == null:
        return false
    var _behavior_data: Dictionary = _target_team_node.json.get("behavior_data", {})
    return _behavior_data.get("appointed_state", "") == "COMBAT_FOLLOW"


# 检查是否没有在跟随作战
static func is_appointed_team_not_combat_following(_hero_uid: String) -> bool:
    return not is_appointed_team_combat_following(_hero_uid)


# 村庄驻卫者系统
const GARRISON_SOLDIER_MAP: Dictionary = {
    WSCountryData.COUNTRY_NAME_ENUM.LUCIANA: {
        "cane": "regular_soldier_0044", "archer": "regular_soldier_0013",
        "cavalry": "regular_soldier_0016", "crossbow": "regular_soldier_0009", "regular": "regular_soldier_0015",
    },
    WSCountryData.COUNTRY_NAME_ENUM.EDRAS: {
        "cane": "regular_soldier_0047", "archer": "regular_soldier_0009",
        "cavalry": "regular_soldier_0006", "crossbow": "regular_soldier_0010", "regular": "regular_soldier_0005",
    },
    WSCountryData.COUNTRY_NAME_ENUM.DORDAR: {
        "cane": "regular_soldier_0045", "archer": "regular_soldier_0027",
        "cavalry": "regular_soldier_0026", "crossbow": "regular_soldier_0025", "regular": "regular_soldier_0024",
    },
    WSCountryData.COUNTRY_NAME_ENUM.HASKAL: {
        "cane": "regular_soldier_0046", "archer": "regular_soldier_0034",
        "cavalry": "regular_soldier_0033", "crossbow": "regular_soldier_0034", "regular": "regular_soldier_0032",
    },
}

const COUNTRY_LORD_MAP: Dictionary = {
    WSCountryData.COUNTRY_NAME_ENUM.LUCIANA: ["lord_hero_0001", "lord_hero_0002", "lord_hero_0009", "lord_hero_0010", "lord_hero_0014"],
    WSCountryData.COUNTRY_NAME_ENUM.EDRAS: ["lord_hero_0003", "lord_hero_0004", "lord_hero_0011", "lord_hero_0015", "mod_lord_hero_0001", "mod_lord_hero_0002"],
    WSCountryData.COUNTRY_NAME_ENUM.DORDAR: ["lord_hero_0005", "lord_hero_0006", "lord_hero_0012"],
    WSCountryData.COUNTRY_NAME_ENUM.HASKAL: ["lord_hero_0007", "lord_hero_0008", "lord_hero_0013"],
}


static func _should_spawn_garrison_for_country(_country_code: String) -> bool:
    # MOD: 所有国家都有驻军, 不检查是否敌对
    # 本国驻军由原版对话系统判断是否可攻击(友好时不可攻击)
    # 是否已有驻军由调用方 spawn_garrison_teams_for_country 中的 _has_garrison_teams_for_village 检查
    return true

static func _has_garrison_teams_for_country(_country_code: String) -> bool:
    for _team_node in WSData.team_node_info.values():
        if not is_instance_valid(_team_node):
            continue
        if _team_node.json.get("leader_uid", "") == "village_guard"\
        and _team_node.get_belong_country() == _country_code:
            return true
    return false


# MOD: 按村庄检查是否已有驻卫者
static func _has_garrison_teams_for_village(_location_code: String) -> bool:
    for _team_node in WSData.team_node_info.values():
        if not is_instance_valid(_team_node):
            continue
        if _team_node.json.get("leader_uid", "") == "village_guard"\
        and _team_node.json.get("garrison_location_code", "") == _location_code:
            return true
    return false


# MOD: 按村庄检查是否已有守军
static func _has_defender_teams_for_village(_location_code: String) -> bool:
    for _team_node in WSData.team_node_info.values():
        if not is_instance_valid(_team_node):
            continue
        if _team_node.json.get("leader_uid", "") == "village_defender"\
        and _team_node.json.get("garrison_location_code", "") == _location_code:
            return true
    return false


# 每轮补驻军只扫描一次现有队伍。存档中尚未挂到场景的驻卫者也占位。
static func _occupied_garrisons() -> Dictionary:
    var occupied := {}
    for node in WSData.team_node_info.values():
        if not is_instance_valid(node):
            continue
        var leader: String = node.json.get("leader_uid", "")
        if leader == "village_guard" or leader == "village_defender":
            occupied[node.json.get("garrison_location_code", "")] = true
    for team in WSData.other_team_data.values():
        if team is Dictionary and team.get("leader_uid", "") == "village_guard":
            occupied[team.get("garrison_location_code", "")] = true
    return occupied


static func spawn_garrison_teams_for_country(_country_code: String) -> void:
    _schedule_garrisons([_country_code], false)


static func _schedule_garrisons(countries: Array, stagger: bool) -> void:
    var occupied := _occupied_garrisons()
    var player: MWTeam = WSData.get_player_team_node()
    var pending := []
    for code: String in LocationUtils.get_location_code_list_by_type(LocationConstants.LOCATION_TYPE_ENUM.VILLAGE):
        if occupied.has(code) or LocationUtils.get_location_data(code).get("mod_garrison_defeated", false):
            continue
        var country: String = WSLocationData.get_belong_country(code)
        if not countries.has(country) or not GARRISON_SOLDIER_MAP.has(country) or not _should_spawn_garrison_for_country(country):
            continue
        var village = GlobalLocationData.get_location_node(code)
        if not is_instance_valid(village):
            continue
        # 附近的两扇门同时布防。远处每帧处理一个村，存档前由 TeamUtils 排空队列。
        if stagger and is_instance_valid(player):
            var distance_sq := player.global_position.distance_squared_to(GlobalLocationData.get_location_point(code))
            if distance_sq > 400 * 400:
                pending.append({"distance_sq": distance_sq, "country": country, "code": code})
                continue
        _spawn_garrison_pair(country, code)
    pending.sort_custom(func(a, b): return a.distance_sq < b.distance_sq)
    for entry in pending:
        TeamUtils.queue_team_factory(_spawn_pending_garrison.bind(
            GlobalNode.mworld_scene.get_instance_id(), entry.country, entry.code))


static func _spawn_pending_garrison(world_id: int, country: String, code: String) -> void:
    if not is_instance_valid(GlobalNode.mworld_scene) or GlobalNode.mworld_scene.get_instance_id() != world_id:
        return
    if WSLocationData.get_belong_country(code) != country or not _should_spawn_garrison_for_country(country):
        return
    if LocationUtils.get_location_data(code).get("mod_garrison_defeated", false) or _occupied_garrisons().has(code):
        return
    _spawn_garrison_pair(country, code)


static func _spawn_garrison_pair(_country_code: String, _location_code: String) -> void:
    var _soldier_map: Dictionary = GARRISON_SOLDIER_MAP[_country_code]
    var _country_name: String = CountryUtils.get_country_name_by_country_code(_country_code)
    var _village_pos: Vector2 = GlobalLocationData.get_location_point(_location_code)
    var _location_node = GlobalLocationData.get_location_node(_location_code)
    if not _location_node:
        return
    # 获取村庄前后门两个入口位置
    var _entrance1: Vector2 = _location_node.get_near_entrance_position(_village_pos + Vector2(0, -500))
    var _entrance2: Vector2 = _location_node.get_near_entrance_position(_village_pos + Vector2(0, 500))
    if _entrance1.distance_squared_to(_entrance2) < 100:
        _entrance1 = _location_node.get_near_entrance_position(_village_pos + Vector2(-500, 0))
        _entrance2 = _location_node.get_near_entrance_position(_village_pos + Vector2(500, 0))
    _spawn_single_garrison_team(_country_code, _country_name, _soldier_map, _entrance1, _location_code)
    _spawn_single_garrison_team(_country_code, _country_name, _soldier_map, _entrance2, _location_code)



static func _spawn_single_garrison_team(
    _country_code: String, _country_name: String, _soldier_map: Dictionary, _entrance_pos: Vector2,
    _location_code: String = ""
) -> void :
    # 紧贴村庄门口，周围30格像素左右随机偏移
    var _offset: Vector2 = Vector2(CommonUtils.random_num2(-30, 30), CommonUtils.random_num2(-30, 30))
    var _position: Vector2 = _entrance_pos + _offset
    var _map_size: Vector2 = GlobalNode.mworld_scene.map_size
    _position.x = clampf(_position.x, 50, _map_size.x - 50)
    _position.y = clampf(_position.y, 50, _map_size.y - 50)

    var _team_list: Array = []
    for _i in range(16): _team_list.append({"uid": _soldier_map.cane, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    for _i in range(40): _team_list.append({"uid": _soldier_map.archer, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    for _i in range(8): _team_list.append({"uid": _soldier_map.cavalry, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    for _i in range(8): _team_list.append({"uid": _soldier_map.crossbow, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    for _i in range(8): _team_list.append({"uid": _soldier_map.regular, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})

    var _team_json: Dictionary = TeamUtils.generate_team_json(
        MWTeamConstants.TEAM_ROLE_ENUM.LORD, _team_list, _position
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100
    _team_json.leader_uid = "village_guard"
    _team_json.belong_country = _country_code
    # MOD: 用村庄名设置队伍名称，格式为"王国名+村庄名+驻卫者"
    var _village_name: String = WSLocationData.get_location_name(_location_code) if _location_code != "" else ""
    if _village_name != "":
        _team_json.team_name = _country_name + _village_name + "驻卫者"
    else:
        _team_json.team_name = _country_name + "村庄驻卫者"
    _team_json.money = CommonUtils.random_num2(100, 300)
    _team_json.behavior_data = {
        "patrol_origin_position": _position, "patrol_radius": 0, "move_distance_interval": [0, 0],
    }
    # MOD: 记录所属村庄，用于守军刷新检测
    _team_json.garrison_location_code = _location_code
    GlobalNode.mworld_scene.create_team(_team_json)


# 村庄守军系统
# 当村庄的两个驻卫者队伍均被击败后，生成一支守军队伍
# 守军兵种配置（300人）：
# 10% 当地三星步兵, 10% 当地四星弓兵, 10% 当地四星步兵
# 40% 当地三星弓兵, 20% 当地三星弩兵, 5% 当地四星骑兵, 5% 当地三星步兵

const DEFENDER_SOLDIER_MAP: Dictionary = {
    WSCountryData.COUNTRY_NAME_ENUM.LUCIANA: {
        "infantry_3star": "regular_soldier_0015",     # 罗奥战士, 3星
        "archer_4star": "regular_soldier_0014",        # 罗奥追风者, 4星
        "infantry_4star": "regular_soldier_0017",      # 罗奥铁血战士, 4星
        "archer_3star": "regular_soldier_0013",        # 罗奥弓箭手, 3星
        "crossbow_3star": "regular_soldier_0013",      # 无弩兵, 用弓兵替代
        "cavalry_4star": "regular_soldier_0016",       # 无4星骑兵, 用3星轻骑兵替代
        "cavalry_3star": "regular_soldier_0016",       # 罗奥轻骑兵, 3星
    },
    WSCountryData.COUNTRY_NAME_ENUM.EDRAS: {
        "infantry_3star": "regular_soldier_0005",      # 赛娜圣盾步兵, 3星
        "archer_4star": "regular_soldier_0009_02",     # 赛娜风暴弩手, 4星 (无弓兵,用弩兵替代)
        "infantry_4star": "regular_soldier_0005_02",   # 赛娜影盾步兵, 4星
        "archer_3star": "regular_soldier_0009",        # 赛娜精英弩手, 3星 (无弓兵,用弩兵替代)
        "crossbow_3star": "regular_soldier_0009",      # 赛娜精英弩手, 3星
        "cavalry_4star": "regular_soldier_0007",       # 赛娜风暴骑兵, 4星
        "cavalry_3star": "regular_soldier_0006",       # 赛娜骑兵, 3星
    },
    WSCountryData.COUNTRY_NAME_ENUM.DORDAR: {
        "infantry_3star": "regular_soldier_0024",      # 马尔克弯刀手, 3星
        "archer_4star": "regular_soldier_0027",        # 马尔克红鹰弓箭手, 4星
        "infantry_4star": "regular_soldier_0049",      # 马尔克苍鹰杖卫, 4星
        "archer_3star": "regular_soldier_0025",        # 马尔克游击手, 3星
        "crossbow_3star": "regular_soldier_0025",      # 无弩兵, 用弓兵替代
        "cavalry_4star": "regular_soldier_0029",       # 马尔克黑鹰铁骑, 4星
        "cavalry_3star": "regular_soldier_0026",       # 马尔克骑兵, 3星
    },
    WSCountryData.COUNTRY_NAME_ENUM.HASKAL: {
        "infantry_3star": "regular_soldier_0032",      # 沙鲁克精英战士, 3星
        "archer_4star": "regular_soldier_0035",        # 沙鲁克大剑狂战士, 4星 (无弓兵,用步兵替代)
        "infantry_4star": "regular_soldier_0035",      # 沙鲁克大剑狂战士, 4星
        "archer_3star": "regular_soldier_0034",        # 沙鲁克弓箭手, 3星
        "crossbow_3star": "regular_soldier_0034",      # 无弩兵, 用弓兵替代
        "cavalry_4star": "regular_soldier_0037",       # 沙鲁克漠霆禁卫, 4星
        "cavalry_3star": "regular_soldier_0033",       # 沙鲁克骑兵, 3星
    },
}

# 守军队伍人数
const DEFENDER_TEAM_SIZE: int = 300


# 已生成守军的村庄集合（防止重复生成，内存优化用，真实判断靠 team_node_info）
static var _spawned_defender_villages: Dictionary = {}
# MOD: 标记guard生成是否已初始化（防止存档加载后反复刷新驻卫者）
static var _mod_garrison_initialized: bool = false

# 当驻卫者队伍被删除时由 MWTeamLord.delete() 调用
# 父类 delete() 已先将当前队伍从 team_node_info 移除，所以扫描的是剩余队伍
static func check_and_spawn_defender_for_village(_location_code: String, _country_code: String, _exclude_team_uid: String = "") -> void :
    if _location_code == "":
        return
    # MOD: 持久化标记 — 驻卫者已被击败，存入 location data（随存档保存）
    var _loc_data: Dictionary = LocationUtils.get_location_data(_location_code)
    _loc_data["mod_garrison_defeated"] = true
    # 已生成过守军，跳过
    if _spawned_defender_villages.get(_location_code, false):
        return
    # 检查是否还有存活的驻卫者（排除正在战败/即将删除的本队伍，否则会把自己算成"存活"导致永不刷新）
    # 同时排除已进入DELETE状态的节点（同时被击败的guard状态已是DELETE但还没真正queue_free）
    for _team_node in WSData.team_node_info.values():
        if not is_instance_valid(_team_node):
            continue
        if _exclude_team_uid != "" and _team_node.json.get("uid", "") == _exclude_team_uid:
            continue
        if _team_node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.DELETE:
            continue
        if _team_node.json.get("leader_uid", "") == "village_guard"\
        and _team_node.json.get("garrison_location_code", "") == _location_code:
            return  # 还有存活的驻卫者，不生成守军
    # 检查守军是否已存在
    for _team_node in WSData.team_node_info.values():
        if not is_instance_valid(_team_node):
            continue
        if _team_node.json.get("leader_uid", "") == "village_defender"\
        and _team_node.json.get("garrison_location_code", "") == _location_code:
            return  # 守军已存在
    # 驻卫者全灭且守军不存在 → 生成守军（每个村庄只刷新一次）
    _spawned_defender_villages[_location_code] = true
    _spawn_defender_team(_location_code, _country_code)


static func _spawn_defender_team(_location_code: String, _country_code: String) -> void :
    var _soldier_map: Dictionary = DEFENDER_SOLDIER_MAP.get(_country_code, {})
    if _soldier_map.is_empty():
        return
    var _country_name: String = CountryUtils.get_country_name_by_country_code(_country_code)
    var _village_pos: Vector2 = GlobalLocationData.get_location_point(_location_code)
    var _location_node = GlobalLocationData.get_location_node(_location_code)
    if not _location_node:
        return
    # 在村庄入口生成守军
    var _entrance: Vector2 = _location_node.get_near_entrance_position(_village_pos + Vector2(0, -500))
    var _map_size: Vector2 = GlobalNode.mworld_scene.map_size
    _entrance.x = clampf(_entrance.x, 50, _map_size.x - 50)
    _entrance.y = clampf(_entrance.y, 50, _map_size.y - 50)

    # 基础守军 300人
    var _team_list: Array = []
    # 10% 三星弓兵: 30人（原三星步兵→弓兵）
    for _i in range(30): _team_list.append({"uid": _soldier_map.archer_3star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    # 10% 四星弓兵: 30人
    for _i in range(30): _team_list.append({"uid": _soldier_map.archer_4star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    # 10% 四星弓兵: 30人（原四星步兵→弓兵）
    for _i in range(30): _team_list.append({"uid": _soldier_map.archer_4star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    # 40% 三星弓兵: 120人
    for _i in range(120): _team_list.append({"uid": _soldier_map.archer_3star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    # 20% 三星弩兵: 60人
    for _i in range(60): _team_list.append({"uid": _soldier_map.crossbow_3star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    # 5% 四星弓兵: 15人（原四星骑兵→弓兵）
    for _i in range(15): _team_list.append({"uid": _soldier_map.archer_4star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    # 5% 三星弓兵: 15人（原三星步兵→弓兵）
    for _i in range(15): _team_list.append({"uid": _soldier_map.archer_3star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})

    # 增援计算
    # 增援1: 村庄有小领主 → +140人
    # 增援2: 国家只剩最后5座村庄 → +100人（可与领主增援叠加）
    var _reinforce_count: int = 0
    var _has_lord: bool = _village_has_lord(_location_code, _country_code)
    if _has_lord:
        _reinforce_count += 140
    if _country_village_count_le_5(_country_code):
        _reinforce_count += 100

    # 增援兵种比例（与基础守军不同）:
    # 50% 当地三星弓兵或弩兵, 20% 当地四星弓兵或弩兵, 10% 当地三星步兵,
    # 10% 当地三星骑兵, 5% 当地四星步兵, 5% 当地四星骑兵
    if _reinforce_count > 0:
        var _r_archer_3 = int(_reinforce_count * 0.5)   # 50% 三星弓兵/弩兵
        var _r_archer_4 = int(_reinforce_count * 0.2)   # 20% 四星弓兵/弩兵
        var _r_infantry_3 = int(_reinforce_count * 0.1)  # 10% 三星步兵
        var _r_cavalry_3 = int(_reinforce_count * 0.1)   # 10% 三星骑兵
        var _r_infantry_4 = int(_reinforce_count * 0.05) # 5% 四星步兵
        var _r_cavalry_4 = _reinforce_count - _r_archer_3 - _r_archer_4 - _r_infantry_3 - _r_cavalry_3 - _r_infantry_4  # 5% 四星骑兵(取余数补齐)

        for _i in range(_r_archer_3): _team_list.append({"uid": _soldier_map.archer_3star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
        for _i in range(_r_archer_4): _team_list.append({"uid": _soldier_map.archer_4star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
        for _i in range(_r_infantry_3): _team_list.append({"uid": _soldier_map.infantry_3star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
        for _i in range(_r_cavalry_3): _team_list.append({"uid": _soldier_map.cavalry_3star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
        for _i in range(_r_infantry_4): _team_list.append({"uid": _soldier_map.infantry_4star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
        for _i in range(_r_cavalry_4): _team_list.append({"uid": _soldier_map.cavalry_4star, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})

    var _team_json: Dictionary = TeamUtils.generate_team_json(
        MWTeamConstants.TEAM_ROLE_ENUM.LORD, _team_list, _entrance
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100
    _team_json.leader_uid = "village_defender"
    _team_json.belong_country = _country_code
    _team_json.garrison_location_code = _location_code
    var _village_name: String = WSLocationData.get_location_name(_location_code) if _location_code != "" else ""
    if _village_name != "":
        _team_json.team_name = _country_name + _village_name + "守军"
    else:
        _team_json.team_name = _country_name + "村庄守军"
    _team_json.money = CommonUtils.random_num2(100, 300)
    _team_json.behavior_data = {
        "patrol_origin_position": _entrance, "patrol_radius": 0, "move_distance_interval": [0, 0],
    }
    GlobalNode.mworld_scene.create_team(_team_json)


# 判断村庄是否有小领主（owner_uid是该国领主之一）
static func _village_has_lord(_location_code: String, _country_code: String) -> bool:
    var _loc_data: Dictionary = LocationUtils.get_location_data(_location_code)
    var _owner_uid: String = CommonUtils.get_value(_loc_data, "owner_uid", "")
    if _owner_uid == "":
        return false
    var _lord_list: Array = COUNTRY_LORD_MAP.get(_country_code, [])
    return _owner_uid in _lord_list


# 判断国家剩余村庄数量是否≤5
static func _country_village_count_le_5(_country_code: String) -> bool:
    var _count: int = 0
    for _location_code in LocationUtils.get_location_code_list_by_type(LocationConstants.LOCATION_TYPE_ENUM.VILLAGE):
        if WSLocationData.get_belong_country(_location_code) == _country_code:
            _count += 1
    return _count <= 5


static func check_and_spawn_village_garrison_teams() -> void :
    var _countries: Array = [
        WSCountryData.COUNTRY_NAME_ENUM.LUCIANA, WSCountryData.COUNTRY_NAME_ENUM.EDRAS,
        WSCountryData.COUNTRY_NAME_ENUM.DORDAR, WSCountryData.COUNTRY_NAME_ENUM.HASKAL,
    ]
    _schedule_garrisons(_countries, true)
    # MOD: 检查是否有村庄的驻卫者已全灭但守军未刷新
    _check_and_spawn_defenders_for_all_villages()


# MOD: 遍历所有敌方村庄，若驻卫者曾被击败（持久化标记）且已全灭、守军不存在则刷新守军
static func _check_and_spawn_defenders_for_all_villages() -> void :
    for _location_code in LocationUtils.get_location_code_list_by_type(LocationConstants.LOCATION_TYPE_ENUM.VILLAGE):
        var _country_code: String = WSLocationData.get_belong_country(_location_code)
        # 跳过玩家封地和无人领地
        if _country_code == WSCountryData.COUNTRY_NAME_ENUM.NONE\
        or _country_code == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
            continue
        # 只对敌对国家刷新守军
        if not _should_spawn_garrison_for_country(_country_code):
            continue
        # MOD: 只有驻卫者曾被击败（持久化标记）才刷新守军
        var _loc_data: Dictionary = LocationUtils.get_location_data(_location_code)
        if not _loc_data.get("mod_garrison_defeated", false):
            continue
        # 检查是否还有存活驻卫者或守军
        var _has_guard: bool = false
        var _has_defender: bool = false
        for _team_node in WSData.team_node_info.values():
            if not is_instance_valid(_team_node):
                continue
            var _uid: String = _team_node.json.get("leader_uid", "")
            if _uid == "village_guard" and _team_node.json.get("garrison_location_code", "") == _location_code:
                _has_guard = true
                break
            if _uid == "village_defender" and _team_node.json.get("garrison_location_code", "") == _location_code:
                _has_defender = true
        # 驻卫者全灭且守军不存在 → 刷新守军
        if not _has_guard and not _has_defender:
            check_and_spawn_defender_for_village(_location_code, _country_code)

# 正在坠机的修改

const NUN_PRAY_COOLDOWN_KEY: = "nun_pray_last_time"
const NUN_DONATE_COOLDOWN_KEY: = "nun_donate_last_time"
const NUN_COOLDOWN_DAYS: = 7.0

static func nun_check_pray_cooldown_ready() -> bool:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    var _last_time: float = float(CommonUtils.get_value(_player_json, NUN_PRAY_COOLDOWN_KEY, -999.0))
    return WSData.get_system_counter() - _last_time >= NUN_COOLDOWN_DAYS

static func nun_give_random_food() -> void:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    _player_json[NUN_PRAY_COOLDOWN_KEY] = WSData.get_system_counter()
    var _basic_food_list: Array = [
        "food_0027", "food_0005", "food_0006", "food_0013", "food_0008", 
        "food_0014", "food_0003", "food_0021", "food_0015", "food_0022", 
        "food_0009", "food_0016", "food_0020", "food_0004", 
    ]
    _basic_food_list.shuffle()
    var _goods: Array = WSData.get_player_goods()
    for i in min(2, _basic_food_list.size()):
        GoodsUtils.add_goods(_goods, _basic_food_list[i], 1)
    WSData.save_my_goods(_goods)

static func nun_check_donate_cooldown_ready() -> bool:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    var _last_time: float = float(CommonUtils.get_value(_player_json, NUN_DONATE_COOLDOWN_KEY, -999.0))
    return WSData.get_system_counter() - _last_time >= NUN_COOLDOWN_DAYS

static func nun_donate_food(_food_uid: String, _food_price: int, _country_code: String) -> void:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    _player_json[NUN_DONATE_COOLDOWN_KEY] = WSData.get_system_counter()
    var _goods: Array = WSData.get_player_goods()
    GoodsUtils.subtract_goods_by_uid(_goods, _food_uid, 5)
    WSData.save_my_goods(_goods)
    var _renown_plus: int = 0
    var _morality_plus: int = 0
    var _relation_plus: int = 0
    if _food_price < 200:
        _renown_plus = 1
        _morality_plus = 1
    elif _food_price < 500:
        _renown_plus = 2
        _morality_plus = 2
    elif _food_price < 1000:
        _renown_plus = 3
        _morality_plus = 3
        _relation_plus = 1
    else:
        _renown_plus = 4
        _morality_plus = 4
        _relation_plus = 2
    WSData.plus_player_reputation_value(float(_renown_plus))
    SoldierUtils.plus_player_morality_value(float(_morality_plus))
    if _relation_plus > 0:
        _nun_plus_country_locations_relation(_country_code, _relation_plus)

static func _nun_plus_country_locations_relation(_country_code: String, _plus_value: int) -> void:
    var _city_list: Array = LocationUtils.get_location_code_list_by_type(LocationConstants.LOCATION_TYPE_ENUM.CITY)
    var _village_list: Array = LocationUtils.get_location_code_list_by_type(LocationConstants.LOCATION_TYPE_ENUM.VILLAGE)
    for _location_code: String in _city_list + _village_list:
        var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
        var _belong_country: String = CommonUtils.get_value(_location_data, "belong_country", "")
        if _belong_country == _country_code:
            LocationUtils.plus_player_relation_value(_location_code, float(_plus_value))


# 酒馆物价情报
#
# 批次3a-1b: 老板娘说的都是当下的真实价，不再往玩家英雄 json 里塞随机消息。
# 钱由对话引擎先扣（PLUS_MONEY -100 / -150），这里只记账本、记情报册。

# 上一次打听的结果（{location_code, commodity_uid, price}），给对话里的回话用
static var _econ_intel_buy_tip: Dictionary = {}
static var _econ_intel_sell_tip: Dictionary = {}


# 这条选项的显示条件是挂在 content 分支上的（不是选项本身）：DialogueInterface._choose_content()
# 取第一个条件成立的分支，所以这个函数返回 true 时，玩家看到的是「最近刚打听过消息…过几天再来吧」，
# 问价那句反而不会出现。也就是说 true = 现在不能问。
# 不能问 = 背包里没商品，或者没有任何一种商品在别的据点买得更便宜。
static func tavern_check_price_tip_in_cooldown() -> bool:
    var _current_code: String = GlobalTempData.get_current_location_code()
    for _goods_uid: String in _econ_intel_bag_commodity_uid_list():
        if not EconomyPriceUtils.get_best_buy_location_list(_current_code, _goods_uid, 1).is_empty():
            return false
    return true


# 打听进货城：在「背包商品 × 买得最便宜的城」里挑差价最大的一条，记进情报册
static func tavern_generate_price_tip() -> void :
    _econ_intel_buy_tip = {}
    var _best_tip: Dictionary = _econ_intel_pick_best_location(
        GlobalTempData.get_current_location_code(), true
    )
    if _best_tip.is_empty():
        return

    _econ_intel_buy_tip = _best_tip
    _econ_intel_save_tip(_best_tip, EconomyIntelUtils.KIND_BUY, EconomyIntelConstants.TAVERN_BUY_FEE)


static func tavern_get_price_tip_text() -> String:
    if _econ_intel_buy_tip.is_empty():
        return EconomyIntelConstants.MSG_TAVERN_NO_TIP
    return EconomyIntelConstants.MSG_TAVERN_BUY_TIP.format([
        LocationUtils.get_location_name_by_location_code(str(_econ_intel_buy_tip.get("location_code", ""))),
        EconomyPriceUtils.get_goods_name(str(_econ_intel_buy_tip.get("commodity_uid", ""))),
        int(_econ_intel_buy_tip.get("price", 0)),
    ])


# 背包里有商品、而且某种商品在别的据点卖得更贵（这时才显示「打听销路」）
static func tavern_check_can_deep_inquire() -> bool:
    var _current_code: String = GlobalTempData.get_current_location_code()
    for _goods_uid: String in _econ_intel_bag_commodity_uid_list():
        if not EconomyPriceUtils.get_best_sell_location_list(_current_code, _goods_uid, 1).is_empty():
            return true
    return false


# 打听销路城：挑卖得最贵、差价最大的那条，记进情报册
static func tavern_generate_deep_price_tip() -> void :
    _econ_intel_sell_tip = {}
    var _best_tip: Dictionary = _econ_intel_pick_best_location(
        GlobalTempData.get_current_location_code(), false
    )
    if _best_tip.is_empty():
        return

    _econ_intel_sell_tip = _best_tip
    _econ_intel_save_tip(_best_tip, EconomyIntelUtils.KIND_SELL, EconomyIntelConstants.TAVERN_SELL_FEE)


static func tavern_get_deep_price_tip_text() -> String:
    if _econ_intel_sell_tip.is_empty():
        return EconomyIntelConstants.MSG_TAVERN_NO_TIP
    return EconomyIntelConstants.MSG_TAVERN_SELL_TIP.format([
        LocationUtils.get_location_name_by_location_code(str(_econ_intel_sell_tip.get("location_code", ""))),
        EconomyPriceUtils.get_goods_name(str(_econ_intel_sell_tip.get("commodity_uid", ""))),
        int(_econ_intel_sell_tip.get("price", 0)),
    ])


# 酒馆悬赏任务

const TAVERN_BOUNTY_KEY: = "tavern_bounty_info"
const TAVERN_BOUNTY_DURATION_DAYS: = 3.0
const TAVERN_BOUNTY_REWARD_MONEY: = 500
const TAVERN_BOUNTY_COOLDOWN_MIN: = 3.0
const TAVERN_BOUNTY_COOLDOWN_MAX: = 6.0


static func tavern_check_bounty_in_cooldown() -> bool:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    if not _player_json.has("tavern_bounty_cooldown"):
        return false
    var _elapsed: float = WSData.get_system_counter() - float(_player_json["tavern_bounty_cooldown"])
    var _cooldown_days: float = float(_player_json.get("tavern_bounty_cooldown_days", TAVERN_BOUNTY_COOLDOWN_MIN))
    return _elapsed < _cooldown_days


static func tavern_check_bounty_available() -> bool:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    if _player_json.has(TAVERN_BOUNTY_KEY):
        return false
    if tavern_check_bounty_in_cooldown():
        return false
    return true


static func tavern_accept_bounty() -> void:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    _player_json[TAVERN_BOUNTY_KEY] = {
        "start_counter": WSData.get_system_counter(),
    }


static func tavern_check_bounty_ready() -> bool:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    if not _player_json.has(TAVERN_BOUNTY_KEY):
        return false
    var _bounty: Dictionary = _player_json[TAVERN_BOUNTY_KEY]
    var _elapsed: float = WSData.get_system_counter() - float(_bounty.get("start_counter", 0))
    return _elapsed >= TAVERN_BOUNTY_DURATION_DAYS


static func tavern_claim_bounty() -> void:
    var _player_json: Dictionary = SoldierUtils.get_player_hero_json()
    _player_json.erase(TAVERN_BOUNTY_KEY)
    _player_json["tavern_bounty_cooldown"] = WSData.get_system_counter()
    _player_json["tavern_bounty_cooldown_days"] = randf_range(TAVERN_BOUNTY_COOLDOWN_MIN, TAVERN_BOUNTY_COOLDOWN_MAX)
    if not WSData.update_money(TAVERN_BOUNTY_REWARD_MONEY, true):
        push_warning("[Tavern] 悬赏金币发放失败")
    var _goods: Array = WSData.get_player_goods()
    var _food_list: Array = ["food_0027", "food_0005", "food_0006", "food_0013"]
    _food_list.shuffle()
    GoodsUtils.add_goods(_goods, _food_list[0], 3)
    WSData.save_my_goods(_goods)
# 正在坠机的修改

const DUEL_HOST_MIN_BET: int = 100
const DUEL_HOST_PAYOUT_RATE: float = 1.8
const DUEL_HOST_BET_AMOUNT_LIST: Array = [100, 500, 1000]
const DUEL_HOST_FIGHTER_COUNT: int = 2
# 旧版档位(仅兼容旧入口/旧存档用)
const DUEL_HOST_CHAMPION_TIERS: Array = [
    {"count": 3, "fee": 200},
    {"count": 10, "fee": 600},
    {"count": 15, "fee": 1200},
    {"count": 25, "fee": 2500},
]
const DUEL_HOST_CHAMPION_PRIZE_RATE: float = 2.0
# 自由人数: 3~25人任选; 报名费按规模档收固定价,
# 同档内选多选少一个价, 不按人头计费
const DUEL_HOST_COUNT_MIN: int = 3
const DUEL_HOST_COUNT_MAX: int = 25
# 规模价目(阶梯固定价): 16人以上同价
const DUEL_HOST_COUNT_FEE_LIST: Array = [
    {"lo": 3, "hi": 5, "fee": 200},
    {"lo": 6, "hi": 10, "fee": 600},
    {"lo": 11, "hi": 15, "fee": 1200},
    {"lo": 16, "hi": 20, "fee": 2500},
    {"lo": 21, "hi": 25, "fee": 2500},
]
# 规模段: 先选段(5选项), 段内人数每段≤5个;
# 段即价目档, 段标签直接亮报名费
const DUEL_HOST_COUNT_BANDS: Array = [
    {"label": "小场", "lo": 3, "hi": 5},
    {"label": "中场", "lo": 6, "hi": 10},
    {"label": "大场", "lo": 11, "hi": 15},
    {"label": "特大场", "lo": 16, "hi": 20},
    {"label": "王牌场", "lo": 21, "hi": 25},
]
# 对手强度档(挑对手): factor区间作用于对手目标战力, prize_rate=赢回倍率(含本金)
# 定价原则: 赔率 × 该档真实胜率 ≈ 1(庄家微利), 观战化后胜率由配平决定、
# 玩家无法用操作逆转难度, 高档位就是真的难 — 倍率跟着风险走, 不再有免费午餐
const DUEL_HOST_DIFFICULTY_LIST: Array = [
    {"name": "稳操胜券", "desc": "偏弱", "factor_min": 0.7, "factor_max": 0.85, "prize_rate": 1.1},
    {"name": "势均力敌", "desc": "相当", "factor_min": 0.9, "factor_max": 1.1, "prize_rate": 2.0},
    {"name": "以下克上", "desc": "更强", "factor_min": 1.15, "factor_max": 1.3, "prize_rate": 3.2},
    # 第四档: 噩梦级对手 — 真九死一生, 赢一回够吹半年
    {"name": "九死一生", "desc": "噩梦", "factor_min": 1.35, "factor_max": 1.55, "prize_rate": 5.5},
]
# 点名单策略: 0=精锐尽出 1=指定兵线优先(pref_uid) 2=听场子随机
# 3=三王牌带随机(最强仨必上, 其余随机补齐)
# 4=老兵王牌(胜场降序, 同胜场按战力)
const DUEL_HOST_ROSTER_STRATEGY_ELITE: int = 0
const DUEL_HOST_ROSTER_STRATEGY_FACTION: int = 1
const DUEL_HOST_ROSTER_STRATEGY_RANDOM: int = 2
const DUEL_HOST_ROSTER_STRATEGY_MIXED: int = 3
const DUEL_HOST_ROSTER_STRATEGY_VETERAN: int = 4
# 三王牌带随机: 王牌固定上场的名额数(不足时全部按精锐算)
const DUEL_HOST_MIXED_ACE_COUNT: int = 3
# 连胜擂台
# 连胜加成: 每连胜1场赢利部分+8%(上限+40%), 输一场清零
# 注意: 加成只放大"赢利部分"(prize_rate含本金, 结算时先剥离本金再乘) —
# 老版本把加成乘在整注上, 稳档刷连胜等于无限印钱, 已改
const DUEL_HOST_STREAK_BONUS_PER: float = 0.08
const DUEL_HOST_STREAK_BONUS_MAX: float = 0.4
# 连胜里程碑: 达到该连胜数当场发额外奖金, title=称号(按历史最高授予)
# 奖金=报名费×bonus_rate(按比例发, 小场刷里程碑不再白捡大额赏金)
const DUEL_HOST_STREAK_MILESTONES: Array = [
    {"streak": 3, "bonus_rate": 0.10, "title": ""},
    {"streak": 5, "bonus_rate": 0.20, "title": "血沙场常客"},
    {"streak": 10, "bonus_rate": 0.50, "title": "擂台屠夫"},
    {"streak": 20, "bonus_rate": 1.00, "title": "传奇角斗士"},
]
# 王牌声望: 胜场≥3的老兵算"卖座王牌", 队里每个赢利+3%(上限+15%) — 熟面孔越打越赚
# (与连胜加成同乘在赢利部分, 封顶收敛)
const DUEL_HOST_ACE_VETERAN_MIN: int = 3
const DUEL_HOST_ACE_BONUS_PER: float = 0.03
const DUEL_HOST_ACE_BONUS_MAX: float = 0.15
# 复仇局: 输一场后下一场报名费减半(扣费时用掉即失效)
const DUEL_HOST_REVENGE_DISCOUNT: float = 0.5
# MOD: 场次限制 — 滚动7天窗口内最多开7场(看台押注+派奴出战都各计1场),
# 最早一场滚出7天窗口即自动腾出1个名额; 记录存mod_duel_host_data.match_log随档保存
const DUEL_HOST_MATCH_LIMIT: int = 7
const DUEL_HOST_MATCH_WINDOW_DAYS: float = 7.0
# 远程配平加成: 战斗模拟里远程单位(弓手等)打近战兵线的实际表现
# 高于面板战力(风筝/集火), 配平对手时按"有效强度"算 —
# 有效强度 = 面板总战力 × (1 + 加成 × 我方远程占比超出对面池子远程占比的部分)
# 两边远程占比相同则自动抵消, 不重复计价; 修复"全弓手不操作也随便赢噩梦档"
const DUEL_HOST_RANGED_EDGE: float = 0.3
# 俘虏json进场前必须剥离的囚禁/投降标记 — 这些字段会让战斗引擎把士兵当成
# "已投降/囚犯"单位处理, 剥离后才是干净战斗兵
const DUEL_HOST_STRIP_FLAG_LIST: Array = [
    "is_surrend", "is_prisoner", "is_deleted", "sell_money", "is_busy",
]

# 斗奴场状态缓存(单机游戏static即可)
# stage: 0=未开赛 1=待开打 3=已收场; mode: 0=看台押注 1=派奴出战
# {match_id, mode, tier, fighters, bet_index, bet_amount, bet_valid, stage,
# champion_index, bet_won, payout_amount, paid, battle_running, result_announced,
# prize_rate}
static var _duel_host_state: Dictionary = {}
static var _duel_host_match_seq: int = 0
# 三步点将草稿(对话流内记录选择, 不扣钱; 最终确认时才收报名费并清空)
# {count: 下场人数, strategy: 名单策略, pref_uid: 点名兵线uid}
static var _duel_host_draft: Dictionary = {}

const DUEL_HOST_NAME_POOL: Array = [
    "铁蝎", "断牙", "灰烬", "血鸦", "白狼", "蟒骨", "裂蹄", "夜嚎",
    "铁壁", "疯狗", "鬼手", "石拳", "毒蛇", "秃鹫", "蛮牛", "暗爪",
    "断骨", "腐鼠", "狼烟", "沙暴",
]
const DUEL_HOST_WEAPON_POOL: Array = [
    "锁链", "短斧", "弯刀", "铁锤", "长矛", "匕首", "狼牙棒", "砍刀",
]

# 对面兵线池: 野怪团(强盗/森林/海寇/佣兵) + 正规军俘虏团(各国战败被俘的正规编制兵)
# {label: 战团名(对手播报用), boss: 领队, elite: 精英, soldier: 杂兵}
# 正规军团=场子从战俘营收来的正规军, 阵容比野怪硬, 出场自带国家特色
# (骆驼卫/红鹰弓/飓风骑/北境狂战士/黯金禁卫); 全部走同一套战力配平,
# 兵线只决定"长什么样", 强度永远按我方有效强度×难度系数精确匹配
const DUEL_HOST_FACTION_LIST: Array = [
    {"label": "强盗团", "boss": "wild_soldier_0003", "elite": "wild_soldier_0002", "soldier": "wild_soldier_0001"},
    {"label": "森林猎队", "boss": "wild_soldier_0006", "elite": "wild_soldier_0005", "soldier": "wild_soldier_0004"},
    {"label": "海寇帮", "boss": "wild_soldier_0009", "elite": "wild_soldier_0008", "soldier": "wild_soldier_0007"},
    {"label": "佣兵队", "boss": "wild_soldier_0012", "elite": "wild_soldier_0011", "soldier": "wild_soldier_0010"},
    # 哈斯卡尔王国(沙鲁克)骆驼卫队: 五星曜炎禁卫坐骆驼, 沙漠铁蹄
    {"label": "沙鲁克骆驼卫队", "boss": "regular_soldier_0037_02", "elite": "regular_soldier_0037", "soldier": "regular_soldier_0033"},
    # 多尔达尔王国(马尔克)红鹰射手: 清一色弓手线, 远程风筝
    {"label": "马尔克红鹰射手", "boss": "regular_soldier_0027_02", "elite": "regular_soldier_0027", "soldier": "regular_soldier_0023"},
    # 赛娜王国骑队: 飓风骑兵带队的冲锋铁流
    {"label": "赛娜王国骑队", "boss": "regular_soldier_0007_02", "elite": "regular_soldier_0007", "soldier": "regular_soldier_0006"},
    # 海寇狂战士团: 北境狂战士领头, 越砍越疯
    {"label": "海寇狂战士团", "boss": "wild_soldier_0009_02", "elite": "wild_soldier_0008", "soldier": "wild_soldier_0007"},
    # 罗奥王庭卫士: 黯金禁卫坐镇的大盾重步
    {"label": "罗奥王庭卫士", "boss": "regular_soldier_0019", "elite": "regular_soldier_0017", "soldier": "regular_soldier_0012"},
]

# 混编补充池(各国被俘正规军, 只进混编匹配池不单独立兵线): label用于混编队起名
# 对手按目标战力在全池(兵线池+本池)逐人挑兵 — 固定人数下单条兵线战力有上限,
# 精锐奴隶队会碾压; 全池混编后任意目标战力都凑得到, 队伍天然多国混杂
const DUEL_HOST_MIX_UNIT_POOL: Array = [
    {"uid": "regular_soldier_0003", "label": "赛娜王国"},
    {"uid": "regular_soldier_0005", "label": "赛娜王国"},
    {"uid": "regular_soldier_0008", "label": "赛娜王国"},
    {"uid": "regular_soldier_0010", "label": "赛娜王国"},
    {"uid": "regular_soldier_0047", "label": "赛娜王国"},
    {"uid": "regular_soldier_0013", "label": "罗奥王国"},
    {"uid": "regular_soldier_0048", "label": "罗奥王国"},
    {"uid": "regular_soldier_0039", "label": "马尔克王国"},
    {"uid": "regular_soldier_0045", "label": "马尔克王国"},
    {"uid": "regular_soldier_0049", "label": "马尔克王国"},
    {"uid": "regular_soldier_0032", "label": "沙鲁克王国"},
    {"uid": "regular_soldier_0034", "label": "沙鲁克王国"},
    {"uid": "regular_soldier_0038", "label": "沙鲁克王国"},
    {"uid": "regular_soldier_0040", "label": "沙鲁克王国"},
    {"uid": "regular_soldier_0041", "label": "沙鲁克王国"},
    {"uid": "regular_soldier_0050", "label": "沙鲁克王国"},
    {"uid": "regular_soldier_0042", "label": "海寇"},
    {"uid": "wild_soldier_0025", "label": "沙鲁克雇佣兵"},
    {"uid": "regular_soldier_0052", "label": "床弩营"},
    {"uid": "regular_soldier_0053", "label": "教廷"},
    {"uid": "regular_soldier_0054", "label": "教廷"},
]


# 环境检查

static func duel_host_can_afford() -> bool:
    return WSData.get_player_money() >= DUEL_HOST_MIN_BET


static func duel_host_can_afford_amount(_amount: int) -> bool:
    return WSData.get_player_money() >= _amount


# 随行俘虏(模式1素材, 来自"我的部队"界面的俘虏管理面板)

# 随行部队的俘虏管理(player_data.capture)里能下场的俘虏, 返回治疗满的副本。
# 注意: 这是跟着你走的俘虏(打开"我的部队"界面右侧"俘虏管理"面板看到的那批),
# 不是监狱建筑里关押的俘虏(监狱是把人从capture移走关押, 两码事)。
# 有效俘虏 = 无is_deleted标记且无sell_money标记(与WSData.handle_deleted_capture同口径)
# 表演赛规矩: 复制体下场, 打死打伤都不动真实俘虏(俘虏仍在俘虏管理里可继续用)
static func duel_host_get_party_slaves() -> Array:
    var _capture: Array = WSData.get_capture()
    var _slaves: Array = []
    for _simple_json: Dictionary in _capture:
        if not (_simple_json is Dictionary) or _simple_json.is_empty():
            continue
        if bool(_simple_json.get("is_deleted", false)):
            continue
        if _simple_json.has("sell_money"):
            continue
        var _copy: Dictionary = _simple_json.duplicate(true)
        # 剥离囚禁/投降标记 — 带"is_surrend"等标记的士兵会被战斗引擎
        # 当成已投降单位, 不冲锋原地站桩(就是"俘虏站原地攻击不动"的根因)
        for _flag: String in DUEL_HOST_STRIP_FLAG_LIST:
            _copy.erase(_flag)
        SoldierUtils.heal_soldier(_copy)
        _slaves.append(_copy)
    return _slaves


# 取战力最高的前N个奴隶: 返回[队伍simple_json数组, 队伍总战力]
static func duel_host_pick_best_slaves(_count: int) -> Array:
    var _slaves: Array = duel_host_get_party_slaves()
    if _slaves.is_empty() or _count <= 0:
        return [[], 0]
    var _scored: Array = []
    for _slave_json: Dictionary in _slaves:
        var _power: int = SoldierUtils.get_combat_power_total_by_simple_json_list([_slave_json])
        _scored.append({"power": _power, "json": _slave_json})
    _scored.sort_custom(func(a, b): return int(a["power"]) > int(b["power"]))
    var _picked: Array = []
    var _total: int = 0
    for i in mini(_count, _scored.size()):
        _picked.append(_scored[i]["json"])
        _total += int(_scored[i]["power"])
    return [_picked, _total]


# 按点将策略取N个奴隶: 返回[队伍simple_json数组, 队伍总战力]
# 精锐(0): 战力降序取前N(旧行为)
# 点名兵线(1): 先全队按战力降序, 再把点名兵线稳定提到最前(filter保序),
# 不足N人用其余精锐补齐 — "我点这支队伍打头阵"
# 随机(2): 洗牌抽N — "听天由命"
#   三王牌带随机(3): 最强3个必上, 其余名额从剩下的人里随机抽
#   老兵王牌(4): 胜场降序, 同胜场按战力
#   兵种筛选(草稿filter_uid): 筛中兵种稳定提前(组内保序),
#   取前N, 筛后不足自动用全池同序补齐
static func duel_host_pick_slaves_by_strategy(
    _count: int, _strategy: int, _pref_uid: String
) -> Array:
    var _slaves: Array = duel_host_get_party_slaves()
    if _slaves.is_empty() or _count <= 0:
        return [[], 0]
    var _record: Dictionary = duel_host_data().get("ace_record", {})
    if not (_record is Dictionary):
        _record = {}
    var _scored: Array = []
    for _slave_json: Dictionary in _slaves:
        var _power: int = SoldierUtils.get_combat_power_total_by_simple_json_list([_slave_json])
        var _uid: String = str(_slave_json.get("uid", ""))
        _scored.append({
            "power": _power,
            "wins": int(_record.get(_uid, 0)),
            "json": _slave_json,
        })
    if _strategy == DUEL_HOST_ROSTER_STRATEGY_MIXED:
        # 王牌按战力降序锁定前3, 其余洗牌随机 — 二者拼接后取前N
        _scored.sort_custom(func(a, b): return int(a["power"]) > int(b["power"]))
        var _ace_n: int = mini(DUEL_HOST_MIXED_ACE_COUNT, _count)
        var _mixed: Array = _scored.slice(0, _ace_n)
        var _rest: Array = _scored.slice(_ace_n)
        _rest.shuffle()
        _mixed.append_array(_rest)
        _scored = _mixed
    elif _strategy == DUEL_HOST_ROSTER_STRATEGY_RANDOM:
        _scored.shuffle()
    elif _strategy == DUEL_HOST_ROSTER_STRATEGY_VETERAN:
        # 老兵优先: [胜场,战力]数组字典序比较, 一行搞定双关键字降序
        _scored.sort_custom(
            func(a, b): return [int(a["wins"]), int(a["power"])] > [int(b["wins"]), int(b["power"])]
        )
    else:
        _scored.sort_custom(func(a, b): return int(a["power"]) > int(b["power"]))
        if _strategy == DUEL_HOST_ROSTER_STRATEGY_FACTION and not _pref_uid.is_empty():
            var _pref_list: Array = []
            var _rest_list: Array = []
            for _item: Dictionary in _scored:
                if str(_item["json"].get("uid", "")) == _pref_uid:
                    _pref_list.append(_item)
                else:
                    _rest_list.append(_item)
            _scored = _pref_list + _rest_list
    # 兵种筛选: 筛中兵种稳定提前, 不足用全池补齐
    var _filter_uid: String = str(_duel_host_draft.get("filter_uid", ""))
    if not _filter_uid.is_empty():
        var _hit_list: Array = []
        var _miss_list: Array = []
        for _item: Dictionary in _scored:
            if str(_item["json"].get("uid", "")) == _filter_uid:
                _hit_list.append(_item)
            else:
                _miss_list.append(_item)
        _scored = _hit_list + _miss_list
    var _picked: Array = []
    var _total: int = 0
    for i in mini(_count, _scored.size()):
        _picked.append(_scored[i]["json"])
        _total += int(_scored[i]["power"])
    return [_picked, _total]


# 档位信息
static func duel_host_get_tier_count(_tier: int) -> int:
    if _tier < 0 or _tier >= DUEL_HOST_CHAMPION_TIERS.size():
        return 0
    return int(DUEL_HOST_CHAMPION_TIERS[_tier].get("count", 0))


static func duel_host_get_tier_fee(_tier: int) -> int:
    if _tier < 0 or _tier >= DUEL_HOST_CHAMPION_TIERS.size():
        return 0
    return int(DUEL_HOST_CHAMPION_TIERS[_tier].get("fee", 0))


# 档位可用: 随行活着的奴隶数够 && 钱够报名费
static func duel_host_champion_tier_ok(_tier: int) -> bool:
    if _tier < 0 or _tier >= DUEL_HOST_CHAMPION_TIERS.size():
        return false
    if WSData.get_player_money() < duel_host_get_tier_fee(_tier):
        return false
    return duel_host_get_party_slaves().size() >= duel_host_get_tier_count(_tier)


# 是否有任意档位可打
static func duel_host_champion_any_tier() -> bool:
    for _ti: int in range(DUEL_HOST_CHAMPION_TIERS.size()):
        if duel_host_champion_tier_ok(_ti):
            return true
    return false


# 连胜擂台数据(WSData.mod_duel_host_data)
# {streak: 当前连胜, best_streak: 历史最高连胜, ace_record: {uid: 胜场}, revenge: 复仇半价标记,
#  match_log: [开赛时刻system_counter...] — 7天窗口场次限制用}
static func duel_host_data() -> Dictionary:
    if not (WSData.mod_duel_host_data is Dictionary):
        WSData.mod_duel_host_data = {}
    return WSData.mod_duel_host_data


# MOD: 场次限制 — 最近7天(滚动窗口)内已开几场
static func duel_host_get_recent_match_count() -> int:
    var _log: Array = duel_host_data().get("match_log", [])
    if not (_log is Array):
        return 0
    var _now: float = WSData.get_system_counter()
    var _n: int = 0
    for _t in _log:
        if _now - float(_t) < DUEL_HOST_MATCH_WINDOW_DAYS:
            _n += 1
    return _n


# MOD: 场次限制 — 7天窗口内还能开几场
static func duel_host_get_matches_left() -> int:
    return maxi(DUEL_HOST_MATCH_LIMIT - duel_host_get_recent_match_count(), 0)


# MOD: 场次限制 — 是否还能开赛(对话分支+扣钱前双重闸门)
static func duel_host_can_start_match() -> bool:
    return duel_host_get_matches_left() > 0


# MOD: 场次限制 — 是否已打满(custom_choose_func用, 对话入口拦截)
static func duel_host_match_limit_reached() -> bool:
    return not duel_host_can_start_match()


# MOD: 场次限制 — 记1场(正式扣钱成场后调用; 退款/取消路径不记;
# 顺手丢弃滚出窗口的旧记录, 防存档无限膨胀)
static func duel_host_log_match() -> void:
    var _ldata: Dictionary = duel_host_data()
    var _log: Array = _ldata.get("match_log", [])
    if not (_log is Array):
        _log = []
    var _now: float = WSData.get_system_counter()
    var _clean: Array = []
    for _t in _log:
        if _now - float(_t) < DUEL_HOST_MATCH_WINDOW_DAYS:
            _clean.append(_t)
    _clean.append(_now)
    _ldata["match_log"] = _clean


# MOD: 场次限制 — 距腾出下一个名额还要几天(未打满返回0)
static func _duel_host_next_slot_wait_days() -> float:
    if duel_host_can_start_match():
        return 0.0
    var _log: Array = duel_host_data().get("match_log", [])
    if not (_log is Array) or _log.is_empty():
        return 0.0
    var _now: float = WSData.get_system_counter()
    var _oldest_in_window: float = _now
    for _t in _log:
        var _ft: float = float(_t)
        if _now - _ft < DUEL_HOST_MATCH_WINDOW_DAYS and _ft < _oldest_in_window:
            _oldest_in_window = _ft
    return maxf(_oldest_in_window + DUEL_HOST_MATCH_WINDOW_DAYS - _now, 0.0)


# MOD: 场次限制 — 打满提示文案(对话str_from_func用)
static func duel_host_get_match_limit_str() -> String:
    var _wait: float = _duel_host_next_slot_wait_days()
    if _wait > 0.0:
        return "（薇拉掰着指头数了数, 摇了摇头）场子的老规矩: 七天拢共只开七场, 你这七天的份已经用光——约%.1f天后最早那场才滚出七天的头, 到时候再来。" % _wait
    return "（薇拉摆了摆手）七天的场次用光了, 改日再来。"


static func duel_host_get_streak() -> int:
    return int(duel_host_data().get("streak", 0))


# 当前连胜加成率(0~1): 每连胜+10%, 上限+100%
static func duel_host_get_streak_rate() -> float:
    return minf(
        float(duel_host_get_streak()) * DUEL_HOST_STREAK_BONUS_PER,
        DUEL_HOST_STREAK_BONUS_MAX
    )


# 复仇局半价是否生效
static func duel_host_is_revenge() -> bool:
    return bool(duel_host_data().get("revenge", false))


# 王牌声望: 队里老兵数(胜场≥3的老面孔)
static func duel_host_count_veterans(_team: Array) -> int:
    var _record: Dictionary = duel_host_data().get("ace_record", {})
    if not (_record is Dictionary):
        return 0
    var _n: int = 0
    for _simple_json: Dictionary in _team:
        var _uid: String = str(_simple_json.get("uid", ""))
        if not _uid.is_empty() \
        and int(_record.get(_uid, 0)) >= DUEL_HOST_ACE_VETERAN_MIN:
            _n += 1
    return _n


# 指定兵线累计胜场(点名选项展示用)
static func duel_host_get_faction_wins(_uid: String) -> int:
    var _record: Dictionary = duel_host_data().get("ace_record", {})
    if not (_record is Dictionary) or _uid.is_empty():
        return 0
    return int(_record.get(_uid, 0))


# 连胜称号(按历史最高连胜授予, 无称号返回空串)
static func duel_host_get_title() -> String:
    var _best: int = int(duel_host_data().get("best_streak", 0))
    var _title: String = ""
    for _m: Dictionary in DUEL_HOST_STREAK_MILESTONES:
        if _best >= int(_m.get("streak", 0)):
            var _t: String = str(_m.get("title", ""))
            if not _t.is_empty():
                _title = _t
    return _title


# 开场第二句整句(问候用): 无战绩给玩法引导, 有战绩播连胜/称号/复仇局
static func duel_host_get_status_str() -> String:
    var _parts: Array = []
    var _streak: int = duel_host_get_streak()
    if _streak > 0:
        _parts.append("你现在%d连胜, 这场赢了赢利再涨%d%%" % [
            _streak, int(duel_host_get_streak_rate() * 100.0),
        ])
    var _title: String = duel_host_get_title()
    if not _title.is_empty():
        _parts.append("看台上的老观众都管你叫「%s」" % _title)
    if duel_host_is_revenge():
        _parts.append("上把输了不亏, 这场报名费半价")
    # MOD: 场次限制 — 顺带播报7天窗口的场次余量
    var _played: int = duel_host_get_recent_match_count()
    if _played > 0:
        _parts.append("场子七天只开七场, 近七天你已开%d场, 还能开%d场" % [
            _played, duel_host_get_matches_left(),
        ])
    if _parts.is_empty():
        return "场里一对一死磕, 输赢当场分晓——坐看台押注, 或让你的俘虏下场挣赏钱, 怎么玩?"
    return "%s。怎么玩?" % "、".join(_parts)


# 自由人数函数
# 报名费: 按规模档收阶梯固定价, 段内任选人数同价;
# 复仇局: 上一场输了, 这场报名费减半; 越界返回0(视为不可打)
static func duel_host_get_count_fee(_count: int) -> int:
    if _count < DUEL_HOST_COUNT_MIN or _count > DUEL_HOST_COUNT_MAX:
        return 0
    var _fee: int = 0
    for _step: Dictionary in DUEL_HOST_COUNT_FEE_LIST:
        if _count >= int(_step.get("lo", 0)) and _count <= int(_step.get("hi", 0)):
            _fee = int(_step.get("fee", 0))
            break
    if _fee <= 0:
        return 0
    if duel_host_is_revenge():
        _fee = maxi(int(float(_fee) * DUEL_HOST_REVENGE_DISCOUNT), 1)
    return _fee


# 人数可用: 人数在3~25内 && 随行活着的俘虏够 && 钱够报名费
static func duel_host_count_ok(_count: int) -> bool:
    if _count < DUEL_HOST_COUNT_MIN or _count > DUEL_HOST_COUNT_MAX:
        return false
    if WSData.get_player_money() < duel_host_get_count_fee(_count):
        return false
    return duel_host_get_party_slaves().size() >= _count


# 是否有任意人数可打(派奴出战入场闸门)
static func duel_host_any_count_ok() -> bool:
    for _count: int in range(DUEL_HOST_COUNT_MIN, DUEL_HOST_COUNT_MAX + 1):
        if duel_host_count_ok(_count):
            return true
    return false


# 可用规模段列表(段内至少有一个人数可打才亮出; 全不可打返回[])
static func duel_host_get_count_bands() -> Array:
    var _result: Array = []
    for _band: Dictionary in DUEL_HOST_COUNT_BANDS:
        var _lo: int = maxi(int(_band.get("lo", 0)), DUEL_HOST_COUNT_MIN)
        var _hi: int = mini(int(_band.get("hi", 0)), DUEL_HOST_COUNT_MAX)
        for _count: int in range(_lo, _hi + 1):
            if duel_host_count_ok(_count):
                _result.append(_band)
                break
    return _result


# 模式1入场预览文案(不报战力数字, 改报兵源构成)
static func duel_host_get_champion_roster_str() -> String:
    var _slaves: Array = duel_host_get_party_slaves()
    if _slaves.is_empty():
        return "（你随行的俘虏管理里没有能下场的俘虏）"
    return "你随行的俘虏有%d个随时能下场, 兵源: %s。" % [
        _slaves.size(),
        duel_host_get_pool_compose_str(),
    ]


# 兵源构成串(整池按数量降序, 最多4条+"等"): 兵种真实名展示, 解析全程防护
static func duel_host_get_pool_compose_str() -> String:
    var _slaves: Array = duel_host_get_party_slaves()
    if _slaves.is_empty():
        return "无"
    var _count_dic: Dictionary = {}
    for _simple_json: Dictionary in _slaves:
        if not (_simple_json is Dictionary):
            continue
        var _display_name: String = duel_host_get_uid_display_name(
            str(_simple_json.get("uid", ""))
        )
        if not _count_dic.has(_display_name):
            _count_dic[_display_name] = 0
        _count_dic[_display_name] = int(_count_dic[_display_name]) + 1
    if _count_dic.is_empty():
        return "无"
    var _pairs: Array = []
    for _display_name: String in _count_dic.keys():
        _pairs.append([_display_name, int(_count_dic[_display_name])])
    _pairs.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
    var _parts: Array = []
    for i in mini(4, _pairs.size()):
        _parts.append("%s×%d" % [str(_pairs[i][0]), int(_pairs[i][1])])
    if _pairs.size() > 4:
        _parts.append("等")
    return "·".join(_parts)


# uid展示名(兵源构成/点名选项共用; 解析失败回落"士兵")
static func duel_host_get_uid_display_name(_uid: String) -> String:
    if _uid.is_empty():
        return "士兵"
    var _display_name: String = ""
    var _soldier_json: Dictionary = SoldierUtils.get_json_by_uid(_uid)
    if not _soldier_json.is_empty():
        _display_name = str(_soldier_json.get("name", ""))
    if _display_name.is_empty() and SoldierUtils.is_hero_by_uid(_uid):
        _display_name = SoldierUtils.get_nickname_by_hero_uid(_uid)
    if _display_name.is_empty():
        _display_name = "士兵"
    return _display_name


# 场次与奴隶管理(模式0: 场方出两队)

static func duel_host_get_fighters() -> Array:
    # 懒生成: 一场对话一棵树, 树构建时生成一次场次
    # 赛事进行中(stage 1)绝不重新生成; 收场(stage 3)后重开新场次
    var _stage: int = int(_duel_host_state.get("stage", 0))
    var _fighters_cache: Array = _duel_host_state.get("fighters", [])
    if _stage != 1 and (_fighters_cache.is_empty() or _stage == 3):
        _duel_host_generate_match()
    return _duel_host_state.get("fighters", [])


static func duel_host_get_fighter_name(_fighter_index: int) -> String:
    var _fighters: Array = duel_host_get_fighters()
    if _fighter_index < 0 or _fighter_index >= _fighters.size():
        return "奴隶"
    return str(_fighters[_fighter_index].get("name", "奴隶"))


static func duel_host_get_roster_str() -> String:
    var _fighters: Array = duel_host_get_fighters()
    if _fighters.size() < DUEL_HOST_FIGHTER_COUNT:
        return "（场子今天歇业）"
    # 阵容情报只亮"队伍+胜率+赔率" — 战力数字是场子底牌, 不外传
    # 例: "铁蝎(8人·52%·1.8倍): 强盗头目(领队)×1·强盗精英×2·强盗×5"
    var _parts: Array = []
    for i in DUEL_HOST_FIGHTER_COUNT:
        var _fighter: Dictionary = _fighters[i]
        var _team: Array = _fighter.get("team", [])
        _parts.append(
            "%s(%d人·%.0f%%·%.1f倍): %s" % [
                str(_fighter.get("name", "奴隶")),
                _team.size(),
                duel_host_get_fighter_win_rate(i) * 100.0,
                duel_host_get_fighter_odds(i),
                duel_host_get_team_compose_str(_team),
            ]
        )
    var _full: String = " — ".join(_parts) + "。"
    # 兵种名都特长时整页会超宽 → 降级为不含阵容的简报
    if _full.length() > 100:
        var _brief: Array = []
        for i in DUEL_HOST_FIGHTER_COUNT:
            var _fighter: Dictionary = _fighters[i]
            var _team: Array = _fighter.get("team", [])
            _brief.append("%s(%d人·%.0f%%·%.1f倍)" % [
                str(_fighter.get("name", "奴隶")),
                _team.size(),
                duel_host_get_fighter_win_rate(i) * 100.0,
                duel_host_get_fighter_odds(i),
            ])
        return " — ".join(_brief) + "。"
    return _full


# 动态赔率:
# 单位输出 offense = 成色q × 1.6^(领队), q = clamp(战力/26, 0.85, 4.0)
# 队伍强度 V = 人数 × Σoffense
# 胜率 p = V^γ / ΣV^γ (γ=7)
# 赔率 = clamp(0.95/p, 1.0, 4.0)
# 下限1.0: 大热门(p>0.83)若抬到1.15, 期望收益=0.98×1.15>1, 押热门变成稳赚;
# 让赔率贴着0.95/p走, 庄家5%抽水在任何盘口都成立
# 赔率在下注确认时锁定(bet_odds), 赔付按锁定值结算
const DUEL_HOST_ODDS_BASE: float = 1.9
const DUEL_HOST_ODDS_MIN: float = 1.0
const DUEL_HOST_ODDS_MAX: float = 4.0
const DUEL_HOST_HOUSE_RATE: float = 0.95
const DUEL_HOST_ODDS_GAMMA: float = 7.0
# 成色q参数(与BattleScene的MOD_DUEL_QUALITY_*一一对应)
const DUEL_HOST_QUALITY_REF: float = 26.0
const DUEL_HOST_QUALITY_MIN: float = 0.85
const DUEL_HOST_QUALITY_MAX: float = 4.0
const DUEL_HOST_LEADER_OFFENSE: float = 1.6
# uid→战力静态缓存(兵种配置会话内不变; 避免罗报/选项/下注多次重复实算)
static var _duel_host_uid_power_cache: Dictionary = {}


# 单个uid的成色q(战力/26夹取[0.55,4.0], 领队输出×1.6)
static func _duel_host_unit_offense(_uid: String, _is_leader: bool) -> float:
    var _power: int = 0
    if _duel_host_uid_power_cache.has(_uid):
        _power = int(_duel_host_uid_power_cache[_uid])
    else:
        _power = _duel_host_uid_power(_uid)
        _duel_host_uid_power_cache[_uid] = _power
    var _q: float = 1.0
    if _power > 0:
        _q = float(_power) / DUEL_HOST_QUALITY_REF
    _q = clampf(_q, DUEL_HOST_QUALITY_MIN, DUEL_HOST_QUALITY_MAX)
    if _is_leader:
        _q *= DUEL_HOST_LEADER_OFFENSE
    return _q


# 队伍强度V = 人数 × Σ(成色×领队加成)
static func _duel_host_team_v(_team: Array) -> float:
    if _team.is_empty():
        return 0.0
    var _offense: float = 0.0
    for _simple_json: Dictionary in _team:
        if not (_simple_json is Dictionary):
            continue
        _offense += _duel_host_unit_offense(
            str(_simple_json.get("uid", "")),
            bool(_simple_json.get("is_leader", false))
        )
    return float(_team.size()) * _offense


# 单队强度(赔率计算入口, 兼容旧调用名)
static func _duel_host_fighter_strength(_fighter: Dictionary) -> float:
    return _duel_host_team_v(_fighter.get("team", []))


# 两队盘口胜率(与赔率同公式: p=V^γ/ΣV^γ, γ=7)
static func _duel_host_get_fighter_probs() -> Array:
    var _fighters: Array = duel_host_get_fighters()
    var _gamma_vals: Array = []
    var _total: float = 0.0
    for _fighter: Dictionary in _fighters:
        var _v: float = _duel_host_fighter_strength(_fighter)
        var _g: float = pow(maxf(_v, 0.000001), DUEL_HOST_ODDS_GAMMA)
        _gamma_vals.append(_g)
        _total += _g
    var _probs: Array = []
    for _g: float in _gamma_vals:
        _probs.append((float(_g) / _total) if _total > 0.0 else 0.5)
    return _probs


# 单队盘口胜率(0~1, 展示用; 边界防护回落0.5)
static func duel_host_get_fighter_win_rate(_fighter_index: int) -> float:
    var _probs: Array = _duel_host_get_fighter_probs()
    if _fighter_index < 0 or _fighter_index >= _probs.size():
        return 0.5
    return clampf(float(_probs[_fighter_index]), 0.02, 0.98)


static func duel_host_get_fighter_odds(_fighter_index: int) -> float:
    var _probs: Array = _duel_host_get_fighter_probs()
    if _fighter_index < 0 or _fighter_index >= _probs.size():
        return DUEL_HOST_ODDS_BASE
    var _p: float = float(_probs[_fighter_index])
    if _p <= 0.02:
        return DUEL_HOST_ODDS_MAX
    var _odds: float = DUEL_HOST_HOUSE_RATE / _p
    return clampf(_odds, DUEL_HOST_ODDS_MIN, DUEL_HOST_ODDS_MAX)


# 押注选项标签(紧凑版) — "铁蝎(52%·1.8倍)", 不亮战力
static func duel_host_get_fighter_option_str(_fighter_index: int) -> String:
    var _fighters: Array = duel_host_get_fighters()
    if _fighter_index < 0 or _fighter_index >= _fighters.size():
        return "奴隶"
    var _fighter: Dictionary = _fighters[_fighter_index]
    return "%s(%.0f%%·%.1f倍)" % [
        str(_fighter.get("name", "奴隶")),
        duel_host_get_fighter_win_rate(_fighter_index) * 100.0,
        duel_host_get_fighter_odds(_fighter_index),
    ]


# 阵容构成串 — 按展示名聚合计数, 真实兵种名展示, 领队单独标注
# (领队是关键情报: 脚本结算里领队伤害×1.6)
# 例: "强盗头目×1·强盗精英×2·强盗×5"; 兵种名解析全程边界防护
static func duel_host_get_team_compose_str(_team: Array) -> String:
    if _team.is_empty():
        return "无"
    # 展示名 -> [数量, 是否含领队] (不同uid同名自动合并显示)
    var _count_dic: Dictionary = {}
    var _order_list: Array = []
    for _simple_json: Dictionary in _team:
        if not (_simple_json is Dictionary):
            continue
        var _uid: String = str(_simple_json.get("uid", ""))
        var _display_name: String = ""
        if not _uid.is_empty():
            var _soldier_json: Dictionary = SoldierUtils.get_json_by_uid(_uid)
            if not _soldier_json.is_empty():
                _display_name = str(_soldier_json.get("name", ""))
            if _display_name.is_empty() and SoldierUtils.is_hero_by_uid(_uid):
                _display_name = SoldierUtils.get_nickname_by_hero_uid(_uid)
        if _display_name.is_empty():
            _display_name = "士兵"
        if not _count_dic.has(_display_name):
            _count_dic[_display_name] = [0, false]
            _order_list.append(_display_name)
        var _info: Array = _count_dic[_display_name]
        _info[0] = int(_info[0]) + 1
        if bool(_simple_json.get("is_leader", false)):
            _info[1] = true
    if _order_list.is_empty():
        return "无"
    var _parts: Array = []
    for _display_name: String in _order_list:
        var _info: Array = _count_dic[_display_name]
        var _label: String = _display_name
        if bool(_info[1]):
            _label += "(领队)"
        _parts.append("%s×%d" % [_label, int(_info[0])])
        if _parts.size() >= 3:
            break
    if _order_list.size() > _parts.size():
        _parts.append("等")
    return "·".join(_parts)


# 按种子强度构建一支奴隶战团(simple_json_list, 可直接进战斗场景观战)
# 领队1名 + 精英0~2名 + 杂兵3~7名, 总兵力4~10, 兵力/质量随种子强度提升
static func _duel_host_build_fighter_team(_faction: Dictionary, _seed_strength: int) -> Array:
    var _team: Array = []
    _team.append({"uid": str(_faction.get("boss", "wild_soldier_0003")), "is_leader": true})
    var _elite_count: int = clampi(_seed_strength / 40, 0, 2)
    for i in _elite_count:
        _team.append({"uid": str(_faction.get("elite", "wild_soldier_0002"))})
    var _soldier_count: int = 3 + clampi(_seed_strength / 25, 1, 7)
    for i in _soldier_count:
        _team.append({"uid": str(_faction.get("soldier", "wild_soldier_0001"))})
    TeamUtils.repair_simple_json(_team)
    return _team


# 按种子强度算一支兵线战团的"真实强度V"(只算配比, 不建队不repair — 供配平枚举)
static func _duel_host_seed_team_v(_faction: Dictionary, _seed_strength: int) -> float:
    var _boss_uid: String = str(_faction.get("boss", ""))
    var _elite_uid: String = str(_faction.get("elite", ""))
    var _soldier_uid: String = str(_faction.get("soldier", ""))
    var _elite_count: int = clampi(_seed_strength / 40, 0, 2)
    var _soldier_count: int = 3 + clampi(_seed_strength / 25, 1, 7)
    var _offense: float = _duel_host_unit_offense(_boss_uid, true)
    _offense += float(_elite_count) * _duel_host_unit_offense(_elite_uid, false)
    _offense += float(_soldier_count) * _duel_host_unit_offense(_soldier_uid, false)
    return float(1 + _elite_count + _soldier_count) * _offense


static func _duel_host_generate_match() -> void:
    _duel_host_match_seq += 1
    var _name_pool: Array = DUEL_HOST_NAME_POOL.duplicate()
    _name_pool.shuffle()
    var _weapon_pool: Array = DUEL_HOST_WEAPON_POOL.duplicate()
    var _faction_pool: Array = DUEL_HOST_FACTION_LIST.duplicate()
    _faction_pool.shuffle()
    # 真实强度配平生成 —
    # 队A: 随机兵线+随机种子; 队B: 其他兵线×全部种子(30~120)里枚举出
    # "真实强度V"最接近 队A×(0.9~1.1随机) 的组法
    var _faction_a: Dictionary = _faction_pool[0]
    var _seed_a: int = CommonUtils.random_num2(30, 120)
    var _team_a: Array = _duel_host_build_fighter_team(_faction_a, _seed_a)
    var _target_v: float = _duel_host_team_v(_team_a) * randf_range(0.9, 1.1)
    var _best_team: Array = []
    var _best_faction: Dictionary = {}
    var _best_diff: float = -1.0
    for _fi: int in range(1, _faction_pool.size()):
        var _faction_b: Dictionary = _faction_pool[_fi]
        for _seed_b: int in range(30, 121):
            var _diff: float = absf(_duel_host_seed_team_v(_faction_b, _seed_b) - _target_v)
            if _best_diff < 0.0 or _diff < _best_diff:
                _best_diff = _diff
                _best_faction = _faction_b
                _best_team = _duel_host_build_fighter_team(_faction_b, _seed_b)
    # 兜底: 枚举失败时按老办法随机组一队
    if _best_team.is_empty():
        _best_faction = _faction_pool[1 % _faction_pool.size()]
        _best_team = _duel_host_build_fighter_team(
            _best_faction,
            CommonUtils.random_num2(30, 120)
        )
    var _fighters: Array = []
    var _team_list: Array = [_team_a, _best_team]
    var _faction_list: Array = [_faction_a, _best_faction]
    for i in DUEL_HOST_FIGHTER_COUNT:
        var _team: Array = _team_list[i % _team_list.size()]
        var _power: int = SoldierUtils.get_combat_power_total_by_simple_json_list(_team)
        if _power <= 0:
            _power = _seed_a
        # 名号 = 战团名·诨名 — 押注场次也能看出是正规军俘虏团还是野怪团
        var _label: String = str(_faction_list[i % _faction_list.size()].get("label", ""))
        var _nick: String = str(_name_pool[i % _name_pool.size()])
        _fighters.append({
            "name": ("%s·%s" % [_label, _nick]) if not _label.is_empty() else _nick,
            "power": _power,
            "weapon": str(_weapon_pool[i % _weapon_pool.size()]),
            "team": _team,
        })
    _duel_host_state = {
        "match_id": _duel_host_match_seq,
        "mode": 0,
        "tier": -1,
        "fighters": _fighters,
        "bet_index": -1,
        "bet_amount": 0,
        "bet_odds": 0.0,
        "bet_valid": false,
        "stage": 0,
        "champion_index": -1,
        "bet_won": false,
        "payout_amount": 0,
        "paid": true,
        "battle_running": false,
        "result_announced": false,
    }


# 单个uid的基准战力(测一次, 供配比计算)
static func _duel_host_uid_power(_uid: String) -> int:
    var _single: Array = [{"uid": _uid}]
    TeamUtils.repair_simple_json(_single)
    return SoldierUtils.get_combat_power_total_by_simple_json_list(_single)


# 混编匹配池缓存(会话内): [{uid, power, label}, ...] 按power升序
# 池子=兵线池全部uid + 混编补充池, 去重后逐人算实际战力
static var _duel_host_mix_pool_cache: Array = []


static func _duel_host_get_mix_pool() -> Array:
    if not _duel_host_mix_pool_cache.is_empty():
        return _duel_host_mix_pool_cache
    var _label_dic: Dictionary = {}
    for _faction: Dictionary in DUEL_HOST_FACTION_LIST:
        var _faction_label: String = str(_faction.get("label", ""))
        for _key: String in ["boss", "elite", "soldier"]:
            var _uid: String = str(_faction.get(_key, ""))
            if _uid.is_empty():
                continue
            if not _label_dic.has(_uid):
                _label_dic[_uid] = _faction_label
    for _extra: Dictionary in DUEL_HOST_MIX_UNIT_POOL:
        var _uid: String = str(_extra.get("uid", ""))
        if _uid.is_empty() or _label_dic.has(_uid):
            continue
        _label_dic[_uid] = str(_extra.get("label", ""))
    var _pool: Array = []
    for _uid: String in _label_dic.keys():
        _pool.append({
            "uid": _uid,
            "power": maxi(_duel_host_uid_power(_uid), 1),
            "label": str(_label_dic[_uid]),
        })
    _pool.sort_custom(
        func(_a: Dictionary, _b: Dictionary): return int(_a["power"]) < int(_b["power"])
    )
    _duel_host_mix_pool_cache = _pool
    return _pool


# 混编队起名: 按队伍里各来源label占比 — 单一来源≥60%用来源名,
# 否则用"各族杂牌军"类诨名(多国战俘拼凑的杂牌队)
static func _duel_host_mixed_team_label(_team_uids: Array) -> String:
    if _team_uids.is_empty():
        return ""
    var _pool: Array = _duel_host_get_mix_pool()
    var _label_dic: Dictionary = {}
    for _entry: Dictionary in _pool:
        _label_dic[str(_entry["uid"])] = str(_entry["label"])
    var _counts: Dictionary = {}
    var _total: int = 0
    for _uid: String in _team_uids:
        var _label: String = str(_label_dic.get(_uid, ""))
        if _label.is_empty():
            continue
        _counts[_label] = int(_counts.get(_label, 0)) + 1
        _total += 1
    if _counts.is_empty():
        return ""
    var _top_label: String = ""
    var _top_count: int = 0
    for _label: String in _counts.keys():
        if int(_counts[_label]) > _top_count:
            _top_count = int(_counts[_label])
            _top_label = _label
    if float(_top_count) >= float(maxi(_total, 1)) * 0.6:
        return _top_label
    var _mixed_names: Array = ["各族杂牌军", "战俘混编队", "亡命拼盘"]
    return str(_mixed_names[CommonUtils.random_num2(0, _mixed_names.size() - 1)])


# 按目标战力组一支对面奴隶队(人数=_count): 全池混编匹配 —
# 不再按单条兵线配比(固定人数下单条兵线战力有上限, 玩家派几个中级+少量高级
# 就必赢), 改在全部来源(野怪团+各国正规军战俘+补充池)里逐人挑兵:
# 1) 贪心逐人挑: 每步在"不超目标"的候选里随机取前三强(留微调空间+阵容多样)
# 2) 换人微调: 残差逼近0(单人升换/降换, 最多三轮)
# 任意目标战力都凑得到, 队伍天然多国混杂(骆驼卫+飓风骑+狂战士同场很正常)
# 强度依然贴着我方有效强度×难度系数, 不改平衡只改"够不够得着"
# 返回[队伍simple_json数组, 战团名label]
static func _duel_host_build_matching_enemy_team(_count: int, _aim: int) -> Array:
    if _aim <= 0:
        _aim = 1
    _count = maxi(_count, 1)
    var _pool: Array = _duel_host_get_mix_pool()
    if _pool.is_empty():
        return [[], ""]
    var _min_p: int = int(_pool[0]["power"])
    # 贪心逐人挑兵
    var _picked: Array = []
    var _remain: int = _aim
    for _slot: int in _count:
        var _rest: int = _count - _slot - 1
        var _cap: int = _remain - _min_p * _rest
        var _candidates: Array = []
        for _pi: int in range(_pool.size() - 1, -1, -1):
            if int(_pool[_pi]["power"]) <= _cap:
                _candidates.append(_pool[_pi])
                if _candidates.size() >= 3:
                    break
        var _entry: Dictionary = _pool[0]
        if not _candidates.is_empty():
            _entry = _candidates[CommonUtils.random_num2(0, _candidates.size() - 1)]
        _picked.append(_entry)
        _remain -= int(_entry["power"])
    # 换人微调: 把残差逼近0(正残差升换弱兵→强兵, 负残差降换)
    for _pass: int in 3:
        if _remain == 0:
            break
        var _best_idx: int = -1
        var _best_entry: Dictionary = {}
        var _best_gain: int = 0
        for _idx: int in _picked.size():
            var _cur_p: int = int(_picked[_idx]["power"])
            for _entry: Dictionary in _pool:
                var _gain: int = int(_entry["power"]) - _cur_p
                if _remain > 0:
                    if _gain > 0 and _gain <= _remain and _gain > _best_gain:
                        _best_gain = _gain
                        _best_idx = _idx
                        _best_entry = _entry
                else:
                    if _gain < 0 and _gain >= _remain and -_gain > -_best_gain:
                        _best_gain = _gain
                        _best_idx = _idx
                        _best_entry = _entry
        if _best_idx < 0:
            break
        _picked[_best_idx] = _best_entry
        _remain -= _best_gain
    # 兜底A(填不满): 目标超出全员顶格战力时, 场子多塞几个最强兵凑强度
    # (防"少量超精锐必赢" — 最多多塞1/3人数, 小场次至多多2人)
    var _tol: int = maxi(int(float(_aim) * 0.08), 3)
    var _extra_cap: int = maxi(int(float(_count) / 3.0), 2)
    var _extra_n: int = 0
    var _top_entry: Dictionary = _pool[_pool.size() - 1]
    while _remain > _tol and _extra_n < _extra_cap:
        _picked.append(_top_entry)
        _remain -= int(_top_entry["power"])
        _extra_n += 1
    # 兜底B(超配): 目标低于全员下限战力时, 场子放水撤掉最弱的几个
    # (防"全弱旅反而撞上全员下限" — 最多撤1/3人数, 至少留1人)
    _extra_n = 0
    while _remain < -_tol and _extra_n < _extra_cap and _picked.size() > 1:
        var _weak_idx: int = 0
        for _pi: int in range(_picked.size()):
            if int(_picked[_pi]["power"]) < int(_picked[_weak_idx]["power"]):
                _weak_idx = _pi
        _remain += int(_picked[_weak_idx]["power"])
        _picked.remove_at(_weak_idx)
        _extra_n += 1
    var _team: Array = []
    var _team_uids: Array = []
    for _entry: Dictionary in _picked:
        _team.append({"uid": str(_entry["uid"])})
        _team_uids.append(str(_entry["uid"]))
    TeamUtils.repair_simple_json(_team)
    return [_team, _duel_host_mixed_team_label(_team_uids)]


# 防御式远程单位判定(修复后的simple_json带weapon1/2/3; 缺字段按近战算)
static func _duel_host_is_remote_unit(_simple_json: Dictionary) -> bool:
    if not (_simple_json is Dictionary):
        return false
    for _field: String in ["weapon1", "weapon2", "weapon3"]:
        var _weapon = _simple_json.get(_field, {})
        if not (_weapon is Dictionary):
            continue
        var _weapon_uid: String = str(_weapon.get("uid", ""))
        if _weapon_uid.is_empty():
            continue
        if WeaponTypeConstants.REMOTE_SOLDIER_WEAPON_STYPE_LIST.has(
            WeaponTypeConstants.get_stype(_weapon_uid)
        ):
            return true
    return false


# 队伍远程占比(0~1): 远程单位数 / 总人数
static func _duel_host_team_ranged_ratio(_team: Array) -> float:
    if _team.is_empty():
        return 0.0
    var _ranged: int = 0
    for _simple_json: Dictionary in _team:
        if _duel_host_is_remote_unit(_simple_json):
            _ranged += 1
    return float(_ranged) / float(_team.size())


# 对面兵线池子的远程占比(会话内缓存): 池子全近战时=0, 我方远程优势全额计价
static var _duel_host_pool_ranged_ratio_cache: float = -1.0


static func _duel_host_enemy_pool_ranged_ratio() -> float:
    if _duel_host_pool_ranged_ratio_cache >= 0.0:
        return _duel_host_pool_ranged_ratio_cache
    var _ranged: int = 0
    var _total: int = 0
    for _faction: Dictionary in DUEL_HOST_FACTION_LIST:
        for _key: String in ["boss", "elite", "soldier"]:
            var _uid: String = str(_faction.get(_key, ""))
            if _uid.is_empty():
                continue
            var _single: Array = [{"uid": _uid}]
            TeamUtils.repair_simple_json(_single)
            _total += 1
            if _duel_host_is_remote_unit(_single[0]):
                _ranged += 1
    _duel_host_pool_ranged_ratio_cache = (float(_ranged) / float(_total)) if _total > 0 else 0.0
    return _duel_host_pool_ranged_ratio_cache


# 队伍有效强度(供配平对手): 面板总战力 × 远程优势系数
# 远程优势 = 我方远程占比 − 对面池子远程占比(夹取0~1) × DUEL_HOST_RANGED_EDGE
# 纯近战队不受影响; 纯弓手队按+30%计价 — 难度档系数打在有效强度上
static func _duel_host_effective_power(_team: Array) -> int:
    if _team.is_empty():
        return 0
    var _raw: int = SoldierUtils.get_combat_power_total_by_simple_json_list(_team)
    var _edge: float = clampf(
        _duel_host_team_ranged_ratio(_team) - _duel_host_enemy_pool_ranged_ratio(),
        0.0, 1.0
    ) * DUEL_HOST_RANGED_EDGE
    return maxi(int(float(maxi(_raw, 1)) * (1.0 + _edge)), 1)


static func _duel_host_random_enemy_name() -> String:
    var _pool: Array = DUEL_HOST_NAME_POOL.duplicate()
    _pool.shuffle()
    if _pool.is_empty():
        return "屠夫"
    return str(_pool[0])


# 下注与报名

# 模式0: 看台押注(押任意一方奴隶)
static func duel_host_confirm_bet(_fighter_index: int, _amount: int) -> void:
    # 防护1: 确保场次存在(懒生成)
    duel_host_get_fighters()
    # 防护2: 赛事进行中(stage 1) → 直接拒绝, 保留原有有效押注
    if int(_duel_host_state.get("stage", 0)) == 1:
        return
    # 防护2.5(MOD): 七天场次已用尽 → 拒绝下注(不扣钱, 计1场名额)
    if not duel_host_can_start_match():
        return
    # 防护3: 参数有效性
    var _fighters: Array = _duel_host_state.get("fighters", [])
    if _fighter_index < 0 or _fighter_index >= _fighters.size():
        return
    if _amount < DUEL_HOST_MIN_BET:
        return
    # 防护4: 钱不够 → 拒绝下注
    if WSData.get_player_money() < _amount:
        _duel_host_state["bet_valid"] = false
        return
    # 正式下注: 扣钱 → 进入待开打(stage 1)
    if not WSData.update_money(-_amount, true):
        _duel_host_state["bet_valid"] = false
        return
    # MOD: 场次限制 — 扣钱成场, 记1场
    duel_host_log_match()
    _duel_host_state["mode"] = 0
    _duel_host_state["tier"] = -1
    _duel_host_state["bet_index"] = _fighter_index
    _duel_host_state["bet_amount"] = _amount
    # 锁定赔率 — 下注那一刻的赔率即为结算赔率, 之后场次数据不浮动
    _duel_host_state["bet_odds"] = duel_host_get_fighter_odds(_fighter_index)
    _duel_host_state["bet_valid"] = true
    _duel_host_state["stage"] = 1
    _duel_host_state["battle_running"] = false
    _duel_host_state["result_announced"] = false
    _duel_host_state["champion_index"] = -1
    _duel_host_state["bet_won"] = false
    _duel_host_state["payout_amount"] = 0
    _duel_host_state["paid"] = true


# 模式1: 三步点将
# 第一步: 选人数(只记草稿不扣钱; 人数失效则清空草稿)
static func duel_host_select_count(_count: int) -> void:
    if not duel_host_count_ok(_count):
        _duel_host_draft = {}
        return
    _duel_host_draft = {
        "count": _count,
        "strategy": DUEL_HOST_ROSTER_STRATEGY_ELITE,
        "pref_uid": "",
        # 兵种筛选(空=不过滤), 由duel_host_select_filter设置
        "filter_uid": "",
    }


# 兼容旧档位入口: 旧档位索引 → 人数
static func duel_host_select_tier(_tier: int) -> void:
    duel_host_select_count(duel_host_get_tier_count(_tier))


# 第二步: 点名单(0=精锐尽出 1=点名兵线pref_uid 2=听场子随机)
static func duel_host_select_roster(_strategy: int, _pref_uid: String) -> void:
    if not _duel_host_draft.has("count"):
        return
    _duel_host_draft["strategy"] = _strategy
    _duel_host_draft["pref_uid"] = _pref_uid


# 筛选步: 记兵种筛选到草稿(空串=全部兵种混编);
# 之后选填充法(最强N/老兵优先/随机N)时在筛出的池子里取人, 不足自动补
static func duel_host_select_filter(_uid: String) -> void:
    if not _duel_host_draft.has("count"):
        return
    _duel_host_draft["filter_uid"] = _uid


# 兵种筛选候选(树构建时): 按数量降序前4条兵线, 附老兵数
# 返回[{uid, name, count, vet_count}]; 池子空返回[](对话侧只剩混编)
static func duel_host_get_faction_filter_options() -> Array:
    var _slaves: Array = duel_host_get_party_slaves()
    if _slaves.is_empty():
        return []
    var _record: Dictionary = duel_host_data().get("ace_record", {})
    if not (_record is Dictionary):
        _record = {}
    var _count_dic: Dictionary = {}
    var _vet_dic: Dictionary = {}
    for _simple_json: Dictionary in _slaves:
        var _uid: String = str(_simple_json.get("uid", ""))
        if _uid.is_empty():
            continue
        if not _count_dic.has(_uid):
            _count_dic[_uid] = 0
            _vet_dic[_uid] = 0
        _count_dic[_uid] = int(_count_dic[_uid]) + 1
        if int(_record.get(_uid, 0)) >= DUEL_HOST_ACE_VETERAN_MIN:
            _vet_dic[_uid] = int(_vet_dic[_uid]) + 1
    if _count_dic.is_empty():
        return []
    var _list: Array = []
    for _uid: String in _count_dic.keys():
        _list.append({
            "uid": _uid,
            "count": int(_count_dic[_uid]),
            "vet_count": int(_vet_dic[_uid]),
            "name": duel_host_get_uid_display_name(_uid),
        })
    _list.sort_custom(func(a, b): return int(a["count"]) > int(b["count"]))
    # 上限4条: 筛选页还有"全部兵种"和"返回"
    var _result: Array = []
    for i in mini(4, _list.size()):
        _result.append(_list[i])
    return _result


# 第二步的"点名兵线"候选(树构建时调用): 俘虏池按数量降序的前3条兵线
# 返回[{uid, name, count}]; 池子空返回[](对话侧自动只留精锐/随机)
static func duel_host_get_roster_faction_options() -> Array:
    var _slaves: Array = duel_host_get_party_slaves()
    if _slaves.is_empty():
        return []
    var _count_dic: Dictionary = {}
    for _simple_json: Dictionary in _slaves:
        if not (_simple_json is Dictionary):
            continue
        var _uid: String = str(_simple_json.get("uid", ""))
        if _uid.is_empty():
            continue
        if not _count_dic.has(_uid):
            _count_dic[_uid] = 0
        _count_dic[_uid] = int(_count_dic[_uid]) + 1
    if _count_dic.is_empty():
        return []
    var _list: Array = []
    for _uid: String in _count_dic.keys():
        _list.append({
            "uid": _uid,
            "count": int(_count_dic[_uid]),
            "name": duel_host_get_uid_display_name(_uid),
        })
    _list.sort_custom(func(a, b): return int(a["count"]) > int(b["count"]))
    # 上限2条, 选项太多会超出屏幕
    var _result: Array = []
    for i in mini(2, _list.size()):
        _result.append(_list[i])
    return _result


# 第三步预览文案(读草稿: 人数→报名费, 三档对手→各自赢回金额)
static func duel_host_get_draft_hint_str() -> String:
    var _count: int = int(_duel_host_draft.get("count", 0))
    if not duel_host_count_ok(_count):
        return "（这个人数现在开不了——奴隶或钱不够, 换个人数吧）"
    var _fee: int = duel_host_get_count_fee(_count)
    var _parts: Array = []
    for _diff: Dictionary in DUEL_HOST_DIFFICULTY_LIST:
        _parts.append("%s回%d" % [
            str(_diff.get("name", "对决")),
            int(float(_fee) * float(_diff.get("prize_rate", 2.0))),
        ])
    # 复仇半价/连胜加成/兵种筛选提示
    var _extra: String = ""
    var _filter_uid: String = str(_duel_host_draft.get("filter_uid", ""))
    if not _filter_uid.is_empty():
        _extra += "兵源筛了%s, 不够的自动用全池补齐。 " % duel_host_get_uid_display_name(_filter_uid)
    if duel_host_is_revenge():
        _extra += "复仇局半价已生效。 "
    var _streak: int = duel_host_get_streak()
    if _streak > 0:
        _extra += "你现在%d连胜, 这场赢了赢利还+%d%%。" % [
            _streak, int(duel_host_get_streak_rate() * 100.0),
        ]
    var _result: String = "好嘞, %d人场, 报名费%d金。%s" % [
        _count, _fee, "、".join(_parts),
    ]
    if not _extra.is_empty():
        _result += " " + _extra
    return _result


# 第三步: 最终确认(此处才扣报名费): 按草稿人数+名单策略取人,
# 对面按难度档系数配"精确目标战力"的奴隶队, 赢回倍率记入prize_rate
static func duel_host_confirm_champion_match_v2(_difficulty_index: int) -> void:
    # 防护1: 赛事进行中 → 拒绝
    if int(_duel_host_state.get("stage", 0)) == 1:
        return
    # 防护1.5(MOD): 七天场次已用尽 → 拒绝开赛(不收报名费)
    if not duel_host_can_start_match():
        return
    # 防护2: 草稿人数有效
    var _count: int = int(_duel_host_draft.get("count", 0))
    if not duel_host_count_ok(_count):
        return
    var _diff_index: int = clampi(
        _difficulty_index, 0, DUEL_HOST_DIFFICULTY_LIST.size() - 1
    )
    var _difficulty: Dictionary = DUEL_HOST_DIFFICULTY_LIST[_diff_index]
    var _fee: int = duel_host_get_count_fee(_count)
    # 扣报名费
    if not WSData.update_money(-_fee, true):
        return
    # 复仇局半价已生效, 用掉即失效(下一场恢复原价)
    if duel_host_is_revenge():
        duel_host_data()["revenge"] = false
    # 按点将策略取人(治疗满的副本)
    var _picked: Array = duel_host_pick_slaves_by_strategy(
        _count,
        int(_duel_host_draft.get("strategy", DUEL_HOST_ROSTER_STRATEGY_ELITE)),
        str(_duel_host_draft.get("pref_uid", ""))
    )
    var _my_team: Array = _picked[0]
    if _my_team.is_empty():
        # 防御: 没兵可派 → 退款并取消
        WSData.update_money(_fee, false)
        return
    # MOD: 场次限制 — 已扣费且正式成场(过了退款防护), 记1场
    duel_host_log_match()
    # 字段修复 — 补齐战斗引擎需要的标准字段,
    # 俘虏json缺字段时士兵行为异常; 修复后重算战力保证配比准确
    TeamUtils.repair_simple_json(_my_team)
    var _my_power: int = SoldierUtils.get_combat_power_total_by_simple_json_list(_my_team)
    # 对手目标战力 = 我方有效强度 × 难度系数(随机浮动), 精确配平
    # 有效强度含远程加成 — 面板战力会低估弓手队的实战表现,
    # 直接按面板配平会导致"选弓箭手打最难档不操作也随便赢"
    var _aim: int = int(float(_duel_host_effective_power(_my_team)) * randf_range(
        float(_difficulty.get("factor_min", 0.9)),
        float(_difficulty.get("factor_max", 1.1))
    ))
    var _enemy_build: Array = _duel_host_build_matching_enemy_team(_count, maxi(_aim, 1))
    var _enemy_team: Array = _enemy_build[0]
    # 对手名号 = 战团名·随机诨名 — 正规军俘虏团自带国家名号(沙鲁克骆驼卫队·铁蝎)
    var _enemy_label: String = str(_enemy_build[1]) if _enemy_build.size() > 1 else ""
    var _enemy_name: String = _duel_host_random_enemy_name()
    if not _enemy_label.is_empty():
        _enemy_name = "%s·%s" % [_enemy_label, _enemy_name]
    var _enemy_power: int = SoldierUtils.get_combat_power_total_by_simple_json_list(_enemy_team)
    if _enemy_power <= 0:
        _enemy_power = maxi(_my_power, 1)
    var _prize_rate: float = float(_difficulty.get("prize_rate", DUEL_HOST_CHAMPION_PRIZE_RATE))
    _duel_host_draft = {}
    _duel_host_match_seq += 1
    _duel_host_state = {
        "match_id": _duel_host_match_seq,
        "mode": 1,
        "count": _count,
        "fighters": [
            {"name": "你的俘虏", "power": _my_power, "weapon": "", "team": _my_team},
            {"name": _enemy_name, "power": _enemy_power, "weapon": "", "team": _enemy_team},
        ],
        # 永远押第0组(你的俘虏)
        "bet_index": 0,
        "bet_amount": _fee,
        # bet_odds记账与prize_rate一致(结算模式1走prize_rate, 老存档回落2.0)
        "bet_odds": _prize_rate,
        "bet_valid": true,
        "stage": 1,
        "champion_index": -1,
        "bet_won": false,
        "payout_amount": 0,
        "paid": true,
        # 模式1赢回倍率按难度档(稳1.1/均2.0/险3.2/噩梦5.5)
        "prize_rate": _prize_rate,
        "battle_running": false,
        "result_announced": false,
    }


# 兼容旧调用(外部若直接按档位开赛): 精锐尽出+势均力敌
static func duel_host_confirm_champion_match(_tier: int) -> void:
    duel_host_select_tier(_tier)
    duel_host_confirm_champion_match_v2(1)


# 可视化战斗流转(原生两队对战)
# 对话结束时由MWorldScene调用: 创建对决战斗数据, 返回battle_id
# 两种模式都走观战: 玩家组一律留空(duel_spectator=true), 玩家不进场不可操作
# 派奴出战: 你的俘虏进队友组(盟军AI驱动), 对面进敌组
# 押注观战: 你押的队进队友组(盟军AI驱动), 对面进敌组
# 输赢全看赛前点将和配平, 战斗过程玩家只配看 — 这是表演赛, 不是指挥战
static func duel_host_prepare_pending_battle() -> String:
    if not bool(_duel_host_state.get("bet_valid", false)):
        return ""
    if bool(_duel_host_state.get("battle_running", false)):
        return ""
    if int(_duel_host_state.get("stage", 0)) != 1:
        return ""
    var _fighters: Array = _duel_host_state.get("fighters", [])
    if _fighters.size() < DUEL_HOST_FIGHTER_COUNT:
        return ""
    var _teams: Array = []
    for _fi: int in range(DUEL_HOST_FIGHTER_COUNT):
        var _team: Array = (_fighters[_fi].get("team", []) as Array).duplicate(true)
        if _team.is_empty():
            return ""
        # 进场前统一字段修复 — 补齐战斗引擎所需标准字段
        TeamUtils.repair_simple_json(_team)
        _teams.append(_team)
    _duel_host_state["battle_running"] = true
    # 两种模式统一走观战流(duel_spectator=true): 你的俘虏/你押的队上队友位,
    # 盟军AI驱动; 玩家组留空, BattleScene屏蔽指挥输入 — 玩家全程只观战
    var _bet_index: int = clampi(int(_duel_host_state.get("bet_index", 0)), 0, 1)
    var _my_slot: int = 0 if int(_duel_host_state.get("mode", 0)) == 1 else _bet_index
    return WSData.create_mod_slave_duel_battle(
        [], _teams[1 - _my_slot], _teams[_my_slot], true
    )


# 是否有未完成的赛事 — 供对话树拦截"上一场还没打完"
static func duel_host_has_pending_duel() -> bool:
    if not bool(_duel_host_state.get("bet_valid", false)):
        return false
    return int(_duel_host_state.get("stage", 0)) == 1


# 恢复提示文案
static func duel_host_get_pending_str() -> String:
    var _fighters: Array = _duel_host_state.get("fighters", [])
    if _fighters.size() < DUEL_HOST_FIGHTER_COUNT:
        return "上一场还没打完。"
    if int(_duel_host_state.get("mode", 0)) == 1:
        return "你派下场的奴隶还在笼边等着开打呢!"
    var _n0: String = str(_fighters[0].get("name", "奴隶"))
    var _n1: String = str(_fighters[1].get("name", "奴隶"))
    return "上一场(%s 对 %s)还没开打呢!" % [_n0, _n1]


# 战斗结束(BattleScene收尾时调用): 你这边(你的俘虏/你押的队)赢了=true
# 换算成冠军索引后统一结算赔付(幂等)
static func duel_host_on_visual_battle_end(_ally_won: bool) -> void:
    if not bool(_duel_host_state.get("battle_running", false)):
        return
    _duel_host_state["battle_running"] = false
    _duel_host_state["stage"] = 3
    # FIX-B: 奴隶王-对决结算分流 —— mode==2 是奴隶王赌局，结算走 SlaveKingWagerUtils
    if int(_duel_host_state.get("mode", 0)) == 2:
        _slave_king_utils().on_wager_battle_end(_ally_won)
        return
    if not bool(_duel_host_state.get("bet_valid", false)):
        return
    var _fighters: Array = _duel_host_state.get("fighters", [])
    var _bet_index: int = clampi(int(_duel_host_state.get("bet_index", 0)), 0, 1)
    var _champion: int = _bet_index if _ally_won else 1 - _bet_index
    if _champion >= _fighters.size():
        _champion = -1
    _duel_host_state["champion_index"] = _champion
    var _bet_amount: int = int(_duel_host_state.get("bet_amount", 0))
    var _bet_won: bool = _champion >= 0 and _bet_index == _champion
    _duel_host_state["bet_won"] = _bet_won
    # 赔率: 模式1=难度档奖金率,
    # 模式0=下注时锁定的动态赔率(老存档无bet_odds → 回落旧固定1.8, 不炸档)
    var _rate: float = float(_duel_host_state.get("prize_rate", DUEL_HOST_CHAMPION_PRIZE_RATE)) \
            if int(_duel_host_state.get("mode", 0)) == 1 \
            else float(_duel_host_state.get("bet_odds", DUEL_HOST_PAYOUT_RATE))
    if _champion < 0:
        # 同归于尽: 退款
        _duel_host_state["payout_amount"] = _bet_amount
    else:
        _duel_host_state["payout_amount"] = int(float(_bet_amount) * _rate) if _bet_won else 0
    # 连胜擂台(仅派奴出战): 赢→连胜+1, 奖金吃连胜/王牌/里程碑加成;
    # 输→连胜清零+拿复仇半价标记; 同归于尽不动连胜
    if _champion >= 0 and int(_duel_host_state.get("mode", 0)) == 1:
        var _my_team: Array = []
        if _fighters.size() > 0:
            _my_team = _fighters[0].get("team", [])
        var _ldata: Dictionary = duel_host_data()
        if _bet_won:
            var _streak: int = int(_ldata.get("streak", 0)) + 1
            _ldata["streak"] = _streak
            _ldata["best_streak"] = maxi(int(_ldata.get("best_streak", 0)), _streak)
            var _bonus_rate: float = minf(
                float(_streak) * DUEL_HOST_STREAK_BONUS_PER,
                DUEL_HOST_STREAK_BONUS_MAX
            )
            # 王牌声望: 按赛前胜场算老兵数(赛前≥3胜), 加成算完才记本场胜场
            var _vet_rate: float = minf(
                float(duel_host_count_veterans(_my_team)) * DUEL_HOST_ACE_BONUS_PER,
                DUEL_HOST_ACE_BONUS_MAX
            )
            var _milestone_bonus: int = 0
            for _m: Dictionary in DUEL_HOST_STREAK_MILESTONES:
                if _streak == int(_m.get("streak", 0)):
                    _milestone_bonus = int(float(_bet_amount) * float(_m.get("bonus_rate", 0.0)))
            # 加成只放大赢利部分: prize_rate含本金, 先剥离本金再乘加成系数
            # (乘整注会让稳档连胜滚雪球无限印钱; 乘赢利则加成有界, 亏了照样清零)
            var _payout_new: int = int(
                float(_bet_amount) * (1.0 + (float(_rate) - 1.0) * (1.0 + _bonus_rate + _vet_rate))
            )
            if _milestone_bonus > 0:
                _payout_new += _milestone_bonus
            _duel_host_state["payout_amount"] = _payout_new
            _duel_host_state["win_streak"] = _streak
            _duel_host_state["streak_bonus_pct"] = int((_bonus_rate + _vet_rate) * 100.0)
            _duel_host_state["streak_milestone"] = _milestone_bonus
            var _record: Dictionary = _ldata.get("ace_record", {})
            if not (_record is Dictionary):
                _record = {}
            for _simple_json: Dictionary in _my_team:
                var _uid: String = str(_simple_json.get("uid", ""))
                if not _uid.is_empty():
                    _record[_uid] = int(_record.get(_uid, 0)) + 1
            _ldata["ace_record"] = _record
        else:
            _ldata["streak"] = 0
            _ldata["revenge"] = true
    # 关键: 复位paid标记再赔付(confirm时被置true, 否则幂等防护会吞掉奖金)
    _duel_host_state["paid"] = false
    duel_host_payout()
    # 暂存播报: 大地图回来后由MWorldScene消费显示
    _duel_host_result_message = duel_host_get_result_str()


# 播报暂存(BattleScene结算时写入, MWorldScene回图后读取, 读后即清)
static var _duel_host_result_message: String = ""


# 赔付兜底: 大地图回图/播报时检查, 战斗中的赔付若因故未落账则补发(幂等)
# 这是"押中没奖金"类问题的双保险: 无论战斗场景那一次是否成功, 回图必到账
static func duel_host_ensure_paid() -> void:
    if int(_duel_host_state.get("stage", 0)) == 3 \
    and bool(_duel_host_state.get("bet_valid", false)) \
    and not bool(_duel_host_state.get("paid", true)):
        duel_host_payout()


static func duel_host_consume_result_message() -> String:
    duel_host_ensure_paid()
    var _msg: String = _duel_host_result_message
    _duel_host_result_message = ""
    return _msg


# 返回大地图时由MWorldScene调用(仅播报, 不再衔接下一场)
static func duel_host_on_return_from_battle() -> Dictionary:
    duel_host_ensure_paid()
    var _result: Dictionary = {"battle_id": "", "message": ""}
    if not bool(_duel_host_state.get("bet_valid", false)):
        return _result
    if int(_duel_host_state.get("stage", 0)) == 3 \
    and not bool(_duel_host_state.get("result_announced", false)):
        _duel_host_state["result_announced"] = true
        _result["message"] = duel_host_get_result_str()
    return _result


# 收场播报文案(冠军 + 押注/出战结果)
static func duel_host_get_result_str() -> String:
    var _champion: int = int(_duel_host_state.get("champion_index", -1))
    var _bet_index: int = int(_duel_host_state.get("bet_index", -1))
    var _bet_amount: int = int(_duel_host_state.get("bet_amount", 0))
    var _payout: int = int(_duel_host_state.get("payout_amount", 0))
    var _fighters: Array = _duel_host_state.get("fighters", [])
    var _mode: int = int(_duel_host_state.get("mode", 0))
    var _champion_name: String = "无人"
    if _champion >= 0 and _champion < _fighters.size():
        _champion_name = str(_fighters[_champion].get("name", "奴隶"))
    if _champion < 0:
        if _mode == 1:
            return "血沙场落幕! 两边打了个同归于尽, 场子讲规矩, %d金报名费退你。" % _bet_amount
        return "血沙场落幕! 两个莽夫同归于尽, 场子讲规矩, %d金本金退你。" % _bet_amount
    if _mode == 1:
        if bool(_duel_host_state.get("bet_won", false)):
            # 连胜播报: 连胜数+加成+里程碑赏金
            var _streak_note: String = ""
            var _streak_now: int = int(_duel_host_state.get("win_streak", 0))
            if _streak_now > 0:
                _streak_note = " %d连胜达成!" % _streak_now
                var _bonus_pct: int = int(_duel_host_state.get("streak_bonus_pct", 0))
                if _bonus_pct > 0:
                    _streak_note += "(连胜+王牌让赢利再涨%d%%)" % _bonus_pct
                var _milestone: int = int(_duel_host_state.get("streak_milestone", 0))
                if _milestone > 0:
                    _streak_note += " 场子另赏里程碑奖金%d金!" % _milestone
            return "血沙场落幕! 你的俘虏干翻了%s! %.1f倍奖金, %d金已入袋!%s" % [
                _champion_name,
                float(_duel_host_state.get("prize_rate", DUEL_HOST_CHAMPION_PRIZE_RATE)),
                _payout,
                _streak_note,
            ]
        # 复仇局播报: 输了下场报名费减半
        return "血沙场落幕! 你的俘虏倒在了%s刀下, %d金报名费归了场子。连胜清了零——下场报名费给你打对折, 捞回来!" % [_champion_name, _bet_amount]
    var _bet_name: String = "无"
    if _bet_index >= 0 and _bet_index < _fighters.size():
        _bet_name = str(_fighters[_bet_index].get("name", "奴隶"))
    if bool(_duel_host_state.get("bet_won", false)):
        return "血沙场落幕! 冠军: %s。你押中了%s(%.1f倍), %d金连本带利已入袋!" % [
            _champion_name,
            _bet_name,
            float(_duel_host_state.get("bet_odds", DUEL_HOST_PAYOUT_RATE)),
            _payout,
        ]
    return "血沙场落幕! 冠军: %s。你押的%s没能活到最后, %d金归了场子。" % [_champion_name, _bet_name, _bet_amount]


static func duel_host_payout() -> void:
    # 幂等防护: 只发一次
    if bool(_duel_host_state.get("paid", true)):
        return
    var _amount: int = int(_duel_host_state.get("payout_amount", 0))
    # 同归于尽: 退款(champion_index<0时payout_amount=退款额)
    if not bool(_duel_host_state.get("bet_valid", false)) \
    or int(_duel_host_state.get("champion_index", -2)) < 0:
        _duel_host_state["paid"] = true
        if _amount > 0:
            WSData.update_money(_amount, true)
            print("[DuelMod] 赔付落账(退款): +", _amount)
        return
    if not bool(_duel_host_state.get("bet_won", false)):
        _duel_host_state["paid"] = true
        return
    _duel_host_state["paid"] = true
    if _amount > 0:
        WSData.update_money(_amount, true)
        print("[DuelMod] 赔付落账(奖金): +", _amount)


# FIX-B: 奴隶王-对决入口 —— 以下 13 个函数是奴隶王对话(ModSlaveDuelHostDialogue)的依赖，
# 5.0 基底没有，从 6.0x 搬入。全部转发到 SlaveKingWagerUtils，本文件不持有状态
static func duel_host_king_wager_available() -> bool:
    # FIX-B: 奴隶王-duel_host_king_wager_available
    return _slave_king_utils().can_wager()


static func duel_host_king_can_afford_stake() -> bool:
    # FIX-B: 奴隶王-duel_host_king_can_afford_stake
    return _slave_king_utils().can_afford_stake()


static func duel_host_king_get_pitch_str() -> String:
    # FIX-B: 奴隶王-duel_host_king_get_pitch_str
    return _slave_king_utils().get_wager_pitch_str()


static func duel_host_king_get_stake_not_enough_str() -> String:
    # FIX-B: 奴隶王-duel_host_king_get_stake_not_enough_str
    return _slave_king_utils().get_stake_not_enough_str()


static func duel_host_king_get_stake_amount() -> int:
    # FIX-B: 奴隶王-duel_host_king_get_stake_amount
    return _slave_king_utils().WAGER_STAKE


static func duel_host_king_confirm_wager() -> void :
    # FIX-B: 奴隶王-duel_host_king_confirm_wager
    _slave_king_utils().confirm_wager()


static func collector_king_sale_available() -> bool:
    # FIX-B: 奴隶王-collector_king_sale_available
    return _slave_king_utils().collector_can_buy()


static func collector_king_sale_price_amount() -> int:
    # FIX-B: 奴隶王-collector_king_sale_price_amount
    return _slave_king_utils().get_sale_price_amount()


static func collector_buy_king() -> int:
    # FIX-B: 奴隶王-collector_buy_king
    return _slave_king_utils().sell_king_to_collector()


# FIX-B: 奴隶王-工具类加载器（延迟 load，避免静态类循环引用）
static func _slave_king_utils():
    return load("res://gd/util/SlaveKingWagerUtils.gd")


# ------------------------------------------------------------------ 经营支柱 M9: 税务官（村庄厅里的税率入口）

# 对话里要改哪座村庄的税率。打开对话前由 MWorldScene 记下来（对话数据本身不带位置参数）
static var _tax_officer_location_code: String = ""


# 打开税务官对话前记下是哪座村庄
static func tax_officer_prepare(_location_code: String) -> void :
    _tax_officer_location_code = _location_code


# 要改的村庄：优先用打开对话时记下的，取不到再退回玩家当前所在的据点
static func _tax_officer_get_location_code() -> String:
    if EconomyTaxUtils.is_player_village(_tax_officer_location_code):
        return _tax_officer_location_code
    var _current_location_code: String = GlobalTempData.get_current_location_code()
    if EconomyTaxUtils.is_player_village(_current_location_code):
        return _current_location_code
    return ""


# 每期（TeamConfig.WAGES_INTERVAL_DAYS 天）的税金 = 每日税金 × 天数
static func _tax_officer_tax_per_period(_location_data: Dictionary, _tax_ratio: float) -> int:
    return EconomyTaxUtils.get_income_daily_at_tax_ratio(_location_data, _tax_ratio) * TeamConfig.WAGES_INTERVAL_DAYS


# 幸福度预计每期变化（带正负号）
static func _tax_officer_happiness_per_period(_location_data: Dictionary, _tax_ratio: float) -> String:
    var _delta: int = roundi(EconomyTaxUtils.get_happiness_delta_per_period(
        _tax_ratio, EconomyTaxUtils.get_goods_ratio(_location_data)
    ))
    return ("+" if _delta > 0 else "") + str(_delta)


# 税务官开场：眼下这一档 + 另外两档各自的每期税金和幸福度预计变化
# 实测：原版对话框只装得下 3 行半，所以固定 3 行——眼下 1 行 + 另外两档各 1 行
static func tax_officer_get_state_text() -> String:
    var _location_code: String = _tax_officer_get_location_code()
    if StringUtils.is_empty(_location_code):
        return EconomyTextConstants.TAX_OFFICER_NO_VILLAGE

    var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
    var _current_ratio: float = EconomyTaxUtils.get_tax_ratio(_location_data)
    var _text: String = StringUtils.replace(
        EconomyTextConstants.TAX_OFFICER_STATE_HEAD, 
        [
            EconomyTaxUtils.get_tax_ratio_text(_current_ratio), 
            str(_tax_officer_tax_per_period(_location_data, _current_ratio)), 
            _tax_officer_happiness_per_period(_location_data, _current_ratio), 
        ]
    )
    var _tier_list: Array = EconomyTaxUtils.get_tax_tier_list()
    for _tier_index in range(_tier_list.size()):
        var _tier_ratio: float = float(_tier_list[_tier_index])
        if is_equal_approx(_tier_ratio, _current_ratio):
            continue
        _text += "\n" + StringUtils.replace(
            EconomyTextConstants.TAX_OFFICER_TIER_LINE, 
            [
                EconomyTaxUtils.get_tax_ratio_text(_tier_ratio), 
                str(_tax_officer_tax_per_period(_location_data, _tier_ratio)), 
                _tax_officer_happiness_per_period(_location_data, _tier_ratio), 
            ]
        )
    return _text


# 选完税率后回一句：现在是多少、每期税金多少、幸福度每期变化
static func tax_officer_get_changed_text() -> String:
    var _location_code: String = _tax_officer_get_location_code()
    if StringUtils.is_empty(_location_code):
        return EconomyTextConstants.TAX_OFFICER_NO_VILLAGE

    var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
    var _tax_ratio: float = EconomyTaxUtils.get_tax_ratio(_location_data)
    return StringUtils.replace(
        EconomyTextConstants.TAX_OFFICER_CHANGED, 
        [
            EconomyTaxUtils.get_tax_ratio_text(_tax_ratio), 
            str(EconomyTaxUtils.get_income_daily(_location_data) * TeamConfig.WAGES_INTERVAL_DAYS), 
            _tax_officer_happiness_per_period(_location_data, _tax_ratio), 
        ]
    )


static func tax_officer_set_tier_10() -> void :
    _tax_officer_set_tax_tier(0)


static func tax_officer_set_tier_20() -> void :
    _tax_officer_set_tax_tier(1)


static func tax_officer_set_tier_30() -> void :
    _tax_officer_set_tax_tier(2)


# 改税率：只改玩家自己的村庄，改不了就什么也不做
static func _tax_officer_set_tax_tier(_tier_index: int) -> void :
    var _location_code: String = _tax_officer_get_location_code()
    if StringUtils.is_empty(_location_code):
        return
    EconomyTaxUtils.set_tax_tier(_location_code, _tier_index)


# ================================================================ 批次2a: 临时雇佣兵（短雇）

# 上一次短雇的结果（"" / "ok" / 失败原因），给对话里的回话用
static var _econ_hire_last_result: String = ""

# 上一次买断的结果，给对话里的回话用
static var _econ_hire_last_buyout_ok: bool = false
static var _econ_hire_last_buyout_count: int = 0


# 当前在说话的这路野生雇佣兵的信息（DialogueInterface 在搭话时把 npc_info 并进 b 方对话信息）
static func _econ_hire_npc_info() -> Dictionary:
    var _info = GlobalTempData.b_team_dialogue_info
    if not (_info is Dictionary):
        return {}
    if StringUtils.is_empty(str(_info.get("npc_uid", ""))):
        return {}
    return _info


# 这路人马的兵种、人数；拿不到时返回空字典
static func _econ_hire_offer() -> Dictionary:
    var _info: Dictionary = _econ_hire_npc_info()
    if _info.is_empty():
        return {}
    var _soldier_uid: String = str(_info.get("npc_uid", ""))
    var _count: int = int(_info.get("soldier_count", 0))
    if _count <= 0:
        return {}
    return EconomyHireUtils.tavern_offer(_soldier_uid, _count)


# 定钱（选项名上要写，拿不到时给 0）
static func econ_hire_get_deposit() -> int:
    return int(_econ_hire_offer().get("deposit_total", 0))


# 开场台词：几个人、买断多少、短雇怎么付、装备归谁
static func econ_hire_get_meet_text(_address: String = "大人") -> String:
    var _offer: Dictionary = _econ_hire_offer()
    if _offer.is_empty():
        return EconomyTextConstants.HIRE_MEET_FALLBACK
    var _info: Dictionary = _econ_hire_npc_info()
    if _offer.has("contract_version"):
        return "%s，我们有%d名%s。买断%d德里，人归您。\n短雇%d天，定钱%d，每20天%d，满员合计%d德里。\n按天计费，随军饷结算。到期带走装备和等级。" % [
            _address, int(_offer.count), _info.get("leader_name", ""), _offer.buyout_total,
            _offer.days, _offer.deposit_total, _offer.rent_per_period, _offer.total_cost]
    return StringUtils.replace(
        EconomyTextConstants.HIRE_MEET_TEXT, 
        [
            int(_offer.get("count", 0)), 
            str(_info.get("leader_name", "")), 
            int(_offer.get("buyout_total", 0)), 
            int(_offer.get("deposit_total", 0)), 
            int(_offer.get("rent_per_period", 0)), 
            int(_offer.get("days", 0)), 
            _address, 
        ]
    )


# 选了「短雇」：真签约（扣定钱、进队伍、合同入库），成功时这路人马离开酒馆
static func econ_hire_do_short_hire() -> void :
    _econ_hire_last_result = ""
    var _info: Dictionary = _econ_hire_npc_info()
    if _info.is_empty():
        _econ_hire_last_result = EconomyHireConstants.REASON_EMPTY
        return

    var _soldier_uid: String = str(_info.get("npc_uid", ""))
    var _count: int = int(_info.get("soldier_count", 0))
    var _result: Dictionary = EconomyHireUtils.sign_at_tavern(_soldier_uid, _count)
    if not bool(_result.get("ok", false)):
        _econ_hire_last_result = str(_result.get("reason", ""))
        if _econ_hire_last_result == EconomyHireConstants.REASON_NO_MONEY:
            GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.INSUFFICIENT_FUNDS)
        return

    # 签了短雇，这路人马离场（和买断一样，不留在酒馆里）
    WSLocationData.remove_npc_info(_info)
    _econ_hire_last_result = "ok"


# 短雇选完以后那句回话（成功/失败都走这里）
static func econ_hire_get_short_hire_result_text() -> String:
    match _econ_hire_last_result:
        "ok":
            var _offer: Dictionary = _econ_hire_offer()
            return StringUtils.replace(
                EconomyTextConstants.HIRE_SHORT_OK, 
                [
                    int(_offer.get("count", 0)), 
                    int(_offer.get("deposit_total", 0)), 
                    int(_offer.get("rent_per_period", 0)), 
                    int(_offer.get("days", 0)), 
                ]
            )
        EconomyHireConstants.REASON_NO_MONEY:
            return EconomyTextConstants.HIRE_SHORT_NO_MONEY
        EconomyHireConstants.REASON_TROOP_LIMIT:
            return EconomyTextConstants.HIRE_SHORT_NO_TROOP
        _:
            return EconomyTextConstants.HIRE_SHORT_FAIL


# ------------------------------------------------------------------ 佣兵队长（到期前 10 天）

# 队长开场：还剩几天、续约后每期租金、按现等级买断要多少
static func econ_hire_get_captain_text(_contract_id: String) -> String:
    var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
    if _contract.is_empty():
        return EconomyTextConstants.HIRE_SHORT_FAIL
    if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
        var _conv_due: int = int(EconomyStage4MercenaryUtils.preview_v2_convert_to_regular(_contract_id).get("total_due_now", 0))
        var _prefix: String = ""
        if EconomyMarketBgUtils.has_active_state():
            var _cont: Dictionary = EconomyStage4MercenaryUtils.evaluate_captain_continuation(
                WSData.economy_data[EconomyMarketBgConstants.DATA_KEY], _contract_id
            )
            var _dlines: Array = _cont.get("dialogue_lines", [])
            if not _dlines.is_empty():
                _prefix = "\n".join(_dlines) + "\n"
        return _prefix + StringUtils.replace(
            EconomyTextConstants.HIRE_CAPTAIN_TEXT,
            [
                maxi(EconomyHireUtils.get_days_left(_contract), 0),
                EconomyHireUtils.get_renew_rent_per_period(_contract),
                _conv_due,
            ]
        )
    return StringUtils.replace(
        EconomyTextConstants.HIRE_CAPTAIN_TEXT, 
        [
            maxi(EconomyHireUtils.get_days_left(_contract), 0), 
            EconomyHireUtils.get_renew_rent_per_period(_contract), 
            EconomyHireUtils.get_buyout_price_now(_contract_id), 
        ]
    )


# 选「放人」：人走，合同作废
static func econ_hire_captain_dismiss(_contract_id: String) -> void :
    EconomyHireUtils.dismiss(_contract_id)


# 选「续 20 天」：租金加两成、租期加一期，都写进合同（hire() 里改价）
static func econ_hire_captain_renew(_contract_id: String) -> void :
    EconomyHireUtils.hire("", 0, _contract_id)


# 续约以后的回话：新的每期租金
static func econ_hire_get_captain_renew_text(_contract_id: String) -> String:
    var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
    if _contract.is_empty():
        return EconomyTextConstants.HIRE_SHORT_FAIL
    return StringUtils.replace(
        EconomyTextConstants.HIRE_CAPTAIN_RENEWED, 
        [EconomyHireUtils.get_contract_cost_per_period(_contract)]
    )


# 选「买断」：按现等级重算的价钱付掉，人留下
static func econ_hire_captain_buyout(_contract_id: String) -> void :
    var _result: Dictionary = EconomyHireUtils.buyout(_contract_id)
    _econ_hire_last_buyout_count = int(_result.get("converted", _result.get("count", 0)))
    _econ_hire_last_buyout_ok = bool(_result.get("ok", false))
    if _econ_hire_last_buyout_ok:
        return
    if str(_result.get("reason", "")) == EconomyHireConstants.REASON_NO_MONEY:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.INSUFFICIENT_FUNDS)
    # 没买成时把提醒标记清掉，下次进据点还能再问一次
    EconomyHireUtils.clear_captain_talked(_contract_id)


# 买断以后的回话
static func econ_hire_get_captain_buyout_text(_contract_id: String) -> String:
    if _econ_hire_last_buyout_ok:
        return StringUtils.replace(
            EconomyTextConstants.HIRE_CAPTAIN_BUYOUT_DONE, 
            ["", _econ_hire_last_buyout_count]
        )
    return EconomyTextConstants.HIRE_CAPTAIN_BUYOUT_NO_MONEY



# === 批次3b 新增 ===
# 商队寄售的对话入口：这里只做转发，逻辑全在 EconomyConsignUtils（对话分发只认本类，
# 所以必须留这几个薄壳）。签名和 MerchantConvoyDialogue 里的 func_name 一一对应。

static func can_consign_from_dialogue() -> bool:
    return EconomyConsignUtils.can_consign_from_dialogue()


static func consign_option_text() -> String:
    return EconomyConsignUtils.get_option_text()


static func consign_from_dialogue() -> void :
    EconomyConsignUtils.consign_from_dialogue()


static func consign_result_text() -> String:
    return EconomyConsignUtils.get_result_text()


# === 批次3a1b 新增 ===
# 三个情报来源里，商队和村民的对话钩子（老板娘那 6 个函数在文件前面「酒馆物价情报」一节）。
# 情报册只认 EconomyIntelUtils；这里只挑货、挑城、拼回话，钱和计时都不碰。
#   - 商队：免费说来源城那边的精确价（来源城的价 ÷ 原价 >= 1 就说卖价，否则说买价）
#   - 村民：免费，只说贵 / 平 / 贱，没有数字，也不把城标成已知


# 背包里的商品（只算 GoodsUtils.is_commodity() 为真的，装备不算），每种只出现一次
static func _econ_intel_bag_commodity_uid_list() -> Array:
    var _result: Array = []
    for _bag_json in WSData.get_player_goods():
        if not (_bag_json is Dictionary):
            continue
        var _item = _bag_json.get("item")
        if not (_item is Dictionary):
            continue
        var _goods_uid: String = str(_item.get("uid", ""))
        if StringUtils.is_empty(_goods_uid) or _result.has(_goods_uid):
            continue
        # R3-FIX4: 功能道具（遗忘之水这类）不进行情推荐：它不在任何货架上，比例恒为 1.0
        if EconomyIntelConstants.INTEL_EXCLUDED_GOODS_UID_LIST.has(_goods_uid):
            continue
        # 装备不算；原价 <= 0 的货（比如发霉的食物）也不算：它的买卖价都是 0，问了只会得到「0 德里」
        if not GoodsUtils.is_commodity(_goods_uid) or EconomyPriceUtils.get_goods_base_price(_goods_uid) <= 0:
            continue
        if _econ_intel_bag_count(_goods_uid) <= 0:
            continue
        _result.append(_goods_uid)
    return _result


# 背包里这种货有几件（同名货分好几格时都算上）
static func _econ_intel_bag_count(_goods_uid: String) -> int:
    var _count: int = 0
    for _bag_json in WSData.get_player_goods():
        if not (_bag_json is Dictionary):
            continue
        var _item = _bag_json.get("item")
        if not (_item is Dictionary):
            continue
        if str(_item.get("uid", "")) != _goods_uid:
            continue
        _count += int(_bag_json.get("count", 0))
    return _count


# 在「背包商品 × 别的据点」里挑差价最大的那条。
# _is_buy 为真：挑买得最便宜的城（价是买入价）；否则挑卖得最贵的城（价是收购价）。
# 返回 {location_code, commodity_uid, price, diff_ratio}；挑不出来时返回空字典。
static func _econ_intel_pick_best_location(_current_code: String, _is_buy: bool) -> Dictionary:
    var _price_key: String = "buy_price" if _is_buy else "sell_price"
    var _best_tip: Dictionary = {}
    var _best_diff: float = 0.0

    for _goods_uid: String in _econ_intel_bag_commodity_uid_list():
        var _location_list: Array = []
        if _is_buy:
            _location_list = EconomyPriceUtils.get_best_buy_location_list(_current_code, _goods_uid, 1)
        else:
            _location_list = EconomyPriceUtils.get_best_sell_location_list(_current_code, _goods_uid, 1)

        for _item in _location_list:
            if not (_item is Dictionary):
                continue
            var _diff: float = float(_item.get("diff_ratio", 0.0))
            if not _best_tip.is_empty() and _diff <= _best_diff:
                continue
            _best_diff = _diff
            _best_tip = {
                "location_code": str(_item.get("location_code", "")),
                "commodity_uid": _goods_uid,
                "price": int(_item.get(_price_key, 0)),
                "diff_ratio": _diff,
            }

    return _best_tip


# 记一条打听来的行情：写进情报册、把城标成已知、把这笔情报费记进账本。
# 同城同货同 kind 会被 add_intel() 覆盖，所以反复问不会堆条目。
static func _econ_intel_save_tip(_tip: Dictionary, _kind: String, _fee: int) -> void:
    var _location_code: String = str(_tip.get("location_code", ""))
    if StringUtils.is_empty(_location_code):
        return

    var _source: String = str(_tip.get("source", EconomyIntelUtils.SOURCE_TAVERN))
    var _net_fee: int = _fee
    if _fee > 0 and _source == EconomyIntelUtils.SOURCE_TAVERN:
        var _here: String = GlobalTempData.get_current_location_code()
        var _mult: float = EconomyTrade2Utils.get_intel_fee_multiplier(_here)
        if _mult < 1.0:
            _net_fee = maxi(1, int(round(float(_fee) * _mult)))
            var _discount: int = _fee - _net_fee
            if _discount > 0:
                WSData.update_money(_discount, false)
                GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.TRADE2_INTEL_DISCOUNT, [_discount])
        elif _mult > 1.0:
            var _target_fee: int = int(round(float(_fee) * _mult))
            var _extra: int = mini(maxi(_target_fee - _fee, 0), WSData.get_player_money())
            if _extra > 0 and WSData.update_money(-_extra, false):
                _net_fee = _fee + _extra
                GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.TRADE2_INTEL_SURCHARGE, [_extra])

    EconomyIntelUtils.add_intel({
        "kind": _kind,
        "location_code": _location_code,
        "commodity_uid": str(_tip.get("commodity_uid", "")),
        "price": int(_tip.get("price", 0)),
        "hint": str(_tip.get("hint", "")),
        "day": int(WSData.system_counter),
        "source": _source,
        "fee": _net_fee,
    })
    EconomyIntelUtils.mark_market_known(_location_code)
    if _net_fee > 0:
        EconomyUtils.record_spend(_net_fee, EconomyConstants.CATEGORY_OTHER_SPEND)


# ------------------------------------------------------------------ 第四轮：每队当天锁定一条说法
#
# 「打听行情」拆成「直接打听 / 付费打听」两个选项，村民和商队共用这一套状态：
#   WSData.economy_data["intel_ask"][队伍 uid] = {
#       kind, day, goods_uid, location_code, is_local,
#       real_ratio, real_hint, real_is_sell, real_price,
#       fake_ratio, fake_hint, fake_is_sell, fake_price,
#       is_wrong, paid, fee,
#   }
# 物品和说法当天不再变，跨天（WSData.system_counter 的天数变了）重新抽。
# 队伍 uid 从当前对话的队伍信息里取（DialogueInterface 搭话时把 MWTeam.get_dialogue_info()
# 并进 b 方对话信息，uid 就是那支队伍的 json.uid）；取不到就不显示这两个选项。


# 当前对话队伍的 uid。取不到返回空串（调用方据此不显示选项，不拿村代码凑数）
static func _econ_intel_ask_team_uid() -> String:
    var _info = GlobalTempData.b_team_dialogue_info
    if not (_info is Dictionary):
        return ""
    return str(_info.get("uid", ""))


# intel_ask 这一层（老存档没有这个键，读写前先补上）
static func _econ_intel_ask_map() -> Dictionary:
    if not (WSData.economy_data is Dictionary):
        WSData.economy_data = {}
    if not (WSData.economy_data.get("intel_ask") is Dictionary):
        WSData.economy_data["intel_ask"] = {}
    return WSData.economy_data["intel_ask"]


# 比例 → 贵 / 平 / 贱。村货架上的货用村民门槛（便宜一成也算贱），城的货用共用门槛
static func _econ_intel_ask_dir_hint(_is_local: bool, _ratio: float) -> String:
    if _is_local:
        return _econ_intel_villager_dir_hint(_ratio)
    return _econ_intel_dir_hint(_ratio)


# 取这支队伍今天的说法；没有 / 跨天了就现抽一个并锁住。抽不出来（没候选）返回空字典
static func _econ_intel_ask_state(_kind: String, goods: String = "") -> Dictionary:
    var _team_uid: String = _econ_intel_ask_team_uid()
    if StringUtils.is_empty(_team_uid):
        return {}
    var _today: int = int(WSData.system_counter)
    var sightings = _sightings()
    if sightings is Dictionary:
        # 核实费属于这次见闻。跨日或读档重复询问不重新抽价、扣费。
        if goods.is_empty():
            var candidates := market_candidates(_kind)
            if candidates.is_empty():
                return {}
            goods = candidates[0].uid
        if not sightings.has(goods):
            return {}
        var seen: Dictionary = sightings[goods]
        if seen.get("answer") is Dictionary and seen.answer.get("kind") == _kind:
            return seen.answer
        var answer := _econ_intel_ask_build(_kind, _today, goods)
        if not answer.is_empty():
            answer.observed_day = seen.observed_day
            answer.voice = randi_range(0, 2)
            seen.answer = answer
        return answer
    # 旧存档按队伍缓存。相同商品沿用旧报价，其余商品各自保留核实状态。
    var _map: Dictionary = _econ_intel_ask_map()
    var key := _team_uid if goods.is_empty() else _team_uid + "|" + goods
    var _old = _map.get(key, _map.get(_team_uid))
    if (_old is Dictionary) and (goods.is_empty() or _old.get("goods_uid") == goods) and str(_old.get("kind", "")) == _kind \
            and int(_old.get("day", -1)) == _today \
            and not StringUtils.is_empty(str(_old.get("goods_uid", ""))):
        return _old
    var _state: Dictionary = _econ_intel_ask_build(_kind, _today, goods)
    if _state.is_empty():
        return {}
    # 当天的说法只今天有用：顺手把前几天的旧记录清掉，存档里不会越攒越多
    for _uid in _map.keys():
        var _entry = _map[_uid]
        if not (_entry is Dictionary) or int(_entry.get("day", -1)) != _today:
            _map.erase(_uid)
    _state["voice"] = 0 if goods.is_empty() else randi_range(0, 2)
    _map[key] = _state
    return _state


# 现抽一条说法：物品随机，真 / 假两套说法一起定下来，当天不再变
static func _econ_intel_ask_build(_kind: String, _today: int, goods: String = "") -> Dictionary:
    if _kind == EconomyIntelConstants.ASK_KIND_VILLAGER:
        return _econ_intel_ask_build_villager(_today, goods)
    if _kind == EconomyIntelConstants.ASK_KIND_CONVOY:
        return _econ_intel_ask_build_convoy(_today, goods)
    return {}


static func _econ_intel_ask_build_villager(_today: int, goods: String = "") -> Dictionary:
    var _village_code: String = _econ_intel_villager_village_code()
    if StringUtils.is_empty(_village_code):
        return {}
    # 村名解析不出来就不给说法（免得先收钱再听兜底话）
    if not LocationUtils.has_resolved_location_name(_village_code):
        return {}
    var _candidates: Array = _econ_intel_villager_candidate_list(_village_code) if goods.is_empty() else market_candidates("villager")
    if not goods.is_empty():
        _candidates = _candidates.filter(func(item): return item.uid == goods)
    if _candidates.is_empty():
        return {}
    var _pick: Dictionary = _candidates[randi() % _candidates.size()]
    var _goods_uid: String = str(_pick.get("uid", ""))
    var _location_code: String = str(_pick.get("code", ""))
    if StringUtils.is_empty(_goods_uid) or StringUtils.is_empty(_location_code):
        return {}
    var _is_local: bool = _location_code == _village_code
    if not _is_local and not LocationUtils.has_resolved_location_name(_location_code):
        return {}
    var _real_ratio: float = _pick.ratio if _pick.has("ratio") else EconomyPriceUtils.get_location_price_ratio(_location_code, _goods_uid)
    var _real_hint: String = _econ_intel_ask_dir_hint(_is_local, _real_ratio)
    # 报假价：真实比例乘 0.7~1.3，再按这个假比例判方向。
    # 村民只说方向不说数字：假比例要是碰巧和真比例落在同一个字上，玩家就碰不到假话，
    # 所以同字就重抽；8 次还同字就直接给一个不同的方向
    var _fake_ratio: float = _real_ratio * randf_range(
        EconomyIntelConstants.FAKE_PRICE_MIN_RATIO, EconomyIntelConstants.FAKE_PRICE_MAX_RATIO
    )
    var _fake_hint: String = _econ_intel_ask_dir_hint(_is_local, _fake_ratio)
    for _try in range(8):
        if _fake_hint != _real_hint:
            break
        _fake_ratio = _real_ratio * randf_range(
            EconomyIntelConstants.FAKE_PRICE_MIN_RATIO, EconomyIntelConstants.FAKE_PRICE_MAX_RATIO
        )
        _fake_hint = _econ_intel_ask_dir_hint(_is_local, _fake_ratio)
    if _fake_hint == _real_hint:
        if _real_hint == EconomyIntelConstants.HINT_FLAT:
            _fake_ratio = 1.3
        else:
            _fake_ratio = 1.0
        _fake_hint = _econ_intel_ask_dir_hint(_is_local, _fake_ratio)
    return {
        "kind": EconomyIntelConstants.ASK_KIND_VILLAGER,
        "day": _today,
        "goods_uid": _goods_uid,
        "location_code": _location_code,
        "is_local": _is_local,
        "real_ratio": _real_ratio,
        "real_hint": _real_hint,
        "fake_ratio": _fake_ratio,
        "fake_hint": _fake_hint,
        "is_wrong": randf() < EconomyIntelConstants.DIRECT_WRONG_RATIO,
        "paid": false,
        "fee": 0,
    }

static func _econ_intel_ask_build_convoy(_today: int, goods: String = "") -> Dictionary:
    var _origin_code: String = _econ_intel_convoy_origin_code()
    if StringUtils.is_empty(_origin_code) or not EconomyPriceUtils.has_grocery(_origin_code):
        return {}
    # 城名解析不出来就不给说法（免得先收钱再听兜底话）
    if not LocationUtils.has_resolved_location_name(_origin_code):
        return {}
    var _candidates: Array = _econ_intel_convoy_candidate_list(_origin_code) if goods.is_empty() else market_candidates("convoy")
    if not goods.is_empty():
        _candidates = _candidates.filter(func(item): return item.uid == goods)
    if _candidates.is_empty():
        return {}
    var _pick: Dictionary = _candidates[randi() % _candidates.size()]
    var _goods_uid: String = str(_pick.get("uid", ""))
    if StringUtils.is_empty(_goods_uid):
        return {}
    # 真说法：比例高过 1.0 说卖价，否则说买价（和第三轮同一个判法）
    _origin_code = _pick.code
    var _real_is_sell: bool = (_pick.ratio if _pick.has("ratio") else EconomyPriceUtils.get_location_price_ratio(_origin_code, _goods_uid)) > 1.0
    var _real_price: int = _seen_price(_pick, _real_is_sell)
    # 假说法：买 / 卖方向随机编（不按真实方向），价再乘 0.7~1.3
    var _fake_is_sell: bool = (randi() % 2) == 0
    var _fake_price: int = int(round(
        float(_seen_price(_pick, _fake_is_sell))
        * randf_range(
            EconomyIntelConstants.FAKE_PRICE_MIN_RATIO, EconomyIntelConstants.FAKE_PRICE_MAX_RATIO
        )
    ))
    return {
        "kind": EconomyIntelConstants.ASK_KIND_CONVOY,
        "day": _today,
        "goods_uid": _goods_uid,
        "location_code": _origin_code,
        "real_is_sell": _real_is_sell,
        "real_price": _real_price,
        "fake_is_sell": _fake_is_sell,
        "fake_price": _fake_price,
        "is_wrong": randf() < EconomyIntelConstants.DIRECT_WRONG_RATIO,
        "paid": false,
        "fee": 0,
    }


# 这次该说真话吗：付过钱就一定真；没付过钱看这条说法是不是编的
static func _econ_intel_ask_use_real(_state: Dictionary) -> bool:
    return bool(_state.get("paid", false)) or not bool(_state.get("is_wrong", false))


# 付费打听第一步的台词：报金额 / 已经付过 / 钱不够。同时把这次要收的钱记进状态
static func _econ_intel_ask_fee_text(_kind: String, goods: String = "") -> String:
    var _state: Dictionary = _econ_intel_ask_state(_kind, goods)
    if _state.is_empty():
        return _econ_intel_ask_no_tip_text(_kind)
    if bool(_state.get("paid", false)):
        return EconomyIntelConstants.MSG_ASK_ALREADY_PAID
    if int(_state.get("fee", 0)) > 0:
        var quoted := int(_state.fee)
        return (EconomyIntelConstants.MSG_ASK_FEE if WSData.get_player_money() >= quoted else EconomyIntelConstants.MSG_ASK_NO_MONEY).format([quoted])
    var _fee: int = randi_range(EconomyIntelConstants.PAID_FEE_MIN, EconomyIntelConstants.PAID_FEE_MAX)
    var _near_city: String = EconomyTrade2Utils.find_nearest_city_code()
    var _mult: float = EconomyTrade2Utils.get_intel_fee_multiplier(_near_city)
    if not is_equal_approx(_mult, 1.0):
        _fee = maxi(1, int(round(float(_fee) * _mult)))
    _state["fee"] = _fee
    if WSData.get_player_money() < _fee:
        return EconomyIntelConstants.MSG_ASK_NO_MONEY.format([_fee])
    return EconomyIntelConstants.MSG_ASK_FEE.format([_fee])


# 付费打听的扣钱：挂在对方谢过心意、说出钱数那一句的 custom_func 上（台词先出、钱后扣）。
# 已经付过、钱不够、状态是空，都不扣钱
static func _econ_intel_ask_pay(_kind: String, goods: String = "") -> void:
    var _state: Dictionary = _econ_intel_ask_state(_kind, goods)
    if _state.is_empty():
        return
    if bool(_state.get("paid", false)):
        return
    var _fee: int = int(_state.get("fee", 0))
    if _fee <= 0:
        return
    if WSData.get_player_money() < _fee:
        return
    if not WSData.update_money(-_fee):
        return
    # 记账类别沿用老板娘的情报费
    EconomyUtils.record_spend(_fee, EconomyConstants.CATEGORY_OTHER_SPEND)
    _state["paid"] = true


static func _econ_intel_ask_no_tip_text(_kind: String) -> String:
    if _kind == EconomyIntelConstants.ASK_KIND_VILLAGER:
        return EconomyIntelConstants.MSG_VILLAGER_NO_TIP
    return EconomyIntelConstants.MSG_CONVOY_NO_TIP


# 付费打听第二步：没付过钱只说一句等凑钱，付过钱给正确版本
static func _econ_intel_ask_paid_text(_kind: String, goods: String = "") -> String:
    var _state: Dictionary = _econ_intel_ask_state(_kind, goods)
    if _state.is_empty():
        return _econ_intel_ask_no_tip_text(_kind)
    if not bool(_state.get("paid", false)):
        return EconomyIntelConstants.MSG_ASK_NO_MONEY_WAIT
    if _kind == EconomyIntelConstants.ASK_KIND_VILLAGER:
        return _econ_intel_ask_villager_text(_state)
    return _econ_intel_ask_convoy_text(_state)


# ------------------------------------------------------------------ 商队（直接打听免费 / 付费打听正确）

# 这支商队从哪来（DialogueInterface 搭话时把队伍信息并进 b 方对话信息）
static func _econ_intel_convoy_origin_code() -> String:
    var _info = GlobalTempData.b_team_dialogue_info
    if not (_info is Dictionary):
        return ""
    return str(_info.get("origin_location_code", ""))


# 商队有来源、队伍编号和可问的货物才开放打听。
# 打听菜单也提供当地货架上玩家尚未携带的商品。
static func can_ask_convoy_market() -> bool:
    if StringUtils.is_empty(_econ_intel_ask_team_uid()):
        return false
    var _origin_code: String = _econ_intel_convoy_origin_code()
    if StringUtils.is_empty(_origin_code):
        return false
    if not EconomyPriceUtils.has_grocery(_origin_code):
        return false
    return not market_candidates("convoy").is_empty()


# 商队当天的候选货：来源城货架上真有、玩家背包里也有的货（第四轮起从里面随机抽一个）
static func _econ_intel_convoy_candidate_list(_origin_code: String) -> Array:
    var _result: Array = []
    for _goods_uid: String in _econ_intel_goods_on_shelf_list(_origin_code, _econ_intel_bag_commodity_uid_list()):
        _result.append({"uid": _goods_uid, "code": _origin_code})
    return _result


# 来源城那边这种货「卖一件 / 买一件」是多少德里（公式没动，还是 EconomyPriceUtils 那三个）
static func _econ_intel_convoy_unit_price(_origin_code: String, _goods_uid: String, _is_sell: bool) -> int:
    if _is_sell:
        # 卖一件：和杂货铺左边列表一样多算一件货进货架
        return EconomyPriceUtils.get_sell_unit_price(
            _goods_uid, EconomyPriceUtils.get_location_price_ratio(_origin_code, _goods_uid, 1)
        )
    return EconomyPriceUtils.get_buy_unit_price(
        _goods_uid, EconomyPriceUtils.get_location_price_ratio(_origin_code, _goods_uid)
    )


# 商队「直接打听」：免费，40% 是编的
static func convoy_market_direct_text(goods: String = "") -> String:
    return _econ_intel_ask_convoy_text(_econ_intel_ask_state(EconomyIntelConstants.ASK_KIND_CONVOY, goods))


# 商队「付费打听」第一步：先报这次要多少钱（钱在这一步之后才扣）
static func convoy_market_paid_fee_text(goods: String = "") -> String:
    return _econ_intel_ask_fee_text(EconomyIntelConstants.ASK_KIND_CONVOY, goods)


# 商队「付费打听」第二步：付过钱就给正确版本
static func convoy_market_paid_text(goods: String = "") -> String:
    return _econ_intel_ask_paid_text(EconomyIntelConstants.ASK_KIND_CONVOY, goods)


# 付费打听的扣钱（挂在对方说出钱数那一句的 custom_func 上）
static func convoy_market_paid_pay(goods: String = "") -> void :
    _econ_intel_ask_pay(EconomyIntelConstants.ASK_KIND_CONVOY, goods)


# 商队把当天那条说法说出来：付过钱或本来没错就说真的，否则说编的那套
static func _econ_intel_ask_convoy_text(_state: Dictionary) -> String:
    if _state.is_empty():
        return EconomyIntelConstants.MSG_CONVOY_NO_TIP
    var _use_real: bool = _econ_intel_ask_use_real(_state)
    var _is_sell: bool = bool(_state.get("real_is_sell" if _use_real else "fake_is_sell", false))
    var _price: int = int(_state.get("real_price" if _use_real else "fake_price", 0))
    var _location_code: String = str(_state.get("location_code", ""))
    var _goods_uid: String = str(_state.get("goods_uid", ""))
    if StringUtils.is_empty(_location_code) or StringUtils.is_empty(_goods_uid):
        return EconomyIntelConstants.MSG_CONVOY_NO_TIP
    # 玩家问到的每一句都照原样记进情报册（编的也记），不然翻情报册就能看出哪句是假的
    var _fee: int = 0
    if bool(_state.get("paid", false)):
        _fee = int(_state.get("fee", 0))
    _econ_intel_save_convoy_intel(_location_code, _goods_uid, _price, _is_sell, _fee, int(_state.get("observed_day", WSData.system_counter)))
    var _text: String = EconomyIntelConstants.MSG_CONVOY_BUY
    if _is_sell:
        _text = EconomyIntelConstants.MSG_CONVOY_SELL
    match int(_state.get("voice", 0)):
        1:
            _text = "在{0}，{1}一件能卖 {2} 德里。" if _is_sell else "在{0}进{1}，一件要 {2} 德里。"
        2:
            _text = "上回卸货，{0}的商贩开价 {2} 德里收{1}。" if _is_sell else "想补{1}？{0}的铺子标价 {2} 德里。"
    return _seen_prefix(_state) + _text.format([
        LocationUtils.get_location_name_by_location_code(_location_code),
        EconomyPriceUtils.get_goods_name(_goods_uid),
        _price,
    ])


# 记一条商队说的行情进情报册（真话假话都记）。
# 问商队不再把城标成已知：城头价牌挂的是真价，标了就能拿价牌去对真假。
# 钱已经在 _econ_intel_ask_pay() 里扣过、记过账了，这里只记条目不重复记账
static func _econ_intel_save_convoy_intel(
    _location_code: String, _goods_uid: String, _price: int, _is_sell: bool, _fee: int, observed_day: int
) -> void :
    EconomyIntelUtils.add_intel({
        "kind": EconomyIntelUtils.KIND_SELL if _is_sell else EconomyIntelUtils.KIND_BUY,
        "location_code": _location_code,
        "commodity_uid": _goods_uid,
        "price": _price,
        "hint": "",
        "day": observed_day,
        "source": EconomyIntelUtils.SOURCE_CONVOY,
        "fee": _fee,
    })

# ------------------------------------------------------------------ 村民（免费，只说方向）

# 村民所属的城：村庄节点上挂着的 master_location_name
# （和 EconomyDistressUtils._get_village_owner_code() 一样的取法）
static func _econ_intel_village_owner_code(_village_code: String) -> String:
    var _node = GlobalLocationData.get_location_node(_village_code)
    if _node != null and is_instance_valid(_node) and _node is MWLocationVillage:
        return str(_node.master_location_name)
    return ""


# 这支村民队伍从哪个村来
static func _econ_intel_villager_village_code() -> String:
    var _info = GlobalTempData.b_team_dialogue_info
    if not (_info is Dictionary):
        return ""
    return str(_info.get("origin_location_code", ""))


# 村民有所属城和可问的货物才开放打听。
# 本村和附近城市都没有可询问的商品时不扣钱。
static func can_ask_villager_market() -> bool:
    if StringUtils.is_empty(_econ_intel_ask_team_uid()):
        return false
    var _village_code: String = _econ_intel_villager_village_code()
    if StringUtils.is_empty(_econ_intel_village_owner_code(_village_code)):
        return false
    return not market_candidates("villager").is_empty()


# 比例对应的方向：高过 DIR_HIGH_RATIO 说「贵」，低过 DIR_LOW_RATIO 说「贱」，中间说「平」
static func _econ_intel_dir_hint(_ratio: float) -> String:
    if _ratio >= EconomyIntelConstants.DIR_HIGH_RATIO:
        return EconomyIntelConstants.HINT_HIGH
    if _ratio <= EconomyIntelConstants.DIR_LOW_RATIO:
        return EconomyIntelConstants.HINT_LOW
    return EconomyIntelConstants.HINT_FLAT

# R3-FIX7: 村民看比例说方向。先用共用门槛（贵 / 贱）；落在中间那一段时，
# 再看村民自己的便宜门槛（≤ VILLAGER_CHEAP_RATIO 也算便宜，说「贱」）。
# 老板娘 / 商队不调这个，仍用 _econ_intel_dir_hint。
static func _econ_intel_villager_dir_hint(_ratio: float) -> String:
    var _hint: String = _econ_intel_dir_hint(_ratio)
    if _hint == EconomyIntelConstants.HINT_FLAT \
            and _ratio <= EconomyIntelConstants.VILLAGER_CHEAP_RATIO:
        return EconomyIntelConstants.HINT_LOW
    return _hint

# 村民当天的候选货：本村货架货 ∪ 附近有杂货铺的城货架货，都要求玩家背包里有。
# 同一种货两边都有时只留本村那条（说「我们村…」更自然）。
static func _econ_intel_villager_candidate_list(_village_code: String) -> Array:
    var _result: Array = []
    var _seen: Array = []
    var _bag_list: Array = _econ_intel_bag_commodity_uid_list()
    # 村名解析不出来（空或「未知地点」）时不说地名，免得念出「我们未知地点…」
    if LocationUtils.has_resolved_location_name(_village_code):
        for _goods_uid: String in _econ_intel_goods_on_shelf_list(_village_code, _bag_list):
            _result.append({"uid": _goods_uid, "code": _village_code})
            _seen.append(_goods_uid)
    # 附近有杂货铺的城（城堡没杂货铺，不会出现在这里），沿用第三轮的地点解析
    var _city_code: String = _econ_intel_nearest_grocery_city(_village_code, _bag_list)
    if StringUtils.is_empty(_city_code) or not LocationUtils.has_resolved_location_name(_city_code):
        return _result
    for _goods_uid: String in _econ_intel_goods_on_shelf_list(_city_code, _bag_list):
        if _seen.has(_goods_uid):
            continue
        _result.append({"uid": _goods_uid, "code": _city_code})
    return _result


# 村民「直接打听」：免费，40% 是编的（比例乘 0.7~1.3 再判方向）
static func villager_market_direct_text(goods: String = "") -> String:
    return _econ_intel_ask_villager_text(_econ_intel_ask_state(EconomyIntelConstants.ASK_KIND_VILLAGER, goods))


# 村民「付费打听」第一步：先报这次要多少钱（钱在这一步之后才扣）
static func villager_market_paid_fee_text(goods: String = "") -> String:
    return _econ_intel_ask_fee_text(EconomyIntelConstants.ASK_KIND_VILLAGER, goods)


# 村民「付费打听」第二步：付过钱就给正确版本
static func villager_market_paid_text(goods: String = "") -> String:
    return _econ_intel_ask_paid_text(EconomyIntelConstants.ASK_KIND_VILLAGER, goods)


# 付费打听的扣钱（挂在对方说出钱数那一句的 custom_func 上）
static func villager_market_paid_pay(goods: String = "") -> void :
    _econ_intel_ask_pay(EconomyIntelConstants.ASK_KIND_VILLAGER, goods)


# 村民把当天那条说法说出来：付过钱或本来没错就说真的，否则说编的那套。
# 只说方向，不给数字；说的每个方向都记进情报册（编的也记），不把城标成已知
static func _econ_intel_ask_villager_text(_state: Dictionary) -> String:
    if _state.is_empty():
        return EconomyIntelConstants.MSG_VILLAGER_NO_TIP
    var _village_code: String = _econ_intel_villager_village_code()
    var _location_code: String = str(_state.get("location_code", ""))
    var _goods_uid: String = str(_state.get("goods_uid", ""))
    var _is_local: bool = bool(_state.get("is_local", false))
    if StringUtils.is_empty(_goods_uid) or not LocationUtils.has_resolved_location_name(_village_code):
        return EconomyIntelConstants.MSG_VILLAGER_NO_TIP
    if not _is_local and not LocationUtils.has_resolved_location_name(_location_code):
        return EconomyIntelConstants.MSG_VILLAGER_NO_TIP
    var _use_real: bool = _econ_intel_ask_use_real(_state)
    var _hint: String = str(
        _state.get("real_hint" if _use_real else "fake_hint", EconomyIntelConstants.HINT_FLAT)
    )
    _econ_intel_save_villager_intel(_location_code, _goods_uid, _hint, int(_state.get("observed_day", WSData.system_counter)))
    var _village_name: String = LocationUtils.get_location_name_by_location_code(_village_code)
    var voice := int(_state.get("voice", 0))
    if voice > 0:
        var where := _village_name if _is_local else _village_name + "附近的" + LocationUtils.get_location_name_by_location_code(_location_code)
        var line := "赶集回来的人说，{0}的{1}{2}。" if voice == 1 else "问{1}啊？听说{0}那边{2}。"
        var trend := "价钱跟平常差不多"
        if _hint == EconomyIntelConstants.HINT_HIGH:
            trend = "卖得贵，手里有货可以去瞧瞧"
        elif _hint == EconomyIntelConstants.HINT_LOW:
            trend = "卖得便宜，正好去补货"
        return _seen_prefix(_state) + line.format([where, EconomyPriceUtils.get_goods_name(_goods_uid), trend])
    if _is_local:
        return _seen_prefix(_state) + EconomyIntelConstants.MSG_VILLAGER_LOCAL.format([
            _village_name,
            EconomyPriceUtils.get_goods_name(_goods_uid),
            _hint,
        ])
    return _seen_prefix(_state) + EconomyIntelConstants.MSG_VILLAGER_NEAR.format([
        _village_name,
        LocationUtils.get_location_name_by_location_code(_location_code),
        EconomyPriceUtils.get_goods_name(_goods_uid),
        _hint,
    ])




# 背包里这些货当中，目标据点货架上真有的（按背包顺序，结果稳定）
static func _econ_intel_goods_on_shelf_list(_location_code: String, _uid_list: Array) -> Array:
    var _result: Array = []
    for _goods_uid: String in _uid_list:
        if LocationUtils.has_goods_on_grocery_shelf(_location_code, _goods_uid):
            _result.append(_goods_uid)
    return _result


# 背包里这些货当中，目标据点「有真价格」的（货架上有，或者在特产表里）。
# 村民说贵 / 平 / 贱时用这一份：卖得贵的城基本都是「紧俏」，它们本来就不上货架。
static func _econ_intel_goods_with_price_list(_location_code: String, _uid_list: Array) -> Array:
    var _result: Array = []
    for _goods_uid: String in _uid_list:
        if LocationUtils.has_real_grocery_price(_location_code, _goods_uid):
            _result.append(_goods_uid)
    return _result


# 离这个村最近的、有杂货铺、且背包里至少有一样它货架上真有的货的城。
# 城堡没杂货铺，不会出现在这里。村庄本来就挨着所属城，所以所属城是城、且有货时就是它；
# 所属城是城堡（没杂货铺）或它的货架上都对不上背包时，按据点节点位置从近到远找。
static func _econ_intel_nearest_grocery_city(_village_code: String, _uid_list: Array) -> String:
    var _owner_code: String = _econ_intel_village_owner_code(_village_code)
    if _econ_intel_is_grocery_city(_owner_code) \
            and not _econ_intel_goods_with_price_list(_owner_code, _uid_list).is_empty():
        return _owner_code

    var _village_node = GlobalLocationData.get_location_node(_village_code)
    if _village_node != null and is_instance_valid(_village_node):
        var _candidates: Array = []
        for _city_code: String in EconomyPriceUtils.get_grocery_location_code_list():
            if not _econ_intel_is_grocery_city(_city_code):
                continue
            if _econ_intel_goods_with_price_list(_city_code, _uid_list).is_empty():
                continue
            var _city_node = GlobalLocationData.get_location_node(_city_code)
            if _city_node == null or not is_instance_valid(_city_node):
                continue
            _candidates.append([
                CommonUtils.get_distance_square(_village_node, _city_node), _city_code
            ])
        _candidates.sort_custom(func(_a: Array, _b: Array) -> bool:
            return float(_a[0]) < float(_b[0])
        )
        if not _candidates.is_empty():
            return str(_candidates[0][1])

    # 没有据点节点（纯数据环境）时按据点代码顺序取第一个能说的城，保证有答案且稳定
    var _code_list: Array = EconomyPriceUtils.get_grocery_location_code_list()
    _code_list.sort()
    for _city_code: String in _code_list:
        if not _econ_intel_is_grocery_city(_city_code):
            continue
        if _econ_intel_goods_with_price_list(_city_code, _uid_list).is_empty():
            continue
        return _city_code
    return ""


# 是城市、有杂货铺、名字也解析得出来
static func _econ_intel_is_grocery_city(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    if not EconomyPriceUtils.has_grocery(_location_code):
        return false
    if LocationUtils.get_location_type(_location_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
        return false
    return LocationUtils.has_resolved_location_name(_location_code)


# 记一条村民说的方向
# 没有精确价，不 mark_market_known：村民说的方向不算「知道这座城的行情」
static func _econ_intel_save_villager_intel(
    _location_code: String, _goods_uid: String, _hint: String, observed_day: int
) -> void :
    EconomyIntelUtils.add_intel({
        "kind": EconomyIntelUtils.KIND_DIR,
        "location_code": _location_code,
        "commodity_uid": _goods_uid,
        "price": -1,
        "hint": _hint,
        "day": observed_day,
        "source": EconomyIntelUtils.SOURCE_VILLAGER,
        "fee": 0,
    })


# ------------------------------------------------------------------ 每天每种只问一次
# 小孩连点两下就白丢 100 德里：同一天问过进货城 / 销路城后，再点只回一句话，不扣钱。
# 报价被替换后，原来的付费凭据仍算今天问过。
static func _econ_intel_asked_today(_kind: String) -> bool:
    var _today: int = int(WSData.system_counter)
    for _entry in EconomyIntelUtils.get_intel_with_receipts():
        if not (_entry is Dictionary):
            continue
        if str(_entry.get("source", "")) != EconomyIntelUtils.SOURCE_TAVERN:
            continue
        if str(_entry.get("kind", "")) != _kind:
            continue
        if int(_entry.get("day", -1)) == _today:
            return true
    return false


static func tavern_check_buy_asked_today() -> bool:
    return _econ_intel_asked_today(EconomyIntelUtils.KIND_BUY)


static func tavern_check_sell_asked_today() -> bool:
    return _econ_intel_asked_today(EconomyIntelUtils.KIND_SELL)


# ================================================================ 经营支柱 M7: 派遣

# 对话的 custom_func / custom_choose_func 只能解析成本类的静态函数
# （DialogueInterface._handle_custom_func / DialogueUtils.condition_match），
# 所以这里只做一层薄封装：规则、数值、文案全在 EconomyDispatchUtils 里，这里不另写逻辑。


# 这个分队有差事（「差事」入口和状态台词都用它判断）
static func econ_dispatch_is_active(_hero_uid: String) -> bool:
    return EconomyDispatchUtils.get_status_text(_hero_uid) != ""


# 有差事的不是这个分队（全图同时只 1 件）
static func econ_dispatch_busy_elsewhere(_hero_uid: String) -> bool:
    if not EconomyDispatchUtils.has_active_dispatch():
        return false
    var _active: Dictionary = EconomyDispatchUtils.get_active_dispatch()
    return str(_active.get(EconomyDispatchConstants.FIELD_HERO_UID, "")) != _hero_uid


static func econ_dispatch_in_battle(_hero_uid: String) -> bool:
    return EconomyDispatchUtils.is_team_in_battle(
        EconomyDispatchUtils.get_hero_team_node(_hero_uid)
    )


static func econ_dispatch_has_temp_soldier(_hero_uid: String) -> bool:
    return EconomyDispatchUtils.has_temp_soldier(
        EconomyDispatchUtils.get_hero_team_node(_hero_uid)
    )


static func econ_dispatch_too_few_soldiers(_hero_uid: String) -> bool:
    var _node = EconomyDispatchUtils.get_hero_team_node(_hero_uid)
    if not EconomyDispatchUtils.is_node_alive(_node):
        return false
    return EconomyDispatchUtils.count_soldiers(_node) < EconomyDispatchConstants.MIN_SOLDIERS


static func econ_dispatch_license_ok() -> bool:
    return EconomyOrderUtils.get_license_tier() >= EconomyDispatchConstants.ESCORT_LICENSE_TIER


static func econ_dispatch_has_escort_option(_hero_uid: String) -> bool:
    return EconomyDispatchUtils.has_escort_option(_hero_uid)


static func econ_dispatch_has_shop() -> bool:
    return EconomyDispatchUtils.has_shop_city()


static func econ_dispatch_raid_open() -> bool:
    return EconomyDispatchUtils.is_raid_open()


# 派出 / 取消：对话里的 custom_func 只认 void，结果由 EconomyDispatchUtils 自己发消息
static func econ_dispatch_start(
    _hero_uid: String, _kind: String, _location_code: String
) -> void:
    EconomyDispatchUtils.start_dispatch(_hero_uid, _kind, _location_code)


static func econ_dispatch_cancel(_hero_uid: String) -> void:
    EconomyDispatchUtils.cancel_dispatch(_hero_uid)


static func econ_dispatch_get_escort_options(_hero_uid: String) -> Array:
    return EconomyDispatchUtils.get_escort_options(_hero_uid)


static func econ_dispatch_get_guard_options(_hero_uid: String) -> Array:
    return EconomyDispatchUtils.get_guard_options(_hero_uid)


static func econ_dispatch_get_clear_options(_hero_uid: String) -> Array:
    return EconomyDispatchUtils.get_clear_options(_hero_uid)


static func econ_dispatch_status_text(_hero_uid: String) -> String:
    return EconomyDispatchUtils.get_status_text(_hero_uid)


# 派出被拒时的说明（目前只有「清剿比战力不过」这一种）。
# 对话里点完列表项后，回话那一屏先用它判断该说哪句，再用 econ_dispatch_fail_text 取那句话。
static func econ_dispatch_has_fail(_hero_uid: String) -> bool:
    return EconomyDispatchUtils.has_fail_text(_hero_uid)


static func econ_dispatch_fail_text(_hero_uid: String) -> String:
    return EconomyDispatchUtils.get_fail_text(_hero_uid)


# 反向的 4 条：对话里 content 的 custom_choose_func 是「成立才显示这条」，
# 而「不能派」的说明要在这件事不成立时才显示，所以这 4 个是上面 4 个的取反。
# 名字带 not 的意思，别再拿正向的去当拦截条件。
static func econ_dispatch_no_license() -> bool:
    return not econ_dispatch_license_ok()


static func econ_dispatch_no_escort_option(_hero_uid: String) -> bool:
    return not econ_dispatch_has_escort_option(_hero_uid)


static func econ_dispatch_no_shop() -> bool:
    return not econ_dispatch_has_shop()


static func econ_dispatch_raid_closed() -> bool:
    return not econ_dispatch_raid_open()

# 先列随身货，再补充当地货架实有的商品。商队只谈来源地，村民只谈本村和附近城镇。
# 仅在真实出发和到站时采样。每种货保留最近一次见闻，随队存取。
static func observe_market(code: String) -> Dictionary:
    var result := {}
    for row in WSLocationData.get_city_data(code).get("goods_grocery", []):
        if not row is Dictionary or not row.get("item") is Dictionary or int(row.get("count", 0)) <= 0:
            continue
        var uid := str(row.item.get("uid", ""))
        if uid.is_empty() or result.has(uid) or EconomyIntelConstants.INTEL_EXCLUDED_GOODS_UID_LIST.has(uid):
            continue
        if GoodsUtils.is_commodity(uid) and EconomyPriceUtils.get_goods_base_price(uid) > 0:
            result[uid] = {"uid": uid, "code": code, "observed_day": int(WSData.system_counter),
                "ratio": EconomyPriceUtils.get_location_price_ratio(code, uid),
                "sell_ratio": EconomyPriceUtils.get_location_price_ratio(code, uid, 1)}
    return result


static func _sightings():
    var info = GlobalTempData.b_team_dialogue_info
    return info.get("market_sightings") if info is Dictionary else null


static func _seen_price(item: Dictionary, selling: bool) -> int:
    if not item.has("ratio"):
        return _econ_intel_convoy_unit_price(item.code, item.uid, selling)
    if selling:
        return EconomyPriceUtils.get_sell_unit_price(item.uid, item.sell_ratio)
    return EconomyPriceUtils.get_buy_unit_price(item.uid, item.ratio)


static func _seen_prefix(item: Dictionary) -> String:
    if not item.has("observed_day"):
        return ""
    var day := int(item.observed_day)
    return "第%d天见闻%s：" % [day, "（旧闻）" if int(WSData.system_counter) - day > EconomyStage3IntelPeerUtils.FRESH_DAYS else ""]


static func market_candidates(source: String) -> Array:
    var sightings = _sightings()
    if sightings is Dictionary:
        var known := []
        for item in sightings.values():
            if item is Dictionary and LocationUtils.has_resolved_location_name(item.code):
                known.append(item)
        return known
    # 旧存档尚无随队记录，沿用原候选规则直到下次到站。
    var result: Array
    var places: Array
    if source == EconomyIntelConstants.ASK_KIND_CONVOY:
        var origin := _econ_intel_convoy_origin_code()
        if not LocationUtils.has_resolved_location_name(origin) or not EconomyPriceUtils.has_grocery(origin):
            return []
        result = _econ_intel_convoy_candidate_list(origin)
        places = [origin]
    else:
        var village := _econ_intel_villager_village_code()
        if not LocationUtils.has_resolved_location_name(village):
            return []
        result = _econ_intel_villager_candidate_list(village)
        var city := _econ_intel_nearest_grocery_city(village, _econ_intel_bag_commodity_uid_list())
        if city.is_empty():
            city = _econ_intel_village_owner_code(village)
        places = [village, city]
    var seen := {}
    for item in result:
        seen[item.uid] = true
    for code: String in places:
        if code.is_empty() or not LocationUtils.has_resolved_location_name(code):
            continue
        for row in WSLocationData.get_city_data(code).get("goods_grocery", []):
            if not row is Dictionary or not row.get("item") is Dictionary:
                continue
            var uid := str(row.item.get("uid", ""))
            if uid.is_empty() or seen.has(uid) or EconomyIntelConstants.INTEL_EXCLUDED_GOODS_UID_LIST.has(uid):
                continue
            if GoodsUtils.is_commodity(uid) and EconomyPriceUtils.get_goods_base_price(uid) > 0:
                seen[uid] = true
                result.append({"uid": uid, "code": code})
    return result


# 第三阶段：打听行情 -> 问这一路（商队用经过城/实际见价/余货，村民用本村与近城）
static func market_route_summary_text(source: String) -> String:
    var _cands: Array = market_candidates(source)
    if _cands.is_empty():
        return "这一路暂时没打听到确切行情。"
    var _lines: Array = []
    var _limit: int = mini(_cands.size(), 3)
    for _i in range(_limit):
        var _item: Dictionary = _cands[_i]
        var _uid: String = str(_item.get("uid", ""))
        var _loc: String = str(_item.get("code", ""))
        var _lname: String = LocationUtils.get_location_name_by_location_code(_loc)
        var _gname: String = EconomyPriceUtils.get_goods_name(_uid)
        var _ratio: float = _item.ratio if _item.has("ratio") else EconomyPriceUtils.get_location_price_ratio(_loc, _uid)
        if source == EconomyIntelConstants.ASK_KIND_CONVOY:
            var _is_sell: bool = _ratio > 1.0
            var _p: int = _seen_price(_item, _is_sell)
            _lines.append(_seen_prefix(_item) + "%s：%s约%d德里（%s）" % [_lname, _gname, _p, "好卖" if _is_sell else "可进"])
        else:
            var _hint: String = _econ_intel_ask_dir_hint(_loc == _econ_intel_villager_village_code(), _ratio)
            _lines.append(_seen_prefix(_item) + "%s：%s行情偏%s" % [_lname, _gname, _hint])
    return "；".join(_lines) + "。"


# 第三阶段：打听行情 -> 问最近缺什么（按价位溢价挑选 1~3 条最紧俏货品）
static func market_shortage_summary_text(source: String) -> String:
    var _cands: Array = market_candidates(source)
    if _cands.is_empty():
        return "最近没听说哪样货特别紧缺。"
    var _scored: Array = []
    for _item in _cands:
        var _uid: String = str(_item.get("uid", ""))
        var _loc: String = str(_item.get("code", ""))
        var _ratio: float = _item.ratio if _item.has("ratio") else EconomyPriceUtils.get_location_price_ratio(_loc, _uid)
        _scored.append({"prefix": _seen_prefix(_item), "ratio": _ratio, "uid": _uid, "code": _loc})
    _scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return float(a["ratio"]) > float(b["ratio"])
    )
    var _lines: Array = []
    for _i in range(mini(_scored.size(), 2)):
        var _s: Dictionary = _scored[_i]
        var _lname: String = LocationUtils.get_location_name_by_location_code(str(_s["code"]))
        var _gname: String = EconomyPriceUtils.get_goods_name(str(_s["uid"]))
        if float(_s["ratio"]) >= 1.05:
            _lines.append(_s.prefix + "%s最近紧缺%s" % [_lname, _gname])
        else:
            _lines.append(_s.prefix + "%s的%s还算平稳" % [_lname, _gname])
    return "；".join(_lines) + "。"


# 水晶之河第二笔生意：酒馆重逢选择（继续合作 / 换伙伴 / 拒绝），只改合作意向，绝不重复发交易款
static func econ_alan_reunion_choice(_choice: String, _location_code: String = EconomyMarketBgConstants.LOC_KRISTALA) -> void:
    if not EconomyMarketBgUtils.has_active_state():
        return
    const StoryUtils = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
    StoryUtils.record_alan_reunion_choice(EconomyMarketBgUtils.get_state(), _choice, _location_code)


# 交付二：英雄分队接管自建商队 / 交接给雇佣领队恢复自由分队
static func econ_caravan_hero_is_leading(_hero_uid: String) -> bool:
    const CaravanUtils = preload("res://gd/util/EconomySelfCaravanUtils.gd")
    return CaravanUtils.is_leading_live(_hero_uid)


static func econ_caravan_has_hired_available() -> bool:
    const CaravanUtils = preload("res://gd/util/EconomySelfCaravanUtils.gd")
    return not CaravanUtils.find_first_hired_caravan().is_empty()


static func econ_caravan_hero_status_text(_hero_uid: String) -> String:
    const CaravanUtils = preload("res://gd/util/EconomySelfCaravanUtils.gd")
    var _c: Dictionary = CaravanUtils.find_caravan_by_hero_uid(_hero_uid)
    if _c.is_empty():
        return "我目前没有带自建商队。"
    var _np: Dictionary = CaravanUtils.compute_caravan_net_profit(_c, maxi(int(_c.get("days_elapsed", 1)), 1), 0)
    return "我正带着商队跑 %s -> %s，车队现金 %d 德里，当前净利 %d 德里。" % [
        EconomyLocalDirectTradeUtils.get_location_display_name(str(_c.get("origin_loc", ""))),
        EconomyLocalDirectTradeUtils.get_location_display_name(str(_c.get("dest_loc", ""))),
        int(_c.get("working_cash", 0)), int(_np.get("net_profit", 0))
    ]


static func econ_caravan_assign_hero(_hero_uid: String) -> void:
    const CaravanUtils = preload("res://gd/util/EconomySelfCaravanUtils.gd")
    var result := CaravanUtils.assign_hero_uid_to_caravan(_hero_uid)
    if result.ok:
        GlobalMessageInterface.show_center_message("分队已接管自建商队。", 3.0)
    else:
        GlobalMessageInterface.show_center_message("请让空闲分队和待发商队先在出发地会合。", 3.0)


static func econ_caravan_handoff_to_hired(_hero_uid: String) -> void:
    const CaravanUtils = preload("res://gd/util/EconomySelfCaravanUtils.gd")
    var result := CaravanUtils.handoff_hero_uid_from_caravan(_hero_uid)
    if not result.ok:
        GlobalMessageInterface.show_center_message("请等英雄带车回到出发地后再交班。", 3.0)
    else:
        GlobalMessageInterface.show_center_message("雇佣领队已接手，分队恢复待命。", 3.0)


# 交付三：墨言全能军师指挥令、全军姿态、单队锁定与大地图军师令开关回调
static func econ_moyan_summary_text() -> String:
    const MoyanUtils = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
    return MoyanUtils.get_moyan_command_summary_text()


static func econ_moyan_set_stance(_stance: String) -> void:
    const MoyanUtils = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
    MoyanUtils.apply_army_stance_from_ws(_stance)


static func econ_moyan_toggle_map_mode() -> void:
    const MoyanUtils = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
    if is_instance_valid(GlobalNode.mworld_scene) and GlobalNode.mworld_scene.has_method("_mod_on_moyan_command_btn_pressed"):
        GlobalNode.mworld_scene._mod_on_moyan_command_btn_pressed()
    else:
        MoyanUtils.toggle_map_command_mode_from_ws()


static func econ_moyan_is_squad_locked(_hero_uid: String) -> bool:
    const MoyanUtils = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
    return MoyanUtils.is_squad_locked(EconomyMarketBgUtils.get_state(), _hero_uid)


static func econ_moyan_toggle_squad_lock(_hero_uid: String) -> void:
    const MoyanUtils = preload("res://gd/util/EconomyMoyanCommandUtils.gd")
    MoyanUtils.toggle_squad_lock_from_ws(_hero_uid)
