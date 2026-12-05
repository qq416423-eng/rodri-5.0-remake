# CARD-B: 搬运自v60x
extends Node

const RULES = preload("res://gd/util/CardGameRules.gd")

const OUTCOME_WIN: String = "win"
const OUTCOME_PUSH: String = "push"
const OUTCOME_LOSE: String = "lose"


static func rank_power(_rank: int)-> int:
    if _rank == 1:
        return 14
    return _rank


static func rank_label(_rank: int)-> String:
    return RULES.rank_label(_rank)


static func outcome(_player_rank: int, _dealer_rank: int)-> String:
    var _player_power: int = rank_power(_player_rank)
    var _dealer_power: int = rank_power(_dealer_rank)
    if _player_power > _dealer_power:
        return OUTCOME_WIN
    if _player_power == _dealer_power:
        return OUTCOME_PUSH
    return OUTCOME_LOSE