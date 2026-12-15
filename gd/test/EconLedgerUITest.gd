# 经营支柱 M1 + 3c: 账本界面与三个反馈组件的实测
#
# 在真实项目里加载 IncomeDetailInterface（账本界面），喂真实数据，核对：
#   - 默认屏只有「一句结论 + 4 行」：结论句只由净利润生成，4 行是 净利润 / 税收 / 军饷 / 其他收支
#   - 默认屏不展开明细、没有滚动条；明细默认收起，点按钮展开、再点收起
#   - 明细里是原来的全部行，且不许出现任何按钮（调试按钮不许进玩家界面）
#   - RollingNumberLabel 能从 0 滚到目标值，滚完发信号
#   - DeltaLabel 的箭头和颜色按涨跌取
#   - FloatingText 能在 1 秒后自己消失
#   - 金币音效能播
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-5.0-remake \
#     res://tscn/test/EconLedgerUITest.tscn
extends Node

const INCOME_DETAIL_MASK = preload("res://tscn/game/interface/ws/IncomeDetailMaskInterface.tscn")
const ROLLING_NUMBER_LABEL = preload("res://tscn/game/interface/ws/RollingNumberLabel.tscn")
const DELTA_LABEL = preload("res://tscn/game/interface/ws/DeltaLabel.tscn")
const FLOATING_TEXT = preload("res://tscn/game/interface/ws/FloatingText.tscn")

var _pass: int = 0
var _fail: int = 0
var _roll_done: Array = []


func _ready() -> void :
    _reset_state(100000, 10.0)
    _fill_ledger_data()

    await _test_ledger_interface()
    await _test_rolling_number()
    await _test_delta_label()
    await _test_floating_text()

    print("ECON_LEDGER_UI_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _reset_state(_money: int, _day: float) -> void :
    WSData.player_data = {
        "money": _money,
        "team": [],
        "goods": [],
        "morale": 60.0,
    }
    WSData.system_counter = _day
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}


# 造一份「上期已结算 + 本期进行中」的账本数据
func _fill_ledger_data() -> void :
    EconomyUtils.record_income(6600, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(300, EconomyConstants.CATEGORY_WAGE)
    EconomyUtils.record_spend(1200, EconomyConstants.CATEGORY_BUILD)
    WSData.player_data["money"] = 100000 + 6600 - 300 - 1200
    WSData.system_counter = 20.0
    EconomyUtils.close_period_if_needed()

    # 本期：税收 2000、军饷 400、建设 500，另有 300 没单独记（落到其他收入）
    EconomyUtils.record_income(2000, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(400, EconomyConstants.CATEGORY_WAGE)
    EconomyUtils.record_spend(500, EconomyConstants.CATEGORY_BUILD)
    WSData.player_data["money"] = WSData.get_player_money() + 2000 - 400 - 500 + 300
    WSData.system_counter = 25.0


func _count_rows(_root: Node, _type: String) -> int :
    var _count: int = 0
    for _child in _root.get_children():
        if _child is DeltaLabel:
            _count += 1
        _count += _count_rows(_child, _type)
    return _count


func _find_rolling_labels(_root: Node, _result: Array) -> void :
    for _child in _root.get_children():
        if _child is RollingNumberLabel:
            _result.append(_child)
        _find_rolling_labels(_child, _result)


func _find_buttons(_root: Node, _result: Array) -> void :
    for _child in _root.get_children():
        if _child is Button:
            _result.append(_child)
        _find_buttons(_child, _result)


# 默认屏的 4 行（带 econ_summary_row 标记的 HBox）
func _find_summary_rows(_interface: Control) -> Array :
    var _result: Array = []
    for _child in _interface.summary_root_node.get_children():
        if _child is HBoxContainer and _child.has_meta("econ_summary_row"):
            _result.append(_child)
    return _result


# 取一行的 行名 / 本期金额 / 上期对比（没有对比时 compare 为空）
func _summary_texts(_row: HBoxContainer) -> Dictionary :
    var _name: String = ""
    var _value: String = ""
    var _compare: String = ""
    for _child in _row.get_children():
        if _child is Label:
            _name = _child.text
        elif _child is VBoxContainer:
            var _labels: Array = []
            for _sub in _child.get_children():
                if _sub is Label:
                    _labels.append(_sub)
            if _labels.size() >= 1:
                _value = _labels[0].text
            if _labels.size() >= 2 and _labels[1].visible:
                _compare = _labels[1].text
    return {"name": _name, "value": _value, "compare": _compare}


# ------------------------------------------------------------------ 1. 账本界面

func _test_ledger_interface() -> void :
    var _mask: = INCOME_DETAIL_MASK.instantiate()
    add_child(_mask)
    _mask.init()
    await get_tree().process_frame

    var _interface: Control = _mask.income_detail_interface_node
    _check("账本界面能打开", _interface != null)

    var _title: Label = _interface.title_node
    _check("标题是「经营账本」", _title.text == EconomyTextConstants.TITLE_LEDGER, "实际 " + _title.text)

    # 用代码新建的行必须继承项目的像素字体，不能落到引擎内置字体上
    var _pixel_font_path: String = "res://resource/font/fusion-pixel-12px-monospaced-zh_hans.ttf"
    var _rows: Array = _find_summary_rows(_interface)
    var _row_label: Label = null
    if not _rows.is_empty():
        for _sub in _rows[0].get_children():
            if _sub is Label:
                _row_label = _sub
                break
    _check(
        "默认屏行名用项目像素字体",
        _row_label != null and _row_label.get_theme_font("font").resource_path == _pixel_font_path,
        "实际 " + ("" if _row_label == null else _row_label.get_theme_font("font").resource_path)
    )

    # ---------------- 默认屏：一句结论 + 4 行

    _check("默认屏只有 4 行", _rows.size() == 4, "实际 " + str(_rows.size()))

    var _names: Array = []
    for _row in _rows:
        _names.append(_summary_texts(_row)["name"])
    var _expect_names: Array = [
        EconomyTextConstants.ROW_NET_PROFIT,
        EconomyTextConstants.ROW_TAX,
        EconomyTextConstants.ROW_WAGE,
        EconomyTextConstants.ROW_OTHER_NET,
    ]
    _check("4 行是 净利润 / 税收 / 军饷 / 其他收支", _names == _expect_names, "实际 " + str(_names))

    # 本期：税收 2000、军饷 400、建设 500、另有 300 没单独记 → 净利润 1400
    # 其他收支 = (0 - 500) + 300 = -200
    # 上期：税收 6600、军饷 300、建设 1200 → 净利润 5100，其他收支 -1200
    var _net_texts: Dictionary = _summary_texts(_rows[0])
    _check("净利润行显示 +1,400 德里", _net_texts["value"] == "+1,400 德里", "实际 " + _net_texts["value"])
    _check(
        "净利润行带上期对比",
        _net_texts["compare"] == "上期 5,100 → 本期 1,400",
        "实际 " + _net_texts["compare"]
    )
    var _tax_texts: Dictionary = _summary_texts(_rows[1])
    _check("税收行显示 2,000 德里", _tax_texts["value"] == "2,000 德里", "实际 " + _tax_texts["value"])
    _check("税收行带上期对比", _tax_texts["compare"] == "上期 6,600 → 本期 2,000", "实际 " + _tax_texts["compare"])
    var _wage_texts: Dictionary = _summary_texts(_rows[2])
    _check("军饷行显示 400 德里", _wage_texts["value"] == "400 德里", "实际 " + _wage_texts["value"])
    var _other_texts: Dictionary = _summary_texts(_rows[3])
    _check(
        "其他收支 = 收入里除税收外的全部 − 支出里除军饷外的全部（-200）",
        _other_texts["value"] == "-200 德里",
        "实际 " + _other_texts["value"]
    )
    _check(
        "其他收支行带上期对比",
        _other_texts["compare"] == "上期 -1,200 → 本期 -200",
        "实际 " + _other_texts["compare"]
    )

    # 结论句：只由净利润生成
    var _head: Label = _interface.conclusion_head_node
    _check("结论句是「这 20 天净赚」", _head.text == "这 20 天净赚", "实际 " + _head.text)
    var _net_node: RollingNumberLabel = _interface.net_profit_node
    _check("结论句的数字是滚动数字", _net_node != null)
    _check("结论句数字滚到 1,400", _net_node.value == 1400, "实际 " + str(_net_node.value))
    _check("结论句数字是绿色（赚钱）", _net_node.modulate == CommonConstants.COLOR_ENUM.GREEN, "实际 " + str(_net_node.modulate))

    # 一屏放得下：第 4 行的底边还在账本底板里面
    var _background: Control = _interface.get_node("Background")
    var _last_row: Control = _rows[3]
    _check(
        "默认屏 4 行都在底板里，不用滚动",
        _last_row.global_position.y + _last_row.size.y <= _background.global_position.y + _background.size.y,
        "行底 " + str(_last_row.global_position.y + _last_row.size.y) + " 底板底 " + str(_background.global_position.y + _background.size.y)
    )

    # 没有领地 → 待结算税收是 0 → 明细里那行小字不出现
    _check("待结算税收为 0 时不显示那行小字", _find_text(_interface.v_box_container_node, "待结算税收") == "")

    # 待结算税收非 0 → 只出现在明细里，默认屏还是只有结论 + 4 行（方案第六节）
    _interface.set_pending_tax(330)
    _interface.set_detail_expanded(false)
    _check("默认屏不出现待结算税收", not _interface.pending_tax_root_node.visible)
    var _pending_text: String = _find_text(_interface.v_box_container_node, "待结算税收")
    _check("明细里出现待结算税收的小字", _pending_text != "", "实际 " + _pending_text)
    _check("待结算税收的小字带千分位金额", _pending_text.contains("330"), "实际 " + _pending_text)
    _check("默认屏还是只有 4 行", _find_summary_rows(_interface).size() == 4, "实际 " + str(_find_summary_rows(_interface).size()))
    _interface.set_pending_tax(0)
    _check("待结算税收回到 0 → 小字又不见了", _find_text(_interface.v_box_container_node, "待结算税收") == "")

    # ---------------- 明细：默认收起

    _check("明细默认收起", not _interface.detail_scroll_node.visible)
    _check(
        "明细按钮写着「明细」",
        _interface.detail_toggle_node.text == EconomyTextConstants.BTN_DETAIL,
        "实际 " + _interface.detail_toggle_node.text
    )

    # 1 行结论 + 5 行收入 + 6 行支出 = 12 个滚动数字（默认屏 1 个 + 明细 11 个）；第五轮加了 3 行货铺账
    var _rolling: Array = []
    _find_rolling_labels(_interface, _rolling)
    _check("界面里有 12 个滚动数字（结论 1 + 明细 11）", _rolling.size() == 12, "实际 " + str(_rolling.size()))
    _check(
        "滚动数字用项目像素字体",
        _rolling.size() > 0 and _rolling[0].get_theme_font("font").resource_path == _pixel_font_path,
        "实际 " + ("" if _rolling.is_empty() else _rolling[0].get_theme_font("font").resource_path)
    )
    _check("明细里有 11 个涨跌箭头（5 收入 + 6 支出）", _count_rows(_interface, "DeltaLabel") == 11, "实际 " + str(_count_rows(_interface, "DeltaLabel")))

    # 明细的行数：收入小节 + 5 收入行 + 2 预留行 + 支出小节 + 6 支出行 + 发饷预警 + 领地小节 + 底部提示框
    var _detail_row_count: int = _interface.v_box_container_node.get_child_count()
    _check("明细有 18 行", _detail_row_count == 18, "实际 " + str(_detail_row_count))

    # 明细里不许有按钮（调试按钮不许进玩家界面）
    var _detail_buttons: Array = []
    _find_buttons(_interface.detail_scroll_node, _detail_buttons)
    _check("明细里没有任何按钮（没有调试按钮）", _detail_buttons.is_empty(), "实际 " + str(_detail_buttons.size()))

    # 预留行：贸易、悬赏各一行，金额显示「无」
    var _no_data_count: int = 0
    for _child in _interface.v_box_container_node.get_children():
        if _child is HBoxContainer:
            for _sub in _child.get_children():
                if _sub is Label and _sub.text == EconomyTextConstants.ROW_NO_DATA:
                    _no_data_count += 1
    _check("有 2 行预留行（贸易、悬赏）显示「无」", _no_data_count == 2, "实际 " + str(_no_data_count))

    # 预警行（在明细里）：没有军饷（队伍为空）时不该报警
    var _found_alert: bool = false
    for _child in _interface.v_box_container_node.get_children():
        if _child is Label and _child.text.contains(EconomyTextConstants.ALERT_ENOUGH):
            _found_alert = true
    _check("没有军饷时显示「军饷够发」", _found_alert)

    # 等滚动结束（0.8 秒）
    await get_tree().create_timer(1.2, true).timeout
    _check("结论句最终是「这 20 天净赚 1,400 德里」", _head.text + " " + _net_node.text == "这 20 天净赚 1,400 德里", "实际 " + _head.text + " " + _net_node.text)

    # ---------------- 点「明细」展开，再点收起

    _interface.detail_toggle_node.custom_pressed.emit()
    await get_tree().process_frame
    _check("点一下明细 → 展开", _interface.detail_scroll_node.visible)
    _check("展开后 4 行让位给明细", not _interface.summary_root_node.visible)
    _check(
        "展开后按钮写着「收起」",
        _interface.detail_toggle_node.text == EconomyTextConstants.BTN_DETAIL_BACK,
        "实际 " + _interface.detail_toggle_node.text
    )
    _check("展开后明细的行数不变", _interface.v_box_container_node.get_child_count() == _detail_row_count)

    _interface.detail_toggle_node.custom_pressed.emit()
    await get_tree().process_frame
    _check("再点一下 → 收起", not _interface.detail_scroll_node.visible)
    _check("收起后 4 行回来", _interface.summary_root_node.visible)

    # 欠饷 500：离发饷还有 15 天（第 25 天），现金 100 不够 → 界面也要标红
    WSData.unpaid_wages = 500
    WSData.player_data["money"] = 100
    _mask.queue_free()
    await get_tree().process_frame

    var _mask_far: = INCOME_DETAIL_MASK.instantiate()
    add_child(_mask_far)
    _mask_far.init()
    var _far_text: String = _find_alert_text(_mask_far)
    _check("离发饷还有 15 天但钱不够 → 界面也标红", _far_text.contains("还差 400 德里"), "实际 " + _far_text)
    _check("消息栏的 is_warning 仍为假（只有发饷前 3 天才发消息）", not bool(EconomyUtils.get_wage_warning().get("is_warning", true)))
    _mask_far.queue_free()
    await get_tree().process_frame

    # 还剩 3 天 + 钱不够 → 该报警
    WSData.system_counter = 37.0
    var _mask2: = INCOME_DETAIL_MASK.instantiate()
    add_child(_mask2)
    _mask2.init()
    var _alert_text: String = _find_alert_text(_mask2)
    _check("发饷前 3 天钱不够 → 界面出现红色预警", _alert_text.contains("还差 400 德里"), "实际 " + _alert_text)
    _mask2.queue_free()
    await get_tree().process_frame


# 找某个节点下面第一段包含关键字的文字
func _find_text(_root: Node, _keyword: String) -> String :
    for _child in _root.get_children():
        if _child is Label and _child.text.contains(_keyword):
            return _child.text
        var _sub_text: String = _find_text(_child, _keyword)
        if _sub_text != "":
            return _sub_text
    return ""


func _find_alert_text(_mask: Node) -> String :
    for _child in _mask.income_detail_interface_node.v_box_container_node.get_children():
        if _child is Label and _child.text.contains("天发饷"):
            return _child.text
    return ""

# ------------------------------------------------------------------ 2. 数字滚动

func _test_rolling_number() -> void :
    var _node: RollingNumberLabel = ROLLING_NUMBER_LABEL.instantiate()
    add_child(_node)
    _node.suffix = " 德里"
    _node.set_value_instant(0)

    _check("金额格式带千分位", RollingNumberLabel.format_amount(1234567) == "1,234,567")
    _check("负数带减号", RollingNumberLabel.format_amount(-1240) == "-1,240")
    _check("0 显示 0", RollingNumberLabel.format_amount(0) == "0")

    _roll_done.clear()
    _node.roll_finished.connect(func(_v: int) -> void: _roll_done.append(_v))
    _node.set_value(5000)
    _check("开始滚动", _node.is_rolling())
    _check("滚动中显示的不是最终值", _node.text != "5,000 德里", "实际 " + _node.text)

    await get_tree().create_timer(1.1, true).timeout
    _check("滚完显示 5,000 德里", _node.text == "5,000 德里", "实际 " + _node.text)
    _check("滚完发了 roll_finished 信号", _roll_done.size() == 1 and _roll_done[0] == 5000, "实际 " + str(_roll_done))
    _node.queue_free()


# ------------------------------------------------------------------ 3. 涨跌箭头

func _test_delta_label() -> void :
    var _node: DeltaLabel = DELTA_LABEL.instantiate()
    add_child(_node)

    _node.set_compare(1440, 1200)
    _check("涨：显示 +240", _node.delta_node.text == "+240", "实际 " + _node.delta_node.text)
    _check("涨：绿色", _node.delta_node.modulate == CommonConstants.COLOR_ENUM.GREEN, "实际 " + str(_node.delta_node.modulate))

    _node.set_compare(900, 1200)
    _check("跌：显示 -300", _node.delta_node.text == "-300", "实际 " + _node.delta_node.text)
    _check("跌：红色", _node.delta_node.modulate == CommonConstants.COLOR_ENUM.RED, "实际 " + str(_node.delta_node.modulate))

    _node.invert_color = true
    _node.set_compare(1440, 1200)
    _check("支出行反色：涨显示红色", _node.delta_node.modulate == CommonConstants.COLOR_ENUM.RED, "实际 " + str(_node.delta_node.modulate))

    _node.invert_color = false
    _node.set_delta(0)
    _check("持平：显示「持平」", _node.delta_node.text == "持平", "实际 " + _node.delta_node.text)

    _node.clear()
    _check("没有数据时整行隐藏", not _node.visible)
    _node.queue_free()


# ------------------------------------------------------------------ 4. 飘字

func _test_floating_text() -> void :
    var _layer: = Control.new()
    add_child(_layer)

    var _node: FloatingText = FLOATING_TEXT.instantiate()
    var _finished: Array = []
    _node.finished.connect(func() -> void: _finished.append(true))
    _node.pop_amount(_layer, Vector2(200, 100), 240)
    _check("飘字已加入界面", _layer.get_child_count() == 1)
    _check("飘字文字是 +240", _node.label_node.text == "+240", "实际 " + _node.label_node.text)
    _check("飘字是绿色", _node.label_node.modulate == CommonConstants.COLOR_ENUM.GREEN)

    await get_tree().create_timer(1.3, true).timeout
    _check("1 秒后自己消失", _layer.get_child_count() == 0, "实际还剩 " + str(_layer.get_child_count()))
    _check("消失前发了 finished 信号", _finished.size() == 1)
    _layer.queue_free()
