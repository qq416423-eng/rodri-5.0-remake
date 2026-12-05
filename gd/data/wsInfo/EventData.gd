class_name EventData

const EVENT_DATA = {
    "MW_SPECIAL_LOCATION_0001_ENTER": {

        "trigger_type": EventBase.TRIGGER_TYPE_ENUM.ENTER_LOCATION, 
        "event_path": "res://gd/game/event/EventMWSpecialLocation0001.gd", 

        "location_code": "MWSpecialLocation0001", 
    }
}

static func get_event(_event_code: String) -> Dictionary:
    var _event_data = EVENT_DATA.get(_event_code).duplicate(true)
    _event_data.event_code = _event_code
    return _event_data
