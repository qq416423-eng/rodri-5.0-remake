# CARD-B: 搬运自v60x
extends Node

const TYPE_SINGLE: int = 1
const TYPE_PAIR: int = 2
const TYPE_STRAIGHT: int = 3
const TYPE_FLUSH: int = 4
const TYPE_STRAIGHT_FLUSH: int = 5
const TYPE_TRIPS: int = 6

const OUTCOME_WIN: String = "win"
const OUTCOME_PUSH: String = "push"
const OUTCOME_LOSE: String = "lose"


static func type_name(_type: int)-> String:
    if _type == TYPE_TRIPS:
        return "豹子"
    if _type == TYPE_STRAIGHT_FLUSH:
        return "同花顺"
    if _type == TYPE_FLUSH:
        return "金花"
    if _type == TYPE_STRAIGHT:
        return "顺子"
    if _type == TYPE_PAIR:
        return "对子"
    return "单牌"


static func rank_power(_rank: int)-> int:
    if _rank == 1:
        return 14
    return _rank


static func evaluate(_cards: Array)-> Dictionary:
    if _cards.size() != 3:
        return {"type": TYPE_SINGLE, "name": "单牌", "values": []}

    var _powers: Array = []
    var _suits: Array = []
    for _card: Dictionary in _cards:
        _powers.append(rank_power(int(_card.get("rank", 0))))
        _suits.append(int(_card.get("suit", 0)))
    _powers.sort()
    _powers.reverse()

    var _is_flush: bool = _suits[0] == _suits[1] and _suits[1] == _suits[2]

    var _is_trips: bool = _powers[0] == _powers[1] and _powers[1] == _powers[2]
    var _pair_power: int = 0
    var _kicker_power: int = 0
    if not _is_trips:
        if _powers[0] == _powers[1]:
            _pair_power = _powers[0]
            _kicker_power = _powers[2]
        elif _powers[1] == _powers[2]:
            _pair_power = _powers[1]
            _kicker_power = _powers[0]

    var _straight_high: int = 0
    var _is_straight: bool = false
    if not _is_trips:
        var _asc: Array = _powers.duplicate()
        _asc.sort()
        if _asc[1] == _asc[0] + 1 and _asc[2] == _asc[1] + 1:
            _is_straight = true
            _straight_high = _asc[2]
        elif _asc[0] == 2 and _asc[1] == 3 and _asc[2] == 14:
            _is_straight = true
            _straight_high = 3

    if _is_trips:
        return {"type": TYPE_TRIPS, "name": "豹子", "values": [_powers[0]]}
    if _is_straight and _is_flush:
        return {
            "type": TYPE_STRAIGHT_FLUSH, "name": "同花顺",
            "values": [_straight_high],
        }
    if _is_flush:
        return {"type": TYPE_FLUSH, "name": "金花", "values": _powers}
    if _is_straight:
        return {"type": TYPE_STRAIGHT, "name": "顺子", "values": [_straight_high]}
    if _pair_power > 0:
        return {
            "type": TYPE_PAIR, "name": "对子",
            "values": [_pair_power, _kicker_power],
        }
    return {"type": TYPE_SINGLE, "name": "单牌", "values": _powers}


static func compare(_player_hand: Dictionary, _dealer_hand: Dictionary)-> String:
    var _player_type: int = int(_player_hand.get("type", 0))
    var _dealer_type: int = int(_dealer_hand.get("type", 0))
    if _player_type > _dealer_type:
        return OUTCOME_WIN
    if _player_type < _dealer_type:
        return OUTCOME_LOSE

    var _player_values: Array = _player_hand.get("values",[])
    var _dealer_values: Array = _dealer_hand.get("values",[])
    var _count: int = min(_player_values.size(), _dealer_values.size())
    for _index in range(_count):
        if int(_player_values[_index]) > int(_dealer_values[_index]):
            return OUTCOME_WIN
        if int(_player_values[_index]) < int(_dealer_values[_index]):
            return OUTCOME_LOSE
    return OUTCOME_PUSH