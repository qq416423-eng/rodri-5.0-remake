# 经营支柱 M8: 入伙任务线实测（三条指定悬赏版）
#
# 驱动真实逻辑：真实的 WSData、真实的声望门槛、真实的 EconomyBountyUtils（指定悬赏写进 bounties 并生成队伍）、
# 真实的大地图场景（MWorldScene）和它的导航网格、真实的追踪面板和地图标记。核对：
#   1. 老存档（没有 join_quest 键 / 只有单条 bounty_id）读进来不崩，能迁成数组
#   2. 声望不够不开始；够了就一次写入三条指定悬赏并把 stage 推到 1
#   3. 三条都是普通强寇（econ_bounty_ 前缀）、三个不同模板、人数 18/25/32、期限 90 天
#   4. 三条不占「最多同时接 2 条」的名额
#   5. 追踪面板 3 行、地图 3 个标记
#   6. 只打掉一条不推进；三条全打掉才推到 2 并生成使者队
#   7. 使者对话能把 stage 推到 3；使者队随后被回收
#   8. 同一天重复调用 on_day_pass() 不会推进两次
#   9. 存档写进去再读回来一致（bounty_ids）
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconJoinQuestTest.tscn
extends Node

const REPUTATION_ENOUGH: int = 200
const REPUTATION_NOT_ENOUGH: int = 10

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null


func _ready() -> void :
    _test_old_save()

    await _setup_world()
    if _mworld == null:
        print("ECON_JOIN_QUEST_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_not_enough_reputation()
    _test_start_quest()
    _test_bounty_is_normal_robber()
    _test_not_occupying_slots()
    _test_track_panel_and_markers()
    _test_same_day_no_double()
    _test_one_bounty_is_not_enough()
    await _test_bounty_done_spawns_envoy()
    await _test_envoy_dialogue_and_recall()
    _test_save_roundtrip()
    _test_review_fix_cases()

    print("ECON_JOIN_QUEST_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


# 直接改玩家英雄的声望字段（真实游戏里由战斗、悬赏、修女捐粮涨）
func _set_reputation(_value: int) -> void :
    SoldierUtils.get_player_hero_json()["reputation_value"] = _value


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _reset_state(_money: int, _day: float) -> void :
    WSData.player_data = {
        "money": _money,
        "team": [],
        "goods": [],
        "morale": 60.0,
    }
    WSData.system_counter = _day
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}


# 过一天：走真实的每日链（EconomyBountyUtils.on_day_pass 里挂着任务线钩子）
func _pass_one_day() -> void :
    WSData.system_counter = float(int(WSData.get_system_counter()) + 1)
    EconomyBountyUtils.on_day_pass()


# 1. 老存档：没有 join_quest 键、没有 economy_data，读进来不崩，stage 为 0
func _test_old_save() -> void :
    _reset_state(1000, 3.0)
    var _quest: Dictionary = EconomyJoinUtils.get_quest_data()
    _check("老存档读进来不崩", _quest is Dictionary)
    _check("老存档 stage = 0", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_NONE)
    _check("老存档 country 为空", EconomyJoinUtils.get_country() == "")
    _check("老存档 bounty_ids 为空", EconomyJoinUtils.get_bounty_ids().is_empty())
    _check("老存档不能开始（没有玩家声望数据）", not EconomyJoinUtils.can_start())

    # 缺字段的老存档：只有 stage，别的都没有，也要补上默认值
    WSData.economy_data = {EconomyJoinConstants.KEY_JOIN_QUEST: {"stage": 2}}
    var _quest2: Dictionary = EconomyJoinUtils.get_quest_data()
    _check("缺字段补 country", str(_quest2.get(EconomyJoinConstants.FIELD_COUNTRY, "x")) == "")
    _check("缺字段补 envoy_team_uid", str(_quest2.get(EconomyJoinConstants.FIELD_ENVOY_TEAM_UID, "x")) == "")
    _check("缺字段补 joined_day", int(_quest2.get(EconomyJoinConstants.FIELD_JOINED_DAY, -1)) == 0)
    _check("已有的 stage 不被覆盖", EconomyJoinUtils.get_stage() == 2)

    # 单条时代的老存档：只有 bounty_id，没有 bounty_ids，迁成单元素数组
    WSData.economy_data = {EconomyJoinConstants.KEY_JOIN_QUEST: {
        "stage": 1,
        "country": WSCountryData.COUNTRY_NAME_ENUM.EDRAS,
        "bounty_id": "join_bounty_old",
    }}
    var _migrated: Array = EconomyJoinUtils.get_bounty_ids()
    _check("单条老存档迁成数组", _migrated.size() == 1 and str(_migrated[0]) == "join_bounty_old", str(_migrated))
    _check("迁移后 stage 还是 1", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY)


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

    # 停掉世界时钟，改由测试手动推进
    _mworld.mw_clock_and_day_light_controller_node.stop()

    # 测试用的初始角色没有声望字段，这里补上（真实游戏里创建角色时就有）
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    if not _hero.has("reputation_value"):
        _hero["reputation_value"] = 0

    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    var _money_now: int = WSData.get_player_money()
    if _money_now < 100000:
        WSData.update_money(100000 - _money_now, false)
    WSData.economy_data = {}
    EconomyTrackUtils.clear_all_targets()
    print("  [数据] 玩家声望 ", WSData.get_player_reputation_value_int(), "，日 ", int(WSData.get_system_counter()))


# 2a. 声望不够：不开始，不写悬赏
func _test_not_enough_reputation() -> void :
    _set_reputation(REPUTATION_NOT_ENOUGH)
    _check("声望不够时 pick_target_country 为空", EconomyJoinUtils.pick_target_country() == "")
    _check("声望不够时 can_start 为假", not EconomyJoinUtils.can_start())
    _check("声望不够时 try_start 返回假", not EconomyJoinUtils.try_start())
    _check("声望不够时 stage 还是 0", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_NONE)
    _check("声望不够时没有写出悬赏", EconomyJoinUtils.get_quest_bounties().is_empty())


# 2b. 声望够了：一次写三条指定悬赏，stage 推到 1
func _test_start_quest() -> void :
    _set_reputation(REPUTATION_ENOUGH)
    var _country: String = EconomyJoinUtils.pick_target_country()
    _check("声望够了能挑出目标王国", _country != "", "实际 " + _country)

    # 目标王国 = 声望够的王国里王城离玩家最近的那个
    var _player_position: Vector2 = EconomyTrackUtils.get_player_position()
    var _pick_city: String = EconomyJoinConstants.get_king_city_code(_country)
    var _pick_distance: float = _player_position.distance_to(GlobalLocationData.get_location_point(_pick_city))
    var _nearest_ok: bool = true
    for _other: String in EconomyJoinConstants.get_kingdom_country_list():
        if _other == _country:
            continue
        if WSCountryData.get_required_reputation_to_join_country(_other) > REPUTATION_ENOUGH:
            continue
        var _other_city: String = EconomyJoinConstants.get_king_city_code(_other)
        var _other_distance: float = _player_position.distance_to(
            GlobalLocationData.get_location_point(_other_city)
        )
        if _other_distance < _pick_distance:
            _nearest_ok = false
            printerr("    更近的是 ", _other, " 距离 ", int(_other_distance), " 选中 ", int(_pick_distance))
    _check("目标王国是王城离玩家最近的那个", _nearest_ok)

    _check("声望够了 try_start 成功", EconomyJoinUtils.try_start())
    _check("stage 推到 1", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY)
    _check("记下了目标王国", EconomyJoinUtils.get_country() == _country)

    var _bounty_ids: Array = EconomyJoinUtils.get_bounty_ids()
    _check("一次写出三条悬赏", _bounty_ids.size() == EconomyJoinConstants.BOUNTY_COUNT, "实际 " + str(_bounty_ids.size()))

    var _today: int = int(WSData.get_system_counter())
    for _index in range(EconomyJoinConstants.BOUNTY_COUNT):
        var _bounty: Dictionary = EconomyJoinUtils.get_quest_bounty(_index)
        _check("第 %d 条悬赏已写进 bounties" % (_index + 1), not _bounty.is_empty())
        if _bounty.is_empty():
            continue
        _check("第 %d 条状态是 accepted" % (_index + 1),
            str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_ACCEPTED)
        _check("第 %d 条 id 记在任务线里" % (_index + 1),
            str(_bounty_ids[_index]) == str(_bounty.get(EconomyBountyConstants.FIELD_ID, "")))
        _check("第 %d 条人数是 %d" % [_index + 1, int(EconomyJoinConstants.BOUNTY_SOLDIER_COUNT_LIST[_index])],
            int(_bounty.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, -1))
            == int(EconomyJoinConstants.BOUNTY_SOLDIER_COUNT_LIST[_index]))
        _check("第 %d 条期限 90 天" % (_index + 1),
            int(_bounty.get(EconomyBountyConstants.FIELD_DUE_DAY, -1)) == _today + EconomyJoinConstants.BOUNTY_DUE_DAYS)
        _check("第 %d 条带 is_join_quest" % (_index + 1),
            bool(_bounty.get(EconomyJoinConstants.FIELD_IS_JOIN_QUEST, false)))
        _check("第 %d 条赏金按布告栏口径现算" % (_index + 1),
            int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0)) >= 300)
        print("  [数据] 第 ", _index + 1, " 条 ", _bounty.get(EconomyBountyConstants.FIELD_ID, ""),
            " 队伍 ", _bounty.get(EconomyBountyConstants.FIELD_SPAWN_CODE, ""),
            " 人数 ", _bounty.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, 0),
            " 赏金 ", _bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0),
            " 声望 ", _bounty.get(EconomyBountyConstants.FIELD_REWARD_REPUTATION, 0))


# 3. 三条都是普通强寇（econ_bounty_ 前缀）、三个不同模板、三个不同小类型
func _test_bounty_is_normal_robber() -> void :
    var _team_code_list: Array = []
    var _small_type_list: Array = []
    for _index in range(EconomyJoinConstants.BOUNTY_COUNT):
        var _bounty: Dictionary = EconomyJoinUtils.get_quest_bounty(_index)
        if _bounty.is_empty():
            _check("第 %d 条悬赏还在" % (_index + 1), false)
            continue
        var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_bounty)
        _check("第 %d 条队伍代码用 econ_bounty_ 前缀" % (_index + 1),
            _spawn_code.begins_with(EconomyBountyConstants.SPAWN_CODE_PREFIX), "实际 " + _spawn_code)
        _check("第 %d 条队伍代码不是首领配置里的" % (_index + 1),
            not NpcTeamConfig.VILLAIN_BOSS_CONFIG.has(_spawn_code), "实际 " + _spawn_code)
        _check("第 %d 条悬赏种类不是首领" % (_index + 1),
            str(_bounty.get(EconomyBountyConstants.FIELD_KIND, "")) != EconomyBountyConstants.KIND_BOSS)

        var _team_code: String = EconomyBountyUtils.get_template_code_from_spawn_code(_spawn_code)
        _check("第 %d 条模板队伍代码取回原样" % (_index + 1),
            _team_code == str(EconomyJoinConstants.BOUNTY_TEMPLATE_TEAM_CODE_LIST[_index]), "实际 " + _team_code)
        _team_code_list.append(_team_code)
        _small_type_list.append(str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_SMALL_TYPE, "")))

        var _team_node: MWTeam = EconomyBountyUtils.find_team_node(_spawn_code)
        _check("第 %d 条目标队伍已经在场上" % (_index + 1), _team_node != null, "代码 " + _spawn_code)
        if _team_node != null:
            _check("第 %d 条目标队伍是强盗（打得动，会面里有进攻）" % (_index + 1),
                _team_node.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.ROBBER,
                "实际 " + str(_team_node.get_team_role()))

    _check("三条用三个不同模板", _team_code_list.size() == 3
        and _team_code_list[0] != _team_code_list[1]
        and _team_code_list[1] != _team_code_list[2]
        and _team_code_list[0] != _team_code_list[2], str(_team_code_list))
    # 强盗之间同小类型才友好，不同小类型关系是 0，不会互打
    _check("三条用三个不同小类型（不会互打）", _small_type_list.size() == 3
        and _small_type_list[0] != _small_type_list[1]
        and _small_type_list[1] != _small_type_list[2], str(_small_type_list))


# 4. 任务线三条不占「最多同时接 2 条」的名额
func _test_not_occupying_slots() -> void :
    _check("三条悬赏都在已接列表里",
        EconomyBountyUtils.get_accepted_bounties().size() == EconomyJoinConstants.BOUNTY_COUNT,
        "实际 " + str(EconomyBountyUtils.get_accepted_bounties().size()))
    _check("按旧口径会判成「已满」",
        EconomyBountyUtils.get_accepted_bounties().size() >= EconomyConfig.BOUNTY_MAX_ACCEPTED)
    _check("新口径只数普通悬赏（三条不占名额）",
        EconomyBountyUtils.get_accepted_normal_count() == 0,
        "实际 " + str(EconomyBountyUtils.get_accepted_normal_count()))

    # 再挂一条普通悬赏：只算它一条，仍然接得下
    var _normal: Dictionary = {
        EconomyBountyConstants.FIELD_ID: "test_normal_bounty",
        EconomyBountyConstants.FIELD_TEAM_CODE: "TEST_NORMAL",
        EconomyBountyConstants.FIELD_STATUS: EconomyBountyConstants.STATUS_ACCEPTED,
    }
    EconomyBountyUtils.get_bounty_list().append(_normal)
    _check("普通悬赏照旧占名额", EconomyBountyUtils.get_accepted_normal_count() == 1,
        "实际 " + str(EconomyBountyUtils.get_accepted_normal_count()))
    _check("普通悬赏还没到上限", EconomyBountyUtils.get_accepted_normal_count() < EconomyConfig.BOUNTY_MAX_ACCEPTED)
    EconomyBountyUtils.get_bounty_list().erase(_normal)


# 5. 追踪面板 3 行、地图 3 个标记
func _test_track_panel_and_markers() -> void :
    var _targets: Array = EconomyTrackUtils.get_active_targets()
    _check("追踪目标正好三条", _targets.size() == EconomyJoinConstants.BOUNTY_COUNT, "实际 " + str(_targets.size()))
    _check("面板最多显示 3 行", EconomyTrackUtils.get_visible_targets().size() == EconomyJoinConstants.BOUNTY_COUNT)

    var _panel = _mworld._econ_track_panel_node
    var _marker_root = _mworld._econ_track_marker_root_node
    _check("大地图里有追踪面板", _panel != null and is_instance_valid(_panel))
    _check("大地图里有地图标记总管", _marker_root != null and is_instance_valid(_marker_root))
    if _panel == null or _marker_root == null:
        return
    _panel.refresh()
    _marker_root.refresh()
    _check("面板显示 3 行", _panel.get_row_count() == 3, "实际 " + str(_panel.get_row_count()))
    _check("地图上 3 个标记", _marker_root.get_marker_count() == 3, "实际 " + str(_marker_root.get_marker_count()))

    # 每行都要写清楚方位和期限（否则小孩找不到强盗）
    for _target: Dictionary in _targets:
        var _row_text: String = EconomyBountyUtils.get_track_row_text(_target)
        _check("追踪行有方位和期限", _row_text != "" and _row_text.contains("期限"), "实际 " + _row_text)


# 8. 同一天重复调用 on_day_pass() 不会推进两次
func _test_same_day_no_double() -> void :
    var _day: int = int(WSData.get_system_counter())
    var _bounty_count: int = EconomyBountyUtils.get_bounty_list().size()
    var _ids_before: Array = EconomyJoinUtils.get_bounty_ids()
    EconomyJoinUtils.on_day_pass()
    var _stage_1: int = EconomyJoinUtils.get_stage()
    EconomyJoinUtils.on_day_pass()
    var _stage_2: int = EconomyJoinUtils.get_stage()
    _check("同一天两次 on_day_pass 后 stage 相同", _stage_1 == _stage_2, str(_stage_1) + " vs " + str(_stage_2))
    _check("同一天没有多写悬赏",
        EconomyBountyUtils.get_bounty_list().size() == _bounty_count,
        "前 " + str(_bounty_count) + " 后 " + str(EconomyBountyUtils.get_bounty_list().size()))
    _check("同一天不会重复开始任务线", _stage_2 == EconomyJoinConstants.STAGE_BOUNTY)
    _check("同一天三条悬赏 id 没被换掉", str(EconomyJoinUtils.get_bounty_ids()) == str(_ids_before))
    _check("日期没被自己改掉", int(WSData.get_system_counter()) == _day)


# 6a. 只打掉一条不推进（三条全打掉才算过）
func _test_one_bounty_is_not_enough() -> void :
    var _first: Dictionary = EconomyJoinUtils.get_quest_bounty(0)
    var _spawn_code: String = EconomyBountyUtils.get_spawn_code(_first)
    var _done: int = EconomyBountyUtils.on_player_battle_victory([_spawn_code])
    _check("打赢第一条悬赏的目标队伍", _done == 1, "实际 " + str(_done))
    _check("第一条状态变成 completed",
        str(EconomyJoinUtils.get_quest_bounty(0).get(EconomyBountyConstants.FIELD_STATUS, ""))
        == EconomyBountyConstants.STATUS_COMPLETED)

    _pass_one_day()
    _check("只打掉一条不推进 stage", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY,
        "实际 " + str(EconomyJoinUtils.get_stage()))
    _check("只打掉一条不生成使者队", EconomyJoinUtils.find_envoy_team() == null)
    _check("只打掉一条不补发", EconomyJoinUtils.get_bounty_ids().size() == EconomyJoinConstants.BOUNTY_COUNT)

    # 剩下的两条一起打掉（一次战斗结算能完成多条）
    var _code_list: Array = []
    for _index in range(1, EconomyJoinConstants.BOUNTY_COUNT):
        _code_list.append(EconomyBountyUtils.get_spawn_code(EconomyJoinUtils.get_quest_bounty(_index)))
    var _done_more: int = EconomyBountyUtils.on_player_battle_victory(_code_list)
    _check("一次结算打掉剩下两条", _done_more == 2, "实际 " + str(_done_more))


# 6b. 三条全打掉 → 每日钩子推到 stage 2 并生成使者队；使者队落在可走点
func _test_bounty_done_spawns_envoy() -> void :
    _pass_one_day()
    _check("三条全打掉后 stage 推到 2",
        EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY_DONE,
        "实际 " + str(EconomyJoinUtils.get_stage()))

    var _envoy: MWTeam = EconomyJoinUtils.find_envoy_team()
    _check("使者队已生成", _envoy != null)
    if _envoy == null:
        return
    _check("使者队是单人队", _envoy.team_info.count == 1, "实际 " + str(_envoy.team_info.count))
    _check("使者队是村民队（不会撞领主对话的类型错误）",
        _envoy.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER)
    _check("使者队名字是国王使者", _envoy.team_info.team_name == EconomyJoinConstants.ENVOY_TEAM_NAME,
        "实际 " + str(_envoy.team_info.team_name))
    _check("使者队 uid 记进任务线",
        str(EconomyJoinUtils.get_quest_data()[EconomyJoinConstants.FIELD_ENVOY_TEAM_UID]) == _envoy.get_uid())

    # 使者队长是注册表里的 mod_king_envoy（名字、对话、立绘同一张表）
    _check("使者队长 uid 对得上", _envoy.get_leader_uid() == EconomyJoinConstants.ENVOY_HERO_UID,
        "实际 " + _envoy.get_leader_uid())
    _check("使者英雄在注册表里", ModNpcRegistry.has_npc(EconomyJoinConstants.ENVOY_HERO_UID))
    _check("使者英雄进了 hero_dic", GlobalSoldierInfo.hero_dic.has(EconomyJoinConstants.ENVOY_HERO_UID))
    var _envoy_name: String = str(DialogueUtils.get_dialogue_info(EconomyJoinConstants.ENVOY_HERO_UID).get("leader_name", ""))
    _check("使者有名字（名字没兜底的崩点）", _envoy_name == "国王使者", "实际 " + _envoy_name)

    # 可走点：吸附到导航网格的偏差小，且玩家走得到（路径点数 >= 2）
    var _nav_map: RID = _mworld.get_world_2d().navigation_map
    var _pos: Vector2 = _envoy.global_position
    var _snapped: Vector2 = NavigationServer2D.map_get_closest_point(_nav_map, _pos)
    _check("使者队站在导航网格上（不卡墙）",
        _snapped.distance_to(_pos) <= EconomyJoinConstants.ENVOY_SPAWN_SNAP_TOLERANCE,
        "偏差 " + str(_snapped.distance_to(_pos)))
    var _path: PackedVector2Array = NavigationServer2D.map_get_path(
        _nav_map, _mworld.player_team_node.global_position, _pos, false
    )
    _check("玩家能走到使者队面前", _path.size() >= 2, "路径点数 " + str(_path.size()))
    _check("使者队离玩家不远",
        _pos.distance_to(_mworld.player_team_node.global_position) <= EconomyJoinConstants.ENVOY_TELEPORT_DISTANCE,
        "距离 " + str(_pos.distance_to(_mworld.player_team_node.global_position)))

    # 不许被别的队伍打死：队伍关系对谁都中立（TeamUtils.get_team_rel_value 里那一段）
    var _robber: MWTeam = _find_team_by_role(MWTeamConstants.TEAM_ROLE_ENUM.ROBBER)
    var _lord: MWTeam = _find_team_by_role(MWTeamConstants.TEAM_ROLE_ENUM.LORD)
    if _robber != null:
        _check("强盗看使者是中立（不会来打）", TeamUtils.get_team_rel_value(_robber, _envoy) == 0,
            "关系值 " + str(TeamUtils.get_team_rel_value(_robber, _envoy)))
        _check("使者看强盗是中立（不会去打）", TeamUtils.get_team_rel_value(_envoy, _robber) == 0)
    else:
        _check("场上找不到强盗队伍（跳过中立检查）", true)
    if _lord != null:
        _check("领主看使者是中立", TeamUtils.get_team_rel_value(_lord, _envoy) == 0,
            "关系值 " + str(TeamUtils.get_team_rel_value(_lord, _envoy)))
    else:
        _check("场上找不到领主队伍（跳过中立检查）", true)


# 场上第一支指定角色的队伍（用来核对队伍关系）
func _find_team_by_role(_role: int) -> MWTeam:
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null:
        return null
    for _child in _team_root.get_children():
        if _child is MWTeam and is_instance_valid(_child) and not _child.is_queued_for_deletion() \
        and _child.get_team_role() == _role:
            return _child
    return null


# 7. 使者对话把 stage 推到 3；使者队随后被回收
func _test_envoy_dialogue_and_recall() -> void :
    var _dialogue_path: String = DialogueUtils.get_dialogue_path("ModKingEnvoyDialogue")
    var _dialogue: BaseDialogue = CommonUtils.load_gd(_dialogue_path)
    _check("使者对话文件能加载", _dialogue != null)
    if _dialogue == null:
        return
    _check("使者对话的 hero uid 对得上", _dialogue.get_hero_uid() == EconomyJoinConstants.ENVOY_HERO_UID)

    # 走注册表那条路：mod_ 队长的对话就是从这里取
    var _by_uid: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(EconomyJoinConstants.ENVOY_HERO_UID)
    _check("注册表里的使者对话拿得到（对话脚本崩点）", _by_uid != null)

    var _template: Dictionary = _dialogue.get_current_dialogue_template()
    _check("使者对话有模板", not _template.is_empty())
    _check("使者对话开场是说一句", int(_template.get("step_type", -1)) == DialogueConstants.STEP_TYPE_ENUM.DIALOG)
    _check("使者对话把 stage 推到 3",
        EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_ENVOY_VISITED,
        "实际 " + str(EconomyJoinUtils.get_stage()))

    # 再点一次对话也不会乱跳（已经不是 stage 2 了）
    _dialogue.get_current_dialogue_template()
    _check("重复对话不会改阶段", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_ENVOY_VISITED)

    # 过一天：使者队被回收
    _pass_one_day()
    _check("使者队被回收", EconomyJoinUtils.find_envoy_team() == null)
    _check("回收后任务线记录清空",
        str(EconomyJoinUtils.get_quest_data()[EconomyJoinConstants.FIELD_ENVOY_TEAM_UID]) == "")
    _check("回收后 stage 还是 3", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_ENVOY_VISITED)


# 9. 存档写进去再读回来一致
func _test_save_roundtrip() -> void :
    var _before: Dictionary = EconomyJoinUtils.get_quest_data().duplicate(true)
    var _stage_before: int = EconomyJoinUtils.get_stage()
    var _country_before: String = EconomyJoinUtils.get_country()
    var _ids_before: Array = EconomyJoinUtils.get_bounty_ids()

    var _save: Dictionary = {
        "system_counter": WSData.system_counter,
        "player_data": WSData.player_data,
        "economy_data": WSData.economy_data,
    }
    WSData.economy_data = {}
    WSData.load_save_data(_save)

    var _after: Dictionary = EconomyJoinUtils.get_quest_data()
    _check("读档后 stage 一致", EconomyJoinUtils.get_stage() == _stage_before,
        str(_stage_before) + " vs " + str(EconomyJoinUtils.get_stage()))
    _check("读档后 country 一致", EconomyJoinUtils.get_country() == _country_before)
    _check("读档后三条 bounty_ids 一致", str(EconomyJoinUtils.get_bounty_ids()) == str(_ids_before),
        str(_ids_before) + " vs " + str(EconomyJoinUtils.get_bounty_ids()))
    _check("读档后还是三条", EconomyJoinUtils.get_bounty_ids().size() == EconomyJoinConstants.BOUNTY_COUNT)
    var _same: bool = true
    for _key: String in _before.keys():
        if str(_before.get(_key, "")) != str(_after.get(_key, "")):
            _same = false
            printerr("    字段不一致: ", _key, " 前 ", str(_before.get(_key, "")), " 后 ", str(_after.get(_key, "")))
    _check("读档后 join_quest 每个字段都一致", _same)


# 11. 互审要改的几条：追踪详情、老存档一条就算数、打掉的被裁剪也不补发、回撤放掉刷新位
func _test_review_fix_cases() -> void :
    # (a) 追踪详情第三段是方位和路程，不是「三伙强盗都打掉了」
    _reset_state(1000, 3.0)
    _set_reputation(REPUTATION_ENOUGH)
    _check("互审用例：能重新开始任务线", EconomyJoinUtils.try_start())
    var _first: Dictionary = EconomyJoinUtils.get_quest_bounty(0)
    if _first.is_empty():
        _check("互审用例：第一条悬赏在", false)
        return
    var _track_id: String = str(_first.get(EconomyBountyConstants.FIELD_TRACK_ID, ""))
    var _detail_found: String = ""
    var _has_done_tip: bool = false
    for _target: Dictionary in EconomyTrackUtils.get_active_targets():
        var _detail: String = str(_target.get(EconomyTrackConstants.FIELD_DETAIL, ""))
        if str(_target.get(EconomyTrackConstants.FIELD_ID, "")) == _track_id:
            _detail_found = _detail
        if _detail.find("三伙强盗都打掉了") >= 0:
            _has_done_tip = true
    _check("任务线那条追踪目标在", _detail_found != "", _track_id)
    _check(
        "追踪详情第三段是方位和路程", 
        _detail_found.find("三伙强盗都打掉了") < 0 and (_detail_found.find("约") >= 0 or _detail_found.find("附近") >= 0), 
        _detail_found
    )
    _check(
        "详情里的方位和现在算的一致", 
        _detail_found.find(EconomyBountyUtils._get_track_where_text(_first)) >= 0, 
        "详情 " + _detail_found + " 现在 " + EconomyBountyUtils._get_track_where_text(_first)
    )
    _check("追踪详情里没有「三伙强盗都打掉了」", not _has_done_tip)

    # (b) 老存档：已经发出去的那一条就算数，不补发；打掉这一条就推进
    _reset_state(1000, 3.0)
    var _country: String = WSCountryData.COUNTRY_NAME_ENUM.EDRAS
    var _legacy_bounty: Dictionary = EconomyJoinUtils._make_quest_bounty(_country, 0)
    _check("互审用例：造出老存档那条悬赏", not _legacy_bounty.is_empty())
    if _legacy_bounty.is_empty():
        return
    _legacy_bounty.erase(EconomyJoinConstants.FIELD_IS_JOIN_QUEST)
    _legacy_bounty.erase(EconomyBountyConstants.FIELD_TRACK_ID)
    EconomyBountyUtils.get_bounty_list().append(_legacy_bounty)
    _check(
        "互审用例：老存档那条的队伍上了场", 
        EconomyBountyUtils.ensure_team_on_map(_legacy_bounty, float(EconomyJoinConstants.BOUNTY_SPAWN_DISTANCE_LIST[0]))
    )
    WSData.economy_data[EconomyJoinConstants.KEY_JOIN_QUEST] = {
        "stage": EconomyJoinConstants.STAGE_BOUNTY, 
        "country": _country, 
        "bounty_id": str(_legacy_bounty.get(EconomyBountyConstants.FIELD_ID, "")), 
    }
    _check("老存档迁成一条", EconomyJoinUtils.get_bounty_ids().size() == 1, str(EconomyJoinUtils.get_bounty_ids()))
    _check(
        "老存档标记成一条就算数", 
        bool(EconomyJoinUtils.get_quest_data().get(EconomyJoinConstants.FIELD_LEGACY_SINGLE, false))
    )
    _pass_one_day()
    _check(
        "老存档过一天不补发", 
        EconomyJoinUtils.get_bounty_ids().size() == 1 and EconomyBountyUtils.get_bounty_list().size() == 1, 
        str(EconomyJoinUtils.get_bounty_ids())
    )
    _check(
        "老存档那条补上了任务线标记", 
        bool(EconomyJoinUtils.get_quest_bounty(0).get(EconomyJoinConstants.FIELD_IS_JOIN_QUEST, false))
    )
    _check(
        "老存档那条补上了追踪目标", 
        str(EconomyJoinUtils.get_quest_bounty(0).get(EconomyBountyConstants.FIELD_TRACK_ID, "")) != ""
    )
    _check("老存档没打完不推进", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY)
    var _legacy_done: int = EconomyBountyUtils.on_player_battle_victory([
        EconomyBountyUtils.get_spawn_code(_legacy_bounty)
    ])
    _check("老存档那条打掉了", _legacy_done == 1, "实际 " + str(_legacy_done))
    _pass_one_day()
    _check(
        "老存档打掉这一条就推进", 
        EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY_DONE, 
        "实际 " + str(EconomyJoinUtils.get_stage())
    )

    # (c) 打掉的那条被历史裁剪掉了也不补发
    _reset_state(1000, 3.0)
    _set_reputation(REPUTATION_ENOUGH)
    _check("互审用例：裁剪用例能开始", EconomyJoinUtils.try_start())
    var _id_0: String = str(EconomyJoinUtils.get_bounty_ids()[0])
    var _legacy_flag: bool = bool(EconomyJoinUtils.get_quest_data().get(EconomyJoinConstants.FIELD_LEGACY_SINGLE, true))
    _check("新开的任务线不是老存档", not _legacy_flag)
    EconomyBountyUtils.on_player_battle_victory([EconomyBountyUtils.get_spawn_code(EconomyJoinUtils.get_quest_bounty(0))])
    _pass_one_day()
    _check("打掉一条后不推进", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY)
    var _done_ids: Array = EconomyJoinUtils.get_quest_data().get(EconomyJoinConstants.FIELD_BOUNTY_DONE_IDS, [])
    _check("打掉的那条记进了任务线", _done_ids.has(_id_0), str(_done_ids))
    var _list: Array = EconomyBountyUtils.get_bounty_list()
    for _i in range(_list.size() - 1, -1, -1):
        if str(_list[_i].get(EconomyBountyConstants.FIELD_ID, "")) == _id_0:
            _list.remove_at(_i)
    var _size_before: int = _list.size()
    _pass_one_day()
    _check(
        "被裁剪的那条不补发", 
        EconomyBountyUtils.get_bounty_list().size() == _size_before
        and EconomyJoinUtils.get_bounty_ids().size() == EconomyJoinConstants.BOUNTY_COUNT, 
        str(EconomyJoinUtils.get_bounty_ids())
    )
    _check("被裁剪的那条还算打过", EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY)
    var _rest: Array = []
    for _index in range(1, EconomyJoinConstants.BOUNTY_COUNT):
        _rest.append(EconomyBountyUtils.get_spawn_code(EconomyJoinUtils.get_quest_bounty(_index)))
    var _done_rest: int = EconomyBountyUtils.on_player_battle_victory(_rest)
    _check("剩下两条打掉了", _done_rest == 2, "实际 " + str(_done_rest))
    _pass_one_day()
    _check(
        "三条都算打过就推进", 
        EconomyJoinUtils.get_stage() == EconomyJoinConstants.STAGE_BOUNTY_DONE, 
        "实际 " + str(EconomyJoinUtils.get_stage())
    )

    # (d) 回撤时放掉队伍占的刷新位
    _reset_state(1000, 3.0)
    var _rb_bounty: Dictionary = EconomyJoinUtils._make_quest_bounty(WSCountryData.COUNTRY_NAME_ENUM.EDRAS, 0)
    if not _rb_bounty.is_empty():
        EconomyBountyUtils.get_bounty_list().append(_rb_bounty)
        var _rb_spawn: String = EconomyBountyUtils.get_spawn_code(_rb_bounty)
        EconomyBountyUtils.ensure_team_on_map(_rb_bounty, float(EconomyJoinConstants.BOUNTY_SPAWN_DISTANCE_LIST[0]))
        GlobalNpcTeamData.spawn_trigger_power_value_data[_rb_spawn] = {"is_team_exist": true}
        _check("回撤前刷新位在", GlobalNpcTeamData.spawn_trigger_power_value_data.has(_rb_spawn))
        EconomyJoinUtils._rollback_bounties([_rb_bounty])
        _check("回撤后刷新位放掉了", not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_rb_spawn))
        _check(
            "回撤后列表里没有这条", 
            EconomyBountyUtils.get_bounty_by_id(str(_rb_bounty.get(EconomyBountyConstants.FIELD_ID, ""))).is_empty()
        )
    else:
        _check("互审用例：造出回撤用的悬赏", false)

    _reset_state(1000, 3.0)
