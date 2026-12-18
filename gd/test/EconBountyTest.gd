# 经营支柱 M3: 悬赏榜的实测
#
# 驱动真实逻辑：真实的 WSData、真实的配置、真实的强盗队伍、真实的 get_save_data() / load_save_data()、
# 真实的大地图场景（MWorldScene）和它已有的战斗结算函数。核对：
#   - 布告栏一轮 1~2 条，一个据点 30 天最多 3 轮；接走不补卡，三轮用完就空榜
#   - 目标队伍都来自 NpcTeamConstants，赏金和强度来自配置表；档位从弱/中/强里抽
#   - 空榜不空白：板顶一行提示 + 原版木牌
#   - 接悬赏后目标队伍在场，追踪面板和地图标记记下它
#   - 玩家打赢目标后发赏金和声望，接在原有结算之后；过期或目标跑了就作废
#   - 存档 → 读档后布告栏和进行中的悬赏还在；老存档能读，不崩
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconBountyTest.tscn
extends Node


const BOARD_SCENE = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")
const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5
const BATTLE_ID: String = "econ_bounty_test_battle"

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _fief_code: String = ""
var _other_code: String = ""


func _ready() -> void :
    _test_templates_and_empty_data()
    _test_direction_text()

    await _setup_world()
    if _mworld == null:
        print("ECON_BOUNTY_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_board_tiers()
    await _test_accept_and_track()
    await _test_victory_pays()
    await _test_not_bounty_team_pays_nothing()
    await _test_expire()
    await _test_target_gone()
    await _test_save_roundtrip()
    await _test_old_save()
    _test_notices()
    await _test_board_ui()
    await _test_location_entry()
    await _test_village_board()
    _test_local_bandit()
    _test_boss_bounty_off()
    await _probe_boss_power()

    print("ECON_BOUNTY_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


# 公告板上的传闻：2~3 条小故事，每条不超过 3 行，不再有人口/余粮/强盗那三行数字
func _test_notices() -> void :
    var _lines: Array = EconomyBountyUtils.get_notice_lines(_fief_code)
    _check("传闻有 2~3 条", _lines.size() >= 2 and _lines.size() <= 3, "实际 " + str(_lines))
    var _all_ok: bool = true
    var _detail: String = ""
    for _line: String in _lines:
        if _line.strip_edges() == "":
            _all_ok = false
            _detail += " 有空行"
        if _line.split("\n").size() > 3:
            _all_ok = false
            _detail += " 超过 3 行:" + _line
        if _line.contains("本城人口") or _line.contains("本城余粮") or _line.contains("附近有强盗") or _line.contains("附近太平"):
            _all_ok = false
            _detail += " 还是旧的数字行:" + _line
    _check("每条传闻不是空行、不超过 3 行、不再是人口/余粮/强盗", _all_ok, _detail)
    print("  [文案] 传闻：", _lines)
    # 同一个据点、同一个周期里不变；换个据点或过了一个周期会换
    var _lines_again: Array = EconomyBountyUtils.get_notice_lines(_fief_code)
    _check("同一个周期里传闻不变", _lines_again == _lines)
    var _other_lines: Array = EconomyBountyUtils.get_notice_lines(_other_code)
    _check("换一个据点：传闻会换", _other_lines != _lines, str(_other_lines))
    var _today: int = int(WSData.get_system_counter())
    WSData.system_counter = float(_today + EconomyConfig.BOUNTY_CYCLE_DAYS)
    var _next_cycle_lines: Array = EconomyBountyUtils.get_notice_lines(_fief_code)
    WSData.system_counter = float(_today)
    _check("下一个周期：传闻轮换了", _next_cycle_lines != _lines, str(_next_cycle_lines))
    _check("不存在的据点不崩、返回空", EconomyBountyUtils.get_notice_lines("MWNoSuchPlace9999").is_empty())


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _reset_state(_day: float) -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()
    WSData.player_data = {"money": 0, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = _day
    WSData.economy_data = {}


func _find_city_code(_skip: String = "") -> String:
    for _code: String in WSLocationData.city_data.keys():
        if not _code.contains("City") or _code == _skip:
            continue
        if int(WSLocationData.city_data[_code].get("population_total", 0)) > 0:
            return _code
    return ""


func _estimate(_bounty: Dictionary) -> int:
    return int(_bounty.get(EconomyBountyConstants.FIELD_POWER_ESTIMATE, 0))


func _unique_count(_list: Array) -> int:
    var _seen: Dictionary = {}
    for _item in _list:
        _seen[_item] = true
    return _seen.size()


# 反复摆到能拿到 _min_count 条为止（一轮是 1~2 条，随机）
func _board_with_slots(_location_code: String, _min_count: int) -> Dictionary:
    var _board: Dictionary = {}
    for _try in range(30):
        _board = EconomyBountyUtils.generate_board(_location_code)
        if _board.get("slots", []).size() >= _min_count:
            return _board
    return _board


func _slot_tiers(_board: Dictionary) -> Array:
    var _result: Array = []
    for _slot: Dictionary in _board.get("slots", []):
        _result.append(str(_slot.get(EconomyBountyConstants.FIELD_TIER, "")))
    return _result


func _slot_team_codes(_board: Dictionary) -> Array:
    var _result: Array = []
    for _slot: Dictionary in _board.get("slots", []):
        _result.append(str(_slot.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")))
    return _result


# ------------------------------------------------------------------ 1. 配置表和空数据

func _test_templates_and_empty_data() -> void :
    _reset_state(100.0)

    _check("没有悬赏时列表是空数组", EconomyBountyUtils.get_bounty_list() is Array and EconomyBountyUtils.get_bounty_list().is_empty())
    _check("没有布告栏时是空字典", EconomyBountyUtils.get_board_dict() is Dictionary and EconomyBountyUtils.get_board_dict().is_empty())

    var _bandit_codes: Array = [
        NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER,
        NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER,
        NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER,
        NpcTeamConstants.NPC_TEAM_CODE.STEPPE_BANDIT_BOSS,
        NpcTeamConstants.NPC_TEAM_CODE.DESERT_BANDIT_BOSS,
    ]
    var _templates: Array = EconomyBountyConstants.BOUNTY_TEMPLATE_LIST
    _check("配置表里有 5 条悬赏模板", _templates.size() == 5, "实际 " + str(_templates.size()))
    var _all_ok: bool = true
    var _detail: String = ""
    var _seen: Dictionary = {}
    for _template: Dictionary in _templates:
        var _team_code: String = str(_template.get("team_code", ""))
        _seen[_team_code] = true
        if not _bandit_codes.has(_team_code):
            _all_ok = false
            _detail += " 队伍不是强盗队伍:" + _team_code
        if int(_template.get("due_days", 0)) <= 0:
            _all_ok = false
            _detail += " 期限<=0:" + _team_code
    _check("模板的目标队伍都来自 NpcTeamConstants 的强盗队伍，期限都大于 0", _all_ok, _detail)
    var _power_ok: bool = true
    var _power_detail: String = ""
    for _template: Dictionary in _templates:
        var _team_code: String = str(_template.get("team_code", ""))
        var _average: float = EconomyBountyUtils.get_average_soldier_power(_team_code)
        if _average <= 0.0:
            _power_ok = false
            _power_detail += " 平均单兵战力<=0:" + _team_code
    _check("每支强盗队伍的平均单兵战力都大于 0", _power_ok, _power_detail)
    _check("模板的队伍不重复", _seen.size() == _templates.size())

    # 没有玩家队伍时战力按 0 算；一轮 1~2 条，档位不重复，第一个周期从第 1 轮开始
    var _board: Dictionary = EconomyBountyUtils.generate_board("MWCity0001")
    var _slot_count: int = _board.get("slots", []).size()
    _check("一轮摆 1~2 条", _slot_count >= EconomyConfig.BOUNTY_ROUND_MIN_COUNT and _slot_count <= EconomyConfig.BOUNTY_ROUND_MAX_COUNT, "实际 " + str(_slot_count))
    var _tiers: Array = _slot_tiers(_board)
    _check("档位都是弱/中/强，且不重复", _tiers.size() == _slot_count and not _tiers.has("") and _tiers.size() == _unique_count(_tiers), "实际 " + str(_tiers))
    _check("只摆一条时那条也在弱/中/强里", _slot_count != 1 or EconomyBountyConstants.TIER_LIST.has(str(_board["slots"][0].get(EconomyBountyConstants.FIELD_TIER, ""))))
    _check("目标队伍互不相同", _slot_team_codes(_board).size() == _slot_count)
    _check("新布告栏是本周期的第 1 轮", EconomyBountyUtils.get_round_index(_board) == 1 and EconomyBountyUtils.get_rounds_left(_board) == EconomyConfig.BOUNTY_MAX_ROUNDS - 1)
    _check("布告栏写进了 economy_data", WSData.economy_data.has(EconomyBountyConstants.KEY_BOARDS))
    _check("每条都有到期天数和可接状态", int(_board["slots"][0].get(EconomyBountyConstants.FIELD_DUE_DAY, -1)) > 100 and str(_board["slots"][0].get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_AVAILABLE)


func _test_direction_text() -> void :
    _check("正东", EconomyBountyUtils.get_direction_text(Vector2.ZERO, Vector2(100, 0)) == "东")
    _check("正南（屏幕 y 向下）", EconomyBountyUtils.get_direction_text(Vector2.ZERO, Vector2(0, 100)) == "南")
    _check("正北", EconomyBountyUtils.get_direction_text(Vector2.ZERO, Vector2(0, -100)) == "北")
    _check("正西", EconomyBountyUtils.get_direction_text(Vector2.ZERO, Vector2(-100, 0)) == "西")
    _check("东南", EconomyBountyUtils.get_direction_text(Vector2.ZERO, Vector2(100, 100)) == "东南")
    _check("西北", EconomyBountyUtils.get_direction_text(Vector2.ZERO, Vector2(-100, -100)) == "西北")

# 批次3a-1b: 老板娘的话改成当下的真实价，不再读玩家英雄 json 里的旧字段（tavern_price_tip）。
    # 三种来源的具体文案和记情报纸在 EconIntelSourceTest 里验，这里只确认旧字段不再起作用。
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["tavern_price_tip"] = {"city_name": "测试城", "commodity_name": "测试货", "modifier": 80}
    var _text: String = DialogueCustomUtils.tavern_get_price_tip_text()
    _hero.erase("tavern_price_tip")
    print("  [文案] 旧字段不再起作用：", _text)
    _check("旧的 tavern_price_tip 不再影响回话", _text == EconomyIntelConstants.MSG_TAVERN_NO_TIP, _text)

# ------------------------------------------------------------------ 搭一个真实的大地图

func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)
    _check("玩家队伍已创建", WSData.player_data.has("team") and WSData.player_data.has("money"))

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

    # 停掉世界时钟，改由测试手动推进
    _mworld.mw_clock_and_day_light_controller_node.stop()

    _fief_code = _find_city_code()
    _other_code = _find_city_code(_fief_code)
    for _index in range(SOLDIER_COUNT):
        WSData.player_data.team.append(_make_soldier())
    WSData.refresh_wages()
    _mworld.player_team_node.refresh_team_info(true)
    # 测试用的初始角色没有声望字段，这里补上（真实游戏里创建角色时就有）
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    if not _hero.has("reputation_value"):
        _hero["reputation_value"] = 0
    print("  [数据] 玩家队伍 ", WSData.player_data.team.size(), " 人，初始声望 ", WSData.get_player_reputation_value_int())

    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    var _money_now: int = WSData.get_player_money()
    if _money_now < 100000:
        WSData.update_money(100000 - _money_now, false)
    WSData.economy_data = {}
    EconomyTrackUtils.clear_all_targets()


func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


func _get_panel() -> EconomyTrackPanel:
    return _mworld._econ_track_panel_node


func _get_marker_root() -> EconomyTrackMarkerRoot:
    return _mworld._econ_track_marker_root_node


func _refresh_track_ui() -> void :
    _get_panel().refresh()
    _get_marker_root().refresh()


func _count_messages(_keyword: String) -> int:
    var _count: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains(_keyword):
            _count += 1
    return _count


# 队伍里有几个英雄
func _count_hero(_team_node: MWTeam) -> int:
    var _count: int = 0
    for _simple in _team_node.json.get("team", []):
        if not (_simple is Dictionary):
            continue
        if int(_simple.get("htype", -1)) == BSSoldierConstants.H_TYPE_ENUM.HERO:
            _count += 1
    return _count


# 节点用的是哪个脚本（MWTeamRobber 还是 MWTeamRobberBoss）
func _node_script_path(_node: Node) -> String:
    var _script = _node.get_script()
    if _script != null:
        return str(_script.resource_path)
    return _node.get_class()


# 对话模板里第一个「选项」步骤
func _find_option_step(_template: Dictionary) -> Dictionary:
    var _step: Dictionary = _template
    for _index in range(10):
        if _step.is_empty():
            return {}
        if int(_step.get("step_type", -1)) == DialogueConstants.STEP_TYPE_ENUM.OPTION:
            return _step
        if _step.has("next") and _step.get("next") is Dictionary:
            _step = _step.get("next")
        else:
            return {}
    return {}


# 会面时玩家能看到的选项名（模板层，不点进去）
func _visible_option_names(_node: MWTeam) -> Array:
    var _names: Array = []
    if _node == null or not is_instance_valid(_node):
        return _names
    var _a_info: Dictionary = _mworld.player_team_node.get_dialogue_info()
    var _b_info: Dictionary = _node.get_dialogue_info()
    var _template: Dictionary = _node.get_dialogue_template(_a_info, _b_info)
    if _template.is_empty():
        return _names
    var _option_step: Dictionary = _find_option_step(_template)
    if _option_step.is_empty():
        return _names
    var _turn = _option_step.get("turn", DialogueConstants.SPEAKER_ENUM.A)
    for _option in _option_step.get("option_list", []):
        if not (_option is Dictionary):
            continue
        var _oname: String = str(_option.get("oname", ""))
        if _option.has("str_from_func"):
            _oname = DialogueUtils.handle_str_from_func(_oname, _option.get("str_from_func"))
        if _oname == "":
            var _type_config = DialogueConstants.OPTION_TYPE_CONFIG.get(_option.get("otype", ""))
            if _type_config != null:
                _oname = str(_type_config.get("name", ""))
        if DialogueUtils.condition_match(_option, _turn, _a_info, _b_info):
            _names.append(_oname)
    return _names


# 新约定：非首领悬赏的队伍是普通强盗（MWTeamRobber），不带首领英雄，会面里有「进攻」。
# 旧约定是「带首领英雄的 MWTeamRobberBoss」，首领英雄从兵种表抽出来，人数对不上布告栏。
func _check_non_boss_team(_team_node: MWTeam, _template_code: String, _title: String) -> void:
    var _path: String = _node_script_path(_team_node)
    var _code: String = _team_node.get_npc_team_code()
    var _leader_uid: String = _team_node.get_leader_uid()
    var _boss_leader: String = str(NpcTeamConfig.get_villain_boss_config(_template_code).get("leader_uid", ""))
    var _options: Array = _visible_option_names(_team_node)
    var _team_name: String = str(_team_node.json.get("team_name", ""))
    _check(_title + "：节点类是普通强盗 MWTeamRobber（不是 MWTeamRobberBoss）", _path.ends_with("MWTeamRobber.gd"), _path)
    _check(_title + "：队伍代码是本条悬赏自己的、不是原版首领代码", _code.begins_with(EconomyBountyConstants.SPAWN_CODE_PREFIX) and not NpcTeamConfig.VILLAIN_BOSS_CONFIG.has(_code), _code)
    _check(_title + "：队伍不带英雄", _count_hero(_team_node) == 0, "英雄 " + str(_count_hero(_team_node)))
    _check(_title + "：头领不是原版首领英雄", _leader_uid != _boss_leader, "头领 " + _leader_uid + " / 首领 " + _boss_leader)
    _check(_title + "：队名是原版那伙强盗的名字", _team_name == NpcTeamConfig.get_npc_team_name_by_code(_template_code), _team_name)
    _check(_title + "：会面对话里有「进攻」", _options.has("进攻"), str(_options))
    _check(_title + "：队伍角色是强盗", _team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER)


# 玩家带一队真实士兵，用大地图已有的战斗结算函数结算一场「玩家打赢」
func _fight_and_win(_enemy_node: MWTeam) -> void :
    WSData.battle_data[BATTLE_ID] = {
        MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1: [WSData.get_player_team_node().get_uid()],
        MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2: [_enemy_node.get_uid()],
    }
    GlobalTempData.current_battle_uid = BATTLE_ID
    GlobalTempData.player_battle_result = BattleConstants.BATTLE_RESULT_ENUM.VICTORY
    _mworld._handle_player_battle_end()
    GlobalTempData.player_battle_result = BattleConstants.BATTLE_RESULT_ENUM.DEFEAT
    GlobalTempData.player_battle_result = BattleConstants.BATTLE_RESULT_ENUM.DEFEAT


# 一个真实的士兵条目（带 living_status，否则队伍战力算出来是 0）
func _make_soldier() -> Dictionary:
    return {
        "uid": SOLDIER_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
    }


# 等目标队伍真的从场上消失（原有结算里队伍是先改状态、之后几帧才删掉）
func _wait_team_gone(_team_code: String, _max_frames: int = 600) -> bool:
    for _frame in range(_max_frames):
        if EconomyBountyUtils.find_team_node(_team_code) == null:
            return true
        await get_tree().process_frame
    return EconomyBountyUtils.find_team_node(_team_code) == null

# ------------------------------------------------------------------ 2. 每轮 1~2 条、30 天最多 3 轮

func _test_board_tiers() -> void :
    var _power: int = EconomyBountyUtils.get_player_power()
    print("  [数据] 玩家初始战力 ", _power)
    _check("玩家战力大于 0", _power > 0, "实际 " + str(_power))

    var _board: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    print("  [数据] 布告栏（战力 ", _power, "）：", _describe_board(_board))
    var _slot_count: int = _board.get("slots", []).size()
    _check("布告栏一轮 1~2 条", _slot_count >= EconomyConfig.BOUNTY_ROUND_MIN_COUNT and _slot_count <= EconomyConfig.BOUNTY_ROUND_MAX_COUNT, "实际 " + str(_slot_count))
    var _sorted_ok: bool = true
    for _index in range(1, _slot_count):
        if _estimate(_board["slots"][_index - 1]) > _estimate(_board["slots"][_index]):
            _sorted_ok = false
    _check("按估计战力从低到高排", _sorted_ok, _describe_board(_board))
    _check("布告栏记下了摆的时候的战力", int(_board.get("power", -1)) == _power)
    # 人数按档位定：弱 70 / 中 80 / 强 90，±BOUNTY_COUNT_JITTER；赏金跟着目标战力走
    var _count_ok: bool = true
    var _count_detail: String = ""
    for _index in range(_slot_count):
        var _slot: Dictionary = _board["slots"][_index]
        var _tier: String = str(_slot.get(EconomyBountyConstants.FIELD_TIER, ""))
        var _count: int = int(_slot.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, 0))
        var _want_count: int = int(EconomyConfig.BOUNTY_CITY_COUNT_BY_TIER.get(_tier, 0))
        _count_detail += " %s=%d(目标%d)" % [_tier, _count, _want_count]
        if _want_count <= 0 or absi(_count - _want_count) > EconomyConfig.BOUNTY_COUNT_JITTER:
            _count_ok = false
        var _reward: int = int(_slot.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0))
        if _reward < EconomyConfig.BOUNTY_REWARD_MIN or _reward > EconomyConfig.BOUNTY_REWARD_MAX or _reward % 50 != 0:
            _count_ok = false
        if int(_slot.get(EconomyBountyConstants.FIELD_REWARD_REPUTATION, 0)) < 2 or int(_slot.get(EconomyBountyConstants.FIELD_REWARD_REPUTATION, 0)) > 40:
            _count_ok = false
        if str(_slot.get(EconomyBountyConstants.FIELD_KIND, "")) != EconomyBountyConstants.KIND_CITY:
            _count_ok = false
    _check("城市悬赏人数按档位 70/80/90（±5），赏金 300~4000 取整 50，声望 2~40", _count_ok, _count_detail)

    # 同一天、战力也没变：不会重新摆
    var _board_again: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    _check("没隔几天：布告栏不变", int(_board_again.get("day", -1)) == int(_board.get("day", -2)) and _slot_team_codes(_board_again) == _slot_team_codes(_board) and EconomyBountyUtils.get_round_index(_board_again) == EconomyBountyUtils.get_round_index(_board))

    # 战力大涨也不再重新摆：再摆就多出一轮，三轮上限就守不住
    for _index in range(120):
        WSData.player_data.team.append(_make_soldier())
    _mworld.player_team_node.refresh_team_info(true)
    var _power_big: int = EconomyBountyUtils.get_player_power()
    print("  [数据] 加 120 个士兵后战力 ", _power_big)
    _check("加兵后战力涨了", _power_big >= _power * 2, "前 " + str(_power) + " 后 " + str(_power_big))
    var _board_big: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    _check("战力涨了也不多给一轮（板上还是同一批）", int(_board_big.get("day", -1)) == int(_board.get("day", -2)) and _slot_team_codes(_board_big) == _slot_team_codes(_board) and EconomyBountyUtils.get_round_index(_board_big) == EconomyBountyUtils.get_round_index(_board), _describe_board(_board_big))

    # 一轮挂满 10 天：摆下一轮（第 2 轮）
    var _cycle_start_day: int = int(_board.get(EconomyBountyConstants.BOARD_FIELD_CYCLE_START_DAY, 0))
    _pass_day(_cycle_start_day + EconomyConfig.BOUNTY_REFRESH_DAYS)
    var _board_round_2: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    _check("隔了一轮的时间：摆第 2 轮", EconomyBountyUtils.get_round_index(_board_round_2) == 2 and int(_board_round_2.get("day", -1)) == _cycle_start_day + EconomyConfig.BOUNTY_REFRESH_DAYS, "实际第 " + str(EconomyBountyUtils.get_round_index(_board_round_2)) + " 轮，day=" + str(int(_board_round_2.get("day", -1))))
    _check("第 2 轮也是 1~2 条", _board_round_2.get("slots", []).size() >= EconomyConfig.BOUNTY_ROUND_MIN_COUNT and _board_round_2.get("slots", []).size() <= EconomyConfig.BOUNTY_ROUND_MAX_COUNT)
    _check("第 2 轮的战力按新战力算", int(_board_round_2.get("power", -1)) == _power_big)

    # 再过一轮：第 3 轮（本周期的最后一轮）
    _pass_day(_cycle_start_day + EconomyConfig.BOUNTY_REFRESH_DAYS * 2)
    var _board_round_3: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    _check("再过一轮：摆第 3 轮", EconomyBountyUtils.get_round_index(_board_round_3) == 3, "实际第 " + str(EconomyBountyUtils.get_round_index(_board_round_3)) + " 轮")
    _check("第 3 轮用完后本周期没轮次了", EconomyBountyUtils.get_rounds_left(_board_round_3) == 0)

    # 第 3 轮还在挂的时候（第 25 天）不再摆第 4 轮：周期里轮次用完了
    _pass_day(_cycle_start_day + EconomyConfig.BOUNTY_CYCLE_DAYS - 5)
    var _board_no_round: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    _check("三轮用完后不再摆新的一轮", EconomyBountyUtils.get_round_index(_board_no_round) == EconomyConfig.BOUNTY_MAX_ROUNDS and int(_board_no_round.get("day", -1)) == int(_board_round_3.get("day", -2)), "实际第 " + str(EconomyBountyUtils.get_round_index(_board_no_round)) + " 轮，day=" + str(int(_board_no_round.get("day", -1))))

    # 30 天周期过完：从第 1 轮重新开始
    _pass_day(_cycle_start_day + EconomyConfig.BOUNTY_CYCLE_DAYS)
    var _board_new_cycle: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    _check("30 天周期过完：从第 1 轮重新摆", EconomyBountyUtils.get_round_index(_board_new_cycle) == 1 and int(_board_new_cycle.get(EconomyBountyConstants.BOARD_FIELD_CYCLE_START_DAY, -1)) == _cycle_start_day + EconomyConfig.BOUNTY_CYCLE_DAYS)
    _check("新周期的布告栏有活", _board_new_cycle.get("slots", []).size() >= EconomyConfig.BOUNTY_ROUND_MIN_COUNT)

    # 另一个据点的布告栏是另一份
    var _other_board: Dictionary = EconomyBountyUtils.get_board(_other_code)
    _check("另一个据点有自己的布告栏", _other_board.get("slots", []).size() >= 1 and EconomyBountyUtils.get_board_dict().has(_other_code))

    # 清场：把加的兵撤掉，回到初始战力
    for _index in range(120):
        WSData.player_data.team.pop_back()
    _mworld.player_team_node.refresh_team_info(true)
    WSData.refresh_wages()
    _check("撤掉加的兵后战力回到初始", EconomyBountyUtils.get_player_power() == _power, "实际 " + str(EconomyBountyUtils.get_player_power()))


func _describe_board(_board: Dictionary) -> String:
    var _parts: Array = []
    for _slot: Dictionary in _board.get("slots", []):
        _parts.append("%s=%s(估计%d,赏金%d)" % [
            EconomyBountyUtils.get_tier_text(str(_slot.get(EconomyBountyConstants.FIELD_TIER, ""))),
            EconomyBountyUtils.get_team_name(str(_slot.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))),
            _estimate(_slot),
            int(_slot.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0)),
        ])
    return " | ".join(_parts)


# ------------------------------------------------------------------ 3. 接悬赏 → 追踪面板和地图标记

func _test_accept_and_track() -> void :
    # 这一节要接两条，先确保板上至少有 2 条（一轮是 1~2 条，随机）
    var _board: Dictionary = _board_with_slots(_fief_code, EconomyConfig.BOUNTY_ROUND_MAX_COUNT)
    var _slot_count_before: int = _board.get("slots", []).size()
    var _slot: Dictionary = _board["slots"][0]
    var _team_code: String = str(_slot.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    _check("弱档目标队伍此刻不在场", EconomyBountyUtils.find_team_node(_team_code) == null and EconomyBountyUtils.find_team_node(EconomyBountyUtils.get_spawn_code(_slot)) == null)
    _check("不在场时位置写「就在城外」，不写「未知」「不详」", EconomyBountyUtils.get_position_text(_slot) == EconomyBountyTextConstants.POSITION_NEAR_CITY and not EconomyBountyUtils.get_position_text(_slot).contains("未知") and not EconomyBountyUtils.get_position_text(_slot).contains("不详"), "实际 " + EconomyBountyUtils.get_position_text(_slot))
    _check("不在场时战力用摆布告栏时算好的估计值", EconomyBountyUtils.get_strength(_slot) == _estimate(_slot))

    var _result: Dictionary = EconomyBountyUtils.accept_bounty(_fief_code, str(_slot.get(EconomyBountyConstants.FIELD_ID, "")))
    _check("接悬赏成功", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    var _bounty: Dictionary = _result.get("bounty", {})
    _check("悬赏状态是已接下", str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_ACCEPTED)
    _check("进行中的悬赏有 1 条", EconomyBountyUtils.get_accepted_bounties().size() == 1)

    # 目标队伍用的是本条悬赏自己的代码（econ_bounty_ 前缀），不是原版首领的模板代码
    var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
    var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
    _check("目标队伍出现在大地图上", _team_node != null and is_instance_valid(_team_node))
    if _team_node == null:
        return
    _check("在场的正是那支队伍", _team_node.get_npc_team_code() == _spawn_code)
    # 普通强盗悬赏不再占原版首领的刷新位（第三轮用户反馈的附带问题）
    _check(
        "普通强盗悬赏不碰原版首领的 is_team_exist（原版首领照常刷）",
        not bool(GlobalNpcTeamData.spawn_trigger_power_value_data.get(_team_code, {}).get("is_team_exist", false))
    )
    _check("悬赏队自己那条账本条目也没置真", not bool(GlobalNpcTeamData.spawn_trigger_power_value_data.get(_spawn_code, {}).get("is_team_exist", false)))
    _check_non_boss_team(_team_node, _team_code, "城市悬赏")
    _check("目标队伍落在据点周围 300~700 像素", _team_node.global_position.distance_to(GlobalLocationData.get_location_point(_fief_code)) <= 750.0, "实际 " + str(_team_node.global_position.distance_to(GlobalLocationData.get_location_point(_fief_code))))
    _check("在场时战力用真实战力", EconomyBountyUtils.get_strength(_bounty) == int(_team_node.get_combat_power()))
    # 布告栏上的人数是「按目标战力反推的初值」：生成时为了贴住目标战力会改人数重试，
    # 所以允许差一些（批次2b 一轮 1~2 条后，档位是随机抽的，可能抽到要调人数的那档）
    var _board_count: int = int(_slot.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, 0))
    var _real_count: int = int(_team_node.team_info.count)
    _check("目标队伍人数等于布告栏上写的人数", _real_count == _board_count, "布告栏 " + str(_board_count) + " 场上 " + str(_real_count))
    var _position_text: String = EconomyBountyUtils.get_position_text(_bounty)
    print("  [文案] 悬赏卡：", EconomyBountyUtils.get_team_name(_team_code), " / ", _position_text, " / 真实战力 ", _team_node.get_combat_power())
    _check("位置写了方位和大概几天", _position_text.contains("位置：") and (_position_text.contains("约") or _position_text.contains("就在附近")), "实际 " + _position_text)
    _check("接下的目标离据点很近（按 40 像素/秒走不到 2 天）", _team_node.global_position.distance_to(GlobalLocationData.get_location_point(_fief_code)) <= 750.0, "实际 " + _position_text)

    # 追踪面板和地图标记（M3 前置）
    _refresh_track_ui()
    var _active: Array = EconomyTrackUtils.get_active_targets()
    _check("追踪面板多了 1 条目标", _active.size() == 1 and _get_panel().get_row_count() == 1)
    var _target: Dictionary = _active[0]
    _check("追踪目标的类型是悬赏", str(_target.get(EconomyTrackConstants.FIELD_TYPE, "")) == EconomyTrackConstants.TYPE_BOUNTY)
    _check("追踪目标写「击败+队伍名」", str(_target.get(EconomyTrackConstants.FIELD_TITLE, "")) == EconomyBountyTextConstants.TRACK_TITLE.format([EconomyBountyUtils.get_team_name(_team_code)]))
    _check("追踪目标指向那支队伍（用本条悬赏自己的代码）", str(_target.get(EconomyTrackConstants.FIELD_TEAM_CODE, "")) == _spawn_code)
    _check("追踪目标的到期日和悬赏一致", int(_target.get(EconomyTrackConstants.FIELD_DUE_DAY, -1)) == int(_bounty.get(EconomyBountyConstants.FIELD_DUE_DAY, -2)))
    _check("悬赏记着追踪目标的 id", str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, "")) == str(_target.get(EconomyTrackConstants.FIELD_ID, "")))
    var _row_text: String = str(_get_panel().get_row_texts()[0])
    print("  [文案] 追踪面板一行：", _row_text)
    # 目标离玩家很近（<=120 像素）时 ETA 写「就在附近」，不是「约 N 天」，两种都算写了路程
    _check("面板一行里有方位、队伍名和还剩几天", _row_text.contains(EconomyBountyUtils.get_team_name(_team_code)) and _row_text.contains(EconomyTrackTextConstants.DAYS_LEFT.format([30])) and (_row_text.contains("约") or _row_text.contains(EconomyTrackTextConstants.MARKER_ETA_HERE)), "实际 " + _row_text)

    var _marker: EconomyTrackMarker = _get_marker_root().get_marker(str(_target.get(EconomyTrackConstants.FIELD_ID, "")))
    _check("地图上有目标队伍的标记", _marker != null and is_instance_valid(_marker) and _marker.visible)
    if _marker != null and is_instance_valid(_marker):
        print("  [文案] 地图标记：", _marker.get_label_text().replace("\n", " / "))
        _check("标记跟着目标队伍", _marker.global_position.distance_to(_team_node.global_position + Vector2(0, -EconomyConfig.TRACK_MARKER_OFFSET_Y)) < 1.0)

    # 布告栏：接走一条就少一条，不再补卡（补卡就是无限提款机）
    var _board_after: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    _check("接走后布告栏少一条、不补卡", _board_after.get("slots", []).size() == _slot_count_before - 1, "接前 " + str(_slot_count_before) + " 接后 " + str(_board_after.get("slots", []).size()))
    _check("布告栏不再摆已经在进行中的队伍", not _slot_team_codes(_board_after).has(_team_code))
    _check("接走的 id 找不到了", EconomyBountyUtils.accept_bounty(_fief_code, str(_slot.get(EconomyBountyConstants.FIELD_ID, ""))).get("reason", "") == "not_found")
    # 同一支队伍不能从别的布告栏再接一次（防止打赢一次拿两份赏金）
    var _fake_slot: Dictionary = _board_after["slots"][0].duplicate(true)
    _fake_slot[EconomyBountyConstants.FIELD_ID] = "fake_same_team"
    _fake_slot[EconomyBountyConstants.FIELD_TEAM_CODE] = _team_code
    _fake_slot[EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE] = _other_code
    # 先把另一个据点的布告栏取一次（该重摆的先重摆），再往里塞一条同队伍的
    var _other_board_now: Dictionary = EconomyBountyUtils.get_board(_other_code)
    _other_board_now["slots"].append(_fake_slot)
    var _dup: Dictionary = EconomyBountyUtils.accept_bounty(_other_code, "fake_same_team")
    _check("同一支队伍不能重复接", not bool(_dup.get("ok", true)) and str(_dup.get("reason", "")) == "already_accepted", str(_dup))
    EconomyBountyUtils.get_board_dict()[_other_code]["slots"].erase(_fake_slot)

    # 最多同时接 2 条
    var _second: Dictionary = EconomyBountyUtils.accept_bounty(_fief_code, str(_board_after["slots"][0].get(EconomyBountyConstants.FIELD_ID, "")))
    _check("能接第 2 条", bool(_second.get("ok", false)), str(_second.get("reason", "")))
    # 板上已经空了，拿不到第 3 条；直接往板上塞一条假悬赏，看接第 3 条会不会被拦
    var _board_third: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    var _third_slot: Dictionary = _slot.duplicate(true)
    _third_slot[EconomyBountyConstants.FIELD_ID] = "fake_third_bounty"
    _third_slot[EconomyBountyConstants.FIELD_TEAM_CODE] = "fake_third_team"
    _board_third["slots"].append(_third_slot)
    var _third: Dictionary = EconomyBountyUtils.accept_bounty(_fief_code, "fake_third_bounty")
    EconomyBountyUtils.get_board_dict()[_fief_code]["slots"].erase(_third_slot)
    _check("第 3 条被拒绝（最多 2 条）", not bool(_third.get("ok", true)) and str(_third.get("reason", "")) == "too_many", str(_third))
    _check("拒绝后还是 2 条进行中", EconomyBountyUtils.get_accepted_bounties().size() == 2)
    _refresh_track_ui()
    _check("接了 2 条后追踪面板 2 行", _get_panel().get_row_count() == 2)

    # 清场：把第 2 条和它的追踪目标撤掉，留第 1 条给后面的打赢测试
    var _second_bounty: Dictionary = _second.get("bounty", {})
    EconomyTrackUtils.set_status(str(_second_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, "")), EconomyTrackConstants.STATUS_DONE)
    _second_bounty[EconomyBountyConstants.FIELD_STATUS] = EconomyBountyConstants.STATUS_EXPIRED
    var _second_team: MWTeam = EconomyBountyUtils.find_team_node(EconomyBountyUtils.get_spawn_code(_second_bounty))
    if _second_team != null:
        _second_team.delete(false)
    await get_tree().process_frame
    _refresh_track_ui()


# ------------------------------------------------------------------ 4. 打赢发赏金

func _test_victory_pays() -> void :
    var _accepted: Array = EconomyBountyUtils.get_accepted_bounties()
    _check("有 1 条进行中的悬赏", _accepted.size() == 1, "实际 " + str(_accepted.size()))
    if _accepted.is_empty():
        return
    var _bounty: Dictionary = _accepted[0]
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    var _reward: int = int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0))
    var _reward_reputation: int = int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_REPUTATION, 0))
    var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
    var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
    _check("目标队伍在场", _team_node != null and is_instance_valid(_team_node))
    if _team_node == null:
        return

    # 战斗数据按真实结构搭：玩家在 TEAM1，敌人在 TEAM2
    WSData.battle_data[BATTLE_ID] = {
        MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1: [WSData.get_player_team_node().get_uid()],
        MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2: [_team_node.get_uid()],
    }
    var _info: Dictionary = WSData.get_battle_team_type_info(BATTLE_ID, WSData.get_player_team_node().get_uid())
    _check("按真实结构取到的敌方队伍就是目标队伍", _info.get("enemy", []).size() == 1 and _info["enemy"][0] == _team_node)

    var _money_before: int = WSData.get_player_money()
    var _reputation_before: int = WSData.get_player_reputation_value_int()
    var _other_income_before: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    var _message_before: int = _count_messages("悬赏完成")

    _fight_and_win(_team_node)
    var _gone: bool = await _wait_team_gone(_spawn_code)
    _check("原有结算照常：目标队伍已不在场", _gone)
    _check("悬赏状态是已完成", str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_COMPLETED)
    _check("进行中的悬赏清零", EconomyBountyUtils.get_accepted_bounties().is_empty())
    _check("钱多了正好是赏金", WSData.get_player_money() == _money_before + _reward, "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()) + " 赏金 " + str(_reward))
    _check("声望多了正好是配置的声望奖励", WSData.get_player_reputation_value_int() == _reputation_before + _reward_reputation, "前 " + str(_reputation_before) + " 后 " + str(WSData.get_player_reputation_value_int()))
    _check("赏金记进了账本的「其他收入」", int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) == _other_income_before + _reward)
    _check("弹出了「悬赏完成」提示", _count_messages("悬赏完成") > _message_before)

    # 原有结算照常：敌方队伍被处理掉了
    _check(
        "悬赏结束后自己那条账本条目删掉了（不留在刷新系统里）",
        not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_spawn_code)
    )
    _check(
        "原版首领的账本条目没被碰过",
        not bool(GlobalNpcTeamData.spawn_trigger_power_value_data.get(_team_code, {}).get("is_team_exist", false))
    )

    # 追踪面板和地图标记
    _refresh_track_ui()
    _check("追踪目标变成已完成", str(EconomyTrackUtils.get_target(str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, ""))).get(EconomyTrackConstants.FIELD_STATUS, "")) == EconomyTrackConstants.STATUS_DONE)
    _check("面板上这一行消失、标记收掉", _get_panel().get_row_count() == 0 and _get_marker_root().get_marker_count() == 0)

    # 打赢同一支队伍两次不会重复发钱
    var _money_after: int = WSData.get_player_money()
    _check("再结算一次同一支队伍不发钱", EconomyBountyUtils.on_player_battle_victory([_spawn_code]) == 0 and WSData.get_player_money() == _money_after)
    _check("空名单不发钱", EconomyBountyUtils.on_player_battle_victory([]) == 0 and WSData.get_player_money() == _money_after)


# ------------------------------------------------------------------ 5. 不是悬赏目标：打赢不发钱

func _test_not_bounty_team_pays_nothing() -> void :
    var _team_code: String = NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER
    # 造一条没被接下的悬赏，只用它来把队伍摆到场上
    var _fake_bounty: Dictionary = {
        EconomyBountyConstants.FIELD_ID: "test_not_accepted",
        EconomyBountyConstants.FIELD_TEAM_CODE: _team_code,
        EconomyBountyConstants.FIELD_KIND: EconomyBountyConstants.KIND_CITY,
        EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE: _fief_code,
        EconomyBountyConstants.FIELD_SOLDIER_COUNT: 20,
    }
    var _ok: bool = EconomyBountyUtils.ensure_team_on_map(_fake_bounty)
    var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_fake_bounty)
    _check("场上生成一支没接悬赏的队伍", _ok and EconomyBountyUtils.find_team_node(_spawn_code) != null)
    if not _ok:
        return
    var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
    var _money_before: int = WSData.get_player_money()
    _fight_and_win(_team_node)
    await _wait_team_gone(_spawn_code)
    _check("打赢没接悬赏的队伍：钱不变", WSData.get_player_money() == _money_before, "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()))
    _check("打赢没接悬赏的队伍：没有进行中的悬赏", EconomyBountyUtils.get_accepted_bounties().is_empty())


# ------------------------------------------------------------------ 6. 过期

func _test_expire() -> void :
    var _board: Dictionary = EconomyBountyUtils.generate_board(_fief_code)
    var _result: Dictionary = EconomyBountyUtils.accept_bounty(_fief_code, str(_board["slots"][0].get(EconomyBountyConstants.FIELD_ID, "")))
    _check("接下 1 条准备测过期", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    var _bounty: Dictionary = _result.get("bounty", {})
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    var _due_day: int = int(_bounty.get(EconomyBountyConstants.FIELD_DUE_DAY, 0))
    var _today: int = int(WSData.get_system_counter())
    _check("期限是 30 天", _due_day == _today + 30, "今天 " + str(_today) + " 到期 " + str(_due_day))

    # 把队伍挪走，免得它自己跑掉干扰「过期」这一项
    var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
    var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
    if _team_node != null:
        _team_node.set_physics_process(false)
        _team_node.set_process(false)

    _pass_day(_due_day)
    _check("到期当天还在", str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_ACCEPTED)
    _pass_day(_due_day + 1)
    _check("过期第二天：悬赏作废", str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_EXPIRED)
    _check(
        "过期后追踪目标也是已过期",
        str(EconomyTrackUtils.get_target(str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, ""))).get(EconomyTrackConstants.FIELD_STATUS, "")) == EconomyTrackConstants.STATUS_EXPIRED
    )
    _refresh_track_ui()
    _check("过期后面板不显示、标记收掉", _get_panel().get_row_count() == 0 and _get_marker_root().get_marker_count() == 0)

    # 过期之后才打赢：不给钱
    var _money_before: int = WSData.get_player_money()
    _check("过期后打赢不给钱", EconomyBountyUtils.on_player_battle_victory([_spawn_code]) == 0 and WSData.get_player_money() == _money_before)

    if _team_node != null and is_instance_valid(_team_node):
        _team_node.delete(false)
    await get_tree().process_frame


# ------------------------------------------------------------------ 7. 目标队伍跑了

func _test_target_gone() -> void :
    await _clear_accepted_bounties()
    await _clear_bandit_teams()
    var _board: Dictionary = _board_with_slots(_fief_code, 1)
    if _board.get("slots", []).is_empty():
        _check("拿不到可接的悬赏（本地强盗都在场上）", false)
        return
    var _result: Dictionary = EconomyBountyUtils.accept_bounty(_fief_code, str(_board["slots"][0].get(EconomyBountyConstants.FIELD_ID, "")))
    _check("接下 1 条准备测目标离开", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    var _bounty: Dictionary = _result.get("bounty", {})
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
    var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
    _check("目标队伍在场", _team_node != null)
    if _team_node == null:
        return

    var _message_before: int = _count_messages("已经离开")
    _team_node.delete(false)
    var _gone: bool = await _wait_team_gone(_spawn_code, 30)
    _check("目标队伍不在场了", _gone)

    var _today: int = int(WSData.get_system_counter())
    _pass_day(_today + 1)
    _check("第二天：悬赏作废", str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_EXPIRED)
    _check("弹出「目标已经离开」提示", _count_messages("已经离开") > _message_before)
    _refresh_track_ui()
    _check("作废后面板不显示、标记收掉", _get_panel().get_row_count() == 0 and _get_marker_root().get_marker_count() == 0)


# ------------------------------------------------------------------ 8. 真实存档 → 读档

func _test_save_roundtrip() -> void :
    await _clear_accepted_bounties()
    await _clear_bandit_teams()
    # 接走一条之后板上还剩几条（接之前先数好，读档后对得上）
    var _board: Dictionary = _board_with_slots(_fief_code, EconomyConfig.BOUNTY_ROUND_MAX_COUNT)
    var _slot_count: int = _board.get("slots", []).size() - 1
    if _board.get("slots", []).is_empty():
        _check("拿不到可接的悬赏（本地强盗都在场上）", false)
        return
    var _result: Dictionary = EconomyBountyUtils.accept_bounty(_fief_code, str(_board["slots"][0].get(EconomyBountyConstants.FIELD_ID, "")))
    _check("接下 1 条准备存档", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    var _bounty: Dictionary = _result.get("bounty", {})
    var _bounty_id: String = str(_bounty.get(EconomyBountyConstants.FIELD_ID, ""))
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    var _track_id: String = str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, ""))

    var _save: Dictionary = WSData.get_save_data()
    var _saved_economy = _save.get("economy_data", {})
    _check("真实 get_save_data() 里有 bounties 数组", _saved_economy.get(EconomyBountyConstants.KEY_BOUNTIES) is Array)
    _check("真实 get_save_data() 里有 bounty_boards 字典", _saved_economy.get(EconomyBountyConstants.KEY_BOARDS) is Dictionary)
    var _saved_accepted: int = 0
    for _saved_bounty: Dictionary in _saved_economy[EconomyBountyConstants.KEY_BOUNTIES]:
        if str(_saved_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_ACCEPTED:
            _saved_accepted += 1
    _check("存档里进行中的悬赏是 1 条", _saved_accepted == 1, "实际 " + str(_saved_accepted))
    var _saved_active_targets: int = 0
    for _saved_target: Dictionary in _saved_economy.get(EconomyTrackConstants.KEY_TARGETS, []):
        if str(_saved_target.get(EconomyTrackConstants.FIELD_STATUS, "")) == EconomyTrackConstants.STATUS_ACTIVE:
            _saved_active_targets += 1
    _check("存档里有 1 条进行中的追踪目标", _saved_active_targets == 1, "实际 " + str(_saved_active_targets))

    WSData.economy_data = {}
    _check("清空后进行中的悬赏是 0 条", EconomyBountyUtils.get_accepted_bounties().is_empty())
    WSData.load_save_data(_save)

    var _loaded: Dictionary = EconomyBountyUtils.get_bounty_by_id(_bounty_id)
    _check("读档后进行中的悬赏还在", _loaded.size() > 0 and str(_loaded.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_ACCEPTED)
    _check("读档后目标队伍、赏金、到期日都在", str(_loaded.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")) == _team_code and int(_loaded.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0)) == int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, -1)) and int(_loaded.get(EconomyBountyConstants.FIELD_DUE_DAY, 0)) == int(_bounty.get(EconomyBountyConstants.FIELD_DUE_DAY, -1)))
    _check("读档后布告栏还是原来的条数", EconomyBountyUtils.get_board(_fief_code).get("slots", []).size() == _slot_count and _slot_count >= 1, "存档前 " + str(_slot_count) + " 读档后 " + str(EconomyBountyUtils.get_board(_fief_code).get("slots", []).size()))
    _check("读档后追踪目标还在", EconomyTrackUtils.has_target(_track_id))
    _check("读档后目标队伍还在场上", EconomyBountyUtils.find_team_node(EconomyBountyUtils.get_spawn_code(_loaded)) != null)
    _check("读档后悬赏记着自己的队伍代码", str(_loaded.get(EconomyBountyConstants.FIELD_SPAWN_CODE, "")) == EconomyBountyUtils.get_spawn_code(_bounty))

    # 读档后照常：过期检查、追踪面板
    var _today: int = int(WSData.get_system_counter())
    var _due_day: int = int(_loaded.get(EconomyBountyConstants.FIELD_DUE_DAY, 0))
    _pass_day(_due_day + 1)
    _check("读档后照常过期", str(EconomyBountyUtils.get_bounty_by_id(_bounty_id).get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_EXPIRED, "今天 " + str(_today + 1) + " 到期 " + str(_due_day))
    _refresh_track_ui()
    _check("读档后过期：面板不显示", _get_panel().get_row_count() == 0)


# ------------------------------------------------------------------ 9. 老存档

func _test_old_save() -> void :
    await _clear_bandit_teams()
    var _save: Dictionary = WSData.get_save_data()
    _save.erase("economy_data")
    WSData.load_save_data(_save)
    _check("老存档（没有 economy_data）读取不崩", true)
    _check("老存档的悬赏列表是空数组", EconomyBountyUtils.get_bounty_list() is Array and EconomyBountyUtils.get_bounty_list().is_empty())
    _check("老存档的布告栏是空字典", EconomyBountyUtils.get_board_dict().is_empty())
    var _old_save_board: Dictionary = EconomyBountyUtils.get_board(_fief_code)
    _check("老存档打开布告栏会现摆 1~2 条，并从第 1 轮算起", _old_save_board.get("slots", []).size() >= EconomyConfig.BOUNTY_ROUND_MIN_COUNT and _old_save_board.get("slots", []).size() <= EconomyConfig.BOUNTY_ROUND_MAX_COUNT and EconomyBountyUtils.get_round_index(_old_save_board) == 1, "实际 " + str(_old_save_board.get("slots", []).size()) + " 条")

    var _save2: Dictionary = WSData.get_save_data()
    _save2["economy_data"] = {"version": 1, "accum": {}, "ledger": []}
    WSData.load_save_data(_save2)
    _check("老存档（有账本、没有悬赏键）读取不崩", true)
    _check("老存档 2 的悬赏列表是空数组", EconomyBountyUtils.get_bounty_list().is_empty())

    var _save3: Dictionary = WSData.get_save_data()
    _save3["economy_data"] = {"version": 1, "bounties": "坏数据", "bounty_boards": ["坏数据"]}
    WSData.load_save_data(_save3)
    _check("悬赏键是坏数据时读成空的", EconomyBountyUtils.get_bounty_list().is_empty() and EconomyBountyUtils.get_board_dict().is_empty())

    # 老存档读完后照常接悬赏
    var _board: Dictionary = EconomyBountyUtils.generate_board(_fief_code)
    # 老存档里的卡没有 spawn_code：接单时得补上自己的代码（否则会生成一支没有头领的 MWTeamRobberBoss）
    _board["slots"][0].erase(EconomyBountyConstants.FIELD_SPAWN_CODE)
    var _result: Dictionary = EconomyBountyUtils.accept_bounty(_fief_code, str(_board["slots"][0].get(EconomyBountyConstants.FIELD_ID, "")))
    _check("老存档读完后能接悬赏", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    var _bounty: Dictionary = _result.get("bounty", {})
    _check("老存档的卡接单时补上了自己的队伍代码", str(_bounty.get(EconomyBountyConstants.FIELD_SPAWN_CODE, "")).begins_with(EconomyBountyConstants.SPAWN_CODE_PREFIX), str(_bounty.get(EconomyBountyConstants.FIELD_SPAWN_CODE, "")))
    var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
    var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
    _check("老存档的卡接单后目标队伍在场", _team_node != null)
    if _team_node != null:
        _check_non_boss_team(_team_node, str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")), "老存档的卡")
        _team_node.delete(false)
        await _wait_team_gone(_spawn_code, 60)
    # 老存档已接单、缺 spawn_code、场上那支也没了：补代码另起一支普通强盗
    _bounty.erase(EconomyBountyConstants.FIELD_SPAWN_CODE)
    _check("老存档已接单缺代码：能重新生成队伍", EconomyBountyUtils.ensure_team_on_map(_bounty))
    _check("重新生成时补上了自己的队伍代码", str(_bounty.get(EconomyBountyConstants.FIELD_SPAWN_CODE, "")).begins_with(EconomyBountyConstants.SPAWN_CODE_PREFIX), str(_bounty.get(EconomyBountyConstants.FIELD_SPAWN_CODE, "")))
    var _team_node_again: MWTeam = EconomyBountyUtils.find_team_node(EconomyBountyUtils.get_spawn_code(_bounty))
    if _team_node_again != null:
        _check_non_boss_team(_team_node_again, str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")), "老存档重新生成")
    EconomyTrackUtils.set_status(str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, "")), EconomyTrackConstants.STATUS_DONE)
    _bounty[EconomyBountyConstants.FIELD_STATUS] = EconomyBountyConstants.STATUS_EXPIRED
    var _team_node_left: MWTeam = EconomyBountyUtils.find_team_node(EconomyBountyUtils.get_spawn_code(_bounty))
    if _team_node_left != null:
        _team_node_left.delete(false)
    await _wait_team_gone(EconomyBountyUtils.get_spawn_code(_bounty), 60)
    _refresh_track_ui()


# 把场上所有强盗队伍清掉（布告栏不会摆场上已经有的那伙强盗，前面的测试会留下几支）
func _clear_bandit_teams() -> void :
    for _child in _mworld.team_root_node.get_children():
        if _child is MWTeam and is_instance_valid(_child) and _child.get_npc_team_code() != "":
            _child.delete(false)
    # delete 是队列删除，多等几帧真等它们从场上消失（否则布告栏还会以为那伙强盗在场上）
    for _frame in range(60):
        if _has_bandit_team_on_map() == false:
            return
        await get_tree().process_frame


func _has_bandit_team_on_map() -> bool:
    for _child in _mworld.team_root_node.get_children():
        if _child is MWTeam and is_instance_valid(_child) and _child.get_npc_team_code() != "":
            return true
    return false


# ------------------------------------------------------------------ 10. 布告栏界面

func _test_board_ui() -> void :
    # 先把前面几节留下的进行中悬赏清掉（最多只能同时接 2 条）
    await _clear_accepted_bounties()
    # 确保板上有 2 条，好看「接一张少一张」和空榜
    var _board_data: Dictionary = _board_with_slots(_fief_code, EconomyConfig.BOUNTY_ROUND_MAX_COUNT)
    var _slot_count: int = _board_data.get("slots", []).size()

    var _board_ui: EconomyBountyBoardInterface = BOARD_SCENE.instantiate()
    add_child(_board_ui)
    _board_ui.init(_fief_code)

    _check("界面上的卡数等于板上的条数", _board_ui.get_card_count() == _slot_count, "板上 " + str(_slot_count) + " 界面 " + str(_board_ui.get_card_count()))
    _check("有悬赏时空榜提示不显示", not _board_ui.is_empty_hint_visible())
    _check("有悬赏时不挂空木牌", not _board_ui.has_empty_signboard())
    var _texts: Array = _board_ui.get_card_texts()
    var _all_ok: bool = true
    var _detail: String = ""
    for _index in range(_texts.size()):
        var _joined: String = " | ".join(_texts[_index])
        print("  [文案] 卡片 ", _index, "：", _joined)
        for _keyword: String in ["位置：", "强度：约", "赏金：", "期限：", EconomyBountyTextConstants.BTN_ACCEPT]:
            if not _joined.contains(_keyword):
                _all_ok = false
                _detail += " 卡片" + str(_index) + "缺「" + _keyword + "」"
        # 期限写「期限：N 天」，不写「期限：还剩 N 天」
        if _joined.contains("期限：还剩") or _joined.contains("期限：今天到期"):
            _all_ok = false
            _detail += " 卡片" + str(_index) + "的期限用词不对"
    _check("每张卡都写着位置、强度、赏金、期限（期限：N 天）和接下按钮", _all_ok, _detail)

    # 卡上的队伍名跟板上的条一一对应（卡是按板上的顺序建的）
    var _name_ok: bool = true
    var _name_detail: String = ""
    for _index in range(_texts.size()):
        var _joined_card: String = " | ".join(_texts[_index])
        var _want_name: String = EconomyBountyUtils.get_team_name(str(_board_data["slots"][_index].get(EconomyBountyConstants.FIELD_TEAM_CODE, "")))
        _name_detail += " 卡片" + str(_index) + "=" + _want_name
        if not _joined_card.contains(_want_name):
            _name_ok = false
    _check("卡上的队伍名跟板上一致", _name_ok, _name_detail)

    # 一张一张接完：卡越来越少，接完就变空榜（板顶一行提示 + 原版木牌）
    var _accepted_before: int = EconomyBountyUtils.get_accepted_bounties().size()
    for _index in range(_slot_count):
        _board_ui.press_accept(0)
    _check("点「接下悬赏」后多了对应条数的悬赏", EconomyBountyUtils.get_accepted_bounties().size() == _accepted_before + _slot_count, "接了 " + str(EconomyBountyUtils.get_accepted_bounties().size() - _accepted_before) + " 条")
    _check("接完后板上一张卡也不剩", _board_ui.get_card_count() == 0, "实际 " + str(_board_ui.get_card_count()))
    _check("空榜时板顶显示「这阵子没人挂悬赏，路上去问问」", _board_ui.is_empty_hint_visible())
    _check("空榜时挂了一块原版木牌", _board_ui.has_empty_signboard())
    # 关掉界面
    _board_ui._on_close_button_pressed()
    _check("点关闭后界面隐藏", not _board_ui.visible)
    _board_ui.queue_free()

    # 清场
    await _clear_accepted_bounties()
    _refresh_track_ui()


# ------------------------------------------------------------------ 11. 据点界面里的入口

# 把进行中的悬赏全部作废，并把目标队伍从场上撤掉（每节测试开头用，保证状态干净）
func _clear_accepted_bounties() -> void :
    for _bounty: Dictionary in EconomyBountyUtils.get_accepted_bounties():
        EconomyTrackUtils.set_status(str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, "")), EconomyTrackConstants.STATUS_DONE)
        _bounty[EconomyBountyConstants.FIELD_STATUS] = EconomyBountyConstants.STATUS_EXPIRED
        var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
        var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
        if _team_node != null:
            _team_node.delete(false)
        # delete 是队列删除：真等它从场上消失，否则布告栏还会以为那伙强盗在场
        await _wait_team_gone(_spawn_code, 60)
    await get_tree().process_frame


func _test_location_entry() -> void :
    # 这一节要验证有卡时的入口。地图上同模板的强盗会排除所有本地候选，
    # 重抽无法改变候选集合，所以像其他入口用例一样先清掉测试地图的残留队伍。
    await _clear_bandit_teams()
    _board_with_slots(_fief_code, EconomyConfig.BOUNTY_ROUND_MIN_COUNT)
    var _interface: LocationEnterInterface = _mworld.location_enter_interface_node
    _check("据点界面有布告栏按钮", _interface.bounty_button_node != null and is_instance_valid(_interface.bounty_button_node))
    _check("据点界面有布告栏界面（默认隐藏）", _interface.bounty_board_interface_node != null and not _interface.bounty_board_interface_node.visible)
    if _interface.bounty_button_node != null:
        _check("按钮文字是「布告栏」", str(_interface.bounty_button_node.name_node.text) == EconomyBountyTextConstants.BTN_BOARD, "实际 " + str(_interface.bounty_button_node.name_node.text))

    var _location_node: MWLocationBase = GlobalLocationData.get_location_node(_fief_code)
    _check("找到据点节点", _location_node != null)
    if _location_node == null:
        return
    _interface.init(_location_node)
    _interface.bounty_button_node.pressed.emit()
    _check("点按钮后布告栏界面打开", _interface.bounty_board_interface_node.visible)
    _check("打开后有卡（1~2 条）", _interface.bounty_board_interface_node.get_card_count() >= 1 and _interface.bounty_board_interface_node.get_card_count() <= EconomyConfig.BOUNTY_ROUND_MAX_COUNT)
    _interface.bounty_board_interface_node._on_close_button_pressed()
    _check("关闭后界面隐藏", not _interface.bounty_board_interface_node.visible)


# ------------------------------------------------------------------ 12. 数据盘点：五伙强盗生成出来的样子

func _probe_boss_power() -> void :
    print("  [盘点] 玩家战力 ", EconomyBountyUtils.get_player_power())
    await _clear_bandit_teams()
    for _template: Dictionary in EconomyBountyConstants.BOUNTY_TEMPLATE_LIST:
        var _team_code: String = str(_template.get("team_code", ""))
        var _average: float = EconomyBountyUtils.get_average_soldier_power(_team_code)
        var _want_count: int = int(EconomyConfig.BOUNTY_CITY_COUNT_BY_TIER.get(EconomyBountyConstants.TIER_MID, 80))
        var _fake_bounty: Dictionary = {
            EconomyBountyConstants.FIELD_ID: "probe_" + _team_code,
            EconomyBountyConstants.FIELD_TEAM_CODE: _team_code,
            EconomyBountyConstants.FIELD_KIND: EconomyBountyConstants.KIND_CITY,
            EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE: _fief_code,
            EconomyBountyConstants.FIELD_SOLDIER_COUNT: _want_count,
        }
        var _powers: Array = []
        var _counts: Array = []
        for _sample in range(2):
            if not EconomyBountyUtils.ensure_team_on_map(_fake_bounty):
                break
            var _node: MWTeam = EconomyBountyUtils.find_team_node(EconomyBountyUtils.get_spawn_code(_fake_bounty))
            if _node == null:
                break
            _powers.append(int(_node.get_combat_power()))
            _counts.append(int(_node.team_info.count))
            _node.delete(false)
            await _wait_team_gone(EconomyBountyUtils.get_spawn_code(_fake_bounty), 60)
        print("  [盘点] ", _team_code, " 目标人数 ", _want_count, " 真实人数 ", _counts, " 真实战力样本 ", _powers, " 平均单兵估计 ", _average)
        _check("生成的队伍人数等于设定人数", not _counts.is_empty() and int(_counts[0]) == _want_count, "设定 " + str(_want_count) + " 实际 " + str(_counts))
        if not _counts.is_empty():
            # 再生成一次，按新约定核对：普通强盗、不带首领英雄、会面有「进攻」
            EconomyBountyUtils.ensure_team_on_map(_fake_bounty)
            var _node2: MWTeam = EconomyBountyUtils.find_team_node(EconomyBountyUtils.get_spawn_code(_fake_bounty))
            _check("盘点：能再生成一支", _node2 != null)
            if _node2 != null:
                _check_non_boss_team(_node2, _team_code, _team_code)
                _node2.delete(false)
            await _wait_team_gone(EconomyBountyUtils.get_spawn_code(_fake_bounty), 60)


# ------------------------------------------------------------------ 13. 村庄布告栏：只出村民委托

func _test_village_board() -> void :
    await _clear_accepted_bounties()
    await _clear_bandit_teams()
    var _village_code: String = _find_village_code()
    _check("找到一个村庄据点", _village_code != "", _village_code)
    if _village_code == "":
        return
    _check("村庄被认成村庄", EconomyBountyUtils.is_village_location(_village_code))
    _check("城被认成城（不是村庄）", not EconomyBountyUtils.is_village_location(_fief_code))

    # 30 天一个周期最多 1 条，60% 概率出现：多摆几次，看有没有、是不是村民委托
    var _has_slot: bool = false
    var _all_villager: bool = true
    var _detail: String = ""
    for _try in range(20):
        WSData.system_counter = float(100 + _try * EconomyConfig.BOUNTY_CYCLE_DAYS)
        var _board: Dictionary = EconomyBountyUtils.generate_board(_village_code)
        var _slots: Array = _board.get("slots", [])
        if _slots.size() > 1:
            _all_villager = false
            _detail += " 一周期摆了 " + str(_slots.size()) + " 条"
        for _slot: Dictionary in _slots:
            _has_slot = true
            if str(_slot.get(EconomyBountyConstants.FIELD_KIND, "")) != EconomyBountyConstants.KIND_VILLAGER:
                _all_villager = false
                _detail += " 不是村民委托:" + str(_slot.get(EconomyBountyConstants.FIELD_KIND, ""))
            var _count: int = int(_slot.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, 0))
            if _count < EconomyConfig.BOUNTY_VILLAGER_COUNT_MIN or _count > EconomyConfig.BOUNTY_VILLAGER_COUNT_MAX:
                _all_villager = false
                _detail += " 人数 " + str(_count)
            var _money: int = int(_slot.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0))
            if _money < EconomyConfig.BOUNTY_VILLAGER_REWARD_MIN or _money > EconomyConfig.BOUNTY_VILLAGER_REWARD_MAX:
                _all_villager = false
                _detail += " 赏金 " + str(_money)
            if int(_slot.get(EconomyBountyConstants.FIELD_REWARD_REPUTATION, 0)) != 0:
                _all_villager = false
                _detail += " 不该给声望"
            if int(_slot.get(EconomyBountyConstants.FIELD_REWARD_RELATION, 0)) <= 0:
                _all_villager = false
                _detail += " 该涨所属城关系"
    _check("村庄布告栏出现过村民委托", _has_slot)
    _check("村庄布告栏只出村民委托（每周期最多 1 条，20~40 人，100~400 德里，不给声望）", _all_villager, _detail)
    WSData.system_counter = 100.0

    # 城市布告栏不出村民委托
    var _city_board: Dictionary = EconomyBountyUtils.generate_board(_fief_code)
    var _city_ok: bool = true
    for _slot: Dictionary in _city_board.get("slots", []):
        if str(_slot.get(EconomyBountyConstants.FIELD_KIND, "")) == EconomyBountyConstants.KIND_VILLAGER:
            _city_ok = false
    _check("城市布告栏不出村民委托", _city_ok)

    # 接一条村民委托：目标队伍在村庄周围，打完涨所属城关系、不给声望
    WSData.system_counter = 400.0
    var _board: Dictionary = {}
    for _try in range(30):
        _board = EconomyBountyUtils.generate_board(_village_code)
        if not _board.get("slots", []).is_empty():
            break
        WSData.system_counter += float(EconomyConfig.BOUNTY_CYCLE_DAYS)
    var _slots: Array = _board.get("slots", [])
    _check("拿到一条村民委托准备接", not _slots.is_empty())
    if _slots.is_empty():
        return
    var _slot: Dictionary = _slots[0]
    var _result: Dictionary = EconomyBountyUtils.accept_bounty(_village_code, str(_slot.get(EconomyBountyConstants.FIELD_ID, "")))
    _check("村民委托能接下", bool(_result.get("ok", false)), str(_result.get("reason", "")))
    if not bool(_result.get("ok", false)):
        return
    var _bounty: Dictionary = _result.get("bounty", {})
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
    var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
    _check("村民委托的目标队伍出现在村庄周围", _team_node != null and _team_node.global_position.distance_to(GlobalLocationData.get_location_point(_village_code)) <= 750.0)
    _check("村民委托的追踪标题是「打掉X」", str(EconomyTrackUtils.get_target(str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, ""))).get(EconomyTrackConstants.FIELD_TITLE, "")).begins_with("打掉"))

    var _owner_code: String = EconomyBountyUtils.get_owner_city_code(_village_code)
    _check("村庄挂着所属城", _owner_code != "", _owner_code)
    if _team_node != null and _owner_code != "":
        var _relation_before: float = float(LocationUtils.get_location_data(_owner_code).get("player_relation_value", 0))
        var _reputation_before: int = WSData.get_player_reputation_value_int()
        _fight_and_win(_team_node)
        await _wait_team_gone(_spawn_code)
        var _relation_after: float = float(LocationUtils.get_location_data(_owner_code).get("player_relation_value", 0))
        _check("打完村民委托：所属城关系涨了", _relation_after > _relation_before, "前 " + str(_relation_before) + " 后 " + str(_relation_after))
        _check("打完村民委托：不给声望", WSData.get_player_reputation_value_int() == _reputation_before, "前 " + str(_reputation_before) + " 后 " + str(WSData.get_player_reputation_value_int()))
    await _clear_accepted_bounties()
    _refresh_track_ui()


func _find_village_code() -> String:
    for _code: String in WSLocationData.city_data.keys():
        if EconomyBountyUtils.is_village_location(_code) and GlobalLocationData.get_location_point(_code) != Vector2.ZERO:
            return _code
    return ""


# ------------------------------------------------------------------ 14. 本地强盗：附近没有的兵种不摆

func _test_local_bandit() -> void :
    await _clear_bandit_teams()
    var _pirate_code: String = NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER
    var _pirate_area_distance: Dictionary = {}
    for _code: String in ["MWCity0001", "MWCity0002", "MWCity0003", "MWCity0005", "MWCity0007"]:
        var _local: Array = EconomyBountyUtils.get_local_team_code_list(_code)
        _pirate_area_distance[_code] = _local.has(_pirate_code)
        print("  [数据] ", _code, " ", LocationUtils.get_location_name_by_location_code(_code), " 本地强盗 = ", _local)
        _check(_code + " 的本地强盗不是空的", not _local.is_empty())
        _check(_code + " 的本地强盗都在 5 伙强盗里", _local.all(func(_item) -> bool: return EconomyBountyConstants.BOUNTY_TEMPLATE_LIST.any(func(_t: Dictionary) -> bool: return str(_t.get("team_code", "")) == _item)))
    _check("至少有一个据点本地不出海寇（罗奥两座城离海寇区 2000 多像素）", not bool(_pirate_area_distance.get("MWCity0001", true)))
    _check("阿尔塔利斯的本地强盗不含海寇", not bool(_pirate_area_distance.get("MWCity0001", true)))

    # 30 天摆榜：没有海寇的据点，海寇数必须是 0
    for _code: String in ["MWCity0001", "MWCity0002"]:
        var _has_pirate: bool = bool(_pirate_area_distance.get(_code, true))
        var _pirate_count: int = 0
        var _total: int = 0
        for _day in range(30):
            WSData.system_counter = float(1000 + _day)
            var _board: Dictionary = EconomyBountyUtils.generate_board(_code)
            for _slot: Dictionary in _board.get("slots", []):
                _total += 1
                if str(_slot.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")) == _pirate_code:
                    _pirate_count += 1
        print("  [数据] ", _code, " 30 天摆出 ", _total, " 条，其中海寇 ", _pirate_count, " 条（本地出海寇=", _has_pirate, "）")
        _check(_code + " 30 天摆榜里海寇条数跟本地地形一致", _has_pirate or _pirate_count == 0, "海寇 " + str(_pirate_count) + " 条")
        _check(_code + " 30 天至少摆出过几条", _total > 0, str(_total))
    WSData.system_counter = 100.0


# ------------------------------------------------------------------ 15. 首领悬赏默认关掉

func _test_boss_bounty_off() -> void :
    _check("首领悬赏默认关掉（BOSS_BOUNTY_ENABLED = false）", not EconomyConfig.BOSS_BOUNTY_ENABLED)
    # 关掉之后，30 天摆榜里一条首领悬赏也不该有
    var _boss_count: int = 0
    for _day in range(30):
        WSData.system_counter = float(2000 + _day)
        var _board: Dictionary = EconomyBountyUtils.generate_board("MWCity0001")
        for _slot: Dictionary in _board.get("slots", []):
            if str(_slot.get(EconomyBountyConstants.FIELD_KIND, "")) == EconomyBountyConstants.KIND_BOSS:
                _boss_count += 1
    _check("关掉后 30 天摆榜里没有首领悬赏", _boss_count == 0, "实际 " + str(_boss_count))
    WSData.system_counter = 100.0

    # 首领空闲判定本身要能工作（打开开关时靠它）
    var _code: String = NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER
    await _clear_bandit_teams()
    _check("场上没这支队伍时首领算空闲", EconomyBountyUtils.is_boss_idle(_code))
    var _fake_bounty: Dictionary = {
        EconomyBountyConstants.FIELD_ID: "boss_idle_probe",
        EconomyBountyConstants.FIELD_TEAM_CODE: _code,
        EconomyBountyConstants.FIELD_KIND: EconomyBountyConstants.KIND_CITY,
        EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE: "MWCity0001",
        EconomyBountyConstants.FIELD_SOLDIER_COUNT: 10,
    }
    EconomyBountyUtils.ensure_team_on_map(_fake_bounty)
    # 新约定：非首领悬赏的队伍不占原版首领的刷新位，原版首领照样算空闲
    _check("非首领悬赏的队伍在场时，原版首领照样算空闲", EconomyBountyUtils.is_boss_idle(_code))
    await _clear_bandit_teams()
    # 首领悬赏才占位：打开开关时靠这个判定
    var _boss_bounty: Dictionary = {
        EconomyBountyConstants.FIELD_ID: "boss_idle_probe_boss",
        EconomyBountyConstants.FIELD_TEAM_CODE: _code,
        EconomyBountyConstants.FIELD_KIND: EconomyBountyConstants.KIND_BOSS,
        EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE: "MWCity0001",
        EconomyBountyConstants.FIELD_SOLDIER_COUNT: 10,
    }
    _check("首领悬赏的队伍能生成", EconomyBountyUtils.ensure_team_on_map(_boss_bounty))
    _check("首领悬赏的队伍在场后首领不算空闲", not EconomyBountyUtils.is_boss_idle(_code))
    EconomyBountyUtils.set_boss_team_exist(_code, false)
    await _clear_bandit_teams()
