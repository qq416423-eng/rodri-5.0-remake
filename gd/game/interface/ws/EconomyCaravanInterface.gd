# 经营支柱 M4 行商 2.0：商队整备与信誉界面（从有马市的城市据点「车队」按钮打开）
#
# 一屏三块，字少、图标清晰、12~13 岁玩家一眼看懂：
#   1. 当前车队档位（像素图标 + 载重/护卫力 + 一键升级 + M6 队伍每周期军饷盈亏线）
#   2. 手头货物性格（重货 / 轻货 / 易腐 / 稀罕严查 4 枚像素徽章 + 实时重量与载重条）
#   3. 城市商誉列表（本城置顶，显示陌生人 / 熟客 / 贵宾徽章、进度与返点特权）
#
# 视觉全部遵循：方法 1 复用 EconomyUiKit 原生皮框/石板/按钮 + 方法 3 真像素手绘图标（过 AI 感质检）。
class_name EconomyCaravanInterface
extends Control

signal close_sign()

var location_code: String = ""

var _panel: PanelContainer = null
var _title_label: Label = null
var _close_btn: Button = null
var _caravan_icon: TextureRect = null
var _caravan_name_label: Label = null
var _caravan_stats_label: Label = null
var _caravan_desc_label: Label = null
var _upgrade_btn: Button = null
var _upgrade_hint_label: Label = null
var _squad_cost_label: Label = null
var _trait_row_box: HBoxContainer = null
var _weight_label: Label = null
var _rep_list_box: VBoxContainer = null
var _toast_label: Label = null


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()
    hide()


func _build_ui() -> void:
    # 半透明暗底遮罩（点空白也可关闭）
    var _dim: ColorRect = ColorRect.new()
    _dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dim.color = Color(0.05, 0.04, 0.03, 0.62)
    add_child(_dim)

    var _center: CenterContainer = CenterContainer.new()
    _center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_center)

    _panel = PanelContainer.new()
    _panel.custom_minimum_size = Vector2(760, 540)
    _panel.add_theme_stylebox_override("panel", EconomyUiKit.frame_style())
    _center.add_child(_panel)

    var _root_vb: VBoxContainer = VBoxContainer.new()
    _root_vb.add_theme_constant_override("separation", 10)
    _panel.add_child(_root_vb)

    # 顶栏：标题 + 关闭
    var _header: HBoxContainer = HBoxContainer.new()
    _root_vb.add_child(_header)
    _title_label = Label.new()
    _title_label.text = EconomyTrade2Constants.TITLE_CARAVAN_PANEL
    _title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _title_label.add_theme_font_size_override("font_size", 24)
    _title_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _header.add_child(_title_label)

    _close_btn = Button.new()
    _close_btn.text = EconomyTrade2Constants.BTN_CLOSE
    _close_btn.custom_minimum_size = Vector2(88, 38)
    EconomyUiKit.apply_button_style(_close_btn)
    _close_btn.pressed.connect(close_panel)
    _header.add_child(_close_btn)

    # 区块 1：当前车队 + 升级按钮 + M6 队伍盈亏线
    var _caravan_card: PanelContainer = PanelContainer.new()
    _caravan_card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(12.0))
    _root_vb.add_child(_caravan_card)

    var _caravan_hb: HBoxContainer = HBoxContainer.new()
    _caravan_hb.add_theme_constant_override("separation", 14)
    _caravan_card.add_child(_caravan_hb)

    _caravan_icon = EconomyUiKit.make_icon(null, Vector2(64, 64))
    _caravan_hb.add_child(_caravan_icon)

    var _info_vb: VBoxContainer = VBoxContainer.new()
    _info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _info_vb.add_theme_constant_override("separation", 4)
    _caravan_hb.add_child(_info_vb)

    _caravan_name_label = Label.new()
    _caravan_name_label.add_theme_font_size_override("font_size", 20)
    _caravan_name_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _info_vb.add_child(_caravan_name_label)

    _caravan_stats_label = Label.new()
    _caravan_stats_label.add_theme_font_size_override("font_size", 15)
    _caravan_stats_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _info_vb.add_child(_caravan_stats_label)

    _caravan_desc_label = Label.new()
    _caravan_desc_label.add_theme_font_size_override("font_size", 13)
    _caravan_desc_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
    _info_vb.add_child(_caravan_desc_label)

    var _up_vb: VBoxContainer = VBoxContainer.new()
    _up_vb.alignment = BoxContainer.ALIGNMENT_CENTER
    _up_vb.add_theme_constant_override("separation", 4)
    _caravan_hb.add_child(_up_vb)

    _upgrade_btn = Button.new()
    _upgrade_btn.custom_minimum_size = Vector2(180, 44)
    EconomyUiKit.apply_button_style(_upgrade_btn)
    _upgrade_btn.pressed.connect(_on_upgrade_pressed)
    _up_vb.add_child(_upgrade_btn)

    _upgrade_hint_label = Label.new()
    _upgrade_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _upgrade_hint_label.add_theme_font_size_override("font_size", 12)
    _upgrade_hint_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
    _up_vb.add_child(_upgrade_hint_label)

    # M6 军饷盈亏线小条
    _squad_cost_label = Label.new()
    _squad_cost_label.add_theme_font_size_override("font_size", 13)
    _squad_cost_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
    _root_vb.add_child(_squad_cost_label)

    # 区块 2：手头货物性格
    var _trait_card: PanelContainer = PanelContainer.new()
    _trait_card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(10.0))
    _root_vb.add_child(_trait_card)

    var _trait_vb: VBoxContainer = VBoxContainer.new()
    _trait_vb.add_theme_constant_override("separation", 6)
    _trait_card.add_child(_trait_vb)

    var _trait_hdr: HBoxContainer = HBoxContainer.new()
    _trait_vb.add_child(_trait_hdr)

    var _trait_title: Label = Label.new()
    _trait_title.text = "手头货物性格（决定路上易遇哪类事件）"
    _trait_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _trait_title.add_theme_font_size_override("font_size", 15)
    _trait_title.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _trait_hdr.add_child(_trait_title)

    _weight_label = Label.new()
    _weight_label.add_theme_font_size_override("font_size", 14)
    _weight_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
    _trait_hdr.add_child(_weight_label)

    _trait_row_box = HBoxContainer.new()
    _trait_row_box.add_theme_constant_override("separation", 10)
    _trait_vb.add_child(_trait_row_box)

    # 区块 3：城市商誉列表
    var _rep_title: Label = Label.new()
    _rep_title.text = "各城商人信誉（陌生人 → 熟客返 5% → 贵宾返 10% + 情报免费）"
    _rep_title.add_theme_font_size_override("font_size", 15)
    _rep_title.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT)
    _root_vb.add_child(_rep_title)

    var _scroll: ScrollContainer = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.custom_minimum_size = Vector2(0, 150)
    _root_vb.add_child(_scroll)

    _rep_list_box = VBoxContainer.new()
    _rep_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _rep_list_box.add_theme_constant_override("separation", 6)
    _scroll.add_child(_rep_list_box)

    _toast_label = Label.new()
    _toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _toast_label.add_theme_font_size_override("font_size", 14)
    _toast_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
    _toast_label.text = ""
    _root_vb.add_child(_toast_label)


func open(_location_code: String) -> void:
    location_code = _location_code
    _toast_label.text = ""
    refresh()
    show()


func close_panel() -> void:
    hide()
    close_sign.emit()


func refresh() -> void:
    var _lv: int = EconomyTrade2Utils.get_caravan_level()
    var _tier: Dictionary = EconomyTrade2Utils.get_caravan_tier_info(_lv)
    var _icon_path: String = str(_tier.get("icon", ""))
    if ResourceLoader.exists(_icon_path):
        _caravan_icon.texture = load(_icon_path) as Texture2D

    _caravan_name_label.text = "Lv.%d  %s" % [_lv, str(_tier.get("name", ""))]
    _caravan_stats_label.text = "额外载重 +%d   |   护卫威慑 %d   |   现金 %d 德里" % [
        int(_tier.get("extra_capacity", 0)),
        int(_tier.get("escort_power", 0)),
        WSData.get_player_money(),
    ]
    _caravan_desc_label.text = str(_tier.get("desc", ""))

    var _check: Dictionary = EconomyTrade2Utils.can_upgrade_caravan(location_code)
    if _lv >= EconomyTrade2Constants.CARAVAN_MAX_LEVEL:
        _upgrade_btn.text = EconomyTrade2Constants.BTN_MAX_LEVEL
        _upgrade_btn.disabled = true
        _upgrade_hint_label.text = "已达最高档护卫大车队"
    else:
        var _next_tier: Dictionary = EconomyTrade2Utils.get_caravan_tier_info(_lv + 1)
        var _cost: int = int(_check.get("cost", 0))
        _upgrade_btn.text = "升至 %s（%d）" % [str(_next_tier.get("short_name", "")), _cost]
        _upgrade_btn.disabled = not bool(_check.get("ok", false))
        _upgrade_hint_label.text = str(_next_tier.get("desc", "")) if bool(_check.get("ok", false)) else str(_check.get("reason", ""))

    # M6 队伍单兵成本提示
    var _squad: Dictionary = EconomyTrade2Utils.get_team_unit_cost_summary()
    if int(_squad.get("soldier_count", 0)) > 0:
        _squad_cost_label.text = "队伍养兵账：共 %d 名士兵 · 每周期军饷 %d 德里（均摊 %d/兵）· 每天至少净赚 %d 德里才不亏" % [
            int(_squad["soldier_count"]),
            int(_squad["cycle_wage"]),
            int(_squad["avg_per_soldier"]),
            int(_squad["daily_breakeven"]),
        ]
    else:
        _squad_cost_label.text = "队伍养兵账：当前轻装独行（0 士兵，无军饷压力）"

    # 货物性格 4 格
    CommonUtils.clear_node(_trait_row_box)
    var _bag: Dictionary = EconomyTrade2Utils.get_bag_trait_summary()
    var _counts: Dictionary = _bag.get("counts", {})
    _weight_label.text = "背包总重 %d · 车队载重 +%d" % [
        int(_bag.get("total_weight", 0)),
        EconomyTrade2Utils.get_extra_carrying_capacity(),
    ]
    for _tk: String in EconomyTrade2Constants.TRAIT_ORDER:
        var _meta: Dictionary = EconomyTrade2Utils.get_trait_meta(_tk)
        var _cnt: int = int(_counts.get(_tk, 0))
        var _pill: PanelContainer = PanelContainer.new()
        _pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _pill.add_theme_stylebox_override("panel", EconomyUiKit.dark_frame_style())
        var _hb: HBoxContainer = HBoxContainer.new()
        _hb.add_theme_constant_override("separation", 6)
        _pill.add_child(_hb)
        var _ic: String = str(_meta.get("icon", ""))
        var _tex: Texture2D = load(_ic) as Texture2D if ResourceLoader.exists(_ic) else null
        _hb.add_child(EconomyUiKit.make_icon(_tex, Vector2(28, 28)))
        var _vb: VBoxContainer = VBoxContainer.new()
        _vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _hb.add_child(_vb)
        var _l1: Label = Label.new()
        _l1.text = "%s ×%d" % [str(_meta.get("name", "")), _cnt]
        _l1.add_theme_font_size_override("font_size", 14)
        _l1.add_theme_color_override("font_color", EconomyUiKit.COLOR_ACCENT if _cnt > 0 else EconomyUiKit.COLOR_DIM)
        _vb.add_child(_l1)
        var _l2: Label = Label.new()
        _l2.text = str(_meta.get("short", ""))
        _l2.add_theme_font_size_override("font_size", 11)
        _l2.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
        _vb.add_child(_l2)
        _trait_row_box.add_child(_pill)

    # 各城商誉行
    CommonUtils.clear_node(_rep_list_box)
    var _rows: Array = EconomyTrade2Utils.get_all_city_rep_rows(location_code)
    if _rows.is_empty():
        var _empty: Label = Label.new()
        _empty.text = "在各城买卖货物、完成订单或路上助人，即可累积商誉升为熟客、贵宾。"
        _empty.add_theme_color_override("font_color", EconomyUiKit.COLOR_DIM)
        _rep_list_box.add_child(_empty)
    else:
        for _row: Dictionary in _rows:
            var _card: PanelContainer = PanelContainer.new()
            _card.add_theme_stylebox_override("panel", EconomyUiKit.slate_style(8.0))
            var _rhb: HBoxContainer = HBoxContainer.new()
            _rhb.add_theme_constant_override("separation", 10)
            _card.add_child(_rhb)
            var _ric: String = str(_row.get("icon", ""))
            var _rtex: Texture2D = load(_ric) as Texture2D if ResourceLoader.exists(_ric) else null
            _rhb.add_child(EconomyUiKit.make_icon(_rtex, Vector2(28, 28)))
            var _name_l: Label = Label.new()
            var _prefix: String = "【本城】" if bool(_row.get("is_current", false)) else ""
            _name_l.text = "%s%s  [%s %d/100]" % [
                _prefix,
                str(_row.get("location_name", "")),
                str(_row.get("tier_name", "")),
                int(_row.get("score", 0)),
            ]
            _name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            _name_l.add_theme_font_size_override("font_size", 14)
            _name_l.add_theme_color_override("font_color", EconomyUiKit.COLOR_TEXT)
            _rhb.add_child(_name_l)
            var _ben_l: Label = Label.new()
            _ben_l.text = str(_row.get("benefit", ""))
            _ben_l.add_theme_font_size_override("font_size", 12)
            _ben_l.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD if int(_row.get("tier", 0)) > 0 else EconomyUiKit.COLOR_DIM)
            _rhb.add_child(_ben_l)
            _rep_list_box.add_child(_card)


func _on_upgrade_pressed() -> void:
    var _res: Dictionary = EconomyTrade2Utils.upgrade_caravan(location_code)
    if bool(_res.get("ok", false)):
        _toast_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_GOOD)
        _toast_label.text = "升级成功！现在是 Lv.%d %s（花 %d 德里，大地图可见车队外观变化）" % [
            int(_res.get("new_level", 0)),
            str(_res.get("name", "")),
            int(_res.get("cost", 0)),
        ]
    else:
        _toast_label.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
        _toast_label.text = str(_res.get("reason", "无法升级"))
    refresh()
