# 经营支柱 M9: 税务官 — 玩家自己村庄厅里的税率入口
# 约定和 ModAppraiserDialogue.gd 一致: extends BaseDialogue, 由 HeroDefaultData 的
# dialogue_gd 字段登记, DialogueUtils 自动加载, 不写进 MWorldScene。
# 三个税率选项通过 custom_func 调 DialogueCustomUtils.tax_officer_set_tier_*() 真改税率,
# 数字全部由 EconomyTaxUtils 现成函数算, 这里只放数据。

extends BaseDialogue

const HERO_UID: = "mod_tax_officer"


func get_current_dialogue_template() -> Dictionary:
	return _T_GREETING()


func get_hero_uid() -> String:
	return HERO_UID


# 开场（旁白）
static func _T_GREETING() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{"clist": [
			"（税务官在村庄厅角落摆了张矮桌，账册摊开，算筹码成两排。见你进来，他起身行了个礼）",
		]}],
		"next": _T_STATE(),
	}


# 当前税率 + 三档各自的每期税金和幸福度预计变化（数字由 custom_func 算好填进 #{0}）
static func _T_STATE() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{
			"str_from_func": [{"func_name": "tax_officer_get_state_text"}],
			"clist": ["#{0}"],
		}],
		"next": _T_OPTIONS(),
	}


static func _T_OPTIONS() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.OPTION,
		"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
		"option_list": [
			_tier_option(0, "税率 10%", "tax_officer_set_tier_10"),
			_tier_option(1, "税率 20%", "tax_officer_set_tier_20"),
			_tier_option(2, "税率 30%", "tax_officer_set_tier_30"),
			{
				"otype": OPTION_TYPE_ENUM.LEAVE,
				"oname": "告辞",
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": ["先这样，回头再说。"]}],
			},
		],
	}


# 一个税率选项：选完真的改税率，然后回一句说明现在是多少（改完这条对话就结束，不再绕回选项）
static func _tier_option(_tier_index: int, _oname: String, _func_name: String) -> Dictionary:
	return {
		"otype": OPTION_TYPE_ENUM.TALK,
		"oname": _oname,
		"turn": DialogueConstants.SPEAKER_ENUM.A,
		"custom_func": {"func_name": _func_name},
		"content": [{"clist": ["就按 " + str(EconomyTextConstants.BTN_TAX_TIER_LIST[_tier_index]) + " 收。"]}],
		"next": _T_CHANGED(),
	}


static func _T_CHANGED() -> Dictionary:
	return {
		"step_type": STEP_TYPE_ENUM.DIALOG,
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"turn_hero_uid": HERO_UID,
		"content": [{
			"str_from_func": [{"func_name": "tax_officer_get_changed_text"}],
			"clist": ["#{0}"],
		}],
	}
