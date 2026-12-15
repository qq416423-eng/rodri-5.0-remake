# 经营支柱 2a: 临时雇佣兵（并进原版野生雇佣兵对话的「短雇」）
#
# 数值以 design_round2/方案.md 第五节为准，每兵：
#   定钱 = 买断价 × 1/5，签约即扣，不退
#   租金 = 该兵军饷 × 2，每 WAGES_INTERVAL_DAYS(20) 天一期
#   租期 = 3 期 = 60 天
#   → 60 天合计 = 0.2P + 0.04P × 2 × 3 = 0.44P；买断是 1.0P
#   对赌：60 天内打赢 3 场，退一半定钱
#
# 合同放在 WSData.economy_data["hires"]，随存档走；默认值在 EconomyHireUtils 里懒初始化。
class_name EconomyHireConstants


# ------------------------------------------------------------------ 数值

# 定钱 = 买断价 × 这个比例（方案.md: 五分之一）
const DEPOSIT_RATIO: float = 0.2

# 租金 = 该兵一期的军饷 × 这个倍数
const RENT_WAGE_MULTIPLIER: float = 2.0

# 一期租金占买断价的比例：军饷一期 = 买断价 × 0.04（BSSoldierConfig.WAGES_SOLDIER_PRICE_RATIO × 20 天），再 × 2
const RENT_PRICE_RATIO: float = 0.08

# 租期：几期（3 期 × 20 天 = 60 天）
const PERIODS: int = 3

# 续一次加几期（20 天）
const RENEW_PERIODS: int = 1

# 续约后租金乘这个数（加两成）
const RENEW_RENT_RATIO: float = 1.2

# 对赌：60 天内打赢几场
const BET_WIN_COUNT: int = 3

# 对赌：退定钱的比例（退一半）
const BET_REFUND_RATIO: float = 0.5

# 到期前这么多天，佣兵队长主动找玩家说话
const CAPTAIN_TALK_DAYS: int = 10


# ------------------------------------------------------------------ 运行时数据的键名

# WSData.economy_data 里放合同列表的键
const DATA_KEY_HIRES: String = "hires"

# 合同（economy_data.hires 里的一条）的字段
const CONTRACT_ID: String = "id"
const CONTRACT_SOLDIER_UID: String = "soldier_uid"
const CONTRACT_NAME: String = "name"
const CONTRACT_COUNT_AT_SIGN: String = "count_at_sign"
const CONTRACT_BUYOUT_PER_SOLDIER: String = "buyout_per_soldier"
const CONTRACT_DEPOSIT_TOTAL: String = "deposit_total"
const CONTRACT_RENT_PER_SOLDIER: String = "rent_per_soldier"
const CONTRACT_PERIODS: String = "periods"
const CONTRACT_START_DAY: String = "start_day"
const CONTRACT_EXPIRE_DAY: String = "expire_day"
const CONTRACT_CHARGED_PERIODS: String = "charged_periods"
const CONTRACT_WARN_DAY: String = "warn_day"
const CONTRACT_LAST_CHARGE_DAY: String = "last_charge_day"
const CONTRACT_WINS: String = "wins"
const CONTRACT_BET_PAID: String = "bet_paid"
const CONTRACT_TALK_DAY: String = "talk_day"
const CONTRACT_RENEW_COUNT: String = "renew_count"

# 士兵 json 上的标记：有这个键且非空，就是临时兵
const SOLDIER_FIELD_HIRE_ID: String = "econ_hire_id"

# 合同 id 的前缀
const CONTRACT_ID_PREFIX: String = "econ_hire_"

# 佣兵队长（到期前主动说话的那位，不是酒馆里的 NPC）
const CAPTAIN_UID: String = "econ_hire_captain"
const CAPTAIN_NAME: String = "佣兵队长"


# ------------------------------------------------------------------ 失败原因

const REASON_NO_MONEY: String = "no_money"
const REASON_TROOP_LIMIT: String = "troop_limit"
const REASON_NO_CONTRACT: String = "no_contract"
const REASON_UNKNOWN_SOLDIER: String = "unknown_soldier"
const REASON_EMPTY: String = "empty"
