class_name BattleSceneConfig


const SELECTING_SOLDIERS_BEHAVIOR_DISTANCE_SQUARE = 40 * 40

const ENEMY_ALL_TROOPS_CHARGE = true




const COMBAT_POWER_EXP_RATIO = 2.0


const SHOW_DAMAGE_LABEL_WEIGHT = 1

const HERO_MORALE_RATIO = 0.25

const KILL_PLUS_MORALE_RATIO = 0.4

const MORALE_DAMAGE_STANDARD_VALUE: float = 60.0

const MORALE_DEFAULT = 50

const MORALE_DAMAGE_RATIO = 0.004

const FLEE_MORALE_MIN = 20

const FLEE_MAX_SOLDIER_STAR = 4

const FLYER_BLOCKED_PROB = 0.05

const NIGHT_REMOTE_RANGE_RATIO = 0.8

const NIGHT_REMOTE_SHOT_ACCURACY_RATIO = 0.8

const MOBILE_SHOOT_SHOT_ACCURACY_RATIO = 0.8

const WEATHER_BUFF_CONFIG = {
    MWorldConstants.WEATHER_TYPE_ENUM.SMALL_RAIN: {

        "remote_range_ratio": 0.95, 

        "remote_atk_ratio": 0.95, 

        "remote_shot_accuracy_ratio": 0.9
    }, 
    MWorldConstants.WEATHER_TYPE_ENUM.BIG_RAIN: {

        "remote_range_ratio": 0.8, 

        "remote_atk_ratio": 0.8, 

        "remote_shot_accuracy_ratio": 0.75
    }
}


const NPC_BATTLE_START_WAIT_FRAME = 180

const DESERT_BUFF_HP_DRAIN_PER_TURN_PERCENT = 0.015

const DESERT_BUFF_INTERVAL = 60 * 5

const MULT_TURN_BATTLE_LESS_SIDE_RATIO = 0.3

const BATTLE_UNIT_LIMIT_MIN = 60

const BATTLE_UNIT_LIMIT_MAX = 600

const ACQUIRE_REPUTATION_MULT_RATIO = 1.2

const HERO_CAPTURE_PROB: = 0.3
