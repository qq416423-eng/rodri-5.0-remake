# 经营支柱终极总方案 · 交付三核心：墨言全能大地图军师指挥体系 + 隐匿矿洞临时点兵与战后归建
#
# 能力分层：
#   - 无墨言：仅开放开局基础分队单队令（跟随/巡逻/驻守/护商/带商队/召回）
#   - 招到墨言后解锁五大指挥积木 + 手机端大地图点选联动 + 2~3步连环令 + 4档全军一键姿态 + 单队锁定 + 临时点兵归建
#
# 三条硬边界：
#   1. 支援与合击必须走到现场（距离 <= 接战范围），绝不隔空参战或凭军报加战力
#   2. 敢打也要听令（自主接敌 1.2 倍门槛；强攻确认仍须校验敌对、免战、实距与目标有效性）
#   3. 常规休整、不做野外躲藏疗伤（伤兵恢复沿用原版进城/常规规则，无野外隐身回血或百分比死等）
class_name EconomyMoyanCommandUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const D1 = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")
const SQUAD = preload("res://gd/util/EconomySquadSupplyUtils.gd")

const MOYAN_KEY: String = "moyan_command"
const ENGAGEMENT_RANGE: float = 80.0
const RENDEZVOUS_RANGE: float = 60.0

const STANCE_CONVERGE_ASSAULT: String = "converge_assault"        # 全军靠拢总攻
const STANCE_PICK_ISOLATED: String = "pick_isolated"              # 只打落单不碰硬茬
const STANCE_PIN_AND_REINFORCE: String = "pin_and_wait_reinforce" # 遇强敌先牵制等援
const STANCE_PROTECT_TRADE_FIEF: String = "protect_trade_fief"    # 优先保商路与领地

const STANCE_NAMES := {
	STANCE_CONVERGE_ASSAULT: "围杀强敌",
	STANCE_PICK_ISOLATED: "专挑落单",
	STANCE_PIN_AND_REINFORCE: "缠敌待援",
	STANCE_PROTECT_TRADE_FIEF: "护商保地",
}

const ALL_STANCES: Array[String] = [
	STANCE_CONVERGE_ASSAULT,
	STANCE_PICK_ISOLATED,
	STANCE_PIN_AND_REINFORCE,
	STANCE_PROTECT_TRADE_FIEF,
]

const MOYAN_PILLAR_ORDERS: Array[String] = [
	# 1. 协同作战与战术机动
	"pincer_attack", "pin_and_slow", "block_chokepoint", "decoy_lure", "relief_fief", "area_sweep",
	# 2. 后勤输血与兵源运转
	"resupply_squad", "reinforce_frontline", "escort_loot_prisoners",
	# 3. 侦查、盯梢与预警网
	"shadow_track", "picket_watch",
	# 4. 商路护航与敌后破交
	"escort_convoy", "interdict_enemy_trade",
]


static func ensure_moyan_state(_state: Dictionary) -> Dictionary:
	if not (_state.get(MOYAN_KEY) is Dictionary):
		_state[MOYAN_KEY] = {}
	var m: Dictionary = _state[MOYAN_KEY]
	m.merge({"unlocked": false, "on_duty": false, "army_stance": STANCE_PROTECT_TRADE_FIEF,
		"next_batch_id": 1, "next_chain_id": 1})
	for key in ["locked_squads", "chains", "scout_reports", "muster_batches", "map_cmd_mode"]:
		if not (m.get(key) is Dictionary):
			m[key] = {}
	return m


static func set_moyan_status(_state: Dictionary, _unlocked: bool, _on_duty: bool = true) -> Dictionary:
	var _m: Dictionary = ensure_moyan_state(_state)
	_m["unlocked"] = _unlocked
	_m["on_duty"] = _unlocked and _on_duty
	if not _unlocked:
		exit_map_command_mode(_state)
	return _m


static func is_moyan_unlocked(_state: Dictionary) -> bool:
	return bool(ensure_moyan_state(_state).get("unlocked", false))


static func is_order_available(_state: Dictionary, _order_type: String) -> bool:
	if SQUAD.is_basic_order_allowed(_order_type):
		return true
	if MOYAN_PILLAR_ORDERS.has(_order_type):
		return is_moyan_unlocked(_state)
	return false


# ------------------------------------------------------------------ 手机端大地图点选联动（无野外躲藏疗伤）

static func get_map_tap_actions(_state: Dictionary, _target_type: String) -> Array:
	var _has_moyan: bool = is_moyan_unlocked(_state)
	match _target_type:
		"friendly_squad":
			if not _has_moyan:
				return [{"id": "follow", "label": "跟随"}]
			return [
				{"id": "pincer_attack", "label": "支援合击"},
				{"id": "resupply_squad", "label": "送粮补给"},
				{"id": "escort_loot_prisoners", "label": "接走俘虏战利品"},
				{"id": "garrison", "label": "换防顶班"},
			]
		"visible_enemy":
			if not _has_moyan:
				return [{"id": "patrol", "label": "巡逻警戒"}]
			return [
				{"id": "pincer_attack", "label": "全力进攻"},
				{"id": "pin_and_slow", "label": "轻骑缠敌等合围"},
				{"id": "block_chokepoint", "label": "阻击驱离"},
				{"id": "shadow_track", "label": "只盯梢不接战"},
			]
		"caravan_or_cart":
			if not _has_moyan:
				return [{"id": "escort_caravan", "label": "护商"}]
			return [
				{"id": "escort_convoy", "label": "护送到站"},
				{"id": "resupply_squad", "label": "中途接手"},
				{"id": "interdict_enemy_trade", "label": "敌国商队截杀（破交）"},
			]
		"location_or_chokepoint":
			if not _has_moyan:
				return [{"id": "garrison", "label": "驻守"}, {"id": "patrol", "label": "附近巡逻"}]
			return [
				{"id": "garrison", "label": "进城补粮休整"},
				{"id": "reinforce_frontline", "label": "招兵提兵"},
				{"id": "block_chokepoint", "label": "关口阻击布哨"},
				{"id": "relief_fief", "label": "集结救援"},
			]
	return []


# ------------------------------------------------------------------ 1. 协同作战与两条硬边界

# 硬边界1+2：走到现场才参战，禁止隔空锁敌；目标入城/被灭/免战立即清追击
static func evaluate_coordinated_engagement(_squad: Dictionary, _target: Dictionary, _allied_squads_at_scene: Array = []) -> Dictionary:
	if bool(_target.get("in_town", false)) or not bool(_target.get("alive", true)) or bool(_target.get("truce_protected", false)):
		_squad["pursuit_target_uid"] = ""
		return {"can_engage": false, "clear_pursuit": true, "reason": "target_invalid_or_in_town_or_truce"}

	var _dist: float = float(_squad.get("distance_to_target", 999.0))
	if _dist > ENGAGEMENT_RANGE:
		return {"can_engage": false, "clear_pursuit": false, "status": "en_route_to_support", "reason": "must_arrive_physically_no_remote_combat"}

	# 仅统计实际到达现场（distance <= ENGAGEMENT_RANGE）的友军战力，未到场绝不计入！
	var _combined_power: float = float(_squad.get("power", 0.0))
	var _joined_allies: Array = []
	for _ally in _allied_squads_at_scene:
		if _ally is Dictionary and float(_ally.get("distance_to_target", 999.0)) < 32.0 and not bool(_ally.get("in_battle", false)):
			_combined_power += float(_ally.get("power", 0.0))
			_joined_allies.append(str(_ally.get("squad_uid", "")))

	var _enemy_power: float = maxf(float(_target.get("power", 1.0)), 1.0)
	var _force_confirmed: bool = bool(_squad.get("force_attack_confirmed", false))
	var _order: String = str(_squad.get("order", ""))
	# 轻骑缠敌：允许机动高队伍先拖慢敌军移速，等重步合围
	if _order == "pin_and_slow" and _joined_allies.is_empty() and _combined_power < _enemy_power * 1.2:
		return {
			"can_engage": false,
			"pinning_enemy": true,
			"enemy_speed_mult": 0.65,
			"reason": "light_cav_pinning_waiting_for_heavy_converge",
		}

	if _dist >= 32.0:
		return {"can_engage":false,"reason":"await_contact"}
	if _combined_power < _enemy_power * 1.2 and not _force_confirmed:
		return {"can_engage": false, "clear_pursuit": false, "reason": "below_1_2x_power_threshold_needs_confirm"}

	return {
		"can_engage": true,
		"combined_power": _combined_power,
		"joined_allies": _joined_allies,
		"reason": "engaged_physically_at_scene",
	}


# ------------------------------------------------------------------ 2. 后勤输血（物理会面交割，送粮保留回程粮）

static func execute_logistics_rendezvous(
	_sender: Dictionary,
	_receiver: Dictionary,
	_transfer: Dictionary,
	_distance: float
) -> Dictionary:
	if _distance > RENDEZVOUS_RANGE:
		return {"ok": false, "reason": "must_rendezvous_physically"}

	# 送粮方必须保留回程粮
	var _send_food: int = maxi(int(_transfer.get("food_units", 0)), 0)
	var _sender_reserve_food: int = maxi(int(_sender.get("return_reserve_food", 4)), 0)
	var _max_give_food: int = maxi(int(_sender.get("food_units", 0)) - _sender_reserve_food, 0)
	var _actual_food: int = mini(_send_food, _max_give_food)

	var _send_cash: int = mini(maxi(int(_transfer.get("cash", 0)), 0), maxi(int(_sender.get("cash", 0)), 0))
	var _take_prisoners: int = mini(maxi(int(_transfer.get("pickup_prisoners", 0)), 0), maxi(int(_receiver.get("prisoners", 0)), 0))
	var _take_loot_value: int = mini(maxi(int(_transfer.get("pickup_loot_value", 0)), 0), maxi(int(_receiver.get("loot_value", 0)), 0))

	_sender["food_units"] = int(_sender.get("food_units", 0)) - _actual_food
	_receiver["food_units"] = int(_receiver.get("food_units", 0)) + _actual_food
	_sender["cash"] = int(_sender.get("cash", 0)) - _send_cash
	_receiver["cash"] = int(_receiver.get("cash", 0)) + _send_cash
	_receiver["prisoners"] = int(_receiver.get("prisoners", 0)) - _take_prisoners
	_sender["prisoners"] = int(_sender.get("prisoners", 0)) + _take_prisoners
	_receiver["loot_value"] = int(_receiver.get("loot_value", 0)) - _take_loot_value
	_sender["loot_value"] = int(_sender.get("loot_value", 0)) + _take_loot_value

	return {
		"ok": true,
		"transferred_food": _actual_food,
		"transferred_cash": _send_cash,
		"picked_up_prisoners": _take_prisoners,
		"picked_up_loot_value": _take_loot_value,
		"sender_remaining_food": int(_sender["food_units"]),
	}


# ------------------------------------------------------------------ 3. 侦查盯梢（脱离视野只留最后目击点与旧闻）

static func update_scout_shadow_report(_state: Dictionary, _target_uid: String, _in_sight: bool, _loc: String, _power: int, _day: int) -> Dictionary:
	var _m: Dictionary = ensure_moyan_state(_state)
	var _reports: Dictionary = _m["scout_reports"]
	if _in_sight:
		_reports[_target_uid] = {"loc": _loc, "power": _power, "last_seen_day": _day, "in_sight": true, "stale": false}
	else:
		var _prev: Dictionary = _reports.get(_target_uid, {"loc": _loc, "power": _power, "last_seen_day": _day})
		_prev["in_sight"] = false
		_prev["stale"] = true
		_reports[_target_uid] = _prev
	return _reports[_target_uid].duplicate(true)


# ------------------------------------------------------------------ 4. 敌后破交（商战断供，影响敌城物价）

static func execute_trade_interdiction(_state: Dictionary, _enemy_city_loc: String, _goods_uid: String, _intercepted_qty: int, shipment_id: String = "") -> Dictionary:
	if not is_moyan_unlocked(_state):
		return {"ok": false, "reason": "moyan_required"}
	var _qty: int = maxi(_intercepted_qty, 0)
	if _qty <= 0:
		return {"ok": false, "reason": "zero_qty"}
	var shipment: Dictionary = {}
	for item in _state.get("in_transit",[]):
		if not shipment_id.is_empty() and item.get("id") == shipment_id:
			shipment = item
			break
	if not shipment.get("hostile_at_war",false) or not shipment.get("interception_confirmed",false) or shipment.get("interdicted",false) or shipment.get("to") != _enemy_city_loc or shipment.get("goods_uid") != _goods_uid or int(shipment.get("qty",0)) < _qty or not _state.nodes.has(_enemy_city_loc) or not C.CORE_GOODS.has(_goods_uid):
		return {"ok":false,"reason":"invalid_interception"}
	shipment.interdicted = true
	shipment.qty -= _qty
	_state.stats.consumed[_goods_uid] += _qty
	var _nodes: Dictionary = _state.get("nodes", {})
	var _before_bp: int = C.BP_ONE
	var _after_bp: int = C.BP_ONE
	if _nodes.has(_enemy_city_loc) and _nodes[_enemy_city_loc].has("price_bp"):
		_before_bp = int(_nodes[_enemy_city_loc]["price_bp"].get(_goods_uid, C.BP_ONE))
		_after_bp = mini(_before_bp + mini(_qty * 250, 1200), C.PRICE_BP_MAX)
		_nodes[_enemy_city_loc]["price_bp"][_goods_uid] = _after_bp
	return {"ok": true, "enemy_city": _enemy_city_loc, "intercepted_qty": _qty, "price_bp_before": _before_bp, "price_bp_after": _after_bp}


# ------------------------------------------------------------------ 5. 连环令（2~3 步闭环）、全军一键姿态与单队锁定

static func set_squad_locked(_state: Dictionary, _squad_uid: String, _locked: bool) -> void:
	var _m: Dictionary = ensure_moyan_state(_state)
	if _locked:
		_m["locked_squads"][_squad_uid] = true
	else:
		_m["locked_squads"].erase(_squad_uid)


static func is_squad_locked(_state: Dictionary, _squad_uid: String) -> bool:
	return bool(ensure_moyan_state(_state).get("locked_squads", {}).get(_squad_uid, false))


static func set_army_stance(_state: Dictionary, _stance: String, _squads: Array) -> Dictionary:
	if not is_moyan_unlocked(_state):
		return {"ok": false, "reason": "moyan_required"}
	if not ALL_STANCES.has(_stance):
		return {"ok": false, "reason": "invalid_stance"}
	var _m: Dictionary = ensure_moyan_state(_state)
	_m["army_stance"] = _stance
	var _updated: Array = []
	var _skipped_locked: Array = []
	for _sq in _squads:
		if not (_sq is Dictionary):
			continue
		var _suid: String = str(_sq.get("squad_uid", ""))
		if is_squad_locked(_state, _suid):
			_skipped_locked.append(_suid)
			continue
		_sq["applied_stance"] = _stance
		_updated.append(_suid)
	return {"ok": true, "stance": _stance, "updated_squads": _updated, "skipped_locked": _skipped_locked}


static func create_chained_order(_state: Dictionary, _squad_uid: String, _steps: Array, _stop_condition: String = "") -> Dictionary:
	if not is_moyan_unlocked(_state):
		return {"ok": false, "reason": "moyan_required"}
	if _steps.size() < 2 or _steps.size() > 4:
		return {"ok": false, "reason": "chain_length_must_be_2_to_4"}
	if is_squad_locked(_state, _squad_uid):
		return {"ok": false, "reason": "squad_locked_cannot_reassign"}
	var _m: Dictionary = ensure_moyan_state(_state)
	var _cid: String = "chain_%d" % int(_m["next_chain_id"])
	_m["next_chain_id"] = int(_m["next_chain_id"]) + 1
	var _chain: Dictionary = {
		"chain_id": _cid,
		"squad_uid": _squad_uid,
		"steps": _steps.duplicate(true),
		"current_idx": 0,
		"stop_condition": _stop_condition,
		"status": "active", # active | completed | paused_moyan_off_duty | cancelled
	}
	_m["chains"][_squad_uid] = _chain
	return {"ok": true, "chain_id": _cid, "chain": _chain}


static func advance_chained_order(_state: Dictionary, _squad_uid: String) -> Dictionary:
	var _m: Dictionary = ensure_moyan_state(_state)
	if not _m["chains"].has(_squad_uid):
		return {"ok": false, "reason": "no_active_chain"}
	var _ch: Dictionary = _m["chains"][_squad_uid]
	if str(_ch["status"]) != "active":
		return {"ok": false, "reason": "chain_not_active", "status": str(_ch["status"])}
	var _idx: int = int(_ch["current_idx"])
	var _steps: Array = _ch["steps"]
	var _done_step: Dictionary = _steps[_idx]
	_idx += 1
	if _idx >= _steps.size():
		_ch["current_idx"] = _steps.size()
		_ch["status"] = "completed"
		return {"ok": true, "completed_step": _done_step, "chain_completed": true, "next_step": {}}
	# 若墨言离岗，完成当前已确认动作后转待命，不自动启动未确认新步，玩家可手动接管
	if not bool(_m.get("on_duty", false)):
		_ch["current_idx"] = _idx
		_ch["status"] = "paused_moyan_off_duty"
		return {"ok": true, "completed_step": _done_step, "chain_completed": false, "paused_for_manual_takeover": true, "next_step": _steps[_idx]}
	_ch["current_idx"] = _idx
	return {"ok": true, "completed_step": _done_step, "chain_completed": false, "next_step": _steps[_idx]}


# ------------------------------------------------------------------ 6. 隐匿矿洞临时点兵与战后按原队归建

# 预览可抽调兵源（保留各队最低留守、排除英雄/重伤/佣兵合约兵/已借出士兵；绝不动兵）
static func preview_temp_muster(_state: Dictionary, _source_pools: Array, _troop_uid: String, _want_count: int, _target_free_slots: int) -> Dictionary:
	if not is_moyan_unlocked(_state):
		return {"ok": false, "reason": "moyan_required"}
	var _allocations: Array = []
	var _total_avail: int = 0
	var _need_left: int = mini(maxi(_want_count, 0), maxi(_target_free_slots, 0))

	for _pool in _source_pools:
		if not (_pool is Dictionary):
			continue
		var _pool_id: String = str(_pool.get("pool_id", ""))
		var _min_keep: int = maxi(int(_pool.get("min_keep_count", 0)), 0)
		var _eligible_ids: Array = []
		for _s in _pool.get("soldiers", []):
			if not (_s is Dictionary):
				continue
			if str(_s.get("troop_uid", "")) != _troop_uid:
				continue
			if bool(_s.get("is_hero", false)) or bool(_s.get("severely_wounded", false)) or bool(_s.get("is_mercenary_contract", false)):
				continue
			if not str(_s.get("lend_batch_id", "")).is_empty():
				continue # 已借出者不可二次借调
			if _s.get("captured",false) or _s.get("missing",false) or str(_s.get("soldier_instance_id","")).is_empty():
				continue
			_eligible_ids.append(str(_s.get("soldier_instance_id", "")))

		var _can_give: int = maxi(_eligible_ids.size() - _min_keep, 0)
		var _take: int = mini(_can_give, _need_left)
		_allocations.append({
			"pool_id": _pool_id,
			"total_matching": _eligible_ids.size(),
			"min_keep": _min_keep,
			"max_can_give": _can_give,
			"planned_take": _take,
			"planned_ids": _eligible_ids.slice(0, _take),
		})
		_total_avail += _can_give
		_need_left -= _take

	return {
		"ok": true,
		"troop_uid": _troop_uid,
		"requested": _want_count,
		"planned_total": mini(maxi(_want_count, 0), maxi(_target_free_slots, 0)) - _need_left,
		"max_available": _total_avail,
		"allocations": _allocations,
	}


# 确认临时点兵：按原士兵记录转移（保留经验、装备、伤势），打上 origin_pool_id 与 lend_batch_id
static func commit_temp_muster(_state: Dictionary, _source_pools_by_id: Dictionary, _target_squad: Dictionary, _preview: Dictionary, _day: int) -> Dictionary:
	if not is_moyan_unlocked(_state):
		return {"ok": false, "reason": "moyan_required"}
	var _m: Dictionary = ensure_moyan_state(_state)
	var pools := []
	var seen := {}
	for allocation in _preview.get("allocations",[]):
		var id: String = allocation.pool_id
		if not _source_pools_by_id.has(id) or seen.has(id) or id == _target_squad.get("squad_uid"):
			return {"ok":false,"reason":"invalid_pool"}
		seen[id] = true
		pools.append(_source_pools_by_id[id])
	var free: int = int(_target_squad.get("max_capacity",999)) - _target_squad.get("soldiers",[]).size()
	var fresh := preview_temp_muster(_state,pools,str(_preview.get("troop_uid","")),int(_preview.get("planned_total",0)),free)
	if fresh.planned_total <= 0 or fresh.allocations != _preview.allocations:
		return {"ok":false,"reason":"muster_changed"}
	# 按实例编号移动，确认前先确保选中的每个编号只对应一人。
	var counts := {}
	for pool in pools + [_target_squad]:
		for soldier in pool.get("soldiers", []):
			var sid := str(soldier.get("soldier_instance_id", ""))
			counts[sid] = int(counts.get(sid, 0)) + 1
	for allocation in fresh.allocations:
		for sid in allocation.planned_ids:
			if counts.get(sid, 0) != 1:
				return {"ok": false, "reason": "ambiguous_soldier"}
	var _bid: String = "muster_%d" % int(_m["next_batch_id"])
	while _m.muster_batches.has(_bid):
		_m.next_batch_id += 1
		_bid = "muster_%d" % int(_m.next_batch_id)
	_m["next_batch_id"] = int(_m["next_batch_id"]) + 1

	var _moved: Array = []
	var _target_soldiers: Array = _target_squad.get("soldiers", [])
	for _alloc in _preview.get("allocations", []):
		var _pid: String = str(_alloc.get("pool_id", ""))
		var _ids: Array = _alloc.get("planned_ids", [])
		if _ids.is_empty() or not _source_pools_by_id.has(_pid):
			continue
		var _pool: Dictionary = _source_pools_by_id[_pid]
		var _kept: Array = []
		for _s in _pool.get("soldiers", []):
			var _sid: String = str(_s.get("soldier_instance_id", ""))
			if _ids.has(_sid):
				_s["origin_pool_id"] = _pid
				_s["lend_batch_id"] = _bid
				_target_soldiers.append(_s)
				_moved.append({"soldier_instance_id": _sid, "origin_pool_id": _pid})
			else:
				_kept.append(_s)
		_pool["soldiers"] = _kept

	_target_squad["soldiers"] = _target_soldiers
	_m["muster_batches"][_bid] = {
		"batch_id": _bid,
		"target_squad_uid": str(_target_squad.get("squad_uid", "")),
		"day": _day,
		"count": _moved.size(),
		"returned": false,
	}
	return {"ok": true, "batch_id": _bid, "moved_count": _moved.size(), "moved": _moved}


# 战后按原队归建（保留升级/经验；阵亡不补；失踪/被俘单列不重补；原队不在/已满则留在现队列出待归建；防重复归建）
static func return_temp_troops_to_origin(_state: Dictionary, _batch_id: String, _target_squad: Dictionary, _origin_pools_by_id: Dictionary) -> Dictionary:
	var _m: Dictionary = ensure_moyan_state(_state)
	if not _m["muster_batches"].has(_batch_id):
		return {"ok": false, "reason": "batch_not_found"}
	var _batch: Dictionary = _m["muster_batches"][_batch_id]
	if _batch.get("target_squad_uid") != _target_squad.get("squad_uid"):
		return {"ok":false,"reason":"wrong_squad"}
	if bool(_batch.get("returned", false)):
		return {"ok": false, "reason": "batch_already_returned_no_duplicate"}

	var _returned_by_pool: Dictionary = {}
	var _pending_return: Array = []
	var _missing_or_captured: Array = []
	var _kept_in_target: Array = []

	for _s in _target_squad.get("soldiers", []):
		if str(_s.get("lend_batch_id", "")) != _batch_id:
			_kept_in_target.append(_s)
			continue
		if bool(_s.get("captured", false)) or bool(_s.get("missing", false)):
			_missing_or_captured.append(str(_s.get("soldier_instance_id", "")))
			_kept_in_target.append(_s)
			continue
		var _orig_id: String = str(_s.get("origin_pool_id", ""))
		var origin: Dictionary = _origin_pools_by_id.get(_orig_id, {})
		if origin.get("pool_id") != _orig_id or not (origin.get("soldiers") is Array):
			_pending_return.append({"soldier_instance_id": str(_s.get("soldier_instance_id", "")), "origin_pool_id": _orig_id, "reason": "origin_absent_or_disbanded"})
			_kept_in_target.append(_s)
			continue
		var _cap: int = int(origin.get("max_capacity", 999))
		if origin.soldiers.size() >= _cap:
			_pending_return.append({"soldier_instance_id": str(_s.get("soldier_instance_id", "")), "origin_pool_id": _orig_id, "reason": "origin_full"})
			_kept_in_target.append(_s)
			continue

		_s.erase("lend_batch_id")
		_s.erase("origin_pool_id")
		origin.soldiers.append(_s)
		_returned_by_pool[_orig_id] = int(_returned_by_pool.get(_orig_id, 0)) + 1

	_target_squad["soldiers"] = _kept_in_target
	if _pending_return.is_empty() and _missing_or_captured.is_empty():
		_batch["returned"] = true
	return {
		"ok": true,
		"batch_id": _batch_id,
		"returned_by_pool": _returned_by_pool,
		"pending_return": _pending_return,
		"missing_or_captured": _missing_or_captured,
	}


# 单队按原编制补缺（如缺 6 名弓手、营里只有 4 名，则补 4 名并报“仍缺 2 名”，绝不凭空刷兵）
static func replenish_squad_by_template(_squad: Dictionary, _template: Dictionary, _barracks_pool: Dictionary) -> Dictionary:
	var _have_by_uid: Dictionary = {}
	for _s in _squad.get("soldiers", []):
		var _u: String = str(_s.get("troop_uid", ""))
		_have_by_uid[_u] = int(_have_by_uid.get(_u, 0)) + 1

	var _added: Dictionary = {}
	var _still_short: Dictionary = {}
	var _kept_barracks: Array = []
	var _need_by_uid: Dictionary = {}
	for _u in _template.keys():
		var _short: int = maxi(int(_template[_u]) - int(_have_by_uid.get(_u, 0)), 0)
		if _short > 0:
			_need_by_uid[_u] = _short

	for _bs in _barracks_pool.get("soldiers", []):
		var _u: String = str(_bs.get("troop_uid", ""))
		if int(_need_by_uid.get(_u, 0)) > 0:
			_squad["soldiers"].append(_bs)
			_need_by_uid[_u] = int(_need_by_uid[_u]) - 1
			_added[_u] = int(_added.get(_u, 0)) + 1
		else:
			_kept_barracks.append(_bs)
	_barracks_pool["soldiers"] = _kept_barracks

	for _u in _need_by_uid.keys():
		if int(_need_by_uid[_u]) > 0:
			_still_short[_u] = int(_need_by_uid[_u])
	return {"ok": true, "added": _added, "still_short": _still_short}


# ------------------------------------------------------------------ 7. 剧情招募同步、手机端大地图军师点令模式开关、安全轻骑缠敌与事件驱动连环令

# 同步原版墨言招募状态（mod_hero_0002 在队或安顿隐匿矿洞即一次全开全部军师权限，不分级解锁）
static func sync_moyan_unlock_from_ws(_state: Dictionary) -> bool:
	var hero: Dictionary = SoldierUtils.get_json_by_hero_uid("mod_hero_0002") if GlobalSoldierInfo.hero_dic.has("mod_hero_0002") else {}
	var _recruited: bool = (
		WSData.has_hero_in_team("mod_hero_0002")
		or hero.get("current_dialogue_flag", "") in ["ARRIVED", "CHATTING"]
	)
	if _recruited:
		set_moyan_status(_state, true, true)
	return is_moyan_unlocked(_state)


# 手机端大地图【军师令】点选模式开关（彻底避免与主角普通点击移动/对话误触冲突）
static func enter_map_command_mode(_state: Dictionary, _selected_squad_uid: String) -> Dictionary:
	if not is_moyan_unlocked(_state):
		return {"ok": false, "reason": "moyan_required"}
	var _m: Dictionary = ensure_moyan_state(_state)
	_m["map_cmd_mode"] = {"active": true, "selected_squad_uid": _selected_squad_uid}
	return {"ok": true, "active": true, "selected_squad_uid": _selected_squad_uid, "banner": "军师令模式：请点选地图目标（点空白取消）"}


static func exit_map_command_mode(_state: Dictionary) -> void:
	var _m: Dictionary = ensure_moyan_state(_state)
	_m["map_cmd_mode"] = {"active": false, "selected_squad_uid": ""}


static func handle_map_tap_in_command_mode(_state: Dictionary, _target_type: String, _target_uid: String = "", live_map: bool = false) -> Dictionary:
	var _m: Dictionary = ensure_moyan_state(_state)
	var _mode: Dictionary = _m.get("map_cmd_mode", {})
	if not _m.unlocked or not bool(_mode.get("active", false)):
		return {"handled_by_moyan": false, "passthrough_to_player_move": true}
	if _target_type == "blank" or _target_type.is_empty():
		exit_map_command_mode(_state)
		return {"handled_by_moyan": true, "cancelled": true, "actions": []}
	var _actions: Array = get_map_tap_actions(_state, _target_type)
	# 大地图只显示实体分队已能执行的动作。
	if live_map:
		match _target_type:
			"caravan_or_cart":
				_actions = [{"id":"escort","label":"护送商队至返乡"}]
			"friendly_battle":
				_actions = [{"id":"support","label":"赶赴战场，接应友军"}]
			"friendly_squad":
				_actions = [{"id":"support","label":"支援并护卫一天"}, {"id":"supply","label":"送粮后复位"}, {"id":"relieve","label":"接防该队巡区"}, {"id":"rotate","label":"替岗 → 养伤 → 换回"}, {"id":"lend","label":"借出至多五兵 · 留五兵"}, {"id":"return","label":"归还向该队借的兵"}]
			"visible_enemy":
				_actions = [{"id": "pursue", "label": "追击这支敌队"}, {"id": "patrol", "label": "巡逻敌队当前位置"}]
			"location_or_chokepoint":
				_actions = [{"id": "patrol", "label": "在此附近巡逻"}, {"id": "avoid_lords", "label": "巡逻，避开领主"}, {"id":"rest","label":"撤到此处休整"}]
			_:
				_actions = []
	return {
		"handled_by_moyan": true,
		"cancelled": false,
		"selected_squad_uid": str(_mode.get("selected_squad_uid", "")),
		"target_type": _target_type,
		"target_uid": _target_uid,
		"actions": _actions,
	}


# 安全轻骑缠敌（大地图减速牵制，不强插 AI-vs-AI 战斗状态机；重步到达合围圈后同时开战并只结一次战利品）
static func evaluate_safe_pin_and_simultaneous_engage(_light_cav: Dictionary, _heavy_inf: Dictionary, _enemy: Dictionary) -> Dictionary:
	if bool(_enemy.get("in_town", false)) or not bool(_enemy.get("alive", true)):
		return {"phase": "cancelled", "enemy_speed_mult": 1.0, "start_joint_battle": false}
	var _d_cav: float = float(_light_cav.get("distance_to_target", 999.0))
	var _d_heavy: float = float(_heavy_inf.get("distance_to_target", 999.0))
	if _d_cav > ENGAGEMENT_RANGE:
		return {"phase": "cav_approaching", "enemy_speed_mult": 1.0, "start_joint_battle": false}
	if _d_heavy > ENGAGEMENT_RANGE:
		# 轻骑大地图咬住减速，暂不切入结算，等重步合围
		return {"phase": "cav_pinning_slow", "enemy_speed_mult": 0.65, "start_joint_battle": false, "loot_settlements": 0}
	var _combined: float = float(_light_cav.get("power", 0.0)) + float(_heavy_inf.get("power", 0.0))
	var _ep: float = maxf(float(_enemy.get("power", 1.0)), 1.0)
	if _combined < _ep * 1.2 and not bool(_light_cav.get("force_attack_confirmed", false)):
		return {"phase": "hold_needs_confirm", "enemy_speed_mult": 0.65, "start_joint_battle": false}
	return {
		"phase": "simultaneous_joint_battle",
		"enemy_speed_mult": 0.0,
		"start_joint_battle": true,
		"combined_power": _combined,
		"participants": [str(_light_cav.get("squad_uid", "")), str(_heavy_inf.get("squad_uid", ""))],
		"loot_settlements": 1,
	}


# 事件驱动连环令推进（仅匹配实际完成事件才前进，并实时校验收手条件）
static func advance_chained_order_on_event(_state: Dictionary, _squad_uid: String, _event: Dictionary) -> Dictionary:
	var _m: Dictionary = ensure_moyan_state(_state)
	if not _m["chains"].has(_squad_uid):
		return {"ok": false, "reason": "no_active_chain"}
	var _ch: Dictionary = _m["chains"][_squad_uid]
	if str(_ch["status"]) != "active":
		return {"ok": false, "reason": "chain_not_active", "status": str(_ch["status"])}
	if is_squad_locked(_state, _squad_uid):
		_ch["status"] = "cancelled"
		return {"ok": false, "reason": "squad_locked_aborted"}
	# 实时校验收手条件（如粮剩<=1.5天返航、目标失联等）
	if bool(_event.get("stop_condition_triggered", false)):
		_ch["status"] = "stopped_by_condition"
		return {"ok": true, "stopped": true, "reason": str(_event.get("stop_reason", _ch.get("stop_condition", "")))}
	var _idx: int = int(_ch["current_idx"])
	var _cur_step: Dictionary = _ch["steps"][_idx]
	if str(_event.get("act", "")) != str(_cur_step.get("act", "")):
		return {"ok": false, "reason": "event_mismatch_current_step", "expected_act": str(_cur_step.get("act", ""))}
	return advance_chained_order(_state, _squad_uid)



static func toggle_map_command_mode_from_ws(_selected_squad_uid: String = "", _state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not is_moyan_unlocked(_st):
		sync_moyan_unlock_from_ws(_st)
	var _m: Dictionary = ensure_moyan_state(_st)
	var _mode: Dictionary = _m.get("map_cmd_mode", {})
	if bool(_mode.get("active", false)):
		exit_map_command_mode(_st)
		return {"ok": true, "active": false, "label": "军师令: 关"}
	var _res: Dictionary = enter_map_command_mode(_st, _selected_squad_uid)
	return {"ok": bool(_res.get("ok", false)), "active": bool(_res.get("active", false)), "reason": str(_res.get("reason", "")), "label": "军师令: 开" if bool(_res.get("active", false)) else "军师令: 未解锁"}


static func get_army_stance_from_ws(_state: Dictionary = {}) -> String:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	return str(ensure_moyan_state(_st).get("army_stance", STANCE_PROTECT_TRADE_FIEF))


static func apply_army_stance_from_ws(_stance: String, _state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not is_moyan_unlocked(_st):
		sync_moyan_unlock_from_ws(_st)
	var _squads: Array = []
	if WSData.team_node_info is Dictionary:
		for _uid in WSData.team_node_info.keys():
			var _node = WSData.team_node_info[_uid]
			if _node == null or not is_instance_valid(_node):
				continue
			if not ("json" in _node) or not (_node.json is Dictionary):
				continue
			var _j: Dictionary = _node.json
			var _huid: String = str(_j.get("appointed_leader_uid", ""))
			if _huid.is_empty() or EconomySelfCaravanUtils.is_leading_live(_huid) or EconomyDispatchUtils.hero_has_dispatch(_huid):
				continue
			_squads.append({"squad_uid": _huid, "applied_stance": str(_j.get("econ_stance", STANCE_PROTECT_TRADE_FIEF)), "_json_ref": _j})
	var _res: Dictionary = set_army_stance(_st, _stance, _squads)
	if not _res.ok:
		return _res
	for _sq in _squads:
		if _sq.squad_uid not in _res.updated_squads:
			continue
		var _ref: Dictionary = _sq.get("_json_ref", {})
		_ref["econ_stance"] = str(_sq.get("applied_stance", _stance))
	return _res


static func toggle_squad_lock_from_ws(_hero_uid: String, _state: Dictionary = {}) -> bool:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var _next_locked: bool = not is_squad_locked(_st, _hero_uid)
	set_squad_locked(_st, _hero_uid, _next_locked)
	return _next_locked


static func get_moyan_command_summary_text(_state: Dictionary = {}) -> String:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not is_moyan_unlocked(_st):
		sync_moyan_unlock_from_ws(_st)
	var _m: Dictionary = ensure_moyan_state(_st)
	var _unlocked: bool = is_moyan_unlocked(_st)
	var _stance: String = str(_m.get("army_stance", STANCE_PROTECT_TRADE_FIEF))
	var _mode_on: bool = bool(_m.get("map_cmd_mode", {}).get("active", false))
	var _batches: int = int(_m.get("muster_batches", {}).size())
	var _chains: int = 0
	for order in _m.get("chains", {}).values():
		if order.get("status") == "active":
			_chains += 1
	return "墨言全能指挥[%s] | 当前全军姿态:%s | 地图军师令:%s | 活跃连环令:%d | 临时点兵批次:%d" % [
		"已解锁" if _unlocked else "待招募", STANCE_NAMES.get(_stance, "未设置"),
		"开启" if _mode_on else "关闭", _chains, _batches
	] + (" · 上次调度 " + str(_m.last_action) if _m.has("last_action") else "")


static func on_day_pass(_state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not bool(_st.get("enabled", false)):
		return {"ok": false, "unlocked": false}
	if not is_moyan_unlocked(_st):
		sync_moyan_unlock_from_ws(_st)
	var _stance_now: String = get_army_stance_from_ws(_st)
	if is_moyan_unlocked(_st) and _stance_now in [STANCE_PIN_AND_REINFORCE, STANCE_CONVERGE_ASSAULT]:
		_coordinate_reserves(_st)
	elif is_moyan_unlocked(_st) and get_army_stance_from_ws(_st) == STANCE_PROTECT_TRADE_FIEF:
		_coordinate_escorts(_st)
	# 时间流逝不能替代行动完成，只有实际交付/到达事件推进命令。
	return {"ok": true, "unlocked": is_moyan_unlocked(_st), "chains_advanced": 0}


# 批次三：事件驱动驰援与多路合围调度队列（支持「缠敌待援」与「合围夹击」，解除每日1队硬上限，最多并发调度3路）
static func _coordinate_reserves(state: Dictionary) -> void:
	var command := ensure_moyan_state(state)
	var today := int(WSData.get_system_counter())
	if command.get("reserve_day", -1) == today:
		return
	command.reserve_day = today
	var pending := {}
	var ready: Array[MWTeamVillager] = []
	var active_convergers: Array[MWTeamVillager] = []
	for node in WSData.team_node_info.values():
		if not is_instance_valid(node) or not node is MWTeamVillager or not node.is_appointed_squad():
			continue
		var squad: MWTeamVillager = node
		if squad.json.has("field_order"):
			pending[squad.json.field_order.get("target", "")] = true
			continue
		var st_stance: String = str(squad.json.get("econ_stance", ""))
		if st_stance not in [STANCE_PIN_AND_REINFORCE, STANCE_CONVERGE_ASSAULT] or not squad.available_for_squad_battle():
			continue
		var hero: String = squad.json.appointed_leader_uid
		if is_squad_locked(state, hero) or EconomyDispatchUtils.hero_has_dispatch(hero):
			continue
		if squad.moyan_pursuit:
			if st_stance == STANCE_CONVERGE_ASSAULT:
				active_convergers.append(squad)
			continue
		ready.append(squad)
	var used_senders := {}
	var dispatched_logs: Array = []
	# 队列 1：紧急送粮 / 遇险驰援（最多3路并发）
	for _slot in range(3):
		var best := INF
		var sender: MWTeamVillager = null
		var receiver: MWTeamVillager = null
		var action := ""
		for ally in ready:
			if pending.has(ally.json.uid) or used_senders.has(ally.json.uid):
				continue
			var hungry: bool = ally.json.food_stock_value < ally.team_info.get_npc_food_consume_day()
			if not hungry and not ally.check_danger():
				continue
			for reserve in ready:
				if reserve == ally or used_senders.has(reserve.json.uid):
					continue
				if reserve.json.behavior_data.has("cover_for") or reserve.json.behavior_data.get("patrol_radius", 0) <= 0 or reserve.json.behavior_data.has("patrol_mode"):
					continue
				if reserve.check_danger() or reserve.json.food_stock_value <= reserve.team_info.get_npc_food_consume_day() * 3:
					continue
				var distance := ally.global_position.distance_to(reserve.global_position)
				if distance > 480 or (ally.global_position.y > MWTeamVillager.REGION_SPLIT_Y) != (reserve.global_position.y > MWTeamVillager.REGION_SPLIT_Y):
					continue
				var score := distance + (500.0 if hungry else 0.0)
				if score < best:
					best = score
					sender = reserve
					receiver = ally
					action = "supply" if hungry else "support"
		if sender == null or receiver == null:
			break
		if sender.issue_field_order(action, receiver):
			used_senders[sender.json.uid] = true
			pending[receiver.json.uid] = true
			dispatched_logs.append("%s前往%s%s" % [sender.json.team_name, "送粮给" if action == "supply" else "支援", receiver.json.team_name])
	# 队列 2：合围夹击姿态下，为主攻/追敌分队就近调动最多2支侧翼分队同步合围
	for spear in active_convergers:
		if dispatched_logs.size() >= 3:
			break
		for flanker in ready:
			if dispatched_logs.size() >= 3:
				break
			if used_senders.has(flanker.json.uid) or str(flanker.json.get("econ_stance", "")) != STANCE_CONVERGE_ASSAULT:
				continue
			if flanker.check_danger() or flanker.json.food_stock_value <= flanker.team_info.get_npc_food_consume_day() * 2:
				continue
			if (flanker.global_position.y > MWTeamVillager.REGION_SPLIT_Y) == (spear.global_position.y > MWTeamVillager.REGION_SPLIT_Y) and flanker.global_position.distance_to(spear.global_position) <= 520.0:
				if flanker.issue_field_order("support", spear):
					used_senders[flanker.json.uid] = true
					dispatched_logs.append("%s侧翼合围支援%s" % [flanker.json.team_name, spear.json.team_name])
	if not dispatched_logs.is_empty():
		command.reserve_day = today
		command.last_action = "；".join(dispatched_logs)
		if GlobalMessageInterface != null and GlobalMessageInterface.has_method("show_center_message"):
			GlobalMessageInterface.show_center_message("【军师调防】" + command.last_action, 2.6)


# 只调动明确采用护商姿态的常规巡逻。已锁定、替岗、急需补给的队伍留在原岗。
static func _coordinate_escorts(state: Dictionary) -> void:
	var command := ensure_moyan_state(state)
	var day := int(WSData.get_system_counter())
	if not command.on_duty or command.get("escort_day", -1) == day:
		return
	command.escort_day = day
	var best := INF
	var sender: MWTeamVillager
	var leader: MWTeamVillager
	for cart in state.get(EconomySelfCaravanUtils.CARAVANS_KEY, {}).get("list", {}).values():
		if cart.has("escort_uid") or not cart.has("map_team_uid") or cart.status not in ["en_route", "returning"]:
			continue
		var target := WSData.get_team_node(cart.map_team_uid) as MWTeamVillager
		if not is_instance_valid(target) or is_squad_locked(state, cart.leader_uid) or EconomySelfCaravanUtils.moving_cart(target).is_empty():
			continue
		for node in WSData.team_node_info.values():
			if not is_instance_valid(node) or not node is MWTeamVillager or node.json.get("econ_stance") != STANCE_PROTECT_TRADE_FIEF:
				continue
			var guard: MWTeamVillager = node
			if not guard.can_guard_cart(target, cart) or guard.moyan_pursuit or is_squad_locked(state, guard.json.appointed_leader_uid):
				continue
			if guard.json.behavior_data.get("patrol_radius", 0) <= 0 or guard.json.behavior_data.has("patrol_mode") or guard.check_danger():
				continue
			if guard.json.food_stock_value <= guard.team_info.get_npc_food_consume_day() * 3:
				continue
			var distance := guard.global_position.distance_to(target.global_position)
			if distance > 450:
				continue
			var score := distance - (500.0 if cart.has("encounter") else 0.0)
			if score < best:
				best = score
				sender = guard
				leader = target
	if sender != null and sender.issue_field_order("escort", leader):
		command.last_action = "%s前往护送%s" % [sender.json.team_name, leader.json.team_name]
		if GlobalMessageInterface != null and GlobalMessageInterface.has_method("show_center_message"):
			GlobalMessageInterface.show_center_message("【军师护商】" + command.last_action, 2.6)


# ------------------------------------------------------------------ 墨言实时军情预警与一键批量调度

static func collect_tactical_alerts(_state: Dictionary = {}) -> Array:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	var alerts: Array = []
	if WSData != null and WSData.team_node_info is Dictionary:
		for node in WSData.team_node_info.values():
			if not is_instance_valid(node) or not (node is MWTeamVillager) or node.is_queued_for_deletion() or not node.is_appointed_squad():
				continue
			var sq: MWTeamVillager = node
			var sname: String = str(sq.json.get("team_name", "分队"))
			var suid: String = str(sq.json.get("uid", ""))
			var h_uid: String = str(sq.json.get("appointed_leader_uid", ""))
			if sq.get_current_battle_id() != "":
				alerts.append({
					"type": "raid", "severity": "high", "team_uid": suid, "hero_uid": h_uid,
					"text": "【遇袭交战】%s 正在与敌接战，可派邻近分队驰援。" % sname,
				})
			if sq.team_info != null:
				var daily: float = sq.team_info.get_npc_food_consume_day()
				var food_days: float = (float(sq.json.get("food_stock_value", 0.0)) / daily) if daily > 0.0 else 99.0
				if daily > 0.0 and food_days < 2.0:
					alerts.append({
						"type": "low_food", "severity": "high" if food_days < 1.0 else "medium",
						"team_uid": suid, "hero_uid": h_uid,
						"text": "【缺粮预警】%s 仅余 %.1f 天口粮，建议立即回城补粮。" % [sname, food_days],
					})
				if sq.team_info.count > 0 and float(sq.team_info.hurt_nop) >= maxf(2.0, float(sq.team_info.count) * 0.40):
					alerts.append({
						"type": "wounded", "severity": "medium", "team_uid": suid, "hero_uid": h_uid,
						"text": "【伤员过多】%s 现有伤兵 %d 人，建议轮换或进村休整。" % [sname, int(sq.team_info.hurt_nop)],
					})
	for cart in EconomySelfCaravanUtils.ensure_caravans_store(_st).get("list", {}).values():
		if not (cart is Dictionary) or not EconomySelfCaravanUtils._is_caravan_active(cart):
			continue
		if str(cart.get("status", "")) == "idle" and bool(cart.get("trip_completed", false)) and not bool(cart.get("standing_loop", false)):
			var loc_name: String = EconomyMarketBgConstants.LOCATION_LABEL.get(str(cart.get("origin_loc", "")), "出发地")
			alerts.append({
				"type": "idle_caravan", "severity": "low", "caravan_id": str(cart.get("caravan_id", "")),
				"text": "【商队待命】%s 商队已返港停歇，可领款或开启自动循环。" % loc_name,
			})
		elif str(cart.get("status", "")) in ["en_route", "returning"] and str(cart.get("escort_uid", "")).is_empty():
			var _tgt_loc: String = str(cart.get("origin_loc", "")) if str(cart.get("status", "")) == "returning" else str(cart.get("dest_loc", ""))
			var dst_name: String = EconomyMarketBgConstants.LOCATION_LABEL.get(_tgt_loc, "目的地")
			alerts.append({
				"type": "unescorted_caravan", "severity": "medium", "caravan_id": str(cart.get("caravan_id", "")),
				"text": "【商队孤行】发往%s的在途商队暂无护航，可一键派队护送。" % dst_name,
			})
	return alerts


static func dispatch_batch_order(action: String, _state: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = _state if not _state.is_empty() else EconomyMarketBgUtils.get_state()
	if not is_moyan_unlocked(_st):
		return {"ok": false, "count": 0, "summary": "救治墨言并安顿后可使用军师批量调度。"}
	var day: int = int(WSData.get_system_counter())
	var count: int = 0
	var player: MWTeam = WSData.get_player_team_node()
	if not (WSData.team_node_info is Dictionary):
		return {"ok": false, "count": 0, "summary": "暂无可调度分队。"}
	for node in WSData.team_node_info.values():
		if not is_instance_valid(node) or not (node is MWTeamVillager) or node.is_queued_for_deletion() or not node.is_appointed_squad():
			continue
		var sq: MWTeamVillager = node
		var h_uid: String = str(sq.json.get("appointed_leader_uid", ""))
		if is_squad_locked(_st, h_uid) or EconomyDispatchUtils.hero_has_dispatch(h_uid) or sq.get_current_battle_id() != "":
			continue
		if action == "recall_low_supply":
			if sq.team_info == null:
				continue
			var daily: float = sq.team_info.get_npc_food_consume_day()
			var low_food: bool = daily > 0.0 and float(sq.json.get("food_stock_value", 0.0)) < daily * 2.0
			var wounded: bool = sq.team_info.count > 0 and float(sq.team_info.hurt_nop) >= maxf(2.0, float(sq.team_info.count) * 0.40)
			if not low_food and not wounded:
				continue
			var rest_loc: String = sq._find_nearest_friendly_location_code() if sq.has_method("_find_nearest_friendly_location_code") else ""
			if rest_loc.is_empty():
				rest_loc = EconomyMarketBgConstants.LOC_KRISTALA
			sq.json.field_order = {
				"action": "rest",
				"location": rest_loc,
				"previous": sq.json.get("behavior_data", {}).duplicate(true),
				"deadline": day + 5,
			}
			sq.change_status_to_thinking()
			count += 1
		elif action == "converge_nearby":
			if sq.json.has("field_order"):
				continue
			if sq.team_info != null and not sq.check_danger() and float(sq.json.get("food_stock_value", 0.0)) > sq.team_info.get_npc_food_consume_day() * 2.0:
				for other in WSData.team_node_info.values():
					if other != sq and is_instance_valid(other) and not other.is_queued_for_deletion() and other is MWTeamVillager and other.is_appointed_squad():
						if (other.global_position.y > MWTeamVillager.REGION_SPLIT_Y) == (sq.global_position.y > MWTeamVillager.REGION_SPLIT_Y) and (other.check_danger() or other.moyan_pursuit) and sq.global_position.distance_to(other.global_position) <= 560.0:
							if sq.issue_field_order("support", other):
								count += 1
								break
		elif action == "rally_all":
			if is_instance_valid(player) and not player.is_in_location:
				sq.clear_field_order()
				sq.json.behavior_data = {
					"patrol_origin_position": player.global_position,
					"patrol_radius": 240,
					"move_distance_interval": [25, 60],
				}
				sq.change_status_to_thinking()
				count += 1
		elif action == "auto_escort_caravans":
			if sq.json.has("field_order") or EconomySelfCaravanUtils.is_leading_live(h_uid):
				continue
			for target in WSData.team_node_info.values():
				if not is_instance_valid(target) or target == sq or not (target is MWTeamVillager):
					continue
				var cart: Dictionary = EconomySelfCaravanUtils.moving_cart(target)
				if not cart.is_empty() and not cart.has("escort_uid"):
					if sq.order_escort(target):
						count += 1
						break
	var msg: String = ""
	match action:
		"recall_low_supply":
			msg = "已令 %d 支缺粮/重伤分队就近回城补给休整。" % count if count > 0 else "当前暂无需要紧急补粮或休整的未锁定分队。"
		"auto_escort_caravans":
			msg = "已指派 %d 支空闲分队前往护送在途商队。" % count if count > 0 else "当前暂无空闲分队或无待护航的在途商队。"
		"converge_nearby":
			msg = "已令 %d 支附近健康分队侧翼合围驰援交战友军。" % count if count > 0 else "当前附近暂无交战/追敌中的友军或无可用侧翼分队。"
		"rally_all":
			msg = "已召回 %d 支未锁定分队向主队靠拢。" % count if count > 0 else "当前暂无可归拢的未锁定分队（需主队在大地图上）。"
		_:
			msg = "未知批量指令。"
	return {"ok": count > 0, "count": count, "summary": msg}


# 批次三：将副将协同评估接入真实分队侦察与战备属性（不再仅停留于测试）
static func compute_squad_synergy_bonus(squad_json: Dictionary) -> Dictionary:
	var leader_uid: String = str(squad_json.get("appointed_leader_uid", ""))
	if leader_uid.is_empty():
		return {"scan_bonus": 0.0, "tier": "none"}
	var _raw_h = SoldierUtils.get_json_by_hero_uid(leader_uid)
	var hinfo: Dictionary = _raw_h if _raw_h is Dictionary else {}
	var deputy_uid: String = str(squad_json.get("deputy_hero_uid", ""))
	var traits: Array = []
	if int(hinfo.get("skill_manage", 0)) >= 3:
		traits.append("logistics")
	if int(hinfo.get("level", 1)) >= 8:
		traits.append("scout")
	if not deputy_uid.is_empty():
		traits.append("deputy_paired")
	var deps: Array = [{"hero_uid": deputy_uid, "role": "scout", "active": true}] if not deputy_uid.is_empty() else []
	var syn: Dictionary = EconomySquadSupplyUtils.evaluate_deputy_synergy(
		{"hero_uid": leader_uid, "traits": traits, "skill_manage": int(hinfo.get("skill_manage", 0))},
		deps,
		{"stance": str(squad_json.get("econ_stance", ""))}
	)
	var bonus_px: float = 0.0
	if not deputy_uid.is_empty():
		bonus_px += 12.0
	if bool(syn.get("ok", false)) and int(syn.get("synergy_score", 0)) >= 2:
		bonus_px += 6.0
	return {"scan_bonus": bonus_px, "tier": "high" if bonus_px >= 12.0 else ("mid" if bonus_px > 0.0 else "none")}
