# 经营支柱 M2: 一趟行商小结面板
#
# 离开据点时由 EconomyTripUtils.pop_summary() 挂到最上层。内容全部来自小结数据（已经对过账）：
#   买入花费、卖出收入、利润（赚绿亏红）、期间现金变化、其他收支、本趟天数
# 数字用 M1 的 RollingNumberLabel 滚动显示，利润旁边用 DeltaLabel 显示箭头和正负号。
#
# 用法：
#   var _panel := preload("res://tscn/game/interface/ws/EconomyTripSummaryInterface.tscn").instantiate()
#   _parent.add_child(_panel)
#   _panel.init_summary(_summary)
class_name EconomyTripSummaryInterface
extends Control

signal closed()

@onready var title_node: Label = $Panel / VBox / Title
@onready var route_node: Label = $Panel / VBox / Route
@onready var buy_name_node: Label = $Panel / VBox / BuyRow / Name
@onready var buy_value_node: RollingNumberLabel = $Panel / VBox / BuyRow / Value
@onready var sell_name_node: Label = $Panel / VBox / SellRow / Name
@onready var sell_value_node: RollingNumberLabel = $Panel / VBox / SellRow / Value
@onready var profit_name_node: Label = $Panel / VBox / ProfitRow / Name
@onready var profit_delta_node: DeltaLabel = $Panel / VBox / ProfitRow / Delta
@onready var profit_value_node: RollingNumberLabel = $Panel / VBox / ProfitRow / Value
@onready var money_name_node: Label = $Panel / VBox / MoneyRow / Name
@onready var money_value_node: RollingNumberLabel = $Panel / VBox / MoneyRow / Value
@onready var other_name_node: Label = $Panel / VBox / OtherRow / Name
@onready var other_value_node: RollingNumberLabel = $Panel / VBox / OtherRow / Value
@onready var days_name_node: Label = $Panel / VBox / DaysRow / Name
@onready var days_value_node: Label = $Panel / VBox / DaysRow / Value
@onready var hint_node: Label = $Panel / VBox / Hint
@onready var ok_button_node: Button = $Panel / VBox / OkButton

var summary: Dictionary = {}


func _ready() -> void:
    CommonUtils.set_text(title_node, EconomyTextConstants.TITLE_TRIP_SUMMARY)
    CommonUtils.set_text(buy_name_node, EconomyTextConstants.TRIP_SUMMARY_BUY)
    CommonUtils.set_text(sell_name_node, EconomyTextConstants.TRIP_SUMMARY_SELL)
    CommonUtils.set_text(profit_name_node, EconomyTextConstants.TRIP_SUMMARY_PROFIT)
    CommonUtils.set_text(money_name_node, EconomyTextConstants.TRIP_SUMMARY_MONEY)
    CommonUtils.set_text(other_name_node, EconomyTextConstants.TRIP_SUMMARY_OTHER)
    CommonUtils.set_text(days_name_node, EconomyTextConstants.TRIP_SUMMARY_DAYS)
    CommonUtils.set_text(hint_node, EconomyTextConstants.TRIP_SUMMARY_HINT)
    ok_button_node.text = EconomyTextConstants.BTN_TRIP_SUMMARY_OK
    ok_button_node.pressed.connect(_on_ok_button_pressed)
    $Panel.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    EconomyUiKit.apply_button_style(ok_button_node)
    if not summary.is_empty():
        _refresh()


func init_summary(_summary: Dictionary) -> void:
    summary = _summary
    if is_node_ready():
        _refresh()


func _refresh() -> void:
    var _buy_cost: int = int(summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_BUY_COST, 0))
    var _sell_income: int = int(summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_SELL_INCOME, 0))
    var _profit: int = int(summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_PROFIT, 0))
    var _money_change: int = int(summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_MONEY_CHANGE, 0))
    var _other_change: int = int(summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_OTHER_CHANGE, 0))
    var _days: int = int(summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_DAYS, 0))

    CommonUtils.set_text(
        route_node,
        StringUtils.replace(
            EconomyTextConstants.TRIP_SUMMARY_ROUTE,
            [
                str(summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_BUY_LOCATION_NAME, "")),
                str(summary.get(EconomyConstants.TRIP_SUMMARY_FIELD_SELL_LOCATION_NAME, "")),
            ]
        )
    )

    buy_value_node.set_value(_buy_cost)
    sell_value_node.set_value(_sell_income)
    # 利润：赚绿亏红。RollingNumberLabel 按正负上色，DeltaLabel 显示箭头和正负号
    profit_value_node.set_value(_profit)
    profit_delta_node.set_delta(_profit)
    money_value_node.set_value(_money_change)

    if _other_change == 0:
        other_value_node.set_value_instant(0)
        CommonUtils.set_text(other_value_node, EconomyTextConstants.TRIP_SUMMARY_NO_OTHER)
        other_value_node.set_color(EconomyConfig.PRICE_COLOR_FLAT)
    else:
        other_value_node.set_value(_other_change)

    CommonUtils.set_text(
        days_value_node, str(_days) + " " + EconomyTextConstants.TRIP_SUMMARY_DAY_UNIT
    )


func _on_ok_button_pressed() -> void:
    closed.emit()
    queue_free()
