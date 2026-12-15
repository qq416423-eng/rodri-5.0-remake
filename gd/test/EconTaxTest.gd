# 经营支柱 M9: 税率与幸福度测试
#
# 全部驱动真实逻辑：真实的 WSData、真实的据点数据（WSLocationData）、
# 真实的 get_save_data() / load_save_data()、真实的大地图每日结算链、真实的 EconomicSystem._one_turn()。
#
# 覆盖：
#   - 3 档税率各自算出的收入 = 人口 × 基础值 × 税率系数 × 幸福系数
#   - 旧的「玩家势力 ×2」已经去掉
#   - 幸福度变化方向：税高下降、税低和物资充足时恢复、不会越界
#   - 税率只能玩家在自己的村庄上改；存档读档后税率还在；老存档（没有税率、幸福度字段）能读
#   - 真实大地图里 20 天的结算额 = 每天公式收入之和，账本税收和它一致
#   - 账本里税率行只读，改税率的入口是村庄厅的税务官
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-5.0-remake \
#     res://tscn/test/EconTaxTest.tscn
extends Node

const INCOME_DETAIL_MASK = preload("res://tscn/game/interface/ws/IncomeDetailMaskInterface.tscn")

const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _fief_code: String = ""
var _other_code: String = ""


func _ready() -> void :
    _setup_data()

    _test_tax_tier_income()
    _test_coefficients()
    _test_player_double_removed()
    _test_happiness_rule()
    _test_set_tax_tier()

    await _setup_world()
    if _mworld == null:
        print("ECON_TAX_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_world_settlement()
    _test_real_one_turn_happiness()

    # 存档测试需要大地图里的队伍节点还在（存档函数会向节点要数据）
    _test_save_roundtrip()
    _test_old_save()

    # 界面测试不用大地图，先把它拆掉，免得队伍节点在等待帧里触发无关的报错
    _mworld.queue_free()
    await get_tree().process_frame
    await get_tree().process_frame

    await _test_tax_ui()
    await _test_tax_officer()
    print("ECON_TAX_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _fief_data() -> Dictionary:
    return LocationUtils.get_location_data(_fief_code)


# 手工按文档公式算幸福系数（不调用 EconomyTaxUtils，避免自己验自己）
func _manual_happiness_coefficient(_happiness: float) -> float:
    if _happiness >= 500.0:
        return minf(1.0 + (_happiness - 500.0) / 500.0, 2.0)
    return maxf(1.0 + (_happiness - 500.0) / 250.0, 0.1)


# ------------------------------------------------------------------ 搭数据

func _setup_data() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    # 找两个真实据点：第一个当玩家领地，第二个不是
    for _code: String in WSLocationData.city_data.keys():
        if not _code.contains("City"):
            continue
        var _data: Dictionary = WSLocationData.city_data[_code]
        if int(_data.get("population_total", 0)) <= 0:
            continue
        if _fief_code == "":
            _fief_code = _code
        elif _other_code == "":
            _other_code = _code
            break
    _check("找到真实的玩家领地据点", _fief_code != "")
    _check("找到另一块不是玩家领地的据点", _other_code != "")

    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["fief_info"] = [_fief_code]
    _check(
        "玩家领地列表生效", 
        SoldierUtils.get_player_fief_code_list().has(_fief_code), 
        "实际 " + str(SoldierUtils.get_player_fief_code_list())
    )

    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}


# ------------------------------------------------------------------ 1. 4 档税率的收入

func _test_tax_tier_income() -> void :
    var _data: Dictionary = _fief_data()
    var _population: int = int(_data.population_total)
    var _happiness: float = float(_data.happiness_level)
    var _belong_country: String = LocationUtils.get_belong_country_by_city_data(_data)

    # 旧公式：人口 × 0.15，玩家势力再 × 2，不看税率
    var _old_income: int = int(_population * 0.15)
    if _belong_country == WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION:
        _old_income *= 2

    print("  [对比] 据点 ", _fief_code, " 人口 ", _population, " 幸福度 ", int(_happiness), " 所属 ", _belong_country)
    print("  [对比] 档位   旧公式每日   新公式每日   新公式每周期(20天)")
    var _prev_income: int = 0
    var _increasing: bool = true
    for _index in range(EconomyConfig.TAX_RATIO_TIER_LIST.size()):
        var _tier: float = float(EconomyConfig.TAX_RATIO_TIER_LIST[_index])
        _data["tax_ratio"] = _tier
        var _income: int = LocationUtils.get_pending_income_daily(_data)
        var _expect: int = roundi(
            _population * EconomyConfig.INCOME_BASE_PER_POPULATION * (_tier / 0.2) * _manual_happiness_coefficient(_happiness)
        )
        print("  [对比] ", str(int(_tier * 100)) + "%", "    ", _old_income, "        ", _income, "        ", _income * 20)
        _check(
            "税率 " + str(int(_tier * 100)) + "% 的收入 = 人口 × 基础值 × 税率系数 × 幸福系数", 
            _income == _expect, 
            "实际 " + str(_income) + " 期望 " + str(_expect)
        )
        if _income <= _prev_income:
            _increasing = false
        _prev_income = _income

    _check("收入随税率档位递增", _increasing)

    _data["tax_ratio"] = EconomyConfig.TAX_RATIO_DEFAULT


# ------------------------------------------------------------------ 2. 系数

func _test_coefficients() -> void :
    _check("税率系数 10/20/30% = 0.5/1.0/1.5", (
        is_equal_approx(EconomyTaxUtils.get_tax_coefficient(0.1), 0.5)\
and is_equal_approx(EconomyTaxUtils.get_tax_coefficient(0.2), 1.0)\
and is_equal_approx(EconomyTaxUtils.get_tax_coefficient(0.3), 1.5)
    ))
    _check("幸福系数 500 = 1.0", is_equal_approx(EconomyTaxUtils.get_happiness_coefficient(500.0), 1.0))
    _check("幸福系数 750 = 1.5", is_equal_approx(EconomyTaxUtils.get_happiness_coefficient(750.0), 1.5))
    _check("幸福系数 1000 = 2.0（封顶）", is_equal_approx(EconomyTaxUtils.get_happiness_coefficient(1000.0), 2.0))
    _check("幸福系数 375 = 0.5", is_equal_approx(EconomyTaxUtils.get_happiness_coefficient(375.0), 0.5))
    _check("幸福系数 250 = 0.1（触底）", is_equal_approx(EconomyTaxUtils.get_happiness_coefficient(250.0), 0.1))
    _check("幸福系数 0 = 0.1（不会跌成 0）", is_equal_approx(EconomyTaxUtils.get_happiness_coefficient(0.0), 0.1))
    _check("幸福度越低系数跌得越快（非线性）", (
        EconomyTaxUtils.get_happiness_coefficient(500.0) - EconomyTaxUtils.get_happiness_coefficient(375.0)) > (
        EconomyTaxUtils.get_happiness_coefficient(625.0) - EconomyTaxUtils.get_happiness_coefficient(500.0)
    ))

    # 幸福度过低 → 收入只剩一成（减产）
    var _data: Dictionary = _fief_data()
    var _happiness_backup: float = _data.happiness_level
    _data["tax_ratio"] = 0.2
    _data["happiness_level"] = 500.0
    var _income_normal: int = LocationUtils.get_pending_income_daily(_data)
    _data["happiness_level"] = 200.0
    var _income_low: int = LocationUtils.get_pending_income_daily(_data)
    _check("幸福度 200 时收入只有幸福度 500 时的十分之一", _income_low == int(_income_normal * 0.1), "正常 " + str(_income_normal) + " 低 " + str(_income_low))
    _check("幸福度 200 时界面会提示减产", EconomyTaxUtils.is_happiness_low(_data))
    _data["happiness_level"] = _happiness_backup


# ------------------------------------------------------------------ 3. 玩家 ×2 已去掉

func _test_player_double_removed() -> void :
    var _data: Dictionary = _fief_data()
    var _belong_backup: String = _data.belong_country
    _data["tax_ratio"] = 0.2
    _data["happiness_level"] = 500.0
    var _income_before: int = LocationUtils.get_pending_income_daily(_data)
    _data["belong_country"] = WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION
    var _income_player_faction: int = LocationUtils.get_pending_income_daily(_data)
    _data["belong_country"] = _belong_backup

    _check(
        "玩家势力的领地不再有 ×2", 
        _income_player_faction == _income_before and _income_player_faction == roundi(float(_data.population_total) * EconomyConfig.INCOME_BASE_PER_POPULATION), 
        "改前 " + str(_income_before) + " 改后 " + str(_income_player_faction)
    )


# ------------------------------------------------------------------ 4. 幸福度规则

func _test_happiness_rule() -> void :
    # 20% 税率下自用物资比例长期稳定在 0.8 / 1.5 = 0.5333 左右
    var _flat_ratio: float = 0.8 / 1.5
    var _d10: float = EconomyTaxUtils.get_happiness_delta_per_period(0.1, _flat_ratio)
    var _d20: float = EconomyTaxUtils.get_happiness_delta_per_period(0.2, _flat_ratio)
    var _d30: float = EconomyTaxUtils.get_happiness_delta_per_period(0.3, _flat_ratio)
    print("  [幸福度] 物资正常时每周期变化：10% ", _d10, "  20% ", _d20, "  30% ", _d30)

    _check("税 10%：每周期上升", _d10 > 0.0)
    _check("税 20%：每周期持平（变化不到 0.01）", absf(_d20) < 0.01, "实际 " + str(_d20))
    _check("税 30%：每周期下降", _d30 < 0.0)

    _check("物资充足时恢复（20% 税、物资比例 2.5）", EconomyTaxUtils.get_happiness_delta_per_period(0.2, 2.5) > 0.0)
    _check("物资不足时下降（20% 税、物资比例 0.1）", EconomyTaxUtils.get_happiness_delta_per_period(0.2, 0.1) < 0.0)
    _check("税低 + 物资充足恢复得更快", (
        EconomyTaxUtils.get_happiness_delta_per_period(0.1, 2.5) > _d10
    ))
    # 物资最足（比例 2.5 是公式上限）时 30% 档也涨，但一定比 20% 档涨得慢：没有哪一档是白拿的
    _check("物资最足时 30% 档仍比 20% 档差", (
        EconomyTaxUtils.get_happiness_delta_per_period(0.3, 2.5) < EconomyTaxUtils.get_happiness_delta_per_period(0.2, 2.5)
    ))

    # 玩家真正能拿到的是村庄（不是测试用的城市）。用真实村庄数据算，30% 档必须真的在掉幸福度
    var _village_code: String = _find_village_code()
    if _village_code != "":
        var _village_data: Dictionary = WSLocationData.get_location_data(_village_code)
        var _village_ratio: float = EconomyTaxUtils.get_goods_ratio(_village_data)
        var _village_d10: float = EconomyTaxUtils.get_happiness_delta_per_period(0.1, _village_ratio)
        var _village_d20: float = EconomyTaxUtils.get_happiness_delta_per_period(0.2, _village_ratio)
        var _village_d30: float = EconomyTaxUtils.get_happiness_delta_per_period(0.3, _village_ratio)
        print("  [幸福度] 真实村庄 ", _village_code, " 物资比例 ", _village_ratio, " 每周期变化：10% ", _village_d10, "  20% ", _village_d20, "  30% ", _village_d30)
        _check("真实村庄：20% 档幸福度每周期上升", _village_d20 > 0.0, "实际 " + str(_village_d20))
        _check("真实村庄：30% 档幸福度每周期下降（这是 30% 档的代价）", _village_d30 < 0.0, "实际 " + str(_village_d30))
        _check("真实村庄：10% 档比 20% 档幸福度涨得快", _village_d10 > _village_d20, "10%% %s 20%% %s" % [str(_village_d10), str(_village_d20)])
    _check("每周期变化 = 每天变化 × 20 天", is_equal_approx(
        EconomyTaxUtils.get_happiness_delta_per_period(0.3, 0.4), EconomyTaxUtils.get_happiness_delta_per_day(0.3, 0.4) * 20.0
    ))
    _check("幸福度夹在 0 到 1000 之间", (
        EconomyTaxUtils.clamp_happiness_level(-50.0) == 0.0 and EconomyTaxUtils.clamp_happiness_level(5000.0) == 1000.0
    ))


# ------------------------------------------------------------------ 5. 改税率

func _test_set_tax_tier() -> void :
    var _data: Dictionary = _fief_data()

    _check("选第 3 档成功", EconomyTaxUtils.set_tax_tier(_fief_code, 2))
    _check("税率变成 0.3", is_equal_approx(float(_data.tax_ratio), 0.3))
    _check("税率 0.3 认成第 3 档", EconomyTaxUtils.get_tax_tier_index(0.3) == 2)
    _check("税率 0.2 认成第 2 档", EconomyTaxUtils.get_tax_tier_index(0.2) == 1)
    _check("不是 3 档之一的税率（0.25）也能认成最接近的一档", EconomyTaxUtils.get_tax_tier_index(0.25) == 1)

    _check("第 4 档不存在，拒绝", not EconomyTaxUtils.set_tax_tier(_fief_code, 3))
    _check("第 -1 档不存在，拒绝", not EconomyTaxUtils.set_tax_tier(_fief_code, -1))
    _check("拒绝后税率没变", is_equal_approx(float(_data.tax_ratio), 0.3))

    var _other_data: Dictionary = LocationUtils.get_location_data(_other_code)
    var _other_tax_backup: float = _other_data.tax_ratio
    _check("不是玩家领地，拒绝", not EconomyTaxUtils.set_tax_tier(_other_code, 2))
    _check("别人的据点税率没变", is_equal_approx(float(_other_data.tax_ratio), _other_tax_backup))
    _check("不存在的据点，拒绝", not EconomyTaxUtils.set_tax_tier("MWCityNotExist", 0))

    _check("选回第 2 档成功", EconomyTaxUtils.set_tax_tier(_fief_code, 1))
    _check("税率回到 0.2", is_equal_approx(float(_data.tax_ratio), 0.2))


# ------------------------------------------------------------------ 6. 存档 → 读档

func _test_save_roundtrip() -> void :
    EconomyTaxUtils.set_tax_tier(_fief_code, 2)
    var _data: Dictionary = _fief_data()
    _data["settlement_happiness_pre"] = 480.0

    # 存档函数返回的是内存里的同一份数据，这里深拷贝一份当存档（真实存档是立刻写成文件的）
    var _save: Dictionary = WSData.get_save_data().duplicate(true)
    var _location_save: Dictionary = WSLocationData.get_save_data().duplicate(true)
    _check(
        "存档里有这块地的税率 0.3", 
        is_equal_approx(float(_location_save["city_data"][_fief_code].get("tax_ratio", 0.0)), 0.3)
    )

    # 把内存里的税率改掉，再读档，看是不是恢复成存档里的
    EconomyTaxUtils.set_tax_tier(_fief_code, 0)
    WSLocationData.clear_data()
    WSLocationData.load_save_data(_location_save)
    WSData.load_save_data(_save)

    _data = _fief_data()
    _check("读档后税率还是 0.3", is_equal_approx(float(_data.tax_ratio), 0.3), "实际 " + str(_data.get("tax_ratio")))
    _check("读档后上期幸福度还在", is_equal_approx(float(CommonUtils.get_value(_data, "settlement_happiness_pre", 0.0)), 480.0))
    _check("读档后玩家领地还在", SoldierUtils.get_player_fief_code_list().has(_fief_code))
    _check("读档后 30% 档的收入能算出来", LocationUtils.get_pending_income_daily(_data) > 0)

    EconomyTaxUtils.set_tax_tier(_fief_code, 1)


# ------------------------------------------------------------------ 7. 老存档

func _test_old_save() -> void :
    # 存档函数返回的是内存里的同一份数据，这里深拷贝一份当存档（真实存档是立刻写成文件的）
    var _save: Dictionary = WSData.get_save_data().duplicate(true)
    var _location_save: Dictionary = WSLocationData.get_save_data().duplicate(true)

    # 老存档：没有 economy_data，据点数据里没有税率、幸福度、上期幸福度
    _save.erase("economy_data")
    for _code: String in _location_save["city_data"].keys():
        var _old_data: Dictionary = _location_save["city_data"][_code]
        _old_data.erase("tax_ratio")
        _old_data.erase("happiness_level")
        _old_data.erase("settlement_happiness_pre")

    WSLocationData.clear_data()
    WSLocationData.load_save_data(_location_save)
    WSData.load_save_data(_save)

    var _data: Dictionary = _fief_data()
    _check("老存档读取不崩", true)
    _check("老存档的税率是默认值 0.2", is_equal_approx(float(_data.tax_ratio), EconomyConfig.TAX_RATIO_DEFAULT))
    _check("老存档的幸福度是默认值 500", is_equal_approx(float(_data.happiness_level), 500.0))
    _check("老存档没有上期幸福度（箭头不显示）", not _data.has("settlement_happiness_pre"))
    _check(
        "老存档的收入 = 人口 × 0.15", 
        LocationUtils.get_pending_income_daily(_data) == roundi(float(_data.population_total) * EconomyConfig.INCOME_BASE_PER_POPULATION), 
        "实际 " + str(LocationUtils.get_pending_income_daily(_data))
    )
    _check("老存档读完后还能改税率", EconomyTaxUtils.set_tax_tier(_fief_code, 0))
    _check("老存档读完后税率变成 0.1", is_equal_approx(float(_data.tax_ratio), 0.1))
    _check("老存档的经营数据是默认值", int(WSData.economy_data.get("version", 0)) == EconomyConfig.LEDGER_VERSION)


# ------------------------------------------------------------------ 搭真实大地图

func _setup_world() -> void :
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

    # 给队伍加几个真实士兵，让军饷不为 0
    for _index in range(SOLDIER_COUNT):
        WSData.player_data.team.append({"uid": SOLDIER_UID, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    WSData.refresh_wages()
    _check("预计军饷大于 0", WSData.get_total_wages_interval() > 0)

    var _money_now: int = WSData.get_player_money()
    if _money_now < 100000:
        WSData.update_money(100000 - _money_now, false)
    WSData.economy_data = {}


func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


func _get_fief_settlement_pre() -> int :
    return int(_fief_data().get("settlement_income_pre", 0))


func _get_fief_pending_income() -> int :
    return int(_fief_data().get("pending_income", 0))


# ------------------------------------------------------------------ 8. 真实大地图里 20 天的结算

func _test_world_settlement() -> void :
    EconomyTaxUtils.set_tax_tier(_fief_code, 1)
    var _data: Dictionary = _fief_data()

    var _expected_pending: int = _get_fief_pending_income()
    var _daily_sum: int = 0
    var _ok_daily: bool = true
    var _detail: String = ""
    var _pre: int = 0
    var _money_before_settlement: int = 0
    var _money_after_settlement: int = 0
    var _expected_wage: int = WSData.get_total_wages_interval()

    for _day in range(1, 21):
        var _daily: int = LocationUtils.get_pending_income_daily(_data)
        if _day == 20:
            _money_before_settlement = WSData.get_player_money()
        _pass_day(_day)
        _daily_sum += _daily
        if _day < 20:
            _expected_pending += _daily
            if _get_fief_pending_income() != _expected_pending:
                _ok_daily = false
                _detail += " 第" + str(_day) + "天"
        else:
            _pre = _get_fief_settlement_pre()
            _money_after_settlement = WSData.get_player_money()

    print("  [结算] 第 20 天结算税收 ", _pre, "  当天现金 ", _money_before_settlement, " → ", _money_after_settlement, "  预计军饷 ", _expected_wage)

    _check("每天的待结算税收 = 前一天 + 当天公式收入", _ok_daily, _detail)
    _check("第 20 天结算额 = 19 天累计 + 第 20 天当日收入", _pre == _expected_pending + LocationUtils.get_pending_income_daily(_data), "实际 " + str(_pre))
    _check("结算后待结算税收清零", _get_fief_pending_income() == 0)
    _check("结算时记下了幸福度（给涨跌箭头用）", _data.has("settlement_happiness_pre"))
    _check("结算日现金变化 = 税收 - 军饷", _money_after_settlement - _money_before_settlement == _pre - _expected_wage, "实际 " + str(_money_after_settlement - _money_before_settlement))

    var _ledger: Array = EconomyUtils.get_ledger()
    _check("账本有 1 条记录", _ledger.size() == 1, "实际 " + str(_ledger.size()))
    if _ledger.size() == 1:
        var _record: Dictionary = _ledger[0]
        _check(
            "账本税收 = 据点实际结算的税收", 
            int(_record.get(EconomyConstants.CATEGORY_TAX, 0)) == _pre, 
            "账本 " + str(_record.get(EconomyConstants.CATEGORY_TAX, 0)) + " 实际 " + str(_pre)
        )
        _check(
            "账本净利润 = 现金变化", 
            int(_record.get("net_profit", 0)) == int(_record.get("end_money", 0)) - int(_record.get("start_money", 0))
        )
        _check("账本军饷 = 预计军饷", int(_record.get(EconomyConstants.CATEGORY_WAGE, 0)) == _expected_wage)

    # 税率调高后，下一天的待结算税收跟着变多
    var _daily_20: int = LocationUtils.get_pending_income_daily(_data)
    EconomyTaxUtils.set_tax_tier(_fief_code, 2)
    var _daily_30: int = LocationUtils.get_pending_income_daily(_data)
    EconomyTaxUtils.set_tax_tier(_fief_code, 0)
    var _daily_10: int = LocationUtils.get_pending_income_daily(_data)
    EconomyTaxUtils.set_tax_tier(_fief_code, 1)
    _check("调高到 30% 后每日收入变多", _daily_30 > _daily_20, "20% " + str(_daily_20) + " 30% " + str(_daily_30))
    _check("调低到 10% 后每日收入变少", _daily_10 < _daily_20, "20% " + str(_daily_20) + " 10% " + str(_daily_10))


# ------------------------------------------------------------------ 9. 真实的 EconomicSystem._one_turn()

func _test_real_one_turn_happiness() -> void :
    var _location_node: MWLocationBase = LocationUtils.get_location_node(_fief_code)
    _check("找到这块地的据点节点", _location_node != null)
    if _location_node == null:
        return

    var _economic_system: EconomicSystem = _location_node.economic_system_node
    # 测试自己按天推进，Timer 先停掉，免得两边抢
    _economic_system.timer_node.stop()

    var _data: Dictionary = _fief_data()
    _data["happiness_level"] = 500.0
    _data["tax_ratio"] = 0.2

    WSData.system_counter = 0.0
    _economic_system._one_turn()
    _check("第一次回合只记天数，幸福度不变", is_equal_approx(float(_data.happiness_level), 500.0))

    # 30% 税率，5 天
    EconomyTaxUtils.set_tax_tier(_fief_code, 2)
    var _ratio: float = EconomyTaxUtils.get_goods_ratio(_data)
    var _expect: float = 500.0 + EconomyTaxUtils.get_happiness_delta_per_day(0.3, _ratio) * 5.0
    WSData.system_counter = 5.0
    _economic_system._one_turn()
    var _h_after_30: float = _data.happiness_level
    print("  [幸福度] 30% 税率 5 天：500 → ", _h_after_30, "（物资比例 ", _ratio, "）")
    # 物资富足时 30% 税率仍能小幅回升，但比 20% 涨得慢（税率越高幸福度越差）
    _check("30% 税率比 20% 税率时幸福度更差", (
        _h_after_30 < 500.0 + EconomyTaxUtils.get_happiness_delta_per_day(0.2, _ratio) * 5.0
    ), "30% " + str(_h_after_30))
    _check("下降量 = 每天变化 × 5 天", absf(_h_after_30 - _expect) < 0.001, "实际 " + str(_h_after_30) + " 期望 " + str(_expect))

    # 10% 税率，再 5 天
    EconomyTaxUtils.set_tax_tier(_fief_code, 0)
    _ratio = EconomyTaxUtils.get_goods_ratio(_data)
    _expect = _h_after_30 + EconomyTaxUtils.get_happiness_delta_per_day(0.1, _ratio) * 5.0
    WSData.system_counter = 10.0
    _economic_system._one_turn()
    var _h_after_10: float = _data.happiness_level
    print("  [幸福度] 10% 税率 5 天：", _h_after_30, " → ", _h_after_10)
    _check("10% 税率：幸福度上升", _h_after_10 > _h_after_30)
    _check("上升量 = 每天变化 × 5 天", absf(_h_after_10 - _expect) < 0.001, "实际 " + str(_h_after_10) + " 期望 " + str(_expect))

    # 20% 税率 + 物资充足
    EconomyTaxUtils.set_tax_tier(_fief_code, 1)
    var _consumption_backup: float = _data.consumption_goods
    _data["consumption_goods"] = minf(float(_data.location_size_max), float(_data.population_total) * 0.45 * 2.0)
    _ratio = EconomyTaxUtils.get_goods_ratio(_data)
    var _h_before_goods: float = _data.happiness_level
    WSData.system_counter = 15.0
    _economic_system._one_turn()
    print("  [幸福度] 20% 税率 + 物资比例 ", _ratio, "，5 天：", _h_before_goods, " → ", _data.happiness_level)
    _check("20% 税率 + 物资充足：幸福度恢复", _data.happiness_level > _h_before_goods)
    _data["consumption_goods"] = _consumption_backup

    # 不会超过上限
    _data["happiness_level"] = 990.0
    EconomyTaxUtils.set_tax_tier(_fief_code, 0)
    WSData.system_counter = 35.0
    _economic_system._one_turn()
    _check("幸福度涨到 1000 就封顶", is_equal_approx(float(_data.happiness_level), LocationConfig.MAX_HAPPINESS_LEVEL))

    # 不会跌破下限（物资接不上时高税率一直跌）
    _data["happiness_level"] = 10.0
    var _consumption_floor_backup: float = _data.consumption_goods
    _data["consumption_goods"] = 0.0
    EconomyTaxUtils.set_tax_tier(_fief_code, 2)
    WSData.system_counter = 55.0
    _economic_system._one_turn()
    _data["consumption_goods"] = _consumption_floor_backup
    _check("幸福度跌到 0 就到底", is_equal_approx(float(_data.happiness_level), LocationConfig.MIN_HAPPINESS_LEVEL))

    # 很久没更新：一次最多结算 20 天
    _data["happiness_level"] = 500.0
    _ratio = EconomyTaxUtils.get_goods_ratio(_data)
    _expect = 500.0 + EconomyTaxUtils.get_happiness_delta_per_day(0.3, _ratio) * EconomyConfig.HAPPINESS_MAX_DAYS_PER_TURN
    WSData.system_counter = 155.0
    _economic_system._one_turn()
    _check("隔了 100 天没更新，一次只结算 20 天的变化", absf(float(_data.happiness_level) - _expect) < 0.001, "实际 " + str(_data.happiness_level) + " 期望 " + str(_expect))

    # 时间没走：不变
    var _h_now: float = _data.happiness_level
    WSData.system_counter = 155.0
    _economic_system._one_turn()
    _check("同一天再跑一次回合，幸福度不变", is_equal_approx(float(_data.happiness_level), _h_now))

    _data["happiness_level"] = 500.0
    EconomyTaxUtils.set_tax_tier(_fief_code, 1)
    _economic_system.timer_node.start()


# ------------------------------------------------------------------ 10. 账本界面里的税率行（只读）与税务官入口

func _find_fief_row(_root: Node, _row_kind: String, _location_code: String) -> HBoxContainer:
    for _child in _root.get_children():
        if _child is HBoxContainer and _child.has_meta("econ_fief_row") and _child.has_meta("econ_location_code"):
            if str(_child.get_meta("econ_fief_row")) == _row_kind and str(_child.get_meta("econ_location_code")) == _location_code:
                return _child
    return null


func _find_buttons(_row: Node) -> Array:
    var _result: Array = []
    for _child in _row.get_children():
        if _child is Button:
            _result.append(_child)
    return _result


func _find_labels(_row: Node) -> Array:
    var _result: Array = []
    for _child in _row.get_children():
        if _child is Label:
            _result.append(_child)
    return _result


func _test_tax_ui() -> void :
    var _data: Dictionary = _fief_data()
    _data["tax_ratio"] = 0.2
    _data["settlement_happiness_pre"] = 480.0
    _data["happiness_level"] = 512.0

    var _mask: = INCOME_DETAIL_MASK.instantiate()
    add_child(_mask)
    _mask.init()
    await get_tree().process_frame

    var _interface: Control = _mask.income_detail_interface_node
    var _tax_row: HBoxContainer = _find_fief_row(_interface.v_box_container_node, "tax", _fief_code)
    _check("账本里有这块地的税率行", _tax_row != null)
    if _tax_row == null:
        _mask.queue_free()
        return

    # 账本里的税率行只读：没有按钮，只显示当前税率和去哪改
    var _buttons: Array = _find_buttons(_tax_row)
    _check("账本里的税率行没有按钮（只读）", _buttons.is_empty(), "实际 " + str(_buttons.size()))

    var _tax_labels: Array = _find_labels(_tax_row)
    _check("税率行有 3 个标签（行名 + 当前税率 + 去哪改）", _tax_labels.size() == 3, "实际 " + str(_tax_labels.size()))
    if _tax_labels.size() == 3:
        _check("税率行显示当前税率 20%", _tax_labels[1].text == "20%", "实际 " + _tax_labels[1].text)
        _check("税率行提示去村庄厅找税务官", _tax_labels[2].text == EconomyTextConstants.FIEF_TAX_READONLY_HINT, "实际 " + _tax_labels[2].text)

    var _daily_row: HBoxContainer = _find_fief_row(_interface.v_box_container_node, "daily", _fief_code)
    _check("账本里有这块地的每日税金行", _daily_row != null)
    if _daily_row != null:
        var _daily_label: Label = _daily_row.get_child(_daily_row.get_child_count() - 1)
        var _expect_text: String = RollingNumberLabel.format_amount(LocationUtils.get_pending_income_daily(_data)) + " " + EconomyConstants.MONEY_UNIT
        _check("每日税金行显示新税率下的收入", _daily_label.text == _expect_text, "实际 " + _daily_label.text + " 期望 " + _expect_text)

    var _happiness_row: HBoxContainer = _find_fief_row(_interface.v_box_container_node, "happiness", _fief_code)
    _check("账本里有这块地的幸福度行", _happiness_row != null)
    if _happiness_row != null:
        var _delta_count: int = 0
        for _child in _happiness_row.get_children():
            if _child is DeltaLabel:
                _delta_count += 1
                _check("幸福度有涨跌箭头", _child.visible and _child.get_delta() == 32, "实际 " + str(_child.get_delta()))
        _check("幸福度行有 1 个涨跌箭头", _delta_count == 1, "实际 " + str(_delta_count))

    # 别的据点不会出现在这里（它不是玩家领地）
    _check("不是玩家领地的据点没有税率行", _find_fief_row(_interface.v_box_container_node, "tax", _other_code) == null)

    _mask.queue_free()
    await get_tree().process_frame
    _data["tax_ratio"] = 0.2


# ------------------------------------------------------------------ 11. 税务官入口（村庄厅）

# 找一座真实的村庄据点（不是城市），拿它当玩家的村庄
func _find_village_code() -> String:
    for _code: String in WSLocationData.city_data.keys():
        if not _code.contains("Village"):
            continue
        var _data: Dictionary = WSLocationData.city_data[_code]
        if str(_data.get("type", "")) != LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            continue
        return _code
    return ""


func _test_tax_officer() -> void :
    var _village_code: String = _find_village_code()
    _check("找到一座真实村庄", _village_code != "")
    if _village_code == "":
        return

    # 村庄不在封地里 → 不显示税务官
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    var _fief_backup: Array = _hero.get("fief_info", []).duplicate()
    _hero["fief_info"] = [_fief_code]
    _check("村庄不在玩家封地里，不算玩家村庄", not EconomyTaxUtils.is_player_village(_village_code))

    # 村庄在封地里 → 算玩家村庄
    _hero["fief_info"] = [_village_code]
    _check("村庄在玩家封地里，算玩家村庄", EconomyTaxUtils.is_player_village(_village_code))
    _check("城市即使写进封地也不算村庄", not EconomyTaxUtils.is_player_village(_fief_code))

    # 村庄厅卡片列表里有税务官，卡片不带头像
    var _special_build_res = load("res://tscn/game/mwBuild/specialBuild/SpecialBuildInterface.tscn")
    _check("村庄厅界面能加载", _special_build_res != null)
    if _special_build_res != null:
        var _hall: Control = _special_build_res.instantiate()
        add_child(_hall)
        _hall.init(_village_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.MOD_VILLAGE_HALL, "")
        await get_tree().process_frame

        var _card_list: LocationCharacterCardList = _hall.location_character_card_list_node
        var _has_tax_officer: bool = false
        var _tax_officer_hides_portrait: bool = false
        for _card in _card_list.v_box_container_node.get_children():
            var _npc_info: Dictionary = _card.get_npc_info()
            if str(_npc_info.get("npc_uid", "")) == EconomyTaxUtils.NPC_UID_TAX_OFFICER:
                _has_tax_officer = true
                _tax_officer_hides_portrait = bool(_npc_info.get("hide_portrait", false))
        _check("玩家村庄的村庄厅里有税务官卡片", _has_tax_officer)
        _check("税务官卡片不显示头像", _tax_officer_hides_portrait)

        # 不是玩家的村庄 → 卡片列表里没有税务官
        _hero["fief_info"] = [_fief_code]
        _hall.init(_village_code, LocationConstants.CITY_LOCATION_TYPE_ENUM.MOD_VILLAGE_HALL, "")
        await get_tree().process_frame
        var _has_tax_officer_after: bool = false
        for _card in _card_list.v_box_container_node.get_children():
            if str(_card.get_npc_info().get("npc_uid", "")) == EconomyTaxUtils.NPC_UID_TAX_OFFICER:
                _has_tax_officer_after = true
        _check("不是玩家的村庄，村庄厅里没有税务官", not _has_tax_officer_after)
        _hall.queue_free()
        await get_tree().process_frame

    # 税务官对话：三个税率选项，数字用 EconomyTaxUtils 算
    _hero["fief_info"] = [_village_code]
    DialogueCustomUtils.tax_officer_prepare(_village_code)

    var _dialogue_gd: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(EconomyTaxUtils.NPC_UID_TAX_OFFICER)
    _check("税务官对话类能加载", _dialogue_gd != null)
    if _dialogue_gd != null:
        var _template: Dictionary = _dialogue_gd.get_current_dialogue_template()
        var _option_node: Dictionary = _template.get("next", {}).get("next", {})
        _check("税务官对话能走到选项", _option_node.get("step_type", -1) == DialogueConstants.STEP_TYPE_ENUM.OPTION)
        var _option_names: Array = []
        for _option_json: Dictionary in _option_node.get("option_list", []):
            _option_names.append(str(_option_json.get("oname", "")))
        _check("三个税率选项：税率 10% / 税率 20% / 税率 30%", (
            _option_names.has("税率 10%") and _option_names.has("税率 20%") and _option_names.has("税率 30%")
        ), "实际 " + str(_option_names))
        _check("选项里没有 40%", not _option_names.has("税率 40%"), "实际 " + str(_option_names))

    # 对话里显示当前税率、这一档每期税金、幸福度预计每期变化
    var _village_data: Dictionary = LocationUtils.get_location_data(_village_code)
    _village_data["tax_ratio"] = 0.2
    var _state_text: String = DialogueCustomUtils.tax_officer_get_state_text()
    _check("对话里显示当前税率 20%", _state_text.contains("20%"), "实际 " + _state_text)
    _check("对话里显示每期税金", _state_text.contains("每期税金"), "实际 " + _state_text)
    _check("对话里显示幸福度每期变化", _state_text.contains("幸福度每期"), "实际 " + _state_text)
    # 实测：原版对话框只装得下 3 行半，多一行会被裁掉。开场固定 3 行
    _check("开场只有 3 行（不超出对话框）", _state_text.split("\n").size() == 3, "实际 " + str(_state_text.split("\n").size()) + " 行：" + _state_text)
    _check("开场第一行是眼下这一档", _state_text.begins_with("眼下税率 20%"), "实际 " + _state_text)

    var _per_period: int = EconomyTaxUtils.get_income_daily_at_tax_ratio(_village_data, 0.3) * TeamConfig.WAGES_INTERVAL_DAYS
    _check("30% 档每期税金 = 每日税金 × 20 天", _state_text.contains(str(_per_period)), "每期 " + str(_per_period) + " 实际 " + _state_text)
    _check("预览不改存档里的税率", is_equal_approx(float(_village_data.tax_ratio), 0.2), "实际 " + str(_village_data.tax_ratio))

    # 选完真的改税率，并且回一句话说明现在是多少
    DialogueCustomUtils.tax_officer_set_tier_30()
    _check("选税率 30% 后村庄税率变成 0.3", is_equal_approx(float(_village_data.tax_ratio), 0.3), "实际 " + str(_village_data.tax_ratio))
    var _changed_text: String = DialogueCustomUtils.tax_officer_get_changed_text()
    _check("选完回一句：现在税率 30%", _changed_text.contains("30%"), "实际 " + _changed_text)

    DialogueCustomUtils.tax_officer_set_tier_10()
    _check("选税率 10% 后村庄税率变成 0.1", is_equal_approx(float(_village_data.tax_ratio), 0.1), "实际 " + str(_village_data.tax_ratio))

    # 不是玩家的村庄：改不动
    _hero["fief_info"] = [_fief_code]
    DialogueCustomUtils.tax_officer_prepare(_village_code)
    DialogueCustomUtils.tax_officer_set_tier_20()
    _check("不是玩家的村庄，税率改不动", is_equal_approx(float(_village_data.tax_ratio), 0.1), "实际 " + str(_village_data.tax_ratio))

    # 还原
    _hero["fief_info"] = _fief_backup
    DialogueCustomUtils.tax_officer_prepare("")
