# 经营支柱 M4: 行商订单的静态定义（存档键名、字段名、档位、执照、数值）
#
# 订单只发城市之间的单：到某城杂货铺卖够 N 件某货，赏金自动到账。
# 货必须按原版价在杂货铺买、按原版价卖，订单只在卖够之后另给一笔赏金，
# 不改任何价格、不加货舱、不碰买卖界面。
# 运行时数据（板上摆着哪几张、接了哪几张、执照、趟数）放在 WSData.economy_data，
# 见 util/EconomyOrderUtils.gd。
class_name EconomyOrderConstants


# ---------------------------------------------------------------- economy_data 里的键名

const KEY_ORDERS: String = "trade_orders"        # 接过和已结完的订单
const KEY_BOARDS: String = "order_boards"        # 每座城的订单板（据点代码 → {round_day, slots}）
const KEY_LICENSE: String = "trade_license"      # 行商执照 {tier, bought_day}
const KEY_STATS: String = "order_stats"          # 完成 / 作废张数 {completed, failed}
const KEY_TRIP_COUNT: String = "trade_trip_count"  # 累计结算过的趟数（领执照用）
# 急单事件（第 4 步）：全图同时最多一场，字段见下面 URGENT_FIELD_*；老存档没有就是 {} 
const KEY_URGENT: String = "urgent_event"


# ---------------------------------------------------------------- 订单板的字段

const BOARD_FIELD_ROUND_DAY: String = "round_day"  # 这一轮是哪天摆上去的
const BOARD_FIELD_SLOTS: String = "slots"          # 这一轮摆着的几张单


# ---------------------------------------------------------------- 一张订单的字段

const FIELD_ID: String = "id"
const FIELD_BOARD_LOCATION_CODE: String = "board_location_code"  # 在哪座城的布告栏接的
const FIELD_GOODS_UID: String = "goods_uid"                      # 运什么货
const FIELD_DEST_LOCATION_CODE: String = "dest_location_code"    # 到哪座城卖
const FIELD_COUNT: String = "count"                              # 要卖够几件
const FIELD_SOLD: String = "sold"                                # 已经卖了几件
const FIELD_REWARD: String = "reward"                            # 赏金（挂单时锁定）
const FIELD_DEPOSIT: String = "deposit"                          # 押金（挂单时锁定）
const FIELD_TIER: String = "tier"                                # 小单 / 中单
const FIELD_STATUS: String = "status"
const FIELD_ACCEPTED_DAY: String = "accepted_day"
const FIELD_DUE_DAY: String = "due_day"                          # 到期日（接单那天 + due_days）
const FIELD_DUE_DAYS: String = "due_days"                        # 这张单给几天（挂单时算好，接单起算）
const FIELD_TRAVEL_DAYS: String = "travel_days"                  # 路程约几天（挂单时算好）
const FIELD_DONE_DAY: String = "done_day"
const FIELD_TRACK_ID: String = "track_id"                        # 对应追踪面板里那条目标

const FIELD_LIST: Array = [
    FIELD_ID,
    FIELD_BOARD_LOCATION_CODE,
    FIELD_GOODS_UID,
    FIELD_DEST_LOCATION_CODE,
    FIELD_COUNT,
    FIELD_SOLD,
    FIELD_REWARD,
    FIELD_DEPOSIT,
    FIELD_TIER,
    FIELD_STATUS,
    FIELD_ACCEPTED_DAY,
    FIELD_DUE_DAY,
    FIELD_DUE_DAYS,
    FIELD_TRAVEL_DAYS,
    FIELD_DONE_DAY,
    FIELD_TRACK_ID,
]


# ---------------------------------------------------------------- 档位（小单 / 中单）

const TIER_SMALL: String = "small"
const TIER_MID: String = "mid"
# 急单：不占每城每 10 天那两张的位置，单独挂在板上（第 4 步）
const TIER_URGENT: String = "urgent"
const TIER_LIST: Array = [TIER_SMALL, TIER_MID]


# ---------------------------------------------------------------- 状态

const STATUS_ACTIVE: String = "active"        # 接了，还没卖够
const STATUS_DONE: String = "done"            # 卖够了，赏金和押金都发了
const STATUS_FAILED: String = "failed"        # 过了期限没交差，押金不退
const STATUS_ABANDONED: String = "abandoned"  # 自己放弃的，押金不退

const STATUS_LIST: Array = [
    STATUS_ACTIVE,
    STATUS_DONE,
    STATUS_FAILED,
    STATUS_ABANDONED,
]


# ---------------------------------------------------------------- 行商执照（三档）

# 行脚商：默认，不能接单
const LICENSE_FOOT: int = 0
# 小商人：跑满 3 趟行商 + 1000 德里，能接小单，同时 1 张
const LICENSE_SMALL: int = 1
const LICENSE_SMALL_TRIP_REQUIRED: int = 3
const LICENSE_SMALL_FEE: int = 1000
# 商队主：完成 5 张订单 + 3000 德里，能接小单和中单，同时 2 张
const LICENSE_CARAVAN: int = 2
const LICENSE_CARAVAN_ORDER_REQUIRED: int = 5
const LICENSE_CARAVAN_FEE: int = 3000

const LICENSE_MAX_TIER: int = 2

# 执照档位 → 同时能接几张单
const LICENSE_MAX_ACTIVE: Dictionary = {
    LICENSE_FOOT: 0,
    LICENSE_SMALL: 1,
    LICENSE_CARAVAN: 2,
}

# 执照档位 → 能接哪几档单
const LICENSE_ALLOWED_TIER: Dictionary = {
    LICENSE_FOOT: [],
    LICENSE_SMALL: [TIER_SMALL],
    LICENSE_CARAVAN: [TIER_SMALL, TIER_MID],
}


# ---------------------------------------------------------------- 挂单

# 每座城每 10 天一轮，接走不补
const BOARD_REFRESH_DAYS: int = 10

# 件数按底价分档：底价 >= 1000 → 3 件；400~999 → 5 件；< 400 → 10 件
const COUNT_BASE_PRICE_STEP_LIST: Array = [
    {"min_price": 1000, "count": 3},
    {"min_price": 400, "count": 5},
    {"min_price": 0, "count": 10},
]

# 小单：路程 <= 3 天，件数最多 6 件
const SMALL_MAX_TRAVEL_DAYS: int = 3
const SMALL_MAX_COUNT: int = 6
# 中单：路程 >= 2 天，件数按分档来（3~10 件）
const MID_MIN_TRAVEL_DAYS: int = 2


# ---------------------------------------------------------------- 订单门槛（保本）

# 只在「目的城卖价 >= 货源城买价」时才挂单：这趟买卖本身不亏，赏金才是净赚的那部分。
# 用整数比较（卖价 × 10 >= 买价 × PROFIT_MIN_MULTIPLIER），不靠浮点等号。
const PROFIT_MIN_MULTIPLIER: int = 10
const PROFIT_MIN_DIVISOR: int = 10


# ---------------------------------------------------------------- 赏金、押金、期限

# 赏金 = 预计卖得 × 15%，取整到 10，封顶 2000（急单 ×1.40 后封顶 3000，第 4 步再用）
const REWARD_RATIO: float = 0.15
const REWARD_ROUND_TO: int = 10
const REWARD_CAP: int = 2000
# 押金 = 赏金两成，至少 20 德里
const DEPOSIT_RATIO: float = 0.2
const DEPOSIT_MIN: int = 20
# 期限 = 今天 + clamp(路程 × 2 + 8, 12, 30) 天
const DUE_DAYS_BASE: int = 8
const DUE_DAYS_PER_TRAVEL_DAY: int = 2
const DUE_DAYS_MIN: int = 12
const DUE_DAYS_MAX: int = 30


# ---------------------------------------------------------------- 存档保留

# 已完成和作废的订单只留最近 10 条
const HISTORY_MAX: int = 10


# ---------------------------------------------------------------- 大地图标记

# 订单标记挂在目的城上方多高（像素）。城头价牌在 160、追踪标记在 70，
# 订单挂 200：价牌和订单会同时出现在同一座城头上，必须错开
const MARKER_OFFSET_Y: float = 200.0
# 货物图标是 64 像素的图，缩到 32
const MARKER_ICON_SCALE: float = 0.5


# ---------------------------------------------------------------- 急单（第 4 步）

# 存档里那一场急单事件的字段（定稿 2.6）
const URGENT_FIELD_TO_CODE: String = "to_code"        # 缺货城：要送去的那座城
const URGENT_FIELD_FROM_CODE: String = "from_code"    # 货源城：急单卡挂在这座城的布告栏
const URGENT_FIELD_GOODS_UID: String = "goods_uid"    # 缺的是什么货
const URGENT_FIELD_KIND: String = "kind"              # 由头：办节庆 / 闹饥荒 / 打仗
const URGENT_FIELD_START_DAY: String = "start_day"    # 哪天出现的
const URGENT_FIELD_END_DAY: String = "end_day"        # 哪天撤牌（没接就没了）

const URGENT_FIELD_LIST: Array = [
    URGENT_FIELD_TO_CODE,
    URGENT_FIELD_FROM_CODE,
    URGENT_FIELD_GOODS_UID,
    URGENT_FIELD_KIND,
    URGENT_FIELD_START_DAY,
    URGENT_FIELD_END_DAY,
]

# 挂单时锁定的三个数：赏金、件数、路程天数。和普通单一样，落进事件里之后就不再按当天价钱重算
# （以前是每次刷布告栏都现算，10 天里卡上的赏金会跟着货架价飘）。
# 老存档里的事件没有这三个键：读成「现算」，不崩。
const URGENT_FIELD_REWARD: String = FIELD_REWARD              # 赏金
const URGENT_FIELD_COUNT: String = FIELD_COUNT                # 件数
const URGENT_FIELD_TRAVEL_DAYS: String = FIELD_TRAVEL_DAYS    # 路程约几天

const URGENT_LOCK_FIELD_LIST: Array = [
    URGENT_FIELD_REWARD,
    URGENT_FIELD_COUNT,
    URGENT_FIELD_TRAVEL_DAYS,
]


# 由头三种：只影响消息文案，不影响任何数值
const URGENT_KIND_FESTIVAL: String = "festival"
const URGENT_KIND_FAMINE: String = "famine"
const URGENT_KIND_WAR: String = "war"
const URGENT_KIND_LIST: Array = [URGENT_KIND_FESTIVAL, URGENT_KIND_FAMINE, URGENT_KIND_WAR]

# 每 10 天掷一次，35% 概率出一场；全图同时最多 1 场
const URGENT_INTERVAL_DAYS: int = 10
const URGENT_CHANCE: float = 0.35
# 一场持续 10 天，没接就撤牌
const URGENT_DURATION_DAYS: int = 10

# 急单赏金 = 预计卖得 × 15% × 1.40，取整到 10，封顶 3000
const URGENT_REWARD_MULTIPLIER: float = 1.4
const URGENT_REWARD_CAP: int = 3000
# 急单期限 = 今天 + clamp(路程 × 1.5 + 3, 8, 20) 天
const URGENT_DUE_DAYS_PER_TRAVEL_DAY: float = 1.5
const URGENT_DUE_DAYS_BASE: int = 3
const URGENT_DUE_DAYS_MIN: int = 8
const URGENT_DUE_DAYS_MAX: int = 20
