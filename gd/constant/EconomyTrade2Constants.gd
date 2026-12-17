# 经营支柱 M4 行商 2.0（v2 重置润色版）：静态配置与文案
#
# 核心玩法：
#   1. 货物性格（重货 / 轻货 / 易腐 / 稀罕严查）+ 整车配货词条（自动点亮，最多同时 2 条）
#   2. 车队 5 级可视化升级 + 2 格车队改装件（Lv.2 / Lv.4 解锁）+ 轻量周期维护费
#   3. 城市商人信誉（陌生人 / 熟客 / 贵宾）：跨城盈利返点 + 情报折扣 + 升级折扣 + 过关亮牌
#   4. 商路风口（15 天轮换一次，一键大地图追踪）+ 连赚热度（跨城连续盈利，防同线刷钱）
#   5. 透明风声条（0~100，进城冷却）+ 8 核心路遇 + 3 连环回响事件（选项实时显示检定标签）
#
# 所有数据键挂在 WSData.economy_data 下，兼容空老存档与 v1 存档，不新建 Timer，不新增 autoload。
class_name EconomyTrade2Constants
extends RefCounted

const DATA_VERSION: int = 2

# ------------------------------------------------------------------ 存档键名

const FIELD_VERSION: String = "trade2_version"
const FIELD_CARAVAN: String = "trade2_caravan"
const FIELD_CITY_REP: String = "trade2_city_rep"
const FIELD_ROAD_EVENT: String = "trade2_road_event"  # v1 遗留键，仅用于自动迁移
const FIELD_STATE: String = "trade2_state"
const FIELD_BOOM: String = "trade2_boom"

const CARAVAN_KEY_LEVEL: String = "level"
const CARAVAN_KEY_MODS: String = "mods"
const CARAVAN_KEY_FREE_FILLED: String = "free_slots_filled"
const CARAVAN_KEY_LAST_UPKEEP_PERIOD: String = "last_upkeep_period"

const REP_KEY_SCORE: String = "score"
const REP_KEY_LAST_DAY: String = "last_day"
const REP_KEY_TOTAL_TRADES: String = "total_trades"
const REP_KEY_DAILY_DAY: String = "daily_rep_day"
const REP_KEY_DAILY_GAINED: String = "daily_rep_gained"

const BOOM_TRACK_ID: String = "trade2_boom"

# ------------------------------------------------------------------ 图标与横幅

const ICON_DIR: String = "res://resource/icon/economy/trade2/"
const ROAD_EVENT_BANNER_PATH: String = ICON_DIR + "road_event_banner.png"
const ROAD_EVENT_BANNER_GATE_PATH: String = ICON_DIR + "road_event_banner_gate.png"

const ICON_BOOM: String = ICON_DIR + "icon_boom.png"
const ICON_STREAK: String = ICON_DIR + "icon_streak.png"
const ICON_RISK: String = ICON_DIR + "icon_risk.png"
const ICON_CHECK: String = ICON_DIR + "icon_check.png"

# ------------------------------------------------------------------ 数值平衡常量

const DAILY_GROCERY_REP_CAP: int = 5        # 同城单日杂货柜台商誉上限（防原地买进卖出刷商誉）
const MOD_SWAP_COST: int = 150              # 更换已装/重装改装件费用（新槽首次免费）
const MAX_ACTIVE_COMBOS: int = 2            # 整车配货词条同时生效上限
const TRIP_BONUS_MAX_RATIO: float = 0.40    # 单趟跨城总额外加成封顶（返点+连赚+词条+风口）
const TRIP_BONUS_MAX_MONEY: int = 2500      # 单趟跨城额外加成现金封顶
const BOOM_CYCLE_DAYS: int = 15             # 商路风口轮换周期（天）
const BOOM_PROFIT_RATIO: float = 0.20       # 风口货命中时的净利加成
const BOOM_REP_BONUS: int = 6               # 命中风口额外商誉
const RISK_MAX: int = 100
const RISK_WARN_THRESHOLD: int = 60
const RISK_RESET_AFTER_EVENT: int = 20
const RISK_ENTER_CITY_COOL: int = 35
const ROAD_EVENT_MIN_GAP_DAYS: int = 2
const ECHO_DELAY_DAYS: int = 6
const GUILD_INTEL_BASE_FEE: int = 80        # 车队面板一键商情原价（熟客 40 / 贵宾免费）
const BANDIT_DETERRENCE_REQ: int = 50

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

# 稀罕严查高利货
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
        "tip": "矿石、木材等大件重货，吃车队载重；满 4 件亮「重装大宗」",
        "icon": ICON_DIR + "trait_heavy.png",
    },
    TRAIT_LIGHT: {
        "name": "轻货",
        "short": "轻便高利",
        "tip": "丝绸、工艺品、香料等轻巧高价货；满 3 件且无重货亮「轻骑快马」",
        "icon": ICON_DIR + "trait_light.png",
    },
    TRAIT_PERISHABLE: {
        "name": "易腐",
        "short": "怕拖怕潮",
        "tip": "带保质期的食材酒水；满 3 件且 5 天内送到亮「鲜货急送」",
        "icon": ICON_DIR + "trait_perishable.png",
    },
    TRAIT_CONTRABAND: {
        "name": "稀罕严查",
        "short": "查严利厚",
        "tip": "红宝石、香油、琉璃、遗忘之水；满 2 件亮「豪赌珍货」（风声涨得快）",
        "icon": ICON_DIR + "trait_contraband.png",
    },
    TRAIT_NORMAL: {
        "name": "常货",
        "short": "平稳流通",
        "tip": "日常平稳流通商品，风险低、好出手",
        "icon": "",
    },
}

# ------------------------------------------------------------------ 整车配货词条（自动点亮）

const COMBO_HEAVY_BULK: String = "heavy_bulk"
const COMBO_SWIFT_SILK: String = "swift_silk"
const COMBO_FRESH_RUSH: String = "fresh_rush"
const COMBO_GRAND_VARIETY: String = "grand_variety"
const COMBO_SMUGGLER_BET: String = "smuggler_bet"

const COMBO_DEFS: Array = [
    {
        "id": COMBO_SMUGGLER_BET,
        "name": "豪赌珍货",
        "cond": "稀罕货 ≥ 2 件",
        "effect": "跨城净利 +16%，但风声增速 ×1.25",
        "profit_ratio": 0.16,
        "rep_ratio": 0.0,
        "risky": true,
    },
    {
        "id": COMBO_FRESH_RUSH,
        "name": "鲜货急送",
        "cond": "易腐货 ≥ 3 件（5 天内送到）",
        "effect": "5 天内跨城卖出净利 +10%",
        "profit_ratio": 0.10,
        "rep_ratio": 0.0,
        "max_days": 5,
        "risky": false,
    },
    {
        "id": COMBO_HEAVY_BULK,
        "name": "重装大宗",
        "cond": "重货 ≥ 4 件",
        "effect": "跨城净利 +6%",
        "profit_ratio": 0.06,
        "rep_ratio": 0.0,
        "risky": false,
    },
    {
        "id": COMBO_GRAND_VARIETY,
        "name": "百货全席",
        "cond": "至少 3 种性格各 ≥ 1 件",
        "effect": "跨城商誉 +50%",
        "profit_ratio": 0.0,
        "rep_ratio": 0.50,
        "risky": false,
    },
    {
        "id": COMBO_SWIFT_SILK,
        "name": "轻骑快马",
        "cond": "轻货 ≥ 3 件且无重货",
        "effect": "跨城商誉 +25%，断桥绕道更轻松",
        "profit_ratio": 0.0,
        "rep_ratio": 0.25,
        "risky": false,
    },
]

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
        "mod_slots": 0,
        "upkeep": 0,
        "cost": 0,
        "icon": ICON_DIR + "caravan_lv0_pack.png",
        "desc": "起步装备：无额外载重，0 维护费，全靠肩扛手提",
    },
    {
        "level": 1,
        "name": "驮驴商伙",
        "short_name": "驮驴",
        "extra_capacity": 180,
        "speed_reduction": 0.20,
        "escort_power": 5,
        "mod_slots": 0,
        "upkeep": 0,
        "cost": 1200,
        "icon": ICON_DIR + "caravan_lv1_donkey.png",
        "desc": "载重 +180，行军减负，0 维护费，大地图可见毛驴随行",
    },
    {
        "level": 2,
        "name": "木轮货车",
        "short_name": "货车",
        "extra_capacity": 420,
        "speed_reduction": 0.14,
        "escort_power": 15,
        "mod_slots": 1,
        "upkeep": 120,
        "cost": 3200,
        "icon": ICON_DIR + "caravan_lv2_cart.png",
        "desc": "载重 +420，解锁 1 格改装槽，自带油布（雨天免花钱）",
    },
    {
        "level": 3,
        "name": "双车商旅",
        "short_name": "双车",
        "extra_capacity": 760,
        "speed_reduction": 0.10,
        "escort_power": 30,
        "mod_slots": 1,
        "upkeep": 280,
        "cost": 7000,
        "icon": ICON_DIR + "caravan_lv3_double_cart.png",
        "desc": "载重 +760，各城商誉增长 +30%，熟练绕关与断桥",
    },
    {
        "level": 4,
        "name": "护卫大车队",
        "short_name": "车队",
        "extra_capacity": 1200,
        "speed_reduction": 0.06,
        "escort_power": 65,
        "mod_slots": 2,
        "upkeep": 520,
        "cost": 14000,
        "icon": ICON_DIR + "caravan_lv4_escort.png",
        "desc": "载重 +1200，解锁 2 格改装槽，响马/盘查可直接震慑反赚",
    },
]

# ------------------------------------------------------------------ 车队 6 种改装件

const MOD_IRON_WHEELS: String = "iron_wheels"
const MOD_RAIN_TARP: String = "rain_tarp"
const MOD_GUILD_SIGN: String = "guild_sign"
const MOD_HIDDEN_BOX: String = "hidden_box"
const MOD_CROSSBOW_RACK: String = "crossbow_rack"
const MOD_ABACUS_BOX: String = "abacus_box"

const CARAVAN_MODS: Array = [
    {
        "id": MOD_IRON_WHEELS,
        "name": "铁包车轮",
        "effect": "载重 +200；重货绕断桥不陷车",
        "icon": ICON_DIR + "mod_iron_wheels.png",
    },
    {
        "id": MOD_RAIN_TARP,
        "name": "防雨油布棚",
        "effect": "每日风声增速 -25%；雨天护货免费",
        "icon": ICON_DIR + "mod_rain_tarp.png",
    },
    {
        "id": MOD_GUILD_SIGN,
        "name": "商号金字牌",
        "effect": "商誉增长 +35%；熟客/贵宾返点 +2%",
        "icon": ICON_DIR + "mod_guild_sign.png",
    },
    {
        "id": MOD_HIDDEN_BOX,
        "name": "暗格夹层",
        "effect": "稀罕货风声减半；每趟免 1 次盘查罚银",
        "icon": ICON_DIR + "mod_hidden_box.png",
    },
    {
        "id": MOD_CROSSBOW_RACK,
        "name": "弩手护卫棚",
        "effect": "护卫威慑 +35，更容易吓退响马",
        "icon": ICON_DIR + "mod_crossbow_rack.png",
    },
    {
        "id": MOD_ABACUS_BOX,
        "name": "账房算盘匣",
        "effect": "车队维护费 -40%；2 连赚起额外 +4%",
        "icon": ICON_DIR + "mod_abacus_box.png",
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
        "benefit": "正常价交易 · 跨城多跑商可升熟客",
    },
    {
        "tier": REP_TIER_REGULAR,
        "name": "熟客",
        "min_score": 30,
        "rebate_ratio": 0.05,
        "intel_fee_mult": 0.5,
        "upgrade_cost_mult": 0.95,
        "icon": ICON_DIR + "rep_regular.png",
        "benefit": "跨城盈利返 5% · 情报半价 · 升级 95 折",
    },
    {
        "tier": REP_TIER_VIP,
        "name": "贵宾",
        "min_score": 80,
        "rebate_ratio": 0.10,
        "intel_fee_mult": 0.0,
        "upgrade_cost_mult": 0.85,
        "icon": ICON_DIR + "rep_vip.png",
        "benefit": "跨城盈利返 10% · 情报免费 · 升级 85 折 · 过关亮牌",
    },
]

# ------------------------------------------------------------------ 商路风口主题（6 套）

const BOOM_THEMES: Array = [
    {
        "id": "harvest",
        "title": "丰收庆典",
        "desc": "全城备宴腌肉点灯，急收以下货品",
        "goods": ["commodity_0008", "commodity_0004", "commodity_0015"],
    },
    {
        "id": "war_prep",
        "title": "军备急征",
        "desc": "城防军械坊赶工修甲，大量加价收料",
        "goods": ["commodity_0001", "commodity_0002", "commodity_0033", "commodity_0006"],
    },
    {
        "id": "winter_weave",
        "title": "冬日织造",
        "desc": "入季赶制厚衣毡帐，布毛行情大热",
        "goods": ["commodity_0005", "commodity_0007", "commodity_0026"],
    },
    {
        "id": "noble_feast",
        "title": "贵族宴会",
        "desc": "领主广邀宾客，丝绸瓷器银器抢手",
        "goods": ["commodity_0016", "commodity_0012", "commodity_0017", "commodity_0018"],
    },
    {
        "id": "workshop_expand",
        "title": "工坊扩建",
        "desc": "城内商号翻修扩仓，木料器皿紧俏",
        "goods": ["commodity_0013", "commodity_0014", "commodity_0009"],
    },
    {
        "id": "exotic_fair",
        "title": "异域集市",
        "desc": "远方商旅云集，草原与沙漠特产热销",
        "goods": ["commodity_0023", "commodity_0024", "commodity_0025", "commodity_0029"],
    },
]

# ------------------------------------------------------------------ 路上 8 核心事件 + 3 连环回响事件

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

const ROAD_ECHO_IDS: Array = [
    "echo_grateful_merchant",
    "echo_rival_tipoff",
    "echo_refugee_blessing",
]

const ROAD_EVENTS: Dictionary = {
    "refugee_aid": {
        "id": "refugee_aid",
        "category": "road",
        "banner": "road",
        "title": "路遇难民求助",
        "desc": "路旁几户逃荒的农人拦住马车，讨一点盘缠买口粮，说前面城镇的熟人会记住你的恩情。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {"label": "施舍 80 德里", "hint": "附近城商誉 +8 · 声望 +2 · 日后或有回响"},
            {"label": "赶路要紧，直接绕开", "hint": "不花钱 · 平安无事"},
        ],
    },
    "peer_intel": {
        "id": "peer_intel",
        "category": "road",
        "banner": "gate",
        "title": "同行商队换情报",
        "desc": "驿道边遇上一支返程商队，领队手里记着远方城池的真实高价货，愿收个茶水钱卖给你。",
        "bias_trait": TRAIT_LIGHT,
        "choices": [
            {"label": "买一条真行情", "hint": "写入 1 条真实销路情报（熟客半价/贵宾免费）"},
            {"label": "抱拳告别，不花这钱", "hint": "省下盘缠 · 风声微降 10"},
        ],
    },
    "toll_check": {
        "id": "toll_check",
        "category": "road",
        "banner": "gate",
        "title": "官道关卡盘查",
        "desc": "前方石关守卒竖起长矛要收过路货税。如果你在附近城已是贵宾，亮出商号腰牌也许能免。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {"label": "照章缴纳 100 德里过关税", "hint": "稳妥放行 · 附近城商誉 +3"},
            {"label": "亮贵宾牌 / 抄小路绕关", "hint": "贵宾或双车(Lv3+)免税；否则修车 120"},
        ],
    },
    "broken_bridge": {
        "id": "broken_bridge",
        "category": "road",
        "banner": "road",
        "title": "石桥塌损挡路",
        "desc": "昨夜山洪冲坏了桥面，岸边民夫愿收工钱帮忙架木板；也可以绕走十里泥泞土道。",
        "bias_trait": TRAIT_HEAVY,
        "choices": [
            {"label": "出 90 德里请民夫架板", "hint": "立刻过桥 · 附近城商誉 +5"},
            {"label": "自己绕泥道走", "hint": "无重货 / 铁包车轮 / Lv3+ / 轻骑快马免损"},
        ],
    },
    "stranded_merchant": {
        "id": "stranded_merchant",
        "category": "road",
        "banner": "gate",
        "title": "落难同行车轴断了",
        "desc": "一位行商的货车歪在沟里，车上堆着盐和亚麻布。他恳求你帮一把，或干脆低价盘下他的货。",
        "bias_trait": TRAIT_NORMAL,
        "choices": [
            {"label": "搭手帮修车并赠 50 德里", "hint": "附近城商誉 +12 · 赠 1 袋盐 · 结下善缘"},
            {"label": "趁机低价折现收货（+160）", "hint": "当场赚 160 · 商誉 -4 · 可能遭同行忌恨"},
        ],
    },
    "damp_cargo": {
        "id": "damp_cargo",
        "category": "road",
        "banner": "road",
        "title": "急雨袭来，货包怕受潮",
        "desc": "天色骤暗下起瓢泼大雨，车上易腐食物与货物眼看要淋湿。路边驿棚出租防雨油布。",
        "bias_trait": TRAIT_PERISHABLE,
        "choices": [
            {"label": "铺油布严密护货", "hint": "木货车(Lv2+)或油布棚免费保住；否则花 70"},
            {"label": "冒雨硬冲不停歇", "hint": "带易腐货赔 120；没带易腐货无损"},
        ],
    },
    "patrol_contraband": {
        "id": "patrol_contraband",
        "category": "road",
        "banner": "gate",
        "title": "巡逻队严查稀罕货",
        "desc": "一队税吏骑兵拦住车队，盯着货箱里高利稀罕货盘问来源，开口就要罚银。",
        "bias_trait": TRAIT_CONTRABAND,
        "choices": [
            {"label": "补缴 150 德里查验费", "hint": "息事宁人 · 商誉不掉"},
            {"label": "亮护卫 / 贵宾令 / 暗格周旋", "hint": "Lv4/贵宾反赚 +180；暗格夹层免罚 1 次；否则罚 240"},
        ],
    },
    "bandit_toll": {
        "id": "bandit_toll",
        "category": "road",
        "banner": "road",
        "title": "林间响马索要买路钱",
        "desc": "十几个蒙面悍匪堵住隘口，吹着口哨打量你的货车：『留下买路钱，饶你人货平安！』",
        "bias_trait": TRAIT_LIGHT,
        "choices": [
            {"label": "花钱消灾（交 180 德里）", "hint": "破财免灾 · 保住连赚热度"},
            {"label": "亮出兵锋与护卫硬顶", "hint": "威慑 ≥ 50 或 Lv4 吓退捡 +220；不够被抢 260 并断连赚"},
        ],
    },
    # --- 3 个连环回响事件 ---
    "echo_grateful_merchant": {
        "id": "echo_grateful_merchant",
        "category": "echo",
        "banner": "gate",
        "flag": "helped_merchant",
        "priority": 20,
        "title": "故人报恩：重逢受助行商",
        "desc": "上次在官道断轴的那位行商认出了你的车队！他已把货卖了个好价钱，捧着钱袋与丝绸迎上来。",
        "choices": [
            {"label": "收下谢礼与高价渠道", "hint": "获得 +260 德里 · 1 匹丝绸 · 商誉 +6"},
            {"label": "谢礼留给他，只换真行情", "hint": "附近城商誉 +12 · 写入 1 条真实高价情报"},
        ],
    },
    "echo_rival_tipoff": {
        "id": "echo_rival_tipoff",
        "category": "echo",
        "banner": "gate",
        "flag": "exploited_merchant",
        "priority": 20,
        "title": "旧账找上门：行会执事质询",
        "desc": "上次被你压价收货的行商在城里四处告状，行会执事拦住关卡，要查你的货单并讨个说法。",
        "choices": [
            {"label": "认罚 180 德里平息风波", "hint": "花 180 德里 · 商誉不掉"},
            {"label": "亮商号金字牌 / 贵宾令硬杠", "hint": "贵宾或装金字牌免罚；否则罚 220 且商誉 -10"},
        ],
    },
    "echo_refugee_blessing": {
        "id": "echo_refugee_blessing",
        "category": "echo",
        "banner": "road",
        "flag": "aided_refugees",
        "priority": 18,
        "title": "善缘回响：农人递来秘径图",
        "desc": "当初受你施舍的农人一家已在附近安顿下来，见你路过赶忙迎上来，塞来盘缠并指了条清静近道。",
        "choices": [
            {"label": "收下干果盘缠并走近道", "hint": "+120 德里 · 风声直降 40 · 商誉 +8"},
            {"label": "婉拒钱财，请他们传扬商号", "hint": "声望 +6 · 附近城商誉 +15"},
        ],
    },
}

# ------------------------------------------------------------------ 界面文案

const BTN_CARAVAN: String = "车队"
const TITLE_CARAVAN_PANEL: String = "商队整备与行商"
const TAB_CARAVAN: String = "车队与改装"
const TAB_CARGO_REP: String = "货仓与商誉"
const BTN_UPGRADE: String = "升级车队"
const BTN_MAX_LEVEL: String = "已满级"
const BTN_DEFER_EVENT: String = "稍后处理"
const BTN_OPEN_DEFERRED: String = "待决路遇 · 点开"
const BTN_CLOSE: String = "关闭"
const BTN_OK: String = "知道了"
const BTN_TRACK_BOOM: String = "追踪风口"
const BTN_UNTRACK_BOOM: String = "取消追踪"
