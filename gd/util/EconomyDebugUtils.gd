# 经营支柱 M0.5: 调试面板的逻辑
#
# 规则：
#   - 只调正式接口：钱走 WSData.update_money() / get_player_money()，
#     声望走 WSData.plus_player_reputation_value()，读数走 EconomyUtils 和 LocationUtils
#   - 不改任何结算逻辑，不新建 Timer，不改 Engine.time_scale
#   - 调试产生的所有数据都放在 WSData.economy_data["debug_data"] 这一个字典里，随存档读写；
#     「清除调试数据」就是把这个字典清空
#   - 加钱、扣钱同时在账本上记一笔「其他收入 / 其他支出」，所以账本的净利润
#     仍然等于实际现金变化，存档里的钱都能对上账
#   - 清除调试数据只清记录，不动玩家的钱和声望：钱和声望是走正式接口改的，
#     已经和玩家自己的钱混在一起，硬扣回去会和花出去的东西对不上

class_name EconomyDebugUtils


# 玩家英雄数据里存声望的字段名（现有字段，不是新增的）
const REPUTATION_FIELD: String = "reputation_value"


# ------------------------------------------------------------------ 开关

static func is_enabled() -> bool:
    return EconomyDebugConstants.ECONOMY_DEBUG


# ------------------------------------------------------------------ 调试数据（放在 WSData.economy_data 里）

static func get_debug_data() -> Dictionary:
    var _economy_data: Dictionary = EconomyUtils.get_economy_data()
    var _debug_data = _economy_data.get(EconomyDebugConstants.DEBUG_DATA_KEY)
    if not (_debug_data is Dictionary):
        _debug_data = {}
        _economy_data[EconomyDebugConstants.DEBUG_DATA_KEY] = _debug_data

    _ensure_fields(_debug_data)
    return _debug_data


# 老存档或被改坏的存档里字段缺失、类型不对时补默认值
static func _ensure_fields(_debug_data: Dictionary) -> void :
    if not (_debug_data.get(EconomyDebugConstants.FIELD_LOG) is Array):
        _debug_data[EconomyDebugConstants.FIELD_LOG] = []
    if not _debug_data.has(EconomyDebugConstants.FIELD_MONEY_ADDED):
        _debug_data[EconomyDebugConstants.FIELD_MONEY_ADDED] = 0
    if not _debug_data.has(EconomyDebugConstants.FIELD_MONEY_SPENT):
        _debug_data[EconomyDebugConstants.FIELD_MONEY_SPENT] = 0
    if not _debug_data.has(EconomyDebugConstants.FIELD_REPUTATION_ADDED):
        _debug_data[EconomyDebugConstants.FIELD_REPUTATION_ADDED] = 0.0


# 调试数据的汇总（给界面和测试看）
static func get_debug_summary() -> Dictionary:
    var _debug_data: Dictionary = get_debug_data()
    var _log: Array = _debug_data[EconomyDebugConstants.FIELD_LOG]
    return {
        "log_count": _log.size(),
        "money_added": int(_debug_data.get(EconomyDebugConstants.FIELD_MONEY_ADDED, 0)),
        "money_spent": int(_debug_data.get(EconomyDebugConstants.FIELD_MONEY_SPENT, 0)),
        "reputation_added": float(_debug_data.get(EconomyDebugConstants.FIELD_REPUTATION_ADDED, 0.0)),
    }


static func _append_log(_debug_data: Dictionary, _action: String, _amount: float) -> void :
    var _log: Array = _debug_data[EconomyDebugConstants.FIELD_LOG]
    _log.append({
        "day": int(WSData.get_system_counter()),
        "action": _action,
        "amount": _amount,
    })
    while _log.size() > EconomyDebugConfig.LOG_MAX_COUNT:
        _log.pop_front()


# ------------------------------------------------------------------ 调试操作

# 加钱。走 WSData.update_money()，并在账本上记一笔「其他收入」
static func add_money(_amount: int) -> bool:
    if not is_enabled() or _amount <= 0:
        return false

    if not WSData.update_money(_amount, false):
        return false

    EconomyUtils.record_income(_amount, EconomyConstants.CATEGORY_OTHER_INCOME)

    var _debug_data: Dictionary = get_debug_data()
    _debug_data[EconomyDebugConstants.FIELD_MONEY_ADDED] = \
            int(_debug_data.get(EconomyDebugConstants.FIELD_MONEY_ADDED, 0)) + _amount
    _append_log(_debug_data, EconomyDebugConstants.ACTION_ADD_MONEY, float(_amount))
    return true


# 扣钱。走 WSData.update_money()，余额不够时正式接口会拒绝，这里跟着返回 false
static func spend_money(_amount: int) -> bool:
    if not is_enabled() or _amount <= 0:
        return false

    if not WSData.update_money(-_amount, false):
        return false

    EconomyUtils.record_spend(_amount, EconomyConstants.CATEGORY_OTHER_SPEND)

    var _debug_data: Dictionary = get_debug_data()
    _debug_data[EconomyDebugConstants.FIELD_MONEY_SPENT] = \
            int(_debug_data.get(EconomyDebugConstants.FIELD_MONEY_SPENT, 0)) + _amount
    _append_log(_debug_data, EconomyDebugConstants.ACTION_SPEND_MONEY, float(_amount))
    return true


# 加声望。走 WSData.plus_player_reputation_value()
static func add_reputation(_value: float) -> bool:
    if not is_enabled() or _value == 0.0:
        return false

    var _hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    if _hero_json.is_empty():
        return false

    if not _hero_json.has(REPUTATION_FIELD):
        # 新开局的玩家英雄没有这个字段（CreateCharacterConstants 里没给），
        # 直接调正式接口会报脚本错误。先补默认值 0，再走正式接口。
        _hero_json[REPUTATION_FIELD] = 0.0

    WSData.plus_player_reputation_value(_value)

    var _debug_data: Dictionary = get_debug_data()
    _debug_data[EconomyDebugConstants.FIELD_REPUTATION_ADDED] = \
            float(_debug_data.get(EconomyDebugConstants.FIELD_REPUTATION_ADDED, 0.0)) + _value
    _append_log(_debug_data, EconomyDebugConstants.ACTION_ADD_REPUTATION, _value)
    return true


# 一键清除所有经营调试数据：把 economy_data 里的 debug_data 整个清空。
# 返回清掉的流水条数。钱和声望不动（见文件头的规则）。
static func clear_debug_data() -> int:
    if not is_enabled():
        return 0

    var _debug_data: Dictionary = get_debug_data()
    var _log: Array = _debug_data[EconomyDebugConstants.FIELD_LOG]
    var _count: int = _log.size()

    EconomyUtils.get_economy_data()[EconomyDebugConstants.DEBUG_DATA_KEY] = {}
    return _count


# ------------------------------------------------------------------ 读数

# 面板上显示的读数。全部来自正式接口，没有另算一套
static func get_status() -> Dictionary:
    var _current: Dictionary = EconomyUtils.get_current()
    # 设施工人军饷的估算值由每日链算好存在 economy_data 里（M1）
    var _facility_estimate: int = int(EconomyUtils.get_economy_data().get("facility_wage_estimate", 0))
    var _warning: Dictionary = EconomyUtils.get_wage_warning(_facility_estimate)

    return {
        "day": int(WSData.get_system_counter()),
        "period_index": int(_current.get("period_index", 0)),
        "days_left": int(_warning.get("days_left", 0)),
        "expected_income": get_expected_fief_income(),
        "expected_wages": int(_warning.get("expected", 0)),
        "shortage": int(_warning.get("shortage", 0)),
        "money": get_player_money(),
        "reputation": get_player_reputation(),
        "income_recorded": int(_current.get("income_total", 0)),
        "spend_recorded": int(_current.get("spend_total", 0)),
    }


# 距离下次领地税收结算还有几天会累加每日收入。
# 平时就是 EconomyUtils.get_days_until_wage()；发饷日当天、每日结算链还没跑时，
# 今天就结算，后面不再累加，所以是 0。
static func get_income_days_left() -> int:
    var _days_left: int = EconomyUtils.get_days_until_wage()
    var _today: int = int(WSData.get_system_counter())
    if _today > 0 \
            and _days_left == TeamConfig.WAGES_INTERVAL_DAYS \
            and WSData.last_wage_date_counter < float(_today):
        return 0

    return _days_left


# 本周期结算时预计能收到的领地税收：
# 各领地已累计的 pending_income + 每日收入 × 还要累加的天数。
# 只读，用的是 LocationUtils 现有的收入函数，没有改收入公式。
static func get_expected_fief_income() -> int:
    var _days_left: int = get_income_days_left()
    var _total: int = 0
    for _location_code: String in SoldierUtils.get_player_fief_code_list():
        var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
        if _location_data.is_empty():
            continue

        var _pending: int = int(CommonUtils.get_value(_location_data, "pending_income", 0))
        var _daily: int = int(LocationUtils.get_pending_income_daily(_location_data))
        _total += _pending + _daily * _days_left

    return _total


# 玩家现金。没有玩家数据时返回 0，避免面板在异常状态下崩
static func get_player_money() -> int:
    if not (WSData.player_data is Dictionary) or not WSData.player_data.has("money"):
        return 0

    return WSData.get_player_money()


# 玩家声望（整数）。玩家英雄上没有这个字段时返回 0，避免正式读接口崩
static func get_player_reputation() -> int:
    var _hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    if not _hero_json.has(REPUTATION_FIELD):
        return 0

    return WSData.get_player_reputation_value_int()


# ------------------------------------------------------------------ 显示用

# 金额档位的短写法：1000 写成「1千」，10000 写成「1万」，其余照原样
static func format_step(_amount: int) -> String:
    if _amount >= 10000 and _amount % 10000 == 0:
        return str(int(float(_amount) / 10000.0)) + EconomyDebugTextConstants.UNIT_TEN_THOUSAND
    if _amount >= 1000 and _amount % 1000 == 0:
        return str(int(float(_amount) / 1000.0)) + EconomyDebugTextConstants.UNIT_THOUSAND

    return str(_amount)
