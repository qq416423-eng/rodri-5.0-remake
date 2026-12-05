# 正在坠机的修改

class_name BSFoodData extends BSBaseData






const PRICE_FACTOR: = 0.4

const SHELF_LIFE_FACTOR: = 1.5



const CONSUMPTION_TOTAL_FACTOR: = 400



const WEIGHT_FACTOR: = 3

const food_list = {
    "food_0001": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0001.png", 
        "name": "黑面包", 

        "unit_price": 0.1 * PRICE_FACTOR, 
        "weight": int(10 * WEIGHT_FACTOR), 

        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 

        "consumption_total": int(10 * CONSUMPTION_TOTAL_FACTOR), 

        "shelf_life": int(10 * SHELF_LIFE_FACTOR), 

        "expired_food": "food_bad_0001", 

        "morale_impact": 6, 

        "edible": true, 
        "remark": "黑面包是性价比之王永远的神, 我们称之为: 黑神话 - 面包"
    }, 
    "food_0002": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0002.png", 
        "name": "黄豆面包", 

        "unit_price": 0.15 * PRICE_FACTOR, 
        "weight": int(10 * WEIGHT_FACTOR), 

        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 

        "consumption_total": int(10 * CONSUMPTION_TOTAL_FACTOR), 

        "shelf_life": int(8 * SHELF_LIFE_FACTOR), 

        "expired_food": "food_bad_0002", 

        "morale_impact": 14, 

        "edible": true, 
    }, 
    "food_0003": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0003.png", 
        "name": "白面包", 
        "unit_price": 0.25 * PRICE_FACTOR, 
        "weight": int(2 * WEIGHT_FACTOR), 

        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 

        "consumption_total": int(2 * CONSUMPTION_TOTAL_FACTOR), 

        "shelf_life": int(6 * SHELF_LIFE_FACTOR), 

        "expired_food": "food_bad_0003", 

        "morale_impact": 24, 

        "edible": true, 
        "remark": "富人的食物"
    }, 
    "food_0004": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0004.png", 
        "name": "啤酒", 
        "unit_price": 0.18 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(5 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(6 * SHELF_LIFE_FACTOR), 
        "morale_impact": 14, 
        "edible": true, 
        "expired_food": "food_bad_0004", 
        "remark": "吨吨吨...嗝~, 啤酒得当天喝掉"
    }, 
    "food_0005": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0005.png", 
        "name": "苹果", 
        "unit_price": 0.06 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(5 * SHELF_LIFE_FACTOR), 
        "morale_impact": 7, 
        "expired_food": "food_bad_0005", 
        "edible": true, 
    }, 
    "food_0006": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0006.png", 
        "name": "坚果", 
        "unit_price": 0.15 * PRICE_FACTOR, 
        "weight": int(4 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(2 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(6 * SHELF_LIFE_FACTOR), 
        "morale_impact": 16, 
        "edible": true, 
        "expired_food": "food_bad_0006", 
        "remark": "食物中的奢侈品啊!"
    }, 
    "food_0007": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0007.png", 
        "name": "风干牛肉", 
        "unit_price": 0.5 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(5 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(30 * SHELF_LIFE_FACTOR), 
        "morale_impact": 18, 
        "edible": true, 
        "expired_food": "food_bad_0007", 
        "remark": "士兵: 我要吃肉我要吃肉"
    }, 
    "food_0008": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0008.png", 
        "name": "奶酪", 
        "unit_price": 0.18 * PRICE_FACTOR, 
        "weight": int(2 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(2 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(15 * SHELF_LIFE_FACTOR), 
        "morale_impact": 16, 
        "expired_food": "food_bad_0008", 
        "edible": true, 
        "remark": "士兵: 滋溜"
    }, 
    "food_0009": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0009.png", 
        "name": "淡水鱼", 
        "unit_price": 0.2 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(6 * SHELF_LIFE_FACTOR), 
        "morale_impact": 12, 
        "expired_food": "food_bad_0009", 
        "edible": true, 
    }, 
    "food_0010": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0010.png", 
        "name": "海鱼", 
        "unit_price": 0.25 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(6 * SHELF_LIFE_FACTOR), 
        "morale_impact": 14, 
        "expired_food": "food_bad_0010", 
        "edible": true, 
    }, 
    "food_0011": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0011.png", 
        "name": "腌制淡水鱼", 
        "unit_price": 0.3 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(15 * SHELF_LIFE_FACTOR), 
        "morale_impact": 13, 
        "expired_food": "food_bad_0011", 
        "edible": true, 
    }, 
    "food_0012": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0012.png", 
        "name": "腌制海鱼", 
        "unit_price": 0.35 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(15 * SHELF_LIFE_FACTOR), 
        "morale_impact": 15, 
        "expired_food": "food_bad_0012", 
        "edible": true, 
    }, 
    "food_0013": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0013.png", 
        "name": "食用香料", 
        "unit_price": 0.2 * PRICE_FACTOR, 
        "weight": int(2 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(1.5 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(7 * SHELF_LIFE_FACTOR), 
        "morale_impact": 10, 
        "expired_food": "food_bad_0013", 
        "edible": true, 
        "remark": "手里的面包更香了"
    }, 
    "food_0014": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0014.png", 
        "name": "卷心菜", 
        "unit_price": 0.15 * PRICE_FACTOR, 
        "weight": int(3 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(3 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(6 * SHELF_LIFE_FACTOR), 
        "morale_impact": 6, 
        "expired_food": "food_bad_0014", 
        "edible": true, 
    }, 
    "food_0015": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0015.png", 
        "name": "腌制卷心菜", 
        "unit_price": 0.2 * PRICE_FACTOR, 
        "weight": int(4 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(3 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(15 * SHELF_LIFE_FACTOR), 
        "morale_impact": 8, 
        "expired_food": "food_bad_0015", 
        "edible": true, 
    }, 
    "food_0016": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0016.png", 
        "name": "葡萄酒", 
        "unit_price": 0.4 * PRICE_FACTOR, 
        "weight": int(3 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(2 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(15 * SHELF_LIFE_FACTOR), 
        "morale_impact": 20, 
        "expired_food": "food_bad_0016", 
        "edible": true, 
    }, 
    "food_bad_0001": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0001.png", 
        "name": "发霉的黑面包", 
        "price": 0, 
        "weight": int(10 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0002": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0002.png", 
        "name": "发霉的黄豆面包", 
        "price": 0, 
        "weight": int(10 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0003": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0003.png", 
        "name": "发霉的白面包", 
        "price": 0, 
        "weight": int(2 * WEIGHT_FACTOR), 
        "edible": false, 
        "remark": "士兵: 太浪费了!!!"
    }, 
    "food_bad_0004": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0004.png", 
        "name": "变质的啤酒", 
        "price": 0, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0005": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0005.png", 
        "name": "腐烂的苹果", 
        "price": 0, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0006": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0006.png", 
        "name": "坏掉的坚果", 
        "price": 0, 
        "weight": int(4 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0007": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0007.png", 
        "name": "坏掉的风干牛肉", 
        "price": 0, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0008": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0008.png", 
        "name": "发霉的奶酪", 
        "price": 0, 
        "weight": int(2 * WEIGHT_FACTOR), 
        "edible": false, 
        "remark": "好可惜, 这么好的食物发霉了..."
    }, 
    "food_bad_0009": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0009.png", 
        "name": "变质的淡水鱼", 
        "price": 0, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "edible": false, 
        "remark": "士兵: 谁拉裤了!!"
    }, 
    "food_bad_0010": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0010.png", 
        "name": "变质的海鱼", 
        "price": 0, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "edible": false, 
        "remark": "士兵: 好臭! 能不能赶紧丢掉"
    }, 
    "food_bad_0011": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0011.png", 
        "name": "变质的腌制淡水鱼", 
        "price": 0, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0012": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0012.png", 
        "name": "变质的腌制海鱼", 
        "price": 0, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0013": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0013.png", 
        "name": "坏掉的食用香料", 
        "price": 0, 
        "weight": int(2 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_bad_0014": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0014.png", 
        "name": "腐坏的卷心菜", 
        "price": 0, 
        "weight": int(3 * WEIGHT_FACTOR), 
        "edible": false, 
        "remark": "叶子都发黑了, 不能吃了"
    }, 
    "food_bad_0015": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0015.png", 
        "name": "腐坏的腌制卷心菜", 
        "price": 0, 
        "weight": int(4 * WEIGHT_FACTOR), 
        "edible": false, 
        "remark": "桶里飘出来的臭味"
    }, 
    "food_bad_0016": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_bad_0016.png", 
        "name": "变质的葡萄酒", 
        "price": 0, 
        "weight": int(3 * WEIGHT_FACTOR), 
        "edible": false, 
    }, 
    "food_0017": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0017.png", 
        "name": "风干草原羊肉", 
        "unit_price": 0.45 * PRICE_FACTOR, 
        "weight": int(6 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(6 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(30 * SHELF_LIFE_FACTOR), 
        "morale_impact": 18, 
        "edible": true, 
        "expired_food": "food_bad_0017", 
    }, 
    "food_0018": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0018.png", 
        "name": "草原奶酪", 
        "unit_price": 0.25 * PRICE_FACTOR, 
        "weight": int(4 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(15 * SHELF_LIFE_FACTOR), 
        "morale_impact": 12, 
        "edible": true, 
        "expired_food": "food_bad_0018", 
        "remark": "草原奶农手工制作，浓郁醇厚"
    }, 
    "food_0019": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0019.png", 
        "name": "干草饼", 
        "unit_price": 0.12 * PRICE_FACTOR, 
        "weight": int(8 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(12 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(20 * SHELF_LIFE_FACTOR), 
        "morale_impact": 10, 
        "edible": true, 
        "expired_food": "food_bad_0019", 
        "remark": "简易的便餐，适合长期储存"
    }, 
    "food_0020": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0020.png", 
        "name": "红薯", 
        "unit_price": 0.18 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(10 * SHELF_LIFE_FACTOR), 
        "morale_impact": 8, 
        "edible": true, 
        "expired_food": "food_bad_0020", 
        "remark": "健康美味，草原人民的营养源"
    }, 
    "food_0021": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0021.png", 
        "name": "沙漠薄饼", 
        "unit_price": 0.1 * PRICE_FACTOR, 
        "weight": int(5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(5 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(7 * SHELF_LIFE_FACTOR), 
        "morale_impact": 6, 
        "edible": true, 
        "expired_food": "food_bad_0021", 
        "remark": "沙漠中便于携带的传统食物"
    }, 
    "food_0022": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0022.png", 
        "name": "干枣", 
        "unit_price": 0.2 * PRICE_FACTOR, 
        "weight": int(3 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT, 
        "consumption_total": int(3 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(20 * SHELF_LIFE_FACTOR), 
        "morale_impact": 12, 
        "edible": true, 
        "expired_food": "food_bad_0022", 
        "remark": "沙漠中人们珍爱的健康小零食"
    }, 
    "food_0023": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0023.png", 
        "name": "骆驼肉", 
        "unit_price": 0.55 * PRICE_FACTOR, 
        "weight": int(6 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(6 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(30 * SHELF_LIFE_FACTOR), 
        "morale_impact": 20, 
        "edible": true, 
        "expired_food": "food_bad_0023", 
        "remark": "沙漠中的美味，吃上一口热乎乎的骆驼肉"
    }, 
    "food_0024": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0024.png", 
        "name": "烤馕", 
        "unit_price": 0.15 * PRICE_FACTOR, 
        "weight": int(7 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(8 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(12 * SHELF_LIFE_FACTOR), 
        "morale_impact": 14, 
        "edible": true, 
        "expired_food": "food_bad_0024", 
        "remark": "沙漠中常见的传统面饼，香脆可口"
    }, 
    "food_0025": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0025.png", 
        "name": "克瑞弗红鱼干", 
        "unit_price": 0.5 * PRICE_FACTOR, 
        "weight": int(4.5 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(15 * SHELF_LIFE_FACTOR), 
        "morale_impact": 18, 
        "expired_food": "food_bad_0025", 
        "edible": true, 
        "remark": "来自克瑞弗大陆沿岸海域的红鳞鱼, 经日晒风干而成. 其肉质在干制后仍保有油润与回甘，没有寻常鱼干的腥苦味."
    }, 
    "food_0026": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0026.png", 
        "name": "克瑞弗封油肉饼", 
        "unit_price": 0.5 * PRICE_FACTOR, 
        "weight": int(4 * WEIGHT_FACTOR), 
        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 
        "consumption_total": int(4 * CONSUMPTION_TOTAL_FACTOR), 
        "shelf_life": int(30 * SHELF_LIFE_FACTOR), 
        "morale_impact": 19, 
        "edible": true, 
        "expired_food": "food_bad_0026", 
        "remark": "来自克瑞弗大陆的行军食物. 将肉末与谷物反复蒸煮, 压实后, 以热油封存, 使其久放不坏. 即便在干冷的旅途中食用, 肉香仍能透出油润与温厚的滋味."
    }, 
    "food_0027": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0027.png", 
        "name": "苦根干切片", 

        "unit_price": 0.02 * PRICE_FACTOR, 
        "weight": int(8 * WEIGHT_FACTOR), 

        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE, 

        "consumption_total": int(8 * CONSUMPTION_TOTAL_FACTOR), 

        "shelf_life": int(30 * SHELF_LIFE_FACTOR), 

        "expired_food": "food_bad_0027", 

        "morale_impact": 0, 

        "edible": true, 
        "remark": "一种随处可见的根茎植物, 晒干后切成薄片可作为食物. 其质地坚韧, 入口苦涩, 久嚼方能下咽. 传闻烙魂教常以此作为苦行之食, 或用于驯服战俘, 消磨其意志. \"我即使饿死, 也不会吃这种东西!\" - 一位来自德拉的居民说道"
    },
    "food_0028": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0028.png",
        "name": "精致白糖",

        "unit_price": 0.8 * PRICE_FACTOR,
        "weight": int(3 * WEIGHT_FACTOR),

        "food_type": FoodConstants.FOOD_TYPE_ENUM.ACCOMPANIMENT,

        "consumption_total": 8400,

        "shelf_life": int(30 * SHELF_LIFE_FACTOR),

        "morale_impact": 15,

        "edible": true,
        "remark": "极致的奢侈品, 纯白如雪, 甜入心扉. 据说只有最富有的领主才舍得在宴席上撒上一点."
    },
    "food_0029": {
        "cover_path": "res://resource/bs/soldierPart/food/cover/food_0029.png",
        "name": "大型的粗糙干豆",

        "unit_price": 0.0265 * PRICE_FACTOR,
        "weight": int(130 * WEIGHT_FACTOR),

        "food_type": FoodConstants.FOOD_TYPE_ENUM.STAPLE,

        "consumption_total": 52000,

        "shelf_life": int(30 * SHELF_LIFE_FACTOR),

        "morale_impact": 0,

        "edible": true,
        "remark": "特别多没有经过处理而且没有味道的干豌豆与干蚕豆混掺, 口感像吃泥土有的味道苦涩有的如铁粒般硬. 士兵: 我吃出个裤头"
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.OTHER

static func get_data() -> Dictionary:
    return food_list

static func get_uid_list() -> Array:
    return get_data().keys()
