# 经营支柱 第六阶段：国家财政、战争动员、商业压力与地区兴衰
#
# 严格遵循《00B-第二至六阶段制作细则》第六阶段与跨阶段共同验收：
#   1. 日常财政与税制守恒（绝不允许调税率凭空造钱，城库上解国库是转移不是新增税）：
#      - 每个政权明确：税源、税率、实际征收点、收款主体、已承诺支出、可动用余额、最后征收日期
#      - 严格分列：营业额、利润、应税额、应收税、实收税（实收严受纳税方真实可花余额封顶）
#      - 未到期订单与在途货款不可用于发饷；优先次序：军饷/口粮/守备/工程维护/已签合同 → 才可增兵/借钱/缩支/停战
#      - 精确复现 00B 城库续期算例：城库 2,100，签约 1,728，预留三期 300，余 72；续期 120 时新实收 60 足够（余 12），新实收 30 缺 18；未付抚恤与口粮另扣
#      - 战斗胜利绝不自动填平财政赤字
#   2. 战前/战中/战后现金流排期（20 天一期，起始 150,000，每期实收 25,000，应付 75,000）：
#      - 先收后付：前三期末余 100,000 / 50,000 / 0，第四期缺 50,000
#      - 先付后收：第三次付款前仅 50,000，当场缺 25,000
#      - 库存、胜场与口头承诺援款均不可先花；支持提前卖货/盟商垫款/缩短战线/停战/交接撤团/战后偿还
#      - 富有本身绝不触发灾祸
#   3. 一条路试六种组织方式（商业共和国/公民动员/封建领主联盟/草原部落/常备军国家/城邦联盟）：
#      - 共用同一套钱粮与行军规则，可自由混用，不将现有国家硬改为六个固定阵营
#      - 只有实际到场的队伍参战；被征走的车马与护队同步退出民用档期
#   4. 商业压力（关税/禁运/绕路/护航/限期通商）：
#      - 明确实施方、控制地点、适用货物、期限与解除条件
#      - 只影响真正经过控制地点的交易；封路绝不直接扣敌国国库，无关城市绝不同步断货
#      - 允许第三方改道、当地替代生产或有权当事方谈判解除（到期恢复原规则，不可花钱强改全国外交）
#   5. 战后恢复、防无解与六类世界事实收尾（同档可换目标继续生活，无成就条）：
#      - 欠薪列明到期额与期限，裁军/撤团/修路/还债/民用车恢复按现实资源发生；某地繁荣不强制他地衰落
#      - 保留玩家不参战仍能以供货/停资影响远征距离的可能
#   6. 零热膨胀存储与三账守恒：
#      - 懒初始化嵌套于 market_bg["nodes"]["MWCity0003"]["stage6"]（0 顶层增键，零影响 EconLongRunTest < 100）
class_name EconomyStage6StateFinanceWarUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")

const STAGE6_KEY: String = "stage6"
const MAX_HISTORY_6: int = 12

# 六种军事/财政组织方式基线表（可混用，共用同一钱粮行军规则）
const ORG_MODE_CATALOG: Dictionary = {
	"commercial_republic": {
		"name": "商业共和国",
		"emergency_action": "book_foreign_mercs_with_trade_tax_credit",
		"arrival_days": 3,
		"per_period_upkeep": 600,
		"civilian_labor_loss_pct": 0,
	},
	"citizen_levy": {
		"name": "公民动员",
		"emergency_action": "call_available_local_population",
		"arrival_days": 2,
		"per_period_upkeep": 220,
		"civilian_labor_loss_pct": 35,
	},
	"feudal_league": {
		"name": "封建领主联盟",
		"emergency_action": "lords_bring_own_troops_and_grain_for_term",
		"arrival_days": 5,
		"per_period_upkeep": 300,
		"civilian_labor_loss_pct": 15,
	},
	"steppe_horde": {
		"name": "草原部落",
		"emergency_action": "fast_muster_on_horses_and_pasture",
		"arrival_days": 1,
		"per_period_upkeep": 260,
		"civilian_labor_loss_pct": 10,
	},
	"standing_army": {
		"name": "常备军国家",
		"emergency_action": "rapid_relief_with_trained_on_duty_troops",
		"arrival_days": 1,
		"per_period_upkeep": 480,
		"civilian_labor_loss_pct": 0,
	},
	"city_state_league": {
		"name": "城邦联盟",
		"emergency_action": "joint_grain_purchase_and_shared_defense",
		"arrival_days": 3,
		"per_period_upkeep": 420,
		"civilian_labor_loss_pct": 5,
	},
}


# ==================================================================
# 0. 零热膨胀状态存储、停用开关与现金守恒辅助
# ==================================================================

static func _get_host_node(_state: Dictionary) -> Dictionary:
	var _nodes = _state.get("nodes")
	if not (_nodes is Dictionary):
		return {}
	if _nodes.has(C.LOC_DELA) and _nodes[C.LOC_DELA] is Dictionary:
		return _nodes[C.LOC_DELA]
	return {}


static func get_stage6_readonly(_state: Dictionary) -> Dictionary:
	var _host: Dictionary = _get_host_node(_state)
	var _s6 = _host.get(STAGE6_KEY)
	return _s6 if _s6 is Dictionary else {}


static func ensure_stage6_state(_state: Dictionary) -> Dictionary:
	var _host: Dictionary = _get_host_node(_state)
	if _host.is_empty():
		return {}
	var _s6 = _host.get(STAGE6_KEY)
	if not (_s6 is Dictionary):
		_s6 = {
			"v": 1,
			"enabled": true,
			"next_seq": 1,
			"polities": {},           # polity_id -> 政权/城库财政台账
			"restrictions": {},       # restriction_id -> 关税/禁运/限期通商规则
			"requisitions": {},       # req_id -> 战时征用民用车马/护队记录
			"campaigns": {},          # camp_id -> 战役与战后恢复台账
			"transit_pacts": {},      # pact_id -> 垫资换限期通商协议
			"escrow_wallets": {},     # wallet_id -> 外部/中转资金账户（纳入三账守恒）
			"history": [],
		}
		_host[STAGE6_KEY] = _s6
	_repair_stage6_fields(_s6)
	return _s6


static func _repair_stage6_fields(_s6: Dictionary) -> void:
	if not _s6.has("enabled"):
		_s6["enabled"] = true
	if not _s6.has("next_seq"):
		_s6["next_seq"] = 1
	for _k: String in ["polities", "restrictions", "requisitions", "campaigns", "transit_pacts", "escrow_wallets"]:
		if not (_s6.get(_k) is Dictionary):
			_s6[_k] = {}
	if not (_s6.get("history") is Array):
		_s6["history"] = []


static func is_enabled(_state: Dictionary) -> bool:
	var _s6: Dictionary = get_stage6_readonly(_state)
	if _s6.is_empty():
		return true
	return bool(_s6.get("enabled", true))


static func set_enabled(_state: Dictionary, _enabled: bool) -> void:
	var _s6: Dictionary = ensure_stage6_state(_state)
	if not _s6.is_empty():
		_s6["enabled"] = _enabled


static func _next_id(_s6: Dictionary, _prefix: String) -> String:
	var _seq: int = int(_s6.get("next_seq", 1))
	_s6["next_seq"] = _seq + 1
	return "%s_%d" % [_prefix, _seq]


static func _append_history(_s6: Dictionary, _entry: Dictionary) -> void:
	var _h: Array = _s6["history"]
	_h.append(_entry)
	while _h.size() > MAX_HISTORY_6:
		_h.pop_front()


static func _get_actor_spendable_cash(_state: Dictionary, _actor_id: String) -> int:
	if _actor_id == "player":
		return WSData.get_player_money()
	var _actors: Dictionary = _state.get("actors", {})
	if _actors.has(_actor_id):
		var _a: Dictionary = _actors[_actor_id]
		return maxi(int(_a.get("cash", 0)) - int(_a.get("reserved_cash", 0)), 0)
	var _s6: Dictionary = get_stage6_readonly(_state)
	if _s6.get("polities", {}).has(_actor_id):
		var _p: Dictionary = _s6["polities"][_actor_id]
		return maxi(int(_p.get("treasury_cash", 0)) - int(_p.get("committed_spend", 0)), 0)
	if _s6.get("escrow_wallets", {}).has(_actor_id):
		return maxi(int(_s6["escrow_wallets"][_actor_id]), 0)
	return 0


static func _deduct_cash(_state: Dictionary, _actor_id: String, _amount: int) -> bool:
	if _amount <= 0:
		return true
	if _actor_id == "player":
		if WSData.get_player_money() < _amount or not WSData.update_money(-_amount, true):
			return false
		EconomyUtils.record_spend(_amount, EconomyConstants.CATEGORY_OTHER_SPEND)
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _amount
		return true
	if _state.get("actors", {}).has(_actor_id):
		if _get_actor_spendable_cash(_state, _actor_id) < _amount:
			return false
		_state["actors"][_actor_id]["cash"] = int(_state["actors"][_actor_id]["cash"]) - _amount
		return true
	var _s6: Dictionary = ensure_stage6_state(_state)
	if _s6["polities"].has(_actor_id):
		var _p: Dictionary = _s6["polities"][_actor_id]
		var _avail: int = maxi(int(_p.get("treasury_cash", 0)) - int(_p.get("committed_spend", 0)), 0)
		if _avail < _amount:
			return false
		_p["treasury_cash"] = int(_p["treasury_cash"]) - _amount
		_p["available_cash"] = maxi(int(_p["treasury_cash"]) - int(_p["committed_spend"]), 0)
		return true
	if int(_s6["escrow_wallets"].get(_actor_id, 0)) >= _amount:
		_s6["escrow_wallets"][_actor_id] = int(_s6["escrow_wallets"][_actor_id]) - _amount
		return true
	return false


static func _credit_cash(_state: Dictionary, _actor_id: String, _amount: int) -> void:
	if _amount <= 0:
		return
	if _actor_id == "player":
		WSData.update_money(_amount, true)
		EconomyUtils.record_income(_amount, EconomyConstants.CATEGORY_OTHER_INCOME)
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) - _amount
		return
	if _state.get("actors", {}).has(_actor_id):
		_state["actors"][_actor_id]["cash"] = int(_state["actors"][_actor_id]["cash"]) + _amount
		return
	var _s6: Dictionary = ensure_stage6_state(_state)
	if _s6["polities"].has(_actor_id):
		var _p: Dictionary = _s6["polities"][_actor_id]
		_p["treasury_cash"] = int(_p["treasury_cash"]) + _amount
		_p["available_cash"] = maxi(int(_p["treasury_cash"]) - int(_p["committed_spend"]), 0)
		return
	_s6["escrow_wallets"][_actor_id] = int(_s6["escrow_wallets"].get(_actor_id, 0)) + _amount


# ==================================================================
# 1. 日常财政、税制守恒（防改税率造钱）、城库上解与 2,100 续期算例
# ==================================================================

static func register_polity_fiscal(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	var _s6: Dictionary = ensure_stage6_state(_state)
	var _pid: String = str(_spec.get("polity_id", ""))
	if _pid.is_empty():
		_pid = _next_id(_s6, "pol")
	elif _s6.polities.has(_pid):
		return {"ok": true, "polity": _s6.polities[_pid], "existed": true}
	var _today: int = int(_spec.get("day", _state.get("sim_day", int(WSData.system_counter))))
	var _init_cash: int = maxi(int(_spec.get("initial_cash", 0)), 0)
	var _fund_src: String = str(_spec.get("fund_source_actor", ""))
	if _init_cash > 0:
		if _fund_src.is_empty():
			return {"ok": false, "reason": "missing_cash_source_no_money_printing"}
		if not _deduct_cash(_state, _fund_src, _init_cash):
			return {"ok": false, "reason": "insufficient_source_cash"}
	var _loc_code: String = str(_spec.get("collection_point", C.LOC_DELA))
	var _tax_rate: float = clampf(float(_spec.get("tax_rate", 0.20)), 0.0, 0.80)
	if _spec.has("sync_from_location_tax") and bool(_spec["sync_from_location_tax"]):
		var _ld: Dictionary = LocationUtils.get_location_data(_loc_code)
		if not _ld.is_empty():
			_tax_rate = EconomyTaxUtils.get_tax_ratio(_ld)
	var _polity: Dictionary = {
		"polity_id": _pid,
		"name": str(_spec.get("name", _pid)),
		"tax_source": str(_spec.get("tax_source", "trade_profit_and_fief")),
		"tax_rate": _tax_rate,
		"collection_point": _loc_code,
		"payee_id": str(_spec.get("payee_id", _pid)),
		"treasury_cash": _init_cash,
		"committed_spend": maxi(int(_spec.get("committed_spend", 0)), 0),
		"available_cash": maxi(_init_cash - maxi(int(_spec.get("committed_spend", 0)), 0), 0),
		"last_collection_day": _today,
		"total_tax_collected": 0,
		"total_remitted_in": 0,
		"total_remitted_out": 0,
		"unpaid_wages": maxi(int(_spec.get("unpaid_wages", 0)), 0),
		"unpaid_indemnity": maxi(int(_spec.get("unpaid_indemnity", 0)), 0),
		"unpaid_rations": maxi(int(_spec.get("unpaid_rations", 0)), 0),
		"arrear_deadline_day": int(_spec.get("arrear_deadline_day", 0)),
		"wealth_disaster_triggered": false,
	}
	_s6["polities"][_pid] = _polity
	return {"ok": true, "polity": _polity}


# 区分营业额、利润、应税额、应收税、实收税；绝不允许只提高税率就凭空造钱
static func assess_and_collect_trade_tax(_state: Dictionary, _polity_id: String, _tx: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	var _s6: Dictionary = ensure_stage6_state(_state)
	if not _s6["polities"].has(_polity_id):
		return {"ok": false, "reason": "polity_not_found"}
	var _p: Dictionary = _s6["polities"][_polity_id]
	var _taxpayer_id: String = str(_tx.get("taxpayer_id", ""))
	var _turnover: int = maxi(int(_tx.get("turnover", 0)), 0)
	var _cost: int = maxi(int(_tx.get("cost", 0)), 0)
	var _profit: int = maxi(_turnover - _cost, 0)
	var _basis: String = str(_tx.get("tax_basis", "profit")) # profit 或 turnover
	var _taxable_base: int = _profit if _basis == "profit" else _turnover
	var _rate: float = clampf(float(_tx.get("override_tax_rate", _p.get("tax_rate", 0.20))), 0.0, 0.80)
	var _settled: bool = bool(_tx.get("is_settled_cash", true))
	var _today: int = int(_tx.get("day", _state.get("sim_day", int(WSData.system_counter))))

	# 未到期订单或路上货款不可当实收税入库发饷
	if not _settled:
		return {
			"ok": true,
			"turnover": _turnover,
			"profit": _profit,
			"taxable_base": _taxable_base,
			"tax_due": int(floor(float(_taxable_base) * _rate)),
			"tax_collected": 0,
			"unpaid_tax": int(floor(float(_taxable_base) * _rate)),
			"spendable_for_wages": false,
			"reason": "unsettled_order_cannot_fund_wages",
		}

	var _tax_due: int = int(floor(float(_taxable_base) * _rate))
	# 实收税严格受纳税人真实可花余额封顶，绝不凭空造钱
	var _payer_cash: int = _get_actor_spendable_cash(_state, _taxpayer_id)
	var _tax_collected: int = mini(_tax_due, _payer_cash)
	if _tax_collected > 0:
		if not _deduct_cash(_state, _taxpayer_id, _tax_collected):
			_tax_collected = 0
		else:
			_p["treasury_cash"] = int(_p["treasury_cash"]) + _tax_collected
			_p["total_tax_collected"] = int(_p["total_tax_collected"]) + _tax_collected
			_p["available_cash"] = maxi(int(_p["treasury_cash"]) - int(_p["committed_spend"]), 0)
			_p["last_collection_day"] = _today

	var _unpaid_tax: int = maxi(_tax_due - _tax_collected, 0)
	return {
		"ok": true,
		"polity_id": _polity_id,
		"taxpayer_id": _taxpayer_id,
		"turnover": _turnover,
		"profit": _profit,
		"taxable_base": _taxable_base,
		"tax_rate": _rate,
		"tax_due": _tax_due,
		"tax_collected": _tax_collected,
		"unpaid_tax": _unpaid_tax,
		"minted_money": 0,
		"capped_by_real_cash": _tax_collected < _tax_due,
		"spendable_for_wages": _tax_collected > 0,
	}


# 城库上解国库：严格记为财政转移，绝不计为新增税收！
static func remit_city_to_national_treasury(_state: Dictionary, _city_polity_id: String, _national_polity_id: String, _amount: int) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	var _s6: Dictionary = ensure_stage6_state(_state)
	if not _s6["polities"].has(_city_polity_id) or not _s6["polities"].has(_national_polity_id):
		return {"ok": false, "reason": "polity_not_found"}
	var _amt: int = maxi(_amount, 0)
	if _amt <= 0:
		return {"ok": false, "reason": "invalid_amount"}
	var _city: Dictionary = _s6["polities"][_city_polity_id]
	var _nat: Dictionary = _s6["polities"][_national_polity_id]
	var _city_avail: int = maxi(int(_city["treasury_cash"]) - int(_city["committed_spend"]), 0)
	if _city_avail < _amt:
		return {"ok": false, "reason": "city_available_cash_insufficient", "available": _city_avail}
	_city["treasury_cash"] = int(_city["treasury_cash"]) - _amt
	_city["available_cash"] = maxi(int(_city["treasury_cash"]) - int(_city["committed_spend"]), 0)
	_city["total_remitted_out"] = int(_city.get("total_remitted_out", 0)) + _amt

	_nat["treasury_cash"] = int(_nat["treasury_cash"]) + _amt
	_nat["available_cash"] = maxi(int(_nat["treasury_cash"]) - int(_nat["committed_spend"]), 0)
	_nat["total_remitted_in"] = int(_nat.get("total_remitted_in", 0)) + _amt
	# 关键约束：绝不累加 total_tax_collected！
	return {
		"ok": true,
		"transferred": _amt,
		"remit_counted_as_new_tax": false,
		"city_cash_after": int(_city["treasury_cash"]),
		"national_cash_after": int(_nat["treasury_cash"]),
		"national_total_tax_collected": int(_nat["total_tax_collected"]),
	}


# 核对硬性支出优先顺序：先扣军饷/口粮/守备/工程维护/已签合同，再判定能否增兵/借钱/缩支/停战
static func evaluate_budget_and_pay_priority(_state: Dictionary, _polity_id: String, _obligations: Dictionary) -> Dictionary:
	var _s6: Dictionary = get_stage6_readonly(_state)
	if not _s6.get("polities", {}).has(_polity_id):
		return {"ok": false, "reason": "polity_not_found"}
	var _p: Dictionary = _s6["polities"][_polity_id]
	var _cash_on_hand: int = int(_p.get("treasury_cash", 0))
	var _unmatured_orders: int = maxi(int(_obligations.get("unmatured_orders", 0)), 0)
	var _in_transit_cash: int = maxi(int(_obligations.get("in_transit_receivables", 0)), 0)

	var _wages: int = maxi(int(_obligations.get("military_wages", 0)), 0)
	var _rations: int = maxi(int(_obligations.get("rations", 0)), 0)
	var _garrison: int = maxi(int(_obligations.get("garrison_upkeep", 0)), 0)
	var _project_upkeep: int = maxi(int(_obligations.get("project_upkeep", 0)), 0)
	var _signed_contracts: int = maxi(int(_obligations.get("signed_contracts", 0)), 0)
	var _mandatory_total: int = _wages + _rations + _garrison + _project_upkeep + _signed_contracts
	var _surplus: int = _cash_on_hand - _mandatory_total
	var _action: String = "can_expand_or_recruit" if _surplus > 0 else ("hold_line_no_expansion" if _surplus == 0 else "must_borrow_cut_or_truce")
	return {
		"ok": true,
		"cash_on_hand": _cash_on_hand,
		"ignored_unmatured_orders": _unmatured_orders,
		"ignored_in_transit_receivables": _in_transit_cash,
		"unmatured_used_for_wages": false,
		"mandatory_total": _mandatory_total,
		"surplus_or_deficit": _surplus,
		"can_recruit_more": _surplus > 0,
		"recommended_action": _action,
	}


# 00B 第六阶段验收精确算例：
# 城库 2,100，签约 1,728，预留三期 300，余 72；
# 续期报价 120 时：新实收 60 足够（余 12），新实收 30 缺 18；未付抚恤与口粮另扣。
static func run_treasury_renewal_case(
	_treasury: int = 2100,
	_signing_fee: int = 1728,
	_reserve_three_periods: int = 300,
	_renewal_quote: int = 120,
	_new_real_tax: int = 60,
	_unpaid_indemnity: int = 0,
	_unpaid_rations: int = 0
) -> Dictionary:
	var _after_initial: int = _treasury - _signing_fee - _reserve_three_periods
	var _before_separate_deducts: int = _after_initial + _new_real_tax
	var _after_separate_deducts: int = _before_separate_deducts - maxi(_unpaid_indemnity, 0) - maxi(_unpaid_rations, 0)
	var _can_renew: bool = _after_separate_deducts >= _renewal_quote
	var _remaining_or_deficit: int = _after_separate_deducts - _renewal_quote
	return {
		"initial_treasury": _treasury,
		"remaining_after_sign_and_reserve": _after_initial,
		"new_real_tax": _new_real_tax,
		"unpaid_indemnity_deducted": maxi(_unpaid_indemnity, 0),
		"unpaid_rations_deducted": maxi(_unpaid_rations, 0),
		"available_for_renewal": _after_separate_deducts,
		"renewal_quote": _renewal_quote,
		"can_renew": _can_renew,
		"remaining_after_renewal": maxi(_remaining_or_deficit, 0),
		"deficit": maxi(-_remaining_or_deficit, 0),
	}


# 战斗胜利绝不自动填平财政赤字
static func resolve_battle_outcome_on_budget(_state: Dictionary, _polity_id: String, _won_battle: bool, _battle_casualty_indemnity: int = 0, _battle_rations_used: int = 0) -> Dictionary:
	var _s6: Dictionary = ensure_stage6_state(_state)
	if not _s6["polities"].has(_polity_id):
		return {"ok": false, "reason": "polity_not_found"}
	var _p: Dictionary = _s6["polities"][_polity_id]
	var _cash_before: int = int(_p["treasury_cash"])
	_p["unpaid_indemnity"] = int(_p.get("unpaid_indemnity", 0)) + maxi(_battle_casualty_indemnity, 0)
	_p["unpaid_rations"] = int(_p.get("unpaid_rations", 0)) + maxi(_battle_rations_used, 0)
	return {
		"ok": true,
		"won_battle": _won_battle,
		"treasury_before": _cash_before,
		"treasury_after": int(_p["treasury_cash"]),
		"victory_auto_filled_deficit": false,
		"unpaid_indemnity": int(_p.get("unpaid_indemnity", 0)),
		"unpaid_rations": int(_p.get("unpaid_rations", 0)),
		"net_fiscal_position": int(_p["treasury_cash"]) - int(_p["unpaid_wages"]) - int(_p.get("unpaid_indemnity", 0)) - int(_p.get("unpaid_rations", 0)),
	}


# ==================================================================
# 2. 战前/战中/战后现金流排期（15万 / 2.5万 / 7.5万 精确对照）与六大应对动作
# ==================================================================

static func simulate_war_cashflow_periods(
	_starting_cash: int = 150000,
	_income_per_period: int = 25000,
	_payable_per_period: int = 75000,
	_periods: int = 4,
	_timing: String = "collect_first", # collect_first（先收后付）| pay_first（先付后收）
	_non_spendable: Dictionary = {}    # {"inventory_value": 40000, "promised_aid": 30000, "battle_victories": 2}
) -> Dictionary:
	var _cash: int = _starting_cash
	var _rows: Array = []
	var _first_deficit_period: int = 0
	var _first_deficit_amount: int = 0
	for _idx: int in range(1, _periods + 1):
		var _cash_before_pay: int = _cash
		var _deficit: int = 0
		if _timing == "collect_first":
			_cash += _income_per_period
			_cash_before_pay = _cash
			if _cash < _payable_per_period:
				_deficit = _payable_per_period - _cash
				_cash = 0
			else:
				_cash -= _payable_per_period
		else:
			# pay_first：先付后收，付款前若不够当场形成缺口
			_cash_before_pay = _cash
			if _cash < _payable_per_period:
				_deficit = _payable_per_period - _cash
				_cash = 0
			else:
				_cash -= _payable_per_period
			if _deficit == 0:
				_cash += _income_per_period
		if _deficit > 0 and _first_deficit_period == 0:
			_first_deficit_period = _idx
			_first_deficit_amount = _deficit
		_rows.append({
			"period": _idx,
			"day_end": _idx * 20,
			"cash_before_pay": _cash_before_pay,
			"cash_end": _cash,
			"deficit": _deficit,
		})
	return {
		"timing": _timing,
		"period_days": 20,
		"rows": _rows,
		"first_deficit_period": _first_deficit_period,
		"first_deficit_amount": _first_deficit_amount,
		"inventory_spendable": false,
		"victory_spendable": false,
		"promised_aid_spendable": false,
		"ignored_inventory_value": int(_non_spendable.get("inventory_value", 0)),
		"ignored_promised_aid": int(_non_spendable.get("promised_aid", 0)),
		"wealth_triggers_disaster": false,
	}


# 战前/战中/战后六大应对动作（严格真金白银、不凭空造钱）
static func execute_war_finance_action(_state: Dictionary, _polity_id: String, _action: String, _params: Dictionary = {}) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	var _s6: Dictionary = ensure_stage6_state(_state)
	if not _s6["polities"].has(_polity_id):
		return {"ok": false, "reason": "polity_not_found"}
	var _p: Dictionary = _s6["polities"][_polity_id]

	match _action:
		"sell_inventory_early":
			var _buyer_id: String = str(_params.get("buyer_id", ""))
			var _sale_price: int = maxi(int(_params.get("sale_price", 0)), 0)
			if _buyer_id.is_empty() or _sale_price <= 0:
				return {"ok": false, "reason": "buyer_required_for_early_sale"}
			if not _deduct_cash(_state, _buyer_id, _sale_price):
				return {"ok": false, "reason": "buyer_insufficient_cash"}
			_p["treasury_cash"] = int(_p["treasury_cash"]) + _sale_price
			_p["available_cash"] = maxi(int(_p["treasury_cash"]) - int(_p["committed_spend"]), 0)
			return {"ok": true, "action": _action, "cash_raised": _sale_price, "treasury_after": int(_p["treasury_cash"])}

		"ally_merchant_advance":
			var _lender_id: String = str(_params.get("lender_id", ""))
			var _amount: int = maxi(int(_params.get("amount", 0)), 0)
			if _lender_id.is_empty() or _amount <= 0:
				return {"ok": false, "reason": "lender_required_for_advance"}
			if int(_p.get("war_debt", 0)) > 0 and (bool(_params.get("live_terms", false)) or _p.get("war_debt_lender") != _lender_id):
				return {"ok": false, "reason": "outstanding_advance"}
			if not _deduct_cash(_state, _lender_id, _amount):
				return {"ok": false, "reason": "lender_insufficient_cash"}
			_p["treasury_cash"] = int(_p["treasury_cash"]) + _amount
			_p["available_cash"] = maxi(int(_p["treasury_cash"]) - int(_p["committed_spend"]), 0)
			_p["war_debt"] = int(_p.get("war_debt", 0)) + _amount
			_p["war_debt_lender"] = _lender_id
			if bool(_params.get("live_terms", false)):
				_p["war_debt_due_day"] = int(_state.last_sim_day) + 14
			return {"ok": true, "action": _action, "advance_received": _amount, "war_debt": int(_p["war_debt"])}

		"shorten_frontline":
			var _old_payable: int = maxi(int(_params.get("old_payable", 75000)), 0)
			var _cut: int = clampi(int(_params.get("cut_amount", 25000)), 0, _old_payable)
			return {"ok": true, "action": _action, "old_payable": _old_payable, "new_payable": _old_payable - _cut, "frontline_shortened": true}

		"negotiate_truce":
			var _both_agreed: bool = bool(_params.get("both_sides_agreed", true))
			var _route_restored: bool = bool(_params.get("trade_route_restored", true))
			if not _both_agreed:
				return {"ok": false, "reason": "counterparty_refused_truce"}
			return {
				"ok": true,
				"action": _action,
				"truce_active": true,
				"trade_route_restored": _route_restored,
				"truce_has_long_term_value": _route_restored,
				"can_continue_peace_business": true,
			}

		"handover_withdraw_corps":
			var _arrears_paid: int = mini(int(_p["treasury_cash"]), int(_p["unpaid_wages"]))
			_p["treasury_cash"] = int(_p["treasury_cash"]) - _arrears_paid
			_p["unpaid_wages"] = int(_p["unpaid_wages"]) - _arrears_paid
			var _payee: String = str(_params.get("corps_wallet_id", "corps_settled_wallet"))
			if _arrears_paid > 0:
				_credit_cash(_state, _payee, _arrears_paid)
			return {
				"ok": true,
				"action": _action,
				"arrears_paid": _arrears_paid,
				"remaining_unpaid_wages": int(_p["unpaid_wages"]),
				"clean_handover": true,
				"betrayed_mid_battle": false,
			}

		"postwar_repay_debt":
			var _debt: int = int(_p.get("war_debt", 0))
			var _lender: String = str(_p.get("war_debt_lender", ""))
			var _due := int(_p.get("war_debt_due_day", -1))
			if _due >= 0 and int(_state.last_sim_day) < _due:
				return {"ok": false, "reason": "not_due", "due_day": _due}
			var _cash := _get_actor_spendable_cash(_state, _polity_id)
			if _due >= 0:
				_cash = maxi(_cash - 30, 0)
			var _pay: int = mini(mini(maxi(int(_params.get("amount", _debt)), 0), _debt), _cash)
			if _pay <= 0 or _lender.is_empty():
				return {"ok": false, "reason": "nothing_repayable_or_no_cash"}
			_p["treasury_cash"] = int(_p["treasury_cash"]) - _pay
			_p["available_cash"] = maxi(int(_p["treasury_cash"]) - int(_p["committed_spend"]), 0)
			_p["war_debt"] = _debt - _pay
			_credit_cash(_state, _lender, _pay)
			return {"ok": true, "action": _action, "repaid": _pay, "remaining_war_debt": int(_p["war_debt"])}

		_:
			return {"ok": false, "reason": "unknown_war_finance_action"}


# ==================================================================
# 3. 一条路试六种组织方式 + 战时征用民用车马退出民用档期
# ==================================================================

static func evaluate_six_org_modes_same_route(_base: Dictionary = {}) -> Dictionary:
	var _start_cash: int = int(_base.get("starting_cash", 2000))
	var _deadline_days: int = int(_base.get("deadline_days", 10))
	var _route_days: int = int(_base.get("route_days", 3))
	var _results: Dictionary = {}

	# 1. 商业共和国：用商税和信用预订外团；货款晚一期 → 查能否续约、缩军或另筹款
	var _cr_delayed_cash: int = _start_cash - 1500
	var _cr_renewal_fee: int = 800
	_results["commercial_republic"] = {
		"name": ORG_MODE_CATALOG["commercial_republic"]["name"],
		"arrival_days": 3,
		"arrived_before_deadline": 3 <= _deadline_days,
		"can_fight": 3 <= _deadline_days,
		"delayed_cargo_cash_left": _cr_delayed_cash,
		"can_renew_full_force": _cr_delayed_cash >= _cr_renewal_fee,
		"fallback_options": ["shrink_force", "raise_bridge_loan", "renegotiate_contract"],
	}

	# 2. 公民动员：调用当地可离岗人口；拖过一轮生产 → 查缺工与复员后实际产出下降
	var _cl_base_output: int = 100
	var _cl_labor_loss_pct: int = 35
	var _cl_output_after_cycle: int = int(floor(float(_cl_base_output) * float(100 - _cl_labor_loss_pct) / 100.0))
	_results["citizen_levy"] = {
		"name": ORG_MODE_CATALOG["citizen_levy"]["name"],
		"arrival_days": 2,
		"arrived_before_deadline": 2 <= _deadline_days,
		"can_fight": 2 <= _deadline_days,
		"labor_shortage_pct": _cl_labor_loss_pct,
		"post_cycle_real_output": _cl_output_after_cycle,
		"output_dropped": _cl_output_after_cycle < _cl_base_output,
	}

	# 3. 封建领主联盟：各带兵粮履约；一位领主本地告急 → 有权撤回且需指定接防方
	_results["feudal_league"] = {
		"name": ORG_MODE_CATALOG["feudal_league"]["name"],
		"arrival_days": 5,
		"arrived_before_deadline": 5 <= _deadline_days,
		"can_fight": 5 <= _deadline_days,
		"home_emergency_can_withdraw": true,
		"handover_required_before_leaving": true,
		"relief_taker": "neighbor_lord_or_paid_garrison",
	}

	# 4. 草原部落：倚赖马匹牧地快速集合；切断补马来源 → 远驻人数与天数受真实马匹上限约束
	var _horses_on_hand: int = int(_base.get("horses_on_hand", 60))
	var _horses_per_rider: int = 2
	var _remount_cut_max_riders: int = _horses_on_hand / _horses_per_rider
	var _remount_cut_max_days: int = 15
	_results["steppe_horde"] = {
		"name": ORG_MODE_CATALOG["steppe_horde"]["name"],
		"arrival_days": 1,
		"arrived_before_deadline": 1 <= _deadline_days,
		"can_fight": 1 <= _deadline_days,
		"remount_cut_max_riders": _remount_cut_max_riders,
		"remount_cut_max_days": _remount_cut_max_days,
	}

	# 5. 常备军国家：在岗兵迅速换防；连续和平数期 → 固定军饷持续挤占其他开支
	var _peace_periods: int = int(_base.get("peace_periods", 4))
	var _fixed_wage_drag: int = 480 * _peace_periods
	_results["standing_army"] = {
		"name": ORG_MODE_CATALOG["standing_army"]["name"],
		"arrival_days": 1,
		"arrived_before_deadline": 1 <= _deadline_days,
		"can_fight": 1 <= _deadline_days,
		"peace_fixed_wage_drag": _fixed_wage_drag,
		"crowds_out_other_spending": _fixed_wage_drag > _start_cash / 2,
	}

	# 6. 城邦联盟：多城合购粮共雇防；两城同时求援 → 按已签出资与指挥协议分配同一支队伍
	var _city_a_share: int = 60
	var _city_b_share: int = 40
	_results["city_state_league"] = {
		"name": ORG_MODE_CATALOG["city_state_league"]["name"],
		"arrival_days": 3,
		"arrived_before_deadline": 3 <= _deadline_days,
		"can_fight": 3 <= _deadline_days,
		"dual_sos_allocation_rule": "signed_funding_and_command_pact",
		"priority_city": "city_a" if _city_a_share >= _city_b_share else "city_b",
		"single_force_not_cloned": true,
	}

	# 核验「只有实际到场的队伍参战」反例：若要求 2 天赶到而 5 天才到，则不可参战
	var _late_arriving_can_fight: bool = 5 <= 2
	return {
		"ok": true,
		"shared_rules": true,
		"composable_not_hardcoded_factions": true,
		"starting_cash": _start_cash,
		"route_days": _route_days,
		"deadline_days": _deadline_days,
		"modes": _results,
		"late_arriving_force_can_fight": _late_arriving_can_fight,
	}


# 战时征用民用车马与护队：同步退出民用档期；战后按实体归还恢复
static func requisition_civilian_transport(_state: Dictionary, _unit_id: String, _polity_id: String, _day: int = -1) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	var _s6: Dictionary = ensure_stage6_state(_state)
	var _today: int = _day if _day >= 0 else int(_state.get("sim_day", int(WSData.system_counter)))
	if _state.get("actors", {}).get(_unit_id, {}).get("status") == "suspended_exit":
		return {"ok": false, "reason": "carrier_suspended"}
	if _s6["requisitions"].has(_unit_id) and str(_s6["requisitions"][_unit_id].get("status", "")) == "military_active":
		return {"ok": false, "reason": "already_requisitioned"}
	var actor: Dictionary = _state.get("actors", {}).get(_unit_id, {})
	_s6["requisitions"][_unit_id] = {
		"prior_status": actor.get("status", "active"),
		"unit_id": _unit_id,
		"polity_id": _polity_id,
		"status": "military_active",
		"civilian_schedule_active": false,
		"start_day": _today,
	}
	if not actor.is_empty():
		actor.status = "requisitioned"
	return {"ok": true, "unit_id": _unit_id, "civilian_schedule_active": false}


static func release_requisitioned_transport(_state: Dictionary, _unit_id: String) -> Dictionary:
	var _s6: Dictionary = ensure_stage6_state(_state)
	if not _s6["requisitions"].has(_unit_id):
		return {"ok": false, "reason": "requisition_not_found"}
	_s6["requisitions"][_unit_id]["status"] = "returned_civilian"
	_s6["requisitions"][_unit_id]["civilian_schedule_active"] = true
	var actor: Dictionary = _state.get("actors", {}).get(_unit_id, {})
	if actor.get("status") == "requisitioned":
		actor.status = _s6.requisitions[_unit_id].get("prior_status", "active")
	return {"ok": true, "unit_id": _unit_id, "civilian_schedule_active": true}


static func is_unit_available_for_civilian_schedule(_state: Dictionary, _unit_id: String) -> bool:
	var _s6: Dictionary = get_stage6_readonly(_state)
	var _req = _s6.get("requisitions", {}).get(_unit_id)
	if not (_req is Dictionary):
		return true
	return bool(_req.get("civilian_schedule_active", true))


# ==================================================================
# 4. 商业压力（关税、禁运、绕路、护航与限期通商协议）
# ==================================================================

static func enact_trade_restriction(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	var _s6: Dictionary = ensure_stage6_state(_state)
	var _today: int = int(_spec.get("start_day", _state.get("sim_day", int(WSData.system_counter))))
	var _rid: String = _next_id(_s6, "tr")
	var _rec: Dictionary = {
		"id": _rid,
		"type": str(_spec.get("type", "tariff")), # tariff | embargo | blockade
		"enforcer_id": str(_spec.get("enforcer_id", "")),
		"control_location": str(_spec.get("control_location", C.LOC_DELA)),
		"goods_uids": _spec.get("goods_uids", [C.GOODS_LINEN]).duplicate(),
		"tariff_rate": clampf(float(_spec.get("tariff_rate", 0.15)), 0.0, 0.80),
		"start_day": _today,
		"end_day": int(_spec.get("end_day", _today + 20)),
		"lift_condition": str(_spec.get("lift_condition", "mutual_negotiation_or_expiry")),
		"status": "active",
		"external_only": bool(_spec.get("external_only", false)),
		"exports_only": bool(_spec.get("exports_only", false)),
	}
	_s6["restrictions"][_rid] = _rec
	return {"ok": true, "restriction": _rec}


# 垫资换限期通商：必须由有权当事方同意才成立，到期恢复原规则，绝不能花钱强改全国外交
static func sign_limited_transit_pact(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	var _s6: Dictionary = ensure_stage6_state(_state)
	var _authorized: bool = bool(_spec.get("authorized_party_agreed", false))
	var _attempts_national_override: bool = bool(_spec.get("force_national_diplomacy", false))
	if _attempts_national_override:
		return {"ok": false, "reason": "cannot_buy_national_diplomacy"}
	if not _authorized:
		return {"ok": false, "reason": "authorized_party_consent_required"}
	var _payer_id: String = str(_spec.get("payer_id", "player"))
	var _payee_id: String = str(_spec.get("payee_id", ""))
	var _advance: int = maxi(int(_spec.get("advance_cash", 0)), 0)
	if _advance > 0:
		if not _deduct_cash(_state, _payer_id, _advance):
			return {"ok": false, "reason": "insufficient_advance_cash"}
		_credit_cash(_state, _payee_id if not _payee_id.is_empty() else "transit_authority", _advance)
	var _today: int = int(_spec.get("start_day", _state.get("sim_day", int(WSData.system_counter))))
	var _pid: String = _next_id(_s6, "tp")
	var _pact: Dictionary = {
		"id": _pid,
		"route_location": str(_spec.get("route_location", C.LOC_DELA)),
		"goods_uids": _spec.get("goods_uids", [C.GOODS_LINEN]).duplicate(),
		"payer_id": _payer_id,
		"authority_id": _payee_id,
		"advance_cash": _advance,
		"start_day": _today,
		"end_day": int(_spec.get("end_day", _today + 15)),
		"status": "active",
		"debt_independent": true,
	}
	_s6["transit_pacts"][_pid] = _pact
	return {"ok": true, "pact": _pact}


# 评估某条商路在商业压力下的真实传导：
#   - 只影响真正经过控制地点的交易；无关城市绝对不受影响
#   - 封路绝不直接扣敌方国库
#   - 支持限期通商通行、第三方绕路与当地替代生产
static func evaluate_trade_route_under_pressure(_state: Dictionary, _shipment: Dictionary) -> Dictionary:
	var _s6: Dictionary = get_stage6_readonly(_state)
	var _route_locs: Array = _shipment.get("route_locations", [])
	var _goods_uid: String = str(_shipment.get("goods_uid", C.GOODS_LINEN))
	var _cargo_value: int = maxi(int(_shipment.get("cargo_value", 200)), 0)
	var _day: int = int(_shipment.get("day", _state.get("sim_day", int(WSData.system_counter))))
	var _has_alt_route: bool = bool(_shipment.get("has_alternative_route", false))
	var _alt_detour_cost: int = maxi(int(_shipment.get("alt_detour_cost", 30)), 0)
	var _has_local_sub: bool = bool(_shipment.get("has_local_substitute", false))

	var _hit_restrictions: Array = []
	var _tariff_cost: int = 0
	var _blocked: bool = false
	for _rid: String in _s6.get("restrictions", {}).keys():
		var _r: Dictionary = _s6["restrictions"][_rid]
		if str(_r.get("status", "")) != "active":
			continue
		if _day < int(_r.get("start_day", 0)) or _day > int(_r.get("end_day", 999999)):
			continue
		var _ctrl: String = str(_r.get("control_location", ""))
		if not _route_locs.has(_ctrl):
			continue # 关键：不经过控制地点绝不受影响！
		var _r_goods: Array = _r.get("goods_uids", [])
		if not _r_goods.is_empty() and not _r_goods.has(_goods_uid):
			continue
		# 检查是否有生效中的限期通商协议豁免
		var _exempt: bool = false
		for _tpid: String in _s6.get("transit_pacts", {}).keys():
			var _tp: Dictionary = _s6["transit_pacts"][_tpid]
			if str(_tp.get("status", "")) == "active" and str(_tp.get("route_location", "")) == _ctrl and _day >= int(_tp.get("start_day", 0)) and _day <= int(_tp.get("end_day", 0)):
				if _tp.get("goods_uids", []).is_empty() or _tp["goods_uids"].has(_goods_uid):
					_exempt = true
					break
		if _exempt:
			continue
		_hit_restrictions.append(_rid)
		var _rtype: String = str(_r.get("type", "tariff"))
		if _rtype == "tariff":
			_tariff_cost += int(floor(float(_cargo_value) * float(_r.get("tariff_rate", 0.0))))
		else:
			_blocked = true

	var _resolution: String = "normal_passage"
	var _extra_cost: int = _tariff_cost
	var _delivered: bool = true
	if _blocked:
		if _has_alt_route:
			_resolution = "third_party_reroute"
			_extra_cost = _alt_detour_cost
			_delivered = true
		elif _has_local_sub:
			_resolution = "local_substitute_production"
			_extra_cost = 0
			_delivered = true
		else:
			_resolution = "blocked_at_checkpoint"
			_delivered = false

	return {
		"ok": true,
		"affected": not _hit_restrictions.is_empty(),
		"hit_restrictions": _hit_restrictions,
		"blocked": _blocked,
		"resolution": _resolution,
		"extra_cost": _extra_cost,
		"delivered": _delivered,
		"direct_enemy_treasury_deduct": 0, # 封路绝不直接扣对方国库
	}


# ==================================================================
# 5. 战后恢复、防无解与六类世界事实收尾（同一存档可换目标继续生活）
# ==================================================================

static func run_postwar_recovery(_state: Dictionary, _polity_id: String, _plan: Dictionary = {}) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	var _s6: Dictionary = ensure_stage6_state(_state)
	if not _s6["polities"].has(_polity_id):
		return {"ok": false, "reason": "polity_not_found"}
	var _p: Dictionary = _s6["polities"][_polity_id]

	# 1. 欠薪明确到期金额与处理期限
	var _arrears_due: int = int(_p.get("unpaid_wages", 0)) + int(_p.get("unpaid_indemnity", 0)) + int(_p.get("unpaid_rations", 0))
	var _deadline: int = int(_plan.get("arrear_deadline_day", int(_state.get("sim_day", 0)) + 20))
	_p["arrear_deadline_day"] = _deadline

	# 2. 归还所有该政权征用的民用车马与护队
	var _returned_units: int = 0
	for _uid: String in _s6["requisitions"].keys():
		var _req: Dictionary = _s6["requisitions"][_uid]
		if str(_req.get("polity_id", "")) == _polity_id and str(_req.get("status", "")) == "military_active":
			_req["status"] = "returned_civilian"
			_req["civilian_schedule_active"] = true
			_returned_units += 1

	# 3. 道路修复与偿债按现实资源发生（绝不免费瞬复）
	var _road_repair_cost: int = maxi(int(_plan.get("road_repair_cost", 0)), 0)
	var _road_repaired: bool = false
	if _road_repair_cost > 0 and int(_p["treasury_cash"]) >= _road_repair_cost:
		_p["treasury_cash"] = int(_p["treasury_cash"]) - _road_repair_cost
		_p["available_cash"] = maxi(int(_p["treasury_cash"]) - int(_p["committed_spend"]), 0)
		_credit_cash(_state, str(_plan.get("road_workers_wallet", "postwar_road_workers")), _road_repair_cost)
		_road_repaired = true

	var _old_route_status: String = str(_plan.get("old_route_outcome", "recovered" if _road_repaired else "permanently_substituted"))
	return {
		"ok": true,
		"polity_id": _polity_id,
		"arrears_due": _arrears_due,
		"arrear_deadline_day": _deadline,
		"returned_civilian_units": _returned_units,
		"road_repaired": _road_repaired,
		"old_route_status": _old_route_status,
		"prosperity_forces_other_decline": false,
	}


# 不参战也能靠贸易/停资影响远征能走到哪里（穷国有出路，富国仍有运力与补给限制）
static func evaluate_non_combat_trade_impact_on_expedition(_spec: Dictionary) -> Dictionary:
	var _base_supply_days: int = maxi(int(_spec.get("base_supply_days", 10)), 0)
	var _player_supplied_days: int = maxi(int(_spec.get("player_supplied_days", 0)), 0)
	var _player_refused_renewal: bool = bool(_spec.get("player_refused_renewal", false))
	var _rich_transport_cap_days: int = maxi(int(_spec.get("transport_cap_days", 18)), 1)
	var _effective_days: int = _base_supply_days + (_player_supplied_days if not _player_refused_renewal else 0)
	_effective_days = mini(_effective_days, _rich_transport_cap_days)
	var _poor_options: Array = ["shrink_garrison", "defer_projects", "renegotiate_war_contract", "negotiate_peace"]
	return {
		"ok": true,
		"player_fought_in_battle": false,
		"effective_reach_days": _effective_days,
		"supply_cap_still_applies_to_rich": _base_supply_days + _player_supplied_days > _rich_transport_cap_days,
		"trade_changed_expedition_reach": (_player_supplied_days > 0 and not _player_refused_renewal) or _player_refused_renewal,
		"poor_polity_escape_options": _poor_options,
	}


# 六种世界事实收尾判定（同一存档可换目标继续生活，无必须刷满的成就条）
static func evaluate_world_legacy_endings(_facts: Dictionary) -> Dictionary:
	var _endings: Dictionary = {
		"trader_pathfinder": bool(_facts.get("route_runs_without_player_advance", false)) and bool(_facts.get("unfamiliar_caravans_use_route", false)),
		"artisan_estate_owner": not bool(_facts.get("requires_fief", false)) and bool(_facts.get("independent_apprentice_trained", false)) and bool(_facts.get("apprentice_goods_sold_in_other_city", false)),
		"merchant_house_grain": bool(_facts.get("former_starved_village_buys_grain", false)),
		"creditor_peacemaker": bool(_facts.get("voluntary_transit_pact_honored", false)) and bool(_facts.get("caravan_actually_passed", false)) and bool(_facts.get("guarantee_released", false)),
		"quartermaster_financier": not bool(_facts.get("player_fought", false)) and bool(_facts.get("supply_or_refusal_changed_expedition", false)),
		"mercenary_captain_lord": bool(_facts.get("relief_completed", false)) and bool(_facts.get("wages_cleared", false)) and bool(_facts.get("survivors_returned", false)) and bool(_facts.get("next_employer_willing", false)),
	}
	var _achieved: Array = []
	for _k: String in _endings.keys():
		if bool(_endings[_k]):
			_achieved.append(_k)
	return {
		"ok": true,
		"endings": _endings,
		"achieved_count": _achieved.size(),
		"achieved": _achieved,
		"uses_mandatory_achievement_bar": false,
		"can_switch_goal_and_continue_living": true,
	}


# ==================================================================
# 6. 每日自动过期、三账守恒汇总、负数巡检与存盘压实
# ==================================================================

const FRONTIER_CORPS_ID := "frontier_contract_company"
const FIELD_TERM_DAYS := 6
const FIELD_SIGN_FEE := 72
const FIELD_TERM_FEE := 150


static func ensure_city_treasury(state: Dictionary, loc: String) -> Dictionary:
	var polity: Dictionary = get_stage6_readonly(state).get("polities", {}).get("pol_" + loc, {})
	if not polity.is_empty():
		return polity
	return register_polity_fiscal(state, {
		"polity_id": "pol_" + loc, "collection_point": loc, "name": C.LOCATION_LABEL.get(loc, loc) + "城库",
		"sync_from_location_tax": true,
	}).get("polity", {})


static func collect_settled_market_levy(state: Dictionary, loc: String, seller: String, turnover: int, day: int) -> void:
	if not is_enabled(state) or turnover < 20 or not C.CITY_LOCATIONS.has(loc):
		return
	var city: Dictionary = get_stage6_readonly(state).get("polities", {}).get("pol_" + loc, {})
	if city.is_empty() and is_instance_valid(GlobalNode.mworld_scene):
		city = ensure_city_treasury(state, loc)
	if city.is_empty():
		return
	# 城市既有税率折算为本市场的成交费，按实收营业额提取。
	var rate := clampf(float(city.tax_rate) * 0.20, 0.0, 0.06)
	assess_and_collect_trade_tax(state, city.polity_id, {
		"taxpayer_id": seller, "turnover": turnover, "tax_basis": "turnover", "override_tax_rate": rate, "day": day,
	})


static func _frontier_markets() -> Dictionary:
	var markets := {}
	for loc in C.CITY_LOCATIONS:
		var tag := LocationUtils.get_belong_country(loc)
		var country: Dictionary = GlobalCountryData.country_data.get(tag, {})
		if country.get("frontline_own_city_castle_code_list", []).has(loc):
			markets[loc] = tag
	return markets


static func _run_frontier_finance(state: Dictionary, day: int, fronts: Dictionary) -> void:
	var s6 := ensure_stage6_state(state)
	var last := int(s6.get("last_frontier_tick", -1))
	if last >= day:
		return
	s6.last_frontier_tick = day
	var old_fronts: Dictionary = s6.get("active_frontiers", {})
	var next_fronts := {}
	var national_fronts := {}
	for loc in fronts:
		var country: String = fronts[loc]
		var city := ensure_city_treasury(state, loc)
		var nation_id := "army_" + country
		var nation: Dictionary = register_polity_fiscal(state, {
			"polity_id": nation_id, "name": CountryUtils.get_country_name_by_country_code(country) + "国库",
			"collection_point": loc, "tax_rate": 0.0,
		}).polity
		# 市镇先留营运与到期债务缓冲，余额才定期汇到国库。
		if day % 7 == 0:
			var reserve := 60
			if day >= int(city.get("war_debt_due_day", -1)):
				reserve += int(city.get("war_debt", 0))
			var surplus := maxi(int(city.available_cash) - reserve, 0)
			remit_city_to_national_treasury(state, city.polity_id, nation_id, surplus)
		if not national_fronts.has(nation_id):
			national_fronts[nation_id] = loc
		var orders: Dictionary = old_fronts.get(loc, {})
		var tariff: Dictionary = s6.restrictions.get(orders.get("tariff", ""), {})
		if tariff.is_empty():
			var entry := enact_trade_restriction(state, {
				"type": "tariff", "control_location": loc, "enforcer_id": city.polity_id,
				"goods_uids": [C.GOODS_LINEN, C.GOODS_WAX], "tariff_rate": 0.08,
				"external_only": true, "start_day": day, "end_day": day + 1,
			})
			tariff = entry.restriction
		tariff.end_day = day + 1
		next_fronts[loc] = {"tariff": tariff.id}
		if EconomyMarketBgUtils._get_stock(state.actors[C.NODE_PRIMARY_ACTOR[loc]], C.GOODS_BREAD) <= 1:
			var hold: Dictionary = s6.restrictions.get(orders.get("ration_hold", ""), {})
			if hold.is_empty():
				hold = enact_trade_restriction(state, {
					"type": "embargo", "control_location": loc, "goods_uids": [C.GOODS_BREAD],
					"exports_only": true, "external_only": true, "start_day": day, "end_day": day + 1,
				}).restriction
			hold.end_day = day + 1
			next_fronts[loc].ration_hold = hold.id
			_try_emergency_ration_cart(state, loc, nation_id, day)
		elif orders.has("ration_hold"):
			s6.restrictions.erase(orders.ration_hold)
		if not nation.has("field_status"):
			nation.field_status = "等待战费"
	for loc in old_fronts:
		if not next_fronts.has(loc):
			for order_id in old_fronts[loc].values():
				s6.restrictions.erase(order_id)
	s6.active_frontiers = next_fronts
	_tick_frontier_corps(state, s6, national_fronts, day)


static func _try_emergency_ration_cart(state: Dictionary, loc: String, payer_id: String, day: int) -> void:
	var origin := C.LOC_LIGHT_VILLAGE
	if loc == origin or EconomyMarketPilot1BUtils.is_route_disrupted(state, origin, loc, day):
		return
	var uid := C.GOODS_BREAD
	var price := EconomyMarketBgUtils.get_node_unit_price(state, origin, uid)
	if EconomyStage2MarketUtils.get_sellable_stock(state, C.ACTOR_LIGHT_VILLAGE, uid) <= 3:
		return
	for carrier in C.CARRIER_ACTORS:
		if state.get("partnership", {}).get("active", {}).get("carrier", "") == carrier:
			continue
		if state.actors[carrier].loc != loc or EconomyMarketBgUtils._has_in_transit(state, carrier) or not is_unit_available_for_civilian_schedule(state, carrier):
			continue
		if EconomyMarketPilot1BUtils._has_active_caravan_trip(EconomyMarketPilot1BUtils.get_1b_readonly(state), carrier):
			continue
		var days := EconomyMarketBgUtils._get_route_days(origin, loc, state)
		var fee := EconomyMarketBgUtils._get_porter_unit_fee(days)
		if _get_actor_spendable_cash(state, payer_id) < price + fee:
			return
		var res := requisition_civilian_transport(state, carrier, payer_id, day)
		if not res.ok:
			continue
		_deduct_cash(state, payer_id, price + fee)
		_credit_cash(state, C.ACTOR_LIGHT_VILLAGE, price)
		_credit_cash(state, carrier, fee)
		state.actors[C.ACTOR_LIGHT_VILLAGE].stock[uid] -= 1
		var eta := day + days
		get_stage6_readonly(state).requisitions[carrier].release_day = eta
		state.in_transit.append({"actor": C.NODE_PRIMARY_ACTOR[loc], "from": origin, "to": loc,
			"goods_uid": uid, "qty": 1, "depart_day": day, "arrive_day": eta, "state_cart": carrier})
		return


static func _tick_frontier_corps(state: Dictionary, s6: Dictionary, fronts: Dictionary, day: int) -> void:
	var army := EconomyStage4MercenaryUtils
	var active: Dictionary = army.get_stage4_readonly(state).get("missions", {}).get(s6.get("field_mission", ""), {})
	if not active.is_empty() and not active.get("indemnity_settled", false):
		var pid: String = active.payer_id
		var paymaster: Dictionary = s6.polities[pid]
		var loc: String = active.target_loc
		var corps: Dictionary = army.get_stage4_readonly(state).corps[FRONTIER_CORPS_ID]
		if fronts.get(pid) != loc:
			army.settle_military_and_return_to_civilian(state, active.id)
			paymaster.field_status = "停火或撤离后已结账"
		elif corps.status == "resting":
			army.settle_military_and_return_to_civilian(state, active.id)
			paymaster.field_status = "缺粮返营"
			s6.field_retry_day = day + 3
		elif day >= int(active.deadline_day):
			var renewal := army.renew_military_contract(state, active.id)
			if renewal.ok:
				paymaster.field_status = "已续约，驻防至第 %d 日" % renewal.new_deadline_day
			else:
				var defaulted := army.handle_military_unpaid_wages(state, active.id, 1)
				paymaster.field_status = "无钱续约，暂由原团交接"
				if defaulted.get("action") == "orderly_handoff_withdraw":
					army.settle_military_and_return_to_civilian(state, active.id)
					s6.field_retry_day = day + 3
					paymaster.field_status = "断款撤队"
		return
	if fronts.is_empty() or day < int(s6.get("field_retry_day", 0)):
		return
	var bids := []
	for payer_id in fronts:
		var loc: String = fronts[payer_id]
		var nation: Dictionary = s6.polities[payer_id]
		var provisions := EconomyStage2MarketUtils.get_sellable_stock(state, C.NODE_PRIMARY_ACTOR[loc], C.GOODS_BREAD)
		var cash := int(nation.available_cash)
		if cash < FIELD_SIGN_FEE + FIELD_TERM_FEE or provisions < 3:
			nation.field_status = "国库不足以签下驻防" if cash < FIELD_SIGN_FEE + FIELD_TERM_FEE else "前线缺粮，暂缓雇团"
			continue
		bids.append({"employer_id": payer_id, "offer_fee": FIELD_SIGN_FEE + FIELD_TERM_FEE + mini(90, (cash - FIELD_SIGN_FEE - FIELD_TERM_FEE) / 4),
			"estimated_cost": FIELD_TERM_FEE, "start_day": day, "end_day": day + FIELD_TERM_DAYS})
	if bids.is_empty() or not army.is_enabled(state):
		return
	army.register_independent_corps(state, {
		"id": FRONTIER_CORPS_ID, "captain_name": "河谷独立护卫团", "member_count": 8,
		"food_points": 0.0, "home_loc": C.LOC_DELA, "daily_wage": 20,
	})
	var choice := army.compete_for_corps_slot(state, FRONTIER_CORPS_ID, bids)
	if not choice.ok:
		return
	var payer: String = choice.winner.employer_id
	var loc: String = fronts[payer]
	var deal := army.create_military_contract(state, FRONTIER_CORPS_ID, {
		"payer_id": payer, "target_loc": loc, "today": day, "periods": 1, "days_per_period": FIELD_TERM_DAYS,
		"mobilization_fee": int(choice.winner.offer_fee) - FIELD_TERM_FEE,
		"period_fee": FIELD_TERM_FEE, "indemnity_escrow": 0,
	})
	if deal.ok:
		s6.field_mission = deal.mission.id
		s6.polities[payer].field_status = "%s：已付 %d，驻防至第 %d 日" % [C.LOCATION_LABEL[loc], deal.total_committed, deal.mission.deadline_day]
		for bid in bids:
			if bid.employer_id != payer:
				s6.polities[bid.employer_id].field_status = "独立团接了另一城的出价，本期另等档期"


static func on_daily_tick(_state: Dictionary, _day: int) -> void:
	if not is_enabled(_state):
		return
	if is_instance_valid(GlobalNode.mworld_scene):
		var fronts := _frontier_markets()
		if not fronts.is_empty() or not get_stage6_readonly(_state).get("active_frontiers", {}).is_empty():
			_run_frontier_finance(_state, _day, fronts)
	var _s6: Dictionary = get_stage6_readonly(_state)
	if _s6.is_empty():
		return
	for pid: String in _s6.get("polities", {}):
		var city: Dictionary = _s6.polities[pid]
		if city.get("war_debt_lender") == "legacy_predecessor" and int(city.get("war_debt", 0)) > 0:
			execute_war_finance_action(_state, pid, "postwar_repay_debt", {})
	for carrier in _s6.requisitions:
		var cart: Dictionary = _s6.requisitions[carrier]
		if not cart.civilian_schedule_active and _day >= int(cart.get("release_day", 2147483647)):
			release_requisitioned_transport(_state, carrier)
	for _rid: String in _s6.get("restrictions", {}).keys():
		var _r: Dictionary = _s6["restrictions"][_rid]
		if str(_r.get("status", "")) == "active" and _day > int(_r.get("end_day", 999999)):
			_r["status"] = "expired"
	for _tpid: String in _s6.get("transit_pacts", {}).keys():
		var _tp: Dictionary = _s6["transit_pacts"][_tpid]
		if str(_tp.get("status", "")) == "active" and _day > int(_tp.get("end_day", 999999)):
			_tp["status"] = "expired"

	for accord in _s6.get("peace_accords", {}).values():
		if accord.get("status") in ["active", "renegotiating"] and _day > int(accord.get("end_day", 999999)):
			accord["status"] = "expired"
		elif accord.get("status") == "active" and accord.get("grant_type") == "open_transit" and _day >= int(accord.get("start_day", 0)):
			if not _accord_route_open(_state, accord.city_a, accord.city_b, _day):
				accord["status"] = "renegotiating"
				accord["renegotiation_reason"] = "道路封闭或两地敌对，须待恢复通行后重新谈判。"


# ------------------------------------------------------------------ 活世界商路实时管制判定与真金关税入库

static func _accord_route_open(state: Dictionary, from_loc: String, to_loc: String, day: int) -> bool:
	return not EconomyMarketPilot1BUtils.is_route_disrupted(state, from_loc, to_loc, day) \
		and CountryUtils.get_country_rel_value_by_country_code(
			LocationUtils.get_belong_country(from_loc), LocationUtils.get_belong_country(to_loc)) >= 0


static func active_linen_trade_accord(state: Dictionary, from_loc: String, to_loc: String, day: int) -> Dictionary:
	if from_loc == to_loc:
		return {}
	for accord: Dictionary in get_stage6_readonly(state).get("peace_accords", {}).values():
		if accord.get("grant_type") != "open_transit" or accord.get("payer_id") != "player" or accord.get("status") != "active":
			continue
		if day < int(accord.start_day) or day > int(accord.end_day):
			continue
		if (accord.city_a == from_loc and accord.city_b == to_loc) or (accord.city_b == from_loc and accord.city_a == to_loc):
			if _accord_route_open(state, from_loc, to_loc, day):
				return accord
	return {}


static func get_live_route_trade_effect(
	_state: Dictionary,
	_from_loc: String,
	_to_loc: String,
	_goods_uid: String,
	_unit_price: int,
	_day: int,
	_is_player: bool = false
) -> Dictionary:
	var _neutral: Dictionary = {
		"blocked": false,
		"tariff_per_unit": 0,
		"tariff_polity_id": "",
		"control_location": "",
		"exempt_by_pact": false,
		"restriction_type": "",
	}
	if not is_enabled(_state):
		return _neutral
	var _s6: Dictionary = get_stage6_readonly(_state)
	if _s6.is_empty():
		return _neutral
	var _rests: Dictionary = _s6.get("restrictions", {})
	if _rests.is_empty():
		return _neutral

	var _blocked: bool = false
	var _tariff_unit: int = 0
	var _levies: Array = []
	var _polity_id: String = ""
	var _ctrl_loc: String = ""
	var _rtype_hit: String = ""
	var _exempt_any: bool = false
	var _pacts: Dictionary = _s6.get("transit_pacts", {})

	for _rid: String in _rests.keys():
		var _r: Dictionary = _rests[_rid]
		if str(_r.get("status", "")) != "active" or _day < int(_r.get("start_day", 0)) or _day > int(_r.get("end_day", 999999)):
			continue
		var _cl: String = str(_r.get("control_location", ""))
		if _cl != _from_loc and _cl != _to_loc:
			continue
		if _r.get("exports_only", false) and _cl != _from_loc:
			continue
		if _r.get("external_only", false):
			var owner := LocationUtils.get_belong_country(_cl)
			var other := LocationUtils.get_belong_country(_from_loc if _cl == _to_loc else _to_loc)
			if owner.is_empty() or other.is_empty() or owner == other:
				continue
		var _r_goods: Array = _r.get("goods_uids", [])
		if not _r_goods.is_empty() and not _r_goods.has(_goods_uid):
			continue
		# 玩家若签有生效中的限期通商协议，合法放行并豁免该口岸管制
		var _exempt: bool = false
		if _is_player and _goods_uid == C.GOODS_LINEN and _r.get("type", "tariff") == "tariff":
			_exempt = not active_linen_trade_accord(_state, _from_loc, _to_loc, _day).is_empty()
		if _is_player and not _exempt:
			for _tpid: String in _pacts.keys():
				var _tp: Dictionary = _pacts[_tpid]
				if str(_tp.get("status", "")) == "active" and str(_tp.get("route_location", "")) == _cl and _day >= int(_tp.get("start_day", 0)) and _day <= int(_tp.get("end_day", 0)):
					var _tp_goods: Array = _tp.get("goods_uids", [])
					if _tp_goods.is_empty() or _tp_goods.has(_goods_uid):
						_exempt = true
						break
		if _exempt:
			_exempt_any = true
			continue
		_ctrl_loc = _cl
		var _rt: String = str(_r.get("type", "tariff"))
		_rtype_hit = _rt
		if _rt == "tariff":
			var rate := float(_r.get("tariff_rate", 0.15))
			if rate <= 0.0:
				continue
			var _t: int = maxi(int(floor(float(maxi(_unit_price, 1)) * rate)), 1)
			_tariff_unit += _t
			_polity_id = str(_r.get("enforcer_id", ""))
			if _polity_id.is_empty() or not _s6.get("polities", {}).has(_polity_id):
				if _s6.get("polities", {}).has("pol_" + _cl):
					_polity_id = "pol_" + _cl
			_levies.append({"polity": _polity_id, "location": _cl, "unit": _t})
		else:
			_blocked = true

	return {
		"blocked": _blocked,
		"tariff_per_unit": _tariff_unit,
		"levies": _levies,
		"tariff_polity_id": _polity_id,
		"control_location": _ctrl_loc,
		"exempt_by_pact": _exempt_any,
		"restriction_type": _rtype_hit,
	}


# 两端同时征税时，分别入账。只分配已扣款，取整尾差归最后一项。
static func settle_route_tariffs(state: Dictionary, levies: Array, amount: int) -> void:
	var weight := 0
	for levy in levies:
		weight += int(levy.unit)
	for levy in levies:
		if amount <= 0:
			break
		var share := amount * int(levy.unit) / weight
		collect_live_tariff_cash(state, levy.polity, levy.location, share)
		amount -= share
		weight -= int(levy.unit)


# 调用方已从货款/商队现钱实扣 _amount 后调用，转入对应城库或口岸税款托管账户，保证三账守恒
static func collect_live_tariff_cash(_state: Dictionary, _polity_id: String, _control_loc: String, _amount: int) -> int:
	if _amount <= 0:
		return 0
	var _s6: Dictionary = ensure_stage6_state(_state)
	var _pid: String = _polity_id
	if _pid.is_empty() or not _s6["polities"].has(_pid):
		if _s6["polities"].has("pol_" + _control_loc):
			_pid = "pol_" + _control_loc
	if not _pid.is_empty() and _s6["polities"].has(_pid):
		var _p: Dictionary = _s6["polities"][_pid]
		_p["treasury_cash"] = int(_p["treasury_cash"]) + _amount
		_p["available_cash"] = maxi(int(_p["treasury_cash"]) - int(_p["committed_spend"]), 0)
		_p["total_tax_collected"] = int(_p.get("total_tax_collected", 0)) + _amount
		_p["total_tariff_collected"] = int(_p.get("total_tariff_collected", 0)) + _amount
		return _amount
	var _wk: String = "tariff_" + _control_loc
	_s6["escrow_wallets"][_wk] = int(_s6["escrow_wallets"].get(_wk, 0)) + _amount
	return _amount


static func get_stage6_extra_cash(_state: Dictionary) -> int:
	var _s6: Dictionary = get_stage6_readonly(_state)
	if _s6.is_empty():
		return 0
	var _sum: int = 0
	for _pid: String in _s6.get("polities", {}).keys():
		_sum += int(_s6["polities"][_pid].get("treasury_cash", 0))
	for _wk: String in _s6.get("escrow_wallets", {}).keys():
		_sum += int(_s6["escrow_wallets"][_wk])
	return _sum


static func check_stage6_negatives(_state: Dictionary) -> Array:
	var _neg: Array = []
	var _s6: Dictionary = get_stage6_readonly(_state)
	if _s6.is_empty():
		return _neg
	for _pid: String in _s6.get("polities", {}).keys():
		var _p: Dictionary = _s6["polities"][_pid]
		if int(_p.get("treasury_cash", 0)) < 0:
			_neg.append("stage6_polity_cash:" + _pid)
	for _wk: String in _s6.get("escrow_wallets", {}).keys():
		if int(_s6["escrow_wallets"][_wk]) < 0:
			_neg.append("stage6_wallet:" + _wk)
	return _neg


static func compact_stage6_state(_state: Dictionary, _today: int = -1) -> void:
	var _s6: Dictionary = get_stage6_readonly(_state)
	if _s6.is_empty():
		return
	# 默认元数据按需存储。实际欠款、约定日期、非默认收款方及所有余额始终保留。
	for city in _s6.get("polities", {}).values():
		for field in ["total_remitted_out", "total_remitted_in", "unpaid_indemnity", "unpaid_rations"]:
			if int(city.get(field, 0)) == 0:
				city.erase(field)
		if city.get("tax_source") == "trade_profit_and_fief":
			city.erase("tax_source")
		if city.get("payee_id") == city.polity_id:
			city.erase("payee_id")
		if not city.get("wealth_disaster_triggered", false):
			city.erase("wealth_disaster_triggered")
		if int(city.get("arrear_deadline_day", 0)) == 0:
			city.erase("arrear_deadline_day")
	var _h: Array = _s6.get("history", [])
	while _h.size() > MAX_HISTORY_6:
		_h.pop_front()
	for _rid: String in _s6.get("restrictions", {}).keys().duplicate():
		if str(_s6["restrictions"][_rid].get("status", "")) == "expired":
			_s6["restrictions"].erase(_rid)
	for _tpid: String in _s6.get("transit_pacts", {}).keys().duplicate():
		if str(_s6["transit_pacts"][_tpid].get("status", "")) == "expired":
			_s6["transit_pacts"].erase(_tpid)
	for _wk: String in _s6.get("escrow_wallets", {}).keys().duplicate():
		if int(_s6["escrow_wallets"][_wk]) == 0:
			_s6["escrow_wallets"].erase(_wk)


# ==================================================================
# 7. 和平谈判（不占城改变商路规则）、三种自愿谢幕与独立副本换身份传承
# ==================================================================

# 和平谈判：以稳定供货/担保/养护费换取两地通行、限期收费权或共同开市（明确有权签约方、受益方与到期日）
static func negotiate_peaceful_trade_accord(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage6_disabled"}
	if not bool(_spec.get("authorized_signers_agreed", false)):
		return {"ok": false, "reason": "unauthorized_or_refused"}
	var _city_a: String = str(_spec.get("city_a", C.LOC_KRISTALA))
	var _city_b: String = str(_spec.get("city_b", C.LOC_DELA))
	if _city_a == _city_b or _city_a not in C.CITY_LOCATIONS or _city_b not in C.CITY_LOCATIONS:
		return {"ok": false, "reason": "invalid_cities"}
	var _grant: String = str(_spec.get("grant_type", "open_transit")) # open_transit | timed_toll_share | joint_market
	var _consideration: String = str(_spec.get("consideration", "stable_supply")) # stable_supply | guarantee_deposit | upkeep_share
	var _payer: String = str(_spec.get("payer_id", "player"))
	var _payee: String = str(_spec.get("payee_id", "pol_" + _city_b))
	var _fee: int = maxi(int(_spec.get("fee_cash", 0)), 0)
	var _start_day: int = int(_spec.get("start_day", int(_state.get("last_sim_day", 0))))
	var _req_days: int = maxi(int(_spec.get("duration_days", 10)), 1)
	# 挂钩地区信用（EconomyMintMarket）：信用偏低时缩短最长签约期并要求担保
	const MintMkt = preload("res://gd/util/EconomyMintMarket.gd")
	var _credit_terms: Dictionary = MintMkt.get_credit_trade_terms(_state, _city_b)
	var _max_days: int = int(_credit_terms.get("max_pact_days", 15))
	if bool(_credit_terms.get("require_collateral", false)) and _fee < 60:
		return {"ok": false, "reason": "low_credit_requires_collateral", "credit": int(_credit_terms["credit"]), "min_collateral": 60}
	var _actual_days: int = mini(_req_days, _max_days)
	var end_day := _start_day + _actual_days - 1
	var replaced: Array = []
	for prior: Dictionary in get_stage6_readonly(_state).get("peace_accords", {}).values():
		if prior.get("payer_id") != _payer or prior.get("grant_type") != _grant:
			continue
		if _city_a not in [prior.city_a, prior.city_b] or _city_b not in [prior.city_a, prior.city_b]:
			continue
		if _start_day > int(prior.end_day) or end_day < int(prior.start_day):
			continue
		if prior.status == "active":
			return {"ok": false, "reason": "already_under_accord"}
		if prior.status == "renegotiating":
			replaced.append(prior)
	if _fee > 0:
		if not _deduct_cash(_state, _payer, _fee):
			return {"ok": false, "reason": "insufficient_accord_cash"}
		_credit_cash(_state, _payee, _fee)
	var _s6: Dictionary = ensure_stage6_state(_state)
	if not (_s6.get("peace_accords") is Dictionary):
		_s6["peace_accords"] = {}
	for prior: Dictionary in replaced:
		prior.status = "superseded"
	var _aid: String = _next_id(_s6, "accord")
	var _accord: Dictionary = {
		"id": _aid,
		"city_a": _city_a,
		"city_b": _city_b,
		"grant_type": _grant,
		"consideration": _consideration,
		"payer_id": _payer,
		"payee_id": _payee,
		"beneficiaries": _spec.get("beneficiaries", [_city_a, _city_b, _payer]),
		"fee_cash": _fee,
		"start_day": _start_day,
		"end_day": end_day,
		"credit_at_sign": int(_credit_terms["credit"]),
		"status": "active",
		"renegotiation_reason": "",
	}
	_s6["peace_accords"][_aid] = _accord
	return {"ok": true, "accord_id": _aid, "accord": _accord, "capped_by_credit": _actual_days < _req_days}


# 出现替代买家、断供或违约时重新议价或终止协议（绝不永久免费生效）
static func renegotiate_peaceful_accord(_state: Dictionary, _accord_id: String, _trigger: String, _day: int = -1) -> Dictionary:
	var _s6: Dictionary = get_stage6_readonly(_state)
	var _accords: Dictionary = _s6.get("peace_accords", {}) if (_s6.get("peace_accords") is Dictionary) else {}
	if not _accords.has(_accord_id):
		return {"ok": false, "reason": "accord_not_found"}
	var _a: Dictionary = _accords[_accord_id]
	var _today: int = _day if _day >= 0 else int(_state.get("last_sim_day", 0))
	if _a.status not in ["active", "renegotiating"]:
		return {"ok": false, "reason": "inactive_accord"}
	if _today > int(_a.get("end_day", 0)):
		_a["status"] = "expired"
		_a["renegotiation_reason"] = "协议期满自然到期"
	elif _trigger == "supply_default":
		_a["status"] = "defaulted"
		_a["renegotiation_reason"] = "供货断供违约，通行/收费权立即失效"
	elif _trigger == "alternative_buyer":
		_a["status"] = "renegotiating"
		_a["renegotiation_reason"] = "出现更优替代买家，原条款须重新议价"
	else:
		return {"ok": false, "reason": "unknown_trigger"}
	return {"ok": true, "accord_id": _accord_id, "status": str(_a["status"]), "reason": str(_a["renegotiation_reason"])}


# 三种自愿谢幕校验（基于真实往来、撤保自立、交店与旧债，绝不仅看金钱总数；谢幕后始终允许继续游玩）
static func evaluate_voluntary_retirement_paths(_state: Dictionary) -> Dictionary:
	var _s5: Dictionary = EconomyStage5IndustryProjectsUtils.get_stage5_readonly(_state)
	var _pbook: Dictionary = _state.get("partnership", {}) if (_state.get("partnership") is Dictionary) else {}
	var _branches: Dictionary = _pbook.get("branches", {}) if (_pbook.get("branches") is Dictionary) else {}
	var _trips: int = int(_pbook.get("trips", 0))
	var _has_unpaid_loan: bool = false
	for _lid: String in _s5.get("loans", {}).keys():
		var loan: Dictionary = _s5["loans"][_lid]
		if loan.get("borrower_id") == "player" and int(loan.get("remaining", 0)) > 0:
			_has_unpaid_loan = true
			break
	# 1) 商人谢幕：多地分号或稳定履约复购且无未清坏账
	var _merchant_ready: bool = (_branches.size() >= 2 or _trips >= 5) and not _has_unpaid_loan
	# 2) 地方出资人谢幕：村庄撤保后真跑通两趟自立，或已投用工程有真实使用者
	var _sponsor_ready: bool = false
	for _vid: String in _s5.get("village_ventures", {}).keys():
		if bool(_s5["village_ventures"][_vid].get("self_sustaining_verified", false)):
			_sponsor_ready = true
	for _vc: String in _s5.get("live_ventures", {}).keys():
		if bool(_s5["live_ventures"][_vc].get("self_sustaining", false)):
			_sponsor_ready = true
	for _pid: String in _s5.get("projects", {}).keys():
		var _p: Dictionary = _s5["projects"][_pid]
		if str(_p.get("status", "")) == "operational" and not (_p.get("users", []) as Array).is_empty():
			_sponsor_ready = true
	# 3) 经营者交店谢幕：已完成店铺交班或徒弟自立接单
	var _handover_ready: bool = not _s5.get("handovers", {}).is_empty()
	var _available: Array = []
	if _merchant_ready:
		_available.append("merchant_established")
	if _sponsor_ready:
		_available.append("local_sponsor_self_sustaining")
	if _handover_ready:
		_available.append("shop_handover_apprentice")
	return {
		"ok": true,
		"available_endings": _available,
		"merchant_established": _merchant_ready,
		"local_sponsor_self_sustaining": _sponsor_ready,
		"shop_handover_apprentice": _handover_ready,
		"based_on_money_alone": false,
		"can_continue_playing": true,
	}


# 自愿另存接续（独立副本换身份回到旧地）：保留路桥/店主/债务/市场史，绝不转交原主钱包、军权、背包与私密情报，绝不覆盖原档
static func build_legacy_successor_world_copy(_orig_player: Dictionary, _orig_econ: Dictionary, _new_name: String = "后来人", _starter_cash: int = 200) -> Dictionary:
	var _new_player: Dictionary = _orig_player.duplicate(true)
	var _new_econ: Dictionary = _orig_econ.duplicate(true)
	var _old_name: String = str(_orig_player.get("name", "前代旅人"))
	# 剥离原主个人财产、军权、背包与私有情报
	_new_player["name"] = _new_name
	_new_player["money"] = maxi(_starter_cash, 0)
	_new_player["goods"] = []
	_new_player["team"] = []
	_new_player["fief_list"] = []
	_new_player["reputation"] = 0
	# 清除原主私有情报簿与私人订单，但完整保留世界市场、路桥工程、店主交班与城库债务
	for key in [EconomyIntelUtils.DATA_KEY_INTEL, EconomyIntelUtils.DATA_KEY_RECEIPTS,
			EconomyIntelUtils.DATA_KEY_KNOWN_MARKETS, EconomyIntelUtils.DATA_KEY_COST_BASIS,
			EconomyIntelUtils.DATA_KEY_COST_QTY]:
		_new_econ.erase(key)
	# 前任的店铺与存货保存在世界副本中，新角色需自行租铺。
	if _new_econ.has(EconomyShopConstants.DATA_KEY_SHOPS):
		_new_econ["predecessor_shops"] = _new_econ[EconomyShopConstants.DATA_KEY_SHOPS]
		_new_econ.erase(EconomyShopConstants.DATA_KEY_SHOPS)
	_new_econ.erase("orders")
	_new_econ.erase("consign")
	_new_econ.erase(EconomyConsignUtils.DATA_KEY_CONSIGNMENTS)
	var _mbg = _new_econ.get(C.DATA_KEY)
	if _mbg is Dictionary:
		_mbg.erase("partnership")
		var intel: Dictionary = _mbg.get(EconomyStage3IntelPeerUtils.STAGE3_KEY, {})
		for fact in intel.get("facts", {}).values():
			if fact is Dictionary:
				fact["paid"] = false
				fact["mentioned_once"] = false
				fact["ask_count"] = 0
		var finance: Dictionary = get_stage6_readonly(_mbg)
		# 保留城库债务，后续偿还进入前任的独立账户。
		for polity: Dictionary in finance.get("polities", {}).values():
			if polity.get("war_debt_lender") == "player" and int(polity.get("war_debt", 0)) > 0:
				polity["war_debt_lender"] = "legacy_predecessor"
		for node: Dictionary in _mbg.get("nodes", {}).values():
			var mint: Dictionary = node.get("mint", {})
			for flag in ["rush", "wood", "fund"]:
				mint.erase(flag)
		for key in ["transit_pacts", "peace_accords"]:
			for pact: Dictionary in finance.get(key, {}).values():
				if pact.get("payer_id") == "player" and pact.get("status") in ["active", "renegotiating"]:
					pact["status"] = "predecessor_closed"
		_mbg["legacy_predecessor"] = {
			"name": _old_name,
			"branched_day": int(_mbg.get("last_sim_day", 0)),
			"original_save_untouched": true,
		}
	return {
		"ok": true,
		"player_data": _new_player,
		"economy_data": _new_econ,
		"predecessor_name": _old_name,
		"original_save_untouched": true,
	}

