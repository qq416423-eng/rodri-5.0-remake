extends RefCounted
# 测试探针直接设置这些值，再启动 TestBattleScene。
# 保留脚本路径，供现有测试工具和已导出的游戏资源读取。

const COUNT := 300
const CAVALRY_ARMY_DISTANCE := 3000

static var auto_start_battle: bool = false
static var stress_kind: String = ""

static var group_label: String = ""

static func reset() -> void:
    group_label = ""
    stress_kind = ""
    auto_start_battle = false
