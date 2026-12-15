# 经营支柱 M3 前置: 追踪目标列表的逻辑
#
# 规则：
#   - 目标列表放在 WSData.economy_data["track_targets"]，随 get_save_data() / load_save_data() 存取
#   - 老存档没有这个键时读成空列表，不崩
#   - 天数只用 WSData.system_counter 计算，不新建 Timer
#   - 这里只管「目标」这份数据，不碰钱、不碰战斗、不接任何具体玩法
class_name EconomyTrackUtils


# 列表每变一次就加一，界面靠它判断要不要刷新（不参与存档）
static var _revision: int = 0


# 别的板块的东西变了（寄售、雇佣）时调一次，让追踪面板立刻刷新
static func notify_changed() -> void :
    _bump_revision()


static func get_revision() -> int :
    return _revision


static func _bump_revision() -> void :
    _revision += 1


# ------------------------------------------------------------------ 读写

# 目标列表（没有就建一个空列表）。返回的是存档里的那份，改它等于改存档数据
static func get_target_list() -> Array:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(EconomyTrackConstants.KEY_TARGETS) is Array):
        _data[EconomyTrackConstants.KEY_TARGETS] = []
    return _data[EconomyTrackConstants.KEY_TARGETS]


static func get_target(_id: String) -> Dictionary:
    for _target: Dictionary in get_target_list():
        if str(_target.get(EconomyTrackConstants.FIELD_ID, "")) == _id:
            return _target
    return {}


static func has_target(_id: String) -> bool:
    return not get_target(_id).is_empty()


# 加一条目标。缺的字段用默认值补齐，返回这条目标的 id
static func add_target(_target: Dictionary) -> String:
    var _list: Array = get_target_list()
    var _today: int = get_today()

    var _id: String = str(_target.get(EconomyTrackConstants.FIELD_ID, ""))
    if _id == "":
        _id = _make_id(_today, _list)

    var _status: String = str(_target.get(EconomyTrackConstants.FIELD_STATUS, EconomyTrackConstants.STATUS_ACTIVE))
    if not EconomyTrackConstants.STATUS_LIST.has(_status):
        _status = EconomyTrackConstants.STATUS_ACTIVE

    var _item: Dictionary = {
        EconomyTrackConstants.FIELD_ID: _id,
        EconomyTrackConstants.FIELD_TYPE: str(_target.get(EconomyTrackConstants.FIELD_TYPE, EconomyTrackConstants.TYPE_DEBUG)),
        EconomyTrackConstants.FIELD_TITLE: str(_target.get(EconomyTrackConstants.FIELD_TITLE, "")),
        EconomyTrackConstants.FIELD_LOCATION_CODE: str(_target.get(EconomyTrackConstants.FIELD_LOCATION_CODE, "")),
        EconomyTrackConstants.FIELD_TEAM_CODE: str(_target.get(EconomyTrackConstants.FIELD_TEAM_CODE, "")),
        EconomyTrackConstants.FIELD_DUE_DAY: _to_int(
            _target.get(EconomyTrackConstants.FIELD_DUE_DAY), EconomyTrackConstants.NO_DUE_DAY
        ),
        EconomyTrackConstants.FIELD_STATUS: _status,
        EconomyTrackConstants.FIELD_DETAIL: str(_target.get(EconomyTrackConstants.FIELD_DETAIL, "")),
        EconomyTrackConstants.FIELD_CREATED_DAY: _to_int(
            _target.get(EconomyTrackConstants.FIELD_CREATED_DAY), _today
        ),
    }
    _list.append(_item)
    _prune_history()
    _bump_revision()
    return _id


static func remove_target(_id: String) -> bool:
    var _list: Array = get_target_list()
    for _index in range(_list.size()):
        if str(_list[_index].get(EconomyTrackConstants.FIELD_ID, "")) == _id:
            _list.remove_at(_index)
            _bump_revision()
            return true
    return false


static func set_status(_id: String, _status: String) -> bool:
    if not EconomyTrackConstants.STATUS_LIST.has(_status):
        return false
    var _target: Dictionary = get_target(_id)
    if _target.is_empty():
        return false
    if str(_target.get(EconomyTrackConstants.FIELD_STATUS, "")) == _status:
        return true
    _target[EconomyTrackConstants.FIELD_STATUS] = _status
    _prune_history()
    _bump_revision()
    return true


# 改标题和详情（悬赏完成后把一行改成「回布告栏领赏」这类文案时用）
static func update_text(_id: String, _title: String, _detail: String = "") -> bool:
    var _target: Dictionary = get_target(_id)
    if _target.is_empty():
        return false
    _target[EconomyTrackConstants.FIELD_TITLE] = _title
    if _detail != "":
        _target[EconomyTrackConstants.FIELD_DETAIL] = _detail
    _bump_revision()
    return true


# 已完成和已过期的目标只留最近几条（避免存档越来越大）。进行中的不动
static func _prune_history() -> void :
    var _list: Array = get_target_list()
    var _history_count: int = 0
    for _target: Dictionary in _list:
        if str(_target.get(EconomyTrackConstants.FIELD_STATUS, "")) != EconomyTrackConstants.STATUS_ACTIVE:
            _history_count += 1
    while _history_count > EconomyConfig.TRACK_HISTORY_MAX:
        for _index in range(_list.size()):
            if str(_list[_index].get(EconomyTrackConstants.FIELD_STATUS, "")) != EconomyTrackConstants.STATUS_ACTIVE:
                _list.remove_at(_index)
                _history_count -= 1
                break


static func clear_all_targets() -> void :
    var _list: Array = get_target_list()
    if _list.is_empty():
        return
    _list.clear()
    _bump_revision()


# ------------------------------------------------------------------ 取给界面用的列表

# 进行中的目标：先按到期日排（不限期的排最后），到期日相同按创建顺序
static func get_active_targets() -> Array:
    var _result: Array = []
    for _target: Dictionary in get_target_list():
        if str(_target.get(EconomyTrackConstants.FIELD_STATUS, "")) == EconomyTrackConstants.STATUS_ACTIVE:
            _result.append(_target)
    _result.sort_custom(_compare_by_due_day)
    return _result


# 面板上最多显示几条
static func get_visible_targets() -> Array:
    var _active: Array = get_active_targets()
    if _active.size() > EconomyConfig.TRACK_MAX_SHOW:
        return _active.slice(0, EconomyConfig.TRACK_MAX_SHOW)
    return _active


static func _compare_by_due_day(_a: Dictionary, _b: Dictionary) -> bool:
    var _due_a: int = _to_int(_a.get(EconomyTrackConstants.FIELD_DUE_DAY), EconomyTrackConstants.NO_DUE_DAY)
    var _due_b: int = _to_int(_b.get(EconomyTrackConstants.FIELD_DUE_DAY), EconomyTrackConstants.NO_DUE_DAY)
    var _key_a: int = _due_a if _due_a >= 0 else 99999999
    var _key_b: int = _due_b if _due_b >= 0 else 99999999
    if _key_a != _key_b:
        return _key_a < _key_b
    return _to_int(_a.get(EconomyTrackConstants.FIELD_CREATED_DAY), 0) < _to_int(
        _b.get(EconomyTrackConstants.FIELD_CREATED_DAY), 0
    )


# ------------------------------------------------------------------ 天数

static func get_today() -> int :
    return int(WSData.get_system_counter())


# 还剩几天。不限期返回 NO_DUE_DAY；过期返回负数
static func get_days_left(_target: Dictionary) -> int:
    var _due: int = _to_int(_target.get(EconomyTrackConstants.FIELD_DUE_DAY), EconomyTrackConstants.NO_DUE_DAY)
    if _due < 0:
        return EconomyTrackConstants.NO_DUE_DAY
    return _due - get_today()


static func is_overdue(_target: Dictionary) -> bool:
    var _due: int = _to_int(_target.get(EconomyTrackConstants.FIELD_DUE_DAY), EconomyTrackConstants.NO_DUE_DAY)
    return _due >= 0 and _due < get_today()


# 每天调用一次：把过了期还在「进行中」的目标标成「已过期」。返回这次标了几条
static func on_day_pass() -> int:
    # 经营支柱 M4: 订单过期检查。放在扫目标过期之前：订单先把追踪目标标成过期，
    # 下面再扫一遍也不会多算
    var _urgent_before: Dictionary = EconomyOrderUtils.get_urgent_event()
    EconomyOrderUtils.on_day_pass()
    # 刚出了急单的话，再补一句「卡挂在哪座城」（急单卡挂在货源城，缺货城是另一座城）
    announce_urgent_board_location(_urgent_before)

    var _count: int = 0
    for _target: Dictionary in get_target_list():
        if str(_target.get(EconomyTrackConstants.FIELD_STATUS, "")) != EconomyTrackConstants.STATUS_ACTIVE:
            continue
        if is_overdue(_target):
            _target[EconomyTrackConstants.FIELD_STATUS] = EconomyTrackConstants.STATUS_EXPIRED
            _count += 1
    if _count > 0:
        _prune_history()
        _bump_revision()
    return _count


# 急单卡挂在货源城的布告栏上，缺货城在另一座城。出单那一句（EconomyOrderUtils 里发的）
# 只说得清「哪座城缺什么货」，所以这里再补一句「卡挂在哪座城」，
# 小孩才不会跑去缺货城找布告栏。_before 是这一天每日链跑之前的那一场急单（没有就传 {}）。
static func announce_urgent_board_location(_before: Dictionary) -> void :
    var _after: Dictionary = EconomyOrderUtils.get_urgent_event()
    if _after.is_empty():
        return
    var _start_day: int = int(_after.get(EconomyOrderConstants.URGENT_FIELD_START_DAY, -1))
    if _start_day == int(_before.get(EconomyOrderConstants.URGENT_FIELD_START_DAY, -1)):
        return
    GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ORDER_URGENT_BOARD, [
        LocationUtils.get_location_name_by_location_code(
            str(_after.get(EconomyOrderConstants.URGENT_FIELD_FROM_CODE, ""))
        ),
    ])


# ------------------------------------------------------------------ 文案

# 去哪：优先据点名，没有据点就用队伍名
static func get_place_text(_target: Dictionary) -> String:
    var _location_code: String = str(_target.get(EconomyTrackConstants.FIELD_LOCATION_CODE, ""))
    if _location_code != "":
        return LocationUtils.get_location_name_by_location_code(_location_code)
    var _team_code: String = str(_target.get(EconomyTrackConstants.FIELD_TEAM_CODE, ""))
    if _team_code != "":
        return NpcTeamConfig.get_npc_team_name_by_code(_team_code)
    return EconomyTrackTextConstants.PLACE_NO_TARGET


static func get_days_left_text(_target: Dictionary) -> String:
    var _days: int = get_days_left(_target)
    if _days == EconomyTrackConstants.NO_DUE_DAY:
        return EconomyTrackTextConstants.DAYS_NO_LIMIT
    if _days > 0:
        return EconomyTrackTextConstants.DAYS_LEFT.format([_days])
    if _days == 0:
        return EconomyTrackTextConstants.DAYS_TODAY
    return EconomyTrackTextConstants.DAYS_OVERDUE


static func get_status_text(_target: Dictionary) -> String:
    match str(_target.get(EconomyTrackConstants.FIELD_STATUS, "")):
        EconomyTrackConstants.STATUS_ACTIVE:
            return EconomyTrackTextConstants.STATUS_TEXT_ACTIVE
        EconomyTrackConstants.STATUS_DONE:
            return EconomyTrackTextConstants.STATUS_TEXT_DONE
        EconomyTrackConstants.STATUS_EXPIRED:
            return EconomyTrackTextConstants.STATUS_TEXT_EXPIRED
    return EconomyTrackTextConstants.STATUS_TEXT_UNKNOWN


# 面板上的一行：去哪、做什么、还剩几天
static func get_row_text(_target: Dictionary) -> String:
    return EconomyTrackTextConstants.ROW_FORMAT.format([
        get_place_text(_target),
        str(_target.get(EconomyTrackConstants.FIELD_TITLE, "")),
        get_days_left_text(_target),
    ])


static func get_detail_text(_target: Dictionary) -> String:
    var _due: int = _to_int(_target.get(EconomyTrackConstants.FIELD_DUE_DAY), EconomyTrackConstants.NO_DUE_DAY)
    var _due_text: String = EconomyTrackTextConstants.DETAIL_DUE_NO_LIMIT
    if _due >= 0:
        _due_text = EconomyTrackTextConstants.DETAIL_DUE_DAY.format([_due])
    return EconomyTrackTextConstants.DETAIL_FORMAT.format([
        str(_target.get(EconomyTrackConstants.FIELD_TITLE, "")),
        get_place_text(_target),
        _due_text,
        get_status_text(_target),
        str(_target.get(EconomyTrackConstants.FIELD_DETAIL, "")),
    ])


# ------------------------------------------------------------------ 路程估算

# 玩家队伍现在的移动速度（像素/秒）。队伍节点不在时用配置里的默认值
static func get_player_speed() -> float:
    var _node = WSData.get_player_team_node()
    if _node != null and is_instance_valid(_node) and _node.team_info != null:
        var _speed: float = float(_node.team_info.get_speed())
        if _speed > 0.0:
            return _speed
    return float(EconomyConfig.TRACK_DEFAULT_SPEED)


static func get_player_position() -> Vector2:
    var _node = WSData.get_player_team_node()
    if _node != null and is_instance_valid(_node):
        return _node.global_position
    return Vector2.ZERO


# 大概几天能到：直线距离 × 绕路系数 ÷ 速度 ÷ 每天的秒数，向上取整，至少 1 天。
# 只是估算（没走寻路），所以文案写「约 N 天」。
static func estimate_travel_days(_from: Vector2, _to: Vector2) -> int:
    var _distance: float = _from.distance_to(_to) * EconomyConfig.TRACK_PATH_FACTOR
    var _seconds: float = _distance / maxf(get_player_speed(), 1.0)
    return maxi(1, ceili(_seconds / float(MWConfig.ONE_DAY_SECONDS)))


static func get_eta_text(_from: Vector2, _to: Vector2) -> String:
    var _distance: float = _from.distance_to(_to)
    if _distance <= EconomyConfig.TRACK_NEAR_DISTANCE:
        return EconomyTrackTextConstants.MARKER_ETA_HERE
    return EconomyTrackTextConstants.MARKER_ETA_DAYS.format([estimate_travel_days(_from, _to)])


# ------------------------------------------------------------------ 调试入口

# 手动加一条假目标（不带任何玩法），用来检查面板和地图标记
static func add_debug_target() -> String:
    return add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_DEBUG,
        EconomyTrackConstants.FIELD_TITLE: EconomyTrackTextConstants.DEBUG_TITLE,
        EconomyTrackConstants.FIELD_LOCATION_CODE: _pick_debug_location_code(),
        EconomyTrackConstants.FIELD_DUE_DAY: get_today() + EconomyConfig.TRACK_DEBUG_DUE_DAYS,
        EconomyTrackConstants.FIELD_DETAIL: EconomyTrackTextConstants.DEBUG_DETAIL,
    })


# 挑一个真实据点给假目标用：先找有人的城，没有就随便拿第一个据点
static func _pick_debug_location_code() -> String:
    var _fallback: String = ""
    for _code: String in WSLocationData.city_data.keys():
        if _fallback == "":
            _fallback = _code
        if not _code.contains("City"):
            continue
        var _data: Dictionary = WSLocationData.city_data[_code]
        if int(_data.get("population_total", 0)) > 0:
            return _code
    return _fallback


# ------------------------------------------------------------------ 内部

static func _make_id(_today: int, _list: Array) -> String:
    var _serial: int = _list.size() + 1
    while true:
        var _id: String = "trk_%d_%d" % [_today, _serial]
        var _exists: bool = false
        for _target: Dictionary in _list:
            if str(_target.get(EconomyTrackConstants.FIELD_ID, "")) == _id:
                _exists = true
                break
        if not _exists:
            return _id
        _serial += 1
    return ""


static func _to_int(_value, _default: int) -> int:
    if _value is int:
        return _value
    if _value is float:
        return int(_value)
    if _value is String and _value.is_valid_int():
        return int(_value)
    return _default
