# 经营支柱 M7 第 1 步: 派遣数据层 + 每日钩子 自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconDispatchTest.tscn
#
# 用真实的 WSData、真实的据点数据、真实的大地图（MWorldScene，城 / 村的坐标要它才有）、
# 真实的分队节点（MWTeamVillager，由 MWorldScene.create_team 建），不用假字典代替游戏数据。
# 覆盖（任务书第 1 步的断言）：
#   1. 老存档（三个键都没有）不崩，默认空
#   2. 押运赏金 60 / 180 / 600；期限 = EconomyOrderUtils.make_due_days(路程)
#   3. 8 条拦截说明各出现一次
#   4. 派出后 behavior_data 中心 = 目标点、半径 450、no_attack_lords 为真、ai_task 为空
#   5. 守店：到店 5 天取消付 100；20 天付 400；一天没到付 0
#   6. 周期上限：同周期付满 800 后再付为 0；跨到下一周期后清零
#   7. 累计胜场（等级 2、计数 3 → 8）；清剿按「打掉一伙算 1 场」，3 伙依次被灭 = 450
#   8. 节点消失：押运 0、守店按天数、清剿不补付；英雄还带 is_appointed_leader 发「不见了」
#   9. economy_data 写出再读回，记录还在
extends Node


const SOLDIER_UID: String = "regular_soldier_0039"
# 最弱的兵种：1 星沙鲁克民兵，战力 12（第 4 步最弱探针实测的前 8 名里排第一）
const WEAK_SOLDIER_UID: String = "regular_soldier_0030"
const SQUAD_SOLDIER_COUNT: int = 8
# 分队长：用玩家自己的英雄，保证 GlobalSoldierInfo 里一定有这个人（分队要建头像）
const SQUAD_HERO_UID: String = CreateCharacterConstants.PLAYER_HERO_CODE

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _city_code_list: Array = []
var _village_code_list: Array = []
var _squad_uid: String = ""
var _squad_node = null


func _ready() -> void :
	await _setup_world()
	if _mworld == null:
		print("ECON_DISPATCH_TEST pass=", _pass, " fail=", _fail + 1)
		get_tree().quit(1)
		return

	_test_old_save()
	_test_numbers()
	_test_block_reasons()
	_test_start_escort()
	_test_escort_settle()
	_test_guard()
	_test_period_cap()
	_test_clear_wins()
	_test_clear_power_check()
	_test_node_lost()
	_test_save_roundtrip()

	print("ECON_DISPATCH_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
	if _ok:
		_pass += 1
		print("  PASS ", _name)
	else:
		_fail += 1
		printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 环境

func _setup_world() -> void :
	WSData.clear_data()
	WSLocationData.init_data()
	GlobalEventData.reset()
	GlobalNpcTeamData.reset()

	var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
	_character["name"] = "测试"
	WSData.init_player(_character)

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

	# 停掉世界时钟，改由测试手动推进（不要 stop() 整棵树，队伍状态机要走）
	_mworld.mw_clock_and_day_light_controller_node.stop()

	for _location_code in LocationUtils.get_location_code_list_by_type(
			LocationConstants.LOCATION_TYPE_ENUM.CITY
	):
		if GlobalLocationData.get_location_point(_location_code) != Vector2.ZERO:
			_city_code_list.append(_location_code)
	for _location_code in LocationUtils.get_location_code_list_by_type(
			LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
	):
		if GlobalLocationData.get_location_point(_location_code) != Vector2.ZERO:
			_village_code_list.append(_location_code)
	_check("找到城", _city_code_list.size() >= 4, "实际 " + str(_city_code_list.size()))
	_check("找到村", _village_code_list.size() >= 1, "实际 " + str(_village_code_list.size()))


# 每次测一件事之前把差事数据和钱恢复到干净状态
func _reset_dispatch_data(_money: int = 100000) -> void :
	WSData.player_data.money = _money
	WSData.economy_data = {}
	WSData.system_counter = 1.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	# 小商人执照：押运的门槛
	WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 1, "bought_day": 0}


func _create_squad(
	_position: Vector2, _soldier_count: int = SQUAD_SOLDIER_COUNT,
	_soldier_uid: String = SOLDIER_UID
) -> void:
	_free_squad()

	var _hero_json: Dictionary = {
		"uid": SQUAD_HERO_UID,
		"htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
	}
	for _member in WSData.player_data.team:
		if _member is Dictionary and str(_member.get("uid", "")) == SQUAD_HERO_UID:
			_hero_json = _member.duplicate(true)
			break

	var _team_list: Array = [_hero_json]
	for _index in range(_soldier_count):
		_team_list.append({
			"uid": _soldier_uid,
			"htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
		})

	var _json: Dictionary = {
		"team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
		"position": _position,
		"behavior_data": {
			"patrol_origin_position": _position,
			"patrol_radius": 150.0,
			"move_distance_interval": [30, 80],
		},
		"money": 100,
		"goods": [],
		"team": _team_list,
		"origin_location_code": "",
		"belong_country": "",
		"ignore_food_consume": true,
		"current_food_morale": 20,
		"food_stock_value": 100,
		"leader_uid": SQUAD_HERO_UID,
		"team_name": "测试分队",
		"appointed_leader_uid": SQUAD_HERO_UID,
		"looting_level": 1,
		"battle_win_count": 0,
	}
	_mworld.create_team(_json)
	_squad_uid = str(_json.get("uid", ""))
	_squad_node = WSData.get_team_node(_squad_uid)


func _free_squad() -> void :
	if _squad_node != null and is_instance_valid(_squad_node):
		_squad_node.queue_free()
	_squad_node = null
	_squad_uid = ""


# 把分队挪到某个据点（每天结算前调一次，避免队伍自己走动影响判定）
func _move_squad_to(_location_code: String) -> void :
	if _squad_node == null or not is_instance_valid(_squad_node):
		return
	_squad_node.global_position = GlobalLocationData.get_location_point(_location_code)


func _set_day(_day: int) -> void :
	WSData.system_counter = float(_day)


func _pass_day(_day: int, _location_code: String = "") -> void :
	_set_day(_day)
	if _location_code != "":
		_move_squad_to(_location_code)
	EconomyDispatchUtils.on_day_pass()


func _count_message(_keyword: String) -> int:
	var _count: int = 0
	for _info in GlobalMessageInterface.message_list:
		if _info is Dictionary and str(_info.get("content", "")).contains(_keyword):
			_count += 1
	return _count


func _first_city_code() -> String:
	return str(_city_code_list[0]) if not _city_code_list.is_empty() else ""


func _find_city_with_shop() -> String:
	for _location_code: String in _city_code_list:
		if EconomyShopUtils.has_shop(_location_code):
			return _location_code
	return ""


# 离某座城最远的另一座城（「一天没到」要用：距离 > 450，且不是货铺那座城）
func _away_city_code(_shop_code: String) -> String:
	var _origin: Vector2 = GlobalLocationData.get_location_point(_shop_code)
	var _result: String = ""
	var _best_distance: float = -1.0
	for _location_code: String in _city_code_list:
		if _location_code == _shop_code:
			continue
		var _distance: float = _origin.distance_to(
				GlobalLocationData.get_location_point(_location_code)
		)
		if _distance > _best_distance:
			_best_distance = _distance
			_result = _location_code
	return _result
# 租一家货铺（守店要用）。返回城代码，租不到返回空串
func _rent_any_shop() -> String:
	for _location_code: String in _city_code_list:
		if EconomyShopUtils.has_shop(_location_code):
			return _location_code
		var _result: Dictionary = EconomyShopUtils.rent(_location_code)
		if bool(_result.get("ok", false)):
			return _location_code
	return ""


func _add_fake_dispatch(_hero_uid: String, _kind: String) -> void:
	EconomyDispatchUtils.get_dispatch_list().append({
		EconomyDispatchConstants.FIELD_ID: 9000,
		EconomyDispatchConstants.FIELD_KIND: _kind,
		EconomyDispatchConstants.FIELD_HERO_UID: _hero_uid,
		EconomyDispatchConstants.FIELD_TEAM_UID: "fake_team",
		EconomyDispatchConstants.FIELD_LOCATION_CODE: _first_city_code(),
		EconomyDispatchConstants.FIELD_GANG_TEAM_UID: "",
		EconomyDispatchConstants.FIELD_START_DAY: 1,
		EconomyDispatchConstants.FIELD_DUE_DAY: 20,
		EconomyDispatchConstants.FIELD_TRAVEL_DAYS: 3,
		EconomyDispatchConstants.FIELD_REWARD: 180,
		EconomyDispatchConstants.FIELD_WINS_AT_START: 0,
		EconomyDispatchConstants.FIELD_WINS_PAID: 0,
		EconomyDispatchConstants.FIELD_GUARD_DAYS: 0,
		EconomyDispatchConstants.FIELD_STATUS: EconomyDispatchConstants.STATUS_ACTIVE,
		EconomyDispatchConstants.FIELD_SETTLED_DAY: 0,
		EconomyDispatchConstants.FIELD_PAID: 0,
	})


# ------------------------------------------------------------------ 1. 老存档

func _test_old_save() -> void :
	_reset_dispatch_data()
	WSData.economy_data = {}

	_check(
		"老存档：dispatches 读成空数组",
		EconomyDispatchUtils.get_dispatch_list() is Array \
				and EconomyDispatchUtils.get_dispatch_list().is_empty()
	)
	_check("老存档：没有进行中的差事", not EconomyDispatchUtils.has_active_dispatch())
	_check("老存档：追踪行是空串", EconomyDispatchUtils.get_track_row_text() == "")
	_check("老存档：状态台词是空串", EconomyDispatchUtils.get_status_text(SQUAD_HERO_UID) == "")
	_check("老存档：本周期已付是 0", EconomyDispatchUtils.get_period_paid() == 0)
	_check("老存档：三个键都懒初始化了",
		WSData.economy_data.has(EconomyDispatchConstants.KEY_DISPATCHES) \
				and WSData.economy_data.has(EconomyDispatchConstants.KEY_PERIOD))
	_check("老存档：没有差事时 on_day_pass 不崩", _call_on_day_pass_safely())


func _call_on_day_pass_safely() -> bool:
	EconomyDispatchUtils.on_day_pass()
	return true


# ------------------------------------------------------------------ 2. 押运赏金和期限

func _test_numbers() -> void :
	_check("押运赏金：路程 1 天 = 60", EconomyDispatchUtils.get_escort_reward(1) == 60,
		str(EconomyDispatchUtils.get_escort_reward(1)))
	_check("押运赏金：路程 3 天 = 180", EconomyDispatchUtils.get_escort_reward(3) == 180,
		str(EconomyDispatchUtils.get_escort_reward(3)))
	_check("押运赏金：路程 15 天 = 600（封顶）",
		EconomyDispatchUtils.get_escort_reward(15) == 600,
		str(EconomyDispatchUtils.get_escort_reward(15)))
	_check("押运期限：3 天路程 = 14 天",
		EconomyOrderUtils.make_due_days(3) == 14, str(EconomyOrderUtils.make_due_days(3)))
	_check("押运期限：1 天路程 = 12 天（下限）",
		EconomyOrderUtils.make_due_days(1) == 12, str(EconomyOrderUtils.make_due_days(1)))


# 第 4 步的清剿模块：临时关掉 / 打开它的脚本缓存，用来测「没合进来」那条分支。
# 只动 EconomyDispatchUtils 自己的静态缓存，不碰任何游戏数据。
func _set_raid_module_loaded(_loaded: bool) -> void :
	EconomyDispatchUtils._raid_script_loaded = true
	EconomyDispatchUtils._raid_script = (
		load(EconomyDispatchConstants.RAID_UTILS_PATH) if _loaded else null
	)


# ------------------------------------------------------------------ 3. 八条拦截说明

func _test_block_reasons() -> void :
	_reset_dispatch_data()
	var _shop_code: String = _rent_any_shop()
	_check("租到一家货铺（守店要用）", _shop_code != "", "没有可租的城")
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	_check("分队建出来了", _squad_node != null, "create_team 没落出节点")

	var _reason_list: Array = []

	# 1) 已经有一支分队在办差事了（别的分队）
	_add_fake_dispatch("other_hero_uid", EconomyDispatchConstants.KIND_ESCORT)
	_reason_list.append(EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT
	))
	WSData.economy_data[EconomyDispatchConstants.KEY_DISPATCHES] = []

	# 2) 分队正在打仗
	_squad_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK)
	_reason_list.append(EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT
	))
	_squad_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.THINKING)

	# 3) 分队里有临时兵
	_squad_node.json["team"].append({
		"uid": SOLDIER_UID,
		"htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
		EconomyHireConstants.SOLDIER_FIELD_HIRE_ID: "econ_hire_fake",
	})
	_reason_list.append(EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT
	))
	_squad_node.json["team"].pop_back()

	# 4) 不足 5 人
	var _keep_list: Array = _squad_node.json["team"].slice(0, 3)
	var _full_list: Array = _squad_node.json["team"]
	_squad_node.json["team"] = _keep_list
	_reason_list.append(EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT
	))
	_squad_node.json["team"] = _full_list

	# 5) 没有小商人执照
	WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 0, "bought_day": 0}
	_reason_list.append(EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT
	))
	WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 1, "bought_day": 0}

	# 6) 附近没有可押运的城：暂时把所有据点坐标清掉
	var _saved_city_dic: Dictionary = GlobalLocationData.city_node_dic.duplicate()
	GlobalLocationData.city_node_dic.clear()
	_reason_list.append(EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT
	))
	GlobalLocationData.city_node_dic = _saved_city_dic

	# 7) 还没有货铺可以守：把货铺全退掉
	var _saved_shop_dic: Dictionary = WSData.economy_data.get(
		EconomyShopConstants.DATA_KEY_SHOPS, {}
	).duplicate(true)
	WSData.economy_data[EconomyShopConstants.DATA_KEY_SHOPS] = {}
	_reason_list.append(EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD
	))
	WSData.economy_data[EconomyShopConstants.DATA_KEY_SHOPS] = _saved_shop_dic

	# 8) 清剿还没开放（第 4 步的模块没合进来）
	# 第 4 步合进来以后模块默认是开的，这里临时把它关掉，测的仍是「没合进来」这条分支
	_set_raid_module_loaded(false)
	_reason_list.append(EconomyDispatchUtils.get_block_reason(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR
	))
	_set_raid_module_loaded(true)

	_check("拦了 8 条", _reason_list.size() == 8, str(_reason_list.size()))
	var _hit_count: int = 0
	for _text in EconomyDispatchTextConstants.BLOCK_TEXT_LIST:
		var _count: int = 0
		for _reason in _reason_list:
			if str(_reason) == str(_text):
				_count += 1
		if _count == 1:
			_hit_count += 1
		else:
			printerr("    说明出现 ", _count, " 次：", _text)
	_check("8 条拦截说明各出现一次", _hit_count == 8, "命中 " + str(_hit_count) + "/8")


# ------------------------------------------------------------------ 4. 派出押运

func _test_start_escort() -> void :
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))

	var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
	_check("押运有可选项", not _option_list.is_empty(), str(_option_list.size()))
	_check("押运最多 3 项", _option_list.size() <= EconomyDispatchConstants.OPTION_MAX,
		str(_option_list.size()))
	if _option_list.is_empty():
		return

	var _option: Dictionary = _option_list[0]
	_check("押运选项带城名", str(_option.get("name", "")) != "", str(_option))
	_check("押运选项带路程天数", int(_option.get("travel_days", 0)) >= 1, str(_option))
	_check(
		"押运选项文字 =「城名 · N 德里」",
		str(_option.get("text", "")) == StringUtils.replace(
			EconomyDispatchTextConstants.LIST_ESCORT,
			[_option.get("name", ""), _option.get("reward", 0)]
		),
		str(_option.get("text", ""))
	)

	var _location_code: String = str(_option.get("location_code", ""))
	var _result: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
	)
	_check("押运派出成功", bool(_result.get("ok", false)), str(_result))
	_check("派出去以后有进行中的差事", EconomyDispatchUtils.has_active_dispatch())

	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	_check(
		"差事种类对",
		str(_dispatch.get(EconomyDispatchConstants.FIELD_KIND, ""))
				== EconomyDispatchConstants.KIND_ESCORT
	)
	_check(
		"差事记的是这支分队",
		str(_dispatch.get(EconomyDispatchConstants.FIELD_TEAM_UID, "")) == _squad_uid
	)
	_check(
		"期限 = 出发日 + make_due_days(路程)",
		int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0))
				== 1 + EconomyOrderUtils.make_due_days(
						int(_dispatch.get(EconomyDispatchConstants.FIELD_TRAVEL_DAYS, 0))
				),
		str(_dispatch)
	)
	_check(
		"赏金锁定 = 60 × 路程（封顶 600）",
		int(_dispatch.get(EconomyDispatchConstants.FIELD_REWARD, 0))
				== EconomyDispatchUtils.get_escort_reward(
						int(_dispatch.get(EconomyDispatchConstants.FIELD_TRAVEL_DAYS, 0))
				)
	)

	var _behavior: Dictionary = _squad_node.json.get("behavior_data", {})
	_check(
		"behavior_data 中心 = 目标点",
		_behavior.get("patrol_origin_position", Vector2.ZERO)
				== GlobalLocationData.get_location_point(_location_code),
		str(_behavior.get("patrol_origin_position", Vector2.ZERO))
	)
	_check(
		"behavior_data 半径 = 450",
		is_equal_approx(float(_behavior.get("patrol_radius", 0.0)),
				EconomyDispatchConstants.ARRIVE_RADIUS),
		str(_behavior.get("patrol_radius", 0))
	)
	_check("behavior_data 不攻击领主", bool(_behavior.get("no_attack_lords", false)))
	_check("ai_task 清空", (_squad_node.json.get("ai_task", null) is Array)
			and _squad_node.json["ai_task"].is_empty())
	_check("跟随 / 补兵标记清掉了",
		not _behavior.has("appointed_state") and not _behavior.has("patrol_mode"))
	_check("出发消息发了", _count_message("的分队出发押运了") == 1,
		str(_count_message("的分队出发押运了")))
	# 分队里的英雄条目只有 uid / htype（没 name / title），昵称取到空串时必须回退到英雄表，
	# 否则消息会变成「 的分队出发押运了」（第 2 步实拍发现）。
	var _leader_name: String = EconomyDispatchUtils.get_leader_name(SQUAD_HERO_UID, _squad_node)
	_check("出发消息里的分队长名字不是空的", _leader_name != "", "[" + _leader_name + "]")
	_check("出发消息里带得出分队长名字",
		_count_message(_leader_name + " 的分队出发押运了") == 1,
		str(GlobalMessageInterface.message_list))
	_check("分队长名字 = 英雄表里的昵称",
		_leader_name == SoldierUtils.get_nickname_by_hero_uid(SQUAD_HERO_UID),
		_leader_name)

	# 追踪行和状态台词
	var _track_row: String = EconomyDispatchUtils.get_track_row_text()
	_check("追踪行 =「押运 → 城名 · 期限 N 天」",
		_track_row == StringUtils.replace(
			EconomyDispatchTextConstants.TRACK_ROW,
			[
				EconomyDispatchTextConstants.KIND_NAME_ESCORT,
				LocationUtils.get_location_name_by_location_code(_location_code),
				StringUtils.replace(EconomyTrackTextConstants.DAYS_LEFT,
						[int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0)) - 1]),
			]
		),
		_track_row)
	_check(
		"状态台词 =「我正在押运，期限 N 天。」",
		EconomyDispatchUtils.get_status_text(SQUAD_HERO_UID) == StringUtils.replace(
			EconomyDispatchTextConstants.TEXT_BUSY,
			[
				EconomyDispatchTextConstants.KIND_NAME_ESCORT,
				int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0)) - 1,
			]
		),
		EconomyDispatchUtils.get_status_text(SQUAD_HERO_UID)
	)

	# 有差事在身时别的分队派不出去
	_check(
		"别的分队派不出去（已经有差事）",
		EconomyDispatchUtils.get_block_reason("other_hero_uid",
				EconomyDispatchConstants.KIND_GUARD) == EconomyDispatchTextConstants.BLOCK_BUSY
	)


# ------------------------------------------------------------------ 5. 押运到城 / 到期作废

func _test_escort_settle() -> void :
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
	if _option_list.is_empty():
		_check("押运有可选项（结算用）", false)
		return
	var _location_code: String = str(_option_list[0].get("location_code", ""))
	var _result: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
	)
	if not bool(_result.get("ok", false)):
		_check("押运派出成功（结算用）", false, str(_result))
		return

	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	var _reward: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_REWARD, 0))
	var _money_before: int = WSData.get_player_money()

	# 分队还在半路：这天什么也不发生
	_set_day(2)
	_squad_node.global_position = GlobalLocationData.get_location_point(_first_city_code())
	EconomyDispatchUtils.on_day_pass()
	_check("没到城不付钱", WSData.get_player_money() == _money_before,
		str(WSData.get_player_money() - _money_before))
	_check("没到城差事还在", EconomyDispatchUtils.has_active_dispatch())

	# 走到城里：赏金到账、差事结束
	_pass_day(3, _location_code)
	_check("到城付了赏金", WSData.get_player_money() == _money_before + _reward,
		str(WSData.get_player_money() - _money_before) + " 预计 " + str(_reward))
	_check("到城后差事结束", not EconomyDispatchUtils.has_active_dispatch())
	_check(
		"差事状态是 done",
		str(_dispatch.get(EconomyDispatchConstants.FIELD_STATUS, ""))
				== EconomyDispatchConstants.STATUS_DONE
	)
	_check("到城消息发了", _count_message("押运到") == 1, str(_count_message("押运到")))
	_check(
		"赏金记进账本「其他收入」",
		int(EconomyUtils.get_economy_data()["accum"].get(
				EconomyConstants.CATEGORY_OTHER_INCOME, 0)) == _reward,
		str(EconomyUtils.get_economy_data()["accum"])
	)

	# 到期没到：作废，0 德里
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	_option_list = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
	_location_code = str(_option_list[0].get("location_code", ""))
	EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
	)
	var _fail_dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	var _due_day: int = int(_fail_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0))
	var _money_before_fail: int = WSData.get_player_money()
	# 一路待在原地，一直拖到期限那天
	for _day in range(2, _due_day + 1):
		_pass_day(_day, _first_city_code())
	_check("到期没到：0 德里", WSData.get_player_money() == _money_before_fail,
		str(WSData.get_player_money() - _money_before_fail))
	_check(
		"到期没到：状态 failed",
		str(_fail_dispatch.get(EconomyDispatchConstants.FIELD_STATUS, ""))
				== EconomyDispatchConstants.STATUS_FAILED
	)
	_check("到期没到：发了「货没押到」", _count_message("货没押到") == 1,
		str(_count_message("货没押到")))


# ------------------------------------------------------------------ 6. 守店

func _test_guard() -> void :
	_reset_dispatch_data()
	var _shop_code: String = _rent_any_shop()
	if _shop_code == "":
		_check("守店要有一家货铺", false)
		return
	_create_squad(GlobalLocationData.get_location_point(_shop_code))

	var _option_list: Array = EconomyDispatchUtils.get_guard_options(SQUAD_HERO_UID)
	_check("守店有可选项", not _option_list.is_empty(), str(_option_list.size()))
	_check(
		"守店选项文字 =「城名 · 400 德里」（守满期限的总数）",
		not _option_list.is_empty() and str(_option_list[0].get("text", "")) == StringUtils.replace(
			EconomyDispatchTextConstants.LIST_GUARD,
			[_option_list[0].get("name", ""),
					EconomyDispatchConstants.GUARD_REWARD_PER_DAY
							* EconomyDispatchConstants.GUARD_TERM_DAYS]
		),
		str(_option_list[0].get("text", "")) if not _option_list.is_empty() else ""
	)
	_check(
		"守店选项带守满期限的总数（400）",
		not _option_list.is_empty() and int(_option_list[0].get("reward", 0))
				== EconomyDispatchConstants.GUARD_REWARD_PER_DAY
						* EconomyDispatchConstants.GUARD_TERM_DAYS,
		str(_option_list[0].get("reward", 0)) if not _option_list.is_empty() else ""
	)
	_check("守店不需要执照",
		EconomyDispatchUtils.get_block_reason(SQUAD_HERO_UID,
				EconomyDispatchConstants.KIND_GUARD) == "")

	# 到店 5 天后取消：付 100
	var _result: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD, _shop_code
	)
	_check("守店派出成功", bool(_result.get("ok", false)), str(_result))
	for _day in range(2, 7):
		_pass_day(_day, _shop_code)
	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	_check("到店 5 天记了 5 天",
		int(_dispatch.get(EconomyDispatchConstants.FIELD_GUARD_DAYS, 0)) == 5,
		str(_dispatch.get(EconomyDispatchConstants.FIELD_GUARD_DAYS, 0)))
	var _money_before: int = WSData.get_player_money()
	var _cancel: Dictionary = EconomyDispatchUtils.cancel_dispatch(SQUAD_HERO_UID)
	_check("取消守店成功", bool(_cancel.get("ok", false)), str(_cancel))
	_check("到店 5 天取消付 100", int(_cancel.get("paid", 0)) == 100, str(_cancel.get("paid", 0)))
	_check("取消后钱到账 100", WSData.get_player_money() == _money_before + 100,
		str(WSData.get_player_money() - _money_before))
	_check("取消后差事结束", not EconomyDispatchUtils.has_active_dispatch())
	_check("取消后巡逻中心 = 分队当前位置",
		Vector2(_squad_node.json.get("behavior_data", {}).get(
				"patrol_origin_position", Vector2.ZERO)).distance_to(_squad_node.global_position) < 1.0,
		str(_squad_node.json.get("behavior_data", {}).get("patrol_origin_position")))

	# 守满 20 天：付 400
	_reset_dispatch_data()
	# _reset_dispatch_data() 会把 economy_data 清掉（货铺也在里面），所以每次都要重新租
	_shop_code = _rent_any_shop()
	if _shop_code == "":
		_check("守店要有一家货铺（守满 20 天用）", false)
		return
	_create_squad(GlobalLocationData.get_location_point(_shop_code))
	EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD, _shop_code
	)
	var _money_before_full: int = WSData.get_player_money()
	for _day in range(2, 22):
		_pass_day(_day, _shop_code)
	_check("守满 20 天付 400", WSData.get_player_money() == _money_before_full + 400,
		str(WSData.get_player_money() - _money_before_full))
	_check("守满 20 天后差事结束", not EconomyDispatchUtils.has_active_dispatch())
	_check("守店消息发了", _count_message("守店 20 天，领到 400 德里") == 1,
		str(_count_message("守店 20 天，领到 400 德里")))

	# 一天没到：付 0
	# 一天没到：付 0
	_reset_dispatch_data()
	_shop_code = _rent_any_shop()
	if _shop_code == "":
		_check("守店要有一家货铺（没到用）", false)
		return
	_create_squad(GlobalLocationData.get_location_point(_shop_code))
	EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD, _shop_code
	)
	var _money_before_none: int = WSData.get_player_money()
	var _away_code: String = _away_city_code(_shop_code)
	for _day in range(2, 22):
		_pass_day(_day, _away_code)
	_check("一天没到付 0", WSData.get_player_money() == _money_before_none,
		str(WSData.get_player_money() - _money_before_none))
	_check("一天没到发「守店没到」", _count_message("守店没到") == 1,
		str(_count_message("守店没到")))


# ------------------------------------------------------------------ 7. 周期上限

func _test_period_cap() -> void :
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	_set_day(1)

	# 同一个周期里反复派押运、每次都送到，直到付满 800
	var _attempt: int = 0
	var _day: int = 1
	# 同一天里反复派押运、每次都送到：天数不动，免得跨到下一个周期把上限清零
	while EconomyDispatchUtils.get_period_paid() < EconomyDispatchConstants.PERIOD_CAP \
			and _attempt < 40:
		_attempt += 1
		_set_day(_day)
		var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
		if _option_list.is_empty():
			break
		var _location_code: String = str(_option_list[0].get("location_code", ""))
		var _start: Dictionary = EconomyDispatchUtils.start_dispatch(
			SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
		)
		if not bool(_start.get("ok", false)):
			break
		_move_squad_to(_location_code)
		EconomyDispatchUtils.on_day_pass()

	_check("同周期付满了 800",
		EconomyDispatchUtils.get_period_paid() == EconomyDispatchConstants.PERIOD_CAP,
		str(EconomyDispatchUtils.get_period_paid()))

	# 付满以后再付：0
	_day += 1
	_set_day(_day)
	var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
	if not _option_list.is_empty():
		var _location_code: String = str(_option_list[0].get("location_code", ""))
		EconomyDispatchUtils.start_dispatch(
			SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
		)
		var _money_before: int = WSData.get_player_money()
		_move_squad_to(_location_code)
		EconomyDispatchUtils.on_day_pass()
		_check("付满 800 后再付为 0", WSData.get_player_money() == _money_before,
			str(WSData.get_player_money() - _money_before))
		_check("上限消息发了", _count_message("派遣收入已到上限 800 德里") >= 1,
			str(_count_message("派遣收入已到上限 800 德里")))
		_check("付满后差事照样结束", not EconomyDispatchUtils.has_active_dispatch())
	else:
		_check("付满 800 后再派一次（可选项还在）", false)

	# 跨到下一周期：清零
	_set_day(_day + 20)
	_check("跨周期后本周期已付清零", EconomyDispatchUtils.get_period_paid() == 0,
		str(EconomyDispatchUtils.get_period_paid()))


# ------------------------------------------------------------------ 8. 清剿胜场

func _test_clear_wins() -> void :
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	_squad_node.json["looting_level"] = 2
	_squad_node.json["battle_win_count"] = 3
	_check("累计胜场：等级 2、计数 3 → 8",
		EconomyDispatchUtils.get_wins_by_json(_squad_node.json) == 8,
		str(EconomyDispatchUtils.get_wins_by_json(_squad_node.json)))

	# 清剿模块没合进来：派不出去，说明是「清剿还没开放」
	# 第 4 步合进来以后模块默认是开的，这里临时把它关掉，测的仍是「没合进来」这条分支
	_set_raid_module_loaded(false)
	_check(
		"清剿没合进来时派不出去",
		EconomyDispatchUtils.get_block_reason(SQUAD_HERO_UID,
				EconomyDispatchConstants.KIND_CLEAR) == EconomyDispatchTextConstants.BLOCK_RAID_CLOSED
	)
	_check("清剿没合进来时没有可选的村",
		EconomyDispatchUtils.get_clear_options(SQUAD_HERO_UID).is_empty())
	_set_raid_module_loaded(true)
	_check("清剿模块在的时候有可选的村",
		not EconomyDispatchUtils.get_clear_options(SQUAD_HERO_UID).is_empty())

	# 清剿口径（胜场修正）：只认「打掉这一趟刷出来的那伙匪队」那一场。
	# 一伙匪最多算 1 场，打掉就刷下一伙（最多 3 伙），别的仗不算。
	# 这里用真模块刷真匪队，一伙一伙地打掉，验「3 伙依次被灭 → 450」。
	var _village_code: String = str(_village_code_list[0])
	var _spawn: Dictionary = EconomyDispatchRaidUtils.spawn_gang("1", _village_code)
	_check("数据层测试：匪队建出来", bool(_spawn.get("ok", false)), str(_spawn))
	var _gang_uid: String = str(_spawn.get("team_uid", ""))
	EconomyDispatchUtils.get_dispatch_list().append({
		EconomyDispatchConstants.FIELD_ID: 1,
		EconomyDispatchConstants.FIELD_KIND: EconomyDispatchConstants.KIND_CLEAR,
		EconomyDispatchConstants.FIELD_HERO_UID: SQUAD_HERO_UID,
		EconomyDispatchConstants.FIELD_TEAM_UID: _squad_uid,
		EconomyDispatchConstants.FIELD_LOCATION_CODE: _village_code,
		EconomyDispatchConstants.FIELD_GANG_TEAM_UID: _gang_uid,
		EconomyDispatchConstants.FIELD_START_DAY: 1,
		EconomyDispatchConstants.FIELD_DUE_DAY: 21,
		EconomyDispatchConstants.FIELD_TRAVEL_DAYS: 0,
		EconomyDispatchConstants.FIELD_REWARD: EconomyDispatchConstants.CLEAR_REWARD_PER_WIN,
		EconomyDispatchConstants.FIELD_WINS_AT_START: 0,
		EconomyDispatchConstants.FIELD_WINS_PAID: 0,
		EconomyDispatchConstants.FIELD_GANG_SPAWNED: 1,
		EconomyDispatchConstants.FIELD_GUARD_DAYS: 0,
		EconomyDispatchConstants.FIELD_STATUS: EconomyDispatchConstants.STATUS_ACTIVE,
		EconomyDispatchConstants.FIELD_SETTLED_DAY: 0,
		EconomyDispatchConstants.FIELD_PAID: 0,
	})
	var _money_before: int = WSData.get_player_money()
	for _round in range(EconomyDispatchConstants.CLEAR_MAX_WINS):
		# 匪队被打掉（真打由探针实测），胜场 +1
		EconomyDispatchRaidUtils.remove_gang(_gang_uid)
		_squad_node.json["looting_level"] = 1
		_squad_node.json["battle_win_count"] = _round + 1
		_pass_day(2 + _round)
		if _round < EconomyDispatchConstants.CLEAR_MAX_WINS - 1:
			var _next: Dictionary = EconomyDispatchUtils.get_active_dispatch()
			_check("第 " + str(_round + 1) + " 伙被灭后刷出下一伙", not _next.is_empty())
			_gang_uid = str(_next.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, ""))

	_check("3 伙依次被灭 → 实付 450",
		WSData.get_player_money() == _money_before + 450,
		str(WSData.get_player_money() - _money_before))
	var _dispatch: Dictionary = EconomyDispatchUtils.get_finished_dispatch_list()[0]
	_check("已付场数记 3",
		int(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_PAID, 0)) == 3,
		str(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_PAID, 0)))
	_check("付满 3 场就结束",
		str(_dispatch.get(EconomyDispatchConstants.FIELD_STATUS, ""))
				== EconomyDispatchConstants.STATUS_DONE)
	_check("清剿消息发了 3 次（每场一条）", _count_message("清剿打赢一场") == 3,
		str(_count_message("清剿打赢一场")))

	# 再推一天：不会重复付
	var _money_after: int = WSData.get_player_money()
	_pass_day(9)
	_check("付满以后不再重复付", WSData.get_player_money() == _money_after,
		str(WSData.get_player_money() - _money_after))
# ------------------------------------------------------------------ 8b. 清剿派出前比战力

# 定稿没写这一条：第 4 步实测最弱分队（5 个 1 星民兵 + 1 英雄，战力 73）打不过 6 人弱匪
# （战力 232），第 13 天被打灭、白跑 20 天。现在派出清剿、刷出匪队后先比一次战力，
# 自己战力不 > 对方 × 1.2（原版巡逻的门槛）就当场撤匪、不派出，并给玩家一句说明。
func _test_clear_power_check() -> void :
	_reset_dispatch_data()
	# 最弱的兵种（1 星沙鲁克民兵，战力 12），5 个 + 1 英雄 = 73
	var _weak_uid: String = WEAK_SOLDIER_UID
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()), 5, _weak_uid)
	_check("最弱分队建出来了（5 人）",
		EconomyDispatchUtils.count_soldiers(_squad_node) == 5,
		str(EconomyDispatchUtils.count_soldiers(_squad_node)))
	var _my_power: int = _squad_node.get_combat_power()
	var _village_code: String = str(_village_code_list[0])
	var _gang_uid_before: Array = WSData.team_node_info.keys()
	var _money_before: int = WSData.get_player_money()

	var _result: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR, _village_code
	)
	_check("最弱分队点清剿：不派出", not bool(_result.get("ok", false)), str(_result))
	_check("最弱分队点清剿：没有进行中的差事", not EconomyDispatchUtils.has_active_dispatch())
	_check("最弱分队点清剿：钱一分没动", WSData.get_player_money() == _money_before,
		str(WSData.get_player_money() - _money_before))
	# 刷出来的匪队要当场撤掉：图上不能留一伙没人打的强盗
	var _new_team_list: Array = []
	for _team_uid in WSData.team_node_info.keys():
		if not _gang_uid_before.has(_team_uid) and WSData.get_team_node(_team_uid) != null:
			_new_team_list.append(_team_uid)
	var _gang_left: int = 0
	for _team_uid in _new_team_list:
		var _node = WSData.get_team_node(_team_uid)
		if EconomyDispatchUtils.is_node_alive(_node):
			_gang_left += 1
	_check("最弱分队点清剿：刷出来的匪队已撤", _gang_left == 0, str(_new_team_list))

	# 说明句：带两个战力数字，而且玩家在对话里看得到（对话那边另测）
	var _reason: String = str(_result.get("reason", ""))
	_check("最弱分队点清剿：返回一句说明", _reason.contains("打不过这伙弱匪"), _reason)
	_check("说明里带分队战力", _reason.contains(str(_my_power)), _reason)
	_check("说明里带匪队战力", _reason.contains("（战力 "), _reason)
	_check("被拒的说明记在本分队长名下",
		EconomyDispatchUtils.has_fail_text(SQUAD_HERO_UID)
				and EconomyDispatchUtils.get_fail_text(SQUAD_HERO_UID) == _reason,
		EconomyDispatchUtils.get_fail_text(SQUAD_HERO_UID))
	_check("被拒的说明不串到别的分队长",
		EconomyDispatchUtils.get_fail_text("other_hero_uid") == "")
	# 说明句的形状：「分队战力 A，打不过这伙弱匪（战力 B）。」
	var _gang_power_text: String = ""
	var _mark_index: int = _reason.find("（战力 ")
	if _mark_index >= 0:
		# 「（战力 」占 4 个字符（左括号 + 战力 + 空格）
		_gang_power_text = _reason.substr(
			_mark_index + 4, _reason.length() - _mark_index - 4
		).replace("）。", "")
	_check("说明句 =「分队战力 A，打不过这伙弱匪（战力 B）。」",
		_reason == StringUtils.replace(
			EconomyDispatchTextConstants.TEXT_CLEAR_TOO_WEAK,
			[_my_power, _gang_power_text]
		) and _gang_power_text.is_valid_int(),
		_reason)
	# 被拒的这一次不该动存档：编号不该跳
	_check("被拒时没占差事编号",
		int(WSData.economy_data.get(EconomyDispatchConstants.KEY_NEXT_ID, 0)) == 0,
		str(WSData.economy_data.get(EconomyDispatchConstants.KEY_NEXT_ID, 0)))

	# 强分队（8 个 5 星苍穹御鹰卫）照常派出
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	var _strong_power: int = _squad_node.get_combat_power()
	var _strong: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_CLEAR, _village_code
	)
	_check("强分队点清剿：照常派出", bool(_strong.get("ok", false)), str(_strong))
	_check("强分队派出后有进行中的差事", EconomyDispatchUtils.has_active_dispatch())
	_check("强分队没有被拒的说明", not EconomyDispatchUtils.has_fail_text(SQUAD_HERO_UID))
	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	var _gang_uid: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, ""))
	var _gang_node = EconomyDispatchRaidUtils.find_gang(_gang_uid)
	_check("强分队派出后匪队还在", _gang_node != null)
	if _gang_node != null:
		var _gang_power: int = _gang_node.get_combat_power()
		_check("强分队战力确实 > 匪队 × 1.2（派出符合门槛）",
			float(_strong_power) > float(_gang_power) * EconomyDispatchConstants.CLEAR_POWER_RATIO,
			str(_strong_power) + " vs " + str(_gang_power))
		print("  [战力] 强分队 ", _strong_power, " / 匪队 ", _gang_power,
			"；最弱分队 ", _my_power)
	# 收尾：取消会顺手撤匪
	EconomyDispatchUtils.cancel_dispatch(SQUAD_HERO_UID)
	_check("取消清剿后匪队撤掉",
		EconomyDispatchRaidUtils.find_gang(_gang_uid) == null)

# ------------------------------------------------------------------ 9. 节点消失

func _test_node_lost() -> void :
	# 9.1 押运：0 德里，英雄还带 is_appointed_leader → 「不见了」
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
	var _location_code: String = str(_option_list[0].get("location_code", ""))
	EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
	)
	var _hero_json: Dictionary = EconomyDispatchUtils.get_hero_json(SQUAD_HERO_UID)
	_hero_json["is_appointed_leader"] = true
	var _money_before: int = WSData.get_player_money()
	_squad_node.queue_free()
	_pass_day(2)
	_check("分队不见了：押运付 0", WSData.get_player_money() == _money_before,
		str(WSData.get_player_money() - _money_before))
	_check("分队不见了：押运结束", not EconomyDispatchUtils.has_active_dispatch())
	_check("英雄还带任命标记 → 发「不见了」", _count_message("的分队不见了") == 1,
		str(_count_message("的分队不见了")))
	_check("不发改成「到此为止」", _count_message("的差事到此为止") == 0,
		str(_count_message("的差事到此为止")))
	_hero_json.erase("is_appointed_leader")

	# 9.2 守店：按已到店天数付；英雄没有任命标记 → 「到此为止」
	_reset_dispatch_data()
	var _shop_code: String = _rent_any_shop()
	_create_squad(GlobalLocationData.get_location_point(_shop_code))
	EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD, _shop_code
	)
	for _day in range(2, 6):
		_pass_day(_day, _shop_code)
	var _money_before_guard: int = WSData.get_player_money()
	_squad_node.queue_free()
	_pass_day(6)
	_check("分队不见了：守店按 4 天付 80",
		WSData.get_player_money() == _money_before_guard + 80,
		str(WSData.get_player_money() - _money_before_guard))
	_check("分队不见了：守店结束", not EconomyDispatchUtils.has_active_dispatch())
	_check("英雄没有任命标记 → 发「到此为止」", _count_message("的差事到此为止") == 1,
		str(_count_message("的差事到此为止")))

	# 9.3 清剿：不补付
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	_squad_node.json["looting_level"] = 1
	_squad_node.json["battle_win_count"] = 2
	EconomyDispatchUtils.get_dispatch_list().append({
		EconomyDispatchConstants.FIELD_ID: 2,
		EconomyDispatchConstants.FIELD_KIND: EconomyDispatchConstants.KIND_CLEAR,
		EconomyDispatchConstants.FIELD_HERO_UID: SQUAD_HERO_UID,
		EconomyDispatchConstants.FIELD_TEAM_UID: _squad_uid,
		EconomyDispatchConstants.FIELD_LOCATION_CODE: str(_village_code_list[0]),
		EconomyDispatchConstants.FIELD_GANG_TEAM_UID: "",
		EconomyDispatchConstants.FIELD_START_DAY: 1,
		EconomyDispatchConstants.FIELD_DUE_DAY: 21,
		EconomyDispatchConstants.FIELD_TRAVEL_DAYS: 0,
		EconomyDispatchConstants.FIELD_REWARD: EconomyDispatchConstants.CLEAR_REWARD_PER_WIN,
		EconomyDispatchConstants.FIELD_WINS_AT_START: 0,
		EconomyDispatchConstants.FIELD_WINS_PAID: 0,
		EconomyDispatchConstants.FIELD_GUARD_DAYS: 0,
		EconomyDispatchConstants.FIELD_STATUS: EconomyDispatchConstants.STATUS_ACTIVE,
		EconomyDispatchConstants.FIELD_SETTLED_DAY: 0,
		EconomyDispatchConstants.FIELD_PAID: 0,
	})
	var _money_before_clear: int = WSData.get_player_money()
	_squad_node.queue_free()
	_pass_day(2)
	_check("分队不见了：清剿不补付", WSData.get_player_money() == _money_before_clear,
		str(WSData.get_player_money() - _money_before_clear))
	_check("分队不见了：清剿结束", not EconomyDispatchUtils.has_active_dispatch())

	# 9.4 打仗那天不碰
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	_option_list = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
	_location_code = str(_option_list[0].get("location_code", ""))
	EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
	)
	_squad_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK)
	var _money_before_battle: int = WSData.get_player_money()
	_move_squad_to(_location_code)
	_pass_day(2)
	_check("打仗那天不结算", WSData.get_player_money() == _money_before_battle,
		str(WSData.get_player_money() - _money_before_battle))
	_check("打仗那天差事还在", EconomyDispatchUtils.has_active_dispatch())
	_squad_node.change_status(MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.THINKING)


# ------------------------------------------------------------------ 10. 存档往返

func _test_save_roundtrip() -> void :
	_reset_dispatch_data()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
	var _location_code: String = str(_option_list[0].get("location_code", ""))
	EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _location_code
	)
	var _id: int = int(EconomyDispatchUtils.get_active_dispatch().get(
			EconomyDispatchConstants.FIELD_ID, 0))

	var _text: String = JSON.stringify(WSData.economy_data)
	WSData.economy_data = JSON.parse_string(_text)
	_check("economy_data 写出再读回不崩", WSData.economy_data is Dictionary)
	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	_check("读回以后差事还在", not _dispatch.is_empty(), str(_dispatch))
	_check("读回以后编号对", int(_dispatch.get(EconomyDispatchConstants.FIELD_ID, 0)) == _id)
	_check(
		"读回以后目的城对",
		str(_dispatch.get(EconomyDispatchConstants.FIELD_LOCATION_CODE, "")) == _location_code
	)
	_check("读回以后追踪行还在",
		EconomyDispatchUtils.get_track_row_text() != "",
		EconomyDispatchUtils.get_track_row_text())
