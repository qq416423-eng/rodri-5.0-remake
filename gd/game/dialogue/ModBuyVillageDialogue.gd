# 经营支柱 M8: 买一座村庄 — 国王对话里的入口 + 买村流程 + 落账
#
# 为什么是"内嵌模板"而不是新 NPC: 买村要在国王本人的对话里开口。
# 对话系统按 hero 的 dialogue_gd 加载对话文件，国王用的是 LordHero000X，
# 换不了文件；所以这里提供静态模板构造函数，由 LordDialogueBase 在
# 生成国王对话模板时把「买一座村庄」这个选项插进选项列表
# （做法和 M7 的领主赠礼选项 _mod_inject_lord_gift_option 一致）。
#
# 副作用只有一个口子: 对话系统的 custom_func 一律是 Callable(DialogueCustomUtils, ...)，
# 所以真正的买村动作由 DialogueCustomUtils.mod_buy_village_buy() 转发到本文件的 buy_village()。
#
# 纪律: 钱只走 WSData.update_money()；记账走 EconomyUtils.record_spend（现有其他支出分类）；
# 落账走 WSData.player_get_fief（和受封同一个落账函数）；不新建 Timer、不加自动加载。

extends BaseDialogue


# ---------------------------------------------------------------- 入口


# 「买一座村庄」这个选项。条件不满足时返回空字典，调用方原样跳过。
# 条件: 玩家已加入这位国王的国家 + 该国有无主村庄 + 钱够买最近那座里最便宜的一座。
# 这个王国已经买过一座时，入口不藏，改成「买村（已买过：XX 村）」，点了只回一句。
static func get_buy_entry_option(_country_code: String, _king_hero_uid: String) -> Dictionary:
    # 每国一座: 到上限只回一句，不开列表、不扣钱
    if _is_at_buy_limit(_country_code, _king_hero_uid):
        return get_buy_limit_option(_country_code)

    var _candidate_list: Array = get_buy_candidate_list(_country_code, _king_hero_uid)
    if _candidate_list.is_empty():
        return {}
    if not _has_affordable_village(_candidate_list):
        return {}

    var _option_list: Array = []
    for _location_code: String in _candidate_list:
        _option_list.append(_make_village_option(_location_code, _country_code, _king_hero_uid))
    _option_list.append(_make_leave_option())

    return {
        "otype": OPTION_TYPE_ENUM.TALK, 
        "oname": EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE, 
        "turn": SPEAKER_ENUM.A, 
        "content": [
            {
                "clist": [
                    "我想买一座村庄。"
                ]
            }
        ], 
        # 买之前国王把守则念一遍: 犯任何一条就收回，钱不退。
        # 引擎每个 step 的 content 是「备选」不是「顺序」，多段台词要一段一个 step 用 next 串起来
        "next": _chain_lines([
            {"clist": [EconomyFiefConstants.MSG_BUY_VILLAGE_ASK]}, 
            {"clist": [EconomyFiefConstants.MSG_RULE_INTRO]}, 
            {"clist": [EconomyFiefConstants.RULE_TEXT_ONE]}, 
            {"clist": [EconomyFiefConstants.RULE_TEXT_TWO]}, 
            {"clist": [EconomyFiefConstants.RULE_TEXT_THREE]}, 
        ], {
            "step_type": STEP_TYPE_ENUM.OPTION, 
            # 没买之前也得看见「每个王国只能买一座」
            "option_content": EconomyFiefConstants.MSG_BUY_LIST_TITLE, 
            "option_list": _option_list, 
        })
    }


# 这个王国已经买过一座了（记录在就算，村已经被收走也算）
static func _is_at_buy_limit(_country_code: String, _king_hero_uid: String) -> bool:
    if not EconomyFiefConstants.KINGDOM_CODE_LIST.has(_country_code):
        return false
    if StringUtils.is_empty(_king_hero_uid):
        return false
    if SoldierUtils.get_player_belong_country() != _country_code:
        return false
    return EconomyFiefConstants.has_bought_village(_country_code)


# 到上限的入口: 名字写明买过哪座，点下去只回一句，不开列表、不扣钱
static func get_buy_limit_option(_country_code: String) -> Dictionary:
    var _village_code: String = EconomyFiefConstants.get_bought_village_code(_country_code)
    var _village_name: String = LocationUtils.get_location_name_by_location_code(_village_code)

    return {
        "otype": OPTION_TYPE_ENUM.TALK, 
        "oname": EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE_ALREADY.format([_village_name]), 
        "turn": SPEAKER_ENUM.A, 
        "content": [
            {
                "clist": [
                    "我还想再买一座村庄。"
                ]
            }
        ], 
        "next": {
            "step_type": STEP_TYPE_ENUM.DIALOG, 
            "turn": SPEAKER_ENUM.B, 
            "content": [
                {
                    "clist": [
                        EconomyFiefConstants.MSG_BUY_VILLAGE_LIMIT.format([_village_name])
                    ], 
                    "change_result_option_type": OPTION_TYPE_ENUM.LEAVE, 
                }
            ], 
        }
    }


# ---------------------------------------------------------------- 村庄守则（买后）


# 买后的同一个注入位置: 逐条显示三条守则的状态，状态现算不存盘。
# 条件: 这个王国买过村 + 村还在玩家封地列表里 + 玩家还在这个王国。
static func get_village_rules_option(_country_code: String, _king_hero_uid: String) -> Dictionary:
    if not EconomyFiefConstants.has_bought_village(_country_code):
        return {}
    if StringUtils.is_empty(_king_hero_uid):
        return {}
    if SoldierUtils.get_player_belong_country() != _country_code:
        return {}

    var _location_code: String = EconomyFiefConstants.get_bought_village_code(_country_code)
    if not SoldierUtils.get_player_fief_code_list().has(_location_code):
        return {}

    var _text_list: Array = EconomyFiefConstants.get_rule_text_list()
    var _state_list: Array = EconomyFiefConstants.get_rule_state_list(_country_code, _location_code)

    var _content_list: Array = [
        {
            "clist": [
                EconomyFiefConstants.MSG_RULE_INTRO
            ]
        }
    ]
    for _i in range(_text_list.size()):
        _content_list.append({
            "clist": [
                EconomyFiefConstants.MSG_RULE_LINE.format([
                    str(_text_list[_i]), 
                    EconomyFiefConstants.get_rule_state_text(int(_state_list[_i])), 
                ])
            ]
        })
    # 关系数值也写出来: 光靠色带看不准
    _content_list.append({
        "clist": [
            EconomyFiefConstants.MSG_RULE_RELATION.format([
                str(EconomyFiefConstants.get_king_relation_value(_country_code))
            ])
        ], 
        "change_result_option_type": OPTION_TYPE_ENUM.LEAVE, 
    })

    return {
        "otype": OPTION_TYPE_ENUM.TALK, 
        "oname": EconomyFiefConstants.OPTION_NAME_VILLAGE_RULES, 
        "turn": SPEAKER_ENUM.A, 
        "content": [
            {
                "clist": [
                    EconomyFiefConstants.MSG_RULE_PLAYER_ASK
                ]
            }
        ], 
        "next": _chain_lines(_content_list, {})
    }


# 多段台词串成一条链: 一段一个 step（引擎每个 step 的 content 只挑第一条显示），最后一段的 next 接 _tail
static func _chain_lines(_line_list: Array, _tail: Dictionary) -> Dictionary:
    var _next: Dictionary = _tail
    for _i in range(_line_list.size() - 1, -1, -1):
        var _step: Dictionary = {
            "step_type": STEP_TYPE_ENUM.DIALOG, 
            "turn": SPEAKER_ENUM.B, 
            "content": [_line_list[_i]], 
        }
        if not _next.is_empty():
            _step["next"] = _next
        _next = _step
    return _next


# 能卖的村庄: 本国无主村庄里离国王城最近的几座
static func get_buy_candidate_list(_country_code: String, _king_hero_uid: String) -> Array:
    if not EconomyFiefConstants.KINGDOM_CODE_LIST.has(_country_code):
        return []
    if StringUtils.is_empty(_king_hero_uid):
        return []

    # 只卖给已经加入这个国家的人
    if SoldierUtils.get_player_belong_country() != _country_code:
        return []

    var _free_list: Array = EconomyFiefConstants.get_free_village_code_list(_country_code, _king_hero_uid)
    if _free_list.is_empty():
        return []

    return _free_list.slice(0, EconomyFiefConstants.BUY_LIST_MAX)


static func _has_affordable_village(_candidate_list: Array) -> bool:
    var _money: int = WSData.get_player_money()
    for _location_code: String in _candidate_list:
        if _money >= EconomyFiefConstants.get_buy_price(_location_code):
            return true
    return false


# 一座村一个选项: 村名 + 价钱（买不起的标出来，点下去只说钱不够）
static func _make_village_option(
    _location_code: String, _country_code: String, _king_hero_uid: String
) -> Dictionary:
    var _village_name: String = LocationUtils.get_location_name_by_location_code(_location_code)
    var _price: int = EconomyFiefConstants.get_buy_price(_location_code)
    var _affordable: bool = WSData.get_player_money() >= _price

    # 买不起的那座: 不挂买村副作用, 点下去只说钱不够, 不给假成功的台词
    if not _affordable:
        return {
            "otype": OPTION_TYPE_ENUM.TALK, 
            "oname": EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE_ITEM_POOR.format([_village_name]), 
            "turn": SPEAKER_ENUM.A, 
            "content": [
                {
                    "clist": [
                        EconomyFiefConstants.MSG_BUY_VILLAGE_PLAYER_YES
                    ]
                }
            ], 
            "next": {
                "step_type": STEP_TYPE_ENUM.DIALOG, 
                "turn": SPEAKER_ENUM.B, 
                "content": [
                    {
                        "clist": [
                            EconomyFiefConstants.MSG_BUY_VILLAGE_NO_MONEY
                        ], 
                        "change_result_option_type": OPTION_TYPE_ENUM.LEAVE, 
                    }
                ], 
            }
        }

    var _oname: String = EconomyFiefConstants.OPTION_NAME_BUY_VILLAGE_ITEM.format([_village_name, str(_price)])

    return {
        "otype": OPTION_TYPE_ENUM.TALK, 
        "oname": _oname, 
        "turn": SPEAKER_ENUM.A, 
        "custom_func": {
            "func_name": "mod_buy_village_buy", 
            "params": [_location_code, _country_code, _king_hero_uid], 
        }, 
        "content": [
            {
                "clist": [
                    EconomyFiefConstants.MSG_BUY_VILLAGE_PLAYER_YES
                ]
            }
        ], 
        "next": {
            "step_type": STEP_TYPE_ENUM.DIALOG, 
            "turn": SPEAKER_ENUM.B, 
            "content": [
                {
                    "clist": [
                        "#{0}"
                    ], 
                    "str_from_func": [
                        {
                            "func_name": "mod_buy_village_done_text", 
                            "params": [_location_code, _country_code], 
                        }
                    ], 
                    "change_result_option_type": OPTION_TYPE_ENUM.LEAVE, 
                }
            ], 
        }
    }


static func _make_leave_option() -> Dictionary:
    return {
        "otype": OPTION_TYPE_ENUM.LEAVE, 
        "oname": "再看看", 
        "turn": SPEAKER_ENUM.A, 
        "content": [
            {
                "clist": [
                    EconomyFiefConstants.MSG_BUY_VILLAGE_PLAYER_NO
                ]
            }
        ], 
    }


# ---------------------------------------------------------------- 买下


# 真买: 校验候选 → 扣钱 → 记账 → 落账 → 写买村记录 → 国王关系 +
# 返回是否真的买成了。钱不够、村不是本国无主的、玩家没加入这个国家、这个王国已经买过一座，一律不买。
static func buy_village(
    _location_code: String, _country_code: String, _king_hero_uid: String
) -> bool:
    if not EconomyFiefConstants.KINGDOM_CODE_LIST.has(_country_code):
        return false
    if StringUtils.is_empty(_king_hero_uid):
        return false

    # 只卖给已经加入这个国家的人
    if SoldierUtils.get_player_belong_country() != _country_code:
        return false

    # 每个王国只能买一座（受封的村不占名额，这里只认买村记录）
    if EconomyFiefConstants.has_bought_village(_country_code):
        return false

    # 候选条件（本国 / 没有小领主 / 不是玩家的）由 EconomyFiefConstants 一处判定
    if not EconomyFiefConstants.is_free_village_for_country(_location_code, _country_code, _king_hero_uid):
        return false

    var _price: int = EconomyFiefConstants.get_buy_price(_location_code)
    if WSData.get_player_money() < _price:
        return false

    # 钱只走 update_money（它会自己挡住钱不够的情况）
    if not WSData.update_money( - _price, true):
        return false

    # 记账: 现有「其他支出」分类，不新增账本行
    EconomyUtils.record_spend(_price, EconomyConstants.CATEGORY_OTHER_SPEND)

    # 落账: 和受封同一个落账函数（地契留在王国，不改 belong_country）
    WSData.player_get_fief(_location_code)
    # 弹窗文字取的是 get_player_prep_fief_name()（读 GlobalTempData.player_prep_fief_code），
    # 不写这个值弹窗会显示成「未知地点」
    GlobalTempData.set_player_prep_fief_code(_location_code)
    GlobalMessageInterface.add_important_message(
        ImportantMessageData.MESSAGE_TYPE_ENUM.GET_FIEF, 
        [LocationUtils.get_location_name_by_location_code(_location_code)]
    )

    # 买村记录: 校验通过、扣钱之后才写，不留半截记录；退国、丢村都不清
    EconomyFiefConstants.set_bought_village_code(_country_code, _location_code)

    # 该国关系 +（这个国家里和玩家打交道的就是国王）
    SoldierUtils.plus_player_relation_value(_king_hero_uid, EconomyFiefConstants.BUY_KING_RELATION_PLUS)

    # 守则第二条的基线: 买村当天写一次（写 + 过关系之后的值）
    EconomyFiefConstants.set_king_relation_record(
        _country_code, SoldierUtils.get_player_relation_value_int(_king_hero_uid)
    )

    return true
