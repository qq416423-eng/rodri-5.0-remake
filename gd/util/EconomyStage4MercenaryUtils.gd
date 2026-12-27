# 经营支柱 第四阶段：高价雇佣兵、实车护运与独立佣兵团
#
# 严格遵循《00B-第二至六阶段制作细则》第四阶段与《11-雇佣兵与商路护运》：
#   1. 高价佣兵新约（v2，与旧档 v1 合同按 contract_version 严格隔离）：
#      - 参照同星级、同用途常备兵基础身价与 20 天军饷只乘一次：
#        普通 3x/5x（雇佣护卫→赛娜步兵 144/5 → 432/25，4人60天=2,028）
#        专长 6x/8x（雇佣轻骑兵→罗奥轻骑兵 344/13 → 2,064/104）
#        极缺 20x/20x（雇佣重骑兵→赛娜风暴骑兵 842/33 → 16,840/660；须同时满足外部限期+替代队赶不到+真实争雇，玩家钱多/手动加急绝不抬价）
#      - 服役费按日计提、保留余数（以 1/20 期计）、每 20 天随军饷结算，已计提/实付/欠付分开；续约新价仅作用于新增区间，绝不改旧账
#      - 堵住低价买断绕过新约：永久转正先结清已发生欠费，总门槛至少覆盖同批新约签约费+首期服役费（已付签约费与首期实付可抵一次），保留经验与装备
#      - 同兵种常备与短雇以成员唯一 ID + 合同 ID 区分；同一人严禁同时存在于主队/酒馆/英雄分队/独立团
#   2. 主队带现有真实货车护运：
#      - 绑定真实物理货批/车队（shipment_id + team_uid），核验集合、同行（支持范围/约定会合点）、到达交接与按时交付
#      - 支持多货主各自从真实可花余额预留护费（如三户各预留 16 = 48：同行 8 + 按时交付 8），支持出发前协商绕路（48→36，多留的 12 立即解锁）
#      - 无战斗也能按时拿满 48；打赢却丢 1 匹拿 40 退 8；全误期拿 24 退 24；未集合取消拿 0 退 48
#      - 严禁只在终点出现、隔河路过、无关车队交货领钱；严禁为卖佣兵强刷伏击；严格幂等防重付
#   3. 独立佣兵团、档期争雇、富商代雇与战争军约：
#      - 独立团成员、驻地、口粮、工资、休整、档期共用状态；同一时段严格单档期互斥，多雇主争雇按确定性次序排定（读档不重抽）
#      - 改约/换防须征得原雇主同意；富商代雇严格分离出资人/受益方/指挥者，须受益方同意且同一时刻仅一方下令，出资不夺盟军所有权
#      - 军约封存伤亡抚恤金（核清前绝不可挪作续约）；欠饷严格三步：拒新约 → 宽限期守原阵地 → 按约交接撤离（绝不临阵切阵营）
#      - 失粮优先买粮/接济/返营，不因断粮直接连欠账与伤员一起静默删队；战后可平稳回流民用护运市场
#   4. 零热膨胀存储与守恒：
#      - 懒初始化嵌套在 market_bg["nodes"]["MWCity0003"]["stage4"]（不向顶层增键，零影响 EconLongRunTest < 100）
#      - 全部预留款、争议款、团金库、抚恤封存款纳入 get_stage4_extra_cash，三账严格守恒
class_name EconomyStage4MercenaryUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")
const P1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")

const STAGE4_KEY: String = "stage4"
const CONTRACT_VERSION_V2: int = 2
const PERIOD_DAYS: int = 20
const DEFAULT_PERIODS: int = 3
const ESCORT_SUPPORT_RANGE_PX: float = 260.0
const MAX_SETTLED_HISTORY: int = 12

# 三档倍率（只从同档同用途常备兵基准乘一次，绝不叠乘！）
const TIER_STANDARD: String = "standard"
const TIER_SPECIALIST: String = "specialist"
const TIER_EXTREME: String = "extreme"

const TIER_MULTIPLIERS: Dictionary = {
	TIER_STANDARD: {"sign": 3, "wage": 5, "label": "普通"},
	TIER_SPECIALIST: {"sign": 6, "wage": 8, "label": "专长"},
	TIER_EXTREME: {"sign": 20, "wage": 20, "label": "极缺"},
}

# 佣兵兵种 → 同星级同用途常备兵参照 + 默认档位
const MERC_TO_REGULAR_REF: Dictionary = {
	"wild_soldier_0010": {
		"ref_uid": "regular_soldier_0004", # 二星赛娜步兵（144 / 5）
		"default_tier": TIER_STANDARD,
		"role": "infantry",
		"name": "雇佣护卫",
	},
	"wild_soldier_0011": {
		"ref_uid": "regular_soldier_0016", # 三星罗奥轻骑兵（344 / 13）
		"default_tier": TIER_SPECIALIST,
		"role": "light_cavalry",
		"name": "雇佣轻骑兵",
	},
	"wild_soldier_0012": {
		"ref_uid": "regular_soldier_0007", # 四星赛娜风暴骑兵（842 / 33）
		"default_tier": TIER_SPECIALIST,
		"role": "heavy_cavalry",
		"name": "雇佣重骑兵",
	},
	"wild_soldier_0023": {
		"ref_uid": "regular_soldier_0004",
		"default_tier": TIER_STANDARD,
		"role": "light_cavalry",
		"name": "沙鲁克雇佣轻骑兵",
	},
	"wild_soldier_0024": {
		"ref_uid": "regular_soldier_0016",
		"default_tier": TIER_SPECIALIST,
		"role": "elite_cavalry",
		"name": "沙鲁克雇佣精英骑兵",
	},
	"wild_soldier_0025": {
		"ref_uid": "regular_soldier_0016",
		"default_tier": TIER_SPECIALIST,
		"role": "spearman",
		"name": "沙鲁克雇佣长矛手",
	},
	"wild_soldier_0026": {"ref_uid": "regular_soldier_0010", "default_tier": TIER_SPECIALIST, "role": "heavy_cavalry", "name": "枷王裁决者"},
	"wild_soldier_0027": {"ref_uid": "regular_soldier_0039", "default_tier": TIER_SPECIALIST, "role": "crossbow", "name": "金弩护卫"},
	"wild_soldier_0028": {"ref_uid": "regular_soldier_0045", "default_tier": TIER_SPECIALIST, "role": "infantry", "name": "烙魂教传教士"},
	"wild_soldier_0029": {"ref_uid": "regular_soldier_0049", "default_tier": TIER_SPECIALIST, "role": "infantry", "name": "烙魂教大主教"},
	"wild_soldier_0030": {"ref_uid": "regular_soldier_0015", "default_tier": TIER_SPECIALIST, "role": "infantry", "name": "雄鹰大剑士"},
	"wild_soldier_0031": {"ref_uid": "regular_soldier_0035", "default_tier": TIER_SPECIALIST, "role": "infantry", "name": "雄鹰佣兵队长"},
	"wild_soldier_0032": {"ref_uid": "regular_soldier_0027", "default_tier": TIER_SPECIALIST, "role": "crossbow", "name": "卡兰特铁壁弩手"},
	"wild_soldier_0033": {"ref_uid": "regular_soldier_0009", "default_tier": TIER_SPECIALIST, "role": "crossbow", "name": "卡兰特弩手"},
	"wild_soldier_0034": {"ref_uid": "regular_soldier_0014", "default_tier": TIER_SPECIALIST, "role": "firearm", "name": "卡兰特火枪手"},
}

const SOLDIER_FIELD_MEMBER_UID: String = "econ_hire_member_uid"
const CONTRACT_FIELD_VERSION: String = "contract_version"
const CONTRACT_FIELD_TIER: String = "tier"
const CONTRACT_FIELD_REF_UID: String = "ref_soldier_uid"
const CONTRACT_FIELD_SIGN_FEE_TOTAL: String = "sign_fee_total"
const CONTRACT_FIELD_ACCRUED_NUM: String = "accrued_fee_num" # 以 1/20 期为最小单位的累计分子
const CONTRACT_FIELD_PAID_FEE: String = "paid_fee"
const CONTRACT_FIELD_UNPAID_FEE: String = "unpaid_fee"
const CONTRACT_FIELD_LAST_ACCRUAL_DAY: String = "last_accrual_day"
const CONTRACT_FIELD_RATE_SEGMENTS: String = "rate_segments"
const CONTRACT_FIELD_PAYEE_ID: String = "payee_id"
const CONTRACT_FIELD_SETTLED_FINAL: String = "settled_final"
const CONTRACT_FIELD_WAITED_WOUNDED: String = "waited_for_wounded"


# ==================================================================
# 0. 状态懒初始化、开关与存档压实（嵌套在 nodes[DELA] 下，0 顶层增键）
# ==================================================================

static func _get_host_node(_state: Dictionary) -> Dictionary:
	var _nodes = _state.get("nodes")
	if not (_nodes is Dictionary):
		return {}
	var _dnode = _nodes.get(C.LOC_DELA)
	return _dnode if _dnode is Dictionary else {}


static func get_stage4_readonly(_state: Dictionary) -> Dictionary:
	var _host: Dictionary = _get_host_node(_state)
	var _s4 = _host.get(STAGE4_KEY)
	return _s4 if _s4 is Dictionary else {}


static func ensure_stage4_state(_state: Dictionary) -> Dictionary:
	var _host: Dictionary = _get_host_node(_state)
	if _host.is_empty():
		return {}
	var _existing = _host.get(STAGE4_KEY)
	if _existing is Dictionary and not (_existing as Dictionary).is_empty():
		_repair_stage4_fields(_existing as Dictionary)
		return _existing as Dictionary
	var _s4: Dictionary = {
		"enabled": true,
		"next_seq": 1,
		"merc_wallets": {},      # payee_id -> cash（受雇方真实入账池，保障现金守恒）
		"escorts": {},           # escort_id -> EscortContract
		"corps": {},             # corps_id -> IndependentCorps
		"missions": {},          # mission_id -> MilitaryOrCorpsMission
		"packages": {},          # package_id -> CoSponsoredRoutePackage
		"settled_history": [],   # 已结精简摘要（有上限，绝不删未结/争议）
	}
	_host[STAGE4_KEY] = _s4
	return _s4


static func _repair_stage4_fields(_s4: Dictionary) -> void:
	if not _s4.has("enabled"):
		_s4["enabled"] = true
	if not _s4.has("next_seq"):
		_s4["next_seq"] = 1
	for _k: String in ["merc_wallets", "escorts", "corps", "missions", "packages"]:
		if not (_s4.get(_k) is Dictionary):
			_s4[_k] = {}
	if not (_s4.get("settled_history") is Array):
		_s4["settled_history"] = []


static func is_enabled(_state: Dictionary) -> bool:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if _s4.is_empty():
		return true
	return bool(_s4.get("enabled", true))


static func set_enabled(_state: Dictionary, _enabled: bool) -> void:
	var _s4: Dictionary = ensure_stage4_state(_state)
	if not _s4.is_empty():
		_s4["enabled"] = _enabled


static func _next_id(_s4: Dictionary, _prefix: String) -> String:
	var _seq: int = int(_s4.get("next_seq", 1))
	_s4["next_seq"] = _seq + 1
	return "%s_%d" % [_prefix, _seq]


static func _get_active_state() -> Dictionary:
	return WSData.economy_data.get(C.DATA_KEY, {})


static func _append_history(_s4: Dictionary, _entry: Dictionary) -> void:
	var _hist: Array = _s4.get("settled_history", [])
	_hist.append(_entry)
	while _hist.size() > MAX_SETTLED_HISTORY:
		_hist.remove_at(0)
	_s4["settled_history"] = _hist


# ==================================================================
# 1. 高价佣兵新约（v2）报价、签约、按日计提、续约隔离、防绕价转正
# ==================================================================

static func get_reference_regular_uid(_merc_uid: String) -> String:
	if MERC_TO_REGULAR_REF.has(_merc_uid):
		return str(MERC_TO_REGULAR_REF[_merc_uid]["ref_uid"])
	return "regular_soldier_0004"


static func _get_ref_base_price_and_period_wage(_ref_uid: String) -> Dictionary:
	var _price: int = SoldierUtils.get_price(_ref_uid)
	if _price <= 0:
		_price = 144
	var _period_wage: int = int(SoldierUtils.get_wages_daily(_ref_uid) * TeamConfig.WAGES_INTERVAL_DAYS)
	if _period_wage <= 0:
		_period_wage = 5
	return {"base_price": _price, "period_wage": _period_wage}


# 解析新约档位：极缺（20x/20x）必须同时满足外部限期 + 替代队伍赶不到 + 真实争雇；
# 玩家自身钱多或主动点加急绝不能单独抬价！
static func resolve_pricing_tier(_merc_uid: String, _context: Dictionary = {}) -> Dictionary:
	var _cfg: Dictionary = MERC_TO_REGULAR_REF.get(_merc_uid, {})
	var _default_tier: String = str(_cfg.get("default_tier", TIER_STANDARD))
	var _want_extreme: bool = bool(_context.get("request_extreme", false)) \
		or bool(_context.get("siege_emergency", false)) \
		or bool(_context.get("player_rush", false))
	var _ext_deadline: bool = bool(_context.get("has_external_deadline", false))
	var _no_alt: bool = bool(_context.get("no_alternative_troops_in_time", false))
	var _competing: bool = bool(_context.get("has_competing_employer", false))
	var _all_extreme_met: bool = _ext_deadline and _no_alt and _competing

	if _all_extreme_met:
		return {
			"tier": TIER_EXTREME,
			"extreme_active": true,
			"reason": "external_deadline_no_alt_competing_employer",
		}

	var _forced_tier: String = str(_context.get("tier_override", ""))
	if _forced_tier in [TIER_STANDARD, TIER_SPECIALIST]:
		return {
			"tier": _forced_tier,
			"extreme_active": false,
			"reason": "explicit_non_extreme_tier",
		}

	var _block_reason: String = ""
	if _want_extreme:
		var _missing: Array = []
		if not _ext_deadline:
			_missing.append("no_external_deadline")
		if not _no_alt:
			_missing.append("alternative_troops_available")
		if not _competing:
			_missing.append("no_competing_employer")
		_block_reason = "extreme_denied:" + ",".join(_missing)
	return {
		"tier": _default_tier,
		"extreme_active": false,
		"reason": _block_reason if _block_reason != "" else "normal_tier",
	}


static func get_next_world_payday(_today: int = -1) -> int:
	var _now: int = _today if _today >= 0 else int(WSData.get_system_counter())
	var _last_wage: int = int(WSData.last_wage_date_counter)
	var _interval: int = TeamConfig.WAGES_INTERVAL_DAYS
	var _next_p: int = ((_now / _interval) + 1) * _interval
	if _now > 0 and _now % _interval == 0 and _last_wage < _now:
		_next_p = _now
	while _next_p - _last_wage < _interval:
		_next_p += _interval
	return _next_p


# 新约 v2 透明报价：只从参照常备兵基准乘一次（绝不叠乘佣兵身价或旧倍率）
static func get_v2_offer(
	_merc_uid: String, _count: int, _periods: int = DEFAULT_PERIODS, _context: Dictionary = {}
) -> Dictionary:
	var _cnt: int = maxi(_count, 0)
	var _per: int = maxi(_periods, 1)
	var _ref_uid: String = get_reference_regular_uid(_merc_uid)
	var _ref: Dictionary = _get_ref_base_price_and_period_wage(_ref_uid)
	var _tier_info: Dictionary = resolve_pricing_tier(_merc_uid, _context)
	var _tier: String = str(_tier_info["tier"])
	var _mult: Dictionary = TIER_MULTIPLIERS.get(_tier, TIER_MULTIPLIERS[TIER_STANDARD])

	var _ref_price: int = int(_ref["base_price"])
	var _ref_wage: int = int(_ref["period_wage"])
	var _sign_per: int = _ref_price * int(_mult["sign"])
	var _rent_per: int = _ref_wage * int(_mult["wage"])
	var _sign_total: int = _sign_per * _cnt
	var _rent_period_total: int = _rent_per * _cnt
	var _days: int = _per * TeamConfig.WAGES_INTERVAL_DAYS
	var _total_to_expiry: int = _sign_total + _rent_period_total * _per
	var _daily_avg: float = float(_rent_period_total) / float(TeamConfig.WAGES_INTERVAL_DAYS)
	var _today: int = int(_context.get("today", int(WSData.get_system_counter())))
	var _next_payday: int = get_next_world_payday(_today)

	# 参照常备兵同期限成本（供对比展示）
	var _regular_total: int = (_ref_price + _ref_wage * _per) * _cnt
	# 永久转正门槛（至少覆盖同批新约签约费 + 首期服役费，防止低价直接买断绕过新约）
	var _conversion_floor: int = _sign_total + _rent_period_total

	return {
		"contract_version": CONTRACT_VERSION_V2,
		"soldier_uid": _merc_uid,
		"ref_soldier_uid": _ref_uid,
		"ref_base_price": _ref_price,
		"ref_period_wage": _ref_wage,
		"tier": _tier,
		"tier_label": str(_mult["label"]),
		"sign_mult": int(_mult["sign"]),
		"wage_mult": int(_mult["wage"]),
		"tier_reason": str(_tier_info["reason"]),
		"extreme_active": bool(_tier_info["extreme_active"]),
		"count": _cnt,
		"periods": _per,
		"days": _days,
		"sign_fee_per_soldier": _sign_per,
		"sign_fee_total": _sign_total,
		"rent_per_soldier": _rent_per,
		"rent_per_period": _rent_period_total,
		"daily_cost_avg": snappedf(_daily_avg, 0.01),
		"today_pay": _sign_total,
		"next_payday_day": _next_payday,
		"expire_day": _today + _days,
		"total_cost": _total_to_expiry,
		"regular_compare_total": _regular_total,
		"conversion_floor": _conversion_floor,
		"food_provider": "雇主主队随行口粮",
		"command_terms": "占主队编制，听从战场指挥，不可私自转队逃租",
		"equipment_warning": "期满离队时随身装备与练出等级一并带走，转正后永久留队",
	}


static func format_v2_quote_lines(_offer: Dictionary) -> Array:
	if _offer.is_empty():
		return []
	return [
		"档位：%s（%dx签约 / %dx日费）" % [str(_offer["tier_label"]), int(_offer["sign_mult"]), int(_offer["wage_mult"])],
		"今日签约付：%d 德里 · 日均服役费：%.1f 德里" % [int(_offer["today_pay"]), float(_offer["daily_cost_avg"])],
		"下次发饷日：第 %d 天 · %d 天到期总额：%d 德里" % [int(_offer["next_payday_day"]), int(_offer["days"]), int(_offer["total_cost"])],
		"口粮：%s · %s" % [str(_offer["food_provider"]), str(_offer["command_terms"])],
		"转正门槛：%d 德里（已付签约费与首期可抵一次）" % int(_offer["conversion_floor"]),
		str(_offer["equipment_warning"]),
	]


# 签约 v2 高价佣兵（签约费入受雇方账目，每位成员带唯一 member_uid + contract_id）
static func hire_v2(
	_merc_uid: String, _count: int, _periods: int = DEFAULT_PERIODS,
	_context: Dictionary = {}, _state_override: Dictionary = {}
) -> Dictionary:
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if not _state.is_empty() and not is_enabled(_state):
		return {"ok": false, "reason": "stage4_disabled"}
	if _count <= 0:
		return {"ok": false, "reason": EconomyHireConstants.REASON_EMPTY}
	if not GlobalSoldierInfo.soldier_dic.has(_merc_uid):
		return {"ok": false, "reason": EconomyHireConstants.REASON_UNKNOWN_SOLDIER}

	var _remain: int = EconomyHireUtils.get_troop_remain()
	if _remain >= 0 and _remain < _count:
		return {"ok": false, "reason": EconomyHireConstants.REASON_TROOP_LIMIT, "remain": _remain}

	var _offer: Dictionary = get_v2_offer(_merc_uid, _count, _periods, _context)
	var _sign_total: int = int(_offer["sign_fee_total"])
	if WSData.get_player_money() < _sign_total:
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_MONEY, "required": _sign_total}
	if not WSData.update_money(-_sign_total, true):
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_MONEY, "required": _sign_total}

	var _today: int = int(WSData.get_system_counter())
	var _contract_id: String = CommonUtils.generate_uuid(EconomyHireConstants.CONTRACT_ID_PREFIX + "v2_")
	var _payee_id: String = str(_context.get("payee_id", "merc_guild_" + _merc_uid))
	if not _state.is_empty():
		var _s4: Dictionary = ensure_stage4_state(_state)
		_s4["merc_wallets"][_payee_id] = int(_s4["merc_wallets"].get(_payee_id, 0)) + _sign_total
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _sign_total

	var _days: int = int(_offer["days"])
	var _expire_day: int = _today + _days
	var _rent_per: int = int(_offer["rent_per_soldier"])
	var _contract: Dictionary = {
		EconomyHireConstants.CONTRACT_ID: _contract_id,
		CONTRACT_FIELD_VERSION: CONTRACT_VERSION_V2,
		CONTRACT_FIELD_TIER: str(_offer["tier"]),
		CONTRACT_FIELD_REF_UID: str(_offer["ref_soldier_uid"]),
		CONTRACT_FIELD_PAYEE_ID: _payee_id,
		EconomyHireConstants.CONTRACT_SOLDIER_UID: _merc_uid,
		EconomyHireConstants.CONTRACT_NAME: SoldierUtils.get_json_by_uid(_merc_uid).get("name", str(MERC_TO_REGULAR_REF.get(_merc_uid, {}).get("name", _merc_uid))),
		EconomyHireConstants.CONTRACT_COUNT_AT_SIGN: _count,
		EconomyHireConstants.CONTRACT_BUYOUT_PER_SOLDIER: int(_offer["sign_fee_per_soldier"]) + _rent_per,
		EconomyHireConstants.CONTRACT_DEPOSIT_TOTAL: _sign_total,
		CONTRACT_FIELD_SIGN_FEE_TOTAL: _sign_total,
		EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER: _rent_per,
		EconomyHireConstants.CONTRACT_PERIODS: int(_offer["periods"]),
		EconomyHireConstants.CONTRACT_START_DAY: _today,
		EconomyHireConstants.CONTRACT_EXPIRE_DAY: _expire_day,
		EconomyHireConstants.CONTRACT_CHARGED_PERIODS: 0,
		EconomyHireConstants.CONTRACT_LAST_CHARGE_DAY: -1,
		EconomyHireConstants.CONTRACT_WARN_DAY: -1,
		EconomyHireConstants.CONTRACT_WINS: 0,
		EconomyHireConstants.CONTRACT_BET_PAID: true, # v2 新约不返半数签约费（旧约 v1 保留三胜返半）
		EconomyHireConstants.CONTRACT_TALK_DAY: -1,
		EconomyHireConstants.CONTRACT_RENEW_COUNT: 0,
		CONTRACT_FIELD_ACCRUED_NUM: 0,
		CONTRACT_FIELD_PAID_FEE: 0,
		CONTRACT_FIELD_UNPAID_FEE: 0,
		CONTRACT_FIELD_LAST_ACCRUAL_DAY: _today,
		CONTRACT_FIELD_RATE_SEGMENTS: [
			{"from_day": _today, "to_day": _expire_day, "rent_per_soldier": _rent_per}
		],
		CONTRACT_FIELD_SETTLED_FINAL: false,
		CONTRACT_FIELD_WAITED_WOUNDED: false,
		"member_uids": [],
	}

	var _soldier_list: Array = []
	for _i in range(_count):
		var _sj: Dictionary = SoldierUtils.generate_repair_simple_json(_merc_uid)
		var _muid: String = CommonUtils.generate_uuid("merc_m_")
		_sj[EconomyHireConstants.SOLDIER_FIELD_HIRE_ID] = _contract_id
		_sj[SOLDIER_FIELD_MEMBER_UID] = _muid
		_contract["member_uids"].append(_muid)
		_soldier_list.append(_sj)

	WSData.add_soldier(_soldier_list)
	EconomyHireUtils.get_hires().append(_contract)
	EconomyHireUtils._refresh_team()
	EconomyUtils.record_spend(_sign_total, EconomyConstants.CATEGORY_OTHER_SPEND)

	return {"ok": true, "contract": _contract, "offer": _offer, "reason": ""}


static func is_v2_contract(_contract: Dictionary) -> bool:
	return int(_contract.get(CONTRACT_FIELD_VERSION, 1)) >= CONTRACT_VERSION_V2


# 查某一天合同每兵应适用的期租金（严格按分段，续约新价绝不溯及旧区间！）
static func get_v2_rate_for_day(_contract: Dictionary, _day: int) -> int:
	var _segs = _contract.get(CONTRACT_FIELD_RATE_SEGMENTS, [])
	if _segs is Array and not (_segs as Array).is_empty():
		for _seg in _segs:
			if _seg is Dictionary and _day > int(_seg.get("from_day", 0)) and _day <= int(_seg.get("to_day", 0)):
				return int(_seg.get("rent_per_soldier", 0))
		var _last_seg = _segs[_segs.size() - 1]
		if _last_seg is Dictionary:
			return int(_last_seg.get("rent_per_soldier", 0))
	return int(_contract.get(EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER, 0))


# 按日计提服役费（保留 1/20 整数分子余数，按实际在队成员计数；读档重复调用严格幂等）
static func accrue_v2_contract_to_day(_contract: Dictionary, _today: int) -> Dictionary:
	if not is_v2_contract(_contract):
		return {"accrued_total": 0, "due_now": 0}
	var _last_day: int = int(_contract.get(CONTRACT_FIELD_LAST_ACCRUAL_DAY, int(_contract.get(EconomyHireConstants.CONTRACT_START_DAY, 0))))
	var _expire_day: int = int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0))
	var _cap_day: int = mini(_today, _expire_day)
	if _cap_day > _last_day:
		var _alive_cnt: int = EconomyHireUtils.count_contract_soldiers(str(_contract.get(EconomyHireConstants.CONTRACT_ID, "")))
		var _acc_num: int = int(_contract.get(CONTRACT_FIELD_ACCRUED_NUM, 0))
		for _d in range(_last_day + 1, _cap_day + 1):
			if _alive_cnt > 0:
				_acc_num += _alive_cnt * get_v2_rate_for_day(_contract, _d)
		_contract[CONTRACT_FIELD_ACCRUED_NUM] = _acc_num
		_contract[CONTRACT_FIELD_LAST_ACCRUAL_DAY] = _cap_day
	var _total_num: int = int(_contract.get(CONTRACT_FIELD_ACCRUED_NUM, 0))
	# 日常结算向下取整保留余数；到期或解约尾差向上/四舍五入清零
	var _accrued_int: int = _total_num / PERIOD_DAYS
	var _paid: int = int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0))
	var _due: int = maxi(_accrued_int - _paid, 0)
	return {
		"accrued_num": _total_num,
		"accrued_int": _accrued_int,
		"remainder_num": _total_num % PERIOD_DAYS,
		"paid": _paid,
		"due_now": _due,
		"unpaid": int(_contract.get(CONTRACT_FIELD_UNPAID_FEE, 0)),
	}


# 计算到期/提前解约/转正时必须结清的精确尾差（含余数，只结一次）
static func get_v2_final_tail_due(_contract: Dictionary, _today: int = -1) -> int:
	if not is_v2_contract(_contract) or bool(_contract.get(CONTRACT_FIELD_SETTLED_FINAL, false)):
		return 0
	var _now: int = _today if _today >= 0 else int(WSData.get_system_counter())
	accrue_v2_contract_to_day(_contract, _now)
	var _total_num: int = int(_contract.get(CONTRACT_FIELD_ACCRUED_NUM, 0))
	var _exact_total: int = int(round(float(_total_num) / float(PERIOD_DAYS)))
	var _paid: int = int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0))
	return maxi(_exact_total - _paid, 0)


# 发饷日实时欠款查询（供 WSData.get_field_wages_interval 使用，不写状态）
static func preview_v2_wage_due(_contract: Dictionary, _today: int = -1) -> int:
	if not is_v2_contract(_contract) or bool(_contract.get(CONTRACT_FIELD_SETTLED_FINAL, false)):
		return 0
	var _now: int = _today if _today >= 0 else int(WSData.get_system_counter())
	var _last_day: int = int(_contract.get(CONTRACT_FIELD_LAST_ACCRUAL_DAY, int(_contract.get(EconomyHireConstants.CONTRACT_START_DAY, 0))))
	var _expire_day: int = int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0))
	var _cap_day: int = mini(_now, _expire_day)
	var _acc_num: int = int(_contract.get(CONTRACT_FIELD_ACCRUED_NUM, 0))
	if _cap_day > _last_day:
		var _alive_cnt: int = EconomyHireUtils.count_contract_soldiers(str(_contract.get(EconomyHireConstants.CONTRACT_ID, "")))
		for _d in range(_last_day + 1, _cap_day + 1):
			if _alive_cnt > 0:
				_acc_num += _alive_cnt * get_v2_rate_for_day(_contract, _d)
	var _accrued_int: int = int(round(float(_acc_num) / float(PERIOD_DAYS))) if _now >= _expire_day else (_acc_num / PERIOD_DAYS)
	var _paid: int = int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0))
	# 历史欠薪已经计入 WSData.unpaid_wages，本期只报新增部分。
	return maxi(_accrued_int - _paid - int(_contract.get(CONTRACT_FIELD_UNPAID_FEE, 0)), 0)


# 记录发饷日实收（已计提 / 实付 / 欠付明确分开，幂等防重复扣）
static func record_v2_payday_settlement(_contract: Dictionary, _today: int, _player_unpaid_after: int, _state: Dictionary = {}) -> Dictionary:
	if not is_v2_contract(_contract):
		return {"paid_now": 0, "unpaid_now": 0}
	if int(_contract.get(EconomyHireConstants.CONTRACT_LAST_CHARGE_DAY, -1)) == _today:
		return {"paid_now": 0, "unpaid_now": int(_contract.get(CONTRACT_FIELD_UNPAID_FEE, 0)), "idempotent": true}
	var _acc: Dictionary = accrue_v2_contract_to_day(_contract, _today)
	var _due: int = int(_acc["due_now"])
	if _today >= int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0)):
		_due = get_v2_final_tail_due(_contract, _today)
	var _paid_now: int = _due
	var _unpaid_now: int = 0
	if _player_unpaid_after > 0:
		_unpaid_now = mini(_due, _player_unpaid_after)
		_paid_now = maxi(_due - _unpaid_now, 0)
	_contract[CONTRACT_FIELD_PAID_FEE] = int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0)) + _paid_now
	_contract[CONTRACT_FIELD_UNPAID_FEE] = _unpaid_now
	_contract[EconomyHireConstants.CONTRACT_LAST_CHARGE_DAY] = _today
	_contract[EconomyHireConstants.CONTRACT_CHARGED_PERIODS] = int(_contract.get(EconomyHireConstants.CONTRACT_CHARGED_PERIODS, 0)) + 1
	var _st: Dictionary = _state if not _state.is_empty() else _get_active_state()
	if _paid_now > 0 and not _st.is_empty():
		var _s4: Dictionary = ensure_stage4_state(_st)
		var _payee: String = str(_contract.get(CONTRACT_FIELD_PAYEE_ID, "merc_guild"))
		_s4["merc_wallets"][_payee] = int(_s4["merc_wallets"].get(_payee, 0)) + _paid_now
		_st["player_net_cash_out"] = int(_st.get("player_net_cash_out", 0)) + _paid_now
	return {"paid_now": _paid_now, "unpaid_now": _unpaid_now, "idempotent": false}


static func renewal_rate(contract: Dictionary, context: Dictionary = {}) -> int:
	var uid := str(contract[EconomyHireConstants.CONTRACT_SOLDIER_UID])
	var rate := int(get_v2_offer(uid, 1, 1, context).rent_per_soldier)
	var old := get_v2_rate_for_day(contract, int(contract[EconomyHireConstants.CONTRACT_EXPIRE_DAY]))
	# 极缺条件消失时恢复常规档，不能沿用战时天价。
	if contract.get(CONTRACT_FIELD_TIER) == TIER_EXTREME and rate < old:
		return rate
	if context.get("apply_renew_uplift", true) and rate <= old:
		return maxi(old + 1, roundi(old * EconomyHireConstants.RENEW_RENT_RATIO))
	return rate


# v2 续约：新价仅作用于新增区间 [old_expire_day, new_expire_day]，绝不改动尚未到期的旧账！
static func renew_v2_contract(_contract_id: String, _add_periods: int = 1, _context: Dictionary = {}) -> Dictionary:
	var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
	if _contract.is_empty() or not is_v2_contract(_contract):
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT}
	var _alive: int = EconomyHireUtils.count_contract_soldiers(_contract_id)
	if _alive <= 0:
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT}
	var _add_p: int = maxi(_add_periods, 1)
	var _old_expire: int = int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0))
	var _new_expire: int = _old_expire + _add_p * PERIOD_DAYS

	var _prev_rent := get_v2_rate_for_day(_contract, _old_expire)
	var _new_rent := renewal_rate(_contract, _context)
	var _segs: Array = _contract.get(CONTRACT_FIELD_RATE_SEGMENTS, [])
	if _segs.is_empty():
		_segs.append({
			"from_day": int(_contract.get(EconomyHireConstants.CONTRACT_START_DAY, 0)),
			"to_day": _old_expire,
			"rent_per_soldier": int(_contract.get(EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER, 0)),
		})
	_segs.append({"from_day": _old_expire, "to_day": _new_expire, "rent_per_soldier": _new_rent})
	_contract[CONTRACT_FIELD_RATE_SEGMENTS] = _segs
	_contract[EconomyHireConstants.CONTRACT_PERIODS] = int(_contract.get(EconomyHireConstants.CONTRACT_PERIODS, 0)) + _add_p
	_contract[EconomyHireConstants.CONTRACT_EXPIRE_DAY] = _new_expire
	_contract[EconomyHireConstants.CONTRACT_RENEW_COUNT] = int(_contract.get(EconomyHireConstants.CONTRACT_RENEW_COUNT, 0)) + 1
	_contract[EconomyHireConstants.CONTRACT_TALK_DAY] = -1
	_contract[EconomyHireConstants.CONTRACT_WARN_DAY] = -1
	EconomyHireUtils._refresh_team()

	return {
		"ok": true,
		"contract_id": _contract_id,
		"old_expire_day": _old_expire,
		"new_expire_day": _new_expire,
		"old_segment_rent_per_soldier": _prev_rent,
		"new_segment_rent_per_soldier": _new_rent,
		"added_cost_estimate": _new_rent * _alive * _add_p,
		"history_paid_total": int(_contract.get(CONTRACT_FIELD_SIGN_FEE_TOTAL, 0)) + int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0)),
	}


# v2 永久转正（防低价买断绕过新约）：
#   1) 先结清已发生尾差与欠费；
#   2) 永久转正总门槛至少覆盖 同批新约签约费 + 首期服役费（与现战力估值取高），已付签约费与首期实付可抵扣一次；
#   3) 转正后保留本人经验、等级、装备，摘掉合同标记，下期仅领普通军饷！
static func preview_v2_convert_to_regular(_contract_id: String, _today: int = -1) -> Dictionary:
	var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
	if _contract.is_empty() or not is_v2_contract(_contract):
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT}
	var _alive: int = EconomyHireUtils.count_contract_soldiers(_contract_id)
	if _alive <= 0:
		return {"ok": false, "reason": EconomyHireConstants.REASON_EMPTY}
	var _now: int = _today if _today >= 0 else int(WSData.get_system_counter())
	var _tail_due: int = get_v2_final_tail_due(_contract, _now)
	var _settle_fees: int = _tail_due

	var _merc_uid: String = str(_contract[EconomyHireConstants.CONTRACT_SOLDIER_UID])
	var _tier: String = str(_contract.get(CONTRACT_FIELD_TIER, TIER_STANDARD))
	var _ctx: Dictionary = {"tier_override": _tier} if _tier != TIER_EXTREME else {
		"has_external_deadline": true, "no_alternative_troops_in_time": true, "has_competing_employer": true
	}
	var _cur_offer: Dictionary = get_v2_offer(_merc_uid, _alive, 1, _ctx)
	var _v2_floor: int = int(_cur_offer["conversion_floor"])
	var _combat_val: int = EconomyHireUtils.get_buyout_price_now(_contract_id)
	var _settlement_bonus: int = maxi(int(_cur_offer["ref_base_price"]) * _alive, _combat_val)
	var _gross_threshold: int = maxi(_v2_floor + int(_cur_offer["ref_base_price"]) * _alive / 2, _combat_val)

	# 已付签约费（按存活比例折算）+ 首期实付可抵扣门槛一次
	var _sign_at: int = maxi(int(_contract.get(EconomyHireConstants.CONTRACT_COUNT_AT_SIGN, _alive)), 1)
	var _sign_paid_credit: int = int(floor(float(int(_contract.get(CONTRACT_FIELD_SIGN_FEE_TOTAL, 0))) * float(_alive) / float(_sign_at)))
	var _first_period_cap: int = int(_cur_offer["rent_per_period"])
	var _first_period_paid_credit: int = mini(int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0)) + _tail_due, _first_period_cap)
	var _total_credit: int = mini(_sign_paid_credit + _first_period_paid_credit, _v2_floor)
	var _net_settlement_fee: int = maxi(_gross_threshold - _total_credit, int(_cur_offer["ref_base_price"]) * _alive)
	var _total_due_now: int = _settle_fees + _net_settlement_fee

	return {
		"ok": true,
		"alive_count": _alive,
		"unpaid_and_tail": _settle_fees,
		"v2_floor": _v2_floor,
		"gross_threshold": _gross_threshold,
		"credit_applied_once": _total_credit,
		"settlement_bonus_due": _net_settlement_fee,
		"total_due_now": _total_due_now,
		"cumulative_total_paid": _sign_paid_credit + int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0)) + _total_due_now,
		"min_guard_check": (_sign_paid_credit + int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0)) + _total_due_now) >= _v2_floor,
		"settlement_bonus_ref": _settlement_bonus,
	}


static func convert_v2_to_regular(_contract_id: String, _state_override: Dictionary = {}) -> Dictionary:
	var _prev: Dictionary = preview_v2_convert_to_regular(_contract_id)
	if not bool(_prev.get("ok", false)):
		return _prev
	var _due: int = int(_prev["total_due_now"])
	if WSData.get_player_money() < _due:
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_MONEY, "required": _due}
	if not WSData.update_money(-_due, true):
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_MONEY, "required": _due}

	var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
	WSData.unpaid_wages = maxi(0, WSData.unpaid_wages - int(_contract.get(CONTRACT_FIELD_UNPAID_FEE, 0)))
	var _payee: String = str(_contract.get(CONTRACT_FIELD_PAYEE_ID, "merc_guild"))
	var _st: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if not _st.is_empty():
		var _s4: Dictionary = ensure_stage4_state(_st)
		_s4["merc_wallets"][_payee] = int(_s4["merc_wallets"].get(_payee, 0)) + _due
		_st["player_net_cash_out"] = int(_st.get("player_net_cash_out", 0)) + _due

	# 仅摘掉本合同成员的临时标记，保留原等级与装备，绝不影响同兵种常备兵
	for _sj in WSData.get_player_team_simple_json_list():
		if _sj is Dictionary and str(_sj.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) == _contract_id:
			_sj.erase(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID)
			_sj.erase(SOLDIER_FIELD_MEMBER_UID)

	_contract[CONTRACT_FIELD_SETTLED_FINAL] = true
	EconomyHireUtils._erase_contract(_contract_id)
	EconomyHireUtils._refresh_team()
	EconomyUtils.record_spend(_due, EconomyConstants.CATEGORY_OTHER_SPEND)

	return {"ok": true, "paid": _due, "converted": int(_prev["alive_count"]), "preview": _prev}


# 提前解约 / 到期结清 v2 合同（按成员唯一 ID 只移签约成员，绝不误删同兵种常备兵；尾差只结一次）
static func terminate_v2_contract(_contract_id: String, _reason: String = "dismiss", _state_override: Dictionary = {}) -> Dictionary:
	var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
	if _contract.is_empty() or not is_v2_contract(_contract):
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT}
	if bool(_contract.get(CONTRACT_FIELD_SETTLED_FINAL, false)):
		return {"ok": true, "already_settled": true, "removed": 0, "tail_paid": 0}

	var _today: int = int(WSData.get_system_counter())
	var _tail_due: int = get_v2_final_tail_due(_contract, _today)
	WSData.unpaid_wages = maxi(0, WSData.unpaid_wages - int(_contract.get(CONTRACT_FIELD_UNPAID_FEE, 0)))
	var _tail_paid: int = 0
	var _tail_unpaid: int = 0
	if _tail_due > 0:
		var _avail: int = WSData.get_player_money()
		_tail_paid = mini(_tail_due, _avail)
		_tail_unpaid = _tail_due - _tail_paid
		if _tail_paid > 0:
			WSData.update_money(-_tail_paid, true)
			EconomyUtils.record_spend(_tail_paid, EconomyConstants.CATEGORY_OTHER_SPEND)
			var _st: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
			if not _st.is_empty():
				var _s4: Dictionary = ensure_stage4_state(_st)
				var _payee: String = str(_contract.get(CONTRACT_FIELD_PAYEE_ID, "merc_guild"))
				_s4["merc_wallets"][_payee] = int(_s4["merc_wallets"].get(_payee, 0)) + _tail_paid
				_st["player_net_cash_out"] = int(_st.get("player_net_cash_out", 0)) + _tail_paid
		if _tail_unpaid > 0:
			WSData.unpaid_wages += _tail_unpaid

	_contract[CONTRACT_FIELD_PAID_FEE] = int(_contract.get(CONTRACT_FIELD_PAID_FEE, 0)) + _tail_paid
	_contract[CONTRACT_FIELD_UNPAID_FEE] = _tail_unpaid
	_contract[CONTRACT_FIELD_SETTLED_FINAL] = true
	var _removed: int = EconomyHireUtils._remove_contract_soldiers(_contract_id)
	EconomyHireUtils._erase_contract(_contract_id)
	EconomyHireUtils._refresh_team()

	return {
		"ok": true,
		"reason": _reason,
		"removed": _removed,
		"tail_due": _tail_due,
		"tail_paid": _tail_paid,
		"tail_unpaid": _tail_unpaid,
	}


# 防换队逃租 / 同人两处任职检查
static func can_transfer_soldier_out_of_main_party(_simple_json: Dictionary) -> Dictionary:
	if EconomyHireUtils.is_temp_soldier(_simple_json):
		return {
			"allowed": false,
			"reason": "temp_mercenary_cannot_leave_main_party_without_contract_transfer",
			"contract_id": str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")),
		}
	return {"allowed": true, "reason": ""}


# ==================================================================
# 2. 主队实车护运合同（绑定真实货车/货批，精确 48/40/36/24/0 结算）
# ==================================================================

static func _get_actor_spendable_cash(_state: Dictionary, _actor_id: String) -> int:
	var _actors: Dictionary = _state.get("actors", {})
	if not _actors.has(_actor_id):
		return 0
	var _a: Dictionary = _actors[_actor_id]
	return maxi(int(_a.get("cash", 0)) - int(_a.get("reserved_cash", 0)), 0)


static func _reserve_actor_cash(_state: Dictionary, _actor_id: String, _amount: int) -> bool:
	if _amount <= 0:
		return true
	if _get_actor_spendable_cash(_state, _actor_id) < _amount:
		return false
	var _a: Dictionary = _state["actors"][_actor_id]
	_a["reserved_cash"] = int(_a.get("reserved_cash", 0)) + _amount
	return true


static func _release_actor_cash(_state: Dictionary, _actor_id: String, _amount: int) -> void:
	if _amount <= 0 or not _state.get("actors", {}).has(_actor_id):
		return
	var _a: Dictionary = _state["actors"][_actor_id]
	_a["reserved_cash"] = maxi(int(_a.get("reserved_cash", 0)) - _amount, 0)


# 创建主队实车护运合同：
#   owners: Array of {"owner_id": actor_id, "goods_uid": uid, "qty": 1, "companion_fee": 8, "ontime_fee": 8}
#   签约时立即核验每位货主真实可花余额并预留（总钱不变，严禁凭空造钱！）
static func create_escort_contract(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage4_disabled"}
	var _s4: Dictionary = ensure_stage4_state(_state)
	var _shipment_id: String = str(_spec.get("shipment_id", ""))
	var _team_uid: String = str(_spec.get("team_uid", ""))
	if _shipment_id == "" or _team_uid == "":
		return {"ok": false, "reason": "missing_shipment_or_team_binding"}

	# 防止同一真实货批重复签两份活跃护运约
	for _eid: String in _s4["escorts"].keys():
		var _ex: Dictionary = _s4["escorts"][_eid]
		if str(_ex.get("shipment_id", "")) == _shipment_id and str(_ex.get("status", "")) in ["signed", "active", "disputed"]:
			return {"ok": false, "reason": "shipment_already_escorted"}

	var _owners_in: Array = _spec.get("owners", [])
	if _owners_in.is_empty():
		return {"ok": false, "reason": "no_cargo_owners"}

	# 若货主自带护卫已足且无真实风险，可谢绝雇佣
	if bool(_spec.get("self_guard_sufficient", false)) and not bool(_spec.get("real_risk_present", true)):
		return {"ok": false, "reason": "self_guard_sufficient"}

	# 先聚合同一 owner_id 的总预留额，原子性校验可花余额
	var _need_by_owner: Dictionary = {}
	for _o in _owners_in:
		var _oid: String = str(_o.get("owner_id", ""))
		var _tot: int = maxi(int(_o.get("companion_fee", 8)), 0) + maxi(int(_o.get("ontime_fee", 8)), 0)
		_need_by_owner[_oid] = int(_need_by_owner.get(_oid, 0)) + _tot
	for _oid: String in _need_by_owner.keys():
		if _get_actor_spendable_cash(_state, _oid) < int(_need_by_owner[_oid]):
			return {"ok": false, "reason": "owner_insufficient_cash", "owner_id": _oid}

	# 正式预留（仍在各货主钱包内，只增 reserved_cash，不重计总现金）
	var _owners: Array = []
	var _total_reserved: int = 0
	for _i in range(_owners_in.size()):
		var _o: Dictionary = _owners_in[_i]
		var _oid: String = str(_o.get("owner_id", ""))
		var _cf: int = maxi(int(_o.get("companion_fee", 8)), 0)
		var _of: int = maxi(int(_o.get("ontime_fee", 8)), 0)
		var _res: int = _cf + _of
		_reserve_actor_cash(_state, _oid, _res)
		_total_reserved += _res
		_owners.append({
			"slot": _i,
			"owner_id": _oid,
			"goods_uid": str(_o.get("goods_uid", C.GOODS_LINEN)),
			"qty": maxi(int(_o.get("qty", 1)), 1),
			"companion_fee": _cf,
			"ontime_fee": _of,
			"reserved": _res,
			"delivered_qty": 0,
		})

	var _today: int = int(_spec.get("today", int(_state.get("last_sim_day", 0))))
	var _escort_id: String = _next_id(_s4, "s4_esc")
	var _contract: Dictionary = {
		"id": _escort_id,
		"shipment_id": _shipment_id,
		"team_uid": _team_uid,
		"escort_party": str(_spec.get("escort_party", "player")), # "player" 或 corps_id
		"origin_loc": str(_spec.get("origin_loc", C.LOC_LIGHT_VILLAGE)),
		"dest_loc": str(_spec.get("dest_loc", C.LOC_DELA)),
		"rendezvous_loc": str(_spec.get("rendezvous_loc", _spec.get("origin_loc", C.LOC_LIGHT_VILLAGE))),
		"signed_day": _today,
		"gather_deadline_day": int(_spec.get("gather_deadline_day", _today + 1)),
		"delivery_deadline_day": int(_spec.get("delivery_deadline_day", _today + 2)),
		"has_alt_route": bool(_spec.get("has_alt_route", true)),
		"detour_agreed": false,
		"detour_extra_days": int(_spec.get("detour_extra_days", 1)),
		"detour_ontime_fee": int(_spec.get("detour_ontime_fee", 4)),
		"owners": _owners,
		"total_reserved": _total_reserved,
		"gathered": false,
		"accompanied": false,
		"checkpoints_verified": 0,
		"abandoned": false,
		"handoff_verified": false,
		"battles_fought": 0,
		"status": "signed", # signed / active / disputed / settled / cancelled
		"payout_total": 0,
		"refund_total": 0,
		"dispute_escrow": 0,
		"dispute_deadline_day": 0,
		"settled": false,
		"settle_reason": "",
	}
	_s4["escorts"][_escort_id] = _contract
	return {
		"ok": true,
		"escort": _contract,
		"worst_case_payout": 0,
		"companion_only_payout": _sum_owner_field(_owners, "companion_fee"),
		"max_payout": _total_reserved,
	}


static func _sum_owner_field(_owners: Array, _field: String) -> int:
	var _s: int = 0
	for _o in _owners:
		_s += int(_o.get(_field, 0))
	return _s


# 出发前协商绕路：须双方同意，核实确有替代路（或换合车等同行）；
# 每家从 8+8 改为 8+4，多留的 4×3=12 立即解锁，新期限写回原约！
static func negotiate_escort_detour(
	_state: Dictionary, _escort_id: String, _both_agreed: bool = true
) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("escorts", {}).has(_escort_id):
		return {"ok": false, "reason": "escort_not_found"}
	var _esc: Dictionary = _s4["escorts"][_escort_id]
	if str(_esc.get("status", "")) != "signed" or bool(_esc.get("settled", false)):
		return {"ok": false, "reason": "only_before_departure"}
	if bool(_esc.get("detour_agreed", false)):
		return {"ok": false, "reason": "already_detoured"}
	if not _both_agreed:
		return {"ok": false, "reason": "mutual_consent_required"}

	var _mode: String = "detour_route" if bool(_esc.get("has_alt_route", true)) else "wait_escorted_convoy"
	var _new_ontime: int = maxi(int(_esc.get("detour_ontime_fee", 4)), 0)
	var _unlocked_total: int = 0
	for _o in _esc["owners"]:
		var _old_of: int = int(_o["ontime_fee"])
		var _diff: int = maxi(_old_of - _new_ontime, 0)
		if _diff > 0:
			_o["ontime_fee"] = _new_ontime
			_o["reserved"] = int(_o["reserved"]) - _diff
			_release_actor_cash(_state, str(_o["owner_id"]), _diff)
			_unlocked_total += _diff
	_esc["total_reserved"] = int(_esc["total_reserved"]) - _unlocked_total
	_esc["delivery_deadline_day"] = int(_esc["delivery_deadline_day"]) + int(_esc.get("detour_extra_days", 1))
	_esc["detour_agreed"] = true
	_esc["detour_mode"] = _mode
	return {
		"ok": true,
		"mode": _mode,
		"unlocked_reserved": _unlocked_total,
		"new_total_reserved": int(_esc["total_reserved"]),
		"new_deadline_day": int(_esc["delivery_deadline_day"]),
	}


# 核验集合点与同行距离（拒绝只在终点出现、隔河路过、超距支援）
static func record_escort_rendezvous(
	_state: Dictionary, _escort_id: String, _escort_pos: Vector2, _convoy_pos: Vector2,
	_today: int, _reachable: bool = true
) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("escorts", {}).has(_escort_id):
		return {"ok": false, "reason": "escort_not_found"}
	var _esc: Dictionary = _s4["escorts"][_escort_id]
	if bool(_esc.get("settled", false)) or str(_esc.get("status", "")) == "cancelled":
		return {"ok": false, "reason": "escort_closed"}
	if _today > int(_esc.get("gather_deadline_day", _today)):
		return {"ok": false, "reason": "missed_gather_deadline"}
	var _dist: float = _escort_pos.distance_to(_convoy_pos)
	if not _reachable or _dist > ESCORT_SUPPORT_RANGE_PX:
		return {"ok": false, "reason": "out_of_support_range", "distance": _dist}
	_esc["gathered"] = true
	_esc["accompanied"] = true
	_esc["checkpoints_verified"] = int(_esc.get("checkpoints_verified", 0)) + 1
	_esc["status"] = "active"
	return {"ok": true, "distance": _dist, "checkpoints": int(_esc["checkpoints_verified"])}


static func record_escort_checkpoint(
	_state: Dictionary, _escort_id: String, _escort_pos: Vector2, _convoy_pos: Vector2, _reachable: bool = true
) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("escorts", {}).has(_escort_id):
		return {"ok": false, "reason": "escort_not_found"}
	var _esc: Dictionary = _s4["escorts"][_escort_id]
	if not bool(_esc.get("gathered", false)) or bool(_esc.get("abandoned", false)):
		return {"ok": false, "reason": "not_gathered_or_abandoned"}
	var _dist: float = _escort_pos.distance_to(_convoy_pos)
	if not _reachable or _dist > ESCORT_SUPPORT_RANGE_PX:
		return {"ok": false, "reason": "outside_support_range", "distance": _dist}
	_esc["accompanied"] = true
	_esc["checkpoints_verified"] = int(_esc.get("checkpoints_verified", 0)) + 1
	return {"ok": true, "distance": _dist, "checkpoints": int(_esc["checkpoints_verified"])}


static func mark_escort_abandoned(_state: Dictionary, _escort_id: String) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("escorts", {}).has(_escort_id):
		return {"ok": false, "reason": "escort_not_found"}
	var _esc: Dictionary = _s4["escorts"][_escort_id]
	_esc["abandoned"] = true
	_esc["accompanied"] = false
	return {"ok": true}


# 取消护运约：未集合及时取消 → 0 付全退 48；雇主单方面半途取消 → 按已完成段落比例支付
static func cancel_escort_contract(
	_state: Dictionary, _escort_id: String, _cancelled_by: String = "escort", _completed_ratio: float = 0.0
) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("escorts", {}).has(_escort_id):
		return {"ok": false, "reason": "escort_not_found"}
	var _esc: Dictionary = _s4["escorts"][_escort_id]
	if bool(_esc.get("settled", false)):
		return {"ok": true, "already_settled": true, "payout": int(_esc["payout_total"]), "refund": int(_esc["refund_total"])}

	var _payout: int = 0
	var _refund: int = 0
	var _pay_ratio: float = clampf(_completed_ratio, 0.0, 1.0) if (_cancelled_by == "employer" and bool(_esc.get("gathered", false))) else 0.0
	for _o in _esc["owners"]:
		var _res: int = int(_o["reserved"])
		var _pay: int = int(floor(float(int(_o["companion_fee"])) * _pay_ratio))
		var _ref: int = _res - _pay
		_settle_single_owner_escort_payment(_state, _esc, str(_o["owner_id"]), _res, _pay)
		_payout += _pay
		_refund += _ref

	_esc["payout_total"] = _payout
	_esc["refund_total"] = _refund
	_clear_map_mark(_esc)
	_esc["settled"] = true
	_esc["status"] = "cancelled"
	_esc["settle_reason"] = "cancelled_by_" + _cancelled_by
	_append_history(_s4, {"type": "escort", "id": _escort_id, "payout": _payout, "refund": _refund, "reason": _esc["settle_reason"]})
	return {"ok": true, "payout": _payout, "refund": _refund, "reason": _esc["settle_reason"]}


# 正式交割护运报酬（必须绑定指定 team_uid + shipment_id；支持全到48/少1匹40/绕路36/误期24/未同行0；严格幂等！）
static func settle_escort_delivery(
	_state: Dictionary, _escort_id: String, _arrival_info: Dictionary
) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("escorts", {}).has(_escort_id):
		return {"ok": false, "reason": "escort_not_found"}
	var _esc: Dictionary = _s4["escorts"][_escort_id]
	if bool(_esc.get("settled", false)):
		return {
			"ok": true,
			"already_settled": true,
			"payout": int(_esc["payout_total"]),
			"refund": int(_esc["refund_total"]),
		}

	# 严禁同城另一支无关队伍交货冒领！
	var _arr_team: String = str(_arrival_info.get("team_uid", ""))
	if _arr_team != "" and _arr_team != str(_esc["team_uid"]):
		return {"ok": false, "reason": "wrong_team_uid", "payout": 0}
	var _arr_loc: String = str(_arrival_info.get("location_code", _esc["dest_loc"]))
	if _arr_loc != str(_esc["dest_loc"]):
		return {"ok": false, "reason": "wrong_destination", "payout": 0}

	var _day: int = int(_arrival_info.get("day", int(_state.get("last_sim_day", 0))))
	var _on_time: bool = _day <= int(_esc["delivery_deadline_day"])
	var _handoff_ok: bool = bool(_arrival_info.get("escort_at_handoff", true))
	var _genuinely_escorted: bool = bool(_esc.get("gathered", false)) \
		and bool(_esc.get("accompanied", false)) \
		and not bool(_esc.get("abandoned", false)) \
		and _handoff_ok

	# 若责任存在客观争议，留争议款到结算日核销
	if bool(_arrival_info.get("liability_disputed", false)):
		var _verified_part: int = maxi(int(_arrival_info.get("verified_payout", 0)), 0)
		_esc["status"] = "disputed"
		_esc["dispute_escrow"] = int(_esc["total_reserved"])
		_esc["dispute_verified_payout"] = mini(_verified_part, int(_esc["total_reserved"]))
		_esc["dispute_deadline_day"] = maxi(_day + 2, int(_esc["delivery_deadline_day"]) + 2)
		return {
			"ok": true,
			"status": "disputed",
			"dispute_escrow": int(_esc["dispute_escrow"]),
			"dispute_deadline_day": int(_esc["dispute_deadline_day"]),
		}

	# 按每户交付情况逐户核算（买主压价拒收不影响按时交付费！）
	var _delivered_slots: Array = _arrival_info.get("delivered_slots", [])
	var _delivered_count: int = int(_arrival_info.get("delivered_owner_count", -1))
	var _payout: int = 0
	var _refund: int = 0

	for _i in range(_esc["owners"].size()):
		var _o: Dictionary = _esc["owners"][_i]
		var _res: int = int(_o["reserved"])
		var _owner_delivered: bool = false
		if not _delivered_slots.is_empty():
			_owner_delivered = _delivered_slots.has(_i)
		elif _delivered_count >= 0:
			_owner_delivered = _i < _delivered_count
		else:
			_owner_delivered = true

		var _pay: int = 0
		if _genuinely_escorted:
			_pay += int(_o["companion_fee"])
			if _owner_delivered and _on_time:
				_pay += int(_o["ontime_fee"])
				_o["delivered_qty"] = int(_o["qty"])
			elif _owner_delivered:
				_o["delivered_qty"] = int(_o["qty"])
		_pay = mini(_pay, _res)
		var _ref: int = _res - _pay
		_settle_single_owner_escort_payment(_state, _esc, str(_o["owner_id"]), _res, _pay)
		_payout += _pay
		_refund += _ref

	_esc["handoff_verified"] = _genuinely_escorted
	_esc["payout_total"] = _payout
	_esc["refund_total"] = _refund
	_clear_map_mark(_esc)
	_esc["settled"] = true
	_esc["status"] = "settled"
	_esc["settle_reason"] = "settled_ontime" if (_genuinely_escorted and _on_time) else ("settled_late" if _genuinely_escorted else "forfeited_not_escorted")

	# 若是独立佣兵团承接，登记履约记录以驱动老客户后续包路/续约
	var _party: String = str(_esc.get("escort_party", "player"))
	if _party != "player" and _s4["corps"].has(_party):
		var _cp: Dictionary = _s4["corps"][_party]
		_cp["history"].append({
			"day": _day, "type": "escort", "escort_id": _escort_id,
			"origin": _esc["origin_loc"], "dest": _esc["dest_loc"],
			"payout": _payout, "on_time": _on_time, "success": _genuinely_escorted and _payout > 0,
		})
		if _cp["history"].size() > 8:
			_cp["history"].remove_at(0)

	_append_history(_s4, {"type": "escort", "id": _escort_id, "payout": _payout, "refund": _refund, "reason": _esc["settle_reason"]})
	return {
		"ok": true,
		"already_settled": false,
		"payout": _payout,
		"refund": _refund,
		"on_time": _on_time,
		"genuinely_escorted": _genuinely_escorted,
		"reason": _esc["settle_reason"],
	}


static func resolve_escort_dispute(_state: Dictionary, _escort_id: String, _verified_payout: int = -1) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("escorts", {}).has(_escort_id):
		return {"ok": false, "reason": "escort_not_found"}
	var _esc: Dictionary = _s4["escorts"][_escort_id]
	if str(_esc.get("status", "")) != "disputed" or bool(_esc.get("settled", false)):
		return {"ok": false, "reason": "not_disputed"}

	var _pay_left: int = _verified_payout if _verified_payout >= 0 else int(_esc.get("dispute_verified_payout", 0))
	var _payout: int = 0
	var _refund: int = 0
	for _o in _esc["owners"]:
		var _res: int = int(_o["reserved"])
		var _pay: int = mini(_res, maxi(_pay_left, 0))
		_pay_left -= _pay
		_settle_single_owner_escort_payment(_state, _esc, str(_o["owner_id"]), _res, _pay)
		_payout += _pay
		_refund += (_res - _pay)

	_esc["dispute_escrow"] = 0
	_esc["payout_total"] = _payout
	_esc["refund_total"] = _refund
	_clear_map_mark(_esc)
	_esc["settled"] = true
	_esc["status"] = "settled"
	_esc["settle_reason"] = "dispute_resolved"
	_append_history(_s4, {"type": "escort_dispute", "id": _escort_id, "payout": _payout, "refund": _refund})
	return {"ok": true, "payout": _payout, "refund": _refund}


static func _settle_single_owner_escort_payment(
	_state: Dictionary, _esc: Dictionary, _owner_id: String, _reserved_amt: int, _pay_amt: int
) -> void:
	_release_actor_cash(_state, _owner_id, _reserved_amt)
	if _pay_amt <= 0:
		return
	var _actors: Dictionary = _state.get("actors", {})
	if not _actors.has(_owner_id):
		return
	var _owner: Dictionary = _actors[_owner_id]
	var _actual: int = mini(_pay_amt, maxi(int(_owner.get("cash", 0)), 0))
	if _actual <= 0:
		return
	_owner["cash"] = int(_owner["cash"]) - _actual
	var _party: String = str(_esc.get("escort_party", "player"))
	if _party == "player":
		WSData.update_money(_actual, true)
		EconomyUtils.record_income(_actual, EconomyConstants.CATEGORY_OTHER_INCOME)
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) - _actual
	else:
		var _s4: Dictionary = ensure_stage4_state(_state)
		if _s4["corps"].has(_party):
			_s4["corps"][_party]["treasury_cash"] = int(_s4["corps"][_party].get("treasury_cash", 0)) + _actual
		else:
			_s4["merc_wallets"][_party] = int(_s4["merc_wallets"].get(_party, 0)) + _actual


# 只有绑定货批的实车可以记录同行。导航路径也要在支援距离内，隔水直线相近不算。
static func _in_support(player: MWTeam, convoy: MWTeam) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(convoy) or not player.is_inside_tree() or not convoy.is_inside_tree():
		return false
	var start := player.global_position
	var end := convoy.global_position
	if start.distance_to(end) > ESCORT_SUPPORT_RANGE_PX:
		return false
	var nav := player.get_world_2d().navigation_map
	if not nav.is_valid() or NavigationServer2D.map_get_iteration_id(nav) == 0:
		return false
	var path := NavigationServer2D.map_get_path(nav, start, end, true)
	if path.is_empty() or path[0].distance_to(start) > 32 or path[-1].distance_to(end) > 32:
		return false
	var length := start.distance_to(path[0]) + end.distance_to(path[-1])
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	return length <= ESCORT_SUPPORT_RANGE_PX


static func _bound_shipment(team: Dictionary) -> String:
	return str(team.get(P1A.TEAM_DELEGATION_KEY, team.get(P1B.TEAM_CARAVAN_TRIP_KEY, "")))


static func _clear_map_mark(job: Dictionary) -> void:
	var cart: MWTeam = WSData.get_team_node(job.team_uid)
	if is_instance_valid(cart) and _bound_shipment(cart.json) == job.shipment_id:
		cart.mark_escort(false)


static func _notify(text: String) -> void:
	GlobalMessageInterface.add_message({"content": text, "color": MessageConstants.MESSAGE_COLOR_ENUM.COMMON,
		"type": MessageConstants.MESSAGE_TYPE_ENUM.COMMON})


static func track_player_escort(player: MWTeam) -> void:
	var state: Dictionary = WSData.economy_data.get(C.DATA_KEY, {})
	var s4 := get_stage4_readonly(state)
	if s4.is_empty() or not s4.enabled:
		return
	var day := int(WSData.get_system_counter())
	for esc in s4.escorts.values():
		if esc.escort_party != "player" or esc.status not in ["signed", "active"]:
			continue
		var cart: MWTeam = WSData.get_team_node(esc.team_uid)
		if not is_instance_valid(cart) or _bound_shipment(cart.json) != esc.shipment_id:
			continue
		cart.mark_escort(true)
		var pos := cart.global_position
		var target: Vector2 = GlobalLocationData.get_location_point(esc.dest_loc)
		if target == Vector2.ZERO:
			continue
		var remaining := pos.distance_to(target)
		var near := _in_support(player, cart)
		if not esc.gathered:
			var origin: Vector2 = GlobalLocationData.get_location_point(esc.origin_loc)
			var route := target.distance_to(origin)
			# 终点附近不可补签集合，短途按实际路长缩放。
			if not near or remaining < minf(ESCORT_SUPPORT_RANGE_PX, route * 0.4) or player.global_position.distance_to(target) < minf(120.0, route * 0.3):
				continue
			if not record_escort_rendezvous(state, esc.id, player.global_position, pos, day).ok:
				continue
			esc.start_distance = remaining
			esc.start_player = player.global_position
			esc.required_px = remaining * 0.3
			esc.traveled = 0.0
			_notify("已与货车会合，请随车到%s交接。" % C.LOCATION_LABEL.get(esc.dest_loc, esc.dest_loc))
		elif near:
			if not esc.has("start_player"):
				esc.start_player = player.global_position
				esc.start_distance = remaining
				esc.required_px = remaining * 0.3
			# 取两队同步接近终点的路段，原地等候或离队后追上不补记中途里程。
			if esc.get("in_range", false):
				var advance := maxf(0, float(esc.last_distance) - remaining)
				esc.traveled = minf(float(esc.start_distance) - remaining, float(esc.get("traveled", 0)) + advance)
			if not esc.get("in_range", true):
				_notify("重新跟上了货车。")
			if float(esc.get("traveled", 0)) >= float(esc.required_px) and player.global_position.distance_to(esc.start_player) >= float(esc.required_px) and esc.checkpoints_verified < 2:
				record_escort_checkpoint(state, esc.id, player.global_position, pos)
				_notify("同行已确认，抵达时请留在货车附近。")
		elif esc.get("in_range", false):
			_notify("货车已离开支援范围，请尽快跟上。")
		esc.in_range = near
		esc.last_distance = remaining


# 真实大地图车队到站 / 遇袭回调联动（只匹配绑定该 team_uid 的护运约）
static func on_world_convoy_arrival(_state: Dictionary, _location_code: String, _team_json: Dictionary) -> void:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if _s4.is_empty():
		return
	var _tuid: String = str(_team_json.get("uid", ""))
	if _tuid == "":
		return
	for _eid: String in _s4["escorts"].keys():
		var _esc: Dictionary = _s4["escorts"][_eid]
		if bool(_esc.get("settled", false)):
			continue
		if str(_esc.get("team_uid", "")) == _tuid and str(_esc.get("dest_loc", "")) == _location_code:
			if _bound_shipment(_team_json) != _esc.shipment_id:
				continue
			var player_job: bool = _esc.escort_party == "player"
			var handoff := true
			if player_job:
				var cart: MWTeam = WSData.get_team_node(_tuid)
				handoff = _esc.checkpoints_verified >= 2 and _in_support(WSData.get_player_team_node(), cart)
				if handoff:
					var distance := float(_esc.start_distance) - cart.global_position.distance_to(GlobalLocationData.get_location_point(_location_code))
					handoff = float(_esc.traveled) >= distance * 0.6
			var result := settle_escort_delivery(_state, _eid, {
				"team_uid": _tuid, "location_code": _location_code,
				"day": int(WSData.get_system_counter()), "escort_at_handoff": handoff,
			})
			if player_job and result.get("ok", false):
				if _esc.payout_total > 0:
					_notify("货车已交接，护运收入 %d 德里。" % _esc.payout_total)
				else:
					_notify("护运未收款，%s。" % ("途中未确认同行" if _esc.checkpoints_verified < 2 else "跟车路程不足或到站未靠近"))


static func on_world_convoy_raided(_state: Dictionary, _team_json: Dictionary, _delivered_owner_count: int = 0) -> void:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if _s4.is_empty():
		return
	var _tuid: String = str(_team_json.get("uid", ""))
	if _tuid == "":
		return
	for _eid: String in _s4["escorts"].keys():
		var _esc: Dictionary = _s4["escorts"][_eid]
		if bool(_esc.get("settled", false)):
			continue
		if str(_esc.get("team_uid", "")) == _tuid:
			_esc["battles_fought"] = int(_esc.get("battles_fought", 0)) + 1
			if _delivered_owner_count == 0 and bool(_team_json.get("convoy_destroyed", false)):
				settle_escort_delivery(_state, _eid, {
					"team_uid": _tuid,
					"location_code": str(_esc["dest_loc"]),
					"day": int(_state.get("last_sim_day", 0)),
					"delivered_owner_count": 0,
					"escort_at_handoff": bool(_esc.get("accompanied", false)),
				})


# ==================================================================
# 3. 队长续约、合包路线与独立佣兵团（整团档期/争雇/富商代雇/军约）
# ==================================================================

# 根据真实历史生成队长续约台词与可选方案（缺哪项事实就绝不讲哪句！）
static func evaluate_captain_continuation(_state: Dictionary, _contract_id: String, _employer_id: String = C.ACTOR_LIGHT_VILLAGE) -> Dictionary:
	var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
	if _contract.is_empty():
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT}
	var _alive: int = EconomyHireUtils.count_contract_soldiers(_contract_id)
	var _waited: bool = bool(_contract.get(CONTRACT_FIELD_WAITED_WOUNDED, false))
	var _wounded_survived: bool = _waited and _alive > 0
	var _emp_cash: int = _get_actor_spendable_cash(_state, _employer_id)
	var _emp_stock: int = 0
	if _state.get("actors", {}).has(_employer_id):
		_emp_stock = int(_state["actors"][_employer_id].get("stock", {}).get(C.GOODS_LINEN, 0))
	var _employer_ready: bool = _emp_cash >= 32 and _emp_stock >= 1

	var _lines: Array = []
	if _wounded_survived:
		_lines.append("上回你肯停下来等伤员，弟兄们都活着回来了，我还愿跟你走。")
	if _employer_ready:
		_lines.append("织户那边还有新布要出，想包下我们下两趟。")
		_lines.append("你要是也走这条路，何必一个人出全饷？")
	if _lines.is_empty():
		_lines.append("雇期快到了，接下来怎么打算？")

	return {
		"ok": true,
		"contract_id": _contract_id,
		"alive_count": _alive,
		"facts": {
			"waited_for_wounded": _waited,
			"wounded_survived": _wounded_survived,
			"employer_ready": _employer_ready,
		},
		"dialogue_lines": _lines,
		"top_options": ["接着走", "谈别的活", "这次结清"],
		"can_cosponsor_package": _alive > 0 and _employer_ready and is_enabled(_state),
	}


# 将主队的一份佣兵合同整班转建为独立佣兵团（人、伤员、余粮、钱只转移一次，绝不同时存在于主队和团里！）
static func establish_corps_from_contract(
	_state: Dictionary, _contract_id: String, _opts: Dictionary = {}
) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage4_disabled"}
	var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
	if _contract.is_empty():
		return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT}

	var _team: Array = WSData.get_player_team_simple_json_list()
	var _moved_members: Array = []
	var _idx: int = _team.size() - 1
	while _idx >= 0:
		var _sj = _team[_idx]
		if _sj is Dictionary and str(_sj.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) == _contract_id:
			var _mcopy: Dictionary = {
				"member_uid": str(_sj.get(SOLDIER_FIELD_MEMBER_UID, CommonUtils.generate_uuid("merc_m_"))),
				"soldier_uid": str(_sj.get("uid", "")),
				"hp_percent": float(_sj.get("hp_percent", 100.0)),
			}
			_moved_members.append(_mcopy)
			_team.remove_at(_idx)
		_idx -= 1

	if _moved_members.is_empty():
		return {"ok": false, "reason": "no_members_to_transfer"}

	# 清理主队合同，确保绝不会再从主队收第二份军饷
	EconomyHireUtils._erase_contract(_contract_id)
	EconomyHireUtils._refresh_team()

	var _seed_cash: int = maxi(int(_opts.get("seed_cash", 0)), 0)
	if _seed_cash > 0:
		if WSData.get_player_money() < _seed_cash or not WSData.update_money(-_seed_cash, true):
			_seed_cash = 0
		else:
			EconomyUtils.record_spend(_seed_cash, EconomyConstants.CATEGORY_OTHER_SPEND)
			_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _seed_cash

	var _s4: Dictionary = ensure_stage4_state(_state)
	var _corps_id: String = _next_id(_s4, "s4_corps")
	var _home_loc: String = str(_opts.get("home_loc", C.LOC_DELA))
	var _daily_wage: int = maxi(int(_opts.get("daily_wage", _moved_members.size() * 2)), 1)
	var _corps: Dictionary = {
		"id": _corps_id,
		"captain_uid": str(_opts.get("captain_uid", "captain_" + _corps_id)),
		"captain_name": str(_opts.get("captain_name", "老队长·" + str(_contract.get(EconomyHireConstants.CONTRACT_NAME, "护卫队")))),
		"soldier_uid": str(_contract.get(EconomyHireConstants.CONTRACT_SOLDIER_UID, "wild_soldier_0010")),
		"role": str(MERC_TO_REGULAR_REF.get(str(_contract.get(EconomyHireConstants.CONTRACT_SOLDIER_UID, "")), {}).get("role", "infantry")),
		"home_loc": _home_loc,
		"current_loc": _home_loc,
		"members": _moved_members,
		"wounded_count": int(_opts.get("wounded_count", 0)),
		"food_points": maxf(float(_opts.get("food_points", float(_moved_members.size()) * 2.0)), 0.0),
		"treasury_cash": _seed_cash,
		"daily_wage": _daily_wage,
		"unpaid_owed": 0,
		"rest_until_day": int(_state.get("last_sim_day", 0)),
		"status": "idle", # idle / booked / on_duty / resting / grace_unpaid / withdrawn / disbanded
		"active_mission_id": "",
		"accept_new_blocked": false,
		"schedule": [],   # [{mission_id, start_day, end_day, employer_id, label}]
		"history": [],
		"coaches_busy": 0,
		"source_contract_id": _contract_id,
	}
	_s4["corps"][_corps_id] = _corps
	return {"ok": true, "corps": _corps, "transferred_members": _moved_members.size()}


# 直接注册独立佣兵团（世界既有驻地佣兵团，如步卒/骑队/老兵守仓团，供多雇主竞标与军约使用）
static func register_independent_corps(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage4_disabled"}
	var _s4: Dictionary = ensure_stage4_state(_state)
	var _corps_id: String = str(_spec.get("id", ""))
	if _corps_id == "":
		_corps_id = _next_id(_s4, "s4_corps")
	if _s4["corps"].has(_corps_id):
		return {"ok": true, "corps": _s4["corps"][_corps_id], "existed": true}

	var _count: int = maxi(int(_spec.get("member_count", 4)), 1)
	var _suid: String = str(_spec.get("soldier_uid", "wild_soldier_0010"))
	var _members: Array = []
	for _i in range(_count):
		_members.append({"member_uid": "%s_m%d" % [_corps_id, _i + 1], "soldier_uid": _suid, "hp_percent": 100.0})

	# 启动资金必须从真实主体实扣（未指定来源时默认从驻地主账户划拨，绝不凭空造钱！）
	var _seed_cash: int = maxi(int(_spec.get("treasury_cash", 0)), 0)
	var _home_loc: String = str(_spec.get("home_loc", C.LOC_DELA))
	var _fund_src: String = str(_spec.get("fund_source_actor", ""))
	if _fund_src == "":
		_fund_src = str(C.NODE_PRIMARY_ACTOR.get(_home_loc, ""))
	if _seed_cash > 0:
		if _fund_src != "" and _state.get("actors", {}).has(_fund_src):
			var _avail: int = _get_actor_spendable_cash(_state, _fund_src)
			_seed_cash = mini(_seed_cash, _avail)
			_state["actors"][_fund_src]["cash"] = int(_state["actors"][_fund_src]["cash"]) - _seed_cash
		else:
			_seed_cash = 0

	var _corps: Dictionary = {
		"id": _corps_id,
		"captain_uid": str(_spec.get("captain_uid", "cap_" + _corps_id)),
		"captain_name": str(_spec.get("captain_name", "独立佣兵团")),
		"soldier_uid": _suid,
		"role": str(_spec.get("role", MERC_TO_REGULAR_REF.get(_suid, {}).get("role", "infantry"))),
		"home_loc": _home_loc,
		"current_loc": str(_spec.get("current_loc", _home_loc)),
		"members": _members,
		"wounded_count": maxi(int(_spec.get("wounded_count", 0)), 0),
		"food_points": maxf(float(_spec.get("food_points", float(_count) * 2.0)), 0.0),
		"treasury_cash": _seed_cash,
		"daily_wage": maxi(int(_spec.get("daily_wage", _count * 2)), 1),
		"unpaid_owed": 0,
		"rest_until_day": int(_spec.get("rest_until_day", int(_state.get("last_sim_day", 0)))),
		"status": "idle",
		"active_mission_id": "",
		"accept_new_blocked": false,
		"schedule": [],
		"history": [],
		"coaches_busy": 0,
		"queue_order": int(_spec.get("queue_order", _s4["corps"].size() + 1)),
	}
	_s4["corps"][_corps_id] = _corps
	return {"ok": true, "corps": _corps, "existed": false}


# 检查独立团在 [start_day, end_day] 区间是否空闲（同一时段一队只能有一个去处！）
static func is_corps_available(_state: Dictionary, _corps_id: String, _start_day: int, _end_day: int) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("corps", {}).has(_corps_id):
		return {"available": false, "reason": "corps_not_found"}
	var _cp: Dictionary = _s4["corps"][_corps_id]
	if str(_cp.get("status", "")) in ["disbanded", "grace_unpaid"] or bool(_cp.get("accept_new_blocked", false)):
		return {"available": false, "reason": "corps_blocked_or_unpaid"}
	if (_cp.get("members", []) as Array).size() <= int(_cp.get("wounded_count", 0)):
		return {"available": false, "reason": "no_fit_members"}
	if _start_day < int(_cp.get("rest_until_day", 0)):
		return {"available": false, "reason": "corps_resting"}
	for _slot in _cp.get("schedule", []):
		if not (_slot is Dictionary):
			continue
		var _s0: int = int(_slot.get("start_day", 0))
		var _e0: int = int(_slot.get("end_day", 0))
		if _start_day <= _e0 and _end_day >= _s0:
			return {
				"available": false,
				"reason": "schedule_conflict",
				"conflict_mission_id": str(_slot.get("mission_id", "")),
				"conflict_employer_id": str(_slot.get("employer_id", "")),
			}
	return {"available": true, "reason": "ok"}


# 多雇主争同一独立团档期：按履约/总价/可行性确定性排定，条件相近按 queue_order，读档绝不重抽！
static func compete_for_corps_slot(_state: Dictionary, _corps_id: String, _bids: Array) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("corps", {}).has(_corps_id):
		return {"ok": false, "reason": "corps_not_found"}
	var _cp: Dictionary = _s4["corps"][_corps_id]
	if _bids.is_empty():
		return {"ok": false, "reason": "no_bids"}

	var _valid: Array = []
	for _i in range(_bids.size()):
		var _b: Dictionary = _bids[_i]
		var _sd: int = int(_b.get("start_day", 0))
		var _ed: int = int(_b.get("end_day", _sd + 1))
		var _avail: Dictionary = is_corps_available(_state, _corps_id, _sd, _ed)
		if not bool(_avail["available"]):
			continue
		var _net_offer: int = int(_b.get("offer_fee", 0)) - int(_b.get("estimated_cost", 0))
		if _net_offer < 0:
			continue
		_valid.append({
			"idx": _i,
			"employer_id": str(_b.get("employer_id", "")),
			"offer_fee": int(_b.get("offer_fee", 0)),
			"net_offer": _net_offer,
			"start_day": _sd,
			"end_day": _ed,
			"queue_order": int(_b.get("queue_order", _i)),
			"bid": _b,
		})
	if _valid.is_empty():
		return {"ok": false, "reason": "no_viable_bid"}

	_valid.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["net_offer"]) != int(b["net_offer"]):
			return int(a["net_offer"]) > int(b["net_offer"])
		if int(a["queue_order"]) != int(b["queue_order"]):
			return int(a["queue_order"]) < int(b["queue_order"])
		return str(a["employer_id"]) < str(b["employer_id"])
	)
	return {
		"ok": true,
		"winner": _valid[0],
		"corps_id": _corps_id,
		"candidates_count": _valid.size(),
		"corps_name": str(_cp["captain_name"]),
	}


# 合包路线（玩家 + 多家货主共同包下独立团两趟）：
#   - 区分“预付款抵自有护费”与“纯垫款（仅按实际回款取回本金）”，严禁既全额报销又领全部护费！
#   - 第二趟没人出货则释放档期！
static func create_cosponsored_route_package(_state: Dictionary, _corps_id: String, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage4_disabled"}
	var _s4: Dictionary = ensure_stage4_state(_state)
	if not _s4["corps"].has(_corps_id):
		return {"ok": false, "reason": "corps_not_found"}
	var _start_day: int = int(_spec.get("start_day", int(_state.get("last_sim_day", 0)) + 1))
	var _trips: int = maxi(int(_spec.get("trip_count", 2)), 1)
	var _days_per_trip: int = maxi(int(_spec.get("days_per_trip", 2)), 1)
	var _end_day: int = _start_day + _trips * _days_per_trip - 1
	var _avail: Dictionary = is_corps_available(_state, _corps_id, _start_day, _end_day)
	if not bool(_avail["available"]):
		return {"ok": false, "reason": str(_avail["reason"]), "detail": _avail}

	var _pkg_id: String = _next_id(_s4, "s4_pkg")
	var _player_mode: String = str(_spec.get("player_mode", "offset_own_fee")) # "offset_own_fee" | "working_capital_loan"
	var _player_advance: int = maxi(int(_spec.get("player_advance", 0)), 0)
	if _player_advance > 0:
		if WSData.get_player_money() < _player_advance or not WSData.update_money(-_player_advance, true):
			return {"ok": false, "reason": "player_insufficient_cash"}
		EconomyUtils.record_spend(_player_advance, EconomyConstants.CATEGORY_OTHER_SPEND)
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _player_advance
		_s4["corps"][_corps_id]["treasury_cash"] = int(_s4["corps"][_corps_id].get("treasury_cash", 0)) + _player_advance

	var _pkg: Dictionary = {
		"id": _pkg_id,
		"corps_id": _corps_id,
		"primary_employer_id": str(_spec.get("primary_employer_id", C.ACTOR_LIGHT_VILLAGE)),
		"trip_count": _trips,
		"trips_completed": 0,
		"fee_per_trip": maxi(int(_spec.get("fee_per_trip", 48)), 1),
		"player_mode": _player_mode,
		"player_advance": _player_advance,
		"player_repaid": 0,
		"start_day": _start_day,
		"end_day": _end_day,
		"status": "active",
	}
	_s4["packages"][_pkg_id] = _pkg
	_s4["corps"][_corps_id]["schedule"].append({
		"mission_id": _pkg_id,
		"start_day": _start_day,
		"end_day": _end_day,
		"employer_id": str(_pkg["primary_employer_id"]),
		"label": "合包商路(%d趟)" % _trips,
	})
	_s4["corps"][_corps_id]["status"] = "booked"
	return {"ok": true, "package": _pkg}


static func settle_package_trip(_state: Dictionary, _pkg_id: String, _has_cargo: bool, _actual_proceeds: int = 0) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("packages", {}).has(_pkg_id):
		return {"ok": false, "reason": "package_not_found"}
	var _pkg: Dictionary = _s4["packages"][_pkg_id]
	if str(_pkg["status"]) != "active":
		return {"ok": false, "reason": "package_closed"}
	var _cp: Dictionary = _s4["corps"][str(_pkg["corps_id"])]

	if not _has_cargo:
		# 第二趟没人出货：立即释放剩余档期，不白占团期！
		_release_corps_schedule_slot(_cp, _pkg_id)
		_pkg["status"] = "released_no_cargo"
		return {"ok": true, "released_slot": true, "player_repaid_now": 0}

	_pkg["trips_completed"] = int(_pkg["trips_completed"]) + 1
	var _repaid_now: int = 0
	if str(_pkg["player_mode"]) == "working_capital_loan":
		# 纯垫款只按实际回款取回本金（上限 = 未还本金），绝不既全额报销又领全部护费
		var _unpaid_principal: int = maxi(int(_pkg["player_advance"]) - int(_pkg["player_repaid"]), 0)
		_repaid_now = mini(mini(_unpaid_principal, maxi(_actual_proceeds, 0)), int(_cp.get("treasury_cash", 0)))
		if _repaid_now > 0:
			_cp["treasury_cash"] = int(_cp["treasury_cash"]) - _repaid_now
			WSData.update_money(_repaid_now, true)
			EconomyUtils.record_income(_repaid_now, EconomyConstants.CATEGORY_OTHER_INCOME)
			_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) - _repaid_now
			_pkg["player_repaid"] = int(_pkg["player_repaid"]) + _repaid_now

	if int(_pkg["trips_completed"]) >= int(_pkg["trip_count"]):
		_release_corps_schedule_slot(_cp, _pkg_id)
		_pkg["status"] = "completed"
	return {
		"ok": true,
		"released_slot": str(_pkg["status"]) != "active",
		"trips_completed": int(_pkg["trips_completed"]),
		"player_repaid_now": _repaid_now,
		"player_total_repaid": int(_pkg["player_repaid"]),
	}


# 改约 / 换防：若目标独立团已有档期，新雇主必须先取得原雇主明确同意（如玩家替班且织户同意），否则严禁抢单！
static func request_schedule_reassignment(
	_state: Dictionary, _corps_id: String, _existing_mission_id: String,
	_original_employer_consent: bool, _replacement_escort_id: String = ""
) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("corps", {}).has(_corps_id):
		return {"ok": false, "reason": "corps_not_found"}
	if not _original_employer_consent:
		return {"ok": false, "reason": "original_employer_consent_required"}
	var _cp: Dictionary = _s4["corps"][_corps_id]
	var _found: bool = _release_corps_schedule_slot(_cp, _existing_mission_id)
	if not _found:
		return {"ok": false, "reason": "slot_not_found"}
	if _s4["packages"].has(_existing_mission_id):
		_s4["packages"][_existing_mission_id]["status"] = "reassigned"
		_s4["packages"][_existing_mission_id]["replacement"] = _replacement_escort_id
	if _s4["missions"].has(_existing_mission_id):
		_s4["missions"][_existing_mission_id]["status"] = "reassigned"
	return {"ok": true, "corps_id": _corps_id, "released_mission_id": _existing_mission_id, "replacement": _replacement_escort_id}


static func _release_corps_schedule_slot(_cp: Dictionary, _mission_id: String) -> bool:
	var _sched: Array = _cp.get("schedule", [])
	var _removed: bool = false
	var _i: int = _sched.size() - 1
	while _i >= 0:
		if _sched[_i] is Dictionary and str(_sched[_i].get("mission_id", "")) == _mission_id:
			_sched.remove_at(_i)
			_removed = true
		_i -= 1
	if str(_cp.get("active_mission_id", "")) == _mission_id:
		_cp["active_mission_id"] = ""
	if _sched.is_empty() and str(_cp.get("status", "")) in ["booked", "on_duty"]:
		_cp["status"] = "idle"
	return _removed


# 整团任务 / 军约（支持领主、城库、富商代雇、玩家）：
#   - 显式分列 payer_id（出资人）、beneficiary_id（受益方）、commander_id（唯一指挥者）
#   - 富商代雇须 beneficiary_agreed == true，且出资绝不转移盟军所有权
#   - 封存伤亡抚恤金 indemnity_escrow（核清伤亡前绝不可挪作续约！）
static func create_military_contract(_state: Dictionary, _corps_id: String, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage4_disabled"}
	var _s4: Dictionary = ensure_stage4_state(_state)
	if not _s4["corps"].has(_corps_id):
		return {"ok": false, "reason": "corps_not_found"}
	var _cp: Dictionary = _s4["corps"][_corps_id]

	var _payer_id: String = str(_spec.get("payer_id", ""))
	var _beneficiary_id: String = str(_spec.get("beneficiary_id", _payer_id))
	var _commander_id: String = str(_spec.get("commander_id", _beneficiary_id))
	if _payer_id == "" or _commander_id == "":
		return {"ok": false, "reason": "missing_payer_or_commander"}
	if _beneficiary_id != _payer_id and not bool(_spec.get("beneficiary_agreed", false)):
		return {"ok": false, "reason": "beneficiary_consent_required"}

	var _today: int = int(_spec.get("today", int(_state.get("last_sim_day", 0))))
	var _start_day: int = int(_spec.get("start_day", _today))
	var _periods: int = maxi(int(_spec.get("periods", 2)), 1)
	var _days_per_period: int = maxi(int(_spec.get("days_per_period", 10)), 1)
	var _deadline_day: int = int(_spec.get("deadline_day", _start_day + _periods * _days_per_period))

	var _avail: Dictionary = is_corps_available(_state, _corps_id, _start_day, _deadline_day)
	if not bool(_avail["available"]):
		return {"ok": false, "reason": str(_avail["reason"]), "detail": _avail}

	var _mob_fee: int = maxi(int(_spec.get("mobilization_fee", 100)), 0)
	var _period_fee: int = maxi(int(_spec.get("period_fee", 200)), 0)
	var _indemnity: int = maxi(int(_spec.get("indemnity_escrow", 100)), 0)
	var _upfront_periods: int = clampi(int(_spec.get("upfront_periods", _periods)), 0, _periods)
	var _total_needed: int = _mob_fee + _period_fee * _upfront_periods + _indemnity

	if not _deduct_payer_cash(_state, _payer_id, _total_needed):
		return {"ok": false, "reason": "payer_insufficient_cash", "required": _total_needed}

	# 集结费和预付期费进入独立团金库；伤亡抚恤金进入独立封存 escrow，绝不与自由余额混用
	_cp["treasury_cash"] = int(_cp.get("treasury_cash", 0)) + _mob_fee + _period_fee * _upfront_periods

	var _mid: String = _next_id(_s4, "s4_mil")
	var _mission: Dictionary = {
		"id": _mid,
		"corps_id": _corps_id,
		"mission_type": str(_spec.get("mission_type", "garrison_defense")),
		"payer_id": _payer_id,
		"beneficiary_id": _beneficiary_id,
		"commander_id": _commander_id,
		"ownership_transferred": false, # 富商出钱绝不夺盟军所有权！
		"target_loc": str(_spec.get("target_loc", C.LOC_DELA)),
		"rendezvous_loc": str(_spec.get("rendezvous_loc", str(_spec.get("target_loc", C.LOC_DELA)))),
		"start_day": _start_day,
		"deadline_day": _deadline_day,
		"days_per_period": _days_per_period,
		"periods_total": _periods,
		"periods_paid": _upfront_periods,
		"mobilization_fee": _mob_fee,
		"period_fee": _period_fee,
		"indemnity_escrow": _indemnity,
		"indemnity_settled": false,
		"supply_provider": str(_spec.get("supply_provider", _beneficiary_id)),
		"withdrawal_terms": str(_spec.get("withdrawal_terms", "欠饷先拒新约，宽限2天守原阵地后交接撤离")),
		"grace_days": maxi(int(_spec.get("grace_days", 2)), 1),
		"grace_days_used": 0,
		"unpaid_periods": 0,
		"status": "on_duty", # on_duty / grace_unpaid / withdrawn / completed / reassigned
	}
	_s4["missions"][_mid] = _mission
	_cp["active_mission_id"] = _mid
	_cp["status"] = "on_duty"
	_cp["current_loc"] = str(_mission["target_loc"])
	_cp["schedule"].append({
		"mission_id": _mid,
		"start_day": _start_day,
		"end_day": _deadline_day,
		"employer_id": _beneficiary_id,
		"label": str(_spec.get("label", "军约驻防")),
	})
	return {"ok": true, "mission": _mission, "total_committed": _total_needed}


# 军约续期（严格禁止挪用伤亡抚恤封存款 indemnity_escrow！）
static func renew_military_contract(
	_state: Dictionary, _mission_id: String, _add_periods: int = 1, _bridge_loan_payer: String = ""
) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("missions", {}).has(_mission_id):
		return {"ok": false, "reason": "mission_not_found"}
	var _m: Dictionary = _s4["missions"][_mission_id]
	if str(_m["status"]) not in ["on_duty", "grace_unpaid"]:
		return {"ok": false, "reason": "mission_not_active"}

	var _add_p: int = maxi(_add_periods, 1)
	var _cost: int = int(_m["period_fee"]) * _add_p
	var _payer_id: String = str(_m["payer_id"])
	var _avail: int = _get_payer_available_cash(_state, _payer_id)

	if _avail < _cost:
		var _deficit: int = _cost - _avail
		if _bridge_loan_payer != "" and _get_payer_available_cash(_state, _bridge_loan_payer) >= _deficit:
			if _avail > 0:
				_deduct_payer_cash(_state, _payer_id, _avail)
			_deduct_payer_cash(_state, _bridge_loan_payer, _deficit)
			_m["bridge_loan"] = {
				"lender": _bridge_loan_payer,
				"amount": _deficit,
				"due_day": int(_m["deadline_day"]) + _add_p * int(_m["days_per_period"]) + 10,
				"repaid": false,
			}
		else:
			# 严禁动用 indemnity_escrow！返回精确缺口
			return {
				"ok": false,
				"reason": "insufficient_free_treasury_indemnity_locked",
				"required": _cost,
				"available_free": _avail,
				"deficit": _deficit,
				"indemnity_locked": int(_m["indemnity_escrow"]),
			}
	else:
		_deduct_payer_cash(_state, _payer_id, _cost)

	var _cp: Dictionary = _s4["corps"][str(_m["corps_id"])]
	_cp["treasury_cash"] = int(_cp.get("treasury_cash", 0)) + _cost
	_m["periods_total"] = int(_m["periods_total"]) + _add_p
	_m["periods_paid"] = int(_m["periods_paid"]) + _add_p
	_m["deadline_day"] = int(_m["deadline_day"]) + _add_p * int(_m["days_per_period"])
	_m["status"] = "on_duty"
	_m["grace_days_used"] = 0
	_cp["status"] = "on_duty"
	_cp["accept_new_blocked"] = false
	for _sl in _cp["schedule"]:
		if str(_sl.get("mission_id", "")) == _mission_id:
			_sl["end_day"] = int(_m["deadline_day"])
	return {
		"ok": true,
		"cost": _cost,
		"remaining_free": _get_payer_available_cash(_state, _payer_id),
		"indemnity_still_locked": int(_m["indemnity_escrow"]),
		"new_deadline_day": int(_m["deadline_day"]),
	}


# 军约欠饷三步处置：先拒新约 → 宽限期守原阵地 → 按约交接撤离（绝不临阵切阵营！）
static func handle_military_unpaid_wages(_state: Dictionary, _mission_id: String, _elapsed_grace_days: int = 1) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("missions", {}).has(_mission_id):
		return {"ok": false, "reason": "mission_not_found"}
	var _m: Dictionary = _s4["missions"][_mission_id]
	var _cp: Dictionary = _s4["corps"][str(_m["corps_id"])]

	_m["unpaid_periods"] = int(_m.get("unpaid_periods", 0)) + 1
	_cp["accept_new_blocked"] = true
	var _used: int = int(_m.get("grace_days_used", 0)) + maxi(_elapsed_grace_days, 0)
	_m["grace_days_used"] = _used

	if _used < int(_m.get("grace_days", 2)):
		_m["status"] = "grace_unpaid"
		_cp["status"] = "grace_unpaid"
		return {
			"ok": true,
			"action": "grace_hold_position",
			"accept_new_blocked": true,
			"flipped_faction": false,
			"grace_remaining": int(_m["grace_days"]) - _used,
		}

	# 宽限期满：按约交接撤离，绝不临阵倒戈，且仍保留未清伤亡抚恤封存款待核销
	_m["status"] = "withdrawn"
	_release_corps_schedule_slot(_cp, _mission_id)
	_cp["status"] = "resting"
	_cp["current_loc"] = str(_cp["home_loc"])
	_cp["rest_until_day"] = int(_state.get("last_sim_day", 0)) + 2
	return {
		"ok": true,
		"action": "orderly_handoff_withdraw",
		"accept_new_blocked": true,
		"flipped_faction": false,
		"current_loc": str(_cp["current_loc"]),
	}


# 战后结清抚恤并让独立团回流民用护运市场（伤亡赔付按实际伤亡发给团，剩余退回出资方）
static func settle_military_and_return_to_civilian(
	_state: Dictionary, _mission_id: String, _casualty_indemnity_paid: int = 0
) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("missions", {}).has(_mission_id):
		return {"ok": false, "reason": "mission_not_found"}
	var _m: Dictionary = _s4["missions"][_mission_id]
	if bool(_m.get("indemnity_settled", false)):
		return {"ok": true, "already_settled": true}
	var _cp: Dictionary = _s4["corps"][str(_m["corps_id"])]
	var _esc: int = int(_m.get("indemnity_escrow", 0))
	var _pay_corps: int = clampi(_casualty_indemnity_paid, 0, _esc)
	var _refund_payer: int = _esc - _pay_corps
	if _pay_corps > 0:
		_cp["treasury_cash"] = int(_cp.get("treasury_cash", 0)) + _pay_corps
	if _refund_payer > 0:
		_credit_payer_cash(_state, str(_m["payer_id"]), _refund_payer)

	_m["indemnity_escrow"] = 0
	_m["indemnity_settled"] = true
	if str(_m["status"]) in ["on_duty", "grace_unpaid"]:
		_m["status"] = "completed"
	_release_corps_schedule_slot(_cp, _mission_id)
	_cp["status"] = "idle"
	_cp["accept_new_blocked"] = false
	_cp["current_loc"] = str(_cp["home_loc"])
	_append_history(_s4, {"type": "military", "id": _mission_id, "indemnity_paid": _pay_corps, "indemnity_refunded": _refund_payer})
	return {
		"ok": true,
		"corps_status": str(_cp["status"]),
		"indemnity_paid": _pay_corps,
		"indemnity_refunded": _refund_payer,
	}


# 独立团缺粮保护（绝不因断粮连欠账与伤员一起静默删队！优先当地买粮 → 请求接济 → 返营）
static func handle_corps_food_shortage(_state: Dictionary, _corps_id: String) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("corps", {}).has(_corps_id):
		return {"ok": false, "reason": "corps_not_found"}
	var _cp: Dictionary = _s4["corps"][_corps_id]
	var _loc: String = str(_cp.get("current_loc", _cp["home_loc"]))
	var _seller_id: String = str(C.NODE_PRIMARY_ACTOR.get(_loc, ""))
	if _seller_id != "" and _state.get("actors", {}).has(_seller_id):
		var _seller: Dictionary = _state["actors"][_seller_id]
		var _bread_avail: int = maxi(EconomyStage2MarketUtils.get_sellable_stock(_state, _seller_id, C.GOODS_BREAD) - 2, 0)
		var _price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _loc, C.GOODS_BREAD)
		if _bread_avail >= 1 and int(_cp.get("treasury_cash", 0)) >= _price:
			_cp["treasury_cash"] = int(_cp["treasury_cash"]) - _price
			_seller["cash"] = int(_seller["cash"]) + _price
			_seller["stock"][C.GOODS_BREAD] = int(_seller["stock"][C.GOODS_BREAD]) - 1
			_cp["food_points"] = float(_cp.get("food_points", 0.0)) + P1A.FOOD_POINTS_PER_BREAD
			_state["stats"]["consumed"][C.GOODS_BREAD] = int(_state["stats"]["consumed"].get(C.GOODS_BREAD, 0)) + 1
			return {"ok": true, "action": "bought_local_food", "spent": _price, "deleted": false}

	# 当地无粮或钱不够：返营休整，保留成员、伤员与全部账目，绝不静默删队
	_cp["status"] = "resting"
	_cp["current_loc"] = str(_cp["home_loc"])
	_cp["rest_until_day"] = int(_state.get("last_sim_day", 0)) + 2
	return {"ok": true, "action": "return_to_base_for_supply", "deleted": false}


# 独立团简报（严格对齐《11》第 141 行：只展示「下趟去哪」「还有多少钱」「谁能出发」）
static func get_corps_brief(_state: Dictionary, _corps_id: String) -> Dictionary:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if not _s4.get("corps", {}).has(_corps_id):
		return {}
	var _cp: Dictionary = _s4["corps"][_corps_id]
	var _next_dest: String = "驻守待命（%s）" % str(C.LOCATION_LABEL.get(str(_cp["current_loc"]), str(_cp["current_loc"])))
	if not (_cp.get("schedule", []) as Array).is_empty():
		var _slot: Dictionary = _cp["schedule"][0]
		_next_dest = "%s（第%d–%d天）" % [str(_slot.get("label", "已排期")), int(_slot["start_day"]), int(_slot["end_day"])]
	var _fit: int = maxi((_cp.get("members", []) as Array).size() - int(_cp.get("wounded_count", 0)), 0)
	return {
		"id": _corps_id,
		"captain_name": str(_cp["captain_name"]),
		"next_trip": _next_dest,
		"treasury_cash": int(_cp["treasury_cash"]),
		"fit_members": _fit,
		"total_members": (_cp.get("members", []) as Array).size(),
		"wounded_count": int(_cp.get("wounded_count", 0)),
		"status": str(_cp["status"]),
	}


# ==================================================================
# 4. 玩家布告栏「佣兵护运」页签辅助（基于真实在途/待发货批生成可接护运）
# ==================================================================

static func get_board_escort_offers(_state: Dictionary, _location_code: String) -> Array:
	if not is_enabled(_state):
		return []
	var _res: Array = []
	var _today: int = int(_state.get("last_sim_day", 0))
	var _s4: Dictionary = get_stage4_readonly(_state)

	# 1) 优先匹配当前已有活跃实车（1A 光村委托 / 1B 商队与村运）
	var _p1a: Dictionary = P1A.get_pilot_state_readonly(_state)
	for _did: String in _p1a.get("delegations", {}).keys():
		var _d: Dictionary = _p1a["delegations"][_did]
		if str(_d.get("status", "")) != "outbound":
			continue
		if _location_code != "" and str(_d.get("origin_loc", "")) != _location_code and str(_d.get("dest_loc", "")) != _location_code:
			continue
		if _has_escort_for_shipment(_s4, _did):
			continue
		var _fee: int = mini(16, _get_actor_spendable_cash(_state, C.ACTOR_LIGHT_VILLAGE))
		if _fee < 8:
			continue
		_res.append({
			"shipment_id": _did,
			"team_uid": str(_d.get("team_uid", "")),
			"origin_loc": str(_d.get("origin_loc", C.LOC_LIGHT_VILLAGE)),
			"dest_loc": str(_d.get("dest_loc", C.LOC_DELA)),
			"gather_deadline_day": _today + 1,
			"delivery_deadline_day": maxi(int(_d.get("eta_day", _today + 2)), _today + 1),
			"owners": [{
				"owner_id": C.ACTOR_LIGHT_VILLAGE,
				"goods_uid": str(_d.get("outbound_goods", C.GOODS_LINEN)),
				"qty": int(_d.get("outbound_qty", 1)),
				"companion_fee": _fee / 2,
				"ontime_fee": _fee - (_fee / 2),
			}],
			"max_payout": _fee,
			"label": "护送光村运布队 → 德拉",
		})

	var _p1b: Dictionary = P1B.get_1b_readonly(_state)
	for _tid: String in _p1b.get("caravan_trips", {}).keys():
		var _t: Dictionary = _p1b["caravan_trips"][_tid]
		if str(_t.get("status", "")) != "outbound":
			continue
		if _location_code != "" and str(_t.get("origin_loc", "")) != _location_code and str(_t.get("dest_loc", "")) != _location_code:
			continue
		if _has_escort_for_shipment(_s4, _tid):
			continue
		var _cid: String = str(_t.get("carrier_id", ""))
		var _fee2: int = mini(24, _get_actor_spendable_cash(_state, _cid))
		if _fee2 < 12:
			continue
		_res.append({
			"shipment_id": _tid,
			"team_uid": str(_t.get("team_uid", "")),
			"origin_loc": str(_t.get("origin_loc", "")),
			"dest_loc": str(_t.get("dest_loc", "")),
			"gather_deadline_day": _today + 1,
			"delivery_deadline_day": maxi(int(_t.get("eta_day", _today + 2)), _today + 1),
			"owners": [{
				"owner_id": _cid,
				"goods_uid": str(_t.get("outbound_goods", C.GOODS_LINEN)),
				"qty": int(_t.get("outbound_qty", 1)),
				"companion_fee": _fee2 / 2,
				"ontime_fee": _fee2 - (_fee2 / 2),
			}],
			"max_payout": _fee2,
			"label": "护送%s → %s" % [
				str(C.CARRIER_NAME.get(_cid, _cid)),
				str(C.LOCATION_LABEL.get(str(_t.get("dest_loc", "")), str(_t.get("dest_loc", ""))))
			],
		})
	return _res


static func _has_escort_for_shipment(_s4: Dictionary, _shipment_id: String) -> bool:
	for _eid: String in _s4.get("escorts", {}).keys():
		var _e: Dictionary = _s4["escorts"][_eid]
		if str(_e.get("shipment_id", "")) == _shipment_id and not bool(_e.get("settled", false)):
			return true
	return false


# ==================================================================
# 5. 每日确定性更新、付款方辅助、守恒汇总与存盘压实
# ==================================================================

static func on_daily_tick(_state: Dictionary, _day: int) -> void:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if _s4.is_empty():
		return

	# 路上失联或货车被删除时不能永久占用预留款与唯一接单位置。
	for job in _s4.escorts.values():
		if job.escort_party != "player" or job.status not in ["signed", "active"]:
			continue
		var missed: bool = not job.gathered and _day > job.gather_deadline_day
		var lost: bool = _day > job.delivery_deadline_day + 1 and not P1A._is_team_present_in_world(job.team_uid)
		if missed or lost:
			cancel_escort_contract(_state, job.id, "missed" if missed else "lost")
			_notify("错过护运集合，已退回预留款。" if missed else "货车失联，护运已结束。")

	# 1) 过期争议护运约按已核实部分自动结清，绝不永久锁死预留款
	for _eid: String in _s4["escorts"].keys():
		var _esc: Dictionary = _s4["escorts"][_eid]
		if str(_esc.get("status", "")) == "disputed" and _day >= int(_esc.get("dispute_deadline_day", 0)):
			resolve_escort_dispute(_state, _eid)

	# 2) 独立佣兵团每日口粮与休整更新（严格确定性、无随机数）
	for _cid: String in _s4["corps"].keys():
		var _cp: Dictionary = _s4["corps"][_cid]
		if str(_cp.get("status", "")) == "disbanded":
			continue
		if str(_cp.get("status", "")) == "resting" and _day >= int(_cp.get("rest_until_day", 0)):
			if (_cp.get("schedule", []) as Array).is_empty():
				_cp["status"] = "idle"
		var _m_cnt: int = (_cp.get("members", []) as Array).size()
		if _m_cnt > 0 and str(_cp.get("status", "")) in ["on_duty", "booked"]:
			var _eat: float = float(_m_cnt) * P1A.FOOD_PER_PERSON_PER_DAY
			_cp["food_points"] = maxf(float(_cp.get("food_points", 0.0)) - _eat, 0.0)
			if float(_cp["food_points"]) <= 0.01:
				handle_corps_food_shortage(_state, _cid)

		if _cid == EconomyStage6StateFinanceWarUtils.FRONTIER_CORPS_ID and _cp.status == "on_duty":
			var paid := mini(int(_cp.treasury_cash), int(_cp.daily_wage))
			_cp.treasury_cash -= paid
			var payroll: Dictionary = _s4.merc_wallets
			payroll["frontier_company_wages"] = int(payroll.get("frontier_company_wages", 0)) + paid


static func _get_payer_available_cash(_state: Dictionary, _payer_id: String) -> int:
	if _payer_id == "player":
		return WSData.get_player_money()
	var _p1b: Dictionary = P1B.get_1b_readonly(_state)
	if _p1b.get("lord_supply", {}).has(_payer_id):
		return maxi(int(_p1b["lord_supply"][_payer_id].get("treasury_cash", 0)), 0)
	return EconomyStage6StateFinanceWarUtils._get_actor_spendable_cash(_state, _payer_id)


static func _deduct_payer_cash(_state: Dictionary, _payer_id: String, _amount: int) -> bool:
	if _amount <= 0:
		return true
	if _payer_id == "player":
		if WSData.get_player_money() < _amount or not WSData.update_money(-_amount, true):
			return false
		EconomyUtils.record_spend(_amount, EconomyConstants.CATEGORY_OTHER_SPEND)
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _amount
		return true
	var _p1b: Dictionary = P1B.get_1b_readonly(_state)
	if _p1b.get("lord_supply", {}).has(_payer_id):
		var _ls: Dictionary = _p1b["lord_supply"][_payer_id]
		if int(_ls.get("treasury_cash", 0)) < _amount:
			return false
		_ls["treasury_cash"] = int(_ls["treasury_cash"]) - _amount
		return true
	if EconomyStage6StateFinanceWarUtils.get_stage6_readonly(_state).get("polities", {}).has(_payer_id):
		return EconomyStage6StateFinanceWarUtils._deduct_cash(_state, _payer_id, _amount)
	if _get_actor_spendable_cash(_state, _payer_id) < _amount:
		return false
	_state["actors"][_payer_id]["cash"] = int(_state["actors"][_payer_id]["cash"]) - _amount
	return true


static func _credit_payer_cash(_state: Dictionary, _payer_id: String, _amount: int) -> void:
	if _amount <= 0:
		return
	if _payer_id == "player":
		WSData.update_money(_amount, true)
		EconomyUtils.record_income(_amount, EconomyConstants.CATEGORY_OTHER_INCOME)
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) - _amount
		return
	var _p1b: Dictionary = P1B.get_1b_readonly(_state)
	if _p1b.get("lord_supply", {}).has(_payer_id):
		_p1b["lord_supply"][_payer_id]["treasury_cash"] = int(_p1b["lord_supply"][_payer_id].get("treasury_cash", 0)) + _amount
		return
	if EconomyStage6StateFinanceWarUtils.get_stage6_readonly(_state).get("polities", {}).has(_payer_id):
		EconomyStage6StateFinanceWarUtils._credit_cash(_state, _payer_id, _amount)
		return
	if _state.get("actors", {}).has(_payer_id):
		_state["actors"][_payer_id]["cash"] = int(_state["actors"][_payer_id]["cash"]) + _amount


# 现金守恒汇总（供 EconomyMarketBgUtils.get_total_cash 调用）
# 注意：护运预留款仍在原货主 cash 内（仅增 reserved_cash），绝不重复加第二遍！
# 这里只统计已真实转出进入 merc_wallets / corps.treasury_cash / missions.indemnity_escrow 的资金。
static func get_stage4_extra_cash(_state: Dictionary) -> int:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if _s4.is_empty():
		return 0
	var _sum: int = 0
	for _wid: String in _s4.get("merc_wallets", {}).keys():
		_sum += int(_s4["merc_wallets"][_wid])
	for _cid: String in _s4.get("corps", {}).keys():
		var _cp = _s4["corps"][_cid]
		if _cp is Dictionary:
			_sum += int(_cp.get("treasury_cash", 0))
	for _mid: String in _s4.get("missions", {}).keys():
		var _m = _s4["missions"][_mid]
		if _m is Dictionary:
			_sum += int(_m.get("indemnity_escrow", 0))
	return _sum


static func check_stage4_negatives(_state: Dictionary) -> Array:
	var _neg: Array = []
	var _s4: Dictionary = get_stage4_readonly(_state)
	if _s4.is_empty():
		return _neg
	for _wid: String in _s4.get("merc_wallets", {}).keys():
		if int(_s4["merc_wallets"][_wid]) < 0:
			_neg.append("stage4.merc_wallets." + _wid)
	for _cid: String in _s4.get("corps", {}).keys():
		var _cp: Dictionary = _s4["corps"][_cid]
		if int(_cp.get("treasury_cash", 0)) < 0:
			_neg.append("stage4.corps.%s.treasury_cash" % _cid)
		if float(_cp.get("food_points", 0.0)) < -0.001:
			_neg.append("stage4.corps.%s.food_points" % _cid)
	for _mid: String in _s4.get("missions", {}).keys():
		var _m: Dictionary = _s4["missions"][_mid]
		if int(_m.get("indemnity_escrow", 0)) < 0:
			_neg.append("stage4.missions.%s.indemnity_escrow" % _mid)
	return _neg


# 存盘无损压实：只清理已结清的旧合同/旧任务，绝不删未结、争议、活跃独立团或未清抚恤！
static func compact_stage4_state(_state: Dictionary, _today: int = -1) -> void:
	var _s4: Dictionary = get_stage4_readonly(_state)
	if _s4.is_empty():
		return
	for _eid: String in _s4["escorts"].keys().duplicate():
		var _esc: Dictionary = _s4["escorts"][_eid]
		if bool(_esc.get("settled", false)) and int(_esc.get("dispute_escrow", 0)) == 0:
			_s4["escorts"].erase(_eid)
	for _mid: String in _s4["missions"].keys().duplicate():
		var _m: Dictionary = _s4["missions"][_mid]
		if str(_m.get("status", "")) in ["completed", "reassigned"] and bool(_m.get("indemnity_settled", false)) and int(_m.get("indemnity_escrow", 0)) == 0:
			_s4["missions"].erase(_mid)
	for _pid: String in _s4["packages"].keys().duplicate():
		var _p: Dictionary = _s4["packages"][_pid]
		if str(_p.get("status", "")) in ["completed", "released_no_cargo", "reassigned"]:
			_s4["packages"].erase(_pid)
	var _hist: Array = _s4.get("settled_history", [])
	while _hist.size() > MAX_SETTLED_HISTORY:
		_hist.remove_at(0)
