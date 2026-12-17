# 经营支柱 M4 行商 2.0 剩余：货物性格、商人信誉、车队升级、路上 8 小事件（静态配置与文案）
#
# 所有数据键都挂在 WSData.economy_data 下，老存档缺键时由 EconomyTrade2Utils 自动补默认值。
# 计时只用 WSData.system_counter，不新建 Timer，不新增自动加载。
class_name EconomyTrade2Constants
extends RefCounted


# ------------------------------------------------------------------ 存档键名

const FIELD_CARAVAN: String = "trade2_caravan"
const FIELD_CITY_REP: String = "trade2_city_rep"
const FIELD_ROAD_EVENT: String = "trade2_road_event"

const CARAVAN_KEY_LEVEL: String = "level"

const REP_KEY_SCORE: String = "score"
const REP_KEY_LAST_DAY: String = "last_day"
const REP_KEY_TOTAL_TRADES: String = "total_trades"

const EVENT_KEY_LAST_DAY: String = "last_day"
const EVENT_KEY_PENDING: String = "pending"
const EVENT_KEY_DEFERRED: String = "deferred"
const EVENT_KEY_TRIGGER_COUNT: String = "trigger_count"
const EVENT_KEY_RESOLVED_COUNT: String = "resolved_count"


# ------------------------------------------------------------------ 图标目录

const ICON_DIR: String = "res://resource/icon/economy/trade2/"
const ROAD_EVENT_BANNER_PATH: String = ICON_DIR + "road_event_banner.png"


# ------------------------------------------------------------------ 货物性格

const TRAIT_NORMAL: String = "normal"
const TRAIT_HEAVY: String = "heavy"
const TRAIT_LIGHT: String = "light"
const TRAIT_PERISHABLE: String = "perishable"
const TRAIT_CONTRABAND: String = "contraband"

const TRAIT_ORDER: Array = [
    TRAIT_HEAVY,
    TRAIT_LIGHT,
    TRAIT_PERISHABLE,
    TRAIT_CONTRABAND,
]

# 违禁/严查高利货（非原产国/路过关卡容易被盘查，但周旋成功后有高额收益）
const CONTRABAND_UID_LIST: Array = [
    "commodity_0027",  # 沙漠红宝石
    "commodity_0028",  # 沙漠之花香油
    "commodity_0030",  # 太阳琉璃
    "commodity_0032",  # 遗忘之水
]

const HEAVY_WEIGHT_MIN: int = 20
const LIGHT_WEIGHT_MAX: int = 8
const LIGHT_PRICE_MIN: int = 300

const TRAIT_META: Dictionary = {
    TRAIT_HEAVY: {
        "name": "重货",
        "short": "量沉利稳",
        "tip": "矿石、木材等大件重货，吃车队载重，遇断桥易多花绕路费",
        "icon": ICON_DIR + "trait_heavy.png",
    },
    TRAIT_LIGHT: {
        "name": "轻货",
        "short": "轻便高利",
        "tip": "工艺品、丝绸、香料等轻巧高价货，跑得快但更招强盗眼红",
        "icon": ICON_DIR + "trait_light.png",
    },
    TRAIT_PERISHABLE: {
        "name": "易腐",
        "short": "怕拖怕潮",
        "tip": "带保质期的面包、酒水、肉食等，路上遇雨受潮需及时护货",
        "icon": ICON_DIR + "trait_perishable.png",
    },
    TRAIT_CONTRABAND: {
        "name": "稀罕严查",
        "short": "查严利厚",
        "tip": "遗忘之水、红宝石、香油等稀罕高利货，过关易遇巡逻盘查",
        "icon": ICON_DIR + "trait_contraband.png",
    },
    TRAIT_NORMAL: {
        "name": "常货",
        "short": "平稳流通",
        "tip": "普通日常货物，稳妥好卖",
        "icon": "",
    },
}


# ------------------------------------------------------------------ 车队 5 级可视化升级

const CARAVAN_MAX_LEVEL: int = 4

const CARAVAN_TIERS: Array = [
    {
        "level": 0,
        "name": "背包行脚",
        "short_name": "背包",
        "extra_capacity": 0,
        "speed_reduction": 0.25,
        "escort_power": 0,
        "cost": 0,
        "icon": ICON_DIR + "caravan_lv0_pack.png",
        "desc": "起步装备：无额外载重，全靠人背肩扛",
    },
    {
        "level": 1,
        "name": "驮驴商伙",
        "short_name": "驮驴",
        "extra_capacity": 180,
        "speed_reduction": 0.20,
        "escort_power": 5,
        "cost": 1200,
        "icon": ICON_DIR + "caravan_lv1_donkey.png",
        "desc": "载重 +180，行军减重，大地图可见毛驴随行",
    },
    {
        "level": 2,
        "name": "木轮货车",
        "short_name": "货车",
        "extra_capacity": 420,
        "speed_reduction": 0.14,
        "escort_power": 15,
        "cost": 3200,
        "icon": ICON_DIR + "caravan_lv2_cart.png",
        "desc": "载重 +420，配防水油布（受潮事件免花钱）",
    },
    {
        "level": 3,
        "name": "双车商旅",
        "short_name": "双车",
        "extra_capacity": 760,
        "speed_reduction": 0.10,
        "escort_power": 30,
        "cost": 7000,
        "icon": ICON_DIR + "caravan_lv3_double_cart.png",
        "desc": "载重 +760，各城商誉增长 +30%，长途稳赚",
    },
    {
        "level": 4,
        "name": "护卫大车队",
        "short_name": "车队",
        "extra_capacity": 1200,
        "speed_reduction": 0.06,
        "escort_power": 65,
        "cost": 14000,
        "icon": ICON_DIR + "caravan_lv4_escort.png",
        "desc": "载重 +1200，强盗/盘查可亮护卫免付甚至反赚",
    },
]


# ------------------------------------------------------------------ 商人信誉三档（按城记录）

const REP_TIER_STRANGER: int = 0
const REP_TIER_REGULAR: int = 1
const REP_TIER_VIP: int = 2

const REP_MAX_SCORE: int = 100
const REP_DECAY_GRACE_DAYS: int = 40
const REP_DECAY_STEP_DAYS: int = 10

const REP_TIERS: Array = [
    {
        "tier": REP_TIER_STRANGER,
        "name": "陌生人",
        "min_score": 0,
        "rebate_ratio": 0.0,
        "intel_fee_mult": 1.0,
        "upgrade_cost_mult": 1.0,
        "icon": ICON_DIR + "rep_stranger.png",
        "benefit": "正常价交易，多来往可升熟客",
    },
    {
        "tier": REP_TIER_REGULAR,
        "name": "熟客",
        "min_score": 30,
        "rebate_ratio": 0.05,
        "intel_fee_mult": 0.5,
        "upgrade_cost_mult": 0.95,
        "icon": ICON_DIR + "rep_regular.png",
        "benefit": "交易返点 +5% · 打听情报半价 · 车队升级 95 折",
    },
    {
        "tier": REP_TIER_VIP,
        "name": "贵宾",
        "min_score": 80,
        "rebate_ratio": 0.10,
        "intel_fee_mult": 0.0,
        "upgrade_cost_mult": 0.85,
        "icon": ICON_DIR + "rep_vip.png",
        "benefit": "交易返点 +10% · 情报免费 · 车队升级 85 折 · 过关亮牌",
    },
]


# ------------------------------------------------------------------ 路上 8 个二选一小事件

const ROAD_EVENT_COOLDOWN_DAYS: int = 4
const ROAD_EVENT_TRIGGER_CHANCE: float = 0.45

const ROAD_EVENT_IDS: Array = [
    "refugee_aid",
    "peer_intel",
    "toll_check",
    "broken_bridge",
    "stranded_merchant",
    "damp_cargo",
    "patrol_contraband",
    "bandit_toll",
]

const ROAD_EVENTS: Dictionary = {
    "refugee_aid": {
        "id": "refugee_aid",
        "title": "路遇难民求助",
        "desc": "路旁几户逃荒的农人拦住马车，讨一点盘缠买口粮，说前面城镇的熟人会记住你的恩情。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {
                "label": "施舍 80 德里",
                "hint": "花 80 德里 · 附近城商誉 +8 · 声望 +2",
                "tone": "good",
            },
            {
                "label": "赶路要紧，直接绕开",
                "hint": "不花钱 · 平安无事",
                "tone": "neutral",
            },
        ],
    },
    "peer_intel": {
        "id": "peer_intel",
        "title": "同行商队换情报",
        "desc": "迎面遇上一支返程商队，领队手里记着远方城池的最新紧俏货价，愿收个茶水钱卖给你。",
        "bias_trait": TRAIT_LIGHT,
        "choices": [
            {
                "label": "付 60 德里买真行情",
                "hint": "花 60 德里 · 立刻写进一条 100% 准的销路情报",
                "tone": "good",
            },
            {
                "label": "抱拳告别，不花这钱",
                "hint": "省下 60 德里",
                "tone": "neutral",
            },
        ],
    },
    "toll_check": {
        "id": "toll_check",
        "title": "官道关卡盘查",
        "desc": "前方石关守卒竖起长矛要收过路货税。如果你在附近城已是贵宾，亮出商号腰牌也许能免。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {
                "label": "老实缴纳 100 德里过关税",
                "hint": "稳妥放行 · 附近城商誉 +3",
                "tone": "neutral",
            },
            {
                "label": "亮贵宾牌 / 抄小路绕关",
                "hint": "附近城贵宾免税！否则可能多花修车费或省下全额",
                "tone": "risk",
            },
        ],
    },
    "broken_bridge": {
        "id": "broken_bridge",
        "title": "石桥塌损挡路",
        "desc": "昨夜山洪冲坏了桥面，岸边民夫愿收工钱帮忙架木板；也可以绕走十里泥泞土道。",
        "bias_trait": TRAIT_HEAVY,
        "choices": [
            {
                "label": "出 90 德里请民夫架板",
                "hint": "立刻过桥 · 附近城商誉 +5",
                "tone": "good",
            },
            {
                "label": "自己绕泥道走",
                "hint": "无重货省钱；带重货颠损修车需 130 德里",
                "tone": "risk",
            },
        ],
    },
    "stranded_merchant": {
        "id": "stranded_merchant",
        "title": "落难同行车轴断了",
        "desc": "一位行商的货车歪在沟里，车上堆着盐和亚麻布。他恳求你帮一把，或干脆低价盘下他的货。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {
                "label": "搭手帮修车并赠 50 德里",
                "hint": "附近城商誉 +12 · 获赠 1 件谢礼商品",
                "tone": "good",
            },
            {
                "label": "趁机低价折现收货（+160 德里差价）",
                "hint": "当场赚 160 德里 · 附近城商誉 -4",
                "tone": "risk",
            },
        ],
    },
    "damp_cargo": {
        "id": "damp_cargo",
        "title": "急雨袭来，货包怕受潮",
        "desc": "天色骤暗下起瓢泼大雨，车上易腐食物与货物眼看要淋湿。路边驿棚出租防雨油布。",
        "bias_trait": TRAIT_PERISHABLE,
        "choices": [
            {
                "label": "铺油布严密护货",
                "hint": "木货车(Lv2+)免费保住！否则花 70 德里保货",
                "tone": "good",
            },
            {
                "label": "冒雨硬冲不停歇",
                "hint": "带易腐货损失 120 德里货损；没带易腐货无损",
                "tone": "risk",
            },
        ],
    },
    "patrol_contraband": {
        "id": "patrol_contraband",
        "title": "巡逻队严查稀罕货",
        "desc": "一队税吏骑兵拦住车队，盯着货箱里高利稀罕货盘问来源，开口就要罚银。",
        "bias_trait": TRAIT_CONTRABAND,
        "choices": [
            {
                "label": "补缴 150 德里罚银息事宁人",
                "hint": "花 150 德里保平安 · 商誉不掉",
                "tone": "neutral",
            },
            {
                "label": "亮护卫车队 / 贵宾令周旋",
                "hint": "护卫车队(Lv4)或贵宾免罚反赚 +180 德里渠道费；否则罚 240",
                "tone": "risk",
            },
        ],
    },
    "bandit_toll": {
        "id": "bandit_toll",
        "title": "林间响马索要买路钱",
        "desc": "十几个蒙面悍匪堵住隘口，吹着口哨打量你的货车：『留下两百德里买路钱，饶你人货平安！』",
        "bias_trait": TRAIT_LIGHT,
        "choices": [
            {
                "label": "花钱消灾（交 180 德里）",
                "hint": "破财免灾 · 立刻脱身",
                "tone": "neutral",
            },
            {
                "label": "亮出兵锋与护卫硬顶",
                "hint": "战力+护卫够硬直接吓退还捡 +220 德里；不够硬被抢 260",
                "tone": "risk",
            },
        ],
    },
}


# ------------------------------------------------------------------ 界面文案

const BTN_CARAVAN: String = "车队"
const TITLE_CARAVAN_PANEL: String = "商队整备与信誉"
const BTN_UPGRADE: String = "升级车队"
const BTN_MAX_LEVEL: String = "已满级"
const BTN_DEFER_EVENT: String = "稍后处理"
const BTN_OPEN_DEFERRED: String = "路遇待决 · 点开处理"
const BTN_CLOSE: String = "关闭"
const BTN_OK: String = "知道了"
