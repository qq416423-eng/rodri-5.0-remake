# 经营支柱 2a: 临时雇佣兵（短雇）端到端实测
#
# 在真实大地图场景里跑真实的每日结算链，核对：
#   - 酒馆里不再有 MOD 塞的「雇佣兵头目」卡片（2a 已经并回原版野生雇佣兵对话）
#   - 野生雇佣兵对话选「短雇」：扣定钱、人进队伍、这路人马离开酒馆
#   - 租金并入军饷：发饷日一起扣，账本的「军饷」行里包含临时兵租金
#   - 非发饷日不扣钱；租期内恰好扣满 3 期
#   - 到期日自动除名；到期前 10 天队长该说话，弹一次对话
#   - 对赌：打赢 3 场退一半定钱
#   - 真实的 get_save_data() 里有 hires（租期），读档后合同和士兵标记都还在
#   - 老存档（没有 economy_data）能读，不崩
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconHireE2ETest.tscn
#
# 说明：世界时钟被测试停掉，改成手动把 WSData.system_counter 推到每一天再调每日链，
# 这样几十天能在几秒内跑完，而且每天恰好调用一次，和真实流程一致。
extends Node

const SOLDIER_UID: String = "regular_soldier_0039"
const SOLDIER_COUNT: int = 5
const MERCENARY_UID: String = "wild_soldier_0010"
const MERCENARY_COUNT: int = 3

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _fief_code: String = ""
var _normal_wage_value: int = 0


func _ready() -> void :
    await _setup_world()
    if _mworld == null:
        print("ECON_HIRE_E2E_TEST pass=", _pass, " fail=", _fail + 1)
        get_tree().quit(1)
        return

    _test_tavern_has_no_hire_boss()
    await _test_mercenary_dialogue_interface()
    _test_short_hire_in_tavern()
    _test_hire_and_wage()
    await _test_expire_and_captain()
    _test_bet()
    _test_save_roundtrip()
    _test_old_save()

    print("ECON_HIRE_E2E_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 搭一个真实的大地图

func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    # 新游戏：照创建角色界面的做法，用初始角色配置建玩家队伍
    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)
    _check("玩家队伍已创建", WSData.player_data.has("team") and WSData.player_data.has("money"))

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        _check("大地图场景能加载", false)
        return
    _check("大地图场景能加载", true)

    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame

    # 停掉世界时钟，改由测试手动推进
    _mworld.mw_clock_and_day_light_controller_node.stop()

    # 找一个真实的、有人口的、带酒馆的城市当玩家的领地。
    # 首都 MWCity0009 的酒馆按钮是拍卖行入口，跳过。
    for _code: String in WSLocationData.city_data.keys():
        if not _code.contains("City") or _code == "MWCity0009":
            continue
        var _data: Dictionary = WSLocationData.city_data[_code]
        var _button_type_list = _data.get("button_type_list", [])
        if int(_data.get("population_total", 0)) > 0 \
                and _button_type_list is Array \
                and _button_type_list.has(LocationConstants.CITY_LOCATION_TYPE_ENUM.TAVERN):
            _fief_code = _code
            break
    _check("找到带酒馆的真实据点", _fief_code != "")

    # 给队伍加几个真实士兵，让普通军饷不为 0。
    # 用游戏真实的加兵接口（会补全士兵字段），不手造只有两个字段的残缺字典。
    for _index in range(SOLDIER_COUNT):
        WSData.add_soldier([SoldierUtils.generate_repair_simple_json(SOLDIER_UID)])

    # 给玩家英雄一块领地（据点收入要用）
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["fief_info"] = [_fief_code]
    if not _hero.has("reputation_value"):
        _hero["reputation_value"] = 0

    WSData.refresh_wages()
    _normal_wage_value = _compute_team_wage()
    _check("普通军饷大于 0", _normal_wage_value > 0, "实际 " + str(_normal_wage_value))

    # 从第 0 天、干净的账本开始
    WSData.system_counter = 0.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    var _money_now: int = WSData.get_player_money()
    if _money_now < 100000:
        WSData.update_money(100000 - _money_now, false)
    WSData.economy_data = {}
    _check("队伍节点存在", WSData.get_player_team_node() != null)


func _compute_team_wage() -> int:
    return TeamUtils.get_wages_by_simple_json_list(
        EconomyHireUtils.filter_non_temp_soldiers(WSData.get_player_team_simple_json_list()),
        TeamConfig.WAGES_INTERVAL_DAYS
    )


func _pass_day(_day: int) -> void :
    WSData.system_counter = float(_day)
    _mworld._on_mw_clock_and_day_light_controller_to_day_sign()


func _count_messages(_keyword: String) -> int:
    var _count: int = 0
    for _info in GlobalMessageInterface.message_list:
        if _info is Dictionary and str(_info.get("content", "")).contains(_keyword):
            _count += 1
    return _count


func _team_size() -> int:
    return WSData.player_data.team.size()


func _temp_count() -> int:
    return EconomyHireUtils.count_temp_soldiers(WSData.player_data.team)


# 造一个真实的野生雇佣兵 npc_info 并放进这家酒馆（和 MWLocationCity 里生成的那种一样）
func _add_wild_mercenary(_count: int) -> Dictionary:
    var _npc_info: Dictionary = {
        "npc_uid": MERCENARY_UID,
        "func_type": LocationConstants.NPC_FUNC_TYPE_ENUM.MERCENARY,
        "soldier_count": _count,
        "leader_name": "雇佣护卫",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "leave_day": int(WSData.get_system_counter()) + 5,
    }
    WSLocationData.add_location_npc_info(_fief_code + ":Tavern", _npc_info)
    return _npc_info


# 照 DialogueInterface.interact_with_charactar_by_npc_info 的做法把对话信息塞好
func _prepare_dialogue_info(_npc_info: Dictionary) -> void :
    var _right_info: Dictionary = DialogueUtils.get_dialogue_info(str(_npc_info.get("npc_uid", "")))
    CommonUtils.cover_json(_npc_info, _right_info)
    _right_info["hire_money"] = SoldierUtils.get_price(MERCENARY_UID) * int(_npc_info.get("soldier_count", 0))
    GlobalTempData.update_dialogue_info(
        WSData.get_player_team_node().get_dialogue_info(), _right_info
    )


# ------------------------------------------------------------------ 1. 酒馆里没有 MOD 的雇佣兵头目

func _test_tavern_has_no_hire_boss() -> void :
    var _tavern_type: String = LocationConstants.CITY_LOCATION_TYPE_ENUM.TAVERN
    var _special_build = _mworld.special_build_interface_node
    _special_build.init(_fief_code, _tavern_type, WSLocationData.get_enter_build_name(_fief_code, _tavern_type))
    _special_build.show()

    var _card_list = _special_build.location_character_card_list_node
    var _boss_card_count: int = 0
    for _card in _card_list.v_box_container_node.get_children():
        if _card is LocationCharacterCard and str(_card.get_npc_info().get("npc_uid", "")) == "econ_hire_boss":
            _boss_card_count += 1
    _check("酒馆里没有「雇佣兵头目」卡片", _boss_card_count == 0, "实际 " + str(_boss_card_count))
    _special_build.chide()


# ------------------------------------------------------------------ 2. 真的走一遍原版对话界面

# 用真实的 DialogueInterface + 真实的野生雇佣兵 npc_info，确认三选和台词都出得来
func _test_mercenary_dialogue_interface() -> void :
    var _npc_info: Dictionary = _add_wild_mercenary(MERCENARY_COUNT)
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)

    _mworld.dialogue_interface_node.cshow()
    _mworld.dialogue_interface_node.interact_with_charactar_by_npc_info(_npc_info)
    for _frame in range(6):
        await get_tree().process_frame

    var _text: String = _mworld.dialogue_interface_node.content_node.text
    _check("对话正文有这路人马的人数", _text.contains(str(MERCENARY_COUNT)), _text)
    _check("对话正文有买断价", _text.contains(str(_offer.get("buyout_total", 0))), _text)
    _check("对话正文有定钱", _text.contains(str(_offer.get("deposit_total", 0))), _text)
    _check("对话正文说清装备归属", _text.contains("装备"), _text)

    # 点一下把这段台词读完，再点一下进选项（和玩家点击一样）
    _mworld.dialogue_interface_node._confirm()
    await get_tree().process_frame
    _mworld.dialogue_interface_node._confirm()
    for _frame in range(4):
        await get_tree().process_frame

    # 三个选项（买断 / 短雇 / 离开）
    var _option_node = _mworld.dialogue_interface_node.dialogue_option_interface_node
    var _option_name_list: Array = []
    _option_name_list = _collect_option_name(_option_node)
    _check("选项里有买断", _option_name_list.has(EconomyTextConstants.HIRE_OPTION_BUYOUT), str(_option_name_list))
    _check("选项里有短雇", _option_name_list.any(func(_name: String) -> bool: return _name.contains("短雇")), str(_option_name_list))
    _check("选项里有离开", _option_name_list.has(EconomyTextConstants.HIRE_OPTION_LEAVE), str(_option_name_list))

    _mworld.dialogue_interface_node.chide()
    await _wait_dialogue_hidden()
    WSLocationData.remove_npc_info(_npc_info)


# 选项名写在 DialogueOptionButton 里的 Label 上（不是 Button.text）
func _collect_option_name(_root: Node) -> Array:
    var _result: Array = []
    for _child in _root.get_children():
        if _child is DialogueOptionButton:
            var _label_list: Array = _collect_label_text(_child)
            if not _label_list.is_empty():
                _result.append(str(_label_list[0]))
        _result.append_array(_collect_option_name(_child))
    return _result


func _collect_label_text(_root: Node) -> Array:
    var _result: Array = []
    for _child in _root.get_children():
        if _child is Label and not (_child as Label).text.is_empty():
            _result.append((_child as Label).text)
        _result.append_array(_collect_label_text(_child))
    return _result


# 等对话界面真的收回去（hide 动画 0.3 秒，不跑帧就不会变 visible=false）
func _wait_dialogue_hidden() -> void :
    for _frame in range(40):
        if not _mworld.dialogue_interface_node.visible:
            return
        await get_tree().process_frame


# ------------------------------------------------------------------ 3. 野生雇佣兵对话里短雇

func _test_short_hire_in_tavern() -> void :
    var _npc_info: Dictionary = _add_wild_mercenary(MERCENARY_COUNT)
    _prepare_dialogue_info(_npc_info)

    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _deposit: int = int(_offer.get("deposit_total", 0))
    var _money_before: int = WSData.get_player_money()
    var _size_before: int = _team_size()

    # 对话里选「短雇」
    DialogueCustomUtils.econ_hire_do_short_hire()
    _check("短雇成功（人进队伍）", _team_size() == _size_before + MERCENARY_COUNT, \
            "实际 " + str(_team_size()) + " 预计 " + str(_size_before + MERCENARY_COUNT))
    _check("短雇当场扣定钱", WSData.get_player_money() == _money_before - _deposit, \
            "实际扣了 " + str(_money_before - WSData.get_player_money()) + " 预计 " + str(_deposit))
    _check("短雇后合同入库", EconomyHireUtils.get_hires().size() == 1)
    _check("短雇后这路人马离开酒馆", not _tavern_has_npc(MERCENARY_UID))
    _check("回话里写着定钱", DialogueCustomUtils.econ_hire_get_short_hire_result_text().contains(str(_deposit)))

    # 地图上的队伍节点人数同步
    _check("队伍节点人数同步", WSData.get_player_team_node().get_nop() == _team_size(), \
            "节点 " + str(WSData.get_player_team_node().get_nop()) + " 数据 " + str(_team_size()))

    # 清场，后面的测试从干净状态开始
    var _contract_id: String = str(EconomyHireUtils.get_contract_view_list()[0].get("id", ""))
    EconomyHireUtils.dismiss(_contract_id)
    _check("清场后没有临时兵", _temp_count() == 0 and EconomyHireUtils.get_hires().is_empty())


func _tavern_has_npc(_npc_uid: String) -> bool:
    var _location_data: Dictionary = WSLocationData.get_city_data(_fief_code)
    var _npc_info_list = _location_data.get("npc_info", {}).get("Tavern", [])
    for _npc_info in _npc_info_list:
        if _npc_info is Dictionary and str(_npc_info.get("npc_uid", "")) == _npc_uid:
            return true
    return false


# ------------------------------------------------------------------ 3. 租金并入军饷

func _test_hire_and_wage() -> void :
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _rent: int = int(_offer.get("rent_per_period", 0))
    var _size_before: int = _team_size()

    # 第 5 天短雇
    WSData.system_counter = 5.0
    var _result: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    _check("短雇成功", bool(_result.get("ok", false)), str(_result))
    _check("队伍多了临时兵", _team_size() == _size_before + MERCENARY_COUNT and _temp_count() == MERCENARY_COUNT)
    _check("临时兵每期租金正确", EconomyHireUtils.get_temp_wages_interval() == _rent)
    _check("预计军饷 = 普通军饷 + 临时兵租金", WSData.get_total_wages_interval() == _normal_wage_value + _rent, \
            "实际 " + str(WSData.get_total_wages_interval()))

    # 真实每日链跑到第 19 天：不扣钱
    var _money_before: int = WSData.get_player_money()
    for _day in range(6, 20):
        _pass_day(_day)
    _check("发饷日前不扣钱", WSData.get_player_money() == _money_before, "前 " + str(_money_before) + " 后 " + str(WSData.get_player_money()))

    # 第 20 天发饷：一起扣
    _pass_day(20)
    var _period: Dictionary = EconomyUtils.get_last_period()
    var _wage_row: int = int(_period.get(EconomyConstants.CATEGORY_WAGE, 0))
    _check("账本军饷行 = 普通军饷 + 临时兵租金", _wage_row == _normal_wage_value + _rent, \
            "实际 " + str(_wage_row) + " 预计 " + str(_normal_wage_value + _rent))
    _check("发饷日记录正确", is_equal_approx(WSData.last_wage_date_counter, 20.0))
    _check("没有欠饷", WSData.get_unpaid_wages() == 0)
    _check("合同记了 1 个已付周期", int(EconomyHireUtils.get_contract_view_list()[0].get("charged_periods", -1)) == 1)


# ------------------------------------------------------------------ 4. 到期除名 + 队长对话

func _test_expire_and_captain() -> void :
    # 对话界面的显示是动画里的 method track（show），要等几帧才 visible
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _rent: int = int(_offer.get("rent_per_period", 0))
    var _expire_day: int = 5 + 3 * TeamConfig.WAGES_INTERVAL_DAYS
    var _size_with_temp: int = _team_size()
    var _talk_shown: bool = false

    for _day in range(21, _expire_day):
        _pass_day(_day)
        if _day == _expire_day - 1:
            _check("到期前一天临时兵还在", _temp_count() == MERCENARY_COUNT and _team_size() == _size_with_temp)
            _check("到期前一天还剩 1 天", int(EconomyHireUtils.get_contract_view_list()[0].get("days_left", -1)) == 1)

        # 到期前 10 天：真实的 MWorldScene 触发点应该认出来，并且真能弹出对话
        if _day == _expire_day - EconomyHireConstants.CAPTAIN_TALK_DAYS:
            _mworld._econ_captain_talk_contract_id = EconomyHireUtils.get_captain_talk_contract_id()
            _check("到期前 10 天进据点会记下队长对话", _mworld._econ_captain_talk_contract_id != "")
            _mworld._econ_maybe_show_captain_talk()
            # 显示是动画的 method track，等几帧再看
            for _frame in range(4):
                await get_tree().process_frame
            _talk_shown = _mworld.dialogue_interface_node.visible
            _check("队长对话弹出来了", _talk_shown)
            _check("同一天不再重复问", EconomyHireUtils.get_captain_talk_contract_id() == "")
            # 关掉对话，别挡住后面的检查
            _mworld.dialogue_interface_node.chide()
            await _wait_dialogue_hidden()

    # 审核（2a）：有别的对话正在放时队长要让位，不能把人家的对话覆盖掉
    if _temp_count() > 0:
        _mworld._mod_dialogue_active = true
        _mworld._econ_captain_talk_contract_id = str(EconomyHireUtils.get_contract_view_list()[0].get("id", ""))
        _mworld._econ_maybe_show_captain_talk()
        for _frame in range(4):
            await get_tree().process_frame
        _check("有别的对话在放时队长让位", not _mworld.dialogue_interface_node.visible)
        _check("让位时不算已经问过", EconomyHireUtils.get_captain_talk_contract_id() != "")
        _mworld._mod_dialogue_active = false
        _mworld._econ_captain_talk_contract_id = ""
    _check("到期前恰好付满 3 期", int(EconomyHireUtils.get_contract_view_list()[0].get("charged_periods", -1)) == 3)

    # 到期日：除名
    _pass_day(_expire_day)
    _check("到期日临时兵离队", _temp_count() == 0)
    _check("到期日队伍人数回到短雇前", _team_size() == _size_with_temp - MERCENARY_COUNT, "实际 " + str(_team_size()))
    _check("到期日合同作废", EconomyHireUtils.get_hires().is_empty())
    _check("到期日离队消息发出来", _count_messages("租期已到") >= 1)
    _check("到期后临时兵租金是 0", EconomyHireUtils.get_temp_wages_interval() == 0)
    _check("队伍节点人数同步", WSData.get_player_team_node().get_nop() == _team_size())

    # 账本：每期军饷行都带着临时兵租金
    var _ledger: Array = EconomyUtils.get_ledger()
    _check("账本已结算的期里军饷行正确", _ledger.size() >= 3, "实际 " + str(_ledger.size()))
    if _ledger.size() >= 3:
        var _all_ok: bool = true
        var _detail: String = ""
        for _index in range(3):
            var _record: Dictionary = _ledger[_index]
            var _wage: int = int(_record.get(EconomyConstants.CATEGORY_WAGE, 0))
            if _wage != _normal_wage_value + _rent:
                _all_ok = false
                _detail += " 第" + str(_index) + "期 " + str(_wage)
        _check("每个已结算周期的军饷行 = 普通军饷 + 临时兵租金", _all_ok, _detail + " 预计 " + str(_normal_wage_value + _rent))


# ------------------------------------------------------------------ 5. 对赌

func _test_bet() -> void :
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _refund: int = int(_offer.get("bet_refund", 0))

    var _result: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    _check("再短雇一队成功", bool(_result.get("ok", false)), str(_result))

    var _money_before: int = WSData.get_player_money()
    EconomyHireUtils.on_player_battle_victory()
    EconomyHireUtils.on_player_battle_victory()
    _check("打赢 2 场没退款", WSData.get_player_money() == _money_before)
    _check("追踪面板写 2/3", EconomyHireUtils.get_track_row_text().contains("已胜 2/3"), EconomyHireUtils.get_track_row_text())

    EconomyHireUtils.on_player_battle_victory()
    _check("打赢 3 场退了定钱的一半", WSData.get_player_money() == _money_before + _refund, \
            "实际 " + str(WSData.get_player_money() - _money_before) + " 预计 " + str(_refund))

    var _contract_id: String = str(EconomyHireUtils.get_contract_view_list()[0].get("id", ""))
    EconomyHireUtils.dismiss(_contract_id)
    _check("清场后没有临时兵", _temp_count() == 0)


# ------------------------------------------------------------------ 6. 真实存档 → 读档

func _test_save_roundtrip() -> void :
    var _offer: Dictionary = EconomyHireUtils.get_offer(MERCENARY_UID, MERCENARY_COUNT)
    var _rent: int = int(_offer.get("rent_per_period", 0))

    var _result: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    _check("存档前短雇成功", bool(_result.get("ok", false)), str(_result))
    var _expire_day: int = int(_result.get("contract", {}).get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, -1))
    var _size_before: int = _team_size()

    var _save: Dictionary = WSData.get_save_data()
    _check("真实 get_save_data() 里有 economy_data", _save.has("economy_data"))
    var _saved_economy = _save.get("economy_data", {})
    _check("存档里的 economy_data 是字典", _saved_economy is Dictionary)
    if _saved_economy is Dictionary:
        _check("存档里存了临时兵合同", _saved_economy.get(EconomyHireConstants.DATA_KEY_HIRES, null) is Array \
                and _saved_economy.get(EconomyHireConstants.DATA_KEY_HIRES).size() == 1)
        if _saved_economy.get(EconomyHireConstants.DATA_KEY_HIRES, null) is Array and not _saved_economy.get(EconomyHireConstants.DATA_KEY_HIRES).is_empty():
            var _saved_contract: Dictionary = _saved_economy.get(EconomyHireConstants.DATA_KEY_HIRES)[0]
            _check("存档里存了租期（到期日）", int(_saved_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, -1)) == _expire_day, \
                    "实际 " + str(_saved_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, -1)))
            _check("存档里存了定钱", int(_saved_contract.get(EconomyHireConstants.CONTRACT_DEPOSIT_TOTAL, -1)) > 0)
            _check("存档里存了胜场", _saved_contract.has(EconomyHireConstants.CONTRACT_WINS))

    var _saved_team = _save.get("player_data", {}).get("team", [])
    var _saved_temp_count: int = 0
    for _simple_json in _saved_team:
        if _simple_json is Dictionary and str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) != "":
            _saved_temp_count += 1
    _check("存档里临时兵带着标记", _saved_temp_count == MERCENARY_COUNT, "实际 " + str(_saved_temp_count))

    # 清空再读档
    WSData.economy_data = {}
    WSData.load_save_data(_save)
    WSData.refresh_field_wages()

    _check("读档后合同还在", EconomyHireUtils.get_hires().size() == 1)
    _check("读档后租期还在", int(EconomyHireUtils.get_contract_view_list()[0].get("expire_day", -1)) == _expire_day)
    _check("读档后临时兵标记还在", _temp_count() == MERCENARY_COUNT)
    _check("读档后队伍人数不变", _team_size() == _size_before)
    _check("读档后临时兵租金不变", EconomyHireUtils.get_temp_wages_interval() == _rent)

    # 读档后照常跑到期（真实每日链）
    var _day_now: int = int(WSData.get_system_counter())
    for _day in range(_day_now + 1, _expire_day + 1):
        _pass_day(_day)
    _check("读档后照常到期除名", EconomyHireUtils.get_hires().is_empty() and _temp_count() == 0)


# ------------------------------------------------------------------ 7. 老存档

func _test_old_save() -> void :
    var _save: Dictionary = WSData.get_save_data()
    _save.erase("economy_data")
    WSData.load_save_data(_save)
    WSData.refresh_field_wages()

    _check("老存档读取不崩", true)
    _check("老存档 hires 是空数组", EconomyHireUtils.get_hires() is Array and EconomyHireUtils.get_hires().is_empty())
    _check("老存档临时兵租金是 0", EconomyHireUtils.get_temp_wages_interval() == 0)
    _check("老存档追踪面板那一行是空串", EconomyHireUtils.get_track_row_text() == "")

    # 老存档读进来后照常跑一天，不崩
    var _day_now: int = int(WSData.get_system_counter())
    _pass_day(_day_now + 1)
    _check("老存档读完后跑一天不崩", true)
