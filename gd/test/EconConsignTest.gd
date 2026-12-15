# 经营支柱 3b: 商队寄售自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-r2-b3b \
#     res://tscn/test/EconConsignTest.tscn
#
# 用真实的 WSData、真实的据点数据（WSLocationData.init_data() + 真实货架刷新）、
# 真实的商品表和真实的原版计价函数，不用假字典代替游戏数据。
# 覆盖：托货扣背包、每队一批、件数上限 10、勒索过的不给托、没有货不给托、
#       未到期不结算、到期按当日价结算并抽三成、钱进账、货写进该城货架、
#       存档（JSON）读回来还在。
extends Node

const CITY: String = "MWCity0001"
const GOODS: String = "commodity_0001"
const CONVOY_UID: String = "test_convoy_0001"

var _pass: int = 0
var _fail: int = 0


func _ready() -> void :
    _setup()
    _test_no_goods()
    _test_consign_deducts_backpack()
    _test_max_units_per_convoy()
    _test_one_batch_per_convoy()
    _test_extorted_convoy_refused()
    _test_not_due_yet()
    _test_settle_on_due_day()
    _test_convoy_destroyed()
    _test_save_roundtrip()
    _test_dialogue_forwarders()
    print("ECON_CONSIGN_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


func _setup() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    # 让每个据点的货架按真实规则刷新出来（进据点时就是这么刷的）
    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])
    _check("据点数据是真实的", WSLocationData.city_data.size() > 10, "实际 " + str(WSLocationData.city_data.size()))
    _check("测试据点有杂货铺", EconomyPriceUtils.has_grocery(CITY))


# 一个干净的开局状态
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
    WSData.other_team_data = {}
    GlobalTempData.b_team_dialogue_info = {}
    GlobalTempData.set_current_location_code("")
    GlobalTempData.set_grocery_price_info(null)


# 野外这支商队：目的地是 CITY，默认没被勒索过
func _make_convoy(_uid: String, _target: String, _extorted: bool = false) -> void :
    var _json: Dictionary = {
        "uid": _uid,
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY,
        "origin_location_code": "MWCity0002",
        "target_location_code": _target,
        "team": [],
        "money": 1000,
    }
    if _extorted:
        _json[MWTeamConstants.TEAM_EVENT_LOG_FIELD_ENUM.WAS_EXTORTED_BY_PLAYER] = true
    WSData.other_team_data[_uid] = _json
    # 对话上下文：真实游戏里由 DialogueInterface 填，这里照同样的字段填
    GlobalTempData.b_team_dialogue_info = {"uid": _uid, "target_location_code": _target}


func _set_goods(_uid: String, _count: int) -> void :
    WSData.player_data["goods"] = [{"item": {"uid": _uid}, "count": _count}]


func _goods_count(_uid: String) -> int:
    return LocationUtils.get_goods_count(WSData.get_player_goods(), _uid)


func _shelf_count(_location_code: String, _uid: String) -> int:
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    return LocationUtils.get_goods_count(_city_data.get("goods_grocery", []), _uid)


func _count_messages(_keyword: String) -> int:
    var _count: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains(_keyword):
            _count += 1
    return _count


# 1. 背包里没有货：不给托，选项也不显示
func _test_no_goods() -> void :
    _reset_state(1000, 0.0)
    _make_convoy(CONVOY_UID, CITY)
    _check("背包没货时选项不显示", not EconomyConsignUtils.can_consign_from_dialogue())
    var _result: Dictionary = EconomyConsignUtils.consign_from_dialogue()
    _check("背包没货时托不了", not bool(_result.get("ok", false)), str(_result))
    _check("背包没货时没有寄售记录", EconomyConsignUtils.get_consignment_list().is_empty())


# 2. 托货扣背包，记录字段齐全
func _test_consign_deducts_backpack() -> void :
    _reset_state(1000, 6.0)
    _make_convoy(CONVOY_UID, CITY)
    _set_goods(GOODS, 5)

    _check("有货时选项显示", EconomyConsignUtils.can_consign_from_dialogue())
    var _option_text: String = EconomyConsignUtils.get_option_text()
    _check("选项文字写清件数、货名、城名、天数、抽三成",
        _option_text.contains("5 件") and _option_text.contains("铁矿石")
        and _option_text.contains("约 3 天") and _option_text.contains("抽三成"), _option_text)

    var _result: Dictionary = EconomyConsignUtils.consign_from_dialogue()
    _check("托货成功", bool(_result.get("ok", false)), str(_result))
    _check("返回件数 5", int(_result.get("count", 0)) == 5, str(_result))
    _check("返回目的地城", str(_result.get("location_code", "")) == CITY, str(_result))
    _check("返回预计到达日 6+3=9", int(_result.get("arrive_day", 0)) == 9, str(_result))
    _check("货从背包里扣掉了", _goods_count(GOODS) == 0, "实际 " + str(_goods_count(GOODS)))

    var _list: Array = EconomyConsignUtils.get_consignment_list()
    _check("有一条没结算的寄售", _list.size() == 1, str(_list))
    if _list.size() == 1:
        var _record: Dictionary = _list[0]
        _check("记录有 id", StringUtils.is_not_empty(str(_record.get("id", ""))))
        _check("记录有 team_uid", str(_record.get("team_uid", "")) == CONVOY_UID)
        _check("记录有 location_code", str(_record.get("location_code", "")) == CITY)
        _check("记录有 commodity_uid", str(_record.get("commodity_uid", "")) == GOODS)
        _check("记录有 count", int(_record.get("count", 0)) == 5)
        _check("记录有 start_day", int(_record.get("start_day", -1)) == 6)
        _check("记录有 arrive_day", int(_record.get("arrive_day", -1)) == 9)
        _check("记录有 cut 字段（还没结算所以是 0）", int(_record.get("cut", -1)) == 0)

    _check("托完以后选项不再显示", not EconomyConsignUtils.can_consign_from_dialogue())


# 3. 一次最多 10 件
func _test_max_units_per_convoy() -> void :
    _reset_state(1000, 0.0)
    _make_convoy("test_convoy_0002", CITY)
    _set_goods(GOODS, 25)

    var _result: Dictionary = EconomyConsignUtils.consign_from_dialogue()
    _check("25 件只托 10 件", int(_result.get("count", 0)) == 10, str(_result))
    _check("背包剩 15 件", _goods_count(GOODS) == 15, "实际 " + str(_goods_count(GOODS)))
    var _list: Array = EconomyConsignUtils.get_consignment_list()
    _check("记录里是 10 件", _list.size() == 1 and int(_list[0].get("count", 0)) == 10, str(_list))


# 4. 同一支商队只托一批
func _test_one_batch_per_convoy() -> void :
    _reset_state(1000, 0.0)
    _make_convoy("test_convoy_0003", CITY)
    _set_goods(GOODS, 20)
    var _first: Dictionary = EconomyConsignUtils.consign_from_dialogue()
    _check("第一批托成功", bool(_first.get("ok", false)), str(_first))

    var _second: Dictionary = EconomyConsignUtils.consign_from_dialogue()
    _check("同一支商队不给托第二批", not bool(_second.get("ok", false)), str(_second))
    _check("第二批被拒的原因", str(_second.get("reason", "")) == "already_consigned", str(_second))
    _check("背包只扣了第一批的 10 件", _goods_count(GOODS) == 10, "实际 " + str(_goods_count(GOODS)))


# 5. 勒索过的商队不给托
func _test_extorted_convoy_refused() -> void :
    _reset_state(1000, 0.0)
    _make_convoy("test_convoy_0004", CITY, true)
    _set_goods(GOODS, 5)

    _check("勒索过的商队选项不显示", not EconomyConsignUtils.can_consign_from_dialogue())
    var _result: Dictionary = EconomyConsignUtils.consign_from_dialogue()
    _check("勒索过的商队不给托", not bool(_result.get("ok", false)), str(_result))
    _check("被拒原因是勒索过", str(_result.get("reason", "")) == "was_extorted", str(_result))
    _check("被拒时货还在背包里", _goods_count(GOODS) == 5, "实际 " + str(_goods_count(GOODS)))


# 6. 没到到达日不结算
func _test_not_due_yet() -> void :
    _reset_state(1000, 6.0)
    _make_convoy("test_convoy_0005", CITY)
    _set_goods(GOODS, 5)
    EconomyConsignUtils.consign_from_dialogue()
    var _money_before: int = WSData.get_player_money()

    WSData.system_counter = 8.0
    EconomyConsignUtils.on_day_pass()
    _check("差一天不结算：记录还在", EconomyConsignUtils.get_consignment_list().size() == 1)
    _check("差一天不结算：钱不变", WSData.get_player_money() == _money_before, "实际 " + str(WSData.get_player_money()))


# 7. 到期按当日价结算、抽三成、钱进账、货写进货架
func _test_settle_on_due_day() -> void :
    _reset_state(1000, 6.0)
    _make_convoy("test_convoy_0006", CITY)
    _set_goods(GOODS, 5)
    EconomyConsignUtils.consign_from_dialogue()
    var _money_before: int = WSData.get_player_money()
    var _shelf_before: int = _shelf_count(CITY, GOODS)
    var _ratio_before: float = EconomyPriceUtils.get_location_price_ratio(CITY, GOODS, 0)

    # 按结算前那一刻的当日价，把期望值算出来（用的是同一组原版函数）
    var _expected_gross: int = 0
    for _index in range(5):
        _expected_gross += EconomyPriceUtils.get_sell_unit_price(
            GOODS, EconomyPriceUtils.get_location_price_ratio(CITY, GOODS, _index)
        )
    var _expected_cut: int = int(floor(float(_expected_gross) * EconomyConsignUtils.CUT_RATIO))
    var _expected_gain: int = _expected_gross - _expected_cut
    _check("期望卖价大于 0", _expected_gross > 0, str(_expected_gross))

    var _message_before: int = _count_messages("商队抽走")
    WSData.system_counter = 9.0
    EconomyConsignUtils.on_day_pass()

    _check("到期后记录清掉（不再算未结算）", EconomyConsignUtils.get_consignment_list().is_empty())
    _check("钱按七成进账", WSData.get_player_money() == _money_before + _expected_gain,
        "实际 " + str(WSData.get_player_money() - _money_before) + " 期望 " + str(_expected_gain))
    _check("抽成正好三成", _expected_cut == int(floor(float(_expected_gross) * 0.3)), str(_expected_cut))
    _check("货写进该城货架", _shelf_count(CITY, GOODS) == _shelf_before + 5,
        "之前 " + str(_shelf_before) + " 之后 " + str(_shelf_count(CITY, GOODS)))
    _check("货架变多以后卖价被压低（原版压价规则生效）",
        EconomyPriceUtils.get_location_price_ratio(CITY, GOODS, 0) < _ratio_before,
        "之前 " + str(_ratio_before) + " 之后 " + str(EconomyPriceUtils.get_location_price_ratio(CITY, GOODS, 0)))
    _check("结算发了一条消息", _count_messages("商队抽走") == _message_before + 1)
    _check("账本记进「货摊收入」那一行", int(EconomyUtils.get_current().get(EconomyConstants.CATEGORY_STALL, 0)) == _expected_gain,
        str(EconomyUtils.get_current()))

    var _all: Array = WSData.economy_data["consignments"]
    _check("结算过的记录留着，cut 写进去了", _all.size() == 1 and int(_all[0].get("cut", -1)) == _expected_cut, str(_all))
    _check("结算过的记录标了结算日", int(_all[0].get(EconomyConsignUtils.FIELD_SETTLED_DAY, -1)) == 9, str(_all))



# 8. 商队半路被打掉：到日不给钱、不写货架、发一条丢货消息；托运当天追踪面板版本号要变
func _test_convoy_destroyed() -> void :
    _reset_state(1000, 6.0)
    _make_convoy("test_convoy_0007", CITY)
    _set_goods(GOODS, 5)
    var _revision_before: int = EconomyTrackUtils.get_revision()
    EconomyConsignUtils.consign_from_dialogue()
    _check("托运成功：追踪面板版本号变了（当天就多出寄售行）",
        EconomyTrackUtils.get_revision() != _revision_before,
        "托运前 " + str(_revision_before) + " 托运后 " + str(EconomyTrackUtils.get_revision()))
    var _money_before: int = WSData.get_player_money()
    var _shelf_before: int = _shelf_count(CITY, GOODS)

    # 别的队伍被打掉不影响；这支商队被打掉才标丢货
    EconomyConsignUtils.mark_convoy_destroyed(["some_other_team"])
    _check("别的队伍被打掉：记录不受影响", EconomyConsignUtils.get_consignment_list().size() == 1)
    EconomyConsignUtils.mark_convoy_destroyed(["test_convoy_0007"])
    _check("商队被打掉：记录还在（还没到日）", EconomyConsignUtils.get_consignment_list().size() == 1)

    var _message_before: int = _count_messages("丢了")
    WSData.system_counter = 9.0
    EconomyConsignUtils.on_day_pass()
    _check("被打掉后到日：记录清掉", EconomyConsignUtils.get_consignment_list().is_empty())
    _check("被打掉后到日：一分钱不给", WSData.get_player_money() == _money_before,
        "实际 " + str(WSData.get_player_money() - _money_before))
    _check("被打掉后到日：货不写进货架", _shelf_count(CITY, GOODS) == _shelf_before)
    _check("被打掉后到日：发一条丢货消息", _count_messages("丢了") == _message_before + 1,
        "实际 " + str(_count_messages("丢了") - _message_before))

    # 已结算的记录不会被后来的通知改掉
    _reset_state(1000, 6.0)
    _make_convoy("test_convoy_0008", CITY)
    _set_goods(GOODS, 5)
    EconomyConsignUtils.consign_from_dialogue()
    WSData.system_counter = 9.0
    EconomyConsignUtils.on_day_pass()
    var _money_after_settle: int = WSData.get_player_money()
    EconomyConsignUtils.mark_convoy_destroyed(["test_convoy_0008"])
    WSData.system_counter = 10.0
    EconomyConsignUtils.on_day_pass()
    _check("已结算的记录不受影响：钱不变", WSData.get_player_money() == _money_after_settle)

# 8. 存档（JSON）读回来寄售还在
func _test_save_roundtrip() -> void :
    _reset_state(1000, 3.0)
    _make_convoy("test_convoy_0007", CITY)
    _set_goods(GOODS, 4)
    EconomyConsignUtils.consign_from_dialogue()

    # 存档是 JSON：整数会变成小数，读回来要照样能用
    var _economy_json: Dictionary = JSON.parse_string(JSON.stringify(WSData.economy_data))
    WSData.economy_data = {}
    _check("清空后没有寄售", EconomyConsignUtils.get_consignment_list().is_empty())

    WSData.economy_data = _economy_json
    var _list: Array = EconomyConsignUtils.get_consignment_list()
    _check("读回来寄售还在", _list.size() == 1, str(_list))
    if _list.size() == 1:
        _check("读回来件数对", int(_list[0].get("count", 0)) == 4, str(_list))
        _check("读回来到达日对", int(_list[0].get("arrive_day", 0)) == 6, str(_list))

    # 读回来以后照样能到期结算
    var _money_before: int = WSData.get_player_money()
    WSData.system_counter = 6.0
    EconomyConsignUtils.on_day_pass()
    _check("读回来以后到期照样结算", WSData.get_player_money() > _money_before,
        "现金 " + str(WSData.get_player_money()))


# 9. 对话入口：DialogueCustomUtils 里那几个转发函数能调到（对话分发只认这个类）
func _test_dialogue_forwarders() -> void :
    _reset_state(1000, 2.0)
    _make_convoy("test_convoy_0008", CITY)
    _set_goods(GOODS, 3)

    _check("转发：能不能托", DialogueCustomUtils.can_consign_from_dialogue())
    var _text: String = DialogueCustomUtils.consign_option_text()
    _check("转发：选项文字非空且写了抽三成", _text.contains("抽三成") and _text.contains("3 件"), _text)

    DialogueCustomUtils.consign_from_dialogue()
    var _result_text: String = DialogueCustomUtils.consign_result_text()
    _check("转发：托完以后那行字非空", StringUtils.is_not_empty(_result_text), _result_text)
    _check("转发：托完以后那行字写了抽三成", _result_text.contains("抽三成"), _result_text)
    _check("转发：货扣掉了", _goods_count(GOODS) == 0, "实际 " + str(_goods_count(GOODS)))
    _check("转发：记了一条寄售", EconomyConsignUtils.get_consignment_list().size() == 1)
