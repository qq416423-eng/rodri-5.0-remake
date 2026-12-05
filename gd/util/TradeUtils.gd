
class_name TradeUtils



static func get_resource_json(_city_data: Dictionary) -> Dictionary:
    var random_nop = CommonUtils.random_num2(5, min(_city_data.population_total / 50, 30))

    var _population_total = int(random_nop * LocationConfig.POPULATION_TOTAL_REAL_NOP_RATIO)

    return {
        "population_total": _population_total, 

        "population_working_age": _population_total, 

        "excess_goods": CommonUtils.random_num2(_city_data.excess_goods / 6, _city_data.excess_goods / 4), 




        "consumption_goods": 0, 
    }
