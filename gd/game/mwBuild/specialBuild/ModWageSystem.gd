# MOD: 设施工人额外军饷系统
# 独立文件, 不塞入MWorldScene.gd
#
# 核心思路: 不自行估算士兵日饷, 而是直接利用原版军饷系统:
#   1. 记录 WSData.maybe_pay_wage() 调用前的玩家金币
#   2. 原版扣完军饷后, 金币差额 = 原版总军饷
#   3. 按设施工人数占队伍总士兵数的比例, 推算设施工人的基础军饷
#   4. 设施工人不在队伍中, 原版不扣他们的军饷, 所以需扣 120% (基础100%+额外20%)
#
# 调用方: MWorldScene.gd 每日结算链中, 在 WSData.maybe_pay_wage() 之后调用
extends RefCounted


# 计算并支付设施工人额外20%军饷
# _money_before_wage: 原版 maybe_pay_wage() 调用前的玩家金币 (由调用方传入)
# _lm_workers: 伐木场工人列表 (_mod_lumber_mill_workers)
# _mine_workers: 采矿场工人列表 (_mod_mine_workers)
# 返回 Dictionary: {paid, extra, count, lm_count, mine_count, original_wage, reason}
func pay_facility_extra_wage(_money_before_wage: int, _lm_workers: Array, _mine_workers: Array) -> Dictionary:
    var _result: Dictionary = {
        "paid": false,
        "extra": 0,
        "count": 0,
        "lm_count": 0,
        "mine_count": 0,
        "original_wage": 0,
        "reason": "",
    }
    # 仅在军饷结算日执行
    var _interval: int = TeamConfig.WAGES_INTERVAL_DAYS
    if int(WSData.system_counter) % _interval != 0:
        _result["reason"] = "not_wage_day"
        return _result

    # 原版军饷 = 扣款前 - 扣款后
    var _money_after: int = WSData.get_player_money()
    var _original_wage: int = _money_before_wage - _money_after
    _result["original_wage"] = _original_wage

    if _original_wage <= 0:
        _result["reason"] = "no_original_wage"
        return _result  # 原版没扣军饷 (可能队伍为空)

    # 统计设施工人数 (不含俘虏, 俘虏不额外收费)
    # 统计设施工人数 (不含俘虏, 俘虏不额外收费)
    var _lm_count: int = _count_non_prisoner(_lm_workers)
    var _mine_count: int = _count_non_prisoner(_mine_workers)
    var _facility_count: int = _lm_count + _mine_count
    _result["count"] = _facility_count
    _result["lm_count"] = _lm_count
    _result["mine_count"] = _mine_count

    if _facility_count == 0:
        _result["reason"] = "no_facility_soldiers"
        return _result

    # 队伍中的士兵数 (原版军饷只覆盖队伍中的士兵)
    # 队伍中的士兵数 (原版军饷只覆盖队伍中的士兵)
    var _team_count: int = WSData.player_data.team.size()
    var _facility_base_wage: int = 0
    # 阈值: 队伍人数 ≤3 时启用星级估算兜底
    # 原因: 队伍士兵很少但设施中有大量士兵时, 按比例推算会严重偏低
    const _WAGE_FALLBACK_THRESHOLD: int = 3
    if _team_count > _WAGE_FALLBACK_THRESHOLD:
        # 正常情况: 每士兵平均军饷 = 原版总军饷 / 队伍士兵数
        var _per_soldier_wage: float = float(_original_wage) / float(_team_count)
        _facility_base_wage = int(_per_soldier_wage * float(_facility_count))
    else:
        # 兜底: 队伍为空或人数过少时, 用固定基础日饷表估算
        # 避免玩家把所有士兵放进设施来免军饷, 或队伍1-2人时军饷偏低
        _facility_base_wage = _estimate_facility_wage_by_star(_lm_workers, _mine_workers)

    # 设施工人不在队伍中, 原版不会为他们扣军饷
    # 因此需扣: 基础军饷(100%) + 额外20% = 120%
    var _extra: int = int(float(_facility_base_wage) * 1.2)
    _result["extra"] = _extra

    if _extra <= 0:
        _result["reason"] = "zero_extra"
        return _result

    # 扣款
    var _player_money: int = WSData.get_player_money()
    if _player_money < _extra:
        _result["reason"] = "insufficient_money"
        return _result

    WSData.update_money(-_extra, false)
    _result["paid"] = true
    print("[MapMod] 设施工人军饷: count=", _facility_count, " extra=", _extra, " original_wage=", _original_wage)
    return _result



# 经营支柱: 统计工人里的非俘虏人数（俘虏不额外收费）
func _count_non_prisoner(_workers: Array) -> int:
    var _count: int = 0
    for _worker in _workers:
        if not bool(_worker.get("is_prisoner", false)):
            _count += 1
    return _count


# 经营支柱: 估算设施工人军饷（只算不扣），供发饷预警用。
# 算法和 pay_facility_extra_wage 一致：队伍 >3 人时按人均军饷推算，否则用星级表兜底。
# 区别是「原版军饷」用当前周期的随行军饷额度推算，因为非发饷日拿不到实际扣款额。
func estimate_facility_extra_wage(_lm_workers: Array, _mine_workers: Array) -> int:
    var _facility_count: int = _count_non_prisoner(_lm_workers) + _count_non_prisoner(_mine_workers)
    if _facility_count <= 0:
        return 0

    var _team_count: int = WSData.player_data.team.size()
    var _facility_base_wage: int = 0
    const _WAGE_FALLBACK_THRESHOLD: int = 3
    if _team_count > _WAGE_FALLBACK_THRESHOLD:
        var _per_soldier_wage: float = float(WSData.get_field_wages_interval()) / float(_team_count)
        _facility_base_wage = int(_per_soldier_wage * float(_facility_count))
    else:
        _facility_base_wage = _estimate_facility_wage_by_star(_lm_workers, _mine_workers)

    return int(float(_facility_base_wage) * 1.2)


# 估算设施工人基础军饷 (队伍为空时的兜底方案)
# 按星级固定日饷 × 军饷间隔天数
func _estimate_facility_wage_by_star(_lm_workers: Array, _mine_workers: Array) -> int:
    var _interval: int = TeamConfig.WAGES_INTERVAL_DAYS
    var _total: int = 0
    for _worker in _lm_workers:
        if not bool(_worker.get("is_prisoner", false)):
            _total += _get_base_daily_wage_by_star(_worker_star(_worker))
    for _worker in _mine_workers:
        if not bool(_worker.get("is_prisoner", false)):
            _total += _get_base_daily_wage_by_star(_worker_star(_worker))
    return _total * _interval


# BUG修复: 工人星级解析 — simple_json无"star"字段, 星级存于兵种配置, 按uid反查
func _worker_star(_worker: Dictionary) -> int:
    if _worker.has("star"):
        var _s: int = int(_worker["star"])
        if _s > 0:
            return _s
    var _cfg: Dictionary = SoldierUtils.get_json_by_uid(str(_worker.get("uid", "")))
    if not _cfg.is_empty() and _cfg.has("star"):
        return clampi(int(_cfg["star"]), 1, 5)
    return 1


# 按星级返回基础日饷估算 (仅在队伍为空时兜底使用)
func _get_base_daily_wage_by_star(_star: int) -> int:
    match _star:
        1: return 10
        2: return 15
        3: return 25
        4: return 40
        5: return 60
        _: return 10


# 发送工资消息 (通过原版 GlobalMessageInterface)
# 由调用方在 pay_facility_extra_wage 返回后调用
func show_wage_message(_result: Dictionary) -> void:
    if not _result.get("paid", false):
        var _reason: String = _result.get("reason", "")
        if _reason == "insufficient_money":
            _show_msg("金币不足支付设施工人军饷!\n工人士气可能下降", false)
        # 其他原因静默处理 (非结算日/无设施工人等)
        return
    var _extra: int = int(_result.get("extra", 0))
    var _count: int = int(_result.get("count", 0))
    var _msg: String = "设施工人军饷(" + str(_count) + "名士兵, 比随行多20%)\n"
    _msg += "伐木场: " + str(_result.get("lm_count", 0)) + "人  "
    _msg += "采矿场: " + str(_result.get("mine_count", 0)) + "人\n"
    _msg += "扣除: " + str(_extra) + "金币"
    _show_msg(_msg, false)


# 内部: 通过原版消息系统显示卡片
func _show_msg(_content: String, _is_success: bool) -> void:
    print("[MapMod] ", _content)
    var _message_info: Dictionary = {
        "content": _content,
        "message_type": MessageConstants.MESSAGE_TYPE_ENUM.SUCCESS if _is_success else MessageConstants.MESSAGE_TYPE_ENUM.WARN,
        "color": MessageConstants.MESSAGE_COLOR_ENUM.SUCCESS if _is_success else MessageConstants.MESSAGE_COLOR_ENUM.DANGER,
    }
    if GlobalMessageInterface != null:
        GlobalMessageInterface.message_list.append(_message_info)
