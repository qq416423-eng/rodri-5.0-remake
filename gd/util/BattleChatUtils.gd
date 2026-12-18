class_name BattleChatUtils

static func init_dialogue_gd(_soldier_node: BSSoldier) -> void :
    if GlobalPlayerConfig.battle_enable_chat_bubble:
        pass

    var _dialogue_gd_path: String = ""

    if _soldier_node.is_hero():
        _dialogue_gd_path = DialogueUtils.get_dialogue_path_by_hero_uid(
            _soldier_node.get_uid()
        )
    else:
        _dialogue_gd_path = DialogueUtils.get_dialogue_path_by_team_small_type(
            _soldier_node.get_team_small_type()
        )

    if StringUtils.is_empty(_dialogue_gd_path):
        _dialogue_gd_path = "res://gd/game/dialogue/BaseDialogue.gd"

    # 战斗对话是 Node，交给对应士兵管理生命周期。
    if is_instance_valid(_soldier_node.dialogue_gd):
        _soldier_node.dialogue_gd.queue_free()
    _soldier_node.dialogue_gd = CommonUtils.load_gd(_dialogue_gd_path)
    if _soldier_node.dialogue_gd == null:
        _soldier_node.dialogue_gd = BaseDialogue.new()
    _soldier_node.add_child(_soldier_node.dialogue_gd)

static func check_allow_chat(_soldier_node: BSSoldier) -> bool:
    if not GlobalPlayerConfig.battle_enable_chat_bubble:
        return false

    if SoldierUtils.is_not_living_by_soldier_node(_soldier_node):
        return false

    return true

static func custom_charge_chat(_soldier_node: BSSoldier) -> void :
    var allow_chat: = check_allow_chat(_soldier_node)
    if not allow_chat:
        return

    if _soldier_node.is_leader():
        _soldier_node.add_chat(_soldier_node.dialogue_gd.get_battle_chat_charge())

static func custom_kill_hero_chat(_soldier_node: BSSoldier, _target_hero_name: String) -> void :
    var allow_chat: = check_allow_chat(_soldier_node)
    if not allow_chat:
        return







    _soldier_node.add_chat(_soldier_node.dialogue_gd.get_battle_chat_kill_hero(_target_hero_name))

static func custom_maybe_injured_chat(
    _soldier_node: BSSoldier, 
    _hp: int, _pre_hp: int, 
    _hp_max: int
) -> void :
    var allow_chat: = check_allow_chat(_soldier_node)
    if not allow_chat:
        return

    var _injured_hp_ratio: = 0.3

    if _hp > 0\
and (_hp * 1.0 / _hp_max < _injured_hp_ratio)\
and _pre_hp * 1.0 / _hp_max >= _injured_hp_ratio:
        _soldier_node.add_chat(_soldier_node.dialogue_gd.get_battle_chat_injured())

static func custom_die_chat(_soldier_node: BSSoldier) -> void :
    var allow_chat: = check_allow_chat(_soldier_node)
    if not allow_chat:
        return

    _soldier_node.add_chat(_soldier_node.dialogue_gd.get_battle_chat_die())

static func custom_vectory_chat(_soldier_node: BSSoldier) -> void :
    var allow_chat: = check_allow_chat(_soldier_node)
    if not allow_chat:
        return

    _soldier_node.add_chat(_soldier_node.dialogue_gd.get_battle_chat_vectory())
