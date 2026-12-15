# 经营支柱 M3 前置: 追踪面板
#
# 大地图底部中间常驻（原版这块是空的；右上角会压住地图）。没有目标时整块不显示。
# 最多显示 3 条进行中的目标，每条一行「做什么、还剩几天」，点一下展开详情。
# 数据全部来自 util/EconomyTrackUtils.gd，这里只负责显示。
#
# 刷新方式：每帧比对一次「列表版本号」和「今天的世界天数」，变了才重建行。
# 不新建 Timer，天数只用 WSData.system_counter。
class_name EconomyTrackPanel extends Control


@onready var panel_node: PanelContainer = $Panel
@onready var margin_node: MarginContainer = $Panel / Margin
@onready var header_button_node: Button = $Panel / Margin / VBox / Header / HeaderButton
@onready var title_node: Label = $Panel / Margin / VBox / Header / HeaderBox / Title
@onready var due_label_node: Label = $Panel / Margin / VBox / Header / HeaderBox / DueLabel
@onready var new_tag_node: Label = $Panel / Margin / VBox / Header / HeaderBox / NewTag
@onready var arrow_node: TextureRect = $Panel / Margin / VBox / Header / HeaderBox / Arrow
@onready var empty_node: Label = $Panel / Margin / VBox / Empty
@onready var rows_root_node: VBoxContainer = $Panel / Margin / VBox / RowsRoot
@onready var hire_row_node: Label = $Panel / Margin / VBox / HireRow
@onready var consign_row_node: Label = $Panel / Margin / VBox / ConsignRow
@onready var debug_root_node: HBoxContainer = $Panel / Margin / VBox / DebugRoot
const HIRE_UTILS_PATH: String = "res://gd/util/EconomyHireUtils.gd"
const CONSIGN_UTILS_PATH: String = "res://gd/util/EconomyConsignUtils.gd"
const DISPATCH_UTILS_PATH: String = "res://gd/util/EconomyDispatchUtils.gd"
# 货铺那一行（第十四轮）的文案来自 EconomyShopUtils.get_track_lines()，平时返回空数组
const SHOP_UTILS_PATH: String = "res://gd/util/EconomyShopUtils.gd"

# 折叠状态存在 EconomyUtils.get_economy_data() 里，随存档走。
# 老存档没有这个键，读成「展开」——第一次进游戏是展开的。
const KEY_COLLAPSED: String = "track_collapsed"
# 收起后的窄条：宽 472、高 48，底边不动（面板向上收）
const COLLAPSED_MIN_SIZE: Vector2 = Vector2(472, 48)
# 最近一条期限在这个天数以内时，窄条上期限那一截标红
const DUE_WARN_DAYS: int = 3
# 收起时箭头朝上（点它往上展开），展开时朝下（点它往下收）
const ARROW_COLLAPSED: Texture2D = preload("res://resource/bs/ui/scene/morale/morale_up.png")
const ARROW_EXPANDED: Texture2D = preload("res://resource/bs/ui/scene/morale/morale_down.png")
# 判「内容变了」时把「期限 N 天」的倒数抹掉，不然每过一天都会算成变了
const COUNTDOWN_PATTERN: String = "期限(剩)?\\s*\\d+\\s*天|今天到期"
const COUNTDOWN_MASK: String = "期限"
var _revision: int = -1
var _day: int = -1
var _expanded_id: String = ""
# 派遣那一行是 _ready() 里复制雇佣兵行出来的，tscn 里没有这个节点，所以不能用 @onready
var _dispatch_row_node: Label = null
# 货铺那一行（第十四轮）：_ready() 里复制雇佣兵行出来的，插在派遣行后面，tscn 里没有
var _shop_row_node: Label = null
# 收起状态：true=窄条，false=完整面板
var _collapsed: bool = false
# 收起那一刻的内容指纹；之后内容变了就在窄条上贴「新」
var _collapsed_signature: String = ""
var _signature_ready: bool = false
# 窄条上期限那一截现在是不是红着
var _due_warn: bool = false
var _countdown_regex: RegEx = null
# 面板高度回收是不是已经排过一次（同一帧里 refresh 多次只排一次）
var _fit_pending: bool = false

func _ready() -> void :
    CommonUtils.set_text(empty_node, EconomyTrackTextConstants.EMPTY)
    CommonUtils.set_text(new_tag_node, EconomyTrackTextConstants.NEW_TAG)
    new_tag_node.add_theme_color_override("font_color", EconomyUiKit.COLOR_BAD)
    _countdown_regex = RegEx.new()
    _countdown_regex.compile(COUNTDOWN_PATTERN)
    panel_node.add_theme_stylebox_override("panel", EconomyUiKit.dark_frame_style())
    _setup_header()
    _setup_dispatch_row()
    _setup_shop_row()
    _setup_debug_buttons()
    # 读档：上次收起的话这次还是收起，老存档没有这个键按展开
    _collapsed = bool(EconomyUtils.get_economy_data().get(KEY_COLLAPSED, false))
    refresh()


# 派遣那一行（M7 第 3 步）：复制雇佣兵行那个 Label，插在寄售行后面。
# 不改 tscn，字体 / 内边距 / 底色和上面几行完全一样，不另做底板、也不盖原版元素。
# 面板显示条件由 refresh() 统一算，这里只管把节点建出来
func _setup_dispatch_row() -> void :
    if _dispatch_row_node != null and is_instance_valid(_dispatch_row_node):
        return
    var _row: Label = hire_row_node.duplicate() as Label
    if _row == null:
        return
    _dispatch_row_node = _row
    _dispatch_row_node.name = "DispatchRow"
    _dispatch_row_node.text = ""
    _dispatch_row_node.visible = false
    consign_row_node.add_sibling(_dispatch_row_node, true)


# 货铺那一行（第十四轮）：复制雇佣兵行那个 Label，插在派遣行后面（没有派遣行就接在寄售行后面）。
# 不改 tscn，字体 / 内边距 / 底色和上面几行完全一样，不另做底板、也不盖原版元素。
# 面板显示条件由 refresh() 统一算，这里只管把节点建出来
func _setup_shop_row() -> void :
    if _shop_row_node != null and is_instance_valid(_shop_row_node):
        return
    var _row: Label = hire_row_node.duplicate() as Label
    if _row == null:
        return
    _shop_row_node = _row
    _shop_row_node.name = "ShopRow"
    _shop_row_node.text = ""
    _shop_row_node.visible = false
    if _dispatch_row_node != null and is_instance_valid(_dispatch_row_node):
        _dispatch_row_node.add_sibling(_shop_row_node, true)
    else:
        consign_row_node.add_sibling(_shop_row_node, true)


func _process(_delta: float) -> void :
    _update_cover_visibility()
    var _revision_now: int = EconomyTrackUtils.get_revision()
    var _day_now: int = int(WSData.get_system_counter())
    if _revision_now == _revision and _day_now == _day:
        return
    refresh()


# 据点界面和队伍信息界面（含账本）盖在追踪面板上面，但它们右边留了空，
# 面板会从缝里露出一截；这两个界面开着的时候把面板收起来
func _update_cover_visibility() -> void :
    var _covered: bool = false
    var _mworld = GlobalNode.mworld_scene
    if _mworld != null and is_instance_valid(_mworld):
        var _enter = _mworld.get("location_enter_interface_node")
        if _enter != null and is_instance_valid(_enter) and _enter.visible:
            _covered = true
        var _rel_info_root = _mworld.get("player_rel_info_interface_root_node")
        if _rel_info_root != null and is_instance_valid(_rel_info_root) and _rel_info_root.get_child_count() > 0:
            _covered = true
    var _should_show: bool = not _covered and panel_node.visible
    if visible != _should_show:
        visible = _should_show


# ------------------------------------------------------------------ 刷新

func refresh() -> void :
    _revision = EconomyTrackUtils.get_revision()
    _day = int(WSData.get_system_counter())

    for _child in rows_root_node.get_children():
        rows_root_node.remove_child(_child)
        _child.queue_free()

    var _targets: Array = EconomyTrackUtils.get_visible_targets()
    var _hire_text: String = get_hire_row_text()
    var _consign_text: String = get_consign_row_text()
    var _dispatch_text: String = get_dispatch_row_text()
    var _shop_text: String = get_shop_row_text()
    # 没有目标、也没有雇佣兵合同 / 寄售 / 差事 / 货铺要报时整块面板不显示，不占地图
    panel_node.visible = not _targets.is_empty() or _hire_text != "" or _consign_text != "" \
            or _dispatch_text != "" or _shop_text != ""
    empty_node.visible = false
    var _expanded_index: int = -1
    for _index in range(_targets.size()):
        var _target: Dictionary = _targets[_index]
        _add_row(_target)
        if str(_target.get(EconomyTrackConstants.FIELD_ID, "")) == _expanded_id:
            _expanded_index = _index
    # 详情等所有行建完再加：要拿行区的宽度（原因见 _add_detail_row）
    if _expanded_index >= 0:
        _add_detail_row(_targets[_expanded_index], _expanded_index)

    # 雇佣兵那一行（批次2b）：文案由 EconomyHireUtils 提供，那一批还没合进来时整行不显示
    hire_row_node.text = _hire_text
    # 商队寄售那一行（批次3b）：货离手之后，孩子在这里看到还剩几天到
    consign_row_node.text = _consign_text
    # 派遣那一行（M7）：全图同时只 1 件差事，所以最多一行；派遣模块还没合进来时整行不显示
    if _dispatch_row_node != null and is_instance_valid(_dispatch_row_node):
        _dispatch_row_node.text = _dispatch_text
    # 货铺那一行（第十四轮）：只有掌柜停工 / 生意攒满 3 天时有一句，平时整行不显示
    if _shop_row_node != null and is_instance_valid(_shop_row_node):
        _shop_row_node.text = _shop_text

    # 收起 / 展开只管显不显示：行照样建好，展开回来一条不少
    _apply_collapsed()
    # 标题行：条数、期限、箭头、「新」
    _refresh_header()
    # 兜底：按内容把面板高度收回真实值（见 _fit_panel_to_content）
    _fit_panel_to_content()


# 兜底：PanelContainer 只会在最小尺寸变大时被撑大，缩不回来。
# 内容排好之后按真实最小高度把面板收回来（只收不放，正常长大还是引擎自己算）。
# 延迟执行：同一帧里行建好之后容器才会排，排完算出来的最小高度才是对的。
func _fit_panel_to_content() -> void :
    if _fit_pending:
        return
    _fit_pending = true
    _apply_panel_fit.call_deferred()


func _apply_panel_fit() -> void :
    _fit_pending = false
    if not is_inside_tree() or not is_instance_valid(panel_node) or not panel_node.visible:
        return
    var _want: float = panel_node.get_combined_minimum_size().y
    if _want <= 0.0 or _want >= panel_node.size.y - 0.5:
        return
    # 底边不动，往上收：和引擎自己长大时改的是同一组偏移
    panel_node.offset_top = -_want
    panel_node.offset_bottom = 0.0


# 雇佣兵合同那一行。另一个代理在 EconomyHireUtils 里提供 get_track_row_text()，
# 没有合进来就跳过——这样两边分开合代码也不会互相弄崩。
# EconomyHireUtils 是 class_name 静态类，不能直接在类上调 has_method，先拿到它的 GDScript 资源再问
static func get_hire_row_text() -> String:
    var _script: Script = load(HIRE_UTILS_PATH)
    if _script == null or not _script.has_method("get_track_row_text"):
        return ""
    return str(_script.call("get_track_row_text"))


# 商队寄售那一行。每批没结算的寄售一行：「寄售 10 件盐 → 阿尔塔利斯 · 期限 3 天」
# 最多显示 2 批，再多只写「还有 N 批」。EconomyConsignUtils 还没合进来时整行不显示
static func get_consign_row_text() -> String:
    var _script: Script = load(CONSIGN_UTILS_PATH)
    if _script == null or not _script.has_method("get_consignment_list"):
        return ""
    var _today: int = int(WSData.get_system_counter())
    var _lines: Array = []
    var _total: int = 0
    for _record in _script.call("get_consignment_list"):
        if not (_record is Dictionary):
            continue
        _total += 1
        if _lines.size() >= 2:
            continue
        var _goods_json: Dictionary = GoodsUtils.get_json_by_simple_json({"uid": str(_record.get("commodity_uid", ""))})
        var _city_json: Dictionary = LocationUtils.get_location_data(str(_record.get("location_code", "")))
        var _days_left: int = int(_record.get("arrive_day", 0)) - _today
        _lines.append("寄售 %d 件%s → %s · %s" % [
            int(_record.get("count", 0)),
            str(_goods_json.get("name", "")),
            str(_city_json.get("name", "")),
            EconomyTrackTextConstants.DAYS_TODAY if _days_left <= 0 else EconomyTrackTextConstants.DAYS_LEFT.format([_days_left]),
        ])
    if _total > 2:
        _lines.append("还有 %d 批" % (_total - 2))
    return "\n".join(_lines)


# 派遣那一行（M7）：文案由 EconomyDispatchUtils.get_track_row_text() 提供
# （「押运 → 阿尔塔利斯 · 期限 12 天」），派遣模块还没合进来时返回空串，整行不显示
static func get_dispatch_row_text() -> String:
    var _script: Script = load(DISPATCH_UTILS_PATH)
    if _script == null or not _script.has_method("get_track_row_text"):
        return ""
    return str(_script.call("get_track_row_text"))


# 货铺那一行（第十四轮）：文案由 EconomyShopUtils.get_track_lines() 提供
# （平时返回空数组；掌柜停工 / 生意攒满 3 天时返回一句），货铺模块还没合进来时返回空串，整行不显示
static func get_shop_row_text() -> String:
    var _script: Script = load(SHOP_UTILS_PATH)
    if _script == null or not _script.has_method("get_track_lines"):
        return ""
    var _lines: Array = []
    for _entry in _script.call("get_track_lines"):
        if not (_entry is Dictionary):
            continue
        var _text: String = str(_entry.get("text", ""))
        if _text != "":
            _lines.append(_text)
    return "\n".join(_lines)


# 一行目标的文字。悬赏目标多一个方位和路程（「东约 1 天 · 击败X · 期限 30 天」），
# 其他类型继续用 EconomyTrackUtils 的通用格式
func _get_row_text(_target: Dictionary) -> String:
    if str(_target.get(EconomyTrackConstants.FIELD_TYPE, "")) == EconomyTrackConstants.TYPE_BOUNTY:
        var _bounty_text: String = EconomyBountyUtils.get_track_row_text(_target)
        if _bounty_text != "":
            return _bounty_text
    return EconomyTrackUtils.get_row_text(_target)


func _add_row(_target: Dictionary) -> void :
    var _id: String = str(_target.get(EconomyTrackConstants.FIELD_ID, ""))

    var _button: Button = EconomyUiKit.make_button("")
    _button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    _button.toggle_mode = true
    _button.button_pressed = _id == _expanded_id
    _button.text = _get_row_text(_target)
    if str(_target.get(EconomyTrackConstants.FIELD_TYPE, "")) == EconomyTrackConstants.TYPE_BOUNTY:
        _button.icon = EconomyUiKit.icon("bounty_mark", "danger_icon_20")
    _button.pressed.connect(_on_row_pressed.bind(_id))
    rows_root_node.add_child(_button)


# 展开那一行的详情。
# 开了自动换行的 Label，最小高度是按「它当前的宽度」算出来的：宽度还是 0 / 1 的时候每个字占一行，
# 最小高度能到两三千（实测 2900）。这时只要面板算一次最小尺寸，整块面板就会被顶到屏幕外，
# 而且 Control 只会在最小尺寸变大时被撑大、不会自己缩回来，于是屏幕上只剩一块空白底板。
# 所以建的时候就先把行区宽度给它，最小高度直接按最终宽度算对。
# 宽度必须等所有行按钮都建完再取：行区宽度由最宽的那条文字决定。
func _add_detail_row(_target: Dictionary, _index: int) -> void :
    var _detail: Label = Label.new()
    _detail.text = EconomyTrackUtils.get_detail_text(_target)
    # 详情比行区宽（实测最小宽 720，行区只有 452）：开自动换行，不然展开一下就把面板撞宽
    _detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var _wrap_width: float = _row_width()
    _detail.custom_minimum_size = Vector2(_wrap_width, 0.0)
    _detail.size = Vector2(_wrap_width, 0.0)
    rows_root_node.add_child(_detail)
    rows_root_node.move_child(_detail, _index + 1)


# 行区有多宽。行按钮不换行，最小宽度由文字决定、和布局无关，所以没排过版也能取到准确值。
func _row_width() -> float:
    var _width: float = rows_root_node.get_combined_minimum_size().x
    if _width < 1.0:
        # 兜底：面板宽 472 - 左右边距 10 + 10 - 底板内边距 12 + 12
        _width = maxf(1.0, size.x - 44.0)
    return _width

func _on_row_pressed(_id: String) -> void :
    if _expanded_id == _id:
        _expanded_id = ""
    else:
        _expanded_id = _id
    refresh()


# ------------------------------------------------------------------ 收起 / 展开（块 5）

# 标题行整行可点：盖一层透明按钮，外观还是标题，不出现按钮底板
func _setup_header() -> void :
    for _state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
        header_button_node.add_theme_stylebox_override(_state, StyleBoxEmpty.new())
    header_button_node.focus_mode = Control.FOCUS_NONE
    header_button_node.pressed.connect(_on_header_pressed)
    arrow_node.texture = ARROW_EXPANDED
    CommonUtils.set_text(title_node, EconomyTrackTextConstants.TITLE)


func _on_header_pressed() -> void :
    set_collapsed(not _collapsed)


# 收起 / 展开。状态写进 economy_data，随存档走
func set_collapsed(_value: bool) -> void :
    _collapsed = _value
    EconomyUtils.get_economy_data()[KEY_COLLAPSED] = _collapsed
    if _collapsed:
        # 收起那一刻的内容当基准，之后变了才贴「新」
        _collapsed_signature = _content_signature()
        _signature_ready = true
    else:
        _collapsed_signature = ""
        _signature_ready = false
    refresh()


# 收起时只留标题行，其余整块藏起来；面板底边不动，向上收成窄条
func _apply_collapsed() -> void :
    var _show_body: bool = not _collapsed
    empty_node.visible = false
    rows_root_node.visible = _show_body
    hire_row_node.visible = _show_body and str(hire_row_node.text) != ""
    consign_row_node.visible = _show_body and str(consign_row_node.text) != ""
    if _dispatch_row_node != null and is_instance_valid(_dispatch_row_node):
        _dispatch_row_node.visible = _show_body and str(_dispatch_row_node.text) != ""
    if _shop_row_node != null and is_instance_valid(_shop_row_node):
        _shop_row_node.visible = _show_body and str(_shop_row_node.text) != ""
    debug_root_node.visible = _show_body and EconomyConfig.TRACK_DEBUG

    if _collapsed:
        # 窄条不要上下内边距：底板 4 + 外面这层 0，标题行 32 → 48
        var _style: StyleBoxTexture = EconomyUiKit.dark_frame_style()
        _style.content_margin_top = 4.0
        _style.content_margin_bottom = 4.0
        panel_node.add_theme_stylebox_override("panel", _style)
        margin_node.add_theme_constant_override("margin_top", 0)
        margin_node.add_theme_constant_override("margin_bottom", 0)
        panel_node.custom_minimum_size = COLLAPSED_MIN_SIZE
    else:
        panel_node.add_theme_stylebox_override("panel", EconomyUiKit.dark_frame_style())
        margin_node.add_theme_constant_override("margin_top", 8)
        margin_node.add_theme_constant_override("margin_bottom", 8)
        panel_node.custom_minimum_size = Vector2.ZERO


# 标题行：展开只写「目标追踪」；收起写「目标追踪 · N 条 · 期限 X 天」
func _refresh_header() -> void :
    arrow_node.texture = ARROW_COLLAPSED if _collapsed else ARROW_EXPANDED
    var _active: Array = EconomyTrackUtils.get_active_targets()
    var _shown: Array = EconomyTrackUtils.get_visible_targets()
    var _days: int = _nearest_due_days(_active)
    _due_warn = false

    if _collapsed:
        CommonUtils.set_text(title_node, EconomyTrackTextConstants.COLLAPSED_COUNT.format([_shown.size()]))
        due_label_node.visible = _days != EconomyTrackConstants.NO_DUE_DAY
        if due_label_node.visible:
            var _due_text: String = EconomyTrackTextConstants.COLLAPSED_DUE_TODAY if _days <= 0 \
                    else EconomyTrackTextConstants.COLLAPSED_DUE.format([_days])
            CommonUtils.set_text(due_label_node, _due_text)
            _due_warn = _days <= DUE_WARN_DAYS
            due_label_node.add_theme_color_override("font_color",
                    EconomyUiKit.COLOR_BAD if _due_warn else EconomyUiKit.COLOR_TEXT)
    else:
        CommonUtils.set_text(title_node, EconomyTrackTextConstants.TITLE)
        due_label_node.visible = false

    _refresh_new_tag()


# 进行中的目标里最近的一条还剩几天；都不限期返回 NO_DUE_DAY
func _nearest_due_days(_targets: Array) -> int :
    var _best: int = EconomyTrackConstants.NO_DUE_DAY
    for _target: Dictionary in _targets:
        var _days: int = EconomyTrackUtils.get_days_left(_target)
        if _days == EconomyTrackConstants.NO_DUE_DAY:
            continue
        if _best == EconomyTrackConstants.NO_DUE_DAY or _days < _best:
            _best = _days
    return _best


# 收起期间目标或三行摘要变了就贴「新」，展开后消掉
func _refresh_new_tag() -> void :
    var _signature: String = _content_signature()
    if not _collapsed or not _signature_ready:
        _collapsed_signature = _signature
        _signature_ready = true
        new_tag_node.visible = false
        return
    new_tag_node.visible = _signature != _collapsed_signature


# 内容指纹：目标本身（id、类型、标题、到期日、状态）+ 三行摘要的文字
func _content_signature() -> String :
    var _parts: Array = []
    for _target: Dictionary in EconomyTrackUtils.get_active_targets():
        _parts.append("%s|%s|%s|%s|%s|%s|%s" % [
            str(_target.get(EconomyTrackConstants.FIELD_ID, "")),
            str(_target.get(EconomyTrackConstants.FIELD_TYPE, "")),
            str(_target.get(EconomyTrackConstants.FIELD_TITLE, "")),
            str(_target.get(EconomyTrackConstants.FIELD_DUE_DAY, "")),
            str(_target.get(EconomyTrackConstants.FIELD_STATUS, "")),
            str(_target.get(EconomyTrackConstants.FIELD_LOCATION_CODE, "")),
            str(_target.get(EconomyTrackConstants.FIELD_TEAM_CODE, "")),
        ])
    _parts.append(_strip_countdown(str(hire_row_node.text)))
    _parts.append(_strip_countdown(str(consign_row_node.text)))
    if _dispatch_row_node != null and is_instance_valid(_dispatch_row_node):
        _parts.append(_strip_countdown(str(_dispatch_row_node.text)))
    if _shop_row_node != null and is_instance_valid(_shop_row_node):
        _parts.append(_strip_countdown(str(_shop_row_node.text)))
    return "|".join(_parts)


func _strip_countdown(_text: String) -> String :
    if _countdown_regex == null:
        return _text
    return _countdown_regex.sub(_text, COUNTDOWN_MASK, true)


# ------------------------------------------------------------------ 调试入口

func _setup_debug_buttons() -> void :
    debug_root_node.visible = EconomyConfig.TRACK_DEBUG
    if not EconomyConfig.TRACK_DEBUG:
        return
    var _add_button: Button = EconomyUiKit.make_button("")
    _add_button.text = EconomyTrackTextConstants.BTN_DEBUG_ADD
    _add_button.pressed.connect(_on_debug_add_pressed)
    debug_root_node.add_child(_add_button)

    var _clear_button: Button = EconomyUiKit.make_button("")
    _clear_button.text = EconomyTrackTextConstants.BTN_DEBUG_CLEAR
    _clear_button.pressed.connect(_on_debug_clear_pressed)
    debug_root_node.add_child(_clear_button)


func _on_debug_add_pressed() -> void :
    EconomyTrackUtils.add_debug_target()
    refresh()


func _on_debug_clear_pressed() -> void :
    _expanded_id = ""
    EconomyTrackUtils.clear_all_targets()
    refresh()


# ------------------------------------------------------------------ 给测试用

func get_row_count() -> int:
    var _count: int = 0
    for _child in rows_root_node.get_children():
        if _child is Button:
            _count += 1
    return _count


func get_row_texts() -> Array:
    var _result: Array = []
    for _child in rows_root_node.get_children():
        if _child is Button:
            _result.append(str(_child.text))
    return _result


# 雇佣兵那一行现在显示不显示、写的是什么（测试用）
func is_hire_row_visible() -> bool:
    return hire_row_node.visible


func get_hire_row_text_now() -> String:
    return str(hire_row_node.text)


# 派遣那一行现在显示不显示、写的是什么（测试用）
func is_dispatch_row_visible() -> bool:
    return _dispatch_row_node != null and is_instance_valid(_dispatch_row_node) \
            and _dispatch_row_node.visible


func get_dispatch_row_text_now() -> String:
    if _dispatch_row_node == null or not is_instance_valid(_dispatch_row_node):
        return ""
    return str(_dispatch_row_node.text)


func get_dispatch_row_node() -> Label:
    return _dispatch_row_node


# 货铺那一行现在显示不显示、写的是什么（测试用）
func is_shop_row_visible() -> bool:
    return _shop_row_node != null and is_instance_valid(_shop_row_node) \
            and _shop_row_node.visible


func get_shop_row_text_now() -> String:
    if _shop_row_node == null or not is_instance_valid(_shop_row_node):
        return ""
    return str(_shop_row_node.text)


func get_shop_row_node() -> Label:
    return _shop_row_node


# 某条目标现在是不是展开着（展开时它下面多一个详情 Label）
func is_expanded(_id: String) -> bool:
    return _expanded_id == _id


# 模拟点一下第几行（测试用）
func press_row(_index: int) -> void :
    var _buttons: Array = []
    for _child in rows_root_node.get_children():
        if _child is Button:
            _buttons.append(_child)
    if _index < 0 or _index >= _buttons.size():
        return
    _buttons[_index].pressed.emit()


# 现在是不是收起的窄条（测试用）
func is_collapsed() -> bool:
    return _collapsed


# 目标行那块显示不显示（收起时整块不显示，但行还在）（测试用）
func is_rows_visible() -> bool:
    return rows_root_node.visible


# 模拟点一下标题行（整行可点，测试用）
func press_header() -> void :
    header_button_node.pressed.emit()


# 标题行现在写的字（收起时含「N 条 · 期限 X 天」）（测试用）
func get_header_text() -> String:
    var _text: String = str(title_node.text)
    if due_label_node.visible:
        _text += str(due_label_node.text)
    return _text


# 窄条上的「新」现在贴不贴（测试用）
func is_new_tag_visible() -> bool:
    return new_tag_node.visible


# 窄条上期限那一截现在是不是红着（测试用）
func is_due_warning() -> bool:
    return due_label_node.visible and _due_warn


# 窄条上箭头现在用的是哪张图（测试用）
func get_arrow_texture_path() -> String:
    if arrow_node.texture == null:
        return ""
    return str(arrow_node.texture.resource_path)
