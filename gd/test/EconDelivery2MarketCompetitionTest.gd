# 经营支柱总任务清单 · 交付 2《多个商号争市场，情报跟着人走》跨系统联合验收
# 30天旁观 + 120天四商号竞争 + 封路解封 + 盈利扩编/有序退场/可解释入行本金 + 失联货批可追查不自动判毁 + 三来源指定货打探绝不掉回粗糙大豆
# 运行：godot --headless --fixed-fps 60 --path . res://tscn/test/EconDelivery2MarketCompetitionTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const BG = preload("res://gd/util/EconomyMarketBgUtils.gd")
const P1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")
const S2 = preload("res://gd/util/EconomyStage2MarketUtils.gd")
const S3 = preload("res://gd/util/EconomyStage3IntelPeerUtils.gd")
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


func _reset(_day: int = 10) -> Dictionary:
	seed(20260202)
	WSData.clear_data()
	WSLocationData.init_data()
	WSData.player_data = {"money": 5000, "goods": [], "team": [], "morale": 60.0}
	WSData.system_counter = float(_day)
	WSData.economy_data = {}
	return BG.reset_state(_day, "default")


func _rebaseline(_st: Dictionary) -> void:
	_st["invariant_initial_cash"] = BG.get_total_cash(_st)
	_st["player_net_cash_out"] = 0
	var _s3: Dictionary = S3._get_s3(_st)
	_s3["peer_income"] = 0
	_s3["peer_net_sold"] = {}
	_st["stats"]["initial_goods"] = BG.get_total_goods(_st)
	for _uid: String in C.CORE_GOODS:
		_st["stats"]["produced"][_uid] = 0
		_st["stats"]["consumed"][_uid] = 0
		_st["stats"]["player_net_sold"][_uid] = 0


func _ready() -> void:
	print("=== EconDelivery2MarketCompetitionTest START ===")
	_test_1_30d_watch_120d_compete_and_blockade_recovery()
	_test_2_carrier_lifecycle_expand_exit_and_reentry()
	_test_3_missing_shipment_trace_and_no_auto_destroy()
	_test_4_three_intel_sources_specific_goods_no_soybean_fallback()
	print("ECON_DELIVERY2_COMPETITION pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _test_1_30d_watch_120d_compete_and_blockade_recovery() -> void:
	var _st_w: Dictionary = _reset(1)
	var _ok30: bool = true
	for _d in range(30):
		WSData.system_counter = float(2 + _d)
		BG.step_days(_st_w, 1)
		_ok30 = _ok30 and bool(BG.verify_invariants(_st_w)["ok"])
	var _w_trips: int = 0
	for _cid: String in C.CARRIER_ACTORS:
		_w_trips += int(_st_w["actors"][_cid]["trips_done"])
	_check("同起点旁观30天四商号自主跑单且每日守恒", _ok30 and _w_trips >= 20, "trips=%d" % _w_trips)

	# 120 天竞争 + 期间第 40~55 天封锁德拉亚麻布后再解封
	var _st: Dictionary = _reset(1)
	var _ok120: bool = true
	var _saw_block_avoid: bool = false
	var _saw_post_unblock_dela: bool = false
	var _saw_linen_or_wax: bool = false
	var _saw_timber_or_bread: bool = false
	for _d2 in range(1, 121):
		WSData.system_counter = float(_d2 + 1)
		if _d2 == 40:
			S6.enact_trade_restriction(_st, {
				"type": "blockade", "control_location": C.LOC_DELA,
				"goods_uids": [C.GOODS_LINEN], "start_day": _d2 + 1, "end_day": _d2 + 16,
			})
		BG.step_days(_st, 1)
		_ok120 = _ok120 and bool(BG.verify_invariants(_st)["ok"])
		if _d2 == 42:
			var _plan: Dictionary = S2.evaluate_cross_region_decision(_st, C.ACTOR_BLUE_BANNER, _st["actors"][C.ACTOR_BLUE_BANNER], _d2 + 1, true)
			_saw_block_avoid = true
			for _c in _plan.get("candidates", []):
				if str(_c.get("to_loc", "")) == C.LOC_DELA and str(_c.get("goods_uid", "")) == C.GOODS_LINEN:
					_saw_block_avoid = false
		for _tr in _st.get("in_transit", []):
			if _tr is Dictionary:
				var _u: String = str(_tr.get("goods_uid", ""))
				if _u in [C.GOODS_LINEN, C.GOODS_WAX]:
					_saw_linen_or_wax = true
				if _u in [C.GOODS_TIMBER, C.GOODS_BREAD]:
					_saw_timber_or_bread = true
				if _d2 >= 60 and str(_tr.get("to", "")) == C.LOC_DELA:
					_saw_post_unblock_dela = true

	var _all_four_active: bool = true
	for _cid2: String in C.CARRIER_ACTORS:
		var _a: Dictionary = _st["actors"][_cid2]
		print("CARRIER_120D id=%s home=%s loc=%s trips=%d cash=%d cap=%d status=%s last=%s" % [
			_cid2, str(C.CARRIER_HOME_CITY[_cid2]), str(_a["loc"]),
			int(_a["trips_done"]), int(_a["cash"]), int(_a.get("capacity", 4)),
			str(_a["status"]), str(_a.get("last_route", "")),
		])
		if int(_a["trips_done"]) < 8:
			_all_four_active = false
	_check("120天四商号全程竞争(布蜡与木粮双线)、封路避让解封恢复且每日守恒",
		_ok120 and _all_four_active and _saw_block_avoid and _saw_post_unblock_dela
		and _saw_linen_or_wax and _saw_timber_or_bread,
		"ok=%s all4=%s avoid=%s unblock=%s lw=%s tb=%s" % [
			str(_ok120), str(_all_four_active), str(_saw_block_avoid),
			str(_saw_post_unblock_dela), str(_saw_linen_or_wax), str(_saw_timber_or_bread)
		])


func _test_2_carrier_lifecycle_expand_exit_and_reentry() -> void:
	var _st: Dictionary = _reset(20)
	var _blue: Dictionary = _st["actors"][C.ACTOR_BLUE_BANNER]
	var _khh: Dictionary = _st["actors"][C.ACTOR_KRISTALA_HH]

	# 2.1 盈利扩编：本金 >= 2200 且跑满 8 趟 → 实付 180 给本城户主，容量 4 -> 5
	_blue["cash"] = 2400
	_blue["trips_done"] = 10
	_blue["capacity"] = 4
	_blue["status"] = "active"
	var _khh_before: int = int(_khh["cash"])
	_rebaseline(_st)
	BG._update_carrier_lifecycle(_st, C.ACTOR_BLUE_BANNER, _blue, 21)
	_check("商号盈利扩编实付180给本城居民且容量4→5、三账守恒",
		int(_blue["capacity"]) == 5 and int(_khh["cash"]) == _khh_before + 180 and bool(BG.verify_invariants(_st)["ok"]))

	# 2.2 亏损缩线与有未清债务时禁止逃债退场
	_blue["cash"] = 60
	_blue["idle_days"] = 11
	_blue["stock"] = {C.GOODS_BREAD: 0, C.GOODS_LINEN: 0, C.GOODS_WAX: 0, C.GOODS_TIMBER: 0, C.GOODS_SALT: 0}
	_rebaseline(_st)
	BG._update_carrier_lifecycle(_st, C.ACTOR_BLUE_BANNER, _blue, 22)
	var _shrunk_cap: int = int(_blue["capacity"])
	_st["player_loans"] = [{"carrier": C.ACTOR_BLUE_BANNER, "amount": 120, "due_day": 30, "loc": C.LOC_KRISTALA}]
	_blue["idle_days"] = 20
	BG._update_carrier_lifecycle(_st, C.ACTOR_BLUE_BANNER, _blue, 23)
	var _blocked_by_debt: bool = str(_blue["status"]) != "suspended_exit"
	# 结清玩家债权后允许有序歇业退场
	_st["player_loans"].clear()
	BG._update_carrier_lifecycle(_st, C.ACTOR_BLUE_BANNER, _blue, 24)
	var _exited_cleanly: bool = str(_blue["status"]) == "suspended_exit"

	# 2.3 歇业满 8 天后由本城居民实际拨付 220 德里。
	_khh["cash"] = 2200
	_rebaseline(_st)
	var before: int = _blue.cash
	BG._update_carrier_lifecycle(_st, C.ACTOR_BLUE_BANNER, _blue, 31)
	_check("未满八日不提前拨款", _blue.status == "suspended_exit" and _khh.cash == 2200 and _blue.cash == before)
	BG._update_carrier_lifecycle(_st, C.ACTOR_BLUE_BANNER, _blue, 32)
	_check("亏损先缩车、欠债禁逃退、清债后有序退场并获本城220启动本金复出且守恒",
		_shrunk_cap == 4 and _blocked_by_debt and _exited_cleanly
		and str(_blue["status"]) == "active" and str(_blue.get("reentry_source", "")) == C.ACTOR_KRISTALA_HH
		and int(_blue.get("reentry_capital", 0)) == 220 and _blue.cash == before + 220 and _khh.cash == 1980
		and bool(BG.verify_invariants(_st)["ok"]))


func _test_3_missing_shipment_trace_and_no_auto_destroy() -> void:
	var _st: Dictionary = _reset(20)
	P1B.ensure_1b_state(_st)
	var _cid: String = C.ACTOR_DELA_CARRIER
	_st["actors"][_cid]["loc"] = C.LOC_DELA
	_st["actors"][_cid]["stock"][C.GOODS_LINEN] = 4
	_st["actors"][_cid]["cash"] = 1200
	_st["actors"][C.ACTOR_DELA_HH]["stock"][C.GOODS_BREAD] = 6
	_st["actors"][C.ACTOR_KRISTALA_HH]["stock"][C.GOODS_LINEN] = 0
	_st["actors"][C.ACTOR_KRISTALA_HH]["cash"] = 2000
	_st["nodes"][C.LOC_KRISTALA]["deferred_need"][C.GOODS_LINEN] = 4
	_st["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12000
	_st["nodes"][C.LOC_DELA]["price_bp"][C.GOODS_LINEN] = 7500
	_rebaseline(_st)
	S2.publish_closing_quotes(_st, 19)
	var _trip_res: Dictionary = P1B.create_caravan_trip_and_load(_st, _cid, 20, {
		"origin_loc": C.LOC_DELA, "dest_loc": C.LOC_KRISTALA, "only_goods_uid": C.GOODS_LINEN,
	})
	var _tid: String = str(_trip_res.get("trip_id", ""))
	var _team_json: Dictionary = {
		"uid": str(_trip_res.get("team_uid", "")),
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY,
		P1B.TEAM_CARAVAN_TRIP_KEY: _tid,
		P1B.TEAM_CARAVAN_CARRIER_KEY: _cid,
	}
	# 模拟旧档失联无灭失实证 → 进入 pending_audit，货物绝不自动判毁
	var _audit: Dictionary = P1B.on_caravan_raided(_team_json, {"confirmed_destroyed": false, "reason": "legacy_missing_convoy", "day": 21}, _st)
	var _lost_before: int = int(P1B.get_1b_readonly(_st).get("stats_lost", {}).get(C.GOODS_LINEN, 0))
	var _inv_pending: bool = bool(BG.verify_invariants(_st)["ok"])
	# 追查找回：货物原样退回德拉商队库存，三账守恒
	var _linen_before: int = int(_st["actors"][_cid]["stock"][C.GOODS_LINEN])
	var _returned_state: Dictionary = _st.duplicate(true)
	var _returned := P1B.on_caravan_return_home(C.LOC_DELA, _team_json, _returned_state, {"day": 22})
	var _recovered: int = _returned_state.actors[_cid].stock[C.GOODS_LINEN]
	var _returned_again := P1B.on_caravan_return_home(C.LOC_DELA, _team_json, _returned_state, {"day": 22})
	_check("待查车队真实回到始发地后只归还一次，钱货守恒",
		_returned.ok and (_returned_again.get("idempotent_noop", false) or _returned_again.get("reason") == "trip_not_found")
		and _recovered > _linen_before and _returned_state.actors[_cid].stock[C.GOODS_LINEN] == _recovered
		and BG.verify_invariants(_returned_state).ok, str([_returned, _returned_again, BG.verify_invariants(_returned_state)]))
	var _traced: Dictionary = P1B.trace_pending_audit_caravan(_st, _tid, true, 22)
	var _linen_after: int = int(_st["actors"][_cid]["stock"][C.GOODS_LINEN])
	_check("旧档失联货批进入待查(绝不自动判毁)且追查找回退回货主、三账守恒",
		bool(_trip_res.get("ok", false)) and str(_audit.get("status", "")) == "pending_audit"
		and _lost_before == 0 and _inv_pending
		and str(_traced.get("status", "")) == "traced_recovered"
		and _linen_after > _linen_before and bool(BG.verify_invariants(_st)["ok"]),
		"trip=%s audit=%s traced=%s linen=%d->%d inv=%s" % [str(_trip_res.get("ok")), str(_audit), str(_traced), _linen_before, _linen_after, str(BG.verify_invariants(_st))])


func _test_4_three_intel_sources_specific_goods_no_soybean_fallback() -> void:
	var _st: Dictionary = _reset(25)
	# 登记三类不同来源见闻：村民讲产地、商队讲沿途、酒馆讲转述
	S3.record_villager_observation(_st, "villager_light_1", "光村织户", C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN, 4, 130, C.ACTOR_BLUE_BANNER, "蓝旗阿岚", 24)
	S3.record_convoy_route_observation(_st, "convoy_blue_1", "蓝旗商队", [C.LOC_KRISTALA, C.LOC_DELA], {C.GOODS_LINEN: 2}, 25)
	S3.record_intel_fact(_st, {
		"source_id": "tavern_kristala_1", "source_type": "tavern", "source_name": "克里斯塔拉酒馆掌柜",
		"location_code": C.LOC_DELA, "observed_day": 23, "goods_uid": C.GOODS_LINEN,
		"price_min": 175, "price_max": 190, "qty_min": 2, "qty_max": 4, "evidence": "昨儿过路脚夫转述德拉缺布",
	})
	var _q_vil: Dictionary = S3.query_specific_goods_intel(_st, "villager_light_1", C.GOODS_LINEN, 25, false, C.LOC_LIGHT_VILLAGE)
	var _q_con: Dictionary = S3.query_specific_goods_intel(_st, "convoy_blue_1", C.GOODS_LINEN, 25, false, C.LOC_KRISTALA)
	var _q_tav: Dictionary = S3.query_specific_goods_intel(_st, "tavern_kristala_1", C.GOODS_LINEN, 25, false, C.LOC_KRISTALA)
	# 问村民它不知道的盐 → 直说不知道并给可选相近品，绝不静默掉回粗糙大豆(food_0029)
	var _q_miss: Dictionary = S3.query_specific_goods_intel(_st, "villager_light_1", C.GOODS_SALT, 25, false, C.LOC_LIGHT_VILLAGE)
	var _miss_text: String = str(_q_miss.get("message", ""))
	var _sim_list: Array = _q_miss.get("similar_goods", [])
	_check("三类来源(村民/商队/酒馆)精准回答亚麻布，问未知盐时直说无消息且绝不掉回粗糙大豆",
		bool(_q_vil.get("found", false)) and bool(_q_con.get("found", false)) and bool(_q_tav.get("found", false))
		and not bool(_q_miss.get("found", true))
		and not _miss_text.contains("粗糙大豆") and not _sim_list.has("food_0029"),
		"vil=%s con=%s tav=%s miss=%s" % [str(_q_vil.get("found")), str(_q_con.get("found")), str(_q_tav.get("found")), str(_q_miss)])
