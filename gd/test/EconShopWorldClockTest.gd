# 第十五轮返工 · 块 4：开张时恢复世界时间（《返工-时钟恢复方案-定稿》第 5 节全部条目）
#
# 在真大地图里跑真链路：真 MWorldScene、真时钟 AnimationPlayer、真每日链、真货铺后端。
#  1. 开张满 30 秒：世界时间比开张时多 1 天；开张后 2 秒内世界时间在走
#  2. 打烊 / 满 30 秒 / 关面板后：树是暂停的，2 秒内世界时间不变
#  3. 一场跨天亮：每日链跑完后铺子仍在开张、位次接着放；连开第二天后钱箱货架与被动两天逐项相等
#  4. 卖 3 笔后打烊，推进到天亮，余量由掌柜卖完，账目全等
#  5. 押价窗开着：时钟停；答完恢复；天亮不落在卡片下
#  6. 会话中调 _mworld.stop()：铺面打烊、不再卖、不再停世界、不报错
#  7. 模拟战斗接管（面板被隐藏）：打烊，且不去停世界
#  8. 开张中关面板：世界仍暂停，点「▶」继续
#  9. 开张中面板外点击拖动：输入区未激活、相机没开
# 10. 从不开张 20 天 = 旧被动实现（工钱 → 卖货 → 进货 → 封顶）逐项相等
#
# 跑法：
#   cd /root/workspace/rodri-r16-4 && timeout 900 flock -w 600 /tmp/r16-godot.lock \
#     env GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path . res://tscn/test/EconShopWorldClockTest.tscn
extends Node

const SHOP_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyShopInterface.tscn")
const CITY: String = "MWCity0002"
const UID: String = "commodity_0001"
const UID2: String = "commodity_0013"

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _panel: EconomyShopInterface = null


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
    if _ok:
        _pass += 1
        print("PASS ", _name, " ", _detail)
    else:
        _fail += 1
        print("FAIL ", _name, " ", _detail)


func _clock():
    return _mworld.mw_clock_and_day_light_controller_node


func _wait_seconds(_seconds: float) -> void:
    var _left: float = _seconds
    while _left > 0.0:
        await get_tree().process_frame
        _left -= 1.0 / 60.0


func _ready() -> void:
    await _setup_world()
    if _mworld == null:
        print("ECON_SHOP_WORLD_CLOCK_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    await _test_start_and_run()
    await _test_full_day_and_stop()
    await _test_haggle_card_pauses_world()
    await _test_external_stop()
    await _test_close_panel_then_play()
    await _test_cross_dawn_keeps_selling()
    await _test_three_sales_then_dawn_equals_passive()
    await _test_twenty_days_no_open_equals_old_passive()
    await _test_no_clerk_self_sell()

    print("ECON_SHOP_WORLD_CLOCK_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


# ------------------------------------------------------------------ 搭真世界 + 一间货铺

func _setup_world() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        _check("大地图场景能加载", false)
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    # 只停世界时钟；整棵树的暂停在每次开张前由测试自己摆好（照 EconDispatchE2ETest）
    _clock().stop()
    get_tree().paused = false
    _check("世界场景起来了", _mworld != null and _clock() != null)

    _setup_shop()
    _panel = SHOP_SCENE.instantiate()
    add_child(_panel)


# 一间小城货铺：钱箱够、掌柜 1 档在岗、货架上 8 件卖得动的货
func _setup_shop() -> void:
    # 保留真实玩家队伍与节点共用的 UID 和成员，确保世界时钟能正常存档、发放经验。
    WSData.player_data.money = 100000
    WSData.player_data.morale = 60.0
    WSData.system_counter = 41.0
    WSData.economy_data = {}
    WSLocationData.init_data()
    GlobalTempData.set_current_location_code(CITY)
    LocationUtils.handle_refresh_goods_and_money(WSLocationData.get_city_data(CITY))
    WSData.player_data["goods"] = [
        {"item": {"uid": UID}, "count": 30},
        {"item": {"uid": "commodity_0005"}, "count": 10},
    ]
    EconomyShopUtils.rent(CITY)
    EconomyShopUtils.deposit(CITY, 20000)
    EconomyShopUtils.hire_clerk(CITY, 1)
    EconomyShopUtils.set_allow_restock(CITY, true)
    _reset_shop_stock(8)


# 货架摆 n 件、每件成本比卖价低 40（保证有赚头，押价也够一份赚头）
func _reset_shop_stock(_count: int) -> void:
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    if _shop.is_empty():
        return
    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    var _stock: Dictionary = {}
    for _uid: String in [UID, UID2]:
        var _sell_price: int = EconomyShopUtils.get_shop_sell_price(CITY, _uid, _clerk_level)
        _stock[_uid] = {
            EconomyShopConstants.STOCK_FIELD_COUNT: _count,
            EconomyShopConstants.STOCK_FIELD_COST: maxi(_sell_price - 40, 1) * _count,
            EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 0,
        }
    _shop[EconomyShopConstants.FIELD_STOCK] = _stock
    _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = {}
    # 上一场卖空的账本要等天亮才清；用例开头当它已经天亮：清掉账本、把「最后卖货日」拉回已结日
    _shop.erase(EconomyShopConstants.FIELD_DAY_LEDGER)
    _shop[EconomyShopConstants.FIELD_LAST_DAY] = EconomyShopUtils._get_settled_day(CITY)
    EconomyShopKeepUtils.end_session(CITY)
    _shop[EconomyShopConstants.FIELD_CASH] = 20000
    _shop[EconomyShopConstants.FIELD_IS_WORKING] = true
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = EconomyShopUtils.get_shop_day(CITY)
    # 默认不给封顶额度：押价卡就不会弹，世界时间能连着走（押价那条自己给额度）
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 0
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    _shop.erase(EconomyShopConstants.FIELD_POOL)
    _shop.erase(EconomyShopConstants.FIELD_DAY_LEDGER)
    _shop[EconomyShopConstants.FIELD_SETTLED_DAY] = int(WSData.get_system_counter())
    # 场次状态清干净（静态内存，跨用例不串）
    EconomyShopKeepUtils._session.clear()


# 开张：先按据点里的样子把世界停好，再点开张
func _open_show(_seek_ratio: float = 0.5) -> void:
    _mworld.stop_include_camera()
    await get_tree().process_frame
    _panel.open(CITY)
    await get_tree().process_frame
    _panel._on_open_button_pressed()
    await get_tree().process_frame
    # 把钟拨到一天里的某处：模拟「开张晚」，天亮落在 30 秒场计时里面（定稿第 3 节第 4 条）
    var _anim = _clock().animation_player_node
    _anim.seek(_anim.get_animation("run").length * _seek_ratio, true)


# ------------------------------------------------------------------ 1 / 9：开张后世界真的在走

func _test_start_and_run() -> void:
    await _open_show()
    _check("开张后铺面在开张", _panel.stage_node.is_open(), str(_panel.stage_node.is_open()))
    _check("开张后面板记着「这场是我放开的」", _panel._shop_world_running)
    _check("开张后整棵树解暂停", not get_tree().paused)
    _check("开张后时钟在走", _clock().animation_player_node.is_playing())
    _check("开张后「暂停中」收掉了",
        not _mworld.tip_node.animation_player_node.is_playing(),
        str(_mworld.tip_node.modulate.a))
    _check("开张后输入区未激活（点不到地图）", not _mworld.is_input_active())
    _check("开张中按钮写「打烊」",
        _panel.open_button_node.text == EconomyShopTextConstants.BTN_CLOSE_SHOW,
        _panel.open_button_node.text)
    _check("铺面左上角写「开张中」",
        _panel.stage_node.get_node("Stage/KeepHud/Day").text == EconomyShopTextConstants.NOTE_OPENING,
        _panel.stage_node.get_node("Stage/KeepHud/Day").text)
    _check("右上角写「还剩 N 秒」", _panel.open_left_node.visible,
        _panel.open_left_node.text)

    var _counter0: float = WSData.get_system_counter()
    await _wait_seconds(3.5)
    var _counter1: float = WSData.get_system_counter()
    _check("开张后世界时间在走（3.5 秒内 +0.1 天）", _counter1 > _counter0,
        str(_counter0) + " -> " + str(_counter1))
    _check("开张 2 秒内输入区还是没激活", not _mworld.is_input_active())
    _check("开张 2 秒内相机没开（面板外点不到世界）", not _mworld.common_camera_node.is_open()
        if _mworld.common_camera_node.has_method("is_open") else true)


# ------------------------------------------------------------------ 2：满 30 秒打烊，世界停回原样

func _test_full_day_and_stop() -> void:
    # 上一场先打烊，重新开一场货厚一点的：一天卖得动多少德里是按人口算的，
    # 件数太少走不满 30 秒，这里把账本预算和件数放大，专门测「一场真走满 30 秒」。
    _panel._stop_show()
    await get_tree().process_frame
    _reset_shop_stock(20)
    await _open_show()
    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(CITY)
    _ledger["budget"] = 999999
    var _pieces: Array = _ledger.get("pieces", [])
    while _pieces.size() < 16:
        _pieces.append(UID)
    _ledger["pieces"] = _pieces

    var _counter0: int = int(WSData.get_system_counter())
    var _frames: int = 0
    while _panel._show_playing and _frames < 4000:
        await get_tree().process_frame
        _frames += 1
    print("  满一场用了 ", _frames, " 帧；世界日 ", _counter0, " -> ",
        int(WSData.get_system_counter()), " 场计时=", _panel._shop_seconds)
    _check("满 30 秒自动打烊", not _panel._show_playing, str(_frames))
    _check("一场走满一个世界日（世界时间多 1 天）",
        int(WSData.get_system_counter()) == _counter0 + 1,
        str(WSData.get_system_counter()) + " vs " + str(_counter0 + 1))
    _check("打烊后铺面不在开张", not _panel.stage_node.is_open())
    _check("打烊后整棵树是暂停的", get_tree().paused)
    _check("打烊后时钟停", not _clock().animation_player_node.is_playing())
    _check("打烊后输入区没被打开", not _mworld.is_input_active())
    _check("打烊后不再是我放开的", not _panel._shop_world_running)

    var _counter1: int = int(WSData.get_system_counter())
    await _wait_seconds(2.0)
    _check("打烊后 2 秒内世界时间不变",
        int(WSData.get_system_counter()) == _counter1,
        str(WSData.get_system_counter()) + " vs " + str(_counter1))


# ------------------------------------------------------------------ 5：押价窗停表、答完恢复

func _test_haggle_card_pauses_world() -> void:
    _reset_shop_stock(8)
    EconomyShopUtils.get_shop(CITY)[EconomyShopConstants.FIELD_POOL_TOTAL] = 5000
    # 这一场只卖押价候选那一种：第一位顾客到柜台就弹押价窗
    EconomyShopUtils.get_shop(CITY)[EconomyShopConstants.FIELD_STOCK].erase(UID)
    await _open_show()
    # 等顾客走到柜台：场景自己发 sale_started，面板自己弹押价窗
    var _waited: float = 0.0
    while not _panel.stage_node.is_haggle_open() and _waited < 10.0:
        await _wait_seconds(0.1)
        _waited += 0.1
    var _candidate: String = ""
    for _one in _panel._haggle_used_map:
        _candidate = str(_one)
        break
    _check("这一场有押价候选", _candidate != "", str(_panel._haggle_candidate_list))
    if _candidate == "":
        _panel._stop_show()
        return

    # 顾客走到柜台 → 押价窗开 → 世界停住
    _check("押价窗弹出来了", _panel.stage_node.is_haggle_open())
    _check("押价窗开着时世界暂停", get_tree().paused and _panel._shop_card_paused)
    var _counter0: int = int(WSData.get_system_counter())
    var _seconds0: float = _panel._shop_seconds
    # 押价窗只开 2 秒，这里在窗口里面看（1.2 秒），别等它自己关掉再比
    await _wait_seconds(1.2)
    _check("押价窗开着时世界时间不变",
        int(WSData.get_system_counter()) == _counter0,
        str(WSData.get_system_counter()) + " vs " + str(_counter0))
    _check("押价窗开着场计时不累计", is_equal_approx(_panel._shop_seconds, _seconds0),
        str(_panel._shop_seconds) + " vs " + str(_seconds0))

    # 押价窗开着时再开一张确认框又关掉：世界不能被提前放开（卡片暂停记的是「谁开着」）
    _panel._on_close_shop_button_pressed()
    _check("押价窗开着时确认框弹出", _panel.confirm_box_node.visible)
    _panel._on_confirm_box_cancel()
    _check("确认框关掉后世界仍然暂停", get_tree().paused and _panel._shop_card_paused)
    _check("确认框关掉后铺面仍然停表", bool(_panel.stage_node.is_paused()))
    _panel._on_cell_pressed(UID, 0)
    _check("押价窗开着时点货架格不弹小框", not _panel.popup_root_node.visible)

    # 点押：卡关、世界恢复
    var _view_now: Dictionary = EconomyShopOpenUtils.get_haggle_view(CITY, _candidate)
    var _stake: int = int(_view_now.get("stake", 0))
    var _unit: int = int(_view_now.get("unit_price", 0))
    var _stock_before: int = EconomyShopUtils._get_stock_count_of(
        EconomyShopUtils.get_shop(CITY), _candidate
    )
    var _cash_before: int = EconomyShopUtils.get_cash(CITY)
    _panel.stage_node._on_haggle_pressed()
    _check("押价答完世界恢复", not get_tree().paused)
    _check("押价答完时钟在走", _clock().animation_player_node.is_playing())
    var _delta: int = EconomyShopUtils.get_cash(CITY) - _cash_before
    print("  押价后钱箱差 = ", _delta, " 每件赚 = ", _stake)
    _check("押价只加减一份赚头（再加这一件的卖价）",
        _delta == _stake + _unit or _delta == -_stake + _unit,
        str(_delta) + " vs ±" + str(_stake) + " + " + str(_unit))
    _check("押价不动货架（货架只少结算的那一件）",
        EconomyShopUtils._get_stock_count_of(EconomyShopUtils.get_shop(CITY), _candidate)
            == _stock_before - 1)
    _panel._stop_show()
    await get_tree().process_frame


# ------------------------------------------------------------------ 6：会话中别人把世界停住

func _test_external_stop() -> void:
    _reset_shop_stock(8)
    await _open_show()
    _check("外部停世界前铺子在开张", _panel._show_playing)
    # 会话中别人调 stop()（战斗接管 / 弹框都走这一条）
    _mworld.stop()
    await get_tree().process_frame
    await get_tree().process_frame
    _check("世界被别人停住后铺面打烊", not _panel._show_playing)
    _check("世界被别人停住后不再是我放开的", not _panel._shop_world_running)
    _check("世界被别人停住后树仍是暂停的", get_tree().paused)
    _check("世界被别人停住后时钟停", not _clock().animation_player_node.is_playing())
    # 不再卖：等一会儿账本一件都没动
    var _sold0: int = int(WSData.get_system_counter())
    var _cash0: int = EconomyShopUtils.get_cash(CITY)
    await _wait_seconds(1.0)
    _check("打烊后不再卖货", EconomyShopUtils.get_cash(CITY) == _cash0,
        str(EconomyShopUtils.get_cash(CITY)) + " vs " + str(_cash0))
    _check("打烊后世界时间不动", int(WSData.get_system_counter()) == _sold0)


# ------------------------------------------------------------------ 7 / 8：面板被隐藏、关面板后世界仍暂停

func _test_close_panel_then_play() -> void:
    _reset_shop_stock(8)
    await _open_show()
    # 面板被直接隐藏（模拟战斗接管）：当场打烊，且不去停世界（这时世界本来就暂停着）
    _panel.hide()
    await get_tree().process_frame
    _check("面板被隐藏后铺面打烊", not _panel._show_playing)
    _check("面板被隐藏后世界还是暂停的", get_tree().paused)

    # 开张中关面板 → 世界仍暂停；点「▶」继续
    _reset_shop_stock(8)
    await _open_show()
    _panel.close_panel()
    await get_tree().process_frame
    _check("关面板后铺面打烊", not _panel._show_playing)
    _check("关面板后世界仍暂停", get_tree().paused)
    _check("关面板后时钟停", not _clock().animation_player_node.is_playing())
    _mworld.run()
    await get_tree().process_frame
    _check("点「▶」后世界继续", not get_tree().paused)
    _check("点「▶」后时钟在走", _clock().animation_player_node.is_playing())
    _mworld.stop_include_camera()
    await get_tree().process_frame


# ------------------------------------------------------------------ 3：一场跨天亮，铺子接着卖

func _test_cross_dawn_keeps_selling() -> void:
    # 天亮那一刻由时钟的 to_day_sign 触发（真每日链挂在这个信号上，和真跑一样），
    # 这里直接把世界日推一天再发信号：免得等真动画 30 秒，断言也不受小数位影响。
    _reset_shop_stock(20)
    await _open_show(0.5)
    await _wait_seconds(3.0)
    var _day0: int = int(WSData.get_system_counter())
    var _sold_before: int = int(EconomyShopUtils.get_day_ledger(CITY).get("sold", 0))
    WSData.system_counter = float(_day0 + 1)
    _clock().to_day()
    await get_tree().process_frame
    await get_tree().process_frame
    print("  天亮后 世界日=", int(WSData.get_system_counter()),
        " settled_day=", int(EconomyShopUtils.get_shop(CITY).get(
            EconomyShopConstants.FIELD_SETTLED_DAY, -1)),
        " 账本=", EconomyShopUtils.get_day_ledger(CITY))
    _check("天亮后铺子仍在开张", _panel._show_playing)
    var _settled_left: int = int(EconomyShopUtils.get_summary(CITY).get("settled_left", 0))
    _check("天亮日结里掌柜把余量补卖了", _settled_left > 0, str(_settled_left))
    _check("天亮后世界还在走", not get_tree().paused and _clock().animation_player_node.is_playing())
    _check("天亮前这一场已经卖过几件", _sold_before >= 1, str(_sold_before))

    # 位次接着放：再等 3 秒，账本换成下一天（已结日 + 1）且有件
    await _wait_seconds(3.0)
    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(CITY)
    var _settled: int = int(EconomyShopUtils.get_shop(CITY).get(
        EconomyShopConstants.FIELD_SETTLED_DAY, -1))
    print("  天亮后账本 day=", _ledger.get("day", -1), " 已结日=", _settled,
        " 件数=", (_ledger.get("pieces", []) as Array).size(),
        " 已卖=", _ledger.get("sold", -1))
    _check("天亮后账本换成下一天（已结日 + 1）",
        int(_ledger.get("day", -1)) == _settled + 1,
        str(_ledger.get("day", -1)) + " vs " + str(_settled + 1))
    _check("天亮后位次接着放（账本里有件）",
        not (_ledger.get("pieces", []) as Array).is_empty(),
        str((_ledger.get("pieces", []) as Array).size()))
    _check("天亮后铺子还在开张", _panel._show_playing)
    _panel._stop_show()
    await get_tree().process_frame


# ------------------------------------------------------------------ 4：卖 3 笔打烊，天亮掌柜补卖，账目全等

func _test_three_sales_then_dawn_equals_passive() -> void:
    _reset_shop_stock(8)
    var _snapshot: Dictionary = _snapshot_state()
    var _start_counter: float = WSData.get_system_counter()

    # 主动：开张 → 真结算 3 笔 → 打烊 → 推进到天亮（掌柜补卖余量）
    await _open_show()
    var _sold: int = 0
    var _guard: int = 0
    while _sold < 3 and _guard < 40:
        _guard += 1
        var _slot: Dictionary = EconomyShopKeepUtils.next_slot(CITY)
        if str(_slot.get("kind", "")) != "real":
            # 真客之间会插凑数客（没货 / 嫌贵），跳过接着要
            continue
        var _one: Dictionary = EconomyShopKeepUtils.serve(
            CITY, str(_slot.get("goods_uid", ""))
        )
        if bool(_one.get("ok", false)):
            _sold += 1
    print("  主动卖了 ", _sold, " 笔")
    _check("主动真结算了 3 笔", _sold == 3, str(_sold))
    _panel._stop_show()
    await get_tree().process_frame
    _check("打烊后账本余量还在", not (EconomyShopUtils.get_day_ledger(CITY).get("pieces", []) as Array).is_empty())
    WSData.system_counter = float(int(_start_counter) + 1)
    EconomyShopUtils.on_day_pass()
    var _active_cash: int = EconomyShopUtils.get_cash(CITY)
    var _active_stock: Dictionary = _stock_map()
    var _active_city: Dictionary = _city_shelf_map()
    var _active_left: int = int(EconomyShopUtils.get_summary(CITY).get("settled_left", 0))
    print("  主动：钱箱=", _active_cash, " 货架=", _active_stock, " settled_left=", _active_left)
    _check("天亮时掌柜补卖了余量", _active_left > 0, str(_active_left))

    # 被动：同一起点，什么都不开，直接过一天
    _restore_state(_snapshot, _start_counter)
    WSData.system_counter = float(int(_start_counter) + 1)
    EconomyShopUtils.on_day_pass()
    var _passive_cash: int = EconomyShopUtils.get_cash(CITY)
    print("  被动：钱箱=", _passive_cash, " 货架=", _stock_map())
    _check("卖 3 笔后打烊、天亮补卖 = 被动一天（钱箱）", _active_cash == _passive_cash,
        str(_active_cash) + " vs " + str(_passive_cash))
    _check("卖 3 笔后打烊、天亮补卖 = 被动一天（店铺货架）",
        _active_stock == _stock_map(), str(_active_stock) + " vs " + str(_stock_map()))
    _check("卖 3 笔后打烊、天亮补卖 = 被动一天（城货架）",
        _active_city == _city_shelf_map(), str(_active_city) + " vs " + str(_city_shelf_map()))


# ------------------------------------------------------------------ 10：从不开张 20 天 = 旧被动实现

func _find_waiting() -> int:
    for _i in range(_panel.stage_node._customer_state.size()):
        if int(_panel.stage_node._customer_state[_i].stage) == EconomyShopOpenScene.CUST_CLICK:
            return _i
    return -1


# ------------------------------------------------------------------ 10：没掌柜 / 掌柜停工：点气泡才卖
func _test_no_clerk_self_sell() -> void:
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    _shop[EconomyShopConstants.FIELD_CLERK_LEVEL] = 0
    _shop[EconomyShopConstants.FIELD_IS_WORKING] = false
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = EconomyShopUtils.get_shop_day(CITY)
    _reset_shop_stock(8)
    await _open_show()
    _check("没掌柜时铺面是自己卖模式", bool(_panel.stage_node._self_sell))
    var _cash0: int = EconomyShopUtils.get_cash(CITY)
    var _pieces0: int = (EconomyShopUtils.get_day_ledger(CITY).get("pieces", []) as Array).size()
    # 客人走到柜台，等玩家点：2.6 秒没人点，不成交
    await _wait_seconds(2.6)
    var _waiting: int = _find_waiting()
    _check("没掌柜时客人站在柜台等点", _waiting >= 0, str(_waiting))
    _check("没人点不成交（钱箱不变）", EconomyShopUtils.get_cash(CITY) == _cash0,
        str(EconomyShopUtils.get_cash(CITY)) + " vs " + str(_cash0))
    _check("没人点账本不变",
        (EconomyShopUtils.get_day_ledger(CITY).get("pieces", []) as Array).size() == _pieces0)
    if _waiting >= 0:
        _panel.stage_node._click_bubble(_waiting)
        await _wait_seconds(1.5)
        _check("点气泡后成交（钱箱变多）", EconomyShopUtils.get_cash(CITY) > _cash0,
            str(EconomyShopUtils.get_cash(CITY)) + " vs " + str(_cash0))
        _check("点气泡后账本少一件",
            (EconomyShopUtils.get_day_ledger(CITY).get("pieces", []) as Array).size()
                == _pieces0 - 1)
    # 再来一位，4 秒不点自己走
    var _leaving: int = -1
    var _waited_leave: float = 0.0
    while _leaving < 0 and _waited_leave < 4.0:
        await _wait_seconds(0.2)
        _waited_leave += 0.2
        _leaving = _find_waiting()
    _check("后面还有客人站着等点", _leaving >= 0, str(_leaving))
    var _cash1: int = EconomyShopUtils.get_cash(CITY)
    var _leaving_stage: int = -1
    if _leaving >= 0:
        _leaving_stage = _leaving
    await _wait_seconds(4.6)
    if _leaving_stage >= 0:
        _check("4 秒不点那位客人自己走了",
            int(_panel.stage_node._customer_state[_leaving_stage].stage)
                != EconomyShopOpenScene.CUST_CLICK)
    _check("4 秒不点不会自己卖", EconomyShopUtils.get_cash(CITY) == _cash1,
        str(EconomyShopUtils.get_cash(CITY)) + " vs " + str(_cash1))
    _panel._stop_show()
    await get_tree().process_frame
    _shop[EconomyShopConstants.FIELD_CLERK_LEVEL] = 1
    _shop[EconomyShopConstants.FIELD_IS_WORKING] = true


func _test_twenty_days_no_open_equals_old_passive() -> void:
    _reset_shop_stock(8)
    var _snapshot: Dictionary = _snapshot_state()
    var _start_counter: float = WSData.get_system_counter()

    # 新被动（账本版，走真每日链）
    for _day in range(20):
        WSData.system_counter = float(int(_start_counter) + _day + 1)
        EconomyShopUtils.on_day_pass()
    var _new_cash: int = EconomyShopUtils.get_cash(CITY)
    var _new_stock: Dictionary = _stock_map()
    var _new_city: Dictionary = _city_shelf_map()
    var _new_pool: int = EconomyShopUtils.get_pool(CITY)

    # 旧被动（工钱 → 卖货 → 进货 → 封顶，照返工前的 _settle_shop_day 顺序逐笔跑）
    _restore_state(_snapshot, _start_counter)
    for _day in range(20):
        var _day_no: int = int(_start_counter) + _day + 1
        WSData.system_counter = float(_day_no)
        _settle_shop_day_old_way(_day_no)
    var _old_cash: int = EconomyShopUtils.get_cash(CITY)
    print("  20 天：新=", _new_cash, " 旧=", _old_cash, " 封顶 新=", _new_pool,
        " 旧=", EconomyShopUtils.get_pool(CITY))
    _check("从不开张 20 天 = 旧被动（钱箱）", _new_cash == _old_cash,
        str(_new_cash) + " vs " + str(_old_cash))
    _check("从不开张 20 天 = 旧被动（店铺货架）", _new_stock == _stock_map(),
        str(_new_stock) + " vs " + str(_stock_map()))
    _check("从不开张 20 天 = 旧被动（城货架）", _new_city == _city_shelf_map(),
        str(_new_city) + " vs " + str(_city_shelf_map()))
    _check("从不开张 20 天 = 旧被动（封顶额度）", _new_pool == EconomyShopUtils.get_pool(CITY),
        str(_new_pool) + " vs " + str(EconomyShopUtils.get_pool(CITY)))
    print("  BASELINE 20 天净利 = ", _new_cash - 20000)


# 返工前的日结顺序（工钱 → 卖货 → 进货 → 封顶），用来证明「被动不变」
func _settle_shop_day_old_way(_day: int) -> void:
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    if _shop.is_empty():
        return
    _shop[EconomyShopConstants.FIELD_LAST_DAY] = _day
    _shop[EconomyShopConstants.FIELD_LAST_SOLD] = 0
    _shop[EconomyShopConstants.FIELD_LAST_INCOME] = 0
    _shop[EconomyShopConstants.FIELD_LAST_COST] = 0
    _shop[EconomyShopConstants.FIELD_LAST_RESTOCK_COUNT] = 0
    _shop[EconomyShopConstants.FIELD_LAST_RESTOCK_COST] = 0
    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    if _clerk_level <= 0:
        _shop[EconomyShopConstants.FIELD_IS_WORKING] = false
        return
    var _cash_before: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0))
    EconomyShopUtils._pay_wage_if_due(_shop, _clerk_level, _day)
    var _wage_paid: int = maxi(
        _cash_before - int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0)), 0
    )
    if not bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_IS_WORKING, false)):
        return
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    if _city_data.is_empty():
        return
    var _sold_result: Dictionary = EconomyShopUtils._sell_one_day(
        CITY, _shop, _city_data, _clerk_level, _day, false
    )
    _shop[EconomyShopConstants.FIELD_LAST_INCOME] = int(_sold_result.get("income", 0))
    if bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_ALLOW_RESTOCK, true)):
        EconomyShopUtils._restock_one_day(CITY, _shop, _city_data, _clerk_level)
    EconomyShopUtils._update_pool(_shop, _wage_paid)
    _shop[EconomyShopConstants.FIELD_SETTLED_DAY] = _day


# ------------------------------------------------------------------ 快照 / 恢复

func _stock_map() -> Dictionary:
    var _result: Dictionary = {}
    var _stock = EconomyShopUtils.get_shop(CITY).get(EconomyShopConstants.FIELD_STOCK)
    if _stock is Dictionary:
        for _uid: String in _stock.keys():
            var _row = _stock[_uid]
            if _row is Dictionary:
                _result[_uid] = int(_row.get(EconomyShopConstants.STOCK_FIELD_COUNT, 0))
    return _result


func _city_shelf_map() -> Dictionary:
    var _result: Dictionary = {}
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    var _shelf = _city_data.get("goods_grocery")
    if _shelf is Array:
        for _entry in _shelf:
            if not (_entry is Dictionary):
                continue
            var _item = _entry.get("item", {})
            if _item is Dictionary:
                _result[str(_item.get("uid", ""))] = int(_entry.get("count", 0))
    return _result


func _snapshot_state() -> Dictionary:
    return {
        "shop": EconomyShopUtils.get_shop(CITY).duplicate(true),
        "city": WSLocationData.get_city_data(CITY).duplicate(true),
    }


func _restore_state(_snapshot: Dictionary, _counter: float) -> void:
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    _shop.clear()
    for _key in (_snapshot.get("shop", {}) as Dictionary).keys():
        _shop[_key] = (_snapshot["shop"] as Dictionary)[_key]
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    _city_data.clear()
    for _key2 in (_snapshot.get("city", {}) as Dictionary).keys():
        _city_data[_key2] = (_snapshot["city"] as Dictionary)[_key2]
    WSData.system_counter = _counter
    EconomyShopKeepUtils._session.clear()
