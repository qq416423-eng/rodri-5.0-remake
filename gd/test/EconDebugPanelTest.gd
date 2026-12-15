# 经营支柱 M0.5: 经营调试面板自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-5.0-remake \
#     res://tscn/test/EconDebugPanelTest.tscn
#
# 用真实的新游戏流程建玩家（WSData.clear_data() + init_player()），挂真实的调试面板场景，
# 用真实的按键事件和按钮信号驱动，核对钱、声望、账本、调试数据、存档读写。
# 调试开关是 false 时跑另一组检查：面板不出现、操作被拒绝。

extends Node


const DEBUG_INTERFACE = preload("res://tscn/game/interface/ws/EconomyDebugInterface.tscn")
const SOLDIER_UID: String = "regular_soldier_0039"
const FIEF_CODE: String = "MWCity0002"


var _pass: int = 0
var _fail: int = 0
var _panel: EconomyDebugInterface = null


func _ready() -> void :
    _setup_new_game()

    # 玩家版把调试开关关着；测试自己打开跑一遍「开着」的检查，再关掉跑一遍「关着」的检查
    EconomyDebugConstants.ECONOMY_DEBUG = true
    await _test_enabled()
    EconomyDebugConstants.ECONOMY_DEBUG = false
    _test_disabled()

    print("ECON_DEBUG_PANEL_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 准备

# 真实的新游戏流程：清数据、初始化据点、用初始角色配置建玩家队伍
func _setup_new_game() -> void :
    WSData.clear_data()
    WSLocationData.init_data()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)
    WSData.economy_data = {}

    _check(
        "新游戏：开局金币等于 INIT_TEAM_JSON 里的钱",
        WSData.get_player_money() == int(CreateCharacterConstants.INIT_TEAM_JSON.get("money", 0)),
        "实际 " + str(WSData.get_player_money())
    )
    _check("新游戏：队伍里有玩家英雄", SoldierUtils.get_player_hero_json().has("uid"))


func _press(_node_name: String) -> void :
    var _button: Button = _panel.find_child(_node_name, true, false)
    if _button == null:
        _check("按钮存在 " + _node_name, false)
        return

    _button.pressed.emit()


func _send_key(_keycode: int) -> void :
    var _event: = InputEventKey.new()
    _event.keycode = _keycode
    _event.pressed = true
    Input.parse_input_event(_event)
    await get_tree().process_frame
    await get_tree().process_frame


func _reopen_panel() -> void :
    if _panel.is_panel_open():
        _panel.toggle()
    _panel.toggle()


func _get_label(_node_name: String) -> Label:
    return _panel.find_child(_node_name, true, false) as Label


# ------------------------------------------------------------------ 开关打开时

func _test_enabled() -> void :
    _panel = DEBUG_INTERFACE.instantiate()
    add_child(_panel)
    await get_tree().process_frame

    _test_panel_build()
    await _test_hotkey()
    _test_money()
    _test_reputation()
    _test_status()
    _test_clear()
    _test_save_roundtrip()
    _test_old_save()
    await _test_real_world()


# 1. 面板搭得起来，默认收起，占位按钮是灰的
func _test_panel_build() -> void :
    _check("面板节点建好了", _panel.get_node_or_null("DebugPanel") != null)
    _check("面板默认收起", not _panel.is_panel_open())
    _check("面板不拦截鼠标（收起时地图还能点）", _panel.mouse_filter == Control.MOUSE_FILTER_IGNORE)

    var _status: Label = _get_label("Status")
    _check("读数行有内容", _status != null and _status.text.contains("第 0 天"), "实际 " + str(_status.text if _status != null else ""))
    _check("结果行建好了", _get_label("Result") != null)
    _check("预警行建好了", _get_label("Warn") != null)

    if EconomyDebugConfig.SHOW_TOUCH_ENTRY:
        _check("有触屏入口色块", _panel.find_child("DebugEntry", true, false) != null)

    for _node_name: String in ["FastForward", "RefreshBounty", "PriceModifier"]:
        var _button: Button = _panel.find_child(_node_name, true, false)
        _check("占位按钮是灰的 " + _node_name, _button != null and _button.disabled)

    _check(
        "金额档位短写法",
        EconomyDebugUtils.format_step(1000) == "1千"
        and EconomyDebugUtils.format_step(10000) == "1万"
        and EconomyDebugUtils.format_step(500) == "500"
    )


# 2. 热键呼出和收起，别的键没反应，色块入口和关闭按钮也能用
func _test_hotkey() -> void :
    _check("按键前是收起的", not _panel.is_panel_open())

    await _send_key(EconomyDebugConfig.TOGGLE_KEY)
    _check("按 F9 呼出面板", _panel.is_panel_open())

    await _send_key(KEY_F8)
    _check("按别的键没反应", _panel.is_panel_open())

    await _send_key(EconomyDebugConfig.TOGGLE_KEY)
    _check("再按 F9 收起", not _panel.is_panel_open())

    # 玩家版不放色块入口（它会压住右下角的物品按钮）；只有开关打开时才找得到
    var _entry: Button = _panel.find_child("DebugEntry", true, false)
    _check("玩家版没有色块入口", _entry == null)
    _panel.toggle()
    _check("直接呼出面板", _panel.is_panel_open())

    var _close: Button = _panel.find_child("ClosePanel", true, false)
    _check("关闭按钮存在", _close != null)
    if _close != null:
        _close.pressed.emit()
        _check("点关闭按钮收起", not _panel.is_panel_open())
        _panel.toggle()
        _check("再呼出", _panel.is_panel_open())


# 3. 加钱、扣钱：走 WSData.update_money，账本和调试数据都对得上
func _test_money() -> void :
    var _money_0: int = WSData.get_player_money()

    _press("AddMoney_1000")
    _check("加 1 千：钱 +1000", WSData.get_player_money() == _money_0 + 1000, "实际 " + str(WSData.get_player_money()))
    _press("AddMoney_10000")
    _check("加 1 万：钱 +10000", WSData.get_player_money() == _money_0 + 11000, "实际 " + str(WSData.get_player_money()))
    _press("SpendMoney_1000")
    _check("扣 1 千：钱 -1000", WSData.get_player_money() == _money_0 + 10000, "实际 " + str(WSData.get_player_money()))
    _press("SpendMoney_10000")
    _check("扣 1 万：钱 -10000", WSData.get_player_money() == _money_0, "实际 " + str(WSData.get_player_money()))
    _press("SpendMoney_10000")
    _check("现金不够时扣钱被正式接口拒绝", WSData.get_player_money() == _money_0, "实际 " + str(WSData.get_player_money()))

    var _result: Label = _get_label("Result")
    _check(
        "现金不够时结果行有提示",
        _result != null and _result.text == EconomyDebugTextConstants.RESULT_SPEND_MONEY_FAIL,
        "实际 " + str(_result.text if _result != null else "")
    )

    var _current: Dictionary = EconomyUtils.get_current()
    _check(
        "账本记了调试加的钱（其他收入 11000）",
        int(_current.get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) == 11000,
        "实际 " + str(_current.get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    )
    _check(
        "账本记了调试扣的钱（其他支出 11000）",
        int(_current.get(EconomyConstants.CATEGORY_OTHER_SPEND, 0)) == 11000,
        "实际 " + str(_current.get(EconomyConstants.CATEGORY_OTHER_SPEND, 0))
    )
    _check(
        "调试改动不产生对不上账的差额",
        int(_current.get("other_net", -1)) == 0,
        "实际 " + str(_current.get("other_net", -1))
    )
    _check(
        "本期净利润 = 实际现金变化",
        int(_current.get("net_profit", -1)) == WSData.get_player_money() - int(_current.get("period_start_money", 0)),
        "实际 " + str(_current.get("net_profit", -1))
    )

    var _summary: Dictionary = EconomyDebugUtils.get_debug_summary()
    _check("调试数据：累计加钱 11000", int(_summary["money_added"]) == 11000, "实际 " + str(_summary["money_added"]))
    _check("调试数据：累计扣钱 11000", int(_summary["money_spent"]) == 11000, "实际 " + str(_summary["money_spent"]))
    _check("调试数据：流水 4 条（失败的扣钱不记）", int(_summary["log_count"]) == 4, "实际 " + str(_summary["log_count"]))


# 4. 加声望：走 WSData.plus_player_reputation_value
func _test_reputation() -> void :
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    print("  [信息] 新开局玩家英雄有没有 reputation_value 字段：", _hero.has("reputation_value"))

    var _before: int = EconomyDebugUtils.get_player_reputation()
    _press("AddReputation_5")
    _check(
        "加声望 5",
        WSData.get_player_reputation_value_int() == _before + 5,
        "前 " + str(_before) + " 后 " + str(WSData.get_player_reputation_value_int())
    )
    _press("AddReputation_50")
    _check(
        "加声望 50",
        WSData.get_player_reputation_value_int() == _before + 55,
        "前 " + str(_before) + " 后 " + str(WSData.get_player_reputation_value_int())
    )
    _check(
        "调试数据：累计声望 55",
        is_equal_approx(float(EconomyDebugUtils.get_debug_summary()["reputation_added"]), 55.0),
        "实际 " + str(EconomyDebugUtils.get_debug_summary()["reputation_added"])
    )
    var _result: Label = _get_label("Result")
    _check(
        "结果行显示已加 50 声望",
        _result != null and _result.text == StringUtils.replace(EconomyDebugTextConstants.RESULT_ADD_REPUTATION_OK, [50]),
        "实际 " + str(_result.text if _result != null else "")
    )


# 5. 读数：剩余天数、预计收入、预计军饷
func _test_status() -> void :
    # 给玩家一个真实领地，用正式函数累加 17 天的税收
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["fief_info"] = [FIEF_CODE]
    _check("玩家领地列表生效", SoldierUtils.get_player_fief_code_list().has(FIEF_CODE))

    for _day in range(1, 18):
        LocationUtils.handle_pending_income(FIEF_CODE)
    WSData.system_counter = 17.0
    WSData.last_wage_date_counter = 0.0

    # 加真实士兵直到军饷超过现金，预警行才会出现
    var _added: int = 0
    while WSData.get_total_wages_interval() <= WSData.get_player_money() and _added < 400:
        WSData.player_data.team.append({"uid": SOLDIER_UID, "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER})
        _added += 1
        WSData.refresh_wages()
    print(
        "  [信息] 加了 ", _added, " 个 ", SOLDIER_UID,
        "，预计军饷 ", WSData.get_total_wages_interval(), "，现金 ", WSData.get_player_money()
    )

    _reopen_panel()
    var _status: Dictionary = EconomyDebugUtils.get_status()
    _check("本周期还剩 3 天", int(_status["days_left"]) == 3, "实际 " + str(_status["days_left"]))
    _check("预计军饷大于 0", int(_status["expected_wages"]) > 0, "实际 " + str(_status["expected_wages"]))
    _check(
        "预计军饷 = 正式接口的军饷 + 欠饷",
        int(_status["expected_wages"]) == WSData.get_total_wages_interval() + WSData.get_unpaid_wages(),
        "实际 " + str(_status["expected_wages"])
    )

    var _location_data: Dictionary = LocationUtils.get_location_data(FIEF_CODE)
    var _daily: int = int(LocationUtils.get_pending_income_daily(_location_data))
    var _pending: int = int(CommonUtils.get_value(_location_data, "pending_income", 0))
    print("  [信息] 领地 ", FIEF_CODE, " 每日收入 ", _daily, "，已累计 ", _pending, "，还剩 3 天")
    _check("已累计 = 17 天 × 每日收入", _pending == _daily * 17, "实际 " + str(_pending))
    _check(
        "预计收入 = 已累计 + 每日 × 还剩天数",
        int(_status["expected_income"]) == _pending + _daily * 3,
        "实际 " + str(_status["expected_income"])
    )
    _check("预计收入 = 20 天 × 每日收入", int(_status["expected_income"]) == _daily * 20, "实际 " + str(_status["expected_income"]))

    var _status_label: Label = _get_label("Status")
    _check("读数行显示距发饷 3 天", _status_label != null and _status_label.text.contains("距发饷 3 天"), "实际 " + str(_status_label.text if _status_label != null else ""))
    _check(
        "读数行显示预计收入",
        _status_label != null and _status_label.text.contains("预计收入 " + RollingNumberLabel.format_amount(int(_status["expected_income"]))),
        "实际 " + str(_status_label.text if _status_label != null else "")
    )
    var _warn: Label = _get_label("Warn")
    _check(
        "现金不够时预警行出现",
        _warn != null and _warn.visible and int(_status["shortage"]) > 0,
        "实际 " + str(_status["shortage"])
    )

    # 发饷日当天、每日链还没跑：今天就结算，预计收入不再往上加
    WSData.system_counter = 20.0
    _check("发饷日结算前不再累加天数", EconomyDebugUtils.get_income_days_left() == 0)
    WSData.last_wage_date_counter = 20.0
    _check("发饷日结算后按下一期算", EconomyDebugUtils.get_income_days_left() == 20)
    WSData.system_counter = 17.0
    WSData.last_wage_date_counter = 0.0


# 6. 一键清除所有经营调试数据
func _test_clear() -> void :
    var _money_before: int = WSData.get_player_money()
    var _reputation_before: int = EconomyDebugUtils.get_player_reputation()
    var _income_before: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    var _summary_before: Dictionary = EconomyDebugUtils.get_debug_summary()
    _check("清除前有调试记录", int(_summary_before["log_count"]) > 0, "实际 " + str(_summary_before["log_count"]))

    _press("ClearDebugData")

    var _summary: Dictionary = EconomyDebugUtils.get_debug_summary()
    _check("清除后流水为空", int(_summary["log_count"]) == 0, "实际 " + str(_summary["log_count"]))
    _check("清除后累计加钱归零", int(_summary["money_added"]) == 0, "实际 " + str(_summary["money_added"]))
    _check("清除后累计扣钱归零", int(_summary["money_spent"]) == 0, "实际 " + str(_summary["money_spent"]))
    _check(
        "清除后累计声望归零",
        is_equal_approx(float(_summary["reputation_added"]), 0.0),
        "实际 " + str(_summary["reputation_added"])
    )
    _check("清除不动玩家的钱", WSData.get_player_money() == _money_before, "实际 " + str(WSData.get_player_money()))
    _check("清除不动玩家的声望", EconomyDebugUtils.get_player_reputation() == _reputation_before)
    _check(
        "清除不动账本（其他收入还在）",
        int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) == _income_before,
        "实际 " + str(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    )

    var _result: Label = _get_label("Result")
    _check(
        "结果行显示清除了几条",
        _result != null and _result.text == StringUtils.replace(
            EconomyDebugTextConstants.RESULT_CLEARED, [_summary_before["log_count"]]
        ),
        "实际 " + str(_result.text if _result != null else "")
    )

    _press("ClearDebugData")
    _check(
        "没有记录时再清一次",
        _result != null and _result.text == EconomyDebugTextConstants.RESULT_CLEARED_EMPTY,
        "实际 " + str(_result.text if _result != null else "")
    )


# 7. 存档读档：调试数据跟着 economy_data 走；被改坏的数据不会让面板崩
func _test_save_roundtrip() -> void :
    var _money_before: int = WSData.get_player_money()
    var _income_before: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    _press("AddMoney_1000")
    _check("存档前加 1 千", WSData.get_player_money() == _money_before + 1000, "实际 " + str(WSData.get_player_money()))

    # 真实的 get_save_data() 要有世界场景才能跑，放在 _test_real_world 里验证；
    # 这里用读档这一半，存档内容直接取真实的 economy_data
    var _save: Dictionary = {
        "system_counter": WSData.system_counter,
        "player_data": WSData.player_data,
        "economy_data": WSData.economy_data,
    }
    WSData.economy_data = {}
    WSData.load_save_data(_save)

    var _summary: Dictionary = EconomyDebugUtils.get_debug_summary()
    _check("读档后调试流水还在（1 条）", int(_summary["log_count"]) == 1, "实际 " + str(_summary["log_count"]))
    _check("读档后累计加钱还在", int(_summary["money_added"]) == 1000, "实际 " + str(_summary["money_added"]))
    _check("读档后钱不变", WSData.get_player_money() == _money_before + 1000, "实际 " + str(WSData.get_player_money()))
    _check(
        "读档后账本里的其他收入还在",
        int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) == _income_before + 1000,
        "实际 " + str(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    )

    var _bad_save: Dictionary = _save.duplicate(false)
    _bad_save["economy_data"] = {"debug_data": "坏了"}
    WSData.load_save_data(_bad_save)
    _check("debug_data 类型不对时按空处理", int(EconomyDebugUtils.get_debug_summary()["log_count"]) == 0)

    var _bad_save2: Dictionary = _save.duplicate(false)
    _bad_save2["economy_data"] = {"debug_data": {"log": "不是数组", "money_added": "不是数字"}}
    WSData.load_save_data(_bad_save2)
    var _summary2: Dictionary = EconomyDebugUtils.get_debug_summary()
    _check(
        "debug_data 字段类型不对时补默认值",
        int(_summary2["log_count"]) == 0 and int(_summary2["money_added"]) == 0,
        "实际 " + str(_summary2)
    )


# 8. 老存档：没有 economy_data 这个键，读进来不崩，调试操作照常能用
func _test_old_save() -> void :
    var _money_before: int = WSData.get_player_money()
    var _old_save: Dictionary = {
        "system_counter": 30.0,
        "player_data": WSData.player_data,
        "last_wage_date_counter": 0.0,
        "unpaid_wages": 0,
    }
    WSData.economy_data = {"debug_data": {"log": [{"day": 1, "action": "add_money", "amount": 1.0}]}}
    WSData.load_save_data(_old_save)

    _check(
        "老存档读取后 economy_data 里没有 debug_data",
        not WSData.economy_data.has(EconomyDebugConstants.DEBUG_DATA_KEY),
        "实际 " + str(WSData.economy_data)
    )
    _check("老存档读取后读数不崩", EconomyDebugUtils.get_status().has("days_left"))
    _check("老存档读取后钱不变", WSData.get_player_money() == _money_before, "实际 " + str(WSData.get_player_money()))
    _check("老存档里调试操作能用", EconomyDebugUtils.add_money(100))
    _check(
        "老存档里加钱后调试数据建起来了",
        int(EconomyDebugUtils.get_debug_summary()["money_added"]) == 100,
        "实际 " + str(EconomyDebugUtils.get_debug_summary()["money_added"])
    )


# 9. 真实大地图：场景里挂着调试面板，真实的 get_save_data() 带着调试数据，读档后还在
func _test_real_world() -> void :
    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    _check("大地图场景能加载", _scene_res != null)
    if _scene_res == null:
        return

    var _mworld: Node = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    var _world_panel: EconomyDebugInterface = _mworld.get_node_or_null("CanvasLayer/EconomyDebugInterface")
    _check("大地图里挂着调试面板", _world_panel != null)
    if _world_panel != null:
        _check("大地图里的面板默认收起", not _world_panel.is_panel_open())
        _world_panel.toggle()
        _check("大地图里的面板能呼出", _world_panel.is_panel_open())
        var _world_status: Label = _world_panel.find_child("Status", true, false) as Label
        _check(
            "大地图里的面板读数不崩",
            _world_status != null and _world_status.text.contains("第 "),
            "实际 " + str(_world_status.text if _world_status != null else "")
        )

    var _money_before: int = WSData.get_player_money()
    var _income_before: int = int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    var _log_before: int = int(EconomyDebugUtils.get_debug_summary()["log_count"])
    _check("真实大地图里调试加钱能用", EconomyDebugUtils.add_money(777))

    var _save: Dictionary = WSData.get_save_data()
    _check("真实存档里有 economy_data", _save.has("economy_data"))
    _check(
        "真实存档里有 debug_data",
        (_save.get("economy_data", {}) as Dictionary).has(EconomyDebugConstants.DEBUG_DATA_KEY)
    )

    WSData.economy_data = {}
    WSData.load_save_data(_save)
    _check(
        "真实读档后调试流水还在（多 1 条）",
        int(EconomyDebugUtils.get_debug_summary()["log_count"]) == _log_before + 1,
        "前 " + str(_log_before) + " 后 " + str(EconomyDebugUtils.get_debug_summary()["log_count"])
    )
    _check("真实读档后钱不变", WSData.get_player_money() == _money_before + 777, "实际 " + str(WSData.get_player_money()))
    _check(
        "真实读档后账本里调试加的钱还在",
        int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0)) == _income_before + 777,
        "实际 " + str(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_OTHER_INCOME, 0))
    )

    _mworld.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 开关关闭时

func _test_disabled() -> void :
    _check("调试开关是关闭的", not EconomyDebugUtils.is_enabled())

    if _panel != null and is_instance_valid(_panel):
        _panel.queue_free()
    _panel = DEBUG_INTERFACE.instantiate()
    add_child(_panel)

    _check("面板节点不显示", not _panel.visible)
    _check("面板没有搭出来", _panel.get_node_or_null("DebugPanel") == null)
    _check("面板是收起的", not _panel.is_panel_open())
    _check("没有触屏入口", _panel.get_node_or_null("DebugEntry") == null)

    var _money_before: int = WSData.get_player_money()
    _check("加钱被拒绝", not EconomyDebugUtils.add_money(1000))
    _check("扣钱被拒绝", not EconomyDebugUtils.spend_money(1000))
    _check("加声望被拒绝", not EconomyDebugUtils.add_reputation(5.0))
    _check("清除返回 0", EconomyDebugUtils.clear_debug_data() == 0)
    _check("钱没变", WSData.get_player_money() == _money_before, "实际 " + str(WSData.get_player_money()))

    _panel.toggle()
    _check("toggle 无效", not _panel.is_panel_open())
