# 经营支柱: 真实大地图里的界面截图（Xvfb 软件渲染）
#
# 之前失败的原因：软件渲染下整张大地图每帧太慢，8 分钟跑不完。
# 这次在把场景加进树之前就把地图层和队伍层藏起来（没进树就不会上传贴图），
# 只让界面层和相机进树；ECON_SHOT_SHOW_MAP=1 时保留地图底图，用来拍地图标记。
#
# 用法：
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe ECON_SHOT_DIR=/tmp/econ_world_shots \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconWorldShots.tscn
#
# 环境变量：
#   ECON_SHOT_DIR       截图保存目录，默认 /tmp/econ_world_shots
#   ECON_SHOT_DELAY     每张截图前等几秒游戏时间，默认 1.2（数字滚动动画 0.8 秒）
#   ECON_SHOT_ONLY      只截指定名字（逗号隔开），默认全截
#   ECON_SHOT_SHOW_MAP  设为 1 时不藏地图底图（更慢）
extends Control

const INCOME_DETAIL_MASK = preload("res://tscn/game/interface/ws/IncomeDetailMaskInterface.tscn")
const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]

var _mworld: Node = null
var _location_code: String = ""
var _fief_code: String = ""
var _out_dir: String = "/tmp/econ_world_shots"
var _delay: float = 1.2
var _only: Array = []
var _show_map: bool = false
var _t0: int = 0


func _ready() -> void :
    get_window().size = Vector2i(1408, 704)
    _t0 = Time.get_ticks_msec()

    var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _env_dir != "":
        _out_dir = _env_dir
    DirAccess.make_dir_recursive_absolute(_out_dir)
    var _env_delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
    if _env_delay > 0.0:
        _delay = _env_delay
    var _env_only: String = OS.get_environment("ECON_SHOT_ONLY")
    if _env_only != "":
        _only = _env_only.split(",")
    _show_map = OS.get_environment("ECON_SHOT_SHOW_MAP") == "1"

    await _setup_world()
    if _mworld == null or _location_code == "":
        print("ECON_WORLD_SHOT 失败：大地图或据点没起来")
        get_tree().quit(1)
        return
    print("ECON_WORLD_SHOT 世界就绪 用时 ", _elapsed(), " ms")

    await _shot_world_track()
    await _shot_location_enter()
    await _shot_bounty_and_target()
    await _shot_ledger()
    await _shot_price_signs()

    print("ECON_WORLD_SHOT done dir=", _out_dir, " 总用时 ", _elapsed(), " ms")
    get_tree().quit(0)


func _elapsed() -> int :
    return Time.get_ticks_msec() - _t0


func _want(_name: String) -> bool :
    return _only.is_empty() or _only.has(_name)


func _shot(_name: String) -> void :
    if not _want(_name):
        return
    # 账本里的数字有 0.8 秒滚动动画，等够 1.2 秒再拍；其它界面用环境变量给的时间
    await get_tree().create_timer(1.2 if _name == "02_ledger" else _delay, true).timeout
    await RenderingServer.frame_post_draw
    var _image: Image = get_viewport().get_texture().get_image()
    var _path: String = _out_dir + "/" + _name + ".png"
    _image.save_png(_path)
    print("ECON_WORLD_SHOT saved=", _path, " size=", _image.get_size(), " 用时 ", _elapsed(), " ms")


# ------------------------------------------------------------------ 大地图 + 追踪面板

func _shot_world_track() -> void :
    if _want("10_world_track"):
        _mworld._econ_track_panel_node._on_debug_add_pressed()
    await _shot("10_world_track")


# ------------------------------------------------------------------ 据点界面、行情面板

func _shot_location_enter() -> void :
    var _enter = _mworld.location_enter_interface_node
    var _location_node = GlobalLocationData.get_location_node(_location_code)
    if _location_node == null:
        print("ECON_WORLD_SHOT 跳过据点界面：据点节点为空")
        return
    _enter.init(_location_node)
    _enter.show()
    _debug_bounty_button("打开后")
    await _shot("03_location_enter")
    _debug_bounty_button("截图后")
    if _want("04_market"):
        _enter.market_button_node.custom_pressed.emit()
        # 情报条目来自 EconomyIntelUtils（另一个代理在写函数体）。骨架还没实现时 get_intel_list()
        # 是空的，这里喂一份示例情报，好让截图能看到两块的样子和三态新鲜度
        if EconomyIntelUtils.get_intel_list().is_empty():
            _enter.market_interface_node.refresh_with_intel(_make_sample_intel())
        await _shot("04_market")
        _enter.market_interface_node.close_panel()


# ------------------------------------------------------------------ 布告栏、接悬赏后的大地图

func _shot_bounty_and_target() -> void :
    var _enter = _mworld.location_enter_interface_node
    _enter.bounty_button_node.pressed.emit()
    await _shot("05_bounty")

    # 接第一张悬赏，看追踪面板和地图标记
    _enter.bounty_board_interface_node.press_accept(0)
    await get_tree().process_frame
    _enter.bounty_board_interface_node.hide()
    _enter.hide()
    print("ECON_WORLD_SHOT 已接悬赏，追踪目标数 ", EconomyTrackUtils.get_target_list().size())
    _focus_camera_on_first_target()
    await _shot("11_world_bounty_target")


# 相机平时跟着玩家队伍走。拍地图标记时把跟随关掉，挪到第一条目标所在的位置
func _focus_camera_on_first_target() -> void :
    var _list: Array = EconomyTrackUtils.get_active_targets()
    if _list.is_empty():
        return
    var _code: String = str(_list[0].get(EconomyTrackConstants.FIELD_LOCATION_CODE, ""))
    if _code == "":
        return
    _focus_camera_on_point(GlobalLocationData.get_location_point(_code))
    print("ECON_WORLD_SHOT 相机移到 ", _code)


func _focus_camera_on_point(_point: Vector2) -> void :
    var _camera: Node2D = _mworld.get_node_or_null("CommonCamera")
    if _camera == null or _point == Vector2.ZERO:
        return
    _camera.set("is_trace", false)
    _camera.set("trace_node", null)
    _camera.global_position = _point
    _camera.set("target_global_position", _point)


# ------------------------------------------------------------------ 账本

func _shot_ledger() -> void :
    # 真实游戏里账本挂在队伍信息界面的根节点下（InterfaceRoot 里），这里照着挂
    var _host: Node = _mworld.get_node_or_null("CanvasLayer/InterfaceRoot/PlayerRelInfoInterfaceRoot")
    if _host == null:
        print("ECON_WORLD_SHOT 跳过账本：找不到队伍信息界面根节点")
        return
    var _mask: = INCOME_DETAIL_MASK.instantiate()
    _host.add_child(_mask)
    _mask.init()
    await _shot("02_ledger")
    _mask.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 城头价牌：背包里放两种本地特产，看别处城头上挂出的牌
# 挂牌条件（3a-2）：知道这座城的行情 + 背包里有这货 + 卖价高于买入均价。
# 这里把「有杂货铺的城」都标成知道，均价按 0 算，好让牌挂出来看外观。
func _shot_price_signs() -> void :
    if not _want("12_price_signs"):
        return
    var _uid_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(_location_code)
    var _goods: Array = []
    for _index in range(mini(_uid_list.size(), 2)):
        _goods.append({"item": {"uid": str(_uid_list[_index])}, "count": 5})
    if _goods.is_empty():
        print("ECON_WORLD_SHOT 跳过价牌：这个据点没有特产")
        return
    WSData.player_data.goods = _goods
    _mark_all_markets_known()
    var _sign_root = _mworld._econ_price_sign_root_node
    _sign_root.refresh()
    print("ECON_WORLD_SHOT 价牌数 ", _sign_root.get_sign_count())
    if _sign_root.get_sign_count() == 0:
        print("ECON_WORLD_SHOT 价牌一块都没挂（EconomyIntelUtils 还是空骨架时是这样），改摆示例价牌")
        _spawn_demo_signs()
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if _sign_root.get_sign(_code) != null:
            _focus_camera_on_point(GlobalLocationData.get_location_point(_code))
            print("ECON_WORLD_SHOT 相机移到挂了牌的城 ", _code)
            break
    await _shot("12_price_signs")


# ------------------------------------------------------------------ 搭一个真实的大地图

# 拍情报册用的示例情报：覆盖三态（新鲜 / 变灰 / 旧消息）和 KIND_BUY / KIND_DIR
func _make_sample_intel() -> Array :
    var _goods_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(_location_code)
    var _uid_a: String = str(_goods_list[0]) if _goods_list.size() > 0 else "commodity_0001"
    var _uid_b: String = str(_goods_list[1]) if _goods_list.size() > 1 else _uid_a
    # 背包里放两件货，「手里的货」才有行
    WSData.player_data.goods = [
        {"item": {"uid": _uid_a}, "count": 3},
        {"item": {"uid": _uid_b}, "count": 2},
    ]
    var _today: int = int(WSData.get_system_counter())
    var _other_code: String = ""
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if _code != _location_code:
            _other_code = _code
            break
    return [
        {"kind": "sell", "location_code": _other_code, "commodity_uid": _uid_a, "price": 180, "hint": "", "day": _today - 2},
        {"kind": "sell", "location_code": _location_code, "commodity_uid": _uid_b, "price": 95, "hint": "", "day": _today - 15},
        {"kind": "buy", "location_code": _other_code, "commodity_uid": _uid_b, "price": 42, "hint": "", "day": _today - 4},
        {"kind": "dir", "location_code": _location_code, "commodity_uid": _uid_a, "price": -1, "hint": "贵", "day": _today - 1},
        {"kind": "dir", "location_code": _other_code, "commodity_uid": _uid_a, "price": -1, "hint": "贱", "day": _today - 25},
    ]


# 骨架还没实现时，直接摆两块示例价牌看底板外观（实现好后这块不会触发）
func _spawn_demo_signs() -> void :
    var _sign_root = _mworld._econ_price_sign_root_node
    var _uid: String = ""
    var _goods_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(_location_code)
    if _goods_list.size() > 0:
        _uid = str(_goods_list[0])
    var _scene: PackedScene = load("res://tscn/game/map/EconomyPriceSign.tscn")
    var _count: int = 0
    var _first_code: String = ""
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if _count >= 2:
            break
        var _sign = _scene.instantiate()
        _sign_root.add_child(_sign)
        _sign.setup(_code, _uid, 120 + _count * 35)
        if _first_code == "":
            _first_code = _code
        _count += 1
    print("ECON_WORLD_SHOT 摆了 ", _count, " 块示例价牌看底板")
    _focus_camera_on_point(GlobalLocationData.get_location_point(_first_code))


# 把有杂货铺的城都标成「行情知道」（价牌的第一个条件），再确认接口真的认了
func _mark_all_markets_known() -> void :
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        EconomyIntelUtils.mark_market_known(_code)
    var _known_count: int = 0
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if EconomyIntelUtils.is_market_known(_code):
            _known_count += 1
    print("ECON_WORLD_SHOT 标记已知行情的城 ", _known_count, " 个（EconomyIntelUtils 还没实现时是 0）")


func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        print("ECON_WORLD_SHOT 失败：MWorldScene.tscn 加载不了")
        return
    _mworld = _scene_res.instantiate()

    # 关键：加进树之前就藏，贴图不会被上传
    for _node_name: String in HIDE_BEFORE_TREE:
        var _node: Node = _mworld.get_node_or_null(_node_name)
        if _node == null:
            continue
        if _show_map and _node_name == "MapRoot":
            continue
        if _node is CanvasItem:
            _node.visible = false

    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    # 找一个有杂货铺、有特产的真实城市当据点，再找一个有人的城当领地
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if _location_code == "" and EconomyPriceUtils.has_grocery(_code) \
                and not EconomyPriceUtils.get_local_specialty_uid_list(_code).is_empty():
            _location_code = _code
        if _fief_code == "" and int(WSLocationData.city_data[_code].get("population_total", 0)) > 0:
            _fief_code = _code
    if _location_code == "":
        print("ECON_WORLD_SHOT 失败：没找到有杂货铺和特产的城市")
        return

    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["fief_info"] = [_fief_code]

    WSData.system_counter = 7.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    GlobalTempData.set_current_location_code(_location_code)
    var _money_now: int = WSData.get_player_money()
    if _money_now < 200000:
        WSData.update_money(200000 - _money_now, false)

    # 让账本里有点内容：上一期和本期各记几笔
    EconomyUtils.record_income(6600, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(300, EconomyConstants.CATEGORY_WAGE)
    EconomyUtils.record_spend(1200, EconomyConstants.CATEGORY_BUILD)
    EconomyUtils.record_income(240, EconomyConstants.CATEGORY_STALL)
    WSData.system_counter = 20.0
    EconomyUtils.close_period_if_needed()
    WSData.system_counter = 27.0
    EconomyUtils.record_income(3300, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(180, EconomyConstants.CATEGORY_STALL)


# 排查用: 布告栏按钮在据点界面里到底在哪、是不是可见
func _debug_bounty_button(_tag: String) -> void :
    var _b = _mworld.location_enter_interface_node.bounty_button_node
    if _b == null:
        print("ECON_WORLD_SHOT ", _tag, " 布告栏按钮不存在")
        return
    var _icon_rect: String = ""
    for _child in _b.get_children():
        if _child is Control:
            _icon_rect += " " + str(_child.name) + str(_child.get_global_rect()) + " 可见=" + str(_child.visible)
    print("ECON_WORLD_SHOT ", _tag, " 布告栏按钮 rect=", _b.get_global_rect(), " 可见=", _b.visible, " 树内可见=", _b.is_visible_in_tree(), " 透明度=", _b.modulate, " 父可见=", _b.get_parent().visible, " 子节点:", _icon_rect)
