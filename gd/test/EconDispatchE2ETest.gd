# 经营支柱 M7 第 5 步: 派遣端到端实测
#
# 在真大地图里跑真链路（不用假对象、不手造结算）：
#   1. 任命分队长 + 分兵 10 人（走原版对话薄封装 DialogueCustomUtils，和玩家点菜单一样）
#   2. 派押运：分队真的在走（位置在变）、到城、钱包增加、账本「其他收入」多一笔
#   3. 真 get_save_data() 里有差事和分队；JSON 往返 + load_save_data 后还在
#   4. 强制删掉分队节点 → 差事结束、且不多付钱
#   5. 守店 20 天付 400
#   6. 取消守店按已到店天数付
#   7. 分队走到城边不进城、不卡住（真走到城边；ARRIVE_RADIUS 不够就改成 650 重跑）
#   8. 清剿：最弱分队点清剿 → 不派出、匪队已撤、钱没动；强分队照常派出
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconDispatchE2ETest.tscn
#
# 世界时钟停掉，天数由测试手动推（照 gd/test/EconHireE2ETest.gd 的公共约定）；
# 但每天推完照样跑真每日链 _on_mw_clock_and_day_light_controller_to_day_sign()，
# 队伍状态机是真的在走（所以押运那一段能真的走到城）。
extends Node

const SOLDIER_UID: String = "regular_soldier_0039"
# 最弱的兵种：1 星沙鲁克民兵（战力 12）
const WEAK_SOLDIER_UID: String = "regular_soldier_0030"
const SQUAD_SOLDIER_COUNT: int = 10
const PLAYER_SOLDIER_COUNT: int = 14
# 分队长用一个真实的野生英雄（原版对话里 hire_hero_success 就是它）
const SQUAD_HERO_UID: String = "wild_hero_0001"

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _squad_node = null
var _squad_uid: String = ""
var _city_code_list: Array = []
var _village_code_list: Array = []
var _shop_code: String = ""
# 真走到城边用掉的天数（给报告看）
var _walk_day_count: int = 0


func _ready() -> void :
    await _setup_world()
    if _mworld == null:
        print("ECON_DISPATCH_E2E_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    await _test_appoint_and_split()
    await _test_escort_walk_and_settle()
    _test_save_roundtrip()
    await _test_node_deleted()
    await _test_guard_20_days()
    await _test_guard_cancel()
    await _test_escort_expire()
    _test_clear_power_check()

    print("ECON_DISPATCH_E2E_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 搭一个真实的大地图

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
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    # 只停世界时钟，不 stop() 整棵树（队伍状态机要走）
    _mworld.mw_clock_and_day_light_controller_node.stop()
    # MWorldScene 初始化后会 stop() 把整棵树 paused；不解除暂停，队伍状态机的
    # _physics_process 不会跑，分队就永远停在原地（照 EconDispatchRaidTest 的做法）
    get_tree().paused = false

    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.CITY
    ):
        if GlobalLocationData.get_location_point(_location_code) != Vector2.ZERO:
            _city_code_list.append(_location_code)
    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
    ):
        if GlobalLocationData.get_location_point(_location_code) != Vector2.ZERO:
            _village_code_list.append(_location_code)
    _check("找到城", _city_code_list.size() >= 4, "实际 " + str(_city_code_list.size()))
    _check("找到村", not _village_code_list.is_empty(), str(_village_code_list.size()))

    _reset_economy_data()

    # 真实的加兵 / 加英雄接口（会补全士兵字段，不手造残缺字典）
    for _index in range(PLAYER_SOLDIER_COUNT):
        WSData.add_soldier([SoldierUtils.generate_repair_simple_json(SOLDIER_UID)])
    WSData.add_hero(SQUAD_HERO_UID)
    _check("玩家队伍里有分队长这个英雄",
        WSData.has_hero_in_team(SQUAD_HERO_UID))
    _check("玩家队伍里的兵够分 10 个",
        WSData.player_data.team.size() >= PLAYER_SOLDIER_COUNT + 1,
        str(WSData.player_data.team.size()))

    # 守店要自己的货铺
    for _code: String in _city_code_list:
        var _result: Dictionary = EconomyShopUtils.rent(_code)
        if bool(_result.get("ok", false)):
            _shop_code = _code
            break
    _check("租到一家货铺（守店要用）", _shop_code != "")
    WSData.refresh_wages()


# 每次测一件事之前把经营数据和钱恢复到干净状态（钱照公共约定走 update_money）
func _reset_economy_data(_money: int = 100000) -> void :
    # 货铺是租来的固定资产，清经营数据时不能一起清掉（守店要靠它）
    var _shops: Dictionary = WSData.economy_data.get(
        EconomyShopConstants.DATA_KEY_SHOPS, {}
    ).duplicate(true)
    WSData.economy_data = {}
    if not _shops.is_empty():
        WSData.economy_data[EconomyShopConstants.DATA_KEY_SHOPS] = _shops
    # 小商人执照：押运的门槛
    WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 1, "bought_day": 0}
    WSData.system_counter = 1.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    var _money_now: int = WSData.get_player_money()
    WSData.update_money(_money - _money_now, false)


func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


func _wage_now() -> int:
    return int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_WAGE, 0))


func _other_income_now() -> int:
    return int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))


func _count_message(_keyword: String) -> int:
    var _count: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains(_keyword):
            _count += 1
    return _count


func _frames(_count: int) -> void :
    for _index in range(_count):
        await get_tree().physics_frame


# ------------------------------------------------------------------ 1. 任命 + 分兵

func _test_appoint_and_split() -> void :
    var _hero_list: Array = DialogueCustomUtils.get_appointable_hero_list()
    var _appointable: bool = false
    for _entry in _hero_list:
        if _entry is Dictionary and str(_entry.get("uid", "")) == SQUAD_HERO_UID:
            _appointable = true
    _check("分队长在「可任命英雄」列表里", _appointable, str(_hero_list))

    # 和玩家点对话一样：选英雄 → 选兵种 10 人
    DialogueCustomUtils.select_hero_for_appointment(SQUAD_HERO_UID)
    DialogueCustomUtils.appoint_selected_hero_with_soldier(SOLDIER_UID, SQUAD_SOLDIER_COUNT)

    _squad_node = EconomyDispatchUtils.get_hero_team_node(SQUAD_HERO_UID)
    _check("任命后分队节点出来了", _squad_node != null)
    if _squad_node == null:
        return
    _squad_uid = str(_squad_node.json.get("uid", ""))
    _check("分兵 10 人", EconomyDispatchUtils.count_soldiers(_squad_node) == SQUAD_SOLDIER_COUNT,
        str(EconomyDispatchUtils.count_soldiers(_squad_node)))
    # 任命标记有两处：主队英雄条目上的 is_appointed_leader、分队 json 上的 appointed_leader_uid。
    # 分兵后英雄条目已经搬进分队，主队那份可能查不到，所以按分队 json 断言（真实字段）。
    _check("分队长记着 is_appointed_leader",
        str(_squad_node.json.get("appointed_leader_uid", "")) == SQUAD_HERO_UID,
        str(_squad_node.json.get("appointed_leader_uid", "")))
    _check("分队战力 > 0", _squad_node.get_combat_power() > 0,
        str(_squad_node.get_combat_power()))


# ------------------------------------------------------------------ 2. 押运：真走到城、结算

func _test_escort_walk_and_settle() -> void :
    _reset_economy_data()
    var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
    _check("押运有可选的城", not _option_list.is_empty(), str(_option_list.size()))
    if _option_list.is_empty():
        return
    var _option: Dictionary = _option_list[0]
    var _location_code: String = str(_option.get("location_code", ""))
    var _city_name: String = LocationUtils.get_location_name_by_location_code(_location_code)
    var _reward: int = int(_option.get("reward", 0))
    var _target: Vector2 = GlobalLocationData.get_location_point(_location_code)
    print("  [押运] 目标 ", _city_name, " 路程 ", _option.get("travel_days", 0),
        " 天，赏金 ", _reward, "，直线距离 ", int(_squad_node.global_position.distance_to(_target)))

    # 真的从对话入口派出去
    DialogueCustomUtils.econ_dispatch_start(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
    )
    _check("押运派出成功", EconomyDispatchUtils.has_active_dispatch())
    var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
    _check("差事种类是押运",
        str(_dispatch.get(EconomyDispatchConstants.FIELD_KIND, ""))
                == EconomyDispatchConstants.KIND_ESCORT)
    _check("巡逻中心 = 目标城",
        Vector2(_squad_node.json.get("behavior_data", {}).get(
                "patrol_origin_position", Vector2.ZERO)).distance_to(_target) < 1.0,
        str(_squad_node.json.get("behavior_data", {}).get("patrol_origin_position")))
    _check("出发消息带分队长名字",
        _count_message(EconomyDispatchUtils.get_leader_name(SQUAD_HERO_UID, _squad_node)
                + " 的分队出发押运了") == 1,
        str(_count_message("的分队出发押运了")))

    # 分队位置真的在变（物理帧在走，不是摆着不动）
    var _start_position: Vector2 = _squad_node.global_position
    var _moved: bool = false
    var _distance_list: Array = []
    for _index in range(240):
        await _frames(1)
        var _distance: float = _squad_node.global_position.distance_to(_start_position)
        if _index % 40 == 0:
            _distance_list.append(int(_distance))
        if _distance > 60.0:
            _moved = true
            break
    _check("派出后分队位置真的在变", _moved,
        "离开起点 " + str(_distance_list) + " 像素")
    print("  [押运] 走了 240 帧，离开起点 ", int(_squad_node.global_position.distance_to(_start_position)),
        " 像素（采样 ", _distance_list, "）")

    # 一路走到城边：每天推一次天数，中间让物理帧跑，看它真的靠近城
    var _money_before: int = WSData.get_player_money()
    var _other_before: int = _other_income_now()
    var _due_day: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0))
    var _arrived_day: int = -1
    var _closest: float = 999999.0
    _walk_day_count = 0
    for _day in range(2, _due_day + 1):
        _walk_day_count += 1
        # 一天 30 秒游戏时间；这里按需要跑帧，最多 1800 帧（30 秒 × 60）
        for _step in range(30):
            await _frames(60)
            var _distance: float = _squad_node.global_position.distance_to(_target)
            if _distance < _closest:
                _closest = _distance
            if _distance <= EconomyDispatchConstants.ARRIVE_RADIUS:
                break
        _pass_day(_day)
        if not EconomyDispatchUtils.has_active_dispatch():
            _arrived_day = _day
            break
    var _finished: Array = EconomyDispatchUtils.get_finished_dispatch_list()
    _check("押运在期限内结算了", not _finished.is_empty() and _arrived_day > 0,
        "第 " + str(_arrived_day) + " 天，最近距离 " + str(int(_closest)))
    _check("结算状态是 done",
        not _finished.is_empty()
                and str(_finished[0].get(EconomyDispatchConstants.FIELD_STATUS, ""))
                == EconomyDispatchConstants.STATUS_DONE,
        str(_finished[0]) if not _finished.is_empty() else "")
    print("  [押运] 第 ", _arrived_day, " 天到城结算，走了 ", _walk_day_count,
        " 天，最近距离 ", int(_closest), " 像素（ARRIVE_RADIUS ",
        EconomyDispatchConstants.ARRIVE_RADIUS, "）")

    # 到城那天：钱包增加、账本「其他收入」多一笔
    var _paid: int = int(_finished[0].get(EconomyDispatchConstants.FIELD_PAID, 0)) \
            if not _finished.is_empty() else 0
    _check("实付 = 锁定的赏金", _paid == _reward, str(_paid) + " / " + str(_reward))
    _check("钱包增加了（赏金到账）", WSData.get_player_money() - _money_before >= _paid,
        str(WSData.get_player_money() - _money_before))
    _check("账本「其他收入」多了一笔",
        _other_income_now() - _other_before >= _paid,
        str(_other_income_now() - _other_before) + " / 应 >= " + str(_paid))
    _check("发了「押运到了」消息", _count_message("押运到") >= 1,
        str(_count_message("押运到")))
    _check("分队没被城吃掉（节点还在）", EconomyDispatchUtils.is_node_alive(_squad_node))
    _check("分队不在城中心（不进城，在城边巡逻）",
        _squad_node.global_position.distance_to(_target) > 1.0,
        str(_squad_node.global_position.distance_to(_target)))


# ------------------------------------------------------------------ 3. 存档往返

func _test_save_roundtrip() -> void :
    # 先派一件差事，存档里才有东西
    _reset_economy_data()
    var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
    if _option_list.is_empty():
        _check("存档往返：有可押运的城", false)
        return
    var _location_code: String = str(_option_list[0].get("location_code", ""))
    EconomyDispatchUtils.start_dispatch(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
    )
    _check("存档往返：差事派出去了", EconomyDispatchUtils.has_active_dispatch())

    var _save: Dictionary = WSData.get_save_data()
    _check("真 get_save_data() 里有 economy_data", _save.has("economy_data"))
    var _saved_economy = _save.get("economy_data", {})
    _check("存档里有差事记录",
        _saved_economy is Dictionary
                and _saved_economy.get(EconomyDispatchConstants.KEY_DISPATCHES, null) is Array
                and _saved_economy.get(EconomyDispatchConstants.KEY_DISPATCHES).size() == 1,
        str(_saved_economy.get(EconomyDispatchConstants.KEY_DISPATCHES, null)))
    var _saved_other = _save.get("other_team_data", {})
    _check("存档里有分队", _saved_other is Dictionary and _saved_other.has(_squad_uid),
        str(_saved_other.keys()) if _saved_other is Dictionary else "")
    var _track_row_before: String = EconomyDispatchUtils.get_track_row_text()
    _check("存档前追踪行有字", _track_row_before != "", _track_row_before)

    # 走真存档文件的格式：JSON 往返
    var _json_text: String = JSON.stringify(_save)
    var _parsed = JSON.parse_string(_json_text)
    _check("存档能 JSON 往返", _parsed is Dictionary)
    if not (_parsed is Dictionary):
        return
    WSData.economy_data = {}
    WSData.load_save_data(_parsed)
    WSData.refresh_field_wages()

    _check("读档后差事还在",
        EconomyDispatchUtils.has_active_dispatch(),
        str(EconomyDispatchUtils.get_dispatch_list()))
    _check("读档后追踪行一样",
        EconomyDispatchUtils.get_track_row_text() == _track_row_before,
        EconomyDispatchUtils.get_track_row_text() + " / " + _track_row_before)
    _check("读档后分队数据还在（other_team_data）",
        WSData.other_team_data.has(_squad_uid), str(WSData.other_team_data.keys()))
    # 收尾：取消，别把差事带进下一段
    EconomyDispatchUtils.cancel_dispatch(SQUAD_HERO_UID)
    _check("存档往返收尾：差事取消掉了", not EconomyDispatchUtils.has_active_dispatch())


# ------------------------------------------------------------------ 4. 强制删掉分队节点

func _test_node_deleted() -> void :
    _reset_economy_data()
    # 守店到店 4 天，再删节点：只该按 4 天付 80，不能按 20 天付 400
    if _shop_code == "":
        _check("删节点：有货铺", false)
        return
    _create_squad_at(GlobalLocationData.get_location_point(_shop_code))
    EconomyDispatchUtils.start_dispatch(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD, _shop_code
    )
    _check("删节点：守店派出去了", EconomyDispatchUtils.has_active_dispatch())
    for _day in range(2, 6):
        _pass_day(_day)
    var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
    var _guard_days: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_GUARD_DAYS, 0))
    _check("删节点：到店 4 天", _guard_days == 4, str(_guard_days))

    var _money_before: int = WSData.get_player_money()
    # 强制删掉分队节点（和原版战败归队 / 被灭同一个结果）
    # 原版删队会先清 WSData.team_node_info（MWTeam.delete），这里补上，不然留悬空引用
    if _squad_uid != "":
        WSData.delete_team_data(_squad_uid)
    _squad_node.queue_free()
    await _frames(3)
    _squad_node = null
    _squad_uid = ""
    _pass_day(7)
    var _paid: int = WSData.get_player_money() - _money_before
    _check("删节点：差事结束了", not EconomyDispatchUtils.has_active_dispatch())
    _check("删节点：按已到店天数付（80）", _paid == 4 * EconomyDispatchConstants.GUARD_REWARD_PER_DAY,
        str(_paid))
    _check("删节点：没有多付钱（不是 400）",
        _paid < EconomyDispatchConstants.GUARD_REWARD_PER_DAY
                * EconomyDispatchConstants.GUARD_TERM_DAYS,
        str(_paid))
    var _finished: Array = EconomyDispatchUtils.get_finished_dispatch_list()
    _check("删节点：差事状态 failed",
        not _finished.is_empty()
                and str(_finished[0].get(EconomyDispatchConstants.FIELD_STATUS, ""))
                == EconomyDispatchConstants.STATUS_FAILED,
        str(_finished[0]) if not _finished.is_empty() else "")
    _check("删节点：发了「到此为止」或「不见了」",
        _count_message("到此为止") + _count_message("不见了") >= 1,
        str(_count_message("到此为止")) + "/" + str(_count_message("不见了")))


# ------------------------------------------------------------------ 5. 守店 20 天付 400

func _test_guard_20_days() -> void :
    _reset_economy_data()
    _create_squad_at(GlobalLocationData.get_location_point(_shop_code))
    var _option_list: Array = EconomyDispatchUtils.get_guard_options(SQUAD_HERO_UID)
    _check("守店有可选的城", not _option_list.is_empty(), str(_option_list.size()))
    # 诊断：守店派出被拒时看清是「铺没了」「不在最近 3 个城」还是「别的原因」
    var _codes: Array = []
    for _option in _option_list:
        _codes.append(str(_option.get("location_code", "")))
    print("  [守店] 铺=", _shop_code, " has_shop=", EconomyShopUtils.has_shop(_shop_code),
        " 分队位置=", _squad_node.global_position if _squad_node != null else Vector2.ZERO,
        " 可选=", _codes, " block=", EconomyDispatchUtils.get_block_reason(
            SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD))
    if _option_list.is_empty():
        return
    var _money_before: int = WSData.get_player_money()
    var _other_before: int = _other_income_now()
    # 推 20 天必然付一次军饷，钱包会因此变少；军饷金额问游戏自己的接口，不写死
    var _wage_expected: int = WSData.get_total_wages_interval() + WSData.get_unpaid_wages()
    var _wage_before: int = _wage_now()
    DialogueCustomUtils.econ_dispatch_start(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD, _shop_code
    )
    _check("守店派出去了", EconomyDispatchUtils.has_active_dispatch())
    # 站在城里不动，推满 20 天
    for _day in range(2, 2 + EconomyDispatchConstants.GUARD_TERM_DAYS + 1):
        _pass_day(_day)
    var _finished: Array = EconomyDispatchUtils.get_finished_dispatch_list()
    _check("守店 20 天结算了", not _finished.is_empty())
    if _finished.is_empty():
        return
    var _paid: int = int(_finished[0].get(EconomyDispatchConstants.FIELD_PAID, 0))
    _check("守店 20 天付 400",
        _paid == EconomyDispatchConstants.GUARD_REWARD_PER_DAY
                * EconomyDispatchConstants.GUARD_TERM_DAYS,
        str(_paid))
    # 钱包净变化 = 赏金 400 − 这 20 天里照常扣的军饷（推 20 天必然付一次军饷，账本里记在 wage）
    var _wallet_delta: int = WSData.get_player_money() - _money_before
    var _wage_delta: int = _wage_now() - _wage_before
    _check("守店 20 天钱包 = 赏金 − 军饷",
        _wallet_delta == _paid - _wage_expected,
        str(_wallet_delta) + " vs " + str(_paid) + " - " + str(_wage_expected)
                + "（本周期账本 wage " + str(_wage_delta) + "）")
    _check("守店 20 天账本「其他收入」+400",
        _other_income_now() - _other_before >= _paid,
        str(_other_income_now() - _other_before))
    _check("守店状态 done",
        str(_finished[0].get(EconomyDispatchConstants.FIELD_STATUS, ""))
                == EconomyDispatchConstants.STATUS_DONE)


# ------------------------------------------------------------------ 6. 取消守店按天数付

func _test_guard_cancel() -> void :
    _reset_economy_data()
    _create_squad_at(GlobalLocationData.get_location_point(_shop_code))
    var _money_before: int = WSData.get_player_money()
    DialogueCustomUtils.econ_dispatch_start(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD, _shop_code
    )
    _check("取消守店：派出去了", EconomyDispatchUtils.has_active_dispatch())
    # 到店 6 天再取消
    for _day in range(2, 8):
        _pass_day(_day)
    var _position_before: Vector2 = _squad_node.global_position
    # 对话里的 custom_func 只认 void，这里用数据层接口拿返回的实付（同一套逻辑）
    var _cancel: Dictionary = EconomyDispatchUtils.cancel_dispatch(SQUAD_HERO_UID)
    var _paid: int = WSData.get_player_money() - _money_before
    _check("取消守店按天数付（6 天 = 120）",
        _paid == 6 * EconomyDispatchConstants.GUARD_REWARD_PER_DAY, str(_paid))
    _check("取消后差事结束", not EconomyDispatchUtils.has_active_dispatch())
    var _finished: Array = EconomyDispatchUtils.get_finished_dispatch_list()
    _check("取消后状态是 cancelled",
        not _finished.is_empty()
                and str(_finished[0].get(EconomyDispatchConstants.FIELD_STATUS, ""))
                == EconomyDispatchConstants.STATUS_CANCELLED,
        str(_finished[0]) if not _finished.is_empty() else "")
    _check("取消后巡逻中心 = 分队当前位置",
        Vector2(_squad_node.json.get("behavior_data", {}).get(
                "patrol_origin_position", Vector2.ZERO)).distance_to(_position_before) < 1.0,
        str(_squad_node.json.get("behavior_data", {}).get("patrol_origin_position")))
    _check("取消后追踪行空掉", EconomyDispatchUtils.get_track_row_text() == "",
        EconomyDispatchUtils.get_track_row_text())


# ------------------------------------------------------------------ 7. 押运到期作废：分队留在原地

# 定稿 2.1「差事结束后分队留在原地照旧巡逻」：到期作废后巡逻中心不该还是目标城
func _test_escort_expire() -> void :
    _reset_economy_data()
    _create_squad_at(GlobalLocationData.get_location_point(_city_code_list[0]))
    var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
    _check("到期作废：有可押运的城", not _option_list.is_empty(), str(_option_list.size()))
    if _option_list.is_empty():
        return
    # 挑最远的那座城：保证到期那天还没走到（不然测的就是到城结算）
    var _farthest: Dictionary = _option_list[0]
    var _farthest_distance: float = -1.0
    for _option in _option_list:
        var _point: Vector2 = GlobalLocationData.get_location_point(
                str(_option.get("location_code", "")))
        var _distance: float = _squad_node.global_position.distance_to(_point)
        if _distance > _farthest_distance:
            _farthest_distance = _distance
            _farthest = _option
    var _location_code: String = str(_farthest.get("location_code", ""))
    var _target: Vector2 = GlobalLocationData.get_location_point(_location_code)
    EconomyDispatchUtils.start_dispatch(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
    )
    _check("到期作废：押运派出去了", EconomyDispatchUtils.has_active_dispatch())
    if not EconomyDispatchUtils.has_active_dispatch():
        return
    var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
    var _due_day: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0))
    _check("到期作废：到期前还没到城",
        _squad_node.global_position.distance_to(_target)
                > EconomyDispatchConstants.ARRIVE_RADIUS,
        str(int(_squad_node.global_position.distance_to(_target))))
    var _money_before: int = WSData.get_player_money()
    var _position_before: Vector2 = _squad_node.global_position
    _pass_day(_due_day)
    var _finished: Array = EconomyDispatchUtils.get_finished_dispatch_list()
    _check("到期作废：差事结束了", not EconomyDispatchUtils.has_active_dispatch())
    _check("到期作废：状态是 failed",
        not _finished.is_empty()
                and str(_finished[0].get(EconomyDispatchConstants.FIELD_STATUS, ""))
                == EconomyDispatchConstants.STATUS_FAILED,
        str(_finished[0]) if not _finished.is_empty() else "")
    _check("到期作废：没付钱",
        (not _finished.is_empty()
                and int(_finished[0].get(EconomyDispatchConstants.FIELD_PAID, 0)) == 0)
                and WSData.get_player_money() <= _money_before,
        str(_money_before) + " -> " + str(WSData.get_player_money()))
    _check("到期作废：发了「货没押到」消息", _count_message("货没押到") >= 1,
        str(_count_message("货没押到")))
    _check("到期作废：巡逻中心 = 分队当前位置",
        Vector2(_squad_node.json.get("behavior_data", {}).get(
                "patrol_origin_position", Vector2.ZERO)).distance_to(_position_before) < 1.0,
        str(_squad_node.json.get("behavior_data", {}).get("patrol_origin_position"))
                + " / 分队 " + str(_position_before))


# ------------------------------------------------------------------ 8. 清剿：最弱分队 / 强分队

# 挑一个「村旁有野外刷怪区」的村：spawn_gang 取不到刷怪区就会失败
func _pick_clear_village() -> String:
    for _code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
    ):
        var _point: Vector2 = GlobalLocationData.get_location_point(str(_code))
        if _point == Vector2.ZERO:
            continue
        var _gang_point: Vector2 = EconomyBountyUtils.get_near_location_position(
            _mworld, str(_code)
        )
        if _gang_point == Vector2.ZERO:
            continue
        if EconomyBountyUtils._get_nearest_wild_area_name(_gang_point) == "":
            continue
        return str(_code)
    return ""

func _test_clear_power_check() -> void :
    _reset_economy_data()
    # 清剿的目标必须同时满足两件事：在「离分队最近的 3 个村」里（start_dispatch 的 _has_option），
    # 村旁还得有野外刷怪区（spawn_gang 要它回收能量）。所以先挑一个带刷怪区的村，再把分队摆到村口。
    var _village_code: String = _pick_clear_village()
    _check("清剿：找到带刷怪区的村", _village_code != "", _village_code)
    if _village_code == "":
        return
    var _village_point: Vector2 = GlobalLocationData.get_location_point(_village_code)
    # 最弱分队：5 个 1 星民兵 + 1 英雄
    _create_squad_at(_village_point + Vector2(120.0, 0.0),
        5, WEAK_SOLDIER_UID)
    var _clear_codes: Array = []
    for _option in EconomyDispatchUtils.get_clear_options(SQUAD_HERO_UID):
        _clear_codes.append(str(_option.get("location_code", "")))
    print("  [清剿] 村=", _village_code, " 分队位置=",
        _squad_node.global_position if _squad_node != null else Vector2.ZERO,
        " 可选=", _clear_codes, " 开放=", EconomyDispatchUtils.is_raid_open(),
        " block=", EconomyDispatchUtils.get_block_reason(
            SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR))
    var _my_power: int = _squad_node.get_combat_power()
    var _money_before: int = WSData.get_player_money()
    var _team_uid_before: Array = WSData.team_node_info.keys()
    DialogueCustomUtils.econ_dispatch_start(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR, _village_code
    )
    _check("最弱分队点清剿：不派出", not EconomyDispatchUtils.has_active_dispatch())
    _check("最弱分队点清剿：钱没动", WSData.get_player_money() == _money_before,
        str(WSData.get_player_money() - _money_before))
    var _gang_left: int = 0
    for _team_uid in WSData.team_node_info.keys():
        if _team_uid_before.has(_team_uid):
            continue
        if EconomyDispatchUtils.is_node_alive(WSData.get_team_node(_team_uid)):
            _gang_left += 1
    _check("最弱分队点清剿：刷出来的匪队已撤", _gang_left == 0, str(_gang_left))
    var _fail_text: String = EconomyDispatchUtils.get_fail_text(SQUAD_HERO_UID)
    _check("最弱分队点清剿：玩家能看到说明", _fail_text.contains("打不过这伙弱匪"), _fail_text)
    print("  [清剿] 最弱分队战力 ", _my_power, "，说明：", _fail_text)

    # 强分队：10 个 5 星苍穹御鹰卫 + 1 英雄，照常派出
    _reset_economy_data()
    _create_squad_at(_village_point + Vector2(120.0, 0.0))
    var _strong_power: int = _squad_node.get_combat_power()
    DialogueCustomUtils.econ_dispatch_start(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR, _village_code
    )
    _check("强分队点清剿：照常派出", EconomyDispatchUtils.has_active_dispatch())
    var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
    var _gang_uid: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, ""))
    var _gang_node = EconomyDispatchRaidUtils.find_gang(_gang_uid)
    _check("强分队点清剿：匪队在图上", _gang_node != null)
    if _gang_node != null:
        print("  [清剿] 强分队战力 ", _strong_power, " / 匪队战力 ",
            _gang_node.get_combat_power())
        _check("强分队战力 > 匪队 × 1.2",
            float(_strong_power) > float(_gang_node.get_combat_power())
                    * EconomyDispatchConstants.CLEAR_POWER_RATIO,
            str(_strong_power) + " vs " + str(_gang_node.get_combat_power()))
    EconomyDispatchUtils.cancel_dispatch(SQUAD_HERO_UID)
    _check("清剿收尾：取消后匪队撤掉",
        EconomyDispatchRaidUtils.find_gang(_gang_uid) == null)


# ------------------------------------------------------------------ 工具

func _create_squad_at(
    _position: Vector2, _soldier_count: int = SQUAD_SOLDIER_COUNT,
    _soldier_uid: String = SOLDIER_UID
) -> void :
    if _squad_node != null and is_instance_valid(_squad_node):
        # 删节点前先清 WSData 里的队伍数据（原版 MWTeam.delete 的顺序）
        if _squad_uid != "":
            WSData.delete_team_data(_squad_uid)
        _squad_node.queue_free()
    _squad_node = null

    # 走真实的任命 + 分兵接口（把英雄从玩家队伍里分出来）
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(SQUAD_HERO_UID)
    if bool(_hero_json.get("is_appointed_leader", false)):
        DialogueCustomUtils.return_appointed_hero_to_player(SQUAD_HERO_UID)
    # 士兵不够就补（前面的分段会把兵留在分队里）
    var _have: int = 0
    for _member in WSData.player_data.team:
        if _member is Dictionary and str(_member.get("uid", "")) == _soldier_uid:
            _have += 1
    if _have < _soldier_count:
        for _index in range(_soldier_count - _have):
            WSData.add_soldier([SoldierUtils.generate_repair_simple_json(_soldier_uid)])
        # 补完兵要刷新玩家队伍信息，否则任命分兵读到的还是旧队伍（照 EconDispatchRaidTest 的做法）
        if _mworld != null and _mworld.player_team_node != null:
            _mworld.player_team_node.refresh_team_info(true)

    DialogueCustomUtils.select_hero_for_appointment(SQUAD_HERO_UID)
    DialogueCustomUtils.appoint_selected_hero_with_soldier(_soldier_uid, _soldier_count)
    _squad_node = EconomyDispatchUtils.get_hero_team_node(SQUAD_HERO_UID)
    if _squad_node == null:
        return
    _squad_uid = str(_squad_node.json.get("uid", ""))
    # 直接摆到指定位置（守店 / 清剿这两段只验结算，不验走路；走路由押运那段真走）
    # 任命接口按「士兵 uid 相同」分兵，玩家队里同 uid 的兵不够时就分不满；
    # 这里把缺的兵按同一个字段从玩家队伍搬到分队（真字段、真节点，再刷新两边），
    # 只为让守店 / 清剿这两段凑够 MIN_SOLDIERS 的兵，不改任何游戏逻辑。
    _top_up_squad(_soldier_count, _soldier_uid)
    _squad_node.global_position = _position
    _squad_node.json["position"] = _position
    print("  [分队] 建好 ", _squad_node.json.get("uid", ""), " 兵=",
        EconomyDispatchUtils.count_soldiers(_squad_node), "/", _soldier_count,
        " 玩家队兵=", WSData.player_data.team.size())


# 把玩家队伍里指定 uid 的士兵搬进分队，直到分队有 _count 个兵
func _top_up_squad(_count: int, _soldier_uid: String) -> void :
    if _squad_node == null or not is_instance_valid(_squad_node):
        return
    var _player_node = WSData.get_player_team_node()
    if _player_node == null:
        return
    # 以 WSData.player_data.team 为准（节点上的 json 可能还没同步）
    while EconomyDispatchUtils.count_soldiers(_squad_node) < _count:
        var _found: Dictionary = {}
        for _member in WSData.player_data.team:
            if not (_member is Dictionary):
                continue
            if int(_member.get("htype", BSSoldierConstants.H_TYPE_ENUM.SOLDIER)) \
                    == BSSoldierConstants.H_TYPE_ENUM.HERO:
                continue
            if str(_member.get("uid", "")) != _soldier_uid:
                continue
            _found = _member
            break
        if _found.is_empty():
            print("  [分队] 补兵停了：玩家队里没有 uid=", _soldier_uid, " 的兵")
            return
        WSData.player_data.team.erase(_found)
        _squad_node.json.team.append(_found)
    _player_node.refresh_team_info(true)
    _squad_node.refresh_team_info(true)
