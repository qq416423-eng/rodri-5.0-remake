# 经营支柱: 账本的分类名和字段名（静态定义）
#
# 账本每一行对应这里的一个分类。收入分类和支出分类分开列，
# 界面按这两个列表的顺序显示，周期结算时也按它们求和。
class_name EconomyConstants


# ---------------------------------------------------------------- 收入分类

# 税收（据点结算，每 20 天一次）
const CATEGORY_TAX: String = "tax_income"

# 寄售收入（商队寄售结算时一次，3b；沿用原货摊的分类键）
const CATEGORY_STALL: String = "stall_income"

# 建设退款（拆除建筑、取消升级）
# 建设退款（拆除建筑、取消升级）
const CATEGORY_BUILD_REFUND: String = "build_refund"

# 货铺取款（从货铺钱箱取回钱包，第五轮）
const CATEGORY_SHOP_WITHDRAW: String = "shop_withdraw"

# 其他收入（周期结束时的差额兜底：贸易、悬赏、赌博等没单独记的进账）
const CATEGORY_OTHER_INCOME: String = "other_income"

# ---------------------------------------------------------------- 支出分类

# 军饷（随行队伍 + 驻军）
const CATEGORY_WAGE: String = "wage"

# 设施工人军饷（伐木场、采矿场的工人，按 120% 计）
const CATEGORY_WAGE_FACILITY: String = "wage_facility"

# 建设支出（新建、升级建筑）
# 建设支出（新建、升级建筑）
const CATEGORY_BUILD: String = "build_spend"

# 货铺租金（租摊时一次性，第五轮）
const CATEGORY_SHOP_RENT: String = "shop_rent"

# 货铺本金（存入货铺钱箱，第五轮）
const CATEGORY_SHOP_DEPOSIT: String = "shop_deposit"

# 其他支出（周期结束时的差额兜底：买货、招募、赌博等没单独记的花销）
const CATEGORY_OTHER_SPEND: String = "other_spend"


# 界面和结算都按这两个列表的顺序处理
const INCOME_CATEGORY_LIST: Array = [
    CATEGORY_TAX,
    CATEGORY_STALL,
    CATEGORY_BUILD_REFUND,
    CATEGORY_SHOP_WITHDRAW,
    CATEGORY_OTHER_INCOME,
]

const SPEND_CATEGORY_LIST: Array = [
    CATEGORY_WAGE,
    CATEGORY_WAGE_FACILITY,
    CATEGORY_BUILD,
    CATEGORY_SHOP_RENT,
    CATEGORY_SHOP_DEPOSIT,
    CATEGORY_OTHER_SPEND,
]

# 货币单位（沿用游戏里已有的叫法）
const MONEY_UNIT: String = "德里"


# ---------------------------------------------------------------- M2 行商 1.0：临时价格修正

# 临时价格修正列表在 WSData.economy_data 里的键名（老存档没有这个键，读取时给空数组）
const FIELD_PRICE_MODIFIERS: String = "price_modifiers"

# 列表里每条记录的字段名
const PRICE_MODIFIER_FIELD_LOCATION: String = "location_code"
const PRICE_MODIFIER_FIELD_GOODS: String = "goods_uid"
const PRICE_MODIFIER_FIELD_RATIO: String = "ratio"
const PRICE_MODIFIER_FIELD_EXPIRE_DAY: String = "expire_day"
const PRICE_MODIFIER_FIELD_REASON: String = "reason"

# 调试入口写入的原因（事件系统以后会写自己的原因，比如战争、饥荒）
const PRICE_MODIFIER_REASON_DEBUG: String = "debug"

# 行情面板的两种行：本地特产（买得便宜）、本地紧俏（卖得贵）
const MARKET_ROW_TYPE_SPECIALTY: String = "specialty"
const MARKET_ROW_TYPE_SHORTAGE: String = "shortage"

# 价格趋势：涨、跌、持平（界面按这个上色和画箭头）
const PRICE_TREND_UP: int = 1
const PRICE_TREND_DOWN: int = -1
const PRICE_TREND_FLAT: int = 0


# ---------------------------------------------------------------- M2 行商 1.0：一趟行商

# 进行中的那一趟在 WSData.economy_data 里的键名（老存档没有这个键，读成空）
const FIELD_TRADE_TRIP: String = "trade_trip"
# 最近一次小结在 WSData.economy_data 里的键名（留一份在存档里）
const FIELD_TRADE_TRIP_SUMMARY: String = "trade_trip_summary"

# 进行中的趟的字段
const TRIP_FIELD_ACTIVE: String = "active"
const TRIP_FIELD_START_DAY: String = "start_day"
const TRIP_FIELD_BUY_LOCATION: String = "buy_location_code"
const TRIP_FIELD_BUY_LOCATION_NAME: String = "buy_location_name"
const TRIP_FIELD_BUY_COST: String = "buy_cost"
const TRIP_FIELD_SELL_INCOME: String = "sell_income"
const TRIP_FIELD_SELL_LOCATION: String = "sell_location_code"
const TRIP_FIELD_SELL_LOCATION_NAME: String = "sell_location_name"
const TRIP_FIELD_MONEY_START: String = "money_start"

# 小结的字段
const TRIP_SUMMARY_FIELD_BUY_COST: String = "buy_cost"
const TRIP_SUMMARY_FIELD_SELL_INCOME: String = "sell_income"
const TRIP_SUMMARY_FIELD_PROFIT: String = "profit"
const TRIP_SUMMARY_FIELD_MONEY_CHANGE: String = "money_change"
const TRIP_SUMMARY_FIELD_OTHER_CHANGE: String = "other_change"
const TRIP_SUMMARY_FIELD_DAYS: String = "days"
const TRIP_SUMMARY_FIELD_BUY_LOCATION_NAME: String = "buy_location_name"
const TRIP_SUMMARY_FIELD_SELL_LOCATION_NAME: String = "sell_location_name"
const TRIP_SUMMARY_FIELD_START_DAY: String = "start_day"
const TRIP_SUMMARY_FIELD_END_DAY: String = "end_day"
