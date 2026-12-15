# 经营支柱 M8: 入伙任务线（任务书 design_round3/briefs/M8-任务线.md）
#
# 一条小任务线：声望够 → 出一条指定悬赏 → 打掉它 → 王国使者上门 → 去见国王（现有加入流程）
#
# 规则：
#   - 进度只放 economy_data["join_quest"]，随 WSData.get_save_data() 存取；
#     老存档没有这个键、或者缺字段，全部走 CommonUtils.get_value 补默认值，不崩
#   - 声望门槛复用现有 WSCountryData.get_required_reputation_to_join_country，不另设
#   - 指定悬赏是一条普通的悬赏（status=accepted），队伍代码用 econ_bounty_ 前缀，
#     生成 / 完成 / 发钱 / 发声望全部复用 EconomyBountyUtils，这里只负责「哪一条」和「打完之后」
#   - 计时只用 WSData.get_system_counter() 的整数日；不新建 Timer、不改 time_scale
#   - 钱不在这里动：赏金由 EconomyBountyUtils._complete_bounty 走 WSData.update_money()
#   - 每日推进由 EconomyBountyUtils.on_day_pass() 末尾调用 on_day_pass()（MWorldScene 一行不改）
class_name EconomyJoinUtils


# ------------------------------------------------------------------ 读写进度

# 任务线进度。老存档（没有这个键）给一份默认值，缺字段也补上，不崩
static func get_quest_data() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    var _quest = _data.get(EconomyJoinConstants.KEY_JOIN_QUEST)
    if not (_quest is Dictionary):
        _quest = {}
        _data[EconomyJoinConstants.KEY_JOIN_QUEST] = _quest

    _quest[EconomyJoinConstants.FIELD_STAGE] = int(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_STAGE, EconomyJoinConstants.STAGE_NONE
    ))
    _quest[EconomyJoinConstants.FIELD_COUNTRY] = str(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_COUNTRY, ""
    ))
    _quest[EconomyJoinConstants.FIELD_BOUNTY_IDS] = _normalize_bounty_ids(_quest)
    _quest[EconomyJoinConstants.FIELD_ENVOY_TEAM_UID] = str(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_ENVOY_TEAM_UID, ""
    ))
    _quest[EconomyJoinConstants.FIELD_ENVOY_DAY] = int(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_ENVOY_DAY, 0
    ))
    _quest[EconomyJoinConstants.FIELD_JOINED_DAY] = int(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_JOINED_DAY, 0
    ))
    _quest[EconomyJoinConstants.FIELD_LAST_DAY] = int(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_LAST_DAY, -1
    ))
    _quest[EconomyJoinConstants.FIELD_ENVOY_LAST_X] = int(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_ENVOY_LAST_X, 0
    ))
    _quest[EconomyJoinConstants.FIELD_ENVOY_LAST_Y] = int(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_ENVOY_LAST_Y, 0
    ))
    _quest[EconomyJoinConstants.FIELD_ENVOY_STUCK_DAYS] = int(CommonUtils.get_value(
        _quest, EconomyJoinConstants.FIELD_ENVOY_STUCK_DAYS, 0
    ))
    return _quest


static func get_stage() -> int:
    return int(get_quest_data()[EconomyJoinConstants.FIELD_STAGE])


static func get_country() -> String:
    return str(get_quest_data()[EconomyJoinConstants.FIELD_COUNTRY])


static func get_bounty_ids() -> Array:
    return get_quest_data()[EconomyJoinConstants.FIELD_BOUNTY_IDS].duplicate()


# 老存档兼容：bounty_ids 为空时把单条 bounty_id 迁成单元素数组
static func _normalize_bounty_ids(_quest: Dictionary) -> Array:
    var _result: Array = []
    var _raw = _quest.get(EconomyJoinConstants.FIELD_BOUNTY_IDS)
    if _raw is Array:
        for _id in _raw:
            var _one: String = str(_id)
            if _one != "" and not _result.has(_one):
                _result.append(_one)
    if _result.is_empty():
        var _legacy: String = str(CommonUtils.get_value(
            _quest, EconomyJoinConstants.LEGACY_FIELD_BOUNTY_ID, ""
        ))
        if _legacy != "":
            _result.append(_legacy)
            # 老存档：已经发出去的那一条就算数，不再补发；迁完把旧字段删掉，免得下次再迁
            _quest[EconomyJoinConstants.FIELD_LEGACY_SINGLE] = true
            _quest.erase(EconomyJoinConstants.LEGACY_FIELD_BOUNTY_ID)
    return _result


# 测试和调试用：把任务线清回未开始
static func reset_quest() -> void:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    _data[EconomyJoinConstants.KEY_JOIN_QUEST] = {}


# ------------------------------------------------------------------ 开始任务线

# 目标王国：声望够的王国里，王城离玩家最近的那个
# （三条悬赏就贴在王城边，玩家得走得到；门槛仍复用现有配置）
static func pick_target_country() -> String:
    var _reputation: int = SoldierUtils.get_player_reputation_value_int()
    var _country_list: Array = []
    var _best_need: int = CommonConstants.INT_MAX
    var _best_country: String = ""
    for _country: String in EconomyJoinConstants.get_kingdom_country_list():
        var _need: int = WSCountryData.get_required_reputation_to_join_country(_country)
        if _need > _reputation:
            continue
        _country_list.append(_country)
        if _need < _best_need:
            _best_need = _need
            _best_country = _country
    if _country_list.is_empty():
        return ""
    if _country_list.size() == 1:
        return str(_country_list[0])

    var _player_position: Vector2 = EconomyTrackUtils.get_player_position()
    if _player_position != Vector2.ZERO:
        var _city_code_list: Array = []
        for _country: String in _country_list:
            _city_code_list.append(EconomyJoinConstants.get_king_city_code(_country))
        var _nearest_city: String = GlobalLocationData.get_nearest_location_code_by_location_code_list(
            _player_position, _city_code_list
        )
        var _index: int = _city_code_list.find(_nearest_city)
        if _index >= 0:
            return str(_country_list[_index])

    # 还没有大地图 / 拿不到玩家位置：退回门槛最低的那个，结果可重复
    return _best_country


# 能不能开始：还没开始、还没加入任何国家、声望够得着某个王国
static func can_start() -> bool:
    if get_stage() != EconomyJoinConstants.STAGE_NONE:
        return false
    if SoldierUtils.get_player_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.NONE:
        return false
    return pick_target_country() != ""


# 开始任务线：一次写三条指定悬赏，stage 推到 1。返回是否真的开始了
static func try_start() -> bool:
    if not can_start():
        return false
    var _country: String = pick_target_country()
    var _bounty_list: Array = []
    for _index in range(EconomyJoinConstants.BOUNTY_COUNT):
        var _bounty: Dictionary = _make_quest_bounty(_country, _index)
        if _bounty.is_empty():
            return false
        _bounty_list.append(_bounty)

    # 悬赏先写进列表再让 EconomyBountyUtils 把目标队伍放上场：
    # 那支队伍靠 spawn_code 和这条悬赏对上（econ_bounty_ 前缀，节点类是普通 MWTeamRobber）
    var _all_list: Array = EconomyBountyUtils.get_bounty_list()
    for _bounty: Dictionary in _bounty_list:
        _all_list.append(_bounty)

    # 三条里有一条放不下（大地图还没就绪之类）就全撤，明天再试，
    # 不让任务线卡在「只剩两条」的半成品上
    for _index in range(_bounty_list.size()):
        var _spawn_distance: float = float(EconomyJoinConstants.BOUNTY_SPAWN_DISTANCE_LIST[_index])
        if EconomyBountyUtils.ensure_team_on_map(_bounty_list[_index], _spawn_distance):
            continue
        _rollback_bounties(_bounty_list)
        return false

    # 三条都上场了才挂追踪目标（面板三行、地图三个标记）
    var _bounty_ids: Array = []
    for _bounty: Dictionary in _bounty_list:
        _bounty[EconomyBountyConstants.FIELD_TRACK_ID] = _add_quest_track_target(_bounty)
        _bounty_ids.append(str(_bounty.get(EconomyBountyConstants.FIELD_ID, "")))

    var _quest: Dictionary = get_quest_data()
    _quest[EconomyJoinConstants.FIELD_STAGE] = EconomyJoinConstants.STAGE_BOUNTY
    _quest[EconomyJoinConstants.FIELD_COUNTRY] = _country
    _quest[EconomyJoinConstants.FIELD_BOUNTY_IDS] = _bounty_ids
    _quest[EconomyJoinConstants.FIELD_LEGACY_SINGLE] = false
    _quest[EconomyJoinConstants.FIELD_BOUNTY_DONE_IDS] = []
    _show_center_message(EconomyJoinConstants.TEXT_START_TIP.format([_get_city_name(_country)]))
    return true


# 开始 / 补发失败时的回撤：列表里删掉，场上已经生成的那几支也一起收掉
static func _rollback_bounties(_bounty_list: Array) -> void:
    var _all_list: Array = EconomyBountyUtils.get_bounty_list()
    for _bounty: Dictionary in _bounty_list:
        _all_list.erase(_bounty)
        var _team: MWTeam = EconomyBountyUtils.find_team_node(EconomyBountyUtils.get_spawn_code(_bounty))
        if _team != null and is_instance_valid(_team):
            _team.delete(false)
        # 队伍占的刷新位也放掉，不然这个模板下次刷不出来
        EconomyBountyUtils._remove_team_entry(EconomyBountyUtils.get_spawn_code(_bounty))


# 给一条任务线悬赏挂追踪目标：面板一行、地图一个标记
static func _add_quest_track_target(_bounty: Dictionary) -> String:
    var _team_code: String = str(_bounty.get(EconomyBountyConstants.FIELD_TEAM_CODE, ""))
    return EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_BOUNTY,
        EconomyTrackConstants.FIELD_TITLE: EconomyBountyTextConstants.TRACK_TITLE.format([
            EconomyBountyUtils.get_team_name(_team_code)
        ]),
        EconomyTrackConstants.FIELD_TEAM_CODE: EconomyBountyUtils.get_spawn_code(_bounty),
        EconomyTrackConstants.FIELD_DUE_DAY: int(_bounty.get(EconomyBountyConstants.FIELD_DUE_DAY, -1)),
        EconomyTrackConstants.FIELD_DETAIL: EconomyBountyTextConstants.TRACK_DETAIL.format([
            int(_bounty.get(EconomyBountyConstants.FIELD_REWARD_MONEY, 0)),
            _get_city_name(str(_bounty.get(EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE, ""))),
            EconomyBountyUtils._get_track_where_text(_bounty),
        ]),
    })


# 王国 → 王城名（文案里用）
static func _get_city_name(_country: String) -> String:
    var _city_code: String = EconomyJoinConstants.get_king_city_code(_country)
    if _city_code == "":
        return ""
    return LocationUtils.get_location_name_by_location_code(_city_code)


# 一条指定悬赏。人数写死（18 / 25 / 32，固定难度），不走 _make_bounty 的按玩家战力现算；
# 赏金和声望照布告栏口径现算（get_reward_for_power、clampi(赏金/100, 2, 40)）
static func _make_quest_bounty(_country: String, _index: int) -> Dictionary:
    if _index < 0 or _index >= EconomyJoinConstants.BOUNTY_COUNT:
        return {}
    var _team_code: String = str(EconomyJoinConstants.BOUNTY_TEMPLATE_TEAM_CODE_LIST[_index])
    var _config: Dictionary = NpcTeamConfig.get_villain_boss_config(_team_code)
    if _config.is_empty():
        return {}
    var _location_code: String = EconomyJoinConstants.get_king_city_code(_country)
    if _location_code == "":
        return {}
    var _today: int = int(WSData.get_system_counter())
    var _bounty_id: String = _make_quest_bounty_id(_country, _today, _index)
    var _count: int = int(EconomyJoinConstants.BOUNTY_SOLDIER_COUNT_LIST[_index])
    var _power: int = maxi(roundi(EconomyBountyUtils.get_average_soldier_power(_team_code) * float(_count)), 1)
    var _reward: int = EconomyBountyUtils.get_reward_for_power(_power)
    return {
        EconomyBountyConstants.FIELD_ID: _bounty_id,
        EconomyBountyConstants.FIELD_TEAM_CODE: _team_code,
        # econ_bounty_<模板队伍代码>__<悬赏 id>：不在 VILLAIN_BOSS_CONFIG 里，所以是普通强寇
        EconomyBountyConstants.FIELD_SPAWN_CODE: (
            EconomyBountyConstants.SPAWN_CODE_PREFIX
            + _team_code
            + EconomyBountyConstants.SPAWN_CODE_SEPARATOR
            + _bounty_id
        ),
        EconomyBountyConstants.FIELD_TEAM_SMALL_TYPE: str(_config.get("team_small_type", "")),
        EconomyBountyConstants.FIELD_KIND: EconomyJoinConstants.BOUNTY_KIND,
        EconomyBountyConstants.FIELD_TIER: EconomyJoinConstants.BOUNTY_TIER,
        EconomyBountyConstants.FIELD_REWARD_MONEY: _reward,
        EconomyBountyConstants.FIELD_REWARD_REPUTATION: clampi(_reward / 100, 2, 40),
        EconomyBountyConstants.FIELD_REWARD_RELATION: 0,
        EconomyBountyConstants.FIELD_SOLDIER_COUNT: _count,
        EconomyBountyConstants.FIELD_POWER_ESTIMATE: _power,
        EconomyBountyConstants.FIELD_DUE_DAY: _today + EconomyJoinConstants.BOUNTY_DUE_DAYS,
        EconomyBountyConstants.FIELD_STATUS: EconomyBountyConstants.STATUS_ACCEPTED,
        EconomyBountyConstants.FIELD_BOARD_LOCATION_CODE: _location_code,
        # 追踪目标的 id 在三条都上场之后才填（见 try_start）
        EconomyBountyConstants.FIELD_TRACK_ID: "",
        EconomyBountyConstants.FIELD_CREATED_DAY: _today,
        EconomyBountyConstants.FIELD_ACCEPTED_DAY: _today,
        # 不占「最多同时接 2 条」的名额（EconomyBountyUtils.accept_bounty 只数普通悬赏）
        EconomyJoinConstants.FIELD_IS_JOIN_QUEST: true,
    }


static func _make_quest_bounty_id(_country: String, _today: int, _index: int) -> String:
    var _base: String = "%s_%s_%d_%d" % [
        EconomyJoinConstants.BOUNTY_ID_PREFIX, _country, _today, _index + 1
    ]
    var _id: String = _base
    var _serial: int = 2
    while not EconomyBountyUtils.get_bounty_by_id(_id).is_empty():
        _id = "%s_%d" % [_base, _serial]
        _serial += 1
    return _id


# 这条任务线的三条悬赏（被 _prune_history 裁掉的那条不在里面）
static func get_quest_bounties() -> Array:
    var _result: Array = []
    for _bounty_id: String in get_bounty_ids():
        var _bounty: Dictionary = EconomyBountyUtils.get_bounty_by_id(_bounty_id)
        if not _bounty.is_empty():
            _result.append(_bounty)
    return _result


# 第 _index 条（0 .. BOUNTY_COUNT-1），没了就是空字典
static func get_quest_bounty(_index: int) -> Dictionary:
    var _bounty_ids: Array = get_bounty_ids()
    if _index < 0 or _index >= _bounty_ids.size():
        return {}
    return EconomyBountyUtils.get_bounty_by_id(str(_bounty_ids[_index]))


# ------------------------------------------------------------------ 每日推进

# 每天在每日结算链的最后调用一次（由 EconomyBountyUtils.on_day_pass() 末尾调用，MWorldScene 一行不改）
static func on_day_pass() -> void:
    var _quest: Dictionary = get_quest_data()
    var _today: int = int(WSData.get_system_counter())
    # 同一天只推进一次：重复调用不会推进两次
    if int(_quest.get(EconomyJoinConstants.FIELD_LAST_DAY, -1)) == _today:
        return
    _quest[EconomyJoinConstants.FIELD_LAST_DAY] = _today

    # 经营支柱 M8 任务 B: 买下的村每天查一次村庄守则（任务线推进逻辑不动）
    EconomyFiefConstants.on_day_pass_village_rules()
    EconomyFiefConstants.on_day_pass_village_rules()

    # 老存档那条悬赏：补上任务线标记和追踪目标
    if bool(_quest.get(EconomyJoinConstants.FIELD_LEGACY_SINGLE, false)):
        _fix_legacy_bounty(_quest)
    var _stage: int = int(_quest[EconomyJoinConstants.FIELD_STAGE])

    # 已经加入王国：任务线收尾，使者走人
    if _stage != EconomyJoinConstants.STAGE_NONE and _stage < EconomyJoinConstants.STAGE_JOINED:
        if _is_joined_country(str(_quest[EconomyJoinConstants.FIELD_COUNTRY])):
            _quest[EconomyJoinConstants.FIELD_STAGE] = EconomyJoinConstants.STAGE_JOINED
            _quest[EconomyJoinConstants.FIELD_JOINED_DAY] = _today
            recall_envoy()
            return

    match _stage:
        EconomyJoinConstants.STAGE_NONE:
            try_start()
        EconomyJoinConstants.STAGE_BOUNTY:
            # 悬赏今天刚好打完：当天就把使者叫来，不用等到明天
            if _check_bounty_done():
                _ensure_envoy(_quest, _today)
        EconomyJoinConstants.STAGE_BOUNTY_DONE:
            _ensure_envoy(_quest, _today)
        EconomyJoinConstants.STAGE_ENVOY_VISITED:
            # 使者把话说完就走了。玩家还站在使者面前（可能正在对话）就先不动他，
            # 免得对话还没结束队伍就被删掉；玩家走开之后再回收
            var _envoy_visited: MWTeam = find_envoy_team()
            if _envoy_visited != null and not _is_envoy_near_player(_envoy_visited):
                recall_envoy()
        _:
            pass


# 三条指定悬赏全部打掉才推到 stage 2（返回 true）；
# 有缺的 / 过期的就补那一条，别让任务线断
static func _check_bounty_done() -> bool:
    var _quest: Dictionary = get_quest_data()
    var _bounty_ids: Array = get_bounty_ids()
    var _done_ids: Array = _get_bounty_done_ids(_quest)
    var _count: int = _get_bounty_count(_quest)
    if _bounty_ids.size() < _count:
        _reissue_bounties(_quest)
        return false

    var _all_done: bool = true
    var _need_reissue: bool = false
    for _index in range(_bounty_ids.size()):
        var _id: String = str(_bounty_ids[_index])
        # 已经打过并记下来的：记录被历史裁剪掉了也还算打过
        if _id != "" and _done_ids.has(_id):
            continue
        var _bounty: Dictionary = get_quest_bounty(_index)
        if _bounty.is_empty():
            _all_done = false
            _need_reissue = true
            continue
        var _status: String = str(_bounty.get(EconomyBountyConstants.FIELD_STATUS, ""))
        if _status == EconomyBountyConstants.STATUS_COMPLETED:
            _done_ids.append(_id)
            continue
        _all_done = false
        if _status != EconomyBountyConstants.STATUS_ACCEPTED:
            _need_reissue = true

    _quest[EconomyJoinConstants.FIELD_BOUNTY_DONE_IDS] = _done_ids

    if _all_done:
        _quest[EconomyJoinConstants.FIELD_STAGE] = EconomyJoinConstants.STAGE_BOUNTY_DONE
        _show_center_message(EconomyJoinConstants.TEXT_BOUNTY_DONE_TIP)
        return true
    if _need_reissue:
        _reissue_bounties(_quest)
    return false

# 逐条补发：过期 / 目标跑了的补一条新的，已打完的留着（三条全部打掉才算过）
static func _reissue_bounties(_quest: Dictionary) -> void:
    var _country: String = str(_quest[EconomyJoinConstants.FIELD_COUNTRY])
    var _bounty_ids: Array = get_bounty_ids()
    var _done_ids: Array = _get_bounty_done_ids(_quest)
    var _count: int = _get_bounty_count(_quest)
    while _bounty_ids.size() < _count:
        _bounty_ids.append("")
    var _list: Array = EconomyBountyUtils.get_bounty_list()
    var _replaced: bool = false
    for _index in range(_count):
        var _old_id: String = str(_bounty_ids[_index])
        if _old_id != "":
            # 已经打过并记下来的：留着，不再补发
            if _done_ids.has(_old_id):
                continue
            var _old: Dictionary = EconomyBountyUtils.get_bounty_by_id(_old_id)
            var _old_status: String = str(_old.get(EconomyBountyConstants.FIELD_STATUS, ""))
            # 还在的、已经打完的都留着
            if _old_status == EconomyBountyConstants.STATUS_ACCEPTED:
                continue
            if _old_status == EconomyBountyConstants.STATUS_COMPLETED:
                _done_ids.append(_old_id)
                continue
            # 过期了：先从列表里抽掉旧记录
            for _i in range(_list.size() - 1, -1, -1):
                if str(_list[_i].get(EconomyBountyConstants.FIELD_ID, "")) == _old_id:
                    _list.remove_at(_i)
            _replaced = true
        var _bounty: Dictionary = _make_quest_bounty(_country, _index)
        if _bounty.is_empty():
            _bounty_ids[_index] = ""
            continue
        _list.append(_bounty)
        var _spawn_distance: float = float(EconomyJoinConstants.BOUNTY_SPAWN_DISTANCE_LIST[_index])
        if not EconomyBountyUtils.ensure_team_on_map(_bounty, _spawn_distance):
            _list.erase(_bounty)
            _bounty_ids[_index] = ""
            continue
        _bounty[EconomyBountyConstants.FIELD_TRACK_ID] = _add_quest_track_target(_bounty)
        _bounty_ids[_index] = str(_bounty.get(EconomyBountyConstants.FIELD_ID, ""))
    _quest[EconomyJoinConstants.FIELD_BOUNTY_IDS] = _bounty_ids
    _quest[EconomyJoinConstants.FIELD_BOUNTY_DONE_IDS] = _done_ids
    # 只有「原来的那条跑了」才提示；头一回凑条数不提示
    if _replaced:
        _show_center_message(EconomyJoinConstants.TEXT_REISSUE_TIP)


# 老存档只有一条的按一条算；新开的三条
static func _get_bounty_count(_quest: Dictionary) -> int:
    if bool(_quest.get(EconomyJoinConstants.FIELD_LEGACY_SINGLE, false)):
        return 1
    return EconomyJoinConstants.BOUNTY_COUNT


# 已经打掉并记下来的悬赏 id（记录被历史裁剪掉了也还算打过）
static func _get_bounty_done_ids(_quest: Dictionary) -> Array:
    var _raw = _quest.get(EconomyJoinConstants.FIELD_BOUNTY_DONE_IDS)
    var _result: Array = []
    if _raw is Array:
        for _id in _raw:
            var _one: String = str(_id)
            if _one != "" and not _result.has(_one):
                _result.append(_one)
    return _result


# 老存档那条悬赏没有任务线标记，也不占接单名额；没挂追踪的补一个
static func _fix_legacy_bounty(_quest: Dictionary) -> void:
    var _ids: Array = _quest[EconomyJoinConstants.FIELD_BOUNTY_IDS]
    if _ids.is_empty():
        return
    var _bounty: Dictionary = EconomyBountyUtils.get_bounty_by_id(str(_ids[0]))
    if _bounty.is_empty():
        return
    _bounty[EconomyJoinConstants.FIELD_IS_JOIN_QUEST] = true
    if str(_bounty.get(EconomyBountyConstants.FIELD_TRACK_ID, "")) == "":
        _bounty[EconomyBountyConstants.FIELD_TRACK_ID] = _add_quest_track_target(_bounty)


static func _is_joined_country(_country: String) -> bool:
    if _country == "":
        return false
    return SoldierUtils.get_player_belong_country() == _country


# ------------------------------------------------------------------ 使者

# 使者英雄在不在注册表里（英雄名单、对话脚本、立绘都从那张表出）
static func is_envoy_hero_registered() -> bool:
    return ModNpcRegistry.has_npc(EconomyJoinConstants.ENVOY_HERO_UID)


static func get_envoy_leader_uid() -> String:
    return EconomyJoinConstants.ENVOY_HERO_UID


# stage 2 每天跑：使者不在就生成，在就让他朝玩家走；卡住或者离太远就瞬移过去
static func _ensure_envoy(_quest: Dictionary, _today: int) -> void:
    var _envoy: MWTeam = find_envoy_team()
    if _envoy == null:
        if spawn_envoy():
            _quest[EconomyJoinConstants.FIELD_ENVOY_DAY] = _today
            _quest[EconomyJoinConstants.FIELD_ENVOY_STUCK_DAYS] = 0
            _show_center_message(EconomyJoinConstants.TEXT_ENVOY_CAME_TIP.format([
                WSCountryData.get_country_name(str(_quest[EconomyJoinConstants.FIELD_COUNTRY]))
            ]))
        return

    _drive_envoy(_quest, _envoy)

    # 阶段只认对话：走到身边不再自动推进（免得玩家还没看见使者就跳了阶段）


# 让使者朝玩家走；卡住（连续几天没挪窝）或者离得太远就瞬移到玩家附近的可走点
static func _drive_envoy(_quest: Dictionary, _envoy: MWTeam) -> void:
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return
    var _player_node = _mworld.player_team_node
    if _player_node == null or not is_instance_valid(_player_node):
        return
    var _player_position: Vector2 = _player_node.global_position

    var _last_x: int = int(_quest[EconomyJoinConstants.FIELD_ENVOY_LAST_X])
    var _last_y: int = int(_quest[EconomyJoinConstants.FIELD_ENVOY_LAST_Y])
    var _now_x: int = roundi(_envoy.global_position.x)
    var _now_y: int = roundi(_envoy.global_position.y)
    var _moved: bool = (_now_x != _last_x) or (_now_y != _last_y)
    var _stuck_days: int = int(_quest[EconomyJoinConstants.FIELD_ENVOY_STUCK_DAYS])
    if _moved:
        _stuck_days = 0
    else:
        _stuck_days += 1
    _quest[EconomyJoinConstants.FIELD_ENVOY_LAST_X] = _now_x
    _quest[EconomyJoinConstants.FIELD_ENVOY_LAST_Y] = _now_y
    _quest[EconomyJoinConstants.FIELD_ENVOY_STUCK_DAYS] = _stuck_days

    var _too_far: bool = _envoy.global_position.distance_to(_player_position) > EconomyJoinConstants.ENVOY_TELEPORT_DISTANCE
    var _stuck: bool = _stuck_days >= EconomyJoinConstants.ENVOY_STUCK_DAYS
    if _too_far or _stuck:
        var _spot: Vector2 = pick_walkable_position_near(_mworld, _player_position)
        if _spot != Vector2.ZERO:
            _envoy.global_position = _spot
            _envoy.move_to_target(_spot)
            _quest[EconomyJoinConstants.FIELD_ENVOY_STUCK_DAYS] = 0
            _quest[EconomyJoinConstants.FIELD_ENVOY_LAST_X] = roundi(_spot.x)
            _quest[EconomyJoinConstants.FIELD_ENVOY_LAST_Y] = roundi(_spot.y)
        return

    # 还走得动：把目标点换成玩家脚下，队伍自己的移动系统会一步步走过去
    _envoy.move_to_target(_player_position)


static func _is_envoy_near_player(_envoy: MWTeam) -> bool:
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return false
    var _player_node = _mworld.player_team_node
    if _player_node == null or not is_instance_valid(_player_node):
        return false
    return _envoy.global_position.distance_to(_player_node.global_position) <= EconomyJoinConstants.ENVOY_TALK_DISTANCE


# 场上那支使者队，不在就返回 null
static func find_envoy_team() -> MWTeam:
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return null
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null or not is_instance_valid(_team_root):
        return null
    for _child in _team_root.get_children():
        if not (_child is MWTeam) or not is_instance_valid(_child):
            continue
        # 已经叫去回收（queue_free）的不算还在场上
        if _child.is_queued_for_deletion():
            continue
        if _child.get_npc_team_code() == EconomyJoinConstants.ENVOY_TEAM_CODE:
            return _child
    return null


# 生成使者：单人 VILLAGER 队（节点类 MWTeamVillager），落在玩家附近的可走点
static func spawn_envoy() -> bool:
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return false
    if find_envoy_team() != null:
        return true
    var _player_node = _mworld.player_team_node
    if _player_node == null or not is_instance_valid(_player_node):
        return false

    var _spot: Vector2 = pick_walkable_position_near(_mworld, _player_node.global_position)
    if _spot == Vector2.ZERO:
        return false

    # 队长就是注册表里的使者：名字、性别、对话脚本、立绘都从 ModNpcRegistry 出。
    # 表里没有就不生成（免得出一支没名字的队长，两个崩点都是这么来的）
    var _hero_json: Dictionary = ModNpcRegistry.build_hero_json(EconomyJoinConstants.ENVOY_HERO_UID)
    if _hero_json.is_empty():
        return false
    var _team_list: Array = [
        {
            "uid": EconomyJoinConstants.ENVOY_HERO_UID,
            "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
        },
    ]

    # 队伍 json 照 generate_villager_team_json 的字段自己拼：
    # 走 TeamUtils.generate_team_json 的话 repair_mw_team_json 会在缺 origin_location_code 的
    # 村民队上抛一条 SCRIPT ERROR（TeamUtils.gd:1202），拼全了就不会报
    var _country: String = get_country()
    var _team_json: Dictionary = {
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BUXIAO,
        "position": _spot,
        "money": 0,
        "goods": [],
        "team": _team_list,
        "team_name": EconomyJoinConstants.ENVOY_TEAM_NAME,
        "npc_team_code": EconomyJoinConstants.ENVOY_TEAM_CODE,
        "belong_country": _country,
        "origin_location_code": EconomyJoinConstants.get_king_city_code(_country),
        "target_location_code": "",
        "ignore_food_consume": true,
        "current_food_morale": 20,
        "food_stock_value": 100,
        # 不巡逻：站着等玩家过来
        "behavior_data": {
            "patrol_origin_position": _spot,
            "patrol_radius": 0,
            "move_distance_interval": [40, 80],
        },
    }
    if EconomyJoinConstants.USE_NEUTRAL_SMALL_TYPE:
        # 见 EconomyJoinConstants 的说明：这个 team_small_type 在 TeamUtils.get_team_rel_value
        # 里对谁都返回中立（禁改文件里已经有的那一段），所以任何队伍都不会来打他
        _team_json.team_small_type = MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BLACK_MOON_PAPACY
    TeamUtils.repair_mw_team_json(_team_json)

    _mworld.create_team(_team_json)

    var _envoy: MWTeam = find_envoy_team()
    if _envoy == null:
        return false
    get_quest_data()[EconomyJoinConstants.FIELD_ENVOY_TEAM_UID] = _envoy.get_uid()
    return true


# 回收使者：队伍离开地图，记录清掉。玩家加入王国、或者使者把话说完时调用
static func recall_envoy() -> bool:
    var _quest: Dictionary = get_quest_data()
    _quest[EconomyJoinConstants.FIELD_ENVOY_TEAM_UID] = ""
    _quest[EconomyJoinConstants.FIELD_ENVOY_STUCK_DAYS] = 0
    var _envoy: MWTeam = find_envoy_team()
    if _envoy == null:
        return false
    _envoy.delete(false)
    return true


# 使者把话说完：stage 2 → 3。由 ModKingEnvoyDialogue 在会面时调用
static func on_envoy_talked() -> void:
    var _quest: Dictionary = get_quest_data()
    if int(_quest[EconomyJoinConstants.FIELD_STAGE]) != EconomyJoinConstants.STAGE_BOUNTY_DONE:
        return
    _quest[EconomyJoinConstants.FIELD_STAGE] = EconomyJoinConstants.STAGE_ENVOY_VISITED
    _show_center_message(EconomyJoinConstants.TEXT_ENVOY_LEFT_TIP)


# ------------------------------------------------------------------ 可走点

# 在玩家周围找一个可走点（照 TeamUtils._pick_buxiao_position 的做法）：
# 候选点吸附到导航网格（山体、障碍不在网格里，吸附偏差大 = 不可走），
# 再从玩家位置到吸附点找一条导航路径（保证玩家能走到使者面前）。
# 导航网格还没建好时路径查不出来：先放宽成只要求吸附偏差 ≤ 60，比不生成强；
# 实在不行才退回环形随机点，那个点也要吸附到导航网格上（不能直接落在山体里）。
static func pick_walkable_position_near(_mworld: Node, _center: Vector2) -> Vector2:
    if _mworld == null or not is_instance_valid(_mworld):
        return Vector2.ZERO
    var _map_size: Vector2 = _mworld.map_size
    var _nav_map: RID = RID()
    if _mworld.get_world_2d() != null:
        _nav_map = _mworld.get_world_2d().navigation_map
        NavigationServer2D.map_force_update(_nav_map)
        var _angle_start: float = randf() * TAU
        # 路径查不到时留一个「只过了吸附关」的备用点
        var _relaxed: Vector2 = Vector2.ZERO
        for _distance: float in EconomyJoinConstants.ENVOY_SPAWN_DISTANCE_LIST:
            for _index in range(12):
                var _angle: float = _angle_start + TAU * float(_index) / 12.0
                var _candidate: Vector2 = _center + Vector2.RIGHT.rotated(_angle) * _distance
                _candidate.x = clampf(_candidate.x, 50.0, _map_size.x - 50.0)
                _candidate.y = clampf(_candidate.y, 50.0, _map_size.y - 50.0)
                var _snapped: Vector2 = NavigationServer2D.map_get_closest_point(_nav_map, _candidate)
                if _snapped == Vector2.ZERO and _candidate != Vector2.ZERO:
                    continue
                if _snapped.distance_to(_candidate) > EconomyJoinConstants.ENVOY_SPAWN_SNAP_TOLERANCE:
                    continue
                var _path: PackedVector2Array = NavigationServer2D.map_get_path(_nav_map, _center, _snapped, false)
                if _path.size() >= 2:
                    return _snapped
                if _relaxed == Vector2.ZERO:
                    _relaxed = _snapped
        if _relaxed != Vector2.ZERO:
            return _relaxed
    var _fallback_angle: float = randf() * TAU
    var _fallback_distance: float = float(EconomyJoinConstants.ENVOY_SPAWN_DISTANCE_LIST[0])
    var _result: Vector2 = _center + Vector2.RIGHT.rotated(_fallback_angle) * _fallback_distance
    _result.x = clampf(_result.x, 50.0, _map_size.x - 50.0)
    _result.y = clampf(_result.y, 50.0, _map_size.y - 50.0)
    # 兜底点也吸附一次：吸附偏差太大（掉进山体）就照旧用没吸附的点，宁可稍偏也不能不出现
    if _nav_map.is_valid():
        var _snapped_fallback: Vector2 = NavigationServer2D.map_get_closest_point(_nav_map, _result)
        if _snapped_fallback != Vector2.ZERO \
        and _snapped_fallback.distance_to(_result) <= EconomyJoinConstants.ENVOY_SPAWN_SNAP_TOLERANCE:
            return _snapped_fallback
    return _result


# ------------------------------------------------------------------ 提示

static func _show_center_message(_text: String) -> void:
    GlobalMessageInterface.show_center_message(_text, 3.0)
