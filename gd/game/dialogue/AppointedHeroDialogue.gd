# 分团系统 - 已任命英雄的对话文件
# 当玩家与已任命的分队长队伍对话时使用

extends BaseDialogue

var appointed_hero_uid: String = ""
var is_in_battle: bool = false


func get_current_dialogue_template() -> Dictionary:
    return _T_ROOT_MENU(true)


# 顶层选项。_with_dispatch_blocks 为假时「派遣」不再带那 4 条公共说明：
# 说明完要回到顶层，而说明的 next 不能再指回带说明的顶层，否则模板会无限递归。
func _T_ROOT_MENU(_with_dispatch_blocks: bool) -> Dictionary:
    if appointed_hero_uid == "":
        return {}

    var _option_list = []

    # 如果分队正在战斗中，优先显示加入战斗选项
    if is_in_battle:
        _option_list.append({
            "otype": OPTION_TYPE_ENUM.BATTLE, 
            "oname": "加入战斗", 
            "turn": DialogueConstants.SPEAKER_ENUM.A, 
            "content": [{"clist": ["我来助你一臂之力！"]}], 
        })

    # 战利品收缴选项
    if DialogueCustomUtils.has_loot_for_appointed_team(appointed_hero_uid):
        _option_list.append({
            "otype": OPTION_TYPE_ENUM.TALK, 
            "oname": "收缴战利品", 
            "turn": DialogueConstants.SPEAKER_ENUM.A, 
            "custom_func": {
                "func_name": "collect_loot_from_appointed_team", 
                "params": [appointed_hero_uid]
            }, 
            "content": [{"clist": ["把你战斗中获得的战利品交上来。"]}], 
            "next": _T_LOOT_COLLECTED(), 
        })

    var leading := DialogueCustomUtils.econ_caravan_hero_is_leading(appointed_hero_uid)
    if not leading:
        _option_list.append({
            "otype": OPTION_TYPE_ENUM.TALK,
            "oname": "行动指令",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [{"clist": ["我有新的指令给你。"]}],
            "next": _T_ACTION_SUB_MENU(),
        })
        # 经营支柱 M7：派遣入口，插在「行动指令」后面
        _option_list.append(_econ_dispatch_entry_option(_with_dispatch_blocks))
    # 交付二：自建商队领队接管 / 交接入口
    var _caravan_opt: Dictionary = _econ_caravan_entry_option()
    if not _caravan_opt.is_empty():
        _option_list.append(_caravan_opt)
    # 交付三：单队锁定（不受墨言全军一键姿态覆盖）
    var market: Dictionary = WSData.economy_data.get(EconomyMarketBgConstants.DATA_KEY, {})
    if market.get(EconomyMoyanCommandUtils.MOYAN_KEY, {}).get("unlocked", false):
        _option_list.append(_econ_moyan_lock_option())
    if not leading:
        _option_list.append_array([
            {
                "otype": OPTION_TYPE_ENUM.TALK,
                "oname": "兵力调配",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["我们来调整一下兵力分配。"]}],
                "next": _T_TROOP_SUB_MENU(),
            },
            {
                "otype": OPTION_TYPE_ENUM.TALK,
                "oname": "分队驻扎",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["选择你的驻扎方式。"]}],
                "next": _T_GARRISON_SUB_MENU(),
            },
        ])
    _option_list.append({
        "otype": OPTION_TYPE_ENUM.LEAVE,
        "turn": DialogueConstants.SPEAKER_ENUM.A,
        "oname": "离开",
        "content": [{"clist": ["继续执行你的任务。"]}],
    })

    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": _option_list
    }


func _T_ACTION_SUB_MENU():
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "跟随", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_follow_appointed_team", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [
                    {
                        "custom_choose_func": {
                            "func_name": "is_appointed_team_not_following", 
                            "params": [appointed_hero_uid]
                        }, 
                        "clist": ["跟随我的队伍，我们一起行动。"], 
                        "next": _T_FOLLOW_START(), 
                    }
                ], 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "跟随作战", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_combat_follow_appointed_team", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [
                    {
                        "custom_choose_func": {
                            "func_name": "is_appointed_team_not_combat_following", 
                            "params": [appointed_hero_uid]
                        }, 
                        "clist": ["跟随我作战，看到敌人就主动出击！"], 
                        "next": _T_COMBAT_FOLLOW_START(), 
                    }
                ], 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "停止跟随", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "stop_follow_appointed_team", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [
                    {
                        "custom_choose_func": {
                            "func_name": "is_appointed_team_following", 
                            "params": [appointed_hero_uid]
                        }, 
                        "clist": ["不用再跟着我了，原地待命吧。"], 
                        "next": _T_FOLLOW_STOP(), 
                    }
                ], 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "停止跟随作战", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "stop_combat_follow_appointed_team", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [
                    {
                        "custom_choose_func": {
                            "func_name": "is_appointed_team_combat_following", 
                            "params": [appointed_hero_uid]
                        }, 
                        "clist": ["不用再跟随作战了，原地待命吧。"], 
                        "next": _T_FOLLOW_STOP(), 
                    }
                ], 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "oname": "返回", 
                "content": [{"clist": ["算了，没什么。"]}], 
            }
        ]
    }


# 分队驻扎子菜单
func _T_GARRISON_SUB_MENU():
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "原地驻守", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "content": [{"clist": ["你就在此地驻守巡视。"]}], 
                "next": _T_STATIONARY_GUARD_MENU(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "巡逻各地", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "content": [{"clist": ["我需要你去某个区域巡逻。"]}], 
                "next": _T_PATROL_REGION_MENU(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "oname": "返回", 
                "content": [{"clist": ["算了，改天再说。"]}], 
            }
        ]
    }


# 原地驻守子菜单
func _T_STATIONARY_GUARD_MENU():
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "不攻击领主", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_patrol_appointed_team_no_lord", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [{"clist": ["在此地驻守巡视，但不要攻击领主。"]}], 
                "next": _T_PATROL_START_NO_LORD(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "正常驻守", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_patrol_appointed_team", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [{"clist": ["在此地驻守巡视，遇到敌军就主动出击！"]}], 
                "next": _T_PATROL_START(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "攻击驻卫队", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_patrol_appointed_team_attack_garrison", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [{"clist": ["在此地驻守巡视，优先攻击村庄驻卫队！"]}], 
                "next": _T_PATROL_START_ATTACK_GARRISON(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "补兵巡逻", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_replenish_patrol_appointed_team", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [{"clist": ["在此地驻守巡视，人数不足时自动前往己方领地补充兵力。"]}], 
                "next": _T_PATROL_START_REPLENISH(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "oname": "返回", 
                "content": [{"clist": ["算了，不驻守了。"]}], 
            }
        ]
    }


func _T_PATROL_REGION_MENU():
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "巡视罗奥", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "set_temp_region_patrol_ethnicity", 
                    "params": [WSCountryData.ETHNICITY_ENUM.ROAO]
                }, 
                "content": [{"clist": ["去罗奥地区巡视。"]}], 
                "next": _T_REGION_PATROL_SUB_MENU(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "巡视塞娜", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "set_temp_region_patrol_ethnicity", 
                    "params": [WSCountryData.ETHNICITY_ENUM.SAINA]
                }, 
                "content": [{"clist": ["去塞娜地区巡视。"]}], 
                "next": _T_REGION_PATROL_SUB_MENU(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "巡视马尔科", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "set_temp_region_patrol_ethnicity", 
                    "params": [WSCountryData.ETHNICITY_ENUM.MARKA]
                }, 
                "content": [{"clist": ["去马尔科地区巡视。"]}], 
                "next": _T_REGION_PATROL_SUB_MENU(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "巡视沙鲁克", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "set_temp_region_patrol_ethnicity", 
                    "params": [WSCountryData.ETHNICITY_ENUM.SHALUK]
                }, 
                "content": [{"clist": ["去沙鲁克地区巡视。"]}], 
                "next": _T_REGION_PATROL_SUB_MENU(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "巡视罗德里大陆", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "set_temp_region_patrol_ethnicity", 
                    "params": [""]
                }, 
                "content": [{"clist": ["巡视整片罗德里大陆。"]}], 
                "next": _T_REGION_PATROL_SUB_MENU(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "oname": "返回", 
                "content": [{"clist": ["算了，改天再说。"]}], 
            }
        ]
    }


# 区域巡逻子菜单（根据临时变量选择不攻击领主或正常巡逻）
func _T_REGION_PATROL_SUB_MENU():
    var _ethnicity: String = DialogueCustomUtils._temp_region_ethnicity
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "不攻击领主", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_region_patrol_no_lord", 
                    "params": [appointed_hero_uid, _ethnicity]
                }, 
                "content": [{"clist": ["在该区域巡逻，但不要攻击领主。"]}], 
                "next": _T_PATROL_START_NO_LORD(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "正常巡逻", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_region_patrol", 
                    "params": [appointed_hero_uid, _ethnicity]
                }, 
                "content": [{"clist": ["在该区域巡逻，遇到敌人就主动出击！"]}], 
                "next": _T_PATROL_START(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "攻击驻卫队", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_region_patrol_attack_garrison", 
                    "params": [appointed_hero_uid, _ethnicity]
                }, 
                "content": [{"clist": ["在该区域巡逻，优先攻击村庄驻卫队！"]}], 
                "next": _T_PATROL_START_ATTACK_GARRISON(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "补兵巡逻", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "start_replenish_region_patrol_appointed_team", 
                    "params": [appointed_hero_uid, _ethnicity]
                }, 
                "content": [{"clist": ["在该区域巡逻，人数不足时自动前往己方领地补充兵力。"]}], 
                "next": _T_PATROL_START_REPLENISH(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "oname": "返回", 
                "content": [{"clist": ["算了，不巡逻了。"]}], 
            }
        ]
    }


func _T_TROOP_SUB_MENU():
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "分兵", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "content": [{"clist": ["分一些士兵过来，增强你的队伍实力。"]}], 
                "next": _T_SPLIT_SOLDIER_SELECTION(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK,
                "oname": "英雄分配",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [
                    {
                        "custom_choose_func": {
                            "func_name": "is_appointed_team_hero_slots_full",
                            "params": [appointed_hero_uid]
                        },
                        "clist": ["我想派一位英雄加入你的分队。"],
                        "next": _T_HERO_ASSIGNMENT_FULL(),
                    },
                    {
                        "clist": ["我想派一位英雄加入你的分队。"],
                        "next": _T_HERO_ASSIGNMENT_SELECTION(),
                    }
                ],
            },
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": "归队", 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "return_appointed_hero_to_player", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [{"clist": ["归队吧，我们合并一处。"]}], 
                "next": _T_RETURN_DONE(), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "oname": "返回", 
                "content": [{"clist": ["算了，没什么。"]}], 
            }
        ]
    }


func _T_SPLIT_SOLDIER_SELECTION():
    var _soldier_list: Array = DialogueCustomUtils.get_appointable_soldier_list()
    var _option_list: Array = []
    for _soldier in _soldier_list:
        _option_list.append({
            "otype": OPTION_TYPE_ENUM.TALK, 
            "oname": _soldier.name + "（" + str(_soldier.count) + "人）", 
            "turn": DialogueConstants.SPEAKER_ENUM.A, 
            "content": [{"clist": ["分配一些" + _soldier.name + "给你的队伍。"]}], 
            "next": _T_SPLIT_COUNT_SELECTION(_soldier.uid, _soldier.name), 
        })
    _option_list.append({
        "otype": OPTION_TYPE_ENUM.LEAVE, 
        "turn": DialogueConstants.SPEAKER_ENUM.A, 
        "oname": "返回", 
        "content": [{"clist": ["算了，不分配了。"]}], 
    })
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": _option_list
    }


# 分兵数量选择：10 / 50 / 100（实际分配量受可用士兵数与英雄带兵上限限制）
func _T_SPLIT_COUNT_SELECTION(_soldier_uid: String, _soldier_name: String = ""):
    var _option_list: Array = []
    for _count in [10, 50, 100]:
        _option_list.append({
            "otype": OPTION_TYPE_ENUM.TALK, 
            "oname": "分" + str(_count) + "名", 
            "turn": DialogueConstants.SPEAKER_ENUM.A, 
            "custom_func": {
                "func_name": "split_specific_soldier_to_appointed_team", 
                "params": [appointed_hero_uid, _soldier_uid, _count]
            }, 
            "content": [{"clist": ["分" + str(_count) + "名" + _soldier_name + "给你的队伍。"]}], 
            "next": _T_SPLIT_DONE(), 
        })
    _option_list.append({
        "otype": OPTION_TYPE_ENUM.LEAVE, 
        "turn": DialogueConstants.SPEAKER_ENUM.A, 
        "oname": "返回", 
        "content": [{"clist": ["算了，不分配了。"]}], 
    })
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": _option_list
    }


static func _T_SPLIT_DONE():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["好的，士兵已分配完毕。需要更多士兵的话随时来找我。"]}], 
    }


# MOD: 英雄分配 — 选择要分配的英雄
func _T_HERO_ASSIGNMENT_SELECTION():
    var _hero_list: Array = DialogueCustomUtils.get_assignable_hero_list_for_appointed_team()
    var _option_list: Array = []
    if _hero_list.is_empty():
        return {
            "step_type": STEP_TYPE_ENUM.DIALOG,
            "turn": DialogueConstants.SPEAKER_ENUM.B,
            "content": [{"clist": ["你队伍里没有其他可以分配的英雄了。"]}],
        }
    for _hero in _hero_list:
        _option_list.append({
            "otype": OPTION_TYPE_ENUM.TALK,
            "oname": _hero.name,
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "custom_func": {
                "func_name": "assign_hero_to_appointed_team",
                "params": [appointed_hero_uid, _hero.uid]
            },
            "content": [{"clist": ["派" + _hero.name + "加入你的分队，协助你作战。"]}],
            "next": _T_HERO_ASSIGNMENT_DONE(),
        })
    _option_list.append({
        "otype": OPTION_TYPE_ENUM.LEAVE,
        "turn": DialogueConstants.SPEAKER_ENUM.A,
        "oname": "返回",
        "content": [{"clist": ["算了，暂不分配。"]}],
    })
    return {
        "step_type": STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": _option_list
    }


# MOD: 英雄分配 — 英雄位已满
static func _T_HERO_ASSIGNMENT_FULL():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "content": [{"clist": ["抱歉，我的分队英雄位已满，无法再接收更多英雄了。"]}],
    }


# MOD: 英雄分配 — 分配成功
static func _T_HERO_ASSIGNMENT_DONE():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "content": [{"clist": ["好的，欢迎新伙伴的加入！我们配合得一定会很好。"]}],
    }


static func _T_COMBAT_FOLLOW_START():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["明白！我们紧跟在你身后，附近有敌人立刻出击！"]}], 
    }


static func _T_FOLLOW_START():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["明白，我们会紧跟你的队伍。"]}], 
    }


static func _T_FOLLOW_STOP():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["好的，我们在此待命。"]}], 
    }


static func _T_PATROL_START():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["明白，我会在此地巡逻，遇到敌人绝不放过！"]}], 
    }


static func _T_PATROL_START_NO_LORD():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["明白，我会在此地巡逻，不会攻击领主。"]}], 
    }


static func _T_PATROL_START_ATTACK_GARRISON():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["明白，我会在此地巡逻，优先攻击村庄驻卫队！"]}], 
    }


static func _T_PATROL_START_REPLENISH():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["明白，我会边巡逻边回己方领地补充兵力！"]}], 
    }


static func _T_LOOT_COLLECTED():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["战利品已全部上缴，请查收。"]}], 
    }


static func _T_RETURN_DONE():
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [{"clist": ["明白，我们这就归队。"]}], 
    }


# 战斗对话（使用通用模板）
func get_battle_chat_charge() -> String:
    return [
        "随我冲锋!", 
        "全军出击!", 
        "阵型不乱, 胜利可期!", 
    ].pick_random()

func get_battle_chat_move() -> String:
    return [
        "稳步前进.", 
        "向前推进!", 
        "保持警戒.", 
    ].pick_random()

func get_battle_chat_attack() -> String:
    return [
        "就是现在, 进攻!", 
        "瞄准敌军弱点!", 
    ].pick_random()

func get_battle_chat_injured() -> String:
    return [
        "无妨, 还能再战.", 
        "这点小伤不足挂齿.", 
    ].pick_random()

func get_battle_chat_die() -> String:
    return [
        "棋差一着...", 
        "抱歉...", 
    ].pick_random()

func get_battle_chat_vectory() -> String:
    return [
        "一切尽在掌握.", 
        "此番胜利, 全赖将士用命.", 
    ].pick_random()


# ================================================================ 经营支柱 M7: 派遣（定稿 §3）
#
# 对话引擎的坑：DialogueInterface._choose_content_json 遍历一个 step 的 content 数组，
# 只显示第一条条件成立的项；选项自己的 next 又优先于 content 的 next
# （DialogueInterface._on_dialogue_option_interface_choose）。所以：
#   - 连续几段台词一律一段一个 step，用 next 串起来；
#   - 三个活和「派遣」只把 next 写在 content 项上，靠它「说明完回到顶层」或「进子菜单」。
# 不能派的 8 条说明按定稿顺序取第一条成立的，文字全在 EconomyDispatchTextConstants 里。


# 顶层那一项：本分队没差事是「派遣」，有差事是「差事」
func _econ_dispatch_entry_option(_with_dispatch_blocks: bool) -> Dictionary:
    if DialogueCustomUtils.econ_dispatch_is_active(appointed_hero_uid):
        return {
            "otype": OPTION_TYPE_ENUM.TALK, 
            "oname": EconomyDispatchTextConstants.OPTION_BUSY, 
            "turn": DialogueConstants.SPEAKER_ENUM.A, 
            "content": [
                {
                    "clist": [
                        DialogueCustomUtils.econ_dispatch_status_text(appointed_hero_uid)
                    ], 
                    "next": _T_DISPATCH_BUSY_MENU(), 
                }
            ], 
        }
    return {
        "otype": OPTION_TYPE_ENUM.TALK, 
        "oname": EconomyDispatchTextConstants.OPTION_DISPATCH, 
        "turn": DialogueConstants.SPEAKER_ENUM.A, 
        "content": _econ_dispatch_entry_content(_with_dispatch_blocks), 
    }


# 「派遣」这一项要说的：先 4 条公共说明，都成立才说「给你派个活。」并进子菜单
func _econ_dispatch_entry_content(_with_dispatch_blocks: bool) -> Array:
    var _content_list: Array = []
    if _with_dispatch_blocks:
        _content_list.append(_econ_dispatch_block_item(
            "econ_dispatch_busy_elsewhere", [appointed_hero_uid], 
            EconomyDispatchTextConstants.BLOCK_BUSY
        ))
        _content_list.append(_econ_dispatch_block_item(
            "econ_dispatch_in_battle", [appointed_hero_uid], 
            EconomyDispatchTextConstants.BLOCK_IN_BATTLE
        ))
        _content_list.append(_econ_dispatch_block_item(
            "econ_dispatch_has_temp_soldier", [appointed_hero_uid], 
            EconomyDispatchTextConstants.BLOCK_TEMP_SOLDIER
        ))
        _content_list.append(_econ_dispatch_block_item(
            "econ_dispatch_too_few_soldiers", [appointed_hero_uid], 
            EconomyDispatchTextConstants.BLOCK_TOO_FEW
        ))
    _content_list.append({
        "clist": [EconomyDispatchTextConstants.TEXT_DISPATCH], 
        "next": _T_DISPATCH_SUB_MENU(_with_dispatch_blocks), 
    })
    return _content_list


# 一条「不能派」的说明；说完回到顶层选项
func _econ_dispatch_block_item(_func_name: String, _params: Array, _text: String) -> Dictionary:
    var _custom_choose_func: Dictionary = {"func_name": _func_name}
    if not _params.is_empty():
        _custom_choose_func["params"] = _params
    return {
        "custom_choose_func": _custom_choose_func, 
        "clist": [_text], 
        "next": _T_ROOT_MENU(false), 
    }


# 派遣子菜单：三个活 + 返回
func _T_DISPATCH_SUB_MENU(_with_blocks: bool = true):
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": EconomyDispatchTextConstants.OPTION_ESCORT, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "content": _econ_dispatch_kind_content(
                    EconomyDispatchConstants.KIND_ESCORT, _with_blocks
                ), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": EconomyDispatchTextConstants.OPTION_GUARD, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "content": _econ_dispatch_kind_content(
                    EconomyDispatchConstants.KIND_GUARD, _with_blocks
                ), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": EconomyDispatchTextConstants.OPTION_CLEAR, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "content": _econ_dispatch_kind_content(
                    EconomyDispatchConstants.KIND_CLEAR, _with_blocks
                ), 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "oname": EconomyDispatchTextConstants.OPTION_BACK, 
                "content": [{"clist": [EconomyDispatchTextConstants.TEXT_BACK_DISPATCH]}], 
            }
        ]
    }


# 一个活要说的：先它自己的说明，都不成立才说那句话并进列表
# 说明用的是 econ_dispatch_no_* 反向封装（content 的 custom_choose_func 是成立才显示）
func _econ_dispatch_kind_content(_kind: String, _with_blocks: bool) -> Array:
    var _content_list: Array = []
    if _with_blocks:
        match _kind:
            EconomyDispatchConstants.KIND_ESCORT:
                _content_list.append(_econ_dispatch_block_item(
                    "econ_dispatch_no_license", [], 
                    EconomyDispatchTextConstants.BLOCK_NO_LICENSE
                ))
                _content_list.append(_econ_dispatch_block_item(
                    "econ_dispatch_no_escort_option", [appointed_hero_uid], 
                    EconomyDispatchTextConstants.BLOCK_NO_CITY
                ))
            EconomyDispatchConstants.KIND_GUARD:
                _content_list.append(_econ_dispatch_block_item(
                    "econ_dispatch_no_shop", [], 
                    EconomyDispatchTextConstants.BLOCK_NO_SHOP
                ))
            EconomyDispatchConstants.KIND_CLEAR:
                _content_list.append(_econ_dispatch_block_item(
                    "econ_dispatch_raid_closed", [], 
                    EconomyDispatchTextConstants.BLOCK_RAID_CLOSED
                ))
    _content_list.append({
        "clist": [_econ_dispatch_kind_text(_kind)], 
        "next": _econ_dispatch_list_step(_kind), 
    })
    return _content_list


func _econ_dispatch_kind_text(_kind: String) -> String:
    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            return EconomyDispatchTextConstants.TEXT_ESCORT
        EconomyDispatchConstants.KIND_GUARD:
            # 台词里带每天多少德里，数字从常量取（不写死）
            return StringUtils.replace(
                EconomyDispatchTextConstants.TEXT_GUARD,
                [EconomyDispatchConstants.GUARD_REWARD_PER_DAY]
            )
        EconomyDispatchConstants.KIND_CLEAR:
            return EconomyDispatchTextConstants.TEXT_CLEAR
    return ""


# 选城 / 选店 / 选村那一屏：每项点一下就派出（custom_func），说完回话就结束
func _econ_dispatch_list_step(_kind: String) -> Dictionary:
    var _option_list: Array = []
    for _option in _econ_dispatch_kind_options(_kind):
        if not (_option is Dictionary):
            continue
        var _name: String = str(_option.get("name", ""))
        var _location_code: String = str(_option.get("location_code", ""))
        _option_list.append({
            "otype": OPTION_TYPE_ENUM.TALK, 
            "oname": str(_option.get("text", "")), 
            "turn": DialogueConstants.SPEAKER_ENUM.A, 
            "custom_func": {
                "func_name": "econ_dispatch_start", 
                "params": [appointed_hero_uid, _kind, _location_code]
            }, 
            "content": [{"clist": [_econ_dispatch_speech(_kind, _name)]}], 
            "next": _econ_dispatch_reply_step(_kind, _name), 
        })
    # 兜底：一个可选的地点都没有时只留「返回」，别给一屏空选项
    if _option_list.is_empty():
        _option_list.append({
            "otype": OPTION_TYPE_ENUM.LEAVE, 
            "turn": DialogueConstants.SPEAKER_ENUM.A, 
            "oname": EconomyDispatchTextConstants.OPTION_BACK, 
            "content": [{"clist": [EconomyDispatchTextConstants.TEXT_BACK_DISPATCH]}], 
        })
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": _option_list
    }


func _econ_dispatch_kind_options(_kind: String) -> Array:
    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            return DialogueCustomUtils.econ_dispatch_get_escort_options(appointed_hero_uid)
        EconomyDispatchConstants.KIND_GUARD:
            return DialogueCustomUtils.econ_dispatch_get_guard_options(appointed_hero_uid)
        EconomyDispatchConstants.KIND_CLEAR:
            return DialogueCustomUtils.econ_dispatch_get_clear_options(appointed_hero_uid)
    return []


# 选中地点时玩家说的那句
func _econ_dispatch_speech(_kind: String, _name: String) -> String:
    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            return StringUtils.replace(EconomyDispatchTextConstants.SPEECH_ESCORT, [_name])
        EconomyDispatchConstants.KIND_GUARD:
            return StringUtils.replace(EconomyDispatchTextConstants.SPEECH_GUARD, [_name])
        EconomyDispatchConstants.KIND_CLEAR:
            return StringUtils.replace(EconomyDispatchTextConstants.SPEECH_CLEAR, [_name])
    return ""


# 分队长出发后的回话（单独一段，不跟上一段挤在一个 step 里）
# 派不出去时（清剿比战力不过）改说那句说明：content 的第一条带 custom_choose_func，
# 成立就显示它、不成立才说回话（照 DialogueInterface._choose_content_json 取第一条成立的）。
# 那句说明是运行时拼的（带两个战力数字），所以 clist 写占位符，用 str_from_func 填。
func _econ_dispatch_reply_step(_kind: String, _name: String) -> Dictionary:
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [
            {
                "clist": ["#{0}"], 
                "str_from_func": [
                    {"func_name": "econ_dispatch_fail_text", "params": [appointed_hero_uid]}
                ], 
                "custom_choose_func": {
                    "func_name": "econ_dispatch_has_fail", "params": [appointed_hero_uid]
                }, 
            }, 
            {"clist": [_econ_dispatch_reply(_kind, _name)]}, 
        ], 
    }


func _econ_dispatch_reply(_kind: String, _name: String) -> String:
    match _kind:
        EconomyDispatchConstants.KIND_ESCORT:
            return StringUtils.replace(EconomyDispatchTextConstants.REPLY_ESCORT, [_name])
        EconomyDispatchConstants.KIND_GUARD:
            return StringUtils.replace(EconomyDispatchTextConstants.REPLY_GUARD, [_name])
        EconomyDispatchConstants.KIND_CLEAR:
            return StringUtils.replace(EconomyDispatchTextConstants.REPLY_CLEAR, [_name])
    return ""


# 有差事时的「差事」子菜单：取消差事 / 返回
func _T_DISPATCH_BUSY_MENU():
    return {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK, 
                "oname": EconomyDispatchTextConstants.OPTION_CANCEL, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "custom_func": {
                    "func_name": "econ_dispatch_cancel", 
                    "params": [appointed_hero_uid]
                }, 
                "content": [{"clist": [EconomyDispatchTextConstants.TEXT_CANCEL]}], 
                "next": {
                    "step_type": STEP_TYPE_ENUM.DIALOG, 
                    "turn": DialogueConstants.SPEAKER_ENUM.B, 
                    "content": [
                        {"clist": [EconomyDispatchTextConstants.TEXT_CANCEL_REPLY]}
                    ], 
                }, 
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "turn": DialogueConstants.SPEAKER_ENUM.A, 
                "oname": EconomyDispatchTextConstants.OPTION_BACK, 
                "content": [{"clist": [EconomyDispatchTextConstants.TEXT_BACK]}], 
            }
        ]
    }


# ================================================================ 交付二：自建商队领队接管与交接
func _econ_caravan_entry_option() -> Dictionary:
    if DialogueCustomUtils.econ_caravan_hero_is_leading(appointed_hero_uid):
        return {
            "otype": OPTION_TYPE_ENUM.TALK,
            "oname": "自建商队（带队中）",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "content": [
                {
                    "clist": [DialogueCustomUtils.econ_caravan_hero_status_text(appointed_hero_uid)],
                    "next": {
                        "step_type": STEP_TYPE_ENUM.OPTION,
                        "option_content": "要把这支商队交接给普通领队续跑吗？",
                        "option_list": [
                            {
                                "otype": OPTION_TYPE_ENUM.TALK,
                                "oname": "交接给普通领队",
                                "turn": DialogueConstants.SPEAKER_ENUM.A,
                                "custom_func": {
                                    "func_name": "econ_caravan_handoff_to_hired",
                                    "params": [appointed_hero_uid],
                                },
                                "content": [{"clist": ["我这就核对车货和交接费用。"]}],
                            },
                            {
                                "otype": OPTION_TYPE_ENUM.LEAVE,
                                "oname": "继续带队跑商",
                                "turn": DialogueConstants.SPEAKER_ENUM.A,
                                "content": [{"clist": ["明白，我会照看好这批车货。"]}],
                            },
                        ],
                    },
                }
            ],
        }
    if not EconomyDispatchUtils.hero_has_dispatch(appointed_hero_uid) and DialogueCustomUtils.econ_caravan_has_hired_available():
        return {
            "otype": OPTION_TYPE_ENUM.TALK,
            "oname": "接管自建商队",
            "turn": DialogueConstants.SPEAKER_ENUM.A,
            "custom_func": {
                "func_name": "econ_caravan_assign_hero",
                "params": [appointed_hero_uid],
            },
            "content": [{"clist": ["我先确认分队和商队能否在出发地会合。"]}],
        }
    return {}


# ================================================================ 交付三：单队锁定开关
func _econ_moyan_lock_option() -> Dictionary:
    var _locked: bool = DialogueCustomUtils.econ_moyan_is_squad_locked(appointed_hero_uid)
    return {
        "otype": OPTION_TYPE_ENUM.TALK,
        "oname": "解锁分队" if _locked else "锁定分队",
        "turn": DialogueConstants.SPEAKER_ENUM.A,
        "custom_func": {
            "func_name": "econ_moyan_toggle_squad_lock",
            "params": [appointed_hero_uid],
        },
        "content": [{"clist": ["已解除本分队锁定，此后跟随全军姿态调整。" if _locked else "已锁定本分队，切换全军姿态时将跳过本队。"]}],
    }
