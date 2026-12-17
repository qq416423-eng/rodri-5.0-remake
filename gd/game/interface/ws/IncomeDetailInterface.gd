class_name IncomeDetailInterface extends Control

# 账本界面（经营支柱 3c：默认屏简化）
#
# 默认屏只留「一句结论 + 4 行」：
#   结论句只由净利润生成（这 20 天净赚 X 德里 / 亏了 X 德里），不拿其他收支当主角。
#   4 行 = 净利润 / 税收 / 军饷 / 其他收支，每行右侧带「上期 X → 本期 Y」。
#   待结算税收非 0 时在下面补一行小字（它不算在 4 行里）。
# 其余全部收进「明细」：默认收起，点按钮展开，再点收起。展开时明细占满下半屏并可滚动。
# 税率在明细里是只读的，改税率找村庄厅的税务官。

@onready var title_node: Label = $Background / TitleBackground / Title
@onready var conclusion_root_node: HBoxContainer = $Background / ConclusionRoot
@onready var conclusion_head_node: Label = $Background / ConclusionRoot / ConclusionHead
@onready var detail_toggle_node: Button = $Background / DetailToggle
@onready var summary_root_node: VBoxContainer = $Background / SummaryRoot
@onready var pending_tax_root_node: VBoxContainer = $Background / SummaryRoot / PendingTaxRoot
@onready var detail_scroll_node: ScrollContainer = $Background / DetailScroll
@onready var v_box_container_node: VBoxContainer = $Background / DetailScroll / VBoxContainer
@onready var remark_root_node: NinePatchRect = $Background / DetailScroll / VBoxContainer / RemarkRoot
@onready var remark_node: Label = $Background / DetailScroll / VBoxContainer / RemarkRoot / Remark

const KEY_VALUE_ITEM_INFO = preload("res://tscn/game/interface/ws/KeyValueItemInfo.tscn")
const ROLLING_NUMBER_LABEL = preload("res://tscn/game/interface/ws/RollingNumberLabel.tscn")
const DELTA_LABEL = preload("res://tscn/game/interface/ws/DeltaLabel.tscn")
const FLOATING_TEXT = preload("res://tscn/game/interface/ws/FloatingText.tscn")

# 项目正文用的像素字体主题（18 号）。滚动容器自带的主题没有默认字体，
# 不设的话用代码新建的 Label 会落到引擎内置字体上，和界面其它文字不是一套。
const FONT_THEME = preload("res://tres/fontTheme/font_3.tres")

signal close_sign()

const _SETTLEMENT_INTERVAL_DAYS = TeamConfig.WAGES_INTERVAL_DAYS

# 默认屏 4 行的高度。4 行 + 行距要在一屏里放得下，不出现滚动条
const SUMMARY_ROW_HEIGHT: int = 76

# 界面配色：沿用项目 CommonConstants 里的颜色，不另造色值
var _color_up: Color = CommonConstants.COLOR_ENUM.GREEN
var _color_down: Color = CommonConstants.COLOR_ENUM.RED
var _color_section: Color = CommonConstants.COLOR_ENUM.YELLOW
var _color_warn: Color = MessageConstants.MESSAGE_COLOR_ENUM.DANGER
var _color_placeholder: Color = CommonConstants.COLOR_ENUM.GREY

# 本期累计和上期记录（init 时读一次）
var _current: Dictionary = {}
var _last: Dictionary = {}

# 明细是否展开（默认收起）
var _detail_expanded: bool = false
# 待结算税收合计（0 时不显示那行小字）
var _pending_tax_total: int = 0
var _pending_tax_label_node: Label = null
# 结论句里的净利润滚动数字
var net_profit_node: RollingNumberLabel = null


func init() -> void :
    CommonUtils.set_text(title_node, EconomyTextConstants.TITLE_LEDGER)

    # 让用代码新建的行继承项目的像素字体
    conclusion_root_node.theme = FONT_THEME
    summary_root_node.theme = FONT_THEME
    pending_tax_root_node.theme = FONT_THEME
    v_box_container_node.theme = FONT_THEME

    _current = EconomyUtils.get_current()
    _last = EconomyUtils.get_last_period()

    _build_conclusion()
    _build_summary()
    _build_detail()

    # 明细默认收起：默认屏只有结论 + 4 行，不需要滚动
    set_detail_expanded(false)

    # 开账本时响一下金币声（有收入才响）
    if int(_current.get("net_profit", 0)) != 0:
        GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)


# ------------------------------------------------------------------ 一句结论（只由净利润生成）

func _build_conclusion() -> void :
    var _net: int = int(_current.get("net_profit", 0))
    var _days: String = str(_SETTLEMENT_INTERVAL_DAYS)

    net_profit_node = ROLLING_NUMBER_LABEL.instantiate()
    net_profit_node.add_theme_font_size_override("font_size", 24)
    net_profit_node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    net_profit_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    net_profit_node.suffix = " " + EconomyConstants.MONEY_UNIT
    net_profit_node.duration = EconomyConfig.ROLL_DURATION
    conclusion_root_node.add_child(net_profit_node)

    # 赚：这 20 天净赚 1,400 德里（绿）
    # 亏：这 20 天亏了 1,400 德里（红，数字取绝对值，句子里已经有「亏了」）
    # 平：这 20 天不赚不亏
    if _net > 0:
        CommonUtils.set_text(conclusion_head_node, StringUtils.replace(EconomyTextConstants.CONCLUSION_PROFIT, [_days]))
        net_profit_node.set_color(_color_up)
        net_profit_node.set_value(_net)
    elif _net < 0:
        CommonUtils.set_text(conclusion_head_node, StringUtils.replace(EconomyTextConstants.CONCLUSION_LOSS, [_days]))
        net_profit_node.set_color(_color_down)
        net_profit_node.set_value( - _net)
    else:
        CommonUtils.set_text(conclusion_head_node, StringUtils.replace(EconomyTextConstants.CONCLUSION_EVEN, [_days]))
        net_profit_node.set_value_instant(0)

    # 赚到钱的那一刻有演出：净利润在数字上方飘一下
    if _net != 0:
        _pop_net_profit_float_later(net_profit_node, _net)


# 容器的排版要等一帧才算好，所以飘字的位置等两帧再取
func _pop_net_profit_float_later(_value_node: RollingNumberLabel, _net: int) -> void :
    await get_tree().process_frame
    await get_tree().process_frame
    if not is_instance_valid(_value_node) or not is_inside_tree():
        return
    var _float_node: FloatingText = FLOATING_TEXT.instantiate()
    _float_node.theme = FONT_THEME
    _float_node.pop_amount(
        self,
        _value_node.global_position + Vector2(_value_node.size.x * 0.5, -8),
        _net,
        EconomyTextConstants.NET_PROFIT_FLOAT_SUFFIX
    )


# ------------------------------------------------------------------ 默认屏 4 行

func _build_summary() -> void :
    var _has_last: bool = not _last.is_empty()

    # 净利润：现金变化，正绿负红
    _add_summary_row(
        EconomyTextConstants.ROW_NET_PROFIT, "net_profit",
        int(_current.get("net_profit", 0)), int(_last.get("net_profit", 0)),
        _has_last, true, true
    )
    # 税收
    _add_summary_row(
        EconomyTextConstants.ROW_TAX, EconomyConstants.CATEGORY_TAX,
        int(_current.get(EconomyConstants.CATEGORY_TAX, 0)), int(_last.get(EconomyConstants.CATEGORY_TAX, 0)),
        _has_last, false, false
    )
    # 军饷 = 随行队伍军饷 + 设施工人军饷（两个都是发给人手的钱）
    _add_summary_row(
        EconomyTextConstants.ROW_WAGE, EconomyConstants.CATEGORY_WAGE,
        _wage_total(_current), _wage_total(_last),
        _has_last, false, false
    )
    # 其他收支：收入里除税收外的全部 − 支出里除军饷外的全部
    _add_summary_row(
        EconomyTextConstants.ROW_OTHER_NET, "other_net",
        _other_net(_current), _other_net(_last),
        _has_last, true, true
    )


# 军饷合计：队伍军饷 + 设施工人军饷
func _wage_total(_data: Dictionary) -> int :
    return int(_data.get(EconomyConstants.CATEGORY_WAGE, 0)) \
            + int(_data.get(EconomyConstants.CATEGORY_WAGE_FACILITY, 0))


# 其他收支 = 收入里除税收外的全部 − 支出里除军饷外的全部
# （货摊、建设退款、贸易、悬赏等进账算正，建设、买货等花销算负）
# 本期还没结算时，没单独记分类的进出在 get_current() 的 other_net 里，
# 结算过的上一期已经把它摊进 other_income / other_spend，所以这里读不到 other_net。
func _other_net(_data: Dictionary) -> int :
    var _income: int = 0
    for _category: String in EconomyConstants.INCOME_CATEGORY_LIST:
        if _category == EconomyConstants.CATEGORY_TAX:
            continue
        _income += int(_data.get(_category, 0))
    var _spend: int = 0
    for _category: String in EconomyConstants.SPEND_CATEGORY_LIST:
        if _category == EconomyConstants.CATEGORY_WAGE or _category == EconomyConstants.CATEGORY_WAGE_FACILITY:
            continue
        _spend += int(_data.get(_category, 0))
    return _income - _spend + int(_data.get("other_net", 0))


# 一行：图标 + 行名 + 右侧（本期金额 + 上期对比）
func _add_summary_row(
    _row_name: String, _icon_key: String,
    _value: int, _last_value: int, _has_last: bool,
    _color_by_sign: bool, _show_plus_sign: bool
) -> void :
    var _row: = HBoxContainer.new()
    _row.custom_minimum_size = Vector2(0, SUMMARY_ROW_HEIGHT)
    _row.add_theme_constant_override("separation", 8)
    _row.set_meta("econ_summary_row", _row_name)
    summary_root_node.add_child(_row)

    var _icon_texture: Texture2D = _get_row_icon(_icon_key, _row_name)
    if _icon_texture != null:
        _row.add_child(EconomyUiKit.make_icon(_icon_texture, Vector2(_icon_texture.get_width(), _icon_texture.get_height())))
    else:
        var _icon_node: = ColorRect.new()
        _icon_node.color = _color_placeholder
        _icon_node.custom_minimum_size = Vector2(12, 12)
        _icon_node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        _row.add_child(_icon_node)

    var _name_node: = Label.new()
    _name_node.text = _row_name
    _name_node.custom_minimum_size = Vector2(96, 0)
    _name_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _row.add_child(_name_node)

    var _value_box: = VBoxContainer.new()
    _value_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _value_box.alignment = BoxContainer.ALIGNMENT_CENTER
    _value_box.add_theme_constant_override("separation", 0)
    _row.add_child(_value_box)

    var _value_node: = Label.new()
    _value_node.text = _format_money(_value, _show_plus_sign)
    _value_node.add_theme_font_size_override("font_size", 22)
    _value_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    if _color_by_sign:
        if _value > 0:
            _value_node.add_theme_color_override("font_color", _color_up)
        elif _value < 0:
            _value_node.add_theme_color_override("font_color", _color_down)
    _value_box.add_child(_value_node)

    # 上期对比：没有上期就只显示本期，不写「首期」占位
    var _compare_node: = Label.new()
    _compare_node.add_theme_font_size_override("font_size", 14)
    _compare_node.add_theme_color_override("font_color", _color_placeholder)
    _compare_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    if _has_last:
        _compare_node.text = StringUtils.replace(
            EconomyTextConstants.COMPARE_LAST_TO_NOW,
            [RollingNumberLabel.format_amount(_last_value), RollingNumberLabel.format_amount(_value)]
        )
    else:
        _compare_node.visible = false
    _value_box.add_child(_compare_node)


# 金额：千分位 + 单位，正数按需要带 +
func _format_money(_amount: int, _show_plus_sign: bool) -> String :
    var _sign: String = "+" if _show_plus_sign and _amount > 0 else ""
    return _sign + RollingNumberLabel.format_amount(_amount) + " " + EconomyConstants.MONEY_UNIT


# ------------------------------------------------------------------ 明细：展开 / 收起

func is_detail_expanded() -> bool:
    return _detail_expanded


func set_detail_expanded(_expanded: bool) -> void :
    _detail_expanded = _expanded
    # 展开时 4 行让位给明细，明细才有整块地方滚动
    summary_root_node.visible = not _expanded
    pending_tax_root_node.visible = false
    detail_scroll_node.visible = _expanded
    detail_toggle_node.text = EconomyTextConstants.BTN_DETAIL_BACK if _expanded else EconomyTextConstants.BTN_DETAIL


func _on_detail_toggle_custom_pressed() -> void :
    set_detail_expanded(not _detail_expanded)


# ------------------------------------------------------------------ 明细内容（原来的全部行）

func _build_detail() -> void :
    _add_section_title(EconomyTextConstants.TITLE_SECTION_INCOME)
    _add_ledger_row(EconomyTextConstants.ROW_TAX, EconomyConstants.CATEGORY_TAX, false)
    _add_ledger_row(EconomyTextConstants.ROW_STALL, EconomyConstants.CATEGORY_STALL, false)
    _add_ledger_row(EconomyTextConstants.ROW_BUILD_REFUND, EconomyConstants.CATEGORY_BUILD_REFUND, false)
    _add_ledger_row(EconomyTextConstants.ROW_SHOP_WITHDRAW, EconomyConstants.CATEGORY_SHOP_WITHDRAW, false)
    _add_ledger_row(EconomyTextConstants.ROW_OTHER_INCOME, EconomyConstants.CATEGORY_OTHER_INCOME, false)
    # 贸易和悬赏的账还没做（M2、M3），先占一行，数字等逻辑层加了分类再接
    _add_placeholder_row(EconomyTextConstants.ROW_TRADE)
    _add_placeholder_row(EconomyTextConstants.ROW_BOUNTY)

    _add_section_title(EconomyTextConstants.TITLE_SECTION_SPEND)
    _add_ledger_row(EconomyTextConstants.ROW_WAGE, EconomyConstants.CATEGORY_WAGE, true)
    _add_ledger_row(EconomyTextConstants.ROW_WAGE_FACILITY, EconomyConstants.CATEGORY_WAGE_FACILITY, true)
    _add_ledger_row(EconomyTextConstants.ROW_BUILD_SPEND, EconomyConstants.CATEGORY_BUILD, true)
    _add_ledger_row(EconomyTextConstants.ROW_SHOP_RENT, EconomyConstants.CATEGORY_SHOP_RENT, true)
    _add_ledger_row(EconomyTextConstants.ROW_SHOP_DEPOSIT, EconomyConstants.CATEGORY_SHOP_DEPOSIT, true)
    _add_ledger_row(EconomyTextConstants.ROW_OTHER_SPEND, EconomyConstants.CATEGORY_OTHER_SPEND, true)

    _add_wage_warning_row()

    _add_fief_rows()

    _update_remark()

    # 底部提示框固定放在明细最后一行
    v_box_container_node.move_child(remark_root_node, v_box_container_node.get_child_count() - 1)


# ------------------------------------------------------------------ 收入 / 支出 行

func _add_ledger_row(_row_name: String, _category: String, _is_spend: bool) -> void :
    var _value: int = int(_current.get(_category, 0))

    var _row: = _create_row(_category, _row_name)

    var _value_node: RollingNumberLabel = ROLLING_NUMBER_LABEL.instantiate()
    _value_node.custom_minimum_size = Vector2(112, 0)
    _value_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _value_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _value_node.suffix = " " + EconomyConstants.MONEY_UNIT
    _row.add_child(_value_node)
    _value_node.set_value(_value)

    # 和上期比：支出涨了是坏事，所以支出行的箭头颜色反过来
    var _delta_node: DeltaLabel = DELTA_LABEL.instantiate()
    _delta_node.invert_color = _is_spend
    _delta_node.color_up = _color_up
    _delta_node.color_down = _color_down
    _row.add_child(_delta_node)
    if _last.is_empty():
        _delta_node.clear()
    else:
        _delta_node.set_compare(_value, int(_last.get(_category, 0)))


# 预留行：逻辑层还没有这个分类，显示「无」
func _add_placeholder_row(_row_name: String) -> void :
    var _row: = _create_row("", _row_name)

    var _no_data_node: = Label.new()
    _no_data_node.text = EconomyTextConstants.ROW_NO_DATA
    _no_data_node.custom_minimum_size = Vector2(112, 0)
    _no_data_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _no_data_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _no_data_node.add_theme_color_override("font_color", _color_placeholder)
    _row.add_child(_no_data_node)


# 一行的公共部分：色块图标 + 行名。返回这一行的容器，金额和箭头由调用方往里加
func _create_row(_icon_key: String, _row_name: String, _name_width: int = 112) -> HBoxContainer:
    var _row: = HBoxContainer.new()
    _row.add_theme_constant_override("separation", 8)
    v_box_container_node.add_child(_row)

    var _icon_texture: Texture2D = _get_row_icon(_icon_key, _row_name)
    if _icon_texture != null:
        _row.add_child(EconomyUiKit.make_icon(_icon_texture, Vector2(_icon_texture.get_width(), _icon_texture.get_height())))
    else:
        var _icon_node: = ColorRect.new()
        _icon_node.color = _color_placeholder
        _icon_node.custom_minimum_size = Vector2(12, 12)
        _icon_node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        _row.add_child(_icon_node)

    var _name_node: = Label.new()
    _name_node.text = _row_name
    _name_node.custom_minimum_size = Vector2(_name_width, 0)
    _row.add_child(_name_node)

    return _row


# 行首图标：按分类取游戏自带的小图标
func _get_row_icon(_icon_key: String, _row_name: String) -> Texture2D:
    match _icon_key:
        EconomyConstants.CATEGORY_TAX:
            return EconomyUiKit.small_icon("money_icon_16")
        EconomyConstants.CATEGORY_STALL:
            return EconomyUiKit.small_icon("exchange_goods_icon_24")
        EconomyConstants.CATEGORY_BUILD_REFUND:
            return EconomyUiKit.small_icon("build_icon_24")
        EconomyConstants.CATEGORY_SHOP_WITHDRAW:
            return EconomyUiKit.small_icon("money_icon_16")
        EconomyConstants.CATEGORY_OTHER_INCOME:
            return EconomyUiKit.small_icon("money_icon_14")
        EconomyConstants.CATEGORY_WAGE:
            return EconomyUiKit.small_icon("persion_icon_16")
        EconomyConstants.CATEGORY_WAGE_FACILITY:
            return EconomyUiKit.small_icon("build_icon_24")
        EconomyConstants.CATEGORY_BUILD:
            return EconomyUiKit.small_icon("small_hammer_percent_24")
        EconomyConstants.CATEGORY_SHOP_RENT:
            return EconomyUiKit.small_icon("subtract_10_icon")
        EconomyConstants.CATEGORY_SHOP_DEPOSIT:
            return EconomyUiKit.small_icon("exchange_goods_icon_24")
        EconomyConstants.CATEGORY_OTHER_SPEND:
            return EconomyUiKit.small_icon("subtract_10_icon")
        "net_profit":
            return EconomyUiKit.small_icon("money_icon_16")
        "other_net":
            return EconomyUiKit.small_icon("exchange_goods_icon_24")
        "tax_ratio":
            return EconomyUiKit.small_icon("king_icon_24")
        "daily_income":
            return EconomyUiKit.small_icon("time_icon_16")
        "happiness":
            return EconomyUiKit.small_icon("happiness_icon")
    if _row_name.contains("贸易"):
        return EconomyUiKit.small_icon("exchange_goods_icon_24")
    if _row_name.contains("悬赏"):
        return EconomyUiKit.small_icon("target_point")
    return null


func _add_section_title(_text: String) -> void :
    var _node: = Label.new()
    _node.text = _text
    _node.add_theme_color_override("font_color", _color_section)
    v_box_container_node.add_child(_node)


# ------------------------------------------------------------------ 发饷预警

func _add_wage_warning_row() -> void :
    # 设施工人军饷的估算值由每日链算好存在 economy_data 里
    var _facility_estimate: int = int(EconomyUtils.get_economy_data().get("facility_wage_estimate", 0))
    var _warning: Dictionary = EconomyUtils.get_wage_warning(_facility_estimate)

    var _node: = Label.new()
    _node.name = "WageWarningRow"
    _node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    v_box_container_node.add_child(_node)

    # 金额带千分位，不让玩家自己数零
    var _expected_text: String = RollingNumberLabel.format_amount(int(_warning["expected"]))
    var _money_text: String = RollingNumberLabel.format_amount(int(_warning["money"]))
    var _shortage_text: String = RollingNumberLabel.format_amount(int(_warning["shortage"]))

    # 只要现金不够就标红，不管离发饷还有几天。is_warning 只管消息栏那一条（发饷前 3 天才发）。
    if int(_warning.get("shortage", 0)) > 0:
        _node.text = StringUtils.replace(EconomyTextConstants.ALERT_DAYS_LEFT, [_warning["days_left"]]) \
                + "，" + StringUtils.replace(EconomyTextConstants.ALERT_EXPECTED, [_expected_text]) \
                + "，" + StringUtils.replace(EconomyTextConstants.ALERT_CASH, [_money_text]) \
                + "，" + StringUtils.replace(EconomyTextConstants.ALERT_SHORTAGE, [_shortage_text])
        _node.add_theme_color_override("font_color", _color_warn)
    else:
        _node.text = EconomyTextConstants.ALERT_ENOUGH \
                + "\n" + StringUtils.replace(
                    EconomyTextConstants.ALERT_OK_LINE,
                    [_warning["days_left"], _money_text, _expected_text]
                )

    var _m6_line: String = _format_unit_cost_compare_line()
    if StringUtils.is_not_empty(_m6_line):
        _node.text += "\n" + _m6_line


# ------------------------------------------------------------------ M6 单兵成本与收支对比

func _format_unit_cost_compare_line() -> String :
    var _u: Dictionary = EconomyTrade2Utils.get_team_unit_cost_summary()
    var _cnt: int = int(_u.get("soldier_count", 0))
    var _temp_cnt: int = int(_u.get("temp_soldier_count", 0))
    var _total_cost: int = int(_u.get("total_cycle_cost", 0))
    var _avg: int = int(_u.get("avg_per_soldier", 0))
    var _temp_rent: int = int(_u.get("temp_rent", 0))
    var _daily: int = int(_u.get("daily_breakeven", 0))

    if _cnt <= 0 and _temp_cnt <= 0:
        return "养兵成本：当前无随行士兵（无周期军饷负担）"

    var _op_net: int = int(_current.get("net_profit", 0))
    var _temp_part: String = (" + 临时兵 %d 人(%s 德里/期)" % [_temp_cnt, RollingNumberLabel.format_amount(_temp_rent)]) if _temp_cnt > 0 else ""
    var _compare: String = "本期经营净收益已覆盖养兵开销" if _op_net >= _total_cost else "本期经营净收益暂未跑赢养兵开销"
    return "养兵成本（每 %d 天）：正式兵 %d 人均 %s 德里%s · 合计 %s 德里（日均保本 %s 德里）｜%s" % [
        TeamConfig.WAGES_INTERVAL_DAYS,
        _cnt,
        RollingNumberLabel.format_amount(_avg),
        _temp_part,
        RollingNumberLabel.format_amount(_total_cost),
        RollingNumberLabel.format_amount(_daily),
        _compare,
    ]


# ------------------------------------------------------------------ 领地税收明细

func _add_fief_rows() -> void :
    _add_section_title(EconomyTextConstants.TITLE_SECTION_FIEF_TAX)

    var _income_total: int = 0
    for _location_code: String in SoldierUtils.get_player_fief_code_list():

        var _locaton_data: Dictionary = LocationUtils.get_location_data(_location_code)
        var _income: int = CommonUtils.get_value(_locaton_data, "pending_income", 0)

        _income_total += _income

        var _key_value_info_node: = KEY_VALUE_ITEM_INFO.instantiate()
        v_box_container_node.add_child(_key_value_info_node)
        _key_value_info_node.init(
            LocationUtils.get_location_name_by_location_code(_location_code) + "税金", 
            str(_income)\
+ (
                    "" if CommonUtils.get_value(_locaton_data, "settlement_income_pre", 0) <= 0\
else "(上次结算" + str(_locaton_data.settlement_income_pre) + ")"
                )
        )

        # 经营支柱 M9: 税率档位、每日税金、幸福度
        _add_fief_tax_row(_location_code, _locaton_data)
        _add_fief_daily_row(_location_code, _locaton_data)
        _add_fief_happiness_row(_location_code, _locaton_data)

    set_pending_tax(_income_total)


# 待结算税收：非 0 时在明细的「领地税收」那一节末尾补一行小字。
# 默认屏只留一句结论 + 4 行（方案第六节），这行不进默认屏
func set_pending_tax(_total: int) -> void :
    _pending_tax_total = _total
    # 默认屏那个旧节点不再用
    CommonUtils.clear_node(pending_tax_root_node)
    pending_tax_root_node.visible = false
    # 明细里那一行：0 就不占地方，直接摘掉
    if _pending_tax_label_node != null and is_instance_valid(_pending_tax_label_node):
        if _pending_tax_label_node.get_parent() != null:
            _pending_tax_label_node.get_parent().remove_child(_pending_tax_label_node)
        _pending_tax_label_node.queue_free()
        _pending_tax_label_node = null
    if _total == 0:
        return
    _pending_tax_label_node = Label.new()
    _pending_tax_label_node.add_theme_font_size_override("font_size", 14)
    _pending_tax_label_node.add_theme_color_override("font_color", _color_placeholder)
    _pending_tax_label_node.text = StringUtils.replace(
        EconomyTextConstants.PENDING_TAX_HINT,
        [RollingNumberLabel.format_amount(_total)]
    )
    v_box_container_node.add_child(_pending_tax_label_node)


# ------------------------------------------------------------------ 领地税率档位、每日税金、幸福度（M9）


# 税率：只读显示当前税率。改税率的入口在村庄厅的税务官那里
func _add_fief_tax_row(_location_code: String, _location_data: Dictionary) -> void :
    var _row: = _create_row("tax_ratio", EconomyTextConstants.ROW_TAX_RATIO, 64)
    _row.set_meta("econ_fief_row", "tax")
    _row.set_meta("econ_location_code", _location_code)

    var _value_node: = Label.new()
    _value_node.text = EconomyTaxUtils.get_tax_ratio_text(EconomyTaxUtils.get_tax_ratio(_location_data))
    _row.add_child(_value_node)

    var _hint_node: = Label.new()
    _hint_node.text = EconomyTextConstants.FIEF_TAX_READONLY_HINT
    _hint_node.add_theme_color_override("font_color", _color_placeholder)
    _hint_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _hint_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _row.add_child(_hint_node)


# 这个税率下每天能收多少
func _add_fief_daily_row(_location_code: String, _location_data: Dictionary) -> void :
    var _row: = _create_row("daily_income", EconomyTextConstants.ROW_DAILY_INCOME, 72)
    _row.set_meta("econ_fief_row", "daily")
    _row.set_meta("econ_location_code", _location_code)

    var _value_node: = Label.new()
    _value_node.text = StringUtils.replace(
        EconomyTextConstants.FIEF_DAILY_INCOME, 
        [RollingNumberLabel.format_amount(LocationUtils.get_pending_income_daily(_location_data))]
    )
    _value_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _value_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _row.add_child(_value_node)


# 幸福度：当前值 + 和上次结算比的涨跌箭头 + 预计每周期变化
func _add_fief_happiness_row(_location_code: String, _location_data: Dictionary) -> void :
    var _row: = _create_row("happiness", EconomyTextConstants.ROW_HAPPINESS, 64)
    _row.set_meta("econ_fief_row", "happiness")
    _row.set_meta("econ_location_code", _location_code)

    var _happiness: int = int(EconomyTaxUtils.get_happiness_level(_location_data))

    var _value_node: = Label.new()
    _value_node.text = str(_happiness)
    _value_node.custom_minimum_size = Vector2(40, 0)
    _row.add_child(_value_node)

    var _delta_node: DeltaLabel = DELTA_LABEL.instantiate()
    _delta_node.color_up = _color_up
    _delta_node.color_down = _color_down
    _row.add_child(_delta_node)
    if _location_data.has("settlement_happiness_pre"):
        _delta_node.set_compare(_happiness, int(_location_data.settlement_happiness_pre))
    else:
        _delta_node.clear()

    var _forecast: int = roundi(EconomyTaxUtils.get_happiness_delta_per_period(
        EconomyTaxUtils.get_tax_ratio(_location_data), EconomyTaxUtils.get_goods_ratio(_location_data)
    ))
    var _forecast_node: = Label.new()
    if _forecast == 0:
        _forecast_node.text = EconomyTextConstants.FIEF_HAPPINESS_FORECAST_FLAT
    else:
        _forecast_node.text = StringUtils.replace(
            EconomyTextConstants.FIEF_HAPPINESS_FORECAST, 
            [("+" if _forecast > 0 else "") + str(_forecast)]
        )
    _forecast_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _forecast_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    if _forecast > 0:
        _forecast_node.add_theme_color_override("font_color", _color_up)
    elif _forecast < 0:
        _forecast_node.add_theme_color_override("font_color", _color_down)
    _row.add_child(_forecast_node)

    # 幸福度太低：红字提示减产（这一版只减产，不起义）
    if EconomyTaxUtils.is_happiness_low(_location_data):
        var _warn_node: = Label.new()
        _warn_node.text = EconomyTextConstants.FIEF_HAPPINESS_LOW
        _warn_node.add_theme_color_override("font_color", _color_warn)
        _warn_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        v_box_container_node.add_child(_warn_node)


func _update_remark() -> void :
    CommonUtils.set_text(
        remark_node, 
        ". 每" + str(_SETTLEMENT_INTERVAL_DAYS) + "天结算一次税收\n. 距离下次结算还剩 "\
+ str(_SETTLEMENT_INTERVAL_DAYS - int(WSData.system_counter) % _SETTLEMENT_INTERVAL_DAYS)\
+ " 天"
    )


func _on_close_button_custom_pressed() -> void :
    close_sign.emit()
