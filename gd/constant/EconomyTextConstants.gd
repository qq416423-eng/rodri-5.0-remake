# 经营支柱 M1: 账本界面的文字常量
#
# 约定：标题不超过 12 字（TITLE_ 开头），按钮不超过 4 字（BTN_ 开头）。
# 放这里是为了改文案不动界面代码。{0} {1} 是占位符，和 MessageConstants 的写法一致。
#
# 行名和仓库里已有的 EconomyConstants 分类一一对应（括号里是分类字符串）。
# 贸易、悬赏目前逻辑层还没有分类，进账被兜底进 other_income，所以先按「预留」显示。
class_name EconomyTextConstants


# ---------------------------------------------------------------- 标题

const TITLE_LEDGER: String = "经营账本"
const TITLE_NET_PROFIT: String = "本周期净利润"
const TITLE_SECTION_INCOME: String = "收入"
const TITLE_SECTION_SPEND: String = "支出"


# ---------------------------------------------------------------- 默认屏：一句结论

# 结论句只由净利润生成，{0}=一个结算周期的天数。数字接在后面（滚动数字带「德里」后缀）
const CONCLUSION_PROFIT: String = "这 {0} 天净赚"
const CONCLUSION_LOSS: String = "这 {0} 天亏了"
const CONCLUSION_EVEN: String = "这 {0} 天不赚不亏"

# 默认屏 4 行里的两个新行名（税收、军饷沿用 ROW_TAX / ROW_WAGE）
const ROW_NET_PROFIT: String = "净利润"
const ROW_OTHER_NET: String = "其他收支"

# 待结算税收（非 0 时才显示的一行小字，不算在 4 行里）：{0}=金额
const PENDING_TAX_HINT: String = "待结算税收 {0} 德里（到结算日才进账）"


# ---------------------------------------------------------------- 行名

# 收入
const ROW_TAX: String = "税收"                    # tax_income
const ROW_STALL: String = "寄售收入"              # stall_income                    # tax_income
# 城头价牌上的箭头（卖得贵）
const PRICE_SIGN_ARROW: String = "▲"
const ROW_SHOP_WITHDRAW: String = "货铺取款"        # shop_withdraw
const ROW_BUILD_REFUND: String = "建设退款"        # build_refund
const ROW_OTHER_INCOME: String = "其他收入"        # other_income
const ROW_TRADE: String = "贸易"                  # 预留，逻辑层暂无分类
const ROW_BOUNTY: String = "悬赏"                 # 预留，逻辑层暂无分类

# 支出
const ROW_WAGE: String = "军饷"                    # wage
const ROW_WAGE_FACILITY: String = "设施工人军饷"    # wage_facility
const ROW_BUILD_SPEND: String = "建设支出"          # build_spend
const ROW_SHOP_RENT: String = "货铺租金"            # shop_rent
const ROW_SHOP_DEPOSIT: String = "货铺本金"         # shop_deposit
const ROW_OTHER_SPEND: String = "其他支出"          # other_spend

# 预留行没有数据时，金额栏显示这个
const ROW_NO_DATA: String = "无"


# ---------------------------------------------------------------- 发饷预警条

const ALERT_DAYS_LEFT: String = "还剩 {0} 天发饷"
const ALERT_CASH: String = "现金 {0} 德里"
const ALERT_EXPECTED: String = "预计军饷 {0} 德里"
const ALERT_SHORTAGE: String = "还差 {0} 德里"
const ALERT_ENOUGH: String = "军饷够发"


# ---------------------------------------------------------------- 对比

const COMPARE_LAST_TO_NOW: String = "上期 {0} → 本期 {1}"
const COMPARE_NO_LAST: String = "首期，没有上期数据"


# ---------------------------------------------------------------- 按钮

const BTN_CLOSE: String = "关闭"
# 明细的展开 / 收起（默认收起）
const BTN_DETAIL: String = "明细"
const BTN_DETAIL_BACK: String = "收起"
# 预留：账本只留最近 6 期（EconomyConfig.LEDGER_MAX_PERIODS），以后要翻页时用
const BTN_PREV_PERIOD: String = "上期"
const BTN_NEXT_PERIOD: String = "下期"
const BTN_CURRENT_PERIOD: String = "本期"


# ---------------------------------------------------------------- 账本界面补充

# 净利润行的飘字后缀
const NET_PROFIT_FLOAT_SUFFIX: String = " 德里"

# 领地税收明细的小节标题
const TITLE_SECTION_FIEF_TAX: String = "领地税收明细"

# 发饷预警：够发时的整句模板，{0}=还剩天数 {1}=现金 {2}=预计军饷
const ALERT_OK_LINE: String = "还剩 {0} 天发饷，现金 {1} 德里\n预计军饷 {2} 德里"


# ================================================================ M2 行商 1.0：行情面板

# ---------------------------------------------------------------- 标题

const TITLE_MARKET: String = "本地行情"
const TITLE_MARKET_SPECIALTY: String = "本地特产（买得便宜）"
const TITLE_MARKET_SHORTAGE: String = "本地紧俏（卖得贵）"
const TITLE_MARKET_MODIFIER: String = "临时行情"


# ---------------------------------------------------------------- 按钮

const BTN_MARKET: String = "行情"
const BTN_MARKET_UP: String = "涨"
const BTN_MARKET_DOWN: String = "跌"
const BTN_MARKET_CLEAR: String = "清空"


# ---------------------------------------------------------------- 行内文字

const MARKET_TAG_SPECIALTY: String = "特产"
const MARKET_TAG_SHORTAGE: String = "紧俏"
const MARKET_TAG_UP: String = "涨"
const MARKET_TAG_DOWN: String = "跌"

# {0}=买入价 {1}=涨跌百分比
const MARKET_BUY: String = "买 {0}"
# {0}=收购价
const MARKET_SELL: String = "卖 {0}"
# {0}=据点名字 {1}=收购价
const MARKET_SELL_AT: String = "去 {0} 卖 {1}"
# {0}=据点名字 {1}=买入价
const MARKET_BUY_AT: String = "去 {0} 买 {1}"
# {0}=每件赚多少
const MARKET_PROFIT: String = "每件赚 {0}"
const MARKET_NO_PROFIT: String = "没有赚头"
# {0}=涨跌百分比
const MARKET_PRICE_UP: String = "涨 {0}%"
const MARKET_PRICE_DOWN: String = "跌 {0}%"
const MARKET_PRICE_FLAT: String = "持平"

# 没有可显示的行时
const MARKET_EMPTY_SPECIALTY: String = "这里没有便宜的特产"
const MARKET_EMPTY_SHORTAGE: String = "这里没有紧俏货"
const MARKET_NO_BEST_LOCATION: String = "别处没有更贵的"

# 表头说明（告诉玩家这些数字是干嘛的）
const MARKET_HINT: String = "买 = 在这里买一件的价，卖 = 在这里卖一件的价，颜色和箭头是比商品原价。「去 X 卖/买」后面的箭头是比这里的卖/买价。"

# 临时价格修正条：{0}=商品名 {1}=涨跌百分比 {2}=还剩天数
const MARKET_MODIFIER_LINE: String = "{0} 临时{1}，还剩 {2}"
const MARKET_MODIFIER_NONE: String = "现在没有临时行情"
const MARKET_MODIFIER_DAY_UNIT: String = "天"
const MARKET_MODIFIER_EXPIRED: String = "今天到期"

# 调试入口飘字：{0}=商品名 {1}=涨跌百分比 {2}=天数
const MARKET_DEBUG_FLOAT: String = "{0} {1}，持续 {2} 天"
const MARKET_DEBUG_CLEARED: String = "已清空这里的临时行情"

# 据点信息面板上的特产一行：{0}=特产名字顿号隔开 {1}=共几种
const LOCATION_SPECIALTY_LINE: String = "本地特产（便宜）：{0} 等 {1} 种"
const LOCATION_SPECIALTY_NONE: String = "本地没有特产"
const LOCATION_SPECIALTY_MORE: String = "…"

# 行内的临时修正：{0}=涨 30% / 跌 20%，{1}=还剩天数
const MARKET_ROW_MODIFIER: String = "临时{0} · 剩 {1} 天"


# ================================================================ M2 行商 1.0：一趟行商小结

const TITLE_TRIP_SUMMARY: String = "行商小结"
const BTN_TRIP_SUMMARY_OK: String = "知道了"

const TRIP_SUMMARY_BUY: String = "买入花费"
const TRIP_SUMMARY_SELL: String = "卖出收入"
const TRIP_SUMMARY_PROFIT: String = "利润"
const TRIP_SUMMARY_MONEY: String = "期间现金变化"
const TRIP_SUMMARY_OTHER: String = "其他收支"
const TRIP_SUMMARY_DAYS: String = "本趟天数"

# 路线：{0}=买入据点 {1}=卖出据点
const TRIP_SUMMARY_ROUTE: String = "{0} → {1}"
const TRIP_SUMMARY_DAY_UNIT: String = "天"
const TRIP_SUMMARY_NO_OTHER: String = "没有其他收支"
# 小结底部说明：其他收支是什么
const TRIP_SUMMARY_HINT: String = "其他收支 = 期间现金变化 − 利润（军饷、税收、建造等不经买卖的钱）"
# ---------------------------------------------------------------- M9 税率与幸福度

# 领地明细里每一块地的行名
const ROW_TAX_RATIO: String = "税率"
const ROW_DAILY_INCOME: String = "每日税金"
const ROW_HAPPINESS: String = "幸福度"

# 3 个税率档位（和 EconomyConfig.TAX_RATIO_TIER_LIST 一一对应）
const BTN_TAX_TIER_LIST: Array = ["10%", "20%", "30%"]

# {0}=每日税金
const FIEF_DAILY_INCOME: String = "{0} 德里"
# {0}=预计每周期变化（带正负号）
const FIEF_HAPPINESS_FORECAST: String = "预计每周期 {0}"
const FIEF_HAPPINESS_FORECAST_FLAT: String = "预计每周期持平"
# 幸福度低于警戒线时的提示
const FIEF_HAPPINESS_LOW: String = "幸福度低：减产"
# 账本里税率行只是只读显示，改税率的地方在村庄厅的税务官
const FIEF_TAX_READONLY_HINT: String = "改税率找村庄厅的税务官"

# 税务官（村庄厅里的 NPC）
const NPC_NAME_TAX_OFFICER: String = "税务官"
# 对话：{0}=眼下税率 {1}=这一档每期税金 {2}=幸福度每期变化（带正负号）
const TAX_OFFICER_STATE_HEAD: String = "眼下税率 {0}：每期税金 {1} 德里，幸福度每期 {2}"
# 对话：{0}=税率 {1}=这一档每期税金 {2}=幸福度每期变化（带正负号）
const TAX_OFFICER_TIER_LINE: String = "改 {0}：每期税金 {1} 德里，幸福度每期 {2}"
# 对话：选完以后回一句，{0}=税率 {1}=每期税金 {2}=幸福度预计每期变化（带正负号）
const TAX_OFFICER_CHANGED: String = "记下了。这座村庄从今天起按 {0} 收税：每期税金 {1} 德里，幸福度预计每期 {2}。"
# 对话：这座村庄不是玩家的
const TAX_OFFICER_NO_VILLAGE: String = "（这座村庄眼下不在您的名下，没有税可收。）"


# === 批次2a 新增 ===

# ---------------------------------------------------------------- 野生雇佣兵对话（买断 / 短雇 / 离开）

# 开场白。{0}=人数 {1}=兵种名 {2}=买断总价 {3}=定钱 {4}=每期租金 {5}=租期天数 {6}=称呼（大人/夫人）
const HIRE_MEET_TEXT: String = "您好{6}, 我们这边有 {0} 名「{1}」。\n买断 {2} 德里, 人归您。短雇先给 {3} 德里定钱, 每 20 天再给 {4} 德里。\n{5} 天后我们走人, 装备和练出的等级一起带走。"

# 拿不到这路兵马的信息时的兜底台词
const HIRE_MEET_FALLBACK: String = "您好, 我们这队人马想找份活干。"

# 选项名。{0}=定钱
const HIRE_OPTION_BUYOUT: String = "买断"
const HIRE_OPTION_SHORT: String = "短雇（定钱 {0} 德里）"
const HIRE_OPTION_LEAVE: String = "离开"

# 短雇签约成功。{0}=人数 {1}=定钱 {2}=每期租金 {3}=租期天数
const HIRE_SHORT_OK: String = "定钱 {1} 德里收了。{0} 人跟我们走, 每 20 天 {2} 德里, {3} 天后到期。"
# 定钱不够
const HIRE_SHORT_NO_MONEY: String = "定钱不够, 回去凑凑吧。"
# 队伍装不下
const HIRE_SHORT_NO_TROOP: String = "您的队伍装不下这么多人。"
# 其它原因
const HIRE_SHORT_FAIL: String = "这事今天谈不成。"

# ---------------------------------------------------------------- 佣兵队长（到期前 10 天主动说话）

# {0}=还剩天数 {1}=续约后每期租金 {2}=按现等级买断的总价
const HIRE_CAPTAIN_TEXT: String = "期限还剩 {0} 天。要走, 我们今天就收拾东西；要留, 续 20 天, 每 20 天租金 {1} 德里；想让我们一直跟着, 现在买断, 按他们现在的身价 {2} 德里。"
const HIRE_CAPTAIN_OPTION_DISMISS: String = "放人"
const HIRE_CAPTAIN_OPTION_RENEW: String = "续 20 天"
const HIRE_CAPTAIN_OPTION_BUYOUT: String = "买断（{0} 德里）"
# 选完以后的回话。{0}=续约后每期租金 {1}=人数
const HIRE_CAPTAIN_RENEWED: String = "续了 20 天, 每 20 天 {0} 德里。"
const HIRE_CAPTAIN_DISMISSED: String = "行, 我们这就收拾东西走人。"
const HIRE_CAPTAIN_BUYOUT_DONE: String = "成, {1} 个人从今天起是您的人了。"
const HIRE_CAPTAIN_BUYOUT_NO_MONEY: String = "德里不够, 这事回头再说。"

# ---------------------------------------------------------------- 追踪面板那一行

# {0}=在队人数 {1}=已胜场数 {2}=需要的胜场 {3}=还剩天数
const HIRE_TRACK_ROW: String = "佣兵 {0} 人 · 已胜 {1}/{2} · 期限剩 {3} 天"


# === 批次3b 新增 ===
# 商队寄售：对话选项上的字（孩子点之前就知道后果）。
# {0}=件数 {1}=货名 {2}=城名 {3}=约几天
const CONSIGN_DETAIL: String = "捎 {0} 件{1}，到{2}约 {3} 天，抽三成"
# 商队寄售：选完以后商队回一句。占位符和上面一样：{0}=件数 {1}=货名 {2}=城名 {3}=约几天
const CONSIGN_DONE: String = "（商队收下 {0} 件{1}，约 {3} 天后到{2}，卖掉再给钱，抽三成。）"



# === 批次3a2 新增 ===
# ---------------------------------------------------------------- 情报册（3a-2）

const TITLE_INTEL_BOOK: String = "行情 · 情报册"
const TITLE_INTEL_CARRIED: String = "手里的货"
const TITLE_INTEL_WHERE_BUY: String = "去哪进货"

# 顶部一句话：这些价是听来的，不是今天的真价
const INTEL_HINT: String = "向路上的村民或商队打听行情。免费消息可能有误，旧消息也会过时，到店再核对。"

# 手里的货：{0}=城名 {1}=价（已经带「约」或「???（旧消息）」）
const INTEL_CARRIED_SELL: String = "{0} 卖 {1}"
const INTEL_CARRIED_NO_ROUTE: String = "还没打听到销路"

# 去哪进货：{0}=城名 {1}=货名 {2}=价
const INTEL_BUY_LINE: String = "{0} {1} 买 {2}"
# 村民只给方向：{0}=城名 {1}=货名 {2}=贵 / 平 / 贱
const INTEL_DIR_LINE: String = "{0} {1} {2}"

# 价：{0}=德里数
const INTEL_PRICE: String = "{0} 德里"
# 11~20 天：变灰并加「约」
const INTEL_PRICE_ABOUT: String = "约 {0} 德里"
# 超过 20 天：只留城名和货名
const INTEL_PRICE_OLD: String = "???（旧消息）"

# 每条情报的日期：{0}=第几天
const INTEL_DAY: String = "听于第 {0} 天"

# 两块都空的时候
const INTEL_EMPTY_CARRIED: String = "背包里没有货"
const INTEL_EMPTY_WHERE: String = "还没打听到哪里进货"

# 村民说的三个方向词
const INTEL_DIR_HIGH: String = "贵"
const INTEL_DIR_FLAT: String = "平"
const INTEL_DIR_LOW: String = "贱"
