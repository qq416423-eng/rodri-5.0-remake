# 正在坠机的修改

class_name HeroDefaultData

# 经营支柱 M8: const → static var。MOD NPC 的立绘只能并进这里
# （HeroPortrait.gd 在禁改目录，只认 HeroDefaultData.hero_default_data 这个名字），
# 而 const 字典运行期只读，加不进去。全仓 7 处引用都在函数内读取，行为不变。
static var hero_default_data: Dictionary = {
    CreateCharacterConstants.PLAYER_HERO_CODE: {
        "dialogue_gd": "PlayerHeroDialogue", 
    }, 

    "minor_hero_0001": {
        "dialogue_gd": "MinorHero0001Dialogue", 
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/minor_hero_0001.png", 
    }, 

    "wild_hero_0001": {
        "dialogue_gd": "WildHero0001Dialogue", 

        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0001.png", 

        "skill_max": {
            "skill_battle_talent": 17, 
            "skill_medical": 16, 
            "skill_operation": 14, 
            "skill_investigation": 19, 
            "skill_motility": 18, 
            "skill_manage": 17, 
            "skill_trade": 14, 
            "skill_plunder": 17, 
            "skill_train": 17, 
            "skill_engineer": 17, 
            "skill_strength": 17, 
            "skill_agile": 15, 
            "skill_physical": 17, 
            "skill_charisma": 15, 
        }, 
    }, 

    "wild_hero_0002": {
        "dialogue_gd": "WildHero0002Dialogue", 
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0002.png", 
        "skill_max": {
            "skill_battle_talent": 17, 
            "skill_medical": 18, 
            "skill_operation": 16, 
            "skill_investigation": 15, 
            "skill_motility": 14, 
            "skill_manage": 18, 
            "skill_trade": 17, 
            "skill_plunder": 16, 
            "skill_train": 15, 
            "skill_engineer": 14, 
            "skill_strength": 17, 
            "skill_agile": 17, 
            "skill_physical": 16, 
            "skill_charisma": 18, 
        }, 
    }, 

    "wild_hero_0004": {
        "dialogue_gd": "WildHero0004Dialogue", 
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0004.png", 
        "skill_max": {
            "skill_battle_talent": 12, 
            "skill_medical": 16, 
            "skill_operation": 16, 
            "skill_investigation": 16, 
            "skill_motility": 12, 
            "skill_manage": 18, 
            "skill_trade": 19, 
            "skill_plunder": 13, 
            "skill_train": 12, 
            "skill_engineer": 12, 
            "skill_strength": 13, 
            "skill_agile": 13, 
            "skill_physical": 13, 
            "skill_charisma": 19, 
            "skill_special_methodical": 18, 
        }, 
    }, 

    "wild_hero_0005": {
        "dialogue_gd": "WildHero0005Dialogue", 
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0005.png", 
        "skill_max": {
            "skill_battle_talent": 18, 
            "skill_medical": 12, 
            "skill_operation": 12, 
            "skill_investigation": 17, 
            "skill_motility": 17, 
            "skill_manage": 15, 
            "skill_trade": 13, 
            "skill_plunder": 17, 
            "skill_train": 17, 
            "skill_engineer": 13, 
            "skill_strength": 14, 
            "skill_agile": 19, 
            "skill_physical": 16, 
            "skill_charisma": 14, 
        }, 
    }, 

    "wild_hero_0006": {
        "dialogue_gd": "WildHero0006Dialogue", 
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0006.png", 
        "skill_max": {
            "skill_battle_talent": 15, 
            "skill_medical": 13, 
            "skill_operation": 12, 
            "skill_investigation": 19, 
            "skill_motility": 16, 
            "skill_manage": 13, 
            "skill_trade": 16, 
            "skill_plunder": 18, 
            "skill_train": 13, 
            "skill_engineer": 12, 
            "skill_strength": 13, 
            "skill_agile": 17, 
            "skill_physical": 24, 
            "skill_charisma": 13, 
        }, 
    }, 

    "wild_hero_0007": {
        "dialogue_gd": "WildHero0007Dialogue", 
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0007.png", 
        "skill_max": {
            "skill_battle_talent": 14, 
            "skill_medical": 14, 
            "skill_operation": 12, 
            "skill_investigation": 12, 
            "skill_motility": 12, 
            "skill_manage": 17, 
            "skill_trade": 14, 
            "skill_plunder": 12, 
            "skill_train": 12, 
            "skill_engineer": 19, 
            "skill_strength": 16, 
            "skill_agile": 17, 
            "skill_physical": 15, 
            "skill_charisma": 14, 
            "skill_special_blunt_master": 20, 
            "skill_special_fear_ride": 10, 
        }, 
    }, 

    "wild_hero_0008": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0008.png", 
        "dialogue_gd": "WildHero0008Dialogue", 
    }, 

    "wild_hero_0009": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0009.png", 
        "dialogue_gd": "WildHero0009Dialogue", 
    }, 

    "wild_hero_0010": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0010.png", 
        "dialogue_gd": "WildHero0010Dialogue", 
    }, 

    "wild_hero_0011": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0011.png", 
        "dialogue_gd": "WildHero0011Dialogue", 
    }, 

    "wild_hero_0012": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0012.png", 
        "dialogue_gd": "WildHero0012Dialogue", 
    }, 

    "wild_hero_0013": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/wild_hero_0013.png", 
        "dialogue_gd": "WildHero0013Dialogue", 
    }, 
    "minor_hero_0002": {
        "dialogue_gd": "SlaveTraderCommonDialogue", 
    }, 
    "minor_hero_0003": {
        "dialogue_gd": "SlaveTraderCommonDialogue", 
    }, 
    "minor_hero_0004": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/minor_hero_0004.png", 
        "name": "杜克", 
        "title": "奴隶贩子", 
        "dialogue_gd": "MinorHero0004Dialogue", 
    }, 
    "minor_hero_0005": {
        "dialogue_gd": "SlaveTraderCommonDialogue", 
    }, 
    "minor_hero_0006": {
        "dialogue_gd": "SlaveTraderCommonDialogue", 
    }, 
    "minor_hero_0007": {
        "dialogue_gd": "SlaveTraderCommonDialogue", 
    }, 
    "minor_hero_0008": {
        "dialogue_gd": "SlaveTraderCommonDialogue", 
    }, 
    "minor_hero_0009": {
        "dialogue_gd": "SlaveTraderCommonDialogue", 
    }, 

    "minor_hero_0010": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/minor_hero_0010.png", 
        "dialogue_gd": "MinorHero0010Dialogue", 
    }, 
    "minor_hero_0011": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/minor_hero_0011.png", 
    }, 

    "mod_hero_0002": {
        "dialogue_gd": "ModHero0002Dialogue", 
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/mod_hero_0002.png", 
        "skill_max": {
            "skill_battle_talent": 14, 
            "skill_medical": 16, 
            "skill_operation": 18, 
            "skill_investigation": 18, 
            "skill_motility": 14, 
            "skill_manage": 19, 
            "skill_trade": 16, 
            "skill_plunder": 12, 
            "skill_train": 17, 
            "skill_engineer": 16, 
            "skill_strength": 13, 
            "skill_agile": 14, 
            "skill_physical": 13, 
            "skill_charisma": 16, 
            "skill_special_methodical": 19, 
        }, 
    }, 

    "mod_hero_0003": {
        "dialogue_gd": "ModHero0003Dialogue", 
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/mod_hero_0003.png", 
        # MOD: 不笑面板改造 — 技能上限按定案面板: 体魄20/猛虎20/近战20/战斗25/医疗20/手术20/侦查18/机动15/管理50/交易20/掠夺20/训练18/工程18/魅力30/惧马21
        "skill_max": {
            "skill_battle_talent": 25, 
            "skill_medical": 20, 
            "skill_operation": 20, 
            "skill_investigation": 18, 
            "skill_motility": 15, 
            "skill_manage": 50, 
            "skill_trade": 20, 
            "skill_plunder": 20, 
            "skill_train": 18, 
            "skill_engineer": 18, 
            "skill_strength": 20, 
            "skill_agile": 20, 
            "skill_physical": 20, 
            "skill_charisma": 30, 
            "skill_special_fear_ride": 21, 
            "skill_special_vampire": 15, 
            "skill_special_bite": 15, 
        }, 
    }, 

    "lord_hero_0001": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0001.png", 
        "dialogue_gd": "LordHero0001Dialogue", 
    }, 

    "lord_hero_0002": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0002.png", 
        "dialogue_gd": "LordHero0002Dialogue", 
    }, 

    "lord_hero_0003": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0003.png", 
        "dialogue_gd": "LordHero0003Dialogue", 
    }, 

    "lord_hero_0004": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0004.png", 
        "dialogue_gd": "LordHero0004Dialogue", 
    }, 

    "lord_hero_0005": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0005.png", 
        "dialogue_gd": "LordHero0005Dialogue", 
    }, 

    "lord_hero_0006": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0006.png", 
        "dialogue_gd": "LordHero0006Dialogue", 
    }, 

    "lord_hero_0007": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0007.png", 
        "dialogue_gd": "LordHero0007Dialogue", 
    }, 

    "lord_hero_0008": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0008.png", 
        "dialogue_gd": "LordHero0008Dialogue", 
    }, 

    "lord_hero_0009": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0009.png", 
        "dialogue_gd": "LordHero0009Dialogue", 
    }, 

    "lord_hero_0010": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0010.png", 
        "dialogue_gd": "LordHero0010Dialogue", 
    }, 

    "lord_hero_0011": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0011.png", 
        "dialogue_gd": "LordHero0011Dialogue", 
    }, 

    "lord_hero_0012": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0012.png", 
        "dialogue_gd": "LordHero0012Dialogue", 
    }, 

    "lord_hero_0013": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0013.png", 
        "dialogue_gd": "LordHero0013Dialogue", 
    }, 

    "lord_hero_0014": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0014.png", 
        "dialogue_gd": "LordHero0014Dialogue", 
    }, 

    "lord_hero_0015": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0015.png", 
        "dialogue_gd": "LordHero0015Dialogue", 
    }, 

    "lord_hero_0016": {
        "use_whole": true, 
        "whole_pic": "res://resource/portrait/lord_hero_0016.png", 
        "dialogue_gd": "LordHero0016Dialogue", 
    }, 

    "mod_lord_hero_0001": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/mod_lord_hero_0001.png",
        "dialogue_gd": "ModLordHero0001Dialogue",
    },

    "mod_lord_hero_0002": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/mod_lord_hero_0002.png",
        "dialogue_gd": "ModLordHero0002Dialogue",
    },

    "village_guard": {
        "dialogue_gd": "VillageGuardDialogue",
        "use_whole": true,
        "whole_pic": "res://resource/portrait/unknow_male.png",
    },
    "village_defender": {
        "dialogue_gd": "VillageGuardDialogue",
        "use_whole": true,
        "whole_pic": "res://resource/portrait/unknow_male.png",
    }, 
    # MOD: 铁匠/军需人员NPC — 使用默认头像
    "mod_blacksmith_armour": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/unknow_male.png",
    },
    "mod_blacksmith_weapon": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/unknow_male.png",
    },
    "mod_blacksmith_harmour": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/unknow_male.png",
    },
    "mod_quartermaster": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/unknow_male.png",
    },
    # 经营支柱 M9: 税务官 — 村庄厅里的税率入口（卡片上不显示头像，对话用默认头像）
    "mod_tax_officer": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/unknow_male.png",
        "dialogue_gd": "ModTaxOfficerDialogue",
    },
    # 正在坠机的修改 - 多明尼卡教修女NPC
    "minor_hero_0012": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/minor_hero_0012.png",
        "dialogue_gd": "MinorHero0012Dialogue",
    },
    # MOD: 斗奴主NPC — 奴隶对决主持人(专属肖像+专属对话)
    "mod_slave_duel_host": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/mod_slave_duel_host.png",
        "dialogue_gd": "ModSlaveDuelHostDialogue",
    },
    # MOD: 赌物人NPC — 猜装备价格赌局(每座城市的酒馆都有一位, 只出本城国家的装备)
    "mod_appraiser": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/unknow_male.png",
        "dialogue_gd": "ModAppraiserDialogue",
    },
    # DATA-A: 铁血 imperial_union_commander — 从 6.0x 搬运(专属整图肖像+专属对话 ImperialUnionDialogue)
    "imperial_union_commander": {
        "dialogue_gd": "ImperialUnionDialogue",
        "use_whole": true,
        "whole_pic": "res://resource/portrait/imperial_union_commander.png",
    },
    # DATA-A: 奴隶王 minor_hero_0013 — 从 6.0x 搬运(专属整图肖像+专属对话 MinorHero0013Dialogue)
    "minor_hero_0013": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/minor_hero_0013.png",
        "dialogue_gd": "MinorHero0013Dialogue",
    },
    # DATA-A: 赌狗 tavern_card_player — 酒馆牌局 NPC(5.0 完全没有, 本次新增; 专属肖像+专属对话 TavernCardPlayerDialogue)
    "tavern_card_player": {
        "use_whole": true,
        "whole_pic": "res://resource/portrait/tavern_card_player.png",
        "dialogue_gd": "TavernCardPlayerDialogue",
    },
}

static func get_skill_max_info(_hero_uid: String) -> Dictionary:
    ensure_npc_registry_merged()
    if not hero_default_data.has(_hero_uid):
        return {}

    if not hero_default_data.get(_hero_uid).has("skill_max"):
        return {}

    return hero_default_data.get(_hero_uid).skill_max


static func get_dialogue_gd_path(_hero_uid: String) -> String:
    ensure_npc_registry_merged()
    # 注册表里的 NPC 以注册表为准：对话脚本和英雄名单同一张表，漏登记由 validate() 报出来
    if ModNpcRegistry.has_npc(_hero_uid):
        var _npc: Dictionary = ModNpcRegistry.get_npc(_hero_uid)
        if str(_npc.get("dialogue_mode", "")) == ModNpcRegistry.DIALOGUE_MODE_FILE:
            return DialogueUtils.get_dialogue_path(str(_npc.get("dialogue_gd", "")))
        # 内嵌对话的（铁匠、军需）由 MWorldScene 自己拼模板，这里照旧给空
        return ""

    if not hero_default_data.has(_hero_uid):
        return ""

    if not hero_default_data.get(_hero_uid).has("dialogue_gd"):
        return ""


    return DialogueUtils.get_dialogue_path(hero_default_data.get(_hero_uid).dialogue_gd)


# 注册表只并一次。启动时 reset_hero_dic() 会先调它，立绘那处读的就是并完的表
static var _npc_registry_merged: bool = false


static func ensure_npc_registry_merged() -> void:
    if _npc_registry_merged:
        return
    _npc_registry_merged = true
    ModNpcRegistry.apply_to_hero_default_data(hero_default_data)