extends BaseDialogue

# 正在坠机的修改 - 帝国联盟军对话

const CHASE_DIALOGUE_0001 = {
    "step_type": STEP_TYPE_ENUM.DIALOG, 
    "turn": DialogueConstants.SPEAKER_ENUM.B, 
    "content": [
        {
            "clist": [
                "四国联盟奉命行事，你无处可逃!", 
                "放下武器投降，联盟军饶你不死!", 
                "奉四国联盟之令，清除一切威胁!", 
            ]
        }
    ], 
    "next": {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.ENEMY_PREPARES_ATTACK, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.BATTLE, 
                "oname": "迎战", 
                "content": [
                    {
                        "clist": [
                            "既然你们执意要战，那就来吧!", 
                            "联盟军又如何? 我不会屈服!", 
                            "来吧，让我看看联盟军的实力!", 
                        ]
                    }, 
                ]
            }, 
            {
                "otype": OPTION_TYPE_ENUM.FLEE, 
                "oname": "逃跑", 
                "content": [
                    {
                        "clist": [
                            DialogueConstants.DIALOGUE_NARRATOR.WE_CHOOSE_TO_FLEE
                        ]
                    }
                ]
            }
        ]
    }
}

const FEAR_DIALOGUE_0001 = {
    "step_type": STEP_TYPE_ENUM.DIALOG, 
    "turn": DialogueConstants.SPEAKER_ENUM.B, 
    "content": [
        {
            "clist": [
                "哼，居然有这种实力...但联盟军的使命不会改变!", 
                "你比我们预想的要强，但这不会改变结果!", 
            ]
        }
    ], 
    "next": {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_OUR_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.BATTLE, 
                "oname": "进攻", 
                "content": [
                    {
                        "clist": [
                            "联盟军绝不退缩!", 
                            "为了四国的和平，前进!", 
                        ]
                    }, 
                ]
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "oname": "离开", 
                "content": [
                    {
                        "clist": [
                            DialogueConstants.DIALOGUE_NARRATOR.WE_CHOOSE_TO_LEAVE
                        ]
                    }
                ]
            }
        ]
    }
}

const FEAR_DIALOGUE_0002 = {
    "step_type": STEP_TYPE_ENUM.DIALOG, 
    "turn": DialogueConstants.SPEAKER_ENUM.B, 
    "content": [
        {
            "clist": [
                "有意思...看来我们需要认真对待你了.", 
            ]
        }
    ], 
    "next": {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_OUR_NEXT_STEPS, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.BATTLE, 
                "oname": "进攻", 
                "content": [
                    {
                        "clist": [
                            "全军出击!", 
                            "为了联盟的荣耀!", 
                        ]
                    }, 
                ]
            }, 
            {
                "otype": OPTION_TYPE_ENUM.LEAVE, 
                "oname": "离开", 
                "content": [
                    {
                        "clist": [
                            DialogueConstants.DIALOGUE_NARRATOR.WE_CHOOSE_TO_LEAVE
                        ]
                    }
                ]
            }
        ]
    }
}

const HAPPY_DIALOGUE_0001 = {
    "step_type": STEP_TYPE_ENUM.DIALOG, 
    "turn": DialogueConstants.SPEAKER_ENUM.B, 
    "content": [
        {
            "clist": [
                "四国联盟巡逻队在此，接受检查!", 
                "站住! 联盟军例行巡查!", 
                "你看起来不像善类，联盟军有权盘查!", 
            ]
        }
    ], 
    "next": {
        "step_type": STEP_TYPE_ENUM.OPTION, 
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.ENEMY_PREPARES_ATTACK, 
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.BATTLE, 
                "oname": "迎战", 
                "content": [
                    {
                        "clist": [
                            "反抗联盟军? 你这是自寻死路!", 
                            "既然你选择与联盟为敌，那就消灭你!", 
                        ]
                    }, 
                ]
            }, 
            {
                "otype": OPTION_TYPE_ENUM.FLEE, 
                "oname": "逃跑", 
                "content": [
                    {
                        "clist": [
                            DialogueConstants.DIALOGUE_NARRATOR.WE_CHOOSE_TO_FLEE
                        ]
                    }
                ]
            }
        ]
    }
}

func get_current_dialogue_template() -> Dictionary:

    if b_team_dialogue_info.is_chase_player:
        return CHASE_DIALOGUE_0001
    else:
        if a_team_dialogue_info.combat_power > b_team_dialogue_info.combat_power:
            return [FEAR_DIALOGUE_0001, FEAR_DIALOGUE_0002].pick_random()
        else:
            return HAPPY_DIALOGUE_0001
