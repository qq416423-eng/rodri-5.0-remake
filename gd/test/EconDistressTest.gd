# 经营支柱 第四轮: 主动匀粮的实测
#
# 驱动真实逻辑：真实的 WSData、真实的据点数据、真实的大地图场景（MWorldScene）、
# 真实的村庄节点（MWLocationVillage）、真实的据点界面（LocationEnterInterface）、
# 真实的背包食物、真实的 get_save_data() / load_save_data()。
# 核对：
#   - 据点界面开在村庄上有「匀粮」按钮，开在城上没有
#   - 粮够：扣 5 份 = 500 点（整份先扣、最后一份只扣剩余点数、不多扣）
#   - 该村余粮 +100、所属城地点关系 +1、发一条绿色消息
#   - 钱不变、账本不记（这个功能不涉及钱）
#   - 粮不够：什么都不动，只提示
#   - 同村 10 天内第二次被拦，跨 10 天后又能匀
#   - 老存档：没有 village_gift 时当空字典；残留 village_distress 不影响；坏数据不崩
#   - 背包食物明细缺失的老数据先补齐再扣
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconDistressTest.tscn
extends Node


const VILLAGE_CODE: String = "MWVillage0001"
const FOOD_UID: String = "food_0001"
# 一次匀粮该扣的点数：5 份 × 100 点
const GIFT_POINTS: int = 500

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _village: MWLocationVillage = null
var _owner_city_code: String = ""


func _ready() -> void :
	_test_empty_data()
	_test_gift_numbers()

	await _setup_world()
	if _mworld == null:
		print("ECON_GIFT_TEST pass=", _pass, " fail=", _fail + 1)
		get_tree().quit(1)
		return

	_test_button_visible()
	_test_give_gift()
	_test_partial_unit()
	_test_not_enough_food()
	_test_cooling()
	_test_no_detail_food()
	_test_save_roundtrip()
	_test_old_save()

	print("ECON_GIFT_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 小工具

# 回到「什么都没匀过」的状态：只清匀粮记录和背包，不动钱和队伍
func _reset_gift(_day: int) -> void :
	WSData.economy_data = {}
	WSData.system_counter = float(_day)
	WSData.save_my_goods([])
	_clear_messages()
	_mworld.player_team_node.refresh_team_info(true)


func _clear_messages() -> void :
	GlobalMessageInterface.message_list.clear()
	GlobalMessageInterface.current_message_info = {}


# 把攒着的消息取出来并清空（匀粮的提示和成功消息都在这里）
func _take_messages() -> Array:
	var _list: Array = GlobalMessageInterface.message_list.duplicate(true)
	_clear_messages()
	return _list


func _find_message(_list: Array, _keyword: String) -> Dictionary:
	for _item in _list:
		if _item is Dictionary and str(_item.get("content", "")).contains(_keyword):
			return _item
	return {}


# 塞 _count 份整份食物（detail 由原版整理补齐）
func _add_food_items(_uid: String, _count: int) -> void :
	var _goods: Array = WSData.get_player_goods()
	GoodsUtils.add_goods(_goods, _uid, _count)
	WSData.save_my_goods(GoodsUtils.organize_goods(_goods))
	_mworld.player_team_node.refresh_team_info(true)


# 塞一条带自定义 detail 的食物（每份的消耗点数自己给），用来量「整份先扣 / 最后一份扣剩余」
func _set_food_detail(_uid: String, _consumption_list: Array) -> void :
	var _detail: Array = []
	for _points in _consumption_list:
		_detail.append({"consumption": int(_points), "shelf_life": 15})
	WSData.player_data["goods"] = [{
		"item": {"uid": _uid},
		"count": _consumption_list.size(),
		"detail": _detail,
	}]
	_mworld.player_team_node.refresh_team_info(true)


func _owner_relation() -> int:
	return LocationUtils.get_player_relation_value_int(_owner_city_code)


func _set_owner_relation(_value: float) -> void :
	var _data: Dictionary = LocationUtils.get_location_data(_owner_city_code)
	if not _data.is_empty():
		_data["player_relation_value"] = _value


func _owner_relation_float() -> float:
	var _data: Dictionary = LocationUtils.get_location_data(_owner_city_code)
	return float(_data.get("player_relation_value", 0.0))


func _village_excess_goods() -> float:
	return float(_village.city_data.get("excess_goods", 0.0))


# ------------------------------------------------------------------ 1. 空数据

func _test_empty_data() -> void :
	WSData.clear_data()
	WSData.economy_data = {}
	WSData.system_counter = 100.0
	_check("没有匀粮记录时是空字典",
		EconomyDistressUtils.get_gift_dict() is Dictionary and EconomyDistressUtils.get_gift_dict().is_empty())
	_check("没匀过的村上次匀粮的天是 -1", EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE) == -1)
	_check("没匀过的村不在冷却", not EconomyDistressUtils.is_gift_cooling(VILLAGE_CODE))


func _test_gift_numbers() -> void :
	_check("一次匀 5 份粮", EconomyDistressConstants.GIFT_FOOD_UNITS == 5)
	_check("5 份 = 500 点消耗", EconomyDistressUtils.get_gift_food_points() == GIFT_POINTS,
		"实际 " + str(EconomyDistressUtils.get_gift_food_points()))
	_check("1 份 = 100 点消耗", EconomyDistressConstants.FOOD_POINTS_PER_UNIT == 100)
	_check("余粮 +100", EconomyDistressConstants.GIFT_EXCESS_GOODS == 100)
	_check("关系 +1", is_equal_approx(EconomyDistressConstants.GIFT_RELATION_DELTA, 1.0))
	_check("冷却 10 天", EconomyDistressConstants.GIFT_COOLDOWN_DAYS == 10)


# ------------------------------------------------------------------ 搭一个真实的大地图

func _setup_world() -> void :
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()

	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "测试"
	WSData.init_player(_character)
	_check("玩家队伍已创建", WSData.player_data.has("team") and WSData.player_data.has("money"))

	var _scene_res = load("res://tscn/game/MWorldScene.tscn")
	if _scene_res == null:
		_check("大地图场景能加载", false)
		return
	_check("大地图场景能加载", true)

	_mworld = _scene_res.instantiate()
	GlobalNode.mworld_scene = _mworld
	add_child(_mworld)
	_mworld.init({})
	await get_tree().process_frame
	await get_tree().process_frame
	_mworld.mw_clock_and_day_light_controller_node.stop()

	for _index in range(5):
		WSData.player_data.team.append(_make_soldier())
	WSData.refresh_wages()
	_mworld.player_team_node.refresh_team_info(true)
	var _hero: Dictionary = SoldierUtils.get_player_hero_json()
	if not _hero.has("reputation_value"):
		_hero["reputation_value"] = 0

	WSData.system_counter = 100.0
	WSData.last_wage_date_counter = 100.0
	WSData.unpaid_wages = 0
	var _money_now: int = WSData.get_player_money()
	if _money_now < 100000:
		WSData.update_money(100000 - _money_now, false)
	WSData.economy_data = {}
	EconomyTrackUtils.clear_all_targets()

	var _node = GlobalLocationData.get_location_node(VILLAGE_CODE)
	if _node is MWLocationVillage:
		_village = _node
		_owner_city_code = _village.master_location_name
	_check("找到村庄节点", _village != null, VILLAGE_CODE)
	_check("村庄挂着所属城", _owner_city_code != "", _owner_city_code)


func _make_soldier() -> Dictionary:
	return {
		"uid": "regular_soldier_0039",
		"htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
		"living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
	}


# ------------------------------------------------------------------ 2. 按钮

func _test_button_visible() -> void :
	var _enter = _mworld.location_enter_interface_node
	if _enter == null:
		_check("找得到据点界面", false)
		return
	_enter.init(_village)
	_enter.show()
	_check("村庄据点的界面里有匀粮按钮", _enter.gift_button_node != null)
	if _enter.gift_button_node == null:
		return
	_check("村庄据点上匀粮按钮显示", _enter.gift_button_node.visible)
	_check("按钮文字是「匀粮」",
		str(_enter.gift_button_node.content) == EconomyDistressConstants.BTN_GIFT,
		"实际 " + str(_enter.gift_button_node.content))
	_check("按钮用的是和布告栏同一个按钮场景",
		_enter.gift_button_node.get_script() == _enter.bounty_button_node.get_script())
	_check("按钮和布告栏按钮同一列、在它正上方",
		is_equal_approx(_enter.gift_button_node.position.x, _enter.bounty_button_node.position.x)
		and _enter.gift_button_node.position.y < _enter.bounty_button_node.position.y,
		"匀粮 " + str(_enter.gift_button_node.position) + " 布告栏 " + str(_enter.bounty_button_node.position))

	# 换到城上：不显示
	var _city_node = GlobalLocationData.get_location_node(_owner_city_code)
	_check("找得到所属城节点", _city_node != null, _owner_city_code)
	if _city_node != null:
		_enter.init(_city_node)
		_check("非村庄据点不显示匀粮按钮", not _enter.gift_button_node.visible)
		_enter.init(_village)
		_check("回到村庄又显示", _enter.gift_button_node.visible)


# ------------------------------------------------------------------ 3. 粮够时匀粮

func _test_give_gift() -> void :
	_reset_gift(100)
	_set_owner_relation(0.0)
	_add_food_items(FOOD_UID, 2)
	var _points_before: int = EconomyDistressUtils.get_player_food_points()
	var _units_before: int = EconomyDistressUtils.get_player_food_units()
	var _excess_before: float = _village_excess_goods()
	var _relation_before: float = _owner_relation_float()
	var _money_before: int = WSData.get_player_money()
	var _accum_before: Dictionary = EconomyUtils.get_economy_data()["accum"].duplicate(true)

	var _result: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_check("粮够时匀得出去", bool(_result.get("ok", false)), str(_result))
	_check("成功时 reason 是 ok",
		str(_result.get("reason", "")) == EconomyDistressConstants.REASON_OK, str(_result))

	var _points_after: int = EconomyDistressUtils.get_player_food_points()
	_check("正好扣 500 点（5 份）", _points_before - _points_after == GIFT_POINTS,
		"前 " + str(_points_before) + " 后 " + str(_points_after))
	_check("背包份数正好少 5 份",
		_units_before - EconomyDistressUtils.get_player_food_units() == 5,
		"前 " + str(_units_before) + " 后 " + str(EconomyDistressUtils.get_player_food_units()))

	_check("该村余粮 +100", is_equal_approx(_village_excess_goods() - _excess_before, 100.0),
		"前 " + str(_excess_before) + " 后 " + str(_village_excess_goods()))
	_check("所属城地点关系 +1", is_equal_approx(_owner_relation_float() - _relation_before, 1.0),
		"前 " + str(_relation_before) + " 后 " + str(_owner_relation_float()))

	var _messages: Array = _take_messages()
	var _msg: Dictionary = _find_message(_messages, "匀出")
	_check("发了一条「你匀出 N 份粮」的消息", not _msg.is_empty(), str(_messages))
	_check("消息是绿色的",
		_msg.get("color", null) == CommonConstants.COLOR_ENUM.GREEN, str(_msg))
	_check("消息里带村名",
		str(_msg.get("content", "")).contains(EconomyDistressUtils.get_village_name(VILLAGE_CODE)),
		str(_msg.get("content", "")))
	# 城名和 +1 不塞进这条（消息框两行放不下），由原版的地点关系消息自己报
	var _relation_msg: Dictionary = _find_message(_messages,
		LocationUtils.get_location_name_by_location_code(_owner_city_code))
	_check("另有一条消息报所属城关系", not _relation_msg.is_empty(), str(_messages))

	_check("钱没变（这功能不涉及钱）", WSData.get_player_money() == _money_before)
	_check("账本没记（accum 一点没动）",
		EconomyUtils.get_economy_data()["accum"] == _accum_before,
		str(EconomyUtils.get_economy_data()["accum"]))
	_check("记下了今天", EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE) == 100,
		"实际 " + str(EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE)))


# ------------------------------------------------------------------ 4. 整份先扣、最后一份只扣剩余

func _test_partial_unit() -> void :
	_reset_gift(100)
	# 3 份、每份 300 点 = 900 点 = 9 份粮；匀 500 点应该是
	# 「整份扣掉 1 份（300）+ 最后一份只扣剩下的 200，留 100」
	_set_food_detail(FOOD_UID, [300, 300, 300])
	var _points_before: int = EconomyDistressUtils.get_player_food_points()
	_check("自定义明细算进份数", _points_before == 900, "实际 " + str(_points_before))

	var _result: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_check("自定义明细也能匀", bool(_result.get("ok", false)), str(_result))

	var _points_after: int = EconomyDistressUtils.get_player_food_points()
	_check("正好扣 500 点，不多扣", _points_before - _points_after == GIFT_POINTS,
		"前 " + str(_points_before) + " 后 " + str(_points_after))

	var _goods: Array = WSData.get_player_goods()
	_check("只剩一条食物记录", _goods.size() == 1, "实际 " + str(_goods.size()))
	if _goods.size() == 1:
		var _entry: Dictionary = _goods[0]
		var _detail: Array = _entry.get("detail", [])
		_check("整份扣掉了 1 份，剩 2 份", int(_entry.get("count", 0)) == 2,
			"实际 " + str(_entry.get("count", 0)))
		_check("明细条数和份数对得上", _detail.size() == int(_entry.get("count", 0)))
		var _left: Array = []
		for _item in _detail:
			_left.append(int(_item.get("consumption", 0)))
		_left.sort()
		_check("最后一份只扣剩余点数（留下 300 和 100）", _left == [100, 300], str(_left))
	_check("背包份数从 9 份变 4 份", EconomyDistressUtils.get_player_food_units() == 4,
		"实际 " + str(EconomyDistressUtils.get_player_food_units()))


# ------------------------------------------------------------------ 5. 粮不够

func _test_not_enough_food() -> void :
	_reset_gift(100)
	_set_owner_relation(0.0)
	# 4 份粮（400 点）不够 5 份
	_set_food_detail(FOOD_UID, [200, 200])
	var _points_before: int = EconomyDistressUtils.get_player_food_points()
	var _excess_before: float = _village_excess_goods()
	var _relation_before: float = _owner_relation_float()

	var _result: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_check("粮不够时匀不了", not bool(_result.get("ok", true)), str(_result))
	_check("粮不够时 reason 是 not_enough_food",
		str(_result.get("reason", "")) == EconomyDistressConstants.REASON_NOT_ENOUGH_FOOD, str(_result))
	_check("粮不够时一点粮都没扣", EconomyDistressUtils.get_player_food_points() == _points_before,
		"前 " + str(_points_before) + " 后 " + str(EconomyDistressUtils.get_player_food_points()))
	_check("粮不够时余粮不变", is_equal_approx(_village_excess_goods(), _excess_before))
	_check("粮不够时关系不变", is_equal_approx(_owner_relation_float(), _relation_before))
	_check("粮不够时不记冷却", EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE) == -1)

	var _messages: Array = _take_messages()
	var _msg: Dictionary = _find_message(_messages, "匀不出来")
	_check("粮不够时提示「你的粮不够 5 份，匀不出来」",
		str(_msg.get("content", "")) == "你的粮不够 5 份，匀不出来", str(_messages))

	# 正好 5 份（500 点）可以匀
	_set_food_detail(FOOD_UID, [500])
	var _ok: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_check("正好 5 份就能匀", bool(_ok.get("ok", false)), str(_ok))
	_check("正好 5 份匀完粮归零", EconomyDistressUtils.get_player_food_points() == 0,
		"实际 " + str(EconomyDistressUtils.get_player_food_points()))


# ------------------------------------------------------------------ 6. 冷却

func _test_cooling() -> void :
	_reset_gift(100)
	_set_owner_relation(0.0)
	_add_food_items(FOOD_UID, 3)
	_check("第一次能匀", bool(EconomyDistressUtils.give_gift(VILLAGE_CODE).get("ok", false)))
	_take_messages()

	var _points_after_first: int = EconomyDistressUtils.get_player_food_points()
	var _excess_after_first: float = _village_excess_goods()

	# 同一天再点
	WSData.system_counter = 100.0
	var _second: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_check("同一天第二次被拦", not bool(_second.get("ok", true)), str(_second))
	_check("冷却中 reason 是 cooling",
		str(_second.get("reason", "")) == EconomyDistressConstants.REASON_COOLING, str(_second))
	_check("冷却中不扣粮", EconomyDistressUtils.get_player_food_points() == _points_after_first)
	_check("冷却中余粮不变", is_equal_approx(_village_excess_goods(), _excess_after_first))
	var _messages: Array = _take_messages()
	var _msg: Dictionary = _find_message(_messages, "刚匀过粮")
	_check("冷却中提示「[村名] 刚匀过粮，过几天再来」",
		str(_msg.get("content", "")) == EconomyDistressUtils.get_village_name(VILLAGE_CODE) + " 刚匀过粮，过几天再来"
		or str(_msg.get("content", "")) == "[" + EconomyDistressUtils.get_village_name(VILLAGE_CODE) + "] 刚匀过粮，过几天再来",
		str(_messages))

	# 第 109 天（差 1 天）还在冷却
	WSData.system_counter = 109.0
	_check("第 109 天还在冷却", EconomyDistressUtils.is_gift_cooling(VILLAGE_CODE))
	_check("第 109 天匀不了", not bool(EconomyDistressUtils.give_gift(VILLAGE_CODE).get("ok", true)))
	_take_messages()

	# 第 110 天（满 10 天）又能匀
	WSData.system_counter = 110.0
	_check("跨 10 天后不再冷却", not EconomyDistressUtils.is_gift_cooling(VILLAGE_CODE))
	var _third: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_check("跨 10 天后又能匀", bool(_third.get("ok", false)), str(_third))
	_check("这次记的是第 110 天", EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE) == 110,
		"实际 " + str(EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE)))
	_take_messages()


# ------------------------------------------------------------------ 7. 老数据缺明细

func _test_no_detail_food() -> void :
	_reset_gift(100)
	_set_owner_relation(0.0)
	# 直接塞一条没有 detail 的老格式食物，绕过原版整理
	WSData.player_data["goods"] = [{"item": {"uid": FOOD_UID}, "count": 3}]
	var _points_before: int = EconomyDistressUtils.get_player_food_points()
	_check("老格式食物也算进份数", _points_before >= GIFT_POINTS, "实际 " + str(_points_before))

	var _result: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_check("老格式食物也能匀", bool(_result.get("ok", false)), str(_result))
	_check("老格式食物真的扣了 500 点",
		_points_before - EconomyDistressUtils.get_player_food_points() == GIFT_POINTS,
		"前 " + str(_points_before) + " 后 " + str(EconomyDistressUtils.get_player_food_points()))
	_check("扣完明细补齐了",
		(WSData.get_player_goods()[0].get("detail") is Array)
		and WSData.get_player_goods()[0]["detail"].size() == int(WSData.get_player_goods()[0].get("count", 0)),
		str(WSData.get_player_goods()))


# ------------------------------------------------------------------ 8. 存档往返

func _test_save_roundtrip() -> void :
	_reset_gift(100)
	_add_food_items(FOOD_UID, 2)
	EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_take_messages()

	var _save: Dictionary = WSData.get_save_data()
	var _saved_economy = _save.get("economy_data", {})
	_check("存档里有 village_gift", _saved_economy.get(EconomyDistressConstants.KEY_VILLAGE_GIFT) is Dictionary)
	_check("存档里记着这个村",
		_saved_economy.get(EconomyDistressConstants.KEY_VILLAGE_GIFT, {}).has(VILLAGE_CODE),
		str(_saved_economy.get(EconomyDistressConstants.KEY_VILLAGE_GIFT, {})))

	WSData.economy_data = {}
	_check("清空后没有匀粮记录", EconomyDistressUtils.get_gift_dict().is_empty())
	WSData.load_save_data(_save)
	_check("读档后匀粮记录还在", EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE) == 100,
		"实际 " + str(EconomyDistressUtils.get_last_gift_day(VILLAGE_CODE)))
	_check("读档后还在冷却", EconomyDistressUtils.is_gift_cooling(VILLAGE_CODE))
	_take_messages()


# ------------------------------------------------------------------ 9. 老存档

func _test_old_save() -> void :
	_reset_gift(100)
	var _save: Dictionary = WSData.get_save_data()
	_save.erase("economy_data")
	WSData.load_save_data(_save)
	_check("老存档（没有 economy_data）读取不崩", WSData.economy_data is Dictionary)
	_check("老存档没有 village_gift 时当空字典",
		EconomyDistressUtils.get_gift_dict() is Dictionary and EconomyDistressUtils.get_gift_dict().is_empty())
	_check("老存档里没匀过、不在冷却", not EconomyDistressUtils.is_gift_cooling(VILLAGE_CODE))

	# 老存档残留 village_distress（第三轮的键）：直接忽略，不影响匀粮
	var _save2: Dictionary = WSData.get_save_data()
	_save2["economy_data"] = {
		"version": 1, "accum": {}, "ledger": [],
		"village_distress": {VILLAGE_CODE: {"status": "famine", "team_uid": "old_team", "deadline_day": 90}},
	}
	WSData.load_save_data(_save2)
	_check("残留 village_distress 不崩", WSData.economy_data is Dictionary)
	_check("残留 village_distress 不算匀粮记录",
		not EconomyDistressUtils.get_gift_dict().has(VILLAGE_CODE))
	_check("残留 village_distress 不在冷却", not EconomyDistressUtils.is_gift_cooling(VILLAGE_CODE))
	_set_owner_relation(0.0)
	_add_food_items(FOOD_UID, 1)
	var _result: Dictionary = EconomyDistressUtils.give_gift(VILLAGE_CODE)
	_check("有残留 village_distress 时照常能匀", bool(_result.get("ok", false)), str(_result))
	_take_messages()

	# village_gift 是坏数据
	var _save3: Dictionary = WSData.get_save_data()
	_save3["economy_data"] = {"version": 1, EconomyDistressConstants.KEY_VILLAGE_GIFT: "坏数据"}
	WSData.load_save_data(_save3)
	_check("village_gift 是坏数据时读成空字典，不崩",
		EconomyDistressUtils.get_gift_dict() is Dictionary and EconomyDistressUtils.get_gift_dict().is_empty())

	# 空村庄代码：不崩、不扣粮
	_reset_gift(100)
	_add_food_items(FOOD_UID, 1)
	var _points_before: int = EconomyDistressUtils.get_player_food_points()
	var _empty: Dictionary = EconomyDistressUtils.give_gift("")
	_check("空村庄代码匀不了也不崩", not bool(_empty.get("ok", true)), str(_empty))
	_check("空村庄代码一点粮都没扣", EconomyDistressUtils.get_player_food_points() == _points_before)
