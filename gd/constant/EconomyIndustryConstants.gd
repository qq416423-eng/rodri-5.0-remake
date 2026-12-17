# 经营支柱 M11: 领地基础产业与劳动力调度常量（农 / 林 / 矿三链）
# 严守红线：不造平行人口/平行货币/平行仓库，所有素材 100% 走路径 1（原版素材复用）
class_name EconomyIndustryConstants

const DATA_KEY: String = "industry_m11"
const DATA_VERSION: int = 1

# 三条基础产业链 ID
const CHAIN_FARM: String = "farm"
const CHAIN_WOOD: String = "wood"
const CHAIN_MINE: String = "mine"
const CHAIN_ORDER: Array = [CHAIN_FARM, CHAIN_WOOD, CHAIN_MINE]

# 劳动力池换算：每 120 适龄人口提供 1 支劳力队（下限 3 队，上限 12 队）
const POP_PER_LABOR_TEAM: int = 120
const MIN_LABOR_TEAMS: int = 3
const MAX_LABOR_TEAMS: int = 12

# 未建原版仓库时的露天堆场上限（件数），鼓励玩家建造原版 WAREHOUSE / WAREHOUSE_SMALL
const OPEN_YARD_CAPACITY: int = 12

# 劳动强度三档（轻量化取舍：产出 vs 幸福度 vs 维护费）
const INTENSITY_REST: String = "rest"
const INTENSITY_NORMAL: String = "normal"
const INTENSITY_PUSH: String = "push"
const INTENSITY_ORDER: Array = [INTENSITY_REST, INTENSITY_NORMAL, INTENSITY_PUSH]

const INTENSITY_CONFIG: Dictionary = {
    INTENSITY_REST: {
        "name": "休养",
        "short_desc": "×0.80 幸+1.2 免维护",
        "output_mult": 0.80,
        "happiness_delta": 1.2,
        "upkeep_per_team": 0,
    },
    INTENSITY_NORMAL: {
        "name": "常规",
        "short_desc": "×1.00 6德里/队",
        "output_mult": 1.00,
        "happiness_delta": 0.0,
        "upkeep_per_team": 6,
    },
    INTENSITY_PUSH: {
        "name": "赶工",
        "short_desc": "×1.35 幸-2.5 12/队",
        "output_mult": 1.35,
        "happiness_delta": -2.5,
        "upkeep_per_team": 12,
    },
}

# 自由休整队（未分配劳力）每队每日缓回幸福度（封顶 +1.5/日）
const IDLE_TEAM_HAPPINESS_BONUS: float = 0.4
const IDLE_TEAM_HAPPINESS_CAP: float = 1.5

# 三链协同与惩罚（无纯白给，必须靠合理配比换取）
const FOOD_SHORTAGE_MULT: float = 0.75        # 农耕不足以养活林/矿重体力队：林/矿 -25%
const FOOD_SHORTAGE_HAPPINESS: float = -1.5   # 口粮偏紧每日额外降幸福
const PIT_PROP_BONUS_MULT: float = 1.20       # 林木 >= ceil(矿冶/2) 且 林木>=1：矿冶 +20%
const PIT_PROP_SHORTAGE_MULT: float = 0.80    # 林木 = 0 且 矿冶 >= 2：缺坑木，矿冶 -20%
const UNPAID_UPKEEP_MULT: float = 0.60        # 现金不足以支付工具维护费：当日总产出 ×0.60

# 地形禀赋倍率（读取原版据点 specialty_grocery_positive，一城一策）
const AFFINITY_BONUS_MULT: float = 1.25

# 三条基础链配置（全部绑定原版真实商品 UID 与原版封面图标）
const CHAIN_CONFIG: Dictionary = {
    CHAIN_FARM: {
        "name": "农耕田庄",
        "role_hint": "供口粮 · 稳幸福 · 支撑林矿",
        "primary_uid": "food_0001",          # 黑面包
        "primary_name": "黑面包",
        "base_daily_per_team": 0.65,
        "byproduct_uid": "food_0005",        # 苹果（每累计满 4 件主产附带 1 件果品）
        "byproduct_name": "苹果",
        "byproduct_every": 4,
        "byproduct_min_teams": 2,
        "icon_path": "res://resource/bs/soldierPart/food/cover/food_0001.png",
        "affinity_uids": ["food_0001", "food_0002", "food_0005", "food_0006", "food_0008"],
        "affinity_label": "沃野良田",
    },
    CHAIN_WOOD: {
        "name": "林木伐场",
        "role_hint": "产木材 · 供矿井坑木协同",
        "primary_uid": "commodity_0013",     # 木材
        "primary_name": "木材",
        "base_daily_per_team": 0.55,
        "byproduct_uid": "commodity_0014",   # 稀有木材（高投入每 5 件主产附带 1 件）
        "byproduct_name": "稀有木材",
        "byproduct_every": 5,
        "byproduct_min_teams": 3,
        "icon_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0013.png",
        "affinity_uids": ["commodity_0013", "commodity_0014", "commodity_0004", "commodity_0006"],
        "affinity_label": "林木茂盛",
    },
    CHAIN_MINE: {
        "name": "矿冶坑道",
        "role_hint": "产铁矿 · 需农粮与坑木支撑",
        "primary_uid": "commodity_0001",     # 铁矿石
        "primary_name": "铁矿石",
        "base_daily_per_team": 0.45,
        "byproduct_uid": "commodity_0002",   # 铜矿石（高投入每 5 件主产附带 1 件）
        "byproduct_name": "铜矿石",
        "byproduct_every": 5,
        "byproduct_min_teams": 3,
        "icon_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0001.png",
        "affinity_uids": ["commodity_0001", "commodity_0002", "commodity_0003", "commodity_0008"],
        "affinity_label": "矿脉丰富",
    },
}

# 快捷预设方案 ID
const PRESET_BALANCED: String = "balanced"
const PRESET_MINE_FOCUS: String = "mine_focus"
const PRESET_REST_RECOVER: String = "rest_recover"

# 原版像素 UI 素材路径（路径 1：素材复用）
const UI_FRAME_DARK: String = "res://resource/baseUI/message_dark_frame.png"
const UI_FRAME_RED: String = "res://resource/baseUI/message_red_frame.png"
const UI_FONT_THEME: String = "res://tres/fontTheme/font_2.tres"
const UI_BTN_ICON_INDUSTRY: String = "res://resource/icon/locationButtonIcon/warehouse_icon.png"
