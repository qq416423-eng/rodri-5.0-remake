# 第十六轮 · 队伍信息漏标脏（第二类写入点）覆盖测试 EconTeamInfoDirtyCoverageTest
#
# 背景（第十一轮性能改动）：
#   MWTeamPlayer._custom_timer_timeout 在「hp_percent >= 100 且这一 tick 士气没变
#   且队伍人数没变且 team_info_dirty 为 false」时直接 return，不调 refresh_team_info(false)。
#   跳过条件只看三个量：team_info.hp_percent、json.morale 的前后对比、json.team.size()。
#   于是 TeamInfo 读的其他输入被外部改掉时，队伍信息会一直停在旧值。
#
# TeamInfo 读的输入与本次覆盖的写入点：
#   [A] 英雄加点 → base_physical 等 → hp_max 变大（HeroUpgradeInterface._save）
#   [B] 背包重量 → 移速（WSData.save_my_goods）
#   [C] 士气 → current_morale / 移速（WSData.update_player_morale）
#   [D] 声望 → nop_limit（WSData.plus_player_reputation_value）
#   [E] 英雄技能等级 → skill_motility 等（SoldierUtils.hero_add_learn_skill_exp）
#   [F] 俘虏数 → 移速（WSData.capture_enemy）
#   [G] 背包清空 → 移速（WSData.delete_goods_count_ge）
#   [I] 招募入队 → 队伍人数（WSData.add_soldier 的 pass 分支）
#   [J] 删除俘虏 → 俘虏数（WSData.handle_deleted_capture）
#   [K] 俘虏逃跑 → 俘虏数（WSData.handle_prisoner_surrend_and_flee）
#   [H] 反向对照：什么输入都不改时，一个 tick 不许被标脏、不许重算
#
# 每段判定方式：先让定时器早退条件成立（满血 + 士气停在 base + 人数不变），
# 改输入，跑一个 _custom_timer_timeout()，然后拿 team_info 的字段
# 和「按 json 现算一份 TeamInfo」的真值对比。
#
# 跑法：
#   cd /root/workspace/rodri-r17-perf-merge && timeout 900 flock -w 600 /tmp/r16-godot.lock \
#     env GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path . res://tscn/test/EconTeamInfoDirtyCoverageTest.tscn
extends Node

const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 3
const HERO_UID: String = "wild_hero_0001"
# 赫尔加的工程锤：weight = 5 * 1.8 = 9，不是食物也不是马/车 → 只进负重
const HEAVY_GOODS_UID: String = "th_blunt_0001"
const HEAVY_GOODS_COUNT: int = 50
const BULK_GOODS_COUNT: int = 1000

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _node: MWTeamPlayer = null


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
    if _ok:
        _pass += 1
        print("PASS ", _name, " ", _detail)
    else:
        _fail += 1
        print("FAIL ", _name, " ", _detail)


func _ready() -> void:
    print("=== ECON_TEAM_INFO_DIRTY_TEST START ===")
    await _setup_world()
    if _mworld == null or _node == null:
        print("ECON_TEAM_INFO_DIRTY_TEST pass=", _pass, " fail=", _fail + 1, " (世界没起来)")
        get_tree().quit(1)
        return

    await _test_attr_point()
    _test_save_my_goods()
    _test_update_player_morale()
    _test_reputation()
    _test_skill_level()
    _test_capture_enemy()
    _test_delete_goods()
    _test_add_soldier()
    _test_handle_deleted_capture()
    _test_prisoner_flee()
    _test_no_change_stays_clean()

    print("ECON_TEAM_INFO_DIRTY_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


# ------------------------------------------------------------------ 搭真世界 + 真玩家队伍

func _setup_world() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    WSData.player_data.team.append({
        "uid": HERO_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
    })
    for _i in SOLDIER_COUNT:
        WSData.player_data.team.append({
            "uid": SOLDIER_UID,
            "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        })

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        print("[FATAL] 大地图场景加载不了")
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()
    get_tree().paused = false

    _node = WSData.get_player_team_node()
    if _node == null:
        print("[FATAL] 玩家队伍节点没建起来")
        return
    print("  世界起来了；玩家队人数 = ", _node.json.team.size(), "，英雄 uid = ", HERO_UID)


# ------------------------------------------------------------------ 公共工具

# 让 6 秒定时器的早退条件成立：满血（hp_percent 缓存 = 100）、士气停在 base、人数不变、不脏
func _settle_skip_condition() -> void:
    for _m: Dictionary in _node.json.team:
        _m.hp = SoldierUtils.get_hp_max_by_simple_json(_m)
    _node.refresh_team_info(true)
    _node.team_info.current_morale = _node.team_info.base_morale
    _node.json.morale = _node.team_info.base_morale


# 按 json 现算一份 TeamInfo，作为「队伍信息应该是什么」的真值
func _fresh(_field: String):
    var _t: TeamInfo = TeamInfo.new(_node.json, true)
    return _t.get(_field)


func _tick() -> void:
    _node._custom_timer_timeout()


func _hero_simple_json() -> Dictionary:
    for _m: Dictionary in _node.json.team:
        if str(_m.get("uid", "")) == HERO_UID:
            return _m
    return {}


func _hero_hp_max() -> int:
    var _simple: Dictionary = _hero_simple_json()
    if _simple.is_empty():
        return 0
    return SoldierUtils.get_hp_max_by_simple_json(_simple)


# 每段开头把上一段留下的东西清干净（背包、俘虏、士气、英雄技能/属性点）
func _reset_state() -> void:
    WSData.save_my_goods([])
    WSData.player_data["capture"] = []
    var _hero_json: Dictionary = SoldierUtils.get_hero_json(HERO_UID)
    _hero_json.is_busy = false
    _hero_json.attr_point = 0
    _hero_json.learn_skill = "skill_motility"
    _hero_json["exp_skill_motility"] = 0
    _hero_json["skill_motility"] = 8
    _settle_skip_condition()


# ------------------------------------------------------------------ [A] 英雄加点

func _test_attr_point() -> void:
    print("\n---- [A] 英雄加点（HeroUpgradeInterface._save）----")
    _reset_state()
    var _hero_json: Dictionary = SoldierUtils.get_hero_json(HERO_UID)
    _hero_json.attr_point = 5

    var _hp_max_before: int = _hero_hp_max()
    var _percent_before: int = int(_node.team_info.hp_percent)
    print("  加点前：hp_max = ", _hp_max_before, "，hp_percent = ", _percent_before,
        "，士气 = ", _node.json.morale, " / base = ", _node.team_info.base_morale)
    _check("[A1] 起始满血（hp_percent = 100）", _percent_before == 100, str(_percent_before))

    var _scene_res = load("res://tscn/game/interface/soldier/HeroUpgradeInterface.tscn")
    if _scene_res == null:
        _check("[A2] 加点界面场景能加载", false, "加载失败")
        return
    var _ui = _scene_res.instantiate()
    add_child(_ui)
    await get_tree().process_frame
    _ui.init(_hero_simple_json())
    var _card: PropCard = _ui.prop_root_node.get_node("PhysicalCard")
    _ui._plus_prop(1, _card)
    _ui._save()
    await get_tree().process_frame

    var _hp_max_after: int = _hero_hp_max()
    var _percent_stale: int = int(_node.team_info.hp_percent)
    print("  加点后：hp_max = ", _hp_max_after, "，team_info_dirty = ", _node.team_info_dirty,
        "，team_info.hp_percent（旧缓存）= ", _percent_stale,
        "，json 口径 = ", _fresh("hp_percent"))
    _check("[A2] 加点真的把 hp_max 变大了", _hp_max_after > _hp_max_before,
        str(_hp_max_before) + " -> " + str(_hp_max_after))
    _check("[A3] 加点后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _percent_after: int = int(_node.team_info.hp_percent)
    print("  一个 tick 后：hp_percent = ", _percent_after,
        "，json 口径 = ", _fresh("hp_percent"))
    _check("[A4] 一个 tick 内队伍信息反映新上限（不再卡 100%）", _percent_after < 100,
        str(_percent_after))
    _check("[A5] 重算值等于 json 真实口径", _percent_after == int(_fresh("hp_percent")),
        str(_percent_after) + " vs " + str(_fresh("hp_percent")))

    _ui.queue_free()


# ------------------------------------------------------------------ [B] 背包重量

func _test_save_my_goods() -> void:
    print("\n---- [B] 背包重量影响移速（WSData.save_my_goods）----")
    _reset_state()
    var _speed_before: float = float(_node.team_info.speed)
    print("  起始：speed = ", _speed_before, "，team_info_dirty = ", _node.team_info_dirty)

    var _goods: Array = []
    GoodsUtils.add_goods(_goods, HEAVY_GOODS_UID, HEAVY_GOODS_COUNT)
    WSData.save_my_goods(GoodsUtils.organize_goods(_goods))

    var _speed_stale: float = float(_node.team_info.speed)
    var _speed_truth: float = float(_fresh("speed"))
    print("  加重物 ", HEAVY_GOODS_COUNT, " 件后：team_info.speed（旧值）= ", _speed_stale,
        "，json 口径 = ", _speed_truth, "，team_info_dirty = ", _node.team_info_dirty)
    _check("[B1] 负重变了，真值移速确实下降", _speed_truth < _speed_before - 0.01,
        str(_speed_before) + " -> " + str(_speed_truth))
    _check("[B2] 改背包后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _speed_after: float = float(_node.team_info.speed)
    print("  一个 tick 后：team_info.speed = ", _speed_after)
    _check("[B3] 一个 tick 内移速反映新负重", abs(_speed_after - _fresh("speed")) < 0.01,
        str(_speed_after) + " vs " + str(_fresh("speed")))


# ------------------------------------------------------------------ [C] 士气

func _test_update_player_morale() -> void:
    print("\n---- [C] 士气直写（WSData.update_player_morale）----")
    _reset_state()
    var _base: float = float(_node.team_info.base_morale)
    var _new_morale: float = _base + 15.0
    print("  起始：current_morale = ", _node.team_info.current_morale, "，base = ", _base)

    # 士气高于 base（战斗胜利加成 / 换食物后的情况）：这一 tick 士气段加 0，早退条件成立
    WSData.update_player_morale(_new_morale)

    var _stale: float = float(_node.team_info.current_morale)
    print("  改士气到 ", _new_morale, " 后：team_info.current_morale（旧值）= ", _stale,
        "，team_info_dirty = ", _node.team_info_dirty)
    _check("[C1] 改士气后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _after: float = float(_node.team_info.current_morale)
    print("  一个 tick 后：team_info.current_morale = ", _after,
        "，json 口径 = ", _fresh("current_morale"))
    _check("[C2] 一个 tick 内士气反映新值", abs(_after - _fresh("current_morale")) < 0.01,
        str(_after) + " vs " + str(_fresh("current_morale")))


# ------------------------------------------------------------------ [D] 声望 → 人数上限

func _test_reputation() -> void:
    print("\n---- [D] 声望影响人数上限（WSData.plus_player_reputation_value）----")
    _reset_state()
    var _limit_before: int = int(_node.team_info.nop_limit)
    var _rep_before: int = WSData.get_player_reputation_value_int()
    print("  起始：声望 = ", _rep_before, "，nop_limit = ", _limit_before)

    WSData.plus_player_reputation_value(20.0)

    var _limit_stale: int = int(_node.team_info.nop_limit)
    var _limit_truth: int = int(_fresh("nop_limit"))
    print("  声望 +20 后：声望 = ", WSData.get_player_reputation_value_int(),
        "，team_info.nop_limit（旧值）= ", _limit_stale, "，json 口径 = ", _limit_truth,
        "，team_info_dirty = ", _node.team_info_dirty)
    _check("[D1] 声望涨了，真值人数上限确实变大", _limit_truth > _limit_before,
        str(_limit_before) + " -> " + str(_limit_truth))
    _check("[D2] 改声望后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _limit_after: int = int(_node.team_info.nop_limit)
    print("  一个 tick 后：team_info.nop_limit = ", _limit_after)
    _check("[D3] 一个 tick 内人数上限反映新声望", _limit_after == int(_fresh("nop_limit")),
        str(_limit_after) + " vs " + str(_fresh("nop_limit")))


# ------------------------------------------------------------------ [E] 英雄技能等级

func _test_skill_level() -> void:
    print("\n---- [E] 英雄技能等级（SoldierUtils.hero_add_learn_skill_exp）----")
    _reset_state()
    var _hero_json: Dictionary = SoldierUtils.get_hero_json(HERO_UID)
    _hero_json.learn_skill = "skill_motility"
    _hero_json["skill_motility"] = 8
    # 经验给到刚好够升一级，一次调用必然升级
    _hero_json["exp_skill_motility"] = SkillUtils.get_skill_upgrade_exp(8)

    var _skill_before: int = int(_node.team_info.skill_motility)
    # 队伍里还有玩家自带的英雄，聚合是「按等级降序加权求和」，所以测试英雄要压过它才看得出变化
    var _active_list: Array = TeamUtils.list_active_hero_prop(_node.json.team)
    print("  参与聚合的英雄数 = ", _active_list.size())
    for _prop: BSSoldierProp in _active_list:
        print("    英雄 ", _prop.uid, " skill_motility = ", _prop.get_skill_level("skill_motility"))
    print("  起始：英雄 skill_motility = ", _hero_json["skill_motility"],
        "，team_info.skill_motility = ", _skill_before,
        "，经验 = ", _hero_json["exp_skill_motility"])

    TeamUtils.player_team_add_learn_skill_exp()

    var _skill_hero: int = int(CommonUtils.get_value(_hero_json, "skill_motility", 0))
    var _skill_stale: int = int(_node.team_info.skill_motility)
    print("  学完技能后：英雄 skill_motility = ", _skill_hero,
        "，team_info.skill_motility（旧值）= ", _skill_stale,
        "，team_info_dirty = ", _node.team_info_dirty)
    _check("[E1] 英雄技能真的升了一级", _skill_hero > 8, str(_skill_hero))
    _check("[E2] 技能升级后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _skill_after: int = int(_node.team_info.skill_motility)
    print("  一个 tick 后：team_info.skill_motility = ", _skill_after,
        "，json 口径 = ", _fresh("skill_motility"))
    _check("[E3] 一个 tick 内技能值反映新等级", _skill_after == int(_fresh("skill_motility")),
        str(_skill_after) + " vs " + str(_fresh("skill_motility")))


# ------------------------------------------------------------------ [F] 俘虏数

func _test_capture_enemy() -> void:
    print("\n---- [F] 俘虏数影响移速（WSData.capture_enemy）----")
    _reset_state()
    var _speed_before: float = float(_node.team_info.speed)
    var _capture_before: int = int(_node.team_info.capture_count)
    print("  起始：speed = ", _speed_before, "，capture_count = ", _capture_before)

    var _one_capture: Dictionary = SoldierUtils.generate_repair_simple_json(SOLDIER_UID)
    _one_capture["hp"] = 100
    WSData.capture_enemy([_one_capture])

    var _capture_stale: int = int(_node.team_info.capture_count)
    var _speed_truth: float = float(_fresh("speed"))
    print("  加 1 名俘虏后：team_info.capture_count（旧值）= ", _capture_stale,
        "，json 口径 = ", _fresh("capture_count"),
        "，speed 真值 = ", _speed_truth, "，team_info_dirty = ", _node.team_info_dirty)
    _check("[F1] 俘虏数真值变成 1", int(_fresh("capture_count")) == 1,
        str(_fresh("capture_count")))
    _check("[F2] 加俘虏后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _capture_after: int = int(_node.team_info.capture_count)
    var _speed_after: float = float(_node.team_info.speed)
    print("  一个 tick 后：capture_count = ", _capture_after, "，speed = ", _speed_after)
    _check("[F3] 一个 tick 内俘虏数反映新值", _capture_after == int(_fresh("capture_count")),
        str(_capture_after) + " vs " + str(_fresh("capture_count")))
    _check("[F4] 一个 tick 内移速反映新俘虏数", abs(_speed_after - _fresh("speed")) < 0.01,
        str(_speed_after) + " vs " + str(_fresh("speed")))


# ------------------------------------------------------------------ [G] 背包清空

func _test_delete_goods() -> void:
    print("\n---- [G] 背包清空影响移速（WSData.delete_goods_count_ge）----")
    _reset_state()
    var _goods: Array = []
    GoodsUtils.add_goods(_goods, HEAVY_GOODS_UID, BULK_GOODS_COUNT)
    WSData.save_my_goods(GoodsUtils.organize_goods(_goods))
    # 上一步（[B] 的修复）会标脏，这里重新刷一次把脏清掉，只测删除这一条
    _settle_skip_condition()

    var _speed_heavy: float = float(_node.team_info.speed)
    print("  背包里 ", BULK_GOODS_COUNT, " 件重物：speed = ", _speed_heavy,
        "，team_info_dirty = ", _node.team_info_dirty)

    WSData.delete_goods_count_ge(BULK_GOODS_COUNT)

    var _speed_stale: float = float(_node.team_info.speed)
    var _speed_truth: float = float(_fresh("speed"))
    print("  清空背包后：team_info.speed（旧值）= ", _speed_stale,
        "，json 口径 = ", _speed_truth, "，team_info_dirty = ", _node.team_info_dirty)
    _check("[G1] 背包清空后真值移速回升", _speed_truth > _speed_heavy + 0.01,
        str(_speed_heavy) + " -> " + str(_speed_truth))
    _check("[G2] 清背包后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _speed_after: float = float(_node.team_info.speed)
    print("  一个 tick 后：team_info.speed = ", _speed_after)
    _check("[G3] 一个 tick 内移速反映空背包", abs(_speed_after - _fresh("speed")) < 0.01,
        str(_speed_after) + " vs " + str(_fresh("speed")))


# ------------------------------------------------------------------ [I] 招募入队

func _test_add_soldier() -> void:
    print("\n---- [I] 招募入队影响人数（WSData.add_soldier 的 pass 分支）----")
    _reset_state()
    var _nop_before: int = _node.json.team.size()
    var _count_before: int = int(_node.team_info.count)
    print("  起始：json.team.size() = ", _nop_before, "，team_info.count = ", _count_before,
        "，morale = ", _node.json.morale, "，hp_percent = ", _node.team_info.hp_percent)

    var _new_list: Array = []
    for _i in 2:
        # 走和招募界面同一个工厂：uid/htype/living_status/sid/属性都补齐
        var _simple: Dictionary = SoldierUtils.generate_repair_simple_json(SOLDIER_UID)
        # 新兵按满血入队：医疗段不能因为新兵缺 hp 而改动任何值，否则这条路径就不是「早退」了
        _simple["hp"] = SoldierUtils.get_hp_max_by_simple_json(_simple)
        _new_list.append(_simple)

    # 新兵要求的士气高于当前士气 → add_soldier 走 pass 分支，不调 update_player_morale
    WSData.add_soldier(_new_list, 999999)

    var _count_stale: int = int(_node.team_info.count)
    print("  入队 2 人后：json.team.size() = ", _node.json.team.size(),
        "，team_info.count（旧缓存）= ", _count_stale,
        "，json 口径 = ", _fresh("count"), "，team_info_dirty = ", _node.team_info_dirty)
    _check("[I1] 队伍真的多了 2 人", _node.json.team.size() == _nop_before + 2,
        str(_nop_before) + " -> " + str(_node.json.team.size()))
    _check("[I2] 入队后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _count_after: int = int(_node.team_info.count)
    print("  一个 tick 后：team_info.count = ", _count_after,
        "，json 口径 = ", _fresh("count"))
    _check("[I3] 一个 tick 内人数反映新入队", _count_after == int(_fresh("count")),
        str(_count_after) + " vs " + str(_fresh("count")))


# ------------------------------------------------------------------ [J] 删除俘虏

func _test_handle_deleted_capture() -> void:
    print("\n---- [J] 删除俘虏影响俘虏数（WSData.handle_deleted_capture）----")
    _reset_state()
    var _one_capture: Dictionary = SoldierUtils.generate_repair_simple_json(SOLDIER_UID)
    _one_capture["hp"] = 100
    WSData.capture_enemy([_one_capture])
    # capture_enemy 自己会标脏（[F] 那条修复），先刷掉，这一段只测「删除」这一条
    _settle_skip_condition()
    var _capture_before: int = int(_node.team_info.capture_count)
    print("  起始：俘虏数 = ", _capture_before, "，team_info_dirty = ", _node.team_info_dirty)

    WSData.player_data.capture[0]["is_deleted"] = true
    var _deleted: int = WSData.handle_deleted_capture()

    var _capture_stale: int = int(_node.team_info.capture_count)
    print("  标 is_deleted 并清理后：真删 = ", _deleted,
        "，json 俘虏数 = ", WSData.get_capture_count(),
        "，team_info.capture_count（旧缓存）= ", _capture_stale,
        "，team_info_dirty = ", _node.team_info_dirty)
    _check("[J1] 真的删掉了 1 名俘虏", _deleted == 1 and WSData.get_capture_count() == 0,
        str(_deleted) + " / 剩 " + str(WSData.get_capture_count()))
    _check("[J2] 删俘虏后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _capture_after: int = int(_node.team_info.capture_count)
    print("  一个 tick 后：team_info.capture_count = ", _capture_after,
        "，json 口径 = ", _fresh("capture_count"))
    _check("[J3] 一个 tick 内俘虏数反映删除", _capture_after == int(_fresh("capture_count")),
        str(_capture_after) + " vs " + str(_fresh("capture_count")))


# ------------------------------------------------------------------ [K] 俘虏逃跑

func _test_prisoner_flee() -> void:
    print("\n---- [K] 俘虏逃跑删人（WSData.handle_prisoner_surrend_and_flee）----")
    _reset_state()
    # 士兵逃跑概率 = 0.005 * 俘虏数 / 队伍人数，塞够俘虏让概率 > 1，保证这一轮全部逃跑
    var _active: int = maxi(int(_node.team_info.count), 1)
    var _flee_nop: int = int(ceil(240.0 * _active))
    var _list: Array = []
    for _i in _flee_nop:
        var _capture: Dictionary = SoldierUtils.generate_repair_simple_json(SOLDIER_UID)
        _capture["hp"] = 100
        _list.append(_capture)
    WSData.capture_enemy(_list)
    # 同样先刷掉 capture_enemy 的标脏，只测逃跑删人这一条
    _settle_skip_condition()
    var _capture_before: int = int(_node.team_info.capture_count)
    print("  起始：俘虏数 = ", _capture_before, "，队伍人数 = ", _active,
        "，逃跑概率 = ", 0.005 * _capture_before / _active)

    WSData.handle_prisoner_surrend_and_flee()

    var _capture_stale: int = int(_node.team_info.capture_count)
    print("  逃跑判定后：json 俘虏数 = ", WSData.get_capture_count(),
        "，team_info.capture_count（旧缓存）= ", _capture_stale,
        "，team_info_dirty = ", _node.team_info_dirty)
    _check("[K1] 逃跑真的删掉了俘虏", WSData.get_capture_count() == 0,
        str(_capture_before) + " -> " + str(WSData.get_capture_count()))
    _check("[K2] 逃跑删人后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    _tick()
    var _capture_after: int = int(_node.team_info.capture_count)
    print("  一个 tick 后：team_info.capture_count = ", _capture_after,
        "，json 口径 = ", _fresh("capture_count"))
    _check("[K3] 一个 tick 内俘虏数反映逃跑", _capture_after == int(_fresh("capture_count")),
        str(_capture_after) + " vs " + str(_fresh("capture_count")))


# ------------------------------------------------------------------ [H] 反向对照

func _test_no_change_stays_clean() -> void:
    print("\n---- [H] 反向对照：什么输入都不改时不许标脏 ----")
    _reset_state()
    _check("[H1] 刷新后不脏", _node.team_info_dirty == false, str(_node.team_info_dirty))
    _tick()
    print("  空跑一个 tick 后：team_info_dirty = ", _node.team_info_dirty,
        "，hp_percent = ", _node.team_info.hp_percent,
        "，speed = ", _node.team_info.speed)
    _check("[H2] 空跑一个 tick 后仍然不脏（没被改成每 tick 标脏）",
        _node.team_info_dirty == false, str(_node.team_info_dirty))
    _check("[H3] 空跑一个 tick 后 hp_percent 仍是 100",
        int(_node.team_info.hp_percent) == 100, str(_node.team_info.hp_percent))
