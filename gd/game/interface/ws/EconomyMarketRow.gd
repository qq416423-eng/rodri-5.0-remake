# 经营支柱 3a-2: 情报册的一行
#
# 一行 = 一条情报（或「手里的货」里的一件货）：
#   图标（这种货）+ 一句话 + 听于第 N 天
# 三态新鲜度只改这一行的颜色和文字，行本身永远在（过期不删条目）：
#   正常 / 变灰 / 更暗（旧消息只剩城名货名）
#
# 行文字由 EconomyMarketInterface 的 static 函数算好再传进来，这里只管显示。
class_name EconomyMarketRow
extends HBoxContainer

@onready var icon_node: TextureRect = $Icon
@onready var text_node: Label = $Text
@onready var day_node: Label = $Day

var goods_uid: String = ""
var day: int = -1
var freshness: int = EconomyMarketInterface.FRESH_NORMAL
var line_text: String = ""


# _goods_uid：这一行说的是哪种货（没货就是空串）；_day：听于第几天（-1 = 没有日期）
func init_row(_goods_uid: String, _text: String, _day: int, _freshness: int) -> void:
    goods_uid = _goods_uid
    line_text = _text
    day = _day
    freshness = _freshness
    refresh()


func refresh() -> void:
    var _icon_path: String = ""
    if StringUtils.is_not_empty(goods_uid):
        _icon_path = EconomyPriceUtils.get_goods_cover_path(goods_uid)
    if StringUtils.is_not_empty(_icon_path):
        CommonUtils.update_texture2(icon_node, _icon_path)
        icon_node.visible = true
    else:
        icon_node.texture = null
        icon_node.visible = false

    CommonUtils.set_text(text_node, line_text)
    if day >= 0:
        CommonUtils.set_text(day_node, StringUtils.replace(EconomyTextConstants.INTEL_DAY, [day]))
    else:
        CommonUtils.set_text(day_node, "")

    modulate = EconomyMarketInterface.get_row_modulate(freshness)
