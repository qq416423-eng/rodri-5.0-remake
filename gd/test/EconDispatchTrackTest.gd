# 经营支柱 M7 第 3 步: 追踪面板的派遣状态行 自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconDispatchTrackTest.tscn
#
# 用真实的 WSData、真实的据点数据、真实的大地图（MWorldScene）、真实的分队节点（MWTeamVillager），
# 面板用 MWorldScene 自己建的那个（_econ_track_panel_node），不另造假的。
# 覆盖（任务书第 3 步的断言）：
#   1. 没有差事时整块面板不显示，派遣行也不显示
#   2. 有差事时行文字 =「押运 → {城名} · 期限 {N} 天」（一字不差）
#   3. system_counter 加一天，行里的天数减一
#   4. 差事结束后行消失
# 另核：DispatchRow 是代码里复制 HireRow 出来的（tscn 没改）、插在 ConsignRow 后面、样子和上面几行一样；
#      一行装得下不换行；3 条目标 + 雇佣兵行 + 寄售行 + 派遣行同时存在时面板在屏幕里、行不重叠。
extends Node


const SOLDIER_UID: String = "regular_soldier_0039"
const SQUAD_SOLDIER_COUNT: int = 8
# 分队长：用玩家自己的英雄，保证 GlobalSoldierInfo 里一定有这个人（分队要建头像）
const SQUAD_HERO_UID: String = CreateCharacterConstants.PLAYER_HERO_CODE
const MERCENARY_UID: String = "wild_soldier_0010"
const MERCENARY_COUNT: int = 4
const TARGET_COUNT: int = 3

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _city_code_list: Array = []
var _squad_uid: String = ""
var _squad_node = null


func _ready() -> void :
	await _setup_world()
	if _mworld == null:
		print("ECON_DISPATCH_TRACK_TEST pass=", _pass, " fail=", _fail + 1)
		get_tree().quit(1)
		return

	_test_no_dispatch()
	_test_row_node()
	_test_escort_row()
	_test_day_change()
	_test_end()
	_test_guard_row()
	await _test_coexist()

	print("ECON_DISPATCH_TRACK_TEST pass=", _pass, " fail=", _fail)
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
	_check("找到城", _city_code_list.size() >= 4, "实际 " + str(_city_code_list.size()))
	_check("面板由大地图自己建好", _get_panel() != null)


# 每次测一件事之前把差事数据和钱恢复到干净状态（执照：押运的门槛）
func _reset_state(_money: int = 100000) -> void :
	WSData.player_data.money = _money
	WSData.economy_data = {}
	WSData.system_counter = 1.0
	WSData.last_wage_date_counter = 0.0
	WSData.unpaid_wages = 0
	WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 1, "bought_day": 0}


func _get_panel() -> EconomyTrackPanel:
	return _mworld.get("_econ_track_panel_node")


func _first_city_code() -> String:
	return str(_city_code_list[0]) if not _city_code_list.is_empty() else ""


# 真分队节点：MWTeamVillager，由 MWorldScene.create_team 建（和第 1 步测试同一套）
func _create_squad(_position: Vector2, _soldier_count: int = SQUAD_SOLDIER_COUNT) -> void:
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
			"uid": SOLDIER_UID,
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


# 派一件押运，返回 {ok, city_code, city_name, days, text}
func _start_escort() -> Dictionary:
	var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
	if _option_list.is_empty():
		return {}
	var _option: Dictionary = _option_list[0]
	var _city_code: String = str(_option.get("location_code", ""))
	var _result: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, _city_code
	)
	if not bool(_result.get("ok", false)):
		return {"reason": str(_result.get("reason", ""))}
	var _days: int = EconomyOrderUtils.make_due_days(int(_option.get("travel_days", 0)))
	return {
		"ok": true,
		"city_code": _city_code,
		"city_name": str(_option.get("name", "")),
		"days": _days,
		"text": "押运 → %s · 期限 %d 天" % [_option.get("name", ""), _days],
	}


func _add_targets(_count: int) -> void :
	for _index in range(_count):
		EconomyTrackUtils.add_target({
			EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_DEBUG,
			EconomyTrackConstants.FIELD_TITLE: "测试目标" + str(_index + 1),
			EconomyTrackConstants.FIELD_LOCATION_CODE: _first_city_code(),
			EconomyTrackConstants.FIELD_DUE_DAY: 30 + _index,
			EconomyTrackConstants.FIELD_DETAIL: "测试目标的详情。",
		})


# 商队寄售那一行读的是 economy_data["consignments"]，字段照真实记录写
func _add_consignment() -> void :
	WSData.economy_data[EconomyConsignUtils.DATA_KEY_CONSIGNMENTS] = [
		{"id": "shot1", "team_uid": "t1", "location_code": _first_city_code(),
		 "commodity_uid": "commodity_0001", "count": 10, "start_day": 1, "arrive_day": 3,
		 "cut": 0, "settled_day": 0},
	]


# ------------------------------------------------------------------ 1. 没有差事

func _test_no_dispatch() -> void :
	_reset_state()
	var _panel: EconomyTrackPanel = _get_panel()
	_panel.refresh()

	_check("没有差事时取到的行文字是空串", EconomyTrackPanel.get_dispatch_row_text() == "",
		"实际「" + EconomyTrackPanel.get_dispatch_row_text() + "」")
	_check("没有差事时派遣行不显示", not _panel.is_dispatch_row_visible())
	_check("没有差事时派遣行文字为空", _panel.get_dispatch_row_text_now() == "")
	_check("没有目标、没有差事时整块面板不显示", not _panel.panel_node.visible)


# ------------------------------------------------------------------ 2. 行是代码里建出来的，tscn 没改

func _test_row_node() -> void :
	var _panel: EconomyTrackPanel = _get_panel()
	var _row: Label = _panel.get_dispatch_row_node()
	_check("DispatchRow 建出来了，是 Label", _row != null and _row is Label)
	if _row == null:
		return

	_check("名字是 DispatchRow", str(_row.name) == "DispatchRow")
	_check("和寄售行同一个父节点", _row.get_parent() == _panel.consign_row_node.get_parent())
	_check(
		"插在寄售行后面",
		_row.get_index() == _panel.consign_row_node.get_index() + 1,
		"派遣行索引 " + str(_row.get_index()) + "，寄售行索引 " + str(_panel.consign_row_node.get_index())
	)
	_check(
		"样子照雇佣兵行（字体、字号一样，没另做底板）",
		_row.get_theme_font("font") == _panel.hire_row_node.get_theme_font("font")
		and _row.get_theme_font_size("font_size") == _panel.hire_row_node.get_theme_font_size("font_size")
	)
	var _tscn_text: String = FileAccess.get_file_as_string(
		"res://tscn/game/interface/ws/EconomyTrackPanel.tscn"
	)
	_check("没改 tscn：DispatchRow 只在代码里建", not _tscn_text.contains("DispatchRow"))



# ------------------------------------------------------------------ 3. 有差事时那一行

func _test_escort_row() -> void :
	_reset_state()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))
	var _escort: Dictionary = _start_escort()
	_check("押运派出成功", bool(_escort.get("ok", false)), str(_escort))
	if not bool(_escort.get("ok", false)):
		return

	var _expected: String = str(_escort.get("text", ""))
	print("  [文案] 派遣行：", _expected)
	_check("取到的行文字 =「押运 → 城名 · 期限 N 天」",
		EconomyTrackPanel.get_dispatch_row_text() == _expected,
		"实际「" + EconomyTrackPanel.get_dispatch_row_text() + "」")

	# 状态一变 EconomyDispatchUtils 会 notify_changed，面板每帧自己发现版本号变了
	var _panel: EconomyTrackPanel = _get_panel()
	_panel._process(0.016)
	_check("面板自己刷出派遣行（没手动 refresh）", _panel.is_dispatch_row_visible())
	_check("行文字一字不差", _panel.get_dispatch_row_text_now() == _expected,
		"实际「" + _panel.get_dispatch_row_text_now() + "」")
	_check("一行装得下，不换行", not _panel.get_dispatch_row_text_now().contains("\n"))
	_check("有差事时面板显示", _panel.panel_node.visible)
	_check("有差事时雇佣兵行仍然不显示", not _panel.is_hire_row_visible())


# ------------------------------------------------------------------ 4. 天数跟着世界天数走

func _test_day_change() -> void :
	var _panel: EconomyTrackPanel = _get_panel()
	var _dispatch: Dictionary = EconomyDispatchUtils.get_active_dispatch()
	if _dispatch.is_empty():
		_check("有进行中的差事（天数测试的前提）", false)
		return

	var _start_day: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_START_DAY, 0))
	var _due_day: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0))
	var _city_name: String = LocationUtils.get_location_name_by_location_code(
		str(_dispatch.get(EconomyDispatchConstants.FIELD_LOCATION_CODE, ""))
	)
	var _days_left: int = _due_day - _start_day - 1

	WSData.system_counter = float(_start_day + 1)
	_panel._process(0.016)
	_check(
		"system_counter 加一天，行里的天数减一",
		_panel.get_dispatch_row_text_now() == "押运 → %s · 期限 %d 天" % [_city_name, _days_left],
		"实际「" + _panel.get_dispatch_row_text_now() + "」"
	)

	# 到期当天写「今天到期」（定稿 §3：当天到期用 DAYS_TODAY）
	WSData.system_counter = float(_due_day)
	_panel._process(0.016)
	_check(
		"到期当天写「今天到期」",
		_panel.get_dispatch_row_text_now() == "押运 → %s · %s" % [
			_city_name, EconomyTrackTextConstants.DAYS_TODAY
		],
		"实际「" + _panel.get_dispatch_row_text_now() + "」"
	)

	WSData.system_counter = float(_start_day + 1)
	_panel._process(0.016)


# ------------------------------------------------------------------ 5. 差事结束后行消失

func _test_end() -> void :
	var _panel: EconomyTrackPanel = _get_panel()
	var _result: Dictionary = EconomyDispatchUtils.cancel_dispatch(SQUAD_HERO_UID)
	_check("取消差事成功", bool(_result.get("ok", false)), str(_result))
	_check("取消后没有进行中的差事", not EconomyDispatchUtils.has_active_dispatch())

	_panel._process(0.016)
	_check("差事结束后派遣行消失", not _panel.is_dispatch_row_visible())
	_check("差事结束后行文字为空", _panel.get_dispatch_row_text_now() == "")
	_check("差事结束后取到的行文字是空串", EconomyTrackPanel.get_dispatch_row_text() == "")
	_check("没有别的目标时整块面板不显示", not _panel.panel_node.visible)


# ------------------------------------------------------------------ 5b. 守店那一行的文字（第二种活）

func _test_guard_row() -> void :
	_reset_state()
	_create_squad(GlobalLocationData.get_location_point(_first_city_code()))

	var _shop_code: String = ""
	for _location_code: String in _city_code_list:
		if EconomyShopUtils.has_shop(_location_code):
			_shop_code = _location_code
			break
		var _rent: Dictionary = EconomyShopUtils.rent(_location_code)
		if bool(_rent.get("ok", false)):
			_shop_code = _location_code
			break
	_check("租到一家货铺（守店的前提）", _shop_code != "", str(_city_code_list.size()))

	var _result: Dictionary = EconomyDispatchUtils.start_dispatch(
		SQUAD_HERO_UID, EconomyDispatchConstants.KIND_GUARD, _shop_code
	)
	_check("守店派出成功", bool(_result.get("ok", false)), str(_result))
	if not bool(_result.get("ok", false)):
		return

	var _city_name: String = LocationUtils.get_location_name_by_location_code(_shop_code)
	var _expected: String = "守店 → %s · 期限 %d 天" % [
		_city_name, EconomyDispatchConstants.GUARD_TERM_DAYS
	]
	print("  [文案] 守店行：", _expected)
	_check("守店行文字 =「守店 → 城名 · 期限 20 天」",
		EconomyTrackPanel.get_dispatch_row_text() == _expected,
		"实际「" + EconomyTrackPanel.get_dispatch_row_text() + "」")

	var _panel: EconomyTrackPanel = _get_panel()
	_panel._process(0.016)
	_check("守店行显示出来了", _panel.is_dispatch_row_visible()
		and _panel.get_dispatch_row_text_now() == _expected,
		"实际「" + _panel.get_dispatch_row_text_now() + "」")

	# 收尾：取消，别把差事带到下一个用例
	EconomyDispatchUtils.cancel_dispatch(SQUAD_HERO_UID)
	_panel._process(0.016)
	_check("取消守店后行又消失", not _panel.is_dispatch_row_visible())


# ------------------------------------------------------------------ 6. 四行同时存在时不撑破

func _test_coexist() -> void :
	_reset_state()
	_add_targets(TARGET_COUNT)
	_add_consignment()
	var _hire: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
	_check("雇佣兵合同签下来了（雇佣兵行的前提）",
		not EconomyHireUtils.get_hires().is_empty(), str(_hire))

	var _escort: Dictionary = _start_escort()
	_check("共存场景里押运派出成功", bool(_escort.get("ok", false)), str(_escort))

	var _panel: EconomyTrackPanel = _get_panel()
	_panel.refresh()
	await get_tree().process_frame
	await get_tree().process_frame

	_check("3 条目标都在", _panel.get_row_count() == TARGET_COUNT,
		"实际 " + str(_panel.get_row_count()))
	_check("雇佣兵行在", _panel.is_hire_row_visible() and _panel.get_hire_row_text_now() != "",
		"实际「" + _panel.get_hire_row_text_now() + "」")
	_check("寄售行在", _panel.consign_row_node.visible and str(_panel.consign_row_node.text) != "",
		"实际「" + str(_panel.consign_row_node.text) + "」")
	_check("派遣行在", _panel.is_dispatch_row_visible() and _panel.get_dispatch_row_text_now() != "",
		"实际「" + _panel.get_dispatch_row_text_now() + "」")
	print("  [文案] 雇佣兵行：", _panel.get_hire_row_text_now())
	print("  [文案] 寄售行：", str(_panel.consign_row_node.text).replace("\n", " ／ "))
	print("  [文案] 派遣行：", _panel.get_dispatch_row_text_now())

	var _viewport_rect: Rect2 = get_viewport().get_visible_rect()
	var _panel_rect: Rect2 = _panel.panel_node.get_global_rect()
	print("  [布局] 面板 ", _panel_rect, "，视口 ", _viewport_rect.size)
	_check(
		"面板整个在屏幕里（不撑出上下边）",
		_panel_rect.position.y >= -0.5
		and _panel_rect.end.y <= _viewport_rect.size.y + 0.5
		and _panel_rect.position.x >= -0.5
		and _panel_rect.end.x <= _viewport_rect.size.x + 0.5,
		str(_panel_rect)
	)
	_check("面板宽度没变（472）", _panel_rect.size.x <= 472.5, str(_panel_rect.size.x))

	var _hire_rect: Rect2 = _panel.hire_row_node.get_global_rect()
	var _consign_rect: Rect2 = _panel.consign_row_node.get_global_rect()
	var _dispatch_rect: Rect2 = _panel.get_dispatch_row_node().get_global_rect()
	print("  [布局] 雇佣兵行 ", _hire_rect, " 寄售行 ", _consign_rect, " 派遣行 ", _dispatch_rect)
	_check(
		"雇佣兵行、寄售行、派遣行互不重叠",
		not _hire_rect.intersects(_consign_rect)
		and not _consign_rect.intersects(_dispatch_rect)
		and not _hire_rect.intersects(_dispatch_rect),
		str([_hire_rect, _consign_rect, _dispatch_rect])
	)
	_check("派遣行和雇佣兵行一样高",
		absf(_dispatch_rect.size.y - _hire_rect.size.y) <= 0.5,
		str(_hire_rect.size.y) + " / " + str(_dispatch_rect.size.y))
	# 最长的城名也不把行 / 面板撞宽（Label 默认不换行，宽了会把面板撑出去）
	var _font: Font = _panel.get_dispatch_row_node().get_theme_font("font")
	var _font_size: int = _panel.get_dispatch_row_node().get_theme_font_size("font_size")
	var _row_width: float = _panel.get_dispatch_row_node().get_global_rect().size.x
	var _widest: float = 0.0
	var _widest_text: String = ""
	for _location_code: String in _city_code_list:
		var _text: String = "押运 → %s · 期限 %d 天" % [
			LocationUtils.get_location_name_by_location_code(_location_code),
			30,
		]
		var _width: float = _font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x
		if _width > _widest:
			_widest = _width
			_widest_text = _text
	print("  [宽度] 最宽的派遣行「", _widest_text, "」", _widest, " px，行宽 ", _row_width, " px")
	_check("最宽的城名也装得下（不把行撞宽）", _widest <= _row_width + 0.5,
		str(_widest) + " / " + str(_row_width))

	_check("派遣行比面板窄（没把面板撞宽）",
		_dispatch_rect.size.x <= _panel_rect.size.x + 0.5,
		str(_dispatch_rect.size.x) + " / " + str(_panel_rect.size.x))
