# 经营支柱 M0.5: 调试面板的可调数值
#
# 只放数值和开关。界面文字在 EconomyDebugTextConstants，不在这里。

class_name EconomyDebugConfig


# 呼出 / 收起面板的按键。
# 现有按键：F2 战斗合成渲染、F3 和 F4 战斗坐标网格、F6 性能仪表盘、K 秒杀、
# H 隐藏界面、空格 暂停或继续、WASD 移动。F9 没被占用，用它。
const TOGGLE_KEY: int = KEY_F9


# 加钱、扣钱按钮的档位（德里）。加和扣共用这一组
const MONEY_STEP_LIST: Array = [1000, 10000]


# 加声望按钮的档位
const REPUTATION_STEP_LIST: Array = [5, 50]


# 调试流水最多留几条（避免存档越来越大）
const LOG_MAX_COUNT: int = 50


# 面板开着时每隔多少秒刷新一次读数（用 _process 累加，不新建 Timer）
const REFRESH_INTERVAL: float = 0.5


# 面板最小宽度、离屏幕右边的距离
const PANEL_MIN_WIDTH: float = 360.0
const PANEL_MARGIN: float = 16.0


# 手机上没有键盘，再放一个色块入口。它会压在右下角物品按钮上，玩家版不显示
const SHOW_TOUCH_ENTRY: bool = false


# 色块入口的边长
const ENTRY_SIZE: float = 32.0
