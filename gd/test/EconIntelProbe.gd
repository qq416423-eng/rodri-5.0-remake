# 经营支柱 第三轮：行情情报四种来源的实测探针（只读生产代码，不改任何生产逻辑）
#
# 起真实大世界（MWorldScene），用真实据点数据、真实货架刷新、真实村庄节点，
# 把老板娘 / 商队 / 村民三条来源的真实推荐结果全部打印出来。
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path . res://tscn/test/EconIntelProbe.tscn > /tmp/intel_probe.log 2>&1
extends Node

const FORGOTTEN_WATER_UID: String = "commodity_0032"
const PROBE_DAY: float = 40.0
const BAG_STACK: int = 20
const NORMAL_GOODS_COUNT: int = 6
const VILLAGER_MIN_COUNT: int = 8

var _mworld: Node = null
var _normal_goods: Array = []
var _city_codes: Array = []
var _village_codes: Array = []

# 证据累计
var _texts: Array = []
var _sell_targets: Array = []
var _unknown_hits: Array = []
var _village_sell_hits: Array = []
var _villager_texts: Dictionary = {}
var _convoy_forgotten_hits: Array = []
var _tavern_forgotten_hits: Array = []
var _bag_variant_rows: Array = []


func _ready() -> void :
    await _setup_world()
    if _mworld == null:
        print("PROBE_ABORT 大世界没起来，后面全部作废")
        get_tree().quit(1)
        return

    _collect_locations()
    _section_env()
    _section_grocery_list()
    _section_tavern_normal_bag()
    _section_exhaustive_scan()
    _section_diagnose()
    _section_bag_variants()
    _section_convoy()
    _section_villager()
    _section_new_rules()
    _section_verdicts()

    print("ECON_INTEL_PROBE_DONE")
    get_tree().quit(0)


# ------------------------------------------------------------------ 起世界

func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "探针"
    WSData.init_player(_character)
    WSData.system_counter = PROBE_DAY
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame

    # 停掉世界时钟，价格和日期都由探针自己控制
    _mworld.mw_clock_and_day_light_controller_node.stop()

    # 大世界起来之后再统一把日期定在第 40 天，并把每个据点的货架 / 钱按真实规则刷一遍
    WSData.system_counter = PROBE_DAY
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])


func _collect_locations() -> void :
    _city_codes = []
    _village_codes = []
    for _code: String in WSLocationData.city_data.keys():
        var _type: String = str(WSLocationData.get_city_data(_code).get("type", ""))
        if _type == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            _city_codes.append(_code)
        elif _type == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _village_codes.append(_code)
    _city_codes.sort()
    _village_codes.sort()

    _normal_goods = []
    var _all_uid: Array = []
    for _uid: String in GlobalBsPart.bs_part_dic.keys():
        if not GoodsUtils.is_commodity(_uid):
            continue
        if EconomyPriceUtils.get_goods_base_price(_uid) <= 0:
            continue
        if _uid == FORGOTTEN_WATER_UID:
            continue
        _all_uid.append(_uid)
    _all_uid.sort()
    for _index in range(min(NORMAL_GOODS_COUNT, _all_uid.size())):
        _normal_goods.append(_all_uid[_index])


# ------------------------------------------------------------------ 工具

func _set_bag(_uid_list: Array, _count: int) -> void :
    var _goods: Array = []
    for _uid: String in _uid_list:
        _goods.append({"item": {"uid": _uid}, "count": _count})
    WSData.player_data["goods"] = _goods


func _bag_desc() -> String:
    var _parts: Array = []
    for _bag_json in WSData.get_player_goods():
        if not (_bag_json is Dictionary):
            continue
        var _item = _bag_json.get("item")
        if not (_item is Dictionary):
            continue
        _parts.append(str(_item.get("uid", "")) + "x" + str(int(_bag_json.get("count", 0))))
    return ",".join(_parts)


func _loc_name(_code: String) -> String:
    return WSLocationData.get_location_name(_code)


func _loc_label(_code: String) -> String:
    if _code.is_empty():
        return "（空代码/没推荐）"
    return WSLocationData.get_location_name(_code)


func _loc_type(_code: String) -> String:
    return str(WSLocationData.get_city_data(_code).get("type", ""))


func _loc_money(_code: String) -> int:
    return int(WSLocationData.get_city_data(_code).get("money_grocery", 0))


func _loc_shelf_count(_code: String) -> int:
    var _shelf = WSLocationData.get_city_data(_code).get("goods_grocery", [])
    if _shelf is Array:
        return _shelf.size()
    return 0


func _in_system_data(_code: String) -> bool:
    return WSLocationData.CITY_SYSTEM_DATA.has(_code)


func _is_village(_code: String) -> bool:
    return _loc_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE


func _intel_json(_list: Array) -> String:
    if _list.is_empty():
        return "（空）"
    return JSON.stringify(_list[0])


func _note_text(_tag: String, _text: String) -> void :
    _texts.append({"tag": _tag, "text": _text})
    if _text.contains("未知地点"):
        _unknown_hits.append(_tag + " -> " + _text)


func _clear_econ() -> void :
    WSData.economy_data = {}


# 问一次老板娘：返回 {can_buy, buy_entry, buy_text, can_sell, sell_entry, sell_text}
func _probe_tavern(_current: String) -> Dictionary:
    GlobalTempData.set_current_location_code(_current)

    _clear_econ()
    var _can_buy: bool = not DialogueCustomUtils.tavern_check_price_tip_in_cooldown()
    DialogueCustomUtils.tavern_generate_price_tip()
    var _buy_text: String = DialogueCustomUtils.tavern_get_price_tip_text()
    var _buy_list: Array = EconomyIntelUtils.get_intel_list().duplicate(true)

    _clear_econ()
    var _can_sell: bool = DialogueCustomUtils.tavern_check_can_deep_inquire()
    DialogueCustomUtils.tavern_generate_deep_price_tip()
    var _sell_text: String = DialogueCustomUtils.tavern_get_deep_price_tip_text()
    var _sell_list: Array = EconomyIntelUtils.get_intel_list().duplicate(true)

    return {
        "can_buy": _can_buy,
        "buy_list": _buy_list,
        "buy_text": _buy_text,
        "can_sell": _can_sell,
        "sell_list": _sell_list,
        "sell_text": _sell_text,
    }


# 问一次商队：返回 {can, text, intel_list}
# 问一次商队：返回 {can, text, state, intel_list}
# 第四轮：需要队伍 uid（intel_ask 的键）；不传就按来源城拼一个固定的，方便逐城对比
func _probe_convoy(_origin_code: String, _uid: String = "", _reset: bool = true) -> Dictionary:
    var _team_uid: String = _uid
    if _team_uid == "":
        _team_uid = "probe_convoy_" + _origin_code
    GlobalTempData.b_team_dialogue_info = {"uid": _team_uid, "origin_location_code": _origin_code}
    if _reset:
        _clear_econ()
    var _can: bool = DialogueCustomUtils.can_ask_convoy_market()
    var _text: String = DialogueCustomUtils.convoy_market_direct_text()
    var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
        EconomyIntelConstants.ASK_KIND_CONVOY
    )
    var _list: Array = EconomyIntelUtils.get_intel_list().duplicate(true)
    return {"can": _can, "text": _text, "state": _state, "intel_list": _list}


# 问一次村民：返回 {can, text, intel_list, owner}
# 问一次村民：返回 {can, text, state, intel_list, owner}
func _probe_villager(_village_code: String, _uid: String = "", _reset: bool = true) -> Dictionary:
    var _team_uid: String = _uid
    if _team_uid == "":
        _team_uid = "probe_villager_" + _village_code
    GlobalTempData.b_team_dialogue_info = {"uid": _team_uid, "origin_location_code": _village_code}
    if _reset:
        _clear_econ()
    var _owner: String = DialogueCustomUtils._econ_intel_village_owner_code(_village_code)
    var _can: bool = DialogueCustomUtils.can_ask_villager_market()
    var _text: String = DialogueCustomUtils.villager_market_direct_text()
    var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(
        EconomyIntelConstants.ASK_KIND_VILLAGER
    )
    var _list: Array = EconomyIntelUtils.get_intel_list().duplicate(true)
    return {"can": _can, "text": _text, "state": _state, "intel_list": _list, "owner": _owner}


func _entry_field(_list: Array, _field: String, _default: String = "") -> String:
    if _list.is_empty() or not (_list[0] is Dictionary):
        return _default
    return str(_list[0].get(_field, _default))


func _entry_price(_list: Array) -> int:
    if _list.is_empty() or not (_list[0] is Dictionary):
        return -999
    return int(_list[0].get("price", -999))


# ------------------------------------------------------------------ 0. 环境

func _section_env() -> void :
    print("")
    print("=== 0. 探针环境 ===")
    print("ENV 大世界已起 MWorldScene, 据点总数=", WSLocationData.city_data.size())
    print("ENV 城=", _city_codes.size(), " 村=", _village_codes.size())
    print("ENV 系统天数=", int(WSData.system_counter), " 玩家钱=", WSData.get_player_money())
    print("ENV 普通商品（探针用）=", ",".join(_normal_goods))
    print("ENV 遗忘之水=", FORGOTTEN_WATER_UID, " 名字=", EconomyPriceUtils.get_goods_name(FORGOTTEN_WATER_UID),
        " 原价=", EconomyPriceUtils.get_goods_base_price(FORGOTTEN_WATER_UID),
        " is_commodity=", GoodsUtils.is_commodity(FORGOTTEN_WATER_UID))
    print("ENV 村庄节点数=", _count_village_nodes())


func _count_village_nodes() -> int:
    var _count: int = 0
    for _code: String in _village_codes:
        if GlobalLocationData.get_location_node(_code) != null:
            _count += 1
    return _count


# ------------------------------------------------------------------ 1. 有杂货铺的据点

func _section_grocery_list() -> void :
    print("")
    print("=== 1. 有杂货铺的据点（get_grocery_location_code_list）===")
    var _list: Array = EconomyPriceUtils.get_grocery_location_code_list()
    var _by_type: Dictionary = {}
    for _code: String in _list:
        var _type: String = _loc_type(_code)
        _by_type[_type] = int(_by_type.get(_type, 0)) + 1
    print("GL 总数=", _list.size(), " 按类型=", JSON.stringify(_by_type))

    for _code: String in _list:
        print(
            "GL code=", _code,
            " name=", _loc_name(_code),
            " type=", _loc_type(_code),
            " 在CITY_SYSTEM_DATA=", _in_system_data(_code),
            " money_grocery=", _loc_money(_code),
            " 货架条数=", _loc_shelf_count(_code),
            " has_grocery=", EconomyPriceUtils.has_grocery(_code)
        )


# ------------------------------------------------------------------ 2. 老板娘（正常背包）

func _section_tavern_normal_bag() -> void :
    print("")
    print("=== 2. 老板娘：每座城当当前据点（背包=", _normal_goods.size(), "种普通商品 x", BAG_STACK, "）===")
    _set_bag(_normal_goods, BAG_STACK)
    print("BAG ", _bag_desc())

    for _code: String in _city_codes:
        var _r: Dictionary = _probe_tavern(_code)
        print("")
        print("TAVERN 当前据点=", _code, " ", _loc_name(_code), " type=", _loc_type(_code),
            " money_grocery=", _loc_money(_code))

        var _buy_list: Array = _r["buy_list"]
        var _buy_code: String = _entry_field(_buy_list, "location_code")
        print("  进货 能问=", _r["can_buy"],
            " 目标=", _buy_code, " ", _loc_label(_buy_code),
            " 目标类型=", _loc_type(_buy_code),
            " 目标在CITY_SYSTEM_DATA=", _in_system_data(_buy_code),
            " 货=", _entry_field(_buy_list, "commodity_uid"),
            " 价=", _entry_price(_buy_list))
        print("  进货 情报条目=", _intel_json(_buy_list))
        print("  进货 回话=", _r["buy_text"])
        _note_text("老板娘进货@" + _code, str(_r["buy_text"]))
        if not _buy_code.is_empty():
            _sell_targets.append(_buy_code)

        var _sell_list: Array = _r["sell_list"]
        var _sell_code: String = _entry_field(_sell_list, "location_code")
        print("  销路 能问=", _r["can_sell"],
            " 目标=", _sell_code, " ", _loc_label(_sell_code),
            " 目标类型=", _loc_type(_sell_code),
            " 目标在CITY_SYSTEM_DATA=", _in_system_data(_sell_code),
            " 目标money_grocery=", _loc_money(_sell_code),
            " 货=", _entry_field(_sell_list, "commodity_uid"),
            " 价=", _entry_price(_sell_list))
        print("  销路 情报条目=", _intel_json(_sell_list))
        print("  销路 回话=", _r["sell_text"])
        _note_text("老板娘销路@" + _code, str(_r["sell_text"]))
        if not _sell_code.is_empty():
            _sell_targets.append(_sell_code)
            if _is_village(_sell_code):
                _village_sell_hits.append(
                    "老板娘销路@" + _code + " 推荐了村庄 " + _sell_code + " " + _loc_name(_sell_code)
                    + " money_grocery=" + str(_loc_money(_sell_code))
                )


# ------------------------------------------------------------------ 3. 换背包：只有遗忘之水 / 遗忘之水 + 3 种普通

func _section_bag_variants() -> void :
    print("")
    print("=== 3. 换背包：只有遗忘之水 / 遗忘之水 + 3 种普通商品 ===")
    var _three: Array = []
    for _index in range(min(3, _normal_goods.size())):
        _three.append(_normal_goods[_index])

    var _cases: Array = [
        ["遗忘之水x10", [FORGOTTEN_WATER_UID], 10],
        ["遗忘之水x10+3种普通x20", [FORGOTTEN_WATER_UID] + _three, BAG_STACK],
    ]

    for _case: Array in _cases:
        var _label: String = str(_case[0])
        var _uids: Array = _case[1]
        var _count: int = int(_case[2])
        _set_bag(_uids, _count)
        print("")
        print("BAG-VARIANT ", _label, " 实际背包=", _bag_desc())

        for _code: String in _city_codes:
            var _r: Dictionary = _probe_tavern(_code)
            var _buy_list: Array = _r["buy_list"]
            var _sell_list: Array = _r["sell_list"]
            var _buy_code: String = _entry_field(_buy_list, "location_code")
            var _sell_code: String = _entry_field(_sell_list, "location_code")
            print("  当前=", _code, " ", _loc_label(_code),
                " | 进货: ", _r["buy_text"],
                " | 进货目标=", _buy_code, " ", _loc_label(_buy_code),
                " 货=", _entry_field(_buy_list, "commodity_uid"),
                " 价=", _entry_price(_buy_list))
            print("  当前=", _code, " ", _loc_label(_code),
                " | 销路: ", _r["sell_text"],
                " | 销路目标=", _sell_code, " ", _loc_label(_sell_code),
                " 类型=", _loc_type(_sell_code),
                " 货=", _entry_field(_sell_list, "commodity_uid"),
                " 价=", _entry_price(_sell_list))
            _note_text("老板娘进货变体[" + _label + "]@" + _code, str(_r["buy_text"]))
            _note_text("老板娘销路变体[" + _label + "]@" + _code, str(_r["sell_text"]))
            if _entry_field(_buy_list, "commodity_uid") == FORGOTTEN_WATER_UID:
                _tavern_forgotten_hits.append("进货[" + _label + "]@" + _code + " -> " + str(_r["buy_text"]))
            if _entry_field(_sell_list, "commodity_uid") == FORGOTTEN_WATER_UID:
                _tavern_forgotten_hits.append("销路[" + _label + "]@" + _code + " -> " + str(_r["sell_text"]))
            if not _sell_code.is_empty():
                _sell_targets.append(_sell_code)
                if _is_village(_sell_code):
                    _village_sell_hits.append(
                        "老板娘销路[" + _label + "]@" + _code + " 推荐了村庄 " + _sell_code
                        + " " + _loc_name(_sell_code) + " money_grocery=" + str(_loc_money(_sell_code))
                    )

            # 同背包下商队从这座城来
            var _c: Dictionary = _probe_convoy(_code)
            print("  当前=", _code, " 商队(来源=本城) 能问=", _c["can"], " 回话=", _c["text"],
                " 情报=", _intel_json(_c["intel_list"]))
            _note_text("商队变体[" + _label + "]@" + _code, str(_c["text"]))
            if str(_c["text"]).contains(EconomyPriceUtils.get_goods_name(FORGOTTEN_WATER_UID)):
                _convoy_forgotten_hits.append("商队[" + _label + "]@" + _code + " -> " + str(_c["text"]))


# ------------------------------------------------------------------ 4. 商队：3 城 + 3 村

func _section_convoy() -> void :
    print("")
    print("=== 4. 商队：origin 依次设成 3 座城 + 3 个村庄（背包=6种普通商品x20）===")
    _set_bag(_normal_goods, BAG_STACK)
    print("BAG ", _bag_desc())

    var _origins: Array = []
    for _index in range(min(3, _city_codes.size())):
        _origins.append(_city_codes[_index])
    for _index in range(min(3, _village_codes.size())):
        _origins.append(_village_codes[_index])

    for _code: String in _origins:
        var _r: Dictionary = _probe_convoy(_code)
        print("CONVOY 来源=", _code, " ", _loc_name(_code),
            " 类型=", _loc_type(_code),
            " 在CITY_SYSTEM_DATA=", _in_system_data(_code),
            " money_grocery=", _loc_money(_code),
            " 能问=", _r["can"])
        print("  情报条目=", _intel_json(_r["intel_list"]))
        print("  回话=", _r["text"])
        _note_text("商队@" + _code, str(_r["text"]))


# ------------------------------------------------------------------ 5. 村民：所有村庄

func _section_villager() -> void :
    print("")
    print("=== 5. 村民：逐村实测（背包=6种普通商品x20）===")
    _set_bag(_normal_goods, BAG_STACK)
    print("BAG ", _bag_desc())

    var _owner_to_texts: Dictionary = {}
    var _index: int = 0
    for _vcode: String in _village_codes:
        var _r: Dictionary = _probe_villager(_vcode)
        var _owner: String = str(_r["owner"])
        _villager_texts[_vcode] = str(_r["text"])
        if not _owner_to_texts.has(_owner):
            _owner_to_texts[_owner] = []
        _owner_to_texts[_owner].append(str(_r["text"]))

        # 前 8 个村打印完整细节，后面只打一行摘要（控制输出量）
        if _index < VILLAGER_MIN_COUNT:
            print("VILLAGER#", _index + 1, " 村=", _vcode, " ", _loc_name(_vcode),
                " 所属城(_econ_intel_village_owner_code)=", _owner,
                " 所属城名=", _loc_name(_owner),
                " 所属城是真据点=", WSLocationData.city_data.has(_owner),
                " 所属城在CITY_SYSTEM_DATA=", _in_system_data(_owner),
                " 所属城有杂货铺=", EconomyPriceUtils.has_grocery(_owner),
                " 所属城money_grocery=", _loc_money(_owner),
                " 能问=", _r["can"])
            print("  情报条目=", _intel_json(_r["intel_list"]))
            print("  回话=", _r["text"])
        else:
            print("VILLAGER 村=", _vcode, " ", _loc_name(_vcode), " 所属城=", _owner,
                " 所属城有杂货铺=", EconomyPriceUtils.has_grocery(_owner), " 回话=", _r["text"])
        _note_text("村民@" + _vcode, str(_r["text"]))
        _index += 1

    # 同一座城下的两个不同村，答案是否一样
    print("")
    print("--- 5b. 同一座城下的多个村，答案是否一样 ---")
    var _pair_found: bool = false
    var _owner_keys: Array = _owner_to_texts.keys()
    _owner_keys.sort()
    var _groups_printed: int = 0
    for _owner: String in _owner_keys:
        var _list: Array = _owner_to_texts[_owner]
        if _list.size() < 2:
            continue
        var _distinct: Array = []
        for _text: String in _list:
            if not _distinct.has(_text):
                _distinct.append(_text)
        var _pair_villages: Array = []
        for _vcode: String in _villager_texts.keys():
            if str(_probe_owner(_vcode)) == _owner and _pair_villages.size() < 2:
                _pair_villages.append(_vcode)
        print("同城对比 所属城=", _owner, " ", _loc_name(_owner),
            " 村数=", _list.size(), " 不同答案数=", _distinct.size())
        print("  样本村=", ",".join(_pair_villages))
        for _text: String in _distinct:
            print("  答案=", _text)
        _pair_found = true
        _groups_printed += 1
        if _groups_printed >= 3:
            break
    if not _pair_found:
        print("同城对比 没找到两个同属一城的村")

    var _all_distinct: Array = []
    for _vcode: String in _villager_texts.keys():
        var _text: String = str(_villager_texts[_vcode])
        if not _all_distinct.has(_text):
            _all_distinct.append(_text)
    print("")
    print("村民总览 村数=", _villager_texts.size(), " 不同答案数=", _all_distinct.size())
    for _text: String in _all_distinct:
        print("  答案样本=", _text)


func _probe_owner(_vcode: String) -> String:
    return DialogueCustomUtils._econ_intel_village_owner_code(_vcode)


# ------------------------------------------------------------------ 6. 判定

func _section_verdicts() -> void :
    print("")
    print("=== 6. 四个现象的判定 ===")

    # 现象1：未知地点
    print("")
    print("--- 现象1：酒馆老板娘说「未知地点」 ---")
    print("P1 未知地点出现次数=", _unknown_hits.size())
    if _unknown_hits.is_empty():
        print("P1 判定=没出现")
    else:
        print("P1 判定=出现")
        var _shown: int = 0
        for _line: String in _unknown_hits:
            if _shown >= 12:
                print("P1 ……共 ", _unknown_hits.size(), " 条，上面只列前 12 条")
                break
            print("P1 原文=", _line)
            _shown += 1
    print("P1 直接查名字 MWCity0009 -> ", _loc_name("MWCity0009"),
        " 在city_data=", WSLocationData.city_data.has("MWCity0009"),
        " 在CITY_SYSTEM_DATA=", _in_system_data("MWCity0009"))

    # 现象2：销路推荐村庄
    print("")
    print("--- 现象2：问她哪里可以卖，她推荐了村子 ---")
    print("P2 销路/进货目标里出现村庄的次数=", _village_sell_hits.size())
    if _village_sell_hits.is_empty():
        print("P2 判定=没出现")
    else:
        print("P2 判定=出现")
        for _line: String in _village_sell_hits:
            print("P2 原文=", _line)

    # 现象3：商队推荐遗忘之水
    print("")
    print("--- 现象3：商队推荐「遗忘之水」 ---")
    print("P3 商队回话里出现遗忘之水的次数=", _convoy_forgotten_hits.size())
    print("P3 老板娘回话里出现遗忘之水的次数=", _tavern_forgotten_hits.size())
    if _convoy_forgotten_hits.is_empty():
        print("P3 判定=没出现")
    else:
        print("P3 判定=出现")
        for _line: String in _convoy_forgotten_hits:
            print("P3 原文=", _line)
    for _line: String in _tavern_forgotten_hits:
        print("P3 老板娘原文=", _line)

    # 现象4：村民推荐都一样
    print("")
    print("--- 现象4：村民推荐的都一样 ---")
    # 现象4（第四轮口径）：同一支队伍当天锁定、不同队伍各自随机、付费版本正确
    var _lock_bad: int = 0
    var _paid_bad: int = 0
    var _paid_checked: int = 0
    var _team_diff: int = 0
    var _probe_total: int = 0
    var _distinct: Array = []
    for _vcode: String in _village_codes:
        var _uid: String = "p4_" + _vcode
        var _r1: Dictionary = _probe_villager(_vcode, _uid, true)
        var _r2: Dictionary = _probe_villager(_vcode, _uid, false)
        _probe_total += 1
        if str(_r1["text"]) != str(_r2["text"]):
            _lock_bad += 1
        if not _distinct.has(str(_r1["text"])):
            _distinct.append(str(_r1["text"]))
        # 付费后一定给正确版本（必须在换另一支队伍之前验：换队伍会清掉 intel_ask）
        var _state: Dictionary = _r2["state"]
        if not _state.is_empty():
            _paid_checked += 1
            WSData.update_money(1000, false)
            DialogueCustomUtils.villager_market_paid_fee_text()
            DialogueCustomUtils.villager_market_paid_pay()
            var _paid_text: String = DialogueCustomUtils.villager_market_paid_text()
            var _real_hint: String = str(_state.get("real_hint", ""))
            if not _paid_text.contains(_real_hint):
                _paid_bad += 1
        # 另一支队伍同村同天：各自随机，允许碰巧一样，只统计有多少不一样
        var _r3: Dictionary = _probe_villager(_vcode, _uid + "_b", true)
        if str(_r3["text"]) != str(_r1["text"]):
            _team_diff += 1

    print("P4 村民队伍数=", _probe_total, " 当天说法变了的=", _lock_bad,
        " 付费验过的=", _paid_checked, " 付费版本不对的=", _paid_bad)
    print("P4 同一村两支队伍答案不同的村数=", _team_diff, "/", _probe_total)
    print("P4 不同答案数=", _distinct.size())
    if _lock_bad == 0 and _paid_bad == 0 and _paid_checked > 0:
        print("P4 判定=没出现（同一队伍当天锁定、付费版本正确）")
    else:
        print("P4 判定=出现（有队伍当天说法变了 / 付费版本不对）")
    for _text: String in _distinct:
        print("P4 答案样本=", _text)

    # 6.6 汇总
    print("")
    print("--- 6.6 汇总 ---")
    var _village_in_sell: bool = false
    for _code: String in _sell_targets:
        if _is_village(_code):
            _village_in_sell = true
            break
    print("SUM 推荐目标里出现村庄代码=", _village_in_sell)
    print("SUM 推荐目标里出现「未知地点」=", not _unknown_hits.is_empty())
    var _owner_report: Array = []
    for _vcode: String in _village_codes:
        var _owner: String = str(_probe_owner(_vcode))
        _owner_report.append(_vcode + "->" + _owner + "(" + _loc_name(_owner) + ")")
    print("SUM 村民所属城代码全量=", " ".join(_owner_report))
    var _bad_owner: Array = []
    for _vcode: String in _village_codes:
        var _owner: String = str(_probe_owner(_vcode))
        if not WSLocationData.city_data.has(_owner):
            _bad_owner.append(_vcode + "->" + _owner)
    print("SUM 所属城不是真实据点代码的村=", _bad_owner.size(), " ", ",".join(_bad_owner))
    print("SUM 文本里出现「未知地点」的记录数=", _unknown_hits.size())


# ------------------------------------------------------------------ 2b. 穷举扫描
# 单商品背包 × 每座城，逐货问一次老板娘，看销路 / 进货的推荐目标到底落在哪种据点。
# 这样能回答「推荐村子」到底在什么条件下发生，而不是只碰运气看一个背包。
func _section_exhaustive_scan() -> void :
    print("")
    print("=== 2b. 穷举：单商品背包 × 每座城（真实调老板娘） ===")
    var _commodities: Array = []
    for _uid: String in GlobalBsPart.bs_part_dic.keys():
        if not GoodsUtils.is_commodity(_uid):
            continue
        if EconomyPriceUtils.get_goods_base_price(_uid) <= 0:
            continue
        _commodities.append(_uid)
    _commodities.sort()
    print("SCAN 商品数=", _commodities.size(), " 城数=", _city_codes.size())

    var _sell_village: Array = []
    var _sell_unknown: Array = []
    var _buy_village: Array = []
    var _buy_unknown: Array = []
    var _sell_total: int = 0
    var _buy_total: int = 0

    for _uid: String in _commodities:
        _set_bag([_uid], BAG_STACK)
        for _current: String in _city_codes:
            var _r: Dictionary = _probe_tavern(_current)
            var _sell_list: Array = _r["sell_list"]
            var _buy_list: Array = _r["buy_list"]

            if not _sell_list.is_empty():
                _sell_total += 1
                var _code: String = _entry_field(_sell_list, "location_code")
                var _line: String = "当前=" + _current + " 货=" + _uid + "(" + EconomyPriceUtils.get_goods_name(_uid) \
                    + ") 目标=" + _code + " " + _loc_label(_code) + " 类型=" + _loc_type(_code) \
                    + " money_grocery=" + str(_loc_money(_code)) + " 回话=" + str(_r["sell_text"])
                if _is_village(_code):
                    _sell_village.append(_line)
                    _village_sell_hits.append(_line)
                if _loc_name(_code) == "未知地点":
                    _sell_unknown.append(_line)
                    _unknown_hits.append(_line)
                _sell_targets.append(_code)

            if not _buy_list.is_empty():
                _buy_total += 1
                var _bcode: String = _entry_field(_buy_list, "location_code")
                var _bline: String = "当前=" + _current + " 货=" + _uid + "(" + EconomyPriceUtils.get_goods_name(_uid) \
                    + ") 目标=" + _bcode + " " + _loc_label(_bcode) + " 类型=" + _loc_type(_bcode) \
                    + " 回话=" + str(_r["buy_text"])
                if _is_village(_bcode):
                    _buy_village.append(_bline)
                if _loc_name(_bcode) == "未知地点":
                    _buy_unknown.append(_bline)
                    _unknown_hits.append(_bline)
                _sell_targets.append(_bcode)

    print("SCAN 有销路推荐的情况=", _sell_total, " 其中目标=村庄=", _sell_village.size(),
        " 目标=未知地点=", _sell_unknown.size())
    print("SCAN 有进货推荐的情况=", _buy_total, " 其中目标=村庄=", _buy_village.size(),
        " 目标=未知地点=", _buy_unknown.size())

    print("--- 2b-1 销路推荐目标是村庄的全部情况 ---")
    _print_capped(_sell_village, "SCAN-SELL-VILLAGE")
    print("--- 2b-2 销路推荐目标是「未知地点」的全部情况 ---")
    _print_capped(_sell_unknown, "SCAN-SELL-UNKNOWN")
    print("--- 2b-3 进货推荐目标是村庄的全部情况 ---")
    _print_capped(_buy_village, "SCAN-BUY-VILLAGE")
    print("--- 2b-4 进货推荐目标是「未知地点」的全部情况 ---")
    _print_capped(_buy_unknown, "SCAN-BUY-UNKNOWN")


func _print_capped(_list: Array, _tag: String) -> void :
    var _limit: int = 30
    if _list.is_empty():
        print(_tag, " （无）")
        return
    var _index: int = 0
    for _line: String in _list:
        if _index >= _limit:
            print(_tag, " ……共 ", _list.size(), " 条，只打印前 ", _limit, " 条")
            break
        print(_tag, " ", _line)
        _index += 1


# ------------------------------------------------------------------ 2c. 针对性诊断
# 把「为什么是它」算给读者看：比例、排序、有没有杂货铺、钱够不够。
func _section_diagnose() -> void :
    print("")
    print("=== 2c. 针对性诊断 ===")

    # 2c-1 销路推荐落在村庄：把完整候选表（不截断）打出来，看村庄凭什么赢
    _set_bag(["food_0028"], BAG_STACK)
    print("--- 2c-1 精致白糖 food_0028 从 MWCity0001 出发，销路候选全表（按比例从高到低） ---")
    var _local_ratio: float = EconomyPriceUtils.get_location_price_ratio("MWCity0001", "food_0028", 1)
    print("  本地(MWCity0001)卖出比例=", _local_ratio,
        " 门槛=", _local_ratio * (1.0 + EconomyConfig.PRICE_INFO_MIN_DIFF_RATIO))
    var _all: Array = EconomyPriceUtils.get_best_sell_location_list("MWCity0001", "food_0028", 0)
    print("  候选条数=", _all.size())
    var _shown: int = 0
    for _item in _all:
        if _shown >= 8:
            break
        var _code: String = str(_item.get("location_code", ""))
        print("  候选 ", _shown + 1, " code=", _code, " ", _loc_label(_code),
            " 类型=", _loc_type(_code),
            " 比例=", float(_item.get("ratio", 0.0)),
            " 卖价=", int(_item.get("sell_price", 0)),
            " money_grocery=", _loc_money(_code),
            " 有杂货铺=", EconomyPriceUtils.has_grocery(_code))
        _shown += 1

    # 2c-2 遗忘之水在各据点的比例（商队按最大比例挑货）
    print("--- 2c-2 遗忘之水 commodity_0032 在各据点的价格比例 ---")
    var _ratios: Array = []
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        _ratios.append(_code + "=" + str(EconomyPriceUtils.get_location_price_ratio(_code, FORGOTTEN_WATER_UID)))
    print("  比例全表（", _ratios.size(), " 个据点）：", " ".join(_ratios))
    print("  商队判据：max(比例) >= 1.0 就说「卖」。最大比例=",
        _max_ratio(FORGOTTEN_WATER_UID))

    # 2c-3 未知地点：MWCity0009 到底缺什么
    print("--- 2c-3 MWCity0009 为什么叫「未知地点」 ---")
    var _cd: Dictionary = WSLocationData.get_city_data("MWCity0009")
    print("  city_data 里有 name 字段=", _cd.has("name"), " 值=", str(_cd.get("name", "")),
        " type=", str(_cd.get("type", "")))
    print("  CITY_SYSTEM_DATA 里有这个代码=", WSLocationData.CITY_SYSTEM_DATA.has("MWCity0009"))
    print("  get_location_name 返回=", WSLocationData.get_location_name("MWCity0009"))
    print("  它有杂货铺=", EconomyPriceUtils.has_grocery("MWCity0009"),
        " money_grocery=", _loc_money("MWCity0009"),
        " 特产数=", (WSLocationData.get_city_data("MWCity0009").get("specialty_grocery", {}) as Dictionary).size())
    print("  铁矿石 commodity_0001 在它那儿的买入比例=", EconomyPriceUtils.get_location_price_ratio("MWCity0009", "commodity_0001"),
        " 在 MWCity0004 的买入比例=", EconomyPriceUtils.get_location_price_ratio("MWCity0004", "commodity_0001"))

    # 2c-4 村民推荐的城堡有没有杂货铺
    print("--- 2c-4 村民推荐的「所属城」里有几座没杂货铺 ---")
    var _no_grocery: Array = []
    var _owners: Array = []
    for _vcode: String in _village_codes:
        var _owner: String = str(_probe_owner(_vcode))
        if _owners.has(_owner):
            continue
        _owners.append(_owner)
        if not EconomyPriceUtils.has_grocery(_owner):
            _no_grocery.append(_owner + "(" + _loc_name(_owner) + ")")
    print("  村民能提到的城/堡总数=", _owners.size(), " 其中没杂货铺=", _no_grocery.size(), " ", ",".join(_no_grocery))


func _max_ratio(_uid: String) -> float:
    var _best: float = -1.0
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_code, _uid)
        if _ratio > _best:
            _best = _ratio
    return _best


# ------------------------------------------------------------------ 7. 修复后的新规则自查
# 逐条实跑验证第三轮修掉的四条规则：
#   销路只推城市、买卖都要货架上有货、遗忘之水不进推荐、商队只说明显偏离 1.0 的、
#   村民按种子挑且不出现城堡、价牌只挂在城市上。
func _section_new_rules() -> void :
    print("")
    print("=== 7. 修复后的新规则自查 ===")

    # 7-1 销路只推城市；买卖候选的货架条件都成立；名字都解析得出来
    var _all_uid: Array = []
    for _uid: String in GlobalBsPart.bs_part_dic.keys():
        if not GoodsUtils.is_commodity(_uid):
            continue
        if EconomyPriceUtils.get_goods_base_price(_uid) <= 0:
            continue
        if EconomyIntelConstants.INTEL_EXCLUDED_GOODS_UID_LIST.has(_uid):
            continue
        _all_uid.append(_uid)
    _all_uid.sort()

    var _bad_sell_type: Array = []
    var _bad_sell_shelf: Array = []
    var _bad_buy_shelf: Array = []
    var _bad_name: Array = []
    var _sell_total: int = 0
    var _buy_total: int = 0
    for _uid: String in _all_uid:
        for _current: String in _city_codes:
            for _item in EconomyPriceUtils.get_best_sell_location_list(_current, _uid, 0):
                _sell_total += 1
                var _code: String = str(_item.get("location_code", ""))
                if _loc_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
                    _bad_sell_type.append(_current + "->" + _code + " 货=" + _uid + " 类型=" + _loc_type(_code))
                if not LocationUtils.has_real_grocery_price(_code, _uid):
                    _bad_sell_shelf.append(_current + "->" + _code + " 货=" + _uid)
                if str(_item.get("name", "")) == WSLocationData.UNKNOWN_LOCATION_NAME:
                    _bad_name.append(_current + "->" + _code)
            for _item in EconomyPriceUtils.get_best_buy_location_list(_current, _uid, 0):
                _buy_total += 1
                var _bcode: String = str(_item.get("location_code", ""))
                if not LocationUtils.has_goods_on_grocery_shelf(_bcode, _uid):
                    _bad_buy_shelf.append(_current + "->" + _bcode + " 货=" + _uid)
                if str(_item.get("name", "")) == WSLocationData.UNKNOWN_LOCATION_NAME:
                    _bad_name.append(_current + "->" + _bcode)
    print("NEW7-1 销路候选=", _sell_total, " 不是城市的=", _bad_sell_type.size(),
        " 货架没这货的=", _bad_sell_shelf.size())
    print("NEW7-1 进货候选=", _buy_total, " 货架没这货的=", _bad_buy_shelf.size())
    print("NEW7-1 名字是「未知地点」的候选=", _bad_name.size())
    _print_capped(_bad_sell_type, "NEW7-1-BAD-SELL-TYPE")
    _print_capped(_bad_sell_shelf, "NEW7-1-BAD-SELL-SHELF")
    _print_capped(_bad_buy_shelf, "NEW7-1-BAD-BUY-SHELF")

    # 7-2 背包只有遗忘之水：三个来源都不许提它
    print("")
    _set_bag([FORGOTTEN_WATER_UID], 10)
    var _fw_name: String = EconomyPriceUtils.get_goods_name(FORGOTTEN_WATER_UID)
    var _fw_tavern_hit: int = 0
    var _fw_convoy_hit: int = 0
    var _fw_villager_hit: int = 0
    for _current: String in _city_codes:
        var _r: Dictionary = _probe_tavern(_current)
        if str(_r["buy_text"]).contains(_fw_name):
            _fw_tavern_hit += 1
        if str(_r["sell_text"]).contains(_fw_name):
            _fw_tavern_hit += 1
        var _c: Dictionary = _probe_convoy(_current)
        if str(_c["text"]).contains(_fw_name):
            _fw_convoy_hit += 1
    for _vcode: String in _village_codes:
        if str(_probe_villager(_vcode)["text"]).contains(_fw_name):
            _fw_villager_hit += 1
    print("NEW7-2 背包只有遗忘之水时：老板娘提到它=", _fw_tavern_hit,
        " 商队提到它=", _fw_convoy_hit, " 村民提到它=", _fw_villager_hit)

    # 7-3 商队（第四轮口径）：抽的货必须是来源城货架上真有、背包里也有的；真价对得上
    print("")
    _set_bag(_normal_goods, BAG_STACK)
    var _convoy_ok: int = 0
    var _convoy_no_tip: int = 0
    var _convoy_bad_shelf: int = 0
    var _convoy_bad_price: int = 0
    for _code: String in _city_codes:
        var _c: Dictionary = _probe_convoy(_code)
        if str(_c["text"]) == EconomyIntelConstants.MSG_CONVOY_NO_TIP:
            _convoy_no_tip += 1
            continue
        var _state: Dictionary = _c["state"]
        var _uid: String = str(_state.get("goods_uid", ""))
        if StringUtils.is_empty(_uid) or not LocationUtils.has_goods_on_grocery_shelf(_code, _uid):
            _convoy_bad_shelf += 1
            continue
        var _real_is_sell: bool = bool(_state.get("real_is_sell", false))
        var _expect: int = DialogueCustomUtils._econ_intel_convoy_unit_price(_code, _uid, _real_is_sell)
        if int(_state.get("real_price", 0)) != _expect:
            _convoy_bad_price += 1
            continue
        _convoy_ok += 1
    print("NEW7-3 商队：合规=", _convoy_ok, " 兜底话=", _convoy_no_tip,
        " 货架没货=", _convoy_bad_shelf, " 真价对不上=", _convoy_bad_price)

    # 7-4 村民（第四轮口径）：同一队伍当天锁定、跨天会变、付费版本正确、城堡名不出现
    print("")
    var _day_a: int = int(WSData.system_counter)
    var _lock_bad: int = 0
    var _texts_a: Dictionary = {}
    for _vcode: String in _village_codes:
        var _uid: String = "new74_" + _vcode
        var _r1: Dictionary = _probe_villager(_vcode, _uid, true)
        var _r2: Dictionary = _probe_villager(_vcode, _uid, false)
        _texts_a[_vcode] = str(_r1["text"])
        if str(_r1["text"]) != str(_r2["text"]):
            _lock_bad += 1
    print("NEW7-4 同一队伍当天再问说法变了的村=", _lock_bad, "/", _village_codes.size())

    WSData.system_counter = float(_day_a + 1)
    var _changed: int = 0
    for _vcode: String in _village_codes:
        var _uid2: String = "new74_" + _vcode
        var _r3: Dictionary = _probe_villager(_vcode, _uid2, false)
        if str(_r3["text"]) != str(_texts_a[_vcode]):
            _changed += 1
    WSData.system_counter = float(_day_a)
    print("NEW7-4 隔天答案变了的村=", _changed, "/", _village_codes.size())

    var _castle_codes: Array = []
    for _code: String in WSLocationData.city_data.keys():
        if _loc_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            _castle_codes.append(_code)
    var _castle_hit: int = 0
    var _castle_sample: Array = []
    for _vcode: String in _village_codes:
        for _castle_code: String in _castle_codes:
            var _castle_name: String = _loc_name(_castle_code)
            if StringUtils.is_empty(_castle_name) or _castle_name == WSLocationData.UNKNOWN_LOCATION_NAME:
                continue
            if str(_texts_a[_vcode]).contains(_castle_name):
                _castle_hit += 1
                _castle_sample.append(_vcode + " 提到了 " + _castle_name)
    print("NEW7-4 城堡数=", _castle_codes.size(), " 村民话里出现城堡名的次数=", _castle_hit)
    _print_capped(_castle_sample, "NEW7-4-CASTLE-IN-TEXT")

    # 背包大一些（真实玩家手里货多）时，同一个村隔天换答案的比例应该更高
    _set_bag(_all_uid, BAG_STACK)
    var _big_a: Dictionary = {}
    for _vcode: String in _village_codes:
        _big_a[_vcode] = str(_probe_villager(_vcode, "new74b_" + _vcode, true)["text"])
    WSData.system_counter = float(_day_a + 1)
    var _big_changed: int = 0
    for _vcode: String in _village_codes:
        if str(_probe_villager(_vcode, "new74b_" + _vcode, false)["text"]) != str(_big_a[_vcode]):
            _big_changed += 1
    WSData.system_counter = float(_day_a)
    print("NEW7-4 大背包（", _all_uid.size(), " 种货）时隔天答案变了的村=", _big_changed, "/", _village_codes.size())
    _set_bag(_normal_goods, BAG_STACK)
    _set_bag(_normal_goods, BAG_STACK)

    # 7-5 价牌：只在城市 + 货架上有货的据点上挂
    print("")
    for _uid: String in _normal_goods:
        EconomyIntelUtils.record_purchase(_uid, 1, 1)
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        EconomyIntelUtils.mark_market_known(_code)
    var _carried: Dictionary = {}
    for _uid: String in _normal_goods:
        _carried[_uid] = BAG_STACK
    var _sign_ok: int = 0
    var _sign_bad_type: Array = []
    var _sign_bad_shelf: Array = []
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        var _info: Dictionary = EconomyPriceSignRoot.get_sign_info(_code, _carried)
        if _info.is_empty():
            continue
        if _loc_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            _sign_bad_type.append(_code + " " + _loc_name(_code) + " 类型=" + _loc_type(_code))
            continue
        var _sign_uid: String = str(_info.get("goods_uid", ""))
        if not LocationUtils.has_goods_on_grocery_shelf(_code, _sign_uid):
            _sign_bad_shelf.append(_code + " 货=" + _sign_uid)
            continue
        _sign_ok += 1
    print("NEW7-5 价牌：合规=", _sign_ok, " 挂在非城市上的=", _sign_bad_type.size(),
        " 挂的货货架上没有的=", _sign_bad_shelf.size())
    _print_capped(_sign_bad_type, "NEW7-5-BAD-SIGN-TYPE")
    _print_capped(_sign_bad_shelf, "NEW7-5-BAD-SIGN-SHELF")
