# 经营支柱 第五阶段：产业经营、地方工程与创造需求
#
# 严格遵循《00B-第二至六阶段制作细则》第五阶段与《12-联合复审与第二个集日》：
#   1. 共用生产流程 + 十二条产业（每条均有真实决定与必须看见的后果，绝不凭空造钱货）：
#      - 先查付得起的订单或可承受库存 → 锁原料/工位/人手（同一人不可同时押车、值班、教学）
#      - 开工才消耗投入、完工按配方入库、销售后回款；停工不销毁货
#      - 覆盖：矿冶/林木/农耕/畜牧/军需/纺织/酿造/奢侈品/贸易/人才/民生医药/俘虏移民 全部 12 项
#   2. 七项地方工程共用一次立项流程 + 桥梁真实收益算例：
#      - 提瓶颈 → 先试低成本办法 → 定出资人/地点/工期/材料 → 施工后验实际效果与维护费
#      - 覆盖：路桥/水渠/城墙塔楼/大仓/港口或大集市（无水路自动选大集市）/学院/神殿
#      - 资源不足明标未完成，绝不复制七个收入倍率
#      - 完整实现 05/00B 桥梁算例（旧路 512 / 免费桥 615 / 收费80 535 / 收费100 532，路费归独立管桥人）
#   3. 完整可扩展商路链「四户拼一匹布做雨棚」与「第二个集日」：
#      - 精确 2,500 守恒账（1,564+600+136+200+0 → 1,752+560+148+0+40）
#      - 支持：不干预 / 玩家补12 / 租仓多回一包盐(运费96,净+4) / 四户拼棚(运费104,净+12)
#      - 完整反例：缺第四户(199<200拒自动补1)、无木架、工匠被占、仓已出租、车位已满、旧棚可用
#      - 第二个集日：晴天(零增量)/雨天有客(抢旧店预算绝不凭空增加总购买力)/有棚无人来(可移合改退)/玩家离开(只报真实变化)
#      - 不当领主养起村庄：租工位买料付薪，撤保后连续两趟由 NPC 自主闭环并付得出下班工钱
#   4. 资金周转、资产流动性、店铺交接与旧收益迁移保护：
#      - 借款含出资余额/到期日/还款来源/抵押物单次锁定/违约处置；共用设施按受益人分摊
#      - 交店严格分列自有货/寄存货（代管人绝不可取得他人寄存货）/债务/老订单/退出权限，旧店主不重领营业额
#      - 原产业接入统一市场时不再重复结算旧抽象收益，过渡补偿有来源且只发一次
#   5. 零热膨胀存储与三账守恒：
#      - 懒初始化嵌套在 market_bg["nodes"]["MWCity0003"]["stage5"]（0 顶层增键，零影响 EconLongRunTest < 100）
class_name EconomyStage5IndustryProjectsUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")

const STAGE5_KEY: String = "stage5"
const MAX_HISTORY_5: int = 12

# 十二条产业注册表（含输入、产出、工时、承担损失方、低成本决策标签）
const INDUSTRY_CATALOG: Dictionary = {
	"mining_smelting": {
		"name": "矿冶", "input_goods": "iron_ore", "fuel_goods": C.GOODS_TIMBER, "output_goods": "iron_ingot",
		"work_days": 2, "wage": 20, "loss_bearer": "smelter_owner",
	},
	"forestry": {
		"name": "林木", "input_goods": C.GOODS_TIMBER, "fuel_goods": "", "output_goods": "woodware",
		"work_days": 2, "wage": 18, "loss_bearer": "carpenter_owner",
	},
	"farming": {
		"name": "农耕", "input_goods": C.GOODS_BREAD, "fuel_goods": "", "output_goods": C.GOODS_BREAD,
		"work_days": 5, "wage": 15, "loss_bearer": "farm_household",
	},
	"livestock": {
		"name": "畜牧", "input_goods": C.GOODS_BREAD, "fuel_goods": "", "output_goods": "draft_animal",
		"work_days": 4, "wage": 16, "loss_bearer": "ranch_owner",
	},
	"military_supply": {
		"name": "军需", "input_goods": C.GOODS_LINEN, "fuel_goods": C.GOODS_TIMBER, "output_goods": "war_kit",
		"work_days": 2, "wage": 25, "loss_bearer": "contractor",
	},
	"textile": {
		"name": "纺织", "input_goods": C.GOODS_LINEN, "fuel_goods": "", "output_goods": "stall_canopy",
		"work_days": 1, "wage": 40, "loss_bearer": "commissioner",
	},
	"brewing": {
		"name": "酿造", "input_goods": C.GOODS_BREAD, "fuel_goods": C.GOODS_TIMBER, "output_goods": "ale_cask",
		"work_days": 3, "wage": 20, "loss_bearer": "brewer",
	},
	"luxury": {
		"name": "奢侈品", "input_goods": C.GOODS_WAX, "fuel_goods": "", "output_goods": "fine_vessel",
		"work_days": 3, "wage": 30, "loss_bearer": "artisan",
	},
	"trade_pool": {
		"name": "贸易", "input_goods": C.GOODS_LINEN, "fuel_goods": "", "output_goods": "pooled_shipment",
		"work_days": 2, "wage": 24, "loss_bearer": "cargo_owners",
	},
	"talent": {
		"name": "人才", "input_goods": "", "fuel_goods": "", "output_goods": "trained_artisan",
		"work_days": 4, "wage": 22, "loss_bearer": "master_or_sponsor",
	},
	"livelihood_medicine": {
		"name": "民生与医药", "input_goods": "herb_pack", "fuel_goods": "", "output_goods": "medical_service",
		"work_days": 1, "wage": 18, "loss_bearer": "clinic_owner",
	},
	"captives_migrants": {
		"name": "俘虏与移民", "input_goods": C.GOODS_BREAD, "fuel_goods": "", "output_goods": "free_worker",
		"work_days": 1, "wage": 15, "loss_bearer": "employer",
	},
}

# 七项地方工程注册表（每项强制对应低成本试探与真实可检验指标，绝非收入倍率！）
const PROJECT_CATALOG: Dictionary = {
	"bridge": {
		"name": "路桥", "low_cost_trial": "staggered_ferry", "metric": "detour_time_saved_days",
		"build_days": 6, "timber_req": 4, "cash_req": 240, "daily_upkeep": 4,
	},
	"canal": {
		"name": "水渠", "low_cost_trial": "rotational_irrigation", "metric": "irrigated_plots",
		"build_days": 8, "timber_req": 3, "cash_req": 260, "daily_upkeep": 5,
	},
	"wall_tower": {
		"name": "城墙塔楼", "low_cost_trial": "night_watch", "metric": "night_trade_hours",
		"build_days": 7, "timber_req": 4, "cash_req": 280, "daily_upkeep": 6,
	},
	"granary_warehouse": {
		"name": "大仓", "low_cost_trial": "consign_storage", "metric": "real_storage_slots",
		"build_days": 5, "timber_req": 3, "cash_req": 180, "daily_upkeep": 3,
	},
	"port_or_market": {
		"name": "港口/大集市", "low_cost_trial": "staggered_market_day", "metric": "trade_customer_flow",
		"build_days": 6, "timber_req": 3, "cash_req": 220, "daily_upkeep": 4,
	},
	"academy": {
		"name": "学院", "low_cost_trial": "workshop_apprentice", "metric": "independent_workers_trained",
		"build_days": 8, "timber_req": 3, "cash_req": 300, "daily_upkeep": 5,
	},
	"temple": {
		"name": "神殿", "low_cost_trial": "courtyard_lantern_fair", "metric": "venue_capacity_slots",
		"build_days": 7, "timber_req": 3, "cash_req": 250, "daily_upkeep": 4,
	},
}


# ==================================================================
# 0. 状态懒初始化、开关与存盘压实（嵌套在 nodes[DELA] 下，0 顶层增键）
# ==================================================================

static func _get_host_node(_state: Dictionary) -> Dictionary:
	var _nodes = _state.get("nodes")
	if not (_nodes is Dictionary):
		return {}
	var _dnode = _nodes.get(C.LOC_DELA)
	return _dnode if _dnode is Dictionary else {}


static func get_stage5_readonly(_state: Dictionary) -> Dictionary:
	var _host: Dictionary = _get_host_node(_state)
	var _s5 = _host.get(STAGE5_KEY)
	return _s5 if _s5 is Dictionary else {}


static func ensure_stage5_state(_state: Dictionary) -> Dictionary:
	var _host: Dictionary = _get_host_node(_state)
	if _host.is_empty():
		return {}
	var _existing = _host.get(STAGE5_KEY)
	if _existing is Dictionary and not (_existing as Dictionary).is_empty():
		_repair_stage5_fields(_existing as Dictionary)
		return _existing as Dictionary
	var _s5: Dictionary = {
		"enabled": true,
		"next_seq": 1,
		"worker_busy": {},       # worker_id -> {"task_id", "role", "day"}（同人互斥锁：押车/值班/教学）
		"orders": {},            # order_id -> ProductionOrder
		"projects": {},          # project_id -> LocalProject
		"canopy_chains": {},     # chain_id -> StallCanopyChain（四户拼棚+第二个集日）
		"village_ventures": {},  # venture_id -> VillageSelfSustainingVenture
		"loans": {},             # loan_id -> WorkingCapitalLoan
		"pledged_collateral": {},# collateral_id -> loan_id（防抵押物重复借款）
		"handovers": {},         # shop_loc -> ShopHandover
		"migrated_fiefs": {},    # fief_code -> {"migrated_day", "comp_paid", ...}（防旧产业重复结算抽象收益）
		"escrow_wallets": {},    # wallet_id -> cash（工匠/独立管桥人/过渡专户等，纳入现金守恒）
		"escrow_goods": {},      # uid -> qty（锁料/在制/寄存核心货，纳入货物守恒）
		"settled_history": [],
	}
	_host[STAGE5_KEY] = _s5
	return _s5


static func _repair_stage5_fields(_s5: Dictionary) -> void:
	if not _s5.has("enabled"):
		_s5["enabled"] = true
	if not _s5.has("next_seq"):
		_s5["next_seq"] = 1
	for _k: String in [
		"worker_busy", "orders", "projects", "canopy_chains", "village_ventures",
		"loans", "pledged_collateral", "handovers", "migrated_fiefs", "escrow_wallets", "escrow_goods"
	]:
		if not (_s5.get(_k) is Dictionary):
			_s5[_k] = {}
	if not (_s5.get("settled_history") is Array):
		_s5["settled_history"] = []


static func is_enabled(_state: Dictionary) -> bool:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return true
	return bool(_s5.get("enabled", true))


static func set_enabled(_state: Dictionary, _enabled: bool) -> void:
	var _s5: Dictionary = ensure_stage5_state(_state)
	if not _s5.is_empty():
		_s5["enabled"] = _enabled


static func _next_id(_s5: Dictionary, _prefix: String) -> String:
	var _seq: int = int(_s5.get("next_seq", 1))
	_s5["next_seq"] = _seq + 1
	return "%s_%d" % [_prefix, _seq]


static func _append_history(_s5: Dictionary, _entry: Dictionary) -> void:
	var _hist: Array = _s5.get("settled_history", [])
	_hist.append(_entry)
	while _hist.size() > MAX_HISTORY_5:
		_hist.remove_at(0)
	_s5["settled_history"] = _hist


static func _get_actor_spendable_cash(_state: Dictionary, _actor_id: String) -> int:
	if _actor_id == "player":
		return WSData.get_player_money()
	var _actors: Dictionary = _state.get("actors", {})
	if not _actors.has(_actor_id):
		return 0
	var _a: Dictionary = _actors[_actor_id]
	return maxi(int(_a.get("cash", 0)) - int(_a.get("reserved_cash", 0)), 0)


static func _deduct_cash(_state: Dictionary, _actor_id: String, _amount: int) -> bool:
	if _amount <= 0:
		return true
	if _actor_id == "player":
		if WSData.get_player_money() < _amount or not WSData.update_money(-_amount, true):
			return false
		EconomyUtils.record_spend(_amount, EconomyConstants.CATEGORY_OTHER_SPEND)
		_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _amount
		return true
	if _get_actor_spendable_cash(_state, _actor_id) < _amount:
		return false
	_state["actors"][_actor_id]["cash"] = int(_state["actors"][_actor_id]["cash"]) - _amount
	return true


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
	var _s5: Dictionary = ensure_stage5_state(_state)
	_s5["escrow_wallets"][_actor_id] = int(_s5["escrow_wallets"].get(_actor_id, 0)) + _amount


# ==================================================================
# 1. 共用生产流程 + 同人互斥锁 + 十二条产业决策闭环
# ==================================================================

static func assign_worker_task(_state: Dictionary, _worker_id: String, _task_id: String, _role: String, _day: int) -> Dictionary:
	var _s5: Dictionary = ensure_stage5_state(_state)
	var _cur = _s5["worker_busy"].get(_worker_id)
	if _cur is Dictionary and not (_cur as Dictionary).is_empty() and str(_cur.get("task_id", "")) != _task_id:
		return {
			"ok": false,
			"reason": "worker_busy",
			"current_task": str(_cur.get("task_id", "")),
			"current_role": str(_cur.get("role", "")),
		}
	_s5["worker_busy"][_worker_id] = {"task_id": _task_id, "role": _role, "day": _day}
	return {"ok": true}


static func release_worker_task(_state: Dictionary, _worker_id: String, _task_id: String = "") -> void:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return
	var _cur = _s5["worker_busy"].get(_worker_id)
	if _cur is Dictionary and (_task_id == "" or str(_cur.get("task_id", "")) == _task_id):
		_s5["worker_busy"].erase(_worker_id)


# 共用生产流程：查付得起的订单或可承受库存 → 锁原料/工位/人手 → 开工实扣 → 完工入库 → 销售回款
# 停工绝不自动销毁货；缺料/积压/缺钱/人手占分别返回明确可行动原因！
static func start_production_order(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage5_disabled"}
	var _ind_id: String = str(_spec.get("industry", ""))
	if not INDUSTRY_CATALOG.has(_ind_id):
		return {"ok": false, "reason": "unknown_industry"}

	var _s5: Dictionary = ensure_stage5_state(_state)
	var _cfg: Dictionary = INDUSTRY_CATALOG[_ind_id]
	var _owner_id: String = str(_spec.get("owner_id", C.ACTOR_LIGHT_VILLAGE))
	var _buyer_id: String = str(_spec.get("buyer_id", C.ACTOR_DELA_HH))
	var _worker_id: String = str(_spec.get("worker_id", "worker_" + _ind_id))
	var _today: int = int(_spec.get("today", int(_state.get("last_sim_day", 0))))
	var _qty: int = maxi(int(_spec.get("qty", 1)), 1)
	var _wage: int = maxi(int(_spec.get("wage", int(_cfg["wage"]))), 0)
	var _stock_cap: int = maxi(int(_spec.get("stock_cap", 10)), 1)
	var _cur_output_stock: int = int(_spec.get("current_output_stock", 0))
	var _has_paid_order: bool = bool(_spec.get("has_affordable_order", false))

	# 1) 先查付得起的订单或可承受库存（防止积压盲目开工）
	if not _has_paid_order and _cur_output_stock >= _stock_cap:
		return {"ok": false, "reason": "overstocked", "action_hint": "先寻找新订单或清库再开工"}

	# 2) 检查同人互斥（同一人不能同时押车、值班和教学！）
	var _oid: String = _next_id(_s5, "s5_ord")
	var _wlock: Dictionary = assign_worker_task(_state, _worker_id, _oid, str(_spec.get("worker_role", _ind_id)), _today)
	if not bool(_wlock["ok"]):
		return {"ok": false, "reason": "worker_busy", "detail": _wlock}

	# 3) 检查真实原料库存与燃料库存
	var _in_uid: String = str(_spec.get("input_goods", _cfg["input_goods"]))
	var _in_qty: int = maxi(int(_spec.get("input_qty", _qty)), 0) if _in_uid != "" else 0
	var _fuel_uid: String = str(_spec.get("fuel_goods", _cfg["fuel_goods"]))
	var _fuel_qty: int = maxi(int(_spec.get("fuel_qty", 1 if _fuel_uid != "" else 0)), 0)

	var _is_core_in: bool = _in_uid in C.CORE_GOODS
	var _is_core_fuel: bool = _fuel_uid in C.CORE_GOODS
	if _in_qty > 0:
		if _is_core_in:
			if not _state.get("actors", {}).has(_owner_id) or EconomyStage2MarketUtils.get_sellable_stock(_state, _owner_id, _in_uid) < _in_qty:
				release_worker_task(_state, _worker_id, _oid)
				return {"ok": false, "reason": "missing_material", "missing_goods": _in_uid}
		elif int(_spec.get("available_non_core_input", _in_qty)) < _in_qty:
			release_worker_task(_state, _worker_id, _oid)
			return {"ok": false, "reason": "missing_material", "missing_goods": _in_uid}
	if _fuel_qty > 0 and _is_core_fuel:
		if not _state.get("actors", {}).has(_owner_id) or EconomyStage2MarketUtils.get_sellable_stock(_state, _owner_id, _fuel_uid) < _fuel_qty + (_in_qty if _fuel_uid == _in_uid else 0):
			release_worker_task(_state, _worker_id, _oid)
			return {"ok": false, "reason": "missing_fuel", "missing_goods": _fuel_uid}

	# 4) 检查开工工钱资金来源（预留到工单托管池，完工实付，停工退回！）
	if _wage > 0 and _get_actor_spendable_cash(_state, _owner_id) < _wage:
		release_worker_task(_state, _worker_id, _oid)
		return {"ok": false, "reason": "insufficient_cash", "required": _wage}

	# 5) 正式锁料与托管工钱（开工才实扣投入）
	if _wage > 0:
		_deduct_cash(_state, _owner_id, _wage)
		_s5["escrow_wallets"][_oid] = _wage
	if _in_qty > 0 and _is_core_in:
		_state["actors"][_owner_id]["stock"][_in_uid] = int(_state["actors"][_owner_id]["stock"][_in_uid]) - _in_qty
		_s5["escrow_goods"][_in_uid] = int(_s5["escrow_goods"].get(_in_uid, 0)) + _in_qty
	if _fuel_qty > 0 and _is_core_fuel:
		_state["actors"][_owner_id]["stock"][_fuel_uid] = int(_state["actors"][_owner_id]["stock"][_fuel_uid]) - _fuel_qty
		_s5["escrow_goods"][_fuel_uid] = int(_s5["escrow_goods"].get(_fuel_uid, 0)) + _fuel_qty

	var _work_days: int = maxi(int(_spec.get("work_days", int(_cfg["work_days"]))), 1)
	var _order: Dictionary = {
		"id": _oid,
		"industry": _ind_id,
		"decision": str(_spec.get("decision", "produce")),
		"owner_id": _owner_id,
		"buyer_id": _buyer_id,
		"worker_id": _worker_id,
		"input_goods": _in_uid,
		"input_qty": _in_qty,
		"fuel_goods": _fuel_uid,
		"fuel_qty": _fuel_qty,
		"output_goods": str(_spec.get("output_goods", _cfg["output_goods"])),
		"output_qty": _qty,
		"wage_escrow": _wage,
		"start_day": _today,
		"finish_day": _today + _work_days,
		"status": "in_progress", # in_progress / paused / completed / cancelled
		"loss_bearer": str(_cfg["loss_bearer"]),
	}
	_s5["orders"][_oid] = _order
	return {"ok": true, "order": _order}


# 停工 / 取消：绝不自动销毁货物！已锁原料完好退回货主，未付工钱退回出资方，释放人手
static func pause_or_cancel_production_order(_state: Dictionary, _order_id: String, _cancel: bool = false) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("orders", {}).has(_order_id):
		return {"ok": false, "reason": "order_not_found"}
	var _ord: Dictionary = _s5["orders"][_order_id]
	if str(_ord["status"]) in ["completed", "cancelled"]:
		return {"ok": false, "reason": "order_already_closed"}
	release_worker_task(_state, str(_ord["worker_id"]), _order_id)

	if not _cancel:
		_ord["status"] = "paused"
		return {"ok": true, "status": "paused", "goods_destroyed": false}

	# 取消：原料与未付工钱原路返还，零损毁！
	var _owner_id: String = str(_ord["owner_id"])
	var _wesc: int = int(_ord.get("wage_escrow", 0))
	if _wesc > 0:
		_s5["escrow_wallets"].erase(_order_id)
		_credit_cash(_state, _owner_id, _wesc)
		_ord["wage_escrow"] = 0
	for _pair in [[str(_ord["input_goods"]), int(_ord["input_qty"])], [str(_ord["fuel_goods"]), int(_ord["fuel_qty"])]]:
		var _u: String = str(_pair[0])
		var _q: int = int(_pair[1])
		if _q > 0 and _u in C.CORE_GOODS and _state.get("actors", {}).has(_owner_id):
			_s5["escrow_goods"][_u] = maxi(int(_s5["escrow_goods"].get(_u, 0)) - _q, 0)
			_state["actors"][_owner_id]["stock"][_u] = int(_state["actors"][_owner_id]["stock"].get(_u, 0)) + _q
	if _ord.has("workshop_loc"):
		var shop := workshop_info(_state, _ord.workshop_loc)
		shop.erase("order")
		if shop.has("local_due"):
			_close_local(_state, _ord.workshop_loc, shop, 0, true)
		shop.active = false
		if SPECIAL_INPUT.has(_ord.industry):
			shop.raw_paid = true
	_ord["status"] = "cancelled"
	return {"ok": true, "status": "cancelled", "goods_destroyed": false, "refunded_wage": _wesc}


# 完工入库：核销消耗原料、按配方产出、发放工钱给实际工匠（守恒误差 0）
static func complete_production_order(_state: Dictionary, _order_id: String, _worker_payee_id: String = "") -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("orders", {}).has(_order_id):
		return {"ok": false, "reason": "order_not_found"}
	var _ord: Dictionary = _s5["orders"][_order_id]
	if str(_ord["status"]) != "in_progress":
		return {"ok": false, "reason": "order_not_in_progress"}

	var _owner_id: String = str(_ord["owner_id"])
	# 消耗已锁的核心原料与燃料（记入 stats.consumed，保持实物守恒！）
	for _pair in [[str(_ord["input_goods"]), int(_ord["input_qty"])], [str(_ord["fuel_goods"]), int(_ord["fuel_qty"])]]:
		var _u: String = str(_pair[0])
		var _q: int = int(_pair[1])
		if _q > 0 and _u in C.CORE_GOODS:
			_s5["escrow_goods"][_u] = maxi(int(_s5["escrow_goods"].get(_u, 0)) - _q, 0)
			_state["stats"]["consumed"][_u] = int(_state["stats"]["consumed"].get(_u, 0)) + _q

	# 产出若是核心品则入库并记 stats.produced
	var _out_u: String = str(_ord["output_goods"])
	var _out_q: int = int(_ord["output_qty"])
	if _out_q > 0 and _out_u in C.CORE_GOODS and _state.get("actors", {}).has(_owner_id):
		_state["actors"][_owner_id]["stock"][_out_u] = int(_state["actors"][_owner_id]["stock"].get(_out_u, 0)) + _out_q
		_state["stats"]["produced"][_out_u] = int(_state["stats"]["produced"].get(_out_u, 0)) + _out_q

	# 裁好的棚布单独记库存，四户采购时会用这批成品。
	if _ord.get("decision") == "cut_canopy_cloth":
		_s5["ready_canopy_cloth"] = int(_s5.get("ready_canopy_cloth", 0)) + _out_q

	if _ord.has("workshop_loc"):
		var shop := workshop_info(_state, _ord.workshop_loc)
		shop.erase("order")
		shop.ready = _out_u

	# 发放托管工钱给真实工匠钱包
	var _wesc: int = int(_ord.get("wage_escrow", 0))
	var _payee: String = _worker_payee_id if _worker_payee_id != "" else ("artisan_" + str(_ord["worker_id"]))
	if _wesc > 0:
		_s5["escrow_wallets"].erase(_order_id)
		_credit_cash(_state, _payee, _wesc)
		_ord["wage_escrow"] = 0

	release_worker_task(_state, str(_ord["worker_id"]), _order_id)
	_ord["status"] = "completed"
	# 常单由本城工坊保留最近记录，不重复挤占通用历史。
	if not _ord.has("workshop_loc"):
		_append_history(_s5, {"type": "prod", "id": _order_id, "ind": _ord["industry"], "out": _out_u, "qty": _out_q})
	return {"ok": true, "order_id": _order_id, "output_goods": _out_u, "output_qty": _out_q, "wage_paid": _wesc, "payee": _payee}


# 十二条产业专属决策校验器（验证每条产业的「首个可玩决定」与「必须看见的后果」）
static func execute_industry_decision(_state: Dictionary, _industry: String, _decision: String, _params: Dictionary = {}) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage5_disabled"}
	if not INDUSTRY_CATALOG.has(_industry):
		return {"ok": false, "reason": "unknown_industry"}
	var _s5: Dictionary = ensure_stage5_state(_state)

	match _industry:
		"mining_smelting":
			# 卖原料 vs 留炉加工：交给铁匠的金属绝不能再卖！
			var _ore: int = maxi(int(_params.get("ore_qty", 4)), 0)
			var _to_smith: int = clampi(int(_params.get("smelt_qty", 2)), 0, _ore) if _decision == "smelt_furnace" else 0
			return {"ok": true, "industry": _industry, "decision": _decision, "locked_for_smith": _to_smith, "sellable_raw_left": _ore - _to_smith, "double_sell_blocked": true}
		"forestry":
			# 修车急用 vs 木器订单：两个订单竞争同批木料，延迟方可换供应商
			var _avail_timber: int = maxi(int(_params.get("timber_avail", 2)), 0)
			var _urgent_need: int = maxi(int(_params.get("urgent_need", 2)), 0)
			var _order_need: int = maxi(int(_params.get("woodware_need", 2)), 0)
			if _decision == "urgent_cart_repair":
				var _take: int = mini(_avail_timber, _urgent_need)
				var _rem: int = _avail_timber - _take
				return {"ok": true, "industry": _industry, "repaired_cart": _take >= _urgent_need, "woodware_delayed": _rem < _order_need, "delayed_buyer_can_switch": true}
			var _take2: int = mini(_avail_timber, _order_need)
			return {"ok": true, "industry": _industry, "woodware_fulfilled": _take2 >= _order_need, "cart_delayed": (_avail_timber - _take2) < _urgent_need, "delayed_buyer_can_switch": true}
		"farming":
			# 留粮/留种 vs 卖给邻镇：出售挤占留种，下一季按真实投入产出
			var _grain: int = maxi(int(_params.get("grain_reserve", 10)), 0)
			var _sell: int = clampi(int(_params.get("sell_qty", 4)), 0, _grain) if _decision == "sell_neighbor" else 0
			var _seed: int = clampi(int(_params.get("seed_qty", 4)), 0, _grain - _sell)
			return {"ok": true, "industry": _industry, "sold": _sell, "seed_planted": _seed, "food_kept": _grain - _sell - _seed, "next_season_yield": _seed * 3}
		"livestock":
			# 留作生产/役畜 vs 出售：出售后运力下降，同一牲口不能两用
			var _animals: int = maxi(int(_params.get("animals", 3)), 0)
			var _sold: int = clampi(int(_params.get("sell_qty", 1)), 0, _animals) if _decision == "sell_livestock" else 0
			var _rem_a: int = _animals - _sold
			return {"ok": true, "industry": _industry, "sold": _sold, "remaining_animals": _rem_a, "cart_capacity_after": _rem_a * 2, "dual_use_blocked": true}
		"military_supply":
			# 接紧急军单 vs 留给老客：城库付款、民用库存减少、停战后未签意向消退
			var _stock: int = maxi(int(_params.get("stock", 4)), 0)
			var _truce: bool = bool(_params.get("truce_active", false))
			if _truce and not bool(_params.get("signed", false)):
				return {"ok": true, "industry": _industry, "army_intent_faded": true, "civilian_stock_left": _stock}
			var _army_take: int = mini(_stock, int(_params.get("army_qty", 3))) if _decision == "take_urgent_army_order" else 0
			return {"ok": true, "industry": _industry, "army_supplied": _army_take, "civilian_stock_left": _stock - _army_take, "payer": "city_treasury" if _army_take > 0 else "civilian"}
		"textile":
			# 补旧衣 / 做雨棚 / 做车篷：同一匹布只消耗一次，修好的棚下集无需重买
			var _cloth: int = maxi(int(_params.get("cloth_qty", 1)), 0)
			if _cloth < 1:
				return {"ok": false, "reason": "no_cloth"}
			return {"ok": true, "industry": _industry, "decision": _decision, "cloth_consumed": 1, "cloth_left": _cloth - 1, "reusable_next_market": _decision in ["make_canopy", "make_cart_cover"]}
		"brewing":
			# 收定金备货 vs 等现货客：宴席取消按约处置存货与退款
			var _deposit: int = maxi(int(_params.get("deposit", 40)), 0)
			var _cancelled: bool = bool(_params.get("banquet_cancelled", false))
			if _decision == "take_deposit_prep" and _cancelled:
				var _refund: int = int(_params.get("contract_refund", 10))
				return {"ok": true, "industry": _industry, "cancelled": true, "deposit_refunded": mini(_refund, _deposit), "deposit_kept": maxi(_deposit - _refund, 0), "stock_retained_for_resale": int(_params.get("brewed_qty", 2))}
			return {"ok": true, "industry": _industry, "decision": _decision, "deposit_held": _deposit if _decision == "take_deposit_prep" else 0}
		"luxury":
			# 出售 vs 出租器物：租期内排除可售库存，归还或赔损后再处理
			var _pieces: int = maxi(int(_params.get("pieces", 2)), 0)
			var _rented: int = mini(_pieces, int(_params.get("rent_qty", 1))) if _decision == "rent_item" else 0
			return {"ok": true, "industry": _industry, "rented_out": _rented, "sellable_during_rent": _pieces - _rented, "reenters_after_return_or_indemnity": true}
		"trade_pool":
			# 两户拼车 vs 另约一趟：各自持货收款，撤单重算运费与余位
			var _slots: int = 3
			var _h1_qty: int = maxi(int(_params.get("h1_qty", 1)), 0)
			var _h2_qty: int = 0 if bool(_params.get("h2_cancelled", false)) else maxi(int(_params.get("h2_qty", 1)), 0)
			var _unit_freight: int = maxi(int(_params.get("unit_freight", 24)), 1)
			return {"ok": true, "industry": _industry, "h1_freight": _h1_qty * _unit_freight, "h2_freight": _h2_qty * _unit_freight, "free_slots": maxi(_slots - _h1_qty - _h2_qty, 0), "separate_proceeds": true}
		"talent":
			# 老手接活 vs 带徒：教学占工时互斥，学成可受聘/独立/竞争
			var _wid: String = str(_params.get("master_id", "master_carpenter"))
			var _day: int = int(_params.get("today", int(_state.get("last_sim_day", 0))))
			var _lock: Dictionary = assign_worker_task(_state, _wid, "talent_" + _decision, _decision, _day)
			if not bool(_lock["ok"]):
				return {"ok": false, "reason": "worker_busy", "detail": _lock}
			var _grad: bool = _decision == "veteran_teach_apprentice" and bool(_params.get("course_finished", false))
			if _grad:
				release_worker_task(_state, _wid, "talent_" + _decision)
			return {"ok": true, "industry": _industry, "decision": _decision, "apprentice_graduated": _grad, "post_grad_paths": ["hired", "independent", "competitor"] if _grad else []}
		"livelihood_medicine":
			# 坐堂 vs 巡诊：同日人手互斥，缺药不能完整履约
			var _doc_id: String = str(_params.get("healer_id", "village_healer"))
			var _day2: int = int(_params.get("today", int(_state.get("last_sim_day", 0))))
			var _herbs: int = maxi(int(_params.get("herb_stock", 0)), 0)
			var _need_h: int = maxi(int(_params.get("herb_needed", 2)), 1)
			var _dlock: Dictionary = assign_worker_task(_state, _doc_id, "med_" + _decision, _decision, _day2)
			if not bool(_dlock["ok"]):
				return {"ok": false, "reason": "worker_busy", "detail": _dlock}
			return {"ok": true, "industry": _industry, "decision": _decision, "full_fulfillment": _herbs >= _need_h, "herbs_short": maxi(_need_h - _herbs, 0)}
		"captives_migrants":
			# 赎回/释放后自愿受聘：身份变更只计一次，核对住所/工资/食物与旧供养退出
			var _pid: String = str(_params.get("person_id", "migrant_1"))
			var _done_map: Dictionary = _s5.get("migrated_persons", {})
			if _done_map.has(_pid):
				return {"ok": false, "reason": "identity_already_transitioned"}
			var _has_housing: bool = bool(_params.get("has_housing", true))
			var _has_wage: bool = bool(_params.get("has_wage", true))
			var _has_food: bool = bool(_params.get("has_food", true))
			var _voluntary: bool = bool(_params.get("voluntary", true))
			if not (_has_housing and _has_wage and _has_food and _voluntary):
				return {"ok": false, "reason": "missing_housing_wage_food_or_consent"}
			_done_map[_pid] = {"day": int(_state.get("last_sim_day", 0)), "old_upkeep_exited": true}
			_s5["migrated_persons"] = _done_map
			return {"ok": true, "industry": _industry, "person_id": _pid, "transition_count": 1, "old_upkeep_exited": true}
	return {"ok": false, "reason": "unhandled_industry"}


# ==================================================================
# 2. 七项地方工程共用立项流程 + 桥梁真实收益算例（05 / 00B）
# ==================================================================

static func propose_local_project(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage5_disabled"}
	var _ptype: String = str(_spec.get("project_type", ""))
	if not PROJECT_CATALOG.has(_ptype):
		return {"ok": false, "reason": "unknown_project_type"}
	var _s5: Dictionary = ensure_stage5_state(_state)
	var _cfg: Dictionary = PROJECT_CATALOG[_ptype]

	# 没有水路时港口/集市自动选大集市（00B 第 78 行）
	var _has_waterway: bool = bool(_spec.get("has_waterway", false))
	var _display_name: String = str(_cfg["name"])
	if _ptype == "port_or_market":
		_display_name = "港口" if _has_waterway else "大集市"

	var _pid: String = _next_id(_s5, "s5_proj")
	var _proj: Dictionary = {
		"id": _pid,
		"project_type": _ptype,
		"name": _display_name,
		"location_code": str(_spec.get("location_code", C.LOC_DELA)),
		"bottleneck": str(_spec.get("bottleneck", "运力或交易受阻")),
		"low_cost_trial": str(_cfg["low_cost_trial"]),
		"low_cost_tried": false,
		"metric_name": str(_cfg["metric"]),
		"metric_value": 0,
		"sponsors": _spec.get("sponsors", []), # [{actor_id, share_cash}]
		"timber_req": maxi(int(_spec.get("timber_req", int(_cfg["timber_req"]))), 0),
		"cash_req": maxi(int(_spec.get("cash_req", int(_cfg["cash_req"]))), 0),
		"build_days": maxi(int(_spec.get("build_days", int(_cfg["build_days"]))), 1),
		"days_built": 0,
		"daily_upkeep": maxi(int(_spec.get("daily_upkeep", int(_cfg["daily_upkeep"]))), 1),
		"status": "proposed", # proposed / trial_done / building / operational / incomplete_insufficient_resources
		"users": [],
		"upkeep_paid_days": 0,
	}
	_s5["projects"][_pid] = _proj
	return {"ok": true, "project": _proj}


static func try_project_low_cost_workaround(_state: Dictionary, _project_id: String, _still_bottlenecked: bool = true) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("projects", {}).has(_project_id):
		return {"ok": false, "reason": "project_not_found"}
	var _p: Dictionary = _s5["projects"][_project_id]
	_p["low_cost_tried"] = true
	_p["status"] = "trial_done" if _still_bottlenecked else "resolved_by_low_cost"
	return {"ok": true, "trial": str(_p["low_cost_trial"]), "needs_construction": _still_bottlenecked}


# 正式出资与备料施工：资源不足明标 incomplete_insufficient_resources，绝不伪造完工或复制收入倍率！
static func commit_project_construction(_state: Dictionary, _project_id: String, _material_actor_id: String = C.ACTOR_WING_VILLAGE) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("projects", {}).has(_project_id):
		return {"ok": false, "reason": "project_not_found"}
	var _p: Dictionary = _s5["projects"][_project_id]
	if not bool(_p.get("low_cost_tried", false)):
		return {"ok": false, "reason": "must_try_low_cost_workaround_first"}

	var _treq: int = int(_p["timber_req"])
	if _treq > 0:
		if not _state.get("actors", {}).has(_material_actor_id) \
				or int(_state["actors"][_material_actor_id]["stock"].get(C.GOODS_TIMBER, 0)) < _treq:
			_p["status"] = "incomplete_insufficient_resources"
			return {"ok": false, "reason": "incomplete_insufficient_resources", "missing": "timber"}

	var _sponsors: Array = _p.get("sponsors", [])
	var _sum_cash: int = 0
	for _sp in _sponsors:
		var _aid: String = str(_sp.get("actor_id", ""))
		var _amt: int = maxi(int(_sp.get("share_cash", 0)), 0)
		if _get_actor_spendable_cash(_state, _aid) < _amt:
			_p["status"] = "incomplete_insufficient_resources"
			return {"ok": false, "reason": "incomplete_insufficient_resources", "missing": "cash:" + _aid}
		_sum_cash += _amt
	if _sum_cash < int(_p["cash_req"]):
		_p["status"] = "incomplete_insufficient_resources"
		return {"ok": false, "reason": "incomplete_insufficient_resources", "missing": "total_cash_short"}

	# 实扣材料（计入消耗）与出资（转入施工方/当地居民钱包，保持总现金守恒）
	if _treq > 0:
		_state["actors"][_material_actor_id]["stock"][C.GOODS_TIMBER] = int(_state["actors"][_material_actor_id]["stock"][C.GOODS_TIMBER]) - _treq
		_state["stats"]["consumed"][C.GOODS_TIMBER] = int(_state["stats"]["consumed"].get(C.GOODS_TIMBER, 0)) + _treq
	var _loc: String = str(_p["location_code"])
	var _builder_payee: String = str(C.NODE_PRIMARY_ACTOR.get(_loc, C.ACTOR_DELA_HH))
	for _sp2 in _sponsors:
		var _aid2: String = str(_sp2.get("actor_id", ""))
		var _amt2: int = maxi(int(_sp2.get("share_cash", 0)), 0)
		if _amt2 > 0:
			_deduct_cash(_state, _aid2, _amt2)
			_credit_cash(_state, _builder_payee, _amt2)

	_p["status"] = "building"
	_p["days_built"] = 0
	return {"ok": true, "status": "building", "cash_committed": _sum_cash, "timber_consumed": _treq}


static func advance_project_construction(_state: Dictionary, _project_id: String, _days: int = 1, _users: Array = []) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("projects", {}).has(_project_id):
		return {"ok": false, "reason": "project_not_found"}
	var _p: Dictionary = _s5["projects"][_project_id]
	if str(_p["status"]) != "building":
		return {"ok": false, "reason": "not_building"}
	_p["days_built"] = int(_p["days_built"]) + maxi(_days, 1)
	if int(_p["days_built"]) >= int(_p["build_days"]):
		_p["status"] = "operational"
		_p["users"] = _users.duplicate()
		# 按工程类型写入真实物理/场地指标（非金钱倍率）
		match str(_p["project_type"]):
			"bridge": _p["metric_value"] = 1          # 缩短真实行程 1 天
			"canal": _p["metric_value"] = 4           # 灌溉 4 块田
			"wall_tower": _p["metric_value"] = 3      # 延长夜间营业 3 小时
			"granary_warehouse": _p["metric_value"] = 8 # 新增 8 格真实仓位
			"port_or_market": _p["metric_value"] = 6  # 可容纳 6 摊位客流
			"academy": _p["metric_value"] = 2         # 可同时培养 2 名独立工匠
			"temple": _p["metric_value"] = 1          # 可承接 1 场灯会场地占用
	return {
		"ok": true,
		"status": str(_p["status"]),
		"metric_name": str(_p["metric_name"]),
		"metric_value": int(_p["metric_value"]),
		"daily_upkeep": int(_p["daily_upkeep"]),
	}


# 桥梁真实收益独立算例（严格对齐 00B 第 152-161 行！）：
#   进货 1,590；先到卖 1,982，后到卖 1,725；旧路花 420，新路花 300（须真缩短行程！）；
#   玩家独有回程毛利 300；蓝旗空车返回能赚才先走；工坊每批另赚 240；路费归独立管桥人！
static func evaluate_bridge_economics(
	_use_new_bridge: bool, _bridge_toll: int = 0, _bridge_shortened_route: bool = true, _has_old_ferry_inn: bool = false
) -> Dictionary:
	var _buy: int = 1590
	var _sell_first: int = 1982
	var _sell_second: int = 1725
	var _player_return_margin: int = 300
	var _workshop_batch_profit: int = 240
	var _road_cost: int = 300 if (_use_new_bridge and _bridge_shortened_route) else 420
	var _toll: int = maxi(_bridge_toll, 0) if _use_new_bridge else 0

	var _blue_if_first: int = _sell_first - _buy - _road_cost - _toll
	var _blue_runs: bool = _blue_if_first > 0
	var _player_sell: int = _sell_second if _blue_runs else _sell_first
	var _player_cart_profit: int = _player_sell - _buy - _road_cost - _toll + _player_return_margin
	var _batches_ordered: int = 2 if _blue_runs else 1
	var _player_with_workshop: int = _player_cart_profit + _batches_ordered * _workshop_batch_profit
	var _keeper_toll_income: int = _toll * (2 if _blue_runs else 1)
	var _ferry_inn_lost_stops: int = (2 if _blue_runs else 1) if (_has_old_ferry_inn and _use_new_bridge and _bridge_shortened_route) else 0

	return {
		"blue_runs": _blue_runs,
		"blue_profit_or_est": _blue_if_first,
		"arrival_order": ["blue_banner", "player"] if _blue_runs else ["player"],
		"player_cart_profit": _player_cart_profit,
		"workshop_orders_count": _batches_ordered,
		"player_with_workshop_profit": _player_with_workshop,
		"bridge_keeper_toll_income": _keeper_toll_income,
		"toll_belongs_to_keeper_not_player": true,
		"ferry_inn_lost_stops": _ferry_inn_lost_stops,
	}


# ==================================================================
# 3. 完整可扩展商路链「四户拼一匹布做雨棚」+「第二个集日」（00B/12）
# ==================================================================

static func start_canopy_cloth_order(state: Dictionary) -> Dictionary:
	var s5 := ensure_stage5_state(state)
	if int(s5.get("ready_canopy_cloth", 0)) > 0 or not s5.get("live_canopy", {}).is_empty():
		return {"ok": false, "reason": "no_order"}
	return start_production_order(state, {
		"industry": "textile", "owner_id": C.ACTOR_LIGHT_VILLAGE, "worker_id": "artisan_board_1",
		"decision": "cut_canopy_cloth", "has_affordable_order": true, "qty": 1, "work_days": 1,
	})


static func commit_live_project(state: Dictionary, project_id: String) -> Dictionary:
	var s5 := get_stage5_readonly(state)
	var project: Dictionary = s5.get("projects", {}).get(project_id, {})
	if project.is_empty() or project.status not in ["trial_done", "incomplete_insufficient_resources"]:
		return {"ok": false, "reason": "project_not_ready"}
	var loc: String = project.location_code
	var source: String = C.NODE_PRIMARY_ACTOR.get(loc, C.ACTOR_WING_VILLAGE)
	var qty: int = project.timber_req
	if EconomyStage2MarketUtils.get_sellable_stock(state, source, C.GOODS_TIMBER) < qty:
		source = C.ACTOR_WING_VILLAGE
	if EconomyStage2MarketUtils.get_sellable_stock(state, source, C.GOODS_TIMBER) < qty:
		return {"ok": false, "reason": "missing_timber"}
	var origin: String = state.actors[source].loc
	var day := int(state.last_sim_day)
	if EconomyMarketPilot1BUtils.is_route_disrupted(state, origin, loc, day):
		return {"ok": false, "reason": "route_disrupted"}
	var delivery := 0 if origin == loc else EconomyMarketBgUtils._get_route_days(origin, loc, state)
	var material_cost := qty * EconomyMarketBgUtils.get_node_unit_price(state, origin, C.GOODS_TIMBER)
	var freight := qty * EconomyMarketBgUtils._get_porter_unit_fee(delivery) if delivery > 0 else 0
	var total := int(project.cash_req) + material_cost + freight
	if not _deduct_cash(state, "player", total):
		return {"ok": false, "reason": "insufficient_cash", "required": total}
	state.actors[source].stock[C.GOODS_TIMBER] -= qty
	s5.escrow_goods[C.GOODS_TIMBER] = int(s5.escrow_goods.get(C.GOODS_TIMBER, 0)) + qty
	s5.escrow_wallets[project_id] = int(project.cash_req)
	_credit_cash(state, source, material_cost)
	_credit_cash(state, "project_porters_" + origin, freight)
	project.material_origin = origin
	project.material_day = day + delivery
	project.last_project_tick = day
	project.status = "materials_en_route"
	return {"ok": true, "arrival_day": project.material_day, "paid": total}


# 德拉四户使用城内已有的家户共账，按四等份议价。布料由光村走后台商路送来。
static func fund_live_canopy(state: Dictionary) -> Dictionary:
	var s5 := ensure_stage5_state(state)
	if not s5.get("live_canopy", {}).is_empty():
		return {"ok": false, "message": "四户已有一座棚在筹建或使用。"}
	var day := int(state.last_sim_day)
	var linen_price := EconomyMarketBgUtils.get_node_unit_price(state, C.LOC_LIGHT_VILLAGE, C.GOODS_LINEN)
	var timber_price := EconomyMarketBgUtils.get_node_unit_price(state, C.LOC_DELA, C.GOODS_TIMBER)
	var days := EconomyMarketBgUtils._get_route_days(C.LOC_LIGHT_VILLAGE, C.LOC_DELA, state)
	var freight := EconomyMarketBgUtils._get_porter_unit_fee(days)
	var has_cut_cloth := int(s5.get("ready_canopy_cloth", 0)) > 0
	var wages := 40
	if has_cut_cloth:
		linen_price += wages
		wages = 0
	var budget := linen_price + timber_price + freight + wages
	var linen := EconomyStage2MarketUtils.get_sellable_stock(state, C.ACTOR_LIGHT_VILLAGE, C.GOODS_LINEN)
	var carrier: Dictionary = state.actors[C.ACTOR_DELA_CARRIER]
	var local_wood: bool = carrier.loc == C.LOC_DELA and EconomyStage2MarketUtils.get_sellable_stock(state, C.ACTOR_DELA_CARRIER, C.GOODS_TIMBER) >= 1
	var wood_owner := C.ACTOR_DELA_CARRIER if local_wood else C.ACTOR_DELA_HH
	if not local_wood:
		budget -= timber_price
	var timber := EconomyStage2MarketUtils.get_sellable_stock(state, wood_owner, C.GOODS_TIMBER)
	if EconomyMarketPilot1BUtils.is_route_disrupted(state, C.LOC_LIGHT_VILLAGE, C.LOC_DELA, day):
		return {"ok": false, "message": "光村来的道路中断，四户暂缓出资。"}
	var bread_price := EconomyMarketBgUtils.get_node_unit_price(state, C.LOC_DELA, C.GOODS_BREAD)
	if (linen < 3 and not has_cut_cloth) or timber < 1:
		return {"ok": false, "message": "光村缺余布，或德拉没有余木可做木架。"}
	if _get_actor_spendable_cash(state, C.ACTOR_DELA_HH) - C.HH_DELA_SAFETY_CASH < budget + bread_price:
		return {"ok": false, "message": "四户拿不出棚款和下一集的买货钱。"}
	var seller: Dictionary = state.actors[C.ACTOR_LIGHT_VILLAGE]
	_deduct_cash(state, C.ACTOR_DELA_HH, budget)
	_credit_cash(state, C.ACTOR_LIGHT_VILLAGE, linen_price)
	_credit_cash(state, C.ACTOR_DELA_CARRIER, freight + (timber_price if local_wood else 0))
	if has_cut_cloth:
		s5.ready_canopy_cloth -= 1
	else:
		seller.stock[C.GOODS_LINEN] -= 1
		s5.escrow_goods[C.GOODS_LINEN] = int(s5.escrow_goods.get(C.GOODS_LINEN, 0)) + 1
	state.actors[wood_owner].stock[C.GOODS_TIMBER] -= 1
	s5.escrow_goods[C.GOODS_TIMBER] = int(s5.escrow_goods.get(C.GOODS_TIMBER, 0)) + 1
	s5.escrow_wallets["dela_canopy_wages"] = wages
	var _q_base: int = budget / 4
	var _q_rem: int = budget - _q_base * 4
	var _hh_shares: Array = []
	for _hi in range(4):
		_hh_shares.append({
			"id": "dela_stall_%d" % (_hi + 1),
			"share": _q_base + (1 if _hi < _q_rem else 0),
			"active": true,
		})
	s5.live_canopy = {"arrival_day": day + days, "ready_day": -1, "cost": budget,
		"households": _hh_shares, "active_households": 4,
		"next_market": -1, "last_market": {}, "market_count": 0, "total_sales": 0, "cut_cloth": has_cut_cloth}
	return {"ok": true, "message": "四户已实付和预留 %d 德里（分四份记账，不增总购买力）。布从光村发出，预计 %d 日到德拉。" % [budget, day + days]}


# 德拉四户中任意一户独立退出拼棚：严格拆清份额，绝不凭空增加原有购买力
static func withdraw_live_canopy_household(state: Dictionary, household_id: String) -> Dictionary:
	var s5 := get_stage5_readonly(state)
	var canopy: Dictionary = s5.get("live_canopy", {})
	if canopy.is_empty():
		return {"ok": false, "reason": "no_live_canopy"}
	var hh_list: Array = canopy.get("households", [])
	for _h in hh_list:
		if _h is Dictionary and str(_h.get("id", "")) == household_id and bool(_h.get("active", false)):
			_h["active"] = false
			var _rem_active: int = 0
			for _h2 in hh_list:
				if _h2 is Dictionary and bool(_h2.get("active", false)):
					_rem_active += 1
			canopy["active_households"] = _rem_active
			return {"ok": true, "withdrawn": household_id, "share": int(_h.get("share", 0)), "active_households": _rem_active}
	return {"ok": false, "reason": "household_not_active"}


static func _tick_live_canopy(state: Dictionary, s5: Dictionary, day: int) -> void:
	var canopy: Dictionary = s5.get("live_canopy", {})
	if canopy.is_empty():
		return
	if canopy.ready_day < 0:
		if day < canopy.arrival_day or EconomyMarketPilot1BUtils.is_route_disrupted(state, C.LOC_LIGHT_VILLAGE, C.LOC_DELA, day):
			return
		for uid in ([C.GOODS_TIMBER] if canopy.get("cut_cloth", false) else [C.GOODS_LINEN, C.GOODS_TIMBER]):
			s5.escrow_goods[uid] -= 1
			state.stats.consumed[uid] += 1
		var wages := int(s5.escrow_wallets.get("dela_canopy_wages", 0))
		s5.escrow_wallets.erase("dela_canopy_wages")
		_credit_cash(state, "dela_canopy_craftsman", wages)
		canopy.ready_day = day
		canopy.next_market = day + 3
		return
	if day < canopy.next_market:
		return
	canopy.next_market = day + 3
	var rain: bool = WSData.get_player_weather() != MWorldConstants.WEATHER_TYPE_ENUM.CLEAR
	var buyer: Dictionary = state.actors[C.ACTOR_DELA_HH]
	var carrier: Dictionary = state.actors[C.ACTOR_DELA_CARRIER]
	var price := EconomyMarketBgUtils.get_node_unit_price(state, C.LOC_DELA, C.GOODS_BREAD)
	var sold := 0
	# 实际家户需求先由原有商铺撮合，这里只接待仍等候的客人。
	if carrier.loc == C.LOC_DELA:
		var available := EconomyStage2MarketUtils.get_sellable_stock(state, C.ACTOR_DELA_CARRIER, C.GOODS_BREAD)
		sold = EconomyMarketBgUtils._compute_buyer_willing_qty(state, C.ACTOR_DELA_HH, buyer, C.LOC_DELA, C.GOODS_BREAD, price, mini(2 if rain else 1, available))
		if sold > 0 and EconomyMarketBgUtils._transfer_cash(buyer, carrier, sold * price):
			EconomyMarketBgUtils._move_stock(carrier, buyer, C.GOODS_BREAD, sold)
			EconomyMarketBgUtils._reduce_need_after_buy(buyer, state.nodes[C.LOC_DELA], C.GOODS_BREAD, sold)
			EconomyMarketBgUtils._record_node_traded(state.nodes[C.LOC_DELA], C.GOODS_BREAD, sold)
		else:
			sold = 0
	canopy.market_count += 1
	canopy.total_sales += sold * price
	canopy.last_market = {"day": day, "rain": rain, "sold": sold, "cash": sold * price}


static func create_stall_canopy_chain(_state: Dictionary, _opts: Dictionary = {}) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage5_disabled"}
	var _s5: Dictionary = ensure_stage5_state(_state)
	var _cid: String = _next_id(_s5, "s5_canopy")
	var _benefits: Array = _opts.get("household_benefits", [75, 68, 56, 52])
	var _chain: Dictionary = {
		"id": _cid,
		"created_day": int(_state.get("last_sim_day", 0)),
		# 12 第 63 行独立隔离账：1,564 + 600 + 136 + 200 + 0 = 2,500
		"cash": {
			"light_village": 1564,
			"dela_coop": 600,
			"carrier": 136,
			"stalls_pool": 200,
			"craftsman": 0,
			"warehouse_owner": 0,
			"player_spent": 0,
		},
		"initial_total_cash": 2500,
		"base_linen_orders": maxi(int(_opts.get("base_linen_orders", 2)), 0),
		"base_salt_orders": 2,
		"cart_slots_max": 3,
		"freight_per_unit": 24,
		"salt_freight_per_unit": 16,
		"carrier_trip_cost": 92,
		"household_benefits": _benefits,
		"has_wood_frame": bool(_opts.get("has_wood_frame", true)),
		"craftsman_free": bool(_opts.get("craftsman_free", true)),
		"old_canopy_usable": bool(_opts.get("old_canopy_usable", false)),
		"warehouse_already_rented": bool(_opts.get("warehouse_already_rented", false)),
		"canopy_built": false,
		"canopy_co_owners": [],
		"third_bolt_in_shop": false,
		"cart_departed": false,
		"resolution": "stalled",
		"carrier_net": 0,
		"market_open": false,
	}
	_s5["canopy_chains"][_cid] = _chain
	return {"ok": true, "chain": _chain}


static func _sum_chain_cash(_c: Dictionary) -> int:
	var _m: Dictionary = _c["cash"]
	return int(_m["light_village"]) + int(_m["dela_coop"]) + int(_m["carrier"]) \
		+ int(_m["stalls_pool"]) + int(_m["craftsman"]) + int(_m["warehouse_owner"]) \
		- int(_m["player_spent"])


# 四种方案：no_intervention / player_subsidize_12 / rent_warehouse_extra_salt / four_stalls_pool_canopy
static func resolve_stall_canopy_chain(_state: Dictionary, _chain_id: String, _action: String, _opts: Dictionary = {}) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("canopy_chains", {}).has(_chain_id):
		return {"ok": false, "reason": "chain_not_found"}
	var _c: Dictionary = _s5["canopy_chains"][_chain_id]
	if str(_c["resolution"]) != "stalled":
		return {"ok": true, "already_resolved": true, "resolution": str(_c["resolution"]), "carrier_net": int(_c["carrier_net"])}

	var _base_freight: int = int(_c["base_linen_orders"]) * 24 + int(_c["base_salt_orders"]) * 16 # 默认 2*24+2*16 = 80
	var _trip_cost: int = int(_c["carrier_trip_cost"]) # 92
	var _m: Dictionary = _c["cash"]

	if _action == "no_intervention":
		_c["resolution"] = "no_intervention"
		_c["cart_departed"] = false
		_c["carrier_net"] = 0
		return {"ok": true, "departed": false, "carrier_net": 0, "total_cash": _sum_chain_cash(_c)}

	if _action == "player_subsidize_12":
		var _gap: int = maxi(_trip_cost - _base_freight, 0)
		if _gap > 0 and not bool(_opts.get("isolated_only", false)):
			if not _deduct_cash(_state, "player", _gap):
				return {"ok": false, "reason": "player_insufficient_cash"}
		_m["player_spent"] = int(_m["player_spent"]) + _gap
		_c["resolution"] = "player_subsidize_12"
		_c["cart_departed"] = true
		_c["carrier_net"] = 0
		return {"ok": true, "departed": true, "player_paid": _gap, "carrier_net": 0, "total_cash": _sum_chain_cash(_c)}

	if _action == "rent_warehouse_extra_salt":
		if bool(_c["warehouse_already_rented"]):
			return {"ok": false, "reason": "warehouse_already_rented"}
		var _new_freight: int = _base_freight + 16 # 80 -> 96
		if _new_freight < _trip_cost:
			return {"ok": false, "reason": "freight_still_below_cost", "freight": _new_freight}
		_m["light_village"] = int(_m["light_village"]) - 12
		_m["warehouse_owner"] = int(_m["warehouse_owner"]) + 12
		var _net: int = _new_freight - _trip_cost # +4
		_m["carrier"] = int(_m["carrier"]) + _net
		_m["light_village"] = int(_m["light_village"]) - _net
		_c["warehouse_already_rented"] = true
		_c["warehouse_owner_lost_self_use"] = true
		_c["resolution"] = "rent_warehouse_extra_salt"
		_c["cart_departed"] = true
		_c["carrier_net"] = _net
		return {"ok": true, "departed": true, "freight": _new_freight, "carrier_net": _net, "total_cash": _sum_chain_cash(_c)}

	if _action == "four_stalls_pool_canopy":
		if bool(_c["old_canopy_usable"]):
			return {"ok": false, "reason": "old_canopy_already_usable"}
		if int(_c["base_linen_orders"]) >= int(_c["cart_slots_max"]):
			return {"ok": false, "reason": "cart_slots_full_queue_next_trip"}
		var _new_f: int = _base_freight + 24 # 若原只有1匹布: 56+24=80 < 92，车仍不走！
		if _new_f < _trip_cost:
			return {"ok": false, "reason": "freight_still_below_cost", "freight": _new_f}

		# 核验四户各自净受益 >= 50（若第 4 户仅赚 20 则拒绝，另三户上限 199 < 200，绝不自动补 1！）
		var _bens: Array = _c["household_benefits"]
		var _willing: int = 0
		var _max_willing_sum: int = 0
		for _b in _bens:
			var _bv: int = int(_b)
			if _bv >= 50:
				_willing += 1
				_max_willing_sum += _bv
		if _willing < 4:
			var _unequal_consent: bool = bool(_opts.get("unequal_split_all_consented", false))
			var _player_topup: int = maxi(int(_opts.get("player_topup", 0)), 0)
			if not (_unequal_consent and (_max_willing_sum + _player_topup) >= 200):
				return {
					"ok": false,
					"reason": "fourth_household_refused",
					"willing_count": _willing,
					"max_willing_sum": _max_willing_sum,
					"auto_fill_blocked": true,
				}

		if not bool(_c["has_wood_frame"]):
			# 缺少木架材料：只收到布，绝不能宣布开市！
			_c["market_open"] = false
			return {"ok": false, "reason": "missing_wood_frame_cannot_open_market", "market_open": false}

		# 四户锁 200；到货后 160 付织户（织户另付第 3 匹运费 24），另 40 仅完工才付独立工匠！
		# 原两匹布与两包盐净流动：德拉合作户净减 40，光村净增 188（=2*160+160-3*24-2*110），车行净增 12（104-92），总账恒为 2,500！
		_m["stalls_pool"] = 0
		_m["dela_coop"] = int(_m["dela_coop"]) - 40 # 600 -> 560
		_m["carrier"] = int(_m["carrier"]) + 12     # 136 -> 148
		if not bool(_c["craftsman_free"]):
			# 工匠临时被叫去修车：布由四户共有，40 工钱释放回四户，不能宣布开市！
			_m["light_village"] = int(_m["light_village"]) + 188 # 1564 -> 1752
			_m["stalls_pool"] = 40
			_c["canopy_co_owners"] = ["stall_1", "stall_2", "stall_3", "stall_4"]
			_c["canopy_built"] = false
			_c["market_open"] = false
			_c["cart_departed"] = true
			_c["carrier_net"] = 12
			_c["resolution"] = "cloth_delivered_waiting_craftsman"
			return {
				"ok": true,
				"canopy_built": false,
				"market_open": false,
				"labor_released_to_stalls": 40,
				"carrier_net": 12,
				"total_cash": _sum_chain_cash(_c),
			}

		_m["light_village"] = int(_m["light_village"]) + 188 # 1564 -> 1752
		_m["craftsman"] = int(_m["craftsman"]) + 40          # 0 -> 40
		_c["canopy_built"] = true
		_c["canopy_co_owners"] = ["stall_1", "stall_2", "stall_3", "stall_4"]
		_c["third_bolt_in_shop"] = false # 第3匹已制成棚，绝不同时放在铺里出售！
		_c["cart_departed"] = true
		_c["carrier_net"] = 12
		_c["market_open"] = true
		_c["resolution"] = "four_stalls_pool_canopy"
		return {
			"ok": true,
			"departed": true,
			"canopy_built": true,
			"carrier_net": 12,
			"balances": _m.duplicate(),
			"total_cash": _sum_chain_cash(_c), # 严格 = 2,500！
		}
	return {"ok": false, "reason": "unknown_action"}


# 第二个集日（严格对齐 12 第四节：棚还在不重买布；不凭空增加城市总购买力；区分晴/雨/无客/玩家离开）
static func simulate_second_market_day(_state: Dictionary, _chain_id: String, _scenario: String, _opts: Dictionary = {}) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("canopy_chains", {}).has(_chain_id):
		return {"ok": false, "reason": "chain_not_found"}
	var _c: Dictionary = _s5["canopy_chains"][_chain_id]
	if not bool(_c.get("canopy_built", false)):
		return {"ok": false, "reason": "canopy_not_built"}

	var _city_customer_budget: int = maxi(int(_opts.get("city_customer_budget", 200)), 0)
	var _bought_duplicate_cloth: bool = false
	var _old_shop_sales: int = 0
	var _new_stall_sales: int = 0
	var _canopy_extra_contribution: int = 0
	var _feedback_line: String = ""

	match _scenario:
		"sunny":
			# 晴天本来就要出摊，棚对当天销量贡献为 0
			_old_shop_sales = _city_customer_budget / 2
			_new_stall_sales = _city_customer_budget - _old_shop_sales
			_canopy_extra_contribution = 0
			_feedback_line = "晴天照常出摊，棚没多招来额外客人。"
		"rainy_with_customers":
			# 雨天且有客：摊户留到下午，按顾客原有预算成交——客人花过的钱绝不能又在原店花一次！
			var _shifted_from_old: int = mini(60, _city_customer_budget)
			_new_stall_sales = _shifted_from_old
			_old_shop_sales = _city_customer_budget - _new_stall_sales
			_canopy_extra_contribution = _shifted_from_old
			_feedback_line = "雨天摊位靠棚留到下午，街口旧店客人少了些，转来摊上买饼。"
		"no_customers":
			# 有棚无人来：零自动客流/税收/好感加成，可移棚/合摊/改日/退出，借棚须共有人同意
			var _borrow_req: bool = bool(_opts.get("borrow_requested", false))
			var _co_owner_ok: bool = bool(_opts.get("co_owners_agreed", false))
			_old_shop_sales = 0
			_new_stall_sales = 0
			_canopy_extra_contribution = 0
			_feedback_line = "今天集上没客人，摊主正商量改日或合摊。"
			return {
				"ok": true, "scenario": _scenario, "bought_duplicate_cloth": _bought_duplicate_cloth,
				"total_sales": 0, "city_budget_cap": _city_customer_budget,
				"borrow_approved": _borrow_req and _co_owner_ok,
				"auto_buffs_added": false, "available_actions": ["relocate", "merge", "reschedule", "exit"],
				"feedback_line": _feedback_line,
			}
		"player_away":
			# 玩家离开：摊户与旧店自主协作（如旧店供货给饼摊），玩家回来只听见真发生过的具体变化
			var _old_shop_supplied: bool = bool(_opts.get("old_shop_supplied_stall", true))
			_new_stall_sales = mini(80, _city_customer_budget)
			_old_shop_sales = _city_customer_budget - _new_stall_sales
			_feedback_line = "饼摊今天还开着，货是街口那家旧店送的。" if _old_shop_supplied else "饼摊按上次余款自己开了半天。"
		_:
			return {"ok": false, "reason": "unknown_scenario"}

	# 守恒核验：旧店 + 新摊销量 <= 城市原有顾客总预算（绝不凭空造购买力！）
	var _total_sales: int = _old_shop_sales + _new_stall_sales
	return {
		"ok": true,
		"scenario": _scenario,
		"bought_duplicate_cloth": _bought_duplicate_cloth,
		"old_shop_sales": _old_shop_sales,
		"new_stall_sales": _new_stall_sales,
		"total_sales": _total_sales,
		"city_budget_cap": _city_customer_budget,
		"within_existing_budget": _total_sales <= _city_customer_budget,
		"canopy_extra_contribution": _canopy_extra_contribution,
		"feedback_line": _feedback_line,
	}


# 不当领主养起村庄（00B 第 150 行）：租工位/买料/付薪，村庄保有公仓税收人口；
# 撤保后连续两趟由 NPC 自主进货、送达、回款并付得出下班工钱，才判定该生意在当地独立存续！
static func start_village_self_sustaining_venture(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage5_disabled"}
	var _s5: Dictionary = ensure_stage5_state(_state)
	var _vid: String = _next_id(_s5, "s5_vent")
	var _guarantee: int = maxi(int(_spec.get("player_guarantee", 60)), 0)
	if _guarantee > 0 and not _deduct_cash(_state, "player", _guarantee):
		return {"ok": false, "reason": "player_insufficient_cash"}
	if _guarantee > 0:
		_s5["escrow_wallets"][_vid] = _guarantee

	var _v: Dictionary = {
		"id": _vid,
		"village_code": str(_spec.get("village_code", C.LOC_WING_VILLAGE)),
		"goods_uid": str(_spec.get("goods_uid", C.GOODS_TIMBER)), # 真实已有现货，绝不改名充成品！
		"return_goods_uid": C.GOODS_BREAD,
		"village_keeps_granary_tax_pop": true,
		"player_guarantee_escrow": _guarantee,
		"guarantee_withdrawn": false,
		"npc_working_cash": maxi(int(_spec.get("npc_seed_cash", 100)), 0),
		"shift_wage": maxi(int(_spec.get("shift_wage", 25)), 1),
		"autonomous_trips_after_withdrawal": 0,
		"self_sustaining_verified": false,
	}
	_s5["village_ventures"][_vid] = _v
	return {"ok": true, "venture": _v}


static func withdraw_village_guarantee(_state: Dictionary, _venture_id: String) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("village_ventures", {}).has(_venture_id):
		return {"ok": false, "reason": "venture_not_found"}
	var _v: Dictionary = _s5["village_ventures"][_venture_id]
	if bool(_v["guarantee_withdrawn"]):
		return {"ok": true, "refunded": 0}
	var _ref: int = int(_v["player_guarantee_escrow"])
	if _ref > 0:
		_s5["escrow_wallets"].erase(_venture_id)
		_credit_cash(_state, "player", _ref)
		_v["player_guarantee_escrow"] = 0
	_v["guarantee_withdrawn"] = true
	return {"ok": true, "refunded": _ref}


static func get_live_village_venture(state: Dictionary, village_code: String) -> Dictionary:
	for venture in get_stage5_readonly(state).get("village_ventures", {}).values():
		if venture.village_code == village_code and venture.get("live", false):
			return venture
	return {}


static func start_live_village_venture(state: Dictionary, village_code: String) -> Dictionary:
	if village_code != C.LOC_WING_VILLAGE or not EconomyMarketPilot1BUtils.is_enabled(state):
		return {"ok": false, "reason": "village_not_supported"}
	if not get_live_village_venture(state, village_code).is_empty():
		return {"ok": false, "reason": "already_operating"}
	# 旧档中未领回的担保接入实车经营，旧算例趟数不计。
	for venture in get_stage5_readonly(state).get("village_ventures", {}).values():
		if venture.village_code == village_code:
			_enable_live_venture(venture)
			return {"ok": true, "venture": venture}
	var result := start_village_self_sustaining_venture(state, {"village_code": village_code, "player_guarantee": 60})
	if result.ok:
		_enable_live_venture(result.venture)
	return result


static func _enable_live_venture(venture: Dictionary) -> void:
	venture.live = true
	venture.autonomous_trips_after_withdrawal = 0
	venture.self_sustaining_verified = false
	venture.last_status = "等村民备齐货物和行粮"


static func try_live_village_dispatch(state: Dictionary, village: MWLocationVillage, venture: Dictionary, day: int) -> void:
	if int(venture.get("last_attempt", -1)) >= day:
		return
	var sv := EconomyMarketPilot1BUtils.ensure_subvillage_entry(state, village.get_location_code())
	if not sv.active_delegations.is_empty():
		venture.last_status = "村队在途或待核销"
		return
	venture.last_attempt = day
	var owner: Dictionary = state.actors[C.ACTOR_WING_VILLAGE]
	var wage := int(venture.shift_wage)
	var dest := ""
	var goods := ""
	var best := 0
	for market in C.CITY_NEIGHBORS[C.LOC_WING_VILLAGE]:
		if EconomyMarketPilot1BUtils.is_route_disrupted(state, C.LOC_WING_VILLAGE, market, day):
			continue
		for uid in [C.GOODS_TIMBER, C.GOODS_WAX]:
			var surplus := EconomyStage2MarketUtils.get_sellable_stock(state, C.ACTOR_WING_VILLAGE, uid) - 2
			if surplus < 1 or not EconomyMarketBgUtils._has_willing_buyer_at(state, market, uid, C.ACTOR_WING_VILLAGE):
				continue
			var margin := EconomyMarketBgUtils.get_node_unit_price(state, market, uid) - wage
			if margin > best:
				best = margin
				dest = market
				goods = uid
	if dest.is_empty():
		venture.last_status = "等买讯或积攒可卖余货"
		return
	var topup := maxi(wage - _get_actor_spendable_cash(state, C.ACTOR_WING_VILLAGE), 0)
	if topup > int(venture.player_guarantee_escrow):
		venture.last_status = "凑不齐赶车人工钱"
		return
	owner.cash += topup
	var result := EconomyMarketPilot1BUtils.try_dispatch_subvillage(village, {
		"outbound_goods": goods, "venture_dest": dest, "driver_wage": wage,
		"venture_id": venture.id, "venture_independent": venture.guarantee_withdrawn,
	})
	if result.ok:
		var s5 := get_stage5_readonly(state)
		venture.player_guarantee_escrow -= topup
		if topup > 0:
			s5.escrow_wallets[venture.id] -= topup
		venture.last_status = "已载%s出发，去%s" % [C.GOODS_LABEL[goods], C.LOCATION_LABEL[dest]]
	else:
		owner.cash -= topup
		venture.last_status = "等行粮、新买讯或可出发的村队"


static func record_live_village_trip(state: Dictionary, delegation: Dictionary, cash_back: int, lost: bool) -> void:
	var venture: Dictionary = get_stage5_readonly(state).get("village_ventures", {}).get(delegation.get("venture_id", ""), {})
	if venture.is_empty():
		return
	var wage := int(venture.shift_wage)
	var return_cost := int(delegation.get("return_purchase_cost", 0))
	var successful: bool = not lost and cash_back + return_cost > wage and delegation.sold_qty > 0 and _get_actor_spendable_cash(state, C.ACTOR_WING_VILLAGE) >= wage
	venture.last_status = "货队遇袭，货款未回" if lost else "售出 %d，实收 %d，工钱 %d%s" % [delegation.sold_qty, cash_back, wage, "，捎回口粮" if return_cost > 0 else ""]
	if delegation.get("venture_independent", false):
		var streak := int(venture.autonomous_trips_after_withdrawal) + 1 if successful else 0
		venture.autonomous_trips_after_withdrawal = mini(streak, 2)
		venture.self_sustaining_verified = streak >= 2


static func run_autonomous_venture_trip(_state: Dictionary, _venture_id: String, _trip_revenue: int, _trip_input_cost: int) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("village_ventures", {}).has(_venture_id):
		return {"ok": false, "reason": "venture_not_found"}
	var _v: Dictionary = _s5["village_ventures"][_venture_id]
	var _wage: int = int(_v["shift_wage"])
	var _cash_before: int = int(_v["npc_working_cash"])
	if _cash_before < _trip_input_cost:
		return {"ok": false, "reason": "npc_insufficient_working_capital"}
	var _cash_after: int = _cash_before - _trip_input_cost + maxi(_trip_revenue, 0) - _wage
	if _cash_after < 0:
		return {"ok": false, "reason": "cannot_afford_next_shift_wage"}
	_v["npc_working_cash"] = _cash_after
	var _can_pay_next: bool = _cash_after >= _wage
	if bool(_v["guarantee_withdrawn"]) and _can_pay_next:
		_v["autonomous_trips_after_withdrawal"] = int(_v["autonomous_trips_after_withdrawal"]) + 1
		if int(_v["autonomous_trips_after_withdrawal"]) >= 2:
			_v["self_sustaining_verified"] = true
	return {
		"ok": true,
		"npc_working_cash": _cash_after,
		"can_pay_next_wage": _can_pay_next,
		"autonomous_trips_after_withdrawal": int(_v["autonomous_trips_after_withdrawal"]),
		"self_sustaining_verified": bool(_v["self_sustaining_verified"]),
	}


# ==================================================================
# 4. 资金周转、资产流动性、店铺交接与旧产业迁移保护（00B 第 82/163-175 行）
# ==================================================================

static func create_working_capital_loan(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage5_disabled"}
	var _s5: Dictionary = ensure_stage5_state(_state)
	var _lender: String = str(_spec.get("lender_id", ""))
	var _borrower: String = str(_spec.get("borrower_id", ""))
	var _principal: int = maxi(int(_spec.get("principal", 0)), 0)
	var _collateral_id: String = str(_spec.get("collateral_id", ""))
	if _lender == "" or _borrower == "" or _principal <= 0:
		return {"ok": false, "reason": "invalid_loan_params"}
	if _collateral_id != "" and _s5["pledged_collateral"].has(_collateral_id):
		return {"ok": false, "reason": "collateral_already_pledged"}
	if not _deduct_cash(_state, _lender, _principal):
		return {"ok": false, "reason": "lender_insufficient_cash"}
	_credit_cash(_state, _borrower, _principal)

	var _lid: String = _next_id(_s5, "s5_loan")
	var _today: int = int(_spec.get("today", int(_state.get("last_sim_day", 0))))
	var _loan: Dictionary = {
		"id": _lid,
		"lender_id": _lender,
		"borrower_id": _borrower,
		"principal": _principal,
		"remaining": _principal,
		"due_day": int(_spec.get("due_day", _today + 10)),
		"repayment_source": str(_spec.get("repayment_source", "next_trip_proceeds")),
		"collateral_id": _collateral_id,
		"default_outcome": str(_spec.get("default_outcome", "seize_collateral_or_suspend_credit")),
		"status": "active",
	}
	_s5["loans"][_lid] = _loan
	if _collateral_id != "":
		_s5["pledged_collateral"][_collateral_id] = _lid
	return {"ok": true, "loan": _loan}


static func repay_loan(_state: Dictionary, _loan_id: String, _amount: int, _discount_settled_mutual: bool = false) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("loans", {}).has(_loan_id):
		return {"ok": false, "reason": "loan_not_found"}
	var _ln: Dictionary = _s5["loans"][_loan_id]
	if str(_ln["status"]) != "active":
		return {"ok": false, "reason": "loan_not_active"}
	var _pay: int = mini(maxi(_amount, 0), int(_ln["remaining"]))
	if _pay > 0:
		if not _deduct_cash(_state, str(_ln["borrower_id"]), _pay):
			return {"ok": false, "reason": "borrower_insufficient_cash"}
		_credit_cash(_state, str(_ln["lender_id"]), _pay)
		_ln["remaining"] = int(_ln["remaining"]) - _pay

	if int(_ln["remaining"]) == 0 or _discount_settled_mutual:
		_ln["remaining"] = 0
		_ln["status"] = "settled_discounted" if _discount_settled_mutual else "repaid"
		var _col: String = str(_ln.get("collateral_id", ""))
		if _col != "":
			_s5["pledged_collateral"].erase(_col)
	return {"ok": true, "paid": _pay, "remaining": int(_ln["remaining"]), "status": str(_ln["status"])}


# 资产流动性核算（00B 第 167 行：50万账面资产，现金2万，明天付3万 → 真正缺口 1 万）
static func evaluate_wealth_liquidity(_assets: Dictionary, _due_tomorrow: int) -> Dictionary:
	var _book_total: int = int(_assets.get("workshop", 0)) + int(_assets.get("shop", 0)) \
		+ int(_assets.get("stock", 0)) + int(_assets.get("receivables", 0)) + int(_assets.get("cash", 0))
	var _cash: int = maxi(int(_assets.get("cash", 0)), 0)
	var _gap: int = maxi(_due_tomorrow - _cash, 0)
	return {
		"book_total": _book_total,
		"liquid_cash": _cash,
		"due_tomorrow": _due_tomorrow,
		"real_cash_gap": _gap,
		"can_pay_from_cash": _gap == 0,
	}


# 店铺交接（00B 第 82 & 163 行）：严格分列自有货/寄存货/债务/老订单/代理权限，代管人绝不可取得他人寄存货！
static func handover_shop_management(_state: Dictionary, _location_code: String, _spec: Dictionary) -> Dictionary:
	if not is_enabled(_state):
		return {"ok": false, "reason": "stage5_disabled"}
	var _s5: Dictionary = ensure_stage5_state(_state)
	var _ho: Dictionary = {
		"location_code": _location_code,
		"owner_id": str(_spec.get("owner_id", "player")),
		"manager_id": str(_spec.get("manager_id", "steward_1")),
		"owned_stock": (_spec.get("owned_stock", {}) as Dictionary).duplicate(true),
		"deposited_stock": (_spec.get("deposited_stock", {}) as Dictionary).duplicate(true), # customer_id -> {uid: qty}
		"debts": (_spec.get("debts", []) as Array).duplicate(true),
		"open_orders": (_spec.get("open_orders", []) as Array).duplicate(true),
		"manager_can_claim_deposits": false, # 硬红线：代管人绝不可取得他人寄存货！
		"old_owner_double_revenue_blocked": true,
		"status": "delegated",
		"last_event": "已按约交班给代管人",
	}
	_s5["handovers"][_location_code] = _ho
	return {"ok": true, "handover": _ho}


static func attempt_claim_deposited_goods(_state: Dictionary, _location_code: String, _requester_id: String, _customer_id: String, _goods_uid: String) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("handovers", {}).has(_location_code):
		return {"ok": false, "reason": "no_handover"}
	var _ho: Dictionary = _s5["handovers"][_location_code]
	# 只有寄存货原主人可取回，代管人绝不能私取！
	if _requester_id != _customer_id:
		return {"ok": false, "reason": "manager_cannot_claim_customer_deposits"}
	var _deps: Dictionary = _ho.get("deposited_stock", {})
	if not _deps.has(_customer_id):
		return {"ok": false, "reason": "no_deposit_for_customer"}
	var _cmap: Dictionary = _deps[_customer_id]
	var _qty: int = int(_cmap.get(_goods_uid, 0))
	if _qty <= 0:
		return {"ok": false, "reason": "empty_deposit"}
	_cmap.erase(_goods_uid)
	if _cmap.is_empty():
		_deps.erase(_customer_id)
	_ho["last_event"] = "旧客%s已取回寄存的%d件货" % [_customer_id, _qty]
	return {"ok": true, "returned_qty": _qty, "goods_uid": _goods_uid}


# 原产业迁入统一市场（防重复结算旧抽象收益 + 有来源的一次性过渡补偿）
static func migrate_fief_to_unified_market(_state: Dictionary, _fief_code: String, _legacy_net_cash: int, _new_net_cash: int, _source_actor_id: String = C.ACTOR_DELA_HH) -> Dictionary:
	var _s5: Dictionary = ensure_stage5_state(_state)
	if _s5["migrated_fiefs"].has(_fief_code):
		return {"ok": true, "already_migrated": true, "compensation_paid": 0}
	var _shortfall: int = maxi(_legacy_net_cash - _new_net_cash, 0)
	var _paid: int = 0
	if _shortfall > 0:
		var _avail: int = _get_actor_spendable_cash(_state, _source_actor_id)
		_paid = mini(_shortfall, _avail)
		if _paid > 0:
			_deduct_cash(_state, _source_actor_id, _paid)
			_credit_cash(_state, "player", _paid)
	_s5["migrated_fiefs"][_fief_code] = {
		"migrated_day": int(_state.get("last_sim_day", 0)),
		"legacy_abstract_disabled": true,
		"compensation_paid": _paid,
		"source_actor": _source_actor_id,
	}
	return {"ok": true, "already_migrated": false, "compensation_paid": _paid, "legacy_abstract_disabled": true}


static func is_fief_migrated_to_unified_market(_fief_code: String) -> bool:
	if not EconomyMarketBgUtils.has_active_state():
		return false
	var _s5: Dictionary = get_stage5_readonly(WSData.economy_data[C.DATA_KEY])
	if _s5.is_empty():
		return false
	return _s5.get("migrated_fiefs", {}).has(_fief_code)


# ==================================================================
# 5. 每日确定性更新、守恒汇总与存盘无损压实
# ==================================================================

# 每城只撮合一个常设工位。家户出钱出料，买方离开或缺钱则留货等下一位。
# 役畜、雇工等按一班服务结算，不转移人物所有权。
const WORKSHOP_PRODUCTS := {
	"mining_smelting": "修车铁件", "forestry": "车用木器", "farming": "两份行粮",
	"livestock": "役畜租班", "military_supply": "军需包", "brewing": "酒桶",
	"luxury": "精制器皿", "trade_pool": "拼车布货", "talent": "带徒工时",
	"livelihood_medicine": "出诊", "captives_migrants": "自愿雇工班次",
}
const SPECIAL_INPUT := {"mining_smelting": "commodity_0001", "livelihood_medicine": "commodity_0023"}
const WORKSHOP_INTERVAL := 14
const FOOD_INTERVAL := 6
const LOCAL_CHOICES := {
	"brewing": "接工匠宴席 · 战时退半订金",
	"luxury": "先租工匠三天 · 归还后再卖",
	"livelihood_medicine": "工匠巡诊 · 多一天，缩短歇业期",
}


# 保留等客的选择。主动收回只释放一次工位，不退工钱、不算销售。
static func reclaim_batch(state: Dictionary, loc: String, industry: String, day: int) -> bool:
	var shop := workshop_info(state, loc)
	if not is_enabled(state) or not shop.has("ready") or shop.industry != industry or shop.has("return_day") or shop.has("local_due"):
		return false
	var owner: Dictionary = state.actors[C.NODE_PRIMARY_ACTOR[loc]]
	if industry in ["military_supply", "trade_pool"]:
		EconomyMarketBgUtils._produce_stock(state, owner, C.GOODS_LINEN, 1)
	elif industry == "farming":
		EconomyMarketBgUtils._produce_stock(state, owner, C.GOODS_BREAD, 2)
	for key in ["ready", "price", "waiting_since"]:
		shop.erase(key)
	_record_steward_batch_result(shop, 0)
	shop.active = false
	shop.next_day = day + 1
	shop.note = "家户收回，未收货款"
	return true


static func _front(state: Dictionary, loc: String) -> bool:
	return EconomyStage6StateFinanceWarUtils.get_stage6_readonly(state).get("active_frontiers", {}).has(loc)


# 本地工匠只动用以前实领的工钱。将合同款单独托管，读档和撤单不重新扣钱。
static func _close_local(state: Dictionary, loc: String, shop: Dictionary, day: int, cancelled := false) -> bool:
	var wallets: Dictionary = get_stage5_readonly(state).escrow_wallets
	var key := "local_" + loc
	var paid := int(wallets.get(key, 0))
	if paid <= 0:
		return false
	wallets.erase(key)
	shop.erase("local_due")
	var refund := paid if cancelled else 0
	var banquet_off: bool = shop.industry == "brewing" and _front(state, loc)
	if not cancelled and banquet_off:
		var decision := execute_industry_decision(state, "brewing", "take_deposit_prep",
			{"deposit": 20, "banquet_cancelled": true, "contract_refund": 10, "brewed_qty": 1})
		refund = paid - int(decision.deposit_kept)
	if refund > 0:
		_credit_cash(state, "artisan_bench_" + loc, refund)
	if cancelled:
		return true
	var owner: String = C.NODE_PRIMARY_ACTOR[loc]
	_credit_cash(state, owner, paid - refund)
	EconomyStage6StateFinanceWarUtils.collect_settled_market_levy(state, loc, owner, paid - refund, day)
	if banquet_off:
		shop.note = "前线撤席，退10留10，酒可转售"
		return true
	if shop.industry == "luxury":
		shop.return_day = day + 3
		shop.note = "收租%d，第%d天归还再卖" % [paid, shop.return_day]
		return true
	_record_steward_batch_result(shop, paid - refund)
	shop.erase("ready")
	shop.erase("price")
	shop.sales = int(shop.get("sales", 0)) + 1
	shop.next_day = day + (7 if shop.industry == "livelihood_medicine" else WORKSHOP_INTERVAL)
	shop.note = "第%d天%s收款%d" % [day, "巡诊" if shop.industry == "livelihood_medicine" else "开席", paid]
	return true


static func workshop_info(state: Dictionary, loc: String) -> Dictionary:
	return get_stage5_readonly(state).get("workshops", {}).get(loc, {})


static func set_workshop(state: Dictionary, loc: String, industry: String, local := false) -> bool:
	if local and not LOCAL_CHOICES.has(industry):
		return false
	if not is_enabled(state) or loc not in C.CITY_LOCATIONS:
		return false
	var s5 := ensure_stage5_state(state)
	if not s5.has("workshops"):
		s5.workshops = {}
	var shop := workshop_info(state, loc)
	if industry == "":
		# 停止续单仍结清在制品和库存，不能通过重开跳过冷却。
		if shop.is_empty():
			return false
		shop.active = false
		return true
	if not WORKSHOP_PRODUCTS.has(industry) or shop.get("active", false) or shop.has("order") or shop.has("ready"):
		return false
	if shop.has("raw_paid") and shop.industry != industry:
		return false
	shop.industry = industry
	shop.erase("local")
	if local:
		shop.local = true
	shop.active = true
	shop.note = "等有预算的买家"
	s5.workshops[loc] = shop
	return true


static func _workshop_buyer(state: Dictionary, loc: String, industry: String, price: int, day: int, lead := 0) -> String:
	if industry == "military_supply":
		var fiscal := EconomyStage6StateFinanceWarUtils.get_stage6_readonly(state)
		var treasury := "pol_" + loc
		if fiscal.get("enabled", false) and fiscal.get("active_frontiers", {}).has(loc) and EconomyStage6StateFinanceWarUtils._get_actor_spendable_cash(state, treasury) >= price + 60:
			return treasury
		return ""
	for id in C.CARRIER_ACTORS:
		var actor: Dictionary = state.actors[id]
		if actor.get("status") != "active":
			continue
		var present: bool = actor.loc == loc and EconomyMarketBgUtils.carrier_available(state, id)
		if not present and lead > 0 and industry == "farming":
			# 仅把在途买讯用于备货，付款和交货仍要求商队在场。
			for trip in state.in_transit:
				if trip.get("actor") == id and trip.get("to") == loc and day + lead >= int(trip.get("arrive_day", 0)) and day < int(trip.get("arrive_day", 0)):
					present = true
					break
		if not present:
			continue
		# 开工和交付都要按现有货量复核。租畜只在下次发车时有效，不能提前超装常规货舱。
		if industry in ["farming", "trade_pool"]:
			var required := 2 if industry == "farming" else 1
			if EconomyMarketBgUtils._get_total_actor_stock(actor) + required > int(actor.get("capacity", C.CARRIER_CAPACITY)):
				continue
		var interval := FOOD_INTERVAL if industry == "farming" else WORKSHOP_INTERVAL
		if int(actor.get("last_workshop_day", -100)) + interval > day + lead:
			continue
		if industry == "livestock" and actor.get("draft_shift", false):
			continue
		if industry in ["talent", "captives_migrants"] and actor.get("crew_shift", false):
			continue
		if industry in ["forestry", "mining_smelting"] and int(actor.get("cart_wear", 0)) < 20:
			continue
		if _get_actor_spendable_cash(state, id) >= price + int(actor.get("safety_cash", C.CARRIER_SAFETY_CASH)):
			return id
	return ""


static func _workshop_price(state: Dictionary, loc: String, industry: String) -> int:
	var cfg: Dictionary = INDUSTRY_CATALOG[industry]
	var base_cost := int(cfg.wage)
	for uid in [cfg.input_goods, cfg.fuel_goods]:
		if uid in C.CORE_GOODS:
			base_cost += EconomyMarketBgUtils.get_node_unit_price(state, loc, uid)
	if SPECIAL_INPUT.has(industry):
		base_cost += EconomyPriceUtils.get_goods_base_price(SPECIAL_INPUT[industry])
	# 工艺加成按成本 24% 比例浮动（保底 16 德里），消除高价值工坊固定 +12 割裂
	var craft_margin := maxi(16, int(round(float(base_cost) * 0.24)))
	return base_cost + craft_margin


# 铁矿和草药不在五种后台货中，必须由玩家在当地交实物，随开工结算一次。
static func supply_workshop(state: Dictionary, loc: String, industry: String, day: int) -> bool:
	var shop := workshop_info(state, loc)
	if not is_enabled(state) or not SPECIAL_INPUT.has(industry) or shop.get("industry") != industry:
		return false
	return _start_workshop_batch(state, loc, shop, day)


static func _start_workshop_batch(state: Dictionary, loc: String, shop: Dictionary, day: int) -> bool:
	if not shop.active or shop.has("order") or shop.has("ready") or day < int(shop.get("next_day", 0)):
		return false
	var industry: String = shop.industry
	var cfg: Dictionary = INDUSTRY_CATALOG[industry]
	var owner: String = C.NODE_PRIMARY_ACTOR[loc]
	var price := _workshop_price(state, loc, industry)
	var buyer := _workshop_buyer(state, loc, industry, price, day, int(cfg.work_days) if industry == "farming" else 0)
	var local: bool = shop.get("local", false)
	var due := price
	var wallets: Dictionary = get_stage5_readonly(state).escrow_wallets
	var artisan := "artisan_bench_" + loc
	if local:
		if industry == "brewing" and _front(state, loc):
			shop.note = "前线暂停新宴席"
			return false
		if industry == "luxury":
			due = maxi(1, price / 4)
		if int(wallets.get(artisan, 0)) < due:
			shop.note = "工匠积薪不足，需%d，可停单改卖商队" % due
			return false
	elif buyer.is_empty():
		shop.note = "等有预算的买家"
		return false
	if cfg.input_goods in C.CORE_GOODS and EconomyStage2MarketUtils.get_sellable_stock(state, owner, cfg.input_goods) <= 2:
		shop.note = "原料不足，保留两份自用"
		return false
	var raw: String = "" if shop.has("raw_paid") else SPECIAL_INPUT.get(industry, "")
	var cost := EconomyPriceUtils.get_goods_base_price(raw) if raw != "" else 0
	if _get_actor_spendable_cash(state, owner) < cost + int(cfg.wage) + C.HH_SAFETY_CASH:
		shop.note = "家户周转不足"
		return false
	var policy: Dictionary = get_stage5_readonly(state).get("steward_policies", {}).get(loc, {})
	if policy.get("enabled", false):
		var checks := evaluate_steward_exceptions(state, loc, day, int(shop.get("steward_loss", 0)))
		if checks.halted or checks.has_exception:
			shop.note = "管家暂缓新单，请查看留粮和周转金。"
			return false
		if cost + int(cfg.wage) > int(policy.buy_cap) or _get_actor_spendable_cash(state, owner) - cost - int(cfg.wage) < int(policy.cash_floor):
			shop.note = "新单支出会超过管家授权。"
			return false
		if cfg.input_goods == C.GOODS_BREAD and EconomyStage2MarketUtils.get_sellable_stock(state, owner, C.GOODS_BREAD) <= int(policy.reserve_bread):
			shop.note = "管家已保留底粮。"
			return false
	if raw != "" and EconomyMarketBgUtils._count_bag_goods(raw) < 1:
		shop.note = "背包缺少原料"
		return false
	var days := int(cfg.work_days) + (1 if local and industry == "livelihood_medicine" else 0)
	var result := start_production_order(state, {"industry": industry, "work_days": days, "owner_id": owner, "buyer_id": buyer,
		"worker_id": "bench_" + loc, "today": day, "decision": "market_batch",
		"output_goods": "batch_" + industry, "available_non_core_input": 1})
	if not result.ok:
		shop.note = "缺燃料或工位被占"
		return false
	shop["batch_cash_spent"] = cost + int(cfg.wage)
	if raw != "":
		if not EconomyMarketBgUtils._remove_goods_from_bag(raw, 1):
			pause_or_cancel_production_order(state, result.order.id, true)
			return false
		_deduct_cash(state, owner, cost)
		_credit_cash(state, "player", cost)
		EconomyIntelUtils.record_leave(raw, 1)
	if local:
		wallets[artisan] -= due
		wallets["local_" + loc] = due
		shop.local_due = due
	shop.erase("raw_paid")
	# 交货时重新确定买方，不保留无效的预约买家。
	for key in ["buyer_id", "loss_bearer", "decision"]:
		result.order.erase(key)
	result.order.workshop_loc = loc
	shop.order = result.order.id
	shop.price = price
	shop.note = "在制，第%d天完工" % result.order.finish_day
	return true


# 商队卸货后、再次发车前结算。日末才查买家会错过当天转运的车队。
static func settle_workshops(state: Dictionary, day: int) -> void:
	var s5 := get_stage5_readonly(state)
	if not s5.get("enabled", false) or not s5.has("workshops") or int(s5.get("workshop_day", -1)) >= day:
		return
	s5.workshop_day = day
	for loc in s5.get("workshops", {}):
		var shop: Dictionary = s5.workshops[loc]
		var industry: String = shop.industry
		if shop.has("order"):
			var order: Dictionary = s5.orders.get(shop.order, {})
			if order.is_empty():
				shop.erase("order")
				continue
			if day < int(order.finish_day) or not complete_production_order(state, shop.order).ok:
				continue
		if not shop.has("ready"):
			if not SPECIAL_INPUT.has(industry) or shop.has("raw_paid"):
				_start_workshop_batch(state, loc, shop, day)
			continue
		if shop.has("local_due"):
			_close_local(state, loc, shop, day)
			continue
		if shop.has("return_day"):
			if day < shop.return_day:
				continue
			shop.erase("return_day")
		var price: int = shop.price
		var buyer := _workshop_buyer(state, loc, industry, price, day)
		if buyer.is_empty() or not EconomyStage6StateFinanceWarUtils._deduct_cash(state, buyer, price):
			if industry == "military_supply" and not _front(state, loc):
				if not shop.has("waiting_since"):
					shop.waiting_since = day
				if day >= shop.waiting_since + 7:
					reclaim_batch(state, loc, industry, day)
					continue
				shop.note = "停战，第%d天拆包回收布料" % (shop.waiting_since + 7)
			else:
				shop.erase("waiting_since")
				shop.note = "已完工，待买家付款"
			continue
		var owner: String = C.NODE_PRIMARY_ACTOR[loc]
		_record_steward_batch_result(shop, price)
		_credit_cash(state, owner, price)
		if state.actors.has(buyer):
			var carrier: Dictionary = state.actors[buyer]
			carrier.last_workshop_day = day
			if industry in ["forestry", "mining_smelting"]:
				carrier.cart_wear = maxi(int(carrier.cart_wear) - 20, 0)
			elif industry == "livestock":
				carrier.draft_shift = true
			elif industry in ["talent", "captives_migrants"]:
				carrier.crew_shift = true
			elif industry in ["farming", "trade_pool"]:
				var uid := C.GOODS_BREAD if industry == "farming" else C.GOODS_LINEN
				var qty := 2 if industry == "farming" else 1
				EconomyMarketBgUtils._produce_stock(state, carrier, uid, qty)
			EconomyStage6StateFinanceWarUtils.collect_settled_market_levy(state, loc, owner, price, day)
		shop.erase("ready")
		shop.erase("price")
		shop.erase("waiting_since")
		shop.next_day = day + (FOOD_INTERVAL if industry == "farming" else WORKSHOP_INTERVAL)
		shop.sales = int(shop.get("sales", 0)) + 1
		shop.note = "第%d天成交 %d 德里" % [day, price]


static func on_daily_tick(_state: Dictionary, _day: int) -> void:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty() or not _s5.enabled:
		return
	_tick_live_canopy(_state, _s5, _day)
	# 1) 推进施工中的地方工程（确定性无随机数）
	for _pid: String in _s5["projects"].keys():
		var _p: Dictionary = _s5["projects"][_pid]
		if int(_p.get("last_project_tick", -1)) >= _day:
			continue
		_p["last_project_tick"] = _day
		if _p.status == "materials_en_route":
			if _day < int(_p.material_day) or EconomyMarketPilot1BUtils.is_route_disrupted(_state, _p.material_origin, _p.location_code, _day):
				continue
			var timber := int(_p.timber_req)
			_s5.escrow_goods[C.GOODS_TIMBER] -= timber
			_state.stats.consumed[C.GOODS_TIMBER] += timber
			_p.status = "building"
			_p.days_built = 0
		elif _p.status == "building":
			advance_project_construction(_state, _pid, 1, _p.get("users", []))
			if _p.status == "operational" and _p.has("material_origin"):
				var wages := int(_s5.escrow_wallets.get(_pid, 0))
				_s5.escrow_wallets.erase(_pid)
				_credit_cash(_state, str(C.NODE_PRIMARY_ACTOR.get(_p.location_code, C.ACTOR_DELA_HH)), wages)
		elif str(_p.get("status", "")) == "operational":
			# 收取工程日维护费（由首位出资方支付给当地居民，余额不足暂停维护并记录）
			var _upkeep: int = int(_p.get("daily_upkeep", 0))
			var _sponsors: Array = _p.get("sponsors", [])
			if _upkeep > 0 and not _sponsors.is_empty():
				var _payer: String = str(_sponsors[0].get("actor_id", ""))
				if _payer != "" and _get_actor_spendable_cash(_state, _payer) >= _upkeep:
					var _loc: String = str(_p["location_code"])
					var _payee: String = str(C.NODE_PRIMARY_ACTOR.get(_loc, C.ACTOR_DELA_HH))
					if _payer != _payee:
						_deduct_cash(_state, _payer, _upkeep)
						_credit_cash(_state, _payee, _upkeep)
					_p["upkeep_paid_days"] = int(_p.get("upkeep_paid_days", 0)) + 1
					_p["unpaid_upkeep_days"] = 0
				elif _payer != "" and _get_actor_spendable_cash(_state, _payer) < _upkeep:
					_p["unpaid_upkeep_days"] = int(_p.get("unpaid_upkeep_days", 0)) + 1
					if int(_p["unpaid_upkeep_days"]) >= 5:
						_p["status"] = "needs_repair"

	# 2) 到期在制工单自动完工入库
	for _oid: String in _s5["orders"].keys():
		var _ord: Dictionary = _s5["orders"][_oid]
		if str(_ord.get("status", "")) == "in_progress" and _day >= int(_ord.get("finish_day", 0)):
			complete_production_order(_state, _oid)
	settle_workshops(_state, _day)


# ------------------------------------------------------------------ 活世界系统联动查询（零开销快路径）

static func has_operational_project(_state: Dictionary, _loc: String, _project_type: String) -> bool:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return false
	for _pid: String in _s5.get("projects", {}).keys():
		var _p: Dictionary = _s5["projects"][_pid]
		if str(_p.get("status", "")) == "operational" and str(_p.get("location_code", "")) == _loc and str(_p.get("project_type", "")) == _project_type:
			return true
	return false


# 已投用的路桥真正缩短两端商路 1 天行程（从而真降脚夫运费并改变同行进场格局）
static func get_route_days_reduction(_state: Dictionary, _from_loc: String, _to_loc: String) -> int:
	if _state.is_empty():
		return 0
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return 0
	if has_operational_project(_state, _from_loc, "bridge") or has_operational_project(_state, _to_loc, "bridge"):
		return 1
	return 0


# 已投用的大仓真正提高当地产区积压停产上限 +4
static func get_market_extra_sale_capacity(state: Dictionary, loc: String) -> int:
	return 1 if has_operational_project(state, loc, "port_or_market") else 0


static func get_node_overstock_bonus(_state: Dictionary, _loc: String) -> int:
	return 4 if has_operational_project(_state, _loc, "granary_warehouse") else 0


# 已投用的城墙塔楼真正降低经过该城商路遇袭风险 35%
static func get_route_raid_reduction_pct(_state: Dictionary, _from_loc: String, _to_loc: String) -> int:
	if has_operational_project(_state, _from_loc, "wall_tower") or has_operational_project(_state, _to_loc, "wall_tower"):
		return 35
	return 0


# 返回当前全部已投用的水渠所在据点（隔日提供真实 +1 黑面包产出）
static func get_operational_canal_locations(_state: Dictionary) -> Array:
	var _out: Array = []
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return _out
	for _pid: String in _s5.get("projects", {}).keys():
		var _p: Dictionary = _s5["projects"][_pid]
		if str(_p.get("status", "")) == "operational" and str(_p.get("project_type", "")) == "canal":
			var _loc: String = str(_p.get("location_code", ""))
			if not _out.has(_loc):
				_out.append(_loc)
	return _out


# 已投用学院：缩短当地人才/学徒工单 1 天工期并登记真实受益师徒
static func get_academy_apprentice_reduction(_state: Dictionary, _loc: String, _record_user: String = "") -> int:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return 0
	for _pid: String in _s5.get("projects", {}).keys():
		var _p: Dictionary = _s5["projects"][_pid]
		if str(_p.get("status", "")) == "operational" and str(_p.get("location_code", "")) == _loc and str(_p.get("project_type", "")) == "academy":
			if _record_user != "":
				var _users: Array = _p.get("users", [])
				if not _users.has(_record_user):
					_users.append(_record_user)
					_p["users"] = _users
				_p["metric_value"] = int(_p.get("metric_value", 0)) + 1
			return 1
	return 0


# 已投用神殿：每十日节庆日为当地真实有现钱的家户增加 +1 蜡块/黑面包节庆采购意愿并记录客流
static func get_temple_festival_demand_bonus(_state: Dictionary, _loc: String, _day: int, _goods_uid: String, _record_user: String = "") -> int:
	if _day <= 0 or _day % 10 != 0:
		return 0
	if _goods_uid != C.GOODS_WAX and _goods_uid != C.GOODS_BREAD:
		return 0
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return 0
	for _pid: String in _s5.get("projects", {}).keys():
		var _p: Dictionary = _s5["projects"][_pid]
		if str(_p.get("status", "")) == "operational" and str(_p.get("location_code", "")) == _loc and str(_p.get("project_type", "")) == "temple":
			if _record_user != "":
				var _users: Array = _p.get("users", [])
				if not _users.has(_record_user):
					_users.append(_record_user)
					_p["users"] = _users
				_p["metric_value"] = int(_p.get("metric_value", 0)) + 1
			return 1
	return 0


# 赫尔加去留与玩家不资助时的真实替代结局：商人合办 / 改用旧设施 / 工匠迁走（零软锁、真账守恒）
static func resolve_helga_project_link(_state: Dictionary, _project_id: String, _opts: Dictionary = {}) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("projects", {}).has(_project_id):
		return {"ok": false, "reason": "project_not_found"}
	var _p: Dictionary = _s5["projects"][_project_id]
	var _player_funded: bool = bool(_opts.get("player_funded", false))
	var _helga_stays: bool = bool(_opts.get("helga_stays", false))
	if _player_funded:
		_p["helga_role"] = "lead_engineer" if _helga_stays else "remote_blueprint"
		return {"ok": true, "outcome": "player_funded", "helga_role": _p["helga_role"]}
	# 玩家不资助：检查当地或邻近商号是否有足够闲钱合办
	var _need_cash: int = maxi(int(_p.get("cash_req", 50)), 1)
	for _cid: String in [C.ACTOR_BLUE_BANNER, C.ACTOR_DELA_CARRIER]:
		if _get_actor_spendable_cash(_state, _cid) >= _need_cash + 300:
			_p["sponsors"] = [{"actor_id": _cid, "share_cash": _need_cash}]
			_p["helga_role"] = "merchant_hired" if _helga_stays else "migrated_to_other_city"
			return {"ok": true, "outcome": "merchant_cofunded", "sponsor": _cid, "helga_role": _p["helga_role"]}
	# 商人也没钱：改用旧设施或工匠迁走，不伪造工程完工
	var _old_ok: bool = bool(_opts.get("old_facility_usable", true))
	if _old_ok:
		_p["status"] = "resolved_by_low_cost"
		_p["helga_role"] = "maintained_old_facility" if _helga_stays else "migrated_to_other_city"
		return {"ok": true, "outcome": "fallback_old_facility", "helga_role": _p["helga_role"]}
	_p["status"] = "craftsman_migrated"
	_p["helga_role"] = "migrated_to_other_city"
	return {"ok": true, "outcome": "craftsman_migrated", "helga_role": _p["helga_role"]}


# 后期放权管事规则（留粮/周转底线/采购上限/允许改道/亏损停手）：日常不弹窗，仅异常时产出原因、可选处理与不处理后果
static func configure_steward_policy(_state: Dictionary, _loc: String, _policy: Dictionary) -> Dictionary:
	var _s5: Dictionary = ensure_stage5_state(_state)
	if not (_s5.get("steward_policies") is Dictionary):
		_s5["steward_policies"] = {}
	var _cfg: Dictionary = {
		"enabled": bool(_policy.get("enabled", true)),
		"reserve_bread": maxi(int(_policy.get("reserve_bread", 2)), 0),
		"cash_floor": maxi(int(_policy.get("cash_floor", 500)), 0),
		"buy_cap": maxi(int(_policy.get("buy_cap", 200)), 0),
		"allow_redirect": bool(_policy.get("allow_redirect", true)),
		"loss_stop_threshold": maxi(int(_policy.get("loss_stop_threshold", 150)), 1),
		"halted_for_loss": false,
		"exceptions": [],
	}
	if _cfg.enabled and _s5.get("workshops", {}).has(_loc):
		_s5["workshops"][_loc]["steward_loss"] = 0
	_s5["steward_policies"][_loc] = _cfg
	return {"ok": true, "loc": _loc, "policy": _cfg}


static func _record_steward_batch_result(shop: Dictionary, payment: int) -> void:
	var expense := int(shop.get("batch_cash_spent", 0))
	shop["steward_loss"] = maxi(0, int(shop.get("steward_loss", 0)) + expense - payment)
	shop.erase("batch_cash_spent")


static func evaluate_steward_exceptions(_state: Dictionary, _loc: String, _day: int, _recent_loss: int = 0) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	var _pols: Dictionary = _s5.get("steward_policies", {}) if (_s5.get("steward_policies") is Dictionary) else {}
	if not _pols.has(_loc):
		return {"has_exception": false, "exceptions": [], "halted": false}
	var _cfg: Dictionary = _pols[_loc]
	if not bool(_cfg.get("enabled", false)):
		return {"has_exception": false, "exceptions": [], "halted": false, "existing_commitments_preserved": true}
	var _aid: String = str(C.NODE_PRIMARY_ACTOR.get(_loc, ""))
	var _actor: Dictionary = _state.get("actors", {}).get(_aid, {})
	var _ex: Array = []
	var _bread: int = int(_actor.get("stock", {}).get(C.GOODS_BREAD, 0))
	if _bread < int(_cfg.get("reserve_bread", 2)):
		_ex.append({
			"day": _day, "loc": _loc, "code": "low_bread_reserve",
			"reason": "留粮跌破底线（现存 %d < 底线 %d）" % [_bread, int(_cfg["reserve_bread"])],
			"options": ["补购口粮", "暂缓开工"],
			"ignore_consequence": "工匠断粮停工，次日无法出货",
		})
	var _cash: int = int(_actor.get("cash", 0))
	if _cash < int(_cfg.get("cash_floor", 500)):
		_ex.append({
			"day": _day, "loc": _loc, "code": "below_cash_floor",
			"reason": "周转现钱跌破底线（%d < %d）" % [_cash, int(_cfg["cash_floor"])],
			"options": ["按授权暂缓新单", "由玩家补周转金"],
			"ignore_consequence": "下一班工钱与采购将被冻结",
		})
	if _recent_loss >= int(_cfg.get("loss_stop_threshold", 150)):
		_cfg["halted_for_loss"] = true
		_ex.append({
			"day": _day, "loc": _loc, "code": "loss_stop_triggered",
			"reason": "近期亏损 %d 触及停手线 %d，管事已暂停新投料" % [_recent_loss, int(_cfg["loss_stop_threshold"])],
			"options": ["改道出清", "维持停工止损"],
			"ignore_consequence": "保持停工，既有承诺仍照约结清，不再扩损",
		})
	_cfg["exceptions"] = _ex.slice(0, 3)
	return {"has_exception": not _ex.is_empty(), "exceptions": _ex, "halted": bool(_cfg.get("halted_for_loss", false))}


# 修复因欠维护停摆的工程（真扣维修费转给当地居民，恢复 operational）
static func repair_project(_state: Dictionary, _project_id: String, _payer_id: String = "player", _repair_cost: int = 30) -> Dictionary:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if not _s5.get("projects", {}).has(_project_id):
		return {"ok": false, "reason": "project_not_found"}
	var _p: Dictionary = _s5["projects"][_project_id]
	if str(_p.get("status", "")) != "needs_repair":
		return {"ok": false, "reason": "project_not_needing_repair"}
	var _cost: int = maxi(_repair_cost, 1)
	if not _deduct_cash(_state, _payer_id, _cost):
		return {"ok": false, "reason": "insufficient_repair_cash"}
	var _loc: String = str(_p.get("location_code", C.LOC_DELA))
	var _payee: String = str(C.NODE_PRIMARY_ACTOR.get(_loc, C.ACTOR_DELA_HH))
	_credit_cash(_state, _payee, _cost)
	_p["status"] = "operational"
	_p["unpaid_upkeep_days"] = 0
	return {"ok": true, "project_id": _project_id, "status": "operational", "paid": _cost}


static func get_stage5_extra_cash(_state: Dictionary) -> int:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return 0
	var _sum: int = 0
	for _wid: String in _s5.get("escrow_wallets", {}).keys():
		_sum += int(_s5["escrow_wallets"][_wid])
	return _sum


static func get_stage5_extra_goods(_state: Dictionary) -> Dictionary:
	var _out: Dictionary = {}
	for _uid: String in C.CORE_GOODS:
		_out[_uid] = 0
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return _out
	var _eg: Dictionary = _s5.get("escrow_goods", {})
	for _uid2: String in C.CORE_GOODS:
		_out[_uid2] = int(_eg.get(_uid2, 0))
	return _out


static func check_stage5_negatives(_state: Dictionary) -> Array:
	var _neg: Array = []
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return _neg
	for _wid: String in _s5.get("escrow_wallets", {}).keys():
		if int(_s5["escrow_wallets"][_wid]) < 0:
			_neg.append("stage5.escrow_wallets." + _wid)
	for _uid: String in _s5.get("escrow_goods", {}).keys():
		if int(_s5["escrow_goods"][_uid]) < 0:
			_neg.append("stage5.escrow_goods." + _uid)
	for _lid: String in _s5.get("loans", {}).keys():
		if int(_s5["loans"][_lid].get("remaining", 0)) < 0:
			_neg.append("stage5.loans.%s.remaining" % _lid)
	return _neg


# 存盘无损压实：只清已结清的旧工单与旧借款，绝不删在制/未还借款/寄存交接/已建工程！
static func compact_stage5_state(_state: Dictionary, _today: int = -1) -> void:
	var _s5: Dictionary = get_stage5_readonly(_state)
	if _s5.is_empty():
		return
	for _oid: String in _s5["orders"].keys().duplicate():
		if str(_s5["orders"][_oid].get("status", "")) in ["completed", "cancelled"]:
			_s5["orders"].erase(_oid)
	for _lid: String in _s5["loans"].keys().duplicate():
		if str(_s5["loans"][_lid].get("status", "")) in ["repaid", "settled_discounted"] and int(_s5["loans"][_lid].get("remaining", 0)) == 0:
			_s5["loans"].erase(_lid)
	for _uid: String in _s5["escrow_goods"].keys().duplicate():
		if int(_s5["escrow_goods"][_uid]) == 0:
			_s5["escrow_goods"].erase(_uid)
	var _hist: Array = _s5.get("settled_history", [])
	while _hist.size() > MAX_HISTORY_5:
		_hist.remove_at(0)
