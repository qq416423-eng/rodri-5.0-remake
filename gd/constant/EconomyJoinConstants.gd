# 经营支柱 M8: 入伙任务线的数值和文案（任务书 design_round3/briefs/M8-任务线.md）
#
# 分工：
#   - 状态机、每日推进、指定悬赏写入、使者队生成和回收 → gd/util/EconomyJoinUtils.gd
#   - 使者对话 → gd/game/dialogue/ModKingEnvoyDialogue.gd
#   - 这里只放常量和面向玩家的短句（原版用词，给十二三岁小孩看的）
#
# 进度存在 economy_data["join_quest"]（WSData.gd 在禁改清单，不能加成员；
# static var 不进存档，所以只能放这里）。字段照方案第五轮第 2 节。
class_name EconomyJoinConstants


# ---------------------------------------------------------------- economy_data 键名
const KEY_JOIN_QUEST: String = "join_quest"


# ---------------------------------------------------------------- 任务线字段
const FIELD_STAGE: String = "stage"
const FIELD_COUNTRY: String = "country"
# M8: 一条指定悬赏改成三条同时发出，存的是一组 id
const FIELD_BOUNTY_IDS: String = "bounty_ids"
# 老存档的单条 id：读到它、又没有 bounty_ids 时迁成单元素数组
const LEGACY_FIELD_BOUNTY_ID: String = "bounty_id"
# 老存档迁过来的那条就算数，不再补发
const FIELD_LEGACY_SINGLE: String = "legacy_single"
# 已经打掉的任务线悬赏 id（记录被历史裁剪掉了也还算打过）
const FIELD_BOUNTY_DONE_IDS: String = "bounty_done_ids"
const FIELD_ENVOY_TEAM_UID: String = "envoy_team_uid"
const FIELD_ENVOY_DAY: String = "envoy_day"
const FIELD_JOINED_DAY: String = "joined_day"

# 方案第 2 节的字段之外只多这三个，都是为了让每日钩子跑得稳（不进玩法）
# 同一天只推进一次：重复调用 on_day_pass() 不会推进两次
const FIELD_LAST_DAY: String = "last_day"
# 使者昨天停在哪、连续几天没挪窝（卡住就瞬移）
const FIELD_ENVOY_LAST_X: String = "envoy_last_x"
const FIELD_ENVOY_LAST_Y: String = "envoy_last_y"
const FIELD_ENVOY_STUCK_DAYS: String = "envoy_stuck_days"


# ---------------------------------------------------------------- 阶段
const STAGE_NONE: int = 0            # 未开始
const STAGE_BOUNTY: int = 1          # 已接指定悬赏
const STAGE_BOUNTY_DONE: int = 2     # 悬赏完成，等使者上门
const STAGE_ENVOY_VISITED: int = 3   # 使者已上门
const STAGE_JOINED: int = 4          # 已加入王国（完成）


# ---------------------------------------------------------------- 指定悬赏
# M8: 三条同时发出，全部打掉才推进。人数写死 18 / 25 / 32（弱→中→强），
# 赏金和声望照布告栏口径现算（EconomyBountyUtils.get_reward_for_power / clampi(赏金/100, 2, 40)）
const BOUNTY_COUNT: int = 3
const BOUNTY_SOLDIER_COUNT_LIST: Array = [18, 25, 32]

# 普通强寇队伍（MWTeamRobber，会面里有「进攻」），不用首领悬赏：
# 首领悬赏生成的是 MWTeamLord，会撞 MWTeamLord.gd:520 的类型错误（见调研第 9 节）。
# 三条用三个不同模板：强盗之间同小类型才友好（TeamUtils.gd:552-559），
# 不同小类型关系是 0 不会互打；同 team_code 还会被 find_accepted_by_team 判成「已接」
const BOUNTY_TEMPLATE_TEAM_CODE_LIST: Array = [
    NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER,
    NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER,
    NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER,
]

const BOUNTY_KIND: String = EconomyBountyConstants.KIND_CITY
const BOUNTY_TIER: String = EconomyBountyConstants.TIER_WEAK

# M8: 期限 60 → 90。普通悬赏默认 30 天，三条同时发出、全部打掉才推进，90 天是它的 3 倍；
# 补发（_reissue_bounties）用同一个数
const BOUNTY_DUE_DAYS: int = 90
const BOUNTY_ID_PREFIX: String = "join_bounty"

# 三条落在王城周围多远处（弱→中→强，越强离城越远）
const BOUNTY_SPAWN_DISTANCE_LIST: Array = [120.0, 160.0, 220.0]

# 任务线悬赏不占「最多同时接 2 条」的名额（EconomyBountyUtils.accept_bounty 只数普通悬赏）
const FIELD_IS_JOIN_QUEST: String = "is_join_quest"


# ---------------------------------------------------------------- 使者
# 使者英雄 uid：在 ModNpcRegistry 里登记（英雄名单、读档重盖、对话脚本、立绘同一张表）
const ENVOY_HERO_UID: String = "mod_king_envoy"
const ENVOY_TEAM_CODE: String = "mod_king_envoy_team"
const ENVOY_TEAM_NAME: String = "国王使者"

# 生成在玩家周围这一圈的可走点上（照 TeamUtils._pick_buxiao_position 的做法）
const ENVOY_SPAWN_DISTANCE_LIST: Array = [250.0, 320.0, 400.0]
const ENVOY_SPAWN_SNAP_TOLERANCE: float = 60.0
# 离玩家超过这个距离就瞬移到玩家附近
const ENVOY_TELEPORT_DISTANCE: float = 700.0
# 连续几天没挪窝就算卡住，瞬移到玩家附近
const ENVOY_STUCK_DAYS: int = 2
# 使者贴到玩家这么近就算把话说完（给界面判断用；推进阶段只认对话）
const ENVOY_TALK_DISTANCE: float = 150.0

# 不被别的队伍打死：队伍关系在 TeamUtils.get_team_rel_value（禁改文件）里算，
# 里面已经有一条「这个 team_small_type 对谁都中立」（黑月教廷那一段，:434-437）。
# 这里借用它，不改禁改文件；报告里写了推荐的正式改法。
const USE_NEUTRAL_SMALL_TYPE: bool = true


# ---------------------------------------------------------------- 王国 / 王城
# 四个王国（强寇阵营和玩家派系不算「加入王国」）
static func get_kingdom_country_list() -> Array:
    return [
        WSCountryData.COUNTRY_NAME_ENUM.LUCIANA,
        WSCountryData.COUNTRY_NAME_ENUM.EDRAS,
        WSCountryData.COUNTRY_NAME_ENUM.DORDAR,
        WSCountryData.COUNTRY_NAME_ENUM.HASKAL,
    ]


# 王国 → 国王所在的城（指定悬赏贴在城边，使者也是这个王国派来的）
static func get_king_city_code(_country_code: String) -> String:
    match _country_code:
        WSCountryData.COUNTRY_NAME_ENUM.LUCIANA:
            return "MWCity0001"
        WSCountryData.COUNTRY_NAME_ENUM.EDRAS:
            return "MWCity0003"
        WSCountryData.COUNTRY_NAME_ENUM.DORDAR:
            return "MWCity0005"
        WSCountryData.COUNTRY_NAME_ENUM.HASKAL:
            return "MWCity0007"
    return ""


# ---------------------------------------------------------------- 文案（短句，原版用词）
const TEXT_START_TIP: String = "{0}外有三伙强盗，国王想看看你的本事。"
const TEXT_BOUNTY_DONE_TIP: String = "三伙强盗都打掉了。国王的使者正在找你。"
const TEXT_REISSUE_TIP: String = "有一伙强盗跑了，国王又放出了新的。"
const TEXT_ENVOY_CAME_TIP: String = "{0}的使者来了。"
const TEXT_ENVOY_LEFT_TIP: String = "使者走了。去王城见国王吧。"
const TEXT_JOINED_TIP: String = "你已经入伙了。"


# ---------------------------------------------------------------- 使者对话台词
const ENVOY_LINE_GREET: String = "国王听说了你的名字。"
const ENVOY_LINE_INVITE: String = "他要见你。我在城外等你，跟我来。"
const ENVOY_LINE_KING: String = "别让国王久等。"
const ENVOY_OPTION_GO: String = "我这就去。"
const ENVOY_OPTION_LATER: String = "我再想想。"
const ENVOY_LINE_LATER: String = "那我先回王城回话。"
