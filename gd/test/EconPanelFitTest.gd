# 经营支柱 第三轮: 界面文本放不下检查（按真实容器量）
#
# EconTextFitTest 只管对话（选项 240 宽、正文 3 行）。这个测试把第二轮加的界面
# 在真实大世界里打开，按每个标签 / 富文本 / 按钮自己的容器量一遍：
#   - 自动换行的标签：折出来的行数比能显示的行数多 → 被裁
#   - 富文本：内容高度超过框高 → 被裁
#   - 单行且开了裁剪 / 省略号的标签、按钮：文字宽度超过可用宽度 → 被截
# 面板宽度的量法沿用 EconTextFitTest 的实拍校准（量出来的宽度 × 0.87）。
#
# 跑法（要虚拟显示）：
#   ECON_SHOT_DIR=/tmp/econ_panel_fit LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe \
#   GODOT_SILENCE_ROOT_WARNING=1 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path . res://tscn/test/EconPanelFitTest.tscn
extends Control

const INCOME_DETAIL_MASK = preload("res://tscn/game/interface/ws/IncomeDetailMaskInterface.tscn")
const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]
# 实拍校准：标签量出来的最小宽度比实际渲染宽约 15%
const WIDTH_CALIBRATION: float = 0.87

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _location_code: String = ""
var _fief_code: String = ""
var _out_dir: String = "/tmp/econ_panel_fit"
var _delay: float = 0.4


func _ready() -> void :
    get_window().size = Vector2i(1408, 704)
    var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _env_dir != "":
        _out_dir = _env_dir
    DirAccess.make_dir_recursive_absolute(_out_dir)
    var _env_delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
    if _env_delay > 0.0:
        _delay = _env_delay

    await _setup_world()
    if _mworld == null or _location_code == "":
        print("ECON_PANEL_FIT 失败：大地图或据点没起来")
        get_tree().quit(1)
        return

    await _test_track_panel()
    await _test_location_enter()
    await _test_bounty_board()
    await _test_market()
    await _test_ledger()
    await _test_price_signs()
    await _test_village_gift()
    # 行商小结面板玩家版不弹（改走原版消息框），这里不量

    print("ECON_PANEL_FIT_TEST pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
    else:
        _fail += 1
        print("PANELFIT 失败 ", _name, " ", _detail)


# ------------------------------------------------------------------ 量单个控件

# 标签真正需要多宽：临时关掉裁剪和省略号，读最小宽度
func _needed_width(_label: Label, _text: String) -> float:
    var _old_text: String = _label.text
    var _old_overrun: int = _label.text_overrun_behavior
    var _old_clip: bool = _label.clip_text
    _label.text = _text
    _label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
    _label.clip_text = false
    var _width: float = _label.get_minimum_size().x * WIDTH_CALIBRATION
    _label.text = _old_text
    _label.text_overrun_behavior = _old_overrun
    _label.clip_text = _old_clip
    return _width


func _check_label(_label: Label, _path: String) -> void :
    var _text: String = _label.text
    if _text.strip_edges() == "":
        return
    if _label.autowrap_mode != TextServer.AUTOWRAP_OFF:
        var _lines: int = _label.get_line_count()
        var _visible: int = _label.get_visible_line_count()
        if _visible <= 0:
            return
        _check("换行放得下 " + _path, _lines <= _visible,
            "折 %d 行只显示 %d 行 「%s」" % [_lines, _visible, _text])
        return
    if not _label.clip_text and _label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
        return
    var _need: float = _needed_width(_label, _text)
    _check("单行放得下 " + _path, _need <= _label.size.x + 1.0,
        "要 %.0f 宽只有 %.0f 「%s」" % [_need, _label.size.x, _text])


func _check_rich(_rich: RichTextLabel, _path: String) -> void :
    if _rich.text.strip_edges() == "":
        return
    var _height: float = _rich.get_content_height()
    _check("富文本放得下 " + _path, _height <= _rich.size.y + 1.0,
        "内容高 %.0f 框高 %.0f 「%s」" % [_height, _rich.size.y, _rich.text])


func _check_button(_button: Button, _path: String) -> void :
    if _button.text.strip_edges() == "":
        return
    _check("按钮放得下 " + _path, _button.get_minimum_size().x * WIDTH_CALIBRATION <= _button.size.x + 1.0,
        "要 %.0f 宽只有 %.0f 「%s」" % [_button.get_minimum_size().x * WIDTH_CALIBRATION, _button.size.x, _button.text])


func _walk(_node: Node, _path: String) -> void :
    if _node == null or not is_instance_valid(_node):
        return
    for _child in _node.get_children():
        if not (_child is Control) or not _child.is_visible_in_tree():
            continue
        var _p: String = _path + "/" + str(_child.name)
        if _child is Label:
            _check_label(_child, _p)
        elif _child is RichTextLabel:
            _check_rich(_child, _p)
        elif _child is Button:
            _check_button(_child, _p)
        _walk(_child, _p)


# 谁压在它上面：别的可见控件的中心落在它的矩形里（排除它自己的子树和祖先）
func _report_cover(_control: Control, _label: String) -> void :
    if _control == null:
        return
    var _rect: Rect2 = _control.get_global_rect()
    for _node in get_tree().root.find_children("*", "Control", true, false):
        var _other := _node as Control
        if _other == null or _other == _control or not _other.is_visible_in_tree():
            continue
        if _control.is_ancestor_of(_other) or _other.is_ancestor_of(_control):
            continue
        if _rect.has_point(_other.get_global_rect().get_center()):
            print("PANELFIT 遮挡 ", _label, " ", _control.get_global_rect(), " 被 ", _other.get_path(), " ", _other.get_global_rect(), " 压住中心")


func _wait(_seconds: float = -1.0) -> void :
    await get_tree().create_timer(_delay if _seconds < 0.0 else _seconds, true).timeout
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw


func _shot(_name: String) -> void :
    await _wait()
    if DisplayServer.get_name() == "headless":
        return
    var _image: Image = get_viewport().get_texture().get_image()
    _image.save_png(_out_dir + "/" + _name + ".png")
    print("PANELFIT saved=", _out_dir + "/" + _name + ".png")


# ------------------------------------------------------------------ 各个界面

func _test_track_panel() -> void :
    var _panel = _mworld._econ_track_panel_node
    if _panel == null:
        _check("找得到追踪面板", false)
        return
    EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_BOUNTY,
        EconomyTrackConstants.FIELD_TITLE: "击败盗贼团",
        EconomyTrackConstants.FIELD_TEAM_CODE: "probe_team",
        EconomyTrackConstants.FIELD_DUE_DAY: int(WSData.get_system_counter()) + 30,
        EconomyTrackConstants.FIELD_DETAIL: "悬赏目标，赏金 1200 德里。",
    })
    _panel.refresh()
    await _shot("30_track_panel")
    _walk(_panel, "追踪面板")


func _test_location_enter() -> void :
    var _enter = _mworld.location_enter_interface_node
    var _location_node = GlobalLocationData.get_location_node(_location_code)
    if _location_node == null:
        _check("找得到据点节点", false)
        return
    _enter.init(_location_node)
    _enter.show()
    await _shot("31_location_enter")
    _report_cover(_enter.bounty_button_node, "布告栏按钮")
    _report_cover(_enter.market_button_node, "行情按钮")
    _walk(_enter, "据点界面")

func _test_bounty_board() -> void :
    var _enter = _mworld.location_enter_interface_node
    _enter.bounty_button_node.pressed.emit()
    await _shot("32_bounty_board")
    _walk(_enter.bounty_board_interface_node, "布告栏")


func _test_market() -> void :
    var _enter = _mworld.location_enter_interface_node
    _enter.bounty_board_interface_node.hide()
    _enter.market_button_node.custom_pressed.emit()
    if EconomyIntelUtils.get_intel_list().is_empty():
        _enter.market_interface_node.refresh_with_intel(_make_sample_intel())
    await _shot("33_market")
    _walk(_enter.market_interface_node, "行情面板")
    _enter.market_interface_node.close_panel()


func _test_ledger() -> void :
    var _host: Node = _mworld.get_node_or_null("CanvasLayer/InterfaceRoot/PlayerRelInfoInterfaceRoot")
    if _host == null:
        _check("找得到账本挂点", false)
        return
    var _mask: = INCOME_DETAIL_MASK.instantiate()
    _host.add_child(_mask)
    _mask.init()
    await _shot("34_ledger")
    _walk(_mask, "账本")
    _mask.queue_free()
    await get_tree().process_frame


func _test_price_signs() -> void :
    var _uid_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(_location_code)
    if _uid_list.is_empty():
        return
    var _goods: Array = []
    for _index in range(mini(_uid_list.size(), 2)):
        _goods.append({"item": {"uid": str(_uid_list[_index])}, "count": 5})
    WSData.player_data.goods = _goods
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        EconomyIntelUtils.mark_market_known(_code)
    var _sign_root = _mworld._econ_price_sign_root_node
    _sign_root.refresh()
    await _shot("35_price_signs")
    _walk(_sign_root, "价牌")


# 匀粮按钮（第四轮）：只在村庄显示，摆在布告栏按钮正上方，两者不许叠在一起
func _test_village_gift() -> void :
    var _enter = _mworld.location_enter_interface_node
    if _enter == null:
        _check("找得到据点界面", false)
        return
    if _enter.gift_button_node == null:
        _check("据点界面建了匀粮按钮", false)
        return
    _check("城里不显示匀粮按钮", not _enter.gift_button_node.is_visible_in_tree())

    var _village_code: String = ""
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _village_code = _code
            break
    var _village_node = GlobalLocationData.get_location_node(_village_code)
    if not (_village_node is MWLocationVillage):
        _check("找得到村庄节点", false, _village_code)
        return
    _enter.init(_village_node)
    _enter.show()
    await _shot("36_village_enter")

    var _gift: CommonButton = _enter.gift_button_node
    _check("村里显示匀粮按钮", _gift.is_visible_in_tree())
    _check("匀粮按钮有字", _gift.content == EconomyDistressConstants.BTN_GIFT, str(_gift.content))
    _check("匀粮按钮字露出来了", _gift.name_node != null and _gift.name_node.is_visible_in_tree())

    var _gift_rect: Rect2 = _gift.get_global_rect()
    var _bounty_rect: Rect2 = _enter.bounty_button_node.get_global_rect()
    _check("匀粮按钮在布告栏正上方", _gift_rect.end.y <= _bounty_rect.position.y,
        str(_gift_rect) + " vs " + str(_bounty_rect))
    _check("匀粮按钮不压布告栏", not _gift_rect.intersects(_bounty_rect))
    _check("匀粮按钮同列", absf(_gift_rect.get_center().x - _bounty_rect.get_center().x) <= 1.0,
        str(_gift_rect.get_center().x) + " vs " + str(_bounty_rect.get_center().x))
    var _screen: Rect2 = Rect2(Vector2.ZERO, Vector2(get_window().size))
    _check("匀粮按钮在屏幕内", _screen.encloses(_gift_rect), str(_gift_rect) + " 屏幕 " + str(_screen))
    _report_cover(_gift, "匀粮按钮")
    _walk(_enter, "据点界面(村庄)")

    # 再开回城市，按钮必须收起来（村庄专用的东西不能漏到城里）
    var _city_node = GlobalLocationData.get_location_node(_location_code)
    if _city_node != null:
        _enter.init(_city_node)
        _check("切回城里匀粮按钮收起", not _gift.is_visible_in_tree())

# ------------------------------------------------------------------ 搭世界

func _make_sample_intel() -> Array :
    var _goods_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(_location_code)
    var _uid_a: String = str(_goods_list[0]) if _goods_list.size() > 0 else "commodity_0001"
    var _uid_b: String = str(_goods_list[1]) if _goods_list.size() > 1 else _uid_a
    WSData.player_data.goods = [
        {"item": {"uid": _uid_a}, "count": 3},
        {"item": {"uid": _uid_b}, "count": 2},
    ]
    var _today: int = int(WSData.get_system_counter())
    var _other_code: String = ""
    for _code: String in EconomyPriceUtils.get_grocery_location_code_list():
        if _code != _location_code:
            _other_code = _code
            break
    return [
        {"kind": "sell", "location_code": _other_code, "commodity_uid": _uid_a, "price": 180, "hint": "", "day": _today - 2},
        {"kind": "sell", "location_code": _location_code, "commodity_uid": _uid_b, "price": 95, "hint": "", "day": _today - 15},
        {"kind": "buy", "location_code": _other_code, "commodity_uid": _uid_b, "price": 42, "hint": "", "day": _today - 4},
        {"kind": "dir", "location_code": _location_code, "commodity_uid": _uid_a, "price": -1, "hint": "贵", "day": _today - 1},
        {"kind": "dir", "location_code": _other_code, "commodity_uid": _uid_b, "price": -1, "hint": "贱", "day": _today - 25},
    ]


func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        print("ECON_PANEL_FIT 失败：MWorldScene.tscn 加载不了")
        return
    _mworld = _scene_res.instantiate()
    for _node_name: String in HIDE_BEFORE_TREE:
        var _node: Node = _mworld.get_node_or_null(_node_name)
        if _node is CanvasItem:
            _node.visible = false

    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if _location_code == "" and EconomyPriceUtils.has_grocery(_code) \
                and not EconomyPriceUtils.get_local_specialty_uid_list(_code).is_empty():
            _location_code = _code
        if _fief_code == "" and int(WSLocationData.city_data[_code].get("population_total", 0)) > 0:
            _fief_code = _code
    if _location_code == "":
        print("ECON_PANEL_FIT 失败：没找到有杂货铺和特产的城市")
        return

    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["fief_info"] = [_fief_code]

    WSData.system_counter = 7.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    GlobalTempData.set_current_location_code(_location_code)
    var _money_now: int = WSData.get_player_money()
    if _money_now < 200000:
        WSData.update_money(200000 - _money_now, false)

    EconomyUtils.record_income(6600, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(300, EconomyConstants.CATEGORY_WAGE)
    EconomyUtils.record_spend(1200, EconomyConstants.CATEGORY_BUILD)
    EconomyUtils.record_income(240, EconomyConstants.CATEGORY_STALL)
    WSData.system_counter = 20.0
    EconomyUtils.close_period_if_needed()
    WSData.system_counter = 27.0
    EconomyUtils.record_income(3300, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(180, EconomyConstants.CATEGORY_STALL)
