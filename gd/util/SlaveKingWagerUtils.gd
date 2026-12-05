# KING: 奴隶王玩法结算工具(搬运自6.0x), 赌王/卖王全部数值与落账逻辑集中于此
const KING_UID: String = "minor_hero_0013"
const KING_TEAM_NAME: String = "奴隶王"
const WAGER_STAKE: int = 65000
const WAGER_POWER_FACTOR: float = 1.35
const KING_UNIT_TREE_CODE: String = "JUDICATOR_OF_THE_SHACKLE_KING"




# KING: 赌王前置条件(未卖/未入队/未在俘虏队里)
static func can_wager()-> bool:
    if is_king_sold():
        return false
    if WSData.has_hero_in_team(KING_UID):
        return false
    return not is_king_in_player_capture()


# KING: 奴隶王是否已被卖给收藏家
static func is_king_sold()-> bool:
    return bool(DialogueCustomUtils.duel_host_data().get("king_sold", false))

# KING: 奴隶王是否已在玩家俘虏队中
static func is_king_in_player_capture()-> bool:
    for _simple_json: Dictionary in WSData.get_capture():
        if not(_simple_json is Dictionary) or bool(_simple_json.get("is_deleted", false)):
            continue
        if str(_simple_json.get("uid", "")) == KING_UID \
        and SoldierUtils.is_hero_by_simple_json(_simple_json):
            return true
    return false


static func can_afford_stake()-> bool:
    return WSData.get_player_money() >= WAGER_STAKE


static func get_wager_pitch_str()-> String:
    return "他叫奴隶王, 血沙看台三十年不败。押上你的俘虏队跟他打一场: 赢了, 王归你; 输了, 保证金%d金归场子。七天的场子照算一场。" % WAGER_STAKE


static func get_stake_not_enough_str()-> String:
    return "（薇拉瞥了一眼你的钱袋, 摇了摇头）保证金%d金, 少一个子儿都不行。攒够了再来找我去赌王。" % WAGER_STAKE




# KING: 开赌: 组队+建对手队(王领队)+建对决状态, 走已有对决系统
static func confirm_wager()-> void:
    var _state: Dictionary = DialogueCustomUtils._duel_host_state
    if int(_state.get("stage", 0)) == 1:
        return
    if not DialogueCustomUtils.duel_host_can_start_match():
        return
    if not can_wager() or not can_afford_stake():
        return
    var _draft: Dictionary = DialogueCustomUtils._duel_host_draft
    var _count: int = int(_draft.get("count", 0))
    if not DialogueCustomUtils.duel_host_count_ok(_count):
        return
    var _picked: Array = DialogueCustomUtils.duel_host_pick_slaves_by_strategy(
        _count,
        int(_draft.get("strategy", DialogueCustomUtils.DUEL_HOST_ROSTER_STRATEGY_ELITE)),
        str(_draft.get("pref_uid", ""))
    )
    var _my_team: Array = _picked[0]
    if _my_team.is_empty():
        return

    # BUGFIX-保证金预扣: 原版(v60x同款)开赌不扣钱、输了才扣 min(当前,65000) →
    # 开赌→先等等→去花钱→再开打→输了只赔剩余, 保证金成了「无成本期权」。
    # 改为开赌即预扣全额 65000(选队成立后、建队前), 赢了 _capture_king 不动(分文未动文案仍成立),
    # 输了 _confiscate_stake 只再扣差额(已预扣部分不重复算)。同步记账 stake_paid。
    WSData.update_money(- WAGER_STAKE, true)
    DialogueCustomUtils._duel_host_state["stake_paid"] = true

    DialogueCustomUtils.duel_host_log_match()

    TeamUtils.repair_simple_json(_my_team)
    var _king_team: Array = _build_king_team(_count, _my_team)
    if _king_team.is_empty():
        return
    var _my_power: int = SoldierUtils.get_combat_power_total_by_simple_json_list(_my_team)
    var _enemy_power: int = SoldierUtils.get_combat_power_total_by_simple_json_list(_king_team)

    DialogueCustomUtils._duel_host_match_seq += 1
    DialogueCustomUtils._duel_host_draft = {}
    DialogueCustomUtils._duel_host_state = {
        "match_id": DialogueCustomUtils._duel_host_match_seq,
        "mode": 2,
        "count": _count,
        "stake": WAGER_STAKE,
        "fighters": [
            {"name": "你的俘虏", "power": _my_power, "weapon": "", "team": _my_team},
            {"name": KING_TEAM_NAME, "power": _enemy_power, "weapon": "", "team": _king_team},
        ],
        "bet_index": 0,
        "bet_amount": 0,
        "bet_odds": 0.0,
        "bet_valid": true,
        "stage": 1,
        "champion_index": -1,
        "bet_won": false,
        "payout_amount": 0,
        "paid": true,
        "prize_rate": 0.0,
        "battle_running": false,
        "result_announced": false,
    }


# KING: 王队构建: 王本人+按玩家有效战力×1.35补齐的陪打
static func _build_king_team(_count: int, _my_team: Array)-> Array:
    var _aim_total: int = int(
        float(DialogueCustomUtils._duel_host_effective_power(_my_team)) * WAGER_POWER_FACTOR
    )
    var _king_single: Array = [{"uid": KING_UID}]
    TeamUtils.repair_simple_json(_king_single)
    var _king_power: int = SoldierUtils.get_combat_power_total_by_simple_json_list(_king_single)
    var _soldier_nop: int = maxi(_count - 1, 1)
    var _soldier_aim: int = maxi(_aim_total - _king_power, 1)
    var _build: Array = DialogueCustomUtils._duel_host_build_matching_enemy_team(
        _soldier_nop, _soldier_aim
    )
    var _team: Array = _build[0]
    if not(_team is Array):
        return[]
    _team.push_front({"uid": KING_UID, "is_leader": true})
    TeamUtils.repair_simple_json(_team)
    return _team




# KING: 赌王结算回调: 胜则俘王, 负则没收保证金
static func on_wager_battle_end(_ally_won: bool)-> void:
    var _msg: String = ""
    if _ally_won:
        _msg = _capture_king()
    else:
        _msg = _confiscate_stake()
    var _state: Dictionary = DialogueCustomUtils._duel_host_state
    _state["paid"] = true
    _state["result_announced"] = true
    DialogueCustomUtils._duel_host_result_message = _msg


static func _capture_king()-> String:
    var _hero_json: Dictionary = SoldierUtils.get_json_by_hero_uid(KING_UID)
    SoldierUtils.handle_hero_is_captured_by_json(_hero_json, true)
    WSData.capture_enemy([{
        "uid": KING_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
        "is_captured": true,
    }])
    GlobalMessageInterface.add_capture_hero_message(KING_UID)
    return "血沙场落幕! 你的俘虏掀翻了%s! 看台易主——%s成了你的俘虏, 保证金分文未动。" % [
        KING_TEAM_NAME, KING_TEAM_NAME,
    ]


static func _confiscate_stake()-> String:
    # BUGFIX-保证金预扣配套: confirm_wager 已预扣 65000, 此处不再重复扣(否则双倍没收)。
    if bool(DialogueCustomUtils._duel_host_state.get("stake_paid", false)):
        DialogueCustomUtils._duel_host_state["stake_paid"] = false
        return "血沙场落幕! 你的俘虏倒在了%s刀下, %d金保证金归了场子。" % [
            KING_TEAM_NAME, WAGER_STAKE, 
        ]
    # 兼容旧存档/异常时序(未走预扣分支): 按原版逻辑现扣
    var _deduct: int = mini(WSData.get_player_money(), WAGER_STAKE)
    if _deduct > 0:
        WSData.update_money(- _deduct, true)
    if _deduct >= WAGER_STAKE:
        return "血沙场落幕! 你的俘虏倒在了%s刀下, %d金保证金归了场子。" % [KING_TEAM_NAME, WAGER_STAKE]
    return "血沙场落幕! 你的俘虏倒在了%s刀下, 钱袋被刮了个干净——%d金保证金全归了场子。" % [
        KING_TEAM_NAME, _deduct,
    ]




static func collector_can_buy()-> bool:
    if is_king_sold():
        return false
    if not DialogueCustomUtils.player_is_in_black_fang():
        return false
    return is_king_in_player_capture()


static func get_sale_price_amount()-> int:
    return SoldierUtils.get_hero_capture_ransom_amount(KING_UID)


# KING: 卖王给收藏家: 移除俘虏+解锁枷王裁决者兵种树
static func sell_king_to_collector()-> int:
    if not collector_can_buy():
        return -1
    var _price: int = SoldierUtils.get_hero_capture_ransom_amount(KING_UID)
    var _capture: Array = WSData.get_capture()
    for _index in range(_capture.size() - 1, -1, -1):
        var _simple_json: Dictionary = _capture[_index]
        if str(_simple_json.get("uid", "")) == KING_UID:
            _capture.remove_at(_index)
            break
    SoldierUtils.handle_hero_is_captured_by_json(
        SoldierUtils.get_json_by_hero_uid(KING_UID), false
    )
    DialogueCustomUtils.duel_host_data()["king_sold"] = true
    if _price > 0:
        WSData.update_money(_price, true)
    WSData.unlock_unit_tree(KING_UNIT_TREE_CODE, true)
    GlobalMessageInterface.add_message_unlock_tree_unit(KING_UNIT_TREE_CODE)
    return _price