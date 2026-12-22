# 经营支柱 M3: 悬赏榜的逻辑
#
# 规则：
#   - 布告栏和悬赏数据放在 WSData.economy_data["bounty_boards"] / ["bounties"]，随存档存取；
#     老存档没有这两个键时读成空的，不崩
#   - 计时只用 WSData.system_counter，不新建 Timer
#   - 钱只走 WSData.update_money() / get_player_money()；赏金记进账本的「其他收入」
#   - 胜负不自己算：只在 MWorldScene 已有的战斗结算之后，听「玩家打赢了哪几支 NPC 队伍」
#   - 不改战斗、不改队伍代码。目标队伍不在场时，按原版强盗队的写法拼一支（不带首领英雄），
#     落在布告栏据点周围 300~700 像素的可走点上（判据照 TeamUtils._pick_duel_host_position）
#
# 第三轮重做（实测报告见 design_round3/证据/悬赏实测.md）：
#   - 目标队伍从前是 MWTeamLord（role=4、没英雄、没队名），会面只剩「离开」，攻击不了。
#     现在一律 role=ROBBER + 本条悬赏自己的队伍代码 econ_bounty_<模板代码>__<悬赏 id>，不带首领英雄：
#     这个代码不在 NpcTeamConfig.VILLAIN_BOSS_CONFIG 里，节点类是普通 MWTeamRobber，
#     会面对话走 CommonRobberDialogue，里面有「进攻」（首领类 MWTeamRobberBoss 要靠首领英雄才有「进攻」，
#     而首领英雄是从兵种表里抽出来的，人数对不上布告栏上写的数）
#   - 落点从前按兵种全图随机（483~6529 像素），现在只看布告栏所在据点周围
#   - 摆哪伙强盗从前全图抽，现在只看据点周围刷怪区里会出的那种
#   - 普通强盗悬赏不再占 GlobalNpcTeamData 的「已在场」标记，原版首领照常刷
class_name EconomyBountyUtils


# ------------------------------------------------------------------ 读写存档里的数据

static func get_bounty_list() -> Array:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyBountyConstants.KEY_BOUNTIES) is Array):
        _data[EconomyBountyConstants.KEY_BOUNTIES] = []
    return _data[EconomyBountyConstants.KEY_BOUNTIES]


static func get_board_dict() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyBountyConstants.KEY_BOARDS) is Dictionary):
        _data[EconomyBountyConstants.KEY_BOARDS] = {}
    return _data[EconomyBountyConstants.KEY_BOARDS]


static func get_template_by_team_code(_team_code: String) -> Dictionary:
    for _template: Dictionary in EconomyBountyConstants.BOUNTY_TEMPLATE_LIST:
        if str(_template.get("team_code", "")) == _team_code:
            return _template
    return {}


static func get_accepted_bounties() -> Array:
    var _result: Array = []
    for _bounty: Dictionary in get_bounty_list():
        if str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) == EconomyBountyConstants.STATUS_ACCEPTED:
            _result.append(_bounty)
    return _result


# 接单上限只数普通悬赏：任务线的三条（is_join_quest）不占「最多同时接 2 条」的名额
static func get_accepted_normal_count() -> int:
    var _count: int = 0
    for _bounty: Dictionary in get_accepted_bounties():
        if bool(_bounty.get(EconomyJoinConstants.FIELD_IS_JOIN_QUEST, false)):
            continue
        _count += 1
    return _count


static func find_accepted_by_team(_team_code: String) -> Dictionary:
    for _bounty: Dictionary in get_accepted_bounties():
        if str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")) == _team_code:
            return _bounty
    return {}


static func get_bounty_by_id(_bounty_id: String) -> Dictionary:
    for _bounty: Dictionary in get_bounty_list():
        if str(_bounty.get(EconomyBountyConstants.FIELD_ID, "")) == _bounty_id:
            return _bounty
    return {}


# ------------------------------------------------------------------ 布告栏

# 这个据点是村庄吗（村庄布告栏只出村民委托）
static func is_village_location(_location_code: String) -> bool:
    if _location_code == "":
        return false
    return LocationUtils.get_location_type(_location_code) == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE

# 取某个据点布告栏上的悬赏。
# 城 / 堡（城市悬赏）：30 天一个周期，最多摆 3 轮、每轮 1~2 条：
#   - 周期过完 → 从第 1 轮重新摆
#   - 这一轮挂满 BOUNTY_REFRESH_DAYS 天、周期里还有轮次 → 摆下一轮
#   - 三轮摆完（且接走的没补）→ 空榜，等下一个周期
# 村庄（村民委托）：30 天一个周期最多 1 条，接走不补，不按轮次重摆
# 玩家接了不补卡：补卡等于无限提款机，是这次要砍掉的那个东西
static func get_board(_location_code: String) -> Dictionary:
    var _boards: Dictionary = get_board_dict()
    var _board = _boards.get(_location_code)
    if not (_board is Dictionary) or not (_board.get("slots") is Array):
        return generate_board(_location_code)

    var _today: int = int(WSData.get_system_counter())
    var _cycle_start_day: int = int(_board.get(EconomyBountyConstants.BOARD_FIELD_CYCLE_START_DAY, _board.get("day", _today)))
    if _today - _cycle_start_day >= EconomyConfig.BOUNTY_CYCLE_DAYS:
        return generate_board(_location_code)
    # 村庄一个周期只摆一次，不看轮次
    if is_village_location(_location_code):
        _arrange_slots(_board)
        return _board

    var _round_day: int = int(_board.get(EconomyBountyConstants.BOARD_FIELD_ROUND_DAY, _cycle_start_day))
    if get_round_index(_board) < EconomyConfig.BOUNTY_MAX_ROUNDS \
and _today - _round_day >= EconomyConfig.BOUNTY_REFRESH_DAYS:
        return generate_board(_location_code)

    _arrange_slots(_board)
    return _board


# 这块布告栏本周期已经摆到第几轮（从 1 起；老存档没有这个字段时当作第 1 轮）
static func get_round_index(_board: Dictionary) -> int:
    return clampi(int(_board.get(EconomyBountyConstants.BOARD_FIELD_ROUND_INDEX, 1)), 1, EconomyConfig.BOUNTY_MAX_ROUNDS)


# 这块布告栏本周期还剩几轮（0 = 三轮用完了，只剩空榜）
static func get_rounds_left(_board: Dictionary) -> int:
    return maxi(EconomyConfig.BOUNTY_MAX_ROUNDS - get_round_index(_board), 0)


# 布告栏上的几条按估计战力从低到高排（档位在摆的时候已经定好，这里不再改标签）
static func _arrange_slots(_board: Dictionary) -> void :
    var _slots: Array = _board.get("slots", [])
    _slots.sort_custom(_compare_by_power_estimate)

static func _compare_by_power_estimate(_a: Dictionary, _b: Dictionary) -> bool:
    return _get_estimate(_a) < _get_estimate(_b)


# 一条悬赏的强度估计值（悬赏本身不存这个数，按目标队伍回配置表里查）
static func _get_estimate(_bounty: Dictionary) -> int:
    return int(_bounty.get(EconomyBountyConstants.FIELD_POWER_ESTIMATE, 0))


# 这伙强盗平均每个兵多少战力：抽样生成几个兵算平均，算过一次就记住
static var _average_power_cache: Dictionary = {}


static func get_average_soldier_power(_team_code: String) -> float:
    if _average_power_cache.has(_team_code):
        return float(_average_power_cache[_team_code])
    var _config: Dictionary = NpcTeamConfig.get_villain_boss_config(_team_code)
    var _sample: Array = TeamUtils.generate_team_json_list_by_team_config(
        _config.get("team_config", {}), EconomyConfig.BOUNTY_POWER_SAMPLE_COUNT, true, false
    )
    var _total: int = 0
    for _simple_json: Dictionary in _sample:
        _total += SoldierUtils.get_combat_power_by_json(SoldierUtils.get_json2(_simple_json))
    var _average: float = float(_total) / float(maxi(_sample.size(), 1))
    if _average <= 0.0:
        _average = 1.0
    _average_power_cache[_team_code] = _average
    return _average



# 赏金：跟着目标战力走，取整到 50
static func get_reward_for_power(_power: int) -> int:
    var _raw: float = float(_power) * EconomyConfig.BOUNTY_REWARD_PER_POWER
    var _rounded: int = roundi(_raw / 50.0) * 50
    return clampi(_rounded, EconomyConfig.BOUNTY_REWARD_MIN, EconomyConfig.BOUNTY_REWARD_MAX)


# 摆一轮新的悬赏。
# 城 / 堡：1~2 条城市悬赏（档位从弱/中/强里抽），每轮最多一条首领悬赏
# 村庄：一个周期最多 1 条村民委托（BOUNTY_VILLAGE_OFFER_CHANCE 概率出现）
# 同一个周期里再摆就是下一轮；周期过了就从第 1 轮重新算
static func generate_board(_location_code: String) -> Dictionary:
    var _today: int = int(WSData.get_system_counter())
    var _boards: Dictionary = get_board_dict()
    var _old_board = _boards.get(_location_code)
    var _is_village: bool = is_village_location(_location_code)

    var _cycle_start_day: int = _today
    var _round_index: int = 1
    if _old_board is Dictionary and _old_board.get("slots") is Array:
        var _old_cycle_start_day: int = int(_old_board.get(EconomyBountyConstants.BOARD_FIELD_CYCLE_START_DAY, _old_board.get("day", _today)))
        if _today - _old_cycle_start_day < EconomyConfig.BOUNTY_CYCLE_DAYS:
            _cycle_start_day = _old_cycle_start_day
            if not _is_village:
                _round_index = get_round_index(_old_board) + 1
    _round_index = mini(_round_index, EconomyConfig.BOUNTY_MAX_ROUNDS)

    var _slots: Array = []
    if _is_village:
        _slots = _make_village_slots(_location_code, _today)
    else:
        _slots = _make_city_slots(_location_code, _today)

    var _board: Dictionary = {
        "day": _today,
        "power": get_player_power(),
        EconomyBountyConstants.BOARD_FIELD_CYCLE_START_DAY: _cycle_start_day,
        EconomyBountyConstants.BOARD_FIELD_ROUND_INDEX: _round_index,
        EconomyBountyConstants.BOARD_FIELD_ROUND_DAY: _today,
        "slots": _slots,
    }
    _arrange_slots(_board)
    _boards[_location_code] = _board
    return _board


# 城市布告栏这一轮的卡：先按档位摆 1~2 条本地强盗悬赏，
# 再按 BOUNTY_BOSS_CHANCE 把最后一张换成首领悬赏（每轮最多 1 条）
static func _make_city_slots(_location_code: String, _today: int) -> Array:
    var _used: Dictionary = _get_used_team_codes()
    var _slots: Array = []
    for _tier: String in _pick_round_tiers():
        var _template: Dictionary = _pick_template(_used, _location_code)
        if _template.is_empty():
            continue
        _used[str(_template.get("team_code", ""))] = true
        _slots.append(_make_bounty(_template, EconomyBountyConstants.KIND_CITY, _tier, _location_code, _today))
    if _slots.is_empty():
        return _slots

    if EconomyConfig.BOSS_BOUNTY_ENABLED and CommonUtils.prob_true(EconomyConfig.BOUNTY_BOSS_CHANCE):
        var _boss_slot: Dictionary = _make_boss_bounty(_location_code, _today, _used)
        if not _boss_slot.is_empty():
            _slots[_slots.size() - 1] = _boss_slot
    return _slots


# 村庄布告栏这一周期的那一条村民委托（没有就空榜）
static func _make_village_slots(_location_code: String, _today: int) -> Array:
    if not CommonUtils.prob_true(EconomyConfig.BOUNTY_VILLAGE_OFFER_CHANCE):
        return []
    var _template: Dictionary = _pick_template(_get_used_team_codes(), _location_code)
    if _template.is_empty():
        return []
    return [_make_bounty(_template, EconomyBountyConstants.KIND_VILLAGER, "", _location_code, _today)]


# 首领悬赏：只有那个首领真正空闲时才出
# （不在地图上 + 没有进行中的首领悬赏 + GlobalNpcTeamData 里 is_team_exist 为假）
static func _make_boss_bounty(_location_code: String, _today: int, _used: Dictionary) -> Dictionary:
    if not EconomyConfig.BOSS_BOUNTY_ENABLED:
        return {}
    var _candidates: Array = []
    for _team_code: String in get_local_team_code_list(_location_code):
        if _used.has(_team_code):
            continue
        if not is_boss_idle(_team_code):
            continue
        _candidates.append(_team_code)
    if _candidates.is_empty():
        return {}
    var _team_code: String = str(_candidates[randi() % _candidates.size()])
    var _template: Dictionary = get_template_by_team_code(_team_code)
    if _template.is_empty():
        _template = {"id": "bounty_boss", "team_code": _team_code, "due_days": EconomyConfig.BOUNTY_DEFAULT_DUE_DAYS}
    _used[_team_code] = true
    return _make_bounty(_template, EconomyBountyConstants.KIND_BOSS, EconomyBountyConstants.TIER_STRONG, _location_code, _today)


# 这个首领空闲吗：不在地图上、没有进行中的悬赏、刷新系统也没记「已在场」
static func is_boss_idle(_team_code: String) -> bool:
    if _team_code == "":
        return false
    if find_team_node(_team_code) != null:
        return false
    if not find_accepted_by_team(_team_code).is_empty():
        return false
    var _data: Dictionary = GlobalNpcTeamData.spawn_trigger_power_value_data.get(_team_code, {})
    return not bool(_data.get("is_team_exist", false))


# 这一轮摆几条、分别是哪几档：1~2 条，档位不重复
static func _pick_round_tiers() -> Array:
    var _count: int = randi_range(EconomyConfig.BOUNTY_ROUND_MIN_COUNT, EconomyConfig.BOUNTY_ROUND_MAX_COUNT)
    var _pool: Array = EconomyBountyConstants.TIER_LIST.duplicate()
    _pool.shuffle()
    return _pool.slice(0, mini(_count, _pool.size()))


# 已经在进行中的悬赏队伍、或者大地图上已经有的同伙强盗，布告栏上不再重复摆
static func _get_used_team_codes() -> Dictionary:
    var _used: Dictionary = {}
    for _bounty: Dictionary in get_accepted_bounties():
        _used[str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))] = true
    var _mworld = GlobalNode.mworld_scene
    if _mworld != null and is_instance_valid(_mworld):
        for _code: String in collect_npc_team_codes(_mworld.team_root_node.get_children()):
            # 场上那支可能是悬赏队（econ_bounty_ 前缀）：换回模板代码，布告栏才知道那伙强盗已经用掉了
            _used[get_template_code_from_spawn_code(_code)] = true
    return _used


# 摆哪一伙强盗：只看据点周围刷怪区里会出的那几种（本地强盗），再排除已经用掉的
static func _pick_template(_used: Dictionary, _location_code: String = "") -> Dictionary:
    var _local_codes: Array = get_local_team_code_list(_location_code)
    var _candidates: Array = []
    for _template: Dictionary in EconomyBountyConstants.BOUNTY_TEMPLATE_LIST:
        var _team_code: String = str(_template.get("team_code", ""))
        if _used.has(_team_code):
            continue
        if not _local_codes.has(_team_code):
            continue
        _candidates.append(_template)
    if _candidates.is_empty():
        return {}
    return _candidates[randi() % _candidates.size()]


# ------------------------------------------------------------------ 本地强盗（按刷怪区定）

# 兵种代码 → 那伙强盗的 npc_team_code（ROBBER / FOREST_BANDIT / PIRATE / ...）
static func get_team_code_by_small_type(_small_type: String) -> String:
    if _small_type == "":
        return ""
    for _template: Dictionary in EconomyBountyConstants.BOUNTY_TEMPLATE_LIST:
        var _team_code: String = str(_template.get("team_code", ""))
        var _config: Dictionary = NpcTeamConfig.get_villain_boss_config(_team_code)
        if str(_config.get("team_small_type", "")) == _small_type:
            return _team_code
    return ""


static func get_all_bandit_team_code_list() -> Array:
    var _result: Array = []
    for _template: Dictionary in EconomyBountyConstants.BOUNTY_TEMPLATE_LIST:
        _result.append(str(_template.get("team_code", "")))
    return _result


# 这个据点附近会出哪几伙强盗：拿 24 个刷怪区逐个算「离据点多远」，
# 每种强盗取最近的那个区；距离不超过 max(最近那种 × BOUNTY_LOCAL_AREA_FACTOR, BOUNTY_LOCAL_AREA_MIN_DISTANCE)
# 才算本地会出的。附近没有海寇刷怪区的据点，就不会摆海寇悬赏（第三轮用户反馈的问题 3）
static func get_local_team_code_list(_location_code: String) -> Array:
    var _all: Array = get_all_bandit_team_code_list()
    if _location_code == "":
        return _all
    var _point: Vector2 = GlobalLocationData.get_location_point(_location_code)
    if _point == Vector2.ZERO:
        return _all
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return _all
    var _area_root: Node = _mworld.wild_soldier_generate_area_root_node
    if _area_root == null or not is_instance_valid(_area_root):
        return _all

    var _nearest_distance: Dictionary = {}
    for _area in _area_root.get_children():
        var _small_type = _area.get("wild_team_type")
        if _small_type == null:
            continue
        var _team_code: String = get_team_code_by_small_type(str(_small_type))
        if _team_code == "":
            continue
        var _distance: float = get_distance_to_area(_point, _area)
        if not _nearest_distance.has(_team_code) or _distance < float(_nearest_distance[_team_code]):
            _nearest_distance[_team_code] = _distance
    if _nearest_distance.is_empty():
        return _all

    var _closest: float = 1e18
    for _team_code: String in _nearest_distance.keys():
        _closest = minf(_closest, float(_nearest_distance[_team_code]))
    var _limit: float = maxf(_closest * EconomyConfig.BOUNTY_LOCAL_AREA_FACTOR, EconomyConfig.BOUNTY_LOCAL_AREA_MIN_DISTANCE)
    var _result: Array = []
    for _team_code: String in _nearest_distance.keys():
        if float(_nearest_distance[_team_code]) <= _limit:
            _result.append(_team_code)
    if _result.is_empty():
        return _all
    return _result


# 据点到刷怪区多边形（外接矩形）的距离；点在区里算 0
static func get_distance_to_area(_point: Vector2, _area: Node2D) -> float:
    var _polygon: PackedVector2Array = _area.polygon
    if _polygon.is_empty():
        return _point.distance_to(_area.global_position)
    var _min: Vector2 = _polygon[0]
    var _max: Vector2 = _polygon[0]
    for _vertex: Vector2 in _polygon:
        _min.x = minf(_min.x, _vertex.x)
        _min.y = minf(_min.y, _vertex.y)
        _max.x = maxf(_max.x, _vertex.x)
        _max.y = maxf(_max.y, _vertex.y)
    var _rect: Rect2 = Rect2(_min + _area.global_position, _max - _min)
    var _x: float = clampf(_point.x, _rect.position.x, _rect.position.x + _rect.size.x)
    var _y: float = clampf(_point.y, _rect.position.y, _rect.position.y + _rect.size.y)
    return Vector2(_x, _y).distance_to(_point)


# 一条悬赏。人数按种类定，战力按「人数 × 平均单兵战力」估，赏金跟着战力走
static func _make_bounty(_template: Dictionary, _kind: String, _tier: String, _location_code: String, _today: int) -> Dictionary:
    var _team_code: String = str(_template.get("team_code", ""))
    var _config: Dictionary = NpcTeamConfig.get_villain_boss_config(_team_code)
    var _count: int = _get_soldier_count(_kind, _tier, _team_code)
    var _power: int = maxi(roundi(get_average_soldier_power(_team_code) * float(_count)), 1)
    var _reward: int = _get_reward_money(_kind, _power)
    var _reputation: int = 0
    var _relation: int = 0
    if _kind == EconomyBountyConstants.KIND_VILLAGER:
        _relation = EconomyConfig.BOUNTY_VILLAGER_RELATION_REWARD
    else:
        _reputation = clampi(roundi(float(_reward) / 100.0), 2, 40)
    var _bounty_id: String = _make_bounty_id(str(_template.get("id", "bounty")), _location_code, _today)
    return {
        EconomyBountyConstants.FIELD_ID: _bounty_id,
        EconomyBountyConstants.FIELD_TEAM_CODE: _team_code,
        EconomyBountyConstants.FIELD_SPAWN_CODE: _get_spawn_code_for(_team_code, _bounty_id, _kind),
        EconomyBountyConstants.FIELD_TEAM_SMALL_TYPE: str(_config.get("team_small_type", "")),
        EconomyBountyConstants.FIELD_KIND: _kind,
        EconomyBountyConstants.FIELD_TIER: _tier,
        EconomyBountyConstants.FIELD_REWARD_MONEY: _reward,
        EconomyBountyConstants.FIELD_REWARD_REPUTATION: _reputation,
        EconomyBountyConstants.FIELD_REWARD_RELATION: _relation,
        EconomyBountyConstants.FIELD_SOLDIER_COUNT: _count,
        EconomyBountyConstants.FIELD_POWER_ESTIMATE: _power,
        EconomyBountyConstants.FIELD_DUE_DAY: _today + int(_template.get("due_days", EconomyConfig.BOUNTY_DEFAULT_DUE_DAYS)),
        EconomyBountyConstants.FIELD_STATUS: EconomyBountyConstants.STATUS_AVAILABLE,
        EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE: _location_code,
        EconomyBountyConstants.FIELD_TRACK_ID: "",
        EconomyBountyConstants.FIELD_CREATED_DAY: _today,
        EconomyBountyConstants.FIELD_ACCEPTED_DAY: -1,
    }


# 目标队伍的人数：城市悬赏按档位 70/80/90（±5），村民委托 20~40，首领悬赏照原版首领的规模
static func _get_soldier_count(_kind: String, _tier: String, _team_code: String) -> int:
    if _kind == EconomyBountyConstants.KIND_VILLAGER:
        return randi_range(EconomyConfig.BOUNTY_VILLAGER_COUNT_MIN, EconomyConfig.BOUNTY_VILLAGER_COUNT_MAX)
    if _kind == EconomyBountyConstants.KIND_BOSS:
        return get_boss_soldier_count(_team_code)
    var _base: int = int(EconomyConfig.BOUNTY_CITY_COUNT_BY_TIER.get(_tier, 80))
    return maxi(1, _base + randi_range(-EconomyConfig.BOUNTY_COUNT_JITTER, EconomyConfig.BOUNTY_COUNT_JITTER))


# 原版首领队的规模：照 generate_villain_boss_team_json 的算法（首领带兵量 × 1.65）
static func get_boss_soldier_count(_team_code: String) -> int:
    var _config: Dictionary = NpcTeamConfig.get_villain_boss_config(_team_code)
    var _leader_uid: String = str(_config.get("leader_uid", ""))
    if _leader_uid == "":
        return 280
    var _leader_json: Dictionary = SoldierUtils.get_json_by_hero_uid(_leader_uid)
    return maxi(1, int(float(SoldierUtils.get_random_nop_by_army_size_level(int(_leader_json.get("army_size_level", 1)))) * 1.65))


# 赏金：城市/首领悬赏按目标战力 × 0.6 取整到 50（300~4000）；村民委托给 100~400 的固定区间
static func _get_reward_money(_kind: String, _power: int) -> int:
    if _kind == EconomyBountyConstants.KIND_VILLAGER:
        return randi_range(EconomyConfig.BOUNTY_VILLAGER_REWARD_MIN, EconomyConfig.BOUNTY_VILLAGER_REWARD_MAX)
    return get_reward_for_power(_power)


static func _make_bounty_id(_template_id: String, _location_code: String, _today: int) -> String:
    var _base: String = "%s_%s_%d" % [_template_id, _location_code, _today]
    var _id: String = _base
    var _serial: int = 2
    while _bounty_id_exists(_id):
        _id = "%s_%d" % [_base, _serial]
        _serial += 1
    return _id


static func _bounty_id_exists(_id: String) -> bool:
    for _bounty: Dictionary in get_bounty_list():
        if str(_bounty.get(EconomyBountyConstants.FIELD_ID, "")) == _id:
            return true
    for _board: Dictionary in get_board_dict().values():
        if not (_board is Dictionary):
            continue
        for _slot: Dictionary in _board.get("slots", []):
            if str(_slot.get(EconomyBountyConstants.FIELD_ID, "")) == _id:
                return true
    return false


# ------------------------------------------------------------------ 接悬赏

# 接下布告栏上的一条悬赏。返回 {"ok": 是否成功, "reason": 失败原因, "bounty": 那条悬赏}
static func accept_bounty(_location_code: String, _bounty_id: String) -> Dictionary:
    var _board: Dictionary = get_board(_location_code)
    var _slots: Array = _board.get("slots", [])
    var _index: int = -1
    for _i in range(_slots.size()):
        if str(_slots[_i].get(EconomyBountyConstants.FIELD_ID, "")) == _bounty_id:
            _index = _i
            break
    if _index < 0:
        return {"ok": false, "reason": "not_found", "bounty": {}}

    var _bounty: Dictionary = _slots[_index]
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    if not find_accepted_by_team(_team_code).is_empty():
        return {"ok": false, "reason": "already_accepted", "bounty": _bounty}
    if get_accepted_normal_count() >= EconomyConfig.BOUNTY_MAX_ACCEPTED:
        return {"ok": false, "reason": "too_many", "bounty": _bounty}
    # 老存档里的卡没有 spawn_code：先补上本条悬赏自己的队伍代码，再去找队伍。
    # 不在 get_spawn_code 里直接合成——老存档已接单的悬赏，场上那支用的就是模板代码
    _fill_missing_spawn_code(_bounty)
    # 场上已经有一支同代码的队伍：那不是我们这支，不接。
    # 城市悬赏和村民委托的代码是本条悬赏自己的（econ_bounty_ 前缀），原版首领在场不算冲突
    var _existing: MWTeam = find_team_node(get_spawn_code(_bounty))
    if _existing != null and str(_existing.json.get("bounty_id", "")) != str(_bounty.get(EconomyBountyConstants.FIELD_ID, "")):
        return {"ok": false, "reason": "already_on_map", "bounty": _bounty}

    # 目标队伍不在场就生成出来：落在布告栏这个据点周围 300~700 像素的可走点上，
    # 人数按布告栏上写好的来，不带首领英雄（普通强盗 MWTeamRobber 的对话里就有「进攻」）
    if not ensure_team_on_map(_bounty):
        return {"ok": false, "reason": "spawn_failed", "bounty": _bounty}

    var _today: int = int(WSData.get_system_counter())
    _bounty[EconomyBountyConstants.FIELD_STATUS] = EconomyBountyConstants.STATUS_ACCEPTED
    _bounty[EconomyBountyConstants.FIELD_ACCEPTED_DAY] = _today
    _slots.remove_at(_index)
    get_bounty_list().append(_bounty)

    # 进追踪面板：追踪面板和地图标记是 M3 前置做的，这里只管往里加一条目标
    var _track_id: String = EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_BOUNTY,
        EconomyTrackConstants.FIELD_TITLE: _get_track_title(_bounty),
        # 地图标记按这个代码找队伍，所以得是本条悬赏自己那支的代码（不是原版首领的）
        EconomyTrackConstants.FIELD_TEAM_CODE: get_spawn_code(_bounty),
        EconomyTrackConstants.FIELD_DUE_DAY: int(_bounty.get(EconomyBountyConstants.FIELD_DUE_DAY, -1)),
        EconomyTrackConstants.FIELD_DETAIL: EconomyBountyTextConstants.TRACK_DETAIL.format([
            int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0)),
            LocationUtils.get_location_name_by_location_code(_location_code),
            _get_track_where_text(_bounty),
        ]),
    })
    _bounty[EconomyBountyConstants.FIELD_TRACK_ID] = _track_id

# 接走就不再补卡：补卡会让一个据点变回无限提款机（批次2b）
# 这一轮剩下的还挂在板上，接完了就等下一轮

    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.BOUNTY_ACCEPTED, [get_team_name(_team_code)])
    return {"ok": true, "reason": "", "bounty": _bounty}



# ------------------------------------------------------------------ 目标队伍

static func get_team_name(_team_code: String) -> String:
    return NpcTeamConfig.get_npc_team_name_by_code(_team_code)


# 公告板上的传闻：2~3 条小故事，按据点代码和周期轮换，不参与任何数值
# （第三轮用户反馈：原来的人口 / 余粮 / 强盗三行数字太干）
static func get_notice_lines(_location_code: String) -> Array:
    var _lines: Array = []
    if _location_code == "":
        return _lines
    var _data: Dictionary = LocationUtils.get_location_data(_location_code)
    if _data.is_empty():
        return _lines
    var _pool: Array = EconomyBountyTextConstants.RUMOR_LIST
    if _pool.is_empty():
        return _lines
    var _cycle_index: int = int(WSData.get_system_counter()) / maxi(EconomyConfig.BOUNTY_CYCLE_DAYS, 1)
    var _seed: int = abs(_location_code.hash())
    var _start: int = (_seed + _cycle_index * 3) % _pool.size()
    var _count: int = 2 + _seed % 2
    # 经营支柱 v3.1 Phase 1: 试点据点优先展示 1 条后台市场真实动向，总条数仍严守 2~3 条
    var _bg_rumor: String = EconomyMarketBgUtils.get_top_rumor_for_location(_location_code)
    var _pool_need: int = _count
    if _bg_rumor != "":
        _lines.append(_bg_rumor)
        _pool_need = maxi(_count - 1, 1)
    for _index in range(_pool_need):
        _lines.append(str(_pool[(_start + _index) % _pool.size()]))
    return _lines


# 场上那支目标队伍，不在就返回 null
static func find_team_node(_team_code: String) -> MWTeam:
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return null
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null or not is_instance_valid(_team_root):
        return null
    for _child in _team_root.get_children():
        if _child is MWTeam and is_instance_valid(_child) and _child.get_npc_team_code() == _team_code:
            return _child
    return null


# F5：把 team_root 的子节点按 npc_team_code 建一次临时索引（同代码有多支时取第一支，
# 和 find_team_node 的遍历顺序一致）。_only_original_boss 为真时只收 bounty_id 为空的
# 「原版刷出来的队伍」。返回值只在调用方那一次调用里用，不保存到任何成员变量。
static func _build_team_node_index(_only_original_boss: bool = false) -> Dictionary:
    var _index: Dictionary = {}
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return _index
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null or not is_instance_valid(_team_root):
        return _index
    for _child in _team_root.get_children():
        if not (_child is MWTeam) or not is_instance_valid(_child):
            continue
        if _only_original_boss and str(_child.json.get("bounty_id", "")) != "":
            continue
        var _team_code: String = _child.get_npc_team_code()
        if _index.has(_team_code):
            continue
        _index[_team_code] = _child
    return _index


# F5：索引里这一队还在不在场（等价于 find_team_node(_team_code) != null）
static func _has_team_node(_team_index: Dictionary, _team_code: String) -> bool:
    var _node = _team_index.get(_team_code)
    return _node != null and is_instance_valid(_node)


# 本条悬赏自己那支队伍的代码。
# 首领悬赏要指向原版首领，用模板代码；城市悬赏和村民委托用 econ_bounty_<模板代码>__<悬赏 id>，
# 这个代码不在 NpcTeamConfig.VILLAIN_BOSS_CONFIG 里，TeamUtils.get_mw_team_node() 因此给 MWTeamRobber。
static func _get_spawn_code_for(_team_code: String, _bounty_id: String, _kind: String) -> String:
    if _team_code == "" or _bounty_id == "":
        return _team_code
    if _kind == EconomyBountyConstants.KIND_BOSS:
        return _team_code
    return (
        EconomyBountyConstants.SPAWN_CODE_PREFIX
        + _team_code
        + EconomyBountyConstants.SPAWN_CODE_SEPARATOR
        + _bounty_id
    )


# 给缺 spawn_code 的非首领悬赏补上自己的队伍代码（写回悬赏本身，随存档存）。
# 老存档的卡 / 老存档已接单的悬赏没有这个字段：不补的话 ensure_team_on_map 会把模板代码写进
# npc_team_code，节点又变回 MWTeamRobberBoss，而且这次不带头领英雄，会面会崩
static func _fill_missing_spawn_code(_bounty: Dictionary) -> void:
    if str(_bounty.get(EconomyBountyConstants.FIELD_SPAWN_CODE, "")) != "":
        return
    if str(_bounty.get(EconomyBountyConstants.FIELD_KIND, "")) == EconomyBountyConstants.KIND_BOSS:
        return
    var _code: String = _get_spawn_code_for(
        str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")),
        str(_bounty.get(EconomyBountyConstants.FIELD_ID, "")),
        str(_bounty.get(EconomyBountyConstants.FIELD_KIND, ""))
    )
    if not _code.begins_with(EconomyBountyConstants.SPAWN_CODE_PREFIX):
        return
    _bounty[EconomyBountyConstants.FIELD_SPAWN_CODE] = _code


# 读一条悬赏的队伍代码；老存档没有 spawn_code（或者首领悬赏）就退回模板代码
static func get_spawn_code(_bounty: Dictionary) -> String:
    var _spawn_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_SPAWN_CODE, ""))
    if _spawn_code != "":
        return _spawn_code
    return str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))


# econ_bounty_<模板代码>__<悬赏 id> → 模板代码；不是悬赏队就原样返回
static func get_template_code_from_spawn_code(_code: String) -> String:
    if not _code.begins_with(EconomyBountyConstants.SPAWN_CODE_PREFIX):
        return _code
    var _rest: String = _code.trim_prefix(EconomyBountyConstants.SPAWN_CODE_PREFIX)
    var _split: PackedStringArray = _rest.split(EconomyBountyConstants.SPAWN_CODE_SEPARATOR)
    if _split.is_empty():
        return _code
    return _split[0]


# 保证目标队伍在场。已经有了就不动；没有就在布告栏那个据点周围生成一支。
# 普通强盗悬赏不碰 GlobalNpcTeamData 的「已在场」标记：那个标记一置真，原版首领就刷不出来
# （第三轮用户反馈的附带问题）。只有首领悬赏才占标记，而且结束时会置回假。
static func ensure_team_on_map(_bounty: Dictionary, _near_distance: float = 0.0) -> bool:
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    if _team_code == "":
        return false
    var _kind: String = str(_bounty.get(EconomyBountyConstants.FIELD_KIND, EconomyBountyConstants.KIND_CITY))
    # 老存档已接单、缺 spawn_code 的悬赏：场上那支还在（模板代码 + bounty_id 对得上）就沿用它；
    # 找不到了才补自己的代码另起一支（否则又会生成一支没有头领英雄的 MWTeamRobberBoss）
    var _has_spawn_code: bool = str(_bounty.get(EconomyBountyConstants.FIELD_SPAWN_CODE, "")) != ""
    if not _has_spawn_code and _kind != EconomyBountyConstants.KIND_BOSS:
        if find_bounty_team_node(_bounty) != null:
            return true
        _fill_missing_spawn_code(_bounty)
    var _spawn_code: String = get_spawn_code(_bounty)
    if find_team_node(_spawn_code) != null:
        return true
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return false

    var _position: Vector2 = get_near_location_position(
        _mworld, str(_bounty.get(EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE, "")), _near_distance
    )
    if _position == Vector2.ZERO:
        return false

    var _team_json: Dictionary = {}
    if _kind == EconomyBountyConstants.KIND_BOSS:
        # 首领悬赏：用原版带首领的生成方式，只把落点换成据点周围
        _team_json = TeamUtils.generate_villain_boss_team_json(_team_code, _position)
    else:
        _team_json = _build_gang_team_json(
            _team_code, int(_bounty.get(EconomyBountyConstants.FIELD_SOLDIER_COUNT, 1)), _position, _spawn_code
        )
    if _team_json.is_empty():
        return false

    # 队伍记下自己是哪条悬赏派出来的：接单时靠它分辩「这支是不是我们那支」
    _team_json["bounty_id"] = str(_bounty.get(EconomyBountyConstants.FIELD_ID, ""))
    _ensure_team_entry(_spawn_code)
    _mworld.create_team(_team_json)
    if _kind == EconomyBountyConstants.KIND_BOSS:
        set_boss_team_exist(_team_code, true)
    return true


# 据点周围 300~700 像素找可走点。判据照 TeamUtils._pick_duel_host_position：
# 吸附到导航网格偏差 <= BOUNTY_SPAWN_SNAP_TOLERANCE、在 map_size 界内、玩家走得到（路径点数 >= 2）
static func get_near_location_position(_mworld: Node, _location_code: String, _near_distance: float = 0.0) -> Vector2:
    var _center: Vector2 = GlobalLocationData.get_location_point(_location_code)
    if _center == Vector2.ZERO:
        return Vector2.ZERO
    if _mworld == null or not is_instance_valid(_mworld) or _mworld.get_world_2d() == null:
        return Vector2.ZERO

    var _nav_map: RID = _mworld.get_world_2d().navigation_map
    NavigationServer2D.map_force_update(_nav_map)
    var _map_size: Vector2 = _mworld.map_size
    var _player_start: Vector2 = Vector2.INF
    if _mworld.player_team_node != null and is_instance_valid(_mworld.player_team_node):
        _player_start = _mworld.player_team_node.global_position

    var _direction_count: int = maxi(EconomyConfig.BOUNTY_SPAWN_DIRECTION_COUNT, 1)
    var _step: float = TAU / float(_direction_count)
    var _angle_start: float = randf() * TAU
    # 先按 300~700 找；找不到就放宽一点（吸附会把点往网格里收，可能收进 300 以内）。
    # 指定了 _near_distance 的（任务线三条要贴在王城近处）就只按那一圈找
    var _range_list: Array = []
    if _near_distance > 0.0:
        _range_list.append([_near_distance, _near_distance + 40.0])
    else:
        _range_list.append([
            EconomyConfig.BOUNTY_SPAWN_NEAR_MIN_DISTANCE, EconomyConfig.BOUNTY_SPAWN_NEAR_MAX_DISTANCE
        ])
    _range_list.append([180.0, 750.0])
    for _range: Array in _range_list:
        for _index in range(_direction_count):
            var _angle: float = _angle_start + _step * float(_index)
            var _distance: float = randf_range(float(_range[0]), float(_range[1]))
            var _candidate: Vector2 = _center + Vector2.RIGHT.rotated(_angle) * _distance
            _candidate.x = clampf(_candidate.x, 50.0, _map_size.x - 50.0)
            _candidate.y = clampf(_candidate.y, 50.0, _map_size.y - 50.0)

            var _snapped: Vector2 = NavigationServer2D.map_get_closest_point(_nav_map, _candidate)
            if _snapped == Vector2.ZERO and _candidate != Vector2.ZERO:
                continue
            if _snapped.distance_to(_candidate) > EconomyConfig.BOUNTY_SPAWN_SNAP_TOLERANCE:
                continue
            var _real_distance: float = _snapped.distance_to(_center)
            if _real_distance < float(_range[0]) or _real_distance > float(_range[1]):
                continue
            if _player_start != Vector2.INF:
                var _path: PackedVector2Array = NavigationServer2D.map_get_path(_nav_map, _player_start, _snapped, false)
                if _path.size() < 2:
                    continue
            return _snapped

    # 兜底：绕据点一圈随便取一点（宁可稍偏，也不能让悬赏接不下来）
    var _fallback_angle: float = randf() * TAU
    var _fallback_distance: float = _near_distance if _near_distance > 0.0 else randf_range(
        EconomyConfig.BOUNTY_SPAWN_NEAR_MIN_DISTANCE, EconomyConfig.BOUNTY_SPAWN_NEAR_MAX_DISTANCE
    )
    return _center + Vector2.RIGHT.rotated(_fallback_angle) * _fallback_distance


# 按原版普通强盗队的写法拼一支：role=ROBBER、不带首领英雄、队伍代码用本条悬赏自己的。
# 队伍代码不在 NpcTeamConfig.VILLAIN_BOSS_CONFIG 里，TeamUtils.get_mw_team_node() 给的节点类是
# MWTeamRobber（不是 MWTeamRobberBoss），会面对话走 CommonRobberDialogue，里面有「进攻」。
# 兵种权重借模板队伍配置里的普通兵条目（_allow_generate_hero=false 时英雄条目整条跳过），
# generate_team_json_list_by_team_config 会把人数精确补齐到 _soldier_count，和布告栏上写的一致。
static func _build_gang_team_json(
    _team_code: String, _soldier_count: int, _position: Vector2, _spawn_code: String
) -> Dictionary:
    var _config: Dictionary = NpcTeamConfig.get_villain_boss_config(_team_code)
    if _config.is_empty():
        return {}
    var _team_data: Array = TeamUtils.generate_team_json_list_by_team_config(
        _config.get("team_config", {}), maxi(_soldier_count, 1), true, false
    )
    if _team_data.is_empty():
        return {}

    var _team_json: Dictionary = TeamUtils.generate_team_json(
        MWTeamConstants.TEAM_ROLE_ENUM.ROBBER, _team_data, _position
    )
    _team_json.ignore_food_consume = true
    _team_json.current_food_morale = 20
    _team_json.food_stock_value = 100
    _team_json.team_small_type = str(_config.get("team_small_type", ""))
    _team_json.money = _team_data.size() * 50
    _team_json.npc_team_code = _spawn_code
    # 队名用原版那伙强盗的名字（盗贼团 / 森林强盗 / 海盗 ...），不是首领英雄的名字
    _team_json.team_name = NpcTeamConfig.get_npc_team_name_by_code(_team_code)
    _team_json.behavior_data.spawn_origin_position = _position
    _team_json.belong_country = CommonUtils.get_value(_config, "belong_country", "")
    # MWTeamRobber 被删掉时要按 generate_origin 找刷怪区回收能量（WSData.get_wild_generate_area_node()
    # 找不到会返回 null，调它的方法会崩），所以得记一个真实存在的刷怪区名；能量记 0，不占刷怪区的额度
    _team_json.generate_origin = _get_nearest_wild_area_name(_position)
    _team_json.generate_enery = 0
    return _team_json


# 离落点最近的刷怪区节点名（WSData.wild_area_node_info 的键）
static func _get_nearest_wild_area_name(_position: Vector2) -> String:
    var _best_name: String = ""
    var _best_distance: float = INF
    for _name: String in WSData.wild_area_node_info.keys():
        var _area = WSData.wild_area_node_info.get(_name)
        if _area == null or not is_instance_valid(_area):
            continue
        var _distance: float = get_distance_to_area(_position, _area)
        if _distance < _best_distance:
            _best_distance = _distance
            _best_name = _name
    return _best_name


# 刷新系统里这支队伍的账本条目（没有就建一条「不在场」的）。
# 只建条目、不置真：否则原版首领就刷不出来
static func _ensure_team_entry(_team_code: String) -> void:
    var _spawn_data: Dictionary = GlobalNpcTeamData.spawn_trigger_power_value_data
    if _spawn_data.has(_team_code):
        return
    _spawn_data[_team_code] = {
        "current_value": 0,
        "is_team_exist": false,
        "is_revival_allowed": true,
    }


# 悬赏结束（打完 / 作废）时把刷新系统里那条 econ_bounty_ 账本条目删掉：
# 节点是普通 MWTeamRobber，不会调 npc_team_die，条目留着只会越攒越多
static func _remove_team_entry(_team_code: String) -> void:
    if _team_code == "" or not _team_code.begins_with(EconomyBountyConstants.SPAWN_CODE_PREFIX):
        return
    GlobalNpcTeamData.spawn_trigger_power_value_data.erase(_team_code)


# 首领悬赏专用：占位 / 释放原版首领的刷新位
static func set_boss_team_exist(_team_code: String, _exist: bool) -> void:
    if _team_code == "":
        return
    _ensure_team_entry(_team_code)
    GlobalNpcTeamData.spawn_trigger_power_value_data[_team_code]["is_team_exist"] = _exist


static func get_player_power() -> int:
    var _node = WSData.get_player_team_node()
    if _node != null and is_instance_valid(_node):
        return int(_node.get_combat_power())
    return 0


# 大致战力：队伍在场就用真实战力，不在场就用摆布告栏时算好的估计值
static func get_strength(_bounty: Dictionary) -> int:
    var _node: MWTeam = find_bounty_team_node(_bounty)
    if _node != null:
        return int(_node.get_combat_power())
    return int(_bounty.get(EconomyBountyConstants.FIELD_POWER_ESTIMATE, 0))


# 所在位置。还没接：它就在这个据点周围，写「就在城外 / 就在村外」（不写「未知」）。
# 接了：相对布告栏所在据点的方位 + 大概几天能到（落点就在 300~700 像素，所以天数很小）
static func get_position_text(_bounty: Dictionary) -> String:
    var _location_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE, ""))
    var _node: MWTeam = find_bounty_team_node(_bounty)
    if _node == null:
        if is_village_location(_location_code):
            return EconomyBountyTextConstants.POSITION_NEAR_VILLAGE
        return EconomyBountyTextConstants.POSITION_NEAR_CITY
    var _from: Vector2 = GlobalLocationData.get_location_point(_location_code)
    if _from == Vector2.ZERO:
        return EconomyBountyTextConstants.POSITION_UNKNOWN
    var _to: Vector2 = _node.global_position
    return EconomyBountyTextConstants.ROW_POSITION.format([
        get_direction_text(_from, _to),
        EconomyTrackUtils.get_eta_text(_from, _to),
    ])


# 追踪面板里那一行的方位段：「东，约 1 天」
static func _get_track_where_text(_bounty: Dictionary) -> String:
    var _node: MWTeam = find_bounty_team_node(_bounty)
    if _node == null:
        return EconomyBountyTextConstants.TRACK_WHERE_UNKNOWN
    var _from: Vector2 = GlobalLocationData.get_location_point(
        str(_bounty.get(EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE, ""))
    )
    if _from == Vector2.ZERO:
        return EconomyBountyTextConstants.TRACK_WHERE_UNKNOWN
    return EconomyBountyTextConstants.TRACK_WHERE.format([
        get_direction_text(_from, _node.global_position),
        EconomyTrackUtils.get_eta_text(_from, _node.global_position),
    ])


# 追踪面板那一行：方位和路程放最前面（从玩家现在的位置算），后面才是「击败谁」和期限
static func get_track_row_text(_target: Dictionary) -> String:
    var _team_code: String = str(_target.get(EconomyTrackConstants.FIELD_TEAM_CODE, ""))
    var _node: MWTeam = find_team_node(_team_code)
    if _node == null:
        return ""
    var _from: Vector2 = EconomyTrackUtils.get_player_position()
    if _from == Vector2.ZERO:
        return ""
    var _where: String = EconomyBountyTextConstants.TRACK_ROW_WHERE.format([
        get_direction_text(_from, _node.global_position),
        EconomyTrackUtils.get_eta_text(_from, _node.global_position),
    ])
    return "%s · %s · %s" % [
        _where,
        str(_target.get(EconomyTrackConstants.FIELD_TITLE, "")),
        EconomyTrackUtils.get_days_left_text(_target),
    ]


# 追踪面板的标题：城市/首领悬赏「击败X」，村民委派「打掉X」
static func _get_track_title(_bounty: Dictionary) -> String:
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    if str(_bounty.get(EconomyBountyConstants.FIELD_KIND, "")) == EconomyBountyConstants.KIND_VILLAGER:
        return EconomyBountyTextConstants.TRACK_TITLE_VILLAGER.format([get_team_name(_team_code)])
    return EconomyBountyTextConstants.TRACK_TITLE.format([get_team_name(_team_code)])


# 村庄所属的城（村庄节点上的 master_location_name）。拿不到就返回空串，关系不加
static func get_owner_city_code(_location_code: String) -> String:
    if _location_code == "":
        return ""
    var _node = GlobalLocationData.get_location_node(_location_code)
    if _node != null and is_instance_valid(_node) and _node is MWLocationVillage:
        return str(_node.master_location_name)
    return ""


static func get_direction_text(_from: Vector2, _to: Vector2) -> String:
    var _angle: float = (_to - _from).angle()
    var _index: int = int(round(_angle / (PI / 4.0)))
    _index = posmod(_index, EconomyBountyConstants.DIRECTION_TEXT_LIST.size())
    return str(EconomyBountyConstants.DIRECTION_TEXT_LIST[_index])


static func get_tier_text(_tier: String) -> String:
    match _tier:
        EconomyBountyConstants.TIER_WEAK:
            return EconomyBountyTextConstants.TIER_WEAK
        EconomyBountyConstants.TIER_MID:
            return EconomyBountyTextConstants.TIER_MID
        EconomyBountyConstants.TIER_STRONG:
            return EconomyBountyTextConstants.TIER_STRONG
    return _tier


# ------------------------------------------------------------------ 战斗结算之后

# 从参战队伍节点里取出 NPC 队伍代码（要在原有结算之前调用，结算后节点可能已被删）
static func collect_npc_team_codes(_team_node_list: Array) -> Array:
    var _result: Array = []
    for _node in _team_node_list:
        if _node is MWTeam and is_instance_valid(_node):
            var _code: String = _node.get_npc_team_code()
            if _code != "" and not _result.has(_code):
                _result.append(_code)
    return _result


# 玩家打赢了这些 NPC 队伍：其中有接下的悬赏就发赏金。返回这次发了几条
# 由 MWorldScene 在已有的战斗结算（战利品、俘虏）之后调用
static func on_player_battle_victory(_team_codes: Array) -> int:
    var _count: int = 0
    for _bounty: Dictionary in get_bounty_list():
        if str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) != EconomyBountyConstants.STATUS_ACCEPTED:
            continue
        if not _team_codes.has(get_spawn_code(_bounty)):
            continue
        _complete_bounty(_bounty)
        _count += 1
    _prune_history()
    return _count


static func _complete_bounty(_bounty: Dictionary) -> void :
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    var _reward: int = int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0))

    # 钱只走 WSData.update_money()；赏金记进账本的「其他收入」（账本界面还没给悬赏单独一行）
    WSData.update_money(_reward, true)
    EconomyUtils.record_income(_reward, EconomyConstants.CATEGORY_OTHER_INCOME)
    # 声望：城市 / 首领悬赏给，村民委派不给（村民委派只涨所属城的地点关系）
    var _reputation: int = int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_REPUTATION, 0))
    if _reputation > 0:
        WSData.plus_player_reputation_value(float(_reputation))
    var _relation: int = int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_RELATION, 0))
    if _relation > 0:
        var _owner_city_code: String = get_owner_city_code(
            str(_bounty.get(EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE, ""))
        )
        if _owner_city_code != "":
            LocationUtils.plus_player_relation_value(_owner_city_code, float(_relation))
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.BOUNTY_COMPLETED,
        [get_team_name(_team_code), _reward]
    )

    # 首领悬赏打完了：把原版首领的刷新位释放回去
    if str(_bounty.get(EconomyBountyConstants.FIELD_KIND, "")) == EconomyBountyConstants.KIND_BOSS:
        set_boss_team_exist(_team_code, false)
    # 自己那条 econ_bounty_ 账本条目用完就删（普通强盗节点不会调 npc_team_die，留着只会越攒越多）
    _remove_team_entry(get_spawn_code(_bounty))
    var _track_id: String = str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, ""))
    if _track_id != "":
        EconomyTrackUtils.set_status(_track_id, EconomyTrackConstants.STATUS_DONE)
    _bounty[EconomyBountyConstants.FIELD_STATUS] = EconomyBountyConstants.STATUS_COMPLETED


# ------------------------------------------------------------------ 每日钩子

# 每天调用一次：过期的、目标队伍已经不在场的悬赏作废。返回这次作废了几条
static func on_day_pass() -> int:
    var _today: int = int(WSData.get_system_counter())
    var _count: int = 0
    # F5：原来每接一条悬赏就 find_team_node 全表扫一遍 team_root，条数一多就是平方级。
    # 这里先按队伍代码建一次临时索引，后面查表。索引只在这次调用里用，不跨帧保存。
    var _team_index: Dictionary = _build_team_node_index()
    for _bounty: Dictionary in get_bounty_list():
        if str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, "")) != EconomyBountyConstants.STATUS_ACCEPTED:
            continue
        var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
        if int(_bounty.get(EconomyBountyConstants.FIELD_DUE_DAY, 0)) < _today:
            _expire_bounty(_bounty, MessageConstants.MESSAGE_ENUM.BOUNTY_EXPIRED, [get_team_name(_team_code)])
            _count += 1
        elif not _has_team_node(_team_index, get_spawn_code(_bounty)):
            _expire_bounty(_bounty, MessageConstants.MESSAGE_ENUM.BOUNTY_TARGET_GONE, [get_team_name(_team_code)])
            _count += 1
    _restore_original_boss_flag()
    _prune_history()
    # 悬赏钩子先作废过期和队伍不在场的，任务线再看自己的三条（顺序反过来会漏判）
    EconomyJoinUtils.on_day_pass()
    return _count


static func _expire_bounty(_bounty: Dictionary, _message_enum: Dictionary, _keyword_list: Array) -> void :
    var _track_id: String = str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, ""))
    if _track_id != "":
        EconomyTrackUtils.set_status(_track_id, EconomyTrackConstants.STATUS_EXPIRED)
    _bounty[EconomyBountyConstants.FIELD_STATUS] = EconomyBountyConstants.STATUS_EXPIRED
    # 首领悬赏作废了：把原版首领的刷新位释放回去（否则那个首领永远刷不出来）
    if str(_bounty.get(EconomyBountyConstants.FIELD_KIND, "")) == EconomyBountyConstants.KIND_BOSS:
        set_boss_team_exist(str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, "")), false)
    _remove_team_entry(get_spawn_code(_bounty))
    GlobalMessageInterface.add_message(_message_enum, _keyword_list)


# 已完成和作废的悬赏只留最近几条，避免存档越来越大
static func _prune_history() -> void :
    var _list: Array = get_bounty_list()
    var _history_count: int = 0
    for _bounty: Dictionary in _list:
        var _status: String = str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, ""))
        if _status == EconomyBountyConstants.STATUS_COMPLETED or _status == EconomyBountyConstants.STATUS_EXPIRED:
            _history_count += 1
    while _history_count > EconomyConfig.BOUNTY_HISTORY_MAX:
        for _index in range(_list.size()):
            var _status: String = str(_list[_index].get(EconomyBountyConstants.FIELD_STATUS, ""))
            if _status == EconomyBountyConstants.STATUS_COMPLETED or _status == EconomyBountyConstants.STATUS_EXPIRED:
                _list.remove_at(_index)
                _history_count -= 1
                break


# 场上属于这条悬赏的那支队伍：靠 json.bounty_id 分辨。
# 同代码的原版队伍（bounty_id 为空）不算，否则卡片会显示原版首领的位置和战力
static func find_bounty_team_node(_bounty: Dictionary) -> MWTeam:
    var _team_code: String = get_spawn_code(_bounty)
    var _bounty_id: String = str(_bounty.get(EconomyBountyConstants.FIELD_ID, ""))
    if _team_code == "" or _bounty_id == "":
        return null
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return null
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null or not is_instance_valid(_team_root):
        return null
    for _child in _team_root.get_children():
        if _child is MWTeam and is_instance_valid(_child) and _child.get_npc_team_code() == _team_code \
                and str(_child.json.get("bounty_id", "")) == _bounty_id:
            return _child
    return null


# 悬赏队被删时会把原版首领的「已在场」标记清掉（MWTeamRobberBoss 走 npc_team_die）。
# 原版首领要是还活着，那个标记就得补回来，否则刷新系统 26 天保底会再刷一支同代码的。
# 每天跑一次：只认 bounty_id 为空的队伍（真正原版刷出来的那支）。
static func _restore_original_boss_flag() -> void:
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null or not is_instance_valid(_team_root):
        return
    # F5：原来每个强盗代码都全表扫一遍 team_root。先按「原版刷出来的队伍（bounty_id 为空）」
    # 建一次索引，代码数 × 场上队伍数 就不再有乘积项。索引只在这次调用里用。
    var _original_index: Dictionary = _build_team_node_index(true)
    for _code: String in get_all_bandit_team_code_list():
        var _entry: Dictionary = GlobalNpcTeamData.spawn_trigger_power_value_data.get(_code, {})
        if _entry.is_empty() or bool(_entry.get("is_team_exist", false)):
            continue
        var _node = _original_index.get(_code)
        if _node != null and is_instance_valid(_node):
            _entry["is_team_exist"] = true
            _entry["current_value"] = 0
