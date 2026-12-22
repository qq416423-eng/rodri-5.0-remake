# 经营支柱 v3.1 第一阶段：后台市场经济循环常量（Phase 0/1）
#
# 规则：
#   - 独立版本号 SCHEMA_VERSION = 1，绝不触碰 M4 trade2_version 或 M1 ledger version
#   - 全部价格压力与资金账目均用整数（基点 bp、整数德里、整数件数），防止浮点漂移
#   - 试点锚点沿用 v3.1：克里斯塔拉（MWCity0004）+ 光村（MWVillage0013）+ 翼村（MWVillage0012）+ 德拉（MWCity0003）
class_name EconomyMarketBgConstants
extends RefCounted

# 特性开关与存档键（关闭后停止后台演进，价格压力回退 1.0，已结算数据完整保留）
const FEATURE_ENABLED: bool = true
const DATA_KEY: String = "market_bg"
const SCHEMA_VERSION: int = 1
const PILOT_REGION_ID: String = "kristala_river"

# 跳天补算单次最大步进天数（防止长途休整/异常大跳天卡顿手机端）
const MAX_CATCHUP_DAYS: int = 30

# 价格压力基点边界：10000 = 1.00x，硬限 [0.75x, 1.35x]
const BP_ONE: int = 10000
const PRICE_BP_MIN: int = 7500
const PRICE_BP_MAX: int = 13500
const PRICE_BP_MAX_DAILY_STEP: int = 350

# Phase 1 桥接到原版杂货铺/行情的受控修正区间 [0.80x, 1.30x]
const BRIDGE_RATIO_MIN: float = 0.80
const BRIDGE_RATIO_MAX: float = 1.30

# 传闻环形缓冲区与活跃机会上限（防止存档体积增长）
const MAX_RUMOR_RING: int = 8
const MAX_ACTIVE_OFFERS: int = 4
const OFFER_TTL_DAYS: int = 5

# 试点 4 地点（保留 v3.1 叙事锚点 + 邻城德拉对照）
const LOC_KRISTALA: String = "MWCity0004"
const LOC_DELA: String = "MWCity0003"
const LOC_LIGHT_VILLAGE: String = "MWVillage0013"
const LOC_WING_VILLAGE: String = "MWVillage0012"

const PILOT_LOCATIONS: Array[String] = [
	LOC_KRISTALA,
	LOC_DELA,
	LOC_LIGHT_VILLAGE,
	LOC_WING_VILLAGE,
]

# Phase 1 对原版杂货铺行情做只读映射的城市（村庄无大城杂货铺，不覆盖）
const BRIDGE_CITY_LOCATIONS: Array[String] = [
	LOC_KRISTALA,
	LOC_DELA,
]

# 试点 4 种核心商品（均复用原版 BSFoodData / BSCommodityData 真实 UID）
const GOODS_BREAD: String = "food_0001"      # 黑面包（口粮刚需）
const GOODS_LINEN: String = "commodity_0007" # 亚麻布（衣布 + 修篷刚需）
const GOODS_WAX: String = "commodity_0004"   # 蜡块（防水封口 + 照明）
const GOODS_TIMBER: String = "commodity_0013"# 木材（织机与车架维修耗材）

const PILOT_GOODS: Array[String] = [
	GOODS_BREAD,
	GOODS_LINEN,
	GOODS_WAX,
	GOODS_TIMBER,
]

# 后台批发基准单价（整数德里，按原版基础价比例定标：亚麻布 1.6x，蜡/木/面包 1.0x）
const REF_PRICE: Dictionary = {
	GOODS_BREAD: 100,
	GOODS_LINEN: 160,
	GOODS_WAX: 100,
	GOODS_TIMBER: 100,
}

# 商品短名（用于 12~13 岁玩家一眼看懂的一句话传闻）
const GOODS_LABEL: Dictionary = {
	GOODS_BREAD: "黑面包",
	GOODS_LINEN: "亚麻布",
	GOODS_WAX: "蜡块",
	GOODS_TIMBER: "木材",
}

const LOCATION_LABEL: Dictionary = {
	LOC_KRISTALA: "克里斯塔拉",
	LOC_DELA: "德拉",
	LOC_LIGHT_VILLAGE: "光村",
	LOC_WING_VILLAGE: "翼村",
}

# 试点 7 类主体 ID（全为纯数据账户，零额外场景节点）
const ACTOR_LIGHT_VILLAGE: String = "light_village"
const ACTOR_WING_VILLAGE: String = "wing_village"
const ACTOR_KRISTALA_HH: String = "kristala_hh"
const ACTOR_KRISTALA_DEPOT: String = "kristala_depot"
const ACTOR_DELA_HH: String = "dela_hh"
const ACTOR_BLUE_BANNER: String = "blue_banner"
const ACTOR_DELA_CARRIER: String = "dela_carrier"

const ALL_ACTORS: Array[String] = [
	ACTOR_LIGHT_VILLAGE,
	ACTOR_WING_VILLAGE,
	ACTOR_KRISTALA_HH,
	ACTOR_KRISTALA_DEPOT,
	ACTOR_DELA_HH,
	ACTOR_BLUE_BANNER,
	ACTOR_DELA_CARRIER,
]

const CARRIER_ACTORS: Array[String] = [
	ACTOR_BLUE_BANNER,
	ACTOR_DELA_CARRIER,
]

# 地点间商队行程天数（整数天，嵌套字典避免热循环里拼接字符串）
const ROUTE_DAYS: Dictionary = {
	LOC_LIGHT_VILLAGE: {LOC_KRISTALA: 2, LOC_WING_VILLAGE: 2, LOC_DELA: 2},
	LOC_WING_VILLAGE: {LOC_KRISTALA: 2, LOC_LIGHT_VILLAGE: 2, LOC_DELA: 3},
	LOC_KRISTALA: {LOC_LIGHT_VILLAGE: 2, LOC_WING_VILLAGE: 2, LOC_DELA: 3},
	LOC_DELA: {LOC_LIGHT_VILLAGE: 2, LOC_WING_VILLAGE: 3, LOC_KRISTALA: 3},
}

# 节点期望常备库存（用于计算供需价格压力）
const NODE_TARGET_STOCK: Dictionary = {
	LOC_KRISTALA: {
		GOODS_BREAD: 6,
		GOODS_LINEN: 5,
		GOODS_WAX: 5,
		GOODS_TIMBER: 4,
	},
	LOC_DELA: {
		GOODS_BREAD: 6,
		GOODS_LINEN: 5,
		GOODS_WAX: 4,
		GOODS_TIMBER: 5,
	},
	LOC_LIGHT_VILLAGE: {
		GOODS_BREAD: 6,
		GOODS_LINEN: 6,
		GOODS_WAX: 2,
		GOODS_TIMBER: 2,
	},
	LOC_WING_VILLAGE: {
		GOODS_BREAD: 3,
		GOODS_LINEN: 2,
		GOODS_WAX: 6,
		GOODS_TIMBER: 6,
	},
}

# 三层需求与工资/磨损参数（全部整数）
const HH_KRISTALA_SAFETY_CASH: int = 240
const HH_DELA_SAFETY_CASH: int = 240
const VILLAGE_SAFETY_CASH: int = 160
const DEPOT_SAFETY_CASH: int = 180

const CARRIER_CAPACITY_BLUE: int = 4
const CARRIER_CAPACITY_DELA: int = 4
const CARRIER_SAFETY_CASH_BLUE: int = 260
const CARRIER_SAFETY_CASH_DELA: int = 300
const CARRIER_MIN_UNIT_MARGIN_BLUE: int = 8
const CARRIER_MIN_UNIT_MARGIN_DELA: int = 14

# 搬运工钱 / 维修工钱 / 车轴与织机维修费（全部流向真实主体钱包，零销毁、零印钱）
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
const DELA_GUILD_UPKEEP_FEE: int = 60

# 静态货源表与本地买方表（避免每日仿真内重复构造临时数组）
const ROUTE_SOURCES: Array = [
	{"actor": ACTOR_LIGHT_VILLAGE, "loc": LOC_LIGHT_VILLAGE, "goods": [GOODS_LINEN, GOODS_BREAD], "keep": 2},
	{"actor": ACTOR_WING_VILLAGE, "loc": LOC_WING_VILLAGE, "goods": [GOODS_WAX, GOODS_TIMBER], "keep": 1},
	{"actor": ACTOR_DELA_HH, "loc": LOC_DELA, "goods": [GOODS_BREAD, GOODS_TIMBER], "keep": 4},
]

const LOCAL_BUYERS_KRISTALA_CRAFT: Array[String] = [ACTOR_KRISTALA_DEPOT, ACTOR_KRISTALA_HH]
const LOCAL_BUYERS_KRISTALA_FOOD: Array[String] = [ACTOR_KRISTALA_HH]
const LOCAL_BUYERS_DELA: Array[String] = [ACTOR_DELA_HH]
const LOCAL_BUYERS_LIGHT: Array[String] = [ACTOR_LIGHT_VILLAGE]
const LOCAL_BUYERS_WING: Array[String] = [ACTOR_WING_VILLAGE]

