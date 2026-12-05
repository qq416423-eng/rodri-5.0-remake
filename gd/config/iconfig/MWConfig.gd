# 正在坠机的修改

class_name MWConfig


const ONE_DAY_SECONDS = 30



const NPC_ATTACK_COMBAT_POWER_RATIO: = 2.4




const TROPHY_ROB_RATIO_FROM_BODY: = 0.08


const HERO_TROPHY_ROB_RATIO_FROM_BODY = 0.045


const AND_4_STAR_SOLDIER_ROB_RATIO_FROM_BODY = 0.03




const TROPHY_ROB_RATIO_FROM_ITEMS: = 0.15




const TROPHY_ROB_RATIO_FROM_MONEY: = 0.8


const TEAM_SKILL_LEVEL_COMPUTE_FACTOR: Array[float] = [1.0, 0.6, 0.4]

# MOD: 英雄分配系统配置
const MOD_APPOINTED_TEAM_SKILL_WEIGHTS: Array[float] = [1.0, 0.7, 0.6]  # 分队英雄技能加成权重
const MOD_APPOINTED_TEAM_MAX_HEROES: int = 3          # 每个分队最多英雄数(含队长)
const MOD_LOOTING_LEVEL_MONEY_BONUS: float = 0.03     # 掠夺等级每级+3%金钱
const MOD_LOOTING_LEVEL_UP_BATTLES: int = 5           # 每5场胜利掠夺等级+1

const MY_COMMODITY_ITEMS_PRICE_RATIO = 0.7

const CITY_SECTION_MAX_TRANSPARENCY: = 0.4

const CLOUD_SECTION_MAX_TRANSPARENCY: = 0.4


const WILD_AREA_GENERATE_PROB_FACTOR: = 6000.0

const WILD_AREA_GENERATE_NOP_FACTOR = 1.5

const SPEED_MORALE_PLUS_FACTOR: = 0.003

const SPEED_NIGHT_RATIO: = 0.75

const INVESTIGATION_NIGHT_RATIO: = 0.7



const WEATHER_CHANGE_CHECK_COUNTER_INTERVAL: = 120


const RAIN_PROP: = 0.04


const RAIN_DURATION_COUNTER_CONFIG: = [60 * 5, 60 * 15]

const SMALL_TO_BIG_RAIN_PROP: = 0.15

const BIG_TO_SMALL_PROP = 0.25


const TEAM_RECOVER_SPEED_RATIO_IDLE = 1.5

const TEAM_RECOVER_SPEED_RATIO_LOCATION_STAY = 2


const TERRAIN_TYPE_CONFIG = {
    MWorldConstants.TERRAIN_TYPE_ENUM.FLATLANDS: {
        "speed_mult": 1.0, 
        "investigation_range_mult": 1.0, 
    }, 
    MWorldConstants.TERRAIN_TYPE_ENUM.FOREST: {

        "speed_mult": 0.7, 

        "investigation_range_mult": 0.7, 
    }
}


const NPC_BATTLE_DEATH_TO_INJURED_RATIO = 0.4

# 村庄驻卫者在大地图NPC自动战斗中仅受 30% 伤害（70% 减伤，模拟障碍物防御加成）
const NPC_BATTLE_GARRISON_DAMAGE_MULT = 0.30
# 驻卫者单人单次伤害上限（防止攻击力过高时一击必杀）
const NPC_BATTLE_GARRISON_DAMAGE_PER_SOLDIER_MAX = 12
