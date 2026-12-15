# 经营支柱 第十六轮: 货铺一场开张的规则（纯规则层）
#
# 定稿口径：点「开张」→ 世界时间流动 → 客人进店当场买卖 → 卖完 / 30 秒到 / 打烊自动收场。
# 一场只卖一天：卖的是「已结日 + 1」那份日预算（账本由块 1 的 EconomyShopUtils 建），
# 卖剩的留给掌柜在下一个日结卖完。
#
# 纪律（和货铺其它模块一致）：
#   - 卖货一律走 EconomyShopUtils.sell_next_piece()：逐笔和被动日结同函数、同顺序
#   - 钱只走货铺自己的钱箱字段（FIELD_CASH）；不碰钱包、不记账本、不动世界计数
#   - 计时只用 WSData.system_counter 的整数日；位次是纯数据，不新建 Timer
#   - 铺面怎么演是块 3 / 块 4 的事，这里只出规则和数据
class_name EconomyShopKeepUtils
extends RefCounted


# ---------------------------------------------------------------- 文案
#
# 用词沿用游戏原词：开张、掌柜、钱箱、工钱、德里、卖完了。
const KEEP_REASON_OPENING: String = "这场已经在开张了"
const KEEP_REASON_SOLD_OUT: String = "今天卖完了"
const KEEP_REASON_NO_GOODS: String = "货架上没有卖得动的货"
const KEEP_REASON_NOT_IN_LEDGER: String = "这件货不在本场账本里"


# ---------------------------------------------------------------- 位次
#
# 每 2 秒进 1 位，一个店内日 15 位；账本里的真客均匀插在这 15 位里，其余看一眼就走。
const KEEP_SLOT_SECONDS: float = 2.0
const KEEP_SLOTS_PER_DAY: int = 15
# 凑数客的两种原因（和块 3 / 块 4 约定的 kind 值）
const FILLER_KIND_NONE: String = "none"
const FILLER_KIND_PRICE: String = "price"
# 凑数客骰子：_rand_int(城, 账本日, "filler" + 位次, 5) 的 0~2 没货、3~4 嫌贵
const FILLER_ROLL_MAX: int = 5
const FILLER_ROLL_NONE_MAX: int = 2


# ---------------------------------------------------------------- 内存态（不落存档）
#
# 正在开的那一场：{location_code: {"open", "caravan_accepted", "nobles_used",
#                                  "slot", "delivered", "plan_count"}}
#   slot       下一位是第几位（0 起，走满 KEEP_SLOTS_PER_DAY 就收场）
#   delivered  这场已经放进去过几位真客（真客永远取账本第一件）
#   plan_count 这场开始时账本有几件（真客按它均匀插位次）
# 关面板 / 打烊调 end_session() 清掉；账本留在存档里给掌柜下一个日结卖完。
static var _session: Dictionary = {}


# ---------------------------------------------------------------- 小工具

static func _today() -> int:
    return int(WSData.get_system_counter())


static func _get_clerk_level(_shop: Dictionary) -> int:
    return int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))


static func _is_working(_shop: Dictionary) -> bool:
    return bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_IS_WORKING, false))


# 本场状态（引用，别直接改；对外只给 get_session 的副本）
static func _session_of(_location_code: String) -> Dictionary:
    var _item = _session.get(_location_code)
    if _item is Dictionary:
        return _item
    return {}


# 账本里还没卖的件（按卖货顺序的货物 uid 字符串）
static func _get_ledger_pieces(_location_code: String) -> Array:
    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(_location_code)
    var _pieces = _ledger.get("pieces")
    if _pieces is Array:
        return _pieces
    return []


# 第 _index 位真客落在第几个位次（0 起）：第 i 笔落在 (i + 0.5) × 15 ÷ 件数 那一位。
# 件数 ≤ 15 时位次互不相同；件数比 15 多时多出来的不演（账本余下留给掌柜）。
static func _real_slot(_index: int, _plan_count: int) -> int:
    if _plan_count <= 0:
        return KEEP_SLOTS_PER_DAY
    return mini(
        int((float(_index) + 0.5) * float(KEEP_SLOTS_PER_DAY) / float(_plan_count)),
        KEEP_SLOTS_PER_DAY - 1
    )


# 有没有卖得动的货（和 _sell_one_day 挑候选同一条口径，只读不写）
static func _has_sellable_goods(_location_code: String, _shop: Dictionary) -> bool:
    var _budget: int = EconomyShopUtils._get_daily_budget(_location_code)
    var _clear_orders: Dictionary = EconomyShopUtils._get_clear_orders(_shop)
    var _clerk_level: int = _get_clerk_level(_shop)
    var _stock: Dictionary = EconomyShopUtils._get_stock(_shop)
    for _goods_uid: String in _stock.keys():
        if EconomyShopUtils._get_stock_count_of(_shop, _goods_uid) <= 0:
            continue
        var _sell_price: int = EconomyShopUtils.get_shop_sell_price(
            _location_code, _goods_uid, _clerk_level
        )
        if _sell_price <= 0 or _sell_price > _budget:
            continue
        var _next_cost: int = EconomyShopUtils._get_next_unit_cost(_shop, _goods_uid)
        if _sell_price < _next_cost and not bool(_clear_orders.get(_goods_uid, false)):
            continue
        return true
    return false


# ---------------------------------------------------------------- 能不能开张

# 这个世界日能不能开一场：{"ok": bool, "reason": String}
#
# 门槛（按顺序取第一个不满足的）：
#   1. 铺子在（否则「这座城还没有你的货铺」）
#   2. 这场没在开张
#   3. 账本还有件（接着卖），或者今天还排得出一份新账本
#      —— 账本在、但件已经卖空 = 今天卖完了；账本不在时再看 FIELD_LAST_DAY，
#         已经卖过「已结日 + 1」这份预算的也不再给（同一个世界日连开多次不多卖）
#   没掌柜 / 掌柜停工也照样能开张：自己点气泡卖，按没掌柜的价（定稿第 3 节第 2 条）。
static func can_open(_location_code: String) -> Dictionary:
    var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
    if _shop.is_empty():
        return {"ok": false, "reason": EconomyShopConstants.REASON_NOT_RENTED}

    if is_session_open(_location_code):
        return {"ok": false, "reason": KEEP_REASON_OPENING}

    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(_location_code)
    if not _ledger.is_empty():
        if _get_ledger_pieces(_location_code).is_empty():
            return {"ok": false, "reason": KEEP_REASON_SOLD_OUT}
        return {"ok": true, "reason": ""}

    # 没有账本：这份预算是不是已经卖过了（开张卖完会落 FIELD_LAST_DAY = 已结日 + 1）
    var _settled_day: int = EconomyShopUtils._get_settled_day(_location_code)
    var _last_day: int = int(
        CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_DAY, 0)
    )
    if _settled_day >= _today() and _last_day >= _settled_day + 1:
        return {"ok": false, "reason": KEEP_REASON_SOLD_OUT}

    if not _has_sellable_goods(_location_code, _shop):
        return {"ok": false, "reason": KEEP_REASON_NO_GOODS}

    return {"ok": true, "reason": ""}


# 开一场：查工钱 → 落「开张过一次」→ 建这一天的账本。
# {"ok": bool, "reason": String, "day": int}，day = 这一场卖的那一天（账本的 day）。
#
# 工钱：20 天一期，到期才扣，扣完把起算日推到这一天，所以同一个世界日开两场也只扣一次；
# 钱箱不够就掌柜停工（is_working = false），这一场只能自己卖，日结也不卖不进货。
static func begin_session(_location_code: String) -> Dictionary:
    var _can: Dictionary = can_open(_location_code)
    if not bool(_can.get("ok", false)):
        return {"ok": false, "reason": str(_can.get("reason", "")), "day": 0}

    var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
    if _shop.is_empty():
        return {"ok": false, "reason": EconomyShopConstants.REASON_NOT_RENTED, "day": 0}

    # 这一场卖的那一天 = 已结日 + 1（和 build_day_ledger 同一口径）
    var _day: int = EconomyShopUtils._get_settled_day(_location_code) + 1
    var _clerk_level: int = _get_clerk_level(_shop)
    if _clerk_level <= 0:
        _shop[EconomyShopConstants.FIELD_IS_WORKING] = false
    else:
        var _cash_before: int = int(
            CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0)
        )
        EconomyShopUtils._pay_wage_if_due(_shop, _clerk_level, _day)
        var _wage_paid: int = maxi(
            _cash_before - int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0)), 0
        )
        # 发工钱那天加成池清零（和日结里 _update_pool 的处理一致）
        if _wage_paid > 0:
            EconomyShopUtils._update_pool(_shop, _wage_paid)

    # 金色目标「开张一次」
    _shop[EconomyShopConstants.FIELD_OPENED_ONCE] = true

    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(_location_code)
    if _get_ledger_pieces(_location_code).is_empty():
        _ledger = EconomyShopUtils.build_day_ledger(_location_code)
    var _pieces: Array = _get_ledger_pieces(_location_code)
    if _pieces.is_empty():
        return {"ok": false, "reason": KEEP_REASON_NO_GOODS, "day": 0}

    _session[_location_code] = {
        "open": true,
        "caravan_accepted": false,
        "nobles_used": 0,
        "slot": 0,
        "delivered": 0,
        "plan_count": _pieces.size(),
        # 这份预算卖完了没有；开张时的已结日（天亮日结把账本清掉后，靠它认出「该建下一份了」）
        "sold_out": false,
        "settled_at_open": EconomyShopUtils._get_settled_day(_location_code),
    }
    return {
        "ok": true,
        "reason": "",
        "day": int(CommonUtils.get_value(_ledger, "day", _day)),
    }


static func is_session_open(_location_code: String) -> bool:
    return bool(_session_of(_location_code).get("open", false))


# 本场状态（副本）：{"open": bool, "caravan_accepted": bool, "nobles_used": int}
static func get_session(_location_code: String) -> Dictionary:
    var _item: Dictionary = _session_of(_location_code)
    return {
        "open": bool(_item.get("open", false)),
        "caravan_accepted": bool(_item.get("caravan_accepted", false)),
        "nobles_used": int(_item.get("nobles_used", 0)),
    }


# 这一场用过一位贵客（押价窗弹过就算）
static func mark_noble_used(_location_code: String) -> void:
    var _item: Dictionary = _session_of(_location_code)
    if _item.is_empty():
        return
    _item["nobles_used"] = int(_item.get("nobles_used", 0)) + 1


# 这一场接过包圆了（接了之后这场不再出贵客）。
# 契约 4.2 没列这个函数，是块 2 内部给 EconomyShopOpenUtils.answer_caravan 用的；
# 对外读数仍然只走 get_session() 的 caravan_accepted。
static func mark_caravan_accepted(_location_code: String) -> void:
    var _item: Dictionary = _session_of(_location_code)
    if _item.is_empty():
        return
    _item["caravan_accepted"] = true


# ---------------------------------------------------------------- 下一位客人

# 要下一位客人：
#   {"kind": "real", "goods_uid": uid, "unit_price": 当前卖价（只给画面）}  账本还有件
#   {"kind": "none" | "price", "goods_uid": uid}                            凑数客（没货 / 嫌贵）
#   {"kind": "done"}                                                        账本卖空 / 15 位走完
#
# 每调一次算进一位（块 4 收到 slot_needed 时调一次）。真客永远取账本第一件：
# 卖掉的、卖不出去被账本丢掉的，都会让第一件换人，所以这里的 delivered 一定对得上。
static func next_slot(_location_code: String) -> Dictionary:
    var _item: Dictionary = _session_of(_location_code)
    if not bool(_item.get("open", false)):
        return {"kind": "done"}

    var _slot: int = int(_item.get("slot", 0))
    var _pieces: Array = _get_ledger_pieces(_location_code)
    if _pieces.is_empty() and not bool(_item.get("sold_out", false)):
        # 天亮那次日结把上一份账本结算清掉了（已结日往前走了）：建下一份，位次接着放
        var _settled_now: int = EconomyShopUtils._get_settled_day(_location_code)
        if _settled_now > int(_item.get("settled_at_open", _settled_now)):
            EconomyShopUtils.build_day_ledger(_location_code)
            _pieces = _get_ledger_pieces(_location_code)
            _item["settled_at_open"] = _settled_now
            _item["delivered"] = 0
            _item["plan_count"] = _pieces.size()
    if _slot >= KEEP_SLOTS_PER_DAY or _pieces.is_empty():
        return {"kind": "done"}

    var _delivered: int = int(_item.get("delivered", 0))
    var _plan_count: int = int(_item.get("plan_count", 0))
    if _delivered < _plan_count and _slot >= _real_slot(_delivered, _plan_count):
        var _goods_uid: String = str(_pieces[0])
        _item["slot"] = _slot + 1
        _item["delivered"] = _delivered + 1
        return {
            "kind": "real",
            "goods_uid": _goods_uid,
            "unit_price": _get_sell_price(_location_code, _goods_uid),
        }

    var _filler: Dictionary = _make_filler(_location_code, _slot)
    _item["slot"] = _slot + 1
    return _filler


static func _get_sell_price(_location_code: String, _goods_uid: String) -> int:
    var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
    var _clerk_level: int = _get_clerk_level(_shop)
    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(_location_code)
    if not _ledger.is_empty():
        _clerk_level = int(CommonUtils.get_value(_ledger, "clerk_level", _clerk_level))
    return maxi(EconomyShopUtils.get_shop_sell_price(_location_code, _goods_uid, _clerk_level), 0)


# ---------------------------------------------------------------- 凑数客

# 第 _slot 位的凑数客：逐位掷 _rand_int(城, 账本日, "filler" + 位次, 5)，0~2 没货、3~4 嫌贵。
#   没货 = 这座城能买、货架上数量为 0 的货（候选恒有）
#   嫌贵 = 货架上有这件货、且卖价 > 当日剩余日预算（账本 budget − 已卖收入）；候选为空就改成没货
# 只读货铺和城货架，不写任何字段。
static func _make_filler(_location_code: String, _slot: int) -> Dictionary:
    var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
    var _city_list: Array = EconomyShopMarketUtils._get_candidate_uid_list(_location_code)
    if _shop.is_empty() or _city_list.is_empty():
        return {"kind": FILLER_KIND_NONE, "goods_uid": ""}

    var _day: int = _get_ledger_day(_location_code)
    var _left_budget: int = _get_left_budget(_location_code)
    var _clerk_level: int = _get_clerk_level(_shop)

    var _roll: int = EconomyShopMarketUtils._rand_int(
        _location_code, _day, "filler" + str(_slot), FILLER_ROLL_MAX
    )
    var _kind: String = FILLER_KIND_NONE if _roll <= FILLER_ROLL_NONE_MAX else FILLER_KIND_PRICE
    var _candidate_list: Array = []
    if _kind == FILLER_KIND_PRICE:
        _candidate_list = _get_price_candidate_list(
            _location_code, _shop, _clerk_level, _city_list, _left_budget
        )
        if _candidate_list.is_empty():
            _kind = FILLER_KIND_NONE
    if _kind == FILLER_KIND_NONE:
        _candidate_list = _get_empty_candidate_list(_shop, _city_list)

    return {
        "kind": _kind,
        "goods_uid": _pick_goods(_location_code, _day, _slot, _candidate_list),
    }


static func _get_ledger_day(_location_code: String) -> int:
    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(_location_code)
    if _ledger.is_empty():
        return EconomyShopUtils._get_settled_day(_location_code) + 1
    return int(CommonUtils.get_value(_ledger, "day", 0))


# 当日剩余日预算 = 账本预算 − 已经卖了多少
static func _get_left_budget(_location_code: String) -> int:
    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(_location_code)
    if _ledger.is_empty():
        return EconomyShopUtils._get_daily_budget(_location_code)
    return maxi(
        int(CommonUtils.get_value(_ledger, "budget", 0))
        - int(CommonUtils.get_value(_ledger, "income", 0)),
        0
    )


# 没货：这座城能买、货架上数量为 0 的货
static func _get_empty_candidate_list(_shop: Dictionary, _city_list: Array) -> Array:
    var _result: Array = []
    for _goods_uid in _city_list:
        var _uid: String = str(_goods_uid)
        if StringUtils.is_empty(_uid):
            continue
        if EconomyShopUtils._get_stock_count_of(_shop, _uid) > 0:
            continue
        _result.append(_uid)
    return _result


# 嫌贵：货架上有这件货，且卖价 > 当日剩余日预算
static func _get_price_candidate_list(
    _location_code: String, _shop: Dictionary, _clerk_level: int, _city_list: Array,
    _left_budget: int
) -> Array:
    var _result: Array = []
    for _goods_uid in _city_list:
        var _uid: String = str(_goods_uid)
        if StringUtils.is_empty(_uid):
            continue
        if EconomyShopUtils._get_stock_count_of(_shop, _uid) <= 0:
            continue
        var _unit_price: int = EconomyShopUtils.get_shop_sell_price(
            _location_code, _uid, _clerk_level
        )
        if _unit_price <= _left_budget:
            continue
        _result.append(_uid)
    return _result


# 候选中挑一件（同一城同一天同一位次结果固定，读档重放不变）
static func _pick_goods(
    _location_code: String, _day: int, _slot: int, _candidate_list: Array
) -> String:
    if _candidate_list.is_empty():
        return ""
    var _pick: int = EconomyShopMarketUtils._rand_int(
        _location_code, _day, "filler_goods" + str(_slot), _candidate_list.size()
    )
    return str(_candidate_list[_pick])


# ---------------------------------------------------------------- 真结算

# 真结算这一件：内部调 EconomyShopUtils.sell_next_piece()，返回它的结果原样
# （成功 {"ok": true, "goods_uid", "unit_price", "income", "left"}；
#   卖不出去 / 超预算 {"ok": false, "reason"}）。
# 只认账本第一件：传别的货说明画面和账本错位了，不动存档。
static func serve(_location_code: String, _goods_uid: String) -> Dictionary:
    if not is_session_open(_location_code):
        return {"ok": false, "reason": KEEP_REASON_SOLD_OUT}
    var _pieces: Array = _get_ledger_pieces(_location_code)
    if _pieces.is_empty():
        return {"ok": false, "reason": KEEP_REASON_SOLD_OUT}
    if str(_pieces[0]) != _goods_uid:
        return {"ok": false, "reason": KEEP_REASON_NOT_IN_LEDGER}
    var _result: Dictionary = EconomyShopUtils.sell_next_piece(_location_code)
    if _get_ledger_pieces(_location_code).is_empty():
        # 这份预算卖完了（卖空，或剩下的件都放不进预算）：这一场不再要位
        _session_of(_location_code)["sold_out"] = true
    return _result


# ---------------------------------------------------------------- 收场

# 清本场状态（打烊 / 关面板都调）；账本留着给掌柜下一个日结卖完。
static func end_session(_location_code: String) -> void:
    _session.erase(_location_code)
