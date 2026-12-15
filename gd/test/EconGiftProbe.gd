# 经营支柱 第四轮: 匀粮的数值探针（200 天）
#
# 只读跑真实逻辑，不改生产代码。回答一个问题：
#   村里余粮（city_data.excess_goods）本来是怎么长起来的，匀一次粮给的 100 到底算多算少。
#
# 做法：把 MWVillage0001 的经济系统按天手推（停掉定时器，一天调一次 _one_turn()），
# 每 50 天记一次余粮；第 100 天真的走一次 give_gift()，核对：
#   - 余粮正好 +100（不多不少，也不被当天的经济循环抹掉）
#   - 钱和账本一分没动
#   - 同一个村 10 天内不能再匀
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconGiftProbe.tscn
#
# 环境变量：
#   ECON_GIFT_DAYS  跑多少天，默认 200
extends Node

const VILLAGE_CODE: String = "MWVillage0001"
const FOOD_UID: String = "food_0001"

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _village: MWLocationVillage = null
var _owner_code: String = ""
var _days: int = 200


func _ready() -> void:
	var _env_days: String = OS.get_environment("ECON_GIFT_DAYS")
	if _env_days != "" and int(_env_days) > 0:
		_days = int(_env_days)

	await _setup_world()
	if _mworld == null or _village == null:
		print("ECON_GIFT_PROBE 失败：大地图或村庄没起来")
		get_tree().quit(1)
		return

	_run()
	print("ECON_GIFT_PROBE pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
	else:
		_fail += 1
		print("  FAIL ", _name, "  ", _detail)


func _excess() -> float:
	return float(_village.city_data.get("excess_goods", 0.0))


# ------------------------------------------------------------------ 200 天

func _run() -> void:
	var _system = _village.economic_system_node
	_check("村庄有经济系统", _system != null)
	if _system == null:
		return
	# 经济回合由定时器驱动；这里不让帧跑，改成每天手推一次
	if _system.timer_node != null:
		_system.timer_node.stop()

	var _day_zero: float = _excess()
	print("\n---- 余粮起点 ----")
	print("  ", VILLAGE_CODE, " 第 0 天余粮 = ", int(_day_zero),
		"  人口 = ", int(_village.city_data.get("population_total", 0)),
		"  税率 = ", float(_village.city_data.get("tax_ratio", 0.0)))

	var _min_value: float = _day_zero
	var _max_value: float = _day_zero
	var _samples: Dictionary = {}
	var _plus_total: float = 0.0
	var _plus_days: int = 0
	var _minus_total: float = 0.0
	var _minus_count: int = 0
	var _gift_day: int = 100
	var _gift_day_end: float = 0.0
	var _gift_before: float = 0.0
	var _gift_after: float = 0.0
	var _money_before: int = 0
	var _ledger_before: int = 0
	var _relation_before: int = 0
	var _gift_result: Dictionary = {}
	var _units_before: int = 0

	for _day in range(1, _days + 1):
		WSData.system_counter = float(_day)

		if _day == _gift_day:
			# 匀粮前：给玩家放粮，记下钱 / 账本 / 关系的起点
			_add_food(3)
			_money_before = WSData.get_player_money()
			_ledger_before = EconomyUtils.get_ledger().size()
			_relation_before = LocationUtils.get_player_relation_value_int(_owner_code)
			_units_before = EconomyDistressUtils.get_player_food_units()
			_gift_before = _excess()
			_gift_result = EconomyDistressUtils.give_gift(VILLAGE_CODE)
			_gift_after = _excess()
			_check("第 %d 天匀粮成功" % _gift_day, bool(_gift_result.get("ok", false)), str(_gift_result))
			_check("余粮正好 +100", is_equal_approx(_gift_after - _gift_before, 100.0),
				"%f → %f" % [_gift_before, _gift_after])
			_check("钱一分没动", WSData.get_player_money() == _money_before,
				"%d → %d" % [_money_before, WSData.get_player_money()])
			_check("账本没多一条", EconomyUtils.get_ledger().size() == _ledger_before,
				"%d → %d" % [_ledger_before, EconomyUtils.get_ledger().size()])
			_check("所属城关系 +1",
				LocationUtils.get_player_relation_value_int(_owner_code) == _relation_before + 1,
				"%d → %d" % [_relation_before, LocationUtils.get_player_relation_value_int(_owner_code)])
			_check("同一天不能再匀",
				str(EconomyDistressUtils.give_gift(VILLAGE_CODE).get("reason", ""))
					== EconomyDistressConstants.REASON_COOLING)

		var _before_turn: float = _excess()
		_system._one_turn()
		var _value: float = _excess()
		var _delta: float = _value - _before_turn
		if _delta > 0.0:
			_plus_total += _delta
			_plus_days += 1
		elif _delta < 0.0:
			_minus_total -= _delta
			_minus_count += 1
		_min_value = minf(_min_value, _value)
		_max_value = maxf(_max_value, _value)
		if _day % 50 == 0 or _day == _days:
			_samples[_day] = _value
		if _day == _gift_day:
			_gift_day_end = _value

	print("\n---- 200 天余粮曲线（每 50 天）----")
	for _day in _samples.keys():
		print("  第 ", _day, " 天 = ", int(_samples[_day]))

	var _final: float = _excess()
	var _per_day: float = _plus_total / float(maxi(_plus_days, 1))
	print("\n---- 统计 ----")
	print("  余粮 起点 = ", int(_day_zero), "  终点 = ", int(_final),
		"  最低 = ", int(_min_value), "  最高 = ", int(_max_value))
	print("  ", _days, " 天里涨的日子 ", _plus_days, " 天，共涨 ", int(_plus_total),
		"  平均每个涨的日子 = ", "%.2f" % _per_day)
	print("  ", _days, " 天里降的日子 ", _minus_count, " 天，共降 ", int(_minus_total),
		"（村庄派商队把余粮运走）")
	print("  匀一次给的 100 ≈ ", "%.0f" % (100.0 / _per_day if _per_day > 0.0 else 0.0), " 天的产量")

	_check("余粮不会变成负数", _min_value >= 0.0, str(_min_value))
	var _size_max: float = float(_village.city_data.get("location_size_max", 0))
	_check("余粮不超过据点容量上限", _size_max <= 0.0 or _max_value <= _size_max,
		"%f > %f" % [_max_value, _size_max])
	_check("匀完当天跑完一轮，余粮没掉回匀之前", _gift_day_end > _gift_before,
		"匀前 " + str(_gift_before) + "  匀完 " + str(_gift_after) + "  当天结束 " + str(_gift_day_end))
	_check("余粮始终是有限数", is_finite(_final) and is_finite(_min_value) and is_finite(_max_value))
	_check("200 天后还在冷却之外（第 110 天可以再匀）",
		int(WSData.get_system_counter()) - EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE) >= 10,
		"上次 " + str(EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE)))
	_check("玩家粮扣掉了 5 份", EconomyDistressUtils.get_player_food_units() == _units_before - 5,
		"%d → %d" % [_units_before, EconomyDistressUtils.get_player_food_units()])


# ------------------------------------------------------------------ 搭世界

func _add_food(_count: int) -> void:
	var _goods: Array = WSData.get_player_goods()
	GoodsUtils.add_goods(_goods, FOOD_UID, _count)
	WSData.save_my_goods(GoodsUtils.organize_goods(_goods))
	_mworld.player_team_node.refresh_team_info(true)


func _setup_world() -> void:
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()

	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "测试"
	WSData.init_player(_character)

	var _scene_res = load("res://tscn/game/MWorldScene.tscn")
	if _scene_res == null:
		print("ECON_GIFT_PROBE 失败：MWorldScene.tscn 加载不了")
		return
	_mworld = _scene_res.instantiate()
	GlobalNode.mworld_scene = _mworld
	add_child(_mworld)
	_mworld.init({})
	await get_tree().process_frame
	await get_tree().process_frame
	_mworld.mw_clock_and_day_light_controller_node.stop()

	var _node = GlobalLocationData.get_location_node(VILLAGE_CODE)
	if _node is MWLocationVillage:
		_village = _node
		_owner_code = _village.master_location_name
	_check("找到村庄节点", _village != null, VILLAGE_CODE)
	_check("村庄挂着所属城", _owner_code != "", _owner_code)

	WSData.system_counter = 0.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.economy_data = {}
	var _money_now: int = WSData.get_player_money()
	if _money_now < 100000:
		WSData.update_money(100000 - _money_now, false)
