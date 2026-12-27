# 经营支柱 3a: 行情情报 + 买入均价 + 知道哪些城的行情
#
# 这是接口骨架：函数体由实现方填写。签名不要改——情报册和城头价牌都按这组签名调用。
#
# 数据都放 WSData.economy_data（已随存档整体存取），默认值在这里懒初始化，不改 WSData.gd。
# 计时只用 WSData.system_counter；钱只走 WSData.get_player_money() / update_money()。

class_name EconomyIntelUtils
extends RefCounted


const DATA_KEY_INTEL: String = "intel"
const DATA_KEY_RECEIPTS: String = "tavern_receipts"
const DATA_KEY_KNOWN_MARKETS: String = "known_markets"
const DATA_KEY_COST_BASIS: String = "cost_basis"
const DATA_KEY_COST_QTY: String = "cost_qty"

# 情报种类
const KIND_SELL: String = "sell"   # 这座城这种货卖得贵（销路）
const KIND_BUY: String = "buy"     # 这座城这种货买得便宜（进货）
const KIND_DIR: String = "dir"     # 村民只给方向：贵 / 平 / 贱，没有数字

# 情报来源
const SOURCE_TAVERN: String = "tavern"
const SOURCE_CONVOY: String = "convoy"
const SOURCE_VILLAGER: String = "villager"

# 新鲜度：10 天内正常，11~20 天变灰加「约」，超过 20 天变成旧消息
const FRESH_DAYS: int = 10
const STALE_DAYS: int = 20

# 退过钱的条目打上这个标记，同一条只退一次
const FIELD_REFUNDED: String = "refunded"


# 情报条目（一行一个 Dictionary）：
#   kind           KIND_SELL / KIND_BUY / KIND_DIR
#   location_code  哪座城
#   commodity_uid  哪种货
#   price          听说的价（德里）。KIND_DIR 时为 -1（没有数字）
#   hint           KIND_DIR 时填「贵」/「平」/「贱」，其它种类填空串
#   day            听于第几天（int(WSData.system_counter)）
#   source         SOURCE_TAVERN / SOURCE_CONVOY / SOURCE_VILLAGER
#   fee            为这条情报花的钱（德里），免费的填 0
static func get_intel_list() -> Array:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(DATA_KEY_INTEL) is Array):
        _data[DATA_KEY_INTEL] = []
    return _data[DATA_KEY_INTEL]


# 记一条情报。同城同货同 kind 的旧条目被覆盖，不重复堆；
# 但花钱买来、还在退钱期里的那条不会被免费情报顶掉（顶掉了到了城就退不了钱）。
static func add_intel(_entry: Dictionary) -> void:
    if _entry.is_empty():
        return

    var _location_code: String = str(_entry.get("location_code", ""))
    var _commodity_uid: String = str(_entry.get("commodity_uid", ""))
    var _kind: String = str(_entry.get("kind", ""))

    var _list: Array = get_intel_list()
    var _today: int = int(WSData.get_system_counter())
    for _index in range(_list.size() - 1, -1, -1):
        var _item = _list[_index]
        if not (_item is Dictionary):
            continue
        if str(_item.get("location_code", "")) == _location_code \
                and str(_item.get("commodity_uid", "")) == _commodity_uid \
                and str(_item.get("kind", "")) == _kind:
            if int(_entry.get("fee", 0)) <= 0 and int(_item.get("fee", 0)) > 0 \
                    and not bool(_item.get(FIELD_REFUNDED, false)) \
                    and _today - int(_item.get("day", 0)) <= FRESH_DAYS:
                return
            if int(_entry.get("day", 0)) < int(_item.get("day", 0)):
                # 旧闻不覆盖新价。若新买的是可退款情报，单独保留凭据。
                _keep_tavern_receipt(_entry, _today)
                return
            if _item == _entry:
                return
            _keep_tavern_receipt(_item, _today)
            _list.remove_at(_index)

    _list.append(_entry.duplicate(true))


# 行情册每种货只展示最新一条，核价和当日问询仍需记住被替换的付费凭据。
static func _keep_tavern_receipt(_entry: Dictionary, _today: int) -> void:
    if _entry.get("source") != SOURCE_TAVERN or int(_entry.get("fee", 0)) <= 0:
        return
    if _today - int(_entry.get("day", 0)) > FRESH_DAYS:
        return
    var _data: Dictionary = EconomyUtils.get_economy_data()
    var _receipts: Array = _data.get(DATA_KEY_RECEIPTS, [])
    for _i in range(_receipts.size() - 1, -1, -1):
        if _today - int(_receipts[_i].get("day", 0)) > FRESH_DAYS:
            _receipts.remove_at(_i)
    if not _receipts.has(_entry):
        _receipts.append(_entry.duplicate(true))
    _data[DATA_KEY_RECEIPTS] = _receipts


static func get_intel_with_receipts() -> Array:
    return get_intel_list() + EconomyUtils.get_economy_data().get(DATA_KEY_RECEIPTS, [])


# 这座城的行情玩家知道吗（打听过，或亲自去过）
static func is_market_known(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    return get_known_markets().has(_location_code)


static func mark_market_known(_location_code: String) -> void:
    if StringUtils.is_empty(_location_code):
        return

    var _list: Array = get_known_markets()
    if not _list.has(_location_code):
        _list.append(_location_code)


# 买入均价：手里这种货每件平均花多少德里；手里没有这种货时返回 0
static func get_avg_cost(_commodity_uid: String) -> int:
    if StringUtils.is_empty(_commodity_uid):
        return 0
    # 卖光、寄售、摆摊都不改均价：手里没货就自然归零
    if _count_goods_in_bag(_commodity_uid) <= 0:
        return 0
    return int(round(float(_get_cost_basis().get(_commodity_uid, 0.0))))


# 行情和城头价牌只显示仍有购入件数的成本，保留历史均价供账本查询。
static func get_carried_avg_cost(_commodity_uid: String) -> int:
    # 买入批次已全部离包时，剩余自产或战利品不能沿用上一批的价格。
    # 没有数量记录的旧档仍按原有 cost_basis 显示。
    var qty := _get_cost_qty()
    if qty.has(_commodity_uid) and int(qty[_commodity_uid]) <= 0:
        return 0
    return get_avg_cost(_commodity_uid)


# 调用方已从背包汇总出正库存，批量查价时不再按每种商品重扫背包。
static func get_carried_costs(counts: Dictionary) -> Dictionary:
    var result := {}
    var qty := _get_cost_qty()
    var basis := _get_cost_basis()
    for uid in counts:
        result[uid] = 0 if int(qty.get(uid, 1)) <= 0 else int(round(float(basis.get(uid, 0.0))))
    return result


# 买进一批之后调一次（货已经进背包了）：按件数加权，算出新的买入均价。
# 均价用 float 存，保留小数；只在 get_avg_cost() 返回时取整。
static func record_purchase(_commodity_uid: String, _count: int, _total_cost: int) -> void:
    if StringUtils.is_empty(_commodity_uid) or _count <= 0:
        return

    # 只算货架买来的：背包里白来的同种货（伐木场结算、铸币加回、战利品）不能按 0 成本进加权。
    # 所以另记一份「买来的件数」，旧件数取它和「买前背包件数」里小的那个：
    # 买来的货卖掉一部分后背包件数会变少，但买来的件数不能比背包里实际有的还多。
    var _bag_before: int = maxi(_count_goods_in_bag(_commodity_uid) - _count, 0)
    var _cost_basis: Dictionary = _get_cost_basis()
    var _cost_qty: Dictionary = _get_cost_qty()
    var _old_qty: int = mini(int(_cost_qty.get(_commodity_uid, 0)), _bag_before)
    var _old_avg: float = float(_cost_basis.get(_commodity_uid, 0.0))
    _cost_basis[_commodity_uid] = (
        (_old_avg * float(_old_qty) + float(_total_cost)) / float(_old_qty + _count)
    )
    _cost_qty[_commodity_uid] = _old_qty + _count


# 货离开背包（卖掉、托运）时调一次：买来的件数跟着减，均价不变
static func record_leave(_commodity_uid: String, _count: int) -> void:
    if StringUtils.is_empty(_commodity_uid) or _count <= 0:
        return
    var _cost_qty: Dictionary = _get_cost_qty()
    var _qty: int = int(_cost_qty.get(_commodity_uid, 0))
    if _qty <= 0:
        return
    _cost_qty[_commodity_uid] = maxi(_qty - _count, 0)


# 玩家进据点时调一次：标记已知、核对情报保质期（不符就退钱并发消息）
static func on_player_enter_location(_location_code: String) -> void:
    if StringUtils.is_empty(_location_code):
        return

    mark_market_known(_location_code)

    var _today: int = int(WSData.get_system_counter())
    for _item in get_intel_with_receipts():
        if not (_item is Dictionary):
            continue
        if not _is_refund_needed(_item, _location_code, _today):
            continue
        _refund_intel(_item, _location_code)

    # 经营支柱 M4: 到了订单的目的城就提醒一句（没接单时什么也不做）
    EconomyOrderUtils.on_player_enter_location(_location_code)
    # 经营支柱 M4 行商 2.0: 进城冷却官道风声（每城每天仅 1 次）
    EconomyTrade2Utils.on_player_enter_location(_location_code)

# ------------------------------------------------------------------ 内部：数据读写

# 玩家已经知道行情的城（据点代码数组）
## 只读借用。新增已知市场请调用 mark_market_known。
static func get_known_markets() -> Array:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(DATA_KEY_KNOWN_MARKETS) is Array):
        _data[DATA_KEY_KNOWN_MARKETS] = []
    return _data[DATA_KEY_KNOWN_MARKETS]


# 买入均价（货 uid → float），只有 get_avg_cost() 取整
static func _get_cost_basis() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(DATA_KEY_COST_BASIS) is Dictionary):
        _data[DATA_KEY_COST_BASIS] = {}
    return _data[DATA_KEY_COST_BASIS]


# 买来的件数（货 uid → int）：配合 cost_basis 用，白来的货不算
static func _get_cost_qty() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(DATA_KEY_COST_QTY) is Dictionary):
        _data[DATA_KEY_COST_QTY] = {}
    return _data[DATA_KEY_COST_QTY]


# 背包里这种货有几件（同名货分好几格时都算上）
static func _count_goods_in_bag(_commodity_uid: String) -> int:
    var _count: int = 0
    for _bag_json in WSData.get_player_goods():
        if not (_bag_json is Dictionary):
            continue
        var _item = _bag_json.get("item")
        if not (_item is Dictionary):
            continue
        if str(_item.get("uid", "")) != _commodity_uid:
            continue
        _count += int(_bag_json.get("count", 0))
    return _count


# ------------------------------------------------------------------ 内部：不符退钱

# 这条情报要不要退钱：打听来的、花过钱、就是这次进的城、还在 10 天里、没退过，
# 而且实际价和情报价差 10% 以上、方向对玩家不利。
static func _is_refund_needed(_entry: Dictionary, _location_code: String, _today: int) -> bool:
    if str(_entry.get("source", "")) != SOURCE_TAVERN:
        return false
    if int(_entry.get("fee", 0)) <= 0:
        return false
    if str(_entry.get("location_code", "")) != _location_code:
        return false
    if bool(_entry.get(FIELD_REFUNDED, false)):
        return false
    if _today - int(_entry.get("day", 0)) > FRESH_DAYS:
        return false

    var _kind: String = str(_entry.get("kind", ""))
    if _kind != KIND_SELL and _kind != KIND_BUY:
        return false

    var _price: int = int(_entry.get("price", 0))
    if _price <= 0:
        return false

    var _actual_price: int = _get_actual_unit_price(
        _location_code, str(_entry.get("commodity_uid", "")), _kind
    )
    # 查不到价（货被删了、城没杂货铺）：不算不符，不乱退钱
    if _actual_price <= 0:
        return false

    var _diff_ratio: float = absf(float(_actual_price - _price)) / float(_price)
    if _diff_ratio + 0.000001 < EconomyIntelConstants.REFUND_TOLERANCE_RATIO:
        return false

    # 方向要对玩家不利才算：说卖得贵结果更低、说买得便宜结果更高
    if _kind == KIND_SELL:
        return _actual_price < _price
    return _actual_price > _price


# 现在这座城这种货一件多少钱：买价和卖价分开算，和原版杂货铺一致
static func _get_actual_unit_price(_location_code: String, _commodity_uid: String, _kind: String) -> int:
    if StringUtils.is_empty(_commodity_uid):
        return 0

    # 卖一件要把这一件算进货架（比例低 0.017）：和老板娘 / 商队的报价、和杂货铺左边列表同一口径，
    # 否则实际卖价永远比报价高一点，销路那条几乎不会触发退钱
    if _kind == KIND_SELL:
        return EconomyPriceUtils.get_sell_unit_price(
            _commodity_uid, EconomyPriceUtils.get_location_price_ratio(_location_code, _commodity_uid, 1)
        )
    return EconomyPriceUtils.get_buy_unit_price(
        _commodity_uid, EconomyPriceUtils.get_location_price_ratio(_location_code, _commodity_uid)
    )


# 退钱：钱回到手上、账本上把那笔情报费冲掉、条目打标记（同一条只退一次）、发一条消息
static func _refund_intel(_entry: Dictionary, _location_code: String) -> void:
    var _fee: int = int(_entry.get("fee", 0))
    if _fee <= 0:
        return

    WSData.update_money(_fee, true)
    _reverse_intel_fee(_fee)
    _entry[FIELD_REFUNDED] = true

    GlobalMessageInterface.add_message(_make_message(
        EconomyIntelConstants.MSG_INTEL_REFUND.format([
            LocationUtils.get_location_name_by_location_code(_location_code),
            EconomyPriceUtils.get_goods_name(str(_entry.get("commodity_uid", ""))),
            _fee,
        ]),
        CommonConstants.COLOR_ENUM.YELLOW,
        MessageConstants.MESSAGE_TYPE_ENUM.WARN
    ))


# 账本上把当初那笔情报费退回来。record_spend() 只收正数（<= 0 直接返回），冲不了账，
# 所以退款按「其他收入」记一笔：同一期里一收一退正好抵平，跨期只是换一行显示，账本总额不变
static func _reverse_intel_fee(_fee: int) -> void:
    if _fee <= 0:
        return

    EconomyUtils.record_income(_fee, EconomyConstants.CATEGORY_OTHER_INCOME)


# 和 EconomyDistressUtils._make_message() 一样的写法
static func _make_message(_content: String, _color, _type) -> Dictionary:
    return {
        "content": _content,
        "color": _color,
        "type": _type,
    }


# 第三阶段：过期情报仍可追问，但明确标注新鲜度与是否过期
static func is_intel_expired(_entry: Dictionary, _today: int = -1) -> bool:
    if _entry.is_empty():
        return false
    var _now: int = int(WSData.get_system_counter()) if _today < 0 else _today
    var _obs_day: int = int(_entry.get("observed_day", _entry.get("day", _now)))
    return (_now - _obs_day) > FRESH_DAYS


static func format_intel_freshness(_entry: Dictionary, _today: int = -1) -> String:
    var _now: int = int(WSData.get_system_counter()) if _today < 0 else _today
    var _obs_day: int = int(_entry.get("observed_day", _entry.get("day", _now)))
    var _age: int = maxi(_now - _obs_day, 0)
    if _age > FRESH_DAYS:
        return "已过期（%d天前旧闻）" % _age
    if _age == 0:
        return "当日见闻"
    return "%d天前见闻" % _age
