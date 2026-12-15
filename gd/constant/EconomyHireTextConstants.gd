# 经营支柱 2a: 临时兵在队伍列表里的标记
#
# 2a 之后临时雇佣兵没有独立界面了：买断 / 短雇 / 续约 / 放人都在原版野生雇佣兵
# 和佣兵队长的对话里，所以这里只剩队伍列表要用的两个标记。
# 对话、队长、追踪面板的文案统一放在 EconomyTextConstants 的「批次2a 新增」段。
class_name EconomyHireTextConstants


# 队伍列表里给临时兵打的标记
const TAG_TEMP: String = "临时"
# 同一行里既有临时兵又有正式兵时：{0}=临时兵人数
const TAG_TEMP_COUNT: String = "临时 {0}"
