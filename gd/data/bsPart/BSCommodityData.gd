class_name BSCommodityData extends BSBaseData



const PRICE_FACTOR: = 150.0


const WEIGHT_FACTOR: = 2.0

const commodity_list = {
    "commodity_0001": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0001.png", 
        "name": "铁矿石", 
        "price": int(1.0 * PRICE_FACTOR), 
        "weight": int(15 * WEIGHT_FACTOR), 
    }, 
    "commodity_0002": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0002.png", 
        "name": "铜矿石", 
        "price": int(2.0 * PRICE_FACTOR), 
        "weight": int(15 * WEIGHT_FACTOR), 
    }, 
    "commodity_0003": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0003.png", 
        "name": "银矿石", 
        "price": int(10 * PRICE_FACTOR), 
        "weight": int(15 * WEIGHT_FACTOR), 
    }, 
    "commodity_0004": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0004.png", 
        "name": "蜡块", 
        "price": int(1.0 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0005": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0005.png", 
        "name": "羊毛", 
        "price": int(1.1 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0006": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0006.png", 
        "name": "皮革", 
        "price": int(1.8 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0007": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0007.png", 
        "name": "亚麻布", 
        "price": int(1.6 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0008": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0008.png", 
        "name": "盐", 
        "price": int(1.5 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0009": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0009.png", 
        "name": "瓷器", 
        "price": int(2.0 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0010": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0010.png", 
        "name": "瓷器", 
        "price": int(2.0 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0011": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0011.png", 
        "name": "瓷器", 
        "price": int(2.0 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0012": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0012.png", 
        "name": "瓷器", 
        "price": int(5.0 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0013": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0013.png", 
        "name": "木材", 
        "price": int(1.0 * PRICE_FACTOR), 
        "weight": int(15 * WEIGHT_FACTOR), 
    }, 
    "commodity_0014": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0014.png", 
        "name": "稀有木材", 
        "price": int(3.0 * PRICE_FACTOR), 
        "weight": int(15 * WEIGHT_FACTOR), 
    }, 
    "commodity_0015": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0015.png", 
        "name": "香薰蜡烛", 
        "price": int(1.5 * PRICE_FACTOR), 
        "weight": int(4 * WEIGHT_FACTOR), 
    }, 
    "commodity_0016": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0016.png", 
        "name": "丝绸", 
        "price": int(2.0 * PRICE_FACTOR), 
        "weight": int(4 * WEIGHT_FACTOR), 
    }, 
    "commodity_0017": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0017.png", 
        "name": "银质工艺品", 
        "price": int(5 * PRICE_FACTOR), 
        "weight": int(1 * WEIGHT_FACTOR), 
    }, 
    "commodity_0018": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0018.png", 
        "name": "银质工艺品", 
        "price": int(7.0 * PRICE_FACTOR), 
        "weight": int(2 * WEIGHT_FACTOR), 
    }, 
    "commodity_0019": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0019.png", 
        "name": "银质工艺品", 
        "price": int(6.0 * PRICE_FACTOR), 
        "weight": int(2 * WEIGHT_FACTOR), 
    }, 
    "commodity_0020": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0020.png", 
        "name": "木质工艺品", 
        "price": int(4.0 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
    }, 
    "commodity_0021": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0021.png", 
        "name": "木质工艺品", 
        "price": int(5.0 * PRICE_FACTOR), 
        "weight": int(3 * WEIGHT_FACTOR), 
    }, 
    "commodity_0022": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0022.png", 
        "name": "草原银丝羊毛", 
        "price": int(1.2 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
        "remark": "来自草原的优质羊毛, 具有光泽, 适用于制作精细的织物."
    }, 
    "commodity_0023": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0023.png", 
        "name": "草原香草精华", 
        "price": int(2.5 * PRICE_FACTOR), 
        "weight": int(1 * WEIGHT_FACTOR), 
        "remark": "提取自草原上的稀有草本植物, 具有强烈的香气, 常用于制作香薰."
    }, 
    "commodity_0024": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0024.png", 
        "name": "草原牛角饰品", 
        "price": int(3.0 * PRICE_FACTOR), 
        "weight": int(3 * WEIGHT_FACTOR), 
        "remark": "由牛角制成的饰品, 天然纹理与人工雕刻相互交融, 浑然一体."
    }, 
    "commodity_0025": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0025.png", 
        "name": "鹰羽皮革", 
        "price": int(4.0 * PRICE_FACTOR), 
        "weight": int(4 * WEIGHT_FACTOR), 
        "remark": "带有鹰羽图案的皮革."
    }, 
    "commodity_0026": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0026.png", 
        "name": "草原毡布", 
        "price": int(2.2 * PRICE_FACTOR), 
        "weight": int(10 * WEIGHT_FACTOR), 
        "remark": "常用于制作帐篷."
    }, 
    "commodity_0027": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0027.png", 
        "name": "沙漠红宝石", 
        "price": int(10.0 * PRICE_FACTOR), 
        "weight": int(1 * WEIGHT_FACTOR), 
        "remark": "从沙漠深处的矿脉中提取的红色宝石, 极为稀有且珍贵."
    }, 
    "commodity_0028": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0028.png", 
        "name": "沙漠之花香油", 
        "price": int(4.0 * PRICE_FACTOR), 
        "weight": int(2 * WEIGHT_FACTOR), 
        "remark": "由沙漠特有的沙漠之花精炼而成, 能散发出独特而持久的芳香."
    }, 
    "commodity_0029": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0029.png", 
        "name": "沙漠星辰地毯", 
        "price": int(15.0 * PRICE_FACTOR), 
        "weight": int(10 * WEIGHT_FACTOR), 
        "remark": "由沙漠地区的手工艺人编织, 具有复杂的星辰图案, 极为美丽."
    }, 
    "commodity_0030": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0030.png", 
        "name": "太阳琉璃", 
        "price": int(10.0 * PRICE_FACTOR), 
        "weight": int(5 * WEIGHT_FACTOR), 
        "remark": "金黄色玻璃."
    }, 
    "commodity_0031": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0031.png", 
        "name": "椰枣编织席", 
        "price": int(5.0 * PRICE_FACTOR), 
        "weight": int(8 * WEIGHT_FACTOR), 
        "remark": "使用椰枣树叶编织的席子，轻便透气."
    }, 
    "commodity_0032": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0032.png",
        "name": "遗忘之水",
        "price": int(20.0 * PRICE_FACTOR),
        "weight": int(0.1 * WEIGHT_FACTOR),
        "remark": "饮用者将体验到身体重获新生的奇妙感觉, 而且不用担心灵魂受到影响. 制作方式无从考究.(背包里放有此物品, 可在队伍管理界面重置英雄属性点, 同时会消耗此物品)"
    },
    # MOD: 铜锭 (不可在商店购买, 只能由铸钱厂/熔炉产出; 可出售换取应急现金)
    # v30: 定价2.0×150=300, 满交易技能卖价≈320, 恒低于铸币450 → 铸钱厂始终是铜锭的最优去向
    "commodity_0033": {
        "cover_path": "res://resource/bs/soldierPart/commodity/cover/commodity_0033.png",
        "name": "铜锭",
        "price": int(2.0 * PRICE_FACTOR),
        "weight": int(10 * WEIGHT_FACTOR),
        "remark": "熔炉粗炼出的铜锭, 投入铸钱厂可铸为德里钱币."
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.OTHER

static func get_data() -> Dictionary:
    return commodity_list

static func get_uid_list() -> Array:
    return get_data().keys()
