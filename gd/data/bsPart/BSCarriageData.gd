
class_name BSCarriageData extends BSBaseData

const PRICE_FACTOR: = 2500

const carriage_list = {
    "carriage_0001": {
        "cover_path": "res://resource/bs/soldierPart/carriage/carriage_0001.png", 
        "name": "马车", 
        "horse_power": 1, 

        "carrying_capacity": 300, 

        "speed_reduction": 0.15, 
        "horse_power_1": true, 
        "carrying_capacity_remark": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    },
    # 经营支柱 M4 v3: 扩充原版马市载具梯队（各有取舍：便宜起步 / 轻快防雨 / 超大载重偏慢）
    "carriage_0002": {
        "cover_path": "res://resource/bs/soldierPart/carriage/carriage_0002.png", 
        "name": "驮驴", 
        "horse_power": 1, 
        "carrying_capacity": 120, 
        "speed_reduction": 0.22, 
        "horse_power_1": true, 
        "carrying_capacity_remark": true, 
        "price": 700, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    },
    "carriage_0003": {
        "cover_path": "res://resource/bs/soldierPart/carriage/carriage_0003.png", 
        "name": "篷布商车", 
        "horse_power": 1, 
        "carrying_capacity": 480, 
        "speed_reduction": 0.10, 
        "horse_power_1": true, 
        "carrying_capacity_remark": true, 
        "rain_protect_remark": true, 
        "price": 5800, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    },
    "carriage_0004": {
        "cover_path": "res://resource/bs/soldierPart/carriage/carriage_0004.png", 
        "name": "双辕重车", 
        "horse_power": 1, 
        "carrying_capacity": 850, 
        "speed_reduction": 0.20, 
        "horse_power_1": true, 
        "carrying_capacity_remark": true, 
        "heavy_freight_remark": true, 
        "price": 9500, 
        "location_refresh_config": {
            "ethnicity": WSCountryData.ETHNICITY_ENUM.ALL, 
        }, 
    },
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.HORSE_MARKET

static func get_data() -> Dictionary:
    return carriage_list

static func get_uid_list() -> Array:
    return get_data().keys()
