# 经营支柱 M3 前置: 追踪目标列表的字段名、类型和状态（静态定义）
#
# 目标列表放在 WSData.economy_data["track_targets"] 里，随存档存取。
# 老存档没有这个键时读成空列表（见 util/EconomyTrackUtils.gd）。
class_name EconomyTrackConstants


# economy_data 里的键名
const KEY_TARGETS: String = "track_targets"


# ---------------------------------------------------------------- 每条目标的字段

const FIELD_ID: String = "id"                          # 唯一编号
const FIELD_TYPE: String = "type"                      # 类型（见下面的 TYPE_）
const FIELD_TITLE: String = "title"                    # 做什么
const FIELD_LOCATION_CODE: String = "location_code"    # 目标据点（没有就空串）
const FIELD_TEAM_CODE: String = "team_code"            # 目标队伍（没有就空串）
const FIELD_DUE_DAY: String = "due_day"                # 到期的世界天数（没有期限写 NO_DUE_DAY）
const FIELD_STATUS: String = "status"                  # 状态（见下面的 STATUS_）
const FIELD_DETAIL: String = "detail"                  # 展开后的详情文字
const FIELD_CREATED_DAY: String = "created_day"        # 创建时的世界天数

const FIELD_LIST: Array = [
    FIELD_ID,
    FIELD_TYPE,
    FIELD_TITLE,
    FIELD_LOCATION_CODE,
    FIELD_TEAM_CODE,
    FIELD_DUE_DAY,
    FIELD_STATUS,
    FIELD_DETAIL,
    FIELD_CREATED_DAY,
]

# 不限期时的到期天数
const NO_DUE_DAY: int = -1


# ---------------------------------------------------------------- 类型

# 调试入口加的假目标
const TYPE_DEBUG: String = "debug"

# 悬赏（M3 悬赏榜用）
const TYPE_BOUNTY: String = "bounty"
# 行商订单（M4 订单页）：目标写在目的城的杂货铺，卖够件数就交差
const TYPE_ORDER: String = "order"


# ---------------------------------------------------------------- 状态

# 进行中：显示在追踪面板和地图上
const STATUS_ACTIVE: String = "active"

# 已完成：不再显示
const STATUS_DONE: String = "done"

# 已过期：不再显示
const STATUS_EXPIRED: String = "expired"

const STATUS_LIST: Array = [
    STATUS_ACTIVE,
    STATUS_DONE,
    STATUS_EXPIRED,
]


# ---------------------------------------------------------------- 地图标记

# 找不到目标位置时用它表示「没有位置」
const NO_POSITION: Vector2 = Vector2.INF
