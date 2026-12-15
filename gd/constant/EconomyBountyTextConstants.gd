# 经营支柱 M3: 布告栏界面的文字常量
#
# 约定：标题不超过 12 字（TITLE_ 开头），按钮不超过 4 字（BTN_ 开头）。
# {0} {1} 是占位符，和 MessageConstants 的写法一致。改文案不动界面代码。
class_name EconomyBountyTextConstants


# ---------------------------------------------------------------- 入口和标题

const BTN_BOARD: String = "布告栏"
const TITLE: String = "布告栏"
const HINT: String = "接下悬赏后，目标队伍会出现在大地图上，追踪面板会记下它。"
const BTN_ACCEPT: String = "接下悬赏"
const BTN_CLOSE: String = "关闭"

# 空榜时板顶那一行（板面不空白）
const EMPTY_BOARD_HINT: String = "这阵子没人挂悬赏，路上去问问"


# ---------------------------------------------------------------- 档位

const TIER_WEAK: String = "弱"
const TIER_MID: String = "中"
const TIER_STRONG: String = "强"


# ---------------------------------------------------------------- 卡片上的行

# {0}=方位 {1}=大概几天能到
const ROW_POSITION: String = "位置：{0}，{1}"
# 目标队伍还没出现在地图上。它就在这个据点周围 300~700 像素，所以板上写「就在城外」，
# 不写「未知」「不详」这种让人心里没底的字（第三轮用户反馈）
const POSITION_NEAR_CITY: String = "位置：就在城外"
const POSITION_NEAR_VILLAGE: String = "位置：就在村外"
# 实在拿不到据点坐标时的兜底（正常情况下用不到）
const POSITION_UNKNOWN: String = "位置：就在附近"
const ROW_STRENGTH: String = "强度：约 {0} 战力"
# {0}=赏金
const ROW_REWARD: String = "赏金：{0} 德里"
# {0}=还剩几天。板上写「期限：6 天」，不写「期限：还剩 6 天」
# （「还剩 N 天」是追踪面板的说法，板上重复一遍就成了病句）
const ROW_DEADLINE: String = "期限：{0}"
const DEADLINE_DAYS: String = "{0} 天"
const DEADLINE_TODAY: String = "今天到期"
const DEADLINE_OVERDUE: String = "已过期"
const DEADLINE_NO_LIMIT: String = "不限时"
# ---------------------------------------------------------------- 追踪面板里那一行

# {0}=队伍名
const TRACK_TITLE: String = "击败{0}"

# {0}=赏金 {1}=布告栏所在据点名 {2}=方位和路程
const TRACK_DETAIL: String = "悬赏目标，赏金 {0} 德里。在{1}的{2}。目标不在场或过期后悬赏作废。"
# {0}=队伍名
const TRACK_TITLE_VILLAGER: String = "打掉{0}"
# {0}=方位 {1}=大概几天能到
const TRACK_WHERE: String = "{0}，{1}"
# 追踪面板里悬赏那一行的方位段：{0}=方位 {1}=大概几天能到
const TRACK_ROW_WHERE: String = "{0}{1}"
# 详情里拿不到队伍节点时的兜底：只写「附近」，跟前面的「在{1}的」拼起来才是通顺的句子
# （不能直接用 POSITION_UNKNOWN，那样会写成「在阿尔塔利斯的 位置：就在附近」）
const TRACK_WHERE_UNKNOWN: String = "附近"


# ---------------------------------------------------------------- 悬赏种类

const KIND_CITY: String = "城市悬赏"
const KIND_VILLAGER: String = "村民委托"
const KIND_BOSS: String = "首领悬赏"


# ---------------------------------------------------------------- 提示

const MSG_ACCEPTED: String = "已接下悬赏：{0}"
const MSG_FULL: String = "手头已有 {0} 条悬赏，先打完再来"
const MSG_ALREADY_ACCEPTED: String = "已经有这支队伍的悬赏在进行中"
const MSG_SPAWN_FAILED: String = "目标队伍暂时找不到落脚点，过几天再来看看"


# ---------------------------------------------------------------- 传闻（方案第四节：公告板上除了悬赏还有传闻）
# 第三轮用户反馈：人口 / 余粮 / 强盗这三行数字太干，换成 2~3 条传闻小故事。
# 传闻不参与任何数值，只换气氛；按据点代码和周期轮换（见 EconomyBountyUtils.get_notice_lines）。
# 面向十二三岁的玩家：用游戏里已有的词（德里、据点、布告栏、商队、强盗），一条最多 3 行。

const NOTICE_TITLE: String = "传闻"

const RUMOR_LIST: Array = [
    "村口老槐树上钉了张纸条：谁家走丢了一头牛。",
    "铁匠说他昨夜听见狼叫，早上门口多了半只野兔。",
    "渡口的船夫涨了价，过河要多给两个德里。",
    "有人在北边山道上拾到一枚箭头，箭头是黑的。",
    "城里来了个卖艺的，说他会让铜板自己走路。",
    "面包房的老板娘说，今年的麦子比去年沉。",
    "守夜人换了新灯笼，说是能照到城墙根。",
    "商队护卫说，这趟穿过沙漠没丢一件货。",
    "驿站的马丢了钉，骑手只能牵着它走回来。",
    "河边的渔夫说，上游飘下来一只空木箱。",
]
