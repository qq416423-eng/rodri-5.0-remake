# 经营支柱 M1: 账本端到端实测
#
# 在真实大地图场景里跑真实的每日结算链，快进 3 个结算周期，核对：
#   - 每个周期恰好结算一次（税收、军饷都不重复、不漏）
#   - 账本上的税收、军饷、净利润和 WSData.get_player_money() 的实际变化一致
#   - 真实的 get_save_data() 里有 economy_data，读档后账本和进行中的累计都还在
#   - 老存档（没有 economy_data）能读，不崩
#   - 发饷前现金不够时，每日链会发出预警
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-5.0-remake \
#     res://tscn/test/EconLedgerE2ETest.tscn
#
# 说明：世界时钟被测试停掉，改成手动把 WSData.system_counter 推到每一天再调每日链，
# 这样 60 多天能在几秒内跑完，而且每天恰好调用一次，和真实流程一致。
extends Node

const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _fief_code: String = ""


func _ready() -> void :
    await _setup_world()
    if _mworld == null:
        print("ECON_LEDGER_E2E_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_three_periods()
    _test_save_roundtrip()
    _test_old_save()
    _test_wage_warning_in_chain()

    print("ECON_LEDGER_E2E_TEST pass=", _pass, " fail=", _fail)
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

    # 新游戏：照创建角色界面的做法，用初始角色配置建玩家队伍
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

    # 停掉世界时钟，改由测试手动推进，避免和动画抢跑
    _mworld.mw_clock_and_day_light_controller_node.stop()

    # 找一个真实的有人口的据点当玩家的领地
    for _code: String in WSLocationData.city_data.keys():
        if not _code.contains("City"):
            continue
        var _data: Dictionary = WSLocationData.city_data[_code]
        if int(_data.get("population_total", 0)) > 0:
            _fief_code = _code
            break
    _check("找到真实据点", _fief_code != "")

    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["fief_info"] = [_fief_code]
    _check(
        "玩家领地列表生效",
        SoldierUtils.get_player_fief_code_list().has(_fief_code),
        "实际 " + str(SoldierUtils.get_player_fief_code_list())
    )

    # 给队伍加几个真实士兵，让军饷不为 0
    for _index in range(SOLDIER_COUNT):
        WSData.player_data.team.append({"uid": SOLDIER_UID, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    WSData.refresh_wages()
    _check("预计军饷大于 0", WSData.get_total_wages_interval() > 0, "实际 " + str(WSData.get_total_wages_interval()))

    # 从第 0 天、干净的账本开始
    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    var _money_now: int = WSData.get_player_money()
    if _money_now < 100000:
        WSData.update_money(100000 - _money_now, false)
    WSData.economy_data = {}


func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


func _get_fief_settlement_pre() -> int :
    return int(LocationUtils.get_location_data(_fief_code).get("settlement_income_pre", 0))


func _get_fief_pending_income() -> int :
    return int(LocationUtils.get_location_data(_fief_code).get("pending_income", 0))

# ------------------------------------------------------------------ 1. 三个结算周期

func _test_three_periods() -> void :
    var _start_money: int = WSData.get_player_money()
    var _expected_wage: int = WSData.get_total_wages_interval()
    var _tax_settled: Array = []
    var _settlement_count: int = 0
    var _prev_pending: int = _get_fief_pending_income()

    # 打印每一天的现金变化，方便对账（只看结算日）
    print("  [对账] 起始现金 ", _start_money, " 预计军饷 ", _expected_wage)
    for _day in range(1, 61):
        var _money_before_day: int = WSData.get_player_money()
        _pass_day(_day)
        var _pre: int = _get_fief_settlement_pre()
        var _pending: int = _get_fief_pending_income()
        # 结算日：待结算税收从大于 0 变成 0
        if _prev_pending > 0 and _pending == 0:
            _settlement_count += 1
            _tax_settled.append(_pre)
            # 本期结算的税收已记入 _tax_settled
            print("  [对账] 第 ", _day, " 天结算：税收 ", _pre, " 现金 ", _money_before_day, " → ", WSData.get_player_money(), " 队伍人数 ", WSData.player_data.team.size())
        _prev_pending = _pending

    _check("60 天里税收恰好结算 3 次", _settlement_count == 3, "实际 " + str(_settlement_count))

    var _ledger: Array = EconomyUtils.get_ledger()
    _check("账本有 3 条记录", _ledger.size() == 3, "实际 " + str(_ledger.size()))

    var _tax_total: int = 0
    var _wage_total: int = 0
    var _net_total: int = 0
    var _all_match: bool = true
    var _detail: String = ""
    for _index in range(mini(_ledger.size(), _tax_settled.size())):
        var _record: Dictionary = _ledger[_index]
        var _tax: int = int(_record.get(EconomyConstants.CATEGORY_TAX, 0))
        var _wage: int = int(_record.get(EconomyConstants.CATEGORY_WAGE, 0))
        var _net: int = int(_record.get("net_profit", 0))
        _tax_total += _tax
        _wage_total += _wage
        _net_total += _net
        if _tax != int(_tax_settled[_index]):
            _all_match = false
            _detail += " 第" + str(_index) + "期税收 " + str(_tax) + "≠" + str(_tax_settled[_index])
        if int(_record.get("income_total", 0)) - int(_record.get("spend_total", 0)) != _net:
            _all_match = false
            _detail += " 第" + str(_index) + "期收入-支出≠净利润"
        if _net != int(_record.get("end_money", 0)) - int(_record.get("start_money", 0)):
            _all_match = false
            _detail += " 第" + str(_index) + "期净利润≠现金变化"

    _check("每期账本税收 = 据点实际结算的税收", _all_match, _detail)
    _check("账本税收合计大于 0", _tax_total > 0, "实际 " + str(_tax_total))

    # 军饷：现金够时每期扣的应该等于预计军饷
    _check(
        "3 期军饷合计 = 3 × 预计军饷",
        _wage_total == _expected_wage * 3,
        "实际 " + str(_wage_total) + " 预计 " + str(_expected_wage) + "×3"
    )
    _check("军饷结算日是第 60 天", is_equal_approx(WSData.last_wage_date_counter, 60.0), "实际 " + str(WSData.last_wage_date_counter))
    _check("没有欠饷", WSData.get_unpaid_wages() == 0, "实际 " + str(WSData.get_unpaid_wages()))

    # 账本净利润合计 = 实际钱的变化
    var _money_now: int = WSData.get_player_money()
    _check(
        "账本净利润合计 = 实际现金变化",
        _start_money + _net_total == _money_now,
        "开始 " + str(_start_money) + " + 净利润 " + str(_net_total) + " ≠ 现在 " + str(_money_now)
    )

    # 本期（周期 3）刚开始，累计是空的
    var _current: Dictionary = EconomyUtils.get_current()
    _check("新周期累计为空", int(_current.get(EconomyConstants.CATEGORY_TAX, -1)) == 0 and int(_current.get(EconomyConstants.CATEGORY_WAGE, -1)) == 0)
    _check("新周期 period_index = 3", int(_current.get("period_index", -1)) == 3, "实际 " + str(_current.get("period_index", -1)))


# ------------------------------------------------------------------ 2. 真实存档 → 读档

func _test_save_roundtrip() -> void :
    # 再跑 5 天，并记一笔建设支出（建造界面需要人工点，这里直接调记账函数）
    for _day in range(61, 66):
        _pass_day(_day)
    EconomyUtils.record_spend(1234, EconomyConstants.CATEGORY_BUILD)

    var _ledger_size_before: int = EconomyUtils.get_ledger().size()
    var _money_before: int = WSData.get_player_money()

    var _save: Dictionary = WSData.get_save_data()
    _check("真实 get_save_data() 里有 economy_data", _save.has("economy_data"))
    _check("存档里的 economy_data 是字典", _save.get("economy_data") is Dictionary)

    WSData.economy_data = {}
    WSData.load_save_data(_save)

    _check("读档后账本条数不变", EconomyUtils.get_ledger().size() == _ledger_size_before, "前 " + str(_ledger_size_before) + " 后 " + str(EconomyUtils.get_ledger().size()))
    _check("读档后钱不变", WSData.get_player_money() == _money_before)
    _check("读档后账本最后一条的税收还在", int(EconomyUtils.get_last_period().get(EconomyConstants.CATEGORY_TAX, 0)) > 0)
    _check(
        "读档后进行中的建设支出还在",
        int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_BUILD, 0)) == 1234,
        "实际 " + str(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_BUILD, 0))
    )

    # 读档后继续跑到下一个周期，只结算一次
    for _day in range(66, 81):
        _pass_day(_day)
    _check("读档后跨周期只多 1 条记录", EconomyUtils.get_ledger().size() == _ledger_size_before + 1, "实际 " + str(EconomyUtils.get_ledger().size()))
    var _record: Dictionary = EconomyUtils.get_last_period()
    _check(
        "新结算的一期带着建设支出 1234",
        int(_record.get(EconomyConstants.CATEGORY_BUILD, 0)) == 1234,
        "实际 " + str(_record.get(EconomyConstants.CATEGORY_BUILD, 0))
    )
    _check(
        "新结算的一期净利润 = 现金变化",
        int(_record.get("net_profit", 0)) == int(_record.get("end_money", 0)) - int(_record.get("start_money", 0))
    )


# ------------------------------------------------------------------ 3. 老存档

func _test_old_save() -> void :
    var _save: Dictionary = WSData.get_save_data()
    _save.erase("economy_data")
    WSData.load_save_data(_save)

    _check("老存档读取不崩", true)
    _check("老存档 version 是默认值", int(WSData.economy_data.get("version", 0)) == EconomyConfig.LEDGER_VERSION)
    _check("老存档 ledger 是空数组", WSData.economy_data.get("ledger") is Array and WSData.economy_data.get("ledger").is_empty())
    _check("老存档读取后 get_current 不崩", EconomyUtils.get_current().has("net_profit"))
    _check("老存档读取后 get_wage_warning 不崩", EconomyUtils.get_wage_warning().has("is_warning"))

    # 老存档读进来后照常跑一天，不崩
    _pass_day(81)
    _check("老存档读完后跑一天不崩", true)


# ------------------------------------------------------------------ 4. 发饷预警

func _test_wage_warning_in_chain() -> void :
    # 第 97 天：97 % 20 = 17，还剩 3 天发饷。把钱花光，应该出预警。
    var _money_now: int = WSData.get_player_money()
    if _money_now > 0:
        WSData.update_money(-_money_now, false)

    var _before: int = _count_wage_warning_messages()
    _pass_day(97)
    var _after: int = _count_wage_warning_messages()

    _check("发饷前 3 天现金不够 → 每日链发出预警", _after > _before, "前 " + str(_before) + " 后 " + str(_after))

    var _warning: Dictionary = EconomyUtils.get_wage_warning()
    _check("预警信息里还差大于 0", int(_warning.get("shortage", 0)) > 0, "实际 " + str(_warning.get("shortage", 0)))
    _check("预警信息里预计军饷大于 0", int(_warning.get("expected", 0)) > 0, "实际 " + str(_warning.get("expected", 0)))

    # 钱够了就不该再预警
    WSData.update_money(500000, false)
    var _before_ok: int = _count_wage_warning_messages()
    _pass_day(98)
    var _after_ok: int = _count_wage_warning_messages()
    _check("现金够了 → 不再预警", _after_ok == _before_ok, "前 " + str(_before_ok) + " 后 " + str(_after_ok))


func _count_wage_warning_messages() -> int :
    var _count: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains("天后发军饷"):
            _count += 1
    return _count
