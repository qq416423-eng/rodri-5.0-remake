# CARD-B: 搬运自v60x
extends BaseDialogue

const HERO_UID: String = "tavern_card_player"


func get_current_dialogue_template()-> Dictionary:
    return _T_MEET()


func get_hero_uid()-> String:
    return HERO_UID


static func _T_MEET()-> Dictionary:
    var _options: Dictionary = {
        "step_type": STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK,
                "oname": "来一局二十一点",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["来一局二十一点。"]}],
            },
            {
                "otype": OPTION_TYPE_ENUM.TALK,
                "oname": "来一局比大小",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["来一局比大小，一张定输赢。"]}],
            },
            {
                "otype": OPTION_TYPE_ENUM.TALK,
                "oname": "来一局炸金花",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["来一局炸金花。"]}],
            },
            {
                "otype": OPTION_TYPE_ENUM.TALK,
                "oname": "聊两句",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["你天天泡在牌桌上？"]}],
                "next": {
                    "step_type": STEP_TYPE_ENUM.DIALOG,
                    "turn": DialogueConstants.SPEAKER_ENUM.B,
                    "turn_hero_uid": HERO_UID,
                    "content": [{"clist": [
                        "牌桌是个好地方。赢的人觉得自己聪明，输的人觉得自己就差一张牌。",
                        "我在这酒馆坐了三年，见过押婚戒的，也见过赢了钱当天就横在巷子里的。",
                        "要玩趁早。牌是死的，手是活的。",
                    ]}],
                    "next": _build_play_or_leave(),
                },
            },
            {
                "otype": OPTION_TYPE_ENUM.LEAVE,
                "oname": "告辞",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["不玩了，回头见。"]}],
            },
        ],
    }
    var _greeting2: Dictionary = {
        "step_type": STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": HERO_UID,
        "content": [{"clist": ["（他把一副牌在桌面抹开，指尖压住牌角）坐。二十一点，敢不敢？"]}],
        "next": _options,
    }
    var _greeting: Dictionary = {
        "step_type": STEP_TYPE_ENUM.DIALOG,
        "turn": DialogueConstants.SPEAKER_ENUM.B,
        "turn_hero_uid": HERO_UID,
        "content": [{"clist": ["（酒馆角落，一个敞着领口的男人独自码着牌。他抬眼扫了你一下，用靴尖把对面的凳子踢了出来）"]}],
        "next": _greeting2,
    }
    return _greeting


static func _build_play_or_leave()-> Dictionary:
    return {
        "step_type": STEP_TYPE_ENUM.OPTION,
        "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
        "option_list": [
            {
                "otype": OPTION_TYPE_ENUM.TALK,
                "oname": "来一局二十一点",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["那就来一局。"]}],
            },
            {
                "otype": OPTION_TYPE_ENUM.LEAVE,
                "oname": "告辞",
                "turn": DialogueConstants.SPEAKER_ENUM.A,
                "content": [{"clist": ["改天吧。"]}],
            },
        ],
    }