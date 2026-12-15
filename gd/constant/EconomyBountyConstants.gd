# 经营支柱 M3: 悬赏榜的静态定义（字段名、档位、状态、悬赏模板）
#
# 悬赏模板里的目标队伍都来自 NpcTeamConstants 里已有的强盗队伍。
# 界面只读这里的配置，加悬赏、改赏金都不用改界面代码。
# 运行时数据（布告栏上摆着哪几条、玩家接了哪几条）放在 WSData.economy_data，见 util/EconomyBountyUtils.gd。
class_name EconomyBountyConstants


# economy_data 里的键名
const KEY_BOUNTIES: String = "bounties"            # 玩家接下和已完成的悬赏
const KEY_BOARDS: String = "bounty_boards"         # 每个据点布告栏上摆着的悬赏（据点代码 → 布告栏）


# 布告栏自己的记账字段（一个据点的布告栏是一个字典）
# 一个据点 30 天一个周期，最多摆 3 轮，每轮 1~2 条；三轮摆完就空榜，等下一个周期
const BOARD_FIELD_CYCLE_START_DAY: String = "cycle_start_day"   # 这个 30 天周期的第一天
const BOARD_FIELD_ROUND_INDEX: String = "round_index"           # 本周期已经摆到第几轮（从 1 起）
const BOARD_FIELD_ROUND_DAY: String = "round_day"               # 这一轮是哪天摆上去的


# ---------------------------------------------------------------- 每条悬赏的字段

const FIELD_ID: String = "id"
const FIELD_TEAM_CODE: String = "team_code"                    # 目标队伍（来自 NpcTeamConstants）
const FIELD_TIER: String = "tier"                              # 档位：弱、中、强
const FIELD_REWARD_MONEY: String = "reward_money"              # 赏金
const FIELD_REWARD_REPUTATION: String = "reward_reputation"    # 声望奖励
const FIELD_DUE_DAY: String = "due_day"                        # 到期的世界天数
const FIELD_STATUS: String = "status"
const FIELD_BOARD_LOCATION_CODE: String = "board_location_code"  # 哪个据点的布告栏贴的
const FIELD_TRACK_ID: String = "track_id"                      # 对应追踪面板里那条目标的 id
const FIELD_CREATED_DAY: String = "created_day"
const FIELD_ACCEPTED_DAY: String = "accepted_day"
const FIELD_SOLDIER_COUNT: String = "soldier_count"          # 目标队伍的人数（摆布告栏时按玩家战力算好）
const FIELD_POWER_ESTIMATE: String = "power_estimate"        # 目标队伍的大致战力（人数 × 平均单兵战力）
const FIELD_KIND: String = "kind"                            # 悬赏种类：城市 / 村民 / 首领
const FIELD_REWARD_RELATION: String = "reward_relation"      # 村民委托涨多少所属城的地点关系
const FIELD_TEAM_SMALL_TYPE: String = "team_small_type"      # 这伙强盗是哪种（本地强盗按刷怪区定）
const FIELD_SPAWN_CODE: String = "spawn_code"                # 本条悬赏自己那支队伍的代码（不是原版首领代码）


# 悬赏队专用前缀：econ_bounty_<模板队伍代码>__<悬赏 id>
# 这个代码不在 NpcTeamConfig.VILLAIN_BOSS_CONFIG 里，所以 TeamUtils.get_mw_team_node() 给的是
# MWTeamRobber（普通强盗），不会变成原版首领，也永远指不到地图上那支原版首领。
# NpcTeamConfig.get_npc_team_name_by_code() 认这个前缀，队名沿用原版那伙强盗的名字
# （那边用字面量，不引用本类，避免循环依赖）
const SPAWN_CODE_PREFIX: String = "econ_bounty_"
const SPAWN_CODE_SEPARATOR: String = "__"


# ---------------------------------------------------------------- 悬赏种类
# 城市布告栏出城市悬赏（偶尔一条首领悬赏）；村庄布告栏只出村民委托
const KIND_CITY: String = "city"
const KIND_VILLAGER: String = "villager"
const KIND_BOSS: String = "boss"
const KIND_LIST: Array = [KIND_CITY, KIND_VILLAGER, KIND_BOSS]


# ---------------------------------------------------------------- 档位

const TIER_WEAK: String = "weak"
const TIER_MID: String = "mid"
const TIER_STRONG: String = "strong"

# 布告栏按这个顺序摆：弱、中、强各一条
const TIER_LIST: Array = [
    TIER_WEAK,
    TIER_MID,
    TIER_STRONG,
]


# ---------------------------------------------------------------- 状态

const STATUS_AVAILABLE: String = "available"    # 贴在布告栏上，还没人接
const STATUS_ACCEPTED: String = "accepted"      # 玩家接了，目标还没打败
const STATUS_COMPLETED: String = "completed"    # 打败了，赏金已发
const STATUS_EXPIRED: String = "expired"        # 过期或目标跑了，作废


# ---------------------------------------------------------------- 悬赏模板

# 模板只定「是哪伙强盗」和「几天内有效」，不管人数：
# 人数按种类定（城市悬赏弱/中/强 70/80/90 人，村民委派 20~40 人），赏金和声望跟着人数走。
# 摆哪一伙由据点周围刷怪区决定（见 EconomyBountyUtils.get_local_team_code_list），不再全图随机抽。
# due_days：从贴上布告栏算起几天内有效。
const BOUNTY_TEMPLATE_LIST: Array = [
    {
        "id": "bounty_robber_leader",
        "team_code": NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER,
        "due_days": 30,
    },
    {
        "id": "bounty_forest_bandit_leader",
        "team_code": NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER,
        "due_days": 30,
    },
    {
        "id": "bounty_pirate_leader",
        "team_code": NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER,
        "due_days": 30,
    },
    {
        "id": "bounty_steppe_bandit_boss",
        "team_code": NpcTeamConstants.NPC_TEAM_CODE.STEPPE_BANDIT_BOSS,
        "due_days": 30,
    },
    {
        "id": "bounty_desert_bandit_boss",
        "team_code": NpcTeamConstants.NPC_TEAM_CODE.DESERT_BANDIT_BOSS,
        "due_days": 30,
    },
]


# ---------------------------------------------------------------- 方位

# 角度从正东起算，每 45 度一个方位（屏幕坐标 y 向下，所以正南是 +y）
const DIRECTION_TEXT_LIST: Array = ["东", "东南", "南", "西南", "西", "西北", "北", "东北"]
