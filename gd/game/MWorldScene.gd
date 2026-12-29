@tool
class_name MWorldScene extends Node2D
const _ECON_PARTNER_UTILS = preload("res://gd/util/EconomyPartnershipUtils.gd")
const _ECON_PURCHASE_UTILS = preload("res://gd/util/EconomyLocalPurchaseUtils.gd")

# 性能(第十一轮): 设施工人军饷脚本预加载。原来每天在天亮链里 load() 一次,
# 第一次要 71~77 毫秒(当天首次解析编译该脚本), 直接压在天亮帧上。
const MOD_WAGE_SYSTEM_SCRIPT = preload("res://gd/game/mwBuild/specialBuild/ModWageSystem.gd")
# 军饷结算对象: 只建一次并复用。挂在世界场景节点上, 离开世界随之销毁, 不跨存档残留。
var _mod_wage_system_obj = null

@onready var team_root_node = $ObjectRoot / TeamRoot
@onready var common_camera_node = $CommonCamera as CommonCamera
@onready var team_manage_interface_node = $CanvasLayer / InterfaceRoot / TeamManageInterface
@onready var city_root_node = $ObjectRoot / MapObjectRoot / CityRoot
@onready var button_root_node = $CanvasLayer / ButtonRoot
@onready var location_enter_interface_node = $CanvasLayer / InterfaceRoot / LocationEnterInterface as LocationEnterInterface
@onready var goods_exchange_interface_node = $CanvasLayer / InterfaceRoot / GoodsExchangeInterface as GoodsExchangeInterface
@onready var recruit_interface_node = $CanvasLayer / InterfaceRoot / RecruitInterface as RecruitInterface
@onready var dialogue_interface_node = $CanvasLayer / InterfaceRoot / DialogueInterface as DialogueInterface
@onready var village_root_node = $ObjectRoot / MapObjectRoot / VillageRoot
@onready var click_effect_node = preload("res://tscn/game/effect/ClickEffect.tscn")
@onready var click_effect_root_node = $ClickEffectRoot
@onready var module_root_node = $CanvasLayer / ModuleRoot
@onready var mw_clock_and_day_light_controller_node: MWClockAndDayLightController = $CanvasLayer / ModuleRoot / MWClockAndDayLightController
@onready var animation_player_node = $AnimationPlayer
@onready var items_interface_node = $CanvasLayer / InterfaceRoot / ItemsInterface as GoodsExchangeInterface
@onready var upgrade_icon_node = $CanvasLayer / ButtonRoot / RBSpace / HBoxContainer / TeamMenuButton / UpgradeIcon as UpgradeIcon
@onready var m_world_left_info_area_node = $CanvasLayer / ModuleRoot / MWorldLeftInfoArea as MWorldLeftInfoArea
@onready var castle_root_node = $ObjectRoot / MapObjectRoot / CastleRoot
@onready var canvas_layer_node = $CanvasLayer

@onready var wild_soldier_generate_area_root_node = $ObjectRoot / WildSoldierGenerateAreaRoot

@onready var view_func_root_node = $CanvasLayer / InterfaceRoot / ViewFuncRoot
@onready var bird_root_node = $ObjectRoot / MapObjectRoot / BirdRoot
@onready var m_cloud_root_node = $ObjectRoot / MapObjectRoot / MCloudRoot
@onready var mw_top_box_node = $CanvasLayer / ModuleRoot / MWTopBox
@onready var mwb_rain_root_node = $MapRoot / MWBRainRoot
@onready var m_world_main_menu_node: MWorldMainMenu = $CanvasLayer / InterfaceRoot / MWorldMainMenu
@onready var weather_executor_node: WeatherExecutor = $WeatherExecutor
@onready var input_area_node: InputArea = $InputArea
@onready var player_path_line_node: Line2D = $PlayerPathLine
@onready var settings_interface_node: SettingsInterface = $CanvasLayer / InterfaceRoot / SettingsInterface
@onready var game_info_button_node: CommonButton = $CanvasLayer / ButtonRoot / RBSpace / HBoxContainer / GameInfoButton
@onready var team_info_button_node: CommonButton = $CanvasLayer / ButtonRoot / RBSpace / HBoxContainer / TeamInfoButton
@onready var team_menu_button_node: CommonButton = $CanvasLayer / ButtonRoot / RBSpace / HBoxContainer / TeamMenuButton
@onready var items_button_node: CommonButton = $CanvasLayer / ButtonRoot / RBSpace / HBoxContainer / ItemsButton
@onready var main_menu_button_node: CommonButton = $CanvasLayer / ButtonRoot / RTSpace / MainMenuButton
@onready var tip_node: Tip = $CanvasLayer / ModuleRoot / Tip
@onready var special_build_interface_node: SpecialBuildInterface = $CanvasLayer / InterfaceRoot / SpecialBuildInterface
@onready var special_location_root_node: Node2D = $ObjectRoot / MapObjectRoot / SpecialLocationRoot
@onready var team_exchange_interface_node: TeamExchangeInterface = $CanvasLayer / InterfaceRoot / TeamExchangeInterface
@onready var warehouse_interface_node: WarehouseInterface = $CanvasLayer / InterfaceRoot / WarehouseInterface
@onready var soldier_info_interface_node: SoldierInfoInterface = $CanvasLayer / InterfaceRoot / SoldierInfoInterface

# MOD: 村庄铁匠对话/锻造界面
var mod_forge_interface_node: Control = null
var _mod_blacksmith_dialogue_active: bool = false
var _mod_current_forge_type: String = ""
var _mod_current_dialogue_name: String = ""
var _mod_current_npc_name: String = ""
var _mod_current_is_quartermaster: bool = false
var mod_equip_distribute_node: Control = null
# MOD: 监狱俘虏管理界面
var mod_prison_interface_node: Control = null
# MOD: 铸钱厂界面节点 (铸钱厂卡片点击后打开)
var mod_mint_interface_node: Control = null
# MOD: 骰子赌局界面节点
var mod_dice_gamble_interface_node: Control = null
# 经营支柱 2a: 进据点时该不该弹「佣兵队长」（到期前 10 天）
var _econ_captain_talk_contract_id: String = ""
var _mod_gambler_dialogue_active: bool = false
# CARD-B: 牌局入口 — 酒馆牌局(二十一点/比大小/炸金花)界面节点与对话活跃标记
var tavern_card_game_interface_node: Control = null
var _tavern_card_dialogue_active: bool = false
# MOD: 赌物人(猜装备价格)界面节点
# 注意: 赌物人的对话模板在 gd/game/dialogue/ModAppraiserDialogue.gd 里,
# 这里只保留"界面节点"本身(它是本场景的子节点, 天然属于 MWorldScene)
var mod_appraiser_gamble_interface_node: Control = null
# MOD: 台风随机事件状态变量
var _mod_typhoon_active: bool = false
var _mod_typhoon_end_day: float = -1.0
var _mod_typhoon_prev_weather: int = 0
# MOD: 玩家所在区域标志 (传送时设置, 不依赖坐标判断)
var _mod_player_on_island: bool = false
# 台风系统: 每天固定9.5%概率触发(非台风期), 每次持续2天
const MOD_TYPHOON_DAILY_CHANCE: float = 0.095      # 每天触发台风概率
const MOD_TYPHOON_DURATION_DAYS: float = 2.0       # 单次台风持续2天
# MOD: 伐木场经营系统状态
var _mod_lumber_mill_dialogue_active: bool = false  # 伐木场对话进行中
var _mod_lumber_mill_owned: bool = false  # 是否拥有(购买)伐木场
var _mod_lumber_mill_rent_end_day: float = -1.0  # 租用到期天数(-1=未租用)
var _mod_lumber_mill_capacity: int = 0  # 当前容量上限(30/80/150/220/300)
var _mod_lumber_mill_workers: Array = []  # 工人列表, 每个元素是soldier_json或prisoner_json的字典
var _mod_lumber_mill_food: Array = []  # 粮库食物列表, 格式同player_goods: [{"item":{"uid":"food_0001"},"count":50}, ...]
var _mod_lumber_mill_wood: float = 0.0  # 木材存量(浮点累加, 取出时取整)
var _mod_lumber_mill_food_depleted: bool = false  # 粮食是否耗尽(上日状态)
var _mod_lumber_mill_prisoners_out: int = 0  # [已废弃] 旧版假俘虏计数器, 保留用于旧存档迁移
var _mod_lumber_mill_manage_context: String = ""  # 当前管理子菜单上下文: "workers" / "food" (用于"返回管理"路由)
# MOD: 伐木场经营限制系统状态 (v2)
var _mod_lumber_mill_forest_stock: float = 7000.0  # 林木蓄积量 (满量7000, 对应岛上700棵树, 每日恢复当前1%且保底70)
var _mod_lumber_mill_tool_durability: float = 100.0  # 工具耐久 (0-100, 每日损耗5, 统一管理全员同步)
var _mod_lumber_mill_morale: float = 50.0  # 工人士气 (0-100, 初始50, 由粮食品质驱动)
const MOD_LUMBER_MILL_FOREST_MAX: float = 7000.0  # 蓄积量上限常量
# MOD修复: 林木每日恢复量 = 当前蓄积×1%, 但保底"满量的1%(70)"
# 原BUG: 恢复量纯按当前蓄积比例计算, 蓄积被砍到0后每天恢复0, 树林永久无法恢复
const MOD_LUMBER_MILL_FOREST_RECOVER_RATIO: float = 0.01  # 每日恢复当前蓄积的1%
const MOD_LUMBER_MILL_FOREST_REGEN_MIN: float = 70.0      # 每日保底恢复量(=满量7000的1%)
# MOD v15: 镇压机制 — 对称点数 + 按比例抵扣
# 士兵有「镇压值」, 俘虏有「被镇压值」, 两者用同一张星级点数表:
#   1星=1, 2星=2, 3星=3, 4星=5, 5星=8
# 镇压比 = 有效镇压值 ÷ 被镇压值 (钳0~100%), 直接按比例抵扣俘虏逃跑率:
#   镇压7/10 → 抵扣70%逃跑率; 镇压10/10 → 抵扣100%, 俘虏完全不逃
#   即: 逃跑率 = 基础率 × (1 - 镇压比), 每1点镇压值抵扣对应比例
# 例: 10个1星俘被镇压值=10, 派7个1星兵(7点) → 逃跑率2%→0.6%; 派满10点 → 不逃
# 缺粮时镇压值减半, 抵扣比例随之减半
const MOD_LUMBER_MILL_INTIM_STRONG: float = 0.5  # 界面配色阈值(镇压比≥50%黄色, ≥100%绿色), 不参与判定
const MOD_LUMBER_MILL_INTIM_FULL: float = 1.0  # 满额镇压线(镇压值=被镇压值, 抵扣100%)
# MOD v10: 向导机制 — 按比例平衡+玩家友好: 引路需求与总人数成正比, 每20人只需1名
# 4/5星战斗单位可转为向导; 向导占工人位但不产木材
# 需求向导数 = ceil(总人数÷20), 覆盖率 = 向导数÷需求数
# 俘虏走失率 = 基础2% × (1 - 0.95×覆盖率), 下限0.1%; 台风在此基础上×5(上限10%)
# 例: 40人需2导 / 100人需5导 / 300人满编也只需15导(上限30绰绰有余)
# 注: 向导只降低俘虏(被收服单位)的走失率; 士兵走失本就回队伍, 无实际损失
const MOD_LUMBER_MILL_GUIDE_MAX: int = 30  # 向导数量上限
const MOD_LUMBER_MILL_GUIDE_COVER_PER: int = 20  # 每名向导庇护的工人数(引路需求=总人数÷20)
const MOD_LUMBER_MILL_GUIDE_COVER_EFFECT: float = 0.95  # 满覆盖率时的走失减免幅度(2%→0.1%)
const MOD_LUMBER_MILL_LOST_RATE_FLOOR: float = 0.001  # 俘虏走失率下限(0.1%, 向导无法完全归零)
# MOD: 伐木场经营面板节点 (作为SpecialBuildInterface子节点)
var mod_lumber_mill_interface_node: Control = null
var mod_mine_interface_node: Control = null  # 采矿场界面节点
# MOD: 采矿场经营系统状态
var _mod_mine_dialogue_active: bool = false  # 采矿场对话进行中
var _mod_mine_owned: bool = false  # 是否拥有(购买)采矿场
var _mod_mine_rent_end_day: float = -1.0  # 租用到期天数(-1=未租用)
var _mod_mine_capacity: int = 0  # 当前容量上限(30/80/150/220/300)
var _mod_mine_workers: Array = []  # 工人列表, 每个元素是soldier_json或prisoner_json的字典
var _mod_mine_food: Array = []  # 粮库食物列表, 格式同player_goods
var _mod_mine_food_total: int = 0  # 粮库食物总量(缓存, 由get_food_total刷新)
var _mod_mine_food_depleted: bool = false  # 粮食是否耗尽(上日状态)
var _mod_mine_prisoners_out: int = 0  # [已废弃] 旧版假俘虏计数器, 保留用于旧存档迁移
var _mod_mine_manage_context: String = ""  # 当前管理子菜单上下文: "workers" / "food"
var _mod_mine_tool_durability: float = 100.0  # 工具耐久 (0-100, 每日损耗5)
var _mod_mine_morale: float = 50.0  # 工人士气 (0-100, 初始50)
var _mod_mine_ore_stock: Dictionary = {"copper": 0.0, "iron": 0.0, "silver": 0.0}  # 铜铁银三种矿石存量(浮点累加, 取出时取整)
var _mod_mine_vein_stock: float = 5000.0  # 当前层矿脉储量 (每层5000, 不恢复, 耗尽需加深)
const MOD_MINE_VEIN_MAX: float = 5000.0  # 每层矿脉储量上限
var _mod_mine_depth: int = 1  # 矿井深度 (可无限加深, 每层5000储量, 影响矿难/积水/支撑消耗)
var _mod_mine_timber_support: float = 100.0  # 木材支撑储量0-100 (满100矿难概率-2%)
var _mod_mine_water_level: float = 0.0  # 积水量0-100 (>=80停工)
# MOD修复: 每日结算防重入保护 — 防止信号重复触发导致一天内多次结算
var _mod_last_lm_settlement_day: int = -1
var _mod_last_mine_settlement_day: int = -1
# MOD修复: 林木再生独立防重入 — 再生被提到每日链最前面执行, 需自行防重复
var _mod_last_lm_regen_day: int = -1
# 矿石物品UID (铜铁银三种, 深度越深产出越贵的矿)
# MOD修复: 原映射写反了(commodity_0001=铁矿石, commodity_0002=铜矿石), 现已纠正
const MOD_MINE_ORE_COPPER_UID: String = "commodity_0002"  # 铜矿石
const MOD_MINE_ORE_IRON_UID: String = "commodity_0001"  # 铁矿石
const MOD_MINE_ORE_SILVER_UID: String = "commodity_0003"  # 银矿
# ===================== MOD v26: 铸钱厂经营数据(我的世界熔炉模型) =====================
# 每槽独立: [+矿][+木]从背包直投 → 自动烧(1天10矿,1天1木) → [取]拿钱; 随加随取
# v32: 铸钱厂数据改为"每村独立" — 上面这些变量是"当前绑定村庄"的工作副本
# _mod_mint_loc_data: loc_code -> {slots, today_income, total_income, last_day, legacy_ore, legacy_wood}
var _mint_contract: Dictionary = {}
const Mint = preload("res://gd/util/EconomyMintMarket.gd")
var _mod_mint_loc_data: Dictionary = {}
var _mod_mint_current_loc: String = ""     # 当前已绑定(打开面板)的村庄code, ""=未绑定
var _mod_mint_today_income: int = 0       # 今日铸币收入
var _mod_mint_total_income: int = 0       # 累计铸币收入
var _mod_mint_slots: Array = []           # 熔炼槽列表, 每槽 {ore, ingot, wood, out_ingot, money}
var _mod_last_mint_settlement_day: int = -1  # 每日结算防重入
# v26迁移: 旧版厂仓剩余原料(载入时折不进槽的部分, 下次开面板退回背包)
var _mod_mint_legacy_ore: int = 0
var _mod_mint_legacy_wood: int = 0
const MOD_MINT_COPPER_UID: String = "commodity_0002"   # 铜矿石
const MOD_MINT_INGOT_UID: String = "commodity_0033"    # 铜锭(中间产物, 可出售或回炉铸钱)
const MOD_MINT_WOOD_UID: String = "commodity_0013"     # 木材(普通木材)
const MOD_MINT_SLOT_COUNT: int = 2          # v30: 固定2个熔炼槽(不论星级/大小/数量)
const MOD_MINT_INPUT_CAP_BASE: int = 60     # v32: 白框兜底容量60(=原15×4), 实际容量由建筑value配置(升星扩容)
# MOD: 拍卖行禁售名单 (角色专属装备不进入拍卖池, 生成时排除 + 读取时过滤)
const MOD_AUCTION_EXCLUDED_UIDS: Array = [
    "oh_sword_0034",
    # 昙的武器 (LordHeroData基础配置 + override实际生效)
    "oh_sword_0013", "oh_sword_0024",
    # 江的装备 (散华太刀 / 紫阳花大袖 / 紫阳花大铠 / 樱花木屐)
    "th_blunt_0007", "shoulder_0074", "armour_0108", "shoe_0086",
    # 征伐骑士BOSS (mod_boss_conquest_knight) 全套装备
    "armour_0105", "helmet_0132", "shoe_0084", "shoulder_0072",
    "th_blunt_0006", "oh_shield_0037", "horse_0001",
    # 教廷高级骑士 (regular_soldier_0053) 全套装备
    "armour_0106", "helmet_0133", "shoe_0024", "shoulder_0020",
    "oh_lance_0016", "oh_sword_0012", "oh_shield_0011", "harmour_0001",
    # 教廷高级步兵 (regular_soldier_0054) 全套装备
    "armour_0107", "helmet_0134", "shoe_0085", "shoulder_0073",
    "oh_throw_0003", "oh_sword_0026", "oh_shield_0016",
]
# MOD: 拍卖行状态 (大界面模式: SpecialBuildInterface + 对话驱动)
var _mod_auction_active: bool = false             # 是否在拍卖行界面中
var _mod_auction_current_level: int = 0             # 0=入口, 1=低级, 2=中级, 3=高级
var _mod_auction_ticket_high: bool = false          # 高级入场券 (停留斯卡城期间有效)
var _mod_auction_ticket_mid: bool = false           # 中级入场券
var _mod_auction_ticket_low: bool = false           # 低级入场券
var _mod_auction_dialogue_active: bool = false     # 拍卖行对话进行中
# 竞拍状态
var _mod_auction_current_item_idx: int = -1          # 当前选中的拍卖品索引
var _mod_auction_bid_round: int = 0                  # 当前出价总轮次计数 (无上限)
var _mod_auction_current_bid: int = 0               # 当前出价金额
# 竞拍氛围状态 (营造多人竞拍感)
var _mod_auction_bidders: Array = []                 # 本次拍卖会的4位竞拍者名字
var _mod_auction_last_bidder_text: String = ""       # 上次NPC加价时竞拍者叫价文本(供出价对话展示)
var _mod_auction_last_host_text: String = ""         # 上次NPC加价时主持人解说文本(供出价对话展示)
var _mod_auction_opening_shown: bool = false         # 本次拍卖会开场白是否已展示
# 新机制状态 (动态加价概率 + 等待机制)
var _mod_auction_wait_round: int = 0                 # 连续等待轮次 (用于3轮流拍判定)
var _mod_auction_item_value: int = 0                 # 当前拍品的估价 (基础价*1.2, 用于NPC加价概率)
var _mod_auction_bidder_budgets: Array = []          # 4位竞拍者的预算上限 (估价的80%-150%随机)
var _mod_auction_list_page: int = 0                  # 拍卖品列表当前页码 (分页显示, 防止选项溢出屏幕)
var _mod_auction_last_bidder_is_player: bool = false  # 当前最高出价者是否是玩家 (修复: 玩家等待时不应被强制拍下)
# 拍卖会周期状态 (15天一次, 持续3天)
var _mod_auction_next_start_day: float = -1.0        # 下次拍卖会开始的天数
var _mod_auction_end_day: float = -1.0               # 当前拍卖会结束的天数
var _mod_auction_is_active: bool = false             # 拍卖会是否正在举办

# 拍卖行图标路径 (CTEX格式, 从PNG转换而来)
const MOD_AUCTION_ICON_PATH = "res://resource/icon/locationButtonIcon/auction_icon.png"

func _mod_customize_auction_button() -> void:
    # 仅对斯卡城生效
    if GlobalTempData.current_location_code != ISLAND_CITY_CODE:
        return
    if not is_instance_valid(location_enter_interface_node):
        return
    var _planform = location_enter_interface_node.current_node
    if not is_instance_valid(_planform):
        return
    var _card_list = _planform.location_card_list_node
    if not is_instance_valid(_card_list):
        return
    var _h_box = _card_list.h_box_container_node
    if not is_instance_valid(_h_box):
        return
    # 加载CTEX图标
    var _icon_tex = load(MOD_AUCTION_ICON_PATH)
    # 遍历所有按钮, 找到Tavern类型的, 替换为拍卖行
    for _card in _h_box.get_children():
        if _card is LocationCard and _card.type == LocationConstants.CITY_LOCATION_TYPE_ENUM.TAVERN:
            # 替换图标
            if _icon_tex != null:
                _card.small_icon_node.texture = _icon_tex
            # 替换文字
            _card.button_name = "拍卖行"
            CommonUtils.set_text(_card.title_node, "拍卖行")
            print("[MapMod] Tavern按钮已替换为拍卖行按钮")
            break

# ==================== 拍卖行: 大界面 + 对话驱动 (无NPC卡片) ====================
# 实现思路:
#   1. 入口: 用SpecialBuildInterface空参数init("", "", "")打开(只有背景, 无招募按钮)
#   2. 界面打开后立即用dialogue_interface_node弹出拍卖师对话
#   3. 整个拍卖流程通过对话系统驱动(不依赖NPC卡片):
#      入口对话(3等级选项) → 入场券对话(支付方式) → 拍卖品列表对话 → 出价对话
#   4. 离开斯卡城时重置入场券状态

# 入场券金币配置: 1=低级, 2=中级, 3=高级
const MOD_AUCTION_TICKET_GOLD: Dictionary = {1: 5000, 2: 12000, 3: 22000}
# 入场券装备数量配置: 低级无需装备, 中级3件, 高级2件
const MOD_AUCTION_TICKET_ITEM_COUNT: Dictionary = {1: 0, 2: 3, 3: 2}
# 竞拍者名字池 (每次拍卖会随机选4个, 营造多人竞拍氛围)
const MOD_AUCTION_BIDDER_NAMES: Array = [
    "穿红袍的商人", "退役军官", "神秘蒙面客", "富家公子",
    "老练的收藏家", "雇佣兵队长", "贵族管家", "行脚商人",
    "铸剑师", "马场主", "盐商", "绸缎庄老板"
]

# 等级数字转中文(用于标题和对话)
func _mod_auction_level_name(_level: int) -> String:
    match _level:
        3:
            return "高级"
        2:
            return "中级"
        1:
            return "低级"
        _:
            return ""

# 打开拍卖行入口界面 (空参数init + 对话驱动)
# 用SpecialBuildInterface空参数打开(只有背景, 无招募按钮), 然后通过对话系统驱动整个拍卖流程
func _mod_open_auction() -> void:
    if not WSLocationData.city_data.has(ISLAND_CITY_CODE):
        return
    var _city_data: Dictionary = WSLocationData.city_data.get(ISLAND_CITY_CODE)
    # 检查拍卖会是否在举办
    if not _mod_is_auction_active():
        # 未举办: 显示"还没举办"对话
        _mod_auction_active = true
        special_build_interface_node.init("", "", "")
        special_build_interface_node._mod_fix_title_text("拍卖行")
        special_build_interface_node.show()
        _mod_auction_show_inactive_dialog()
        return
    _mod_refresh_auction_goods_if_needed(_city_data)
    _mod_auction_active = true
    _mod_auction_current_level = 0
    # 用空参数初始化(只有背景, 无招募按钮)
    special_build_interface_node.init("", "", "")
    special_build_interface_node._mod_fix_title_text("拍卖行")
    special_build_interface_node.show()
    # 立即弹出拍卖行入口对话
    _mod_auction_show_entry_dialog()
    print("[MapMod] 拍卖行入口界面已打开 (空参数init + 对话驱动)")

# 重置入场券状态 (离开斯卡城时调用, 入场券仅在停留期间有效)
func _mod_auction_reset_tickets() -> void:
    _mod_auction_ticket_high = false
    _mod_auction_ticket_mid = false
    _mod_auction_ticket_low = false
    _mod_auction_dialogue_active = false
    _mod_auction_current_item_idx = -1
    _mod_auction_current_bid = 0
    _mod_auction_bid_round = 0
    _mod_auction_wait_round = 0
    _mod_auction_item_value = 0
    _mod_auction_bidders.clear()
    _mod_auction_bidder_budgets.clear()
    _mod_auction_opening_shown = false
    _mod_auction_last_bidder_text = ""
    _mod_auction_last_host_text = ""
    _mod_auction_last_bidder_is_player = false
    _mod_auction_list_page = 0
    print("[MapMod] 拍卖行入场券已重置 (离开斯卡城)")

# 判断玩家是否在小岛 (通过传送标志, 不依赖坐标)
func _mod_is_player_on_island() -> bool:
    return _mod_player_on_island

# 判断拍卖会是否正在举办
func _mod_is_auction_active() -> bool:
    return _mod_auction_is_active

# 距离下次拍卖会开始的天数
func _mod_auction_days_until_next() -> int:
    if _mod_auction_next_start_day < 0.0:
        return 0
    var _days: int = int(_mod_auction_next_start_day - WSData.system_counter)
    if _days < 0:
        _days = 0
    return _days

# 初始化本次拍卖会的竞拍者 (从名字池随机选4个) 并重置开场白标志
# 在交完入场券/凭券进入拍卖场时调用, 让每次拍卖会有不同的到场贵宾
func _mod_auction_init_bidders() -> void:
    var _pool: Array = MOD_AUCTION_BIDDER_NAMES.duplicate()
    _mod_auction_bidders.clear()
    _mod_auction_bidder_budgets.clear()
    for _i in range(4):
        if _pool.is_empty():
            break
        var _idx: int = CommonUtils.random_num2(0, _pool.size() - 1)
        _mod_auction_bidders.append(_pool[_idx])
        _pool.remove_at(_idx)
    _mod_auction_opening_shown = false
    _mod_auction_last_bidder_text = ""
    _mod_auction_last_host_text = ""
    _mod_auction_list_page = 0
    print("[MapMod] 拍卖会到场竞拍者: ", _mod_auction_bidders)

# 从本次竞拍者中随机选一位名字 (无竞拍者时返回空串)
func _mod_auction_pick_bidder() -> String:
    if _mod_auction_bidders.is_empty():
        return ""
    return _mod_auction_bidders[CommonUtils.random_num2(0, _mod_auction_bidders.size() - 1)]

# 从仍在竞拍(预算>0)的竞拍者中随机选一位名字 (无活跃竞拍者时返回空串)
# 用于NPC加价时的叫价者选择 (已退出竞拍的竞拍者不应再叫价)
func _mod_auction_pick_active_bidder() -> String:
    var _active_indices: Array = []
    for _i in range(_mod_auction_bidder_budgets.size()):
        if _mod_auction_bidder_budgets[_i] > 0 and _i < _mod_auction_bidders.size():
            _active_indices.append(_i)
    if _active_indices.is_empty():
        return ""
    var _pick: int = _active_indices[CommonUtils.random_num2(0, _active_indices.size() - 1)]
    return _mod_auction_bidders[_pick]

# ==================== 拍卖行对话流程 ====================

# 拍卖会未举办时的对话
func _mod_auction_show_inactive_dialog() -> void:
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _days: int = _mod_auction_days_until_next()
    var _msg: String = "抱歉,拍卖会还没举办。还有" + str(_days) + "天后开始,届时再来看看吧。"
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE, "oname": "告辞", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["好的,我到时候再来。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示拍卖行入口对话 (3个等级选项 + 告辞)
# 由_mod_open_auction调用, 界面打开后立即弹出
func _mod_auction_show_entry_dialog() -> void:
    _mod_auction_current_level = 0
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "高级拍卖场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要进入高级拍卖场。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "中级拍卖场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要进入中级拍卖场。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "低级拍卖场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要进入低级拍卖场。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE, "oname": "告辞", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我先走了。"]}]},
        ],
    }
    var _greeting2: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": ["本拍卖行设有三个拍卖场:高级拍卖场汇聚5星稀有装备,中级拍卖场有4星装备,低级拍卖场有3星实用装备。您要去哪个拍卖场?"]}],
        "next": _options,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": ["欢迎来到斯卡城拍卖行!我是拍卖师。"]}],
        "next": _greeting2,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示入场券对话 (未持入场券时显示支付选项)
# 高级: 交2件5星武器 / 交22000金币 / 返回
# 中级: 交3件4星蓝装 / 交12000金币 / 返回
# 低级: 交5000金币 / 返回
func _mod_auction_show_ticket_dialog(_level: int) -> void:
    _mod_auction_current_level = _level
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _lv_name: String = _mod_auction_level_name(_level)
    var _ticket_msg: String = _mod_auction_ticket_info(_level)
    var _option_list: Array = []
    if _level == 3:
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "交2件5星武器", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我交2件5星普通品质武器作为入场券。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "交22000金币", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我交22000金币作为入场券。"]}]})
    elif _level == 2:
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "交3件4星传说装", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我交3件4星传说及以上品质装备作为入场券。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "交12000金币", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我交12000金币作为入场券。"]}]})
    else:
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "交5000金币", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我交5000金币作为入场券。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑一下。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": ["进入" + _lv_name + "拍卖场需要入场券。" + _ticket_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 检查入场券, 已交券则进入拍卖品列表, 未交券则显示入场券对话
func _mod_auction_enter_or_pay_ticket(_level: int) -> void:
    if _mod_auction_has_ticket(_level):
        _mod_auction_current_level = _level
        _mod_auction_dialogue_active = false
        _mod_auction_init_bidders()  # 凭券进入拍卖场, 随机选4位竞拍者
        _mod_auction_show_item_list_dialog()
    else:
        _mod_auction_dialogue_active = false
        _mod_auction_show_ticket_dialog(_level)

# 入场券信息文本
func _mod_auction_ticket_info(_level: int) -> String:
    var _gold: int = int(MOD_AUCTION_TICKET_GOLD.get(_level, 0))
    if _level == 3:
        return "入场券: 2件5星普通品质武器 或 " + str(_gold) + "金币"
    elif _level == 2:
        return "入场券: 3件4星传说及以上品质装备 或 " + str(_gold) + "金币"
    else:
        return "入场券: " + str(_gold) + "金币"

# 检查是否已持有入场券
func _mod_auction_has_ticket(_level: int) -> bool:
    match _level:
        3:
            return _mod_auction_ticket_high
        2:
            return _mod_auction_ticket_mid
        1:
            return _mod_auction_ticket_low
        _:
            return false

# 设置入场券状态
func _mod_auction_set_ticket(_level: int, _val: bool) -> void:
    match _level:
        3:
            _mod_auction_ticket_high = _val
        2:
            _mod_auction_ticket_mid = _val
        1:
            _mod_auction_ticket_low = _val

# ==================== 入场券支付逻辑 ====================

# 用装备支付入场券
func _mod_auction_pay_with_item(_level: int) -> void:
    var _player_goods: Array = WSData.get_player_goods()
    var _indices: Array = _mod_find_ticket_items(_player_goods, _level)
    var _need_count: int = int(MOD_AUCTION_TICKET_ITEM_COUNT.get(_level, 0))
    if _indices.size() < _need_count:
        _mod_msg("符合要求的装备不足,无法支付入场券!", 2.5, false)
        # 重新显示入场券对话
        _mod_auction_dialogue_active = false
        _mod_auction_show_ticket_dialog(_level)
        return
    # 扣除装备 (从后往前删, 避免索引错乱)
    _indices.sort()
    _indices.reverse()
    for _i in range(_need_count):
        var _idx: int = int(_indices[_i])
        var _goods_json: Dictionary = _player_goods[_idx]
        var _count: int = int(_goods_json.get("count", 1))
        if _count > 1:
            _goods_json["count"] = _count - 1
        else:
            _player_goods.remove_at(_idx)
    GoodsUtils.organize_goods(_player_goods)
    WSData.save_my_goods(_player_goods)
    _mod_auction_set_ticket(_level, true)
    _mod_msg("已用装备支付入场券,进入拍卖场!", 2.5, true)
    _mod_auction_dialogue_active = false
    _mod_auction_init_bidders()  # 进入拍卖场, 随机选4位竞拍者
    _mod_auction_show_item_list_dialog()

# 用金币支付入场券
func _mod_auction_pay_with_gold(_level: int) -> void:
    var _gold: int = int(MOD_AUCTION_TICKET_GOLD.get(_level, 0))
    var _player_money: int = WSData.get_player_money()
    if _player_money < _gold:
        _mod_msg("金币不足,无法支付入场券!", 2.5, false)
        _mod_auction_dialogue_active = false
        _mod_auction_show_ticket_dialog(_level)
        return
    WSData.update_money(-_gold, false)
    _mod_auction_set_ticket(_level, true)
    _mod_msg("已支付" + str(_gold) + "金币入场券,进入拍卖场!", 2.5, true)
    _mod_auction_dialogue_active = false
    _mod_auction_init_bidders()  # 进入拍卖场, 随机选4位竞拍者
    _mod_auction_show_item_list_dialog()

# 查找玩家背包中符合入场券要求的装备索引列表
# 高级(3): 5星普通品质武器 (quality < FINE)
# 中级(2): 4星传说及以上品质装备 (quality >= EXCELLENT/5, 任意装备类型; 档名见 _mod_quality_to_str 二次修正)
func _mod_find_ticket_items(_player_goods: Array, _level: int) -> Array:
    var _indices: Array = []
    var _weapon_etype = WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.WEAPON
    var _fine_q = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.FINE
    var _excellent_q = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.EXCELLENT
    var _allowed_etypes: Array = [
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.WEAPON,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.HELMET,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.SHOULDER,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.ARMOUR,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.SHOE,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.HORSE,
    ]
    for _i in range(_player_goods.size()):
        var _goods_json = _player_goods[_i]
        if not (_goods_json is Dictionary):
            continue
        var _item_json = _goods_json.get("item", null)
        if _item_json == null or not (_item_json is Dictionary):
            continue
        var _uid: String = _item_json.get("uid", "")
        if _uid.is_empty():
            continue
        var _etype = WeaponTypeConstants.get_etype(_uid)
        if _etype == null:
            continue
        var _part_json = GlobalBsPart.bs_part_dic.get(_uid)
        if _part_json == null:
            continue
        var _star: int = int(_part_json.get("star", 0))
        var _quality: int = _mod_get_item_quality(_item_json, _part_json)
        if _level == 3:
            # 高级: 5星普通品质武器 (quality低于FINE即为普通品质)
            if _etype == _weapon_etype and _star == 5 and _quality < _fine_q:
                _indices.append(_i)
        elif _level == 2:
            # 中级: 4星传说及以上品质装备 (quality >= EXCELLENT/5; 游戏无LEGEND档, EXCELLENT的显示名即"传说")
            if _allowed_etypes.has(_etype) and _star == 4 and _quality >= _excellent_q:
                _indices.append(_i)
    return _indices

# 获取物品品质 (优先item_json, 其次part_json, 默认0=普通)
func _mod_get_item_quality(_item_json: Dictionary, _part_json: Dictionary) -> int:
    if _item_json.has("quality"):
        return int(_item_json.get("quality", 0))
    if _part_json != null and _part_json.has("quality"):
        return int(_part_json.get("quality", 0))
    return 0

# 品质数值转中文名 (基于EQUIPMENT_QUALITY_ENUM)
# MOD: 二次修正 — 代码证据确认品质6为神品(GOD): mod_boss_conquest_knight(BOSS征伐骑士)全套装备
#      用 EQUIPMENT_QUALITY_ENUM.GOD, 即品质6是BOSS专属档, 游戏枚举无LEGEND
# 玩家截图中的传说品质装备(可正常刷出)对应EXCELLENT(5)档的显示名"传说"
# 档位: <4=普通 → 4=精良(FINE) → 5=传说(EXCELLENT) → 6=神品(GOD, BOSS专属)
func _mod_quality_to_str(_quality: int) -> String:
    var _fine_q = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.FINE
    var _excellent_q = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.EXCELLENT
    if _quality >= 6:
        return "神品"
    elif _quality >= _excellent_q:
        return "传说"
    elif _quality >= _fine_q:
        return "精良"
    else:
        return "普通"

# MOD: 安全获取装备名称 — 修复拍卖会名字显示为uid的问题
# bs_part_dic 在导出后可能因加载顺序导致部分uid缺失, 遍历所有数据源作为后备
func _mod_get_part_name(_uid: String) -> String:
    if StringUtils.is_empty(_uid):
        return "未知物品"
    # 优先从 bs_part_dic 查找
    var _part_json = GlobalBsPart.bs_part_dic.get(_uid, {})
    if _part_json != null and _part_json is Dictionary and _part_json.has("name"):
        return _part_json.get("name", _uid)
    # 后备: 遍历所有装备数据源
    for _part_gd in SoldierPartUtils.get_all_part_gd():
        var _data: Dictionary = _part_gd.get_data()
        if _data.has(_uid):
            var _json = _data.get(_uid)
            if _json is Dictionary and _json.has("name"):
                return _json.get("name", _uid)
    return _uid

# ==================== 拍卖品列表与出价竞拍 ====================

# 每页最多显示的拍卖品数量 (防止选项过多溢出屏幕)
const MOD_AUCTION_ITEMS_PER_PAGE: int = 4

# 显示拍卖品列表对话 (每个拍卖品是一条对话选项, oname=auction_item_<uid>)
# 分页显示: 每页最多4件拍卖品 + 翻页/返回选项, 防止选项溢出屏幕
# 首次进入时主持人先讲开场白(介绍到场竞拍者)
func _mod_auction_show_item_list_dialog() -> void:
    if not WSLocationData.city_data.has(ISLAND_CITY_CODE):
        return
    var _goods: Array = _mod_auction_get_goods_list(_mod_auction_current_level)
    var _lv_name: String = _mod_auction_level_name(_mod_auction_current_level)
    # 拍卖品全部拍完 → 显示主持人结束语 + 散场, 不再列出拍卖品
    if _goods.is_empty():
        _mod_auction_dialogue_active = false
        _mod_auction_show_end_dialog()
        return
    # 分页计算
    var _total: int = _goods.size()
    var _total_pages: int = int(ceil(float(_total) / float(MOD_AUCTION_ITEMS_PER_PAGE)))
    if _total_pages < 1:
        _total_pages = 1
    # 防止页码越界 (拍卖品被买走后总页数可能减少)
    if _mod_auction_list_page >= _total_pages:
        _mod_auction_list_page = _total_pages - 1
    if _mod_auction_list_page < 0:
        _mod_auction_list_page = 0
    var _start: int = _mod_auction_list_page * MOD_AUCTION_ITEMS_PER_PAGE
    var _end: int = min(_start + MOD_AUCTION_ITEMS_PER_PAGE, _total)
    # 构建当前页的选项列表
    var _option_list: Array = []
    for _i in range(_start, _end):
        var _goods_json = _goods[_i]
        var _item_json = _goods_json.get("item", {})
        var _uid: String = _item_json.get("uid", "")
        var _item_name: String = _mod_get_part_name(_uid)
        var _base_price: int = int(_goods_json.get("base_price", 0))
        var _part_json = GlobalBsPart.bs_part_dic.get(_uid, {})
        var _part_star: int = int(_part_json.get("star", 0)) if _part_json != null else 0
        var _quality: int = int(_part_json.get("quality", 0)) if _part_json != null else 0
        var _star_str: String = str(_part_star) + "星"
        var _quality_str: String = _mod_quality_to_str(_quality)
        var _display: String = _item_name + " [" + _star_str + "] [" + _quality_str + "] (起拍价: " + str(_base_price) + "金币)"
        _option_list.append({
            "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
            "oname": _display,
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": [_display]}],
        })
    # 添加翻页选项 (上一页/下一页, 仅在有对应页时显示)
    if _mod_auction_list_page > 0:
        _option_list.append({
            "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
            "oname": "上一页",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": ["上一页"]}],
        })
    if _mod_auction_list_page < _total_pages - 1:
        _option_list.append({
            "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
            "oname": "下一页",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": ["下一页"]}],
        })
    # 返回入口选项 (始终显示)
    _option_list.append({
        "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
        "oname": "返回入口",
        "turn": DialogueConstants.SPEAKER_ENUM.A,
        "content": [{"clist": ["我先看看其他拍卖场。"]}],
    })
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    # 拍卖品列表欢迎语 (含页码信息)
    var _page_info: String = ""
    if _total_pages > 1:
        _page_info = " (第" + str(_mod_auction_list_page + 1) + "/" + str(_total_pages) + "页)"
    var _list_greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": ["欢迎来到" + _lv_name + "拍卖场!以下是今日拍卖品" + _page_info + ":"]}],
        "next": _options,
    }
    # 对话入口: 首次进入拍卖场时插入主持人开场白(介绍到场竞拍者), 已讲过则直接进列表
    var _entry: Dictionary = _list_greeting
    if not _mod_auction_opening_shown:
        _mod_auction_opening_shown = true
        # 拼接"今天到场的有XXX、XXX等4位贵宾。"
        var _bidder_desc: String = "今天到场的有几位贵宾。"
        if not _mod_auction_bidders.is_empty():
            var _names: String = ""
            for _i in range(_mod_auction_bidders.size()):
                if _i > 0:
                    _names += "、"
                _names += _mod_auction_bidders[_i]
            _bidder_desc = "今天到场的有" + _names + "等" + str(_mod_auction_bidders.size()) + "位贵宾。"
        var _open3: Dictionary = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "turn_hero_uid": "mod_auction_host",
            "content": [{"clist": ["下面开始竞拍,请看第一件拍品。"]}],
            "next": _list_greeting,
        }
        var _open2: Dictionary = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "turn_hero_uid": "mod_auction_host",
            "content": [{"clist": [_bidder_desc]}],
            "next": _open3,
        }
        var _open1: Dictionary = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "turn_hero_uid": "mod_auction_host",
            "content": [{"clist": ["各位贵宾,欢迎参加今日的拍卖会!我是今天的拍卖师。"]}],
            "next": _open2,
        }
        _entry = _open1
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": _lv_name + "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_entry, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示拍卖会结束语对话 (所有拍卖品拍完时调用)
# 主持人致谢 + 散场描述 → 玩家离开 → 关闭拍卖行界面
func _mod_auction_show_end_dialog() -> void:
    var _option_list: Array = [
        {
            "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
            "oname": "今日告辞",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": ["今日收获颇丰,告辞。"]}],
        },
    ]
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _end2: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": ["散场时,各位竞拍者陆续离席。"]}],
        "next": _options,
    }
    var _end1: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": ["今日的拍卖会到此结束,感谢各位贵宾的光临!"]}],
        "next": _end2,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_end1, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 开始竞拍某件物品 (初始化竞拍状态并显示出价对话)
# 初始化: 当前价格=起拍价, 估价=基础价*1.2, 4位竞拍者预算=估价*80%-150%随机
func _mod_auction_start_bid(_item_idx: int) -> void:
    var _goods: Array = _mod_auction_get_goods_list(_mod_auction_current_level)
    if _item_idx < 0 or _item_idx >= _goods.size():
        return
    var _goods_json = _goods[_item_idx]
    var _base_price: int = int(_goods_json.get("base_price", 0))
    _mod_auction_current_item_idx = _item_idx
    _mod_auction_current_bid = _base_price
    _mod_auction_bid_round = 1
    _mod_auction_wait_round = 0
    # 估价 = 基础价 * 1.2 (作为市场估价, 用于NPC加价概率计算)
    _mod_auction_item_value = int(_base_price * 1.2)
    # 为每位竞拍者生成预算上限 (按等级区分范围)
    # 低级: 估价80%-150%, 中级: 估价80%-300%, 高级: 估价80%-600%
    _mod_auction_bidder_budgets.clear()
    var _budget_max_rate: float = 1.5  # 默认低级
    if _mod_auction_current_level == 2:
        _budget_max_rate = 3.0  # 中级
    elif _mod_auction_current_level == 3:
        _budget_max_rate = 6.0  # 高级
    for _i in range(_mod_auction_bidders.size()):
        var _rate: float = 0.8 + randf() * (_budget_max_rate - 0.8)
        _mod_auction_bidder_budgets.append(int(_mod_auction_item_value * _rate))
    _mod_auction_last_bidder_text = ""
    _mod_auction_last_host_text = ""
    _mod_auction_last_bidder_is_player = false  # 起拍价不算任何人的出价
    _mod_auction_show_bid_dialog()

# 显示出价对话 (三档出价 + 等待 + 放弃)
# 第1轮: 显示起拍价提示 + 三档出价选项
# 第2+轮: 先显示上次竞拍者叫价+主持人解说, 再显示当前价格+三档出价选项
func _mod_auction_show_bid_dialog() -> void:
    var _goods: Array = _mod_auction_get_goods_list(_mod_auction_current_level)
    if _mod_auction_current_item_idx < 0 or _mod_auction_current_item_idx >= _goods.size():
        # BUG FIX: 拍卖品列表为空(可能拍卖会已结束), 显示提示并关闭, 避免玩家卡死
        _mod_msg("拍卖会已结束,感谢参与!", 3.0, true)
        _mod_auction_close()
        return
    var _goods_json = _goods[_mod_auction_current_item_idx]
    var _item_json = _goods_json.get("item", {})
    var _uid: String = _item_json.get("uid", "")
    var _item_name: String = _mod_get_part_name(_uid)
    var _price: int = _mod_auction_current_bid
    var _round: int = _mod_auction_bid_round
    # 三档出价金额 (基于当前价格)
    var _price_20: int = int(_price * 1.2)
    var _price_50: int = int(_price * 1.5)
    var _price_70: int = int(_price * 1.7)
    # BUG FIX: 检查玩家金币, 在介绍文本中提示金币不足
    var _player_money: int = WSData.get_player_money()
    # 主持人介绍文本
    var _intro: String = "当前拍品:" + _item_name + ",当前价格:" + str(_price) + "金币。"
    if _round > 1:
        _intro = "当前价格:" + str(_price) + "金币,请出价或等待。"
    if _player_money < _price:
        _intro += "(警告:你的金币不足以支付当前价格,若拍得将无法成交!)"
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {
                "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                "oname": "加价20%",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["加价20%出价(" + str(_price_20) + "金币)"]}],
            },
            {
                "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                "oname": "加价50%",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["加价50%出价(" + str(_price_50) + "金币)"]}],
            },
            {
                "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                "oname": "加价70%",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["加价70%出价(" + str(_price_70) + "金币)"]}],
            },
            {
                "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                "oname": "等待",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["等待,看看情况"]}],
            },
            {
                "otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE,
                "oname": "放弃",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["放弃竞拍。"]}],
            },
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": [_intro]}],
        "next": _options,
    }
    # 第2+轮: 在主持人介绍前插入竞拍者叫价 + 主持人解说, 营造多人竞拍氛围
    var _entry: Dictionary = _greeting
    if _round > 1 and _mod_auction_last_bidder_text != "":
        var _host_comment: Dictionary = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "turn_hero_uid": "mod_auction_host",
            "content": [{"clist": [_mod_auction_last_host_text]}],
            "next": _greeting,
        }
        var _bidder_call: Dictionary = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "turn_hero_uid": "mod_auction_host",
            "content": [{"clist": [_mod_auction_last_bidder_text]}],
            "next": _host_comment,
        }
        _entry = _bidder_call
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_entry, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 生成NPC加价时的竞拍者叫价文本和主持人解说文本 (存入成员变量供出价对话展示)
# _new_price: NPC加价后的新价格
# 使用活跃竞拍者(预算>0)作为叫价者, 已退出的竞拍者不会再叫价
func _mod_auction_generate_bidder_reaction(_new_price: int) -> void:
    var _bidder: String = _mod_auction_pick_active_bidder()
    if _bidder == "":
        _mod_auction_last_bidder_text = ""
        _mod_auction_last_host_text = ""
        return
    var _price_str: String = str(_new_price)
    # 竞拍者叫价模板 (随机)
    var _bidder_templates: Array = [
        "{name}举牌喊道:'{price}金币!'",
        "{name}不甘示弱:'我出{price}金币!'",
        "{name}沉思片刻后加价:'{price}金币。'",
        "{name}果断举牌:'{price}!'",
    ]
    # 主持人解说模板 (随机)
    var _host_templates: Array = [
        "场内气氛热烈,{name}率先加价!",
        "好的,{name}出价{price}金币,还有更高的吗?",
        "{name}志在必得,出价{price}金币!",
    ]
    var _bt: String = _bidder_templates[CommonUtils.random_num2(0, _bidder_templates.size() - 1)]
    var _ht: String = _host_templates[CommonUtils.random_num2(0, _host_templates.size() - 1)]
    _mod_auction_last_bidder_text = _bt.replace("{name}", _bidder).replace("{price}", _price_str)
    _mod_auction_last_host_text = _ht.replace("{name}", _bidder).replace("{price}", _price_str)

# 计算NPC加价概率 (基于当前价格vs估价)
# 玩家出价 < 估价: NPC加价概率高(80%)
# 玩家出价 = 估价: NPC加价概率中(50%)
# 玩家出价 > 估价1.2倍: NPC加价概率低(25%)
# 玩家出价 > 估价1.5倍: NPC加价概率极低(10%)
# 同时检查竞拍者预算, 超出预算的竞拍者退出(预算标记为0); 全部退出则返回false
# 返回true表示NPC会加价(并更新_mod_auction_current_bid), false表示所有竞拍者退出或NPC不加价
func _mod_auction_check_npc_bid(_current_price: int) -> bool:
    var _value: int = _mod_auction_item_value
    if _value <= 0:
        _value = _current_price
    # 标记预算不足的竞拍者为"已退出" (预算置0, 不从_bidders删除以保留会话级名单)
    for _i in range(_mod_auction_bidder_budgets.size()):
        if _mod_auction_bidder_budgets[_i] > 0 and _mod_auction_bidder_budgets[_i] < _current_price:
            _mod_auction_bidder_budgets[_i] = 0
    # 所有竞拍者退出 → 玩家拍得
    if _mod_auction_pick_active_bidder() == "":
        return false
    # 计算NPC加价概率
    var _prob: float = 0.5
    if float(_current_price) < float(_value):
        _prob = 0.8
    elif float(_current_price) <= float(_value) * 1.2:
        _prob = 0.5
    elif float(_current_price) <= float(_value) * 1.5:
        _prob = 0.25
    else:
        _prob = 0.1
    # 概率判定: NPC是否加价
    if randf() > _prob:
        return false
    # NPC加价 8%-75%随机
    var _increase_rate: float = 0.08 + randf() * 0.67  # 0.08 - 0.75
    var _new_price: int = int(_current_price * (1.0 + _increase_rate))
    if _new_price <= _current_price:
        _new_price = _current_price + 1
    _mod_auction_current_bid = _new_price
    _mod_auction_last_bidder_is_player = false  # NPC是当前最高出价者
    return true

# 处理出价 (三档出价, 成交概率判定, 失败则NPC动态加价)
# _bid_type: "加价20%" / "加价50%" / "加价70%"
# 成交概率: 加价20%=30%, 加价50%=60%, 加价70%=90%
func _mod_auction_process_bid(_bid_type: String) -> void:
    var _price: int = _mod_auction_current_bid
    # 根据档位计算新价格
    var _new_price: int = _price
    var _win_prob: float = 0.3
    if _bid_type == "加价20%":
        _new_price = int(_price * 1.2)
        _win_prob = 0.3
    elif _bid_type == "加价50%":
        _new_price = int(_price * 1.5)
        _win_prob = 0.6
    elif _bid_type == "加价70%":
        _new_price = int(_price * 1.7)
        _win_prob = 0.9
    else:
        _new_price = int(_price * 1.2)
        _win_prob = 0.3
    if _new_price <= _price:
        _new_price = _price + 1
    # 检查金币是否足够
    var _player_money: int = WSData.get_player_money()
    if _player_money < _new_price:
        _mod_msg("金币不足,无法出价!", 2.5, false)
        _mod_auction_dialogue_active = false
        _mod_auction_show_bid_dialog()
        return
    # 更新当前出价 (玩家已出价)
    _mod_auction_current_bid = _new_price
    _mod_auction_bid_round += 1
    _mod_auction_wait_round = 0  # 玩家主动出价重置等待轮次
    _mod_auction_last_bidder_is_player = true  # 玩家是当前最高出价者
    # 成交概率判定
    if randf() < _win_prob:
        _mod_auction_win_bid()
        return
    # 失败: NPC动态加价判定
    if _mod_auction_check_npc_bid(_new_price):
        # NPC加价成功 → 生成竞拍者叫价 + 主持人解说, 显示新一轮出价对话
        _mod_auction_generate_bidder_reaction(_mod_auction_current_bid)
        _mod_auction_dialogue_active = false
        _mod_auction_show_bid_dialog()
    else:
        # 所有竞拍者退出 → 玩家以当前出价拍得
        _mod_auction_win_bid()

# 处理等待 (有风险: NPC可能加价, 也可能不加价让玩家低价拍得)
# 最多等待3轮:
#   - 第3轮等待后NPC不加价 → 玩家拍得
#   - 第3轮等待后NPC加价 → 流拍(物品撤回)
# 第1/2轮等待后:
#   - NPC加价 → 价格上升, 进入下一轮(玩家可继续出价/等待/放弃)
#   - NPC不加价 → 玩家以当前价格低价拍得
func _mod_auction_process_wait() -> void:
    _mod_auction_wait_round += 1
    _mod_auction_bid_round += 1
    var _price: int = _mod_auction_current_bid
    # NPC动态加价判定 (基于当前价格vs估价)
    if _mod_auction_check_npc_bid(_price):
        # NPC加价 → 检查是否第3轮(流拍)
        if _mod_auction_wait_round >= 3:
            # 第3轮等待后NPC加价 → 流拍
            _mod_auction_generate_bidder_reaction(_mod_auction_current_bid)
            _mod_auction_dialogue_active = false
            _mod_auction_show_fail_dialog()
            return
        # NPC加价 → 生成竞拍者叫价 + 主持人解说, 进入下一轮
        _mod_auction_generate_bidder_reaction(_mod_auction_current_bid)
        _mod_auction_dialogue_active = false
        _mod_auction_show_bid_dialog()
    else:
        # NPC不加价(或所有竞拍者退出)
        # 修复: 只有当玩家是当前最高出价者时, 玩家才以当前价格拍得
        # 如果玩家一直选等待(从未出价), 当前价格是NPC出的 → 物品归NPC, 玩家不付钱
        if _mod_auction_last_bidder_is_player:
            _mod_auction_win_bid()
        else:
            # NPC拍得物品 (玩家一直等待, 没有出价)
            _mod_auction_npc_win_bid()

# 显示流拍对话 (第3轮等待后NPC加价, 物品撤回)
# 主持人宣布流拍 + 竞拍者反应 → 返回拍卖品列表
func _mod_auction_show_fail_dialog() -> void:
    var _option_list: Array = [
        {
            "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
            "oname": "继续竞拍",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": ["继续看看其他拍品。"]}],
        },
    ]
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    # 竞拍者反应 (展示最后一次叫价)
    var _bidder_react: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": [_mod_auction_last_bidder_text]}],
        "next": _options,
    }
    # 主持人宣布流拍
    var _host_text: String = "这件拍品流拍了,我们看下一件。"
    if _mod_auction_last_host_text != "":
        _host_text = _mod_auction_last_host_text + " 这件拍品流拍了,我们看下一件。"
    var _host_fail: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": [_host_text]}],
        "next": _bidder_react,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    # 物品流拍 (撤回): 从拍卖品列表移除, 玩家本次无法再竞拍此物品
    if _mod_auction_current_item_idx >= 0:
        var _fail_goods: Array = _mod_auction_get_goods_list(_mod_auction_current_level)
        if _mod_auction_current_item_idx < _fail_goods.size():
            _fail_goods.remove_at(_mod_auction_current_item_idx)
            _mod_auction_save_goods_list(_mod_auction_current_level, _fail_goods)
    # 重置竞拍状态
    _mod_auction_current_item_idx = -1
    _mod_auction_current_bid = 0
    _mod_auction_bid_round = 0
    _mod_auction_wait_round = 0
    _mod_auction_item_value = 0
    _mod_auction_last_bidder_text = ""
    _mod_auction_last_host_text = ""
    _mod_auction_last_bidder_is_player = false
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_host_fail, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 竞拍成功 (扣除金币, 获得物品, 从列表移除, 显示成交氛围对话后返回拍卖品列表)
func _mod_auction_win_bid() -> void:
    var _price: int = _mod_auction_current_bid
    var _goods: Array = _mod_auction_get_goods_list(_mod_auction_current_level)
    if _mod_auction_current_item_idx < 0 or _mod_auction_current_item_idx >= _goods.size():
        return
    # BUG FIX: 检查玩家金币是否足够(NPC加价可能导致当前价超过玩家金币)
    var _player_money: int = WSData.get_player_money()
    if _player_money < _price:
        _mod_msg("金币不足,无法拍得此物品!", 3.0, false)
        # 物品保留在拍卖列表中, 不扣除金币, 返回拍卖品列表
        _mod_auction_current_item_idx = -1
        _mod_auction_current_bid = 0
        _mod_auction_bid_round = 0
        _mod_auction_wait_round = 0
        _mod_auction_item_value = 0
        _mod_auction_last_bidder_text = ""
        _mod_auction_last_host_text = ""
        _mod_auction_last_bidder_is_player = false
        _mod_auction_dialogue_active = false
        _mod_auction_show_item_list_dialog()
        return
    var _goods_json = _goods[_mod_auction_current_item_idx]
    var _item_json = _goods_json.get("item", {})
    var _uid: String = _item_json.get("uid", "")
    # 扣除金币
    WSData.update_money(-_price, false)
    # 添加物品到玩家背包
    var _player_goods: Array = WSData.get_player_goods()
    _player_goods.append({"item": {"uid": _uid}, "count": 1})
    GoodsUtils.organize_goods(_player_goods)
    WSData.save_my_goods(_player_goods)
    # 从拍卖品列表移除
    _goods.remove_at(_mod_auction_current_item_idx)
    _mod_auction_save_goods_list(_mod_auction_current_level, _goods)
    var _item_name: String = _mod_get_part_name(_uid)
    _mod_msg("竞拍成功!获得" + _item_name + ",花费" + str(_price) + "金币", 3.0, true)
    # 重置竞拍状态
    _mod_auction_current_item_idx = -1
    _mod_auction_current_bid = 0
    _mod_auction_bid_round = 0
    _mod_auction_wait_round = 0
    _mod_auction_item_value = 0
    _mod_auction_last_bidder_text = ""
    _mod_auction_last_host_text = ""
    _mod_auction_last_bidder_is_player = false
    # 显示成交氛围对话 (主持人成交词 + 旁观者反应) → 由对话路由返回拍卖品列表
    _mod_auction_dialogue_active = false
    _mod_auction_show_win_dialog(_price, _item_name)

# NPC拍得物品 (玩家一直等待没有出价, NPC以当前价格拍得)
# 不扣除玩家金币, 物品从拍卖列表移除, 显示NPC成交对话后返回列表
func _mod_auction_npc_win_bid() -> void:
    var _price: int = _mod_auction_current_bid
    var _goods: Array = _mod_auction_get_goods_list(_mod_auction_current_level)
    if _mod_auction_current_item_idx < 0 or _mod_auction_current_item_idx >= _goods.size():
        _mod_auction_current_item_idx = -1
        _mod_auction_current_bid = 0
        _mod_auction_bid_round = 0
        _mod_auction_wait_round = 0
        _mod_auction_item_value = 0
        _mod_auction_last_bidder_text = ""
        _mod_auction_last_host_text = ""
        _mod_auction_last_bidder_is_player = false
        _mod_auction_dialogue_active = false
        _mod_auction_show_item_list_dialog()
        return
    var _goods_json = _goods[_mod_auction_current_item_idx]
    var _item_json = _goods_json.get("item", {})
    var _uid: String = _item_json.get("uid", "")
    var _item_name: String = _mod_get_part_name(_uid)
    # NPC拍得: 物品从列表移除, 但不扣除玩家金币
    _goods.remove_at(_mod_auction_current_item_idx)
    _mod_auction_save_goods_list(_mod_auction_current_level, _goods)
    # 获取竞拍者名字
    var _bidder_name: String = "一位竞拍者"
    if not _mod_auction_bidders.is_empty():
        _bidder_name = _mod_auction_bidders[0]
    _mod_msg(_bidder_name + "以" + str(_price) + "金币拍得了" + _item_name, 3.0, false)
    # 重置竞拍状态
    _mod_auction_current_item_idx = -1
    _mod_auction_current_bid = 0
    _mod_auction_bid_round = 0
    _mod_auction_wait_round = 0
    _mod_auction_item_value = 0
    _mod_auction_last_bidder_text = ""
    _mod_auction_last_host_text = ""
    _mod_auction_last_bidder_is_player = false
    # 显示NPC成交对话 → 返回拍卖品列表
    _mod_auction_show_npc_win_dialog(_price, _item_name, _bidder_name)

# 显示NPC拍得物品的对话 (主持人宣布NPC成交, 结束后返回拍卖品列表)
func _mod_auction_show_npc_win_dialog(_price: int, _item_name: String, _bidder_name: String) -> void:
    var _option_list: Array = [
        {
            "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
            "oname": "继续竞拍",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": ["继续看看其他拍品。"]}],
        },
    ]
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    # 旁观者感叹
    var _bystander_react: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": ["啧, " + _bidder_name + "倒是捡了个实惠。下次可得果断些, 犹豫可赚不到便宜。"]}],
        "next": _options,
    }
    # 主持人宣布NPC成交
    var _host_text: String = "成交!" + _bidder_name + "以" + str(_price) + "金币拍得" + _item_name + "!"
    var _host_deal: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": [_host_text]}],
        "next": _bystander_react,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_host_deal, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示竞拍成功后的成交氛围对话 (主持人成交词 + 旁观者反应, 结束后返回拍卖品列表)
func _mod_auction_show_win_dialog(_price: int, _item_name: String) -> void:
    var _option_list: Array = [
        {
            "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
            "oname": "继续竞拍",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": ["继续竞拍其他拍品。"]}],
        },
    ]
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    # 旁观者反应 (随机)
    var _bidder: String = _mod_auction_pick_bidder()
    var _bystander_templates: Array = [
        "场内响起一阵掌声。",
        "其他竞拍者纷纷摇头叹息。",
        "人群中传来议论声:'这价格可不便宜啊。'",
    ]
    if _bidder != "":
        _bystander_templates.append(_bidder + "无奈地放下了号牌。")
    var _bystander_text: String = _bystander_templates[CommonUtils.random_num2(0, _bystander_templates.size() - 1)]
    var _bystander: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": [_bystander_text]}],
        "next": _options,
    }
    # 主持人成交词
    var _deal_text: String = "成交!" + str(_price) + "金币,这位客人拍得" + _item_name + "!"
    var _host_deal: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": [_deal_text]}],
        "next": _bystander,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_host_deal, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示放弃竞拍后的氛围对话 (主持人询问 + 竞拍者反应, 结束后返回拍卖品列表)
func _mod_auction_show_abandon_dialog() -> void:
    var _option_list: Array = [
        {
            "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
            "oname": "继续竞拍",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": ["继续看看其他拍品。"]}],
        },
    ]
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    # 随机竞拍者反应 (松了一口气)
    var _bidder: String = _mod_auction_pick_bidder()
    var _bidder_text: String = "其他竞拍者似乎松了一口气。"
    if _bidder != "":
        _bidder_text = _bidder + "似乎松了一口气。"
    var _bidder_react: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": [_bidder_text]}],
        "next": _options,
    }
    # 主持人询问
    var _host_ask: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_auction_host",
        "content": [{"clist": ["这位客人放弃了,还有谁感兴趣?"]}],
        "next": _bidder_react,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_auction_host",
        "leader_name": "拍卖师",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    _mod_auction_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_host_ask, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 根据uid查找当前等级拍卖品列表中的索引
func _mod_auction_find_item_idx_by_uid(_uid: String) -> int:
    var _goods: Array = _mod_auction_get_goods_list(_mod_auction_current_level)
    for _i in range(_goods.size()):
        var _goods_json = _goods[_i]
        var _item_json = _goods_json.get("item", {})
        if _item_json.get("uid", "") == _uid:
            return _i
    return -1

# 关闭拍卖行界面 (告辞/LEAVE时调用)
func _mod_auction_close() -> void:
    _mod_auction_dialogue_active = false
    _mod_auction_active = false
    _mod_auction_current_level = 0
    _mod_auction_current_item_idx = -1
    _mod_auction_current_bid = 0
    _mod_auction_bid_round = 0
    _mod_auction_wait_round = 0
    _mod_auction_item_value = 0
    _mod_auction_bidders.clear()
    _mod_auction_bidder_budgets.clear()
    _mod_auction_opening_shown = false
    _mod_auction_last_bidder_text = ""
    _mod_auction_last_host_text = ""
    _mod_auction_last_bidder_is_player = false
    _mod_auction_list_page = 0
    if is_instance_valid(special_build_interface_node) and special_build_interface_node.visible:
        special_build_interface_node.chide()
    if is_instance_valid(location_enter_interface_node):
        location_enter_interface_node.show_button()
    print("[MapMod] 拍卖行界面已关闭")

# ==================== 拍卖行对话结束处理 ====================

# 处理拍卖行对话结束 (由_on_dialogue_interface_finish调用)
# 通过last_selected_oname路由到对应处理函数
func _mod_auction_handle_dialogue_finish(_result_option_type) -> void:
    var _oname: String = dialogue_interface_node.last_selected_oname
    # 取消选中NPC卡片
    if is_instance_valid(special_build_interface_node) and special_build_interface_node.visible:
        special_build_interface_node.unchoose_charactar_card()
    # 入口选项: 高级/中级/低级拍卖场 → 检查入场券
    if _oname == "高级拍卖场":
        _mod_auction_dialogue_active = false
        _mod_auction_enter_or_pay_ticket(3)
        return
    if _oname == "中级拍卖场":
        _mod_auction_dialogue_active = false
        _mod_auction_enter_or_pay_ticket(2)
        return
    if _oname == "低级拍卖场":
        _mod_auction_dialogue_active = false
        _mod_auction_enter_or_pay_ticket(1)
        return
    # 告辞 → 关闭拍卖行界面
    if _oname == "告辞":
        _mod_auction_dialogue_active = false
        _mod_auction_close()
        return
    # 入场券: 用装备支付
    if _oname == "交2件5星武器":
        _mod_auction_dialogue_active = false
        _mod_auction_pay_with_item(3)
        return
    if _oname == "交3件4星蓝装":
        _mod_auction_dialogue_active = false
        _mod_auction_pay_with_item(2)
        return
    # 入场券: 用金币支付
    if _oname == "交22000金币":
        _mod_auction_dialogue_active = false
        _mod_auction_pay_with_gold(3)
        return
    if _oname == "交12000金币":
        _mod_auction_dialogue_active = false
        _mod_auction_pay_with_gold(2)
        return
    if _oname == "交5000金币":
        _mod_auction_dialogue_active = false
        _mod_auction_pay_with_gold(1)
        return
    # 入场券对话: 返回 → 回到入口对话
    if _oname == "返回":
        _mod_auction_dialogue_active = false
        _mod_auction_show_entry_dialog()
        return
    # 拍卖品列表: 返回入口 → 回到入口对话 (重置页码)
    if _oname == "返回入口":
        _mod_auction_dialogue_active = false
        _mod_auction_list_page = 0
        _mod_auction_show_entry_dialog()
        return
    # 拍卖品列表: 上一页/下一页 → 翻页后重新显示列表
    if _oname == "上一页":
        _mod_auction_dialogue_active = false
        _mod_auction_list_page -= 1
        if _mod_auction_list_page < 0:
            _mod_auction_list_page = 0
        _mod_auction_show_item_list_dialog()
        return
    if _oname == "下一页":
        _mod_auction_dialogue_active = false
        _mod_auction_list_page += 1
        _mod_auction_show_item_list_dialog()
        return
    # 三档出价 → 处理出价 (动态概率+成交判定)
    if _oname == "加价20%" or _oname == "加价50%" or _oname == "加价70%":
        _mod_auction_dialogue_active = false
        _mod_auction_process_bid(_oname)
        return
    # 等待 → 处理等待机制 (NPC动态加价判定, 3轮流拍)
    if _oname == "等待":
        _mod_auction_dialogue_active = false
        _mod_auction_process_wait()
        return
    # 放弃竞拍 → 显示放弃氛围对话(主持人询问+竞拍者反应) → 由对话路由返回拍卖品列表
    if _oname == "放弃":
        _mod_auction_current_item_idx = -1
        _mod_auction_current_bid = 0
        _mod_auction_bid_round = 0
        _mod_auction_wait_round = 0
        _mod_auction_item_value = 0
        _mod_auction_last_bidder_text = ""
        _mod_auction_last_host_text = ""
        _mod_auction_dialogue_active = false
        _mod_auction_show_abandon_dialog()
        return
    # 成交/放弃/流拍后继续 → 返回拍卖品列表 (可能为结束语对话)
    if _oname == "继续竞拍":
        _mod_auction_dialogue_active = false
        _mod_auction_show_item_list_dialog()
        return
    # 拍卖会结束 → 关闭拍卖行界面
    if _oname == "今日告辞":
        _mod_auction_dialogue_active = false
        _mod_auction_close()
        return
    # 拍卖品选项 (oname为显示文本) → 遍历拍卖品列表匹配uid
    var _goods_list: Array = _mod_auction_get_goods_list(_mod_auction_current_level)
    for _gi in range(_goods_list.size()):
        var _gj = _goods_list[_gi]
        var _item_uid: String = _gj.get("item", {}).get("uid", "")
        var _item_display: String = _mod_get_part_name(_item_uid)
        var _part_j = GlobalBsPart.bs_part_dic.get(_item_uid, {})
        var _p_star: int = int(_part_j.get("star", 0)) if _part_j != null else 0
        var _p_quality: int = int(_part_j.get("quality", 0)) if _part_j != null else 0
        var _p_star_str: String = str(_p_star) + "星"
        var _p_quality_str: String = _mod_quality_to_str(_p_quality)
        var _p_price: int = int(_gj.get("base_price", 0))
        var _expected: String = _item_display + " [" + _p_star_str + "] [" + _p_quality_str + "] (起拍价: " + str(_p_price) + "金币)"
        if _oname == _expected:
            _mod_auction_dialogue_active = false
            _mod_auction_start_bid(_gi)
            return
    # 未知选项 → 结束对话
    _mod_auction_dialogue_active = false

# ==================== 拍卖品数据存储与刷新 ====================

# 获取指定等级的拍卖品列表
func _mod_auction_get_goods_list(_level: int) -> Array:
    if not WSLocationData.city_data.has(ISLAND_CITY_CODE):
        return []
    var _city_data: Dictionary = WSLocationData.city_data.get(ISLAND_CITY_CODE)
    var _key: String = "mod_auction_low_goods"
    if _level == 3:
        _key = "mod_auction_high_goods"
    elif _level == 2:
        _key = "mod_auction_mid_goods"
    var _goods: Array = _city_data.get(_key, [])
    # MOD: 读取时过滤禁售名单 (旧存档可能已生成角色专属装备, 统一拦截展示与购买)
    var _filtered: Array = []
    for _g in _goods:
        var _item_uid: String = _g.get("item", {}).get("uid", "")
        if MOD_AUCTION_EXCLUDED_UIDS.has(_item_uid):
            continue
        _filtered.append(_g)
    return _filtered

# 保存指定等级的拍卖品列表
func _mod_auction_save_goods_list(_level: int, _goods: Array) -> void:
    if not WSLocationData.city_data.has(ISLAND_CITY_CODE):
        return
    var _city_data: Dictionary = WSLocationData.city_data.get(ISLAND_CITY_CODE)
    var _key: String = "mod_auction_low_goods"
    if _level == 3:
        _key = "mod_auction_high_goods"
    elif _level == 2:
        _key = "mod_auction_mid_goods"
    _city_data[_key] = _goods

# 刷新拍卖品 (检查是否到刷新时间, 每日刷新)
func _mod_refresh_auction_goods_if_needed(_city_data: Dictionary = {}) -> void:
    if _city_data.is_empty():
        if not WSLocationData.city_data.has(ISLAND_CITY_CODE):
            return
        _city_data = WSLocationData.city_data.get(ISLAND_CITY_CODE)
    # 拍卖会期间如果拍卖品全部为空, 生成一次 (不能只检查高级品, 否则买完高级品后重新进入会刷新全部)
    # MOD: 用过滤后的列表判断 (旧存档拍卖品可能全部是禁售专属装备, 过滤后为空时应重新生成)
    if _mod_auction_is_active:
        var _high: Array = _mod_auction_get_goods_list(3)
        var _mid: Array = _mod_auction_get_goods_list(2)
        var _low: Array = _mod_auction_get_goods_list(1)
        if _high.is_empty() and _mid.is_empty() and _low.is_empty():
            _mod_generate_auction_goods(_city_data)
            _city_data["mod_auction_refresh_day"] = WSData.system_counter

# 进入拍卖行时刷新检查 (保持函数名兼容旧调用)
func _mod_refresh_auction_if_needed() -> void:
    if not WSLocationData.city_data.has(ISLAND_CITY_CODE):
        return
    var _city_data: Dictionary = WSLocationData.city_data.get(ISLAND_CITY_CODE)
    _mod_refresh_auction_goods_if_needed(_city_data)

# 每日检查拍卖会周期 (15天一次, 持续3天)
func _mod_check_auction_daily_refresh() -> void:
    if not WSLocationData.city_data.has(ISLAND_CITY_CODE):
        return
    var _city_data: Dictionary = WSLocationData.city_data.get(ISLAND_CITY_CODE)
    var _current_day: float = WSData.system_counter
    # 初始化首次拍卖会时间(如果从未设置)
    if _mod_auction_next_start_day < 0.0:
        var _saved_start: float = float(_city_data.get("mod_auction_next_start_day", -1.0))
        if _saved_start >= 0.0:
            _mod_auction_next_start_day = _saved_start
            _mod_auction_is_active = bool(_city_data.get("mod_auction_is_active", false))
            _mod_auction_end_day = float(_city_data.get("mod_auction_end_day", -1.0))
        else:
            _mod_auction_next_start_day = _current_day + 2.0  # 首次2天后开始
            print("[MapMod] 拍卖会首次开始时间设置: ", _mod_auction_next_start_day)
    print("[MapMod] 拍卖会周期检查: active=", _mod_auction_is_active, " counter=", _current_day, " next_start=", _mod_auction_next_start_day, " end=", _mod_auction_end_day)
    # 检查是否需要开始拍卖会
    if not _mod_auction_is_active and _current_day >= _mod_auction_next_start_day:
        # 开始拍卖会
        _mod_auction_is_active = true
        _mod_auction_end_day = _current_day + 3.0
        _mod_generate_auction_goods(_city_data)
        _city_data["mod_auction_refresh_day"] = _current_day
        _city_data["mod_auction_next_start_day"] = _mod_auction_next_start_day
        _city_data["mod_auction_is_active"] = true
        _city_data["mod_auction_end_day"] = _mod_auction_end_day
        # 通知玩家: _mod_msg自动判断岛屿(大字幕)/大陆(卡片)
        var _msg: String = "斯卡城拍卖会今日开幕!持续3天,快去看看吧!"
        _mod_msg(_msg, 3.0, true)
        print("[MapMod] 拍卖会开始! end_day=", _mod_auction_end_day)
        return
    # 检查是否需要结束拍卖会
    if _mod_auction_is_active and _current_day >= _mod_auction_end_day:
        _mod_auction_is_active = false
        _mod_auction_next_start_day = _current_day + 12.0  # 12天后再次举办(加上3天举办=15天周期)
        _city_data["mod_auction_is_active"] = false
        _city_data["mod_auction_next_start_day"] = _mod_auction_next_start_day
        _city_data["mod_auction_end_day"] = -1.0
        # 清空拍卖品
        _city_data["mod_auction_high_goods"] = []
        _city_data["mod_auction_mid_goods"] = []
        _city_data["mod_auction_low_goods"] = []
        var _msg2: String = "斯卡城拍卖会已结束,下次将在" + str(int(_mod_auction_next_start_day - _current_day)) + "天后举行。"
        _mod_msg(_msg2, 3.0, true)
        print("[MapMod] 拍卖会结束! next_start=", _mod_auction_next_start_day)

# 生成拍卖品: 3个等级各抽取4-6件 (高级5星池, 中级4星池, 低级3星池) + 各等级保底物品
func _mod_generate_auction_goods(_city_data: Dictionary) -> void:
    # 高级: 5星装备(4-6件) + 40%概率追加1件6星普通品质装备
    var _high_goods: Array = _mod_pick_auction_items(5, 4, 6)
    if randf() < 0.4:
        var _legend_item: Array = _mod_pick_auction_items_by_quality(6, 1, 1, -1)  # 6星普通品质(quality<FINE)
        if _legend_item.size() > 0:
            _high_goods.append(_legend_item[0])
    _city_data["mod_auction_high_goods"] = _high_goods
    # 中级: 4星装备(4-6件) + 保底1-2件5星传说品质装备
    var _mid_goods: Array = _mod_pick_auction_items(4, 4, 6)
    var _rare_count: int = CommonUtils.random_num2(1, 2)
    var _rare_items: Array = _mod_pick_auction_items_by_quality(5, _rare_count, _rare_count, 2)  # 5星传说品质(quality>=EXCELLENT)
    for _item in _rare_items:
        _mid_goods.append(_item)
    _city_data["mod_auction_mid_goods"] = _mid_goods
    # 低级: 3星装备(4-6件) + 保底1件4星高品质装备
    var _low_goods: Array = _mod_pick_auction_items(3, 4, 6)
    var _hq_item: Array = _mod_pick_auction_items_by_quality(4, 1, 1, 1)  # 4星传说品质(quality>=EXCELLENT)
    if _hq_item.size() > 0:
        _low_goods.append(_hq_item[0])
    _city_data["mod_auction_low_goods"] = _low_goods
    print("[MapMod] 拍卖品生成完成: 高级", _city_data["mod_auction_high_goods"].size(),
          "件, 中级", _city_data["mod_auction_mid_goods"].size(),
          "件, 低级", _city_data["mod_auction_low_goods"].size(), "件")

# 从指定星级的装备池中随机抽取N件 (固定商品池 + 随机抽取)
func _mod_pick_auction_items(_star: int, _min_count: int, _max_count: int) -> Array:
    var _candidate_uids: Array = []
    var _allowed_etypes: Array = [
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.WEAPON,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.HELMET,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.SHOULDER,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.ARMOUR,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.SHOE,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.HORSE,
    ]
    # 从全局装备字典筛选指定星级的装备 (固定商品池)
    for _uid in GlobalBsPart.bs_part_dic.keys():
        if MOD_AUCTION_EXCLUDED_UIDS.has(_uid):
            continue
        var _part_json = GlobalBsPart.bs_part_dic.get(_uid)
        if _part_json == null:
            continue
        var _etype = WeaponTypeConstants.get_etype(_uid)
        if _etype == null or not _allowed_etypes.has(_etype):
            continue
        var _part_star: int = int(_part_json.get("star", 0))
        if _part_star != _star:
            continue
        _candidate_uids.append(_uid)
    if _candidate_uids.is_empty():
        return []
    # 随机抽取4-6件
    var _count: int = CommonUtils.random_num2(_min_count, _max_count)
    _count = min(_count, _candidate_uids.size())
    var _picked_uids: Array = ArrayUtils.random_ele_list(_candidate_uids, _count)
    var _result: Array = []
    for _uid in _picked_uids:
        var _base_price: int = _mod_calc_base_price(_uid, _star)
        _result.append({
            "item": {"uid": _uid},
            "count": 1,
            "base_price": _base_price,
        })
    return _result

# 从指定星级+指定品质的装备池中随机抽取N件
# _star: 星级, _min_count/_max_count: 数量范围
# _quality_filter: 品质过滤, -1=普通品质(quality<FINE), 0=任意品质, 1=高品质(quality>=EXCELLENT, 显示"传说"), 2=同1(LEGEND枚举不存在故用EXCELLENT作下限, 该档显示名即"传说")
func _mod_pick_auction_items_by_quality(_star: int, _min_count: int, _max_count: int, _quality_filter: int) -> Array:
    var _candidate_uids: Array = []
    var _allowed_etypes: Array = [
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.WEAPON,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.HELMET,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.SHOULDER,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.ARMOUR,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.SHOE,
        WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.HORSE,
    ]
    var _fine_q = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.FINE
    var _excellent_q = WeaponTypeConstants.EQUIPMENT_QUALITY_ENUM.EXCELLENT
    for _uid in GlobalBsPart.bs_part_dic.keys():
        if MOD_AUCTION_EXCLUDED_UIDS.has(_uid):
            continue
        var _part_json = GlobalBsPart.bs_part_dic.get(_uid)
        if _part_json == null:
            continue
        var _etype = WeaponTypeConstants.get_etype(_uid)
        if _etype == null or not _allowed_etypes.has(_etype):
            continue
        var _part_star: int = int(_part_json.get("star", 0))
        if _part_star != _star:
            continue
        var _quality: int = int(_part_json.get("quality", 0))
        # 品质过滤
        if _quality_filter == -1:
            # 普通品质: quality < FINE
            if _quality >= _fine_q:
                continue
        elif _quality_filter == 1:
            # 高品质: quality >= EXCELLENT
            if _quality < _excellent_q:
                continue
        elif _quality_filter == 2:
            # 传说品质: quality >= EXCELLENT (LEGEND枚举不存在, 用EXCELLENT作下限)
            if _quality < _excellent_q:
                continue
        # _quality_filter == 0: 任意品质, 不过滤
        _candidate_uids.append(_uid)
    if _candidate_uids.is_empty():
        return []
    var _count: int = CommonUtils.random_num2(_min_count, _max_count)
    _count = min(_count, _candidate_uids.size())
    var _picked_uids: Array = ArrayUtils.random_ele_list(_candidate_uids, _count)
    var _result: Array = []
    for _uid in _picked_uids:
        var _base_price: int = _mod_calc_base_price(_uid, _star)
        _result.append({
            "item": {"uid": _uid},
            "count": 1,
            "base_price": _base_price,
        })
    return _result

# 计算拍卖品起拍价 (基于装备基础价的50%-80%)
func _mod_calc_base_price(_uid: String, _star: int) -> int:
    var _part_json = GlobalBsPart.bs_part_dic.get(_uid, {})
    var _base: int = 0
    if _part_json != null and _part_json.has("price"):
        _base = int(_part_json.get("price", 0))
    if _base <= 0:
        # 根据星级估算 (5星=5000, 4星=2000, 3星=800)
        _base = _star * _star * 200
    # 起拍价 = 装备基础价的 50%-80%
    var _rate: float = float(CommonUtils.random_num2(50, 80)) / 100.0
    var _price: int = int(_base * _rate)
    if _price < 100:
        _price = 100
    return _price


# ============================================================
# 类别 2: 初始化函数 (3个)
# ============================================================

# 初始化拍卖会周期状态 (从存档恢复) - 原版行6652
func _mod_init_auction_schedule(_world_data: Dictionary) -> void:
    if _world_data.has("mod_auction_next_start_day"):
        _mod_auction_next_start_day = float(_world_data.get("mod_auction_next_start_day", -1.0))
    if _world_data.has("mod_auction_is_active"):
        _mod_auction_is_active = bool(_world_data.get("mod_auction_is_active", false))
    if _world_data.has("mod_auction_end_day"):
        _mod_auction_end_day = float(_world_data.get("mod_auction_end_day", -1.0))
    print("[MapMod] 拍卖会周期恢复: next_start=", _mod_auction_next_start_day, " active=", _mod_auction_is_active, " end=", _mod_auction_end_day)

const MOD_MINT_SMELT_PER_DAY: int = 30    # 每槽每天最多烧30个(矿或锭, 耗1木/天) — v32: 每日熔炼量提升为原来的3倍
const MOD_MINT_COINS_PER_INGOT: int = Mint.STANDARD
# MOD: 通用提示Timer (用于tip_node自动隐藏, 替代show_center_message避免拦截鼠标)
var _mod_tip_timer: Timer = null
# MOD: 存档迁移后强制存档Timer (如清零昙好感后, 延迟保存确保持久化)
var _mod_migration_save_timer: Timer = null
# MOD: 加入王国CG覆盖层
var _mod_cg_overlay: TextureRect = null
# MOD: 王国code → CG图片路径映射
const MOD_JOIN_COUNTRY_CG_PATH: Dictionary = {
    WSCountryData.COUNTRY_NAME_ENUM.LUCIANA: "res://resource/cg/join_luciana.png",
    WSCountryData.COUNTRY_NAME_ENUM.HASKAL: "res://resource/cg/join_haskal.png",
    WSCountryData.COUNTRY_NAME_ENUM.DORDAR: "res://resource/cg/join_dordar.png",
}
@onready var day_and_night_sync_node: DayAndNightSync = $DayAndNightSync
@onready var game_info_interface_root_node: Control = $CanvasLayer / InterfaceRoot / GameInfoInterfaceRoot
@onready var player_rel_info_interface_root_node: Control = $CanvasLayer / InterfaceRoot / PlayerRelInfoInterfaceRoot

# 经营支柱 M3 前置: 追踪面板（大地图左上角常驻）和地图目标标记
var _econ_track_panel_node: Control = null
var _econ_track_marker_root_node: Node2D = null
var _econ_price_sign_root_node: Node2D = null
var _econ_road_event_interface_node: EconomyRoadEventInterface = null

const GAME_INFO_INTERFACE = preload("res://tscn/game/interface/ws/GameInfoInterface.tscn")
const PLAYER_REL_INFO_INTERFACE = preload("res://tscn/game/interface/ws/PlayerRelInfoInterface.tscn")

const TIP_ENUM = {
    PAUSE = "暂停中", 
    RUN = "流逝中", 
    ACCELERATE = "加速中", 
    CAMPING = "露营休息中", 
    TRAIN = "训练中", 
    LOCATION_REST = "休息中", 
}

@export var right_goods_name: String

var player_team_node: MWTeamPlayer

var choose_location_node: MWLocationBase

var choose_team_node: MWTeam

var view_choose_team_node: MWTeam

var view_choose_location_node: MWLocationBase

var player_meet_node = null
var map_size = Vector2.ZERO

var is_day: = true
var is_first_stop = true

# MOD修复: 对话系统防卡死机制
var _mod_dialogue_active: bool = false          # 对话活跃状态锁, 防止重入
var _mod_dialogue_watchdog: Timer = null         # 看门狗定时器, 对话卡死时自动恢复
var _mod_dialogue_start_time: float = 0.0        # 对话开始时间(秒)


var mobile_touch_start: = false

var mobile_touch_duration_counter: = 0
var mobile_initial_positions: = []

var mobile_two_finger_distance: float = 0.0


signal location_light()
signal location_turn_off_light()

func _sync_management_hud() -> void:
    if not is_instance_valid(location_enter_interface_node) or not is_inside_tree():
        return
    var town := location_enter_interface_node.is_visible_in_tree()
    var panel := false
    for view in [location_enter_interface_node.industry_interface_node, location_enter_interface_node.market_interface_node,
            location_enter_interface_node.shop_interface_node, goods_exchange_interface_node.market_interface_node, mod_mine_interface_node, mod_lumber_mill_interface_node]:
        if is_instance_valid(view) and view.is_visible_in_tree():
            panel = true
            break
    GlobalMessageInterface.set_management_view(town, panel)
    var achievements := get_node_or_null("AchievementManager")
    if achievements != null:
        achievements.set_entry_visible(not town and not panel)


func _ready():
    if not Engine.is_editor_hint():
        location_enter_interface_node.visibility_changed.connect(_sync_management_hud)
        for view in [location_enter_interface_node.industry_interface_node, location_enter_interface_node.market_interface_node,
                location_enter_interface_node.shop_interface_node, goods_exchange_interface_node.market_interface_node]:
            if is_instance_valid(view):
                view.visibility_changed.connect(_sync_management_hud)
        tree_exiting.connect(GlobalMessageInterface.set_management_view.bind(false, false))

    GlobalMessageInterface.connect("important_message_box_close_sign", _important_message_box_close_follow_up)

    # MOD: 成就管理器 - 使用 load() 避免级联解析错误
    if not Engine.is_editor_hint():
        var _am_script = load("res://gd/global/AchievementManager.gd")
        if _am_script != null:
            var _am = _am_script.new()
            _am.name = "AchievementManager"
            add_child(_am)

    # MOD: [已移除] 测试按钮 "加100昙好感" — 测试版误发, 玩家可借此把昙好感刷到100
    # 昙好感清理由 WSData._mod_migrate_reset_chihiro_test_relation() 在加载存档时一次性完成
    # 正常获得的好感不受影响 (迁移用 mod_migration_flags 标记, 只执行一次)

    # MOD: [已移除] 测试按钮 "[测试]获得太刀飞鹰(全品质)" — 正式版清理,
    # 按钮与发放逻辑(_mod_create_hawk_tachi_test_button 等)已整体删除;
    # 太刀飞鹰(th_blunt_0008)按正常途径获取, 不再提供全品质直接发放入口

    # MOD: 拍卖行不通过注册新LocationConstants类型实现(const Dictionary只读, 无法运行时添加key)
    # 改为在match分支中拦截, 复用Grocery商店界面, 但商品来自goods_auction字段

    # MOD: 连接加入王国CG信号 (在对话过程中触发, 非对话结束)
    dialogue_interface_node.mod_show_join_country_cg_sign.connect(_mod_show_join_country_cg)


    _mod_init_moyan_command_hud()
    # MOD修复: 对话看门狗定时器 — 每5秒检查一次对话是否卡死
    _mod_dialogue_watchdog = Timer.new()
    _mod_dialogue_watchdog.name = "DialogueWatchdog"
    _mod_dialogue_watchdog.wait_time = 5.0
    _mod_dialogue_watchdog.autostart = true
    _mod_dialogue_watchdog.timeout.connect(_mod_dialogue_watchdog_tick)
    # process_mode设为ALWAYS, 确保游戏暂停时仍能运行
    _mod_dialogue_watchdog.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(_mod_dialogue_watchdog)

func _c_unhandled_input(event):
    if CommonUtils.platform_is_pc():
        if MouseUtils.check_mouse_left_click(event):
            if view_func_root_node.show_mode:
                return


            _player_move_land(common_camera_node.get_global_mouse_position())

        if Input.is_action_pressed("hide_menu"):
            canvas_layer_node.visible = not canvas_layer_node.visible
            GlobalMessageInterface.visible = not GlobalMessageInterface.visible
            for _location_node in city_root_node.get_children():
                _location_node.hide_or_show_tag(canvas_layer_node.visible)
            for _location_node in village_root_node.get_children():
                _location_node.hide_or_show_tag(canvas_layer_node.visible)
            for _location_node in castle_root_node.get_children():
                _location_node.hide_or_show_tag(canvas_layer_node.visible)
    else:
        _handle_mobile_control(event)

func _handle_mobile_control(_event: InputEvent):
    if _event is InputEventScreenTouch:
        if _event.pressed:
            mobile_touch_start = true
            mobile_touch_duration_counter = 0
            if mobile_initial_positions.size() < 2:
                mobile_initial_positions.append(_event.position)
        else:
            if mobile_initial_positions.size() == 1:

                if mobile_touch_start and mobile_touch_duration_counter < MobileConfig.CLICK_TOUCH_DURATION_COUNTER\
and (_event.position - mobile_initial_positions[0]).length_squared() < MobileConfig.CLICK_DISTANCE_MAX_SQUARE:

                    mobile_touch_start = false
                    if not view_func_root_node.show_mode:
                        _player_move_land(common_camera_node.get_global_mouse_position())

            if mobile_initial_positions.size() > 0:
                mobile_initial_positions.clear()
            mobile_touch_start = false
    elif _event is InputEventScreenDrag:
        if mobile_initial_positions.size() == 1 and (_event.position - mobile_initial_positions[0]).length_squared() > MobileConfig.CLICK_DISTANCE_MAX_SQUARE:
            mobile_touch_start = false


# bug8-sid: 读档后重建 sid 计数器 — 调用点(机制与锚点见 SoldierUtils.rebuild_sid_counter)
# 时序: GameRoot2._on_start_interface_recover_animation_part_01_finish_sign() 先 GlobalSave.apply_snapshot(),
# 再 _enter_world() → init(), 所以此处读档已完成, 且在任何队伍落地(MWTeam 初始化会补发 sid)之前。
# 只读扫描, 不改写任何存档数据。
func _rebuild_soldier_sid_counter_from_save() -> void:
    var _max_sid: int = 0
    if WSData.player_data is Dictionary:
        _max_sid = maxi(_max_sid, _get_team_max_sid(WSData.player_data.get("team", [])))
    if WSData.other_team_data is Dictionary:
        for _team_uid in WSData.other_team_data.keys():
            var _team_json = WSData.other_team_data[_team_uid]
            if _team_json is Dictionary:
                _max_sid = maxi(_max_sid, _get_team_max_sid(_team_json.get("team", [])))
    SoldierUtils.rebuild_sid_counter(_max_sid)

# bug8-sid: 取一队伍内已有的 max(sid), 无 sid 字段的旧存档成员计作 0
func _get_team_max_sid(_team) -> int:
    var _max_sid: int = 0
    if not (_team is Array):
        return _max_sid
    for _member in _team:
        if _member is Dictionary and _member.has("sid"):
            _max_sid = maxi(_max_sid, int(_member.sid))
    return _max_sid

func init(_world_data: Dictionary = {}) -> void :

    # bug8-sid: 调用点 — 读档已完成(见上方 _rebuild_soldier_sid_counter_from_save 注释), 先重建计数器再落地队伍
    _rebuild_soldier_sid_counter_from_save()

    _mod_log("init: START")
    GlobalCountryData.handle_country_data()
    _mod_log("init: handle_country_data done")

    # 不clear city_node_dic和WSLinkData, 这俩由_ready()填, init不触发_ready
    _mod_log("init: skip clear")

    # 同步扩展相机边界 (必须在玩家创建和相机跟随之前)
    # 否则玩家存档在岛屿(y>4000)时相机会崩溃
    if common_camera_node:
        common_camera_node.limit_bottom = EXPANDED_BOTTOM
    _mod_log("init: camera limit done")

    _reload_world_data(_world_data)
    _mod_log("init: reload_world_data done")


    map_size = Vector2(common_camera_node.limit_right, common_camera_node.limit_bottom)

    mwb_rain_root_node.update_size(map_size)
    _mod_log("init: rain update done")


    _init_all_location()
    _mod_log("init: init_all_location done")

    # 重新注册一遍, 保险
    for _root in [village_root_node, castle_root_node, city_root_node, special_location_root_node]:
        for _loc in _root.get_children():
            GlobalLocationData.set_location_node(_loc.get_location_code(), _loc)
    _mod_log("init: re-register done")

    # MOD: 在NPC队伍创建之前创建斯卡城, 确保GlobalLocationData.city_node_dic中有MWCity0009
    # 否则加载包含MWCity0009的存档时, NPC队伍可能引用不存在的城市节点导致闪退
    _place_island_city()
    _mod_log("init: place_island_city done")

    # MOD: 放置砍木场
    _place_lumber_mill()
    _mod_log("init: place_lumber_mill done")

    # MOD: 放置采矿场
    _place_mine()
    _mod_log("init: place_mine done")

    var _team_idx = 0
    for _team_data in WSData.other_team_data.values():
        # MOD: 旧存档里残留的不笑队伍不再生成(不笑改为征伐骑士对话获得)
        if str(_team_data.get("npc_team_code", "")) == NpcTeamConstants.NPC_TEAM_CODE.BUXIAO:
            print("[ModMigration] 世界初始化跳过旧“不笑”队伍")
            continue
        _mod_log("init: creating team #", _team_idx, "uid=", CommonUtils.get_value(_team_data, "uid", "?"))
        _init_mw_team(_team_data)
        _team_idx += 1
    _mod_log("init: init NPC teams done, count=", WSData.other_team_data.size())



    var _node = _init_mw_team(WSData.player_data)
    _mod_log("init: player team created")


    _connect_player_node_sign(_node)

    player_team_node = _node
    WSData.set_player_team_node(_node)
    _mod_log("init: player node connected")

    if _world_data.has("current_weather"):
        weather_executor_node.init(_world_data.current_weather, _world_data.rain_remain_counter)
        mwb_rain_root_node.update_weather(_world_data.current_weather)
        change_weather(_world_data.current_weather)
    _mod_log("init: weather done")

    # MOD: 通用提示Timer (必须在所有_mod_init_*之前创建, 因为init可能调用_mod_msg)
    if _mod_tip_timer == null:
        _mod_tip_timer = Timer.new()
        _mod_tip_timer.name = "ModTipTimer"
        _mod_tip_timer.wait_time = 3.0
        _mod_tip_timer.one_shot = true
        _mod_tip_timer.timeout.connect(func(): tip_node.chide())
        add_child(_mod_tip_timer)

    # MOD: 台风随机事件初始化 (在weather done之后)
    _mod_init_typhoon(_world_data)
    _mod_log("init: typhoon init done")

    # MOD: 恢复玩家区域标志 (从存档; 旧存档无此字段时用坐标兜底)
    if _world_data.has("mod_player_on_island"):
        _mod_player_on_island = bool(_world_data.get("mod_player_on_island", false))
    elif is_instance_valid(player_team_node):
        # 旧存档兜底: 用y坐标粗判 (主大陆y<3600, 岛屿y>4250)
        _mod_player_on_island = player_team_node.global_position.y > 4000.0
    _mod_log("init: player region restored, on_island=" + str(_mod_player_on_island))

    # MOD: 拍卖会周期初始化 (从存档恢复)
    _mod_init_auction_schedule(_world_data)
    _mod_log("init: auction schedule init done")

    var _facility_data = _world_data.get("mod_facility_auto")
    if _facility_data is Dictionary:
        EconomyFacilityAutoUtils.load_save_data(_facility_data)

    # MOD: 伐木场经营系统初始化 (从存档恢复)
    _mod_init_lumber_mill(_world_data)
    _mod_log("init: lumber mill init done")

    # MOD: 采矿场经营系统初始化 (从存档恢复)
    _mod_init_mine(_world_data)
    _mod_log("init: mine init done")

    # MOD v19: 铸钱厂经营系统初始化 (从存档恢复)
    _mod_init_mint(_world_data)
    _mod_log("init: mint init done")

    # MOD: 旧存档迁移 — 将假俘虏替换为真实俘虏数据 (参考监狱机制)
    _mod_migrate_prisoners_to_capture()
    _mod_log("init: prisoners migration done")

    # MOD: 验证工人列表与队伍/俘虏无重复, 清理残留标记
    _mod_validate_workers_integrity()
    _mod_log("init: workers integrity validation done")

    _register_wild_generate_area()
    _mod_log("init: register_wild done")

    mw_clock_and_day_light_controller_node.start()

    day_and_night_sync_node.start()
    _mod_log("init: clock start done")



    _camera_to_player()
    _mod_log("init: camera_to_player done")

    _refresh_upgrade_soldier_icon()

    m_world_left_info_area_node.refresh()
    m_world_left_info_area_node.speed_button_init()

    self.stop()
    _mod_log("init: stop done")





    bird_root_node.init(map_size)
    m_cloud_root_node.init(map_size)
    mw_top_box_node.update_day()
    _mod_log("init: birds/clouds done")


    _init_new_lord()
    _mod_log("init: init_new_lord done")

    WSData.refresh_wages()
    _mod_log("init: refresh_wages done")


    m_world_left_info_area_node.maybe_hide_train_and_camping_button()

    _handle_lord_disappear_bug()
    _mod_log("init: handle_lord_disappear done")

    # 正在坠机的修改 - 世界场景初始化完成后生成中立修女NPC
    _generate_neutral_nun_if_not_exist()
    _mod_log("init: generate_nun done")

    # MOD: 生成斗奴主NPC(阿尔塔利斯城外常驻, 奴隶对决主持人)
    TeamUtils.generate_slave_duel_host_if_not_exist(self)
    _mod_log("init: generate_slave_duel_host done")

    # MOD: 开局直接在沙漠生成征伐骑士(黑月教廷)
    _generate_conquest_knight_if_not_exist()
    _mod_log("init: generate_conquest_knight done")

    # 延迟执行新地图初始化, 确保NavigationServer和PhysicsServer完全就绪
    # 避免首次加载存档时修改导航多边形或创建碰撞体导致闪退
    # 经营支柱 M3 前置: 追踪面板和地图标记（只读 economy_data，不接任何玩法）
    _econ_track_setup()
    _mod_log("init: econ track setup done")

    call_deferred("_setup_new_map")
    _mod_log("init: DEFERRED setup_new_map queued")


    # MOD: 存档迁移后强制存档 (如清零昙好感), 延迟确保世界完全就绪后再保存
    if WSData.mod_migration_pending_save:
        WSData.mod_migration_pending_save = false
        if _mod_migration_save_timer == null:
            _mod_migration_save_timer = Timer.new()
            _mod_migration_save_timer.name = "ModMigrationSaveTimer"
            _mod_migration_save_timer.one_shot = true
            _mod_migration_save_timer.timeout.connect(_mod_do_force_save)
            add_child(_mod_migration_save_timer)
        _mod_migration_save_timer.start(1.0)
        _mod_log("init: migration save timer started (1s)")


# 经营支柱 M3 前置: 建追踪面板和地图标记（只建一次，读档重进时复用）
# 面板挂在 CanvasLayer/ModuleRoot 下（和 MWTopBox、Tip 同一层），标记挂在世界坐标下
func _econ_track_setup() -> void:
    if _econ_track_panel_node == null:
        var _panel_scene = load("res://tscn/game/interface/ws/EconomyTrackPanel.tscn")
        if _panel_scene != null:
            _econ_track_panel_node = _panel_scene.instantiate()
            _econ_track_panel_node.name = "EconomyTrackPanel"
            module_root_node.add_child(_econ_track_panel_node)
    if _econ_track_marker_root_node == null:
        var _marker_scene = load("res://tscn/game/map/EconomyTrackMarkerRoot.tscn")
        if _marker_scene != null:
            _econ_track_marker_root_node = _marker_scene.instantiate()
            _econ_track_marker_root_node.name = "EconomyTrackMarkerRoot"
            add_child(_econ_track_marker_root_node)
    if _econ_price_sign_root_node == null:
        var _sign_scene = load("res://tscn/game/map/EconomyPriceSignRoot.tscn")
        if _sign_scene != null:
            _econ_price_sign_root_node = _sign_scene.instantiate()
            _econ_price_sign_root_node.name = "EconomyPriceSignRoot"
            add_child(_econ_price_sign_root_node)
    if _econ_road_event_interface_node == null:
        _econ_road_event_interface_node = EconomyRoadEventInterface.new()
        _econ_road_event_interface_node.name = "EconomyRoadEventInterface"
        var _iface_root: Node = get_node_or_null("CanvasLayer/InterfaceRoot")
        if _iface_root == null and module_root_node != null and module_root_node.get_parent() != null:
            _iface_root = module_root_node.get_parent().get_node_or_null("InterfaceRoot")
        if _iface_root != null:
            _iface_root.add_child(_econ_road_event_interface_node)
        else:
            module_root_node.add_child(_econ_road_event_interface_node)


# MOD: 存档迁移后的强制存档回调, 确保清零结果与迁移标志被持久化到存档文件
func _mod_do_force_save() -> void:
    # 旧档首轮补驻军可能和迁移存档碰在一起。让已排队的队伍先分帧生成，
    # 最多等 60 个渲染帧。手动保存仍然同步排空队列。
    var slot: String = GlobalSave.current_save_code
    for frame in 60:
        if not TeamUtils.has_pending_team_factories():
            break
        await get_tree().process_frame
        if not is_inside_tree() or GlobalNode.mworld_scene != self or GlobalSave.current_save_code != slot:
            return
    if GlobalSave.save(false, false):
        print("[ModMigration] 迁移数据已强制存档完成")


# MOD: 旧存档迁移 — 将伐木场/采矿场的假俘虏替换为真实俘虏数据
# 旧版: 派俘虏到设施时创建假字典(uid=mod_prisoner_worker_...), 真俘虏留在capture中, 用prisoners_out计数
# 新版: 派俘虏时直接从capture移除真实俘虏到设施(参考监狱机制), 不再用prisoners_out
# 迁移逻辑:
#   1. 统计设施中的假俘虏数(uid以mod_prisoner/mine_prisoner开头)
#   2. 从capture末尾取同等数量的真实俘虏替换假俘虏
#   3. 不足的假俘虏直接移除(capture中已无足够俘虏)
#   4. 重置prisoners_out=0
func _mod_migrate_prisoners_to_capture() -> void:
    var _flag_key: String = "prisoners_to_capture_migrated"
    if WSData.mod_migration_flags.get(_flag_key, false):
        return

    var _capture: Array = WSData.get_capture()
    var _replaced_total: int = 0

    # 伐木场: 替换假俘虏
    var _lm_replaced: int = _mod_replace_fake_prisoners_in_workers(_mod_lumber_mill_workers, "mod_prisoner_worker_", _capture)
    _replaced_total += _lm_replaced

    # 采矿场: 替换假俘虏
    var _mine_replaced: int = _mod_replace_fake_prisoners_in_workers(_mod_mine_workers, "mod_mine_prisoner_worker_", _capture)
    _replaced_total += _mine_replaced

    if _replaced_total > 0:
        WSData.update_capture(_capture)
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)

    # 重置旧版计数器
    _mod_lumber_mill_prisoners_out = 0
    _mod_mine_prisoners_out = 0

    # 置位迁移标志
    WSData.mod_migration_flags[_flag_key] = true
    WSData.mod_migration_pending_save = true

    if _replaced_total > 0:
        print("[ModMigration] 俘虏数据迁移完成: 替换", _replaced_total, "个假俘虏为真实数据")


# 辅助: 替换工人列表中的假俘虏为真实俘虏
func _mod_replace_fake_prisoners_in_workers(_workers: Array, _fake_uid_prefix: String, _capture: Array) -> int:
    var _replaced: int = 0
    for _i in range(_workers.size() - 1, -1, -1):
        var _worker = _workers[_i]
        if not bool(_worker.get("is_prisoner", false)):
            continue
        var _uid: String = str(_worker.get("uid", ""))
        if not _uid.begins_with(_fake_uid_prefix):
            continue  # 真实俘虏, 不需要替换
        # 这是假俘虏, 用真实俘虏替换
        if _capture.is_empty():
            # capture中没有足够俘虏, 直接移除假俘虏
            _workers.remove_at(_i)
            print("[ModMigration] 移除无对应真实俘虏的假俘虏: ", _uid)
        else:
            var _real_prisoner: Dictionary = _capture.pop_back()
            _real_prisoner["is_prisoner"] = true
            _workers[_i] = _real_prisoner
            _replaced += 1
    return _replaced


# MOD: 验证工人列表完整性 — 每次加载存档后执行
# 1. 清理 player_data.team 中残留的 is_prisoner 标记 (士兵不应有此标记)
# 2. [已废弃] 按UID去重 — 士兵uid是兵种模板ID而非唯一实例ID, 同类型士兵共享同一uid,
#    按uid去重会误删所有与队伍同类型的设施工人(一天少100+工人的元凶), 已全部移除
func _mod_validate_workers_integrity() -> void:
    var _team: Array = WSData.player_data.team

    # === 1. 清理队伍中残留的 is_prisoner 标记 (安全操作, 保留) ===
    var _cleaned_flags: int = 0
    for _soldier in _team:
        if _soldier is Dictionary and _soldier.has("is_prisoner"):
            _soldier.erase("is_prisoner")
            _cleaned_flags += 1
    if _cleaned_flags > 0:
        print("[MapMod] 验证: 清理队伍中残留is_prisoner标记: ", _cleaned_flags, "个")

    # MOD修复(根本原因): 移除以下三段按UID匹配的删除逻辑 —
    # (原2-4) 从设施工人列表移除与队伍/俘虏UID重复的工人
    # (原5) 从capture中移除与设施俘虏工人UID重复的俘虏
    # 原因: generate_simple_json_list()证实同批招募的N个士兵共用同一uid(兵种模板ID),
    # 只要玩家队伍里留有1个同类型士兵(或capture里有1个同类型俘虏),
    # 设施中所有同类型工人都会被误判为"重复"而删除, 且删除时无任何玩家提示,
    # 这正是"只显示走丢1个, 实际一天少100+"的根本原因。
    # 工人派入/召回时已在两侧列表做真实数据移动, 不存在真实的实例重复, 无需去重。
    print("[MapMod] 验证: 伐木场工人=", _mod_lumber_mill_workers.size(), " 采矿场工人=", _mod_mine_workers.size(), " (按UID去重已禁用: uid非唯一实例ID)")

    if _cleaned_flags > 0:
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)
        # 标记需要保存
        WSData.mod_migration_pending_save = true


# 辅助: 从工人列表中移除与队伍/俘虏UID重复的条目
# MOD修复(根本原因): 此函数原本"移除与队伍/俘虏UID重复的工人", 但士兵uid是兵种模板ID
# (generate_simple_json_list证实: 同批招募的N个士兵共用同一uid), 按uid匹配无法区分
# "同一实例重复"和"不同士兵恰好同类型", 导致只要队伍留1个同类型士兵,
# 设施中所有同类型工人全部被静默删除 — 这就是"显示走丢1个实际少100+"的元凶。
# 已改为仅诊断统计, 不再删除任何数据。保留函数避免调用处报错。
func _mod_remove_duplicate_workers(_workers: Array, _team_uids: Dictionary, _capture_uids: Dictionary, _facility_name: String) -> int:
    # 仅统计同类型数量用于日志观察, 绝不删除
    var _type_match_count: int = 0
    for _worker in _workers:
        if _worker is Dictionary:
            var _uid: String = str(_worker.get("uid", ""))
            if _uid != "" and _team_uids.has(_uid):
                _type_match_count += 1
    if _type_match_count > 0:
        print("[MapMod] 诊断: ", _facility_name, "有", _type_match_count, "名工人与队伍兵种相同(uid=", "共类型, 非重复实例", "), 已按设计保留不去重")
    return 0


# MOD: 每日结算前的诊断检查 [已改为仅诊断, 不再删除]
# 原设计意图: 移除与队伍/俘虏UID重复的工人, 防止存档异常
# MOD修复(根本原因): 士兵uid是兵种模板ID而非唯一实例ID(同类型士兵共享同一uid),
# 按uid去重会把"队伍里恰好留有同类型士兵"误判为重复, 静默删除设施中所有同类型工人。
# 派兵/召回流程本身已在两侧列表做真实数据移动, 不存在实例重复, 此函数不再执行删除。
func _mod_purge_duplicate_workers_daily(_workers: Array, _facility_name: String) -> void:
    var _team: Array = WSData.player_data.team
    # 仅统计同类型数量用于日志观察, 绝不删除
    var _team_uids: Dictionary = {}
    for _s in _team:
        if _s is Dictionary:
            var _uid: String = str(_s.get("uid", ""))
            if _uid != "":
                _team_uids[_uid] = true
    var _type_match_count: int = 0
    for _worker in _workers:
        if _worker is Dictionary:
            var _uid: String = str(_worker.get("uid", ""))
            if _uid != "" and _team_uids.has(_uid):
                _type_match_count += 1
    if _type_match_count > 0:
        print("[MapMod] 诊断: ", _facility_name, "有", _type_match_count, "/", _workers.size(), "名工人与队伍兵种同类型(共享uid, 非重复实例), 保留不去重")
    return


func _generate_neutral_nun_if_not_exist() -> void:
    var _npc_team_code: String = NpcTeamConstants.NPC_TEAM_CODE.NEUTRAL_NUN
    # 检查是否已生成过（存档中记录）
    if not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_npc_team_code):
        GlobalNpcTeamData.spawn_trigger_power_value_data[_npc_team_code] = {
            "current_value": 0, 
            "is_team_exist": false, 
        }
    var _data: Dictionary = GlobalNpcTeamData.spawn_trigger_power_value_data.get(_npc_team_code)
    if _data.is_team_exist:
        return
    var _success: bool = generate_neutral_nun_team()
    if _success:
        _data.is_team_exist = true

# MOD: 开局直接在沙漠生成征伐骑士(黑月教廷) — 新游戏时立即生成, 读档时尊重存档状态
func _generate_conquest_knight_if_not_exist() -> void:
    var _ck_code: String = NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT
    if not GlobalNpcTeamData.spawn_trigger_power_value_data.has(_ck_code):
        GlobalNpcTeamData.spawn_trigger_power_value_data[_ck_code] = {
            "current_value": 0, 
            "is_team_exist": false, 
            "is_revival_allowed": true, 
        }
    var _ck_data: Dictionary = GlobalNpcTeamData.spawn_trigger_power_value_data[_ck_code]
    # 已存在(存档中存活), 跳过
    if _ck_data.get("is_team_exist", false):
        return
    # 有死亡记录(被击败过), 让10天复活机制处理, 不强制生成
    if _ck_data.has("death_days"):
        return
    # 新游戏: 直接在沙漠随机位置生成
    var _success: bool = generate_villain_boss_team(_ck_code)
    if _success:
        _ck_data.current_value = 0
        _ck_data.is_team_exist = true
        _mod_log("init: 征伐骑士(黑月教廷)已在沙漠生成")


func stop():
    GlobalTimeControl.time_normal()
    get_tree().paused = true

    if is_first_stop:
        PhysicsServer2D.set_active(true)
        is_first_stop = false

    mw_clock_and_day_light_controller_node.stop()
    tip_node.cshow(TIP_ENUM.PAUSE)

func stop_include_camera():
    stop()
    _forbid_operation()

func run():
    get_tree().paused = false


    mw_clock_and_day_light_controller_node.restart()
    common_camera_node.func_open()
    input_area_node.run()










    if not [
        MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.IDLE, 
        MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.TRAIN, 

        MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.THINKING
    ].has(TeamUtils.get_player_action_status()):
        tip_node.chide()

func stop_and_show_module():
    m_world_left_info_area_node.stop_button()

    _show_module()

func stop_and_hide_module() -> void :
    m_world_left_info_area_node.stop_button()
    stop_include_camera()
    _hide_button_module_root()

func _show_module():
    common_camera_node.func_open()
    _show_button_module_root()
    input_area_node.run()


func create_team(_team_json: Dictionary):
    _init_mw_team(_team_json)


    WSData.save_other_team(_team_json)


# MOD: NPC队伍生成薄委托入口 — 生成决策/取点等业务逻辑在 TeamUtils, 此处仅负责把队伍落入世界
func spawn_npc_team(_team_json: Dictionary) -> void:
    create_team(_team_json)


func switch_back():
    m_world_left_info_area_node.stop_button()
    m_world_left_info_area_node.refresh()



    stop_and_show_module()


    var _battle_data: Dictionary = _handle_player_battle_end()


    if CommonUtils.get_value(_battle_data, "need_plus_morality_value", false):
        var _ally_relation_gain_after_battle_factor: float = CommonUtils.get_value(_battle_data, "ally_relation_gain_after_battle_factor", 0.0)
        SoldierUtils.plus_player_morality_value(_ally_relation_gain_after_battle_factor)


    _camera_to_player()
    _refresh_upgrade_soldier_icon()
    _refresh_player_team_info()

    if player_team_node.get_count() == 0:
        player_team_node.hide()

        _on_main_menu_button_pressed(true)
        player_path_line_node.hide()


        GlobalTempData.reset_mult_battle_data()
        return
    else:
        if GlobalPlayerConfig.is_auto_save and CommonUtils.get_value(_battle_data, "need_auto_save", true):
            GlobalSave.save(true, true)


    # BUGFIX-B: bug7-撤退不加声望 — 5.0原版此处无条件加"胜利声望", 撤退/战败返回世界时也照加;
    # 改为只有战斗结果为 VICTORY 才加, 判定与 _handle_player_battle_end() 内对 enemy 结算的写法保持一致
    # (撤退/战败时 mult_battle_victory_reputation_value 在开战时已被 init_by_team_node 算出非0值, 故必须靠结果判定拦截)
    if GlobalTempData.player_battle_result == BattleConstants.BATTLE_RESULT_ENUM.VICTORY:
        WSData.plus_player_reputation_value(GlobalTempData.mult_battle_victory_reputation_value)
    # BUGFIX: bug7补强——判定后立即重置结果标志。player_battle_result 只在战斗分出胜负(is_mult_turn_end)时写入,
    # 主动撤退(未分胜负)不写入, 会沿用上次的 VICTORY 误加声望; 此处消费后重置, 下次未分胜负的战斗 result=DEFEAT 不误加
    GlobalTempData.player_battle_result = BattleConstants.BATTLE_RESULT_ENUM.DEFEAT


    # MOD: 奴隶对决(v37三方混战, 单场制) — 观战归来消费冠军播报并显示
    # 播报由BattleScene结算时暂存于DialogueCustomUtils静态变量, 读后即清
    # 观战战斗不产出声望/战利品(victory_reputation已被reset_mult_battle_data清零)
    var _duel_result_msg: String = DialogueCustomUtils.duel_host_consume_result_message()
    if _duel_result_msg != "":
        GlobalMessageInterface.show_center_message(_duel_result_msg, 4.5)


    if CommonUtils.get_value(_battle_data, "event_end", false):
        GlobalEventData.remove_active_event(_battle_data.event_code)


    if _battle_data.has("battle_win_dialogue"):
        var _gd_node: BaseDialogue = CommonUtils.load_gd(_battle_data.battle_win_dialogue)
        var dialogue_template: Dictionary = _gd_node.get_current_dialogue_template()
        dialogue_interface_node.cshow()
        # MOD修复: 设置对话活跃状态锁
        _mod_dialogue_active = true
        _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        # BUG FIX: 在init前设置GlobalTempData, 防止str_from_func使用残留数据
        var _win_b_info: Dictionary = DialogueUtils.get_dialogue_info(_gd_node.get_hero_uid())
        GlobalTempData.update_dialogue_info(player_team_node.get_dialogue_info(), _win_b_info)
        dialogue_interface_node.init(dialogue_template, player_team_node.get_dialogue_info(), _win_b_info)


    if GlobalTempData.mw_team_node_to_thank != null:
        dialogue_interface_node.cshow()
        # MOD修复: 设置对话活跃状态锁
        _mod_dialogue_active = true
        _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        # BUG FIX: 在init前设置GlobalTempData, 防止str_from_func使用残留数据
        var _thank_a_info: Dictionary = player_team_node.get_dialogue_info()
        var _thank_b_info: Dictionary = GlobalTempData.mw_team_node_to_thank.get_dialogue_info()
        GlobalTempData.update_dialogue_info(_thank_a_info, _thank_b_info)
        dialogue_interface_node.init(
            GlobalTempData.mw_team_node_to_thank.get_after_battle_thank_dialogue_template(
                GlobalTempData.ally_relation_gain_after_battle_factor
            ), 
            _thank_a_info, 
            _thank_b_info
        )

        GlobalTempData.mw_team_node_to_thank = null
        GlobalTempData.ally_relation_gain_after_battle_factor = 0.0


    GlobalTempData.reset_mult_battle_data()

func get_is_show_mode():
    return view_func_root_node.show_mode

func get_zoom():
    return common_camera_node.zoom

func update_terrain_type_info(_terrain_type: int) -> void :
    mw_top_box_node.update_ferrain_type(_terrain_type)

func get_save_data():
    return {


        "current_weather": weather_executor_node.current_weather, 
        "rain_remain_counter": weather_executor_node.rain_remain_counter, 
        "wild_area_data": _get_wild_area_save_data(), 
        "is_day": is_day, 
        # MOD: 台风随机事件持久化
        "mod_typhoon_active": _mod_typhoon_active,
        "mod_typhoon_end_day": _mod_typhoon_end_day,
        "mod_typhoon_prev_weather": _mod_typhoon_prev_weather,
        # MOD: 玩家区域标志持久化 (台风损失判断用)
        "mod_player_on_island": _mod_player_on_island,
        # MOD: 拍卖会周期持久化 (15天一次, 持续3天)
        "mod_auction_next_start_day": _mod_auction_next_start_day,
        "mod_auction_is_active": _mod_auction_is_active,
        "mod_auction_end_day": _mod_auction_end_day,
        # MOD: 伐木场经营系统持久化
        "mod_lumber_mill_owned": _mod_lumber_mill_owned,
        "mod_lumber_mill_rent_end_day": _mod_lumber_mill_rent_end_day,
        "mod_lumber_mill_capacity": _mod_lumber_mill_capacity,
        "mod_lumber_mill_workers": _mod_lumber_mill_workers.duplicate(true),
        "mod_lumber_mill_food": _mod_lumber_mill_food.duplicate(true),
        "mod_lumber_mill_wood": _mod_lumber_mill_wood,
        "mod_lumber_mill_food_depleted": _mod_lumber_mill_food_depleted,
        "mod_lumber_mill_prisoners_out": _mod_lumber_mill_prisoners_out,
        # MOD v2: 伐木场经营限制系统状态
        "mod_lumber_mill_forest_stock": _mod_lumber_mill_forest_stock,
        "mod_lumber_mill_tool_durability": _mod_lumber_mill_tool_durability,
        "mod_lumber_mill_morale": _mod_lumber_mill_morale,
        # MOD: 采矿场经营系统持久化
        "mod_mine_owned": _mod_mine_owned,
        "mod_mine_rent_end_day": _mod_mine_rent_end_day,
        "mod_mine_capacity": _mod_mine_capacity,
        "mod_mine_workers": _mod_mine_workers.duplicate(true),
        "mod_mine_food": _mod_mine_food.duplicate(true),
        "mod_mine_food_depleted": _mod_mine_food_depleted,
        "mod_mine_prisoners_out": _mod_mine_prisoners_out,
        "mod_mine_tool_durability": _mod_mine_tool_durability,
        "mod_mine_morale": _mod_mine_morale,
        "mod_mine_ore_stock": _mod_mine_ore_stock.duplicate(true),
        "mod_mine_vein_stock": _mod_mine_vein_stock,
        "mod_mine_depth": _mod_mine_depth,
        "mod_mine_timber_support": _mod_mine_timber_support,
        "mod_mine_water_level": _mod_mine_water_level,
        # MOD v3: 矿场与伐木场风口及三段式托管持久化
        "mod_facility_auto": EconomyFacilityAutoUtils.get_save_data(),
        "mod_last_lm_settlement_day": _mod_last_lm_settlement_day,
        "mod_last_lm_regen_day": _mod_last_lm_regen_day,
        "mod_last_mine_settlement_day": _mod_last_mine_settlement_day,
        # MOD v32: 铸钱厂经营系统持久化(每村独立) — loc_code -> 该村数据
        "mod_mint_loc_data": _mod_mint_export_loc_data(),
        "mint_contract": _mint_contract.duplicate(true),
    }

func update_player_path_line_points(_points: PackedVector2Array) -> void :





    player_path_line_node.cshow()
    player_path_line_node.points = _points

func is_input_active() -> bool:
    return input_area_node.is_c_active()


func generate_villain_boss_team(_npc_team_code: String) -> bool:
    var _villain_boss_config: = NpcTeamConfig.get_villain_boss_config(_npc_team_code)
    if _villain_boss_config == null or _villain_boss_config.is_empty():
        return false

    var _team_small_type: String = _villain_boss_config.team_small_type
    # MOD: 征伐骑士(黑月教廷)使用沙漠区域生成位置, 但阵营为独立的黑月教廷
    var _position_type: String = _team_small_type
    if _npc_team_code == NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT:
        _position_type = MWTeamConstants.TEAM_SMALL_TYPE_ENUM.DESERT_BANDITS
    var _position: Vector2 = _get_npc_team_random_position(_position_type)

    if _position == Vector2.ZERO:
        # 正在坠机的修改 - 输出日志帮助排查
        print_debug("[Boss生成] %s (类型:%s) 找不到生成位置，检查是否有对应的WildSoldierGenerateArea" % [_npc_team_code, _team_small_type])
        return false

    var _team_json: Dictionary = TeamUtils.generate_villain_boss_team_json(_npc_team_code, _position)
    create_team(_team_json)

    # 正在坠机的修改 - 输出日志确认boss生成位置
    print_debug("[Boss生成] %s 成功生成于位置: %s" % [_npc_team_code, str(_position)])

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_team_json.team_name]
    )

    return true

# 正在坠机的修改 - 生成帝国联盟军队伍（在玩家周围）
func generate_imperial_union_army_team(_npc_team_code: String) -> bool:
    var _position: Vector2 = _get_imperial_union_army_position()
    if _position == Vector2.ZERO:
        return false

    var _team_json: Dictionary = TeamUtils.generate_villain_boss_team_json(_npc_team_code, _position)

    # 性能(第十一轮): 430 人的队伍建一支要 80~110 毫秒, 两支队都直接建在天亮帧里就是 365 毫秒。
    # 改成排队建队: 队伍数据当帧生成(与原来同一时刻、同一随机数消耗), 建队交给每帧一支的队列。
    # 队伍内容/位置/编号/出现条件都不变, 只是晚几帧出现在世界上。
    TeamUtils.queue_team_factory(func() -> void:
        create_team(_team_json)
    )

    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR, 
        [_team_json.team_name]
    )

    return true

# 正在坠机的修改 - 获取帝国联盟军生成位置（玩家周围几百像素）
func _get_imperial_union_army_position() -> Vector2:
    var _player_position: Vector2 = WSData.get_player_team_node().global_position
    var _random_angle: float = deg_to_rad(CommonUtils.random_num2(0, 360))
    var _random_distance: float = CommonUtils.random_num2(300, 600)
    var _result_position: Vector2 = _player_position + Vector2.RIGHT.rotated(_random_angle) * _random_distance

    # 确保不超出地图边界
    _result_position.x = clampf(_result_position.x, 50, map_size.x - 50)
    _result_position.y = clampf(_result_position.y, 50, map_size.y - 50)

    return _result_position

# 正在坠机的修改 - 校验指定npc_team_code的队伍是否真实存在于场上
# 用于清理旧存档中is_team_exist残留true但队伍已消失的脏数据
func is_npc_team_alive(_npc_team_code: String) -> bool:
    if not is_instance_valid(team_root_node):
        return true
    for _child in team_root_node.get_children():
        if _child is MWTeam and is_instance_valid(_child) \
        and _child.get_npc_team_code() == _npc_team_code:
            return true
    return false

# BUGFIX-不笑清场: 搬 v60x 的 _mod_remove_all_buxiao_team_nodes(原重制版完全没搬,
# 导致旧档/异常时序下不笑的残留队伍节点清不掉)
func _mod_remove_all_buxiao_team_nodes() -> void :
    if not is_instance_valid(team_root_node):
        return
    for _child in team_root_node.get_children():
        if _child is MWTeam and is_instance_valid(_child) \
        and _child.get_npc_team_code() == NpcTeamConstants.NPC_TEAM_CODE.BUXIAO:
            WSData.delete_team_data(_child.get_uid())
            _child.queue_free()

# 正在坠机的修改 - 生成中立修女NPC队伍
func generate_neutral_nun_team() -> bool:
    var _npc_team_code: String = NpcTeamConstants.NPC_TEAM_CODE.NEUTRAL_NUN
    var _villain_boss_config: = NpcTeamConfig.get_villain_boss_config(_npc_team_code)
    if _villain_boss_config == null or _villain_boss_config.is_empty():
        return false

    # 正在坠机的修改 - 出生在玩家出生地(Vector2(1000,800))附近50像素
    var _player_origin: Vector2 = Vector2(1000, 800)
    var _random_angle: float = deg_to_rad(CommonUtils.random_num2(0, 360))
    var _random_distance: float = CommonUtils.random_num2(10, 50)
    var _position: Vector2 = _player_origin + Vector2.RIGHT.rotated(_random_angle) * _random_distance

    _position.x = clampf(_position.x, 50, map_size.x - 50)
    _position.y = clampf(_position.y, 50, map_size.y - 50)

    var _team_json: Dictionary = TeamUtils.generate_villain_boss_team_json(_npc_team_code, _position)

    # 正在坠机的修改 - 修女像商队一样在罗奥和塞娜之间行走(不进城不交易)
    _team_json.origin_location_code = "MWCity0001"
    _team_json.target_location_code = "MWCity0003"
    if not _team_json.has("behavior_data"):
        _team_json.behavior_data = {}
    _team_json.behavior_data["nun_current_target"] = "MWCity0003"

    create_team(_team_json)

    return true

func create_lord_team(_team_json: Dictionary) -> void :
    create_team(_team_json)
    WSData.save_lord_data(_team_json.leader_uid, _team_json.uid)

# 性能(第十一轮): 领主复活建队改走排队(每帧建一支)。复活当天可能一次复活 8~9 支,
# 每支 13~60 毫秒, 叠在天亮帧里就是 113 毫秒的尖峰。
# 这里把「建队 + 登记 lord_data」整体排进队列, 执行顺序与 create_lord_team 完全一致
# (先建队再登记 lord_data), 只是晚几帧。复活日期/地点/队伍内容仍由调用方当帧算好。
func queue_create_lord_team(_team_json: Dictionary) -> void :
    TeamUtils.queue_team_factory(func() -> void:
        create_lord_team(_team_json)
    )

func get_day_light_color() -> Color:
    return mw_clock_and_day_light_controller_node.get_day_light_color()

func hide_player_path_line() -> void :



    player_path_line_node.chide()

func tip_cshow_camping() -> void :
    tip_node.cshow(TIP_ENUM.CAMPING)


func _init_new_lord() -> void :
    for _lord_hero_uid: String in LordConfig.LORD_CONFIG.keys():
        var _lord_config: Dictionary = LordConfig.LORD_CONFIG.get(_lord_hero_uid)
        if not _lord_config.active:
            continue

        if WSData.lord_data.has(_lord_hero_uid):
            continue

        _init_new_lord_by_hero_uid(_lord_hero_uid)

func _init_new_lord_by_hero_uid(_hero_uid: String) -> void :

    SoldierUtils.repair_lord_json(_hero_uid)

    var _team_json: Dictionary = TeamUtils.generate_lord_team_json(_hero_uid)

    create_lord_team(_team_json)


func _forbid_operation() -> void :
    common_camera_node.func_close()
    input_area_node.stop()

func _get_npc_team_random_position(_team_small_type: String) -> Vector2:
    var _alternative_area_node_list: = []
    var _result_position: = Vector2.ZERO

    for _node: WildSoldierGenerateArea in wild_soldier_generate_area_root_node.get_children():
        if _node.wild_team_type == _team_small_type:
            _alternative_area_node_list.append(_node)

    # 如果没有找到对应生成区域，返回Vector2.ZERO让调用方终止生成
    if _alternative_area_node_list.is_empty():
        return Vector2.ZERO

    for _index in range(10):
        _result_position = _alternative_area_node_list.pick_random().get_random_point()
        if CommonUtils.get_distance_square2(_result_position, WSData.get_player_team_node().global_position) < 200 * 200:

            continue

        return _result_position

    return Vector2.ZERO

func _refresh_player_team_info() -> void :
    player_team_node.refresh_team_info(false)
    m_world_left_info_area_node.refresh()


func _get_wild_area_save_data() -> Dictionary:
    var _save_data: = {}
    for _node: WildSoldierGenerateArea in wild_soldier_generate_area_root_node.get_children():
        _save_data[_node.name] = _node.get_save_data()

    return _save_data

func _load_wild_area_save_data(_save_data: Dictionary) -> void :
    for _node: WildSoldierGenerateArea in wild_soldier_generate_area_root_node.get_children():
        if _save_data.has(_node.name):
            _node.load_save_data(_save_data.get(_node.name))

func _reload_world_data(_world_data: Dictionary) -> void :






    var _day_ratio: float = WSData.system_counter - int(WSData.system_counter)

    mw_clock_and_day_light_controller_node.update_init_seek(_day_ratio)

    if _world_data.has("wild_area_data"):
        _load_wild_area_save_data(_world_data.wild_area_data)

    if _world_data.has("is_day"):
        is_day = _world_data.is_day

func _view_mode_unchoose():
    if view_choose_team_node != null:
        view_choose_team_node.view_mode_unchoose()
    if view_choose_location_node != null:
        view_choose_location_node.view_mode_unchoose()

    view_choose_team_node = null
    view_choose_location_node = null


func _register_wild_generate_area():
    WSData.register_wild_generate_area(wild_soldier_generate_area_root_node.get_children())

func _camera_to_player():
    common_camera_node.move_immediately(player_team_node.global_position)


func _handle_player_battle_end() -> Dictionary:
    var _battle_uid = GlobalTempData.current_battle_uid
    player_team_node.clear_battle_data()

    # MOD: 防重复调用——立即清空 current_battle_uid，避免快速点击按钮导致二次调用时
    # battle_data 已删除、handle_battle_end 未执行（驻军不刷新守军的根因）
    GlobalTempData.current_battle_uid = ""

    if StringUtils.is_empty(_battle_uid):
        return {}

    # MOD修复: 战斗数据可能已被战斗场景删除(如观战对决), get_battle_data对缺失id返回null,
    # 直接赋值给Dictionary类型变量会运行时报错并中断整个switch_back → 判空兜底
    var _battle_data: Dictionary = {}
    if WSData.has_battle_id(_battle_uid):
        _battle_data = WSData.get_battle_data(_battle_uid)

    var _load_by_team_node: bool = CommonUtils.get_value(_battle_data, "load_by_team_node", true)
    if not _load_by_team_node:
        WSData.delete_battle_data(_battle_uid)
        return _battle_data


    var _battle_node_dic = WSData.get_battle_team_type_info(
        _battle_uid, WSData.get_player_team_node().get_uid()
    )

    WSData.delete_battle_data(_battle_uid)


    if GlobalTempData.player_battle_result == BattleConstants.BATTLE_RESULT_ENUM.VICTORY:
        # 经营支柱 M3: 记下被打败的敌方 NPC 队伍代码（悬赏用）。
        # 要在原有结算之前取：结算后敌方队伍节点可能已经被删
        var _econ_defeated_npc_team_codes: Array = EconomyBountyUtils.collect_npc_team_codes(_battle_node_dic.enemy)

        BattleUtils.handle_battle_end(
            _battle_node_dic.enemy, 
            BattleConstants.BATTLE_RESULT_ENUM.DEFEAT
        )


        var _ally_relation_gain_after_battle_factor: float = CommonUtils.get_value(_battle_data, "ally_relation_gain_after_battle_factor", 0.0)
        BattleUtils.handle_battle_end(
            _battle_node_dic.ally, 
            BattleConstants.BATTLE_RESULT_ENUM.VICTORY, 
            _ally_relation_gain_after_battle_factor
        )



        var _dialogue_team_node: MWTeam = null
        for _mw_team_node: MWTeam in _battle_node_dic.ally:
            if _mw_team_node.get_active_nop() > 0:
                _dialogue_team_node = _mw_team_node
                break

        GlobalTempData.mw_team_node_to_thank = _dialogue_team_node
        GlobalTempData.ally_relation_gain_after_battle_factor = _ally_relation_gain_after_battle_factor

        # 经营支柱 M3: 悬赏结算。接在原有结算（战利品、俘虏）之后，胜负用上面已有的判定，不另算
        EconomyBountyUtils.on_player_battle_victory(_econ_defeated_npc_team_codes)
        # 经营支柱 2a: 临时雇佣兵对赌 — 打赢一场记一场，满 3 场退一半定钱
        EconomyHireUtils.on_player_battle_victory()
    else:

        BattleUtils.handle_battle_end(
            _battle_node_dic.ally, 
            BattleConstants.BATTLE_RESULT_ENUM.DEFEAT
        )
        # 玩家中途援救失利时，原本已接战的胜方不能留在已删除的战斗中。
        for opponent in _battle_node_dic.enemy:
            if is_instance_valid(opponent) and not opponent.is_queued_for_deletion() and opponent.get_current_battle_id() == _battle_uid:
                opponent.handle_battle_end(BattleConstants.BATTLE_RESULT_ENUM.VICTORY)

    return _battle_data

func _init_all_location():
    for _child in village_root_node.get_children():
        _init_location(_child)

    for _child in castle_root_node.get_children():
        _init_location(_child)

    for _child in city_root_node.get_children():
        _init_location(_child)

    for _child in special_location_root_node.get_children():
        _init_location(_child)


    if not is_day:
        _location_light()

func _init_location(_location_node):
    _location_node.init(WSLocationData.city_data.get(_location_node.name))
    _location_node.connect("choose", _choose_location)
    self.connect("location_light", _location_node.light)
    self.connect("location_turn_off_light", _location_node.turn_off_light)
    _location_node.connect("mobile_drag_sign", common_camera_node.mobile_drag_event)
    _location_node.connect("update_camera_zoom_sign", common_camera_node.update_zoom)


func _connect_player_node_sign(_player_node: MWTeam):
    _player_node.connect("player_meet_sign", _player_meet)
    _player_node.connect("reach_point_sign", _player_reach_point)
    _player_node.connect("enter_location_sign", _player_enter_location)
    _player_node.connect("in_location_sign", _player_in_location)
    _player_node.connect("exit_location_begin_sign", _player_exit_location_begin)
    _player_node.connect("exit_location_end_sign", _player_exit_location_end)
    _player_node.connect("path_points_update_sign", update_player_path_line_points)

func _player_reach_point() -> void :
    m_world_left_info_area_node.stop_button()
    _check_port_teleport()

func _player_enter_location(_location_code: String) -> void :

    # 经营支柱 2a: 临时雇佣兵到期前 10 天，佣兵队长主动找你说话（对话在 _player_in_location 里弹）
    _econ_captain_talk_contract_id = EconomyHireUtils.get_captain_talk_contract_id()

    _forbid_operation()
    _hide_button_module_root()
    player_path_line_node.chide()
    var _location_data: Dictionary = WSLocationData.get_location_data(_location_code)

    var _content = ""
    var _need_show_center_message: = true
    match _location_data.type:
        LocationConstants.LOCATION_TYPE_ENUM.CITY:
            _content = CommonConstants.MESSAGE_ENUM.ENTER_CITY
            # MOD: 成就追踪 — 记录访问城市
            AchievementMetaDataUtils.add_visited_city(_location_code)
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _content = CommonConstants.MESSAGE_ENUM.ENTER_VILLAGE
            _need_show_center_message = false
        LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            _content = CommonConstants.MESSAGE_ENUM.ENTER_CASTLE
        LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION:
            _content = "正在进入" + _location_data.name + "..."
            _need_show_center_message = false

    if _need_show_center_message:
        GlobalMessageInterface.show_center_message(_content, 0);


    m_world_left_info_area_node.hide_train_and_camping_button()

    # 经营支柱 3a: 到了这座城，核对一下老板娘说过的行情（不符就退钱、发消息）
    EconomyIntelUtils.on_player_enter_location(_location_code)

func _player_in_location() -> void :
    GlobalMessageInterface.hide_center_message()

    if module_root_node.visible:
        _hide_button_module_root()


    _show_enter_location_interface()
    GlobalTempData.set_current_location_code(choose_location_node.get_location_code())

    choose_location_node.refresh_goods_and_money_and_recruit()

    choose_location_node.refresh_npc_info()

    # 经营支柱 2a: 进据点后，佣兵队长该说话就说话（有事件对话时让位，下次进据点再问）
    _econ_maybe_show_captain_talk()

func _player_exit_location_begin(_location_code: String) -> void :


    # 经营支柱 M2: 离开据点时结算一趟行商（满足条件就弹一次小结）
    EconomyTripUtils.on_player_leave_location(_location_code)

    var _location_data: Dictionary = WSLocationData.get_location_data(_location_code)

    var _content = ""
    var _need_show_center_message: = true
    match _location_data.type:
        LocationConstants.LOCATION_TYPE_ENUM.CITY:
            _content = CommonConstants.MESSAGE_ENUM.EXIT_CITY
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            _content = CommonConstants.MESSAGE_ENUM.EXIT_VILLAGE
            _need_show_center_message = false
        LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            _content = CommonConstants.MESSAGE_ENUM.EXIT_CASTLE
        LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION:
            _content = "正在离开" + _location_data.name + "..."
            _need_show_center_message = false

    if _need_show_center_message:
        _forbid_operation()
        _hide_button_module_root()
        GlobalMessageInterface.show_center_message(_content, 0)

func _player_exit_location_end(_location_code: String) -> void :
    player_path_line_node.cshow()

    var _location_type: = LocationUtils.get_location_type(_location_code)

    if not [
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE, 
        LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION
    ].has(_location_type):
        _show_module()
        GlobalMessageInterface.hide_center_message()

    # MOD: 离开斯卡城时, 重置拍卖行入场券状态 (入场券仅停留期间有效)
    if _location_code == ISLAND_CITY_CODE:
        _mod_auction_reset_tickets()
        print("[MapMod] 已离开斯卡城, 拍卖行入场券已重置")

    if GlobalPlayerConfig.is_auto_save:
        GlobalSave.save(true, true)

var temp_join_battle_team_info: Dictionary = {}


func _player_meet(_meet_node: MWTeam):
    # MOD修复: 对话重入保护 — 如果对话已在进行中, 直接返回, 防止状态机混乱
    if _mod_dialogue_active:
        return
    if not is_instance_valid(_meet_node):
        return
    _mod_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0

    player_team_node.change_status_to_idle()
    player_meet_node = _meet_node

    # MOD: 征伐骑士BOSS — 使用内嵌对话模板(无外部对话文件), 对话后选择开战
    if player_meet_node.get_leader_uid() == "mod_boss_conquest_knight":
        dialogue_interface_node.cshow()
        m_world_left_info_area_node.disable_button(true)
        stop_include_camera()
        _hide_button_module_root()

        var _a_info: Dictionary = player_team_node.get_dialogue_info()
        var _b_info: Dictionary = _meet_node.get_dialogue_info()
        GlobalTempData.update_dialogue_info(_a_info, _b_info)

        # MOD: 征伐骑士BOSS — 交易系统(红宝石换装备)
        # 先构建交易子选项节点, 再与主选项互连(循环引用)
        var _trade_options: Dictionary = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
            "option_content": "(选择你想要的装备, 以沙漠红宝石支付)",
            "option_list": [
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "180红宝石 → 征伐护靴",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "custom_func": {"func_name": "exchange_ruby_for_conquest_equipment", "params": ["shoe_0084", 180]},
                    "content": [{"clist": ["#{0}"], "str_from_func": [{"func_name": "get_conquest_exchange_result"}]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "210红宝石 → 征伐肩甲",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "custom_func": {"func_name": "exchange_ruby_for_conquest_equipment", "params": ["shoulder_0072", 210]},
                    "content": [{"clist": ["#{0}"], "str_from_func": [{"func_name": "get_conquest_exchange_result"}]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "260红宝石 → 惊悚头盔",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "custom_func": {"func_name": "exchange_ruby_for_conquest_equipment", "params": ["helmet_0132", 260]},
                    "content": [{"clist": ["#{0}"], "str_from_func": [{"func_name": "get_conquest_exchange_result"}]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "290红宝石 → 征伐护甲",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "custom_func": {"func_name": "exchange_ruby_for_conquest_equipment", "params": ["armour_0105", 290]},
                    "content": [{"clist": ["#{0}"], "str_from_func": [{"func_name": "get_conquest_exchange_result"}]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "330红宝石 → 烙印(双手锤)",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "custom_func": {"func_name": "exchange_ruby_for_conquest_equipment", "params": ["th_blunt_0006", 330]},
                    "content": [{"clist": ["#{0}"], "str_from_func": [{"func_name": "get_conquest_exchange_result"}]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "返回",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["还是算了."]}],
                },
            ]
        }

        var _boss_dialogue: Dictionary = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "turn_hero_uid": "mod_boss_conquest_knight",
            "content": [{"clist": [
                "黑月之子教廷的征伐骑士注视着你, 铠甲上的肋骨花纹在阴影中若隐若现.",
                "你感受到了一股令人窒息的恐惧气息, 那把沉重的战锤似乎在渴求着什么.",
            ]}],
            "next": {
                "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
                "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
                "option_list": [
                    {
                        "otype": DialogueConstants.OPTION_TYPE_ENUM.BATTLE,
                        "oname": "应战",
                        "turn": DialogueConstants.SPEAKER_ENUM.A,
                        "content": [{"clist": ["来吧, 我不会退缩!"]}],
                    },
                    {
                        "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                        "oname": "交易",
                        "turn": DialogueConstants.SPEAKER_ENUM.A,
                        "content": [{"clist": ["我希望能与你交易些装备."]}],
                        "next": _trade_options,
                    },
                    {
                        "otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE,
                        "oname": "撤退",
                        "turn": DialogueConstants.SPEAKER_ENUM.A,
                        "content": [{"clist": ["这家伙太强了, 先撤退再说."]}],
                    },
                ]
            }
        }

        # 设置循环引用: 交易选项完成后回到交易菜单, 返回选项回到主菜单
        for _i in range(5):
            _trade_options.option_list[_i].next = _trade_options
        _trade_options.option_list[5].next = _boss_dialogue.next

        # BUXIAO: 征伐骑士对话接入不笑直招入口(对齐v60x)
        var _buxiao_entry: Dictionary = CommonUtils.load_gd(
            DialogueUtils.get_dialogue_path("ModHero0003Dialogue")
        ).get_entry_option()
        if not _buxiao_entry.is_empty():
            _boss_dialogue.next.option_list.insert(2, _buxiao_entry)

        dialogue_interface_node.init(_boss_dialogue, _a_info, _b_info)

        var _join_battle_team_info: Dictionary = player_team_node.get_join_battle_team_info(_meet_node)
        temp_join_battle_team_info = _join_battle_team_info
        dialogue_interface_node.update_join_battle_team(
            _join_battle_team_info.left_team_node_list,
            _join_battle_team_info.right_team_node_list,
        )
        stop()
        return




    dialogue_interface_node.cshow()
    m_world_left_info_area_node.disable_button(true)

    stop_include_camera()
    _hide_button_module_root()









    var _a_info: Dictionary = player_team_node.get_dialogue_info()
    var _b_info: Dictionary = _meet_node.get_dialogue_info()
    # BUG FIX: 在生成对话模板前设置GlobalTempData, 防止使用上一个角色的残留数据导致对话混乱
    GlobalTempData.update_dialogue_info(_a_info, _b_info)

    var _dialogue_template = _meet_node.get_dialogue_template(
        _a_info, 
        _b_info
    )


    dialogue_interface_node.init(_dialogue_template, _a_info, _b_info)


    var _join_battle_team_info: Dictionary = player_team_node.get_join_battle_team_info(_meet_node)
    temp_join_battle_team_info = _join_battle_team_info

    dialogue_interface_node.update_join_battle_team(
        _join_battle_team_info.left_team_node_list, 
        _join_battle_team_info.right_team_node_list, 
    )

    stop()









func _change_to_battle_scene_ani(_battle_id: String) -> void :
    GlobalNode.game_root.change_to_battle_scene_ani(_battle_id)

func _player_move_land(_target_position):
    var mode := _mod_moyan_active_mode()
    if not mode.is_empty():
        EconomyMoyanCommandUtils.handle_map_tap_in_command_mode(EconomyMarketBgUtils.get_state(), "blank")
        _mod_reset_moyan_ui()
        return
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)

    m_world_left_info_area_node.run_button()
    _cancel_choose_location()
    _cancel_choose_team()
    _player_move(_target_position)
    _click_effect(_target_position)

func _click_effect(_target_position):
    var click_effect_instance = click_effect_node.instantiate() as ClickEffect
    click_effect_root_node.add_child(click_effect_instance)
    click_effect_instance.global_position = _target_position
    click_effect_instance.play_left_click03()

func _location_light():
    emit_signal("location_light")

func _location_turn_off_light():
    emit_signal("location_turn_off_light")


func _choose_location(_location_node: MWLocationBase):
    if not view_func_root_node.show_mode and not _mod_moyan_active_mode().is_empty():
        _mod_moyan_target(_location_node, "location_or_chokepoint", _location_node.get_location_code())
        return



    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)

    if view_func_root_node.show_mode:

        _view_mode_unchoose()


        view_func_root_node.init_location_info(_location_node.city_data)
        view_choose_location_node = _location_node
        return

    m_world_left_info_area_node.run_button()

    _cancel_choose_team()
    if _location_node != choose_location_node:
        _cancel_choose_location()

    # MOD: 区域检查 — 跨区域则提示并返回, 避免选中闪烁和多余点击特效
    var _loc_on_island = _location_node.global_position.y > 4000.0
    if _mod_player_on_island != _loc_on_island:
        _mod_msg("无法直接前往该地点，请通过港口乘船前往", 3.0, false)
        m_world_left_info_area_node.stop_button()
        return

    choose_location_node = _location_node


    _player_move_to_location(_location_node.get_location_code())

    _click_effect(_location_node.get_near_entrance_position(player_team_node.global_position))

func _choose_team(_team_node: MWTeam, _is_left_click: bool = true):
    var mode := _mod_moyan_active_mode()
    if _is_left_click and not view_func_root_node.show_mode and not mode.is_empty():
        _mod_hide_moyan_actions()
        if _team_node.is_appointed_squad():
            var hero_uid: String = _team_node.json.appointed_leader_uid
            var selected: String = mode.get("selected_squad_uid", "")
            if selected != "" and selected != hero_uid:
                var kind := _mod_friendly_target_kind(_team_node)
                if not kind.is_empty():
                    _mod_moyan_target(_team_node, kind, hero_uid)
                    return
            mode.selected_squad_uid = ""
            if _mod_moyan_squad_ready(_team_node, hero_uid):
                mode.selected_squad_uid = hero_uid
                _mod_msg("已选分队。点友队、敌队或城村下令，点空地取消。", 3.0, false)
            else:
                _mod_msg("该分队已锁定或正在执行其他任务。请重新选择。", 3.0, false)
        else:
            _mod_moyan_target(_team_node, "visible_enemy", _team_node.json.uid)
        return



    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)

    if view_func_root_node.show_mode:
        _view_mode_unchoose()

        view_choose_team_node = _team_node
        var _view_level = SkillUtils.get_view_level(_team_node.global_position)
        view_func_root_node.init_team_info(_team_node.team_info, null, _team_node.is_player, _view_level)
        return

    if _is_left_click:
        m_world_left_info_area_node.run_button()

        _cancel_choose_location()
        if choose_team_node != _team_node:
            _cancel_choose_team()


        choose_team_node = _team_node

        # MOD: 区域检查 — 防止玩家跨区域追踪队伍
        var _team_on_island = _team_node.global_position.y > 4000.0
        if _mod_player_on_island != _team_on_island:
            _mod_msg("无法直接前往该地点，请通过港口乘船前往", 3.0, false)
            _cancel_choose_team()
            m_world_left_info_area_node.stop_button()
            return

        player_team_node.move_to_team(_team_node)
        _team_node.target_effect()
        tip_node.chide()
    else:

        common_camera_node.trace(_team_node)

func _cancel_choose_location():
    _hide_port_select()
    _hide_lumber_mill_select()
    _lumber_mill_pending = false
    _hide_mine_select()
    _mine_pending = false
    # MOD: 清零港口传送标志, 防止切换操作时标志泄漏导致误传送
    _port_teleport_pending = false
    _island_port_teleport_pending = false
    if choose_location_node != null:
        choose_location_node.cancel_click()
        choose_location_node = null

func _cancel_choose_team():
    if is_instance_valid(choose_team_node):

        choose_team_node.unchoose()
        choose_team_node = null

func _player_move_to_location(_location_code: String) -> void :
    # MOD: 区域检查 — 防止跨区域导航(岛屿y>4000, 主大陆y<4000)
    var _target_pos = GlobalLocationData.get_location_point(_location_code)
    if _target_pos is Vector2 and _target_pos != Vector2.ZERO:
        var _target_on_island = _target_pos.y > 4000.0
        if _mod_player_on_island != _target_on_island:
            _mod_msg("无法直接前往该地点，请通过港口乘船前往", 3.0, false)
            return
    player_team_node.move_to_location(_location_code)
    tip_node.chide()

func _player_move(_target_position):
    if _target_position != PORT_POS:
        if _port_select_effect and is_instance_valid(_port_select_effect):
            _port_select_effect.visible = false
        _port_teleport_pending = false
    if _target_position != ISLAND_PORT_POS:
        if _island_port_select_effect and is_instance_valid(_island_port_select_effect):
            _island_port_select_effect.visible = false
        _island_port_teleport_pending = false
    if _target_position != LUMBER_MILL_POS:
        if _lumber_mill_select_effect and is_instance_valid(_lumber_mill_select_effect):
            _lumber_mill_select_effect.visible = false
        _lumber_mill_pending = false
    if _target_position != MINE_POS:
        if _mine_select_effect and is_instance_valid(_mine_select_effect):
            _mine_select_effect.visible = false
        _mine_pending = false
    player_team_node.move_to_target(_target_position)
    tip_node.chide()

func _init_mw_team(_json: Dictionary) -> MWTeam:

    TeamUtils.repair_mw_team_json(_json)



    var _mw_team_node = TeamUtils.get_mw_team_node(_json)
    var mw_team_instance = _mw_team_node.instantiate()
    team_root_node.add_child(mw_team_instance)
    mw_team_instance.init(_json)

    mw_team_instance.connect("choose_team_sign", _choose_team)

    mw_clock_and_day_light_controller_node.connect("to_day_sign", mw_team_instance.to_day)
    mw_clock_and_day_light_controller_node.connect("to_night_sign", mw_team_instance.to_night)

    return mw_team_instance

func _hide_button_module_root():
    _mod_hide_moyan_actions()
    _button_disable(true)
    animation_player_node.play("button_module_disappear")

func _show_button_module_root():


    _button_disable(false)

    animation_player_node.play("button_module_show")

func _button_disable(_disable: bool) -> void :
    if _disable:
        game_info_button_node.disable()
        team_info_button_node.disable()
        team_menu_button_node.disable()
        items_button_node.disable()
        main_menu_button_node.disable()
        m_world_left_info_area_node.disable_button(true)
    else:
        game_info_button_node.cancel_disable()
        team_info_button_node.cancel_disable()
        team_menu_button_node.cancel_disable()
        items_button_node.cancel_disable()
        main_menu_button_node.cancel_disable()
        m_world_left_info_area_node.disable_button(false)
    if is_instance_valid(_mod_moyan_cmd_btn):
        _mod_moyan_cmd_btn.disabled = _disable
    if is_instance_valid(_mod_squad_roster_btn):
        _mod_squad_roster_btn.disabled = _disable
    if is_instance_valid(_mod_dock_toggle_btn):
        _mod_dock_toggle_btn.disabled = _disable
    if is_instance_valid(_mod_moyan_alert_btn):
        _mod_moyan_alert_btn.disabled = _disable

func _follow_up_close_menu():

    stop_and_show_module()
    _refresh_player_team_info()


func _show_enter_location_interface():

    stop_include_camera()


    var _event_data: Dictionary = EventUtils.get_enter_location_event_detail(choose_location_node.get_location_code())
    if not _event_data.is_empty():

        match _event_data.event_type:



            EventBase.TYPE_ENUM.DIALOG:
                # MOD修复: 设置对话活跃状态锁
                _mod_dialogue_active = true
                _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
                dialogue_interface_node.cshow()
                dialogue_interface_node.update_event_code(_event_data.event_code)
                dialogue_interface_node.init(_event_data.dialogue, player_team_node.get_dialogue_info(), {})

        return


    location_enter_interface_node.init(choose_location_node)
    location_enter_interface_node.show()
    # MOD: 斯卡城 — 将Tavern按钮替换为拍卖行按钮(更换图标和文字)
    # 用call_deferred确保按钮节点完全创建后再修改, 避免第一次显示为酒馆
    _mod_customize_auction_button.call_deferred()


func _refresh_upgrade_soldier_icon():
    var _has_upgrade_soldier = SoldierUtils.check_has_upgradable_soldier(WSData.get_player_team_simple_json_list())
    if _has_upgrade_soldier:
        upgrade_icon_node.show_effect()
    else:
        upgrade_icon_node.chide()


func _maybe_generate_wild():
    for _wild_generate_node: WildSoldierGenerateArea in wild_soldier_generate_area_root_node.get_children():
        _wild_generate_node.maybe_generate_wild()

func change_weather(_weather: MWorldConstants.WEATHER_TYPE_ENUM):

    var _apparent_weather: = _weather
    if _apparent_weather != MWorldConstants.WEATHER_TYPE_ENUM.CLEAR\
and WSData.get_player_terrain_type() == MWorldConstants.TERRAIN_TYPE_ENUM.DESERT:
            _apparent_weather = MWorldConstants.WEATHER_TYPE_ENUM.CLEAR




    mw_top_box_node.update_weather(_apparent_weather)
    mwb_rain_root_node.update_weather(_apparent_weather)

    WSData.save_player_weather(_weather)

    if _weather != MWorldConstants.WEATHER_TYPE_ENUM.CLEAR:
        player_team_node.open_weather_light2d()
    else:
        player_team_node.close_weather_light2d()

    GlobalSoundManager.handle_weather_sfx(_weather)


func _view_soldier_info(_soldier_prop: BSSoldierProp) -> void :
    soldier_info_interface_node.init_by_soldier_prop(_soldier_prop)
    soldier_info_interface_node.cshow()


func _player_location_rest():
    location_enter_interface_node.chide()


    m_world_left_info_area_node.disable_button(false)
    m_world_left_info_area_node.run_button()
    _show_button_module_root()
    player_path_line_node.chide()
    tip_node.cshow(TIP_ENUM.LOCATION_REST)


func _on_team_menu_button_pressed():
    stop_include_camera()
    _hide_button_module_root()
    team_manage_interface_node.show()

    team_manage_interface_node.init(
        WSData.player_data.team, 
        WSData.get_player_team_info().nop_limit
    )

func _on_team_manage_interface_close():
    _follow_up_close_menu()
    _refresh_upgrade_soldier_icon()
    WSData.refresh_field_wages()

func _on_location_enter_interface_close():
    _follow_up_close_menu()

    var _location_code: = player_team_node.in_location_code
    if [
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE, 
        LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION
    ].has(WSLocationData.get_location_type(_location_code)):
        player_team_node.move_to_target(
            GlobalLocationData.get_random_entrance_position(_location_code)
        )






func _on_location_enter_interface_enter_city_location(_node: LocationCard):
    var _location_type_enum = _node.get_type()


    match _location_type_enum:
        LocationConstants.CITY_LOCATION_TYPE_ENUM.SMITHY, \
LocationConstants.CITY_LOCATION_TYPE_ENUM.GROCERY, \
LocationConstants.CITY_LOCATION_TYPE_ENUM.ARMOUR, \
LocationConstants.CITY_LOCATION_TYPE_ENUM.HORSE:

            goods_exchange_interface_node.init_location_shop(GlobalTempData.current_location_code, _location_type_enum)
            goods_exchange_interface_node.cshow()

        LocationConstants.CITY_LOCATION_TYPE_ENUM.PIAZZA:
            # MOD: 广场 — 确保玩家领地的招募列表不为空
            _mod_ensure_city_recruit_not_empty()
            recruit_interface_node.init()
            recruit_interface_node.show()
        LocationConstants.CITY_LOCATION_TYPE_ENUM.HOTEL:
            _player_location_rest()
        LocationConstants.CITY_LOCATION_TYPE_ENUM.TAVERN:
            # MOD: 斯卡城的Tavern按钮作为拍卖行入口(const Dictionary只读, 无法注册新类型)
            if GlobalTempData.current_location_code == ISLAND_CITY_CODE:
                _mod_refresh_auction_if_needed()
                _mod_open_auction()
            else:
                special_build_interface_node.init(
                    GlobalTempData.current_location_code,
                    _location_type_enum,
                    WSLocationData.get_enter_build_name(GlobalTempData.current_location_code, _location_type_enum)
                )
                special_build_interface_node.show()
        LocationConstants.CITY_LOCATION_TYPE_ENUM.BARRACKS:

            team_exchange_interface_node.cshow()

            team_exchange_interface_node.init_by_location_code(GlobalTempData.get_current_location_code())
        LocationConstants.CITY_LOCATION_TYPE_ENUM.WAREHOUSE:
            warehouse_interface_node.cshow()
            warehouse_interface_node.init_warehouse(GlobalTempData.get_current_location_code())

        LocationConstants.CITY_LOCATION_TYPE_ENUM.MOD_VILLAGE_HALL:
            special_build_interface_node.init(
                GlobalTempData.current_location_code,
                _location_type_enum,
                ""
            )
            special_build_interface_node.show()

        LocationConstants.CITY_LOCATION_TYPE_ENUM.MOD_ARMORY:
            # MOD: 军械场 — 同广场招募，但额外提供玩家私卫
            GlobalTempData.mod_is_armory_recruit = true
            _mod_add_player_guard_to_recruit()
            recruit_interface_node.init()
            recruit_interface_node.show()

        LocationConstants.CITY_LOCATION_TYPE_ENUM.PRISON:
            # MOD: 监狱 — 复用驻军点(TeamExchangeInterface)场景，替换脚本操作俘虏数据
            # 左侧=玩家俘虏(俘虏管理)，右侧=监狱关押(监狱)
            if mod_prison_interface_node == null:
                var _prison_script = load("res://gd/game/mwBuild/specialBuild/ModPrisonExchangeInterface.gd")
                if _prison_script == null:
                    _mod_msg("俘虏交换界面加载失败(MOD文件缺失)", 3.0, false)
                    print("[MapMod] WARNING: ModPrisonExchangeInterface.gd 加载失败")
                    return
                var _prison_scene = load("res://tscn/game/interface/soldier/TeamExchangeInterface.tscn")
                mod_prison_interface_node = _prison_scene.instantiate()
                mod_prison_interface_node.set_script(_prison_script)
                mod_prison_interface_node.connect("close_page_sign", _on_mod_prison_close_page_sign)
                # 挂到 InterfaceRoot 下，与原 TeamExchangeInterface 同级
                team_exchange_interface_node.get_parent().add_child(mod_prison_interface_node)
            mod_prison_interface_node.init_by_location_code(GlobalTempData.get_current_location_code())
            mod_prison_interface_node.cshow()

        LocationConstants.CITY_LOCATION_TYPE_ENUM.MINT:
            # MOD: 铸钱厂 — 打开铸钱厂经营面板(现阶段为占位面板+原版风格叉叉关闭键)
            _mod_open_mint_interface()


func _mod_open_mint_interface() -> void:
    # v32修复: 绑定到当前所在村庄 — 各村的铸钱厂数据/槽位/收入互相独立
    # (原BUG: 数据全局共用, 且等级/容量取所有村庄中的最高值 → 多村共用一个铸钱厂)
    if not SoldierUtils.is_player_owned_location(GlobalTempData.get_current_location_code()) or _mod_mint_get_level_for_loc(GlobalTempData.get_current_location_code()) == "":
        if is_instance_valid(location_enter_interface_node):
            location_enter_interface_node.show_button()
        _mod_msg("只能管理自有领地中已建成的铸钱厂", 3.0, false)
        return
    _mod_mint_bind_loc(GlobalTempData.get_current_location_code())
    if mod_mint_interface_node == null:
        var _mint_script = load("res://gd/game/mwBuild/specialBuild/ModMintInterface.gd")
        if _mint_script == null:
            _mod_msg("铸钱厂面板加载失败(MOD文件缺失)", 3.0, false)
            print("[MapMod] WARNING: ModMintInterface.gd 加载失败")
            return
        mod_mint_interface_node = Control.new()
        mod_mint_interface_node.set_script(_mint_script)
        mod_mint_interface_node.connect("contract_changed", _mint_set_mode)
        mod_mint_interface_node.connect("mint_policy", _mint_policy)
        mod_mint_interface_node.connect("close_page_sign", _on_mod_mint_panel_close)
        mod_mint_interface_node.connect("slot_add_ore_sign", _on_mod_mint_slot_add_ore)
        mod_mint_interface_node.connect("slot_add_ingot_sign", _on_mod_mint_slot_add_ingot)
        mod_mint_interface_node.connect("slot_add_wood_sign", _on_mod_mint_slot_add_wood)
        mod_mint_interface_node.connect("slot_take_ore_sign", _on_mod_mint_slot_take_ore)
        mod_mint_interface_node.connect("slot_take_ingot_sign", _on_mod_mint_slot_take_ingot)
        mod_mint_interface_node.connect("slot_take_wood_sign", _on_mod_mint_slot_take_wood)
        mod_mint_interface_node.connect("slot_take_product_ingot_sign", _on_mod_mint_slot_take_product_ingot)
        mod_mint_interface_node.connect("slot_take_money_sign", _on_mod_mint_slot_take_money)
        canvas_layer_node.add_child(mod_mint_interface_node)
    mod_mint_interface_node.show_interface()
    # v26迁移: 旧版厂仓折不完的原料, 开面板时退回背包(此时背包必已载入)
    if _mod_mint_legacy_ore > 0 or _mod_mint_legacy_wood > 0:
        if _mod_mint_legacy_ore > 0:
            _mod_mint_add_to_bag(MOD_MINT_COPPER_UID, _mod_mint_legacy_ore)
        if _mod_mint_legacy_wood > 0:
            _mod_mint_add_to_bag(MOD_MINT_WOOD_UID, _mod_mint_legacy_wood)
        _mod_mint_feedback("旧版厂仓剩余原料已退回背包(铜矿 " + str(_mod_mint_legacy_ore) + " · 木材 " + str(_mod_mint_legacy_wood) + ")", "info", 5.0)
        _mod_mint_legacy_ore = 0
        _mod_mint_legacy_wood = 0
    _mod_mint_refresh_panel()
    print("[MapMod] 铸钱厂界面已打开")


func _on_mod_mint_panel_close() -> void:
    # MOD v31修复: 与原版各界面(商店/兵营/监狱等)一致, 关闭时恢复村庄建筑按钮
    # 之前只隐藏自己, 不恢复按钮 → 关闭后村庄视图残留且无卡片可点(卡死观感)
    location_enter_interface_node.show_button()
    # v32: 关闭面板时写回当前村庄数据, 避免未刷新就切走导致丢失
    _mod_mint_flush()
    if mod_mint_interface_node:
        mod_mint_interface_node.hide_interface()


# ===================== 经营支柱 2a: 佣兵队长（到期前 10 天主动说话） =====================

# 进据点时弹一次队长对话：放人 / 续 20 天 / 按现等级买断。
# 有事件对话正在放的时候让位，不抢对话界面。
func _econ_maybe_show_captain_talk() -> void:
    var _contract_id: String = _econ_captain_talk_contract_id
    _econ_captain_talk_contract_id = ""
    if _contract_id == "":
        return
    # 审核（2a）：对话界面的显示动画在 0.01 秒后才调 show()，同一帧里 visible 还是 false，
    # 进据点事件对话会被这里覆盖掉。所以先等两帧再看有没有别的对话占了位置；有就让位，下次进据点再问
    await get_tree().process_frame
    await get_tree().process_frame
    if not is_inside_tree():
        return
    if dialogue_interface_node.visible or _mod_dialogue_active:
        return
    if EconomyHireUtils.get_contract_by_id(_contract_id).is_empty():
        return

    EconomyHireUtils.mark_captain_talked(_contract_id)
    var _template: Dictionary = MercenaryCommonDialogue.get_captain_dialogue_template(_contract_id)
    var _right_info: Dictionary = {
        "leader_uid": EconomyHireConstants.CAPTAIN_UID,
        "leader_name": EconomyHireConstants.CAPTAIN_NAME,
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    dialogue_interface_node.init(
        _template,
        WSData.get_player_team_node().get_dialogue_info(),
        _right_info
    )

# ===================== MOD v19: 铸钱厂经营逻辑 =====================

# v32: 查询"指定村庄"的铸钱厂等级: "big"=大厂 / "small"=小厂 / ""=该村未建
func _mod_mint_get_level_for_loc(_loc_code: String) -> String:
    if _loc_code == "":
        return ""
    var _best: String = ""
    for _build_info: Dictionary in WSLocationData.get_finish_build_info_list(_loc_code):
        if _build_info.build_code == LocationBuildConstants.BUILD_CODE_ENUM.MINT:
            return "big"
        elif _build_info.build_code == LocationBuildConstants.BUILD_CODE_ENUM.MINT_SMALL:
            _best = "small"
    return _best


# 等级查询(面板用): 只看当前绑定的村庄
func _mod_mint_get_level() -> String:
    return _mod_mint_get_level_for_loc(_mod_mint_current_loc)


# 铸钱厂是否可用(当前村庄已建成至少一座)
func _mod_mint_is_available() -> bool:
    return _mod_mint_get_level() != ""


# v30: 熔炼槽固定2个(不再随星级/大小/多厂膨胀; 升星改为扩容量)
func _mod_mint_get_slot_count() -> int:
    return MOD_MINT_SLOT_COUNT


# v32: 白框容量(铜矿石或铜锭): 取"该村"已建成铸钱厂的建筑value(小厂15+3×星, 大厂15+5×星), 兜底15
func _mod_mint_input_cap_for_loc(_loc_code: String) -> int:
    if _loc_code == "":
        return MOD_MINT_INPUT_CAP_BASE
    var _best: int = 0
    for _build_info: Dictionary in WSLocationData.get_finish_build_info_list(_loc_code):
        var _code: String = _build_info.build_code
        if _code == LocationBuildConstants.BUILD_CODE_ENUM.MINT\
        or _code == LocationBuildConstants.BUILD_CODE_ENUM.MINT_SMALL:
            _best = maxi(_best, LocationBuildUtils.get_build_config_value(_code, int(_build_info.get("build_level", 0))))
    return _best if _best > 0 else MOD_MINT_INPUT_CAP_BASE


# 白框容量(面板用): 只看当前绑定的村庄
func _mod_mint_input_cap() -> int:
    return _mod_mint_input_cap_for_loc(_mod_mint_current_loc)


# ===================== MOD v32: 每村独立铸钱厂数据 存取 =====================

# 取(必要时创建)某村的铸钱厂数据字典
func _mod_mint_loc_entry(_loc_code: String) -> Dictionary:
    if not _mod_mint_loc_data.has(_loc_code):
        _mod_mint_loc_data[_loc_code] = {
            "slots": [],
            "today_income": 0,
            "total_income": 0,
            "last_day": -1,
            "legacy_ore": 0,
            "legacy_wood": 0,
        }
    return _mod_mint_loc_data[_loc_code]


# 把"当前工作副本"写回它所属的村庄数据(切村/存档/结算时调用)
func _mod_mint_flush() -> void:
    if _mod_mint_current_loc == "":
        return
    var _d: Dictionary = _mod_mint_loc_entry(_mod_mint_current_loc)
    _d["slots"] = _mod_mint_slots
    _d["today_income"] = _mod_mint_today_income
    _d["total_income"] = _mod_mint_total_income
    _d["last_day"] = _mod_last_mint_settlement_day
    _d["legacy_ore"] = _mod_mint_legacy_ore
    _d["legacy_wood"] = _mod_mint_legacy_wood


# 导出存档用副本(先把当前工作副本写回, 再深拷贝, 避免存档引用到运行时对象)
func _mod_mint_export_loc_data() -> Dictionary:
    _mod_mint_flush()
    return _mod_mint_loc_data.duplicate(true)


# 绑定到某村: 先把旧村写回, 再把新村数据载入工作副本
# (注意: slots 数组按引用共享, 对槽位的就地修改会直接落到该村数据里)
func _mod_mint_bind_loc(_loc_code: String) -> void:
    if _loc_code == _mod_mint_current_loc:
        return
    _mod_mint_flush()
    _mod_mint_current_loc = _loc_code
    var _d: Dictionary = _mod_mint_loc_entry(_loc_code)
    _mod_mint_slots = _d.get("slots", [])
    _mod_mint_today_income = int(_d.get("today_income", 0))
    _mod_mint_total_income = int(_d.get("total_income", 0))
    _mod_last_mint_settlement_day = int(_d.get("last_day", -1))
    _mod_mint_legacy_ore = int(_d.get("legacy_ore", 0))
    _mod_mint_legacy_wood = int(_d.get("legacy_wood", 0))


# 找第一个建有铸钱厂的领地code (旧档迁移用)
func _mod_mint_first_mint_loc() -> String:
    for _loc_code in SoldierUtils.get_player_fief_code_list():
        if _mod_mint_get_level_for_loc(str(_loc_code)) != "":
            return str(_loc_code)
    return ""


# 槽位数据迁移: 旧档字段 → v27 {ore, ingot, wood, out_ingot, money}
func _mod_mint_migrate_slots(_raw) -> Array:
    var _out: Array = []
    if not (_raw is Array):
        return _out
    for _slot in _raw:
        if not (_slot is Dictionary):
            continue
        if _slot.has("elapsed"):
            # v25及更早的在炼槽: 整槽重开(送2木补燃料, 不亏玩家)
            _out.append({"ore": int(_slot.get("ore", 0)), "ingot": 0, "wood": 2, "out_ingot": 0, "money": 0})
        else:
            # v26 旧字段 coins(槽内待取钱) → v27 money; 新增 ingot/out_ingot 默认0
            _out.append({
                "ore": int(_slot.get("ore", 0)),
                "ingot": int(_slot.get("ingot", 0)),
                "wood": int(_slot.get("wood", 0)),
                "out_ingot": int(_slot.get("out_ingot", 0)),
                "money": int(_slot.get("money", int(_slot.get("coins", 0)))),
            })
    return _out


# v32: 绿框木材容量 = 白框容量的2/3(不低于10): 白60→40, 白120→80, 白160→106
func _mod_mint_wood_cap() -> int:
    return maxi(int(float(_mod_mint_input_cap()) * 2.0 / 3.0), 10)


# 作业中槽数(有料有木在烧)
func _mod_mint_active_count() -> int:
    var _n: int = 0
    for _slot in _mod_mint_slots:
        if int(_slot.get("wood", 0)) > 0\
        and (int(_slot.get("ore", 0)) > 0 or int(_slot.get("ingot", 0)) > 0):
            _n += 1
    return _n


# v30: 槽位对齐(固定2槽) + 容量对齐(升星前超出新容量的料退回背包, 不亏玩家)
# 旧档9槽 → 只保留前2槽, 后面槽里的矿/锭/木/产出/钱全部退回(背包+钱包)
func _mod_mint_align_slots() -> void:
    var _slot_count: int = _mod_mint_get_slot_count()
    var _cap_in: int = _mod_mint_input_cap()
    var _cap_wd: int = _mod_mint_wood_cap()
    var _returned: int = 0
    # 槽位收缩: 多余槽(从后往前)整槽退料
    while _mod_mint_slots.size() > _slot_count:
        var _s: Dictionary = _mod_mint_slots.pop_back()
        var _r_ore: int = int(_s.get("ore", 0)) + 0
        var _r_ingot: int = int(_s.get("ingot", 0)) + int(_s.get("out_ingot", 0))
        var _r_wood: int = int(_s.get("wood", 0))
        var _r_money: int = int(_s.get("money", 0))
        if _r_ore > 0:
            _mod_mint_add_to_bag(MOD_MINT_COPPER_UID, _r_ore)
        if _r_ingot > 0:
            _mod_mint_add_to_bag(MOD_MINT_INGOT_UID, _r_ingot)
        if _r_wood > 0:
            _mod_mint_add_to_bag(MOD_MINT_WOOD_UID, _r_wood)
        if _r_money > 0:
            WSData.update_money(_r_money, false)
        _returned += _r_ore + _r_ingot + _r_wood
    # 槽位补齐
    while _mod_mint_slots.size() < _slot_count:
        _mod_mint_slots.append({"ore": 0, "ingot": 0, "wood": 0, "out_ingot": 0, "money": 0})
    # 容量收缩: 超出新容量的部分退回背包
    for _slot: Dictionary in _mod_mint_slots:
        var _ore_o: int = maxi(int(_slot.get("ore", 0)) - _cap_in, 0)
        if _ore_o > 0:
            _slot["ore"] = int(_slot.get("ore", 0)) - _ore_o
            _mod_mint_add_to_bag(MOD_MINT_COPPER_UID, _ore_o)
            _returned += _ore_o
        var _ingot_o: int = maxi(int(_slot.get("ingot", 0)) - _cap_in, 0)
        if _ingot_o > 0:
            _slot["ingot"] = int(_slot.get("ingot", 0)) - _ingot_o
            _mod_mint_add_to_bag(MOD_MINT_INGOT_UID, _ingot_o)
            _returned += _ingot_o
        var _wood_o: int = maxi(int(_slot.get("wood", 0)) - _cap_wd, 0)
        if _wood_o > 0:
            _slot["wood"] = int(_slot.get("wood", 0)) - _wood_o
            _mod_mint_add_to_bag(MOD_MINT_WOOD_UID, _wood_o)
            _returned += _wood_o
    if _returned > 0:
        print("[MapMod] 铸钱厂槽位/容量对齐: 退回背包材料共 ", _returned, " 件(旧档迁移不亏玩家)")


# 槽位下标有效性
func _mod_mint_slot_valid(_idx: int) -> bool:
    return _idx >= 0 and _idx < _mod_mint_slots.size() and _mint_can_manage()


func _mint_can_manage() -> bool:
    return _mod_mint_current_loc == GlobalTempData.get_current_location_code() and SoldierUtils.is_player_owned_location(_mod_mint_current_loc) and _mod_mint_is_available()


# 熔炉状态: burning有槽在烧 / no_wood有槽缺燃料 / idle待投料 / cold未建
func _mod_mint_get_furnace_state() -> String:
    if not _mod_mint_is_available():
        return "cold"
    var _burning: bool = false
    var _need_wood: bool = false
    for _slot in _mod_mint_slots:
        var _has_input: bool = int(_slot.get("ore", 0)) > 0 or int(_slot.get("ingot", 0)) > 0
        if _has_input:
            if int(_slot.get("wood", 0)) > 0:
                _burning = true
            else:
                _need_wood = true
    if _burning:
        return "burning"
    if _need_wood:
        return "no_wood"
    return "idle"


# 统计背包中某物品数量
func _mod_mint_count_bag(_uid: String) -> int:
    var _total: int = 0
    for _entry in WSData.get_player_goods():
        if _entry.get("item", {}).get("uid", "") == _uid:
            _total += int(_entry.get("count", 0))
    return _total


# 从背包扣除指定数量物品(返回实际扣除数), 扣完保存背包
func _mod_mint_remove_from_bag(_uid: String, _count: int) -> int:
    if _count <= 0:
        return 0
    var _player_goods: Array = WSData.get_player_goods()
    var _remaining: int = _count
    var _i: int = 0
    while _i < _player_goods.size() and _remaining > 0:
        var _entry = _player_goods[_i]
        if _entry.get("item", {}).get("uid", "") == _uid:
            var _have: int = int(_entry.get("count", 0))
            if _have <= _remaining:
                _remaining -= _have
                _player_goods.remove_at(_i)
                continue
            else:
                _entry["count"] = _have - _remaining
                _remaining = 0
        _i += 1
    var _actual: int = _count - _remaining
    if _actual > 0:
        GoodsUtils.organize_goods(_player_goods)
        WSData.save_my_goods(_player_goods)
        EconomyIntelUtils.record_leave(_uid, _actual)
    return _actual


# v26: 往背包加指定数量物品(旧版厂仓退回用)
func _mod_mint_add_to_bag(_uid: String, _count: int) -> void:
    if _count <= 0:
        return
    var _goods: Array = WSData.get_player_goods()
    var _found: bool = false
    for _entry in _goods:
        if _entry.get("item", {}).get("uid", "") == _uid:
            _entry["count"] = int(_entry.get("count", 0)) + _count
            _found = true
            break
    if not _found:
        _goods.append({"item": {"uid": _uid}, "count": _count})
    GoodsUtils.organize_goods(_goods)
    WSData.save_my_goods(_goods)


# MOD: [已删除] 测试按钮 "[测试]获得太刀飞鹰(全品质)" 相关代码整体移除 — 正式版清理
# 原包含: _mod_create_hawk_tachi_test_button (按钮创建) /
#         _mod_on_hawk_tachi_test_pressed (点击回调) /
#         _mod_give_hawk_tachi_all_qualities (全品质发放入包)
# 太刀飞鹰(th_blunt_0008)保留为正式武器, 走正常获取途径; 需要时用存档编辑或商店配置发放


# v19.1: 面板内反馈(替代全局弹窗) — 就地显示操作结果, 不遮挡不打断连续操作
# 弹窗通道保留给真正的异常/大事(如面板加载失败), 面板微操作不再占用
func _mod_mint_feedback(_text: String, _kind: String = "ok", _duration: float = 2.6) -> void:
    if mod_mint_interface_node != null and is_instance_valid(mod_mint_interface_node):
        mod_mint_interface_node.show_feedback(_text, _kind, _duration)


# 面板刷新: 组装数据字典推给界面(v26: 每槽矿/木/钱直报)
func _mod_mint_refresh_panel() -> void:
    if mod_mint_interface_node == null:
        return
    if not _mint_can_manage():
        if mod_mint_interface_node.visible and is_instance_valid(location_enter_interface_node):
            location_enter_interface_node.show_button()
        mod_mint_interface_node.hide_interface()
        return
    var _warnings: Array = []
    var _level: String = _mod_mint_get_level()
    var _slot_count: int = _mod_mint_get_slot_count()
    _mod_mint_align_slots()
    # 槽位状态数组(界面逐格显示, 含三条滑条上限)
    var _bag_copper: int = _mod_mint_count_bag(MOD_MINT_COPPER_UID)
    var _bag_ingot: int = _mod_mint_count_bag(MOD_MINT_INGOT_UID)
    var _bag_wood: int = _mod_mint_count_bag(MOD_MINT_WOOD_UID)
    var _cap_in: int = _mod_mint_input_cap()
    var _cap_wd: int = _mod_mint_wood_cap()
    var _slots_ui: Array = []
    for _slot: Dictionary in _mod_mint_slots:
        var _ore: int = int(_slot.get("ore", 0))
        var _ingot: int = int(_slot.get("ingot", 0))
        var _wood: int = int(_slot.get("wood", 0))
        var _out_ingot: int = int(_slot.get("out_ingot", 0))
        var _money: int = int(_slot.get("money", 0))
        var _state: String = "empty"
        if _ore > 0 or _ingot > 0:
            _state = "burning" if _wood > 0 else "no_wood"
        # 白框单种约束: 已有锭则矿滑条上限0, 已有矿则锭滑条上限0
        var _ore_space: int = 0 if _ingot > 0 else maxi(_cap_in - _ore, 0)
        var _ingot_space: int = 0 if _ore > 0 else maxi(_cap_in - _ingot, 0)
        var _wood_space: int = maxi(_cap_wd - _wood, 0)
        _slots_ui.append({
            "state": _state, "ore": _ore, "ingot": _ingot, "wood": _wood,
            "out_ingot": _out_ingot, "money": _money,
            "ore_max": mini(_ore_space, _bag_copper),
            "ingot_max": mini(_ingot_space, _bag_ingot),
            "wood_max": mini(_wood_space, _bag_wood),
        })
    if _furnace_state_has_no_wood() and _bag_wood > 0:
        _warnings.append("有熔炼槽缺木材 — 拖该槽的绿色滑条补充")
    var _data: Dictionary = {
        "level": _level,
        "slot_count": _slot_count,
        "slots": _slots_ui,
        "furnace_state": _mod_mint_get_furnace_state(),
        "bag_copper": _bag_copper,
        "bag_ingot": _bag_ingot,
        "bag_wood": _bag_wood,
        "input_max": _cap_in,
        "wood_max": _cap_wd,
        "coins_per_ingot": MOD_MINT_COINS_PER_INGOT,
        "today_income": _mod_mint_today_income,
        "total_income": _mod_mint_total_income,
        "warnings": _warnings,
    }
    _data["contract"] = _mint_report()
    mod_mint_interface_node.update_status(_data)
    # v32: 每次面板刷新后把工作副本写回该村数据(就地修改的槽位已共享, 这里同步收入/容量对齐结果)
    _mod_mint_flush()


# 是否存在"有料无木"的槽
func _furnace_state_has_no_wood() -> bool:
    for _slot in _mod_mint_slots:
        if (int(_slot.get("ore", 0)) > 0 or int(_slot.get("ingot", 0)) > 0)\
        and int(_slot.get("wood", 0)) <= 0:
            return true
    return false


# v27面板信号: 某槽加铜矿石(白框, 数量由滑条决定)
func _on_mod_mint_slot_add_ore(_idx: int, _amount: int) -> void:
    if not _mod_mint_slot_valid(_idx) or _amount <= 0:
        _mod_mint_refresh_panel()
        return
    var _slot: Dictionary = _mod_mint_slots[_idx]
    if int(_slot.get("ingot", 0)) > 0:
        _mod_mint_feedback("这槽已经放了铜锭, 先取出锭才能放铜矿石", "err")
        _mod_mint_refresh_panel()
        return
    var _space: int = maxi(_mod_mint_input_cap() - int(_slot.get("ore", 0)), 0)
    var _bag: int = _mod_mint_count_bag(MOD_MINT_COPPER_UID)
    var _n: int = mini(mini(_amount, _space), _bag)
    if _n <= 0:
        _mod_mint_feedback("放不进去(已满或背包没有铜矿石)", "err")
        _mod_mint_refresh_panel()
        return
    _n = _mod_mint_remove_from_bag(MOD_MINT_COPPER_UID, _n)
    _slot["ore"] = int(_slot.get("ore", 0)) + _n
    _mod_mint_feedback("放入 " + str(_n) + " 铜矿石", "ok")
    print("[MapMod] 铸钱厂槽", _idx, "加矿 ", _n)
    _mod_mint_refresh_panel()


# v27面板信号: 某槽加铜锭(白框, 数量由滑条决定)
func _on_mod_mint_slot_add_ingot(_idx: int, _amount: int) -> void:
    if not _mod_mint_slot_valid(_idx) or _amount <= 0:
        _mod_mint_refresh_panel()
        return
    var _slot: Dictionary = _mod_mint_slots[_idx]
    if int(_slot.get("ore", 0)) > 0:
        _mod_mint_feedback("这槽已经放了铜矿石, 先取出矿才能放铜锭", "err")
        _mod_mint_refresh_panel()
        return
    var _space: int = maxi(_mod_mint_input_cap() - int(_slot.get("ingot", 0)), 0)
    var _bag: int = _mod_mint_count_bag(MOD_MINT_INGOT_UID)
    var _n: int = mini(mini(_amount, _space), _bag)
    if _n <= 0:
        _mod_mint_feedback("放不进去(已满或背包没有铜锭)", "err")
        _mod_mint_refresh_panel()
        return
    _n = _mod_mint_remove_from_bag(MOD_MINT_INGOT_UID, _n)
    _slot["ingot"] = int(_slot.get("ingot", 0)) + _n
    _mod_mint_feedback("放入 " + str(_n) + " 铜锭", "ok")
    print("[MapMod] 铸钱厂槽", _idx, "加锭 ", _n)
    _mod_mint_refresh_panel()


# v27面板信号: 某槽加木材(绿框, 数量由滑条决定)
func _on_mod_mint_slot_add_wood(_idx: int, _amount: int) -> void:
    if not _mod_mint_slot_valid(_idx) or _amount <= 0:
        _mod_mint_refresh_panel()
        return
    var _slot: Dictionary = _mod_mint_slots[_idx]
    var _space: int = maxi(_mod_mint_wood_cap() - int(_slot.get("wood", 0)), 0)
    var _bag: int = _mod_mint_count_bag(MOD_MINT_WOOD_UID)
    var _n: int = mini(mini(_amount, _space), _bag)
    if _n <= 0:
        _mod_mint_feedback("放不进去(已满或背包没有木材)", "err")
        _mod_mint_refresh_panel()
        return
    _n = _mod_mint_remove_from_bag(MOD_MINT_WOOD_UID, _n)
    _slot["wood"] = int(_slot.get("wood", 0)) + _n
    _mod_mint_feedback("放入 " + str(_n) + " 木材", "ok")
    print("[MapMod] 铸钱厂槽", _idx, "加木 ", _n)
    _mod_mint_refresh_panel()


# v28面板信号: 取出白框里放入的铜矿石(退回背包)
func _on_mod_mint_slot_take_ore(_idx: int, _amount: int) -> void:
    if not _mod_mint_slot_valid(_idx):
        _mod_mint_refresh_panel()
        return
    var _slot: Dictionary = _mod_mint_slots[_idx]
    var _ore: int = int(_slot.get("ore", 0))
    if _ore <= 0:
        _mod_mint_feedback("这个白框里没有铜矿石", "err")
        _mod_mint_refresh_panel()
        return
    var _to_remove: int = _amount if _amount > 0 else _ore
    var _n: int = mini(_to_remove, _ore)
    _slot["ore"] = _ore - _n
    _mod_mint_add_to_bag(MOD_MINT_COPPER_UID, _n)
    _mod_mint_feedback("取回白框铜矿石 " + str(_n), "ok")
    print("[MapMod] 铸钱厂槽", _idx, "取出白框铜矿石 ", _n)
    _mod_mint_refresh_panel()


# v28面板信号: 取出白框里放入的铜锭(退回背包)
func _on_mod_mint_slot_take_ingot(_idx: int, _amount: int) -> void:
    if not _mod_mint_slot_valid(_idx):
        _mod_mint_refresh_panel()
        return
    var _slot: Dictionary = _mod_mint_slots[_idx]
    var _ingot: int = int(_slot.get("ingot", 0))
    if _ingot <= 0:
        _mod_mint_feedback("这个白框里没有铜锭", "err")
        _mod_mint_refresh_panel()
        return
    var _to_remove: int = _amount if _amount > 0 else _ingot
    var _n: int = mini(_to_remove, _ingot)
    _slot["ingot"] = _ingot - _n
    _mod_mint_add_to_bag(MOD_MINT_INGOT_UID, _n)
    _mod_mint_feedback("取回白框铜锭 " + str(_n), "ok")
    print("[MapMod] 铸钱厂槽", _idx, "取出白框铜锭 ", _n)
    _mod_mint_refresh_panel()


# v27面板信号: 取出绿框木材(退回背包)
func _on_mod_mint_slot_take_wood(_idx: int, _amount: int) -> void:
    if not _mod_mint_slot_valid(_idx):
        _mod_mint_refresh_panel()
        return
    var _slot: Dictionary = _mod_mint_slots[_idx]
    var _wood: int = int(_slot.get("wood", 0))
    if _wood <= 0:
        _mod_mint_feedback("燃料框是空的", "err")
        _mod_mint_refresh_panel()
        return
    var _to_remove: int = _amount if _amount > 0 else _mod_mint_wood_cap()
    var _n: int = mini(_to_remove, _wood)
    _slot["wood"] = _wood - _n
    _mod_mint_add_to_bag(MOD_MINT_WOOD_UID, _n)
    _mod_mint_feedback("取回 " + str(_n) + " 木材", "ok")
    print("[MapMod] 铸钱厂槽", _idx, "取出木材 ", _n)
    _mod_mint_refresh_panel()


# v28面板信号: 取出金框产出的铜锭(回背包)
func _on_mod_mint_slot_take_product_ingot(_idx: int, _amount: int) -> void:
    if not _mod_mint_slot_valid(_idx):
        _mod_mint_refresh_panel()
        return
    var _slot: Dictionary = _mod_mint_slots[_idx]
    var _out_ingot: int = int(_slot.get("out_ingot", 0))
    if _out_ingot <= 0:
        _mod_mint_feedback("金框里没有产出铜锭", "err")
        _mod_mint_refresh_panel()
        return
    var _n: int = mini(_amount if _amount > 0 else _out_ingot, _out_ingot)
    _slot["out_ingot"] = _out_ingot - _n
    _mod_mint_add_to_bag(MOD_MINT_INGOT_UID, _n)
    _mod_mint_feedback("取出产出铜锭 " + str(_n), "ok")
    print("[MapMod] 铸钱厂槽", _idx, "取出产出铜锭 ", _n)
    _mod_mint_refresh_panel()


# v28面板信号: 取出金框产出的德里(入钱包)
func _on_mod_mint_slot_take_money(_idx: int, _amount: int) -> void:
    if not _mod_mint_slot_valid(_idx):
        _mod_mint_refresh_panel()
        return
    var _slot: Dictionary = _mod_mint_slots[_idx]
    var _money: int = int(_slot.get("money", 0))
    if _money <= 0:
        _mod_mint_feedback("金框里没有德里", "err")
        _mod_mint_refresh_panel()
        return
    var _n: int = mini(_amount if _amount > 0 else _money, _money)
    _slot["money"] = _money - _n
    WSData.update_money(_n, false)
    EconomyUtils.record_income(_n)
    _mod_mint_feedback("取出德里 " + str(_n), "ok")
    print("[MapMod] 铸钱厂槽", _idx, "取出德里 ", _n)
    _mod_mint_refresh_panel()


const MINT_CHAPTERS := ["初试炉火", "学徒接炉", "账房交印", "总管接班"]


func _mint_stage() -> int:
    var gross := 0
    var trained: bool = _mint_contract.get("trained", false)
    for data: Dictionary in _mod_mint_loc_data.values():
        gross += int(data.get("total_income", 0))
        for slot in data.get("slots", []):
            if int(slot.get("out_ingot", 0)) > 0:
                trained = true
    if gross >= MOD_MINT_COINS_PER_INGOT * MOD_MINT_SMELT_PER_DAY:
        return 3
    return 2 if gross > 0 else (1 if trained else 0)


func _mint_report() -> Dictionary:
    var stage := _mint_stage()
    var data := _mod_mint_loc_entry(_mod_mint_current_loc)
    var gross := 0
    for plant: Dictionary in _mod_mint_loc_data.values():
        gross += int(plant.get("total_income", 0))
    var city := Mint.city_for(_mod_mint_current_loc)
    var market := EconomyMarketBgUtils.get_state()
    var b := Mint.book(market, city)
    return {"market": Mint.describe(market, city), "available": Mint.active(market, city),
        "room": Mint.limit(b), "rush": b.has("rush"), "wood_order": b.has("wood"), "fund": b.has("fund"), "heat": b.get("heat", 0),
        "stage": stage, "gross": gross, "chapter": MINT_CHAPTERS[stage], "mode": _mint_contract.get("mode", 0),
        "keep": _mint_contract.get("keep", 10), "report": data.get("report", "尚未日结"),
        "copper": int(_mod_mine_ore_stock.get("copper", 0)) if _mod_mine_is_available() else 0,
        "wood": int(_mod_lumber_mill_wood) if _mod_lumber_mill_is_available() else 0}


func _mint_policy(key: String) -> void:
    if not _mint_can_manage():
        return
    Mint.toggle(EconomyMarketBgUtils.get_state(), Mint.city_for(_mod_mint_current_loc), key)
    _mod_mint_refresh_panel()


func _mint_set_mode(mode: int, keep: int) -> void:
    if not _mint_can_manage():
        return
    _mint_contract.mode = clampi(mode, 0, 2)
    _mint_contract.keep = clampi(keep, 0, 10)
    _mod_mint_refresh_panel()


func _mint_run_day(_loc_code: String, _today: int) -> void:
    _mod_mint_bind_loc(str(_loc_code))
    if _mod_last_mint_settlement_day >= _today:
        return  # 防重入: 该村今天已结算过
    _mod_last_mint_settlement_day = _today
    _mod_mint_today_income = 0
    _mod_mint_align_slots()
    var mode := int(_mint_contract.get("mode", 0))
    var stage := _mint_stage()
    var market := EconomyMarketBgUtils.get_state()
    var city := Mint.city_for(_loc_code)
    var b := Mint._ensure(market, city) if Mint.active(market, city) else {}
    var import_cost := 0
    var float_paid := 0
    var quota_stop := false
    var supplied := 0
    var fuel := 0
    var smelted := 0
    var keep := int(_mint_contract.get("keep", 10))
    if mode > 0 and stage >= 1:
        # 先分配昨天的成锭，禁止当日连烧。两槽共享成品，白框不混料。
        var batch_limit := mini(MOD_MINT_SMELT_PER_DAY, _mod_mint_input_cap())
        var furnaces := _mod_mint_slots.duplicate()
        # 有现成木材的炉优先接锭，互不抢占另一炉的燃料。
        if furnaces.size() == 2 and furnaces[0].wood == 0 and furnaces[1].wood > 0:
            furnaces.reverse()
        for dest: Dictionary in furnaces:
            if dest.ore > 0 or (dest.wood <= 0 and not (mode == 2 and stage >= 3)):
                continue
            for src: Dictionary in _mod_mint_slots:
                var moved := mini(int(src.out_ingot), maxi(0, batch_limit - int(dest.ingot)))
                dest.ingot += moved
                src.out_ingot -= moved
    for _slot: Dictionary in _mod_mint_slots:
        if _slot.ingot > 0 and Mint.limit(b) <= 0:
            quota_stop = true
            continue
        if mode == 2 and stage >= 3:
            var ore_ready := 0
            if _slot.ore == 0 and _slot.ingot == 0 and _mod_mine_is_available() and Mint.limit(b) > 0:
                ore_ready = mini(MOD_MINT_SMELT_PER_DAY, maxi(0, int(_mod_mine_ore_stock.get("copper", 0)) - keep))
            if _slot.wood == 0 and (_slot.ore > 0 or _slot.ingot > 0 or ore_ready > 0):
                if _mod_lumber_mill_is_available() and int(_mod_lumber_mill_wood) > keep:
                    _mod_lumber_mill_wood -= 1
                    _slot.wood = 1
                    fuel += 1
                elif b.has("wood"):
                    var cost := Mint.buy_wood(market, city, _today)
                    if cost > 0:
                        import_cost += cost
                        _slot.wood = 1
            if _slot.wood > 0 and ore_ready > 0:
                _slot.ore = ore_ready
                _mod_mine_ore_stock.copper -= ore_ready
                supplied += ore_ready
        var _ore: int = int(_slot.get("ore", 0))
        var _ingot: int = int(_slot.get("ingot", 0))
        var _wood: int = int(_slot.get("wood", 0))
        if _wood <= 0:
            continue  # 缺燃料自动停火, 不烧不耗
        if _ore > 0:
            # 一段: 铜矿石 → 铜锭
            var _n: int = mini(MOD_MINT_SMELT_PER_DAY, _ore)
            smelted += _n
            _slot["ore"] = _ore - _n
            _slot["wood"] = _wood - 1
            _slot["out_ingot"] = int(_slot.get("out_ingot", 0)) + _n
        elif _ingot > 0:
            # 二段: 铜锭 → 德里
            var _n: int = mini(MOD_MINT_SMELT_PER_DAY, mini(_ingot, Mint.limit(b)))
            var _coins := Mint.strike(b, _n)
            _slot["ingot"] = _ingot - _n
            _slot["wood"] = _wood - 1
            _slot["money"] = int(_slot.get("money", 0)) + _coins
            _mod_mint_today_income += _coins
            _mod_mint_total_income += _coins
    _mod_mint_flush()
    if smelted > 0:
        _mint_contract.trained = true
    var after := _mint_stage()
    var paid := 0
    var wage := 0
    if mode > 0 and after >= 2:
        for slot: Dictionary in _mod_mint_slots:
            paid += int(slot.money)
            slot.money = 0
        # 旧钱匣不补扣工钱。新铸款由玩家让出5%，转入当地工匠实际工资账户。
        if paid > 0:
            if not b.is_empty():
                wage = _mod_mint_today_income / 20
                EconomyStage5IndustryProjectsUtils._credit_cash(market, "artisan_bench_" + city, wage)
                market.player_net_cash_out += wage
                if wage > 0:
                    b.shift = _today
                float_paid = Mint.deposit(market, city, _today, _mod_mint_today_income - wage)
            WSData.update_money(paid - wage - float_paid, false)
            EconomyUtils.record_income(paid)
            EconomyUtils.record_spend(wage, EconomyConstants.CATEGORY_WAGE)
            EconomyUtils.record_spend(float_paid)
    var entry := _mod_mint_loc_entry(_loc_code)
    entry.report = "调铜%d 木%d · 炼锭%d · 工钱%d · 汇入%d" % [supplied, fuel, smelted, wage, paid - wage - float_paid]
    if import_cost > 0:
        entry.report += " · 另付木款%d" % import_cost
    if float_paid > 0:
        entry.report += " · 周转留%d" % float_paid
    if quota_stop:
        entry.report += " · 待铸额恢复"
    elif mode > 0 and paid == 0 and smelted == 0:
        entry.report = "缺燃料，等待木材" if _furnace_state_has_no_wood() else "等待投料或可调拨的铜木"
    if mode > 0 and after > stage:
        var news := ["", "阿洛学会了回炉", "账房接手汇款", "总管可调拨铜木"]
        var milestones := PackedStringArray()
        for step in range(stage + 1, after + 1):
            milestones.append(news[step])
        GlobalMessageInterface.show_center_message("铸钱厂 · " + "，".join(milestones), 4.0)


func _mod_mint_daily_settlement() -> void:
    var _today: int = int(WSData.system_counter)
    var _prev_loc: String = _mod_mint_current_loc
    var plants: Array = []
    for loc in SoldierUtils.get_player_fief_code_list():
        if _mod_mint_get_level_for_loc(str(loc)) != "":
            plants.append(loc)
    for index in range(plants.size()):
        var _loc_code: String = str(plants[(_today + index) % plants.size()])
        _mint_run_day(str(_loc_code), _today)
    # 恢复面板绑定(结算期间临时切走了工作副本); 面板若开着则刷新显示
    if _prev_loc != "":
        _mod_mint_bind_loc(_prev_loc)
        if mod_mint_interface_node != null and is_instance_valid(mod_mint_interface_node) and mod_mint_interface_node.visible:
            _mod_mint_refresh_panel()


func _on_dialogue_interface_finish(_result_option_type, _dialogue_json: Dictionary) -> void :
    # MOD修复: 清除对话活跃状态锁
    _mod_dialogue_active = false
    # BUG修复: 移除"player_meet_node为null直接return"的提前分支 —
    # 地点事件对话(如隐匿矿洞首战)本来就没有NPC队伍, player_meet_node恒为null,
    # 提前return会吞掉进攻(BATTLE)/离开等所有后续处理: 世界保持暂停(get_tree().paused=true)、
    # 战斗永不启动、看门狗标志已被清也不会触发 → 进矿洞选进攻直接永久卡死。
    # 各match分支对无效meet_node均有is_instance_valid防护, null安全。
    # 正在坠机的修改 - 对话关闭时停止修女背景乐
    GlobalSoundManager.stop_nun_music()
    dialogue_interface_node.chide()
    m_world_left_info_area_node.disable_button(false)
    # MOD: 奴隶对决 — 押注/补开赛对话结束时直接切入观战战斗
    # 注意: 终点对话finish回传的json是空字典, 自定义键(mod_slave_duel)传不过来;
    #       改用DialogueCustomUtils静态赛程状态判定: bet_valid且stage1/2即待开打
    # 仅在玩家主动选了开赛类选项(TALK)时切入; 选"先等等/算了"(LEAVE)保留待打状态
    var _mod_duel_host_meet: bool = player_meet_node != null \
        and is_instance_valid(player_meet_node) \
        and player_meet_node.get_leader_uid() == "mod_slave_duel_host"
    if _mod_duel_host_meet \
    and _result_option_type == DialogueConstants.OPTION_TYPE_ENUM.TALK \
    and DialogueCustomUtils.duel_host_has_pending_duel():
        player_meet_node = null
        dialogue_interface_node.immediately_hide()
        var _duel_battle_id: String = DialogueCustomUtils.duel_host_prepare_pending_battle()
        if StringUtils.is_empty(_duel_battle_id):
            # 防护: 准备失败(下注被拒/已在打) → 恢复大地图, 不卡黑屏
            stop_and_show_module()
        else:
            _change_to_battle_scene_ani(_duel_battle_id)
        return
    # BUGFIX-不笑清场: 对齐 v60x —— 原条件要求「当前搭话的正好是不笑」, 但直招入口是插在
    # 征伐骑士 BOSS 对话里的, 招到不笑时 player_meet_node 是骑士 → 条件不成立 → 整段跳过,
    # 不笑的残留队伍节点永远留在场上。改为「只要不笑已入队就全清」(v60x 4496-4500)。
    if WSData.has_hero_in_team("mod_hero_0003"):
        GlobalNpcTeamData.clear_npc_team_exist_flag(NpcTeamConstants.NPC_TEAM_CODE.BUXIAO)
        _mod_remove_all_buxiao_team_nodes()
        if player_meet_node != null and is_instance_valid(player_meet_node) \
        and player_meet_node.get_leader_uid() == "mod_hero_0003":
            player_meet_node.delete(false)
            player_meet_node = null
    match _result_option_type:
        DialogueConstants.OPTION_TYPE_ENUM.BATTLE:
            dialogue_interface_node.immediately_hide()
            if _dialogue_json.has("enemy_team"):




                var _battle_id: String = WSData.create_battle_by_dialogue_json(_dialogue_json)
                _change_to_battle_scene_ani(_battle_id)
            else:
                # MOD修复: player_meet_node有效性检查
                if not is_instance_valid(player_meet_node):
                    stop_and_show_module()
                    return
                var _battle_id = TeamUtils.join_battle(player_team_node, player_meet_node)
                TeamUtils.join_battle_by_player_allied_hostile_team_node_list(
                    _battle_id, 
                    temp_join_battle_team_info.left_team_node_list, 
                    temp_join_battle_team_info.right_team_node_list
                )
                temp_join_battle_team_info = {}

                _change_to_battle_scene_ani(_battle_id)

        DialogueConstants.OPTION_TYPE_ENUM.BATTLE_HELP_TEAM1, DialogueConstants.OPTION_TYPE_ENUM.BATTLE_HELP_TEAM2:
            dialogue_interface_node.immediately_hide()
            # MOD修复: player_meet_node有效性检查
            if not is_instance_valid(player_meet_node):
                stop_and_show_module()
                return
            var _battle_id: String = player_meet_node.get_current_battle_id()

            var _help_team_type_enum: String = MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM1
            if _result_option_type == DialogueConstants.OPTION_TYPE_ENUM.BATTLE_HELP_TEAM2:
                _help_team_type_enum = MWTeamConstants.BATTLE_TEAM_TYPE_ENUM.TEAM2

            var squad_side := TeamUtils.appointed_battle_side(_battle_id)
            if not WSData.has_battle_id(_battle_id) or (squad_side != "" and _help_team_type_enum != squad_side):
                stop_and_show_module()
                return
            BattleUtils.add_battle_data_prop(_battle_id, "option_type", _result_option_type)


            var _origin_help_team_node: MWTeam = BattleUtils.get_origin_team_node(_battle_id, _help_team_type_enum)
            if [
                MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, 
                MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY
            ].has(_origin_help_team_node.get_team_role()) and squad_side == "":
                BattleUtils.add_battle_data_prop(_battle_id, "need_plus_morality_value", _result_option_type)

            player_team_node.join_battle(_battle_id, _help_team_type_enum)
            _change_to_battle_scene_ani(_battle_id)

        DialogueConstants.OPTION_TYPE_ENUM.BRIBERY_LEAVE, \
\
DialogueConstants.OPTION_TYPE_ENUM.FLEE:

            if is_instance_valid(player_meet_node):
                player_meet_node.not_attack_player()
            stop_and_show_module()

        _:

            var _has_message: bool = GlobalMessageInterface.maybe_show_important_message_box()

            if not location_enter_interface_node.visible and not _has_message and not team_manage_interface_node.visible:
                stop_and_show_module()
            else:
                # MOD修复: 确保即使有其他界面可见时也恢复游戏操作
                stop_and_show_module()

    # MOD修复: 清理player_meet_node引用, 防止悬空引用导致后续崩溃
    player_meet_node = null

    if special_build_interface_node.visible:
        special_build_interface_node.unchoose_charactar_card()

    # MOD: 拍卖行对话结束处理 (必须在铁匠处理之前, 用return避免干扰)
    # 拍卖行对话全部用内嵌模板, 通过last_selected_oname路由到对应处理函数
    if _mod_auction_dialogue_active:
        _mod_auction_handle_dialogue_finish(_result_option_type)
        # MOD修复: 如果处理函数重新发起了对话, 更新看门狗计时
        if _mod_auction_dialogue_active:
            _mod_dialogue_active = true
            _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        return

    # MOD: 伐木场对话结束处理
    if _mod_lumber_mill_dialogue_active:
        _mod_lumber_mill_handle_dialogue_finish()
        # MOD修复: 如果处理函数重新发起了对话, 更新看门狗计时
        if _mod_lumber_mill_dialogue_active:
            _mod_dialogue_active = true
            _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        return

    # MOD: 采矿场对话结束处理
    if _mod_mine_dialogue_active:
        _mod_mine_handle_dialogue_finish()
        # MOD修复: 如果处理函数重新发起了对话, 更新看门狗计时
        if _mod_mine_dialogue_active:
            _mod_dialogue_active = true
            _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        return

    # MOD: 赌徒对话结束处理
    if _mod_gambler_dialogue_active:
        _mod_gambler_dialogue_active = false
        if _result_option_type == DialogueConstants.OPTION_TYPE_ENUM.TALK:
            var _oname: String = dialogue_interface_node.last_selected_oname
            if _oname == "来一把骰子":
                _mod_show_dice_gamble_interface()
                return
        # LEAVE 或其他 → 回到NPC列表
        return

    # CARD-B: 牌局入口 — 赌狗对话结束处理, 按选中选项打开对应牌局
    if _tavern_card_dialogue_active:
        _tavern_card_dialogue_active = false
        if _result_option_type == DialogueConstants.OPTION_TYPE_ENUM.TALK:
            var _card_oname: String = dialogue_interface_node.last_selected_oname
            if _card_oname == "来一局二十一点":
                _show_tavern_card_game()
                return
            if _card_oname == "来一局比大小":
                _show_tavern_card_game("high_card")
                return
            if _card_oname == "来一局炸金花":
                _show_tavern_card_game("zha_jin_hua")
                return
        return

    # MOD: 赌物人 — 在对话里选了"猜装备价格"就打开赌局界面
    # 对话本身已交回 DialogueInterface 的通用流程(ModAppraiserDialogue.gd), 这里只消费标记
    if DialogueCustomUtils.appraiser_has_pending_open():
        DialogueCustomUtils.appraiser_consume_pending_open()
        _mod_show_appraiser_gamble_interface()
        return

    # MOD: 铁匠对话结束处理
    if _mod_blacksmith_dialogue_active:
        _mod_blacksmith_dialogue_active = false
        if _result_option_type == DialogueConstants.OPTION_TYPE_ENUM.TALK:
            # 选择"锻造装备"或"分发装备"（TALK无next→对话结束）→ 打开对应界面
            if _mod_current_is_quartermaster:
                # 根据选中的选项名称设置分发模式
                var _mode: String = "armor"
                var _oname: String = dialogue_interface_node.last_selected_oname
                match _oname:
                    "分发装备":
                        _mode = "armor"
                    "分发主武器":
                        _mode = "weapon1"
                    "分发副武器":
                        _mode = "weapon2"
                    "分发备用武器":
                        _mode = "weapon3"
                    "分发马匹":
                        _mode = "horse"
                    "分发马铠":
                        _mode = "harmour"
                _mod_show_equip_distribute_interface(_mode)
            else:
                _mod_show_forge_interface()
            _mod_current_is_quartermaster = false
            return
        # 选择"告辞"（LEAVE）→ 回到NPC列表
        if _result_option_type == DialogueConstants.OPTION_TYPE_ENUM.LEAVE:
            _mod_current_is_quartermaster = false
            if special_build_interface_node.visible:
                return



# MOD修复: 对话看门狗 — 检测对话是否卡死, 超时自动恢复
func _mod_dialogue_watchdog_tick() -> void:
    # 检查是否有任何对话正在活跃(含所有MOD对话标志)
    var _any_active: bool = _mod_dialogue_active \
        or _mod_auction_dialogue_active \
        or _mod_lumber_mill_dialogue_active \
        or _mod_mine_dialogue_active \
        or _mod_blacksmith_dialogue_active \
        or _mod_gambler_dialogue_active
    if not _any_active:
        return
    # 对话已活跃超过60秒, 判定为卡死, 强制恢复
    # 注意: MOD子对话(拍卖行/伐木场等)可能在主对话结束后重新init,
    # 因此每次有对话活跃时都更新开始时间
    var _now: float = Time.get_ticks_msec() / 1000.0
    # 修复: 对话界面还在屏幕上 = 对话活着(玩家正在读选项), 刷新时间戳, 绝不误杀
    if is_instance_valid(dialogue_interface_node) and dialogue_interface_node.visible:
        _mod_dialogue_start_time = _now
        return
    # 只有"界面已消失但标志还挂着"才是真卡死, 超过60秒才强制恢复
    var _elapsed: float = _now - _mod_dialogue_start_time
    if _elapsed < 60.0:
        return
    print("[MOD] 对话看门狗: 检测到对话卡死(", _elapsed, "秒), 强制恢复")
    _mod_dialogue_active = false
    # 强制关闭对话界面
    if is_instance_valid(dialogue_interface_node):
        dialogue_interface_node.chide()
        GlobalSoundManager.stop_nun_music()
    # 恢复游戏操作
    if is_instance_valid(m_world_left_info_area_node):
        m_world_left_info_area_node.disable_button(false)
    # 清理引用
    player_meet_node = null
    temp_join_battle_team_info = {}
    # 重置MOD对话标志
    _mod_auction_dialogue_active = false
    _mod_lumber_mill_dialogue_active = false
    _mod_mine_dialogue_active = false
    _mod_blacksmith_dialogue_active = false
    _mod_gambler_dialogue_active = false
    _mod_current_is_quartermaster = false
    # MOD修复: 直接调用run()解除游戏暂停, 不依赖信号链
    if get_tree().paused:
        run()
    # 显示模块按钮
    _show_module()
    # 显示提示
    if is_instance_valid(tip_node):
        tip_node.cshow("对话异常已自动恢复", 3.0)


# MOD: 显示加入王国CG弹窗, 持续3秒后淡出
# 在对话过程中(玩家点击确认成为贵族后立即触发, 而非对话结束)
func _mod_show_join_country_cg(_country_code: String) -> void:
    # 查找CG图片路径
    if not MOD_JOIN_COUNTRY_CG_PATH.has(_country_code):
        printerr("[MOD] 未配置该国CG: ", _country_code)
        return
    var _cg_path: String = MOD_JOIN_COUNTRY_CG_PATH[_country_code]
    var _texture: Texture2D = CommonUtils._load_texture(_cg_path)
    if _texture == null:
        printerr("[MOD] 无法加载CG图片: ", _cg_path)
        return

    # 创建黑色背景层 (填充屏幕, 避免宽高比不匹配时露出游戏画面)
    var _bg: ColorRect = ColorRect.new()
    _bg.color = Color.BLACK
    _bg.set_anchors_preset(Control.PRESET_FULL_RECT)
    _bg.mouse_filter = Control.MOUSE_FILTER_STOP
    _bg.z_index = 999
    _bg.modulate.a = 0.0

    # 创建全屏TextureRect覆盖层
    _mod_cg_overlay = TextureRect.new()
    _mod_cg_overlay.texture = _texture
    _mod_cg_overlay.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
    _mod_cg_overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _mod_cg_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
    _mod_cg_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    _mod_cg_overlay.z_index = 1000
    _mod_cg_overlay.modulate.a = 0.0

    # 添加到CanvasLayer最上层
    canvas_layer_node.add_child(_bg)
    canvas_layer_node.add_child(_mod_cg_overlay)

    # 淡入动画 (0.5秒)
    var _tween_in: = get_tree().create_tween()
    _tween_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween_in.tween_property(_bg, "modulate:a", 1.0, 0.5)
    _tween_in.parallel().tween_property(_mod_cg_overlay, "modulate:a", 1.0, 0.5)

    # 等待3秒后淡出
    _tween_in.chain().tween_interval(3.0)
    _tween_in.chain().tween_property(_bg, "modulate:a", 0.0, 0.5)
    _tween_in.parallel().tween_property(_mod_cg_overlay, "modulate:a", 0.0, 0.5)
    _tween_in.chain().connect("finished", _mod_hide_join_country_cg.bind(_bg))


# MOD: 隐藏并销毁CG弹窗
func _mod_hide_join_country_cg(_bg: ColorRect = null) -> void:
    if _mod_cg_overlay != null and is_instance_valid(_mod_cg_overlay):
        _mod_cg_overlay.queue_free()
        _mod_cg_overlay = null
    if _bg != null and is_instance_valid(_bg):
        _bg.queue_free()


func _on_mw_clock_and_day_light_controller_to_day_sign() -> void :
    is_day = true
    _location_turn_off_light()

    # MOD修复: 林木再生提到每日链最前端(自带按天防重入)
    # 原BUG: 再生埋在每日链末尾的伐木场结算里, 一旦前面的mod逻辑(军饷/拍卖/经济/台风等)
    #        抛运行时错误, GDScript会中断整个函数, 后面的伐木场结算根本不执行 → 树林不恢复
    _mod_lumber_mill_regenerate_forest()





    if TeamUtils.get_player_morale() > 0:

        TeamUtils.player_team_add_learn_skill_exp()



        var _exp: = SkillUtils.get_exp_by_skill_train(WSData.get_player_team_node().team_info.skill_train, WSData.get_player_team_node().team_info.total)
        # MOD(第十六轮修复): 同 MWTeamPlayer.custom_train_end —— 英雄升级只改 hp_max，
        # 不标脏会让 6 秒定时器早退，team_info.hp_percent 卡在 100、队伍不回血。
        # 只在真的有人升级时标脏，不能每天无条件标。
        if TeamUtils.team_add_exp(WSData.get_player_team_simple_json_list(), _exp, false):
            WSData.get_player_team_node().mark_team_info_dirty()
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.ACQUIRE_EXP_DAILY_TRAIN, [_exp])
        _refresh_upgrade_soldier_icon()



    var _team_info: TeamInfo = WSData.get_player_team_info()
    var _food_depletion: bool = FoodUtils.handle_food_consume_alteration(
        WSData.get_player_data().goods, 0.5, 
        _team_info.food_consume_type, 

        _team_info.total + int(_team_info.capture_count * BSSoldierConfig.CAPTURE_FOOD_CONSUME_MULT)
    )
    _team_info.refresh_morale()
    if _food_depletion:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.FOOD_DEPLETION_MESSAGE)



    WSData.handle_prisoner_surrend_and_flee()

    mw_top_box_node.update_day_or_night(is_day)


    _refresh_build_info_and_hero_busy()


    call_deferred("_handle_barracks_overflow_daily")


    GlobalNpcTeamData.plus_power_value_by_time(1.0)

    # 正在坠机的修改 - 帝国联盟军每日检查
    GlobalNpcTeamData.check_imperial_union_army_daily()


    WSLocationData.refresh_dynamic_hero_location()


    WSData.handle_lord_revive()


    # MOD: 记录军饷前金币, 用于推算设施工人额外20%军饷
    var _mod_money_before_wage: int = WSData.get_player_money()
    WSData.maybe_pay_wage()

    # 经营支柱: 记一笔军饷支出（只记账，不改钱）
    EconomyUtils.record_spend(_mod_money_before_wage - WSData.get_player_money(), EconomyConstants.CATEGORY_WAGE)

    # MOD修复: 设施工人军饷必须在 maybe_pay_wage() 之后【立即】结算
    # 原BUG: 此块原位于每日链末尾, 中间的 _handle_player_income()(领地收入, 与军饷同日入账)
    #        和 _mod_mint_daily_settlement()(铸钱厂槽位对齐退款) 会增加金币,
    #        污染"原版军饷=扣款前-扣款后"的推算 → 收入≥军饷时推算≤0, 设施工人直接免军饷
    # 安全调用: load失败或出错不影响后续每日结算
    # 经营支柱: 设施工人军饷的估算值，交给发饷预警用
    var _mod_facility_wage_estimate: int = 0
    if _mod_wage_system_obj == null:
        _mod_wage_system_obj = MOD_WAGE_SYSTEM_SCRIPT.new()
    var _wage_script_res = MOD_WAGE_SYSTEM_SCRIPT
    if _wage_script_res != null:
        var _wage_obj = _mod_wage_system_obj
        _mod_facility_wage_estimate = _wage_obj.estimate_facility_extra_wage(_mod_lumber_mill_workers, _mod_mine_workers)
        var _wage_result: Dictionary = _wage_obj.pay_facility_extra_wage(_mod_money_before_wage, _mod_lumber_mill_workers, _mod_mine_workers)
        if not _wage_result.get("paid", false) and _wage_result.get("reason", "") == "insufficient_money":
            if _mod_lumber_mill_is_available():
                _mod_lumber_mill_morale = clampf(_mod_lumber_mill_morale - 15.0, 0.0, 100.0)
            if _mod_mine_is_available():
                _mod_mine_morale = clampf(_mod_mine_morale - 15.0, 0.0, 100.0)
        if _wage_result.get("paid", false):
            # 经营支柱: 记一笔设施工人军饷支出（只记账，不改钱）
            EconomyUtils.record_spend(int(_wage_result.get("extra", 0)), EconomyConstants.CATEGORY_WAGE_FACILITY)
        _wage_obj.show_wage_message(_wage_result)
    else:
        print("[MapMod] WARNING: ModWageSystem.gd 加载失败, 跳过军饷结算")


    GlobalCountryData.handle_toggle_war_status()


    _handle_player_income()

    # MOD: 每日检查拍卖行刷新(斯卡城) - 防御性调用, 出错不影响原版逻辑
    if WSLocationData.city_data.has(ISLAND_CITY_CODE):
        _mod_check_auction_daily_refresh()
    _mod_keep_ska_trade_disabled()
    # MOD: 每日检查台风事件 - 防御性调用, 出错不影响原版逻辑
    _mod_check_typhoon_daily()
    # MOD: 伐木场每日结算
    _mod_lumber_mill_daily_settlement()
    # MOD: 采矿场每日结算
    _mod_mine_daily_settlement()
    # MOD v19: 铸钱厂每日结算(熔矿铸币)
    _mod_mint_daily_settlement()
    # MOD: 每日修复岛屿NPC导航 (延迟到所有NPC的to_day之后执行)
    call_deferred("_mod_fix_island_npc_navigation")
    # MOD: 每20天强制将昙传送回原点
    _mod_teleport_chihiro_home_daily()

    # 经营支柱: 每日账本钩子，放在每日链最后（跨周期就结算上一期账，发饷前现金不够就提示）
    # 放最后是为了让结算时的现金包含当天所有收支，账本净利润才和实际钱的变化对得上
    # 经营支柱 3b: 商队寄售到期结算（按目的地城当日价，抽三成）。放在账本结算之前，
    # 寄售收入才记在它所属的那一期
    # 市场、自建商队和地方托管一起逐日补算。实体队伍只在当前日同步一次。
    EconomyMarketBgUtils.on_day_pass()
    EconomySquadSupplyUtils.on_day_pass()
    EconomyMoyanCommandUtils.on_day_pass()
    _mod_refresh_moyan_alert_badge()
    # 经营支柱 第五轮: 货铺每日结算（卖货、进货、掌柜工钱），放在寄售结算之前
    EconomyShopUtils.on_day_pass()
    EconomyConsignUtils.on_day_pass()
    # 经营支柱 M11: 玩家领地基础产业每日结算（维护费计入当期账本，产出优先自动入原版仓库）
    EconomyIndustryUtils.on_day_pass()
    EconomyUtils.on_day_pass(_mod_facility_wage_estimate)

    # 经营支柱 M3 前置: 追踪目标过期检查（过了到期日还在进行中的标成已过期）
    EconomyTrackUtils.on_day_pass()

    # 经营支柱 M3: 悬赏每日检查（过期的、目标队伍已经不在场的悬赏作废）
    EconomyBountyUtils.on_day_pass()

    # 经营支柱 M6: 临时雇佣兵每日钩子（发饷日记账、到期自动除名、到期前提醒）
    # 放在发饷之后，不新建 Timer，不自己扣钱
    EconomyHireUtils.on_day_pass()

    EconomyDispatchUtils.on_day_pass()

    # 经营支柱 M4 行商 2.0: 城市商誉缓衰减 + 官道行商 8 小事件日检
    EconomyTrade2Utils.on_day_pass()

func _mod_teleport_chihiro_home_daily() -> void:
    var _current_day: int = int(WSData.system_counter)
    if _current_day <= 0 or _current_day % 20 != 0:
        return
    # MOD: 岛屿领主(昙/江)每20天强制传送回各自出生点, 防止漂离海岛
    var _island_lord_spawn: Dictionary = {
        "mod_lord_hero_0001": Vector2(4350, 6570),
        "mod_lord_hero_0002": Vector2(4150, 6750),
    }
    for _lord_uid in _island_lord_spawn.keys():
        var _spawn_pos: Vector2 = _island_lord_spawn[_lord_uid]
        for _team_node in WSData.team_node_info.values():
            if not is_instance_valid(_team_node):
                continue
            if not (_team_node is MWTeamLord):
                continue
            if _team_node.get_leader_uid() != _lord_uid:
                continue
            # 跳过战斗中的队伍
            if _team_node.get_status() == MWTeamConstants.MW_TEAM_ACTION_STATUS_ENUM.ATTACK:
                continue
            # 传送
            _team_node.global_position = _spawn_pos
            _team_node.json.position = _spawn_pos
            _team_node.set_move_target(_spawn_pos)
            # 重置巡逻原点
            if _team_node.json.has("behavior_data"):
                _team_node.json.behavior_data.patrol_origin_position = _spawn_pos
            # 清除逃跑/追击状态
            _team_node.reset_flee_pursue_setting()
            print("[MapMod] 岛屿领主(", _lord_uid, ")每20天强制传送回原点: ", _spawn_pos)
            break


func _handle_player_income() -> void :

    for _location_code: String in SoldierUtils.get_player_fief_code_list():
        LocationUtils.handle_pending_income(_location_code)



    var _settlement_interval_days: = TeamConfig.WAGES_INTERVAL_DAYS

    if int(WSData.get_system_counter()) % _settlement_interval_days != 0:
        return

    var _pending_income_total: int = 0
    for _location_code: String in SoldierUtils.get_player_fief_code_list():
        _pending_income_total += LocationUtils.reset_pending_income_and_save_pre(_location_code)

    if _pending_income_total <= 0:
        return

    WSData.update_money(_pending_income_total, false)

    # 经营支柱: 记一笔税收收入（只记账，不改钱）
    EconomyUtils.record_income(_pending_income_total, EconomyConstants.CATEGORY_TAX)


    GlobalMessageInterface.add_settlement_income_message(_pending_income_total)

func _handle_barracks_overflow_daily() -> void :
    WSLocationData.handle_barracks_overflow_daily()

func _refresh_build_info_and_hero_busy() -> void :
    WSLocationData.refresh_all_build_status()
    SoldierUtils.refresh_hero_busy_info()

func _important_message_box_close_follow_up() -> void :

    _show_module()

func _handle_lord_disappear_bug() -> void :
    for _lord_hero_uid: String in WSData.fix_lord_disappear_bug_wait_list:
        WSData.handle_lord_defeated(_lord_hero_uid, Vector2.ZERO)



func player_release_hero_hook(_hero_uid: String) -> void :
    team_manage_interface_node.player_release_hero_hook(_hero_uid)



func _on_mw_clock_and_day_light_controller_to_night_sign() -> void :
    is_day = false
    _location_light()



    var _team_info: TeamInfo = WSData.get_player_team_info()
    var _food_depletion: bool = FoodUtils.handle_food_consume_alteration(WSData.get_player_data().goods, 0.5, _team_info.food_consume_type, _team_info.total)
    _team_info.refresh_morale()
    if _food_depletion:
        GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.FOOD_DEPLETION_MESSAGE)

    mw_top_box_node.update_day_or_night(is_day)


func _on_items_button_pressed():
    stop_include_camera()
    _hide_button_module_root()
    items_interface_node.init()
    items_interface_node.cshow()
    items_interface_node.left_show_save_category_and_need_save()


func _on_items_interface_close_sign():
    _follow_up_close_menu()

func _on_m_world_left_info_area_stop_or_run_sign(_value):
    if _value:
        run()
    else:
        stop()


func _on_common_camera_change_zoom_sign(_zoom):
    GlobalApplication.mw_update_zoom(_zoom)


func _on_team_info_button_pressed():
    stop_include_camera()
    _hide_button_module_root()



    var _node: = PLAYER_REL_INFO_INTERFACE.instantiate()
    player_rel_info_interface_root_node.add_child(_node)
    _node.connect("close_page_sign", _on_team_info_interface_close_sign)

    _node.init()

func _on_team_info_interface_close_sign():
    _follow_up_close_menu()

    player_team_node.refresh_banner()


func _on_mw_clock_system_time_pass_sign(_plus_time):
    mw_top_box_node.update_day()








func _on_game_info_button_pressed():
    stop_include_camera()
    _hide_button_module_root()

    var _node: GameInfoInterface = GAME_INFO_INTERFACE.instantiate()
    game_info_interface_root_node.add_child(_node)

    _node.connect("close_page_sign", _on_game_info_interface_close_page_sign)
    _node.connect("view_info_sign", _on_game_info_interface_view_info_sign)

    _node.init()

func _on_game_info_interface_close_page_sign():
    _follow_up_close_menu()


func _on_m_world_left_info_area_view_mode_sign():
    WSData.get_player_team_node().allow_choose()
    stop()
    _hide_button_module_root()
    view_func_root_node.cshow()


func _on_view_func_root_exit_view_mode_sign():
    WSData.get_player_team_node().forbid_choose()
    _follow_up_close_menu()
    _view_mode_unchoose()


func _on_weather_executor_change_weather_sign(_weather: MWorldConstants.WEATHER_TYPE_ENUM):
    # MOD: 台风进行中时锁定暴雨, 拦截天气系统切换
    if _mod_typhoon_active:
        change_weather(MWorldConstants.WEATHER_TYPE_ENUM.BIG_RAIN)
        return
    change_weather(_weather)


func _on_main_menu_button_pressed(_is_defeat_menu: = false) -> void :
    m_world_main_menu_node.cshow(_is_defeat_menu)
    stop_include_camera()
    _hide_button_module_root()


func _on_m_world_main_menu_back_game_sign() -> void :
    _follow_up_close_menu()


func _on_m_world_main_menu_save_game_sign() -> void :
    GlobalSave.save(true)
    _follow_up_close_menu()


func _on_m_world_main_menu_back_main_menu_sign() -> void :
    GlobalNode.game_root.change_to_start_interface()


func _on_m_world_main_menu_load_recent_save_sign() -> void :
    if not GlobalNode.game_root.load_recent_save():
        _follow_up_close_menu()


func _on_common_camera_mobile_click_sign(_position: Vector2) -> void :
    if not view_func_root_node.show_mode:
        _player_move_land(_position)


func _on_m_world_main_menu_open_settings_page_sign() -> void :
    stop_include_camera()
    settings_interface_node.cshow()

func _on_goods_exchange_interface_close_sign() -> void :
    location_enter_interface_node.show_button()
    # MOD: 拍卖行已改用SpecialBuildInterface大界面, 不再使用Grocery商店界面
    # 此处无需任何拍卖行相关处理 (旧代码引用的_mod_auction_orig_goods等变量已删除)

func _on_recruit_interface_close_page_sign() -> void :
    location_enter_interface_node.show_button()

    WSData.refresh_field_wages()

func _on_special_build_interface_close_page_sign() -> void :
    # MOD: 关闭特殊建筑界面时，同时关闭锻造/分发界面
    if mod_forge_interface_node != null and mod_forge_interface_node.visible:
        mod_forge_interface_node.hide_interface()
    if mod_equip_distribute_node != null and mod_equip_distribute_node.visible:
        mod_equip_distribute_node.hide_interface()
    # MOD v2: 关闭伐木场经营面板
    if mod_lumber_mill_interface_node != null and mod_lumber_mill_interface_node.visible:
        mod_lumber_mill_interface_node.hide_interface()
    # MOD: 关闭采矿场经营面板
    if mod_mine_interface_node != null and mod_mine_interface_node.visible:
        mod_mine_interface_node.hide_interface()
    # MOD: 拍卖行关闭处理 (不再替换recruit列表, 只需重置状态)
    if _mod_auction_active:
        _mod_auction_active = false
        _mod_auction_current_level = 0
        _mod_auction_dialogue_active = false
        _mod_auction_current_item_idx = -1
        _mod_auction_current_bid = 0
        _mod_auction_bid_round = 0
        _mod_auction_wait_round = 0
        _mod_auction_item_value = 0
        _mod_auction_bidders.clear()
        _mod_auction_bidder_budgets.clear()
        _mod_auction_opening_shown = false
        _mod_auction_last_bidder_text = ""
        _mod_auction_last_host_text = ""
        _mod_auction_list_page = 0
        print("[MapMod] 拍卖行界面已关闭")
    location_enter_interface_node.show_button()


func _on_special_build_interface_interact_with_charactar_sign(_npc_info: Dictionary) -> void:
    # MOD: 锻造/分发界面打开时不允许再次交互
    if mod_forge_interface_node != null and mod_forge_interface_node.visible:
        return
    if mod_equip_distribute_node != null and mod_equip_distribute_node.visible:
        return
    var _uid: String = _npc_info.get("npc_uid", "")

    # 经营支柱 · 水晶之河：光村织户与蓝旗阿岚现场事实对话（只读后台真值表，绝不二次结算）
    if _uid == "econ_story_weaver" or _uid == "econ_story_alan":
        const StoryUtils = preload("res://gd/util/EconomyCrystalRiverStoryUtils.gd")
        _mod_dialogue_active = true
        _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        _mod_current_npc_name = str(_npc_info.get("npc_name", "光村织户" if _uid == "econ_story_weaver" else "蓝旗阿岚"))
        var _story_loc: String = str(_npc_info.get("econ_story_loc", EconomyMarketBgConstants.LOC_DELA))
        var _story_tpl: Dictionary = StoryUtils.get_weaver_npc_dialogue_template() if _uid == "econ_story_weaver" else StoryUtils.get_alan_npc_dialogue_template(_story_loc)
        var _story_right: Dictionary = {
            "leader_uid": _uid,
            "leader_name": _mod_current_npc_name,
            "leader_gender": BSSoldierConstants.GENDER_ENUM.FEMALE if _uid == "econ_story_weaver" else BSSoldierConstants.GENDER_ENUM.MALE,
        }
        dialogue_interface_node.cshow()
        dialogue_interface_node.init(
            _story_tpl,
            WSData.get_player_team_node().get_dialogue_info(),
            _story_right
        )
        return

    # MOD: 赌徒老鬼 — 内嵌对话模板
    if _uid == "mod_gambler":
        _mod_gambler_dialogue_active = true
        _mod_dialogue_active = true
        _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        _mod_current_npc_name = _npc_info.get("npc_name", "赌徒老鬼")

        var _gambler_template: Dictionary = _mod_build_gambler_dialogue_template()
        var _gambler_right_info: Dictionary = {
            "leader_uid": _uid,
            "leader_name": _mod_current_npc_name,
            "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
        }
        dialogue_interface_node.cshow()
        dialogue_interface_node.init(
            _gambler_template,
            WSData.get_player_team_node().get_dialogue_info(),
            _gambler_right_info
        )
        return

    # CARD-B: 牌局入口 — 赌狗(酒馆牌局), 对话模板由 TavernCardPlayerDialogue.gd 提供
    if _uid == "tavern_card_player":
        _tavern_card_dialogue_active = true
        _mod_dialogue_active = true
        _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        _mod_current_npc_name = _npc_info.get("npc_name", "赌狗")

        var _card_dialogue_gd: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(_uid)
        if _card_dialogue_gd == null:
            return
        var _card_template: Dictionary = _card_dialogue_gd.get_current_dialogue_template()
        var _card_right_info: Dictionary = {
            "leader_uid": _uid,
            "leader_name": _mod_current_npc_name,
            "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
        }
        dialogue_interface_node.cshow()
        dialogue_interface_node.init(
            _card_template,
            WSData.get_player_team_node().get_dialogue_info(),
            _card_right_info
        )
        return

    # MOD: 赌物人不在此处特殊处理 — 走下面的通用分支,
    # 由 HeroDefaultData 登记的 dialogue_gd(ModAppraiserDialogue.gd)自动加载对话

    # 经营支柱 M9: 税务官 — 先记下是哪座村庄，再走下面的通用分支加载对话（ModTaxOfficerDialogue.gd）
    if _uid == EconomyTaxUtils.NPC_UID_TAX_OFFICER:
        DialogueCustomUtils.tax_officer_prepare(str(_npc_info.get("mod_tax_location_code", "")))
    # MOD: 铁匠/军需人员 — 内嵌对话模板，不加载外部.gd文件
    if _uid.begins_with("mod_blacksmith_") or _uid == "mod_quartermaster":
        _mod_blacksmith_dialogue_active = true
        # MOD修复: 设置对话活跃状态锁
        _mod_dialogue_active = true
        _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
        if _uid == "mod_quartermaster":
            _mod_current_is_quartermaster = true
        _mod_current_forge_type = _npc_info.get("mod_forge_type", "")
        _mod_current_npc_name = _npc_info.get("npc_name", "")

        # 内嵌对话模板（不调用load/preload，避免低性能手机闪退）
        var _template: Dictionary = _mod_build_dialogue_template(_uid, _mod_current_npc_name)
        var _right_info: Dictionary = {
            "leader_uid": _uid,
            "leader_name": _mod_current_npc_name,
            "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
        }
        dialogue_interface_node.cshow()
        dialogue_interface_node.init(
            _template,
            WSData.get_player_team_node().get_dialogue_info(),
            _right_info
        )
    else:
        dialogue_interface_node.cshow()
        dialogue_interface_node.interact_with_charactar_by_npc_info(_npc_info)


# MOD: 内嵌对话模板构建 — 不依赖外部.gd文件
func _mod_build_dialogue_template(_uid: String, _npc_name: String) -> Dictionary:
    var _greeting_text: String = ""
    var _greeting_text2: String = ""
    var _action_text: String = ""

    match _uid:
        "mod_blacksmith_armour":
            _greeting_text = "（盔甲铁匠正在敲打一副胸甲，叮叮当当的声音不绝于耳。看到你走近，他放下锤子擦了擦汗）"
            _greeting_text2 = "大人好！我专打盔甲，头盔、胸甲、护肩、靴子，样样在行。您要锻造什么防具？"
            _action_text = "我想锻造一些防具。"
        "mod_blacksmith_weapon":
            _greeting_text = "（武器铁匠正往剑刃上淬火，嗤的一声白烟升腾。他举起剑端详片刻，才注意到你）"
            _greeting_text2 = "大人！刀剑弓弩，只要您说得出，我就打得出。需要什么兵器？"
            _action_text = "我想锻造一些兵器。"
        "mod_blacksmith_harmour":
            _greeting_text = "（马铠铁匠正在给一副马面甲抛光，金属的光泽映在他专注的脸上。他听到脚步声抬起头）"
            _greeting_text2 = "大人来了！我别的不会，专打马铠。战马披上我打的甲，刀枪不入！您要锻什么马铠？"
            _action_text = "我想锻造一些马铠。"
        "mod_quartermaster":
            _greeting_text = "（军需人员正在清点物资，手里拿着一本厚厚的账册。看到你走近，他合上册子行了个礼）"
            _greeting_text2 = "大人！您的私卫们装备还缺不少。我这里可以帮您把背包里的装备分发给随行的私卫，您要看一看吗？"
            _action_text = "好，我来挑几件装备分发下去。"
        _:
            _greeting_text = "大人好！"
            _greeting_text2 = "需要什么？"
            _action_text = "锻造装备"

    # 构建扁平对话模板（无递归，无外部文件）
    var _options: Dictionary
    if _uid == "mod_quartermaster":
        # 军需人员 — 6个分发选项 + 告辞
        _options = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
            "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
            "option_list": [
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "分发装备",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["好，我来挑几件防具分发下去。"]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "分发主武器",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["我来分发一些主武器给私卫。"]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "分发副武器",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["我来分发一些副武器给私卫。"]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "分发备用武器",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["我来分发一些备用武器给私卫。"]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "分发马匹",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["我来挑几匹马分发下去。"]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "分发马铠",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["我来挑几副马铠分发下去。"]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE,
                    "oname": "告辞",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["先不打扰你了，回头见。"]}],
                }
            ]
        }
    else:
        _options = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
            "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
            "option_list": [
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                    "oname": "锻造装备",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": [_action_text]}],
                },
                {
                    "otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE,
                    "oname": "告辞",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [{"clist": ["先不打扰你了，回头见。"]}],
                }
            ]
        }
    var _greeting2: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": _uid,
        "content": [{"clist": [_greeting_text2]}],
        "next": _options,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": _uid,
        "content": [{"clist": [_greeting_text]}],
        "next": _greeting2,
    }
    return _greeting


# MOD: 赌徒老鬼对话模板 — 内嵌构建，不加载外部.gd文件
func _mod_build_gambler_dialogue_template() -> Dictionary:
    var _uid: String = "mod_gambler"
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {
                "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                "oname": "来一把骰子",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["来，陪我玩一把骰子。"]}],
            },
            {
                "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                "oname": "聊聊",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["你在这酒馆里混了多久了？"]}],
                "next": {
                    "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
                    "turn": DialogueConstants.SPEAKER_ENUM.B,
                    "turn_hero_uid": _uid,
                    "content": [{"clist": ["嘿，我在这酒馆里混了大半辈子了。什么人没见过？有钱的没钱的，赢了欢天喜地的，输了捶胸顿足的……"]}],
                    "next": {
                        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
                        "turn": DialogueConstants.SPEAKER_ENUM.B,
                        "turn_hero_uid": _uid,
                        "content": [{"clist": ["不过嘛，十赌九输这句话可不是白说的。你要是手痒痒想来一把，我奉陪。但别怪我没提醒你——见好就收才是真本事。"]}],
                        "next": {
                            "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
                            "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
                            "option_list": [
                                {
                                    "otype": DialogueConstants.OPTION_TYPE_ENUM.TALK,
                                    "oname": "来一把骰子",
                                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                                    "content": [{"clist": ["说得有理。来，掷一把。"]}],
                                },
                                {
                                    "otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE,
                                    "oname": "告辞",
                                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                                    "content": [{"clist": ["今天就聊到这吧，回头见。"]}],
                                }
                            ]
                        },
                    },
                },
            },
            {
                "otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE,
                "oname": "告辞",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["不打扰你了，回头见。"]}],
            }
        ]
    }
    var _greeting2: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": _uid,
        "content": [{"clist": ["哟，新面孔？坐下来，陪我老鬼玩两把骰子怎么样？小赌怡情嘛。"]}],
        "next": _options,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": _uid,
        "content": [{"clist": ["（角落里一个瘦削的老头正独自掷着骰子玩，骰子在木桌上滚来滚去。他抬起头，浑浊的眼睛里闪过一丝精光）"]}],
        "next": _greeting2,
    }
    return _greeting


func _on_team_exchange_interface_close_page_sign() -> void :
    location_enter_interface_node.show_button()
    WSData.refresh_garrison_wages_interval_by_location_code(GlobalTempData.get_current_location_code())
    WSData.refresh_field_wages()

func _on_warehouse_interface_close_sign() -> void :
    location_enter_interface_node.show_button()


# ---- MOD: 锻造装备界面 ----

# MOD: 军械场 — 只刷新玩家私卫，5天刷新一次每次5个，不刷新普通士兵
func _mod_add_player_guard_to_recruit() -> void:
    var _location_code: String = GlobalTempData.current_location_code
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if not _city_data.has("recruit"):
        _city_data["recruit"] = []
    var _recruit_list: Array = _city_data["recruit"]

    # 保存原始城市招募列表（过滤私卫，只保留普通士兵），关闭军械场时恢复
    var _saved_list: Array = []
    for _entry in _recruit_list:
        if _entry is Dictionary and _entry.get("uid", "") == "mod_player_guard":
            continue
        _saved_list.append(_entry)
    GlobalTempData.mod_armory_saved_recruit = _saved_list

    # 清空列表，只用独立的计数器决定显示多少私卫
    _city_data["recruit"] = []
    _recruit_list = _city_data["recruit"]

    # 动态设置私卫名字
    var _guard_name: String = SoldierUtils.get_player_name() + "私卫"
    if GlobalSoldierInfo.soldier_dic.has("mod_player_guard"):
        GlobalSoldierInfo.soldier_dic["mod_player_guard"]["name"] = _guard_name

    # 独立跟踪私卫招募数量（不依赖城市列表）
    var _player_team_json: Dictionary = TeamUtils.get_player_team_json()
    if not _player_team_json.has("mod_armory_refresh_time"):
        _player_team_json["mod_armory_refresh_time"] = {}
    if not _player_team_json.has("mod_armory_recruited"):
        _player_team_json["mod_armory_recruited"] = {}

    var _last_refresh: float = _player_team_json["mod_armory_refresh_time"].get(_location_code, -100.0)
    var _current_day: float = WSData.system_counter
    var _days_since: float = _current_day - _last_refresh

    # 5天刷新一次，重置招募计数
    if _days_since >= 5.0 or _last_refresh < 0:
        _player_team_json["mod_armory_recruited"][_location_code] = 0
        _player_team_json["mod_armory_refresh_time"][_location_code] = _current_day

    # 计算剩余可招募私卫数量 = 5 - 已招募
    var _recruited_count: int = int(_player_team_json["mod_armory_recruited"].get(_location_code, 0))
    var _guards_to_show: int = max(0, 5 - _recruited_count)

    # 生成私卫到招募列表
    for _i in range(_guards_to_show):
        var _simple_json: Dictionary = {"uid": "mod_player_guard"}
        SoldierUtils.repair_simple_json(_simple_json)
        _recruit_list.append(_simple_json)


# MOD: 确保玩家领地的广场招募列表不为空（过滤私卫后如果为空则生成初始士兵）
func _mod_ensure_city_recruit_not_empty() -> void:
    var _location_code: String = GlobalTempData.current_location_code
    var _city_data: Dictionary = WSLocationData.get_city_data(_location_code)
    if not _city_data.has("recruit"):
        _city_data["recruit"] = []
    var _recruit_list: Array = _city_data["recruit"]
    # 过滤私卫
    var _normal_list: Array = []
    for _entry in _recruit_list:
        if _entry is Dictionary and _entry.get("uid", "") == "mod_player_guard":
            continue
        # MOD修复: 治愈历史残留的白板招募条目（旧版未调用 repair_simple_json 生成，
        # 缺少 living_status/装备等字段，导致显示为无装备白板且招募后不进队伍）。
        # repair_simple_json 只补缺失字段，对已有完整数据的士兵是空操作，安全。
        if _entry is Dictionary and not _entry.has("living_status"):
            SoldierUtils.repair_simple_json(_entry)
        _normal_list.append(_entry)
    # 如果普通士兵列表为空，生成初始士兵
    if _normal_list.is_empty():
        # MOD修复(无限招兵bug): 必须检查招募刷新冷却时间，避免玩家招完兵后
        # 关闭再打开界面就立刻刷新出新的士兵。原版 handle_refresh_recruit 基于
        # recruit_refresh_time 按时间逐渐补充，这里不能绕过该冷却机制。
        var _player_team_json: Dictionary = TeamUtils.get_player_team_json()
        var _last_refresh: float = TeamUtils.get_refresh_time_recruit(_player_team_json, _location_code)
        var _interval: float = WSData.system_counter - _last_refresh
        # 仅在首次进入(从未刷新过, last_refresh < 0)或冷却已过(>= COMPLETE_REFRESH_RECRUIT_DAYS)时才生成
        if _last_refresh < 0.0 or _interval >= LocationConfig.COMPLETE_REFRESH_RECRUIT_DAYS:
            var _recruit_config: Dictionary = LocationUtils._get_recruit_config(_city_data)
            var _random_config: Dictionary = {}
            if _recruit_config.has("common"):
                for _key in _recruit_config.common.keys():
                    _random_config[_key] = _recruit_config.common.get(_key)
            for _i in range(10):
                var _soldier_uid = CommonUtils.random_item_weight(_random_config)
                if _soldier_uid != null:
                    # MOD修复: 必须调用 repair_simple_json 物化 random_part 装备、
                    # 设置 living_status/htype/hair/body，否则士兵会显示为无装备白板，
                    # 且因缺少 living_status 而不会出现在队伍列表中（与 WSLocationData.recruit_add 一致）
                    var _item_json: Dictionary = {"uid": _soldier_uid}
                    SoldierUtils.repair_simple_json(_item_json)
                    _normal_list.append(_item_json)
            # 记录刷新时间，防止下次进入时重复生成（与原版 _recruit_list_change 一致）
            TeamUtils.update_refresh_time_recruit(_location_code)
    _city_data["recruit"] = _normal_list


func _mod_show_forge_interface() -> void:
    if mod_forge_interface_node == null:
        var _script = load("res://gd/game/mwBuild/specialBuild/ModForgeInterface.gd")
        if _script == null:
            _mod_msg("锻造界面加载失败(MOD文件缺失)", 3.0, false)
            print("[MapMod] WARNING: ModForgeInterface.gd 加载失败")
            return
        mod_forge_interface_node = Control.new()
        mod_forge_interface_node.set_script(_script)
        mod_forge_interface_node.connect("close_page_sign", _on_mod_forge_close_page_sign)
        # MOD: 作为 SpecialBuildInterface 的子节点，原版X按钮可直接关闭
        special_build_interface_node.add_child(mod_forge_interface_node)
    mod_forge_interface_node.set_forge_type(_mod_current_forge_type)
    mod_forge_interface_node.show_interface()


func _on_mod_forge_close_page_sign() -> void:
    # 锻造界面关闭后，同时关闭特殊建筑界面，回到卡片列表
    if special_build_interface_node.visible:
        special_build_interface_node.chide()
    location_enter_interface_node.show_button()


# MOD: 显示装备分发界面
func _mod_show_equip_distribute_interface(_mode: String = "armor") -> void:
    if mod_equip_distribute_node == null:
        var _script = load("res://gd/game/mwBuild/specialBuild/ModEquipDistributeInterface.gd")
        if _script == null:
            _mod_msg("装备分发界面加载失败(MOD文件缺失)", 3.0, false)
            print("[MapMod] WARNING: ModEquipDistributeInterface.gd 加载失败")
            return
        mod_equip_distribute_node = Control.new()
        mod_equip_distribute_node.set_script(_script)
        mod_equip_distribute_node.connect("close_page_sign", _on_mod_equip_distribute_close_page_sign)
        special_build_interface_node.add_child(mod_equip_distribute_node)
    mod_equip_distribute_node.distribute_mode = _mode
    mod_equip_distribute_node.show_interface()


func _on_mod_equip_distribute_close_page_sign() -> void:
    if special_build_interface_node.visible:
        special_build_interface_node.chide()
    location_enter_interface_node.show_button()


# MOD: 骰子赌局界面
func _mod_show_dice_gamble_interface() -> void:
    if mod_dice_gamble_interface_node == null:
        var _script = load("res://gd/game/interface/ModDiceGambleInterface.gd")
        if _script == null:
            print("[MapMod] WARNING: ModDiceGambleInterface.gd 加载失败")
            return
        mod_dice_gamble_interface_node = Control.new()
        mod_dice_gamble_interface_node.set_script(_script)
        mod_dice_gamble_interface_node.connect("close_page_sign", _on_mod_dice_gamble_close_page_sign)
        # 作为 SpecialBuildInterface 的子节点，确保在正确的UI层级
        special_build_interface_node.add_child(mod_dice_gamble_interface_node)
    mod_dice_gamble_interface_node.show_interface()


func _on_mod_dice_gamble_close_page_sign() -> void:
    # 赌局界面关闭后，回到酒馆NPC列表
    if special_build_interface_node.visible:
        special_build_interface_node.unchoose_charactar_card()


# CARD-B: 牌局入口 — 酒馆牌局界面(二十一点/比大小/炸金花)
func _show_tavern_card_game(_mode: String = "blackjack") -> void:
    if tavern_card_game_interface_node == null:
        var _card_game_script = load("res://gd/game/interface/CardGameInterface.gd")
        if _card_game_script == null:
            print("[MapMod] WARNING: CardGameInterface.gd 加载失败")
            return
        tavern_card_game_interface_node = Control.new()
        tavern_card_game_interface_node.set_script(_card_game_script)
        tavern_card_game_interface_node.connect(
            "close_page_sign", _on_tavern_card_game_close_page_sign
        )
        # 作为 SpecialBuildInterface 的子节点，确保在正确的UI层级
        special_build_interface_node.add_child(tavern_card_game_interface_node)
    tavern_card_game_interface_node.show_interface(_mode)


func _on_tavern_card_game_close_page_sign() -> void:
    # 牌局界面关闭后，回到酒馆NPC列表
    if special_build_interface_node.visible:
        special_build_interface_node.unchoose_charactar_card()

# MOD: 赌物人(猜装备价格)界面
func _mod_show_appraiser_gamble_interface() -> void:
    if mod_appraiser_gamble_interface_node == null:
        var _script = load("res://gd/game/interface/ModAppraiserGambleInterface.gd")
        if _script == null:
            print("[MapMod] WARNING: ModAppraiserGambleInterface.gd 加载失败")
            return
        mod_appraiser_gamble_interface_node = Control.new()
        mod_appraiser_gamble_interface_node.set_script(_script)
        mod_appraiser_gamble_interface_node.connect("close_page_sign", _on_mod_appraiser_gamble_close_page_sign)
        # 作为 SpecialBuildInterface 的子节点，确保在正确的UI层级
        special_build_interface_node.add_child(mod_appraiser_gamble_interface_node)
    mod_appraiser_gamble_interface_node.init(GlobalTempData.current_location_code)
    mod_appraiser_gamble_interface_node.show_interface()


func _on_mod_appraiser_gamble_close_page_sign() -> void:
    # 赌物人界面关闭后，回到酒馆NPC列表
    if special_build_interface_node.visible:
        special_build_interface_node.unchoose_charactar_card()


# MOD: 监狱界面关闭后回到地点菜单
func _on_mod_prison_close_page_sign() -> void:
    location_enter_interface_node.show_button()


func _on_game_info_interface_view_info_sign(_soldier_prop: BSSoldierProp) -> void :
    _view_soldier_info(_soldier_prop)

func _on_special_build_interface_view_soldier_info_sign(_uid: String) -> void :
    var _soldier_prop: BSSoldierProp = SoldierUtils.get_bs_soldier_prop_by_uid(_uid)
    _view_soldier_info(_soldier_prop)

func _on_recruit_interface_view_soldier_info_sign(_soldier_prop: BSSoldierProp) -> void :
    _view_soldier_info(_soldier_prop)


func _on_m_world_left_info_area_player_camping_sign() -> void :
    player_team_node.camping()
    hide_player_path_line()
    tip_cshow_camping()


func _on_m_world_left_info_area_player_train_sign() -> void :
    player_team_node.train()
    hide_player_path_line()
    tip_node.cshow(TIP_ENUM.TRAIN)

func _on_team_manage_interface_talk_to_prisoner_hero_sign(_hero_uid: String) -> void :
    var _dialogue_gd: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(_hero_uid)
    # MOD修复: 无对话文件的英雄(如mod_boss_conquest_knight)会导致null引用崩溃
    if _dialogue_gd == null:
        print("[Mod] 该英雄没有对话文件, 无法对话: ", _hero_uid)
        return
    # MOD修复: 设置对话活跃状态锁
    _mod_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    dialogue_interface_node.cshow()
    dialogue_interface_node.init(
        _dialogue_gd.get_captured_wait_for_release_dialogue(), 
        TeamUtils.get_player_team_node().get_dialogue_info(), 
        DialogueUtils.get_dialogue_info(_hero_uid)
    )


# ===================== 新地图扩展 =====================

const EXPANDED_BOTTOM = 8000

# MOD日志: 写入文件, 帮助定位闪退位置
static var _mod_log_enabled: bool = true
static var _mod_log_file: FileAccess = null

static func _mod_log(_msg: String, _v1 = "", _v2 = "", _v3 = "") -> void:
    if not _mod_log_enabled:
        return
    if _mod_log_file == null:
        _mod_log_file = FileAccess.open("user://mod_crash_log.txt", FileAccess.WRITE)
        if _mod_log_file == null:
            _mod_log_enabled = false
            return
    var _line = str(Time.get_ticks_msec()) + " " + _msg
    if str(_v1) != "":
        _line += " " + str(_v1)
    if str(_v2) != "":
        _line += " " + str(_v2)
    if str(_v3) != "":
        _line += " " + str(_v3)
    _mod_log_file.store_line(_line)
    _mod_log_file.flush()
    print("[MapMod] ", _line)

func _setup_new_map() -> void:
    _mod_log("setup_new_map: START")
    print("[MapMod] 开始初始化新地图...")

    var map_root = get_node_or_null("MapRoot")
    if not map_root:
        print("[MapMod] 错误: MapRoot 不存在")
        return

    # 1. 加载海水纹理 (复用游戏现有的 water_base.png)
    var water_tex = _load_map_tex("map02/water_base.png")
    if water_tex:
        var water_w = water_tex.get_width()
        var water_h = water_tex.get_height()
        var water_scale = 2.0
        var tile_display_w = water_w * water_scale
        var tile_display_h = water_h * water_scale

        var tile_positions = [
            Vector2(tile_display_w / 2.0, 4000 + tile_display_h / 2.0),
            Vector2(tile_display_w * 1.5, 4000 + tile_display_h / 2.0),
        ]

        for i in range(tile_positions.size()):
            var water_sprite = Sprite2D.new()
            water_sprite.name = "NewMapWater" + str(i)
            water_sprite.position = tile_positions[i]
            water_sprite.scale = Vector2(water_scale, water_scale)
            water_sprite.z_index = -10
            water_sprite.texture = water_tex
            map_root.add_child(water_sprite)
    else:
        print("[MapMod] 警告: 海水纹理加载失败")

    # 3. 加载岛屿底图并放置在扩展区域中心
    var island_tex = _load_map_tex("newisland/newisland_base.png")
    if island_tex:
        var island_w = island_tex.get_width()
        var island_h = island_tex.get_height()
        var island_target_h = 3500.0
        var island_scale = island_target_h / island_h
        var island_sprite = Sprite2D.new()
        island_sprite.name = "NewMapIsland"
        island_sprite.position = Vector2(4000, 6000)
        island_sprite.scale = Vector2(island_scale, island_scale)
        island_sprite.z_index = -9
        island_sprite.texture = island_tex
        map_root.add_child(island_sprite)
        print("[MapMod] 岛屿已添加: ", island_w, "x", island_h, " scale=", island_scale)
    else:
        print("[MapMod] 警告: 岛屿纹理加载失败")

    # 4. 更新 map_size
    map_size = Vector2(common_camera_node.limit_right, common_camera_node.limit_bottom)

    # 4.5 更新雨效范围
    if mwb_rain_root_node:
        mwb_rain_root_node.update_size(map_size)

    # 4.6 岛屿导航网格 + 边缘空气墙
    # 导航修改延迟0.5秒, 确保NavigationServer完全就绪
    var _nav_timer = Timer.new()
    _nav_timer.name = "NavSetupTimer"
    _nav_timer.one_shot = true
    _nav_timer.wait_time = 0.5
    _nav_timer.timeout.connect(_setup_island_navigation)
    add_child(_nav_timer)
    _nav_timer.start()
    _setup_island_boundary_walls()
    _mod_log("setup_new_map: boundary walls done")

    # 5. 放置岛屿树木 (避开所有建筑物)
    _place_island_trees()
    _place_port()
    _mod_log("setup_new_map: port placed")
    
    # 6. 斯卡城已在init()中提前创建, 此处跳过

    # 7. 港口传送轮询Timer (不依赖reach_point, 因为碰撞体可能阻挡导航)
    var _port_timer = Timer.new()
    _port_timer.name = "PortTeleportTimer"
    _port_timer.wait_time = 0.2
    _port_timer.timeout.connect(_check_port_teleport)
    _port_timer.timeout.connect(_check_lumber_mill_arrival)
    _port_timer.timeout.connect(_check_mine_arrival)
    add_child(_port_timer)
    _port_timer.start()

    # 8. MOD: 岛屿NPC导航修复Timer (每2秒检查, 防止岛屿NPC被导航到大陆)
    var _nav_fix_timer = Timer.new()
    _nav_fix_timer.name = "IslandNavFixTimer"
    _nav_fix_timer.wait_time = 2.0
    _nav_fix_timer.timeout.connect(_mod_fix_island_npc_navigation)
    add_child(_nav_fix_timer)
    _nav_fix_timer.start()

    _mod_log("setup_new_map: ALL DONE")
    print("[MapMod] 初始化完成")

# ===================== 岛屿导航网格 =====================
# 真实海岸线 + 空气墙障碍烘焙: 阻挡海水 + NPC避开山体空气墙
# MOD: 将空气墙数据喂给导航网格, NPC寻路自动避开山体和城市空气墙

# 山体空气墙矩形数据 (x,y,w,h) — 与 _setup_island_boundary_walls() 的 wall_data 一致
const MOD_NAV_AIRWALL_DATA = "3429,4250,336,112;3429,4362,448,112;3989,4362,224,112;4102,4362,560,112;3429,4474,784,112;4102,4474,784,112;3429,4586,784,112;4102,4586,784,112;3429,4698,784,112;4102,4698,672,112;4886,4810,336,112;3317,4922,896,112;4102,4922,672,112;4774,4922,448,112;2756,5034,336,112;3317,5034,896,112;4102,5034,1120,112;2756,5146,448,112;3205,5146,1008,112;4102,5146,1120,112;2756,5258,448,112;3093,5258,1120,112;4102,5258,1120,112;2756,5371,448,112;3093,5371,1120,112;4102,5371,1120,112;2756,5483,448,112;3093,5483,1120,112;4102,5483,1120,112;2756,5595,448,112;3093,5595,336,112;3877,5595,336,112;4102,5595,1120,112;2756,5707,448,112;3093,5707,448,112;4550,5707,672,112;2756,5819,448,112;3093,5819,336,112;4774,5819,336,112;2756,5931,448,112;3093,5931,336,112;4774,5931,336,112;2756,6043,448,112;3093,6043,336,112;4774,6043,224,112;2868,6155,336,112;3093,6155,224,112;4662,6155,448,112;2868,6267,336,112;4662,6267,560,112;2868,6380,336,112;4662,6380,560,112;2868,6492,336,112;4662,6492,672,112;2868,6604,336,112;4662,6604,672,112;2980,6716,224,112;4662,6716,672,112;2980,6828,224,112;3093,6828,224,112;4662,6828,672,112;2980,6940,224,112;3093,6940,224,112;4662,6940,672,112;2980,7052,224,112;3093,7052,336,112;4774,7052,448,112;2980,7164,224,112;3093,7164,336,112;2868,7276,336,112;3093,7276,336,112;2980,7389,224,112;3093,7389,336,112"
# 城市空气墙中心位置和近似半径 (与 _create_city_air_wall 一致)
const MOD_NAV_CITY_WALL_POS = Vector2(3820, 7320)
const MOD_NAV_CITY_WALL_RADIUS = 120.0

func _find_nav_region_recursive(node: Node) -> NavigationRegion2D:
    if node is NavigationRegion2D:
        return node
    for child in node.get_children():
        var result = _find_nav_region_recursive(child)
        if result != null:
            return result
    return null

func _setup_island_navigation() -> void:
    # MOD: 将空气墙数据喂给导航网格 — NPC寻路自动避开山体和城市空气墙
    # 方案A(优先): 烘焙 — 用 NavigationServer2D.bake_from_source_geometry_data 烘焙含障碍的岛屿导航
    # 方案B(后备): 过滤 — 扇形三角剖分, 跳过重心/顶点落在空气墙内的三角形
    var coast_data = "3483,4250;3670,4312;3886,4441;4310,4341;4450,4344;4625,4397;4775,4529;4829,4656;4816,4752;4692,4929;4711,4985;4762,4985;4980,4799;5026,4799;5078,4857;5143,5010;5174,5244;5174,5531;5100,5838;5100,6077;5154,6227;5174,6698;5217,6744;5260,6942;5260,7112;5228,7149;5237,7303;5271,7367;5311,7614;5345,7689;5286,7737;4711,7737;4565,7630;4369,7717;4315,7706;4235,7643;4035,7674;3928,7654;3628,7674;3495,7612;3364,7641;3247,7578;3188,7476;3049,7445;2959,7484;3008,7552;2956,7598;2889,7505;2895,7419;2838,7337;2743,7380;2727,7318;2698,7301;2653,7344;2696,7245;2698,6751;2772,6539;2770,6163;2718,6059;2691,5773;2693,5347;2738,5200;2741,5099;2785,5039;2860,5052;3040,5199;3122,5334;3158,5323;3243,5105;3424,4350;3483,4251"
    var coords = coast_data.split(";")

    var coast_points = PackedVector2Array()
    for coord in coords:
        var xy = coord.split(",")
        coast_points.append(Vector2(int(xy[0]), int(xy[1])))

    var map_root = get_node_or_null("MapRoot")
    if not map_root:
        print("[MapMod] 警告: MapRoot不存在")
        return

    var existing_region = _find_nav_region_recursive(map_root)
    if existing_region == null:
        print("[MapMod] 未找到现有 NavigationRegion2D")
        return

    var old_poly = existing_region.navigation_polygon
    if old_poly == null:
        print("[MapMod] 现有 NavigationRegion2D 没有 NavigationPolygon")
        return

    var old_vert_count = old_poly.vertices.size()
    var old_poly_count = old_poly.get_polygon_count()
    print("[MapMod] 现有导航: ", old_vert_count, " 顶点, ", old_poly_count, " 多边形")

    # 计算岛屿重心 (方案B后备用)
    var center = Vector2.ZERO
    for p in coast_points:
        center += p
    center /= coast_points.size()

    # 尝试方案A: 烘焙含空气墙障碍的岛屿导航多边形
    var baked_island_poly = _bake_island_nav_with_airwalls(coast_points, old_poly.agent_radius)

    # 构建新的导航多边形: 保留主大陆原有顶点和多边形 + 添加岛屿导航面
    var new_poly = NavigationPolygon.new()
    new_poly.agent_radius = old_poly.agent_radius

    # 顶点: 原有顶点
    var all_vertices = PackedVector2Array()
    for v in old_poly.vertices:
        all_vertices.append(v)

    # 保留主大陆原有所有多边形
    for i in range(old_poly_count):
        new_poly.add_polygon(old_poly.get_polygon(i))

    if baked_island_poly != null and baked_island_poly.get_polygon_count() > 0:
        # 方案A: 使用烘焙结果 (含空气墙空洞, NPC寻路自动绕开)
        var island_vert_offset = all_vertices.size()
        for v in baked_island_poly.vertices:
            all_vertices.append(v)
        new_poly.vertices = all_vertices
        for i in range(baked_island_poly.get_polygon_count()):
            var poly = baked_island_poly.get_polygon(i)
            var adjusted = PackedInt32Array()
            for idx in poly:
                adjusted.append(idx + island_vert_offset)
            new_poly.add_polygon(adjusted)
        print("[MapMod] 岛屿导航使用烘焙方案(含空气墙障碍): ", baked_island_poly.get_polygon_count(), " 岛屿多边形")
    else:
        # 方案B: 扇形三角剖分 + 过滤空气墙区域
        var center_idx = all_vertices.size()
        all_vertices.append(center)
        for p in coast_points:
            all_vertices.append(p)
        new_poly.vertices = all_vertices

        var n = coast_points.size()
        var added_count = 0
        var skipped_count = 0
        for i in range(n):
            var v1 = coast_points[i]
            var v2 = coast_points[(i + 1) % n]
            var centroid = (center + v1 + v2) / 3.0
            if _is_point_in_airwall(centroid) or _is_point_in_airwall(v1) or _is_point_in_airwall(v2):
                skipped_count += 1
                continue
            var tri = PackedInt32Array()
            tri.append(center_idx)
            tri.append(center_idx + 1 + i)
            tri.append(center_idx + 1 + (i + 1) % n)
            new_poly.add_polygon(tri)
            added_count += 1
        print("[MapMod] 岛屿导航使用过滤方案: 保留 ", added_count, " 跳过 ", skipped_count, " (空气墙区域)")

    existing_region.navigation_polygon = new_poly

    if get_world_2d():
        NavigationServer2D.map_force_update(get_world_2d().navigation_map)

    print("[MapMod] 岛屿导航完成! 总多边形: ", new_poly.get_polygon_count())

# 烘焙岛屿导航多边形 (含空气墙障碍物) — 方案A
func _bake_island_nav_with_airwalls(coast_points: PackedVector2Array, agent_radius: float) -> NavigationPolygon:
    # 检查API可用性 (Godot 4.1+)
    if not ClassDB.class_exists("NavigationMeshSourceGeometryData2D"):
        print("[MapMod] NavigationMeshSourceGeometryData2D 不可用, 使用过滤方案")
        return null
    if not NavigationServer2D.has_method("bake_from_source_geometry_data"):
        print("[MapMod] bake_from_source_geometry_data 不可用, 使用过滤方案")
        return null

    var source_data = NavigationMeshSourceGeometryData2D.new()

    # 添加岛屿海岸线作为可通行轮廓
    source_data.add_traversable_outline(coast_points)

    # 添加山体空气墙矩形作为障碍物
    var wall_rects = MOD_NAV_AIRWALL_DATA.split(";")
    var obstruction_count = 0
    for rect_str in wall_rects:
        var parts = rect_str.split(",")
        if parts.size() < 4:
            continue
        var x = int(parts[0])
        var y = int(parts[1])
        var w = int(parts[2])
        var h = int(parts[3])
        var outline = PackedVector2Array([
            Vector2(x, y),
            Vector2(x + w, y),
            Vector2(x + w, y + h),
            Vector2(x, y + h)
        ])
        source_data.add_obstruction_outline(outline)
        obstruction_count += 1

    # 添加城市空气墙(近似圆形)作为障碍物
    var city_outline = PackedVector2Array()
    for i in range(16):
        var angle = i * TAU / 16.0
        city_outline.append(MOD_NAV_CITY_WALL_POS + Vector2(cos(angle), sin(angle)) * MOD_NAV_CITY_WALL_RADIUS)
    source_data.add_obstruction_outline(city_outline)
    obstruction_count += 1

    print("[MapMod] 烘焙: ", obstruction_count, " 个障碍物轮廓")

    var island_poly = NavigationPolygon.new()
    island_poly.agent_radius = agent_radius
    NavigationServer2D.bake_from_source_geometry_data(island_poly, source_data)

    if island_poly.get_polygon_count() == 0:
        print("[MapMod] 烘焙失败: 无多边形生成")
        return null

    print("[MapMod] 烘焙成功: ", island_poly.get_polygon_count(), " 多边形, ", island_poly.vertices.size(), " 顶点")
    return island_poly

# 检查点是否在任一空气墙内 (山体矩形 + 城市圆形) — 方案B后备用
func _is_point_in_airwall(point: Vector2) -> bool:
    var wall_rects = MOD_NAV_AIRWALL_DATA.split(";")
    for rect_str in wall_rects:
        var parts = rect_str.split(",")
        if parts.size() < 4:
            continue
        var x = float(parts[0])
        var y = float(parts[1])
        var w = float(parts[2])
        var h = float(parts[3])
        if point.x >= x and point.x <= x + w and point.y >= y and point.y <= y + h:
            return true
    # 检查城市空气墙(圆形)
    if point.distance_to(MOD_NAV_CITY_WALL_POS) < MOD_NAV_CITY_WALL_RADIUS:
        return true
    return false

# ===================== MOD: 岛屿NPC导航修复 =====================
# 取消小岛上NPC队伍的导航限制: 防止岛屿NPC被导航系统强制引导到主大陆
# 每2秒由Timer调用, 检查岛屿NPC目标, 兜底重置残留的大陆目标
# MOD: 增加卡墙检测 — NPC长时间不动时重新分配目标(避开空气墙)
const MOD_ISLAND_NPC_BOUNDS_X_MIN = 2900.0
const MOD_ISLAND_NPC_BOUNDS_X_MAX = 5200.0
const MOD_ISLAND_NPC_BOUNDS_Y_MIN = 4350.0
const MOD_ISLAND_NPC_BOUNDS_Y_MAX = 7700.0
var _mod_npc_prev_positions: Dictionary = {}  # {uid: {pos: Vector2, stuck_count: int}}

func _mod_fix_island_npc_navigation() -> void:
    if not is_instance_valid(team_root_node):
        return
    for _child in team_root_node.get_children():
        if not (_child is MWTeam):
            continue
        # 跳过玩家队伍
        if _child.is_player:
            continue
        # 跳过商队 (商队由港口传送系统管理, 允许前往港口)
        if _child.get_team_role() == MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY:
            continue
        # MOD: 不跳过正在逃跑的NPC — 需要检测卡墙并传送脱困
        # (之前完全跳过导致昙卡在山体空气墙缝隙里无法脱困)
        var _is_fleeing = _child.flee_speed_boost_mult > 1.0
        # 只处理位于岛屿上的NPC (y>4000表示在岛屿)
        if _child.global_position.y <= 4000.0:
            continue
        # 获取导航代理
        var _nav_agent = _child.get_node_or_null("NavigationAgent2D")
        if _nav_agent == null:
            continue
        # 兜底: 如果目标仍在大陆, 重置到岛屿内 (逃跑中的NPC也检查)
        var _target: Vector2 = _nav_agent.target_position
        if _target.y <= 4000.0:
            var _new_x: float = float(CommonUtils.random_num2(int(MOD_ISLAND_NPC_BOUNDS_X_MIN), int(MOD_ISLAND_NPC_BOUNDS_X_MAX)))
            var _new_y: float = float(CommonUtils.random_num2(int(MOD_ISLAND_NPC_BOUNDS_Y_MIN), int(MOD_ISLAND_NPC_BOUNDS_Y_MAX)))
            _nav_agent.target_position = Vector2(_new_x, _new_y)
            print("[MapMod] 岛屿NPC导航修复: ", _child.name, " 目标从(", _target.x, ",", _target.y, ")重置到(", _new_x, ",", _new_y, ")")
            continue
        # MOD: 卡墙检测 — 如果NPC位置几乎没变, 可能卡在空气墙上
        var _uid = _child.get_uid()
        var _cur_pos = _child.global_position
        # 逃跑中的NPC用更低的卡墙阈值(2次=4秒), 普通NPC用3次(6秒)
        var _stuck_threshold = 3 if not _is_fleeing else 2
        if _mod_npc_prev_positions.has(_uid):
            var _prev = _mod_npc_prev_positions[_uid]
            var _dist = _cur_pos.distance_to(_prev.pos)
            if _dist < 20.0:
                # 几乎没动, 增加卡墙计数
                _prev.stuck_count += 1
                if _prev.stuck_count >= _stuck_threshold:
                    var _safe_target
                    if _is_fleeing:
                        # 逃跑中的NPC: 物理身体可能被空气墙包围, move_and_slide穿不过去
                        # 直接传送到安全点, 然后设置新目标
                        _safe_target = _find_safe_island_target(_cur_pos)
                        _child.global_position = _safe_target
                        _nav_agent.target_position = _safe_target
                        print("[MapMod] 岛屿NPC卡墙传送脱困: ", _child.name, " 从(", _cur_pos.x, ",", _cur_pos.y, ")传送到(", _safe_target.x, ",", _safe_target.y, ")")
                    else:
                        # 普通NPC: 只改目标, 让导航系统重新规划路线
                        _safe_target = _find_safe_island_target(_cur_pos)
                        _nav_agent.target_position = _safe_target
                        print("[MapMod] 岛屿NPC卡墙修复: ", _child.name, " 从(", _cur_pos.x, ",", _cur_pos.y, ")重定向到(", _safe_target.x, ",", _safe_target.y, ")")
                    _prev.stuck_count = 0
                    _prev.pos = _child.global_position
            else:
                _prev.stuck_count = 0
                _prev.pos = _cur_pos
        else:
            _mod_npc_prev_positions[_uid] = {"pos": _cur_pos, "stuck_count": 0}

    # MOD: 清理已删除NPC的缓存条目, 防止内存泄漏
    if _mod_npc_prev_positions.size() > 200:
        var _valid_uids = {}
        for _child2 in team_root_node.get_children():
            if _child2 is MWTeam:
                _valid_uids[_child2.get_uid()] = true
        var _keys_to_remove = []
        for _k in _mod_npc_prev_positions.keys():
            if not _valid_uids.has(_k):
                _keys_to_remove.append(_k)
        for _k in _keys_to_remove:
            _mod_npc_prev_positions.erase(_k)

# 在岛屿范围内找一个不在空气墙内的安全目标点
func _find_safe_island_target(_from_pos: Vector2) -> Vector2:
    for _attempt in range(10):
        var _x = float(CommonUtils.random_num2(int(MOD_ISLAND_NPC_BOUNDS_X_MIN), int(MOD_ISLAND_NPC_BOUNDS_X_MAX)))
        var _y = float(CommonUtils.random_num2(int(MOD_ISLAND_NPC_BOUNDS_Y_MIN), int(MOD_ISLAND_NPC_BOUNDS_Y_MAX)))
        var _candidate = Vector2(_x, _y)
        if not _is_point_in_airwall(_candidate):
            return _candidate
    # 10次都没找到, 返回斯卡城附近(肯定不在空气墙内)
    return ISLAND_CITY_POS + Vector2(200, 200)

# 斯卡城保留对玩家开放的市场，跨海 NPC 商队在导航支持完善前保持关闭。
func _mod_keep_ska_trade_disabled() -> void:
    var _city_node := GlobalLocationData.get_location_node(ISLAND_CITY_CODE) as MWLocationCity
    if _city_node != null and _city_node.open_economic_system:
        _city_node.open_economic_system = false
        _city_node.trade_city_code_list.clear()

# ===================== 山体空气墙 =====================
# 从岛屿纹理提取山体区域, 生成物理碰撞墙阻挡玩家

func _setup_island_boundary_walls() -> void:
    var _island_data_script = load("res://gd/game/map/ModIslandData.gd")
    if not _island_data_script:
        push_error("[MapMod] ModIslandData.gd not found — boundary walls skipped")
        return
    var wall_data: String = _island_data_script.WALL_DATA
    var rects = wall_data.split(";")

    var map_root = get_node_or_null("MapRoot")
    if not map_root:
        map_root = self

    # 单个 StaticBody2D + 多个 CollisionShape2D
    # 避免 CheckArea 检测到多个 body (v13 崩溃原因)
    var mountain_body = StaticBody2D.new()
    mountain_body.name = "MountainWalls"
    mountain_body.collision_layer = 1024
    mountain_body.collision_mask = 0
    map_root.add_child(mountain_body)

    var wall_count = 0
    for rect_str in rects:
        var parts = rect_str.split(",")
        if parts.size() < 4:
            continue
        var x = int(parts[0])
        var y = int(parts[1])
        var w = int(parts[2])
        var h = int(parts[3])

        var col_shape = CollisionShape2D.new()
        var rect_shape = RectangleShape2D.new()
        rect_shape.size = Vector2(w, h)
        col_shape.shape = rect_shape
        col_shape.position = Vector2(x + w / 2.0, y + h / 2.0)
        mountain_body.add_child(col_shape)
        wall_count += 1

    print("[MapMod] 山体空气墙创建完成: ", wall_count, " 个碰撞体")

# ===================== 斯卡城 (MWCity0009) =====================
const ISLAND_CITY_POS = Vector2(3820, 7320)
const ISLAND_CITY_CODE = "MWCity0009"

func _place_island_city() -> void:
    var city_root = get_node_or_null("ObjectRoot/MapObjectRoot/CityRoot")
    if not city_root:
        print("[MapMod] CityRoot不存在, 无法放置斯卡城")
        return

    # 检查是否已存在 (用free()立即释放, 不用await)
    var existing = city_root.get_node_or_null(ISLAND_CITY_CODE)
    if existing:
        existing.free()

    # 直接在MWorldScene中构建完整city_data, 不依赖WSLocationData.gd的外部文件
    if not WSLocationData.city_data.has(ISLAND_CITY_CODE):
        var _city_data = {
            "location_code": ISLAND_CITY_CODE,
            "name": "斯卡",
            "type": "CITY",
            "ethnicity": "Saina",
            "belong_country": "Edras",
            "owner_uid": "",
            "location_size_max": 2600,
            "mercenary_spawn_prob": 1.3,
            "population_total": 2000,
            "population_working_age": 2000,
            "consumption_goods": 1800,
            "excess_goods": 1200,
            "happiness_level": 550,
            "tax_ratio": 0.2,
            "prosperity_level": 400,
            "development_level": 500,
            "hygiene_level": 500,
            "specialty_grocery": {
                # 矿石 (不含红宝石)
                "commodity_0001": 100,
                "commodity_0002": 100,
                "commodity_0003": 100,
                # 所有腌制/保存食物
                "food_0007": 100,
                "food_0011": 100,
                "food_0012": 100,
                "food_0015": 100,
                "food_0017": 100,
                "food_0019": 100,
                "food_0022": 100,
                "food_0025": 100,
                "food_0026": 100,
                "food_0027": 100,
                "food_0029": 100,
            },
            "goods_refresh_time": -100.0,
            "recruit_refresh_time": -100.0,
            "recruit": [],
            "goods_grocery": [],
            "goods_smithy": [],
            "goods_armour": [],
            "goods_horse": [],
            "money_grocery": 0,
            "money_smithy": 0,
            "money_armour": 0,
            "money_horse": 0,
            # MOD: 专属拍卖行字段
            "goods_auction": [],
            "money_auction": 999999,
            "mod_auction_refresh_time": -100.0,
            "mod_auction_next_interval": 15,
            # MOD: 三级拍卖场拍卖品列表 (每日刷新, 高/中/低级)
            "mod_auction_high_goods": [],
            "mod_auction_mid_goods": [],
            "mod_auction_low_goods": [],
            "mod_auction_refresh_day": -100.0,
            "button_type_list": [
                "Piazza",
                "Smithy",
                "Armour",
                "Horse",
                "Grocery",
                "Hotel",
                "Tavern",
            ],
        }
        WSLocationData.city_data[ISLAND_CITY_CODE] = _city_data
        print("[MapMod] 斯卡城数据已构建: ", _city_data.name)

    # 手动补全斯卡城数据 (原版在 init_data() 中处理, 斯卡城跳过了该流程)
    # 确保刷新机制所需的所有字段齐全, 让进城刷新正常工作
    var _ska_city_data = WSLocationData.city_data.get(ISLAND_CITY_CODE)
    if _ska_city_data:
        # 0. 强制覆盖 specialty_grocery 为最新版本 (修复旧存档中固化的过期数据)
        # 旧存档可能含有红宝石(commodity_0027)或其他已移除的商品, 必须用当前代码定义覆盖
        _ska_city_data.specialty_grocery = {
            "commodity_0001": 100,
            "commodity_0002": 100,
            "commodity_0003": 100,
            "food_0007": 100,
            "food_0011": 100,
            "food_0012": 100,
            "food_0015": 100,
            "food_0017": 100,
            "food_0019": 100,
            "food_0022": 100,
            "food_0025": 100,
            "food_0026": 100,
            "food_0027": 100,
            "food_0029": 100,
        }
        # 1. 无条件重新生成 specialty_grocery_positive (与原版 _handle_specialty_grocery_positive 一致)
        var _positive_dic = {}
        for _code in _ska_city_data.specialty_grocery.keys():
            var _val = _ska_city_data.specialty_grocery.get(_code)
            if _val > 0:
                _positive_dic[_code] = _val
        _ska_city_data.specialty_grocery_positive = _positive_dic
        # 2. 补全铁匠铺/防具/马市的特产字段 (原版由 _handle_equipment_specialty_data 全局生成, 含斯卡城)
        if not _ska_city_data.has("specialty_smithy") or _ska_city_data.specialty_smithy.is_empty():
            _ska_city_data.specialty_smithy = {}
        if not _ska_city_data.has("specialty_armour") or _ska_city_data.specialty_armour.is_empty():
            _ska_city_data.specialty_armour = {}
        if not _ska_city_data.has("specialty_horse") or _ska_city_data.specialty_horse.is_empty():
            _ska_city_data.specialty_horse = {}
        # 3. 初始化刷新机制所需字段
        if not _ska_city_data.has("refresh_goods_current_excess_goods"):
            _ska_city_data.refresh_goods_current_excess_goods = _ska_city_data.excess_goods
        # 4. MOD: 补全拍卖行字段(旧存档可能缺失)
        if not _ska_city_data.has("goods_auction"):
            _ska_city_data.goods_auction = []
        if not _ska_city_data.has("money_auction"):
            _ska_city_data.money_auction = 999999
        if not _ska_city_data.has("mod_auction_refresh_time"):
            _ska_city_data.mod_auction_refresh_time = -100.0
        if not _ska_city_data.has("mod_auction_next_interval"):
            _ska_city_data.mod_auction_next_interval = 15
        # 4.1 MOD: 补全三级拍卖场拍卖品列表字段(旧存档可能缺失)
        if not _ska_city_data.has("mod_auction_high_goods"):
            _ska_city_data.mod_auction_high_goods = []
        if not _ska_city_data.has("mod_auction_mid_goods"):
            _ska_city_data.mod_auction_mid_goods = []
        if not _ska_city_data.has("mod_auction_low_goods"):
            _ska_city_data.mod_auction_low_goods = []
        if not _ska_city_data.has("mod_auction_refresh_day"):
            _ska_city_data.mod_auction_refresh_day = -100.0
        # 5. 清理旧存档button_type_list中的"Auction"(const Dictionary只读, 该类型会导致LocationCard崩溃)
        #    并确保包含"Tavern"(作为拍卖行按钮)
        var _btn_list = _ska_city_data.get("button_type_list", [])
        if _btn_list.has("Auction"):
            _btn_list.erase("Auction")
            print("[MapMod] 已从button_type_list中移除无效的Auction类型")
        if not _btn_list.has("Tavern"):
            _btn_list.append("Tavern")
            print("[MapMod] 已向button_type_list中添加Tavern(拍卖行按钮)")
        _ska_city_data.button_type_list = _btn_list
        print("[MapMod] 斯卡城数据补全: specialty_grocery_positive=", _positive_dic.size(), " 项")

    # 加载MWCity0002场景作为模板
    var city_scene_path = "res://tscn/game/mwBuild/city/MWCity0002.tscn"
    if not ResourceLoader.exists(city_scene_path):
        print("[MapMod] 城市场景不存在: ", city_scene_path)
        return

    var city_scene = load(city_scene_path)
    var city_node = city_scene.instantiate()
    city_node.name = ISLAND_CITY_CODE
    city_node.position = ISLAND_CITY_POS
    # MOD: 关闭经济系统, 不生成斯卡商队 (商队跨海问题未解决)
    city_node.open_economic_system = false
    city_node.trade_city_code_list.clear()

    # add_child触发_ready(), 此时city_data已就绪
    city_root.add_child(city_node)

    # 初始化城市数据 + 连接信号
    var city_data = WSLocationData.city_data.get(ISLAND_CITY_CODE)
    if city_data:
        city_node.init(city_data)
        # MOD: init之后再次确保经济系统关闭 (init可能重置经济系统设置)
        city_node.open_economic_system = false
        city_node.trade_city_code_list.clear()
        print("[MapMod] 斯卡城经济系统: open=", city_node.open_economic_system, " (已关闭, 不生成商队)")
        city_node.connect("choose", _choose_location)
        self.connect("location_light", city_node.light)
        self.connect("location_turn_off_light", city_node.turn_off_light)
        city_node.connect("mobile_drag_sign", common_camera_node.mobile_drag_event)
        city_node.connect("update_camera_zoom_sign", common_camera_node.update_zoom)
        # 强制更新城市名显示 (CITY_SYSTEM_DATA是const, 无法运行时修改)
        var _tag_node = city_node.get_node_or_null("Shape/InfoRoot/HBoxRoot/LocationInfoTag")
        if _tag_node and _tag_node.has_method("update_name"):
            _tag_node.update_name("斯卡")
        # 创建城市形状空气墙 (从CheckedBox获取碰撞形状, 缩小8%)
        _create_city_air_wall(city_node)
        # 斯卡城势力范围(Section): 启用原生Section显示(默认大小, 不放大)
        # 不再创建覆盖全岛的橙色多边形(会导致整个岛泛黄光)
        city_node.need_show_section = true
        print("[MapMod] 斯卡城势力范围(Section)已启用: 默认大小")
        print("[MapMod] 斯卡城放置完成 at ", ISLAND_CITY_POS, " 名称: 斯卡")
    else:
        print("[MapMod] 错误: MWCity0009数据初始化失败")

func _create_island_territory_polygon() -> void:
    # 用岛屿海岸线数据绘制势力范围多边形, 精确匹配岛屿形状
    var map_root = get_node_or_null("MapRoot")
    if not map_root:
        return

    var coast_data = "3483,4250;3670,4312;3886,4441;4310,4341;4450,4344;4625,4397;4775,4529;4829,4656;4816,4752;4692,4929;4711,4985;4762,4985;4980,4799;5026,4799;5078,4857;5143,5010;5174,5244;5174,5531;5100,5838;5100,6077;5154,6227;5174,6698;5217,6744;5260,6942;5260,7112;5228,7149;5237,7303;5271,7367;5311,7614;5345,7689;5286,7737;4711,7737;4565,7630;4369,7717;4315,7706;4235,7643;4035,7674;3928,7654;3628,7674;3495,7612;3364,7641;3247,7578;3188,7476;3049,7445;2959,7484;3008,7552;2956,7598;2889,7505;2895,7419;2838,7337;2743,7380;2727,7318;2698,7301;2653,7344;2696,7245;2698,6751;2772,6539;2770,6163;2718,6059;2691,5773;2693,5347;2738,5200;2741,5099;2785,5039;2860,5052;3040,5199;3122,5334;3158,5323;3243,5105;3424,4350;3483,4251"
    var coords = coast_data.split(";")
    var points = PackedVector2Array()
    for coord in coords:
        var xy = coord.split(",")
        points.append(Vector2(int(xy[0]), int(xy[1])))

    var poly_node = Polygon2D.new()
    poly_node.name = "IslandTerritoryPolygon"
    # Edras(橙色) 势力颜色
    poly_node.color = Color(1.0, 0.6, 0.2, 0.25)
    poly_node.polygon = points
    poly_node.z_index = 1
    map_root.add_child(poly_node)
    print("[MapMod] 岛屿势力范围多边形已创建")

func _create_city_air_wall(_city_node: Node2D) -> void:
    # 城市空气墙: 用建筑物贴图(Base Sprite2D)的实际大小
    # CheckedBox太小(内部检测区), Section太大(领地圆圈), 入口标记点在城门外(太远)
    # Base是城市建筑物的实际贴图, 大小最接近视觉边界
    var map_root = get_node_or_null("MapRoot")
    if not map_root:
        return

    var air_wall = StaticBody2D.new()
    air_wall.name = "CityAirWall_MWCity0009"
    air_wall.position = ISLAND_CITY_POS
    air_wall.collision_layer = 1024
    air_wall.collision_mask = 0
    map_root.add_child(air_wall)

    var _wall_radius = 110.0  # 后备默认值

    # 方法1: 建筑物贴图大小 (Shape/Base Sprite2D) — 最接近城市视觉边界
    var base_sprite = _city_node.get_node_or_null("Shape/Base")
    if base_sprite and base_sprite is Sprite2D and base_sprite.texture:
        var _tex_size = base_sprite.texture.get_size()
        _wall_radius = min(_tex_size.x, _tex_size.y) / 2.0 * base_sprite.scale.x
        print("[MapMod] 城市空气墙: Base贴图 tex=", _tex_size, " scale=", base_sprite.scale, " r=", _wall_radius)

    # 方法2: 如果Base不存在或太小, 用CheckedBox × 1.5
    if _wall_radius < 80.0:
        var checked_box = _city_node.get_node_or_null("Shape/CheckedBox")
        if checked_box:
            for child in checked_box.get_children():
                if child is CollisionShape2D and child.shape and child.shape is CircleShape2D:
                    _wall_radius = child.shape.radius * 1.5
                    print("[MapMod] 城市空气墙: CheckedBox fallback r=", child.shape.radius, " x1.5=", _wall_radius)
                    break

    # 创建圆形空气墙
    var col = CollisionShape2D.new()
    var circle = CircleShape2D.new()
    circle.radius = _wall_radius
    col.shape = circle
    air_wall.add_child(col)

    print("[MapMod] 城市空气墙创建完成: r=", _wall_radius)

func _load_map_tex(tex_path: String) -> Texture2D:
    var full_path = "res://resource/mw/" + tex_path
    if ResourceLoader.exists(full_path):
        return load(full_path)
    print("[MapMod] 纹理不存在: ", full_path)
    return null

# ===================== 岛屿树木放置 (700棵, 石山中间盆地, 避开山体/海岸/建筑) =====================

func _place_island_trees() -> void:
    var map_root = get_node_or_null("MapRoot")
    if not map_root:
        return

    var tree_root = Node2D.new()
    tree_root.name = "NewIslandTreeRoot"
    var obj_root = get_node_or_null("ObjectRoot/MapObjectRoot")
    if obj_root:
        obj_root.add_child(tree_root)
    else:
        map_root.add_child(tree_root)

    # 所有建筑物位置和避让半径
    var _buildings = [
        {"pos": ISLAND_CITY_POS, "radius": 350.0},    # 斯卡城
        {"pos": PORT_POS, "radius": 120.0},            # 主大陆港口
        {"pos": ISLAND_PORT_POS, "radius": 120.0},     # 岛屿港口
        {"pos": LUMBER_MILL_POS, "radius": 120.0},     # 砍木场
        {"pos": MINE_POS, "radius": 120.0},            # 采矿场
    ]

    # 山体矩形 (与 _setup_island_boundary_walls 一致), 树木不可长在石头上
    var _mountain_rects = [
        [3429,4250,336,112],[3429,4362,448,112],[3989,4362,224,112],[4102,4362,560,112],
        [3429,4474,784,112],[4102,4474,784,112],[3429,4586,784,112],[4102,4586,784,112],
        [3429,4698,784,112],[4102,4698,672,112],[4886,4810,336,112],[3317,4922,896,112],
        [4102,4922,672,112],[4774,4922,448,112],[2756,5034,336,112],[3317,5034,896,112],
        [4102,5034,1120,112],[2756,5146,448,112],[3205,5146,1008,112],[4102,5146,1120,112],
        [2756,5258,448,112],[3093,5258,1120,112],[4102,5258,1120,112],[2756,5371,448,112],
        [3093,5371,1120,112],[4102,5371,1120,112],[2756,5483,448,112],[3093,5483,1120,112],
        [4102,5483,1120,112],[2756,5595,448,112],[3093,5595,336,112],[3877,5595,336,112],
        [4102,5595,1120,112],[2756,5707,448,112],[3093,5707,448,112],[4550,5707,672,112],
        [2756,5819,448,112],[3093,5819,336,112],[4774,5819,336,112],[2756,5931,448,112],
        [3093,5931,336,112],[4774,5931,336,112],[2756,6043,448,112],[3093,6043,336,112],
        [4774,6043,224,112],[2868,6155,336,112],[3093,6155,224,112],[4662,6155,448,112],
        [2868,6267,336,112],[4662,6267,560,112],[2868,6380,336,112],[4662,6380,560,112],
        [2868,6492,336,112],[4662,6492,672,112],[2868,6604,336,112],[4662,6604,672,112],
        [2980,6716,224,112],[4662,6716,672,112],[2980,6828,224,112],[3093,6828,224,112],
        [4662,6828,672,112],[2980,6940,224,112],[3093,6940,224,112],[4662,6940,672,112],
        [2980,7052,224,112],[3093,7052,336,112],[4774,7052,448,112],[2980,7164,224,112],
        [3093,7164,336,112],[2868,7276,336,112],[3093,7276,336,112],[2980,7389,224,112],
        [3093,7389,336,112],
    ]
    # 海岸线多边形 (树不可长在海岸/海上)
    var _coast_poly = PackedVector2Array([
        Vector2(3483,4250),Vector2(3670,4312),Vector2(3886,4441),Vector2(4310,4341),
        Vector2(4450,4344),Vector2(4625,4397),Vector2(4775,4529),Vector2(4829,4656),
        Vector2(4816,4752),Vector2(4692,4929),Vector2(4711,4985),Vector2(4762,4985),
        Vector2(4980,4799),Vector2(5026,4799),Vector2(5078,4857),Vector2(5143,5010),
        Vector2(5174,5244),Vector2(5174,5531),Vector2(5100,5838),Vector2(5100,6077),
        Vector2(5154,6227),Vector2(5174,6698),Vector2(5217,6744),Vector2(5260,6942),
        Vector2(5260,7112),Vector2(5228,7149),Vector2(5237,7303),Vector2(5271,7367),
        Vector2(5311,7614),Vector2(5345,7689),Vector2(5286,7737),Vector2(4711,7737),
        Vector2(4565,7630),Vector2(4369,7717),Vector2(4315,7706),Vector2(4235,7643),
        Vector2(4035,7674),Vector2(3928,7654),Vector2(3628,7674),Vector2(3495,7612),
        Vector2(3364,7641),Vector2(3247,7578),Vector2(3188,7476),Vector2(3049,7445),
        Vector2(2959,7484),Vector2(3008,7552),Vector2(2956,7598),Vector2(2889,7505),
        Vector2(2895,7419),Vector2(2838,7337),Vector2(2743,7380),Vector2(2727,7318),
        Vector2(2698,7301),Vector2(2653,7344),Vector2(2696,7245),Vector2(2698,6751),
        Vector2(2772,6539),Vector2(2770,6163),Vector2(2718,6059),Vector2(2691,5773),
        Vector2(2693,5347),Vector2(2738,5200),Vector2(2741,5099),Vector2(2785,5039),
        Vector2(2860,5052),Vector2(3040,5199),Vector2(3122,5334),Vector2(3158,5323),
        Vector2(3243,5105),Vector2(3424,4350),Vector2(3483,4251),
    ])
    var _placed_count = 0
    var _island_data_script = load("res://gd/game/map/ModIslandData.gd")
    if not _island_data_script:
        push_error("[MapMod] ModIslandData.gd not found — trees skipped")
        return
    var _trees: Array = _island_data_script.TREES
    for tree_data in _trees:
        var _tree_pos: Vector2 = tree_data["pos"]
        var _skip = false
        for _bld in _buildings:
            if _tree_pos.distance_to(_bld["pos"]) < _bld["radius"]:
                _skip = true
                break
        if _skip:
            continue
        # 树不可长在石头(山体)上: 检查是否落在任一山体矩形内(带50px安全余量)
        var _on_mtn = false
        for r in _mountain_rects:
            if _tree_pos.x >= r[0] - 50.0 and _tree_pos.x <= r[0] + r[2] + 50.0 and _tree_pos.y >= r[1] - 50.0 and _tree_pos.y <= r[1] + r[3] + 50.0:
                _on_mtn = true
                break
        if _on_mtn:
            continue
        # 树不可长在海岸/海上(必须在岛屿陆地内)
        if not Geometry2D.is_point_in_polygon(_tree_pos, _coast_poly):
            continue

        var tex = _load_map_tex("tree/" + tree_data["tex"] + ".png")
        if not tex:
            continue

        var sprite = Sprite2D.new()
        sprite.name = "NewIslandTree_" + tree_data["tex"]
        sprite.position = _tree_pos
        sprite.scale = Vector2(tree_data["scale"], tree_data["scale"])
        sprite.z_index = 5
        sprite.texture = tex
        tree_root.add_child(sprite)
        _placed_count += 1

    print("[MapMod] 岛屿树木放置完成: ", _placed_count, "/", _trees.size(), " 棵 (石山中间盆地, 避开山体/海岸/建筑)")

    # MOD: 为整个小岛陆地创建森林减速带 (效果同主大陆FOREST地形, speed_mult=0.7即减速30%)
    # 用 Area2D + 多个 CollisionShape2D(矩形) 检测队伍进入, 调用 terrain_enter/exit
    # 覆盖整个小岛陆地, 排除建筑周围(城市170px/港口伐木场矿山30px)
    _setup_island_forest_slow_zone(tree_root)


# ===================== 小岛森林减速带 (效果同主大陆FOREST地形) =====================
# 用和山体空气墙相同的方法: 单个 Area2D + 多个 CollisionShape2D(矩形)
# 覆盖整个小岛陆地, 排除建筑周围(城市170px/港口伐木场矿山30px)
# 队伍进入任一矩形 -> 减速30%(FOREST speed_mult=0.7), 离开所有矩形 -> 恢复
func _setup_island_forest_slow_zone(_parent_node: Node) -> void:
    # 174个减速矩形数据 (格式: x,y,w,h, 分号分隔)
    # 覆盖整个小岛陆地(海岸多边形内), 排除建筑周围:
    #   - 斯卡城 半径170px内不减速 (7格)
    #   - 岛屿港口/伐木场/采矿场 半径30px内不减速 (4格)
    var _island_data_script = load("res://gd/game/map/ModIslandData.gd")
    if not _island_data_script:
        push_error("[MapMod] ModIslandData.gd not found — forest slow zone skipped")
        return
    var _forest_rects_data: String = _island_data_script.FOREST_RECTS_DATA
    var _rects = _forest_rects_data.split(";")

    # 创建单个 Area2D (避免 CheckArea 检测到多个 body)
    var _area = Area2D.new()
    _area.name = "IslandForestSlowZone"
    _area.collision_layer = 0
    _area.collision_mask = 0x7FFFFFFF  # 全检测, 确保能检测到玩家/NPC队伍
    _area.monitoring = true
    _parent_node.add_child(_area)

    # 为每个矩形创建 CollisionShape2D (和山体空气墙完全相同的方法)
    var _count = 0
    for _rect_str in _rects:
        if _rect_str.strip_edges() == "":
            continue
        var _parts = _rect_str.split(",")
        if _parts.size() < 4:
            continue
        var _x = int(_parts[0])
        var _y = int(_parts[1])
        var _w = int(_parts[2])
        var _h = int(_parts[3])
        var _col_shape = CollisionShape2D.new()
        var _rect_shape = RectangleShape2D.new()
        _rect_shape.size = Vector2(_w, _h)
        _col_shape.shape = _rect_shape
        # 位置 = 矩形中心 (和山体空气墙L2535一致)
        _col_shape.position = Vector2(_x + _w / 2.0, _y + _h / 2.0)
        _area.add_child(_col_shape)
        _count += 1

    # 连接信号: 队伍进入 -> 减速(FOREST), 队伍离开 -> 恢复(DEFAULT)
    _area.body_entered.connect(_on_island_forest_body_entered)
    _area.body_exited.connect(_on_island_forest_body_exited)
    print("[MapMod] 小岛森林减速带已创建: ", _count, " 个矩形, 覆盖整个小岛陆地 (排除建筑周围, speed_mult=0.7 减速30%)")


# 队伍进入森林减速区 -> 应用 FOREST 地形减速 (与原版 terrain_enter 一致)
func _on_island_forest_body_entered(_body: Node2D) -> void:
    var _team: MWTeam = _body as MWTeam
    if _team == null:
        return
    # 调用原版 terrain_enter, 应用 FOREST 减速 (speed_mult=0.7)
    _team.terrain_enter(MWorldConstants.TERRAIN_TYPE_ENUM.FOREST)
    # MOD: 玩家进入岛屿区域 -> 更新标志 (实时纠错)
    if _body == player_team_node:
        _mod_player_on_island = true


# 队伍离开森林减速区 -> 恢复默认地形速度 (与原版 terrain_exit 一致)
func _on_island_forest_body_exited(_body: Node2D) -> void:
    var _team: MWTeam = _body as MWTeam
    if _team == null:
        return
    # 战斗中不处理退出 (与原版 MTerrainArea._on_area_2d_body_exited 一致)
    if GlobalNode.get_is_in_battle():
        return
    # 调用原版 terrain_exit, 恢复 DEFAULT_TERRAIN_TYPE 速度
    _team.terrain_exit(MWorldConstants.TERRAIN_TYPE_ENUM.FOREST)
    # MOD: 玩家离开岛屿区域 -> 仅当坐标也确认不在岛上时才更新标志
    # (森林矩形排除了港口/城市建筑周围, 玩家走到那会触发exit但仍在岛上)
    if _body == player_team_node:
        if player_team_node.global_position.y <= 4000.0:
            _mod_player_on_island = false


# ===================== 港口建筑放置 =====================

var _port_node: Node2D = null
var _port_select_effect: Sprite2D = null
var _port_area: Area2D = null
var _port_click_start_pos: Vector2 = Vector2.ZERO
var _port_click_duration: int = 0
var _port_is_clicking: bool = false
var _port_teleport_pending: bool = false
const PORT_POS = Vector2(930, 2940)
const PORT_TELEPORT_TARGET = Vector2(5210, 7270)  # 传送到岛屿港口(2秒免疫港口碰撞)

# === 岛屿港口 (双向传送) ===
var _island_port_node: Node2D = null
var _island_port_select_effect: Sprite2D = null
var _island_port_area: Area2D = null
var _island_port_click_start_pos: Vector2 = Vector2.ZERO
var _island_port_click_duration: int = 0
var _island_port_is_clicking: bool = false
var _island_port_teleport_pending: bool = false
const ISLAND_PORT_POS = Vector2(5210, 7270)
const ISLAND_PORT_TELEPORT_TARGET = Vector2(930, 2940)

func _place_port() -> void:
    var obj_root = get_node_or_null("ObjectRoot/MapObjectRoot")
    if not obj_root:
        return

    var port_tex = _load_map_tex("mw_port.png")
    if not port_tex:
        print("[MapMod] 港口纹理加载失败")
        return

    # 黄色选中光圈纹理 (两个港口共用)
    var circle_size = 160
    var img = Image.create(circle_size, circle_size, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var circle_center = circle_size / 2.0
    var circle_radius = circle_size / 2.0 - 4
    for angle in range(0, 360, 5):
        var rad = deg_to_rad(angle)
        for r in range(int(circle_radius - 3), int(circle_radius + 1)):
            var px = int(circle_center + cos(rad) * r)
            var py = int(circle_center + sin(rad) * r)
            if px >= 0 and px < circle_size and py >= 0 and py < circle_size:
                img.set_pixel(px, py, Color(1, 0.9, 0, 0.9))
    var circle_tex = ImageTexture.create_from_image(img)

    # === 主大陆港口 ===
    _port_node = Node2D.new()
    _port_node.name = "PortBuilding"
    _port_node.position = PORT_POS
    _port_node.z_index = 10
    obj_root.add_child(_port_node)

    var port_sprite = Sprite2D.new()
    port_sprite.name = "Base"
    port_sprite.scale = Vector2(1.3, 1.3)
    port_sprite.flip_h = true
    port_sprite.texture = port_tex
    _port_node.add_child(port_sprite)

    _port_select_effect = Sprite2D.new()
    _port_select_effect.name = "SelectEffect"
    _port_select_effect.scale = Vector2(1.3, 1.3)
    _port_select_effect.z_index = 11
    _port_select_effect.visible = false
    _port_select_effect.texture = circle_tex
    _port_node.add_child(_port_select_effect)

    _port_area = Area2D.new()
    _port_area.name = "PortClickArea"
    _port_area.position = PORT_POS
    _port_area.z_index = 10
    _port_area.collision_layer = 2048
    _port_area.collision_mask = 0
    _port_area.input_pickable = true
    obj_root.add_child(_port_area)

    var col_shape = CircleShape2D.new()
    col_shape.radius = 78.0
    var col_node = CollisionShape2D.new()
    col_node.shape = col_shape
    _port_area.add_child(col_node)

    _port_area.input_event.connect(_on_port_input_event)

    # 主大陆港口物理碰撞体 (实体, 放在MapRoot下)
    var map_root_p = get_node_or_null("MapRoot")
    if map_root_p:
        var port_body = StaticBody2D.new()
        port_body.name = "PortPhysicsBody"
        port_body.position = PORT_POS
        port_body.collision_layer = 4096
        port_body.collision_mask = 0
        map_root_p.add_child(port_body)
        var port_body_col = CollisionShape2D.new()
        var port_body_shape = CircleShape2D.new()
        port_body_shape.radius = 50.0
        port_body_col.shape = port_body_shape
        port_body.add_child(port_body_col)

    print("[MapMod] 主大陆港口放置完成 at ", PORT_POS)

    # === 岛屿港口 ===
    _island_port_node = Node2D.new()
    _island_port_node.name = "IslandPortBuilding"
    _island_port_node.position = ISLAND_PORT_POS
    _island_port_node.z_index = 10
    obj_root.add_child(_island_port_node)

    var island_port_sprite = Sprite2D.new()
    island_port_sprite.name = "Base"
    island_port_sprite.scale = Vector2(1.3, 1.3)
    island_port_sprite.texture = port_tex
    _island_port_node.add_child(island_port_sprite)

    _island_port_select_effect = Sprite2D.new()
    _island_port_select_effect.name = "SelectEffect"
    _island_port_select_effect.scale = Vector2(1.3, 1.3)
    _island_port_select_effect.z_index = 11
    _island_port_select_effect.visible = false
    _island_port_select_effect.texture = circle_tex
    _island_port_node.add_child(_island_port_select_effect)

    _island_port_area = Area2D.new()
    _island_port_area.name = "IslandPortClickArea"
    _island_port_area.position = ISLAND_PORT_POS
    _island_port_area.z_index = 10
    _island_port_area.collision_layer = 2048
    _island_port_area.collision_mask = 0
    _island_port_area.input_pickable = true
    obj_root.add_child(_island_port_area)

    var island_col_shape = CircleShape2D.new()
    island_col_shape.radius = 78.0
    var island_col_node = CollisionShape2D.new()
    island_col_node.shape = island_col_shape
    _island_port_area.add_child(island_col_node)

    _island_port_area.input_event.connect(_on_island_port_input_event)

    # 岛屿港口物理碰撞体 (实体, 放在MapRoot下)
    var map_root_ip = get_node_or_null("MapRoot")
    if map_root_ip:
        var island_port_body = StaticBody2D.new()
        island_port_body.name = "IslandPortPhysicsBody"
        island_port_body.position = ISLAND_PORT_POS
        island_port_body.collision_layer = 4096
        island_port_body.collision_mask = 0
        map_root_ip.add_child(island_port_body)
        var island_port_body_col = CollisionShape2D.new()
        var island_port_body_shape = CircleShape2D.new()
        island_port_body_shape.radius = 50.0
        island_port_body_col.shape = island_port_body_shape
        island_port_body.add_child(island_port_body_col)

    print("[MapMod] 岛屿港口放置完成 at ", ISLAND_PORT_POS)

func _on_port_input_event(_viewport, event, _shape_idx):
    if event is InputEventScreenTouch:
        if event.pressed:
            _port_is_clicking = true
            _port_click_start_pos = event.position
            _port_click_duration = 0
        else:
            if _port_is_clicking:
                var dist = (event.position - _port_click_start_pos).length_squared()
                if dist < MobileConfig.CLICK_DISTANCE_MAX_SQUARE and _port_click_duration < MobileConfig.CLICK_TOUCH_DURATION_COUNTER:
                    _on_port_clicked()
            _port_is_clicking = false
    elif event is InputEventMouseButton:
        if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _on_port_clicked()

func _on_island_port_input_event(_viewport, event, _shape_idx):
    if event is InputEventScreenTouch:
        if event.pressed:
            _island_port_is_clicking = true
            _island_port_click_start_pos = event.position
            _island_port_click_duration = 0
        else:
            if _island_port_is_clicking:
                var dist = (event.position - _island_port_click_start_pos).length_squared()
                if dist < MobileConfig.CLICK_DISTANCE_MAX_SQUARE and _island_port_click_duration < MobileConfig.CLICK_TOUCH_DURATION_COUNTER:
                    _on_island_port_clicked()
            _island_port_is_clicking = false
    elif event is InputEventMouseButton:
        if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _on_island_port_clicked()

func _on_port_clicked():
    # MOD: 台风期间封锁港口, 不可传送
    if _mod_typhoon_active:
        _mod_msg("台风肆虐,港口已封锁!", 3.0, false)
        return
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)
    _cancel_choose_location()
    _cancel_choose_team()
    if _port_select_effect:
        _port_select_effect.visible = true
    _click_effect(PORT_POS)
    _port_teleport_pending = true
    _player_move(PORT_POS)
    print("[MapMod] 主大陆港口选中")

func _on_island_port_clicked():
    # MOD: 台风期间封锁港口, 不可传送
    if _mod_typhoon_active:
        _mod_msg("台风肆虐,港口已封锁!", 3.0, false)
        return
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)
    _cancel_choose_location()
    _cancel_choose_team()
    if _island_port_select_effect:
        _island_port_select_effect.visible = true
    _click_effect(ISLAND_PORT_POS)
    _island_port_teleport_pending = true
    _player_move(ISLAND_PORT_POS)
    print("[MapMod] 岛屿港口选中")

var _port_immunity_timer: Timer = null

func _start_port_collision_immunity():
    # 2秒内免疫港口碰撞(layer 4096), 保留山体碰撞(layer 1024)
    # collision_mask: 1025 = 山体(1024) + 默认(1), 不含港口(4096)
    player_team_node.collision_mask = 1025
    if _port_immunity_timer and is_instance_valid(_port_immunity_timer):
        _port_immunity_timer.stop()
    else:
        _port_immunity_timer = Timer.new()
        _port_immunity_timer.one_shot = true
        _port_immunity_timer.timeout.connect(_end_port_collision_immunity)
        add_child(_port_immunity_timer)
    _port_immunity_timer.wait_time = 6.0
    _port_immunity_timer.start()
    print("[MapMod] 港口碰撞免疫6秒开始")

func _end_port_collision_immunity():
    # 恢复港口碰撞: 1025 + 4096 = 5121
    if is_instance_valid(player_team_node):
        player_team_node.collision_mask = 5121
        print("[MapMod] 港口碰撞免疫结束, 恢复碰撞")

func _hide_port_select():
    if _port_select_effect and is_instance_valid(_port_select_effect):
        _port_select_effect.visible = false
    if _island_port_select_effect and is_instance_valid(_island_port_select_effect):
        _island_port_select_effect.visible = false

func _check_port_teleport():
    # 主大陆港口传送
    if _port_teleport_pending and is_instance_valid(player_team_node):
        var dist = player_team_node.global_position.distance_to(PORT_POS)
        if dist < 100:
            _port_teleport_pending = false
            _hide_port_select()
            var nav_agent = player_team_node.get_node_or_null("NavigationAgent2D")
            # 传送到岛屿, 切换到岛屿导航地图
            player_team_node.collision_mask = 1025
            player_team_node.global_position = PORT_TELEPORT_TARGET
            player_team_node.change_status_to_idle()
            if nav_agent:
                nav_agent.target_position = player_team_node.global_position
            _start_port_collision_immunity()
            _mod_player_on_island = true
            print("[MapMod] 主大陆→岛屿传送完成！位置: ", player_team_node.global_position)

    # 岛屿港口传送
    if _island_port_teleport_pending and is_instance_valid(player_team_node):
        var dist2 = player_team_node.global_position.distance_to(ISLAND_PORT_POS)
        if dist2 < 100:
            _island_port_teleport_pending = false
            _hide_port_select()
            var nav_agent2 = player_team_node.get_node_or_null("NavigationAgent2D")
            # 传送到主大陆, 切换回主大陆导航地图
            player_team_node.collision_mask = 1025
            player_team_node.global_position = ISLAND_PORT_TELEPORT_TARGET
            player_team_node.change_status_to_idle()
            if nav_agent2:
                nav_agent2.target_position = player_team_node.global_position
            _start_port_collision_immunity()
            _mod_player_on_island = false
            print("[MapMod] 岛屿→主大陆传送完成！位置: ", player_team_node.global_position)


# ===================== 砍木场 (LumberMill) =====================
const LUMBER_MILL_POS = Vector2(3980, 6920)
var _lumber_mill_node: Node2D = null
var _lumber_mill_select_effect: Sprite2D = null
var _lumber_mill_area: Area2D = null
var _lumber_mill_click_start_pos: Vector2 = Vector2.ZERO
var _lumber_mill_click_duration: int = 0
var _lumber_mill_is_clicking: bool = false
var _lumber_mill_pending: bool = false

func _place_lumber_mill() -> void:
    var obj_root = get_node_or_null("ObjectRoot/MapObjectRoot")
    if not obj_root:
        print("[MapMod] MapObjectRoot不存在, 无法放置砍木场")
        return

    var existing = obj_root.get_node_or_null("LumberMillBuilding")
    if existing:
        existing.free()

    var tex = _load_map_tex("localtion/specialLocation/special_location_0005.png")
    if not tex:
        print("[MapMod] 砍木场贴图加载失败")
        return

    # 黄色选中光圈纹理 (与港口共用逻辑)
    var circle_size = 160
    var img = Image.create(circle_size, circle_size, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var circle_center = circle_size / 2.0
    var circle_radius = circle_size / 2.0 - 4
    for angle in range(0, 360, 5):
        var rad = deg_to_rad(angle)
        for r in range(int(circle_radius - 3), int(circle_radius + 1)):
            var px = int(circle_center + cos(rad) * r)
            var py = int(circle_center + sin(rad) * r)
            if px >= 0 and px < circle_size and py >= 0 and py < circle_size:
                img.set_pixel(px, py, Color(1, 0.9, 0, 0.9))
    var circle_tex = ImageTexture.create_from_image(img)

    # 建筑节点
    _lumber_mill_node = Node2D.new()
    _lumber_mill_node.name = "LumberMillBuilding"
    _lumber_mill_node.position = LUMBER_MILL_POS
    _lumber_mill_node.z_index = 10
    obj_root.add_child(_lumber_mill_node)

    # 贴图 (缩小70%: 2.0 * 0.3 = 0.6)
    var mill_sprite = Sprite2D.new()
    mill_sprite.name = "Base"
    mill_sprite.texture = tex
    mill_sprite.scale = Vector2(0.6, 0.6)
    _lumber_mill_node.add_child(mill_sprite)

    # 黄色选中光圈
    _lumber_mill_select_effect = Sprite2D.new()
    _lumber_mill_select_effect.name = "SelectEffect"
    _lumber_mill_select_effect.scale = Vector2(0.8, 0.8)
    _lumber_mill_select_effect.z_index = 11
    _lumber_mill_select_effect.visible = false
    _lumber_mill_select_effect.texture = circle_tex
    _lumber_mill_node.add_child(_lumber_mill_select_effect)

    # 可交互Area2D
    _lumber_mill_area = Area2D.new()
    _lumber_mill_area.name = "LumberMillClickArea"
    _lumber_mill_area.position = LUMBER_MILL_POS
    _lumber_mill_area.z_index = 10
    _lumber_mill_area.collision_layer = 2048
    _lumber_mill_area.collision_mask = 0
    _lumber_mill_area.input_pickable = true
    obj_root.add_child(_lumber_mill_area)

    var col_shape = CircleShape2D.new()
    col_shape.radius = 80.0
    var col_node = CollisionShape2D.new()
    col_node.shape = col_shape
    _lumber_mill_area.add_child(col_node)

    _lumber_mill_area.input_event.connect(_on_lumber_mill_input_event)

    # 砍木场物理碰撞体 (实体, 放在MapRoot下, 与港口一致)
    var map_root_lm = get_node_or_null("MapRoot")
    if map_root_lm:
        var mill_body = StaticBody2D.new()
        mill_body.name = "LumberMillPhysicsBody"
        mill_body.position = LUMBER_MILL_POS
        mill_body.collision_layer = 4096
        mill_body.collision_mask = 0
        map_root_lm.add_child(mill_body)
        var mill_body_col = CollisionShape2D.new()
        var mill_body_shape = CircleShape2D.new()
        mill_body_shape.radius = 50.0
        mill_body_col.shape = mill_body_shape
        mill_body.add_child(mill_body_col)

    print("[MapMod] 砍木场放置完成 at ", LUMBER_MILL_POS)

func _on_lumber_mill_input_event(_viewport, event, _shape_idx):
    if event is InputEventScreenTouch:
        if event.pressed:
            _lumber_mill_is_clicking = true
            _lumber_mill_click_start_pos = event.position
            _lumber_mill_click_duration = 0
        else:
            if _lumber_mill_is_clicking:
                var dist = (event.position - _lumber_mill_click_start_pos).length_squared()
                if dist < MobileConfig.CLICK_DISTANCE_MAX_SQUARE and _lumber_mill_click_duration < MobileConfig.CLICK_TOUCH_DURATION_COUNTER:
                    _on_lumber_mill_clicked()
            _lumber_mill_is_clicking = false
    elif event is InputEventMouseButton:
        if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _on_lumber_mill_clicked()

func _on_lumber_mill_clicked():
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)
    _cancel_choose_location()
    _cancel_choose_team()
    if _lumber_mill_select_effect:
        _lumber_mill_select_effect.visible = true
    _click_effect(LUMBER_MILL_POS)
    _lumber_mill_pending = true
    _player_move(LUMBER_MILL_POS)
    print("[MapMod] 砍木场选中")

func _hide_lumber_mill_select():
    if _lumber_mill_select_effect and is_instance_valid(_lumber_mill_select_effect):
        _lumber_mill_select_effect.visible = false

func _check_lumber_mill_arrival():
    if _lumber_mill_pending and is_instance_valid(player_team_node):
        var dist = player_team_node.global_position.distance_to(LUMBER_MILL_POS)
        if dist < 100:
            _lumber_mill_pending = false
            _hide_lumber_mill_select()
            _start_port_collision_immunity()
            _open_lumber_mill_interface()

func _open_lumber_mill_interface():
    # MOD v2: 直接显示伐木场面板作为底板(不再使用原版SpecialBuildInterface底板)
    # 面板直接挂到 CanvasLayer 下, 铺满整个视口
    if mod_lumber_mill_interface_node == null:
        var _script = load("res://gd/game/mwBuild/specialBuild/ModLumberMillInterface.gd")
        if _script == null:
            _mod_msg("伐木场面板加载失败(MOD文件缺失)", 3.0, false)
            print("[MapMod] WARNING: ModLumberMillInterface.gd 加载失败")
            return
        mod_lumber_mill_interface_node = Control.new()
        mod_lumber_mill_interface_node.set_script(_script)
        mod_lumber_mill_interface_node.connect("close_page_sign", _on_mod_lumber_mill_panel_close)
        mod_lumber_mill_interface_node.connect("manage_workers_sign", _on_mod_lumber_mill_panel_manage_workers)
        mod_lumber_mill_interface_node.connect("manage_food_sign", _on_mod_lumber_mill_panel_manage_food)
        # MOD v8: 取出木材改为面板滑动条按比例取出(原take_wood_sign一次性全取已废弃)
        mod_lumber_mill_interface_node.connect("take_wood_confirm_sign", _on_mod_lumber_mill_panel_take_wood_confirm)
        mod_lumber_mill_interface_node.connect("supply_tools_sign", _on_mod_lumber_mill_panel_supply_tools)
        mod_lumber_mill_interface_node.connect("talk_manager_sign", _on_mod_lumber_mill_panel_talk_manager)
        mod_lumber_mill_interface_node.connect("sprint_requested", _mod_facility_on_sprint.bind("lumber"))
        mod_lumber_mill_interface_node.connect("quick_sell_requested", _mod_facility_on_quick_sell.bind("lumber"))
        mod_lumber_mill_interface_node.connect("auto_mode_changed", _mod_facility_on_mode_changed.bind("lumber"))
        mod_lumber_mill_interface_node.connect("reserve_toggle_requested", _mod_facility_on_reserve_toggled.bind("lumber"))
        canvas_layer_node.add_child(mod_lumber_mill_interface_node)
        mod_lumber_mill_interface_node.visibility_changed.connect(_sync_management_hud)
    mod_lumber_mill_interface_node.show_interface()
    _mod_lumber_mill_refresh_panel()
    print("[MapMod] 伐木场经营面板已打开")

# 刷新伐木场面板(结构化数据: 警告置顶/关键数值/进度条/状态胶囊, 由ModLumberMillInterface分层渲染)
func _mod_lumber_mill_refresh_panel() -> void:
    if mod_lumber_mill_interface_node == null:
        return
    if not _mod_lumber_mill_is_available():
        mod_lumber_mill_interface_node.update_status({
            "idle": true,
            "idle_hint": "伐木场空闲\n可租用(2000金/天起)\n或购买(90万金币永久拥有)",
        }, "")
        return
    # ---- 工人构成(互斥计数) ----
    var _soldier_count: int = 0
    var _prisoner_count: int = 0
    var _guide_count: int = 0
    var _star_count: Dictionary = {1:0, 2:0, 3:0, 4:0, 5:0}
    for _worker in _mod_lumber_mill_workers:
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
        elif bool(_worker.get("is_guide", false)):
            _guide_count += 1
        else:
            _soldier_count += 1
            var _star: int = _mod_worker_star(_worker)
            if _star_count.has(_star):
                _star_count[_star] += 1
            else:
                _star_count[1] += 1
    # ---- 警告(置顶, 带行动提示) ----
    var _warnings: Array = []
    if _mod_lumber_mill_workers.is_empty():
        _warnings.append("还没开工。先点「管理工人」派人，再到「管理粮库」存粮。")
    if _mod_lumber_mill_tool_durability <= 0.0:
        _warnings.append("工具已损坏,工人无法产出 → 点「补给工具」")
    elif _mod_lumber_mill_tool_durability < 20.0:
        _warnings.append("工具耐久不足 → 建议点「补给工具」")
    if _mod_lumber_mill_food_depleted:
        _warnings.append("粮食耗尽,士气大降 → 点「管理粮库」")
    else:
        # MOD: 存量按点数口径判断(游戏真实消耗单位), "份"是堆叠数不能直接与点数比
        var _daily_food_chk: int = _mod_lumber_mill_calc_daily_food()
        if _daily_food_chk > 0 and _mod_get_edible_food_points(_mod_lumber_mill_food) < _daily_food_chk * 3:
            _warnings.append("存粮不足3天 → 点「管理粮库」")
    if _mod_lumber_mill_morale < 30.0:
        _warnings.append("士气低落!产出-30%,走失+50%")
    if not _mod_lumber_mill_owned:
        var _rent_chk: int = int(_mod_lumber_mill_rent_end_day - WSData.system_counter)
        if _rent_chk <= 3:
            _warnings.append("租期仅剩" + str(_rent_chk) + "天!到期工人解散 → 点「找管事」")
    # ---- 关键数值(2列) ----
    var _daily_wood: int = int(_mod_lumber_mill_calc_daily_wood())
    var _daily_food: int = _mod_lumber_mill_calc_daily_food()  # 点/天(每人30点)
    var _food_pts: int = _mod_get_edible_food_points(_mod_lumber_mill_food)  # 点数(真实存量)
    var _food_days: int = 99999
    if _daily_food > 0:
        _food_days = int(_food_pts / _daily_food)
    var _stats: Array = [
        {"k": "工人", "v": str(_mod_lumber_mill_workers.size()) + "/" + str(_mod_lumber_mill_capacity), "c": "white"},
        {"k": "构成", "v": "兵" + str(_soldier_count) + " · 俘" + str(_prisoner_count) + " · 导" + str(_guide_count), "c": "dim"},
        {"k": "木材存量", "v": str(int(_mod_lumber_mill_wood)) + "个", "c": "white"},
    ]
    if _mod_typhoon_active:
        _stats.append({"k": "基础日产", "v": "0(台风停工)", "c": "red"})
    else:
        _stats.append({"k": "基础日产", "v": str(_daily_wood) + "木/天", "c": "green"})
    # MOD v11: 粮库按点数显示(消耗单位), 不再用"份"(份是堆叠数, 与消耗不同口径)
    var _food_pts_txt: String = _mod_format_points(_food_pts) + "点"
    if _food_days >= 9999:
        _stats.append({"k": "粮库", "v": _food_pts_txt, "c": "dim"})
    elif _food_days <= 2:
        _stats.append({"k": "粮库", "v": _food_pts_txt + " · 够" + str(_food_days) + "天", "c": "red"})
    else:
        _stats.append({"k": "粮库", "v": _food_pts_txt + " · 够" + str(_food_days) + "天", "c": "white"})
    if _mod_lumber_mill_owned:
        _stats.append({"k": "产权", "v": "永久拥有", "c": "blue"})
    else:
        var _days_left: int = int(_mod_lumber_mill_rent_end_day - WSData.system_counter)
        var _rent_c: String = "red" if _days_left <= 3 else "white"
        _stats.append({"k": "租期剩余", "v": str(_days_left) + "天", "c": _rent_c})
    # ---- 进度条 ----
    var _bars: Array = [
        {"label": "林木蓄积", "value": _mod_lumber_mill_forest_stock, "max": 7000.0, "text": str(int(_mod_lumber_mill_forest_stock)) + "/7000 · 日+" + str(int(_mod_lumber_mill_get_daily_forest_regen()))},
        {"label": "工具耐久", "value": _mod_lumber_mill_tool_durability, "max": 100.0, "text": str(int(_mod_lumber_mill_tool_durability)) + "/100"},
        {"label": "士气", "value": _mod_lumber_mill_morale, "max": 100.0, "text": str(int(_mod_lumber_mill_morale)) + "/100"},
    ]
    # ---- 状态胶囊 ----
    var _chips: Array = []
    var _weather_mod: float = _mod_lumber_mill_get_weather_modifier()
    if _mod_typhoon_active:
        _chips.append({"text": "台风停工", "c": "red"})
    elif _weather_mod >= 1.1:
        _chips.append({"text": "晴天+10%", "c": "green"})
    elif _weather_mod <= 0.3:
        _chips.append({"text": "暴雨-70%", "c": "yellow"})
    elif _weather_mod <= 0.5:
        _chips.append({"text": "雨天-50%", "c": "yellow"})
    else:
        _chips.append({"text": "天气正常", "c": "dim"})
    var _intim: Dictionary = _mod_lumber_mill_get_intimidation_info()
    if int(_intim.get("prisoners", 0)) <= 0:
        _chips.append({"text": "无俘虏", "c": "dim"})
    elif int(_intim.get("level", 0)) >= 2:
        _chips.append({"text": "威慑满·俘虏不敢逃", "c": "green"})
    elif int(_intim.get("level", 0)) == 1:
        _chips.append({"text": "威慑强·逃跑-75%", "c": "green"})
    else:
        _chips.append({"text": "威慑不足·俘虏易逃", "c": "yellow"})
    # MOD v11: 引路胶囊 — 需求向导数与总人数成正比(ceil(总人数/20)), 显示覆盖率与当前走失率
    # 修复: 人数≤40时走失判定不触发, 此前仍显示走失率会误导玩家以为向导有效果
    var _worker_total_v9: int = _mod_lumber_mill_workers.size()
    var _guide_req_v9: int = ceili(float(_worker_total_v9) / float(MOD_LUMBER_MILL_GUIDE_COVER_PER))
    var _guide_cov_v9: float = clampf(float(_guide_count) / float(maxi(_guide_req_v9, 1)), 0.0, 1.0)
    if _worker_total_v9 <= 40:
        # 走失判定仅>40人触发, 向导此时无实际作用, 明确告知生效门槛
        if _guide_count > 0:
            _chips.append({"text": "引路" + str(_guide_count) + "/" + str(_guide_req_v9) + " · 41人起生效", "c": "dim"})
    else:
        var _cov_rate_txt: String = "%.1f" % (_mod_lumber_mill_get_lost_rate(_guide_count, _worker_total_v9) * 100.0)
        var _typhoon_tag: String = "(台风)" if _mod_typhoon_active else ""
        if _guide_cov_v9 >= 1.0:
            _chips.append({"text": "引路满 " + str(_guide_count) + "/" + str(_guide_req_v9) + " · 走失" + _cov_rate_txt + "%" + _typhoon_tag, "c": "green"})
        else:
            _chips.append({"text": "引路 " + str(_guide_count) + "/" + str(_guide_req_v9) + " · 覆盖" + str(int(_guide_cov_v9 * 100.0)) + "% 走失" + _cov_rate_txt + "%" + _typhoon_tag, "c": "blue"})
    # ---- MOD v15: 镇压值/防走失安全度(只读滑条, 对称点数+按比例抵扣) ----
    # 镇压值: 滑条值=当前有效镇压值(缺粮减半), 满值=俘虏总被镇压值, 镇压比即抵扣比例
    # 同一张星级点数表: 士兵出镇压值, 俘虏出被镇压值(1星1/2星2/3星3/4星5/5星8)
    var _intim_v8: Dictionary = _mod_lumber_mill_get_intimidation_info(_mod_lumber_mill_food_depleted)
    var _intim_lvl: int = int(_intim_v8.get("level", 0))
    var _prisoner_cnt: int = int(_intim_v8.get("prisoners", 0))
    var _intim_eff: float = float(_intim_v8.get("intim_effective", 0.0))
    var _intim_ratio_v15: float = float(_intim_v8.get("ratio", 0.0))
    var _req_full_v9: int = int(_intim_v8.get("req_full", 0))
    var _intim_c: String = "red"
    var _intim_text: String = "无俘虏"
    if _prisoner_cnt <= 0:
        _intim_c = "dim"
    elif _intim_ratio_v15 >= 1.0:
        _intim_c = "green"
        _intim_text = "镇压" + str(int(_intim_eff)) + "/" + str(_req_full_v9) + " 满额 · 俘虏不逃"
    else:
        _intim_c = "yellow" if _intim_lvl == 1 else "red"
        var _need_v15: int = maxi(_req_full_v9 - int(_intim_eff), 0)
        _intim_text = "镇压" + str(int(_intim_eff)) + "/" + str(_req_full_v9) + " · 抵扣" + str(int(_intim_ratio_v15 * 100.0)) + "%逃跑 · 差" + str(_need_v15) + "点" + _mod_intim_soldier_hint(_need_v15)
    # MOD v11: 缺粮时滑条值=减半后的有效镇压值, 不标注会让玩家以为兵变少了/数值错了
    if _prisoner_cnt > 0 and _mod_lumber_mill_food_depleted:
        _intim_text += " [缺粮镇压减半]"
    # 防走失安全度: 按俘虏"逃跑+走失"双通道日损率推导(士兵逃/走失只是回队伍, 无实际损失)
    # 逃跑: 基础2%/缺粮8%, 镇压按比例抵扣(逃跑率=基础×(1-镇压比)), 士气<30再×1.5
    # 走失: 人数>40才触发, 引路覆盖率减免(需求=ceil(总人数/20), 与总人数成正比), 台风最高10%, 士气<30再×1.5
    # 安全度 = (最坏日损率18% - 当前日损率) / 18% × 100
    var _risk: float = 0.08 if _mod_lumber_mill_food_depleted else 0.02
    if _prisoner_cnt <= 0:
        _risk = 0.0
    else:
        _risk = _mod_escape_rate_after_suppression(_risk, _intim_ratio_v15)
    if _mod_lumber_mill_morale < 30.0 and _risk > 0.0:
        _risk *= 1.5
    if _worker_total_v9 > 40:
        var _lost_rate_v8: float = _mod_lumber_mill_get_lost_rate(int(_intim_v8.get("guides", 0)), _worker_total_v9)
        if _mod_lumber_mill_morale < 30.0:
            _lost_rate_v8 *= 1.5
        _risk += _lost_rate_v8
    _risk = clampf(_risk, 0.0, 0.18)
    var _safety: float = (0.18 - _risk) / 0.18 * 100.0
    var _safety_text: String = "无俘虏 · 无逃跑/走失风险"
    if _prisoner_cnt > 0:
        _safety_text = "引路" + str(_guide_count) + "/" + str(_guide_req_v9) + " · 俘虏日损率" + "%.1f" % (_risk * 100.0) + "% · 安全度" + str(int(_safety)) + "%"
    var _sliders: Array = [
        {"label": "镇压值", "value": (_intim_eff if _prisoner_cnt > 0 else 0.0), "max": maxf(float(_req_full_v9), 1.0), "text": _intim_text, "c": _intim_c},
        {"label": "防走失", "value": _safety, "max": 100.0, "text": _safety_text},
    ]
    # ---- 详情小字 ----
    var _detail: String = "1星" + str(_star_count[1]) + " · 2星" + str(_star_count[2]) + " · 3星" + str(_star_count[3]) + " · 4星" + str(_star_count[4]) + " · 5星" + str(_star_count[5])
    _detail += "\n日耗" + _mod_format_points(_daily_food) + "点粮/天 · 稀有木材每40木出1 · 补工具每人50金"
    _detail += "\n防逃：镇压值达到需求的一半，逃跑几率减半。达到全部需求就不会逃跑，缺粮时镇压值减半。"
    _detail += "\n引路规则: 每" + str(MOD_LUMBER_MILL_GUIDE_COVER_PER) + "人需1名向导, 满覆盖俘虏走失2%→0.1%"
    mod_lumber_mill_interface_node.update_status({
        "warnings": _warnings,
        "stats": _stats,
        "bars": _bars,
        "sliders": _sliders,
        "chips": _chips,
        "detail": _detail,
        # MOD v8: 木材存量(浮点原值) -> 面板显示"取出木材"滑动条卡片并实时预览
        "wood_stock": _mod_lumber_mill_wood,
        "owned": _mod_lumber_mill_owned,
        "capacity": _mod_lumber_mill_capacity,
        "auto_state": EconomyFacilityAutoUtils.get_ui_snapshot("lumber", _mod_lumber_mill_owned, _mod_lumber_mill_capacity, _mod_lumber_mill_wood),
    }, "")

# 面板关闭
func _on_mod_lumber_mill_panel_close() -> void:
    if mod_lumber_mill_interface_node:
        mod_lumber_mill_interface_node.hide_interface()
    print("[MapMod] 伐木场经营面板已关闭")

# 面板按钮: 管理工人 -> 弹原NPC对话
func _on_mod_lumber_mill_panel_manage_workers() -> void:
    if mod_lumber_mill_interface_node:
        mod_lumber_mill_interface_node.hide_interface()
    _mod_lumber_mill_show_manage_workers_dialog()

# 面板按钮: 管理粮库 -> 弹原NPC对话
func _on_mod_lumber_mill_panel_manage_food() -> void:
    if mod_lumber_mill_interface_node:
        mod_lumber_mill_interface_node.hide_interface()
    _mod_lumber_mill_show_manage_food_dialog()

# 面板按钮: 取出木材 -> 直接执行(无需对话)
# MOD v8: 面板滑动条确认取出 -> 按比例取出, 不隐藏面板(取出后自动刷新, 直接看到新存量)
func _on_mod_lumber_mill_panel_take_wood_confirm(_ratio: float) -> void:
    print("[MapMod][伐木场] 面板滑动条取出木材: ratio=", _ratio)
    _mod_lumber_mill_take_wood(clampf(_ratio, 0.0, 1.0))

# 面板按钮: 补给工具 -> 弹原NPC对话
func _on_mod_lumber_mill_panel_supply_tools() -> void:
    if mod_lumber_mill_interface_node:
        mod_lumber_mill_interface_node.hide_interface()
    _mod_lumber_mill_show_supply_tools_dialog()

# 面板按钮: 与管理员对话 -> 弹原NPC对话(租用/购买场景)
func _on_mod_lumber_mill_panel_talk_manager() -> void:
    print("[MapMod][伐木场] 面板按钮: 与管理员对话")
    if mod_lumber_mill_interface_node:
        mod_lumber_mill_interface_node.hide_interface()
    _mod_lumber_mill_show_manager_dialog()

# 统一返回主入口: 若面板存在则回面板, 否则回NPC对话
# 用于替换各子操作完成后的 _mod_lumber_mill_show_manager_dialog() 调用
func _mod_lumber_mill_return_to_main() -> void:
    if mod_lumber_mill_interface_node != null and is_instance_valid(mod_lumber_mill_interface_node):
        # 面板模式: 重新显示面板(不再依赖原版底板)
        mod_lumber_mill_interface_node.show_interface()
        _mod_lumber_mill_refresh_panel()
    else:
        # 旧模式: 回NPC对话
        _mod_lumber_mill_show_manager_dialog()


# ==================== MOD: 伐木场经营系统 ====================

# 伐木场管理员入口对话
func _mod_lumber_mill_show_manager_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _greeting_msg: String = _mod_lumber_mill_get_status_msg()
    var _option_list: Array = []
    # 未拥有且未租用: 只能租用或购买
    if not _mod_lumber_mill_is_available():
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用伐木场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想租用伐木场。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "购买伐木场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想购买伐木场。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "了解伐木场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想了解一下伐木场怎么运作。"]}]})
    else:
        # 已拥有或租用中: 显示管理选项 (精简为3个+告辞, 取出木材/补给工具合并到查看状态里)
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "管理工人", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要管理伐木场的工人。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "管理粮库", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要管理粮库。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "查看状态", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["让我看看伐木场的状态。"]}]})
        if not _mod_lumber_mill_owned:
            _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "购买伐木场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想购买伐木场。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE, "oname": "告辞", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["告辞。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_greeting_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    # MOD诊断: 对话界面/玩家队伍防护 + 日志探针(定位"对话直接结束"问题)
    if not is_instance_valid(dialogue_interface_node):
        print("[MapMod][伐木场] 管理员对话失败: dialogue_interface_node 无效")
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_return_to_main()
        return
    var _left_info: Dictionary = {}
    var _ptn = WSData.get_player_team_node()
    if _ptn != null and is_instance_valid(_ptn):
        _left_info = _ptn.get_dialogue_info()
    else:
        print("[MapMod][伐木场] 警告: 玩家队伍节点无效, 用空信息打开对话")
    print("[MapMod][伐木场] 打开管理员对话: 选项数=", _option_list.size())
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(_left_info, _right_info)
    dialogue_interface_node.init(_greeting, _left_info, _right_info)
    print("[MapMod][伐木场] 管理员对话已初始化")

# 判断伐木场是否可用(已拥有或租用未到期)
func _mod_lumber_mill_is_available() -> bool:
    if _mod_lumber_mill_owned:
        return true
    if _mod_lumber_mill_rent_end_day > 0.0 and WSData.system_counter < _mod_lumber_mill_rent_end_day:
        return true
    return false

# 获取伐木场状态描述文本
func _mod_lumber_mill_get_status_msg() -> String:
    if not _mod_lumber_mill_is_available():
        return "伐木场空闲\n可租用/购买"
    # MOD v3→v11: 威压与向导信息 (修复: 传实际缺粮状态, 此前硬编码false导致缺粮时状态栏仍显示"满压"而俘虏实际会逃)
    var _intim: Dictionary = _mod_lumber_mill_get_intimidation_info(_mod_lumber_mill_food_depleted)
    # 压缩到4行以内, 避免对话框高度截断
    var _msg: String = "工人" + str(_mod_lumber_mill_workers.size()) + "(导" + str(_intim.get("guides", 0)) + ")/" + str(_mod_lumber_mill_capacity)
    _msg += " 木" + str(int(_mod_lumber_mill_wood))
    _msg += " 粮" + _mod_format_points(_mod_get_edible_food_points(_mod_lumber_mill_food)) + "点"
    _msg += "\n蓄积" + str(int(_mod_lumber_mill_forest_stock)) + "/7000"
    _msg += " 工具" + str(int(_mod_lumber_mill_tool_durability)) + "/100"
    _msg += " 士气" + str(int(_mod_lumber_mill_morale)) + "/100"
    # 天气影响(第3行) + 威压状态
    var _weather_mod: float = _mod_lumber_mill_get_weather_modifier()
    var _weather_text: String = ""
    if _mod_typhoon_active:
        _weather_text = "台风停工"
    elif _weather_mod >= 1.1:
        _weather_text = "晴+10%"
    elif _weather_mod <= 0.3:
        _weather_text = "暴雨-70%"
    elif _weather_mod <= 0.5:
        _weather_text = "雨-50%"
    else:
        _weather_text = "正常"
    # MOD v3→v15: 镇压状态文本 (无俘虏时显示为-; 缺粮时标注减半)
    var _intim_text: String = "-"
    if _intim.get("prisoners", 0) > 0:
        var _ratio_v15: float = float(_intim.get("ratio", 0.0))
        if _ratio_v15 >= 1.0:
            _intim_text = "满额" + str(int(_intim.get("intim_effective", 0))) + "/" + str(int(_intim.get("req_full", 0))) + "(不逃)"
        else:
            _intim_text = "镇" + str(int(_intim.get("intim_effective", 0))) + "/" + str(int(_intim.get("req_full", 0))) + "·抵扣" + str(int(_ratio_v15 * 100.0)) + "%"
        if _mod_lumber_mill_food_depleted:
            _intim_text += "[缺粮减半]"
    _msg += "\n天气:" + _weather_text + " 镇压:" + _intim_text
    # 警告/状态(第4行)
    if _mod_lumber_mill_tool_durability <= 0.0:
        _msg += " [工具坏!]"
    elif _mod_lumber_mill_tool_durability < 20.0:
        _msg += " [工具低]"
    if _mod_lumber_mill_morale < 30.0:
        _msg += " [士气低!]"
    if _mod_lumber_mill_food_depleted:
        _msg += " [缺粮!]"
    if _mod_lumber_mill_owned:
        _msg += " 已拥有"
    else:
        var _days_left: int = int(_mod_lumber_mill_rent_end_day - WSData.system_counter)
        _msg += " 租期" + str(_days_left) + "天"
    return _msg

# 获取粮库食物总量
func _mod_lumber_mill_get_food_total() -> int:
    var _total: int = 0
    for _food_entry in _mod_lumber_mill_food:
        _total += int(_food_entry.get("count", 0))
    return _total

# 显示租用选项对话
func _mod_lumber_mill_show_rent_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用1天(2000金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["租用1天,容量30人。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用7天(18000金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["租用7天,容量80人。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用30天(80000金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["租用30天,容量150人。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用90天(180000金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["租用90天,容量220人。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": ["租用价格(长期投入才有回报):\n1天2000金(30人) 7天18000金(80人)\n30天80000金(150人)\n90天180000金(220人)"]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示伐木场教程对话 (玩家点击"了解伐木场")
func _mod_lumber_mill_show_tutorial_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    # 教程内容: 分多段讲解
    var _tutorial_content: Array = [
        {"clist": ["【伐木场是什么】", "伐木场可以安排士兵和俘虏砍树产出木材。", "产出的木材存放在伐木场, 你可以随时取出, 卖给杂货铺换金币。", "想用伐木场, 先花金币租用或购买, 然后分配工人进去。"]},
        {"clist": ["【怎么开始用】", "第一步: 租用或购买伐木场。", "  租用按天收费, 容量有限; 购买一次付清, 永久拥有。", "  对话里选「租用伐木场」或「购买伐木场」即可。"]},
        {"clist": ["【运作优先级 (最重要!)】", "伐木场每天自动结算, 按以下顺序检查:", "1. 有没有工人? 没工人就不产出。", "2. 粮食够不够? 粮食耗尽工人会逃跑!", "3. 工具耐久够不够? 耐久低产出减半。", "4. 林木蓄积够不够? 蓄积耗尽当天0产出。", "5. 以上都满足, 才会正常产出木材。", "记住: 粮食 > 工具 > 蓄积, 这是维持运作的优先级!"]},
        {"clist": ["【必须做的三件事】", "1. 分配工人: 选「管理工人」把士兵/俘虏放进去。", "   俘虏也能砍树, 是不错的劳动力。", "2. 存粮食: 选「管理粮库」放入食物。", "   士兵和俘虏每天都要吃饭, 不喂会逃跑!", "3. 补给工具: 选「补给工具」放入工具。", "   工具每天消耗耐久, 耐久低了产出减半。", "这三件事不做, 伐木场就转不起来。"]},
        {"clist": ["【怎么赚钱】", "工人每天自动砍树, 木材存进伐木场。", "选「取出木材」把木材拿到背包。", "然后去杂货铺把木材卖掉换金币。", "木材分普通和稀有两种, 稀有木材卖价更高。", "记住: 砍出来的木材不会自动卖, 要自己取出自己卖!", "注意: 安排士兵到伐木场军饷比随行多20%, 俘虏不收军饷。"]},
        {"clist": ["【林木蓄积】", "岛上的树是有限的, 砍多了会变少。", "蓄积就是剩余的林木量, 每天都会自动恢复。", "蓄积越高恢复越快, 并保底每天至少恢复70。", "就算一次性砍到0, 树林也会慢慢长回来。", "蓄积耗尽当天产不出木头, 等恢复后再继续。"]},
        {"clist": ["【工人会逃跑和走失】", "逃跑: 粮食耗尽时才发生, 高星级士兵不会逃。", "  俘虏不管饿不饿都有可能逃, 要留意。", "走失: 工人超过40人时可能走失, 任何工人都会。", "  台风天走失概率大幅增加, 要特别注意。", "逃跑的士兵会回队伍, 走失的也是; 俘虏则直接没了。", "【镇压机制】", "士兵有「镇压值」, 俘虏有「被镇压值」, 同一张表:", "  1星=1点 / 2星=2点 / 3星=3点 / 4星=5点 / 5星=8点。", "镇压按比例抵扣俘虏逃跑率, 派多少有效多少:", "  镇压值1/10 → 抵扣10%逃跑率。", "  镇压值7/10 → 抵扣70%逃跑率。", "  镇压值10/10 → 抵扣100%, 俘虏完全不逃!", "例: 10个1星俘被镇压值=10, 基础逃跑率2%/天:", "  派7个1星兵(7点) → 逃跑率2%×0.3=0.6%/天。", "  派满10点 → 逃跑率归零, 一个都不逃。", "高星兵更顶用: 1名5星兵(8点)抵扣8个1星俘的80%。", "高星俘更难缠: 1个3星俘占3点被镇压值。", "注意: 缺粮时镇压值减半, 抵扣也跟着减半。", "【向导机制】", "管理工人里可把4-5星士兵指派为向导。", "向导占工人位但不砍树, 专职带路。", "引路需求与总人数成正比: 每20人只需1名向导。", "人数≤40不会走失, 此时不需向导; 41人起引路才生效。", "例: 40人需2名 / 100人需5名 / 300人满编也只需15名。", "覆盖率=向导数÷需求数, 满覆盖走失率2%→0.1%。", "向导照常提供镇压值(按星级), 派了不吃亏。", "不足时按比例减免, 派1名就有1名的效果。", "士兵走失会回队伍, 向导只保护俘虏。", "向导自己识路, 永远不会走失。"]},
        {"clist": ["【台风的影响】", "台风天伐木场停工, 当天产不出木头。", "台风结束会损失一些金币和食物。", "台风天工人走失概率暴增。", "台风来之前建议: 存足粮食, 忍耐过去就好。"]},
        {"clist": ["【士气很重要】", "粮食充足、工具耐久高, 士气就高。", "士气低落时: 产出下降, 逃跑和走失概率增加。", "保持粮食和工具充足, 士气自然就稳住了。"]},
        {"clist": ["【日常操作顺序】", "1. 分配工人进去 (管理工人)", "2. 存入粮食 (管理粮库)", "3. 存入工具 (补给工具)", "4. 等待自动产出 (每天自动)", "5. 取出木材去卖 (取出木材)", "6. 随时查看状态 (查看状态)", "粮食和工具会持续消耗, 记得定期补充!", "不确定的时候就选「查看状态」看一眼。"]},
    ]
    var _current_step: Variant = null
    # 构建链式对话: 每段讲完后显示"继续/结束"
    var _i: int = _tutorial_content.size() - 1
    _current_step = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": "教程结束, 感谢聆听",
        "option_list": [{"otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE, "oname": "明白了", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我明白了, 谢谢管理员!"]}]}],
    }
    # 反向构建链
    while _i >= 0:
        var _options_step: Variant = _current_step
        _current_step = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "turn_hero_uid": "mod_lumber_mill_manager",
            "content": [_tutorial_content[_i]],
            "next": _options_step,
        }
        _i -= 1
    var _greeting: Dictionary = _current_step
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示购买确认对话
func _mod_lumber_mill_show_buy_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "确认购买(90万金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我确认购买伐木场,90万金币。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": ["购买伐木场需90万金币\n永久拥有,容量300人\n确认购买吗?"]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 执行租用
func _mod_lumber_mill_do_rent(_days: int, _cost: int, _capacity: int) -> void:
    var _player_money: int = WSData.get_player_money()
    if _player_money < _cost:
        _mod_msg("金币不足,无法租用!", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        return
    WSData.update_money(-_cost, false)
    _mod_lumber_mill_owned = false
    _mod_lumber_mill_rent_end_day = WSData.system_counter + float(_days)
    _mod_lumber_mill_capacity = _capacity
    # 如果新容量小于当前工人数, 裁减多余工人(回到玩家队伍)
    while _mod_lumber_mill_workers.size() > _capacity:
        _mod_lumber_mill_return_worker_to_player(_mod_lumber_mill_workers.size() - 1)
    _mod_msg("已租用伐木场\n租期" + str(_days) + "天\n花费" + str(_cost) + "金币")
    print("[MapMod] 伐木场租用: days=", _days, " cost=", _cost, " capacity=", _capacity)
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_return_to_main()

# 执行购买
func _mod_lumber_mill_do_buy() -> void:
    var _cost: int = 900000  # 购买伐木场价格(90万金,永久拥有容量300人,2星180天回本/5星52天)
    var _player_money: int = WSData.get_player_money()
    if _player_money < _cost:
        _mod_msg("金币不足,无法购买!", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        return
    WSData.update_money(-_cost, false)
    _mod_lumber_mill_owned = true
    _mod_lumber_mill_rent_end_day = -1.0
    _mod_lumber_mill_capacity = 300
    while _mod_lumber_mill_workers.size() > _mod_lumber_mill_capacity:
        _mod_lumber_mill_return_worker_to_player(_mod_lumber_mill_workers.size() - 1)
    _mod_msg("已购买伐木场!\n花费90万金币\n永久拥有")
    print("[MapMod] 伐木场购买完成")
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_return_to_main()

# MOD v2: 显示补给工具确认对话
func _mod_lumber_mill_show_supply_tools_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _worker_count: int = _mod_lumber_mill_workers.size()
    var _cost: int = 50 * _worker_count
    var _msg: String = "补给工具\n工人" + str(_worker_count) + "人,50金/把\n共需" + str(_cost) + "金"
    if _worker_count <= 0:
        _msg += "\n无工人,无需补给"
    elif _mod_lumber_mill_tool_durability >= 100.0:
        _msg += "\n耐久已满,无需补给"
    var _option_list: Array = []
    if _worker_count > 0 and _mod_lumber_mill_tool_durability < 100.0:
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "确认补给工具(50金/把)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["确认补给,花费" + str(_cost) + "金币。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# MOD v2: 执行补给工具
func _mod_lumber_mill_do_supply_tools() -> void:
    var _worker_count: int = _mod_lumber_mill_workers.size()
    if _worker_count <= 0:
        _mod_msg("当前无工人,无需补给")
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_return_to_main()
        return
    if _mod_lumber_mill_tool_durability >= 100.0:
        _mod_msg("工具耐久已满,无需补给")
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_return_to_main()
        return
    var _cost: int = 50 * _worker_count
    var _player_money: int = WSData.get_player_money()
    if _player_money < _cost:
        _mod_msg("金币不足,无法补给!", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_return_to_main()
        return
    WSData.update_money(-_cost, false)
    _mod_lumber_mill_tool_durability = 100.0
    _mod_msg("已补给工具!\n花费" + str(_cost) + "金币\n耐久已满")
    print("[MapMod] 伐木场补给工具: workers=", _worker_count, " cost=", _cost)
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_return_to_main()

# MOD修复: 士兵直接写入持久化队伍数据(WSData.player_data.team)
# 与 MWTeam.add_soldier 行为完全一致(修复字段+清is_leader+追加同一数组), 但不经过
# WSData.add_soldier — 那条路会按"招募新兵"稀释队伍士气(NEW_SOLDIER_MORALE=50),
# 归队的士兵本就是自己人, 不应拉低士气; 仅在player_team_node无效时兜底使用
func _mod_add_soldier_to_persistent(_simple_json_list: Array) -> void:
    TeamUtils.repair_simple_json(_simple_json_list, false)
    for _simple_json: Dictionary in _simple_json_list:
        _simple_json.erase("is_leader")
    WSData.player_data.team.append_array(_simple_json_list)

# 工人返回玩家队伍(士兵回队伍, 俘虏移回capture)
func _mod_lumber_mill_return_worker_to_player(_idx: int) -> void:
    if _idx < 0 or _idx >= _mod_lumber_mill_workers.size():
        return
    var _worker = _mod_lumber_mill_workers[_idx]
    var _is_prisoner: bool = bool(_worker.get("is_prisoner", false))
    var _worker_name: String = str(_worker.get("name", "未知"))
    if not _is_prisoner:
        # 士兵: 用原版 add_soldier 安全回填到玩家队伍
        # add_soldier 内部会调 repair_simple_json 修复数据完整性, 不破坏存档
        _worker.erase("is_prisoner")  # 清除设施标记, 防止残留影响队伍逻辑
        _worker.erase("is_guide")  # MOD v3: 清除向导标记
        var _simple_json_list: Array = [_worker]
        if is_instance_valid(player_team_node):
            player_team_node.add_soldier(_simple_json_list)
            player_team_node.refresh_team_info(false)
            _mod_msg(_worker_name + " 已回到你的队伍")
            print("[MapMod] 伐木场士兵回填队伍: ", _worker_name, " uid=", _worker.get("uid", ""))
        else:
            # MOD修复: player_team_node无效时(场景切换/节点未初始化), 兜底写入持久化队伍数据
            # 此前直接跳过回填且仍从工人列表移除 = 士兵凭空消失
            _mod_add_soldier_to_persistent(_simple_json_list)
            print("[MapMod] 伐木场士兵回填(节点无效,走持久化兜底): ", _worker_name, " uid=", _worker.get("uid", ""))
    else:
        # 俘虏: 移回player_data.capture (参考监狱机制, 真实数据移动)
        _worker.erase("is_prisoner")
        var _capture: Array = WSData.get_capture()
        _capture.append(_worker)
        WSData.update_capture(_capture)
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)
        print("[MapMod] 伐木场俘虏回到capture: ", _worker_name)
    _mod_lumber_mill_workers.remove_at(_idx)

# MOD: 通用消息通知 (功能2) - 走原版卡片弹窗系统
# 通用提示函数: 岛屿上用大字幕(tip_node), 大陆上用卡片弹窗(GlobalMessageInterface)
# _content: 消息文本, _duration: 显示时长, _is_success: true=成功/false=警告
func _mod_msg(_content: String, _duration: float = 3.0, _is_success: bool = true) -> void:
    print("[MapMod] ", _content)
    if _mod_is_player_on_island():
        # 岛屿: 大字幕提示 (长时间)
        tip_node.cshow(_content)
        if is_instance_valid(_mod_tip_timer):
            _mod_tip_timer.start(_duration)
    else:
        # 大陆: 卡片弹窗 (用VILLAIN_BOSS_APPEAR枚举, 模板{0}直接显示自定义文字)
        GlobalMessageInterface.add_message(
            MessageConstants.MESSAGE_ENUM.VILLAIN_BOSS_APPEAR,
            [_content]
        )

# MOD: 获得物品通知 (功能3)
# 取木材/拍卖成功时调用, 显示获得物品的消息
# _goods_name: 物品名, _count: 数量
func _mod_msg_add_goods(_goods_name: String, _count: int) -> void:
    var _msg: String = "获得: " + _goods_name + " x" + str(_count)
    _mod_msg(_msg, 3.0, true)
    # 同时用原版 ADD_ONE_GOODS 模板记录(双保险)
    GlobalMessageInterface.add_message(
        MessageConstants.MESSAGE_ENUM.ADD_ONE_GOODS,
        [_goods_name + " x" + str(_count)]
    )

# 取出木材: 把伐木场木材加到玩家背包
# 取出木材: 把伐木场木材加到玩家背包 (普通+稀有)
# 浮点存量取整取出, 余数留回存量 (不丢失累积进度)
# MOD v8: 取出木材支持比例参数(_ratio∈[0,1], 面板滑动条传入; NPC对话路径无参调用默认1.0全取, 行为与旧版一致)
func _mod_lumber_mill_take_wood(_ratio: float = 1.0) -> void:
    _ratio = clampf(_ratio, 0.0, 1.0)
    var _wood_f: float = _mod_lumber_mill_wood
    var _wood_int: int = int(_wood_f * _ratio)  # 按比例取整, 只取整数部分
    if _wood_int <= 0:
        if _ratio < 1.0 and int(_wood_f) > 0:
            _mod_msg("按" + str(int(_ratio * 100.0)) + "%比例取不出整数木材, 请调大取出比例", 3.0, false)
        else:
            _mod_msg("伐木场没有木材可取", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_return_to_main()
        return
    # 木材: 每40个木头出1个稀有木材, 其余为普通木材
    # MOD v2: 稀有木材比例从20%降至2.5%(每40木1稀有), 配合蓄积限制降低暴利
    # MOD v2: 取消金币fallback, 仅以物品形式发放, 玩家需通过杂货铺正常售出
    var _rare_wood: int = _wood_int / 40
    var _normal_wood: int = _wood_int - _rare_wood
    var _normal_uid: String = "commodity_0013"
    var _rare_uid: String = "commodity_0014"
    var _normal_part = GlobalBsPart.bs_part_dic.get(_normal_uid, null)
    var _rare_part = GlobalBsPart.bs_part_dic.get(_rare_uid, null)
    var _wood_to_goods: Array = []
    # 普通木材 (若未注册则跳过, 不再兑金币)
    if _normal_wood > 0 and _normal_part != null:
        _wood_to_goods.append({"item": {"uid": _normal_uid}, "count": _normal_wood})
    # 稀有木材 (若未注册则跳过)
    if _rare_wood > 0 and _rare_part != null:
        _wood_to_goods.append({"item": {"uid": _rare_uid}, "count": _rare_wood})
    # 添加到玩家背包
    if not _wood_to_goods.is_empty():
        var _player_goods: Array = WSData.get_player_goods()
        for _new_item in _wood_to_goods:
            var _found: bool = false
            for _goods_json in _player_goods:
                if _goods_json.get("item", {}).get("uid", "") == _new_item["item"]["uid"]:
                    _goods_json["count"] = int(_goods_json.get("count", 0)) + _new_item["count"]
                    _found = true
                    break
            if not _found:
                _player_goods.append(_new_item)
        GoodsUtils.organize_goods(_player_goods)
        WSData.save_my_goods(_player_goods)
    var _msg: String = "取出木材(" + str(int(_ratio * 100.0)) + "%):\n普通木材" + str(_normal_wood) + "个"
    if _rare_wood > 0:
        _msg += "\n稀有木材" + str(_rare_wood) + "个"
    _msg += "\n请前往杂货铺售出换金"
    _mod_msg(_msg, 3.5)
    # MOD v2: 获得物品通知(记录到消息中心)
    if _normal_wood > 0:
        _mod_msg_add_goods("普通木材", _normal_wood)
    if _rare_wood > 0:
        _mod_msg_add_goods("稀有木材", _rare_wood)
    print("[MapMod] 伐木场取出木材: normal=", _normal_wood, " rare=", _rare_wood, " 余数: ", _wood_f - float(_wood_int))
    # 余数留回存量 (浮点部分保留, 不丢失累积进度)
    _mod_lumber_mill_wood = _wood_f - float(_wood_int)
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_return_to_main()

# 查看状态对话
# 查看状态对话 (含取出木材/补给工具子选项)
func _mod_lumber_mill_show_status_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _msg: String = _mod_lumber_mill_get_status_msg()
    var _option_list: Array = [
        {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "取出木材", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要取出木材。"]}]},
        {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "补给工具", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要补给工具。"]}]},
        {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回主菜单", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回主菜单。"]}]},
    ]
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# ===================== 伐木场工人/粮库管理对话 =====================

# 工人管理子菜单
func _mod_lumber_mill_show_manage_workers_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_lumber_mill_manage_context = "workers"
    var _soldier_count: int = 0
    var _prisoner_count: int = 0
    var _guide_count: int = 0
    for _worker in _mod_lumber_mill_workers:
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
        elif bool(_worker.get("is_guide", false)):
            _guide_count += 1
            _soldier_count += 1
        else:
            _soldier_count += 1
    var _player_soldiers: int = WSData.player_data.team.size()
    var _team_info = WSData.get_player_team_info()
    # BUG H 修复: 背包俘虏只显示可派出的(排除英雄/领主/BOSS)
    var _player_prisoners: int = 0
    for _p in WSData.get_capture():
        if not _mod_is_hero_soldier(_p):
            _player_prisoners += 1
    var _remain_capacity: int = _mod_lumber_mill_capacity - _mod_lumber_mill_workers.size()
    var _msg: String = "工人管理。"
    _msg += "工人" + str(_mod_lumber_mill_workers.size()) + "/" + str(_mod_lumber_mill_capacity)
    _msg += "(兵" + str(_soldier_count) + " 俘" + str(_prisoner_count) + " 导" + str(_guide_count) + ")"
    _msg += "\n背包兵" + str(_player_soldiers) + " 俘" + str(_player_prisoners) + " 余量" + str(_remain_capacity)
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派士兵工作", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要派士兵到伐木场工作。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派俘虏工作", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要派俘虏到伐木场干活。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "指派向导", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要安排向导。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "召回全部士兵", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["召回所有士兵。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "召回全部俘虏", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["召回所有俘虏。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 派士兵数量选择对话
func _mod_lumber_mill_show_send_soldier_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_lumber_mill_manage_context = "workers"
    # MOD修复: 统计排除英雄/队长(与执行逻辑一致), 否则"最多派X名"虚高误导
    var _player_soldiers: int = 0
    for _s in WSData.player_data.team:
        if not _mod_is_hero_soldier(_s):
            _player_soldiers += 1
    var _remain_capacity: int = _mod_lumber_mill_capacity - _mod_lumber_mill_workers.size()
    var _max_send: int = min(_player_soldiers, _remain_capacity)
    var _msg: String = "派士兵到伐木场"
    _msg += "\n背包" + str(_player_soldiers) + "人 余量" + str(_remain_capacity) + "人"
    if _max_send <= 0:
        _msg += "\n无法派兵(容量不足或无兵)"
    else:
        _msg += " 最多派" + str(_max_send) + "人"
    var _option_list: Array = []
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派10名士兵", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派10名士兵。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派50名士兵", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派50名士兵。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派100名士兵", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派100名士兵。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派全部士兵(最多" + str(_max_send) + "名)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["把能派的士兵都派去。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回管理", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 派俘虏数量选择对话
func _mod_lumber_mill_show_send_prisoner_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_lumber_mill_manage_context = "workers"
    var _team_info = WSData.get_player_team_info()
    # BUG H 修复: 可用俘虏排除英雄/领主/BOSS — 他们不能被派去伐木场
    var _capture: Array = WSData.get_capture()
    var _available: int = 0
    for _p in _capture:
        if not _mod_is_hero_soldier(_p):
            _available += 1
    var _remain_capacity: int = _mod_lumber_mill_capacity - _mod_lumber_mill_workers.size()
    var _max_send: int = min(_available, _remain_capacity)
    var _msg: String = "派俘虏到伐木场"
    _msg += "\n可用俘" + str(_available) + " 余量" + str(_remain_capacity)
    if _max_send <= 0:
        _msg += "\n无法派俘虏(容量不足或无俘虏)"
    else:
        _msg += "\n最多派" + str(_max_send) + "人"
    var _option_list: Array = []
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派10名俘虏", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派10名俘虏。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派50名俘虏", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派50名俘虏。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派全部俘虏(最多" + str(_max_send) + "名)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["把能派的俘虏都派去。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回管理", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 执行派士兵
func _mod_lumber_mill_do_send_soldiers(_count: int) -> void:
    var _player_team: Array = WSData.player_data.team
    var _remain_capacity: int = _mod_lumber_mill_capacity - _mod_lumber_mill_workers.size()
    # MOD: 排除英雄/队长，计算可派出的普通士兵数量
    var _available: int = 0
    for _s in _player_team:
        if not _mod_is_hero_soldier(_s):
            _available += 1
    var _actual: int = min(_count, _available, _remain_capacity)
    if _actual <= 0:
        _mod_msg("无法派兵: 容量不足或无可用士兵(英雄不能派入伐木场)", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_manage_workers_dialog()
        return
    # 从玩家队伍移除普通士兵(跳过英雄), 添加到伐木场工人列表
    # MOD修复: 先校验类型再移除 — 原先remove_at在前, 非字典异常条目会既离开队伍又进不了工人列表(凭空消失)
    var _sent: int = 0
    var _i: int = _player_team.size() - 1
    while _i >= 0 and _sent < _actual:
        var _soldier = _player_team[_i]
        if not _mod_is_hero_soldier(_soldier) and _soldier is Dictionary:
            _player_team.remove_at(_i)
            _soldier["is_prisoner"] = false
            _mod_lumber_mill_workers.append(_soldier)
            _sent += 1
        _i -= 1
    # 刷新玩家队伍显示
    if is_instance_valid(player_team_node):
        player_team_node.refresh_team_info(false)
    _mod_msg("已派" + str(_sent) + "名士兵到伐木场")
    print("[MapMod] 伐木场派士兵: ", _sent)
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_show_manage_workers_dialog()

# 执行派俘虏
func _mod_lumber_mill_do_send_prisoners(_count: int) -> void:
    var _team_info = WSData.get_player_team_info()
    # BUG H 修复: 可用俘虏排除英雄/领主/BOSS — 他们不应被派去伐木场做苦力
    var _capture: Array = WSData.get_capture()
    var _available: int = 0
    for _p in _capture:
        if not _mod_is_hero_soldier(_p):
            _available += 1
    var _remain_capacity: int = _mod_lumber_mill_capacity - _mod_lumber_mill_workers.size()
    var _actual: int = min(_count, _available, _remain_capacity)
    if _actual <= 0:
        _mod_msg("无法派俘虏: 容量不足或无可用俘虏(英雄不能派入伐木场)", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_manage_workers_dialog()
        return
    # 从player_data.capture中移除真实俘虏, 添加到伐木场工人列表
    # BUG H 修复: 倒序遍历, 跳过英雄/领主/BOSS, 只派普通俘虏
    var _sent: int = 0
    var _i: int = _capture.size() - 1
    while _i >= 0 and _sent < _actual:
        var _prisoner = _capture[_i]
        if _prisoner is Dictionary and not _mod_is_hero_soldier(_prisoner):
            _capture.remove_at(_i)
            _prisoner["is_prisoner"] = true
            _mod_lumber_mill_workers.append(_prisoner)
            _sent += 1
        _i -= 1
    WSData.update_capture(_capture)
    if is_instance_valid(player_team_node):
        player_team_node.refresh_team_info(false)
    _mod_msg("已派" + str(_sent) + "名俘虏到伐木场")
    print("[MapMod] 伐木场派俘虏: ", _sent, " 剩余俘虏=", _capture.size())
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_show_manage_workers_dialog()

# 召回全部士兵 (把伐木场士兵移回玩家队伍)
func _mod_lumber_mill_do_recall_soldiers() -> void:
    var _recalled: int = 0
    var _simple_json_list: Array = []
    var _i: int = _mod_lumber_mill_workers.size() - 1
    while _i >= 0:
        var _worker = _mod_lumber_mill_workers[_i]
        if not bool(_worker.get("is_prisoner", false)):
            _worker.erase("is_prisoner")  # 移除标记
            _worker.erase("is_guide")  # MOD v3: 向导随士兵召回, 清除标记
            _simple_json_list.append(_worker)
            _mod_lumber_mill_workers.remove_at(_i)
            _recalled += 1
        _i -= 1
    if _recalled > 0:
        # MOD修复: player_team_node无效时兜底写入持久化队伍数据, 防止召回的士兵凭空消失
        if is_instance_valid(player_team_node):
            player_team_node.add_soldier(_simple_json_list)  # 安全回填(add_soldier内部调repair_simple_json)
            player_team_node.refresh_team_info(false)
        else:
            # MOD修复: 节点无效时兜底写入持久化队伍数据(不用WSData.add_soldier, 避免按新兵稀释士气)
            _mod_add_soldier_to_persistent(_simple_json_list)
            print("[MapMod] 伐木场召回士兵(节点无效,走持久化兜底): ", _recalled)
    _mod_msg("召回" + str(_recalled) + "名士兵")
    print("[MapMod] 伐木场召回士兵: ", _recalled)
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_show_manage_workers_dialog()

# 召回全部俘虏 (把伐木场俘虏移回player_data.capture)
func _mod_lumber_mill_do_recall_prisoners() -> void:
    var _recalled: int = 0
    var _capture: Array = WSData.get_capture()
    var _i: int = _mod_lumber_mill_workers.size() - 1
    while _i >= 0:
        var _worker = _mod_lumber_mill_workers[_i]
        if bool(_worker.get("is_prisoner", false)):
            _mod_lumber_mill_workers.remove_at(_i)
            _worker.erase("is_prisoner")
            _capture.append(_worker)
            _recalled += 1
        _i -= 1
    if _recalled > 0:
        WSData.update_capture(_capture)
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)
    _mod_msg("召回" + str(_recalled) + "名俘虏")
    print("[MapMod] 伐木场召回俘虏: ", _recalled)
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_show_manage_workers_dialog()

# ===================== MOD v3: 向导管理 =====================

# BUG修复: 工人星级解析 — 队伍士兵的simple_json只有uid/htype等字段, 没有"star";
# 星级存在兵种配置里, 必须按uid反查。旧代码直接_worker.get("star", 1)永远得默认1星,
# 导致4/5星士兵派入伐木场后: 向导选项不出现、产能/镇压值全按1星算
func _mod_worker_star(_worker: Dictionary) -> int:
    if _worker.has("star"):
        var _s: int = int(_worker["star"])
        if _s > 0:
            return _s
    var _cfg: Dictionary = SoldierUtils.get_json_by_uid(str(_worker.get("uid", "")))
    if not _cfg.is_empty() and _cfg.has("star"):
        return clampi(int(_cfg["star"]), 1, 5)
    return 1

# 向导管理子菜单 (指派/召回向导)
# 向导: 4-5星战斗单位专属, 占工人位但不生产
# MOD v10: 引路需求与总人数成正比 — 每名向导庇护20人, 需求=ceil(总人数/20), 覆盖率=向导/需求
func _mod_lumber_mill_show_guide_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_lumber_mill_manage_context = "workers"
    var _guide_count: int = 0
    var _eligible: int = 0  # 现有工人中可指派的4-5星士兵
    for _worker in _mod_lumber_mill_workers:
        if bool(_worker.get("is_prisoner", false)):
            continue
        if bool(_worker.get("is_guide", false)):
            _guide_count += 1
        elif _mod_worker_star(_worker) >= 4:
            _eligible += 1
    var _can_assign: int = min(MOD_LUMBER_MILL_GUIDE_MAX - _guide_count, _eligible)
    # MOD v10: 引路覆盖率 (需求与总人数成正比: ceil(总人数/20))
    var _worker_total_g: int = _mod_lumber_mill_workers.size()
    var _guide_req: int = ceili(float(_worker_total_g) / float(MOD_LUMBER_MILL_GUIDE_COVER_PER))
    var _guide_cov: float = clampf(float(_guide_count) / float(maxi(_guide_req, 1)), 0.0, 1.0)
    # 当前俘虏走失率 (显示用, 士兵走失不受向导影响)
    var _lost_rate: float = _mod_lumber_mill_get_lost_rate(_guide_count, _worker_total_g)
    var _lost_pct: String = "%.1f" % (_lost_rate * 100.0)
    var _msg: String = "向导管理\n"
    _msg += "向导" + str(_guide_count) + "/" + str(MOD_LUMBER_MILL_GUIDE_MAX) + "(引路需求" + str(_guide_req) + "名)"
    _msg += " 覆盖" + str(int(_guide_cov * 100.0)) + "%"
    _msg += " 俘虏走失率" + _lost_pct + "%/天"
    _msg += "\n向导只带路不砍树(不产木), 需4-5星士兵"
    _msg += "\n引路需求与人数成正比: 每" + str(MOD_LUMBER_MILL_GUIDE_COVER_PER) + "人需1名向导"
    # MOD v11: 向导照常计入威压(5星=8点), 说明满覆盖后多派仍有威慑收益, 避免玩家以为浪费
    _msg += "\n向导照常提供镇压值(星级1/2/3/5/8), 满覆盖后多派仍增强镇压"
    if _worker_total_g <= 40:
        # MOD v11: 走失判定仅>40人触发, ≤40人时向导无实际引路作用, 明确告知避免浪费4-5星战力
        _msg += "\n现" + str(_worker_total_g) + "人≤40, 不会走失, 向导引路暂无作用"
        _msg += "\n满编需" + str(ceili(float(_mod_lumber_mill_capacity) / float(MOD_LUMBER_MILL_GUIDE_COVER_PER))) + "名(按容量" + str(_mod_lumber_mill_capacity) + "人算)"
        if _guide_count > 0:
            _msg += "\n已派向导仍提供镇压值, 但引路要41人起才生效"
    else:
        _msg += "\n现" + str(_worker_total_g) + "人需" + str(_guide_req) + "名, 满覆盖走失率2%→0.1%"
        # MOD v10: 给出"再派1名"的具体收益, 玩家不用自己算
        if _guide_cov < 1.0:
            var _next_cov: float = clampf(float(_guide_count + 1) / float(maxi(_guide_req, 1)), 0.0, 1.0)
            var _next_lost: float = _mod_lumber_mill_get_lost_rate(_guide_count + 1, _worker_total_g)
            _msg += "\n再派1名向导: 覆盖" + str(int(_next_cov * 100.0)) + "% 走失率→" + ("%.1f" % (_next_lost * 100.0)) + "%"
        else:
            _msg += "\n引路已满覆盖, 无需再派向导"
    _msg += "\n(士兵走失会回队伍, 向导只保俘虏)"
    _msg += "\n可指派" + str(_can_assign) + "名(先5星后4星)"
    if _eligible <= 0 and _guide_count < MOD_LUMBER_MILL_GUIDE_MAX:
        _msg += "\n[提示: 伐木场内无4-5星士兵, 请先派入]"
    var _option_list: Array = []
    if _can_assign > 0:
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "指派5名向导", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["指派5名向导。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "指派10名向导", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["指派10名向导。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "指派全部可指派(最多" + str(_can_assign) + "名)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["把符合条件的都转为向导。"]}]})
    if _guide_count > 0:
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "召回全部向导", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["召回所有向导, 让他们回去砍树。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回管理", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 执行指派向导 (从伐木场现有工人中转换, 先5星后4星)
func _mod_lumber_mill_do_assign_guides(_count: int) -> void:
    var _current_guides: int = 0
    for _w in _mod_lumber_mill_workers:
        if not bool(_w.get("is_prisoner", false)) and bool(_w.get("is_guide", false)):
            _current_guides += 1
    var _slots: int = MOD_LUMBER_MILL_GUIDE_MAX - _current_guides
    if _slots <= 0:
        _mod_msg("向导已满" + str(MOD_LUMBER_MILL_GUIDE_MAX) + "名, 无法再指派", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_guide_dialog()
        return
    # 先5星后4星, 优先指派高星士兵
    var _assigned: int = 0
    for _target_star in [5, 4]:
        if _assigned >= _slots or _assigned >= _count:
            break
        for _i in range(_mod_lumber_mill_workers.size()):
            if _assigned >= _slots or _assigned >= _count:
                break
            var _w = _mod_lumber_mill_workers[_i]
            if bool(_w.get("is_prisoner", false)) or bool(_w.get("is_guide", false)):
                continue
            if _mod_worker_star(_w) == _target_star:
                _w["is_guide"] = true
                _assigned += 1
    if _assigned <= 0:
        _mod_msg("无法指派: 伐木场内无4-5星士兵, 请先派入", 3.0, false)
    else:
        var _new_lost: float = _mod_lumber_mill_get_lost_rate(_current_guides + _assigned, _mod_lumber_mill_workers.size())
        _mod_msg("已指派" + str(_assigned) + "名向导(4-5星)\n俘虏走失率降至" + ("%.1f" % (_new_lost * 100.0)) + "%/天")
        print("[MapMod] 伐木场指派向导: ", _assigned, " 当前向导总数: ", _current_guides + _assigned)
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_show_guide_dialog()

# 召回全部向导 (转为普通工人, 继续产木)
func _mod_lumber_mill_do_recall_guides() -> void:
    var _recalled: int = 0
    for _w in _mod_lumber_mill_workers:
        if bool(_w.get("is_guide", false)):
            _w.erase("is_guide")
            _recalled += 1
    if _recalled > 0:
        _mod_msg("已召回" + str(_recalled) + "名向导\n转为普通工人恢复产木")
        print("[MapMod] 伐木场召回向导: ", _recalled)
    else:
        _mod_msg("当前没有向导", 3.0, false)
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_show_guide_dialog()

# 粮库管理子菜单
func _mod_lumber_mill_show_manage_food_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_lumber_mill_manage_context = "food"
    var _player_food: int = _mod_lumber_mill_count_player_food()
    var _food_pts: int = _mod_get_edible_food_points(_mod_lumber_mill_food)
    var _player_food_pts: int = _mod_get_edible_food_points(WSData.get_player_goods())
    var _msg: String = "粮库管理\n"
    # MOD v11: 全部按点数口径显示(消耗单位, 每人30点/天; "份"只是堆叠数, 黑面包1份=4000点)
    _msg += "粮库" + _mod_format_points(_food_pts) + "点 · 背包" + _mod_format_points(_player_food_pts) + "点(" + str(_player_food) + "份)"
    var _daily_food_pts: int = _mod_lumber_mill_calc_daily_food()
    if _daily_food_pts > 0:
        var _food_days_left: int = int(_food_pts / _daily_food_pts)
        _msg += "\n日耗" + _mod_format_points(_daily_food_pts) + "点 · 存粮够撑" + str(_food_days_left) + "天"  # MOD v12: 日耗同样100:1缩放显示
    else:
        _msg += "\n无工人不消耗粮食"
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入粮食", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要放入粮食。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "取出全部粮食", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["取出全部粮食。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 统计玩家背包中可食用食物总数 (MOD v9: 用原版可食过滤, 排除food_bad_*等不可食用条目)
func _mod_lumber_mill_count_player_food() -> int:
    var _player_goods: Array = WSData.get_player_goods()
    var _total: int = 0
    for _entry in FoodUtils.get_food_list_info(_player_goods).collect:
        _total += int(_entry.get("count", 0))
    return _total

# 放入粮食数量选择对话
func _mod_lumber_mill_show_put_food_dialog() -> void:
    _mod_lumber_mill_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_lumber_mill_manage_context = "food"
    var _player_food: int = _mod_lumber_mill_count_player_food()
    var _player_food_pts: int = _mod_get_edible_food_points(WSData.get_player_goods())
    var _msg: String = "放入粮食到伐木场粮库。"
    # MOD v11: 按点数口径显示(消耗单位); "份"仅作为转移的堆叠单位, 每个选项都折算成点数
    _msg += "\n背包粮食" + str(_player_food) + "份 · " + _mod_format_points(_player_food_pts) + "点"
    if _player_food > 0:
        _msg += " · 平均每份" + _mod_format_points(int(_player_food_pts / _player_food)) + "点"
    if _player_food <= 0:
        _msg += "\n您没有粮食可放入。"
    var _avg_per_portion: float = float(_player_food_pts) / float(maxi(_player_food, 1))
    var _option_list: Array = []
    # MOD v11: 选项带点数折算, 与粮库点数口径直接可比
    for _n in [50, 100, 500]:
        var _est_pts: int = int(_avg_per_portion * mini(_n, _player_food))
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入" + str(_n) + "份(" + _mod_format_points(_est_pts) + "点)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["放入" + str(_n) + "份粮食。"]}]})
    # MOD v11: 智能选项 — 按目标天数反推份数, 玩家不用自己算
    var _daily_pts: int = _mod_lumber_mill_calc_daily_food()
    if _daily_pts > 0 and _player_food > 0:
        var _need30: int = maxi(_daily_pts * 30 - _mod_get_edible_food_points(_mod_lumber_mill_food), 0)
        if _need30 > 0:
            var _portions30: int = ceili(_need30 / maxf(_avg_per_portion, 1.0))
            _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入够30天(约" + str(mini(_portions30, _player_food)) + "份)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["放入够吃30天的粮食。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入全部粮食(共" + str(_player_food) + "份)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["放入全部粮食。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回管理", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_lumber_mill_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_lumber_mill_manager",
        "leader_name": "伐木场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 执行放入粮食 (从玩家背包按比例扣除, 添加到粮库)
func _mod_lumber_mill_do_put_food(_count: int) -> void:
    var _player_goods: Array = WSData.get_player_goods()
    # MOD v9: 只转移"可食用"食物(原版可食过滤), 不可食用条目不进粮库
    var _edible_uids: Dictionary = _mod_get_edible_uid_set(_player_goods)
    var _food_indices: Array = []  # 存储食物条目的索引
    var _food_total: int = 0
    for _i in range(_player_goods.size()):
        var _entry = _player_goods[_i]
        var _uid: String = _entry.get("item", {}).get("uid", "")
        if _edible_uids.has(_uid):
            _food_indices.append(_i)
            _food_total += int(_entry.get("count", 0))
    var _actual: int = min(_count, _food_total)
    if _actual <= 0:
        _mod_msg("无食物可放入", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_manage_food_dialog()
        return
    # 从玩家背包扣除食物 (从前到后扣)
    var _remaining: int = _actual
    var _to_add: Array = []  # 要加到粮库的食物
    while _remaining > 0 and not _food_indices.is_empty():
        var _idx: int = _food_indices[0]
        var _entry = _player_goods[_idx]
        var _count_in_entry: int = int(_entry.get("count", 0))
        if _count_in_entry <= _remaining:
            # 整条目转移
            _to_add.append(_entry.duplicate(true))
            _remaining -= _count_in_entry
            _player_goods.remove_at(_idx)
            _food_indices.remove_at(0)
            # 更新后续索引 (因为删除了一个元素, 后面的索引需要前移)
            for _j in range(_food_indices.size()):
                if _food_indices[_j] > _idx:
                    _food_indices[_j] -= 1
        else:
            # 部分转移: 拆分条目
            var _new_entry: Dictionary = _entry.duplicate(true)
            _new_entry["count"] = _remaining
            _to_add.append(_new_entry)
            _entry["count"] = _count_in_entry - _remaining
            _remaining = 0
    # 添加到粮库
    var _added_pts: int = 0
    for _food in _to_add:
        _added_pts += _mod_entry_food_points(_food)
        _mod_lumber_mill_food.append(_food)
    GoodsUtils.organize_goods(_player_goods)
    WSData.save_my_goods(_player_goods)
    # MOD v11: 消息带点数(与消耗/显示同口径)
    _mod_msg("放入" + str(_actual) + "份 · 粮库+" + _mod_format_points(_added_pts) + "点")
    print("[MapMod] 伐木场放入粮食: ", _actual, "份 ", _added_pts, "点")
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_show_manage_food_dialog()

# 执行取出全部粮食 (把粮库全部食物移回玩家背包, 清空粮库)
func _mod_lumber_mill_do_take_food() -> void:
    if _mod_lumber_mill_food.is_empty():
        _mod_msg("粮库是空的", 3.0, false)
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_manage_food_dialog()
        return
    var _player_goods: Array = WSData.get_player_goods()
    var _taken: int = 0
    var _taken_pts: int = _mod_get_edible_food_points(_mod_lumber_mill_food)  # MOD v11: 清空前记录点数
    for _food_entry in _mod_lumber_mill_food:
        var _uid: String = _food_entry.get("item", {}).get("uid", "")
        var _count: int = int(_food_entry.get("count", 0))
        if _count <= 0:
            continue
        # 在玩家背包中查找同类食物并合并, 找不到则新建条目
        var _found: bool = false
        for _goods_entry in _player_goods:
            if _goods_entry.get("item", {}).get("uid", "") == _uid:
                _goods_entry["count"] = int(_goods_entry.get("count", 0)) + _count
                _found = true
                break
        if not _found:
            _player_goods.append({"item": {"uid": _uid}, "count": _count})
        _taken += _count
    _mod_lumber_mill_food.clear()
    GoodsUtils.organize_goods(_player_goods)
    WSData.save_my_goods(_player_goods)
    _mod_msg("取出" + str(_taken) + "份(" + _mod_format_points(_taken_pts) + "点)")  # MOD v11: 带点数
    print("[MapMod] 伐木场取出粮食: ", _taken, "份 ", _taken_pts, "点")
    _mod_lumber_mill_dialogue_active = false
    _mod_lumber_mill_show_manage_food_dialog()

# 计算每日木材产量
# ===================== MOD v2: 伐木场经营限制系统 =====================
# 产出公式: min(基础产能 × 效率系数 × 天气系数 × 士气系数 × 工具有效率, 蓄积量)

# 获取天气对产出的影响系数 (晴1.1 / 雨0.5 / 暴雨0.3 / 台风0)
func _mod_lumber_mill_get_weather_modifier() -> float:
    # 台风停工
    if _mod_typhoon_active:
        return 0.0
    if is_instance_valid(weather_executor_node):
        var _w: int = int(weather_executor_node.current_weather)
        match _w:
            MWorldConstants.WEATHER_TYPE_ENUM.CLEAR:
                return 1.1  # 晴天 +10%
            MWorldConstants.WEATHER_TYPE_ENUM.SMALL_RAIN:
                return 0.5  # 雨天 -50%
            MWorldConstants.WEATHER_TYPE_ENUM.BIG_RAIN:
                return 0.3  # 暴雨 -70%
            _:
                return 1.0
    return 1.0

# 获取工人效率递减系数 (温和型: 1-50人100% / 51-100人85% / 101-200人65% / 201+人40%)
# 按分段加权平均计算
func _mod_lumber_mill_get_efficiency_modifier(_worker_count: int) -> float:
    if _worker_count <= 0:
        return 0.0
    var _total_eff: float = 0.0
    # 1-30人: 100% (小团队高效)
    var _tier1: int = min(_worker_count, 30)
    _total_eff += float(_tier1) * 1.0
    # 31-80人: 85% (开始有管理成本)
    if _worker_count > 30:
        var _tier2: int = min(_worker_count - 30, 50)
        _total_eff += float(_tier2) * 0.85
    # 81-150人: 70% (中等规模)
    if _worker_count > 80:
        var _tier3: int = min(_worker_count - 80, 70)
        _total_eff += float(_tier3) * 0.70
    # 151-220人: 55% (大型运营)
    if _worker_count > 150:
        var _tier4: int = min(_worker_count - 150, 70)
        _total_eff += float(_tier4) * 0.55
    # 221-300人: 40% (超大规模, 管理困难)
    if _worker_count > 220:
        var _tier5: int = _worker_count - 220
        _total_eff += float(_tier5) * 0.40
    return _total_eff / float(_worker_count)

# 消耗粮食并更新士气 (按食物 morale_impact 加权驱动士气变化)
# 返回: 实际消耗的份数 (若不足则消耗全部, 并标记缺粮)
func _mod_lumber_mill_consume_food_with_morale(_need: int) -> int:
    var _consumed: int = 0
    var _morale_weighted_sum: float = 0.0  # Σ(impact × count)
    var _morale_total_count: int = 0
    var _remaining: int = _need
    while _remaining > 0 and not _mod_lumber_mill_food.is_empty():
        var _entry = _mod_lumber_mill_food[0]
        var _count: int = int(_entry.get("count", 0))
        var _uid: String = str(_entry.get("item", {}).get("uid", ""))
        # 查食物的 morale_impact (默认10, 即中性)
        var _impact: float = 10.0
        var _food_part = null
        if GlobalBsPart.bs_part_dic != null:
            _food_part = GlobalBsPart.bs_part_dic.get(_uid, null)
        if _food_part != null:
            _impact = float(_food_part.get("morale_impact", 10))
        if _count <= _remaining:
            _remaining -= _count
            _consumed += _count
            _morale_weighted_sum += _impact * float(_count)
            _morale_total_count += _count
            _mod_lumber_mill_food.remove_at(0)
        else:
            _entry["count"] = _count - _remaining
            _consumed += _remaining
            _morale_weighted_sum += _impact * float(_remaining)
            _morale_total_count += _remaining
            _remaining = 0
    # 更新士气: 当日平均impact映射到士气变化
    # impact=10为中性, 每偏离1点士气变化0.5 (向上取整靠拢)
    if _morale_total_count > 0:
        var _avg_impact: float = _morale_weighted_sum / float(_morale_total_count)
        var _morale_delta: float = (_avg_impact - 10.0) * 0.5
        _mod_lumber_mill_morale = clampf(_mod_lumber_mill_morale + _morale_delta, 0.0, 100.0)
    # 缺粮: 士气-20
    if _consumed < _need:
        _mod_lumber_mill_morale = clampf(_mod_lumber_mill_morale - 20.0, 0.0, 100.0)
    return _consumed

# 计算每日木材产出 (含效率递减+天气+士气+工具系数, 不含蓄积限制)
func _mod_lumber_mill_calc_daily_wood() -> float:
    if _mod_lumber_mill_workers.is_empty():
        return 0.0
    # 1. 基础产能 (层次: 2星<俘虏<3星<4星<5星, 伐木场是中后期内容)
    # MOD v3: 向导占工人位但不生产, 跳过产能计算
    var _base_total: float = 0.0
    for _worker in _mod_lumber_mill_workers:
        if bool(_worker.get("is_guide", false)):
            continue  # 向导不砍树
        var _is_prisoner: bool = bool(_worker.get("is_prisoner", false))
        if _is_prisoner:
            _base_total += 0.8  # 俘虏0.8木/天 (比2星略强)
        else:
            var _star: int = _mod_worker_star(_worker)
            match _star:
                1: _base_total += 0.4  # 新手0.4木/天 (基本没用)
                2: _base_total += 0.6  # 普通0.6木/天 (小幅度收益)
                3: _base_total += 1.0  # 熟练1.0木/天 (比俘虏略强)
                4: _base_total += 1.5  # 老手1.5木/天 (比3星略强)
                5: _base_total += 2.0  # 大师2.0木/天 (伐木场最高效率)
                _: _base_total += 0.4
    # 2. 效率递减系数
    var _eff: float = _mod_lumber_mill_get_efficiency_modifier(_mod_lumber_mill_workers.size())
    # 3. 天气系数
    var _weather: float = _mod_lumber_mill_get_weather_modifier()
    # 4. 士气系数 (士气<30则产出-30%)
    var _morale_mod: float = 1.0 if _mod_lumber_mill_morale >= 30.0 else 0.7
    # 5. 工具有效率 (耐久/100, 统一管理)
    var _tool_mod: float = _mod_lumber_mill_tool_durability / 100.0
    # 综合 (含30%全体产出加成, 补偿额外军饷成本)
    var _produced: float = _base_total * _eff * _weather * _morale_mod * _tool_mod * 1.3
    return _produced  # 返回浮点, 不截断

# 计算每日粮食消耗【单位: 点】(原版行军消耗体系, 每人每天30点, 伐木场取2倍速率days=1.0)
# 俘虏消耗 = 士兵的0.5倍 (CAPTURE_FOOD_CONSUME_MULT=0.5)
# 存量判断请用 _mod_get_edible_food_points(), 勿用"份数"与本值直接比较(两套单位)
func _mod_lumber_mill_calc_daily_food() -> int:
    var _soldier_count: int = 0
    var _prisoner_count: int = 0
    for _worker in _mod_lumber_mill_workers:
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
        else:
            _soldier_count += 1
    # days=1.0 = 行军0.5的2倍消耗
    var _nop: int = _soldier_count + int(_prisoner_count * BSSoldierConfig.CAPTURE_FOOD_CONSUME_MULT)
    return int(_nop * 1.0 * FoodConfig.CONSUME_RATIO_CONFIG)

# 伐木场每日结算 (由每日信号调用)
func _mod_lumber_mill_daily_settlement() -> void:
    # MOD修复: 防重入保护 — 防止一天内多次结算导致工人被多次扣除逃跑/走失
    var _today: int = int(WSData.system_counter)
    if _mod_last_lm_settlement_day == _today:
        print("[MapMod] 伐木场今日已结算, 跳过重复调用 (day=", _today, ")")
        return
    _mod_last_lm_settlement_day = _today
    # MOD修复: 林木自然再生放在所有守卫之前, 每天必执行一次
    # 原BUG: 再生逻辑埋在结算末尾, 当"没有工人"或"未租用/已到期"时会提前return,
    #        导致伐木场闲置期间树林完全不恢复
    _mod_lumber_mill_regenerate_forest()
    # 0. 先处理租期到期 (必须在is_available守卫之前, 否则到期时直接return无法解散工人)
    if not _mod_lumber_mill_owned and _mod_lumber_mill_rent_end_day > 0.0:
        if WSData.system_counter >= _mod_lumber_mill_rent_end_day:
            print("[MapMod] 伐木场租期到期, 解散工人")
            _mod_lumber_mill_expire_rent()
            return
    if not _mod_lumber_mill_is_available():
        return
    if _mod_lumber_mill_workers.is_empty():
        return
    # 防御性检查: 移除与队伍/俘虏UID重复的工人 (防止存档数据异常导致队伍成员被当作工人处理)
    _mod_purge_duplicate_workers_daily(_mod_lumber_mill_workers, "伐木场")
    if _mod_lumber_mill_workers.is_empty():
        return
    print("[MapMod] 伐木场每日结算(v2): workers=", _mod_lumber_mill_workers.size(), " forest=", _mod_lumber_mill_forest_stock, " tool=", _mod_lumber_mill_tool_durability, " morale=", _mod_lumber_mill_morale)
    # 0.5 经营风口、趁势赶工、防停产与三段式托管日结
    var _lm_auto: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("lumber", {
        "owned": _mod_lumber_mill_owned,
        "capacity": _mod_lumber_mill_capacity,
        "workers_count": _mod_lumber_mill_workers.size(),
        "tool_durability": _mod_lumber_mill_tool_durability,
        "morale": _mod_lumber_mill_morale,
        "food_depleted": _mod_lumber_mill_food_depleted,
        "forest_stock": _mod_lumber_mill_forest_stock,
        "wood_stock": _mod_lumber_mill_wood,
    }, _today)
    if not bool(_lm_auto["processed"]):
        return
    var _lm_patches: Dictionary = _lm_auto.get("patches", {})
    if _lm_patches.has("tool_durability"):
        _mod_lumber_mill_tool_durability = float(_lm_patches["tool_durability"])
    if _lm_patches.has("wood_stock"):
        _mod_lumber_mill_wood = float(_lm_patches["wood_stock"])
    # 1. 工具耐久扣减 (全员-5 × 风口/赶工损耗倍率, 下限0)
    _mod_lumber_mill_tool_durability = clampf(_mod_lumber_mill_tool_durability - 5.0 * float(_lm_auto.get("tool_wear_mult", 1.0)), 0.0, 100.0)
    # 2. 消耗粮食 (原版行军消耗系统, 2倍速率; 士气按"当日实际吃掉"的品质计算)
    var _food_result: Dictionary = _mod_consume_food_by_marching_system(_mod_lumber_mill_food, _mod_lumber_mill_workers)
    var _food_depleted_today: bool = bool(_food_result.get("depleted", false))
    if _food_depleted_today:
        _mod_lumber_mill_food_depleted = true
        _mod_lumber_mill_morale = clampf(_mod_lumber_mill_morale - 20.0, 0.0, 100.0)
        print("[MapMod] 伐木场粮食耗尽! 士气大幅下降")
    else:
        _mod_lumber_mill_food_depleted = false
        _mod_lumber_mill_morale = clampf(_mod_lumber_mill_morale + float(_food_result.get("morale_delta", 0.0)), 0.0, 100.0)
    # 3. 计算产出 (含效率+天气+士气+工具系数 × 风口/赶工倍率) - 浮点累加, 不截断
    var _raw_produced: float = _mod_lumber_mill_calc_daily_wood() * float(_lm_auto.get("output_mult", 1.0))
    # 4. 受林木蓄积量限制
    var _actual_produced: float = min(_raw_produced, _mod_lumber_mill_forest_stock)
    if _actual_produced < 0.0:
        _actual_produced = 0.0
    # 5. 扣减蓄积量 (受风口保护倍率影响; 再生已在 _mod_lumber_mill_regenerate_forest 中按天单独处理)
    _mod_lumber_mill_forest_stock = clampf(_mod_lumber_mill_forest_stock - _actual_produced * float(_lm_auto.get("forest_drain_mult", 1.0)), 0.0, MOD_LUMBER_MILL_FOREST_MAX)
    # 6. 产出加入木材存量 (浮点累加, 取出时取整)
    _mod_lumber_mill_wood += _actual_produced
    print("[MapMod] 伐木场产出木材: raw=", _raw_produced, " actual=", _actual_produced, " (蓄积限制) 存量: ", _mod_lumber_mill_wood)
    # 7. 逃跑判定 (士气<30则逃跑率×1.5)
    _mod_lumber_mill_check_escape(_food_depleted_today)

# MOD修复: 计算当日林木恢复量
# 恢复量 = 当前蓄积×1%, 但至少为满量的1%(70), 保证蓄积被砍到0后仍能逐日长回
func _mod_lumber_mill_get_daily_forest_regen() -> float:
    return max(
        _mod_lumber_mill_forest_stock * MOD_LUMBER_MILL_FOREST_RECOVER_RATIO, 
        MOD_LUMBER_MILL_FOREST_REGEN_MIN
    )

# MOD修复: 林木每日自然再生 — 独立于工人/租期, 闲置时也会恢复
# 自带按天防重入: 该函数被放在每日链最前面(早于可能出错的mod逻辑), 可能一天内被调用多次
func _mod_lumber_mill_regenerate_forest() -> void:
    var _today: int = int(WSData.system_counter)
    if _mod_last_lm_regen_day == _today:
        return
    _mod_last_lm_regen_day = _today
    if _mod_lumber_mill_forest_stock >= MOD_LUMBER_MILL_FOREST_MAX:
        return
    _mod_lumber_mill_forest_stock = clampf(
        _mod_lumber_mill_forest_stock + _mod_lumber_mill_get_daily_forest_regen(), 
        0.0, MOD_LUMBER_MILL_FOREST_MAX
    )

# ===================== MOD v15: 镇压机制 (对称点数 + 按比例抵扣) =====================
# 星级点数表(士兵镇压值与俘虏被镇压值共用): 1星1/2星2/3星3/4星5/5星8
func _mod_intim_star_points(_star: int) -> int:
    match _star:
        2: return 2
        3: return 3
        4: return 5
        5: return 8
        _: return 1


# 计算伐木场当前镇压信息
# 返回: {"intimidation": 士兵总镇压值, "intim_effective": 有效镇压值(缺粮减半),
#        "prisoners": 被收服单位数, "ratio": 镇压比(有效镇压÷被镇压值, 钳0~1, 即抵扣比例),
#        "demand": 俘虏总被镇压值, "req_full": 满额线(=被镇压值),
#        "level": 配色用(2=满额 1=过半 0=低), "guides": 向导数}
# MOD v15: 逃跑率 = 基础率 × (1 - ratio), 镇压比即抵扣比例(7/10=70%)
func _mod_lumber_mill_get_intimidation_info(_food_depleted: bool = false) -> Dictionary:
    var _soldier_intim: int = 0
    var _prisoner_count: int = 0
    var _prisoner_demand: int = 0
    var _guide_count: int = 0
    for _worker in _mod_lumber_mill_workers:
        var _star: int = _mod_worker_star(_worker)
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
            _prisoner_demand += _mod_intim_star_points(_star)
            continue
        if bool(_worker.get("is_guide", false)):
            _guide_count += 1
        # 向导同样是战斗单位, 镇压值照常计算
        _soldier_intim += _mod_intim_star_points(_star)
    # 缺粮时士兵自顾不暇, 镇压效果减半
    var _intim_effective: float = float(_soldier_intim) * (0.5 if _food_depleted else 1.0)
    var _ratio: float = 0.0
    if _prisoner_demand > 0:
        _ratio = clampf(_intim_effective / float(_prisoner_demand), 0.0, 1.0)
    var _level: int = 0
    if _ratio >= MOD_LUMBER_MILL_INTIM_FULL:
        _level = 2  # 满额: 抵扣100%
    elif _ratio >= MOD_LUMBER_MILL_INTIM_STRONG:
        _level = 1  # 过半: 配色黄
    var _req_full: int = _prisoner_demand
    return {"intimidation": _soldier_intim, "intim_effective": _intim_effective, "prisoners": _prisoner_count, "ratio": _ratio, "demand": _prisoner_demand, "req_full": _req_full, "level": _level, "guides": _guide_count}


# MOD v15: 镇压按比例抵扣后的逃跑率 (逃跑率 = 基础率 × (1 - 镇压比))
# 例: 基础2%, 镇压7/10 → 0.02×0.3=0.6%; 镇压10/10 → 0(完全不逃)
func _mod_escape_rate_after_suppression(_base_rate: float, _suppress_ratio: float) -> float:
    return _base_rate * (1.0 - clampf(_suppress_ratio, 0.0, 1.0))


# MOD v10→v14: 镇压缺口折算成具体人头提示 (按3星兵=3点估算, 返回可直接拼接的括号文案)
# 例: 缺8点 → "(≈3名3星兵)"; 无缺口 → ""
# 目的: 玩家看到"还差7点"不用心算, 直接知道再派几名兵
func _mod_intim_soldier_hint(_need_points: int) -> String:
    if _need_points <= 0:
        return ""
    var _soldiers: int = ceili(float(_need_points) / 3.0)
    return "(≈" + str(_soldiers) + "名3星兵)"


# MOD v3→v10: 获取当前俘虏走失率 (引路覆盖率减免, 需求与总人数成正比)
# 需求向导数 = ceil(总人数÷20); 覆盖率 = 向导数÷需求数(钳0-1)
# 走失率 = 基础2%/天 × (1 - 0.95×覆盖率), 下限0.1%; 台风在此基础上×5 (上限10%)
# 仅作用于俘虏(被收服单位); 士兵走失会回队伍, 不受向导影响
func _mod_lumber_mill_get_lost_rate(_guide_count: int, _total_workers: int = 0) -> float:
    var _required: int = ceili(float(maxi(_total_workers, 1)) / float(MOD_LUMBER_MILL_GUIDE_COVER_PER))
    var _coverage: float = clampf(float(_guide_count) / float(_required), 0.0, 1.0)
    var _rate: float = clampf(0.02 * (1.0 - MOD_LUMBER_MILL_GUIDE_COVER_EFFECT * _coverage), MOD_LUMBER_MILL_LOST_RATE_FLOOR, 0.02)
    if _mod_typhoon_active:
        _rate = minf(_rate * 5.0, 0.10)
    return _rate


# 逃跑判定 + 走失判定
# 逃跑: 俘虏一直会逃(低概率), 缺粮时更容易逃; 士兵仅缺粮时才逃, 4/5星不逃
# MOD v14: 镇压机制(对称点数模型) — 镇压值≥被镇压值俘虏不敢逃, ≥一半逃-75%(缺粮时镇压值减半)
# MOD v10: 向导机制 — 引路覆盖率减免俘虏走失率(需求=ceil(总人数/20), 与总人数成正比; 士兵走失不受影响), 向导自身识路不会走失
# 走失: 人数>40时触发, 全兵种共用, 台风天概率增加
func _mod_lumber_mill_check_escape(_food_depleted: bool) -> void:
    var _escaped_count: int = 0
    var _lost_count: int = 0
    # MOD v3: 镇压信息 (缺粮时镇压值减半)
    var _intim: Dictionary = _mod_lumber_mill_get_intimidation_info(_food_depleted)
    # === 逃跑判定 ===
    var _i: int = _mod_lumber_mill_workers.size() - 1
    while _i >= 0:
        var _worker = _mod_lumber_mill_workers[_i]
        var _is_prisoner: bool = bool(_worker.get("is_prisoner", false))
        var _star: int = _mod_worker_star(_worker)
        var _escape_rate: float = 0.0
        if _is_prisoner:
            # 俘虏一直会逃(强制劳动), 基础2%
            _escape_rate = 0.02
            # 缺粮时更容易逃: 8% (翻4倍)
            if _food_depleted:
                _escape_rate = 0.08
            # MOD v15: 镇压按比例抵扣 — 逃跑率 = 基础率 × (1 - 镇压比); 7/10抵扣70%, 10/10完全不逃
            _escape_rate = _mod_escape_rate_after_suppression(_escape_rate, float(_intim.get("ratio", 0.0)))
        else:
            # 向导识路, 永不逃跑 (4/5星本就不逃, 此处显式跳过防御)
            if bool(_worker.get("is_guide", false)):
                _i -= 1
                continue
            # 士兵仅缺粮时才逃, 4/5星不逃
            if _food_depleted:
                match _star:
                    1: _escape_rate = 0.06  # 1星6%
                    2: _escape_rate = 0.04  # 2星4%
                    3: _escape_rate = 0.02  # 3星2%
                    4: _escape_rate = 0.0   # 4星不逃
                    5: _escape_rate = 0.0   # 5星不逃
                    _: _escape_rate = 0.06
        # 士气<30则逃跑率+50%
        if _mod_lumber_mill_morale < 30.0 and _escape_rate > 0.0:
            _escape_rate *= 1.5
        # 判定
        if randf() < _escape_rate:
            _escaped_count += 1
            if _is_prisoner:
                _mod_lumber_mill_workers.remove_at(_i)
                print("[MapMod] 伐木场俘虏逃跑: ", _worker.get("name", "未知"))
            else:
                _mod_lumber_mill_return_worker_to_player(_i)
                print("[MapMod] 伐木场士兵逃跑(缺粮,回队伍): ", _worker.get("name", "未知"))
        _i -= 1
    # === 走失判定 (人数>40时, 全兵种共用, 台风天增加) ===
    var _worker_count: int = _mod_lumber_mill_workers.size()
    if _worker_count > 40:
        # MOD v10: 向导机制 — 引路覆盖率减免俘虏走失率 (需求=ceil(总人数/20), 与总人数成正比; 士兵走失本就回队伍, 无实际损失)
        var _prisoner_lost_rate: float = _mod_lumber_mill_get_lost_rate(_intim.get("guides", 0), _worker_count)
        # 士兵走失率: 基础2%, 台风10% (不受向导影响)
        var _soldier_lost_rate: float = 0.10 if _mod_typhoon_active else 0.02
        # 士气<30则走失率+50%
        if _mod_lumber_mill_morale < 30.0:
            _prisoner_lost_rate *= 1.5
            _soldier_lost_rate *= 1.5
        if _intim.get("guides", 0) > 0:
            var _guide_req_st: int = ceili(float(_worker_count) / float(MOD_LUMBER_MILL_GUIDE_COVER_PER))
            var _guide_cov_st: float = clampf(float(_intim.get("guides", 0)) / float(maxi(_guide_req_st, 1)), 0.0, 1.0)
            print("[MapMod] 伐木场向导", _intim.get("guides", 0), "/", _guide_req_st, "名(引路覆盖", int(_guide_cov_st * 100.0), "%), 俘虏走失率: ", _prisoner_lost_rate * 100.0, "% (士兵走失率: ", _soldier_lost_rate * 100.0, "%)")
        var _j: int = _mod_lumber_mill_workers.size() - 1
        while _j >= 0:
            var _worker2 = _mod_lumber_mill_workers[_j]
            # MOD v3: 向导识路, 不会走失
            if bool(_worker2.get("is_guide", false)):
                _j -= 1
                continue
            var _is_prisoner2: bool = bool(_worker2.get("is_prisoner", false))
            # 俘虏用向导减免后的费率, 士兵用独立费率
            var _lost_rate: float = _prisoner_lost_rate if _is_prisoner2 else _soldier_lost_rate
            if randf() < _lost_rate:
                _lost_count += 1
                if _is_prisoner2:
                    _mod_lumber_mill_workers.remove_at(_j)
                    print("[MapMod] 伐木场俘虏走失: ", _worker2.get("name", "未知"))
                else:
                    _mod_lumber_mill_return_worker_to_player(_j)
                    print("[MapMod] 伐木场士兵走失(回队伍): ", _worker2.get("name", "未知"))
            _j -= 1
    # === 汇总消息 ===
    if _escaped_count > 0 and _lost_count > 0:
        _mod_msg("伐木场有" + str(_escaped_count) + "名工人逃跑, " + str(_lost_count) + "名工人走失", 3.0, false)
    elif _escaped_count > 0:
        _mod_msg("伐木场有" + str(_escaped_count) + "名工人逃跑", 3.0, false)
    elif _lost_count > 0:
        var _lost_msg: String = "伐木场有" + str(_lost_count) + "名工人走失"
        if _mod_typhoon_active:
            _lost_msg += "(台风天)"
        _mod_msg(_lost_msg, 3.0, false)
    if _escaped_count > 0 or _lost_count > 0:
        # 逃跑/走失后刷新队伍UI(士兵已回填)
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)

# MOD修复: 把粮库食物全部退回玩家背包 (租期到期共用, 伐木场/采矿场通用)
# _food_list: 粮库列表(格式同player_goods), 退回后清空
# 返回退回的食物总份数
func _mod_return_food_to_player(_food_list: Array) -> int:
    if _food_list.is_empty():
        return 0
    var _player_goods: Array = WSData.get_player_goods()
    var _taken: int = 0
    for _food_entry in _food_list:
        var _uid: String = _food_entry.get("item", {}).get("uid", "")
        var _count: int = int(_food_entry.get("count", 0))
        if _count <= 0:
            continue
        if GlobalBsPart.bs_part_dic.get(_uid, null) == null:
            continue
        var _found: bool = false
        for _goods_entry in _player_goods:
            if _goods_entry.get("item", {}).get("uid", "") == _uid:
                _goods_entry["count"] = int(_goods_entry.get("count", 0)) + _count
                _found = true
                break
        if not _found:
            _player_goods.append({"item": {"uid": _uid}, "count": _count})
        _taken += _count
    if _taken > 0:
        GoodsUtils.organize_goods(_player_goods)
        WSData.save_my_goods(_player_goods)
        _mod_msg_add_goods("粮食", _taken)
    _food_list.clear()
    return _taken

# MOD修复: 把浮点存量按取出规则结算成物品发放给玩家 (木材: 每N个出1稀有, 其余为普通)
# _stock: 浮点存量(只结算整数部分, 浮点余数由调用方保留); 返回实际发放的物品总数
func _mod_settle_goods_to_player(_normal_uid: String, _rare_uid: String, _stock: float, _rare_per: int) -> int:
    var _stock_int: int = int(_stock)
    if _stock_int <= 0:
        return 0
    var _rare: int = 0
    if _rare_per > 0:
        _rare = _stock_int / _rare_per
    var _normal: int = _stock_int - _rare
    if _normal <= 0 and _rare <= 0:
        return 0
    var _goods_list: Array = []
    if _normal > 0 and GlobalBsPart.bs_part_dic.get(_normal_uid, null) != null:
        _goods_list.append({"item": {"uid": _normal_uid}, "count": _normal})
    if _rare > 0 and GlobalBsPart.bs_part_dic.get(_rare_uid, null) != null:
        _goods_list.append({"item": {"uid": _rare_uid}, "count": _rare})
    if _goods_list.is_empty():
        return 0
    var _player_goods: Array = WSData.get_player_goods()
    var _total: int = 0
    for _new_item in _goods_list:
        var _found: bool = false
        for _goods_json in _player_goods:
            if _goods_json.get("item", {}).get("uid", "") == _new_item["item"]["uid"]:
                _goods_json["count"] = int(_goods_json.get("count", 0)) + _new_item["count"]
                _found = true
                break
        if not _found:
            _player_goods.append(_new_item)
        _total += int(_new_item["count"])
    if _total > 0:
        GoodsUtils.organize_goods(_player_goods)
        WSData.save_my_goods(_player_goods)
    return _total

# 租期到期: 解散所有工人
# MOD修复: 到期不再吞物品 — 粮库食物退回背包, 木材存量结算给玩家(取出规则同"取出木材")
# MOD修复: 批量回填(士兵一次入队/俘虏一次入capture) — 旧版逐人回填, 300人满员到期时会
#          触发300次UI刷新+300条消息(卡顿+刷屏); 现在只刷新一次UI, 只发一条汇总
func _mod_lumber_mill_expire_rent() -> void:
    var _soldier_list: Array = []
    var _capture: Array = WSData.get_capture()
    var _prisoner_back: int = 0
    for _worker in _mod_lumber_mill_workers:
        if not (_worker is Dictionary):
            continue
        if bool(_worker.get("is_prisoner", false)):
            _worker.erase("is_prisoner")
            _capture.append(_worker)
            _prisoner_back += 1
        else:
            _worker.erase("is_prisoner")
            _worker.erase("is_guide")
            _soldier_list.append(_worker)
    _mod_lumber_mill_workers.clear()
    if _prisoner_back > 0:
        WSData.update_capture(_capture)
    if not _soldier_list.is_empty():
        if is_instance_valid(player_team_node):
            player_team_node.add_soldier(_soldier_list)
        else:
            _mod_add_soldier_to_persistent(_soldier_list)
    # MOD修复: 粮库食物退回背包(此前留在场内且面板已锁死取不出, 玩家视角=物品消失)
    var _food_back: int = _mod_return_food_to_player(_mod_lumber_mill_food)
    # MOD修复: 木材存量结算给玩家(每40木出1稀有, 与取出木材同规则)
    var _wood_back: int = _mod_settle_goods_to_player("commodity_0013", "commodity_0014", _mod_lumber_mill_wood, 40)
    if _wood_back > 0:
        _mod_lumber_mill_wood = maxf(_mod_lumber_mill_wood - float(_wood_back), 0.0)
        _mod_msg_add_goods("木材", _wood_back)
    _mod_lumber_mill_capacity = 0
    _mod_lumber_mill_rent_end_day = -1.0
    var _msg: String = "伐木场租期已到,工人已解散"
    if not _soldier_list.is_empty() or _prisoner_back > 0:
        _msg += "(" + str(_soldier_list.size()) + "名士兵归队"
        if _prisoner_back > 0:
            _msg += ", " + str(_prisoner_back) + "名俘虏收回"
        _msg += ")"
    if _food_back > 0:
        _msg += "\n粮库食物" + str(_food_back) + "份已退回背包"
    if _wood_back > 0:
        _msg += "\n木材" + str(_wood_back) + "个已入背包"
    _mod_msg(_msg, 5.0, false)
    print("[MapMod] 伐木场租期到期: 士兵=", _soldier_list.size(), " 俘虏=", _prisoner_back, " 退回食物=", _food_back, " 结算木材=", _wood_back)
    # 到期后刷新队伍UI(士兵已回填)
    if is_instance_valid(player_team_node):
        player_team_node.refresh_team_info(false)

# 处理伐木场对话结束 (由_on_dialogue_interface_finish调用)
func _mod_lumber_mill_handle_dialogue_finish() -> void:
    var _oname: String = dialogue_interface_node.last_selected_oname
    print("[MapMod][伐木场] 对话结束路由: oname=", _oname)
    if is_instance_valid(special_build_interface_node) and special_build_interface_node.visible:
        special_build_interface_node.unchoose_charactar_card()
    # 入口选项
    if _oname == "租用伐木场":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_rent_dialog()
        return
    if _oname == "购买伐木场":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_buy_dialog()
        return
    if _oname == "了解伐木场":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_tutorial_dialog()
        return
    if _oname == "管理工人":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_manage_workers_dialog()
        return
    if _oname == "管理粮库":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_manage_food_dialog()
        return
    if _oname == "取出木材":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_take_wood()
        return
    if _oname == "补给工具":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_supply_tools_dialog()
        return
    if _oname == "查看状态":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_status_dialog()
        return
    # 租用选项
    if _oname == "租用1天(2000金币)":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_rent(1, 2000, 30)
        return
    if _oname == "租用7天(18000金币)":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_rent(7, 18000, 80)
        return
    if _oname == "租用30天(80000金币)":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_rent(30, 80000, 150)
        return
    if _oname == "租用90天(180000金币)":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_rent(90, 180000, 220)
        return
    if _oname == "确认购买(90万金币)":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_buy()
        return
    # 补给工具确认
    if _oname == "确认补给工具(50金/把)":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_supply_tools()
        return
    # 工人管理子菜单路由
    if _oname == "派士兵工作":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_send_soldier_dialog()
        return
    if _oname == "派俘虏工作":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_send_prisoner_dialog()
        return
    if _oname == "召回全部士兵":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_recall_soldiers()
        return
    if _oname == "召回全部俘虏":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_recall_prisoners()
        return
    # MOD v3: 向导管理路由
    if _oname == "指派向导":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_guide_dialog()
        return
    if _oname == "指派5名向导":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_assign_guides(5)
        return
    if _oname == "指派10名向导":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_assign_guides(10)
        return
    if _oname.begins_with("指派全部可指派"):
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_assign_guides(99999)  # 大数, 由 min() 在内部收敛
        return
    if _oname == "召回全部向导":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_recall_guides()
        return
    # 粮库管理子菜单路由
    if _oname == "放入粮食":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_show_put_food_dialog()
        return
    if _oname == "取出全部粮食":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_take_food()
        return
    # 派士兵数量选择路由 (固定数量用精确匹配, 全部用 begins_with 处理动态后缀)
    if _oname == "派10名士兵":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_send_soldiers(10)
        return
    if _oname == "派50名士兵":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_send_soldiers(50)
        return
    if _oname == "派100名士兵":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_send_soldiers(100)
        return
    if _oname.begins_with("派全部士兵"):
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_send_soldiers(99999)  # 大数, 由 min() 在内部收敛
        return
    # 派俘虏数量选择路由
    if _oname == "派10名俘虏":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_send_prisoners(10)
        return
    if _oname == "派50名俘虏":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_send_prisoners(50)
        return
    if _oname.begins_with("派全部俘虏"):
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_send_prisoners(99999)  # 大数, 由 min() 在内部收敛
        return
    # 放入粮食数量选择路由 (MOD v11: 选项名带点数后缀, 用前缀匹配)
    if _oname.begins_with("放入50份"):
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_put_food(50)
        return
    if _oname.begins_with("放入100份"):
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_put_food(100)
        return
    if _oname.begins_with("放入500份"):
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_put_food(500)
        return
    # MOD v11: 智能放入 — 补足到目标天数(份数在显示时已算好, 重新按当前状态计算)
    if _oname.begins_with("放入够"):
        _mod_lumber_mill_dialogue_active = false
        var _days_target: int = _oname.split("够")[1].split("天")[0].to_int()
        if _days_target <= 0:
            _days_target = 30
        var _daily_rt: int = _mod_lumber_mill_calc_daily_food()
        if _daily_rt <= 0:
            _mod_msg("无工人不消耗粮食, 无需放入", 3.0, false)
        else:
            var _need_rt: int = maxi(_daily_rt * _days_target - _mod_get_edible_food_points(_mod_lumber_mill_food), 0)
            if _need_rt <= 0:
                _mod_msg("存粮已够" + str(_days_target) + "天, 无需放入")
            else:
                var _bag_pts_rt: int = _mod_get_edible_food_points(WSData.get_player_goods())
                var _bag_cnt_rt: int = _mod_lumber_mill_count_player_food()
                if _bag_pts_rt <= 0 or _bag_cnt_rt <= 0:
                    _mod_msg("背包无可食用粮食", 3.0, false)
                else:
                    var _avg_rt: float = float(_bag_pts_rt) / float(_bag_cnt_rt)
                    _mod_lumber_mill_do_put_food(ceili(_need_rt / maxf(_avg_rt, 1.0)))
        return
    if _oname.begins_with("放入全部粮食"):
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_do_put_food(99999)  # 大数, 由 min() 在内部收敛
        return
    # 返回管理子菜单 (根据上下文回到工人管理或粮库管理)
    if _oname == "返回管理":
        _mod_lumber_mill_dialogue_active = false
        if _mod_lumber_mill_manage_context == "food":
            _mod_lumber_mill_show_manage_food_dialog()
        else:
            _mod_lumber_mill_show_manage_workers_dialog()
        return
    # 告辞/返回 → 回入口或关闭
    if _oname == "告辞":
        _mod_lumber_mill_dialogue_active = false
        # 关闭伐木场面板(不再用原版底板)
        if mod_lumber_mill_interface_node != null and is_instance_valid(mod_lumber_mill_interface_node):
            mod_lumber_mill_interface_node.hide_interface()
        return
    if _oname == "返回" or _oname == "返回主菜单":
        _mod_lumber_mill_dialogue_active = false
        _mod_lumber_mill_return_to_main()
        return
    _mod_lumber_mill_dialogue_active = false


# ===================== 采矿场 (Mine) =====================
const MINE_POS = Vector2(3520, 5710)
var _mine_node: Node2D = null
var _mine_select_effect: Sprite2D = null
var _mine_area: Area2D = null
var _mine_click_start_pos: Vector2 = Vector2.ZERO
var _mine_click_duration: int = 0
var _mine_is_clicking: bool = false
var _mine_pending: bool = false

func _place_mine() -> void:
    var obj_root = get_node_or_null("ObjectRoot/MapObjectRoot")
    if not obj_root:
        print("[MapMod] MapObjectRoot不存在, 无法放置采矿场")
        return

    var existing = obj_root.get_node_or_null("MineBuilding")
    if existing:
        existing.free()

    var tex = _load_map_tex("localtion/specialLocation/special_location_0006.png")
    if not tex:
        print("[MapMod] 采矿场贴图加载失败")
        return

    # 黄色选中光圈纹理
    var circle_size = 160
    var img = Image.create(circle_size, circle_size, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var circle_center = circle_size / 2.0
    var circle_radius = circle_size / 2.0 - 4
    for angle in range(0, 360, 5):
        var rad = deg_to_rad(angle)
        for r in range(int(circle_radius - 3), int(circle_radius + 1)):
            var px = int(circle_center + cos(rad) * r)
            var py = int(circle_center + sin(rad) * r)
            if px >= 0 and px < circle_size and py >= 0 and py < circle_size:
                img.set_pixel(px, py, Color(1, 0.9, 0, 0.9))
    var circle_tex = ImageTexture.create_from_image(img)

    # 建筑节点
    _mine_node = Node2D.new()
    _mine_node.name = "MineBuilding"
    _mine_node.position = MINE_POS
    _mine_node.z_index = 10
    obj_root.add_child(_mine_node)

    # 贴图 (与砍木场一致 scale=0.6)
    var mine_sprite = Sprite2D.new()
    mine_sprite.name = "Base"
    mine_sprite.texture = tex
    mine_sprite.scale = Vector2(0.6, 0.6)
    _mine_node.add_child(mine_sprite)

    # 黄色选中光圈
    _mine_select_effect = Sprite2D.new()
    _mine_select_effect.name = "SelectEffect"
    _mine_select_effect.scale = Vector2(0.8, 0.8)
    _mine_select_effect.z_index = 11
    _mine_select_effect.visible = false
    _mine_select_effect.texture = circle_tex
    _mine_node.add_child(_mine_select_effect)

    # 可交互Area2D
    _mine_area = Area2D.new()
    _mine_area.name = "MineClickArea"
    _mine_area.position = MINE_POS
    _mine_area.z_index = 10
    _mine_area.collision_layer = 2048
    _mine_area.collision_mask = 0
    _mine_area.input_pickable = true
    obj_root.add_child(_mine_area)

    var col_shape = CircleShape2D.new()
    col_shape.radius = 80.0
    var col_node = CollisionShape2D.new()
    col_node.shape = col_shape
    _mine_area.add_child(col_node)

    _mine_area.input_event.connect(_on_mine_input_event)

    # 采矿场物理碰撞体 (与港口/砍木场一致)
    var map_root_mn = get_node_or_null("MapRoot")
    if map_root_mn:
        var mine_body = StaticBody2D.new()
        mine_body.name = "MinePhysicsBody"
        mine_body.position = MINE_POS
        mine_body.collision_layer = 4096
        mine_body.collision_mask = 0
        map_root_mn.add_child(mine_body)
        var mine_body_col = CollisionShape2D.new()
        var mine_body_shape = CircleShape2D.new()
        mine_body_shape.radius = 50.0
        mine_body_col.shape = mine_body_shape
        mine_body.add_child(mine_body_col)

    print("[MapMod] 采矿场放置完成 at ", MINE_POS)

func _on_mine_input_event(_viewport, event, _shape_idx):
    if event is InputEventScreenTouch:
        if event.pressed:
            _mine_is_clicking = true
            _mine_click_start_pos = event.position
            _mine_click_duration = 0
        else:
            if _mine_is_clicking:
                var dist = (event.position - _mine_click_start_pos).length_squared()
                if dist < MobileConfig.CLICK_DISTANCE_MAX_SQUARE and _mine_click_duration < MobileConfig.CLICK_TOUCH_DURATION_COUNTER:
                    _on_mine_clicked()
            _mine_is_clicking = false
    elif event is InputEventMouseButton:
        if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _on_mine_clicked()

func _on_mine_clicked():
    GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.CLICK_LEFT)
    _cancel_choose_location()
    _cancel_choose_team()
    if _mine_select_effect:
        _mine_select_effect.visible = true
    _click_effect(MINE_POS)
    _mine_pending = true
    _player_move(MINE_POS)
    print("[MapMod] 采矿场选中")

func _hide_mine_select():
    if _mine_select_effect and is_instance_valid(_mine_select_effect):
        _mine_select_effect.visible = false

func _check_mine_arrival():
    if _mine_pending and is_instance_valid(player_team_node):
        var dist = player_team_node.global_position.distance_to(MINE_POS)
        if dist < 100:
            _mine_pending = false
            _hide_mine_select()
            _start_port_collision_immunity()
            _open_mine_interface()

func _open_mine_interface():
    # MOD: 用独立面板界面(类似伐木场), 而非原版黑色界面
    if mod_mine_interface_node == null:
        var _script = load("res://gd/game/mwBuild/specialBuild/ModMineInterface.gd")
        if _script == null:
            _mod_msg("采矿场面板加载失败(MOD文件缺失)", 3.0, false)
            print("[MapMod] WARNING: ModMineInterface.gd 加载失败")
            return
        mod_mine_interface_node = Control.new()
        mod_mine_interface_node.set_script(_script)
        mod_mine_interface_node.connect("close_page_sign", _on_mod_mine_panel_close)
        mod_mine_interface_node.connect("manage_workers_sign", _on_mod_mine_panel_manage_workers)
        mod_mine_interface_node.connect("manage_food_sign", _on_mod_mine_panel_manage_food)
        # MOD v8: 滑动条确认取出(替换旧 take_ore_sign 整取按钮)
        mod_mine_interface_node.connect("take_ore_confirm_sign", _on_mod_mine_panel_take_ore_confirm)
        mod_mine_interface_node.connect("supply_tools_sign", _on_mod_mine_panel_supply_tools)
        mod_mine_interface_node.connect("deepen_mine_sign", _on_mod_mine_panel_deepen_mine)
        mod_mine_interface_node.connect("drain_water_sign", _on_mod_mine_panel_drain_water)
        mod_mine_interface_node.connect("supply_timber_sign", _on_mod_mine_panel_supply_timber)
        mod_mine_interface_node.connect("talk_manager_sign", _on_mod_mine_panel_talk_manager)
        mod_mine_interface_node.connect("sprint_requested", _mod_facility_on_sprint.bind("mine"))
        mod_mine_interface_node.connect("quick_sell_requested", _mod_facility_on_quick_sell.bind("mine"))
        mod_mine_interface_node.connect("auto_mode_changed", _mod_facility_on_mode_changed.bind("mine"))
        mod_mine_interface_node.connect("reserve_toggle_requested", _mod_facility_on_reserve_toggled.bind("mine"))
        canvas_layer_node.add_child(mod_mine_interface_node)
        mod_mine_interface_node.visibility_changed.connect(_sync_management_hud)
    mod_mine_interface_node.show_interface()
    _mod_mine_refresh_panel()
    print("[MapMod] 采矿场界面已打开")


# 采矿场面板按钮回调
func _on_mod_mine_panel_close() -> void:
    if mod_mine_interface_node:
        mod_mine_interface_node.hide_interface()

func _on_mod_mine_panel_manage_workers() -> void:
    if mod_mine_interface_node:
        mod_mine_interface_node.hide_interface()
    _mod_mine_show_manage_workers_dialog()

func _on_mod_mine_panel_manage_food() -> void:
    if mod_mine_interface_node:
        mod_mine_interface_node.hide_interface()
    _mod_mine_show_manage_food_dialog()

# MOD v8: 面板滑动条确认取出 -> 按比例取出, 不隐藏面板(取出后自动刷新, 直接看到新存量)
func _on_mod_mine_panel_take_ore_confirm(_ratio: float) -> void:
    print("[MapMod][采矿场] 面板滑动条取出矿石: ratio=", _ratio)
    _mod_mine_take_ore(clampf(_ratio, 0.0, 1.0))

func _on_mod_mine_panel_supply_tools() -> void:
    if mod_mine_interface_node:
        mod_mine_interface_node.hide_interface()
    _mod_mine_show_supply_tools_dialog()

func _on_mod_mine_panel_deepen_mine() -> void:
    if mod_mine_interface_node:
        mod_mine_interface_node.hide_interface()
    _mod_mine_show_deepen_dialog()

func _on_mod_mine_panel_drain_water() -> void:
    if mod_mine_interface_node:
        mod_mine_interface_node.hide_interface()
    _mod_mine_show_drain_dialog()

func _on_mod_mine_panel_supply_timber() -> void:
    if mod_mine_interface_node:
        mod_mine_interface_node.hide_interface()
    _mod_mine_show_timber_dialog()

func _on_mod_mine_panel_talk_manager() -> void:
    print("[MapMod][采矿场] 面板按钮: 与管理员对话")
    if mod_mine_interface_node:
        mod_mine_interface_node.hide_interface()
    _mod_mine_show_manager_dialog()

func _create_stone_icon() -> ImageTexture:
    var s = 32
    var img = Image.create(s, s, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    # 三块灰色石头
    var c_light = Color(0.75, 0.75, 0.75, 1.0)
    var c_mid = Color(0.55, 0.55, 0.55, 1.0)
    var c_dark = Color(0.35, 0.35, 0.35, 1.0)
    var c_outline = Color(0.2, 0.2, 0.2, 1.0)
    # 石头1 (左下, 大)
    for x in range(4, 18):
        for y in range(14, 28):
            var dx = x - 11
            var dy = y - 21
            if dx * dx + dy * dy <= 49:
                if dy < -3:
                    img.set_pixel(x, y, c_light)
                elif dy < 2:
                    img.set_pixel(x, y, c_mid)
                else:
                    img.set_pixel(x, y, c_dark)
    # 石头1轮廓
    for x in range(4, 18):
        for y in range(14, 28):
            if img.get_pixel(x, y).a > 0:
                if x == 4 or x == 17 or y == 14 or y == 27:
                    img.set_pixel(x, y, c_outline)
    # 石头2 (右上, 中)
    for x in range(16, 28):
        for y in range(4, 16):
            var dx = x - 22
            var dy = y - 10
            if dx * dx + dy * dy <= 25:
                if dy < -2:
                    img.set_pixel(x, y, c_light)
                elif dy < 1:
                    img.set_pixel(x, y, c_mid)
                else:
                    img.set_pixel(x, y, c_dark)
    for x in range(16, 28):
        for y in range(4, 16):
            if img.get_pixel(x, y).a > 0:
                if x == 16 or x == 27 or y == 4 or y == 15:
                    img.set_pixel(x, y, c_outline)
    # 石头3 (右下, 小)
    for x in range(20, 29):
        for y in range(18, 27):
            var dx = x - 24
            var dy = y - 22
            if dx * dx + dy * dy <= 16:
                if dy < -1:
                    img.set_pixel(x, y, c_light)
                else:
                    img.set_pixel(x, y, c_mid)
    for x in range(20, 29):
        for y in range(18, 27):
            if img.get_pixel(x, y).a > 0:
                if x == 20 or x == 28 or y == 18 or y == 26:
                    img.set_pixel(x, y, c_outline)
    return ImageTexture.create_from_image(img)


# ==================== MOD: 采矿场经营系统 ====================
# 仿照伐木场实现, 差异化: 4种矿石产出/矿井深度/矿难/积水/木材支撑

# 刷新采矿场面板(结构化数据: 警告置顶/关键数值/进度条/状态胶囊, 由ModMineInterface分层渲染)
func _mod_mine_refresh_panel() -> void:
    if mod_mine_interface_node == null or not is_instance_valid(mod_mine_interface_node):
        return
    if not _mod_mine_is_available():
        mod_mine_interface_node.update_status({
            "idle": true,
            "idle_hint": "采矿场空闲\n可租用(1500金/天起)\n或购买(150万金币永久拥有)",
        }, "")
        return
    # ---- 工人构成 ----
    var _soldier_count: int = 0
    var _prisoner_count: int = 0
    for _worker in _mod_mine_workers:
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
        else:
            _soldier_count += 1
    var _copper: int = int(_mod_mine_ore_stock.get("copper", 0.0))
    var _iron: int = int(_mod_mine_ore_stock.get("iron", 0.0))
    var _silver: int = int(_mod_mine_ore_stock.get("silver", 0.0))
    # ---- 警告(置顶, 带行动提示) ----
    var _warnings: Array = []
    if _mod_mine_workers.is_empty():
        _warnings.append("还没开工。先点「管理工人」派人，再到「管理粮库」存粮。")
    if _mod_mine_water_level >= 80.0:
        _warnings.append("积水严重已停工! → 点「排水」")
    elif _mod_mine_water_level >= 60.0:
        _warnings.append("积水较高 → 建议点「排水」")
    if _mod_mine_timber_support < 20.0:
        _warnings.append("支撑不足,矿难风险大增 → 点「补充支撑木」")
    if _mod_mine_tool_durability <= 0.0:
        # MOD修复: 耐久0时tool_mod=0, 产出直接归零(并非减半), 文案与伐木场统一
        _warnings.append("工具已损坏,工人无法产出 → 点「补给工具」")
    elif _mod_mine_tool_durability < 20.0:
        _warnings.append("工具耐久低 → 建议点「补给工具」")
    if _mod_mine_food_depleted:
        _warnings.append("粮食耗尽,工人会逃跑 → 点「管理粮库」")
    else:
        # MOD: 存量按点数口径判断(游戏真实消耗单位), "份"是堆叠数不能直接与点数比
        var _daily_food_chk: int = _mod_mine_calc_daily_food()
        if _daily_food_chk > 0 and _mod_get_edible_food_points(_mod_mine_food) < _daily_food_chk * 3:
            _warnings.append("存粮不足3天 → 点「管理粮库」")
    if _mod_mine_morale < 30.0:
        _warnings.append("士气低落!产出-30%,意外+50%")
    if not _mod_mine_owned:
        var _rent_chk: int = int(_mod_mine_rent_end_day - WSData.system_counter)
        if _rent_chk <= 3:
            _warnings.append("租期仅剩" + str(_rent_chk) + "天!到期工人解散 → 点「找管事」")
    # ---- 关键数值(2列) ----
    var _daily_food: int = _mod_mine_calc_daily_food()  # 点/天(每人30点)
    var _food_pts: int = _mod_get_edible_food_points(_mod_mine_food)  # 点数(真实存量)
    var _food_days: int = 99999
    if _daily_food > 0:
        _food_days = int(_food_pts / _daily_food)
    var _stats: Array = [
        {"k": "工人", "v": str(_mod_mine_workers.size()) + "/" + str(_mod_mine_capacity), "c": "white"},
        {"k": "构成", "v": "兵" + str(_soldier_count) + " · 俘" + str(_prisoner_count), "c": "dim"},
        {"k": "矿石存量", "v": "铜" + str(_copper) + " · 铁" + str(_iron) + " · 银" + str(_silver), "c": "white"},
        {"k": "矿井深度", "v": str(_mod_mine_depth) + "层", "c": "dim"},
    ]
    # MOD v11: 粮库按点数显示(消耗单位), 不再用"份"(份是堆叠数, 与消耗不同口径)
    var _mine_food_pts_txt: String = _mod_format_points(_food_pts) + "点"
    if _food_days >= 9999:
        _stats.append({"k": "粮库", "v": _mine_food_pts_txt, "c": "dim"})
    elif _food_days <= 2:
        _stats.append({"k": "粮库", "v": _mine_food_pts_txt + " · 够" + str(_food_days) + "天", "c": "red"})
    else:
        _stats.append({"k": "粮库", "v": _mine_food_pts_txt + " · 够" + str(_food_days) + "天", "c": "white"})
    if _mod_mine_owned:
        _stats.append({"k": "产权", "v": "永久拥有", "c": "blue"})
    else:
        var _days_left: int = int(_mod_mine_rent_end_day - WSData.system_counter)
        var _rent_c: String = "red" if _days_left <= 3 else "white"
        _stats.append({"k": "租期剩余", "v": str(_days_left) + "天", "c": _rent_c})
    # ---- 进度条 ----
    var _bars: Array = [
        {"label": "本层矿量", "value": _mod_mine_vein_stock, "max": 5000.0, "text": str(int(_mod_mine_vein_stock)) + "/5000 · 挖完可加深"},
        {"label": "工具耐久", "value": _mod_mine_tool_durability, "max": 100.0, "text": str(int(_mod_mine_tool_durability)) + "/100"},
        {"label": "士气", "value": _mod_mine_morale, "max": 100.0, "text": str(int(_mod_mine_morale)) + "/100"},
        {"label": "木材支撑", "value": _mod_mine_timber_support, "max": 100.0, "text": str(int(_mod_mine_timber_support)) + "/100"},
        {"label": "积水", "value": _mod_mine_water_level, "max": 100.0, "text": str(int(_mod_mine_water_level)) + "/100", "bad_high": true},
    ]
    # ---- 状态胶囊 ----
    # MOD v11→v15: 镇压胶囊(按比例抵扣, 与伐木场滑条同口径), 玩家不用心算
    var _intim: Dictionary = _mod_mine_get_intimidation_info(_mod_mine_food_depleted)
    var _chips: Array = [{"text": "地下作业·不受天气", "c": "dim"}]
    if int(_intim.get("prisoners", 0)) <= 0:
        _chips.append({"text": "无俘虏·镇压不生效", "c": "dim"})
    else:
        var _m_eff: int = int(_intim.get("intim_effective", 0))
        var _m_full: int = int(_intim.get("req_full", 0))
        var _m_ratio: float = float(_intim.get("ratio", 0.0))
        var _m_food_tag: String = "[缺粮减半]" if _mod_mine_food_depleted else ""
        if _m_ratio >= 1.0:
            _chips.append({"text": "镇压" + str(_m_eff) + "/" + str(_m_full) + "·满额 俘不逃" + _m_food_tag, "c": "green"})
        else:
            var _m_need: int = maxi(_m_full - _m_eff, 0)
            _chips.append({"text": "镇压" + str(_m_eff) + "/" + str(_m_full) + "·抵扣" + str(int(_m_ratio * 100.0)) + "% 差" + str(_m_need) + "点" + _mod_intim_soldier_hint(_m_need) + _m_food_tag, "c": "yellow" if _m_ratio >= 0.5 else "red"})
    # ---- MOD v8: 只读滑条(镇压值/防逃跑, 与伐木场同口径同文案) ----
    # 镇压值: 滑条值=当前有效镇压值(缺粮减半), 满值=俘虏总被镇压值, 镇压比即逃跑率抵扣比例
    var _intim_lvl_m: int = int(_intim.get("level", 0))
    var _m_pris: int = int(_intim.get("prisoners", 0))
    var _m_eff_v8: int = int(_intim.get("intim_effective", 0))
    var _m_full_v8: int = int(_intim.get("req_full", 0))
    var _m_ratio_v8: float = float(_intim.get("ratio", 0.0))
    var _intim_c_m: String = "red"
    var _intim_text_m: String = "无俘虏"
    if _m_pris <= 0:
        _intim_c_m = "dim"
    elif _m_ratio_v8 >= 1.0:
        _intim_c_m = "green"
        _intim_text_m = "镇压" + str(_m_eff_v8) + "/" + str(_m_full_v8) + " 满额 · 俘虏不逃"
    else:
        _intim_c_m = "yellow" if _intim_lvl_m == 1 else "red"
        var _m_need_v8: int = maxi(_m_full_v8 - _m_eff_v8, 0)
        _intim_text_m = "镇压" + str(_m_eff_v8) + "/" + str(_m_full_v8) + " · 抵扣" + str(int(_m_ratio_v8 * 100.0)) + "%逃跑 · 差" + str(_m_need_v8) + "点" + _mod_intim_soldier_hint(_m_need_v8)
    if _m_pris > 0 and _mod_mine_food_depleted:
        _intim_text_m += " [缺粮镇压减半]"
    # 防逃跑安全度: 按俘虏逃跑日损率推导(地下无走失通道, 仅逃跑一条)
    # 逃跑: 基础2%/缺粮8%, 镇压按比例抵扣(逃跑率=基础×(1-镇压比)), 士气<30再×1.5
    # 最坏日损率 = 8%×1.5 = 12%; 安全度 = (12% - 当前日损率) / 12% × 100
    var _risk_m: float = 0.08 if _mod_mine_food_depleted else 0.02
    if _m_pris <= 0:
        _risk_m = 0.0
    else:
        _risk_m = _mod_escape_rate_after_suppression(_risk_m, _m_ratio_v8)
    if _mod_mine_morale < 30.0 and _risk_m > 0.0:
        _risk_m *= 1.5
    _risk_m = clampf(_risk_m, 0.0, 0.12)
    var _safety_m: float = (0.12 - _risk_m) / 0.12 * 100.0
    var _safety_text_m: String = "无俘虏 · 无逃跑风险"
    if _m_pris > 0:
        _safety_text_m = "俘虏日逃跑率" + "%.1f" % (_risk_m * 100.0) + "% · 安全度" + str(int(_safety_m)) + "%"
    var _sliders_m: Array = [
        {"label": "镇压值", "value": (_m_eff_v8 if _m_pris > 0 else 0.0), "max": maxf(float(_m_full_v8), 1.0), "text": _intim_text_m, "c": _intim_c_m},
        {"label": "防逃跑", "value": _safety_m, "max": 100.0, "text": _safety_text_m},
    ]
    # ---- 详情小字 ----
    var _detail: String = "浅层产铜为主 · 深层产银为主 · 每层5000挖完不恢复"
    _detail += "\n日耗粮" + _mod_format_points(_daily_food) + "点 · 支撑满100可大幅降低矿难风险"
    _detail += "\n防逃：镇压值达到需求的一半，逃跑几率减半。达到全部需求就不会逃跑，缺粮时镇压值减半。"
    mod_mine_interface_node.update_status({
        "warnings": _warnings,
        "stats": _stats,
        "bars": _bars,
        "sliders": _sliders_m,
        "chips": _chips,
        "detail": _detail,
        # MOD v8: 矿石存量(浮点原值) -> 面板显示"取出矿石"滑动条卡片并实时预览
        "ore_stock": {
            "copper": float(_mod_mine_ore_stock.get("copper", 0.0)),
            "iron": float(_mod_mine_ore_stock.get("iron", 0.0)),
            "silver": float(_mod_mine_ore_stock.get("silver", 0.0)),
        },
        "owned": _mod_mine_owned,
        "capacity": _mod_mine_capacity,
        "auto_state": EconomyFacilityAutoUtils.get_ui_snapshot("mine", _mod_mine_owned, _mod_mine_capacity, _mod_mine_ore_stock),
    }, "")

# 统一返回主入口: 回管理员对话
func _mod_mine_return_to_main() -> void:
    _mod_mine_show_manager_dialog()

# 采矿场管理员入口对话
func _mod_mine_show_manager_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _greeting_msg: String = _mod_mine_get_status_msg()
    var _option_list: Array = []
    # 未拥有且未租用: 只能租用或购买
    if not _mod_mine_is_available():
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用采矿场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想租用采矿场。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "购买采矿场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想购买采矿场。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "了解采矿场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想了解一下采矿场怎么运作。"]}]})
    else:
        # 已拥有或租用中: 显示管理选项 (精简为4个+告辞, 取出矿石/补给工具合并到查看状态里)
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "管理工人", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要管理采矿场的工人。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "管理粮库", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要管理粮库。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "矿井维护", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要维护矿井(加深/排水/木材支撑)。"]}]})
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "查看状态", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["让我看看采矿场的状态。"]}]})
        if not _mod_mine_owned:
            _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "购买采矿场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想购买采矿场。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE, "oname": "告辞", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["告辞。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_greeting_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    # MOD诊断: 对话界面/玩家队伍防护 + 日志探针(定位"对话直接结束"问题)
    if not is_instance_valid(dialogue_interface_node):
        print("[MapMod][采矿场] 管理员对话失败: dialogue_interface_node 无效")
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    var _left_info: Dictionary = {}
    var _ptn = WSData.get_player_team_node()
    if _ptn != null and is_instance_valid(_ptn):
        _left_info = _ptn.get_dialogue_info()
    else:
        print("[MapMod][采矿场] 警告: 玩家队伍节点无效, 用空信息打开对话")
    print("[MapMod][采矿场] 打开管理员对话: 选项数=", _option_list.size())
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(_left_info, _right_info)
    dialogue_interface_node.init(_greeting, _left_info, _right_info)
    print("[MapMod][采矿场] 管理员对话已初始化")

# 判断采矿场是否可用(已拥有或租用未到期)
func _mod_mine_is_available() -> bool:
    if _mod_mine_owned:
        return true
    if _mod_mine_rent_end_day > 0.0 and WSData.system_counter < _mod_mine_rent_end_day:
        return true
    return false

# 获取采矿场状态描述文本 (压缩到4行以内)
func _mod_mine_get_status_msg() -> String:
    if not _mod_mine_is_available():
        return "采矿场空闲\n可租用/购买"
    var _msg: String = "工人" + str(_mod_mine_workers.size()) + "/" + str(_mod_mine_capacity)
    _msg += " 深度" + str(_mod_mine_depth) + "层"
    _msg += " 粮" + _mod_format_points(_mod_get_edible_food_points(_mod_mine_food)) + "点"
    _msg += "\n矿层" + str(int(_mod_mine_vein_stock)) + "/5000"
    _msg += " 工具" + str(int(_mod_mine_tool_durability)) + "/100"
    _msg += " 士气" + str(int(_mod_mine_morale)) + "/100"
    # 矿石存量 (第3行)
    _msg += "\n铜" + str(int(_mod_mine_ore_stock.get("copper", 0.0))) + " 铁" + str(int(_mod_mine_ore_stock.get("iron", 0.0))) + " 银" + str(int(_mod_mine_ore_stock.get("silver", 0.0)))
    _msg += " 支撑" + str(int(_mod_mine_timber_support)) + "/100"
    _msg += " 积水" + str(int(_mod_mine_water_level)) + "/100"
    # MOD v3→v15: 镇压状态 (第3行末尾, 按比例抵扣带数字)
    var _intim: Dictionary = _mod_mine_get_intimidation_info(_mod_mine_food_depleted)
    var _intim_text: String = "-"
    if int(_intim.get("prisoners", 0)) > 0:
        var _st_eff: int = int(_intim.get("intim_effective", 0))
        var _st_full: int = int(_intim.get("req_full", 0))
        var _st_ratio: float = float(_intim.get("ratio", 0.0))
        if _st_ratio >= 1.0:
            _intim_text = "满额" + str(_st_eff) + "/" + str(_st_full) + "(不逃)"
        else:
            _intim_text = "镇" + str(_st_eff) + "/" + str(_st_full) + "·抵扣" + str(int(_st_ratio * 100.0)) + "%"
    _msg += " 镇压:" + _intim_text
    # 警告/状态 (第4行)
    if _mod_mine_tool_durability <= 0.0:
        _msg += "\n[工具坏!]"
    elif _mod_mine_tool_durability < 20.0:
        _msg += "\n[工具低]"
    if _mod_mine_morale < 30.0:
        _msg += " [士气低!]"
    if _mod_mine_food_depleted:
        _msg += " [缺粮!]"
    if _mod_mine_water_level >= 80.0:
        _msg += " [积水停工!]"
    if _mod_mine_timber_support <= 0.0:
        _msg += " [无支撑!]"
    if _mod_mine_owned:
        _msg += " 已拥有"
    else:
        var _days_left: int = int(_mod_mine_rent_end_day - WSData.system_counter)
        _msg += " 租期" + str(_days_left) + "天"
    return _msg

# 获取粮库食物总量
func _mod_mine_get_food_total() -> int:
    var _total: int = 0
    for _food_entry in _mod_mine_food:
        _total += int(_food_entry.get("count", 0))
    _mod_mine_food_total = _total
    return _total

# 显示租用选项对话
func _mod_mine_show_rent_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用1天(1500金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["租用1天,容量30人。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用7天(18000金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["租用7天,容量80人。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用30天(80000金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["租用30天,容量150人。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "租用90天(180000金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["租用90天,容量220人。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": ["租用价格(长期投入才有回报):\n1天1500金(30人) 7天18000金(80人)\n30天80000金(150人)\n90天180000金(220人)"]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示采矿场教程对话 (玩家点击"了解采矿场")
func _mod_mine_show_tutorial_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _tutorial_content: Array = [
        {"clist": ["【采矿场是什么】", "采矿场可以安排士兵和俘虏挖矿, 产出矿石。", "矿石存放在采矿场, 取出后可卖给杂货铺换金币, 后期可自行熔炼。", "想用采矿场, 先花金币租用或购买, 然后分配工人进去。"]},
        {"clist": ["【怎么开始用】", "第一步: 租用或购买采矿场。", "  租用按天收费, 容量有限; 购买一次付清, 永久拥有。", "  对话里选「租用采矿场」或「购买采矿场」即可。"]},
        {"clist": ["【运作优先级 (最重要!)】", "采矿场每天自动结算, 按以下顺序检查:", "1. 有没有工人? 没工人就不产出。", "2. 粮食够不够? 粮食耗尽工人会逃跑!", "3. 工具耐久够不够? 耐久低产出减半。", "4. 积水有没有超过80%? 超过则透水停工。", "5. 以上都满足, 才会正常产出矿石。", "记住: 粮食 > 工具 > 积水, 这是维持运作的优先级!"]},
        {"clist": ["【必须做的三件事】", "1. 分配工人: 选「管理工人」把士兵/俘虏放进去。", "   俘虏也能挖矿, 是不错的劳动力。", "2. 存粮食: 选「管理粮库」放入食物。", "   士兵和俘虏每天都要吃饭, 不喂会逃跑!", "3. 补给工具: 选「补给工具」放入工具。", "   工具每天消耗耐久, 耐久低了产出减半。", "这三件事不做, 采矿场就转不起来。"]},
        {"clist": ["【矿井深度 (采矿场核心!)】", "矿井可无限加深, 每层有5000矿脉储量, 不恢复。", "矿层挖空后需加深到下一层才能继续产出。", "深度越深, 矿难概率越高(硬上限20%), 积水越快!", "深度影响矿石种类分布: 浅层铜为主(60%), 深层银为主(50%)。", "加深费用: 1→2(15万) 2→3(35万) 3→4(70万) 4→5(140万)", "5层起每层递增70%, 越深越贵但矿层无限。", "选「矿井维护」→「加深矿井」即可升级。"]},
        {"clist": ["【矿难系统 (采矿场独有!)】", "矿难有两种: 塌方和透水, 每日结算时随机触发。", "塌方: 概率=2%+深度×1%(硬上限20%), 木材支撑满时-2%, 无支撑时+5%.50%概率永久死亡不回队伍+损失10%矿石。", "透水: 积水达到80%时触发, 当天停工0产出。", "  每日积水增加3+深度×2, 需定期排水。", "保持木材支撑充足、定期排水, 可大幅降低矿难。"]},
        {"clist": ["【木材支撑 (联动伐木场!)】", "矿井需要木材做支撑, 防止塌方。", "木材支撑储量0-100, 每日减少(深度×5)。", "支撑满100时, 塌方概率-2%; 支撑为0时, 塌方概率+5%。", "选「补充木材支撑」可从背包放入木材, 每根+5支撑。", "建议从伐木场取出木材后, 拿来补充采矿场支撑。"]},
        {"clist": ["【积水排水 (采矿场独有!)】", "矿井会积水, 每日积水增加3+深度×2。", "积水达到80%时触发透水, 当天停工0产出。", "选「排水」可花金币排水, 每1%积水费用=深度×150金。", "深度越深排水越贵, 要定期排水避免停工。"]},
        {"clist": ["【矿山储量】", "每层矿脉有5000储量, 挖空后需加深到下一层。", "矿层不会恢复, 挖完就没了。", "深度可无限扩展, 每层都是5000, 加深需花金币。", "所以要定期加深矿井, 才能持续产出。"]},
        {"clist": ["【怎么赚钱】", "工人每天自动挖矿, 矿石(铜铁银)存进采矿场。", "选「取出矿石」把三种矿石拿到背包。", "然后去杂货铺把矿石卖掉换金币, 银矿最值钱。", "后期可自行熔炼, 提升价值。", "记住: 挖出来的矿石不会自动卖, 要自己取出自己卖!", "注意: 安排士兵到采矿场军饷比随行多20%, 俘虏不收军饷。"]},
        {"clist": ["【工人会逃跑和意外死亡】", "逃跑: 粮食耗尽时才发生, 高星级士兵不会逃。", "  俘虏不管饿不饿都有可能逃, 要留意。", "意外死亡: 工人超过40人时可能发生事故死亡, 永久损失不回队伍。", "  死亡率按星级递减: 1星0.8%/2星0.6%/3星0.5%/4星0.3%/5星0.2%。", "  台风天死亡率翻3倍, 士气低死亡率+50%。", "塌方也有50%概率永久死亡, 老兵比新兵更安全。"]},
        {"clist": ["【镇压机制 (新)】", "镇压: 士兵在场能镇住俘虏, 按比例抵扣逃跑。", "  士兵出「镇压值」, 俘虏出「被镇压值」, 同一张表:", "  1星=1点/2星=2点/3星=3点/4星=5点/5星=8点。", "  镇压比例即抵扣比例, 派多少有效多少:", "  镇压1/10 → 抵扣10%逃跑率; 7/10 → 抵扣70%。", "  镇压10/10 → 抵扣100%, 俘虏完全不逃!", "  例: 10个1星俘(被镇压值10), 派7个1星兵:", "  逃跑率2%→0.6%; 派满10点 → 归零。", "  1名5星兵(8点)可抵扣8个1星俘的80%。", "  注意: 缺粮时镇压值减半(饿兵吓不住人)。", "提示: 镇压值来自正在挖矿的士兵, 不影响产能, 无额外成本。"]},
        {"clist": ["【日常操作顺序】", "1. 分配工人进去 (管理工人)", "2. 存入粮食 (管理粮库)", "3. 存入工具 (补给工具)", "4. 补充木材支撑 (补充木材支撑)", "5. 排水 (排水) - 积水高时", "6. 加深矿井 (加深矿井) - 有钱时", "7. 等待自动产出 (每天自动)", "8. 取出矿石去卖 (取出矿石)", "9. 随时查看状态 (查看状态)", "粮食和工具会持续消耗, 记得定期补充!"]},
    ]
    var _current_step: Variant = null
    var _i: int = _tutorial_content.size() - 1
    _current_step = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": "教程结束, 感谢聆听",
        "option_list": [{"otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE, "oname": "明白了", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我明白了, 谢谢管理员!"]}]}],
    }
    while _i >= 0:
        var _options_step: Variant = _current_step
        _current_step = {
            "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "turn_hero_uid": "mod_mine_manager",
            "content": [_tutorial_content[_i]],
            "next": _options_step,
        }
        _i -= 1
    var _greeting: Dictionary = _current_step
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 显示购买确认对话
func _mod_mine_show_buy_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "确认购买(150万金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我确认购买采矿场,150万金币。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": ["购买采矿场需150万金币\n永久拥有,容量300人\n确认购买吗?"]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 执行租用
func _mod_mine_do_rent(_days: int, _cost: int, _capacity: int) -> void:
    var _player_money: int = WSData.get_player_money()
    if _player_money < _cost:
        _mod_msg("金币不足,无法租用!", 3.0, false)
        _mod_mine_dialogue_active = false
        return
    WSData.update_money(-_cost, false)
    _mod_mine_owned = false
    _mod_mine_rent_end_day = WSData.system_counter + float(_days)
    _mod_mine_capacity = _capacity
    # 如果新容量小于当前工人数, 裁减多余工人(回到玩家队伍)
    while _mod_mine_workers.size() > _capacity:
        _mod_mine_return_worker_to_player(_mod_mine_workers.size() - 1)
    _mod_msg("已租用采矿场\n租期" + str(_days) + "天\n花费" + str(_cost) + "金币")
    print("[MapMod] 采矿场租用: days=", _days, " cost=", _cost, " capacity=", _capacity)
    _mod_mine_dialogue_active = false
    _mod_mine_return_to_main()

# 执行购买
func _mod_mine_do_buy() -> void:
    var _cost: int = 1500000
    var _player_money: int = WSData.get_player_money()
    if _player_money < _cost:
        _mod_msg("金币不足,无法购买!", 3.0, false)
        _mod_mine_dialogue_active = false
        return
    WSData.update_money(-_cost, false)
    _mod_mine_owned = true
    _mod_mine_rent_end_day = -1.0
    _mod_mine_capacity = 300
    while _mod_mine_workers.size() > _mod_mine_capacity:
        _mod_mine_return_worker_to_player(_mod_mine_workers.size() - 1)
    _mod_msg("已购买采矿场!\n花费150万金币\n永久拥有")
    print("[MapMod] 采矿场购买完成")
    _mod_mine_dialogue_active = false
    _mod_mine_return_to_main()

# 显示补给工具确认对话
func _mod_mine_show_supply_tools_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _worker_count: int = _mod_mine_workers.size()
    var _cost: int = 50 * _worker_count
    var _msg: String = "补给工具\n工人" + str(_worker_count) + "人,50金/把\n共需" + str(_cost) + "金"
    if _worker_count <= 0:
        _msg += "\n无工人,无需补给"
    elif _mod_mine_tool_durability >= 100.0:
        _msg += "\n耐久已满,无需补给"
    var _option_list: Array = []
    if _worker_count > 0 and _mod_mine_tool_durability < 100.0:
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "确认补给工具(50金/把)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["确认补给,花费" + str(_cost) + "金币。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# MOD v2: 执行补给工具
func _mod_mine_do_supply_tools() -> void:
    var _worker_count: int = _mod_mine_workers.size()
    if _worker_count <= 0:
        _mod_msg("当前无工人,无需补给")
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    if _mod_mine_tool_durability >= 100.0:
        _mod_msg("工具耐久已满,无需补给")
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    var _cost: int = 50 * _worker_count
    var _player_money: int = WSData.get_player_money()
    if _player_money < _cost:
        _mod_msg("金币不足,无法补给!", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    WSData.update_money(-_cost, false)
    _mod_mine_tool_durability = 100.0
    _mod_msg("已补给工具!\n花费" + str(_cost) + "金币\n耐久已满")
    print("[MapMod] 采矿场补给工具: workers=", _worker_count, " cost=", _cost)
    _mod_mine_dialogue_active = false
    _mod_mine_return_to_main()

# 工人返回玩家队伍(士兵回队伍, 俘虏不返回)
func _mod_mine_return_worker_to_player(_idx: int) -> void:
    if _idx < 0 or _idx >= _mod_mine_workers.size():
        return
    var _worker = _mod_mine_workers[_idx]
    var _is_prisoner: bool = bool(_worker.get("is_prisoner", false))
    var _worker_name: String = str(_worker.get("name", "未知"))
    if not _is_prisoner:
        # 士兵: 用原版 add_soldier 安全回填到玩家队伍
        # add_soldier 内部会调 repair_simple_json 修复数据完整性, 不破坏存档
        _worker.erase("is_prisoner")  # 清除设施标记, 防止残留影响队伍逻辑
        _worker.erase("is_guide")  # MOD v3: 清除向导标记
        var _simple_json_list: Array = [_worker]
        if is_instance_valid(player_team_node):
            player_team_node.add_soldier(_simple_json_list)
            player_team_node.refresh_team_info(false)
            _mod_msg(_worker_name + " 已回到你的队伍")
            print("[MapMod] 采矿场士兵回填队伍: ", _worker_name, " uid=", _worker.get("uid", ""))
        else:
            # MOD修复: player_team_node无效时(场景切换/节点未初始化), 兜底写入持久化队伍数据
            # 此前直接跳过回填且仍从工人列表移除 = 士兵凭空消失
            _mod_add_soldier_to_persistent(_simple_json_list)
            print("[MapMod] 采矿场士兵回填(节点无效,走持久化兜底): ", _worker_name, " uid=", _worker.get("uid", ""))
    else:
        # 俘虏: 移回player_data.capture (参考监狱机制, 真实数据移动)
        _worker.erase("is_prisoner")
        var _capture: Array = WSData.get_capture()
        _capture.append(_worker)
        WSData.update_capture(_capture)
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)
        print("[MapMod] 采矿场俘虏回到capture: ", _worker_name)
    _mod_mine_workers.remove_at(_idx)

# 取出矿石: 把采矿场矿石加到玩家背包 (铜铁银三种)
# 浮点存量取整取出, 余数留回存量 (不丢失累积进度)
# MOD v8: 取出矿石(支持按比例, _ratio∈[0,1]; 对话全取走默认1.0)
# 每种矿石按比例取整数部分, 浮点余数留场继续累积, 不丢失进度
func _mod_mine_take_ore(_ratio: float = 1.0) -> void:
    var _r: float = clampf(_ratio, 0.0, 1.0)
    if _r <= 0.0:
        _mod_msg("取出比例为0, 未取出任何矿石", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    var _copper_f: float = float(_mod_mine_ore_stock.get("copper", 0.0))
    var _iron_f: float = float(_mod_mine_ore_stock.get("iron", 0.0))
    var _silver_f: float = float(_mod_mine_ore_stock.get("silver", 0.0))
    var _copper: int = int(_copper_f * _r)  # 按比例取整, 只取整数部分
    var _iron: int = int(_iron_f * _r)
    var _silver: int = int(_silver_f * _r)
    var _total: int = _copper + _iron + _silver
    if _total <= 0:
        _mod_msg("采矿场没有矿石可取", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    var _ore_to_goods: Array = []
    if _copper > 0:
        _ore_to_goods.append({"item": {"uid": MOD_MINE_ORE_COPPER_UID}, "count": _copper})
    if _iron > 0:
        _ore_to_goods.append({"item": {"uid": MOD_MINE_ORE_IRON_UID}, "count": _iron})
    if _silver > 0:
        _ore_to_goods.append({"item": {"uid": MOD_MINE_ORE_SILVER_UID}, "count": _silver})
    # 检查物品是否注册
    for _ore_item in _ore_to_goods:
        var _uid: String = _ore_item["item"]["uid"]
        var _part = GlobalBsPart.bs_part_dic.get(_uid, null)
        if _part == null:
            _mod_msg("矿石物品未注册(uid:" + _uid + "), 无法取出", 3.0, false)
            _mod_mine_dialogue_active = false
            _mod_mine_return_to_main()
            return
    # 添加到玩家背包
    var _player_goods: Array = WSData.get_player_goods()
    for _new_item in _ore_to_goods:
        var _found: bool = false
        for _goods_json in _player_goods:
            if _goods_json.get("item", {}).get("uid", "") == _new_item["item"]["uid"]:
                _goods_json["count"] = int(_goods_json.get("count", 0)) + _new_item["count"]
                _found = true
                break
        if not _found:
            _player_goods.append(_new_item)
    GoodsUtils.organize_goods(_player_goods)
    WSData.save_my_goods(_player_goods)
    # 余数留回存量 (浮点部分保留, 不丢失累积进度)
    _mod_mine_ore_stock["copper"] = _copper_f - float(_copper)
    _mod_mine_ore_stock["iron"] = _iron_f - float(_iron)
    _mod_mine_ore_stock["silver"] = _silver_f - float(_silver)
    # MOD v8: 消息带比例说明(全取时不标注, 与旧版一致)
    var _msg: String = "取出矿石:\n铜矿" + str(_copper) + "个  铁矿" + str(_iron) + "个  银矿" + str(_silver) + "个"
    if _r < 1.0:
        _msg = "按" + str(int(_r * 100.0)) + "%取出矿石:\n铜矿" + str(_copper) + "个  铁矿" + str(_iron) + "个  银矿" + str(_silver) + "个"
    _msg += "\n请前往杂货铺售出换金, 或后期自行熔炼"
    _mod_msg(_msg, 3.5)
    _mod_msg_add_goods("矿石", _total)
    print("[MapMod] 采矿场取出矿石: ratio=", _r, " copper=", _copper, " iron=", _iron, " silver=", _silver, " 余数: ", _mod_mine_ore_stock)
    _mod_mine_dialogue_active = false
    _mod_mine_return_to_main()

# 查看状态对话 (含取出矿石/补给工具子选项)
func _mod_mine_show_status_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _msg: String = _mod_mine_get_status_msg()
    var _option_list: Array = [
        {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "取出矿石", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要取出矿石。"]}]},
        {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "补给工具", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要补给工具。"]}]},
        {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回主菜单", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回主菜单。"]}]},
    ]
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# ===================== 采矿场工人/粮库管理对话 =====================

# 工人管理子菜单
func _mod_mine_show_manage_workers_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_mine_manage_context = "workers"
    var _soldier_count: int = 0
    var _prisoner_count: int = 0
    for _worker in _mod_mine_workers:
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
        else:
            _soldier_count += 1
    var _player_soldiers: int = WSData.player_data.team.size()
    var _team_info = WSData.get_player_team_info()
    # BUG H 修复: 背包俘虏只显示可派出的(排除英雄/领主/BOSS)
    var _player_prisoners: int = 0
    for _p in WSData.get_capture():
        if not _mod_is_hero_soldier(_p):
            _player_prisoners += 1
    var _remain_capacity: int = _mod_mine_capacity - _mod_mine_workers.size()
    var _msg: String = "工人管理。"
    _msg += "工人" + str(_mod_mine_workers.size()) + "/" + str(_mod_mine_capacity)
    _msg += "(兵" + str(_soldier_count) + " 俘" + str(_prisoner_count) + ")"
    _msg += "\n背包兵" + str(_player_soldiers) + " 俘" + str(_player_prisoners) + " 余量" + str(_remain_capacity)
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派士兵工作", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要派士兵到采矿场工作。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派俘虏工作", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要派俘虏到采矿场干活。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "召回全部士兵", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["召回所有士兵。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "召回全部俘虏", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["召回所有俘虏。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 派士兵数量选择对话
func _mod_mine_show_send_soldier_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_mine_manage_context = "workers"
    # MOD修复: 统计排除英雄/队长(与执行逻辑一致), 否则"最多派X名"虚高误导
    var _player_soldiers: int = 0
    for _s in WSData.player_data.team:
        if not _mod_is_hero_soldier(_s):
            _player_soldiers += 1
    var _remain_capacity: int = _mod_mine_capacity - _mod_mine_workers.size()
    var _max_send: int = min(_player_soldiers, _remain_capacity)
    var _msg: String = "派士兵到采矿场"
    _msg += "\n背包" + str(_player_soldiers) + "人 余量" + str(_remain_capacity) + "人"
    if _max_send <= 0:
        _msg += "\n无法派兵(容量不足或无兵)"
    else:
        _msg += " 最多派" + str(_max_send) + "人"
    var _option_list: Array = []
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派10名士兵", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派10名士兵。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派50名士兵", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派50名士兵。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派100名士兵", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派100名士兵。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派全部士兵(最多" + str(_max_send) + "名)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["把能派的士兵都派去。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回管理", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 派俘虏数量选择对话
func _mod_mine_show_send_prisoner_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_mine_manage_context = "workers"
    var _team_info = WSData.get_player_team_info()
    # BUG H 修复: 可用俘虏排除英雄/领主/BOSS — 他们不能被派去采矿场
    var _capture: Array = WSData.get_capture()
    var _available: int = 0
    for _p in _capture:
        if not _mod_is_hero_soldier(_p):
            _available += 1
    var _remain_capacity: int = _mod_mine_capacity - _mod_mine_workers.size()
    var _max_send: int = min(_available, _remain_capacity)
    var _msg: String = "派俘虏到采矿场"
    _msg += "\n可用俘" + str(_available) + " 余量" + str(_remain_capacity)
    if _max_send <= 0:
        _msg += "\n无法派俘虏(容量不足或无俘虏)"
    else:
        _msg += "\n最多派" + str(_max_send) + "人"
    var _option_list: Array = []
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派10名俘虏", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派10名俘虏。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派50名俘虏", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["派50名俘虏。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "派全部俘虏(最多" + str(_max_send) + "名)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["把能派的俘虏都派去。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回管理", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# MOD: 判断士兵是否为英雄/队长（不能派入采矿场/伐木场）
func _mod_is_hero_soldier(_soldier) -> bool:
    if _soldier == null or not (_soldier is Dictionary):
        return false
    if bool(_soldier.get("is_leader", false)):
        return true
    if int(_soldier.get("htype", -1)) == BSSoldierConstants.H_TYPE_ENUM.HERO:
        return true
    return false

# MOD v9: 使用原版行军粮食消耗系统消耗粮库 (2倍行军速率, days=1.0; 伐木场/采矿场共用)
# 与FoodUtils.handle_food_consume_alteration逻辑一致, 但不调用WSData.save_my_goods
# 返回: {"depleted": bool(可食用粮食已空), "morale_delta": float(按当日实际消耗的点数加权)}
# 单位口径: 粮食消耗是"点数"体系(每人每天30点, 1份黑面包=4000点), "份"只是堆叠数, 存量判断用点数
# 士气口径: 按"当日实际吃掉"的品质计算(不按剩余库存, 囤廉价粮不会天天掉士气)
func _mod_consume_food_by_marching_system(_food_list: Array, _workers: Array) -> Dictionary:
    var _soldier_count: int = 0
    var _prisoner_count: int = 0
    for _worker in _workers:
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
        else:
            _soldier_count += 1
    var _nop: int = _soldier_count + int(_prisoner_count * BSSoldierConfig.CAPTURE_FOOD_CONSUME_MULT)
    var _food_consume_type: String = FoodConstants.FOOD_CONSUME_TYPE_ENUM.FRUGALNESS
    var _team_info = WSData.get_player_team_info()
    if _team_info != null:
        _food_consume_type = _team_info.food_consume_type
    var _edible: Dictionary = FoodUtils.get_food_list_info(_food_list)
    var _staple: Array = _edible.staple
    var _accompaniment: Array = _edible.accompaniment
    if ArrayUtils.is_empty(_staple) and ArrayUtils.is_empty(_accompaniment):
        return {"depleted": true, "morale_delta": 0.0}
    # 消耗前快照: 按士气回报(impact)分组的可食用点数
    var _points_before: Dictionary = _mod_food_points_by_impact(_food_list)
    # days=1.0 = 行军0.5的2倍消耗
    FoodUtils._handle_food_consume(_staple, 1.0, _food_consume_type, _nop)
    FoodUtils._handle_food_consume(_accompaniment, 1.0, _food_consume_type, _nop)
    var _organized: Array = GoodsUtils.organize_goods(_food_list)
    _food_list.clear()
    _food_list.append_array(_organized)
    # 消耗后快照 -> 差值即当日实际吃掉的点数(按impact加权得士气变化)
    var _points_after: Dictionary = _mod_food_points_by_impact(_food_list)
    var _consumed_points: float = 0.0
    var _impact_weighted: float = 0.0
    for _imp in _points_before.keys():
        var _eaten: float = float(_points_before[_imp]) - float(_points_after.get(_imp, 0))
        if _eaten > 0.0:
            _consumed_points += _eaten
            _impact_weighted += float(_imp) * _eaten
    var _morale_delta: float = 0.0
    if _consumed_points > 0.0:
        _morale_delta = (_impact_weighted / _consumed_points - 10.0) * 0.5
    var _edible_after: Dictionary = FoodUtils.get_food_list_info(_food_list)
    return {"depleted": ArrayUtils.is_empty(_edible_after.collect), "morale_delta": _morale_delta}

# MOD v12: 面板点数显示 — 与实际量程100:1缩放(实际100点显示为1点), 玩家无需算大数
# 内部消耗/判定/天数仍用真实点数(每人30点/天, 黑面包1份=4000点), 仅显示时÷100
# 例: 黑面包1份4000实际点 → 显示40点; 40工人日耗1200实际点 → 显示12点
# 格式: 整除显示整数(12), 有余保留1位小数(2.4); ≥1万显示点再用"万"缩写
func _mod_format_points(_pts: int) -> String:
    var _disp: float = float(_pts) / 100.0
    if _disp >= 10000.0:
        return "%.1f万" % (_disp / 10000.0)
    if absf(_disp - roundf(_disp)) < 0.05:
        return str(int(roundf(_disp)))
    return "%.1f" % _disp

# MOD v9: 食物列表的可食用总点数(真实存量单位; 黑面包1份=4000点, 白面包1份=800点)
func _mod_get_edible_food_points(_food_list: Array) -> int:
    var _total: int = 0
    for _entry in FoodUtils.get_food_list_info(_food_list).collect:
        _total += _mod_entry_food_points(_entry)
    return _total

# MOD v9: 单条食物条目的剩余点数(优先逐份detail真实值, 缺detail回退配置全额)
func _mod_entry_food_points(_entry: Dictionary) -> int:
    var _count: int = int(_entry.get("count", 0))
    if _count <= 0:
        return 0
    var _pts: int = 0
    if _entry.has("detail"):
        for _d in _entry.get("detail"):
            _pts += int(_d.get("consumption", 0))
    if _pts <= 0:
        var _json = GoodsUtils.get_json_by_uid(str(_entry.get("item", {}).get("uid", "")))
        if _json != null and _json.has("consumption_total"):
            _pts = int(_json.consumption_total) * _count
    return _pts

# MOD v9: 按士气回报(impact)分组的可食用点数快照(用于推导当日实际吃掉的品质)
func _mod_food_points_by_impact(_food_list: Array) -> Dictionary:
    var _result: Dictionary = {}
    for _entry in FoodUtils.get_food_list_info(_food_list).collect:
        var _uid: String = str(_entry.get("item", {}).get("uid", ""))
        var _impact: float = 10.0
        if GlobalBsPart.bs_part_dic != null:
            var _food_part = GlobalBsPart.bs_part_dic.get(_uid, null)
            if _food_part != null:
                _impact = float(_food_part.get("morale_impact", 10))
        _result[_impact] = float(_result.get(_impact, 0.0)) + float(_mod_entry_food_points(_entry))
    return _result

# MOD v9: 背包中可食用食物的uid集合(用原版可食过滤, 排除food_bad_*等不可食用条目)
func _mod_get_edible_uid_set(_goods: Array) -> Dictionary:
    var _result: Dictionary = {}
    for _entry in FoodUtils.get_food_list_info(_goods).collect:
        _result[str(_entry.get("item", {}).get("uid", ""))] = true
    return _result

# 执行派士兵
func _mod_mine_do_send_soldiers(_count: int) -> void:
    var _player_team: Array = WSData.player_data.team
    var _remain_capacity: int = _mod_mine_capacity - _mod_mine_workers.size()
    # MOD: 排除英雄/队长，计算可派出的普通士兵数量
    var _available: int = 0
    for _s in _player_team:
        if not _mod_is_hero_soldier(_s):
            _available += 1
    var _actual: int = min(_count, _available, _remain_capacity)
    if _actual <= 0:
        _mod_msg("无法派兵: 容量不足或无可用士兵(英雄不能派入采矿场)", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_show_manage_workers_dialog()
        return
    # 从玩家队伍移除普通士兵(跳过英雄), 添加到采矿场工人列表
    # MOD修复: 先校验类型再移除 — 原先remove_at在前, 非字典异常条目会既离开队伍又进不了工人列表(凭空消失)
    var _sent: int = 0
    var _i: int = _player_team.size() - 1
    while _i >= 0 and _sent < _actual:
        var _soldier = _player_team[_i]
        if not _mod_is_hero_soldier(_soldier) and _soldier is Dictionary:
            _player_team.remove_at(_i)
            _soldier["is_prisoner"] = false
            _mod_mine_workers.append(_soldier)
            _sent += 1
        _i -= 1
    # 刷新玩家队伍显示
    if is_instance_valid(player_team_node):
        player_team_node.refresh_team_info(false)
    _mod_msg("已派" + str(_sent) + "名士兵到采矿场")
    print("[MapMod] 采矿场派士兵: ", _sent)
    _mod_mine_dialogue_active = false
    _mod_mine_show_manage_workers_dialog()

# 执行派俘虏
func _mod_mine_do_send_prisoners(_count: int) -> void:
    var _team_info = WSData.get_player_team_info()
    # BUG H 修复: 可用俘虏排除英雄/领主/BOSS — 他们不应被派去采矿场做苦力
    var _capture: Array = WSData.get_capture()
    var _available: int = 0
    for _p in _capture:
        if not _mod_is_hero_soldier(_p):
            _available += 1
    var _remain_capacity: int = _mod_mine_capacity - _mod_mine_workers.size()
    var _actual: int = min(_count, _available, _remain_capacity)
    if _actual <= 0:
        _mod_msg("无法派俘虏: 容量不足或无可用俘虏(英雄不能派入采矿场)", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_show_manage_workers_dialog()
        return
    # 从player_data.capture中移除真实俘虏, 添加到采矿场工人列表
    # BUG H 修复: 倒序遍历, 跳过英雄/领主/BOSS, 只派普通俘虏
    var _sent: int = 0
    var _i: int = _capture.size() - 1
    while _i >= 0 and _sent < _actual:
        var _prisoner = _capture[_i]
        if _prisoner is Dictionary and not _mod_is_hero_soldier(_prisoner):
            _capture.remove_at(_i)
            _prisoner["is_prisoner"] = true
            _mod_mine_workers.append(_prisoner)
            _sent += 1
        _i -= 1
    WSData.update_capture(_capture)
    if is_instance_valid(player_team_node):
        player_team_node.refresh_team_info(false)
    _mod_msg("已派" + str(_sent) + "名俘虏到采矿场")
    print("[MapMod] 采矿场派俘虏: ", _sent, " 剩余俘虏=", _capture.size())
    _mod_mine_dialogue_active = false
    _mod_mine_show_manage_workers_dialog()

# 召回全部士兵 (把采矿场士兵移回玩家队伍)
func _mod_mine_do_recall_soldiers() -> void:
    var _recalled: int = 0
    var _simple_json_list: Array = []
    var _i: int = _mod_mine_workers.size() - 1
    while _i >= 0:
        var _worker = _mod_mine_workers[_i]
        if not bool(_worker.get("is_prisoner", false)):
            _worker.erase("is_prisoner")  # 移除标记
            _worker.erase("is_guide")  # MOD v3: 向导随士兵召回, 清除标记
            _simple_json_list.append(_worker)
            _mod_mine_workers.remove_at(_i)
            _recalled += 1
        _i -= 1
    if _recalled > 0:
        # MOD修复: player_team_node无效时兜底写入持久化队伍数据, 防止召回的士兵凭空消失
        if is_instance_valid(player_team_node):
            player_team_node.add_soldier(_simple_json_list)  # 安全回填(add_soldier内部调repair_simple_json)
            player_team_node.refresh_team_info(false)
        else:
            # MOD修复: 节点无效时兜底写入持久化队伍数据(不用WSData.add_soldier, 避免按新兵稀释士气)
            _mod_add_soldier_to_persistent(_simple_json_list)
            print("[MapMod] 采矿场召回士兵(节点无效,走持久化兜底): ", _recalled)
    _mod_msg("召回" + str(_recalled) + "名士兵")
    print("[MapMod] 采矿场召回士兵: ", _recalled)
    _mod_mine_dialogue_active = false
    _mod_mine_show_manage_workers_dialog()

# 召回全部俘虏 (把采矿场俘虏移回player_data.capture)
func _mod_mine_do_recall_prisoners() -> void:
    var _recalled: int = 0
    var _capture: Array = WSData.get_capture()
    var _i: int = _mod_mine_workers.size() - 1
    while _i >= 0:
        var _worker = _mod_mine_workers[_i]
        if bool(_worker.get("is_prisoner", false)):
            _mod_mine_workers.remove_at(_i)
            _worker.erase("is_prisoner")
            _capture.append(_worker)
            _recalled += 1
        _i -= 1
    if _recalled > 0:
        WSData.update_capture(_capture)
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)
    _mod_msg("召回" + str(_recalled) + "名俘虏")
    print("[MapMod] 采矿场召回俘虏: ", _recalled)
    _mod_mine_dialogue_active = false
    _mod_mine_show_manage_workers_dialog()

# 粮库管理子菜单
func _mod_mine_show_manage_food_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_mine_manage_context = "food"
    var _player_food: int = _mod_mine_count_player_food()
    var _food_pts: int = _mod_get_edible_food_points(_mod_mine_food)
    var _player_food_pts: int = _mod_get_edible_food_points(WSData.get_player_goods())
    var _msg: String = "粮库管理\n"
    # MOD v11: 全部按点数口径显示(消耗单位, 每人30点/天; "份"只是堆叠数, 黑面包1份=4000点)
    _msg += "粮库" + _mod_format_points(_food_pts) + "点 · 背包" + _mod_format_points(_player_food_pts) + "点(" + str(_player_food) + "份)"
    var _daily_food_pts: int = _mod_mine_calc_daily_food()
    if _daily_food_pts > 0:
        var _food_days_left: int = int(_food_pts / _daily_food_pts)
        _msg += "\n日耗" + _mod_format_points(_daily_food_pts) + "点 · 存粮够撑" + str(_food_days_left) + "天"  # MOD v12: 日耗同样100:1缩放显示
    else:
        _msg += "\n无工人不消耗粮食"
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入粮食", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要放入粮食。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "取出全部粮食", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["取出全部粮食。"]}]},
            {"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]},
        ],
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 统计玩家背包中可食用食物总数 (MOD v9: 用原版可食过滤, 排除food_bad_*等不可食用条目)
func _mod_mine_count_player_food() -> int:
    var _player_goods: Array = WSData.get_player_goods()
    var _total: int = 0
    for _entry in FoodUtils.get_food_list_info(_player_goods).collect:
        _total += int(_entry.get("count", 0))
    return _total

# 放入粮食数量选择对话
func _mod_mine_show_put_food_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    _mod_mine_manage_context = "food"
    var _player_food: int = _mod_mine_count_player_food()
    var _player_food_pts: int = _mod_get_edible_food_points(WSData.get_player_goods())
    var _msg: String = "放入粮食到采矿场粮库。"
    # MOD v11: 按点数口径显示(消耗单位); "份"仅作为转移的堆叠单位, 每个选项都折算成点数
    _msg += "\n背包粮食" + str(_player_food) + "份 · " + _mod_format_points(_player_food_pts) + "点"
    if _player_food > 0:
        _msg += " · 平均每份" + _mod_format_points(int(_player_food_pts / _player_food)) + "点"
    if _player_food <= 0:
        _msg += "\n您没有粮食可放入。"
    var _avg_per_portion: float = float(_player_food_pts) / float(maxi(_player_food, 1))
    var _option_list: Array = []
    # MOD v11: 选项带点数折算, 与粮库点数口径直接可比
    for _n in [50, 100, 500]:
        var _est_pts: int = int(_avg_per_portion * mini(_n, _player_food))
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入" + str(_n) + "份(" + _mod_format_points(_est_pts) + "点)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["放入" + str(_n) + "份粮食。"]}]})
    # MOD v11: 智能选项 — 按目标天数反推份数, 玩家不用自己算
    var _daily_pts: int = _mod_mine_calc_daily_food()
    if _daily_pts > 0 and _player_food > 0:
        var _need30: int = maxi(_daily_pts * 30 - _mod_get_edible_food_points(_mod_mine_food), 0)
        if _need30 > 0:
            var _portions30: int = ceili(_need30 / maxf(_avg_per_portion, 1.0))
            _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入够30天(约" + str(mini(_portions30, _player_food)) + "份)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["放入够吃30天的粮食。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入全部粮食(共" + str(_player_food) + "份)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["放入全部粮食。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回管理", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 执行放入粮食 (从玩家背包按比例扣除, 添加到粮库)
func _mod_mine_do_put_food(_count: int) -> void:
    var _player_goods: Array = WSData.get_player_goods()
    # MOD v9: 只转移"可食用"食物(原版可食过滤), 不可食用条目不进粮库
    var _edible_uids: Dictionary = _mod_get_edible_uid_set(_player_goods)
    var _food_indices: Array = []  # 存储食物条目的索引
    var _food_total: int = 0
    for _i in range(_player_goods.size()):
        var _entry = _player_goods[_i]
        var _uid: String = _entry.get("item", {}).get("uid", "")
        if _edible_uids.has(_uid):
            _food_indices.append(_i)
            _food_total += int(_entry.get("count", 0))
    var _actual: int = min(_count, _food_total)
    if _actual <= 0:
        _mod_msg("无食物可放入", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_show_manage_food_dialog()
        return
    # 从玩家背包扣除食物 (从前到后扣)
    var _remaining: int = _actual
    var _to_add: Array = []  # 要加到粮库的食物
    while _remaining > 0 and not _food_indices.is_empty():
        var _idx: int = _food_indices[0]
        var _entry = _player_goods[_idx]
        var _count_in_entry: int = int(_entry.get("count", 0))
        if _count_in_entry <= _remaining:
            # 整条目转移
            _to_add.append(_entry.duplicate(true))
            _remaining -= _count_in_entry
            _player_goods.remove_at(_idx)
            _food_indices.remove_at(0)
            # 更新后续索引 (因为删除了一个元素, 后面的索引需要前移)
            for _j in range(_food_indices.size()):
                if _food_indices[_j] > _idx:
                    _food_indices[_j] -= 1
        else:
            # 部分转移: 拆分条目
            var _new_entry: Dictionary = _entry.duplicate(true)
            _new_entry["count"] = _remaining
            _to_add.append(_new_entry)
            _entry["count"] = _count_in_entry - _remaining
            _remaining = 0
    # 添加到粮库
    var _added_pts: int = 0
    for _food in _to_add:
        _added_pts += _mod_entry_food_points(_food)
        _mod_mine_food.append(_food)
    GoodsUtils.organize_goods(_player_goods)
    WSData.save_my_goods(_player_goods)
    # MOD v11: 消息带点数(与消耗/显示同口径)
    _mod_msg("放入" + str(_actual) + "份 · 粮库+" + _mod_format_points(_added_pts) + "点")
    print("[MapMod] 采矿场放入粮食: ", _actual, "份 ", _added_pts, "点")
    _mod_mine_dialogue_active = false
    _mod_mine_show_manage_food_dialog()

# 执行取出全部粮食 (把粮库全部食物移回玩家背包, 清空粮库)
func _mod_mine_do_take_food() -> void:
    if _mod_mine_food.is_empty():
        _mod_msg("粮库是空的", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_show_manage_food_dialog()
        return
    var _player_goods: Array = WSData.get_player_goods()
    var _taken: int = 0
    var _taken_pts: int = _mod_get_edible_food_points(_mod_mine_food)  # MOD v11: 清空前记录点数
    for _food_entry in _mod_mine_food:
        var _uid: String = _food_entry.get("item", {}).get("uid", "")
        var _count: int = int(_food_entry.get("count", 0))
        if _count <= 0:
            continue
        # 在玩家背包中查找同类食物并合并, 找不到则新建条目
        var _found: bool = false
        for _goods_entry in _player_goods:
            if _goods_entry.get("item", {}).get("uid", "") == _uid:
                _goods_entry["count"] = int(_goods_entry.get("count", 0)) + _count
                _found = true
                break
        if not _found:
            _player_goods.append({"item": {"uid": _uid}, "count": _count})
        _taken += _count
    _mod_mine_food.clear()
    GoodsUtils.organize_goods(_player_goods)
    WSData.save_my_goods(_player_goods)
    _mod_msg("取出" + str(_taken) + "份(" + _mod_format_points(_taken_pts) + "点)")  # MOD v11: 带点数
    print("[MapMod] 采矿场取出粮食: ", _taken, "份 ", _taken_pts, "点")
    _mod_mine_dialogue_active = false
    _mod_mine_show_manage_food_dialog()

# ===================== 采矿场计算和结算系统 =====================
# 产出公式: 基础产能 × 效率系数 × 士气系数 × 工具有效率 × 1.4
# 地下作业, 无天气影响; 矿层每层5000储量, 不恢复, 耗尽需加深

# 获取工人效率递减系数 (5档, 同伐木场: 1-30人100%/31-80人85%/81-150人70%/151-220人55%/221+人40%)
func _mod_mine_get_efficiency_modifier(_worker_count: int) -> float:
    if _worker_count <= 0:
        return 0.0
    var _total_eff: float = 0.0
    # 1-30人: 100% (小团队高效)
    var _tier1: int = min(_worker_count, 30)
    _total_eff += float(_tier1) * 1.0
    # 31-80人: 85% (开始有管理成本)
    if _worker_count > 30:
        var _tier2: int = min(_worker_count - 30, 50)
        _total_eff += float(_tier2) * 0.85
    # 81-150人: 70% (中等规模)
    if _worker_count > 80:
        var _tier3: int = min(_worker_count - 80, 70)
        _total_eff += float(_tier3) * 0.70
    # 151-220人: 55% (大型运营)
    if _worker_count > 150:
        var _tier4: int = min(_worker_count - 150, 70)
        _total_eff += float(_tier4) * 0.55
    # 221-300人: 40% (超大规模, 管理困难)
    if _worker_count > 220:
        var _tier5: int = _worker_count - 220
        _total_eff += float(_tier5) * 0.40
    return _total_eff / float(_worker_count)

# 消耗粮食并更新士气 (按食物 morale_impact 加权驱动士气变化)
# 返回: 实际消耗的份数 (若不足则消耗全部, 并标记缺粮)
func _mod_mine_consume_food_with_morale(_need: int) -> int:
    var _consumed: int = 0
    var _morale_weighted_sum: float = 0.0  # Σ(impact × count)
    var _morale_total_count: int = 0
    var _remaining: int = _need
    while _remaining > 0 and not _mod_mine_food.is_empty():
        var _entry = _mod_mine_food[0]
        var _count: int = int(_entry.get("count", 0))
        var _uid: String = str(_entry.get("item", {}).get("uid", ""))
        # 查食物的 morale_impact (默认10, 即中性)
        var _impact: float = 10.0
        var _food_part = null
        if GlobalBsPart.bs_part_dic != null:
            _food_part = GlobalBsPart.bs_part_dic.get(_uid, null)
        if _food_part != null:
            _impact = float(_food_part.get("morale_impact", 10))
        if _count <= _remaining:
            _remaining -= _count
            _consumed += _count
            _morale_weighted_sum += _impact * float(_count)
            _morale_total_count += _count
            _mod_mine_food.remove_at(0)
        else:
            _entry["count"] = _count - _remaining
            _consumed += _remaining
            _morale_weighted_sum += _impact * float(_remaining)
            _morale_total_count += _remaining
            _remaining = 0
    # 更新士气: 当日平均impact映射到士气变化
    # impact=10为中性, 每偏离1点士气变化0.5 (向上取整靠拢)
    if _morale_total_count > 0:
        var _avg_impact: float = _morale_weighted_sum / float(_morale_total_count)
        var _morale_delta: float = (_avg_impact - 10.0) * 0.5
        _mod_mine_morale = clampf(_mod_mine_morale + _morale_delta, 0.0, 100.0)
    # 缺粮: 士气-20
    if _consumed < _need:
        _mod_mine_morale = clampf(_mod_mine_morale - 20.0, 0.0, 100.0)
    return _consumed

# 计算每日矿石总产出 (基础产能×效率×士气×工具×1.24, 无天气影响地下作业)
# 产能系数: 1星0.2, 2星0.3, 俘虏0.4, 3星0.5, 4星0.75, 5星1.0, 全体×1.24
func _mod_mine_calc_daily_ore_total() -> float:
    if _mod_mine_workers.is_empty():
        return 0.0
    # 1. 基础产能 (单一矿石, 层次: 1星<2星<俘虏<3星<4星<5星)
    var _base_total: float = 0.0
    for _worker in _mod_mine_workers:
        var _is_prisoner: bool = bool(_worker.get("is_prisoner", false))
        if _is_prisoner:
            _base_total += 0.4  # 俘虏0.4矿石/天 (比2星略强)
        else:
            var _star: int = _mod_worker_star(_worker)
            match _star:
                1: _base_total += 0.2  # 新手0.2矿石/天
                2: _base_total += 0.3  # 普通0.3矿石/天
                3: _base_total += 0.5  # 熟练0.5矿石/天
                4: _base_total += 0.75  # 老手0.75矿石/天
                5: _base_total += 1.0  # 大师1.0矿石/天
                _: _base_total += 0.2
    # 2. 效率递减系数
    var _eff: float = _mod_mine_get_efficiency_modifier(_mod_mine_workers.size())
    # 3. 士气系数 (士气<30则产出-30%)
    var _morale_mod: float = 1.0 if _mod_mine_morale >= 30.0 else 0.7
    # 4. 工具有效率 (耐久/100, 统一管理)
    var _tool_mod: float = _mod_mine_tool_durability / 100.0
    # 综合 (含40%全体产出加成, 地下作业无天气影响, 补偿额外军饷+意外死亡风险)
    var _produced: float = _base_total * _eff * _morale_mod * _tool_mod * 1.4
    return _produced  # 返回浮点, 不截断

# 计算每日矿石产出 (铜铁银三种, 按深度分布)
# 深度越深, 银矿比例越高; 浅层主要是铜矿
func _mod_mine_calc_daily_ore() -> Dictionary:
    var _total: float = _mod_mine_calc_daily_ore_total()
    if _total <= 0.0:
        return {"copper": 0.0, "iron": 0.0, "silver": 0.0}
    # 按深度分布: 浅层多铜, 深层多银
    var _copper_ratio: float = 0.5
    var _iron_ratio: float = 0.35
    var _silver_ratio: float = 0.15
    match _mod_mine_depth:
        1:  # 浅层: 铜为主
            _copper_ratio = 0.60
            _iron_ratio = 0.30
            _silver_ratio = 0.10
        2:
            _copper_ratio = 0.50
            _iron_ratio = 0.35
            _silver_ratio = 0.15
        3:
            _copper_ratio = 0.40
            _iron_ratio = 0.35
            _silver_ratio = 0.25
        4:
            _copper_ratio = 0.30
            _iron_ratio = 0.35
            _silver_ratio = 0.35
        _:  # 5层及以上: 银为主
            _copper_ratio = 0.20
            _iron_ratio = 0.30
            _silver_ratio = 0.50
    var _copper: float = _total * _copper_ratio
    var _iron: float = _total * _iron_ratio
    var _silver: float = _total - _copper - _iron  # 剩余全给银, 避免浮点误差
    return {"copper": _copper, "iron": _iron, "silver": _silver}

# 计算每日粮食消耗【单位: 点】(原版行军消耗体系, 每人每天30点, 采矿场取2倍速率days=1.0)
# 俘虏消耗 = 士兵的0.5倍 (CAPTURE_FOOD_CONSUME_MULT=0.5)
# 存量判断请用 _mod_get_edible_food_points(), 勿用"份数"与本值直接比较(两套单位)
func _mod_mine_calc_daily_food() -> int:
    var _soldier_count: int = 0
    var _prisoner_count: int = 0
    for _worker in _mod_mine_workers:
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
        else:
            _soldier_count += 1
    # days=1.0 = 行军0.5的2倍消耗
    var _nop: int = _soldier_count + int(_prisoner_count * BSSoldierConfig.CAPTURE_FOOD_CONSUME_MULT)
    return int(_nop * 1.0 * FoodConfig.CONSUME_RATIO_CONFIG)

# 采矿场每日结算 (由每日信号调用, 含矿难/积水/木材消耗)
func _mod_mine_daily_settlement() -> void:
    # MOD修复: 防重入保护 — 防止一天内多次结算导致工人被多次扣除逃跑/死亡
    var _today: int = int(WSData.system_counter)
    if _mod_last_mine_settlement_day == _today:
        print("[MapMod] 采矿场今日已结算, 跳过重复调用 (day=", _today, ")")
        return
    _mod_last_mine_settlement_day = _today
    # 0. 先处理租期到期 (必须在is_available守卫之前, 否则到期时直接return无法解散工人)
    if not _mod_mine_owned and _mod_mine_rent_end_day > 0.0:
        if WSData.system_counter >= _mod_mine_rent_end_day:
            print("[MapMod] 采矿场租期到期, 解散工人")
            _mod_mine_expire_rent()
            return
    if not _mod_mine_is_available():
        return
    if _mod_mine_workers.is_empty():
        return
    # 防御性检查: 移除与队伍/俘虏UID重复的工人 (防止存档数据异常导致队伍成员被当作工人处理)
    _mod_purge_duplicate_workers_daily(_mod_mine_workers, "采矿场")
    if _mod_mine_workers.is_empty():
        return
    print("[MapMod] 采矿场每日结算: workers=", _mod_mine_workers.size(), " depth=", _mod_mine_depth, " tool=", _mod_mine_tool_durability, " morale=", _mod_mine_morale, " water=", _mod_mine_water_level, " timber=", _mod_mine_timber_support)
    # 0.5 经营风口、趁势赶工、防停产与三段式托管日结
    var _mine_auto: Dictionary = EconomyFacilityAutoUtils.tick_facility_day("mine", {
        "owned": _mod_mine_owned,
        "capacity": _mod_mine_capacity,
        "workers_count": _mod_mine_workers.size(),
        "tool_durability": _mod_mine_tool_durability,
        "morale": _mod_mine_morale,
        "food_depleted": _mod_mine_food_depleted,
        "water_level": _mod_mine_water_level,
        "timber_support": _mod_mine_timber_support,
        "depth": _mod_mine_depth,
        "vein_stock": _mod_mine_vein_stock,
        "ore_stock": _mod_mine_ore_stock,
    }, _today)
    if not bool(_mine_auto["processed"]):
        return
    var _mine_patches: Dictionary = _mine_auto.get("patches", {})
    if _mine_patches.has("tool_durability"):
        _mod_mine_tool_durability = float(_mine_patches["tool_durability"])
    if _mine_patches.has("water_level"):
        _mod_mine_water_level = float(_mine_patches["water_level"])
    if _mine_patches.has("timber_support"):
        _mod_mine_timber_support = float(_mine_patches["timber_support"])
    if _mine_patches.has("ore_stock") and _mine_patches["ore_stock"] is Dictionary:
        _mod_mine_ore_stock = _mine_patches["ore_stock"].duplicate(true)
    # 1. 工具耐久扣减 (全员-5 × 风口/赶工损耗倍率, 下限0)
    _mod_mine_tool_durability = clampf(_mod_mine_tool_durability - 5.0 * float(_mine_auto.get("tool_wear_mult", 1.0)), 0.0, 100.0)
    # 2. 消耗粮食 (原版行军消耗系统, 2倍速率; 士气按"当日实际吃掉"的品质计算)
    var _food_result: Dictionary = _mod_consume_food_by_marching_system(_mod_mine_food, _mod_mine_workers)
    var _food_depleted_today: bool = bool(_food_result.get("depleted", false))
    if _food_depleted_today:
        _mod_mine_food_depleted = true
        _mod_mine_morale = clampf(_mod_mine_morale - 20.0, 0.0, 100.0)
        print("[MapMod] 采矿场粮食耗尽! 士气大幅下降")
    else:
        _mod_mine_food_depleted = false
        _mod_mine_morale = clampf(_mod_mine_morale + float(_food_result.get("morale_delta", 0.0)), 0.0, 100.0)
    # 3. 积水增加，与自动排水的预估使用同一数值。
    _mod_mine_water_level = clampf(_mod_mine_water_level + float(_mine_auto["water_increase"]), 0.0, 100.0)
    # 4. 木材支撑消耗 (每日 -= 深度×5)
    _mod_mine_timber_support = clampf(_mod_mine_timber_support - float(_mod_mine_depth) * 5.0, 0.0, 100.0)
    # 5. 透水判定: 积水>=80%当天停工0产出
    var _waterlogged: bool = _mod_mine_water_level >= EconomyFacilityAutoUtils.MINE_STOP_WATER_LEVEL
    if not _waterlogged:
        # 6. 计算产出 (含效率+士气+工具系数 × 风口/赶工倍率) - 浮点累加, 不截断
        var _raw_ore: Dictionary = _mod_mine_calc_daily_ore()
        var _m_out_mult: float = float(_mine_auto.get("output_mult", 1.0))
        var _m_silver_mult: float = float(_mine_auto.get("silver_mult", 1.0))
        _raw_ore["copper"] = float(_raw_ore.get("copper", 0.0)) * _m_out_mult
        _raw_ore["iron"] = float(_raw_ore.get("iron", 0.0)) * _m_out_mult
        _raw_ore["silver"] = float(_raw_ore.get("silver", 0.0)) * _m_out_mult * _m_silver_mult
        var _produced_total: float = float(_raw_ore.get("copper", 0.0)) + float(_raw_ore.get("iron", 0.0)) + float(_raw_ore.get("silver", 0.0))
        # 扣减当前层矿脉储量 (不恢复, 耗尽需加深)
        if _produced_total > 0.0:
            if _mod_mine_vein_stock >= _produced_total:
                _mod_mine_vein_stock -= _produced_total
            else:
                # 矿脉储量不足, 按比例缩减产出
                var _ratio: float = _mod_mine_vein_stock / _produced_total
                _raw_ore["copper"] = float(_raw_ore.get("copper", 0.0)) * _ratio
                _raw_ore["iron"] = float(_raw_ore.get("iron", 0.0)) * _ratio
                _raw_ore["silver"] = float(_raw_ore.get("silver", 0.0)) * _ratio
                _produced_total = _mod_mine_vein_stock
                _mod_mine_vein_stock = 0.0
                _mod_msg("当前矿层已挖空!需加深矿井才能继续产出", 4.0, false)
        # 浮点累加到存量 (不截断, 取出时取整)
        _mod_mine_ore_stock["copper"] = float(_mod_mine_ore_stock.get("copper", 0.0)) + float(_raw_ore.get("copper", 0.0))
        _mod_mine_ore_stock["iron"] = float(_mod_mine_ore_stock.get("iron", 0.0)) + float(_raw_ore.get("iron", 0.0))
        _mod_mine_ore_stock["silver"] = float(_mod_mine_ore_stock.get("silver", 0.0)) + float(_raw_ore.get("silver", 0.0))
        print("[MapMod] 采矿场产出矿石: ", _raw_ore, " 存量: ", _mod_mine_ore_stock, " 矿脉: ", _mod_mine_vein_stock)
    else:
        print("[MapMod] 采矿场透水停工! 积水=", _mod_mine_water_level)
        _mod_msg("采矿场积水严重,当天停工!", 3.0, false)
    # 7. 矿难(塌方)判定
    # 塌方概率 = 2% + 深度×1% - (支撑满100?-2%:0) + (支撑为0?+5%:0), 硬上限20%
    var _cave_in_rate: float = 0.02 + float(_mod_mine_depth) * 0.01
    if _mod_mine_timber_support >= 100.0:
        _cave_in_rate -= 0.02
    if _mod_mine_timber_support <= 0.0:
        _cave_in_rate += 0.05
    _cave_in_rate = maxf(_cave_in_rate, 0.0)
    # 硬上限: 无论深度多高, 矿难概率不超过20%
    _cave_in_rate = minf(_cave_in_rate, 0.20)
    if randf() < _cave_in_rate:
        # 塌方效果: 损失1-3名工人 (50%概率永久死亡, 50%受伤回队伍) + 损失10%矿石存量
        var _loss: int = (randi() % 3) + 1  # 1-3
        _loss = min(_loss, _mod_mine_workers.size())
        var _dead_count: int = 0
        var _injured_count: int = 0
        for _i in range(_loss):
            if not _mod_mine_workers.is_empty():
                var _victim_idx: int = _mod_mine_workers.size() - 1
                var _victim = _mod_mine_workers[_victim_idx]
                var _is_prisoner: bool = bool(_victim.get("is_prisoner", false))
                # 50%概率永久死亡(不回队伍), 50%受伤回队伍
                if randf() < 0.5:
                    _dead_count += 1
                    _mod_mine_workers.remove_at(_victim_idx)
                    if _is_prisoner:
                        print("[MapMod] 采矿场塌方: 俘虏永久死亡: ", _victim.get("name", "未知"))
                    else:
                        print("[MapMod] 采矿场塌方: 士兵永久死亡: ", _victim.get("name", "未知"))
                else:
                    _injured_count += 1
                    _mod_mine_return_worker_to_player(_victim_idx)
        # 损失10%矿石存量 (浮点运算, 不截断)
        _mod_mine_ore_stock["copper"] = float(_mod_mine_ore_stock.get("copper", 0.0)) * 0.9
        _mod_mine_ore_stock["iron"] = float(_mod_mine_ore_stock.get("iron", 0.0)) * 0.9
        _mod_mine_ore_stock["silver"] = float(_mod_mine_ore_stock.get("silver", 0.0)) * 0.9
        var _cave_msg: String = "矿难发生!塌方损失" + str(_loss) + "名工人"
        if _dead_count > 0:
            _cave_msg += "(其中" + str(_dead_count) + "人永久死亡)"
        _cave_msg += ", 矿石存量-10%"
        _mod_msg(_cave_msg, 4.0, false)
        print("[MapMod] 采矿场塌方! 损失工人=", _loss, " 死亡=", _dead_count, " 受伤=", _injured_count, " 概率=", _cave_in_rate)
        # 塌方后刷新队伍UI(受伤士兵已回填, 死亡已永久移除)
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)
    # 8. 逃跑判定 (士气<30则逃跑率×1.5)
    _mod_mine_check_escape(_food_depleted_today)

# ===================== MOD v3→v15: 采矿场镇压机制 =====================

# 计算采矿场当前镇压信息 (与伐木场同规则, 对称点数+按比例抵扣)
# 同一张星级点数表: 士兵出镇压值, 俘虏出被镇压值 (1星1/2星2/3星3/4星5/5星8)
# 逃跑率 = 基础率 × (1 - 镇压比); 镇压比钳0~1, 缺粮时镇压值减半
func _mod_mine_get_intimidation_info(_food_depleted: bool = false) -> Dictionary:
    var _soldier_intim: int = 0
    var _prisoner_count: int = 0
    var _prisoner_demand: int = 0
    for _worker in _mod_mine_workers:
        var _star: int = _mod_worker_star(_worker)
        if bool(_worker.get("is_prisoner", false)):
            _prisoner_count += 1
            _prisoner_demand += _mod_intim_star_points(_star)
            continue
        _soldier_intim += _mod_intim_star_points(_star)
    var _intim_effective: float = float(_soldier_intim) * (0.5 if _food_depleted else 1.0)
    var _ratio: float = 0.0
    if _prisoner_demand > 0:
        _ratio = clampf(_intim_effective / float(_prisoner_demand), 0.0, 1.0)
    var _level: int = 0
    if _ratio >= MOD_LUMBER_MILL_INTIM_FULL:
        _level = 2  # 满额
    elif _ratio >= MOD_LUMBER_MILL_INTIM_STRONG:
        _level = 1  # 过半
    var _req_full: int = _prisoner_demand
    return {"intimidation": _soldier_intim, "intim_effective": _intim_effective, "prisoners": _prisoner_count, "ratio": _ratio, "demand": _prisoner_demand, "req_full": _req_full, "level": _level, "guides": 0}


# 逃跑判定 + 意外死亡判定
# 逃跑: 俘虏一直会逃(低概率), 缺粮时更容易逃; 士兵仅缺粮时才逃, 4/5星不逃
# 意外死亡: 人数>40时触发, 全兵种共用, 台风天概率增加 (死亡率约为原走失率的一半, 永久死亡不回队伍)
# MOD v15: 镇压机制(对称点数+按比例抵扣) — 逃跑率=基础率×(1-镇压比), 镇压比钳0~1(缺粮时镇压值减半)
func _mod_mine_check_escape(_food_depleted: bool) -> void:
    var _escaped_count: int = 0
    var _dead_count: int = 0
    # MOD v3: 威压信息 (缺粮时威压比减半)
    var _intim: Dictionary = _mod_mine_get_intimidation_info(_food_depleted)
    # === 逃跑判定 ===
    var _i: int = _mod_mine_workers.size() - 1
    while _i >= 0:
        var _worker = _mod_mine_workers[_i]
        var _is_prisoner: bool = bool(_worker.get("is_prisoner", false))
        var _star: int = _mod_worker_star(_worker)
        var _escape_rate: float = 0.0
        if _is_prisoner:
            # 俘虏一直会逃(强制劳动), 基础2%
            _escape_rate = 0.02
            # 缺粮时更容易逃: 8% (翻4倍)
            if _food_depleted:
                _escape_rate = 0.08
            # MOD v15: 镇压按比例抵扣 — 逃跑率 = 基础率 × (1 - 镇压比); 7/10抵扣70%, 10/10完全不逃
            _escape_rate = _mod_escape_rate_after_suppression(_escape_rate, float(_intim.get("ratio", 0.0)))
        else:
            # 士兵仅缺粮时才逃, 4/5星不逃
            if _food_depleted:
                match _star:
                    1: _escape_rate = 0.06  # 1星6%
                    2: _escape_rate = 0.04  # 2星4%
                    3: _escape_rate = 0.02  # 3星2%
                    4: _escape_rate = 0.0   # 4星不逃
                    5: _escape_rate = 0.0   # 5星不逃
                    _: _escape_rate = 0.06
        # 士气<30则逃跑率+50%
        if _mod_mine_morale < 30.0 and _escape_rate > 0.0:
            _escape_rate *= 1.5
        # 判定
        if randf() < _escape_rate:
            _escaped_count += 1
            if _is_prisoner:
                _mod_mine_workers.remove_at(_i)
                print("[MapMod] 采矿场俘虏逃跑: ", _worker.get("name", "未知"))
            else:
                _mod_mine_return_worker_to_player(_i)
                print("[MapMod] 采矿场士兵逃跑(缺粮,回队伍): ", _worker.get("name", "未知"))
        _i -= 1
    # === 意外死亡判定 (人数>40时, 按星级递减, 台风天增加, 永久死亡不回队伍) ===
    var _worker_count: int = _mod_mine_workers.size()
    if _worker_count > 40:
        # 台风倍率
        var _typhoon_mult: float = 3.0 if _mod_typhoon_active else 1.0
        # 士气低落倍率
        var _morale_mult: float = 1.5 if _mod_mine_morale < 30.0 else 1.0
        var _j: int = _mod_mine_workers.size() - 1
        while _j >= 0:
            var _worker2 = _mod_mine_workers[_j]
            var _is_prisoner2: bool = bool(_worker2.get("is_prisoner", false))
            # 按星级递减的基础意外死亡率
            # 俘虏0.8%, 1星0.8%, 2星0.6%, 3星0.5%, 4星0.3%, 5星0.2%
            var _base_death_rate: float = 0.008  # 俘虏/1星默认
            if not _is_prisoner2:
                var _star2: int = _mod_worker_star(_worker2)
                match _star2:
                    1: _base_death_rate = 0.008
                    2: _base_death_rate = 0.006
                    3: _base_death_rate = 0.005
                    4: _base_death_rate = 0.003
                    5: _base_death_rate = 0.002
                    _: _base_death_rate = 0.008
            var _death_rate: float = _base_death_rate * _typhoon_mult * _morale_mult
            if randf() < _death_rate:
                _dead_count += 1
                # 意外死亡: 永久移除, 不回队伍
                _mod_mine_workers.remove_at(_j)
                if _is_prisoner2:
                    print("[MapMod] 采矿场俘虏意外死亡: ", _worker2.get("name", "未知"))
                else:
                    print("[MapMod] 采矿场士兵意外死亡(永久损失, star=", _mod_worker_star(_worker2), "): ", _worker2.get("name", "未知"))
            _j -= 1
    # === 汇总消息 ===
    if _escaped_count > 0 and _dead_count > 0:
        _mod_msg("采矿场有" + str(_escaped_count) + "名工人逃跑, " + str(_dead_count) + "名工人意外死亡", 3.0, false)
    elif _escaped_count > 0:
        _mod_msg("采矿场有" + str(_escaped_count) + "名工人逃跑", 3.0, false)
    elif _dead_count > 0:
        var _dead_msg: String = "采矿场有" + str(_dead_count) + "名工人意外死亡"
        if _mod_typhoon_active:
            _dead_msg += "(台风天)"
        _mod_msg(_dead_msg, 3.0, false)
    if _escaped_count > 0 or _dead_count > 0:
        # 逃跑/死亡后刷新队伍UI(逃跑的士兵已回填, 死亡的已永久移除)
        if is_instance_valid(player_team_node):
            player_team_node.refresh_team_info(false)

# MOD修复: 把矿石存量全部退回玩家背包 (租期到期用, 取整规则同"取出矿石")
# 返回退回的矿石总数(铜铁银整数部分), 浮点余数保留在场(下次租用延续)
func _mod_return_ore_to_player() -> int:
    var _player_goods: Array = WSData.get_player_goods()
    var _ores: Array = [
        {"key": "copper", "uid": MOD_MINE_ORE_COPPER_UID},
        {"key": "iron", "uid": MOD_MINE_ORE_IRON_UID},
        {"key": "silver", "uid": MOD_MINE_ORE_SILVER_UID},
    ]
    var _total: int = 0
    var _changed: bool = false
    for _ore in _ores:
        var _key: String = _ore["key"]
        var _uid: String = _ore["uid"]
        var _stock_f: float = float(_mod_mine_ore_stock.get(_key, 0.0))
        var _count: int = int(_stock_f)
        if _count <= 0:
            continue
        if GlobalBsPart.bs_part_dic.get(_uid, null) == null:
            continue
        var _found: bool = false
        for _goods_json in _player_goods:
            if _goods_json.get("item", {}).get("uid", "") == _uid:
                _goods_json["count"] = int(_goods_json.get("count", 0)) + _count
                _found = true
                break
        if not _found:
            _player_goods.append({"item": {"uid": _uid}, "count": _count})
        _mod_mine_ore_stock[_key] = _stock_f - float(_count)
        _total += _count
        _changed = true
    if _changed:
        GoodsUtils.organize_goods(_player_goods)
        WSData.save_my_goods(_player_goods)
        if _total > 0:
            _mod_msg_add_goods("矿石", _total)
    return _total

# 租期到期: 解散所有工人
# MOD修复: 到期不再吞物品 — 粮库食物退回背包, 矿石存量结算给玩家(取出规则同"取出矿石")
# MOD修复: 消息时长从0秒(不显示)改为5秒
# MOD修复: 批量回填(士兵一次入队/俘虏一次入capture) — 旧版逐人回填, 300人满员到期时会
#          触发300次UI刷新+300条消息(卡顿+刷屏); 现在只刷新一次UI, 只发一条汇总
func _mod_mine_expire_rent() -> void:
    var _soldier_list: Array = []
    var _capture: Array = WSData.get_capture()
    var _prisoner_back: int = 0
    for _worker in _mod_mine_workers:
        if not (_worker is Dictionary):
            continue
        if bool(_worker.get("is_prisoner", false)):
            _worker.erase("is_prisoner")
            _capture.append(_worker)
            _prisoner_back += 1
        else:
            _worker.erase("is_prisoner")
            _worker.erase("is_guide")
            _soldier_list.append(_worker)
    _mod_mine_workers.clear()
    if _prisoner_back > 0:
        WSData.update_capture(_capture)
    if not _soldier_list.is_empty():
        if is_instance_valid(player_team_node):
            player_team_node.add_soldier(_soldier_list)
        else:
            _mod_add_soldier_to_persistent(_soldier_list)
    # MOD修复: 粮库食物退回背包(此前留在场内且面板已锁死取不出, 玩家视角=物品消失)
    var _food_back: int = _mod_return_food_to_player(_mod_mine_food)
    # MOD修复: 矿石存量结算给玩家
    var _ore_back: int = _mod_return_ore_to_player()
    _mod_mine_capacity = 0
    _mod_mine_rent_end_day = -1.0
    var _msg: String = "采矿场租期已到,工人已解散"
    if not _soldier_list.is_empty() or _prisoner_back > 0:
        _msg += "(" + str(_soldier_list.size()) + "名士兵归队"
        if _prisoner_back > 0:
            _msg += ", " + str(_prisoner_back) + "名俘虏收回"
        _msg += ")"
    if _food_back > 0:
        _msg += "\n粮库食物" + str(_food_back) + "份已退回背包"
    if _ore_back > 0:
        _msg += "\n矿石" + str(_ore_back) + "个已入背包"
    _mod_msg(_msg, 5.0, false)
    print("[MapMod] 采矿场租期到期: 士兵=", _soldier_list.size(), " 俘虏=", _prisoner_back, " 退回食物=", _food_back, " 结算矿石=", _ore_back)
    # 到期后刷新队伍UI(士兵已回填)
    if is_instance_valid(player_team_node):
        player_team_node.refresh_team_info(false)

# ===================== 采矿场独有功能 =====================

# 加深矿井对话 (费用: 1→2用20万, 2→3用50万, 3→4用100万, 4→5用200万)
# 矿井维护子菜单 (加深/排水/木材支撑)
func _mod_mine_show_maintenance_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _msg: String = "矿井维护\n"
    _msg += "深度: " + str(_mod_mine_depth) + "层  "
    _msg += "积水: " + str(int(_mod_mine_water_level)) + "/100  "
    _msg += "支撑: " + str(int(_mod_mine_timber_support)) + "/100"
    var _option_list: Array = []
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "加深矿井", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要加深矿井。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "排水", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要处理矿井积水。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "补充木材支撑", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我要补充矿井的木材支撑。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "了解采矿场", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我想了解一下采矿场怎么运作。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回主菜单", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["返回。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

func _mod_mine_show_deepen_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _cost: int = _mod_mine_get_deepen_cost(_mod_mine_depth)
    var _msg: String = "加深矿井\n当前深度: " + str(_mod_mine_depth) + "层"
    _msg += "\n当前矿层剩余: " + str(int(_mod_mine_vein_stock)) + "/5000"
    _msg += "\n加深到第" + str(_mod_mine_depth + 1) + "层需" + str(_cost) + "金币"
    _msg += "\n新层满储量5000, 不恢复, 耗尽需再次加深"
    _msg += "\n深度越深矿难/积水更严重, 但矿层无限"
    var _option_list: Array = []
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "确认加深(" + str(_cost) + "金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["确认加深矿井到第" + str(_mod_mine_depth + 1) + "层。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 加深矿井费用计算 (1-4层固定, 5层起按公式递增)
func _mod_mine_get_deepen_cost(_current_depth: int) -> int:
    match _current_depth:
        1: return 150000
        2: return 350000
        3: return 700000
        4: return 1400000
        # 5层起每层递增70%
        var _n: return int(1400000.0 * pow(1.7, float(_current_depth - 4)))
        _: return int(1400000.0 * pow(1.7, float(_current_depth - 4)))

# 执行加深矿井
func _mod_mine_do_deepen() -> void:
    var _cost: int = _mod_mine_get_deepen_cost(_mod_mine_depth)
    var _player_money: int = WSData.get_player_money()
    if _player_money < _cost:
        _mod_msg("金币不足,无法加深!", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    WSData.update_money(-_cost, false)
    _mod_mine_depth += 1
    _mod_mine_vein_stock = MOD_MINE_VEIN_MAX  # 新层满储量5000
    _mod_msg("矿井已加深到" + str(_mod_mine_depth) + "层!\n花费" + str(_cost) + "金币\n新矿层储量: 5000")
    print("[MapMod] 采矿场加深矿井: depth=", _mod_mine_depth, " cost=", _cost, " vein=", _mod_mine_vein_stock)
    _mod_mine_dialogue_active = false
    _mod_mine_return_to_main()

# 排水对话 (费用: 每1%积水=深度×150金)
func _mod_mine_show_drain_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    var _water_pct: int = int(_mod_mine_water_level)
    var _cost_per_pct: int = _mod_mine_depth * 150
    var _total_cost: int = _water_pct * _cost_per_pct
    var _msg: String = "矿井排水\n当前积水: " + str(_water_pct) + "/100"
    _msg += "\n每1%排水费用: 深度" + str(_mod_mine_depth) + "×150=" + str(_cost_per_pct) + "金"
    if _water_pct >= 80:
        _msg += "\n[警告]积水严重,已停工!"
    if _water_pct > 0:
        _msg += "\n排干全部积水需" + str(_total_cost) + "金币"
    else:
        _msg += "\n无积水,无需排水"
    var _option_list: Array = []
    if _water_pct > 0:
        _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "排干全部积水(" + str(_total_cost) + "金币)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["排干全部积水。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 执行排水
func _mod_mine_do_drain() -> void:
    var _water_pct: int = int(_mod_mine_water_level)
    if _water_pct <= 0:
        _mod_msg("无积水,无需排水")
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    var _cost_per_pct: int = _mod_mine_depth * 150
    var _total_cost: int = _water_pct * _cost_per_pct
    var _player_money: int = WSData.get_player_money()
    if _player_money < _total_cost:
        _mod_msg("金币不足,无法排水!", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    WSData.update_money(-_total_cost, false)
    _mod_mine_water_level = 0.0
    _mod_msg("已排干积水!\n花费" + str(_total_cost) + "金币")
    print("[MapMod] 采矿场排水: pct=", _water_pct, " cost=", _total_cost)
    _mod_mine_dialogue_active = false
    _mod_mine_return_to_main()

# 木材支撑对话 (每根木材+5支撑, 每日消耗深度×5)
func _mod_mine_show_timber_dialog() -> void:
    _mod_mine_dialogue_active = true
    _mod_dialogue_start_time = Time.get_ticks_msec() / 1000.0
    # 统计玩家背包中的木材 (普通木材commodity_0013)
    var _player_wood: int = 0
    var _player_goods: Array = WSData.get_player_goods()
    for _entry in _player_goods:
        var _uid: String = _entry.get("item", {}).get("uid", "")
        if _uid == "commodity_0013":
            _player_wood += int(_entry.get("count", 0))
    var _msg: String = "补充木材支撑\n当前支撑: " + str(int(_mod_mine_timber_support)) + "/100"
    _msg += "\n每根木材+5支撑, 每日消耗深度×5"
    _msg += "\n背包木材: " + str(_player_wood) + "根"
    if _mod_mine_timber_support >= 100.0:
        _msg += "\n支撑已满,无需补充"
    elif _player_wood <= 0:
        _msg += "\n无木材可补充"
    var _option_list: Array = []
    if _player_wood > 0 and _mod_mine_timber_support < 100.0:
        # MOD修复: 与执行上限统一用ceil — 支撑97-99时放1根木可达100(执行处clamp封顶),
        # 原floor+1会显示"最多1根"但执行按floor=0拒绝, 显示与行为不一致
        var _max_add: int = min(_player_wood, ceili((100.0 - _mod_mine_timber_support) / 5.0))
        if _max_add > 0:
            _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入5根木材(+25支撑)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["放入5根木材。"]}]})
            _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放入10根木材(+50支撑)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["放入10根木材。"]}]})
            _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "放满支撑(最多" + str(_max_add) + "根)", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["把能放的木材都放进去。"]}]})
    _option_list.append({"otype": DialogueConstants.OPTION_TYPE_ENUM.TALK, "oname": "返回", "turn": DialogueConstants.SPEAKER_ENUM.A, "content": [{"clist": ["我再考虑考虑。"]}]})
    var _options: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list,
    }
    var _greeting: Dictionary = {
        "step_type": DialogueConstants.STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": "mod_mine_manager",
        "content": [{"clist": [_msg]}],
        "next": _options,
    }
    var _right_info: Dictionary = {
        "leader_uid": "mod_mine_manager",
        "leader_name": "采矿场管理员",
        "leader_gender": BSSoldierConstants.GENDER_ENUM.MALE,
    }
    dialogue_interface_node.cshow()
    GlobalTempData.update_dialogue_info(WSData.get_player_team_node().get_dialogue_info(), _right_info)
    dialogue_interface_node.init(_greeting, WSData.get_player_team_node().get_dialogue_info(), _right_info)

# 执行补充木材支撑 (每根+5支撑, 从玩家背包扣除木材commodity_0013)
func _mod_mine_do_supply_timber(_count: int) -> void:
    var _player_goods: Array = WSData.get_player_goods()
    # 统计玩家背包中的木材索引和总数
    var _wood_indices: Array = []
    var _wood_total: int = 0
    for _i in range(_player_goods.size()):
        var _entry = _player_goods[_i]
        var _uid: String = _entry.get("item", {}).get("uid", "")
        if _uid == "commodity_0013":
            _wood_indices.append(_i)
            _wood_total += int(_entry.get("count", 0))
    # 计算实际可放入数量 (受支撑上限和背包木材量限制)
    # MOD修复: floor→ceil, 与对话框显示统一 — 不足5的尾差允许放最后1根, clamp封顶100不超限
    var _max_by_support: int = ceili((100.0 - _mod_mine_timber_support) / 5.0)
    var _actual: int = min(_count, _wood_total, _max_by_support)
    if _actual <= 0:
        _mod_msg("无法补充木材: 木材不足或支撑已满", 3.0, false)
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    # 从玩家背包扣除木材
    var _remaining: int = _actual
    while _remaining > 0 and not _wood_indices.is_empty():
        var _idx: int = _wood_indices[0]
        var _entry = _player_goods[_idx]
        var _count_in_entry: int = int(_entry.get("count", 0))
        if _count_in_entry <= _remaining:
            _remaining -= _count_in_entry
            _player_goods.remove_at(_idx)
            _wood_indices.remove_at(0)
            # 更新后续索引
            for _j in range(_wood_indices.size()):
                if _wood_indices[_j] > _idx:
                    _wood_indices[_j] -= 1
        else:
            _entry["count"] = _count_in_entry - _remaining
            _remaining = 0
    # 增加木材支撑 (每根+5)
    _mod_mine_timber_support = clampf(_mod_mine_timber_support + float(_actual) * 5.0, 0.0, 100.0)
    GoodsUtils.organize_goods(_player_goods)
    WSData.save_my_goods(_player_goods)
    _mod_msg("补充木材" + str(_actual) + "根\n支撑+" + str(_actual * 5) + "\n当前支撑" + str(int(_mod_mine_timber_support)) + "/100")
    print("[MapMod] 采矿场补充木材: count=", _actual, " support=", _mod_mine_timber_support)
    _mod_mine_dialogue_active = false
    _mod_mine_return_to_main()

# 处理采矿场对话结束 (由_on_dialogue_interface_finish调用)
func _mod_mine_handle_dialogue_finish() -> void:
    var _oname: String = dialogue_interface_node.last_selected_oname
    print("[MapMod][采矿场] 对话结束路由: oname=", _oname)
    if is_instance_valid(special_build_interface_node) and special_build_interface_node.visible:
        special_build_interface_node.unchoose_charactar_card()
    # 入口选项
    if _oname == "租用采矿场":
        _mod_mine_dialogue_active = false
        _mod_mine_show_rent_dialog()
        return
    if _oname == "购买采矿场":
        _mod_mine_dialogue_active = false
        _mod_mine_show_buy_dialog()
        return
    if _oname == "了解采矿场":
        _mod_mine_dialogue_active = false
        _mod_mine_show_tutorial_dialog()
        return
    if _oname == "管理工人":
        _mod_mine_dialogue_active = false
        _mod_mine_show_manage_workers_dialog()
        return
    if _oname == "管理粮库":
        _mod_mine_dialogue_active = false
        _mod_mine_show_manage_food_dialog()
        return
    if _oname == "取出矿石":
        _mod_mine_dialogue_active = false
        _mod_mine_take_ore()
        return
    if _oname == "补给工具":
        _mod_mine_dialogue_active = false
        _mod_mine_show_supply_tools_dialog()
        return
    if _oname == "矿井维护":
        _mod_mine_dialogue_active = false
        _mod_mine_show_maintenance_dialog()
        return
    if _oname == "返回主菜单":
        _mod_mine_dialogue_active = false
        _mod_mine_show_manager_dialog()
        return
    if _oname == "加深矿井":
        _mod_mine_dialogue_active = false
        _mod_mine_show_deepen_dialog()
        return
    if _oname == "排水":
        _mod_mine_dialogue_active = false
        _mod_mine_show_drain_dialog()
        return
    if _oname == "补充木材支撑":
        _mod_mine_dialogue_active = false
        _mod_mine_show_timber_dialog()
        return
    if _oname == "查看状态":
        _mod_mine_dialogue_active = false
        _mod_mine_show_status_dialog()
        return
    # 租用选项
    if _oname == "租用1天(1500金币)":
        _mod_mine_dialogue_active = false
        _mod_mine_do_rent(1, 1500, 30)
        return
    if _oname == "租用7天(18000金币)":
        _mod_mine_dialogue_active = false
        _mod_mine_do_rent(7, 18000, 80)
        return
    if _oname == "租用30天(80000金币)":
        _mod_mine_dialogue_active = false
        _mod_mine_do_rent(30, 80000, 150)
        return
    if _oname == "租用90天(180000金币)":
        _mod_mine_dialogue_active = false
        _mod_mine_do_rent(90, 180000, 220)
        return
    if _oname == "确认购买(150万金币)":
        _mod_mine_dialogue_active = false
        _mod_mine_do_buy()
        return
    # 补给工具确认
    if _oname == "确认补给工具(50金/把)":
        _mod_mine_dialogue_active = false
        _mod_mine_do_supply_tools()
        return
    # 加深矿井确认 (动态费用, 用begins_with匹配)
    if _oname.begins_with("确认加深"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_deepen()
        return
    # 排水确认 (动态费用, 用begins_with匹配)
    if _oname.begins_with("排干全部积水"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_drain()
        return
    # 木材支撑选项
    if _oname == "放入5根木材(+25支撑)":
        _mod_mine_dialogue_active = false
        _mod_mine_do_supply_timber(5)
        return
    if _oname == "放入10根木材(+50支撑)":
        _mod_mine_dialogue_active = false
        _mod_mine_do_supply_timber(10)
        return
    if _oname.begins_with("放满支撑"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_supply_timber(99999)  # 大数, 由 min() 在内部收敛
        return
    # 工人管理子菜单路由
    if _oname == "派士兵工作":
        _mod_mine_dialogue_active = false
        _mod_mine_show_send_soldier_dialog()
        return
    if _oname == "派俘虏工作":
        _mod_mine_dialogue_active = false
        _mod_mine_show_send_prisoner_dialog()
        return
    if _oname == "召回全部士兵":
        _mod_mine_dialogue_active = false
        _mod_mine_do_recall_soldiers()
        return
    if _oname == "召回全部俘虏":
        _mod_mine_dialogue_active = false
        _mod_mine_do_recall_prisoners()
        return
    # 粮库管理子菜单路由
    if _oname == "放入粮食":
        _mod_mine_dialogue_active = false
        _mod_mine_show_put_food_dialog()
        return
    if _oname == "取出全部粮食":
        _mod_mine_dialogue_active = false
        _mod_mine_do_take_food()
        return
    # 派士兵数量选择路由 (固定数量用精确匹配, 全部用 begins_with 处理动态后缀)
    if _oname == "派10名士兵":
        _mod_mine_dialogue_active = false
        _mod_mine_do_send_soldiers(10)
        return
    if _oname == "派50名士兵":
        _mod_mine_dialogue_active = false
        _mod_mine_do_send_soldiers(50)
        return
    if _oname == "派100名士兵":
        _mod_mine_dialogue_active = false
        _mod_mine_do_send_soldiers(100)
        return
    if _oname.begins_with("派全部士兵"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_send_soldiers(99999)  # 大数, 由 min() 在内部收敛
        return
    # 派俘虏数量选择路由
    if _oname == "派10名俘虏":
        _mod_mine_dialogue_active = false
        _mod_mine_do_send_prisoners(10)
        return
    if _oname == "派50名俘虏":
        _mod_mine_dialogue_active = false
        _mod_mine_do_send_prisoners(50)
        return
    if _oname.begins_with("派全部俘虏"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_send_prisoners(99999)  # 大数, 由 min() 在内部收敛
        return
    # 放入粮食数量选择路由 (MOD v11: 选项名带点数后缀, 用前缀匹配)
    if _oname.begins_with("放入50份"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_put_food(50)
        return
    if _oname.begins_with("放入100份"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_put_food(100)
        return
    if _oname.begins_with("放入500份"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_put_food(500)
        return
    # MOD v11: 智能放入 — 补足到目标天数(份数在显示时已算好, 重新按当前状态计算)
    if _oname.begins_with("放入够"):
        _mod_mine_dialogue_active = false
        var _days_target: int = _oname.split("够")[1].split("天")[0].to_int()
        if _days_target <= 0:
            _days_target = 30
        var _daily_rt: int = _mod_mine_calc_daily_food()
        if _daily_rt <= 0:
            _mod_msg("无工人不消耗粮食, 无需放入", 3.0, false)
        else:
            var _need_rt: int = maxi(_daily_rt * _days_target - _mod_get_edible_food_points(_mod_mine_food), 0)
            if _need_rt <= 0:
                _mod_msg("存粮已够" + str(_days_target) + "天, 无需放入")
            else:
                var _bag_pts_rt: int = _mod_get_edible_food_points(WSData.get_player_goods())
                var _bag_cnt_rt: int = _mod_mine_count_player_food()
                if _bag_pts_rt <= 0 or _bag_cnt_rt <= 0:
                    _mod_msg("背包无可食用粮食", 3.0, false)
                else:
                    var _avg_rt: float = float(_bag_pts_rt) / float(_bag_cnt_rt)
                    _mod_mine_do_put_food(ceili(_need_rt / maxf(_avg_rt, 1.0)))
        return
    if _oname.begins_with("放入全部粮食"):
        _mod_mine_dialogue_active = false
        _mod_mine_do_put_food(99999)  # 大数, 由 min() 在内部收敛
        return
    # 返回管理子菜单 (根据上下文回到工人管理或粮库管理)
    if _oname == "返回管理":
        _mod_mine_dialogue_active = false
        if _mod_mine_manage_context == "food":
            _mod_mine_show_manage_food_dialog()
        else:
            _mod_mine_show_manage_workers_dialog()
        return
    # 教程结束
    if _oname == "明白了":
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    # 告辞/返回 → 回入口或关闭
    if _oname == "告辞":
        _mod_mine_dialogue_active = false
        # 关闭采矿场面板
        if mod_mine_interface_node != null and is_instance_valid(mod_mine_interface_node):
            mod_mine_interface_node.hide_interface()
        return
    if _oname == "返回":
        _mod_mine_dialogue_active = false
        _mod_mine_return_to_main()
        return
    _mod_mine_dialogue_active = false


# ============================================================
# 以下为补全的缺失函数 (55个原版函数 + 1个mod新增 _mod_init_mine)
# ============================================================
# ============================================================
# 类别 1: 伐木场辅助函数 (1个, 原版行4818)
# 注: mod版用 _mod_lumber_mill_consume_food_with_morale 替代此函数
# ============================================================

# 消耗伐木场食物 (顺序扣除, 不做士气判定)
func _mod_lumber_mill_consume_food(_amount: int) -> void:
    var _remaining: int = _amount
    while _remaining > 0 and not _mod_lumber_mill_food.is_empty():
        var _entry = _mod_lumber_mill_food[0]
        var _count: int = int(_entry.get("count", 0))
        if _count <= _remaining:
            _remaining -= _count
            _mod_lumber_mill_food.remove_at(0)
        else:
            _entry["count"] = _count - _remaining
            _remaining = 0

    # 此处无需任何拍卖行相关处理 (旧代码引用的_mod_auction_orig_goods等变量已删除)

# 初始化伐木场状态 (从存档恢复) - 原版行6662
func _mod_init_lumber_mill(_world_data: Dictionary) -> void:
    var _old_tick: int = int(EconomyFacilityAutoUtils.get_facility_state("lumber")["last_tick_day"])
    _mod_last_lm_settlement_day = int(_world_data.get("mod_last_lm_settlement_day", _old_tick))
    _mod_last_lm_regen_day = int(_world_data.get("mod_last_lm_regen_day", _mod_last_lm_settlement_day))
    if _world_data.has("mod_lumber_mill_owned"):
        _mod_lumber_mill_owned = bool(_world_data.get("mod_lumber_mill_owned", false))
    if _world_data.has("mod_lumber_mill_rent_end_day"):
        _mod_lumber_mill_rent_end_day = float(_world_data.get("mod_lumber_mill_rent_end_day", -1.0))
    if _world_data.has("mod_lumber_mill_capacity"):
        _mod_lumber_mill_capacity = int(_world_data.get("mod_lumber_mill_capacity", 0))
    if _world_data.has("mod_lumber_mill_workers"):
        var _workers_data = _world_data.get("mod_lumber_mill_workers", [])
        _mod_lumber_mill_workers = _workers_data.duplicate(true) if _workers_data is Array else []
    if _world_data.has("mod_lumber_mill_food"):
        var _food_data = _world_data.get("mod_lumber_mill_food", [])
        _mod_lumber_mill_food = _food_data.duplicate(true) if _food_data is Array else []
    if _world_data.has("mod_lumber_mill_wood"):
        _mod_lumber_mill_wood = float(_world_data.get("mod_lumber_mill_wood", 0.0))
    if _world_data.has("mod_lumber_mill_food_depleted"):
        _mod_lumber_mill_food_depleted = bool(_world_data.get("mod_lumber_mill_food_depleted", false))
    if _world_data.has("mod_lumber_mill_prisoners_out"):
        _mod_lumber_mill_prisoners_out = int(_world_data.get("mod_lumber_mill_prisoners_out", 0))
    # MOD修复: 加载v2变量 — 之前这些变量被保存但从未加载, 导致每次读档后重置为默认值
    if _world_data.has("mod_lumber_mill_forest_stock"):
        _mod_lumber_mill_forest_stock = float(_world_data.get("mod_lumber_mill_forest_stock", MOD_LUMBER_MILL_FOREST_MAX))
    if _world_data.has("mod_lumber_mill_tool_durability"):
        _mod_lumber_mill_tool_durability = float(_world_data.get("mod_lumber_mill_tool_durability", 100.0))
    if _world_data.has("mod_lumber_mill_morale"):
        _mod_lumber_mill_morale = float(_world_data.get("mod_lumber_mill_morale", 50.0))
    print("[MapMod] 伐木场初始化: owned=", _mod_lumber_mill_owned, " rent_end=", _mod_lumber_mill_rent_end_day, " capacity=", _mod_lumber_mill_capacity, " workers=", _mod_lumber_mill_workers.size(), " wood=", _mod_lumber_mill_wood, " forest=", _mod_lumber_mill_forest_stock, " tool=", _mod_lumber_mill_tool_durability, " morale=", _mod_lumber_mill_morale)
    # 调试: 遍历物品数据库查找木材类物品
    if GlobalBsPart.bs_part_dic != null:
        for _uid in GlobalBsPart.bs_part_dic.keys():
            var _part = GlobalBsPart.bs_part_dic.get(_uid)
            if _part != null:
                var _name = str(_part.get("name", ""))
                if _name.find("木") >= 0 or _name.find("材") >= 0 or _uid.find("wood") >= 0 or _uid.find("timber") >= 0:
                    print("[MapMod] DEBUG 物品库发现木材类: uid=", _uid, " name=", _name, " price=", _part.get("price", 0))

# 初始化台风状态 (从存档恢复 / 新游戏) - 原版行6707
func _mod_init_typhoon(_world_data: Dictionary) -> void:
    # 从存档恢复台风状态
    if _world_data.has("mod_typhoon_active"):
        _mod_typhoon_active = bool(_world_data.get("mod_typhoon_active", false))
    if _world_data.has("mod_typhoon_end_day"):
        _mod_typhoon_end_day = float(_world_data.get("mod_typhoon_end_day", -1.0))
    if _world_data.has("mod_typhoon_prev_weather"):
        _mod_typhoon_prev_weather = int(_world_data.get("mod_typhoon_prev_weather", 0))
    # 校验: 台风应已结束但存档标记为active(玩家多日未玩), 先结束台风并扣除物资损失
    if _mod_typhoon_active and _mod_typhoon_end_day > 0.0 and _mod_typhoon_end_day <= WSData.system_counter:
        print("[MapMod] 台风在加载时已过期(end_day=", _mod_typhoon_end_day, " <= counter=", WSData.system_counter, "), 自动结束")
        _mod_end_typhoon()
    # 台风进行中: 恢复暴雨
    if _mod_typhoon_active:
        _mod_apply_typhoon_weather()
        print("[MapMod] 台风状态恢复: active=true end_day=", _mod_typhoon_end_day)
    print("[MapMod] 台风初始化完成: active=", _mod_typhoon_active, " end_day=", _mod_typhoon_end_day)


# ============================================================
# 类别 3: 台风系统函数 (3个)
# ============================================================

# 每日检查台风事件 - 原版行6731
# 固定概率系统: 非台风期每天9.5%概率触发, 台风持续2天后自动结束
func _mod_check_typhoon_daily() -> void:
    if _mod_typhoon_active:
        # 台风进行中: 检查是否该结束
        if _mod_typhoon_end_day > 0.0 and WSData.system_counter >= _mod_typhoon_end_day:
            _mod_end_typhoon()
    else:
        # 非台风期: 每天9.5%概率触发台风
        if randf() < MOD_TYPHOON_DAILY_CHANCE:
            _mod_start_typhoon()

# 开始台风 - 原版行6748
func _mod_start_typhoon() -> void:
    _mod_typhoon_active = true
    _mod_typhoon_end_day = WSData.system_counter + MOD_TYPHOON_DURATION_DAYS
    # 记录当前天气(用于台风结束后恢复)
    if is_instance_valid(weather_executor_node):
        _mod_typhoon_prev_weather = int(weather_executor_node.current_weather)
    _mod_apply_typhoon_weather()
    _mod_msg("台风来袭!港口已封锁,暴雨肆虐中...", 4.0, false)
    print("[MapMod] 台风开始: end_day=", _mod_typhoon_end_day)

# 结束台风 - 原版行6761
func _mod_end_typhoon() -> void:
    _mod_typhoon_active = false
    # 恢复台风前的天气(视觉 + 天气执行器内部状态)
    if is_instance_valid(weather_executor_node):
        change_weather(_mod_typhoon_prev_weather)
        weather_executor_node.current_weather = _mod_typhoon_prev_weather
    # 物资损失(仅影响在岛上的玩家)
    _mod_apply_typhoon_damage()
    _mod_msg("台风已过,港口恢复通行", 4.0, false)
    print("[MapMod] 台风结束, 港口恢复")

# 强制暴雨特效 (台风期间) - 原版行6777
func _mod_apply_typhoon_weather() -> void:
    if is_instance_valid(mwb_rain_root_node):
        mwb_rain_root_node.update_weather(MWorldConstants.WEATHER_TYPE_ENUM.BIG_RAIN)
    if is_instance_valid(mw_top_box_node):
        mw_top_box_node.update_weather(MWorldConstants.WEATHER_TYPE_ENUM.BIG_RAIN)
    if is_instance_valid(player_team_node):
        player_team_node.open_weather_light2d()
    if is_instance_valid(weather_executor_node):
        weather_executor_node.current_weather = MWorldConstants.WEATHER_TYPE_ENUM.BIG_RAIN

# 台风物资损失 (仅影响在岛上的玩家, 通过传送标志判断) - 原版行6788
func _mod_apply_typhoon_damage() -> void:
    if not is_instance_valid(player_team_node):
        return
    # 仅影响在岛上的玩家 (通过港口传送标志判断, 不依赖坐标)
    if not _mod_player_on_island:
        print("[MapMod] 台风物资损失: 玩家不在岛屿, 跳过")
        return
    # 金钱损失: 当前金钱的0%-3%
    var _player_money: int = WSData.get_player_money()
    var _money_loss_rate: int = CommonUtils.random_num2(0, 3)
    var _money_loss: int = int(_player_money * _money_loss_rate / 100.0)
    if _money_loss > 0:
        WSData.update_money(-_money_loss, false)
        _mod_msg("台风肆虐,损失金币: " + str(_money_loss), 3.0, false)
    # 食物损失: 遍历玩家物品, 找FOOD类型, 每种损失3%
    var _player_goods: Array = WSData.get_player_goods()
    var _food_loss_total: int = 0
    for _goods_json in _player_goods:
        if not (_goods_json is Dictionary):
            continue
        var _item_json = _goods_json.get("item", null)
        if _item_json == null or not (_item_json is Dictionary):
            continue
        var _uid: String = _item_json.get("uid", "")
        if _uid.is_empty():
            continue
        var _etype = WeaponTypeConstants.get_etype(_uid)
        if _etype == WeaponTypeConstants.EQUIPMENT_TYPE_ENUM.FOOD:
            var _count: int = int(_goods_json.get("count", 0))
            var _loss: int = int(float(_count) * 0.03)
            if _loss > 0:
                _goods_json["count"] = _count - _loss
                _food_loss_total += _loss
    if _food_loss_total > 0:
        GoodsUtils.organize_goods(_player_goods)
        WSData.save_my_goods(_player_goods)
        _mod_msg("台风肆虐,损失食物: " + str(_food_loss_total), 3.0, false)
    print("[MapMod] 台风物资损失: money=", _money_loss, " food=", _food_loss_total)

# ============================================================
# 类别 4: 采矿场初始化函数 (1个, mod新增)
# 参考 _mod_init_lumber_mill 结构, 初始化采矿场状态变量
# ============================================================

# 初始化采矿场状态 (从存档恢复) - mod新增
func _mod_init_mine(_world_data: Dictionary) -> void:
    if _world_data.has("mod_mine_owned"):
        _mod_mine_owned = bool(_world_data.get("mod_mine_owned", false))
    if _world_data.has("mod_mine_rent_end_day"):
        _mod_mine_rent_end_day = float(_world_data.get("mod_mine_rent_end_day", -1.0))
    if _world_data.has("mod_mine_capacity"):
        _mod_mine_capacity = int(_world_data.get("mod_mine_capacity", 0))
    if _world_data.has("mod_mine_workers"):
        var _workers_data = _world_data.get("mod_mine_workers", [])
        _mod_mine_workers = _workers_data.duplicate(true) if _workers_data is Array else []
    if _world_data.has("mod_mine_food"):
        var _food_data = _world_data.get("mod_mine_food", [])
        _mod_mine_food = _food_data.duplicate(true) if _food_data is Array else []
    if _world_data.has("mod_mine_food_depleted"):
        _mod_mine_food_depleted = bool(_world_data.get("mod_mine_food_depleted", false))
    if _world_data.has("mod_mine_prisoners_out"):
        _mod_mine_prisoners_out = int(_world_data.get("mod_mine_prisoners_out", 0))
    if _world_data.has("mod_mine_tool_durability"):
        _mod_mine_tool_durability = float(_world_data.get("mod_mine_tool_durability", 100.0))
    if _world_data.has("mod_mine_morale"):
        _mod_mine_morale = float(_world_data.get("mod_mine_morale", 50.0))
    if _world_data.has("mod_mine_ore_stock"):
        var _ore_data = _world_data.get("mod_mine_ore_stock", {})
        if _ore_data is Dictionary:
            _mod_mine_ore_stock = _ore_data.duplicate(true)
            # 旧格式兼容: 如果有ore(单一矿石格式), 按比例拆分为铜铁银
            if _mod_mine_ore_stock.has("ore") and not _mod_mine_ore_stock.has("copper"):
                var _old_ore: float = float(_mod_mine_ore_stock.get("ore", 0.0))
                _mod_mine_ore_stock.erase("ore")
                _mod_mine_ore_stock["copper"] = _old_ore * 0.5
                _mod_mine_ore_stock["iron"] = _old_ore * 0.3
                _mod_mine_ore_stock["silver"] = _old_ore - _old_ore * 0.5 - _old_ore * 0.3
                if _old_ore > 0:
                    print("[MapMod] 采矿场旧格式矿石拆分: ore=", _old_ore, " -> copper/iron/silver")
            # 清理旧的gold字段
            _mod_mine_ore_stock.erase("gold")
        else:
            _mod_mine_ore_stock = {"copper": 0.0, "iron": 0.0, "silver": 0.0}
    if _world_data.has("mod_mine_vein_stock"):
        _mod_mine_vein_stock = float(_world_data.get("mod_mine_vein_stock", MOD_MINE_VEIN_MAX))
    if _world_data.has("mod_mine_depth"):
        _mod_mine_depth = int(_world_data.get("mod_mine_depth", 1))
    if _world_data.has("mod_mine_timber_support"):
        _mod_mine_timber_support = float(_world_data.get("mod_mine_timber_support", 100.0))
    if _world_data.has("mod_mine_water_level"):
        _mod_mine_water_level = float(_world_data.get("mod_mine_water_level", 0.0))
    var _old_tick: int = int(EconomyFacilityAutoUtils.get_facility_state("mine")["last_tick_day"])
    _mod_last_mine_settlement_day = int(_world_data.get("mod_last_mine_settlement_day", _old_tick))
    # 刷新粮库总量缓存 (由_food数组汇总)
    _mod_mine_food_total = 0
    for _food_entry in _mod_mine_food:
        if _food_entry is Dictionary:
            _mod_mine_food_total += int(_food_entry.get("count", 0))
    print("[MapMod] 采矿场初始化: owned=", _mod_mine_owned, " rent_end=", _mod_mine_rent_end_day, " capacity=", _mod_mine_capacity, " workers=", _mod_mine_workers.size(), " depth=", _mod_mine_depth, " vein=", _mod_mine_vein_stock)


# ============================================================
# 类别 5: 铸钱厂初始化函数 (mod新增)
# ============================================================

# 初始化铸钱厂状态 (从存档恢复) - mod新增
# v32: 数据改为"每村独立"(loc_code -> 该村数据); 旧档(单份全局数据)自动迁移到第一个铸钱厂村庄
func _mod_init_mint(_world_data: Dictionary) -> void:
    var saved_contract = _world_data.get("mint_contract", {})
    _mint_contract = saved_contract.duplicate(true) if saved_contract is Dictionary else {}
    _mod_mint_loc_data.clear()
    _mod_mint_current_loc = ""
    _mod_mint_slots = []
    _mod_mint_today_income = 0
    _mod_mint_total_income = 0
    _mod_last_mint_settlement_day = -1
    _mod_mint_legacy_ore = 0
    _mod_mint_legacy_wood = 0

    # ===== v32存档: 各村独立数据 =====
    if _world_data.has("mod_mint_loc_data"):
        var _saved: Dictionary = _world_data.get("mod_mint_loc_data", {})
        for _loc_code in _saved.keys():
            var _d = _saved[_loc_code]
            if not (_d is Dictionary):
                continue
            var _entry: Dictionary = _mod_mint_loc_entry(str(_loc_code))
            _entry["report"] = str(_d.get("report", "尚未日结"))
            _entry["slots"] = _mod_mint_migrate_slots(_d.get("slots", []))
            _entry["today_income"] = int(_d.get("today_income", 0))
            _entry["total_income"] = int(_d.get("total_income", 0))
            _entry["last_day"] = int(_d.get("last_day", -1))
            _entry["legacy_ore"] = int(_d.get("legacy_ore", 0))
            _entry["legacy_wood"] = int(_d.get("legacy_wood", 0))
        print("[MapMod] 铸钱厂初始化(v32每村独立): 村数=", _mod_mint_loc_data.size())
        return

    # ===== 旧存档迁移: 单份全局数据 → 归入第一个建有铸钱厂的村庄 =====
    var _legacy_slots: Array = _mod_mint_migrate_slots(_world_data.get("mod_mint_slots", []))
    var _legacy_today: int = int(_world_data.get("mod_mint_today_income", 0))
    var _legacy_total: int = int(_world_data.get("mod_mint_total_income", 0))
    # 旧档迁移: 钱匣(旧厂仓模型的钱)并入首槽 money(等玩家来取)
    var _legacy_money: int = int(_world_data.get("mod_mint_money_box", 0))
    if _legacy_money > 0:
        if _legacy_slots.is_empty():
            _legacy_slots.append({"ore": 0, "ingot": 0, "wood": 0, "out_ingot": 0, "money": _legacy_money})
        else:
            _legacy_slots[0]["money"] = int(_legacy_slots[0].get("money", 0)) + _legacy_money
    var _target_loc: String = _mod_mint_first_mint_loc()
    if _target_loc == "":
        # 无铸钱厂村庄: 暂存到第一个领地(避免旧档数据丢失), 建厂后开面板即绑定使用
        var _fiefs: Array = SoldierUtils.get_player_fief_code_list()
        _target_loc = str(_fiefs[0]) if _fiefs.size() > 0 else ""
    if _target_loc == "":
        print("[MapMod] 铸钱厂旧档迁移: 无可用村庄, 旧数据暂不迁移")
        return
    var _entry2: Dictionary = _mod_mint_loc_entry(_target_loc)
    _entry2["slots"] = _legacy_slots
    _entry2["today_income"] = _legacy_today
    _entry2["total_income"] = _legacy_total
    # 旧档迁移: 厂仓(铜矿/木材)折算进空槽, 折不完的下次开面板退回背包
    var _legacy_ore_f: float = float(_world_data.get("mod_mint_copper_stock", 0.0))
    var _legacy_wood: int = int(_world_data.get("mod_mint_wood_stock", 0))
    for _slot: Dictionary in _legacy_slots:
        if _legacy_ore_f < 1.0 and _legacy_wood <= 0:
            break
        if int(_slot.get("ore", 0)) <= 0 and int(_slot.get("ingot", 0)) <= 0\
        and int(_slot.get("out_ingot", 0)) <= 0 and int(_slot.get("money", 0)) <= 0:
            var _fill_ore: int = mini(int(_legacy_ore_f), _mod_mint_input_cap_for_loc(_target_loc))
            var _fill_wood: int = mini(_legacy_wood, 2)
            _slot["ore"] = _fill_ore
            _slot["wood"] = _fill_wood
            _legacy_ore_f -= float(_fill_ore)
            _legacy_wood -= _fill_wood
    _entry2["legacy_ore"] = maxi(int(_legacy_ore_f), 0)
    _entry2["legacy_wood"] = maxi(_legacy_wood, 0)
    print("[MapMod] 铸钱厂旧档迁移(v32): → 村庄 ", _target_loc, " slots=", _legacy_slots.size(), " total_income=", _legacy_total, " legacy_return=(ore ", _entry2["legacy_ore"], ", wood ", _entry2["legacy_wood"], ")")


# ============================================================
# MOD v3: 矿场与伐木场共用风口/赶工/快售/三段式托管回调
# ============================================================
func _mod_facility_on_sprint(_ft: String) -> void:
    var _res: Dictionary = EconomyFacilityAutoUtils.trigger_sprint(_ft)
    _mod_facility_show_action_result(_ft, "sprint", bool(_res["ok"]), str(_res["msg"]))


func _mod_facility_on_quick_sell(_ft: String) -> void:
    var _res: Dictionary
    if _ft == "mine":
        _res = EconomyFacilityAutoUtils.execute_quick_sell(_ft, _mod_mine_ore_stock)
        if bool(_res["ok"]):
            _mod_mine_ore_stock = _res["remaining_stock"]
    else:
        _res = EconomyFacilityAutoUtils.execute_quick_sell(_ft, _mod_lumber_mill_wood)
        if bool(_res["ok"]):
            _mod_lumber_mill_wood = float(_res["remaining_stock"])
    var _ok: bool = bool(_res["ok"])
    var _message: String = "商队快售 +%d 德里" % int(_res["net_payout"]) if _ok else "暂无可售库存。"
    if _res.get("market_cash_capped", false):
        _message = "商行只够买%d件，收到%d德里。余货留仓。" % [_res.units, _res.net_payout] if _ok else "商行现钱不够，货物已留仓。"
    _mod_facility_show_action_result(_ft, "quick_sell", _ok, _message)


func _mod_facility_on_mode_changed(_mode: String, _ft: String) -> void:
    var _owned: bool = _mod_mine_owned if _ft == "mine" else _mod_lumber_mill_owned
    var _cap: int = _mod_mine_capacity if _ft == "mine" else _mod_lumber_mill_capacity
    var _res: Dictionary = EconomyFacilityAutoUtils.set_mode(_ft, _mode, _owned, _cap)
    var _ok: bool = bool(_res["ok"])
    var _message: String = "已切换为「%s」" % EconomyFacilityAutoUtils.get_mode_label(_mode) if _ok else str(_res["reason"])
    _mod_facility_show_action_result(_ft, _mode, _ok, _message)


func _mod_facility_show_action_result(_ft: String, _action: String, _ok: bool, _message: String) -> void:
    var _panel: Control
    if _ft == "mine":
        _mod_mine_refresh_panel()
        _panel = mod_mine_interface_node
    else:
        _mod_lumber_mill_refresh_panel()
        _panel = mod_lumber_mill_interface_node
    if is_instance_valid(_panel) and _panel.is_visible_in_tree():
        _panel.show_auto_action_result(_action, _ok, _message)
    else:
        _mod_msg(_message, 2.5, _ok)


func _mod_facility_on_reserve_toggled(_enabled: bool, _ft: String) -> void:
    EconomyFacilityAutoUtils.set_reserve_auto_repair(_ft, _enabled)
    if _ft == "mine":
        _mod_mine_refresh_panel()
    else:
        _mod_lumber_mill_refresh_panel()


# ================================================================ 交付三：手机端大地图【军师令】与分队名册 HUD
var _mod_moyan_cmd_btn: Button = null
var _mod_squad_roster_btn: Button = null
var _mod_dock_toggle_btn: Button = null
var _mod_moyan_alert_btn: Button = null
var _mod_dock_collapsed: bool = false
var _mod_dock_buttons: Array = []
var _mod_moyan_guide_banner: PanelContainer = null
var _mod_moyan_hud_box: VBoxContainer = null
var _mod_moyan_modal_layer: Control = null
var _mod_moyan_actions: PanelContainer = null


func _mod_init_moyan_command_hud() -> void:
    if Engine.is_editor_hint() or not is_instance_valid(button_root_node):
        return
    if is_instance_valid(_mod_moyan_cmd_btn):
        return
    var _parent: Control = button_root_node.get_node_or_null("RTSpace") as Control
    if not is_instance_valid(_parent):
        _parent = button_root_node

    _mod_dock_buttons.clear()
    _mod_dock_collapsed = false

    # 顶部紧凑收纳开关（军务 ▾ / 军务 ▸），未来新增大地图经营入口可直接挂入 _mod_dock_buttons
    var _dock_btn: Button = EconomyUiKit.make_variant_button("军务 ▾", EconomyUiKit.BTN_SLATE, Vector2(132, 28))
    _dock_btn.name = "MoyanDockToggleBtn"
    _dock_btn.add_theme_font_size_override("font_size", 13)
    EconomyPixelUiHelper.wire_button_juice(_dock_btn)
    _dock_btn.pressed.connect(_mod_toggle_command_dock)
    _parent.add_child(_dock_btn)
    _dock_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    _dock_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _dock_btn.offset_left = -148
    _dock_btn.offset_right = -16
    _dock_btn.offset_top = 220
    _dock_btn.offset_bottom = 248
    _mod_dock_toggle_btn = _dock_btn

    var _flag_icon: Texture2D = EconomyUiKit.icon("marker_flag", "message_common_icon_24")
    var _btn: Button = EconomyUiKit.make_variant_button("军师令", EconomyUiKit.BTN_GOLD, Vector2(132, 44), _flag_icon)
    _btn.name = "MoyanCommandToggleBtn"
    EconomyPixelUiHelper.wire_button_juice(_btn)
    _btn.pressed.connect(_mod_on_moyan_command_btn_pressed)
    _parent.add_child(_btn)
    _btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    _btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _btn.offset_left = -148
    _btn.offset_right = -16
    _btn.offset_top = 252
    _btn.offset_bottom = 296
    _mod_moyan_cmd_btn = _btn
    _mod_dock_buttons.append(_btn)

    var _squad_icon: Texture2D = EconomyUiKit.small_icon("persion_icon_24")
    var roster: Button = EconomyUiKit.make_variant_button("分队", EconomyUiKit.BTN_COMPACT_SELL, Vector2(132, 44), _squad_icon)
    roster.name = "SquadRoster"
    EconomyPixelUiHelper.wire_button_juice(roster)
    roster.pressed.connect(_open_squad_roster)
    _parent.add_child(roster)
    roster.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    roster.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    roster.offset_left = -148
    roster.offset_right = -16
    roster.offset_top = 300
    roster.offset_bottom = 344
    _mod_squad_roster_btn = roster
    _mod_dock_buttons.append(roster)

    var _alert_icon: Texture2D = EconomyUiKit.small_icon("message_common_icon_24")
    var _alert_btn: Button = EconomyUiKit.make_variant_button("军情", EconomyUiKit.BTN_SLATE, Vector2(132, 40), _alert_icon)
    _alert_btn.name = "MoyanAlertBtn"
    EconomyPixelUiHelper.wire_button_juice(_alert_btn)
    _alert_btn.pressed.connect(_open_moyan_advisor_modal)
    _parent.add_child(_alert_btn)
    _alert_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    _alert_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _alert_btn.offset_left = -148
    _alert_btn.offset_right = -16
    _alert_btn.offset_top = 348
    _alert_btn.offset_bottom = 388
    _mod_moyan_alert_btn = _alert_btn
    _mod_dock_buttons.append(_alert_btn)

    var _comm_icon: Texture2D = EconomyUiKit.small_icon("money_icon_24")
    var _comm_btn: Button = EconomyUiKit.make_variant_button("商贸", EconomyUiKit.BTN_GOLD, Vector2(132, 40), _comm_icon)
    _comm_btn.name = "CommerceOverviewBtn"
    EconomyPixelUiHelper.wire_button_juice(_comm_btn)
    _comm_btn.pressed.connect(_open_commerce_overview_modal)
    _parent.add_child(_comm_btn)
    _comm_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    _comm_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _comm_btn.offset_left = -148
    _comm_btn.offset_right = -16
    _comm_btn.offset_top = 392
    _comm_btn.offset_bottom = 432
    _mod_dock_buttons.append(_comm_btn)
    _mod_refresh_moyan_alert_badge()

    # 点选和弹窗属于当前场景，重新进图不恢复未确认的命令。
    if not _mod_moyan_active_mode().is_empty():
        _mod_close_moyan_map_mode()


func _mod_toggle_command_dock() -> void:
    _mod_dock_collapsed = not _mod_dock_collapsed
    for _b in _mod_dock_buttons:
        if is_instance_valid(_b):
            _b.visible = not _mod_dock_collapsed
    if is_instance_valid(_mod_dock_toggle_btn):
        _mod_dock_toggle_btn.text = "军务 ▸" if _mod_dock_collapsed else "军务 ▾"


func _mod_sync_moyan_guide_banner(active: bool) -> void:
    if not active:
        if is_instance_valid(_mod_moyan_guide_banner):
            _mod_moyan_guide_banner.queue_free()
            _mod_moyan_guide_banner = null
        return
    if not is_instance_valid(button_root_node):
        return
    if not is_instance_valid(_mod_moyan_guide_banner):
        var _banner := PanelContainer.new()
        _banner.name = "MoyanGuideBanner"
        _banner.add_theme_stylebox_override("panel", EconomyUiKit.parchment_card_style(8.0))
        _banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _banner.z_index = 40
        button_root_node.add_child(_banner)
        _banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
        _banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
        _banner.offset_left = -280
        _banner.offset_right = 280
        _banner.offset_top = 160
        _banner.offset_bottom = 196
        var _lbl := EconomyPixelUiHelper.make_label(
            "军师令已开 · 第 1 步：点选地图上的我方分队，再点目标城村/匪队/商队下令",
            14,
            EconomyUiKit.COLOR_DARK_TEXT,
            true
        )
        _lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _banner.add_child(_lbl)
        _mod_moyan_guide_banner = _banner


func _mod_on_moyan_command_btn_pressed() -> void:
    _mod_hide_moyan_actions()
    var _res: Dictionary = EconomyMoyanCommandUtils.toggle_map_command_mode_from_ws()
    if _res.get("active", false):
        _mod_msg("军师令已开启。点选自己的分队，再点友队、敌队或城村。", 3.0, false)
    elif not _res.get("ok", false):
        _mod_msg("救治墨言并安顿后可使用军师令。", 3.0, false)
    if is_instance_valid(_mod_moyan_cmd_btn):
        _mod_moyan_cmd_btn.text = str(_res.get("label", "军师令"))
    _mod_sync_moyan_guide_banner(bool(_res.get("active", false)))


func _mod_moyan_active_mode() -> Dictionary:
    var market: Dictionary = WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY, {})
    var state: Dictionary = market.get(EconomyMoyanCommandUtils.MOYAN_KEY, {})
    var mode: Dictionary = state.get("map_cmd_mode", {})
    return mode if state.get("unlocked", false) and mode.get("active", false) else {}


func _mod_hide_moyan_actions() -> void:
    if is_instance_valid(_mod_moyan_guide_banner):
        _mod_moyan_guide_banner.visible = not _mod_moyan_active_mode().is_empty()
    if is_instance_valid(_mod_moyan_modal_layer):
        _mod_moyan_modal_layer.hide()
        _mod_moyan_modal_layer.queue_free()
        _mod_moyan_modal_layer = null
    if is_instance_valid(_mod_moyan_actions):
        _mod_moyan_actions.hide()
        _mod_moyan_actions.queue_free()
        _mod_moyan_actions = null


func _mod_create_modal_layer(panel_name: String, title_text: String, min_w: float, on_close: Callable) -> Dictionary:
    var layer := Control.new()
    layer.name = panel_name + "Backdrop"
    layer.set_anchors_preset(Control.PRESET_FULL_RECT)
    layer.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.z_index = 60
    layer.z_as_relative = false
    button_root_node.add_child(layer)
    _mod_moyan_modal_layer = layer
    if is_instance_valid(_mod_moyan_guide_banner):
        _mod_moyan_guide_banner.visible = false

    var dim := ColorRect.new()
    dim.name = "DimMask"
    dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    dim.color = Color(0.04, 0.03, 0.02, 0.54)
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    dim.gui_input.connect(func(ev: InputEvent):
        if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
            EconomyPixelUiHelper.play_leather_close()
            on_close.call()
    )
    layer.add_child(dim)

    var center := CenterContainer.new()
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(center)

    var panel := PanelContainer.new()
    panel.name = panel_name
    panel.custom_minimum_size = Vector2(min_w, 0)
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    panel.add_theme_stylebox_override("panel", EconomyUiKit.frame_style(18.0))
    center.add_child(panel)
    _mod_moyan_actions = panel

    var root_box := VBoxContainer.new()
    root_box.add_theme_constant_override("separation", 10)
    panel.add_child(root_box)

    var header_bar := PanelContainer.new()
    header_bar.add_theme_stylebox_override("panel", EconomyUiKit.title_bar_style(12.0, 6.0))
    root_box.add_child(header_bar)

    var header_row := HBoxContainer.new()
    header_row.add_theme_constant_override("separation", 8)
    header_bar.add_child(header_row)

    var title := EconomyPixelUiHelper.make_label(title_text, 18, EconomyUiKit.COLOR_ACCENT, true)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.clip_text = true
    header_row.add_child(title)

    var close_btn := EconomyUiKit.make_close_button()
    close_btn.custom_minimum_size = Vector2(36, 36)
    close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    close_btn.pressed.connect(func():
        EconomyPixelUiHelper.play_leather_close()
        on_close.call()
    )
    header_row.add_child(close_btn)

    return {"layer": layer, "panel": panel, "box": root_box, "title": title}


func _mod_reset_moyan_ui() -> void:
    _mod_hide_moyan_actions()
    _mod_sync_moyan_guide_banner(false)
    if is_instance_valid(_mod_moyan_cmd_btn):
        _mod_moyan_cmd_btn.text = "军师令"


func _mod_close_moyan_map_mode() -> void:
    EconomyMoyanCommandUtils.exit_map_command_mode(EconomyMarketBgUtils.get_state())
    _mod_reset_moyan_ui()


func _mod_moyan_squad_ready(squad: MWTeam, hero_uid: String) -> bool:
    return is_instance_valid(squad) and squad.available_for_squad_battle()         and not EconomyDispatchUtils.hero_has_dispatch(hero_uid)         and not EconomyMoyanCommandUtils.is_squad_locked(EconomyMarketBgUtils.get_state(), hero_uid)


func _mod_friendly_target_kind(target: MWTeam) -> String:
    if not target is MWTeamVillager or not target.is_appointed_squad():
        return ""
    var uid: String = target.json.appointed_leader_uid
    if EconomyMoyanCommandUtils.is_squad_locked(EconomyMarketBgUtils.get_state(), uid) or EconomyDispatchUtils.hero_has_dispatch(uid):
        return ""
    var cart := EconomySelfCaravanUtils.moving_cart(target)
    if not cart.is_empty():
        if cart.has("escort_uid") and target.field_battle_enemy() != null:
            return "friendly_battle"
        return "caravan_or_cart"
    if target.field_battle_enemy() != null:
        return "friendly_battle"
    return "friendly_squad" if target.available_for_squad_battle() else ""


func _mod_moyan_validate_target(hero_uid: String, target) -> MWTeam:
    if hero_uid.is_empty():
        _mod_msg("先点选要派出的分队。", 2.0, false)
        return null
    var squad: MWTeam = DialogueCustomUtils._get_appointed_team_node(hero_uid)
    if not _mod_moyan_squad_ready(squad, hero_uid):
        _mod_close_moyan_map_mode()
        _mod_msg("分队已不可用，请重新选择。", 2.0, false)
        return null
    var ready: bool = is_instance_valid(target) and not target.is_queued_for_deletion() and target.is_inside_tree()
    if ready and target is MWTeam:
        ready = target.is_visible_in_tree() and target != squad
        if ready:
            ready = not _mod_friendly_target_kind(target).is_empty() if target.is_appointed_squad() else squad.can_target_squad_enemy(target)
    if not ready:
        _mod_msg("目标已离场或当前不可追击，请重新选择。", 2.0, false)
        return null
    if (squad.global_position.y > MWTeamVillager.REGION_SPLIT_Y) != (target.global_position.y > MWTeamVillager.REGION_SPLIT_Y):
        _mod_msg("分队与目标隔海，无法直接前往。", 3.0, false)
        return null
    return squad


func _mod_moyan_target(target: Node2D, kind: String, uid: String) -> void:
    if not is_instance_valid(button_root_node):
        return
    _mod_hide_moyan_actions()
    var tap := EconomyMoyanCommandUtils.handle_map_tap_in_command_mode(EconomyMarketBgUtils.get_state(), kind, uid, true)
    if not tap.handled_by_moyan or tap.actions.is_empty():
        return
    var squad := _mod_moyan_validate_target(tap.selected_squad_uid, target)
    if squad == null:
        return
    var modal := _mod_create_modal_layer("MoyanActions", "军师令 · " + str(squad.json.get("team_name", "分队")), 320.0, _mod_close_moyan_map_mode)
    var panel: PanelContainer = modal.panel
    var box: VBoxContainer = modal.box
    var action_root: Control = box
    if tap.actions.size() > 4:
        var scroll := ScrollContainer.new()
        scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        scroll.scroll_deadzone = 10
        scroll.custom_minimum_size = Vector2(288, minf(320, get_viewport_rect().size.y * 0.50))
        box.add_child(scroll)
        action_root = VBoxContainer.new()
        action_root.add_theme_constant_override("separation", 8)
        action_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        scroll.add_child(action_root)
    var idx := 0
    for action in tap.actions + [{"id": "cancel", "label": "取消军师令"}]:
        var variant := EconomyUiKit.BTN_DANGER if action.id == "cancel" else (EconomyUiKit.BTN_PRIMARY if idx == 0 else EconomyUiKit.BTN_SLATE)
        var button := EconomyUiKit.make_variant_button(action.label, variant, Vector2(260, 44))
        button.name = action.id
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        EconomyPixelUiHelper.wire_button_juice(button)
        action_root.add_child(button)
        button.pressed.connect(_mod_moyan_confirm.bind(panel, squad, tap.selected_squad_uid, target, action.id))
        idx += 1


func _mod_moyan_confirm(panel, squad, hero_uid: String, target, action: String) -> void:
    if not is_instance_valid(panel) or panel != _mod_moyan_actions:
        return
    _mod_hide_moyan_actions()
    if action == "cancel" or _mod_moyan_active_mode().get("selected_squad_uid") != hero_uid:
        _mod_close_moyan_map_mode()
        return
    var current := _mod_moyan_validate_target(hero_uid, target)
    if current == null or current != squad:
        return
    if action in ["support", "escort", "supply", "relieve", "rotate", "rest", "lend", "return"]:
        if action == "escort" and EconomySelfCaravanUtils.moving_cart(target).is_empty():
            _mod_msg("车队已到站，请重新选择。", 3.0, false)
        elif not current is MWTeamVillager or not current.issue_field_order(action, target):
            var diag: Dictionary = current.diagnose_field_order(action, target) if current is MWTeamVillager else {}
            var reason_cn: String = str(diag.get("reason_cn", ""))
            _mod_msg(reason_cn if not reason_cn.is_empty() else "请检查已有护卫、分队任务、巡区和返程粮。", 3.0, false)
        else:
            _mod_msg("分队已出发，到达后执行军令。", 2.0, false)
        _mod_close_moyan_map_mode()
        return
    if current is MWTeamVillager:
        current.clear_field_order()
    if current is MWTeamVillager and action != "pursue":
        current.mod_replenish_target = ""
        current.mod_replenish_state = "none"
        current.mod_replenish_paused = false
    if action == "pursue":
        current.change_status_to_pursue()
        current.set_move_target_node(target)
        current.set_move_target(target.global_position)
        current.moyan_pursuit = true
        _mod_msg("已命令分队追击敌队。", 2.0, false)
    else:
        current.reset_move_target_node()
        current.json.behavior_data = {
            "patrol_origin_position": target.global_position, "patrol_radius": 450,
            "move_distance_interval": [30, 80], "no_attack_lords": action == "avoid_lords",
        }
        current.json.ai_task = []
        current.change_status_to_thinking()
        _mod_msg("已命令分队前往目标附近巡逻。", 2.0, false)
    _mod_close_moyan_map_mode()


func _open_squad_roster(hero_uid: String = "") -> void:
    # 仅关闭旧弹窗，不再误销毁正在进行中的军师令点选状态
    _mod_hide_moyan_actions()
    if not is_instance_valid(button_root_node):
        return
    if not is_instance_valid(player_team_node) or player_team_node.is_in_location or player_team_node.get_current_battle_id() != "":
        _mod_msg("请在大地图安全处整队。", 2.0, false)
        return
    var modal := _mod_create_modal_layer(
        "SquadRosterModal",
        "分队名册与任命" if hero_uid.is_empty() else "选择随行士兵 · 最多十人",
        420.0,
        _mod_hide_moyan_actions
    )
    var box: VBoxContainer = modal.box
    var title: Label = modal.title

    var _tip := EconomyPixelUiHelper.make_label(
        "提示：任命随行英雄带队后，点右侧「军师令」可派分队护送商队、巡逻或送粮。",
        13,
        Color(0.92, 0.85, 0.72, 1.0),
        true
    )
    box.add_child(_tip)

    var scroll_frame := PanelContainer.new()
    scroll_frame.add_theme_stylebox_override("panel", EconomyUiKit.wood_inset_style(10.0))
    box.add_child(scroll_frame)

    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.scroll_deadzone = 10
    scroll.custom_minimum_size = Vector2(380, minf(250, get_viewport_rect().size.y * 0.36))
    scroll_frame.add_child(scroll)

    var rows := VBoxContainer.new()
    rows.add_theme_constant_override("separation", 8)
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(rows)

    if hero_uid.is_empty():
        var captions := {"escort": "随车护送", "rest": "驻点休整", "resume_post": "返回原岗", "rotate": "前往替岗", "relieve": "接防", "support": "接应", "supply": "送粮", "lend": "借兵", "return": "归建"}
        for node in WSData.team_node_info.values():
            if not is_instance_valid(node) or not node is MWTeamVillager or node.is_queued_for_deletion() or not node.is_appointed_squad():
                continue
            var active: MWTeamVillager = node
            var task: String = captions.get(active.json.get("field_order", {}).get("action", ""), "在外")
            if active.json.get("behavior_data", {}).has("cover_for"):
                task = "替岗中"
            if EconomySelfCaravanUtils.is_leading_live(active.json.appointed_leader_uid):
                task = "带商队"
            if active.get_current_battle_id() != "":
                task = "接战中"
            var card := PanelContainer.new()
            card.add_theme_stylebox_override("panel", EconomyUiKit.parchment_card_style(10.0))
            rows.add_child(card)
            var card_box := VBoxContainer.new()
            card_box.add_theme_constant_override("separation", 6)
            card.add_child(card_box)
            var food_days := float(active.json.food_stock_value) / maxf(0.01, active.team_info.get_npc_food_consume_day())
            var _huid: String = str(active.json.get("appointed_leader_uid", ""))
            var _locked: bool = EconomyMoyanCommandUtils.is_squad_locked(EconomyMarketBgUtils.get_state(), _huid)
            var _top_row := HBoxContainer.new()
            _top_row.add_theme_constant_override("separation", 6)
            card_box.add_child(_top_row)
            var line := EconomyPixelUiHelper.make_label(
                "%s%s · %s · 伤%d · 粮%.1f天" % ["[锁] " if _locked else "", active.json.team_name, task, active.team_info.hurt_nop, food_days],
                14,
                EconomyUiKit.COLOR_BAD if food_days < 2.0 else EconomyUiKit.COLOR_DARK_TEXT,
                true
            )
            line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            _top_row.add_child(line)
            var _lock_btn := EconomyUiKit.make_variant_button("解锁" if _locked else "锁定", EconomyUiKit.BTN_SLATE, Vector2(64, 30))
            _lock_btn.add_theme_font_size_override("font_size", 12)
            EconomyPixelUiHelper.wire_button_juice(_lock_btn)
            _lock_btn.pressed.connect(func():
                EconomyMoyanCommandUtils.toggle_squad_lock_from_ws(_huid)
                _open_squad_roster()
            )
            _top_row.add_child(_lock_btn)
            if active.json.get("field_order", {}).get("action") == "escort" and active.get_current_battle_id() == "":
                _roster_choice(card_box, "结束护送，恢复原任务", _stop_cart_guard.bind(active.json.uid, active.json.field_order.cart_id), EconomyUiKit.BTN_DANGER)
        for entry in DialogueCustomUtils.get_appointable_hero_list():
            _roster_choice(rows, "任命 · " + str(entry.name), _open_squad_roster.bind(entry.uid), EconomyUiKit.BTN_PRIMARY)
        if rows.get_child_count() == 0:
            title.text = "需要一名可独立带队的随行英雄"
            var empty_lbl := EconomyPixelUiHelper.make_label("暂无在外分队或可任命随行英雄。", 15, Color(0.95, 0.90, 0.78), true)
            empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            rows.add_child(empty_lbl)
    else:
        _roster_choice(rows, "单独出发", _appoint_from_map.bind(hero_uid, ""), EconomyUiKit.BTN_GOLD)
        for entry in DialogueCustomUtils.get_appointable_soldier_list():
            _roster_choice(rows, "%s × %d" % [entry.name, mini(10, entry.count)], _appoint_from_map.bind(hero_uid, entry.uid), EconomyUiKit.BTN_SLATE)
    # 标题栏已有原生 X 关闭键，且支持点击外部遮罩关闭，不再堆叠冗余红色底栏



func _open_moyan_advisor_modal() -> void:
    _mod_hide_moyan_actions()
    if not is_instance_valid(button_root_node):
        return
    var _st: Dictionary = EconomyMarketBgUtils.get_state()
    var modal := _mod_create_modal_layer(
        "MoyanAdvisorModal",
        "墨言军情与一键调度",
        470.0,
        _mod_hide_moyan_actions
    )
    var box: VBoxContainer = modal.box
    var _cur_stance: String = EconomyMoyanCommandUtils.get_army_stance_from_ws(_st)
    var _stance_hdr := EconomyPixelUiHelper.make_label("全军姿态（一键切换，未锁定分队同步生效）：", 13, Color(0.92, 0.85, 0.72, 1.0), true)
    box.add_child(_stance_hdr)

    var _stance_row := HFlowContainer.new()
    _stance_row.add_theme_constant_override("h_separation", 6)
    _stance_row.add_theme_constant_override("v_separation", 6)
    box.add_child(_stance_row)
    var _stances: Array = [
        [EconomyMoyanCommandUtils.STANCE_CONVERGE_ASSAULT, "围杀强敌"],
        [EconomyMoyanCommandUtils.STANCE_PICK_ISOLATED, "专打孤敌"],
        [EconomyMoyanCommandUtils.STANCE_PIN_AND_REINFORCE, "缠敌待援"],
        [EconomyMoyanCommandUtils.STANCE_PROTECT_TRADE_FIEF, "护商守土"],
    ]
    for _pair in _stances:
        var _sid: String = str(_pair[0])
        var _slbl: String = str(_pair[1])
        var _var: String = EconomyUiKit.BTN_GOLD if _sid == _cur_stance else EconomyUiKit.BTN_SLATE
        var _sb := EconomyUiKit.make_variant_button(_slbl, _var, Vector2(102, 34))
        _sb.add_theme_font_size_override("font_size", 13)
        EconomyPixelUiHelper.wire_button_juice(_sb)
        _sb.pressed.connect(func():
            EconomyMoyanCommandUtils.apply_army_stance_from_ws(_sid)
            _mod_msg("已切换全军姿态为「%s」。" % _slbl, 2.0, false)
            _open_moyan_advisor_modal()
        )
        _stance_row.add_child(_sb)

    var _alerts: Array = EconomyMoyanCommandUtils.collect_tactical_alerts(_st)
    var _alert_hdr := EconomyPixelUiHelper.make_label("实时军情预警（共 %d 条）：" % _alerts.size(), 13, EconomyUiKit.COLOR_ACCENT, true)
    box.add_child(_alert_hdr)

    var _scroll_frame := PanelContainer.new()
    _scroll_frame.add_theme_stylebox_override("panel", EconomyUiKit.wood_inset_style(8.0))
    box.add_child(_scroll_frame)
    var _scroll := ScrollContainer.new()
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _scroll.custom_minimum_size = Vector2(420, minf(150, get_viewport_rect().size.y * 0.22))
    _scroll_frame.add_child(_scroll)
    var _list := VBoxContainer.new()
    _list.add_theme_constant_override("separation", 6)
    _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _scroll.add_child(_list)

    if _alerts.is_empty():
        var _ok_lbl := EconomyPixelUiHelper.make_label("全境商路与分队运转平稳，暂无紧急军情。", 14, Color(0.90, 0.85, 0.72, 1.0), true)
        _ok_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _list.add_child(_ok_lbl)
    else:
        for _al in _alerts:
            var _card := PanelContainer.new()
            _card.add_theme_stylebox_override("panel", EconomyUiKit.parchment_card_style(8.0))
            var _c_col: Color = EconomyUiKit.COLOR_BAD if str(_al.get("severity", "")) == "high" else EconomyUiKit.COLOR_DARK_TEXT
            var _al_lbl := EconomyPixelUiHelper.make_label(str(_al.get("text", "")), 13, _c_col, true)
            _card.add_child(_al_lbl)
            _list.add_child(_card)

    var _batch_hdr := EconomyPixelUiHelper.make_label("一键批量军师令（跳过已锁定分队）：", 13, Color(0.92, 0.85, 0.72, 1.0), true)
    box.add_child(_batch_hdr)
    var _batch_row := HFlowContainer.new()
    _batch_row.add_theme_constant_override("h_separation", 8)
    _batch_row.add_theme_constant_override("v_separation", 6)
    box.add_child(_batch_row)
    var _batches: Array = [
        ["recall_low_supply", "一键补粮休整", EconomyUiKit.BTN_COMPACT_BUY],
        ["auto_escort_caravans", "一键护航商队", EconomyUiKit.BTN_GOLD],
        ["converge_nearby", "一键附近合围", EconomyUiKit.BTN_GOLD],
        ["rally_all", "一键全军归拢", EconomyUiKit.BTN_SLATE],
    ]
    for _bp in _batches:
        var _bid: String = str(_bp[0])
        var _blbl: String = str(_bp[1])
        var _bvar: String = str(_bp[2])
        var _bb := EconomyUiKit.make_variant_button(_blbl, _bvar, Vector2(134, 38))
        _bb.add_theme_font_size_override("font_size", 13)
        EconomyPixelUiHelper.wire_button_juice(_bb)
        _bb.pressed.connect(func():
            var _res := EconomyMoyanCommandUtils.dispatch_batch_order(_bid, _st)
            _mod_msg(str(_res.get("summary", "")), 2.5, false)
            _mod_refresh_moyan_alert_badge()
            _open_moyan_advisor_modal()
        )
        _batch_row.add_child(_bb)


func _mod_refresh_moyan_alert_badge() -> void:
    if not is_instance_valid(_mod_moyan_alert_btn):
        return
    var _st: Dictionary = EconomyMarketBgUtils.get_state()
    var _alerts: Array = EconomyMoyanCommandUtils.collect_tactical_alerts(_st)
    var _n: int = _alerts.size()
    _mod_moyan_alert_btn.text = ("军情(%d)" % _n) if _n > 0 else "军情"


func _open_commerce_overview_modal(keep_scroll: int = 0) -> void:
    _mod_hide_moyan_actions()
    if not is_instance_valid(button_root_node):
        return
    var _st: Dictionary = EconomyMarketBgUtils.get_state()
    var _emp: Dictionary = EconomySelfCaravanUtils.get_commercial_empire_summary(_st)
    var modal := _mod_create_modal_layer(
        "CommerceOverviewModal",
        "商贸与财政总览",
        490.0,
        _mod_hide_moyan_actions
    )
    var box: VBoxContainer = modal.box
    var _sum_card := PanelContainer.new()
    _sum_card.add_theme_stylebox_override("panel", EconomyUiKit.wood_inset_style(8.0))
    box.add_child(_sum_card)
    var _sum_text := "在役商队 %d 支  ·  托管据点 %d 处  ·  合伙分号 %d 家\n车队管理倍率 %.2fx  ·  商会累进维护费 %d 德里/趟  ·  累计调度费 %d 德里" % [
        int(_emp.get("active_caravans", 0)),
        int(_emp.get("active_delegations", 0)),
        int(_emp.get("active_branches", 0)),
        float(_emp.get("fleet_overhead_mult", 1.0)),
        int(_emp.get("progressive_levy_per_trip", 0)),
        int(_emp.get("total_fleet_overhead", 0)),
    ]
    var _sum_lbl := EconomyPixelUiHelper.make_label(_sum_text, 13, Color(0.95, 0.90, 0.78, 1.0), true)
    _sum_card.add_child(_sum_lbl)

    var _scroll_frame := PanelContainer.new()
    _scroll_frame.add_theme_stylebox_override("panel", EconomyUiKit.wood_inset_style(8.0))
    box.add_child(_scroll_frame)
    var _scroll := ScrollContainer.new()
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _scroll.custom_minimum_size = Vector2(440, minf(260, get_viewport_rect().size.y * 0.36))
    _scroll_frame.add_child(_scroll)
    var _list := VBoxContainer.new()
    _list.add_theme_constant_override("separation", 6)
    _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _scroll.add_child(_list)

    var _c_list: Dictionary = EconomySelfCaravanUtils.ensure_caravans_store(_st).get("list", {})
    var _any_row: bool = false
    for _cid in _c_list.keys():
        var _c = _c_list[_cid]
        if not (_c is Dictionary) or not EconomySelfCaravanUtils._is_caravan_active(_c):
            continue
        _any_row = true
        var _card := PanelContainer.new()
        _card.add_theme_stylebox_override("panel", EconomyUiKit.parchment_card_style(8.0))
        var _vb := VBoxContainer.new()
        _vb.add_theme_constant_override("separation", 4)
        _card.add_child(_vb)
        var _orig: String = str(EconomyMarketBgConstants.LOCATION_LABEL.get(str(_c.get("origin_loc", "")), str(_c.get("origin_loc", ""))))
        var _dest: String = str(EconomyMarketBgConstants.LOCATION_LABEL.get(str(_c.get("dest_loc", "")), str(_c.get("dest_loc", ""))))
        var _gname: String = str(EconomyMarketBgConstants.GOODS_LABEL.get(str(_c.get("goods_uid", "")), "杂货"))
        var _dir: String = str(_c.get("directive", "steady_profit"))
        var _dir_lbl: String = EconomySelfCaravanUtils.get_directive_label(_dir)
        var _loop_on: bool = bool(_c.get("standing_loop", false))
        var _info := EconomyPixelUiHelper.make_label("商队 %s→%s（%s）· 现金%d · 策略:%s" % [_orig, _dest, _gname, int(_c.get("working_cash", 0)), _dir_lbl], 13, EconomyUiKit.COLOR_DARK_TEXT, true)
        _vb.add_child(_info)
        var _btn_row := HFlowContainer.new()
        _btn_row.add_theme_constant_override("h_separation", 6)
        _vb.add_child(_btn_row)
        var _next_dir: String = "express_sprint" if _dir == "steady_profit" else ("safe_convoy" if _dir == "express_sprint" else "steady_profit")
        var _b_dir := EconomyUiKit.make_variant_button("切换策略", EconomyUiKit.BTN_SLATE, Vector2(104, 30))
        _b_dir.add_theme_font_size_override("font_size", 12)
        EconomyPixelUiHelper.wire_button_juice(_b_dir)
        _b_dir.pressed.connect(func():
            EconomySelfCaravanUtils.set_caravan_directive(_st, str(_cid), _next_dir)
            _open_commerce_overview_modal(_scroll.scroll_vertical)
        )
        _btn_row.add_child(_b_dir)
        var _recalling: bool = bool(_c.get("recall_requested", false))
        var _loop_txt: String = "自动循环:开" if _loop_on else "自动循环:关"
        if _recalling:
            _loop_txt = "回出发地领款" if _c.get("status") == "idle" else "返航召回中"
        var _b_loop := EconomyUiKit.make_variant_button(_loop_txt, EconomyUiKit.BTN_SLATE if _recalling else (EconomyUiKit.BTN_GOLD if _loop_on else EconomyUiKit.BTN_SLATE), Vector2(114, 30))
        _b_loop.add_theme_font_size_override("font_size", 12)
        _b_loop.disabled = _recalling
        EconomyPixelUiHelper.wire_button_juice(_b_loop)
        _b_loop.pressed.connect(func():
            _c["standing_loop"] = not _loop_on
            _open_commerce_overview_modal(_scroll.scroll_vertical)
        )
        _btn_row.add_child(_b_loop)
        _list.add_child(_card)

    var _ev: Dictionary = _st.get("local_evolution", {})
    for _loc_k in _ev.get("active_delegations", {}).keys():
        var _d = _ev["active_delegations"][_loc_k]
        if not (_d is Dictionary) or not bool(_d.get("active", false)):
            continue
        _any_row = true
        var _card := PanelContainer.new()
        _card.add_theme_stylebox_override("panel", EconomyUiKit.parchment_card_style(8.0))
        var _hb := HBoxContainer.new()
        _hb.add_theme_constant_override("separation", 8)
        _card.add_child(_hb)
        var _lname: String = str(EconomyMarketBgConstants.LOCATION_LABEL.get(str(_loc_k), str(_loc_k)))
        var _ar: bool = bool(_d.get("auto_renew", false))
        var _lbl := EconomyPixelUiHelper.make_label("托管 %s · 余%d天 · 账面%d" % [_lname, int(_d.get("days_left", 0)), int(_d.get("cash", 0))], 13, EconomyUiKit.COLOR_DARK_TEXT, true)
        _lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _hb.add_child(_lbl)
        var _b_ar := EconomyUiKit.make_variant_button("自动续签:开" if _ar else "自动续签:关", EconomyUiKit.BTN_GOLD if _ar else EconomyUiKit.BTN_SLATE, Vector2(112, 30))
        _b_ar.add_theme_font_size_override("font_size", 12)
        EconomyPixelUiHelper.wire_button_juice(_b_ar)
        _b_ar.pressed.connect(func():
            EconomyLocalEvolutionUtils.set_delegation_auto_renew(_st, str(_loc_k), not _ar)
            _open_commerce_overview_modal(_scroll.scroll_vertical)
        )
        _hb.add_child(_b_ar)
        _list.add_child(_card)

    var _branches: Dictionary = _st.get("partnership", {}).get("branches", {})
    for _b_city in _branches.keys():
        var _br = _branches[_b_city]
        if not (_br is Dictionary):
            continue
        _any_row = true
        var _card := PanelContainer.new()
        _card.add_theme_stylebox_override("panel", EconomyUiKit.parchment_card_style(8.0))
        var _hb := HBoxContainer.new()
        _hb.add_theme_constant_override("separation", 8)
        _card.add_child(_hb)
        var _cname: String = str(EconomyMarketBgConstants.LOCATION_LABEL.get(str(_b_city), str(_b_city)))
        var _ad: bool = bool(_br.get("auto_dispatch", false))
        var _lbl := EconomyPixelUiHelper.make_label("分号 %s · 营运金%d · 补缺%d次" % [_cname, int(_br.get("fund", 0)), int(_br.get("supplied", 0))], 13, EconomyUiKit.COLOR_DARK_TEXT, true)
        _lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _hb.add_child(_lbl)
        var _b_ad := EconomyUiKit.make_variant_button("自动续发:开" if _ad else "自动续发:关", EconomyUiKit.BTN_GOLD if _ad else EconomyUiKit.BTN_SLATE, Vector2(112, 30))
        _b_ad.add_theme_font_size_override("font_size", 12)
        EconomyPixelUiHelper.wire_button_juice(_b_ad)
        _b_ad.pressed.connect(func():
            _ECON_PARTNER_UTILS.set_branch_auto_dispatch(_st, str(_b_city), not _ad)
            _open_commerce_overview_modal(_scroll.scroll_vertical)
        )
        _hb.add_child(_b_ad)
        _list.add_child(_card)

    var _bid_board: Dictionary = _ECON_PURCHASE_UTILS._board(_st)
    for _bid in _bid_board.get("standing_bids", []):
        if not (_bid is Dictionary) or str(_bid.get("bidder_id", "")) != "player" or str(_bid.get("status", "")) != "open" or not bool(_bid.get("local_purchase", false)):
            continue
        _any_row = true
        var _bcard := PanelContainer.new()
        _bcard.add_theme_stylebox_override("panel", EconomyUiKit.parchment_card_style(8.0))
        var _bhb := HBoxContainer.new()
        _bhb.add_theme_constant_override("separation", 8)
        _bcard.add_child(_bhb)
        var _bloc: String = str(EconomyMarketBgConstants.LOCATION_LABEL.get(str(_bid.get("loc", "")), str(_bid.get("loc", ""))))
        var _bgood: String = str(EconomyMarketBgConstants.GOODS_LABEL.get(str(_bid.get("goods_uid", "")), "货物"))
        var _bar: bool = bool(_bid.get("auto_renew", false))
        var _bid_id: String = str(_bid.get("bid_id", ""))
        var _blbl := EconomyPixelUiHelper.make_label("收购单 %s·%s %d/%d件 · 留价%d" % [_bloc, _bgood, int(_bid.get("filled_qty", 0)), int(_bid.get("qty", 0)), int(_bid.get("unit_price", 0))], 13, EconomyUiKit.COLOR_DARK_TEXT, true)
        _blbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _bhb.add_child(_blbl)
        var _b_bar := EconomyUiKit.make_variant_button("自动续期:开" if _bar else "自动续期:关", EconomyUiKit.BTN_GOLD if _bar else EconomyUiKit.BTN_SLATE, Vector2(112, 30))
        _b_bar.add_theme_font_size_override("font_size", 12)
        EconomyPixelUiHelper.wire_button_juice(_b_bar)
        _b_bar.pressed.connect(func():
            _ECON_PURCHASE_UTILS.set_bid_auto_renew(_st, _bid_id, not _bar)
            _open_commerce_overview_modal(_scroll.scroll_vertical)
        )
        _bhb.add_child(_b_bar)
        _list.add_child(_bcard)

    if keep_scroll > 0:
        _scroll.set_deferred("scroll_vertical", keep_scroll)

    if not _any_row:
        var _empty := EconomyPixelUiHelper.make_label("当前尚无在役商队、地方托管、合伙分号或常驻收购单。\n可进入任意城村「市集」组建商队、挂收购单或开通托管。", 13, Color(0.90, 0.85, 0.72, 1.0), true)
        _empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _list.add_child(_empty)


func _stop_cart_guard(uid: String, cart_id: String) -> void:
    var guard := WSData.get_team_node(uid) as MWTeamVillager
    if is_instance_valid(guard) and guard.available_for_squad_battle() and guard.json.get("field_order", {}).get("cart_id") == cart_id:
        guard._end_field_order()
    _open_squad_roster()


func _roster_choice(parent: Control, caption: String, callback: Callable, variant: String = EconomyUiKit.BTN_SLATE) -> void:
    var button := EconomyUiKit.make_variant_button(caption, variant, Vector2(220, 44))
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    EconomyPixelUiHelper.wire_button_juice(button)
    parent.add_child(button)
    button.pressed.connect(callback)


func _appoint_from_map(hero_uid: String, troop: String) -> void:
    _mod_hide_moyan_actions()
    if not is_instance_valid(player_team_node) or player_team_node.is_in_location or player_team_node.get_current_battle_id() != "":
        return
    if DialogueCustomUtils._do_appoint_hero(hero_uid) and troop != "":
        DialogueCustomUtils.split_specific_soldier_to_appointed_team(hero_uid, troop, 10)
