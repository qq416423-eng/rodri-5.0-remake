# 经营支柱 M4: 行商订单的文字常量
#
# 约定：标题不超过 12 字（TITLE_ 开头），按钮不超过 4 字（BTN_ 开头）。
# {0} {1} 是占位符，和 MessageConstants 的写法一致。改文案不动界面代码。
# 用词沿用原版：德里、赏金、期限、布告栏、杂货铺、目标追踪。
class_name EconomyOrderTextConstants


# ---------------------------------------------------------------- 页签

const TAB_BOUNTY: String = "悬赏"
const TAB_ORDER: String = "订单"


# ---------------------------------------------------------------- 订单页

const HINT_ORDER: String = "接单先扣押金，把货运到那座城的杂货铺卖掉，赏金自动到账。"
# 这一轮一张单都摆不出来时的板顶一行（下面照样挂原版木牌）
const EMPTY_ORDER_HINT: String = "这阵子没新订单，过几天再来"

const BTN_ACCEPT: String = "接单"
const BTN_ABANDON: String = "放弃订单"
const BTN_LICENSE: String = "领执照"

# 不能接单时按钮上的字（灰掉，写明原因）
const BTN_NEED_LICENSE: String = "要执照"
const BTN_NEED_MONEY: String = "钱不够"
const BTN_IS_FULL: String = "接满了"


# ---------------------------------------------------------------- 执照

const LICENSE_NAME_FOOT: String = "行脚商"
const LICENSE_NAME_SMALL: String = "小商人"
const LICENSE_NAME_CARAVAN: String = "商队主"

# 现在的档位（还没到最高档时带上下一档的名字，省一行，面板放得下）
const LICENSE_CURRENT: String = "行商执照：{0}"
const LICENSE_CURRENT_NEXT: String = "行商执照：{0}（下一档：{1}）"
# 已经是最高档
const LICENSE_MAX: String = "行商执照：{0}（已到最高档）"

# 条件行：{0}=现在几趟 / 完成几张
const LICENSE_ROW_TRIP: String = "跑满 {1} 趟行商（{0}/{1}）"
const LICENSE_ROW_ORDER: String = "完成 {1} 张订单（{0}/{1}）"
# 条件行：交多少钱
const LICENSE_ROW_FEE: String = "交 {0} 德里"

# 领到执照时屏幕中央那一句（原版大字，2 秒）
const LICENSE_UP_SMALL: String = "你现在是小商人了"
const LICENSE_UP_CARAVAN: String = "你现在是商队主了"


# ---------------------------------------------------------------- 卡片上的行

# {0}=目的城 {1}=件数 {2}=货名
const ROW_DEST: String = "到 {0} 卖 {1} 件{2}"
# 赏金和押金并成一行（订单页面板要压在 680 以内，一行省 28 像素）
# {0}=赏金 {1}=押金
const ROW_REWARD_DEPOSIT: String = "赏金：{0} 德里 · 押金：{1} 德里"
# {0}=还剩几天。和悬赏卡同一个说法：「期限：14 天」
const ROW_DEADLINE: String = "期限：{0}"
const DEADLINE_DAYS: String = "{0} 天"
const DEADLINE_TODAY: String = "今天到期"
# 进行中的订单卡：期限和已卖几件并成一行，同样省 28 像素
# {0}=还剩几天 {1}=已卖 {2}=共几件
const ROW_DEADLINE_SOLD: String = "期限：{0} · 已卖 {1}/{2} 件"

# 小单 / 中单的档位字
const TIER_SMALL: String = "小单"
const TIER_MID: String = "中单"
# 急单卡的档位字（第 4 步）
const TIER_URGENT: String = "急单"


# ---------------------------------------------------------------- 放弃确认

const CONFIRM_ABANDON: String = "放弃后押金不退。确定放弃这张订单？"
const CONFIRM_ABANDON_OK: String = "放弃"


# ---------------------------------------------------------------- 目标追踪

# 追踪面板那一行的「做什么」：{0}=件数 {1}=货名
const TRACK_TITLE: String = "卖 {0} 件{1}"
# 急单的追踪行和地图标记：前面多一个「急」，在地图上和普通单一眼分得开
# {0}=件数 {1}=货名
const TRACK_TITLE_URGENT: String = "急！卖 {0} 件{1}"

# 急单由头（消息里用）：{0}=缺货城 {1}=由头 {2}=货名
const URGENT_KIND_FESTIVAL: String = "办节庆"
const URGENT_KIND_FAMINE: String = "闹饥荒"
const URGENT_KIND_WAR: String = "打仗"
# 展开后的详情：{0}=货名 {1}=件数 {2}=目的城 {3}=赏金 {4}=期限（「12 天」/「今天到期」）
# {4} 前面写「期限：」，和卡上那一行同一个说法；天数每天跟着刷（EconomyOrderUtils.on_day_pass）
const TRACK_DETAIL: String = "订单：把 {1} 件{0}运到{2}的杂货铺卖掉，赏金 {3} 德里。期限：{4}，过期押金不退。"
