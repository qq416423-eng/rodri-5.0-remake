class_name TestTeamData

static var soldier_json_player_list = [
    {
        "soldier": {



































            "uid": "wild_soldier_0003", 


        }, 
        "count": 0
    }, 












]

static var soldier_hero_list = [
    {
        "uid": "lord_hero_0016", 
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO, 
    }, 








]

static var soldier_json_enemy_list = [
























    {
        "soldier": {

            "uid": "wild_soldier_0003", 































        }, 
        "count": 4
    }
]

static var soldier_hero_enemy_list = [












]

static func get_player_team_json(_add_hero: = true):
    var _result = []

    if _add_hero:
        _result.append_array(soldier_hero_list)

    for _json in soldier_json_player_list:
        for _index in range(_json.count):
            _result.append(_json.soldier.duplicate(true))

    TeamUtils.repair_simple_json(_result)

    return _result;

static func get_enemy_team_json(_add_hero: = true):
    var _result = []

    if _add_hero:
        _result.append_array(soldier_hero_enemy_list)

    for _json in soldier_json_enemy_list:
        for _index in range(_json.count):
            _result.append(_json.soldier.duplicate(true))

    TeamUtils.repair_simple_json(_result)

    return _result;
