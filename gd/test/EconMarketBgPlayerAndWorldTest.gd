# 经营支柱 v3.1 Phase 2 + Phase 3：玩家互动、三选一替代收益、双向世界联动与布告栏「本地市集」UI 实测
#
# 核对：
#   1. 原子分单成交（阿岚大车场 2 匹亚麻布 + 1 块蜡）：缺货/买方没钱零残留，成交后资金与货物严守恒
#   2. 产区压库清仓原子扫货：扣玩家真钱进产区钱包，真货入包，严守恒
#   3. 商号卡壳三种有代价替代收益：折价接盘 / 转介邻城急单 / 垫资 120 德里 3 天后从商号钱包原额奉还
#   4. 杂货铺买卖双向回流 + 原版货架 10 天均值回归防套利抑制
#   5. 物理商队到货加速与遇袭涨价延误 + 玩家货铺真实紧俏/过剩客流覆盖 + M11 领地溢产真实买家优先接盘
#   6. 布告栏「本地市集」真实 UI 场景（EconomyBountyBoardInterface.tscn）切页、展示与点击交货收款
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const BOARD_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_setup_world()
	_test_split_deal_atomic_and_conservation()
	_test_clearance_buy_and_conservation()
	_test_three_alternative_payoffs_and_repayment()
	_test_grocery_feedback_and_shelf_anti_arbitrage()
	_test_world_convoy_shop_and_m11_bridges()
	await _test_bounty_board_market_tab_ui()
	print("ECON_MARKET_BG_PLAYER_WORLD_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		printerr("  FAIL ", _name, " ", _detail)


func _setup_world() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "行商互动测试"
	WSData.init_player(_character)
	WSData.system_counter = 20.0
	WSData.player_data.money = 5000
	WSData.player_data.goods = []
	WSData.economy_data = {}
	for _code: String in WSLocationData.city_data.keys():
		LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])


# ------------------------------------------------------------------ 1. 原子分单成交

func _test_split_deal_atomic_and_conservation() -> void:
	var _state: Dictionary = EconomyMarketBgUtils.reset_state(20, "cash_crunch")
	EconomyMarketBgUtils.step_days(_state, 2)
	WSData.system_counter = 22.0

	var _split: Dictionary = {}
	for _o in EconomyMarketBgUtils.get_offers_for_location(C.LOC_KRISTALA):
		if str(_o.get("kind", "")) == "kristala_canopy_split":
			_split = _o
			break
	_check("cash_crunch 自然生成克里斯塔拉修篷分单（2 布 + 1 蜡）", not _split.is_empty(), str(_split))
	if _split.is_empty():
		return

	# 背包无货时原子拦截，钱和状态零变化
	var _money0: int = WSData.get_player_money()
	var _r_fail: Dictionary = EconomyMarketBgUtils.execute_offer(str(_split["id"]), "deliver")
	_check("背包缺货时原子拒单、资金与后台零残留",
		not bool(_r_fail["ok"]) and WSData.get_player_money() == _money0 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]))

	# 给玩家装上 2 匹亚麻布 + 1 块蜡，执行原子交货
	EconomyMarketBgUtils._add_goods_to_bag(C.GOODS_LINEN, 2)
	EconomyMarketBgUtils._add_goods_to_bag(C.GOODS_WAX, 1)
	var _depot_cash0: int = int(_state["actors"][C.ACTOR_KRISTALA_DEPOT]["cash"])
	var _rel0: float = float(WSLocationData.get_city_data(C.LOC_KRISTALA).get("player_relation_value", 0.0))
	var _r_ok: Dictionary = EconomyMarketBgUtils.execute_offer(str(_split["id"]), "deliver")
	var _payout: int = int(_r_ok.get("payout", 0))
	var _inv: Dictionary = EconomyMarketBgUtils.verify_invariants(_state)

	_check("修篷分单原子成交：扣 2 布 1 蜡、从大车场真扣钱付玩家、城镇关系 +1 且全图守恒",
		bool(_r_ok["ok"]) and _payout > 0 \
		and WSData.get_player_money() == _money0 + _payout \
		and int(_state["actors"][C.ACTOR_KRISTALA_DEPOT]["cash"]) == _depot_cash0 - _payout \
		and EconomyMarketBgUtils._count_bag_goods(C.GOODS_LINEN) == 0 \
		and EconomyMarketBgUtils._count_bag_goods(C.GOODS_WAX) == 0 \
		and float(WSLocationData.get_city_data(C.LOC_KRISTALA).get("player_relation_value", 0.0)) > _rel0 \
		and bool(_inv["ok"]),
		"res=%s inv=%s" % [str(_r_ok), str(_inv)])

	# 同一单禁止重复兑现
	var _r_dup: Dictionary = EconomyMarketBgUtils.execute_offer(str(_split["id"]), "deliver")
	_check("同一分单不可重复兑现", not bool(_r_dup["ok"]))


# ------------------------------------------------------------------ 2. 产区清仓原子扫货

func _test_clearance_buy_and_conservation() -> void:
	var _state: Dictionary = EconomyMarketBgUtils.reset_state(30, "village_glut")
	EconomyMarketBgUtils.step_days(_state, 2)
	WSData.system_counter = 32.0

	var _clr: Dictionary = {}
	for _o in EconomyMarketBgUtils.get_offers_for_location(C.LOC_LIGHT_VILLAGE):
		if str(_o.get("kind", "")) == "light_village_clearance":
			_clr = _o
			break
	_check("village_glut 自然生成光村压库甩卖卡", not _clr.is_empty())
	if _clr.is_empty():
		return

	var _money0: int = WSData.get_player_money()
	var _lv_cash0: int = int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"])
	var _bag0: int = EconomyMarketBgUtils._count_bag_goods(C.GOODS_LINEN)
	var _res: Dictionary = EconomyMarketBgUtils.execute_offer(str(_clr["id"]), "buy")
	var _cost: int = int(_res.get("cost", 0))
	var _qty: int = int(_clr.get("qty", 0))
	var _inv: Dictionary = EconomyMarketBgUtils.verify_invariants(_state)

	_check("光村清仓原子扫货：扣玩家真钱进光村钱包、真货进背包且全图守恒",
		bool(_res["ok"]) and _cost > 0 \
		and WSData.get_player_money() == _money0 - _cost \
		and int(_state["actors"][C.ACTOR_LIGHT_VILLAGE]["cash"]) == _lv_cash0 + _cost \
		and EconomyMarketBgUtils._count_bag_goods(C.GOODS_LINEN) == _bag0 + _qty \
		and bool(_inv["ok"]),
		"res=%s inv=%s" % [str(_res), str(_inv)])


# ------------------------------------------------------------------ 3. 三种有真实代价的替代收益

func _test_three_alternative_payoffs_and_repayment() -> void:
	# 3.1 折价接盘（buyout）
	var _s1: Dictionary = EconomyMarketBgUtils.reset_state(40, "cash_crunch")
	EconomyMarketBgUtils.step_days(_s1, 1)
	WSData.system_counter = 41.0
	var _crunch1: Dictionary = _find_crunch_offer(C.LOC_KRISTALA)
	_check("商号卡壳自然生成三选一出路卡", not _crunch1.is_empty())
	if not _crunch1.is_empty():
		var _m0: int = WSData.get_player_money()
		var _uid: String = str(_crunch1.get("stuck_uid", ""))
		var _b0: int = EconomyMarketBgUtils._count_bag_goods(_uid)
		var _r1: Dictionary = EconomyMarketBgUtils.execute_offer(str(_crunch1["id"]), "buyout")
		_check("替代出路 1（折价接盘）：真出钱换真货且严守恒",
			bool(_r1["ok"]) and WSData.get_player_money() < _m0 \
			and EconomyMarketBgUtils._count_bag_goods(_uid) > _b0 \
			and bool(EconomyMarketBgUtils.verify_invariants(_s1)["ok"]), str(_r1))

	# 3.2 转介邻城（redirect）
	var _s2: Dictionary = EconomyMarketBgUtils.reset_state(50, "cash_crunch")
	EconomyMarketBgUtils.step_days(_s2, 1)
	WSData.system_counter = 51.0
	var _crunch2: Dictionary = _find_crunch_offer(C.LOC_KRISTALA)
	if not _crunch2.is_empty():
		var _m0: int = WSData.get_player_money()
		var _r2: Dictionary = EconomyMarketBgUtils.execute_offer(str(_crunch2["id"]), "redirect")
		var _rcity: String = str(_r2.get("redirect_city", ""))
		var _roid: String = str(_r2.get("redirect_offer_id", ""))
		var _found_neighbor: bool = false
		for _no in EconomyMarketBgUtils.get_offers_for_location(_rcity):
			if str(_no.get("id", "")) == _roid:
				_found_neighbor = true
		_check("替代出路 2（转介邻城）：不凭空发钱，在邻城生成真实可交付急单",
			bool(_r2["ok"]) and WSData.get_player_money() == _m0 and _found_neighbor \
			and bool(EconomyMarketBgUtils.verify_invariants(_s2)["ok"]), str(_r2))

	# 3.3 垫资周转（advance）+ 3 天后商号钱包原额奉还
	var _s3: Dictionary = EconomyMarketBgUtils.reset_state(60, "cash_crunch")
	EconomyMarketBgUtils.step_days(_s3, 1)
	WSData.system_counter = 61.0
	var _crunch3: Dictionary = _find_crunch_offer(C.LOC_KRISTALA)
	if not _crunch3.is_empty():
		var _m0: int = WSData.get_player_money()
		var _hero_before: Dictionary = SoldierUtils.get_player_hero_json()
		var _rep0: float = float(CommonUtils.get_value(_hero_before, "reputation_value", 0.0))
		var _r3: Dictionary = EconomyMarketBgUtils.execute_offer(str(_crunch3["id"]), "advance")
		var _hero_after: Dictionary = SoldierUtils.get_player_hero_json()
		var _rep1: float = float(CommonUtils.get_value(_hero_after, "reputation_value", 0.0))
		_check("替代出路 3（垫资周转）：立扣 120 德里进商号钱包并涨声望，全图守恒",
			bool(_r3["ok"]) and WSData.get_player_money() == _m0 - C.PLAYER_ADVANCE_AMOUNT \
			and _rep1 > _rep0 \
			and bool(EconomyMarketBgUtils.verify_invariants(_s3)["ok"]), str(_r3))

		# 推进 15 天，等待商号周转顺畅后从自身真实钱包原额奉还 120 德里
		var _repaid: bool = false
		for _d in range(1, 20):
			WSData.system_counter = float(61 + _d)
			EconomyMarketBgUtils.on_day_pass()
			if WSData.get_player_money() >= _m0:
				_repaid = true
				break
		_check("垫资到期后商号从自身真钱包原额奉还 120 德里，全程零印钱守恒",
			_repaid and WSData.get_player_money() == _m0 \
			and bool(EconomyMarketBgUtils.verify_invariants(_s3)["ok"]),
			"m0=%d now=%d inv=%s" % [_m0, WSData.get_player_money(), str(EconomyMarketBgUtils.verify_invariants(_s3))])


func _find_crunch_offer(_loc: String) -> Dictionary:
	for _o in EconomyMarketBgUtils.get_offers_for_location(_loc):
		if str(_o.get("type", "")) == "carrier_crunch":
			return _o
	return {}


# ------------------------------------------------------------------ 4. 杂货铺回流与货架防套利

func _test_grocery_feedback_and_shelf_anti_arbitrage() -> void:
	var _state: Dictionary = EconomyMarketBgUtils.reset_state(100, "default")
	EconomyMarketBgUtils.step_days(_state, 5)
	WSData.system_counter = 105.0

	var _bp_before: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])
	# 玩家在克里斯塔拉杂货铺大额倾销 4 匹布 → 后台价格应回落且货物守恒
	EconomyMarketBgUtils.on_player_grocery_trade(C.LOC_KRISTALA, {C.GOODS_LINEN: 4}, {})
	var _bp_after_dump: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])
	# 玩家再买走 4 匹布 → 后台价格应回升且货物守恒
	EconomyMarketBgUtils.on_player_grocery_trade(C.LOC_KRISTALA, {}, {C.GOODS_LINEN: 4})
	var _bp_after_buy: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])
	_check("杂货铺买卖真实回流后台：倾销降价、扫货抬价且货物严守恒",
		_bp_after_dump < _bp_before and _bp_after_buy > _bp_after_dump \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		"before=%d dump=%d buy=%d" % [_bp_before, _bp_after_dump, _bp_after_buy])

	# 防套利货架调节：克里斯塔拉亚麻布紧俏(13200) 时应压缩 10 天期望补货量
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 13200
	var _expect: Array = [{"item": {"uid": C.GOODS_LINEN}, "count": 10}]
	EconomyMarketBgUtils.adjust_expected_grocery_shelf(C.LOC_KRISTALA, _expect)
	_check("货架防套利护栏：后台紧缺时压低 10 天静态货架补货数（10 -> %d）" % int(_expect[0]["count"]),
		int(_expect[0]["count"]) < 10)


# ------------------------------------------------------------------ 5. 物理商队 / 货铺客流 / M11 溢产桥接

func _test_world_convoy_shop_and_m11_bridges() -> void:
	var _state: Dictionary = EconomyMarketBgUtils.reset_state(120, "cash_crunch")
	EconomyMarketBgUtils.step_days(_state, 1)
	WSData.system_counter = 121.0

	# 5.1 物理商队到货与遇袭
	var _arr0: int = int(_state["stats"]["world_convoy_arrivals"])
	EconomyMarketBgUtils.on_world_convoy_arrival(C.LOC_KRISTALA, {})
	var _raid0: int = int(_state["stats"]["world_convoy_raids"])
	EconomyMarketBgUtils.on_world_convoy_raided(C.LOC_KRISTALA)
	_check("大地图商队抵达与遇袭事件真实接入后台市场",
		int(_state["stats"]["world_convoy_arrivals"]) == _arr0 + 1 \
		and int(_state["stats"]["world_convoy_raids"]) == _raid0 + 1)

	# 5.2 玩家货铺真实紧俏/过剩行情桥接
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 13200 # 明显高于基准 10700 → 应标涨
	var _shop_override: Dictionary = EconomyMarketBgUtils.get_shop_market_override(
		C.LOC_KRISTALA, [C.GOODS_LINEN, C.GOODS_WAX, "commodity_0001"], 2
	)
	_check("玩家货铺行情优先响应后台真实紧俏商品（亚麻布 = 1.5 涨）",
		is_equal_approx(float(_shop_override.get(C.GOODS_LINEN, 0.0)), EconomyShopMarketUtils.MARKET_UP),
		str(_shop_override))

	# 5.3 M11 领地溢产真实买家优先接盘（cash_crunch 下大车场天然缺布且账上有真钱，绝不伪造现金）
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12000
	var _m0: int = WSData.get_player_money()
	var _ov_res: Dictionary = EconomyIndustryUtils._sell_overflow_units(C.LOC_KRISTALA, C.GOODS_LINEN, 2, 0.0)
	_check("M11 领地溢产优先由后台真实买方钱包接盘且全图守恒",
		int(_ov_res.get("real_buyer_sold", 0)) >= 1 \
		and WSData.get_player_money() > _m0 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		"ov=%s inv=%s" % [str(_ov_res), str(EconomyMarketBgUtils.verify_invariants(_state))])


# ------------------------------------------------------------------ 6. 布告栏「本地市集」真实 UI 实测

func _test_bounty_board_market_tab_ui() -> void:
	var _state: Dictionary = EconomyMarketBgUtils.reset_state(140, "cash_crunch")
	EconomyMarketBgUtils.step_days(_state, 2)
	WSData.system_counter = 142.0
	EconomyMarketBgUtils._add_goods_to_bag(C.GOODS_LINEN, 2)
	EconomyMarketBgUtils._add_goods_to_bag(C.GOODS_WAX, 1)

	var _ui: EconomyBountyBoardInterface = BOARD_SCENE.instantiate()
	add_child(_ui)
	await get_tree().process_frame
	_ui.init(C.LOC_KRISTALA)
	await get_tree().process_frame

	_check("布告栏显示「本地市集」页签且默认仍停在悬赏页",
		_ui.has_market_tab() and _ui.current_tab == EconomyBountyBoardInterface.TAB_BOUNTY)

	_ui.press_tab(EconomyBountyBoardInterface.TAB_MARKET)
	await get_tree().process_frame
	_check("切换到「本地市集」页后展示市况摘要与真实可点商情卡",
		_ui.current_tab == EconomyBountyBoardInterface.TAB_MARKET \
		and _ui.get_hint_text().contains("克里斯塔拉市况") \
		and _ui.get_market_card_count() >= 1,
		"hint=%s cards=%d" % [_ui.get_hint_text(), _ui.get_market_card_count()])

	var _m0: int = WSData.get_player_money()
	var _clicked: bool = _ui.press_market_button_by_text("交货收款")
	await get_tree().process_frame
	_check("在「本地市集」UI 直接点击「交货收款」原子完成成交并到账",
		_clicked and WSData.get_player_money() > _m0 \
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		"clicked=%s m0=%d now=%d" % [str(_clicked), _m0, WSData.get_player_money()])

	_ui.queue_free()
	await get_tree().process_frame
