# 经营支柱 M7: 派遣的静态定义（存档键名、字段名、种类、状态、数值）
#
# 数值和文案以 design_round5/M7-方案-定稿.md 为准（§2 玩法、§7 存档、§8 数值总表）。
# 运行时数据放在 WSData.economy_data，见 util/EconomyDispatchUtils.gd：
#   - economy_data["dispatches"]：差事记录，进行中的最多 1 条，已结束的留最近 10 条
#   - economy_data["dispatch_period"]：本周期已付合计（每 20 天一个周期，封顶 800）
#   - economy_data["dispatch_next_id"]：自增编号
# 计时只用 WSData.system_counter，钱只走 WSData.get_player_money() / update_money()，
# 不新建 Timer、不加自动加载、不改 time_scale。
class_name EconomyDispatchConstants


# ---------------------------------------------------------------- economy_data 里的键名

const KEY_DISPATCHES: String = "dispatches"        # 差事记录列表
const KEY_PERIOD: String = "dispatch_period"       # {"period_index", "paid_total"}
const KEY_NEXT_ID: String = "dispatch_next_id"     # 下一条差事的编号


# ---------------------------------------------------------------- 一条差事的字段（定稿 §7）

const FIELD_ID: String = "id"                      # 自增编号
const FIELD_KIND: String = "kind"                  # escort / guard / clear
const FIELD_HERO_UID: String = "hero_uid"          # 哪个分队长
const FIELD_TEAM_UID: String = "team_uid"          # 哪支分队
const FIELD_LOCATION_CODE: String = "location_code"  # 目的城 / 货铺城 / 村
const FIELD_GANG_TEAM_UID: String = "gang_team_uid"  # 清剿那伙弱匪的队伍 uid，别的差事为空
const FIELD_START_DAY: String = "start_day"        # 出发日
const FIELD_DUE_DAY: String = "due_day"            # 期限日
const FIELD_TRAVEL_DAYS: String = "travel_days"    # 押运路程天数
const FIELD_REWARD: String = "reward"              # 押运锁定的赏金；清剿是每场赏金
const FIELD_WINS_AT_START: String = "wins_at_start"  # 清剿：当前这一伙匪队出现时的累计胜场（基线，换伙时重置）
const FIELD_WINS_PAID: String = "wins_paid"        # 清剿已付场数
const FIELD_GANG_SPAWNED: String = "gang_spawned"  # 清剿：这趟已刷过几伙弱匪（同一差事最多 CLEAR_MAX_WINS 伙）
const FIELD_GUARD_DAYS: String = "guard_days"      # 守店已到店天数
const FIELD_STATUS: String = "status"              # active / done / failed / cancelled
const FIELD_SETTLED_DAY: String = "settled_day"    # 结算日
const FIELD_PAID: String = "paid"                  # 实付德里

const FIELD_LIST: Array = [
    FIELD_ID,
    FIELD_KIND,
    FIELD_HERO_UID,
    FIELD_TEAM_UID,
    FIELD_LOCATION_CODE,
    FIELD_GANG_TEAM_UID,
    FIELD_START_DAY,
    FIELD_DUE_DAY,
    FIELD_TRAVEL_DAYS,
    FIELD_REWARD,
    FIELD_WINS_AT_START,
    FIELD_WINS_PAID,
    FIELD_GANG_SPAWNED,
    FIELD_GUARD_DAYS,
    FIELD_STATUS,
    FIELD_SETTLED_DAY,
    FIELD_PAID,
]


# ---------------------------------------------------------------- 周期记录的字段

const PERIOD_FIELD_INDEX: String = "period_index"
const PERIOD_FIELD_PAID_TOTAL: String = "paid_total"


# ---------------------------------------------------------------- 差事种类

const KIND_ESCORT: String = "escort"   # 押运：把系统商队的货送到某座城
const KIND_GUARD: String = "guard"     # 守店：去有玩家货铺的城，按到店天数付
const KIND_CLEAR: String = "clear"     # 清剿：去打村边那伙 6 人弱匪

const KIND_LIST: Array = [KIND_ESCORT, KIND_GUARD, KIND_CLEAR]


# ---------------------------------------------------------------- 状态

const STATUS_ACTIVE: String = "active"
const STATUS_DONE: String = "done"
const STATUS_FAILED: String = "failed"
const STATUS_CANCELLED: String = "cancelled"

const STATUS_LIST: Array = [STATUS_ACTIVE, STATUS_DONE, STATUS_FAILED, STATUS_CANCELLED]


# ---------------------------------------------------------------- 数值（定稿 §8）

# 最少士兵（不含英雄）。不设上限：分兵之后没有「减少士兵」的对话
const MIN_SOLDIERS: int = 5

# 押运赏金 = 60 德里 × 路程天数，最少 60，最多 600
const ESCORT_REWARD_PER_DAY: int = 60
const ESCORT_REWARD_MIN: int = 60
const ESCORT_REWARD_MAX: int = 600

# 到城判定半径：原版「原地驻守」半径。端到端实测卡住就改 650（原版区域巡逻半径）
const ARRIVE_RADIUS: float = 450.0
# 清剿巡逻半径：原版分队默认巡逻半径
const RAID_PATROL_RADIUS: float = 150.0

# 守店：每天 20 德里，最多 20 天 = 400
const GUARD_REWARD_PER_DAY: int = 20
const GUARD_TERM_DAYS: int = 20

# 清剿：150 德里 / 场，一趟最多 3 场 = 450
const CLEAR_REWARD_PER_WIN: int = 150
const CLEAR_MAX_WINS: int = 3
const CLEAR_TERM_DAYS: int = 20

# 清剿派出前比战力的倍率：和原版巡逻一致——自己战力 > 对方 × 1.2 才打
# （gd/game/soldier/MWTeamVillager.gd:462）
const CLEAR_POWER_RATIO: float = 1.2

# 每周期（账本 20 天）派遣收入合计封顶 800 德里
const PERIOD_CAP: int = 800

# 押运的门槛：小商人执照（1 档）
const ESCORT_LICENSE_TIER: int = EconomyOrderConstants.LICENSE_SMALL

# 一屏最多几项、已结束的差事留几条
const OPTION_MAX: int = 3
const HISTORY_MAX: int = 10


# ---------------------------------------------------------------- 清剿模块（第 4 步）

# 第 4 步的清剿模块。没合进来就当没开放（load + has_method，不崩）
const RAID_UTILS_PATH: String = "res://gd/util/EconomyDispatchRaidUtils.gd"
# 一伙弱匪几个人
const GANG_COUNT: int = 6


# ---------------------------------------------------------------- 失败原因（start_dispatch 的 reason）

# 说明文字本身在 EconomyDispatchTextConstants 里（定稿 §3 一字不差），
# get_block_reason / start_dispatch 直接把那句话当 reason 返回。
