# 经营支柱 M3 前置: 追踪面板和地图标记的文字常量
#
# 约定：标题不超过 12 字（TITLE_ 开头），按钮不超过 4 字（BTN_ 开头）。
# {0} {1} 是占位符，和 MessageConstants 的写法一致。改文案不动界面代码。
class_name EconomyTrackTextConstants


# ---------------------------------------------------------------- 追踪面板

const TITLE: String = "目标追踪"

# 没有目标时的占位文字
const EMPTY: String = "暂无目标"

# 一行目标：{0}=去哪 {1}=做什么 {2}=还剩几天
const ROW_FORMAT: String = "{0} · {1} · {2}"

# 调试入口加的假目标
const DEBUG_TITLE: String = "调试假目标"
const DEBUG_DETAIL: String = "这是调试入口加的假目标，用来检查追踪面板和地图标记。"

# 调试按钮（只在 EconomyConfig.TRACK_DEBUG 为真时显示）
const BTN_DEBUG_ADD: String = "加假目标"
const BTN_DEBUG_CLEAR: String = "清空"


# ---------------------------------------------------------------- 收起后的窄条

# 窄条上那一行：{0}=进行中的目标条数
const COLLAPSED_COUNT: String = TITLE + " · {0} 条"

# 窄条上期限那一截：{0}=还剩几天（3 天内标红）
const COLLAPSED_DUE: String = " · 期限 {0} 天"
const COLLAPSED_DUE_TODAY: String = " · 今天到期"

# 收起期间目标或摘要变了，窄条上贴的字
const NEW_TAG: String = "新"


# ---------------------------------------------------------------- 期限（原版用词，不用「还剩 N 天」）

const DAYS_LEFT: String = "期限 {0} 天"
const DAYS_TODAY: String = "今天到期"
const DAYS_OVERDUE: String = "已过期"
const DAYS_NO_LIMIT: String = "不限时"


# ---------------------------------------------------------------- 去哪

const PLACE_NO_TARGET: String = "未指定"


# ---------------------------------------------------------------- 详情

# {0}=做什么 {1}=去哪 {2}=到期日 {3}=状态 {4}=详情
const DETAIL_FORMAT: String = "做什么：{0}\n去哪：{1}\n到期：{2}\n状态：{3}\n{4}"

const DETAIL_DUE_DAY: String = "第 {0} 天"
const DETAIL_DUE_NO_LIMIT: String = "不限时"

const STATUS_TEXT_ACTIVE: String = "进行中"
const STATUS_TEXT_DONE: String = "已完成"
const STATUS_TEXT_EXPIRED: String = "已过期"
const STATUS_TEXT_UNKNOWN: String = "未知"


# ---------------------------------------------------------------- 地图标记

# {0}=做什么 {1}=大概几天能到
const MARKER_FORMAT: String = "{0}\n{1}"

const MARKER_ETA_DAYS: String = "约 {0} 天"
const MARKER_ETA_UNKNOWN: String = "路程未知"
const MARKER_ETA_HERE: String = "就在附近"
