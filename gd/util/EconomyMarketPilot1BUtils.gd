# 经营支柱 第一阶段 1B：商队独立盈亏改线 + 多村镇实货扩展 + 玩家大额扫货/断供恢复 + 领主/英雄分队粮饷核账
#
# 建立在 1A（EconomyMarketPilot1AUtils）之上，严格遵循《00-第一阶段制作任务书》1B 与《08-玩家走远后的队伍与钱粮》：
#   1. 普通商队（MWTeamMerchantConvoy）独立承担盈亏并改变路线：
#      - 持久化 caravan_trip_id + team_uid 绑定真实大地图商队；实车物理抵达才交割（绝不按预计日自动结算）
#      - 商号真掏本钱采购、预留车队工钱、装真实行粮；到站查买方真实缺口/预算/价格，允许部分/零成交与顺路返程采购
#      - 回总部先交割并支付车夫工钱（即使亏损/零成交仍须支付），结算真实盈亏（realized_profit）并写入 route_ledger
#      - 亏损/扑空/遇袭后下趟真正改路线、换货品、缩量、清仓或停班，绝不无脑重复亏损路线
#   2. 分批扩展多村镇（翼村 MWVillage0012 -> 克里斯塔拉、铁锚村 MWVillage0014 -> 德拉）：
#      - 铁锚村实产盐送德拉、翼村实产蜡/木送克里斯塔拉换面包/布，所有家户与赶车人钱包均从原主体实扣拆分，零凭空造钱货
#   3. 断路与玩家大额扫货后的真实恢复：
#      - 支持路线受阻/断路标记（route_disruptions），受阻时商队绕道或暂缓；恢复后或玩家大额买空本地库存后，
#        由真实价差与缺口自然驱动商队改道补货与产区复产，绝不按天白送钱粮
#   4. 领主（lord_hero_0003 德拉领主）与英雄分队（appointed_leader_uid）粮饷核账：
#      - 领主补兵同时核验粮仓口粮（含 4 天巡逻 + 1 天余粮）与军费（先保旧兵再招新兵），钱多粮少缩招/等粮、粮多钱少推迟新招
#      - 领主复出从真实领地金库/粮仓拨付，不再凭空刷随机开局钱粮
#      - 英雄分队严格隔离（不当村民/商队运货、不重发军饷），支持显式配粮与采购上限，失联绝不隔空扣主队背包，读旧档不散队
class_name EconomyMarketPilot1BUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const P1A = preload("res://gd/util/EconomyMarketPilot1AUtils.gd")

const PILOT_1B_KEY: String = "pilot_1b"
const TRANSIT_MODE_1B: String = "physical_1b"
const TEAM_CARAVAN_TRIP_KEY: String = "pilot_1b_trip_id"
const TEAM_CARAVAN_CARRIER_KEY: String = "pilot_1b_carrier_id"
const TEAM_SUBVILLAGE_DEL_KEY: String = "pilot_1b_village_del_id"
const TEAM_SUBVILLAGE_LOC_KEY: String = "pilot_1b_village_loc"

const PILOT_LORD_UID: String = "lord_hero_0003"     # 德拉领主（管辖 MWCity0003 德拉、MWVillage0013 光村、MWVillage0014 铁锚村）
const PILOT_LORD_HOME_CITY: String = C.LOC_DELA

const CARAVAN_CREW_WAGE_BASE: int = 45
const CARAVAN_NOP_DEFAULT: int = 12
const CARAVAN_LOSS_COOLDOWN_DAYS: int = 4
const CARAVAN_RAID_COOLDOWN_DAYS: int = 6

const LORD_PATROL_DAYS_DEFAULT: int = 4
const LORD_RESERVE_DAYS_DEFAULT: int = 1
const LORD_RECRUIT_COST_PER_SOLDIER: int = 25
const LORD_DAILY_WAGE_PER_SOLDIER: int = 1
const LORD_INITIAL_TREASURY_CARVE: int = 400
const LORD_INITIAL_GRANARY_BREAD_CARVE: int = 2

const MAX_HISTORY_1B: int = 3
const TRIP_TYPE_SELF_OPERATED: String = "self_operated"
const TRIP_TYPE_FREIGHT_CONSIGNMENT: String = "freight_consignment"

# 分批扩展的多村镇档案（光村已由 1A 管理；1B 扩展翼村与铁锚村）
const SUBVILLAGE_CONFIG: Dictionary = {
	"MWVillage0012": {
		"name": "水晶之河·翼村",
		"dest_loc": C.LOC_KRISTALA,
		"source_actor": C.ACTOR_WING_VILLAGE,
		"outbound_goods": C.GOODS_WAX,
		"alt_outbound_goods": C.GOODS_TIMBER,
		"return_goods": C.GOODS_BREAD,
		"driver_id": "wing_driver_hh",
		"driver_carve_cash": 75,
		"driver_wage": 28,
		"home_buffer": 2,
		"return_target": 4,
		"return_cap": 1,
		"separate_owner": false,
	},
	"MWVillage0014": {
		"name": "铁锚村",
		"dest_loc": C.LOC_DELA,
		"source_actor": C.ACTOR_DELA_HH,
		"outbound_goods": C.GOODS_SALT,
		"alt_outbound_goods": C.GOODS_LINEN,
		"return_goods": C.GOODS_BREAD,
		"driver_id": "iron_anchor_driver_hh",
		"driver_carve_cash": 70,
		"owner_carve_cash": 260,
		"owner_carve_salt": 2,
		"owner_carve_bread": 2,
		"driver_wage": 25,
		"home_buffer": 0,
		"return_target": 3,
		"return_cap": 1,
		"separate_owner": true,
	},
}

# 4 座商号总部大城映射到对应自主商号
const HUB_CITY_TO_CARRIER: Dictionary = {
	C.LOC_KRISTALA: C.ACTOR_BLUE_BANNER,
	C.LOC_DELA: C.ACTOR_DELA_CARRIER,
	C.LOC_TELEN: C.ACTOR_STEPPE_CARAVAN,
	C.LOC_IDORA: C.ACTOR_OASIS_GUILD,
}


# ------------------------------------------------------------------ 状态初始化与开关（嵌套在 nodes[DELA] 内，零新增深度1条目）

static func ensure_1b_state(_state: Dictionary, _carve_accounts: bool = true) -> Dictionary:
	var _nodes: Dictionary = _state.get("nodes", {})
	if not _nodes.has(C.LOC_DELA):
		return {}
	var _dnode: Dictionary = _nodes[C.LOC_DELA]
	var _existing = _dnode.get(PILOT_1B_KEY)
	if _existing is Dictionary and not (_existing as Dictionary).is_empty():
		_repair_1b_fields(_state, _existing as Dictionary)
		return _existing as Dictionary

	var _day: int = int(_state.get("last_sim_day", 0))
	var _actors: Dictionary = _state.get("actors", {})

	# 拆分多村镇赶车人 & 铁锚村独立户（全部从原主体实扣，总钱货误差恒为 0！）
	var _subvillages: Dictionary = {}
	for _vcode: String in SUBVILLAGE_CONFIG.keys():
		var _cfg: Dictionary = resolve_subvillage_config(_vcode)
		var _src_id: String = str(_cfg["source_actor"])
		var _drv_cash: int = 0
		var _own_cash: int = 0
		var _own_stock: Dictionary = _zero_stock()
		if _carve_accounts and _actors.has(_src_id):
			var _src: Dictionary = _actors[_src_id]
			var _want_drv: int = int(_cfg["driver_carve_cash"])
			_drv_cash = mini(_want_drv, P1A.get_actor_spendable_cash(_src))
			_src["cash"] = int(_src["cash"]) - _drv_cash
			if bool(_cfg.get("separate_owner", false)):
				var _want_own: int = int(_cfg.get("owner_carve_cash", 0))
				_own_cash = mini(_want_own, P1A.get_actor_spendable_cash(_src))
				_src["cash"] = int(_src["cash"]) - _own_cash
				var _want_salt: int = int(_cfg.get("owner_carve_salt", 0))
				var _take_salt: int = mini(_want_salt, EconomyStage2MarketUtils.get_sellable_stock(_state, _src_id, C.GOODS_SALT))
				_src["stock"][C.GOODS_SALT] = int(_src["stock"].get(C.GOODS_SALT, 0)) - _take_salt
				_own_stock[C.GOODS_SALT] = _take_salt
				var _want_bread: int = int(_cfg.get("owner_carve_bread", 0))
				var _take_bread: int = mini(_want_bread, EconomyStage2MarketUtils.get_sellable_stock(_state, _src_id, C.GOODS_BREAD))
				_src["stock"][C.GOODS_BREAD] = int(_src["stock"].get(C.GOODS_BREAD, 0)) - _take_bread
				_own_stock[C.GOODS_BREAD] = _take_bread
		var _dest_loc: String = str(_cfg["dest_loc"])
		var _out_uid: String = str(_cfg["outbound_goods"])
		_subvillages[_vcode] = {
			"village_code": _vcode,
			"dest_loc": _dest_loc,
			"outbound_goods": _out_uid,
			"return_goods": str(_cfg["return_goods"]),
			"separate_owner": bool(_cfg.get("separate_owner", false)),
			"owner_wallet": {
				"cash": _own_cash,
				"reserved_cash": 0,
				"stock": _compact_stock(_own_stock),
			},
			"driver_hh": {
				"id": str(_cfg["driver_id"]),
				"cash": _drv_cash,
				"stock": {},
				"total_wages_received": 0,
			},
			"intel": {
				"known_price": EconomyMarketBgUtils.get_node_unit_price(_state, _dest_loc, _out_uid),
				"known_demand": 2,
				"intel_day": _day,
			},
			"last_trip": {},
			"active_delegations": {},
			"food_pool": 0.0,
		}

	# 拆分试点领主（德拉领主 lord_hero_0003）金库与粮仓（严格从德拉真实钱包与面包库存划拨，绝不凭空造钱粮！）
	var _lord_cash: int = 0
	var _lord_bread: int = 0
	if _carve_accounts and _actors.has(C.ACTOR_DELA_HH):
		var _dela_hh: Dictionary = _actors[C.ACTOR_DELA_HH]
		_lord_cash = mini(LORD_INITIAL_TREASURY_CARVE, P1A.get_actor_spendable_cash(_dela_hh))
		_dela_hh["cash"] = int(_dela_hh["cash"]) - _lord_cash
		_lord_bread = mini(LORD_INITIAL_GRANARY_BREAD_CARVE, EconomyStage2MarketUtils.get_sellable_stock(_state, C.ACTOR_DELA_HH, C.GOODS_BREAD))
		_dela_hh["stock"][C.GOODS_BREAD] = int(_dela_hh["stock"].get(C.GOODS_BREAD, 0)) - _lord_bread

	var _p1b: Dictionary = {
		"version": 1,
		"enabled": true,
		"caravans_enabled": true,
		"subvillages_enabled": true,
		"lord_supply_enabled": true,
		"caravan_trips": {},
		"caravan_history": [],
		"carrier_ledgers": {},
		"route_disruptions": {},
		"subvillages": _subvillages,
		"lord_supply": {
			PILOT_LORD_UID: {
				"home_city": PILOT_LORD_HOME_CITY,
				"treasury_cash": _lord_cash,
				"granary_bread_units": _lord_bread,
				"granary_food_points": 0.0,
				"in_field_food_units": 0,
				"enable_food_consume": false,
				"total_recruited": 0,
				"deferred_recruits": 0,
				"revive_count": 0,
			}
		},
		"hero_squads": {},
		"stats_lost": {},
		"stats_lost_cash": 0,
		"pop_stats": {
			"caravan_out": 0,
			"caravan_casualties": 0,
			"village_out": 0,
			"village_casualties": 0,
		},
	}
	_dnode[PILOT_1B_KEY] = _p1b
	return _p1b


static func get_1b_readonly(_state: Dictionary) -> Dictionary:
	var _nodes = _state.get("nodes")
	if not (_nodes is Dictionary) or not _nodes.has(C.LOC_DELA):
		return {}
	var _dnode = _nodes[C.LOC_DELA]
	if not (_dnode is Dictionary):
		return {}
	var _p = _dnode.get(PILOT_1B_KEY)
	return _p if (_p is Dictionary) else {}


static func _repair_1b_fields(_state: Dictionary, _p1b: Dictionary) -> void:
	if not _p1b.has("enabled"):
		_p1b["enabled"] = true
	if not _p1b.has("caravans_enabled"):
		_p1b["caravans_enabled"] = true
	if not _p1b.has("subvillages_enabled"):
		_p1b["subvillages_enabled"] = true
	if not _p1b.has("lord_supply_enabled"):
		_p1b["lord_supply_enabled"] = true
	if not (_p1b.get("caravan_trips") is Dictionary):
		_p1b["caravan_trips"] = {}
	if not (_p1b.get("caravan_history") is Array):
		_p1b["caravan_history"] = []
	if not (_p1b.get("carrier_ledgers") is Dictionary):
		_p1b["carrier_ledgers"] = {}
	if not (_p1b.get("route_disruptions") is Dictionary):
		_p1b["route_disruptions"] = {}
	if not (_p1b.get("subvillages") is Dictionary):
		_p1b["subvillages"] = {}
	if not (_p1b.get("lord_supply") is Dictionary):
		_p1b["lord_supply"] = {}
	if not (_p1b.get("hero_squads") is Dictionary):
		_p1b["hero_squads"] = {}
	if not (_p1b.get("stats_lost") is Dictionary):
		_p1b["stats_lost"] = {}
	if not _p1b.has("stats_lost_cash"):
		_p1b["stats_lost_cash"] = 0
	if not (_p1b.get("pop_stats") is Dictionary):
		_p1b["pop_stats"] = {"caravan_out": 0, "caravan_casualties": 0, "village_out": 0, "village_casualties": 0}


static func _get_carrier_ledger(_p1b: Dictionary, _carrier_id: String) -> Dictionary:
	var _ledgers: Dictionary = _p1b["carrier_ledgers"]
	if not _ledgers.has(_carrier_id):
		_ledgers[_carrier_id] = {
			"total_profit": 0, "profit_trips": 0, "loss_trips": 0,
			"route_switches": 0, "last_route": "", "route_ledger": {},
		}
	return _ledgers[_carrier_id]


static func _compact_stock(_st: Dictionary) -> Dictionary:
	var _out: Dictionary = {}
	for _k in _st.keys():
		if int(_st[_k]) != 0:
			_out[_k] = int(_st[_k])
	return _out


static func is_enabled(_state: Dictionary) -> bool:
	if not bool(_state.get("enabled", true)):
		return false
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty():
		return true
	return bool(_p1b.get("enabled", true))


static func is_enabled_global() -> bool:
	if not EconomyMarketBgUtils.has_active_state():
		return false
	return is_enabled(WSData.economy_data[C.DATA_KEY])


static func set_enabled(_state: Dictionary, _enabled: bool) -> void:
	var _p1b: Dictionary = ensure_1b_state(_state)
	_p1b["enabled"] = _enabled



# 1B 缺口 1：封堵后台 _step5 与 physical_1b 实车重叠派车（含空车带现金返程期间）
static func should_block_bg_carrier_dispatch(_state: Dictionary, _carrier_id: String, _day: int) -> bool:
	var _p1b: Dictionary = get_1b_readonly(_state)
	# 停发新车后，旧车在途或空车返程期间仍占用商号。
	if _p1b.is_empty():
		return false
	if _has_active_caravan_trip(_p1b, _carrier_id):
		return true
	return false


static func is_carrier_route_in_cooldown(_state: Dictionary, _carrier_id: String, _from_loc: String, _to_loc: String, _day: int) -> bool:
	if is_route_disrupted(_state, _from_loc, _to_loc, _day):
		return true
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty() or not bool(_p1b.get("enabled", true)):
		return false
	var _cl_map: Dictionary = _p1b.get("carrier_ledgers", {})
	if not _cl_map.has(_carrier_id):
		return false
	var _rl: Dictionary = _cl_map[_carrier_id].get("route_ledger", {})
	for _rk: String in _rl.keys():
		if _rk.begins_with("%s->%s:" % [_from_loc, _to_loc]) or _rk == "%s->%s" % [_from_loc, _to_loc]:
			if int(_rl[_rk].get("cooldown_until_day", -1)) > _day:
				return true
	return false


# 1D-1 容量治理：压缩已结历史、清理已到期断路标记与过期路线账本（绝不删在途、欠款或待查）
static func compact_1b_state(_state: Dictionary, _today: int = -1) -> void:
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty():
		return
	var _day: int = _today if _today >= 0 else int(_state.get("last_sim_day", 0))
	var _hist: Array = _p1b.get("caravan_history", [])
	while _hist.size() > MAX_HISTORY_1B:
		_hist.pop_front()
	var _dis: Dictionary = _p1b.get("route_disruptions", {})
	for _dk in _dis.keys().duplicate():
		var _entry = _dis[_dk]
		var _until: int = int(_entry.get("until_day", 0)) if _entry is Dictionary else int(_entry)
		if _until > 0 and _until <= _day:
			_dis.erase(_dk)
	var _cl_map: Dictionary = _p1b.get("carrier_ledgers", {})
	for _cid in _cl_map.keys():
		var _rl: Dictionary = _cl_map[_cid].get("route_ledger", {})
		if _rl is Dictionary and _rl.size() > 3:
			for _rk in _rl.keys().duplicate():
				if _rl.size() <= 3:
					break
				if int(_rl[_rk].get("cooldown_until_day", -1)) <= _day and int(_rl[_rk].get("consecutive_losses", 0)) == 0:
					_rl.erase(_rk)
	for _cid_p in _cl_map.keys().duplicate():
		var _cle = _cl_map[_cid_p]
		if _cle is Dictionary and int(_cle.get("profit_trips", 0)) == 0 and int(_cle.get("loss_trips", 0)) == 0 and (_cle.get("route_ledger", {}) as Dictionary).is_empty():
			_cl_map.erase(_cid_p)
	var _svs: Dictionary = _p1b.get("subvillages", {})
	for _vc in _svs.keys():
		var _sh: Array = _svs[_vc].get("history", [])
		while _sh.size() > 4:
			_sh.pop_front()
	var _ls_map: Dictionary = _p1b.get("lord_supply", {})
	for _luid in _ls_map.keys():
		var _ls: Dictionary = _ls_map[_luid]
		if _ls.has("receipts") and _ls["receipts"] is Array:
			var _rc: Array = _ls["receipts"]
			while _rc.size() > 6:
				_rc.pop_front()
		_ls.erase("last_decision")
		if _ls.has("last_receipt") and (_ls["last_receipt"] is Dictionary) and (_ls["last_receipt"] as Dictionary).is_empty():
			_ls.erase("last_receipt")
	for _lk_p in _ls_map.keys().duplicate():
		if str(_lk_p) == PILOT_LORD_UID:
			continue
		var _lep = _ls_map[_lk_p]
		if _lep is Dictionary and int(_lep.get("total_recruited", 0)) == 0 and int(_lep.get("revive_count", 0)) == 0 and int(_lep.get("granary_bread_units", 0)) == 0 and int(_lep.get("field_cash_escrow", 0)) == 0 and int(_lep.get("reserved_recruit_cash", 0)) == 0:
			var _hc: String = str(_lep.get("home_city", ""))
			var _hh_back: String = str(C.NODE_PRIMARY_ACTOR.get(_hc, ""))
			var _tc_back: int = maxi(int(_lep.get("treasury_cash", 0)), 0)
			if _tc_back > 0 and _hh_back != "" and _state.get("actors", {}).has(_hh_back):
				_state["actors"][_hh_back]["cash"] = int(_state["actors"][_hh_back]["cash"]) + _tc_back
				_ls_map.erase(_lk_p)
			elif _tc_back == 0:
				_ls_map.erase(_lk_p)
	for _vk_g in _svs.keys().duplicate():
		var _svg = _svs[_vk_g]
		if _svg is Dictionary:
			if _svg.has("last_trip") and (_svg["last_trip"] is Dictionary) and (_svg["last_trip"] as Dictionary).is_empty():
				_svg.erase("last_trip")
			if bool(_svg.get("generic_1d", false)):
				if (_svg.get("active_delegations", {}) as Dictionary).is_empty():
					# 已付工资属于赶车人。空跑记录要保留到收到买讯，静态配置下次出车恢复。
					if int(_svg.get("driver_hh", {}).get("cash", 0)) == 0 and not _svg.has("last_trip"):
						_svs.erase(_vk_g)
					else:
						_svg.erase("dest_loc")
						_svg.erase("outbound_goods")
						_svg.erase("village_code")
						_svg.erase("separate_owner")
	var _ctrips: Dictionary = _p1b.get("caravan_trips", {})
	for _tk in _ctrips.keys():
		var _tr = _ctrips[_tk]
		if _tr is Dictionary and str(_tr.get("status", "")) != "pending_audit":
			_tr.erase("audit_goods")
			_tr.erase("audit_reason")

static func is_1b_transit_item(_item: Dictionary) -> bool:
	return str(_item.get("mode", "")) == TRANSIT_MODE_1B


static func is_1b_caravan_team_json(_team_json: Dictionary) -> bool:
	if _team_json.is_empty():
		return false
	if str(_team_json.get("appointed_leader_uid", "")) != "":
		return false
	if int(_team_json.get("team_role", -1)) != MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY:
		return false
	return str(_team_json.get(TEAM_CARAVAN_TRIP_KEY, "")) != ""


static func is_1b_subvillage_team_json(_team_json: Dictionary) -> bool:
	if _team_json.is_empty():
		return false
	if str(_team_json.get("appointed_leader_uid", "")) != "":
		return false
	if int(_team_json.get("team_role", -1)) != MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER:
		return false
	return str(_team_json.get(TEAM_SUBVILLAGE_DEL_KEY, "")) != ""


# ------------------------------------------------------------------ 断路 / 阻塞标记（用于验证断供与真实恢复）

static func set_route_disruption(_state: Dictionary, _from_loc: String, _to_loc: String, _until_day: int, _reason: String = "road_blocked") -> void:
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _key: String = "%s->%s" % [_from_loc, _to_loc]
	_p1b["route_disruptions"][_key] = {"until_day": _until_day, "reason": _reason}


static func clear_route_disruption(_state: Dictionary, _from_loc: String, _to_loc: String) -> void:
	var _p1b: Dictionary = ensure_1b_state(_state)
	_p1b["route_disruptions"].erase("%s->%s" % [_from_loc, _to_loc])


# 劫道与事件封路分别保存，击败一支队伍不能解除另一支威胁或剧情封路。
static func block_raided_route(state: Dictionary, origin: String, destination: String, day: int, fight: Dictionary) -> void:
	if not state.has("road_raids"):
		state.road_raids = {}
	var key := "%s/%s/%s" % [origin, destination, fight.attacker]
	# 同一路段可能先后有多车遇袭。每一批缺货独立到期，重复回报保留已补数量。
	var source := str(fight.get("trip_id", fight.get("battle", "")))
	if not source.is_empty():
		key += ("/trip/" if fight.has("trip_id") else "/battle/") + source
		if state.road_raids.has(key):
			return
	state.road_raids[key] = {"origin":origin, "destination":destination, "attacker":fight.attacker,
		"enemy_name":fight.enemy_name, "start_day":day, "until_day":day + 2,
		"goods_uid":fight.get("goods_uid", ""), "qty":int(fight.get("qty", 0)), "to":fight.get("to", destination)}


static func is_route_disrupted(_state: Dictionary, _from_loc: String, _to_loc: String, _today: int) -> bool:
	if _state.has("road_raids"):
		for raid in _state.road_raids.values():
			if _today >= raid.start_day and _today <= raid.until_day and (
				(raid.origin == _from_loc and raid.destination == _to_loc) or (raid.origin == _to_loc and raid.destination == _from_loc)):
				return true
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty():
		return false
	var _dis: Dictionary = _p1b.get("route_disruptions", {})
	if _dis.is_empty():
		return false
	var _k1: String = "%s->%s" % [_from_loc, _to_loc]
	var _k2: String = "%s->%s" % [_to_loc, _from_loc]
	if _dis.has(_k1) and int(_dis[_k1].get("until_day", -1)) >= _today:
		return true
	if _dis.has(_k2) and int(_dis[_k2].get("until_day", -1)) >= _today:
		return true
	return false


# ==================================================================
# 支柱 A：普通商队（MWTeamMerchantConvoy）独立承担盈亏并改变路线
# ==================================================================

static func evaluate_caravan_trip(_state: Dictionary, _carrier_id: String, _today: int, _opts: Dictionary = {}) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not is_enabled(_state) or not bool(_p1b.get("caravans_enabled", true)):
		return {"should_depart": false, "action": "skip", "reason": "caravans_1b_disabled"}
	var _actors: Dictionary = _state.get("actors", {})
	if not _actors.has(_carrier_id) or _carrier_id not in C.CARRIER_ACTORS:
		return {"should_depart": false, "action": "skip", "reason": "missing_carrier"}

	if _has_active_caravan_trip(_p1b, _carrier_id):
		return {"should_depart": false, "action": "wait", "reason": "active_caravan_trip"}

	if not EconomyMarketBgUtils.carrier_available(_state, _carrier_id):
		return {"should_depart": false, "action": "wait", "reason": "carrier_busy"}
	var _carrier: Dictionary = _actors[_carrier_id]
	var _origin_loc: String = str(_opts.get("origin_loc", _carrier.get("loc", C.CARRIER_HOME_CITY.get(_carrier_id, C.LOC_DELA))))
	if not _state["nodes"].has(_origin_loc) or _carrier.loc != _origin_loc:
		return {"should_depart": false, "action": "skip", "reason": "invalid_origin"}

	var _ledger: Dictionary = _get_carrier_ledger(_p1b, _carrier_id)
	var _route_ledger: Dictionary = _ledger["route_ledger"]
	var _crew_wage: int = maxi(int(_opts.get("crew_wage", CARAVAN_CREW_WAGE_BASE)), 0)
	var _nop: int = maxi(int(_opts.get("nop", CARAVAN_NOP_DEFAULT)), 1)
	var _spendable_cash: int = P1A.get_actor_spendable_cash(_carrier, 0)
	if _spendable_cash < _crew_wage:
		return {"should_depart": false, "action": "pause", "reason": "insufficient_wage_cash", "spendable": _spendable_cash}

	var _candidates_dest: Array = _opts.get("candidate_dests", [str(_opts["dest_loc"])] if _opts.has("dest_loc") else C.CARRIER_SERVED_NODES.get(_carrier_id, C.CITY_LOCATIONS))
	var _origin_seller_id: String = str(C.NODE_PRIMARY_ACTOR.get(_origin_loc, ""))
	var _origin_seller: Dictionary = _actors.get(_origin_seller_id, {})

	var _best: Dictionary = {}
	var _best_score: int = -999999
	var _supply_blocked := false
	var _pre_food := 0.0 if bool(_opts.get("skip_travel_food", false)) else float(_opts.get("pre_provisioned_food_points", -1.0))
	var _bread := EconomyStage2MarketUtils.get_sellable_stock(_state, _origin_seller_id, C.GOODS_BREAD)
	var _bread_price := EconomyMarketBgUtils.get_node_unit_price(_state, _origin_loc, C.GOODS_BREAD)
	var _skipped_routes: Array = []

	for _raw_dest in _candidates_dest:
		var _dest: String = str(_raw_dest)
		if _dest == _origin_loc or not _state["nodes"].has(_dest):
			continue
		if is_route_disrupted(_state, _origin_loc, _dest, _today):
			_skipped_routes.append({"dest": _dest, "reason": "route_disrupted"})
			continue
		var _route_days: int = maxi(EconomyMarketBgUtils._get_route_days(_origin_loc, _dest), 1)
		var _req_food: float = float(_nop) * P1A.FOOD_PER_PERSON_PER_DAY * float(_route_days * 2 + 1)

		# 城里按份配给，拆整块面包的余粮留在当地。避免短途车每趟按整块收钱。
		var pool := float(_origin_seller.get("ration_pool", 0.0))
		var _food_units := maxi(ceili((_req_food - pool) / P1A.FOOD_POINTS_PER_BREAD), 0) if _pre_food < 0.0 else 0
		var _food_cost := ceili(_bread_price * _req_food / P1A.FOOD_POINTS_PER_BREAD) if _pre_food < 0.0 else 0
		if _bread < _food_units or _spendable_cash < _food_cost + _crew_wage:
			_supply_blocked = true
			continue

		for _uid: String in C.CORE_GOODS:
			var _only_g: String = str(_opts.get("only_goods_uid", _opts.get("goods_uid", "")))
			if _only_g != "" and _only_g != _uid:
				continue
			var _rkey: String = "%s->%s:%s" % [_origin_loc, _dest, _uid]
			var _rl: Dictionary = _route_ledger.get(_rkey, {})
			# 亏损或遇袭冷却期内的路线主动跳过，逼商队真正改道/换货或停班！
			if int(_rl.get("cooldown_until_day", -1)) > _today:
				_skipped_routes.append({"route": _rkey, "reason": "loss_or_raid_cooldown"})
				continue

			# 商号可用货源：先用自带存货，再从始发城真实买货（绝不凭空生货）
			var _own_have: int = EconomyStage2MarketUtils.get_sellable_stock(_state, _carrier_id, _uid)
			var _buy_price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _origin_loc, _uid)
			var trade := EconomyStage6StateFinanceWarUtils.get_live_route_trade_effect(_state, _origin_loc, _dest, _uid, _buy_price, _today)
			if trade.blocked:
				_skipped_routes.append({"route": _rkey, "reason": "trade_blocked"})
				continue
			var duty := int(trade.tariff_per_unit)
			var _seller_avail: int = 0
			if not _origin_seller.is_empty():
				var _keep_buf: int = int(_opts.get("origin_keep_buffer", 2 if _uid == C.GOODS_BREAD else 1))
				_seller_avail = maxi(EconomyStage2MarketUtils.get_sellable_stock(_state, _origin_seller_id, _uid) - _keep_buf, 0)

			var limit := EconomyMarketBgUtils.carrier_load_limit(_carrier)
			var _max_qty := mini(limit, int(_opts.get("max_qty", _opts.get("qty", limit))))
			if _uid == C.GOODS_BREAD:
				_seller_avail = maxi(_seller_avail - _food_units, 0)
			var _cash_for_goods: int = _spendable_cash - _crew_wage - _food_cost
			# 自有货只付关税，新购货另付货款。先给工钱和行粮留足余额。
			var own := mini(_own_have, _max_qty)
			if duty > 0:
				own = mini(own, _cash_for_goods / duty)
			var _can_buy := mini(_seller_avail, (_cash_for_goods - own * duty) / maxi(_buy_price + duty, 1))
			var _qty := mini(own + _can_buy, _max_qty)
			if _qty <= 0:
				continue

			var _quote := EconomyStage2MarketUtils.route_quote(_state, _carrier_id, _origin_loc, _dest, _uid, _today)
			var _speculative := bool(_opts.get("allow_speculative", false))
			if _quote.is_empty():
				if not _speculative:
					continue
				_quote = {"price": C.REF_PRICE[_uid], "discount": 0, "age": -1, "qty": _qty}
			var _sell_price := int(_quote.price)
			_qty = mini(_qty, int(_opts.get("qty", _qty)) if _speculative else int(_quote.qty))
			if _qty <= 0:
				continue
			var _use_own := mini(_own_have, _qty)
			var _buy_now := _qty - _use_own
			# 自有货占用同样的货值。路线利润与归队结算同口径，风险只影响决策。
			var _est_profit := (_sell_price - _buy_price - duty) * _qty - _crew_wage - _food_cost
			var _risk := EconomyStage2MarketUtils._estimate_route_risk_penalty(_state, _dest)
			var _score := _est_profit - int(_quote.discount) * _qty - _risk - int(_rl.get("consecutive_losses", 0)) * 25
			if _score <= 0 and not _speculative:
				continue
			_score = _score * 100 / (_route_days * 2)
			if _score > _best_score:
				_best_score = _score
				_best = {
					"should_depart": true,
					"action": "route_switch" if (str(_ledger.get("last_route", "")) != "" and str(_ledger.get("last_route", "")) != _rkey) else "dispatch",
					"carrier_id": _carrier_id,
					"origin_loc": _origin_loc,
					"dest_loc": _dest,
					"goods_uid": _uid,
					"route_key": _rkey,
					"qty": _qty,
					"use_own_qty": _use_own,
					"buy_from_origin_qty": _buy_now,
					"buy_unit_price": _buy_price,
					"est_sell_price": _sell_price,
					"crew_wage": _crew_wage,
					"nop": _nop,
					"one_way_days": _route_days,
					"required_food_points": _req_food,
					"est_profit": _est_profit,
					"tariff": duty * _qty, "levies": trade.get("levies", []),
					"food_cost": _food_cost, "food_units": _food_units, "quote_age": _quote.age,
					"skipped_routes": _skipped_routes,
				}

	if _best.is_empty():
		return {
			"should_depart": false,
			"action": "pause",
			"reason": "insufficient_food_or_cash" if _supply_blocked else "no_profitable_route",
			"skipped_routes": _skipped_routes,
		}
	return _best


static func create_caravan_trip_and_load(_state: Dictionary, _carrier_id: String, _today: int, _opts: Dictionary = {}) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _plan: Dictionary = evaluate_caravan_trip(_state, _carrier_id, _today, _opts)
	if not bool(_plan.get("should_depart", false)):
		return {"ok": false, "plan": _plan, "reason": str(_plan.get("reason", "declined"))}

	var _actors: Dictionary = _state["actors"]
	var _carrier: Dictionary = _actors[_carrier_id]
	var _origin_loc: String = str(_plan["origin_loc"])
	var _dest_loc: String = str(_plan["dest_loc"])
	var _uid: String = str(_plan["goods_uid"])
	var _qty: int = int(_plan["qty"])
	var _use_own: int = int(_plan["use_own_qty"])
	var _buy_qty: int = int(_plan["buy_from_origin_qty"])
	var _buy_price: int = int(_plan["buy_unit_price"])
	var _crew_wage: int = int(_plan["crew_wage"])
	var _nop: int = int(_plan["nop"])
	var _req_food: float = float(_plan["required_food_points"])

	# 1) 预留车队工钱（留在商号原钱包内，仅限制可花余额）
	if _crew_wage > 0:
		if P1A.get_actor_spendable_cash(_carrier, 0) < _crew_wage:
			return {"ok": false, "plan": _plan, "reason": "wage_reserve_failed"}
		_carrier["reserved_cash"] = P1A.get_actor_reserved_cash(_carrier) + _crew_wage

	# 2) 筹备行粮（与商品分离）
	var _pre_food: float = 0.0 if bool(_opts.get("skip_travel_food", false)) else float(_opts.get("pre_provisioned_food_points", -1.0))
	var _food_cost := int(_plan.food_cost)
	var _food_pre := _pre_food >= 0.0
	var _food_points_loaded := _pre_food if _food_pre else _req_food
	var _origin_hh_id: String = C.NODE_PRIMARY_ACTOR[_origin_loc]
	var _seller: Dictionary = _actors[_origin_hh_id]
	var _goods_cost := _buy_qty * _buy_price
	var tariff := int(_plan.tariff)
	var units := int(_plan.food_units)
	var bread := EconomyStage2MarketUtils.get_sellable_stock(_state, _origin_hh_id, C.GOODS_BREAD)
	var available := EconomyStage2MarketUtils.get_sellable_stock(_state, _origin_hh_id, _uid)
	if bread < units or available < _buy_qty + (units if _uid == C.GOODS_BREAD else 0) or P1A.get_actor_spendable_cash(_carrier) < _food_cost + _goods_cost + tariff:
		P1A._release_wage_reservation(_carrier, _crew_wage)
		return {"ok": false, "plan": _plan, "reason": "insufficient_food_or_cash"}

	# 3) 现购货与口粮一次扣款。整块在拆分时出商品账，行粮点数不再重复结转整块。
	_carrier.cash -= _food_cost + _goods_cost + tariff
	EconomyStage6StateFinanceWarUtils.settle_route_tariffs(_state, _plan.levies, tariff)
	_seller.cash += _food_cost + _goods_cost
	if not _food_pre:
		EconomyMarketBgUtils._consume_stock(_state, _seller, C.GOODS_BREAD, units)
		_seller["ration_pool"] = maxf(float(_seller.get("ration_pool", 0.0)) + units * P1A.FOOD_POINTS_PER_BREAD - _req_food, 0.0)
	EconomyMarketBgUtils._move_stock_out_only(_seller, _uid, _buy_qty)
	if _use_own > 0:
		_carrier["stock"][_uid] = maxi(int(_carrier["stock"].get(_uid, 0)) - _use_own, 0)

	var _trip_id: String = _next_id(_state, "p1b_car")
	var _team_uid: String = str(_opts.get("team_uid", ""))
	if _team_uid == "":
		_team_uid = CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.TEAM)

	var _one_way: int = int(_plan["one_way_days"])
	var _lot_id: String = _next_id(_state, "tr_p1b")
	_state["in_transit"].append({
		"id": _lot_id,
		"mode": TRANSIT_MODE_1B,
		"trip_id": _trip_id,
		"team_uid": _team_uid,
		"actor": _carrier_id,
		"from": _origin_loc,
		"to": _dest_loc,
		"goods_uid": _uid,
		"qty": _qty,
		"direction": "outbound",
		"depart_day": _today,
		"arrive_day": _today + _one_way,
		"porter_escrow": 0,
	})

	var _ledger: Dictionary = _get_carrier_ledger(_p1b, _carrier_id)
	var _rkey: String = str(_plan["route_key"])
	if str(_ledger.get("last_route", "")) != "" and str(_ledger["last_route"]) != _rkey:
		_ledger["route_switches"] = int(_ledger.get("route_switches", 0)) + 1
	_ledger["last_route"] = _rkey

	var _trip: Dictionary = {
		"id": _trip_id,
		"team_uid": _team_uid,
		"carrier_id": _carrier_id,
		"trip_type": TRIP_TYPE_SELF_OPERATED,
		"consignor_actor_id": "",
		"freight_fee_agreed": 0,
		"origin_loc": _origin_loc,
		"dest_loc": _dest_loc,
		"route_key": _rkey,
		"goods_uid": _uid,
		"outbound_qty": _qty,
		"buy_unit_price": _buy_price,
		"goods_cost": _goods_cost + _use_own * _buy_price,
		"cash_paid_for_goods": _goods_cost,
		"tariff_paid": tariff,
		"load_limit": EconomyMarketBgUtils.carrier_load_limit(_carrier),
		"food_cost": _food_cost,
		"sold_qty": 0,
		"unsold_qty": _qty,
		"sell_unit_price": 0,
		"gross_proceeds": 0,
		"return_goods_uid": "",
		"return_bought_qty": 0,
		"return_spend": 0,
		"escrow_proceeds": 0,
		"crew_wage_agreed": _crew_wage,
		"crew_wage_reserved": _crew_wage,
		"crew_wage_paid": false,
		"depart_nop": _nop,
		"returned_nop": -1,
		"travel_food_units": 0,
		"portioned_food": not _food_pre,
		"travel_food_pre": _food_pre,
		"travel_food_points_start": _food_points_loaded,
		"travel_food_points_end": _food_points_loaded,
		"depart_day": _today,
		"eta_day": _today + _one_way,
		"dest_arrive_day": -1,
		"return_day": -1,
		"status": "outbound",
		"dest_settled": false,
		"home_settled": false,
		"realized_profit": 0,
		"audit_reason": "",
		"audit_goods": _zero_stock(),
	}
	_p1b["caravan_trips"][_trip_id] = _trip
	_carrier.erase("draft_shift")
	_p1b["pop_stats"]["caravan_out"] = int(_p1b["pop_stats"].get("caravan_out", 0)) + _nop
	return {
		"ok": true,
		"trip_id": _trip_id,
		"team_uid": _team_uid,
		"trip": _trip,
		"plan": _plan,
		"food_points_loaded": _food_points_loaded,
		"nop": _nop,
	}



# 1B 缺口 3：显式区分自营差价与代运纯运费（freight_consignment）
# 代运模式下货主出货并保有货权与售货回款，商号仅收约定运费并支付车夫工钱，货值绝不入商号营业收入或亏损
static func create_freight_consignment_trip(
	_state: Dictionary, _carrier_id: String, _consignor_actor_id: String,
	_origin_loc: String, _dest_loc: String, _uid: String, _qty: int,
	_freight_fee: int, _crew_wage: int, _today: int
) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _actors: Dictionary = _state["actors"]
	if not is_enabled(_state) or not _p1b.get("caravans_enabled", true):
		return {"ok": false, "reason": "caravans_1b_disabled"}
	if not _actors.has(_carrier_id) or not _actors.has(_consignor_actor_id) or _qty <= 0 or _carrier_id == _consignor_actor_id:
		return {"ok": false, "reason": "invalid_args"}
	if _carrier_id not in C.CARRIER_ACTORS or _uid not in C.CORE_GOODS or _origin_loc == _dest_loc or not _state.nodes.has(_origin_loc) or not _state.nodes.has(_dest_loc):
		return {"ok": false, "reason": "invalid_args"}
	if not EconomyMarketBgUtils.carrier_available(_state, _carrier_id):
		return {"ok": false, "reason": "carrier_busy"}
	var _carrier: Dictionary = _actors[_carrier_id]
	var _consignor: Dictionary = _actors[_consignor_actor_id]
	if _carrier.loc != _origin_loc or _qty > EconomyMarketBgUtils.carrier_load_limit(_carrier):
		return {"ok": false, "reason": "invalid_load"}
	var price := EconomyMarketBgUtils.get_node_unit_price(_state, _origin_loc, _uid)
	var trade := EconomyStage6StateFinanceWarUtils.get_live_route_trade_effect(_state, _origin_loc, _dest_loc, _uid, price, _today)
	if trade.blocked or is_route_disrupted(_state, _origin_loc, _dest_loc, _today):
		return {"ok": false, "reason": "route_blocked"}
	# 货权归委托人，关税由货主支付，不计入车队的运费收入。
	var tariff := int(trade.tariff_per_unit) * _qty
	if EconomyStage2MarketUtils.get_sellable_stock(_state, _consignor_actor_id, _uid) < _qty:
		return {"ok": false, "reason": "insufficient_consignor_stock"}
	var _fee: int = maxi(_freight_fee, 0)
	if P1A.get_actor_spendable_cash(_consignor, 0) < _fee + tariff:
		return {"ok": false, "reason": "insufficient_consignor_cash"}
	var _wage: int = maxi(_crew_wage, 0)
	if P1A.get_actor_spendable_cash(_carrier, 0) < _wage:
		return {"ok": false, "reason": "insufficient_carrier_wage_reserve"}

	_consignor["stock"][_uid] = int(_consignor["stock"].get(_uid, 0)) - _qty
	_consignor["cash"] = int(_consignor["cash"]) - _fee - tariff
	EconomyStage6StateFinanceWarUtils.settle_route_tariffs(_state, trade.get("levies", []), tariff)
	_carrier.erase("draft_shift")
	_carrier["cash"] = int(_carrier["cash"]) + _fee
	_carrier["reserved_cash"] = P1A.get_actor_reserved_cash(_carrier) + _wage

	var _trip_id: String = _next_id(_state, "c1b_frt")
	var _days: int = maxi(EconomyMarketBgUtils._get_route_days(_origin_loc, _dest_loc), 2)
	var _rkey: String = "%s->%s:%s" % [_origin_loc, _dest_loc, _uid]
	var _trip: Dictionary = {
		"id": _trip_id,
		"team_uid": "",
		"carrier_id": _carrier_id,
		"trip_type": TRIP_TYPE_FREIGHT_CONSIGNMENT,
		"consignor_actor_id": _consignor_actor_id,
		"freight_fee_agreed": _fee,
		"origin_loc": _origin_loc,
		"dest_loc": _dest_loc,
		"route_key": _rkey,
		"goods_uid": _uid,
		"outbound_qty": _qty,
		"buy_unit_price": 0,
		"goods_cost": 0,
		"food_cost": 0,
		"crew_wage_agreed": _wage,
		"crew_wage_reserved": _wage,
		"crew_wage_paid": false,
		"travel_food_units": 0,
		"travel_food_points_start": 0.0,
		"travel_food_points_end": 0.0,
		"travel_food_pre": true,
		"depart_nop": CARAVAN_NOP_DEFAULT,
		"returned_nop": 0,
		"depart_day": _today,
		"expected_dest_day": _today + _days,
		"expected_return_day": _today + _days * 2,
		"sold_qty": 0,
		"unsold_qty": _qty,
		"sell_unit_price": 0,
		"gross_proceeds": 0,
		"escrow_proceeds": 0,
		"return_buy_uid": "",
		"return_buy_qty": 0,
		"return_buy_cost": 0,
		"status": "outbound",
		"dest_settled": false,
		"home_settled": false,
		"realized_profit": 0,
		"return_day": -1,
		"audit_reason": "",
		"audit_goods": _zero_stock(),
	}
	_p1b["caravan_trips"][_trip_id] = _trip
	_state["in_transit"].append({
		"id": _next_id(_state, "tr1b"),
		"mode": TRANSIT_MODE_1B,
		"trip_id": _trip_id,
		"carrier": _carrier_id,
		"actor": _carrier_id,
		"owner": _consignor_actor_id,
		"from": _origin_loc,
		"to": _dest_loc,
		"goods_uid": _uid,
		"qty": _qty,
		"unit_cost": 0,
		"depart_day": _today,
		"arrive_day": _today + _days,
	})
	_carrier["status"] = "in_transit"
	return {"ok": true, "trip": _trip}

static func try_dispatch_caravan_from_city(_city_node: MWLocationCity, _opts: Dictionary = {}) -> Dictionary:
	if _city_node == null or not is_instance_valid(_city_node):
		return {"ok": false, "reason": "no_city_node"}
	var _city_code: String = _city_node.get_location_code()
	if not HUB_CITY_TO_CARRIER.has(_city_code):
		return {"ok": false, "reason": "not_1b_hub_city"}
	if not EconomyMarketBgUtils.has_active_state():
		return {"ok": false, "reason": "market_bg_inactive"}

	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	if _opts.is_empty():
		var _p1b_chk: Dictionary = get_1b_readonly(_state)
		if (_p1b_chk.get("caravan_trips", {}) as Dictionary).size() >= 2:
			return {"ok": false, "reason": "global_caravan_concurrency_cap"}
	var _today: int = int(WSData.get_system_counter())
	var _carrier_id: String = str(HUB_CITY_TO_CARRIER[_city_code])
	var _call_opts: Dictionary = _opts.duplicate(true)
	_call_opts["origin_loc"] = _city_code
	if not _city_node.trade_city_code_list.is_empty() and not _call_opts.has("candidate_dests"):
		_call_opts["candidate_dests"] = _city_node.trade_city_code_list

	var _res: Dictionary = create_caravan_trip_and_load(_state, _carrier_id, _today, _call_opts)
	if not bool(_res.get("ok", false)):
		return _res

	var _dest_code: String = str(_res["trip"]["dest_loc"])
	var _nop: int = int(_res["nop"])
	var _pop_total: int = _nop * int(LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO)
	var _resource_json: Dictionary = {
		"population_total": _pop_total,
		"population_working_age": _pop_total,
		"excess_goods": 0,
		"consumption_goods": 0,
	}
	var _spawn_pos: Vector2 = _city_node.get_near_entrance_position(GlobalLocationData.get_location_point(_dest_code))
	var _team_json: Dictionary = TeamUtils.generate_merchant_convoy_team_json(
		_resource_json, _spawn_pos, _city_code, _dest_code, str(_city_node.city_data.get("name", _city_code))
	)
	_team_json["uid"] = str(_res["team_uid"])
	_team_json["money"] = 0
	_team_json["food_stock_value"] = float(_res["food_points_loaded"])
	_team_json[TEAM_CARAVAN_TRIP_KEY] = str(_res["trip_id"])
	_team_json[TEAM_CARAVAN_CARRIER_KEY] = _carrier_id

	_city_node.economic_system_node.subtract(_resource_json)
	TeamUtils.queue_create_team(_team_json)
	_res["team_json"] = _team_json
	return _res


static func on_caravan_arrive_dest(_location_code: String, _team_json: Dictionary, _state_override: Dictionary = {}, _opts: Dictionary = {}) -> Dictionary:
	if not is_1b_caravan_team_json(_team_json):
		return {"ok": false, "reason": "not_1b_caravan"}
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _trip_id: String = str(_team_json.get(TEAM_CARAVAN_TRIP_KEY, ""))
	if not _p1b["caravan_trips"].has(_trip_id):
		return {"ok": false, "reason": "trip_not_found"}

	var _trip: Dictionary = _p1b["caravan_trips"][_trip_id]
	if str(_trip.get("team_uid", "")) != "" and str(_trip["team_uid"]) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	if _location_code != str(_trip["dest_loc"]):
		return {"ok": false, "reason": "wrong_dest_loc"}
	if bool(_trip.get("dest_settled", false)) or str(_trip.get("status", "")) != "outbound":
		return {"ok": true, "idempotent_noop": true, "trip": _trip}

	var _today: int = int(_opts.get("day", int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))))
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]
	var _dest: String = str(_trip["dest_loc"])
	var _uid: String = str(_trip["goods_uid"])
	var _out_qty: int = int(_trip["outbound_qty"])
	var _sell_price := int(EconomyMarketBgUtils.wholesale_bid(_state, _dest, _uid).price)
	var _sold: int = 0
	var _gross: int = 0

	var _buyers: Array = EconomyMarketBgUtils._get_local_buyers_for(_dest, _uid)
	var _left: int = _out_qty
	for _bid in _buyers:
		if _left <= 0:
			break
		var _bid_s: String = str(_bid)
		if not _actors.has(_bid_s):
			continue
		var _buyer: Dictionary = _actors[_bid_s]
		var _take: int = EconomyMarketBgUtils._compute_buyer_willing_qty(_state, _bid_s, _buyer, _dest, _uid, _sell_price, _left)
		if _take <= 0:
			continue
		var _cost: int = _take * _sell_price
		if P1A.get_actor_spendable_cash(_buyer, 0) < _cost:
			continue
		_buyer["cash"] = int(_buyer["cash"]) - _cost
		_trip["escrow_proceeds"] = int(_trip.get("escrow_proceeds", 0)) + _cost
		_buyer["stock"][_uid] = int(_buyer["stock"].get(_uid, 0)) + _take
		EconomyMarketBgUtils._reduce_need_after_buy(_buyer, _nodes[_dest], _uid, _take)
		_nodes[_dest]["daily_traded"][_uid] = int(_nodes[_dest]["daily_traded"].get(_uid, 0)) + _take
		_sold += _take
		_gross += _cost
		_left -= _take

	if str(_trip.get("trip_type", "")) == TRIP_TYPE_SELF_OPERATED:
		EconomyStage2MarketUtils.record_carrier_observed_quote(_state, str(_trip.carrier_id), _dest, _uid, _sell_price, _today)
	_trip["sold_qty"] = _sold
	_trip["unsold_qty"] = _left
	_trip["sell_unit_price"] = _sell_price
	_trip["gross_proceeds"] = _gross
	if _sold > 0:
		EconomyStage2MarketUtils.record_real_arrival_event(_state, _dest, _uid, _sold, _today)
		EconomyLocalEvolutionUtils.record_freight(_state, _dest, _today, _trip.get("team_uid", _trip_id), _sold)
	_update_1b_transit_after_dest(_state, _trip_id, _uid, _left, _dest, str(_trip["origin_loc"]), _today)

	# 顺路返程采购：仅用本次代管回款，若目的城有比总部更便宜且有盈余的货，顺手带回 1~2 件
	var _origin: String = str(_trip["origin_loc"])
	var _dest_hh_id: String = str(C.NODE_PRIMARY_ACTOR.get(_dest, ""))
	var _esc: int = int(_trip.get("escrow_proceeds", 0))
	var carrier: Dictionary = _actors[_trip.carrier_id]
	# 旧存档未记录本班容量。去程余货先占车位，返程只用剩余空间和实收货款。
	var room := int(_trip.get("load_limit", carrier.get("capacity", C.CARRIER_CAPACITY))) - _left
	if room > 0 and not is_route_disrupted(_state, _dest, _origin, _today) and _esc > 0 and str(_trip.get("trip_type", TRIP_TYPE_SELF_OPERATED)) != TRIP_TYPE_FREIGHT_CONSIGNMENT and _actors.has(_dest_hh_id) and not bool(_opts.get("skip_return_buy", false)):
		var _dest_hh: Dictionary = _actors[_dest_hh_id]
		var _best_ret_uid: String = ""
		var _best_ret_margin: int = 15
		var _best_ret_price: int = 0
		var best_trade := {}
		for _ruid: String in C.CORE_GOODS:
			if _ruid == _uid:
				continue
			var _avail: int = maxi(EconomyStage2MarketUtils.get_sellable_stock(_state, _dest_hh_id, _ruid) - 3, 0)
			if _avail <= 0:
				continue
			var _rp: int = EconomyMarketBgUtils.get_node_unit_price(_state, _dest, _ruid)
			var _hp := int(EconomyStage2MarketUtils.get_carrier_known_price_info(_state, str(_trip.carrier_id), _dest, _origin, _ruid, _today).price)
			var trade := EconomyStage6StateFinanceWarUtils.get_live_route_trade_effect(_state, _dest, _origin, _ruid, _rp, _today)
			var cost := _rp + int(trade.tariff_per_unit)
			if not trade.blocked and _hp - cost > _best_ret_margin and _esc >= cost:
				best_trade = trade
				_best_ret_margin = _hp - cost
				_best_ret_uid = _ruid
				_best_ret_price = _rp
		if _best_ret_uid != "":
			var _ravail: int = maxi(EconomyStage2MarketUtils.get_sellable_stock(_state, _dest_hh_id, _best_ret_uid) - 3, 0)
			var duty := int(best_trade.tariff_per_unit)
			var _rqty := mini(mini(_ravail, mini(room, 2)), _esc / maxi(_best_ret_price + duty, 1))
			if _rqty > 0:
				var _rspend: int = _rqty * _best_ret_price
				var tariff := _rqty * duty
				_trip["escrow_proceeds"] = _esc - _rspend - tariff
				_trip["tariff_paid"] = int(_trip.get("tariff_paid", 0)) + tariff
				EconomyStage6StateFinanceWarUtils.settle_route_tariffs(_state, best_trade.get("levies", []), tariff)
				_dest_hh["cash"] = int(_dest_hh["cash"]) + _rspend
				_dest_hh["stock"][_best_ret_uid] = int(_dest_hh["stock"][_best_ret_uid]) - _rqty
				_trip["return_goods_uid"] = _best_ret_uid
				_trip["return_bought_qty"] = _rqty
				_trip["return_spend"] = _rspend
				_state["in_transit"].append({
					"id": _next_id(_state, "tr_p1b_ret"),
					"mode": TRANSIT_MODE_1B,
					"trip_id": _trip_id,
					"team_uid": str(_trip["team_uid"]),
					"actor": str(_trip["carrier_id"]),
					"from": _dest,
					"to": _origin,
					"goods_uid": _best_ret_uid,
					"qty": _rqty,
					"direction": "return",
					"depart_day": _today,
					"arrive_day": _today + 2,
					"porter_escrow": 0,
				})

	_trip["dest_settled"] = true
	_trip["dest_arrive_day"] = _today
	_trip["status"] = "returning"
	return {"ok": true, "trip": _trip, "sold_qty": _sold, "unsold_qty": _left, "gross": _gross}


static func on_caravan_return_home(_location_code: String, _team_node_or_json, _state_override: Dictionary = {}, _opts: Dictionary = {}) -> Dictionary:
	var _team_json: Dictionary = _extract_team_json(_team_node_or_json)
	if not is_1b_caravan_team_json(_team_json):
		return {"ok": false, "reason": "not_1b_caravan"}
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _trip_id: String = str(_team_json.get(TEAM_CARAVAN_TRIP_KEY, ""))
	if not _p1b["caravan_trips"].has(_trip_id):
		return {"ok": false, "reason": "trip_not_found"}

	var _trip: Dictionary = _p1b["caravan_trips"][_trip_id]
	if str(_trip.get("team_uid", "")) != "" and str(_trip["team_uid"]) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	if _location_code != str(_trip["origin_loc"]):
		return {"ok": false, "reason": "wrong_origin_loc"}
	if bool(_trip.get("home_settled", false)) or str(_trip.get("status", "")) in ["returned", "raided", "confirmed_destroyed", "traced_recovered"]:
		return {"ok": true, "idempotent_noop": true, "trip": _trip}

	var _today: int = int(_opts.get("day", int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))))
	var _actors: Dictionary = _state["actors"]
	var _carrier_id: String = str(_trip["carrier_id"])
	var _carrier: Dictionary = _actors[_carrier_id]
	var _origin: String = str(_trip["origin_loc"])
	var _origin_hh_id: String = str(C.NODE_PRIMARY_ACTOR.get(_origin, C.ACTOR_DELA_HH))
	var _origin_hh: Dictionary = _actors[_origin_hh_id]

	# 1) 归还代管回款与所有返程/未售货物（代运模式归还货主，货值绝不入商号账户）
	var _is_freight: bool = str(_trip.get("trip_type", TRIP_TYPE_SELF_OPERATED)) == TRIP_TYPE_FREIGHT_CONSIGNMENT
	var _consignor_id: String = str(_trip.get("consignor_actor_id", ""))
	var _goods_receiver: Dictionary = _actors[_consignor_id] if (_is_freight and _actors.has(_consignor_id)) else _carrier
	if str(_trip.get("status", "")) == "pending_audit":
		# 原车队真实到达出发地，待查货物回到原货主名下。
		_release_audit_goods(_trip, _goods_receiver["stock"])
	var _cash_back: int = maxi(int(_trip.get("escrow_proceeds", 0)), 0)
	if _cash_back > 0:
		_goods_receiver["cash"] = int(_goods_receiver["cash"]) + _cash_back
		_trip["escrow_proceeds"] = 0

	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_1b_transit_item(_tr) and str(_tr.get("trip_id", "")) == _trip_id:
			var _ruid: String = str(_tr.get("goods_uid", ""))
			var _rq: int = maxi(int(_tr.get("qty", 0)), 0)
			if _rq > 0:
				_goods_receiver["stock"][_ruid] = int(_goods_receiver["stock"].get(_ruid, 0)) + _rq
				if _tr.get("direction", "") == "return":
					EconomyLocalEvolutionUtils.record_freight(_state, _origin, _today, _trip.get("team_uid", _trip_id), _rq, true)
			_transit.remove_at(_i)

	# 2) 结清行粮（整份还回，消耗记入 consumed 守恒账）
	if not bool(_trip.get("travel_food_pre", false)):
		var _fu: int = maxi(int(_trip.get("travel_food_units", 0)), 0)
		var _fstart: float = float(_trip.get("travel_food_points_start", 0.0))
		var _fend: float = clampf(float(_team_json.get("food_stock_value", _fstart)), 0.0, _fstart)
		if _opts.has("remaining_food_points"):
			_fend = clampf(float(_opts["remaining_food_points"]), 0.0, _fstart)
		_trip["travel_food_points_end"] = _fend
		if _trip.get("portioned_food", false):
			_origin_hh["ration_pool"] = float(_origin_hh.get("ration_pool", 0.0)) + _fend
		elif _fu > 0:
			var _whole_back: int = mini(int(floor(_fend / P1A.FOOD_POINTS_PER_BREAD)), _fu)
			if _whole_back > 0:
				_origin_hh["stock"][C.GOODS_BREAD] = int(_origin_hh["stock"].get(C.GOODS_BREAD, 0)) + _whole_back
			var _eaten_units: int = maxi(_fu - _whole_back, 0)
			if _eaten_units > 0:
				_state["stats"]["consumed"][C.GOODS_BREAD] = int(_state["stats"]["consumed"].get(C.GOODS_BREAD, 0)) + _eaten_units
		_trip["travel_food_units"] = 0

	# 3) 支付已约定车队工钱（即使零成交或亏损仍须付给总部城市居民！）
	var _wage_agreed: int = maxi(int(_trip.get("crew_wage_agreed", 0)), 0)
	var _wage_res: int = maxi(int(_trip.get("crew_wage_reserved", 0)), 0)
	if _wage_res > 0:
		P1A._release_wage_reservation(_carrier, _wage_res)
		_trip["crew_wage_reserved"] = 0
	var _wage_paid_amt: int = 0
	if _wage_agreed > 0 and not bool(_trip.get("crew_wage_paid", false)):
		_wage_paid_amt = mini(_wage_agreed, int(_carrier["cash"]))
		if _wage_paid_amt > 0:
			_carrier["cash"] = int(_carrier["cash"]) - _wage_paid_amt
			_origin_hh["cash"] = int(_origin_hh["cash"]) + _wage_paid_amt
		_trip["crew_wage_paid"] = true

	# 4) 核对实归人口
	var _dep_nop: int = int(_trip.get("depart_nop", CARAVAN_NOP_DEFAULT))
	var _surv_nop: int = _extract_surviving_nop(_team_node_or_json, _dep_nop, _opts)
	_trip["returned_nop"] = _surv_nop
	_p1b["pop_stats"]["caravan_out"] = maxi(int(_p1b["pop_stats"].get("caravan_out", 0)) - _dep_nop, 0)
	_p1b["pop_stats"]["caravan_casualties"] = int(_p1b["pop_stats"].get("caravan_casualties", 0)) + maxi(_dep_nop - _surv_nop, 0)

	# 5) 计算独立盈亏并写入 route_ledger（自营按已售部分结转成本，未售货保留库存成本；代运只算运费减工钱）
	var _gross: int = int(_trip.get("gross_proceeds", 0))
	var _sold_cnt_p: int = int(_trip.get("sold_qty", 0))
	var _buy_unit_p: int = int(_trip.get("buy_unit_price", 0))
	var _sold_goods_cost: int = _sold_cnt_p * _buy_unit_p if _buy_unit_p > 0 else int(_trip.get("goods_cost", 0))
	var _unsold_inventory_cost: int = maxi(int(_trip.get("unsold_qty", 0)) * _buy_unit_p, 0)
	var _realized_profit: int = (int(_trip.get("freight_fee_agreed", 0)) - _wage_paid_amt) if _is_freight else (_gross - _sold_goods_cost - int(_trip.get("food_cost", 0)) - _wage_paid_amt - int(_trip.get("tariff_paid", 0)))
	_trip["unsold_inventory_cost"] = _unsold_inventory_cost
	_trip["realized_profit"] = _realized_profit
	_carrier["loc"] = _origin
	_carrier["trips_done"] = int(_carrier.get("trips_done", 0)) + 1

	var _ledger: Dictionary = _get_carrier_ledger(_p1b, _carrier_id)
	_ledger["total_profit"] = int(_ledger.get("total_profit", 0)) + _realized_profit
	var _rkey: String = str(_trip["route_key"])
	var _rl: Dictionary = _ledger["route_ledger"].get(_rkey, {"consecutive_losses": 0, "cooldown_until_day": -1})
	var _sold_qty: int = int(_trip.get("sold_qty", 0))
	if _realized_profit < 0 or _sold_qty == 0:
		_ledger["loss_trips"] = int(_ledger.get("loss_trips", 0)) + 1
		_rl["consecutive_losses"] = int(_rl.get("consecutive_losses", 0)) + 1
		_rl["cooldown_until_day"] = _today + CARAVAN_LOSS_COOLDOWN_DAYS
		_carrier["status"] = "liquidating" if int(_trip.get("unsold_qty", 0)) > 0 else "paused"
	else:
		_ledger["profit_trips"] = int(_ledger.get("profit_trips", 0)) + 1
		_rl["consecutive_losses"] = 0
		_rl["cooldown_until_day"] = -1
		_carrier["status"] = "active"
	_rl["last_profit"] = _realized_profit
	_rl["last_sold_qty"] = _sold_qty
	_rl["last_day"] = _today
	_ledger["route_ledger"][_rkey] = _rl

	_trip["return_day"] = _today
	_trip["home_settled"] = true
	_trip["status"] = "returned"
	_archive_caravan_trip(_p1b, _trip)
	return {
		"ok": true,
		"trip": _trip,
		"realized_profit": _realized_profit,
		"wage_paid": _wage_paid_amt,
		"returned_nop": _surv_nop,
	}


static func on_caravan_raided(_team_json: Dictionary, _raider_info: Dictionary = {}, _state_override: Dictionary = {}) -> Dictionary:
	if not is_1b_caravan_team_json(_team_json):
		return {"ok": false, "reason": "not_1b_caravan"}
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _trip_id: String = str(_team_json.get(TEAM_CARAVAN_TRIP_KEY, ""))
	if not _p1b["caravan_trips"].has(_trip_id):
		return {"ok": false, "reason": "trip_not_found"}
	var _trip: Dictionary = _p1b["caravan_trips"][_trip_id]
	if str(_trip.get("team_uid", "")) != "" and str(_trip["team_uid"]) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	if bool(_trip.get("home_settled", false)) or str(_trip.get("status", "")) in ["returned", "raided"]:
		return {"ok": true, "idempotent_noop": true}

	var _today: int = int(_raider_info.get("day", int(_state.get("last_sim_day", 0))))
	var _carrier_id: String = str(_trip["carrier_id"])
	var _carrier: Dictionary = _state["actors"][_carrier_id]
	var _rec_id: String = str(_raider_info.get("recipient_actor", ""))
	var _confirmed_destroyed: bool = bool(_raider_info.get("confirmed_destroyed", false)) or str(_raider_info.get("outcome", "")) == "destroyed"

	if str(_trip.get("status", "")) != "pending_audit":
		# 同一批遇袭只封路一次，待核损转销账时不延长。
		if _raider_info.get("reason", "") not in ["team_deleted_without_home_settlement", "battle_mutual_wipeout"]:
			var attacker := str(_raider_info.get("attacker", _raider_info.get("uid", _trip_id)))
			block_raided_route(_state, _trip.origin_loc, _trip.dest_loc, _today, {
				"trip_id":_trip_id, "attacker":attacker, "enemy_name":_raider_info.get("enemy_name", "沿途劫匪"),
				"goods_uid":_trip.goods_uid, "qty":0 if _trip.get("dest_settled", false) else _trip.get("outbound_qty", 0)})
		# 遇袭路线记冷却并产生风险，逼商队改道或暂缓
		var _rkey: String = str(_trip["route_key"])
		var _ledger: Dictionary = _get_carrier_ledger(_p1b, _carrier_id)
		var _rl: Dictionary = _ledger["route_ledger"].get(_rkey, {"consecutive_losses": 0, "cooldown_until_day": -1})
		_rl["consecutive_losses"] = int(_rl.get("consecutive_losses", 0)) + 1
		_rl["cooldown_until_day"] = _today + CARAVAN_RAID_COOLDOWN_DAYS
		_ledger["route_ledger"][_rkey] = _rl
		_ledger["loss_trips"] = int(_ledger.get("loss_trips", 0)) + 1
	elif not _confirmed_destroyed and not _state["actors"].has(_rec_id):
		return {"ok": true, "idempotent_noop": true, "status": "pending_audit"}

	if _rec_id != "" and _state["actors"].has(_rec_id):
		var _rec: Dictionary = _state["actors"][_rec_id]
		_drain_1b_transit_to(_state, _trip_id, _rec)
		_release_audit_goods(_trip, _rec["stock"])
		var _esc: int = maxi(int(_trip.get("escrow_proceeds", 0)), 0)
		if _esc > 0:
			_rec["cash"] = int(_rec["cash"]) + _esc
			_trip["escrow_proceeds"] = 0
		_close_caravan_loss(_p1b, _carrier, _trip, _today, "raided")
		return {"ok": true, "mode": "transferred", "recipient": _rec_id}

	if _confirmed_destroyed:
		_drain_1b_transit_to_loss(_state, _p1b, _trip_id)
		_release_audit_goods(_trip, _p1b["stats_lost"])
		var _esc2: int = maxi(int(_trip.get("escrow_proceeds", 0)), 0)
		if _esc2 > 0:
			_p1b["stats_lost_cash"] = int(_p1b["stats_lost_cash"]) + _esc2
			_trip["escrow_proceeds"] = 0
		var _pay_wage_loss: bool = bool(_raider_info.get("pay_crew_wage", false))
		if _pay_wage_loss and not bool(_trip.get("crew_wage_paid", false)):
			var _w_ag: int = maxi(int(_trip.get("crew_wage_agreed", 0)), 0)
			var _w_res: int = maxi(int(_trip.get("crew_wage_reserved", 0)), 0)
			if _w_res > 0:
				P1A._release_wage_reservation(_carrier, _w_res)
				_trip["crew_wage_reserved"] = 0
			var _oh_id: String = str(C.NODE_PRIMARY_ACTOR.get(str(_trip["origin_loc"]), C.ACTOR_DELA_HH))
			var _wp: int = mini(_w_ag, int(_carrier["cash"]))
			if _wp > 0 and _state["actors"].has(_oh_id):
				_carrier["cash"] = int(_carrier["cash"]) - _wp
				_state["actors"][_oh_id]["cash"] = int(_state["actors"][_oh_id]["cash"]) + _wp
			_trip["crew_wage_paid"] = true
		_close_caravan_loss(_p1b, _carrier, _trip, _today, "raided")
		return {"ok": true, "mode": "destroyed"}

	# 证据不足 → pending_audit
	var _audit_g: Dictionary = _trip.get("audit_goods", _zero_stock())
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_1b_transit_item(_tr) and str(_tr.get("trip_id", "")) == _trip_id:
			var _u: String = str(_tr.get("goods_uid", ""))
			_audit_g[_u] = int(_audit_g.get(_u, 0)) + maxi(int(_tr.get("qty", 0)), 0)
			_transit.remove_at(_i)
	_trip["audit_goods"] = _audit_g
	_trip["status"] = "pending_audit"
	_trip["audit_reason"] = str(_raider_info.get("reason", "caravan_raid_evidence_insufficient"))
	return {"ok": true, "status": "pending_audit", "audit_reason": _trip["audit_reason"]}


# 追查旧档或失联的 pending_audit 货批：未拿到灭失实证前绝不自动判毁，查实找回后原样退回货主且三账守恒
static func trace_pending_audit_caravan(_state: Dictionary, _trip_id: String, _recovered: bool = true, _day: int = -1) -> Dictionary:
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty() or not _p1b.get("caravan_trips", {}).has(_trip_id):
		return {"ok": false, "reason": "trip_not_found"}
	var _trip: Dictionary = _p1b["caravan_trips"][_trip_id]
	if str(_trip.get("status", "")) != "pending_audit":
		return {"ok": false, "reason": "not_pending_audit", "status": str(_trip.get("status", ""))}
	var _today: int = _day if _day >= 0 else int(_state.get("last_sim_day", 0))
	var _carrier_id: String = str(_trip.get("carrier_id", ""))
	var _team_json: Dictionary = {
		"uid": str(_trip.get("team_uid", "")),
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY,
		TEAM_CARAVAN_TRIP_KEY: _trip_id,
		TEAM_CARAVAN_CARRIER_KEY: _carrier_id,
	}
	if _recovered:
		var _res: Dictionary = on_caravan_raided(_team_json, {"recipient_actor": _carrier_id, "day": _today}, _state)
		if bool(_res.get("ok", false)):
			_trip["status"] = "traced_recovered"
			_res["status"] = "traced_recovered"
		return _res
	var _res_loss: Dictionary = on_caravan_raided(_team_json, {"confirmed_destroyed": true, "day": _today}, _state)
	if bool(_res_loss.get("ok", false)):
		_trip["status"] = "confirmed_destroyed"
		_res_loss["status"] = "confirmed_destroyed"
	return _res_loss


# ==================================================================
# 支柱 B：分批扩展多村镇（翼村 MWVillage0012 / 铁锚村 MWVillage0014）
# ==================================================================

# 通用村借用所属城的主户出资。只看静态路程选最近的独立市场，不读取异地实时价格。
static func _village_market(_city: String, _source: String, _uid: String) -> String:
	for _buyer in EconomyMarketBgUtils._get_local_buyers_for(_city, _uid):
		if _buyer != _source:
			return _city
	var _dest := ""
	var _days := 999
	for _other in C.ROUTE_DAYS.get(_city, {}):
		if not C.CITY_LOCATIONS.has(_other) or C.NODE_PRIMARY_ACTOR.get(_other) == _source:
			continue
		var _distance := EconomyMarketBgUtils._get_route_days(_city, _other)
		if _distance < _days:
			_dest = _other
			_days = _distance
	return _dest


static func resolve_subvillage_config(_village_code: String) -> Dictionary:
	if SUBVILLAGE_CONFIG.has(_village_code):
		return SUBVILLAGE_CONFIG[_village_code]
	if _village_code == C.LOC_LIGHT_VILLAGE or not _village_code.begins_with("MWVillage"):
		return {}
	if not C.LOCATION_TO_NODE.has(_village_code):
		return {}
	var _parent_city: String = str(C.LOCATION_TO_NODE[_village_code])
	var _source_actor: String = str(C.NODE_PRIMARY_ACTOR.get(_parent_city, C.ACTOR_DELA_HH))
	var _out_goods: String = C.GOODS_LINEN
	match _parent_city:
		C.LOC_VERINDOR, C.LOC_RANDAL:
			_out_goods = C.GOODS_TIMBER
		C.LOC_KRISTALA:
			_out_goods = C.GOODS_WAX
		C.LOC_GIRSHA, C.LOC_IDORA:
			_out_goods = C.GOODS_SALT
		_:
			_out_goods = C.GOODS_LINEN
	return {
		"name": _village_code,
		"source_actor": _source_actor,
		"separate_owner": false,
		"dest_loc": _village_market(_parent_city, _source_actor, _out_goods),
		"outbound_goods": _out_goods,
		"alt_outbound_goods": C.GOODS_BREAD,
		"return_goods": C.GOODS_BREAD,
		"return_target": 3,
		"return_cap": 2,
		"home_buffer": 2,
		"driver_wage": 24,
		"generic_1d": true,
	}


static func ensure_subvillage_entry(_state: Dictionary, _vcode: String) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if _p1b["subvillages"].has(_vcode):
		var _existing: Dictionary = _p1b["subvillages"][_vcode]
		if _existing.get("generic_1d", false) and _existing.active_delegations.is_empty():
			var _config := resolve_subvillage_config(_vcode)
			_existing["dest_loc"] = _config.dest_loc
			_existing["outbound_goods"] = _config.outbound_goods
		return _existing
	var _cfg: Dictionary = resolve_subvillage_config(_vcode)
	if _cfg.is_empty():
		return {}
	var _entry: Dictionary = {
		"village_code": _vcode,
		"dest_loc": str(_cfg["dest_loc"]),
		"outbound_goods": str(_cfg["outbound_goods"]),
		"separate_owner": false,
		"generic_1d": true,
		"driver_hh": {"cash": 0, "total_wages_received": 0, "stock": {}},
		"active_delegations": {},
		"intel": {"intel_day": 0},
		"last_trip": {},
	}
	_p1b["subvillages"][_vcode] = _entry
	return _entry


static func is_1b_pilot_village(_village_code: String) -> bool:
	return not resolve_subvillage_config(_village_code).is_empty()


static func try_dispatch_subvillage(_village_node: MWLocationVillage, _opts: Dictionary = {}) -> Dictionary:
	if _village_node == null or not is_instance_valid(_village_node):
		return {"ok": false, "reason": "no_village_node"}
	var _vcode: String = _village_node.get_location_code()
	var _cfg_d: Dictionary = resolve_subvillage_config(_vcode)
	if _cfg_d.is_empty():
		return {"ok": false, "reason": "not_1b_village"}
	if not EconomyMarketBgUtils.has_active_state():
		return {"ok": false, "reason": "market_bg_inactive"}
	var _state: Dictionary = WSData.economy_data[C.DATA_KEY]
	var _today: int = int(WSData.get_system_counter())
	var _res: Dictionary = create_subvillage_delegation(_state, _vcode, _today, _opts)
	if not bool(_res.get("ok", false)):
		return _res

	var _dest_code: String = str(_res["delegation"]["dest_loc"])
	var _nop: int = int(_res["nop"])
	var _pop_total: int = _nop * int(LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO)
	var _resource_json: Dictionary = {
		"population_total": _pop_total,
		"population_working_age": _pop_total,
		"excess_goods": 0,
		"consumption_goods": 0,
	}
	var _spawn_pos: Vector2 = _village_node.get_near_entrance_position(GlobalLocationData.get_location_point(_dest_code))
	var _team_json: Dictionary = TeamUtils.generate_villager_team_json(
		_resource_json, _spawn_pos, _vcode, _dest_code,
		str(_village_node.city_data.get("ethnicity", WSCountryData.ETHNICITY_ENUM.SAINA)),
		str(_village_node.city_data.get("name", str(_cfg_d.get("name", _vcode))))
	)
	_team_json["uid"] = str(_res["team_uid"])
	_team_json["money"] = 0
	_team_json["food_stock_value"] = float(_res["food_points_loaded"])
	_team_json[TEAM_SUBVILLAGE_DEL_KEY] = str(_res["delegation_id"])
	_team_json[TEAM_SUBVILLAGE_LOC_KEY] = _vcode

	_village_node.economic_system_node.subtract(_resource_json)
	TeamUtils.queue_create_team(_team_json)
	_res["team_json"] = _team_json
	return _res


# 空跑后从目的地收集新的真实买讯，沿原运输路线传回。读档不重置传递时间。
static func update_village_market_messages(_state: Dictionary, _day: int) -> void:
	var _villages: Dictionary = get_1b_readonly(_state).get("subvillages", {})
	for _code in _villages:
		var _v: Dictionary = _villages[_code]
		var _last: Dictionary = _v.get("last_trip", {})
		var _returned := int(_last.get("return_day", -1))
		if int(_last.get("sold_qty", -1)) != 0 or _day <= _returned or not _v.active_delegations.is_empty():
			continue
		var _intel: Dictionary = _v.intel
		if int(_intel.get("intel_day", 0)) > _returned:
			continue
		var _cfg := resolve_subvillage_config(_code)
		if _cfg.is_empty():
			continue
		var _dest: String = _last.get("dest_loc", _cfg.dest_loc)
		var _uid: String = _last.get("goods_uid", _cfg.outbound_goods)
		if is_route_disrupted(_state, _code, _dest, _day):
			_intel.erase("observed_day")
			continue
		if _intel.has("observed_day"):
			if _day - int(_intel.observed_day) >= 2:
				_intel["intel_day"] = _day
				_intel.erase("observed_day")
			continue
		var _owner_id: String = "" if _v.get("separate_owner", false) else _cfg.source_actor
		if EconomyMarketBgUtils._has_willing_buyer_at(_state, _dest, _uid, _owner_id):
			_intel["observed_day"] = _day


static func create_subvillage_delegation(_state: Dictionary, _vcode: String, _today: int, _opts: Dictionary = {}) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not is_enabled(_state) or not bool(_p1b.get("subvillages_enabled", true)):
		return {"ok": false, "reason": "subvillages_1b_disabled"}
	var _cfg: Dictionary = resolve_subvillage_config(_vcode)
	if _cfg.is_empty():
		return {"ok": false, "reason": "unknown_subvillage"}
	if bool(_cfg.get("generic_1d", false)) and not bool(_opts.get("allow_concurrent", false)):
		var _active_gen: int = 0
		for _gk in _p1b["subvillages"].keys():
			var _gsv = _p1b["subvillages"][_gk]
			if _gsv is Dictionary and bool(_gsv.get("generic_1d", false)):
				for _active in _gsv.get("active_delegations", {}).values():
					if _active.get("status", "") != "pending_audit":
						_active_gen += 1
						break
		if _active_gen >= 1:
			return {"ok": false, "reason": "generic_subvillage_concurrency_cap"}
	var _sv: Dictionary = ensure_subvillage_entry(_state, _vcode)
	if not _sv["active_delegations"].is_empty() and not bool(_opts.get("allow_concurrent", false)):
		return {"ok": false, "reason": "active_subvillage_delegation"}

	var _dest_loc: String = str(_opts.get("venture_dest", _sv["dest_loc"]))

	var _owner: Dictionary = _get_subvillage_owner_wallet(_state, _sv, _cfg)
	var _out_uid: String = str(_opts.get("outbound_goods", _sv["outbound_goods"]))
	var _buf: int = maxi(int(_opts.get("home_buffer", _cfg["home_buffer"])), 0)
	var _source_id := "" if bool(_sv.get("separate_owner", false)) else str(_cfg["source_actor"])
	var _surplus: int = maxi(_available_village_stock(_state, _owner, _source_id, _out_uid) - _buf, 0)
	if _surplus <= 0 and not _opts.has("venture_id"):
		# 尝试副产商品（例如翼村蜡块不够改发木材）
		var _alt_uid: String = str(_cfg.get("alt_outbound_goods", ""))
		if _alt_uid != "":
			var _alt_surplus: int = maxi(_available_village_stock(_state, _owner, _source_id, _alt_uid) - _buf, 0)
			if _alt_surplus > 0:
				_out_uid = _alt_uid
				_surplus = _alt_surplus
	if _surplus <= 0:
		return {"ok": false, "reason": "no_surplus_goods"}

	if _cfg.get("generic_1d", false) and _out_uid != _cfg.outbound_goods:
		_dest_loc = _village_market(C.LOCATION_TO_NODE[_vcode], _source_id, _out_uid)
	if _dest_loc == "" or is_route_disrupted(_state, _vcode, _dest_loc, _today):
		return {"ok": false, "reason": "route_disrupted"}

	# 上趟扑空且无新买讯则等待
	var _lt: Dictionary = _sv.get("last_trip", {})
	var _intel: Dictionary = _sv["intel"]
	if not _lt.is_empty() and int(_lt.get("sold_qty", -1)) == 0 and int(_intel.get("intel_day", 0)) <= int(_lt.get("return_day", -1)):
		return {"ok": false, "reason": "last_trip_empty_handed_wait_new_intel"}

	var _wage: int = maxi(int(_opts.get("driver_wage", _cfg["driver_wage"])), 0)
	if P1A.get_actor_spendable_cash(_owner, 0) < _wage:
		return {"ok": false, "reason": "insufficient_wage_cash"}

	var _qty: int = mini(_surplus, int(_opts.get("max_qty", 2)))
	if _qty <= 0:
		return {"ok": false, "reason": "invalid_qty"}
	var _nop: int = maxi(int(_opts.get("nop", P1A.DEFAULT_TRIP_NOP)), 1)
	var _food_points: float = float(_opts.get("pre_provisioned_food_points", 15.0))
	var _food_units: int = 0
	var _food_pre: bool = _opts.has("pre_provisioned_food_points")
	if not _food_pre:
		var _bread := _available_village_stock(_state, _owner, _source_id, C.GOODS_BREAD)
		if _bread < 1 or (_out_uid == C.GOODS_BREAD and _bread <= _qty):
			return {"ok": false, "reason": "insufficient_travel_food"}
		_owner["stock"][C.GOODS_BREAD] = int(_owner["stock"][C.GOODS_BREAD]) - 1
		_food_units = 1
		_food_points = P1A.FOOD_POINTS_PER_BREAD

	_owner["reserved_cash"] = P1A.get_actor_reserved_cash(_owner) + _wage
	_owner["stock"][_out_uid] = int(_owner["stock"][_out_uid]) - _qty

	var _del_id: String = _next_id(_state, "p1b_vdel")
	var _team_uid: String = str(_opts.get("team_uid", CommonUtils.generate_uuid(CommonConstants.UUID_PREFIX_ENUM.TEAM)))
	_state["in_transit"].append({
		"id": _next_id(_state, "tr_p1b_v"),
		"mode": TRANSIT_MODE_1B,
		"subvillage_del_id": _del_id,
		"village_code": _vcode,
		"team_uid": _team_uid,
		"actor": str(_cfg["source_actor"]),
		"from": _vcode,
		"to": _dest_loc,
		"goods_uid": _out_uid,
		"qty": _qty,
		"direction": "outbound",
		"depart_day": _today,
		"arrive_day": _today + 2,
		"porter_escrow": 0,
	})

	var _ret_uid: String = str(_cfg["return_goods"])
	var _ret_need: int = maxi(int(_cfg["return_target"]) - int(_owner["stock"].get(_ret_uid, 0)), 0)
	var _del: Dictionary = {
		"id": _del_id,
		"village_code": _vcode,
		"team_uid": _team_uid,
		"dest_loc": _dest_loc,
		"goods_uid": _out_uid,
		"return_goods_uid": _ret_uid,
		"return_buy_cap": mini(_ret_need, int(_cfg["return_cap"])),
		"outbound_qty": _qty,
		"sold_qty": 0,
		"unsold_qty": _qty,
		"return_bought_qty": 0,
		"escrow_proceeds": 0,
		"wage_agreed": _wage,
		"wage_reserved": _wage,
		"wage_paid": false,
		"depart_nop": _nop,
		"returned_nop": -1,
		"travel_food_units": _food_units,
		"travel_food_pre": _food_pre,
		"travel_food_points_start": _food_points,
		"depart_day": _today,
		"status": "outbound",
		"dest_settled": false,
		"home_settled": false,
	}
	if _opts.has("venture_id"):
		_del["venture_id"] = _opts.venture_id
		_del["venture_independent"] = _opts.venture_independent
	_sv["active_delegations"][_del_id] = _del
	_p1b["pop_stats"]["village_out"] = int(_p1b["pop_stats"].get("village_out", 0)) + _nop
	return {"ok": true, "delegation_id": _del_id, "team_uid": _team_uid, "delegation": _del, "nop": _nop, "food_points_loaded": _food_points}


# 异常退场先托管。仅在有实际接收者或确认灭失后核销，普通回村已从 active_delegations 移除。
static func on_subvillage_raided(_team_json: Dictionary, _info: Dictionary = {}, _state_override: Dictionary = {}) -> Dictionary:
	if not is_1b_subvillage_team_json(_team_json):
		return {"ok": false, "reason": "not_1b_subvillage"}
	var _state := _state_override if not _state_override.is_empty() else _get_active_state()
	var _p1b := get_1b_readonly(_state)
	var _vcode := str(_team_json.get(TEAM_SUBVILLAGE_LOC_KEY, ""))
	var _id := str(_team_json.get(TEAM_SUBVILLAGE_DEL_KEY, ""))
	var _sv: Dictionary = _p1b.get("subvillages", {}).get(_vcode, {})
	var _del: Dictionary = _sv.get("active_delegations", {}).get(_id, {})
	if _del.is_empty():
		return {"ok": true, "idempotent_noop": true}
	if str(_del.get("team_uid", "")) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	if _del.get("status", "") != "pending_audit":
		var _held: Dictionary = {}
		var _transit: Array = _state["in_transit"]
		for _i in range(_transit.size() - 1, -1, -1):
			var _tr = _transit[_i]
			if _tr is Dictionary and is_1b_transit_item(_tr) and str(_tr.get("subvillage_del_id", "")) == _id:
				var _uid := str(_tr["goods_uid"])
				_held[_uid] = int(_held.get(_uid, 0)) + maxi(int(_tr["qty"]), 0)
				_transit.remove_at(_i)
		_del["audit_goods"] = _held
		_del["status"] = "pending_audit"
		_del["audit_reason"] = str(_info.get("reason", "team_deleted_without_home_settlement"))
	var _recipient: Dictionary = _state["actors"].get(str(_info.get("recipient_actor", "")), {})
	if _recipient.is_empty() and not bool(_info.get("confirmed_destroyed", false)):
		return {"ok": true, "status": "pending_audit"}
	var _cash := maxi(int(_del.get("escrow_proceeds", 0)), 0)
	if _recipient.is_empty():
		_release_audit_goods(_del, _p1b["stats_lost"])
		_p1b["stats_lost_cash"] += _cash
	else:
		_release_audit_goods(_del, _recipient["stock"])
		_recipient["cash"] += _cash
	var _owner := _get_subvillage_owner_wallet(_state, _sv, resolve_subvillage_config(_vcode))
	P1A._release_wage_reservation(_owner, int(_del.get("wage_reserved", 0)))
	if not bool(_del.get("travel_food_pre", false)):
		var _lost: Dictionary = _p1b["stats_lost"]
		_lost[C.GOODS_BREAD] = int(_lost.get(C.GOODS_BREAD, 0)) + int(_del.get("travel_food_units", 0))
	var _pop: Dictionary = _p1b["pop_stats"]
	_pop["village_out"] = maxi(int(_pop.get("village_out", 0)) - int(_del["depart_nop"]), 0)
	_pop["village_casualties"] = int(_pop.get("village_casualties", 0)) + int(_del["depart_nop"])
	EconomyStage5IndustryProjectsUtils.record_live_village_trip(_state, _del, 0, true)
	_sv["active_delegations"].erase(_id)
	return {"ok": true, "status": "raided"}


static func on_subvillage_arrive_dest(_location_code: String, _team_json: Dictionary, _state_override: Dictionary = {}, _opts: Dictionary = {}) -> Dictionary:
	if not is_1b_subvillage_team_json(_team_json):
		return {"ok": false, "reason": "not_1b_subvillage"}
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _vcode: String = str(_team_json.get(TEAM_SUBVILLAGE_LOC_KEY, ""))
	var _del_id: String = str(_team_json.get(TEAM_SUBVILLAGE_DEL_KEY, ""))
	if not _p1b["subvillages"].has(_vcode) or not _p1b["subvillages"][_vcode]["active_delegations"].has(_del_id):
		return {"ok": false, "reason": "subvillage_del_not_found"}

	var _sv: Dictionary = _p1b["subvillages"][_vcode]
	var _del: Dictionary = _sv["active_delegations"][_del_id]
	if str(_del.get("team_uid", "")) != "" and str(_del["team_uid"]) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	if _del.get("status", "") == "pending_audit":
		return {"ok": false, "reason": "pending_audit"}
	if _location_code != str(_del["dest_loc"]) or bool(_del["dest_settled"]):
		return {"ok": true, "idempotent_noop": true, "delegation": _del}

	var _today: int = int(_opts.get("day", int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))))
	var _actors: Dictionary = _state["actors"]
	var _nodes: Dictionary = _state["nodes"]
	var _dest: String = str(_del["dest_loc"])
	var _uid: String = str(_del["goods_uid"])
	var _price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _dest, _uid)
	var _left: int = int(_del["outbound_qty"])
	var _sold: int = 0

	var _cfg := resolve_subvillage_config(_vcode)
	var _owner_id: String = "" if _sv.get("separate_owner", false) else _cfg.source_actor
	for _bid in EconomyMarketBgUtils._get_local_buyers_for(_dest, _uid):
		# 旧存档在途车队也不能让货主自己付款接货。
		if _bid == _owner_id:
			continue
		if _left <= 0:
			break
		var _bid_s: String = str(_bid)
		var _buyer: Dictionary = _actors[_bid_s]
		var _take: int = EconomyMarketBgUtils._compute_buyer_willing_qty(_state, _bid_s, _buyer, _dest, _uid, _price, _left)
		if _take <= 0 or P1A.get_actor_spendable_cash(_buyer, 0) < _take * _price:
			continue
		_buyer["cash"] = int(_buyer["cash"]) - _take * _price
		_del["escrow_proceeds"] = int(_del["escrow_proceeds"]) + _take * _price
		_buyer["stock"][_uid] = int(_buyer["stock"].get(_uid, 0)) + _take
		EconomyMarketBgUtils._reduce_need_after_buy(_buyer, _nodes[_dest], _uid, _take)
		_nodes[_dest]["daily_traded"][_uid] = int(_nodes[_dest]["daily_traded"].get(_uid, 0)) + _take
		_sold += _take
		_left -= _take

	_del["sold_qty"] = _sold
	_del["unsold_qty"] = _left
	# 更新在途记录
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_1b_transit_item(_tr) and str(_tr.get("subvillage_del_id", "")) == _del_id:
			if _left <= 0:
				_transit.remove_at(_i)
			else:
				_tr["qty"] = _left
				_tr["direction"] = "return"
				_tr["from"] = _dest
				_tr["to"] = _vcode

	# 回程按实际回款捎买村缺物资（仅用代管售款，不赊账）
	var _rcap: int = maxi(int(_del.get("return_buy_cap", 0)), 0)
	var _ruid: String = str(_del["return_goods_uid"])
	var _esc: int = int(_del["escrow_proceeds"])
	var _dest_hh_id: String = str(C.NODE_PRIMARY_ACTOR.get(_dest, ""))
	if _rcap > 0 and _esc > 0 and _dest_hh_id != _owner_id and _actors.has(_dest_hh_id):
		var _seller: Dictionary = _actors[_dest_hh_id]
		var _avail: int = maxi(EconomyStage2MarketUtils.get_sellable_stock(_state, _dest_hh_id, _ruid) - 2, 0)
		var _rp: int = EconomyMarketBgUtils.get_node_unit_price(_state, _dest, _ruid)
		var _rbuy: int = mini(mini(_rcap, _avail), _esc / maxi(_rp, 1))
		if _rbuy > 0:
			_del["escrow_proceeds"] = _esc - _rbuy * _rp
			_seller["cash"] = int(_seller["cash"]) + _rbuy * _rp
			_seller["stock"][_ruid] = int(_seller["stock"][_ruid]) - _rbuy
			_del["return_bought_qty"] = _rbuy
			_del["return_purchase_cost"] = _rbuy * _rp
			_state["in_transit"].append({
				"id": _next_id(_state, "tr_p1b_vret"),
				"mode": TRANSIT_MODE_1B,
				"subvillage_del_id": _del_id,
				"village_code": _vcode,
				"team_uid": str(_del["team_uid"]),
				"actor": str(resolve_subvillage_config(_vcode).get("source_actor", C.ACTOR_DELA_HH)),
				"from": _dest,
				"to": _vcode,
				"goods_uid": _ruid,
				"qty": _rbuy,
				"direction": "return",
				"depart_day": _today,
				"arrive_day": _today + 2,
				"porter_escrow": 0,
			})

	_del["dest_settled"] = true
	_del["status"] = "returning"
	EconomyLocalEvolutionUtils.record_freight(_state, _dest, _today, _del.get("team_uid", _del_id), _sold)
	return {"ok": true, "delegation": _del, "sold_qty": _sold, "unsold_qty": _left, "return_bought": int(_del["return_bought_qty"])}


static func on_subvillage_return_home(_location_code: String, _team_node_or_json, _state_override: Dictionary = {}, _opts: Dictionary = {}) -> Dictionary:
	var _team_json: Dictionary = _extract_team_json(_team_node_or_json)
	if not is_1b_subvillage_team_json(_team_json):
		return {"ok": false, "reason": "not_1b_subvillage"}
	var _state: Dictionary = _state_override if not _state_override.is_empty() else _get_active_state()
	if _state.is_empty():
		return {"ok": false, "reason": "no_state"}
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _vcode: String = str(_team_json.get(TEAM_SUBVILLAGE_LOC_KEY, ""))
	var _del_id: String = str(_team_json.get(TEAM_SUBVILLAGE_DEL_KEY, ""))
	if not _p1b["subvillages"].has(_vcode) or not _p1b["subvillages"][_vcode]["active_delegations"].has(_del_id):
		return {"ok": false, "reason": "subvillage_del_not_found"}

	var _cfg: Dictionary = resolve_subvillage_config(_vcode)
	var _sv: Dictionary = _p1b["subvillages"][_vcode]
	var _del: Dictionary = _sv["active_delegations"][_del_id]
	if str(_del.get("team_uid", "")) != "" and str(_del["team_uid"]) != str(_team_json.get("uid", "")):
		return {"ok": false, "reason": "team_uid_mismatch"}
	if _del.get("status", "") == "pending_audit":
		return {"ok": false, "reason": "pending_audit"}
	if _location_code != _vcode or bool(_del["home_settled"]):
		return {"ok": true, "idempotent_noop": true, "delegation": _del}

	var _today: int = int(_opts.get("day", int(WSData.get_system_counter()) if _state_override.is_empty() else int(_state.get("last_sim_day", 0))))
	var _owner: Dictionary = _get_subvillage_owner_wallet(_state, _sv, _cfg)

	# 交还代管售款与所有在途/返程货物
	var _cash_back: int = maxi(int(_del.get("escrow_proceeds", 0)), 0)
	if _cash_back > 0:
		_owner["cash"] = int(_owner["cash"]) + _cash_back
		_del["escrow_proceeds"] = 0

	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_1b_transit_item(_tr) and str(_tr.get("subvillage_del_id", "")) == _del_id:
			var _u: String = str(_tr.get("goods_uid", ""))
			var _q: int = maxi(int(_tr.get("qty", 0)), 0)
			if _q > 0:
				_owner["stock"][_u] = int(_owner["stock"].get(_u, 0)) + _q
				if _tr.get("direction", "") == "return":
					EconomyLocalEvolutionUtils.record_freight(_state, _vcode, _today, _del.get("team_uid", _del_id), _q, true)
			_transit.remove_at(_i)

	# 结清行粮
	if not bool(_del.get("travel_food_pre", false)):
		var _fu: int = maxi(int(_del.get("travel_food_units", 0)), 0)
		var _fstart: float = float(_del.get("travel_food_points_start", 0.0))
		var _fend: float = clampf(float(_team_json.get("food_stock_value", _fstart)), 0.0, _fstart)
		if _fu > 0:
			var _wb: int = mini(int(floor(_fend / P1A.FOOD_POINTS_PER_BREAD)), _fu)
			if _wb > 0:
				_owner["stock"][C.GOODS_BREAD] = int(_owner["stock"].get(C.GOODS_BREAD, 0)) + _wb
			var _eaten: int = maxi(_fu - _wb, 0)
			if _eaten > 0:
				_state["stats"]["consumed"][C.GOODS_BREAD] = int(_state["stats"]["consumed"].get(C.GOODS_BREAD, 0)) + _eaten
		_del["travel_food_units"] = 0

	# 支付工钱给该村赶车人家庭（零成交仍须支付！）
	var _wage: int = maxi(int(_del.get("wage_agreed", 0)), 0)
	if int(_del.get("wage_reserved", 0)) > 0:
		P1A._release_wage_reservation(_owner, int(_del["wage_reserved"]))
		_del["wage_reserved"] = 0
	if _wage > 0 and not bool(_del.get("wage_paid", false)):
		var _pay: int = mini(_wage, int(_owner["cash"]))
		_owner["cash"] = int(_owner["cash"]) - _pay
		_sv["driver_hh"]["cash"] = int(_sv["driver_hh"]["cash"]) + _pay
		_sv["driver_hh"]["total_wages_received"] = int(_sv["driver_hh"]["total_wages_received"]) + _pay
		_del["wage_paid"] = true

	var _dep_nop: int = int(_del["depart_nop"])
	var _surv: int = _extract_surviving_nop(_team_node_or_json, _dep_nop, _opts)
	_del["returned_nop"] = _surv
	_p1b["pop_stats"]["village_out"] = maxi(int(_p1b["pop_stats"].get("village_out", 0)) - _dep_nop, 0)
	_p1b["pop_stats"]["village_casualties"] = int(_p1b["pop_stats"].get("village_casualties", 0)) + maxi(_dep_nop - _surv, 0)

	_del["home_settled"] = true
	_del["status"] = "returned"
	_sv["intel"]["intel_day"] = _today
	_sv["intel"].erase("observed_day")
	_sv["last_trip"] = {
		"goods_uid": _del.goods_uid,
		"dest_loc": _del.dest_loc,
		"return_day": _today,
		"sold_qty": int(_del["sold_qty"]),
	}
	if not _sv.get("generic_1d", false):
		_sv["last_trip"].merge({
			"id": _del_id,
			"unsold_qty": int(_del["unsold_qty"]),
			"return_bought_qty": int(_del["return_bought_qty"]),
			"cash_back": _cash_back,
			"wage_paid": _wage,
		})
	EconomyStage5IndustryProjectsUtils.record_live_village_trip(_state, _del, _cash_back, false)
	_sv["active_delegations"].erase(_del_id)
	return {"ok": true, "delegation": _del, "cash_back": _cash_back, "returned_nop": _surv}


# ==================================================================
# 支柱 C：试点领主（lord_hero_0003 德拉领主）粮饷双约束补兵与复出核账（08 第三节）
# ==================================================================

static func evaluate_lord_recruitment_and_supply(
	_state: Dictionary, _lord_uid: String, _current_nop: int, _current_food_points: float,
	_want_add: int, _opts: Dictionary = {}
) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not is_enabled(_state) or not bool(_p1b.get("lord_supply_enabled", true)):
		return {"approved_add": _want_add, "reason": "lord_supply_disabled", "bypassed": true}
	var _ls_map: Dictionary = _p1b.get("lord_supply", {})
	if not _ls_map.has(_lord_uid):
		return {"approved_add": _want_add, "reason": "non_pilot_lord", "bypassed": true}

	var _ls: Dictionary = _ls_map[_lord_uid]
	var _patrol_days: int = maxi(int(_opts.get("patrol_days", _ls.get("patrol_days", LORD_PATROL_DAYS_DEFAULT))), 1)
	var _reserve_days: int = maxi(int(_opts.get("reserve_days", _ls.get("reserve_days", LORD_RESERVE_DAYS_DEFAULT))), 1)
	var _total_days: int = _patrol_days + _reserve_days
	var _recruit_cost: int = maxi(int(_opts.get("recruit_cost", _ls.get("recruit_cost", LORD_RECRUIT_COST_PER_SOLDIER))), 1)
	var _daily_wage: int = maxi(int(_opts.get("daily_wage", _ls.get("daily_wage", LORD_DAILY_WAGE_PER_SOLDIER))), 1)

	# 1) 先核现有部队的巡逻军费（08：库里粮够而军费不够，先供养旧兵、推迟新招）
	var _treasury: int = maxi(int(_ls.get("treasury_cash", 0)), 0)
	var _existing_upkeep: int = _current_nop * _daily_wage * _patrol_days
	var _free_cash_for_recruit: int = maxi(_treasury - _existing_upkeep, 0)
	var _max_by_cash: int = _free_cash_for_recruit / (_recruit_cost + _daily_wage * _patrol_days)

	# 2) 再核口粮约束（08 案例：20 人带 15 粮刚好够 5 天，补到 23 人需 17.25 粮；粮不够就少招或等补给！）
	var _granary_food_avail: float = float(_ls.get("granary_food_points", 0.0)) + float(_ls.get("granary_bread_units", 0)) * P1A.FOOD_POINTS_PER_BREAD
	var _total_food_avail: float = maxf(_current_food_points, 0.0) + _granary_food_avail
	var _food_per_soldier: float = P1A.FOOD_PER_PERSON_PER_DAY * float(_total_days)
	var _max_total_nop_by_food: int = int(floor((_total_food_avail + 0.0001) / _food_per_soldier))
	var _max_by_food: int = maxi(_max_total_nop_by_food - _current_nop, 0)

	var _approved: int = mini(maxi(_want_add, 0), mini(_max_by_cash, _max_by_food))
	var _reason: String = "approved"
	if _approved < _want_add:
		if _max_by_food <= _max_by_cash:
			_reason = "insufficient_grain_wait_supply"
		else:
			_reason = "insufficient_treasury_keep_existing_troops"
	var _needed_food_total: float = float(_current_nop + _approved) * _food_per_soldier
	var _food_draw_from_granary: float = maxf(_needed_food_total - _current_food_points, 0.0)
	var _res: Dictionary = {
		"bypassed": false,
		"lord_uid": _lord_uid,
		"want_add": _want_add,
		"approved_add": _approved,
		"max_by_cash": _max_by_cash,
		"max_by_food": _max_by_food,
		"existing_upkeep_reserved": _existing_upkeep,
		"recruit_cash_cost": _approved * _recruit_cost,
		"food_required_total": _needed_food_total,
		"food_draw_from_granary": _food_draw_from_granary,
		"reason": _reason,
	}
	_ls["last_decision"] = _res.duplicate(true)
	return _res


static func authorize_and_settle_lord_replenish(
	_state: Dictionary, _lord_uid: String, _team_json: Dictionary, _want_add: int, _opts: Dictionary = {}
) -> Dictionary:
	var _cur_nop: int = P1A._count_living_nop_from_json(_team_json)
	if _cur_nop < 0:
		_cur_nop = int(_opts.get("current_nop", 0))
	var _cur_food: float = float(_team_json.get("food_stock_value", 0.0))
	var _eval: Dictionary = evaluate_lord_recruitment_and_supply(_state, _lord_uid, _cur_nop, _cur_food, _want_add, _opts)
	if bool(_eval.get("bypassed", false)):
		return _eval

	var _p1b: Dictionary = ensure_1b_state(_state)
	var _ls: Dictionary = _p1b["lord_supply"][_lord_uid]
	var _approved: int = int(_eval["approved_add"])
	if _approved <= 0:
		_ls["deferred_recruits"] = int(_ls.get("deferred_recruits", 0)) + maxi(_want_add, 0)
		return _eval

	# 真实扣军费付给领地居民（严守现金守恒！）
	var _cost: int = int(_eval["recruit_cash_cost"])
	var _home_hh_id: String = str(C.NODE_PRIMARY_ACTOR.get(str(_ls["home_city"]), C.ACTOR_DELA_HH))
	if _cost > 0 and _state["actors"].has(_home_hh_id):
		var _pay: int = mini(_cost, int(_ls["treasury_cash"]))
		_ls["treasury_cash"] = int(_ls["treasury_cash"]) - _pay
		_state["actors"][_home_hh_id]["cash"] = int(_state["actors"][_home_hh_id]["cash"]) + _pay

	# 从领主粮仓真实拨粮到队伍（整份拆散粮，不凭空生粮）
	var _draw_food: float = float(_eval["food_draw_from_granary"])
	if _draw_food > 0.001:
		var _gpts: float = float(_ls.get("granary_food_points", 0.0))
		if _gpts < _draw_food and int(_ls.get("granary_bread_units", 0)) > 0:
			var _need_u: int = int(ceil((_draw_food - _gpts) / P1A.FOOD_POINTS_PER_BREAD))
			var _take_u: int = mini(_need_u, int(_ls["granary_bread_units"]))
			_ls["granary_bread_units"] = int(_ls["granary_bread_units"]) - _take_u
			_ls["in_field_food_units"] = int(_ls.get("in_field_food_units", 0)) + _take_u
			_gpts += float(_take_u) * P1A.FOOD_POINTS_PER_BREAD
		var _actual_draw: float = minf(_gpts, _draw_food)
		_ls["granary_food_points"] = maxf(_gpts - _actual_draw, 0.0)
		_team_json["food_stock_value"] = _cur_food + _actual_draw

	_ls["total_recruited"] = int(_ls.get("total_recruited", 0)) + _approved
	_eval["treasury_after"] = int(_ls["treasury_cash"])
	_eval["food_after"] = float(_team_json.get("food_stock_value", 0.0))
	return _eval


# 领主从本地市场用真实军费采购面包补粮仓（商路送粮进城后领主才买得到！）
static func lord_buy_grain_from_home_market(_state: Dictionary, _lord_uid: String, _units: int = 1) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not _p1b["lord_supply"].has(_lord_uid):
		return {"ok": false, "bought": 0, "reason": "invalid_lord"}
	var _city: String = str(_p1b["lord_supply"][_lord_uid].get("home_city", ""))
	if _city == "":
		return {"ok": false, "bought": 0, "reason": "lost_home_fief"}
	return lord_buy_grain_from_market(_state, _lord_uid, _city, _units)


static func lord_buy_grain_from_market(_state: Dictionary, _lord_uid: String, _loc_code: String, _units: int = 1) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not _p1b["lord_supply"].has(_lord_uid) or _units <= 0:
		return {"ok": false, "bought": 0, "reason": "invalid_lord"}
	var _ls: Dictionary = _p1b["lord_supply"][_lord_uid]
	var _market_city: String = resolve_market_node_for_location(_loc_code)
	if _market_city == "" or not C.NODE_PRIMARY_ACTOR.has(_market_city):
		return {"ok": false, "bought": 0, "reason": "no_market_node"}
	var _hh_id: String = str(C.NODE_PRIMARY_ACTOR[_market_city])
	if not _state["actors"].has(_hh_id):
		return {"ok": false, "bought": 0, "reason": "missing_seller_actor"}
	var _hh: Dictionary = _state["actors"][_hh_id]
	var _avail: int = maxi(int(_hh["stock"].get(C.GOODS_BREAD, 0)) - 2, 0)
	if _avail <= 0:
		return {"ok": false, "bought": 0, "reason": "no_market_bread"}
	var _price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _market_city, C.GOODS_BREAD)
	var _can_afford: int = int(_ls.get("treasury_cash", 0)) / maxi(_price, 1)
	var _buy: int = mini(mini(_units, _avail), _can_afford)
	if _buy <= 0:
		return {"ok": false, "bought": 0, "reason": "insufficient_treasury"}
	var _cost: int = _buy * _price
	_ls["treasury_cash"] = int(_ls["treasury_cash"]) - _cost
	_hh["cash"] = int(_hh["cash"]) + _cost
	_hh["stock"][C.GOODS_BREAD] = int(_hh["stock"][C.GOODS_BREAD]) - _buy
	_ls["granary_bread_units"] = int(_ls["granary_bread_units"]) + _buy
	var _receipt: Dictionary = {
		"day": int(_state.get("last_sim_day", 0)),
		"loc": _market_city,
		"seller": _hh_id,
		"qty": _buy,
		"unit_price": _price,
		"cost": _cost,
	}
	_ls["last_receipt"] = _receipt
	return {"ok": true, "bought": _buy, "cost": _cost, "receipt": _receipt}


# 试点领主复出：从真实领地金库与粮仓拨款，绝不凭空再发 8000~12000 开局随机钱！
static func apply_pilot_lord_revive_budget(_state: Dictionary, _lord_uid: String, _team_json: Dictionary) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not is_enabled(_state) or not bool(_p1b.get("lord_supply_enabled", true)):
		return {"applied": false}
	if not _p1b["lord_supply"].has(_lord_uid):
		var _ensured: Dictionary = ensure_lord_supply_entry(_state, _lord_uid)
		if _ensured.is_empty():
			return {"applied": false}
	if bool(_team_json.get("p1c_revive_budget_applied", false)):
		return {"applied": true, "idempotent_noop": true, "money": int(_team_json.get("money", 0)), "food": float(_team_json.get("food_stock_value", 0.0))}
	var _ls: Dictionary = _p1b["lord_supply"][_lord_uid]
	var _tuid: String = str(_team_json.get("uid", ""))
	if _tuid != "" and str(_ls.get("last_revive_team_uid", "")) == _tuid:
		_team_json["p1c_revive_budget_applied"] = true
		return {"applied": true, "idempotent_noop": true, "money": int(_team_json.get("money", 0)), "food": float(_team_json.get("food_stock_value", 0.0))}
	var _draw_cash: int = mini(maxi(int(_ls.get("treasury_cash", 0)), 0), 150)
	# 真实从领地金库划拨到出征随身托管（严守总现金守恒，绝不凭空再发 8000~12000 随机钱）
	_ls["treasury_cash"] = maxi(int(_ls.get("treasury_cash", 0)) - _draw_cash, 0)
	_ls["field_cash_escrow"] = int(_ls.get("field_cash_escrow", 0)) + _draw_cash
	_team_json["money"] = _draw_cash
	_team_json["ignore_food_consume"] = not bool(_ls.get("enable_food_consume", false))
	var _food_start: float = minf(float(_ls.get("granary_food_points", 0.0)), 20.0)
	if _food_start < 10.0 and int(_ls.get("granary_bread_units", 0)) > 0:
		_ls["granary_bread_units"] = int(_ls["granary_bread_units"]) - 1
		_ls["in_field_food_units"] = int(_ls.get("in_field_food_units", 0)) + 1
		_ls["granary_food_points"] = float(_ls.get("granary_food_points", 0.0)) + P1A.FOOD_POINTS_PER_BREAD
		_food_start = minf(float(_ls["granary_food_points"]), 20.0)
	_ls["granary_food_points"] = maxf(float(_ls.get("granary_food_points", 0.0)) - _food_start, 0.0)
	_team_json["food_stock_value"] = _food_start
	_team_json["p1c_revive_budget_applied"] = true
	_ls["last_revive_team_uid"] = _tuid
	_ls["revive_count"] = int(_ls.get("revive_count", 0)) + 1
	return {"applied": true, "money": _draw_cash, "food": _food_start, "treasury_after": int(_ls["treasury_cash"])}


# ==================================================================
# 支柱 D：英雄分队（appointed_leader_uid）显式补给与失联护栏（08 第三节）
# ==================================================================

static func assign_hero_squad_supply(
	_state: Dictionary, _team_uid: String, _food_points: float, _purchase_budget_cap: int,
	_out_of_contact_mode: String = "return"
) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _cap: int = maxi(_purchase_budget_cap, 0)
	var _mode: String = _out_of_contact_mode if (_out_of_contact_mode in ["return", "local_buy", "hold"]) else "return"
	_p1b["hero_squads"][_team_uid] = {
		"team_uid": _team_uid,
		"food_points": maxf(_food_points, 0.0),
		"purchase_budget_cap": _cap,
		"budget_remaining": _cap,
		"out_of_contact_mode": _mode,
		"in_contact": true,
		"remote_bag_drains": 0,
	}
	return _p1b["hero_squads"][_team_uid]


static func evaluate_hero_squad_out_of_contact(_state: Dictionary, _team_uid: String, _local_bread_price: int = 100, _local_has_bread: bool = true) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	# 旧档无记录的英雄分队保留原规则，绝不因缺字段散队或隔空扣主队背包！
	if not _p1b["hero_squads"].has(_team_uid):
		return {"action": "keep_legacy_rules", "disband": false, "touched_player_bag": false}
	var _hs: Dictionary = _p1b["hero_squads"][_team_uid]
	_hs["in_contact"] = false
	var _mode: String = str(_hs.get("out_of_contact_mode", "return"))
	if _mode == "local_buy":
		var _rem: int = int(_hs.get("budget_remaining", 0))
		if _local_has_bread and _rem >= _local_bread_price:
			_hs["budget_remaining"] = _rem - _local_bread_price
			_hs["food_points"] = float(_hs.get("food_points", 0.0)) + P1A.FOOD_POINTS_PER_BREAD
			return {"action": "bought_local_food", "spent": _local_bread_price, "budget_remaining": _hs["budget_remaining"], "touched_player_bag": false, "disband": false}
		return {"action": "wait_or_return_no_budget_or_food", "spent": 0, "touched_player_bag": false, "disband": false}
	if _mode == "hold":
		return {"action": "hold_for_orders", "touched_player_bag": false, "disband": false}
	return {"action": "return_to_player", "touched_player_bag": false, "disband": false}


# ------------------------------------------------------------------ 1C 真实游戏入口（领主通用化 + 预留/实招补兵 + 英雄分队真扣/就地采购/召回退回 + 全角色豁免表）

static func resolve_market_node_for_location(_loc_code: String) -> String:
	if _loc_code == "":
		return ""
	if C.NODE_PRIMARY_ACTOR.has(_loc_code):
		return _loc_code
	if C.LOCATION_TO_NODE.has(_loc_code):
		return str(C.LOCATION_TO_NODE[_loc_code])
	return ""


static func is_eligible_1c_lord(_lord_uid: String) -> bool:
	return _lord_uid.begins_with("lord_hero_")


static func _resolve_lord_home_city(_lord_uid: String, _override_city: String = "") -> String:
	if _override_city != "" and C.NODE_PRIMARY_ACTOR.has(_override_city):
		return _override_city
	if _lord_uid == PILOT_LORD_UID:
		return PILOT_LORD_HOME_CITY
	# 尝试从实时领地归属解析该领主所属城市（城堡/村庄自动映射到母城节点）
	if WSLocationData.city_data is Dictionary:
		for _cc: String in WSLocationData.city_data.keys():
			var _cd = WSLocationData.city_data[_cc]
			if _cd is Dictionary and str(_cd.get("owner_uid", "")) == _lord_uid:
				var _mc: String = resolve_market_node_for_location(_cc)
				if _mc != "":
					return _mc
	# 兜底按领主编号稳定映射到 8 大主城之一（保证 16 名标准领主全部可接入且无重复硬编码）
	if _lord_uid.begins_with("lord_hero_"):
		var _num: int = int(_lord_uid.trim_prefix("lord_hero_"))
		if _num >= 1:
			return str(C.CITY_LOCATIONS[(_num - 1) % C.CITY_LOCATIONS.size()])
	return ""


static func ensure_lord_supply_entry(_state: Dictionary, _lord_uid: String, _home_city_override: String = "") -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not is_eligible_1c_lord(_lord_uid):
		return {}
	if _p1b["lord_supply"].has(_lord_uid):
		return _p1b["lord_supply"][_lord_uid]
	var _home_city: String = _resolve_lord_home_city(_lord_uid, _home_city_override)
	if _home_city == "" or not C.NODE_PRIMARY_ACTOR.has(_home_city):
		return {}
	# 严禁凭空印钱：首次懒初始化从归属主城真实划拨启动军费（零净增发！）
	var _hh_id: String = str(C.NODE_PRIMARY_ACTOR[_home_city])
	var _seed_cash: int = 0
	if _state.get("actors", {}).has(_hh_id):
		var _hh: Dictionary = _state["actors"][_hh_id]
		_seed_cash = mini(260, P1A.get_actor_spendable_cash(_hh) / 5)
		_hh["cash"] = int(_hh["cash"]) - _seed_cash
	var _entry: Dictionary = {
		"home_city": _home_city,
		"treasury_cash": _seed_cash,
		"field_cash_escrow": 0,
		"reserved_recruit_cash": 0,
		"granary_bread_units": 0,
		"granary_food_points": 0.0,
		"in_field_food_units": 0,
		"total_recruited": 0,
		"deferred_recruits": 0,
		"revive_count": 0,
	}
	_p1b["lord_supply"][_lord_uid] = _entry
	return _entry


static func set_lord_home_city(_state: Dictionary, _lord_uid: String, _new_city: String) -> Dictionary:
	var _ls: Dictionary = ensure_lord_supply_entry(_state, _lord_uid)
	if _ls.is_empty():
		return {"ok": false}
	_ls["home_city"] = _new_city
	return {"ok": true, "home_city": _new_city}


# 1C-2：补兵拆分为「预留 → 按实际招到人数扣款/扣粮 → 退还多预留余额」
static func reserve_lord_replenish_budget(
	_state: Dictionary, _lord_uid: String, _team_json: Dictionary, _want_add: int, _opts: Dictionary = {}
) -> Dictionary:
	ensure_lord_supply_entry(_state, _lord_uid)
	var _cur_nop: int = P1A._count_living_nop_from_json(_team_json)
	if _cur_nop < 0:
		_cur_nop = int(_opts.get("current_nop", 0))
	var _cur_food: float = float(_team_json.get("food_stock_value", 0.0))
	var _eval: Dictionary = evaluate_lord_recruitment_and_supply(_state, _lord_uid, _cur_nop, _cur_food, _want_add, _opts)
	if bool(_eval.get("bypassed", false)):
		return _eval
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _ls: Dictionary = _p1b["lord_supply"][_lord_uid]
	if _ls.has("pending_recruit_id"):
		return {"bypassed": false, "approved_add": 0, "reason": "pending_recruitment"}
	var _approved: int = int(_eval["approved_add"])
	if _approved <= 0:
		_ls["deferred_recruits"] = int(_ls.get("deferred_recruits", 0)) + maxi(_want_add, 0)
		_eval["reserved_cash"] = 0
		_eval["reserved_food"] = 0.0
		return _eval
	var _cost: int = mini(int(_eval["recruit_cash_cost"]), maxi(int(_ls.get("treasury_cash", 0)), 0))
	_ls["treasury_cash"] = int(_ls["treasury_cash"]) - _cost
	_ls["reserved_recruit_cash"] = int(_ls.get("reserved_recruit_cash", 0)) + _cost
	_ls["pending_recruit_id"] = _next_id(_state, "recruit")
	_eval["reservation_id"] = _ls["pending_recruit_id"]
	_eval["reserved_cash"] = _cost
	_eval["reserved_food"] = float(_eval["food_draw_from_granary"])
	_eval["current_nop_before"] = _cur_nop
	_eval["current_food_before"] = _cur_food
	return _eval


static func finalize_lord_replenish_actual(
	_state: Dictionary, _lord_uid: String, _team_json: Dictionary, _resv: Dictionary, _actual_added: int
) -> Dictionary:
	if bool(_resv.get("bypassed", false)):
		return {"ok": true, "bypassed": true}
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not _p1b["lord_supply"].has(_lord_uid):
		return {"ok": false}
	var _ls: Dictionary = _p1b["lord_supply"][_lord_uid]
	# 只结算该领主尚未核销的这一笔，拒绝重放和跨领主错单。
	if not _ls.has("pending_recruit_id") or _ls.pending_recruit_id != _resv.get("reservation_id", "") or _resv.get("lord_uid", "") != _lord_uid:
		return {"ok": false, "reason": "inactive_reservation"}
	if int(_resv.get("reserved_cash", -1)) != int(_ls.get("reserved_recruit_cash", 0)):
		return {"ok": false, "reason": "reservation_amount_mismatch"}
	_ls.erase("pending_recruit_id")
	var _approved: int = maxi(int(_resv.get("approved_add", 0)), 0)
	var _actual: int = clampi(_actual_added, 0, _approved)
	var _res_cash: int = maxi(int(_resv.get("reserved_cash", 0)), 0)
	var _unit_cost: int = _res_cash / maxi(_approved, 1)
	var _actual_cost: int = mini(_actual * _unit_cost, _res_cash)
	var _refund_cash: int = maxi(_res_cash - _actual_cost, 0)
	_ls["reserved_recruit_cash"] = maxi(int(_ls.get("reserved_recruit_cash", 0)) - _res_cash, 0)
	if _refund_cash > 0:
		_ls["treasury_cash"] = int(_ls["treasury_cash"]) + _refund_cash
	var _pay_loc: String = str(_ls.get("home_city", ""))
	if _pay_loc == "":
		_pay_loc = resolve_market_node_for_location(str(_team_json.get("in_location_code", "")))
	var _hh_id: String = str(C.NODE_PRIMARY_ACTOR.get(_pay_loc, C.ACTOR_DELA_HH))
	if _actual_cost > 0 and _state["actors"].has(_hh_id):
		_state["actors"][_hh_id]["cash"] = int(_state["actors"][_hh_id]["cash"]) + _actual_cost
	elif _actual_cost > 0:
		_ls["treasury_cash"] = int(_ls["treasury_cash"]) + _actual_cost
	# 按实际招兵数从粮仓真实拨粮（不再多扣未招到人数的口粮）
	var _cur_nop: int = int(_resv.get("current_nop_before", 0))
	var _cur_food: float = float(_resv.get("current_food_before", float(_team_json.get("food_stock_value", 0.0))))
	var _total_days: int = maxi(int(_ls.get("patrol_days", LORD_PATROL_DAYS_DEFAULT)), 1) + maxi(int(_ls.get("reserve_days", LORD_RESERVE_DAYS_DEFAULT)), 1)
	var _need_food_actual: float = maxf(float(_cur_nop + _actual) * P1A.FOOD_PER_PERSON_PER_DAY * float(_total_days) - _cur_food, 0.0)
	if _actual > 0 and _need_food_actual > 0.001:
		var _gpts: float = float(_ls.get("granary_food_points", 0.0))
		if _gpts < _need_food_actual and int(_ls.get("granary_bread_units", 0)) > 0:
			var _need_u: int = int(ceil((_need_food_actual - _gpts) / P1A.FOOD_POINTS_PER_BREAD))
			var _take_u: int = mini(_need_u, int(_ls["granary_bread_units"]))
			_ls["granary_bread_units"] = int(_ls["granary_bread_units"]) - _take_u
			_ls["in_field_food_units"] = int(_ls.get("in_field_food_units", 0)) + _take_u
			_gpts += float(_take_u) * P1A.FOOD_POINTS_PER_BREAD
		var _actual_draw: float = minf(_gpts, _need_food_actual)
		_ls["granary_food_points"] = maxf(_gpts - _actual_draw, 0.0)
		_team_json["food_stock_value"] = _cur_food + _actual_draw
	_ls["total_recruited"] = int(_ls.get("total_recruited", 0)) + _actual
	return {
		"ok": true, "actual_added": _actual, "actual_cost": _actual_cost, "refund_cash": _refund_cash,
		"treasury_after": int(_ls["treasury_cash"]), "food_after": float(_team_json.get("food_stock_value", 0.0)),
	}


# 1C-1：英雄分队真实委派拨款拨粮（从玩家真钱包/真粮食扣除，不再凭空生成 money=100 / food=100）
static func provision_hero_squad_from_player(
	_state: Dictionary, _team_json: Dictionary, _player_json: Dictionary,
	_budget_cap: int = 150, _food_transfer: float = 30.0, _out_of_contact_mode: String = "local_buy"
) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	var _tuid: String = str(_team_json.get("uid", ""))
	if _tuid == "":
		return {"ok": false, "reason": "missing_team_uid"}
	# 换队长或读档重入时沿用本队的实拨余额、已购记录和随队粮。
	if _p1b["hero_squads"].has(_tuid):
		return {"ok": true, "idempotent_noop": true, "budget_allocated": 0, "food_allocated": 0.0,
			"entry": _p1b["hero_squads"][_tuid]}
	var _p_money: int = maxi(int(_player_json.get("money", 0)), 0)
	var _actual_budget: int = mini(maxi(_budget_cap, 0), _p_money)
	if _actual_budget > 0:
		_player_json["money"] = _p_money - _actual_budget
	var _actual_food: float = 0.0
	if _player_json.has("food_stock_value"):
		# 兼容仅以数值记粮的旧调用者。真实主队读档时已将旧余额转回背包。
		var _p_food: float = maxf(float(_player_json.food_stock_value), 0.0)
		_actual_food = minf(maxf(_food_transfer, 0.0), _p_food)
		_player_json.food_stock_value = _p_food - _actual_food
	else:
		_actual_food = FoodUtils.take_squad_rations(_player_json.get("goods", []), _team_json, _food_transfer)
	_team_json["money"] = 0
	_team_json["food_stock_value"] = _actual_food
	_team_json["ignore_food_consume"] = false
	_team_json["p1c_real_supply"] = true
	var _hs: Dictionary = assign_hero_squad_supply(_state, _tuid, _actual_food, _actual_budget, _out_of_contact_mode)
	_hs["bought_keys"] = {}
	_hs["local_purchases"] = 0
	_hs["refunded"] = false
	return {"ok": true, "budget_allocated": _actual_budget, "food_allocated": _actual_food, "entry": _hs}


# 1C-1：只读预判分队失联动作（绝不改任何余额、粮仓或卖家库存）
static func preview_hero_squad_out_of_contact(_state: Dictionary, _team_uid: String, _loc_code: String = "") -> Dictionary:
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty() or not _p1b.get("hero_squads", {}).has(_team_uid):
		return {"action": "keep_legacy_rules", "disband": false, "touched_player_bag": false}
	var _hs: Dictionary = _p1b["hero_squads"][_team_uid]
	var _mode: String = str(_hs.get("out_of_contact_mode", "return"))
	if _mode == "hold":
		return {"action": "hold_for_orders", "disband": false, "touched_player_bag": false}
	if _mode == "local_buy":
		var _mnode: String = resolve_market_node_for_location(_loc_code)
		if _mnode != "" and C.NODE_PRIMARY_ACTOR.has(_mnode):
			var _seller_id := str(C.NODE_PRIMARY_ACTOR[_mnode])
			var _price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _mnode, C.GOODS_BREAD)
			if EconomyStage2MarketUtils.get_sellable_stock(_state, _seller_id, C.GOODS_BREAD) >= 1 and int(_hs.get("budget_remaining", 0)) >= _price:
				return {"action": "can_buy_local_food", "unit_price": _price, "market_node": _mnode, "disband": false, "touched_player_bag": false}
		return {"action": "wait_or_return_no_budget_or_food", "disband": false, "touched_player_bag": false}
	return {"action": "return_to_player", "disband": false, "touched_player_bag": false}


# 1C-1：正式就地采购面包（仅在真实抵达有面包库存的城市/村庄时执行，带幂等键，真付卖家且全图守恒）
static func settle_hero_squad_local_food_purchase(
	_state: Dictionary, _team_uid: String, _loc_code: String, _team_json: Dictionary, _purchase_key: String = ""
) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not _p1b["hero_squads"].has(_team_uid):
		return {"ok": false, "action": "keep_legacy_rules", "touched_player_bag": false, "disband": false}
	var _hs: Dictionary = _p1b["hero_squads"][_team_uid]
	if str(_hs.get("out_of_contact_mode", "return")) != "local_buy":
		return {"ok": false, "action": "mode_not_local_buy", "touched_player_bag": false, "disband": false}
	var _bkeys: Dictionary = _hs.get("bought_keys", {})
	if _purchase_key != "" and _bkeys.has(_purchase_key):
		return {"ok": true, "idempotent_noop": true, "action": "already_bought", "budget_remaining": int(_hs["budget_remaining"]), "touched_player_bag": false}
	var _mnode: String = resolve_market_node_for_location(_loc_code)
	if _mnode == "" or not C.NODE_PRIMARY_ACTOR.has(_mnode):
		return {"ok": false, "action": "no_market_at_location", "touched_player_bag": false, "disband": false}
	var _seller_id: String = str(C.NODE_PRIMARY_ACTOR[_mnode])
	if not _state["actors"].has(_seller_id):
		return {"ok": false, "action": "missing_seller", "touched_player_bag": false, "disband": false}
	var _seller: Dictionary = _state["actors"][_seller_id]
	if EconomyStage2MarketUtils.get_sellable_stock(_state, _seller_id, C.GOODS_BREAD) < 1:
		return {"ok": false, "action": "wait_or_return_no_budget_or_food", "reason": "no_bread_stock", "touched_player_bag": false, "disband": false}
	var _price: int = EconomyMarketBgUtils.get_node_unit_price(_state, _mnode, C.GOODS_BREAD)
	var _rem: int = int(_hs.get("budget_remaining", 0))
	if _rem < _price:
		return {"ok": false, "action": "wait_or_return_no_budget_or_food", "reason": "insufficient_budget", "budget_remaining": _rem, "touched_player_bag": false, "disband": false}
	# 真实交割：扣分队预算 -> 付给真实卖家 -> 扣卖家面包 -1 -> 记入玩家侧净流入与消耗以保持 verify_invariants 100% 守恒
	_hs["budget_remaining"] = _rem - _price
	_seller["cash"] = int(_seller["cash"]) + _price
	_seller["stock"][C.GOODS_BREAD] = int(_seller["stock"][C.GOODS_BREAD]) - 1
	_state["player_net_cash_out"] = int(_state.get("player_net_cash_out", 0)) + _price
	_state["stats"]["consumed"][C.GOODS_BREAD] = int(_state["stats"]["consumed"].get(C.GOODS_BREAD, 0)) + 1
	_hs["food_points"] = float(_hs.get("food_points", 0.0)) + P1A.FOOD_POINTS_PER_BREAD
	_team_json["food_stock_value"] = float(_team_json.get("food_stock_value", 0.0)) + P1A.FOOD_POINTS_PER_BREAD
	_team_json["p1c_bread_units"] = int(_team_json.get("p1c_bread_units", 0)) + 1
	_hs["local_purchases"] = int(_hs.get("local_purchases", 0)) + 1
	if _purchase_key != "":
		_bkeys[_purchase_key] = true
		while _bkeys.size() > 4:
			_bkeys.erase(_bkeys.keys()[0])
		_hs["bought_keys"] = _bkeys
	return {
		"ok": true, "action": "bought_local_food", "seller": _seller_id, "spent": _price,
		"budget_remaining": int(_hs["budget_remaining"]), "food_after": float(_team_json["food_stock_value"]),
		"touched_player_bag": false, "disband": false,
	}


# 1C-1：召回/解散/战败时退回未用预算并清理记录（幂等；旧档无记录返回 legacy 不散队）
static func settle_hero_squad_recall_or_disband(
	_state: Dictionary, _team_uid: String, _player_json: Dictionary, _reason: String = "recall"
) -> Dictionary:
	var _p1b: Dictionary = ensure_1b_state(_state)
	if not _p1b["hero_squads"].has(_team_uid):
		return {"ok": true, "legacy": true, "refunded": 0}
	var _hs: Dictionary = _p1b["hero_squads"][_team_uid]
	var _refund: int = maxi(int(_hs.get("budget_remaining", 0)), 0)
	if _refund > 0 and not _player_json.is_empty():
		_player_json["money"] = int(_player_json.get("money", 0)) + _refund
	_hs["budget_remaining"] = 0
	_hs["refunded"] = true
	_p1b["hero_squads"].erase(_team_uid)
	return {"ok": true, "legacy": false, "refunded": _refund, "reason": _reason}


# 1C-3：全游戏消费型 NPC 角色供养与豁免清单（覆盖全部 MWTeamConstants.TEAM_ROLE_ENUM + 修女 + 英雄分队）
static func get_npc_role_supply_policy() -> Array:
	return [
		{"role": "VILLAGER", "sub_type": "trade_villager", "mode": "1A/1B_real_supply", "source": "村主钱包与村仓面包（本人自运 driver_wage=0，雇车夫按约付工钱）"},
		{"role": "VILLAGER", "sub_type": "appointed_hero_squad", "mode": "1C_real_supply", "source": "委派时从玩家真钱包/真粮划拨；失联按配置就地真买或返主队，绝不隔空扣主队背包"},
		{"role": "VILLAGER", "sub_type": "minor_hero_0012_nun", "mode": "exempt_stage1", "source": "剧情巡游修女（不进城不交易不征兵，阶段1豁免）"},
		{"role": "MERCHANT_CONVOY", "sub_type": "caravan", "mode": "1B_real_supply", "source": "商号独立本金/车夫工钱/城仓行粮三约束，支持自营与代运分离"},
		{"role": "LORD", "sub_type": "lord_hero_0001_0016", "mode": "1C_real_supply", "source": "领主领地军费/粮仓双约束，实城买粮、预留-实招补兵、复出真扣金库"},
		{"role": "ROBBER", "sub_type": "bandit_raider", "mode": "exempt_stage1", "source": "野外流寇靠劫掠与刷野机制维生，不进入城镇和平市场采购（阶段1豁免）"},
		{"role": "RONIN", "sub_type": "wandering_ronin", "mode": "exempt_stage1", "source": "浪人游兵无固定领地与城镇市场账户（阶段1豁免，留待后续阶段）"},
		{"role": "IMPERIAL_UNION", "sub_type": "imperial_force", "mode": "exempt_stage1", "source": "帝国联军剧情战役编制（不走常规城镇民用供养，阶段1豁免）"},
	]


# ==================================================================
# 守恒汇总（与 EconomyMarketBgUtils.verify_invariants 无缝衔接）
# ==================================================================

static func get_1b_extra_cash(_state: Dictionary) -> int:
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty():
		return 0
	var _sum: int = int(_p1b.get("stats_lost_cash", 0))
	for _tid: String in _p1b.get("caravan_trips", {}).keys():
		var _t = _p1b["caravan_trips"][_tid]
		if _t is Dictionary:
			_sum += int(_t.get("escrow_proceeds", 0))
	for _vc: String in _p1b.get("subvillages", {}).keys():
		var _sv: Dictionary = _p1b["subvillages"][_vc]
		_sum += int(_sv.get("driver_hh", {}).get("cash", 0))
		if bool(_sv.get("separate_owner", false)):
			_sum += int(_sv.get("owner_wallet", {}).get("cash", 0))
		for _did: String in _sv.get("active_delegations", {}).keys():
			_sum += int(_sv["active_delegations"][_did].get("escrow_proceeds", 0))
	for _luid: String in _p1b.get("lord_supply", {}).keys():
		var _ls_c: Dictionary = _p1b["lord_supply"][_luid]
		_sum += int(_ls_c.get("treasury_cash", 0)) + int(_ls_c.get("field_cash_escrow", 0)) + int(_ls_c.get("reserved_recruit_cash", 0))
	return _sum


static func get_1b_extra_goods(_state: Dictionary) -> Dictionary:
	var _sum: Dictionary = _zero_stock()
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty():
		return _sum
	var _lost: Dictionary = _p1b.get("stats_lost", {})
	for _uid: String in C.CORE_GOODS:
		_sum[_uid] = int(_sum[_uid]) + int(_lost.get(_uid, 0))
	for _tid: String in _p1b.get("caravan_trips", {}).keys():
		var _t: Dictionary = _p1b["caravan_trips"][_tid]
		var _ag: Dictionary = _t.get("audit_goods", {})
		for _u2: String in C.CORE_GOODS:
			_sum[_u2] = int(_sum[_u2]) + int(_ag.get(_u2, 0))
		if not bool(_t.get("home_settled", false)) and not bool(_t.get("travel_food_pre", false)):
			_sum[C.GOODS_BREAD] = int(_sum[C.GOODS_BREAD]) + maxi(int(_t.get("travel_food_units", 0)), 0)
	for _vc: String in _p1b.get("subvillages", {}).keys():
		var _sv: Dictionary = _p1b["subvillages"][_vc]
		var _dst: Dictionary = _sv.get("driver_hh", {}).get("stock", {})
		for _u3: String in C.CORE_GOODS:
			_sum[_u3] = int(_sum[_u3]) + int(_dst.get(_u3, 0))
		if bool(_sv.get("separate_owner", false)):
			var _ost: Dictionary = _sv.get("owner_wallet", {}).get("stock", {})
			for _u4: String in C.CORE_GOODS:
				_sum[_u4] = int(_sum[_u4]) + int(_ost.get(_u4, 0))
		for _did: String in _sv.get("active_delegations", {}).keys():
			var _d: Dictionary = _sv["active_delegations"][_did]
			var _held: Dictionary = _d.get("audit_goods", {})
			for _uid in _held:
				_sum[_uid] = int(_sum.get(_uid, 0)) + int(_held[_uid])
			if not bool(_d.get("home_settled", false)) and not bool(_d.get("travel_food_pre", false)):
				_sum[C.GOODS_BREAD] = int(_sum[C.GOODS_BREAD]) + maxi(int(_d.get("travel_food_units", 0)), 0)
	for _luid: String in _p1b.get("lord_supply", {}).keys():
		var _ls: Dictionary = _p1b["lord_supply"][_luid]
		_sum[C.GOODS_BREAD] = int(_sum[C.GOODS_BREAD]) + maxi(int(_ls.get("granary_bread_units", 0)), 0) + maxi(int(_ls.get("in_field_food_units", 0)), 0)
	return _sum


static func check_1b_negatives(_state: Dictionary) -> Array:
	var _neg: Array = []
	var _p1b: Dictionary = get_1b_readonly(_state)
	if _p1b.is_empty():
		return _neg
	for _luid: String in _p1b.get("lord_supply", {}).keys():
		var _ls: Dictionary = _p1b["lord_supply"][_luid]
		if int(_ls.get("treasury_cash", 0)) < 0:
			_neg.append("lord_supply.%s.treasury_cash" % _luid)
		if int(_ls.get("granary_bread_units", 0)) < 0:
			_neg.append("lord_supply.%s.granary_bread_units" % _luid)
	for _vc: String in _p1b.get("subvillages", {}).keys():
		var _sv: Dictionary = _p1b["subvillages"][_vc]
		if int(_sv.get("driver_hh", {}).get("cash", 0)) < 0:
			_neg.append("subvillage.%s.driver.cash" % _vc)
		if bool(_sv.get("separate_owner", false)) and int(_sv.get("owner_wallet", {}).get("cash", 0)) < 0:
			_neg.append("subvillage.%s.owner.cash" % _vc)
	return _neg


# ------------------------------------------------------------------ 内部工具

static func _has_active_caravan_trip(_p1b: Dictionary, _carrier_id: String) -> bool:
	for _tid: String in _p1b.get("caravan_trips", {}).keys():
		var _t: Dictionary = _p1b["caravan_trips"][_tid]
		if str(_t.get("carrier_id", "")) == _carrier_id and str(_t.get("status", "")) in ["outbound", "returning", "pending_audit"]:
			return true
	return false


static func _update_1b_transit_after_dest(_state: Dictionary, _trip_id: String, _uid: String, _unsold: int, _dest: String, _origin: String, _today: int) -> void:
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_1b_transit_item(_tr) and str(_tr.get("trip_id", "")) == _trip_id and str(_tr.get("goods_uid", "")) == _uid:
			if _unsold <= 0:
				_transit.remove_at(_i)
			else:
				_tr["qty"] = _unsold
				_tr["direction"] = "return"
				_tr["from"] = _dest
				_tr["to"] = _origin
				_tr["depart_day"] = _today
				_tr["arrive_day"] = _today + 2


static func _release_audit_goods(_trip: Dictionary, _stock: Dictionary) -> void:
	var _held: Dictionary = _trip.get("audit_goods", {})
	for _uid in _held:
		var _qty := maxi(int(_held[_uid]), 0)
		if _qty > 0:
			_stock[_uid] = int(_stock.get(_uid, 0)) + _qty
			_held[_uid] = 0


static func _drain_1b_transit_to(_state: Dictionary, _trip_id: String, _target_actor: Dictionary) -> void:
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_1b_transit_item(_tr) and str(_tr.get("trip_id", "")) == _trip_id:
			var _u: String = str(_tr.get("goods_uid", ""))
			var _q: int = maxi(int(_tr.get("qty", 0)), 0)
			if _q > 0:
				_target_actor["stock"][_u] = int(_target_actor["stock"].get(_u, 0)) + _q
			_transit.remove_at(_i)


static func _drain_1b_transit_to_loss(_state: Dictionary, _p1b: Dictionary, _trip_id: String) -> void:
	var _transit: Array = _state["in_transit"]
	for _i in range(_transit.size() - 1, -1, -1):
		var _tr = _transit[_i]
		if _tr is Dictionary and is_1b_transit_item(_tr) and str(_tr.get("trip_id", "")) == _trip_id:
			var _u: String = str(_tr.get("goods_uid", ""))
			var _q: int = maxi(int(_tr.get("qty", 0)), 0)
			if _q > 0:
				_p1b["stats_lost"][_u] = int(_p1b["stats_lost"].get(_u, 0)) + _q
			_transit.remove_at(_i)


static func _close_caravan_loss(_p1b: Dictionary, _carrier: Dictionary, _trip: Dictionary, _today: int, _status: String) -> void:
	var _wres: int = maxi(int(_trip.get("crew_wage_reserved", 0)), 0)
	if _wres > 0:
		P1A._release_wage_reservation(_carrier, _wres)
		_trip["crew_wage_reserved"] = 0
	if not bool(_trip.get("travel_food_pre", false)):
		var _fu: int = maxi(int(_trip.get("travel_food_units", 0)), 0)
		if _fu > 0:
			_p1b["stats_lost"][C.GOODS_BREAD] = int(_p1b["stats_lost"].get(C.GOODS_BREAD, 0)) + _fu
			_trip["travel_food_units"] = 0
	var _dep_nop: int = int(_trip.get("depart_nop", 0))
	_p1b["pop_stats"]["caravan_out"] = maxi(int(_p1b["pop_stats"].get("caravan_out", 0)) - _dep_nop, 0)
	_p1b["pop_stats"]["caravan_casualties"] = int(_p1b["pop_stats"].get("caravan_casualties", 0)) + _dep_nop
	_trip["status"] = _status
	_trip["return_day"] = _today
	_trip["home_settled"] = true
	_archive_caravan_trip(_p1b, _trip)


static func _archive_caravan_trip(_p1b: Dictionary, _trip: Dictionary) -> void:
	var _hist: Array = _p1b.get("caravan_history", [])
	_hist.append({
		"id": str(_trip["id"]),
		"carrier_id": str(_trip["carrier_id"]),
		"route_key": str(_trip["route_key"]),
		"status": str(_trip["status"]),
		"sold_qty": int(_trip["sold_qty"]),
		"unsold_qty": int(_trip["unsold_qty"]),
		"realized_profit": int(_trip["realized_profit"]),
		"return_day": int(_trip["return_day"]),
	})
	while _hist.size() > MAX_HISTORY_1B:
		_hist.pop_front()
	_p1b["caravan_history"] = _hist
	_p1b["caravan_trips"].erase(str(_trip["id"]))


static func _available_village_stock(_state: Dictionary, _owner: Dictionary, _source_id: String, _uid: String) -> int:
	if _source_id == "":
		return maxi(int(_owner["stock"].get(_uid, 0)), 0)
	return EconomyStage2MarketUtils.get_sellable_stock(_state, _source_id, _uid)


static func _get_subvillage_owner_wallet(_state: Dictionary, _sv: Dictionary, _cfg: Dictionary) -> Dictionary:
	if bool(_sv.get("separate_owner", false)):
		return _sv["owner_wallet"]
	return _state["actors"][str(_cfg["source_actor"])]


static func _extract_team_json(_team_node_or_json) -> Dictionary:
	if _team_node_or_json is Dictionary:
		return _team_node_or_json
	if _team_node_or_json is MWTeam:
		return _team_node_or_json.json
	return {}


static func _extract_surviving_nop(_team_node_or_json, _fallback_nop: int, _opts: Dictionary) -> int:
	if _opts.has("surviving_nop"):
		return clampi(int(_opts["surviving_nop"]), 0, _fallback_nop)
	if _team_node_or_json is MWTeam and _team_node_or_json.team_info != null:
		return clampi(int(_team_node_or_json.team_info.total), 0, _fallback_nop)
	var _tj: Dictionary = _extract_team_json(_team_node_or_json)
	var _c: int = P1A._count_living_nop_from_json(_tj)
	return clampi(_c if _c >= 0 else _fallback_nop, 0, _fallback_nop)


static func _get_active_state() -> Dictionary:
	if not EconomyMarketBgUtils.has_active_state():
		return {}
	return WSData.economy_data[C.DATA_KEY]


static func _next_id(_state: Dictionary, _prefix: String) -> String:
	var _seq: int = int(_state.get("next_seq", 1))
	_state["next_seq"] = _seq + 1
	return "%s_%d" % [_prefix, _seq]


static func _zero_stock() -> Dictionary:
	return {
		C.GOODS_BREAD: 0,
		C.GOODS_LINEN: 0,
		C.GOODS_WAX: 0,
		C.GOODS_TIMBER: 0,
		C.GOODS_SALT: 0,
	}


# 1D-2：全量注册表覆盖审计（8城 / 39村 / 8堡 / 4特殊地点 / 16标准领主 + 2mod领主）
static func get_stage1_registry_coverage_report() -> Dictionary:
	var _cities: Array = []
	for _i in range(1, 9):
		_cities.append("MWCity%04d" % _i)
	var _villages: Array = []
	var _v_1a: int = 0
	var _v_1b_pilot: int = 0
	var _v_1d_generic: int = 0
	for _i in range(1, 40):
		var _vc: String = "MWVillage%04d" % _i
		_villages.append(_vc)
		if _vc == C.LOC_LIGHT_VILLAGE:
			_v_1a += 1
		elif SUBVILLAGE_CONFIG.has(_vc):
			_v_1b_pilot += 1
		elif not resolve_subvillage_config(_vc).is_empty():
			_v_1d_generic += 1
	var _castles_mapped: int = 0
	for _i in range(1, 9):
		if C.LOCATION_TO_NODE.has("MWCastle%04d" % _i):
			_castles_mapped += 1
	var _lords_covered: int = 0
	for _i in range(1, 17):
		if is_eligible_1c_lord("lord_hero_%04d" % _i):
			_lords_covered += 1
	return {
		"cities": {"covered": _cities.size(), "eligible": 8, "total": 8, "hub_caravan_cities": HUB_CITY_TO_CARRIER.size()},
		"villages": {
			"covered": _v_1a + _v_1b_pilot + _v_1d_generic, "eligible": 39, "total": 39,
			"pilot_1a": _v_1a, "pilot_1b": _v_1b_pilot, "generic_1d": _v_1d_generic,
		},
		"castles": {"market_mapped": _castles_mapped, "civilian_dispatch_eligible": 0, "total": 8, "non_applicable_reason": "军事要塞无民用商队发车，仅映射至母城节点供领主/分队军需采购"},
		"special_locations": {"covered": 0, "eligible": 0, "total": 4, "non_applicable_reason": "MWSpecialLocation0001~0004 为剧情/竞技场/营地特殊点位，无民用集市库存"},
		"lords": {"covered": _lords_covered, "eligible": 16, "total": 18, "non_applicable_reason": "mod_lord_hero_0001~0002 为剧情Mod领主，第一阶段豁免"},
	}
