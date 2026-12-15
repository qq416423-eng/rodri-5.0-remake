# 经营支柱 M1: 账本自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-5.0-remake \
#     res://tscn/test/EconLedgerTest.tscn
#
# 用真实的 WSData、真实的 get_save_data() / load_save_data()，不用假字典代替游戏数据。
extends Node

var _pass: int = 0
var _fail: int = 0


func _ready() -> void :
    _run_all()
    print("ECON_LEDGER_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# 给 WSData 一个最小可用的状态（空场景下没有存档）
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


func _run_all() -> void :
    _test_defaults()
    _test_record_and_close()
    _test_no_double_close()
    _test_ledger_matches_money()
    _test_old_save()
    _test_save_roundtrip()
    _test_wage_warning()
    _test_facility_estimate()


# 1. 老存档（没有 economy_data）读进来是默认值，不崩
func _test_defaults() -> void :
    _reset_state(1000, 5.0)
    var _data: Dictionary = EconomyUtils.get_economy_data()
    _check("默认值 version", int(_data.get("version", 0)) == EconomyConfig.LEDGER_VERSION)
    _check("默认值 accum 是字典", _data.get("accum") is Dictionary)
    _check("默认值 ledger 是数组", _data.get("ledger") is Array)
    _check("默认值 period_index", int(_data.get("period_index", -1)) == 0)
    _check("默认值 period_start_money", int(_data.get("period_start_money", -1)) == 1000)


# 2. 记账后跨周期会结算成一条记录
func _test_record_and_close() -> void :
    _reset_state(1000, 0.0)
    EconomyUtils.record_income(500, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(300, EconomyConstants.CATEGORY_WAGE)
    EconomyUtils.record_spend(200, EconomyConstants.CATEGORY_BUILD)

    var _current: Dictionary = EconomyUtils.get_current()
    _check("本期税收", int(_current.get(EconomyConstants.CATEGORY_TAX, 0)) == 500)
    _check("本期军饷", int(_current.get(EconomyConstants.CATEGORY_WAGE, 0)) == 300)
    _check("本期建设", int(_current.get(EconomyConstants.CATEGORY_BUILD, 0)) == 200)
    _check("本期未结算时 ledger 为空", EconomyUtils.get_ledger().is_empty())

    # 模拟真实的现金变化：+500 税收，-300 军饷，-200 建设
    WSData.player_data["money"] = 1000 + 500 - 300 - 200
    WSData.system_counter = 20.0
    var _closed: bool = EconomyUtils.close_period_if_needed()
    _check("跨周期触发结算", _closed)

    var _ledger: Array = EconomyUtils.get_ledger()
    _check("结算后有 1 条记录", _ledger.size() == 1, "实际 " + str(_ledger.size()))
    if _ledger.size() == 1:
        var _record: Dictionary = _ledger[0]
        _check("记录 period_index=0", int(_record.get("period_index", -1)) == 0)
        _check("记录税收 500", int(_record.get(EconomyConstants.CATEGORY_TAX, 0)) == 500)
        _check("记录军饷 300", int(_record.get(EconomyConstants.CATEGORY_WAGE, 0)) == 300)
        _check("记录建设 200", int(_record.get(EconomyConstants.CATEGORY_BUILD, 0)) == 200)
        _check("记录收入合计 500", int(_record.get("income_total", 0)) == 500)
        _check("记录支出合计 500", int(_record.get("spend_total", 0)) == 500)
        _check("记录净利润 0", int(_record.get("net_profit", -1)) == 0)
        _check("记录起止天数", int(_record.get("start_day", -1)) == 0 and int(_record.get("end_day", -1)) == 20)

    _check("结算后本期累计清零", int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_TAX, -1)) == 0)


# 3. 同一周期内重复调用不会重复结算
func _test_no_double_close() -> void :
    _reset_state(1000, 0.0)
    EconomyUtils.record_income(100, EconomyConstants.CATEGORY_TAX)
    WSData.player_data["money"] = 1100
    WSData.system_counter = 20.0

    _check("第一次结算", EconomyUtils.close_period_if_needed())
    _check("同一天第二次不结算", not EconomyUtils.close_period_if_needed())
    _check("第二天也不结算", not EconomyUtils.close_period_if_needed())
    WSData.system_counter = 39.0
    _check("周期内最后一天不结算", not EconomyUtils.close_period_if_needed())
    WSData.system_counter = 40.0
    _check("下一个周期结算", EconomyUtils.close_period_if_needed())
    _check("一共 2 条记录", EconomyUtils.get_ledger().size() == 2, "实际 " + str(EconomyUtils.get_ledger().size()))


# 4. 账本净利润 = 实际钱的变化（含没单独记的收支）
func _test_ledger_matches_money() -> void :
    _reset_state(5000, 0.0)
    EconomyUtils.record_income(800, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(600, EconomyConstants.CATEGORY_WAGE)
    # 模拟一趟买卖赚 450（没单独记账，应该落到「其他收入」）
    WSData.player_data["money"] = 5000 + 800 - 600 + 450
    WSData.system_counter = 20.0
    EconomyUtils.close_period_if_needed()

    var _record: Dictionary = EconomyUtils.get_last_period()
    _check("净利润 = 实际现金变化 650", int(_record.get("net_profit", -1)) == 650, "实际 " + str(_record.get("net_profit", -1)))
    _check("其他收入 = 450", int(_record.get(EconomyConstants.CATEGORY_OTHER_INCOME, -1)) == 450)
    _check("收入合计 = 实际进账 1250", int(_record.get("income_total", -1)) == 1250)
    _check("支出合计 = 600", int(_record.get("spend_total", -1)) == 600)
    _check(
        "收入 - 支出 = 净利润",
        int(_record.get("income_total", 0)) - int(_record.get("spend_total", 0)) == int(_record.get("net_profit", -1))
    )


# 5. 老存档（完全没有 economy_data 这个键）能读，不崩，新字段是默认值
func _test_old_save() -> void :
    _reset_state(2000, 30.0)
    var _old_save: Dictionary = {
        "system_counter": 30.0,
        "player_data": {"money": 2000, "team": [], "goods": [], "morale": 60.0},
    }
    WSData.load_save_data(_old_save)
    _check("老存档读取不崩，version 是默认值", int(WSData.economy_data.get("version", 0)) == EconomyConfig.LEDGER_VERSION)
    _check("老存档 ledger 是空数组", WSData.economy_data.get("ledger") is Array and WSData.economy_data.get("ledger").is_empty())
    _check("老存档 accum 是空字典", WSData.economy_data.get("accum") is Dictionary and WSData.economy_data.get("accum").is_empty())
    _check("老存档读取后 get_current 不崩", EconomyUtils.get_current().has("net_profit"))
    _check("老存档读取后 get_wage_warning 不崩", EconomyUtils.get_wage_warning().has("is_warning"))


# 6. 存档 → 读档后账本数据还在，进行中的累计不丢
func _test_save_roundtrip() -> void :
    _reset_state(3000, 0.0)
    EconomyUtils.record_income(700, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(400, EconomyConstants.CATEGORY_BUILD)
    WSData.player_data["money"] = 3300
    WSData.system_counter = 20.0
    EconomyUtils.close_period_if_needed()
    # 第二期进行中
    EconomyUtils.record_income(120, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(90, EconomyConstants.CATEGORY_WAGE)
    WSData.system_counter = 25.0

    # 注意：真实的 WSData.get_save_data() 需要世界场景和玩家队伍节点，空测试场景里跑不了
    # （会报 Invalid access to property 'uid' 和 mworld_scene 为 Nil）。
    # 所以这里只验证读档这一半；存档写出那一半在端到端实测（EconLedgerE2ETest）里用真实的 get_save_data() 验证。
    var _save: Dictionary = {
        "system_counter": WSData.system_counter,
        "player_data": WSData.player_data,
        "economy_data": WSData.economy_data,
    }

    # 清空后再读档
    WSData.economy_data = {}
    WSData.load_save_data(_save)

    _check("读档后 economy_data 被恢复", WSData.economy_data.has("ledger"))
    _check("读档后 ledger 还有 1 条", EconomyUtils.get_ledger().size() == 1, "实际 " + str(EconomyUtils.get_ledger().size()))
    var _record: Dictionary = EconomyUtils.get_last_period()
    _check("读档后上期税收 700", int(_record.get(EconomyConstants.CATEGORY_TAX, 0)) == 700)
    _check("读档后上期建设 400", int(_record.get(EconomyConstants.CATEGORY_BUILD, 0)) == 400)
    _check("读档后上期净利润 300", int(_record.get("net_profit", -1)) == 300)

    var _current: Dictionary = EconomyUtils.get_current()
    _check("读档后本期税收 120 还在", int(_current.get(EconomyConstants.CATEGORY_TAX, 0)) == 120)
    _check("读档后本期军饷 90 还在", int(_current.get(EconomyConstants.CATEGORY_WAGE, 0)) == 90)
    _check("读档后 period_index = 1", int(_current.get("period_index", -1)) == 1)

    # 读档后继续跑到下一个周期，不会重复结算
    WSData.system_counter = 40.0
    _check("读档后跨周期只结算一次", EconomyUtils.close_period_if_needed())
    _check("读档后 ledger 共 2 条", EconomyUtils.get_ledger().size() == 2, "实际 " + str(EconomyUtils.get_ledger().size()))


# 7. 发饷预警：还剩 3 天内且现金不够才提示，每天最多一次
func _test_wage_warning() -> void :
    _reset_state(100, 17.0)
    # 没有士兵时预计军饷是 0，不该预警
    _check("没有军饷时不预警", not bool(EconomyUtils.get_wage_warning().get("is_warning", true)))

    # 造一个欠饷：预计军饷 = 欠饷 + 估算值
    WSData.unpaid_wages = 500
    _check("还剩 3 天且钱不够 → 预警", bool(EconomyUtils.get_wage_warning().get("is_warning", false)))
    _check("还差 400", int(EconomyUtils.get_wage_warning().get("shortage", -1)) == 400)
    _check("预计军饷 500", int(EconomyUtils.get_wage_warning().get("expected", -1)) == 500)

    WSData.system_counter = 15.0
    _check("还剩 5 天 → 不预警", not bool(EconomyUtils.get_wage_warning().get("is_warning", true)))

    WSData.system_counter = 17.0
    WSData.player_data["money"] = 600
    _check("钱够 → 不预警", not bool(EconomyUtils.get_wage_warning().get("is_warning", true)))

    WSData.player_data["money"] = 100
    WSData.system_counter = 20.0
    _check("发饷当天不预警（已发过）", not bool(EconomyUtils.get_wage_warning().get("is_warning", true)))

    # 每天最多提示一次
    _reset_state(100, 17.0)
    WSData.unpaid_wages = 500
    var _before: int = GlobalMessageInterface.message_list.size()
    EconomyUtils.on_day_pass()
    var _after_first: int = GlobalMessageInterface.message_list.size()
    EconomyUtils.on_day_pass()
    var _after_second: int = GlobalMessageInterface.message_list.size()
    _check("第一次 on_day_pass 发出一条预警", _after_first > _before, "前 " + str(_before) + " 后 " + str(_after_first))
    _check("同一天第二次不再发", _after_second == _after_first)


# 8. 设施工人军饷估算：星级兜底路径，俘虏不计费
func _test_facility_estimate() -> void :
    _reset_state(1000, 10.0)
    var _wage_script = load("res://gd/game/mwBuild/specialBuild/ModWageSystem.gd")
    _check("ModWageSystem 能加载", _wage_script != null)
    if _wage_script == null:
        return

    var _wage_obj = _wage_script.new()
    _check("没有工人时估算是 0", _wage_obj.estimate_facility_extra_wage([], []) == 0)

    # 队伍为空（≤3 人）走星级兜底：3 星日饷 25 × 20 天 = 500，再 ×1.2 = 600
    var _workers: Array = [{"star": 3, "is_prisoner": false}]
    _check("1 个 3 星工人 = 600", _wage_obj.estimate_facility_extra_wage(_workers, []) == 600, "实际 " + str(_wage_obj.estimate_facility_extra_wage(_workers, [])))

    # 俘虏不额外收费
    var _prisoners: Array = [{"star": 5, "is_prisoner": true}]
    _check("俘虏不算钱", _wage_obj.estimate_facility_extra_wage(_prisoners, []) == 0)

    # 两个工人：伐木场 3 星 + 采矿场 1 星（10×20=200），合计 (500+200)×1.2 = 840
    var _mine_workers: Array = [{"star": 1, "is_prisoner": false}]
    _check("两个工人 = 840", _wage_obj.estimate_facility_extra_wage(_workers, _mine_workers) == 840, "实际 " + str(_wage_obj.estimate_facility_extra_wage(_workers, _mine_workers)))
