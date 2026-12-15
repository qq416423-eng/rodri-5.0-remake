# 经营支柱: 可调数值（示例值，试玩后再调）
class_name EconomyConfig


# 账本数据版本号（以后改格式时用它做迁移）
const LEDGER_VERSION: int = 1

# 账本只保留最近几期（避免存档越来越大）
const LEDGER_MAX_PERIODS: int = 6

# 发饷预警：距离发饷日还剩这么多天（含）时，开始检查现金够不够
const WAGE_WARN_DAYS: int = 3

# 数字滚动时长（秒）
const ROLL_DURATION: float = 0.8

# 飘字时长（秒）
const FLOAT_TEXT_DURATION: float = 1.0

# ---------------------------------------------------------------- M2 行商 1.0

# 临时价格修正：调试入口默认持续多少天（事件系统以后自己传天数）
const PRICE_MODIFIER_DEFAULT_DAYS: int = 5

# 修正系数允许的范围。加修正时超出范围会被夹回这个区间，防止手滑把价格设成 0 或负数
const PRICE_MODIFIER_MIN_RATIO: float = 0.1
const PRICE_MODIFIER_MAX_RATIO: float = 5.0

# 调试入口开关：true 时行情面板每行显示「涨」「跌」两个按钮，底部显示「清空」
static var DEBUG_PRICE_MODIFIER_ENABLED: bool = false

# 调试入口默认系数（点「涨」用第一个，点「跌」用第二个）
const DEBUG_PRICE_MODIFIER_UP_RATIO: float = 1.3
const DEBUG_PRICE_MODIFIER_DOWN_RATIO: float = 0.8

# 行情面板里每种商品最多列几个「卖得更贵」的据点
const PRICE_INFO_BEST_LOCATION_COUNT: int = 1

# 行情面板每种商品最多列几行（本地特产多的据点用；0 = 不限制）
const PRICE_INFO_MAX_ROWS: int = 40

# 别的据点收购价至少比本地高出这么多（比例），才算「卖得更贵」并显示出来
const PRICE_INFO_MIN_DIFF_RATIO: float = 0.01

# 价格涨跌箭头和颜色的门槛：价格比例和 1.0 相差超过这么多才标箭头和颜色
const PRICE_TREND_FLAT_RATIO: float = 0.02

# 价格颜色：比原价便宜 = 绿，比原价贵 = 红，持平 = 灰
const PRICE_COLOR_CHEAP: Color = Color(0.25, 0.74, 0.25, 1)
const PRICE_COLOR_EXPENSIVE: Color = Color(0.9, 0.27, 0.35, 1)
const PRICE_COLOR_FLAT: Color = Color(0.74, 0.74, 0.74, 1)

# ---------------------------------------------------------------- 追踪面板与地图标记（M3 前置）

# 追踪面板最多显示几条目标
const TRACK_MAX_SHOW: int = 3

# 展开详情时的文字宽度（像素）
const TRACK_DETAIL_WIDTH: float = 320.0

# 已完成和已过期的目标只留最近几条（避免存档越来越大）
const TRACK_HISTORY_MAX: int = 10

# 调试入口：显示「加假目标」「清空」两个按钮。正式发布时改成 false
static var TRACK_DEBUG: bool = false

# 调试入口加的假目标几天后到期
const TRACK_DEBUG_DUE_DAYS: int = 10

# 路程估算：直线距离乘上这个系数当作实际要走的路（没走寻路，只是大概）
const TRACK_PATH_FACTOR: float = 1.3

# 路程估算：队伍节点不在时用的默认速度（像素/秒）
const TRACK_DEFAULT_SPEED: float = 60.0

# 路程估算：离目标这么近（像素）就写「就在附近」
const TRACK_NEAR_DISTANCE: float = 120.0

# 地图标记画在目标上方多少像素（避开据点自己的标签）
const TRACK_MARKER_OFFSET_Y: float = 70.0

# 地图标记的颜色（还没有美术资源，用色块占位）
const TRACK_COLOR_DEBUG: Color = Color(1.0, 0.82, 0.2, 0.95)
const TRACK_COLOR_BOUNTY: Color = Color(0.9, 0.25, 0.2, 0.95)
const TRACK_COLOR_OTHER: Color = Color(0.3, 0.6, 1.0, 0.95)


# ---------------------------------------------------------------- 悬赏榜（M3）

# 同时最多接几条悬赏（5 支强盗队伍里留 3 支给布告栏）
const BOUNTY_MAX_ACCEPTED: int = 2

# 一个据点 30 天一个周期，最多摆 3 轮（批次2b：原来接一张补一张，等于无限提款机）
const BOUNTY_CYCLE_DAYS: int = 30
const BOUNTY_MAX_ROUNDS: int = 3

# 一轮摆几条悬赏（档位从弱/中/强里随机抽，不重复）
const BOUNTY_ROUND_MIN_COUNT: int = 1
const BOUNTY_ROUND_MAX_COUNT: int = 2

# 一轮悬赏挂几天，挂满才摆下一轮
const BOUNTY_REFRESH_DAYS: int = 10

# 城市悬赏的人数按档位定（±BOUNTY_COUNT_JITTER 抖动），不再按玩家战力反推：
# 一支 70~90 人的本地强盗，玩家一路打过去才看得见人，也不至于一波打不完
const BOUNTY_CITY_COUNT_BY_TIER: Dictionary = {
    "weak": 70,
    "mid": 80,
    "strong": 90,
}
const BOUNTY_COUNT_JITTER: int = 5

# 村民委托：村里凑钱请人打掉附近这伙强盗，人少、钱少，但和所属城的关系会涨
const BOUNTY_VILLAGER_COUNT_MIN: int = 20
const BOUNTY_VILLAGER_COUNT_MAX: int = 40
const BOUNTY_VILLAGER_REWARD_MIN: int = 100
const BOUNTY_VILLAGER_REWARD_MAX: int = 400
# 村民委托涨多少地点关系（只给关系，不给声望）
const BOUNTY_VILLAGER_RELATION_REWARD: int = 1

# 村庄布告栏：30 天一个周期最多 1 条村民委托，出现概率
const BOUNTY_VILLAGE_OFFER_CHANCE: float = 0.6

# 城市布告栏：每轮最多 1 条首领悬赏，出现概率
const BOUNTY_BOSS_CHANCE: float = 0.2
# 首领悬赏开关。原版首领队（MWTeamLord）的会面对话在这份工程里是空的
# （gd/game/soldier/MWTeamLord.gd:520 把 BaseDialogue 赋给 LordDialogueBase 类型的变量，
# 那行在禁改目录里），实跑确认首领悬赏队攻击不了，所以默认关掉，等用户决定。
const BOSS_BOUNTY_ENABLED: bool = false

# 赏金 = 目标战力 × BOUNTY_REWARD_PER_POWER，夹在上下限之间，取整到 50
const BOUNTY_REWARD_PER_POWER: float = 0.6
const BOUNTY_REWARD_MIN: int = 300
const BOUNTY_REWARD_MAX: int = 4000

# 城头价牌：挂在城头上方多高。挂不挂由三条条件决定（知道行情 + 有货 + 卖价高于买入均价），
# 不再看价格系数——按系数挂牌会把玩家引去亏钱的地方（见 EconomyPriceSignRoot）
const PRICE_SIGN_OFFSET_Y: float = 160.0

# 估一支队伍平均每个兵多少战力时，抽样几个兵来算
const BOUNTY_POWER_SAMPLE_COUNT: int = 20

# 目标队伍落在据点周围多远（像素）。判据照 TeamUtils._pick_duel_host_position：
# 吸附到导航网格的偏差 <= BOUNTY_SPAWN_SNAP_TOLERANCE，且玩家走得到
const BOUNTY_SPAWN_NEAR_MIN_DISTANCE: float = 300.0
const BOUNTY_SPAWN_NEAR_MAX_DISTANCE: float = 700.0
const BOUNTY_SPAWN_SNAP_TOLERANCE: float = 60.0
# 绕据点一圈试几个方向
const BOUNTY_SPAWN_DIRECTION_COUNT: int = 16

# 本地强盗：刷怪区离据点的距离 <= max(最近的种类 * 这个倍数, 这个绝对值) 才算「本地会出的」
const BOUNTY_LOCAL_AREA_FACTOR: float = 2.0
const BOUNTY_LOCAL_AREA_MIN_DISTANCE: float = 700.0

# 模板里没写期限时用几天
const BOUNTY_DEFAULT_DUE_DAYS: int = 30

# 已完成和作废的悬赏只留最近几条（避免存档越来越大）
const BOUNTY_HISTORY_MAX: int = 10

# 卡片上三档的色块颜色（还没有美术资源，用色块占位）
const BOUNTY_TIER_COLOR: Dictionary = {
    "weak": Color(0.45, 0.75, 0.4, 1.0),
    "mid": Color(0.95, 0.75, 0.25, 1.0),
    "strong": Color(0.9, 0.3, 0.25, 1.0),
}

# 一张悬赏卡的宽度（像素）
const BOUNTY_CARD_WIDTH: float = 300.0

# ---------------------------------------------------------------- M9 税率与幸福度

# 税率档位（玩家能选的 3 档）。老数据里现有的 tax_ratio = 0.2 就是第 2 档
const TAX_RATIO_TIER_LIST: Array = [0.1, 0.2, 0.3]

# 没有 tax_ratio 的老存档用这个默认值
const TAX_RATIO_DEFAULT: float = 0.2

# 收入 = 人口 × INCOME_BASE_PER_POPULATION × 税率系数 × 幸福系数 × PLAYER_FIEF_INCOME_FACTOR
const INCOME_BASE_PER_POPULATION: float = 0.15

# 税率系数 = tax_ratio ÷ 这个基准。默认档（20%）的系数是 1.0
const TAX_COEFFICIENT_BASE_RATIO: float = 0.2

# 玩家领地收入系数：旧的「玩家势力 ×2」已去掉，现在是 1.0（以后由声望、管理者、建筑给加成）
const PLAYER_FIEF_INCOME_FACTOR: float = 1.0

# 幸福系数：HAPPINESS_COEFFICIENT_BASE_LEVEL 时是 1.0；
# 高于基准每 UP_SPAN 点 +1.0，低于基准每 DOWN_SPAN 点 -1.0（跌得更快），最后夹在 MIN 和 MAX 之间
const HAPPINESS_COEFFICIENT_BASE_LEVEL: float = 500.0
const HAPPINESS_COEFFICIENT_UP_SPAN: float = 500.0
const HAPPINESS_COEFFICIENT_DOWN_SPAN: float = 250.0
const HAPPINESS_COEFFICIENT_MIN: float = 0.1
const HAPPINESS_COEFFICIENT_MAX: float = 2.0

# 幸福度每天的变化 = 税率项 + 物资项
# 税率项 = (FLAT_RATIO - 税率) × LINEAR + (FLAT_RATIO - 税率) × |FLAT_RATIO - 税率| × QUAD
#   默认档（20%）是 0；10% 每天 +2；30% 每天 -2
const HAPPINESS_TAX_FLAT_RATIO: float = 0.2
const HAPPINESS_TAX_LINEAR_PER_DAY: float = 10.0
const HAPPINESS_TAX_QUAD_PER_DAY: float = 100.0

# 物资项 = (自用物资比例 - GOODS_RATIO_FLAT) × GOODS_FACTOR_PER_DAY
# 自用物资比例是 EconomicSystem._one_turn() 里的 _ratio，20% 税率下长期会稳定在 0.8 ÷ 1.5 = 0.5333 左右
const HAPPINESS_GOODS_RATIO_FLAT: float = 0.5333
const HAPPINESS_GOODS_FACTOR_PER_DAY: float = 2.0

# 一次回合最多结算这么多天的变化（防止很久没更新后一下子跳太多）
const HAPPINESS_MAX_DAYS_PER_TURN: float = 20.0

# 幸福度低于这个值，界面提示减产
const HAPPINESS_LOW_LEVEL: float = 300.0

# ---------------------------------------------------------------- M6 临时雇佣兵

# 临时兵到期前这么多天（含）开始提醒，每天最多提醒一次
const HIRE_WARN_DAYS: int = 3
