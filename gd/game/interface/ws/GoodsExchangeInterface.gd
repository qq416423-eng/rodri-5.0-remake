extends Control
class_name GoodsExchangeInterface

@onready var equipment_detail_interface_node = $Other / EquipmentDetailInterface as EquipmentDetailInterface
@onready var left_show_equipment_detail_interface_point_node = $LeftGoodsListInterface / ShowEquipmentDetailInterfacePoint
@onready var right_show_equipment_detail_interface_point_node = $RightGoodsListInterface / ShowEquipmentDetailInterfacePoint
@onready var soldier_equipment_interface_node = $HeroInfoRoot / SoldierEquipmentInterface as SoldierEquipmentInterface
@onready var mid_show_equipment_detail_interface_point = $HeroInfoRoot / ShowEquipmentDetailInterfacePoint
@onready var left_goods_list_interface_node = $LeftGoodsListInterface as GoodsListInterface
@onready var right_goods_list_interface_node = $RightGoodsListInterface as GoodsListInterface
@onready var button_root_node = $ButtonRoot
@onready var eg_money_interface_node = $HeroInfoRoot / EGMoneyInterface as EGMoneyInterface
@onready var confirm_box_node = $SubPageRoot / ConfirmBox as ConfirmBox
@onready var remark_button_node = $ButtonRoot / RemarkButton
@onready var close_button_node = $ButtonRoot / CloseButton
@onready var sell_all_button_node = $ButtonRoot / SellAllButton
@onready var buy_all_button_node = $ButtonRoot / BuyAllButton
@onready var remark_box_node = $RightGoodsListInterface / RemarkBox as ContentBox
@onready var equip_cancel_button_node: CommonButton2 = $HeroInfoRoot / EquipCancelButton
@onready var store_funds_insufficient_confirm_box_node: ConfirmBox = $SubPageRoot / StoreFundsInsufficientConfirmBox
@onready var remain_loot_confirm_box_node: ConfirmBox = $SubPageRoot / RemainLootConfirmBox
@onready var goods_category_button_list_for_shop_node: GoodsCategoryButtonListForShop = $LeftGoodsListInterface / GoodsCategoryButtonListForShop
@onready var change_category_confirm_box_node: ConfirmBox = $SubPageRoot / ChangeCategoryConfirmBox
@onready var soldier_prop_with_background_interface_node: SoldierPropWithBackgroundInterface = $RightGoodsListInterface / SoldierPropWithBackgroundInterface

# 经营支柱 M2: 行情按钮和行情面板
@onready var market_button_node: CommonButton = $ButtonRoot / MarketButton
@onready var market_interface_node: EconomyMarketInterface = $MarketInterface

# 经营支柱 第五轮: 原版这几块的根节点（第九轮起货铺不再挂在这里，保留给旧探针用）
@onready var hero_info_root_node: Control = $HeroInfoRoot
@onready var other_node: Control = $Other

# 经营支柱 M4 v3: 实时负重/超载提示条（复用原版 BIMessageDarkFrame 像素九宫格 + fusion-pixel 字体 + 载具像素图标）
const _TRADE2_FRAME_NORMAL_PATH: String = "res://resource/baseUI/message_dark_frame.png"
const _TRADE2_FRAME_OVERLOAD_PATH: String = "res://resource/baseUI/message_red_frame.png"
const _TRADE2_FONT_THEME_PATH: String = "res://tres/fontTheme/font_2.tres"
const _TRADE2_PACK_ICON_PATH: String = "res://resource/icon/economy/trade2/caravan_lv0_pack.png"
var _trade2_load_root_node: Control = null
var _trade2_load_bg_node: NinePatchRect = null
var _trade2_load_icon_node: TextureRect = null
var _trade2_load_bar_node: Label = null
var _trade2_load_fill_node: ColorRect = null


@export var right_goods_title: String = ""

@export var is_show_right_goods_flag_pic: bool = true

@export var is_need_compute_price: bool = true
@export var goods_exchange_type_enum: String = CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION

@export var is_hide_equipment_detail_equip_button: = false

var select_node
var equip_replacing

var change_money = 0

var expected_change_money = 0

var init_change_money = 0

# 经营支柱 M2: 这次交易里买入花了多少、卖出得了多少（给一趟行商记账用）
var buy_cost_change_money: int = 0
var sell_income_change_money: int = 0
var left_price_ratio: = 1.0

var location_type_enum: String = ""
var current_location_code: = ""
var sell_etype_list = []
# 经营支柱 第二阶段：开店报价快照（报价期价格变化先提示核对，避免静默按新价扣款）
var _stage2_quote_snapshot: Dictionary = {}
var _pending_trade: Callable



signal close_sign()

func _ready():
    if StringUtils.is_not_empty(right_goods_title):
        right_goods_list_interface_node.update_title(right_goods_title)


    right_goods_list_interface_node.show_or_hide_flag_pic(is_show_right_goods_flag_pic)

    match goods_exchange_type_enum:
        CommonConstants.GOODS_EXCHANGE_TYPE.TROPHY:

            remark_button_node.show()
            close_button_node.hide()
            sell_all_button_node.hide()
        CommonConstants.GOODS_EXCHANGE_TYPE.MY_ITEMS:

            remark_button_node.hide()
            sell_all_button_node.hide()
            buy_all_button_node.hide()
        CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:

            remark_button_node.show()
            buy_all_button_node.hide()
        CommonConstants.GOODS_EXCHANGE_TYPE.WAREHOUSE:
            remark_button_node.hide()
            close_button_node.hide()



    equipment_detail_interface_node.update_is_hide_equipment_detail_equip_button(is_hide_equipment_detail_equip_button)
    _custom_ready()

func _custom_ready() -> void :
    # DATA-C: 接线-英雄滚动列表 — 开启英雄选择列表的滚动模式（HERO_LIST_VISIBLE_COUNT=6，超出滚动）；
    # HeroSelectInterface 默认关闭该特性，必须在此显式开启才生效（v60x 同位置）
    soldier_equipment_interface_node.hero_select_interface_node.enable_hero_list_scroll()

    # 经营支柱 M2: 行情按钮（文字从常量来）和行情面板
    CommonUtils.set_text(market_button_node.name_node, EconomyTextConstants.BTN_MARKET)
    market_button_node.name_node.visible = true
    market_button_node.name_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    market_button_node.custom_pressed.connect(_on_market_button_custom_pressed)
    store_funds_insufficient_confirm_box_node.cancel.connect(_cancel_pending_trade)
    market_interface_node.close_sign.connect(_on_market_interface_close_sign)
    market_interface_node.price_modifier_changed.connect(_on_market_interface_price_modifier_changed)

    # 经营支柱 M4 v3: 在人物信息底板与金额条之间放一行紧凑的负重/超载提示
    _setup_trade2_load_bar()

    # 经营支柱 第九轮: 货铺界面从这里搬到据点界面（地点卡「货铺」→ EconomyShopInterface），
    # 杂货铺界面不再挂货铺按钮和货铺面板


func _setup_trade2_load_bar() -> void :
    if _trade2_load_bar_node != null and is_instance_valid(_trade2_load_bar_node):
        return
    var _root: Control = Control.new()
    _root.name = "Trade2LoadRoot"
    _root.layout_mode = 0
    _root.offset_left = 48.0
    _root.offset_top = 508.0
    _root.offset_right = 376.0
    _root.offset_bottom = 562.0
    _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.hide()

    # 复用原版 BIMessageDarkFrame 像素九宫格底框（与下方 EGMoneyInterface 样式统一）
    var _bg: NinePatchRect = NinePatchRect.new()
    _bg.name = "LoadFrame"
    _bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _bg.texture = load(_TRADE2_FRAME_NORMAL_PATH)
    _bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _bg.patch_margin_left = 16
    _bg.patch_margin_top = 10
    _bg.patch_margin_right = 16
    _bg.patch_margin_bottom = 12
    _bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(_bg)

    var _hbox: HBoxContainer = HBoxContainer.new()
    _hbox.name = "LoadContent"
    _hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _hbox.offset_left = 14.0
    _hbox.offset_top = 6.0
    _hbox.offset_right = -14.0
    _hbox.offset_bottom = -8.0
    _hbox.add_theme_constant_override("separation", 10)
    _hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(_hbox)

    # 左侧真实载具像素图标（复用游戏马市/商队像素贴图）
    var _icon: TextureRect = TextureRect.new()
    _icon.name = "CarriageIcon"
    _icon.custom_minimum_size = Vector2(36.0, 36.0)
    _icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _icon.texture = load(_TRADE2_PACK_ICON_PATH)
    _icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _hbox.add_child(_icon)

    var _vbox: VBoxContainer = VBoxContainer.new()
    _vbox.name = "LoadInfoStack"
    _vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _vbox.alignment = BoxContainer.ALIGNMENT_CENTER
    _vbox.add_theme_constant_override("separation", 4)
    _vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _hbox.add_child(_vbox)

    # 原版 fusion-pixel 像素字体主题
    var _lbl: Label = Label.new()
    _lbl.name = "Trade2LoadBar"
    _lbl.theme = load(_TRADE2_FONT_THEME_PATH)
    _lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    _lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _vbox.add_child(_lbl)

    # 像素风直角载重进度槽（无圆角无模糊，与原版像素 UI 保持一致）
    var _track_border: ColorRect = ColorRect.new()
    _track_border.name = "LoadTrackBorder"
    _track_border.custom_minimum_size = Vector2(0.0, 10.0)
    _track_border.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _track_border.color = Color(0.14, 0.10, 0.07, 1.0)
    _track_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _vbox.add_child(_track_border)

    var _track_inner: ColorRect = ColorRect.new()
    _track_inner.name = "LoadTrackInner"
    _track_inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _track_inner.offset_left = 2.0
    _track_inner.offset_top = 2.0
    _track_inner.offset_right = -2.0
    _track_inner.offset_bottom = -2.0
    _track_inner.color = Color(0.24, 0.18, 0.13, 1.0)
    _track_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _track_border.add_child(_track_inner)

    var _fill: ColorRect = ColorRect.new()
    _fill.name = "LoadFill"
    _fill.anchor_left = 0.0
    _fill.anchor_top = 0.0
    _fill.anchor_right = 0.0
    _fill.anchor_bottom = 1.0
    _fill.offset_left = 0.0
    _fill.offset_top = 0.0
    _fill.offset_right = 0.0
    _fill.offset_bottom = 0.0
    _fill.color = Color(0.45, 0.72, 0.36, 1.0)
    _fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _track_inner.add_child(_fill)

    hero_info_root_node.add_child(_root)
    _trade2_load_root_node = _root
    _trade2_load_bg_node = _bg
    _trade2_load_icon_node = _icon
    _trade2_load_bar_node = _lbl
    _trade2_load_fill_node = _fill


func _refresh_trade2_load_bar() -> void :
    if _trade2_load_bar_node == null or not is_instance_valid(_trade2_load_bar_node):
        return
    if goods_exchange_type_enum != CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION \
            and goods_exchange_type_enum != CommonConstants.GOODS_EXCHANGE_TYPE.MY_ITEMS:
        if _trade2_load_root_node != null and is_instance_valid(_trade2_load_root_node):
            _trade2_load_root_node.hide()
        _trade2_load_bar_node.hide()
        return

    var _weight: float = 0.0
    var _cap: int = 0
    var _best_cap_single: int = -1
    var _best_icon_path: String = _TRADE2_PACK_ICON_PATH
    var _list = left_goods_list_interface_node.json if left_goods_list_interface_node != null else []
    if _list is Array:
        for _entry in _list:
            if not (_entry is Dictionary):
                continue
            var _item = _entry.get("item", {})
            if not (_item is Dictionary):
                continue
            var _uid: String = str(_item.get("uid", ""))
            var _cnt: int = int(_entry.get("count", 0))
            if StringUtils.is_empty(_uid) or _cnt <= 0:
                continue
            var _def = GoodsUtils.get_json_by_uid(_uid)
            if not (_def is Dictionary):
                continue
            var _stype = WeaponTypeConstants.get_stype(_uid)
            if _stype == WeaponTypeConstants.STYPE_ENUM.HORSE or _stype == WeaponTypeConstants.STYPE_ENUM.CARRIAGE:
                if CommonUtils.get_value(_item, "quality", WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON) \
                        < WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.COMMON:
                    continue
                if _def.has("carrying_capacity"):
                    var _single_cap: int = int(_def.carrying_capacity)
                    _cap += _single_cap * _cnt
                    var _cover: String = str(_def.get("cover_path", ""))
                    if _single_cap > _best_cap_single and StringUtils.is_not_empty(_cover):
                        _best_cap_single = _single_cap
                        _best_icon_path = _cover
            else:
                _weight += float(_def.get("weight", 0.0)) * float(_cnt)

    var _w_int: int = int(round(_weight))
    var _ratio: float = 0.0
    var _is_overloaded: bool = false
    if _cap <= 0 and _w_int > 0:
        _is_overloaded = true
        _ratio = 1.0
        _trade2_load_bar_node.text = "负重 %d/0 · 徒步减速" % [_w_int]
        _trade2_load_bar_node.add_theme_color_override("font_color", Color(1.0, 0.88, 0.58, 1.0))
    elif _cap > 0 and _weight > float(_cap):
        _is_overloaded = true
        _ratio = 1.0
        _trade2_load_bar_node.text = "载重 %d/%d · 超载减速" % [_w_int, _cap]
        _trade2_load_bar_node.add_theme_color_override("font_color", Color(1.0, 0.92, 0.86, 1.0))
    else:
        _ratio = clampf(_weight / float(max(_cap, 1)), 0.0, 1.0) if _cap > 0 else 0.0
        _trade2_load_bar_node.text = "载重 %d/%d · 未超载" % [_w_int, _cap]
        _trade2_load_bar_node.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82, 1.0))

    if _trade2_load_bg_node != null and is_instance_valid(_trade2_load_bg_node):
        _trade2_load_bg_node.texture = load(_TRADE2_FRAME_OVERLOAD_PATH if _is_overloaded else _TRADE2_FRAME_NORMAL_PATH)
    if _trade2_load_icon_node != null and is_instance_valid(_trade2_load_icon_node):
        var _tex = load(_best_icon_path)
        if _tex != null:
            _trade2_load_icon_node.texture = _tex
    if _trade2_load_fill_node != null and is_instance_valid(_trade2_load_fill_node):
        _trade2_load_fill_node.anchor_right = _ratio
        if _is_overloaded:
            _trade2_load_fill_node.color = Color(0.92, 0.34, 0.26, 1.0)
        elif _ratio >= 0.85:
            _trade2_load_fill_node.color = Color(0.88, 0.65, 0.24, 1.0)
        else:
            _trade2_load_fill_node.color = Color(0.45, 0.72, 0.36, 1.0)

    if _trade2_load_root_node != null and is_instance_valid(_trade2_load_root_node):
        _trade2_load_root_node.show()
    _trade2_load_bar_node.show()


func init_base(
    _left_goods_json: Array, _other_goods_json: Array, _team_data: Dictionary, 
    _left_price_ratio: = GoodsConfig.MY_ITEMS_PRICE_RATIO, 
    _right_price_ratio: = 1.0, 
    _left_commodity_price_ratio: = MWConfig.MY_COMMODITY_ITEMS_PRICE_RATIO, 
    _need_clear_category_show: = true, 
    _select_pre_hero: bool = false
):




    left_price_ratio = _left_price_ratio


    left_goods_list_interface_node.init(_left_goods_json, _left_price_ratio, _left_commodity_price_ratio, _need_clear_category_show)
    right_goods_list_interface_node.init(_other_goods_json, _right_price_ratio)

    if not _team_data.is_empty():
        soldier_equipment_interface_node.init_select(
            SoldierUtils.get_hero_json_list(_team_data.team), 
            _select_pre_hero
        )
        eg_money_interface_node.init(_team_data.money)

    if is_need_compute_price:
        right_goods_list_interface_node.update_is_show_money(true)

    _refresh_trade2_load_bar()


func init_location_shop(_location_code: String, _location_type_enum: String):
    location_type_enum = _location_type_enum
    current_location_code = _location_code
    sell_etype_list = LocationConstants.get_sell_etype(_location_type_enum)



    _handle_temp_grocery_price_info()


    left_goods_list_interface_node.set_sell_etype_list(sell_etype_list)

    init(WSLocationData.get_goods_json(_location_code, _location_type_enum))

    # 经营支柱 M2: 只有杂货铺显示行情按钮。第三轮起货架不再标「特产 / 紧俏 / 涨 / 跌」
    var _is_grocery: bool = location_type_enum == LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY
    market_button_node.visible = _is_grocery


    right_goods_list_interface_node.update_flag_style(_location_type_enum)


    right_goods_list_interface_node.init_shop_money(WSLocationData.get_shop_money(_location_code, _location_type_enum))


    if WSLocationData.get_location_type(_location_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
        goods_category_button_list_for_shop_node.clear()
        goods_category_button_list_for_shop_node.choose(_location_type_enum)
        left_show_category([_location_type_enum])
        goods_category_button_list_for_shop_node.show_ani()
    else:
        goods_category_button_list_for_shop_node.hide()
        left_show_category([_location_type_enum])

func init(
    _other_goods_json = [], 
    _need_clear_category_show: = true, 

    _select_pre_hero: = false
):
    if goods_exchange_type_enum == CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:
        pass
    else:

        sell_etype_list = []


    var _price_ratio = SkillUtils.get_skill_trade_effect_ratio(WSData.get_player_team_node().team_info.skill_trade)
    var _left_price_ratio: float = 1.0 + _price_ratio
    var _right_price_ratio: float = 1.0 - _price_ratio


    var _left_commodity_price_ratio = _left_price_ratio * MWConfig.MY_COMMODITY_ITEMS_PRICE_RATIO
    _left_price_ratio = _left_price_ratio * GoodsConfig.MY_ITEMS_PRICE_RATIO

    match goods_exchange_type_enum:
        CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:
            init_base(
                WSData.player_data.goods, _other_goods_json, WSData.player_data, 
                _left_price_ratio, _right_price_ratio, 
                _left_commodity_price_ratio, 
                _need_clear_category_show, 
                _select_pre_hero
            )
        CommonConstants.GOODS_EXCHANGE_TYPE.MY_ITEMS:
            init_base(
                WSData.player_data.goods, [], WSData.player_data, 
                _left_price_ratio, _right_price_ratio, 
                _left_commodity_price_ratio, 
                _need_clear_category_show, 
                _select_pre_hero
            )
        CommonConstants.GOODS_EXCHANGE_TYPE.TROPHY:
            init_base(
                WSData.player_data.goods, _other_goods_json, WSData.player_data, 
                _left_price_ratio, 1.0, 
                _left_commodity_price_ratio, 
                _need_clear_category_show, 
                _select_pre_hero
            )


    _update_remark_box_content()
    _capture_stage2_quote_snapshot()


func init_warehouse_base(_location_code: String, _left_goods: Array, _right_goods: Array, _right_count_limit: int) -> void :
    current_location_code = _location_code
    right_goods_list_interface_node.show_goods_count_info()
    right_goods_list_interface_node.set_goods_count_limit(_right_count_limit)
    init_base(_left_goods, _right_goods, {})
    left_show_save_category_and_need_save()
    right_goods_list_interface_node.update_flag_style(LocationConstants.CITY_LOCATION_TYPE_ENUM.WAREHOUSE)

func set_change_money(_money: int):
    init_change_money = _money
    change_money = init_change_money
    expected_change_money = change_money
    _update_price_change_node()

func cshow() -> void :

    self.show()


func left_show_save_category_and_need_save() -> void :
    left_goods_list_interface_node.update_need_save_category_show(true)
    left_goods_list_interface_node.show_category_save()

func left_show_category(_loaction_type_enum_list: Array) -> void :
    left_goods_list_interface_node.show_category(_loaction_type_enum_list)


func _handle_temp_grocery_price_info():
    var _temp_json = null
    if location_type_enum == LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY:
        _temp_json = {}
        var _city_data = WSLocationData.get_city_data(current_location_code)
        for _goods_code in _city_data.specialty_grocery:
            var _count = LocationUtils.get_goods_count(_city_data.goods_grocery, _goods_code)
            _temp_json[_goods_code] = {
                "real_production_capacity": LocationUtils.get_real_production_capacity(_city_data, _city_data.specialty_grocery.get(_goods_code)), 
                "count": _count
            }


        for _goods_simple_json: Dictionary in _city_data.goods_grocery:
            if not _temp_json.has(_goods_simple_json.item.uid):
                _temp_json[_goods_simple_json.item.uid] = {
                    "real_production_capacity": 0, 
                    "count": _goods_simple_json.count
                }

    GlobalTempData.set_grocery_price_info(_temp_json)

func _update_remark_box_content():
    var _text = ""
    match goods_exchange_type_enum:
        CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:
            var _player_node: MWTeam = WSData.get_player_team_node()
            _text = "当前团队交易等级: {0}\n购买物品价格减少 {1}%\n卖出物品价格提高 {2}%"\
\
+ ""
            _text = StringUtils.replace(
                _text, [
                    _player_node.team_info.skill_trade, 
                    int(SkillUtils.get_skill_trade_effect_ratio(_player_node.team_info.skill_trade) * 100), 
                    int(SkillUtils.get_skill_trade_effect_ratio(_player_node.team_info.skill_trade) * 100)
                ]
            )
        CommonConstants.GOODS_EXCHANGE_TYPE.MY_ITEMS:
            pass
        CommonConstants.GOODS_EXCHANGE_TYPE.TROPHY:
            var _player_node: MWTeam = WSData.get_player_team_node()
            _text = "当前团队掠夺等级: {0}\n战利品掉落率提高 {1}%"
            _text = StringUtils.replace(
                _text, [
                    _player_node.team_info.skill_plunder, 
                    int(SkillUtils.get_skill_plunder_effect_ratio(_player_node.team_info.skill_plunder) * 100)
                ]
            )

    remark_box_node.set_text(_text)

func _adjust_remark_box_position():
    remark_box_node.global_position = \
remark_button_node.global_position - Vector2(remark_box_node.size.x + 4, 0)

func _button_forbid():
    for _child in button_root_node.get_children():
        _child.disable()

func _cancel_button_forbid():
    for _child in button_root_node.get_children():
        _child.cancel_disable()

func _all_area_forbid():
    left_goods_list_interface_node.forbid()
    right_goods_list_interface_node.forbid()
    _button_forbid()

func _all_area_cancel_forbid():
    left_goods_list_interface_node.cancel_forbid()
    right_goods_list_interface_node.cancel_forbid()
    _cancel_button_forbid()


func _maybe_compute_price_and_update_node():
    _refresh_trade2_load_bar()
    if not is_need_compute_price:
        return

    _compute_price()
    _update_price_change_node()

    right_goods_list_interface_node.update_change_money( - change_money)


func _compute_price():
    var _left_change_money = left_goods_list_interface_node.compute_price()
    var _right_change_money = right_goods_list_interface_node.compute_price()
    buy_cost_change_money = _left_change_money
    sell_income_change_money = _right_change_money
    var _mid_change_money = soldier_equipment_interface_node.compute_price()
    change_money = init_change_money + _right_change_money - _left_change_money - _mid_change_money
    expected_change_money = change_money

    if change_money > right_goods_list_interface_node.get_origin_shop_money():
        change_money = right_goods_list_interface_node.get_origin_shop_money()

        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.SHOP_NO_BALANCE)

func _update_price_change_node():
    eg_money_interface_node.update_change_money(change_money)

func _clear():
    left_goods_list_interface_node.clear()
    right_goods_list_interface_node.clear()
    soldier_equipment_interface_node.clear()
    change_money = 0
    init_change_money = 0
    expected_change_money = 0

func _refresh():
    init(right_goods_list_interface_node.json, false, true)

func _save() -> bool:

    # 经营支柱 3a: 这次从货架买进来的货（货 uid -> {"count": 件数, "cost": 实付总额}），只有据点买卖那一支会填
    var _intel_purchase: Dictionary = {}
    # 经营支柱 3a: 交易前的背包件数（货 uid -> 件数），用来算这次卖掉了多少件
    var _bag_before: Dictionary = _get_bag_count_dic()

    match goods_exchange_type_enum:
        CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:
            var _money_before: int = WSData.get_player_money()
            var _success = WSData.update_money(change_money, true)
            if not _success:

                return false

            # 经营支柱 M2: 记一笔行商账（只读钱，不改钱）
            var _trip_buy_cost: int = buy_cost_change_money
            var _trip_sell_income: int = sell_income_change_money
            if expected_change_money > 0 and change_money < expected_change_money:
                # 店铺余额不够，净额被截断：按实际成交的净额等比例缩小卖出收入，利润才和现金对得上
                _trip_sell_income = int(_trip_sell_income * float(change_money) / float(expected_change_money))
            EconomyTripUtils.on_trade_saved(
                current_location_code, _trip_buy_cost, _trip_sell_income, _money_before
            )

            # 经营支柱 3a: 记下这次从货架买进来的货和实付的钱（只读，不改价、不改界面）
            _intel_purchase = _get_shelf_purchase()



            WSLocationData.save_shop_money(current_location_code, location_type_enum, - change_money)
            right_goods_list_interface_node.init_shop_money(WSLocationData.get_shop_money(current_location_code, location_type_enum))







            var _change_excess_goods: = int(expected_change_money * LocationConfig.MONEY_TRAN_RESOURCE_VALUE_RATIO)
            if _change_excess_goods != 0:
                WSLocationData.plus_excess_goods(current_location_code, _change_excess_goods, - _change_excess_goods)
        CommonConstants.GOODS_EXCHANGE_TYPE.MY_ITEMS:
            pass
        CommonConstants.GOODS_EXCHANGE_TYPE.TROPHY:
            WSData.update_money(change_money, true)
        CommonConstants.GOODS_EXCHANGE_TYPE.WAREHOUSE:
            pass




    var _left_goods_json_list = GoodsUtils.organize_goods(left_goods_list_interface_node.json)
    var _right_goods_json_list = GoodsUtils.organize_goods(right_goods_list_interface_node.json)
    right_goods_list_interface_node.json = _right_goods_json_list

    WSData.save_my_goods(_left_goods_json_list)
    # 经营支柱 3a: 卖掉的货离开背包，买入均价只算货架买来的那些件
    _record_intel_leave(_bag_before, _left_goods_json_list, _intel_purchase)

    match goods_exchange_type_enum:
        CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:
            WSLocationData.save_city_goods(current_location_code, location_type_enum, _right_goods_json_list)

            # 经营支柱 3a: 按实付记买入均价
            _record_intel_purchase(_intel_purchase)
        CommonConstants.GOODS_EXCHANGE_TYPE.MY_ITEMS:
            pass
        CommonConstants.GOODS_EXCHANGE_TYPE.TROPHY:
            pass
        CommonConstants.GOODS_EXCHANGE_TYPE.WAREHOUSE:

            EconomyIndustryUtils.record_warehouse_exchange(current_location_code, _right_goods_json_list)
            WSLocationData.save_warehouse_data(current_location_code, _right_goods_json_list)


    # 仓库没有英雄装备栏，保存时不能刷新空的英雄选择。
    if goods_exchange_type_enum != CommonConstants.GOODS_EXCHANGE_TYPE.WAREHOUSE:
        soldier_equipment_interface_node.save()

    change_money = 0
    expected_change_money = 0
    _refresh_trade2_load_bar()
    return true


# 经营支柱 3a: 这次从货架上买进左栏的货（货 uid -> {"count": 件数, "cost": 实付总额}）。
# 和 GoodsListInterface.compute_price() 同一口径：左栏里 origin 是 RIGHT_GOODS 的条目才算买进来的，
# 每一行用 GoodsUtils.compute_price() 算，所以这笔实付加起来就是界面上算出来的买入总额。
func _get_shelf_purchase() -> Dictionary:
    var _result: Dictionary = {}
    for _item_json in GoodsUtils.get_goods_json_list(
            left_goods_list_interface_node.json, GoodsConstants.GOODS_ORIGIN_ENUM.RIGHT_GOODS):
        if not (_item_json is Dictionary):
            continue
        var _item = _item_json.get("item")
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        var _count: int = int(_item_json.get("count", 0))
        if StringUtils.is_empty(_uid) or _count <= 0:
            continue
        var _cost: int = int(round(GoodsUtils.compute_price(
            [_item_json], GoodsConstants.GOODS_ORIGIN_ENUM.RIGHT_GOODS
        )))
        var _row: Dictionary = _result.get(_uid, {"count": 0, "cost": 0})
        _row["count"] = int(_row.get("count", 0)) + _count
        _row["cost"] = int(_row.get("cost", 0)) + _cost
        _result[_uid] = _row

    return _result


# 经营支柱 3a: 背包里每种货多少件（货 uid -> 件数）
func _get_bag_count_dic() -> Dictionary:
    var _result: Dictionary = {}
    for _json in WSData.get_player_goods():
        if not (_json is Dictionary):
            continue
        var _item = _json.get("item")
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        if StringUtils.is_empty(_uid):
            continue
        _result[_uid] = int(_result.get(_uid, 0)) + int(_json.get("count", 0))
    return _result


# 经营支柱 3a: 货离开背包（卖掉）时告诉情报层一声：买来的件数跟着减，均价不变
func _record_intel_leave(_before: Dictionary, _after_list: Array, _shelf_purchase: Dictionary = {}) -> void:
    var _after: Dictionary = {}
    for _json in _after_list:
        if not (_json is Dictionary):
            continue
        var _item = _json.get("item")
        if not (_item is Dictionary):
            continue
        var _uid: String = str(_item.get("uid", ""))
        if StringUtils.is_empty(_uid):
            continue
        _after[_uid] = int(_after.get(_uid, 0)) + int(_json.get("count", 0))
    for _uid: String in _before.keys():
        var _diff: int = int(_before.get(_uid, 0)) - int(_after.get(_uid, 0))
        if _diff > 0:
            EconomyIntelUtils.record_leave(_uid, _diff)

    # 经营支柱 M4: 卖掉的货告诉订单层一声（只在杂货铺交易时通知，仓库和战利品不算）
    if goods_exchange_type_enum == CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:
        EconomyOrderUtils.on_goods_sold(current_location_code, _before, _after, _shelf_purchase)
        # 经营支柱 v3.1 Phase 2: 玩家杂货铺买卖真实回流后台供需与价格压力
        var _sold_map: Dictionary = {}
        var _bought_map: Dictionary = {}
        for _uid_b: String in _shelf_purchase.keys():
            var _brow = _shelf_purchase[_uid_b]
            if _brow is Dictionary:
                var _bcnt: int = maxi(int(_brow.get("count", 0)), 0)
                if _bcnt > 0:
                    _bought_map[_uid_b] = _bcnt
        for _uid_s: String in _before.keys():
            var _sdiff: int = int(_before.get(_uid_s, 0)) - int(_after.get(_uid_s, 0)) + int(_bought_map.get(_uid_s, 0))
            if _sdiff > 0:
                _sold_map[_uid_s] = _sdiff
        EconomyMarketBgUtils.on_player_grocery_trade(current_location_code, _sold_map, _bought_map)


# 经营支柱 3a: 按实付记买入均价。件数用货架条目的件数，不用「买前买后的背包件数差」：
# 同一笔里既买又卖同一种货时，件数差会偏小、均价会记高
func _record_intel_purchase(_purchase: Dictionary) -> void :
    for _uid: String in _purchase.keys():
        var _row: Dictionary = _purchase[_uid]
        EconomyIntelUtils.record_purchase(_uid, int(_row.get("count", 0)), int(_row.get("cost", 0)))

func _close():
    self.hide()
    market_interface_node.hide()
    _clear()
    equipment_detail_interface_node.close()
    soldier_equipment_interface_node.reset_hero_select_interface()
    close_sign.emit()

func _maybe_refresh_commodity_price(_uid):
    if not location_type_enum == LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY:
        return

    left_goods_list_interface_node.refresh_commodity_price(_uid)
    right_goods_list_interface_node.refresh_commodity_price(_uid)

func _equip_weapon_finish_follow(_node):
    equip_replacing = false

    _all_area_cancel_forbid()
    equip_cancel_button_node.hide()
    soldier_equipment_interface_node.cancel_show_allow_exchange_area_weapon()
    _node.call_deferred("cancel")


func _on_left_goods_list_interface_bchoose(_node: GoodsBox):
    select_node = _node
    equipment_detail_interface_node.init(_node.goods_json)





    var _button_group_enum = GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.LEFT_GOODS
    if _node.is_lock:
        _button_group_enum = GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.LEFT_GOODS_LOCK

    equipment_detail_interface_node.init_button(
        _button_group_enum, _node.allow_sell, 
        _node.allow_equip, not _node.is_new
    )
    equipment_detail_interface_node.ishow(
        Vector2(
            left_show_equipment_detail_interface_point_node.global_position.x, 
            _node.get_detail_show_position().y
        )
    )


    right_goods_list_interface_node.unchoose()
    soldier_equipment_interface_node.cancel_choose_equipment()


func _on_right_goods_list_interface_bchoose(_node: GoodsBox):
    select_node = _node

    equipment_detail_interface_node.init(_node.goods_json)





    equipment_detail_interface_node.init_button(
        GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.RIGHT_GOODS, 
        false, _node.allow_equip
    )
    equipment_detail_interface_node.ishow(
        Vector2(
            right_show_equipment_detail_interface_point_node.global_position.x, 
            _node.get_detail_show_position().y
        )
    )


    left_goods_list_interface_node.unchoose()
    soldier_equipment_interface_node.cancel_choose_equipment()


func _on_soldier_equipment_interface_choose_equipment(_node):

    if equip_replacing:

        left_goods_list_interface_node.unchoose()
        right_goods_list_interface_node.unchoose()

        match select_node.is_right:
            false:
                left_goods_list_interface_node.subtract(select_node.get_item_json(), 1)
            true:
                right_goods_list_interface_node.subtract(select_node.get_item_json(), 1)

        var _old_item_json = soldier_equipment_interface_node.update_equip(_node.field, select_node.get_item_json())
        left_goods_list_interface_node.add(_old_item_json, 1)

        if select_node.is_right:
            _maybe_compute_price_and_update_node()







        _equip_weapon_finish_follow(_node)
        return

    select_node = _node


    if GoodsUtils.is_null_json(_node.json):
        equipment_detail_interface_node.ihide()
        return

    equipment_detail_interface_node.init(_node.json, left_price_ratio)






    var _allow_sell: = true
    if ArrayUtils.is_not_empty(sell_etype_list):
        var _etype = WeaponTypeConstants.get_etype(_node.json.uid)
        if not sell_etype_list.has(_etype):
            _allow_sell = false

    equipment_detail_interface_node.init_button(GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.MID_GOODS, _allow_sell)
    equipment_detail_interface_node.ishow(
        Vector2(
            mid_show_equipment_detail_interface_point.global_position.x, 
            _node.get_detail_show_position().y
        )
    )

    left_goods_list_interface_node.unchoose()
    right_goods_list_interface_node.unchoose()


func _on_equipment_detail_interface_to_right(_count: int):
    GlobalLoadPage.load_open()


    var _prep_count = left_goods_list_interface_node.get_goods_count(select_node.get_item_json())
    if _prep_count > _count:
        _prep_count = _count


    if right_goods_list_interface_node.check_is_over_goods_count_limit(_prep_count):
        _prep_count = right_goods_list_interface_node.get_remain_capacity()
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.OVER_GOODS_COUNT_LIMIT)

    if _prep_count > 0:

        var _subtract_info: Dictionary = left_goods_list_interface_node.subtract(select_node.get_item_json(), _prep_count)
        right_goods_list_interface_node.add(select_node.get_item_json(), _subtract_info.subtract_count)
        if _subtract_info.is_sell_out:
            equipment_detail_interface_node.ihide()

    _maybe_refresh_commodity_price(select_node.get_item_json().uid)
    _maybe_compute_price_and_update_node()

    GlobalLoadPage.load_close()


func _on_left_goods_list_interface_exchange_sign(_node):
    GlobalLoadPage.load_open()

    if select_node != null:
        select_node = null

    equipment_detail_interface_node.ihide()
    left_goods_list_interface_node.unchoose()
    right_goods_list_interface_node.unchoose()
    var _count: = 1

    if right_goods_list_interface_node.check_is_over_goods_count_limit(_count):
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.OVER_GOODS_COUNT_LIMIT)
        GlobalLoadPage.load_close()
        return

    left_goods_list_interface_node.subtract(_node.get_item_json(), _count)
    right_goods_list_interface_node.add(_node.item_json, _count)

    _maybe_refresh_commodity_price(_node.item_json.uid)
    _maybe_compute_price_and_update_node()

    GlobalLoadPage.load_close()


func _on_equipment_detail_interface_to_left(_count: int):
    GlobalLoadPage.load_open()



    var _subtract_info: Dictionary = right_goods_list_interface_node.subtract(select_node.get_item_json(), _count)
    left_goods_list_interface_node.add(select_node.get_item_json(), _subtract_info.subtract_count)
    if _subtract_info.is_sell_out:
        equipment_detail_interface_node.ihide()

    _maybe_refresh_commodity_price(select_node.get_item_json().uid)
    _maybe_compute_price_and_update_node()

    GlobalLoadPage.load_close()


func _on_right_goods_list_interface_exchange_sign(_node):
    GlobalLoadPage.load_open()
    if select_node != null:
        select_node = null

    left_goods_list_interface_node.unchoose()
    right_goods_list_interface_node.unchoose()

    right_goods_list_interface_node.subtract(_node.get_item_json(), 1)
    left_goods_list_interface_node.add(_node.get_item_json(), 1)
    equipment_detail_interface_node.ihide()

    _maybe_refresh_commodity_price(_node.get_item_json().uid)
    _maybe_compute_price_and_update_node()

    GlobalLoadPage.load_close()


func _on_equipment_detail_interface_m_to_left():
    if select_node == null:
        return

    GlobalLoadPage.load_open()

    var _item_json = select_node.get_item_json()
    if not _item_json.has("price_ratio"):
        _item_json.price_ratio = left_price_ratio

    soldier_equipment_interface_node.cancel_choose_equipment()
    left_goods_list_interface_node.add(_item_json, 1)
    soldier_equipment_interface_node.update_equip(select_node.field, null)
    equipment_detail_interface_node.ihide()

    GlobalLoadPage.load_close()


func _on_equipment_detail_interface_m_to_right():
    if select_node == null:
        return

    GlobalLoadPage.load_open()

    var _item_json = select_node.get_item_json()

    _item_json.lock = false

    if not _item_json.has("price_ratio"):
        _item_json.price_ratio = left_price_ratio

    soldier_equipment_interface_node.cancel_choose_equipment()
    right_goods_list_interface_node.add(_item_json, 1)
    soldier_equipment_interface_node.update_equip(select_node.field, null)
    equipment_detail_interface_node.ihide()
    _maybe_compute_price_and_update_node()

    GlobalLoadPage.load_close()



func _on_equipment_detail_interface_equip(_group_enum):
    if select_node == null:
        return

    GlobalLoadPage.load_open()

    equipment_detail_interface_node.ihide()


    var _field = WeaponTypeConstants.get_field(select_node.get_item_json().uid)
    if _field == "weapon":
        _all_area_forbid()
        equip_cancel_button_node.show()


        soldier_equipment_interface_node.show_allow_exchange_area_weapon()
        equip_replacing = true
    else:
        left_goods_list_interface_node.unchoose()
        right_goods_list_interface_node.unchoose()

        var _old_item_json = soldier_equipment_interface_node.update_equip(_field, select_node.get_item_json())

        var _need_compute_price = false

        match _group_enum:
            GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.LEFT_GOODS, \
GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.LEFT_GOODS_LOCK:
                left_goods_list_interface_node.subtract(select_node.get_item_json(), 1)
            GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.RIGHT_GOODS:
                right_goods_list_interface_node.subtract(select_node.get_item_json(), 1)
                _need_compute_price = true

        left_goods_list_interface_node.add(_old_item_json, 1)
        if _need_compute_price:
            _maybe_compute_price_and_update_node()

    GlobalLoadPage.load_close()


func _on_close_button_custom_pressed() -> void :



















    if _check_has_unsave_transaction():
        confirm_box_node.open()
        return


    _save()
    _close()


func _on_equipment_detail_interface_lock():
    if CommonUtils.is_null(select_node):
        return

    select_node.lock()
    
    # 同步锁定状态到原始数据，确保赠送领主物品等系统能正确识别锁定物品
    var _item_uid = select_node.get_item_json().uid
    var _goods_list = WSData.get_player_goods()
    for _goods_simple_json in _goods_list:
        if _goods_simple_json.item.uid == _item_uid:
            _goods_simple_json.item.lock = true
            break
    
    equipment_detail_interface_node.init_button(
        GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.LEFT_GOODS_LOCK, 
        false, select_node.allow_equip
    )


func _on_equipment_detail_interface_unlock():
    if CommonUtils.is_null(select_node):
        return
    
    select_node.unlock()
    
    # 同步解锁状态到原始数据
    var _item_uid = select_node.get_item_json().uid
    var _goods_list = WSData.get_player_goods()
    for _goods_simple_json in _goods_list:
        if _goods_simple_json.item.uid == _item_uid:
            _goods_simple_json.item.lock = false
            break
    
    equipment_detail_interface_node.init_button(
        GoodsConstants.EQUIPMENT_DETAIL_INTERFACE_BUTTON_GROUP_ENUM.LEFT_GOODS, 
        select_node.allow_sell, select_node.allow_equip, not select_node.is_new
    )


func _on_sell_all_button_custom_pressed() -> void :
    GlobalLoadPage.load_open()


    var _left_json: = left_goods_list_interface_node.get_visible_goods_json().duplicate(true)
    for _left_json_item in _left_json:
        if not CommonUtils.get_value(_left_json_item.item, "lock", false):

            if ArrayUtils.is_not_empty(sell_etype_list):
                var _etype = WeaponTypeConstants.get_etype(_left_json_item.item.uid)
                if not sell_etype_list.has(_etype):
                    continue


            var _count: int = _left_json_item.count
            var _real_count: int = _count
            if right_goods_list_interface_node.check_is_over_goods_count_limit(_count):
                _real_count = right_goods_list_interface_node.get_remain_capacity()

            if _real_count > 0:
                left_goods_list_interface_node.subtract(_left_json_item.item, _real_count)
                right_goods_list_interface_node.add(_left_json_item.item, _real_count)

            if _real_count < _count:
                GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.OVER_GOODS_COUNT_LIMIT)
                break

    equipment_detail_interface_node.ihide()

    _maybe_refresh_commodity_price(null)
    _maybe_compute_price_and_update_node()

    GlobalLoadPage.load_close()


func _on_restore_button_custom_pressed() -> void :
    GlobalLoadPage.load_open()
    equipment_detail_interface_node.ihide()
    soldier_equipment_interface_node.cancel_choose_equipment()

    _handle_temp_grocery_price_info()

    left_goods_list_interface_node.restore()
    right_goods_list_interface_node.restore()
    if goods_exchange_type_enum != CommonConstants.GOODS_EXCHANGE_TYPE.WAREHOUSE:
        soldier_equipment_interface_node.restore()

    _maybe_compute_price_and_update_node()

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.REVOCATION_SUCCESS)
    GlobalLoadPage.load_close()


func _on_save_button_custom_pressed() -> void :
    GlobalLoadPage.load_open()
    equipment_detail_interface_node.ihide()
    soldier_equipment_interface_node.cancel_choose_equipment()

    match goods_exchange_type_enum:
        CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:

            if _review_trade(_confirm_save_maybe_close):
                GlobalLoadPage.load_close()
                return
        CommonConstants.GOODS_EXCHANGE_TYPE.TROPHY:

            if not right_goods_list_interface_node.is_empty():
                remain_loot_confirm_box_node.open()
                GlobalLoadPage.load_close()
                return

    _confirm_save_maybe_close()

    GlobalLoadPage.load_close()

func _confirm_save_maybe_close() -> void :
    var _success: = _save()
    if not _success:
        return

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.SAVE_SUCCESS)
    match goods_exchange_type_enum:
        CommonConstants.GOODS_EXCHANGE_TYPE.WAREHOUSE:
            self._close()
            return
        CommonConstants.GOODS_EXCHANGE_TYPE.TROPHY:
            self._close()
            return


    _refresh()


func _check_has_unsave_transaction() -> bool:

    var _has_change_goods = left_goods_list_interface_node.is_has_change_goods()
    if _has_change_goods:
        return true


    _has_change_goods = right_goods_list_interface_node.is_has_change_goods()
    if _has_change_goods:
        return true


    _has_change_goods = soldier_equipment_interface_node.is_has_change_goods()
    if _has_change_goods:
        return true

    return false

func _hide_soldier_prop_with_background_interface_node() -> void :
    soldier_prop_with_background_interface_node.chide()
    button_root_node.show()

func _show_soldier_prop_with_background_interface_node() -> void :
    soldier_prop_with_background_interface_node.show()
    _refresh_soldier_prop_with_background_interface_node(false)
    button_root_node.hide()

func _refresh_soldier_prop_with_background_interface_node(_need_show_stat_diff: bool) -> void :
    if soldier_prop_with_background_interface_node.visible:
        soldier_prop_with_background_interface_node.init(
            soldier_equipment_interface_node.get_soldier_prop(), 
            _need_show_stat_diff
        )


func _on_soldier_equipment_interface_change_hero():
    equipment_detail_interface_node.ihide()
    soldier_equipment_interface_node.cancel_choose_equipment()
    _refresh_soldier_prop_with_background_interface_node(false)

func _on_confirm_box_cancel():
    _close()

func _on_confirm_box_confirm():
    if not _review_trade(_on_confirm_box_confirm_save):
        _on_confirm_box_confirm_save()


func _on_confirm_box_confirm_save() -> void:
    var _success: = _save()
    if not _success:
        return

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.SAVE_SUCCESS)
    _close()


func _on_buy_all_button_custom_pressed() -> void :
    GlobalLoadPage.load_open()
    var _right_json = right_goods_list_interface_node.json.duplicate(true)
    for _right_json_item in _right_json:
        if not CommonUtils.get_value(_right_json_item.item, "lock", false):
            right_goods_list_interface_node.subtract(_right_json_item.item, _right_json_item.count)
            left_goods_list_interface_node.add(_right_json_item.item, _right_json_item.count)

    _maybe_refresh_commodity_price(null)
    _maybe_compute_price_and_update_node()

    equipment_detail_interface_node.ihide()

    GlobalLoadPage.load_close()


func _on_remark_button_custom_pressed() -> void :
    _adjust_remark_box_position()
    remark_box_node.visible = not remark_box_node.visible

func _on_right_goods_list_interface_commodity_price_need_refresh(_uid):
    left_goods_list_interface_node.refresh_commodity_price(_uid)
    right_goods_list_interface_node.refresh_commodity_price(_uid)


func _on_equip_cancel_button_pressed() -> void :






    _equip_weapon_finish_follow(select_node)

func _on_left_goods_list_interface_change_goods_category_show_sign() -> void :
    equipment_detail_interface_node.ihide()
    soldier_equipment_interface_node.cancel_choose_equipment()


# 保存、退店和切换分类都在写入前复核。报价和余额不足合并为一次明确确认。
func _review_trade(resume: Callable) -> bool:
    if goods_exchange_type_enum != CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:
        return false
    var message := ""
    if location_type_enum == LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY and has_stage2_quote_changed():
        _capture_stage2_quote_snapshot()
        _maybe_refresh_commodity_price(null)
        _maybe_compute_price_and_update_node()
        message = "市集报价已更新，成交后钱包变动 %+d 德里。" % change_money
    if change_money < expected_change_money:
        message += "店铺余额不足，应付 %d 德里，只能支付 %d 德里。" % [expected_change_money, change_money]
    if message.is_empty():
        return false
    _pending_trade = resume
    store_funds_insufficient_confirm_box_node.update_content(message)
    store_funds_insufficient_confirm_box_node.open()
    return true


func _cancel_pending_trade() -> void:
    _pending_trade = Callable()


func _on_store_funds_insufficient_confirm_box_confirm() -> void :
    var resume := _pending_trade
    _pending_trade = Callable()
    if not resume.is_valid():
        return
    # ConfirmBox 在发出信号后才隐藏，二次变价需等它关闭再弹出。
    if has_stage2_quote_changed():
        _review_trade.call_deferred(resume)
        return
    resume.call()

func _on_remain_loot_confirm_box_confirm() -> void :
    _confirm_save_maybe_close()

var next_location_type_enum: String = ""

func _on_goods_category_button_list_for_shop_change_category_sign(_location_type_enum: String) -> void :

    var _has_unsave_transaction = _check_has_unsave_transaction()
    if _has_unsave_transaction:
        change_category_confirm_box_node.open()
        next_location_type_enum = _location_type_enum
        return


    init_location_shop(current_location_code, _location_type_enum)

func _on_change_category_confirm_box_cancel() -> void :
    pass

func _on_change_category_confirm_box_confirm() -> void :
    if not _review_trade(_on_change_category_confirm_box_confirm_save):
        _on_change_category_confirm_box_confirm_save()


func _on_change_category_confirm_box_confirm_save() -> void:
    var _success: = _save()
    if not _success:
        return

    init_location_shop(current_location_code, next_location_type_enum)


func _on_show_soldeir_prop_button_custom_pressed() -> void :
    if soldier_prop_with_background_interface_node.visible:
        _hide_soldier_prop_with_background_interface_node()
    else:
        _show_soldier_prop_with_background_interface_node()

func _on_soldier_prop_with_background_interface_hide_sign() -> void :
    button_root_node.show()

func _on_soldier_equipment_interface_change_equipment_sign() -> void :

    _refresh_soldier_prop_with_background_interface_node(true)


# 经营支柱 M2: 打开行情面板
func _on_market_button_custom_pressed() -> void :
    market_interface_node.open(current_location_code)


func _on_market_interface_close_sign() -> void :
    pass


# 经营支柱 M2: 临时价格修正变了，货架和背包里的价格都要重算
func _on_market_interface_price_modifier_changed() -> void :
    _maybe_refresh_commodity_price(null)
    _maybe_compute_price_and_update_node()
    _capture_stage2_quote_snapshot()


# 经营支柱 第九轮: 货铺的入口、开关和互斥整页都搬到了据点界面
# （地点卡「货铺」→ EconomyShopInterface，见 LocationEnterInterface）。
# 杂货铺界面不再带货铺按钮、货铺面板和互斥整页的四个函数。


func _quote_multiplier(uid: String) -> float:
    return EconomyMarketBgUtils.get_price_bridge_ratio(current_location_code, uid) * EconomyPriceUtils.get_temp_price_modifier_ratio(current_location_code, uid)


func _capture_stage2_quote_snapshot() -> void:
    _stage2_quote_snapshot.clear()
    if goods_exchange_type_enum != CommonConstants.GOODS_EXCHANGE_TYPE.LOCATION:
        return
    if location_type_enum != LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY or current_location_code.is_empty():
        return
    for uid: String in EconomyMarketBgConstants.CORE_GOODS:
        _stage2_quote_snapshot[uid] = _quote_multiplier(uid)
    if GlobalTempData.grocery_price_info is Dictionary:
        for uid: String in GlobalTempData.grocery_price_info:
            _stage2_quote_snapshot[uid] = _quote_multiplier(uid)


func has_stage2_quote_changed() -> bool:
    for uid: String in _stage2_quote_snapshot:
        if not is_equal_approx(_quote_multiplier(uid), _stage2_quote_snapshot[uid]):
            return true
    return false
