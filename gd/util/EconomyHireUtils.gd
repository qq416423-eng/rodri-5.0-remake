# 经营支柱 2a: 临时雇佣兵逻辑（并进原版野生雇佣兵对话的「短雇」）
#
# 规则（数值见 EconomyHireConstants / design_round2/方案.md 第五节）：
#   - 计时只用 WSData.system_counter 和 TeamConfig.WAGES_INTERVAL_DAYS，不新建 Timer
#   - 合同放在 WSData.economy_data["hires"]，随存档走；老存档没有这个键时懒初始化成空数组
#   - 临时兵是真实士兵，加进 WSData.player_data.team，士兵 json 上带 econ_hire_id 标记，
#     所以照常占队伍名额（TeamConfig.PLAYER_BASE_NOP_LIMIT）
#   - 定钱在签约时一次扣掉（不退）；租金并入军饷结算：WSData.get_field_wages_interval()
#     会把临时兵租金加进去，maybe_pay_wage() 发饷时一起扣；这里不另起计时器、不自己扣租金
#   - 普通军饷不再重复算临时兵（WSData.refresh_field_wages() 里把临时兵过滤掉）
#   - 租期：从签约当天算起 periods 个周期；发饷日落在 (开始日, 到期日] 内的每次都扣一次，
#     恰好扣 periods 次；到期日当天发完最后一次租金后自动除名（人走，装备和等级一起走）
#   - 到期前 CAPTAIN_TALK_DAYS(10) 天，佣兵队长主动找玩家说话（MWorldScene 进据点时问这里）
#   - 对赌：租期内打赢 BET_WIN_COUNT(3) 场，退一半定钱
#   - 钱一律走 WSData.get_player_money() / update_money()；这里不改钱的计算方式
class_name EconomyHireUtils


# ------------------------------------------------------------------ 读写合同

# economy_data 里的合同列表。老存档没有这个键时补一个空数组。
static func get_hires() -> Array:
    var _data: Dictionary = WSData.economy_data
    var _hires = _data.get(EconomyHireConstants.DATA_KEY_HIRES, null)
    if not (_hires is Array):
        _hires = []
        _data[EconomyHireConstants.DATA_KEY_HIRES] = _hires
    return _hires


static func get_contract_by_id(_contract_id: String) -> Dictionary:
    if _contract_id == "":
        return {}
    for _contract in get_hires():
        if _contract is Dictionary and str(_contract.get(EconomyHireConstants.CONTRACT_ID, "")) == _contract_id:
            return _contract
    return {}


# 是不是临时兵：有标记，而且标记指向的合同还在。
# 合同没了（被放人、租期到、存档丢了 economy_data）就按普通士兵算，不会白拿军饷。
static func is_temp_soldier(_simple_json) -> bool:
    if not (_simple_json is Dictionary):
        return false
    var _contract_id: String = str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, ""))
    if _contract_id == "":
        return false
    return not get_contract_by_id(_contract_id).is_empty()


# 一份合同当前在队伍里还有几个人（战死、被俘的不算）
static func count_contract_soldiers(_contract_id: String) -> int:
    var _count: int = 0
    for _simple_json in WSData.get_player_team_simple_json_list():
        if _simple_json is Dictionary \
                and str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) == _contract_id:
            _count += 1
    return _count


# 一组士兵里有几个临时兵（队伍列表界面打「临时」标记用）
static func count_temp_soldiers(_simple_json_list: Array) -> int:
    var _count: int = 0
    for _simple_json in _simple_json_list:
        if is_temp_soldier(_simple_json):
            _count += 1
    return _count


# 去掉临时兵，只留普通士兵（给普通军饷计算用）。没有合同时原样返回，不复制。
static func filter_non_temp_soldiers(_simple_json_list: Array) -> Array:
    if get_hires().is_empty():
        return _simple_json_list
    var _result: Array = []
    for _simple_json in _simple_json_list:
        if not is_temp_soldier(_simple_json):
            _result.append(_simple_json)
    return _result


# ------------------------------------------------------------------ 定价（每兵）

# 每个兵的买断价：就是游戏里这个兵种的价格（原版买断 = 价格 × 人数）
static func get_buyout_price_per_soldier(_soldier_uid: String) -> int:
    return SoldierUtils.get_price(_soldier_uid)


# 每个兵的定钱 = 买断价 × 1/5
static func get_deposit_per_soldier(_soldier_uid: String) -> int:
    return int(round(float(get_buyout_price_per_soldier(_soldier_uid)) * EconomyHireConstants.DEPOSIT_RATIO))


# 每个兵每期租金 = 该兵一期的军饷 × 2
static func get_rent_per_soldier(_soldier_uid: String) -> int:
    var _wage_per_period: float = SoldierUtils.get_wages_daily(_soldier_uid) * TeamConfig.WAGES_INTERVAL_DAYS
    return int(round(_wage_per_period * EconomyHireConstants.RENT_WAGE_MULTIPLIER))


# 一次短雇的全部数字（对话、测试、追踪都用它，保证一处算、处处一致）
# 返回：buyout_total / deposit_total / rent_per_soldier / rent_per_period /
#       periods / days / total_cost / bet_refund
# 酒馆新签和直接买断共用一份明细。旧约及未配置参照兵种的模组保持原算法。
static func tavern_offer(uid: String, count: int) -> Dictionary:
    var state: Dictionary = WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY, {})
    if not EconomyStage4MercenaryUtils.MERC_TO_REGULAR_REF.has(uid) or not EconomyStage4MercenaryUtils.is_enabled(state):
        return get_offer(uid, count)
    var offer := EconomyStage4MercenaryUtils.get_v2_offer(uid, count)
    offer.deposit_total = offer.sign_fee_total
    offer.buyout_total = maxi(offer.conversion_floor, offer.sign_fee_total + offer.ref_base_price * count)
    return offer


static func sign_at_tavern(uid: String, count: int) -> Dictionary:
    var offer := tavern_offer(uid, count)
    if not offer.has("contract_version"):
        return hire(uid, count)
    return EconomyStage4MercenaryUtils.hire_v2(uid, count, offer.periods, {}, EconomyMarketBgUtils.get_state())


static func pay_tavern_buyout(uid: String, count: int, shown: int) -> bool:
    if count <= 0 or not GlobalSoldierInfo.soldier_dic.has(uid):
        return false
    var offer := tavern_offer(uid, count)
    var space := get_troop_remain()
    if shown != offer.buyout_total or (space >= 0 and count > space) or not WSData.update_money(-shown, true):
        return false
    if offer.has("contract_version"):
        var state := EconomyMarketBgUtils.get_state()
        var wallets: Dictionary = EconomyStage4MercenaryUtils.ensure_stage4_state(state).merc_wallets
        var payee := "merc_guild_" + uid
        wallets[payee] = int(wallets.get(payee, 0)) + shown
        state.player_net_cash_out += shown
    EconomyUtils.record_spend(shown, EconomyConstants.CATEGORY_OTHER_SPEND)
    return true


static func get_offer(_soldier_uid: String, _count: int) -> Dictionary:
    var _buyout_per_soldier: int = get_buyout_price_per_soldier(_soldier_uid)
    var _deposit_per_soldier: int = get_deposit_per_soldier(_soldier_uid)
    var _rent_per_soldier: int = get_rent_per_soldier(_soldier_uid)
    var _periods: int = EconomyHireConstants.PERIODS
    var _deposit_total: int = _deposit_per_soldier * _count
    var _rent_per_period: int = _rent_per_soldier * _count
    return {
        "soldier_uid": _soldier_uid,
        "count": _count,
        "buyout_total": _buyout_per_soldier * _count,
        "deposit_per_soldier": _deposit_per_soldier,
        "deposit_total": _deposit_total,
        "rent_per_soldier": _rent_per_soldier,
        "rent_per_period": _rent_per_period,
        "periods": _periods,
        "days": _periods * TeamConfig.WAGES_INTERVAL_DAYS,
        "total_cost": _deposit_total + _rent_per_period * _periods,
        "bet_refund": int(round(float(_deposit_total) * EconomyHireConstants.BET_REFUND_RATIO)),
    }


# ------------------------------------------------------------------ 费用

# 一份合同当前每周期要付多少：在队人数 × 每个兵每期租金
static func get_contract_cost_per_period(_contract: Dictionary) -> int:
    if _contract.is_empty():
        return 0
    var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
    if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
        var last_day := int(_contract[EconomyHireConstants.CONTRACT_EXPIRE_DAY])
        return count_contract_soldiers(_contract_id) * EconomyStage4MercenaryUtils.get_v2_rate_for_day(_contract, last_day)
    return count_contract_soldiers(_contract_id) * int(_contract.get(EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER, 0))


# 续约后每周期要付多少（租金加两成）。只用来给对话显示数字，真正改价在 hire() 里。
static func get_renew_rent_per_period(_contract: Dictionary) -> int:
    if _contract.is_empty():
        return 0
    var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
    var _rent: int = int(_contract.get(EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER, 0))
    if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
        return count_contract_soldiers(_contract_id) * EconomyStage4MercenaryUtils.renewal_rate(_contract)
    var _new_rent: int = int(round(float(_rent) * EconomyHireConstants.RENEW_RENT_RATIO))
    return count_contract_soldiers(_contract_id) * _new_rent


# 所有临时兵当前每周期合计租金。WSData.get_field_wages_interval() 会把它加进军饷。
static func get_temp_wages_interval() -> int:
    var _hires: Array = get_hires()
    if _hires.is_empty():
        return 0

    # 先数一遍队伍，避免「合同数 × 队伍人数」的重复扫描
    var _count_by_id: Dictionary = {}
    for _simple_json in WSData.get_player_team_simple_json_list():
        if not (_simple_json is Dictionary):
            continue
        var _contract_id: String = str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, ""))
        if _contract_id == "":
            continue
        _count_by_id[_contract_id] = int(_count_by_id.get(_contract_id, 0)) + 1

    var _total: int = 0
    for _contract in _hires:
        if not (_contract is Dictionary):
            continue
        if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
            _total += EconomyStage4MercenaryUtils.preview_v2_wage_due(_contract)
            continue
        # 租期内的周期数已经付满就不再计费（防止同一天重复记账）
        if int(_contract.get(EconomyHireConstants.CONTRACT_CHARGED_PERIODS, 0)) \
                >= int(_contract.get(EconomyHireConstants.CONTRACT_PERIODS, 0)):
            continue
        var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
        _total += int(_count_by_id.get(_contract_id, 0)) \
                * int(_contract.get(EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER, 0))
    return _total


# 混编队军饷明细（供军饷详情界面单列常备饷、短雇租金与最近到期人数）
static func get_temp_wages_breakdown() -> Dictionary:
    var _hires: Array = get_hires()
    var _temp_rent: int = get_temp_wages_interval()
    var _total_temp_soldiers: int = 0
    var _nearest_days: int = -1
    var _nearest_count: int = 0
    for _contract in _hires:
        if not (_contract is Dictionary):
            continue
        var _cid: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
        var _cnt: int = count_contract_soldiers(_cid)
        if _cnt <= 0:
            continue
        _total_temp_soldiers += _cnt
        var _dl: int = maxi(get_days_left(_contract), 0)
        if _nearest_days < 0 or _dl < _nearest_days:
            _nearest_days = _dl
            _nearest_count = _cnt
        elif _dl == _nearest_days:
            _nearest_count += _cnt
    return {
        "temp_wages": _temp_rent,
        "temp_soldiers": _total_temp_soldiers,
        "nearest_expire_days": _nearest_days,
        "nearest_expire_count": _nearest_count,
    }


# 一份合同还剩几天到期（到期日当天是 0，那天发完租金就离队）
static func get_days_left(_contract: Dictionary) -> int:
    return int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0)) - int(WSData.get_system_counter())


# 按现在的人（等级、装备）重算买断价：把合同里还在队的兵逐个估值再相加。
# 估值走的是 SoldierUtils 的战力定价（练出来的等级、身上的装备都算进去）。
# 下限是「签约时的买断价 × 现在还在队的人数」：战力定价对白板新兵低于兵种价，
# 不兜底的话「短雇 + 到期买断」会比一开始就买断还便宜，买断就变成冤大头选项了。
static func get_buyout_price_now(_contract_id: String) -> int:
    var _contract: Dictionary = get_contract_by_id(_contract_id)
    if _contract.is_empty():
        return 0

    var _count: int = 0
    var _total: int = 0
    for _simple_json in WSData.get_player_team_simple_json_list():
        if not (_simple_json is Dictionary) \
                or str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) != _contract_id:
            continue
        _count += 1
        _total += int(SoldierUtils.get_combat_power_and_price_by_json(_simple_json).get("price", 0))

    var _floor: int = int(_contract.get(EconomyHireConstants.CONTRACT_BUYOUT_PER_SOLDIER, 0)) * _count
    return maxi(_total, _floor)


# ------------------------------------------------------------------ 队伍名额

# 队伍还能再装几个人。没有队伍节点（纯逻辑测试）时返回 -1，表示不限制。
static func get_troop_remain() -> int:
    var _node = WSData.get_player_team_node()
    if not CommonUtils.is_not_null(_node):
        return -1
    return WSData.get_player_remaining_troop_capacity_nop()


# ------------------------------------------------------------------ 签约 / 续约

# 短雇签约。成功时返回 {"ok": true, "contract": 合同}。
#   - 定钱在签约时扣（不退）；租金随发饷一起扣，这里不扣
#   - _renew_contract_id 非空表示「续 20 天」：租金加两成、租期加一期、到期日往后推，
#     全部写进合同（对话里只显示数字，不改价）
static func hire(_soldier_uid: String, _count: int, _renew_contract_id: String = "") -> Dictionary:
    if _renew_contract_id != "":
        return _renew_contract(_renew_contract_id)

    if _count <= 0:
        return {"ok": false, "reason": EconomyHireConstants.REASON_EMPTY}
    if not GlobalSoldierInfo.soldier_dic.has(_soldier_uid):
        return {"ok": false, "reason": EconomyHireConstants.REASON_UNKNOWN_SOLDIER}

    var _remain: int = get_troop_remain()
    if _remain >= 0 and _remain < _count:
        return {"ok": false, "reason": EconomyHireConstants.REASON_TROOP_LIMIT, "remain": _remain}

    var _offer: Dictionary = get_offer(_soldier_uid, _count)
    var _deposit: int = int(_offer.get("deposit_total", 0))
    if WSData.get_player_money() < _deposit:
        return {"ok": false, "reason": EconomyHireConstants.REASON_NO_MONEY, "deposit": _deposit}

    # 定钱：签约即扣，不退
    if not WSData.update_money( - _deposit, true):
        return {"ok": false, "reason": EconomyHireConstants.REASON_NO_MONEY, "deposit": _deposit}

    var _today: int = int(WSData.get_system_counter())
    var _periods: int = int(_offer.get("periods", EconomyHireConstants.PERIODS))
    var _contract: Dictionary = {
        EconomyHireConstants.CONTRACT_ID: CommonUtils.generate_uuid(EconomyHireConstants.CONTRACT_ID_PREFIX),
        EconomyHireConstants.CONTRACT_SOLDIER_UID: _soldier_uid,
        EconomyHireConstants.CONTRACT_NAME: SoldierUtils.get_json_by_uid(_soldier_uid).get("name", ""),
        EconomyHireConstants.CONTRACT_COUNT_AT_SIGN: _count,
        EconomyHireConstants.CONTRACT_BUYOUT_PER_SOLDIER: int(_offer.get("buyout_total", 0)) / _count,
        EconomyHireConstants.CONTRACT_DEPOSIT_TOTAL: _deposit,
        EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER: int(_offer.get("rent_per_soldier", 0)),
        EconomyHireConstants.CONTRACT_PERIODS: _periods,
        EconomyHireConstants.CONTRACT_START_DAY: _today,
        EconomyHireConstants.CONTRACT_EXPIRE_DAY: _today + _periods * TeamConfig.WAGES_INTERVAL_DAYS,
        EconomyHireConstants.CONTRACT_CHARGED_PERIODS: 0,
        EconomyHireConstants.CONTRACT_LAST_CHARGE_DAY: -1,
        EconomyHireConstants.CONTRACT_WARN_DAY: -1,
        EconomyHireConstants.CONTRACT_WINS: 0,
        EconomyHireConstants.CONTRACT_BET_PAID: false,
        EconomyHireConstants.CONTRACT_TALK_DAY: -1,
        EconomyHireConstants.CONTRACT_RENEW_COUNT: 0,
    }

    var _soldier_list: Array = []
    for _index in range(_count):
        var _simple_json: Dictionary = SoldierUtils.generate_repair_simple_json(_soldier_uid)
        _simple_json[EconomyHireConstants.SOLDIER_FIELD_HIRE_ID] = _contract[EconomyHireConstants.CONTRACT_ID]
        _soldier_list.append(_simple_json)

    # 用现有的加兵接口进队伍，不碰队伍自己的代码
    WSData.add_soldier(_soldier_list)
    get_hires().append(_contract)
    _refresh_team()

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.TEMP_HIRE_SIGNED,
        [
            _count,
            str(_contract[EconomyHireConstants.CONTRACT_NAME]),
            _deposit,
            int(_offer.get("rent_per_period", 0)),
            _periods * TeamConfig.WAGES_INTERVAL_DAYS,
        ]
    )
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)

    return {"ok": true, "contract": _contract, "reason": ""}


# 续 20 天：租金加两成写进合同，租期加一期，到期日往后推。
# 不另收钱：新的租金随发饷一起扣。
static func _renew_contract(_contract_id: String) -> Dictionary:
    var _contract: Dictionary = get_contract_by_id(_contract_id)
    if _contract.is_empty():
        return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT}
    if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
        return EconomyStage4MercenaryUtils.renew_v2_contract(_contract_id, EconomyHireConstants.RENEW_PERIODS)
    if count_contract_soldiers(_contract_id) <= 0:
        return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT}

    var _old_rent: int = int(_contract.get(EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER, 0))
    var _new_rent: int = int(round(float(_old_rent) * EconomyHireConstants.RENEW_RENT_RATIO))
    if _new_rent <= _old_rent:
        _new_rent = _old_rent + 1

    var _add_periods: int = EconomyHireConstants.RENEW_PERIODS
    _contract[EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER] = _new_rent
    _contract[EconomyHireConstants.CONTRACT_PERIODS] = \
            int(_contract.get(EconomyHireConstants.CONTRACT_PERIODS, 0)) + _add_periods
    _contract[EconomyHireConstants.CONTRACT_EXPIRE_DAY] = \
            int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0)) \
            + _add_periods * TeamConfig.WAGES_INTERVAL_DAYS
    _contract[EconomyHireConstants.CONTRACT_RENEW_COUNT] = \
            int(_contract.get(EconomyHireConstants.CONTRACT_RENEW_COUNT, 0)) + 1
    # 续过一次之后，新的一段租期还能再提醒一次
    _contract[EconomyHireConstants.CONTRACT_TALK_DAY] = -1
    _contract[EconomyHireConstants.CONTRACT_WARN_DAY] = -1

    _refresh_team()

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.TEMP_HIRE_RENEWED,
        [
            str(_contract.get(EconomyHireConstants.CONTRACT_NAME, "")),
            _add_periods * TeamConfig.WAGES_INTERVAL_DAYS,
            get_contract_cost_per_period(_contract),
        ]
    )
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)

    return {"ok": true, "contract": _contract, "reason": ""}


# ------------------------------------------------------------------ 放人 / 买断

# 放人：队伍里的临时兵离队（装备和练出的等级一起走），合同作废，已付的定钱和租金不退。
static func dismiss(_contract_id: String) -> Dictionary:
    var _contract: Dictionary = get_contract_by_id(_contract_id)
    if _contract.is_empty():
        return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT, "removed": 0}
    if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
        return EconomyStage4MercenaryUtils.terminate_v2_contract(_contract_id, "dismiss")

    var _name: String = str(_contract.get(EconomyHireConstants.CONTRACT_NAME, ""))
    var _removed: int = _remove_contract_soldiers(_contract_id)
    _erase_contract(_contract_id)
    _refresh_team()

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.TEMP_HIRE_DISMISS,
        [_name, _removed]
    )
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)

    return {"ok": true, "reason": "", "removed": _removed}


# 买断：按现等级、现装备重算价格，付钱以后人留下，合同作废（标记摘掉，从此是普通士兵）。
static func buyout(_contract_id: String) -> Dictionary:
    var _contract: Dictionary = get_contract_by_id(_contract_id)
    if _contract.is_empty():
        return {"ok": false, "reason": EconomyHireConstants.REASON_NO_CONTRACT, "price": 0}
    if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
        return EconomyStage4MercenaryUtils.convert_v2_to_regular(_contract_id)

    var _count: int = count_contract_soldiers(_contract_id)
    if _count <= 0:
        # 人都没了：合同直接作废，不收钱
        _erase_contract(_contract_id)
        _refresh_team()
        return {"ok": true, "reason": "", "price": 0, "count": 0}

    var _price: int = get_buyout_price_now(_contract_id)
    if WSData.get_player_money() < _price:
        return {
            "ok": false,
            "reason": EconomyHireConstants.REASON_NO_MONEY,
            "price": _price,
            "count": _count,
        }

    if not WSData.update_money( - _price, true):
        return {
            "ok": false,
            "reason": EconomyHireConstants.REASON_NO_MONEY,
            "price": _price,
            "count": _count,
        }

    _clear_contract_soldiers(_contract_id)
    _erase_contract(_contract_id)
    _refresh_team()

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.TEMP_HIRE_BUYOUT,
        [str(_contract.get(EconomyHireConstants.CONTRACT_NAME, "")), _count, _price]
    )
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)

    return {"ok": true, "reason": "", "price": _price, "count": _count}


# ------------------------------------------------------------------ 对赌

# 打赢一场：每份在队的合同记一场；满 BET_WIN_COUNT 场退一半定钱（只退一次）。
# 打赢一场：每份在队的合同记一场（只算签约后头 60 天）；满 BET_WIN_COUNT 场退一半定钱（只退一次）。
static func on_player_battle_victory() -> void :
    var _hires: Array = get_hires()
    if _hires.is_empty():
        return

    for _contract in _hires:
        if not (_contract is Dictionary):
            continue
        if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
            continue
        if bool(_contract.get(EconomyHireConstants.CONTRACT_BET_PAID, false)):
            continue
        var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
        if count_contract_soldiers(_contract_id) <= 0:
            continue

        # 审核（2a）：对赌只算签约后的头 60 天。续约出来的日子不再计入，也不退款
        var _bet_end_day: int = int(_contract.get(EconomyHireConstants.CONTRACT_START_DAY, 0)) \
                + EconomyHireConstants.PERIODS * TeamConfig.WAGES_INTERVAL_DAYS
        if int(WSData.get_system_counter()) >= _bet_end_day:
            continue

        var _wins: int = int(_contract.get(EconomyHireConstants.CONTRACT_WINS, 0)) + 1
        _contract[EconomyHireConstants.CONTRACT_WINS] = _wins
        if _wins < EconomyHireConstants.BET_WIN_COUNT:
            continue

        var _refund: int = int(round(
            float(int(_contract.get(EconomyHireConstants.CONTRACT_DEPOSIT_TOTAL, 0)))
            * EconomyHireConstants.BET_REFUND_RATIO
        ))
        _contract[EconomyHireConstants.CONTRACT_BET_PAID] = true
        if _refund > 0:
            WSData.update_money(_refund, true)
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.TEMP_HIRE_BET_REFUND,
            [str(_contract.get(EconomyHireConstants.CONTRACT_NAME, "")), _refund]
        )


# ------------------------------------------------------------------ 每日钩子

# 每天在每日结算链的最后调用一次（发饷之后）。
# 做三件事：发饷日给合同记一笔已付周期；到期日自动除名；进入队长提醒窗口时提示一次。
static func on_day_pass() -> void :
    var _hires: Array = get_hires()
    if _hires.is_empty():
        return

    var _today: int = int(WSData.get_system_counter())
    var _wage_paid_today: bool = _is_wage_paid_today()
    var _expired_id_list: Array = []
    var remaining_debt: int = WSData.get_unpaid_wages()

    for _contract in _hires:
        if not (_contract is Dictionary):
            continue
        var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
        var _start_day: int = int(_contract.get(EconomyHireConstants.CONTRACT_START_DAY, 0))
        var _expire_day: int = int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0))

        if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
            EconomyStage4MercenaryUtils.accrue_v2_contract_to_day(_contract, _today)
            if _wage_paid_today and _today > _start_day and _today <= _expire_day:
                var settlement := EconomyStage4MercenaryUtils.record_v2_payday_settlement(_contract, _today, remaining_debt)
                remaining_debt = maxi(0, remaining_debt - int(settlement.unpaid_now))
            if _today >= _expire_day:
                _expired_id_list.append(_contract_id)
            else:
                _maybe_warn(_contract, _today)
            continue

        # 记账：今天真的发了饷，且今天落在 (开始日, 到期日] 内
        if _wage_paid_today and _today > _start_day and _today <= _expire_day \
                and int(_contract.get(EconomyHireConstants.CONTRACT_LAST_CHARGE_DAY, -1)) != _today:
            _contract[EconomyHireConstants.CONTRACT_CHARGED_PERIODS] = \
                    int(_contract.get(EconomyHireConstants.CONTRACT_CHARGED_PERIODS, 0)) + 1
            _contract[EconomyHireConstants.CONTRACT_LAST_CHARGE_DAY] = _today

        if _today >= _expire_day:
            _expired_id_list.append(_contract_id)
        else:
            _maybe_warn(_contract, _today)

    if _expired_id_list.is_empty():
        return

    for _contract_id: String in _expired_id_list:
        var _c_exp: Dictionary = get_contract_by_id(_contract_id)
        if EconomyStage4MercenaryUtils.is_v2_contract(_c_exp):
            EconomyStage4MercenaryUtils.terminate_v2_contract(_contract_id, "expired")
        else:
            _expire_contract(_contract_id)
    _refresh_team()


# ------------------------------------------------------------------ 队长提醒

# 该不该弹「佣兵队长」的对话：返回合同 id，不需要弹时返回空串。
# 条件：还剩 CAPTAIN_TALK_DAYS 天以内、人还在队里、这一段租期还没提醒过。
static func get_captain_talk_contract_id() -> String:
    var _today: int = int(WSData.get_system_counter())
    for _contract in get_hires():
        if not (_contract is Dictionary):
            continue
        var _days_left: int = get_days_left(_contract)
        if _days_left <= 0 or _days_left > EconomyHireConstants.CAPTAIN_TALK_DAYS:
            continue
        if int(_contract.get(EconomyHireConstants.CONTRACT_TALK_DAY, -1)) == _today:
            continue
        var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
        if count_contract_soldiers(_contract_id) <= 0:
            continue
        return _contract_id
    return ""


# 记下今天已经找过玩家说话（同一天不重复弹）
static func mark_captain_talked(_contract_id: String) -> void :
    var _contract: Dictionary = get_contract_by_id(_contract_id)
    if _contract.is_empty():
        return
    _contract[EconomyHireConstants.CONTRACT_TALK_DAY] = int(WSData.get_system_counter())


# 玩家还没决定（比如买断钱不够）时把提醒标记清掉，下次进据点还能再问
static func clear_captain_talked(_contract_id: String) -> void :
    var _contract: Dictionary = get_contract_by_id(_contract_id)
    if _contract.is_empty():
        return
    _contract[EconomyHireConstants.CONTRACT_TALK_DAY] = -1


# ------------------------------------------------------------------ 追踪面板

# 追踪面板上那一行。没有合同时返回空串。
# 例：「佣兵 3 人 · 已胜 2/3 · 期限剩 40 天」
static func get_track_row_text() -> String:
    var _hires: Array = get_hires()
    if _hires.is_empty():
        return ""

    var _count: int = 0
    var _wins: int = 0
    var _days_left: int = -1
    for _contract in _hires:
        if not (_contract is Dictionary):
            continue
        var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
        _count += count_contract_soldiers(_contract_id)
        _wins = maxi(_wins, int(_contract.get(EconomyHireConstants.CONTRACT_WINS, 0)))
        var _contract_days_left: int = get_days_left(_contract)
        if _days_left < 0 or _contract_days_left < _days_left:
            _days_left = _contract_days_left

    if _count <= 0:
        return ""

    return StringUtils.replace(
        EconomyTextConstants.HIRE_TRACK_ROW,
        [
            _count,
            mini(_wins, EconomyHireConstants.BET_WIN_COUNT),
            EconomyHireConstants.BET_WIN_COUNT,
            maxi(_days_left, 0),
        ]
    )


# ------------------------------------------------------------------ 界面 / 测试用

# 当前的合同（给测试用）。count 是现在还在队伍里的人数。
static func get_contract_view_list() -> Array:
    var _result: Array = []
    for _contract in get_hires():
        if not (_contract is Dictionary):
            continue
        var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
        _result.append({
            "id": _contract_id,
            "name": str(_contract.get(EconomyHireConstants.CONTRACT_NAME, "")),
            "soldier_uid": str(_contract.get(EconomyHireConstants.CONTRACT_SOLDIER_UID, "")),
            "count": count_contract_soldiers(_contract_id),
            "count_at_sign": int(_contract.get(EconomyHireConstants.CONTRACT_COUNT_AT_SIGN, 0)),
            "deposit_total": int(_contract.get(EconomyHireConstants.CONTRACT_DEPOSIT_TOTAL, 0)),
            "rent_per_soldier": int(_contract.get(EconomyHireConstants.CONTRACT_RENT_PER_SOLDIER, 0)),
            "rent_per_period": get_contract_cost_per_period(_contract),
            "buyout_now": get_buyout_price_now(_contract_id),
            "periods": int(_contract.get(EconomyHireConstants.CONTRACT_PERIODS, 0)),
            "charged_periods": int(_contract.get(EconomyHireConstants.CONTRACT_CHARGED_PERIODS, 0)),
            "start_day": int(_contract.get(EconomyHireConstants.CONTRACT_START_DAY, 0)),
            "expire_day": int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0)),
            "days_left": get_days_left(_contract),
            "wins": int(_contract.get(EconomyHireConstants.CONTRACT_WINS, 0)),
            "bet_paid": bool(_contract.get(EconomyHireConstants.CONTRACT_BET_PAID, false)),
            "renew_count": int(_contract.get(EconomyHireConstants.CONTRACT_RENEW_COUNT, 0)),
        })
    return _result


# ------------------------------------------------------------------ 内部

static func _is_wage_paid_today() -> bool:
    var _today: int = int(WSData.get_system_counter())
    if _today % TeamConfig.WAGES_INTERVAL_DAYS != 0:
        return false
    return is_equal_approx(float(WSData.last_wage_date_counter), float(WSData.get_system_counter()))


# 进入队长提醒窗口的第一天提示一次（之后靠队长对话和追踪面板那一行）
static func _maybe_warn(_contract: Dictionary, _today: int) -> void :
    var _days_left: int = int(_contract.get(EconomyHireConstants.CONTRACT_EXPIRE_DAY, 0)) - _today
    if _days_left != EconomyHireConstants.CAPTAIN_TALK_DAYS:
        return
    if int(_contract.get(EconomyHireConstants.CONTRACT_WARN_DAY, -1)) == _today:
        return

    var _contract_id: String = str(_contract.get(EconomyHireConstants.CONTRACT_ID, ""))
    if count_contract_soldiers(_contract_id) <= 0:
        return

    _contract[EconomyHireConstants.CONTRACT_WARN_DAY] = _today
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.TEMP_HIRE_EXPIRE_WARNING,
        [str(_contract.get(EconomyHireConstants.CONTRACT_NAME, "")), _days_left]
    )


static func _expire_contract(_contract_id: String) -> void :
    var _contract: Dictionary = get_contract_by_id(_contract_id)
    var _name: String = str(_contract.get(EconomyHireConstants.CONTRACT_NAME, ""))
    var _removed: int = _remove_contract_soldiers(_contract_id)
    _erase_contract(_contract_id)

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.TEMP_HIRE_EXPIRED,
        [_name, _removed]
    )


# 把队伍里属于这份合同的临时兵移除，返回移除的人数。
# 队伍数组就是 WSData.player_data.team（队伍节点用的是同一份数据），这里只删数组里的条目。
static func _remove_contract_soldiers(_contract_id: String) -> int:
    var _team: Array = WSData.get_player_team_simple_json_list()
    var _removed: int = 0
    var _index: int = _team.size() - 1
    while _index >= 0:
        var _simple_json = _team[_index]
        if _simple_json is Dictionary \
                and str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) == _contract_id:
            _team.remove_at(_index)
            _removed += 1
        _index -= 1
    return _removed


# 买断：人留下，只摘掉临时兵标记
static func _clear_contract_soldiers(_contract_id: String) -> void :
    for _simple_json in WSData.get_player_team_simple_json_list():
        if not (_simple_json is Dictionary):
            continue
        if str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) == _contract_id:
            _simple_json.erase(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID)


static func _erase_contract(_contract_id: String) -> void :
    var _hires: Array = get_hires()
    var _index: int = _hires.size() - 1
    while _index >= 0:
        var _contract = _hires[_index]
        if _contract is Dictionary and str(_contract.get(EconomyHireConstants.CONTRACT_ID, "")) == _contract_id:
            _hires.remove_at(_index)
        _index -= 1


# 队伍变了之后：刷新军饷缓存和地图上的队伍显示
static func _refresh_team() -> void :
    WSData.refresh_field_wages()
    var _node = WSData.get_player_team_node()
    if CommonUtils.is_not_null(_node):
        _node.refresh_team_info(false)
