# 经营支柱总任务清单 · 交付 4 / 5 / 6 跨系统联合验收
# 交付 4：铸币信用→通商协议期限/担保→履约修复信用 + 矿林同地搬运 vs 异地车队调拨 + 30天放权无日常弹窗与异常止损
# 交付 5：和平谈判(不占城换通行/收费权、替代买家与违约重议) + 雇佣兵与常备兵全期对照 + 同存档和平/开战/断供/停战四路
# 交付 6：三种自愿谢幕(非唯金钱论、可继续玩) + 独立副本换身份传承(保留路桥/店主/债务，不转交原主钱包军权背包私密情报)
# 运行：godot --headless --fixed-fps 60 --path . res://tscn/test/EconDelivery456MasterAcceptanceTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const Mint = preload("res://gd/util/EconomyMintMarket.gd")
const S4 = preload("res://gd/util/EconomyStage4MercenaryUtils.gd")
const S5 = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const S6 = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _check(_label: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _label)
	else:
		_fail += 1
		printerr("  FAIL ", _label, " :: ", _detail)


func _reset(_day: int = 20, _money: int = 25000) -> Dictionary:
	seed(20260456)
	WSData.clear_data()
	WSLocationData.init_data()
	var _hero: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero["name"] = "前代商主"
	WSData.init_player(_hero)
	WSData.player_data["money"] = _money
	WSData.player_data["goods"] = [{"item": {"uid": C.GOODS_LINEN}, "count": 5}]
	WSData.player_data["team"] = [{"uid": "regular_soldier_0001", "count": 10}]
	WSData.system_counter = float(_day)
	WSData.economy_data = {}
	return BG.reset_state(_day, "default")


func _rebaseline(_st: Dictionary) -> void:
	_st["invariant_initial_cash"] = BG.get_total_cash(_st)
	_st["player_net_cash_out"] = 0
	var _s3: Dictionary = EconomyStage3IntelPeerUtils._get_s3(_st)
	_s3["peer_income"] = 0
	_s3["peer_net_sold"] = {}
	_st["stats"]["initial_goods"] = BG.get_total_goods(_st)
	for _uid: String in C.CORE_GOODS:
		_st["stats"]["produced"][_uid] = 0
		_st["stats"]["consumed"][_uid] = 0
		_st["stats"]["player_net_sold"][_uid] = 0


func _ready() -> void:
	print("=== EconDelivery456MasterAcceptanceTest START ===")
	_test_delivery4_mint_credit_haulage_and_30d_steward()
	_test_workshop_limits_and_mint_procurement()
	_test_delivery5_peace_accords_mercs_and_four_way_war()
	_test_delivery6_voluntary_endings_and_legacy_successor_copy()
	print("ECON_DELIVERY456_MASTER pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


# ------------------------------------------------------------------ 交付 4
func _test_delivery4_mint_credit_haulage_and_30d_steward() -> void:
	var _st: Dictionary = _reset(20, 25000)
	S6.register_polity_fiscal(_st, {"polity_id": "pol_" + C.LOC_DELA, "name": "德拉城库", "collection_point": C.LOC_DELA, "initial_cash": 0})
	# 1. 急铸压低德拉地区信用 → 协议要求担保且限期缩至 5 天；实交履约后信用恢复、无需担保且可签更长
	Mint.toggle(_st, C.LOC_DELA, "rush")
	var _b_dela: Dictionary = Mint.book(_st, C.LOC_DELA)
	Mint.strike(_b_dela, 25) # heat = ceil(10) = 10 -> credit = 70 (< 80)
	var _low_terms: Dictionary = Mint.get_credit_trade_terms(_st, C.LOC_DELA)
	var _acc_refused: Dictionary = S6.negotiate_peaceful_trade_accord(_st, {
		"authorized_signers_agreed": true, "city_a": C.LOC_KRISTALA, "city_b": C.LOC_DELA,
		"payer_id": "player", "payee_id": "pol_" + C.LOC_DELA, "fee_cash": 20, "duration_days": 12,
	})
	var _acc_capped: Dictionary = S6.negotiate_peaceful_trade_accord(_st, {
		"authorized_signers_agreed": true, "city_a": C.LOC_KRISTALA, "city_b": C.LOC_DELA,
		"payer_id": "player", "payee_id": "pol_" + C.LOC_DELA, "fee_cash": 80, "duration_days": 12,
	})
	var _restored: Dictionary = Mint.restore_credit_via_fulfillment(_st, C.LOC_DELA, 20)
	var _high_terms: Dictionary = Mint.get_credit_trade_terms(_st, C.LOC_DELA)
	_check("交付4·急铸拉低地区信用(70)迫使通商协议要求担保且限期缩至5天，真实履约后信用回100",
		int(_low_terms["credit"]) == 70 and bool(_low_terms["require_collateral"])
		and not bool(_acc_refused.get("ok", true)) and str(_acc_refused.get("reason", "")) == "low_credit_requires_collateral"
		and bool(_acc_capped.get("ok", false)) and bool(_acc_capped.get("capped_by_credit", false))
		and int(_acc_capped["accord"]["end_day"]) - int(_acc_capped["accord"]["start_day"]) + 1 == 5
		and bool(_restored.get("ok", false)) and int(_high_terms["credit"]) == 100
		and bool(BG.verify_invariants(_st)["ok"]))

	# 2. 同地搬运(0天0运费) vs 异地车队调拨(走真实路程、运费与在途货权，三账守恒)
	_st["actors"][C.ACTOR_WING_VILLAGE]["stock"][C.GOODS_TIMBER] = 6
	_st["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_TIMBER] = 6
	_st["actors"][C.ACTOR_KRISTALA_HH]["cash"] = 2000
	_rebaseline(_st)
	var _local_tr: Dictionary = Mint.dispatch_mint_material_transfer(_st, C.LOC_WING_VILLAGE, C.LOC_KRISTALA, C.GOODS_TIMBER, 2, 20)
	var _remote_tr: Dictionary = Mint.dispatch_mint_material_transfer(_st, C.LOC_DELA, C.LOC_KRISTALA, C.GOODS_TIMBER, 2, 20)
	var _inv_mid: bool = bool(BG.verify_invariants(_st)["ok"])
	BG.step_days(_st, int(_remote_tr.get("days", 2)) + 1)
	_check("交付4·同市场属村走同地搬运(0天0费)，异地调料走真实车队在途与运费且全程守恒",
		str(_local_tr.get("mode", "")) == "local_carry" and int(_local_tr.get("days", -1)) == 0
		and str(_remote_tr.get("mode", "")) == "caravan_haul" and int(_remote_tr.get("freight", 0)) > 0
		and _inv_mid and bool(BG.verify_invariants(_st)["ok"]))

	# 3. 离开 30 天管事放权：正常日 0 强制打断，亏损超线自动停手并报原因与选项；关停放权不撕毁既有承诺
	S5.configure_steward_policy(_st, C.LOC_DELA, {"reserve_bread": 1, "cash_floor": 200, "buy_cap": 150, "allow_redirect": true, "loss_stop_threshold": 120})
	_st["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_BREAD] = 6
	_st["actors"][C.ACTOR_DELA_HH]["cash"] = 1800
	_rebaseline(_st)
	var _normal_ex_days: int = 0
	for _d in range(30):
		BG.step_days(_st, 1)
		_st["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_BREAD] = maxi(int(_st["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_BREAD]), 2)
		var _chk: Dictionary = S5.evaluate_steward_exceptions(_st, C.LOC_DELA, 24 + _d, 0)
		if bool(_chk["has_exception"]):
			_normal_ex_days += 1
	var _loss_ex: Dictionary = S5.evaluate_steward_exceptions(_st, C.LOC_DELA, 55, 160)
	S5.configure_steward_policy(_st, C.LOC_DELA, {"enabled": false})
	var _off_chk: Dictionary = S5.evaluate_steward_exceptions(_st, C.LOC_DELA, 56, 200)
	_check("交付4·放权30天正常零弹窗打断，触亏损停手线自动止损报因，关闭放权保留既有承诺",
		_normal_ex_days == 0 and bool(_loss_ex["has_exception"]) and bool(_loss_ex["halted"])
		and bool(_off_chk.get("existing_commitments_preserved", false)))


func _test_workshop_limits_and_mint_procurement() -> void:
	var state := _reset(20, 25000)
	var city := C.LOC_DELA
	var house: Dictionary = state.actors[C.ACTOR_DELA_HH]
	house.cash = 1800
	house.stock[C.GOODS_BREAD] = 6
	house.stock[C.GOODS_TIMBER] = 0
	for actor: Dictionary in state.actors.values():
		actor.stock[C.GOODS_TIMBER] = 0
	var source: Dictionary = state.actors[C.ACTOR_KRISTALA_HH]
	source.stock[C.GOODS_TIMBER] = 12
	state.nodes[city].price_bp[C.GOODS_TIMBER] = C.PRICE_BP_MIN
	state.nodes[C.LOC_KRISTALA].price_bp[C.GOODS_TIMBER] = C.PRICE_BP_MIN
	Mint.toggle(state, city, "wood")
	_rebaseline(state)
	var before: int = source.cash
	var paid := Mint.buy_wood(state, city, 20)
	Mint.buy_wood(state, city, 20)
	var cargoes: Array = state.in_transit.filter(func(item): return item.get("mint_haul", false))
	_check("铸钱厂启用市场采购后，缺木走实际市场采购，限一批且钱货守恒",
		paid == 0 and cargoes.size() == 1 and source.cash > before and BG.verify_invariants(state).ok,
		str([paid, cargoes, source.cash - before, BG.verify_invariants(state)]))

	var merchant: Dictionary = state.actors[C.ACTOR_DELA_CARRIER]
	merchant.loc = city
	merchant.status = "active"
	merchant.cash = 5000
	S5.set_workshop(state, city, "talent")
	S5.configure_steward_policy(state, city, {"buy_cap": 0, "reserve_bread": 1, "cash_floor": 200})
	var shop := S5.workshop_info(state, city)
	var stopped := not S5._start_workshop_batch(state, city, shop, 20)
	_check("管家限额由真实工坊开工检查执行",
		stopped and not shop.has("order") and shop.note == "新单支出会超过管家授权。")
	Mint.toggle(state, city, "rush")
	Mint.strike(Mint.book(state, city), 25)
	BG._add_goods_to_bag(C.GOODS_WAX, 2)
	state.offers.append({"id": "credit_test", "type": "split_deal", "loc": city, "buyer_actor": C.ACTOR_DELA_HH,
		"need": {C.GOODS_WAX: 2}, "total_payout": 80, "expire_day": 22})
	var low_credit := Mint.get_city_credit(state, city)
	var sold := BG.execute_offer("credit_test", "deliver")
	_check("玩家实交两件货后恢复地区信用", sold.ok and Mint.get_city_credit(state, city) > low_credit)


# ------------------------------------------------------------------ 交付 5
func _test_delivery5_peace_accords_mercs_and_four_way_war() -> void:
	# 1. 和平谈判（玩家不占城）+ 替代买家重议 + 断供违约终止
	var _st: Dictionary = _reset(20, 25000)
	S6.register_polity_fiscal(_st, {"polity_id": "pol_" + C.LOC_DELA, "name": "德拉城库", "collection_point": C.LOC_DELA, "initial_cash": 0})
	var _acc: Dictionary = S6.negotiate_peaceful_trade_accord(_st, {
		"authorized_signers_agreed": true, "city_a": C.LOC_KRISTALA, "city_b": C.LOC_DELA,
		"grant_type": "joint_market", "consideration": "upkeep_share",
		"payer_id": "player", "payee_id": "pol_" + C.LOC_DELA, "fee_cash": 100, "duration_days": 12,
	})
	var _permit := S6.negotiate_peaceful_trade_accord(_st, {
		"authorized_signers_agreed": true, "city_a": C.LOC_KRISTALA, "city_b": C.LOC_DELA,
		"grant_type": "open_transit", "fee_cash": 100, "start_day": 20, "duration_days": 12,
	})
	var _tariff := S6.enact_trade_restriction(_st, {"type": "tariff", "control_location": C.LOC_DELA, "start_day": 20, "end_day": 60})
	_check("和平通商协议仅免约定路线的玩家亚麻布关税，到期恢复",
		_permit.ok and _tariff.ok
		and S6.get_live_route_trade_effect(_st, C.LOC_KRISTALA, C.LOC_DELA, C.GOODS_LINEN, 100, 20, true).exempt_by_pact
		and not S6.get_live_route_trade_effect(_st, C.LOC_KRISTALA, C.LOC_DELA, C.GOODS_WAX, 100, 20, true).exempt_by_pact
		and not S6.get_live_route_trade_effect(_st, C.LOC_KRISTALA, C.LOC_DELA, C.GOODS_LINEN, 100, 32, true).exempt_by_pact)
	var cash_before := WSData.get_player_money()
	var duplicate := S6.negotiate_peaceful_trade_accord(_st, {
		"authorized_signers_agreed": true, "city_a": C.LOC_DELA, "city_b": C.LOC_KRISTALA,
		"grant_type": "open_transit", "fee_cash": 100, "start_day": 31, "duration_days": 2,
	})
	_check("协议最后一天反向签同一商路不会重复收费",
		duplicate.get("reason") == "already_under_accord" and WSData.get_player_money() == cash_before)
	var _aid: String = str(_acc.get("accord_id", ""))
	var _alt: Dictionary = S6.renegotiate_peaceful_accord(_st, _aid, "alternative_buyer", 23)
	var _def: Dictionary = S6.renegotiate_peaceful_accord(_st, _aid, "supply_default", 24)
	_check("交付5·不占城和平谈判换共同开市，替代买家触发重议、断供立即违约失效且守恒",
		bool(_acc.get("ok", false)) and str(_alt.get("status", "")) == "renegotiating"
		and str(_def.get("status", "")) == "defaulted" and bool(BG.verify_invariants(_st)["ok"]))

	var retry := S6.renegotiate_peaceful_accord(_st, _aid, "alternative_buyer", 25)
	_check("违约终止后不得用旧请求重启协议", not retry.ok and _acc.accord.status == "defaulted")

	# 2. 雇佣兵与常备兵同口径全期成本对照（高价定位 + 展示全期总价与下次发饷日）
	var _merc_offer: Dictionary = S4.get_v2_offer("mercenary_soldier_0002", 4, 60, {})
	var _merc_lines: Array = S4.format_v2_quote_lines(_merc_offer)
	var _merc_text: String = " | ".join(_merc_lines)
	_check("交付5·雇佣兵高价新约展示全期总价与下次发饷日且显著高于普通兵基价",
		int(_merc_offer.get("total_cost", 0)) > int(_merc_offer.get("ref_regular_total_cost", 0))
		and _merc_text.contains("总") and _merc_text.contains("发饷"))

	# 3. 同一份存档四路对照：和平 / 开战 / 断供 / 停战
	var _snap_bytes: PackedByteArray = var_to_bytes(WSData.economy_data)
	var _s_peace: Dictionary = bytes_to_var(_snap_bytes)[C.DATA_KEY]
	var _s_war: Dictionary = bytes_to_var(_snap_bytes)[C.DATA_KEY]
	var _s_cut: Dictionary = bytes_to_var(_snap_bytes)[C.DATA_KEY]
	var _s_truce: Dictionary = bytes_to_var(_snap_bytes)[C.DATA_KEY]

	# 和平路：正常推进 10 天
	BG.step_days(_s_peace, 10)
	# 开战路：征用蓝旗商队并设口岸关税
	S6.requisition_civilian_transport(_s_war, C.ACTOR_BLUE_BANNER, "pol_" + C.LOC_DELA, 20)
	S6.enact_trade_restriction(_s_war, {"type": "tariff", "control_location": C.LOC_DELA, "enforcer_id": "pol_" + C.LOC_DELA, "goods_uids": [C.GOODS_LINEN], "tariff_rate": 0.15, "start_day": 20, "end_day": 40})
	BG.step_days(_s_war, 10)
	# 断供路：封锁德拉并令城库无现钱，验证无法空手套白狼
	S6.enact_trade_restriction(_s_cut, {"type": "blockade", "control_location": C.LOC_DELA, "goods_uids": [C.GOODS_LINEN, C.GOODS_BREAD], "start_day": 20, "end_day": 40})
	var _cut_eff: Dictionary = S6.get_live_route_trade_effect(_s_cut, C.LOC_LIGHT_VILLAGE, C.LOC_DELA, C.GOODS_LINEN, 160, 22, false)
	BG.step_days(_s_cut, 10)
	# 停战路：释放征用并解除管制，商队恢复民用
	S6.requisition_civilian_transport(_s_truce, C.ACTOR_BLUE_BANNER, "pol_" + C.LOC_DELA, 20)
	BG.step_days(_s_truce, 3)
	S6.release_requisitioned_transport(_s_truce, C.ACTOR_BLUE_BANNER)
	BG.step_days(_s_truce, 7)

	_check("交付5·同存档和平/开战/断供/停战四路分化(征用退档、断供拦截、停战恢复)且全部守恒",
		str(_s_war["actors"][C.ACTOR_BLUE_BANNER].get("status", "")) == "requisitioned"
		and bool(_cut_eff.get("blocked", false))
		and S6.is_unit_available_for_civilian_schedule(_s_truce, C.ACTOR_BLUE_BANNER)
		and bool(BG.verify_invariants(_s_peace)["ok"])
		and bool(BG.verify_invariants(_s_war)["ok"])
		and bool(BG.verify_invariants(_s_cut)["ok"])
		and bool(BG.verify_invariants(_s_truce)["ok"]))


# ------------------------------------------------------------------ 交付 6
func _test_delivery6_voluntary_endings_and_legacy_successor_copy() -> void:
	var _st: Dictionary = _reset(30, 999999)
	# 仅靠巨额金钱(999999)但无多地分号/无村庄自立/无交店 → 三种谢幕均不解锁（绝不唯金钱论）
	var _money_only: Dictionary = S6.evaluate_voluntary_retirement_paths(_st)
	_check("交付6·仅有999999巨款无真实经营轨迹时不解锁谢幕(绝不唯金钱论)",
		(_money_only["available_endings"] as Array).is_empty() and bool(_money_only["can_continue_playing"]))

	# 达成三条真实经营事实：1) 商号两城分号；2) 德拉路桥投用且有使用者；3) 店铺交班
	_st["partnership"] = {"partners": {}, "branches": {C.LOC_KRISTALA: {"supplied": 2}, C.LOC_DELA: {"supplied": 2}}, "net": 800, "trips": 6}
	_st["actors"][C.ACTOR_WING_VILLAGE]["stock"][C.GOODS_TIMBER] = 6
	_rebaseline(_st)
	var _pr: Dictionary = S5.propose_local_project(_st, {
		"project_type": "bridge", "location_code": C.LOC_DELA, "has_waterway": false,
		"timber_req": 1, "cash_req": 50, "build_days": 1, "sponsors": [{"actor_id": "player", "share_cash": 50}],
	})
	var _pid: String = str(_pr["project"]["id"])
	S5.try_project_low_cost_workaround(_st, _pid, true)
	S5.commit_project_construction(_st, _pid, C.ACTOR_WING_VILLAGE)
	S5.advance_project_construction(_st, _pid, 1, [C.ACTOR_DELA_HH])
	S5.handover_shop_management(_st, C.LOC_DELA, {"manager_id": "apprentice_aluo", "working_capital": 200})

	var _endings: Dictionary = S6.evaluate_voluntary_retirement_paths(_st)
	_check("交付6·三种自愿谢幕(商人/出资人/交店)均凭真实事实解锁且保留继续游玩权",
		bool(_endings["merchant_established"])
		and bool(_endings["local_sponsor_self_sustaining"])
		and bool(_endings["shop_handover_apprentice"])
		and bool(_endings["can_continue_playing"]))

	# 独立副本换身份传承：保留路桥/店主/市场史，不转交原主钱包、军权、背包、私有情报，原档完好无损
	var loan := S5.create_working_capital_loan(_st, {"lender_id": C.ACTOR_BLUE_BANNER, "borrower_id": "player", "principal": 10})
	_check("玩家有未清贷款时商人谢幕暂停", loan.ok and not S6.evaluate_voluntary_retirement_paths(_st).merchant_established)
	WSData.economy_data["intel"] = {"secret_note": "old_player_only"}
	var paid_fact := EconomyStage3IntelPeerUtils.record_intel_fact(_st, {"source_id": "audit",
		"location_code": C.LOC_KRISTALA, "goods_uid": C.GOODS_WAX, "paid": true})
	var _orig_money: int = WSData.get_player_money()
	var _orig_team_sz: int = (WSData.player_data["team"] as Array).size()
	var _copy: Dictionary = S6.build_legacy_successor_world_copy(WSData.player_data, WSData.economy_data, "河谷新人", 200)
	var _np: Dictionary = _copy["player_data"]
	var _ne: Dictionary = _copy["economy_data"]
	var _new_s5: Dictionary = S5.get_stage5_readonly(_ne[C.DATA_KEY])
	_check("交付6·独立副本换身份保留路桥与交班史，剥离原主钱包/军权/背包/私密情报且不覆盖原档",
		bool(_copy["ok"]) and str(_np["name"]) == "河谷新人"
		and int(_np["money"]) == 200 and (_np["team"] as Array).is_empty() and (_np["goods"] as Array).is_empty()
		and not _ne.has("intel")
		and not _ne[C.DATA_KEY].stage3.facts[paid_fact.fact_id].paid
		and _st.stage3.facts[paid_fact.fact_id].paid
		and _new_s5.get("projects", {}).has(_pid)
		and not _new_s5.get("handovers", {}).is_empty()
		and WSData.get_player_money() == _orig_money and (WSData.player_data["team"] as Array).size() == _orig_team_sz
		and WSData.economy_data.has("intel"))
