# 经营支柱 M0.5: 调试面板的界面文字
#
# 约定和 M1 的 EconomyTextConstants 一样：改文案不动界面代码。
# {0} {1} 是占位符，用 StringUtils.replace 填。

class_name EconomyDebugTextConstants


# ---------------------------------------------------------------- 标题

const TITLE_PANEL: String = "经营调试面板"
const TITLE_STATUS: String = "本周期读数"
const TITLE_MONEY: String = "钱"
const TITLE_REPUTATION: String = "声望"
const TITLE_RESERVED: String = "未开放"


# ---------------------------------------------------------------- 读数行

const STATUS_DAY: String = "第 {0} 天（第 {1} 期）"
const STATUS_DAYS_LEFT: String = "距发饷 {0} 天"
const STATUS_EXPECTED_INCOME: String = "预计收入 {0} 德里"
const STATUS_EXPECTED_WAGES: String = "预计军饷 {0} 德里"
const STATUS_MONEY: String = "现金 {0} 德里"
const STATUS_REPUTATION: String = "声望 {0}"
const STATUS_RECORDED: String = "本期已记：收入 {0} / 支出 {1}"
const STATUS_WARN_SHORTAGE: String = "现金不够发饷，还差 {0} 德里"


# ---------------------------------------------------------------- 按钮

const BTN_ADD_MONEY: String = "加{0}"
const BTN_SPEND_MONEY: String = "扣{0}"
const BTN_ADD_REPUTATION: String = "声望+{0}"
const BTN_CLEAR_DEBUG_DATA: String = "清除数据"
const BTN_CLOSE: String = "关闭"

# 占位按钮：功能依赖别的里程碑或游戏里没有现成方法，按钮是灰的
const BTN_FAST_FORWARD: String = "快进"
const BTN_REFRESH_BOUNTY: String = "刷悬赏"
const BTN_PRICE_MODIFIER: String = "改价"

# 色块入口上的字
const ENTRY_BUTTON: String = "调"


# ---------------------------------------------------------------- 金额档位的短写法

const UNIT_THOUSAND: String = "千"
const UNIT_TEN_THOUSAND: String = "万"


# ---------------------------------------------------------------- 操作结果

const RESULT_ADD_MONEY_OK: String = "已加 {0} 德里"
const RESULT_SPEND_MONEY_OK: String = "已扣 {0} 德里"
const RESULT_SPEND_MONEY_FAIL: String = "现金不够，没扣"
const RESULT_ADD_REPUTATION_OK: String = "已加 {0} 声望"
const RESULT_ADD_REPUTATION_FAIL: String = "找不到玩家英雄的声望字段，没加"
const RESULT_CLEARED: String = "已清除 {0} 条调试记录"
const RESULT_CLEARED_EMPTY: String = "没有调试记录，不用清"
const RESULT_FAILED: String = "操作没生效"


# ---------------------------------------------------------------- 未开放功能的说明

const NOTE_FAST_FORWARD: String = "快进：游戏里没有现成的快进方法，没做"
const NOTE_BOUNTY: String = "刷悬赏：悬赏系统还没做"
const NOTE_PRICE_MODIFIER: String = "改价：临时价格修正还没做"


# ---------------------------------------------------------------- 提示

const HINT_TOGGLE: String = "按 F9 或点右下角色块开关"
