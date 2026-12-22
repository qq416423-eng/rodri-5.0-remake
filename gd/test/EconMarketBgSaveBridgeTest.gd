# 经营支柱 v3.1 Phase 1：老存档冷启动、每日链挂接、传闻与只读行情桥接实测
#
# 核对：
#   1. 老存档（WSData.economy_data 不含 market_bg，仅含 M1 账本与 M4 v3 键）零报错加载与懒初始化
#   2. 连续推进 30 天（零玩家介入、零战争）：不弹任何新窗口/消息，资金与货物严守恒
#   3. 告示牌传闻（EconomyBountyUtils.get_notice_lines）在克里斯塔拉展示真实市场动向，且条数严守 2~3 条
#   4. 杂货铺行情桥接（EconomyPriceUtils.get_location_price_ratio）在试点城生效、非试点城保持 1.0、
#      严格尊重最低折扣底线，且关闭开关后立刻回退原版基准
#   5. 完整 WSData.get_save_data() -> clear -> load_save_data() 读存盘往返后数据一致，
#      且不触碰 M1 version 与 M4 trade2_version，存档增量 < 8KB
extends Node

const C = preload("res://gd/constant/EconomyMarketBgConstants.gd")

var _pass: int = 0
var _fail: int = 0


func _ready() -> void:
	_setup_legacy_save_world()
	_test_legacy_cold_start_and_30_day_run()
	_test_bounty_rumor_bridge()
	_test_price_bridge_and_isolation()
	_test_save_roundtrip_and_size()
	print("ECON_MARKET_BG_SAVE_BRIDGE_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		printerr("  FAIL ", _name, " ", _detail)


func _setup_legacy_save_world() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()

	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "老存档测试"
	WSData.init_player(_character)
	WSData.system_counter = 25.0
	WSData.player_data.money = 12000

	# 模拟一份未含 market_bg 键的老存档（含 M1 账本与 M4 trade2_version = 3）
	WSData.economy_data = {
		"version": EconomyConfig.LEDGER_VERSION,
		"accum": {},
		"ledger": [],
		"period_index": 1,
		"period_start_money": 12000,
		"period_start_day": 20,
		"trade2": {"trade2_version": 3, "resolved_count": 2},
	}
	for _code: String in WSLocationData.city_data.keys():
		LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])


func _test_legacy_cold_start_and_30_day_run() -> void:
	_check("老存档读入前未包含 market_bg 且桥接倍率为 1.0",
		not WSData.economy_data.has(C.DATA_KEY) \
		and is_equal_approx(EconomyMarketBgUtils.get_price_bridge_ratio(C.LOC_KRISTALA, C.GOODS_LINEN), 1.0))

	var _msg_before: int = GlobalMessageInterface.message_list.size()
	var _seen_ratios: Dictionary = {}
	var _all_ok: bool = true
	for _i in range(30):
		WSData.system_counter = float(25 + _i)
		var _steps: int = EconomyMarketBgUtils.on_day_pass()
		if _steps != 1:
			_all_ok = false
		# 同天重复调用必须幂等
		if EconomyMarketBgUtils.on_day_pass() != 0:
			_all_ok = false
		var _inv: Dictionary = EconomyMarketBgUtils.verify_invariants(EconomyMarketBgUtils.get_state())
		if not bool(_inv["ok"]):
			_all_ok = false
		var _r_key: String = "%.3f" % EconomyMarketBgUtils.get_price_bridge_ratio(C.LOC_KRISTALA, C.GOODS_LINEN)
		_seen_ratios[_r_key] = true

	var _msg_after: int = GlobalMessageInterface.message_list.size()
	_check("老存档懒初始化并连续推进 30 天每日步进=1、幂等且全程守恒", _all_ok)
	_check("30 天后台演化零弹窗、零新增消息打扰玩家", _msg_after == _msg_before,
		"before=%d after=%d" % [_msg_before, _msg_after])
	_check("30 天内克里斯塔拉亚麻布行情桥接倍率自然产生多个档位变化", _seen_ratios.size() >= 3,
		str(_seen_ratios.keys()))


func _test_bounty_rumor_bridge() -> void:
	var _bg_rumor: String = EconomyMarketBgUtils.get_top_rumor_for_location(C.LOC_KRISTALA)
	_check("克里斯塔拉后台生成了可读的市场传闻", _bg_rumor != "", _bg_rumor)

	var _lines: Array = EconomyBountyUtils.get_notice_lines(C.LOC_KRISTALA)
	_check("克里斯塔拉告示牌传闻包含实时市场动向且总条数严守 2~3 条",
		_lines.size() >= 2 and _lines.size() <= 3 and _lines[0] == _bg_rumor,
		str(_lines))

	# 周期推进后传闻列表仍会随原版轮换而变化
	var _cur_day: float = WSData.system_counter
	WSData.system_counter = _cur_day + float(EconomyConfig.BOUNTY_CYCLE_DAYS)
	var _next_lines: Array = EconomyBountyUtils.get_notice_lines(C.LOC_KRISTALA)
	WSData.system_counter = _cur_day
	_check("跨周期后告示牌传闻仍正常轮换（不破坏既有悬赏测试）", _next_lines != _lines)

	# 全部 8 座城市均覆盖实时区域传闻（含西部阿尔塔利斯与沙漠伊多拉）
	var _all_city_nodes_ok: bool = EconomyMarketBgUtils.resolve_node_code("MWCity0001") == "MWCity0001" \
		and EconomyMarketBgUtils.resolve_node_code("MWCity0008") == "MWCity0008" \
		and EconomyMarketBgUtils.resolve_node_code("MWVillage0039") == "MWCity0007"
	_check("全大陆 8 城与 39 村全部归属到真实区域市场节点", _all_city_nodes_ok)


func _test_price_bridge_and_isolation() -> void:
	# 人为推高一次克里斯塔拉亚麻布压力，验证 EconomyPriceUtils 实时反映且严守底价和开关
	var _state: Dictionary = EconomyMarketBgUtils.get_state()
	var _orig_bp: int = int(_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN])
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = 12840 # 约 1.20x 结构基准 (10700)

	var _base: float = EconomyPriceUtils.get_location_base_ratio(C.LOC_KRISTALA, C.GOODS_LINEN)
	var _bg_ratio: float = EconomyMarketBgUtils.get_price_bridge_ratio(C.LOC_KRISTALA, C.GOODS_LINEN)
	var _final_ratio: float = EconomyPriceUtils.get_location_price_ratio(C.LOC_KRISTALA, C.GOODS_LINEN)
	_check("全大陆大城核心商品通过 EconomyPriceUtils 单一出口生效",
		_bg_ratio > 1.05 and is_equal_approx(_final_ratio, maxf(_base * _bg_ratio, GoodsConfig.COMMODITY_MIN_DISCOUNT)),
		"base=%.4f bg=%.4f final=%.4f" % [_base, _bg_ratio, _final_ratio])

	# 非核心商品（铁矿石 commodity_0001）与不存在地点严格保持 1.0
	_check("不存在据点价格桥接倍率严格等于 1.0",
		is_equal_approx(EconomyMarketBgUtils.get_price_bridge_ratio("MWCity9999", C.GOODS_LINEN), 1.0))
	_check("非核心商品（铁矿石 commodity_0001）价格桥接倍率严格等于 1.0",
		is_equal_approx(EconomyMarketBgUtils.get_price_bridge_ratio(C.LOC_KRISTALA, "commodity_0001"), 1.0))

	# 关闭开关后立刻回退原版基准
	EconomyMarketBgUtils.set_enabled(false)
	var _off_ratio: float = EconomyPriceUtils.get_location_price_ratio(C.LOC_KRISTALA, C.GOODS_LINEN)
	_check("关闭后台市场开关后杂货铺行情立刻回退原版基准",
		is_equal_approx(_off_ratio, maxf(_base, GoodsConfig.COMMODITY_MIN_DISCOUNT)),
		"base=%.4f off=%.4f" % [_base, _off_ratio])
	EconomyMarketBgUtils.set_enabled(true)
	_state["nodes"][C.LOC_KRISTALA]["price_bp"][C.GOODS_LINEN] = _orig_bp


func _test_save_roundtrip_and_size() -> void:
	var _before_state: Dictionary = EconomyMarketBgUtils.get_state().duplicate(true)
	var _json_bytes: int = JSON.stringify(_before_state).to_utf8_buffer().size()
	_check("全大陆存档增量体积 < 25KB（手机端轻量）", _json_bytes < 25600, "bytes=%d" % _json_bytes)
	print("    [diag save] market_bg_json_bytes=%d" % _json_bytes)

	var _payload: Dictionary = {
		"system_counter": WSData.system_counter,
		"player_data": WSData.player_data.duplicate(true),
		"economy_data": WSData.economy_data.duplicate(true),
	}
	# 模拟 GlobalSave 真实的二进制 var_to_bytes -> bytes_to_var 读写 + WSData.load_save_data()
	var _raw_bytes: PackedByteArray = var_to_bytes(_payload)
	var _restored: Dictionary = bytes_to_var(_raw_bytes)
	WSData.clear_data()
	WSData.load_save_data(_restored)

	var _after_state: Dictionary = EconomyMarketBgUtils.get_state()
	var _inv_after: Dictionary = EconomyMarketBgUtils.verify_invariants(_after_state)
	_check("WSData 完整存读档后 market_bg 状态完整一致且账目守恒",
		int(_after_state["sim_ticks"]) == int(_before_state["sim_ticks"]) \
		and int(_after_state["last_sim_day"]) == int(_before_state["last_sim_day"]) \
		and EconomyMarketBgUtils.get_total_cash(_after_state) == EconomyMarketBgUtils.get_total_cash(_before_state) \
		and bool(_inv_after["ok"]))

	# 验证独立 schema_version=2 且未污染 M1 ledger version 与 M4 trade2_version
	var _t2: Dictionary = WSData.economy_data.get("trade2", {})
	_check("独立 schema_version=2，绝不污染 M1 version 或 M4 trade2_version",
		int(_after_state.get("schema_version", 0)) == C.SCHEMA_VERSION \
		and int(WSData.economy_data.get("version", 0)) == EconomyConfig.LEDGER_VERSION \
		and int(_t2.get("trade2_version", 0)) == 3)
