# 经营支柱 v3.1：全大陆后台市场经济循环常量（Phase 0 ~ Phase 4 完整版）
#
# 覆盖范围：
#   - 全大陆 8 座大城（MWCity0001~0008）+ 2 座具名河谷试点村（光村 MWVillage0013、翼村 MWVillage0012）
#   - 其余 37 座村庄按真实 master_location_name 聚合至所属大城腹地（39 村全覆盖）
#   - 5 种跨大陆核心民生与商贸商品：黑面包、亚麻布、蜡块、木材、盐
#   - 4 家自主跨城商号（蓝旗商号、德拉商队、草原驼队、绿洲盐帮）沿真实 trade_city_code_list 自主经营
#   - 独立版本号 SCHEMA_VERSION = 2（自动平滑升级 v1，绝不碰 M4 trade2_version 或 M1 version）
class_name EconomyMarketBgConstants
extends RefCounted

const FEATURE_ENABLED: bool = true
const DATA_KEY: String = "market_bg"
const SCHEMA_VERSION: int = 2
const REGION_ID: String = "continent_v31"

# 跳天补算上限（保障手机端长途休整不掉帧）
const MAX_CATCHUP_DAYS: int = 30

# 价格压力基点边界：10000 = 1.00x，硬限 [0.75x, 1.35x]
const BP_ONE: int = 10000
const PRICE_BP_MIN: int = 7500
const PRICE_BP_MAX: int = 13500
const PRICE_BP_MAX_DAILY_STEP: int = 350

# 桥接到原版杂货铺/行情的受控修正区间 [0.80x, 1.30x]
const BRIDGE_RATIO_MIN: float = 0.80
const BRIDGE_RATIO_MAX: float = 1.30

# 货架 10 天均值回归防套利调节区间
const SHELF_MULT_MIN: float = 0.55
const SHELF_MULT_MAX: float = 1.45

# 环形缓冲区与活跃机会上限（防止存档膨胀，严守 1000 天长跑数据条目预算）
const MAX_RUMOR_RING: int = 5
const MAX_ACTIVE_OFFERS: int = 6
const OFFER_TTL_DAYS: int = 6

# 全大陆 8 座城市 + 2 座具名河谷试点村
const LOC_ALTALIS: String = "MWCity0001"     # 阿尔塔利斯
const LOC_VERINDOR: String = "MWCity0002"    # 维林多尔
const LOC_DELA: String = "MWCity0003"        # 德拉
const LOC_KRISTALA: String = "MWCity0004"    # 克里斯塔拉（东西中枢）
const LOC_TELEN: String = "MWCity0005"       # 泰伦城
const LOC_RANDAL: String = "MWCity0006"      # 兰达尔城
const LOC_GIRSHA: String = "MWCity0007"      # 吉尔沙
const LOC_IDORA: String = "MWCity0008"       # 伊多拉
const LOC_LIGHT_VILLAGE: String = "MWVillage0013" # 水晶之河·光村
const LOC_WING_VILLAGE: String = "MWVillage0012"  # 水晶之河·翼村

const CITY_LOCATIONS: Array[String] = [
	LOC_ALTALIS,
	LOC_VERINDOR,
	LOC_DELA,
	LOC_KRISTALA,
	LOC_TELEN,
	LOC_RANDAL,
	LOC_GIRSHA,
	LOC_IDORA,
]

const ALL_NODES: Array[String] = [
	LOC_ALTALIS,
	LOC_VERINDOR,
	LOC_DELA,
	LOC_KRISTALA,
	LOC_TELEN,
	LOC_RANDAL,
	LOC_GIRSHA,
	LOC_IDORA,
	LOC_LIGHT_VILLAGE,
	LOC_WING_VILLAGE,
]

# 兼容 Phase 0/1 测试别名
const PILOT_LOCATIONS: Array[String] = [
	LOC_KRISTALA,
	LOC_DELA,
	LOC_LIGHT_VILLAGE,
	LOC_WING_VILLAGE,
]
const BRIDGE_CITY_LOCATIONS: Array[String] = CITY_LOCATIONS

# 5 种跨大陆核心民生与基础商贸品（全部复用原版真实 UID）
const GOODS_BREAD: String = "food_0001"       # 黑面包（刚需口粮）
const GOODS_LINEN: String = "commodity_0007"  # 亚麻布（衣布 + 修篷）
const GOODS_WAX: String = "commodity_0004"    # 蜡块（防水封口 + 照明）
const GOODS_TIMBER: String = "commodity_0013" # 木材（修车 + 织机 + 建筑）
const GOODS_SALT: String = "commodity_0008"   # 盐（腌粮防腐 + 沙漠回程大宗）

const CORE_GOODS: Array[String] = [
	GOODS_BREAD,
	GOODS_LINEN,
	GOODS_WAX,
	GOODS_TIMBER,
	GOODS_SALT,
]
const PILOT_GOODS: Array[String] = CORE_GOODS

# 后台批发基准单价（整数德里，与原版 BSCommodityData / BSFoodData 价格比例一致）
const REF_PRICE: Dictionary = {
	GOODS_BREAD: 100,
	GOODS_LINEN: 160,
	GOODS_WAX: 100,
	GOODS_TIMBER: 100,
	GOODS_SALT: 150,
}

const GOODS_LABEL: Dictionary = {
	GOODS_BREAD: "黑面包",
	GOODS_LINEN: "亚麻布",
	GOODS_WAX: "蜡块",
	GOODS_TIMBER: "木材",
	GOODS_SALT: "盐",
}

const LOCATION_LABEL: Dictionary = {
	LOC_ALTALIS: "阿尔塔利斯",
	LOC_VERINDOR: "维林多尔",
	LOC_DELA: "德拉",
	LOC_KRISTALA: "克里斯塔拉",
	LOC_TELEN: "泰伦城",
	LOC_RANDAL: "兰达尔城",
	LOC_GIRSHA: "吉尔沙",
	LOC_IDORA: "伊多拉",
	LOC_LIGHT_VILLAGE: "光村",
	LOC_WING_VILLAGE: "翼村",
}

# 全大陆 39 村与 8 堡归属到对应市场枢纽节点（保证访问大陆任意角落都有真实区域市况）
const LOCATION_TO_NODE: Dictionary = {
	LOC_ALTALIS: LOC_ALTALIS,
	LOC_VERINDOR: LOC_VERINDOR,
	LOC_DELA: LOC_DELA,
	LOC_KRISTALA: LOC_KRISTALA,
	LOC_TELEN: LOC_TELEN,
	LOC_RANDAL: LOC_RANDAL,
	LOC_GIRSHA: LOC_GIRSHA,
	LOC_IDORA: LOC_IDORA,
	LOC_LIGHT_VILLAGE: LOC_LIGHT_VILLAGE,
	LOC_WING_VILLAGE: LOC_WING_VILLAGE,
	# 8 座城堡按地理归属至邻近大城枢纽
	"MWCastle0001": LOC_ALTALIS,
	"MWCastle0002": LOC_VERINDOR,
	"MWCastle0003": LOC_DELA,
	"MWCastle0004": LOC_KRISTALA,
	"MWCastle0005": LOC_TELEN,
	"MWCastle0006": LOC_RANDAL,
	"MWCastle0007": LOC_GIRSHA,
	"MWCastle0008": LOC_IDORA,
	# 39 座村庄归属（直属 + 城堡属村）
	"MWVillage0001": LOC_ALTALIS, "MWVillage0002": LOC_ALTALIS, "MWVillage0003": LOC_ALTALIS,
	"MWVillage0007": LOC_ALTALIS, "MWVillage0008": LOC_ALTALIS,
	"MWVillage0004": LOC_VERINDOR, "MWVillage0005": LOC_VERINDOR, "MWVillage0006": LOC_VERINDOR,
	"MWVillage0009": LOC_VERINDOR, "MWVillage0010": LOC_VERINDOR,
	"MWVillage0011": LOC_DELA, "MWVillage0014": LOC_DELA, "MWVillage0015": LOC_DELA,
	"MWVillage0016": LOC_KRISTALA, "MWVillage0017": LOC_KRISTALA,
	"MWVillage0018": LOC_KRISTALA, "MWVillage0019": LOC_KRISTALA, "MWVillage0020": LOC_KRISTALA,
	"MWVillage0021": LOC_TELEN, "MWVillage0022": LOC_TELEN,
	"MWVillage0023": LOC_TELEN, "MWVillage0024": LOC_TELEN, "MWVillage0025": LOC_TELEN,
	"MWVillage0026": LOC_RANDAL, "MWVillage0027": LOC_RANDAL,
	"MWVillage0028": LOC_RANDAL, "MWVillage0029": LOC_RANDAL, "MWVillage0030": LOC_RANDAL,
	"MWVillage0031": LOC_GIRSHA, "MWVillage0032": LOC_GIRSHA,
	"MWVillage0037": LOC_GIRSHA, "MWVillage0038": LOC_GIRSHA, "MWVillage0039": LOC_GIRSHA,
	"MWVillage0033": LOC_IDORA, "MWVillage0034": LOC_IDORA,
	"MWVillage0035": LOC_IDORA, "MWVillage0036": LOC_IDORA,
}

# 15 类纯数据主体 ID
const ACTOR_LIGHT_VILLAGE: String = "light_village"
const ACTOR_WING_VILLAGE: String = "wing_village"
const ACTOR_KRISTALA_HH: String = "kristala_hh"
const ACTOR_KRISTALA_DEPOT: String = "kristala_depot"
const ACTOR_DELA_HH: String = "dela_hh"
const ACTOR_ALTALIS_HH: String = "altalis_hh"
const ACTOR_VERINDOR_HH: String = "verindor_hh"
const ACTOR_TELEN_HH: String = "telen_hh"
const ACTOR_RANDAL_HH: String = "randal_hh"
const ACTOR_GIRSHA_HH: String = "girsha_hh"
const ACTOR_IDORA_HH: String = "idora_hh"
const ACTOR_BLUE_BANNER: String = "blue_banner"
const ACTOR_DELA_CARRIER: String = "dela_carrier"
const ACTOR_STEPPE_CARAVAN: String = "steppe_caravan"
const ACTOR_OASIS_GUILD: String = "oasis_guild"

const CARRIER_ACTORS: Array[String] = [
	ACTOR_BLUE_BANNER,
	ACTOR_DELA_CARRIER,
	ACTOR_STEPPE_CARAVAN,
	ACTOR_OASIS_GUILD,
]

const CARRIER_NAME: Dictionary = {
	ACTOR_BLUE_BANNER: "蓝旗商号",
	ACTOR_DELA_CARRIER: "德拉商队",
	ACTOR_STEPPE_CARAVAN: "草原驼队",
	ACTOR_OASIS_GUILD: "绿洲盐帮",
}

const CARRIER_HOME_CITY: Dictionary = {
	ACTOR_BLUE_BANNER: LOC_KRISTALA,
	ACTOR_DELA_CARRIER: LOC_DELA,
	ACTOR_STEPPE_CARAVAN: LOC_TELEN,
	ACTOR_OASIS_GUILD: LOC_IDORA,
}

# 各商号主要活动区域（形成真实分工与跨区接力，同时降低搜索复杂度）
const CARRIER_SERVED_NODES: Dictionary = {
	ACTOR_BLUE_BANNER: [LOC_KRISTALA, LOC_LIGHT_VILLAGE, LOC_WING_VILLAGE, LOC_DELA, LOC_VERINDOR, LOC_TELEN],
	ACTOR_DELA_CARRIER: [LOC_DELA, LOC_ALTALIS, LOC_VERINDOR, LOC_KRISTALA, LOC_LIGHT_VILLAGE, LOC_WING_VILLAGE],
	ACTOR_STEPPE_CARAVAN: [LOC_TELEN, LOC_RANDAL, LOC_KRISTALA, LOC_GIRSHA, LOC_IDORA],
	ACTOR_OASIS_GUILD: [LOC_IDORA, LOC_GIRSHA, LOC_RANDAL, LOC_TELEN, LOC_KRISTALA],
}

# 城市对应的主力居民/腹地主体
const NODE_PRIMARY_ACTOR: Dictionary = {
	LOC_ALTALIS: ACTOR_ALTALIS_HH,
	LOC_VERINDOR: ACTOR_VERINDOR_HH,
	LOC_DELA: ACTOR_DELA_HH,
	LOC_KRISTALA: ACTOR_KRISTALA_HH,
	LOC_TELEN: ACTOR_TELEN_HH,
	LOC_RANDAL: ACTOR_RANDAL_HH,
	LOC_GIRSHA: ACTOR_GIRSHA_HH,
	LOC_IDORA: ACTOR_IDORA_HH,
	LOC_LIGHT_VILLAGE: ACTOR_LIGHT_VILLAGE,
	LOC_WING_VILLAGE: ACTOR_WING_VILLAGE,
}

# 各城真实腹地特产（对齐 WSLocationData specialty_grocery：每城各有真实盈余与刚需短板）
const CITY_PRODUCTION_PROFILE: Dictionary = {
	LOC_ALTALIS:  {"primary": GOODS_BREAD,  "secondary": GOODS_LINEN,  "shortage": GOODS_SALT},
	LOC_VERINDOR: {"primary": GOODS_TIMBER, "secondary": GOODS_WAX,    "shortage": GOODS_LINEN},
	LOC_DELA:     {"primary": GOODS_LINEN,  "secondary": GOODS_BREAD,  "shortage": GOODS_WAX},
	LOC_KRISTALA: {"primary": GOODS_WAX,    "secondary": GOODS_BREAD,  "shortage": GOODS_LINEN},
	LOC_TELEN:    {"primary": GOODS_LINEN,  "secondary": GOODS_BREAD,  "shortage": GOODS_SALT},
	LOC_RANDAL:   {"primary": GOODS_TIMBER, "secondary": GOODS_WAX,    "shortage": GOODS_SALT},
	LOC_GIRSHA:   {"primary": GOODS_SALT,   "secondary": GOODS_WAX,    "shortage": GOODS_TIMBER},
	LOC_IDORA:    {"primary": GOODS_SALT,   "secondary": GOODS_WAX,    "shortage": GOODS_LINEN},
}

# 基于 .tscn 真实 trade_city_code_list 的邻城直连表
const CITY_NEIGHBORS: Dictionary = {
	LOC_ALTALIS:  [LOC_VERINDOR, LOC_DELA, LOC_KRISTALA],
	LOC_VERINDOR: [LOC_ALTALIS, LOC_DELA, LOC_KRISTALA],
	LOC_DELA:     [LOC_ALTALIS, LOC_VERINDOR, LOC_KRISTALA, LOC_LIGHT_VILLAGE],
	LOC_KRISTALA: [LOC_ALTALIS, LOC_VERINDOR, LOC_DELA, LOC_TELEN, LOC_RANDAL, LOC_LIGHT_VILLAGE, LOC_WING_VILLAGE],
	LOC_TELEN:    [LOC_KRISTALA, LOC_RANDAL, LOC_DELA, LOC_GIRSHA, LOC_IDORA],
	LOC_RANDAL:   [LOC_KRISTALA, LOC_TELEN, LOC_GIRSHA, LOC_IDORA],
	LOC_GIRSHA:   [LOC_TELEN, LOC_RANDAL, LOC_IDORA],
	LOC_IDORA:    [LOC_TELEN, LOC_RANDAL, LOC_GIRSHA],
	LOC_LIGHT_VILLAGE: [LOC_KRISTALA, LOC_DELA, LOC_WING_VILLAGE],
	LOC_WING_VILLAGE:  [LOC_KRISTALA, LOC_LIGHT_VILLAGE, LOC_DELA],
}

# 商队行程天数（相邻城/村 2 天，中等距离 3 天，跨东西大陆 4 天）
const ROUTE_DAYS: Dictionary = {
	LOC_LIGHT_VILLAGE: {LOC_KRISTALA: 2, LOC_WING_VILLAGE: 2, LOC_DELA: 2, LOC_VERINDOR: 3, LOC_ALTALIS: 3, LOC_TELEN: 3},
	LOC_WING_VILLAGE:  {LOC_KRISTALA: 2, LOC_LIGHT_VILLAGE: 2, LOC_DELA: 3, LOC_VERINDOR: 3, LOC_ALTALIS: 3, LOC_TELEN: 3},
	LOC_ALTALIS:  {LOC_VERINDOR: 2, LOC_DELA: 2, LOC_KRISTALA: 3, LOC_LIGHT_VILLAGE: 3, LOC_WING_VILLAGE: 3},
	LOC_VERINDOR: {LOC_ALTALIS: 2, LOC_DELA: 2, LOC_KRISTALA: 2, LOC_LIGHT_VILLAGE: 3, LOC_WING_VILLAGE: 3, LOC_TELEN: 3},
	LOC_DELA:     {LOC_ALTALIS: 2, LOC_VERINDOR: 2, LOC_KRISTALA: 2, LOC_LIGHT_VILLAGE: 2, LOC_WING_VILLAGE: 3, LOC_TELEN: 3},
	LOC_KRISTALA: {LOC_ALTALIS: 3, LOC_VERINDOR: 2, LOC_DELA: 2, LOC_LIGHT_VILLAGE: 2, LOC_WING_VILLAGE: 2, LOC_TELEN: 2, LOC_RANDAL: 2, LOC_GIRSHA: 3, LOC_IDORA: 4},
	LOC_TELEN:    {LOC_KRISTALA: 2, LOC_RANDAL: 2, LOC_GIRSHA: 2, LOC_IDORA: 3, LOC_DELA: 3},
	LOC_RANDAL:   {LOC_KRISTALA: 2, LOC_TELEN: 2, LOC_GIRSHA: 2, LOC_IDORA: 3},
	LOC_GIRSHA:   {LOC_TELEN: 2, LOC_RANDAL: 2, LOC_IDORA: 2, LOC_KRISTALA: 3},
	LOC_IDORA:    {LOC_GIRSHA: 2, LOC_TELEN: 3, LOC_RANDAL: 3, LOC_KRISTALA: 4},
}

# 节点常备库存目标（按商品区分）
const DEFAULT_CITY_TARGET_STOCK: Dictionary = {
	GOODS_BREAD: 6,
	GOODS_LINEN: 5,
	GOODS_WAX: 5,
	GOODS_TIMBER: 5,
	GOODS_SALT: 4,
}

const VILLAGE_LIGHT_TARGET_STOCK: Dictionary = {
	GOODS_BREAD: 6,
	GOODS_LINEN: 6,
	GOODS_WAX: 2,
	GOODS_TIMBER: 2,
	GOODS_SALT: 2,
}

const VILLAGE_WING_TARGET_STOCK: Dictionary = {
	GOODS_BREAD: 3,
	GOODS_LINEN: 2,
	GOODS_WAX: 6,
	GOODS_TIMBER: 6,
	GOODS_SALT: 2,
}

# 三层需求与工资/磨损/替代收益参数（全部整数，严格守恒）
const HH_SAFETY_CASH: int = 240
const HH_KRISTALA_SAFETY_CASH: int = 240
const HH_DELA_SAFETY_CASH: int = 240
const VILLAGE_SAFETY_CASH: int = 160
const DEPOT_SAFETY_CASH: int = 180

const CARRIER_CAPACITY: int = 4
const CARRIER_SAFETY_CASH: int = 260
const CARRIER_MIN_UNIT_MARGIN_LOCAL: int = 8
const CARRIER_MIN_UNIT_MARGIN_LONG: int = 12

const PORTER_WAGE_PER_UNIT_SHORT: int = 12
const PORTER_WAGE_PER_UNIT_LONG: int = 16
const CART_WEAR_PER_TRIP: int = 18
const CART_REPAIR_TRIGGER_WEAR: int = 54
const CART_REPAIR_FEE: int = 140
const DEPOT_JOB_WORKER_WAGE: int = 85
const TOWN_CARTING_SERVICE_FEE: int = 70
const LOOM_REPAIR_SERVICE_FEE: int = 55
const VILLAGE_CRAFT_SERVICE_FEE: int = 75
const WING_TOOL_REPAIR_FEE: int = 55
const REGIONAL_UPKEEP_FEE: int = 60

# 玩家替代收益（垫资周转）参数：真掏钱、3 天后从商号真实钱包原额奉还、零印钱
const PLAYER_ADVANCE_AMOUNT: int = 120
const PLAYER_ADVANCE_REPAY_DAYS: int = 3
const BUYOUT_DISCOUNT_PCT: int = 78

# 静态货源表与本地买方表（零每日热循环数组分配）
const ROUTE_SOURCES: Array = [
	{"actor": ACTOR_LIGHT_VILLAGE, "loc": LOC_LIGHT_VILLAGE, "goods": [GOODS_LINEN, GOODS_BREAD], "keep": 2},
	{"actor": ACTOR_WING_VILLAGE, "loc": LOC_WING_VILLAGE, "goods": [GOODS_WAX, GOODS_TIMBER], "keep": 1},
	{"actor": ACTOR_ALTALIS_HH, "loc": LOC_ALTALIS, "goods": [GOODS_BREAD, GOODS_LINEN], "keep": 4},
	{"actor": ACTOR_VERINDOR_HH, "loc": LOC_VERINDOR, "goods": [GOODS_TIMBER, GOODS_WAX], "keep": 3},
	{"actor": ACTOR_DELA_HH, "loc": LOC_DELA, "goods": [GOODS_LINEN, GOODS_BREAD], "keep": 4},
	{"actor": ACTOR_TELEN_HH, "loc": LOC_TELEN, "goods": [GOODS_LINEN, GOODS_BREAD], "keep": 4},
	{"actor": ACTOR_RANDAL_HH, "loc": LOC_RANDAL, "goods": [GOODS_TIMBER, GOODS_WAX], "keep": 3},
	{"actor": ACTOR_GIRSHA_HH, "loc": LOC_GIRSHA, "goods": [GOODS_SALT, GOODS_WAX], "keep": 3},
	{"actor": ACTOR_IDORA_HH, "loc": LOC_IDORA, "goods": [GOODS_SALT, GOODS_WAX], "keep": 3},
]

const LOCAL_BUYERS_KRISTALA_CRAFT: Array[String] = [ACTOR_KRISTALA_DEPOT, ACTOR_KRISTALA_HH]
const LOCAL_BUYERS_KRISTALA_FOOD: Array[String] = [ACTOR_KRISTALA_HH]
const LOCAL_BUYERS_LIGHT: Array[String] = [ACTOR_LIGHT_VILLAGE]
const LOCAL_BUYERS_WING: Array[String] = [ACTOR_WING_VILLAGE]
const LOCAL_BUYERS_SINGLE: Dictionary = {
	LOC_ALTALIS: [ACTOR_ALTALIS_HH],
	LOC_VERINDOR: [ACTOR_VERINDOR_HH],
	LOC_DELA: [ACTOR_DELA_HH],
	LOC_TELEN: [ACTOR_TELEN_HH],
	LOC_RANDAL: [ACTOR_RANDAL_HH],
	LOC_GIRSHA: [ACTOR_GIRSHA_HH],
	LOC_IDORA: [ACTOR_IDORA_HH],
}
