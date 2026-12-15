# 经营支柱 3a: 行情情报的静态定义
#
# 情报条目本身的数据结构（字段名、种类、来源、新鲜度天数）写在 gd/util/EconomyIntelUtils.gd 顶部。
# 这里只放数值和文案，界面和逻辑都从这里取，别各写一份。
class_name EconomyIntelConstants


# ---------------------------------------------------------------- 打听行情的价钱（德里）

# 进货城问价：问「哪座城这种货买得便宜」
const TAVERN_BUY_FEE: int = 100

# 销路城问价：问「哪座城这种货卖得贵」
const TAVERN_SELL_FEE: int = 150


# ---------------------------------------------------------------- 不符退钱

# 到了城里，实际价比听说的差这么多（10%）以上，就算「不符」
const REFUND_TOLERANCE_RATIO: float = 0.1

# 不符退钱时发的那条消息：{0} 城名，{1} 货名，{2} 退的钱
const MSG_INTEL_REFUND: String = "你到了{0}，老板娘说的{1}已经不是那个价，退你 {2} 德里"


# ---------------------------------------------------------------- 老板娘 / 商队 / 村民说的话
#
# 三种来源的回话：老板娘给精确价（花钱问），商队给来源城的精确价（免费），
# 村民只说贵 / 平 / 贱（免费）。说的都是当下的真实价，没有随机假情报。

# 老板娘：进货城（那边买得便宜）。{0} 城名，{1} 货名，{2} 价
const MSG_TAVERN_BUY_TIP: String = "听说{0}的{1}买 {2} 德里，比这儿便宜"

# 老板娘：销路城（那边卖得贵）
const MSG_TAVERN_SELL_TIP: String = "听说{0}的{1}卖 {2} 德里，比这儿高"

# 老板娘：背包里没货、或者没有更便宜/更贵的城，没消息可给
const MSG_TAVERN_NO_TIP: String = "这几天没打听到什么，你手里有货再来问我"

# 商队：来源城那边卖得贵 / 买得便宜。{0} 城名，{1} 货名，{2} 价
const MSG_CONVOY_SELL: String = "我们从{0}来，那边{1}卖 {2} 德里"
const MSG_CONVOY_BUY: String = "我们从{0}来，那边{1}买 {2} 德里"

# 商队：说不出行情时的兜底
const MSG_CONVOY_NO_TIP: String = "我们刚卸完货，行情说不准"

# 村民：说本村货架上真有、背包里也有的货。{0} 村名，{1} 货名，{2} 贵 / 平 / 贱
const MSG_VILLAGER_LOCAL: String = "我们{0}的{1}{2}。"

# 村民：背包里没有本村的货时，说附近有杂货铺的城。
# R3-FIX2: 不说「离 X 最近」。背包只有 1 种货时，有些村实际最近的城没有这种货的真价格、
# 被跳过了，说「最近」就是打包票。改成不打包票的说法（「附近」「那边」）。
# {0} 村名，{1} 城名，{2} 货名，{3} 贵 / 平 / 贱
const MSG_VILLAGER_NEAR: String = "我们{0}附近的{1}，那边{2}{3}。"
# 村民：说不出方向时的兜底
const MSG_VILLAGER_NO_TIP: String = "我们不懂这些，只知道种地"

# 村民说的三个方向
const HINT_HIGH: String = "贵"
const HINT_FLAT: String = "平"
const HINT_LOW: String = "贱"

# 村民只给方向：所属城的价比原价高这么多算「贵」，低这么多算「贱」，中间算「平」
const DIR_HIGH_RATIO: float = 1.15
const DIR_LOW_RATIO: float = 0.85

# R3-FIX7: 村民专用的「便宜」门槛。村里进货比原价便宜一成以上（比例 ≤ 0.90）就算便宜，说「贱」。
# 村的 specialty_grocery 没有负数，村货架上的货比例恒 ≤ 1.0，「贵」在村分支结构上不出现；
# 共用门槛 0.85 实测最低只到 0.867，一次都到不了，村民于是几乎全说「平」（实测 39 村 贵 0 / 平 37 / 贱 2）。
# 所以单给村民一档：先按共用门槛挑（贵 / 贱），挑不到再按这个门槛挑便宜，最后才说「平」。
# 老板娘和商队仍用 DIR_HIGH_RATIO / DIR_LOW_RATIO（1.15 / 0.85），不跟着放宽。
const VILLAGER_CHEAP_RATIO: float = 0.90


# ---------------------------------------------------------------- 不进行情推荐的货

# R3-FIX4: 功能道具不进行情推荐。遗忘之水（commodity_0032）是重置英雄属性点的道具，
# 不在任何据点的货架上，价格比例在哪儿都是默认的 1.0（不是真行情）。
# R3-FIX5: 补上铜锭（commodity_0033），它同样不在任何货架 / 特产表里，比例恒为默认 1.0。
const INTEL_EXCLUDED_GOODS_UID_LIST: Array = ["commodity_0032", "commodity_0033"]


# ---------------------------------------------------------------- 第四轮：直接打听 / 付费打听
#
# 村民和商队的「打听行情」拆成两个选项，每支队伍当天锁定一条说法
# （存在 WSData.economy_data["intel_ask"][队伍 uid] 里）：
#   - 物品从「货架上真有 × 背包里有」的货里随机抽一个，当天不再换
#   - 直接打听免费，40% 是编的（方向可能编，价格在真实价上下浮动三成）
#   - 付费打听一定正确，每次收 PAID_FEE_MIN ~ PAID_FEE_MAX 德里
#   - 先直接打听错了，再付费打听给同一件货的正确版本；付费后当天再问都给正确版本

# 状态里区分两种队伍
const ASK_KIND_VILLAGER: String = "villager"
const ASK_KIND_CONVOY: String = "convoy"

# 直接打听说错的比例
const DIRECT_WRONG_RATIO: float = 0.4

# 付费打听一次收多少钱（德里）
const PAID_FEE_MIN: int = 20
const PAID_FEE_MAX: int = 80

# 报假价时，价格 / 比例在真实值上乘这个区间的随机数
const FAKE_PRICE_MIN_RATIO: float = 0.7
const FAKE_PRICE_MAX_RATIO: float = 1.3

# 玩家选「直接打听」时说的那句（村民和商队共用）
const MSG_ASK_DIRECT: String = "帮我打听下行情吧。"

# 玩家选「付费打听」时说的那句：是我们主动给钱，不是对方开口要
const MSG_ASK_PAID: String = "这点心意你们收下，帮我打听下行情吧。"

# 付费打听：对方谢过这份心意，把这次的钱数说出来。{0} 金额
const MSG_ASK_FEE: String = "您太客气了，那我们就收下 {0} 德里。"

# 付费打听：今天已经付过了，不再收钱
const MSG_ASK_ALREADY_PAID: String = "您已经给过了，不用再给。"

# 付费打听：钱不够，不扣钱也不给情报。{0} 金额
const MSG_ASK_NO_MONEY: String = "您的心意我们领了，可您手头的钱不够这 {0} 德里。"

# 付费打听：钱不够时跟在后面那句
const MSG_ASK_NO_MONEY_WAIT: String = "等您凑够了再来问，我们给您留个准信。"
