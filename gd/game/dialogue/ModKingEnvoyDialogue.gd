# 经营支柱 M8: 王国使者 — 打掉指定悬赏之后上门请玩家去见国王
#
# 和 ModTaxOfficerDialogue.gd 一样 extends BaseDialogue，由 HeroDefaultData 的 dialogue_gd 登记、
# DialogueUtils 自动加载。队伍是单人 VILLAGER 队（见 EconomyJoinUtils.spawn_envoy），
# MWTeamVillager.get_dialogue_template 对 mod_ 开头的队长 uid 走的就是这里。
#
# 这里不写 custom_func：会面本身就是「使者把话说完」，所以模板一构建就把任务线推到 stage 3
# （EconomyJoinUtils.on_envoy_talked）。不往 DialogueCustomUtils 里加函数——那个文件归包 B。
extends BaseDialogue

const HERO_UID: String = "mod_king_envoy"


func get_current_dialogue_template() -> Dictionary:
	# 玩家碰到使者 = 使者把话说完：stage 2 → 3（只在这一个阶段生效，别的阶段调用不会乱跳）
	EconomyJoinUtils.on_envoy_talked()
	return _T_GREETING()


func get_hero_uid() -> String:
	return HERO_UID


# 开场：使者报信
static func _T_GREETING() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{"clist": [
			EconomyJoinConstants.ENVOY_LINE_GREET,
			EconomyJoinConstants.ENVOY_LINE_INVITE,
		]}],
		"next": _T_OPTIONS(),
	}


static func _T_OPTIONS() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.OPTION,
		"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
		"option_list": [
			{
				"otype": OPTION_TYPE_ENUM.TALK,
				"oname": EconomyJoinConstants.ENVOY_OPTION_GO,
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": [EconomyJoinConstants.ENVOY_OPTION_GO]}],
				"next": _T_GO(),
			},
			{
				"otype": OPTION_TYPE_ENUM.LEAVE,
				"oname": EconomyJoinConstants.ENVOY_OPTION_LATER,
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": [EconomyJoinConstants.ENVOY_OPTION_LATER]}],
				"next": _T_LATER(),
			},
		],
	}


static func _T_GO() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{"clist": [EconomyJoinConstants.ENVOY_LINE_KING]}],
	}


static func _T_LATER() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{"clist": [EconomyJoinConstants.ENVOY_LINE_LATER]}],
	}
