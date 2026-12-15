# 经营支柱 第十四轮: 货铺独立全屏界面（开张 + 押价 + 包圆 + 行情客群）
#
# 自己一页：全屏半透明遮罩（$Dim）+ 居中 1280×640 面板，不再塞在杂货铺界面里。
# 布局照第十四轮定稿第 6 节：第 1 行城名 · 货铺 / 明日行情 / 关闭；第 2 行金色目标 + 今日客流；
# 第 3 行今天收入 / 卖出 / 进货；第 4 行钱箱 / 掌柜 / 开张（160×44，全界面最大）/ 货架；
# 中间左铺面 600×360（EconomyShopOpenScene）、右背包和货架；底部反馈文字 + 退租。
# 数据全部来自 EconomyShopUtils / EconomyShopOpenUtils / EconomyShopMarketUtils，这里不碰存档、不自己算价。
# 开张：can_open → begin_session → 铺面 start_open → 放开世界时钟（相机和输入区不动）；
# 每 2 秒由铺面要一位（slot_needed → next_slot → push_slot），顾客走到柜台当场真结算；
# 押价和包圆的真结算也都在这里调后端，铺面只负责演和显示。
# 一场走满一个世界日（30 秒）；收场统一走 _stop_show()，由它把世界停回「暂停、时钟停、相机关、输入停」。
# 只有「关闭」按钮关面板，点遮罩外面不关（和旧货摊一致）。
class_name EconomyShopInterface
extends Control


signal close_sign()

const GOODS_CELL_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyShopGoodsCell.tscn")
const COUNT_POPUP_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyShopCountPopup.tscn")
const FLOAT_TEXT_SCENE: PackedScene = preload("res://tscn/game/interface/ws/FloatingText.tscn")

# 金额选择条上的几个数（「全部」取钱包或钱箱的全部）
const AMOUNT_LIST: Array = [100, 500, 1000]

# 两栏货格的两边：点格子时要知道是从背包点过来的还是从货架点过来的
const SIDE_BAG: int = 0
const SIDE_SHELF: int = 1

# 确认框的三种用途（退租 / 升级掌柜 / 亏本清掉）
const CONFIRM_NONE: int = 0
const CONFIRM_CLOSE_SHOP: int = 1
const CONFIRM_UPGRADE_CLERK: int = 2
const CONFIRM_CLEAR_ORDER: int = 3

# 押价窗开几秒（任务书：窗口 2 秒，到点没点按原价成交）
const HAGGLE_SECONDS: float = 2.0
# 一场走满一个世界日（30 秒 = MWConfig.ONE_DAY_SECONDS）
const SHOW_SECONDS: int = MWConfig.ONE_DAY_SECONDS
# 小城（人口低于这个数）一场最多出 1 位贵客，别的城最多 2 位
const SMALL_CITY_POPULATION: int = EconomyShopConstants.RENT_POPULATION_MID
const HAGGLE_MAX_SMALL: int = 1
const HAGGLE_MAX_NORMAL: int = 2

@onready var panel_node: PanelContainer = $Panel
@onready var title_node: Label = $Panel/VBox/TitleRow/Title
@onready var market_label_node: Label = $Panel/VBox/TitleRow/MarketLabel
@onready var close_button_node: Button = $Panel/VBox/TitleRow/CloseButton

@onready var goal_label_node: Label = $Panel/VBox/GoalRow/GoalLabel
@onready var goal_flag_node: TextureRect = $Panel/VBox/GoalRow/GoalFlag
@onready var traffic_label_node: Label = $Panel/VBox/GoalRow/TrafficLabel

@onready var today_row_node: HBoxContainer = $Panel/VBox/TodayRow
@onready var today_label_node: Label = $Panel/VBox/TodayRow/TodayLabel
@onready var today_income_node: RollingNumberLabel = $Panel/VBox/TodayRow/TodayIncome
@onready var today_detail_node: Label = $Panel/VBox/TodayRow/TodayDetail

@onready var info_row_node: HBoxContainer = $Panel/VBox/InfoRow
@onready var cash_card_node: PanelContainer = $Panel/VBox/InfoRow/CashCard
@onready var cash_label_node: Label = $Panel/VBox/InfoRow/CashCard/HBox/Label
@onready var cash_number_node: RollingNumberLabel = $Panel/VBox/InfoRow/CashCard/HBox/Cash
@onready var clerk_card_node: PanelContainer = $Panel/VBox/InfoRow/ClerkCard
@onready var clerk_label_node: Label = $Panel/VBox/InfoRow/ClerkCard/HBox/VBox/LineRow/Label
@onready var clerk_line_node: Label = $Panel/VBox/InfoRow/ClerkCard/HBox/VBox/LineRow/ClerkLine
@onready var clerk_status_node: Label = $Panel/VBox/InfoRow/ClerkCard/HBox/VBox/LineRow/ClerkStatus
@onready var shelf_card_node: PanelContainer = $Panel/VBox/InfoRow/ShelfCard
@onready var shelf_label_node: Label = $Panel/VBox/InfoRow/ShelfCard/VBox/CountRow/Label
@onready var shelf_count_node: Label = $Panel/VBox/InfoRow/ShelfCard/VBox/CountRow/ShelfCount
@onready var haggle_hint_node: Label = $Panel/VBox/InfoRow/ShelfCard/VBox/HaggleHint
@onready var open_button_node: Button = $Panel/VBox/InfoRow/OpenButton

@onready var body_node: HBoxContainer = $Panel/VBox/Body
@onready var stage_box_node: Control = $Panel/VBox/Body/StageBox
@onready var stage_node: EconomyShopOpenScene = $Panel/VBox/Body/StageBox/Stage
@onready var crowd_label_node: Label = $Panel/VBox/Body/StageBox/CrowdLine
@onready var open_left_node: Label = $Panel/VBox/Body/StageBox/OpenLeft
@onready var bag_title_node: Label = $Panel/VBox/Body/RightBox/BagTitleRow/BagTitle
@onready var add_all_button_node: Button = $Panel/VBox/Body/RightBox/BagTitleRow/AddAllButton
@onready var shelf_title_node: Label = $Panel/VBox/Body/RightBox/ShelfTitleRow/ShelfTitle

@onready var rent_button_node: Button = $Panel/VBox/RentBox/RentButton
@onready var deposit_button_node: Button = $Panel/VBox/InfoRow/CashCard/HBox/DepositButton
@onready var withdraw_button_node: Button = $Panel/VBox/InfoRow/CashCard/HBox/WithdrawButton
@onready var clerk_button_node: Button = $Panel/VBox/InfoRow/ClerkCard/HBox/VBox/ButtonRow/ClerkButton
@onready var restock_button_node: Button = $Panel/VBox/InfoRow/ClerkCard/HBox/VBox/ButtonRow/RestockButton
@onready var capacity_button_node: Button = $Panel/VBox/InfoRow/ShelfCard/VBox/CountRow/CapacityButton
@onready var close_shop_button_node: Button = $Panel/VBox/BottomRow/CloseShopButton

@onready var dim_node: ColorRect = $Dim
@onready var popup_root_node: Control = $PopupRoot
@onready var bag_grid_node: GridContainer = $Panel/VBox/Body/RightBox/BagScroll/BagGrid
@onready var shelf_grid_node: GridContainer = $Panel/VBox/Body/RightBox/ShelfScroll/ShelfGrid

@onready var bottom_row_node: HBoxContainer = $Panel/VBox/BottomRow
@onready var amount_box_node: HBoxContainer = $Panel/VBox/BottomRow/AmountBox
@onready var amount_title_node: Label = $Panel/VBox/BottomRow/AmountBox/AmountTitle
@onready var amount_100_button_node: Button = $Panel/VBox/BottomRow/AmountBox/Amount100
@onready var amount_500_button_node: Button = $Panel/VBox/BottomRow/AmountBox/Amount500
@onready var amount_1000_button_node: Button = $Panel/VBox/BottomRow/AmountBox/Amount1000
@onready var amount_all_button_node: Button = $Panel/VBox/BottomRow/AmountBox/AmountAll
@onready var amount_cancel_button_node: Button = $Panel/VBox/BottomRow/AmountBox/AmountCancel
@onready var message_label_node: Label = $Panel/VBox/BottomRow/Feedback

@onready var rent_box_node: VBoxContainer = $Panel/VBox/RentBox
@onready var rent_head_node: Label = $Panel/VBox/RentBox/RentHead
@onready var rent_info_node: Label = $Panel/VBox/RentBox/RentInfo
@onready var rent_reason_node: Label = $Panel/VBox/RentBox/RentReason

@onready var confirm_box_node: ConfirmBox = $ConfirmBox

var location_code: String = ""
# 刚打开时数字直接落值，不滚动；之后每次操作完再刷新才滚
var _need_instant_number: bool = true
var _amount_is_deposit: bool = true
# 确认框现在为什么弹（退租 / 升级掌柜 / 亏本清掉）
var _confirm_mode: int = CONFIRM_NONE
var _confirm_goods_uid: String = ""
# 小框现在对着哪一格（背包还是货架）和哪件货
var _popup_side: int = SIDE_BAG
var _popup_goods_uid: String = ""
var _popup_node: EconomyShopCountPopup = null

# 开张：这一场在开张 / 开张那一刻的钱箱真值 / 这一场能押价的货（按成功率从高到低）/ 已经押过的
var _show_playing: bool = false
var _show_cash_true: int = 0
var _haggle_candidate_list: Array = []
var _haggle_used_map: Dictionary = {}
# 这一场接了包圆：不再出贵客
var _caravan_accepted: bool = false
var _caravan_offer: Dictionary = {}
var _caravan_shown: bool = false
# 这一场最多出几位贵客（小城 1 位、别的城 2 位）
var _haggle_limit: int = HAGGLE_MAX_NORMAL
# 押价窗现在对着哪一位（答完再结算这一位）
var _haggle_index: int = -1
# 账本卖空过：按钮写「今天卖完了」，天亮或重开面板时清掉
var _sold_out: bool = false
# 正在打烊：铺面 stop_open() 会同步发 show_finished，别让它把打烊当成「卖完了」
var _stopping: bool = false
# ---- 世界时钟 ----
# 这一场是我把世界放开的（只有我放开的才由我停回去）
var _shop_world_running: bool = false
# 押价窗 / 包圆卡 / 小框开着：我亲手把世界停住了
var _shop_card_paused: bool = false
var _shop_card_open_map: Dictionary = {}
# 这一场已经走了几秒（只在世界没暂停时累计）
var _shop_seconds: float = 0.0
# 上一帧写出去的「还剩 N 秒」的 N，只在整秒变化时改文字
var _shop_left_shown: int = -1


func _ready() -> void:
    panel_node.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    for _card: PanelContainer in [cash_card_node, clerk_card_node, shelf_card_node]:
        _card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(6.0))
    for _button: Button in [
        close_button_node, add_all_button_node, rent_button_node, deposit_button_node,
        withdraw_button_node, clerk_button_node, restock_button_node, capacity_button_node,
        close_shop_button_node, open_button_node, amount_100_button_node,
        amount_500_button_node, amount_1000_button_node, amount_all_button_node,
        amount_cancel_button_node,
    ]:
        EconomyUiKit.apply_button_style(_button)

    close_button_node.text = EconomyShopTextConstants.BTN_CLOSE
    CommonUtils.set_text(today_label_node, EconomyShopTextConstants.LABEL_TODAY_INCOME)
    CommonUtils.set_text(cash_label_node, EconomyShopTextConstants.LABEL_CASH)
    CommonUtils.set_text(clerk_label_node, EconomyShopTextConstants.LABEL_CLERK)
    CommonUtils.set_text(shelf_label_node, EconomyShopTextConstants.LABEL_SHELF)
    CommonUtils.set_text(shelf_title_node, EconomyShopTextConstants.TITLE_SHELF_LIST)
    CommonUtils.set_text(bag_title_node, EconomyShopTextConstants.TITLE_BAG_LIST)
    add_all_button_node.text = EconomyShopTextConstants.BTN_ADD_ALL
    rent_button_node.text = EconomyShopTextConstants.BTN_RENT
    deposit_button_node.text = EconomyShopTextConstants.BTN_DEPOSIT
    withdraw_button_node.text = EconomyShopTextConstants.BTN_WITHDRAW
    close_shop_button_node.text = EconomyShopTextConstants.BTN_CLOSE_SHOP
    amount_100_button_node.text = str(AMOUNT_LIST[0])
    amount_500_button_node.text = str(AMOUNT_LIST[1])
    amount_1000_button_node.text = str(AMOUNT_LIST[2])
    amount_all_button_node.text = EconomyShopTextConstants.BTN_AMOUNT_ALL
    amount_cancel_button_node.text = EconomyShopTextConstants.BTN_CANCEL
    CommonUtils.set_text(rent_head_node, EconomyShopTextConstants.RENT_HEAD)
    CommonUtils.set_text(message_label_node, EconomyShopTextConstants.HINT_CASH)

    close_button_node.pressed.connect(close_panel)
    add_all_button_node.pressed.connect(_on_add_all_button_pressed)
    rent_button_node.pressed.connect(_on_rent_button_pressed)
    deposit_button_node.pressed.connect(_on_deposit_button_pressed)
    withdraw_button_node.pressed.connect(_on_withdraw_button_pressed)
    clerk_button_node.pressed.connect(_on_clerk_button_pressed)
    restock_button_node.pressed.connect(_on_restock_button_pressed)
    capacity_button_node.pressed.connect(_on_capacity_button_pressed)
    close_shop_button_node.pressed.connect(_on_close_shop_button_pressed)
    open_button_node.pressed.connect(_on_open_button_pressed)
    amount_100_button_node.pressed.connect(_on_amount_button_pressed.bind(0))
    amount_500_button_node.pressed.connect(_on_amount_button_pressed.bind(1))
    amount_1000_button_node.pressed.connect(_on_amount_button_pressed.bind(2))
    amount_all_button_node.pressed.connect(_on_amount_button_pressed.bind(-1))
    amount_cancel_button_node.pressed.connect(_on_amount_cancel_button_pressed)
    confirm_box_node.confirm.connect(_on_confirm_box_confirm)
    confirm_box_node.cancel.connect(_on_confirm_box_cancel)

    # 铺面只发信号，真结算由这里调后端
    stage_node.slot_needed.connect(_on_slot_needed)
    stage_node.serve_requested.connect(_on_serve_requested)
    stage_node.sale_started.connect(_on_sale_started)
    stage_node.sale_played.connect(_on_sale_played)
    stage_node.show_finished.connect(_on_show_finished)
    stage_node.haggle_decided.connect(_on_haggle_decided)
    stage_node.caravan_decided.connect(_on_caravan_decided)

    # 件数小框挂在 $PopupRoot 下，点货格才显示
    _popup_node = COUNT_POPUP_SCENE.instantiate()
    popup_root_node.add_child(_popup_node)
    _popup_node.amount_chosen.connect(_on_popup_amount_chosen)
    _popup_node.extra_pressed.connect(_on_popup_extra_pressed)
    _popup_node.cancelled.connect(_on_popup_cancelled)
    popup_root_node.hide()
    # 押价窗 / 包圆卡开着时整棵树是暂停的，可倒计时和动画都在铺面里：
    # 铺面必须照常跑，不然卡片永远关不掉（面板自己仍然只在开张中跑 _process）
    stage_node.process_mode = Node.PROCESS_MODE_ALWAYS
    # 面板闲下来零计算：只有开张中才跑 _process
    set_process(false)
    hide()


# ------------------------------------------------------------------ 开关

func open(_location_code: String) -> void:
    # 上一场还在开张就先打烊，不然重开面板时铺面接着演、钱箱数字还是上一场的
    _stop_show()
    location_code = _location_code
    _need_instant_number = true
    _confirm_mode = CONFIRM_NONE
    _show_playing = false
    _haggle_candidate_list.clear()
    _haggle_used_map.clear()
    _caravan_accepted = false
    _caravan_offer = {}
    _caravan_shown = false
    _haggle_index = -1
    _sold_out = false
    _stopping = false
    _shop_seconds = 0.0
    _shop_left_shown = -1
    amount_box_node.visible = false
    confirm_box_node.hide()
    # 小框也一并收干净：_is_open 不复位的话，下次弹框前它以为自己还开着
    _popup_node.close_popup()
    popup_root_node.hide()
    open_left_node.visible = false
    show()
    refresh()
    # 老存档的待演出账：钱早已在钱箱，这里只清账并把卖了几件告诉玩家
    var _cleared: int = EconomyShopUtils.clear_pending_show(location_code)
    if _cleared > 0:
        _show_hint_text(
            StringUtils.replace(EconomyShopTextConstants.HINT_SOLD_WHILE_AWAY, [_cleared])
        )


# 关面板 = 自动打烊：正在开张的停下，余量留给掌柜在下个日结卖
func close_panel() -> void:
    _stop_show()
    # 面板收起来时把弹层一起收掉：小框、确认框、取钱输入别留在屏幕外接着挡
    _popup_node.close_popup()
    popup_root_node.hide()
    confirm_box_node.close()
    amount_box_node.visible = false
    _confirm_mode = CONFIRM_NONE
    hide()
    close_sign.emit()


# 面板被直接隐藏（离开据点等）也按打烊处理，不让铺面在看不见的面板里接着演；
# 世界被别人停住（天亮弹重要消息框、对话、战斗接管）也当场打烊，且不再去停世界
func _notification(what: int) -> void:
    if not is_inside_tree():
        return
    if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
        _stop_show()
        return
    if what == NOTIFICATION_PAUSED and _shop_world_running and not _shop_card_paused:
        _stop_show()


# 打烊：铺面停下 → 后端收场 → 世界停回原样。只有真在开张时才动后端，
# 免得没开张就把账本 / 场次清掉。所有收场（满 30 秒、卖完、打烊、关面板、被隐藏、被别人停）都走这里。
func _stop_show() -> void:
    if not _show_playing:
        _shop_world_stop()
        return
    _stopping = true
    _show_playing = false
    _shop_seconds = 0.0
    _shop_left_shown = -1
    open_left_node.visible = false
    stage_node.set_paused(false)
    stage_node.stop_open()
    if EconomyShopUtils.has_shop(location_code):
        EconomyShopKeepUtils.end_session(location_code)
    _shop_world_stop()
    _haggle_candidate_list.clear()
    _haggle_used_map.clear()
    _haggle_index = -1
    _caravan_accepted = false
    _caravan_offer = {}
    _caravan_shown = false
    set_process(false)
    _stopping = false


func refresh() -> void:
    var _has_shop: bool = EconomyShopUtils.has_shop(location_code)
    var _title: String = EconomyShopTextConstants.TITLE_MY_SHOP
    if not _has_shop:
        _title = EconomyShopTextConstants.TITLE_RENT_SHOP
    CommonUtils.set_text(
        title_node,
        StringUtils.replace(
            EconomyShopTextConstants.TITLE_AT_CITY,
            [WSLocationData.get_location_name(location_code), _title]
        )
    )

    rent_box_node.visible = not _has_shop
    for _node: Control in [
        market_label_node, goal_flag_node, goal_label_node, traffic_label_node,
        today_row_node, info_row_node, body_node, bottom_row_node,
    ]:
        _node.visible = _has_shop
    rent_button_node.visible = not _has_shop
    deposit_button_node.visible = _has_shop
    withdraw_button_node.visible = _has_shop
    clerk_button_node.visible = _has_shop
    restock_button_node.visible = _has_shop
    capacity_button_node.visible = _has_shop
    close_shop_button_node.visible = _has_shop
    open_button_node.visible = _has_shop

    _show_hint()
    if not _has_shop:
        _refresh_rent_box()
        _need_instant_number = false
        return

    var _summary: Dictionary = EconomyShopUtils.get_summary(location_code)
    _refresh_today(_summary)
    _refresh_cards(_summary)
    _refresh_buttons(_summary)
    _refresh_goal(_summary)
    _refresh_market()
    _refresh_crowd()
    # 押价候选跟着账本走（卖一件少一件，天亮后账本换下一份）
    _haggle_candidate_list = _pick_haggle_candidates(_get_ledger_pieces())
    _refresh_haggle_hint()
    _fill_cells(_summary)
    _need_instant_number = false
    # 没在演的时候，铺面钱箱的数字跟着真值走（存 / 取、雇掌柜、扩容都会改钱箱）
    if not _show_playing:
        stage_node.cash_delta(
            int(_summary.get("cash", 0)) - int(stage_node.get_cash_target())
        )
    # 货架档位 / 掌柜跟着存档走（扩容、雇掌柜之后新一组货架从下往上露出、掌柜淡入）
    stage_node.set_shelf_level(_get_capacity_level())
    stage_node.set_clerk_level(int(_summary.get("clerk_level", 0)))


# ------------------------------------------------------------------ 顶部：金色目标 / 今日客流 / 明日行情

func _refresh_goal(_summary: Dictionary) -> void:
    var _goal: Dictionary = _summary.get("goal", {})
    var _name: String = str(_goal.get("name", ""))
    var _remain: int = int(_goal.get("remain", 0))
    if bool(_goal.get("done", false)) or _name == "":
        CommonUtils.set_text(goal_label_node, EconomyShopTextConstants.GOAL_ALL_DONE)
    elif _remain > 0:
        CommonUtils.set_text(
            goal_label_node,
            StringUtils.replace(
                EconomyShopTextConstants.GOAL_LINE,
                [_name, RollingNumberLabel.format_amount(_remain)]
            )
        )
    else:
        CommonUtils.set_text(
            goal_label_node, StringUtils.replace(EconomyShopTextConstants.GOAL_LINE_ENOUGH, [_name])
        )

    var _traffic: Dictionary = EconomyShopUtils.get_traffic_view(location_code)
    CommonUtils.set_text(
        traffic_label_node,
        StringUtils.replace(
            EconomyShopTextConstants.TRAFFIC_LINE,
            [int(_traffic.get("sold", 0)), int(_traffic.get("can_sell", 0))]
        )
    )


# 货架的扩容档：0 = 20 件、1 = 40 件、2 = 60 件（老存档缺字段按 0）
func _get_capacity_level() -> int:
    return int(
        CommonUtils.get_value(
            EconomyShopUtils.get_shop(location_code), EconomyShopConstants.FIELD_CAPACITY_LEVEL, 0
        )
    )


# 行情预告：扩容到 40 件（档 1）起才有
func _refresh_market() -> void:
    var _level: int = _get_capacity_level()
    var _text: String = ""
    if _level >= 1:
        # 行情按店内日预告：守店预支后店内日停最后结过的那天，追平期不会预告已经卖过的日子
        _text = EconomyShopMarketUtils.get_market_text(
            location_code, EconomyShopUtils.get_shop_day(location_code) + 1
        )
    market_label_node.visible = StringUtils.is_not_empty(_text)
    if market_label_node.visible:
        CommonUtils.set_text(
            market_label_node,
            StringUtils.replace(EconomyShopTextConstants.LABEL_MARKET_TOMORROW, [_text])
        )


# 客群：扩容到 60 件（档 2）起才有，写在铺面下方
func _refresh_crowd() -> void:
    var _level: int = _get_capacity_level()
    var _today_name: String = ""
    var _tomorrow_name: String = ""
    if _level >= 2:
        # 客群也按店内日取（和今日收入 / 卖出件数同一个日子）
        var _day: int = EconomyShopUtils.get_shop_day(location_code)
        _today_name = EconomyShopMarketUtils.get_crowd_name(
            EconomyShopMarketUtils.get_crowd(location_code, _day)
        )
        _tomorrow_name = EconomyShopMarketUtils.get_crowd_tomorrow(
            location_code, _day
        )
    crowd_label_node.visible = (
        StringUtils.is_not_empty(_today_name) or StringUtils.is_not_empty(_tomorrow_name)
    )
    if not crowd_label_node.visible:
        return
    if StringUtils.is_not_empty(_today_name):
        CommonUtils.set_text(
            crowd_label_node,
            StringUtils.replace(EconomyShopTextConstants.CROWD_LINE, [_today_name, _tomorrow_name])
        )
    else:
        CommonUtils.set_text(
            crowd_label_node,
            StringUtils.replace(EconomyShopTextConstants.CROWD_LINE_TOMORROW, [_tomorrow_name])
        )


# 货架卡上常驻的小字：押注是这一场真会押的那件货的每件赚。
# 候选从账本里还没卖的件挑；这一场已经押过的不再算。
# 这一场不会有押价时不写数（这一行留着，免得货架上下跳）。
func _refresh_haggle_hint() -> void:
    var _stake: int = 0
    for _uid_value in _get_ledger_pieces():
        var _uid: String = str(_uid_value)
        if _haggle_used_map.has(_uid):
            continue
        var _view: Dictionary = EconomyShopOpenUtils.get_haggle_view(location_code, _uid)
        if not bool(_view.get("available", false)):
            continue
        _stake = int(_view.get("stake", 0))
        break
    if _stake <= 0:
        CommonUtils.set_text(haggle_hint_node, "")
        return
    var _stake_text: String = RollingNumberLabel.format_amount(_stake)
    CommonUtils.set_text(
        haggle_hint_node,
        StringUtils.replace(EconomyShopTextConstants.HAGGLE_HINT, [_stake_text, _stake_text, _stake_text])
    )


# ------------------------------------------------------------------ 今天收入

func _refresh_today(_summary: Dictionary) -> void:
    var _income: int = int(_summary.get("last_day_income", 0))
    _set_number(today_income_node, _income)
    # 后端给的 last_day_cost 是当天净亏（赚钱记 0）：大于 0 就标红
    var _loss: int = int(_summary.get("last_day_cost", 0))
    if _loss > 0:
        today_income_node.set_color(EconomyUiKit.COLOR_BAD)
    else:
        today_income_node.set_color(EconomyUiKit.COLOR_ACCENT)

    var _sold: int = int(_summary.get("last_day_sold", 0))
    var _restock_count: int = int(_summary.get("last_day_restock_count", 0))
    var _restock_cost: int = int(_summary.get("last_day_restock_cost", 0))
    if _sold <= 0:
        CommonUtils.set_text(today_detail_node, EconomyShopTextConstants.TODAY_NONE)
        return
    var _detail: String = StringUtils.replace(EconomyShopTextConstants.TODAY_SOLD, [_sold])
    if _restock_count > 0:
        _detail += " · " + StringUtils.replace(
            EconomyShopTextConstants.TODAY_RESTOCK,
            [_restock_count, RollingNumberLabel.format_amount(_restock_cost)]
        )
    if _loss > 0:
        _detail += " · " + StringUtils.replace(
            EconomyShopTextConstants.TODAY_LOSS,
            [RollingNumberLabel.format_amount(_loss)]
        )
    CommonUtils.set_text(today_detail_node, _detail)


func _refresh_cards(_summary: Dictionary) -> void:
    _set_number(cash_number_node, int(_summary.get("cash", 0)))

    var _level: int = int(_summary.get("clerk_level", 0))
    var _stop_reason: String = str(_summary.get("stop_reason", ""))
    if _level <= 0:
        CommonUtils.set_text(clerk_line_node, EconomyShopTextConstants.CLERK_NONE)
    else:
        CommonUtils.set_text(
            clerk_line_node,
            StringUtils.replace(
                EconomyShopTextConstants.CLERK_LINE,
                [
                    str(_summary.get("clerk_name", "")),
                    _level,
                    RollingNumberLabel.format_amount(int(_summary.get("wage", 0))),
                ]
            )
        )

    if bool(_summary.get("is_working", false)):
        CommonUtils.set_text(clerk_status_node, EconomyShopTextConstants.CLERK_WORKING, EconomyUiKit.COLOR_GOOD)
    elif _level <= 0 and _stop_reason == "":
        CommonUtils.set_text(
            clerk_status_node, EconomyShopTextConstants.CLERK_NOT_HIRED_STATUS, EconomyUiKit.COLOR_ACCENT
        )
    elif _stop_reason != "":
        CommonUtils.set_text(
            clerk_status_node,
            StringUtils.replace(EconomyShopTextConstants.CLERK_STOPPED, [_stop_reason]),
            EconomyUiKit.COLOR_BAD
        )
    else:
        CommonUtils.set_text(
            clerk_status_node, EconomyShopTextConstants.CLERK_STOPPED_NO_REASON, EconomyUiKit.COLOR_BAD
        )

    CommonUtils.set_text(
        shelf_count_node,
        StringUtils.replace(
            EconomyShopTextConstants.SHELF_COUNT,
            [int(_summary.get("stock_count", 0)), int(_summary.get("capacity", 0))]
        )
    )


func _refresh_buttons(_summary: Dictionary) -> void:
    # 雇掌柜 / 升级：没雇是「雇掌柜」，雇了是「升级」，满级不能再点
    var _level: int = int(_summary.get("clerk_level", 0))
    if _level >= 3:
        clerk_button_node.text = EconomyShopTextConstants.BTN_CLERK_MAX
        clerk_button_node.disabled = true
    else:
        var _clerk_cost: int = EconomyShopUtils.get_clerk_hire_cost(location_code, _level + 1)
        var _template: String = EconomyShopTextConstants.BTN_UPGRADE_CLERK
        if _level <= 0:
            _template = EconomyShopTextConstants.BTN_HIRE_CLERK
        clerk_button_node.text = StringUtils.replace(_template, [RollingNumberLabel.format_amount(_clerk_cost)])
        clerk_button_node.disabled = false

    var _capacity_cost: int = EconomyShopUtils.get_capacity_upgrade_cost(location_code)
    if _capacity_cost <= 0:
        capacity_button_node.text = EconomyShopTextConstants.BTN_CAPACITY_MAX
        capacity_button_node.disabled = true
    else:
        capacity_button_node.text = StringUtils.replace(
                EconomyShopTextConstants.BTN_UPGRADE_CAPACITY,
                [RollingNumberLabel.format_amount(_capacity_cost)]
            )
        capacity_button_node.disabled = false

    var _allow_restock: bool = bool(_summary.get("allow_restock", false))
    restock_button_node.set_pressed_no_signal(_allow_restock)
    if _allow_restock:
        restock_button_node.text = EconomyShopTextConstants.BTN_RESTOCK_ON
    else:
        restock_button_node.text = EconomyShopTextConstants.BTN_RESTOCK_OFF

    _update_open_button()


# 开张按钮：开张中写「打烊」；账本卖空写「今天卖完了」；能开写「开张」；都不能开时写原因
func _update_open_button() -> void:
    if _show_playing:
        open_button_node.text = EconomyShopTextConstants.BTN_CLOSE_SHOW
        open_button_node.disabled = false
        return
    if _sold_out:
        open_button_node.text = EconomyShopTextConstants.BTN_SOLD_OUT
        open_button_node.disabled = true
        return
    var _can: Dictionary = EconomyShopKeepUtils.can_open(location_code)
    if bool(_can.get("ok", false)):
        open_button_node.text = EconomyShopTextConstants.BTN_OPEN_SHOW
        open_button_node.disabled = false
        return
    open_button_node.text = _get_open_block_text(_can)
    open_button_node.disabled = true


# 开不了张时按钮上写哪句：后端给的原因，没有就写「没有新生意」
func _get_open_block_text(_can: Dictionary) -> String:
    var _reason: String = str(_can.get("reason", ""))
    if StringUtils.is_not_empty(_reason):
        return _reason
    return EconomyShopTextConstants.BTN_NO_BUSINESS


# ------------------------------------------------------------------ 世界时钟

# 据点里的世界场景（探针 / 纯界面测试里没有，这时候不碰世界）
func _get_mworld() -> MWorldScene:
    var _mworld: MWorldScene = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return null
    return _mworld


# 开张：把世界放开（流速回正常、整棵树解暂停、时钟 restart、收掉「暂停中」）。
# 相机和输入区不动：点不到地图，也不会误拖队伍。不调 run()，它会开相机和输入区。
# 没掌柜 / 掌柜停工：客人到柜台等玩家点气泡；掌柜在岗：自动卖
func _sync_self_sell() -> void:
    var _shop: Dictionary = EconomyShopUtils.get_shop(location_code)
    if _shop.is_empty():
        return
    stage_node.set_self_sell(
        not bool(_shop.get(EconomyShopConstants.FIELD_IS_WORKING, false))
    )


func _shop_world_start() -> void:
    if _shop_world_running:
        return
    _shop_world_running = true
    _shop_card_paused = false
    _shop_seconds = 0.0
    _shop_left_shown = -1
    GlobalTimeControl.time_normal()
    get_tree().paused = false
    var _mworld: MWorldScene = _get_mworld()
    if _mworld == null:
        return
    _mworld.mw_clock_and_day_light_controller_node.restart()
    _mworld.tip_node.chide()
    _connect_dawn(_mworld)
    # 开张前就开着的卡片 / 小框：世界一放开就停住，不在卡片下面跑
    _shop_sync_card_pause()


# 打烊：把世界停回「暂停、时钟停、相机关、输入停」。
# 只有「这场是我放开的」、世界没被别人停时才真去停；别人停的一律不碰。
func _shop_world_stop() -> void:
    var _was_running: bool = _shop_world_running
    var _owned_pause: bool = _shop_card_paused
    _shop_world_running = false
    _shop_card_paused = false
    _shop_card_open_map.clear()
    stage_node.set_paused(false)
    _shop_seconds = 0.0
    _shop_left_shown = -1
    var _mworld: MWorldScene = _get_mworld()
    if _mworld != null:
        _disconnect_dawn(_mworld)
    if not _was_running:
        return
    # 卡片暂停是我自己停的：先解掉，才看得清世界是不是被别人停着
    if _owned_pause:
        get_tree().paused = false
    if get_tree().paused:
        return
    if _mworld == null:
        return
    # 战斗接管：树被战斗解了暂停、面板被隐藏，这时候绝不能再把世界停住
    if _is_battle_running():
        return
    _mworld.stop_include_camera()


# 战斗是不是已经接管（GameRoot2 上的 is_in_battle；测试场景里没有战斗根节点，按不在战斗算）
func _is_battle_running() -> bool:
    var _root = GlobalNode.game_root
    if _root == null or not is_instance_valid(_root):
        return false
    return bool(_root.get("is_in_battle"))


# 押价窗 / 包圆卡 / 小框 / 确认框开着：世界停住（天亮不会落在卡片下面），全关掉再放开。
# 记的是「谁开着」：一张开着时又开关另一张，世界不会被提前放开；同一张重复开也只算一张。
func _shop_set_card_pause(_paused: bool, _who: String) -> void:
    if _paused:
        _shop_card_open_map[_who] = true
    else:
        _shop_card_open_map.erase(_who)
    _shop_sync_card_pause()


func _shop_sync_card_pause() -> void:
    var _want: bool = not _shop_card_open_map.is_empty()
    if _want:
        if _shop_card_paused or not _shop_world_running:
            return
        if get_tree().paused:
            # 世界已经被别人停住：卡片只停铺面，不接管这次暂停
            stage_node.set_paused(true)
            return
        _shop_card_paused = true
        stage_node.set_paused(true)
        get_tree().paused = true
        # 据点界面挂在 ALWAYS 上，光暂停树时钟还会走：卡片开着时把它停死
        var _mworld: MWorldScene = _get_mworld()
        if _mworld != null:
            _mworld.mw_clock_and_day_light_controller_node.stop()
        return
    stage_node.set_paused(false)
    if not _shop_card_paused:
        return
    _shop_card_paused = false
    if _shop_world_running:
        get_tree().paused = false
        var _mworld: MWorldScene = _get_mworld()
        if _mworld != null:
            _mworld.mw_clock_and_day_light_controller_node.restart()


# 天亮回调：每日链是同步的，信号发出时它已经跑完（结算余量、进货、发饷）
func _connect_dawn(_mworld: MWorldScene) -> void:
    var _clock: MWClockAndDayLightController = _mworld.mw_clock_and_day_light_controller_node
    if _clock == null or not is_instance_valid(_clock):
        return
    var _callable: Callable = Callable(self, "_on_world_to_day")
    if not _clock.is_connected("to_day_sign", _callable):
        _clock.connect("to_day_sign", _callable)


func _disconnect_dawn(_mworld: MWorldScene) -> void:
    var _clock: MWClockAndDayLightController = _mworld.mw_clock_and_day_light_controller_node
    if _clock == null or not is_instance_valid(_clock):
        return
    var _callable: Callable = Callable(self, "_on_world_to_day")
    if _clock.is_connected("to_day_sign", _callable):
        _clock.disconnect("to_day_sign", _callable)


# 天亮：刷钱箱和货架，写「天亮了，掌柜卖完余下 N 件」，然后接着卖下一天预算（位次不重置）。
# 世界被别人停住（天亮弹了重要消息框）就只收场，不再去停世界。
func _on_world_to_day() -> void:
    if not _show_playing:
        return
    _sold_out = false
    _need_instant_number = false
    refresh()
    # 天亮日结里掌柜把余量补卖了：铺面钱箱的真值跟着对
    stage_node.cash_delta(
        EconomyShopUtils.get_cash(location_code) - int(stage_node.get_cash_true())
    )
    var _left: int = int(EconomyShopUtils.get_summary(location_code).get("settled_left", 0))
    if _left > 0:
        _show_hint_text(
            StringUtils.replace(EconomyShopTextConstants.HINT_DAWN_SETTLED, [_left])
        )
    if get_tree().paused and not _shop_card_paused:
        _stop_show()


# 场计时：只在世界没暂停时累计；满一个世界日（30 秒）当场打烊
func _process(_delta: float) -> void:
    if not _show_playing:
        return
    # 掌柜在岗状态随时会变（雇了、停工了）：每帧对一下铺面是自己卖还是自动卖
    _sync_self_sell()
    if not _shop_world_running:
        return
    if get_tree().paused:
        return
    _shop_seconds += _delta
    _refresh_shop_left()
    if _shop_seconds >= float(SHOW_SECONDS):
        _stop_show()
        _need_instant_number = false
        refresh()


# 铺面右上角：「还剩 N 秒」，整秒才改文字
func _refresh_shop_left() -> void:
    var _left: int = maxi(int(ceil(float(SHOW_SECONDS) - _shop_seconds)), 0)
    if _left == _shop_left_shown:
        return
    _shop_left_shown = _left
    open_left_node.visible = true
    CommonUtils.set_text(
        open_left_node,
        StringUtils.replace(EconomyShopTextConstants.NOTE_LEFT_SECONDS, [_left]),
        EconomyUiKit.COLOR_ACCENT
    )


# ------------------------------------------------------------------ 开张 / 押价 / 包圆

func _on_open_button_pressed() -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    # 开张中：这个按钮是「打烊」
    if _show_playing:
        _stop_show()
        _need_instant_number = false
        refresh()
        return
    if _sold_out:
        _show_reason(EconomyShopTextConstants.BTN_SOLD_OUT)
        refresh()
        return

    var _can: Dictionary = EconomyShopKeepUtils.can_open(location_code)
    if not bool(_can.get("ok", false)):
        _show_reason(_get_open_block_text(_can))
        refresh()
        return
    var _session: Dictionary = EconomyShopKeepUtils.begin_session(location_code)
    if not bool(_session.get("ok", false)):
        var _reason: String = str(_session.get("reason", ""))
        _show_reason(_reason if StringUtils.is_not_empty(_reason) else _get_open_block_text(_can))
        refresh()
        return

    _haggle_limit = HAGGLE_MAX_NORMAL
    if EconomyShopUtils._get_population(location_code) < SMALL_CITY_POPULATION:
        _haggle_limit = HAGGLE_MAX_SMALL
    _haggle_used_map.clear()
    _haggle_index = -1
    _caravan_accepted = false
    _caravan_offer = {}
    _caravan_shown = false
    _sold_out = false
    _show_cash_true = EconomyShopUtils.get_cash(location_code)
    _show_playing = true
    _shop_seconds = 0.0
    _shop_left_shown = -1

    # 铺面先摆好（钱箱落真值），再放开世界：世界一跑起来客人就按 2 秒一位进来
    stage_node.start_open(_show_cash_true)
    _sync_self_sell()
    _shop_world_start()
    set_process(true)
    _haggle_candidate_list = _pick_haggle_candidates(_get_ledger_pieces())
    _refresh_shop_left()
    stage_node.set_note(EconomyShopTextConstants.NOTE_OPENING)
    # 包圆卡先弹，答完才放第一位顾客进来
    _maybe_show_caravan()
    _need_instant_number = false
    refresh()


# 这一场账本里还没卖的件（每件一个货物 uid）
func _get_ledger_pieces() -> Array:
    var _ledger: Dictionary = EconomyShopUtils.get_day_ledger(location_code)
    var _pieces = _ledger.get("pieces", [])
    if _pieces is Array:
        return _pieces
    return []


# 这一场能押价的货：账本里出现过、available、按成功率从高到低，小城 1 种、别的城 2 种
func _pick_haggle_candidates(_pieces: Array) -> Array:
    var _uid_list: Array = []
    for _uid_value in _pieces:
        var _uid: String = str(_uid_value)
        if _uid != "" and not _uid_list.has(_uid):
            _uid_list.append(_uid)

    var _view_list: Array = []
    for _uid: String in _uid_list:
        var _view: Dictionary = EconomyShopOpenUtils.get_haggle_view(location_code, _uid)
        if bool(_view.get("available", false)):
            _view_list.append({"uid": _uid, "chance": float(_view.get("chance", 0.0))})
    _view_list.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        return float(_a.get("chance", 0.0)) > float(_b.get("chance", 0.0))
    )

    var _limit: int = HAGGLE_MAX_NORMAL
    if EconomyShopUtils._get_population(location_code) < SMALL_CITY_POPULATION:
        _limit = HAGGLE_MAX_SMALL
    # 一场最多这么多位：已经押过的占位，剩下的名额给成功率最高的那几件
    var _left: int = maxi(_limit - _haggle_used_map.size(), 0)
    var _result: Array = []
    for _item: Dictionary in _view_list:
        if _result.size() >= _left:
            break
        var _uid: String = str(_item.get("uid", ""))
        if _haggle_used_map.has(_uid):
            continue
        _result.append(_uid)
    return _result


# 这件货这一场还能不能押价：没接过包圆、名额没用完、没押过、后端说 available
func _can_haggle(_goods_uid: String) -> bool:
    if _caravan_accepted or _goods_uid == "":
        return false
    if _haggle_used_map.has(_goods_uid):
        return false
    if _haggle_used_map.size() >= _haggle_limit:
        return false
    if not _haggle_candidate_list.has(_goods_uid):
        return false
    var _view: Dictionary = EconomyShopOpenUtils.get_haggle_view(location_code, _goods_uid)
    return bool(_view.get("available", false))


# 包圆卡上的货名：{goods_uid: 货名}
func _get_goods_name_map(_offer: Dictionary) -> Dictionary:
    var _result: Dictionary = {}
    for _row in _offer.get("goods", []):
        if not (_row is Dictionary):
            continue
        var _uid: String = str(_row.get("goods_uid", ""))
        if _uid != "":
            _result[_uid] = EconomyPriceUtils.get_goods_name(_uid)
    return _result


# 包圆卡：掌柜 3 档、在岗、这场没接过才出；弹卡时世界停住
func _maybe_show_caravan() -> void:
    if _caravan_shown or _caravan_accepted:
        return
    _caravan_offer = EconomyShopOpenUtils.get_caravan_offer(location_code)
    if not bool(_caravan_offer.get("available", false)):
        return
    _caravan_shown = true
    stage_node.show_caravan_offer(_caravan_offer, _get_goods_name_map(_caravan_offer))
    # 卡片没开出来就不暂停世界
    if stage_node.is_caravan_open():
        _shop_set_card_pause(true, "caravan")
    else:
        _caravan_shown = false


# 铺面要下一位客人（每 2 秒一位；世界暂停时铺面不会要）
func _on_slot_needed() -> void:
    if not _show_playing:
        return
    var _slot: Dictionary = EconomyShopKeepUtils.next_slot(location_code)
    if str(_slot.get("kind", "")) == "done":
        _sold_out = true
    elif _haggle_candidate_list.is_empty():
        # 天亮后账本是现建的：候选也要重新挑，不然天亮后第一位客人不出押价窗
        _haggle_candidate_list = _pick_haggle_candidates(_get_ledger_pieces())
    stage_node.push_slot(_slot)


# 没掌柜 / 掌柜停工：玩家点了客人头顶的气泡，当场真结算这一件
func _on_serve_requested(_index: int, _goods_uid: String) -> void:
    if not _show_playing:
        return
    _serve_and_play(_index, _goods_uid)


# 真结算这一件：成功 → 货飞出去、金币进钱箱；失败（没货 / 嫌贵 / 卖完了）→ 客人摇头走开
func _serve_and_play(_index: int, _goods_uid: String) -> void:
    var _result: Dictionary = EconomyShopKeepUtils.serve(location_code, _goods_uid)
    if bool(_result.get("ok", false)):
        stage_node.confirm_sale(_index, int(_result.get("unit_price", 0)))
        return
    stage_node.reject_sale(_index)
    if str(_result.get("reason", "")) == "done":
        _sold_out = true


# 顾客走到柜台：是贵客就先弹押价窗（答完再结算），否则当场结算
func _on_sale_started(_index: int, _goods_uid: String) -> void:
    if not _show_playing:
        return
    if _can_haggle(_goods_uid):
        _haggle_used_map[_goods_uid] = true
        _haggle_index = _index
        var _view: Dictionary = EconomyShopOpenUtils.get_haggle_view(location_code, _goods_uid)
        stage_node.open_haggle(_view, EconomyPriceUtils.get_goods_name(_goods_uid), HAGGLE_SECONDS)
        # 押价窗开着：世界停住，客人也不进
        if stage_node.is_haggle_open():
            _shop_set_card_pause(true, "haggle")
            return
        # 押价窗没开出来就不暂停世界：这位客人按普通买卖结算，押价名额还回去
        _haggle_index = -1
        _haggle_used_map.erase(_goods_uid)
    _serve_and_play(_index, _goods_uid)


# 押价窗答了：先放开世界，再按结果推钱箱（只加减一份赚头，不动货架），然后结算这一件
func _on_haggle_decided(_goods_uid: String, _pressed: bool) -> void:
    _shop_set_card_pause(false, "haggle")
    var _index: int = _haggle_index
    _haggle_index = -1
    if _pressed:
        var _result: Dictionary = EconomyShopOpenUtils.haggle(location_code, _goods_uid)
        if bool(_result.get("ok", false)):
            var _stake: int = int(_result.get("stake", 0))
            var _stake_text: String = RollingNumberLabel.format_amount(_stake)
            if bool(_result.get("win", false)):
                stage_node.cash_delta(_stake)
                stage_node.show_result(
                    StringUtils.replace(EconomyShopTextConstants.RESULT_HAGGLE_WIN, [_stake_text]),
                    true
                )
            else:
                stage_node.cash_delta(-_stake)
                stage_node.show_result(
                    StringUtils.replace(EconomyShopTextConstants.RESULT_HAGGLE_LOSE, [_stake_text]),
                    false
                )
            _play_coin()
        else:
            _show_reason(str(_result.get("reason", "")))
        _need_instant_number = false
        refresh()
    # 答完再结算这一件（押价不动货架，这件货还在账本里）
    if _index >= 0:
        _serve_and_play(_index, _goods_uid)


# 包圆卡答了：接了钱箱进净额（卖价 − 进货价），不改任何货架
func _on_caravan_decided(_accept: bool) -> void:
    _shop_set_card_pause(false, "caravan")
    var _result: Dictionary = EconomyShopOpenUtils.answer_caravan(location_code, _accept)
    if not bool(_result.get("ok", false)):
        _show_reason(str(_result.get("reason", "")))
        return
    if not _accept:
        return
    _caravan_accepted = true
    var _summary: Dictionary = _get_caravan_summary(_caravan_offer)
    stage_node.cash_delta(int(_summary.get("cash", 0)))
    stage_node.show_result(
        StringUtils.replace(
            EconomyShopTextConstants.RESULT_CARAVAN, [int(_summary.get("count", 0))]
        ),
        true
    )
    _play_coin()
    _need_instant_number = false
    refresh()


# 包圆这一单：几件、钱箱该进多少净额。报价里每件净额 = 卖价 − 进货价
# （后端已经把真钱加进去了，这里只算显示用）；没有 profit 字段就按 卖价 − 进货价 现算。
func _get_caravan_summary(_offer: Dictionary) -> Dictionary:
    var _count: int = 0
    var _cash: int = 0
    for _row in _offer.get("goods", []):
        if not (_row is Dictionary):
            continue
        var _row_count: int = int(_row.get("count", 0))
        var _piece: int = 0
        if _row.has("profit"):
            _piece = int(_row.get("profit", 0))
        else:
            _piece = int(_row.get("unit_price", 0)) - int(_row.get("buy_price", 0))
        _count += _row_count
        _cash += _row_count * _piece
    return {"count": _count, "cash": _cash}


# 金币落箱：铺面钱箱数字加这一笔，刷钱箱卡（真钱后端已经加过了）
func _on_sale_played(_index: int, _unit_price: int) -> void:
    stage_node.cash_delta(_unit_price)
    _need_instant_number = false
    refresh()


# 铺面收场（卖完了）：统一走 _stop_show
func _on_show_finished() -> void:
    if _stopping:
        return
    _stop_show()
    _need_instant_number = false
    refresh()


# ------------------------------------------------------------------ 两栏货格

# 左背包、右货架，各填一组 188×72 货格；背包按每件赚从高到低排（后端不排序，这里排）
func _fill_cells(_summary: Dictionary) -> void:
    CommonUtils.clear_node(bag_grid_node)
    CommonUtils.clear_node(shelf_grid_node)
    var _day_budget: int = int(_summary.get("day_budget", 0))

    var _bag_list: Array = EconomyShopUtils.get_bag_goods_view(location_code)
    _bag_list.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        return int(_a.get("profit", 0)) > int(_b.get("profit", 0))
    )
    for _row in _bag_list:
        if not (_row is Dictionary):
            continue
        var _sell_price: int = int(_row.get("sell_price", 0))
        _make_cell(
            bag_grid_node, SIDE_BAG, str(_row.get("uid", "")), int(_row.get("count", 0)), _sell_price,
            {
                # 摆上去会亏（卖价低于背包均价）：小签写「会亏」、卖价标红
                "is_loss": bool(_row.get("held", false)),
                # 卖价超过这座城一天的日预算：小签写「卖不动」
                "is_unsold": _sell_price > _day_budget,
            }
        )
    if bag_grid_node.get_child_count() <= 0:
        _add_empty_label(bag_grid_node, EconomyShopTextConstants.EMPTY_BAG)

    for _row in EconomyShopUtils.get_goods_view(location_code):
        if not (_row is Dictionary):
            continue
        var _sell_price: int = int(_row.get("sell_price", 0))
        var _count: int = int(_row.get("count", 0))
        # 压着 = 卖价低于下一件的成本；卖不动的货不写「压着」（和旧货架行同一口径）
        var _pressed: bool = bool(_row.get("held", false)) and _sell_price <= _day_budget
        # 货架按格显示：一格最多 SLOT_SIZE 件，12 件 → 5 / 5 / 2 三格（背包栏不拆）
        var _slot_total: int = maxi(
            ceili(float(_count) / float(EconomyShopGoodsCell.SLOT_SIZE)), 1
        )
        for _slot_index in range(_slot_total):
            var _slot_unit: int = maxi(
                mini(
                    EconomyShopGoodsCell.SLOT_SIZE,
                    _count - _slot_index * EconomyShopGoodsCell.SLOT_SIZE
                ), 0
            )
            _make_cell(
                shelf_grid_node, SIDE_SHELF, str(_row.get("uid", "")), _slot_unit, _sell_price,
                {
                    "is_unsold": _sell_price > _day_budget,
                    "is_held": _pressed,
                    "held_count": _count,
                    "is_player": int(_row.get("player_count", 0)) > 0,
                    # 第几格：第 1 格不标需求，第 2 格 ×0.55，第 3 格起 ×0.30
                    "slot_index": _slot_index,
                }
            )
    if shelf_grid_node.get_child_count() <= 0:
        _add_empty_label(shelf_grid_node, EconomyShopTextConstants.EMPTY_SHELF)


func _make_cell(
    _grid: GridContainer, _side: int, _goods_uid: String, _count: int, _sell_price: int, _flag: Dictionary
) -> void:
    var _cell: EconomyShopGoodsCell = GOODS_CELL_SCENE.instantiate()
    _grid.add_child(_cell)
    _cell.setup(_goods_uid, _count, _sell_price, _flag)
    _cell.cell_pressed.connect(_on_cell_pressed.bind(_side))


func _add_empty_label(_parent: Control, _text: String) -> void:
    var _empty_label: Label = Label.new()
    CommonUtils.set_text(_empty_label, _text, EconomyUiKit.COLOR_DIM)
    _parent.add_child(_empty_label)


# ------------------------------------------------------------------ 租货铺

func _refresh_rent_box() -> void:
    var _can: Dictionary = EconomyShopUtils.can_rent(location_code)
    var _ok: bool = bool(_can.get("ok", false))
    CommonUtils.set_text(
        rent_info_node,
        StringUtils.replace(
            EconomyShopTextConstants.RENT_INFO,
            [RollingNumberLabel.format_amount(EconomyShopUtils.get_rent_price(location_code))]
        )
    )
    if _ok:
        CommonUtils.set_text(rent_reason_node, "")
    else:
        CommonUtils.set_text(rent_reason_node, str(_can.get("reason", "")))
    rent_button_node.disabled = not _ok


func _on_rent_button_pressed() -> void:
    var _result: Dictionary = EconomyShopUtils.rent(location_code)
    if not _handle_result(_result):
        return
    _play_coin()
    _need_instant_number = true
    refresh()


# ------------------------------------------------------------------ 点格子弹小框

# 点背包格：摆 1 / 摆 5 / 全摆；点货架格：取回 1 / 取回 5 / 全部，压着的货多一个「亏本清掉」
func _on_cell_pressed(_goods_uid: String, _side: int) -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    # 押价窗 / 包圆卡开着时不能动货架：包圆按卡上的报价成交，货变了数字会对不上
    if not _shop_card_open_map.is_empty():
        return
    _popup_side = _side
    _popup_goods_uid = _goods_uid
    var _one: String = EconomyShopTextConstants.BTN_ADD_ONE
    var _five: String = EconomyShopTextConstants.BTN_ADD_FIVE
    var _all: String = EconomyShopTextConstants.BTN_ADD_ALL
    var _extra_text: String = ""
    var _button_list: Array = [
        {"text": _one, "amount": 1},
        {"text": _five, "amount": 5},
        {"text": _all, "amount": -1},
    ]
    if _side == SIDE_SHELF:
        _one = EconomyShopTextConstants.BTN_TAKE_ONE
        _five = EconomyShopTextConstants.BTN_TAKE_FIVE
        _all = EconomyShopTextConstants.BTN_AMOUNT_ALL
        _button_list = [
            {"text": _one, "amount": 1},
            {"text": _five, "amount": 5},
            {"text": _all, "amount": -1},
        ]
        _extra_text = _get_clear_button_text(_goods_uid)
        # 掌柜的货取不回来：玩家自己没摆这件，就不给取回按钮
        if _get_player_count(_goods_uid) <= 0:
            _button_list = []
            # 掌柜的货取不回来：没有任何按钮时不弹框（弹了就是全屏挡板，点什么都没用），
            # 底部写一句；有「亏本清掉」入口的照常弹
            if StringUtils.is_empty(_extra_text):
                _show_reason(EconomyShopConstants.REASON_PLAYER_ONLY)
                return
    _popup_node.open(_get_popup_title(_goods_uid, _side), _button_list, _extra_text)
    popup_root_node.show()
    # 数量小框开着：守店停表
    _shop_set_card_pause(true, "popup")


# 小框标题：货名 + 旧五列表里那几列（成本、每件赚、行情），字少、一行看完
func _get_popup_title(_goods_uid: String, _side: int) -> String:
    var _name: String = EconomyPriceUtils.get_goods_name(_goods_uid)
    var _detail: String = ""
    if _side == SIDE_BAG:
        for _row in EconomyShopUtils.get_bag_goods_view(location_code):
            if not (_row is Dictionary) or str(_row.get("uid", "")) != _goods_uid:
                continue
            # 每件赚一律写数字：会亏时以前把「会亏」接在「赚」后面，标题会印出「赚 会亏」
            _detail = StringUtils.replace(
                EconomyShopTextConstants.BAG_COST,
                [RollingNumberLabel.format_amount(int(_row.get("cost_avg", 0)))]
            ) + " · " + EconomyShopTextConstants.HEADER_PROFIT + " " + _format_profit(
                int(_row.get("profit", 0))
            )
            break
    else:
        for _row in EconomyShopUtils.get_goods_view(location_code):
            if not (_row is Dictionary) or str(_row.get("uid", "")) != _goods_uid:
                continue
            var _profit_text: String = _format_profit(int(_row.get("profit", 0)))
            var _pressed: bool = (
                bool(_row.get("held", false))
                and int(_row.get("sell_price", 0)) <= EconomyShopUtils._get_daily_budget(location_code)
            )
            if _pressed:
                _detail = StringUtils.replace(EconomyShopTextConstants.HELD_PROFIT, [_profit_text])
            else:
                _detail = EconomyShopTextConstants.HEADER_PROFIT + " " + _profit_text
            var _other_city: String = str(_row.get("other_city", ""))
            if _other_city != "":
                _detail += " · " + StringUtils.replace(
                    EconomyShopTextConstants.OTHER_PRICE,
                    [_other_city, RollingNumberLabel.format_amount(int(_row.get("other_price", 0)))]
                )
            break
    if _detail == "":
        return _name
    return _name + " · " + _detail


func _format_profit(_profit: int) -> String:
    var _text: String = RollingNumberLabel.format_amount(_profit)
    if _profit > 0:
        _text = "+" + _text
    return _text


# 压着的货才出「亏本清掉」；已经开着时写「取消清掉」（和旧货架行一致）
func _get_clear_button_text(_goods_uid: String) -> String:
    for _row in EconomyShopUtils.get_goods_view(location_code):
        if not (_row is Dictionary) or str(_row.get("uid", "")) != _goods_uid:
            continue
        var _pressed: bool = (
            bool(_row.get("held", false))
            and int(_row.get("sell_price", 0)) <= EconomyShopUtils._get_daily_budget(location_code)
        )
        if not _pressed:
            return ""
        if bool(_row.get("clear_on", false)):
            return EconomyShopTextConstants.BTN_CLEAR_CANCEL
        return EconomyShopTextConstants.BTN_CLEAR
    return ""


func _on_popup_amount_chosen(_amount: int) -> void:
    # 先让小框自己复位（_is_open），再收弹层，不然它以为自己还开着
    _popup_node.close_popup()
    popup_root_node.hide()
    _shop_set_card_pause(false, "popup")
    if _popup_side == SIDE_BAG:
        _add_goods(_popup_goods_uid, _amount)
    else:
        _remove_goods(_popup_goods_uid, _amount)

func _on_popup_extra_pressed() -> void:
    _popup_node.close_popup()
    popup_root_node.hide()
    _shop_set_card_pause(false, "popup")
    _set_clear_order(_popup_goods_uid)


# 点小框外面 / 按小框上的「取消」：只关小框，不做事
func _on_popup_cancelled() -> void:
    _popup_node.close_popup()
    popup_root_node.hide()
    _shop_set_card_pause(false, "popup")

# _count 传 -1 表示能取回的全部；只有玩家自己摆的那部分能取回，掌柜的货不行
func _remove_goods(_goods_uid: String, _count: int) -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    var _player_count: int = _get_player_count(_goods_uid)
    if _player_count <= 0:
        _show_reason(EconomyShopConstants.REASON_PLAYER_ONLY)
        return
    var _want: int = _player_count if _count < 0 else mini(_count, _player_count)
    var _result: Dictionary = EconomyShopUtils.remove_goods(location_code, _goods_uid, _want)
    if not _handle_result(_result):
        return
    _play_click()
    refresh()
    # 取货：货架上飘一下这件货
    stage_node.flash_goods(_goods_uid)


func _get_player_count(_goods_uid: String) -> int:
    for _row in EconomyShopUtils.get_goods_view(location_code):
        if _row is Dictionary and str(_row.get("uid", "")) == _goods_uid:
            return int(_row.get("player_count", 0))
    return 0


# 「亏本清掉」：开着的时候点一下直接取消；要开先弹确认框
func _set_clear_order(_goods_uid: String) -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    var _clear_on: bool = false
    for _row in EconomyShopUtils.get_goods_view(location_code):
        if _row is Dictionary and str(_row.get("uid", "")) == _goods_uid:
            _clear_on = bool(_row.get("clear_on", false))
            break
    if _clear_on:
        EconomyShopUtils.set_clear_order(location_code, _goods_uid, false)
        _play_click()
        refresh()
        return
    _confirm_mode = CONFIRM_CLEAR_ORDER
    _confirm_goods_uid = _goods_uid
    confirm_box_node.update_content(EconomyShopTextConstants.CONFIRM_CLEAR)
    confirm_box_node.confirm_button_node.update_text(EconomyShopTextConstants.CONFIRM_CLEAR_OK)
    confirm_box_node.open()
    _shop_set_card_pause(true, "confirm")


func _on_add_all_button_pressed() -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    var _moved: int = 0
    for _bag_row in EconomyShopUtils.get_bag_goods_view(location_code):
        if not (_bag_row is Dictionary):
            continue
        var _summary: Dictionary = EconomyShopUtils.get_summary(location_code)
        var _free: int = int(_summary.get("capacity", 0)) - int(_summary.get("stock_count", 0))
        if _free <= 0:
            break
        var _count: int = mini(int(_bag_row.get("count", 0)), _free)
        if _count <= 0:
            continue
        var _result: Dictionary = EconomyShopUtils.add_goods(location_code, str(_bag_row.get("uid", "")), _count)
        if bool(_result.get("ok", false)):
            _moved += _count
    if _moved <= 0:
        if EconomyShopUtils.get_bag_goods_view(location_code).is_empty():
            _show_reason(EconomyShopTextConstants.EMPTY_BAG)
        else:
            _show_reason(EconomyShopTextConstants.REASON_FULL)
        return
    _play_click()
    refresh()
    # 全摆：飘最后摆上去的那件（飘图标位只有几个，不一次全飘）
    # 全摆：只飘第一件（飘图标位只有几个，不一次全飘）
    var _shelf_view: Array = EconomyShopUtils.get_goods_view(location_code)
    if not _shelf_view.is_empty() and _shelf_view[0] is Dictionary:
        stage_node.flash_goods(str(_shelf_view[0].get("uid", "")))
    # 卖价超过这座城一天的日预算：照常摆上、随时免费取回，只提示一句（同 _add_goods）
    var _day_budget: int = int(EconomyShopUtils.get_summary(location_code).get("day_budget", 0))
    for _row in EconomyShopUtils.get_goods_view(location_code):
        if not (_row is Dictionary):
            continue
        if int(_row.get("sell_price", 0)) > _day_budget:
            _show_reason(
                StringUtils.replace(
                    EconomyShopTextConstants.ADD_UNSELLABLE_HINT,
                    [RollingNumberLabel.format_amount(_day_budget)]
                )
            )
            break


# _count 传 -1 表示背包里的全部
func _add_goods(_goods_uid: String, _count: int) -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    var _bag_count: int = LocationUtils.get_goods_count(WSData.get_player_goods(), _goods_uid)
    if _bag_count <= 0:
        _show_reason(EconomyShopTextConstants.REASON_NO_BAG_GOODS)
        return
    var _summary: Dictionary = EconomyShopUtils.get_summary(location_code)
    var _free: int = int(_summary.get("capacity", 0)) - int(_summary.get("stock_count", 0))
    if _free <= 0:
        _show_reason(EconomyShopTextConstants.REASON_FULL)
        return
    var _want: int = _bag_count if _count < 0 else mini(_count, _bag_count)
    var _result: Dictionary = EconomyShopUtils.add_goods(location_code, _goods_uid, mini(_want, _free))
    if not _handle_result(_result):
        return
    _play_click()
    refresh()
    # 摆货：货架上飘一下这件货
    stage_node.flash_goods(_goods_uid)
    # 卖价超过这座城一天的日预算：照常摆上、随时免费取回，只提示一句
    var _day_budget: int = int(_summary.get("day_budget", 0))
    for _row in EconomyShopUtils.get_goods_view(location_code):
        if not (_row is Dictionary) or str(_row.get("uid", "")) != _goods_uid:
            continue
        if int(_row.get("sell_price", 0)) > _day_budget:
            _show_reason(
                StringUtils.replace(
                    EconomyShopTextConstants.ADD_UNSELLABLE_HINT,
                    [RollingNumberLabel.format_amount(_day_budget)]
                )
            )
        break


# ------------------------------------------------------------------ 钱箱

func _on_deposit_button_pressed() -> void:
    _show_amount_chooser(true)


func _on_withdraw_button_pressed() -> void:
    _show_amount_chooser(false)


func _show_amount_chooser(_is_deposit: bool) -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    _amount_is_deposit = _is_deposit
    amount_box_node.visible = true
    _refresh_amount_title()


func _refresh_amount_title() -> void:
    var _have: int = EconomyShopUtils.get_cash(location_code)
    var _template: String = EconomyShopTextConstants.AMOUNT_TITLE_WITHDRAW
    if _amount_is_deposit:
        _have = WSData.get_player_money()
        _template = EconomyShopTextConstants.AMOUNT_TITLE_DEPOSIT
    CommonUtils.set_text(
        amount_title_node,
        StringUtils.replace(_template, [RollingNumberLabel.format_amount(_have)])
    )


func _on_amount_button_pressed(_index: int) -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    var _amount: int = 0
    if _index < 0:
        _amount = EconomyShopUtils.get_cash(location_code)
        if _amount_is_deposit:
            _amount = WSData.get_player_money()
    elif _index < AMOUNT_LIST.size():
        _amount = int(AMOUNT_LIST[_index])

    if _amount <= 0:
        if _amount_is_deposit:
            _show_reason(EconomyShopTextConstants.REASON_NO_MONEY)
        else:
            _show_reason(EconomyShopTextConstants.REASON_NO_CASH)
        return

    var _result: Dictionary = {}
    if _amount_is_deposit:
        _result = EconomyShopUtils.deposit(location_code, _amount)
    else:
        _result = EconomyShopUtils.withdraw(location_code, _amount)
    if not _handle_result(_result):
        return
    _play_coin()
    _pop_amount(cash_number_node, _amount if _amount_is_deposit else -_amount)
    amount_box_node.visible = false
    # 演出中存 / 取：铺面钱箱的真值跟着变，不然演完对不上
    if _show_playing:
        stage_node.cash_delta(_amount if _amount_is_deposit else -_amount)
    refresh()
    # 存取钱：钱箱开合一下
    stage_node.pulse_chest()


func _on_amount_cancel_button_pressed() -> void:
    amount_box_node.visible = false
    _show_hint()


# ------------------------------------------------------------------ 掌柜 / 进货 / 货架 / 退租

func _on_clerk_button_pressed() -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    var _level: int = int(EconomyShopUtils.get_summary(location_code).get("clerk_level", 0))
    if _level >= 3:
        return
    # 小城升级不划算（经营取舍定稿第 6 条）：先把话放在确认框里说清楚
    if EconomyShopUtils._get_population(location_code) < EconomyShopConstants.RENT_POPULATION_MID:
        _confirm_mode = CONFIRM_UPGRADE_CLERK
        confirm_box_node.update_content(EconomyShopTextConstants.CONFIRM_UPGRADE_CLERK_SMALL)
        confirm_box_node.confirm_button_node.update_text(EconomyShopTextConstants.CONFIRM_UPGRADE_CLERK_OK)
        confirm_box_node.open()
        _shop_set_card_pause(true, "confirm")
        return
    _hire_clerk()


func _hire_clerk() -> void:
    var _level: int = int(EconomyShopUtils.get_summary(location_code).get("clerk_level", 0))
    var _result: Dictionary = EconomyShopUtils.hire_clerk(location_code, _level + 1)
    if not _handle_result(_result):
        return
    _play_coin()
    refresh()


func _on_restock_button_pressed() -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    EconomyShopUtils.set_allow_restock(location_code, restock_button_node.button_pressed)
    _play_click()
    refresh()


func _on_capacity_button_pressed() -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    var _result: Dictionary = EconomyShopUtils.upgrade_capacity(location_code)
    if not _handle_result(_result):
        return
    _play_coin()
    refresh()


func _on_close_shop_button_pressed() -> void:
    if not EconomyShopUtils.has_shop(location_code):
        return
    _confirm_mode = CONFIRM_CLOSE_SHOP
    confirm_box_node.update_content(_get_close_shop_confirm_text())
    confirm_box_node.confirm_button_node.update_text(EconomyShopTextConstants.CONFIRM_CLOSE_SHOP_OK)
    confirm_box_node.open()
    _shop_set_card_pause(true, "confirm")


# 退租确认框：货架上有掌柜的货时，写清楚要按成本扣多少
func _get_close_shop_confirm_text() -> String:
    var _clerk_count: int = 0
    var _clerk_cost: int = 0
    for _row in EconomyShopUtils.get_goods_view(location_code):
        if not (_row is Dictionary):
            continue
        var _count: int = int(_row.get("clerk_count", 0))
        _clerk_count += _count
        _clerk_cost += _count * int(_row.get("clerk_cost", 0))
    if _clerk_count <= 0:
        return EconomyShopTextConstants.CONFIRM_CLOSE_SHOP
    return StringUtils.replace(
        EconomyShopTextConstants.CONFIRM_CLOSE_SHOP_WITH_CLERK,
        [_clerk_count, RollingNumberLabel.format_amount(_clerk_cost)]
    )


func _on_confirm_box_confirm() -> void:
    var _mode: int = _confirm_mode
    _confirm_mode = CONFIRM_NONE
    _shop_set_card_pause(false, "confirm")
    match _mode:
        CONFIRM_CLOSE_SHOP:
            # 退租前先打烊，免得铺面还在演一家不存在的店
            _stop_show()
            var _result: Dictionary = EconomyShopUtils.close_shop(location_code)
            if not _handle_result(_result):
                return
            _play_coin()
            amount_box_node.visible = false
            _need_instant_number = true
            refresh()
        CONFIRM_UPGRADE_CLERK:
            _hire_clerk()
        CONFIRM_CLEAR_ORDER:
            EconomyShopUtils.set_clear_order(location_code, _confirm_goods_uid, true)
            _play_click()
            refresh()


# 确认框点了「再想想」：什么也不做，守店接着走
func _on_confirm_box_cancel() -> void:
    _confirm_mode = CONFIRM_NONE
    _shop_set_card_pause(false, "confirm")

# ------------------------------------------------------------------ 小工具

func _set_number(_node: RollingNumberLabel, _value: int) -> void:
    if _need_instant_number:
        _node.set_value_instant(_value)
    else:
        _node.set_value(_value)


# 操作结果：成功回到说明文字，失败把原因（后端给的 reason）红字显示在底部
func _handle_result(_result: Dictionary) -> bool:
    if bool(_result.get("ok", false)):
        _show_hint()
        return true
    _show_reason(str(_result.get("reason", "")))
    return false


func _show_hint() -> void:
    CommonUtils.set_text(message_label_node, EconomyShopTextConstants.HINT_CASH, EconomyUiKit.COLOR_DIM)


# 底部说明写成指定一句（清账提示 / 天亮提示）
func _show_hint_text(_text: String) -> void:
    CommonUtils.set_text(message_label_node, _text, EconomyUiKit.COLOR_DIM)


func _show_reason(_reason: String) -> void:
    if _reason == "":
        _show_hint()
        return
    CommonUtils.set_text(message_label_node, _reason, EconomyUiKit.COLOR_BAD)


# 钱箱存取飘字。飘字留在钱箱卡片里：贴着数字右边起飘、只上浮一点，
# 不飘出卡片去压上面的「今天收入」。数字很长时最多退到卡片右内缘，不会盖到别的卡片。
func _pop_amount(_node: RollingNumberLabel, _amount: int) -> void:
    var _float_node: FloatingText = FLOAT_TEXT_SCENE.instantiate()
    _float_node.rise_distance = 14.0
    _float_node.pop_amount(self, _node.global_position, _amount, " 德里")
    # 数字还在滚，位置按滚完后的宽度算，滚动中也不会和数字叠在一起
    var _number_right: float = _node.global_position.x + _get_text_width(
        _node, RollingNumberLabel.format_amount(_node.value + _amount) + _node.suffix
    )
    var _float_width: float = _get_text_width(_float_node.label_node, _float_node.label_node.text)
    var _center_x: float = _number_right + 8.0 + _float_width * 0.5
    var _right_limit: float = _node.global_position.x + _node.size.x - 4.0 - _float_width * 0.5
    _float_node.global_position = Vector2(
        minf(_center_x, _right_limit), _node.global_position.y + _node.size.y * 0.5 + 6.0
    )


func _get_text_width(_label: Label, _text: String) -> float:
    return _label.get_theme_font("font").get_string_size(
        _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.get_theme_font_size("font_size")
    ).x


func _play_coin() -> void:
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)


func _play_click() -> void:
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)
