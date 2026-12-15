# 正在坠机的修改

class_name NpcTeamConfig


const VILLAIN_BOSS_CONFIG = {
    NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER: {

        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.ROBBER, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.LORD, 
        "belong_country": WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG,

        "spawn_trigger_power_value": 350 if not GameConfig.IS_VILLAIN_BOSS_APPEAR_FAST else 70, 
        "leader_uid": "wild_hero_0008", 
        "team_config": {
            "wild_soldier_0003": {
                "weight": 100
            }, 
            "wild_hero_0008": {
                "is_hero": true, 
                "is_leader": true, 
            }, 
            "wild_soldier_0002": {
                "weight": 80
            }, 
            "wild_soldier_0001": {
                "weight": 50
            }, 
        }, 

        "faction_trigger_config": {
            MWTeamConstants.TEAM_SMALL_TYPE_ENUM.ROBBER: {
                "power_value_pnop": 1
            }, 
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {

                "power_value_pnop": 10
            }
        }
    }, 
    NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER: {

        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.FOREST_BANDIT, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.LORD, 
        "belong_country": WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG,

        "spawn_trigger_power_value": 450 if not GameConfig.IS_VILLAIN_BOSS_APPEAR_FAST else 70, 
        "leader_uid": "wild_hero_0009", 
        "team_config": {
            "wild_soldier_0006": {
                "weight": 100
            }, 
            "wild_hero_0009": {
                "is_hero": true, 
                "is_leader": true, 
            }, 
            "wild_soldier_0005": {
                "weight": 60
            }, 
            "wild_soldier_0004": {
                "weight": 50
            }, 
        }, 

        "faction_trigger_config": {
            MWTeamConstants.TEAM_SMALL_TYPE_ENUM.FOREST_BANDIT: {
                "power_value_pnop": 1
            }, 
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {

                "power_value_pnop": 10
            }
        }
    }, 
    NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER: {

        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.PIRATE, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.LORD, 
        "belong_country": WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG,

        "spawn_trigger_power_value": 500 if not GameConfig.IS_VILLAIN_BOSS_APPEAR_FAST else 70, 
        "leader_uid": "wild_hero_0010", 
        "team_config": {

            "wild_soldier_0009": {
                "weight": 100
            }, 

            "wild_soldier_0009_02": {
                "weight": 80
            }, 
            "wild_hero_0010": {
                "is_hero": true, 
                "is_leader": true, 
            }, 
            "wild_hero_0011": {
                "is_hero": true, 
            }, 

            "wild_soldier_0008": {
                "weight": 60
            }, 

            "wild_soldier_0007": {
                "weight": 50
            }, 
        }, 

        "faction_trigger_config": {
            MWTeamConstants.TEAM_SMALL_TYPE_ENUM.PIRATE: {
                "power_value_pnop": 1
            }, 
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {

                "power_value_pnop": 10
            }
        }
    }, 
    NpcTeamConstants.NPC_TEAM_CODE.STEPPE_BANDIT_BOSS: {
        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.MARKA_CRIMSON_WARBAND, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.LORD,
        "belong_country": WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG,
        "spawn_trigger_power_value": 550 if not GameConfig.IS_VILLAIN_BOSS_APPEAR_FAST else 70, 
        "leader_uid": "wild_hero_0012", 
        "team_config": {

            "wild_soldier_0026": {
                "weight": 100
            }, 
            "wild_hero_0012": {
                "is_hero": true, 
                "is_leader": true, 
            }, 

            "wild_soldier_0019": {
                "weight": 60
            }, 

            "wild_soldier_0018": {
                "weight": 60
            }, 

            "wild_soldier_0017": {
                "weight": 50
            }, 
        }, 
        "faction_trigger_config": {
            MWTeamConstants.TEAM_SMALL_TYPE_ENUM.MARKA_CRIMSON_WARBAND: {
                "power_value_pnop": 1
            }, 
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {
                "power_value_pnop": 10
            }
        }
    }, 
    NpcTeamConstants.NPC_TEAM_CODE.DESERT_BANDIT_BOSS: {
        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.DESERT_BANDITS, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.LORD, 
        "belong_country": WSCountryData.COUNTRY_NAME_ENUM.BLACK_FANG,
        "spawn_trigger_power_value": 700 if not GameConfig.IS_VILLAIN_BOSS_APPEAR_FAST else 70, 
        "leader_uid": "wild_hero_0013", 
        "team_config": {

            "wild_soldier_0024": {
                "weight": 50
            },

            "wild_soldier_0022": {
                "weight": 60
            },

            "wild_soldier_0021": {
                "weight": 60
            },
            "wild_hero_0013": {
                "is_hero": true, 
                "is_leader": true, 
            },

            "wild_soldier_0027": {
                "weight": 100
            },
        },
        "faction_trigger_config": {
            MWTeamConstants.TEAM_SMALL_TYPE_ENUM.DESERT_BANDITS: {
                "power_value_pnop": 1
            },
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {
                "power_value_pnop": 10
            }
        }
    },
    # 正在坠机的修改 - 帝国联盟军配置1
    NpcTeamConstants.NPC_TEAM_CODE.IMPERIAL_UNION_ARMY_1: {
        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.IMPERIAL_UNION_ARMY, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.ROBBER, 
        "spawn_trigger_power_value": 1, 
        "leader_uid": "imperial_union_commander", 
        "team_config": {
            # 正在坠机的修改 - 联盟分队长作为领袖
            "imperial_union_commander": {"weight": 1, "is_hero": true, "is_leader": true}, 
            # ROAO国四星兵种
            "regular_soldier_0014": {"weight": 8}, 
            "regular_soldier_0017": {"weight": 8}, 
            "regular_soldier_0018": {"weight": 9}, 
            # SAINA国四星兵种
            "regular_soldier_0005_02": {"weight": 8}, 
            "regular_soldier_0007": {"weight": 9}, 
            "regular_soldier_0009_02": {"weight": 8}, 
            # MARKA国四星兵种
            "regular_soldier_0027": {"weight": 8}, 
            "regular_soldier_0028": {"weight": 9}, 
            "regular_soldier_0029": {"weight": 8}, 
            # SHALUK国四星兵种
            "regular_soldier_0035": {"weight": 8}, 
            "regular_soldier_0036": {"weight": 8}, 
            "regular_soldier_0037": {"weight": 9}, 
        },
        "faction_trigger_config": {
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {
                "power_value_pnop": 10
            }
        }
    },
    # 正在坠机的修改 - 帝国联盟军配置2
    NpcTeamConstants.NPC_TEAM_CODE.IMPERIAL_UNION_ARMY_2: {
        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.IMPERIAL_UNION_ARMY, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.ROBBER, 
        "spawn_trigger_power_value": 1, 
        "leader_uid": "imperial_union_commander", 
        "team_config": {
            # 正在坠机的修改 - 联盟分队长作为领袖
            "imperial_union_commander": {"weight": 1, "is_hero": true, "is_leader": true}, 
            # ROAO国四星兵种
            "regular_soldier_0014": {"weight": 9}, 
            "regular_soldier_0017": {"weight": 8}, 
            "regular_soldier_0018": {"weight": 8}, 
            # SAINA国四星兵种
            "regular_soldier_0005_02": {"weight": 9}, 
            "regular_soldier_0007": {"weight": 8}, 
            "regular_soldier_0009_02": {"weight": 8}, 
            # MARKA国四星兵种
            "regular_soldier_0027": {"weight": 9}, 
            "regular_soldier_0028": {"weight": 8}, 
            "regular_soldier_0029": {"weight": 8}, 
            # SHALUK国四星兵种
            "regular_soldier_0035": {"weight": 8}, 
            "regular_soldier_0036": {"weight": 9}, 
            "regular_soldier_0037": {"weight": 8}, 
        },
        "faction_trigger_config": {
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {
                "power_value_pnop": 10
            }
        }
    },
    # 正在坠机的修改 - 多明尼卡教·褐斯修女
    # BUG FIX: 补充belong_country空键 — generate_villain_boss_team_json会点访问该键,
    # 缺失时函数中止返回空字典, 导致NPC刷新失败(修女此前也受此影响)
    NpcTeamConstants.NPC_TEAM_CODE.NEUTRAL_NUN: {
        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.NEUTRAL_NUN, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, 
        "spawn_trigger_power_value": 1, 
        "leader_uid": "minor_hero_0012", 
        "belong_country": "", 
        "team_config": {
            "minor_hero_0012": {"is_hero": true, "is_leader": true}, 
        }, 
        "faction_trigger_config": {
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {"power_value_pnop": 0}
        }
    },
    # MOD: 斗奴主 — 奴隶对决主持人(中立常驻, 阿尔塔利斯城外)
    NpcTeamConstants.NPC_TEAM_CODE.SLAVE_DUEL_HOST: {
        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.SLAVE_DUEL_HOST, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, 
        "spawn_trigger_power_value": 1, 
        "leader_uid": "mod_slave_duel_host", 
        "belong_country": "", 
        "team_config": {
            "mod_slave_duel_host": {"is_hero": true, "is_leader": true}, 
        }, 
        "faction_trigger_config": {
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {"power_value_pnop": 0}
        }
    },
    # 正在坠机的修改 - 征伐骑士BOSS (独立阵营: 黑月教廷)
    NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT: {
        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BLACK_MOON_PAPACY, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.LORD, 
        "belong_country": "", 
        "spawn_trigger_power_value": 100, 
        "leader_uid": "mod_boss_conquest_knight", 
        "team_config": {
            "mod_boss_conquest_knight": {
                "is_hero": true, 
                "is_leader": true, 
            }, 
            "regular_soldier_0053": {
                "weight": 99
            }, 
            "regular_soldier_0054": {
                "weight": 100
            }, 
        }, 
        "faction_trigger_config": {
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {
                "power_value_pnop": 10
            }
        }
    },
    # MOD: 不笑(mod_hero_0003) — 击败征伐骑士后刷新在玩家周围的可招募中立单人
    NpcTeamConstants.NPC_TEAM_CODE.BUXIAO: {
        "active": true, 
        "team_small_type": MWTeamConstants.TEAM_SMALL_TYPE_ENUM.BUXIAO, 
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER, 
        "belong_country": "", 
        "spawn_trigger_power_value": 1, 
        "leader_uid": "mod_hero_0003", 
        "team_config": {
            "mod_hero_0003": {
                "is_hero": true, 
                "is_leader": true, 
            }, 
        }, 
        "faction_trigger_config": {
            NpcTeamConstants.TEAM_SMALL_TYPE_TIME: {
                "power_value_pnop": 0
            }
        }
    },
}




static var faction_villain_boss_data = {}


static func init() -> void :
    faction_villain_boss_data = {}
    for _npc_team_code: String in VILLAIN_BOSS_CONFIG.keys():
        var _config: Dictionary = get_villain_boss_config(_npc_team_code)
        if not _config.active:

            continue

        for team_small_type: String in _config.faction_trigger_config.keys():
            if not faction_villain_boss_data.has(team_small_type):
                faction_villain_boss_data[team_small_type] = []

            faction_villain_boss_data[team_small_type].append({
                "npc_team_code": _npc_team_code, 

                "power_value_pnop": _config.faction_trigger_config.get(team_small_type).power_value_pnop
            })


static func get_plus_power_value_plus_config_list(_team_small_type: String) -> Array:
    if not faction_villain_boss_data.has(_team_small_type):
        return []

    return faction_villain_boss_data.get(_team_small_type)


static func get_spawn_trigger_power_value(_npc_team_code: String) -> int:
    return get_villain_boss_config(_npc_team_code).spawn_trigger_power_value

static func get_villain_boss_config(_npc_team_code: String) -> Dictionary:
    return VILLAIN_BOSS_CONFIG.get(_npc_team_code)

# 获取NPC队伍的显示名称
static func get_npc_team_name_by_code(_npc_team_code: String) -> String:
    var _name_map: Dictionary = {
        NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER: "盗贼团",
        NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER: "森林强盗",
        NpcTeamConstants.NPC_TEAM_CODE.PIRATE_LEADER: "海盗",
        NpcTeamConstants.NPC_TEAM_CODE.STEPPE_BANDIT_BOSS: "猩红军阀",
        NpcTeamConstants.NPC_TEAM_CODE.DESERT_BANDIT_BOSS: "沙漠盗匪",
        # 正在坠机的修改 - 征伐骑士独立阵营
        NpcTeamConstants.NPC_TEAM_CODE.CONQUEST_KNIGHT: "黑月教廷",
    }
    if _name_map.has(_npc_team_code):
        return _name_map[_npc_team_code]

    # 经营支柱 M3: 悬赏队用自己的队伍代码 econ_bounty_<模板队伍代码>__<悬赏 id>，
    # 队名沿用原版那伙强盗的名字（不是首领英雄的名字）。前缀用字面量，不引用 EconomyBountyConstants，避免循环依赖
    if _npc_team_code.begins_with("econ_bounty_"):
        var _template_code: String = _npc_team_code.trim_prefix("econ_bounty_").split("__")[0]
        if _name_map.has(_template_code):
            return _name_map[_template_code]

    # 尝试通过team_small_type查找team_name
    var _config: Dictionary = VILLAIN_BOSS_CONFIG.get(_npc_team_code, {})
    if _config.has("team_small_type"):
        var _team_config: Dictionary = MWTeamConstants.TEAM_SMALL_TYPE_CONFIG.get(_config.team_small_type, {})
        if _team_config.has("team_name"):
            return _team_config.team_name

    return _npc_team_code
