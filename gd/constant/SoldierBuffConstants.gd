class_name SoldierBuffConstants

const BUFF_TYPE_ENUM = {

    PANIC = "PANIC", 

    PLUS_ATK = "PLUS_ATK", 

    ARMOR_OPEN = "ARMOR_OPEN", 

    MELEE_PERFECT_HIT = "MELEE_PERFECT_HIT"
}

static var BUFF_TYPE_CONFIG = {
    BUFF_TYPE_ENUM.PANIC: {
        "template": preload("res://tscn/game/bs/soldierBuff/PanicBuff.tres")
    }, 
    BUFF_TYPE_ENUM.PLUS_ATK: {
        "template": preload("res://tscn/game/bs/soldierBuff/PlusAtkBuff.tres")
    }, 
    BUFF_TYPE_ENUM.ARMOR_OPEN: {
        "template": preload("res://tscn/game/bs/soldierBuff/ArmorOpenBuff.tres")
    }, 
    BUFF_TYPE_ENUM.MELEE_PERFECT_HIT: {
        "template": preload("res://tscn/game/bs/soldierBuff/MeleePerfectHitBuff.tres")
    }, 
}
