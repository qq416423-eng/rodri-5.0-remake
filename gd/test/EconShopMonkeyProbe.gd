# 第十八轮：货铺乱点探针（随机触控，找「点一下之后什么都点不了」的状态）
#
# 每一轮：开货铺 →（能开张就开张）→ 随机触控 12 下 → 然后必须还能
#   把弹层逐个收掉（小框 / 确认框 / 押价窗 / 包圆卡 / 金额条）→ 树不能停在暂停
#   → 点得到「关闭」→ 关掉后 $InfoRoot 恢复不透明。
# 任何一步做不到就算「卡住」，打印这一轮的操作序列。
#
# 跑法：
#   cd /root/workspace/rodri-5.0-remake && timeout 900 flock -w 600 /tmp/r16-godot.lock \
#     env GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path . res://tscn/test/EconShopMonkeyProbe.tscn
extends Control

const ENTER_SCENE: PackedScene = preload("res://tscn/game/interface/ws/LocationEnterInterface.tscn")
const CITY_PLANFORM_SCENE: PackedScene = preload("res://tscn/game/mwBuild/city/planform/MWCity0001.tscn")
const CITY: String = "MWCity0001"
const SEEDS: Array = [11, 22, 33, 44, 55, 66]
const ROUNDS: int = 20
const TAPS: int = 12
const HISTORY_MAX: int = 60

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _enter: LocationEnterInterface = null
var _planform: MWLocationPlanformBase = null
var _shop: EconomyShopInterface = null
var _history: Array = []
var _rounds_ok: int = 0
var _rounds_stuck: int = 0
var _shows_started: int = 0
var _stuck_reasons: Array = []
var _tap_count: int = 0
var _want_clerk: bool = true


func _ready() -> void:
    _setup_data()
    get_window().size = Vector2i(1408, 704)
    await get_tree().process_frame
    await get_tree().process_frame

    for _seed: int in SEEDS:
        _rng.seed = _seed
        await _build_enter()
        if _enter == null or _shop == null:
            print("ECON_SHOP_MONKEY rounds_ok=", _rounds_ok, " rounds_stuck=", _rounds_stuck + 1)
            get_tree().quit(1)
            return
        var _failed: bool = false
        for _round: int in range(ROUNDS):
            var _ok: bool = await _one_round(_seed, _round)
            if not _ok:
                _failed = true
                break
        if _failed:
            await _cleanup_after_fail()

    print(
        "ECON_SHOP_MONKEY rounds_ok=", _rounds_ok, " rounds_stuck=", _rounds_stuck,
        " shows=", _shows_started, " taps=", _tap_count, " stuck=", _stuck_reasons
    )
    get_tree().quit(1 if _rounds_stuck > 0 else 0)


# ------------------------------------------------------------------ 一轮

func _one_round(_seed: int, _round: int) -> bool:
    _history.clear()
    _log("== seed=%d round=%d" % [_seed, _round])

    # 上一轮万一把铺子退了：先重新租上
    if not EconomyShopUtils.has_shop(CITY):
        EconomyShopUtils.rent(CITY)
        EconomyShopUtils.deposit(CITY, 100000)
    await _open_shop_by_card()
    if not _shop.visible:
        return _fail("货铺界面没开起来")
    await _wait(0.3)

    # 奇数轮掌柜在岗（自动卖，可能出押价窗 / 包圆卡），偶数轮掌柜停工（气泡要自己点）
    _want_clerk = _round % 2 == 1
    _set_clerk_working(_want_clerk)
    await _try_start_show()

    for _i: int in range(TAPS):
        await _random_tap()
        await _wait(_rng.randf_range(0.0, 0.25))
        if _hard_stuck():
            return _fail("乱点中途就卡住了：" + _state())

    var _ok: bool = await _dismiss_all()
    if not _ok:
        return false
    _rounds_ok += 1
    return true


# 一轮卡住之后：把这一套据点界面拆掉、树放开、这一场收掉，别把烂摊子带给下一组种子
func _cleanup_after_fail() -> void:
    if _enter != null and is_instance_valid(_enter):
        _enter.queue_free()
        await get_tree().process_frame
        await get_tree().process_frame
    _enter = null
    _planform = null
    _shop = null
    get_tree().paused = false
    EconomyShopKeepUtils.end_session(CITY)


# 乱点过程中随时查：树停着却没卡片可答、记账里有卡片但屏幕上没有、小框显示着却说自己没开
func _hard_stuck() -> bool:
    if get_tree().paused and not _any_card_open():
        return true
    if _shop.visible and not _shop._shop_card_open_map.is_empty() and not _any_card_open():
        return true
    if _shop.popup_root_node.visible and not _shop._popup_node._is_open:
        return true
    return false


func _any_card_open() -> bool:
    return (
        _shop.popup_root_node.visible
        or _shop.confirm_box_node.visible
        or _shop.stage_node.is_haggle_open()
        or _shop.stage_node.is_caravan_open()
    )


# 把弹层逐个收掉，再点「关闭」，再查 $InfoRoot。做不到返回 false（已记为卡住）
func _dismiss_all() -> bool:
    # 1. 小框：点框外；不行再点「取消」
    if _shop.popup_root_node.visible:
        _log("dismiss 小框：点框外")
        await _tap(Vector2(20, 12))
        if _shop.popup_root_node.visible:
            var _cancel: Button = _find_button_by_text(_shop._popup_node, EconomyShopTextConstants.BTN_CANCEL)
            if _cancel != null:
                _log("dismiss 小框：点「取消」")
                await _tap(_cancel.get_global_rect().get_center())
        if _shop.popup_root_node.visible:
            return _fail("小框关不掉")

    # 2. 确认框：点「再想想」
    if _shop.confirm_box_node.visible:
        _log("dismiss 确认框：点「再想想」")
        var _cancel_button = _shop.confirm_box_node.cancel_button_node
        # 确认框按钮是 CommonButton：真时间 150 毫秒内连点会被吞（防连点）。
        # 探针固定帧率跑得比真机快得多，上一下刚点过这里的话先按真实时间等过冷却。
        var _cooldown: int = int(SystemConfig.BUTTON_COOLDOWN_TIME)
        var _since_press: int = Time.get_ticks_msec() - int(_cancel_button.last_pressed_time)
        if _since_press < _cooldown + 60:
            OS.delay_msec(_cooldown + 60 - _since_press)
        await _tap(_cancel_button.get_global_rect().get_center())
        if _shop.confirm_box_node.visible:
            return _fail(
                "确认框关不掉（距上次按下 %d 毫秒，冷却 %d）"
                % [Time.get_ticks_msec() - int(_cancel_button.last_pressed_time), _cooldown]
            )

    # 3. 押价窗：等它自己超时（最多 3 秒），不行再点按钮
    var _waited: float = 0.0
    while _shop.stage_node.is_haggle_open() and _waited < 3.0:
        await _wait(0.1)
        _waited += 0.1
    if _shop.stage_node.is_haggle_open():
        _log("dismiss 押价窗：点按钮")
        await _tap(_shop.stage_node.haggle_button_node.get_global_rect().get_center())
        if _shop.stage_node.is_haggle_open():
            return _fail("押价窗关不掉")

    # 4. 包圆卡：点「不接」
    if _shop.stage_node.is_caravan_open():
        _log("dismiss 包圆卡：点「不接」")
        await _tap(_shop.stage_node.caravan_reject_node.get_global_rect().get_center())
        if _shop.stage_node.is_caravan_open():
            return _fail("包圆卡关不掉")

    # 5. 金额条：点「取消」
    if _shop.amount_box_node.visible:
        _log("dismiss 金额条：点「取消」")
        await _tap(_shop.amount_cancel_button_node.get_global_rect().get_center())
        if _shop.amount_box_node.visible:
            return _fail("金额条关不掉")

    # 6. 弹层都收了，树不能还暂停着
    if get_tree().paused:
        return _fail("弹层都收了，树还停在暂停")

    # 7. 关闭按钮
    if _shop.visible:
        _log("dismiss 面板：点「关闭」")
        await _tap(_shop.close_button_node.get_global_rect().get_center())
        if _shop.visible:
            return _fail("关闭按钮没反应")

    # 8. 关掉后 $InfoRoot 要恢复；树不能停在暂停
    await _wait(0.4)
    if not is_equal_approx(_enter.info_root_node.modulate.a, 1.0):
        return _fail("关面板后 $InfoRoot 没恢复 a=" + str(_enter.info_root_node.modulate.a))
    if get_tree().paused:
        return _fail("关面板后树还停在暂停")
    return true


# ------------------------------------------------------------------ 随机触控

func _random_tap() -> void:
    var _pos: Vector2 = Vector2.ZERO
    var _roll: float = _rng.randf()
    if not _shop.visible:
        # 面板已经关了：多半点「货铺」卡重开，偶尔点屏幕边
        if _roll < 0.7:
            var _card: LocationCard = _find_card(LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP)
            _pos = _card.get_global_rect().get_center() if _card != null else Vector2(20, 12)
        else:
            _pos = _margin_point()
    elif _roll < 0.45:
        # 面板上（和弹层里）看得见的按钮
        var _buttons: Array = []
        _collect_buttons(_shop, _buttons)
        if _buttons.is_empty():
            _pos = _panel_point()
        else:
            var _button: Control = _buttons[_rng.randi() % _buttons.size()]
            _pos = _button.get_global_rect().get_center()
    elif _roll < 0.65:
        # 货格
        var _cells: Array = []
        _collect_cells(_shop, _cells)
        if _cells.is_empty():
            _pos = _panel_point()
        else:
            var _cell: Control = _cells[_rng.randi() % _cells.size()]
            _pos = _cell.get_global_rect().get_center()
    elif _roll < 0.85:
        # 铺面里随机一点（顾客、气泡、押价窗、包圆卡都在这一块）
        var _stage_rect: Rect2 = _shop.stage_node.get_global_rect()
        _pos = Vector2(
            _stage_rect.position.x + _rng.randf() * _stage_rect.size.x,
            _stage_rect.position.y + _rng.randf() * _stage_rect.size.y
        )
    elif _roll < 0.93:
        _pos = _panel_point()
    else:
        _pos = _margin_point()
    _log("tap " + str(_pos) + "  [" + _state() + "]")
    await _tap(_pos)
    _tap_count += 1
    _log("  => " + _state())


func _panel_point() -> Vector2:
    var _rect: Rect2 = _shop.panel_node.get_global_rect()
    return Vector2(
        _rect.position.x + _rng.randf() * _rect.size.x,
        _rect.position.y + _rng.randf() * _rect.size.y
    )


func _margin_point() -> Vector2:
    var _view: Rect2 = get_viewport_rect()
    var _side: int = _rng.randi() % 4
    if _side == 0:
        return Vector2(_rng.randf_range(0.0, 50.0), _rng.randf() * _view.size.y)
    if _side == 1:
        return Vector2(_rng.randf_range(_view.size.x - 50.0, _view.size.x), _rng.randf() * _view.size.y)
    if _side == 2:
        return Vector2(_rng.randf() * _view.size.x, _rng.randf_range(0.0, 24.0))
    return Vector2(_rng.randf() * _view.size.x, _rng.randf_range(_view.size.y - 24.0, _view.size.y))


func _collect_buttons(_node: Node, _out: Array) -> void:
    if _node is BaseButton and (_node as Control).is_visible_in_tree():
        _out.append(_node)
    for _child in _node.get_children():
        _collect_buttons(_child, _out)


func _collect_cells(_node: Node, _out: Array) -> void:
    if _node is EconomyShopGoodsCell and (_node as Control).is_visible_in_tree():
        _out.append(_node)
    for _child in _node.get_children():
        _collect_cells(_child, _out)


# ------------------------------------------------------------------ 小工具

func _wait(_seconds: float) -> void:
    await get_tree().create_timer(_seconds, true).timeout


## 真触控：按下再抬起（工程没关 emulate_mouse_from_touch，会转成鼠标左键）
func _tap(_pos: Vector2) -> void:
    var _down: InputEventScreenTouch = InputEventScreenTouch.new()
    _down.index = 0
    _down.pressed = true
    _down.position = _pos
    Input.parse_input_event(_down)
    await get_tree().process_frame
    var _up: InputEventScreenTouch = InputEventScreenTouch.new()
    _up.index = 0
    _up.pressed = false
    _up.position = _pos
    Input.parse_input_event(_up)
    await get_tree().process_frame
    await get_tree().process_frame


func _state() -> String:
    return (
        "panel=%s popup=%s confirm=%s haggle=%s caravan=%s amount=%s paused=%s show=%s map=%s rented=%s"
        % [
            str(_shop.visible),
            str(_shop.popup_root_node.visible),
            str(_shop.confirm_box_node.visible),
            str(_shop.stage_node.is_haggle_open()),
            str(_shop.stage_node.is_caravan_open()),
            str(_shop.amount_box_node.visible),
            str(get_tree().paused),
            str(_shop._show_playing),
            str(_shop._shop_card_open_map.keys()),
            str(EconomyShopUtils.has_shop(CITY)),
        ]
    )


func _log(_line: String) -> void:
    _history.append(_line)
    if _history.size() > HISTORY_MAX:
        _history.pop_front()


func _fail(_reason: String) -> bool:
    _rounds_stuck += 1
    _stuck_reasons.append(_reason)
    print("STUCK ", _reason, "  state=", _state())
    for _line: String in _history:
        print("  HIST ", _line)
    return false


func _find_card(_type: String) -> LocationCard:
    for _card in _planform.location_card_list_node.h_box_container_node.get_children():
        if _card is LocationCard and (_card as LocationCard).get_type() == _type:
            return _card as LocationCard
    return null


func _find_button_by_text(_node: Node, _text: String) -> Button:
    if _node is Button and (_node as Button).text == _text:
        return _node as Button
    for _child in _node.get_children():
        var _found: Button = _find_button_by_text(_child, _text)
        if _found != null:
            return _found
    return null


# ------------------------------------------------------------------ 搭台

func _build_enter() -> void:
    _enter = ENTER_SCENE.instantiate()
    add_child(_enter)
    # 真机上整条界面链挂在 CanvasLayer（process_mode = ALWAYS）下；这里照做，
    # 否则树一暂停按钮就全点不动，和真机不是一回事
    _enter.process_mode = Node.PROCESS_MODE_ALWAYS
    await get_tree().process_frame
    _enter.location_code = CITY

    _planform = CITY_PLANFORM_SCENE.instantiate()
    _enter.platform_root_node.add_child(_planform)
    _planform.enter_city_location.connect(_enter._on_mw_location_planform_base_enter_city_location)
    _enter.current_node = _planform
    _planform.init_button(CITY)
    await get_tree().process_frame
    _enter._econ_place_bounty_button()
    _enter._econ_place_gift_button()
    _shop = _enter.shop_interface_node


func _open_shop_by_card() -> void:
    var _card: LocationCard = _find_card(LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP)
    if _card == null:
        return
    _planform.location_card_list_node.choose_sign.emit(_card)
    await get_tree().process_frame


func _set_clerk_working(_working: bool) -> void:
    var _shop_data: Dictionary = EconomyShopUtils.get_shop(CITY)
    if not _shop_data.is_empty():
        _shop_data[EconomyShopConstants.FIELD_IS_WORKING] = _working


func _try_start_show() -> void:
    if not _shop.visible:
        return
    var _can: Dictionary = EconomyShopKeepUtils.can_open(CITY)
    if not bool(_can.get("ok", false)):
        _refresh_ledger()
        _can = EconomyShopKeepUtils.can_open(CITY)
    if not bool(_can.get("ok", false)):
        _log("开不了张：" + str(_can.get("reason", "")))
        return
    _shop.refresh()
    await _wait(0.05)
    await _tap(_shop.open_button_node.get_global_rect().get_center())
    if _shop._show_playing:
        _shows_started += 1
        # 开张那一刻可能扣工钱把掌柜弄停工：按这一轮想要的再摆一次
        _set_clerk_working(_want_clerk)
    _log("开张后 " + _state())



# 卖完了 / 没账本：补一天货再建一份账本，让下一轮还能开张
func _refresh_ledger() -> void:
    var _shop_data: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    if _shop_data.is_empty() or _city_data.is_empty():
        return
    EconomyShopUtils._clear_ledger(_shop_data)
    EconomyShopUtils._restock_one_day(CITY, _shop_data, _city_data, 1)
    EconomyShopUtils.build_day_ledger(CITY)


# ------------------------------------------------------------------ 数据

func _setup_data() -> void:
    WSData.player_data = {"money": 3000000, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = 41.0
    WSData.economy_data = {}
    WSLocationData.init_data()
    GlobalTempData.set_current_location_code(CITY)
    LocationUtils.handle_refresh_goods_and_money(WSLocationData.get_city_data(CITY))
    WSData.player_data["goods"] = [
        {"item": {"uid": "commodity_0001"}, "count": 6},
        {"item": {"uid": "commodity_0005"}, "count": 3},
        {"item": {"uid": "commodity_0013"}, "count": 4},
        {"item": {"uid": "commodity_0033"}, "count": 2},
        {"item": {"uid": "commodity_0016"}, "count": 3},
    ]
    # 开一家货铺：钱箱存够、雇金牌掌柜（3 档才会出包圆）、自己摆点货、再让掌柜进一天货
    EconomyShopUtils.rent(CITY)
    EconomyShopUtils.deposit(CITY, 300000)
    EconomyShopUtils.hire_clerk(CITY, 3)
    EconomyShopUtils.add_goods(CITY, "commodity_0001", 2)
    EconomyShopUtils.set_allow_restock(CITY, true)
    var _shop_data: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    if not _shop_data.is_empty() and not _city_data.is_empty():
        EconomyShopUtils._restock_one_day(CITY, _shop_data, _city_data, 1)
    print(
        "MONKEY setup clerk_level=", EconomyShopUtils.get_summary(CITY).get("clerk_level", 0),
        " stock=", EconomyShopUtils.get_summary(CITY).get("stock_count", 0),
        " can_open=", EconomyShopKeepUtils.can_open(CITY)
    )
