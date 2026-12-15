# 经营支柱 第九轮: 货铺里的一格货
#
# 一格 = 货架上的一格货（货架每格最多 SLOT_SIZE 件，同一件货多了就排成几格）：
# 图标、名字、卖价、这一格的件数，右上角一个红字小签（卖不动 / 会亏 / 压着 N），
# 第 2 格起再补一条「需求 ×0.55 / ×0.30」的小签（第 1 格不标）。
# 贴图、名字、卖价、件数都交给原版 GoodsBox 画（和杂货铺同一套 188×72 货格，不改它），
# 这里只把卖价换成货铺算好的卖价、按 flag 标红，再补小签。
# 成本、行情、每件赚不进格子，进小框；格子只留一眼能看懂的四个东西。
class_name EconomyShopGoodsCell
extends Control


signal cell_pressed(_uid: String)

const CELL_SIZE: Vector2 = Vector2(188, 72)
# 货架一格最多摆几件（契约第 6 节：12 件 → 5 / 5 / 2 三格）
const SLOT_SIZE: int = 5
# 第 2 格 / 第 3 格起的「需求」小签。文案照契约，先放这里：
# EconomyShopTextConstants.gd 归块 5，这个块不许改它
const SLOT_DEMAND_SECOND: String = "需求 ×0.55"
const SLOT_DEMAND_THIRD: String = "需求 ×0.30"

@onready var tag_node: Label = $Tag
@onready var slot_tag_node: Label = $SlotTag

var goods_box_node: GoodsBox = null

var _uid: String = ""
var _count: int = 0
var _sell_price: int = 0
var _flag: Dictionary = {}
# 这一格是同一种货的第几格（0 起）：第 1 格不标，第 2 格 ×0.55，第 3 格起 ×0.30
var _slot_index: int = 0
# 先 setup 后进树的情况：等 _ready 再刷一次
var _need_refresh: bool = false


func _ready() -> void :
    goods_box_node = $GoodsBox
    # GoodsBox 自己的两个信号都接上：点格子走 b_pressed，右边那个箭头走 exchange。
    # 箭头在格子里藏着（这里只留四个数），接上是为了万一它露出来也点得动，不会没反应。
    goods_box_node.b_pressed.connect(_on_goods_box_pressed)
    goods_box_node.exchange.connect(_on_goods_box_pressed)
    if _need_refresh:
        _refresh()


# _flag 的键：is_loss 会亏（卖价标红）、is_unsold 卖不动、is_held 压着、held_count 件数、
# is_player 玩家自摆（这里只存着，格子上不显示，按钮归界面壳管）
# _flag 里带 "slot_index"：这件货的第几格（0 起，缺省 0 = 第 1 格、不标需求）
func setup(_uid: String, _count: int, _sell_price: int, _flag: Dictionary) -> void :
    self._uid = _uid
    self._count = _count
    self._sell_price = _sell_price
    self._flag = _flag.duplicate()
    self._slot_index = int(self._flag.get("slot_index", 0))
    _need_refresh = true
    if is_node_ready():
        _refresh()


func get_uid() -> String:
    return _uid


# 这一格里有几件（探针断言 5 / 5 / 2 用）
func get_count() -> int:
    return _count


func get_slot_index() -> int:
    return _slot_index


# 第 1 格不标；第 2 格「需求 ×0.55」；第 3 格起「需求 ×0.30」
static func get_slot_demand_text(_slot: int) -> String:
    if _slot <= 0:
        return ""
    if _slot == 1:
        return SLOT_DEMAND_SECOND
    return SLOT_DEMAND_THIRD


func _refresh() -> void :
    _need_refresh = false
    if goods_box_node == null or StringUtils.is_empty(_uid):
        return

    # GoodsBox.init 会把当下的 modulate 记成卖价的底色，格子会被反复复用，
    # 先复位成白色，免得用几次以后红字成了底色、再也变不回正常色
    goods_box_node.money_value_node.modulate = Color.WHITE
    goods_box_node.init({"item": {"uid": _uid}, "count": _count})
    # 格子上不放「挪到对面」的箭头和「新」标：点了弹小框选件数，箭头还会和右上角的小签抢位置
    goods_box_node.exchange_button_node.hide()
    goods_box_node.new_tag_node.hide()
    goods_box_node.select_effect_node.hide()

    var _is_unsold: bool = bool(_flag.get("is_unsold", false))
    var _is_loss: bool = bool(_flag.get("is_loss", false))
    var _is_held: bool = bool(_flag.get("is_held", false))

    # 卖价：用货铺算好的卖价盖掉 GoodsBox 按商品表写的原价；会亏、卖不动标红
    CommonUtils.set_text(
        goods_box_node.money_value_node,
        RollingNumberLabel.format_amount(_sell_price),
        EconomyUiKit.COLOR_BAD if (_is_loss or _is_unsold) else EconomyUiKit.COLOR_TEXT
    )

    # 小签按优先级取一条：卖不动 > 会亏 > 压着 N
    var _tag_text: String = ""
    if _is_unsold:
        _tag_text = EconomyShopTextConstants.UNSOLD_MARK
    elif _is_loss:
        _tag_text = EconomyShopTextConstants.BAG_LOSS
    elif _is_held:
        _tag_text = StringUtils.replace(
            EconomyShopTextConstants.HELD_PROFIT, [int(_flag.get("held_count", 0))]
        )
    tag_node.visible = StringUtils.is_not_empty(_tag_text)
    if tag_node.visible:
        CommonUtils.set_text(tag_node, _tag_text)

    # 第 2 格起的小签：这一格的需求只剩第一格的一小截，写清楚倍数
    var _slot_text: String = get_slot_demand_text(_slot_index)
    slot_tag_node.visible = StringUtils.is_not_empty(_slot_text)
    if slot_tag_node.visible:
        CommonUtils.set_text(slot_tag_node, _slot_text)


func _on_goods_box_pressed(_node) -> void :
    cell_pressed.emit(_uid)
