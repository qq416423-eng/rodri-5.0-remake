# KING: 奴隶王(minor_hero_0013)对话(搬运自6.0x): 初见/被俘/释放全套台词
extends BaseDialogue

const HERO_UID: = "minor_hero_0013"




# KING: 初见台词入口
func get_current_dialogue_template()-> Dictionary:
    return _T_MEET()


func get_hero_uid()-> String:
    return HERO_UID


static func _T_MEET()-> Dictionary:
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": HERO_UID,
        "content": [
            {
                "clist": [
                    "（他抬起眼皮看了你一眼, 又低下头去）锁链困得住手脚, 困不住别的。",
                    "（他活动了一下手腕上的镣铐）想看我的下场? 血沙看台三十年, 没人做到过。",
                ]
            },
        ],
        "next": {
            "step_type": STEP_TYPE_ENUM.OPTION,
            "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
            "option_list": [
                {
                    "otype": OPTION_TYPE_ENUM.LEAVE,
                    "oname": "离开",
                    "turn": DialogueConstants.SPEAKER_ENUM.A,
                    "content": [
                        {
                            "clist": [
                                "告辞。",
                            ]
                        }
                    ],
                },
            ]
        },
    }


# KING: 奴隶王被玩家击败俘虏后的台词
func get_captured_dialogue_after_battle_player_content()-> Array:
    return[
        [
            "你输了, 老实点。",
            "从今天起, 你是我的俘虏了。",
        ]
    ]


# KING: 奴隶王俘获玩家时的台词
func get_captured_dialogue_after_battle_content()-> Array:
    return[
        [
            "赢了我的人, 困不住我的心。笼子关得住这副身板, 关不住别的东西。",
            "运气罢了。再打十场, 躺下的就是你。",
            "随便你。锁链我戴了半辈子, 不差这一副。",
        ]
    ]


# KING: 奴隶王等待赎身期间的台词
func get_hero_wait_for_release_dialogue_content()-> Array:
    var _player_name: String = SoldierUtils.get_player_name()

    return[
        [
            "[" + _player_name + "], 别指望我下跪。膝盖是自己的, 命是别人的, 我只交出后者。",
            "（他背对着你, 头也没回）想听我喊主人? 下辈子吧。",
            "[" + _player_name + "], 我认赌, 但不服你。有本事就一直赢下去。",
        ]
    ]


# KING: 赎身报价台词
func _get_release_hero_ransom_amount_content()-> Array:
    return[
        "拿这 [#{0}] 德里去。不是求你, 是赎我自己的命——价码我认。",
        "[#{0}] 德里。薇拉养我一场, 这钱够她再喂十年奴隶了。",
    ]


# KING: 奴隶王被赎走后的台词
func get_hero_released_by_ransom_content()-> Array:
    var _player_name: String = SoldierUtils.get_player_name()

    return[
        [
            "[" + _player_name + "], 记住今天。不是感恩——是记账。",
            "（他走出笼子, 没有回头）后会有的。",
        ],
    ]