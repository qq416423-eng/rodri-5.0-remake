

class_name WSLinkData


static var link_data: = {}

enum LINK_TYPE_ENUM{

    LOCATION_GATE
}

static func clear():
    link_data = {}

static func add_location_link(
    _rid: RID, _location_code: String
) -> void :
    link_data[_rid] = {
        "location_code": _location_code, 
        "link_type": LINK_TYPE_ENUM.LOCATION_GATE
    }


static func check_is_location_gate(_rid: RID) -> bool:

    if link_data.has(_rid) and link_data.get(_rid).link_type == LINK_TYPE_ENUM.LOCATION_GATE:
        return true

    return false

static func get_location_code(_rid: RID) -> String:
    return link_data.get(_rid).location_code
