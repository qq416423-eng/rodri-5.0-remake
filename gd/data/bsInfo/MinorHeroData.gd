

class_name MinorHeroData

const HERO_LIST = {
    "minor_hero_0001": {

        "name": "老板娘·埃拉拉", 


        "remark": "City0004酒馆老板娘", 
        "gender": BSSoldierConstants.GENDER_ENUM.FEMALE, 
        "current_location": {



            "need_load": true, 
            "location": "MWCity0004:Tavern", 
        }, 
    }, 
    "minor_hero_0002": {
        "name": "奴隶贩子", 

        "title": "", 
        "remark": "City0001奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
        "current_location": {

            "need_load": true, 
            "location": "MWCity0001:Tavern", 
        }, 
    }, 
    "minor_hero_0003": {
        "name": "奴隶贩子", 

        "title": "", 
        "remark": "City0002奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
        "current_location": {

            "need_load": true, 
            "location": "MWCity0002:Tavern", 
        }, 
    }, 
    "minor_hero_0004": {
        "name": "杜克", 

        "title": "黑链", 
        "remark": "City0003特殊奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
        "current_location": {

            "need_load": true, 
            "location": "MWCity0003:Tavern", 
        }, 
    }, 
    "minor_hero_0005": {
        "name": "奴隶贩子", 

        "title": "", 
        "remark": "City0004奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
        "current_location": {

            "need_load": true, 
            "location": "MWCity0004:Tavern", 
        }, 
    }, 
    "minor_hero_0006": {
        "name": "奴隶贩子", 

        "title": "", 
        "remark": "City0005奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
        "current_location": {

            "need_load": true, 
            "location": "MWCity0005:Tavern", 
        }, 
    }, 
    "minor_hero_0007": {
        "name": "奴隶贩子", 

        "title": "", 
        "remark": "City0006奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
        "current_location": {

            "need_load": true, 
            "location": "MWCity0006:Tavern", 
        }, 
    }, 
    "minor_hero_0008": {
        "name": "奴隶贩子", 

        "title": "", 
        "remark": "City0007奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
        "current_location": {

            "need_load": true, 
            "location": "MWCity0007:Tavern", 
        }, 
    }, 
    "minor_hero_0009": {
        "name": "奴隶贩子", 

        "title": "", 
        "remark": "City0008奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
        "current_location": {

            "need_load": true, 
            "location": "MWCity0008:Tavern", 
        }, 
    }, 

    "minor_hero_0010": {
        "name": "阿尔杰斯", 

        "title": "游荡者", 
        "remark": "流浪商人, 出售高级士兵, 洗点水", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 

        "wandering_config": {
            "duration_days_range": [3, 10], 

            "location_type": [
                LocationConstants.CITY_LOCATION_TYPE_ENUM.TAVERN
            ], 
        }, 

        "wandering_info": {

            "has_been_loaded": false, 

            "current_location": "", 

            "refresh_time": 0, 

            "leave_time": 0, 

            "has_been_inquired_location": false, 
        }, 
    }, 
    "minor_hero_0011": {
        "name": "领主随从", 

        "title": "", 
        "remark": "City0008奴隶贩子", 
        "gender": BSSoldierConstants.GENDER_ENUM.MALE, 
    }, 
    # 正在坠机的修改 - 多明尼卡教修女NPC (仅大地图游荡, 不出现在酒馆)
    "minor_hero_0012": {
        "name": "褐斯修女",

        "title": "多明尼卡教",
        "remark": "多明尼卡教修女, 完全中立NPC, 大地图游荡",
        "gender": BSSoldierConstants.GENDER_ENUM.FEMALE,
    },
    # MOD: 斗奴主NPC — 奴隶对决主持人 (大地图固定刷新在阿尔塔利斯城外, 不移动不被攻击)
    "mod_slave_duel_host": {
        "name": "斗奴主·薇拉",

        "title": "血沙看台",
        "remark": "奴隶对决主持人, 常驻阿尔塔利斯城外, 完全中立不参与战斗",
        "gender": BSSoldierConstants.GENDER_ENUM.FEMALE,
    },
    # DATA-A: 奴隶王 minor_hero_0013 — 从 6.0x 搬运完整 39 字段数据(奴隶王/血沙看台之王, 等级 60, 全套高等级装备)
    "minor_hero_0013": {
        "name": "奴隶王",

        "title": "血沙看台之王",
        "remark": "斗奴主手下的最强奴隶, 血沙看台不败的传说",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "level": 60,
        "base_strength": 2559,
        "base_agile": 569,
        "base_physical": 3687,
        "base_intelligence": 250,
        "skill_battle_talent": 8,
        "skill_medical": 1,
        "skill_operation": 3,
        "skill_investigation": 2,
        "skill_motility": 4,
        "skill_manage": 1,
        "skill_trade": 1,
        "skill_plunder": 3,
        "skill_train": 2,
        "skill_engineer": 1,
        "skill_strength": 2,
        "skill_agile": 2,
        "skill_physical": 4,
        "skill_charisma": 2,
        "practise_oh_sword": 62,
        "practise_oh_axe": 58,
        "practise_oh_blunt": 70,
        "practise_oh_shield": 55,
        "practise_horse": 40,
        "practise_oh_lance": 48,
        "body": {
            "uid": "body_0001",
            "color": Color("e8c39e"),
        },
        "hair": {
            "uid": "hair_0022",
            "color": Color("d8b24a"),
        },
        "armour": {
            "uid": "armour_0067",
            "quality": BSSoldierConfig.COMMON_NPC_EQUIPMENT_QUALITY,
        },
        "helmet": {
            "uid": "helmet_0083",
            "quality": BSSoldierConfig.COMMON_NPC_EQUIPMENT_QUALITY,
        },
        "shoe": {
            "uid": "shoe_0050",
            "quality": BSSoldierConfig.COMMON_NPC_EQUIPMENT_QUALITY,
        },
        "shoulder": {
            "uid": "shoulder_0039",
            "quality": BSSoldierConfig.COMMON_NPC_EQUIPMENT_QUALITY,
        },
        "weapon1": {
            "uid": "oh_blunt_0003",
            "quality": BSSoldierConfig.COMMON_NPC_EQUIPMENT_QUALITY,
        },
        "weapon2": {
            "uid": "oh_sword_0008",
            "quality": BSSoldierConfig.COMMON_NPC_EQUIPMENT_QUALITY,
        },
        "weapon3": {
            "uid": "oh_shield_0021",
            "quality": BSSoldierConfig.COMMON_NPC_EQUIPMENT_QUALITY,
        },
        "harmour": {
            "uid": "harmour_0020"
        },
    },
}
