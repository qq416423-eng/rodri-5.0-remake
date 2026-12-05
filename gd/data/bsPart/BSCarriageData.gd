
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
    }
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.HORSE_MARKET

static func get_data() -> Dictionary:
    return carriage_list

static func get_uid_list() -> Array:
    return get_data().keys()
