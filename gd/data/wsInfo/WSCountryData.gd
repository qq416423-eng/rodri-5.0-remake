# 正在坠机的修改

class_name WSCountryData


const COUNTRY_NAME_ENUM = {
    NONE = "None", 


    LUCIANA = "Luciana", 


    EDRAS = "Edras", 


    DORDAR = "Dordar", 


    HASKAL = "Haskal", 

    # 强寇阵营
    BLACK_FANG = "BlackFang", 

    PLAYER_FACTION = "PlayerFaction"
}


const ETHNICITY_ENUM: = {

    ROAO = "Roao", 

    SAINA = "Saina", 

    MARKA = "Marka", 

    SHALUK = "Shaluk", 

    ALL = "ALL", 

}


static var ETHNICITY_CONFIG: = {
    ETHNICITY_ENUM.ROAO: {
        "team_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.ROAO_VILLAGER
    }, 
    ETHNICITY_ENUM.SAINA: {
        "team_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.SAINA_VILLAGER
    }, 
    ETHNICITY_ENUM.MARKA: {
        "team_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.MARKA_VILLAGER
    }, 
    ETHNICITY_ENUM.SHALUK: {
        "team_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.SHALUK_VILLAGER
    }, 
}

const COUNTRY_INFO = {
    COUNTRY_NAME_ENUM.LUCIANA: {
        "name": "露西安纳王国", 
        "color": CommonConstants.COLOR_ENUM.RED, 

        "d_emblem": "res://resource/mw/localtion/emblem/emblem_0001.png", 

        "required_reputation_to_join": 160, 

        "elite_unit_tree": "ROAO_ELITE_ARMY", 
    }, 
    COUNTRY_NAME_ENUM.EDRAS: {
        "name": "艾德拉斯王国", 
        "color": CommonConstants.COLOR_ENUM.ORANGE, 
        "d_emblem": "res://resource/mw/localtion/emblem/emblem_0002.png", 
        "required_reputation_to_join": 120, 
        "elite_unit_tree": "SAINA_ELITE_ARMY", 
    }, 
    COUNTRY_NAME_ENUM.DORDAR: {
        "name": "多尔达尔王国", 
        "color": CommonConstants.COLOR_ENUM.GREEN, 
        "required_reputation_to_join": 120, 
        "elite_unit_tree": "MARKA_ELITE_ARMY", 
    }, 
    COUNTRY_NAME_ENUM.HASKAL: {
        "name": "哈斯卡尔王国", 
        "color": CommonConstants.COLOR_ENUM.YELLOW, 
        "required_reputation_to_join": 160, 
        "elite_unit_tree": "SHALUK_ELITE_ARMY", 
    }, 
    # 强寇阵营
    COUNTRY_NAME_ENUM.BLACK_FANG: {
        "name": "强寇阵营", 
        "color": CommonConstants.COLOR_ENUM.VIOLET,
        "d_emblem": "res://resource/mw/localtion/emblem/emblem_0001.png",
        "required_reputation_to_join": 15,
        "elite_unit_tree": "BLACK_FANG_ELITE_ARMY",
    }, 
    # 玩家独立派系（夺取村庄后归属）
    COUNTRY_NAME_ENUM.PLAYER_FACTION: {
        "name": "玩家王国", 
        "color": CommonConstants.COLOR_ENUM.BLUE,
        "d_emblem": "res://resource/mw/localtion/emblem/emblem_0001.png",
        "required_reputation_to_join": 0,
        "elite_unit_tree": "",
    }, 
}

static func get_country_color(_country_code: String) -> Color:
    if not COUNTRY_INFO.has(_country_code):
        return Color.WHITE
    return COUNTRY_INFO.get(_country_code).color

static func get_d_emblem(_country_code: String) -> String:
    if not COUNTRY_INFO.has(_country_code):
        return ""
    return COUNTRY_INFO.get(_country_code).get("d_emblem", "")

static func get_country_name(_country_code: String) -> String:
    # 玩家独立派系：动态显示王国名
    if _country_code == COUNTRY_NAME_ENUM.PLAYER_FACTION:
        return _get_player_faction_display_name()
    if not COUNTRY_INFO.has(_country_code):
        return "无国籍"

    return COUNTRY_INFO.get(_country_code).name

# 获取玩家独立派系的显示名
# PLAYER_FACTION始终代表玩家自己的独立势力，不管玩家当前加入哪个国家
static func _get_player_faction_display_name() -> String:
    # 有领地时显示"玩家名+王国"
    if _player_has_fief():
        var _player_name: String = SoldierUtils.get_player_nickname()
        if StringUtils.is_not_empty(_player_name):
            return _player_name + "王国"
        return "玩家王国"
    # 无领地时显示"玩家王国"
    return "玩家王国"

# 检查玩家是否拥有领地
static func _player_has_fief() -> bool:
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    var _fief_info = _player_hero_json.get("fief_info", [])
    return _fief_info != null and _fief_info.size() > 0

static func get_required_reputation_to_join_country(_country_code: String) -> int:
    return COUNTRY_INFO.get(_country_code).required_reputation_to_join

static func get_elite_unit_tree_code_by_country_code(_country_code: String) -> String:
    return COUNTRY_INFO.get(_country_code).elite_unit_tree
