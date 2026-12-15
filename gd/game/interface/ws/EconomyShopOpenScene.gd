# 经营支柱 第十五轮 · 块 3: 货铺铺面开张演出
#
# 600×360 的铺面：内景背景 + 柜台 + 右下钱箱。点「开张」后铺子当场做买卖：
# 每 2 秒进一位客人（一天 15 位 / 30 秒），掌柜在岗就自己卖（货飞出去、金币进钱箱），
# 没掌柜就点客人头顶的气泡才卖，4 秒不点客人摇头走开。
# 场景不调后端、不改钱箱，只发信号；真结算由界面块调后端（next_slot / serve）。
#
# 三条硬约束：
#   1. 钱箱显示 = 后端此刻的真值，每落一笔由界面调 cash_delta() 加上去；只显示不改钱箱。
#   2. 节奏：每 2 秒 slot_needed 要一位；一天 30 秒 15 位，30 秒到当场收场。
#   3. 面板关闭零计算：空闲即 set_process(false)；顾客、货、金币、飘字全部对象池，
#      节点在 _ready 里一次建好，之后只改属性，不新建节点、不新建数组。
#
# 演出全程不用 Tween：位置、倒计时、滚数都在 advance(dt) 里积分。这样
#   - 测试能用 advance(dt) 手动推进，不靠真实帧；
#   - 不留 Tween，关面板就是零计算。
# 钱箱数字用 RollingNumberLabel 显示，但滚动由这里驱动（set_value_instant），
# 不走它自己的 Tween，否则手动推进时滚不完、演完的数字对不上真值。
#
# 押价：open_haggle() 把这场的表停住，给当前这位顾客套金圈、弹按钮，
#       点了发 haggle_decided(uid, true)，2 秒到点没点发 (uid, false)。
# 包圆：show_caravan_offer() 弹卡，答完之前不放新客人进来。
class_name EconomyShopOpenScene
extends Control

## 开张中、没被暂停时每 2 秒要下一位客人
signal slot_needed()
## 没掌柜时玩家点了客人头顶的气泡（界面去 serve 这一件）
signal serve_requested(_index: int, _goods_uid: String)
## 掌柜在岗：顾客走到柜台前，界面去 serve 这一件
signal sale_started(_index: int, _goods_uid: String)
## 金币落进钱箱（界面拿它刷钱箱卡）
signal sale_played(_index: int, _unit_price: int)
## 收场（今天卖完了 / 30 秒到）
signal show_finished()
## 押价窗里点了押（true），或到点没点（false）
signal haggle_decided(_goods_uid: String, _pressed: bool)
## 包圆卡接了 / 不接
signal caravan_decided(_accept: bool)

# 铺面区尺寸（块 2b 按这个摆）
const AREA_SIZE: Vector2 = Vector2(600.0, 360.0)

# 同屏顾客上限（红线 6；实际 1~2 位）
const MAX_CUSTOMERS: int = 6
# 对象池大小：顾客 / 货图标 / 金币 / 飘字
const POOL_GOODS: int = 6
const POOL_COINS: int = 12
const POOL_FLOATS: int = 4

# 节奏（秒）
const CUSTOMER_STAY: float = 1.5      # 凑数客站 1.5 秒
const WALK_SPEED: float = 340.0

const GOODS_FLY: float = 0.35         # 货图标飞过去
const COIN_FLY: float = 0.26          # 金币飞进钱箱
const COIN_STAGGER: float = 0.06
const COIN_COUNT: int = 3
const CHEST_OPEN_TIME: float = 0.28   # 钱箱开着的那一下
const ROLL_TIME: float = 0.4          # 数字滚一笔
const RESULT_TIME: float = 2.4        # 绿字 / 灰字留多久
const FLOAT_TIME: float = 0.9         # 飘字留多久

# 开张（第十五轮）
const OPEN_SLOT_INTERVAL: float = 2.0   # 每 2 秒放 1 位
const OPEN_SLOTS_PER_DAY: int = 15
const OPEN_DAY_SECONDS: float = 30.0    # 15 位 × 2 秒
const OPEN_WALK_IN: float = 0.45        # 顾客走进来
const SELF_WAIT: float = 4.0            # 没掌柜：等玩家点气泡 4 秒
const ANSWER_WAIT: float = 4.0          # 等界面结算（防卡死）
const LEAVE_TIME: float = 0.45          # 从柜台走开
const FILLER_BUBBLE_TIME: float = 0.8   # 凑数客站着看气泡 0.8 秒
const FILLER_TAIL_TIME: float = 0.7     # 换成表情后再停 0.7 秒
const HEAD_SHAKE_TIME: float = 0.4      # 摇头 2 下
const BUBBLE_SHAKE_TIME: float = 0.3    # 嫌贵：气泡抖 0.3 秒

# 货架 / 掌柜 / 飘图标
const SHELF_SIZE: Vector2 = Vector2(96.0, 112.0)
const SHELF_X: Array = [110.0, 206.0, 302.0]   # 与 tscn 里三组货架一致
const SHELF_Y: float = 60.0
const SHELF_REVEAL: float = 0.3        # 新一组从下往上露出 0.3 秒
const CLERK_X: float = 400.0           # 柜台后的掌柜
const CLERK_FADE: float = 0.3          # 淡入 0.3 秒
const FLASH_GOODS_TIME: float = 0.6    # 货架上飘该货图标 0.6 秒
const POOL_FLASH: int = 3

# 顾客素材（第十五轮 shop_v2）：单帧 48×64，走路 8 帧、站定 4 帧，2× 最近邻
const FRAME_SIZE: Vector2 = Vector2(48.0, 64.0)
const CUSTOMER_DRAW_SIZE: Vector2 = Vector2(96.0, 128.0)
const FRAME_WALK: int = 8
const FRAME_IDLE: int = 4
const CUST_TYPES: Array = ["farmer", "apothecary", "guard", "captain", "exotic"]
const CUSTOMER_WALK: Array = [
    preload("res://resource/icon/economy/shop_v2/cust_farmer_walk.png"),
    preload("res://resource/icon/economy/shop_v2/cust_apothecary_walk.png"),
    preload("res://resource/icon/economy/shop_v2/cust_guard_walk.png"),
    preload("res://resource/icon/economy/shop_v2/cust_captain_walk.png"),
    preload("res://resource/icon/economy/shop_v2/cust_exotic_walk.png"),
]
const CUSTOMER_IDLE: Array = [
    preload("res://resource/icon/economy/shop_v2/cust_farmer_idle.png"),
    preload("res://resource/icon/economy/shop_v2/cust_apothecary_idle.png"),
    preload("res://resource/icon/economy/shop_v2/cust_guard_idle.png"),
    preload("res://resource/icon/economy/shop_v2/cust_captain_idle.png"),
    preload("res://resource/icon/economy/shop_v2/cust_exotic_idle.png"),
]
const TEX_RING: Texture2D = preload("res://resource/icon/economy/shop/deposit_ring.png")
const TEX_COIN: Texture2D = preload("res://resource/icon/smallIcon/money_icon_16.png")
const TEX_BUBBLE: Texture2D = preload("res://resource/icon/economy/shop_v2/bubble.png")
const TEX_CONFUSED: Texture2D = preload("res://resource/icon/economy/shop_v2/emote_confused.png")
const TEX_ANGRY: Texture2D = preload("res://resource/icon/economy/shop_v2/emote_angry.png")

# 气泡 / 表情：16×16 放大 4 倍（64×64），在头顶上方
const BUBBLE_SIZE: Vector2 = Vector2(64.0, 64.0)
const BUBBLE_POS: Vector2 = Vector2(16.0, -58.0)
const BUBBLE_ICON_SIZE: Vector2 = Vector2(28.0, 28.0)
const BUBBLE_ICON_POS: Vector2 = Vector2(18.0, 8.0)

# 摆位（舞台坐标，600×360 去掉 6 像素边框后的 588×348 里）
const LANE_Y: float = 135.0           # 顾客 Control 的 y：脚落在 256（柜台前沿 290 之上）
const LANE_X: Array = [100.0, 200.0, 310.0]  # 守店三条车道的中心 x
const LANE_COUNT: int = 3
const SPAWN_X: float = -70.0
const DROP_POS: Vector2 = Vector2(448.0, 300.0)    # 货落在柜台上
const CHEST_MOUTH: Vector2 = Vector2(516.0, 282.0) # 钱箱口
const GOODS_SIZE: Vector2 = Vector2(44.0, 44.0)
const COIN_SIZE: Vector2 = Vector2(32.0, 36.0)

enum { PHASE_IDLE, PHASE_RUNNING, PHASE_HAGGLE, PHASE_DONE }
# 顾客在店里走到哪一步
enum { CUST_IN, CUST_CLICK, CUST_ANSWER, CUST_FILLER, CUST_SOLD, CUST_SHAKE, CUST_LEAVE }

@onready var stage_node: Control = $Stage
@onready var props_node: Control = $Stage/Props
@onready var fx_node: Control = $Stage/Fx
@onready var chest_closed_node: TextureRect = $Stage/Chest/Closed
@onready var chest_open_node: TextureRect = $Stage/Chest/Open
@onready var chest_plate_node: Panel = $Stage/Chest/Plate
@onready var cash_number_node: RollingNumberLabel = $Stage/Chest/Plate/Number
@onready var keep_hud_node: Control = $Stage/KeepHud
@onready var keep_day_node: Label = $Stage/KeepHud/Day
@onready var keep_fill_node: ColorRect = $Stage/KeepHud/Bar/Fill
@onready var result_label_node: Label = $Stage/ResultLabel
@onready var caravan_card_node: PanelContainer = $Stage/CaravanCard
@onready var caravan_text_node: Label = $Stage/CaravanCard/VBox/Text
@onready var caravan_detail_node: Label = $Stage/CaravanCard/VBox/Detail
@onready var caravan_accept_node: Button = $Stage/CaravanCard/VBox/Buttons/Accept
@onready var caravan_reject_node: Button = $Stage/CaravanCard/VBox/Buttons/Reject
@onready var haggle_card_node: PanelContainer = $Stage/HaggleCard
@onready var haggle_button_node: Button = $Stage/HaggleCard/VBox/Button
@onready var haggle_count_node: Label = $Stage/HaggleCard/VBox/Count

# 这一场
var _phase: int = PHASE_IDLE
var _manual: bool = false             # 第一次 advance() 之后改由调用方推进

# 开张
var _open: bool = false
var _open_time: float = 0.0           # 今天已经过去的秒（暂停时不涨）
var _slot_timer: float = 0.0          # 离下一位还有几秒
var _slot_next: int = 0               # 下一位的编号（sale_started / serve_requested 用它）
var _pending_slots: Array = []        # 车道满了、还没进门的位次
var _paused: bool = false             # 押价窗 / 包圆卡开着时停表
var _self_sell: bool = false          # 没掌柜：气泡可点

# 钱箱数字：显示值跟着后端真值走，每落一笔由界面调 cash_delta()
var _cash_true: int = 0
var _cash_target: int = 0
var _cash_display: float = 0.0
var _roll_time: float = 0.0
var _roll_from: float = 0.0
var _roll_to: float = 0.0
var _chest_open_time: float = 0.0
var _result_time: float = 0.0

# 押价窗
var _haggle_open: bool = false
var _haggle_left: float = 0.0
var _haggle_total: float = 2.0
var _haggle_uid: String = ""
var _haggle_customer: int = -1
var _haggle_pressed: bool = false

# 包圆卡
var _caravan_pending: bool = false
var _caravan_answer: bool = false

# 货架 / 掌柜 / 飘图标
var _shelf_nodes: Array = []
var _shelf_imgs: Array = []
var _shelf_anim: Array = [0.0, 0.0, 0.0]
var _shelf_level: int = 0
var _clerk_root: Control = null
var _clerk_img: TextureRect = null
var _clerk_level: int = 0
var _clerk_fade: float = 0.0
var _clerk_time: float = 0.0
var _flash_nodes: Array = []
var _flash_state: Array = []

# 对象池（_ready 建好，之后只复用）
var _customers: Array = []
var _customer_sprite: Array = []
var _customer_ring: Array = []
var _customer_state: Array = []
var _goods_nodes: Array = []
var _goods_state: Array = []
var _coin_nodes: Array = []
var _coin_state: Array = []
var _float_nodes: Array = []
var _float_state: Array = []
var _frames: Array = []               # [顾客类型][走路帧] → AtlasTexture
var _frames_idle: Array = []          # [顾客类型][站定帧] → AtlasTexture
var _bubbles: Array = []              # 每位顾客头顶的气泡（显示想要的货）
var _bubble_icons: Array = []
var _emotes: Array = []               # 困惑 / 生气表情
var _cover_cache: Dictionary = {}     # 货 uid → 图标贴图


func _ready() -> void:
    _build_static_look()
    _build_frames()
    _build_pools()
    _build_shelf_clerk()
    _hide_all()
    _phase = PHASE_IDLE
    set_process(false)


# ------------------------------------------------------------------ 外观

func _build_static_look() -> void:
    # 边框用游戏自带的石板底，铺面内容往里缩 6 像素，边框就是这道深色线
    var _frame: Panel = $Frame
    _frame.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(0.0))
    chest_plate_node.add_theme_stylebox_override("panel", EconomyUiKit.paper_style())
    caravan_card_node.add_theme_stylebox_override("panel", EconomyUiKit.paper_style())
    haggle_card_node.add_theme_stylebox_override("panel", EconomyUiKit.paper_style())
    for _button: Button in [caravan_accept_node, caravan_reject_node, haggle_button_node]:
        EconomyUiKit.apply_button_style(_button)
    caravan_card_node.visible = false
    haggle_card_node.visible = false
    result_label_node.visible = false
    chest_open_node.visible = false


# 五种顾客各切走路 8 帧、站定 4 帧，_ready 里一次性切好，
# 演出中只换贴图，不新建 AtlasTexture
func _build_frames() -> void:
    for _tex: Texture2D in CUSTOMER_WALK:
        _frames.append(_slice(_tex, FRAME_WALK))
    for _tex: Texture2D in CUSTOMER_IDLE:
        _frames_idle.append(_slice(_tex, FRAME_IDLE))


func _slice(_tex: Texture2D, _count: int) -> Array:
    var _row: Array = []
    for _f: int in range(_count):
        var _atlas: AtlasTexture = AtlasTexture.new()
        _atlas.atlas = _tex
        _atlas.region = Rect2(_f * FRAME_SIZE.x, 0.0, FRAME_SIZE.x, FRAME_SIZE.y)
        _row.append(_atlas)
    return _row


# ------------------------------------------------------------------ 对象池

func _build_pools() -> void:
    for _i: int in range(MAX_CUSTOMERS):
        var _root: Control = Control.new()
        _root.name = "Customer%d" % _i
        _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _root.size = CUSTOMER_DRAW_SIZE
        _root.position = Vector2(SPAWN_X, LANE_Y)
        var _sprite: TextureRect = TextureRect.new()
        _sprite.name = "Sprite"
        _sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _sprite.stretch_mode = TextureRect.STRETCH_SCALE
        _sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _sprite.size = CUSTOMER_DRAW_SIZE
        _root.add_child(_sprite)
        var _ring: TextureRect = TextureRect.new()
        _ring.name = "Ring"
        _ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _ring.stretch_mode = TextureRect.STRETCH_SCALE
        _ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _ring.texture = TEX_RING
        # 金圈套在头上：比身体略高一点
        _ring.position = Vector2(0.0, -52.0)
        _ring.size = Vector2(64.0, 64.0)
        _root.add_child(_ring)
        # 气泡：底图 + 里面一个货图标（真客人 / 凑数客都靠它显示想要的货）
        var _bubble: Control = Control.new()
        _bubble.name = "Bubble"
        _bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _bubble.size = BUBBLE_SIZE
        _bubble.position = BUBBLE_POS
        _bubble.visible = false
        var _bubble_bg: TextureRect = TextureRect.new()
        _bubble_bg.name = "Bg"
        _bubble_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _bubble_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _bubble_bg.stretch_mode = TextureRect.STRETCH_SCALE
        _bubble_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _bubble_bg.texture = TEX_BUBBLE
        _bubble_bg.size = BUBBLE_SIZE
        _bubble.add_child(_bubble_bg)
        var _bubble_icon: TextureRect = TextureRect.new()
        _bubble_icon.name = "Icon"
        _bubble_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _bubble_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _bubble_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        _bubble_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _bubble_icon.size = BUBBLE_ICON_SIZE
        _bubble_icon.position = BUBBLE_ICON_POS
        _bubble.add_child(_bubble_icon)
        _root.add_child(_bubble)
        _bubble.gui_input.connect(_on_bubble_input.bind(_i))
        # 表情：和气泡同一个位置，二选一显示
        var _emote: TextureRect = TextureRect.new()
        _emote.name = "Emote"
        _emote.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _emote.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _emote.stretch_mode = TextureRect.STRETCH_SCALE
        _emote.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _emote.texture = TEX_CONFUSED
        _emote.size = BUBBLE_SIZE
        _emote.position = BUBBLE_POS
        _emote.visible = false
        _root.add_child(_emote)
        props_node.add_child(_root)
        _customers.append(_root)
        _customer_sprite.append(_sprite)
        _customer_ring.append(_ring)
        _bubbles.append(_bubble)
        _bubble_icons.append(_bubble_icon)
        _emotes.append(_emote)
        _customer_state.append(_new_customer_state())

    for _i: int in range(POOL_GOODS):
        var _goods: TextureRect = TextureRect.new()
        _goods.name = "Goods%d" % _i
        _goods.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _goods.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _goods.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        _goods.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _goods.size = GOODS_SIZE
        fx_node.add_child(_goods)
        _goods_nodes.append(_goods)
        _goods_state.append({"active": false, "t": 0.0, "from": Vector2.ZERO, "to": Vector2.ZERO})

    for _i: int in range(POOL_COINS):
        var _coin: TextureRect = TextureRect.new()
        _coin.name = "Coin%d" % _i
        _coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _coin.stretch_mode = TextureRect.STRETCH_SCALE
        _coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _coin.texture = TEX_COIN
        _coin.size = COIN_SIZE
        fx_node.add_child(_coin)
        _coin_nodes.append(_coin)
        _coin_state.append({"active": false, "t": 0.0, "delay": 0.0, "from": Vector2.ZERO, "to": Vector2.ZERO})

    for _i: int in range(POOL_FLOATS):
        var _float: Label = Label.new()
        _float.name = "Float%d" % _i
        _float.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _float.add_theme_font_size_override("font_size", 18)
        _float.add_theme_constant_override("outline_size", 6)
        _float.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.04, 1.0))
        _float.size = Vector2(160.0, 24.0)
        _float.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        fx_node.add_child(_float)
        _float_nodes.append(_float)
        _float_state.append({"active": false, "t": 0.0, "y0": 0.0})

    # 按钮：连一次就够，节点不会重建
    haggle_button_node.pressed.connect(_on_haggle_pressed)
    caravan_accept_node.pressed.connect(_on_caravan_accept)
    caravan_reject_node.pressed.connect(_on_caravan_reject)


func _new_customer_state() -> Dictionary:
    return {
        "active": false,
        "life": 0.0,
        "x": SPAWN_X,
        "index": -1,
        "uid": "",
        "price": 0,
        "tex": 0,
        "lane": 0,
        "stage": CUST_IN,
        "wait_t": 0.0,
        "kind": 0,        # 0 真成交、1 没货、2 嫌贵
        "emote_on": false,
        "shake_t": 0.0,
        "walk_from": 0.0,
        "coins_at": 0.0,
        "paid_at": 0.0,
        "leave_at": 0.0,
        "coins_out": false,
        "paid": false,
    }


# ------------------------------------------------------------------ 对外接口

## 开张。_cash_true 是开张那一刻钱箱真值；开场立刻要第一位客人。
func start_open(_cash_true: int) -> void:
    _hide_all()
    _open = true
    _open_time = 0.0
    _slot_timer = 0.0
    _slot_next = 0
    _pending_slots.clear()
    _paused = false
    _self_sell = false
    _haggle_open = false
    _caravan_pending = false
    _haggle_uid = ""
    _haggle_customer = -1
    _chest_open_time = 0.0
    _result_time = 0.0
    haggle_card_node.visible = false
    caravan_card_node.visible = false
    result_label_node.visible = false
    self._cash_true = _cash_true
    _cash_target = _cash_true
    _set_cash_instant(_cash_true)
    _phase = PHASE_RUNNING
    keep_hud_node.visible = true
    _refresh_open_hud()
    set_process(true)
    _emit_slot()


## 界面把下一位客人推过来：
##   {"kind": "real", "goods_uid", "unit_price"} / {"kind": "none"|"price", "goods_uid"}
##   {"kind": "done"} 表示账本卖空了，当场收场
func push_slot(_slot: Dictionary) -> void:
    if not _open:
        return
    var _kind: String = str(_slot.get("kind", "done"))
    if _kind == "done":
        _finish_open()
        return
    var _one: Dictionary = {
        "index": _slot_next,
        "kind": 0 if _kind == "real" else (2 if _kind == "price" else 1),
        "goods_uid": str(_slot.get("goods_uid", "")),
        "unit_price": int(_slot.get("unit_price", 0)),
    }
    _slot_next += 1
    _pending_slots.append(_one)
    _spawn_pending()
    if _open and not _paused:
        set_process(true)


## 打烊 / 关面板：当场收场，客人全部收掉（不发 show_finished）
func stop_open() -> void:
    _close_open()


func is_open() -> bool:
    return _open


## 押价窗 / 包圆卡开着时停表，也不再放新客人
func set_paused(_paused_now: bool) -> void:
    _paused = _paused_now
    if _open:
        set_process(true)


## 押价窗 / 包圆卡开着时为真（界面探针用）
func is_paused() -> bool:
    return _paused


## 没掌柜或掌柜停工：客人到柜台后点气泡才卖
func set_self_sell(_self: bool) -> void:
    _self_sell = _self


## 结算成功：货飞出去、金币飞进钱箱，落箱发 sale_played
func confirm_sale(_index: int, _unit_price: int) -> void:
    var _slot: int = _find_customer_by_index(_index)
    if _slot < 0:
        return
    var _state: Dictionary = _customer_state[_slot]
    var _now: int = int(_state.stage)
    if _now != CUST_CLICK and _now != CUST_ANSWER:
        return
    _state.price = _unit_price
    _state.stage = CUST_SOLD
    _state.wait_t = 0.0
    _state.coins_out = false
    _state.paid = false
    _set_bubble_clickable(_slot, false)
    _launch_goods(_state)
    var _life: float = float(_state.life)
    _state.coins_at = _life + GOODS_FLY
    _state.paid_at = _life + GOODS_FLY + COIN_FLY + COIN_STAGGER * float(COIN_COUNT - 1)
    _state.leave_at = float(_state.paid_at) + 0.2
    if _open and not _paused:
        set_process(true)


## 结算失败：客人摇头走开
func reject_sale(_index: int) -> void:
    var _slot: int = _find_customer_by_index(_index)
    if _slot < 0:
        return
    _leave_angry(_slot, true)


func is_playing() -> bool:
    return _open


## 押价窗现在开着吗（界面探针用）
func is_haggle_open() -> bool:
    return _haggle_open


## 包圆卡现在开着吗（界面探针用）
func is_caravan_open() -> bool:
    return _caravan_pending


## 铺面钱箱现在显示的数（界面同步 / 探针用）
func get_cash_shown() -> int:
    return int(round(_cash_display))


## 铺面钱箱正在滚向的数（= 真值 − 还没演的金额；探针用）
func get_cash_target() -> int:
    return _cash_target


## 铺面记着的钱箱真值（界面天亮后同步用）
func get_cash_true() -> int:
    return _cash_true


## 弹包圆卡：答完之前不放第一位顾客进来
func show_caravan_offer(_offer: Dictionary, _goods_names: Dictionary) -> void:
    if not bool(_offer.get("available", false)):
        return
    var _count: int = 0
    var _detail: String = ""
    var _goods: Array = _offer.get("goods", [])
    for _one in _goods:
        if not (_one is Dictionary):
            continue
        var _uid: String = str((_one as Dictionary).get("goods_uid", ""))
        var _piece: int = int((_one as Dictionary).get("count", 0))
        _count += _piece
        var _name: String = str(_goods_names.get(_uid, ""))
        if _name == "":
            _name = "货"
        if _detail != "":
            _detail += "、"
        _detail += "%s %d 件" % [_name, _piece]
    var _profit: int = int(_offer.get("total_profit", 0))
    caravan_text_node.text = "商人包圆：多卖 %d 件，+%s 德里，这场不再出贵客" % [
        _count, RollingNumberLabel.format_amount(_profit)
    ]
    caravan_detail_node.text = _detail
    caravan_detail_node.visible = _detail != ""
    _caravan_pending = true
    _caravan_answer = false
    caravan_card_node.visible = true
    if is_playing():
        set_process(true)


## 押价窗：演出暂停，顾客站着等，2 秒倒计时
func open_haggle(_view: Dictionary, _goods_name: String, _seconds: float = 2.0) -> void:
    if not is_playing():
        return
    var _chance: float = float(_view.get("chance", 0.5))
    var _percent: int = int(round(_chance * 100.0))
    var _name: String = _goods_name if _goods_name != "" else "这件货"
    haggle_button_node.text = "押价 %d%% · %s" % [_percent, _name]
    haggle_button_node.disabled = not bool(_view.get("available", true))
    _haggle_total = maxf(_seconds, 0.1)
    _haggle_left = _haggle_total
    _haggle_pressed = false
    _haggle_uid = _current_sale_uid()
    _haggle_open = true
    _phase = PHASE_HAGGLE
    _haggle_customer = _latest_customer()
    if _haggle_customer >= 0:
        # 押价：头上套金圈，人不动（新素材只有正面一种朝向，没有贵客图）
        _customer_ring[_haggle_customer].visible = true
    _refresh_haggle_count()
    haggle_card_node.visible = true
    set_process(true)


# ------------------------------------------------------------------ 铺面档位

func set_shelf_level(_level: int) -> void:
    var _want: int = clampi(_level + 1, 1, 3)
    _shelf_level = clampi(_level, 0, 2)
    for _i: int in range(_shelf_nodes.size()):
        var _node: Control = _shelf_nodes[_i]
        var _img: TextureRect = _shelf_imgs[_i]
        if _i < _want:
            if not _node.visible:
                _node.visible = true
                _img.position = Vector2(0.0, SHELF_SIZE.y)
                _shelf_anim[_i] = SHELF_REVEAL
        else:
            _node.visible = false
            _img.position = Vector2.ZERO
            _shelf_anim[_i] = 0.0
    _wake_decor()


func get_shelf_level() -> int:
    return _shelf_level


## 掌柜档位：0 不显示；≥1 柜台后（x = 400）淡入 0.3 秒
func set_clerk_level(_level: int) -> void:
    _clerk_level = _level
    if _clerk_root == null:
        return
    if _level <= 0:
        _clerk_root.visible = false
        _clerk_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
        _clerk_fade = 0.0
        return
    if not _clerk_root.visible:
        _clerk_root.visible = true
        _clerk_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
        _clerk_fade = CLERK_FADE
        _wake_decor()


func get_clerk_level() -> int:
    return _clerk_level


## 货架上飘一下这个货的图标（0.6 秒）
func flash_goods(_uid: String) -> void:
    var _tex: Texture2D = _goods_texture(_uid)
    if _tex == null:
        return
    for _i: int in range(_flash_state.size()):
        var _fs: Dictionary = _flash_state[_i]
        if bool(_fs.active):
            continue
        var _node: TextureRect = _flash_nodes[_i]
        var _shelf: int = clampi(_shelf_level, 0, 2)
        var _x: float = float(SHELF_X[_shelf]) + 34.0
        var _y: float = SHELF_Y + 40.0
        _node.texture = _tex
        _node.position = Vector2(_x, _y)
        _node.modulate = Color(1.0, 1.0, 1.0, 1.0)
        _node.visible = true
        _fs.active = true
        _fs.t = 0.0
        _fs.y0 = _y
        _wake_decor()
        return


## 钱箱开合一下（0.28 秒）
func pulse_chest() -> void:
    _chest_open_time = CHEST_OPEN_TIME
    _wake_decor()


func is_chest_open() -> bool:
    return _chest_open_time > 0.0


# ------------------------------------------------------------------ 货架 / 掌柜 / 飘图标

func _build_shelf_clerk() -> void:
    _shelf_nodes = [$Stage/Shelf1, $Stage/Shelf2, $Stage/Shelf3]
    for _i: int in range(_shelf_nodes.size()):
        _shelf_imgs.append((_shelf_nodes[_i] as Control).get_node("Img"))
    set_shelf_level(0)

    # 掌柜：柜台后站着，用 cust_apothecary_idle 的站定帧，不调色、不自画
    var _root: Control = Control.new()
    _root.name = "Clerk"
    _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.size = CUSTOMER_DRAW_SIZE
    _root.position = Vector2(CLERK_X, LANE_Y)
    _root.visible = false
    var _img: TextureRect = TextureRect.new()
    _img.name = "Img"
    _img.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _img.stretch_mode = TextureRect.STRETCH_SCALE
    _img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _img.size = CUSTOMER_DRAW_SIZE
    _img.texture = _frames_idle[1][0]
    _root.add_child(_img)
    props_node.add_child(_root)
    _clerk_root = _root
    _clerk_img = _img

    for _i: int in range(POOL_FLASH):
        var _f: TextureRect = TextureRect.new()
        _f.name = "Flash%d" % _i
        _f.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        _f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _f.size = Vector2(32.0, 32.0)
        _f.visible = false
        fx_node.add_child(_f)
        _flash_nodes.append(_f)
        _flash_state.append({"active": false, "t": 0.0, "y0": 0.0})


func _tick_shelf(_dt: float) -> void:
    for _i: int in range(_shelf_anim.size()):
        if float(_shelf_anim[_i]) <= 0.0:
            continue
        _shelf_anim[_i] = maxf(float(_shelf_anim[_i]) - _dt, 0.0)
        var _k: float = 1.0 - float(_shelf_anim[_i]) / SHELF_REVEAL
        (_shelf_imgs[_i] as TextureRect).position = Vector2(0.0, SHELF_SIZE.y * (1.0 - _k))


func _tick_clerk(_dt: float) -> void:
    if _clerk_root == null or not _clerk_root.visible:
        return
    if _clerk_fade > 0.0:
        _clerk_fade = maxf(_clerk_fade - _dt, 0.0)
        _clerk_root.modulate = Color(1.0, 1.0, 1.0, 1.0 - _clerk_fade / CLERK_FADE)
    _clerk_time += _dt
    _clerk_img.texture = _frames_idle[1][int(_clerk_time * 3.0) % FRAME_IDLE]


func _tick_flash(_dt: float) -> void:
    for _i: int in range(_flash_state.size()):
        var _fs: Dictionary = _flash_state[_i]
        if not bool(_fs.active):
            continue
        _fs.t = float(_fs.t) + _dt
        var _k: float = clampf(float(_fs.t) / FLASH_GOODS_TIME, 0.0, 1.0)
        var _node: TextureRect = _flash_nodes[_i]
        _node.position.y = float(_fs.y0) - 34.0 * _k
        _node.modulate = Color(1.0, 1.0, 1.0, 1.0 - maxf(_k - 0.6, 0.0) / 0.4)
        if _k >= 1.0:
            _fs.active = false
            _node.visible = false


# ------------------------------------------------------------------ 开张内部

## 每 2 秒要下一位
func _emit_slot() -> void:
    if not _open:
        return
    _slot_timer = OPEN_SLOT_INTERVAL
    slot_needed.emit()


func _tick_open(_dt: float) -> void:
    if _caravan_pending:
        # 包圆卡没答之前不放第一位顾客进来
        return
    _open_time = minf(_open_time + _dt, OPEN_DAY_SECONDS)
    _refresh_open_hud()
    if _open_time >= OPEN_DAY_SECONDS:
        # 30 秒到：当场打烊，剩下的留给掌柜
        _finish_open()
        return
    if _slot_timer > 0.0:
        _slot_timer -= _dt
        if _slot_timer <= 0.0:
            _emit_slot()


func _refresh_open_hud() -> void:
    keep_day_node.text = "开张中"
    var _w: float = 120.0 * clampf(_open_time / OPEN_DAY_SECONDS, 0.0, 1.0)
    keep_fill_node.size = Vector2(_w, 6.0)


## 收场：客人全收、数字落真值、关表；不发信号（发信号的是 _finish_open）
func _close_open() -> void:
    _open = false
    _paused = false
    _pending_slots.clear()
    _haggle_open = false
    _caravan_pending = false
    _haggle_customer = -1
    _haggle_uid = ""
    _hide_all()
    _set_cash_instant(_cash_true)
    keep_hud_node.visible = false
    _phase = PHASE_DONE
    set_process(false)


func _finish_open() -> void:
    if not _open:
        return
    _close_open()
    show_finished.emit()


## 车道 / 顾客池有空就把排队的位次放进来
func _spawn_pending() -> void:
    while not _pending_slots.is_empty():
        if not _spawn_slot(_pending_slots[0]):
            return
        _pending_slots.pop_front()


func _spawn_slot(_one: Dictionary) -> bool:
    var _lane: int = _free_lane()
    if _lane < 0:
        return false
    var _cs: int = _free_customer_slot()
    if _cs < 0:
        return false
    var _state: Dictionary = _customer_state[_cs]
    var _index: int = int(_one.get("index", -1))
    _state.active = true
    _state.life = 0.0
    _state.x = SPAWN_X
    _state.index = _index
    _state.uid = str(_one.get("goods_uid", ""))
    _state.price = int(_one.get("unit_price", 0))
    _state.tex = (_index * 7 + int(_index / 3.0)) % CUST_TYPES.size()
    _state.lane = _lane
    _state.stage = CUST_IN
    _state.wait_t = 0.0
    _state.kind = int(_one.get("kind", 0))
    _state.emote_on = false
    _state.shake_t = 0.0
    _state.walk_from = 0.0
    _state.coins_at = 0.0
    _state.paid_at = 0.0
    _state.leave_at = 0.0
    _state.coins_out = false
    _state.paid = false
    _customers[_cs].visible = true
    _customers[_cs].modulate = Color(1.0, 1.0, 1.0, 1.0)
    _customers[_cs].position = Vector2(SPAWN_X, LANE_Y)
    _customer_ring[_cs].visible = false
    _bubbles[_cs].visible = false
    _bubbles[_cs].position = BUBBLE_POS
    _set_bubble_clickable(_cs, false)
    _emotes[_cs].visible = false
    _emotes[_cs].position = BUBBLE_POS
    _set_customer_frame(_cs, 0)
    return true


func _find_customer_by_index(_index: int) -> int:
    for _i: int in range(_customer_state.size()):
        var _state: Dictionary = _customer_state[_i]
        if not bool(_state.active):
            continue
        if int(_state.index) == _index:
            return _i
    return -1


## 走到柜台前：气泡亮出来；真客人按有没有掌柜分成「等点」和「等结算」
func _arrive(_slot: int) -> void:
    var _state: Dictionary = _customer_state[_slot]
    _state.x = float(LANE_X[int(_state.lane)]) - CUSTOMER_DRAW_SIZE.x * 0.5
    _show_bubble(_slot, str(_state.uid))
    if int(_state.kind) != 0:
        _state.stage = CUST_FILLER
        return
    if _self_sell:
        # 没掌柜：气泡可点，等玩家点
        _state.stage = CUST_CLICK
        _state.wait_t = 0.0
        _set_bubble_clickable(_slot, true)
        return
    _state.stage = CUST_ANSWER
    _state.wait_t = 0.0
    sale_started.emit(int(_state.index), str(_state.uid))


## 气泡那一块开/关点击。只在「等玩家点」的这 4 秒里可点，平时照样穿透。
func _set_bubble_clickable(_slot: int, _on: bool) -> void:
    var _bubble: Control = _bubbles[_slot]
    _bubble.mouse_filter = Control.MOUSE_FILTER_STOP if _on else Control.MOUSE_FILTER_IGNORE
    _bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _on else Control.CURSOR_ARROW


func _on_bubble_input(_event: InputEvent, _slot: int) -> void:
    if not (_event is InputEventMouseButton):
        return
    var _mb: InputEventMouseButton = _event as InputEventMouseButton
    if not _mb.pressed or _mb.button_index != MOUSE_BUTTON_LEFT:
        return
    # 只有最早到柜台的那位能点：账本第一件就是他的货，点后面的人会卖错件
    if not _is_earliest_waiting(_slot):
        return
    _click_bubble(_slot)


## 是不是最早到柜台、正在等点的那位
func _is_earliest_waiting(_slot: int) -> bool:
    var _best: int = -1
    for _i in range(_customer_state.size()):
        var _state: Dictionary = _customer_state[_i]
        if int(_state.stage) != CUST_CLICK:
            continue
        if _best < 0 or int(_state.index) < int(_customer_state[_best].index):
            _best = _i
    return _best == _slot


func _click_bubble(_slot: int) -> void:
    if not _open or not _self_sell:
        return
    var _state: Dictionary = _customer_state[_slot]
    if not bool(_state.active) or int(_state.stage) != CUST_CLICK:
        return
    _state.stage = CUST_ANSWER
    _state.wait_t = 0.0
    _set_bubble_clickable(_slot, false)
    serve_requested.emit(int(_state.index), str(_state.uid))


## 客人摇头走开（没点 / 结算失败）
func _leave_angry(_slot: int, _shake: bool) -> void:
    var _state: Dictionary = _customer_state[_slot]
    _set_bubble_clickable(_slot, false)
    _bubbles[_slot].visible = false
    _state.shake_t = 0.0
    _state.emote_on = _shake
    if _shake:
        _emotes[_slot].texture = TEX_CONFUSED
        _emotes[_slot].position = BUBBLE_POS
        _emotes[_slot].visible = true
        _state.stage = CUST_SHAKE
        return
    _emotes[_slot].visible = false
    _state.stage = CUST_LEAVE
    _state.walk_from = float(_state.life)


func _tick_customers_open(_dt: float) -> void:
    _spawn_pending()
    for _i: int in range(_customers.size()):
        var _state: Dictionary = _customer_state[_i]
        if not bool(_state.active):
            continue
        _state.life = float(_state.life) + _dt
        var _life: float = float(_state.life)
        var _stop_x: float = float(LANE_X[int(_state.lane)]) - CUSTOMER_DRAW_SIZE.x * 0.5
        var _stage: int = int(_state.stage)
        var _x: float = _stop_x
        var _gone: bool = false

        if _stage == CUST_IN:
            if _life < OPEN_WALK_IN:
                _x = lerpf(SPAWN_X, _stop_x, _life / OPEN_WALK_IN)
                _set_customer_frame(_i, int(_life * 10.0) % FRAME_WALK)
            else:
                _set_customer_idle(_i, 0)
                _arrive(_i)
        elif _stage == CUST_CLICK:
            _set_customer_idle(_i, int(_life * 4.0) % FRAME_IDLE)
            _state.wait_t = float(_state.wait_t) + _dt
            if float(_state.wait_t) >= SELF_WAIT:
                # 4 秒没点：摇头走开
                _leave_angry(_i, true)
        elif _stage == CUST_ANSWER:
            _set_customer_idle(_i, int(_life * 4.0) % FRAME_IDLE)
            _state.wait_t = float(_state.wait_t) + _dt
            if float(_state.wait_t) >= ANSWER_WAIT:
                _leave_angry(_i, true)
        elif _stage == CUST_FILLER:
            var _stand: float = _life - OPEN_WALK_IN
            if _stand < CUSTOMER_STAY:
                _set_customer_idle(_i, int(_stand * 4.0) % FRAME_IDLE)
            else:
                _x = _stop_x + (_stand - CUSTOMER_STAY) * WALK_SPEED
                _set_customer_frame(_i, int(_life * 10.0) % FRAME_WALK)
                var _fade: float = clampf((_stand - CUSTOMER_STAY) / 0.2, 0.0, 1.0)
                _customers[_i].modulate = Color(1.0, 1.0, 1.0, 1.0 - _fade)
            if not bool(_state.emote_on) and _stand >= FILLER_BUBBLE_TIME:
                _state.emote_on = true
                _state.shake_t = 0.0
                _show_emote(_i, int(_state.kind))
            if bool(_state.emote_on):
                _state.shake_t = float(_state.shake_t) + _dt
            if _stand >= CUSTOMER_STAY + 0.25:
                _reset_customer(_i)
                _gone = true
        elif _stage == CUST_SOLD:
            _set_customer_idle(_i, int(_life * 4.0) % FRAME_IDLE)
            if not bool(_state.coins_out) and _life >= float(_state.coins_at):
                _state.coins_out = true
                _launch_coins()
            if not bool(_state.paid) and _life >= float(_state.paid_at):
                _state.paid = true
                sale_played.emit(int(_state.index), int(_state.price))
            if _life >= float(_state.leave_at):
                _state.stage = CUST_LEAVE
                _state.walk_from = _life
        elif _stage == CUST_SHAKE:
            _set_customer_idle(_i, int(_life * 4.0) % FRAME_IDLE)
            _state.shake_t = float(_state.shake_t) + _dt
            if float(_state.shake_t) >= HEAD_SHAKE_TIME:
                _emotes[_i].visible = false
                _state.emote_on = false
                _state.stage = CUST_LEAVE
                _state.walk_from = _life
        elif _stage == CUST_LEAVE:
            var _k: float = _life - float(_state.walk_from)
            _x = _stop_x + _k * WALK_SPEED
            _set_customer_frame(_i, int(_life * 10.0) % FRAME_WALK)
            _customers[_i].modulate = Color(1.0, 1.0, 1.0, 1.0 - clampf(_k / 0.2, 0.0, 1.0))
            if _k >= LEAVE_TIME:
                _reset_customer(_i)
                _gone = true

        if _gone:
            continue
        _customers[_i].position = Vector2(_x, LANE_Y)
        # 摇头 / 气泡抖叠在站位之上：先定站位再抖
        if _stage == CUST_SHAKE:
            _apply_shake(_i, 1, float(_state.shake_t))
        elif _stage == CUST_FILLER and bool(_state.emote_on):
            _apply_shake(_i, int(_state.kind), float(_state.shake_t))


## 铺面左上角写一句话（追平期 / 清账提示用）；空串收掉。开张中不插话。
func set_note(_text: String) -> void:
    if _open:
        return
    if _text == "":
        keep_hud_node.visible = false
        return
    keep_day_node.text = _text
    keep_fill_node.size = Vector2(0.0, 6.0)
    keep_hud_node.visible = true


func _fx_busy() -> bool:
    for _gs: Dictionary in _goods_state:
        if bool(_gs.active):
            return true
    for _cs: Dictionary in _coin_state:
        if bool(_cs.active):
            return true
    return false


func _free_lane() -> int:
    for _lane: int in range(LANE_COUNT):
        var _taken: bool = false
        for _state: Dictionary in _customer_state:
            if bool(_state.active) and int(_state.lane) == _lane:
                _taken = true
                break
        if not _taken:
            return _lane
    return -1




## 气泡里放这位想要的货
func _show_bubble(_slot: int, _uid: String) -> void:
    var _icon: TextureRect = _bubble_icons[_slot]
    var _tex: Texture2D = _goods_texture(_uid)
    _icon.texture = _tex
    _icon.visible = _tex != null
    _bubbles[_slot].position = BUBBLE_POS
    _bubbles[_slot].visible = true


## 表情：1 没货（困惑）、2 嫌贵（生气）
func _show_emote(_slot: int, _kind: int) -> void:
    var _emote: TextureRect = _emotes[_slot]
    if _kind == 2:
        # 嫌贵：气泡留着抖，生气脸顶在气泡上方
        _emote.texture = TEX_ANGRY
        _emote.position = BUBBLE_POS + Vector2(0.0, -46.0)
    else:
        # 没货：气泡收掉，困惑脸顶上去
        _emote.texture = TEX_CONFUSED
        _emote.position = BUBBLE_POS
        _bubbles[_slot].visible = false
    _emote.visible = true


## 摇头 / 气泡抖：都按 sin 摆，收尾时归位
func _apply_shake(_slot: int, _kind: int, _t: float) -> void:
    if _kind == 2:
        if _t >= BUBBLE_SHAKE_TIME:
            _bubbles[_slot].position = BUBBLE_POS
            return
        var _k: float = _t / BUBBLE_SHAKE_TIME
        _bubbles[_slot].position = BUBBLE_POS + Vector2(sin(_k * PI * 6.0) * 3.0, 0.0)
        return
    if _t >= HEAD_SHAKE_TIME:
        return
    var _k2: float = _t / HEAD_SHAKE_TIME
    _customers[_slot].position.x += sin(_k2 * PI * 4.0) * 4.0


## 绿字 / 灰字
func show_result(_text: String, _good: bool) -> void:
    result_label_node.text = _text
    result_label_node.modulate = EconomyUiKit.COLOR_GOOD if _good else EconomyUiKit.COLOR_DIM
    result_label_node.visible = true
    _result_time = RESULT_TIME
    if is_playing():
        set_process(true)

## 钱箱数字滚动加减（只显示，不改钱箱）
func cash_delta(_amount: int) -> void:
    self._cash_true += _amount
    _cash_target = _cash_true
    if _open and _phase != PHASE_DONE:
        # 开张中滚过去；收场之后直接落值，不重新开 _process
        _start_roll(_cash_target)
    else:
        _set_cash_instant(_cash_target)

## 测试用：手动推进，不靠真实帧。
## 第一次调用之后本场演出改由调用方推进（_process 不再自己走）。
func advance(_dt: float) -> void:
    _manual = true
    _step_clock(_dt)


# ------------------------------------------------------------------ 主循环

func _process(_delta: float) -> void:
    if _manual:
        return
    _step_clock(_delta)


# 一次推进 dt：切成 ≤1/60 秒的小步，位置和倒计时都稳定
func _step_clock(_dt: float) -> void:
    if _dt <= 0.0:
        return
    var _live: bool = _phase == PHASE_RUNNING or _phase == PHASE_HAGGLE
    if not _live and not _decor_busy():
        # 空闲：把 _process 关掉（面板每次 refresh 都会开一次表）
        set_process(false)
        return
    var _remain: float = _dt
    var _guard: int = 0
    while _remain > 0.0001 and _guard < 240:
        var _step: float = minf(_remain, 1.0 / 60.0)
        if _live:
            _tick(_step)
        else:
            _tick_decor(_step)
        _remain -= _step
        _guard += 1
    # 演出和装饰都不动了就把 _process 关掉（空闲零调用）
    if not _live and not _decor_busy():
        set_process(false)


## 只有装饰在动（货架露出、掌柜淡入、飘图标、钱箱开合）
func _tick_decor(_dt: float) -> void:
    _tick_chest(_dt)
    _tick_shelf(_dt)
    _tick_clerk(_dt)
    _tick_flash(_dt)


func _decor_busy() -> bool:
    for _a: float in _shelf_anim:
        if _a > 0.0:
            return true
    if _clerk_fade > 0.0:
        return true
    for _fs: Dictionary in _flash_state:
        if bool(_fs.active):
            return true
    return _chest_open_time > 0.0


## 有装饰要动就把 _process 唤醒（动完自己会关）
func _wake_decor() -> void:
    if not is_processing():
        set_process(true)


func _tick(_dt: float) -> void:
    _tick_chest(_dt)
    if _phase == PHASE_HAGGLE:
        # 押价窗开着：只走倒计时，顾客站着等，后面的不进来
        _tick_haggle(_dt)
        return
    _tick_roll(_dt)
    _tick_result(_dt)
    _tick_shelf(_dt)
    _tick_clerk(_dt)
    _tick_flash(_dt)
    if not _open:
        return
    if _paused:
        # 停表：客人站着不动，也不放新的进来
        return
    _tick_floats(_dt)
    _tick_customers_open(_dt)
    _tick_goods(_dt)
    _tick_coins(_dt)
    _tick_open(_dt)


# ------------------------------------------------------------------ 顾客


func _reset_customer(_slot: int) -> void:
    var _state: Dictionary = _customer_state[_slot]
    _state.active = false
    _state.stage = CUST_IN
    _state.wait_t = 0.0
    _state.index = -1
    _state.uid = ""
    _state.price = 0
    _state.emote_on = false
    _state.shake_t = 0.0
    _state.walk_from = 0.0
    _state.coins_out = false
    _state.paid = false
    _customers[_slot].visible = false
    _customers[_slot].modulate = Color(1.0, 1.0, 1.0, 1.0)
    _customer_ring[_slot].visible = false
    _bubbles[_slot].visible = false
    _bubbles[_slot].position = BUBBLE_POS
    _emotes[_slot].visible = false
    _emotes[_slot].position = BUBBLE_POS
    _set_bubble_clickable(_slot, false)
    if _haggle_customer == _slot:
        _haggle_customer = -1


func _free_customer_slot() -> int:
    for _i: int in range(_customer_state.size()):
        if not bool(_customer_state[_i].active):
            return _i
    return -1


func _latest_customer() -> int:
    var _best: int = -1
    var _best_index: int = -1
    for _i: int in range(_customer_state.size()):
        var _state: Dictionary = _customer_state[_i]
        if not bool(_state.active):
            continue
        if int(_state.index) > _best_index:
            _best_index = int(_state.index)
            _best = _i
    return _best


func _current_sale_uid() -> String:
    var _slot: int = _latest_customer()
    if _slot < 0:
        return ""
    return str(_customer_state[_slot].uid)


func _set_customer_frame(_slot: int, _frame: int) -> void:
    var _tex_index: int = int(_customer_state[_slot].tex)
    var _row: Array = _frames[_tex_index]
    _customer_sprite[_slot].texture = _row[clampi(_frame, 0, _row.size() - 1)]


## 站定时的帧（4 帧循环，按 life 慢慢换）
func _set_customer_idle(_slot: int, _frame: int) -> void:
    var _tex_index: int = int(_customer_state[_slot].tex)
    var _row: Array = _frames_idle[_tex_index]
    _customer_sprite[_slot].texture = _row[clampi(_frame, 0, _row.size() - 1)]


func _active_customer_count() -> int:
    var _count: int = 0
    for _state: Dictionary in _customer_state:
        if bool(_state.active):
            _count += 1
    return _count


# ------------------------------------------------------------------ 货图标 / 金币 / 飘字

func _launch_goods(_state: Dictionary) -> void:
    var _slot: int = _free_goods_slot()
    if _slot < 0:
        return
    var _node: TextureRect = _goods_nodes[_slot]
    _node.texture = _goods_texture(str(_state.uid))
    _node.visible = _node.texture != null
    _node.modulate = Color(1.0, 1.0, 1.0, 1.0)
    var _from: Vector2 = Vector2(float(_state.x) + 40.0, 262.0)
    _node.position = _from
    var _gs: Dictionary = _goods_state[_slot]
    _gs.active = true
    _gs.t = 0.0
    _gs.from = _from
    _gs.to = DROP_POS


func _tick_goods(_dt: float) -> void:
    for _i: int in range(_goods_state.size()):
        var _gs: Dictionary = _goods_state[_i]
        if not bool(_gs.active):
            continue
        _gs.t = float(_gs.t) + _dt
        var _k: float = clampf(float(_gs.t) / GOODS_FLY, 0.0, 1.0)
        var _from: Vector2 = _gs.from
        var _to: Vector2 = _gs.to
        var _pos: Vector2 = _from.lerp(_to, _k)
        # 往上抛一点，像被扔过去
        _pos.y -= sin(_k * PI) * 46.0
        _goods_nodes[_i].position = _pos
        _goods_nodes[_i].modulate = Color(1.0, 1.0, 1.0, 1.0 - maxf(_k - 0.7, 0.0) / 0.3)
        if _k >= 1.0:
            _gs.active = false
            _goods_nodes[_i].visible = false


func _free_goods_slot() -> int:
    for _i: int in range(_goods_state.size()):
        if not bool(_goods_state[_i].active):
            return _i
    return -1


func _launch_coins() -> void:
    for _seq: int in range(COIN_COUNT):
        var _slot: int = _free_coin_slot()
        if _slot < 0:
            return
        var _cs: Dictionary = _coin_state[_slot]
        _cs.active = true
        _cs.t = 0.0
        _cs.delay = COIN_STAGGER * float(_seq)
        _cs.from = DROP_POS
        _cs.to = CHEST_MOUTH
        _coin_nodes[_slot].position = DROP_POS
        _coin_nodes[_slot].modulate = Color(1.0, 1.0, 1.0, 1.0)
        _coin_nodes[_slot].visible = true


func _tick_coins(_dt: float) -> void:
    for _i: int in range(_coin_state.size()):
        var _cs: Dictionary = _coin_state[_i]
        if not bool(_cs.active):
            continue
        _cs.t = float(_cs.t) + _dt
        var _t: float = float(_cs.t) - float(_cs.delay)
        if _t < 0.0:
            _coin_nodes[_i].visible = false
            continue
        _coin_nodes[_i].visible = true
        var _k: float = clampf(_t / COIN_FLY, 0.0, 1.0)
        var _from: Vector2 = _cs.from
        var _to: Vector2 = _cs.to
        var _pos: Vector2 = _from.lerp(_to, _k)
        _pos.y -= sin(_k * PI) * 26.0
        _coin_nodes[_i].position = _pos
        _coin_nodes[_i].modulate = Color(1.0, 1.0, 1.0, 1.0 - maxf(_k - 0.75, 0.0) / 0.25)
        if _k >= 1.0:
            _cs.active = false
            _coin_nodes[_i].visible = false


func _free_coin_slot() -> int:
    for _i: int in range(_coin_state.size()):
        if not bool(_coin_state[_i].active):
            return _i
    return -1


func _spawn_float(_text: String, _pos: Vector2, _color: Color) -> void:
    for _i: int in range(_float_state.size()):
        var _fs: Dictionary = _float_state[_i]
        if bool(_fs.active):
            continue
        var _node: Label = _float_nodes[_i]
        _node.text = _text
        _node.modulate = _color
        _node.position = _pos
        _node.visible = true
        _fs.active = true
        _fs.t = 0.0
        _fs.y0 = _pos.y
        return


func _tick_floats(_dt: float) -> void:
    for _i: int in range(_float_state.size()):
        var _fs: Dictionary = _float_state[_i]
        if not bool(_fs.active):
            continue
        _fs.t = float(_fs.t) + _dt
        var _k: float = clampf(float(_fs.t) / FLOAT_TIME, 0.0, 1.0)
        var _node: Label = _float_nodes[_i]
        _node.position.y = float(_fs.y0) - 26.0 * _k
        _node.modulate.a = 1.0 - maxf(_k - 0.55, 0.0) / 0.45
        if _k >= 1.0:
            _fs.active = false
            _node.visible = false


func _goods_texture(_uid: String) -> Texture2D:
    if _uid == "":
        return null
    if _cover_cache.has(_uid):
        return _cover_cache[_uid]
    var _path: String = EconomyPriceUtils.get_goods_cover_path(_uid)
    var _texture: Texture2D = null
    if _path != "" and ResourceLoader.exists(_path):
        _texture = load(_path) as Texture2D
    # 缓存一次，后面同款货直接取（不会每帧 load）
    _cover_cache[_uid] = _texture
    return _texture


# ------------------------------------------------------------------ 钱箱数字

func _start_roll(_to: int) -> void:
    _roll_from = _cash_display
    _roll_to = float(_to)
    _roll_time = ROLL_TIME


func _tick_roll(_dt: float) -> void:
    if _roll_time <= 0.0:
        return
    _roll_time -= _dt
    var _k: float = 1.0
    if _roll_time > 0.0:
        _k = clampf(1.0 - _roll_time / ROLL_TIME, 0.0, 1.0)
    # 缓出：先快后慢
    var _ease: float = 1.0 - (1.0 - _k) * (1.0 - _k)
    _cash_display = lerpf(_roll_from, _roll_to, _ease)
    _push_cash_display()
    if _roll_time <= 0.0:
        _roll_time = 0.0
        _cash_display = _roll_to
        _push_cash_display()


func _set_cash_instant(_value: int) -> void:
    _roll_time = 0.0
    _cash_display = float(_value)
    _cash_target = _value
    cash_number_node.set_value_instant(_value)


func _push_cash_display() -> void:
    var _shown: int = int(round(_cash_display))
    if _shown != cash_number_node.value:
        cash_number_node.set_value_instant(_shown)


func _tick_chest(_dt: float) -> void:
    if _chest_open_time > 0.0:
        _chest_open_time -= _dt
        var _open: bool = _chest_open_time > 0.0
        chest_open_node.visible = _open
        chest_closed_node.visible = not _open


func _tick_result(_dt: float) -> void:
    if _result_time <= 0.0:
        return
    _result_time -= _dt
    if _result_time <= 0.0:
        _result_time = 0.0
        result_label_node.visible = false
        return
    result_label_node.modulate.a = clampf(_result_time / 0.6, 0.0, 1.0)


# ------------------------------------------------------------------ 押价

func _tick_haggle(_dt: float) -> void:
    if not _haggle_open:
        return
    _haggle_left -= _dt
    if _haggle_left <= 0.0:
        # 到点没点：按原价成交
        _haggle_left = 0.0
        _refresh_haggle_count()
        _close_haggle(false)
        return
    _refresh_haggle_count()


func _refresh_haggle_count() -> void:
    haggle_count_node.text = "%.1f 秒" % maxf(_haggle_left, 0.0)


func _on_haggle_pressed() -> void:
    if not _haggle_open:
        return
    _close_haggle(true)


func _close_haggle(_pressed: bool) -> void:
    if not _haggle_open:
        return
    var _uid: String = _haggle_uid
    _haggle_open = false
    _haggle_pressed = _pressed
    haggle_card_node.visible = false
    if _haggle_customer >= 0:
        _customer_ring[_haggle_customer].visible = false
    _haggle_customer = -1
    _phase = PHASE_RUNNING if _phase == PHASE_HAGGLE else _phase
    haggle_decided.emit(_uid, _pressed)
    if _phase == PHASE_DONE:
        set_process(false)


# ------------------------------------------------------------------ 包圆

func _on_caravan_accept() -> void:
    _answer_caravan(true)


func _on_caravan_reject() -> void:
    _answer_caravan(false)


func _answer_caravan(_accept: bool) -> void:
    if not _caravan_pending:
        return
    _caravan_pending = false
    _caravan_answer = _accept
    caravan_card_node.visible = false
    caravan_decided.emit(_accept)


func _hide_all() -> void:
    for _i: int in range(_customers.size()):
        _customers[_i].visible = false
        _customers[_i].modulate = Color(1.0, 1.0, 1.0, 1.0)
        _customer_ring[_i].visible = false
        _bubbles[_i].visible = false
        _bubbles[_i].position = BUBBLE_POS
        _emotes[_i].visible = false
        _emotes[_i].position = BUBBLE_POS
        _set_bubble_clickable(_i, false)
        var _state: Dictionary = _customer_state[_i]
        _state.active = false
        _state.stage = CUST_IN
        _state.wait_t = 0.0
        _state.index = -1
        _state.uid = ""
        _state.price = 0
        _state.emote_on = false
        _state.shake_t = 0.0
        _state.coins_out = false
        _state.paid = false
    for _i: int in range(_goods_state.size()):
        _goods_state[_i].active = false
        _goods_nodes[_i].visible = false
    for _i: int in range(_coin_state.size()):
        _coin_state[_i].active = false
        _coin_nodes[_i].visible = false
    for _i: int in range(_float_state.size()):
        _float_state[_i].active = false
        _float_nodes[_i].visible = false
    _chest_open_time = 0.0
    if chest_open_node != null:
        chest_open_node.visible = false
        chest_closed_node.visible = true
    _result_time = 0.0
    if result_label_node != null:
        result_label_node.visible = false
    if caravan_card_node != null:
        caravan_card_node.visible = false
    if haggle_card_node != null:
        haggle_card_node.visible = false
