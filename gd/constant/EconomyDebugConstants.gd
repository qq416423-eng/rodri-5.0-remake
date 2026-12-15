# 经营支柱 M0.5: 调试面板的开关和键名（静态定义）
#
# ECONOMY_DEBUG 是调试面板的总开关：玩家版是 false，
# 面板不再出现、按键没反应、所有调试操作也会被 EconomyDebugUtils 拒绝。
# 只有测试会把它临时改成 true。

class_name EconomyDebugConstants


# 调试面板总开关。发布版改成 false
static var ECONOMY_DEBUG: bool = false


# 调试数据在 WSData.economy_data 里的键名。
# 调试面板产生的所有数据都放这一个字典里，「清除调试数据」就是把它整个清空。
# 以后别的里程碑要往调试面板里加东西（比如临时价格修正），也放这里，清除时一起清。
const DEBUG_DATA_KEY: String = "debug_data"


# 调试流水（debug_data.log）里每条记录的动作类型
const ACTION_ADD_MONEY: String = "add_money"
const ACTION_SPEND_MONEY: String = "spend_money"
const ACTION_ADD_REPUTATION: String = "add_reputation"


# debug_data 里的字段名
const FIELD_LOG: String = "log"
const FIELD_MONEY_ADDED: String = "money_added"
const FIELD_MONEY_SPENT: String = "money_spent"
const FIELD_REPUTATION_ADDED: String = "reputation_added"
