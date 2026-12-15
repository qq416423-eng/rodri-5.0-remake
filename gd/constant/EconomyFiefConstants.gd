# 经营支柱 M8: 领地铁则 — 受封选村规则 + 买村价格 + 文案
#
# 为什么规则也放这里: 受封的选村规则（DialogueCustomUtils.check_b_king_has_extra_fief）
# 和买村的候选列表用的是同一套「本国无主村庄」判断。DialogueCustomUtils 是被几十个对话
# 文件共用的巨型文件，这一轮只允许改那一个函数，所以规则主体放在本文件，
# check_b_king_has_extra_fief 只做「拿结果 + 落 GlobalTempData」。
#
# 铁则（用户拍板）:
#   - 国王只能分自己国家的村庄。
#   - 国王只能分没有小领主的村庄。
#   - 已经封给玩家的村庄不能再封一次。
#   - 别国的村、别的领主的村，一律不进候选。
class_name EconomyFiefConstants


# ---------------------------------------------------------------- 国家 ↔ 族群

# 村庄的静态数据里没有 belong_country，只有 ethnicity（族群）。
# 8 座城的 belong_country 和 ethnicity 一一对应，四国各对一个族群:
#   露西安纳 = ROAO / 艾德拉斯 = SAINA / 多尔达尔 = MARKA / 哈斯卡尔 = SHALUK
# 代码里没有现成的换算函数，这张表是唯一来源，测试会核对它和城市数据一致。
const COUNTRY_ETHNICITY_MAP: Dictionary = {
    WSCountryData.COUNTRY_NAME_ENUM.LUCIANA: WSCountryData.ETHNICITY_ENUM.ROAO,
    WSCountryData.COUNTRY_NAME_ENUM.EDRAS: WSCountryData.ETHNICITY_ENUM.SAINA,
    WSCountryData.COUNTRY_NAME_ENUM.DORDAR: WSCountryData.ETHNICITY_ENUM.MARKA,
    WSCountryData.COUNTRY_NAME_ENUM.HASKAL: WSCountryData.ETHNICITY_ENUM.SHALUK,
}

# 四个正经王国（强寇阵营、玩家势力不参与受封和买村）
const KINGDOM_CODE_LIST: Array = [
    WSCountryData.COUNTRY_NAME_ENUM.LUCIANA,
    WSCountryData.COUNTRY_NAME_ENUM.EDRAS,
    WSCountryData.COUNTRY_NAME_ENUM.DORDAR,
    WSCountryData.COUNTRY_NAME_ENUM.HASKAL,
]


static func get_ethnicity_by_country_code(_country_code: String) -> String:
    return str(COUNTRY_ETHNICITY_MAP.get(_country_code, ""))


static func get_country_code_by_ethnicity(_ethnicity: String) -> String:
    for _country_code: String in COUNTRY_ETHNICITY_MAP.keys():
        if COUNTRY_ETHNICITY_MAP.get(_country_code) == _ethnicity:
            return _country_code
    return ""


# 村庄属于哪个国家：静态数据没写 belong_country，按族群换算
static func get_village_country_code(_location_code: String) -> String:
    var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
    var _ethnicity: String = str(CommonUtils.get_value(_location_data, "ethnicity", ""))
    return get_country_code_by_ethnicity(_ethnicity)


# ---------------------------------------------------------------- 买村价钱（德里）
#
# 用户拍板（M8 第五轮）: 小村 17000、大村 34000，分档线 500 人。
# 参照: 一座 800 人的村子每天大约收 120 德里，34000 差不多是它两百多天的收入。
# 买地是笔大钱，不是顺手就能买。数值试玩后再调。
const BUY_PRICE_SMALL: int = 17000
const BUY_PRICE_BIG: int = 34000

# 分档线: 人口到 500 就算大村（39 座村里只有露西安纳那 10 座够）
const BUY_PRICE_BIG_POPULATION: int = 500

# 数据缺人口时按小村算，不给 0 也不白送
const BUY_PRICE_DEFAULT: int = BUY_PRICE_SMALL

# 买下一座村，国王对你的关系 +
const BUY_KING_RELATION_PLUS: int = 5


static func get_buy_price(_location_code: String) -> int:
    var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
    var _population: int = int(CommonUtils.get_value(_location_data, "population_total", 0))
    return get_buy_price_by_population(_population)


# 两档: 500 人以下 17000，500 人以上 34000
static func get_buy_price_by_population(_population: int) -> int:
    if _population <= 0:
        return BUY_PRICE_DEFAULT
    if _population >= BUY_PRICE_BIG_POPULATION:
        return BUY_PRICE_BIG
    return BUY_PRICE_SMALL

# 买村列表最多列几座
const BUY_LIST_MAX: int = 3


# ---------------------------------------------------------------- 文案
#
# 用原版用词，面向十二三岁小孩，短。

const OPTION_NAME_BUY_VILLAGE: String = "买一座村庄"

# 一座村一个选项：村名 + 价钱
const OPTION_NAME_BUY_VILLAGE_ITEM: String = "{0} · {1} 德里"

# 买不起的那座：不写价钱（选项框一行放不下「村名 · 34000 德里（钱不够）」），只标钱不够
const OPTION_NAME_BUY_VILLAGE_ITEM_POOR: String = "{0}（钱不够）"

# 每国只能买一座：到了上限入口不藏，写成「买村（已买过：XX 村）」
const OPTION_NAME_BUY_VILLAGE_ALREADY: String = "买村（已买过：{0}）"

# 到上限点下去只回这一句，不开列表、不扣钱
const MSG_BUY_VILLAGE_LIMIT: String = "每个王国只能买一座村，你已经买过 {0} 了。"

# 没买之前的列表标题：下决心前就得看见这条规则
const MSG_BUY_LIST_TITLE: String = "每个王国只能买一座"

# 国王开口（列表前那句）
const MSG_BUY_VILLAGE_ASK: String = "你想买块地？这几座村子还没人管，挑一座吧。"

# 挑完之后，国王确认。{0} 村名，{1} 价钱
const MSG_BUY_VILLAGE_DONE: String = "好，{0}归你了，{1} 德里我收下。那儿的人，你多照应。"

# 钱不够（正常流程里不会出现，兜底用）
const MSG_BUY_VILLAGE_NO_MONEY: String = "你的钱不够，攒够了再来。"

# 没买成（这座村已经不能买了，兜底用）
const MSG_BUY_VILLAGE_FAILED: String = "这座村现在买不成了。"

# 没有可卖的村子
const MSG_BUY_VILLAGE_NONE: String = "本王手里没有能卖的村子了。"

# 玩家这边的话：买之前要答应守则
const MSG_BUY_VILLAGE_PLAYER_YES: String = "我答应守则，就买这座。"

const MSG_BUY_VILLAGE_PLAYER_NO: String = "再看看。"


# ---------------------------------------------------------------- 受封 / 买村共用的候选规则


# 国王城: 国王自己封地里的城；没有就用本国城市表里的第一座
static func get_king_city_code(_king_hero_uid: String, _country_code: String) -> String:
    var _king_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_king_hero_uid)
    var _fief_info: Array = CommonUtils.get_value(_king_json, "fief_info", [])
    for _fief_code: String in _fief_info:
        if LocationUtils.get_location_type(_fief_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            return _fief_code

    var _country_location_list: Array = GlobalCountryData.get_country_location_code_list(_country_code)
    for _location_code: String in _country_location_list:
        if LocationUtils.get_location_type(_location_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            return _location_code
    return ""


# 这座村是不是在别的领主的封地列表里（国王自己的列表不算）
static func _is_in_other_lord_fief(_location_code: String, _king_hero_uid: String) -> bool:
    var _player_uid: String = SoldierUtils.get_player_hero_uid()
    for _hero_json: Dictionary in GlobalSoldierInfo.hero_dic.values():
        var _hero_uid: String = str(CommonUtils.get_value(_hero_json, "uid", ""))
        if _hero_uid == _king_hero_uid or _hero_uid == _player_uid:
            continue
        var _fief_info: Array = CommonUtils.get_value(_hero_json, "fief_info", [])
        if _fief_info.has(_location_code):
            return true
    return false


# 一座村能不能封 / 卖给玩家。四条硬要求全在这里:
#   1. 是村庄
#   2. 是国王本国的（族群换算；运行时 belong_country 若已写成别的王国也算别国）
#   3. 没有小领主（owner_uid 为空或就是国王；不在任何领主封地列表里）
#   4. 不是玩家的（owner_uid 不是玩家；不在玩家封地列表里）
static func is_free_village_for_country(
    _location_code: String, 
    _country_code: String, 
    _king_hero_uid: String
) -> bool:
    if StringUtils.is_empty(_location_code) or StringUtils.is_empty(_country_code):
        return false

    if LocationUtils.get_location_type(_location_code) != LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
        return false

    if get_village_country_code(_location_code) != _country_code:
        return false

    # 运行时归属国家被改成别的王国（比如被别国领主打下来），也不许分
    var _belong_country: String = LocationUtils.get_belong_country(_location_code)
    if KINGDOM_CODE_LIST.has(_belong_country) and _belong_country != _country_code:
        return false

    var _player_uid: String = SoldierUtils.get_player_hero_uid()
    var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
    var _owner_uid: String = str(CommonUtils.get_value(_location_data, "owner_uid", ""))

    # 已经是玩家的村
    if _owner_uid == _player_uid:
        return false
    if SoldierUtils.get_player_fief_code_list().has(_location_code):
        return false

    # 有小领主（归属人既不是空的也不是这位国王）
    if StringUtils.is_not_empty(_owner_uid) and _owner_uid != _king_hero_uid:
        return false

    # 写进了别的领主的封地列表
    if _is_in_other_lord_fief(_location_code, _king_hero_uid):
        return false

    return true


# 本国无主村庄，按离国王城的远近从近到远排好
static func get_free_village_code_list(_country_code: String, _king_hero_uid: String) -> Array:
    var _result: Array = []
    if not KINGDOM_CODE_LIST.has(_country_code):
        return _result

    var _king_city_code: String = get_king_city_code(_king_hero_uid, _country_code)
    var _king_city_point: Vector2 = GlobalLocationData.get_location_point(_king_city_code)

    var _distance_list: Array = []
    for _location_code: String in LocationUtils.get_location_code_list_by_type(
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
    ):
        if not is_free_village_for_country(_location_code, _country_code, _king_hero_uid):
            continue
        _distance_list.append({
            "code": _location_code, 
            "distance": GlobalLocationData.get_location_point(_location_code).distance_squared_to(_king_city_point), 
        })

    _distance_list.sort_custom(_sort_by_distance)

    for _item: Dictionary in _distance_list:
        _result.append(str(_item.code))

    return _result


# 近的排前面；一样近就按地点码排，保证结果固定
static func _sort_by_distance(_a: Dictionary, _b: Dictionary) -> bool:
    if is_equal_approx(float(_a.distance), float(_b.distance)):
        return str(_a.code) < str(_b.code)
    return float(_a.distance) < float(_b.distance)


# 离国王城最近的一座无主村庄；一座都没有就返回空串
static func get_nearest_free_village_code(_country_code: String, _king_hero_uid: String) -> String:
    var _village_list: Array = get_free_village_code_list(_country_code, _king_hero_uid)
    if _village_list.is_empty():
        return ""
    return str(_village_list[0])


# 国王自己封地列表里还能封的村庄（已经给了玩家的不算）
static func get_king_own_free_village_code_list(_king_hero_uid: String) -> Array:
    var _result: Array = []
    var _king_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_king_hero_uid)
    var _fief_info: Array = CommonUtils.get_value(_king_json, "fief_info", [])
    var _player_fief_list: Array = SoldierUtils.get_player_fief_code_list()

    for _fief_code: String in _fief_info:
        if LocationUtils.get_location_type(_fief_code) != LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            continue
        if _player_fief_list.has(_fief_code):
            continue
        _result.append(_fief_code)

    return _result


# ---------------------------------------------------------------- 买村记录（每国一座）
#
# 用户拍板: WSData.economy_data["bought_village_by_country"] = {国码: 村码}。
# 缺键当哪国都没买过；写入放在校验通过、扣钱之后；永久有效，退国、丢村都不清。
# 受封的村不占名额（这里只记买过的）。
const KEY_BOUGHT_VILLAGE_BY_COUNTRY: String = "bought_village_by_country"

# 守则第二条的单日净跌基线: {国码: 上次记录的关系值}
const KEY_KING_RELATION_BY_COUNTRY: String = "king_relation_by_country"


static func get_bought_village_map() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    var _map = _data.get(KEY_BOUGHT_VILLAGE_BY_COUNTRY)
    if not (_map is Dictionary):
        _map = {}
        _data[KEY_BOUGHT_VILLAGE_BY_COUNTRY] = _map
    return _map


# 这个王国买过哪座村；没买过返回空串
static func get_bought_village_code(_country_code: String) -> String:
    if StringUtils.is_empty(_country_code):
        return ""
    return str(get_bought_village_map().get(_country_code, ""))


static func has_bought_village(_country_code: String) -> bool:
    return StringUtils.is_not_empty(get_bought_village_code(_country_code))


# 买下之后写记录；退国、丢村都不清（名额算用掉了）
static func set_bought_village_code(_country_code: String, _location_code: String) -> void:
    if StringUtils.is_empty(_country_code) or StringUtils.is_empty(_location_code):
        return
    get_bought_village_map()[_country_code] = _location_code


# ---------------------------------------------------------------- 村庄守则（买下的村）
#
# 用户拍板: 守则三条，犯任何一条国王收回，钱不退。
#   一、不许退出王国 —— 退国流程现成会把村还给国王（WSData.handle_player_leave_country）
#   二、不许跟国王翻脸 —— 关系 <= -30，或 上次记录 - 今日值 >= 30（单日净跌）
#   三、不许让村民过不下去 —— 幸福度 < 300；在跌就标「快犯了」
# 每天查一次（EconomyJoinUtils.on_day_pass 的「同一天只查一次」之后），不靠见国王。

# 守则状态: 没事 / 快犯了 / 违反了（界面现算，不存盘）
enum RULE_STATE_ENUM {
    OK = 0, 
    WARNING = 1, 
    BROKEN = 2, 
}

const RULE_STATE_TEXT_LIST: Array = ["没事", "快犯了", "违反了"]

# 翻脸的绝对判据: 关系跌到这个数（含）以下就收回（厌恶档及更差）
const KING_RELATION_BROKEN: int = -30

# 单日净跌到这个数也算翻脸（打国王、打本国领主、打驻卫者都 >= 30）
const KING_RELATION_DROP_BROKEN: int = 30

# 「快犯了」= 戒备（-30 < 关系 <= -10）
const KING_RELATION_WARNING_MAX: int = -10

# 关系被钳死在这个值时，单日净跌算 0，靠绝对判据兜底
const KING_RELATION_CLAMP_MIN: int = -100

# 守则原文（买前国王念，买后逐条显示状态）
const MSG_RULE_INTRO: String = "守则三条。犯任何一条，这座村我就收回，钱不退。"
const RULE_TEXT_ONE: String = "一、不许退出王国。"
const RULE_TEXT_TWO: String = "二、不许跟国王翻脸。跟本王动手、打本国的领主，都算。"
const RULE_TEXT_THREE: String = "三、不许让村民过不下去。"

# 逐条显示: {0} 守则原文，{1} 状态
const MSG_RULE_LINE: String = "{0}（{1}）"

# 同时显示国王关系数值
const MSG_RULE_RELATION: String = "本王对你的关系：{0}"

# 买后的入口名
const OPTION_NAME_VILLAGE_RULES: String = "村庄守则"

# 玩家打开守则时说的话
const MSG_RULE_PLAYER_ASK: String = "村庄守则，我还记着。"

# 退国确认按钮（守则第一条的预警）: 写明村名会被国王收回
const MSG_LEAVE_COUNTRY_CONFIRM_TAKE_BACK: String = "确定退出（{0}会被国王收回）"


static func get_rule_state_text(_rule_state: int) -> String:
    if _rule_state < 0 or _rule_state >= RULE_STATE_TEXT_LIST.size():
        return str(RULE_STATE_TEXT_LIST[RULE_STATE_ENUM.OK])
    return str(RULE_STATE_TEXT_LIST[_rule_state])


# 第一条: 不许退出王国（退国当场收，没有预警档）
static func get_rule_leave_country_state(_country_code: String) -> int:
    if StringUtils.is_empty(_country_code):
        return RULE_STATE_ENUM.BROKEN
    if SoldierUtils.get_player_belong_country() != _country_code:
        return RULE_STATE_ENUM.BROKEN
    return RULE_STATE_ENUM.OK


# 第二条: 不许跟国王翻脸（绝对判据 + 单日净跌）
static func get_rule_king_relation_state(_country_code: String) -> int:
    var _king_hero_uid: String = GlobalCountryData.get_king_uid_by_country_code(_country_code)
    if StringUtils.is_empty(_king_hero_uid):
        return RULE_STATE_ENUM.OK

    var _today_value: int = SoldierUtils.get_player_relation_value_int(_king_hero_uid)
    if _today_value <= KING_RELATION_BROKEN:
        return RULE_STATE_ENUM.BROKEN

    # 单日净跌: 老存档没基线时只补基线、不判净跌，免得读档即收村
    if has_king_relation_record(_country_code):
        var _last_value: int = get_king_relation_record(_country_code)
        if _last_value > KING_RELATION_CLAMP_MIN:
            if _last_value - _today_value >= KING_RELATION_DROP_BROKEN:
                return RULE_STATE_ENUM.BROKEN

    if _today_value <= KING_RELATION_WARNING_MAX:
        return RULE_STATE_ENUM.WARNING
    return RULE_STATE_ENUM.OK


# 第三条: 不许让村民过不下去
static func get_rule_happiness_state(_location_code: String) -> int:
    if StringUtils.is_empty(_location_code):
        return RULE_STATE_ENUM.OK

    var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
    if EconomyTaxUtils.is_happiness_low(_location_data):
        return RULE_STATE_ENUM.BROKEN

    var _delta: float = EconomyTaxUtils.get_happiness_delta_per_day(
        EconomyTaxUtils.get_tax_ratio(_location_data), 
        EconomyTaxUtils.get_goods_ratio(_location_data)
    )
    if _delta < 0.0:
        return RULE_STATE_ENUM.WARNING
    return RULE_STATE_ENUM.OK


# 三条守则的状态，顺序固定: 退国 / 翻脸 / 幸福度
static func get_rule_state_list(_country_code: String, _location_code: String) -> Array:
    return [
        get_rule_leave_country_state(_country_code), 
        get_rule_king_relation_state(_country_code), 
        get_rule_happiness_state(_location_code), 
    ]


# 三条守则的文字，和 get_rule_state_list 一一对应
static func get_rule_text_list() -> Array:
    return [RULE_TEXT_ONE, RULE_TEXT_TWO, RULE_TEXT_THREE]


static func is_village_rule_broken(_country_code: String, _location_code: String) -> bool:
    return get_rule_state_list(_country_code, _location_code).has(RULE_STATE_ENUM.BROKEN)


# 国王对你的关系数值（界面和判据用同一个）
static func get_king_relation_value(_country_code: String) -> int:
    var _king_hero_uid: String = GlobalCountryData.get_king_uid_by_country_code(_country_code)
    if StringUtils.is_empty(_king_hero_uid):
        return 0
    return SoldierUtils.get_player_relation_value_int(_king_hero_uid)


# ---------------------------------------------------------------- 关系基线

static func get_king_relation_map() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    var _map = _data.get(KEY_KING_RELATION_BY_COUNTRY)
    if not (_map is Dictionary):
        _map = {}
        _data[KEY_KING_RELATION_BY_COUNTRY] = _map
    return _map


static func has_king_relation_record(_country_code: String) -> bool:
    if StringUtils.is_empty(_country_code):
        return false
    return get_king_relation_map().has(_country_code)


static func get_king_relation_record(_country_code: String) -> int:
    if StringUtils.is_empty(_country_code):
        return 0
    return int(get_king_relation_map().get(_country_code, 0))


# 买村当天写基线；之后每天判完再把今日值写回
static func set_king_relation_record(_country_code: String, _value: int) -> void:
    if StringUtils.is_empty(_country_code):
        return
    get_king_relation_map()[_country_code] = int(_value)


# ---------------------------------------------------------------- 每日检查
#
# 挂在 EconomyJoinUtils.on_day_pass() 的「同一天只查一次」早退之后。
# 只查还在玩家手里的买下的村: 退国流程现成会把村还给国王，不用这里再收。
static func on_day_pass_village_rules() -> void:
    var _map: Dictionary = get_bought_village_map()
    if _map.is_empty():
        return

    var _player_fief_list: Array = SoldierUtils.get_player_fief_code_list()
    for _country_code: String in _map.keys():
        var _location_code: String = str(_map.get(_country_code, ""))
        if StringUtils.is_empty(_location_code):
            continue
        if not _player_fief_list.has(_location_code):
            continue

        # 先按旧基线判，再把今日值写回
        var _broken: bool = is_village_rule_broken(_country_code, _location_code)
        set_king_relation_record(_country_code, get_king_relation_value(_country_code))

        if _broken:
            take_back_bought_village(_country_code, _location_code)


# 国王收回买下的村: 只收这一座，走现成的 _capture_village_to_lord（消息走「国王收回了 XX 村」）
static func take_back_bought_village(_country_code: String, _location_code: String) -> void:
    if StringUtils.is_empty(_country_code) or StringUtils.is_empty(_location_code):
        return
    var _king_hero_uid: String = GlobalCountryData.get_king_uid_by_country_code(_country_code)
    # 查不到国王就不收，免得把村弄成无主
    if StringUtils.is_empty(_king_hero_uid):
        return
    DialogueCustomUtils._capture_village_to_lord(
        _location_code, _king_hero_uid, _country_code, true
    )

