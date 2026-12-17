# 经营支柱 第五轮: 货铺（后端核心）
#
# 玩家在一座有杂货铺的城里租一间货铺：把背包里的杂货摆上货架，雇掌柜每天卖货 / 进货，
# 卖货的钱先进货铺钱箱，玩家随时存取。数值全在 EconomyShopConstants.gd。
#
# 纪律（和经营支柱其它模块一致）：
#   - 钱只走 WSData.get_player_money() / WSData.update_money()；账本只记钱包进出
#     （租金 / 存入 / 取出），货铺内部的卖货、进货、工钱、雇掌柜都不记钱包流水
#   - 计时只用 WSData.system_counter 的整数日；不新建 Timer、不加自动加载
#   - 存档放 EconomyUtils.get_economy_data()["shops"]，老存档没有这个键时懒初始化，
#     所有字段都用 CommonUtils.get_value 带默认值读，老存档不能崩
#   - 计价只用原版那两个函数（get_goods_base_price / get_location_price_ratio），
#     售价加成和进货折扣在这里乘，三个禁改计价函数一行不动
#   - 卖货把这批货写进该城货架（原版压价），进货从该城货架扣（原版抬价），
#     不写货架就等于绕过原版压价规则
class_name EconomyShopUtils
extends RefCounted


# 两池：货架上一格里的货可能一半是玩家摆的、一半是掌柜进的，成本分开算
const POOL_PLAYER: String = "player"
const POOL_CLERK: String = "clerk"


# 天亮日结时掌柜从开张账本里补卖了几件（摘要字段，只给界面提示用）
const FIELD_SETTLED_LEFT: String = "settled_left"


# ------------------------------------------------------------------ 存档数据


# 货铺表：{location_code: shop}
static func _get_shop_dic() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyShopConstants.DATA_KEY_SHOPS) is Dictionary):
        _data[EconomyShopConstants.DATA_KEY_SHOPS] = {}
    return _data[EconomyShopConstants.DATA_KEY_SHOPS]


# 一家店的记录（引用，改它就是改运行时数据）。没有这家店返回 {}
static func get_shop(_location_code: String) -> Dictionary:
    if StringUtils.is_empty(_location_code):
        return {}
    var _shop = _get_shop_dic().get(_location_code)
    if _shop is Dictionary:
        return _shop
    return {}


static func has_shop(_location_code: String) -> bool:
    return not get_shop(_location_code).is_empty()


static func get_shop_count() -> int:
    var _dic: Dictionary = _get_shop_dic()
    var _count: int = 0
    for _location_code: String in _dic.keys():
        if _dic[_location_code] is Dictionary:
            _count += 1
    return _count


# 新开一家店的初始记录（租摊时用）
static func _make_shop(_rent_price: int) -> Dictionary:
    return {
        EconomyShopConstants.FIELD_RENT_PRICE: _rent_price,
        EconomyShopConstants.FIELD_CASH: 0,
        EconomyShopConstants.FIELD_CLERK_LEVEL: 0,
        EconomyShopConstants.FIELD_CLERK_HIRED_DAY: 0,
        EconomyShopConstants.FIELD_WAGE_PAID_DAY: 0,
        EconomyShopConstants.FIELD_IS_WORKING: false,
        EconomyShopConstants.FIELD_ALLOW_RESTOCK: true,
        EconomyShopConstants.FIELD_CAPACITY_LEVEL: 0,
        EconomyShopConstants.FIELD_STOCK: {},
        EconomyShopConstants.FIELD_PLAYER_COUNT: {},
        EconomyShopConstants.FIELD_CLEAR_ORDERS: {},
        EconomyShopConstants.FIELD_LAST_DAY: 0,
        EconomyShopConstants.FIELD_LAST_SOLD: 0,
        EconomyShopConstants.FIELD_LAST_COST: 0,
        EconomyShopConstants.FIELD_LAST_INCOME: 0,
        EconomyShopConstants.FIELD_LAST_RESTOCK_COUNT: 0,
        EconomyShopConstants.FIELD_PENDING_SHOW: [],
        EconomyShopConstants.FIELD_POOL: 0,
        EconomyShopConstants.FIELD_POOL_TOTAL: 0,
        EconomyShopConstants.FIELD_POOL_USED: 0,
        EconomyShopConstants.FIELD_LAST_CARAVAN_DAY: 0,
        EconomyShopConstants.FIELD_OPENED_ONCE: false,
        EconomyShopConstants.FIELD_SETTLED_DAY: 0,
        EconomyShopConstants.FIELD_LAST_KEEP_DAY: 0,
        EconomyShopConstants.FIELD_DAY_LEDGER: {},
    }


# 货架库存表：{goods_uid: {"count": int, "cost": int}}
static func _get_stock(_shop: Dictionary) -> Dictionary:
    var _stock = _shop.get(EconomyShopConstants.FIELD_STOCK)
    if not (_stock is Dictionary):
        _stock = {}
        _shop[EconomyShopConstants.FIELD_STOCK] = _stock
    return _stock


# 这一家店现在压着多少件（界面追踪面板用）
static func _get_held_count(_location_code: String) -> int:
    var _count: int = 0
    for _row in get_goods_view(_location_code):
        if not (_row is Dictionary):
            continue
        if bool(_row.get("held", false)):
            _count += int(_row.get("count", 0))
    return _count


# 玩家摆上去的件数：{goods_uid: int}
static func _get_player_count_map(_shop: Dictionary) -> Dictionary:
    var _map = _shop.get(EconomyShopConstants.FIELD_PLAYER_COUNT)
    if not (_map is Dictionary):
        _map = {}
        _shop[EconomyShopConstants.FIELD_PLAYER_COUNT] = _map
    return _map


# 玩家摆的件数。读时按货架总件数夹住：坏存档 player_count 大于 count 也不会算错
static func _get_player_count(_shop: Dictionary, _goods_uid: String) -> int:
    var _count: int = maxi(int(CommonUtils.get_value(_get_player_count_map(_shop), _goods_uid, 0)), 0)
    return mini(_count, _get_stock_count_of(_shop, _goods_uid))


static func _set_player_count(_shop: Dictionary, _goods_uid: String, _count: int) -> void:
    var _map: Dictionary = _get_player_count_map(_shop)
    if _count > 0:
        _map[_goods_uid] = _count
    else:
        _map.erase(_goods_uid)


# 亏本清掉表：{goods_uid: true}。老存档没这个键时懒初始化，按空读
static func _get_clear_orders(_shop: Dictionary) -> Dictionary:
    var _map = _shop.get(EconomyShopConstants.FIELD_CLEAR_ORDERS)
    if not (_map is Dictionary):
        _map = {}
        _shop[EconomyShopConstants.FIELD_CLEAR_ORDERS] = _map
    return _map


# 货架上所有货一共几件
static func _get_stock_count(_shop: Dictionary) -> int:
    var _stock: Dictionary = _get_stock(_shop)
    var _count: int = 0
    for _goods_uid: String in _stock.keys():
        _count += maxi(int(CommonUtils.get_value(_stock[_goods_uid], EconomyShopConstants.STOCK_FIELD_COUNT, 0)), 0)
    return _count


# 货架上某一种货几件
static func _get_stock_count_of(_shop: Dictionary, _goods_uid: String) -> int:
    var _stock: Dictionary = _get_stock(_shop)
    return maxi(int(CommonUtils.get_value(_stock.get(_goods_uid), EconomyShopConstants.STOCK_FIELD_COUNT, 0)), 0)


# 这一格的记录（引用）。没有返回 {}
static func _get_stock_entry(_shop: Dictionary, _goods_uid: String) -> Dictionary:
    var _entry = _get_stock(_shop).get(_goods_uid)
    if _entry is Dictionary:
        return _entry
    return {}


# 池的单件成本 = int(round(池成本合计 ÷ 池件数))；池空返回 0。判定和显示用同一个数
static func _pool_unit_cost(_pool_cost: int, _pool_count: int) -> int:
    if _pool_count <= 0:
        return 0
    return maxi(int(round(float(maxi(_pool_cost, 0)) / float(_pool_count))), 0)


# 掌柜件数：总件数减玩家件数，读时算死
static func _get_clerk_count(_shop: Dictionary, _goods_uid: String) -> int:
    return maxi(_get_stock_count_of(_shop, _goods_uid) - _get_player_count(_shop, _goods_uid), 0)


# 玩家池单件成本（摆货那一刻的快照摊到每件）
static func _get_player_unit_cost(_shop: Dictionary, _goods_uid: String) -> int:
    var _entry: Dictionary = _get_stock_entry(_shop, _goods_uid)
    return _pool_unit_cost(
        int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_PLAYER_COST, 0)),
        _get_player_count(_shop, _goods_uid)
    )


# 掌柜池单件成本（= 掌柜当初进这一件的价）
static func _get_clerk_unit_cost(_shop: Dictionary, _goods_uid: String) -> int:
    var _entry: Dictionary = _get_stock_entry(_shop, _goods_uid)
    return _pool_unit_cost(
        int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_COST, 0)),
        _get_clerk_count(_shop, _goods_uid)
    )


# 下一件要卖的那一池：单件成本低的那一池（同价先卖玩家摆的）
static func _get_next_pool(_shop: Dictionary, _goods_uid: String) -> String:
    var _player_count: int = _get_player_count(_shop, _goods_uid)
    var _clerk_count: int = _get_clerk_count(_shop, _goods_uid)
    if _clerk_count <= 0:
        return POOL_PLAYER
    if _player_count <= 0:
        return POOL_CLERK
    if _get_player_unit_cost(_shop, _goods_uid) <= _get_clerk_unit_cost(_shop, _goods_uid):
        return POOL_PLAYER
    return POOL_CLERK


# 下一件要卖的那一件的成本
static func _get_next_unit_cost(_shop: Dictionary, _goods_uid: String) -> int:
    if _get_next_pool(_shop, _goods_uid) == POOL_PLAYER:
        return _get_player_unit_cost(_shop, _goods_uid)
    return _get_clerk_unit_cost(_shop, _goods_uid)


# 掌柜池成本合计（退租要扣的钱、进货存量上限都用它）
static func _get_clerk_cost_total(_shop: Dictionary) -> int:
    var _stock: Dictionary = _get_stock(_shop)
    var _total: int = 0
    for _goods_uid: String in _stock.keys():
        var _entry = _stock[_goods_uid]
        if _entry is Dictionary:
            # 掌柜件数为 0 的行不计入（坏存档里会白扣退租钱、虚占进货上限）
            var _count: int = maxi(int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_COUNT, 0)), 0)
            var _clerk_count: int = _count - mini(_get_player_count(_shop, _goods_uid), _count)
            if _clerk_count <= 0:
                continue
            _total += maxi(int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_COST, 0)), 0)
    return _total


# 往货架上加货。_cost 是掌柜从钱箱花了多少钱（玩家摆上去的填 0），
# _player_cost 是玩家池这批货的成本合计（掌柜进货填 0）。两本账分开，不混均价
static func _stock_add(
    _shop: Dictionary, _goods_uid: String, _count: int, _cost: int, _player_cost: int
) -> void:
    if _count <= 0:
        return
    var _stock: Dictionary = _get_stock(_shop)
    var _entry = _stock.get(_goods_uid)
    if not (_entry is Dictionary):
        _entry = {
            EconomyShopConstants.STOCK_FIELD_COUNT: 0,
            EconomyShopConstants.STOCK_FIELD_COST: 0,
            EconomyShopConstants.STOCK_FIELD_PLAYER_COST: 0,
        }
        _stock[_goods_uid] = _entry
    _entry[EconomyShopConstants.STOCK_FIELD_COUNT] = (
        int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_COUNT, 0)) + _count
    )
    _entry[EconomyShopConstants.STOCK_FIELD_COST] = (
        int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_COST, 0)) + maxi(_cost, 0)
    )
    _entry[EconomyShopConstants.STOCK_FIELD_PLAYER_COST] = (
        int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_PLAYER_COST, 0))
        + maxi(_player_cost, 0)
    )


# 从货架上减货，返回真正减掉的件数。_pool 指定减哪一池（卖货传要卖的那池，取回传玩家池）。
# 成本按同比例摊掉（一件一件减时就是减 int(round(池成本 ÷ 池件数))），池空成本清 0
static func _stock_reduce(
    _shop: Dictionary, _goods_uid: String, _count: int, _pool: String
) -> int:
    if _count <= 0:
        return 0
    var _stock: Dictionary = _get_stock(_shop)
    var _entry = _stock.get(_goods_uid)
    if not (_entry is Dictionary):
        return 0

    var _have: int = maxi(int(CommonUtils.get_value(_entry, EconomyShopConstants.STOCK_FIELD_COUNT, 0)), 0)
    var _player: int = mini(_get_player_count(_shop, _goods_uid), _have)
    var _pool_count: int = _player if _pool == POOL_PLAYER else maxi(_have - _player, 0)
    var _take: int = mini(_count, _pool_count)
    if _take <= 0:
        return 0

    var _cost_key: String = (
        EconomyShopConstants.STOCK_FIELD_PLAYER_COST if _pool == POOL_PLAYER
        else EconomyShopConstants.STOCK_FIELD_COST
    )
    var _pool_cost: int = maxi(int(CommonUtils.get_value(_entry, _cost_key, 0)), 0)
    var _cut_cost: int = int(round(float(_pool_cost) * float(_take) / float(_pool_count)))
    _entry[_cost_key] = 0 if _pool_count - _take <= 0 else maxi(_pool_cost - _cut_cost, 0)

    if _pool == POOL_PLAYER:
        _set_player_count(_shop, _goods_uid, _player - _take)

    _entry[EconomyShopConstants.STOCK_FIELD_COUNT] = _have - _take
    if int(_entry[EconomyShopConstants.STOCK_FIELD_COUNT]) <= 0:
        _stock.erase(_goods_uid)
        _set_player_count(_shop, _goods_uid, 0)
        _get_clear_orders(_shop).erase(_goods_uid)
    return _take


# ------------------------------------------------------------------ 小工具


static func _ok() -> Dictionary:
    return {"ok": true, "reason": ""}


static func _fail(_reason: String) -> Dictionary:
    return {"ok": false, "reason": _reason}


static func _today() -> int:
    return int(WSData.get_system_counter())


# 这间店已经结到哪一天（老存档没这个字段 → 0）
static func _get_settled_day(_location_code: String) -> int:
    return int(CommonUtils.get_value(get_shop(_location_code), EconomyShopConstants.FIELD_SETTLED_DAY, 0))


# 这间店当前的日子 = max(已结到哪一天, 世界日)。
# 平时它等于世界日，行为和第十四轮完全一样；守店预支之后它停在世界日前面，
# 世界日追上来之前，行情 / 客群 / 待演出账记日 / 工钱 / 封顶周期都按它取。
# 这间店当前的日子：有开张账本时就是账本那一天（= 已结日 + 1，开张后铺子走在前一天），
# 否则 = max(已结到哪一天, 世界日)。
# 平时它等于世界日，行为和第十四轮完全一样；开张后它停在世界日前面，
# 世界日追上来之前，行情 / 客群 / 工钱 / 封顶周期都按它取。
static func get_shop_day(_location_code: String) -> int:
    var _ledger_day: int = _get_ledger_day(_location_code)
    if _ledger_day > 0:
        return _ledger_day
    return maxi(_get_settled_day(_location_code), _today())

# 提前结过几天（已结到哪一天 − 世界日），不小于 0
static func get_day_ahead(_location_code: String) -> int:
    return maxi(_get_settled_day(_location_code) - _today(), 0)


# 从店铺记录反查它的城（_settle_shop_day 的签名只带店铺记录）
static func _get_shop_location(_shop: Dictionary) -> String:
    var _dic: Dictionary = _get_shop_dic()
    for _location_code: String in _dic.keys():
        if _dic[_location_code] is Dictionary and is_same(_dic[_location_code], _shop):
            return str(_location_code)
    return ""


static func _get_population(_location_code: String) -> int:
    return int(CommonUtils.get_value(WSLocationData.get_city_data(_location_code), "population_total", 0))


# 货铺只收杂货类商品（原版货架上能买卖的那些货，不是装备）
static func _is_shop_goods(_goods_uid: String) -> bool:
    if StringUtils.is_empty(_goods_uid):
        return false
    if not GoodsUtils.is_commodity(_goods_uid):
        return false
    return EconomyPriceUtils.get_goods_base_price(_goods_uid) > 0


# 这城这种货的行情玩家知道吗（打听过，或者我们自己在这儿开着货铺）
static func _is_market_known(_location_code: String) -> bool:
    if StringUtils.is_empty(_location_code):
        return false
    return EconomyIntelUtils.is_market_known(_location_code) or has_shop(_location_code)


# ------------------------------------------------------------------ 查询：钱和价钱


# 租金按人口分三档：< 4000 小城，4000~9000 中城，> 9000 大城
# 经营支柱 M4 v3: 按原版城镇关系档位乘以租金系数（默认关系 0 为 1.0，不变）
static func get_rent_price(_location_code: String) -> int:
    var _population: int = _get_population(_location_code)
    var _base: int = EconomyShopConstants.RENT_PRICE_HIGH
    if _population < EconomyShopConstants.RENT_POPULATION_MID:
        _base = EconomyShopConstants.RENT_PRICE_LOW
    elif _population <= EconomyShopConstants.RENT_POPULATION_HIGH:
        _base = EconomyShopConstants.RENT_PRICE_MID
    var _mult: float = EconomyTrade2Utils.get_shop_rent_multiplier(_location_code)
    return int(round(float(_base) * _mult))


static func get_clerk_wage(_level: int) -> int:
    if _level <= 0:
        return 0
    return int(EconomyShopConstants.CLERK_WAGE.get(clampi(_level, 1, EconomyShopConstants.CLERK_MAX_LEVEL), 0))


static func get_clerk_name(_level: int) -> String:
    return str(EconomyShopConstants.CLERK_NAME.get(clampi(_level, 0, EconomyShopConstants.CLERK_MAX_LEVEL), ""))


# 雇到 / 升到这一档要补的差价（从钱箱扣）。已经在这一档或更高返回 0
static func get_clerk_hire_cost(_location_code: String, _level: int) -> int:
    var _target: int = clampi(_level, 0, EconomyShopConstants.CLERK_MAX_LEVEL)
    var _current: int = clampi(
        int(CommonUtils.get_value(get_shop(_location_code), EconomyShopConstants.FIELD_CLERK_LEVEL, 0)),
        0,
        EconomyShopConstants.CLERK_MAX_LEVEL
    )
    var _target_cost: int = int(EconomyShopConstants.CLERK_TOTAL_COST.get(_target, 0))
    var _current_cost: int = int(EconomyShopConstants.CLERK_TOTAL_COST.get(_current, 0))
    return maxi(_target_cost - _current_cost, 0)


static func get_capacity(_location_code: String) -> int:
    var _level: int = int(
        CommonUtils.get_value(get_shop(_location_code), EconomyShopConstants.FIELD_CAPACITY_LEVEL, 0)
    )
    return int(EconomyShopConstants.CAPACITY_BY_LEVEL.get(clampi(_level, 0, EconomyShopConstants.CAPACITY_MAX_LEVEL), 20))


# 升下一档货架要花多少钱（从钱箱扣）。已经最大返回 0
static func get_capacity_upgrade_cost(_location_code: String) -> int:
    var _level: int = int(
        CommonUtils.get_value(get_shop(_location_code), EconomyShopConstants.FIELD_CAPACITY_LEVEL, 0)
    )
    if _level >= EconomyShopConstants.CAPACITY_MAX_LEVEL:
        return 0
    return int(EconomyShopConstants.CAPACITY_UPGRADE_COST.get(_level + 1, 0))


static func get_cash(_location_code: String) -> int:
    return maxi(int(CommonUtils.get_value(get_shop(_location_code), EconomyShopConstants.FIELD_CASH, 0)), 0)


static func _get_sell_bonus(_clerk_level: int) -> float:
    if _clerk_level <= 0:
        return 0.0
    return float(
        EconomyShopConstants.CLERK_SELL_BONUS.get(clampi(_clerk_level, 1, EconomyShopConstants.CLERK_MAX_LEVEL), 0.0)
    )


static func _get_buy_discount(_clerk_level: int) -> float:
    if _clerk_level <= 0:
        return 0.0
    return float(
        EconomyShopConstants.CLERK_BUY_DISCOUNT.get(clampi(_clerk_level, 1, EconomyShopConstants.CLERK_MAX_LEVEL), 0.0)
    )


# 货铺卖一件：原价 × 价格比例 × (1 + 售价加成)
# 卖一件要先把这一件算进货架，所以比例按 plus_count = 1 算（和原版杂货铺左边列表同一口径）
static func get_shop_sell_price(_location_code: String, _goods_uid: String, _clerk_level: int) -> int:
    var _base: int = EconomyPriceUtils.get_goods_base_price(_goods_uid)
    if _base <= 0:
        return 0
    var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_location_code, _goods_uid, 1)
    return int(float(_base) * _ratio * (1.0 + _get_sell_bonus(_clerk_level)))


# 掌柜进一件：原价 × 0.7 × 价格比例 × (1 - 进货折扣)
# 进货会从该城货架扣货，所以比例按 plus_count = 0 算（按当前货架价）
static func get_shop_buy_price(_location_code: String, _goods_uid: String, _clerk_level: int) -> int:
    var _base: int = EconomyPriceUtils.get_goods_base_price(_goods_uid)
    if _base <= 0:
        return 0
    var _ratio: float = EconomyPriceUtils.get_location_price_ratio(_location_code, _goods_uid)
    return int(
        float(_base) * MWConfig.MY_COMMODITY_ITEMS_PRICE_RATIO * _ratio * (1.0 - _get_buy_discount(_clerk_level))
    )


# 每天最多卖多少德里（按人口算）：int(人口 × 0.15)。整数算，不用浮点乘
static func _get_daily_budget(_location_code: String) -> int:
    return (
        _get_population(_location_code)
        * EconomyShopConstants.DAILY_BUDGET_POPULATION_PERCENT
        / 100
    )


# 掌柜进货存量上限：掌柜池成本合计不能超过 int(日预算 × 0.7)
static func _get_restock_cost_cap(_location_code: String) -> int:
    return (
        _get_daily_budget(_location_code) * EconomyShopConstants.RESTOCK_COST_CAP_PERCENT / 100
    )


# 卖价不是 0（发霉的食物这种 0 价货不卖）
static func _is_profitable_sale(_sell_price: int, _buy_price: int) -> bool:
    if _sell_price <= 0:
        return false
    return _sell_price >= _buy_price


# 有赚头才进货：每件赚 ≥ max(10, 卖价 × 5%)
static func _is_worth_restock(_sell_price: int, _buy_price: int) -> bool:
    if _sell_price <= 0:
        return false
    var _profit: int = _sell_price - _buy_price
    var _threshold: int = maxi(
        EconomyShopConstants.RESTOCK_MIN_PROFIT,
        int(float(_sell_price) * EconomyShopConstants.RESTOCK_MIN_PROFIT_RATIO)
    )
    return _profit >= _threshold


# ------------------------------------------------------------------ 查询：能不能租


static func can_rent(_location_code: String) -> Dictionary:
    if StringUtils.is_empty(_location_code) or WSLocationData.get_city_data(_location_code).is_empty():
        return _fail(EconomyShopConstants.REASON_NO_CITY)
    if not EconomyPriceUtils.has_grocery(_location_code):
        return _fail(EconomyShopConstants.REASON_NO_GROCERY)
    if has_shop(_location_code):
        return _fail(EconomyShopConstants.REASON_ALREADY_OPEN)
    if get_shop_count() >= EconomyShopConstants.MAX_SHOPS_TOTAL:
        return _fail(EconomyShopConstants.REASON_TOO_MANY_SHOPS)
    if WSData.get_player_money() < get_rent_price(_location_code):
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_MONEY)
    return _ok()


# ------------------------------------------------------------------ 查询：给界面看的表


# 别的城（玩家知道行情的）里这种货卖得最高的那一条。没有返回 {}
static func _get_other_city_best(_location_code: String, _goods_uid: String) -> Dictionary:
    var _best: Dictionary = {}
    var _best_price: int = -1
    for _entry in EconomyIntelUtils.get_intel_list():
        if not (_entry is Dictionary):
            continue
        if str(CommonUtils.get_value(_entry, "kind", "")) != EconomyIntelUtils.KIND_SELL:
            continue
        if str(CommonUtils.get_value(_entry, "commodity_uid", "")) != _goods_uid:
            continue
        var _other_code: String = str(CommonUtils.get_value(_entry, "location_code", ""))
        if StringUtils.is_empty(_other_code) or _other_code == _location_code:
            continue
        if not _is_market_known(_other_code):
            continue
        var _price: int = int(CommonUtils.get_value(_entry, "price", 0))
        if _price <= _best_price:
            continue
        _best_price = _price
        _best = {
            "city": WSLocationData.get_location_name(_other_code),
            "price": _price,
            "day": int(CommonUtils.get_value(_entry, "day", 0)),
        }
    return _best


# 货架上的每一种货一行，每件赚多的排前面。
# 每行 14 个键（界面契约，见货铺最终方案-界面 §1）：uid / name / count / sell_price /
# other_city / other_price / other_day / your_cost / profit / player_count / clerk_count /
# clerk_cost / held / clear_on。死字段 buy_price 已删：进货判定直接调 get_shop_buy_price，
# 界面也不上屏（它唯一读点原来在行脚本里）。
static func get_goods_view(_location_code: String) -> Array:
    var _result: Array = []
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _result

    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    var _clear_orders: Dictionary = _get_clear_orders(_shop)
    var _stock: Dictionary = _get_stock(_shop)
    for _goods_uid: String in _stock.keys():
        var _count: int = maxi(
            int(CommonUtils.get_value(_stock[_goods_uid], EconomyShopConstants.STOCK_FIELD_COUNT, 0)), 0
        )
        if _count <= 0:
            continue
        var _sell_price: int = get_shop_sell_price(_location_code, _goods_uid, _clerk_level)
        var _next_cost: int = _get_next_unit_cost(_shop, _goods_uid)
        var _other: Dictionary = _get_other_city_best(_location_code, _goods_uid)
        _result.append({
            "uid": _goods_uid,
            "name": EconomyPriceUtils.get_goods_name(_goods_uid),
            "count": _count,
            "sell_price": _sell_price,
            "other_city": str(_other.get("city", "")),
            "other_price": int(_other.get("price", 0)),
            "other_day": int(_other.get("day", 0)),
            "your_cost": _get_player_unit_cost(_shop, _goods_uid),
            "profit": _sell_price - _next_cost,
            "player_count": _get_player_count(_shop, _goods_uid),
            "clerk_count": _get_clerk_count(_shop, _goods_uid),
            "clerk_cost": _get_clerk_unit_cost(_shop, _goods_uid),
            "held": _sell_price <= 0 or _sell_price < _next_cost,
            "clear_on": bool(_clear_orders.get(_goods_uid, false)),
        })

    _result.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        return int(_a.get("profit", 0)) > int(_b.get("profit", 0))
    )
    return _result


# 背包里能摆上货架的货，一种一行。7 个键：uid / name / count / cost_avg /
# sell_price / profit / held——摆之前就看见会不会亏。
# cost_avg 取背包均价（get_avg_cost），不是本城买价。
static func get_bag_goods_view(_location_code: String) -> Array:
    var _result: Array = []
    var _count_map: Dictionary = {}
    for _goods_json in WSData.get_player_goods():
        if not (_goods_json is Dictionary):
            continue
        var _item = _goods_json.get("item", {})
        if not (_item is Dictionary):
            continue
        var _goods_uid: String = str(CommonUtils.get_value(_item, "uid", ""))
        if not _is_shop_goods(_goods_uid):
            continue
        var _count: int = int(CommonUtils.get_value(_goods_json, "count", 0))
        if _count <= 0:
            continue
        _count_map[_goods_uid] = int(_count_map.get(_goods_uid, 0)) + _count

    var _shop: Dictionary = get_shop(_location_code)
    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    for _goods_uid: String in _count_map.keys():
        var _cost_avg: int = maxi(EconomyIntelUtils.get_avg_cost(_goods_uid), 0)
        var _sell_price: int = get_shop_sell_price(_location_code, _goods_uid, _clerk_level)
        _result.append({
            "uid": _goods_uid,
            "name": EconomyPriceUtils.get_goods_name(_goods_uid),
            "count": int(_count_map[_goods_uid]),
            "cost_avg": _cost_avg,
            "sell_price": _sell_price,
            "profit": _sell_price - _cost_avg,
            "held": _sell_price <= 0 or _sell_price < _cost_avg,
        })
    return _result


# 掌柜停工的原因；正常干活返回空串
static func _get_stop_reason(_shop: Dictionary, _day: int) -> String:
    if _shop.is_empty():
        return EconomyShopConstants.REASON_NOT_RENTED

    var _clerk_level: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))
    if _clerk_level <= 0:
        return EconomyShopConstants.REASON_STOP_NO_CLERK

    var _today: int = _day
    var _paid_day: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_WAGE_PAID_DAY, _today))
    var _wage: int = get_clerk_wage(_clerk_level)
    if _today - _paid_day >= TeamConfig.WAGES_INTERVAL_DAYS:
        if int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0)) < _wage:
            return EconomyShopConstants.REASON_STOP_NO_CASH
    return ""


# 一家店的汇总，界面直接用
static func get_summary(_location_code: String) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    # 守店预支期间按店里最后一天取数（平时等于世界日）
    var _day: int = get_shop_day(_location_code)
    return {
        "cash": get_cash(_location_code),
        "stock_count": _get_stock_count(_shop),
        "capacity": get_capacity(_location_code),
        # 这座城一天只卖得动多少德里（界面顶行直接用这个数）
        "day_budget": _get_daily_budget(_location_code),
        "clerk_level": _clerk_level,
        "clerk_name": get_clerk_name(_clerk_level),
        "wage": get_clerk_wage(_clerk_level),
        "allow_restock": bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_ALLOW_RESTOCK, true)),
        "is_working": bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_IS_WORKING, false)),
        "stop_reason": _get_stop_reason(_shop, _day),
        "last_day_sold": int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_SOLD, 0)),
        "last_day_income": int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_INCOME, 0)),
        "last_day_cost": int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_COST, 0)),
        "last_day_restock_count": int(
            CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_RESTOCK_COUNT, 0)
        ),
        "last_day_restock_cost": int(
            CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_RESTOCK_COST, 0)
        ),
        # 第十四轮：加成池 / 行情 / 客群 / 待演出 / 金色目标
        "pool": get_pool(_location_code),
        "market_today": EconomyShopMarketUtils.get_market(_location_code, _day),
        "market_tomorrow": EconomyShopMarketUtils.get_market_tomorrow(_location_code, _day),
        "crowd": _get_crowd_today(_shop, _location_code, _day),
        "pending_count": _get_pending_show_list(_shop).size(),
        "pending_days": _get_pending_days(_shop),
        # 守店：这间店已经结到哪一天 / 提前结过几天（老存档 0 / 0）
        "settled_day": _get_settled_day(_location_code),
        "day_ahead": get_day_ahead(_location_code),
        # 天亮日结时掌柜从账本里补卖了几件（没开张过、没账本为 0）
        "settled_left": int(CommonUtils.get_value(_shop, FIELD_SETTLED_LEFT, 0)),
        "goal": get_goal(_location_code),
    }


# 今日客流（只读换算，不改规则）：
# sold = 今天已卖件数，can_sell = 剩余日预算 ÷ 货架上最低卖价
static func get_traffic_view(_location_code: String) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return {"sold": 0, "can_sell": 0}
    var _sold: int = 0
    var _income: int = 0
    if int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_DAY, 0)) == get_shop_day(_location_code):
        _sold = maxi(int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_SOLD, 0)), 0)
        _income = maxi(int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_INCOME, 0)), 0)
    var _left: int = maxi(_get_daily_budget(_location_code) - _income, 0)
    var _min_price: int = _get_min_sell_price(_location_code, _shop)
    var _can_sell: int = 0
    if _min_price > 0:
        _can_sell = _left / _min_price
    return {"sold": _sold, "can_sell": _can_sell}


# 货架上卖得动的货里最低的卖价（没有返回 0）
static func _get_min_sell_price(_location_code: String, _shop: Dictionary) -> int:
    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    var _min: int = 0
    var _stock: Dictionary = _get_stock(_shop)
    for _goods_uid: String in _stock.keys():
        if _get_stock_count_of(_shop, _goods_uid) <= 0:
            continue
        var _price: int = get_shop_sell_price(_location_code, _goods_uid, _clerk_level)
        if _price <= 0:
            continue
        if _min <= 0 or _price < _min:
            _min = _price
    return _min


# 追踪面板那一行：只有掌柜停工才出一行，平时返回空数组；多家店只报最该提醒的那一家
# （第十五轮起不再提醒「生意攒满 3 天」：开张不再回放，攒的日子已经没意义）
static func get_track_lines() -> Array:
    var _dic: Dictionary = _get_shop_dic()
    var _codes: Array = []
    for _location_code: String in _dic.keys():
        if not (_dic[_location_code] is Dictionary):
            continue
        _codes.append(str(_location_code))
    if _codes.is_empty():
        return []
    _codes.sort()

    # 一、掌柜停工（钱箱不够付工钱）最急
    for _code in _codes:
        if _get_stop_reason(_dic[_code], get_shop_day(str(_code))) == EconomyShopConstants.REASON_STOP_NO_CASH:
            return [{"text": EconomyShopConstants.TRACK_LINE_STOP
                % WSLocationData.get_location_name(_code)}]
    return []


# ------------------------------------------------------------------ 第十四轮：待演出账 / 加成池 / 需求 / 金色目标


# 待演出账：每卖出一件记一条 {"day", "goods_uid", "unit_price"}
static func _get_pending_show_list(_shop: Dictionary) -> Array:
    var _list = _shop.get(EconomyShopConstants.FIELD_PENDING_SHOW)
    if not (_list is Array):
        _list = []
        _shop[EconomyShopConstants.FIELD_PENDING_SHOW] = _list
    return _list


# 待演出账里有几个有卖货的日子
static func _get_pending_days(_shop: Dictionary) -> int:
    var _days: Array = []
    for _entry in _get_pending_show_list(_shop):
        var _day: int = int(CommonUtils.get_value(_entry, "day", 0))
        if not _days.has(_day):
            _days.append(_day)
    return _days.size()


# 只留最近 PENDING_SHOW_MAX_DAYS 个有卖货的日子，更早的丢掉（只丢演出，钱早已进钱箱）
static func _prune_pending_show(_shop: Dictionary) -> void:
    var _list: Array = _get_pending_show_list(_shop)
    var _days: Array = []
    for _entry in _list:
        var _day: int = int(CommonUtils.get_value(_entry, "day", 0))
        if not _days.has(_day):
            _days.append(_day)
    if _days.size() <= EconomyShopConstants.PENDING_SHOW_MAX_DAYS:
        return
    _days.sort()
    var _oldest_keep: int = int(_days[_days.size() - EconomyShopConstants.PENDING_SHOW_MAX_DAYS])
    var _kept: Array = []
    for _entry in _list:
        if int(CommonUtils.get_value(_entry, "day", 0)) >= _oldest_keep:
            _kept.append(_entry)
    _shop[EconomyShopConstants.FIELD_PENDING_SHOW] = _kept


# 本期封顶额度的上限：当期净利 × 10%，净利为负按 0 算，没有起步值。
# 当期净利 = 本期累计（卖货收入 − 进货花的钱）− 本期工钱；工钱在发工钱那天才结，
# 这里按掌柜当前档位一期要付的工钱先扣。
static func _get_pool_cap(_total: int, _wage: int) -> int:
    return int(maxi(_total - _wage, 0) * EconomyShopConstants.POOL_RATE_PERCENT / 100)


# 本期工钱：掌柜当前档位一期要付的工钱（没雇掌柜是 0）
static func _get_period_wage(_shop: Dictionary) -> int:
    return get_clerk_wage(
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))
    )


# 本期累计已结算净利（老存档没这个字段按 0）
static func _get_pool_total(_shop: Dictionary) -> int:
    return maxi(int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_POOL_TOTAL, 0)), 0)


# 本期已经用掉的额度（老存档没这个字段按 0）
static func _get_pool_used(_shop: Dictionary) -> int:
    return maxi(int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_POOL_USED, 0)), 0)


# 可用余额（不为负、不超上限）。老存档缺 pool 字段时按公式重算，不崩
static func _get_pool(_shop: Dictionary) -> int:
    if _shop.is_empty():
        return 0
    var _cap: int = _get_pool_cap(_get_pool_total(_shop), _get_period_wage(_shop))
    if not _shop.has(EconomyShopConstants.FIELD_POOL):
        return maxi(_cap - _get_pool_used(_shop), 0)
    return clampi(
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_POOL, _cap)), 0, _cap
    )


# 本期还能用多少额度（界面 / 押价 / 包圆都读这个）
static func get_pool(_location_code: String) -> int:
    return _get_pool(get_shop(_location_code))


# 花掉额度：可用余额减、本期已用加，返回真正花掉的数
static func _spend_pool(_shop: Dictionary, _amount: int) -> int:
    var _have: int = _get_pool(_shop)
    var _spend: int = mini(maxi(_amount, 0), _have)
    if _spend <= 0:
        return 0
    _shop[EconomyShopConstants.FIELD_POOL] = _have - _spend
    _shop[EconomyShopConstants.FIELD_POOL_USED] = _get_pool_used(_shop) + _spend
    return _spend


# 发工钱那天 = 周期切换：累计和已用清零，可用回到 0（新一轮从 0 开始攒）
static func _reset_pool(_shop: Dictionary) -> void:
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = 0
    _shop[EconomyShopConstants.FIELD_POOL_USED] = 0
    _shop[EconomyShopConstants.FIELD_POOL] = 0


# 封顶额度：本期累计（卖货收入 − 进货花的钱）加进去，可用按公式重算（工钱在公式里扣）；
# 发工钱那天（周期切换）累计和已用清零、可用回到 0
static func _update_pool(_shop: Dictionary, _wage_paid: int) -> void:
    if _wage_paid > 0:
        _reset_pool(_shop)
        return
    var _income: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_INCOME, 0))
    var _restock_cost: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_RESTOCK_COST, 0)
    )
    _shop[EconomyShopConstants.FIELD_POOL_TOTAL] = maxi(
        _get_pool_total(_shop) + _income - _restock_cost, 0
    )
    _shop[EconomyShopConstants.FIELD_POOL] = maxi(
        _get_pool_cap(_get_pool_total(_shop), _get_period_wage(_shop)) - _get_pool_used(_shop), 0
    )

# 今天的客群：扩容档 < 2 返回空串（还没解锁客群日）
static func _get_crowd_today(_shop: Dictionary, _location_code: String, _day: int) -> String:
    if int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CAPACITY_LEVEL, 0)) < 2:
        return ""
    return EconomyShopMarketUtils.get_crowd(_location_code, _day)


# 这种货今天能卖几件：首格 3 件 + 第 2 格 1 件 + 行情 ±1 + 客群 ±1，日预算另外封顶。
# 客群没解锁（_crowd 为空）时客群那一项是 0，不多卖。
static func _get_demand(
    _shop: Dictionary, _goods_uid: String, _market: Dictionary, _crowd: String
) -> int:
    var _count: int = _get_stock_count_of(_shop, _goods_uid)
    if _count <= 0:
        return 0
    var _slot_count: int = int(ceil(float(_count) / float(EconomyShopConstants.SLOT_SIZE)))
    var _market_mult: float = float(_market.get(_goods_uid, 1.0))
    var _crowd_mult: float = 0.0
    if StringUtils.is_not_empty(_crowd):
        _crowd_mult = EconomyShopMarketUtils.crowd_mult(
            _crowd,
            EconomyPriceUtils.get_goods_base_price(_goods_uid),
            EconomyShopMarketUtils.get_goods_category(_goods_uid)
        )
    return EconomyShopMarketUtils.demand_total(_slot_count, _market_mult, _crowd_mult)


# 金色目标：永远只有一个，按定稿顺序取第一个没完成的
# 雇掌柜 → 开张一次 → 扩容 40 → 掌柜 2 档 → 扩容 60 → 掌柜 3 档 → 第二间 → 第三间
static func get_goal(_location_code: String) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    var _clerk_level: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))
    var _capacity_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CAPACITY_LEVEL, 0)
    )
    var _opened: bool = bool(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_OPENED_ONCE, false)
    )
    var _cash: int = get_cash(_location_code)

    if _clerk_level <= 0:
        return _make_goal(
            EconomyShopConstants.GOAL_NAME_HIRE_CLERK,
            get_clerk_hire_cost(_location_code, 1), _cash
        )
    if not _opened:
        return _make_goal(EconomyShopConstants.GOAL_NAME_OPEN_ONCE, 0, _cash)
    if _capacity_level <= 0:
        return _make_goal(
            EconomyShopConstants.GOAL_NAME_UPGRADE_CAPACITY,
            get_capacity_upgrade_cost(_location_code), _cash
        )
    if _clerk_level <= 1:
        return _make_goal(
            EconomyShopConstants.GOAL_NAME_UPGRADE_CLERK,
            get_clerk_hire_cost(_location_code, 2), _cash
        )
    if _capacity_level <= 1:
        return _make_goal(
            EconomyShopConstants.GOAL_NAME_UPGRADE_CAPACITY,
            get_capacity_upgrade_cost(_location_code), _cash
        )
    if _clerk_level <= 2:
        return _make_goal(
            EconomyShopConstants.GOAL_NAME_UPGRADE_CLERK,
            get_clerk_hire_cost(_location_code, 3), _cash
        )

    # 第二间 / 第三间：还差那座城的租金；没城可租就 done
    var _shop_count: int = get_shop_count()
    if _shop_count <= 1:
        return _goal_open_another(
            EconomyShopConstants.GOAL_NAME_OPEN_SECOND, _cash, _location_code
        )
    return _goal_open_another(
        EconomyShopConstants.GOAL_NAME_OPEN_THIRD, _cash, _location_code
    )


# 第二间 / 第三间的目标：cost 用能租的那座城的租金
static func _goal_open_another(
    _name: String, _cash: int, _location_code: String
) -> Dictionary:
    var _other: Dictionary = _get_rentable_other_city(_location_code)
    if _other.is_empty():
        return {"name": _name, "cost": 0, "remain": 0, "done": true}
    return _make_goal(_name, int(_other.get("rent_price", 0)), _cash)


static func _make_goal(_name: String, _cost: int, _cash: int) -> Dictionary:
    return {
        "name": _name,
        "cost": _cost,
        "remain": maxi(0, _cost - _cash),
        "done": false,
    }


# 别的城还有没有能租的（结构上能租：有杂货铺、没开、店铺数没到上限）
static func _get_rentable_other_city(_location_code: String) -> Dictionary:
    if get_shop_count() >= EconomyShopConstants.MAX_SHOPS_TOTAL:
        return {}
    var _codes: Array = []
    for _code: String in WSLocationData.city_data.keys():
        var _other_code: String = str(_code)
        if _other_code == _location_code:
            continue
        if has_shop(_other_code):
            continue
        if not EconomyPriceUtils.has_grocery(_other_code):
            continue
        _codes.append(_other_code)
    if _codes.is_empty():
        return {}
    _codes.sort()
    var _first: String = str(_codes[0])
    return {"location_code": _first, "rent_price": get_rent_price(_first)}


# ------------------------------------------------------------------ 操作：租摊 / 退租


static func rent(_location_code: String) -> Dictionary:
    var _check: Dictionary = can_rent(_location_code)
    if not bool(_check.get("ok", false)):
        return _check

    var _rent_price: int = get_rent_price(_location_code)
    if not WSData.update_money(- _rent_price):
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_MONEY)

    # 租金直接从钱包扣，账本记「货铺租金」
    EconomyUtils.record_spend(_rent_price, EconomyConstants.CATEGORY_SHOP_RENT)
    _get_shop_dic()[_location_code] = _make_shop(_rent_price)
    EconomyTrackUtils.notify_changed()
    return _ok()


# 退租：玩家自摆件全部免费回背包，掌柜的货也回背包；
# 退款 = 钱箱 − 掌柜池成本，差额从钱包补并记「货铺本金」；钱包不够就拒绝并报差多少
static func close_shop(_location_code: String) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)

    # 先算钱：不够就整笔拒绝，货架和钱箱都不动
    var _clerk_cost: int = _get_clerk_cost_total(_shop)
    var _cash: int = get_cash(_location_code)
    var _refund: int = _cash - _clerk_cost
    if _refund < 0:
        var _need: int = - _refund
        var _wallet: int = WSData.get_player_money()
        if _wallet < _need or not WSData.update_money(- _need):
            # 提示写「还差多少」：要补的钱减去钱包里现有的
            return _fail(EconomyShopConstants.REASON_CLOSE_NEED_MONEY % (_need - _wallet))
        EconomyUtils.record_spend(_need, EconomyConstants.CATEGORY_SHOP_DEPOSIT)
        _refund = 0

    var _stock: Dictionary = _get_stock(_shop)
    for _goods_uid: String in _stock.keys():
        var _count: int = maxi(
            int(CommonUtils.get_value(_stock[_goods_uid], EconomyShopConstants.STOCK_FIELD_COUNT, 0)), 0
        )
        if _count > 0:
            _add_to_bag(_goods_uid, _count)

    if _refund > 0:
        WSData.update_money(_refund)
        EconomyUtils.record_income(_refund, EconomyConstants.CATEGORY_SHOP_WITHDRAW)

    _get_shop_dic().erase(_location_code)
    EconomyTrackUtils.notify_changed()
    return _ok()


# ------------------------------------------------------------------ 操作：钱箱


static func deposit(_location_code: String, _amount: int) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)
    if _amount <= 0:
        return _fail(EconomyShopConstants.REASON_BAD_AMOUNT)
    if WSData.get_player_money() < _amount:
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_MONEY)

    if not WSData.update_money(- _amount):
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_MONEY)

    _shop[EconomyShopConstants.FIELD_CASH] = get_cash(_location_code) + _amount
    # 存入是钱包出去，账本记「货铺本金」
    EconomyUtils.record_spend(_amount, EconomyConstants.CATEGORY_SHOP_DEPOSIT)
    # 钱箱里有钱了，停工的掌柜立刻回来干活
    _refresh_working_state(_shop, get_shop_day(_location_code))
    EconomyTrackUtils.notify_changed()
    return _ok()


static func withdraw(_location_code: String, _amount: int) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)
    if _amount <= 0:
        return _fail(EconomyShopConstants.REASON_BAD_AMOUNT)
    if get_cash(_location_code) < _amount:
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_CASH)

    _shop[EconomyShopConstants.FIELD_CASH] = get_cash(_location_code) - _amount
    WSData.update_money(_amount)
    # 取出是钱包进来，账本记「货铺取款」
    EconomyUtils.record_income(_amount, EconomyConstants.CATEGORY_SHOP_WITHDRAW)
    _refresh_working_state(_shop, get_shop_day(_location_code))
    EconomyTrackUtils.notify_changed()
    return _ok()


# ------------------------------------------------------------------ 操作：掌柜


# 钱箱够不够付这期工钱；不够就停工（不卖不进货），够了就照常干活
static func _refresh_working_state(_shop: Dictionary, _day: int) -> void:
    if _shop.is_empty():
        return

    var _clerk_level: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))
    if _clerk_level <= 0:
        _shop[EconomyShopConstants.FIELD_IS_WORKING] = false
        return

    var _today: int = _day
    var _paid_day: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_WAGE_PAID_DAY, _today))
    var _wage_due: bool = _today - _paid_day >= TeamConfig.WAGES_INTERVAL_DAYS
    if not _wage_due:
        _shop[EconomyShopConstants.FIELD_IS_WORKING] = true
        return

    var _wage: int = get_clerk_wage(_clerk_level)
    var _cash: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0))
    _shop[EconomyShopConstants.FIELD_IS_WORKING] = _cash >= _wage


static func hire_clerk(_location_code: String, _level: int) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)
    if _level < 1 or _level > EconomyShopConstants.CLERK_MAX_LEVEL:
        return _fail(EconomyShopConstants.REASON_CLERK_LEVEL)

    var _current_level: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))
    if _level <= _current_level:
        return _fail(EconomyShopConstants.REASON_CLERK_SAME_LEVEL)

    var _cost: int = get_clerk_hire_cost(_location_code, _level)
    var _cash: int = get_cash(_location_code)
    if _cash < _cost:
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_CASH)

    _shop[EconomyShopConstants.FIELD_CASH] = _cash - _cost
    # 第一次雇：记下雇佣日和这一期工钱的起算日；升级不动起算日
    if _current_level <= 0:
        _shop[EconomyShopConstants.FIELD_CLERK_HIRED_DAY] = get_shop_day(_location_code)
        _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = get_shop_day(_location_code)
    _shop[EconomyShopConstants.FIELD_CLERK_LEVEL] = _level
    _refresh_working_state(_shop, get_shop_day(_location_code))
    EconomyTrackUtils.notify_changed()
    return _ok()


static func fire_clerk(_location_code: String) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)

    _shop[EconomyShopConstants.FIELD_CLERK_LEVEL] = 0
    _shop[EconomyShopConstants.FIELD_IS_WORKING] = false
    EconomyTrackUtils.notify_changed()
    return _ok()


# ------------------------------------------------------------------ 操作：摆货 / 取回


static func add_goods(_location_code: String, _goods_uid: String, _count: int) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)
    if _count <= 0:
        return _fail(EconomyShopConstants.REASON_BAD_AMOUNT)
    if not _is_shop_goods(_goods_uid):
        return _fail(EconomyShopConstants.REASON_BAD_GOODS)
    if _get_stock_count(_shop) + _count > get_capacity(_location_code):
        return _fail(EconomyShopConstants.REASON_SHELF_FULL)

    # 件数不够时 subtract_goods_by_uid 会静默少扣，所以先自己核对
    var _goods_list: Array = WSData.get_player_goods()
    if LocationUtils.get_goods_count(_goods_list, _goods_uid) < _count:
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_BAG_GOODS)

    # 摆货那一刻的快照：扣背包之前读背包均价（背包空返回 0，a = 0 就记 0，不估、不兜底）
    var _avg_cost: int = EconomyIntelUtils.get_avg_cost(_goods_uid)
    GoodsUtils.subtract_goods_by_uid(_goods_list, _goods_uid, _count)
    WSData.save_my_goods(_goods_list)
    # 玩家摆上去的货不花钱箱：掌柜池成本记 0，玩家池成本记 件数 × 快照均价
    _stock_add(_shop, _goods_uid, _count, 0, _count * maxi(_avg_cost, 0))
    _set_player_count(_shop, _goods_uid, _get_player_count(_shop, _goods_uid) + _count)
    EconomyTrackUtils.notify_changed()

    # 卖价超过这座城一天卖得动的量：不拦，只提示（货照样摆上，随时免费取回）
    var _result: Dictionary = _ok()
    var _sell_price: int = get_shop_sell_price(
        _location_code, _goods_uid,
        int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))
    )
    var _budget: int = _get_daily_budget(_location_code)
    if _sell_price > _budget:
        _result["notice"] = "卖价 %d 超过这座城一天卖得动的 %d 德里" % [_sell_price, _budget]
    return _result


static func remove_goods(_location_code: String, _goods_uid: String, _count: int) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)
    if _count <= 0:
        return _fail(EconomyShopConstants.REASON_BAD_AMOUNT)
    # 只能取回玩家自己摆的那部分：要的件数超过玩家件数就整笔拒绝
    if _count > _get_player_count(_shop, _goods_uid):
        return _fail(EconomyShopConstants.REASON_PLAYER_ONLY)

    var _taken: int = _stock_reduce(_shop, _goods_uid, _count, POOL_PLAYER)
    if _taken > 0:
        _add_to_bag(_goods_uid, _taken)
    EconomyTrackUtils.notify_changed()
    return _ok()


# 允许 / 不允许掌柜自己进货
static func set_allow_restock(_location_code: String, _allow: bool) -> void:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return
    _shop[EconomyShopConstants.FIELD_ALLOW_RESTOCK] = _allow
    EconomyTrackUtils.notify_changed()


# 亏本清掉 / 取消清掉：开了这行压着的货不论亏多少都卖，再点一次取消
static func set_clear_order(_location_code: String, _goods_uid: String, _clear: bool) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)
    if _get_stock_count_of(_shop, _goods_uid) <= 0:
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_STOCK)

    var _map: Dictionary = _get_clear_orders(_shop)
    if _clear:
        _map[_goods_uid] = true
    else:
        _map.erase(_goods_uid)
    EconomyTrackUtils.notify_changed()
    return _ok()

# 扩货架：钱从钱箱扣（货铺自己的开销，不动钱包，所以不记账本）
static func upgrade_capacity(_location_code: String) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return _fail(EconomyShopConstants.REASON_NOT_RENTED)

    var _cost: int = get_capacity_upgrade_cost(_location_code)
    if _cost <= 0:
        return _fail(EconomyShopConstants.REASON_CAPACITY_MAX)

    var _cash: int = get_cash(_location_code)
    if _cash < _cost:
        return _fail(EconomyShopConstants.REASON_NOT_ENOUGH_CASH)

    var _level: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CAPACITY_LEVEL, 0))
    _shop[EconomyShopConstants.FIELD_CASH] = _cash - _cost
    _shop[EconomyShopConstants.FIELD_CAPACITY_LEVEL] = _level + 1
    EconomyTrackUtils.notify_changed()
    return _ok()


# ------------------------------------------------------------------ 背包和该城货架


static func _add_to_bag(_goods_uid: String, _count: int) -> void:
    if _count <= 0:
        return
    var _goods_list: Array = WSData.get_player_goods()
    GoodsUtils.add_goods(_goods_list, _goods_uid, _count)
    WSData.save_my_goods(_goods_list)


# 该城货架上有这种货几件
static func _shelf_count(_city_data: Dictionary, _goods_uid: String) -> int:
    var _shelf = _city_data.get("goods_grocery", [])
    if not (_shelf is Array):
        return 0
    for _entry in _shelf:
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item", {})
        if _item is Dictionary and str(_item.get("uid", "")) == _goods_uid:
            return maxi(int(CommonUtils.get_value(_entry, "count", 0)), 0)
    return 0


# 把货写进该城货架库存：同种货就加到那一格上，没有就新开一格。
# 抄 EconomyConsignUtils._add_to_shelf()：不写货架就等于绕过原版压价规则。
static func _add_to_shelf(_city_data: Dictionary, _goods_uid: String, _count: int) -> void:
    if _count <= 0:
        return
    var _shelf = _city_data.get("goods_grocery", [])
    if not (_shelf is Array):
        _shelf = []
        _city_data["goods_grocery"] = _shelf

    for _entry in _shelf:
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item", {})
        if _item is Dictionary and str(_item.get("uid", "")) == _goods_uid:
            _entry["count"] = int(CommonUtils.get_value(_entry, "count", 0)) + _count
            return

    _shelf.append({"item": {"uid": _goods_uid}, "count": _count})


# 从该城货架扣货（原版抬价）。倒序扣、扣到 0 删格、夹到不低于 0，返回真正扣掉的件数。
static func _shelf_remove(_city_data: Dictionary, _goods_uid: String, _count: int) -> int:
    var _shelf = _city_data.get("goods_grocery", [])
    if not (_shelf is Array) or _count <= 0:
        return 0

    var _remaining: int = _count
    var _removed: int = 0
    var _index: int = _shelf.size() - 1
    while _index >= 0 and _remaining > 0:
        var _entry = _shelf[_index]
        if _entry is Dictionary:
            var _item = _entry.get("item", {})
            if _item is Dictionary and str(_item.get("uid", "")) == _goods_uid:
                var _have: int = maxi(int(CommonUtils.get_value(_entry, "count", 0)), 0)
                var _take: int = mini(_have, _remaining)
                _entry["count"] = _have - _take
                _remaining -= _take
                _removed += _take
                if _have - _take <= 0:
                    _shelf.remove_at(_index)
        _index -= 1
    return _removed


# ------------------------------------------------------------------ 第十五轮：开张账本
#
# 开张和被动日结卖的是同一份账：一天一份日预算（day = 已结日 + 1），账本按卖货
# 顺序存着还没卖的件，每件一个货物 uid。开张时一件一件卖（sell_next_piece），
# 卖剩的留给下一个日结由掌柜补卖完（_settle_shop_day），所以两条路径逐笔相同。
#
# 账本结构（存在店铺记录里，键 FIELD_DAY_LEDGER）：
#   day          这份预算属于哪一天（= 已结日 + 1）
#   clerk_level  建账本时的掌柜档位（定价一直用它，中途升级掌柜不影响这份预算）
#   pieces       还没卖的件，每件一个货物 uid 字符串，按卖货顺序
#   budget       这份预算的日预算（德里）
#   income       已经卖了多少德里；sold 已经卖了几件；loss 卖出成本 − 收入的累计（可正可负）


# 账本（引用，改它就是改运行时数据）。没有账本返回 {}
static func _get_day_ledger(_shop: Dictionary) -> Dictionary:
    var _ledger = _shop.get(EconomyShopConstants.FIELD_DAY_LEDGER)
    if _ledger is Dictionary and not _ledger.is_empty():
        return _ledger
    return {}


static func get_day_ledger(_location_code: String) -> Dictionary:
    return _get_day_ledger(get_shop(_location_code))


# 账本里还没卖的件（引用）。没有账本返回空数组
static func _get_ledger_pieces(_shop: Dictionary) -> Array:
    var _result: Array = []
    var _pieces = _get_day_ledger(_shop).get("pieces")
    if _pieces is Array:
        _result = _pieces
    return _result


# 账本的日子；没账本为 0
static func _get_ledger_day(_location_code: String) -> int:
    return int(CommonUtils.get_value(get_day_ledger(_location_code), "day", 0))


# 账本没了（卖完 / 作废）
static func _clear_ledger(_shop: Dictionary) -> void:
    _shop.erase(EconomyShopConstants.FIELD_DAY_LEDGER)


# 按现状规则排「已结日 + 1」这一天要卖的件，按卖货顺序排好：
# 每件赚的从高到低，每种最多 demand 件，卖价高于日预算的 / 亏本压着的不排。
# 这里只排单子，真能不能卖由 sell_next_piece 在卖的那一刻再算（价会随货架变）。
static func _build_day_pieces(
    _location_code: String, _shop: Dictionary, _clerk_level: int, _day: int
) -> Array:
    var _pieces: Array = []
    var _budget: int = _get_daily_budget(_location_code)
    var _market: Dictionary = EconomyShopMarketUtils.get_market(_location_code, _day)
    var _crowd: String = _get_crowd_today(_shop, _location_code, _day)
    var _clear_orders: Dictionary = _get_clear_orders(_shop)
    var _stock: Dictionary = _get_stock(_shop)
    var _candidates: Array = []
    for _goods_uid: String in _stock.keys():
        if _get_stock_count_of(_shop, _goods_uid) <= 0:
            continue
        var _sell_price: int = get_shop_sell_price(_location_code, _goods_uid, _clerk_level)
        if _sell_price <= 0 or _sell_price > _budget:
            continue
        var _next_cost: int = _get_next_unit_cost(_shop, _goods_uid)
        if _sell_price < _next_cost and not bool(_clear_orders.get(_goods_uid, false)):
            continue
        _candidates.append({
            "uid": _goods_uid,
            "profit": _sell_price - _next_cost,
            "demand": _get_demand(_shop, _goods_uid, _market, _crowd),
        })

    _candidates.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        return int(_a.get("profit", 0)) > int(_b.get("profit", 0))
    )

    for _candidate in _candidates:
        var _goods_uid: String = str(_candidate.get("uid", ""))
        var _count: int = mini(
            int(_candidate.get("demand", 0)), _get_stock_count_of(_shop, _goods_uid)
        )
        for _index in range(_count):
            _pieces.append(_goods_uid)
    return _pieces


# 按现状规则给指定的一天排一份账本并落存档，返回账本；没东西可卖返回 {}
static func _make_ledger_for_day(
    _location_code: String, _shop: Dictionary, _day: int
) -> Dictionary:
    var _clerk_level: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0)
    )
    var _budget: int = _get_daily_budget(_location_code)
    var _pieces: Array = _build_day_pieces(_location_code, _shop, _clerk_level, _day)
    if _pieces.is_empty():
        return {}

    var _new_ledger: Dictionary = {
        "day": _day,
        "clerk_level": _clerk_level,
        "pieces": _pieces,
        "budget": _budget,
        "income": 0,
        "sold": 0,
        "loss": 0,
    }
    _shop[EconomyShopConstants.FIELD_DAY_LEDGER] = _new_ledger
    return _new_ledger


# 按现状规则建「店内日 + 1」的账本并落存档，返回账本；建不了返回 {}
# 同一个世界日重复开张不会重排：已经有这一天的账本就原样返回（不多卖）
static func build_day_ledger(_location_code: String) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return {}

    # 这一份预算属于「店内日 + 1」：店里停在世界日前面时（刚租、刚开张）也算世界日
    var _day: int = maxi(_get_settled_day(_location_code), _today()) + 1
    var _ledger: Dictionary = _get_day_ledger(_shop)
    if not _ledger.is_empty():
        if int(CommonUtils.get_value(_ledger, "day", 0)) == _day:
            return _ledger
        # 旧账本日子不对（强退 / 存档回读）：先把它卖完，余下交给掌柜，再建新的
        _drain_ledger(_location_code)

    return _make_ledger_for_day(_location_code, _shop, _day)


# 这份预算里还有没有件放得下（预算花完之后判断是不是真的今天卖完了）
static func _any_piece_fits(_location_code: String, _ledger: Dictionary) -> bool:
    var _budget: int = int(CommonUtils.get_value(_ledger, "budget", 0))
    var _income: int = int(CommonUtils.get_value(_ledger, "income", 0))
    var _clerk_level: int = int(CommonUtils.get_value(_ledger, "clerk_level", 0))
    var _pieces = _ledger.get("pieces")
    if not (_pieces is Array):
        return false
    for _goods_uid in _pieces:
        var _price: int = get_shop_sell_price(_location_code, str(_goods_uid), _clerk_level)
        if _price > 0 and _income + _price <= _budget:
            return true
    return false


# 把账本里剩下的件全部卖完，然后清账本（旧账本日子不对时用）
static func _drain_ledger(_location_code: String) -> void:
    var _shop: Dictionary = get_shop(_location_code)
    var _guard: int = 0
    while _guard < 1024:
        _guard += 1
        sell_next_piece(_location_code)
        if _get_ledger_pieces(_shop).is_empty():
            break
    _clear_ledger(_shop)


# 卖账本第一件。成功：货架少一件、该城货架多一件、钱箱进卖价、
# 账本 income/sold/loss 累加、pieces 去掉第一件，并更新 FIELD_LAST_DAY / LAST_SOLD /
# LAST_INCOME / LAST_COST（和被动日结同一套字段）。
#   卖不出去（没货 / 卖价高于日预算 / 亏本且没点「亏本清掉」）：这件从账本去掉，
#     返回 ok=false + reason。
#   这件卖出去会超过这份预算：这件从账本去掉；剩下的件全都放不下了才清空账本
#     （今天卖完了），返回 ok=false + reason="budget"。
#   没有账本或已卖空：返回 {"ok": false, "reason": "done"}
static func sell_next_piece(_location_code: String) -> Dictionary:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return {"ok": false, "reason": "done"}

    var _ledger: Dictionary = _get_day_ledger(_shop)
    var _pieces: Array = _get_ledger_pieces(_shop)
    if _ledger.is_empty() or _pieces.is_empty():
        return {"ok": false, "reason": "done"}

    var _goods_uid: String = str(_pieces[0])
    var _clerk_level: int = int(CommonUtils.get_value(_ledger, "clerk_level", 0))
    var _budget: int = int(CommonUtils.get_value(_ledger, "budget", 0))
    var _income: int = int(CommonUtils.get_value(_ledger, "income", 0))
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if _city_data.is_empty():
        return {"ok": false, "reason": "done"}

    # 每卖一件该城货架就多一件，价会跟着降（原版压价规则）：所以价要在卖的那一刻重算
    var _sell_price: int = get_shop_sell_price(_location_code, _goods_uid, _clerk_level)
    var _next_cost: int = _get_next_unit_cost(_shop, _goods_uid)
    var _reason: String = ""
    if _get_stock_count_of(_shop, _goods_uid) <= 0:
        _reason = "stock"
    elif _sell_price <= 0 or _sell_price > _budget:
        _reason = "price"
    elif _sell_price < _next_cost \
            and not bool(_get_clear_orders(_shop).get(_goods_uid, false)):
        _reason = "cost"
    elif _income + _sell_price > _budget:
        _reason = "budget"

    if StringUtils.is_not_empty(_reason):
        _pieces.remove_at(0)
        if _reason == "budget" and _any_piece_fits(_location_code, _ledger):
            # 这份预算里还有别的件放得下（便宜的那种）：只去掉这一件，接着卖下一件
            return {"ok": false, "reason": _reason}
        if _reason == "budget":
            # 剩下的件一件也放不进了：今天卖完了
            _pieces.clear()
        return {"ok": false, "reason": _reason}

    var _next_pool: String = _get_next_pool(_shop, _goods_uid)
    if _stock_reduce(_shop, _goods_uid, 1, _next_pool) <= 0:
        _pieces.remove_at(0)
        return {"ok": false, "reason": "stock"}
    _add_to_shelf(_city_data, _goods_uid, 1)
    _shop[EconomyShopConstants.FIELD_CASH] = get_cash(_location_code) + _sell_price

    _ledger["income"] = _income + _sell_price
    _ledger["sold"] = int(CommonUtils.get_value(_ledger, "sold", 0)) + 1
    _ledger["loss"] = int(CommonUtils.get_value(_ledger, "loss", 0)) + _next_cost - _sell_price
    _pieces.remove_at(0)

    # 和被动日结同一套字段：当天卖了什么，摘要和追踪面板直接读
    _shop[EconomyShopConstants.FIELD_LAST_DAY] = int(CommonUtils.get_value(_ledger, "day", 0))
    _shop[EconomyShopConstants.FIELD_LAST_SOLD] = int(_ledger["sold"])
    _shop[EconomyShopConstants.FIELD_LAST_INCOME] = int(_ledger["income"])
    _shop[EconomyShopConstants.FIELD_LAST_COST] = maxi(0, int(_ledger["loss"]))

    # 压货卖完了就把「亏本清掉」指令清掉
    if _get_stock_count_of(_shop, _goods_uid) <= 0:
        _get_clear_orders(_shop).erase(_goods_uid)

    return {
        "ok": true,
        "goods_uid": _goods_uid,
        "unit_price": _sell_price,
        "income": _sell_price,
        "left": _pieces.size(),
    }


# 清老存档的待演出账（钱早已在钱箱），返回清掉几条
static func clear_pending_show(_location_code: String) -> int:
    var _shop: Dictionary = get_shop(_location_code)
    if _shop.is_empty():
        return 0
    var _list: Array = _get_pending_show_list(_shop)
    var _count: int = _list.size()
    if _count > 0:
        _shop[EconomyShopConstants.FIELD_PENDING_SHOW] = []
    return _count


# ------------------------------------------------------------------ 每日结算


# 每日链调一次（lead 挂在 MWorldScene 每日链、EconomyConsignUtils.on_day_pass() 之前）：
# 工钱 → 卖货 → 进货。不发每日消息，统计写进 last_* 给界面和追踪面板读。
static func on_day_pass() -> void:
    var _dic: Dictionary = _get_shop_dic()
    if _dic.is_empty():
        return

    var _today: int = int(WSData.get_system_counter())
    var _changed: bool = false
    for _location_code: String in _dic.keys():
        var _shop = _dic[_location_code]
        if not (_shop is Dictionary):
            continue
        # 一天只结算一次：读档重放、测试里重复调都不会重复卖货。
        # 守店预支过的店 settled_day 已经在世界日前面，整间跳过，不再重复卖
        if int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_SETTLED_DAY, 0)) >= _today:
            continue
        _settle_shop_day(_shop, _today, true)
        _shop[EconomyShopConstants.FIELD_SETTLED_DAY] = _today
        _changed = true

    if _changed:
        EconomyTrackUtils.notify_changed()


# 一间店结一天（_day 是店内日号）：工钱 → 卖货 → 进货 → 封顶额度。
# 卖货走账本：有这一天的账本就先把剩下的件卖完，没有就现建一份再卖完，卖完清账本。
# 开张过的店账本已经卖过一半：那天的统计由 sell_next_piece 逐笔累加好了，这里不再清零。
# 返回这一天每一笔成交 [{day, goods_uid, unit_price}]，没有成交返回空数组。
static func _settle_shop_day(_shop: Dictionary, _day: int, _record: bool) -> Array:
    var _location_code: String = _get_shop_location(_shop)
    if StringUtils.is_empty(_location_code):
        return []

    # 旧账本（强退 / 读档留下的、日子不对的）先卖完，余下交给掌柜
    var _ledger: Dictionary = _get_day_ledger(_shop)
    if not _ledger.is_empty() and int(CommonUtils.get_value(_ledger, "day", 0)) != _day:
        _drain_ledger(_location_code)
        _ledger = {}

    # 这一天的账本是不是开张时就建好了（那统计已经在账本里，别清）
    var _from_ledger: bool = not _ledger.is_empty()

    var _today: int = _day
    _shop[EconomyShopConstants.FIELD_LAST_DAY] = _today
    if not _from_ledger:
        _shop[EconomyShopConstants.FIELD_LAST_SOLD] = 0
        _shop[EconomyShopConstants.FIELD_LAST_INCOME] = 0
        _shop[EconomyShopConstants.FIELD_LAST_COST] = 0
    _shop[EconomyShopConstants.FIELD_LAST_RESTOCK_COUNT] = 0
    _shop[EconomyShopConstants.FIELD_LAST_RESTOCK_COST] = 0
    _shop[FIELD_SETTLED_LEFT] = 0

    var _clerk_level: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))
    if _clerk_level <= 0:
        # 没雇掌柜：货摆着不卖；开张卖剩的也作废（没掌柜的店作废）
        _shop[EconomyShopConstants.FIELD_IS_WORKING] = false
        _clear_ledger(_shop)
        return []

    # 当天真发出去的工钱（发工钱那天加成池清零）
    var _cash_before_wage: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0))
    _pay_wage_if_due(_shop, _clerk_level, _today)
    var _wage_paid: int = maxi(
        _cash_before_wage - int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0)), 0
    )
    if _wage_paid <= 0 and _from_ledger \
            and int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_WAGE_PAID_DAY, -1)) == _today:
        # 开张时已经查过工钱、扣过这期：池子照样按「发工钱那天清零」算
        _wage_paid = get_clerk_wage(_clerk_level)
    if not bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_IS_WORKING, false)):
        # 掌柜停工：日结不卖不进货，开张卖剩的也作废
        _clear_ledger(_shop)
        return []

    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if _city_data.is_empty():
        return []

    var _sold_result: Dictionary = _sell_one_day(
        _location_code, _shop, _city_data, _clerk_level, _day, _record
    )
    _shop[EconomyShopConstants.FIELD_LAST_INCOME] = int(_sold_result.get("income", 0))
    var _entries: Array = _sold_result.get("entries", [])
    if _from_ledger:
        # 开张卖剩的，掌柜在天亮日结补卖了几件
        _shop[FIELD_SETTLED_LEFT] = _entries.size()

    if bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_ALLOW_RESTOCK, true)):
        _restock_one_day(_location_code, _shop, _city_data, _clerk_level)

    # 加成池：卖货、进货之后算当天净利，池子只加净利的 10%
    _update_pool(_shop, _wage_paid)
    return _entries


# 工钱每 20 天一期，从钱箱扣。钱箱不够 → 掌柜停工（不卖不进货）
static func _pay_wage_if_due(_shop: Dictionary, _clerk_level: int, _today: int) -> void:
    var _paid_day: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_WAGE_PAID_DAY, _today)
    )
    if _today - _paid_day < TeamConfig.WAGES_INTERVAL_DAYS:
        _refresh_working_state(_shop, _today)
        return

    var _wage: int = get_clerk_wage(_clerk_level)
    var _cash: int = int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0))
    if _cash < _wage:
        _shop[EconomyShopConstants.FIELD_IS_WORKING] = false
        return

    _shop[EconomyShopConstants.FIELD_CASH] = _cash - _wage
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = _today
    _shop[EconomyShopConstants.FIELD_IS_WORKING] = true


# 一天卖货：建这一天的账本（没有就现建），然后一件一件卖完。
# 账本按现状规则排：每件赚的从高到低，每种最多 demand 件；亏本（卖价低于下一件要卖的
# 那一池的单件成本）压着不卖，玩家点了「亏本清掉」才卖，亏的钱记 last_day_cost；
# 卖价高于日预算的永远卖不掉。卖掉的货写进该城货架（原版压价），收入进货箱。
# 返回 {"income": 当天卖价收入, "entries": 当天每一笔成交 [{day, goods_uid, unit_price}]}。
# _record 不再用（开张不再回放，待演出账只留清老存档用）
static func _sell_one_day(
    _location_code: String, _shop: Dictionary, _city_data: Dictionary, _clerk_level: int,
    _day: int, _record: bool
) -> Dictionary:
    # 没有这一天的账本就现排一份（排的是 _day 这一天，不是「店内日 + 1」）
    var _ledger: Dictionary = _get_day_ledger(_shop)
    if _ledger.is_empty() or int(CommonUtils.get_value(_ledger, "day", 0)) != _day:
        _ledger = _make_ledger_for_day(_location_code, _shop, _day)
    if _ledger.is_empty():
        return {"income": 0, "entries": []}

    var _entries: Array = []
    var _guard: int = 0
    while _guard < 1024:
        _guard += 1
        var _result: Dictionary = sell_next_piece(_location_code)
        if bool(_result.get("ok", false)):
            _entries.append({
                "day": _day,
                "goods_uid": str(_result.get("goods_uid", "")),
                "unit_price": int(_result.get("unit_price", 0)),
            })
            continue
        # 这件卖不出去（没货 / 卖价高于日预算 / 亏本压着 / 这份预算放不下）：
        # 账本已经把它去掉了，接着看下一件——和原来逐候选逐件试的顺序一样
        if _get_ledger_pieces(_shop).is_empty():
            break

    var _income: int = int(CommonUtils.get_value(_ledger, "income", 0))
    _clear_ledger(_shop)
    return {"income": _income, "entries": _entries}


# 一天进货：按每件赚的从高到低补，补到每种 3 件，
# 受钱箱余额、货架容量、该城货架库存、掌柜池存量上限四个限制；
# 只进有赚头且卖价不超过日预算的。支出从钱箱扣。
static func _restock_one_day(
    _location_code: String, _shop: Dictionary, _city_data: Dictionary, _clerk_level: int
) -> void:
    var _free: int = get_capacity(_location_code) - _get_stock_count(_shop)
    if _free <= 0:
        return
    if get_cash(_location_code) <= 0:
        return

    # 掌柜池成本合计不能超过 int(日预算 × 0.7)：已经到顶就不进了
    var _budget: int = _get_daily_budget(_location_code)
    var _cost_cap: int = _get_restock_cost_cap(_location_code)
    var _pool_cost: int = _get_clerk_cost_total(_shop)
    if _pool_cost >= _cost_cap:
        return

    var _candidates: Array = []
    for _goods_uid: String in _get_city_shelf_uid_list(_city_data):
        if _get_stock_count_of(_shop, _goods_uid) >= EconomyShopConstants.RESTOCK_TARGET_COUNT:
            continue
        var _buy_price: int = get_shop_buy_price(_location_code, _goods_uid, _clerk_level)
        var _sell_price: int = get_shop_sell_price(_location_code, _goods_uid, _clerk_level)
        # 卖价超过这座城一天卖得动的量：进了也永远卖不掉，一件不进
        if _sell_price > _budget:
            continue
        if not _is_worth_restock(_sell_price, _buy_price):
            continue
        _candidates.append({"uid": _goods_uid, "profit": _sell_price - _buy_price})

    _candidates.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        return int(_a.get("profit", 0)) > int(_b.get("profit", 0))
    )

    var _bought_count: int = 0
    var _bought_cost: int = 0
    for _candidate in _candidates:
        var _goods_uid: String = str(_candidate.get("uid", ""))
        while _free > 0:
            if _get_stock_count_of(_shop, _goods_uid) >= EconomyShopConstants.RESTOCK_TARGET_COUNT:
                break
            if _shelf_count(_city_data, _goods_uid) <= 0:
                break
            # 每进一件，该城货架就少一件，价会跟着涨（原版抬价规则）
            var _buy_price: int = get_shop_buy_price(_location_code, _goods_uid, _clerk_level)
            var _sell_price: int = get_shop_sell_price(_location_code, _goods_uid, _clerk_level)
            if _buy_price <= 0 or _sell_price > _budget:
                break
            if not _is_worth_restock(_sell_price, _buy_price):
                break
            # 存量上限：一超就停
            if _pool_cost + _buy_price > _cost_cap:
                break
            var _cash: int = get_cash(_location_code)
            if _cash < _buy_price:
                break
            if _shelf_remove(_city_data, _goods_uid, 1) <= 0:
                break

            _shop[EconomyShopConstants.FIELD_CASH] = _cash - _buy_price
            _stock_add(_shop, _goods_uid, 1, _buy_price, 0)
            _pool_cost += _buy_price
            _free -= 1
            _bought_count += 1
            _bought_cost += _buy_price

    _shop[EconomyShopConstants.FIELD_LAST_RESTOCK_COUNT] = _bought_count
    _shop[EconomyShopConstants.FIELD_LAST_RESTOCK_COST] = _bought_cost


# 该城货架上有货的货 uid 列表（去重）
static func _get_city_shelf_uid_list(_city_data: Dictionary) -> Array:
    var _result: Array = []
    var _shelf = _city_data.get("goods_grocery", [])
    if not (_shelf is Array):
        return _result
    for _entry in _shelf:
        if not (_entry is Dictionary):
            continue
        var _item = _entry.get("item", {})
        if not (_item is Dictionary):
            continue
        var _goods_uid: String = str(CommonUtils.get_value(_item, "uid", ""))
        if StringUtils.is_empty(_goods_uid) or _result.has(_goods_uid):
            continue
        if int(CommonUtils.get_value(_entry, "count", 0)) <= 0:
            continue
        _result.append(_goods_uid)
    return _result
