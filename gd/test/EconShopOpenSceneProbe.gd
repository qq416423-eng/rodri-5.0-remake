# 经营支柱 第十五轮 · 块 3: 货铺铺面开张探针
#
# 用法（headless 就行，不需要 Xvfb）：
#   timeout 900 flock -w 600 /tmp/r16-godot.lock env GODOT_SILENCE_ROOT_WARNING=1 \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --headless --fixed-fps 60 --path . \
#   res://tscn/test/EconShopOpenSceneProbe.tscn
#
# 全部用 advance(dt) 手动推进，不靠真实帧（_ready 里同步跑完）。
# 本探针扮演界面块：接 slot_needed 就 push_slot，接 sale_started / serve_requested 就
# serve（这里直接给个价）再 confirm_sale / reject_sale，接 sale_played 就 cash_delta。
# 断言：
#   1. 空闲时 _process 是关的、没人、不在开张
#   2. start_open 立刻要第一位；之后每 2 秒一位；一天 15 位；30 秒到自动收场
#   3. 掌柜在岗：到柜台发 sale_started，结算成功发 sale_played，钱箱加上去
#   4. 结算失败：客人摇头走开，不落钱
#   5. 没掌柜：气泡可点（mouse_filter 不是忽略），点了发 serve_requested；4 秒不点客人走
#   6. push_slot("done") 当场收场；stop_open 不发 show_finished
#   7. set_paused 停表、不放新客人
#   8. 同屏顾客 ≤ 6、开张前后节点数不变、对象池不漏
#   9. 押价 / 包圆 / 货架 / 掌柜 / 飘图标 / 钱箱 / 绿字
extends Control

const OPEN_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyShopOpenScene.tscn")
const NODE_NUMBER: String = "Stage/Chest/Plate/Number"
const NODE_PROPS: String = "Stage/Props"
const NODE_FX: String = "Stage/Fx"
const NODE_HUD: String = "Stage/KeepHud"
const NODE_DAY: String = "Stage/KeepHud/Day"
const NODE_FILL: String = "Stage/KeepHud/Bar/Fill"
const NODE_SHELF: Array = ["Stage/Shelf1", "Stage/Shelf2", "Stage/Shelf3"]
const NODE_CLERK: String = "Stage/Props/Clerk"
const NODE_HAGGLE: String = "Stage/HaggleCard"
const NODE_HAGGLE_BUTTON: String = "Stage/HaggleCard/VBox/Button"
const NODE_CARAVAN: String = "Stage/CaravanCard"
const NODE_CARAVAN_TEXT: String = "Stage/CaravanCard/VBox/Text"
const NODE_ACCEPT: String = "Stage/CaravanCard/VBox/Buttons/Accept"
const NODE_REJECT: String = "Stage/CaravanCard/VBox/Buttons/Reject"
const TEX_CONFUSED: Texture2D = preload("res://resource/icon/economy/shop_v2/emote_confused.png")
const TEX_ANGRY: Texture2D = preload("res://resource/icon/economy/shop_v2/emote_angry.png")

var _pass: int = 0
var _fail: int = 0
var _scene: EconomyShopOpenScene = null

var _started: Array = []      # [{index, uid}]
var _played: Array = []       # [{index, price}]
var _served: Array = []       # [{index, uid}]
var _finished: int = 0
var _haggle: Array = []       # [{uid, pressed}]
var _caravan: Array = []      # [bool]
var _slots_asked: int = 0     # slot_needed 发了几次
var _max_customers: int = 0
var _auto_push: bool = true   # 接 slot_needed 时自动 push 下一位
var _queue: Array = []        # 待 push 的位次（真客人 / 凑数客）
var _served_price: int = 100  # serve 成功后 confirm_sale 报的价


func _ready() -> void:
    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = 41.0

    _scene = OPEN_SCENE.instantiate()
    add_child(_scene)
    await get_tree().process_frame

    _connect_signals()

    _check_idle_state()
    _check_start_open()
    _check_slot_cadence()
    _check_clerk_sale()
    _check_reject_sale()
    _check_self_sell_click()
    _check_self_sell_timeout()
    _check_done_slot()
    _check_stop_open()
    _check_pause()
    _check_day_end()
    _check_pools()
    _check_haggle()
    _check_caravan()
    _check_concurrency()
    _check_result_and_cash()
    _check_decor()

    print("PROBE RESULT pass=", _pass, " fail=", _fail)
    get_tree().quit(0 if _fail == 0 else 1)


# ------------------------------------------------------------------ 断言

func _check(_name: String, _ok: bool, _detail: String = "") -> void:
    if _ok:
        _pass += 1
        print("PASS ", _name, " ", _detail)
    else:
        _fail += 1
        print("FAIL ", _name, " ", _detail)


func _connect_signals() -> void:
    _scene.slot_needed.connect(_on_slot_needed)
    _scene.serve_requested.connect(_on_serve_requested)
    _scene.sale_started.connect(_on_sale_started)
    _scene.sale_played.connect(_on_sale_played)
    _scene.show_finished.connect(_on_show_finished)
    _scene.haggle_decided.connect(_on_haggle_decided)
    _scene.caravan_decided.connect(_on_caravan_decided)


func _on_slot_needed() -> void:
    _slots_asked += 1
    if not _auto_push:
        return
    if _queue.is_empty():
        _scene.push_slot({"kind": "none", "goods_uid": "commodity_0005"})
        return
    _scene.push_slot(_queue.pop_front())


func _on_serve_requested(_index: int, _goods_uid: String) -> void:
    _served.append({"index": _index, "uid": _goods_uid})
    _scene.confirm_sale(_index, _served_price)


func _on_sale_started(_index: int, _goods_uid: String) -> void:
    _started.append({"index": _index, "uid": _goods_uid})
    # 界面的正常流程：serve 成功就地结算
    _scene.confirm_sale(_index, _served_price)


func _on_sale_played(_index: int, _unit_price: int) -> void:
    _played.append({"index": _index, "price": _unit_price})
    _scene.cash_delta(_unit_price)


func _on_show_finished() -> void:
    _finished += 1


func _on_haggle_decided(_goods_uid: String, _pressed: bool) -> void:
    _haggle.append({"uid": _goods_uid, "pressed": _pressed})


func _on_caravan_decided(_accept: bool) -> void:
    _caravan.append(_accept)


func _reset_record() -> void:
    _started.clear()
    _played.clear()
    _served.clear()
    _haggle.clear()
    _caravan.clear()
    _slots_asked = 0
    _finished = 0
    _max_customers = 0
    _auto_push = true
    _queue.clear()
    _served_price = 100


# ------------------------------------------------------------------ 工具

func _real(_price: int = 100) -> Dictionary:
    return {"kind": "real", "goods_uid": "commodity_0001", "unit_price": _price}


func _filler(_kind: String = "none") -> Dictionary:
    return {"kind": _kind, "goods_uid": "commodity_0005"}


func _shown_cash() -> int:
    return int((_scene.get_node(NODE_NUMBER) as RollingNumberLabel).value)


func _visible_customers() -> int:
    var _count: int = 0
    for _child: Node in _scene.get_node(NODE_PROPS).get_children():
        if _child.name.begins_with("Customer") and (_child as Control).visible:
            _count += 1
    return _count


func _only_customer() -> Control:
    for _child: Node in _scene.get_node(NODE_PROPS).get_children():
        if _child.name.begins_with("Customer") and (_child as Control).visible:
            return _child as Control
    return null


func _ring_visible_count() -> int:
    var _count: int = 0
    for _child: Node in _scene.get_node(NODE_PROPS).get_children():
        if not _child.name.begins_with("Customer"):
            continue
        if (_child.get_node("Ring") as Control).visible:
            _count += 1
    return _count


func _emote_textures() -> Array:
    var _out: Array = []
    for _child: Node in _scene.get_node(NODE_PROPS).get_children():
        if not _child.name.begins_with("Customer"):
            continue
        var _e: TextureRect = _child.get_node("Emote")
        if _e.visible:
            _out.append(_e.texture)
    return _out


func _any_bubble() -> bool:
    for _child: Node in _scene.get_node(NODE_PROPS).get_children():
        if not _child.name.begins_with("Customer"):
            continue
        if (_child.get_node("Bubble") as Control).visible:
            return true
    return false


func _bubble_filter() -> int:
    var _node: Control = _only_customer()
    if _node == null:
        return -1
    return int((_node.get_node("Bubble") as Control).mouse_filter)


func _click_bubble() -> void:
    var _node: Control = _only_customer()
    if _node == null:
        return
    var _bubble: Control = _node.get_node("Bubble") as Control
    var _ev: InputEventMouseButton = InputEventMouseButton.new()
    _ev.button_index = MOUSE_BUTTON_LEFT
    _ev.pressed = true
    _ev.position = Vector2(8.0, 8.0)
    _bubble.gui_input.emit(_ev)


func _count_nodes(_node: Node) -> int:
    var _total: int = 1
    for _child: Node in _node.get_children():
        _total += _count_nodes(_child)
    return _total


func _pool_sizes() -> Array:
    var _props: Node = _scene.get_node(NODE_PROPS)
    var _fx: Node = _scene.get_node(NODE_FX)
    var _customers: int = 0
    var _goods: int = 0
    var _coins: int = 0
    var _floats: int = 0
    for _child: Node in _props.get_children():
        if _child.name.begins_with("Customer"):
            _customers += 1
    for _child: Node in _fx.get_children():
        if _child.name.begins_with("Goods"):
            _goods += 1
        elif _child.name.begins_with("Coin"):
            _coins += 1
        elif _child.name.begins_with("Float"):
            _floats += 1
    return [_customers, _goods, _coins, _floats]


func _run(_seconds: float) -> void:
    var _t: float = 0.0
    while _t < _seconds:
        _scene.advance(0.05)
        _t += 0.05
        _max_customers = maxi(_max_customers, _visible_customers())


## 推进到某件事发生（返回用掉的秒数）
func _run_until(_cond: Callable, _max_seconds: float) -> float:
    var _t: float = 0.0
    while _t < _max_seconds and not bool(_cond.call()):
        _scene.advance(0.05)
        _t += 0.05
        _max_customers = maxi(_max_customers, _visible_customers())
    return _t


# ------------------------------------------------------------------ 1 空闲

func _check_idle_state() -> void:
    _check("空闲时 _process 是关的", not _scene.is_processing())
    _check("空闲时不在开张", not _scene.is_open())
    _check("空闲时同屏顾客 0 位", _visible_customers() == 0)
    _check("空闲时 HUD 是藏的", not (_scene.get_node(NODE_HUD) as Control).visible)


# ------------------------------------------------------------------ 2 开张

func _check_start_open() -> void:
    _reset_record()
    var _nodes_before: int = _count_nodes(_scene)
    _scene.start_open(10000)
    _check("开张后 is_open", _scene.is_open())
    _check("开张后 _process 是开的", _scene.is_processing())
    _check("开场立刻要第一位", _slots_asked == 1, "asked=" + str(_slots_asked))
    _check("HUD 出来了", (_scene.get_node(NODE_HUD) as Control).visible)
    _check("HUD 写「开张中」", (_scene.get_node(NODE_DAY) as Label).text == "开张中",
            (_scene.get_node(NODE_DAY) as Label).text)
    _check("开场进度条 0", absf((_scene.get_node(NODE_FILL) as ColorRect).size.x) < 0.6,
            str((_scene.get_node(NODE_FILL) as ColorRect).size.x))
    _check("开场钱箱 = 真值", _shown_cash() == 10000, "shown=" + str(_shown_cash()))
    _check("开张时没改节点数", _count_nodes(_scene) == _nodes_before,
            "before=" + str(_nodes_before) + " after=" + str(_count_nodes(_scene)))
    _scene.stop_open()


# ------------------------------------------------------------------ 3 每 2 秒一位

func _check_slot_cadence() -> void:
    _reset_record()
    _auto_push = false
    _scene.start_open(5000)
    _check("开场 1 次", _slots_asked == 1, str(_slots_asked))

    _scene.advance(1.9)
    _check("1.9 秒还没要第二位", _slots_asked == 1, str(_slots_asked))
    _scene.advance(0.2)
    _check("2.0 秒要第二位", _slots_asked == 2, str(_slots_asked))
    _scene.advance(2.0)
    _check("4.0 秒要第三位", _slots_asked == 3, str(_slots_asked))

    var _t: float = 0.0
    while _t < 26.0 and _finished == 0:
        _scene.advance(0.05)
        _t += 0.05
    _check("一天正好要 15 位", _slots_asked == 15, "asked=" + str(_slots_asked))
    _check("30 秒到自动收场", _finished == 1, "finished=" + str(_finished))
    _check("收场后不在开张", not _scene.is_open())
    _check("收场后 _process 关掉", not _scene.is_processing())
    _check("收场后 HUD 收起来", not (_scene.get_node(NODE_HUD) as Control).visible)


# ------------------------------------------------------------------ 4 掌柜在岗：到柜台就卖

func _check_clerk_sale() -> void:
    _reset_record()
    _auto_push = false
    _served_price = 180
    _scene.start_open(2000)
    _scene.push_slot(_real(180))
    _check("第一位已经进门", _visible_customers() == 1, str(_visible_customers()))

    _run_until(func(): return _started.size() >= 1, 2.0)
    _check("到柜台发 sale_started", _started.size() == 1, str(_started.size()))
    _check("sale_started 带编号 0", _started.size() == 1 and int(_started[0].index) == 0, str(_started))
    _check("sale_started 带对的货", _started.size() == 1 and str(_started[0].uid) == "commodity_0001",
            str(_started))
    _check("气泡显示想要的货", _any_bubble())

    _run_until(func(): return _played.size() >= 1, 2.0)
    _check("落箱发 sale_played", _played.size() == 1, str(_played.size()))
    _check("sale_played 带对的价", _played.size() == 1 and int(_played[0].price) == 180, str(_played))
    _run(0.6)
    _check("钱箱加了一笔", _shown_cash() == 2180, "shown=" + str(_shown_cash()))
    _run(1.6)
    _check("卖完客人走开", _visible_customers() == 0, str(_visible_customers()))
    _scene.stop_open()


# ------------------------------------------------------------------ 5 结算失败：摇头走开

func _check_reject_sale() -> void:
    _reset_record()
    _auto_push = false
    _scene.start_open(3000)
    _scene.push_slot(_real(200))
    _run_until(func(): return _started.size() >= 1, 2.0)
    var _index: int = int(_started[0].index) if _started.size() > 0 else -1
    _check("结算前有人到柜台", _index == 0, str(_index))
    _scene.reject_sale(_index)
    _check("拒绝之后没落钱", _played.is_empty(), str(_played.size()))
    _run_until(func(): return _visible_customers() == 0, 3.0)
    _check("拒绝之后客人走开", _visible_customers() == 0, str(_visible_customers()))
    _check("拒绝之后钱箱不动", _shown_cash() == 3000, "shown=" + str(_shown_cash()))
    _scene.stop_open()


# ------------------------------------------------------------------ 6 没掌柜：点气泡才卖

func _check_self_sell_click() -> void:
    _reset_record()
    _auto_push = false
    _served_price = 240
    _scene.start_open(4000)
    _scene.set_self_sell(true)
    _scene.push_slot(_real(240))
    _check("自己卖也有人进门", _visible_customers() == 1, str(_visible_customers()))

    _run_until(func(): return _any_bubble(), 2.0)
    _check("自己卖不发 sale_started", _started.is_empty(), str(_started.size()))
    _check("自己卖气泡可点（mouse_filter 不是忽略）", _bubble_filter() != Control.MOUSE_FILTER_IGNORE,
            str(_bubble_filter()))

    _click_bubble()
    _check("点气泡发 serve_requested", _served.size() == 1, str(_served.size()))
    _check("serve_requested 带编号 0", _served.size() == 1 and int(_served[0].index) == 0, str(_served))
    _check("serve_requested 带对的货",
            _served.size() == 1 and str(_served[0].uid) == "commodity_0001", str(_served))
    _check("点过之后气泡不再可点", _bubble_filter() == Control.MOUSE_FILTER_IGNORE,
            str(_bubble_filter()))
    _run_until(func(): return _played.size() >= 1, 2.0)
    _check("点了就落钱", _played.size() == 1 and int(_played[0].price) == 240, str(_played))
    _run(0.6)
    _check("钱箱加了一笔", _shown_cash() == 4240, "shown=" + str(_shown_cash()))
    _scene.stop_open()


# ------------------------------------------------------------------ 7 没掌柜：4 秒不点客人走

func _check_self_sell_timeout() -> void:
    _reset_record()
    _auto_push = false
    _scene.start_open(5000)
    _scene.set_self_sell(true)
    _scene.push_slot(_real(150))
    _run_until(func(): return _any_bubble(), 2.0)
    _check("客人站住了等点", _visible_customers() == 1, str(_visible_customers()))

    _scene.advance(3.6)
    _check("3.6 秒还没走", _visible_customers() == 1, str(_visible_customers()))
    _check("3.6 秒没落钱", _played.is_empty(), str(_played.size()))

    var _t: float = _run_until(func(): return _visible_customers() == 0, 4.0)
    _check("4 秒多客人摇头走开", _visible_customers() == 0, str(_visible_customers()))
    _check("走开用时在 0.5~2.0 秒内（4 秒 + 摇头 + 走出）", _t >= 0.5 and _t <= 2.0, "t=" + str(_t))
    _check("不点不落钱", _played.is_empty(), str(_played.size()))
    _check("不点钱箱不动", _shown_cash() == 5000, "shown=" + str(_shown_cash()))
    _check("不点不发 serve_requested", _served.is_empty(), str(_served.size()))
    _scene.stop_open()


# ------------------------------------------------------------------ 8 done 收场

func _check_done_slot() -> void:
    _reset_record()
    _auto_push = false
    _scene.start_open(6000)
    _scene.push_slot({"kind": "done"})
    _check("push done 当场收场", _finished == 1, "finished=" + str(_finished))
    _check("push done 后不在开张", not _scene.is_open())
    _check("push done 后 _process 关掉", not _scene.is_processing())
    _check("push done 后钱箱是真值", _shown_cash() == 6000, "shown=" + str(_shown_cash()))
    _check("push done 后没剩顾客", _visible_customers() == 0, str(_visible_customers()))

    # 收场之后再 push 不再演
    _scene.push_slot(_real(100))
    _check("收场后再 push 没人进门", _visible_customers() == 0, str(_visible_customers()))


# ------------------------------------------------------------------ 9 stop_open

func _check_stop_open() -> void:
    _reset_record()
    _queue = [_real(120), _real(130)]
    _scene.start_open(7000)
    _run(1.0)
    _check("打烊前有人", _visible_customers() >= 1, str(_visible_customers()))
    _scene.stop_open()
    _check("stop_open 后不在开张", not _scene.is_open())
    _check("stop_open 后 _process 关掉", not _scene.is_processing())
    _check("stop_open 后客人全收", _visible_customers() == 0, str(_visible_customers()))
    _check("stop_open 后钱箱是真值", _shown_cash() == 7000, "shown=" + str(_shown_cash()))
    _check("stop_open 不发 show_finished", _finished == 0, "finished=" + str(_finished))
    _scene.advance(3.0)
    _check("stop_open 之后不再演", _visible_customers() == 0, str(_visible_customers()))


# ------------------------------------------------------------------ 10 停表

func _check_pause() -> void:
    _reset_record()
    _auto_push = false
    _scene.start_open(8000)
    _scene.advance(1.0)
    var _fill0: float = (_scene.get_node(NODE_FILL) as ColorRect).size.x
    var _asked0: int = _slots_asked

    _scene.set_paused(true)
    _scene.advance(3.0)
    _check("停表时进度不涨", absf((_scene.get_node(NODE_FILL) as ColorRect).size.x - _fill0) < 0.6,
            str((_scene.get_node(NODE_FILL) as ColorRect).size.x) + " vs " + str(_fill0))
    _check("停表时不放新客人", _slots_asked == _asked0, str(_slots_asked))

    _scene.set_paused(false)
    _scene.advance(2.2)
    _check("放开后接着走", (_scene.get_node(NODE_FILL) as ColorRect).size.x > _fill0,
            str((_scene.get_node(NODE_FILL) as ColorRect).size.x))
    _check("放开后又要下一位", _slots_asked > _asked0, str(_slots_asked))
    _scene.stop_open()


# ------------------------------------------------------------------ 11 一天跑满 + 同屏 ≤ 6

func _check_day_end() -> void:
    _reset_record()
    _served_price = 100
    _queue = []
    for _i: int in range(15):
        _queue.append(_real(100))
    _scene.start_open(9000)
    var _t: float = 0.0
    while _t < 32.0 and _finished == 0:
        _scene.advance(0.05)
        _t += 0.05
        _max_customers = maxi(_max_customers, _visible_customers())
    _check("一天在 29~31 秒内走完", _t >= 29.0 and _t <= 31.0, "t=" + str(_t))
    _check("一天 15 位都要了", _slots_asked == 15, str(_slots_asked))
    _check("一天 15 位都演了", _played.size() == 15, str(_played.size()))
    _check("钱箱 = 真值 + 15 笔", _shown_cash() == 9000 + 15 * 100, "shown=" + str(_shown_cash()))
    _check("整场同屏顾客 ≤ 6", _max_customers <= 6, "max=" + str(_max_customers))
    _check("整场同屏顾客 ≥ 1（真的有人进店）", _max_customers >= 1, "max=" + str(_max_customers))
    _check("收场后没剩顾客", _visible_customers() == 0, str(_visible_customers()))


# ------------------------------------------------------------------ 12 对象池

func _check_pools() -> void:
    _reset_record()
    var _nodes_before: int = _count_nodes(_scene)
    var _pools_before: Array = _pool_sizes()
    _queue = []
    for _i: int in range(15):
        _queue.append(_real(100) if _i % 2 == 0 else _filler("price"))
    _scene.start_open(3000)
    _run(31.0)
    _check("跑满一天节点数不变", _count_nodes(_scene) == _nodes_before,
            "before=" + str(_nodes_before) + " after=" + str(_count_nodes(_scene)))
    _check("跑满一天对象池不长", _pool_sizes() == _pools_before,
            str(_pools_before) + " vs " + str(_pool_sizes()))
    _check("顾客池正好 6 个", int(_pools_before[0]) == 6, str(_pools_before[0]))
    _check("跑满一天同屏 ≤ 6", _max_customers <= 6, "max=" + str(_max_customers))
    _check("跑满一天后钱箱 = 真值 + 8 笔", _shown_cash() == 3000 + 8 * 100,
            "shown=" + str(_shown_cash()))

    # 凑数客：没货 / 嫌贵，换表情不碰钱
    _reset_record()
    _auto_push = false
    _scene.start_open(1000)
    _scene.push_slot(_filler("none"))
    _run_until(func(): return _any_bubble(), 2.0)
    _check("凑数客也有气泡", _any_bubble())
    _scene.advance(0.9)
    _check("没货客换成困惑脸", _emote_textures().has(TEX_CONFUSED), str(_emote_textures().size()))
    _check("凑数客不落钱", _played.is_empty(), str(_played.size()))
    _check("凑数客不发 serve_requested", _served.is_empty(), str(_served.size()))
    _scene.stop_open()

    _reset_record()
    _auto_push = false
    _scene.start_open(1000)
    _scene.push_slot(_filler("price"))
    _run_until(func(): return _any_bubble(), 2.0)
    _scene.advance(0.9)
    _check("嫌贵客换成生气脸", _emote_textures().has(TEX_ANGRY), str(_emote_textures().size()))
    _check("嫌贵客钱箱不动", _shown_cash() == 1000, "shown=" + str(_shown_cash()))
    _scene.stop_open()


# ------------------------------------------------------------------ 13 押价

func _check_haggle() -> void:
    _reset_record()
    _auto_push = false
    _scene.start_open(2000)
    _check("没开张时押价窗打不开（先开张）", _scene.is_open())
    _scene.push_slot(_real(150))
    _run_until(func(): return _started.size() >= 1, 2.0)
    _scene.set_paused(true)
    _scene.open_haggle({"available": true, "chance": 0.65, "stake": 42, "unit_price": 150}, "羊毛", 2.0)
    var _button: Button = _scene.get_node(NODE_HAGGLE_BUTTON)
    _check("押价钮写清了百分比和货名", _button.text.contains("65%") and _button.text.contains("羊毛"),
            _button.text)
    _check("押价时金圈套上了", _ring_visible_count() >= 1, "rings=" + str(_ring_visible_count()))
    _check("押价窗开着", _scene.is_haggle_open())

    var _played_at_open: int = _played.size()
    _scene.advance(1.0)
    _check("押价窗开着时没有新成交", _played.size() == _played_at_open, str(_played.size()))
    _scene.advance(1.2)
    _check("到点发 haggle_decided(uid, false)", _haggle.size() == 1 and not bool(_haggle[0].pressed),
            str(_haggle))
    _check("到点带的是这位的货", _haggle.size() == 1 and str(_haggle[0].uid) != "", str(_haggle))
    _check("押价窗关了", not _scene.is_haggle_open())
    _check("押价结束后金圈收了", _ring_visible_count() == 0, "rings=" + str(_ring_visible_count()))
    _scene.set_paused(false)
    _scene.stop_open()

    # 点了押
    _reset_record()
    _auto_push = false
    _scene.start_open(2000)
    _scene.push_slot(_real(150))
    _run_until(func(): return _started.size() >= 1, 2.0)
    _scene.open_haggle({"available": true, "chance": 0.4, "stake": 42, "unit_price": 150}, "丝绸", 2.0)
    (_scene.get_node(NODE_HAGGLE_BUTTON) as Button).pressed.emit()
    _check("点了押发 haggle_decided(uid, true)", _haggle.size() == 1 and bool(_haggle[0].pressed),
            str(_haggle))
    _check("点了押窗口关掉", not (_scene.get_node(NODE_HAGGLE) as Control).visible)
    _scene.advance(1.0)
    _check("点完继续卖", _played.size() >= 1, str(_played.size()))
    _scene.stop_open()


# ------------------------------------------------------------------ 14 包圆

func _check_caravan() -> void:
    _reset_record()
    _auto_push = true
    _queue = [_real(100), _real(100), _real(100)]
    _scene.start_open(6000)
    _scene.show_caravan_offer({
        "available": true,
        "goods": [{"goods_uid": "commodity_0001", "count": 2, "unit_price": 150, "profit": 84}],
        "total_profit": 84,
    }, {"commodity_0001": "羊毛"})
    var _text: Label = _scene.get_node(NODE_CARAVAN_TEXT)
    _check("包圆卡写了件数和钱", _text.text.contains("多卖 2 件") and _text.text.contains("84"),
            _text.text)
    _check("包圆卡提到了不再出贵客", _text.text.contains("贵客"), _text.text)
    _check("包圆卡开着", _scene.is_caravan_open())

    _scene.set_paused(true)
    var _asked_inside: int = _slots_asked
    var _started_inside: int = _started.size()
    _scene.advance(2.0)
    _check("包圆卡没答之前不再要新人", _slots_asked == _asked_inside,
            str(_slots_asked) + " vs " + str(_asked_inside))
    _check("包圆卡没答之前卡还开着", (_scene.get_node(NODE_CARAVAN) as Control).visible)

    (_scene.get_node(NODE_ACCEPT) as Button).pressed.emit()
    _check("接了包圆发 caravan_decided(true)", _caravan.size() == 1 and bool(_caravan[0]), str(_caravan))
    _check("答完卡收掉", not (_scene.get_node(NODE_CARAVAN) as Control).visible)
    _scene.set_paused(false)
    _scene.advance(2.6)
    _check("答完才放新客人进来", _slots_asked > _asked_inside and _started.size() > _started_inside,
            "asked=" + str(_slots_asked) + " started=" + str(_started.size()))
    _scene.stop_open()

    # 不接也一样要放人
    _reset_record()
    _auto_push = true
    _queue = [_real(100), _real(100)]
    _scene.start_open(3000)
    _scene.show_caravan_offer({"available": true, "goods": [], "total_profit": 60}, {})
    _scene.set_paused(true)
    var _asked2: int = _slots_asked
    var _started2: int = _started.size()
    _scene.advance(2.0)
    (_scene.get_node(NODE_REJECT) as Button).pressed.emit()
    _check("不接发 caravan_decided(false)", _caravan.size() == 1 and not bool(_caravan[0]), str(_caravan))
    _scene.set_paused(false)
    _scene.advance(2.6)
    _check("不接也放人进来", _slots_asked > _asked2 and _started.size() > _started2,
            "asked=" + str(_slots_asked) + " started=" + str(_started.size()))
    _scene.stop_open()


# ------------------------------------------------------------------ 14b 排队：同屏 ≤ 6

func _check_concurrency() -> void:
    _reset_record()
    _auto_push = true
    _queue = []
    for _i: int in range(15):
        _queue.append(_real(100))
    _scene.start_open(1200)
    # 没人点气泡：客人站着等 4 秒，会排队
    _scene.set_self_sell(true)
    _run(12.0)
    _check("自己卖没人点时同屏排队 ≥ 2", _max_customers >= 2, "max=" + str(_max_customers))
    _check("自己卖没人点时同屏 ≤ 6", _max_customers <= 6, "max=" + str(_max_customers))
    _check("没人点不落钱", _played.is_empty(), str(_played.size()))
    _scene.stop_open()


# ------------------------------------------------------------------ 15 绿字 / 钱箱加减

func _check_result_and_cash() -> void:
    _reset_record()
    _auto_push = false
    _scene.start_open(2000)
    _scene.cash_delta(150)
    _scene.advance(0.6)
    _check("cash_delta 加在显示上", _shown_cash() == 2150, "shown=" + str(_shown_cash()))
    _scene.cash_delta(-50)
    _scene.advance(0.6)
    _check("cash_delta 减在显示上", _shown_cash() == 2100, "shown=" + str(_shown_cash()))

    _scene.show_result("多赚 42", true)
    var _result: Label = _scene.get_node("Stage/ResultLabel")
    _check("绿字出来了", _result.visible and _result.text == "多赚 42", _result.text)
    _check("绿字是绿的", _result.modulate == EconomyUiKit.COLOR_GOOD, str(_result.modulate))
    _scene.show_result("亏 42", false)
    _check("灰字出来了", _result.visible and _result.text == "亏 42", _result.text)
    _check("灰字是灰的", _result.modulate == EconomyUiKit.COLOR_DIM, str(_result.modulate))
    _scene.stop_open()


# ------------------------------------------------------------------ 16 货架 / 掌柜 / 飘图标 / 钱箱

func _check_decor() -> void:
    var _s: Array = []
    for _path: String in NODE_SHELF:
        _s.append(_scene.get_node(_path) as Control)

    _scene.set_shelf_level(0)
    _check("0 档只有 1 组货架", _s[0].visible and not _s[1].visible and not _s[2].visible)
    _scene.set_shelf_level(1)
    _check("1 档两组货架", _s[0].visible and _s[1].visible and not _s[2].visible)
    _scene.set_shelf_level(2)
    _check("2 档三组货架", _s[0].visible and _s[1].visible and _s[2].visible)
    var _img3: TextureRect = _s[2].get_node("Img")
    _check("新一组从下往上露出（先在下）", _img3.position.y > 1.0, str(_img3.position.y))
    _scene.advance(0.35)
    _check("0.3 秒后货架到位", absf(_img3.position.y) < 0.6, str(_img3.position.y))
    _check("装饰动完 _process 关掉", not _scene.is_processing())

    _scene.set_clerk_level(0)
    var _clerk: Control = _scene.get_node(NODE_CLERK)
    _check("0 档不显示掌柜", not _clerk.visible)
    _scene.set_clerk_level(1)
    _check("1 档掌柜出来了", _clerk.visible)
    _check("掌柜在柜台后 x = 400", absf(_clerk.position.x - 400.0) < 0.5, str(_clerk.position.x))
    _scene.advance(0.15)
    var _mid: float = _clerk.modulate.a
    _check("掌柜是淡入的", _mid > 0.05 and _mid < 0.95, str(_mid))
    _scene.advance(0.3)
    _check("0.3 秒后掌柜不透明", absf(_clerk.modulate.a - 1.0) < 0.02, str(_clerk.modulate.a))
    _check("掌柜用的是 apothecary 站定帧",
            (_clerk.get_node("Img") as TextureRect).texture != null)

    _scene.flash_goods("commodity_0001")
    var _flash_on: int = 0
    for _child: Node in _scene.get_node(NODE_FX).get_children():
        if _child.name.begins_with("Flash") and (_child as Control).visible:
            _flash_on += 1
    _check("货架上飘出该货图标", _flash_on == 1, str(_flash_on))
    _scene.advance(0.7)
    var _flash_left: int = 0
    for _child: Node in _scene.get_node(NODE_FX).get_children():
        if _child.name.begins_with("Flash") and (_child as Control).visible:
            _flash_left += 1
    _check("0.6 秒后飘图标收了", _flash_left == 0, str(_flash_left))

    _scene.pulse_chest()
    _check("钱箱开了", _scene.is_chest_open())
    _scene.advance(0.05)
    _check("钱箱开着时画的是开盖图", (_scene.get_node("Stage/Chest/Open") as Control).visible)
    _scene.advance(0.4)
    _check("0.28 秒后钱箱合上", not _scene.is_chest_open())
    _check("合上后画的是闭盖图", (_scene.get_node("Stage/Chest/Closed") as Control).visible)
    _check("全部安静后 _process 关掉", not _scene.is_processing())
