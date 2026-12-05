class_name EventUtils


static func get_enter_location_event_detail(_location_code: String) -> Dictionary:
    if not GlobalEventData.enter_location_event.has(_location_code):
        return {}

    var _event_code: String = GlobalEventData.enter_location_event.get(_location_code).keys()[0]
    var _event_data: Dictionary = EventData.get_event(_event_code)
    var _gd_node: EventBase = CommonUtils.load_gd(_event_data.event_path)
    return _gd_node.get_event_detail(_event_code)
