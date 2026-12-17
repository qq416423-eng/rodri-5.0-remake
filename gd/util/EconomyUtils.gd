# 经营支柱: 账本逻辑（M1）
#
# 规则：
#   - 计时只用 WSData.system_counter 和 TeamConfig.WAGES_INTERVAL_DAYS，不新建 Timer
#   - 数据放在 WSData.economy_data，随 get_save_data() / load_save_data() 存取，缺字段给默认值
#   - 这里只记账，不改钱；钱一律走 WSData.get_player_money() / update_money()
#   - 「其他收支」是差额兜底：周期结束时用实际现金变化减去已记分类的净额。
#     所以账本的净利润永远等于 WSData.get_player_money() 的实际变化，不会对不上账。
class_name EconomyUtils


# ------------------------------------------------------------------ 数据

static func get_economy_data() -> Dictionary:
    var _data: Dictionary = WSData.economy_data
    _ensure_fields(_data)
    return _data


static func _ensure_fields(_data: Dictionary) -> void :
    if not _data.has("version"):
        _data["version"] = EconomyConfig.LEDGER_VERSION
    if not (_data.get("accum") is Dictionary):
        _data["accum"] = {}
    if not (_data.get("ledger") is Array):
        _data["ledger"] = []
    if not _data.has("period_index"):
        _data["period_index"] = get_period_index()
    if not _data.has("period_start_money"):
        _data["period_start_money"] = WSData.get_player_money()
    if not _data.has("period_start_day"):
        _data["period_start_day"] = int(WSData.get_system_counter())


# 当前是第几个结算周期（从 0 开始）。周期 0 = 第 0 到 20 天，周期 1 = 第 20 到 40 天
static func get_period_index() -> int :
    return floori(float(int(WSData.get_system_counter())) / float(TeamConfig.WAGES_INTERVAL_DAYS))


# ------------------------------------------------------------------ 记账

static func record_income(_amount: int, _category: String = EconomyConstants.CATEGORY_OTHER_INCOME) -> void :
    if _amount <= 0:
        return
    var _accum: Dictionary = get_economy_data()["accum"]
    _accum[_category] = int(_accum.get(_category, 0)) + _amount


static func record_spend(_amount: int, _category: String = EconomyConstants.CATEGORY_OTHER_SPEND) -> void :
    if _amount <= 0:
        return
    var _accum: Dictionary = get_economy_data()["accum"]
    _accum[_category] = int(_accum.get(_category, 0)) + _amount


# ------------------------------------------------------------------ 周期结算

# 跨周期时把上一期结算成一条账本记录。返回是否真的结算了一期。
# 每天调用一次即可（见 on_day_pass），重复调用不会重复结算。
static func close_period_if_needed() -> bool:
    var _data: Dictionary = get_economy_data()
    var _now_index: int = get_period_index()
    if int(_data.get("period_index", _now_index)) == _now_index:
        return false
    _close_period(_data, _now_index)
    return true


static func _close_period(_data: Dictionary, _new_index: int) -> void :
    var _accum: Dictionary = _data["accum"]
    var _start_money: int = int(_data.get("period_start_money", WSData.get_player_money()))
    var _end_money: int = WSData.get_player_money()
    var _today: int = int(WSData.get_system_counter())

    var _income: int = 0
    for _category: String in EconomyConstants.INCOME_CATEGORY_LIST:
        _income += int(_accum.get(_category, 0))
    var _spend: int = 0
    for _category: String in EconomyConstants.SPEND_CATEGORY_LIST:
        _spend += int(_accum.get(_category, 0))

    # 差额兜底：实际现金变化 - 已记分类净额 = 其他收支
    var _other_net: int = (_end_money - _start_money) - (_income - _spend)
    if _other_net > 0:
        _accum[EconomyConstants.CATEGORY_OTHER_INCOME] = int(_accum.get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) + _other_net
        _income += _other_net
    elif _other_net < 0:
        _accum[EconomyConstants.CATEGORY_OTHER_SPEND] = int(_accum.get(EconomyConstants.CATEGORY_OTHER_SPEND, 0)) + (- _other_net)
        _spend += - _other_net

    var _record: Dictionary = {
        "period_index": int(_data.get("period_index", _new_index)),
        "start_day": int(_data.get("period_start_day", 0)),
        "end_day": _today,
        "start_money": _start_money,
        "end_money": _end_money,
        "income_total": _income,
        "spend_total": _spend,
        "net_profit": _end_money - _start_money,
        "unpaid_wages": int(WSData.get_unpaid_wages()),
    }
    for _category: String in EconomyConstants.INCOME_CATEGORY_LIST:
        _record[_category] = int(_accum.get(_category, 0))
    for _category: String in EconomyConstants.SPEND_CATEGORY_LIST:
        _record[_category] = int(_accum.get(_category, 0))

    var _ledger: Array = _data["ledger"]
    _ledger.append(_record)
    while _ledger.size() > EconomyConfig.LEDGER_MAX_PERIODS:
        _ledger.pop_front()

    _data["accum"] = {}
    _data["period_index"] = _new_index
    _data["period_start_money"] = _end_money
    _data["period_start_day"] = _today


# ------------------------------------------------------------------ 读数（给界面用）

# 本期至今的汇总。还没结算，所以「其他收支」是按当前现金估出来的。
static func get_current() -> Dictionary:
    var _data: Dictionary = get_economy_data()
    var _accum: Dictionary = _data["accum"]
    var _start_money: int = int(_data.get("period_start_money", 0))
    var _money: int = WSData.get_player_money()

    var _result: Dictionary = {
        "period_index": int(_data.get("period_index", 0)),
        "period_start_day": int(_data.get("period_start_day", 0)),
        "period_start_money": _start_money,
        "money": _money,
        "days_left": get_days_until_wage(),
    }

    var _income: int = 0
    for _category: String in EconomyConstants.INCOME_CATEGORY_LIST:
        var _value: int = int(_accum.get(_category, 0))
        _result[_category] = _value
        _income += _value
    var _spend: int = 0
    for _category: String in EconomyConstants.SPEND_CATEGORY_LIST:
        var _value: int = int(_accum.get(_category, 0))
        _result[_category] = _value
        _spend += _value

    var _cash_change: int = _money - _start_money
    _result["income_total"] = _income
    _result["spend_total"] = _spend
    _result["cash_change"] = _cash_change
    _result["other_net"] = _cash_change - (_income - _spend)
    _result["net_profit"] = _cash_change
    return _result


# 最近几期已结算的账本（越靠后越新）
static func get_ledger() -> Array:
    return get_economy_data()["ledger"]


# 上一期的记录，没有则返回空字典
static func get_last_period() -> Dictionary:
    var _ledger: Array = get_ledger()
    if _ledger.is_empty():
        return {}
    return _ledger[_ledger.size() - 1]


# ------------------------------------------------------------------ 发饷预警

# 距离下次发饷还有几天。发饷当天是 20（和游戏里 int(天数) % 20 == 0 的判断一致）
static func get_days_until_wage() -> int :
    var _interval: int = TeamConfig.WAGES_INTERVAL_DAYS
    return _interval - int(WSData.get_system_counter()) % _interval


# 预计下次要发的军饷：随行 + 驻军 + 上期欠饷 + 设施工人军饷（估算值，由调用方传入）
static func get_expected_wages(_facility_wage_estimate: int = 0) -> int :
    return int(WSData.get_total_wages_interval()) + int(WSData.get_unpaid_wages()) + _facility_wage_estimate


# 返回发饷预警信息。is_warning 为真时界面和消息都要提示。
static func get_wage_warning(_facility_wage_estimate: int = 0) -> Dictionary:
    var _days_left: int = get_days_until_wage()
    var _expected: int = get_expected_wages(_facility_wage_estimate)
    var _money: int = WSData.get_player_money()
    var _shortage: int = _expected - _money
    if _shortage < 0:
        _shortage = 0
    return {
        "days_left": _days_left,
        "expected": _expected,
        "money": _money,
        "shortage": _shortage,
        "is_warning": _expected > 0 and _shortage > 0 and _days_left <= EconomyConfig.WAGE_WARN_DAYS,
    }


# ------------------------------------------------------------------ 每日钩子

# 每天在每日结算链的最后调用一次（当天所有收支都发生完之后）。
# 做两件事：跨周期就结算上一期账；发饷前现金不够就提示（每天最多提示一次）。
# 设施工人军饷的估算值顺手存进 economy_data，账本界面打开时直接读，不用再算一遍。
static func on_day_pass(_facility_wage_estimate: int = 0) -> void :
    get_economy_data()["facility_wage_estimate"] = _facility_wage_estimate
    close_period_if_needed()
    # 经营支柱 M2: 清掉今天到期的临时价格修正（到期当天不再生效）
    EconomyPriceUtils.purge_expired_price_modifiers()
    _check_wage_warning(_facility_wage_estimate)


static func _check_wage_warning(_facility_wage_estimate: int) -> void :
    var _warning: Dictionary = get_wage_warning(_facility_wage_estimate)
    if not bool(_warning.get("is_warning", false)):
        return

    var _data: Dictionary = get_economy_data()
    var _today: int = int(WSData.get_system_counter())
    if int(_data.get("wage_warn_day", -1)) == _today:
        return
    _data["wage_warn_day"] = _today

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.WAGE_WARNING,
        [
            _warning["days_left"], _warning["expected"], _warning["money"], _warning["shortage"]
        ]
    )
