# 经营支柱 M2: 一趟行商小结
#
# 一趟的定义：从玩家在据点 A 买货起算，到把本趟的货在另一个据点 B 卖出为止；
# 离开据点时如果本趟已经满足这个条件，就结算并弹一次小结。本趟没有买入就不弹。
#
# 记账口径（按金额累计，不逐件追踪货物）：
#   买入花费 = 本趟所有买入花的钱；卖出收入 = 本趟所有卖出得的钱
#   利润 = 卖出收入 - 买入花费
#   期间现金变化 = 现在现金 - 本趟第一次买入前的现金（只读 WSData.get_player_money()，这里不改钱）
#   其他收支 = 期间现金变化 - 利润（军饷、税收、建造、装备买卖等不经商品买卖的钱都落在这里，用来对上账）
# 所以没有其他收支时，期间现金变化 = 利润。
#
# 数据放在 WSData.economy_data["trade_trip"]（进行中的趟）和 ["trade_trip_summary"]（最近一次小结），
# 随存档存取；老存档没有这两个键，读成空。
#
# 计时只用 WSData.system_counter，不新建 Timer。
class_name EconomyTripUtils

const SUMMARY_SCENE_PATH: String = "res://tscn/game/interface/ws/EconomyTripSummaryInterface.tscn"


# ------------------------------------------------------------------ 进行中的趟

# 现在进行中的那一趟；没有（或存档里是坏数据）返回空字典
static func get_trip() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyConstants.FIELD_TRADE_TRIP) is Dictionary):
        _data[EconomyConstants.FIELD_TRADE_TRIP] = {}

    var _trip: Dictionary = _data[EconomyConstants.FIELD_TRADE_TRIP]
    if not bool(_trip.get(EconomyConstants.TRIP_FIELD_ACTIVE, false)):
        return {}
    if int(_trip.get(EconomyConstants.TRIP_FIELD_BUY_COST, 0)) <= 0:
        return {}
    return _trip


# 丢弃进行中的趟（测试和调试用）
static func clear_trip() -> void:
    EconomyUtils.get_economy_data()[EconomyConstants.FIELD_TRADE_TRIP] = {}


# ------------------------------------------------------------------ 记一笔交易

# 一次杂货铺交易保存后调用（GoodsExchangeInterface._save()）。
#   _buy_cost      这次买入花了多少（>= 0）
#   _sell_income   这次卖出得了多少（>= 0）
#   _money_before  这次交易保存前的现金
# 没有进行中的趟时，只有买入才会开新趟；只有卖出不算一趟。
static func on_trade_saved(
    _location_code: String, _buy_cost: int, _sell_income: int, _money_before: int
) -> void:
    if StringUtils.is_empty(_location_code):
        return
    if _buy_cost <= 0 and _sell_income <= 0:
        return

    var _data: Dictionary = EconomyUtils.get_economy_data()
    var _trip: Dictionary = get_trip()

    if _trip.is_empty():
        if _buy_cost <= 0:
            return
        _trip = {
            EconomyConstants.TRIP_FIELD_ACTIVE: true,
            EconomyConstants.TRIP_FIELD_START_DAY: int(WSData.get_system_counter()),
            EconomyConstants.TRIP_FIELD_BUY_LOCATION: _location_code,
            EconomyConstants.TRIP_FIELD_BUY_LOCATION_NAME: WSLocationData.get_location_name(_location_code),
            EconomyConstants.TRIP_FIELD_BUY_COST: 0,
            EconomyConstants.TRIP_FIELD_SELL_INCOME: 0,
            EconomyConstants.TRIP_FIELD_SELL_LOCATION: "",
            EconomyConstants.TRIP_FIELD_SELL_LOCATION_NAME: "",
            EconomyConstants.TRIP_FIELD_MONEY_START: _money_before,
        }

    _trip[EconomyConstants.TRIP_FIELD_BUY_COST] = int(_trip.get(EconomyConstants.TRIP_FIELD_BUY_COST, 0)) \
        + maxi(_buy_cost, 0)
    _trip[EconomyConstants.TRIP_FIELD_SELL_INCOME] = int(_trip.get(EconomyConstants.TRIP_FIELD_SELL_INCOME, 0)) \
        + maxi(_sell_income, 0)
    if _sell_income > 0:
        _trip[EconomyConstants.TRIP_FIELD_SELL_LOCATION] = _location_code
        _trip[EconomyConstants.TRIP_FIELD_SELL_LOCATION_NAME] = WSLocationData.get_location_name(_location_code)

    _data[EconomyConstants.FIELD_TRADE_TRIP] = _trip


# ------------------------------------------------------------------ 结算

# 离开据点时调用。满足「本趟有买入、有卖出、卖出据点不是买入据点」就结算一趟并返回小结，
# 同时把进行中的趟清空（所以只会结算一次）；不满足返回空字典，进行中的趟原样留着。
static func settle_trip_if_needed(_location_code: String, _money_now: int) -> Dictionary:
    var _trip: Dictionary = get_trip()
    if _trip.is_empty():
        return {}

    var _buy_cost: int = int(_trip.get(EconomyConstants.TRIP_FIELD_BUY_COST, 0))
    var _sell_income: int = int(_trip.get(EconomyConstants.TRIP_FIELD_SELL_INCOME, 0))
    var _sell_location: String = str(_trip.get(EconomyConstants.TRIP_FIELD_SELL_LOCATION, ""))
    var _buy_location: String = str(_trip.get(EconomyConstants.TRIP_FIELD_BUY_LOCATION, ""))
    if _buy_cost <= 0 or _sell_income <= 0 or StringUtils.is_empty(_sell_location):
        return {}
    if _sell_location == _buy_location:
        return {}

    var _profit: int = _sell_income - _buy_cost
    var _money_change: int = _money_now - int(_trip.get(EconomyConstants.TRIP_FIELD_MONEY_START, 0))
    var _today: int = int(WSData.get_system_counter())
    var _summary: Dictionary = {
        EconomyConstants.TRIP_SUMMARY_FIELD_BUY_COST: _buy_cost,
        EconomyConstants.TRIP_SUMMARY_FIELD_SELL_INCOME: _sell_income,
        EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT: _profit,
        EconomyConstants.TRIP_SUMMARY_FIELD_MONEY_CHANGE: _money_change,
        EconomyConstants.TRIP_SUMMARY_FIELD_OTHER_CHANGE: _money_change - _profit,
        EconomyConstants.TRIP_SUMMARY_FIELD_DAYS: maxi(_today - int(_trip.get(EconomyConstants.TRIP_FIELD_START_DAY, 0)), 0),
        EconomyConstants.TRIP_SUMMARY_FIELD_BUY_LOCATION_NAME: str(
            _trip.get(EconomyConstants.TRIP_FIELD_BUY_LOCATION_NAME, "")
        ),
        EconomyConstants.TRIP_SUMMARY_FIELD_SELL_LOCATION_NAME: str(
            _trip.get(EconomyConstants.TRIP_FIELD_SELL_LOCATION_NAME, "")
        ),
        "buy_location_code": _buy_location,
        "sell_location_code": _sell_location,
        EconomyConstants.TRIP_SUMMARY_FIELD_START_DAY: int(_trip.get(EconomyConstants.TRIP_FIELD_START_DAY, 0)),
        EconomyConstants.TRIP_SUMMARY_FIELD_END_DAY: _today,
    }

    var _data: Dictionary = EconomyUtils.get_economy_data()
    _data[EconomyConstants.FIELD_TRADE_TRIP] = {}
    _data[EconomyConstants.FIELD_TRADE_TRIP_SUMMARY] = _summary
    # 经营支柱 M4: 这一趟算跑完了（领小商人执照要看跑满几趟）
    EconomyOrderUtils.on_trip_settled()
    return _summary


# 离开据点时的入口（MWorldScene._player_exit_location_begin）：满足条件就结算一趟。
# 反馈直接给在大地图上：赚了多少飘在刚离开的城头上，响一声金币，左上角留一句话。不再弹一整块面板。
static func on_player_leave_location(_location_code: String) -> void:
    var _summary: Dictionary = settle_trip_if_needed(_location_code, WSData.get_player_money())
    if _summary.is_empty():
        return
    # 经营支柱 M4 行商 2.0: 跨城盈利结算返点/连赚/配货词条/风口加成（在 _summary 落账后发，不污染利润口径）
    EconomyTrade2Utils.on_trip_settled(_summary)
    pop_trip_feedback(_location_code, _summary)


# 一趟跑完的反馈：金币声 + 原版消息框一句话
# 实测：城头飘字要垫一块纯色底才看得清，纯色块违反界面硬约束；原版消息框本来就在左上角常驻，改走它
static func pop_trip_feedback(_location_code: String, _summary: Dictionary) -> void:
    var _profit: int = int(_summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, 0))
    if _profit > 0:
        GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.TRIP_PROFIT if _profit >= 0 else MessageConstants.MESSAGE_ENUM.TRIP_LOSS,
        [absi(_profit)]
    )


# 把小结面板挂到最上层。玩家版不再自动弹（改用 pop_trip_feedback 的消息框）；留着给测试和截图用
static func pop_summary(_summary: Dictionary) -> void:
    var _tree = Engine.get_main_loop()
    if _tree == null or _tree.root == null:
        return
    # 已经有一张小结在显示就不再弹第二张
    for _child in _tree.root.get_children():
        if _child is EconomyTripSummaryInterface:
            return

    var _scene = load(SUMMARY_SCENE_PATH)
    if _scene == null:
        return
    var _panel: EconomyTripSummaryInterface = _scene.instantiate()
    _panel.init_summary(_summary)
    _tree.root.add_child(_panel)
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)


# ------------------------------------------------------------------ 小结数据

# 最近一次小结（存档里留的那份）；没有返回空字典
static func get_last_summary() -> Dictionary:
    var _summary = EconomyUtils.get_economy_data().get(EconomyConstants.FIELD_TRADE_TRIP_SUMMARY, {})
    if _summary is Dictionary:
        return _summary
    return {}


static func clear_last_summary() -> void:
    EconomyUtils.get_economy_data()[EconomyConstants.FIELD_TRADE_TRIP_SUMMARY] = {}
