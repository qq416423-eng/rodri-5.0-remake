# 经营支柱 M11: 领地基础产业与劳动力调度常量（v3 三段式演进：自己派工 → 委任管事 → 全权托管）
# 严守红线：不造平行人口/平行货币/平行仓库，所有素材 100% 走路径 1（原版素材复用）
class_name EconomyIndustryConstants

const DATA_KEY: String = "industry_m11"
const DATA_VERSION: int = 2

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

# ------------------------------------------------------------------ v3 阶段 1：现场风口 + 商队快售

const WINDFALL_NONE: String = ""
const WINDFALL_RICH_VEIN: String = "rich_vein"
const WINDFALL_ANCIENT_FOREST: String = "ancient_forest"
const WINDFALL_BUMPER_HARVEST: String = "bumper_harvest"
const WINDFALL_CARAVAN_RUSH: String = "caravan_rush"
const WINDFALL_ORDER: Array = [
    WINDFALL_RICH_VEIN,
    WINDFALL_ANCIENT_FOREST,
    WINDFALL_BUMPER_HARVEST,
    WINDFALL_CARAVAN_RUSH,
]

# 每 5-7 天轮换，持续 4-6 天
const WINDFALL_ROTATE_MIN_DAYS: int = 5
const WINDFALL_ROTATE_MAX_DAYS: int = 7
const WINDFALL_DURATION_MIN_DAYS: int = 4
const WINDFALL_DURATION_MAX_DAYS: int = 6

# 过路商队快售折扣（绝不挤占 M4 跑商利润）
const QUICK_SELL_BASE_RATIO: float = 0.80
const QUICK_SELL_CARAVAN_RUSH_RATIO: float = 0.95
const STEWARD_OVERFLOW_SELL_RATIO: float = 0.65
# 每多一座领地，自动销售增加 2 个百分点的跨地管理费，最多 14%。手动销售不收取。
const ADMIN_RATE_STEP: float = 0.02
const ADMIN_RATE_CAP: float = 0.14
# 3 队保留原产量，12 队逐步降到 65%，按已分配人手折算。
const LARGE_WORKFORCE_MULT: float = 0.65

const WINDFALL_CONFIG: Dictionary = {
    WINDFALL_RICH_VEIN: {
        "name": "富矿脉",
        "badge": "增产45%",
        "chain_id": CHAIN_MINE,
        "output_mult": 1.45,
        "quick_sell_ratio": QUICK_SELL_BASE_RATIO,
        "short_tip": "多派矿工能多挖铁。配上伐木队，还能提高采矿效率。",
    },
    WINDFALL_ANCIENT_FOREST: {
        "name": "百年老林",
        "badge": "增产45%",
        "chain_id": CHAIN_WOOD,
        "output_mult": 1.45,
        "quick_sell_ratio": QUICK_SELL_BASE_RATIO,
        "short_tip": "现在适合囤木材。派满 3 队伐木，还能得到稀有木材。",
    },
    WINDFALL_BUMPER_HARVEST: {
        "name": "丰年麦浪",
        "badge": "增产40%",
        "chain_id": CHAIN_FARM,
        "output_mult": 1.40,
        "quick_sell_ratio": QUICK_SELL_BASE_RATIO,
        "short_tip": "现在适合备粮。派满 2 队种田，还能收获苹果。",
    },
    WINDFALL_CARAVAN_RUSH: {
        "name": "商队急收",
        "badge": "快售 95%",
        "chain_id": "",
        "output_mult": 1.00,
        "quick_sell_ratio": QUICK_SELL_CARAVAN_RUSH_RATIO,
        "short_tip": "商队平时按原价的八成收货，今天能卖到九五折。",
    },
}

# ------------------------------------------------------------------ v3 阶段 2/3：委任管事 & 全权托管

const MODE_MANUAL: String = "manual"
const MODE_STEWARD: String = "steward"
const MODE_FULL_AUTO: String = "full_auto"
const MODE_ORDER: Array = [MODE_MANUAL, MODE_STEWARD, MODE_FULL_AUTO]

const STEWARD_DAILY_WAGE: int = 50
const FULL_AUTO_DAILY_WAGE: int = 100
const MODE_CONFIG: Dictionary = {
    MODE_MANUAL: {
        "name": "自己派工",
        "btn_label": "自己派工",
        "daily_wage": 0,
    },
    MODE_STEWARD: {
        "name": "委任管事",
        "btn_label": "委任管事",
        "daily_wage": STEWARD_DAILY_WAGE,
    },
    MODE_FULL_AUTO: {
        "name": "全权托管",
        "btn_label": "全权托管",
        "daily_wage": FULL_AUTO_DAILY_WAGE,
    },
}

# 阶段 2 管事解锁与成本
const STEWARD_MIN_ACTIVE_CHAINS: int = 2

# 管事 3 选 1 经营方针
const POLICY_STEADY: String = "steady"
const POLICY_STOCKPILE: String = "stockpile"
const POLICY_WINDFALL: String = "windfall"
const POLICY_ORDER: Array = [POLICY_STEADY, POLICY_STOCKPILE, POLICY_WINDFALL]

const POLICY_CONFIG: Dictionary = {
    POLICY_STEADY: {
        "name": "稳健守成",
        "btn_label": "均衡生产 · 平分人手",
        "short_desc": "均分人手 + 锁定常规强度，溢产自动清仓",
    },
    POLICY_STOCKPILE: {
        "name": "备战囤料",
        "btn_label": "备战囤料 · 不卖粮食",
        "short_desc": "优先满编矿/林，粮食留底不自动外售",
    },
    POLICY_WINDFALL: {
        "name": "逐利追风",
        "btn_label": "抓住时机 · 优先增产",
        "short_desc": "逢风口自动挪人手，不擅自开高强压民心",
    },
}

# 阶段 3 全权托管解锁、成本与民心护栏
const FULL_AUTO_UNLOCK_STEWARD_DAYS: int = 20
const FULL_AUTO_UNLOCK_MIN_FIEFS: int = 2
const FULL_AUTO_COMMISSION_RATE: float = 0.15
const FULL_AUTO_HAPPY_PUSH_THRESHOLD: float = 650.0
const FULL_AUTO_HAPPY_REST_THRESHOLD: float = 420.0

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
const PRESET_FOOD: String = "food"
const PRESET_BALANCED: String = "balanced"
const PRESET_MINE_FOCUS: String = "mine_focus"
const PRESET_REST_RECOVER: String = "rest_recover"

# 原版像素 UI 素材路径（路径 1：素材复用）
const UI_FRAME_DARK: String = "res://resource/baseUI/message_dark_frame.png"
const UI_FRAME_RED: String = "res://resource/baseUI/message_red_frame.png"
const UI_FRAME_GREEN: String = "res://resource/baseUI/message_green_frame.png"
const UI_FONT_THEME: String = "res://tres/fontTheme/font_2.tres"
const UI_BTN_ICON_INDUSTRY: String = "res://resource/icon/locationButtonIcon/warehouse_icon.png"
