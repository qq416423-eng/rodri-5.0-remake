# 经营支柱 第五轮: 货铺界面的文字常量
#
# 约定和 EconomyTextConstants 一样：标题不超过 12 字，按钮尽量不超过 4 字，
# {0} {1} 是占位符。放这里是为了改文案不动界面代码。
#
# 用词只用方案和原版里有的：货铺、租货铺、钱箱、掌柜、货架、摆货、取回、存入、取出、
# 雇掌柜、升级、允许掌柜进货、扩容货架、退租、成本、卖、每件赚、压着、卖不动、
# 亏本清掉、工钱、德里、钱包、背包。
class_name EconomyShopTextConstants


# ---------------------------------------------------------------- 标题

const TITLE_MY_SHOP: String = "货铺"
const TITLE_RENT_SHOP: String = "租货铺"
# 按钮列里的入口：两个字，和原版「行情」一样宽，不会顶出按钮
const BTN_SHOP_ENTRY: String = "货铺"
# {0}=城名 {1}=货铺 / 租货铺
const TITLE_AT_CITY: String = "{0} · {1}"
# {0}=这座城一天卖得动的德里（顶行固定写这一句，按用户原话）
const DAY_BUDGET: String = "这座城一天只卖得动 {0} 德里"


# ---------------------------------------------------------------- 顶部：今天赚了多少

const LABEL_TODAY_INCOME: String = "今天收入"
# {0}=卖出件数
const TODAY_SOLD: String = "卖出 {0} 件"
# {0}=进货件数 {1}=进货花的德里
const TODAY_RESTOCK: String = "进货 {0} 件，花 {1} 德里"
const TODAY_NONE: String = "还没卖出过"
# {0}=当天净亏的德里
const TODAY_LOSS: String = "亏 {0} 德里"

const LABEL_CASH: String = "钱箱"
const LABEL_CLERK: String = "掌柜"
const LABEL_SHELF: String = "货架"
# {0}=现有件数 {1}=容量
const SHELF_COUNT: String = "{0} / {1} 件"
# {0}=掌柜名字 {1}=档位 {2}=每期工钱
const CLERK_LINE: String = "{0} · {1} 档 · 每期工钱 {2} 德里"
const CLERK_NONE: String = "还没雇掌柜"
const CLERK_WORKING: String = "工作中"
# {0}=停工原因
const CLERK_STOPPED: String = "停工：{0}"
const CLERK_STOPPED_NO_REASON: String = "停工"
# 没雇掌柜时（方案：没雇掌柜时货摆着不卖）
const CLERK_NOT_HIRED_STATUS: String = "货摆着不卖"


# ---------------------------------------------------------------- 货列表

const TITLE_SHELF_LIST: String = "货架上的货"
const TITLE_BAG_LIST: String = "背包里的货"
const BAG_HINT: String = "点货选件数，摆上货架"

const HEADER_GOODS: String = "货"
const HEADER_MARKET: String = "行情"
const HEADER_COST: String = "成本"
const HEADER_SELL_PRICE: String = "卖"
const HEADER_PROFIT: String = "每件赚"

# 成本列两行小字：{0}=件数 {1}=单件成本；只有一种来源时只写那一种
const YOUR_COST_LINE: String = "你的 {0} 件 成本 {1}"
const CLERK_COST_LINE: String = "掌柜 {0} 件 成本 {1}"
# {0}=城名 {1}=卖价
const OTHER_PRICE: String = "{0} {1} 德里"
const OTHER_NONE: String = "还没听说"
# 行情列第二行：听于第 N 天
const OTHER_DAY: String = "听于第 {0} 天"

# 亏本压货：每件赚整格标红写这个，{0}=数字（带正负号）
const HELD_PROFIT: String = "压着 {0}"
# 卖不动：卖价超过这座城一天的日预算，货上标这个，卖价标红
const UNSOLD_MARK: String = "卖不动"
# 摆货时的高价提示：{0}=日预算
const ADD_UNSELLABLE_HINT: String = "这座城一天只卖得动 {0} 德里，这件卖不动"

# 背包行：成本格、卖格、卖格第二行
const BAG_COST: String = "成本 {0}"
const BAG_SELL: String = "卖 {0}"
const BAG_PROFIT: String = "赚 {0}"
const BAG_LOSS: String = "会亏"

const EMPTY_SHELF: String = "货架还是空的，从左边点货摆上来"
const EMPTY_BAG: String = "背包里没有能摆的杂货"


# ---------------------------------------------------------------- 按钮

const BTN_CLOSE: String = "关闭"
const BTN_ADD_GOODS: String = "摆货"
const BTN_REMOVE_GOODS: String = "取回"
const BTN_ADD_ALL: String = "全摆"
# 点货格弹的小框：背包格问摆几件，货架格问取回几件（第三个按钮「全部」用 BTN_AMOUNT_ALL）
const BTN_ADD_ONE: String = "摆 1"
const BTN_ADD_FIVE: String = "摆 5"
const BTN_TAKE_ONE: String = "取回 1"
const BTN_TAKE_FIVE: String = "取回 5"
const BTN_CLEAR: String = "亏本清掉"
const BTN_CLEAR_CANCEL: String = "取消清掉"
const BTN_RENT: String = "租货铺"
const BTN_DEPOSIT: String = "存入"
const BTN_WITHDRAW: String = "取出"
# {0}=花多少德里
const BTN_HIRE_CLERK: String = "雇掌柜 {0} 德里"
const BTN_UPGRADE_CLERK: String = "升级 {0} 德里"
const BTN_CLERK_MAX: String = "掌柜已满级"
const BTN_RESTOCK_ON: String = "允许掌柜进货：开"
const BTN_RESTOCK_OFF: String = "允许掌柜进货：关"
const BTN_UPGRADE_CAPACITY: String = "扩容货架 {0} 德里"
const BTN_CAPACITY_MAX: String = "货架已满"
const BTN_CLOSE_SHOP: String = "退租"
const BTN_CANCEL: String = "取消"
const BTN_AMOUNT_ALL: String = "全部"

# 金额选择条：{0}=钱包或钱箱里的德里
const AMOUNT_TITLE_DEPOSIT: String = "存入（钱包 {0} 德里）"
const AMOUNT_TITLE_WITHDRAW: String = "取出（钱箱 {0} 德里）"


# ---------------------------------------------------------------- 租货铺

const RENT_HEAD: String = "这里还没租货铺"
# {0}=租金
const RENT_INFO: String = "租金 {0} 德里（一次性，从钱包扣）"


# ---------------------------------------------------------------- 确认框

const CONFIRM_CLOSE_SHOP: String = "退租后，货架上的货退回背包，钱箱的钱退回钱包。"
# {0}=掌柜的件数 {1}=掌柜那池的成本
const CONFIRM_CLOSE_SHOP_WITH_CLERK: String = (
    "退租后，掌柜的 {0} 件按成本 {1} 德里扣，你的货退回背包。"
)
const CONFIRM_CLOSE_SHOP_OK: String = "退租"
const CONFIRM_CLOSE_SHOP_CANCEL: String = "再想想"
# 小城升级掌柜不划算（经营取舍定稿第 6 条），放进确认框，不另开面板
const CONFIRM_UPGRADE_CLERK_SMALL: String = "这座城小，升级掌柜回本很慢，确定要升？"
const CONFIRM_UPGRADE_CLERK_OK: String = "升级"
# 亏本清掉：第一次点先弹确认框
const CONFIRM_CLEAR: String = "清掉后，这行压着的货不管亏多少都会卖，确定？"
const CONFIRM_CLEAR_OK: String = "清掉"


# ---------------------------------------------------------------- 底部说明和失败原因

# 方案：卖货收入先进钱箱；工钱、进货从钱箱扣
const HINT_CASH: String = "卖货收入先进钱箱，工钱和进货从钱箱扣。"
const REASON_FULL: String = "货架满了"
const REASON_NO_BAG_GOODS: String = "背包里没有这种货"
const REASON_NO_MONEY: String = "钱不够"
const REASON_NO_CASH: String = "钱箱不够"


# ---------------------------------------------------------------- 追踪面板

# {0}=压货件数
const TRACK_HELD: String = "压货 {0} 件"


# ---------------------------------------------------------------- 第十四轮：开张 / 押价 / 包圆 / 行情

# 掌柜卡旁那个全界面最大的按钮
const BTN_OPEN_SHOW: String = "开张"
# 开张中同一个按钮变这个，点了就自动打烊
const BTN_CLOSE_SHOW: String = "打烊"
# 待演出账空着时按钮置灰写这个
const BTN_NO_BUSINESS: String = "没有新生意"

# 第 1 行右：明天的行情，{0}=后端给的「羊毛 涨」
const LABEL_MARKET_TOMORROW: String = "明日行情：{0}"
# 第 2 行：金色目标带剩余量，{0}=目标名 {1}=还差多少德里
const GOAL_LINE: String = "目标：{0}，还差 {1} 德里"
# 钱箱已经够了，只写目标名
const GOAL_LINE_ENOUGH: String = "目标：{0}"
# 目标全做完
const GOAL_ALL_DONE: String = "目标：都开好了"
# 第 2 行右：今日客流，{0}=今天来了几位 {1}=还卖得动几件
const TRAFFIC_LINE: String = "今日客流 {0} 位，还卖得动 {1} 件"
# 铺面下方：今天的客群和明天的客群，{0}=今天 {1}=明天
const CROWD_LINE: String = "今日 {0}，明天 {1}"
# 今天没有客群（扩容档不够）时只写明天
const CROWD_LINE_TOMORROW: String = "明天 {0}"

# 货架卡上常驻的小字：押注是这件货的每件赚，对了多赚一份，错了亏一份
const HAGGLE_HINT: String = "押 {0} · 对了多赚 {0} · 错了亏 {0}"
# 押价结果：{0}=多赚 / 亏了多少德里
const RESULT_HAGGLE_WIN: String = "多赚 {0}"
const RESULT_HAGGLE_LOSE: String = "亏 {0}"
# 包圆结果：{0}=多卖了几件
const RESULT_CARAVAN: String = "包圆 +{0} 件"


# ---------------------------------------------------------------- 第十五轮：守店

# 开张按钮：这个世界日已经开过一场守店（要等下一个世界日）
const BTN_KEPT_TODAY: String = "今天开过张了"
# 开张按钮：预支已经结满，铺子在追平期，{0}=还要等几个世界日
const BTN_AHEAD_DONE: String = "已提前做完，还剩 {0} 天"


# ---------------------------------------------------------------- 第十五轮返工：开张当场卖

# 铺面左上角：这一场在开张
const NOTE_OPENING: String = "开张中"
# 铺面右上角：这一场还剩几秒（一场 = 一个世界日 = 30 秒）
const NOTE_LEFT_SECONDS: String = "还剩 {0} 秒"
# 账本卖空了：开张按钮写这个，不能再点
const BTN_SOLD_OUT: String = "今天卖完了"
# 老存档的待演出账清了：钱早在钱箱，只告诉玩家卖了几件
const HINT_SOLD_WHILE_AWAY: String = "掌柜趁你不在卖了 {0} 件"
# 天亮时掌柜把账本余下的卖完了
const HINT_DAWN_SETTLED: String = "天亮了，掌柜卖完余下 {0} 件"
