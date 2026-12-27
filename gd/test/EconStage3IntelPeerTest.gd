# 经营支柱 第三阶段验收测试：可信情报、同行竞争与人物关系
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const S3 = preload("res://gd/util/EconomyStage3IntelPeerUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	print("=== EconStage3IntelPeerTest START ===")
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _ch: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_ch["name"] = "测试商主"
	WSData.init_player(_ch)
	WSData.system_counter = 10.0
	WSData.update_money(1000 - WSData.get_player_money(), false)

	_test_goods_classification_and_cross_sources()
	_test_repeat_ask_expiration_and_empty_save()
	_test_dialogue_menu_grouping_and_preserved_options()
	_test_five_peer_competition_and_contract_scenarios()
	_test_same_price_vs_spread_and_compact()
	_test_contract_safety()

	print("=== EconStage3IntelPeerTest END: PASS=%d FAIL=%d ===" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _check(_cond: bool, _msg: String) -> void:
	if _cond:
		_pass += 1
		print("  PASS ", _msg)
	else:
		_fail += 1
		print("  FAIL ", _msg)


func _fresh_state() -> Dictionary:
	WSData.economy_data = {}
	WSData.system_counter = 10.0
	var _st: Dictionary = EconomyMarketBgUtils.build_initial_state(10)
	EconomyMarketBgUtils.step_days(_st, 1)
	return _st


# 1. 不同货品 + 两支不同路线商队 + 一名本地村民交叉测试
func _test_goods_classification_and_cross_sources() -> void:
	var _st: Dictionary = _fresh_state()
	var _today: int = int(_st.get("last_sim_day", 11))

	var _spec_linen: Dictionary = S3.classify_goods_spec(C.GOODS_LINEN)
	var _spec_bean: Dictionary = S3.classify_goods_spec("food_0029")
	var _spec_salt: Dictionary = S3.classify_goods_spec(C.GOODS_SALT)
	_check(
		_spec_linen["category"] == "纺织布匹" and _spec_linen["quality"] == "精良"
		and _spec_bean["category"] == "粮油食物" and _spec_bean["quality"] == "粗糙"
		and _spec_salt["category"] == "调味盐糖",
		"货品分类区分大类、品质与具体商品（亚麻布=%s/%s，粗糙干豆=%s/%s）" % [
			_spec_linen["category"], _spec_linen["quality"], _spec_bean["category"], _spec_bean["quality"]
		]
	)

	# 商队 A 经过克里斯塔拉（含亚麻布余货），商队 B 仅登记德拉精盐与面包（不含亚麻布）
	S3.record_convoy_route_observation(_st, "convoy_a", "北路蓝旗车队", [C.LOC_KRISTALA], {C.GOODS_LINEN: 2}, _today)
	S3.record_intel_fact(_st, {
		"source_id": "convoy_b",
		"source_type": "convoy",
		"source_name": "南路盐商队",
		"location_code": C.LOC_DELA,
		"observed_day": _today,
		"goods_uid": C.GOODS_SALT,
		"price_min": 140,
		"price_max": 152,
		"qty_min": 3,
		"qty_max": 5,
		"evidence": "南路盐商队第%d天在德拉亲见盐价" % _today,
		"fee": 20,
	})
	S3.record_intel_fact(_st, {
		"source_id": "convoy_b",
		"source_type": "convoy",
		"source_name": "南路盐商队",
		"location_code": C.LOC_DELA,
		"observed_day": _today,
		"goods_uid": C.GOODS_BREAD,
		"price_min": 42,
		"price_max": 50,
		"qty_min": 6,
		"qty_max": 8,
		"evidence": "南路盐商队第%d天在德拉亲见面包价" % _today,
		"fee": 20,
	})

	# 问商队 A 亚麻布 → 精准命中亚麻布并带余货依据
	var _qa: Dictionary = S3.query_specific_goods_intel(_st, "convoy_a", C.GOODS_LINEN, _today, false, C.LOC_LIGHT_VILLAGE)
	_check(
		bool(_qa.get("found", false))
		and str(_qa.get("returned_goods", "")) == C.GOODS_LINEN
		and str(_qa["fact"].get("evidence", "")).contains("未售出")
		and int(_qa["fact"].get("observed_day", -1)) == _today,
		"商队A精准回答指定货亚麻布（选中=%s 返回=%s 日期=%d 费用预览=%d）" % [
			C.GOODS_LINEN, str(_qa.get("returned_goods", "")), _today, int(_qa.get("fee_preview", 0))
		]
	)

	# 问商队 B 亚麻布 → 无消息直说，返回相近/可选货，绝不静默替换成第一项
	var _qb: Dictionary = S3.query_specific_goods_intel(_st, "convoy_b", C.GOODS_LINEN, _today, false, C.LOC_LIGHT_VILLAGE)
	_check(
		not bool(_qb.get("found", true))
		and str(_qb.get("returned_goods", "")) == ""
		and str(_qb.get("reason", "")) == "no_intel_for_goods"
		and not (_qb.get("similar_goods", []) as Array).is_empty(),
		"商队B无亚麻布消息时直说无消息并提供相近货自选（绝不静默改第一项，候选=%s）" % [str(_qb.get("similar_goods", []))]
	)

	# 本地村民亲历成交：知道蓝旗刚收走 2 匹亚麻布
	S3.record_villager_observation(
		_st, "villager_light_1", "光村老织户", C.LOC_LIGHT_VILLAGE,
		C.GOODS_LINEN, 2, 130, "blue_flag", "蓝旗商队", _today
	)
	var _qv: Dictionary = S3.query_specific_goods_intel(_st, "villager_light_1", C.GOODS_LINEN, _today, false, C.LOC_LIGHT_VILLAGE)
	_check(
		bool(_qv.get("found", false))
		and str(_qv["fact"].get("buyer_id", "")) == "blue_flag"
		and str(_qv["fact"].get("evidence", "")).contains("蓝旗商队"),
		"本地村民根据亲历成交指认刚收走亚麻布的买主（buyer_id=%s）" % str(_qv["fact"].get("buyer_id", ""))
	)

	# 无指定商品（问这一路）：候选充足返回 2~3 条；候选仅 1 条（村民）允许只返回 1 条
	var _gen_a: Dictionary = S3.query_general_intel(_st, "convoy_a", "route", _today, C.LOC_LIGHT_VILLAGE, [C.GOODS_LINEN], 3)
	var _gen_v: Dictionary = S3.query_general_intel(_st, "villager_light_1", "route", _today, C.LOC_LIGHT_VILLAGE, [], 3)
	_check(
		bool(_gen_a.get("found", false)) and (_gen_a["items"] as Array).size() == 3
		and bool(_gen_v.get("found", false)) and (_gen_v["items"] as Array).size() == 1,
		"无指定货按相关性/新鲜度/距离/重复度筛选（商队返回%d条，候选不足的村民允许返回%d条）" % [
			(_gen_a["items"] as Array).size(), (_gen_v["items"] as Array).size()
		]
	)


# 2. 重复问不重抽 + 付费不重扣 + 过期标注 + 无消息旧档 + 离开10天收口
func _test_repeat_ask_expiration_and_empty_save() -> void:
	var _st: Dictionary = _fresh_state()
	var _today: int = int(_st.get("last_sim_day", 11))
	S3.record_intel_fact(_st, {
		"source_id": "convoy_r",
		"source_type": "convoy",
		"source_name": "恒信商队",
		"location_code": C.LOC_KRISTALA,
		"observed_day": _today,
		"goods_uid": C.GOODS_WAX,
		"price_min": 118,
		"price_max": 126,
		"qty_min": 2,
		"qty_max": 4,
		"evidence": "恒信商队第%d天克城实见蜡价" % _today,
		"fee": 25,
	})

	var _money_before: int = WSData.get_player_money()
	var _r1: Dictionary = S3.query_specific_goods_intel(_st, "convoy_r", C.GOODS_WAX, _today, true)
	var _r2: Dictionary = S3.query_specific_goods_intel(_st, "convoy_r", C.GOODS_WAX, _today, true)
	var _r3: Dictionary = S3.query_specific_goods_intel(_st, "convoy_r", C.GOODS_WAX, _today, false)
	_check(
		int(_r1.get("charged", 0)) == 25 and int(_r2.get("charged", 0)) == 0
		and WSData.get_player_money() == _money_before - 25
		and int(_r1["fact"]["price_min"]) == int(_r2["fact"]["price_min"])
		and int(_r2["fact"]["price_max"]) == int(_r3["fact"]["price_max"])
		and str(_r1["fact"]["evidence"]) == str(_r3["fact"]["evidence"]),
		"重复询问3次不重抽世界事实，且重复付费仅扣费1次（扣25，余额%d->%d）" % [_money_before, WSData.get_player_money()]
	)

	# 15 天后追问同一条消息：仍可查到，且明确标注已过期
	var _r_exp: Dictionary = S3.query_specific_goods_intel(_st, "convoy_r", C.GOODS_WAX, _today + 15, false)
	_check(
		bool(_r_exp.get("found", false))
		and bool(_r_exp["fact"].get("is_expired", false))
		and str(_r_exp["fact"].get("stale_label", "")).contains("已过期"),
		"过期消息仍可追问且明确标注：%s" % str(_r_exp["fact"].get("stale_label", ""))
	)

	# 离开 10 天再回来对话收口：过期传闻不主动刷屏，但未交货合同/定金必可查
	S3.register_peer_trader(_st, {"peer_id": "alan_keep", "name": "织户阿岚", "stock": {C.GOODS_LINEN: 2}})
	S3.create_joint_contract(_st, "c_keep_1", C.LOC_KRISTALA, C.GOODS_LINEN, 2, 130, true, [
		{"id": "player", "pledged_qty": 1}, {"id": "alan_keep", "pledged_qty": 1}
	], _today + 20, 40)
	var _ret: Dictionary = S3.get_returning_updates(_st, "convoy_r", _today + 15, 15)
	_check(
		(_ret["proactive_intel"] as Array).is_empty() and (_ret["open_obligations"] as Array).size() == 1,
		"离开15天对话收口：过期传闻不主动刷屏，未交货合同/定金(40)继续可查"
	)

	# 完全无消息的旧档：不崩溃、不乱编，返回空
	var _empty_st: Dictionary = _fresh_state()
	_empty_st.erase("stage3")
	var _q_empty: Dictionary = S3.query_specific_goods_intel(_empty_st, "", C.GOODS_LINEN, _today)
	var _inv_empty: Dictionary = S3.get_next_peer_invitation(_empty_st, "unknown_peer", _today)
	_check(
		not bool(_q_empty.get("found", true)) and not bool(_inv_empty.get("has_history", true)),
		"无消息旧档安全兜底：直说无消息且无捏造历史"
	)


# 3. 对话菜单分组、付费前显费用范围、有返回且不覆盖原有选项
func _test_dialogue_menu_grouping_and_preserved_options() -> void:
	var _city: String = C.LOC_KRISTALA
	var _cdict: Dictionary = WSLocationData.get_city_data(_city)
	if not (_cdict.get("goods_grocery") is Array) or (_cdict["goods_grocery"] as Array).is_empty():
		_cdict["goods_grocery"] = [
			{"item": {"uid": C.GOODS_LINEN}, "count": 4},
			{"item": {"uid": C.GOODS_SALT}, "count": 4},
		]
	WSData.get_player_goods().append({"item": {"uid": C.GOODS_LINEN}, "count": 1})
	var _opt_list: Array = MerchantConvoyDialogue.MERCHANT_CONVOY_DIALOGUE_0001.next.option_list
	var _has_consign: bool = false
	var _has_intel: bool = false
	var _has_extort: bool = false
	var _has_leave: bool = false
	var _intel_entry: Dictionary = {}
	for _o in _opt_list:
		var _n: String = str(_o.get("oname", ""))
		if _n == "托你们捎点货":
			_has_consign = true
		elif _n == "打听行情":
			_has_intel = true
			_intel_entry = _o
		elif _n.contains("勒索"):
			_has_extort = true
		elif _n == "离开":
			_has_leave = true
	_check(
		_has_consign and _has_intel and _has_extort and _has_leave,
		"商队原有对话入口完整保留（托货/打听行情/勒索/离开均未被覆盖）"
	)

	GlobalTempData.b_team_dialogue_info = {"uid": "test_convoy_s3", "origin_location_code": _city}
	var _menu = preload("res://gd/util/MarketDialogueMenu.gd").new()
	var _q: Dictionary = _menu.open(_intel_entry)
	var _names: Array = []
	for _opt in _q.get("option_list", []):
		_names.append(str(_opt.get("oname", "")))
	var _paid_btn: String = str(_q["option_list"][1].get("oname", "")) if _q["option_list"].size() >= 2 else ""
	var _route_page: Dictionary = _menu.navigate({"market_action": "route"})
	var _short_page: Dictionary = _menu.navigate({"market_action": "shortage"})
	_check(
		_paid_btn.contains("德里") and _paid_btn.contains("来源城")
		and _names.has("问这一路") and _names.has("问最近缺什么") and _names.has("返回")
		and str(_route_page.get("option_content", "")).contains("这一路")
		and str(_short_page.get("option_content", "")).contains("最近紧缺"),
		"打听行情子菜单含问指定货/问这一路/问最近缺什么/返回，且付费前显示费用与已知范围"
	)


# 4. 同行竞争 5 种局面 + 整批/分批合同 + 下一次邀请追到上次事实
func _test_five_peer_competition_and_contract_scenarios() -> void:
	var _st: Dictionary = _fresh_state()
	var _today: int = int(_st.get("last_sim_day", 11))

	# 注册 3 名独立同行：蓝旗商队、光村织户阿岚、邻城行商陈氏
	S3.register_peer_trader(_st, {
		"peer_id": "blue_flag", "name": "蓝旗商队", "role": "convoy",
		"loc": C.LOC_LIGHT_VILLAGE, "route": [C.LOC_LIGHT_VILLAGE, C.LOC_KRISTALA],
		"goal_goods": C.GOODS_LINEN, "goal_loc": C.LOC_KRISTALA,
		"cash": 500, "stock": {C.GOODS_SALT: 2},
	})
	S3.register_peer_trader(_st, {
		"peer_id": "weaver_alan", "name": "织户阿岚", "role": "weaver",
		"loc": C.LOC_LIGHT_VILLAGE, "route": [C.LOC_LIGHT_VILLAGE],
		"goal_goods": C.GOODS_LINEN, "goal_loc": C.LOC_KRISTALA,
		"cash": 120, "stock": {C.GOODS_LINEN: 4},
	})
	S3.register_peer_trader(_st, {
		"peer_id": "rival_chen", "name": "陈氏行商", "role": "rival",
		"loc": C.LOC_LIGHT_VILLAGE, "route": [C.LOC_LIGHT_VILLAGE, C.LOC_DELA],
		"goal_goods": C.GOODS_LINEN, "goal_loc": C.LOC_DELA,
		"cash": 300, "stock": {},
	})

	# 局面 1：蓝旗先买（从阿岚收走 1 匹亚麻布，单价 120）
	var _s1: Dictionary = S3.peer_buy_spot_from_seller(
		_st, "blue_flag", "weaver_alan", C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN, 1, 120, _today,
		"villager_witness", "光村村民"
	)
	var _bf_after1: Dictionary = S3.get_peer_trader(_st, "blue_flag")
	_check(
		bool(_s1.get("ok", false)) and int(_bf_after1["cash"]) == 380 and int(_bf_after1["stock"][C.GOODS_LINEN]) == 1,
		"局面1 蓝旗先买：真实扣本金(500->380)、得布+1，且村民可追查买主"
	)

	# 局面 2：织户先卖（阿岚不等玩家，直接卖 1 匹给本地市场，单价 125）
	var _s2: Dictionary = S3.peer_sell_direct_to_market(_st, "weaver_alan", C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN, 1, 125, _today)
	_check(
		bool(_s2.get("ok", false)) and int(_s2["seller_remaining"]) == 2,
		"局面2 织户先卖：不为玩家专留，直接售出1匹增现金125，剩2匹"
	)

	# 局面 3：双方各出一匹共同交货（合单，单价 150，分批逐人结清）
	var _money_b3: int = WSData.get_player_money()
	S3.create_joint_contract(_st, "joint_1", C.LOC_KRISTALA, C.GOODS_LINEN, 2, 150, false, [
		{"id": "player", "pledged_qty": 1}, {"id": "weaver_alan", "pledged_qty": 1}
	], _today + 3)
	var _set3: Dictionary = S3.settle_joint_contract(_st, "joint_1", {"player": 1, "weaver_alan": 1}, _today + 1)
	var _inv_after_joint: Dictionary = S3.get_next_peer_invitation(_st, "weaver_alan", _today + 2)
	_check(
		bool(_set3.get("settled", false)) and int(_set3["payouts"]["player"]) == 150
		and int(_set3["payouts"]["weaver_alan"]) == 150
		and WSData.get_player_money() == _money_b3 + 150
		and str(_inv_after_joint.get("offer_type", "")) == "priority_joint_next"
		and str(_inv_after_joint.get("text", "")).contains("亚麻布"),
		"局面3 双方各出一匹合单交付：逐人结清各150，下次邀请追到上次合单事实"
	)

	# 局面 4：另一个同行已抢先（陈氏行商抢走阿岚最后 1 匹，玩家晚一步且可找到买主）
	var _s4: Dictionary = S3.peer_buy_spot_from_seller(
		_st, "rival_chen", "weaver_alan", C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN, 1, 130, _today + 2,
		"villager_witness_2", "光村集市门房"
	)
	var _s4_late: Dictionary = S3.peer_buy_spot_from_seller(
		_st, "blue_flag", "weaver_alan", C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN, 1, 130, _today + 2
	)
	var _find_buyer: Dictionary = S3.query_specific_goods_intel(_st, "villager_witness_2", C.GOODS_LINEN, _today + 2)
	var _inv_chen: Dictionary = S3.get_next_peer_invitation(_st, "rival_chen", _today + 3)
	_check(
		bool(_s4.get("ok", false)) and not bool(_s4_late.get("ok", true))
		and str(_find_buyer["fact"].get("buyer_id", "")) == "rival_chen"
		and str(_inv_chen.get("offer_type", "")) == "post_preempt_collab",
		"局面4 另一同行已抢先：晚一步买不到，但可从成交记录找到陈氏行商并在下次合作"
	)

	# 局面 5：玩家不来（整批合同 all_or_nothing=true，凑不齐解除同行预留，下次要求先押定金）
	var _bf_stock_before: int = int(S3.get_peer_trader(_st, "blue_flag")["stock"][C.GOODS_LINEN])
	S3.create_joint_contract(_st, "aon_noshow", C.LOC_KRISTALA, C.GOODS_LINEN, 2, 160, true, [
		{"id": "player", "pledged_qty": 1}, {"id": "blue_flag", "pledged_qty": 1}
	], _today + 4)
	var _set5: Dictionary = S3.settle_joint_contract(_st, "aon_noshow", {"player": 0, "blue_flag": 1}, _today + 4)
	var _bf_after5: Dictionary = S3.get_peer_trader(_st, "blue_flag")
	var _inv_after_noshow: Dictionary = S3.get_next_peer_invitation(_st, "blue_flag", _today + 5)
	_check(
		str(_set5.get("status", "")) == "released_unfilled"
		and int(_bf_after5.get("reserved_stock", {}).get(C.GOODS_LINEN, 0)) == 0
		and int(_bf_after5["stock"][C.GOODS_LINEN]) == _bf_stock_before
		and bool(_inv_after_noshow.get("require_deposit", false))
		and str(_inv_after_noshow.get("offer_type", "")) == "deposit_required_next",
		"局面5 玩家不来：整批合同解除同行预留(库存无损归位)，下次邀请追责要求先押定金"
	)


# 5. 同价局 vs 价差局行为分化 + 存盘压实与全图守恒
func _test_same_price_vs_spread_and_compact() -> void:
	# 同价局：合单价=单卖价=140，单人只有1匹且独行车费40、拼车平摊20 → 理性合单
	var _same_p: Dictionary = S3.evaluate_peer_cooperation_choice(1, 2, 140, 140, 40, 20)
	# 价差局：单卖急单价180、合单价140 → 单卖净得140 > 合单净得120 → 理性抢先单卖
	var _spread_p: Dictionary = S3.evaluate_peer_cooperation_choice(1, 2, 140, 180, 40, 20)
	_check(
		str(_same_p.get("decision", "")) == "cooperate_joint"
		and str(_spread_p.get("decision", "")) == "sell_solo_first",
		"同价局(%s)与价差局(%s)无箭头无首通奖下行为分化可解释" % [
			str(_same_p.get("decision", "")), str(_spread_p.get("decision", ""))
		]
	)

	var _st: Dictionary = _fresh_state()
	var _today: int = int(_st.get("last_sim_day", 11))
	S3.register_peer_trader(_st, {"peer_id": "bf_save", "name": "蓝旗商队", "stock": {C.GOODS_LINEN: 2}})
	S3.create_joint_contract(_st, "open_keep", C.LOC_KRISTALA, C.GOODS_LINEN, 2, 150, true, [
		{"id": "player", "pledged_qty": 1}, {"id": "bf_save", "pledged_qty": 1}
	], _today + 10, 50)
	EconomyMarketBgUtils.compact_state_for_save(_st, _today)
	var _bytes: int = JSON.stringify(_st).to_utf8_buffer().size()
	var _inv: Dictionary = EconomyMarketBgUtils.verify_invariants(_st)
	var _open_after: Array = S3.get_returning_updates(_st, "", _today + 1, 1)["open_obligations"]
	_check(
		_bytes < 25600 and bool(_inv.get("ok", false)) and _open_after.size() == 1,
		"存盘压实保留未结契约与定金且全图守恒（体积=%dB < 25600B）" % _bytes
	)

func _test_contract_safety() -> void:
	var st := _fresh_state()
	var uid := C.GOODS_LINEN
	var loc := C.LOC_KRISTALA
	var buyer: Dictionary = st.actors[C.NODE_PRIMARY_ACTOR[loc]]
	buyer.cash = 328
	st.invariant_initial_cash = EconomyMarketBgUtils.get_total_cash(st)
	var before: int = buyer.stock.get(uid, 0)
	S3.register_peer_trader(st, {"peer_id":"p", "cash":0, "stock":{uid:1}})
	var peer := S3.get_peer_trader(st, "p")
	var part := {"id":"p", "pledged_qty":1}
	var parts := [part, {"id":"player", "pledged_qty":1}]
	var locked := st.duplicate(true)
	var locked_buyer: Dictionary = locked.actors[C.NODE_PRIMARY_ACTOR[loc]]
	locked_buyer.reserved_cash = 200
	var direct := S3.peer_sell_direct_to_market(locked, "p", loc, uid, 1, 164, 12)
	_check(not direct.ok and locked_buyer.cash == 328, "同行直售不能花掉买家预留的工钱")
	var bad := S3.create_joint_contract(st, "bad", loc, uid, 2, 164, true, [part, {"id":"missing","pledged_qty":1}], 12)
	_check(not bad.ok and peer.reserved_stock.is_empty(), "后户缺货不锁前户")
	peer.reserved_stock.clear()
	WSData.save_my_goods([])
	var cash := WSData.get_player_money()
	S3.create_joint_contract(st, "a", loc, uid, 2, 164, true, parts, 12)
	var a := S3.settle_joint_contract(st, "a", {"p":1,"player":1}, 12)
	_check(not a.get("settled", false) and peer.reserved_stock.is_empty() and buyer.cash == 328 and WSData.get_player_money() == cash, "空包虚报交付不能收钱，整单解锁")
	S3.create_joint_contract(st, "b", loc, uid, 2, 164, false, parts, 12)
	var b := S3.settle_joint_contract(st, "b", {"p":1,"player":1}, 12)
	_check(b.get("total_delivered") == 1 and buyer.cash == 164 and buyer.stock[uid] == before + 1 and peer.cash == 164 and peer.stock[uid] == 0 and WSData.get_player_money() == cash, "分交仅付实货，买家收一匹余164")
	_check(not S3.settle_joint_contract(st, "b", {"p":1}, 12).ok and EconomyMarketBgUtils.verify_invariants(st).ok, "合单不可重复支付，市场守恒")
	WSData.save_my_goods([{"item":{"uid":uid},"count":1}])
	var solo := [parts[1]]
	S3.create_joint_contract(st, "late", loc, uid, 1, 164, true, solo, 12)
	var late := S3.settle_joint_contract(st, "late", {"player":1}, 13)
	_check(not late.get("settled", false) and WSData.get_player_money() == cash, "过期交付不收款")
	S3.create_joint_contract(st, "poor", loc, uid, 1, 165, true, solo, 12)
	var poor := S3.settle_joint_contract(st, "poor", {"player":1}, 12)
	_check(not poor.get("settled", false) and WSData.get_player_money() == cash and EconomyMarketBgUtils._count_bag_goods(uid) == 1, "买方缺款不扣货")
	locked = st.duplicate(true)
	locked_buyer = locked.actors[C.NODE_PRIMARY_ACTOR[loc]]
	locked_buyer.reserved_cash = 1
	S3.create_joint_contract(locked, "locked", loc, uid, 1, 164, true, solo, 12)
	var unpaid := S3.settle_joint_contract(locked, "locked", {"player":1}, 12)
	_check(not unpaid.get("settled", false) and WSData.get_player_money() == cash and EconomyMarketBgUtils._count_bag_goods(uid) == 1, "合单不能挪用买家预留的最后一元工钱")
	S3.create_joint_contract(st, "ok", loc, uid, 1, 164, true, solo, 12)
	S3.settle_joint_contract(st, "ok", {"player":1}, 12)
	_check(buyer.cash == 0 and buyer.stock[uid] == before + 2 and WSData.get_player_money() == cash + 164 and EconomyMarketBgUtils._count_bag_goods(uid) == 0 and EconomyMarketBgUtils.verify_invariants(st).ok, "实交玩家扣货收款，买家扣款收货")

	# 独立存档：先验证重复参与和重放，再跨截止日。
	var saved := _fresh_state()
	S3.register_peer_trader(saved, {"peer_id":"p", "stock":{uid:2}})
	var duplicate := S3.create_joint_contract(saved, "dup", loc, uid, 2, 164, true, [part, part], 12)
	_check(not duplicate.ok and S3.get_peer_trader(saved, "p").reserved_stock.is_empty(), "拒绝重复参与人")
	var opened := S3.create_joint_contract(saved, "save", loc, uid, 2, 164, true, parts, 12)
	var replay := S3.create_joint_contract(saved, "save", loc, uid, 2, 164, true, parts, 12)
	_check(opened.ok and not replay.ok, "同号合单不可重建")
	EconomyMarketBgUtils.compact_state_for_save(saved, 11)
	var restored: Dictionary = bytes_to_var(var_to_bytes(saved))
	EconomyMarketBgUtils.step_days(restored, 1)
	_check(S3.get_peer_trader(restored, "p").reserved_stock.get(uid) == 1, "读档后截止日仍保留预留")
	EconomyMarketBgUtils.step_days(restored, 1)
	_check(S3.get_peer_trader(restored, "p").reserved_stock.is_empty() and EconomyMarketBgUtils.verify_invariants(restored).ok, "跨截止日自动解锁且守恒")
