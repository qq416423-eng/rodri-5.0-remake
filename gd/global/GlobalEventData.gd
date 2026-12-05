extends Node




var enter_location_event = {}







var init_event_load_record = {}
# BUGFIX-无限匪穴: 搬回 v60x 的「事件完成记录」——原重制版漏搬此字段, 导致打赢据点事件后
# 只在 enter_location_event 里移除、没有持久化的「已完成」标记, 事件永远算「未完成」
# → 据点事件反复触发, 表现为打完一波盗贼还有一波, 无限循环
var completed_event_record = {}


const INIT_EVENT = [
    "MW_SPECIAL_LOCATION_0001_ENTER"
]

func init() -> void :
    for _event_code: String in INIT_EVENT:
        if init_event_load_record.has(_event_code):

            continue
        # BUGFIX-无限匪穴: 已完成的初始化事件不再重新注册(对齐 v60x)
        if completed_event_record.has(_event_code):
            continue

            continue

        var _event_data: Dictionary = EventData.get_event(_event_code)

        match _event_data.trigger_type:
            EventBase.TRIGGER_TYPE_ENUM.ENTER_LOCATION:
                _add_active_event(enter_location_event, _event_data.location_code, _event_code)


func reset() -> void :
    _clear()
    init()

func load_save_data(_data: Dictionary) -> void :
    # BUGFIX-无限匪穴: 对齐 v60x —— 保留运行时已完成的记录, 并安全取值(原 _data.init_event_load_record 裸取值,
    # 旧存档缺该键时拿到 null 会中断 init(), 事件系统直接坏掉)
    var _runtime_completed: Dictionary = completed_event_record.duplicate(true)
    _clear()

    if _data.is_empty():
        pass
    else:
        enter_location_event = _data.get("enter_location_event", {})
        init_event_load_record = _data.get("init_event_load_record", {})
        completed_event_record = _data.get("completed_event_record", {})
    for _event_code in _runtime_completed.keys():
        completed_event_record[_event_code] = true

    _sanitize_completed_events()
    init()

func get_save_data() -> Dictionary:
    return {
        "enter_location_event": enter_location_event, 
        "init_event_load_record": init_event_load_record, 
        "completed_event_record": completed_event_record, 
    }

func remove_active_event(_event_code: String) -> void :
    # BUGFIX-无限匪穴: 对齐 v60x —— 移除事件时同时写入持久化的完成记录, 这才是「打过了不再刷」的依据
    if StringUtils.is_empty(_event_code) or not EventData.EVENT_DATA.has(_event_code):
        return
    completed_event_record[_event_code] = true
    var _event_data: Dictionary = EventData.get_event(_event_code)
    match _event_data.trigger_type:
        EventBase.TRIGGER_TYPE_ENUM.ENTER_LOCATION:
            _remove_active_event(enter_location_event, _event_data.location_code, _event_code)

# BUGFIX-无限匪穴: 读档后按完成记录清理待触发表(对齐 v60x)
func _sanitize_completed_events() -> void :
    for _event_code: String in completed_event_record.keys():
        if StringUtils.is_empty(_event_code) or not EventData.EVENT_DATA.has(_event_code):
            continue
        var _event_data: Dictionary = EventData.get_event(_event_code)
        match _event_data.trigger_type:
            EventBase.TRIGGER_TYPE_ENUM.ENTER_LOCATION:
                _remove_active_event(enter_location_event, _event_data.location_code, _event_code)
func _remove_active_event(
    _active_event_data: Dictionary, _key: String, 
    _event_code: String
) -> void :
    if _active_event_data.has(_key):
        _active_event_data.get(_key).erase(_event_code)
        if ArrayUtils.is_empty(_active_event_data.get(_key)):
            _active_event_data.erase(_key)

func _clear() -> void :
    enter_location_event = {}
    init_event_load_record = {}
    completed_event_record = {}



func _add_active_event(
    _active_event_data: Dictionary, _key: String, 
    _event_code: String
) -> void :
    if _active_event_data.has(_key):
        pass
    else:
        _active_event_data[_key] = {}




    _active_event_data[_key][_event_code] = {}

    init_event_load_record[_event_code] = {
        "is_load": true
    }
