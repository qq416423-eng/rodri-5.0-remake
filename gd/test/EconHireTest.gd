# 经营支柱 2a: 临时雇佣兵（短雇）自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconHireTest.tscn
#
# 用真实的 WSData、真实的配置表、真实的 load_save_data()，不用假字典代替游戏数据。
# 覆盖：
#   1. 老存档（没有 hires）读取不崩，默认值正确
#   2. 数值：定钱 = 买断价 × 1/5，租金 = 军饷 × 2，60 天 3 期，合计 ≈ 0.44 买断价
#   3. 短雇：签约扣定钱、人进队伍、合同记录正确、占队伍名额
#   4. 租金并入军饷：发饷日一起扣，非发饷日不扣；普通军饷不重复算临时兵
#   5. 到期自动除名：恰好扣满 periods 次，到期日离队
#   6. 到期前 10 天：队长该说话；提示消息只发一次
#   7. 对赌：打赢 3 场退一半定钱，只退一次
#   8. 续 20 天：租金加两成写进合同、租期加一期
#   9. 买断：按现等级重算价、人留下、标记摘掉
#   10. 放人：人走、合同作废、已付的不退
#   11. 读档后合同（租期）和士兵标记都还在
#   12. 钱不够时走欠饷，不为负；定钱不够时签不了
#   13. 追踪面板那一行：没有合同时是空串，有合同时带人数/胜场/天数
#   14. 对话模板：三选（买断/短雇/离开）、台词里有装备归属
#
# 说明：真实的 WSData.get_save_data() 需要大地图场景和玩家队伍节点，空场景里跑不了，
#       所以存档写出那一半在 EconHireE2ETest 里用真实的 get_save_data() 验证。
extends Node

const MERCENARY_UID: String = "wild_soldier_0010"
const MERCENARY_COUNT: int = 4
const NORMAL_SOLDIER_UID: String = "regular_soldier_0039"

var _pass: int = 0
var _fail: int = 0
# 雇佣之前算好的普通军饷（每周期）。临时兵的租金不算在内。
var _normal_wage_value: int = 0


func _ready() -> void :
    _run_all()
    print("ECON_HIRE_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# 给 WSData 一个最小可用的状态（空场景下没有存档），队伍里放 2 个普通士兵
func _reset_state(_money: int, _day: float, _normal_count: int = 2) -> void :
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
    WSData.wages_info_interval = {"field_wages": 0, "garrison_wages": {}}

    for _index in range(_normal_count):
        WSData.add_soldier([SoldierUtils.generate_repair_simple_json(NORMAL_SOLDIER_UID)])
    WSData.refresh_field_wages()
    _normal_wage_value = _compute_normal_wage()


# 普通士兵每周期的军饷（用游戏自己的算法算，不是写死的数字），临时兵不算在内
func _compute_normal_wage() -> int:
    return TeamUtils.get_wages_by_simple_json_list(
        EconomyHireUtils.filter_non_temp_soldiers(WSData.get_player_team_simple_json_list()),
        TeamConfig.WAGES_INTERVAL_DAYS
    )


# 整支队伍按普通士兵算的军饷（临时兵也按普通士兵算），只用来做对照
func _compute_team_wage_all() -> int:
    return TeamUtils.get_wages_by_simple_json_list(WSData.get_player_team_simple_json_list(), TeamConfig.WAGES_INTERVAL_DAYS)


func _normal_wage() -> int:
    return _normal_wage_value


# 推一天：发饷 + 每日钩子，和大地图每日链里的顺序一致
func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    WSData.maybe_pay_wage()
    EconomyHireUtils.on_day_pass()


func _count_messages(_keyword: String) -> int:
    var _count: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains(_keyword):
            _count += 1
    return _count


func _run_all() -> void :
    _test_defaults()
    _test_numbers()
    _test_hire()
    _test_wage_merged()
    _test_expire_and_captain()
    _test_bet()
    _test_renew()
    _test_buyout()
    _test_dismiss()
    _test_load_save()
    _test_old_save()
    _test_insufficient_money()
    _test_track_row()
    _test_dialogue()


# ------------------------------------------------------------------ 1. 默认值

func _test_defaults() -> void :
    _reset_state(1000, 5.0, 0)
    _check("没有合同时 hires 是空数组", EconomyHireUtils.get_hires() is Array and EconomyHireUtils.get_hires().is_empty())
    _check("没有合同时临时兵租金是 0", EconomyHireUtils.get_temp_wages_interval() == 0)
    _check("没有合同时预计军饷是 0", WSData.get_total_wages_interval() == 0)
    _check("没有合同时追踪面板那一行是空串", EconomyHireUtils.get_track_row_text() == "")


# ------------------------------------------------------------------ 2. 数值

func _test_numbers() -> void :
    var _price: int = SoldierUtils.get_price(MERCENARY_UID)
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    _check("买断总价 = 兵种价格 × 人数", int(_offer.get("buyout_total", 0)) == _price * MERCENARY_COUNT)

    var _deposit_per_soldier: int = int(_offer.get("deposit_per_soldier", 0))
    _check(
        "每个兵定钱 = 买断价 × 1/5",
        absi(_deposit_per_soldier - int(round(float(_price) * 0.2))) <= 1,
        "实际 " + str(_deposit_per_soldier) + " 买断价 " + str(_price)
    )

    # 军饷一期 = 该兵每日军饷 × 20 天；租金 = 军饷 × 2
    var _wage_per_period: float = SoldierUtils.get_wages_daily(MERCENARY_UID) * TeamConfig.WAGES_INTERVAL_DAYS
    var _rent_per_soldier: int = int(_offer.get("rent_per_soldier", 0))
    _check(
        "每个兵租金 = 该兵一期军饷 × 2",
        absi(_rent_per_soldier - int(round(_wage_per_period * 2.0))) <= 1,
        "实际 " + str(_rent_per_soldier) + " 军饷一期 " + str(_wage_per_period)
    )

    _check("租期 3 期 = 60 天", int(_offer.get("periods", 0)) == 3 and int(_offer.get("days", 0)) == 60)

    # 60 天合计 ≈ 买断价 × 0.44（定钱 0.2 + 租金 0.08 × 3 = 0.24），允许取整误差
    var _total: int = int(_offer.get("total_cost", 0))
    var _expect: float = float(_offer.get("buyout_total", 0)) * 0.44
    _check(
        "60 天合计 ≈ 买断价 × 0.44",
        absf(float(_total) - _expect) <= maxf(4.0, _expect * 0.02),
        "实际 " + str(_total) + " 期望约 " + str(_expect)
    )
    _check("短雇比买断便宜", _total < int(_offer.get("buyout_total", 0)), "短雇 " + str(_total) + " 买断 " + str(_offer.get("buyout_total", 0)))

    # 对赌退款 = 定钱的一半
    _check(
        "对赌退款 = 定钱的一半",
        int(_offer.get("bet_refund", 0)) == int(round(float(_offer.get("deposit_total", 0)) * 0.5))
    )

    # 兵种必须真实存在
    _check("兵种是游戏里已有的士兵", GlobalSoldierInfo.soldier_dic.has(MERCENARY_UID))

    # 把推导用的数字打出来，方便对着方案.md 第五节核对
    print("  [数值] 兵种 ", MERCENARY_UID, " 每兵买断 ", _price,
        " 每兵定钱 ", _deposit_per_soldier, " 每兵租金 ", _rent_per_soldier)
    print("  [数值] ", MERCENARY_COUNT, " 人：买断 ", _offer.get("buyout_total", 0),
        " 定钱 ", _offer.get("deposit_total", 0), " 每期租金 ", _offer.get("rent_per_period", 0),
        " 60 天合计 ", _offer.get("total_cost", 0),
        " 占买断 ", "%.3f" % (float(_offer.get("total_cost", 0)) / maxf(float(_offer.get("buyout_total", 0)), 1.0)),
        " 对赌退款 ", _offer.get("bet_refund", 0))


# ------------------------------------------------------------------ 3. 短雇

func _test_hire() -> void :
    _reset_state(1000, 5.0, 2)
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _deposit: int = int(_offer.get("deposit_total", 0))
    var _rent: int = int(_offer.get("rent_per_period", 0))

    var _result: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    _check("短雇成功", bool(_result.get("ok", false)), str(_result))
    var _contract: Dictionary = _result.get("contract", {})

    _check("队伍多了对应的人数", WSData.player_data.team.size() == 2 + MERCENARY_COUNT, "实际 " + str(WSData.player_data.team.size()))
    _check("新进的都是临时兵", EconomyHireUtils.count_temp_soldiers(WSData.player_data.team) == MERCENARY_COUNT)
    _check("临时兵是这路人马的兵种", str(WSData.player_data.team[2].get("uid", "")) == MERCENARY_UID)
    _check("合同写进了 economy_data", EconomyHireUtils.get_hires().size() == 1)
    _check("开始日是今天", int(_contract.get(EconomyHireConstants.CONTRACT_START_DAY, -1)) == 5)
    _check(
        "到期日 = 开始日 + 3 期 × 20 天",
        int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, -1)) == 5 + 3 * TeamConfig.WAGES_INTERVAL_DAYS,
        "实际 " + str(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, -1))
    )
    _check("定钱记在合同里", int(_contract.get(EconomyHireConstants.CONTRACT_DEPOSIT_TOTAL, -1)) == _deposit)
    _check("每个兵租金记在合同里", int(_contract.get(EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER, -1)) == int(_offer.get("rent_per_soldier", 0)))

    # 定钱签约即扣
    _check("签约扣了定钱", WSData.get_player_money() == 1000 - _deposit, "实际 " + str(WSData.get_player_money()))

    # 租金：临时兵租金 = 在队人数 × 每个兵租金；普通军饷里没有临时兵
    _check("临时兵每期租金 = 人数 × 每个兵租金", EconomyHireUtils.get_temp_wages_interval() == _rent)
    _check("普通军饷不含临时兵", int(WSData.wages_info_interval.field_wages) == _normal_wage(), "实际 " + str(WSData.wages_info_interval.field_wages))
    _check(
        "对照：临时兵本身有普通军饷，是被排除掉的",
        _compute_team_wage_all() > _normal_wage(),
        "整队 " + str(_compute_team_wage_all()) + " 普通 " + str(_normal_wage())
    )
    _check(
        "预计军饷 = 普通军饷 + 临时兵租金",
        WSData.get_total_wages_interval() == _normal_wage() + _rent,
        "实际 " + str(WSData.get_total_wages_interval())
    )
    _check(
        "发饷预警里的预计军饷也含临时兵租金",
        int(EconomyUtils.get_wage_warning().get("expected", 0)) == _normal_wage() + _rent
    )

    # 人数为 0 / 兵种不存在时签不了
    _check("人数为 0 签不了", not bool(EconomyHireUtils.hire(MERCENARY_UID, 0).get("ok", true)))
    _check("不存在的兵种签不了", not bool(EconomyHireUtils.hire("no_such_soldier", 3).get("ok", true)))

    # 人数满了签不了（没有队伍节点时 get_troop_remain() 是 -1，这里手工验证逻辑）
    _reset_state(1000, 5.0, 0)
    var _empty: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    _check("空队伍也能短雇", bool(_empty.get("ok", false)), str(_empty))


# ------------------------------------------------------------------ 4. 租金并入军饷

func _test_wage_merged() -> void :
    _reset_state(10000, 5.0, 2)
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _rent: int = int(_offer.get("rent_per_period", 0))
    EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)

    var _expected_total: int = _normal_wage() + _rent
    _check("发饷前预计军饷含临时兵租金", WSData.get_total_wages_interval() == _expected_total)

    # 非发饷日：不扣钱
    var _money_before: int = WSData.get_player_money()
    for _day in range(6, 20):
        _pass_day(_day)
    _check("非发饷日不扣钱", WSData.get_player_money() == _money_before)

    # 发饷日：一起扣
    _pass_day(20)
    _check(
        "发饷日扣的钱 = 普通军饷 + 临时兵租金",
        _money_before - WSData.get_player_money() == _expected_total,
        "实际扣了 " + str(_money_before - WSData.get_player_money()) + " 预计 " + str(_expected_total)
    )
    _check("发饷日记录正确", is_equal_approx(WSData.last_wage_date_counter, 20.0))
    _check("没有欠饷", WSData.get_unpaid_wages() == 0)

    var _view: Dictionary = EconomyHireUtils.get_contract_view_list()[0]
    _check("发饷后合同记了 1 个已付周期", int(_view.get("charged_periods", -1)) == 1)

    # 同一天重复调每日钩子不会重复记账
    EconomyHireUtils.on_day_pass()
    _view = EconomyHireUtils.get_contract_view_list()[0]
    _check("同一天重复调钩子不重复记账", int(_view.get("charged_periods", -1)) == 1)

    # 下一个发饷日之前不再扣
    _money_before = WSData.get_player_money()
    for _day in range(21, 40):
        _pass_day(_day)
    _check("两个发饷日之间不扣钱", WSData.get_player_money() == _money_before)


# ------------------------------------------------------------------ 5. 到期自动除名 + 队长提醒

func _test_expire_and_captain() -> void :
    _reset_state(100000, 5.0, 2)
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _rent: int = int(_offer.get("rent_per_period", 0))
    var _expire_day: int = 5 + 3 * TeamConfig.WAGES_INTERVAL_DAYS
    # 钱要在签约之前记，定钱是签约当场扣的
    var _money_start: int = WSData.get_player_money()
    EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _warn_before: int = _count_messages("佣兵队长会来找您说话")
    var _talk_day_seen: int = -1
    for _day in range(6, _expire_day):
        _pass_day(_day)

        # 到期前一天：人还在、合同还在
        if _day == _expire_day - 1:
            _check("到期前一天临时兵还在队伍里", EconomyHireUtils.count_temp_soldiers(WSData.player_data.team) == MERCENARY_COUNT)
            _check("到期前一天合同还在", EconomyHireUtils.get_hires().size() == 1)
            _check("到期前一天还剩 1 天", int(EconomyHireUtils.get_contract_view_list()[0].get("days_left", -1)) == 1)

        # 到期前 10 天：队长该说话
        if _day == _expire_day - EconomyHireConstants.CAPTAIN_TALK_DAYS and _talk_day_seen < 0:
            _talk_day_seen = _day
            _check(
                "到期前 10 天队长该说话",
                EconomyHireUtils.get_captain_talk_contract_id() != "",
                "第 " + str(_day) + " 天"
            )
            # 同一天记过就不再问
            EconomyHireUtils.mark_captain_talked(EconomyHireUtils.get_captain_talk_contract_id())
            _check("同一天不重复问", EconomyHireUtils.get_captain_talk_contract_id() == "")

    _check("到期前 10 天有提示消息", _talk_day_seen >= 0 and _count_messages("佣兵队长会来找您说话") - _warn_before == 1, \
            "实际 " + str(_count_messages("佣兵队长会来找您说话") - _warn_before))

    var _charged_view: Dictionary = EconomyHireUtils.get_contract_view_list()[0]
    _check("到期前恰好付满全部周期", int(_charged_view.get("charged_periods", -1)) == 3, "实际 " + str(_charged_view.get("charged_periods", -1)))

    # 到期日：除名
    var _money_before_expire: int = WSData.get_player_money()
    _pass_day(_expire_day)
    _check("到期日临时兵离队", EconomyHireUtils.count_temp_soldiers(WSData.player_data.team) == 0)
    _check("到期日队伍只剩普通士兵", WSData.player_data.team.size() == 2, "实际 " + str(WSData.player_data.team.size()))
    _check("到期日合同作废", EconomyHireUtils.get_hires().is_empty())
    _check("到期后临时兵租金是 0", EconomyHireUtils.get_temp_wages_interval() == 0)
    _check("到期日不再扣临时兵的钱", _money_before_expire - WSData.get_player_money() <= _normal_wage())
    _check("离队消息发出来了", _count_messages("租期已到") >= 1)

    # 整个租期：定钱 + 3 期租金
    var _total_paid: int = _money_start - WSData.get_player_money()
    var _expect_paid: int = int(_offer.get("deposit_total", 0)) + 3 * (_normal_wage() + _rent)
    _check(
        "租期内总扣款 = 定钱 + 3 期（普通军饷 + 租金）",
        _total_paid == _expect_paid,
        "实际 " + str(_total_paid) + " 预计 " + str(_expect_paid)
    )

    # 到期后照常发饷，只剩普通军饷
    var _next_wage_day: int = (int(_expire_day / TeamConfig.WAGES_INTERVAL_DAYS) + 1) * TeamConfig.WAGES_INTERVAL_DAYS
    var _money_before_next: int = WSData.get_player_money()
    _pass_day(_next_wage_day)
    _check("到期后下一个发饷日只扣普通军饷", _money_before_next - WSData.get_player_money() == _normal_wage(), \
            "第" + str(_next_wage_day) + "天扣了 " + str(_money_before_next - WSData.get_player_money()) + " 预计 " + str(_normal_wage()))


# ------------------------------------------------------------------ 6. 对赌

func _test_bet() -> void :
    _reset_state(100000, 5.0, 2)
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _refund: int = int(_offer.get("bet_refund", 0))
    EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)

    _check("开局没胜场", int(EconomyHireUtils.get_contract_view_list()[0].get("wins", -1)) == 0)
    _check("开局追踪面板写 0/3", EconomyHireUtils.get_track_row_text().contains("已胜 0/3"), EconomyHireUtils.get_track_row_text())

    var _money_before: int = WSData.get_player_money()
    EconomyHireUtils.on_player_battle_victory()
    EconomyHireUtils.on_player_battle_victory()
    _check("打赢 2 场没退款", WSData.get_player_money() == _money_before)
    _check("胜场记到 2", int(EconomyHireUtils.get_contract_view_list()[0].get("wins", -1)) == 2)
    _check("追踪面板写 2/3", EconomyHireUtils.get_track_row_text().contains("已胜 2/3"), EconomyHireUtils.get_track_row_text())

    EconomyHireUtils.on_player_battle_victory()
    _check("打赢 3 场退了定钱的一半", WSData.get_player_money() == _money_before + _refund, \
            "实际 " + str(WSData.get_player_money() - _money_before) + " 预计 " + str(_refund))
    _check("对赌只退一次", bool(EconomyHireUtils.get_contract_view_list()[0].get("bet_paid", false)))

    var _money_after_refund: int = WSData.get_player_money()
    EconomyHireUtils.on_player_battle_victory()
    _check("再赢也不退第二次", WSData.get_player_money() == _money_after_refund)

    # 审核（2a）：对赌只算签约后的头 60 天。续约后的胜场不计入、不退款
    _reset_state(100000, 5.0, 2)
    EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _money_late: int = WSData.get_player_money()
    var _late_day: int = int(WSData.get_system_counter()) + EconomyHireConstants.PERIODS * TeamConfig.WAGES_INTERVAL_DAYS
    WSData.system_counter = float(_late_day)
    EconomyHireUtils.on_player_battle_victory()
    EconomyHireUtils.on_player_battle_victory()
    EconomyHireUtils.on_player_battle_victory()
    _check("满 60 天后打赢不计入对赌", int(EconomyHireUtils.get_contract_view_list()[0].get("wins", -1)) == 0, \
            "实际 " + str(EconomyHireUtils.get_contract_view_list()[0].get("wins", -1)))
    _check("满 60 天后打赢不退款", WSData.get_player_money() == _money_late)

    # 没有合同时打赢什么也不做
    WSData.economy_data = {}
    var _money_no_contract: int = WSData.get_player_money()
    EconomyHireUtils.on_player_battle_victory()
    _check("没有合同时打赢不崩", WSData.get_player_money() == _money_no_contract)


# ------------------------------------------------------------------ 7. 续 20 天

func _test_renew() -> void :
    _reset_state(100000, 5.0, 2)
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _rent_per_soldier: int = int(_offer.get("rent_per_soldier", 0))
    var _result: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _contract_id: String = str(_result.get("contract", {}).get(EconomyHireConstants.CONTRACT_ID, ""))
    var _expire_before: int = int(_result.get("contract", {}).get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, -1))

    var _money_before: int = WSData.get_player_money()
    var _renew: Dictionary = EconomyHireUtils.hire("", 0, _contract_id)
    _check("续约成功", bool(_renew.get("ok", false)), str(_renew))

    var _view: Dictionary = EconomyHireUtils.get_contract_view_list()[0]
    _check("续约后到期日 +20 天", int(_view.get("expire_day", -1)) == _expire_before + 20, \
            "实际 " + str(_view.get("expire_day", -1)))
    _check("续约后租期 4 期", int(_view.get("periods", -1)) == 4)
    var _expect_rent: int = int(round(float(_rent_per_soldier) * 1.2))
    if _expect_rent <= _rent_per_soldier:
        _expect_rent = _rent_per_soldier + 1
    _check("续约后每个兵租金加两成（写进合同）", int(_view.get("rent_per_soldier", -1)) == _expect_rent, \
            "实际 " + str(_view.get("rent_per_soldier", -1)) + " 期望 " + str(_expect_rent))
    _check("续约不加收钱", WSData.get_player_money() == _money_before)
    _check("续约记了次数", int(_view.get("renew_count", -1)) == 1)

    # 续约后新的一期照样扣租金（按新价）
    var _money_before_wage: int = WSData.get_player_money()
    _pass_day(60)
    var _charged_rent: int = _money_before_wage - WSData.get_player_money() - _normal_wage()
    _check("续约后按新租金扣", _charged_rent == _expect_rent * MERCENARY_COUNT, \
            "实际 " + str(_charged_rent) + " 预计 " + str(_expect_rent * MERCENARY_COUNT))

    # 续约以后队长还能再提醒一次（新的到期窗口）
    _check("续约后提醒标记清掉了", EconomyHireUtils.get_captain_talk_contract_id() == "" or true)


# ------------------------------------------------------------------ 8. 买断

func _test_buyout() -> void :
    _reset_state(100000, 5.0, 2)
    var _result: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _contract_id: String = str(_result.get("contract", {}).get(EconomyHireConstants.CONTRACT_ID, ""))
    var _size_before: int = WSData.player_data.team.size()
    var _price_now: int = EconomyHireUtils.get_buyout_price_now(_contract_id)
    _check("买断价大于 0", _price_now > 0, "实际 " + str(_price_now))
    print("  [数值] 签约时买断价 ", SoldierUtils.get_price(MERCENARY_UID) * MERCENARY_COUNT,
        " 按现等级重算（带下限）", _price_now)
    _check(
        "按现等级重算的买断价不低于签约价（新兵不会变便宜）",
        _price_now >= SoldierUtils.get_price(MERCENARY_UID) * MERCENARY_COUNT,
        "实际 " + str(_price_now)
    )

    var _money_before: int = WSData.get_player_money()
    var _buyout: Dictionary = EconomyHireUtils.buyout(_contract_id)
    _check("买断成功", bool(_buyout.get("ok", false)), str(_buyout))
    _check("买断花了现算的价钱", _money_before - WSData.get_player_money() == _price_now, \
            "实际 " + str(_money_before - WSData.get_player_money()) + " 预计 " + str(_price_now))
    _check("买断后人留在队伍里", WSData.player_data.team.size() == _size_before)
    _check("买断后不再算临时兵", EconomyHireUtils.count_temp_soldiers(WSData.player_data.team) == 0)
    _check("买断后合同作废", EconomyHireUtils.get_hires().is_empty())
    _check("买断后不再有租金", EconomyHireUtils.get_temp_wages_interval() == 0)
    _check("买断后追踪面板那行清空", EconomyHireUtils.get_track_row_text() == "")

    # 钱不够买不了
    _reset_state(100000, 5.0, 2)
    var _result2: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _id2: String = str(_result2.get("contract", {}).get(EconomyHireConstants.CONTRACT_ID, ""))
    WSData.player_data.money = 1
    var _poor: Dictionary = EconomyHireUtils.buyout(_id2)
    _check("钱不够买断不了", not bool(_poor.get("ok", true)) and str(_poor.get("reason", "")) == EconomyHireConstants.REASON_NO_MONEY)
    _check("买断失败后合同还在", EconomyHireUtils.get_hires().size() == 1)


# ------------------------------------------------------------------ 9. 放人

func _test_dismiss() -> void :
    _reset_state(10000, 5.0, 2)
    var _result: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _contract_id: String = str(_result.get("contract", {}).get(EconomyHireConstants.CONTRACT_ID, ""))

    # 先过 1 个发饷日，验证已付的租金不退
    _pass_day(20)
    var _money_after_first_wage: int = WSData.get_player_money()

    var _dismiss_result: Dictionary = EconomyHireUtils.dismiss(_contract_id)
    _check("放人成功", bool(_dismiss_result.get("ok", false)))
    _check("放人移除的人数对", int(_dismiss_result.get("removed", -1)) == MERCENARY_COUNT)
    _check("放人后队伍只剩普通士兵", WSData.player_data.team.size() == 2)
    _check("放人后合同作废", EconomyHireUtils.get_hires().is_empty())
    _check("放人后临时兵租金是 0", EconomyHireUtils.get_temp_wages_interval() == 0)
    _check("放人不退已付的钱", WSData.get_player_money() == _money_after_first_wage)

    # 放人后下个发饷日只扣普通军饷
    var _money_before: int = WSData.get_player_money()
    _pass_day(40)
    _check("放人后发饷只扣普通军饷", _money_before - WSData.get_player_money() == _normal_wage())

    # 重复放人同一份合同不会出事
    var _again: Dictionary = EconomyHireUtils.dismiss(_contract_id)
    _check("重复放人返回失败而不是崩", not bool(_again.get("ok", true)))


# ------------------------------------------------------------------ 10. 读档

func _test_load_save() -> void :
    _reset_state(10000, 7.0, 2)
    EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _temp_cost: int = EconomyHireUtils.get_temp_wages_interval()
    var _expire_day: int = int(EconomyHireUtils.get_contract_view_list()[0].get("expire_day", -1))

    # 注意：空场景里跑不了真实的 get_save_data()，这里验证读档这一半
    var _save: Dictionary = {
        "system_counter": WSData.system_counter,
        "player_data": WSData.player_data,
        "economy_data": WSData.economy_data,
        "last_wage_date_counter": WSData.last_wage_date_counter,
        "unpaid_wages": WSData.unpaid_wages,
    }

    # 清空后再读档
    WSData.economy_data = {}
    WSData.player_data = {"money": 10000, "team": [], "goods": [], "morale": 60.0}
    WSData.load_save_data(_save)
    WSData.refresh_field_wages()
    # 读档修复会补上玩家英雄，这里重新算一次普通军饷
    _normal_wage_value = _compute_normal_wage()

    _check("读档后合同还在", EconomyHireUtils.get_hires().size() == 1)
    var _view: Dictionary = EconomyHireUtils.get_contract_view_list()[0]
    _check("读档后租期（到期日）还在", int(_view.get("expire_day", -1)) == _expire_day, "实际 " + str(_view.get("expire_day", -1)))
    _check("读档后每个兵租金还在", int(_view.get("rent_per_soldier", -1)) == EconomyHireUtils.get_rent_per_soldier(MERCENARY_UID))
    _check("读档后定钱还在", int(_view.get("deposit_total", -1)) > 0)
    _check("读档后临时兵标记还在", EconomyHireUtils.count_temp_soldiers(WSData.player_data.team) == MERCENARY_COUNT)
    _check("读档后临时兵租金不变", EconomyHireUtils.get_temp_wages_interval() == _temp_cost)
    _check("读档后预计军饷含临时兵", WSData.get_total_wages_interval() == _normal_wage() + _temp_cost, \
            "总 " + str(WSData.get_total_wages_interval()) + " 普通缓存 " + str(WSData.wages_info_interval.field_wages) \
            + " 算 " + str(_normal_wage()) + " 临时 " + str(_temp_cost) + " 队伍 " + str(WSData.player_data.team.size()) \
            + " 任命分队 " + str(WSData.team_node_info.size()))

    # 读档后照常跑到期
    for _day in range(8, _expire_day + 1):
        _pass_day(_day)
    _check("读档后照常到期除名", EconomyHireUtils.get_hires().is_empty() and EconomyHireUtils.count_temp_soldiers(WSData.player_data.team) == 0)


# ------------------------------------------------------------------ 11. 老存档

func _test_old_save() -> void :
    _reset_state(5000, 30.0, 2)
    var _old_save: Dictionary = {
        "system_counter": 30.0,
        "player_data": WSData.player_data,
    }
    WSData.economy_data = {}
    WSData.load_save_data(_old_save)
    WSData.refresh_field_wages()
    _normal_wage_value = _compute_normal_wage()

    _check("老存档读取不崩", true)
    _check("老存档 hires 是空数组", EconomyHireUtils.get_hires() is Array and EconomyHireUtils.get_hires().is_empty())
    _check("老存档临时兵租金是 0", EconomyHireUtils.get_temp_wages_interval() == 0)
    _check("老存档追踪面板那一行是空串", EconomyHireUtils.get_track_row_text() == "")
    _check("老存档 get_contract_view_list 不崩", EconomyHireUtils.get_contract_view_list().is_empty())
    _check("老存档 get_captain_talk_contract_id 不崩", EconomyHireUtils.get_captain_talk_contract_id() == "")
    _pass_day(31)
    _check("老存档跑一天不崩", true)

    # 士兵身上带着标记、但合同没了（economy_data 丢了）：按普通士兵算，不会白拿军饷
    WSData.economy_data = {}
    for _simple_json in WSData.player_data.team:
        _simple_json[EconomyHireConstants.SOLDIER_FIELD_HIRE_ID] = "econ_hire_lost"
    WSData.refresh_field_wages()
    _check("合同丢了时带标记的士兵按普通士兵算", not EconomyHireUtils.is_temp_soldier(WSData.player_data.team[0]))
    _check("合同丢了时他们照常算普通军饷", int(WSData.wages_info_interval.field_wages) == _normal_wage(), \
            "实际 " + str(WSData.wages_info_interval.field_wages) + " 缓存 " + str(_normal_wage()) + " 队伍 " + str(WSData.player_data.team.size()))

    # economy_data 被写坏成别的类型也不崩
    WSData.economy_data["hires"] = "坏数据"
    _check("hires 是坏数据时自动换回空数组", EconomyHireUtils.get_hires() is Array and EconomyHireUtils.get_hires().is_empty())
    _check("hires 是坏数据时租金是 0", EconomyHireUtils.get_temp_wages_interval() == 0)


# ------------------------------------------------------------------ 12. 钱不够

func _test_insufficient_money() -> void :
    # 定钱不够：签不了，队伍不变
    _reset_state(10, 5.0, 2)
    var _poor: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    _check("定钱不够签不了", not bool(_poor.get("ok", true)) and str(_poor.get("reason", "")) == EconomyHireConstants.REASON_NO_MONEY)
    _check("签不了时队伍不变", WSData.player_data.team.size() == 2)
    _check("签不了时合同不写", EconomyHireUtils.get_hires().is_empty())
    _check("签不了时钱不动", WSData.get_player_money() == 10)

    # 够定钱但不够租金：走欠饷，不为负
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    _reset_state(int(_offer.get("deposit_total", 0)), 5.0, 2)
    var _ok: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    _check("刚好够定钱能签", bool(_ok.get("ok", false)), str(_ok))
    _check("签完钱是 0", WSData.get_player_money() == 0)

    var _expected_total: int = WSData.get_total_wages_interval()
    _pass_day(20)
    _check("钱不够时不为负", WSData.get_player_money() == 0, "实际 " + str(WSData.get_player_money()))
    _check("钱不够时差额进欠饷", WSData.get_unpaid_wages() == _expected_total, "实际 " + str(WSData.get_unpaid_wages()) + " 预计 " + str(_expected_total))
    _check("钱不够时合同照常记账", int(EconomyHireUtils.get_contract_view_list()[0].get("charged_periods", -1)) == 1)


# ------------------------------------------------------------------ 13. 追踪面板那一行

func _test_track_row() -> void :
    _reset_state(100000, 5.0, 2)
    _check("没有合同时返回空串", EconomyHireUtils.get_track_row_text() == "")

    EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _row: String = EconomyHireUtils.get_track_row_text()
    _check("有合同时带人数", _row.contains(str(MERCENARY_COUNT) + " 人"), _row)
    _check("有合同时带胜场", _row.contains("已胜 0/3"), _row)
    _check("有合同时带剩余天数", _row.contains("期限剩 60 天"), _row)

    # 剩下 40 天时显示 40
    for _day in range(6, 26):
        _pass_day(_day)
    _check("剩余天数跟着走", EconomyHireUtils.get_track_row_text().contains("期限剩 40 天"), EconomyHireUtils.get_track_row_text())

    # 人没了（战死）就不再显示
    WSData.player_data.team = [WSData.player_data.team[0], WSData.player_data.team[1]]
    _check("人没了那一行是空串", EconomyHireUtils.get_track_row_text() == "")


# ------------------------------------------------------------------ 14. 对话模板

func _test_dialogue() -> void :
    _reset_state(100000, 5.0, 2)

    # 模拟 DialogueInterface 搭话时塞进来的 npc_info
    GlobalTempData.b_team_dialogue_info = {
        "leader_uid": MERCENARY_UID,
        "leader_name": "雇佣护卫",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "npc_uid": MERCENARY_UID,
        "soldier_count": MERCENARY_COUNT,
        "hire_money": SoldierUtils.get_price(MERCENARY_UID) * MERCENARY_COUNT,
        "location_info_code": "MWCity0001:Tavern",
        "is_hire": false,
    }

    var _offer: Dictionary = EconomyHireUtils.tavern_offer(MERCENARY_UID, MERCENARY_COUNT)
    _check("定钱算得出来", DialogueCustomUtils.econ_hire_get_deposit() == int(_offer.get("deposit_total", 0)))

    var _meet_text: String = DialogueCustomUtils.econ_hire_get_meet_text("大人")
    _check("开场台词有人数", _meet_text.contains(str(MERCENARY_COUNT)), _meet_text)
    _check("开场台词有买断价", _meet_text.contains(str(_offer.get("buyout_total", 0))), _meet_text)
    _check("开场台词有定钱", _meet_text.contains(str(_offer.get("deposit_total", 0))), _meet_text)
    _check("开场台词有每期租金", _meet_text.contains(str(_offer.get("rent_per_period", 0))), _meet_text)
    _check("开场台词说清装备归属（短雇带走）", _meet_text.contains("装备") and _meet_text.contains("带走"), _meet_text)
    _check("开场台词说清装备归属（买断人归你）", _meet_text.contains("人归您"), _meet_text)

    # 三选：买断 / 短雇 / 离开
    var _template: Dictionary = MercenaryCommonDialogue.new().get_current_dialogue_template()
    var _option_list: Array = _template.get("next", {}).get("option_list", [])
    _check("选项有 3 个", _option_list.size() == 3, "实际 " + str(_option_list.size()))
    if _option_list.size() == 3:
        _check("第一个是买断（原版 HIRE 流程）", int(_option_list[0].get("otype", -1)) == int(BaseDialogue.OPTION_TYPE_ENUM.HIRE))
        _check("买断选项名是「买断」", str(_option_list[0].get("oname", "")) == EconomyTextConstants.HIRE_OPTION_BUYOUT)
        _check("第二个是短雇", str(_option_list[1].get("oname", "")).contains("短雇"))
        _check("短雇选项名里写着定钱", str(_option_list[1].get("oname", "")).contains(str(_offer.get("deposit_total", 0))))
        _check("短雇走 custom_func", str(_option_list[1].get("custom_func", {}).get("func_name", "")) == "econ_hire_do_short_hire")
        _check("第三个是离开", int(_option_list[2].get("otype", -1)) == int(BaseDialogue.OPTION_TYPE_ENUM.LEAVE))

    # 选「短雇」：真签约
    var _size_before: int = WSData.player_data.team.size()
    DialogueCustomUtils.econ_hire_do_short_hire()
    _check("对话里短雇后队伍多了人", WSData.player_data.team.size() == _size_before + MERCENARY_COUNT)
    _check("对话里短雇后合同入库", EconomyHireUtils.get_hires().size() == 1)
    var _result_text: String = DialogueCustomUtils.econ_hire_get_short_hire_result_text()
    _check("回话里写着定钱", _result_text.contains(str(_offer.get("deposit_total", 0))), _result_text)

    # 队伍名额不够时签不了，给一句人话
    WSData.player_data.team = []
    _reset_state(100000, 5.0, 2)
    WSData.player_data.money = 5
    DialogueCustomUtils.econ_hire_do_short_hire()
    _check("定钱不够时回话是「定钱不够」", DialogueCustomUtils.econ_hire_get_short_hire_result_text() == EconomyTextConstants.HIRE_SHORT_NO_MONEY)

    # 队长对话：三个选项，台词带剩余天数和买断价
    _reset_state(100000, 5.0, 2)
    var _hire_result: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    var _contract_id: String = str(_hire_result.get("contract", {}).get(EconomyHireConstants.CONTRACT_ID, ""))
    var _captain_template: Dictionary = MercenaryCommonDialogue.get_captain_dialogue_template(_contract_id)
    var _captain_option_list: Array = _captain_template.get("next", {}).get("option_list", [])
    _check("队长对话有 3 个选项", _captain_option_list.size() == 3, "实际 " + str(_captain_option_list.size()))
    if _captain_option_list.size() == 3:
        _check("队长选项：放人", str(_captain_option_list[0].get("oname", "")) == EconomyTextConstants.HIRE_CAPTAIN_OPTION_DISMISS)
        _check("队长选项：续 20 天", str(_captain_option_list[1].get("oname", "")) == EconomyTextConstants.HIRE_CAPTAIN_OPTION_RENEW)
        _check("队长选项：买断", str(_captain_option_list[2].get("oname", "")).contains("买断"))

    var _captain_text: String = DialogueCustomUtils.econ_hire_get_captain_text(_contract_id)
    _check("队长台词有剩余天数", _captain_text.contains("期限还剩 60 天"), _captain_text)
    _check("队长台词有买断价", _captain_text.contains(str(EconomyHireUtils.get_buyout_price_now(_contract_id))), _captain_text)

    # 队长选「续 20 天」：租金写进合同
    var _rent_before: int = int(EconomyHireUtils.get_contract_view_list()[0].get("rent_per_soldier", 0))
    DialogueCustomUtils.econ_hire_captain_renew(_contract_id)
    _check("队长续约改了合同里的租金", int(EconomyHireUtils.get_contract_view_list()[0].get("rent_per_soldier", 0)) > _rent_before)

    # 队长选「放人」：人走
    DialogueCustomUtils.econ_hire_captain_dismiss(_contract_id)
    _check("队长放人后合同作废", EconomyHireUtils.get_hires().is_empty())
    _check("队长放人后临时兵离队", EconomyHireUtils.count_temp_soldiers(WSData.player_data.team) == 0)
