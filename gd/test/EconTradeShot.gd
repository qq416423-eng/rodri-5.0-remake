# 经营支柱 M2 / 3a-2: 行商界面截图（货架标记 + 情报册）
#
# 用法（需要 Xvfb 和软件渲染）：
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe ECON_TRADE_SHOT_DIR=/tmp/m2-shots \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path /root/workspace/rodri-team/m2 res://tscn/test/EconTradeShot.tscn
#
# 为什么不在这里搭整个大地图：软件渲染下大地图初始化超过 8 分钟跑不完，
# 所以这里只实例化要看的两块界面（店铺货架列表、行情面板），用的还是真实的据点数据和真实的货架刷新。
# 「杂货铺里按按钮打开面板、扣钱进钱、到期恢复」这些由 EconTradeE2ETest 在真实大地图里验证。
#
# 截图存到环境变量 ECON_TRADE_SHOT_DIR 指定的目录（默认 user://），一共 3 张：
#   1_shelf.png   店铺货架：本地特产标「特产」绿 ▼，紧俏货标「紧俏」红 ▲，价格数字跟着上色
#   2_market.png  情报册：手里的货、去哪进货（示例情报，覆盖三态新鲜度）
#   4_trip_summary.png 行商小结面板（用一组示例数字，只看渲染）
#
# 软件渲染（LIBGL_ALWAYS_SOFTWARE=1）下第 4 张很慢，前面几张拍完就可以先看；
# 有显卡的机器上跑完整套几秒就完。
extends Node

const LOCATION_CODE: String = "MWCity0001"
const LIST_SCENE: PackedScene = preload("res://tscn/game/interface/ws/GoodsListInterface.tscn")
const MARKET_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyMarketInterface.tscn")
const SUMMARY_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyTripSummaryInterface.tscn")

var _shot_dir: String = ""
var _list: GoodsListInterface = null
var _panel: EconomyMarketInterface = null
var _goods_uid: String = ""


func _ready() -> void :
    _shot_dir = OS.get_environment("ECON_TRADE_SHOT_DIR")
    if _shot_dir == "":
        _shot_dir = "user://"

    # 最小状态：没有队伍（界面价格里的交易等级加成按 0 算）
    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = 3.0
    WSData.economy_data = {}
    WSLocationData.init_data()
    GlobalTempData.set_current_location_code(LOCATION_CODE)

    var _city_data: Dictionary = WSLocationData.get_city_data(LOCATION_CODE)
    LocationUtils.handle_refresh_goods_and_money(_city_data)
    GlobalTempData.set_grocery_price_info(_build_grocery_price_info(_city_data))

    # 店铺货架（右边列表）
    _list = LIST_SCENE.instantiate()
    _list.is_right = true
    add_child(_list)
    _list.position = Vector2(20, 16)
    _list.update_flag_style(LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY)
    _list.init(WSLocationData.get_goods_json(LOCATION_CODE, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY), 1.0)
    _list.init_shop_money(WSLocationData.get_shop_money(LOCATION_CODE, LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY))
    await _wait(0.15)
    await _save_shot("1_shelf.png")

    # 行情面板
    _panel = MARKET_SCENE.instantiate()
    add_child(_panel)
    # 测试场景的根是普通节点，面板按全屏锚点算出来比游戏里高；这里设成游戏里的实际大小
    _panel.size = Vector2(1408, 704)
    _panel.open(LOCATION_CODE)
    # 情报条目来自 EconomyIntelUtils（另一个代理在写函数体）；骨架还没实现时喂一份示例情报
    if EconomyIntelUtils.get_intel_list().is_empty():
        _panel.refresh_with_intel(_make_sample_intel())
    await _wait(0.15)
    await _save_shot("2_market.png")

    # 行商小结面板（用一组示例数字，只看渲染；真实对账由 EconTradeE2ETest 验证）
    _panel.hide()
    var _summary_panel: EconomyTripSummaryInterface = SUMMARY_SCENE.instantiate()
    add_child(_summary_panel)
    _summary_panel.size = Vector2(1408, 704)
    _summary_panel.init_summary({
        EconomyConstants.TRIP_SUMMARY_FIELD_BUY_COST: 98,
        EconomyConstants.TRIP_SUMMARY_FIELD_SELL_INCOME: 73,
        EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT: -25,
        EconomyConstants.TRIP_SUMMARY_FIELD_MONEY_CHANGE: -25,
        EconomyConstants.TRIP_SUMMARY_FIELD_OTHER_CHANGE: 0,
        EconomyConstants.TRIP_SUMMARY_FIELD_DAYS: 2,
        EconomyConstants.TRIP_SUMMARY_FIELD_BUY_LOCATION_NAME: "阿尔塔利斯",
        EconomyConstants.TRIP_SUMMARY_FIELD_SELL_LOCATION_NAME: "维林多尔",
        EconomyConstants.TRIP_SUMMARY_FIELD_START_DAY: 3,
        EconomyConstants.TRIP_SUMMARY_FIELD_END_DAY: 5,
    })
    # 数字有 0.8 秒滚动动画，等它停稳再拍，否则拍到的是滚到一半的数
    await _wait(1.2)
    await _save_shot("4_trip_summary.png")

    print("ECON_TRADE_SHOT done dir=", _shot_dir)
    get_tree().quit(0)


# 和 GoodsExchangeInterface._handle_temp_grocery_price_info() 一样，按真实据点数据建价格信息
# 拍情报册用的示例情报：覆盖三态（新鲜 / 变灰 / 旧消息）和 KIND_BUY / KIND_DIR
func _make_sample_intel() -> Array:
    var _specialty_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(LOCATION_CODE)
    var _uid_a: String = str(_specialty_list[0]) if _specialty_list.size() > 0 else "commodity_0001"
    var _uid_b: String = str(_specialty_list[1]) if _specialty_list.size() > 1 else _uid_a
    _goods_uid = _uid_a
    WSData.player_data.goods = [
        {"item": {"uid": _uid_a}, "count": 3},
        {"item": {"uid": _uid_b}, "count": 2},
    ]
    var _today: int = int(WSData.get_system_counter())
    var _other_code: String = ""
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if _code != LOCATION_CODE:
            _other_code = _code
            break
    return [
        {"kind": "sell", "location_code": _other_code, "commodity_uid": _uid_a, "price": 180, "hint": "", "day": _today - 2},
        {"kind": "sell", "location_code": LOCATION_CODE, "commodity_uid": _uid_b, "price": 95, "hint": "", "day": _today - 15},
        {"kind": "buy", "location_code": _other_code, "commodity_uid": _uid_b, "price": 42, "hint": "", "day": _today - 4},
        {"kind": "dir", "location_code": LOCATION_CODE, "commodity_uid": _uid_a, "price": -1, "hint": "贵", "day": _today - 1},
        {"kind": "dir", "location_code": _other_code, "commodity_uid": _uid_a, "price": -1, "hint": "贱", "day": _today - 25},
    ]


func _build_grocery_price_info(_city_data: Dictionary) -> Dictionary:
    var _temp_json: Dictionary = {}
    for _goods_code in _city_data.specialty_grocery:
        _temp_json[_goods_code] = {
            "real_production_capacity": LocationUtils.get_real_production_capacity(
                _city_data, _city_data.specialty_grocery.get(_goods_code)
            ),
            "count": LocationUtils.get_goods_count(_city_data.goods_grocery, _goods_code)
        }
    for _goods_simple_json: Dictionary in _city_data.goods_grocery:
        if not _temp_json.has(_goods_simple_json.item.uid):
            _temp_json[_goods_simple_json.item.uid] = {
                "real_production_capacity": 0,
                "count": _goods_simple_json.count
            }
    return _temp_json


func _wait(_seconds: float) -> void :
    await get_tree().create_timer(_seconds, true).timeout
    await get_tree().process_frame


func _save_shot(_file_name: String) -> void :
    await RenderingServer.frame_post_draw
    var _path: String = _shot_dir.path_join(_file_name)
    var _image: Image = get_viewport().get_texture().get_image()
    _image.save_png(_path)
    print("ECON_TRADE_SHOT saved=", _path, " size=", _image.get_size())
