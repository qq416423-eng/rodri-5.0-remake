# 经营支柱共享事件队列（M4 官道 / 后续 M12 领地 / M17 工程 / M19 危机统一复用）
#
# 设计目标：
#   - 任何经营玩法都可以往 WSData.economy_data["event_queue"] 塞一张抉择卡，
#     同一时刻只弹 1 张，其余按优先级排队，绝不连环弹窗砸脸。
#   - 支持「稍后处理」、去重历史（recent_ids）、超时自动过期（10 天）、
#     以及按 category 注册结算器（register_resolver）。
#   - 统一提供 is_world_idle_for_event()，严格检查所有可能遮挡的界面与对话锁，
#     避免在商店/对话/菜单/战斗/确认框/开店中突然弹窗。
class_name EconomyEventUtils
extends RefCounted

const FIELD_EVENT_QUEUE: String = "event_queue"
const KEY_ACTIVE: String = "active"
const KEY_QUEUE: String = "queue"
const KEY_DEFERRED: String = "deferred"
const KEY_RECENT_IDS: String = "recent_ids"
const KEY_RESOLVED_COUNT: String = "resolved_count"

const CATEGORY_ROAD: String = "road"
const CATEGORY_ECHO: String = "echo"
const CATEGORY_FIEF: String = "fief"
const CATEGORY_PROJECT: String = "project"
const CATEGORY_CRISIS: String = "crisis"

const DEFAULT_EXPIRE_DAYS: int = 10
const MAX_RECENT_IDS: int = 6
const MAX_QUEUE_SIZE: int = 5

const CATEGORY_LABELS: Dictionary = {
    CATEGORY_ROAD: "官道遭遇",
    CATEGORY_ECHO: "故人回响",
    CATEGORY_FIEF: "领地大事",
    CATEGORY_PROJECT: "工程动态",
    CATEGORY_CRISIS: "风波急报",
}

# 运行期按分类注册的结算回调：category -> Callable(event_dict, choice_index) -> Dictionary
static var _resolvers: Dictionary = {}


static func get_store() -> Dictionary:
    var _data: Dictionary = EconomyUtils.get_economy_data()
    if not (_data.get(FIELD_EVENT_QUEUE) is Dictionary):
        _data[FIELD_EVENT_QUEUE] = {
            KEY_ACTIVE: {},
            KEY_QUEUE: [],
            KEY_DEFERRED: false,
            KEY_RECENT_IDS: [],
            KEY_RESOLVED_COUNT: 0,
        }
    var _store: Dictionary = _data[FIELD_EVENT_QUEUE]
    if not (_store.get(KEY_ACTIVE) is Dictionary):
        _store[KEY_ACTIVE] = {}
    if not (_store.get(KEY_QUEUE) is Array):
        _store[KEY_QUEUE] = []
    if not (_store.get(KEY_RECENT_IDS) is Array):
        _store[KEY_RECENT_IDS] = []
    if not _store.has(KEY_DEFERRED):
        _store[KEY_DEFERRED] = false
    if not _store.has(KEY_RESOLVED_COUNT):
        _store[KEY_RESOLVED_COUNT] = 0
    return _store


static func get_category_label(_category: String) -> String:
    return str(CATEGORY_LABELS.get(_category, "江湖见闻"))


static func register_resolver(_category: String, _callback: Callable) -> void:
    if StringUtils.is_empty(_category) or not _callback.is_valid():
        return
    _resolvers[_category] = _callback


static func clear_resolvers() -> void:
    _resolvers.clear()


static func get_active_event() -> Dictionary:
    var _store = WSData.economy_data.get(FIELD_EVENT_QUEUE)
    if not (_store is Dictionary):
        return {}
    var _active = _store.get(KEY_ACTIVE)
    if _active is Dictionary and not _active.is_empty():
        return _active
    return {}


static func has_active_event() -> bool:
    return not get_active_event().is_empty()


static func is_deferred() -> bool:
    return has_active_event() and bool(get_store().get(KEY_DEFERRED, false))


static func set_event_deferred(_deferred: bool) -> void:
    get_store()[KEY_DEFERRED] = _deferred


static func get_recent_ids() -> Array:
    if not (WSData.economy_data.get(FIELD_EVENT_QUEUE) is Dictionary):
        return []
    return get_store().get(KEY_RECENT_IDS, [])


static func get_queue_size() -> int:
    if not (WSData.economy_data.get(FIELD_EVENT_QUEUE) is Dictionary):
        return 0
    return (get_store().get(KEY_QUEUE, []) as Array).size()


static func get_resolved_count() -> int:
    if not (WSData.economy_data.get(FIELD_EVENT_QUEUE) is Dictionary):
        return 0
    return int(get_store().get(KEY_RESOLVED_COUNT, 0))


static func _record_recent_id(_store: Dictionary, _event_id: String) -> void:
    if StringUtils.is_empty(_event_id):
        return
    var _recent: Array = _store[KEY_RECENT_IDS]
    _recent.erase(_event_id)
    _recent.append(_event_id)
    while _recent.size() > MAX_RECENT_IDS:
        _recent.pop_front()
    _store[KEY_RECENT_IDS] = _recent


# 入队一张事件卡。若当前无 active 直接置为 active；否则按 priority 降序排队（重复 id 不叠加）。
static func enqueue_event(_event: Dictionary, _front: bool = false) -> Dictionary:
    if _event.is_empty():
        return {}
    var _store: Dictionary = get_store()
    var _copy: Dictionary = _event.duplicate(true)
    var _today: int = int(WSData.get_system_counter())
    if not _copy.has("category") or StringUtils.is_empty(str(_copy.get("category", ""))):
        _copy["category"] = CATEGORY_ROAD
    if not _copy.has("day"):
        _copy["day"] = _today
    if not _copy.has("expire_day"):
        _copy["expire_day"] = int(_copy["day"]) + DEFAULT_EXPIRE_DAYS
    if not _copy.has("priority"):
        _copy["priority"] = 10

    var _ev_id: String = str(_copy.get("id", ""))
    var _active: Dictionary = _store[KEY_ACTIVE]
    if not _active.is_empty() and str(_active.get("id", "")) == _ev_id and not StringUtils.is_empty(_ev_id):
        return _active
    var _queue: Array = _store[KEY_QUEUE]
    for _queued in _queue:
        if _queued is Dictionary and str(_queued.get("id", "")) == _ev_id and not StringUtils.is_empty(_ev_id):
            return _queued

    if _active.is_empty():
        _store[KEY_ACTIVE] = _copy
        _store[KEY_DEFERRED] = false
        _record_recent_id(_store, _ev_id)
        return _copy

    if _queue.size() >= MAX_QUEUE_SIZE:
        _queue.pop_back()
    if _front:
        _queue.push_front(_copy)
    else:
        _queue.append(_copy)
        _queue.sort_custom(func(_a, _b) -> bool:
            var _pa: int = int(_a.get("priority", 10)) if (_a is Dictionary) else 0
            var _pb: int = int(_b.get("priority", 10)) if (_b is Dictionary) else 0
            return _pa > _pb
        )
    _store[KEY_QUEUE] = _queue
    return _copy


static func _promote_next(_store: Dictionary) -> void:
    var _queue: Array = _store[KEY_QUEUE]
    while not _queue.is_empty():
        var _next = _queue.pop_front()
        if _next is Dictionary and not _next.is_empty():
            _store[KEY_ACTIVE] = _next
            _store[KEY_DEFERRED] = false
            _record_recent_id(_store, str(_next.get("id", "")))
            _store[KEY_QUEUE] = _queue
            return
    _store[KEY_ACTIVE] = {}
    _store[KEY_DEFERRED] = false
    _store[KEY_QUEUE] = _queue


static func clear_active_event(_promote: bool = true) -> void:
    var _store: Dictionary = get_store()
    if _promote:
        _promote_next(_store)
    else:
        _store[KEY_ACTIVE] = {}
        _store[KEY_DEFERRED] = false


static func clear_all() -> void:
    var _store: Dictionary = get_store()
    _store[KEY_ACTIVE] = {}
    _store[KEY_QUEUE] = []
    _store[KEY_DEFERRED] = false


# 清理已过期的 active（包括稍后处理拖太久的）与 queue 条目，返回过期条数
static func expire_stale_events(_today: int = -1) -> int:
    if not (WSData.economy_data.get(FIELD_EVENT_QUEUE) is Dictionary):
        return 0
    var _day: int = _today if _today >= 0 else int(WSData.get_system_counter())
    var _store: Dictionary = get_store()
    var _expired: int = 0

    var _queue: Array = _store[KEY_QUEUE]
    var _kept: Array = []
    for _item in _queue:
        if not (_item is Dictionary):
            continue
        var _exp: int = int(_item.get("expire_day", -1))
        if _exp >= 0 and _day > _exp:
            _expired += 1
        else:
            _kept.append(_item)
    _store[KEY_QUEUE] = _kept

    var _active: Dictionary = _store[KEY_ACTIVE]
    if not _active.is_empty():
        var _aexp: int = int(_active.get("expire_day", -1))
        if _aexp >= 0 and _day > _aexp:
            _expired += 1
            _promote_next(_store)

    return _expired


# 结算当前 active 事件：优先走已注册 resolver，road/echo 兜底走 EconomyTrade2Utils
static func resolve_active_event(_choice_index: int) -> Dictionary:
    var _active: Dictionary = get_active_event()
    if _active.is_empty():
        return {"ok": false, "summary": "没有待处理的事件"}
    var _choices: Array = _active.get("choices", [])
    if _choice_index < 0 or _choice_index >= _choices.size():
        return {"ok": false, "summary": "该选项已失效。"}

    var _cat: String = str(_active.get("category", CATEGORY_ROAD))
    var _res: Dictionary = {}
    if _resolvers.has(_cat) and (_resolvers[_cat] as Callable).is_valid():
        _res = (_resolvers[_cat] as Callable).call(_active, _choice_index)
    elif _cat == CATEGORY_ROAD or _cat == CATEGORY_ECHO:
        _res = EconomyTrade2Utils._resolve_road_event_internal(_active, _choice_index)
    else:
        _res = {"ok": true, "id": str(_active.get("id", "")), "summary": "事件已处理完毕。", "money_delta": 0, "rep_delta": 0}

    if not bool(_res.get("ok", false)):
        return _res
    var _store: Dictionary = get_store()
    _store[KEY_RESOLVED_COUNT] = int(_store.get(KEY_RESOLVED_COUNT, 0)) + 1
    _promote_next(_store)
    return _res


# 返回阻止弹事件卡的原因（空串表示大地图空闲可弹）
static func get_idle_block_reason() -> String:
    if GlobalNode.get_is_in_battle():
        return "battle"
    if not StringUtils.is_empty(GlobalTempData.get_current_location_code()):
        return "in_location:" + GlobalTempData.get_current_location_code()

    if GlobalMessageInterface != null and is_instance_valid(GlobalMessageInterface):
        var _confirm = GlobalMessageInterface.get("confirm_box_node")
        if _confirm != null and is_instance_valid(_confirm) and _confirm is CanvasItem and _confirm.is_visible_in_tree():
            return "confirm_box"
        var _imp = GlobalMessageInterface.get("important_message_box_node")
        if _imp != null and is_instance_valid(_imp) and _imp is CanvasItem and _imp.is_visible_in_tree():
            return "important_message_box"

    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return ""
    if not _mworld.is_inside_tree():
        return "mworld_not_in_tree"

    if bool(_mworld.get("_mod_dialogue_active")):
        return "mod_dialogue_active"
    if bool(_mworld.get("_mod_blacksmith_dialogue_active")):
        return "mod_blacksmith_dialogue_active"

    var _blocking_props: Array = [
        "location_enter_interface_node",
        "goods_exchange_interface_node",
        "dialogue_interface_node",
        "team_manage_interface_node",
        "m_world_main_menu_node",
        "settings_interface_node",
        "items_interface_node",
        "recruit_interface_node",
        "special_build_interface_node",
        "mod_mine_interface_node",
        "mod_lumber_mill_interface_node",
        "warehouse_interface_node",
        "team_exchange_interface_node",
        "soldier_info_interface_node",
        "view_func_root_node",
        "mod_forge_interface_node",
    ]
    for _prop: String in _blocking_props:
        var _node = _mworld.get(_prop)
        if _node != null and is_instance_valid(_node) and _node is CanvasItem and _node.is_visible_in_tree():
            return _prop

    for _root_prop: String in ["player_rel_info_interface_root_node", "game_info_interface_root_node"]:
        var _root = _mworld.get(_root_prop)
        if _root != null and is_instance_valid(_root) and _root is CanvasItem and _root.is_visible_in_tree():
            for _child in _root.get_children():
                if _child is CanvasItem and _child.is_visible_in_tree() and not _child.is_queued_for_deletion():
                    return _root_prop + "/" + str(_child.name)

    return ""


# 严格检查大地图是否处于「空闲可弹事件卡」状态：
# 只要在据点内、任何全屏/二级界面打开、正在对话、或有确认框/重要提示框，一律返回 false。
static func is_world_idle_for_event() -> bool:
    return StringUtils.is_empty(get_idle_block_reason())
