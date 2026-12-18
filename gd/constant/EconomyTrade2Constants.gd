# 经营支柱 M4 行商 2.0（v3 回归《罗德里》开放世界本味版）：静态配置与文案
#
# 设计铁律：
#   1. 载重 100% 来自原版马市真实可买卖载具（BSCarriageData 4 档），不另造虚拟升级按钮
#   2. 城市信誉 100% 复用原版地点关系值（LocationUtils player_relation_value），不另造第二套好感
#   3. 护卫安全 100% 依赖真实随行士兵与 M6 临时雇佣兵，不造虚拟护卫威慑
#   4. 零凭空印钞（无配货词条/连赚/风口/返现），行情波动走原版 EconomyPriceUtils 真实市场价格修正
#   5. 8 路上小事件收益守恒：操作真实食物保质期/真实货值抽税/真实兵力/真实关系值
class_name EconomyTrade2Constants
extends RefCounted

const DATA_VERSION: int = 3

# ------------------------------------------------------------------ 存档键名

const FIELD_VERSION: String = "trade2_version"
const FIELD_V3_STATE: String = "trade2_v3"
# 旧版遗留键（仅用于 v1/v2 -> v3 一次性温和迁移）
const LEGACY_FIELD_CARAVAN: String = "trade2_caravan"
const LEGACY_FIELD_CITY_REP: String = "trade2_city_rep"
const LEGACY_FIELD_ROAD_EVENT: String = "trade2_road_event"
const LEGACY_FIELD_STATE: String = "trade2_state"
const LEGACY_FIELD_BOOM: String = "trade2_boom"

# ------------------------------------------------------------------ 图标与横幅

const ICON_DIR: String = "res://resource/icon/economy/trade2/"
const ROAD_EVENT_BANNER_PATH: String = ICON_DIR + "road_event_banner.png"
const ROAD_EVENT_BANNER_GATE_PATH: String = ICON_DIR + "road_event_banner_gate.png"

# 原版马市载具 UID
const CARRIAGE_UID_CART: String = "carriage_0001"        # 原版木轮马车 (300 / 0.15)
const CARRIAGE_UID_DONKEY: String = "carriage_0002"      # 驮驴 (120 / 0.22)
const CARRIAGE_UID_COVERED: String = "carriage_0003"     # 篷布商车 (480 / 0.10 / 防雨)
const CARRIAGE_UID_HEAVY: String = "carriage_0004"       # 双辕重车 (850 / 0.20 / 偏慢)

# 大地图车队随行外观档位（实时按背包真实载具总载重自动映射）
const BADGE_TIERS: Array = [
    {"tier": 0, "min_cap": 0, "icon": ""},
    {"tier": 1, "min_cap": 1, "icon": ICON_DIR + "caravan_lv1_donkey.png"},
    {"tier": 2, "min_cap": 240, "icon": ICON_DIR + "caravan_lv2_cart.png"},
    {"tier": 3, "min_cap": 550, "icon": ICON_DIR + "caravan_lv3_double_cart.png"},
    {"tier": 4, "min_cap": 1000, "icon": ICON_DIR + "caravan_lv4_escort.png"},
]

# ------------------------------------------------------------------ 货物 4 种性格（真实物理与社会约束）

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

# 稀罕严查高利货（跨区原版价差厚，但过关/巡逻严查抽税）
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
        "short": "量沉吃载重",
        "tip": "【重货】量沉利稳但极吃马车负重，超载会大幅减速、遇断桥易陷车",
        "icon": ICON_DIR + "trait_heavy.png",
    },
    TRAIT_LIGHT: {
        "name": "轻货",
        "short": "轻巧易惹匪",
        "tip": "【轻货】不压移速且单件值钱，但货值显眼更易招林间响马盯梢",
        "icon": ICON_DIR + "trait_light.png",
    },
    TRAIT_PERISHABLE: {
        "name": "易腐",
        "short": "怕拖怕淋雨",
        "tip": "【易腐】随天数真实衰减保质期，遇急雨若无篷布商车会加速变质",
        "icon": ICON_DIR + "trait_perishable.png",
    },
    TRAIT_CONTRABAND: {
        "name": "稀罕严查",
        "short": "利厚过关查",
        "tip": "【稀罕严查】跨区差价最厚，但过关与巡逻抽税严，需关系或商队主执照护航",
        "icon": ICON_DIR + "trait_contraband.png",
    },
    TRAIT_NORMAL: {
        "name": "常货",
        "short": "平稳流通",
        "tip": "【常货】日常流通商品，稳妥好卖",
        "icon": "",
    },
}

# ------------------------------------------------------------------ 城市商人信誉（100% 映射原版地点关系值）

const REP_TIER_HOSTILE: int = -1
const REP_TIER_STRANGER: int = 0
const REP_TIER_REGULAR: int = 1
const REP_TIER_VIP: int = 2

const REP_MIN_REGULAR: int = 15
const REP_MIN_VIP: int = 45
const REP_DECAY_GRACE_DAYS: int = 40
const REP_DECAY_STEP_DAYS: int = 15
const REP_DECAY_FLOOR: int = 14             # 久未交易只缓降到陌生人上限 14，不掉成负数

const REP_TIERS: Dictionary = {
    REP_TIER_HOSTILE: {
        "tier": REP_TIER_HOSTILE,
        "name": "不受欢迎",
        "shop_rent_mult": 1.0,
        "consign_cut_ratio": 0.30,
        "intel_fee_mult": 1.50,
        "toll_mult": 1.50,
        "allow_high_orders": false,
        "icon": ICON_DIR + "rep_stranger.png",
        "benefit": "打听行情 +50% · 过关税重 · 禁接中单与急单",
    },
    REP_TIER_STRANGER: {
        "tier": REP_TIER_STRANGER,
        "name": "陌生人",
        "shop_rent_mult": 1.0,
        "consign_cut_ratio": 0.30,
        "intel_fee_mult": 1.0,
        "toll_mult": 1.0,
        "allow_high_orders": true,
        "icon": ICON_DIR + "rep_stranger.png",
        "benefit": "标准费率 · 关系达 15 升熟客",
    },
    REP_TIER_REGULAR: {
        "tier": REP_TIER_REGULAR,
        "name": "熟客",
        "shop_rent_mult": 0.90,
        "consign_cut_ratio": 0.24,
        "intel_fee_mult": 0.80,
        "toll_mult": 0.85,
        "allow_high_orders": true,
        "icon": ICON_DIR + "rep_regular.png",
        "benefit": "铺租 -10% · 寄售抽成 24% · 酒馆打听 8 折",
    },
    REP_TIER_VIP: {
        "tier": REP_TIER_VIP,
        "name": "贵宾",
        "shop_rent_mult": 0.80,
        "consign_cut_ratio": 0.20,
        "intel_fee_mult": 0.50,
        "toll_mult": 0.75,
        "allow_high_orders": true,
        "icon": ICON_DIR + "rep_vip.png",
        "benefit": "铺租 -20% · 寄售抽成 20% · 打听半价 · 过关亮牌",
    },
}

# ------------------------------------------------------------------ 战时/停战真实市场价格修正（接入 EconomyPriceUtils）

const PRICE_REASON_WAR: String = "war"
const PRICE_REASON_PEACE: String = "peace"
const WAR_MODIFIER_RATIO: float = 1.22
const WAR_MODIFIER_DAYS: int = 15
const PEACE_MODIFIER_RATIO: float = 1.15
const PEACE_MODIFIER_DAYS: int = 10

const WAR_GOODS_POOL: Array = [
    "commodity_0001",  # 铁矿石
    "commodity_0033",  # 铜锭
    "commodity_0006",  # 皮革
    "commodity_0008",  # 盐
    "commodity_0013",  # 木材
]

const PEACE_GOODS_POOL: Array = [
    "commodity_0016",  # 丝绸
    "commodity_0007",  # 亚麻布
    "commodity_0009",  # 瓷器
]

# ------------------------------------------------------------------ 路上 8 小事件（收益守恒，无白给提款机）

const ROAD_EVENT_COOLDOWN_DAYS: int = 5
const ROAD_EVENT_BASE_CHANCE: float = 0.25
const ROAD_EVENT_CONTRABAND_BONUS: float = 0.10
const ROAD_EVENT_OVERLOAD_BONUS: float = 0.08
# 约 16 名满血雇佣护卫的战力起步。每 20 德里货物增加 1 点要求，防止高价货无限抬高门槛。
const BANDIT_MIN_POWER: int = 600
const BANDIT_MAX_POWER: int = 1800
const BANDIT_VALUE_PER_POWER: int = 20
const ECHO_DELAY_DAYS: int = 6

const ROAD_EVENT_IDS: Array = [
    "broken_bridge",
    "damp_cargo",
    "toll_check",
    "patrol_contraband",
    "bandit_toll",
    "stranded_merchant",
    "refugee_aid",
    "peer_intel",
]

const ROAD_EVENTS: Dictionary = {
    "broken_bridge": {
        "id": "broken_bridge",
        "category": "road",
        "banner": "road",
        "title": "石桥塌损挡路",
        "desc": "山洪冲坏了石桥面，岸边民夫愿收工钱帮忙架木板；也可以自行绕走十里泥泞土道。",
        "bias_trait": TRAIT_HEAVY,
        "choices": [
            {"label": "出 80 德里请民夫架板", "hint": "立刻平稳过桥 · 附近城关系 +1"},
            {"label": "自己绕泥道走", "hint": "无重货且未超载平安通过；否则陷车修车 140 且士气 -3"},
        ],
    },
    "damp_cargo": {
        "id": "damp_cargo",
        "category": "road",
        "banner": "road",
        "title": "急雨袭来，货包怕受潮",
        "desc": "天色骤暗下起瓢泼大雨，车上带保质期的食材与粮袋眼看要淋湿。路边驿棚有防雨油布可租。",
        "bias_trait": TRAIT_PERISHABLE,
        "choices": [
            {"label": "铺油布严密护货", "hint": "背包有「篷布商车」免费保住；否则花 60 德里租油布"},
            {"label": "冒雨硬冲不停歇", "hint": "所有易腐食物保质期实减 3 天（可能变质）；无易腐货无损"},
        ],
    },
    "toll_check": {
        "id": "toll_check",
        "category": "road",
        "banner": "gate",
        "title": "官道关卡盘查",
        "desc": "前方石关守卒竖起长矛核验货单并按货值征收过关税。若有商队主执照或城中贵宾身份，或许能凭信物放行。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {"label": "照章缴纳过关税", "hint": "按货值 5% 缴税放行（敌视城税率更重）"},
            {"label": "亮贵宾身份 / 商队主执照免税", "hint": "满足条件免税通过；不够则加罚 10% 且该城关系 -2"},
        ],
    },
    "patrol_contraband": {
        "id": "patrol_contraband",
        "category": "road",
        "banner": "gate",
        "title": "巡逻队严查稀罕货",
        "desc": "一队税吏骑兵拦住车队，盯着货箱里高价稀罕货盘问产地来源，要求按货值补缴特产税。",
        "bias_trait": TRAIT_CONTRABAND,
        "choices": [
            {"label": "按货值 10% 补缴查验税", "hint": "交税息事宁人 · 关系不掉"},
            {"label": "凭贵宾关系与商队主执照周旋", "hint": "同时满足可免罚放行（不额外赚钱）；否则罚 18% 且关系 -5"},
        ],
    },
    "bandit_toll": {
        "id": "bandit_toll",
        "category": "road",
        "banner": "road",
        "title": "林间响马索要买路钱",
        "desc": "一伙蒙面悍匪堵住隘口，盯着你的货车叫嚣：『留下一成二货值当买路钱，饶你人货平安！』",
        "bias_trait": TRAIT_LIGHT,
        "choices": [
            {"label": "破财消灾（交随身货值 12%）", "hint": "花钱保人货平安"},
            {"label": "亮出随行兵锋硬顶", "hint": "按健康战力与货值判定（含临时兵）：够硬吓退过路 +1 声望；不够被抢双倍且士气 -5"},
        ],
    },
    "stranded_merchant": {
        "id": "stranded_merchant",
        "category": "road",
        "banner": "gate",
        "title": "落难同行车轴断了",
        "desc": "一位行商的货车歪在沟里，他恳求你帮把手并借点修车钱，或者干脆按七折现款盘下他两袋盐救急。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {"label": "搭手帮修并借 60 德里", "hint": "附近城关系 +3 · 声望 +1 · 6 天后归还本金并报一条真行情"},
            {"label": "七折现款收下 2 袋盐（315 德里）", "hint": "实掏本钱进货占载重 · 附近城关系 -2"},
        ],
    },
    "refugee_aid": {
        "id": "refugee_aid",
        "category": "road",
        "banner": "road",
        "title": "路遇逃荒农人求助",
        "desc": "几户逃荒的农人拦住马车，只讨几份口粮撑到前面城镇。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {"label": "分出 3 份口粮（无粮则花 60）", "hint": "消耗真实食物 · 附近城关系 +2 · 声望 +2"},
            {"label": "赶路要紧，直接绕开", "hint": "不花钱粮 · 队伍士气 -1"},
        ],
    },
    "peer_intel": {
        "id": "peer_intel",
        "category": "road",
        "banner": "gate",
        "title": "返程商队换行情",
        "desc": "迎面遇上一支返程商队，领队手里记着附近城池的真实行情，愿收点茶水钱分享一条。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {"label": "花茶水钱买 1 条真实行情", "hint": "写入 1 条真实高价销路（与路遇商队同价位）"},
            {"label": "抱拳告别，不花这钱", "hint": "省下盘缠 · 平安无事"},
        ],
    },
    # 唯一克制回响：还清借出的 60 德里本金 + 1 条真实行情（零凭空暴富）
    "echo_merchant_repay": {
        "id": "echo_merchant_repay",
        "category": "echo",
        "banner": "gate",
        "flag": "lent_merchant_60",
        "priority": 18,
        "title": "故人还债：受助同行重逢",
        "desc": "上次官道断轴的行商认出了你的车队，连声道谢，把借的 60 德里如数奉还，并顺手分享一条真行情。",
        "choices": [
            {"label": "收回 60 德里本金与真行情", "hint": "还回 60 德里 · 写入 1 条真实行情 · 附近城关系 +2"},
            {"label": "本金留他做盘缠，只收行情", "hint": "声望 +3 · 附近城关系 +5 · 写入 1 条真实行情"},
        ],
    },
}

# ------------------------------------------------------------------ 界面文案

const BTN_DEFER_EVENT: String = "稍后处理"
const BTN_OPEN_DEFERRED: String = "待决路遇 · 点开"
const BTN_OK: String = "知道了"
