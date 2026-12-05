# MOD: 赌物人 — 猜装备价格赌局的专属对话
# 约定与 ModSlaveDuelHostDialogue.gd 一致: extends BaseDialogue, 由
# HeroDefaultData 的 dialogue_gd 字段登记, DialogueUtils 自动加载, 不写进 MWorldScene。
# 选项"猜装备价格"通过 custom_func 调 DialogueCustomUtils.appraiser_request_open() 留一个
# 待开标记, 关对话后由 MWorldScene 消费并打开赌局界面。

extends BaseDialogue

const HERO_UID: = "mod_appraiser"


func get_current_dialogue_template() -> Dictionary:
	return _T_GREETING()


func get_hero_uid() -> String:
	return HERO_UID


# 问候(旁白)
static func _T_GREETING() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{"clist": [
			"（一个货郎模样的人蹲在酒馆角落, 面前摆着几件蒙尘的兵器。他抬眼打量你一眼, 嘴角挑起一抹笑）",
		]}],
		"next": _T_GREETING_2(),
	}


# 问候(第二句) → 主选项
static func _T_GREETING_2() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{"clist": [
			"哟, 看货的? 我这儿只出本乡本土的物件, 别处来的不收。要不要猜猜价?",
		]}],
		"next": _T_MAIN_OPTIONS(),
	}


# 主选项
static func _T_MAIN_OPTIONS() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.OPTION,
		"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
		"option_list": [
			_appraiser_open_option(),
			{
				"otype": OPTION_TYPE_ENUM.TALK,
				"oname": "聊聊",
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": ["你专做这行当的?"]}],
				"next": _T_CHAT_1(),
			},
			{
				"otype": OPTION_TYPE_ENUM.LEAVE,
				"oname": "告辞",
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": ["不打扰你了, 回见。"]}],
			},
		],
	}


# "猜装备价格"选项 — 无 next, 选完对话结束, 由 MWorldScene 接管打开界面
static func _appraiser_open_option() -> Dictionary:
	return {
		"otype": OPTION_TYPE_ENUM.TALK,
		"oname": "猜装备价格",
		"turn": DialogueConstants.SPEAKER_ENUM.A,
		"custom_func": {"func_name": "appraiser_request_open"},
		"content": [{"clist": ["成, 摆货吧。"]}],
	}


# 闲聊: 规矩说明(翻页)
static func _T_CHAT_1() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{"clist": [
			"算是吧。这城里哪件家伙什值几个钱, 我心里有本账。",
		]}],
		"next": _T_CHAT_2(),
	}


static func _T_CHAT_2() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{"clist": [
			"规矩简单: 你看货, 自己开个价, 猜它值多少德里。我揭行情的底。",
			"猜得跟我这本账差得不多, 就算你中; 差远了, 押的就归我。要押钱押货, 随你。",
			"想多赢, 把倍率开高——倍率越高我容你偏的余地越小, 赔得也越狠。愿赌服输。",
		]}],
		"next": _T_CHAT_OPTIONS(),
	}


static func _T_CHAT_OPTIONS() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.OPTION,
		"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
		"option_list": [
			_appraiser_open_option(),
			{
				"otype": OPTION_TYPE_ENUM.LEAVE,
				"oname": "告辞",
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": ["今天就到这, 回见。"]}],
			},
		],
	}