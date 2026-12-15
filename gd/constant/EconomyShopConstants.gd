# 经营支柱 第五轮: 货铺的数值和字段名（静态定义）
#
# 货铺的所有可调数值都在这个文件里，试玩后要改只改这里。
# 价格公式和别的纪律写在 EconomyShopUtils.gd 里，这里只放数。
class_name EconomyShopConstants


# ---------------------------------------------------------------- 掌柜
#
# 掌柜 3 档，档位 0 = 没雇。等级越高卖得越贵、进货越便宜，工钱也越贵。
const CLERK_MAX_LEVEL: int = 3

# 档位 → 名字（0 档给界面显示用）
const CLERK_NAME: Dictionary = {
    0: "没雇掌柜",
    1: "新手伙计",
    2: "老练伙计",
    3: "金牌掌柜",
}

# 档位 → 卖价加成（货铺卖一件时乘上去：base × ratio × (1 + 加成)）
const CLERK_SELL_BONUS: Dictionary = {
    1: 0.0,
    2: 0.05,
    3: 0.10,
}

# 档位 → 进货折扣（掌柜进一件时减掉：base × 0.7 × ratio × (1 - 折扣)）
const CLERK_BUY_DISCOUNT: Dictionary = {
    1: 0.0,
    2: 0.05,
    3: 0.10,
}

# 档位 → 一期工钱（德里）。一期 = TeamConfig.WAGES_INTERVAL_DAYS 天（和账本周期同一天数）
const CLERK_WAGE: Dictionary = {
    1: 300,
    2: 700,
    3: 1200,
}

# 档位 → 到这个档位一共要花多少钱（从钱箱扣）。
# 雇佣 / 升级只补差价：0→1 花 500，1→2 补 3000-500=2500，2→3 补 6000-3000=3000。
const CLERK_TOTAL_COST: Dictionary = {
    0: 0,
    1: 500,
    2: 3000,
    3: 6000,
}


# ---------------------------------------------------------------- 租金
#
# 一次性租金，按城市人口分三档（人口字段 population_total）
const RENT_POPULATION_MID: int = 4000     # 低于这个数：小城
const RENT_POPULATION_HIGH: int = 9000    # 高于这个数：大城
const RENT_PRICE_LOW: int = 2000
const RENT_PRICE_MID: int = 5000
const RENT_PRICE_HIGH: int = 8000


# ---------------------------------------------------------------- 每天卖货
#
# 日销售额预算 = int(人口 × 0.15) 德里/天（2200 人的小城 = 330 德里）。
# 用整数百分比算，避开 2200 × 0.15 = 329.9999 被截成 329 的浮点坑
const DAILY_BUDGET_POPULATION_PERCENT: int = 15
# 每种货每天最多卖几件
const MAX_UNITS_PER_GOOD_PER_DAY: int = 3


# ---------------------------------------------------------------- 每天进货
#
# 掌柜补货补到每种货 3 件（补到 RESTOCK_TARGET_COUNT - 现有件数）
const RESTOCK_TARGET_COUNT: int = 3
# 每件赚 ≥ max(10, 卖价 × 5%) 才进
const RESTOCK_MIN_PROFIT: int = 10
const RESTOCK_MIN_PROFIT_RATIO: float = 0.05
# 掌柜池成本合计不能超过 int(日预算 × 0.7)，一超就停手（同样用整数百分比）
const RESTOCK_COST_CAP_PERCENT: int = 70

# ---------------------------------------------------------------- 货架容量
#
# 容量档位 → 件数；升到该档要花的钱（从钱箱扣）
const CAPACITY_BY_LEVEL: Dictionary = {
    0: 20,
    1: 40,
    2: 60,
}
const CAPACITY_UPGRADE_COST: Dictionary = {
    1: 3000,
    2: 8000,
}
const CAPACITY_MAX_LEVEL: int = 2


# ---------------------------------------------------------------- 店铺上限
const MAX_SHOPS_PER_CITY: int = 1
const MAX_SHOPS_TOTAL: int = 3


# ---------------------------------------------------------------- 存档
#
# 货铺数据放 EconomyUtils.get_economy_data()["shops"]，键是 location_code
const DATA_KEY_SHOPS: String = "shops"

const FIELD_RENT_PRICE: String = "rent_price"
const FIELD_CASH: String = "cash"
const FIELD_CLERK_LEVEL: String = "clerk_level"
const FIELD_CLERK_HIRED_DAY: String = "clerk_hired_day"
const FIELD_WAGE_PAID_DAY: String = "wage_paid_day"
const FIELD_IS_WORKING: String = "is_working"
const FIELD_ALLOW_RESTOCK: String = "allow_restock"
const FIELD_CAPACITY_LEVEL: String = "capacity_level"
const FIELD_STOCK: String = "stock"
# 亏本清掉：{goods_uid: true}，开了这行压着的货不论亏多少都卖
const FIELD_CLEAR_ORDERS: String = "clear_orders"
# 当天卖出货的亏本额合计（卖价低于成本的差额）
const FIELD_LAST_COST: String = "last_day_cost"
const FIELD_PLAYER_COUNT: String = "player_count"
const FIELD_LAST_DAY: String = "last_day"
const FIELD_LAST_SOLD: String = "last_sold"
const FIELD_LAST_INCOME: String = "last_income"
const FIELD_LAST_RESTOCK_COUNT: String = "last_restock_count"
const FIELD_LAST_RESTOCK_COST: String = "last_restock_cost"
# 这间店已经结到哪一天（防重复结算，0 = 还没结算过）
# 第十五轮守店：它同时也是「店内日」的基准，get_shop_day() = max(它, 世界日)
const FIELD_SETTLED_DAY: String = "settled_day"

# ---------------------------------------------------------------- 第十四轮：待演出账 / 加成池 / 货格
#
# 待演出账：每卖出一件记一条 {"day": int, "goods_uid": String, "unit_price": int}
# 只留最近 3 个有卖货的日子，更早的丢掉（只丢演出，钱早已进钱箱）
const FIELD_PENDING_SHOW: String = "pending_show"
# 封顶额度（德里）：可用余额 / 本期累计已结算净利 / 本期已用
#
# 可用 = 当期净利（本期累计 − 本期工钱）× POOL_RATE_PERCENT% − 本期已用，没有起步值。
# 押价押对扣这一件的每件赚，包圆扣它卖出的毛利；发工钱那天（周期切换）
# 累计和已用清零，可用回到 0。
const FIELD_POOL: String = "pool"
const FIELD_POOL_TOTAL: String = "pool_total"
const FIELD_POOL_USED: String = "pool_used"
const FIELD_LAST_CARAVAN_DAY: String = "last_caravan_day"
# 开张过一次（金色目标用）：take 到非空账时落存档
const FIELD_OPENED_ONCE: String = "opened_once"
const PENDING_SHOW_MAX_DAYS: int = 3
const POOL_RATE_PERCENT: int = 10
# 货架一格显示几件（需求按格算：第 2 格 ×0.55，第 3 格起 ×0.30）
const SLOT_SIZE: int = 5
# 货架库存里每格的三个字段：count 总件数，cost 掌柜池成本合计，player_cost 玩家池成本合计
const STOCK_FIELD_COUNT: String = "count"
const STOCK_FIELD_COST: String = "cost"
const STOCK_FIELD_PLAYER_COST: String = "player_cost"


# ---------------------------------------------------------------- 第十五轮：守店（预支日结）
#
# 一次最多提前结 3 天；一个店内日 30 秒（= MWConfig.ONE_DAY_SECONDS），由面板 _process 推进。
const KEEP_MAX_DAYS: int = 3
const KEEP_DAY_SECONDS: float = 30.0
# 最近一次守店开张那天的世界日（没守过为 0）；同一个世界日只开一场
const FIELD_LAST_KEEP_DAY: String = "last_keep_day"

# 开张账本：一天一份日预算，按卖货顺序存还没卖的件（结构见 EconomyShopUtils 的
# get_day_ledger 注释）。开张逐件卖和被动日结卖的是同一份账，所以两条路径逐笔相同。
const FIELD_DAY_LEDGER: String = "day_ledger"


# ---------------------------------------------------------------- 原因文字
#
# 每个操作返回的 reason 是给孩子看的短句，用原版用词（德里、货铺、掌柜）。
const REASON_NO_CITY: String = "这里没有这座城"
const REASON_NO_GROCERY: String = "这座城没有杂货铺，租不了货铺"
const REASON_ALREADY_OPEN: String = "这座城已经有你的货铺了"
const REASON_TOO_MANY_SHOPS: String = "全图最多只开 3 家货铺"
const REASON_NOT_ENOUGH_MONEY: String = "钱包里的德里不够"
const REASON_NOT_ENOUGH_CASH: String = "货铺钱箱里的德里不够"
const REASON_NOT_RENTED: String = "这座城还没有你的货铺"
const REASON_BAD_AMOUNT: String = "数目不对"
const REASON_BAD_GOODS: String = "货铺不收这种货"
const REASON_NOT_ENOUGH_BAG_GOODS: String = "背包里没有这么多件"
const REASON_SHELF_FULL: String = "货架放不下了"
const REASON_NOT_ENOUGH_STOCK: String = "货铺里没有这么多件"
const REASON_CLERK_LEVEL: String = "没有这一档掌柜"
const REASON_CLERK_SAME_LEVEL: String = "掌柜已经是这一档了"
const REASON_CAPACITY_MAX: String = "货架已经是最大的了"
const REASON_PLAYER_ONLY: String = "只能取回你自己摆的货"
# 退租时钱包不够补掌柜池的成本（%d = 还差多少德里）
const REASON_CLOSE_NEED_MONEY: String = "退租还差 %d 德里"
# 掌柜停工的两个原因（给摘要和追踪面板用）
const REASON_STOP_NO_CLERK: String = "还没雇掌柜"
const REASON_STOP_NO_CASH: String = "钱箱不够付工钱"


# ---------------------------------------------------------------- 追踪面板那一行（%s = 城名，%d = 数字）
#
# 只有两种情况才出一行：掌柜停工、生意攒满 3 天还没开张；平时返回空数组
const TRACK_LINE_STOP: String = "货铺·%s：钱箱不够付工钱，掌柜停工"
const TRACK_LINE_PENDING_FULL: String = "货铺·%s：生意攒了 3 天，可以开张"


# ---------------------------------------------------------------- 金色目标
#
# 永远只有一个目标，按顺序取第一个没完成的；奖励不给钱，达成即切
const GOAL_KEY_HIRE_CLERK: String = "hire_clerk"
const GOAL_KEY_UPGRADE_CAPACITY: String = "upgrade_capacity"
const GOAL_KEY_UPGRADE_CLERK: String = "upgrade_clerk"
const GOAL_KEY_OPEN_ANOTHER: String = "open_another"
const GOAL_NAME_HIRE_CLERK: String = "雇掌柜"
const GOAL_NAME_UPGRADE_CAPACITY: String = "扩容货架"
const GOAL_NAME_UPGRADE_CLERK: String = "升级掌柜"
const GOAL_NAME_OPEN_ANOTHER: String = "去别的城再租一间"
# 定稿的目标链：雇掌柜 → 开张一次 → 扩容 40 → 掌柜 2 档 → 扩容 60 → 掌柜 3 档 → 第二间 → 第三间
const GOAL_NAME_OPEN_ONCE: String = "开张一次"
const GOAL_NAME_OPEN_SECOND: String = "去别的城再开一间"
const GOAL_NAME_OPEN_THIRD: String = "再开第三间"
