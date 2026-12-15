# 经营支柱 M9: 税率与幸福度公式
#
# 规则：
#   - 据点每日收入 = 人口 × 基础值 × 税率系数 × 幸福系数 × 玩家领地系数。
#     旧公式是「人口 × 0.15，玩家势力再 × 2」。那个白给的 ×2 已去掉，换成配置项
#     EconomyConfig.PLAYER_FIEF_INCOME_FACTOR（现在是 1.0，以后由声望、管理者、建筑给加成）。
#   - 幸福度每个经济回合更新一次（写在 EconomicSystem._one_turn() 里），
#     计时只用 WSData.system_counter：按「距上次更新过了几个游戏日」结算，不新建计时器。
#   - 可调数值全部在 EconomyConfig 里，这里只做计算，不改钱。
#   - 税率只有 3 档，只能由玩家在自己的村庄上改；随据点数据一起存档。
#     改税率的入口是村庄厅的税务官（账本里只读显示当前税率）。
class_name EconomyTaxUtils

# 税务官 NPC 的 uid（村庄厅卡片与对话都用它）
const NPC_UID_TAX_OFFICER: String = "mod_tax_officer"


# ------------------------------------------------------------------ 读数（带默认值，老存档不崩）

static func get_tax_ratio(_location_data: Dictionary) -> float:
    return _get_float(_location_data, "tax_ratio", EconomyConfig.TAX_RATIO_DEFAULT)


static func get_happiness_level(_location_data: Dictionary) -> float:
    return _get_float(_location_data, "happiness_level", EconomyConfig.HAPPINESS_COEFFICIENT_BASE_LEVEL)


# 字段缺失、为 null 或不是数字时返回默认值
static func _get_float(_location_data: Dictionary, _key: String, _default: float) -> float:
    var _value = CommonUtils.get_value(_location_data, _key, _default)
    if _value is int or _value is float:
        return float(_value)
    return _default


# ------------------------------------------------------------------ 税率档位

# 3 档税率（10 / 20 / 30%）
static func get_tax_tier_list() -> Array:
    return EconomyConfig.TAX_RATIO_TIER_LIST


# 某个税率最接近第几档（从 0 开始）。老数据不是 3 档之一时也能用
static func get_tax_tier_index(_tax_ratio: float) -> int:
    var _result: int = 0
    var _min_diff: float = INF
    var _tier_list: Array = EconomyConfig.TAX_RATIO_TIER_LIST
    for _index in range(_tier_list.size()):
        var _diff: float = absf(float(_tier_list[_index]) - _tax_ratio)
        if _diff < _min_diff:
            _min_diff = _diff
            _result = _index
    return _result


static func is_valid_tax_tier_index(_tier_index: int) -> bool:
    return _tier_index >= 0 and _tier_index < EconomyConfig.TAX_RATIO_TIER_LIST.size()


# 当前税率的界面文字（10% / 20% / 30%）
static func get_tax_ratio_text(_tax_ratio: float) -> String:
    return str(int(round(_tax_ratio * 100.0))) + "%"


# 玩家给自己的一块领地选税率档位。只能改玩家领地，改成功返回 true
static func set_tax_tier(_location_code: String, _tier_index: int) -> bool:
    if not is_valid_tax_tier_index(_tier_index):
        return false
    if not SoldierUtils.get_player_fief_code_list().has(_location_code):
        return false

    var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
    if _location_data.is_empty():
        return false

    _location_data["tax_ratio"] = float(EconomyConfig.TAX_RATIO_TIER_LIST[_tier_index])
    return true


# 这座据点是不是玩家自己的村庄。税务官只出现在玩家自己的村庄厅里
static func is_player_village(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    if not SoldierUtils.get_player_fief_code_list().has(_location_code):
        return false
    var _location_data: Dictionary = LocationUtils.get_location_data(_location_code)
    if _location_data.is_empty():
        return false
    return str(CommonUtils.get_value(_location_data, "type", "")) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE

# ------------------------------------------------------------------ 系数

# 税率系数：默认档（20%）是 1.0，税率翻倍收入也翻倍
static func get_tax_coefficient(_tax_ratio: float) -> float:
    return maxf(_tax_ratio, 0.0) / EconomyConfig.TAX_COEFFICIENT_BASE_RATIO


# 幸福系数：基准（500）时是 1.0。高于基准涨得慢，低于基准跌得快（两边斜率不同），最后夹在上下限之间
static func get_happiness_coefficient(_happiness_level: float) -> float:
    var _diff: float = _happiness_level - EconomyConfig.HAPPINESS_COEFFICIENT_BASE_LEVEL
    var _span: float = EconomyConfig.HAPPINESS_COEFFICIENT_UP_SPAN
    if _diff < 0.0:
        _span = EconomyConfig.HAPPINESS_COEFFICIENT_DOWN_SPAN
    return clampf(
        1.0 + _diff / _span, 
        EconomyConfig.HAPPINESS_COEFFICIENT_MIN, 
        EconomyConfig.HAPPINESS_COEFFICIENT_MAX
    )


# 每日收入 = 人口 × 基础值 × 税率系数 × 幸福系数 × 玩家领地系数
static func get_income_daily(_location_data: Dictionary) -> int:
    var _population: float = _get_float(_location_data, "population_total", 0.0)
    # 四舍五入到整数：2200 × 0.15 × 1.5 算出来是 494.9999…，直接截断会少 1
    return roundi(
        _population\
* EconomyConfig.INCOME_BASE_PER_POPULATION\
* get_tax_coefficient(get_tax_ratio(_location_data))\
* get_happiness_coefficient(get_happiness_level(_location_data))\
* EconomyConfig.PLAYER_FIEF_INCOME_FACTOR
    )


# 指定税率下的每日收入。给税务官对话预览各档用：不改存档里的税率，算完就还原
static func get_income_daily_at_tax_ratio(_location_data: Dictionary, _tax_ratio: float) -> int:
    var _has_tax_ratio: bool = _location_data.has("tax_ratio")
    var _tax_ratio_backup = _location_data.get("tax_ratio")
    _location_data["tax_ratio"] = _tax_ratio
    var _income: int = get_income_daily(_location_data)
    if _has_tax_ratio:
        _location_data["tax_ratio"] = _tax_ratio_backup
    else:
        _location_data.erase("tax_ratio")
    return _income


# ------------------------------------------------------------------ 幸福度

# 自用物资比例。算法和 EconomicSystem._one_turn() 里的 _ratio 一样（speed 约掉了），给界面预测用
static func get_goods_ratio(_location_data: Dictionary) -> float:
    var _population: float = _get_float(_location_data, "population_total", 0.0)
    if _population <= 0.0:
        return 0.0
    return minf(_get_float(_location_data, "consumption_goods", 0.0) / (_population * 0.0015 * 300.0), 2.5)


# 每天的幸福度变化 = 税率项 + 物资项
# 税率项：默认档（20%）是 0；税率越高跌得越快（带平方项），税率越低涨得越多
# 物资项：自用物资比例高于基准就恢复，低于基准就下降
static func get_happiness_delta_per_day(_tax_ratio: float, _goods_ratio: float) -> float:
    var _tax_diff: float = EconomyConfig.HAPPINESS_TAX_FLAT_RATIO - _tax_ratio
    var _tax_term: float = _tax_diff * EconomyConfig.HAPPINESS_TAX_LINEAR_PER_DAY\
+ _tax_diff * absf(_tax_diff) * EconomyConfig.HAPPINESS_TAX_QUAD_PER_DAY
    var _goods_term: float = (
        _goods_ratio - EconomyConfig.HAPPINESS_GOODS_RATIO_FLAT
    ) * EconomyConfig.HAPPINESS_GOODS_FACTOR_PER_DAY
    return _tax_term + _goods_term


# 预计一个结算周期的幸福度变化，给界面显示用
static func get_happiness_delta_per_period(_tax_ratio: float, _goods_ratio: float) -> float:
    return get_happiness_delta_per_day(_tax_ratio, _goods_ratio) * float(TeamConfig.WAGES_INTERVAL_DAYS)


static func clamp_happiness_level(_happiness_level: float) -> float:
    return clampf(_happiness_level, LocationConfig.MIN_HAPPINESS_LEVEL, LocationConfig.MAX_HAPPINESS_LEVEL)


# 幸福度是否已经低到要提示减产
static func is_happiness_low(_location_data: Dictionary) -> bool:
    return get_happiness_level(_location_data) < EconomyConfig.HAPPINESS_LOW_LEVEL
