# 经营支柱 · 深度润色：水晶之河事实驱动剧情与现场对话引擎
#
# 严格遵循《07-水晶之河剧情与后台判定》与《00B》跨阶段收口要求：
#   1. 四层判定缺一不可：
#      - 事情：必须引用已真实发生的事实记录（fact_id），读对话绝不付款、不扣货、不二次结算；
#      - 说话人：亲历/持收据/此刻在场才能讲现况，外地只讲有日期旧闻，讲不清来源就说不知道；
#      - 眼前能做：只有货真在、钱真够、有权交割才给操作按钮，绝不凭空生成交货收钱；
#      - 下一次：同一 (fact_id, 听众, 消息类型) 只主动提一次；离开多日只讲今天仍影响决定的那一件；
#               老存档无历史就从下一次真实事件开始，绝不补写未发生过的恩怨。
#   2. 覆盖全部八段「水晶之河」剧情 + 第五阶段第二个集日现场反馈：
#      - 一《光村的织机为什么不响了》：修机卡住(wear>=82) / 压库停织(stock>=14) / 售出腾空待明早 / 复工新布 / 再次压库 / 别人解围
#      - 二《还要给你留货吗》：区分仅认识 vs 真实成交，给「留客 / 让人自立」真决定
#      - 三《钱袋里只有六十》：路遇私债 60 与商号垫资 120 严格分账，免 60 不抹 120，抵运费到货才冲账
#      - 四《谁的名字写在收条上》：玩家+蓝旗分交开两张收条，独交齐不给阿岚假分成，真完工才说「左边那块是你送的」
#      - 五《灯会最后一张桌子》：6 支现烛（大户整批 vs 三户街坊）+ 晚来小姑娘旧灯修芯 + 剩烛真送达克里斯塔拉酒馆才触发埃拉拉/伊莎贝拉现场台词
#      - 六《街对面的新招牌》：与徒弟共事后独立开铺，4+2 分交 / 只卖木料 / 不合作（不结死仇），同木匠不同时两家开工
#      - 七《赫尔加没有敲下去的那一锤》：须赫尔加本人在队 + 工程确有可查旧门包铁料才触发，仅携工程锤时用锤；绝不凭空找到父亲
#      - 八《最后一班车，到底跟谁走》：实车+附近空闲护队+双雇主争雇才触发；商路自转后平淡收尾
#   3. 零热膨胀存储：懒初始化嵌套于 market_bg["nodes"]["MWCity0003"]["story"]（0 顶层增键，零影响 EconLongRunTest < 100）。
class_name EconomyCrystalRiverStoryUtils
extends RefCounted

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const Stage4Utils = preload("res://gd/util/EconomyStage4MercenaryUtils.gd")
const Stage5Utils = preload("res://gd/util/EconomyStage5IndustryProjectsUtils.gd")
const Stage6Utils = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")

const STORY_KEY: String = "story"
const LANTERN_CANDLE_UID := "commodity_0015"
const MAX_FACTS: int = 24
const MAX_TOLD: int = 40

# 复用游戏自带像素角色与货品图标（零 AI 糊图，统一像素画风）
const SPEAKER_ICON: Dictionary = {
	"weaver": "res://resource/icon/economy/shop_v2/cust_farmer_idle.png",
	"alan": "res://resource/icon/economy/trade2/caravan_lv2_cart.png",
	"depot_master": "res://resource/icon/buildIcon/build_warehouse_small_icon.png",
	"elara": "res://resource/icon/economy/shop_v2/cust_apothecary_idle.png",
	"apprentice": "res://resource/icon/build_icon_20.png",
	"helga": "res://resource/icon/economy/unit_guard.png",
	"captain": "res://resource/icon/economy/shop_v2/cust_captain_idle.png",
	"stall_keeper": "res://resource/icon/economy/shop_v2/cust_exotic_idle.png",
	"council": "res://resource/icon/buildIcon/mod_mint_icon.png",
}

const GOODS_ICON_PATH: Dictionary = {
	"food_0001": "res://resource/bs/soldierPart/food/cover/food_0001.png",
	"commodity_0004": "res://resource/bs/soldierPart/commodity/cover/commodity_0004.png",
	"commodity_0007": "res://resource/bs/soldierPart/commodity/cover/commodity_0007.png",
	"commodity_0008": "res://resource/bs/soldierPart/commodity/cover/commodity_0008.png",
	"commodity_0013": "res://resource/bs/soldierPart/commodity/cover/commodity_0013.png",
}

const NIECE_HERO_UID: String = "wild_hero_0004"    # 伊莎贝拉
const HELGA_HERO_UID: String = "wild_hero_0007"    # 赫尔加
const HELGA_HAMMER_UID: String = "th_blunt_0004"   # 赫尔加的工程锤


# ==================================================================
# 0. 状态懒初始化、事实记录与「只主动说一次」门禁
# ==================================================================

static func _get_host_node(_state: Dictionary) -> Dictionary:
	var _nodes = _state.get("nodes")
	if not (_nodes is Dictionary):
		return {}
	if _nodes.has(C.LOC_DELA) and _nodes[C.LOC_DELA] is Dictionary:
		return _nodes[C.LOC_DELA]
	return {}


static func get_story_readonly(_state: Dictionary) -> Dictionary:
	var _host: Dictionary = _get_host_node(_state)
	var _st = _host.get(STORY_KEY)
	return _st if _st is Dictionary else {}


static func ensure_story_state(_state: Dictionary) -> Dictionary:
	var _host: Dictionary = _get_host_node(_state)
	if _host.is_empty():
		return {}
	var _st = _host.get(STORY_KEY)
	if not (_st is Dictionary):
		_st = {
			"v": 1,
			"enabled": true,
			"next_seq": 1,
			"facts": [],               # 真实发生过的事件账（不猜不造）
			"told_keys": [],           # "fact_id|audience|kind" 只主动提一次
			"loom": {                  # 故事一：光村织机真实轨迹
				"ever_stopped_overstock": false,
				"last_stop_day": -1,
				"last_stop_reason": "",
				"player_bought_day": -1,
				"player_bought_qty": 0,
				"other_bought_day": -1,
				"resumed_produced_day": -1,
				"resumed_produced_qty": 0,
				"re_stopped_after_player": false,
				"player_visited_while_stopped": false,
			},
			"intro": {},               # 故事二：牵线记录
			"debts": {},               # 故事三：60 路遇私债 vs 120 商号垫资分账
			"depot_receipts": {},      # 故事四：大车场收条与真实修车状态
			"lantern": {},             # 故事五：灯会六支蜡烛与克里斯塔拉酒馆剩烛送达记录
			"apprentice": {},          # 故事六：共事徒弟独立招牌状态
			"helga_gate": {},          # 故事七：旧门包铁木料与赫尔加决定
			"last_wagon": {},          # 故事八：最后一班车护运争雇与平淡收尾
		}
		_host[STORY_KEY] = _st
	_repair_story_fields(_st)
	return _st


static func _repair_story_fields(_st: Dictionary) -> void:
	if not _st.has("enabled"):
		_st["enabled"] = true
	if not _st.has("next_seq"):
		_st["next_seq"] = 1
	for _k: String in ["facts", "told_keys"]:
		if not (_st.get(_k) is Array):
			_st[_k] = []
	for _dk: String in ["loom", "intro", "debts", "depot_receipts", "lantern", "apprentice", "helga_gate", "last_wagon"]:
		if not (_st.get(_dk) is Dictionary):
			_st[_dk] = {}


static func is_enabled(_state: Dictionary) -> bool:
	var _st: Dictionary = get_story_readonly(_state)
	if _st.is_empty():
		return true
	return bool(_st.get("enabled", true))


static func set_enabled(_state: Dictionary, _enabled: bool) -> void:
	var _st: Dictionary = ensure_story_state(_state)
	if not _st.is_empty():
		_st["enabled"] = _enabled


static func record_fact(_state: Dictionary, _fact: Dictionary) -> String:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty():
		return ""
	var _seq: int = int(_st.get("next_seq", 1))
	_st["next_seq"] = _seq + 1
	var _fid: String = str(_fact.get("fact_id", "fact_%d" % _seq))
	var _entry: Dictionary = _fact.duplicate(true)
	_entry["fact_id"] = _fid
	if not _entry.has("day"):
		_entry["day"] = int(_state.get("last_sim_day", int(WSData.get_system_counter())))
	var _facts: Array = _st["facts"]
	_facts.append(_entry)
	while _facts.size() > MAX_FACTS:
		_facts.pop_front()
	return _fid


static func was_told(_state: Dictionary, _fact_id: String, _audience: String, _kind: String) -> bool:
	var _st: Dictionary = get_story_readonly(_state)
	if _st.is_empty():
		return false
	var _key: String = "%s|%s|%s" % [_fact_id, _audience, _kind]
	return (_st.get("told_keys", []) as Array).has(_key)


static func mark_told(_state: Dictionary, _fact_id: String, _audience: String, _kind: String) -> bool:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty() or _fact_id.is_empty():
		return false
	var _key: String = "%s|%s|%s" % [_fact_id, _audience, _kind]
	var _told: Array = _st["told_keys"]
	if _told.has(_key):
		return false
	_told.append(_key)
	while _told.size() > MAX_TOLD:
		_told.pop_front()
	return true


static func compact_story_state(_state: Dictionary, _today: int = -1) -> void:
	var _st: Dictionary = get_story_readonly(_state)
	if _st.is_empty():
		return
	var _facts: Array = _st.get("facts", [])
	# 织机状态只引用最近一次停工和复工。保留每个原因的最新记录，给其他剧情留位置。
	var seen := {}
	for i in range(_facts.size() - 1, -1, -1):
		var fact: Dictionary = _facts[i]
		var kind := str(fact.get("kind", ""))
		if kind in ["loom_stop", "loom_resumed"] and fact.get("place") == C.LOC_LIGHT_VILLAGE:
			var key := kind + str(fact.get("reason", ""))
			if seen.has(key):
				_facts.remove_at(i)
			seen[key] = true
	while _facts.size() > MAX_FACTS:
		_facts.pop_front()
	var _told: Array = _st.get("told_keys", [])
	while _told.size() > MAX_TOLD:
		_told.pop_front()


static func get_goods_icon(_goods_uid: String) -> Texture2D:
	var _p: String = str(GOODS_ICON_PATH.get(_goods_uid, ""))
	if not _p.is_empty() and ResourceLoader.exists(_p):
		return load(_p) as Texture2D
	return null


static func get_speaker_icon(_role: String) -> Texture2D:
	var _p: String = str(SPEAKER_ICON.get(_role, ""))
	if _p.is_empty() or not ResourceLoader.exists(_p):
		return null
	var _tex: Texture2D = load(_p) as Texture2D
	if _tex == null:
		return null
	# shop_v2/cust_*_idle.png 为 4 帧横排精灵表 (192x64)，裁出首帧 (48x64) 保持单人高清像素形象
	if _p.contains("shop_v2/cust_") and _tex.get_width() >= 192 and _tex.get_height() == 64:
		var _atlas: AtlasTexture = AtlasTexture.new()
		_atlas.atlas = _tex
		_atlas.region = Rect2(8, 6, 32, 52)
		return _atlas
	return _tex


# ==================================================================
# 1. 故事一：《光村的织机为什么不响了》（接真实后台生产/维修/清仓）
# ==================================================================

static func on_light_village_loom_tick(_state: Dictionary, _day: int, _status: String, _wear: int, _stock: int, _produced_qty: int) -> void:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty():
		return
	var _loom: Dictionary = _st["loom"]
	# 连续停工或正常生产期间不滚动改写事件日期。
	if _status in ["tool_broken", "overstocked"] and _loom.get("last_stop_reason") == _status and int(_loom.get("last_stop_day", -1)) > int(_loom.get("resumed_produced_day", -1)):
		return
	if _status == "tool_broken":
		_loom["last_stop_day"] = _day
		_loom["last_stop_reason"] = "tool_broken"
		record_fact(_state, {
			"fact_id": "loom_broken_%d" % _day,
			"kind": "loom_stop",
			"reason": "tool_broken",
			"day": _day,
			"place": C.LOC_LIGHT_VILLAGE,
			"wear": _wear,
			"stock": _stock,
			"known_by": [C.ACTOR_LIGHT_VILLAGE],
		})
	elif _status == "overstocked":
		var _was_resumed: bool = int(_loom.get("resumed_produced_day", -1)) > int(_loom.get("player_bought_day", -1)) and int(_loom.get("player_bought_day", -1)) >= 0
		_loom["ever_stopped_overstock"] = true
		_loom["last_stop_day"] = _day
		_loom["last_stop_reason"] = "overstocked"
		if _was_resumed:
			_loom["re_stopped_after_player"] = true
		record_fact(_state, {
			"fact_id": "loom_overstock_%d" % _day,
			"kind": "loom_stop",
			"reason": "overstocked",
			"day": _day,
			"place": C.LOC_LIGHT_VILLAGE,
			"stock": _stock,
			"known_by": [C.ACTOR_LIGHT_VILLAGE],
		})
	elif _produced_qty > 0:
		var stopped := int(_loom.get("last_stop_day", -1))
		if stopped >= 0 and _day > stopped and stopped > int(_loom.get("resumed_produced_day", -1)):
			_loom["resumed_produced_day"] = _day
			_loom["resumed_produced_qty"] = _produced_qty
			_loom["re_stopped_after_player"] = false
			record_fact(_state, {
				"fact_id": "loom_resumed_%d" % _day,
				"kind": "loom_resumed",
				"day": _day,
				"place": C.LOC_LIGHT_VILLAGE,
				"qty": _produced_qty,
				"known_by": [C.ACTOR_LIGHT_VILLAGE],
			})


static func on_light_village_linen_sold(_state: Dictionary, _day: int, _buyer_id: String, _qty: int, _paid: int) -> void:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty():
		return
	var _loom: Dictionary = _st["loom"]
	if _buyer_id == "player":
		_loom["player_bought_day"] = _day
		_loom["player_bought_qty"] = _qty
		_loom["re_stopped_after_player"] = false
	else:
		_loom["other_bought_day"] = _day
	record_fact(_state, {
		"fact_id": "lv_sale_%s_%d" % [_buyer_id, _day],
		"kind": "sale",
		"day": _day,
		"place": C.LOC_LIGHT_VILLAGE,
		"seller": C.ACTOR_LIGHT_VILLAGE,
		"buyer": _buyer_id,
		"goods": C.GOODS_LINEN,
		"qty": _qty,
		"paid": _paid,
		"known_by": [C.ACTOR_LIGHT_VILLAGE, _buyer_id],
	})


# 严格按 07 第一段真值表返回织户此刻应该说的话（只读，绝不扣钱、不动库存！）
static func evaluate_story_1_loom(_state: Dictionary, _at_location: String = C.LOC_LIGHT_VILLAGE, _mark_visited: bool = false) -> Dictionary:
	var _lv: Dictionary = _state.get("actors", {}).get(C.ACTOR_LIGHT_VILLAGE, {})
	if _lv.is_empty():
		return {"ok": false, "reason": "no_light_village"}
	var _day: int = int(_state.get("last_sim_day", int(WSData.get_system_counter())))
	var _wear: int = int(_lv.get("tool_wear", 0))
	var _stock: int = int(_lv.get("stock", {}).get(C.GOODS_LINEN, 0))
	var _status: String = str(_lv.get("status", "normal"))
	var _st: Dictionary = get_story_readonly(_state)
	var _loom: Dictionary = _st.get("loom", {})
	var _is_local: bool = (_at_location == C.LOC_LIGHT_VILLAGE)

	if not _is_local:
		return {
			"ok": true,
			"story_id": "loom_silent",
			"speaker": "外地过客",
			"speaker_role": "alan",
			"in_person": false,
			"phase": "distant_rumor",
			"line": "听说第%d天光村那边的织机%s，眼下真况得进村瞧。" % [_day, "停了" if _status != "normal" else "还在响"],
			"fact_id": "loom_rumor_%d" % _day,
			"mutated_settlement": false,
		}

	# 1) 修机仍卡住（wear >= 82）：先查木材、蜡块与修理费，缺什么说什么；绝不感谢玩家恢复生产！
	if _wear >= 82 or _status == "tool_broken":
		var _missing: Array = []
		if int(_lv.get("stock", {}).get(C.GOODS_TIMBER, 0)) < 1:
			_missing.append("木材")
		if int(_lv.get("stock", {}).get(C.GOODS_WAX, 0)) < 1:
			_missing.append("蜡块")
		if int(_lv.get("cash", 0)) < C.LOOM_REPAIR_SERVICE_FEE:
			_missing.append("修理费")
		var _need_str: String = ("还缺" + "、".join(_missing) + "。") if not _missing.is_empty() else "木匠还没腾出手来修。"
		return {
			"ok": true,
			"story_id": "loom_silent",
			"speaker": "光村织户",
			"speaker_role": "weaver",
			"in_person": true,
			"phase": "tool_broken",
			"line": "布挪走也没用，机子还没修好。" + _need_str,
			"detail": "当前磨损 %d/100，仓里压着 %d 匹亚麻布。先补齐修机料或等木匠修好才能复织。" % [_wear, _stock],
			"fact_id": "loom_broken_%d" % int(_loom.get("last_stop_day", _day)),
			"can_claim_resumed": false,
			"mutated_settlement": false,
		}

	var _p_buy_day: int = int(_loom.get("player_bought_day", -1))
	var _o_buy_day: int = int(_loom.get("other_bought_day", -1))
	var _resumed_day: int = int(_loom.get("resumed_produced_day", -1))
	var _resumed_qty: int = int(_loom.get("resumed_produced_qty", 0))

	# 2) 又一次停织（玩家以前买过、复工后再次积压 >= 14）
	if _stock >= 14 and bool(_loom.get("re_stopped_after_player", false)) and _p_buy_day >= 0:
		return {
			"ok": true,
			"story_id": "loom_silent",
			"speaker": "光村织户",
			"speaker_role": "weaver",
			"in_person": true,
			"phase": "re_overstocked",
			"line": "上回带走的布，后来卖给谁了？能不能问问他们还要不要？",
			"detail": "织机复工后又堆到了 %d 匹，门后再次堵死。得替村里找新销路，不能光靠一家清仓。" % _stock,
			"fact_id": "loom_reoverstock_%d" % _day,
			"mutated_settlement": false,
		}

	# 3) 当班压库停织（stock >= 14）
	if _stock >= 14 or _status == "overstocked":
		if _mark_visited:
			var _st_mut: Dictionary = ensure_story_state(_state)
			_st_mut["loom"]["player_visited_while_stopped"] = true
			_st_mut["loom"]["ever_stopped_overstock"] = true
		return {
			"ok": true,
			"story_id": "loom_silent",
			"speaker": "光村织户",
			"speaker_role": "weaver",
			"in_person": true,
			"phase": "overstocked",
			"line": "你往门后头瞧。再织一匹，门都开不开了。",
			"detail": "机子没坏（磨损 %d），只是仓里堆了 %d 匹布压住了路。你可以看下面市集清仓价，也可以先走开。" % [_wear, _stock],
			"fact_id": "loom_overstock_%d" % int(_loom.get("last_stop_day", _day)),
			"mutated_settlement": false,
		}

	# 4) 同日刚卖出、腾开仓但尚未进入下一班产出：绝不能早说「你一买我们就开工了」！
	if _p_buy_day == _day and _resumed_day < _day:
		return {
			"ok": true,
			"story_id": "loom_silent",
			"speaker": "光村织户",
			"speaker_role": "weaver",
			"in_person": true,
			"phase": "cleared_waiting_next_shift",
			"line": "门后腾开了。明早能不能开机，得先看看机子。",
			"detail": "刚腾出库位（现存 %d 匹），须等下一班真的织出新布才算复工。" % _stock,
			"fact_id": "loom_cleared_%d" % _day,
			"can_claim_resumed": false,
			"mutated_settlement": false,
		}

	# 5) 下一班真的新增了产量，且期间有玩家那笔真实收据
	if _resumed_day >= 0 and _resumed_qty > 0 and _p_buy_day >= 0 and _resumed_day > _p_buy_day:
		var _touch_tail: String = "新织的这匹，你摸摸。" if (_resumed_day == _day and _resumed_qty >= 1) else ""
		return {
			"ok": true,
			"story_id": "loom_silent",
			"speaker": "光村织户",
			"speaker_role": "weaver",
			"in_person": true,
			"phase": "resumed_after_player",
			"line": "你带走那批之后，我们又开工了。" + _touch_tail,
			"detail": "第%d天织出 %d 匹新布，目前存 %d 匹（磨损 %d）。" % [_resumed_day, _resumed_qty, _stock, _wear],
			"fact_id": "loom_resumed_%d" % _resumed_day,
			"can_claim_resumed": true,
			"mutated_settlement": false,
		}

	# 6) 玩家曾来看过但没买，后来其他人买走并复工（查不到具体买主就不乱点名）
	if bool(_loom.get("player_visited_while_stopped", false)) and _p_buy_day < 0 and _o_buy_day >= 0 and _resumed_day >= _o_buy_day:
		return {
			"ok": true,
			"story_id": "loom_silent",
			"speaker": "光村织户",
			"speaker_role": "weaver",
			"in_person": true,
			"phase": "rescued_by_other",
			"line": "你走后也有人来拿布，听，里头又响了。",
			"detail": "别的商队腾开了门后，织机现已恢复正常运转（现存 %d 匹）。" % _stock,
			"fact_id": "loom_other_rescued_%d" % _resumed_day,
			"mutated_settlement": false,
		}

	# 普通安稳运转
	return {
		"ok": true,
		"story_id": "loom_silent",
		"speaker": "光村织户",
		"speaker_role": "weaver",
		"in_person": true,
		"phase": "normal",
		"line": "今天织机还稳当，手头存着 %d 匹亚麻布，行情合适就出货。" % _stock,
		"detail": "织机磨损 %d/100，若积压到 14 匹或磨损到 82 以上就会停织。" % _wear,
		"fact_id": "loom_normal_%d" % _day,
		"mutated_settlement": false,
	}


# ==================================================================
# 2. 故事二：《还要给你留货吗》（同行牵线：认识 ≠ 做过生意）
# ==================================================================

static func evaluate_story_2_keep_stock(_state: Dictionary, _params: Dictionary = {}) -> Dictionary:
	var _introduced: bool = bool(_params.get("player_introduced", false))
	var _closed_deal: bool = bool(_params.get("they_closed_real_deal", false))
	var _choice: String = str(_params.get("choice", "")) # "" | "keep_for_player" | "let_independent"
	if not _introduced or not _closed_deal:
		return {
			"ok": true,
			"story_id": "keep_stock_for_you",
			"triggered": false,
			"reason": "no_real_deal_between_them",
			"line": "阿岚和织户打过照面，但两家还没真正谈拢成交，不算熟客生意。",
		}
	var _st: Dictionary = ensure_story_state(_state)
	var _line: String = "阿岚上回自己来收过一趟布，价格公道。下批布出机，还要照老样子给你留着吗？"
	var _result_tag: String = "pending_choice"
	if _choice == "keep_for_player":
		_st["intro"]["policy"] = "keep_for_player"
		_line = "行，我给你留两天。要是误了期，我也得转卖给先到的车。"
		_result_tag = "reserved_short_window"
	elif _choice == "let_independent":
		_st["intro"]["policy"] = "let_independent"
		_line = "有你这句话我就踏实了。往后他来拿货，我照市价自己谈。"
		_result_tag = "independent_trade_unlocked"
	return {
		"ok": true,
		"story_id": "keep_stock_for_you",
		"triggered": true,
		"speaker": "光村织户",
		"speaker_role": "weaver",
		"line": _line,
		"result": _result_tag,
	}


# ==================================================================
# 3. 故事三：《钱袋里只有六十》（60 路遇私债 vs 120 商号垫资严格分账）
# ==================================================================

static func setup_story_3_debts(_state: Dictionary, _road_loan_60: int = 60, _house_advance_120: int = 120, _house_cash: int = 239) -> Dictionary:
	var _st: Dictionary = ensure_story_state(_state)
	_st["debts"] = {
		"road_loan": {"creditor": "player", "debtor": "road_merchant", "amount": _road_loan_60, "status": "open"},
		"house_advance": {"creditor": "player", "debtor": C.ACTOR_BLUE_BANNER, "amount": _house_advance_120, "house_cash": _house_cash, "reserve_need": 120, "status": "open", "freight_offset_pending": 0},
	}
	return {"ok": true, "debts": _st["debts"]}


static func resolve_story_3_debt(_state: Dictionary, _action: String, _opts: Dictionary = {}) -> Dictionary:
	var _st: Dictionary = ensure_story_state(_state)
	var _debts: Dictionary = _st.get("debts", {})
	if _debts.is_empty():
		return {"ok": false, "reason": "no_active_debts"}
	var _road: Dictionary = _debts["road_loan"]
	var _house: Dictionary = _debts["house_advance"]

	if _action == "forgive_road_60":
		_road["status"] = "forgiven"
		_road["amount"] = 0
		return {
			"ok": true,
			"line": "路上的商人把钱袋按回怀里，深深鞠了一躬；商号柜台那笔 120 德里垫资另归一本账，照旧有效。",
			"road_loan_status": "forgiven",
			"house_advance_still_open": str(_house["status"]) == "open",
			"house_advance_amount": int(_house["amount"]),
		}

	if _action == "collect_road_60":
		_road["status"] = "repaid"
		var _amt: int = int(_road["amount"])
		_road["amount"] = 0
		return {
			"ok": true,
			"line": "路上的商人把钱放在车辕上，一枚一枚推过来。「你数数。那天我借走的，正好六十。」",
			"collected": _amt,
			"house_advance_still_open": str(_house["status"]) == "open",
		}

	if _action == "check_house_120":
		var _cash: int = int(_opts.get("house_cash", _house.get("house_cash", 0)))
		var _need: int = int(_house.get("amount", 120)) + int(_house.get("reserve_need", 120)) # 120 + 120 = 240
		if _cash < _need:
			return {
				"ok": true,
				"repaid": false,
				"line": "垫款已到期，尚未收到（商号眼下仅有 %d 德里，留足周转后还差 %d）。" % [_cash, _need - _cash],
				"house_advance_remaining": int(_house["amount"]),
			}
		var _paid: int = int(_house["amount"])
		_house["status"] = "repaid"
		_house["amount"] = 0
		return {
			"ok": true,
			"repaid": true,
			"line": "商号柜台按约点了 %d 德里还清垫款，余款留着照常周转。" % _paid,
			"house_advance_remaining": 0,
		}

	if _action == "offset_with_freight":
		var _arrived: bool = bool(_opts.get("cargo_arrived", false))
		var _offset: int = mini(maxi(int(_opts.get("offset_amount", 40)), 0), int(_house["amount"]))
		if not _arrived:
			_house["freight_offset_pending"] = _offset
			return {
				"ok": true,
				"settled_now": false,
				"line": "先记下用下趟空位抵 %d 德里运费；货没运到以前，这笔债照旧挂在账上。" % _offset,
				"house_advance_remaining": int(_house["amount"]),
			}
		_house["amount"] = maxi(int(_house["amount"]) - _offset, 0)
		_house["freight_offset_pending"] = 0
		if int(_house["amount"]) == 0:
			_house["status"] = "repaid"
		return {
			"ok": true,
			"settled_now": true,
			"line": "货已按约送达，从商号垫款里冲掉 %d 德里运费，余账 %d 德里。" % [_offset, int(_house["amount"])],
			"house_advance_remaining": int(_house["amount"]),
		}

	return {"ok": false, "reason": "unknown_action"}


# ==================================================================
# 4. 故事四：《两个人交的布，谁的名字写在收条上》（大车场分交与真完工）
# ==================================================================

static func on_road_loan_recorded(_state: Dictionary, _day: int, _city: String, _amount: int = 60) -> void:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty():
		return
	var _d: Dictionary = _st["debts"]
	_d["road_60"] = {"creditor": "player", "debtor": "alan_personal", "amount": _amount, "loc": _city, "day": _day, "status": "open"}
	record_fact(_state, {
		"fact_id": "road_loan_%d" % _day,
		"kind": "alan_road_loan",
		"day": _day,
		"place": _city,
		"amount": _amount,
		"known_by": [C.ACTOR_BLUE_BANNER, "player"],
	})


static func on_alan_repay_favor_recognized(_state: Dictionary, _day: int, _forgiven: bool) -> void:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty():
		return
	var _d: Dictionary = _st["debts"]
	_d["alan_favor_recognized_day"] = _day
	_d["alan_favor_forgiven"] = _forgiven
	_d["alan_priority_hold_until"] = _day + 2
	if _d.get("road_60") is Dictionary:
		_d["road_60"]["status"] = "forgiven" if _forgiven else "repaid"
	record_fact(_state, {
		"fact_id": "alan_repay_%d" % _day,
		"kind": "alan_repay_intro",
		"day": _day,
		"place": C.LOC_KRISTALA,
		"forgiven": _forgiven,
		"known_by": [C.ACTOR_BLUE_BANNER, "player"],
	})


static func get_alan_priority_hold_until(_state: Dictionary) -> int:
	var _st: Dictionary = get_story_readonly(_state)
	if _st.is_empty():
		return -1
	return int(_st.get("debts", {}).get("alan_priority_hold_until", -1))


static func on_depot_delivery(_state: Dictionary, _day: int, _is_joint: bool, _partner_name: String, _player_payout: int, _partner_share: int) -> void:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty():
		return
	_st["depot_receipts"] = {
		"day": _day,
		"is_joint": _is_joint,
		"npc_only": false,
		"partner_name": _partner_name if _is_joint else "",
		"player_payout": _player_payout,
		"partner_share": _partner_share if _is_joint else 0,
		"repair_completed": false,
		"has_wax": int(_state.get("actors", {}).get(C.ACTOR_KRISTALA_DEPOT, {}).get("stock", {}).get(C.GOODS_WAX, 0)) >= 1,
	}
	record_fact(_state, {
		"fact_id": "depot_receipt_%d" % _day,
		"kind": "depot_delivery",
		"day": _day,
		"place": C.LOC_KRISTALA,
		"is_joint": _is_joint,
		"known_by": [C.ACTOR_KRISTALA_DEPOT, "player"],
	})


static func on_depot_delivery_by_npc(_state: Dictionary, _day: int, _carrier_id: String, _helper_id: String, _total_payout: int) -> void:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty():
		return
	var _cname: String = EconomyStage3IntelPeerUtils.local_trader_name(_carrier_id)
	var _hname: String = EconomyStage3IntelPeerUtils.local_trader_name(_helper_id) if _helper_id != "" else ""
	_st["depot_receipts"] = {
		"day": _day,
		"is_joint": false,
		"npc_only": true,
		"carrier_name": _cname,
		"helper_name": _hname,
		"total_payout": _total_payout,
		"player_payout": 0,
		"partner_share": _total_payout,
		"repair_completed": false,
		"has_wax": int(_state.get("actors", {}).get(C.ACTOR_KRISTALA_DEPOT, {}).get("stock", {}).get(C.GOODS_WAX, 0)) >= 1,
	}
	record_fact(_state, {
		"fact_id": "depot_npc_%d" % _day,
		"kind": "depot_delivery_npc",
		"day": _day,
		"place": C.LOC_KRISTALA,
		"carrier_id": _carrier_id,
		"helper_id": _helper_id,
		"known_by": [C.ACTOR_KRISTALA_DEPOT, _carrier_id],
	})


static func on_depot_repair_completed(_state: Dictionary, _day: int) -> void:
	var _st: Dictionary = ensure_story_state(_state)
	if _st.is_empty():
		return
	var _dr: Dictionary = _st.get("depot_receipts", {})
	if not _dr.is_empty():
		_dr["repair_completed"] = true
		_dr["completed_day"] = _day
		record_fact(_state, {
			"fact_id": "depot_done_%d" % _day,
			"kind": "depot_repaired",
			"day": _day,
			"place": C.LOC_KRISTALA,
			"known_by": [C.ACTOR_KRISTALA_DEPOT],
		})


static func evaluate_story_4_two_receipts(_state: Dictionary) -> Dictionary:
	var _st: Dictionary = get_story_readonly(_state)
	var _dr: Dictionary = _st.get("depot_receipts", {})
	var _depot: Dictionary = _state.get("actors", {}).get(C.ACTOR_KRISTALA_DEPOT, {})
	if _dr.is_empty():
		var _waiting: bool = str(_depot.get("status", "")) == "waiting_materials"
		return {
			"ok": true,
			"story_id": "two_receipts",
			"speaker": "克里斯塔拉车场师傅",
			"speaker_role": "depot_master",
			"phase": "waiting_offer" if _waiting else "idle",
			"line": "你这匹先搁左边。右边那匹要是蓝旗送的，我得给人家另开一张收条。" if _waiting else "车场今天排班平稳，篷布和车轴都跟得上。",
			"can_say_repaired": false,
		}
	if bool(_dr.get("npc_only", false)):
		var _cn: String = str(_dr.get("carrier_name", "蓝旗阿岚"))
		var _hn: String = str(_dr.get("helper_name", ""))
		var _done_npc: bool = bool(_dr.get("repair_completed", false))
		var _sup: String = "%s和%s凑齐" % [_cn, _hn] if _hn != "" else "%s独自" % _cn
		return {
			"ok": true,
			"story_id": "two_receipts",
			"speaker": "克里斯塔拉车场师傅",
			"speaker_role": "depot_master",
			"phase": "npc_repaired" if _done_npc else "npc_queued",
			"line": "上回修篷料是%s交的，%s。" % [_sup, "车已经修好放行了" if _done_npc else "正排着班等修"],
			"can_say_repaired": _done_npc,
			"partner_got_cut": true,
		}
	if bool(_dr.get("repair_completed", false)):
		return {
			"ok": true,
			"story_id": "two_receipts",
			"speaker": "克里斯塔拉车场师傅",
			"speaker_role": "depot_master",
			"phase": "repair_completed",
			"line": "你摸摸这道缝，左边那块是你送的。车已经修好放行了。",
			"can_say_repaired": true,
			"partner_got_cut": bool(_dr.get("is_joint", false)),
		}
	var _wax_now: int = int(_depot.get("stock", {}).get(C.GOODS_WAX, 0))
	if _wax_now < 1:
		return {
			"ok": true,
			"story_id": "two_receipts",
			"speaker": "克里斯塔拉车场师傅",
			"speaker_role": "depot_master",
			"phase": "waiting_wax",
			"line": "布齐了，还差蜡。料没上齐前，这辆车还不算修好。",
			"can_say_repaired": false,
		}
	if bool(_dr.get("is_joint", false)):
		return {
			"ok": true,
			"story_id": "two_receipts",
			"speaker": "克里斯塔拉车场师傅",
			"speaker_role": "depot_master",
			"phase": "joint_received_queued",
			"line": "两张收条，一张给你，一张给%s。料收齐了，正排着队等工匠开工。" % str(_dr.get("partner_name", "蓝旗")),
			"can_say_repaired": false,
			"partner_got_cut": true,
		}
	var _paid_solo: int = int(_dr.get("player_payout", 0))
	return {
		"ok": true,
		"story_id": "two_receipts",
		"speaker": "克里斯塔拉车场师傅",
		"speaker_role": "depot_master",
		"phase": "solo_received_queued",
		"line": "这批料都是你独交齐的，%d 德里全写在你名下；阿岚手里那匹还是他自己的，没分你的成。" % _paid_solo,
		"can_say_repaired": false,
		"partner_got_cut": false,
	}


# ==================================================================
# 5. 故事五：《灯会最后一张桌子》（6 支现烛 + 埃拉拉/伊莎贝拉现场重逢）
# ==================================================================

static func get_lantern_carriage_fee(state: Dictionary) -> int:
	return 2 * EconomyMarketBgUtils._get_porter_unit_fee(EconomyMarketBgUtils._get_route_days(C.LOC_DELA, C.LOC_KRISTALA, state))


static func send_market_lanterns(state: Dictionary, origin: String) -> Dictionary:
	var canopy: Dictionary = Stage5Utils.get_stage5_readonly(state).get("live_canopy", {})
	if not is_enabled(state) or origin != C.LOC_DELA or canopy.get("last_market", {}).is_empty():
		return {"ok": false, "message": "要等德拉雨棚办过一次集日，才能约到收摊的车。"}
	var story := ensure_story_state(state)
	if not story.get("lantern_shipment", {}).is_empty() or story.lantern.get("tavern_candles_delivered", false):
		return {"ok": false, "message": "这桌蜡烛已经有着落。"}
	var day := int(state.last_sim_day)
	if EconomyMarketPilot1BUtils.is_route_disrupted(state, origin, C.LOC_KRISTALA, day):
		return {"ok": false, "message": "商路暂时不通，等下次收摊再问。"}
	var fee := get_lantern_carriage_fee(state)
	if EconomyMarketBgUtils._count_bag_goods(LANTERN_CANDLE_UID) < 2 or WSData.get_player_money() < fee:
		return {"ok": false, "message": "要带两支香薰蜡烛，还需 %d 德里运费。" % fee}
	if not Stage5Utils._deduct_cash(state, "player", fee):
		return {"ok": false, "message": "运费不足。"}
	if not EconomyMarketBgUtils._remove_goods_from_bag(LANTERN_CANDLE_UID, 2):
		Stage5Utils._credit_cash(state, "player", fee)
		return {"ok": false, "message": "背包里没有两支可托运的蜡烛。"}
	Stage5Utils._credit_cash(state, C.ACTOR_DELA_CARRIER, fee)
	var eta := day + EconomyMarketBgUtils._get_route_days(origin, C.LOC_KRISTALA, state)
	story.lantern_shipment = {"qty": 2, "arrival_day": eta, "delivered": false}
	return {"ok": true, "message": "摊主已把两支烛交给车行，预计第 %d 日送到克里斯塔拉酒馆。" % eta}


static func on_daily_tick(state: Dictionary, day: int) -> void:
	var story := get_story_readonly(state)
	var shipment: Dictionary = story.get("lantern_shipment", {})
	if shipment.is_empty() or shipment.delivered or not is_enabled(state) or day < int(shipment.arrival_day):
		return
	if EconomyMarketPilot1BUtils.is_route_disrupted(state, C.LOC_DELA, C.LOC_KRISTALA, day):
		return
	shipment.delivered = true
	story.lantern["tavern_candles_delivered"] = true
	story.lantern["tavern_candles_qty"] = int(shipment.qty)
	story.lantern["tavern_candles_used"] = false
	story.lantern["delivery_day"] = day
	record_fact(state, {
		"kind": "tavern_candles_arrived", "location": C.LOC_KRISTALA, "day": day,
		"goods_uid": LANTERN_CANDLE_UID, "qty": int(shipment.qty), "source": C.LOC_DELA,
	})


static func resolve_story_5_lantern(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	var _st: Dictionary = ensure_story_state(_state)
	var _choice: String = str(_spec.get("choice", "lord_six")) # lord_six | three_neighbors | repair_girl_frame
	var _candles: int = maxi(int(_spec.get("candles_on_hand", 6)), 0)
	var _delivered_to_tavern: bool = bool(_spec.get("leftover_delivered_to_kristala_tavern", false))
	var _tavern_candles: int = maxi(int(_spec.get("tavern_candles_qty", 2 if _delivered_to_tavern else 0)), 0)

	var _lit_banquet: int = 0
	var _lit_street: int = 0
	var _girl_repaired: bool = false
	var _line: String = ""
	if _choice == "lord_six":
		_lit_banquet = mini(_candles, 6)
		# 六支已经许给宴席时，绝不能再点亮另一条街或拆给小姑娘！
		_line = "六支现烛全数交给宴席并派人守到散席。小姑娘抱着去年的旧灯架来晚了，手头已无余烛，只能让她先带回旧灯。"
	elif _choice == "three_neighbors":
		var _no_show: bool = bool(_spec.get("one_neighbor_no_show", true))
		_lit_street = 4 if _no_show else mini(_candles, 6)
		var _left: int = maxi(_candles - _lit_street, 0)
		var _can_fix: bool = bool(_spec.get("has_spare_wax_and_worker", false)) and _left > 0
		_girl_repaired = _can_fix
		_line = "两户街坊按时提走四支点亮了街口；小姑娘抱着去年的灯架问「只换一根芯，今晚还能亮吗？」——" + (
			"剩料和工匠都在，收了工钱替她修亮了旧灯。" if _can_fix else "缺人手或材料，没法硬修。"
		)
	else:
		var _can_fix2: bool = bool(_spec.get("has_spare_wax_and_worker", false))
		_girl_repaired = _can_fix2
		_line = "小姑娘抱着旧灯架等在檐下——" + ("换了灯芯、收了工钱，下次街坊还会拿旧架来修。" if _can_fix2 else "缺蜡或缺人，只能让她把旧灯架带回去。")

	_st["lantern"] = {
		"choice": _choice,
		"lit_banquet": _lit_banquet,
		"lit_street": _lit_street,
		"girl_repaired": _girl_repaired,
		"tavern_candles_delivered": _delivered_to_tavern and _tavern_candles > 0,
		"tavern_candles_qty": _tavern_candles if _delivered_to_tavern else 0,
		"tavern_candles_used": false,
	}
	return {
		"ok": true,
		"story_id": "lantern_last_table",
		"lit_banquet": _lit_banquet,
		"lit_street": _lit_street,
		"double_lit_blocked": not (_lit_banquet == 6 and _lit_street > 0),
		"girl_repaired": _girl_repaired,
		"console_bounty_given": false,
		"line": _line,
	}


# 检查克里斯塔拉酒馆老板娘埃拉拉与伊莎贝拉是否满足重逢/剩烛台词条件（严检真实送货与伊莎贝拉物理在场！）
static func evaluate_tavern_elara_lantern_scene(_state: Dictionary, _override_isabella_loc: String = "") -> Dictionary:
	var _st: Dictionary = get_story_readonly(_state)
	var _lan: Dictionary = _st.get("lantern", {})
	if not bool(_lan.get("tavern_candles_delivered", false)) or bool(_lan.get("tavern_candles_used", false)):
		return {"ok": true, "available": false, "reason": "no_candles_delivered_to_tavern"}

	var _qty: int = int(_lan.get("tavern_candles_qty", 0))
	var _isabella_state: String = _override_isabella_loc
	if _isabella_state.is_empty():
		var _in_player_party: bool = false
		var _team: Array = WSData.player_data.get("team", [])
		for _m in _team:
			if _m is Dictionary and str(_m.get("uid", "")) == NIECE_HERO_UID:
				_in_player_party = true
				break
		if _in_player_party:
			_isabella_state = "with_player_in_tavern"
		else:
			var _elara_json: Dictionary = GlobalSoldierInfo.hero_dic.get("minor_hero_0001", {})
			var _flag: String = str(_elara_json.get("current_dialogue_flag", ""))
			_isabella_state = "dispatched_elsewhere" if _flag == "NIECE_HIRED" else "helping_in_tavern"

	if _isabella_state == "helping_in_tavern":
		return {
			"ok": true,
			"available": true,
			"mode": "isabella_helping",
			"speaker": "伊莎贝拉",
			"line": "剩下%d支蜡烛，留给晚客还是现在卖？" % _qty,
			"preserves_vanilla_elara": true,
		}
	if _isabella_state == "with_player_in_tavern":
		return {
			"ok": true,
			"available": true,
			"mode": "isabella_reunion",
			"speaker": "埃拉拉",
			"line": "那张桌子还给你留着。今晚换我给你端菜。",
			"preserves_vanilla_elara": true,
		}
	# 伊莎贝拉已被派往别处 → 绝不让她隔空答话，留空桌即可
	return {
		"ok": true,
		"available": true,
		"mode": "empty_table_only",
		"speaker": "埃拉拉",
		"line": "最后那张桌子我点上了你送来的蜡烛，空着留个念想，等伊莎贝拉哪天路过再坐。",
		"remote_speech_blocked": true,
		"preserves_vanilla_elara": true,
	}


# ==================================================================
# 6. 故事六：《街对面的新招牌》（徒弟自立与 4+2 分交）
# ==================================================================

static func evaluate_story_6_new_signboard(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	var _worked_together: bool = bool(_spec.get("worked_together_before", false))
	var _has_bench_and_cash: bool = bool(_spec.get("apprentice_has_bench_and_cash", false))
	if not _worked_together or not _has_bench_and_cash:
		return {
			"ok": true,
			"story_id": "new_signboard_across",
			"triggered": false,
			"line": "工坊少了一班人，眼下还只是普通换班，谈不上自立门户。",
		}
	var _same_carpenter: bool = bool(_spec.get("same_carpenter_for_both", false))
	var _choice: String = str(_spec.get("choice", "split_4_plus_2")) # split_4_plus_2 | sell_timber_only | decline
	if _choice == "split_4_plus_2" and _same_carpenter:
		return {
			"ok": false,
			"reason": "same_carpenter_cannot_work_two_benches",
			"line": "同一名木匠不能同时在老铺和街对面新铺两头开工。",
		}
	var _on_time: bool = bool(_spec.get("delivered_on_time", false))
	var _line: String = "「招牌我刻好了。我把铺子开在你对面，你还卖木头给我吗？」"
	if _choice == "split_4_plus_2":
		_line = "师傅，这回我没让你误期。" if _on_time else "老铺交四件、新铺接两件，买家分别验货，绝不重复算账。"
	elif _choice == "sell_timber_only":
		_line = "料钱现结。下回熟客问价，两家各凭手艺和交期说话。"
	elif _choice == "decline":
		_line = "行，这趟我先另找货源，咱们买卖不成仁义还在。"
	return {
		"ok": true,
		"story_id": "new_signboard_across",
		"triggered": true,
		"speaker": "自立学徒",
		"speaker_role": "apprentice",
		"choice": _choice,
		"permanent_grudge": false,
		"double_billing_blocked": true,
		"line": _line,
	}


# ==================================================================
# 7. 故事七：《赫尔加没有敲下去的那一锤》（工程旧门包铁料）
# ==================================================================

static func evaluate_story_7_helga_hammer(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	var _helga_present: bool = bool(_spec.get("helga_in_party", false))
	var _has_traceable_gate_timber: bool = bool(_spec.get("has_traceable_iron_oak_timber", false))
	var _carries_father_hammer: bool = bool(_spec.get("helga_carries_father_hammer", false))
	var _choice: String = str(_spec.get("choice", "keep_original")) # keep_original | rub_pattern | both_if_surplus
	var _surplus: bool = bool(_spec.get("has_surplus_labor_and_timber", false))
	var _replacement_late: bool = bool(_spec.get("replacement_timber_late", false))

	if not _helga_present:
		return {
			"ok": true,
			"story_id": "helga_hammer",
			"triggered": false,
			"project_continues_normally": true,
			"line": "普通木匠照常按图下料推进工程，不因同伴缺席停工。",
		}
	if not _has_traceable_gate_timber:
		return {
			"ok": true,
			"story_id": "helga_hammer",
			"triggered": false,
			"project_continues_normally": true,
			"line": "赫尔加按工程师身份查了梁柱受力，这批普通木料与她父亲无关。",
		}

	var _both_done: bool = (_choice == "both_if_surplus" and _surplus)
	var _bridge_delayed: bool = (_choice == "keep_original" and _replacement_late)
	var _hammer_shown: bool = _carries_father_hammer
	return {
		"ok": true,
		"story_id": "helga_hammer",
		"triggered": true,
		"speaker": "赫尔加",
		"speaker_role": "helga",
		"opening_line": "先别敲。这几颗钉子，里头还藏着一片铁。我爹教过我这么做。教过多少人，我不知道。",
		"hammer_used_in_scene": _hammer_shown,
		"choice": _choice,
		"both_completed": _both_done,
		"bridge_delayed_carts_detour": _bridge_delayed,
		"magically_found_father": false,
		"project_continues_normally": true,
	}


# ==================================================================
# 8. 故事八：《最后一班车，到底跟谁走》（争雇护运 + 和平商路平淡收尾）
# ==================================================================

static func evaluate_story_8_last_wagon(_state: Dictionary, _spec: Dictionary) -> Dictionary:
	var _route_safe: bool = bool(_spec.get("route_safe_no_escort_needed", false))
	var _self_sustaining: bool = bool(_spec.get("route_now_self_sustaining", false))
	if _self_sustaining:
		var _has_passenger_ride: bool = bool(_spec.get("has_passenger_ride", false))
		return {
			"ok": true,
			"story_id": "last_wagon_choice",
			"phase": "peaceful_ending",
			"speaker": "车行老伙计",
			"speaker_role": "alan",
			"line": "「今天还要我垫吗？」「不用。车上还空着呢，回村吗？」" if _has_passenger_ride else "「今天还要我垫吗？」「不用，自己拼货走得通了。有东西要捎吗？」",
			"forced_drama": false,
		}
	if _route_safe:
		return {
			"ok": true,
			"story_id": "last_wagon_choice",
			"phase": "safe_no_dispute",
			"forced_drama": false,
			"line": "商路眼下平安，粮车按点自己发车，没起抢护队的争执。",
		}
	var _already_signed: bool = bool(_spec.get("guard_already_signed", false))
	if _already_signed:
		return {
			"ok": true,
			"story_id": "last_wagon_choice",
			"phase": "already_signed_next_slot",
			"line": "护队档期已经签出去了，两头都不违约，只能谈下一趟。",
			"single_slot_respected": true,
		}
	return {
		"ok": true,
		"story_id": "last_wagon_choice",
		"phase": "competing_employers",
		"speaker": "护队团长",
		"speaker_role": "captain",
		"line": "粮商说再加价村里就买不起了。那我等到日落——两头的钱，我只收一头。",
		"single_fee_only": true,
		"double_claim_blocked": true,
	}


# ==================================================================
# 9. 布告栏「街口见闻」与村庄厅/酒馆现场 NPC 对话实时汇总
# ==================================================================

# 离开十天再回来只讲今天还影响决定的那一件；永远只读、绝不二次结算！
static func get_location_live_story(_state: Dictionary, _location_code: String) -> Dictionary:
	if not is_enabled(_state):
		return {}
	# 1. 光村：优先展示《织机为什么不响了》真实状态
	if _location_code == C.LOC_LIGHT_VILLAGE:
		return evaluate_story_1_loom(_state, _location_code, false)

	# 2. 克里斯塔拉：优先展示《大车场两张收条》真实状态（若有）
	if _location_code == C.LOC_KRISTALA:
		var _s4_story: Dictionary = evaluate_story_4_two_receipts(_state)
		if not _s4_story.is_empty():
			return _s4_story

	# 德拉摊主只讲最近一次真实集日或在途棚布。
	if _location_code == C.LOC_DELA:
		var canopy: Dictionary = Stage5Utils.get_stage5_readonly(_state).get("live_canopy", {})
		if not canopy.is_empty() and int(canopy.ready_day) >= 0:
			var market: Dictionary = canopy.last_market
			var line := "棚已经搭好，过几天出摊。"
			if not market.is_empty():
				if int(market.sold) == 0:
					line = "上回棚下也冷清，%s。" % ("下着雨，一份都没卖" if market.rain else "带去的货没成交")
				else:
					line = "上回赶%s，我们实卖了 %d 份面包，收了 %d 德里。" % ["雨集" if market.rain else "晴集", market.sold, market.cash]
			return {
				"ok": true, "story_id": "second_market_day", "speaker": "德拉雨棚摊主",
				"speaker_role": "stall_keeper", "in_person": true, "phase": "canopy_active",
				"line": line, "detail": "下一次出摊在第 %d 日。" % canopy.next_market,
				"fact_id": "canopy_market_%d" % int(market.get("day", canopy.ready_day)), "mutated_settlement": false,
			}
		var _s6: Dictionary = Stage6Utils.get_stage6_readonly(_state)
		for _rid: String in _s6.get("restrictions", {}).keys():
			var _r: Dictionary = _s6["restrictions"][_rid]
			if str(_r.get("status", "")) == "active" and str(_r.get("control_location", "")) == C.LOC_DELA:
				return {
					"ok": true,
					"story_id": "dela_trade_pressure",
					"speaker": "德拉口岸税吏",
					"speaker_role": "council",
					"in_person": true,
					"phase": "active_restriction",
					"line": "眼下口岸正行商路管制，过境货要么绕远路，要么找有权管事的谈一份限期通商。",
					"detail": "管制仅影响经过本口的对应货品，不会波及无关城市，到期自动解除。",
					"fact_id": "restriction_" + _rid,
					"mutated_settlement": false,
				}
		return {
			"ok": true,
			"story_id": "dela_market_calm",
			"speaker": "蓝旗阿岚",
			"speaker_role": "alan",
			"in_person": true,
			"phase": "canopy_hint",
			"line": "雨一来，街口就收摊。德拉几家铺子正凑钱，得先看看光村还有没有余布。",
			"detail": "切到「合伙商路」页可亲自试一趟「四户拼一匹布做雨棚」或替本城立项修路桥。",
			"fact_id": "dela_hint_canopy",
			"mutated_settlement": false,
		}

	if _location_code == C.LOC_WING_VILLAGE:
		var owner: Dictionary = _state.get("actors", {}).get(C.ACTOR_WING_VILLAGE, {})
		var venture := Stage5Utils.get_live_village_venture(_state, _location_code)
		var line := "寨口还堆着 %d 份木材、%d 块蜡，先问问城里收不收货。" % [
			int(owner.get("stock", {}).get(C.GOODS_TIMBER, 0)), int(owner.get("stock", {}).get(C.GOODS_WAX, 0))]
		if not venture.is_empty():
			line = str(venture.last_status)
		return {
			"ok": true, "story_id": "wing_village_timber", "speaker": "翼村老木匠",
			"speaker_role": "apprentice", "in_person": true, "phase": "timber_status",
			"line": line, "detail": "在布告栏查看在途货队和回款。担保撤回后，连跑两趟有盈余才算自立。",
			"fact_id": "wing_status_%d" % int(_state.get("last_sim_day", 0)), "mutated_settlement": false,
		}

	# 5. 其他城镇：基于当地真实市况给一句鲜活现场话
	var _node_name: String = str(C.LOCATION_LABEL.get(_location_code, _location_code))
	return {
		"ok": true,
		"story_id": "city_local_voice",
		"speaker": "%s行商" % _node_name,
		"speaker_role": "alan",
		"in_person": true,
		"phase": "city_voice",
		"line": "这阵子%s的货价跟着实车走，看准上方涨跌箭头再动手，比盲目囤货稳当得多。" % _node_name,
		"detail": "在「合伙商路」页可开城际分号、接实车护运、提议地方工程或核查本城财政账簿。",
		"fact_id": "city_voice_%s" % _location_code,
		"mutated_settlement": false,
	}


# 供村庄厅「光村织户」内嵌对话使用（实时读真值表，绝不二次结算）
static func get_weaver_npc_dialogue_template() -> Dictionary:
	var _st: Dictionary = EconomyMarketBgUtils.get_state()
	var _info: Dictionary = evaluate_story_1_loom(_st, C.LOC_LIGHT_VILLAGE, true)
	var _line: String = str(_info.get("line", "今天织机还算稳当。"))
	var _detail: String = str(_info.get("detail", "过两天再来看布价。"))
	return {
		"step_type": BaseDialogue.STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"content": [{"clist": ["（你推开织坊木门，里面堆着几捆粗麻和织梭。织户停下手里的活抬起头）", _line]}],
		"next": {
			"step_type": BaseDialogue.STEP_TYPE_ENUM.OPTION,
			"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
			"option_list": [
				{
					"otype": BaseDialogue.OPTION_TYPE_ENUM.TALK,
					"oname": "问问织机和存货细情",
					"turn": DialogueConstants.SPEAKER_ENUM.A,
					"content": [{"clist": ["具体什么情况？"]}],
					"next": {
						"step_type": BaseDialogue.STEP_TYPE_ENUM.DIALOG,
						"turn": DialogueConstants.SPEAKER_ENUM.B,
						"content": [{"clist": [_detail, "要买布或看急单，去村口布告栏的「本地市集」就能当面结清。"]}],
					},
				},
				{
					"otype": BaseDialogue.OPTION_TYPE_ENUM.LEAVE,
					"oname": "知道了，回头再来看",
					"turn": DialogueConstants.SPEAKER_ENUM.A,
					"content": [{"clist": ["心里有数了，我先去转转。"]}],
				},
			],
		},
	}


# 水晶之河重逢事实汇总：说清上次谁供了货、这次缺什么、愿意给谁留位置（绝不重复发交易款）
static func get_alan_reunion_brief(_state: Dictionary, _location_code: String) -> Dictionary:
	var _actors: Dictionary = _state.get("actors", {})
	var _blue: Dictionary = _actors.get(C.ACTOR_BLUE_BANNER, {})
	var _last: Dictionary = _blue.get("last_deal_outcome", {}) if (_blue.get("last_deal_outcome") is Dictionary) else {}
	var _mode: String = str(_last.get("mode", ""))
	var _last_summary: String = "咱们还没在柜上真正搭过手，这回先按市价见货说话。"
	if _mode == "joint_delivery":
		var _wax_note: String = "，随后还收了你一块蜡" if bool(_last.get("wax_bought_from_player", false)) else ""
		_last_summary = "第 %d 天咱们合交了那笔单，我分到 %d 德里腾出了车位%s。" % [int(_last.get("day", 0)), int(_last.get("share", 0)), _wax_note]
	elif _mode == "player_solo":
		_last_summary = "第 %d 天车场那单你一个人交齐了，我柜上那匹布只好自己另寻买家。" % int(_last.get("day", 0))
	elif _mode == "peer_self_sourced":
		var _pname: String = EconomyStage3IntelPeerUtils.local_trader_name(str(_last.get("partner", "")))
		_last_summary = "第 %d 天没等到你搭手，我自己找%s凑齐交了货，分得 %d 德里。" % [int(_last.get("day", 0)), _pname, int(_last.get("payout", 0))]
	elif _mode == "peer_solo_filled":
		_last_summary = "第 %d 天我自己凑齐货先把车场的急单交了，收了 %d 德里。" % [int(_last.get("day", 0)), int(_last.get("payout", 0))]

	var _node_code: String = EconomyMarketBgUtils.resolve_node_code(_location_code)
	if _node_code == "":
		_node_code = C.LOC_KRISTALA
	var _node: Dictionary = _state.get("nodes", {}).get(_node_code, {})
	var _bp_map: Dictionary = _node.get("price_bp", {})
	var _short_uid: String = C.GOODS_LINEN
	var _short_bp: int = 0
	for _u: String in C.CORE_GOODS:
		var _b: int = int(_bp_map.get(_u, C.BP_ONE))
		if _b > _short_bp:
			_short_bp = _b
			_short_uid = _u
	var _loc_label: String = str(C.LOCATION_LABEL.get(_node_code, _node_code))
	var _short_label: String = str(C.GOODS_LABEL.get(_short_uid, _short_uid))
	var _shortage_line: String = "%s眼下最紧俏的是%s（参考价 %d 德里）" % [_loc_label, _short_label, EconomyMarketBgUtils.get_node_unit_price(_state, _node_code, _short_uid)]

	var _today: int = int(_state.get("last_sim_day", int(WSData.get_system_counter())))
	var _inv: Dictionary = EconomyStage3IntelPeerUtils.get_next_peer_invitation(_state, C.ACTOR_BLUE_BANNER, _today)
	var _willing_line: String = "下回同城凑单我仍愿先给你留一个位置，让利 4 德里。" if str(_inv.get("offer_type", "")) == "priority_joint_next" else "下回谁货齐、价公道就跟谁拼，你愿意也可以换德拉商队等别家。"
	return {
		"mode": _mode,
		"last_summary": _last_summary,
		"shortage_uid": _short_uid,
		"shortage_line": _shortage_line,
		"willing_line": _willing_line,
		"priority_for_player": str(_inv.get("offer_type", "")) == "priority_joint_next",
		"mutated_settlement": false,
	}


static func record_alan_reunion_choice(_state: Dictionary, _choice: String, _location_code: String = C.LOC_KRISTALA) -> Dictionary:
	if not _state.has("partnership") or not (_state["partnership"] is Dictionary):
		_state["partnership"] = {"partners": {}, "branches": {}, "net": 0, "trips": 0}
	var _book: Dictionary = _state["partnership"]
	var _today: int = int(_state.get("last_sim_day", int(WSData.get_system_counter())))
	if _choice == "partner_alan":
		_book["preferred_partner"] = C.ACTOR_BLUE_BANNER
		_book.erase("declined_partner")
	elif _choice == "switch_partner":
		_book["preferred_partner"] = C.ACTOR_DELA_CARRIER
		_book["declined_partner"] = C.ACTOR_BLUE_BANNER
	elif _choice == "decline":
		_book.erase("preferred_partner")
		_book["declined_partner"] = C.ACTOR_BLUE_BANNER
	record_fact(_state, {
		"fact_id": "alan_reunion_%s_%d" % [_choice, _today],
		"kind": "alan_reunion_choice",
		"choice": _choice,
		"day": _today,
		"place": _location_code,
		"known_by": [C.ACTOR_BLUE_BANNER, "player"],
	})
	return {"ok": true, "choice": _choice, "payout": 0}


# 供克里斯塔拉 / 德拉酒馆「蓝旗阿岚」内嵌对话使用（严格基于真实后台记录，支持重逢再做/换伙伴/拒绝且绝不重复发款）
static func get_alan_npc_dialogue_template(_location_code: String) -> Dictionary:
	var _st: Dictionary = EconomyMarketBgUtils.get_state()
	var _live: Dictionary = get_location_live_story(_st, _location_code)
	var _brief: Dictionary = get_alan_reunion_brief(_st, _location_code)
	var _line: String = str(_brief["last_summary"]) if str(_brief["mode"]) != "" else str(_live.get("line", "这几趟商路都不白跑，得先看实车和买主手里的现钱。"))
	var _detail: String = "%s。%s" % [str(_brief["shortage_line"]), str(_brief["willing_line"])]
	return {
		"step_type": BaseDialogue.STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"content": [{"clist": ["（蓝旗阿岚把沾满路尘的账本压在酒桌角，冲你抬了抬下巴）", _line]}],
		"next": {
			"step_type": BaseDialogue.STEP_TYPE_ENUM.OPTION,
			"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
			"option_list": [
				{
					"otype": BaseDialogue.OPTION_TYPE_ENUM.TALK,
					"oname": "细听这一趟的账和去向",
					"turn": DialogueConstants.SPEAKER_ENUM.A,
					"content": [{"clist": ["说说这回缺什么、你打算怎么走。"]}],
					"next": {
						"step_type": BaseDialogue.STEP_TYPE_ENUM.DIALOG,
						"turn": DialogueConstants.SPEAKER_ENUM.B,
						"content": [{"clist": [_detail, "要合交、拼棚或者谈护运，打开城里布告栏就行，咱按真账走。"]}],
					},
				},
				{
					"otype": BaseDialogue.OPTION_TYPE_ENUM.TALK,
					"oname": "下一单继续跟蓝旗搭手",
					"turn": DialogueConstants.SPEAKER_ENUM.A,
					"content": [{"clist": ["行，下一趟有合适的货，我还先找蓝旗拼。"]}],
					"custom_func": {"func_name": "econ_alan_reunion_choice", "params": ["partner_alan", _location_code]},
					"next": {
						"step_type": BaseDialogue.STEP_TYPE_ENUM.DIALOG,
						"turn": DialogueConstants.SPEAKER_ENUM.B,
						"content": [{"clist": ["记下了。真到交货那天，看双方手里的现钱和实货办，绝不空口许愿。"]}],
					},
				},
				{
					"otype": BaseDialogue.OPTION_TYPE_ENUM.TALK,
					"oname": "这回我换别家商号试试",
					"turn": DialogueConstants.SPEAKER_ENUM.A,
					"content": [{"clist": ["这趟我打算先找德拉商队等别家问问价。"]}],
					"custom_func": {"func_name": "econ_alan_reunion_choice", "params": ["switch_partner", _location_code]},
					"next": {
						"step_type": BaseDialogue.STEP_TYPE_ENUM.DIALOG,
						"turn": DialogueConstants.SPEAKER_ENUM.B,
						"content": [{"clist": ["货比三家天经地义。我照样跑自己的路，往后碰上合适的再谈。"]}],
					},
				},
				{
					"otype": BaseDialogue.OPTION_TYPE_ENUM.LEAVE,
					"oname": "先不合作，回头见",
					"turn": DialogueConstants.SPEAKER_ENUM.A,
					"content": [{"clist": ["眼下先各自跑单，回头商路上再碰面。"]}],
					"custom_func": {"func_name": "econ_alan_reunion_choice", "params": ["decline", _location_code]},
				},
			],
		},
	}
