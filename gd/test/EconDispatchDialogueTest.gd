# 经营支柱 M7 第 2 步: 派遣对话入口 自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconDispatchDialogueTest.tscn
#
# 取模板的写法照 gd/test/EconBountyTest.gd：真的建一支已任命分队（MWTeamVillager），
# 用队伍自己的 get_dialogue_template(a, b) 拿到 AppointedHeroDialogue 的模板，
# 再照 DialogueInterface._choose_content_json / _on_dialogue_option_interface_choose
# 的规则（第一条成立的 content、选项的 next 优先于 content 的 next）把选项和台词读出来。
# 覆盖（任务书第 2 步的断言）：
#   1. 顶层顺序：行动指令 → 派遣 / 差事 → 兵力调配 → 分队驻扎 → 离开
#   2. 选项名、台词、列表项、回话、说明句一字不差（下面 const 里是定稿原文，故意不引用常量）
#   3. 8 条拦截说明各出现一次，说明完回到顶层选项
#   4. 押运 / 守店 / 清剿三个活的列表项：格式、custom_func、台词、回话
#   5. 取消差事后差事结束、巡逻中心 = 分队当前位置
#   6. 结构：DIALOG 一段一行、选项带说明时 next 只写在 content 上（否则会被选项的 next 盖掉）
extends Node


const SOLDIER_UID: String = "regular_soldier_0039"
const SQUAD_SOLDIER_COUNT: int = 8
# 分队长：用玩家自己的英雄（uid 不以 mod_ 开头，才会走 AppointedHeroDialogue）
const SQUAD_HERO_UID: String = CreateCharacterConstants.PLAYER_HERO_CODE
const OPTION_BUTTON_SCENE = preload("res://tscn/baseModule/button/DialogueOptionButton.tscn")

# 定稿 §3 的原文（一字不差；测试故意写死，不引用常量，常量写错时才测得出来）
const T_ACTION: String = "行动指令"
const T_DISPATCH: String = "派遣"
const T_DISPATCH_LINE: String = "给你派个活。"
const T_BUSY: String = "差事"
const T_BUSY_LINE: String = "我正在{0}，期限 {1} 天。"
const T_CANCEL: String = "取消差事"
const T_CANCEL_LINE: String = "差事不用做了，原地待命。"
const T_CANCEL_REPLY: String = "好的，我们在此待命。"
const T_BACK: String = "返回"
const T_BACK_LINE: String = "算了，没什么。"
const T_BACK_DISPATCH_LINE: String = "算了，不派了。"
const T_ESCORT: String = "押运"
const T_ESCORT_LINE: String = "替商队押运一趟货。"
const T_GUARD: String = "守店"
const T_GUARD_LINE: String = "去替我看店，每天 {0} 德里。"
const T_CLEAR: String = "清剿"
const T_CLEAR_LINE: String = "去清剿附近的弱匪。"
const T_TROOP: String = "兵力调配"
const T_GARRISON: String = "分队驻扎"
const T_LEAVE: String = "离开"
const T_LIST_ESCORT: String = "{0} · {1} 德里"
const T_LIST_GUARD: String = "{0} · {1} 德里"
const T_LIST_CLEAR: String = "{0} · {1} 人"
const T_SPEECH_ESCORT: String = "就押运去{0}。"
const T_SPEECH_GUARD: String = "就去守{0}的货铺。"
const T_SPEECH_CLEAR: String = "就去{0}清剿弱匪。"
const T_REPLY_ESCORT: String = "明白！这就押运去{0}。"
const T_REPLY_GUARD: String = "明白！这就去{0}看店。"
const T_REPLY_CLEAR: String = "明白！这就去{0}清剿弱匪。"
# 8 条说明，按定稿的顺序
const T_BLOCK_LIST: Array = [
    "（已经有一支分队在办差事了。）",
    "（分队正在打仗，现在派不了。）",
    "（分队里有临时兵，不能派遣。）",
    "（分队至少要 5 名士兵才能派遣。）",
    "（要先有小商人执照才能接押运。）",
    "（附近没有可押运的城。）",
    "（还没有货铺可以守。）",
    "（清剿还没开放。）",
]
# 任务书列的 15 个薄封装
const WRAPPER_LIST: Array = [
    "econ_dispatch_is_active",
    "econ_dispatch_busy_elsewhere",
    "econ_dispatch_in_battle",
    "econ_dispatch_has_temp_soldier",
    "econ_dispatch_too_few_soldiers",
    "econ_dispatch_license_ok",
    "econ_dispatch_has_escort_option",
    "econ_dispatch_has_shop",
    "econ_dispatch_raid_open",
    "econ_dispatch_start",
    "econ_dispatch_cancel",
    "econ_dispatch_get_escort_options",
    "econ_dispatch_get_guard_options",
    "econ_dispatch_get_clear_options",
    "econ_dispatch_status_text",
]

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _city_code_list: Array = []
var _squad_uid: String = ""
var _squad_node = null
var _a_info: Dictionary = {}
var _b_info: Dictionary = {}


func _ready() -> void :
    await _setup_world()
    if _mworld == null or _squad_node == null:
        print("ECON_DISPATCH_DIALOGUE_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_wrappers()
    _test_top_menu()
    _test_kind_menus()
    _test_block_list()
    _test_busy_and_cancel()
    _test_structure()
    _test_text_fit()

    print("ECON_DISPATCH_DIALOGUE_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 环境

func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        _check("大地图场景能加载", false)
        return
    _check("大地图场景能加载", true)

    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    # 停掉世界时钟，改由测试手动推天数（不要 stop() 整棵树，队伍状态机要走）
    _mworld.mw_clock_and_day_light_controller_node.stop()

    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.CITY
    ):
        if GlobalLocationData.get_location_point(_location_code) != Vector2.ZERO:
            _city_code_list.append(_location_code)
    _check("找到城", _city_code_list.size() >= 4, "实际 " + str(_city_code_list.size()))

    _reset_dispatch_data()
    _create_squad(GlobalLocationData.get_location_point(_first_city_code()))
    _check("分队建出来了", _squad_node != null, "create_team 没落出节点")


# 每次测一件事之前把差事数据和钱恢复到干净状态
func _reset_dispatch_data(_money: int = 100000) -> void :
    WSData.player_data.money = _money
    WSData.economy_data = {}
    WSData.system_counter = 1.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    # 小商人执照：押运的门槛
    WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 1, "bought_day": 0}

# 第 4 步的清剿模块：临时关掉 / 打开它的脚本缓存，让「没合进来」和「合进来了」两条分支都测到
# （只动 EconomyDispatchUtils 自己的静态变量，不碰任何游戏数据；和第 1 步测试同一套写法）
func _set_raid_module_loaded(_loaded: bool) -> void :
    EconomyDispatchUtils._raid_script_loaded = true
    EconomyDispatchUtils._raid_script = (
        load(EconomyDispatchConstants.RAID_UTILS_PATH) if _loaded else null
    )


func _create_squad(_position: Vector2, _soldier_count: int = SQUAD_SOLDIER_COUNT) -> void:
    _free_squad()

    var _hero_json: Dictionary = {
        "uid": SQUAD_HERO_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
    }
    for _member in WSData.player_data.team:
        if _member is Dictionary and str(_member.get("uid", "")) == SQUAD_HERO_UID:
            _hero_json = _member.duplicate(true)
            break

    var _team_list: Array = [_hero_json]
    for _index in range(_soldier_count):
        _team_list.append({
            "uid": SOLDIER_UID,
            "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        })

    var _json: Dictionary = {
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
        "position": _position,
        "behavior_data": {
            "patrol_origin_position": _position,
            "patrol_radius": 150.0,
            "move_distance_interval": [30, 80],
        },
        "money": 100,
        "goods": [],
        "team": _team_list,
        "origin_location_code": "",
        "belong_country": "",
        "ignore_food_consume": true,
        "current_food_morale": 20,
        "food_stock_value": 100,
        "leader_uid": SQUAD_HERO_UID,
        "team_name": "测试分队",
        "appointed_leader_uid": SQUAD_HERO_UID,
        "looting_level": 1,
        "battle_win_count": 0,
    }
    _mworld.create_team(_json)
    _squad_uid = str(_json.get("uid", ""))
    _squad_node = WSData.get_team_node(_squad_uid)


func _free_squad() -> void :
    if _squad_node != null and is_instance_valid(_squad_node):
        _squad_node.queue_free()
    _squad_node = null
    _squad_uid = ""


func _first_city_code() -> String:
    return str(_city_code_list[0]) if not _city_code_list.is_empty() else ""


# 租一家货铺（守店要用）
func _rent_any_shop() -> String:
    for _location_code: String in _city_code_list:
        if EconomyShopUtils.has_shop(_location_code):
            return _location_code
        var _result: Dictionary = EconomyShopUtils.rent(_location_code)
        if bool(_result.get("ok", false)):
            return _location_code
    return ""


# ------------------------------------------------------------------ 读模板（照对话引擎的规则）

# 真的走 MWTeamVillager.get_dialogue_template → AppointedHeroDialogue
func _template() -> Dictionary:
    _a_info = _mworld.player_team_node.get_dialogue_info()
    _b_info = _squad_node.get_dialogue_info()
    return _squad_node.get_dialogue_template(_a_info, _b_info)


# 这一步玩家能看到的选项名（照 DialogueOptionInterface.init：选项自己的条件成立才显示）
func _option_names(_step: Dictionary) -> Array:
    var _names: Array = []
    if not (_step is Dictionary):
        return _names
    var _turn = _step.get("turn", DialogueConstants.SPEAKER_ENUM.A)
    for _option in _step.get("option_list", []):
        if not (_option is Dictionary):
            continue
        if not DialogueUtils.condition_match(_option, _turn, _a_info, _b_info):
            continue
        _names.append(str(_option.get("oname", "")))
    return _names


func _option(_step: Dictionary, _oname: String) -> Dictionary:
    if not (_step is Dictionary):
        return {}
    var _turn = _step.get("turn", DialogueConstants.SPEAKER_ENUM.A)
    for _option_json in _step.get("option_list", []):
        if not (_option_json is Dictionary):
            continue
        if str(_option_json.get("oname", "")) != _oname:
            continue
        if not DialogueUtils.condition_match(_option_json, _turn, _a_info, _b_info):
            continue
        return _option_json
    return {}


# 选中这个选项时显示的那一行（照 DialogueInterface._choose_content_json：第一条成立的）
func _shown_line(_option_json: Dictionary) -> String:
    var _item: Dictionary = _shown_content(_option_json)
    if _item.is_empty():
        return ""
    var _clist = _item.get("clist", [])
    if _clist is Array and not _clist.is_empty():
        return str(_clist[0])
    return ""


func _shown_content(_option_json: Dictionary) -> Dictionary:
    var _turn = _option_json.get("turn", DialogueConstants.SPEAKER_ENUM.A)
    for _item in _option_json.get("content", []):
        if not (_item is Dictionary):
            continue
        if DialogueUtils.condition_match(_item, _turn, _a_info, _b_info):
            return _item
    return {}


# 选中这个选项之后走到哪一步（照 _on_dialogue_option_interface_choose：选项的 next 优先）
func _next_step(_option_json: Dictionary) -> Dictionary:
    if _option_json.has("next") and _option_json.get("next") is Dictionary:
        return _option_json.get("next")
    var _item: Dictionary = _shown_content(_option_json)
    if _item.has("next") and _item.get("next") is Dictionary:
        return _item.get("next")
    return {}


# 从顶层一路点到 _path 里的选项名，返回最后一个选项
func _walk(_path: Array) -> Dictionary:
    var _step: Dictionary = _template()
    var _last: Dictionary = {}
    for _oname: String in _path:
        _last = _option(_step, _oname)
        if _last.is_empty():
            return {}
        _step = _next_step(_last)
    return _last


# ------------------------------------------------------------------ 文案工具

func _replace(_template_text: String, _values: Array) -> String:
    return StringUtils.replace(_template_text, _values)


# 树里所有玩家可见的字（选项名、台词、旁白）
func _collect_texts(_node, _out: Array) -> void :
    if _node is Array:
        for _item in _node:
            _collect_texts(_item, _out)
        return
    if not (_node is Dictionary):
        return
    for _key in _node:
        var _value = _node[_key]
        if _key == "clist" and _value is Array:
            for _line in _value:
                _out.append(str(_line))
            continue
        if _key == "oname":
            _out.append(str(_value))
            continue
        if _key == "option_content":
            _out.append(str(_value))
            continue
        _collect_texts(_value, _out)


func _count_text(_text: String) -> int:
    var _all: Array = []
    _collect_texts(_template(), _all)
    var _count: int = 0
    for _line in _all:
        if str(_line) == _text:
            _count += 1
    return _count


# 树里所有 step
func _collect_steps(_node, _out: Array) -> void :
    if _node is Array:
        for _item in _node:
            _collect_steps(_item, _out)
        return
    if not (_node is Dictionary):
        return
    if _node.has("step_type"):
        _out.append(_node)
    for _key in _node:
        _collect_steps(_node[_key], _out)

# 玩家真能看到的那几行（content 项自己的条件成立才算）：这句出现几次
func _count_visible_text(_text: String) -> int:
    var _line_list: Array = []
    _collect_visible_texts(_template(), _line_list)
    var _count: int = 0
    for _line in _line_list:
        if str(_line) == _text:
            _count += 1
    return _count


func _collect_visible_texts(_node, _out: Array) -> void :
    if _node is Array:
        for _item in _node:
            _collect_visible_texts(_item, _out)
        return
    if not (_node is Dictionary):
        return
    if _node.has("clist") and _node.get("clist") is Array:
        if DialogueUtils.condition_match(
                _node, DialogueConstants.SPEAKER_ENUM.A, _a_info, _b_info
        ):
            for _line in _node.get("clist"):
                _out.append(str(_line))
    for _key in _node:
        _collect_visible_texts(_node[_key], _out)
# 静态函数不在实例方法表里，DialogueCustomUtils.has_method() 是解析错误；
# 对话引擎自己用的是 Callable(DialogueCustomUtils, 名字)，这里照它的写法判断
func _has_static(_func_name: String) -> bool:
    return Callable(DialogueCustomUtils, _func_name).is_valid()


# ------------------------------------------------------------------ 1. 15 个薄封装

func _test_wrappers() -> void :
    var _missing: Array = []
    for _func_name: String in WRAPPER_LIST:
        if not _has_static(_func_name):
            _missing.append(_func_name)
    _check("15 个 econ_dispatch_ 薄封装都在 DialogueCustomUtils 上", _missing.is_empty(),
        str(_missing))
    _check("薄封装：没有差事时 is_active 为假",
        not DialogueCustomUtils.econ_dispatch_is_active(SQUAD_HERO_UID))
    _check("薄封装：没有差事时状态台词是空串",
        DialogueCustomUtils.econ_dispatch_status_text(SQUAD_HERO_UID) == "")
    _check("薄封装：小商人执照已买，license_ok 为真",
        DialogueCustomUtils.econ_dispatch_license_ok())
    _check("薄封装：押运有可选城",
        DialogueCustomUtils.econ_dispatch_has_escort_option(SQUAD_HERO_UID))


# ------------------------------------------------------------------ 2. 顶层菜单

func _test_top_menu() -> void :
    _reset_dispatch_data()
    var _step: Dictionary = _template()
    _check("顶层是选项步骤",
        int(_step.get("step_type", -1)) == DialogueConstants.STEP_TYPE_ENUM.OPTION)
    var _names: Array = _option_names(_step)
    var _expect: Array = [T_ACTION, T_DISPATCH, T_TROOP, T_GARRISON, T_LEAVE]
    _check("顶层顺序：行动指令 → 派遣 → 兵力调配 → 分队驻扎 → 离开", _names == _expect,
        str(_names))

    var _dispatch: Dictionary = _option(_step, T_DISPATCH)
    _check("「派遣」台词一字不差", _shown_line(_dispatch) == T_DISPATCH_LINE,
        _shown_line(_dispatch))
    _check("「派遣」没有自己的 next（next 只写在 content 上，否则会盖掉说明的去向）",
        not _dispatch.has("next"))
    var _content_list: Array = _dispatch.get("content", [])
    var _all_has_next: bool = true
    for _item in _content_list:
        if not (_item is Dictionary) or not _item.has("next"):
            _all_has_next = false
    _check("「派遣」每条 content 都带 next", _all_has_next, str(_content_list.size()))
    _check("「派遣」共 5 条 content（4 条说明 + 那句台词）", _content_list.size() == 5,
        str(_content_list.size()))

    # 顶层那一步不写 turn，条件函数不看 turn，这里补一句：没有差事时不能出现「差事」
    _check("没有差事时顶层没有「差事」", not _names.has(T_BUSY), str(_names))


# ------------------------------------------------------------------ 3. 三个活的子菜单和列表

func _test_kind_menus() -> void :
    _reset_dispatch_data()
    _rent_any_shop()

    var _step: Dictionary = _next_step(_walk([T_DISPATCH]))
    _check("「派遣」之后是选项步骤",
        int(_step.get("step_type", -1)) == DialogueConstants.STEP_TYPE_ENUM.OPTION)
    var _names: Array = _option_names(_step)
    _check("派遣子菜单顺序：押运 → 守店 → 清剿 → 返回",
        _names == [T_ESCORT, T_GUARD, T_CLEAR, T_BACK], str(_names))

    var _escort: Dictionary = _option(_step, T_ESCORT)
    _check("「押运」台词一字不差", _shown_line(_escort) == T_ESCORT_LINE, _shown_line(_escort))
    _check("「押运」没有自己的 next", not _escort.has("next"))

    # 押运的列表：每项 oname = 城名 · 赏金 N 德里，台词 = 就押运去{城名}。
    var _list_step: Dictionary = _next_step(_escort)
    _check("「押运」之后是选城列表",
        int(_list_step.get("step_type", -1)) == DialogueConstants.STEP_TYPE_ENUM.OPTION)
    var _list_names: Array = _option_names(_list_step)
    _check("押运列表 1~3 项", _list_names.size() >= 1 and _list_names.size() <= 3,
        str(_list_names))
    var _escort_ok: bool = true
    var _escort_detail: String = ""
    for _oname: String in _list_names:
        var _item: Dictionary = _option(_list_step, _oname)
        var _custom: Dictionary = _item.get("custom_func", {})
        var _params: Array = _custom.get("params", [])
        if str(_custom.get("func_name", "")) != "econ_dispatch_start":
            _escort_ok = false
            _escort_detail += " func_name=" + str(_custom.get("func_name", ""))
        if _params.size() != 3 or str(_params[0]) != SQUAD_HERO_UID \
                or str(_params[1]) != EconomyDispatchConstants.KIND_ESCORT:
            _escort_ok = false
            _escort_detail += " params=" + str(_params)
        var _code: String = str(_params[2]) if _params.size() == 3 else ""
        var _city_name: String = LocationUtils.get_location_name_by_location_code(_code)
        var _reward: int = EconomyDispatchUtils.get_escort_reward(
            EconomyTrackUtils.estimate_travel_days(
                _squad_node.global_position, GlobalLocationData.get_location_point(_code)))
        var _expect_oname: String = _replace(T_LIST_ESCORT, [_city_name, _reward])
        if _oname != _expect_oname:
            _escort_ok = false
            _escort_detail += " oname=" + _oname + " 期望 " + _expect_oname
        var _expect_speech: String = _replace(T_SPEECH_ESCORT, [_city_name])
        if _shown_line(_item) != _expect_speech:
            _escort_ok = false
            _escort_detail += " 台词=" + _shown_line(_item)
        var _reply_step: Dictionary = _next_step(_item)
        if int(_reply_step.get("step_type", -1)) != DialogueConstants.STEP_TYPE_ENUM.DIALOG:
            _escort_ok = false
            _escort_detail += " 回话不是 DIALOG 步骤"
        if _shown_line(_reply_step) != _replace(T_REPLY_ESCORT, [_city_name]):
            _escort_ok = false
            _escort_detail += " 回话=" + _shown_line(_reply_step)
        if int(_reply_step.get("turn", -1)) != DialogueConstants.SPEAKER_ENUM.B:
            _escort_ok = false
            _escort_detail += " 回话不是分队长说的"
    _check("押运列表：格式、custom_func、台词、回话都对", _escort_ok, _escort_detail)
    print("  [文案] 押运列表：", _list_names)

    # 守店
    var _guard: Dictionary = _option(_step, T_GUARD)
    _check("「守店」台词一字不差（带每天多少德里）",
        _shown_line(_guard) == _replace(T_GUARD_LINE, [EconomyDispatchConstants.GUARD_REWARD_PER_DAY]),
        _shown_line(_guard))
    var _guard_list_step: Dictionary = _next_step(_guard)
    var _guard_names: Array = _option_names(_guard_list_step)
    _check("守店列表 1~3 项", _guard_names.size() >= 1 and _guard_names.size() <= 3,
        str(_guard_names))
    var _guard_ok: bool = true
    var _guard_detail: String = ""
    for _oname: String in _guard_names:
        var _item: Dictionary = _option(_guard_list_step, _oname)
        var _params: Array = _item.get("custom_func", {}).get("params", [])
        var _code: String = str(_params[2]) if _params.size() == 3 else ""
        var _city_name: String = LocationUtils.get_location_name_by_location_code(_code)
        var _expect_oname: String = _replace(
            T_LIST_GUARD, [_city_name,
                    EconomyDispatchConstants.GUARD_REWARD_PER_DAY
                            * EconomyDispatchConstants.GUARD_TERM_DAYS])
        if _oname != _expect_oname:
            _guard_ok = false
            _guard_detail += " oname=" + _oname + " 期望 " + _expect_oname
        if _shown_line(_item) != _replace(T_SPEECH_GUARD, [_city_name]):
            _guard_ok = false
            _guard_detail += " 台词=" + _shown_line(_item)
        if _shown_line(_next_step(_item)) != _replace(T_REPLY_GUARD, [_city_name]):
            _guard_ok = false
            _guard_detail += " 回话=" + _shown_line(_next_step(_item))
        if not EconomyShopUtils.has_shop(_code):
            _guard_ok = false
            _guard_detail += " 这座城没有货铺：" + _code
    _check("守店列表：格式、台词、回话都对，且都是自己有货铺的城", _guard_ok, _guard_detail)
    print("  [文案] 守店列表：", _guard_names)

    # 清剿：两种状态都要测——模块在（开放，能选村）/ 模块不在（「清剿还没开放」）
    _set_raid_module_loaded(true)
    var _clear: Dictionary = _option(_step, T_CLEAR)
    _check("清剿开放时「清剿」的台词一字不差", _shown_line(_clear) == T_CLEAR_LINE,
        _shown_line(_clear))
    var _clear_list_step: Dictionary = _next_step(_clear)
    var _clear_names: Array = _option_names(_clear_list_step)
    _check("清剿列表 1~3 项", _clear_names.size() >= 1 and _clear_names.size() <= 3,
        str(_clear_names))
    var _clear_ok: bool = true
    var _clear_detail: String = ""
    for _oname: String in _clear_names:
        var _item: Dictionary = _option(_clear_list_step, _oname)
        var _params: Array = _item.get("custom_func", {}).get("params", [])
        var _code: String = str(_params[2]) if _params.size() == 3 else ""
        var _village_name: String = LocationUtils.get_location_name_by_location_code(_code)
        var _expect_oname: String = _replace(
            T_LIST_CLEAR, [_village_name, EconomyDispatchConstants.GANG_COUNT])
        if str(_params[0]) != SQUAD_HERO_UID \
                or str(_params[1]) != EconomyDispatchConstants.KIND_CLEAR:
            _clear_ok = false
            _clear_detail += " params=" + str(_params)
        if _oname != _expect_oname:
            _clear_ok = false
            _clear_detail += " oname=" + _oname + " 期望 " + _expect_oname
        if _shown_line(_item) != _replace(T_SPEECH_CLEAR, [_village_name]):
            _clear_ok = false
            _clear_detail += " 台词=" + _shown_line(_item)
        if _shown_line(_next_step(_item)) != _replace(T_REPLY_CLEAR, [_village_name]):
            _clear_ok = false
            _clear_detail += " 回话=" + _shown_line(_next_step(_item))
    _check("清剿列表：格式、custom_func、台词、回话都对", _clear_ok, _clear_detail)
    print("  [文案] 清剿列表：", _clear_names)

    # 模块不在：显示「（清剿还没开放。）」，没有列表
    _set_raid_module_loaded(false)
    var _closed: Dictionary = _option(_step, T_CLEAR)
    _check("清剿没开放时「清剿」说的是「（清剿还没开放。）」",
        _shown_line(_closed) == T_BLOCK_LIST[7], _shown_line(_closed))
    _check("清剿没开放时「清剿」不进列表（说完回顶层）",
        _option_names(_next_step(_closed)) == [T_ACTION, T_DISPATCH, T_TROOP, T_GARRISON, T_LEAVE],
        str(_option_names(_next_step(_closed))))
    _set_raid_module_loaded(true)


# ------------------------------------------------------------------ 4. 8 条说明各出现一次

func _test_block_list() -> void :
    _reset_dispatch_data()
    _rent_any_shop()

    # 1) 已经有一支分队在办差事了
    EconomyDispatchUtils.get_dispatch_list().append({
        EconomyDispatchConstants.FIELD_ID: 9000,
        EconomyDispatchConstants.FIELD_KIND: EconomyDispatchConstants.KIND_ESCORT,
        EconomyDispatchConstants.FIELD_HERO_UID: "other_hero_uid",
        EconomyDispatchConstants.FIELD_TEAM_UID: "fake_team",
        EconomyDispatchConstants.FIELD_LOCATION_CODE: _first_city_code(),
        EconomyDispatchConstants.FIELD_GANG_TEAM_UID: "",
        EconomyDispatchConstants.FIELD_START_DAY: 1,
        EconomyDispatchConstants.FIELD_DUE_DAY: 20,
        EconomyDispatchConstants.FIELD_TRAVEL_DAYS: 3,
        EconomyDispatchConstants.FIELD_REWARD: 180,
        EconomyDispatchConstants.FIELD_WINS_AT_START: 0,
        EconomyDispatchConstants.FIELD_WINS_PAID: 0,
        EconomyDispatchConstants.FIELD_GUARD_DAYS: 0,
        EconomyDispatchConstants.FIELD_STATUS: EconomyDispatchConstants.STATUS_ACTIVE,
        EconomyDispatchConstants.FIELD_SETTLED_DAY: 0,
        EconomyDispatchConstants.FIELD_PAID: 0,
    })
    _check_block(T_BLOCK_LIST[0], [T_DISPATCH])
    WSData.economy_data[EconomyDispatchConstants.KEY_DISPATCHES] = []

    # 2) 分队正在打仗
    _squad_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK)
    # 打仗时顶层会多一条「加入战斗」，其余顺序不变
    _check_block(T_BLOCK_LIST[1], [T_DISPATCH],
        ["加入战斗", T_ACTION, T_DISPATCH, T_TROOP, T_GARRISON, T_LEAVE])
    _squad_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.THINKING)

    # 3) 分队里有临时兵
    _squad_node.json["team"].append({
        "uid": SOLDIER_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        EconomyHireConstants.SOLDIER_FIELD_HIRE_ID: "econ_hire_fake",
    })
    _check_block(T_BLOCK_LIST[2], [T_DISPATCH])
    _squad_node.json["team"].pop_back()

    # 4) 不足 5 人
    var _full_list: Array = _squad_node.json["team"]
    _squad_node.json["team"] = _full_list.slice(0, 3)
    _check_block(T_BLOCK_LIST[3], [T_DISPATCH])
    _squad_node.json["team"] = _full_list

    # 5) 没有小商人执照
    WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 0, "bought_day": 0}
    _check_block(T_BLOCK_LIST[4], [T_DISPATCH, T_ESCORT])
    WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 1, "bought_day": 0}

    # 6) 附近没有可押运的城
    var _saved_city_dic: Dictionary = GlobalLocationData.city_node_dic.duplicate()
    GlobalLocationData.city_node_dic.clear()
    _check_block(T_BLOCK_LIST[5], [T_DISPATCH, T_ESCORT])
    GlobalLocationData.city_node_dic = _saved_city_dic

    # 7) 还没有货铺可以守
    var _saved_shop_dic: Dictionary = WSData.economy_data.get(
        EconomyShopConstants.DATA_KEY_SHOPS, {}
    ).duplicate(true)
    WSData.economy_data[EconomyShopConstants.DATA_KEY_SHOPS] = {}
    _check_block(T_BLOCK_LIST[6], [T_DISPATCH, T_GUARD])
    WSData.economy_data[EconomyShopConstants.DATA_KEY_SHOPS] = _saved_shop_dic

    # 8) 清剿还没开放（第 4 步的模块不在）
    _set_raid_module_loaded(false)
    _check_block(T_BLOCK_LIST[7], [T_DISPATCH, T_CLEAR])

    # 每条说明在整棵树里只出现一次（不是三个活各写一遍）——只在「模块不在」这棵树里成立
    _reset_dispatch_data()
    _rent_any_shop()
    var _dup: Array = []
    for _text: String in T_BLOCK_LIST:
        var _count: int = _count_text(_text)
        if _count != 1:
            _dup.append(str(_text) + " ×" + str(_count))
    _check("8 条说明在模板里各出现一次（清剿没开放时）", _dup.is_empty(), str(_dup))
    # 模块不在时，第 8 条玩家看得到（1 次；其余 7 条条件不成立，看不到）
    _check("清剿没开放时玩家看得到「（清剿还没开放。）」",
        _count_visible_text(str(T_BLOCK_LIST[7])) == 1,
        str(_count_visible_text(str(T_BLOCK_LIST[7]))))

    # 模块在的时候，玩家就看不到第 8 条了（7 条各 1 次，清剿那条 0 次）。
    # 注意：模板是整棵树一次性建好的，第 8 条的字符串仍然在树里（只是条件不成立不显示），
    # 所以这里数的是「条件成立、玩家真能看到」的行，不是树里的字符串。
    _set_raid_module_loaded(true)
    _reset_dispatch_data()
    _rent_any_shop()
    # 干净状态下 7 条拦截说明都不该显示（它们只在被拦时才显示），只测第 8 条
    _check("清剿开放时玩家看不到「（清剿还没开放。）」",
        _count_visible_text(str(T_BLOCK_LIST[7])) == 0,
        str(_count_visible_text(str(T_BLOCK_LIST[7]))))

    # 反过来：模块不在时，第 8 条玩家看得到（1 次）
    _set_raid_module_loaded(false)
    _reset_dispatch_data()
    _rent_any_shop()
    _check("清剿没开放时玩家看得到「（清剿还没开放。）」",
        _count_visible_text(str(T_BLOCK_LIST[7])) == 1,
        str(_count_visible_text(str(T_BLOCK_LIST[7]))))
    _set_raid_module_loaded(true)


# 说明句是这条、说完回到顶层选项
func _check_block(_text: String, _path: Array, _expect_names: Array = []) -> void :
    var _last: Dictionary = _walk(_path)
    var _line: String = _shown_line(_last)
    _check("说明：" + _text, _line == _text, "实际 " + _line)
    var _back: Dictionary = _next_step(_last)
    var _names: Array = _option_names(_back)
    var _expect: Array = _expect_names
    if _expect.is_empty():
        _expect = [T_ACTION, T_DISPATCH, T_TROOP, T_GARRISON, T_LEAVE]
    _check("说明完回到顶层：" + _text, _names == _expect, str(_names))


# ------------------------------------------------------------------ 5. 有差事 + 取消

func _test_busy_and_cancel() -> void :
    _reset_dispatch_data()
    _rent_any_shop()
    var _option_list: Array = DialogueCustomUtils.econ_dispatch_get_escort_options(
        SQUAD_HERO_UID
    )
    _check("有可押运的城", not _option_list.is_empty())
    if _option_list.is_empty():
        return
    var _code: String = str(_option_list[0].get("location_code", ""))
    var _city_name: String = LocationUtils.get_location_name_by_location_code(_code)
    # 对话里点列表项时引擎做的就是这件事
    DialogueCustomUtils.econ_dispatch_start(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _code
    )
    _check("派出后有一件进行中的差事", EconomyDispatchUtils.has_active_dispatch())

    var _step: Dictionary = _template()
    var _names: Array = _option_names(_step)
    _check("有差事时顶层顺序：行动指令 → 差事 → 兵力调配 → 分队驻扎 → 离开",
        _names == [T_ACTION, T_BUSY, T_TROOP, T_GARRISON, T_LEAVE], str(_names))
    _check("有差事时顶层没有「派遣」", not _names.has(T_DISPATCH), str(_names))

    var _busy: Dictionary = _option(_step, T_BUSY)
    var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
    var _days_left: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0)) \
            - int(WSData.get_system_counter())
    var _expect_line: String = _replace(T_BUSY_LINE, ["押运", _days_left])
    _check("「差事」台词一字不差", _shown_line(_busy) == _expect_line,
        _shown_line(_busy) + " 期望 " + _expect_line)

    var _busy_menu: Dictionary = _next_step(_busy)
    _check("差事子菜单顺序：取消差事 → 返回",
        _option_names(_busy_menu) == [T_CANCEL, T_BACK], str(_option_names(_busy_menu)))

    var _cancel: Dictionary = _option(_busy_menu, T_CANCEL)
    _check("「取消差事」台词一字不差", _shown_line(_cancel) == T_CANCEL_LINE,
        _shown_line(_cancel))
    _check("「取消差事」的 custom_func 是 econ_dispatch_cancel",
        str(_cancel.get("custom_func", {}).get("func_name", "")) == "econ_dispatch_cancel")
    var _cancel_reply: Dictionary = _next_step(_cancel)
    _check("取消后分队长回「好的，我们在此待命。」", _shown_line(_cancel_reply) == T_CANCEL_REPLY,
        _shown_line(_cancel_reply))
    var _back: Dictionary = _option(_busy_menu, T_BACK)
    _check("差事子菜单的「返回」台词一字不差", _shown_line(_back) == T_BACK_LINE,
        _shown_line(_back))

    # 真取消：对话里点「取消差事」时引擎调的就是这个函数
    var _position_before: Vector2 = _squad_node.global_position
    DialogueCustomUtils.econ_dispatch_cancel(SQUAD_HERO_UID)
    _check("取消后没有进行中的差事", not EconomyDispatchUtils.has_active_dispatch())
    var _finished: Array = EconomyDispatchUtils.get_finished_dispatch_list()
    _check("取消后差事记录是 cancelled",
        _finished.size() == 1
                and str(_finished[0].get(EconomyDispatchConstants.FIELD_STATUS, "")) \
                == EconomyDispatchConstants.STATUS_CANCELLED,
        str(_finished))
    var _behavior_data: Dictionary = _squad_node.json.get("behavior_data", {})
    var _origin = _behavior_data.get("patrol_origin_position", Vector2.ZERO)
    _check("取消后巡逻中心 = 分队当前位置",
        _origin is Vector2 and (_origin as Vector2).distance_to(_position_before) < 1.0,
        str(_origin) + " / " + str(_position_before))
    _check("取消后「差事」又变回「派遣」",
        _option_names(_template()) == [T_ACTION, T_DISPATCH, T_TROOP, T_GARRISON, T_LEAVE],
        str(_option_names(_template())))


# ------------------------------------------------------------------ 6. 结构检查

func _test_structure() -> void :
    _reset_dispatch_data()
    _rent_any_shop()
    var _steps: Array = []
    _collect_steps(_template(), _steps)

    # 一段台词一个 step（多段挤在一个 content 里只会显示第一段）
    var _bad_line: Array = []
    for _step in _steps:
        if int(_step.get("step_type", -1)) != DialogueConstants.STEP_TYPE_ENUM.DIALOG:
            continue
        for _item in _step.get("content", []):
            if _item is Dictionary and _item.get("clist", []).size() != 1:
                _bad_line.append(str(_item.get("clist", [])))
    _check("每个 DIALOG 步骤只说一行（多段台词靠 next 串）", _bad_line.is_empty(),
        str(_bad_line))

    # 选项里出现的 custom_func / custom_choose_func 都必须能在 DialogueCustomUtils 上找到
    var _missing: Array = []
    _collect_func_names(_template(), _missing)
    _check("模板里的 custom_func / custom_choose_func 都能在 DialogueCustomUtils 上找到",
        _missing.is_empty(), str(_missing))

    # 分队长 uid 空着时模板是空字典（不崩）
    var _dialogue = CommonUtils.load_gd("res://gd/game/dialogue/AppointedHeroDialogue.gd")
    _check("分队长 uid 空着时模板是空字典", _dialogue.get_current_dialogue_template().is_empty())
    _dialogue.free()


func _collect_func_names(_node, _out: Array) -> void :
    if _node is Array:
        for _item in _node:
            _collect_func_names(_item, _out)
        return
    if not (_node is Dictionary):
        return
    for _key in _node:
        var _value = _node[_key]
        if (_key == "custom_func" or _key == "custom_choose_func") and _value is Dictionary:
            var _func_name: String = str(_value.get("func_name", ""))
            if _func_name != "" and not _has_static(_func_name):
                _out.append(_func_name)
            continue
        _collect_func_names(_value, _out)


# ------------------------------------------------------------------ 7. 选项文字宽度

# 原版选项按钮的名字标签 240 宽，实拍可用约 209（EconTextFitTest 的标定）
func _test_text_fit() -> void :
    var _button = OPTION_BUTTON_SCENE.instantiate()
    add_child(_button)
    var _label: Label = _button.name_node
    var _font: Font = _label.get_theme_font("font")
    var _font_size: int = _label.get_theme_font_size("font_size")
    var _limit: float = _label.size.x * 0.87

    _reset_dispatch_data()
    # _reset_dispatch_data 会把 economy_data 里的货铺一起清掉，守店列表就空了（断言恒真）；
    # 这里重新租一家，守店那一轮才真的量到列表项
    _rent_any_shop()
    var _step: Dictionary = _template()
    var _own_names: Array = _option_names(_step)
    var market := EconomyMarketBgUtils.get_state()
    EconomyMoyanCommandUtils.set_moyan_status(market, true)
    var unlocked := _option_names(_template())
    _check("墨言到岗后分队菜单可锁定", "锁定分队" in unlocked)
    _own_names.append_array(unlocked)
    EconomyMoyanCommandUtils.set_squad_locked(market, SQUAD_HERO_UID, true)
    _own_names.append_array(_option_names(_template()))
    var _sub: Dictionary = _next_step(_option(_step, T_DISPATCH))
    _own_names.append_array(_option_names(_sub))
    var _over: Array = []
    for _oname: String in _own_names:
        var _width: float = _font.get_string_size(
            _oname, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size
        ).x
        if _width > _limit:
            _over.append(_oname + "(" + str(int(_width)) + ")")
    _check("自己写的选项名都放得进原版选项按钮（" + str(int(_limit)) + "）", _over.is_empty(),
        str(_over))

    # 三张列表（押运 / 守店 / 清剿）逐项量宽：任何一项超宽都会被截成省略号，算失败
    # （定稿原文超宽，lead 批准改短后就是这个格式；见 M7-第5步-实现报告）
    for _kind: String in [
            EconomyDispatchConstants.KIND_ESCORT,
            EconomyDispatchConstants.KIND_GUARD,
            EconomyDispatchConstants.KIND_CLEAR]:
        var _kind_step: Dictionary = _next_step(_option(_sub, _kind_name(_kind)))
        var _over_list: Array = []
        for _oname: String in _option_names(_kind_step):
            var _width: float = _font.get_string_size(
                _oname, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size
            ).x
            print("  [宽度] ", int(_width), " / ", int(_limit), "  ", _oname,
                "  fits=", _width <= _limit)
            if _width > _limit:
                _over_list.append(_oname + "(" + str(int(_width)) + ")")
        _check(_kind_name(_kind) + "列表没有一项超宽（不被截成省略号）", _over_list.is_empty(),
            str(_over_list))
    _button.queue_free()


func _kind_name(_kind: String) -> String:
    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            return T_ESCORT
        EconomyDispatchConstants.KIND_GUARD:
            return T_GUARD
        EconomyDispatchConstants.KIND_CLEAR:
            return T_CLEAR
    return ""
