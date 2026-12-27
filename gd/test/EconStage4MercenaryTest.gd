# 经营支柱 第四阶段完整验收测试：高价雇佣兵、实车护运与独立佣兵团
#
# 运行命令：
#   godot --headless --fixed-fps 60 --path . res://tscn/test/EconStage4MercenaryTest.tscn
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const S4 = preload("res://gd/util/EconomyStage4MercenaryUtils.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")
const P1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")

var _pass_count: int = 0
var _fail_count: int = 0


func _check(_label: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass_count += 1
		print("  PASS ", _label)
	else:
		_fail_count += 1
		print("  FAIL ", _label, " :: ", _detail)


func _reset_world(_day: int = 1, _player_money: int = 50000) -> Dictionary:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()
	var _hero: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_hero["name"] = "第四阶段测试"
	WSData.init_player(_hero)
	WSData.system_counter = float(_day)
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.player_data["money"] = _player_money
	WSData.player_data["team"] = []
	WSData.economy_data = {}
	WSData.wages_info_interval = {"field_wages": 0, "garrison_wages": {}}
	var _state: Dictionary = EconomyMarketBgUtils.reset_state(_day)
	return _state


func _ready() -> void:
	print("=== EconStage4MercenaryTest START ===")
	_test_1_high_price_tiers_and_extreme_gates()
	_test_2_v2_vs_v1_isolation_accrual_renew_and_conversion()
	_test_3_main_party_real_escort_5_outcomes_and_anti_cheat()
	_test_4_physical_consign_separation_and_idempotency()
	_test_5_captain_continuation_corps_schedule_and_reassignment()
	_test_6_sponsor_beneficiary_war_finance_indemnity_and_default()
	_test_7_five_scenarios_save_roundtrip_and_kill_switch()
	print("ECON_STAGE4_MERCENARY_TEST pass=%d fail=%d" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


# ------------------------------------------------------------------ 1. 三档高价报价与极缺门禁
func _test_1_high_price_tiers_and_extreme_gates() -> void:
	_reset_world(1, 100000)

	# 1.1 普通档：雇佣护卫参照二星赛娜步兵（144 / 5），3x / 5x → 432 / 25，4人60天 = 2,028
	var _o_guard: Dictionary = S4.get_v2_offer("wild_soldier_0010", 4, 3, {"today": 1})
	_check("二星雇佣护卫参照赛娜步兵(144/5)→432/25",
		int(_o_guard["ref_base_price"]) == 144 and int(_o_guard["ref_period_wage"]) == 5
		and int(_o_guard["sign_fee_per_soldier"]) == 432 and int(_o_guard["rent_per_soldier"]) == 25,
		str(_o_guard))
	_check("四名新约护卫60天合计精确=2,028，常备对照=636（净得36小单需57趟才覆盖）",
		int(_o_guard["total_cost"]) == 2028 and int(_o_guard["regular_compare_total"]) == 636
		and int(ceil(float(int(_o_guard["total_cost"])) / 36.0)) == 57,
		str(_o_guard))

	# 1.2 专长档：雇佣轻骑兵参照三星罗奥轻骑兵（344 / 13），6x / 8x → 2,064 / 104
	var _o_lcav: Dictionary = S4.get_v2_offer("wild_soldier_0011", 1, 3, {"today": 1})
	_check("三星雇佣轻骑兵参照罗奥轻骑(344/13)→2,064/104",
		int(_o_lcav["ref_base_price"]) == 344 and int(_o_lcav["ref_period_wage"]) == 13
		and int(_o_lcav["sign_fee_per_soldier"]) == 2064 and int(_o_lcav["rent_per_soldier"]) == 104,
		str(_o_lcav))

	# 1.3 极缺档门禁：四星雇佣重骑兵平时绝不20倍（即使玩家钱多或主动加急或只满足2/3条件）
	var _o_hcav_rich: Dictionary = S4.get_v2_offer("wild_soldier_0012", 1, 3, {
		"today": 1, "player_rush": true, "has_external_deadline": true, "no_alternative_troops_in_time": true, "has_competing_employer": false,
	})
	_check("玩家加急或仅2/3条件绝不触发20倍极缺（维持专长6x/8x）",
		str(_o_hcav_rich["tier"]) == S4.TIER_SPECIALIST and not bool(_o_hcav_rich["extreme_active"]),
		str(_o_hcav_rich))

	# 仅三条件齐备触发 20x / 20x（842/33 → 16,840 / 660），缺口消失后回落
	var _o_hcav_ext: Dictionary = S4.get_v2_offer("wild_soldier_0012", 1, 3, {
		"today": 1, "has_external_deadline": true, "no_alternative_troops_in_time": true, "has_competing_employer": true,
	})
	_check("三条件齐备触发四星重骑极缺20x/20x→16,840/660",
		str(_o_hcav_ext["tier"]) == S4.TIER_EXTREME and int(_o_hcav_ext["sign_fee_per_soldier"]) == 16840
		and int(_o_hcav_ext["rent_per_soldier"]) == 660,
		str(_o_hcav_ext))
	var _o_hcav_back: Dictionary = S4.get_v2_offer("wild_soldier_0012", 1, 3, {"today": 5})
	_check("缺口消失后下一份重骑报价自动回落至专长档",
		str(_o_hcav_back["tier"]) == S4.TIER_SPECIALIST and int(_o_hcav_back["sign_fee_per_soldier"]) == 842 * 6,
		str(_o_hcav_back))

	var _quote_lines: Array = S4.format_v2_quote_lines(_o_guard)
	_check("签约前透明列出今日付/日均/下次发饷日/到期总额/口粮/转正门槛",
		_quote_lines.size() >= 5 and str(_quote_lines[1]).contains("1728") and str(_quote_lines[2]).contains("2028"),
		str(_quote_lines))


# ------------------------------------------------------------------ 2. 新旧隔离、同兵种区分、按日计提、续约隔离旧账、防低价买断绕价
func _test_2_v2_vs_v1_isolation_accrual_renew_and_conversion() -> void:
	var _state: Dictionary = _reset_world(5, 50000)

	# 放入1名同兵种常备雇佣护卫（无合同标记）+ 1份旧版 v1 合同 + 1份新版 v2 合同（4人）
	var _reg_guard: Dictionary = SoldierUtils.generate_repair_simple_json("wild_soldier_0010")
	_reg_guard["custom_tag"] = "permanent_veteran"
	WSData.add_soldier([_reg_guard])

	var _v1_res: Dictionary = EconomyHireUtils.hire("wild_soldier_0010", 2)
	var _v2_res: Dictionary = S4.hire_v2("wild_soldier_0010", 4, 3, {"today": 5}, _state)
	_check("同队并存常备+v1旧约+v2新约签约成功且账目守恒",
		bool(_v1_res["ok"]) and bool(_v2_res["ok"]) and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		str(EconomyMarketBgUtils.verify_invariants(_state)))

	var _v1_id: String = str(_v1_res["contract"]["id"])
	var _v2_id: String = str(_v2_res["contract"]["id"])
	var _money_before_wins: int = WSData.get_player_money()
	for _w in range(3):
		EconomyHireUtils.on_player_battle_victory()
	var _v1_expected_refund: int = int(round(float(int(_v1_res["contract"]["deposit_total"])) * EconomyHireConstants.BET_REFUND_RATIO))
	_check("三胜只触发旧约v1返半定钱，v2新约绝不返半数签约费",
		WSData.get_player_money() == _money_before_wins + _v1_expected_refund
		and bool(EconomyHireUtils.get_contract_by_id(_v1_id)["bet_paid"]),
		"delta=%d expected=%d" % [WSData.get_player_money() - _money_before_wins, _v1_expected_refund])

	# 防换队逃租检查
	var _sample_v2_soldier: Dictionary = {}
	for _sj in WSData.get_player_team_simple_json_list():
		if str(_sj.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) == _v2_id:
			_sample_v2_soldier = _sj
			break
	_check("禁止临时佣兵私自调离主队逃租", not bool(S4.can_transfer_soldier_out_of_main_party(_sample_v2_soldier)["allowed"]))
	_check("常备兵不受临时兵调离限制", bool(S4.can_transfer_soldier_out_of_main_party(_reg_guard)["allowed"]))

	# 推进到第 20 天发饷日：校验按日计提（15天 × 4人 × 25/20 = 75）与发饷日幂等防重扣
	WSData.system_counter = 20.0
	var _preview_d20: int = S4.preview_v2_wage_due(EconomyHireUtils.get_contract_by_id(_v2_id), 20)
	_check("第5天签4人护卫至第20天发饷日精确计提75德里(15天×4×25/20)", _preview_d20 == 75, "got=%d" % _preview_d20)
	var _bd: Dictionary = EconomyHireUtils.get_temp_wages_breakdown()
	_check("混编队军饷明细单列短雇租金与最近到期人数",
		int(_bd["temp_wages"]) >= 75 and int(_bd["temp_soldiers"]) == 6, str(_bd))
	WSData.maybe_pay_wage()
	EconomyHireUtils.on_day_pass()
	# 同日重复调用 on_day_pass 必须严格幂等
	var _paid_after_1: int = int(EconomyHireUtils.get_contract_by_id(_v2_id)[S4.CONTRACT_FIELD_PAID_FEE])
	EconomyHireUtils.on_day_pass()
	var _paid_after_2: int = int(EconomyHireUtils.get_contract_by_id(_v2_id)[S4.CONTRACT_FIELD_PAID_FEE])
	_check("v2发饷日扣款与幂等性（同日重跑不二次扣）", _paid_after_1 == 75 and _paid_after_2 == 75, "%d/%d" % [_paid_after_1, _paid_after_2])

	# 提前续约：新价仅作用于新增区间 [65, 85]，旧区间 [5, 65] 仍维持 25/人
	var _ren: Dictionary = EconomyHireUtils.hire("", 0, _v2_id)
	var _v2_c: Dictionary = EconomyHireUtils.get_contract_by_id(_v2_id)
	_check("v2提前续约新价仅作用于新增区间，绝不改旧区间单价",
		bool(_ren["ok"]) and S4.get_v2_rate_for_day(_v2_c, 40) == 25 and S4.get_v2_rate_for_day(_v2_c, 70) > 25,
		"d40=%d d70=%d" % [S4.get_v2_rate_for_day(_v2_c, 40), S4.get_v2_rate_for_day(_v2_c, 70)])

	# 放人 v1 后，同兵种常备兵与 v2 成员丝毫不受误伤
	EconomyHireUtils.dismiss(_v1_id)
	var _has_reg: bool = false
	for _sj2 in WSData.get_player_team_simple_json_list():
		if str(_sj2.get("custom_tag", "")) == "permanent_veteran":
			_has_reg = true
	_check("旧约放人只移除签约成员，同兵种常备兵与v2成员完整保留",
		_has_reg and EconomyHireUtils.count_contract_soldiers(_v2_id) == 4)

	# 永久转正防低价绕过新约：先结清尾差，总支付门槛 >= 签约+首期，转正后摘标记仅领普通饷
	WSData.system_counter = 25.0
	var _conv_prev: Dictionary = S4.preview_v2_convert_to_regular(_v2_id, 25)
	_check("永久转正门槛不低于新约签约+首期且已付抵扣一次",
		bool(_conv_prev["ok"]) and bool(_conv_prev["min_guard_check"]) and int(_conv_prev["credit_applied_once"]) > 0,
		str(_conv_prev))
	var _conv: Dictionary = EconomyHireUtils.buyout(_v2_id)
	_check("v2转正后摘除合同标记、保留全部4名成员且账目守恒",
		bool(_conv["ok"]) and EconomyHireUtils.get_contract_by_id(_v2_id).is_empty()
		and WSData.get_player_team_simple_json_list().size() == 5
		and EconomyHireUtils.count_temp_soldiers(WSData.get_player_team_simple_json_list()) == 0
		and bool(EconomyMarketBgUtils.verify_invariants(_state)["ok"]),
		str(_conv))


# ------------------------------------------------------------------ 3. 主队实车护运 5 局精确算例 + 反作弊
func _make_3_owner_escort(_state: Dictionary, _ship_id: String, _team_uid: String, _today: int = 10) -> Dictionary:
	return S4.create_escort_contract(_state, {
		"shipment_id": _ship_id,
		"team_uid": _team_uid,
		"origin_loc": C.LOC_LIGHT_VILLAGE,
		"dest_loc": C.LOC_DELA,
		"today": _today,
		"gather_deadline_day": _today + 1,
		"delivery_deadline_day": _today + 2,
		"owners": [
			{"owner_id": C.ACTOR_LIGHT_VILLAGE, "goods_uid": C.GOODS_LINEN, "qty": 1, "companion_fee": 8, "ontime_fee": 8},
			{"owner_id": C.ACTOR_WING_VILLAGE, "goods_uid": C.GOODS_LINEN, "qty": 1, "companion_fee": 8, "ontime_fee": 8},
			{"owner_id": C.ACTOR_DELA_HH, "goods_uid": C.GOODS_LINEN, "qty": 1, "companion_fee": 8, "ontime_fee": 8},
		],
	})


func _test_3_main_party_real_escort_5_outcomes_and_anti_cheat() -> void:
	# 局 1：一仗没打，三匹按时交货 → 护队 48，退 0
	var _st1: Dictionary = _reset_world(10, 1000)
	var _c1: Dictionary = _make_3_owner_escort(_st1, "ship_1", "team_1", 10)
	var _e1: String = str(_c1["escort"]["id"])
	S4.record_escort_rendezvous(_st1, _e1, Vector2(100, 100), Vector2(130, 110), 10, true)
	S4.record_escort_checkpoint(_st1, _e1, Vector2(200, 100), Vector2(240, 120), true)
	var _r1: Dictionary = S4.settle_escort_delivery(_st1, _e1, {"team_uid": "team_1", "location_code": C.LOC_DELA, "day": 12, "delivered_owner_count": 3, "escort_at_handoff": true})
	# 重复到站严格幂等不二付
	var _r1_dup: Dictionary = S4.settle_escort_delivery(_st1, _e1, {"team_uid": "team_1", "location_code": C.LOC_DELA, "day": 12, "delivered_owner_count": 3, "escort_at_handoff": true})
	_check("护运局1：0战斗三匹按时交货→收48退0且重复到站幂等守恒",
		int(_r1["payout"]) == 48 and int(_r1["refund"]) == 0 and bool(_r1_dup["already_settled"])
		and WSData.get_player_money() == 1048 and bool(EconomyMarketBgUtils.verify_invariants(_st1)["ok"]),
		str(_r1))

	# 局 2：打赢一仗，仅两匹按时交付 → 护队 40，缺货户退 8
	var _st2: Dictionary = _reset_world(10, 1000)
	var _c2: Dictionary = _make_3_owner_escort(_st2, "ship_2", "team_2", 10)
	var _e2: String = str(_c2["escort"]["id"])
	S4.record_escort_rendezvous(_st2, _e2, Vector2(0, 0), Vector2(50, 0), 10, true)
	var _r2: Dictionary = S4.settle_escort_delivery(_st2, _e2, {"team_uid": "team_2", "location_code": C.LOC_DELA, "day": 12, "delivered_owner_count": 2, "escort_at_handoff": true})
	_check("护运局2：两匹按时交付→收40退8且守恒",
		int(_r2["payout"]) == 40 and int(_r2["refund"]) == 8 and WSData.get_player_money() == 1040
		and bool(EconomyMarketBgUtils.verify_invariants(_st2)["ok"]), str(_r2))

	# 局 3：出发前商定绕路（立即解锁12，新期限+1天），按新约交齐 → 护队 36
	var _st3: Dictionary = _reset_world(10, 1000)
	var _c3: Dictionary = _make_3_owner_escort(_st3, "ship_3", "team_3", 10)
	var _e3: String = str(_c3["escort"]["id"])
	var _det: Dictionary = S4.negotiate_escort_detour(_st3, _e3, true)
	S4.record_escort_rendezvous(_st3, _e3, Vector2(0, 0), Vector2(10, 0), 10, true)
	var _r3: Dictionary = S4.settle_escort_delivery(_st3, _e3, {"team_uid": "team_3", "location_code": C.LOC_DELA, "day": 13, "delivered_owner_count": 3, "escort_at_handoff": true})
	_check("护运局3：商定绕路立即解锁12、延1天按新约交齐→收36且守恒",
		bool(_det["ok"]) and int(_det["unlocked_reserved"]) == 12 and int(_r3["payout"]) == 36
		and WSData.get_player_money() == 1036 and bool(EconomyMarketBgUtils.verify_invariants(_st3)["ok"]),
		str(_det) + " / " + str(_r3))

	# 局 4：依约护送到底但三匹全误期 → 护队 24，退 24
	var _st4: Dictionary = _reset_world(10, 1000)
	var _c4: Dictionary = _make_3_owner_escort(_st4, "ship_4", "team_4", 10)
	var _e4: String = str(_c4["escort"]["id"])
	S4.record_escort_rendezvous(_st4, _e4, Vector2(0, 0), Vector2(20, 0), 10, true)
	var _r4: Dictionary = S4.settle_escort_delivery(_st4, _e4, {"team_uid": "team_4", "location_code": C.LOC_DELA, "day": 14, "delivered_owner_count": 3, "escort_at_handoff": true})
	_check("护运局4：全程护送但误期→收24退24且守恒",
		int(_r4["payout"]) == 24 and int(_r4["refund"]) == 24 and WSData.get_player_money() == 1024
		and bool(EconomyMarketBgUtils.verify_invariants(_st4)["ok"]), str(_r4))

	# 局 5：未集合及时取消 → 护队 0，退 48
	var _st5: Dictionary = _reset_world(10, 1000)
	var _c5: Dictionary = _make_3_owner_escort(_st5, "ship_5", "team_5", 10)
	var _e5: String = str(_c5["escort"]["id"])
	var _r5: Dictionary = S4.cancel_escort_contract(_st5, _e5, "escort", 0.0)
	_check("护运局5：未集合取消→收0退48且守恒",
		int(_r5["payout"]) == 0 and int(_r5["refund"]) == 48 and WSData.get_player_money() == 1000
		and bool(EconomyMarketBgUtils.verify_invariants(_st5)["ok"]), str(_r5))

	# 反作弊：隔河超距集合被拒、只在终点出现、无关车队冒领 → 全部 0 付；争议款到期核销
	var _st6: Dictionary = _reset_world(10, 1000)
	var _c6: Dictionary = _make_3_owner_escort(_st6, "ship_6", "team_6", 10)
	var _e6: String = str(_c6["escort"]["id"])
	var _far_try: Dictionary = S4.record_escort_rendezvous(_st6, _e6, Vector2(0, 0), Vector2(900, 0), 10, true)
	var _wrong_team: Dictionary = S4.settle_escort_delivery(_st6, _e6, {"team_uid": "unrelated_team_99", "location_code": C.LOC_DELA, "day": 12})
	var _dest_only: Dictionary = S4.settle_escort_delivery(_st6, _e6, {"team_uid": "team_6", "location_code": C.LOC_DELA, "day": 12, "escort_at_handoff": true})
	_check("反作弊：隔河超距拒认、无关车队冒领拒付、只到终点零报酬全退48",
		not bool(_far_try["ok"]) and not bool(_wrong_team["ok"])
		and int(_dest_only["payout"]) == 0 and int(_dest_only["refund"]) == 48
		and bool(EconomyMarketBgUtils.verify_invariants(_st6)["ok"]),
		str(_dest_only))


# ------------------------------------------------------------------ 4. 绑定实车的寄售单脱离日历自动结算
func _test_4_physical_consign_separation_and_idempotency() -> void:
	var _st: Dictionary = _reset_world(10, 2000)
	var _reg: Dictionary = EconomyConsignUtils.register_physical_consign("phys_convoy_1", C.LOC_DELA, C.GOODS_LINEN, 2, 12)
	_check("登记绑定实车的寄售单成功", bool(_reg["ok"]))

	# 期满第 15 天但实车未到：on_day_pass 绝不能自动卖出！
	WSData.system_counter = 15.0
	var _m_before: int = WSData.get_player_money()
	EconomyConsignUtils.on_day_pass()
	_check("物理绑定寄售单期满车未到：日结绝不自动卖出",
		WSData.get_player_money() == _m_before and int(_reg["record"]["settled_day"]) == 0)

	# 实车物理抵达只结一次，重复到站不二次发钱
	var _arr1: Dictionary = EconomyConsignUtils.settle_physical_consign_arrival("phys_convoy_1", C.LOC_DELA)
	var _m_after1: int = WSData.get_player_money()
	var _arr2: Dictionary = EconomyConsignUtils.settle_physical_consign_arrival("phys_convoy_1", C.LOC_DELA)
	_check("物理实车到站交割一次并幂等防重复发钱",
		int(_arr1["settled_count"]) == 1 and _m_after1 > _m_before
		and int(_arr2["settled_count"]) == 0 and WSData.get_player_money() == _m_after1,
		"m0=%d m1=%d m2=%d" % [_m_before, _m_after1, WSData.get_player_money()])

	# 半路被劫立核失货不发钱
	var _reg2: Dictionary = EconomyConsignUtils.register_physical_consign("phys_convoy_2", C.LOC_DELA, C.GOODS_LINEN, 2, 18)
	var _m_pre_raid: int = WSData.get_player_money()
	var _lost: Dictionary = EconomyConsignUtils.settle_physical_consign_lost("phys_convoy_2")
	_check("物理实车半路被劫：立核失货且不发钱",
		int(_lost["lost_count"]) == 1 and bool(_reg2["record"]["lost"])
		and int(_reg2["record"]["settled_day"]) > 0 and WSData.get_player_money() == _m_pre_raid)


# ------------------------------------------------------------------ 5. 队长续约、独立团、合包路线、争雇与改约换防
func _test_5_captain_continuation_corps_schedule_and_reassignment() -> void:
	var _st: Dictionary = _reset_world(20, 20000)
	var _h: Dictionary = S4.hire_v2("wild_soldier_0010", 4, 3, {"today": 20}, _st)
	var _cid: String = str(_h["contract"]["id"])

	# 事实驱动台词：未等伤员 vs 等过伤员
	var _cont0: Dictionary = S4.evaluate_captain_continuation(_st, _cid, C.ACTOR_LIGHT_VILLAGE)
	_h["contract"][S4.CONTRACT_FIELD_WAITED_WOUNDED] = true
	var _cont1: Dictionary = S4.evaluate_captain_continuation(_st, _cid, C.ACTOR_LIGHT_VILLAGE)
	_check("队长续约台词严格依真实事实（缺等伤员事实不讲该句）",
		not bool(_cont0["facts"]["waited_for_wounded"]) and bool(_cont1["facts"]["wounded_survived"])
		and str(_cont1["dialogue_lines"][0]).contains("伤员")
		and not str(_cont0["dialogue_lines"][0]).contains("伤员"),
		str(_cont0["dialogue_lines"]))

	# 整班转建独立团：人员从主队彻底移出只转一次，绝不同时存在于主队和团里
	var _est: Dictionary = S4.establish_corps_from_contract(_st, _cid, {"home_loc": C.LOC_DELA, "seed_cash": 200, "captain_name": "老队长·护卫"})
	var _corps_id: String = str(_est["corps"]["id"])
	_check("整班转建独立团：主队除名、合同清空、团有4人且现金守恒",
		bool(_est["ok"]) and WSData.get_player_team_simple_json_list().is_empty()
		and EconomyHireUtils.get_hires().is_empty()
		and (_est["corps"]["members"] as Array).size() == 4
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(EconomyMarketBgUtils.verify_invariants(_st)))

	# 独立团简报只显示下趟去哪/还有多少钱/谁能出发
	var _br: Dictionary = S4.get_corps_brief(_st, _corps_id)
	_check("独立团简报含下趟去哪、余款与可出发人数",
		int(_br["treasury_cash"]) == 200 and int(_br["fit_members"]) == 4 and str(_br["next_trip"]) != "",
		str(_br))

	# 多雇主确定性争雇（读档/重复评估结果完全一致）
	var _bids: Array = [
		{"employer_id": "merchant_a", "offer_fee": 120, "estimated_cost": 40, "start_day": 21, "end_day": 24, "queue_order": 2},
		{"employer_id": "merchant_b", "offer_fee": 120, "estimated_cost": 40, "start_day": 21, "end_day": 24, "queue_order": 1},
	]
	var _win1: Dictionary = S4.compete_for_corps_slot(_st, _corps_id, _bids)
	var _win2: Dictionary = S4.compete_for_corps_slot(_st, _corps_id, _bids)
	_check("多雇主同等报价按确定性轮候次序决出且读档不重抽",
		bool(_win1["ok"]) and str(_win1["winner"]["employer_id"]) == "merchant_b"
		and str(_win1["winner"]["employer_id"]) == str(_win2["winner"]["employer_id"]),
		str(_win1))

	# 合包两趟商路（纯垫款模式）：占档后领主不能硬抢，未经织户同意改约被拒，玩家替班+织户同意后成功换防！
	var _pkg_res: Dictionary = S4.create_cosponsored_route_package(_st, _corps_id, {
		"primary_employer_id": C.ACTOR_LIGHT_VILLAGE,
		"trip_count": 2, "days_per_trip": 2, "start_day": 21,
		"player_mode": "working_capital_loan", "player_advance": 40,
	})
	var _pkg_id: String = str(_pkg_res["package"]["id"])
	var _conflict_mil: Dictionary = S4.create_military_contract(_st, _corps_id, {
		"payer_id": C.ACTOR_DELA_HH, "beneficiary_id": C.ACTOR_DELA_HH, "commander_id": C.ACTOR_DELA_HH,
		"start_day": 22, "periods": 1, "days_per_period": 5, "mobilization_fee": 50, "period_fee": 100, "indemnity_escrow": 50,
	})
	var _deny_reassign: Dictionary = S4.request_schedule_reassignment(_st, _corps_id, _pkg_id, false, "player_sub")
	var _ok_reassign: Dictionary = S4.request_schedule_reassignment(_st, _corps_id, _pkg_id, true, "player_sub")
	_check("档期互斥、未经原雇主同意禁改约、同意换防后释放档期",
		bool(_pkg_res["ok"]) and not bool(_conflict_mil["ok"]) and str(_conflict_mil["reason"]) == "schedule_conflict"
		and not bool(_deny_reassign["ok"]) and bool(_ok_reassign["ok"])
		and bool(S4.is_corps_available(_st, _corps_id, 22, 26)["available"]),
		str(_conflict_mil))

	# 验证合包纯垫款不双领 + 第二趟无货自动释放档期
	var _pkg2: Dictionary = S4.create_cosponsored_route_package(_st, _corps_id, {
		"primary_employer_id": C.ACTOR_LIGHT_VILLAGE,
		"trip_count": 2, "days_per_trip": 2, "start_day": 30,
		"player_mode": "working_capital_loan", "player_advance": 40,
	})
	var _p2_id: String = str(_pkg2["package"]["id"])
	var _t1: Dictionary = S4.settle_package_trip(_st, _p2_id, true, 60) # 实际回款60，最多只退本金40！
	var _t2: Dictionary = S4.settle_package_trip(_st, _p2_id, false, 0)  # 第二趟无货立刻释档
	_check("纯垫款最多收回本金40不双领，第二趟无货立即释放档期且守恒",
		int(_t1["player_repaid_now"]) == 40 and bool(_t2["released_slot"])
		and bool(S4.is_corps_available(_st, _corps_id, 30, 34)["available"])
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_t1) + " / " + str(_t2))


# ------------------------------------------------------------------ 6. 富商代雇、战争财政600/200/100抚恤锁、欠饷三步不倒戈、断粮不删队
func _test_6_sponsor_beneficiary_war_finance_indemnity_and_default() -> void:
	var _st: Dictionary = _reset_world(30, 10000)
	var _cp_res: Dictionary = S4.register_independent_corps(_st, {
		"id": "corps_ford_guard", "captain_name": "渡口重步团", "home_loc": C.LOC_DELA,
		"member_count": 6, "treasury_cash": 100, "fund_source_actor": C.ACTOR_DELA_CARRIER,
	})
	var _cid: String = str(_cp_res["corps"]["id"])

	# 富商代雇：受益方未同意拒签；同意后三方分离，出资不夺所有权
	var _bad_aid: Dictionary = S4.create_military_contract(_st, _cid, {
		"payer_id": "player", "beneficiary_id": C.ACTOR_DELA_HH, "commander_id": C.ACTOR_DELA_HH,
		"beneficiary_agreed": false, "start_day": 31, "periods": 1, "days_per_period": 10,
		"mobilization_fee": 100, "period_fee": 200, "indemnity_escrow": 100,
	})
	_check("富商代雇未经受益方同意绝不成约", not bool(_bad_aid["ok"]) and str(_bad_aid["reason"]) == "beneficiary_consent_required")

	# 战争财政算例（11 §5）：城库恰好 600 → 集结 100 + 两期 400 + 抚恤封存 100 = 余 0
	var _city_actor: Dictionary = _st["actors"][C.ACTOR_DELA_HH]
	var _orig_city_cash: int = int(_city_actor["cash"])
	var _delta_to_600: int = 600 - _orig_city_cash
	_city_actor["cash"] = 600
	_st["invariant_initial_cash"] = int(_st["invariant_initial_cash"]) + _delta_to_600

	var _mil_res: Dictionary = S4.create_military_contract(_st, _cid, {
		"payer_id": C.ACTOR_DELA_HH, "beneficiary_id": C.ACTOR_DELA_HH, "commander_id": C.ACTOR_DELA_HH,
		"start_day": 31, "periods": 2, "days_per_period": 10, "upfront_periods": 2,
		"mobilization_fee": 100, "period_fee": 200, "indemnity_escrow": 100,
	})
	var _mid: String = str(_mil_res["mission"]["id"])
	_check("战争财政600签集结100+两期400+抚恤封存100后自由余额=0且守恒",
		bool(_mil_res["ok"]) and int(_city_actor["cash"]) == 0
		and int(_mil_res["mission"]["indemnity_escrow"]) == 100
		and not bool(_mil_res["mission"]["ownership_transferred"])
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_mil_res))

	# 商路中断仅实收 60：续一期需 200 → 缺 140，严禁挪用 100 抚恤金！
	_city_actor["cash"] = 60
	_st["invariant_initial_cash"] = int(_st["invariant_initial_cash"]) + 60
	var _ren_fail: Dictionary = S4.renew_military_contract(_st, _mid, 1)
	_check("断路仅收60续期200报缺140，严禁挪用100伤亡抚恤金",
		not bool(_ren_fail["ok"]) and int(_ren_fail["deficit"]) == 140
		and int(_ren_fail["indemnity_locked"]) == 100 and int(_mil_res["mission"]["indemnity_escrow"]) == 100,
		str(_ren_fail))

	# 商路畅通实收 240（60 + 180）：成功续期，余 40，抚恤 100 仍封存
	_city_actor["cash"] = 240
	_st["invariant_initial_cash"] = int(_st["invariant_initial_cash"]) + 180
	var _ren_ok: Dictionary = S4.renew_military_contract(_st, _mid, 1)
	_check("商路畅通实收240续期200成功余40，抚恤100仍完好封存",
		bool(_ren_ok["ok"]) and int(_ren_ok["remaining_free"]) == 40
		and int(_ren_ok["indemnity_still_locked"]) == 100
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_ren_ok))

	# 欠饷三步：拒新约 → 宽限守阵地（绝不倒戈） → 宽限满交接撤离（绝不倒戈） → 战后结清抚恤回流民用
	var _u1: Dictionary = S4.handle_military_unpaid_wages(_st, _mid, 1)
	var _u2: Dictionary = S4.handle_military_unpaid_wages(_st, _mid, 1)
	_check("欠饷先拒新约、宽限守原阵地、满期交接撤离且绝不临阵切阵营",
		str(_u1["action"]) == "grace_hold_position" and not bool(_u1["flipped_faction"])
		and bool(_u1["accept_new_blocked"])
		and str(_u2["action"]) == "orderly_handoff_withdraw" and not bool(_u2["flipped_faction"]),
		str(_u1) + " / " + str(_u2))

	var _ret: Dictionary = S4.settle_military_and_return_to_civilian(_st, _mid, 30)
	_check("战后按实核销抚恤30/退70，独立团平稳回流民用市场且守恒",
		bool(_ret["ok"]) and str(_ret["corps_status"]) == "idle"
		and int(_ret["indemnity_paid"]) == 30 and int(_ret["indemnity_refunded"]) == 70
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_ret))

	# 独立团缺粮保护：优先买粮或返营，绝不静默删队丢账
	var _cp: Dictionary = S4.get_stage4_readonly(_st)["corps"][_cid]
	_cp["food_points"] = 0.0
	var _fres: Dictionary = S4.handle_corps_food_shortage(_st, _cid)
	_check("独立团断粮优先本地买粮或返营休整，绝不静默删队丢账且守恒",
		bool(_fres["ok"]) and not bool(_fres["deleted"])
		and S4.get_stage4_readonly(_st)["corps"].has(_cid)
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]),
		str(_fres))


# ------------------------------------------------------------------ 7. 五局对照、存读档压实(<25KB)与停用回退
func _test_7_five_scenarios_save_roundtrip_and_kill_switch() -> void:
	var _st: Dictionary = _reset_world(40, 30000)

	# 1) 验证不强刷伏击（和平日推进10天无自动伏击生成）
	var _raids_before: int = int(_st["stats"].get("world_convoy_raids", 0))
	EconomyMarketBgUtils.step_days(_st, 10)
	_check("和平推进10天不因Stage4强刷伏击且守恒",
		int(_st["stats"].get("world_convoy_raids", 0)) == _raids_before
		and bool(EconomyMarketBgUtils.verify_invariants(_st)["ok"]))

	# 2) 创建活跃护运 + 独立团，走完整 WSData 存读档与无损压实校验体积 < 25 KB
	var _c: Dictionary = _make_3_owner_escort(_st, "ship_save", "team_save", 50)
	S4.register_independent_corps(_st, {"id": "corps_save_1", "captain_name": "存档守卫团", "home_loc": C.LOC_KRISTALA, "member_count": 4})
	EconomyMarketBgUtils.compact_state_for_save(_st, 50)
	var _bytes_size: int = JSON.stringify(_st).to_utf8_buffer().size()
	var _payload: Dictionary = {
		"system_counter": WSData.system_counter,
		"player_data": WSData.player_data.duplicate(true),
		"economy_data": WSData.economy_data.duplicate(true),
	}
	var _raw: PackedByteArray = var_to_bytes(_payload)
	var _loaded: Dictionary = bytes_to_var(_raw)
	WSData.clear_data()
	WSData.load_save_data(_loaded)
	var _st_after: Dictionary = EconomyMarketBgUtils.get_state()
	var _s4_after: Dictionary = S4.get_stage4_readonly(_st_after)
	_check("完整存读档后活跃护运与独立团无损保留、体积<25KB且守恒",
		_s4_after.get("escorts", {}).has(str(_c["escort"]["id"]))
		and _s4_after.get("corps", {}).has("corps_save_1")
		and _bytes_size < 25600
		and bool(EconomyMarketBgUtils.verify_invariants(_st_after)["ok"]),
		"bytes=%d" % _bytes_size)

	# 3) 停用开关：关闭 Stage 4 后阻新单，旧版 v1 短雇与买断照常可运行
	S4.set_enabled(_st_after, false)
	var _blk_v2: Dictionary = S4.hire_v2("wild_soldier_0010", 2, 3, {"today": 50}, _st_after)
	var _blk_esc: Dictionary = _make_3_owner_escort(_st_after, "ship_blk", "team_blk", 50)
	var _legacy_v1: Dictionary = EconomyHireUtils.hire("wild_soldier_0010", 2)
	_check("关闭Stage4开关阻新单，旧版v1短雇与既有买断独立照常运行",
		not bool(_blk_v2["ok"]) and not bool(_blk_esc["ok"]) and bool(_legacy_v1["ok"]),
		str(_blk_v2) + " / " + str(_legacy_v1))
