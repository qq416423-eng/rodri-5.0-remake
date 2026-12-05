# 正在坠机的修改

extends Node


var soldier_dic: = {}


var hero_dic: = {}




var soldier_cache_info: = {}



var refresh_location_hero_uid_dic: = {}


var init_hero_dic: = {}


var action_soldier_uid_list: = []


var action_boss_lord_hero_uid_list: = []

func _ready():
    _handle_soldier_dic(TestSoldierData.test_soldier_list)
    _handle_soldier_dic(WildSoldierData.wild_soldier_list)
    _handle_soldier_dic(RegularSoldierData.regular_soldier_list)
    reset_hero_dic()

    for soldier_uid: String in soldier_dic.keys():
        if soldier_uid.begins_with("test_"):
            continue

        action_soldier_uid_list.append(soldier_uid)


    var wild_hero_uid_list = [
        "wild_hero_0008", "wild_hero_0009", "wild_hero_0010", 
        "wild_hero_0011", "wild_hero_0012", "wild_hero_0013"
    ]

    for _hero_uid: String in wild_hero_uid_list:
        action_boss_lord_hero_uid_list.append(_hero_uid)

    for _hero_uid: String in LordHeroData.HERO_LIST:
        if _hero_uid == "mod_boss_conquest_knight":
            continue
        action_boss_lord_hero_uid_list.append(_hero_uid)

func reset_hero_dic():
    hero_dic = {}
    _handle_hero_dic(TestHeroData.TEST_HERO_LIST)
    _handle_hero_dic(MinorHeroData.HERO_LIST)
    _handle_hero_dic(WildHeroData.HERO_LIST)
    _handle_hero_dic(LordHeroData.HERO_LIST)

    _handle_override_hero_data()

    _handle_default_prop()

    # MOD: 注册MOD NPC到hero_dic，防止对话界面加载头像时因找不到UID而崩溃
    _mod_register_village_npc()

# MOD: 注册MOD NPC — 这些NPC不需要完整英雄数据，只需最小字段避免null引用。
# 凡是走通用对话流程(DialogueInterface.interact_with_charactar_by_npc_info)的NPC都必须在册，
# 否则 SoldierUtils.get_json_by_uid 会当作小兵处理, 取不到 name 而报错。
func _mod_register_village_npc() -> void:
    var _mod_npc_list: Array = [
        {"uid": "mod_blacksmith_armour", "name": "盔甲铁匠", "gender": BSSoldierConstants.GENDER_ENUM.MALE},
        {"uid": "mod_blacksmith_weapon", "name": "武器铁匠", "gender": BSSoldierConstants.GENDER_ENUM.MALE},
        {"uid": "mod_blacksmith_harmour", "name": "马铠铁匠", "gender": BSSoldierConstants.GENDER_ENUM.MALE},
        {"uid": "mod_quartermaster", "name": "军需人员", "gender": BSSoldierConstants.GENDER_ENUM.MALE},
        {"uid": "mod_appraiser", "name": "赌物人", "gender": BSSoldierConstants.GENDER_ENUM.MALE},
        # DATA-A: 酒馆牌局 NPC 登记 — 不登记的话 SoldierUtils.get_json_by_uid 会当小兵处理, 取不到 name 报错
        {"uid": "tavern_card_player", "name": "赌狗", "gender": BSSoldierConstants.GENDER_ENUM.MALE},
    ]
    for _npc_json: Dictionary in _mod_npc_list:
        if not hero_dic.has(_npc_json.uid):
            _npc_json["level"] = 1
            _npc_json["exp"] = 0
            _npc_json["attr_point"] = 0
            hero_dic[_npc_json.uid] = _npc_json

func add_hero(_hero_code: String, _hero_json: Dictionary) -> void :
    var _hero_json_d: = _hero_json.duplicate(true)
    _hero_json_d.uid = _hero_code
    hero_dic[_hero_code] = _hero_json_d


const INCOMPLETE_FIELD_SAVE_HERO_UID_PREFIX_LIST = ["minor_"]
const INCOMPLETE_FIELD_SAVE_LIST = [

    "current_dialogue_flag", 

    "dialogue_save_info", 

    "wandering_info", 
    # BUGFIX-奴隶王读档: minor_ 前缀英雄原本只恢复上面 3 个字段, 但奴隶王(minor_hero_0013)
    # 的赎金/卖价靠 capture_reward 字段, 不恢复会导致读档后 ransom=0→卖价归零;
    # 更严重的是 WSData 每日俘虏检查 _capture_reward.is_empty() 直接置 is_flee, 奴隶王从监狱消失
    "capture_reward", 
    "is_captured", 
]

func load_hero_data(_save_hero_dic: Dictionary) -> void :
    _merge_hero_dic(_save_hero_dic)

    _handle_override_hero_data()



    handle_hero_location_data()


func handle_hero_location_data() -> void :
    refresh_location_hero_uid_dic = {}

    for _hero_data: Dictionary in hero_dic.values():
        if _hero_data.uid == "wild_hero_0001" or _hero_data.uid == "wild_hero_0002":
            if not _hero_data.has("current_location"):
                _hero_data.current_location = {
                    "need_load": true, 
                    "location": "MWCity0002:Tavern", 
                }
            elif not _hero_data.has("wandering_info"):
                _hero_data.current_location.need_load = true

        if not _hero_data.has("current_location") and not _hero_data.has("wandering_info"):
            continue

        if _hero_data.has("current_location") and _hero_data.current_location.has("need_load") and _hero_data.current_location.need_load:
            _hero_data.current_location.need_load = false

            WSLocationData.add_location_static_npc_info(_hero_data.current_location.location, _hero_data.uid)


        if _hero_data.has("wandering_info"):
            if not _hero_data.has("wandering_config"):
                # 旧存档兼容: 英雄有wandering_info但已移除wandering_config
                # (如修女minor_hero_0012已改为仅大地图出现)
                # 清除该英雄在所有地点的npc_info, 并删除wandering_info
                WSLocationData.remove_npc_from_all_locations(_hero_data.uid)
                _hero_data.erase("wandering_info")
                continue
            refresh_location_hero_uid_dic[_hero_data.uid] = 1
            if not _hero_data.wandering_info.has_been_loaded:
                _hero_data.wandering_info.has_been_loaded = true
                WSLocationData.place_hero_randomly(_hero_data)


func get_refresh_location_hero_uid_list() -> Array:
    return refresh_location_hero_uid_dic.keys()


func get_init_hero_data(_hero_uid: String) -> Dictionary:
    if init_hero_dic.has(_hero_uid):
        return init_hero_dic.get(_hero_uid)

    return {}

func get_star(_soldier_uid: String) -> int:
    return soldier_cache_info.get(_soldier_uid).star


func _handle_default_prop() -> void :






    pass


func _merge_hero_dic(_hero_dic: Dictionary) -> void :
    for _hero_json in _hero_dic.values():

        var _prefix: String = StringUtils.substringStart(_hero_json.uid, _hero_json.uid.find("_") + 1)


        if INCOMPLETE_FIELD_SAVE_HERO_UID_PREFIX_LIST.has(_prefix):

            for _field: String in INCOMPLETE_FIELD_SAVE_LIST:
                if _hero_json.has(_field):
                    hero_dic[_hero_json.uid][_field] = _hero_json[_field]
        else:
            # MOD: 字段级合并而非整段替换 — 加载旧存档时保留内存里"新版新增字段"
            # (如不笑后加的专属技能 skill_special_vampire / skill_special_bite),
            # 否则旧存档整段覆盖会把新技能等级抹回 0, 导致实战不触发吸血。
            # 玩家在旧档里的加点/升级/装备等顶层字段仍逐字段从存档恢复
            if hero_dic.has(_hero_json.uid):
                CommonUtils.cover_json(_hero_json, hero_dic.get(_hero_json.uid))
            else:
                hero_dic[_hero_json.uid] = _hero_json


func _handle_override_hero_data() -> void :
    for _hero_uid: String in HeroDataOverride.HERO_OVERRIDE_DATA.keys():
        CommonUtils.cover_json(
            HeroDataOverride.HERO_OVERRIDE_DATA.get(_hero_uid).duplicate(true), 
            hero_dic.get(_hero_uid)
        )

func _handle_soldier_dic(_json_dic: Dictionary):
    for _key in _json_dic.keys():
        var _json = _json_dic.get(_key).duplicate(true)
        _json.uid = _key
        soldier_dic[_key] = _json


        var _info: = SoldierUtils.get_combat_power_and_price(_key)
        if not soldier_dic.has("combat_power"):
            _json["combat_power"] = _info.combat_power

        if not soldier_dic.has("price"):
            _json["price"] = _info.price





        soldier_cache_info[_key] = {
            "hp_max": SoldierUtils.get_hp_max_by_complete_json(_json), 
            "star": _json.star
        }

func _handle_hero_dic(_json_dic: Dictionary):
    for _hero_uid: String in _json_dic.keys():
        var _hero_data: Dictionary = _json_dic.get(_hero_uid)
        add_hero(_hero_uid, _hero_data)

        if CommonUtils.get_value(_hero_data, "need_save_init", false):
            init_hero_dic[_hero_uid] = _hero_data.duplicate(true)
