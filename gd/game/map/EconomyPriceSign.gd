# 经营支柱 3a-2: 城头价牌
#
# 挂在大地图的城头上，写「这里的这种货卖得比你买进来的贵」：货的图标 + 绿箭头 + 卖价。
# 一座城一块牌，只写最赚的那一种货（孩子看一块牌上两个数会懵）。
# 挂不挂、挂哪种，由 EconomyPriceSignRoot 按三条条件算好再传进来，这里只负责显示。
#
# 底板用游戏自带的 message_dark_frame.png（追踪面板同款深色小框），文字不再直接压地图。
class_name EconomyPriceSign extends Node2D

@onready var board_node: PanelContainer = $Board
@onready var icon_node: TextureRect = $Board / Row / Icon
@onready var arrow_node: TextureRect = $Board / Row / Arrow
@onready var price_node: Label = $Board / Row / Price


func _ready() -> void :
    hide()


# _goods_uid：这城里最赚的、玩家背包里有的那种货；_sell_price：在这里卖一件得多少
func setup(_location_code: String, _goods_uid: String, _sell_price: int) -> void :
    var _point: Vector2 = GlobalLocationData.get_location_point(_location_code)
    if _point == Vector2.ZERO:
        hide()
        return
    global_position = _point + Vector2(0, -EconomyConfig.PRICE_SIGN_OFFSET_Y)
    var _path: String = EconomyPriceUtils.get_goods_cover_path(_goods_uid)
    if _path != "" and ResourceLoader.exists(_path):
        icon_node.texture = load(_path)
    price_node.text = str(_sell_price)
    _fit_board()
    show()


# 底板按内容收缩，再挪到城头点正上方居中（PanelContainer 自己不会居中）
func _fit_board() -> void :
    board_node.reset_size()
    board_node.position = - board_node.size * 0.5
