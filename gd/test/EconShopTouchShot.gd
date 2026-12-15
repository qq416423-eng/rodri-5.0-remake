# 第十八轮：货铺触控修复实拍（Xvfb 软件渲染，真据点界面 + 真面板 + 真后端）
#
# 截五张：
#   00 进据点：布告栏按钮在
#   01 货铺面板
#   02 点背包格：小框里有「取消」
#   03 点压着的货：小框里「亏本清掉」和「取消」隔开
#   04 点掌柜的货：不弹框，底部写原因
#   05 关货铺后：布告栏按钮回来了
#
# 跑法（软渲染，一次只跑一个 Godot）：
#   ECON_SHOT_DIR=/root/workspace/design_round18/证据/实拍 \
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe GODOT_SILENCE_ROOT_WARNING=1 \
#   timeout 900 flock -w 600 /tmp/r16-godot.lock \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path . res://tscn/test/EconShopTouchShot.tscn
#
# 注意：本机 softpipe 下 RenderingServer.frame_post_draw 永不触发，截图一律用
#       await get_tree().process_frame，不能用 frame_post_draw（会卡死）。
extends Control

const ENTER_SCENE: PackedScene = preload("res://tscn/game/interface/ws/LocationEnterInterface.tscn")
const CITY_PLANFORM_SCENE: PackedScene = preload("res://tscn/game/mwBuild/city/planform/MWCity0001.tscn")
const CITY: String = "MWCity0001"
const FPS: float = 60.0

var _out_dir: String = "/tmp/econ_shop_touch_shot"
var _enter: LocationEnterInterface = null
var _planform: MWLocationPlanformBase = null
var _shop: EconomyShopInterface = null
var _shot_count: int = 0
var _t0: int = 0


func _ready() -> void:
    # 项目把窗口 2 倍超采样（override 2816×1408）：软渲染下太慢，截图只要 1408×704
    get_window().content_scale_factor = 1.0
    get_window().size = Vector2i(1408, 704)
    _t0 = Time.get_ticks_msec()
    var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _env_dir != "":
        _out_dir = _env_dir
    DirAccess.make_dir_recursive_absolute(_out_dir)
    print(
        "ECON_SHOP_TOUCH_SHOT window=", get_window().size,
        " viewport=", get_viewport().get_visible_rect().size
    )

    _setup_data()
    await _frames(2)
    await _build_enter()
    await _seconds(0.5)
    await _capture("00_进据点_布告栏按钮在")

    await _open_shop_by_card()
    await _seconds(0.5)
    await _capture("01_货铺面板")

    # 点背包格：小框里有「取消」
    var _bag_uid: String = _first_bag_uid()
    _shop._on_cell_pressed(_bag_uid, EconomyShopInterface.SIDE_BAG)
    await _frames(3)
    _print_popup("02 背包格")
    await _capture("02_背包格小框_有取消")
    _shop._on_popup_cancelled()
    await _frames(2)

    # 点压着的货：「亏本清掉」和「取消」隔开
    var _clear_uid: String = ""
    for _row in EconomyShopUtils.get_goods_view(CITY):
        if not (_row is Dictionary):
            continue
        var _one: String = str(_row.get("uid", ""))
        if _shop._get_clear_button_text(_one) != "":
            _clear_uid = _one
            break
    if _clear_uid != "":
        _shop._on_cell_pressed(_clear_uid, EconomyShopInterface.SIDE_SHELF)
        await _frames(3)
        _print_popup("03 压着的货 " + _clear_uid)
        await _capture("03_压着的货小框_亏本清掉与取消隔开")
        _shop._on_popup_cancelled()
        await _frames(2)
    else:
        print("ECON_SHOP_TOUCH_SHOT 03 没有压着的货，跳过")

    # 点掌柜的货（没有清掉入口）：不弹框，底部写原因
    var _clerk_uid: String = ""
    for _row in EconomyShopUtils.get_goods_view(CITY):
        if not (_row is Dictionary):
            continue
        var _one: String = str(_row.get("uid", ""))
        if int(_row.get("player_count", 0)) <= 0 and _shop._get_clear_button_text(_one) == "":
            _clerk_uid = _one
            break
    if _clerk_uid != "":
        _shop._on_cell_pressed(_clerk_uid, EconomyShopInterface.SIDE_SHELF)
        await _frames(3)
        print(
            "ECON_SHOP_TOUCH_SHOT 04 掌柜的货 ", _clerk_uid,
            " popup_visible=", _shop.popup_root_node.visible,
            " feedback=", _shop.message_label_node.text
        )
        await _capture("04_掌柜的货_不弹框_底部写原因")
    else:
        print("ECON_SHOP_TOUCH_SHOT 04 没有掌柜的货，跳过")

    # 关货铺：布告栏按钮回来
    _shop.close_panel()
    await _seconds(0.5)
    print(
        "ECON_SHOP_TOUCH_SHOT 05 InfoRoot a=", _enter.info_root_node.modulate.a,
        " bounty_visible=", _enter.bounty_button_node.is_visible_in_tree()
    )
    await _capture("05_关货铺后_布告栏按钮回来了")

    print("ECON_SHOP_TOUCH_SHOT done count=", _shot_count)
    get_tree().quit(0)


# ------------------------------------------------------------------ 等待 / 截图

func _frames(_count: int) -> void:
    for _i in range(_count):
        await get_tree().process_frame


func _seconds(_seconds_value: float) -> void:
    await _frames(maxi(int(ceil(_seconds_value * FPS)), 1))


# 截图：等两帧让布局和绘制都落地，再取视口图像
func _capture(_name: String) -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    var _image: Image = get_viewport().get_texture().get_image()
    var _path: String = _out_dir + "/" + _name + ".png"
    _image.save_png(_path)
    _shot_count += 1
    print(
        "ECON_SHOP_TOUCH_SHOT saved=", _path, " size=", _image.get_size(),
        " t=", float(Time.get_ticks_msec() - _t0) / 1000.0, "s"
    )


func _print_popup(_tag: String) -> void:
    var _parts: Array = []
    for _child in _shop._popup_node.button_row_node.get_children():
        if _child is Button:
            var _rect: Rect2 = (_child as Control).get_global_rect()
            _parts.append("%s@%d,%d" % [(_child as Button).text, int(_rect.position.x), int(_rect.position.y)])
    print(
        "ECON_SHOP_TOUCH_SHOT ", _tag, " popup_visible=", _shop.popup_root_node.visible,
        " frame=", _shop._popup_node.frame_node.get_global_rect(), " buttons=", _parts
    )


func _first_bag_uid() -> String:
    for _row in EconomyShopUtils.get_bag_goods_view(CITY):
        if _row is Dictionary and str(_row.get("uid", "")) != "":
            return str(_row.get("uid", ""))
    return ""


# ------------------------------------------------------------------ 搭台

func _build_enter() -> void:
    _enter = ENTER_SCENE.instantiate()
    add_child(_enter)
    # 真机上整条界面链挂在 CanvasLayer（process_mode = ALWAYS）下；这里照做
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
    for _card in _planform.location_card_list_node.h_box_container_node.get_children():
        if _card is LocationCard and (_card as LocationCard).get_type() == LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP:
            _planform.location_card_list_node.choose_sign.emit(_card)
            break
    await get_tree().process_frame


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
    EconomyShopUtils.rent(CITY)
    EconomyShopUtils.deposit(CITY, 20000)
    EconomyShopUtils.hire_clerk(CITY, 1)
    EconomyShopUtils.add_goods(CITY, "commodity_0001", 2)
    EconomyShopUtils.set_allow_restock(CITY, true)
    var _shop_data: Dictionary = EconomyShopUtils.get_shop(CITY)
    var _city_data: Dictionary = WSLocationData.get_city_data(CITY)
    if not _shop_data.is_empty() and not _city_data.is_empty():
        EconomyShopUtils._restock_one_day(CITY, _shop_data, _city_data, 1)

    # 玩家自己摆的 3 件压着：单件成本 300 > 卖价，小框里才会出「亏本清掉」
    var _stock: Dictionary = EconomyShopUtils._get_stock(_shop_data)
    _stock["commodity_0001"] = {
        EconomyShopConstants.STOCK_FIELD_COUNT: 3,
        EconomyShopConstants.STOCK_FIELD_COST: 0,
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 900,
    }
    EconomyShopUtils._get_player_count_map(_shop_data)["commodity_0001"] = 3
    print("ECON_SHOP_TOUCH_SHOT goods_view=", EconomyShopUtils.get_goods_view(CITY))
