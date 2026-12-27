# 经营支柱 2a: 原版野生雇佣兵对话 — 买断 / 短雇 / 离开
#
# 买断走原版流程（OPTION_TYPE_ENUM.HIRE + execute PLUS_MONEY + use_hire_money），
# 扣钱加兵的逻辑在 DialogueInterface 里，一行没改。
# 短雇是新流程：选项 custom_func 调 DialogueCustomUtils.econ_hire_do_short_hire()，
# 数字全部由 EconomyHireUtils 现成函数算，这里只放结构。
#
# 佣兵队长（到期前 10 天主动说话）也用这个文件的模板，由 MWorldScene 进据点时触发。
class_name MercenaryCommonDialogue extends BaseDialogue

const HERO_UID: = ""


static var FINAL = {
    "step_type": STEP_TYPE_ENUM.DIALOG, 
    "turn": DialogueConstants.SPEAKER_ENUM.B, 
    "content": [
        {
            "condition": CONTENT_CONDITION_ENUM.LEADER_IS_MALE, 
            "condition_side": DialogueConstants.SPEAKER_ENUM.A, 
            "clist": [
                "大人, 我们准备好了, 随时可以出发.", 
            ]
        }, 
        {
            "condition": CONTENT_CONDITION_ENUM.LEADER_IS_FEMALE, 
            "condition_side": DialogueConstants.SPEAKER_ENUM.A, 
            "clist": [
                "夫人, 我们准备好了, 随时可以出发.", 
            ]
        }
    ], 
}


func get_hero_uid() -> String:
    return HERO_UID


func get_current_dialogue_template() -> Dictionary:
    return _build_meet()


func get_final_dialogue_template() -> Dictionary:
    return FINAL


# ------------------------------------------------------------------ 野生雇佣兵：买断 / 短雇 / 离开

# 每次搭话现建一份：定钱和租金是按这路人马的兵种、人数算的，不能写死。
static func _build_meet() -> Dictionary:
    var _deposit: int = DialogueCustomUtils.econ_hire_get_deposit()
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "content": [
            {
                "condition": CONTENT_CONDITION_ENUM.LEADER_IS_MALE, 
                "condition_side": DialogueConstants.SPEAKER_ENUM.A, 
                "str_from_func": [{"func_name": "econ_hire_get_meet_text", "params": ["大人"]}], 
                "clist": ["#{0}"]
            }, 
            {
                "condition": CONTENT_CONDITION_ENUM.LEADER_IS_FEMALE, 
                "condition_side": DialogueConstants.SPEAKER_ENUM.A, 
                "str_from_func": [{"func_name": "econ_hire_get_meet_text", "params": ["夫人"]}], 
                "clist": ["#{0}"]
            }
        ], 
        "next": {
            "step_type": STEP_TYPE_ENUM.OPTION, 
            "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
            "option_list": [
                # 买断：原版流程，扣钱加兵都在 DialogueInterface 里
                {
                    "otype": OPTION_TYPE_ENUM.HIRE, 
                    "oname": EconomyTextConstants.HIRE_OPTION_BUYOUT, 
                    "turn": DialogueConstants.SPEAKER_ENUM.A, 
                    "content": [
                        {
                            "condition": CONTENT_CONDITION_ENUM.MONEY_NOT_ENOUGH, 
                            "use_hire_money": true, 
                            "condition_side": DialogueConstants.SPEAKER_ENUM.A, 
                            "clist": [
                                "我考虑考虑(德里不足)"
                            ]
                        }, 
                        {
                            "condition": CONTENT_CONDITION_ENUM.MONEY_ENOUGH, 
                            "use_hire_money": true, 
                            "condition_side": DialogueConstants.SPEAKER_ENUM.A, 
                            "execute": DialogueConstants.EXECUTE_TYPE_ENUM.PLUS_MONEY, 
                            "execute_side": DialogueConstants.SPEAKER_ENUM.A, 
                            "clist": [
                                "成交, 别让我失望.", 
                                "拿着(德里), 准备准备, 我们马上上路.", 
                                "成交, 这钱不是白给的, 记住你们的职责.", 
                            ], 
                        }, 
                    ]
                }, 
                # 短雇：先给定钱，租金随军饷扣，60 天后走人
                {
                    "otype": OPTION_TYPE_ENUM.TALK, 
                    "oname": StringUtils.replace(
                        EconomyTextConstants.HIRE_OPTION_SHORT, [_deposit]
                    ), 
                    "turn": DialogueConstants.SPEAKER_ENUM.A, 
                    "custom_func": {"func_name": "econ_hire_do_short_hire"}, 
                    "content": [
                        {
                            "str_from_func": [{"func_name": "econ_hire_get_short_hire_result_text"}], 
                            "clist": ["#{0}"]
                        }
                    ], 
                }, 
                {
                    "otype": OPTION_TYPE_ENUM.LEAVE, 
                    "turn": DialogueConstants.SPEAKER_ENUM.A, 
                    "oname": EconomyTextConstants.HIRE_OPTION_LEAVE, 
                    "content": [
                        {
                            "clist": [
                                "下次再说."
                            ]
                        }
                    ], 
                }
            ]
        }
    }


# ------------------------------------------------------------------ 佣兵队长：到期前 10 天主动说话

# 放人 / 续 20 天 / 按现等级重算买断价。三个选项都通过 custom_func 真改合同。
static func get_captain_dialogue_template(_contract_id: String) -> Dictionary:
    var _contract: Dictionary = EconomyHireUtils.get_contract_by_id(_contract_id)
    var _buyout_price: int = EconomyHireUtils.get_buyout_price_now(_contract_id)
    if EconomyStage4MercenaryUtils.is_v2_contract(_contract):
        _buyout_price = int(EconomyStage4MercenaryUtils.preview_v2_convert_to_regular(_contract_id).get("total_due_now", _buyout_price))
    return {
        "step_type": STEP_TYPE_ENUM.DIALOG, 
        "turn": DialogueConstants.SPEAKER_ENUM.B, 
        "turn_hero_uid": EconomyHireConstants.CAPTAIN_UID, 
        "content": [
            {
                "str_from_func": [{
                    "func_name": "econ_hire_get_captain_text", 
                    "params": [_contract_id]
                }], 
                "clist": ["#{0}"]
            }
        ], 
        "next": {
            "step_type": STEP_TYPE_ENUM.OPTION, 
            "option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS, 
            "option_list": [
                {
                    "otype": OPTION_TYPE_ENUM.TALK, 
                    "oname": EconomyTextConstants.HIRE_CAPTAIN_OPTION_DISMISS, 
                    "turn": DialogueConstants.SPEAKER_ENUM.A, 
                    "custom_func": {
                        "func_name": "econ_hire_captain_dismiss", 
                        "params": [_contract_id]
                    }, 
                    "content": [{
                        "clist": [EconomyTextConstants.HIRE_CAPTAIN_DISMISSED]
                    }], 
                }, 
                {
                    "otype": OPTION_TYPE_ENUM.TALK, 
                    "oname": EconomyTextConstants.HIRE_CAPTAIN_OPTION_RENEW, 
                    "turn": DialogueConstants.SPEAKER_ENUM.A, 
                    "custom_func": {
                        "func_name": "econ_hire_captain_renew", 
                        "params": [_contract_id]
                    }, 
                    "content": [{
                        "str_from_func": [{
                            "func_name": "econ_hire_get_captain_renew_text", 
                            "params": [_contract_id]
                        }], 
                        "clist": ["#{0}"]
                    }], 
                }, 
                {
                    "otype": OPTION_TYPE_ENUM.TALK, 
                    "oname": StringUtils.replace(
                        EconomyTextConstants.HIRE_CAPTAIN_OPTION_BUYOUT, [_buyout_price]
                    ), 
                    "turn": DialogueConstants.SPEAKER_ENUM.A, 
                    "custom_func": {
                        "func_name": "econ_hire_captain_buyout", 
                        "params": [_contract_id]
                    }, 
                    "content": [{
                        "str_from_func": [{
                            "func_name": "econ_hire_get_captain_buyout_text", 
                            "params": [_contract_id]
                        }], 
                        "clist": ["#{0}"]
                    }], 
                }
            ]
        }
    }
