# 经营支柱: 长跑漂移测试
#
# 在真实大地图里把日子一天天推过去（默认 1000 天 = 50 个结算周期），每期对账：
#   - 净利润 = 期末现金 − 期初现金
#   - 收入 − 支出 = 净利润（差额必须已经归到「其他收支」）
#   - 上一期的期末现金 = 这一期的期初现金
#   - 现金不出现负数、欠饷不无限累积
#   - 幸福度不出界
#   - 经营数据不会越攒越多
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconLongRunTest.tscn
#
# 环境变量：
#   ECON_LONG_DAYS  跑多少天，默认 1000
extends Node

const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _fief_code: String = ""
var _days: int = 1000


func _ready() -> void :
    var _env_days: String = OS.get_environment("ECON_LONG_DAYS")
    if _env_days != "" and int(_env_days) > 0:
        _days = int(_env_days)

    await _setup_world()
    if _mworld == null or _fief_code == "":
        print("ECON_LONG_RUN_TEST 失败：大地图或领地没起来")
        get_tree().quit(1)
        return

    _run()
    print("ECON_LONG_RUN_TEST pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
    else:
        _fail += 1
        print("  FAIL ", _name, "  ", _detail)


func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


# ------------------------------------------------------------------ 搭世界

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
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    for _code: String in WSLocationData.city_data.keys():
        if not _code.contains("City"):
            continue
        if int(WSLocationData.city_data[_code].get("population_total", 0)) > 0:
            _fief_code = _code
            break
    if _fief_code == "":
        return

    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["fief_info"] = [_fief_code]
    WSLocationData.get_city_data(_fief_code)["owner_uid"] = SoldierUtils.get_player_hero_uid()
    var _recruits: Array = []
    for _index in range(SOLDIER_COUNT):
        var _recruit: Dictionary = {"uid": SOLDIER_UID, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER}
        SoldierUtils.repair_simple_json(_recruit)
        _recruits.append(_recruit)
    WSData.add_soldier(_recruits)
    WSData.refresh_wages()

    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    var _money_now: int = WSData.get_player_money()
    if _money_now < 100000:
        WSData.update_money(100000 - _money_now, false)
    WSData.economy_data = {}


# ------------------------------------------------------------------ 长跑

func _run() -> void :
    var _min_money: int = WSData.get_player_money()
    var _max_unpaid: int = 0
    var _happiness_out_of_range: int = 0
    var _last_end_day: int = -1
    var _prev_end_money: int = -1
    var _bad_profit: int = 0
    var _bad_balance: int = 0
    var _bad_continuity: int = 0
    var _periods_without_tax: int = 0
    var _max_data_entries: int = 0
    var _total_tax: int = 0
    var _total_wage: int = 0
    var _total_other: int = 0
    var _first_detail: String = ""
    var _last_detail: String = ""

    # 经济回合（人口、物资、幸福度）由定时器驱动；长跑循环里不让帧跑，所以停掉定时器改成每天调一次
    var _fief_node = GlobalLocationData.get_location_node(_fief_code)
    var _economic_system = _fief_node.economic_system_node if _fief_node != null else null
    if _economic_system != null:
        _economic_system.timer_node.stop()
    _check("找到领地的经济系统", _economic_system != null)
    _check("M11 识别长跑测试的领地", EconomyIndustryUtils.is_player_fief(_fief_code))
    var _happiness_day_400: float = 0.0
    var _happiness_day_700: float = 0.0
    var _happiness_final: float = 0.0
    var _tax_at_20: int = 0
    var _tax_at_30: int = 0
    var _tax_at_10: int = 0

    for _day in range(1, _days + 1):
        # 第 100 天短雇一队临时兵（60 天后自动离队）
        if _day == 100:
            var _result: Dictionary = EconomyHireUtils.hire("wild_soldier_0010", 4)
            _check("第 100 天短雇成功", bool(_result.get("ok", false)), str(_result))
        # 第 400 天把税率调到 30%，第 700 天调回 10%
        if _day == 400:
            _check("第 400 天税率调到 30%", EconomyTaxUtils.set_tax_tier(_fief_code, 2))
        if _day == 700:
            _check("第 700 天税率调到 10%", EconomyTaxUtils.set_tax_tier(_fief_code, 0))

        _pass_day(_day)
        if _economic_system != null:
            _economic_system._one_turn()

        var _money: int = WSData.get_player_money()
        _min_money = mini(_min_money, _money)
        _max_unpaid = maxi(_max_unpaid, WSData.get_unpaid_wages())
        var _happiness: float = EconomyTaxUtils.get_happiness_level(LocationUtils.get_location_data(_fief_code))
        if _happiness < float(LocationConfig.MIN_HAPPINESS_LEVEL) or _happiness > float(LocationConfig.MAX_HAPPINESS_LEVEL):
            _happiness_out_of_range += 1
        _happiness_final = _happiness

        # 结算日：账本多一条，逐条对账
        var _ledger: Array = EconomyUtils.get_ledger()
        var _record: Dictionary = _ledger[_ledger.size() - 1] if not _ledger.is_empty() else {}
        # 账本有上限，满了以后条数不再变，按「最近一条的结束日」判断有没有新结算
        if not _record.is_empty() and int(_record.get("end_day", -1)) != _last_end_day:
            _last_end_day = int(_record.get("end_day", -1))
            var _start_money: int = int(_record.get("start_money", 0))
            var _end_money: int = int(_record.get("end_money", 0))
            var _net: int = int(_record.get("net_profit", 0))
            var _income: int = int(_record.get("income_total", 0))
            var _spend: int = int(_record.get("spend_total", 0))
            if _net != _end_money - _start_money:
                _bad_profit += 1
                if _first_detail == "":
                    _first_detail = "第 %d 期 净利润 %d ≠ %d−%d" % [_day, _net, _end_money, _start_money]
            if _income - _spend != _net:
                _bad_balance += 1
                if _first_detail == "":
                    _first_detail = "第 %d 期 收入 %d − 支出 %d ≠ 净利润 %d" % [_day, _income, _spend, _net]
            if _prev_end_money >= 0 and _start_money != _prev_end_money:
                _bad_continuity += 1
                if _first_detail == "":
                    _first_detail = "第 %d 期 期初 %d ≠ 上期期末 %d" % [_day, _start_money, _prev_end_money]
            _prev_end_money = _end_money

            var _tax: int = int(_record.get(EconomyConstants.CATEGORY_TAX, 0))
            var _wage: int = int(_record.get(EconomyConstants.CATEGORY_WAGE, 0))
            var _other: int = int(_record.get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) - int(_record.get(EconomyConstants.CATEGORY_OTHER_SPEND, 0))
            if _tax <= 0:
                _periods_without_tax += 1
            if _day == 20:
                _tax_at_20 = _tax
            if _day == 420:
                _tax_at_30 = _tax
            if _day == 720:
                _tax_at_10 = _tax
            _total_tax += _tax
            _total_wage += _wage
            _total_other += _other
            _last_detail = "第 %d 天结算：税收 %d 军饷 %d 其他 %d 净利润 %d 现金 %d 幸福度 %d 欠饷 %d" % [
                _day, _tax, _wage, _other, _net, _end_money, int(_happiness), WSData.get_unpaid_wages()
            ]
            if _day == 20:
                print("  [首期] ", _last_detail)

        if _day == 400:
            _happiness_day_400 = _happiness
        if _day == 700:
            _happiness_day_700 = _happiness

        # 每 100 天看一次经营数据有没有越攒越多（账本本身有上限，不算）
        if _day % 100 == 0:
            var _data: Dictionary = WSData.economy_data
            var _entries: int = 0
            for _key: String in _data.keys():
                if _key == "ledger" or _key == "accum":
                    continue
                var _value = _data[_key]
                if _value is Dictionary:
                    _entries += _value.size()
                    for _sub_key in _value.keys():
                        var _sub = _value[_sub_key]
                        if _sub is Array:
                            _entries += _sub.size()
                        elif _sub is Dictionary:
                            _entries += _sub.size()
                elif _value is Array:
                    _entries += _value.size()
            _max_data_entries = maxi(_max_data_entries, _entries)
            print("  [第 %d 天] 现金 %d 欠饷 %d 幸福度 %d 账本期数 %d 其余经营数据条目 %d" % [
                _day, _money, WSData.get_unpaid_wages(), int(_happiness), _ledger.size(), _entries
            ])

    print("  [末期] ", _last_detail)
    print("  [合计] 税收 %d 军饷 %d 其他收支 %d 期末现金 %d 最低现金 %d 最大欠饷 %d" % [
        _total_tax, _total_wage, _total_other, WSData.get_player_money(), _min_money, _max_unpaid
    ])

    _check("每期净利润 = 期末现金 − 期初现金", _bad_profit == 0, "不符 %d 期 %s" % [_bad_profit, _first_detail])
    _check("每期收入 − 支出 = 净利润", _bad_balance == 0, "不符 %d 期 %s" % [_bad_balance, _first_detail])
    _check("上一期期末现金 = 这一期期初现金", _bad_continuity == 0, "不符 %d 期 %s" % [_bad_continuity, _first_detail])
    _check("每期都有税收结算", _periods_without_tax == 0, "没税收的期数 %d" % _periods_without_tax)
    _check("现金全程不为负", _min_money >= 0, "最低现金 %d" % _min_money)
    _check("欠饷不超过一期的军饷", _max_unpaid <= maxi(WSData.get_total_wages_interval(), 1), "最大欠饷 %d" % _max_unpaid)
    _check("幸福度全程在 0~1000 之间", _happiness_out_of_range == 0, "越界 %d 天" % _happiness_out_of_range)
    _check("账本期数 = 天数 ÷ 20", EconomyUtils.get_ledger().size() == mini(_days / 20, EconomyConfig.LEDGER_MAX_PERIODS), "实际 %d" % EconomyUtils.get_ledger().size())
    _check("账本以外的数据不越攒越多（< 100 条）", _max_data_entries < 100, "最多 %d 条" % _max_data_entries)
    _check("临时兵到期后离队", EconomyHireUtils.get_contract_view_list().is_empty(), "剩余合同 %d" % EconomyHireUtils.get_contract_view_list().size())
    _check("临时兵离队后追踪面板那一行清空", EconomyHireUtils.get_track_row_text() == "", EconomyHireUtils.get_track_row_text())
    _check("30% 税率的每期税收高于 20%", _tax_at_30 > _tax_at_20, "20%% %d，30%% %d" % [_tax_at_20, _tax_at_30])
    _check("10% 税率的每期税收低于 20%", _tax_at_10 < _tax_at_20, "20%% %d，10%% %d" % [_tax_at_20, _tax_at_10])
    _check("30% 税率期间幸福度下降", _happiness_day_700 < _happiness_day_400, "第 400 天 %.1f，第 700 天 %.1f" % [_happiness_day_400, _happiness_day_700])
    _check("10% 税率期间幸福度回升", _happiness_final > _happiness_day_700, "第 700 天 %.1f，第 %d 天 %.1f" % [_happiness_day_700, _days, _happiness_final])
