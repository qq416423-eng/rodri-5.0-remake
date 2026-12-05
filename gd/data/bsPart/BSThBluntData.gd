class_name BSThBluntData extends BSBaseData




const HIT_RATIO: = 0.7
const CRIT_PROB: = 0.25
const CRIT_ATK_RATIO: = 2.0
const WEIGHT: = 5
const ATTACK_RANGE = 45

const ATK_1 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_1_MULT)
const ATK_2 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_2_MULT)
const ATK_3 = 260
const ATK_4 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_4_MULT)
const ATK_5 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_5_MULT)
const ATK_6 = int(ATK_3 * GoodsConfig.EQUIPMENT_PROP_STAR_6_MULT)

const PRICE_1 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_1_MULT)
const PRICE_2 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_2_MULT)
const PRICE_3 = 750
const PRICE_4 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_4_MULT)
const PRICE_5 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_5_MULT)
const PRICE_6 = int(PRICE_3 * GoodsConfig.EQUIPMENT_PRICE_STAR_6_MULT)

const th_blunt_list = {
    "th_blunt_0001": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_blunt/th_blunt_0001.png", 
        "name": "赫尔加的工程锤", 
        "atk": int(1.07 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 1.8, 
        "price": int(1.3 * PRICE_4), 
        "star": 4, 
        "remark": "赫尔加: 这...是父亲送给我的礼物"
    }, 
    "th_blunt_0002": {

        "t_path": "res://resource/bs/soldierPart/weapon/th_blunt/th_blunt_0002.png", 
        "name": "牧羊杖", 
        "atk": int(0.8 * ATK_1), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "weight": WEIGHT * 0.5, 
        "price": int(1.0 * PRICE_1), 
        "star": 1, 
        "remark": "", 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "th_blunt_0003": {
        "t_path": "res://resource/bs/soldierPart/weapon/th_blunt/th_blunt_0003.png", 
        "name": "铁律惩戒", 
        "atk": int(1.05 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "capture_prob": 0.3, 
        "armor_pen_5_seconds_rate": 0.1, 
        "weight": WEIGHT * 1.5, 
        "price": int(1.32 * PRICE_6), 
        "star": 6, 
        "remark": "造型冷峻的八棱重锤, 它在战场上的每一次落下, 都被莫尔德称为\"最后的校准\". 在这柄巨锤面前, 所谓的防守毫无意义.", 
    }, 
    "th_blunt_0004": {
        "t_path": "res://resource/bs/soldierPart/weapon/th_blunt/th_blunt_0002.png", 
        "name": "百夫长藤杖", 
        "atk": int(0.8 * ATK_3), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "attack_speed_plus": 0.055, 
        "stun_prop": 0.14, 
        "stun_second": 2.0, 
        "capture_prob": 0, 
        "color": Color(0.62, 0.78, 0.52, 1), 
        "weight": WEIGHT * 0.5, 
        "price": int(1.0 * PRICE_3), 
        "star": 3, 
        "remark": "百夫长以藤条编织而成，轻盈坚韧，挥舞间虎虎生风，一击之下敌人晕头转向", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    "th_blunt_0005": {
        "t_path": "res://resource/bs/soldierPart/weapon/th_blunt/th_blunt_0002.png", 
        "name": "钢质百夫权杖", 
        "atk": int(0.85 * ATK_4), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "attack_speed_plus": 0.045, 
        "stun_prop": 0.175, 
        "stun_second": 2.0, 
        "capture_prob": 0, 
        "color": Color(0.45, 0.45, 0.48, 1), 
        "weight": 3.5, 
        "price": int(1.15 * PRICE_4), 
        "star": 4, 
        "remark": "精钢锻造的百夫长权杖，铁灰色的杖身沉重而威严，一击之下天旋地转", 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    }, 
    # MOD: 新增武器 — 烙印(双手钝器)
    "th_blunt_0006": {
        "t_path": "res://resource/bs/soldierPart/weapon/th_blunt/th_blunt_0006.png", 
        "cover_path": "res://resource/bs/soldierPart/weapon/th_blunt/cover/th_blunt_0006.png", 
        "name": "烙印", 
        "atk": int(1.0 * ATK_6), 
        "hit_ratio": HIT_RATIO, 
        "crit_prob": CRIT_PROB, 
        "crit_atk_ratio": CRIT_ATK_RATIO, 
        "attack_range": ATTACK_RANGE, 
        "shield_pierce": 3.0, 
        "mod_fear_weapon": true, 
        "mod_fear_set": true, 
        "stun_prop": 0.3, 
        "stun_second": 3.0, 
        "post_stun_slow_ratio": 0.3, 
        "post_stun_slow_seconds": 5.0, 
        "weight": WEIGHT * 2.0, 
        "price": int(1.3 * PRICE_6), 
        "star": 6, 
        "remark": "有着强大的破甲能力, 尖刺锋利无比, 并且不知因为内含何种金属导致其重量一般人甚至难以拿起", 
    }, 
    # MOD: 新增武器 — 散华太刀 (江的佩刀, 6星红色品质, 归类双手钝器)
    # 特性: 大居合必定眩晕1.2秒, 小居合仅暴击时眩晕1.2秒 (削弱: 原为每次斩击必定眩晕); 双手施展, 骑兵无法使用
    # 眩晕规则实现在 BSSoldier.gd 的 hurt() 内 (按攻击者居合状态判定, 见 _mod_iai_stun_mode)
    # MOD(本次): atk 236→305 (玩家反馈伤害太低, 基础攻击大幅上调, 其他数值不变)
    # MOD: 图标换为玩家提供的像素风剑图标 (64x64透明底), 已用Godot 4.3导入为ctex原版格式
    # t_path(战斗中手持刀身贴图)仍沿用太刀原贴图oh_sword_0035, 仅替换物品图标
    "th_blunt_0007": {
        "t_path": "res://resource/bs/soldierPart/weapon/oh_sword/oh_sword_0035.png",
        "cover_path": "res://resource/bs/soldierPart/weapon/th_blunt/cover/th_blunt_0007.png",
        "name": "散华太刀",
        "atk": 305,
        "hit_ratio": HIT_RATIO,
        "crit_prob": CRIT_PROB + 0.10,
        "crit_atk_ratio": CRIT_ATK_RATIO + 0.25,
        "attack_range": 40,
        "weight": 1.7,
        "attack_speed_plus": 0.08,
        "iai_cut": true,
        "iai_cut_dash": 130,
        "iai_cut_dash_small_ratio": 0.45,
        "iai_cut_cd": 3.0,
        "mod_attack_animation": "OH_ATTACK",
        "stun_prop": 1.0,
        "stun_second": 1.2,
        "cavalvy_forbid": true,
        "capture_prob": 0,
        "price": 4095,
        "star": 6,
        "remark": "刀名散华, 由斯卡最优秀的铁匠制作. 据说每次江行军时, 都会用这把刀试斩以振奋士气. 有传闻说, 散华并非孤品, 而有千本. 因为有士兵目测每次出鞘之刀都别无二样, 全然没有屡磨之刃的纤弱感."
    },
    # MOD: 新增武器 — 太刀飞鹰 (散华太刀的4星弱化版)
    # 定位: 江亲卫队的制式配发太刀(玩家设定) — 散华太刀的4星弱化缩小版; 亲卫队兵种本体尚未实装, 不影响本武器独立存在与获取
    # 能力: 与散华同机制(小居合/暴击眩晕/暴击加成), 但无大居合 — 每刀都只是小居合短斩, 无冷却爆发
    # 弱化点: atk 305→192(约63%, 4星档); 攻速回归双手剑标准(重量4.5+无攻速加成, 散华是1.7轻刀+8%攻速的快刀)
    # 品质: 数据表不含quality字段 — 品质是条目实例属性, 本武器与所有武器一样可存在于任意品质档(普通/精良/传说/神品);
    #       神品(GOD=6)是BOSS装备用的档, 指"装备在BOSS身上的武器实例", 与武器本身不锁品质并不矛盾
    #       (原测试按钮发放入口已随正式版清理删除, 见 MWorldScene.gd)
    # 剑特效: 纯白银刀光(与散华的紫白刀光区分), 由 BSSoldier.gd 的 _mod_is_hawk_tachi() 按uid切换主题
    # 仅小居合逻辑: BSSoldier.gd _try_start_iai_cut() 内 _is_big 强制 false (代码按uid判定, 不依赖本字段的通路)
    # 卡面显示: iai_cut/iai_cut_dash 的文案是全字段共享的(散华文案含"化为大居合"), 飞鹰不该与其雷同 —
    #           故加 mod_iai_only_small 标记, GoodsUtils.get_content 按它把居合行改为"每刀皆为小居合...无大居合"
    #           + "小居合突进距离: 58.5"(=130×0.45, 与机制实际突进一致); 散华卡面完全不受影响
    # 图标: 玩家提供的像素风短刀图标(64x64, 银刃红饰), 已手工构建ctex导入链(.import+ctex+md5)
    # t_path(战斗刀身): 飞鹰自己的贴图文件 th_blunt_0008.png — 玩家精灵表原图逐字节直拷(1280x768),
    # 不裁剪不切帧不重着色不缩放, 原文件是什么游戏就读什么.
    # 加载: 与所有武器完全同路 — CommonUtils.update_texture(t_path), 不再引用散华 oh_sword_0035.png
    "th_blunt_0008": {
        "t_path": "res://resource/bs/soldierPart/weapon/th_blunt/th_blunt_0008.png",
        "cover_path": "res://resource/bs/soldierPart/weapon/th_blunt/cover/th_blunt_0008.png",
        "name": "太刀飞鹰",
        "atk": 192,
        "hit_ratio": HIT_RATIO,
        "crit_prob": CRIT_PROB + 0.10,
        "crit_atk_ratio": CRIT_ATK_RATIO + 0.25,
        "attack_range": 40,
        "weight": 4.5,
        "iai_cut": true,
        "iai_cut_dash": 130,
        "iai_cut_dash_small_ratio": 0.45,
        # 仅小居合显示标记: 卡面居合文案按"无大居合"显示(见 GoodsUtils.get_content), 机制由 BSSoldier 按 uid 强制
        "mod_iai_only_small": true,
        "mod_attack_animation": "OH_ATTACK",
        "stun_prop": 1.0,
        "stun_second": 1.2,
        "cavalvy_forbid": true,
        "capture_prob": 0,
        "price": 1599,
        "star": 4,
        "remark": "江亲卫队的制式太刀, 刀名飞鹰, 取鹰隼俯击之疾. 仿散华之形而敛其锋——出刀只余居合一闪, 快而短, 一击即收, 是亲卫队随江征战的配刀."
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.BLACKSMITH_SHOP

static func get_data() -> Dictionary:
    return th_blunt_list

static func get_uid_list() -> Array:
    return get_data().keys()
