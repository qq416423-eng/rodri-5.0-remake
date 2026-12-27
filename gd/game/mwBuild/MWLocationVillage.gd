class_name MWLocationVillage extends MWLocationBase


@export var master_location_name: String


func _custom_init():

    WSLocationData.plus_specialty_grocery(
        master_location_name, city_data.specialty_grocery, 
        LocationConfig.VILLAGE_SPECIALTY_GROCERY_ENHANCE_RATIO, true
    )


func _on_economic_system_one_turn_sign():
    # 经营支柱 第一阶段 1A：光村（MWVillage0013）走真实委托决策与装车出村
    if get_location_code() == EconomyMarketBgConstants.LOC_LIGHT_VILLAGE and EconomyMarketBgUtils.has_active_state():
        if EconomyMarketPilot1AUtils.is_enabled_global():
            EconomyMarketPilot1AUtils.try_dispatch_from_village(self)
        return

    if get_location_code() == EconomyMarketBgConstants.LOC_WING_VILLAGE and EconomyMarketBgUtils.has_active_state():
        var state := EconomyMarketBgUtils.get_state()
        var venture := EconomyStage5IndustryProjectsUtils.get_live_village_venture(state, get_location_code())
        if not venture.is_empty() and EconomyStage5IndustryProjectsUtils.is_enabled(state) and EconomyMarketPilot1BUtils.is_enabled(state):
            EconomyStage5IndustryProjectsUtils.try_live_village_dispatch(state, self, venture, int(WSData.get_system_counter()))
            return

    if city_data.excess_goods > 200:
        var _prob = CommonUtils.get_section_value(
            [0.01 * LocationConfig.LOCATION_VILLAGE_TRADE_TEAM_FACTOR, 0.1 * LocationConfig.LOCATION_VILLAGE_TRADE_TEAM_FACTOR], 
            [200, 1000], city_data.excess_goods
        )

        if CommonUtils.prob_true(_prob):
            # 经营支柱 第一阶段 1B：分批试点村（翼村 MWVillage0012、铁锚村 MWVillage0014）按原版节拍走实货委托
            if EconomyMarketPilot1BUtils.is_1b_pilot_village(get_location_code()) and EconomyMarketBgUtils.has_active_state():
                if EconomyMarketPilot1BUtils.is_enabled_global():
                    EconomyMarketPilot1BUtils.try_dispatch_subvillage(self)
                return

            var _resource_json = TradeUtils.get_resource_json(city_data)


            var _team_json = TeamUtils.generate_villager_team_json(
                _resource_json, 

                self.get_near_entrance_position(GlobalLocationData.get_location_point(master_location_name)), 
                get_location_code(), 
                master_location_name, 

                city_data.ethnicity, 
                city_data.name
            )


            economic_system_node.subtract(
                _resource_json, 
            )


            TeamUtils.queue_create_team(
                _team_json)


func _costom_ready() -> void :
    location_tag_list_node.global_position = location_info_tag_node.global_position - Vector2( - location_tag_list_node.size.x, -48)
