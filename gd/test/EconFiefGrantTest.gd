# 经营支柱 M8: 领地 — 受封选村规则 + 买一座村庄 的测试
#
# 全部驱动真实数据：真实的 WSLocationData（39 个村庄）、真实的领主英雄表（fief_info）、
# 真实的 GlobalCountryData、真实的 WSData.update_money / player_get_fief / 账本。
#
# 覆盖（任务书第 3 节）：
#   0. 族群 → 国家的对应表和 8 座城的 belong_country 一一对得上
#   1. 露西安纳国王：照旧从自己的封地列表里挑村；已经封给玩家的村不再封第二次
#   2. 艾德拉斯 / 多尔达尔 / 哈斯卡尔：原来返回 false，现在能选到一座本国无主村庄
#   3. 选中的村离国王城最近；玩家的村、别的领主的村、别国的村都不会被选中
#   4. 无主村庄封出去以后，第二次不会再被选中
#   5. 买下：钱不够买不成；钱够时钱包减少、村庄进玩家 fief_info、owner_uid 是玩家、
#      国王关系涨、账本记一笔「其他支出」
#   6. 没加入该国时看不到「买一座村庄」
#   7. 买下的村不会同时出现在受封候选里
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-r5-m8-fief \
#     res://tscn/test/EconFiefGrantTest.tscn

extends Node


# 买村对话文件没有 class_name（和 ModTaxOfficerDialogue 一样由 DialogueUtils 按路径加载），
# 测试里要按路径 preload 才能调它的静态函数
const BUY_DIALOGUE = preload("res://gd/game/dialogue/ModBuyVillageDialogue.gd")


var _pass: int = 0
var _fail: int = 0

var _fake_node_list: Array = []

const KINGDOM_LIST: Array = [
    WSCountryData.COUNTRY_NAME_ENUM.LUCIANA, 
    WSCountryData.COUNTRY_NAME_ENUM.EDRAS, 
    WSCountryData.COUNTRY_NAME_ENUM.DORDAR, 
    WSCountryData.COUNTRY_NAME_ENUM.HASKAL, 
]


func _ready() -> void :
    _setup_data()

    _test_ethnicity_map()
    _test_luciana_keep_old_behavior()
    _test_other_three_kingdoms()
    _test_fallback_when_own_list_empty()
    _test_nearest_and_exclusions()
    _test_granted_village_not_granted_twice()
    _test_buy_village()
    _test_buy_entry_hidden_without_country()
    _test_bought_village_not_in_grant_candidates()
    _test_king_dialogue_buy_entry_wiring()
    _test_buy_price_tiers()
    _test_one_village_per_country()
    _test_rule_leave_country()
    _test_rule_king_relation()
    _test_rule_happiness()
    _test_take_back_message()
    _test_buy_entry_rule_texts()
    _test_village_rules_option()
    _test_review_fix_cases()

    print("ECON_FIEF_GRANT_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 搭数据


func _setup_data() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    # 国王 uid 存在 GlobalCountryData.country_data 里，要按英雄表重算一遍
    GlobalCountryData.handle_country_data()

    WSData.system_counter = 0.0
    WSData.economy_data = {}
    GlobalTempData.set_player_prep_fief_code("")

    _check(
        "四个国王都找得到", 
        _king_uid(WSCountryData.COUNTRY_NAME_ENUM.LUCIANA) != ""
        and _king_uid(WSCountryData.COUNTRY_NAME_ENUM.EDRAS) != ""
        and _king_uid(WSCountryData.COUNTRY_NAME_ENUM.DORDAR) != ""
        and _king_uid(WSCountryData.COUNTRY_NAME_ENUM.HASKAL) != "", 
        "露西安纳 " + _king_uid(WSCountryData.COUNTRY_NAME_ENUM.LUCIANA)
    )


func _king_uid(_country_code: String) -> String:
    return GlobalCountryData.get_king_uid_by_country_code(_country_code)


# 把「当前对话的对方」设成某位国王，受封判定是从这里读国家的
func _set_b_leader(_hero_uid: String) -> void :
    GlobalTempData.update_dialogue_info({}, {
        "leader_uid": _hero_uid, 
        "leader_name": SoldierUtils.get_nickname(SoldierUtils.get_json_by_hero_uid(_hero_uid)), 
    })


# 把某位国王的封地只留王城（模拟「国王自己列表里没有多余的村」）
var _king_fief_backup: Dictionary = {}


func _strip_king_villages(_king_hero_uid: String) -> void :
    var _king_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_king_hero_uid)
    var _fief_info: Array = CommonUtils.get_value(_king_json, "fief_info", []).duplicate(true)
    _king_fief_backup[_king_hero_uid] = _fief_info

    var _city_only: Array = []
    for _fief_code: String in _fief_info:
        if LocationUtils.get_location_type(_fief_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            _city_only.append(_fief_code)
    _king_json["fief_info"] = _city_only


func _restore_king_fief() -> void :
    for _king_hero_uid: String in _king_fief_backup.keys():
        var _king_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_king_hero_uid)
        _king_json["fief_info"] = _king_fief_backup[_king_hero_uid]
    _king_fief_backup = {}


# 玩家状态清干净（国家 / 封地 / 钱）
func _reset_player(_belong_country: String = "", _money: int = 0) -> void :
    var _hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    _hero_json["belong_country"] = _belong_country
    _hero_json["fief_info"] = []
    WSData.player_data.money = _money
    GlobalTempData.set_player_prep_fief_code("")


func _player_fief_list() -> Array:
    return SoldierUtils.get_player_fief_code_list()


func _owner_uid(_location_code: String) -> String:
    return str(CommonUtils.get_value(LocationUtils.get_location_data(_location_code), "owner_uid", ""))


func _village_list_of_country(_country_code: String) -> Array:
    var _result: Array = []
    for _location_code: String in LocationUtils.get_location_code_list_by_type(
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
    ):
        if EconomyFiefConstants.get_village_country_code(_location_code) == _country_code:
            _result.append(_location_code)
    return _result


# 给地点摆一个假坐标，测「离国王城最近」用
func _set_fake_position(_location_code: String, _position: Vector2) -> void :
    var _node: Node2D = Node2D.new()
    _node.position = _position
    add_child(_node)
    _fake_node_list.append(_node)
    GlobalLocationData.city_node_dic[_location_code] = _node


func _clear_fake_positions() -> void :
    GlobalLocationData.city_node_dic.clear()
    for _node: Node2D in _fake_node_list:
        if is_instance_valid(_node):
            _node.queue_free()
    _fake_node_list.clear()


# ------------------------------------------------------------------ 0. 族群 → 国家


func _test_ethnicity_map() -> void :
    var _all_ok: bool = true
    var _detail: String = ""
    for _city_code: String in WSLocationData.city_data.keys():
        var _city_data: Dictionary = WSLocationData.city_data[_city_code]
        if _city_data.type != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        var _belong_country: String = LocationUtils.get_belong_country_by_city_data(_city_data)
        var _ethnicity: String = str(CommonUtils.get_value(_city_data, "ethnicity", ""))
        if not EconomyFiefConstants.KINGDOM_CODE_LIST.has(_belong_country):
            continue
        var _mapped_country: String = EconomyFiefConstants.get_country_code_by_ethnicity(_ethnicity)
        var _mapped_ethnicity: String = EconomyFiefConstants.get_ethnicity_by_country_code(_belong_country)
        if _mapped_country != _belong_country or _mapped_ethnicity != _ethnicity:
            _all_ok = false
            _detail += _city_code + "(" + _belong_country + "/" + _ethnicity + "→" + _mapped_country + ") "
    _check("族群↔国家对应表和 8 座城的 belong_country/ethnicity 一致", _all_ok, _detail)

    # 39 个村庄的 belong_country 和族群换算结果也要一致（数据核对）
    var _village_ok: bool = true
    var _count: int = 0
    for _location_code: String in LocationUtils.get_location_code_list_by_type(
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
    ):
        _count += 1
        var _by_ethnicity: String = EconomyFiefConstants.get_village_country_code(_location_code)
        if _by_ethnicity != LocationUtils.get_belong_country(_location_code):
            _village_ok = false
    _check("39 个村庄按族群换算出的国家和 belong_country 一致", _village_ok and _count == 39, "村庄数 " + str(_count))


# ------------------------------------------------------------------ 1. 露西安纳照旧


func _test_luciana_keep_old_behavior() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.LUCIANA
    var _king_uid_str: String = _king_uid(_country_code)
    _reset_player("", 0)
    _set_b_leader(_king_uid_str)

    var _king_village_list: Array = []
    var _king_fief: Array = CommonUtils.get_value(
        SoldierUtils.get_json_by_hero_uid(_king_uid_str), "fief_info", []
    )
    for _fief_code: String in _king_fief:
        if LocationUtils.get_location_type(_fief_code) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _king_village_list.append(_fief_code)
    # 真实数据: HeroDataOverride 给露西安纳国王补到 5 座村（调研时只有 3 座，覆盖表后来加了）
    _check("露西安纳国王自己的封地列表里有村庄", _king_village_list.size() >= 1, "实际 " + str(_king_village_list))

    var _all_from_own_list: bool = true
    for _i in range(20):
        GlobalTempData.set_player_prep_fief_code("")
        var _ok: bool = DialogueCustomUtils.check_b_king_has_extra_fief()
        if not _ok or not _king_village_list.has(GlobalTempData.player_prep_fief_code):
            _all_from_own_list = false
    _check("露西安纳国王照旧从自己的封地列表里选村", _all_from_own_list)

    # 已经封给玩家的村不能再封一次
    var _player_village: String = str(_king_village_list[0])
    var _hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    _hero_json["fief_info"] = [_player_village]
    LocationUtils.update_owner_uid(_player_village, SoldierUtils.get_player_hero_uid())

    var _never_repeat: bool = true
    for _i in range(30):
        GlobalTempData.set_player_prep_fief_code("")
        if not DialogueCustomUtils.check_b_king_has_extra_fief():
            _never_repeat = false
            continue
        if GlobalTempData.player_prep_fief_code == _player_village:
            _never_repeat = false
    _check("已经封给玩家的村不会再封一次", _never_repeat, "玩家村 " + _player_village)

    _reset_player("", 0)


# ------------------------------------------------------------------ 2. 另外三国


func _test_other_three_kingdoms() -> void :
    for _country_code: String in [
        WSCountryData.COUNTRY_NAME_ENUM.EDRAS, 
        WSCountryData.COUNTRY_NAME_ENUM.DORDAR, 
        WSCountryData.COUNTRY_NAME_ENUM.HASKAL, 
    ]:
        _reset_player("", 0)
        _set_b_leader(_king_uid(_country_code))

        var _ok: bool = DialogueCustomUtils.check_b_king_has_extra_fief()
        var _picked: String = GlobalTempData.player_prep_fief_code
        _check(
            _country_code + " 国王能封出一座村庄", 
            _ok and _picked != "", 
            "返回 " + str(_ok) + " 村 " + _picked
        )
        if _picked == "":
            continue

        _check(
            _country_code + " 封的是本国的村庄", 
            EconomyFiefConstants.get_village_country_code(_picked) == _country_code, 
            "选中 " + _picked + " 属于 " + EconomyFiefConstants.get_village_country_code(_picked)
        )
        _check(
            _country_code + " 封的是没有小领主的村庄", 
            _owner_uid(_picked) == "" or _owner_uid(_picked) == _king_uid(_country_code), 
            "选中 " + _picked + " 归属人 " + _owner_uid(_picked)
        )
        _check(
            _country_code + " 封的村庄不是玩家的", 
            not _player_fief_list().has(_picked) and _owner_uid(_picked) != SoldierUtils.get_player_hero_uid()
        )

    _reset_player("", 0)


# ------------------------------------------------------------------ 2b. 自己列表空了 → 本国无主村庄


func _test_fallback_when_own_list_empty() -> void :
    for _country_code: String in KINGDOM_LIST:
        var _king_uid_str: String = _king_uid(_country_code)
        _reset_player("", 0)
        _set_b_leader(_king_uid_str)
        _clear_fake_positions()
        _strip_king_villages(_king_uid_str)

        # 旧代码就是在这里直接返回 false 的（fief_info.size() <= 1）
        var _king_fief: Array = CommonUtils.get_value(
            SoldierUtils.get_json_by_hero_uid(_king_uid_str), "fief_info", []
        )
        _check(
            _country_code + " 国王封地只剩王城（旧代码此处返回 false）", 
            _king_fief.size() == 1, 
            "实际 " + str(_king_fief)
        )

        var _ok: bool = DialogueCustomUtils.check_b_king_has_extra_fief()
        var _picked: String = GlobalTempData.player_prep_fief_code
        _check(_country_code + " 自己列表空了也能封出一座无主村庄", _ok and _picked != "", "选中 " + _picked)
        if _picked == "":
            _restore_king_fief()
            continue

        _check(
            _country_code + " 封的是本国村庄", 
            EconomyFiefConstants.get_village_country_code(_picked) == _country_code, 
            _picked + " 属于 " + EconomyFiefConstants.get_village_country_code(_picked)
        )
        # 没有小领主 = owner_uid 为空，或者就是这位国王自己（国王自己的村）
        _check(
            _country_code + " 封的村庄没有小领主", 
            _owner_uid(_picked) == "" or _owner_uid(_picked) == _king_uid_str, 
            "归属 " + _owner_uid(_picked)
        )
        _check(
            _country_code + " 封的村庄不在别的领主封地列表里", 
            not EconomyFiefConstants._is_in_other_lord_fief(_picked, _king_uid_str)
        )
        _check(_country_code + " 封的不是玩家的村", not _player_fief_list().has(_picked))

        _restore_king_fief()

    _reset_player("", 0)


# ------------------------------------------------------------------ 3. 最近 + 排除


func _test_nearest_and_exclusions() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.EDRAS
    var _king_uid_str: String = _king_uid(_country_code)
    var _king_city_code: String = EconomyFiefConstants.get_king_city_code(_king_uid_str, _country_code)

    _reset_player("", 0)
    _set_b_leader(_king_uid_str)

    # 走「国王自己列表里没有村」这条分支：把国王的封地只留王城
    _strip_king_villages(_king_uid_str)

    var _village_list: Array = _village_list_of_country(_country_code)
    _check(_country_code + " 有 10 座村庄", _village_list.size() == 10, "实际 " + str(_village_list.size()))

    # 国王城在原点，本国 10 座村庄按远近排开：第 1 座最近
    _clear_fake_positions()
    _set_fake_position(_king_city_code, Vector2.ZERO)
    for _index in range(_village_list.size()):
        _set_fake_position(str(_village_list[_index]), Vector2((_index + 1) * 100, 0))

    var _nearest: String = str(_village_list[0])
    var _second: String = str(_village_list[1])

    var _ok: bool = DialogueCustomUtils.check_b_king_has_extra_fief()
    _check(
        "选到离国王城最近的那座村", 
        _ok and GlobalTempData.player_prep_fief_code == _nearest, 
        "选中 " + GlobalTempData.player_prep_fief_code + " 期望 " + _nearest
    )

    # 最近那座已经是玩家的村 → 跳过，选第二近
    var _hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    _hero_json["fief_info"] = [_nearest]
    LocationUtils.update_owner_uid(_nearest, SoldierUtils.get_player_hero_uid())
    GlobalTempData.set_player_prep_fief_code("")
    DialogueCustomUtils.check_b_king_has_extra_fief()
    _check(
        "玩家的村不会被选中，选第二近的", 
        GlobalTempData.player_prep_fief_code == _second, 
        "选中 " + GlobalTempData.player_prep_fief_code + " 期望 " + _second
    )
    _reset_player("", 0)

    # 最近那座写进了别的领主的封地列表 → 跳过
    var _other_lord_uid: String = "lord_hero_0004"
    var _other_lord_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_other_lord_uid)
    var _other_lord_fief_backup: Array = CommonUtils.get_value(_other_lord_json, "fief_info", []).duplicate(true)
    if not _other_lord_json.has("fief_info"):
        _other_lord_json["fief_info"] = []
    _other_lord_json.fief_info.append(_nearest)
    GlobalTempData.set_player_prep_fief_code("")
    DialogueCustomUtils.check_b_king_has_extra_fief()
    _check(
        "别的领主的村不会被选中", 
        GlobalTempData.player_prep_fief_code == _second, 
        "选中 " + GlobalTempData.player_prep_fief_code + " 期望 " + _second
    )
    _other_lord_json.fief_info = _other_lord_fief_backup

    # 最近那座有小领主（owner_uid 是别的领主）→ 跳过
    LocationUtils.update_owner_uid(_nearest, _other_lord_uid)
    GlobalTempData.set_player_prep_fief_code("")
    DialogueCustomUtils.check_b_king_has_extra_fief()
    _check(
        "有小领主的村不会被选中", 
        GlobalTempData.player_prep_fief_code == _second, 
        "选中 " + GlobalTempData.player_prep_fief_code + " 期望 " + _second
    )
    LocationUtils.update_owner_uid(_nearest, "")

    # 别国的村贴得再近也不会被分出去
    var _luciana_country: String = WSCountryData.COUNTRY_NAME_ENUM.LUCIANA
    var _luciana_king_uid: String = _king_uid(_luciana_country)
    var _luciana_city_code: String = EconomyFiefConstants.get_king_city_code(_luciana_king_uid, _luciana_country)
    var _luciana_village_list: Array = _village_list_of_country(_luciana_country)
    _set_b_leader(_luciana_king_uid)
    _set_fake_position(_luciana_city_code, Vector2.ZERO)
    # 把艾德拉斯的村贴在露西安纳国王城旁边
    _set_fake_position(str(_village_list[0]), Vector2(1, 0))
    _set_fake_position(str(_village_list[1]), Vector2(2, 0))
    for _index in range(_luciana_village_list.size()):
        _set_fake_position(str(_luciana_village_list[_index]), Vector2((_index + 1) * 1000, 0))

    GlobalTempData.set_player_prep_fief_code("")
    DialogueCustomUtils.check_b_king_has_extra_fief()
    var _picked: String = GlobalTempData.player_prep_fief_code
    _check(
        "别国的村不会被分出去", 
        _picked != "" and EconomyFiefConstants.get_village_country_code(_picked) == _luciana_country, 
        "选中 " + _picked + " 属于 " + EconomyFiefConstants.get_village_country_code(_picked)
    )

    _clear_fake_positions()
    _reset_player("", 0)
    _restore_king_fief()


# ------------------------------------------------------------------ 4. 封出去后不再选中


func _test_granted_village_not_granted_twice() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.HASKAL
    var _king_uid_str: String = _king_uid(_country_code)
    _reset_player("", 0)
    _set_b_leader(_king_uid_str)
    _clear_fake_positions()

    # 国王自己列表里有几座村，就连着封几座，每座都不许重复
    var _own_village_list: Array = EconomyFiefConstants.get_king_own_free_village_code_list(_king_uid_str)
    _check("哈斯卡尔国王自己列表里有村庄", _own_village_list.size() >= 1, str(_own_village_list))

    var _granted_list: Array = []
    var _no_repeat: bool = true
    for _i in range(_own_village_list.size()):
        GlobalTempData.set_player_prep_fief_code("")
        var _ok: bool = DialogueCustomUtils.check_b_king_has_extra_fief()
        var _picked: String = GlobalTempData.player_prep_fief_code
        if not _ok or _picked == "" or _granted_list.has(_picked):
            _no_repeat = false
            continue
        _granted_list.append(_picked)
        DialogueCustomUtils.player_get_fief()

    _check("连着受封不会重复封同一座村", _no_repeat and _granted_list.size() == _own_village_list.size(), str(_granted_list))
    _check("落账后村庄进了玩家的 fief_info", _player_fief_list().has(str(_granted_list[0])), "封地 " + str(_player_fief_list()))
    _check(
        "落账后 owner_uid 是玩家", 
        _owner_uid(str(_granted_list[0])) == SoldierUtils.get_player_hero_uid(), 
        "归属 " + _owner_uid(str(_granted_list[0]))
    )

    # 自己的村全封完了 → 换成本国无主村庄，也不能再分已经封出去的
    GlobalTempData.set_player_prep_fief_code("")
    var _ok2: bool = DialogueCustomUtils.check_b_king_has_extra_fief()
    var _fallback_picked: String = GlobalTempData.player_prep_fief_code
    _check(
        "自己的村封完后改封本国无主村庄", 
        _ok2 and _fallback_picked != "" and not _own_village_list.has(_fallback_picked), 
        "选中 " + _fallback_picked
    )
    _check(
        "已经封出去的村不会再被选中", 
        not _granted_list.has(_fallback_picked), 
        "选中 " + _fallback_picked + " 已封 " + str(_granted_list)
    )

    # 候选列表里也不该再有封出去的村
    var _candidate_list: Array = EconomyFiefConstants.get_free_village_code_list(_country_code, _king_uid_str)
    var _no_granted_in_list: bool = true
    for _granted_code: String in _granted_list:
        if _candidate_list.has(_granted_code):
            _no_granted_in_list = false
    _check("候选列表里没有已经封出去的村", _no_granted_in_list, str(_candidate_list))

    _reset_player("", 0)


# ------------------------------------------------------------------ 5. 买下


func _test_buy_village() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.DORDAR
    var _king_uid_str: String = _king_uid(_country_code)
    _clear_fake_positions()

    # 5.1 钱不够
    _reset_player(_country_code, 0)
    var _candidate_list: Array = BUY_DIALOGUE.get_buy_candidate_list(_country_code, _king_uid_str)
    _check("多尔达尔有可买的无主村庄", _candidate_list.size() > 0, str(_candidate_list))
    if _candidate_list.is_empty():
        return

    var _target: String = str(_candidate_list[0])
    var _price: int = EconomyFiefConstants.get_buy_price(_target)
    var _accum_before: int = _other_spend_accum()
    var _relation_before: int = SoldierUtils.get_player_relation_value_int(_king_uid_str)

    var _bought_poor: bool = BUY_DIALOGUE.buy_village(_target, _country_code, _king_uid_str)
    _check("钱不够买不成", not _bought_poor)
    _check("钱不够时钱包不变", WSData.get_player_money() == 0, "实际 " + str(WSData.get_player_money()))
    _check("钱不够时村庄不进 fief_info", not _player_fief_list().has(_target))
    _check("钱不够时账本不记支出", _other_spend_accum() == _accum_before)

    # 5.2 钱够
    _reset_player(_country_code, _price + 1000)
    var _money_before: int = WSData.get_player_money()
    var _bought: bool = BUY_DIALOGUE.buy_village(_target, _country_code, _king_uid_str)
    _check("钱够时买得成", _bought)
    _check(
        "买下后钱包少了正好一座村的价钱", 
        WSData.get_player_money() == _money_before - _price, 
        "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()) + " 价 " + str(_price)
    )
    _check("买下的村庄进了玩家的 fief_info", _player_fief_list().has(_target), str(_player_fief_list()))
    _check("买下的村庄 owner_uid 是玩家", _owner_uid(_target) == SoldierUtils.get_player_hero_uid(), _owner_uid(_target))
    _check(
        "买下后国王关系涨了", 
        SoldierUtils.get_player_relation_value_int(_king_uid_str) == _relation_before + EconomyFiefConstants.BUY_KING_RELATION_PLUS, 
        "前 " + str(_relation_before) + " 后 " + str(SoldierUtils.get_player_relation_value_int(_king_uid_str))
    )
    _check(
        "买下记到了「其他支出」", 
        _other_spend_accum() == _accum_before + _price, 
        "前 " + str(_accum_before) + " 后 " + str(_other_spend_accum()) + " 价 " + str(_price)
    )

    # 5.3 不能买别国的村
    var _foreign_village: String = str(_village_list_of_country(WSCountryData.COUNTRY_NAME_ENUM.LUCIANA)[0])
    _reset_player(_country_code, 999999)
    var _money_backup: int = WSData.get_player_money()
    var _bought_foreign: bool = BUY_DIALOGUE.buy_village(_foreign_village, _country_code, _king_uid_str)
    _check("别国的村买不到", not _bought_foreign and WSData.get_player_money() == _money_backup)

    # 5.4 价钱按规模分档
    var _small_price: int = EconomyFiefConstants.get_buy_price(_target)
    var _big_village: String = str(_village_list_of_country(WSCountryData.COUNTRY_NAME_ENUM.LUCIANA)[0])
    var _big_price: int = EconomyFiefConstants.get_buy_price(_big_village)
    _check("大村比小村贵", _big_price > _small_price, "大 " + str(_big_price) + " 小 " + str(_small_price))

    # 5.5 买不起的那座：不挂买村副作用，台词只说钱不够（不给假成功）
    _reset_player(_country_code, 0)
    var _poor_option: Dictionary = BUY_DIALOGUE._make_village_option(_target, _country_code, _king_uid_str)
    _check("买不起的村选项不挂买村副作用", not _poor_option.has("custom_func"), str(_poor_option.keys()))
    _check(
        "买不起的村选项标「钱不够」且不写价钱", 
        str(_poor_option.get("oname", "")) == EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE_ITEM_POOR.format([
            LocationUtils.get_location_name_by_location_code(_target)
        ]) and str(_poor_option.get("oname", "")).find("德里") < 0, 
        str(_poor_option.get("oname", ""))
    )
    var _poor_line: String = str(_poor_option.next.content[0].clist[0])
    _check(
        "买不起的村选项只说钱不够", 
        _poor_line == EconomyFiefConstants.MSG_BUY_VILLAGE_NO_MONEY, 
        _poor_line
    )

    _reset_player(_country_code, 999999)
    var _rich_option: Dictionary = BUY_DIALOGUE._make_village_option(_target, _country_code, _king_uid_str)
    _check(
        "买得起的村选项挂买村副作用", 
        str(_rich_option.get("custom_func", {}).get("func_name", "")) == "mod_buy_village_buy"
    )

    _reset_player("", 0)



func _other_spend_accum() -> int:
    var _accum: Dictionary = EconomyUtils.get_economy_data()["accum"]
    return int(_accum.get(EconomyConstants.CATEGORY_OTHER_SPEND, 0))


# ------------------------------------------------------------------ 6. 没加入该国看不到入口


func _test_buy_entry_hidden_without_country() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.EDRAS
    var _king_uid_str: String = _king_uid(_country_code)
    _clear_fake_positions()

    # 没加入任何国家
    _reset_player("", 999999)
    var _entry: Dictionary = BUY_DIALOGUE.get_buy_entry_option(_country_code, _king_uid_str)
    _check("没加入该国时看不到「买一座村庄」", _entry.is_empty(), str(_entry.keys()))

    # 加入了别的国家也看不到
    _reset_player(WSCountryData.COUNTRY_NAME_ENUM.DORDAR, 999999)
    _entry = BUY_DIALOGUE.get_buy_entry_option(_country_code, _king_uid_str)
    _check("加入别的国家时也看不到这位国王的买村入口", _entry.is_empty())

    # 加入该国 + 钱够 → 看得到，而且列出最近的几座
    _reset_player(_country_code, 999999)
    _entry = BUY_DIALOGUE.get_buy_entry_option(_country_code, _king_uid_str)
    _check("加入该国且钱够时能看到入口", not _entry.is_empty())
    if not _entry.is_empty():
        _check("入口名字是「买一座村庄」", str(_entry.get("oname", "")) == EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE, str(_entry.get("oname", "")))
        var _option_list: Array = _walk_lines(_entry, []).option_list
        # 3 座村 + 1 个「再看看」
        _check("列出最近的 3 座村 + 一个取消", _option_list.size() == EconomyFiefConstants.BUY_LIST_MAX + 1, "实际 " + str(_option_list.size()))
        var _first_oname: String = str(_option_list[0].get("oname", ""))
        var _candidate_list: Array = BUY_DIALOGUE.get_buy_candidate_list(_country_code, _king_uid_str)
        var _expect_name: String = LocationUtils.get_location_name_by_location_code(str(_candidate_list[0]))
        _check("选项文字带村名", _first_oname.find(_expect_name) >= 0, _first_oname)
        _check("选项文字带价钱", _first_oname.find("德里") >= 0, _first_oname)

    # 钱不够任何一座 → 入口不出现
    _reset_player(_country_code, 1)
    _entry = BUY_DIALOGUE.get_buy_entry_option(_country_code, _king_uid_str)
    _check("钱不够时看不到入口", _entry.is_empty())

    _reset_player("", 0)


# ------------------------------------------------------------------ 8. 国王对话里的接线


# 真拿 LordDialogueBase 的注入函数试一遍：国王能看到入口、别的领主看不到，
# 入口里的选项挂的 custom_func 就是买村转发函数，点下去真的买成。
func _test_king_dialogue_buy_entry_wiring() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.LUCIANA
    var _king_uid_str: String = _king_uid(_country_code)
    var _dialogue_node = CommonUtils.load_gd("res://gd/game/dialogue/LordHero0001Dialogue.gd")
    if _dialogue_node == null:
        _check("能加载露西安纳国王对话", false)
        return

    var _fake_template: Dictionary = {
        "next": {
            "option_list": [
                {"oname": "加入国家"}, 
                {"oname": "离开"}, 
            ]
        }
    }

    # 已加入该国 + 钱够 → 插在「离开」前面
    _reset_player(_country_code, 999999)
    _set_b_leader(_king_uid_str)
    var _injected: Dictionary = _dialogue_node._mod_inject_buy_village_option(_fake_template)
    var _option_list: Array = _injected.next.option_list
    _check("国王对话里插进了「买一座村庄」", _option_list.size() == 3 and str(_option_list[1].get("oname", "")) == EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE, str(_option_list.size()))
    _check("「离开」还在最后", str(_option_list[_option_list.size() - 1].get("oname", "")) == "离开")

    # 入口里的选项挂的副作用就是买村转发函数，点下去真能买成
    var _buy_option: Dictionary = _option_list[1]
    var _village_option: Dictionary = _walk_lines(_buy_option, []).option_list[0]
    var _func_info: Dictionary = _village_option.get("custom_func", {})
    _check("选项的副作用指向买村转发函数", str(_func_info.get("func_name", "")) == "mod_buy_village_buy", str(_func_info))
    if _func_info.has("params"):
        var _params: Array = _func_info.params
        var _money_before: int = WSData.get_player_money()
        var _bought = DialogueCustomUtils.mod_buy_village_buy(_params[0], _params[1], _params[2])
        _check("从对话选项买村真的买成了", _bought and WSData.get_player_money() < _money_before, str(_bought))
        _check("买下的村进了玩家封地", _player_fief_list().has(str(_params[0])), str(_player_fief_list()))
        var _msg_list: Array = GlobalMessageInterface.important_message_type_enum_dic_list
        var _last_msg: Dictionary = _msg_list[_msg_list.size() - 1] if not _msg_list.is_empty() else {}
        var _replace_list: Array = _last_msg.get("replace_str_list", [])
        _check(
            "买村的重要消息带村名（不是未知地点）", 
            str(_last_msg.get("type", "")) == ImportantMessageData.MESSAGE_TYPE_ENUM.GET_FIEF
            and GlobalTempData.player_prep_fief_code == str(_params[0])
            and DialogueCustomUtils.get_player_prep_fief_name() == LocationUtils.get_location_name_by_location_code(str(_params[0])), 
            str(_last_msg)
        )

    # 不是国王（普通领主）→ 不插
    _reset_player(_country_code, 999999)
    _set_b_leader("lord_hero_0002")
    var _not_king: Dictionary = _dialogue_node._mod_inject_buy_village_option(_fake_template)
    _check("普通领主对话里没有买村入口", _not_king.next.option_list.size() == 2)

    # 没加入该国 → 不插
    _reset_player("", 999999)
    _set_b_leader(_king_uid_str)
    var _not_joined: Dictionary = _dialogue_node._mod_inject_buy_village_option(_fake_template)
    _check("没加入该国时国王对话里没有买村入口", _not_joined.next.option_list.size() == 2)

    _dialogue_node.free()
    _reset_player("", 0)


# ------------------------------------------------------------------ 7. 买下的村不在受封候选里


func _test_bought_village_not_in_grant_candidates() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.HASKAL
    var _king_uid_str: String = _king_uid(_country_code)
    _clear_fake_positions()

    _reset_player(_country_code, 999999)
    # 受封候选只留「无主村庄」这一池，才看得出买下的村有没有被排除
    _strip_king_villages(_king_uid_str)

    var _candidate_list: Array = BUY_DIALOGUE.get_buy_candidate_list(_country_code, _king_uid_str)
    if _candidate_list.is_empty():
        _check("哈斯卡尔有可买的村", false)
        _restore_king_fief()
        return

    var _bought_village: String = str(_candidate_list[0])
    var _bought: bool = BUY_DIALOGUE.buy_village(_bought_village, _country_code, _king_uid_str)
    _check("买下一座村", _bought, _bought_village)

    var _free_list: Array = EconomyFiefConstants.get_free_village_code_list(_country_code, _king_uid_str)
    _check("买下的村不在受封候选里", not _free_list.has(_bought_village), str(_free_list))

    # 受封也不会再分到它
    _set_b_leader(_king_uid_str)
    var _never: bool = true
    for _i in range(20):
        GlobalTempData.set_player_prep_fief_code("")
        DialogueCustomUtils.check_b_king_has_extra_fief()
        if GlobalTempData.player_prep_fief_code == _bought_village:
            _never = false
    _check("受封不会再分到买下的村", _never)

    _restore_king_fief()
    _reset_player("", 0)


# ------------------------------------------------------------------ 9. 买村价钱 17000 / 34000


func _test_buy_price_tiers() -> void :
    _check("小村价钱 17000 德里", EconomyFiefConstants.get_buy_price_by_population(400) == 17000, str(EconomyFiefConstants.get_buy_price_by_population(400)))
    _check("499 人还是小村", EconomyFiefConstants.get_buy_price_by_population(499) == 17000)
    _check("分档线 500 人算大村", EconomyFiefConstants.get_buy_price_by_population(500) == 34000)
    _check("大村价钱 34000 德里", EconomyFiefConstants.get_buy_price_by_population(800) == 34000)
    _check("缺人口按小村价钱", EconomyFiefConstants.get_buy_price_by_population(0) == 17000)

    var _big_count: int = 0
    var _small_count: int = 0
    for _location_code: String in LocationUtils.get_location_code_list_by_type(
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
    ):
        var _price: int = EconomyFiefConstants.get_buy_price(_location_code)
        if _price == EconomyFiefConstants.BUY_PRICE_BIG:
            _big_count += 1
        elif _price == EconomyFiefConstants.BUY_PRICE_SMALL:
            _small_count += 1
    _check(
        "真实村庄按 500 人分成 10 大 29 小", 
        _big_count == 10 and _small_count == 29, 
        "大 " + str(_big_count) + " 小 " + str(_small_count)
    )


# ------------------------------------------------------------------ 10. 每国只能买一座


# 买村记录和关系基线清干净（每个用例从头开始）
func _reset_buy_records() -> void :
    var _data: Dictionary = EconomyUtils.get_economy_data()
    _data[EconomyFiefConstants.KEY_BOUGHT_VILLAGE_BY_COUNTRY] = {}
    _data[EconomyFiefConstants.KEY_KING_RELATION_BY_COUNTRY] = {}


func _test_one_village_per_country() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.DORDAR
    var _king_uid_str: String = _king_uid(_country_code)
    _reset_buy_records()
    _clear_fake_positions()
    _reset_player(_country_code, 999999)

    var _candidate_list: Array = BUY_DIALOGUE.get_buy_candidate_list(_country_code, _king_uid_str)
    if _candidate_list.size() < 2:
        _check("多尔达尔至少有两座可买的村", false, str(_candidate_list))
        return

    var _first: String = str(_candidate_list[0])
    var _first_name: String = LocationUtils.get_location_name_by_location_code(_first)
    var _belong_before: String = LocationUtils.get_belong_country(_first)

    _check("还没买时没有买村记录", not EconomyFiefConstants.has_bought_village(_country_code))
    _check("买下第一座村", BUY_DIALOGUE.buy_village(_first, _country_code, _king_uid_str))
    _check("买村记录写了国码→村码", EconomyFiefConstants.get_bought_village_code(_country_code) == _first, EconomyFiefConstants.get_bought_village_code(_country_code))
    # 归属: 地契留在王国
    _check("买下后 belong_country 还是王国", LocationUtils.get_belong_country(_first) == _belong_before and _belong_before == _country_code, LocationUtils.get_belong_country(_first))
    _check("买下后 owner_uid 是玩家", _owner_uid(_first) == SoldierUtils.get_player_hero_uid())

    # 到上限: 入口不藏，名字写明买过哪座，点下去只回一句
    var _entry: Dictionary = BUY_DIALOGUE.get_buy_entry_option(_country_code, _king_uid_str)
    _check("到上限入口还在", not _entry.is_empty())
    _check(
        "入口名字写明买过哪座村", 
        str(_entry.get("oname", "")) == EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE_ALREADY.format([_first_name]), 
        str(_entry.get("oname", ""))
    )
    _check("到上限的入口不开列表", not _entry.next.has("next"))
    var _limit_line: String = str(_entry.next.content[0].clist[0])
    _check(
        "点下去只回一句上限说明", 
        _limit_line == EconomyFiefConstants.MSG_BUY_VILLAGE_LIMIT.format([_first_name]), 
        _limit_line
    )

    # 再买一座买不成、不扣钱
    var _money_before: int = WSData.get_player_money()
    var _second: String = str(_candidate_list[1])
    _check("到上限再买买不成", not BUY_DIALOGUE.buy_village(_second, _country_code, _king_uid_str))
    _check("到上限再买不扣钱", WSData.get_player_money() == _money_before)
    _check("到上限再买不落账", not _player_fief_list().has(_second))

    # 村已经被收走（不在玩家封地列表里）入口仍然显示「已买过」
    SoldierUtils.get_player_hero_json()["fief_info"] = []
    var _entry_after: Dictionary = BUY_DIALOGUE.get_buy_entry_option(_country_code, _king_uid_str)
    _check(
        "村不在了入口仍显示已买过", 
        str(_entry_after.get("oname", "")) == EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE_ALREADY.format([_first_name]), 
        str(_entry_after.get("oname", ""))
    )

    # 退国不清记录
    SoldierUtils.get_player_hero_json()["belong_country"] = ""
    _check("退国后买村记录还在", EconomyFiefConstants.get_bought_village_code(_country_code) == _first)
    # 回到该国也不清，名额还是用掉了
    SoldierUtils.get_player_hero_json()["belong_country"] = _country_code
    _check("回到该国名额还是用掉了", EconomyFiefConstants.has_bought_village(_country_code))

    _reset_buy_records()
    _reset_player("", 0)


# ------------------------------------------------------------------ 11. 守则第一条: 不许退出王国


# 直接写关系值（双向都写，和 WSData.plus_hero_relation_value 的存法一致）
func _set_king_relation(_king_hero_uid: String, _value: int) -> void :
    var _player_uid: String = SoldierUtils.get_player_hero_uid()
    for _pair: Array in [[_player_uid, _king_hero_uid], [_king_hero_uid, _player_uid]]:
        var _from: String = str(_pair[0])
        var _to: String = str(_pair[1])
        if not WSData.hero_relation_value_data.has(_from):
            WSData.hero_relation_value_data[_from] = {}
        if not WSData.hero_relation_value_data[_from].has(_to):
            WSData.hero_relation_value_data[_from][_to] = {
                "relation_value": 0.0, 
                "gratitude_value": 0
            }
        WSData.hero_relation_value_data[_from][_to]["relation_value"] = float(_value)


# 跑一天每日钩子（阶段设成已加入，避开任务线自己的推进）
func _run_day(_day: int) -> void :
    var _quest: Dictionary = EconomyJoinUtils.get_quest_data()
    _quest[EconomyJoinConstants.FIELD_STAGE] = EconomyJoinConstants.STAGE_JOINED
    WSData.system_counter = float(_day)
    EconomyJoinUtils.on_day_pass()


# 买一座村并把关系摆好，返回村码（失败返回空串）
func _buy_for_rules(_country_code: String, _relation_value: int) -> String:
    _reset_buy_records()
    _clear_fake_positions()
    _reset_player(_country_code, 999999)
    var _king_uid_str: String = _king_uid(_country_code)
    _set_king_relation(_king_uid_str, _relation_value)

    var _candidate_list: Array = BUY_DIALOGUE.get_buy_candidate_list(_country_code, _king_uid_str)
    if _candidate_list.is_empty():
        return ""
    var _village: String = str(_candidate_list[0])
    if not BUY_DIALOGUE.buy_village(_village, _country_code, _king_uid_str):
        return ""
    return _village


func _test_rule_leave_country() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.HASKAL
    var _village: String = _buy_for_rules(_country_code, 10)
    _check("哈斯卡尔买下一座村（守则用例）", _village != "")
    if _village == "":
        _reset_buy_records()
        _reset_player("", 0)
        return

    _check(
        "买下时三条守则都「没事」", 
        EconomyFiefConstants.get_rule_state_list(_country_code, _village) == [
            EconomyFiefConstants.RULE_STATE_ENUM.OK, 
            EconomyFiefConstants.RULE_STATE_ENUM.OK, 
            EconomyFiefConstants.RULE_STATE_ENUM.OK, 
        ], 
        str(EconomyFiefConstants.get_rule_state_list(_country_code, _village))
    )

    # 退国按钮文案: 买过村就写明会被国王收回（这时玩家还在这个王国）
    var _dialogue_node = CommonUtils.load_gd("res://gd/game/dialogue/LordHero0001Dialogue.gd")
    if _dialogue_node != null:
        var _fake_template: Dictionary = {
            "next": {
                "option_list": [
                    {
                        "otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE_COUNTRY, 
                        "oname": "退出国家", 
                        "next": {
                            "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION, 
                            "option_list": [
                                {"otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE_COUNTRY, "oname": "确定退出"}, 
                                {"otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE, "oname": "取消"}, 
                            ]
                        }
                    }
                ]
            }
        }
        var _village_name: String = LocationUtils.get_location_name_by_location_code(_village)
        var _patched: Dictionary = _dialogue_node._mod_inject_leave_country_note(_fake_template)
        var _confirm_name: String = str(_patched.next.option_list[0].next.option_list[0].get("oname", ""))
        _check(
            "退国确认按钮写明村会被收回", 
            _confirm_name == EconomyFiefConstants.MSG_LEAVE_COUNTRY_CONFIRM_TAKE_BACK.format([_village_name]), 
            _confirm_name
        )
        _check("「取消」没被动过", str(_patched.next.option_list[0].next.option_list[1].get("oname", "")) == "取消")
        # 没买过村的王国不改文案
        SoldierUtils.get_player_hero_json()["belong_country"] = WSCountryData.COUNTRY_NAME_ENUM.LUCIANA
        var _no_record: Dictionary = _dialogue_node._mod_inject_leave_country_note(_fake_template)
        _check(
            "没买过村的王国按钮还是「确定退出」", 
            str(_no_record.next.option_list[0].next.option_list[0].get("oname", "")) == "确定退出"
        )
        _dialogue_node.free()

    # 退国: 第一条当场就犯（村由现成退国流程还回去，不靠每日检查）
    SoldierUtils.get_player_hero_json()["belong_country"] = ""
    _check(
        "退国后第一条判「违反了」", 
        EconomyFiefConstants.get_rule_leave_country_state(_country_code) == EconomyFiefConstants.RULE_STATE_ENUM.BROKEN
    )

    _reset_buy_records()
    _reset_player("", 0)


# ------------------------------------------------------------------ 12. 守则第二条: 不许跟国王翻脸


func _test_rule_king_relation() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.EDRAS
    var _king_uid_str: String = _king_uid(_country_code)
    var _village: String = _buy_for_rules(_country_code, 10)
    _check("艾德拉斯买下一座村（守则用例）", _village != "")
    if _village == "":
        _reset_buy_records()
        _reset_player("", 0)
        return

    _check("买村当天写了关系基线", EconomyFiefConstants.has_king_relation_record(_country_code))
    _check(
        "基线等于买村后的关系（含 +5）", 
        EconomyFiefConstants.get_king_relation_record(_country_code) == SoldierUtils.get_player_relation_value_int(_king_uid_str), 
        str(EconomyFiefConstants.get_king_relation_record(_country_code))
    )

    # 预警档: 戒备（-30 < 关系 <= -10）
    # 基线也写成 -20（昨天就已经是 -20），免得撞上单日净跌判据
    _set_king_relation(_king_uid_str, -20)
    EconomyFiefConstants.set_king_relation_record(_country_code, -20)
    _check(
        "关系 -20 是「快犯了」", 
        EconomyFiefConstants.get_rule_king_relation_state(_country_code) == EconomyFiefConstants.RULE_STATE_ENUM.WARNING
    )
    _run_day(1)
    _check("快犯了不收村", _player_fief_list().has(_village), str(_player_fief_list()))

    # 中立不算预警
    _set_king_relation(_king_uid_str, 0)
    _check(
        "关系 0 是「没事」", 
        EconomyFiefConstants.get_rule_king_relation_state(_country_code) == EconomyFiefConstants.RULE_STATE_ENUM.OK
    )

    # 绝对判据: 关系 <= -30
    _set_king_relation(_king_uid_str, -30)
    _check(
        "关系 -30 是「违反了」", 
        EconomyFiefConstants.get_rule_king_relation_state(_country_code) == EconomyFiefConstants.RULE_STATE_ENUM.BROKEN
    )

    # 单日净跌 >= 30 也算翻脸（关系没跌到 -30 也算）
    _set_king_relation(_king_uid_str, 15)
    EconomyFiefConstants.set_king_relation_record(_country_code, 15)
    _set_king_relation(_king_uid_str, -20)
    _check(
        "单日净跌 35 也算翻脸", 
        EconomyFiefConstants.get_rule_king_relation_state(_country_code) == EconomyFiefConstants.RULE_STATE_ENUM.BROKEN
    )

    # 净跌不到 30 不触发
    EconomyFiefConstants.set_king_relation_record(_country_code, 0)
    _set_king_relation(_king_uid_str, -25)
    _check(
        "净跌 25 不触发", 
        EconomyFiefConstants.get_rule_king_relation_state(_country_code) == EconomyFiefConstants.RULE_STATE_ENUM.WARNING
    )

    # 关系钳在 -100 时净跌算 0，靠绝对判据兜底
    EconomyFiefConstants.set_king_relation_record(_country_code, -100)
    _set_king_relation(_king_uid_str, -100)
    _check(
        "钳在 -100 时靠绝对判据收回", 
        EconomyFiefConstants.get_rule_king_relation_state(_country_code) == EconomyFiefConstants.RULE_STATE_ENUM.BROKEN
    )

    # 老存档: 有买村记录、没关系基线 → 第一次只补基线，不按净跌判
    var _data: Dictionary = EconomyUtils.get_economy_data()
    _data[EconomyFiefConstants.KEY_KING_RELATION_BY_COUNTRY] = {}
    _set_king_relation(_king_uid_str, -20)
    _check("老存档没基线不按净跌判", EconomyFiefConstants.get_rule_king_relation_state(_country_code) == EconomyFiefConstants.RULE_STATE_ENUM.WARNING)
    _run_day(2)
    _check("老存档第一次只补基线", EconomyFiefConstants.has_king_relation_record(_country_code))
    _check("补完基线村还在", _player_fief_list().has(_village))

    # 真收回: 关系跌到 -40，每日钩子收村
    _set_king_relation(_king_uid_str, -40)
    var _money_before: int = WSData.get_player_money()
    _run_day(3)
    _check("翻脸后每日钩子收回村", not _player_fief_list().has(_village), str(_player_fief_list()))
    _check("收回后 owner_uid 是国王", _owner_uid(_village) == _king_uid_str, _owner_uid(_village))
    _check("收回不退钱", WSData.get_player_money() == _money_before)
    _check("收回后买村记录还在", EconomyFiefConstants.get_bought_village_code(_country_code) == _village)

    _reset_buy_records()
    _reset_player("", 0)


# ------------------------------------------------------------------ 13. 守则第三条: 不许让村民过不下去


func _test_rule_happiness() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.DORDAR
    var _village: String = _buy_for_rules(_country_code, 10)
    _check("多尔达尔买下一座村（守则用例）", _village != "")
    if _village == "":
        _reset_buy_records()
        _reset_player("", 0)
        return

    var _location_data: Dictionary = LocationUtils.get_location_data(_village)

    # 幸福度在跌 → 快犯了
    _location_data["happiness_level"] = 500.0
    _location_data["tax_ratio"] = 0.3
    _location_data["consumption_goods"] = 0.0
    _check(
        "幸福度在跌是「快犯了」", 
        EconomyFiefConstants.get_rule_happiness_state(_village) == EconomyFiefConstants.RULE_STATE_ENUM.WARNING, 
        str(EconomyTaxUtils.get_happiness_delta_per_day(
            EconomyTaxUtils.get_tax_ratio(_location_data), 
            EconomyTaxUtils.get_goods_ratio(_location_data)
        ))
    )
    _run_day(1)
    _check("快犯了不收村", _player_fief_list().has(_village))

    # 幸福度 < 300 → 违反了，收回
    _location_data["happiness_level"] = 200.0
    _check(
        "幸福度 200 是「违反了」", 
        EconomyFiefConstants.get_rule_happiness_state(_village) == EconomyFiefConstants.RULE_STATE_ENUM.BROKEN
    )
    var _king_uid_str: String = _king_uid(_country_code)
    _run_day(2)
    _check("村民过不下去就收回", not _player_fief_list().has(_village))
    _check("收回后 owner_uid 是国王（幸福度）", _owner_uid(_village) == _king_uid_str)

    _reset_buy_records()
    _reset_player("", 0)


# ------------------------------------------------------------------ 14. 收回消息


func _test_take_back_message() -> void :
    var _message: Dictionary = MessageConstants.MESSAGE_ENUM.KING_TAKE_BACK_VILLAGE
    _check("收回消息文案是「国王收回了 XX」", str(_message.get("content", "")) == "国王收回了 {0}", str(_message.get("content", "")))
    _check(
        "收回消息是 WARN 色", 
        int(_message.get("type", -1)) == MessageConstants.MESSAGE_TYPE_ENUM.WARN and _message.get("color") == MessageConstants.MESSAGE_COLOR_ENUM.IMPORTANT
    )

    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.LUCIANA
    var _king_uid_str: String = _king_uid(_country_code)
    var _village: String = _buy_for_rules(_country_code, 10)
    _check("露西安纳买下一座村（消息用例）", _village != "")
    if _village == "":
        _reset_buy_records()
        _reset_player("", 0)
        return

    var _village_name: String = LocationUtils.get_location_name_by_location_code(_village)
    _set_king_relation(_king_uid_str, -50)
    _run_day(1)

    var _last_message: Dictionary = {}
    if not GlobalMessageInterface.message_list.is_empty():
        _last_message = GlobalMessageInterface.message_list[GlobalMessageInterface.message_list.size() - 1]
    _check(
        "收回时弹的是「国王收回了 XX」", 
        str(_last_message.get("content", "")) == "国王收回了 " + _village_name, 
        str(_last_message.get("content", ""))
    )
    _check(
        "收回消息是 WARN 类型", 
        int(_last_message.get("message_type", -1)) == MessageConstants.MESSAGE_TYPE_ENUM.WARN
    )

    _reset_buy_records()
    _reset_player("", 0)


# ------------------------------------------------------------------ 15. 买前国王念三条守则


func _test_buy_entry_rule_texts() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.EDRAS
    var _king_uid_str: String = _king_uid(_country_code)
    _reset_buy_records()
    _clear_fake_positions()
    _reset_player(_country_code, 999999)

    var _entry: Dictionary = BUY_DIALOGUE.get_buy_entry_option(_country_code, _king_uid_str)
    if _entry.is_empty():
        _check("艾德拉斯有买村入口（守则文案用例）", false)
        _reset_buy_records()
        _reset_player("", 0)
        return

    # 国王先开口 → 后果 → 三条守则，一共 5 段
    var _text_list: Array = []
    var _tail: Dictionary = _walk_lines(_entry, _text_list)
    _check("买前国王念 5 段台词", _text_list.size() == 5, str(_text_list.size()))
    _check("先说要买地", str(_text_list[0]) == EconomyFiefConstants.MSG_BUY_VILLAGE_ASK, str(_text_list[0]))
    _check("接着说犯一条就收回、钱不退", str(_text_list[1]) == EconomyFiefConstants.MSG_RULE_INTRO, str(_text_list[1]))
    _check(
        "三条守则都念了", 
        str(_text_list[2]) == EconomyFiefConstants.RULE_TEXT_ONE
        and str(_text_list[3]) == EconomyFiefConstants.RULE_TEXT_TWO
        and str(_text_list[4]) == EconomyFiefConstants.RULE_TEXT_THREE, 
        str(_text_list)
    )
    _check("守则第二条写明打本国领主也算翻脸", EconomyFiefConstants.RULE_TEXT_TWO.find("打本国的领主") >= 0, EconomyFiefConstants.RULE_TEXT_TWO)

    # 没买之前列表标题就写「每个王国只能买一座」
    _check(
        "列表标题写明每国只能买一座", 
        str(_tail.get("option_content", "")) == EconomyFiefConstants.MSG_BUY_LIST_TITLE, 
        str(_tail.get("option_content", ""))
    )

    # 玩家台词改成答应守则
    var _village_option: Dictionary = _tail.option_list[0]
    var _player_line: String = str(_village_option.content[0].clist[0])
    _check(
        "玩家台词改成「我答应守则」", 
        _player_line == EconomyFiefConstants.MSG_BUY_VILLAGE_PLAYER_YES and _player_line.find("守则") >= 0, 
        _player_line
    )

    _reset_buy_records()
    _reset_player("", 0)


# 国王多段台词是一段一个 step 串起来的：顺着 next 收台词，直到不是台词的那一步（选项或结束）
func _walk_lines(_option: Dictionary, _lines: Array) -> Dictionary:
    var _step = _option.get("next", {})
    while _step is Dictionary and _step.get("step_type", -1) == DialogueConstants.STEP_TYPE_ENUM.DIALOG:
        _lines.append(str(_step.content[0].clist[0]))
        _step = _step.get("next", {})
    return _step if _step is Dictionary else {}


# ------------------------------------------------------------------ 16. 买后的「村庄守则」入口


func _test_village_rules_option() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.EDRAS
    var _king_uid_str: String = _king_uid(_country_code)
    _reset_buy_records()
    _clear_fake_positions()
    _reset_player(_country_code, 999999)

    _check("没买过村时没有「村庄守则」", BUY_DIALOGUE.get_village_rules_option(_country_code, _king_uid_str).is_empty())

    var _village: String = _buy_for_rules(_country_code, 10)
    _check("艾德拉斯买下一座村（守则入口用例）", _village != "")
    if _village == "":
        _reset_buy_records()
        _reset_player("", 0)
        return

    var _rule_option: Dictionary = BUY_DIALOGUE.get_village_rules_option(_country_code, _king_uid_str)
    _check("买过村后有「村庄守则」", not _rule_option.is_empty())
    _check(
        "入口名字是「村庄守则」", 
        str(_rule_option.get("oname", "")) == EconomyFiefConstants.OPTION_NAME_VILLAGE_RULES, 
        str(_rule_option.get("oname", ""))
    )

    # 逐条显示: 开场 + 三条 + 关系数值
    var _rule_lines: Array = []
    _walk_lines(_rule_option, _rule_lines)
    _check("守则逐条显示 3 条 + 关系数值", _rule_lines.size() == 5, str(_rule_lines.size()))
    var _first_rule_line: String = str(_rule_lines[1])
    _check(
        "第一条后面跟状态「没事」", 
        _first_rule_line == EconomyFiefConstants.MSG_RULE_LINE.format([
            EconomyFiefConstants.RULE_TEXT_ONE, 
            EconomyFiefConstants.get_rule_state_text(EconomyFiefConstants.RULE_STATE_ENUM.OK), 
        ]), 
        _first_rule_line
    )
    var _relation_line: String = str(_rule_lines[4])
    _check(
        "同时显示国王关系数值", 
        _relation_line == EconomyFiefConstants.MSG_RULE_RELATION.format([
            str(SoldierUtils.get_player_relation_value_int(_king_uid_str))
        ]), 
        _relation_line
    )

    # 状态现算: 关系掉到 -20 后同一条入口显示「快犯了」
    # 基线也写成 -20（昨天就已经是 -20），免得撞上单日净跌判据
    _set_king_relation(_king_uid_str, -20)
    EconomyFiefConstants.set_king_relation_record(_country_code, -20)
    var _rule_option_2: Dictionary = BUY_DIALOGUE.get_village_rules_option(_country_code, _king_uid_str)
    var _rule_lines_2: Array = []
    _walk_lines(_rule_option_2, _rule_lines_2)
    var _second_rule_line: String = str(_rule_lines_2[2])
    _check(
        "关系掉了后第二条显示「快犯了」", 
        _second_rule_line == EconomyFiefConstants.MSG_RULE_LINE.format([
            EconomyFiefConstants.RULE_TEXT_TWO, 
            EconomyFiefConstants.get_rule_state_text(EconomyFiefConstants.RULE_STATE_ENUM.WARNING), 
        ]), 
        _second_rule_line
    )

    # 村被收走后入口不再出现
    SoldierUtils.get_player_hero_json()["fief_info"] = []
    _check("村不在了就没有「村庄守则」", BUY_DIALOGUE.get_village_rules_option(_country_code, _king_uid_str).is_empty())

    _reset_buy_records()
    _reset_player("", 0)



# ------------------------------------------------------------------ 17. 互审要改的两条 + 老存档


func _test_review_fix_cases() -> void :
    var _country_code: String = WSCountryData.COUNTRY_NAME_ENUM.EDRAS
    var _king_uid_str: String = _king_uid(_country_code)
    var _village: String = _buy_for_rules(_country_code, 10)
    _check("艾德拉斯买下一座村（互审用例）", _village != "")
    if _village == "":
        _reset_buy_records()
        _reset_player("", 0)
        return

    # 买成了才说「归你了」
    var _ok_text: String = DialogueCustomUtils.mod_buy_village_done_text(_village, _country_code)
    _check(
        "买成了才说「归你了」", 
        _ok_text == EconomyFiefConstants.MSG_BUY_VILLAGE_DONE.format([
            LocationUtils.get_location_name_by_location_code(_village), 
            str(EconomyFiefConstants.get_buy_price(_village)), 
        ]), 
        _ok_text
    )

    # 这个王国已经买过别的村: 再点另一座，买不成，也不再说「归你了」
    var _other: String = ""
    for _code: String in BUY_DIALOGUE.get_buy_candidate_list(_country_code, _king_uid_str):
        if _code != _village:
            _other = str(_code)
            break
    _check("同国还有另一座候选村", _other != "")
    if _other != "":
        var _option: Dictionary = BUY_DIALOGUE._make_village_option(_other, _country_code, _king_uid_str)
        var _next_block: Dictionary = _option.next.content[0]
        _check(
            "成交台词改成按结果取", 
            str(_next_block.clist[0]) == "#{0}" and str(_next_block.str_from_func[0].func_name) == "mod_buy_village_done_text", 
            str(_next_block)
        )
        var _bought: bool = DialogueCustomUtils.mod_buy_village_buy(_other, _country_code, _king_uid_str)
        _check("已买过之后同国再买返回 false", not _bought)
        var _fail_text: String = DialogueUtils.handle_str_from_func(str(_next_block.clist[0]), _next_block.str_from_func)
        _check("没买成不说「归你了」", _fail_text.find("归你了") < 0, _fail_text)
        _check(
            "没买成时说上限那句", 
            _fail_text == EconomyFiefConstants.MSG_BUY_VILLAGE_LIMIT.format([
                LocationUtils.get_location_name_by_location_code(_village)
            ]), 
            _fail_text
        )
        _check("渲染后没有残留占位符", _fail_text.find("#{0}") < 0 and _fail_text != "", _fail_text)

    # 国王 uid 为空时不收回
    EconomyFiefConstants.take_back_bought_village("__NO_SUCH_COUNTRY__", _village)
    _check("国王 uid 为空时不收回", _player_fief_list().has(_village), str(_player_fief_list()))

    # 老存档: 两个键完全不存在
    var _data: Dictionary = EconomyUtils.get_economy_data()
    _data.erase(EconomyFiefConstants.KEY_BOUGHT_VILLAGE_BY_COUNTRY)
    _data.erase(EconomyFiefConstants.KEY_KING_RELATION_BY_COUNTRY)
    _check(
        "老存档没有买村记录键时读出来是空", 
        EconomyFiefConstants.get_bought_village_code(_country_code) == "" and not EconomyFiefConstants.has_bought_village(_country_code)
    )
    EconomyFiefConstants.on_day_pass_village_rules()
    _check("老存档跑每日检查后还是没买过", not EconomyFiefConstants.has_bought_village(_country_code))

    _reset_buy_records()
    _reset_player("", 0)
