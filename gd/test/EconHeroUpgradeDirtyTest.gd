# 第十六轮 · 英雄升级后队伍信息漏标脏（回归测试 EconHeroUpgradeDirtyTest）
#
# Bug（独立审核第十二轮查出）：
#   英雄升级只让 hp_max 变大，当前 hp 不变；训练加经验的两条路径
#   （MWTeamPlayer.custom_train_end 训练定时器 / MWorldScene 每日训练）升级后既不刷新队伍也不标脏。
#   MWTeamPlayer._custom_timer_timeout 在「hp_percent >= 100 且士气/人数没变且没标脏」时直接 return，
#   于是 team_info.hp_percent 停在 100，医疗段一直早退，队伍永远不回血。
#
# 三段判定（全部实跑）：
#   [A] TeamUtils.team_add_exp 的返回值：有人升级 true / 没人升级 false
#   [B] 真 MWorldScene + 真玩家队伍节点：走 custom_train_end（训练定时器那条），
#       升级后队伍被标脏 → 定时器重算 → hp_percent 反映真实值 → 之后会回血
#   [C] 同一个世界里直接调每日训练所在的每日链函数（MWorldScene 那条），同样判定
#   另加反向对照：没升级的训练不许标脏（否则大队伍每 tick 全量重算，把第十一轮省的开销加回去）
#
# 跑法：
#   cd /root/workspace/rodri-r17-perf-merge && timeout 900 flock -w 600 /tmp/r16-godot.lock \
#     env GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path . res://tscn/test/EconHeroUpgradeDirtyTest.tscn
extends Node

const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 3
const HERO_UID: String = "wild_hero_0001"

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
    print("=== ECON_HERO_UPGRADE_DIRTY_TEST START ===")
    await _setup_world()
    if _mworld == null or _node == null:
        print("ECON_HERO_UPGRADE_DIRTY_TEST pass=", _pass, " fail=", _fail + 1, " (世界没起来)")
        get_tree().quit(1)
        return

    _test_team_add_exp_return()
    _test_custom_train_end_marks_dirty()
    _test_custom_train_no_upgrade_keeps_clean()
    _test_daily_train_marks_dirty()

    print("ECON_HERO_UPGRADE_DIRTY_TEST pass=", _pass, " fail=", _fail)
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

    # 玩家队伍：玩家英雄（原样保留）+ 一个会升级的非玩家英雄 + 3 个兵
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


# 把可升级英雄摆到「差一点升级」：等级 _level、经验 _exp、非玩家（升级走 base_physical 加点）
# 带一把武器：practise_add_exp 会按装备的武器分经验，没有武器会除零报错（与本 bug 无关的噪音）
func _prepare_hero(_level: int, _exp: int) -> void:
    var _h: Dictionary = SoldierUtils.get_hero_json(HERO_UID)
    _h.level = _level
    _h.exp = _exp
    _h.is_player = false
    _h.is_busy = false
    _h.skill_train = 1
    _h.weapon1 = {"uid": "th_blunt_0001"}
    _h.weapon2 = {}
    _h.weapon3 = {}
    if not _h.has("base_physical"):
        _h.base_physical = 100
    for _field: String in TeamUtils.B_APTITUDE_FIELD_LIST:
        _h[_field] = 100

func _hero_hp_max() -> int:
    var _simple: Dictionary = {}
    for _m: Dictionary in _node.json.team:
        if str(_m.get("uid", "")) == HERO_UID:
            _simple = _m
            break
    if _simple.is_empty():
        return 0
    return SoldierUtils.get_hp_max_by_simple_json(_simple)


# 全队补满血（写死 hp = hp_max），再全量刷新：此时 hp_percent 必然是 100
func _fill_hp_and_refresh() -> void:
    for _m: Dictionary in _node.json.team:
        _m.hp = SoldierUtils.get_hp_max_by_simple_json(_m)
    _node.refresh_team_info(true)

# 让 6 秒定时器的早退条件成立：士气停在 base_morale（_handle_morale_recover 加 0）
func _settle_morale() -> void:
    _node.team_info.current_morale = _node.team_info.base_morale
    _node.json.morale = _node.team_info.base_morale


func _team_hp_percent_from_json() -> int:
    return int(TeamUtils.get_team_info(_node.json.team).hp_percent)

# ------------------------------------------------------------------ [A] 返回值

func _test_team_add_exp_return() -> void:
    print("\n---- [A] TeamUtils.team_add_exp 返回值（实跑）----")
    var _team: Array = [{
        "uid": HERO_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
        "is_leader": true,
    }]
    var _need: int = SoldierUtils.get_upgrade_need_exp_by_level(1)
    print("  1 级升 2 级需要经验 = ", _need)

    _prepare_hero(1, _need - 1)
    var _ret = TeamUtils.team_add_exp(_team, 1, false)
    var _level_after: int = int(SoldierUtils.get_hero_json(HERO_UID).level)
    _check("[A1] 差 1 点经验升级：返回值是 true", _ret == true, "ret=" + str(_ret))
    _check("[A2] 英雄确实升了一级", _level_after == 2, "level=" + str(_level_after))

    _prepare_hero(1, 0)
    var _ret2 = TeamUtils.team_add_exp(_team, 1, false)
    var _level_after2: int = int(SoldierUtils.get_hero_json(HERO_UID).level)
    _check("[A3] 没人升级：返回值是 false", _ret2 == false, "ret=" + str(_ret2))
    _check("[A4] 没人升级时等级不变", _level_after2 == 1, "level=" + str(_level_after2))


# ------------------------------------------------------------------ [B] 训练定时器那条

func _test_custom_train_end_marks_dirty() -> void:
    print("\n---- [B] custom_train_end（训练定时器那条，实跑）----")
    var _need: int = SoldierUtils.get_upgrade_need_exp_by_level(1)
    _prepare_hero(1, _need - 1)
    _fill_hp_and_refresh()
    _settle_morale()

    var _hp_max_before: int = _hero_hp_max()
    var _percent_before: int = int(_node.team_info.hp_percent)
    print("  升级前：hero hp_max = ", _hp_max_before, "，team_info.hp_percent = ", _percent_before)
    _check("[B1] 起始是满血（hp_percent = 100）", _percent_before == 100, str(_percent_before))
    _check("[B2] 起始没标脏", _node.team_info_dirty == false, str(_node.team_info_dirty))
    # 早退条件成立：士气停在 base、人数没变、hp_percent 旧缓存是 100
    print("  早退条件：士气 ", _node.json.morale, " = base ", _node.team_info.base_morale,
        "，人数 ", _node.json.team.size())
    _check("[B2b] 定时器早退条件成立（士气停在 base）",
        abs(_node.json.morale - _node.team_info.base_morale) < 0.01,
        str(_node.json.morale) + " vs " + str(_node.team_info.base_morale))

    _node.json.is_training = true
    _node.json.train_start_time_counter = WSData.get_system_counter() - 1.0
    _node.team_info.skill_train = 1
    _node.custom_train_end()

    var _level_after: int = int(SoldierUtils.get_hero_json(HERO_UID).level)
    var _hp_max_after: int = _hero_hp_max()
    print("  升级后：hero level = ", _level_after, "，hp_max = ", _hp_max_after,
        "，team_info_dirty = ", _node.team_info_dirty,
        "，team_info.hp_percent（还是旧缓存）= ", _node.team_info.hp_percent)
    _check("[B3] 训练把英雄升了级", _level_after > 1, "level=" + str(_level_after))
    _check("[B4] 升级后 hp_max 变大", _hp_max_after > _hp_max_before,
        str(_hp_max_before) + " -> " + str(_hp_max_after))
    _check("[B5] 训练升级后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    # 下一次 6 秒定时器：不能早退，要把 hp_percent 重算成真实值
    _settle_morale()
    _node._custom_timer_timeout()
    var _percent_recalc: int = int(_node.team_info.hp_percent)
    print("  定时器一次后：team_info.hp_percent = ", _percent_recalc,
        "，json 口径 hp_percent = ", _team_hp_percent_from_json())
    _check("[B6] 定时器重算后 hp_percent 不再是 100", _percent_recalc < 100, str(_percent_recalc))
    _check("[B7] 重算值等于 json 真实口径",
        _percent_recalc == _team_hp_percent_from_json(),
        str(_percent_recalc) + " vs " + str(_team_hp_percent_from_json()))

    # 之后会回血：连跑几次定时器，英雄的 hp 必须真的涨
    var _hp_before_heal: int = _member_hp(HERO_UID)
    for _i in 5:
        _node._custom_timer_timeout()
    var _hp_after_heal: int = _member_hp(HERO_UID)
    print("  回血：hero hp ", _hp_before_heal, " -> ", _hp_after_heal,
        "，hp_percent = ", _node.team_info.hp_percent)
    _check("[B8] 之后会回血（hp 真的涨了）", _hp_after_heal > _hp_before_heal,
        str(_hp_before_heal) + " -> " + str(_hp_after_heal))
    _check("[B9] hp_percent 跟着回升", int(_node.team_info.hp_percent) > _percent_recalc,
        str(_percent_recalc) + " -> " + str(_node.team_info.hp_percent))


func _member_hp(_uid: String) -> int:
    for _m: Dictionary in _node.json.team:
        if str(_m.get("uid", "")) == _uid:
            return int(CommonUtils.get_value(_m, "hp", 0))
    return 0


# ------------------------------------------------------------------ 反向对照：没升级不许标脏

func _test_custom_train_no_upgrade_keeps_clean() -> void:
    print("\n---- [B'] 反向对照：没升级的训练不许标脏（实跑）----")
    _prepare_hero(1, 0)
    _fill_hp_and_refresh()
    _settle_morale()
    var _level_before: int = int(SoldierUtils.get_hero_json(HERO_UID).level)

    _node.json.is_training = true
    _node.json.train_start_time_counter = WSData.get_system_counter() - 1.0
    _node.team_info.skill_train = 1
    _node.custom_train_end()

    var _level_after: int = int(SoldierUtils.get_hero_json(HERO_UID).level)
    print("  等级 ", _level_before, " -> ", _level_after, "，team_info_dirty = ", _node.team_info_dirty)
    _check("[B'1] 这次训练没人升级", _level_after == _level_before, str(_level_after))
    _check("[B'2] 没人升级时不标脏（不能每 tick 全量重算）", _node.team_info_dirty == false,
        str(_node.team_info_dirty))


# ------------------------------------------------------------------ [C] 每日训练那条

func _test_daily_train_marks_dirty() -> void:
    print("\n---- [C] 每日训练所在的每日链（MWorldScene，实跑）----")
    var _need: int = SoldierUtils.get_upgrade_need_exp_by_level(1)
    _prepare_hero(1, _need - 1)
    _fill_hp_and_refresh()
    # 每日链要求士气 > 0 才会跑训练；士气不能取 0，否则这一段根本不执行
    _node.json.morale = 60.0
    _node.team_info.current_morale = 60
    _node.team_info.skill_train = 1

    var _hp_max_before: int = _hero_hp_max()
    var _percent_before: int = int(_node.team_info.hp_percent)
    print("  每日链前：hero hp_max = ", _hp_max_before, "，hp_percent = ", _percent_before,
        "，士气 = ", TeamUtils.get_player_morale())
    _check("[C1] 每日链前是满血", _percent_before == 100, str(_percent_before))

    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()

    var _level_after: int = int(SoldierUtils.get_hero_json(HERO_UID).level)
    var _hp_max_after: int = _hero_hp_max()
    print("  每日链后：hero level = ", _level_after, "，hp_max = ", _hp_max_after,
        "，team_info_dirty = ", _node.team_info_dirty)
    _check("[C2] 每日训练把英雄升了级", _level_after > 1, "level=" + str(_level_after))
    _check("[C3] 升级后 hp_max 变大", _hp_max_after > _hp_max_before,
        str(_hp_max_before) + " -> " + str(_hp_max_after))
    _check("[C4] 每日训练升级后队伍被标脏", _node.team_info_dirty == true,
        str(_node.team_info_dirty))

    # 每日链自己会改士气（吃粮）；先把士气停回 base，让定时器早退条件真的成立
    _settle_morale()
    _node._custom_timer_timeout()
    var _percent_recalc: int = int(_node.team_info.hp_percent)
    print("  定时器一次后：hp_percent = ", _percent_recalc)
    _check("[C5] 定时器重算后 hp_percent 不再是 100", _percent_recalc < 100, str(_percent_recalc))
    _check("[C6] 重算值等于 json 真实口径",
        _percent_recalc == _team_hp_percent_from_json(),
        str(_percent_recalc) + " vs " + str(_team_hp_percent_from_json()))
