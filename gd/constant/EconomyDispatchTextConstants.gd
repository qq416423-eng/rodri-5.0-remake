# 经营支柱 M7: 派遣的文案（一字不差照 design_round5/M7-方案-定稿.md §3）
#
# 约定：选项名（OPTION_ 开头）不超过 4 字；台词（TEXT_ 开头）就是对话框里那一行；
# 列表项（LIST_ 开头）是选城 / 选店 / 选村那一屏的每一行；回话（REPLY_ 开头）是分队长出发后那句。
# {0} {1} 是占位符，和 MessageConstants 的写法一致。改文案不动对话代码。
# 地图消息的文案不在这里，在 gd/constant/MessageConstants.gd 的 MESSAGE_ENUM（定稿 §3 那张表）。
class_name EconomyDispatchTextConstants


# ---------------------------------------------------------------- 顶层（插在「行动指令」后面）

# 这个分队没有差事
const OPTION_DISPATCH: String = "派遣"
const TEXT_DISPATCH: String = "给你派个活。"

# 这个分队有差事：{0}=押运 / 守店 / 清剿 {1}=还剩几天
const OPTION_BUSY: String = "差事"
const TEXT_BUSY: String = "我正在{0}，期限 {1} 天。"


# ---------------------------------------------------------------- 差事下面

const OPTION_CANCEL: String = "取消差事"
const TEXT_CANCEL: String = "差事不用做了，原地待命。"
const TEXT_CANCEL_REPLY: String = "好的，我们在此待命。"

const OPTION_BACK: String = "返回"
const TEXT_BACK: String = "算了，没什么。"


# ---------------------------------------------------------------- 派遣下面（三个活）

const OPTION_ESCORT: String = "押运"
const TEXT_ESCORT: String = "替商队押运一趟货。"

const OPTION_GUARD: String = "守店"
const TEXT_GUARD: String = "去替我看店，每天 {0} 德里。"

const OPTION_CLEAR: String = "清剿"
const TEXT_CLEAR: String = "去清剿附近的弱匪。"

const TEXT_BACK_DISPATCH: String = "算了，不派了。"

# 清剿派出前比战力：打不过就不派（{0}=分队战力 {1}=匪队战力）
# 门槛和原版巡逻一致：自己战力 > 对方 × 1.2 才打（MWTeamVillager.handle_mw_team_node_collision）
const TEXT_CLEAR_TOO_WEAK: String = "分队战力 {0}，打不过这伙弱匪（战力 {1}）。"

# 刷不出匪队（村旁取不到可走点 / 没有野外刷怪区）时的说明：不能照说「这就去清剿」
const TEXT_CLEAR_NO_GANG: String = "这附近找不到可清剿的匪徒。"

# ---------------------------------------------------------------- 列表里每一项（选城 / 选店 / 选村）

# 押运：{0}=城名 {1}=赏金（原版选项按钮可用宽只有 209 像素，去掉了「赏金」二字，
# 实测全部城名 198 像素以内放得下；见 M7-第5步-实现报告）
const LIST_ESCORT: String = "{0} · {1} 德里"
# 守店：{0}=城名 {1}=守满期限的总数（GUARD_REWARD_PER_DAY × GUARD_TERM_DAYS，不是每天多少）
const LIST_GUARD: String = "{0} · {1} 德里"
# 清剿：{0}=村名 {1}=几个弱匪（最长的村名「水晶之河·丽村 · 弱匪 6 人」实测 243 像素放不下，
# 去掉「弱匪」二字后 198 像素）
const LIST_CLEAR: String = "{0} · {1} 人"

# 列表项的台词（选中以后分队长听到的那句）
const SPEECH_ESCORT: String = "就押运去{0}。"
const SPEECH_GUARD: String = "就去守{0}的货铺。"
const SPEECH_CLEAR: String = "就去{0}清剿弱匪。"


# ---------------------------------------------------------------- 分队长出发后的回话

const REPLY_ESCORT: String = "明白！这就押运去{0}。"
const REPLY_GUARD: String = "明白！这就去{0}看店。"
const REPLY_CLEAR: String = "明白！这就去{0}清剿弱匪。"


# ---------------------------------------------------------------- 不能派时的说明（按这个顺序取第一条成立的）

const BLOCK_BUSY: String = "（已经有一支分队在办差事了。）"
const BLOCK_IN_BATTLE: String = "（分队正在打仗，现在派不了。）"
const BLOCK_TEMP_SOLDIER: String = "（分队里有临时兵，不能派遣。）"
const BLOCK_TOO_FEW: String = "（分队至少要 5 名士兵才能派遣。）"
const BLOCK_NO_LICENSE: String = "（要先有小商人执照才能接押运。）"
const BLOCK_NO_CITY: String = "（附近没有可押运的城。）"
const BLOCK_NO_SHOP: String = "（还没有货铺可以守。）"
const BLOCK_RAID_CLOSED: String = "（清剿还没开放。）"

# 八条说明（测试按这个列表核对「各出现一次」）
const BLOCK_TEXT_LIST: Array = [
    BLOCK_BUSY,
    BLOCK_IN_BATTLE,
    BLOCK_TEMP_SOLDIER,
    BLOCK_TOO_FEW,
    BLOCK_NO_LICENSE,
    BLOCK_NO_CITY,
    BLOCK_NO_SHOP,
    BLOCK_RAID_CLOSED,
]


# ---------------------------------------------------------------- 追踪面板那一行

# {0}=押运 / 守店 / 清剿 {1}=地点名 {2}=现成的「期限 N 天」/「今天到期」
const TRACK_ROW: String = "{0} → {1} · {2}"


# ---------------------------------------------------------------- 三种活的叫法

const KIND_NAME_ESCORT: String = "押运"
const KIND_NAME_GUARD: String = "守店"
const KIND_NAME_CLEAR: String = "清剿"
