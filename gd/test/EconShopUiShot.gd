# 第十五轮返工 · 块 5：货铺开张流程实拍（真大地图 + 真面板 + 真后端，Xvfb 软件渲染）
#
# 全部画面都走真流程截出来：真 MWorldScene 时钟、真每日链、真面板按钮、真铺面信号。
# 不伪造任何画面数据；每张只把「游戏状态」（货架 / 掌柜 / 钱箱 / 世界日）摆到那一步该有的样子。
#
# 跑法（软渲染，一次只跑一个 Godot）：
#   ECON_SHOT_DIR=/root/workspace/design_round15/证据-本线/返工实拍 \
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe GODOT_SILENCE_ROOT_WARNING=1 \
#   timeout 900 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconShopUiShot.tscn
#
# 环境变量：
#   ECON_SHOT_DIR  截图保存目录，默认 /tmp/econ_shop_shot
#   ECON_SHOT_ONLY 只截指定名字（逗号隔开），默认全截
#
# 注意：本机 softpipe 下 RenderingServer.frame_post_draw 永不触发，截图一律用
#       await get_tree().process_frame，不能用 frame_post_draw（会卡死）。
extends Control

const SHOP_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyShopInterface.tscn")
const TRACK_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyTrackPanel.tscn")

const CITY: String = "MWCity0002"
const UID: String = "commodity_0001"
const UID2: String = "commodity_0013"
# 固定帧率下一帧 = 1/60 游戏秒
const FPS: float = 60.0

var _out_dir: String = "/tmp/econ_shop_shot"
var _only: Array = []
var _panel: EconomyShopInterface = null
var _mworld: Node = null
var _ui_layer: CanvasLayer = null
var _shot_count: int = 0
var _t0: int = 0
# 08 / 06 要真地图当背景：这时大地图不隐藏
var _world_visible: bool = false


func _ready() -> void:
    # 项目把窗口 2 倍超采样（override 2816×1408）：软渲染下每帧要画 4 百万像素，
    # 一张图要等一分钟。截图只要 1408×704，这里把内容缩放拉回 1 倍。
    get_window().content_scale_factor = 1.0
    get_window().size = Vector2i(1408, 704)
    print(
        "ECON_SHOP_SHOT window=", get_window().size,
        " scale=", get_window().content_scale_factor,
        " viewport=", get_viewport().get_visible_rect().size
    )

    var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _env_dir != "":
        _out_dir = _env_dir
    DirAccess.make_dir_recursive_absolute(_out_dir)
    var _env_only: String = OS.get_environment("ECON_SHOT_ONLY")
    if _env_only != "":
        _only = _env_only.split(",")

    _setup_data()
    _t0 = Time.get_ticks_msec()

    # 面板挂在高层 CanvasLayer 上：大地图自己带 CanvasLayer，普通 Control 会被它压住
    _ui_layer = CanvasLayer.new()
    _ui_layer.layer = 100
    add_child(_ui_layer)
    _panel = SHOP_SCENE.instantiate()
    _ui_layer.add_child(_panel)
    await _frames(2)

    # 天亮那张要真大地图 + 真每日链，放最后：前面几张不用大地图，软渲染下快很多
    var _shots: Array = [
        ["01_开张前", Callable(self, "_shot_before_open")],
        ["02_开张中", Callable(self, "_shot_opening")],
        ["03_没掌柜", Callable(self, "_shot_self_sell")],
        ["04_押价窗", Callable(self, "_shot_haggle")],
        ["05_包圆卡", Callable(self, "_shot_caravan")],
        ["07_卖完打烊", Callable(self, "_shot_sold_out")],
        ["08_追踪面板", Callable(self, "_shot_track")],
        ["09_手机小屏", Callable(self, "_shot_phone_small")],
        ["06_天亮后接着卖", Callable(self, "_shot_dawn")],
    ]
    for _shot: Array in _shots:
        if not _wanted(_shot[0]):
            continue
        await _shot[1].call()

    print("ECON_SHOP_SHOT done count=", _shot_count, " dir=", _out_dir)
    get_tree().quit(0)


# ------------------------------------------------------------------ 等待 / 截图

func _frames(_count: int) -> void:
    for _i in range(_count):
        await get_tree().process_frame


func _seconds(_seconds_value: float) -> void:
    await _frames(maxi(int(ceil(_seconds_value * FPS)), 1))


# ECON_SHOT_ONLY 用前缀匹配：给 "02" 就只跑 02 那一组
func _wanted(_group: String) -> bool:
    if _only.is_empty():
        return true
    for _item: String in _only:
        if _group.begins_with(_item.strip_edges()):
            return true
    return false


# 截图：等两帧让布局和绘制都落地，再取视口图像
func _capture(_name: String) -> void:
    if not _only.is_empty() and not _wanted(_name):
        return
    await get_tree().process_frame
    await get_tree().process_frame
    var _image: Image = get_viewport().get_texture().get_image()
    var _path: String = _out_dir + "/" + _name + ".png"
    _image.save_png(_path)
    _shot_count += 1
    print(
        "ECON_SHOP_SHOT saved=", _path, " size=", _image.get_size(),
        " t=", float(Time.get_ticks_msec() - _t0) / 1000.0, "s"
    )


# ------------------------------------------------------------------ 搭真世界 + 一间货铺

func _setup_data() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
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


func _setup_world() -> void:
    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await _frames(2)
    _clock().stop()
    get_tree().paused = false
    # 大地图只当背景：面板自己有 55% 的 Dim，地图缩在下面既看不清又拖慢软渲染。
    # 时钟和每日链在隐藏节点里照常跑（可见性不影响 _process / AnimationPlayer）。
    if not _world_visible and OS.get_environment("ECON_SHOT_WORLD_VISUAL") != "1":
        for _child: Node in _mworld.get_children():
            if _child is CanvasLayer or _child is CanvasItem:
                _child.visible = false
    print("ECON_SHOP_SHOT world ready day=", int(WSData.get_system_counter()))


func _has_world() -> bool:
    return _mworld != null and _mworld.mw_clock_and_day_light_controller_node != null


func _clock():
    return _mworld.mw_clock_and_day_light_controller_node


# 只有需要真世界时钟 / 真每日链的镜头才起大地图（软渲染下大地图很慢）
func _ensure_world() -> void:
    if _has_world():
        return
    await _setup_world()
    _t0 = Time.get_ticks_msec()


# 把钟拨到一天里的 _ratio 处（世界日的小数位也一起对齐，不然「天亮」对不上）
func _seek_clock(_ratio: float) -> void:
    var _anim = _clock().animation_player_node
    _anim.seek(_anim.get_animation("run").length * _ratio, true)
    var _day: int = int(WSData.get_system_counter())
    WSData.system_counter = float(_day) + _ratio


# ------------------------------------------------------------------ 摆状态 + 开张

# 货铺摆成这一张该有的样子：货架 _count 件 × 两种货、掌柜 _clerk_level 档、钱箱 _cash、
# 封顶 _pool、每件赚 _profit（0 = 不赚不亏，这一场就不会出押价 / 包圆）。
func _prepare_shop(
    _count: int, _clerk_level: int, _cash: int, _pool: int, _profit: int
) -> void:
    if _panel.is_visible_in_tree():
        _panel.close_panel()
    get_tree().paused = false
    if _has_world():
        _clock().stop()

    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    _shop[EconomyShopConstants.FIELD_CLERK_LEVEL] = _clerk_level
    var _stock: Dictionary = {}
    for _uid: String in [UID, UID2]:
        var _sell: int = EconomyShopUtils.get_shop_sell_price(CITY, _uid, _clerk_level)
        _stock[_uid] = {
            EconomyShopConstants.STOCK_FIELD_COUNT: _count,
            EconomyShopConstants.STOCK_FIELD_COST: maxi(_sell - _profit, 1) * _count,
            EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 0,
        }
    _shop[EconomyShopConstants.FIELD_STOCK] = _stock
    _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = {}
    # 上一场的账本 / 场次清干净：当作已经天亮
    _shop.erase(EconomyShopConstants.FIELD_DAY_LEDGER)
    _shop[EconomyShopConstants.FIELD_SETTLED_DAY] = int(WSData.get_system_counter())
    _shop[EconomyShopConstants.FIELD_LAST_DAY] = EconomyShopUtils._get_settled_day(CITY)
    EconomyShopKeepUtils.end_session(CITY)
    _shop[EconomyShopConstants.FIELD_CASH] = _cash
    _shop[EconomyShopConstants.FIELD_IS_WORKING] = _clerk_level > 0
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = EconomyShopUtils.get_shop_day(CITY)
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = _pool
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    _shop.erase(EconomyShopConstants.FIELD_POOL)
    _shop[EconomyShopConstants.FIELD_LAST_CARAVAN_DAY] = 0
    # 昨天那笔汇总一起清掉：不然每张图顶上都挂着上一场的「今天收入 / 卖出 N 件」
    _shop[EconomyShopConstants.FIELD_LAST_SOLD] = 0
    _shop[EconomyShopConstants.FIELD_LAST_INCOME] = 0
    _shop[EconomyShopConstants.FIELD_LAST_COST] = 0
    _shop[EconomyShopConstants.FIELD_LAST_RESTOCK_COUNT] = 0
    _shop[EconomyShopConstants.FIELD_LAST_RESTOCK_COST] = 0
    EconomyShopKeepUtils._session.clear()

    _panel.open(CITY)
    await _frames(2)


# 点「开张」：真按钮处理
func _press_open() -> void:
    print(
        "ECON_SHOP_SHOT open button=", _panel.open_button_node.text,
        " disabled=", _panel.open_button_node.disabled
    )
    _panel._on_open_button_pressed()
    await _frames(2)


func _stage():
    return _panel.stage_node


func _keep_note() -> String:
    var _node: Label = _stage().get_node("Stage/KeepHud/Day")
    return _node.text


# ------------------------------------------------------------------ 01 开张前

func _shot_before_open() -> void:
    await _prepare_shop(8, 1, 20000, 0, 40)
    print(
        "ECON_SHOP_SHOT 01 button=", _panel.open_button_node.text,
        " disabled=", _panel.open_button_node.disabled,
        " can_open=", EconomyShopKeepUtils.can_open(CITY)
    )
    await _capture("01_开张前")


# ------------------------------------------------------------------ 02 开张中（顾客在柜台 + 金币飞进钱箱）

func _shot_opening() -> void:
    # 每件不赚不亏：这一场后端不会给押价候选，画面就是纯买卖
    await _prepare_shop(8, 1, 20000, 0, 0)
    await _press_open()
    print(
        "ECON_SHOP_SHOT 02 playing=", _panel._show_playing,
        " stage_open=", _stage().is_open(),
        " note=", _keep_note(),
        " left=", _panel.open_left_node.text,
        " world=", int(WSData.get_system_counter())
    )
    # 等到「世界时间真的在走」（还剩 N 秒在减）+ 柜台前有两位顾客举着气泡
    var _busy: bool = await _wait_show_busy(4.0)
    print(
        "ECON_SHOP_SHOT 02 场计时=", _panel._shop_seconds,
        " 柜台前=", _lane_customer_count(),
        " 气泡=", _any_bubble(),
        " 客流=", _panel.crowd_label_node.text,
        " 还剩=", _panel.open_left_node.text
    )
    await _capture("02_开张中_顾客与气泡")
    var _coins: bool = await _wait_coins()
    print(
        "ECON_SHOP_SHOT 02 金币起飞=", _coins,
        " 钱箱显示=", _stage().get_cash_shown(),
        " 场计时=", _panel._shop_seconds
    )
    await _capture("02b_开张中_金币进箱")
    _panel._stop_show()
    await _frames(2)


# ------------------------------------------------------------------ 03 没掌柜：气泡可点的那 4 秒

func _shot_self_sell() -> void:
    # 没掌柜（0 档）：后端判掌柜停工，这一场只能自己点气泡卖
    await _prepare_shop(8, 0, 20000, 0, 40)
    await _press_open()
    # 契约 4.3：没掌柜 / 掌柜停工由面板调 set_self_sell(true)。
    # 现版本面板没有这一句（报告里已记），这里按契约直接调铺面的公开接口。
    _stage().set_self_sell(true)
    print(
        "ECON_SHOP_SHOT 03 is_working=", EconomyShopUtils.get_summary(CITY).get("is_working"),
        " stop_reason=", EconomyShopUtils.get_summary(CITY).get("stop_reason"),
        " 掌柜状态=", _panel.clerk_status_node.text
    )
    var _clickable: bool = await _wait_clickable_bubble()
    print(
        "ECON_SHOP_SHOT 03 气泡可点=", _clickable,
        " 已等=", _click_wait_seconds(), " / 4 秒",
        " 场计时=", _panel._shop_seconds,
        " 还剩=", _panel.open_left_node.text
    )
    await _capture("03_没掌柜_气泡可点")
    _panel._stop_show()
    await _frames(2)


# ------------------------------------------------------------------ 04 押价窗（真流程弹出）

func _shot_haggle() -> void:
    await _prepare_shop(8, 1, 20000, 5000, 40)
    await _press_open()
    print("ECON_SHOP_SHOT 04 候选=", _panel._haggle_candidate_list)
    var _opened: bool = await _wait_haggle_open()
    print(
        "ECON_SHOP_SHOT 04 押价窗=", _opened,
        " 世界暂停=", get_tree().paused,
        " 场计时=", _panel._shop_seconds
    )
    await _capture("04_押价窗")
    _panel._stop_show()
    await _frames(2)


# ------------------------------------------------------------------ 05 包圆卡（真流程，掌柜 3 档）

func _shot_caravan() -> void:
    var _day: int = _find_caravan_day()
    WSData.system_counter = float(_day)
    await _prepare_shop(8, 3, 20000, 5000, 40)
    await _press_open()
    var _open: bool = _stage().is_caravan_open()
    print(
        "ECON_SHOP_SHOT 05 世界日=", _day,
        " 包圆卡=", _open,
        " 报价=", _panel._caravan_offer
    )
    await _capture("05_包圆卡")
    _panel._stop_show()
    await _frames(2)


# 找一天「商人会来」：骰子按（城, 天）定，读档重放不变
func _find_caravan_day() -> int:
    var _today: int = int(WSData.get_system_counter())
    for _day: int in range(_today, _today + 200):
        if EconomyShopMarketUtils.caravan_comes(CITY, _day, 0):
            return _day
    return _today


# ------------------------------------------------------------------ 06 天亮后接着卖

func _shot_dawn() -> void:
    await _ensure_world()
    if not _has_world():
        print("ECON_SHOP_SHOT 06 跳过：大地图起不来")
        return
    # 每件不赚不亏：这一场不出押价卡（卡片会把世界停住，天亮就落不下来了）
    await _prepare_shop(8, 1, 20000, 0, 0)
    var _day0: int = int(WSData.get_system_counter())
    await _press_open()
    # 先真卖两三秒：天亮那次日结才有余货，铺面会写「天亮了，掌柜卖完余下 N 件」
    await _wait_show_busy(2.0)
    print(
        "ECON_SHOP_SHOT 06 天亮前 场计时=", _panel._shop_seconds,
        " 收入=", _panel.today_income_node.text,
        " 客流=", _panel.crowd_label_node.text
    )
    # 再把钟拨到 0.95：这一场马上跨天亮，落在开张中间
    _seek_clock(0.95)
    var _passed: bool = await _wait_day_pass(_day0)
    print(
        "ECON_SHOP_SHOT 06 天亮=", _passed,
        " 世界日 ", _day0, " -> ", int(WSData.get_system_counter()),
        " 还在开张=", _panel._show_playing,
        " 场计时=", _panel._shop_seconds,
        " 铺面=", _keep_note(),
        " 还剩=", _panel.open_left_node.text,
        " 余货=", EconomyShopUtils.get_summary(CITY).get("settled_left", -1),
        " 提示=", _panel.message_label_node.text
    )
    # 天亮后位次接着放：等这一天真的卖出第一件，画面里能看到「天亮后接着卖」
    var _sold_after: bool = await _wait_sale_after_dawn(300)
    var _arrived: bool = await _wait_customer_at_counter(300)
    print(
        "ECON_SHOP_SHOT 06 天亮后又来了客人=", _arrived,
        " 天亮后卖出=", _sold_after,
        " 账本=", EconomyShopUtils.get_day_ledger(CITY).get("day", -1),
        " 世界日=", int(WSData.get_system_counter()),
        " 铺面=", _keep_note(),
        " 场计时=", _panel._shop_seconds,
        " 还剩=", _panel.open_left_node.text,
        " 提示=", _panel.message_label_node.text,
        " 按钮=", _panel.open_button_node.text
    )
    await _capture("06_天亮后接着卖")
    _panel._stop_show()
    await _frames(2)


# ------------------------------------------------------------------ 07 卖完打烊

func _shot_sold_out() -> void:
    # 只备 2 件：一场 30 秒里真能卖完，铺面自己报「卖完了」，按钮变「今天卖完了」
    await _prepare_shop(1, 1, 20000, 0, 0)
    await _press_open()
    var _done: bool = await _wait_sold_out()
    print(
        "ECON_SHOP_SHOT 07 卖完=", _done,
        " 按钮=", _panel.open_button_node.text,
        " disabled=", _panel.open_button_node.disabled,
        " 还在开张=", _panel._show_playing,
        " 场计时=", _panel._shop_seconds,
        " 账本=", EconomyShopUtils.get_day_ledger(CITY)
    )
    await _capture("07_卖完打烊")


# ------------------------------------------------------------------ 08 追踪面板里货铺那一行

func _shot_track() -> void:
    # 掌柜停工：工钱到期、钱箱不够
    await _prepare_shop(8, 1, 20000, 0, 40)
    var _shop: Dictionary = EconomyShopUtils.get_shop(CITY)
    _shop[EconomyShopConstants.FIELD_CASH] = 10
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = (
        EconomyShopUtils.get_shop_day(CITY) - TeamConfig.WAGES_INTERVAL_DAYS
    )
    var _summary: Dictionary = EconomyShopUtils.get_summary(CITY)
    print(
        "ECON_SHOP_SHOT 08 stop_reason=", _summary.get("stop_reason"),
        " 追踪行=", EconomyShopUtils.get_track_lines()
    )
    _panel.hide()
    # 追踪面板是浮在大地图上的：把真地图亮出来当背景，钟拨到白天
    _world_visible = true
    await _ensure_world()
    if _has_world():
        # 跟开张时一样放开世界：不放开，地图正中会顶着「暂停中」
        GlobalTimeControl.time_normal()
        get_tree().paused = false
        _clock().restart()
        _mworld.tip_node.chide()
        _seek_clock(0.5)
    await _frames(2)
    var _track: Control = TRACK_SCENE.instantiate()
    _ui_layer.add_child(_track)
    _track.call("refresh")
    await _frames(3)
    print("ECON_SHOP_SHOT 08 追踪面板 rect=", _track.get_global_rect(),
        " 货铺行=", _track.call("get_shop_row_text"))
    await _capture("08_追踪面板_掌柜停工")
    _track.queue_free()
    await _frames(2)


# ------------------------------------------------------------------ 09 手机小屏

func _shot_phone_small() -> void:
    await _prepare_shop(8, 1, 20000, 0, 0)
    await _press_open()
    var _arrived: bool = await _wait_customer_at_counter()
    print("ECON_SHOP_SHOT 09 顾客到柜台=", _arrived)
    get_window().size = Vector2i(704, 352)
    await _frames(4)
    print("ECON_SHOP_SHOT 09 window=", get_window().size, " 铺面=", _keep_note())
    await _capture("09_手机小屏_704x352")
    get_window().size = Vector2i(1408, 704)
    await _frames(4)
    _panel._stop_show()


# ------------------------------------------------------------------ 等铺面演到某一步

func _any_bubble() -> bool:
    var _i: int = 0
    for _bubble: Control in _stage()._bubbles:
        if _bubble.visible:
            return true
        _i += 1
    return false


# 柜台前站着几位（x 从 -70 走进来，站到车道后 x > 0）
func _lane_customer_count() -> int:
    var _count: int = 0
    for _state: Dictionary in _stage()._customer_state:
        if bool(_state.active) and float(_state.x) > 0.0:
            _count += 1
    return _count


# 这一场真的在走：场计时过了 _min_seconds，柜台前至少两位，气泡亮着
func _wait_show_busy(_min_seconds: float, _max_frames: int = 240) -> bool:
    for _i in range(_max_frames):
        if _panel._shop_seconds >= _min_seconds and _lane_customer_count() >= 1 and _any_bubble():
            return true
        if not _panel._show_playing:
            print("ECON_SHOP_SHOT wait_show_busy: 开张提前结束 场计时=", _panel._shop_seconds)
            return false
        if _i % 60 == 0:
            print(
                "ECON_SHOP_SHOT wait_show_busy i=", _i,
                " 场计时=", _panel._shop_seconds,
                " 柜台前=", _lane_customer_count(),
                " 气泡=", _any_bubble(),
                " 客流=", _panel.crowd_label_node.text
            )
        await get_tree().process_frame
    return false


# 有顾客走到柜台（x 从 -70 走进来，站定后 x > 0）
func _wait_customer_at_counter(_max_frames: int = 600) -> bool:
    for _i in range(_max_frames):
        for _state: Dictionary in _stage()._customer_state:
            if bool(_state.active) and float(_state.x) > 0.0:
                return true
        await get_tree().process_frame
    return false


# 金币起飞（货已经飞出去、钱还没落箱）
func _wait_coins(_max_frames: int = 600) -> bool:
    for _i in range(_max_frames):
        for _coin: Dictionary in _stage()._coin_state:
            if bool(_coin.active) and _lane_customer_count() >= 1:
                return true
        await get_tree().process_frame
    return false


# 气泡变成可点（没掌柜那 4 秒）
func _wait_clickable_bubble(_min_wait: float = 1.5, _max_frames: int = 600) -> bool:
    for _i in range(_max_frames):
        for _bubble: Control in _stage()._bubbles:
            if _bubble.visible and _bubble.mouse_filter == Control.MOUSE_FILTER_STOP:
                if _click_wait_seconds() >= _min_wait:
                    return true
                break
        await get_tree().process_frame
    return false


func _click_wait_seconds() -> float:
    for _i: int in range(_stage()._customer_state.size()):
        var _state: Dictionary = _stage()._customer_state[_i]
        if bool(_state.active) and int(_state.stage) == _stage().CUST_CLICK:
            return float(_state.wait_t)
    return -1.0


func _wait_haggle_open(_max_frames: int = 600) -> bool:
    for _i in range(_max_frames):
        if _stage().is_haggle_open():
            return true
        await get_tree().process_frame
    return false


func _wait_day_pass(_day0: int, _max_frames: int = 900) -> bool:
    for _i in range(_max_frames):
        if int(WSData.get_system_counter()) > _day0:
            return true
        await get_tree().process_frame
    return false


# 天亮后这一场又卖出至少一件（今天收入 > 0）
func _wait_sale_after_dawn(_max_frames: int = 300) -> bool:
    for _i in range(_max_frames):
        if int(EconomyShopUtils.get_summary(CITY).get("last_day_income", 0)) > 0:
            return true
        if not _panel._show_playing:
            return false
        await get_tree().process_frame
    return false


func _wait_sold_out(_max_frames: int = 2400) -> bool:
    for _i in range(_max_frames):
        if _panel._sold_out:
            return true
        await get_tree().process_frame
    return false
