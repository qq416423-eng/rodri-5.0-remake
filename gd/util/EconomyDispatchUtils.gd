# 经营支柱 M7 第 1 步: 派遣的数据层 + 每日钩子
#
# 规则（定稿 design_round5/M7-方案-定稿.md §2 / §4 / §7）：
#   - 全图同时只 1 件差事；每周期（账本 20 天）派遣收入合计封顶 800 德里
#   - 计时只用 WSData.system_counter；每天由 MWorldScene 的每日链末尾调一次 on_day_pass()
#   - 钱只走 WSData.get_player_money() / update_money()，赏金记进账本的「其他收入」
#   - 存档只写 EconomyUtils.get_economy_data()（dispatches / dispatch_period / dispatch_next_id），
#     三个键缺失时懒初始化，老存档不崩
#   - 派出时不新造行为状态：按 §4.1 整体替换 behavior_data（巡逻中心点 + 半径），用原版巡逻真的走
#   - 结算必须读分队真实位置：分队原地不动领不到钱
#   - 清剿在第 4 步，这里用 load(RAID_UTILS_PATH) + has_method 调，没合进来就当没开放
#   - 不新建界面、不加 Timer、不加自动加载
class_name EconomyDispatchUtils


# 清剿模块的脚本缓存（只 load 一次；不存在就当没开放）
static var _raid_script_loaded: bool = false
static var _raid_script: Script = null


# ------------------------------------------------------------------ 读写差事记录

# economy_data 里的差事列表。老存档没有这个键时补一个空数组。
static func get_dispatch_list() -> Array:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyDispatchConstants.KEY_DISPATCHES) is Array):
        _data[EconomyDispatchConstants.KEY_DISPATCHES] = []
    return _data[EconomyDispatchConstants.KEY_DISPATCHES]


# 进行中的那一件（最多 1 件）。没有就返回 {}
static func get_active_dispatch() -> Dictionary:
    for _dispatch in get_dispatch_list():
        if _dispatch is Dictionary \
                and str(_dispatch.get(EconomyDispatchConstants.FIELD_STATUS, "")) \
                == EconomyDispatchConstants.STATUS_ACTIVE:
            return _dispatch
    return {}


static func has_active_dispatch() -> bool:
    return not get_active_dispatch().is_empty()


# 已结束的差事（最近的在前，给测试和第 3 步看）
static func get_finished_dispatch_list() -> Array:
    var _result: Array = []
    var _list: Array = get_dispatch_list()
    for _index in range(_list.size() - 1, -1, -1):
        var _dispatch = _list[_index]
        if _dispatch is Dictionary \
                and str(_dispatch.get(EconomyDispatchConstants.FIELD_STATUS, "")) \
                != EconomyDispatchConstants.STATUS_ACTIVE:
            _result.append(_dispatch)
    return _result


# 下一条差事的编号（自增，写回存档）
static func _take_next_id() -> int:
    var _id: int = _peek_next_id()
    EconomyUtils.get_economy_data()[EconomyDispatchConstants.KEY_NEXT_ID] = _id + 1
    return _id


# 看一眼下一条编号（不写存档）
static func _peek_next_id() -> int:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    var _id: int = int(_data.get(EconomyDispatchConstants.KEY_NEXT_ID, 0))
    if _id <= 0:
        _id = 1
    return _id


# 已结束的差事只留最近 HISTORY_MAX 条；进行中的一条都不动
static func _prune_history() -> void:
    var _list: Array = get_dispatch_list()
    var _finished_count: int = 0
    for _dispatch in _list:
        if _dispatch is Dictionary \
                and str(_dispatch.get(EconomyDispatchConstants.FIELD_STATUS, "")) \
                != EconomyDispatchConstants.STATUS_ACTIVE:
            _finished_count += 1
    var _index: int = 0
    while _finished_count > EconomyDispatchConstants.HISTORY_MAX and _index < _list.size():
        var _dispatch = _list[_index]
        if _dispatch is Dictionary \
                and str(_dispatch.get(EconomyDispatchConstants.FIELD_STATUS, "")) \
                != EconomyDispatchConstants.STATUS_ACTIVE:
            _list.remove_at(_index)
            _finished_count -= 1
            continue
        _index += 1


# ------------------------------------------------------------------ 本周期已付

# 本周期已付多少德里。跨周期时自动清零（定稿 §7 dispatch_period）。
static func get_period_paid() -> int:
    return int(_get_period().get(EconomyDispatchConstants.PERIOD_FIELD_PAID_TOTAL, 0))


static func _get_period() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyDispatchConstants.KEY_PERIOD) is Dictionary):
        _data[EconomyDispatchConstants.KEY_PERIOD] = {}
    var _period: Dictionary = _data[EconomyDispatchConstants.KEY_PERIOD]
    var _index: int = EconomyUtils.get_period_index()
    if int(_period.get(EconomyDispatchConstants.PERIOD_FIELD_INDEX, -1)) != _index:
        _period[EconomyDispatchConstants.PERIOD_FIELD_INDEX] = _index
        _period[EconomyDispatchConstants.PERIOD_FIELD_PAID_TOTAL] = 0
    return _period


# ------------------------------------------------------------------ 分队读数

static func is_node_alive(_node) -> bool:
    if _node == null:
        return false
    if not is_instance_valid(_node):
        return false
    if _node.is_queued_for_deletion():
        return false
    return true


# 这个分队长现在带的那支分队节点（不在图上就返回 null）
static func get_hero_team_node(_hero_uid: String):
    if _hero_uid == "":
        return null
    for _team_uid in WSData.team_node_info:
        var _node = WSData.team_node_info[_team_uid]
        if not is_node_alive(_node):
            continue
        if not (_node is MWTeam):
            continue
        if str(_node.json.get("appointed_leader_uid", "")) == _hero_uid:
            return _node
    return null


# 分队里非英雄的士兵数（不含分队长本人）
static func count_soldiers(_node) -> int:
    if not is_node_alive(_node) or not (_node is MWTeam):
        return 0
    var _count: int = 0
    for _simple_json in _node.json.get("team", []):
        if not (_simple_json is Dictionary):
            continue
        if int(_simple_json.get("htype", BSSoldierConstants.H_TYPE_ENUM.SOLDIER)) \
                == BSSoldierConstants.H_TYPE_ENUM.HERO:
            continue
        _count += 1
    return _count


# 分队里有没有临时兵（用原始字段判断：合同丢了但标记还在的也拦，定稿 1.5）
static func has_temp_soldier(_node) -> bool:
    if not is_node_alive(_node) or not (_node is MWTeam):
        return false
    for _simple_json in _node.json.get("team", []):
        if not (_simple_json is Dictionary):
            continue
        if str(_simple_json.get(EconomyHireConstants.SOLDIER_FIELD_HIRE_ID, "")) != "":
            return true
    return false


# 分队正在打仗：当天不碰它（不结算、不改巡逻数据）
static func is_team_in_battle(_node) -> bool:
    if not is_node_alive(_node) or not (_node is MWTeam):
        return false
    return _node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK


# 累计胜场 =（掠夺等级 − 1）× 每级场数 + 本级的胜场计数（定稿 §4.2）
static func get_wins_by_json(_team_json: Dictionary) -> int:
    if not (_team_json is Dictionary):
        return 0
    var _level: int = maxi(int(_team_json.get("looting_level", 1)), 1)
    var _win_count: int = maxi(int(_team_json.get("battle_win_count", 0)), 0)
    return (_level - 1) * MWConfig.MOD_LOOTING_LEVEL_UP_BATTLES + _win_count


static func get_wins(_node) -> int:
    if not is_node_alive(_node) or not (_node is MWTeam):
        return 0
    return get_wins_by_json(_node.json)


# 分队长叫什么（分队里的英雄条目优先，读不到再问全局英雄数据）
# 注意：玩家队伍的英雄条目（CreateCharacterConstants.INIT_TEAM_JSON.team）只有
# uid / htype / is_leader / is_player，没有 name / title，SoldierUtils.get_nickname() 会取到空串，
# 所以空串时必须回退到英雄表（按 uid 查全局英雄数据里的名字），否则地图消息会变成「 的分队出发押运了」。
static func get_leader_name(_hero_uid: String, _node = null) -> String:
    if is_node_alive(_node) and (_node is MWTeam):
        for _simple_json in _node.json.get("team", []):
            if _simple_json is Dictionary and str(_simple_json.get("uid", "")) == _hero_uid:
                var _nickname: String = SoldierUtils.get_nickname(_simple_json)
                if _nickname != "":
                    return _nickname
                break
    return SoldierUtils.get_nickname_by_hero_uid(_hero_uid)


# 分队长本人的 json（战败归队后英雄回到主队，标记也还在主队那份上）
static func get_hero_json(_hero_uid: String) -> Dictionary:
    for _simple_json in WSData.get_player_team_simple_json_list():
        if _simple_json is Dictionary and str(_simple_json.get("uid", "")) == _hero_uid:
            return _simple_json
    return {}


# ------------------------------------------------------------------ 清剿模块（第 4 步，没合进来就当没开放）

static func get_raid_script() -> Script:
    if _raid_script_loaded:
        return _raid_script
    _raid_script_loaded = true
    _raid_script = null
    if ResourceLoader.exists(EconomyDispatchConstants.RAID_UTILS_PATH):
        var _script = load(EconomyDispatchConstants.RAID_UTILS_PATH)
        if _script is Script:
            _raid_script = _script
    return _raid_script


static func is_raid_open() -> bool:
    var _script: Script = get_raid_script()
    if _script == null:
        return false
    if not has_static_method(_script, "is_available"):
        return false
    return bool(_script.call("is_available"))


# 静态方法不在实例方法表里，has_method() 查不到，所以两边都看一遍
static func has_static_method(_script: Script, _method_name: String) -> bool:
    if _script == null:
        return false
    if _script.has_method(_method_name):
        return true
    for _info in _script.get_script_method_list():
        if _info is Dictionary and str(_info.get("name", "")) == _method_name:
            return true
    return false


# 调第 4 步清剿模块的静态函数；模块不在就返回 {}
static func _call_raid(_method_name: String, _arg_list: Array) -> Dictionary:
    var _script: Script = get_raid_script()
    if _script == null or not has_static_method(_script, _method_name):
        return {}
    var _result = _script.callv(_method_name, _arg_list)
    if _result is Dictionary:
        return _result
    return {}


# 撤掉这趟清剿的匪队（模块不在就什么都不做）
static func _remove_gang(_dispatch: Dictionary) -> void:
    var _gang_team_uid: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, ""))
    if _gang_team_uid == "":
        return
    _call_raid("remove_gang", [_gang_team_uid])
    _dispatch[EconomyDispatchConstants.FIELD_GANG_TEAM_UID] = ""


# 找这一趟刷出来的那伙匪队；不在（被打掉 / 被别的队伍灭了 / 读档丢了）返回 null
static func _find_gang(_gang_team_uid: String) -> MWTeam:
    if _gang_team_uid == "":
        return null
    var _script: Script = get_raid_script()
    if _script == null or not has_static_method(_script, "find_gang"):
        return null
    var _node = _script.callv("find_gang", [_gang_team_uid])
    if _node is MWTeam and is_node_alive(_node):
        return _node
    return null
# 清剿派出前比一次战力：和原版巡逻一致，自己战力 > 对方 × 1.2 才打
# （gd/game/soldier/MWTeamVillager.gd:462: _my_power > _enemy_power * 1.2）。
# 打得过返回空串；打不过返回那句说明（带两个战力数字）。
static func _get_clear_too_weak_text(_node, _gang_team_uid: String) -> String:
    if not is_node_alive(_node) or not (_node is MWTeam):
        return ""
    var _gang_node = _find_gang(_gang_team_uid)
    if not is_node_alive(_gang_node) or not (_gang_node is MWTeam):
        return ""
    var _my_power: int = _node.get_combat_power()
    var _gang_power: int = _gang_node.get_combat_power()
    if float(_my_power) > float(_gang_power) * EconomyDispatchConstants.CLEAR_POWER_RATIO:
        return ""
    return StringUtils.replace(
        EconomyDispatchTextConstants.TEXT_CLEAR_TOO_WEAK, [_my_power, _gang_power]
    )


# ------------------------------------------------------------------ 被拒的说明（对话里给玩家看）

# 上一次派出被拒的说明。对话里点完列表项 → 派不出去时，回话那一屏把它显示出来
# （刷出匪队后发现打不过就属于这种）。按分队长 uid 记，别的分队读不到。
static var _fail_text: String = ""
static var _fail_hero_uid: String = ""


static func get_fail_text(_hero_uid: String) -> String:
    if _hero_uid == "" or _hero_uid != _fail_hero_uid:
        return ""
    return _fail_text


static func has_fail_text(_hero_uid: String) -> bool:
    return get_fail_text(_hero_uid) != ""


static func _set_fail_text(_hero_uid: String, _text: String) -> void:
    _fail_hero_uid = _hero_uid
    _fail_text = _text


static func _clear_fail_text() -> void:
    _fail_hero_uid = ""
    _fail_text = ""
# ------------------------------------------------------------------ 能不能派

static func hero_has_dispatch(hero_uid: String) -> bool:
    return not hero_uid.is_empty() and str(get_active_dispatch().get(EconomyDispatchConstants.FIELD_HERO_UID, "")) == hero_uid


# 空字符串表示可派，否则提供第一条阻止派遣的原因。
static func get_block_reason(_hero_uid: String, _kind: String) -> String:
    if not EconomyDispatchConstants.KIND_LIST.has(_kind):
        return ""

    if EconomySelfCaravanUtils.is_leading_live(_hero_uid):
        return "请先交接自建商队。"
    if not get_active_dispatch().is_empty():
        return EconomyDispatchTextConstants.BLOCK_BUSY

    var _node = get_hero_team_node(_hero_uid)
    if not is_node_alive(_node):
        return ""
    if is_team_in_battle(_node):
        return EconomyDispatchTextConstants.BLOCK_IN_BATTLE
    if _node.json.get("field_order", {}).get("action") == "escort":
        return "请先在分队名单中结束随车护送。"
    if has_temp_soldier(_node):
        return EconomyDispatchTextConstants.BLOCK_TEMP_SOLDIER
    if count_soldiers(_node) < EconomyDispatchConstants.MIN_SOLDIERS:
        return EconomyDispatchTextConstants.BLOCK_TOO_FEW

    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            if EconomyOrderUtils.get_license_tier() < EconomyDispatchConstants.ESCORT_LICENSE_TIER:
                return EconomyDispatchTextConstants.BLOCK_NO_LICENSE
            if get_escort_options(_hero_uid).is_empty():
                return EconomyDispatchTextConstants.BLOCK_NO_CITY
        EconomyDispatchConstants.KIND_GUARD:
            if get_guard_options(_hero_uid).is_empty():
                return EconomyDispatchTextConstants.BLOCK_NO_SHOP
        EconomyDispatchConstants.KIND_CLEAR:
            if not is_raid_open():
                return EconomyDispatchTextConstants.BLOCK_RAID_CLOSED
    return ""


# 三处「有没有可选项」的快速判断（对话薄封装也直接用它们）
static func has_escort_option(_hero_uid: String) -> bool:
    return not get_escort_options(_hero_uid).is_empty()


static func has_shop_city() -> bool:
    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.CITY
    ):
        if EconomyShopUtils.has_shop(_location_code):
            return true
    return false


# ------------------------------------------------------------------ 三个活的选项

static func get_escort_options(_hero_uid: String) -> Array:
    var _node = get_hero_team_node(_hero_uid)
    if not is_node_alive(_node):
        return []
    var _position: Vector2 = _node.global_position
    var _candidate_list: Array = []
    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.CITY
    ):
        var _point: Vector2 = GlobalLocationData.get_location_point(_location_code)
        if _point == Vector2.ZERO:
            continue
        var _distance: float = _position.distance_to(_point)
        # 离分队 450 像素以内的城不算：走过去当天就到，押运没意义（定稿 2.2）
        if _distance <= EconomyDispatchConstants.ARRIVE_RADIUS:
            continue
        var _travel_days: int = EconomyTrackUtils.estimate_travel_days(_position, _point)
        _candidate_list.append({
            "location_code": _location_code,
            "name": LocationUtils.get_location_name_by_location_code(_location_code),
            "distance": _distance,
            "travel_days": _travel_days,
            "reward": get_escort_reward(_travel_days),
        })
    _candidate_list.sort_custom(_compare_by_distance)
    var _result: Array = []
    for _index in range(mini(_candidate_list.size(), EconomyDispatchConstants.OPTION_MAX)):
        var _option: Dictionary = _candidate_list[_index]
        _option["text"] = StringUtils.replace(
            EconomyDispatchTextConstants.LIST_ESCORT, [_option["name"], _option["reward"]]
        )
        _result.append(_option)
    return _result


static func get_guard_options(_hero_uid: String) -> Array:
    var _node = get_hero_team_node(_hero_uid)
    if not is_node_alive(_node):
        return []
    var _position: Vector2 = _node.global_position
    var _candidate_list: Array = []
    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.CITY
    ):
        if not EconomyShopUtils.has_shop(_location_code):
            continue
        var _point: Vector2 = GlobalLocationData.get_location_point(_location_code)
        if _point == Vector2.ZERO:
            continue
        _candidate_list.append({
            "location_code": _location_code,
            "name": LocationUtils.get_location_name_by_location_code(_location_code),
            "distance": _position.distance_to(_point),
        })
    _candidate_list.sort_custom(_compare_by_distance)
    var _result: Array = []
    for _index in range(mini(_candidate_list.size(), EconomyDispatchConstants.OPTION_MAX)):
        var _option: Dictionary = _candidate_list[_index]
        _option["reward_per_day"] = EconomyDispatchConstants.GUARD_REWARD_PER_DAY
        # 列表里写的是守满期限的总数（400），不是每天多少；不写死数字，从常量算
        _option["reward"] = EconomyDispatchConstants.GUARD_REWARD_PER_DAY \
                * EconomyDispatchConstants.GUARD_TERM_DAYS
        _option["text"] = StringUtils.replace(
            EconomyDispatchTextConstants.LIST_GUARD,
            [_option["name"], _option["reward"]]
        )
        _result.append(_option)
    return _result


static func get_clear_options(_hero_uid: String) -> Array:
    # 清剿模块没合进来就没有可选的村（入口会显示「清剿还没开放」）
    if not is_raid_open():
        return []
    var _node = get_hero_team_node(_hero_uid)
    if not is_node_alive(_node):
        return []
    var _position: Vector2 = _node.global_position
    var _candidate_list: Array = []
    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.VILLAGE
    ):
        var _point: Vector2 = GlobalLocationData.get_location_point(_location_code)
        if _point == Vector2.ZERO:
            continue
        _candidate_list.append({
            "location_code": _location_code,
            "name": LocationUtils.get_location_name_by_location_code(_location_code),
            "distance": _position.distance_to(_point),
        })
    _candidate_list.sort_custom(_compare_by_distance)
    var _result: Array = []
    for _index in range(mini(_candidate_list.size(), EconomyDispatchConstants.OPTION_MAX)):
        var _option: Dictionary = _candidate_list[_index]
        _option["gang_count"] = EconomyDispatchConstants.GANG_COUNT
        _option["text"] = StringUtils.replace(
            EconomyDispatchTextConstants.LIST_CLEAR,
            [_option["name"], EconomyDispatchConstants.GANG_COUNT]
        )
        _result.append(_option)
    return _result


static func get_options_by_kind(_hero_uid: String, _kind: String) -> Array:
    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            return get_escort_options(_hero_uid)
        EconomyDispatchConstants.KIND_GUARD:
            return get_guard_options(_hero_uid)
        EconomyDispatchConstants.KIND_CLEAR:
            return get_clear_options(_hero_uid)
    return []


# 押运赏金 = 60 德里 × 路程天数，最少 60，最多 600（定稿 2.2 / 8）
static func get_escort_reward(_travel_days: int) -> int:
    return clampi(
        maxi(_travel_days, 1) * EconomyDispatchConstants.ESCORT_REWARD_PER_DAY,
        EconomyDispatchConstants.ESCORT_REWARD_MIN,
        EconomyDispatchConstants.ESCORT_REWARD_MAX
    )


static func _compare_by_distance(_a: Dictionary, _b: Dictionary) -> bool:
    return float(_a.get("distance", 0.0)) < float(_b.get("distance", 0.0))


# ------------------------------------------------------------------ 派出

# 派出差事。成功返回 {"ok": true, "reason": ""}，失败 reason 是那句说明（定稿 §3）。
static func start_dispatch(_hero_uid: String, _kind: String, _location_code: String) -> Dictionary:
    var _block: String = get_block_reason(_hero_uid, _kind)
    if _block != "":
        return {"ok": false, "reason": _block}
    if not EconomyDispatchConstants.KIND_LIST.has(_kind) or _location_code == "":
        return {"ok": false, "reason": ""}

    var _node = get_hero_team_node(_hero_uid)
    if not is_node_alive(_node):
        return {"ok": false, "reason": ""}
    if not _has_option(_hero_uid, _kind, _location_code):
        return {"ok": false, "reason": ""}

    var _target: Vector2 = GlobalLocationData.get_location_point(_location_code)
    if _target == Vector2.ZERO:
        return {"ok": false, "reason": ""}

    var _today: int = int(WSData.get_system_counter())
    _clear_fail_text()
    # 编号先只读不占：清剿可能比完战力就被拒，被拒的这一次不该动存档（编号也不该跳号）
    var _dispatch_id: int = _peek_next_id()
    var _travel_days: int = 0
    var _reward: int = 0
    var _due_day: int = _today
    var _patrol_radius: float = EconomyDispatchConstants.ARRIVE_RADIUS
    var _gang_team_uid: String = ""
    var _gang_spawned: int = 0

    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            _travel_days = EconomyTrackUtils.estimate_travel_days(_node.global_position, _target)
            _reward = get_escort_reward(_travel_days)
            # 期限照订单的 make_due_days（路程 × 2 + 8，12~30 天）
            _due_day = _today + EconomyOrderUtils.make_due_days(_travel_days)
        EconomyDispatchConstants.KIND_GUARD:
            _due_day = _today + EconomyDispatchConstants.GUARD_TERM_DAYS
        EconomyDispatchConstants.KIND_CLEAR:
            _due_day = _today + EconomyDispatchConstants.CLEAR_TERM_DAYS
            _reward = EconomyDispatchConstants.CLEAR_REWARD_PER_WIN
            _patrol_radius = EconomyDispatchConstants.RAID_PATROL_RADIUS
            # 匪队由第 4 步的模块刷；模块不在或刷不出来就当没开放
            var _spawn: Dictionary = _call_raid("spawn_gang", [str(_dispatch_id), _location_code])
            if not bool(_spawn.get("ok", false)):
                # 刷不出匪队就别让分队长照说「这就去清剿」：写一句说明，回话走失败分支
                _set_fail_text(_hero_uid, EconomyDispatchTextConstants.TEXT_CLEAR_NO_GANG)
                return {"ok": false, "reason": EconomyDispatchTextConstants.TEXT_CLEAR_NO_GANG}
            _gang_team_uid = str(_spawn.get("team_uid", ""))
            _gang_spawned = 1
            # 刷出匪队后先比一次战力：打不过就当场撤匪、不派出（定稿没写，第 4 步实测最弱分队
            # 白跑 20 天被打灭；门槛照原版巡逻自己战力 > 对方 × 1.2 才打）
            var _too_weak: String = _get_clear_too_weak_text(_node, _gang_team_uid)
            if _too_weak != "":
                _call_raid("remove_gang", [_gang_team_uid])
                _set_fail_text(_hero_uid, _too_weak)
                return {"ok": false, "reason": _too_weak}
            var _gang_position = _spawn.get("position", Vector2.ZERO)
            if _gang_position is Vector2 and _gang_position != Vector2.ZERO:
                _target = _gang_position

    # 到这里确定要派出去了，才占编号（刷匪队用的就是这个号）
    _dispatch_id = _take_next_id()

    # §4.1：整体替换 behavior_data，用原版巡逻真的走到目标点
    _node.json["behavior_data"] = {
        "patrol_origin_position": _target,
        "patrol_radius": _patrol_radius,
        "move_distance_interval": [30, 80],
        "no_attack_lords": true,
    }
    _node.json["ai_task"] = []
    # 清掉补兵流程的标记，否则补兵分支会先跑（照原版 start_replenish_patrol_appointed_team）
    if "mod_replenish_target" in _node:
        _node.mod_replenish_target = ""
        _node.mod_replenish_state = "none"
        _node.mod_replenish_paused = false
    _node.change_status_to_thinking()

    var _dispatch: Dictionary = {
        EconomyDispatchConstants.FIELD_ID: _dispatch_id,
        EconomyDispatchConstants.FIELD_KIND: _kind,
        EconomyDispatchConstants.FIELD_HERO_UID: _hero_uid,
        EconomyDispatchConstants.FIELD_TEAM_UID: str(_node.json.get("uid", "")),
        EconomyDispatchConstants.FIELD_LOCATION_CODE: _location_code,
        EconomyDispatchConstants.FIELD_GANG_TEAM_UID: _gang_team_uid,
        EconomyDispatchConstants.FIELD_START_DAY: _today,
        EconomyDispatchConstants.FIELD_DUE_DAY: _due_day,
        EconomyDispatchConstants.FIELD_TRAVEL_DAYS: _travel_days,
        EconomyDispatchConstants.FIELD_REWARD: _reward,
        EconomyDispatchConstants.FIELD_WINS_AT_START: get_wins(_node),
        EconomyDispatchConstants.FIELD_WINS_PAID: 0,
        # 出发时已经刷了 1 伙；别的差事不用这个字段
        EconomyDispatchConstants.FIELD_GANG_SPAWNED: _gang_spawned,
        EconomyDispatchConstants.FIELD_GUARD_DAYS: 0,
        EconomyDispatchConstants.FIELD_STATUS: EconomyDispatchConstants.STATUS_ACTIVE,
        EconomyDispatchConstants.FIELD_SETTLED_DAY: 0,
        EconomyDispatchConstants.FIELD_PAID: 0,
    }
    get_dispatch_list().append(_dispatch)
    _prune_history()
    EconomyTrackUtils.notify_changed()

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.DISPATCH_START,
        [get_leader_name(_hero_uid, _node), get_kind_name(_kind)]
    )
    return {"ok": true, "reason": ""}


static func _has_option(_hero_uid: String, _kind: String, _location_code: String) -> bool:
    for _option in get_options_by_kind(_hero_uid, _kind):
        if _option is Dictionary \
                and str(_option.get("location_code", "")) == _location_code:
            return true
    return false


# ------------------------------------------------------------------ 取消

# 取消差事。守店按已到店天数付清；押运、清剿不付。返回 {"ok", "paid"}。
static func cancel_dispatch(_hero_uid: String) -> Dictionary:
    _clear_fail_text()
    var _dispatch: Dictionary = get_active_dispatch()
    if _dispatch.is_empty() \
            or str(_dispatch.get(EconomyDispatchConstants.FIELD_HERO_UID, "")) != _hero_uid:
        return {"ok": false, "paid": 0}

    var _today: int = int(WSData.get_system_counter())
    var _paid: int = 0
    var _kind: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_KIND, ""))
    if _kind == EconomyDispatchConstants.KIND_GUARD:
        _paid = _pay(_dispatch, _get_guard_days(_dispatch)
                * EconomyDispatchConstants.GUARD_REWARD_PER_DAY)
    if _kind == EconomyDispatchConstants.KIND_CLEAR:
        _remove_gang(_dispatch)

    # 取消后分队留在原地照旧巡逻：巡逻中心挪到分队当前位置（定稿 2.1）
    _move_patrol_to_team(_dispatch)
    _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_CANCELLED, _today)
    return {"ok": true, "paid": _paid}


static func _move_patrol_to_team(_dispatch: Dictionary) -> void:
    var _node = WSData.get_team_node(
        str(_dispatch.get(EconomyDispatchConstants.FIELD_TEAM_UID, ""))
    )
    if not is_node_alive(_node) or not (_node is MWTeam):
        return
    _move_patrol_to(_node, _node.global_position, EconomyDispatchConstants.ARRIVE_RADIUS)


# 让分队去某点巡逻（写 behavior_data + 清 ai_task + 回到思考状态）
static func _move_patrol_to(_node, _position: Vector2, _radius: float) -> void:
    if not is_node_alive(_node) or not (_node is MWTeam):
        return
    _node.json["behavior_data"] = {
        "patrol_origin_position": _position,
        "patrol_radius": _radius,
        "move_distance_interval": [30, 80],
        "no_attack_lords": true,
    }
    _node.json["ai_task"] = []
    # 正在打仗就不打断（on_day_pass 已经先挡过一次，这里再防一层）
    if _node.get_status() != MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
        _node.change_status_to_thinking()

# ------------------------------------------------------------------ 文案

static func get_kind_name(_kind: String) -> String:
    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            return EconomyDispatchTextConstants.KIND_NAME_ESCORT
        EconomyDispatchConstants.KIND_GUARD:
            return EconomyDispatchTextConstants.KIND_NAME_GUARD
        EconomyDispatchConstants.KIND_CLEAR:
            return EconomyDispatchTextConstants.KIND_NAME_CLEAR
    return ""


# 「差事」选项那一句：我正在押运，期限 12 天。没有差事返回空串
static func get_status_text(_hero_uid: String) -> String:
    var _dispatch: Dictionary = get_active_dispatch()
    if _dispatch.is_empty() \
            or str(_dispatch.get(EconomyDispatchConstants.FIELD_HERO_UID, "")) != _hero_uid:
        return ""
    var _kind: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_KIND, ""))
    return StringUtils.replace(
        EconomyDispatchTextConstants.TEXT_BUSY,
        [get_kind_name(_kind), maxi(_get_days_left(_dispatch), 0)]
    )


# 追踪面板那一行：押运 → 阿尔塔利斯 · 期限 12 天。没有差事返回空串
static func get_track_row_text() -> String:
    var _dispatch: Dictionary = get_active_dispatch()
    if _dispatch.is_empty():
        return ""
    var _kind: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_KIND, ""))
    var _location_code: String = str(
        _dispatch.get(EconomyDispatchConstants.FIELD_LOCATION_CODE, "")
    )
    var _days_left: int = _get_days_left(_dispatch)
    var _days_text: String = EconomyTrackTextConstants.DAYS_LEFT
    if _days_left <= 0:
        _days_text = EconomyTrackTextConstants.DAYS_TODAY
    else:
        _days_text = StringUtils.replace(EconomyTrackTextConstants.DAYS_LEFT, [_days_left])
    return StringUtils.replace(
        EconomyDispatchTextConstants.TRACK_ROW,
        [
            get_kind_name(_kind),
            LocationUtils.get_location_name_by_location_code(_location_code),
            _days_text,
        ]
    )


static func _get_days_left(_dispatch: Dictionary) -> int:
    return int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0)) \
            - int(WSData.get_system_counter())


# ------------------------------------------------------------------ 每日钩子

# 每天在每日结算链的最后调用一次（发饷之后，和 EconomyHireUtils.on_day_pass 同一位置）。
# 定稿 §4.3：没有差事直接返回；分队不在就结束；打仗当天不碰；其余按种类结算。
static func on_day_pass() -> void:
    var _dispatch: Dictionary = get_active_dispatch()
    if _dispatch.is_empty():
        return

    var _today: int = int(WSData.get_system_counter())
    var _node = WSData.get_team_node(
        str(_dispatch.get(EconomyDispatchConstants.FIELD_TEAM_UID, ""))
    )
    if not is_node_alive(_node):
        _end_without_team(_dispatch, _today)
        return
    if is_team_in_battle(_node):
        return

    match str(_dispatch.get(EconomyDispatchConstants.FIELD_KIND, "")):
        EconomyDispatchConstants.KIND_ESCORT:
            _on_day_pass_escort(_dispatch, _node, _today)
        EconomyDispatchConstants.KIND_GUARD:
            _on_day_pass_guard(_dispatch, _node, _today)
        EconomyDispatchConstants.KIND_CLEAR:
            _on_day_pass_clear(_dispatch, _node, _today)


# 押运：到城那天付赏金、结束；到期没到就作废
static func _on_day_pass_escort(_dispatch: Dictionary, _node, _today: int) -> void:
    var _location_code: String = str(
        _dispatch.get(EconomyDispatchConstants.FIELD_LOCATION_CODE, "")
    )
    if _has_arrived(_node, _location_code):
        var _paid: int = _pay(
            _dispatch, int(_dispatch.get(EconomyDispatchConstants.FIELD_REWARD, 0))
        )
        _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_DONE, _today)
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_ESCORT_DONE,
            [LocationUtils.get_location_name_by_location_code(_location_code), _paid]
        )
        return
    if _today >= int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0)):
        # 到期作废：差事结束后分队留在原地照旧巡逻（定稿 2.1），巡逻中心挪到分队当前位置
        _move_patrol_to_team(_dispatch)
        _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_FAILED, _today)
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_ESCORT_FAIL,
            [LocationUtils.get_location_name_by_location_code(_location_code)]
        )


# 守店：没到期且在城内就记 1 天；到期按天数一次付清
static func _on_day_pass_guard(_dispatch: Dictionary, _node, _today: int) -> void:
    var _location_code: String = str(
        _dispatch.get(EconomyDispatchConstants.FIELD_LOCATION_CODE, "")
    )
    var _guard_days: int = _get_guard_days(_dispatch)
    if _has_arrived(_node, _location_code) \
            and _guard_days < EconomyDispatchConstants.GUARD_TERM_DAYS:
        _dispatch[EconomyDispatchConstants.FIELD_GUARD_DAYS] = _guard_days + 1
        _guard_days += 1
        EconomyTrackUtils.notify_changed()

    if _today < int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0)):
        return

    var _paid: int = _pay(
        _dispatch, _guard_days * EconomyDispatchConstants.GUARD_REWARD_PER_DAY
    )
    if _guard_days > 0:
        _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_DONE, _today)
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_GUARD_DONE, [_guard_days, _paid]
        )
    else:
        _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_FAILED, _today)
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_GUARD_FAIL,
            [LocationUtils.get_location_name_by_location_code(_location_code)]
        )


# 清剿（口径修正）：只认「打掉这一趟刷出来的那伙匪队」那一场。
#   匪队还在 → 当天别的仗一律不算（分队巡逻时顺路打掉的别的强盗不付钱）
#   匪队不在了 → 这一伙被灭了：算它 1 场、付 150
#     满 3 场 → 结束
#     期限到 → 结束（不补钱）
#     否则 → 同一个差事里再刷下一伙（最多 3 伙），胜场基线在新匪队出现时重置
#     刷不出来 → 「到此为止」结束，不补钱
static func _on_day_pass_clear(_dispatch: Dictionary, _node, _today: int) -> void:
    var _wins_paid: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_WINS_PAID, 0))
    var _due_day: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_DUE_DAY, 0))
    var _gang_team_uid: String = str(
        _dispatch.get(EconomyDispatchConstants.FIELD_GANG_TEAM_UID, "")
    )

    # 匪队还在：这趟还没把它打掉，不付钱；只看到期没到
    if _find_gang(_gang_team_uid) != null:
        if _today >= _due_day:
            _remove_gang(_dispatch)
            _finish_clear_by_term(_dispatch, _today, _wins_paid)
        return

    # 匪队不在了：这一伙被打掉了。只认它自己那一场（被灭就是 1 场），
    # 之后分队顺路打赢的别的仗一律不算——这就是本次修正要堵的漏洞。
    # 没有匪队 uid（老存档 / 模块没合进来）就不知道打的是谁，同样不算。
    var _kill_wins: int = 0
    if _gang_team_uid != "":
        var _wins_now: int = get_wins(_node)
        var _wins_base: int = int(
            _dispatch.get(EconomyDispatchConstants.FIELD_WINS_AT_START, 0)
        )
        _kill_wins = mini(maxi(_wins_now - _wins_base, 0), 1)

    var _payable: int = mini(_kill_wins, EconomyDispatchConstants.CLEAR_MAX_WINS - _wins_paid)
    if _payable > 0:
        var _paid: int = _pay(
            _dispatch, _payable * EconomyDispatchConstants.CLEAR_REWARD_PER_WIN
        )
        _wins_paid += _payable
        _dispatch[EconomyDispatchConstants.FIELD_WINS_PAID] = _wins_paid
        EconomyTrackUtils.notify_changed()
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_CLEAR_WIN, [_paid]
        )

    # 满 3 场 → 结束
    if _wins_paid >= EconomyDispatchConstants.CLEAR_MAX_WINS:
        _remove_gang(_dispatch)
        _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_DONE, _today)
        return

    # 期限到 → 结束（不补钱）
    if _today >= _due_day:
        _remove_gang(_dispatch)
        _finish_clear_by_term(_dispatch, _today, _wins_paid)
        return

    # 还没满 3 场、期限也没到：同一个差事里再刷下一伙
    if not _spawn_next_gang(_dispatch, _node):
        # 刷不出来（取不到点 / 没有野外区域 / 已经刷满 3 伙）→ 到此为止，不补钱
        _remove_gang(_dispatch)
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_ENDED,
            [get_leader_name(
                    str(_dispatch.get(EconomyDispatchConstants.FIELD_HERO_UID, "")), _node
            )]
        )
        _finish_dispatch(
            _dispatch,
            EconomyDispatchConstants.STATUS_DONE if _wins_paid > 0 \
                    else EconomyDispatchConstants.STATUS_FAILED,
            _today
        )
        return
    EconomyTrackUtils.notify_changed()


# 同一差事里再刷一伙同样 6 人的弱匪，胜场基线重置到「现在」
static func _spawn_next_gang(_dispatch: Dictionary, _node) -> bool:
    var _spawned: int = int(_dispatch.get(EconomyDispatchConstants.FIELD_GANG_SPAWNED, 0))
    # 同一差事最多 3 伙
    if _spawned >= EconomyDispatchConstants.CLEAR_MAX_WINS:
        return false
    var _location_code: String = str(
        _dispatch.get(EconomyDispatchConstants.FIELD_LOCATION_CODE, "")
    )
    var _spawn: Dictionary = _call_raid(
        "spawn_gang", [str(_dispatch.get(EconomyDispatchConstants.FIELD_ID, 0)), _location_code]
    )
    if not bool(_spawn.get("ok", false)):
        return false
    var _gang_team_uid: String = str(_spawn.get("team_uid", ""))
    if _gang_team_uid == "":
        return false

    _dispatch[EconomyDispatchConstants.FIELD_GANG_TEAM_UID] = _gang_team_uid
    _dispatch[EconomyDispatchConstants.FIELD_GANG_SPAWNED] = _spawned + 1
    # 胜场基线在新匪队出现时重置：之前（含上一伙）的胜场都算过了
    _dispatch[EconomyDispatchConstants.FIELD_WINS_AT_START] = get_wins(_node)

    # 分队改去新匪队的落点巡逻（半径 150，照定稿 §2.4）
    var _position = _spawn.get("position", Vector2.ZERO)
    if _position is Vector2 and _position != Vector2.ZERO:
        _move_patrol_to(_node, _position, EconomyDispatchConstants.RAID_PATROL_RADIUS)
    return true


# 期限到：一场都没付 → 发「清剿期限到，没打赢」、状态 failed；付过就按 done 收尾
static func _finish_clear_by_term(_dispatch: Dictionary, _today: int, _wins_paid: int) -> void:
    if _wins_paid <= 0:
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_CLEAR_FAIL
        )
        _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_FAILED, _today)
    else:
        _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_DONE, _today)

# 分队节点不在：差事结束。守店把已到店天数付掉；押运、清剿不补付。
# 英雄 json 还带 is_appointed_leader 就是走丢（原版战败、归队、召回都会擦掉这个标记）。
static func _end_without_team(_dispatch: Dictionary, _today: int) -> void:
    var _kind: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_KIND, ""))
    if _kind == EconomyDispatchConstants.KIND_GUARD:
        var _guard_days: int = _get_guard_days(_dispatch)
        var _paid: int = _pay(
            _dispatch, _guard_days * EconomyDispatchConstants.GUARD_REWARD_PER_DAY
        )
        if _paid > 0:
            GlobalMessageInterface.add_message(
                MessageConstants.MESSAGE_ENUM.DISPATCH_GUARD_DONE, [_guard_days, _paid]
            )
    if _kind == EconomyDispatchConstants.KIND_CLEAR:
        _remove_gang(_dispatch)

    var _hero_uid: String = str(_dispatch.get(EconomyDispatchConstants.FIELD_HERO_UID, ""))
    var _leader_name: String = get_leader_name(_hero_uid)
    var _hero_json: Dictionary = get_hero_json(_hero_uid)
    if bool(_hero_json.get("is_appointed_leader", false)):
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_LOST, [_leader_name]
        )
    else:
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_ENDED, [_leader_name]
        )
    _finish_dispatch(_dispatch, EconomyDispatchConstants.STATUS_FAILED, _today)


# ------------------------------------------------------------------ 结算工具

# 付钱：先按本周期上限截断，再走 update_money + 账本「其他收入」。返回实付多少。
static func _pay(_dispatch: Dictionary, _amount: int) -> int:
    if _amount <= 0:
        return 0
    var _period: Dictionary = _get_period()
    var _paid_total: int = int(
        _period.get(EconomyDispatchConstants.PERIOD_FIELD_PAID_TOTAL, 0)
    )
    var _allow: int = maxi(EconomyDispatchConstants.PERIOD_CAP - _paid_total, 0)
    var _paid: int = mini(_amount, _allow)
    if _paid < _amount:
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.DISPATCH_CAP,
            [EconomyDispatchConstants.PERIOD_CAP]
        )
    if _paid <= 0:
        return 0

    _period[EconomyDispatchConstants.PERIOD_FIELD_PAID_TOTAL] = _paid_total + _paid
    WSData.update_money(_paid, true)
    EconomyUtils.record_income(_paid, EconomyConstants.CATEGORY_OTHER_INCOME)
    _dispatch[EconomyDispatchConstants.FIELD_PAID] = \
            int(_dispatch.get(EconomyDispatchConstants.FIELD_PAID, 0)) + _paid
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
    return _paid


static func _finish_dispatch(_dispatch: Dictionary, _status: String, _today: int) -> void:
    _dispatch[EconomyDispatchConstants.FIELD_STATUS] = _status
    _dispatch[EconomyDispatchConstants.FIELD_SETTLED_DAY] = _today
    _prune_history()
    EconomyTrackUtils.notify_changed()


static func _get_guard_days(_dispatch: Dictionary) -> int:
    return int(_dispatch.get(EconomyDispatchConstants.FIELD_GUARD_DAYS, 0))


# 分队在不在目标点 450 像素以内
static func _has_arrived(_node, _location_code: String) -> bool:
    if not is_node_alive(_node) or not (_node is MWTeam):
        return false
    var _target: Vector2 = GlobalLocationData.get_location_point(_location_code)
    if _target == Vector2.ZERO:
        return false
    return _node.global_position.distance_to(_target) <= EconomyDispatchConstants.ARRIVE_RADIUS
