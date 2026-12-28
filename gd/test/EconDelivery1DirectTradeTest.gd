# 终极总方案 · 交付一联合验收测试：克里斯塔拉 + 光村/翼村直接买卖、四路对照与边界核对
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const D1 = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_test_zero_prereq_and_exact_section1_math()
	_test_four_way_divergence_and_perturbations()
	_test_granary_rotation_and_edge_safety()
	print("ECON_DELIVERY1_DIRECT_TRADE_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		print("  FAIL ", _name, (" :: " + _detail) if not _detail.is_empty() else "")


func _test_zero_prereq_and_exact_section1_math() -> void:
	var _s: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_s)

	# 1. 新角色无领地/执照/分号也可直接进入直卖菜单
	var _menu: Dictionary = D1.build_dialogue_direct_sell_menu(_s, C.LOC_KRISTALA, {C.GOODS_WAX: 4})
	_check("新角色零前置直卖菜单开放", not bool(_menu["requires_license"]) and not bool(_menu["requires_fief"]) and _menu["items"].size() == 1)

	# 2. 预览不扣款且精确匹配第一节报价（大车场120 + 公仓110 + 杂货铺2*90 = 410），远方见闻单列
	var _pv: Dictionary = D1.preview_direct_sell(_s, C.LOC_KRISTALA, C.GOODS_WAX, 4)
	_check("克里斯塔拉4块蜡合收总额=410且全收4块", int(_pv["deliverable_qty"]) == 4 and int(_pv["total_payout"]) == 410, str(_pv))
	_check("光村见闻单列且不计入本地报价", str(_pv["remote_rumor"]).find("光村") >= 0 and int(_pv["total_payout"]) == 410)
	_check("预览阶段买主余额未扣减", int(_s["local_ledgers"][C.LOC_KRISTALA]["buyers"]["depot"]["cash"]) == 445)

	# 3. 同一用途需求去重（修篷再注册一次仍共享同一个缺口）
	D1.register_or_update_demand(_s, C.LOC_KRISTALA, "kristala_depot_awning_wax", "depot", C.GOODS_WAX, 1, 120, false, "重复登记修篷")
	var _pv_dedup: Dictionary = D1.preview_direct_sell(_s, C.LOC_KRISTALA, C.GOODS_WAX, 4)
	_check("同一用途需求去重不叠单", int(_pv_dedup["deliverable_qty"]) == 4 and int(_pv_dedup["total_payout"]) == 410)

	# 4. 指定单买主：城市公仓（110）
	var _pv_pub: Dictionary = D1.preview_direct_sell(_s, C.LOC_KRISTALA, C.GOODS_WAX, 4, "public_granary")
	_check("指定卖给城里公仓只收1块给110", int(_pv_pub["deliverable_qty"]) == 1 and int(_pv_pub["total_payout"]) == 110)

	# 5. 指定卖给光村私户织户（120）与村公仓（黑面包）
	var _pv_lv_weaver: Dictionary = D1.preview_direct_sell(_s, C.LOC_LIGHT_VILLAGE, C.GOODS_WAX, 2, "weaver")
	_check("光村指定卖给织户收1块给120", int(_pv_lv_weaver["deliverable_qty"]) == 1 and int(_pv_lv_weaver["total_payout"]) == 120)
	var _pv_lv_pub: Dictionary = D1.preview_direct_sell(_s, C.LOC_LIGHT_VILLAGE, C.GOODS_BREAD, 2, "public_granary")
	_check("光村指定卖给村公仓可收黑面包", int(_pv_lv_pub["deliverable_qty"]) >= 1 and int(_pv_lv_pub["total_payout"]) > 0)


func _test_four_way_divergence_and_perturbations() -> void:
	# 路1：全部在城里卖掉（410）
	var _s1: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_s1)
	var _pv1: Dictionary = D1.preview_direct_sell(_s1, C.LOC_KRISTALA, C.GOODS_WAX, 4)
	var _c1: Dictionary = D1.commit_direct_sell(_s1, C.LOC_KRISTALA, C.GOODS_WAX, 4, _pv1, "", "tx_p1")
	D1.advance_local_settlement_day(_s1, C.LOC_KRISTALA, 3)
	var _k1: Dictionary = _s1["local_ledgers"][C.LOC_KRISTALA]["buyers"]
	_check("路1：城里全卖后大车场付工钱85开工余240、公仓点亮夜市余210、铺子留2蜡余120",
		bool(_c1["ok"]) and bool(_k1["depot"]["awning_repaired"]) and int(_k1["depot"]["worker_cash"]) == 85
		and int(_k1["depot"]["cash"]) == 240 and bool(_k1["public_granary"]["night_market_open"])
		and int(_k1["public_granary"]["cash"]) == 210 and int(_k1["shop"]["stock"][C.GOODS_WAX]) == 2 and int(_k1["shop"]["cash"]) == 120,
		str(_k1))

	# 路2：留一块卖给光村（城里先卖3块收320，光村卖1块收120）
	var _s2: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_s2)
	var _c2a: Dictionary = D1.commit_direct_sell(_s2, C.LOC_KRISTALA, C.GOODS_WAX, 3, {}, "", "tx_p2a")
	var _c2b: Dictionary = D1.commit_direct_sell(_s2, C.LOC_LIGHT_VILLAGE, C.GOODS_WAX, 1, {}, "weaver", "tx_p2b")
	D1.advance_local_settlement_day(_s2, C.LOC_LIGHT_VILLAGE, 3)
	var _w2: Dictionary = _s2["local_ledgers"][C.LOC_LIGHT_VILLAGE]["buyers"]["weaver"]
	_check("路2：留1块给光村，城收320+村收120，织户付55修机余175并产新布",
		int(_c2a["payout"]) == 320 and int(_c2b["payout"]) == 120 and not bool(_w2["loom_broken"])
		and int(_w2["cash"]) == 175 and int(_w2["new_cloth_produced"]) >= 2, str(_w2))

	# 路3：只卖给杂货铺2块，其余留手里
	var _s3: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_s3)
	var _c3: Dictionary = D1.commit_direct_sell(_s3, C.LOC_KRISTALA, C.GOODS_WAX, 2, {}, "shop", "tx_p3")
	D1.advance_local_settlement_day(_s3, C.LOC_KRISTALA, 3)
	var _k3: Dictionary = _s3["local_ledgers"][C.LOC_KRISTALA]["buyers"]
	_check("路3：只卖铺子后掌柜转卖车场获优先订货，城里公仓无蜡只开半街夜市",
		bool(_c3["ok"]) and int(_k3["shop"]["resold_wax_count"]) == 1 and bool(_k3["shop"]["next_order_priority"])
		and bool(_k3["public_granary"]["night_market_half"]) and not bool(_k3["public_granary"]["night_market_open"]))

	# 路4：玩家不卖，蓝旗商号从翼村真实出库抢先送到光村
	var _s4: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_s4)
	var _wing_before: int = int(_s4["local_ledgers"][C.LOC_WING_VILLAGE]["buyers"]["wax_maker"]["stock"][C.GOODS_WAX])
	D1.advance_local_settlement_day(_s4, C.LOC_LIGHT_VILLAGE, 3, {"allow_rival_supply": true, "rival_name": "蓝旗商号"})
	var _wing_after: int = int(_s4["local_ledgers"][C.LOC_WING_VILLAGE]["buyers"]["wax_maker"]["stock"][C.GOODS_WAX])
	_check("路4：玩家不卖时同行从翼村真实出库补给光村并修好织机",
		_wing_after == _wing_before - 1 and bool(_s4["local_ledgers"][C.LOC_LIGHT_VILLAGE]["rival_delivered"])
		and not bool(_s4["local_ledgers"][C.LOC_LIGHT_VILLAGE]["buyers"]["weaver"]["loom_broken"]))

	# 扰动1：拿掉光村木材，有蜡也不能修机
	var _sp1: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_sp1)
	_sp1["local_ledgers"][C.LOC_LIGHT_VILLAGE]["buyers"]["weaver"]["timber_ready"] = false
	D1.commit_direct_sell(_sp1, C.LOC_LIGHT_VILLAGE, C.GOODS_WAX, 1, {}, "weaver", "tx_sp1")
	D1.advance_local_settlement_day(_sp1, C.LOC_LIGHT_VILLAGE, 3)
	_check("扰动：拿掉光村木材后即使有蜡也不得修好织机",
		bool(_sp1["local_ledgers"][C.LOC_LIGHT_VILLAGE]["buyers"]["weaver"]["loom_broken"]))

	# 扰动2：余额只够半单（光村现钱274，扣215余59 < 120），绝不吞蜡给59
	var _sp2: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_sp2)
	_sp2["local_ledgers"][C.LOC_LIGHT_VILLAGE]["buyers"]["weaver"]["cash"] = 274
	var _c_half: Dictionary = D1.commit_direct_sell(_sp2, C.LOC_LIGHT_VILLAGE, C.GOODS_WAX, 1, {}, "weaver", "tx_half")
	_check("扰动：余额只余59不够120时拒绝吞货成交",
		not bool(_c_half["ok"]) and int(_c_half["delivered_qty"]) == 0 and int(_c_half["remaining_qty"]) == 1)


func _test_granary_rotation_and_edge_safety() -> void:
	var _s: Dictionary = EconomyMarketBgUtils.build_initial_state(1, "default")
	D1.setup_kristala_wax_scenario(_s)

	# 1. 连点防重（同一 tx_id 第二次拒绝）
	var _pv: Dictionary = D1.preview_direct_sell(_s, C.LOC_KRISTALA, C.GOODS_WAX, 1, "depot")
	var _ok1: Dictionary = D1.commit_direct_sell(_s, C.LOC_KRISTALA, C.GOODS_WAX, 1, _pv, "depot", "tx_dup_1")
	var _ok2: Dictionary = D1.commit_direct_sell(_s, C.LOC_KRISTALA, C.GOODS_WAX, 1, _pv, "depot", "tx_dup_1")
	_check("连点同一tx_id不重付不重复扣货", bool(_ok1["ok"]) and not bool(_ok2["ok"]) and str(_ok2["reason"]) == "duplicate_tx_id")

	# 2. 报价变更必须重新确认（预览后公仓现金被占用）
	var _pv_pub: Dictionary = D1.preview_direct_sell(_s, C.LOC_KRISTALA, C.GOODS_WAX, 1, "public_granary")
	_s["local_ledgers"][C.LOC_KRISTALA]["buyers"]["public_granary"]["locked_cash"] = 80
	var _stale: Dictionary = D1.commit_direct_sell(_s, C.LOC_KRISTALA, C.GOODS_WAX, 1, _pv_pub, "public_granary", "tx_stale")
	_check("预览后余额变化拒绝静默降价成交并要求重确认",
		not bool(_stale["ok"]) and str(_stale["reason"]) == "quote_changed_reconfirm_required")

	# 3. 公仓轮换出售：先扣备荒（4袋减2袋备荒=可售2袋），救济限购防包圆，同日禁高买低抛
	var _rel1: Dictionary = D1.public_granary_sell(_s, C.LOC_KRISTALA, C.GOODS_BREAD, 5, "merchant_a", 70, true)
	var _rel2: Dictionary = D1.public_granary_sell(_s, C.LOC_KRISTALA, C.GOODS_BREAD, 1, "merchant_a", 70, true)
	_check("公仓救济出售扣除备荒且单商人限购2袋防包圆",
		bool(_rel1["ok"]) and int(_rel1["sold"]) == 2 and not bool(_rel2["ok"]) and str(_rel2["reason"]) == "no_surplus_above_earmarked")

	# 4. 存读档往返（JSON 序列化后完全保真）
	var _json_str: String = JSON.stringify(_s["local_ledgers"])
	var _restored = JSON.parse_string(_json_str)
	_check("地方账本JSON存读档往返完全保真",
		_restored is Dictionary and _restored.has(C.LOC_KRISTALA) and int(_restored[C.LOC_KRISTALA]["buyers"]["depot"]["cash"]) == 325)
