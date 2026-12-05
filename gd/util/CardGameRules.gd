# CARD-B: 搬运自v60x
extends Node

const RANK_LABEL: Array = [
    "", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K",
]

const SUIT_SPADE: int = 0
const SUIT_HEART: int = 1
const SUIT_DIAMOND: int = 2
const SUIT_CLUB: int = 3

const OUTCOME_PLAYER_BUST: String = "player_bust"
const OUTCOME_DEALER_BUST: String = "dealer_bust"
const OUTCOME_WIN: String = "win"
const OUTCOME_PUSH: String = "push"
const OUTCOME_LOSE: String = "lose"


static func build_deck()-> Array:
    var _deck: Array = []
    for _suit in range(4):
        for _rank in range(1, 14):
            _deck.append({"rank": _rank, "suit": _suit})
    return _deck


static func shuffle_deck(_deck: Array)-> Array:
    var _result: Array = _deck.duplicate()
    _result.shuffle()
    return _result


static func hand_value(_card_list: Array)-> int:
    var _total: int = 0
    var _ace_count: int = 0
    for _card in _card_list:
        var _rank: int = int(_card.get("rank", 0))
        if _rank == 1:
            _ace_count += 1
            _total += 1
        elif _rank >= 11:
            _total += 10
        else:
            _total += _rank

    while _ace_count > 0 and _total + 10 <= 21:
        _total += 10
        _ace_count -= 1

    return _total


static func is_bust(_card_list: Array)-> bool:
    return hand_value(_card_list) > 21


static func dealer_should_hit(_card_list: Array)-> bool:
    return hand_value(_card_list) < 17


static func rank_label(_rank: int)-> String:
    if _rank < 1 or _rank >= RANK_LABEL.size():
        return ""
    return RANK_LABEL[_rank]


static func is_red_suit(_suit: int)-> bool:
    return _suit == SUIT_HEART or _suit == SUIT_DIAMOND


static func outcome(_player_value: int, _dealer_value: int)-> String:
    if _player_value > 21:
        return OUTCOME_PLAYER_BUST
    if _dealer_value > 21:
        return OUTCOME_DEALER_BUST
    if _player_value > _dealer_value:
        return OUTCOME_WIN
    if _player_value == _dealer_value:
        return OUTCOME_PUSH
    return OUTCOME_LOSE