# 经营支柱 第十六轮: 货铺开张规则 · 一场的流程 自动测试（块 2）
#
# 跑法（包文件锁，一次只开一个 Godot）：
#   timeout 900 flock -w 600 /tmp/r16-godot.lock env GODOT_SILENCE_ROOT_WARNING=1 \
#     /opt/godot/Godot_v4.3-stable_linux.arm64 --headless --fixed-fps 60 --path . \
#     res://tscn/test/EconShopKeepTest.tscn
#
# 用真实的 WSData、真实据点数据、真实商品表、真实原版计价函数，不用假字典。
# 店照 EconShopTest 的做法搭：租铺 → 存钱 → 雇掌柜 → 摆货。
# 这一份只管开张这一场的规则（can_open / begin_session / next_slot / serve / 工钱）；
# 押价和包圆在 EconShopOpenTest。
extends Node

const GOODS: String = "commodity_0001"
const DAY: float = 10.0
const SLOTS_PER_DAY: int = 15
# 一件赚头固定成这个数：掌柜池单价 = 现在卖价 − 45
const STAKE_WANT: int = 45

var _pass: int = 0
var _fail: int = 0

var _city: String = ""


func _ready() -> void :
	_setup()
	_test_can_open()
	_test_begin_session()
	_test_self_sell()
	_test_next_slot()
	_test_serve_guard()
	_test_sold_out()
	_test_end_session()
	_test_wage()
	_test_wage_short()
	_test_session_copy()
	print("ECON_SHOP_KEEP_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		printerr("  FAIL ", _name, " ", _detail)


# ---------------------------------------------------------------- 搭场子

func _setup() -> void :
	WSData.clear_data()
	WSLocationData.init_data()
	for _code: String in WSLocationData.city_data.keys():
		LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])

	_check("据点数据是真实的", WSLocationData.city_data.size() > 10,
		"实际 " + str(WSLocationData.city_data.size()))

	var _candidate_list: Array = []
	for _code in EconomyPriceUtils.get_grocery_location_code_list():
		_candidate_list.append(str(_code))
	_check("有杂货铺的城不少于 1 个", _candidate_list.size() >= 1,
		"实际 " + str(_candidate_list.size()))
	if _candidate_list.is_empty():
		return
	_candidate_list.sort_custom(func(_a: String, _b: String) -> bool:
		return _population(_a) > _population(_b)
	)
	_city = _candidate_list[0]
	_check("主测试城有杂货铺", EconomyPriceUtils.has_grocery(_city), _city)
	_check("主测试城日预算够卖 3 件", EconomyShopUtils._get_daily_budget(_city) >= 450,
		_city + " 预算 " + str(EconomyShopUtils._get_daily_budget(_city)))


func _population(_location_code: String) -> int:
	return int(
		CommonUtils.get_value(WSLocationData.get_city_data(_location_code), "population_total", 0)
	)


func _reset_state(_money: int, _day: float) -> void :
	WSData.player_data = {
		"money": _money,
		"team": [],
		"goods": [],
		"morale": 60.0,
	}
	WSData.system_counter = _day
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.economy_data = {}
	WSData.other_team_data = {}
	GlobalTempData.set_grocery_price_info(null)


# 世界日往前走（真游戏里日结每天都跟着走，已结日 = 世界日）
func _set_day(_day: float) -> void :
	WSData.system_counter = _day
	var _shop_data: Dictionary = _shop()
	if not _shop_data.is_empty():
		_shop_data[EconomyShopConstants.FIELD_SETTLED_DAY] = int(_day)


func _reset_shelf(_location_code: String, _goods_uid: String, _count: int) -> void :
	var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
	var _shelf: Array = []
	if _count > 0:
		_shelf.append({"item": {"uid": _goods_uid}, "count": _count})
	_city_data["goods_grocery"] = _shelf


func _shop() -> Dictionary:
	return EconomyShopUtils.get_shop(_city)


func _stock(_goods_uid: String) -> int:
	return EconomyShopUtils._get_stock_count_of(_shop(), _goods_uid)


func _cash() -> int:
	return int(CommonUtils.get_value(_shop(), EconomyShopConstants.FIELD_CASH, 0))


func _shelf_count(_goods_uid: String) -> int:
	var _city_data: Dictionary = WSLocationData.get_city_data(_city)
	return LocationUtils.get_goods_count(_city_data.get("goods_grocery", []), _goods_uid)


func _wage_paid_day() -> int:
	return int(CommonUtils.get_value(_shop(), EconomyShopConstants.FIELD_WAGE_PAID_DAY, 0))


func _last_day() -> int:
	return int(CommonUtils.get_value(_shop(), EconomyShopConstants.FIELD_LAST_DAY, 0))


func _opened_once() -> bool:
	return bool(CommonUtils.get_value(_shop(), EconomyShopConstants.FIELD_OPENED_ONCE, false))


func _is_working() -> bool:
	return bool(CommonUtils.get_value(_shop(), EconomyShopConstants.FIELD_IS_WORKING, false))


func _sell_price(_clerk_level: int) -> int:
	return EconomyShopUtils.get_shop_sell_price(_city, GOODS, _clerk_level)


func _ledger_pieces() -> Array:
	var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(_city)
	var _pieces = _ledger.get("pieces")
	if _pieces is Array:
		return _pieces
	return []


# 搭一间店：租铺 → 存钱 → 雇掌柜（0 = 不雇）→ 摆 _stock_count 件。
# 店铺记录里的「已结到哪一天」写成 _day，模拟日结已经跟上世界日（真游戏里每天都这样）。
# 不自动开张，调用方自己决定要不要 begin_session。
func _prepare(
	_clerk_level: int, _cash_value: int, _stock_count: int, _day: float = DAY
) -> void:
	_reset_state(100000, _day)
	EconomyShopKeepUtils.end_session(_city)
	_reset_shelf(_city, GOODS, 5)
	EconomyShopUtils.rent(_city)
	EconomyShopUtils.deposit(_city, 30000)
	if _clerk_level > 0:
		EconomyShopUtils.hire_clerk(_city, _clerk_level)

	var _shop_data: Dictionary = _shop()
	var _sell: int = _sell_price(_clerk_level)
	if _stock_count > 0:
		EconomyShopUtils._stock_add(
			_shop_data, GOODS, _stock_count, _stock_count * (_sell - STAKE_WANT), 0
		)
	_shop_data[EconomyShopConstants.FIELD_CASH] = _cash_value
	_shop_data[EconomyShopConstants.FIELD_SETTLED_DAY] = int(_day)
	_shop_data[EconomyShopConstants.FIELD_LAST_DAY] = 0
	_shop_data[EconomyShopConstants.FIELD_PENDING_SHOW] = []
	if _clerk_level > 0:
		_shop_data[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = int(_day)


# 一直要到真客为止（凑数客跳过），最多 SLOTS_PER_DAY 次
func _next_real() -> Dictionary:
	for _index in range(SLOTS_PER_DAY + 1):
		var _slot: Dictionary = EconomyShopKeepUtils.next_slot(_city)
		if str(_slot.get("kind", "")) == "real":
			return _slot
		if str(_slot.get("kind", "")) == "done":
			return _slot
	return {}


# ---------------------------------------------------------------- 1. can_open 的门槛

func _test_can_open() -> void :
	# 没租的城
	_reset_state(100000, DAY)
	EconomyShopKeepUtils.end_session(_city)
	var _can: Dictionary = EconomyShopKeepUtils.can_open(_city)
	_check("can_open：没租的城不能开", not bool(_can.get("ok", true)), str(_can))
	_check("can_open：原因是还没有你的货铺",
		str(_can.get("reason", "")) == EconomyShopConstants.REASON_NOT_RENTED, str(_can))

	# 有店没货
	_prepare(1, 1000, 0)
	_can = EconomyShopKeepUtils.can_open(_city)
	_check("can_open：货架空了不能开", not bool(_can.get("ok", true)), str(_can))
	_check("can_open：原因是货架上没有卖得动的货",
		str(_can.get("reason", "")) == EconomyShopKeepUtils.KEEP_REASON_NO_GOODS, str(_can))

	# 有店有货：能开
	_prepare(1, 1000, 6)
	_can = EconomyShopKeepUtils.can_open(_city)
	_check("can_open：有货能开", bool(_can.get("ok", false)), str(_can))

	# 没掌柜也能开（自己卖）
	_prepare(0, 1000, 6)
	_can = EconomyShopKeepUtils.can_open(_city)
	_check("can_open：没掌柜也能开", bool(_can.get("ok", false)), str(_can))


# ---------------------------------------------------------------- 2. begin_session：账本、opened_once、场次状态

func _test_begin_session() -> void :
	_prepare(1, 1000, 6)
	var _begin: Dictionary = EconomyShopKeepUtils.begin_session(_city)
	_check("begin_session：ok", bool(_begin.get("ok", false)), str(_begin))
	_check("begin_session：day = 已结日 + 1", int(_begin.get("day", -1)) == int(DAY) + 1,
		str(_begin))
	_check("begin_session：账本建出来了", not _ledger_pieces().is_empty(), str(_ledger_pieces()))
	_check("begin_session：落「开张过一次」", _opened_once(), str(_opened_once()))
	_check("begin_session：这场在开张", EconomyShopKeepUtils.is_session_open(_city), "false")

	var _again: Dictionary = EconomyShopKeepUtils.begin_session(_city)
	_check("begin_session：同一场再开被挡下", not bool(_again.get("ok", true)), str(_again))
	_check("begin_session：原因是这场已经在开张了",
		str(_again.get("reason", "")) == EconomyShopKeepUtils.KEEP_REASON_OPENING, str(_again))
	EconomyShopKeepUtils.end_session(_city)


# ---------------------------------------------------------------- 3. 自己卖：不点不卖，点了才卖

func _test_self_sell() -> void :
	# 没掌柜：开张之后没人自动卖
	_prepare(0, 1000, 6)
	var _begin: Dictionary = EconomyShopKeepUtils.begin_session(_city)
	_check("自己卖：没掌柜也能开张", bool(_begin.get("ok", false)), str(_begin))
	var _plan: int = _ledger_pieces().size()
	_check("自己卖：掌柜在岗 = false", not _is_working(), str(_shop().get(
		EconomyShopConstants.FIELD_IS_WORKING, "缺")))

	var _cash_before: int = _cash()
	var _stock_before: int = _stock(GOODS)
	var _shelf_before: int = _shelf_count(GOODS)

	var _slot: Dictionary = _next_real()
	_check("自己卖：要得到一位真客", str(_slot.get("kind", "")) == "real", str(_slot))
	_check("自己卖：真客就是账本第一件",
		str(_slot.get("goods_uid", "")) == str(_ledger_pieces()[0]), str(_slot))
	_check("自己卖：报价是当前卖价", int(_slot.get("unit_price", -1)) == _sell_price(0),
		str(_slot) + " 卖价 " + str(_sell_price(0)))

	# 只是「进店」不结算：钱箱、货架一件不动
	_check("自己卖：不点不卖（钱箱不动）", _cash() == _cash_before, str(_cash()))
	_check("自己卖：不点不卖（货架不动）", _stock(GOODS) == _stock_before,
		str(_stock(GOODS)))
	_check("自己卖：不点不卖（城货架不动）", _shelf_count(GOODS) == _shelf_before,
		str(_shelf_count(GOODS)))

	# 点了才卖
	var _serve: Dictionary = EconomyShopKeepUtils.serve(_city, str(_slot.get("goods_uid", "")))
	_check("自己卖：点了才卖 ok=true", bool(_serve.get("ok", false)), str(_serve))
	_check("自己卖：钱箱进卖价", _cash() == _cash_before + int(_serve.get("income", -1)),
		str(_cash()) + " 期望 " + str(_cash_before + int(_serve.get("income", -1))))
	_check("自己卖：货铺货架少一件", _stock(GOODS) == _stock_before - 1, str(_stock(GOODS)))
	_check("自己卖：城货架多一件", _shelf_count(GOODS) == _shelf_before + 1,
		str(_shelf_count(GOODS)))
	_check("自己卖：账本少一件", _ledger_pieces().size() == _plan - 1,
		str(_ledger_pieces().size()) + " 期望 " + str(_plan - 1))
	_check("自己卖：记下这一笔的日 / 收入", _last_day() == int(DAY) + 1, str(_last_day()))
	EconomyShopKeepUtils.end_session(_city)


# ---------------------------------------------------------------- 4. next_slot：15 位、真客均匀、凑数客两种

func _test_next_slot() -> void :
	_prepare(1, 1000, 6)
	EconomyShopKeepUtils.begin_session(_city)
	var _plan: int = _ledger_pieces().size()
	_check("next_slot：账本有件", _plan > 0, str(_plan))

	var _real_count: int = 0
	var _filler_none: int = 0
	var _filler_price: int = 0
	var _other: int = 0
	var _total: int = 0
	var _real_slots: Array = []
	for _index in range(SLOTS_PER_DAY + 2):
		var _slot: Dictionary = EconomyShopKeepUtils.next_slot(_city)
		var _kind: String = str(_slot.get("kind", ""))
		if _kind == "done":
			break
		_total += 1
		if _kind == "real":
			_real_count += 1
			_real_slots.append(_total - 1)
			_check("next_slot：真客带当前卖价", int(_slot.get("unit_price", -1)) == _sell_price(1),
				str(_slot))
		elif _kind == "none":
			_filler_none += 1
		elif _kind == "price":
			_filler_price += 1
		else:
			_other += 1

	_check("next_slot：真客数 = 账本件数", _real_count == _plan,
		str(_real_count) + " / " + str(_plan))
	_check("next_slot：不认识的 kind = 0", _other == 0, str(_other))
	_check("next_slot：凑数客只有没货 / 嫌贵两种", _filler_none + _filler_price == _total - _real_count,
		str(_filler_none) + "+" + str(_filler_price) + " / " + str(_total - _real_count))
	_check("next_slot：位次不超过 15", _total <= SLOTS_PER_DAY, str(_total))
	_check("next_slot：走完给 done",
		str(EconomyShopKeepUtils.next_slot(_city).get("kind", "")) == "done", "再要一位")

	# 真客位次互不相同、按顺序往后退
	var _ordered: bool = true
	for _index in range(_real_slots.size()):
		if _index > 0 and int(_real_slots[_index]) <= int(_real_slots[_index - 1]):
			_ordered = false
	_check("next_slot：真客位次互不相同且往后走", _ordered, str(_real_slots))
	EconomyShopKeepUtils.end_session(_city)


# ---------------------------------------------------------------- 5. serve：只认账本第一件

func _test_serve_guard() -> void :
	_prepare(1, 1000, 6)
	EconomyShopKeepUtils.begin_session(_city)
	var _cash_before: int = _cash()
	var _result: Dictionary = EconomyShopKeepUtils.serve(_city, "commodity_9999")
	_check("serve：传别的货被挡下", not bool(_result.get("ok", true)), str(_result))
	_check("serve：原因是这件货不在本场账本里",
		str(_result.get("reason", "")) == EconomyShopKeepUtils.KEEP_REASON_NOT_IN_LEDGER,
		str(_result))
	_check("serve：钱箱没动", _cash() == _cash_before, str(_cash()))

	# 没开张时 serve 一律不卖
	EconomyShopKeepUtils.end_session(_city)
	_result = EconomyShopKeepUtils.serve(_city, GOODS)
	_check("serve：没开张不卖", not bool(_result.get("ok", true)), str(_result))
	_check("serve：没开张钱箱没动", _cash() == _cash_before, str(_cash()))


# ---------------------------------------------------------------- 6. 卖完：can_open 变「今天卖完了」

func _test_sold_out() -> void :
	_prepare(1, 1000, 6)
	EconomyShopKeepUtils.begin_session(_city)
	var _plan: int = _ledger_pieces().size()
	for _index in range(_plan):
		var _pieces: Array = _ledger_pieces()
		if _pieces.is_empty():
			break
		EconomyShopKeepUtils.serve(_city, str(_pieces[0]))
	_check("卖完：账本空了", _ledger_pieces().is_empty(), str(_ledger_pieces()))
	_check("卖完：next_slot 给 done",
		str(EconomyShopKeepUtils.next_slot(_city).get("kind", "")) == "done", "再要一位")
	_check("卖完：账本卖空时还在开张中", EconomyShopKeepUtils.is_session_open(_city), "false")

	EconomyShopKeepUtils.end_session(_city)
	var _can: Dictionary = EconomyShopKeepUtils.can_open(_city)
	_check("卖完：不能再开", not bool(_can.get("ok", true)), str(_can))
	_check("卖完：原因是今天卖完了",
		str(_can.get("reason", "")) == EconomyShopKeepUtils.KEEP_REASON_SOLD_OUT, str(_can))


# ---------------------------------------------------------------- 7. end_session：清场次、账本留给掌柜

func _test_end_session() -> void :
	_prepare(1, 1000, 6)
	EconomyShopKeepUtils.begin_session(_city)
	var _pieces_before: int = _ledger_pieces().size()
	EconomyShopKeepUtils.end_session(_city)
	_check("end_session：这场不在开张", not EconomyShopKeepUtils.is_session_open(_city), "true")
	_check("end_session：get_session 读成没开",
		not bool(EconomyShopKeepUtils.get_session(_city).get("open", true)),
		str(EconomyShopKeepUtils.get_session(_city)))
	_check("end_session：账本留着给掌柜", _ledger_pieces().size() == _pieces_before,
		str(_ledger_pieces().size()) + " 期望 " + str(_pieces_before))
	_check("end_session：账本还能接着开",
		bool(EconomyShopKeepUtils.can_open(_city).get("ok", false)),
		str(EconomyShopKeepUtils.can_open(_city)))
	EconomyShopKeepUtils.end_session(_city)


# ---------------------------------------------------------------- 8. 工钱：到期才扣、不重复扣

func _test_wage() -> void :
	# 10 号雇的，10 号开张：不到期，不扣
	_prepare(1, 1000, 6, 10.0)
	var _begin: Dictionary = EconomyShopKeepUtils.begin_session(_city)
	_check("工钱：不到期也开得起来", bool(_begin.get("ok", false)), str(_begin))
	_check("工钱：不到期不扣", _cash() == 1000, str(_cash()))
	_check("工钱：不到期起算日不动", _wage_paid_day() == 10, str(_wage_paid_day()))
	EconomyShopKeepUtils.end_session(_city)

	# 10 号雇的，30 号开张：满 20 天，扣一期
	_prepare(1, 1000, 6, 10.0)
	_set_day(30.0)
	var _wage: int = EconomyShopUtils.get_clerk_wage(1)
	_begin = EconomyShopKeepUtils.begin_session(_city)
	_check("工钱：到期那场开得起来", bool(_begin.get("ok", false)), str(_begin))
	_check("工钱：到期扣一期", _cash() == 1000 - _wage,
		str(_cash()) + " 期望 " + str(1000 - _wage))
	_check("工钱：起算日推到这一天", _wage_paid_day() == 31, str(_wage_paid_day()))

	# 同一天再开一场：不再扣
	EconomyShopKeepUtils.end_session(_city)
	var _again: Dictionary = EconomyShopKeepUtils.begin_session(_city)
	_check("工钱：同一天再开也开得起来", bool(_again.get("ok", false)), str(_again))
	_check("工钱：不重复扣", _cash() == 1000 - _wage,
		str(_cash()) + " 期望 " + str(1000 - _wage))
	EconomyShopKeepUtils.end_session(_city)


# ---------------------------------------------------------------- 9. 工钱不够：掌柜停工、只能自己卖

func _test_wage_short() -> void :
	_prepare(1, 0, 6, 10.0)
	_set_day(30.0)
	var _begin: Dictionary = EconomyShopKeepUtils.begin_session(_city)
	_check("工钱不够：照样开张（自己卖）", bool(_begin.get("ok", false)), str(_begin))
	_check("工钱不够：掌柜停工", not _is_working(), str(_shop().get(
		EconomyShopConstants.FIELD_IS_WORKING, "缺")))
	_check("工钱不够：钱箱没被扣成负数", _cash() >= 0, str(_cash()))
	_check("工钱不够：起算日不动（没发钱）", _wage_paid_day() == 10, str(_wage_paid_day()))
	EconomyShopKeepUtils.end_session(_city)


# ---------------------------------------------------------------- 10. get_session 给副本、mark_noble_used 计数

func _test_session_copy() -> void :
	_prepare(1, 1000, 6)
	EconomyShopKeepUtils.begin_session(_city)
	var _session: Dictionary = EconomyShopKeepUtils.get_session(_city)
	_check("get_session：形状对",
		_session.has("open") and _session.has("caravan_accepted") and _session.has("nobles_used"),
		str(_session))
	_check("get_session：刚开始没接过包圆", not bool(_session.get("caravan_accepted", true)),
		str(_session))
	_check("get_session：刚开始没贵客", int(_session.get("nobles_used", -1)) == 0, str(_session))

	_session["nobles_used"] = 99
	_check("get_session：给的是副本",
		int(EconomyShopKeepUtils.get_session(_city).get("nobles_used", -1)) == 0,
		str(EconomyShopKeepUtils.get_session(_city)))

	EconomyShopKeepUtils.mark_noble_used(_city)
	EconomyShopKeepUtils.mark_noble_used(_city)
	_check("mark_noble_used：计数累加",
		int(EconomyShopKeepUtils.get_session(_city).get("nobles_used", -1)) == 2,
		str(EconomyShopKeepUtils.get_session(_city)))

	# 收场之后回到没开、没贵客
	EconomyShopKeepUtils.end_session(_city)
	var _after: Dictionary = EconomyShopKeepUtils.get_session(_city)
	_check("end_session 之后：open=false", not bool(_after.get("open", true)), str(_after))
	_check("end_session 之后：贵客清零", int(_after.get("nobles_used", -1)) == 0, str(_after))
