# 经营支柱 M4 第 4 步: 布告栏订单页的排版（急单 + 板上两张 + 进行中同屏）
#
# 审核报告的阻断 2：急单卡单独占一行时，「急单 + 板上两张 + 进行中」三行加起来约 820 像素，
# 超过 704 的屏高，面板被撑出屏外，「关闭」跑到屏幕上方、「放弃订单」掉到屏幕下方。
#
# 这个测试在**真实布告栏界面**里量（和实拍同一个入口：据点界面点「布告栏」再切到「订单」页，
# 这样才拿得到真实主题和真实字号），断言：
#   - 面板高 <= 680（和 _fit_to_screen 的上限一致），上下沿都在 0~704 之间
#   - 「关闭」和「放弃订单」两颗按钮的上下沿都在 0~704 之间
#   - 急单卡和板上那两张在同一行（三张并排），每张卡都不超过 300 宽
#
# 急单**不靠随机生成**（后端正在改生成规则）：货源城、缺货城、货、天数都写死，
# 直接按公开接口把一场急单写进经济数据里；件数和赏金由卡自己按货价算，
# 这里把算出来的数打出来并核对（同样一份世界，每次算出来都是同一个数）。
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconOrderBoardUiTest.tscn
extends Node


# 屏幕高和面板高上限：和 EconomyBountyBoardInterface._fit_to_screen 里的订单页上限一致
const SCREEN_HEIGHT: float = 704.0
const PANEL_HEIGHT_CAP: float = 680.0
# 一张订单卡的宽度（EconomyConfig.BOUNTY_CARD_WIDTH）
const CARD_WIDTH: float = 300.0
# 软件渲染下整张大地图每帧太慢，进树前先藏掉（和 EconOrderUrgentShots 同一招）
const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]

# 队伍里放几个兵：大地图的队伍节点在没队伍时会报 Nil（和 EconOrderTest 同一套）
const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null


func _ready() -> void :
    # 和实拍同一个屏幕：1408×704（工程里 window 是 2 倍放大的，不设这一下量出来的字号会大一档）
    get_window().size = Vector2i(1408, 704)
    # 急单的每日掷骰关掉：这一场急单是下面直接写进经济数据的，不靠掷骰
    EconomyOrderUtils.URGENT_AUTO_SPAWN = false

    await _setup_world()
    if _mworld == null:
        print("ECON_ORDER_BOARD_UI_TEST pass=0 fail=1")
        get_tree().quit(1)
        return

    await _test_urgent_board_layout()

    print("ECON_ORDER_BOARD_UI_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 排版

# 货源城布告栏的订单页：急单一张 + 板上两张 + 进行中一张，三张卡两行摆得下、按钮都在屏内
func _test_urgent_board_layout() -> void :
    var _plan: Dictionary = _find_urgent_plan()
    _check("找得到一场能摆的急单（货源城 / 缺货城 / 货都是现成的）", not _plan.is_empty(), str(_plan))
    if _plan.is_empty():
        return

    var _from_code: String = str(_plan["from"])
    var _to_code: String = str(_plan["to"])
    var _goods_uid: String = str(_plan["goods"])
    var _day: int = 10

    # 执照：商队主（同时能接 2 张，急单也占名额），钱给够
    EconomyOrderUtils.clear_all_orders()
    EconomyTrackUtils.clear_all_targets()
    EconomyOrderUtils.get_license()["tier"] = EconomyOrderConstants.LICENSE_CARAVAN
    EconomyOrderUtils.get_license()["bought_day"] = _day
    _set_money(200000)
    WSData.system_counter = float(_day)

    # ---------- 进行中那一张：从别的城的板上接一张（这样货源城的板上仍然是满的两张）
    var _active_ok: bool = _accept_one_order_from_other_city(_from_code)
    _check("手头有一张进行中的订单（从别的城的板上接的）", _active_ok,
        "进行中 " + str(EconomyOrderUtils.get_active_order_count()))

    # ---------- 货源城的板：满两张
    var _board: Dictionary = EconomyOrderUtils.generate_board(_from_code)
    var _slots: Array = _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, [])
    _check("货源城的板上摆满两张单", _slots.size() == 2, "实际 " + str(_slots.size()))

    # ---------- 急单：直接写进经济数据，不掷骰（货源城、缺货城、货、由头、起止日都给死）
    var _event: Dictionary = _write_urgent_event(_from_code, _to_code, _goods_uid, _day)
    var _card: Dictionary = EconomyOrderUtils.get_urgent_order(_from_code)
    _check("急单卡挂在货源城", not _card.is_empty(), str(_card))
    if _card.is_empty():
        return
    print("  [急单] 第 ", _day, " 天：",
        LocationUtils.get_location_name_by_location_code(_to_code), " 急需 ",
        EconomyPriceUtils.get_goods_name(_goods_uid), "，卡挂在 ",
        LocationUtils.get_location_name_by_location_code(_from_code))
    print("  [急单] 卡：件数 ", _card.get(EconomyOrderConstants.FIELD_COUNT, 0),
        " 赏金 ", _card.get(EconomyOrderConstants.FIELD_REWARD, 0),
        " 押金 ", _card.get(EconomyOrderConstants.FIELD_DEPOSIT, 0),
        " 期限 ", EconomyOrderUtils.get_deadline_text(_card))
    _check("急单卡的缺货城 / 货源城 / 货和写进去的一致",
        str(_card.get(EconomyOrderConstants.FIELD_DEST_LOCATION_CODE, "")) == _to_code
        and str(_card.get(EconomyOrderConstants.FIELD_BOARD_LOCATION_CODE, "")) == _from_code
        and str(_card.get(EconomyOrderConstants.FIELD_GOODS_UID, "")) == _goods_uid,
        str(_card))
    _check("急单卡的档位写着「急单」",
        str(_card.get(EconomyOrderConstants.FIELD_TIER, "")) == EconomyOrderConstants.TIER_URGENT)
    _check("急单卡的件数 / 赏金 / 押金都算出来了（不靠掷骰）",
        int(_card.get(EconomyOrderConstants.FIELD_COUNT, 0)) > 0
        and int(_card.get(EconomyOrderConstants.FIELD_REWARD, 0)) > 0
        and int(_card.get(EconomyOrderConstants.FIELD_DEPOSIT, 0)) > 0,
        str(_card))
    _check("急单和进行中的单同时在（这一屏最难摆的组合）",
        EconomyOrderUtils.get_active_order_count() == 1
        and EconomyOrderUtils.get_board_slots(_from_code).size() == 2,
        "进行中 " + str(EconomyOrderUtils.get_active_order_count())
        + " 板上 " + str(EconomyOrderUtils.get_board_slots(_from_code).size()))

    # ---------- 打开货源城的布告栏，切到订单页（和玩家走的是同一条路）
    var _ui: EconomyBountyBoardInterface = _open_order_page(_from_code)
    _check("布告栏订单页打开了", _ui != null and _ui.current_tab == EconomyBountyBoardInterface.TAB_ORDER)
    if _ui == null:
        return
    await get_tree().process_frame
    await get_tree().process_frame

    var _view: Vector2 = get_viewport().get_visible_rect().size
    print("  [屏幕] ", _view)
    _check("测试窗口是 1408×704", is_equal_approx(_view.x, 1408.0) and is_equal_approx(_view.y, SCREEN_HEIGHT),
        str(_view))

    var _panel: Control = _ui.panel_node
    var _panel_top: float = _panel.global_position.y
    var _panel_height: float = _panel.size.y
    print("  [面板] 高 ", _panel_height, " 宽 ", _panel.size.x, " 上 ", _panel_top,
        " 下 ", _panel_top + _panel_height)

    _check("面板高不超过 680", _panel_height <= PANEL_HEIGHT_CAP + 0.5,
        "实际 " + str(_panel_height))
    _check("面板上沿在屏内（>= 0）", _panel_top >= -0.5, "实际 " + str(_panel_top))
    _check("面板下沿在屏内（<= 704）", _panel_top + _panel_height <= _view.y + 0.5,
        "实际 " + str(_panel_top + _panel_height))

    # ---------- 三张卡两行：急单和板上两张并排一行，进行中单独一行
    var _rows: Array = _get_order_rows(_ui)
    _check("订单页两行（急单 + 板上两张 一行，进行中 一行）", _rows.size() == 2,
        "实际 " + str(_rows.size()) + " 行")
    var _top_row_count: int = 0
    if _rows.size() >= 1:
        _top_row_count = (_rows[0] as Node).get_child_count()
    _check("第一行并排三张卡（急单 + 板上两张）", _top_row_count == 3, "实际 " + str(_top_row_count))
    if _rows.size() >= 1:
        var _first_card: Control = (_rows[0] as Node).get_child(0) as Control
        var _first_texts: Array = []
        if _first_card != null:
            _collect_texts(_first_card, _first_texts)
        _check("第一行第一张是急单卡", " | ".join(_first_texts).contains(EconomyOrderTextConstants.TIER_URGENT),
            " | ".join(_first_texts))

    var _max_card: float = _ui.get_max_order_card_width()
    print("  [卡宽] 最宽一张 ", _max_card)
    _check("每张卡都压回 300 宽", _max_card <= CARD_WIDTH + 0.5, "实际 " + str(_max_card))

    # ---------- 按钮：两颗都要整颗在 0~704 之间
    var _close_rect: Rect2 = _ui.close_button_node.get_global_rect()
    print("  [关闭] ", _close_rect)
    _check("「关闭」按钮的上下沿都在屏内",
        _close_rect.position.y >= -0.5 and _close_rect.end.y <= _view.y + 0.5, str(_close_rect))

    var _abandon: Button = _find_button_by_text(_ui, EconomyOrderTextConstants.BTN_ABANDON)
    _check("订单页上有「放弃订单」按钮", _abandon != null)
    if _abandon != null:
        var _abandon_rect: Rect2 = _abandon.get_global_rect()
        print("  [放弃订单] ", _abandon_rect)
        _check("「放弃订单」按钮的上下沿都在屏内",
            _abandon_rect.position.y >= -0.5 and _abandon_rect.end.y <= _view.y + 0.5, str(_abandon_rect))
        _check("「放弃订单」按钮在面板里（不越过面板下沿）",
            _abandon_rect.end.y <= _panel_top + _panel_height + 0.5, str(_abandon_rect))

    # 每颗订单页上的按钮都在屏内（接单 / 要执照 / 接满了这些也一并量）
    var _bad_buttons: Array = []
    _collect_buttons_out_of_screen(_ui, _view, _bad_buttons)
    _check("订单页上所有按钮都在屏内", _bad_buttons.is_empty(), str(_bad_buttons))

    # 文字没被挤出框（并排三张时每张卡只有 300 宽）
    var _bad_labels: Array = []
    _collect_labels_out_of_card(_ui, _bad_labels)
    _check("卡片上的文字都没有挤出卡", _bad_labels.is_empty(), str(_bad_labels))
    _print_card_labels(_ui)

    # 最难放的一行：赏金和押金都取上限（四位数）时，这一行还得在卡里放得下
    var _reward_label: Label = _find_label_contains(_ui, "赏金：")
    _check("订单页上有写着赏金 / 押金的那一行", _reward_label != null)
    if _reward_label != null:
        var _cap: int = maxi(
            EconomyOrderConstants.REWARD_CAP, EconomyOrderConstants.URGENT_REWARD_CAP
        )
        var _worst: String = EconomyOrderTextConstants.ROW_REWARD_DEPOSIT.format([
            _cap, EconomyOrderUtils.make_deposit(_cap)
        ])
        var _font: Font = _reward_label.get_theme_font("font")
        var _font_size: int = _reward_label.get_theme_font_size("font_size")
        var _need: float = _font.get_string_size(
            _worst, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size
        ).x
        print("  [最宽一行] 「", _worst, "」字号 ", _font_size, " 需要 ", _need,
            " 卡里可用 ", _reward_label.size.x)
        _check("赏金 / 押金都取上限时那一行还放得下", _need <= _reward_label.size.x + 0.5,
            "需要 " + str(_need) + " 可用 " + str(_reward_label.size.x))

    _test_urgent_message_names_both_cities(_from_code, _to_code, _goods_uid)

    # 设了 ECON_SHOT_DIR 就顺手拍两张（实拍和断言用同一个场景，量到的数和拍到的图是一回事）：
    #   46 订单页排版（急单 + 板上两张 + 进行中）
    #   47 急单那两条消息（缺货城一句 + 挂单城一句）
    await _shot_if_asked("46_urgent_plus_active_order_page")
    _emit_urgent_messages(_to_code, _goods_uid)
    # 消息一条一条地显示（SystemConfig.MESSAGE_SHOW_INTERVAL 帧一条），等两条都出来再拍
    await _shot_if_asked("47_urgent_message_both_cities", 45)
    _clear_messages()
    _ui.hide()


# 设了 ECON_SHOT_DIR 才拍：存到那个目录下，路径打进日志
func _shot_if_asked(_name: String, _wait_frames: int = 0) -> void :
    var _dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _dir == "":
        return
    DirAccess.make_dir_recursive_absolute(_dir)
    for _index in range(_wait_frames):
        await get_tree().physics_frame
    await get_tree().process_frame
    await RenderingServer.frame_post_draw
    var _image: Image = get_viewport().get_texture().get_image()
    var _path: String = _dir + "/" + _name + ".png"
    _image.save_png(_path)
    print("  [实拍] ", _path, " 尺寸 ", _image.get_size())


# 把每张卡上每个标签的字号、需要宽度、实际宽度打出来（调排版用）
func _print_card_labels(_ui: EconomyBountyBoardInterface) -> void :
    var _rows: Array = _get_order_rows(_ui)
    for _row_index in range(_rows.size()):
        for _card in (_rows[_row_index] as Node).get_children():
            if not (_card is Control):
                continue
            print("  [卡] 行 ", _row_index, " 宽 ", (_card as Control).size.x, " 高 ", (_card as Control).size.y)
            _print_labels(_card, "    ")


func _print_labels(_node: Node, _indent: String) -> void :
    if _node is Label and (_node as Label).is_visible_in_tree():
        var _label: Label = _node
        if _label.text != "":
            var _font: Font = _label.get_theme_font("font")
            var _font_size: int = _label.get_theme_font_size("font_size")
            var _need: float = _font.get_string_size(
                _label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size
            ).x
            print(_indent, "「", _label.text, "」字号 ", _font_size, " 需要 ", _need,
                " 实际 ", _label.size.x)
    for _child in _node.get_children():
        _print_labels(_child, _indent)


# 急单消息要把两座城都说清楚：缺货城（哪座城缺什么）+ 挂单的城（卡挂在哪座城的布告栏）。
# 出单那一句在 EconomyOrderUtils 里发（只有缺货城 / 由头 / 货名三个字段），
# 挂单城那一句由每日链补（EconomyTrackUtils.announce_urgent_board_location）。
func _test_urgent_message_names_both_cities(
    _from_code: String, _to_code: String, _goods_uid: String
) -> void :
    _clear_messages()
    _emit_urgent_messages(_to_code, _goods_uid)
    var _texts: Array = []
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary:
            _texts.append(str(_info.get("content", "")))
    print("  [消息] ", _texts)
    var _joined: String = " / ".join(_texts)
    var _to_name: String = LocationUtils.get_location_name_by_location_code(_to_code)
    var _from_name: String = LocationUtils.get_location_name_by_location_code(_from_code)
    _check("急单发两条消息（缺货城一句 + 挂单城一句）", _texts.size() == 2, str(_texts))
    _check("消息里有缺货城", _joined.contains(_to_name), _joined)
    _check("消息里有挂单的城（货源城）", _joined.contains(_from_name), _joined)
    _check("挂单那句写着「布告栏」", _joined.contains("布告栏"), _joined)
    _check("挂单那句用原版的说法「急单挂在…布告栏」",
        _joined.contains("急单挂在" + _from_name + "布告栏"), _joined)

    # 同一场急单再跑一天每日链，不许再报一遍（_before 里已经是这一场了）
    var _before: Dictionary = EconomyOrderUtils.get_urgent_event()
    EconomyTrackUtils.announce_urgent_board_location(_before)
    var _again: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains("急单挂在"):
            _again += 1
    _check("同一场急单不重复报挂单城", _again == 1, "实际 " + str(_again))
    _clear_messages()


# 急单那两条消息：出单那一句 + 挂单城那一句
func _emit_urgent_messages(_to_code: String, _goods_uid: String) -> void :
    # 出单那一句（和 EconomyOrderUtils._spawn_urgent_event 同一个常量、同一批字段）
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_URGENT, [
        LocationUtils.get_location_name_by_location_code(_to_code),
        EconomyOrderUtils.get_urgent_kind_text(EconomyOrderConstants.URGENT_KIND_FAMINE),
        EconomyPriceUtils.get_goods_name(_goods_uid),
    ])
    # 挂单城那一句：_before 传 {}，等于「这一场是刚出的」
    EconomyTrackUtils.announce_urgent_board_location({})


func _clear_messages() -> void :
    GlobalMessageInterface.message_list.clear()
    GlobalMessageInterface.current_message_info = {}
    GlobalMessageInterface.counter = 0.0


# ------------------------------------------------------------------ 量控件

func _get_order_rows(_ui: EconomyBountyBoardInterface) -> Array:
    var _result: Array = []
    var _root: Node = _ui.get_node_or_null("Panel/Margin/VBox/CardsRoot/OrderRoot")
    if _root == null:
        return _result
    for _child in _root.get_children():
        if _child is HBoxContainer:
            _result.append(_child)
    return _result


func _find_label_contains(_node: Node, _text: String) -> Label:
    if _node is Label and (_node as Label).is_visible_in_tree() \
    and str((_node as Label).text).contains(_text):
        return _node
    for _child in _node.get_children():
        var _found: Label = _find_label_contains(_child, _text)
        if _found != null:
            return _found
    return null


func _find_button_by_text(_node: Node, _text: String) -> Button:
    if _node is Button and str((_node as Button).text) == _text:
        return _node
    for _child in _node.get_children():
        var _found: Button = _find_button_by_text(_child, _text)
        if _found != null:
            return _found
    return null


func _collect_buttons_out_of_screen(_node: Node, _view: Vector2, _bad: Array) -> void :
    if _node is Button and (_node as Button).is_visible_in_tree():
        var _rect: Rect2 = (_node as Button).get_global_rect()
        if _rect.position.y < -0.5 or _rect.end.y > _view.y + 0.5:
            _bad.append(str((_node as Button).text) + " " + str(_rect))
    for _child in _node.get_children():
        _collect_buttons_out_of_screen(_child, _view, _bad)


# 卡片上的标签：文字需要的宽度 > 标签实际宽度就是挤出卡了（和实拍目检同一个算法）。
# 开了自动换行的那一行（「到 城 卖 N 件货」，城名和货名长）看折出来的行数有没有被裁
func _collect_labels_out_of_card(_node: Node, _bad: Array) -> void :
    if _node is Label and (_node as Label).is_visible_in_tree():
        var _label: Label = _node
        if _label.text != "" and _label.autowrap_mode != TextServer.AUTOWRAP_OFF:
            if _label.get_visible_line_count() > 0 \
            and _label.get_line_count() > _label.get_visible_line_count():
                _bad.append("「" + _label.text + "」折 " + str(_label.get_line_count())
                    + " 行只显示 " + str(_label.get_visible_line_count()) + " 行")
            return
        if _label.text != "":
            var _font: Font = _label.get_theme_font("font")
            var _font_size: int = _label.get_theme_font_size("font_size")
            var _need: float = _font.get_string_size(
                _label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size
            ).x
            if _need > _label.size.x + 1.0:
                _bad.append("「" + _label.text + "」需要宽 " + str(_need) + " 实际 " + str(_label.size.x))
    for _child in _node.get_children():
        _collect_labels_out_of_card(_child, _bad)


func _collect_texts(_node: Node, _result: Array) -> void :
    if _node is Label:
        _result.append(str((_node as Label).text))
    for _child in _node.get_children():
        _collect_texts(_child, _result)


# ------------------------------------------------------------------ 造数据（都走公开接口）

# 一场能摆的急单：货源城 S 有这货当特产、缺货城 D 有这货的真价格、D 在 S 那条销路里
# （和生成规则用同一组公开查询，但不掷骰：挑到的这一组直接写死进经济数据）
func _find_urgent_plan() -> Dictionary:
    for _from_code: String in EconomyOrderUtils.get_order_location_code_list():
        if GlobalLocationData.get_location_node(_from_code) == null:
            continue
        for _goods_uid: String in EconomyPriceUtils.get_local_specialty_uid_list(_from_code):
            for _row: Dictionary in EconomyPriceUtils.get_best_sell_location_list(
                _from_code, _goods_uid, 0
            ):
                var _to_code: String = str(_row.get("location_code", ""))
                if _to_code == "" or _to_code == _from_code:
                    continue
                if not EconomyOrderUtils.is_order_location(_to_code):
                    continue
                if not LocationUtils.has_real_grocery_price(_to_code, _goods_uid):
                    continue
                if GlobalLocationData.get_location_node(_to_code) == null:
                    continue
                return {"from": _from_code, "to": _to_code, "goods": _goods_uid}
    return {}


# 把一场急单写进经济数据：字段就是定稿 2.6 那六个，一个不多
func _write_urgent_event(
    _from_code: String, _to_code: String, _goods_uid: String, _day: int
) -> Dictionary:
    var _event: Dictionary = {
        EconomyOrderConstants.URGENT_FIELD_TO_CODE: _to_code,
        EconomyOrderConstants.URGENT_FIELD_FROM_CODE: _from_code,
        EconomyOrderConstants.URGENT_FIELD_GOODS_UID: _goods_uid,
        EconomyOrderConstants.URGENT_FIELD_KIND: EconomyOrderConstants.URGENT_KIND_FAMINE,
        EconomyOrderConstants.URGENT_FIELD_START_DAY: _day,
        EconomyOrderConstants.URGENT_FIELD_END_DAY: _day + EconomyOrderConstants.URGENT_DURATION_DAYS,
    }
    EconomyUtils.get_economy_data()[EconomyOrderConstants.KEY_URGENT] = _event
    return _event


# 从别的城的板上接一张（这样货源城的板上还能留满两张）
func _accept_one_order_from_other_city(_skip_code: String) -> bool:
    for _code: String in EconomyOrderUtils.get_order_location_code_list():
        if _code == _skip_code:
            continue
        var _board: Dictionary = EconomyOrderUtils.generate_board(_code)
        var _slots: Array = _board.get(EconomyOrderConstants.BOARD_FIELD_SLOTS, [])
        if _slots.is_empty():
            continue
        var _result: Dictionary = EconomyOrderUtils.accept_order(
            _code, str((_slots[0] as Dictionary).get(EconomyOrderConstants.FIELD_ID, ""))
        )
        if bool(_result.get("ok", false)):
            return true
    return false


# 走玩家的路打开订单页：据点界面点「布告栏」，再切到「订单」页（这样才有真实主题和真实字号）
func _open_order_page(_location_code: String) -> EconomyBountyBoardInterface:
    var _enter = _mworld.location_enter_interface_node
    var _node = GlobalLocationData.get_location_node(_location_code)
    if _enter == null or _node == null:
        return null
    _enter.init(_node)
    _enter.show()
    _enter.bounty_button_node.pressed.emit()
    var _ui: EconomyBountyBoardInterface = _enter.bounty_board_interface_node
    if _ui == null:
        return null
    _ui.refresh()
    _ui.press_tab(EconomyBountyBoardInterface.TAB_ORDER)
    return _ui


func _make_soldier() -> Dictionary:
    return {
        "uid": SOLDIER_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
    }


func _set_money(_money: int) -> void :
    var _now: int = WSData.get_player_money()
    WSData.update_money(_money - _now, false)


# ------------------------------------------------------------------ 搭世界

func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "排版测试"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        return
    _mworld = _scene_res.instantiate()
    for _node_name: String in HIDE_BEFORE_TREE:
        var _node: Node = _mworld.get_node_or_null(_node_name)
        if _node != null and _node is CanvasItem:
            _node.visible = false
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()
    if _mworld.tip_node != null and is_instance_valid(_mworld.tip_node):
        _mworld.tip_node.hide()

    for _index in range(SOLDIER_COUNT):
        WSData.player_data.team.append(_make_soldier())
    WSData.refresh_wages()
    if _mworld.player_team_node != null:
        _mworld.player_team_node.refresh_team_info(true)

    WSData.system_counter = 10.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    _set_money(200000)
    EconomyTrackUtils.clear_all_targets()
    EconomyOrderUtils.clear_all_orders()
