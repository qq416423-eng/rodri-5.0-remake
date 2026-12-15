# 第十四轮 · 块 4: 追踪面板「货铺行」自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconShopTrackRowTest.tscn
#
# 驱动方式：真实的 WSData / 真实的据点数据 / 真实的货铺接口，
# 需要某种状态时直接构造货铺记录（钱箱、工钱起算日、待演出账），不靠跑天数模拟。
# 核对：
#   - 没有任何货铺时这一行不显示，面板也不显示
#   - 掌柜停工（钱箱不够付工钱）时显示一行，写「货铺·城名」，只有这一行也照样显示面板
#   - 待演出攒满 3 天时显示一行，写「货铺·城名」
#   - 文案改了内容指纹跟着变（收起时贴「新」）
#   - 收起时这一行跟着收起，窄条还是 48 高，不新增收起态小标
#   - 这一行插在派遣行后面（有派遣行时紧跟其后）
extends Node


const PANEL_SCENE = preload("res://tscn/game/interface/ws/EconomyTrackPanel.tscn")
const GOODS: String = "commodity_0001"

var _pass: int = 0
var _fail: int = 0
var _city: String = ""
var _panel: EconomyTrackPanel = null


func _ready() -> void :
    _setup()
    await _test_no_shop()
    await _test_stopped_row()
    await _test_pending_full_row()
    await _test_signature_changes()
    await _test_collapse_together()
    print("ECON_SHOP_TRACK_ROW_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 环境

func _setup() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()
    # 先给一份最小玩家数据，下面的杂货铺刷新会读钱包
    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])

    # 挑人口最多的杂货铺城，日预算够卖货
    var _candidate_list: Array = []
    for _code in EconomyPriceUtils.get_grocery_location_code_list():
        _candidate_list.append(str(_code))
    _candidate_list.sort_custom(func(_a: String, _b: String) -> bool:
        return int(CommonUtils.get_value(WSLocationData.get_city_data(_a), "population_total", 0)) \
                > int(CommonUtils.get_value(WSLocationData.get_city_data(_b), "population_total", 0))
    )
    _city = str(_candidate_list[0]) if not _candidate_list.is_empty() else ""
    _check("找到有杂货铺的城", _city != "", str(_candidate_list.size()))

    _panel = PANEL_SCENE.instantiate()
    add_child(_panel)
    await get_tree().process_frame


func _reset_state() -> void :
    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = 100.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    WSData.other_team_data = {}
    GlobalTempData.set_grocery_price_info(null)
    var _city_data: Dictionary = WSLocationData.get_city_data(_city)
    _city_data["goods_grocery"] = [{"item": {"uid": GOODS}, "count": 8}]
    EconomyTrackUtils.clear_all_targets()
    _panel.set_collapsed(false)
    _panel.refresh()


# 租一间店 + 雇掌柜，钱箱留够
func _open_shop() -> void :
    var _rent: Dictionary = EconomyShopUtils.rent(_city)
    _check("租下货铺", bool(_rent.get("ok", false)), str(_rent))
    EconomyShopUtils.deposit(_city, 20000)
    var _hire: Dictionary = EconomyShopUtils.hire_clerk(_city, 1)
    _check("雇下掌柜", bool(_hire.get("ok", false)), str(_hire))


# 直接构造货铺记录：钱箱、工钱起算日、待演出账
func _shop() -> Dictionary:
    return EconomyShopUtils.get_shop(_city)


func _set_cash(_amount: int) -> void :
    _shop()[EconomyShopConstants.FIELD_CASH] = _amount


func _set_wage_due() -> void :
    _shop()[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = \
            int(WSData.get_system_counter()) - TeamConfig.WAGES_INTERVAL_DAYS


func _set_pending_days(_days: int) -> void :
    var _list: Array = []
    var _today: int = int(WSData.get_system_counter())
    for _index in range(_days):
        _list.append({
            "day": _today - _days + 1 + _index,
            "goods_uid": GOODS,
            "unit_price": 100,
        })
    _shop()[EconomyShopConstants.FIELD_PENDING_SHOW] = _list


func _city_name() -> String:
    return WSLocationData.get_location_name(_city)


# 后端现在给的那一句（面板应该照着显示）
func _expected_text() -> String:
    var _lines: Array = []
    for _entry in EconomyShopUtils.get_track_lines():
        if _entry is Dictionary:
            _lines.append(str(_entry.get("text", "")))
    return "\n".join(_lines)


# ------------------------------------------------------------------ 1. 没有货铺

func _test_no_shop() -> void :
    _reset_state()

    _check("没有货铺时后端不给这一行", EconomyShopUtils.get_track_lines().is_empty(),
        str(EconomyShopUtils.get_track_lines()))
    _check("没有货铺时面板拿到的文案是空串", EconomyTrackPanel.get_shop_row_text() == "",
        EconomyTrackPanel.get_shop_row_text())

    _panel.refresh()
    await get_tree().process_frame
    _check("没有货铺时这一行不显示", not _panel.is_shop_row_visible())
    _check("没有货铺时这一行没有文字", _panel.get_shop_row_text_now() == "",
        _panel.get_shop_row_text_now())
    _check("没有目标也没有别的行时整块面板不显示", not _panel.panel_node.visible)


# ------------------------------------------------------------------ 2. 掌柜停工

func _test_stopped_row() -> void :
    _reset_state()
    _open_shop()
    _set_cash(0)
    _set_wage_due()
    _set_pending_days(0)

    var _text: String = EconomyTrackPanel.get_shop_row_text()
    print("  [文案] 停工：", _text)
    _check("停工时后端给了一行", _text != "", _text)
    _check("停工时文案照后端原样", _text == _expected_text(), _text)
    _check("停工时写「货铺·城名」", _text.contains("货铺·" + _city_name()), _text)
    _check("停工时写工钱 / 停工", _text.contains("工钱") and _text.contains("停工"), _text)

    _panel.refresh()
    await get_tree().process_frame
    _check("停工时这一行显示", _panel.is_shop_row_visible())
    _check("停工时这一行写的就是后端那一句", _panel.get_shop_row_text_now() == _text,
        _panel.get_shop_row_text_now())
    # 只有货铺一行、没有目标：面板也要显示（refresh() 的显示条件带上了这一行）
    _check("只有货铺一行时面板照样显示", _panel.panel_node.visible)
    _check("这一行不占目标行数", _panel.get_row_count() == 0, str(_panel.get_row_count()))


# ------------------------------------------------------------------ 3. 待演出攒满 3 天

func _test_pending_full_row() -> void :
    _reset_state()
    _open_shop()
    # 钱箱够付工钱，不算停工；待演出攒满 3 个日子
    _set_cash(20000)
    _set_wage_due()
    _set_pending_days(EconomyShopConstants.PENDING_SHOW_MAX_DAYS)

    var _text: String = EconomyTrackPanel.get_shop_row_text()
    print("  [文案] 攒满 3 天：", _text)
    # 返工后开张不再攒待演出账，这一行只留「掌柜停工」
    _check("攒满 3 天时后端不给这一行", _text == "", _text)

    _panel.refresh()
    await get_tree().process_frame
    _check("攒满 3 天时这一行不显示", not _panel.is_shop_row_visible(),
        _panel.get_shop_row_text_now())

    # 攒不到 3 天：后端不给这一行时面板也不显示
    # （这个副本的后端平时还会报第一家，块 1b 改成平时返回空以后就走「不显示」那一支）
    _set_pending_days(EconomyShopConstants.PENDING_SHOW_MAX_DAYS - 1)
    _panel.refresh()
    await get_tree().process_frame
    if EconomyShopUtils.get_track_lines().is_empty():
        _check("攒不到 3 天时这一行不显示", not _panel.is_shop_row_visible(),
            _panel.get_shop_row_text_now())
    else:
        _check("攒不到 3 天时面板照后端原样（这个副本平时还报第一家）",
            _panel.get_shop_row_text_now() == _expected_text(), _panel.get_shop_row_text_now())


# ------------------------------------------------------------------ 4. 内容指纹跟着文案变

func _test_signature_changes() -> void :
    _reset_state()
    _open_shop()
    # 先摆成停工
    _set_cash(0)
    _set_wage_due()
    _set_pending_days(0)
    _panel.refresh()
    var _stop_text: String = _panel.get_shop_row_text_now()
    var _stop_signature: String = _panel._content_signature()
    _check("停工文案进了内容指纹", _stop_signature.contains(_stop_text), _stop_signature)

    # 收起，记下当时的指纹
    _panel.set_collapsed(true)
    await get_tree().process_frame
    _check("刚收起时没有「新」", not _panel.is_new_tag_visible())

    # 文案换成「攒满 3 天」
    _set_cash(20000)
    _set_pending_days(EconomyShopConstants.PENDING_SHOW_MAX_DAYS)
    _panel.refresh()
    await get_tree().process_frame
    var _pending_text: String = _panel.get_shop_row_text_now()
    var _pending_signature: String = _panel._content_signature()
    _check("停工那一行没了（返工后只留停工）", _pending_text == "",
        _stop_text + " / " + _pending_text)
    _check("改了文案内容指纹就变", _stop_signature != _pending_signature,
        _stop_signature + " / " + _pending_signature)
    _check("收起期间文案变了贴「新」", _panel.is_new_tag_visible())
    _check("贴「新」也不自动弹开", _panel.is_collapsed())

    _panel.set_collapsed(false)
    await get_tree().process_frame
    _check("展开后「新」消掉", not _panel.is_new_tag_visible())


# ------------------------------------------------------------------ 5. 收起时一起收起

func _test_collapse_together() -> void :
    _reset_state()
    _open_shop()
    _set_cash(0)
    _set_wage_due()
    _set_pending_days(0)
    EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_DEBUG,
        EconomyTrackConstants.FIELD_TITLE: "送粮",
        EconomyTrackConstants.FIELD_LOCATION_CODE: _city,
        EconomyTrackConstants.FIELD_DUE_DAY: int(WSData.get_system_counter()) + 10,
        EconomyTrackConstants.FIELD_DETAIL: "详情：送粮",
    })
    _panel.refresh()
    await get_tree().process_frame
    _check("展开时这一行显示", _panel.is_shop_row_visible())

    # 这一行排在派遣行后面（这个副本里没有派遣行，接在寄售行后面）
    var _shop_row: Label = _panel.get_shop_row_node()
    var _dispatch_row: Label = _panel.get_dispatch_row_node()
    var _consign_row: Label = _panel.get_node("Panel/Margin/VBox/ConsignRow")
    _check("这一行排在寄售行后面", _shop_row.get_index() > _consign_row.get_index(),
        str(_shop_row.get_index()) + " / " + str(_consign_row.get_index()))
    if _dispatch_row != null and is_instance_valid(_dispatch_row):
        _check("有派遣行时这一行紧跟其后", _shop_row.get_index() == _dispatch_row.get_index() + 1,
            str(_shop_row.get_index()) + " / " + str(_dispatch_row.get_index()))
    else:
        _check("没有派遣行时接在寄售行后面", _shop_row.get_index() == _consign_row.get_index() + 1,
            str(_shop_row.get_index()) + " / " + str(_consign_row.get_index()))

    _panel.set_collapsed(true)
    await get_tree().process_frame
    _check("收起后这一行跟着收起", not _panel.is_shop_row_visible())
    _check("收起后窄条还是 48 高", _panel.panel_node.size.y <= 48.0, str(_panel.panel_node.size))
    _check("收起后窄条还是 472 宽", absf(_panel.panel_node.size.x - 472.0) <= 1.0,
        str(_panel.panel_node.size.x))
    _check("收起态没有多出别的小标", not _panel.is_new_tag_visible() and _panel.get_row_count() == 1)

    _panel.set_collapsed(false)
    await get_tree().process_frame
    _check("展开后这一行又显示", _panel.is_shop_row_visible())
    _check("展开后这一行文字还在", _panel.get_shop_row_text_now().contains("货铺·" + _city_name()),
        _panel.get_shop_row_text_now())

    # 版面：面板不超出视口，不把行挤掉
    var _rect: Rect2 = _panel.panel_node.get_global_rect()
    var _viewport: Vector2 = get_viewport().get_visible_rect().size
    print("  [版面] 视口 ", _viewport, " 面板 ", _rect, " 这一行 ", _shop_row.get_global_rect())
    _check("面板顶边没出视口", _rect.position.y >= -1.0, str(_rect))
    _check("面板底边没出视口", _rect.end.y <= _viewport.y + 1.0, str(_rect))
    _check("这一行在面板里面", _rect.encloses(_shop_row.get_global_rect()),
        str(_rect) + " / " + str(_shop_row.get_global_rect()))
