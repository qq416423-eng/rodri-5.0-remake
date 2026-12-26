# 经营支柱 3a-2: 城头价牌的总管
#
# 什么时候挂（三条都满足才挂）：
#   ① 这座城的行情玩家知道（打听过，或亲自去过）：EconomyIntelUtils.is_market_known()
#   ② 背包里有这种货
#   ③ 在这里卖一件的钱 > 你的买入均价：EconomyIntelUtils.get_carried_avg_cost()
#      （没买过的货均价是 0：不知道赚不赚，不挂）
# 会亏钱的不挂（卖价 ≤ 买入均价）。每座城最多一块牌，只写最赚的那一种货（利润 = 卖价 − 均价 最大）。
# 卖价一律用 EconomyPriceUtils.get_sell_unit_price()，和杂货铺里显示的价是同一个算法。
#
# 每帧只看已知市场与随身货物。变化后才读取各地货架和价格。
class_name EconomyPriceSignRoot extends Node2D

const SIGN_SCENE = preload("res://tscn/game/map/EconomyPriceSign.tscn")

var _sign_by_code: Dictionary = {}
var _markets: Array = []
var _modifiers: Array = []
var _counts: Dictionary = {}
var _costs: Dictionary = {}
var _day := -1
var _trade_bonus := -1.0


func _process(_delta: float) -> void:
    var markets := EconomyIntelUtils.get_known_markets()
    if markets.is_empty() and _markets.is_empty() and _sign_by_code.is_empty():
        return
    var counts := get_carried_commodity_count_dic()
    var costs := EconomyIntelUtils.get_carried_costs(counts)
    var modifiers := EconomyPriceUtils.get_price_modifiers()
    var day := int(WSData.get_system_counter())
    var bonus := EconomyPriceUtils.get_trade_skill_ratio()
    if day == _day and bonus == _trade_bonus and markets == _markets and counts == _counts and costs == _costs and modifiers == _modifiers:
        return
    _update_signs(markets, counts, costs, modifiers, day, bonus)


# 背包里每种商品多少件：{商品 uid: 件数}
static func get_carried_commodity_count_dic() -> Dictionary:
    return EconomyPriceUtils.get_carried_commodity_count_dic()


# 这座城头上该写哪种货（三条条件里的 ①②，再加 ③ 和「只写最赚的一种」）。
# 一条都不满足时返回空字典，就不挂这块牌。
static func get_sign_info(_location_code: String, _carried: Dictionary, costs: Dictionary = {}) -> Dictionary:
    # ① 这座城的行情玩家知道吗（不知道就不知道这里卖得贵，挂了等于白送全图价格）
    if not EconomyIntelUtils.is_market_known(_location_code):
        return {}

    # R3-FIX: 价牌只挂在「城市 + 货架上有这货」的据点上。
    # 村庄的 money_grocery 恒为 0（_refresh_money 只给 CITY 算钱），挂上去等于把玩家引去卖不掉的地方；
    # 货架上没有的货比例是默认的 1.0，卖价不是真价格。
    if LocationUtils.get_location_type(_location_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
        return {}
    if not LocationUtils.has_resolved_location_name(_location_code):
        return {}

    var _carried_on_shelf: Dictionary = {}
    for _uid: String in _carried.keys():
        if not LocationUtils.has_goods_on_grocery_shelf(_location_code, _uid):
            continue
        _carried_on_shelf[_uid] = _carried[_uid]
    if _carried_on_shelf.is_empty():
        return {}

    var _avg_cost_dic: Dictionary = {}
    for _uid: String in _carried_on_shelf.keys():
        _avg_cost_dic[_uid] = costs[_uid] if costs.has(_uid) else EconomyIntelUtils.get_carried_avg_cost(_uid)
    return pick_sign_goods(_location_code, _carried_on_shelf, _avg_cost_dic)


# 纯函数（测试直接喂数据）：② 背包里有的货里，挑 ③ 卖价高于买入均价、且利润最大的那一种。
# _avg_cost_dic：{商品 uid: 买入均价}，手里没这货的按 0 算。
static func pick_sign_goods(_location_code: String, _carried: Dictionary, _avg_cost_dic: Dictionary) -> Dictionary:
    var _best: Dictionary = {}
    var _best_profit: int = 0
    for _uid: String in _carried.keys():
        if int(_carried.get(_uid, 0)) <= 0:
            continue
        var _sell_price: int = EconomyPriceUtils.get_sell_unit_price(
            _uid, EconomyPriceUtils.get_location_price_ratio(_location_code, _uid, 0)
        )
        var _avg_cost: int = int(_avg_cost_dic.get(_uid, 0))
        # 没买过的货（开局口粮、战利品）没有买入均价：不知道赚不赚，不能满图乱挂
        if _avg_cost <= 0:
            continue
        var _profit: int = _sell_price - _avg_cost
        # 卖价 ≤ 买入均价（赚不到钱）的不挂
        if _profit <= 0:
            continue
        if _best.is_empty() or _profit > _best_profit:
            _best_profit = _profit
            _best = {
                "goods_uid": _uid,
                "sell_price": _sell_price,
                "avg_cost": _avg_cost,
                "profit": _profit,
            }
    return _best


func refresh() -> void :
    var counts := get_carried_commodity_count_dic()
    _update_signs(EconomyIntelUtils.get_known_markets(), counts, EconomyIntelUtils.get_carried_costs(counts),
        EconomyPriceUtils.get_price_modifiers(), int(WSData.get_system_counter()), EconomyPriceUtils.get_trade_skill_ratio())


func _update_signs(markets: Array, counts: Dictionary, costs: Dictionary, modifiers: Array, day: int, bonus: float) -> void:
    _day = day
    _trade_bonus = bonus
    _counts = counts
    _costs = costs
    # 情报和临时调价会原地修改，保留独立快照才能检测同长度替换。
    _markets = markets.duplicate()
    _modifiers = modifiers.duplicate(true)
    var _alive: Dictionary = {}
    if not counts.is_empty():
        for _location_code in markets:
            if not _location_code is String or not EconomyPriceUtils.has_grocery(_location_code):
                continue
            var _info: Dictionary = get_sign_info(_location_code, counts, costs)
            if _info.is_empty():
                continue
            _alive[_location_code] = true
            if not _sign_by_code.has(_location_code):
                var _sign: EconomyPriceSign = SIGN_SCENE.instantiate()
                add_child(_sign)
                _sign_by_code[_location_code] = _sign
            _sign_by_code[_location_code].setup(
                _location_code, str(_info.get("goods_uid", "")), int(_info.get("sell_price", 0))
            )

    for _location_code: String in _sign_by_code.keys():
        if not _alive.has(_location_code):
            var _old: Node = _sign_by_code[_location_code]
            _sign_by_code.erase(_location_code)
            if is_instance_valid(_old):
                _old.queue_free()


# ------------------------------------------------------------------ 给测试用

func get_sign_count() -> int:
    return _sign_by_code.size()


func get_sign(_location_code: String) -> EconomyPriceSign:
    return _sign_by_code.get(_location_code)
