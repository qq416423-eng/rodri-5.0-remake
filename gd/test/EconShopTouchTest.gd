# 第十八轮：货铺界面触控回归测试
#
# 查四件事（都是玩家真能碰到的）：
#   1. 进货铺再关掉，布告栏那些按钮要回来（$InfoRoot 的透明度要恢复）
#   2. 货铺开着时面板外面点一下，不能点到下面看不见的东西
#   3. 件数小框要有看得见的「取消」，点了不能动货
#   4. 点掌柜的货不能弹一个没有按钮的小框
#
# 触控用 InputEventScreenTouch 真发（工程没关 emulate_mouse_from_touch，和真机一条路）。
#
# 跑法：
#   cd /root/workspace/rodri-5.0-remake && timeout 600 flock -w 600 /tmp/r16-godot.lock \
#     env GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path . res://tscn/test/EconShopTouchTest.tscn
extends Control

const ENTER_SCENE: PackedScene = preload("res://tscn/game/interface/ws/LocationEnterInterface.tscn")
const CITY_PLANFORM_SCENE: PackedScene = preload("res://tscn/game/mwBuild/city/planform/MWCity0001.tscn")
const CITY: String = "MWCity0001"
const FADE_WAIT: float = 0.4

var _pass: int = 0
var _fail: int = 0
var _enter: LocationEnterInterface = null
var _planform: MWLocationPlanformBase = null
var _shop: EconomyShopInterface = null
var _spy: Control = null
var _spy_hits: int = 0
var _entry_signal_types: Array = []


func _ready() -> void:
    _setup_data()
    # headless 下窗口默认是正方形（1408×1408），这里按游戏实际视口 1408×704 跑
    get_window().size = Vector2i(1408, 704)
    await get_tree().process_frame
    await get_tree().process_frame
    # 第一个用例不垫探针挡板（挡板会盖住布告栏按钮，验不了触控通路）
    await _build_enter(false)
    if _enter == null or _shop == null:
        print("ECON_SHOP_TOUCH_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    await _test_tap_harness()
    await _fresh_enter()
    await _test_close_restores_info()
    await _fresh_enter()
    await _test_leave_while_open_restores_info()
    await _fresh_enter()
    await _test_panel_blocks_outside_taps()
    await _fresh_enter()
    await _test_popup_has_cancel()
    await _fresh_enter()
    await _test_clerk_goods_no_empty_popup()
    await _fresh_enter()
    await _test_touch_close_button()
    await _fresh_enter()
    await _test_popup_during_show()

    print("ECON_SHOP_TOUCH_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


# ------------------------------------------------------------------ 断言与小工具

func _check(_name: String, _ok: bool, _detail: String = "") -> void:
    if _ok:
        _pass += 1
        print("PASS ", _name, " ", _detail)
    else:
        _fail += 1
        print("FAIL ", _name, " ", _detail)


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


func _find_card(_planform: MWLocationPlanformBase, _type: String) -> LocationCard:
    for _card in _planform.location_card_list_node.h_box_container_node.get_children():
        if _card is LocationCard and (_card as LocationCard).get_type() == _type:
            return _card as LocationCard
    return null


func _find_cell(_grid: GridContainer, _goods_uid: String) -> EconomyShopGoodsCell:
    for _child in _grid.get_children():
        if _child is EconomyShopGoodsCell and (_child as EconomyShopGoodsCell).get_uid() == _goods_uid:
            return _child as EconomyShopGoodsCell
    return null


func _find_button_by_text(_node: Node, _text: String) -> Button:
    if _node is Button and (_node as Button).text == _text:
        return _node as Button
    for _child in _node.get_children():
        var _found: Button = _find_button_by_text(_child, _text)
        if _found != null:
            return _found
    return null


func _get_bag_count(_goods_uid: String) -> int:
    return LocationUtils.get_goods_count(WSData.get_player_goods(), _goods_uid)


func _on_enter_city_location(_node: LocationCard) -> void:
    _entry_signal_types.append(_node.get_type())


func _on_spy_gui_input(_event: InputEvent) -> void:
    var _mb: InputEventMouseButton = _event as InputEventMouseButton
    if _mb != null and _mb.pressed and _mb.button_index == MOUSE_BUTTON_LEFT:
        _spy_hits += 1


# ------------------------------------------------------------------ 搭台

# 每个用例一套新据点界面（离开据点那条路会把底板清掉，旧的就不能用了）
func _fresh_enter(_with_spy: bool = true) -> void:
    if _enter != null and is_instance_valid(_enter):
        _enter.queue_free()
        await get_tree().process_frame
        await get_tree().process_frame
    _enter = null
    _planform = null
    _shop = null
    _spy = null
    _entry_signal_types.clear()
    _spy_hits = 0
    await _build_enter(_with_spy)


# 触控这条路本身通不通：据点界面上点布告栏按钮，布告栏必须开
func _test_tap_harness() -> void:
    await _wait(FADE_WAIT)
    var _center: Vector2 = _enter.bounty_button_node.get_global_rect().get_center()
    await _tap(_center)
    _check(
        "触控点布告栏按钮能开布告栏（触控通路正面对照）",
        _enter.bounty_board_interface_node.visible,
        str(_center)
    )
    _enter.bounty_board_interface_node.hide()
    await get_tree().process_frame


func _build_enter(_with_spy: bool = true) -> void:
    _enter = ENTER_SCENE.instantiate()
    add_child(_enter)
    # 真机上整条界面链挂在 CanvasLayer（process_mode = ALWAYS）下；这里照做，
    # 否则树一暂停按钮就全点不动，和真机不是一回事
    _enter.process_mode = Node.PROCESS_MODE_ALWAYS
    await get_tree().process_frame
    _enter.location_code = CITY

    # 城市底板照 init() 里那样挂上去
    _planform = CITY_PLANFORM_SCENE.instantiate()
    _enter.platform_root_node.add_child(_planform)
    _planform.enter_city_location.connect(_enter._on_mw_location_planform_base_enter_city_location)
    _enter.current_node = _planform
    _planform.init_button(CITY)
    _enter.enter_city_location.connect(_on_enter_city_location)
    await get_tree().process_frame
    _enter._econ_place_bounty_button()
    _enter._econ_place_gift_button()
    _shop = _enter.shop_interface_node
    if _shop == null or not _with_spy:
        return

    # 探针：一块整屏挡板，直接垫在货铺界面下面。
    # 货铺开着时面板外点一下，如果穿过货铺界面打到下面，就一定会打到它。
    _spy = Control.new()
    _spy.name = "TouchSpy"
    _spy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _spy.mouse_filter = Control.MOUSE_FILTER_STOP
    _spy.gui_input.connect(_on_spy_gui_input)
    var _full_root: Control = _shop.get_parent()
    _full_root.add_child(_spy)
    _full_root.move_child(_spy, _shop.get_index())
    await get_tree().process_frame


func _open_shop_by_card() -> void:
    var _card: LocationCard = _find_card(_planform, LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP)
    if _card == null:
        return
    _planform.location_card_list_node.choose_sign.emit(_card)
    await get_tree().process_frame


# ------------------------------------------------------------------ 1. 关货铺后布告栏要回来

func _test_close_restores_info() -> void:
    await _open_shop_by_card()
    await _wait(FADE_WAIT)
    _check("进货铺后货铺界面开着", _shop.visible)
    _check(
        "进货铺后 $InfoRoot 淡出",
        is_equal_approx(_enter.info_root_node.modulate.a, 0.0),
        "a=" + str(_enter.info_root_node.modulate.a)
    )

    _shop.close_panel()
    await _wait(FADE_WAIT)
    _check("关货铺后货铺界面收起", not _shop.visible)
    _check(
        "关货铺后 $InfoRoot 恢复不透明",
        is_equal_approx(_enter.info_root_node.modulate.a, 1.0),
        "a=" + str(_enter.info_root_node.modulate.a)
    )
    _check(
        "关货铺后地点卡回来",
        is_equal_approx(_planform.location_card_list_node.modulate.a, 1.0),
        "a=" + str(_planform.location_card_list_node.modulate.a)
    )

    # 布告栏按钮真点得开（不只是「不透明」）
    _enter.bounty_button_node.pressed.emit()
    await get_tree().process_frame
    _check("关货铺后布告栏按钮点得开", _enter.bounty_board_interface_node.visible)
    _enter.bounty_board_interface_node.hide()
    await get_tree().process_frame


# 货铺开着时直接离开据点：下次进来布告栏也得在
func _test_leave_while_open_restores_info() -> void:
    await _open_shop_by_card()
    await _wait(FADE_WAIT)
    _check("进货铺后货铺界面开着（离开用例）", _shop.visible)

    _enter.chide()
    await get_tree().process_frame
    _check("离开据点时货铺界面跟着收起", not _shop.visible)

    _enter.show()
    await get_tree().process_frame
    _check(
        "再进据点时 $InfoRoot 是恢复的",
        is_equal_approx(_enter.info_root_node.modulate.a, 1.0),
        "a=" + str(_enter.info_root_node.modulate.a)
    )
    _enter.hide()
    await get_tree().process_frame


# ------------------------------------------------------------------ 2. 面板外点不到下面

func _test_panel_blocks_outside_taps() -> void:
    await _open_shop_by_card()
    await _wait(FADE_WAIT)
    _entry_signal_types.clear()
    _spy_hits = 0
    var _panel_rect: Rect2 = _shop.panel_node.get_global_rect()
    var _view: Rect2 = get_viewport_rect()
    var _bounty_rect: Rect2 = _enter.bounty_button_node.get_global_rect()
    print("PROBE viewport=", _view, " panel=", _panel_rect, " bounty=", _bounty_rect)

    var _points: Array = [
        Vector2(20, 12),
        Vector2(_view.size.x - 20, 12),
        Vector2(20, _view.size.y - 12),
        Vector2(_view.size.x - 20, _view.size.y - 12),
    ]
    for _p: Vector2 in _points:
        if _panel_rect.has_point(_p):
            continue
        var _before: int = _spy_hits
        await _tap(_p)
        _check(
            "面板外点一下被货铺界面挡住 " + str(_p),
            _spy_hits == _before and _shop.visible,
            "穿透=" + str(_spy_hits - _before)
        )

    # 布告栏按钮：货铺开着时它已经淡出了，不能被点开
    var _bounty_center: Vector2 = _bounty_rect.get_center()
    if not _panel_rect.has_point(_bounty_center):
        await _tap(_bounty_center)
        _check(
            "货铺开着时点不到下面的布告栏按钮",
            not _enter.bounty_board_interface_node.visible
        )
    else:
        print("PROBE 布告栏按钮整个在面板下面，跳过这一下")

    # 机制：货铺界面根节点是全屏 STOP，面板外的点击被它吃掉（上面四下已经用真触控验过）
    _check(
        "货铺界面根节点挡住面板外的点击",
        _shop.mouse_filter == Control.MOUSE_FILTER_STOP,
        str(_shop.mouse_filter)
    )

    _shop.close_panel()
    await _wait(FADE_WAIT)


# ------------------------------------------------------------------ 3. 小框要有看得见的取消

func _test_popup_has_cancel() -> void:
    await _open_shop_by_card()
    await _wait(FADE_WAIT)

    var _bag_uid: String = ""
    for _row in EconomyShopUtils.get_bag_goods_view(CITY):
        if _row is Dictionary and str(_row.get("uid", "")) != "":
            _bag_uid = str(_row.get("uid", ""))
            break
    var _cell: EconomyShopGoodsCell = _find_cell(_shop.bag_grid_node, _bag_uid)
    _check("背包里有货格（测试前提）", _cell != null, _bag_uid)
    if _cell == null:
        _shop.close_panel()
        await _wait(FADE_WAIT)
        return

    _cell.cell_pressed.emit(_bag_uid)
    await get_tree().process_frame
    _check("点背包格弹出小框", _shop.popup_root_node.visible)

    var _cancel: Button = _find_button_by_text(_shop._popup_node, EconomyShopTextConstants.BTN_CANCEL)
    _check(
        "小框里有看得见的「取消」按钮",
        _cancel != null and _cancel.is_visible_in_tree(),
        str(_cancel)
    )
    if _cancel != null:
        var _bag_before: int = _get_bag_count(_bag_uid)
        var _stock_before: int = int(EconomyShopUtils.get_summary(CITY).get("stock_count", 0))
        await _tap(_cancel.get_global_rect().get_center())
        _check("点「取消」小框收起", not _shop.popup_root_node.visible)
        _check("点「取消」背包没动", _get_bag_count(_bag_uid) == _bag_before)
        _check(
            "点「取消」货架没动",
            int(EconomyShopUtils.get_summary(CITY).get("stock_count", 0)) == _stock_before
        )
        _check("点「取消」没留下暂停记账", _shop._shop_card_open_map.is_empty())

    # 点小框外面也能取消（原来就有的做法，不能弄丢）
    _cell.cell_pressed.emit(_bag_uid)
    await get_tree().process_frame
    _check("再点背包格又弹出小框", _shop.popup_root_node.visible)
    var _frame_rect: Rect2 = _shop._popup_node.frame_node.get_global_rect()
    print("PROBE popup frame=", _frame_rect)
    await _tap(Vector2(20, 12))
    _check("点小框外面也能取消", not _shop.popup_root_node.visible)
    _check("点外面取消后没留下暂停记账", _shop._shop_card_open_map.is_empty())

    # 点框外、但正底下压着一格货的位置：按下关小框，抬起不应该把底下那格再点开
    var _under: Vector2 = Vector2.ZERO
    for _child in _shop.bag_grid_node.get_children():
        if _child is EconomyShopGoodsCell:
            var _center: Vector2 = (_child as Control).get_global_rect().get_center()
            if not _frame_rect.has_point(_center):
                _under = _center
                break
    if _under != Vector2.ZERO:
        _cell.cell_pressed.emit(_bag_uid)
        await get_tree().process_frame
        await _tap(_under)
        await _wait(0.1)
        _check(
            "点框外（底下压着货格）取消后不会把底下的货格再点开",
            not _shop.popup_root_node.visible, str(_under)
        )
        _check("点框外（底下压着货格）取消后记账为空", _shop._shop_card_open_map.is_empty())
    else:
        print("PROBE 没有落在小框外面的货格，跳过这一下")

    # 点框里的「摆 1」：背包少 1 件（证明点按钮不会被当成「点框外」）
    _cell.cell_pressed.emit(_bag_uid)
    await get_tree().process_frame
    _check("第三次点背包格又弹出小框", _shop.popup_root_node.visible)
    var _add_one: Button = _find_button_by_text(_shop._popup_node, EconomyShopTextConstants.BTN_ADD_ONE)
    _check("小框里有「摆 1」", _add_one != null)
    if _add_one != null:
        var _bag_before_add: int = _get_bag_count(_bag_uid)
        await _tap(_add_one.get_global_rect().get_center())
        _check(
            "点「摆 1」背包少 1 件",
            _get_bag_count(_bag_uid) == _bag_before_add - 1,
            str(_bag_before_add) + " -> " + str(_get_bag_count(_bag_uid))
        )
        _check("点「摆 1」小框收起", not _shop.popup_root_node.visible)
        _check("点「摆 1」没留下暂停记账", _shop._shop_card_open_map.is_empty())

    _shop.close_panel()
    await _wait(FADE_WAIT)


# ------------------------------------------------------------------ 4. 掌柜的货不弹空框

func _test_clerk_goods_no_empty_popup() -> void:
    await _open_shop_by_card()
    await _wait(FADE_WAIT)

    var _uid: String = ""
    for _row in EconomyShopUtils.get_goods_view(CITY):
        if not (_row is Dictionary):
            continue
        var _one: String = str(_row.get("uid", ""))
        if int(_row.get("player_count", 0)) <= 0 and _shop._get_clear_button_text(_one) == "":
            _uid = _one
            break
    _check("货架上有掌柜的货（测试前提）", _uid != "", _uid)
    if _uid == "":
        print("PROBE goods_view=", EconomyShopUtils.get_goods_view(CITY))
        _shop.close_panel()
        await _wait(FADE_WAIT)
        return

    var _cell: EconomyShopGoodsCell = _find_cell(_shop.shelf_grid_node, _uid)
    _check("货架上有这一格（测试前提）", _cell != null, _uid)
    if _cell == null:
        _shop.close_panel()
        await _wait(FADE_WAIT)
        return

    _cell.cell_pressed.emit(_uid)
    await get_tree().process_frame
    _check("点掌柜的货不弹没有按钮的小框", not _shop.popup_root_node.visible)
    _check(
        "底部写了原因",
        _shop.message_label_node.text != EconomyShopTextConstants.HINT_CASH,
        _shop.message_label_node.text
    )
    _check("没留下暂停记账", _shop._shop_card_open_map.is_empty())

    _shop.close_panel()
    await _wait(FADE_WAIT)


# ------------------------------------------------------------------ 5. 正面对照：触控点「关闭」关得掉

func _test_touch_close_button() -> void:
    await _open_shop_by_card()
    await _wait(FADE_WAIT)
    var _close: Button = _shop.close_button_node
    _check(
        "关闭按钮在面板里",
        _shop.panel_node.get_global_rect().encloses(_close.get_global_rect()),
        str(_close.get_global_rect())
    )
    await _tap(_close.get_global_rect().get_center())
    _check("触控点「关闭」能关掉货铺界面（正面对照）", not _shop.visible)
    await _wait(FADE_WAIT)
    _check(
        "触控关掉后 $InfoRoot 恢复不透明",
        is_equal_approx(_enter.info_root_node.modulate.a, 1.0),
        "a=" + str(_enter.info_root_node.modulate.a)
    )


# ------------------------------------------------------------------ 6. 开张中弹小框：点外面取消后世界要恢复

func _test_popup_during_show() -> void:
    await _open_shop_by_card()
    await _wait(FADE_WAIT)
    var _can: Dictionary = EconomyShopKeepUtils.can_open(CITY)
    _check("这家铺子能开张（测试前提）", bool(_can.get("ok", false)), str(_can))
    if not bool(_can.get("ok", false)):
        _shop.close_panel()
        await _wait(FADE_WAIT)
        return

    await _tap(_shop.open_button_node.get_global_rect().get_center())
    _check(
        "触控点「开张」开起来了",
        _shop._show_playing and not get_tree().paused,
        _shop.open_button_node.text
    )
    if not _shop._show_playing:
        _shop.close_panel()
        await _wait(FADE_WAIT)
        return

    # 等客人进来再点货格（让小框真的压在演出上面）
    await _wait(1.0)
    var _bag_uid: String = ""
    for _row in EconomyShopUtils.get_bag_goods_view(CITY):
        if _row is Dictionary and str(_row.get("uid", "")) != "":
            _bag_uid = str(_row.get("uid", ""))
            break
    var _cell: EconomyShopGoodsCell = _find_cell(_shop.bag_grid_node, _bag_uid)
    _check("开张中背包里有货格（测试前提）", _cell != null, _bag_uid)
    if _cell == null:
        _shop.close_panel()
        await _wait(FADE_WAIT)
        return

    _cell.cell_pressed.emit(_bag_uid)
    await get_tree().process_frame
    _check("开张中点背包格弹出小框", _shop.popup_root_node.visible)
    _check(
        "开张中小框开着时世界停住",
        get_tree().paused and _shop._shop_card_paused,
        "paused=" + str(get_tree().paused)
    )
    var _bag_before: int = _get_bag_count(_bag_uid)
    await _tap(Vector2(20, 12))
    _check("开张中点框外取消：小框收起", not _shop.popup_root_node.visible)
    _check(
        "开张中点框外取消：世界恢复",
        not get_tree().paused and not _shop._shop_card_paused,
        "paused=" + str(get_tree().paused)
    )
    _check("开张中点框外取消：记账为空", _shop._shop_card_open_map.is_empty())
    _check("开张中点框外取消：背包没动", _get_bag_count(_bag_uid) == _bag_before)

    _shop.close_panel()
    await _wait(FADE_WAIT)
    _check("关面板后世界没停在暂停", not get_tree().paused)


# ------------------------------------------------------------------ 数据

func _setup_data() -> void:
    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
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
    ]
    # 开一家货铺：存够钱箱、雇个新手伙计、自己摆点货、再让掌柜进一天货（货架上就有掌柜的货了）
    EconomyShopUtils.rent(CITY)
    EconomyShopUtils.deposit(CITY, 20000)
    EconomyShopUtils.hire_clerk(CITY, 1)
    EconomyShopUtils.add_goods(CITY, "commodity_0001", 2)
    EconomyShopUtils.set_allow_restock(CITY, true)
    var _shop_data: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    if not _shop_data.is_empty() and not _city_data.is_empty():
        EconomyShopUtils._restock_one_day(CITY, _shop_data, _city_data, 1)
    print("PROBE goods_view=", EconomyShopUtils.get_goods_view(CITY))
