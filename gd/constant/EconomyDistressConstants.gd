# 经营支柱 第四轮: 主动匀粮的静态定义
#
# 玩家走进任何村庄，据点界面上有一个「匀粮」按钮；点了才扣粮，不点什么都不会发生。
# 没有随机、没有倒计时、没有断粮、没有关系惩罚。
#
# 运行时数据放在 WSData.economy_data["village_gift"]（村庄代码 → 上次匀粮的天），
# 随 get_save_data() / load_save_data() 整体存取，不改 WSData.gd。
# 计时只用 WSData.system_counter；这个功能不涉及钱。
class_name EconomyDistressConstants


# ---------------------------------------------------------------- economy_data 里的键

# 村庄代码 → 上次匀粮的天（int）
const KEY_VILLAGE_GIFT: String = "village_gift"


# ---------------------------------------------------------------- 数值

# 一次匀几份粮
const GIFT_FOOD_UNITS: int = 5

# 1 份粮 = 100 点消耗（food_stock_value = 消耗点数 / 100，见 FoodUtils.get_food_morale_info）
const FOOD_POINTS_PER_UNIT: int = 100

# 匀完之后这个村的余粮多多少
const GIFT_EXCESS_GOODS: int = 100

# 匀完之后所属城 / 堡的地点关系加多少（走 LocationUtils.plus_player_relation_value）
const GIFT_RELATION_DELTA: float = 1.0

# 同一个村多少天内只匀一次
const GIFT_COOLDOWN_DAYS: int = 10


# ---------------------------------------------------------------- give_gift / can_give_gift 的 reason

const REASON_OK: String = "ok"
const REASON_NOT_ENOUGH_FOOD: String = "not_enough_food"
const REASON_COOLING: String = "cooling"


# ---------------------------------------------------------------- 文案

# 按钮（不超过 4 字，EconTextFitTest 按 240 宽判）
const BTN_GIFT: String = "匀粮"

# {0}=份数 {1}=村名（城名和关系 +1 由原版的地点关系消息自己报，这里不重复，否则消息框两行放不下）
const MSG_GIFT_DONE: String = "你匀出 {0} 份粮，[{1}] 的人很感激"
# {0}=份数
const MSG_GIFT_NO_FOOD: String = "你的粮不够 {0} 份，匀不出来"
# {0}=村名
const MSG_GIFT_COOLING: String = "[{0}] 刚匀过粮，过几天再来"
