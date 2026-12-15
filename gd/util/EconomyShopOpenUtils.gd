# 经营支柱 第十六轮: 货铺开张 / 押价 / 商人包圆（纯规则层）
#
# 定稿口径：
#   - 押价：押注 = 这件货的每件赚（卖价 − 下一件成本），成功率算法不变；
#           押对净 + 一份赚头并扣封顶额度，押错净 − 一份赚头；都不动货架、不动账本。
#   - 包圆：金牌掌柜在岗、这一场没接过才出；1~3 件，只挑「卖价 − 进货价 > 0」的货；
#           接了钱箱进 (卖价 − 进货价) × 件数，封顶额度扣同额；不改任何货架。
#
# 纪律（和货铺其它模块一致）：
#   - 只读 / 写这几个存档字段（pool / pool_total / pool_used / last_caravan_day / opened_once），
#     全部用 CommonUtils.get_value 带默认值读，老存档缺字段不崩
#   - 钱只走钱箱字段（FIELD_CASH），不碰钱包、不记账本；任何一步钱箱都不许变成负数
#   - 计时只用 WSData.system_counter 的整数日；不新建 Timer
#   - 「这一场在开张」一律问 EconomyShopKeepUtils，这里不留自己的场次状态
class_name EconomyShopOpenUtils
extends RefCounted


# ---------------------------------------------------------------- 文案
#
# 用词只用方案和原版里有的：货铺、钱箱、掌柜、货架、德里、赚头、商人、押价、
# 开张、包圆、封顶额度。块 5 的 EconomyShopTextConstants.gd 落地后由它收编。
const REASON_NOT_IN_LEDGER: String = "这件货不在本场账本里"
const REASON_NO_STOCK: String = "货架上没有这件货了"
const REASON_NOT_WORKING: String = "掌柜没在干活"
const REASON_NO_PROFIT: String = "这件货没有赚头，押不了"
const REASON_POOL_LOW: String = "封顶额度不够一件赚头"
const REASON_CASH_LOW: String = "钱箱不够一件赚头"
const REASON_HAGGLE_CARAVAN: String = "包圆"
const REASON_CARAVAN_NO_CLERK: String = "金牌掌柜才招得来包圆的商人"
const REASON_CARAVAN_EMPTY: String = "货架上没有卖得动的货"
const REASON_CARAVAN_NOT_COME: String = "今天没有商人来"
const REASON_CARAVAN_NO_SHOW: String = "还没开张"
const REASON_CARAVAN_DONE: String = "这场已经包圆过了"
const REASON_CARAVAN_POOL_LOW: String = "封顶额度不够一件毛利"

# 包圆只挂在金牌掌柜（3 档）上
const CARAVAN_MIN_CLERK_LEVEL: int = 3
# 包圆的件数：小城（人口 < 4000）1~2 件，别的城 2~3 件，按（城, 天）定
const CARAVAN_COUNT_SMALL: int = 2
const CARAVAN_COUNT_OTHER: int = 3
# 客群日从这一档扩容起才解锁（和结算口径同一条）
const CROWD_MIN_CAPACITY_LEVEL: int = 2


# ---------------------------------------------------------------- 小工具

static func _today() -> int:
	return int(WSData.get_system_counter())


static func _get_cash(_shop: Dictionary) -> int:
	return maxi(int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CASH, 0)), 0)


# 写钱箱：夹到不小于 0（契约「任何一步钱箱都不许变成负数」）
static func _set_cash(_shop: Dictionary, _value: int) -> void:
	_shop[EconomyShopConstants.FIELD_CASH] = maxi(_value, 0)


static func _get_clerk_level(_shop: Dictionary) -> int:
	return int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CLERK_LEVEL, 0))


static func _get_capacity_level(_shop: Dictionary) -> int:
	return int(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_CAPACITY_LEVEL, 0))


# 这一场在开张吗（押价 / 包圆都只在这场里出现）
static func _is_session_open(_location_code: String) -> bool:
	return EconomyShopKeepUtils.is_session_open(_location_code)


# 这一场接过包圆了吗（接了之后这场不再出贵客）
static func _is_caravan_done(_location_code: String) -> bool:
	return bool(EconomyShopKeepUtils.get_session(_location_code).get("caravan_accepted", false))


# 本场账本里还没卖的件（按卖货顺序的货物 uid 字符串）
static func _get_ledger_pieces(_location_code: String) -> Array:
	var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(_location_code)
	var _pieces = _ledger.get("pieces")
	if _pieces is Array:
		return _pieces
	return []


# 这件货在本场账本里吗（= 这位贵客要买的这件货）
static func _is_in_ledger(_location_code: String, _goods_uid: String) -> bool:
	for _piece in _get_ledger_pieces(_location_code):
		if str(_piece) == _goods_uid:
			return true
	return false


# 这件货的行情倍数（没有行情就是 1.0）。行情按店内日取
static func _get_market_mult(_location_code: String, _goods_uid: String) -> float:
	var _market: Dictionary = EconomyShopMarketUtils.get_market(
		_location_code, EconomyShopUtils.get_shop_day(_location_code)
	)
	return float(CommonUtils.get_value(_market, _goods_uid, 1.0))


# 客群对不对口：只有扩容档 ≥ 2 才算（档不够一律不对口）
static func _is_crowd_matched(_location_code: String, _shop: Dictionary, _goods_uid: String) -> bool:
	if _get_capacity_level(_shop) < CROWD_MIN_CAPACITY_LEVEL:
		return false
	var _crowd: String = EconomyShopMarketUtils.get_crowd(
		_location_code, EconomyShopUtils.get_shop_day(_location_code)
	)
	if StringUtils.is_empty(_crowd):
		return false
	return EconomyShopMarketUtils.crowd_matches(
		_crowd,
		EconomyPriceUtils.get_goods_base_price(_goods_uid),
		EconomyShopMarketUtils.get_goods_category(_goods_uid)
	)


# 固定随机（和 EconomyShopMarketUtils 同一套 FNV-1a，不依赖引擎 hash 实现）
static func _hash32(_text: String) -> int:
	var _hash: int = 2166136261
	for _index in range(_text.length()):
		_hash = _hash ^ _text.unicode_at(_index)
		_hash = (_hash * 16777619) & 0xFFFFFFFF
	return _hash


static func _rand_int(_location_code: String, _day: int, _salt: String, _max_value: int) -> int:
	if _max_value <= 0:
		return 0
	return _hash32(_location_code + "|" + str(_day) + "|" + _salt) % _max_value


# ---------------------------------------------------------------- 押价

# 这件货现在能不能押价：
# {"available": bool, "chance": float, "stake": int, "unit_price": int, "reason": String}
# stake = 现在卖价 − 下一件要卖的那一池的单件成本（一件赚头）
# 「有待演成交」改成「这场在开张、这件货在本场账本里」。
static func get_haggle_view(_location_code: String, _goods_uid: String) -> Dictionary:
	var _view: Dictionary = {
		"available": false,
		"chance": 0.0,
		"stake": 0,
		"unit_price": 0,
		"reason": "",
	}

	var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
	if _shop.is_empty():
		_view["reason"] = EconomyShopConstants.REASON_NOT_RENTED
		return _view
	if not EconomyShopUtils._is_shop_goods(_goods_uid):
		_view["reason"] = EconomyShopConstants.REASON_BAD_GOODS
		return _view

	var _unit_price: int = EconomyShopUtils.get_shop_sell_price(
		_location_code, _goods_uid, _get_clerk_level(_shop)
	)
	var _stake: int = _unit_price - EconomyShopUtils._get_next_unit_cost(_shop, _goods_uid)
	_view["unit_price"] = maxi(_unit_price, 0)
	_view["stake"] = maxi(_stake, 0)
	_view["chance"] = EconomyShopMarketUtils.haggle_chance(
		_get_market_mult(_location_code, _goods_uid),
		_is_crowd_matched(_location_code, _shop, _goods_uid)
	)

	# 可用条件按契约顺序挑第一个不满足的原因
	if not _is_session_open(_location_code) or not _is_in_ledger(_location_code, _goods_uid):
		_view["reason"] = REASON_NOT_IN_LEDGER
		return _view
	if EconomyShopUtils._get_stock_count_of(_shop, _goods_uid) <= 0:
		_view["reason"] = REASON_NO_STOCK
		return _view
	# 接了包圆：这一场不再出贵客
	if _is_caravan_done(_location_code):
		_view["reason"] = REASON_HAGGLE_CARAVAN
		return _view
	# 押价只在掌柜在岗时出现
	if not bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_IS_WORKING, false)):
		_view["reason"] = REASON_NOT_WORKING
		return _view
	if _stake <= 0:
		_view["reason"] = REASON_NO_PROFIT
		return _view
	if EconomyShopUtils._get_pool(_shop) < _stake:
		_view["reason"] = REASON_POOL_LOW
		return _view
	if _get_cash(_shop) < _stake:
		_view["reason"] = REASON_CASH_LOW
		return _view

	_view["available"] = true
	return _view


# 押价（冻结和结算一次做完）：
# {"ok": bool, "win": bool, "stake": int, "unit_price": int, "chance": float, "reason": String}
# _roll 传 ≥ 0 就用它（测试强制押对 / 押错），否则 randf()；_roll < chance 算押对。
#
# 押对净 + 一份赚头（冻结的退回再进一份）并扣封顶额度，押错净 − 一份赚头；
# 都不动货架、不动账本（这件货照样按账本卖出去，所以押对只是多赚一份赚头）。
static func haggle(_location_code: String, _goods_uid: String, _roll: float = -1.0) -> Dictionary:
	var _view: Dictionary = get_haggle_view(_location_code, _goods_uid)
	var _result: Dictionary = {
		"ok": false,
		"win": false,
		"stake": int(_view.get("stake", 0)),
		"unit_price": int(_view.get("unit_price", 0)),
		"chance": float(_view.get("chance", 0.0)),
		"reason": str(_view.get("reason", "")),
	}
	if not bool(_view.get("available", false)):
		return _result

	var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
	if _shop.is_empty():
		_result["reason"] = EconomyShopConstants.REASON_NOT_RENTED
		return _result

	var _stake: int = int(_view.get("stake", 0))

	# 先冻结：钱箱 −= 一件赚头（可用条件已保证钱箱够）
	_set_cash(_shop, _get_cash(_shop) - _stake)

	var _value: float = _roll if _roll >= 0.0 else randf()
	var _win: bool = _value < float(_view.get("chance", 0.0))
	_result["ok"] = true
	_result["win"] = _win
	_result["reason"] = ""
	# 这位贵客押过就用掉了（这一场记一位）
	EconomyShopKeepUtils.mark_noble_used(_location_code)

	if not _win:
		# 押错：冻结的赚头不退，货架、账本、封顶额度都不动
		EconomyTrackUtils.notify_changed()
		return _result

	# 押对：冻结额退回，再净进一份赚头（货架和账本都不动）
	_set_cash(_shop, _get_cash(_shop) + _stake + _stake)
	# 押对的那一份赚头从封顶额度里出
	EconomyShopUtils._spend_pool(_shop, _stake)
	EconomyTrackUtils.notify_changed()
	return _result


# ---------------------------------------------------------------- 商人包圆

# 这一场包圆的件数：小城 1~2 件、别的城 2~3 件，按（城, 天）定（定稿：1~3 件）
static func _get_caravan_count(_location_code: String, _day: int) -> int:
	var _population: int = EconomyShopUtils._get_population(_location_code)
	var _small: bool = _population < EconomyShopConstants.RENT_POPULATION_MID
	var _high: int = CARAVAN_COUNT_SMALL if _small else CARAVAN_COUNT_OTHER
	var _low: int = _high - 1
	return _low + _rand_int(_location_code, _day, "caravan_count", _high - _low + 1)


# 往报价货单里加一件（同种货同价就累加件数）
static func _add_offer_row(
	_goods: Array, _goods_uid: String, _unit_price: int, _profit: int
) -> void:
	for _row in _goods:
		if not (_row is Dictionary):
			continue
		if str(_row.get("goods_uid", "")) != _goods_uid:
			continue
		if int(_row.get("unit_price", 0)) != _unit_price:
			continue
		_row["count"] = int(_row.get("count", 0)) + 1
		_row["profit"] = _profit
		return
	_goods.append({
		"goods_uid": _goods_uid,
		"count": 1,
		"unit_price": _unit_price,
		"profit": _profit,
	})


# 商人包圆报价（进货转手）：
# {"available": bool, "goods": [{"goods_uid", "count", "unit_price", "profit"}],
#  "total_profit": int, "reason": String}
#
# 掌柜从城货架进货再转手：unit_price = 卖价（get_shop_sell_price），
# profit = 每件净额（卖价 − 进货价，进货价 = get_shop_buy_price），total_profit = 合计净额。
# 只挑净额 > 0 的货；件数 1~3；净额从封顶额度里出，额度不够就少给，一件都给不起就不出现。
# 不改任何货架（店铺货架和城货架都不动）。
static func get_caravan_offer(_location_code: String) -> Dictionary:
	var _result: Dictionary = {"available": false, "goods": [], "total_profit": 0, "reason": ""}

	var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
	if _shop.is_empty():
		_result["reason"] = EconomyShopConstants.REASON_NOT_RENTED
		return _result
	# 只有金牌掌柜（3 档）才招得来包圆的商人
	var _clerk_level: int = _get_clerk_level(_shop)
	if _clerk_level < CARAVAN_MIN_CLERK_LEVEL:
		_result["reason"] = REASON_CARAVAN_NO_CLERK
		return _result
	# 掌柜不在岗（停工）就不出包圆
	if not bool(CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_IS_WORKING, false)):
		_result["reason"] = REASON_NOT_WORKING
		return _result
	if not _is_session_open(_location_code):
		_result["reason"] = REASON_CARAVAN_NO_SHOW
		return _result
	if _is_caravan_done(_location_code):
		_result["reason"] = REASON_CARAVAN_DONE
		return _result
	# 包圆：骰子和闸门都用世界日，last_caravan_day 记的也是世界日
	var _last_day: int = int(
		CommonUtils.get_value(_shop, EconomyShopConstants.FIELD_LAST_CARAVAN_DAY, 0)
	)
	if not EconomyShopMarketUtils.caravan_comes(_location_code, _today(), _last_day):
		_result["reason"] = REASON_CARAVAN_NOT_COME
		return _result

	# 城货架上有货、卖价 − 进货价 > 0 的货
	var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
	var _candidate_list: Array = []
	for _goods_uid in EconomyShopUtils._get_city_shelf_uid_list(_city_data):
		var _uid: String = str(_goods_uid)
		var _unit_price: int = EconomyShopUtils.get_shop_sell_price(
			_location_code, _uid, _clerk_level
		)
		if _unit_price <= 0:
			continue
		var _buy_price: int = EconomyShopUtils.get_shop_buy_price(_location_code, _uid, _clerk_level)
		var _profit: int = _unit_price - _buy_price
		if _profit <= 0:
			continue
		_candidate_list.append({
			"goods_uid": _uid,
			"unit_price": _unit_price,
			"profit": _profit,
		})
	if _candidate_list.is_empty():
		_result["reason"] = REASON_CARAVAN_EMPTY
		return _result
	# 每件净额多的先给（同净额按 uid 排，保证同一天结果固定）
	_candidate_list.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
		if int(_a.get("profit", 0)) != int(_b.get("profit", 0)):
			return int(_a.get("profit", 0)) > int(_b.get("profit", 0))
		return str(_a.get("goods_uid", "")) < str(_b.get("goods_uid", ""))
	)

	var _want: int = _get_caravan_count(_location_code, _today())
	var _pool_left: int = EconomyShopUtils.get_pool(_location_code)
	var _goods: Array = []
	var _total_profit: int = 0
	var _pieces: int = 0
	while _pieces < _want:
		var _picked: bool = false
		for _row in _candidate_list:
			var _goods_uid: String = str(_row.get("goods_uid", ""))
			var _unit_price: int = int(_row.get("unit_price", 0))
			var _profit: int = int(_row.get("profit", 0))
			if _unit_price <= 0 or _profit <= 0:
				continue
			# 封顶不够一件净额就少给；一件都给不起就不出现
			if _profit > _pool_left:
				continue
			_pool_left -= _profit
			_total_profit += _profit
			_pieces += 1
			_picked = true
			_add_offer_row(_goods, _goods_uid, _unit_price, _profit)
			break
		if not _picked:
			break

	if _goods.is_empty():
		_result["reason"] = REASON_CARAVAN_POOL_LOW
		return _result

	_result["available"] = true
	_result["goods"] = _goods
	_result["total_profit"] = _total_profit
	return _result


# 答应或不答应：{"ok": bool, "accepted": bool, "sold": int, "profit": int, "reason": String}
# 答应 → 钱箱进合计净额、封顶额度扣同额，不改任何货架；接了之后这一场不再出贵客。
# 两种都把 last_caravan_day 记成今天（同一天不来第二次）。
static func answer_caravan(_location_code: String, _accept: bool) -> Dictionary:
	var _result: Dictionary = {
		"ok": false, "accepted": false, "sold": 0, "profit": 0, "reason": "",
	}

	var _offer: Dictionary = get_caravan_offer(_location_code)
	if not bool(_offer.get("available", false)):
		_result["reason"] = str(_offer.get("reason", ""))
		return _result

	var _shop: Dictionary = EconomyShopUtils.get_shop(_location_code)
	if _accept:
		var _applied: Dictionary = _apply_caravan_offer(_location_code, _shop, _offer)
		_result["sold"] = int(_applied.get("sold", 0))
		_result["profit"] = int(_applied.get("profit", 0))
		EconomyShopKeepUtils.mark_caravan_accepted(_location_code)

	_shop[EconomyShopConstants.FIELD_LAST_CARAVAN_DAY] = _today()
	_result["ok"] = true
	_result["accepted"] = _accept
	EconomyTrackUtils.notify_changed()
	return _result


# 真把净额收进钱箱、封顶扣同额。单独抽出来是为了让测试能直接验这本账：
# 返回 {"sold": 真转手了几件, "profit": 真扣了多少净额}
static func _apply_caravan_offer(
	_location_code: String, _shop: Dictionary, _offer: Dictionary
) -> Dictionary:
	var _sold: int = 0
	var _profit: int = 0

	# 报价即成交：单价和每件净额都用报价那一刻的数，成交时不再重算
	for _row in _offer.get("goods", []):
		if not (_row is Dictionary):
			continue
		var _goods_uid: String = str(CommonUtils.get_value(_row, "goods_uid", ""))
		var _count: int = maxi(int(CommonUtils.get_value(_row, "count", 0)), 0)
		var _piece_profit: int = maxi(int(CommonUtils.get_value(_row, "profit", 0)), 0)
		if StringUtils.is_empty(_goods_uid) or _count <= 0:
			continue
		if _piece_profit <= 0:
			continue
		_sold += _count
		_profit += _piece_profit * _count

	# 进货转手：货架一件都不动，钱箱只进净额
	if _profit > 0:
		_set_cash(_shop, _get_cash(_shop) + _profit)
		EconomyShopUtils._spend_pool(_shop, _profit)
	return {"sold": _sold, "profit": _profit}
