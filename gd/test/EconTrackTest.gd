# 经营支柱 M3 前置: 追踪面板与地图标记的实测
#
# 驱动真实逻辑：真实的 WSData、真实的据点数据、真实的配置、真实的 get_save_data() / load_save_data()、
# 真实的大地图场景（MWorldScene）。核对：
#   - 目标列表的字段、默认值、排序、过期
#   - 「还剩几天」用 WSData.system_counter 计算
#   - 追踪面板最多 3 行，每行「去哪、做什么、还剩几天」，点击展开详情
#   - 地图标记标在目标据点 / 目标队伍上，并写出大概几天能到
#   - 调试入口能手动加一条假目标
#   - 存档 → 读档后目标还在；老存档（没有 economy_data / 没有 track_targets）能读，不崩
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconTrackTest.tscn
extends Node


const PANEL_SCENE = preload("res://tscn/game/interface/ws/EconomyTrackPanel.tscn")
const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _fief_code: String = ""


func _ready() -> void :
    _test_data_structure()
    _test_texts_and_eta()
    _test_sorting_and_limit()
    _test_panel_standalone()
    _test_consign_row()
    await _test_collapse()

    await _setup_world()
    if _mworld == null:
        print("ECON_TRACK_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_world_panel_and_marker()
    await _test_team_marker()
    _test_daily_chain_expire()
    _test_save_roundtrip()
    _test_old_save()

    print("ECON_TRACK_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _reset_state(_day: float) -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()
    # 这一段不搭大地图，先给一份最小玩家数据（和 M1 界面测试的做法一样）
    WSData.player_data = {"money": 0, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = _day
    WSData.economy_data = {}


func _add(_title: String, _location_code: String, _due_day: int, _team_code: String = "") -> String:
    return EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_DEBUG,
        EconomyTrackConstants.FIELD_TITLE: _title,
        EconomyTrackConstants.FIELD_LOCATION_CODE: _location_code,
        EconomyTrackConstants.FIELD_TEAM_CODE: _team_code,
        EconomyTrackConstants.FIELD_DUE_DAY: _due_day,
        EconomyTrackConstants.FIELD_DETAIL: "详情：" + _title,
    })


func _find_city_code() -> String:
    for _code: String in WSLocationData.city_data.keys():
        if not _code.contains("City"):
            continue
        if int(WSLocationData.city_data[_code].get("population_total", 0)) > 0:
            return _code
    return ""


# ------------------------------------------------------------------ 1. 数据结构

func _test_data_structure() -> void :
    _reset_state(100.0)

    _check("没有目标时列表是空数组", EconomyTrackUtils.get_target_list() is Array and EconomyTrackUtils.get_target_list().is_empty())
    _check("没有目标时 economy_data 里自动补上 track_targets", WSData.economy_data.has(EconomyTrackConstants.KEY_TARGETS))

    _fief_code = _find_city_code()
    _check("找到真实据点", _fief_code != "", "city_data 里没有有人的城")

    var _id: String = _add("送粮", _fief_code, 110)
    var _target: Dictionary = EconomyTrackUtils.get_target(_id)
    _check("add_target 返回的 id 能查到这条目标", not _target.is_empty())
    _check("标题对", str(_target.get(EconomyTrackConstants.FIELD_TITLE)) == "送粮")
    _check("类型对", str(_target.get(EconomyTrackConstants.FIELD_TYPE)) == EconomyTrackConstants.TYPE_DEBUG)
    _check("目标据点对", str(_target.get(EconomyTrackConstants.FIELD_LOCATION_CODE)) == _fief_code)
    _check("到期天数对", int(_target.get(EconomyTrackConstants.FIELD_DUE_DAY)) == 110)
    _check("状态默认是进行中", str(_target.get(EconomyTrackConstants.FIELD_STATUS)) == EconomyTrackConstants.STATUS_ACTIVE)
    _check("创建天数是今天", int(_target.get(EconomyTrackConstants.FIELD_CREATED_DAY)) == 100)

    var _id2: String = EconomyTrackUtils.add_target({})
    var _target2: Dictionary = EconomyTrackUtils.get_target(_id2)
    _check("空字典也能加，缺的字段有默认值", not _target2.is_empty() and str(_target2.get(EconomyTrackConstants.FIELD_STATUS)) == EconomyTrackConstants.STATUS_ACTIVE)
    _check("默认不限期", int(_target2.get(EconomyTrackConstants.FIELD_DUE_DAY)) == EconomyTrackConstants.NO_DUE_DAY)
    _check("两条目标的 id 不一样", _id != _id2)

    # 还剩几天：只用 system_counter
    _check("第 100 天：还剩 10 天", EconomyTrackUtils.get_days_left(_target) == 10, "实际 " + str(EconomyTrackUtils.get_days_left(_target)))
    WSData.system_counter = 105.0
    _check("第 105 天：还剩 5 天", EconomyTrackUtils.get_days_left(_target) == 5, "实际 " + str(EconomyTrackUtils.get_days_left(_target)))
    _check("不限期的目标不算过期", not EconomyTrackUtils.is_overdue(_target2))

    WSData.system_counter = 110.0
    _check("到期当天：还剩 0 天，不算过期", EconomyTrackUtils.get_days_left(_target) == 0 and not EconomyTrackUtils.is_overdue(_target))
    WSData.system_counter = 111.0
    _check("第 111 天：过期", EconomyTrackUtils.is_overdue(_target))
    var _expired_count: int = EconomyTrackUtils.on_day_pass()
    _check("on_day_pass 标了 1 条过期", _expired_count == 1, "实际 " + str(_expired_count))
    _check("过期后状态是已过期", str(EconomyTrackUtils.get_target(_id).get(EconomyTrackConstants.FIELD_STATUS)) == EconomyTrackConstants.STATUS_EXPIRED)
    _check("过期后不在进行中列表里", EconomyTrackUtils.get_active_targets().size() == 1, "实际 " + str(EconomyTrackUtils.get_active_targets().size()))
    _check("再调一次 on_day_pass 不会重复标", EconomyTrackUtils.on_day_pass() == 0)

    _check("改状态成功", EconomyTrackUtils.set_status(_id2, EconomyTrackConstants.STATUS_DONE))
    _check("改状态后进行中列表为空", EconomyTrackUtils.get_active_targets().is_empty())
    _check("非法状态被拒绝", not EconomyTrackUtils.set_status(_id2, "乱写的"))
    _check("改标题成功", EconomyTrackUtils.update_text(_id2, "新标题") and str(EconomyTrackUtils.get_target(_id2).get(EconomyTrackConstants.FIELD_TITLE)) == "新标题")
    _check("删除成功", EconomyTrackUtils.remove_target(_id2) and not EconomyTrackUtils.has_target(_id2))
    _check("删除不存在的 id 返回 false", not EconomyTrackUtils.remove_target("没有这个"))


# ------------------------------------------------------------------ 2. 文案和路程估算

func _test_texts_and_eta() -> void :
    _reset_state(100.0)
    _fief_code = _find_city_code()
    var _id: String = _add("送粮", _fief_code, 110)
    var _target: Dictionary = EconomyTrackUtils.get_target(_id)

    var _row: String = EconomyTrackUtils.get_row_text(_target)
    var _place: String = LocationUtils.get_location_name_by_location_code(_fief_code)
    print("  [文案] 一行目标：", _row)
    _check("一行里有「去哪」（真实据点名）", _row.contains(_place), "实际 " + _row)
    _check("一行里有「做什么」", _row.contains("送粮"))
    _check("一行里有「还剩几天」", _row.contains(EconomyTrackTextConstants.DAYS_LEFT.format([10])))

    var _detail: String = EconomyTrackUtils.get_detail_text(_target)
    _check("详情里有到期日", _detail.contains(EconomyTrackTextConstants.DETAIL_DUE_DAY.format([110])))
    _check("详情里有状态", _detail.contains(EconomyTrackTextConstants.STATUS_TEXT_ACTIVE))
    _check("详情里有详情文字", _detail.contains("详情：送粮"))

    var _no_due: Dictionary = EconomyTrackUtils.get_target(_add("不限时的活", _fief_code, EconomyTrackConstants.NO_DUE_DAY))
    _check("不限期的文案", EconomyTrackUtils.get_days_left_text(_no_due) == EconomyTrackTextConstants.DAYS_NO_LIMIT)

    var _team: Dictionary = EconomyTrackUtils.get_target(
        _add("打强盗", "", 110, NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER)
    )
    _check(
        "目标是队伍时「去哪」写队伍名",
        EconomyTrackUtils.get_place_text(_team) == NpcTeamConfig.get_npc_team_name_by_code(NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER),
        "实际 " + EconomyTrackUtils.get_place_text(_team)
    )
    var _none: Dictionary = EconomyTrackUtils.get_target(_add("没有目标", "", 110))
    _check("既没据点也没队伍时写「未指定」", EconomyTrackUtils.get_place_text(_none) == EconomyTrackTextConstants.PLACE_NO_TARGET)

    # 路程估算：队伍节点不在，用配置里的默认速度 60 像素/秒，每天 30 秒
    # 6000 像素 × 1.3 ÷ 60 = 130 秒 ÷ 30 = 4.33 天 → 向上取整 5 天
    var _days: int = EconomyTrackUtils.estimate_travel_days(Vector2.ZERO, Vector2(6000, 0))
    _check("6000 像素约 5 天", _days == 5, "实际 " + str(_days))
    _check("很近时至少 1 天", EconomyTrackUtils.estimate_travel_days(Vector2.ZERO, Vector2(10, 0)) == 1)
    _check("就在附近", EconomyTrackUtils.get_eta_text(Vector2.ZERO, Vector2(10, 0)) == EconomyTrackTextConstants.MARKER_ETA_HERE)
    _check("约 N 天", EconomyTrackUtils.get_eta_text(Vector2.ZERO, Vector2(6000, 0)) == EconomyTrackTextConstants.MARKER_ETA_DAYS.format([5]))


# ------------------------------------------------------------------ 3. 排序和最多 3 条

func _test_sorting_and_limit() -> void :
    _reset_state(100.0)
    _fief_code = _find_city_code()
    _add("最晚", _fief_code, 150)
    _add("最早", _fief_code, 110)
    _add("不限期", _fief_code, EconomyTrackConstants.NO_DUE_DAY)
    _add("中间", _fief_code, 120)
    _add("第二早", _fief_code, 115)

    _check("进行中有 5 条", EconomyTrackUtils.get_active_targets().size() == 5)
    _check("面板最多显示 3 条（配置值）", EconomyConfig.TRACK_MAX_SHOW == 3)
    var _visible: Array = EconomyTrackUtils.get_visible_targets()
    _check("只取 3 条", _visible.size() == 3, "实际 " + str(_visible.size()))
    _check("按到期日从早到晚：最早、第二早、中间", str(_visible[0].get(EconomyTrackConstants.FIELD_TITLE)) == "最早" and str(_visible[1].get(EconomyTrackConstants.FIELD_TITLE)) == "第二早" and str(_visible[2].get(EconomyTrackConstants.FIELD_TITLE)) == "中间")

    EconomyTrackUtils.clear_all_targets()
    _check("清空后是空列表", EconomyTrackUtils.get_target_list().is_empty())


# ------------------------------------------------------------------ 4. 面板（单独挂一个）

# 商队寄售那一行（批次3b）：货离手之后在追踪面板上能看到还剩几天到
func _test_consign_row() -> void :
    _reset_state(100.0)
    _check("没有寄售时不显示这一行", EconomyTrackPanel.get_consign_row_text() == "")
    WSData.economy_data["consignments"] = [
        {"id": "a", "team_uid": "t1", "location_code": _find_city_code(), "commodity_uid": "commodity_0001",
         "count": 10, "start_day": 100, "arrive_day": 103, "cut": 0, "settled_day": 0},
        {"id": "b", "team_uid": "t2", "location_code": _find_city_code(), "commodity_uid": "commodity_0002",
         "count": 5, "start_day": 100, "arrive_day": 100, "cut": 0, "settled_day": 0},
        {"id": "c", "team_uid": "t3", "location_code": _find_city_code(), "commodity_uid": "commodity_0003",
         "count": 5, "start_day": 100, "arrive_day": 102, "cut": 0, "settled_day": 0},
        {"id": "d", "team_uid": "t4", "location_code": _find_city_code(), "commodity_uid": "commodity_0004",
         "count": 5, "start_day": 90, "arrive_day": 95, "cut": 30, "settled_day": 95},
    ]
    var _text: String = EconomyTrackPanel.get_consign_row_text()
    print("  [文案] 寄售行：", _text.replace("\n", " ／ "))
    _check("第一批写件数、货名、城名、期限", _text.contains("寄售 10 件") and _text.contains("→") and _text.contains("期限 3 天"), "实际 " + _text)
    _check("第二批当天到写今天到期", _text.contains("今天到期"), "实际 " + _text)
    _check("最多显示 2 批，第 3 批只报数", _text.contains("还有 1 批"), "实际 " + _text)
    _check("已结算的不显示", not _text.contains("5 件") or _text.count("寄售") == 2, "实际 " + _text)
    WSData.economy_data["consignments"] = []


# ------------------------------------------------------------------ 4c. 收起 / 展开（块 5）

# 标题行整行可点；收起是 472×48 的窄条、底边不动；状态随存档走；
# 收起期间内容变了贴「新」；最近一条期限 3 天内标红；不自动弹开
func _test_collapse() -> void :
    _reset_state(100.0)
    _fief_code = _find_city_code()
    var _panel: EconomyTrackPanel = PANEL_SCENE.instantiate()
    add_child(_panel)
    await get_tree().process_frame

    _check("老存档没有 track_collapsed，默认展开", not _panel.is_collapsed())
    _check("展开时箭头朝下", _panel.get_arrow_texture_path() == "res://resource/bs/ui/scene/morale/morale_down.png", "实际 " + _panel.get_arrow_texture_path())

    _add("送粮", _fief_code, 110)
    _add("押运", _fief_code, 120)
    _panel.refresh()
    await get_tree().process_frame
    var _rows_expanded: int = _panel.get_row_count()
    var _height_expanded: float = _panel.panel_node.size.y
    _check("展开时看得到 2 行目标", _rows_expanded == 2 and _panel.is_rows_visible(), "实际 " + str(_rows_expanded))
    # 点标题行收起
    _panel.press_header()
    await get_tree().process_frame
    _check("点标题行就收起", _panel.is_collapsed())
    _check("收起后高不超过 48", _panel.panel_node.size.y <= 48.0, "实际 " + str(_panel.panel_node.size.y))
    _check("收起后宽 472", absf(_panel.panel_node.size.x - 472.0) <= 1.0, "实际 " + str(_panel.panel_node.size.x))
    _check("收起后目标行不可见", not _panel.is_rows_visible())
    _check("收起后行数没变，只是不显示", _panel.get_row_count() == _rows_expanded, "实际 " + str(_panel.get_row_count()))
    _check("收起时箭头朝上", _panel.get_arrow_texture_path() == "res://resource/bs/ui/scene/morale/morale_up.png", "实际 " + _panel.get_arrow_texture_path())
    var _bar_text: String = _panel.get_header_text()
    print("  [尺寸] 展开时高：", _height_expanded, " 收起后：", _panel.panel_node.size)
    print("  [文案] 收起后窄条：", _bar_text)
    _check("窄条写「目标追踪」和条数", _bar_text.contains(EconomyTrackTextConstants.TITLE) and _bar_text.contains("2 条"), "实际 " + _bar_text)
    _check("窄条写「期限 10 天」", _bar_text.contains(EconomyTrackTextConstants.DAYS_LEFT.format([10])), "实际 " + _bar_text)
    _check("刚收起时没有「新」", not _panel.is_new_tag_visible())
    _check("不自动弹开：收起后还是收起的", _panel.is_collapsed())

    # 再点一下展开：行数不变
    _panel.press_header()
    await get_tree().process_frame
    _check("再点标题行展开", not _panel.is_collapsed())
    _check("展开后行数不变", _panel.get_row_count() == _rows_expanded and _panel.is_rows_visible(), "实际 " + str(_panel.get_row_count()))
    _check("展开后标题只剩「目标追踪」", _panel.get_header_text() == EconomyTrackTextConstants.TITLE, "实际 " + _panel.get_header_text())

    # 收起期间来了新目标：贴「新」，展开后消掉
    _panel.press_header()
    await get_tree().process_frame
    _check("收起后没有「新」", _panel.is_collapsed() and not _panel.is_new_tag_visible())
    _add("新来的活", _fief_code, 130)
    _panel.refresh()
    _check("收起期间目标变了贴「新」", _panel.is_new_tag_visible())
    _check("贴「新」也不自动弹开", _panel.is_collapsed())
    _check("窄条条数跟着变成 3 条", _panel.get_header_text().contains("3 条"), "实际 " + _panel.get_header_text())
    _panel.press_header()
    await get_tree().process_frame
    _check("展开后「新」消掉", not _panel.is_new_tag_visible())

    # 最近一条期限 3 天内：窄条上期限那截标红
    EconomyTrackUtils.clear_all_targets()
    _add("快到期", _fief_code, 102)
    _panel.refresh()
    _panel.set_collapsed(true)
    await get_tree().process_frame
    _check("期限 2 天：窄条标红", _panel.is_due_warning())
    _check("窄条上写「期限 2 天」", _panel.get_header_text().contains(EconomyTrackTextConstants.DAYS_LEFT.format([2])), "实际 " + _panel.get_header_text())
    EconomyTrackUtils.clear_all_targets()
    _add("还早", _fief_code, 110)
    _panel.refresh()
    _check("期限 8 天：不标红", not _panel.is_due_warning())

    # 整行可点：发一次真实鼠标点击，验证点击能走到标题行（不是直接 emit 信号）
    await get_tree().process_frame
    var _was_collapsed: bool = _panel.is_collapsed()
    _click_at(_panel.header_button_node.get_global_rect().get_center())
    await get_tree().process_frame
    _check("真点标题行中心能切换展开 / 收起", _panel.is_collapsed() != _was_collapsed, "点之前 " + str(_was_collapsed) + " 点之后 " + str(_panel.is_collapsed()))

    # 收尾：把目标清干净，后面搭大地图时面板应该是空的
    EconomyTrackUtils.clear_all_targets()
    _panel.set_collapsed(false)
    _panel.queue_free()
    await get_tree().process_frame


# 在视口里发一次真实的鼠标点击（走引擎的输入分发，不是直接 emit 信号）。
# headless 下坐标要按视口局部坐标传，否则命中不到任何控件
func _click_at(_position: Vector2) -> void :
    var _press: InputEventMouseButton = InputEventMouseButton.new()
    _press.button_index = MOUSE_BUTTON_LEFT
    _press.button_mask = MOUSE_BUTTON_MASK_LEFT
    _press.pressed = true
    _press.position = _position
    _press.global_position = _position
    get_viewport().push_input(_press, true)
    var _release: InputEventMouseButton = InputEventMouseButton.new()
    _release.button_index = MOUSE_BUTTON_LEFT
    _release.pressed = false
    _release.position = _position
    _release.global_position = _position
    get_viewport().push_input(_release, true)

func _test_panel_standalone() -> void :
    _fief_code = _find_city_code()
    var _panel: EconomyTrackPanel = PANEL_SCENE.instantiate()
    add_child(_panel)

    _check("没有目标时整块面板不显示", not _panel.panel_node.visible and _panel.get_row_count() == 0)
    # 批次2b: 雇佣兵那一行。EconomyHireUtils 里还没有 get_track_row_text() 时整行不显示，不报错
    _check("没有合同时不显示雇佣兵那一行", not _panel.is_hire_row_visible() and _panel.get_hire_row_text_now() == "")
    _check("EconomyHireUtils 没提供 get_track_row_text 时取到空串", EconomyTrackPanel.get_hire_row_text() == "")
    _check("调试按钮不显示（玩家版关着）", not _panel.debug_root_node.visible and not EconomyConfig.TRACK_DEBUG)

    # 调试入口：点「加假目标」
    _panel._on_debug_add_pressed()
    _check("调试入口加了一条假目标", EconomyTrackUtils.get_target_list().size() == 1)
    _check("面板上多了一行", _panel.get_row_count() == 1)
    var _debug_target: Dictionary = EconomyTrackUtils.get_active_targets()[0]
    _check("假目标的类型是 debug", str(_debug_target.get(EconomyTrackConstants.FIELD_TYPE)) == EconomyTrackConstants.TYPE_DEBUG)
    _check("假目标指向真实据点", str(_debug_target.get(EconomyTrackConstants.FIELD_LOCATION_CODE)) != "")
    _check(
        "假目标 10 天后到期",
        int(_debug_target.get(EconomyTrackConstants.FIELD_DUE_DAY)) == 100 + EconomyConfig.TRACK_DEBUG_DUE_DAYS
    )
    var _row_text: String = str(_panel.get_row_texts()[0])
    print("  [文案] 调试假目标一行：", _row_text)
    _check("假目标一行里有「还剩 10 天」", _row_text.contains(EconomyTrackTextConstants.DAYS_LEFT.format([10])))

    # 点击展开详情
    var _id: String = str(_debug_target.get(EconomyTrackConstants.FIELD_ID))
    _check("点之前没展开", not _panel.is_expanded(_id))
    _panel.press_row(0)
    _check("点一下展开详情", _panel.is_expanded(_id))
    _check("展开后还是 1 行目标，多一个详情文字", _panel.get_row_count() == 1 and _panel.rows_root_node.get_child_count() == 2)
    _panel.press_row(0)
    _check("再点一下收起", not _panel.is_expanded(_id) and _panel.rows_root_node.get_child_count() == 1)

    # 5 条只显示 3 条
    for _index in range(4):
        _add("额外" + str(_index), _fief_code, 120 + _index)
    _panel.refresh()
    _check("5 条目标时面板只有 3 行", _panel.get_row_count() == 3, "实际 " + str(_panel.get_row_count()))

    # 天数变了要刷新
    WSData.system_counter = 103.0
    _panel._process(0.016)
    _check("世界天数变了，面板自己刷新", str(_panel.get_row_texts()[0]).contains(EconomyTrackTextConstants.DAYS_LEFT.format([7])), "实际 " + str(_panel.get_row_texts()[0]))

    _panel._on_debug_clear_pressed()
    _check("调试入口清空", _panel.get_row_count() == 0 and EconomyTrackUtils.get_target_list().is_empty())
    _panel.queue_free()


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

    # 停掉世界时钟，改由测试手动推进
    _mworld.mw_clock_and_day_light_controller_node.stop()

    _fief_code = _find_city_code()
    for _index in range(SOLDIER_COUNT):
        WSData.player_data.team.append({"uid": SOLDIER_UID, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
    WSData.refresh_wages()

    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}


func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


func _get_panel() -> EconomyTrackPanel:
    return _mworld._econ_track_panel_node


func _get_marker_root() -> EconomyTrackMarkerRoot:
    return _mworld._econ_track_marker_root_node


# ------------------------------------------------------------------ 5. 真实大地图里的面板和标记

func _test_world_panel_and_marker() -> void :
    _check("大地图里有追踪面板", _get_panel() != null and is_instance_valid(_get_panel()))
    _check("大地图里有地图标记总管", _get_marker_root() != null and is_instance_valid(_get_marker_root()))
    _check("面板挂在 CanvasLayer/ModuleRoot 下", _get_panel().get_parent() == _mworld.module_root_node)
    _check("开局没有目标", _get_panel().get_row_count() == 0 and _get_marker_root().get_marker_count() == 0)

    # 调试入口
    _get_panel()._on_debug_add_pressed()
    _get_marker_root().refresh()
    _check("调试入口加假目标后面板 1 行", _get_panel().get_row_count() == 1)
    _check("地图上多了一个标记", _get_marker_root().get_marker_count() == 1)

    var _target: Dictionary = EconomyTrackUtils.get_active_targets()[0]
    var _id: String = str(_target.get(EconomyTrackConstants.FIELD_ID))
    var _location_code: String = str(_target.get(EconomyTrackConstants.FIELD_LOCATION_CODE))
    var _marker: EconomyTrackMarker = _get_marker_root().get_marker(_id)
    _check("标记能取到", _marker != null and is_instance_valid(_marker))
    _check("标记是显示的", _marker.visible)

    var _location_point: Vector2 = GlobalLocationData.get_location_point(_location_code)
    _check("标记标在目标据点上", _location_point != Vector2.ZERO and _marker.global_position.distance_to(_location_point + Vector2(0, -EconomyConfig.TRACK_MARKER_OFFSET_Y)) < 1.0, "标记 " + str(_marker.global_position) + " 据点 " + str(_location_point))

    var _label_text: String = _marker.get_label_text()
    print("  [文案] 地图标记：", _label_text.replace("\n", " / "), " 玩家速度 ", EconomyTrackUtils.get_player_speed(), " 直线距离 ", int(EconomyTrackUtils.get_player_position().distance_to(_location_point)))
    _check("标记上写着做什么", _label_text.contains(EconomyTrackTextConstants.DEBUG_TITLE))
    _check("标记上写着大概几天能到", _label_text.contains("约") or _label_text.contains(EconomyTrackTextConstants.MARKER_ETA_HERE), "实际 " + _label_text)

    var _expected_eta: String = EconomyTrackUtils.get_eta_text(EconomyTrackUtils.get_player_position(), _location_point)
    _check("标记上的天数和估算函数一致", _label_text.contains(_expected_eta), "标记 " + _label_text + " 估算 " + _expected_eta)

    # 玩家离目标近到「就在附近」时
    var _player_node: MWTeam = WSData.get_player_team_node()
    var _old_position: Vector2 = _player_node.global_position
    _player_node.global_position = _location_point + Vector2(10, 0)
    _marker.update_marker()
    _check("离目标很近时写「就在附近」", _marker.get_label_text().contains(EconomyTrackTextConstants.MARKER_ETA_HERE), "实际 " + _marker.get_label_text())
    _player_node.global_position = _old_position
    _marker.update_marker()

    # 展开详情
    _get_panel().press_row(0)
    _check("大地图面板点一下展开详情", _get_panel().is_expanded(_id) and _get_panel().rows_root_node.get_child_count() == 2)
    _get_panel().press_row(0)

    # 标记总管跟着列表走
    EconomyTrackUtils.set_status(_id, EconomyTrackConstants.STATUS_DONE)
    _get_marker_root().refresh()
    _check("目标完成后标记收掉", _get_marker_root().get_marker_count() == 0)
    _get_panel().refresh()
    _check("目标完成后面板不显示", _get_panel().get_row_count() == 0)


# ------------------------------------------------------------------ 6. 目标队伍上的标记

func _test_team_marker() -> void :
    var _team_code: String = NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER
    var _spawned: bool = _mworld.generate_villain_boss_team(_team_code)
    _check("场上能生成一支真实的强盗队伍", _spawned)
    if not _spawned:
        return
    await get_tree().process_frame

    var _team_node: MWTeam = null
    for _child in _mworld.team_root_node.get_children():
        if _child is MWTeam and _child.get_npc_team_code() == _team_code:
            _team_node = _child
            break
    _check("能在队伍根节点里找到它", _team_node != null and is_instance_valid(_team_node))

    var _id: String = _add("打盗贼团", "", 30, _team_code)
    _get_panel().refresh()
    _get_marker_root().refresh()
    var _marker: EconomyTrackMarker = _get_marker_root().get_marker(_id)
    _check("队伍目标有标记", _marker != null and is_instance_valid(_marker) and _marker.visible)
    if _marker != null and is_instance_valid(_marker):
        print("  [文案] 队伍标记：", _marker.get_label_text().replace("\n", " / "), " 队伍战力 ", _team_node.get_combat_power(), " 人数 ", _team_node.get_active_nop())
        _check(
            "标记跟着队伍走",
            _marker.global_position.distance_to(_team_node.global_position + Vector2(0, -EconomyConfig.TRACK_MARKER_OFFSET_Y)) < 1.0
        )
        _check("面板上「去哪」写队伍名", str(_get_panel().get_row_texts()[0]).contains(NpcTeamConfig.get_npc_team_name_by_code(_team_code)), "实际 " + str(_get_panel().get_row_texts()[0]))

    # 队伍被删掉（被打败）后标记自动隐藏，不会报错
    _team_node.delete(false)
    await get_tree().process_frame
    _marker.update_marker()
    _check("队伍不在场后标记隐藏", not _marker.visible)
    EconomyTrackUtils.remove_target(_id)
    _get_marker_root().refresh()

    # 目标是队伍但队伍不在场：面板照常显示，标记隐藏
    var _id2: String = _add("打不在场的队伍", "", 30, NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER)
    _get_panel().refresh()
    _get_marker_root().refresh()
    var _marker2: EconomyTrackMarker = _get_marker_root().get_marker(_id2)
    _check("队伍不在场时面板照常显示", _get_panel().get_row_count() == 1)
    _check("队伍不在场时标记隐藏", _marker2 != null and not _marker2.visible)
    EconomyTrackUtils.remove_target(_id2)
    _get_panel().refresh()
    _get_marker_root().refresh()


# ------------------------------------------------------------------ 7. 每日链里的过期

func _test_daily_chain_expire() -> void :
    EconomyTrackUtils.clear_all_targets()
    var _id: String = _add("十天后到期", _fief_code, 10)
    _get_panel().refresh()
    _get_marker_root().refresh()
    _check("开始时面板 1 行、标记 1 个", _get_panel().get_row_count() == 1 and _get_marker_root().get_marker_count() == 1)

    for _day in range(1, 11):
        _pass_day(_day)
    _get_panel().refresh()
    _get_marker_root().refresh()
    _check("第 10 天（到期当天）还在", EconomyTrackUtils.get_active_targets().size() == 1 and _get_panel().get_row_count() == 1)
    _check("第 10 天写「今天到期」", str(_get_panel().get_row_texts()[0]).contains(EconomyTrackTextConstants.DAYS_TODAY), "实际 " + str(_get_panel().get_row_texts()[0]))

    _pass_day(11)
    _get_panel().refresh()
    _get_marker_root().refresh()
    _check("第 11 天每日链把它标成已过期", str(EconomyTrackUtils.get_target(_id).get(EconomyTrackConstants.FIELD_STATUS)) == EconomyTrackConstants.STATUS_EXPIRED)
    _check("过期后面板不显示、标记收掉", _get_panel().get_row_count() == 0 and _get_marker_root().get_marker_count() == 0)

    # 面板靠世界天数自己刷新（不手动调 refresh）
    var _id2: String = _add("手动刷新用", _fief_code, 30)
    await get_tree().process_frame
    _check("新目标下一帧面板自己出现", _get_panel().get_row_count() == 1, "实际 " + str(_get_panel().get_row_count()))
    _pass_day(12)
    await get_tree().process_frame
    _check("过一天后面板自己把天数改成还剩 18 天", str(_get_panel().get_row_texts()[0]).contains(EconomyTrackTextConstants.DAYS_LEFT.format([18])), "实际 " + str(_get_panel().get_row_texts()[0]))
    EconomyTrackUtils.remove_target(_id2)
    _get_panel().refresh()
    _get_marker_root().refresh()


# ------------------------------------------------------------------ 8. 真实存档 → 读档

func _test_save_roundtrip() -> void :
    EconomyTrackUtils.clear_all_targets()
    var _id_a: String = _add("存档测试 A", _fief_code, 40)
    var _id_b: String = _add("存档测试 B", "", 50, NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER)
    var _done_id: String = _add("已完成的不该丢", _fief_code, 60)
    EconomyTrackUtils.set_status(_done_id, EconomyTrackConstants.STATUS_DONE)

    var _save: Dictionary = WSData.get_save_data()
    _check("真实 get_save_data() 里有 economy_data", _save.has("economy_data"))
    var _saved_targets = _save["economy_data"].get(EconomyTrackConstants.KEY_TARGETS)
    _check("存档里有 track_targets 数组，共 3 条", _saved_targets is Array and _saved_targets.size() == 3, "实际 " + str(_saved_targets))

    WSData.economy_data = {}
    _check("清空后列表为空", EconomyTrackUtils.get_target_list().is_empty())
    WSData.load_save_data(_save)

    _check("读档后列表还是 3 条", EconomyTrackUtils.get_target_list().size() == 3, "实际 " + str(EconomyTrackUtils.get_target_list().size()))
    var _a: Dictionary = EconomyTrackUtils.get_target(_id_a)
    _check("读档后 A 的标题、据点、到期日都在", str(_a.get(EconomyTrackConstants.FIELD_TITLE)) == "存档测试 A" and str(_a.get(EconomyTrackConstants.FIELD_LOCATION_CODE)) == _fief_code and int(_a.get(EconomyTrackConstants.FIELD_DUE_DAY)) == 40)
    _check("读档后 B 的目标队伍还在", str(EconomyTrackUtils.get_target(_id_b).get(EconomyTrackConstants.FIELD_TEAM_CODE)) == NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER)
    _check("读档后已完成的状态还在", str(EconomyTrackUtils.get_target(_done_id).get(EconomyTrackConstants.FIELD_STATUS)) == EconomyTrackConstants.STATUS_DONE)
    _check("读档后进行中 2 条", EconomyTrackUtils.get_active_targets().size() == 2)

    # 读档后继续跑：还剩几天照常按 system_counter 算，到期照常过期
    _pass_day(41)
    _check("读档后第 41 天 A 过期", str(EconomyTrackUtils.get_target(_id_a).get(EconomyTrackConstants.FIELD_STATUS)) == EconomyTrackConstants.STATUS_EXPIRED)
    _check("读档后第 41 天 B 还剩 9 天", EconomyTrackUtils.get_days_left(EconomyTrackUtils.get_target(_id_b)) == 9)

    # 块 5：收起状态写进存档，读回来还在
    _get_panel().set_collapsed(true)
    var _save_collapsed: Dictionary = WSData.get_save_data()
    _check("收起状态写进存档", bool(_save_collapsed.get("economy_data", {}).get("track_collapsed", false)))
    WSData.economy_data = {}
    WSData.load_save_data(_save_collapsed)
    _check("读档后收起状态还在", bool(WSData.economy_data.get("track_collapsed", false)))
    var _panel_collapsed: EconomyTrackPanel = PANEL_SCENE.instantiate()
    add_child(_panel_collapsed)
    _check("读档后新开的面板直接是收起的", _panel_collapsed.is_collapsed())
    _panel_collapsed.queue_free()
    _get_panel().set_collapsed(false)

# ------------------------------------------------------------------ 9. 老存档

func _test_old_save() -> void :
    # 老存档 1：完全没有 economy_data
    var _save: Dictionary = WSData.get_save_data()
    _save.erase("economy_data")
    WSData.load_save_data(_save)
    _check("老存档（没有 economy_data）读取不崩", true)
    _check("老存档的目标列表是空数组", EconomyTrackUtils.get_target_list() is Array and EconomyTrackUtils.get_target_list().is_empty())
    _check("老存档的账本版本号是默认值", int(WSData.economy_data.get("version", 0)) == EconomyConfig.LEDGER_VERSION)

    # 老存档 2：有 economy_data（M1 的账本），但没有 track_targets
    var _save2: Dictionary = WSData.get_save_data()
    _save2["economy_data"] = {"version": 1, "accum": {}, "ledger": []}
    WSData.load_save_data(_save2)
    _check("老存档（有账本、没有 track_targets）读取不崩", true)
    _check("老存档 2 的目标列表是空数组", EconomyTrackUtils.get_target_list().is_empty())

    # 老存档 3：track_targets 是坏数据（不是数组）
    var _save3: Dictionary = WSData.get_save_data()
    _save3["economy_data"] = {"version": 1, "track_targets": "坏数据"}
    WSData.load_save_data(_save3)
    _check("track_targets 是坏数据时读成空数组", EconomyTrackUtils.get_target_list() is Array and EconomyTrackUtils.get_target_list().is_empty())

    # 老存档读完后照常跑一天、照常加目标
    _pass_day(42)
    var _id: String = EconomyTrackUtils.add_debug_target()
    _check("老存档读完后能加目标", EconomyTrackUtils.has_target(_id))
    _get_panel().refresh()
    _get_marker_root().refresh()
    _check("老存档读完后面板和标记照常", _get_panel().get_row_count() == 1 and _get_marker_root().get_marker_count() == 1)
