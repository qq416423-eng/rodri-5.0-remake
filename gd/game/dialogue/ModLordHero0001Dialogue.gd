# 正在坠机的修改

extends LordRighteousDialogue

const HERO_UID: = "mod_lord_hero_0001"

func _get_granted_fief_clist() -> Array:
	return [
		"以艾德拉斯之名, 将 [#{0}] 托付于你。百姓的安危, 便是你今后的职责。",
		"愿你能善待 [#{0}] 的子民。守土有责, 望你不负所托。",
	]


func _get_attendant_meet_content() -> Array:
	return [
		{
			"clist": [
				"昙大人说, 此刻不便见客。待你名望渐起, 再来不迟。(声望不足, 暂无法面见)",
				"昙大人正在城中忙于事务。有缘人自会再相逢, 不必急。(声望不足, 暂无法面见)",
				"抱歉, 昙大人今日不接待访客。斯卡城的大门不会关闭, 茶不会凉。(声望不足, 暂无法面见)",
			]
		}
	]


func king_reject_join_rel_bad_dialogue() -> Array:
	return [
		"我并非不信任你, 只是...过往的阴影还需时间消散。给我一些时日, 好吗?",
		"你的心意我明白。但信任不是一朝一夕的事, 你我都需要更多耐心。",
	]


func _king_reject_join_low_reputation_dialogue() -> Array:
	return [
		"你的名声还不够响亮。去走走看看, 让更多人认识你吧。 " + LOW_REPUTATION_TIP,
		"我还不太了解你。等你在大陆上闯出些名堂, 我再考虑。 " + LOW_REPUTATION_TIP,
	]


func _king_agree_join_low_reputation_dialogue() -> Array:
	return [
		"你已证明了自己。斯卡城欢迎你, #{a_leader_name}。从此同行。",
		"我就知道你不会让我失望。来吧, 从今日起, 我们同行。",
	]


# ==================== 战后致谢: 好感度×感恩 矩阵 ====================
func _get_relation_low_gratitude_low_clist() -> Array:
	return [
		"这次...算是互相帮了个忙吧。",
		"你的援手我收下了。至于其他...以后再说。",
	]

func _get_relation_mid_gratitude_low_clist() -> Array:
	return [
		"来得还算及时。虽然我也不是非你不可。",
		"你来得正好。有你在, 倒省了些力气。",
	]

func _get_relation_high_gratitude_low_clist() -> Array:
	return [
		"又是你。每次关键时刻, 你总能出现。这算什么? 习惯吗?",
	]

func _get_relation_low_gratitude_mid_clist() -> Array:
	return [
		"嗯, 你在战场上的表现我看在眼里。比预想的要好。",
	]

func _get_relation_mid_gratitude_mid_clist() -> Array:
	return [
		"战斗结束了。有你并肩, 比独自应对要安心得多。",
	]

func _get_relation_high_gratitude_mid_clist() -> Array:
	return [
		"有你在我身旁, 我就不用那么紧张了。谢谢你, 一直都在。",
	]

func _get_relation_low_gratitude_high_clist() -> Array:
	return [
		"过去的种种...不提也罢。今日你救了我一命, 这份情, 昙记在心里了。",
	]

func _get_relation_mid_gratitude_high_clist() -> Array:
	return [
		"多亏了你。要不是你及时赶到, 后果不堪设想。...我欠你的, 越来越多了。",
	]

func _get_relation_high_gratitude_high_clist() -> Array:
	return [
		"你总是这样, 明明自己也有危险, 却还是先顾着我。...你这个人啊, 真是让人没脾气。",
	]


func _get_battle_thank_first_meet_clist() -> Array:
	return [
		"我是昙, 斯卡城的领主。感谢你的援手 — 恩情不分大小。",
	]


func _get_player_choose_attack_attendant_confirm_clist() -> Array:
	return [
		"你确定? 昙大人不喜欢纷争, 但她也不会坐视不动。",
	]


func _get_player_choose_attack_attendant_confirm_player_confirm_clist() -> Array:
	return [
		"...既然你执意如此, 那我只好奉陪了。",
	]


func _get_player_choose_attack_attendant_confirm_player_cancel_clist() -> Array:
	return [
		"这就对了。斯卡城不打无谓的仗, 你走吧。",
	]


# ==================== 进攻确认对话 ====================
func get_player_attack_lord_need_confirm_word_when_player_is_ronin() -> Array:
	return [
		["你要动手? ...我不太想和你打。但你若执意, 我也不会退缩。"],
		["收起剑吧。斯卡城与世无争, 我也不想多生事端。你确定?"],
		["真的要走到这一步? 本可以不必如此。"],
	]


func get_player_attack_lord_need_confirm_word_when_player_is_lord() -> Array:
	return [
		["斯卡城虽不受王国管辖, 但你若要动我, 我也不会坐以待毙。你确定?"],
		["你我本无深仇大恨。你确定要撕毁这层和平?"],
		["我不希望我们走到这一步。收回剑, 还来得及。"],
	]


func _get_player_attack_lord_reply_word_country_neutral_player_ronin() -> Array:
	return [
		["既然你执意如此...那我也只能应战了!"],
		["你自找的。来吧!"],
		["遗憾。本可以不必如此。拔剑吧!"],
	]


func _get_player_attack_lord_reply_word_country_neutral_player_lord() -> Array:
	return [
		["斯卡城虽远, 也不是任人欺凌的! 全军出击!"],
		["你选了最坏的路。那就别怪我不讲情面!"],
		["既然和平无法约束你, 那就用剑来说话吧!"],
	]


func _get_player_attack_lord_reply_word_country_hostile() -> Array:
	return [
		["斯卡城不介入王国纷争, 但你若要打, 我奉陪!"],
		["各为其主? 也好。来吧!"],
		["拔剑吧, 让我们堂堂正正地分出胜负!"],
	]


func get_player_cancel_attack_lord_word_when_player_is_ronin() -> Array:
	return [
		["...这就对了。暴力从来不是好办法。走吧。"],
		["冷静下来就好。这一刀若真落下, 就回不了头了。"],
		["我收回刚才的话。告辞。"],
	]


func get_player_cancel_attack_lord_word_when_player_is_lord() -> Array:
	return [
		["这就对了。和平比战争珍贵得多。"],
		["哼，我也太冲动了啦...才不是在反省给你看！"],
		["为了子民, 不能轻易开战。"],
	]


# ==================== 地图遭遇对话 ====================
# 昙主动遭遇玩家 — 玩家是浪人
func lord_meet_player_content_lord_proactive_player_is_ronin(_is_first_meet: bool) -> Array:
	var _player_name: = SoldierUtils.get_player_nickname()
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	if _is_first_meet:
		return [
			["海风送来了一个生面孔。你是... [" + _player_name + "]? 我叫昙。斯卡城偏远清静，能走到这里的人，不是迷了路，就是有心事。"],
			["旅人，站一站嘛。我是昙，守着这座海边小城。城外的潮汐天天这样，能在这儿歇脚的人倒不多。"],
			["[" + _player_name + "]... 我听过你的名字。斯卡城虽与世无争，海浪却偶尔会把外面的消息送上岸来。"],
		]
	else:
		if _rel >= 98:   # S9 半承认天花板
			return [
				["[" + _player_name + "]...你来了就好。别的话我不说了，说了你又要笑我。...灯油我添足了，够你回来这一路亮着。"],
				["又来了。我数过，这是你第...算了，不数了。反正你总会来。坐下，茶给你留着呢。一直留着。"],
				["[" + _player_name + "]，斯卡城...有你在，才算完整。这话我只说一遍，你不许记。哼。"],
			]
		elif _rel >= 92: # S8 依恋
			return [
				["[" + _player_name + "]...你怎么才来。我...我在数潮汐，没在等你。第几回了？我忘了。...你站近些，海风凉。"],
				["又见面了。百姓说你今天会来，我没信。结果你真来了。...哼，算你还有点良心。坐下，离我近点，风大。"],
				["[" + _player_name + "]，今晚别走了吧？...我是说，天黑路险，出事不好。不是别的意思！你、你别那样笑！"],
			]
		elif _rel >= 85: # S7 亲密
			return [
				["[" + _player_name + "]...你来了。灯塔今夜多添了半盏灯油, 不是等你, 是习惯多添了些。...算了, 你来了就好。"],
				["又来了, [" + _player_name + "]? 城墙上的位置我扫过了, 你来便站那边。不是我特意扫的, 是随便转转。别那样看我。"],
				["[" + _player_name + "], 茶煮好了。多煮了一壶, 一个人喝不完。...这话说了一百遍了, 你每次都假装信。算了, 进来吧。"],
			]
		elif _rel >= 75: # S6 依赖
			return [
				["[" + _player_name + "]...你总算来了。城墙上的位子我天天扫，不是等你，是习惯。...习惯改不掉了，你别得意。"],
				["又见面了。今天没什么事，就是...就是想让你陪我坐会儿。不行吗？领主不能使唤人吗？哼。"],
				["[" + _player_name + "]，你不在的这几天，我总觉得少了点什么。大概是人手不够吧。...大概。"],
			]
		elif _rel >= 60: # S5 暧昧
			return [
				["[" + _player_name + "]! 你来了。我还以为你把斯卡城忘了呢。...哼，忘了也没关系，反正我也不是特别在意。嗯，进来吧，茶刚泡好。"],
				["又见面了, [" + _player_name + "]. 每次你一来，斯卡城的百姓都比我还激动。真是的，到底谁才是领主啊?"],
				["[" + _player_name + "], 我刚才还跟百姓们说起你在外面的事迹。你还真...挺厉害的。我又不是在夸你, 实话实说而已!"],
			]
		elif _rel >= 45: # S4 傲娇初现
			return [
				["[" + _player_name + "]，我正找你呢。哼，才不是特意找的，是巡视顺路。...你那是什么眼神？喝茶！"],
				["又见面了。百姓说你今天会来，我嗤之以鼻。...结果你还真来了。哼，茶多泡了。不是为你！"],
				["[" + _player_name + "]，你来得正好。我...算了，没什么。哼，茶凉了，我再去烧。你别跟来！"],
			]
		elif _rel >= 30: # S3 熟悉
			return [
				["[" + _player_name + "]! 你来了。海路难行，我还担心你会忘了这条路呢。斯卡城不会搬走，但茶会凉。"],
				["又见面了, [" + _player_name + "]. 每次你来，连海鸥都比平时叫得欢。"],
				["[" + _player_name + "], 我刚才还在想你什么时候会再路过。你看，你就来了。海风大概把我的念头吹给了你。"],
			]
		elif _rel >= 15: # S2 渐熟
			return [
				["[" + _player_name + "]，今天没什么事吧？我早上修了半截城墙，手酸得不行，你陪我坐会儿。"],
				["又见面了。说起来，昨晚灯塔的灯绳断了，我爬上去接的，腿到现在还软。"],
				["[" + _player_name + "]，你别笑话我，我这阵子老梦见海上的事，睡不踏实。"],
			]
		elif _rel >= 5:  # S1 主动关心
			return [
				["[" + _player_name + "]，你来了。上次你提的那坛酒，我替你留着呢。"],
				["又见面了，[" + _player_name + "]。你常走东边那条路，今天怎么换了？"],
				["[" + _player_name + "]，你鞋上的泥还是海边那种。又从码头那边绕过来的吧？"],
				# 旧S0台词并入
				["来了？路上辛苦吧。茶在灶上，坐吧。"],
				["又见面了，你倒是常来。歇歇脚吧。"],
				["[" + _player_name + "]，我正巧巡视到这边。海风大，别站在风口。"],
			]
		elif _rel >= 0:  # S0 礼貌待客
			return [
				["来了？远道而来辛苦了。斯卡城偏了些，但歇脚还是行的。茶在灶上，自己倒。"],
				["哦，是你。坐吧。海风凉，喝口热的暖暖。"],
				["[" + _player_name + "]，又来了。斯卡城虽小，来了就是客。"],
			]
		else:            # 负数好感: 冷淡
			return [
				["……又是你。没什么事就别老往这跑。"],
				["[" + _player_name + "]……有事？没事就走吧。"],
				["……你倒是不认生。我可没说跟你熟了。"],
				["又是你, [" + _player_name + "]. 上次的事我记着。你若无意生事，走吧。"],
				["[" + _player_name + "], 我们又碰面了。别又来惹事，我可懒得动手。"],
			]


# 昙主动遭遇玩家 — 玩家是领主
func lord_meet_player_content_lord_proactive_player_is_lord(_is_first_meet: bool) -> Array:
	var _player_name: = SoldierUtils.get_player_nickname()
	var _country_name: String = SoldierUtils.get_player_belong_country_name()
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	if _is_first_meet:
		return [
			["[" + _player_name + "], 你是 [" + _country_name + "] 的领主? 斯卡城偏在海角，领主之间不必剑拔弩张。我叫昙。"],
			["[" + _player_name + "]... 久仰。我是昙。斯卡城不受王国纷争束缚，你我之间，大可不必像旁人那样拘泥。"],
			["你就是 [" + _player_name + "]? 我是昙，守着海边一座小城。你若愿以诚相待，我亦如此。"],
		]
	else:
		if _rel >= 98:   # S9 半承认天花板
			return [
				["[" + _player_name + "]...你来了就好。别的话我不说了，说了你又笑我。...灯我让人留着了，够你这一路亮着。"],
				["又来了。我数过，这是你第...算了，不数了。反正你总会来。坐下，茶给你温着。一直温着。"],
				["[" + _player_name + "]，斯卡城...有你在，才算安稳。这话我只说一遍，你不许记。哼。"],
			]
		elif _rel >= 92: # S8 依恋
			return [
				["[" + _player_name + "]...你怎么才来。我...我在忙手头的活，没在等你。忙到第几样了？我忘了。...你坐近些，省得我抬头。"],
				["又见面了。商队说你今天会到，我没信。结果你真来了。...哼，算你还有良心。坐下，离我近些，我懒得大声说话。"],
				["[" + _player_name + "]，今晚别走了吧？...我是说，海路夜行危险。不是别的意思！你、你别笑！"],
			]
		elif _rel >= 85: # S7 亲密
			return [
				["[" + _player_name + "], 你来了。茶煮好了, 不是特意煮的, 是水烧多了。坐吧, 领主的架子今天不端了, 累。"],
				["你倒是不嫌远, 总往这边跑。商队来一趟都要三天, 你倒是比潮水还准时。...不是夸你, 是陈述事实。"],
				["[" + _player_name + "], 城墙上的花又开了几株。你上次说好看, 我就多种了几棵。不是为你种的, 是城墙上空着难看。"],
			]
		elif _rel >= 75: # S6 依赖
			return [
				["[" + _player_name + "]...你总算来了。会客厅的茶我让人温着，不是为你，是惯例改不掉。...你别笑。"],
				["又见面了。今天没什么事，就是想让你陪我坐坐。领主使唤领主，不行吗？哼。"],
				["[" + _player_name + "]，你不在的几日，我手头的活儿都提不起劲。大概是没睡好吧。...大概。"],
			]
		elif _rel >= 60: # S5 暧昧
			return [
				["[" + _player_name + "], 又见面了。算你有良心，还知道来看看我。...咳咳，我是说，斯卡城永远欢迎你。进来吧，今天的茶不错。"],
				["又是你, [" + _player_name + "]. 你每次来，我都觉得斯卡城的海风好像都变温柔了。...你笑什么! 我说海风，没说你! 真是的，领主的面子都让你笑没了。"],
				["[" + _player_name + "], 你管你那片地的手段，我从商队那里听说了。说真的，我很佩服你。不是客套话，是真心的。...好了好了，这种话说一次就够了，别让我重复!"],
			]
		elif _rel >= 45: # S4 傲娇初现
			return [
				["[" + _player_name + "]，你来了。哼，我才没有让人把会客厅收拾出来，是惯例。...你坐下就是了，问那么多做什么？"],
				["又见面了。商队说你今天会到，我嗤之以鼻。...结果你还真来了。哼，茶是现成的。不是为你备的！"],
				["[" + _player_name + "]，你来得正好。我...算了，没什么。哼，我去添茶，你别跟来！"],
			]
		elif _rel >= 30: # S3 熟悉
			return [
				["[" + _player_name + "], 又见面了。到了斯卡城附近，就不必端着领主的架子了。海风不认头衔。"],
				["又是你, [" + _player_name + "]. 你来的次数多了，连海风都柔和了几分。"],
				["[" + _player_name + "], 领主之间也能有真交情。至少...我是这么认为的。"],
			]
		elif _rel >= 15: # S2 渐熟
			return [
				["[" + _player_name + "]，今天闲吗？我昨夜理账理到三更，头还疼着。你陪我坐会儿，不用说政务。"],
				["又见面了。说起来，我这城墙修了三回还是漏风，百姓笑话我手艺不行。哼，他们懂什么。"],
				["[" + _player_name + "]，你别见笑，我这阵子老想起从前漂流的事，跟你聊聊倒能踏实些。"],
			]
		elif _rel >= 5:  # S1 主动关心
			return [
				["[" + _player_name + "]，你来了。上次你说商队那条路不好走，今天换海路了？"],
				["又见面了。你管你那片地辛苦，到了斯卡城就别端着了。我记得你喝浓茶，给你备了。"],
				["[" + _player_name + "]，你今早从东边来的吧？码头那边的船家跟我提了一嘴。"],
				# 旧S0台词并入
				["[" + _player_name + "]，来了？领主远道而来辛苦，茶备着，坐吧。"],
				["又见面了，[" + _player_name + "]。领主之间也不必拘束，进来歇会儿。"],
				["[" + _player_name + "]，我正巧巡视到城门。城墙上的风今日柔些，上来坐坐？"],
			]
		elif _rel >= 0:  # S0 礼貌待客
			return [
				["[" + _player_name + "]，你来了。领主远道而来辛苦，茶备着。坐吧。"],
				["又见面了。到了斯卡城就不必端着了，歇歇吧。"],
				["[" + _player_name + "]，进来坐。海风今天不大，正好歇脚。"],
			]
		else:            # 负数好感: 冷淡
			return [
				["[" + _player_name + "]……又是你。没什么事就别老跑一趟。"],
				["……你倒是不见外。我可没说跟你熟了。有事说事。"],
				["[" + _player_name + "], 我们又见面了。各为其主是吧。但在我地盘上，别找麻烦。"],
				["[" + _player_name + "], 嘁，怎么又是你。不想打架就老实待着呗。"],
			]


# 玩家主动遭遇昙 — 敌对关系, 玩家是浪人
func lord_meet_player_content_player_proactive_hostile_player_is_ronin(_is_first_meet: bool) -> Array:
	var _player_name: = SoldierUtils.get_player_nickname()
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	if _is_first_meet:
		return [
			["[" + _player_name + "]? 我知道你. 斯卡城虽不管大陆的恩怨, 但你若在此生事, 我也不会坐视."],
			["你就是 [" + _player_name + "]. 你的事迹我有所耳闻. 不过斯卡城与世无争, 你若只是路过, 我不拦你."],
			["[" + _player_name + "], 你出现在这里, 我本该警惕. 但...我不喜欢无谓的争斗. 离开吧."],
		]
	else:
		if _rel >= 98:   # S9 半承认天花板
			return [
				["[" + _player_name + "]...你来了就好。别的话我不说，说了你又要笑我。...灯塔我留着灯了，够你这一路亮着。"],
				["又来了。我数过，这是你第...算了，不数了。反正你总会来。坐下，茶给你留着。一直留着。"],
				["[" + _player_name + "]，斯卡城...有你在，连剑都...哼，不说了。这话我不重复。"],
			]
		elif _rel >= 92: # S8 依恋
			return [
				["[" + _player_name + "]...你怎么又来了。我...我在擦剑，没在等你。擦几回了？忘了。...你站近些，别站在风口，我看着累。"],
				["又来了。别人说你今天会来，我没信。结果你真来了。...哼，算你命大。坐下，离我近些，省得我喊。"],
				["[" + _player_name + "]，今晚别走了吧？...我是说，夜路危险，死了没人收尸。不是别的意思！"],
			]
		elif _rel >= 85: # S7 亲密
			return [
				["[" + _player_name + "]...又是你。明明该拔剑的, 手却不听使唤。灯塔今晚照着你来的路, 我看得很清楚。别误会, 我只是在观察敌情。"],
				["又来了。剑握不紧, 大概是海风太潮了。...如果有一天不用打了, 茶我给你留着。不是特意留的, 是多煮了一壶。"],
			]
		elif _rel >= 75: # S6 依赖
			return [
				["[" + _player_name + "]...你又来了。茶摊我让人备着，不是为你，是顺手。...你别那样看我。"],
				["又见面了。明明是敌人，可你不来的日子，我倒...倒有点不习惯。哼，大概是少了点麻烦吧。"],
				["[" + _player_name + "]，你这几天没来，我老往码头看。不是等你，是看潮。...大概是看潮。"],
			]
		elif _rel >= 60: # S5 暧昧
			return [
				["又来了, [" + _player_name + "]. 明明立场不同, 但每次见到你, 我心里竟觉得...踏实。真是奇怪。 ...你别得意, 我只是说你不算太讨厌而已!"],
				["[" + _player_name + "], 海风又把你吹来了? 说实话, 你来的时候我其实松了口气。虽然不想承认。 ...我是说, 我松了口气是因为确认你还活着, 不是别的!"],
			]
		elif _rel >= 45: # S4 傲娇初现
			return [
				["[" + _player_name + "]，你又来了。哼，我才没有把茶摊多备一份，是百姓自己摆的。...你坐下就是了。"],
				["又见面了。别人说你今天会来，我嗤之以鼻。...结果你还真来了。哼，茶是现成的。不是为你！"],
				["[" + _player_name + "]，你来得正好。我...算了，没什么。哼，我去添茶，你别跟来！"],
			]
		elif _rel >= 30: # S3 熟悉
			return [
				["又来了, [" + _player_name + "]? 虽然你我立场不同, 但...你也不算坏人。别逼我改变想法。"],
				["[" + _player_name + "], 又出现在斯卡城附近了? 说实话, 我对你没那么反感了。但别逼我动手。"],
			]
		elif _rel >= 15: # S2 渐熟
			return [
				["[" + _player_name + "]，今天没别的事吧？我早上修灯塔累得慌，你陪我坐会儿，别动手就行。"],
				["又来了。说起来，昨夜海上有风暴，我守了一宿，现在还睁不开眼。...你别站着我看着累。"],
				["[" + _player_name + "]，你别笑话，我这阵子睡不好，老梦见打仗的事。跟你扯几句倒能松快些。"],
			]
		elif _rel >= 5:  # S1 主动关心
			return [
				["[" + _player_name + "]，你又来了。上次你说从西边小道绕的，今天怎么走的大路？"],
				["又见面了。你鞋上的盐渍还是码头那种，又从海边绕过来的吧？...茶摊有热的。"],
				["[" + _player_name + "]，你来得倒勤。我都不太习惯赶你了。坐吧。"],
				# 旧S0台词并入
				["又来了？...行吧，茶摊在那边，别在城墙下晃。"],
				["[" + _player_name + "]，又是你。你不惹事，我也不赶人。坐吧。"],
				["又见面了。斯卡城不记仇，你若只是路过，歇歇脚也无妨。"],
			]
		elif _rel >= 0:  # S0 礼貌待客
			return [
				["你不惹事我不拦你。坐吧，茶在灶上。"],
				["又来了。不找麻烦的话，歇歇脚也行。"],
				["[" + _player_name + "]，嗯。不惹事就没事，茶有。"],
			]
		else:            # 负数好感: 冷淡
			return [
				["[" + _player_name + "]……又来了。你不惹事我也不赶你，但别待太久。"],
				["……没什么好说的。你若只是路过，走便是了。"],
				["[" + _player_name + "], 又是你. 斯卡城虽与世无争, 但你一而再地来犯, 我不会坐视."],
				["[" + _player_name + "], 你的行径我看在眼里. 离开, 否则别怪我不留情面."],
			]


# 玩家主动遭遇昙 — 敌对关系, 玩家是领主
func lord_meet_player_content_player_proactive_hostile_player_is_lord(_is_first_meet: bool) -> Array:
	var _player_name: = SoldierUtils.get_player_nickname()
	var _country_name: String = SoldierUtils.get_player_belong_country_name()
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	if _is_first_meet:
		return [
			["[" + _player_name + "], 你是 [" + _country_name + "] 的人? 斯卡城不受王国管辖, 你我本无仇怨. 但你若要动我, 我也不惧."],
			["[" + _player_name + "], 你的名声传到了这里. 不过斯卡城不掺和大陆纷争, 你若只是路过, 我欢迎."],
			["[" + _player_name + "]? 我听说过你在 [" + _country_name + "] 的战绩. 但这里是斯卡城, 不归任何王国管. 你若友善, 我亦友善."],
		]
	else:
		if _rel >= 98:   # S9 半承认天花板
			return [
				["[" + _player_name + "]...你来了就好。别的话我不说，说了你又笑我。...灯我让人留着了，够你这一路亮着。"],
				["又来了。我数过，这是你第...算了，不数了。反正你总会来。坐下，茶给你温着。一直温着。"],
				["[" + _player_name + "]，斯卡城...有你在，连剑都...哼，不说了。这话我不重复。"],
			]
		elif _rel >= 92: # S8 依恋
			return [
				["[" + _player_name + "]...你怎么又来了。我...我在擦剑，没在等你。擦几回了？忘了。...你坐近些，省得我抬头。"],
				["又来了。商队说你今天会到，我没信。结果你真来了。...哼，算你还有良心。坐下，离我近些，我懒得大声说话。"],
				["[" + _player_name + "]，今晚别走了吧？...我是说，海路夜行危险。不是别的意思！你、你别笑！"],
			]
		elif _rel >= 85: # S7 亲密
			return [
				["[" + _player_name + "]...你的剑法倒是利落。作为敌人说这话有些奇怪, 但还真不差。今天轻点打, 我不想伤到你。不是关心你, 是城中缺药。"],
				["立场这东西, 有时候很碍事。打完别急着走, 茶我煮好了。不是给你的, 是战后需要补充水分。你恰好也在。"],
			]
		elif _rel >= 75: # S6 依赖
			return [
				["[" + _player_name + "]...你又来了。会客厅的茶我让人温着，不是为你，是顺手。...你别笑。"],
				["又见面了。明明是敌人，可你不来的日子，我忙手头的活都...哼，大概是清静过头了。"],
				["[" + _player_name + "]，你这几天没来，我老往城门看。不是等你，是看风。...大概是看风。"],
			]
		elif _rel >= 60: # S5 暧昧
			return [
				["又来了, [" + _player_name + "]. 立场归立场, 但每次你来, 我心里反倒觉得...安心。大概是因为, 你是少数让我觉得真实的人。 ...哼, 别得意, 我只是陈述事实!"],
				["[" + _player_name + "], 你的纠缠倒是没那么讨厌了。甚至...有点期待。但别逼我动手。 ...我是说, 我期待的是堂堂正正和你一战, 不是别的什么! 你不要误会!"],
			]
		elif _rel >= 45: # S4 傲娇初现
			return [
				["[" + _player_name + "]，你又来了。哼，我才没有让人备茶，是惯例。...你坐下就是了，问那么多做什么？"],
				["又见面了。商队说你今天会到，我嗤之以鼻。...结果你还真来了。哼，茶是现成的。不是为你！"],
				["[" + _player_name + "]，你来得正好。我...算了，没什么。哼，我去添茶，你别跟来！"],
			]
		elif _rel >= 30: # S3 熟悉
			return [
				["又来了, [" + _player_name + "]. 立场归立场, 但我对你...没那么抗拒了。别让我失望。"],
				["[" + _player_name + "], 你的纠缠倒是没那么讨厌了。但别逼我动手。"],
			]
		elif _rel >= 15: # S2 渐熟
			return [
				["[" + _player_name + "]，今天没别的事吧？我昨夜忙城墙的事忙到三更，头疼。你陪我坐会儿，别动手就行。"],
				["又来了。说起来，我那城墙修了三回还漏风，百姓笑话我。哼，他们懂什么。...你别站着，我看着累。"],
				["[" + _player_name + "]，你别见笑，我这阵子老想起从前战场的事，跟你扯几句倒能松快些。"],
			]
		elif _rel >= 5:  # S1 主动关心
			return [
				["[" + _player_name + "]，你又来了。上次你说商队那条路有山匪，今天怎么还走？"],
				["又见面了。你那面旗帜我看熟了，今天倒是风大，扶正些。...茶摊在那边。"],
				["[" + _player_name + "]，你来得勤。我都不太习惯拔剑赶你了。坐吧。"],
				# 旧S0台词并入
				["又来了？...行吧，放下旗帜，歇会儿再走。"],
				["[" + _player_name + "]，又是你。你不惹事，斯卡城也懒得动兵。坐吧。"],
				["又见面了。领主之间也不必非得刀剑相向，你若只是路过，歇歇脚。"],
			]
		elif _rel >= 0:  # S0 礼貌待客
			return [
				["你不惹事斯卡城也不动兵。坐吧，茶有。"],
				["又来了。不找麻烦的话，歇歇脚。"],
				["[" + _player_name + "]，嗯。放下旗帜，坐吧。"],
			]
		else:            # 负数好感: 冷淡
			return [
				["[" + _player_name + "]……又来了。你不惹事我也不动兵，但别待太久。"],
				["……没什么好说的。你若只是路过，走便是了。"],
				["[" + _player_name + "], 又是你. 斯卡城虽小, 但也不是任人拿捏的."],
				["[" + _player_name + "], 你三番五次来犯, 是欺我斯卡城无人? 那就来试试."],
			]


# 玩家主动遭遇昙 — 中立关系, 玩家是浪人
func lord_meet_player_content_player_proactive_neutral_player_is_ronin(_is_first_meet: bool) -> Array:
	var _player_name: = SoldierUtils.get_player_nickname()
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	if _is_first_meet:
		return [
			["你是... [" + _player_name + "]? 我叫昙。从远方漂流至此，被这里的百姓收留，便担起了守护之责。斯卡城偏远清静，海路难寻 — 既来了，便是客。"],
			["旅人，你好呀。我是昙。斯卡城远离大陆纷争，虽是异乡，却给了我安身之所。潮汐天天这样，你累了就进来歇歇脚嘛。"],
			["[" + _player_name + "], 久仰啦。我是昙，一个漂流过来的人，如今守着这座海边小城。这儿不受王国管辖，清静得很。"],
		]
	else:
		if _rel >= 98:   # S9 半承认天花板
			return [
				["[" + _player_name + "]...你又来了。别的话我不说，反正你也知道。...灶上的火我没灭，等你回来这一路都用得上。"],
				["又来了。我不数了，数不过来。反正你总会推开这扇门。坐下，茶是热的。一直是热的。"],
				["[" + _player_name + "]，你总往斯卡城跑，跑得我都习惯了。这话别外传。哼。"],
			]
		elif _rel >= 92: # S8 依恋
			return [
				["[" + _player_name + "]...你怎么才推门。我...我在补渔网，没在等你。补几网了？忘了。...你坐近点，海风顺着门缝钻。"],
				["又来了。船家说你今天靠岸，我没信。结果你还真来了。...哼，算你识路。坐下，离我近些，我懒得抬头喊你。"],
				["[" + _player_name + "]，今晚留下了吧？...我是说，潮水涨了出不去。不是别的意思！你、你别笑！"],
			]
		elif _rel >= 85: # S7 亲密
			return [
				["[" + _player_name + "]! ...哼, 你终于来了。灶上温着粥, 不是给你热的, 是我自己没吃完。进来吧, 凉了就不好喝了。"],
				["你走过那么多路, 最后还是回到斯卡城。大概是海风顺路吧。不是特意替你高兴的, 只是...你来了, 茶就不用倒掉了。"],
				["[" + _player_name + "], 码头那边的船家问我是不是有个常客。我说没有, 是他们认错人了。你别到处给人造成误会。"],
			]
		elif _rel >= 75: # S6 依赖
			return [
				["[" + _player_name + "]...你可算来了。茶我温了又温，不是为你，是火没压住。...你别笑。"],
				["又见面了。今天没什么事，就是想让你陪我坐坐。领主还不能使唤客人吗？哼。"],
				["[" + _player_name + "]，你不在的几日，我总觉得码头空了一块。大概是船少了吧。...大概。"],
			]
		elif _rel >= 60: # S5 暧昧
			return [
				["[" + _player_name + "]! 你来了。哼，算你识相，还记得路。进来坐吧，茶泡好了。...我特意多泡了一份，不是专门为你泡的，是刚好泡多了!"],
				["又见面了, [" + _player_name + "]. 斯卡城的百姓都记住你了，总问我那位厉害的旅人什么时候再来。厉害什么的...我可没说过这种话! 是他们自己说的!"],
				["[" + _player_name + "], 和你说话总是很轻松。你和那些在大陆上争来争去的人不一样。...我没有夸你，我只是在陈述一个事实! 你不要想太多!"],
			]
		elif _rel >= 45: # S4 傲娇初现
			return [
				["[" + _player_name + "]，你来了。哼，我才没有在城墙上等你，是随便转转。...你那是什么眼神？进来喝茶！"],
				["又见面了。百姓说你今天会来，我嗤之以鼻。...结果你还真来了。哼，茶多泡了。不是为你！"],
				["[" + _player_name + "]，你来得正好。我...算了，没什么。哼，茶凉了，我再去烧。你别跟来！"],
			]
		elif _rel >= 30: # S3 熟悉
			return [
				["[" + _player_name + "]! 你来了。每次你来，斯卡城都热闹几分。"],
				["又见面了, [" + _player_name + "]. 你知道吗? 斯卡城的百姓都记住你了，总问那位旅人何时再来。"],
				["[" + _player_name + "], 和你说话总是很轻松。你和那些满脑子权谋的人不一样。"],
			]
		elif _rel >= 15: # S2 渐熟
			return [
				["[" + _player_name + "]，今天闲吗？我早上修了半截城墙，手酸得不行，你陪我坐会儿。"],
				["又见面了。说起来，昨晚潮水涨得急，码头几条船差点漂走，我守到后半夜。"],
				["[" + _player_name + "]，你别笑话我，我这阵子老梦见漂流的事，睡不踏实。"],
			]
		elif _rel >= 5:  # S1 主动关心
			return [
				["[" + _player_name + "]，你来了。上次你说东边那条路有落石，今天怎么还走？"],
				["又见面了。你鞋上的盐渍还是码头那种，又从海边绕过来的吧？...茶有热的。"],
				["[" + _player_name + "]，你来得倒勤。我记得你喝浓茶，给你备了。坐吧。"],
				# 旧S0台词并入
				["你来了？一路上海风顺不顺？茶温着，坐。"],
				["又见面了，[" + _player_name + "]。你倒是常来。歇歇脚吧。"],
				["[" + _player_name + "]，进来吧。海风今天有点凉，别站在风口。"],
			]
		elif _rel >= 0:  # S0 礼貌待客
			return [
				["来了？远道而来辛苦了。斯卡城虽偏，歇歇脚还行。"],
				["哦，是你。坐吧。海风凉，喝口热的。"],
				["[" + _player_name + "]，又来了。门不关，随时来。"],
			]
		else:            # 负数好感: 冷淡
			return [
				["[" + _player_name + "]……又来了。没什么事就别老往这跑。"],
				["……你不惹事我也不拦你。但别待太久。"],
				["又是你, [" + _player_name + "]. 斯卡城不记旧怨, 但你若来惹事, 我也不客气。"],
				["[" + _player_name + "], 别又给我惹事啊。"],
			]


# 玩家主动遭遇昙 — 中立关系, 玩家是领主
func lord_meet_player_content_player_proactive_neutral_player_is_lord(_is_first_meet: bool) -> Array:
	var _player_name: = SoldierUtils.get_player_nickname()
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	if _is_first_meet:
		return [
			["[" + _player_name + "]? 久仰大名。我是昙，斯卡城的领主。这里远离王国纷争，算是世外一片净土 — 领主之间，大可不必拘泥。"],
			["[" + _player_name + "], 幸会。我叫昙，从海的那边漂流而来。斯卡城不受王国管辖，城里的人信我，我就守着呗。"],
			["[" + _player_name + "], 你好。我是昙。一个异乡人，却被斯卡城的百姓拥戴为领主。命运奇妙 — 这里也欢迎你。"],
		]
	else:
		if _rel >= 98:   # S9 半承认天花板
			return [
				["[" + _player_name + "]...你又来了。别的话我不说，反正你也知道。...会客厅的灯我没让人熄，等你回来这一路都用得上。"],
				["又来了。我不数了。反正你总会推开这扇门。坐下，茶是热的。一直是热的。"],
				["[" + _player_name + "]，你总往斯卡城跑，跑得连城门守卫都认得你的旗了。这话别外传。哼。"],
			]
		elif _rel >= 92: # S8 依恋
			return [
				["[" + _player_name + "]...你怎么才推门。我...我在忙手头的活，没在等你。忙几样了？忘了。...你坐近点，省得我抬头。"],
				["又来了。商队说你今天到，我没信。结果你还真来了。...哼，算你识路。坐下，离我近些，我懒得抬头。"],
				["[" + _player_name + "]，今晚留下了吧？...我是说，海路夜行危险。不是别的意思！你、你别笑！"],
			]
		elif _rel >= 85: # S7 亲密
			return [
				["[" + _player_name + "], 你来了。灯油今天添得早, 不是等你, 是怕天黑。坐吧, 茶热着。"],
				["每次你来之前我都想着端住, 结果你一出现就...算了。茶是热的, 坐吧。不是在等你, 是正好要喝茶。"],
				["[" + _player_name + "], 你管你那片地的手段我听过。又不是夸你, 实话实说而已。城墙上的花开了, 你来看看。不是特意种的, 顺手。"],
			]
		elif _rel >= 75: # S6 依赖
			return [
				["[" + _player_name + "]...你可算来了。会客厅的茶我温了又温，不是为你，是火没压住。...你别笑。"],
				["又见面了。今儿没什么事，就是想看看你。领主就不能见见客人了？哼。"],
				["[" + _player_name + "]，你不在的几日，城门口的旗杆我都觉得空。大概是风小了吧。...大概。"],
			]
		elif _rel >= 60: # S5 暧昧
			return [
				["[" + _player_name + "], 你来了. 哼, 我就知道你迟早会来. 茶刚泡好, 坐吧. ...我是按惯例泡茶的, 不是知道你要来特意准备的, 你不要误会!"],
				["又见面了, [" + _player_name + "]. 你管你那片地的那些事, 商队都传遍了. 说实话, 我挺佩服你的. ...不是那种佩服! 就是实话实说而已! 你脸红什么? 我才没脸红!"],
				["[" + _player_name + "], 领主之间能有你这样的交情...我有时候都觉得不真实. 但也挺好的. ...你问哪里好? 哪里都好! 不许追问!"],
			]
		elif _rel >= 45: # S4 傲娇初现
			return [
				["[" + _player_name + "]，你来了。哼，我才没有让人把城门打扫干净，是惯例。...你坐下就是了，问那么多做什么？"],
				["又见面了。商队说你今天会到，我嗤之以鼻。...结果你还真来了。哼，茶是现成的。不是为你备的！"],
				["[" + _player_name + "]，你来得正好。我...算了，没什么。哼，我去添茶，你别跟来！"],
			]
		elif _rel >= 30: # S3 熟悉
			return [
				["[" + _player_name + "], 又见面了. 到了斯卡城，领主的架子可以卸一卸，没人笑话。"],
				["又见面了, [" + _player_name + "]. 你来得勤，我倒真习惯你这个人了。"],
				["[" + _player_name + "], 领主之间能这样平静说话，倒也难得。"],
			]
		elif _rel >= 15: # S2 渐熟
			return [
				["[" + _player_name + "]，今天没别的事吧？我昨夜修城墙修到手抖，今早起来还酸。你陪我坐会儿，别说政务。"],
				["又见面了。说起来，我这会客厅漏风，百姓笑话我修了三回还漏。哼，他们懂什么。"],
				["[" + _player_name + "]，你别见笑，我这阵子老想起从前漂流上岸的事，跟你聊聊倒能踏实些。"],
			]
		elif _rel >= 5:  # S1 主动关心
			return [
				["[" + _player_name + "]，你来了。上次你说商道上有山匪，今天带护卫了？"],
				["又见面了。你那面旗帜我看熟了，今天风大扶正些。...我记得你喝浓茶，备了。"],
				["[" + _player_name + "]，你来得勤。我都不太端架子赶你了。坐吧。"],
				# 旧S0台词并入
				["来了？一路上还顺利吧？茶温着，坐。"],
				["又见面了，[" + _player_name + "]。领主亲自跑一趟不容易，进来歇歇。"],
				["[" + _player_name + "]，海风今天小，城墙上能看远，上来坐坐？"],
			]
		elif _rel >= 0:  # S0 礼貌待客
			return [
				["[" + _player_name + "]，你来了。远道辛苦，茶备着。坐吧。"],
				["又见面了。到了斯卡城不必端着，歇歇吧。"],
				["[" + _player_name + "]，进来坐。门不关，随时来。"],
			]
		else:            # 负数好感: 冷淡
			return [
				["[" + _player_name + "]……又来了。没什么事就别老跑一趟。"],
				["……你倒是不见外。我可没说跟你熟了。有事说事。"],
				["[" + _player_name + "], 又见面了. 上次的事我记着. 但斯卡城不记仇, 你若无意生事, 各走各路吧."],
				["又是你, [" + _player_name + "]. 在斯卡城附近, 至少别在我眼皮底下动手."],
			]


# ==================== 离开国家相关 ====================
func get_leave_country_king_confirm_response_content() -> Array:
	return [
		["你确定要离开? 斯卡城虽小, 却也不是随随便便就能割舍的地方。"],
		["离开斯卡城...你真的想好了? 回头不易。"],
		["离开意味着失去一切。你确定? 城墙上的位置, 我不会留给别人。"],
	]


func get_leave_country_king_response_content() -> Array:
	return [
		["既然你心意已决, 我不再强留。但斯卡城的大门不会关。"],
		["我虽不舍, 但不会强人所难。珍重。后会有期。"],
		["你的选择我无法改变。但我对你的信任不会因此消散。"],
	]


func get_leave_country_cancel_king_response_content() -> Array:
	return [
		["这就对了。这件事就当海上的雾, 散了就没了。"],
		["很好, 我就知道你会想通的。茶还温着呢。"],
		["我庆幸你改变了主意。走吧, 回到正轨上来。"],
	]


func king_reject_join_recent_leave_country_dialogue() -> Array:
	return [
		["你不久前才离开过其他地方? 给我些时间观察。"],
		["刚刚才脱离一个国家就来找我? 我需要看到你的诚意。"],
		["频繁更换阵营的人, 我很难立刻信任。先处处看吧。"],
	]


# ==================== 被俘/释放对话 ====================
func get_captured_dialogue_after_battle_player_content() -> Array:
	return [
		["昙...输了。做个了断吧。"],
		["我技不如人，认输。随你处置。"],
		["败在你手上，我无话可说。要杀要剐，悉听尊便。"],
	]


func get_captured_dialogue_after_battle_content() -> Array:
	return [
		["...我输了。要杀便杀吧。"],
		["昙认输。你想怎样都行。"],
		["技不如人，甘拜下风。但我不会求饶。"],
	]


func get_hero_wait_for_release_dialogue_content() -> Array:
	return [
		["你还留着我的性命...是有什么打算?"],
		["我的命运在你手中。你打算怎么处置我?"],
		["既然不杀我，那就请给个痛快话吧。等人最是难熬。"],
	]


func _get_release_hero_ransom_amount_content() -> Array:
	return [
		"赎金...我会凑齐 [#{0}] 德里的。请给我一些时间。",
		"这笔赎金 [#{0}] 德里不是小数目, 但我会想办法。",
		"我知道规矩。[#{0}] 德里我会如数奉上, 一分不少。",
	]


func get_hero_released_by_ransom_content() -> Array:
	return [
		["多谢你的宽宏。这份人情，昙记下了。"],
		["你是个守信之人。后会有期。"],
		["承蒙高抬贵手，昙告辞。来日方长。"],
	]


func get_direct_release_confirmation_content() -> Array:
	return [
		["你要直接放我走? 这...出乎我的意料。"],
		["无条件释放? 你是个不寻常的人。"],
		["你真的要放我? 我没听错吧?"],
	]


func get_hero_released_freely_content() -> Array:
	return [
		["...你放了我? 你的胸襟令我敬佩。后会有期。"],
		["没想到你会无偿放我。昙铭记在心，告辞。"],
		["你的仁慈超出我的想象。这份恩情, 我不会忘记。"],
	]


func _get_release_hero_equipment_content() -> Array:
	return [
		"你还要拿走我的宝物 [#{0}]? ...好吧, 胜者为王。",
		"连 [#{0}] 也要拿走...不过规矩如此, 我认了。",
		"[#{0}] 归你了。但记住, 武艺在我身上, 不在兵器上。",
	]


# ==================== 战斗喊话 ====================
func get_battle_chat_charge() -> String:
	return "全军出击! 守护斯卡城!"

func get_battle_chat_kill_hero(_target_hero_name: String) -> String:
	return _target_hero_name + ", 差了一招。"

func get_battle_chat_injured() -> String:
	return "我...还撑得住! 斯卡城不会倒!"

func get_battle_chat_die() -> String:
	return "昙...尽力了...替我照看他们..."

func get_battle_chat_ai_ally_defensive_chat() -> String:
	return "稳住阵型! 不要后退!"

func get_battle_chat_ai_advancing_attack_chat() -> String:
	return "随我冲阵!"

func get_battle_chat_ai_enemy_defensive_chat() -> String:
	return "注意敌方动向! 暗流最是危险!"

func get_battle_chat_vectory() -> String:
	return "胜利了! 斯卡城的百姓, 今夜可以安睡了!"


# ==================== MOD: 闲聊功能 ====================
# 根据好感度返回闲聊内容
func _get_chat_clist_by_relation() -> Array:
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	# MOD: 2天冷却检查 — 冷却中不催促, 用"话如茶需回甘"的意境表达
	if not DialogueCustomUtils.can_mod_chihiro_chat():
		if _rel >= 98:
			return [
				"方才说的那些话，还在心里泛着涟漪呢。你若不急，且去城墙上看会儿海 — 潮水退了又涨，过些时日再来。",
				"你这个人...才说过的话还没散尽，又来了。不是不想见你，是有些话还得慢慢想。你先去忙，过些日子再来。",
				"方才那些话，我还在心里一遍遍过着呢。你去看看海吧，让风把念头吹散些，过些日子我们再接着说。茶不会凉。",
				"哼, 走得那么快, 也不回头看看我... 啊我什么都没说! 你过几天再来, 我在老地方等你。",
			]
		elif _rel >= 85:
			return [
				"方才的话还在心里转着呢，还没想清楚怎么回你。你且去忙你的，过些日子再来。",
				"才聊过没多久呢...不是不想跟你说话，是有些话还需要慢慢想清楚。你先去看看别处的风景，过些日子再来。",
				"方才说的那些...我还在想。话不宜太密，留些余味才好。你先去忙，过些日子再来，我给你备茶。",
			]
		elif _rel >= 60:
			return [
				"方才聊了不少，让我慢慢消化。话如茶，得回甘了才有滋味。过些日子再来吧，不急。",
				"话说得太满就没意思了。留些下次说，你先去看看海，过些日子再来。",
				"方才聊完, 我还在消化呢。...你快去快回, 别让我等太久。哼, 我是说茶会凉!",
			]
		elif _rel >= 5:
			return [
				"方才聊过了，让我消化消化。斯卡城的日子长着呢，潮汐不急，你也不必急。",
				"今天就不多聊了。有空再来坐坐，茶不会凉。海风正好，去看看吧。",
				"话说到这就够了，留点余味下回再说。你先去忙，过些日子再来。",
			]
		elif _rel >= 0:
			return [
				"方才聊过了，茶还温着。不急，歇够了再走。",
				"嗯，今天聊了不少。路上小心，下次再来坐坐。",
				"话说到这就够了。斯卡城不急，你也不必急。有空再来。",
			]
		else:
			return [
				"我们没什么好聊的。",
				"话不投机半句多。",
				"你走吧, 我这里没有你的茶。",
			]
	if _rel >= 98:
		return [
			"...好吧, 我承认。你在我身边的时候, 连海风都带着暖意。很...很在意。非常在意。你满意了吧! 不许得意! 虽然你还真有值得得意的资本...啊我在说什么!",
			"你知道吗, 我以前觉得守好斯卡城就是这辈子最大的事。现在觉得...你也是。比'也是'重要多了。但我不说那个词! 你自己猜!",
			"斯卡城的百姓已经开始叫你'领主夫人'了...谁、谁让他们这么叫的! 我、我没有允许! ...虽然我也没反对就是了。",
			"哼, 过来。让我靠一会儿。就一会儿。你身上很暖和, 像晒过太阳的城墙。不许告诉别人我这样! 这是我们两个人的秘密!",
			"你今天来晚了。我...我没等! 就是...刚好在做别的事。跟你没关系。...才怪。",
		]
	elif _rel >= 92:
		return [
			"你、你别靠那么近说话! ...也不是不行, 就是我会...会慌神什么的...才不是因为你! 是茶太烫了! 海风太暖了!",
			"你知道吗, 我见过那么多旅人和领主, 没有谁能像你这样让我...让我觉得守在这座城里的日子也变得鲜活起来。我不是在说情话! 我只是说实话而已! 虽然你还真...啊我在说什么!",
			"哼, 你这个人啊, 明明在外面那么威风的, 怎么到了我这里就...就像回了家一样随意? 我没说不可以, 你、你想怎样就怎样吧! 斯卡城也有你的位置了! 我说的是喝茶的座位! 你想到哪里去了!",
			"你今天身上有股野花的香味... 又是谁送的? 我才不是吃醋! ...咳, 我去倒杯水。",
		]
	elif _rel >= 85:
		return [
			"你来了。我...我刚把茶沏好, 也不知道你会来, 就是顺手多沏了一杯。哼, 别多想。",
			"斯卡城的百姓都在传, 说昙大人一提到你就会笑。谁、谁笑了! 我那是...那是海风吹得眼睛痒! 你不要听他们胡说! ...虽然你来了我就是开心, 但只有一点点!",
			"你今天怎么过来了? 不是说不用天天来吗。...我也没说不想你来。就是...你自己看着办吧。茶给你倒好了。",
			"哼, 站着干什么, 坐下。我又不会吃了你。...你坐那么远做什么? 近一点。我、我是说茶壶在那边!",
		]
	elif _rel >= 75:
		return [
			"和你聊天的时候, 连潮汐的节奏都好像变慢了呢。才不是因为在意你, 是因为你说的事情有意思! 真的!",
			"你来了? 我...我刚才没在等你。就是恰好往城门那边看了几眼啦。海风大, 顺便看看而已。",
			"斯卡城的百姓说我最近总笑了。还不是因为...算了, 跟你没关系。是天气好。对, 就是海风柔了嘛。",
			"你这个人, 有时候看着不太靠谱, 但真遇到事的时候又很可靠。我不是在夸你! 是说你做事还算凑合! 凑合而已!",
		]
	elif _rel >= 60:
		return [
			"别用那种眼神看我! 我只是说你在斯卡城可以放松些啦, 没说别的! 你不要得意忘形!",
			"今天海面上起了雾, 你若不急, 坐会儿再走嘛。我...我只是觉得雾天赶路不安全, 没别的意思。",
			"你来了正好, 帮我尝尝这茶呗。最近总觉得沏得不够好, 也不知道是不是水的问题。...你说了我才改的, 不是因为在意你的看法!",
			"哼, 又来了。我不是赶你, 就是...你来得勤了些。也不是说不好。算了, 你坐吧。",
		]
	elif _rel >= 45:
		return [
			"有你在, 连海风都温柔了几分呢。你笑什么? 我只是在说天气啦。哼, 别多想。",
			"你知道吗? 你来的时候, 我其实很高兴。虽然嘴上不说, 但你应该看得出来。海鸥都叫得比平时欢。...不是因为你! 是天气好!",
			"和你在一起的时光总是过得太快。大概是因为...不用想那些烦心事吧。别得意, 我说的是斯卡城的日子太平嘛。",
		]
	elif _rel >= 30:
		return [
			"你来了? 我...我才没想你什么时候来呢! 就是...随口一说, 别当真。",
			"坐吧。茶沏好了, 还是上次那种, 凑合喝啦。别嫌弃, 嫌弃也没别的。",
			"今天百姓又念叨你了, 说你这人不错。哼, 他们说的, 跟我可没关系。",
			"来的路还顺吧? 城外那条道不好走, 下次...下次留意点。我才不是担心你。",
		]
	elif _rel >= 15:
		return [
			"来了? 茶刚沏好, 自己喝。斯卡城的日子嘛, 不急啦, 慢慢耗着呗。",
			"你一来城里就吵了几分。百姓倒是挺待见你, 说你这人还行。...哼, 我又没说我也这么想。",
			"今天天气还行, 城墙上风挺舒服。你有空就上去看看海呗, 又没人拦你。",
			"你来了? 我刚忙完手头的活, 正想歇会儿。坐吧坐吧, 陪我待会儿也行。",
		]
	elif _rel >= 5:
		return [
			# 旧S1台词
			"哦, 你来了。刚才...我才没跟百姓提起你呢! 就是随口, 随口一提啦。",
			"你走了城里就安静了。哼, 也不是说想你, 就是...一个人说话没人接有点怪。",
			"跟你说话倒是不烦。你跟那些满脑子算计的家伙不一样, 像海风似的。...啧, 我才没夸你。",
			"百姓老问那个旅人啥时候再来。你看看, 都有人惦记你了。跟我可没关系。",
			# 旧S0台词并入(合并后8条随机)
			"哼, 你来了啊。茶在那边, 自己倒。我又不是专门给你倒茶的。",
			"……坐吧坐吧, 别杵在那儿。又不是赶你走, 就是看着碍眼。...啧, 随便啦。",
			"斯卡城就这么点大, 海风倒是还行。你爱待就待会儿呗, 我又没说不行。",
			"……你不是坏人啦。在这破地方算稀罕了。哼, 又不是在夸你。",
		]
	elif _rel >= 0:
		return [
			"来了？路上辛苦吧。茶在灶上，自己倒一杯。斯卡城虽偏，歇歇脚还是行的。",
			"哦，生面孔。远来是客，坐吧。海风凉，喝口热的暖暖。",
			"你好呀。斯卡城地方不大，不过海风清爽，慢慢逛。有想知道的尽管问。",
			"来了就坐吧。茶刚煮上，虽然不是特意为你煮的，但你赶上了就喝。",
		]
	else:
		return [
			"……你是谁？跑到斯卡城来做什么。有事说事，没事就走。",
			"不认识你。没什么好聊的，你挡路了。",
			"……茶没有你的份。要歇脚去别处，别在这杵着。",
			"斯卡城不欠你什么。有话快说，说完就走。",
			"……哼，又来了？脸皮倒是挺厚。说完了就走吧。",
		]


func _get_chat_followup_clist_by_relation() -> Array:
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	# MOD: 冷却中 — 不加关系值, 用柔和有意境的方式表达"需等待"
	if not DialogueCustomUtils.can_mod_chihiro_chat():
		if _rel >= 98:
			return [
				"好了好了, 我也想多留你一会儿...但话得慢慢说才有意思。你去忙你的, 过些日子再来。不许迟到。",
				"哼, 走得那么快... 啊我什么都没说! 你先去忙, 过几天再来, 我在老地方等你。",
				"你...你下次来早点。我不是催你, 是...茶凉了不好喝。走吧走吧。",
			]
		elif _rel >= 85:
			return [
				"方才的话还没回甘呢, 你就急着走又急着来...你先去忙你的, 让话慢慢品。过些日子再来, 茶不会凉。",
				"你... 你走之前也不回头看我一眼... 啊我什么都没说! 走! 下次再来! 哼!",
				"过几天再来。我...我给你留着好茶。不是特意留的, 就是多备了一些。",
			]
		elif _rel >= 60:
			return [
				"话如茶, 急不得。过些日子再来, 嗯? 我等你。",
				"你快去快回。哼, 我是说茶会凉, 不是说我会等你! ...好吧, 也会等。一点点。",
				"过些日子再来吧。茶还温着, 你不急我也不急。",
			]
		elif _rel >= 5:
			return [
				"不急, 斯卡城的日子长着呢。潮汐不急, 你也不必急。过些日子再来。",
				"不急在这一时。有空再来坐坐, 茶随时有。",
				"慢走。海风正好, 路上留意。",
			]
		elif _rel >= 0:
			return [
				"不急，慢慢来。过些日子再来坐坐吧。",
				"路上小心。斯卡城虽偏，门不关。有空再来。",
				"嗯，今天聊得还行。下回来斯卡城再找我。",
			]
		else:
			return [
				"没什么好说的了。",
				"说完了就走吧。",
				"你走吧。",
			]
	if _rel >= 98:
		return [
			"...我今天好像说了很多不该说的话。但是我不后悔。你不许忘了! 下次记得再来, 不许迟到。",
			"下次来的时候...不用带什么, 你人来就好。我不是在撒娇! 就是...随口一说! 走吧走吧!",
			"哼, 过来一下。...好, 就这样。你下次来, 我...我给你准备了好茶。走吧。",
			"...你走之前, 能不能再... 啊没什么! 走吧! 我...我会想着...哼, 我什么都没说! 快走!",
		]
	elif _rel >= 92:
		return [
			"...哼! 今天说得够多了! 你、你赶紧走吧! 不许把刚才我说的话告诉别人! 一个字都不许! ...过几天记得来。不是我想你来, 是茶不能浪费!",
			"和你聊天总是不小心说出奇怪的话...都怪你! 谁让你坐在那里看着我的! 下次...下次我一定不会这样了! 大概...",
			"你... 你走之前, 能不能再... 啊没什么! 走吧! 下次来早些! 我等你!",
			"别回头看我! 走就走你的! ...哼, 过几天来。茶给你留着。",
		]
	elif _rel >= 85:
		return [
			"...又说了些不该说的话。你什么都没听到! 知道吗! ...好吧, 听到了也不许记在心里! 下次来不许提今天的事!",
			"和你聊天, 总是不知不觉就说了太多。下次我一定注意! 嗯...下次见。不许不来!",
			"你走的时候...咳, 路上小心。过几天再来, 我...我备好茶等你。",
			"哼, 走吧走吧。我又不是舍不得你走。...你下次来的时候, 记得告诉我一声。",
		]
	elif _rel >= 75:
		return [
			"今天聊得挺痛快。你...你下次早点来。不是催你, 就是茶凉了可惜嘛。",
			"走吧。路上留意海风, 别着凉。我...我不是关心你, 是怕你病了没人替我...替斯卡城做事!",
			"嗯, 下次再来。我给你留位置。喝茶的位置! 你又想到哪里去了!",
			"你走之后城里又安静了。...哼, 我什么都没说! 快走!",
		]
	elif _rel >= 60:
		return [
			"...又说了些不好意思的话。别放在心上啦。海风吹过就散了。",
			"和你聊天, 总是不知不觉就说了太多。下次...嗯, 下次再来嘛。茶还温着。",
			"走吧。下次来的时候, 我带你去城墙上看海。就是看海, 没别的意思。",
			"哼, 你这人, 走了又来, 来了又走。...慢走。过些日子再来啊。",
		]
	elif _rel >= 45:
		return [
			"今天聊了不少啦。你...你慢走。过些日子再来嘛, 不急。",
			"哼, 走吧。我又不是留你。就是...海雾大了, 路上小心。",
			"茶喝完了就走吧。下次再来, 我...我还在呢。",
			"和你聊天还算愉快。别得意, 我说的是茶不错。下次来, 我再沏给你呗。",
		]
	elif _rel >= 30:
		return [
			"嗯, 聊了会儿, 心情好多了啦。......想来就来, 谁拦你。",
			"你慢走。下次有空再来坐坐呗, 茶嘛, 自己倒。",
			"今天聊得不错。茶也不错。走吧, 过些日子再来。",
			"路上小心点。斯卡城嘛, 想来就来。哼, 别老让我说。",
		]
	elif _rel >= 15:
		return [
			"跟你聊天还...还行吧。下次再来啦, 不急。哼, 又不是催你来。",
			"嗯, 聊了会儿, 挺好的。下次有空就来呗。",
			"慢走。海风不关门, 想来就来坐坐嘛。......才不是欢迎你。",
			"今天聊得还尽兴。你路上小心点, 下回再来啊。",
		]
	elif _rel >= 5:
		return [
			# 旧S1台词
			"聊得还行啦。路上小心点, 下次...想来就来呗。",
			"斯卡城嘛, 想来就来。海风又不关门。哼, 也不是请你来。",
			"慢走。下次来, 我再给你沏茶。......才不是特意给你留的。",
			"跟你聊天倒是不烦。过些日子再来坐坐吧, 随便你。",
			# 旧S0台词并入(合并后8条随机)
			"……还行吧, 聊得。想走就走呗, 又没人拦你。茶嘛, 下次自己带。",
			"慢走。路上...留意点。哼, 才不是关心你, 怕你摔了赖我。",
			"要来就来, 不来拉倒。斯卡城又不会跑。......算了, 想来就来吧。",
			"你来了人气倒是多了点。下次...下次再说吧。我可不给你留茶。",
		]
	elif _rel >= 0:
		return [
			"慢走。路上小心，海风大。下次路过斯卡城，再来坐坐。",
			"嗯，聊了会儿。茶还有，想喝再喝一杯。不急走。",
			"路上留意。斯卡城虽偏，门不关。有空再来。",
			"今天聊得还行。你是不错的旅人。下回来斯卡城再找我。",
		]
	else:
		return [
			"……走吧。别再来了。",
			"……没什么好接着说的。你走吧。",
			"话不投机。走吧。",
			"话说到这份上够了。走。",
		]


# ==================== MOD: 覆盖对话模板 ====================
# 移除"加入国家"选项
# 进攻选项保持BATTLE类型(显示攻击图标和"进攻"文字), 但点击后领主逃跑不进入战斗
# 新增"闲聊"选项, 内容随好感度变化
# 新增"帮忙"选项(好感25+), 床弩制作任务
# 新增"收下吧"选项(好感100+且未赠送), 昙赠送残樱
func get_current_dialogue_template() -> Dictionary:
	var _template = super.get_current_dialogue_template()
	var _custom_template = _template.duplicate(true)

	if _custom_template.has("next") and _custom_template.next.has("option_list"):
		var _option_list = _custom_template.next.option_list
		var _new_option_list = []
		var _is_attendant = _custom_template.has("turn_hero_uid")

		# 在选项列表最前面插入"闲聊"选项
		_new_option_list.append(_get_mod_chat_option())

		# 好感度30+时插入"帮忙"选项(床弩制作任务)
		var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
		# FIX-C: 弩车任务关系不足但有进度也可接(对齐v60x)
		if _rel >= 30 or DialogueCustomUtils.get_mod_crossbow_quest_state() != 0:
			_new_option_list.append(_get_mod_help_option())

		# 好感度100+且未赠送时插入"收下吧"选项(昙赠送残樱)
		if DialogueCustomUtils.check_mod_chihiro_can_gift_weapon():
			_new_option_list.append(_get_mod_gift_weapon_option())

		for _option in _option_list:
			# 移除"加入国家"选项
			if _option.get("otype") == OPTION_TYPE_ENUM.JOIN_COUNTRY:
				continue
			# 进攻选项: 保持BATTLE显示, 但改为领主逃跑机制
			if _option.get("otype") == OPTION_TYPE_ENUM.BATTLE and _option.get("oname") == "进攻":
				_new_option_list.append(_get_mod_flee_attack_option(_option, _is_attendant))
				continue
			_new_option_list.append(_option)

		_custom_template.next.option_list = _new_option_list

	return _custom_template


# ==================== MOD: 昙赠送残樱 ====================
# 好感度满100时, 昙主动提出赠送武器
func _get_mod_gift_weapon_option() -> Dictionary:
	var _option = {
		"otype": OPTION_TYPE_ENUM.TALK,
		"oname": "关于那把刀...",
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"content": [
			{
				"clist": [
					"...你来了。有件事, 我想了很久, 今天一定要跟你说。",
					"你注意到我腰间这把刀了吗? 它叫「残樱」。是故乡大神社供奉的御神刀——出云每十年, 才会铸成一把。",
					"赤色的刀身, 波浪般的刃纹。铸成那日, 被匠神置于樱花树下, 刃口朝上, 落英触之即碎——「残樱」之名, 便是这样来的。它陪我走过了最孤独的日子, 是我在这世上最珍贵的东西。",
					"但现在...我想把它送给你。不是借, 不是托付, 是送。你是我最珍视的人, 这把刀在你手里, 比在我手里更有意义。",
					"...这、这可不是什么定情信物! 我只是觉得你更需要一把好刀! 别、别用那种眼神看我!",
				]
			}
		],
		"next": {
			"step_type": STEP_TYPE_ENUM.OPTION,
			"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
			"option_list": [
				{
					"otype": OPTION_TYPE_ENUM.TALK,
					"oname": "收下刀",
					"turn": DialogueConstants.SPEAKER_ENUM.A,
					"content": [
						{
							"clist": [
								"...昙, 这把刀我收下了。不只是刀, 还有你的心意。我会好好珍惜它, 像珍惜你一样。",
							]
						}
					],
					"next": {
						"step_type": STEP_TYPE_ENUM.DIALOG,
						"turn": DialogueConstants.SPEAKER_ENUM.B,
						"content": [
							{
								"clist": [
									"...哼, 说这种话, 你以为我会高兴吗。我才没有...才没有在发抖。是海风太凉了。仅此而已。",
									"去吧。带着它, 去你想去的地方。但记住...斯卡城的茶永远为你温着, 我...也一直在这里。",
									"...还有, 不许把它弄丢了。那可是我最重要的东西。虽然现在你才是最重要的...啊闭嘴! 快走吧!",
								],
								"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,
							}
						]
					},
					"custom_func": {
						"func_name": "handle_mod_chihiro_gift_weapon",
					}
				},
				{
					"otype": OPTION_TYPE_ENUM.TALK,
					"oname": "这太贵重了...",
					"turn": DialogueConstants.SPEAKER_ENUM.A,
					"content": [
						{
							"clist": [
								"昙, 这把刀对你意义非凡, 我不能收。它是你故乡最后的纪念。",
							]
						}
					],
					"next": {
						"step_type": STEP_TYPE_ENUM.DIALOG,
						"turn": DialogueConstants.SPEAKER_ENUM.B,
						"content": [
							{
								"clist": [
									"...你这个人, 明明自己什么都扛着, 别人给你东西还不肯收。",
									"听好了。故乡已经没了, 樱花也不会再开了。但刀还在, 你还在。刀跟着你, 比跟着我守着回忆强。",
									"而且...我不是在跟你商量。收下。这是命令。斯卡城领主的命令。...好吧, 是请求。昙的请求。收下好吗?",
								]
							}
						],
						"next": {
							"step_type": STEP_TYPE_ENUM.OPTION,
							"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
							"option_list": [
								{
									"otype": OPTION_TYPE_ENUM.TALK,
									"oname": "好, 我收下",
									"turn": DialogueConstants.SPEAKER_ENUM.A,
									"content": [
										{
											"clist": [
												"...好。昙, 你的心意我收下了。这把刀, 我会用它守护你珍视的一切。",
											]
										}
									],
									"next": {
										"step_type": STEP_TYPE_ENUM.DIALOG,
										"turn": DialogueConstants.SPEAKER_ENUM.B,
										"content": [
											{
												"clist": [
													"...这就对了。别让我再说第二遍。",
													"去吧。但记住...斯卡城的茶永远为你温着, 我...也一直在这里。不许弄丢了。",
												],
												"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,
											}
										]
									},
									"custom_func": {
										"func_name": "handle_mod_chihiro_gift_weapon",
									}
								},
								{
									"otype": OPTION_TYPE_ENUM.LEAVE,
									"oname": "还是算了",
									"turn": DialogueConstants.SPEAKER_ENUM.A,
									"content": [
										{
											"clist": [
												"昙, 你的心意我明白。但这把刀还是留在你身边吧, 它属于斯卡城, 属于你。",
											]
										}
									],
									"next": {
										"step_type": STEP_TYPE_ENUM.DIALOG,
										"turn": DialogueConstants.SPEAKER_ENUM.B,
										"content": [
											{
												"clist": [
													"...随你吧。但这个选项一直在, 你什么时候想通了, 随时来找我。",
													"...笨蛋。",
												],
												"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,
											}
										]
									}
								}
							]
						}
					}
				}
			]
		},
	}
	return _option


# MOD: 闲聊选项 — 根据好感度显示不同内容
# 闲聊流程: 闲聊 → [阶段独白] → 昙开场白 → 玩家选"深入聊聊"/"告辞"
#        深入聊聊 → 多个选项(加好感/扣好感)
#        告辞 → 收尾对话
func _get_mod_chat_option() -> Dictionary:
	var _chat_clist: Array = _get_chat_clist_by_relation()
	var _followup_clist: Array = _get_chat_followup_clist_by_relation()
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	var _in_cooldown: bool = not DialogueCustomUtils.can_mod_chihiro_chat()

	# MOD: 阶段独白 — 跨过好感阈值(10/30/45/60/70/80/100)时, 开场插入昙的微妙变化独白
	var _stage_intro: Array = []
	if not _in_cooldown:
		_stage_intro = DialogueCustomUtils.get_mod_chat_stage_intro_clist(_rel)

	# 组装内容块: 阶段独白(如有) + 常规开场白
	var _content_blocks: Array = []
	if _stage_intro.size() > 0:
		_content_blocks.append({"clist": _stage_intro})
	_content_blocks.append({"clist": _chat_clist})

	# v7e: 冷却中时, 只显示单轮闲聊(开场白+告别), 不进入话题选择
	if _in_cooldown:
		var _cooldown_option = {
			"otype": OPTION_TYPE_ENUM.TALK,
			"oname": "闲聊",
			"turn": DialogueConstants.SPEAKER_ENUM.B,
			"content": _content_blocks,
			"next": {
				"step_type": STEP_TYPE_ENUM.DIALOG,
				"turn": DialogueConstants.SPEAKER_ENUM.B,
				"content": [
					{
						"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,
						"clist": _followup_clist
					}
				]
			}
		}
		return _cooldown_option

	# v7e: 非冷却时, "闲聊"直接展开话题选项(不再有"深入聊聊"中间层)
	# 好感变化完全由各话题选项的_value决定, 入口不加基础好感
	# 冷却在选中第一个话题时由custom_func(mod_chihiro_chat_enter)锁定
	var _topic_options: Array = _get_mod_chat_deep_options()
	# 注: "告辞"选项已由 _get_mod_chat_topics_v8() 末尾追加, 此处不再重复添加

	var _option = {
		"otype": OPTION_TYPE_ENUM.TALK,
		"oname": "闲聊",
		"turn": DialogueConstants.SPEAKER_ENUM.B,
		"content": _content_blocks,
		"next": {
			"step_type": STEP_TYPE_ENUM.OPTION,
			"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
			"option_list": _topic_options
		},
		"custom_func": {
			"func_name": "mod_chihiro_chat_enter",
		}
	}
	return _option


# MOD: 闲聊 — "深入聊聊" 4 套话题轮换系统
# 每次进入深入聊聊, 从 4 套话题中随机抽 1 套, 每套 16 个选项
# v7b 好感度分布(每套): +5(2) / +3(3) / +1(3) / 0(4) / -1(2) / -2(2)
# MOD: 闲聊 — "深入聊聊" 6 套话题轮换系统
# 每次进入深入聊聊, 从 6 套话题中随机抽 1 套, 每套 16 个选项
func _get_mod_chat_deep_options() -> Array:
	return _get_mod_chat_topics_v8()


# ==================== MOD v11: 树状延伸对话系统 ====================
# 结构: 5个话题 → 每个话题3个延伸 → 每个延伸2个深层选项
# 好感档位: 5档 (0=陌生/1=熟人/2=朋友/3=熟识/4=亲密)
# 每次闲聊从话题列表中展示, 选中后延伸出子选项, 再选中延伸出深层选项

func _get_branching_tier() -> int:
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	if _rel >= 75:
		return 4
	elif _rel >= 45:
		return 3
	elif _rel >= 30:
		return 2
	elif _rel >= 5:
		return 1  # 合并旧S0+S1, 台词池翻倍
	elif _rel >= 0:
		return 0  # 好感0-4: 礼貌待客, 友好但有距离
	else:
		return -1  # 负数好感: 冷淡不搭理

# 负数好感: 冷淡回应, 与话题无关
func _get_stranger_clist(_oname: String) -> Array:
	var _responses: Array = [
		["……你谁？跑到这儿来问东问西的。走吧。", "……没什么好说的。"],
		["不认识你。我凭什么跟陌生人聊这些。", "……走开。"],
		["……我跟你很熟吗？别自来熟。", "茶没有你的份。走吧。"],
		["……没什么好聊的。你挡路了。", "……嗯？还没走？"],
		["……谁让你进来的。算了，问完就走。", "……别碰东西。"],
	]
	return _responses[randi() % _responses.size()]

# 好感0-4: 礼貌待客, 友好但有距离(对陌生人的友好)
func _get_polite_stranger_clist(_oname: String) -> Array:
	var _responses: Array = [
		["这方面嘛……还算行吧。你远道而来辛苦了，歇歇脚，茶在那边自己倒。", "还有什么想了解的？我虽不健谈，你问了我便答。"],
		["哦？你对这些感兴趣？斯卡城虽小，这些事倒不少。你想知道什么？", "坐吧坐吧，别站着。海风凉，茶能暖暖。"],
		["嗯，还行吧。你是头回来斯卡城？慢慢看，这地方虽偏，倒也清静。", "有什么想知道的尽管问，我虽不是话多的人，你问了我就答。"],
		["这些事嘛……守了这么多年，多少知道些。你若好奇，我说给你听便是。", "茶刚煮上，你先喝口热的。路上辛苦了。"],
		["哦，这个啊。不算什么大事，但你要听，我便说说。远来是客，坐吧。", "还有别的想问的？不急，慢慢来。"],
	]
	return _responses[randi() % _responses.size()]

func _make_branching_option_v8(
		_oname: String,
		_player_text: String,
		_tier_responses: Array,
		_sub_options: Array,
		_value: float
	) -> Dictionary:
	var _tier: int = _get_branching_tier()

	# tier -1(负数) 和 tier 0(好感0-4): 均使用话题专属的最低档回答
	#   _tier_responses[0] 已为每个话题分别编写了冷淡/生疏的台词
	#   避免不同话题返回相同通用回答的问题
	# tier 1(好感5-29): 旧S0+S1台词池合并, 4条随机
	# tier 2-4: 正常取档
	var _response: Array
	if _tier <= 0:
		_response = _tier_responses[0] if _tier_responses.size() > 0 else []
	elif _tier == 1:
		_response = _tier_responses[0] + _tier_responses[1]
	else:
		_response = _tier_responses[_tier] if _tier < _tier_responses.size() else _tier_responses[_tier_responses.size() - 1]

	var _final_options: Array
	if _tier == -1:
		# 负数好感: 只能"嗯"或"告辞", 冷淡
		_final_options = [
			{
				"otype": OPTION_TYPE_ENUM.TALK,
				"oname": "嗯",
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": ["嗯……打扰了。"]}],
				"next": {
					"step_type": STEP_TYPE_ENUM.DIALOG,
					"turn": DialogueConstants.SPEAKER_ENUM.B,
					"content": [{"clist": ["……嗯。"]}]
				}
			},
			{
				"otype": OPTION_TYPE_ENUM.LEAVE,
				"oname": "告辞",
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": ["那……我先走了。"]}],
				"next": {
					"step_type": STEP_TYPE_ENUM.DIALOG,
					"turn": DialogueConstants.SPEAKER_ENUM.B,
					"content": [{
						"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,
						"clist": ["……嗯。"]
					}]
				}
			}
		]
	elif _sub_options.size() > 0:
		_final_options = _sub_options
	else:
		_final_options = [
			{
				"otype": OPTION_TYPE_ENUM.TALK,
				"oname": "嗯",
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": ["嗯，我明白了。"]}],
				"next": {
					"step_type": STEP_TYPE_ENUM.DIALOG,
					"turn": DialogueConstants.SPEAKER_ENUM.B,
					"content": [{"clist": ["嗯。"]}]
				}
			},
			{
				"otype": OPTION_TYPE_ENUM.LEAVE,
				"oname": "告辞",
				"turn": DialogueConstants.SPEAKER_ENUM.A,
				"content": [{"clist": ["今天就到这里吧，改日再来。"]}],
				"next": {
					"step_type": STEP_TYPE_ENUM.DIALOG,
					"turn": DialogueConstants.SPEAKER_ENUM.B,
					"content": [{
						"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,
						"clist": ["嗯，路上小心。"]
					}]
				}
			}
		]

	var _result: Dictionary = {
		"otype": OPTION_TYPE_ENUM.TALK,
		"oname": _oname,
		"turn": DialogueConstants.SPEAKER_ENUM.A,
		"content": [{"clist": [_player_text]}],
		"next": {
			"step_type": STEP_TYPE_ENUM.DIALOG,
			"turn": DialogueConstants.SPEAKER_ENUM.B,
			"content": [
			{
				"clist": _response,
				"next": {
					"step_type": STEP_TYPE_ENUM.OPTION,
					"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,
					"option_list": _final_options
				}
			}
		]
	},
		"custom_func": {
			"func_name": "mod_chihiro_chat_option_adjust_relation",
			"params": [_value]
		}
	}
	return _result

func _make_topic_city() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"城防状况",
		"城防方面还撑得住吗？",
		[
			["城墙的事……哼，要你来操心？我守十年了。", "……问完就走吧。茶在那边，自己倒。"],
			["哼，谁要你操心了……东墙去年补的，还挺结实啦。又不是守不住。", "别老问这些有的没的嘛。茶都凉了你又不喝。"],
			["哎呀你烦不烦！城、城墙我看过了！……才、才不是因为你会来才多看两眼的！", "啧，你跟着也行啦！别拖后腿就好……哼。"],
			["城墙的事……交给我就好啦。你又不会打仗，跟着做什么。……哼，又没说不让你跟着。", "站后面点啦。……不是我担心你，是你挡路。"],
			["城墙的事……你就别操心啦。有我守着呢。……灯油今晚添了双份。你回来的时候……不会黑。", "……哼，不是为你添的。就是怕不够亮。钥匙在老地方。"],
		],
		[
		_make_branching_option_v8(
			"需要帮忙吗",
			"如果缺人手，我可以帮着搬些石头，修补城墙。",
			[
			["帮忙？……谁让你多管闲事了。", "爱搬去城墙搬，别来烦我。……哎，手套在那边。"],
			["帮忙？哼，你那点力气还是算了吧。……堤坝要补就是了啦。", "真要来就来呗，别逞能。我可没求你哦。"],
			["行吧行吧，你要来就来啦。东墙那边缺人手。……不是在等你啊！", "手套自己带嘛。别磨磨蹭蹭的。"],
			["你、你又来了！……行，明天来。位置给你留了。", "才、才不是特意留的！就是正好缺人。……笨蛋，别得意。"],
			["你来了就好……搬石头的事让别人干啦。", "……你来了我转转就不想走了。少臭美，是你走路太慢。"],
		],
			[],
			1.0
		),

		_make_branching_option_v8(
			"不打扰公务了",
			"那就不打扰你公务了，改日再聊。",
			[
			["嗯……走吧。", "门在那边。……哎，路上小心点。"],
			["也好啦。事情还堆着呢。", "路上看着点嘛，别摔了还赖我。"],
			["急着走？……哦，也好啦。", "下次来别空着手呀，带点外面消息。这破地方闷死了。"],
			["这、这么快就走？……也好啦，事情还有呢。", "茶还温着……你、你喝完再走！……不是我留你。"],
			["又走？……哼，随你啦。", "灯亮着，你看灯回来。……脚步别太快，我听着呢。"],
		],
			[],
			0.0
		),

		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"百姓生活",
		"城里的百姓过得还好吗？",
		[
			["城里的人？……哼，关你什么事。有我守着饿不死就行。", "……少操心闲事。茶凉了我去添。"],
			["还行呗。秋收凑合，渔获也过得去啦。", "你倒关心起他们来了。啧。"],
			["他们挺好的啦。就是人手少了点。……你来得勤，他们都认识你了呀。", "城东老李夸你来着。我才没替你说好话呢！"],
			["他们过得不错啦。……说、说我最近总笑？胡说！", "是海风吹得眼睛痒！才、才不是因为你！"],
			["他们好着呢。……倒是你，老被提起。说什么领主夫……咳！", "谁让他们乱叫的！我、我可没允许！……也没反对就是了啦。"],
		],
		[
		_make_branching_option_v8(
			"治理不易",
			"一个人治理一座城，不容易吧？",
			[
			["不容易又怎样啦。关你什么事。", "……问够了没。坐会儿吧。"],
			["哼，不容易也不是一天两天啦。老军士走了就剩我一个。", "你来了倒多了个聒噪的。……不说这个啦。"],
			["守城修墙管粮看夜……是挺累的啦。……你来了好像松了点。", "才不是因为你！是多个人搭把手而已嘛。"],
			["不、不容易！……但你来了之后好像没那么难了。", "别、别得意！是多个人说话……才不是别的意思！"],
			["你在的时候，那些难事好像也不算什么了啦。……哼。", "……别那样看我。我说的是事情！……茶温着。"],
		],
			[],
			1.0
		),

		_make_branching_option_v8(
			"有何打算",
			"以后有什么打算？",
			[
			["打算？守着就是打算啦。问这么多干嘛。", "……没什么好聊的。坐吧。"],
			["打算……守好这座城呗。灯塔亮着城墙守着。", "你呢？到处乱跑，有什么打算呀？不说也行。"],
			["守城，点灯。……你来了之后偶尔会想点别的啦。", "不说了！潮汐要涨了，看海去。……你来不来嘛。"],
			["以后……守城，点灯。你若来，茶给你备着。", "才、才不是特意备的！就是顺手。……你别多想。"],
			["以后？灯塔亮着，城守着，你在。……就够了啦。", "……哼，我说的是事情安排！……粥温着，你先喝。"],
		],
			[],
			0.0
		),

		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"城的历史",
		"这座城有多久的历史了？",
		[
			["四十年。问这个干嘛啦。", "要看自己去看。……哎，小心台阶。"],
			["四十年了。老军士垒的城墙。他说灯亮着城就活着嘛。", "你想听就坐着呀，不想听就走。"],
			["四十年。老军士建的城，我接着守。灯塔城墙堤坝都是他留下的。", "你来了倒多了个听旧事的人。……不是我主动说的啦。"],
			["四十年。老军士建的，我守的。……你来了之后这城好像新了些。", "才不是你修的！是你来了我修得勤了。台阶扫过了啦。"],
			["四十年了，我守了十年。你来了之后，觉得这城不旧了。", "灯塔擦过了……上去看看嘛？台阶修了，不会绊脚。"],
		],
		[
		_make_branching_option_v8(
			"谁建的城",
			"是谁建的这座城？",
			[
			["老军士。问完了？", "要看灯塔自己上去。我不陪。……哎，扶着墙。"],
			["老军士建的。从海那边来，一个人搬了三个月石头呀。", "他说灯亮着船就找得到家嘛。……行了不说啦。"],
			["老军士建的。灯塔也是他建的。他走之前说守好这座城。", "我守了十年没丢。……你来了好像没那么孤单了。才不是因为你！"],
			["老军士。他走了十年，灯塔我点着，城墙我守着。", "你来了之后……他留下的东西好像还活着。不、不是你修的！"],
			["老军士建的。他走了十年，我守了十年。", "你来了之后……觉得这城不只是守着的了。……灯油添了双份，上去看海嘛？我、我陪你。"],
		],
			[],
			1.0
		),

		_make_branching_option_v8(
			"多少年了",
			"你守了多少年了？",
			[
			["十年。问这个干嘛啦。", "……说完了。坐吧。"],
			["十年了。老军士走后剩我一个。守城点灯转转……就这些呗。", "你呢？到处跑有没有守过什么呀？不说也行。"],
			["十年。说长不长说短不短。……你来了之后好像没那么长了啦。", "才不是因为你！是日子过得快了嘛。"],
			["十年。守了十年……你来了之后觉得没那么久了。", "别、别得意！茶温着，你那杯多放了叶子。"],
			["十年。有你在的时候好像没那么长了啦。", "……别笑！是日子过得快。……灯亮着，多坐会儿嘛。"],
		],
			[],
			0.0
		),

		],
		0.0
	))

	return _make_branching_option_v8(
		"斯卡城近况",
		"斯卡城近来如何？",
		[
			["斯卡城？还活着呗。城墙没塌，没饿死人。", "……要谈事情坐下说。不谈就走。茶在那儿。"],
			["还算太平啦。东边堤坝补过了，秋收比去年好点。", "茶刚煮上。坐吧，别杵着嘛。"],
			["一切都好啦。就是……你来得勤了些，他们都认识你了呀。", "坐吧。城东老李还问起你呢。……不是我提的啦。"],
			["斯卡城的事你倒操心。堤坝补了灯塔擦了……你来了正好歇歇嘛。", "别站着！坐！……茶温着，你杯子在左手边。"],
			["你一来就问事情……不过你来了就好啦。城墙我守着灯塔我点着。", "……你只管歇着。茶给你煮了，少叶多蜜跟上次一样。……哼。"],
		],
		_sub_options,
		0.5
	)

func _make_topic_sea() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"灯塔故事",
		"灯塔是谁建的？有什么故事？",
		[
			["老军士建的。四十年了。问完了？", "要看自己上去。……哎，扶着点。"],
			["老军士建的，四十年了。一个人搬了三个月石头呀。", "他说灯塔不灭城就活着嘛。……行了不说啦。"],
			["老军士建的灯塔，我守了十年。每晚添油没断过。", "你来了之后添油多了个人说话啦。……才不是在等你来添。"],
			["灯塔建了四十年，我守了十年。……你来了之后灯塔好像新了些。", "才不是你修的！是你总来看我修得勤了。台阶扫过了啦。"],
			["灯塔建了四十年，我守了十年。你来了之后添油添得格外勤。", "……哼，不是为你添的。就是怕不够亮。上去看看嘛？刚添的油。"],
		],
		[
		_make_branching_option_v8(
			"灯为谁亮",
			"灯塔的灯，每晚为谁而亮？",
			[
			["为夜航的船呗。你问这个干嘛。", "……说完了。坐吧。"],
			["为船为城为礁石啦。就算没人来灯也得亮嘛。", "你晚上迷路看灯就行呀。……行了不说这个啦。"],
			["为船。……你若晚上迷路看灯也能找到斯卡城。", "才不是特意为你亮的！灯塔本来就该亮嘛。"],
			["灯每晚都亮。最近油添得勤了些……亮到天明。", "才、才不是为你添的！就是怕不够亮。……东门那边也能看到，你回去不会走错啦。"],
			["灯亮着，你就找得到路回来。脚步声我听得出来。", "……门没锁，你随时来。灯油今天又添了一壶，够烧到天亮啦。"],
		],
			[],
			1.0
		),

		_make_branching_option_v8(
			"多少年了",
			"灯塔用了多少年了？",
			[
			["四十年。还能用啦。", "要看自己上去，扶着墙。……小心点嘛。"],
			["四十年了。石砖风化铁栏生锈，但没倒。老军士建的东西结实呗。", "台阶旧了，上去小心呀。……别摔了赖我。"],
			["四十年。老军士建的，我修了十年。石砖风化了但灯塔还在。", "台阶修过了，你上去不会绊啦。……不是特意修给你走的。"],
			["四十年。老军士走了十年灯塔还亮着。……你来了之后好像又新了些。", "台、台阶扫过了！上去看看嘛？……才不是让你去的。"],
			["四十年了。灯塔还亮着，我每天添油。你来了之后觉得不旧了。", "……台阶修过了，你上去不会绊。灯油刚添，亮着呢。"],
		],
			[],
			0.0
		),

		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"海上危险",
		"海上会有海盗或者风浪吗？",
		[
			["海盗偶尔有呗。打回去了。风浪城墙高不怕啦。", "问完了？……别往码头瞎跑啊。"],
			["海盗偶尔来，海寇摸上来过几次。不过守得住啦。", "你别乱跑嘛，秋天浪大别去礁石上。……不是我担心你。"],
			["海盗有但不常来。上次海寇摸上来打了一夜呀。", "你在城里别往码头跑。……出事了我可不管。才不是怕你出事！"],
			["海盗偶尔来。倒是你，每次海寇来你都想往前冲！", "站、站我后面！……不是怕你受伤，是你剑术还不够！"],
			["海盗来了我打回去。你不用操心啦。……上次你替我挡那下肩膀好了没？", "才、才不是特意问的！你受伤了我还得给你上药……麻烦死了。"],
		],
		[
		_make_branching_option_v8(
			"遇到过什么",
			"你遇到过什么危险的事？",
			[
			["危险的事多了啦。问这个干嘛。", "……没什么好说的。坐吧。"],
			["海寇风暴堤坝决口……都遇到过呗。", "你要听就坐着呀。不过没什么好听的。……你呢，你遇到过什么？"],
			["最险的一次是海寇夜袭，差一点没守住。肩上那道疤就是那时候的。", "你来了之后好像没那么险了啦。……才不是因为你！是多个人手。"],
			["守了十年危险的事多了。……你来了之后好像没那么怕了。", "你在我旁边剑握得稳些……才、才不是因为你！是……算了。"],
			["危险的事多了。但你来了之后好像不怕了啦。你在我旁边就够了。", "……别得意。茶温着。肩膀那道疤你替我上过药的。"],
		],
			[],
			1.0
		),

		_make_branching_option_v8(
			"怎么对付",
			"遇到海盗你们怎么对付？",
			[
			["城墙高灯塔亮弓箭手守着。打回去呗。", "没什么特别的。问完了？……别往海边凑啊。"],
			["城墙弓箭手灯塔，三样。海寇来了就打回去啦。", "不过人手少了些。……你若有闲帮忙搬石头也行嘛。"],
			["城墙弓箭手灯塔。海寇来了打回去。人手不够你若帮忙我教你使剑。", "才不是特意教你！是城墙那边需要人手啦。"],
			["海寇来了我守。你若帮忙站我后面就行。", "才、才不是怕你受伤！是你剑术还不够。多练练。"],
			["海寇来了我打回去。你不用上前，站我身后就行啦。", "……后背交给你了。前路也一起走。……别让我回头。"],
		],
			[],
			0.0
		),

		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"海的那边",
		"海的那边，是什么地方？",
		[
			["没去过。守城的人走不远啦。", "想知道自己去码头问嘛。……别跑太远啊。"],
			["海那边……我小时候见过。家乡在那边，被灭了，海把我冲到这儿。不说这个啦。", "你好奇去码头问商船呀。他们去过。"],
			["海那边……家乡就在那边。被灭了之后海把我冲到这儿。老军士捡了我。", "你来了之后好像不那么想那边了啦。……才不是因为你！"],
			["海那边……我以前想看。现在……你来了之后好像不那么想了。", "才、才不是因为你！是守城走不了。……退潮了，看礁石去嘛？"],
			["海那边……我以前想看，现在不想了。你在这里斯卡城就够了啦。", "……哼，不是因为你。是守城走不了。灯亮着，看灯回来。"],
		],
		[
		_make_branching_option_v8(
			"你去过吗",
			"你去过海那边吗？",
			[
			["没去过。守城的人走不远啦。", "问完了？……别乱跑啊。"],
			["没去过。小时候从那边来的，但回不去啦。", "你若要去那边我不拦你嘛。船在码头。"],
			["没去过。小时候从那边来的，回不去了。守城的人走不了呀。", "你若要去趁退潮去。……才不是我让你去的啦。"],
			["没去过。小时候从那边来的。……你来了之后好像不那么想去了。", "才、才不是因为你！是守城走不了。灯亮着，看灯回来嘛。"],
			["没去过。也不想去了啦。你在这里斯卡城就够了。", "……你若要走灯亮着。但我希望你别走太久。……门没锁。"],
		],
			[],
			1.0
		),

		_make_branching_option_v8(
			"想去看看吗",
			"你想不想去看看海的那边？",
			[
			["不想。守城的人不想这些啦。", "问完了？……坐会儿嘛。"],
			["想……偶尔会想。但守城走不了呀。你若去那边替我看看嘛。", "才不是特意让你去的。你若去了回来说说啦。"],
			["想……有时候会想。退潮能看到很远但看不到头呢。", "你若要去我不拦你。……才不是让你去，是你若去了回来说说。"],
			["想……以前想。现在……你来了之后好像不那么想了。", "才、才不是因为你！是守城走不了。灯亮着看灯回来嘛。"],
			["不想了啦。你在这里就够了。海那边再好也没有你。", "……哼，是守城走不了！门没锁你随时在。"],
		],
			[],
			0.0
		),

		],
		0.0
	))

	return _make_branching_option_v8(
		"海与灯塔",
		"海边的日子，总是这样平静吗？",
		[
			["平静？起风的时候也凶啦。灯塔每晚亮着给船指路。", "要看海去城墙那边嘛。问完了？……别靠太近。"],
			["海边的日子就这样呗。潮汐涨退灯塔亮灭。暴风雨的时候不太平。", "今天海面平静能看到很远呀。坐吧。"],
			["平静的时候多啦。你来了之后看海多了个人。", "灯塔今晚添了油亮到天亮。……才不是为你添的。"],
			["海边的日子……你来了之后好像没那么单调了啦。", "灯塔每晚亮着潮汐每天来。……才不是为你亮的！你来了多看两眼就是嘛。"],
			["你在的时候连海风都温柔了些。灯塔亮着你来了就好啦。", "……哼，不是因为你来的，是天气暖了。茶温着少叶多蜜。"],
		],
		_sub_options,
		0.5
	)

func _make_topic_guard() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"为何留下",
		"你为什么一直留在这里？",
		[
			["这是老军士的城，他走了我接着守啦。问这个干嘛。", "……不说了。坐吧。"],
			["为什么留……家乡没了，海把我冲到这儿，老军士捡了我。这儿就是家了呗。", "守着守着就十年了呀。……你呢，你为什么到处跑？"],
			["家乡没了海把我冲到这儿老军士捡了我。这儿就是家了。", "你来了之后留这里好像不那么难了啦。……才不是因为你！是多个人说话。"],
			["以前为城为老军士。现在……你来了之后留的理由多了一个。", "别、别多想！是多了一个说话的人。……坐吧嘛。"],
			["以前为城为灯塔。现在……也为在灯下等的人啦。", "……哼，不是特意说的，就是顺嘴。粥温着够两个人。"],
		],
		[
		_make_branching_option_v8(
			"不孤单吗",
			"一个人守了十年，不觉得孤单吗？",
			[
			["孤单？守城的人不想这些啦。", "……不说了。坐吧。"],
			["孤单……偶尔会想。但习惯了嘛。老军士在的时候还好些。", "你来了之后好像不那么孤单了啦。……才不是因为你。"],
			["偶尔吧。守了十年习惯了。……你来了之后好像不那么孤单了呀。", "才不是因为你！是多了一个说话的人嘛。"],
			["以前觉得不孤单。你来了之后才发现原来一个人也是会想的。", "别、别得意！是想说话的人。……茶温着，你那杯加了蜜。"],
			["你来了之后就不孤单了啦。灯塔亮着你在就够了。", "……哼，是多个人说话。门没锁你随时来嘛。"],
		],
			[],
			1.0
		),

		_make_branching_option_v8(
			"是什么支撑你",
			"是什么支撑你守了十年？",
			[
			["守着就是了啦。老军士把城交给我我就守着。", "……不说了。坐吧。"],
			["老军士的城他交给我的嘛。灯塔不灭就有理由守着。", "你来了之后好像多了一个理由呀。……不说这个啦。"],
			["老军士说过灯塔不灭城就活着。我守了十年就为这个。", "你来了之后好像多了一个理由啦。……才不是因为你！"],
			["以前为老军士为城。现在……也为你留下的那盏灯。", "才、才不是特意说的！就是顺嘴。茶温着嘛。"],
			["为城为灯，也为在灯下等的人。你来了守着就不那么难了啦。", "……别得意。粥温着够两个人。碗在桌上。"],
		],
			[],
			1.0
		),

		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"剑与战斗",
		"你的剑术是跟谁学的？",
		[
			["老军士教的啦。问这个干嘛。", "……不说了。坐吧。"],
			["老军士教的，用了十年。他的招式简单但管用呗。", "你想学去找校场老兵嘛。我不教人。"],
			["老军士教的，十年了。他走之后没跟人比过了呀。", "你若想看早上练剑的时候来。……才不是特意让你来的啦。别靠太近，剑没长眼。"],
			["老军士教的。你来了之后练剑多了个人看。", "才、才不是特意让你看的！是你来得勤。……手稳了些，是有人看着的缘故嘛。"],
			["老军士教的。你来了之后剑握得稳了些。怕松手就守不住了啦。", "……别得意是练得勤。剑穗新编了一条跟你的同色。……才不是特意编的！"],
		],
		[
		_make_branching_option_v8(
			"教教我",
			"你能教我剑术吗？",
			[
			["教你？你学这个干嘛。守城有我啦。", "……不说了。坐吧。"],
			["教你？行呗。基本功枯燥你受得住就来。明天早上校场见。", "才不是特意教你，是正好在练嘛。"],
			["行，明天早上来校场。基本功枯燥你受得住就来呀。迟到不教。", "才不是特意教你！是正好在练。你来了多个人搭手啦。"],
			["行。明天早上来校场。你手腕要放松别太紧嘛。", "才、才不是特意教你！是正好在练。……你进步了，比刚来的时候好。"],
			["行。明天来校场。老军士的手法我教你，算传下去了啦。", "……才不是特意教你的！就是……你来了手稳了些。别动，剑穗没系好。"],
		],
			[],
			2.0
		),

		_make_branching_option_v8(
			"剑的故事",
			"你的剑有什么故事吗？",
			[
			["故事？用了十年的铁剑有什么故事啦。", "要看自己看嘛。……小心刃口。"],
			["老军士给的，用了十年。刃口卷过三次磨了三次呀。", "你对这些倒是感兴趣。坐下说嘛。"],
			["老军士从海里捞的，他说这把剑等了很久。刃口卷了三次磨了三次。", "每一道卷口都是一场仗。你来了之后没添新的啦。……才不是因为你。"],
			["这把剑守了十年城。刃口卷过三次磨了三次。你来了之后没添新的。", "才、才不是因为你！是海寇来得少了。……剑柄纹路磨平了你摸摸嘛。"],
			["剑在人在。守了十年你来了之后剑握得稳了些啦。", "……剑穗跟你的同色，才不是特意编的。剑留给城……人留给你。"],
		],
			[],
			-1.0
		),

		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"日常起居",
		"你平时的一天是怎么过的？",
		[
			["转转修墙添灯油看海。就这些啦。", "问这个干嘛。……坐吧。"],
			["早上转转白天修墙晚上添灯油。守城的人日子就这样呗。", "你来了倒多了个说话的呀。……喝不喝？"],
			["转转修墙添灯油看海。不过你来了之后看海多了个人啦。", "才不是特意等你！是正好有空。退潮了看礁石去嘛？"],
			["转转修墙添灯油。你来了之后转转多走了一趟。", "才、才不是因为在！是……想多看看。你跟着别嫌累嘛。"],
			["转转点灯煮茶。你来了之后茶多煮了一壶啦。", "……哼，不是特意多煮的！就是壶底水刚好够两杯。粥也温着。"],
		],
		[
		_make_branching_option_v8(
			"平时喝茶",
			"你每天都喝茶吗？这茶有点苦。",
			[
			["苦是苦了点但提神啦。看夜管用。", "要喝甜的自己加蜜嘛。"],
			["每天都喝。斯卡城的茶喝惯了呗。苦但看夜管用。", "你若不惯我给你少放些叶子呀。蜜在柜子里。"],
			["每天都喝。苦但看夜管用。不过今天的茶我少放了半勺啦。", "才、才不是特意为你调的！就是手顺手。你尝尝嘛。"],
			["每天都喝。你来了之后茶喝多了些。今天的加了蜜。", "才不是特意加的！罐子里剩了些。……你那杯少放了叶子啦。"],
			["你的口味我记着呢。少叶多蜜跟上次一样嘛。", "……哼，才不是特意记的！就是记性好。茶温着不多不少。"],
		],
			[],
			0.0
		),

		_make_branching_option_v8(
			"半夜磨剑",
			"昨晚听到你半夜磨剑的声音了。",
			[
			["吵着你了？……抱歉啦。下次轻点。", "守城的人夜里睡不沉嘛。……你回去睡吧。"],
			["吵着你了？下次轻点嘛。守城的人夜里都这样。", "你那屋离得近，下次我早些磨呀。"],
			["吵着你了？……不是故意磨那么晚啦。守城的人夜里都这样。", "你来了之后磨剑次数少了。……才不是因为你嘛。"],
			["……不是磨剑。是睡不着。你来了之后夜里安静了些啦。", "才、才不是因为你！是习惯了。以后不半夜磨了。"],
			["你来了之后磨剑的次数少了。夜里安静了些啦。", "……以后不半夜磨了。你在隔壁声音轻些。……茶热着。"],
		],
			[],
			0.0
		),

		],
		0.0
	))

	return _make_branching_option_v8(
		"守城岁月",
		"你一个人守了这座城，多久了？",
		[
			["十年。老军士走后剩我一个啦。", "问这个干嘛。……坐吧。"],
			["十年了。老军士走后我接着守。城墙灯塔堤坝都是他留下的呀。", "守了十年也就这样呗。……你来了倒多了个说话的。"],
			["十年。说长不长说短不短。老军士走的时候说守好这座城嘛。", "我守了十年没丢。……你来了好像没那么孤单了啦。才不是因为你！"],
			["十年。守了十年你来了之后觉得没那么久了。", "别、别得意！是多个人说话。……茶温着你那杯多放了叶子嘛。"],
			["十年。有你在的时候好像没那么长了啦。灯塔亮了十年你来了之后灯好像更亮了。", "……哼，不是你点的灯。是你来了我添油添得勤了。茶给你煮了。"],
		],
		_sub_options,
		1.0
	)

func _make_topic_us() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"你怎么看我",
		"你觉得我这个人怎么样？",
		[
			["你？……谁管你怎么样啦。哼，反正不是坏人就是了。", "……不说了。茶在那儿。"],
			["你这个人……还行呗。来得勤话也多。不过不讨厌啦。", "才不是夸你！又不是夸你。喝茶嘛。"],
			["你来了之后日子没那么单调了啦。……不是夸你，是实话呀。", "别得意。茶给你续了，温的。"],
			["你这个人……有时候看着不靠谱，但真遇到事又很可靠。", "才、才不是夸你！是说你做事还算凑合。凑合而已！"],
			["你来了之后连守城都不觉得苦了啦。……不是因为你，是……算了你自己想。", "……哼。茶温着少叶多蜜。"],
		],
		[
		_make_branching_option_v8(
			"来太勤了",
			"我是不是来得太勤了？",
			[
			["勤？还行呗。也不是每天来呀。", "……不说了。坐吧。"],
			["勤了些。不过……也不是坏事呀。城里多了个人说话嘛。", "才不是让你来的！是你自己来的啦。"],
			["勤了些。不过你来了我转转多了个人搭手。", "才不是特意让你搭手！是人手不够嘛。"],
			["勤了些。不过你来了……我不赶你。茶给你备着啦。", "才、才不是特意备的！就是顺手。……你来了就坐嘛。"],
			["勤了些。不过你来了灯塔都亮得格外亮啦。", "才不是为你！是……你来了添油添得勤。……门没锁你随时来。"],
		],
			[],
			2.0
		),

		_make_branching_option_v8(
			"我不是坏人",
			"至少我不是坏人，对吧？",
			[
			["不是坏人……在这片大陆上算稀罕啦。", "……不说了。坐吧。"],
			["不是坏人呗。你来了这么多次没添过乱呀。他们也都这么说。", "才不是我说的！是他们说的啦。"],
			["不是坏人。你来了之后城里热闹了些嘛。他们也觉得你不错。", "才不是我说的！……不过我倒觉得他们说得在理。"],
			["不是坏人。你这个人……做事还算靠谱。凑合而已啦。", "才、才不是夸你！茶温着你那杯加了蜜。"],
			["不是坏人。你是我……最珍视的人。别得意！我说的是茶的品质！", "……茶温着。粥也温着够两个人。碗在桌上。"],
		],
			[],
			1.0
		),

		],
		2.0
	))

	_sub_options.append(_make_branching_option_v8(
		"你的过去",
		"你愿意跟我说说你以前的事吗？",
		[
			["以前的事没什么好说的啦。问别的吧。", "……不说了。坐吧。"],
			["家乡在海那边被灭了。海把我冲到这儿老军士捡了我。就这些呗。", "不说这个啦。你呢你以前做什么呀？"],
			["家乡没了老军士走了。守了十年。……你来了好像不那么想以前了啦。", "才不是因为你！是多个人说话嘛。"],
			["以前……家乡没了老军士走了。现在……你来了。", "才、才不是因为你！退潮了看礁石去嘛？"],
			["以前的事……你来了之后好像不那么想了啦。你在的时候不想以前。", "……哼。茶温着你喝。门没锁嘛。"],
		],
		[
		_make_branching_option_v8(
			"家乡在哪",
			"你的家乡在哪里？",
			[
			["海那边。被灭了。不说啦。", "问完了？……坐吧。"],
			["海那边。被灭了之后海把我冲到这儿。老军士捡了我。这儿就是家了呗。", "不说这个啦。你呢你从哪来呀？"],
			["海那边。被灭了之后海把我冲到这儿。守了十年也不想了呀。", "你来了之后好像不那么想了啦。……才不是因为你！"],
			["海那边。不过……你来了之后这儿也像家了。", "才、才不是因为你！是守久了嘛。茶温着。"],
			["海那边。但那是以前了啦。现在……你在的地方就是家。", "……哼。门没锁你随时来。粥温着。"],
		],
			[],
			1.0
		),

		_make_branching_option_v8(
			"为何流浪",
			"你怎么会一个人到斯卡城来的？",
			[
			["海把我冲来的。老军士捡了我。不说啦。", "问完了？……坐吧。"],
			["海把我冲到这儿老军士捡了我。他说守好这座城我守了十年呀。", "你呢你为什么到处跑嘛？不说也行。"],
			["海把我冲到这儿老军士捡了我。哼，反正就守着呗。", "你来了之后好像不那么想以前了啦。……茶给你续了。"],
			["海把我冲来老军士捡了我。现在……你来了这儿也像家了。", "才、才不是因为你！是守久了嘛。茶温着你喝。"],
			["海把我冲来。但老军士走了之后……是你让我觉得这儿是家啦。", "……哼。灯亮着你多坐会儿。门没锁。"],
		],
			[],
			1.0
		),

		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"常来看你",
		"以后我常来看你，行吗？",
		[
			["来就来吧。城门白天开着嘛。", "别太勤啦，我事情多。……哎，路上小心。"],
			["来就来嘛。城门开着你来了就坐。茶给你备着。", "才不是特意备的！就是顺手嘛。"],
			["来就来吧。你来了转转多了个人手。", "才不是特意让你来的！是人手不够啦。茶温着你那杯多放了叶子。"],
			["来吧。你来了灯塔亮着茶温着。", "才、才不是特意为你！就是……顺手。门没锁你随时来嘛。脚步声我听得出来。"],
			["来吧。灯塔每晚亮着你来了就好啦。", "……哼，不是特意等你。就是灯添了双份油。门没锁粥温着够两个人。"],
		],
		[
		_make_branching_option_v8(
			"随时都行",
			"那我随时都可以来？",
			[
			["随时？城门白天开着嘛。别太晚要关城门呀。", "……不说了。坐吧。"],
			["随时。城门白天开着你来了茶给你倒呗。晚上别来要关城门。", "才不是不让你来！是规矩啦。"],
			["随时。灯塔亮着你来了就好。晚上也能来门不落锁呀。", "才不是特意不锁的！就是顺手嘛。"],
			["随时。灯塔每晚亮着门没锁你来了就行。", "才、才不是特意为你不锁的！就是……顺手。茶温着嘛。"],
			["随时。灯塔亮着门没锁茶温着。你来了就好啦。", "……哼，不是特意等你的。就是灯添了双份油。碗在桌上。"],
		],
			[],
			3.0
		),

		_make_branching_option_v8(
			"别太勤",
			"怕来太勤你会烦。",
			[
			["烦？还行呗。你来了也不添乱啦。", "……不说了。坐吧。"],
			["烦倒不至于呀。你来了就坐不碍事嘛。", "不过事情多的时候你别待太久。"],
			["烦？你来了转转多了个人手。不烦啦。", "才不是特意让你来的！是人手不够嘛。"],
			["不烦。你来了灯塔都亮得格外亮。", "才、才不是为你！是你来了添油添得勤。茶温着你那杯加了蜜。"],
			["不烦啦。你来了连海风都温柔了。", "……哼，不是因为你是天气暖了。门没锁你随时来。粥温着够两个人。"],
		],
			[],
			0.0
		),

		],
		0.0
	))

	return _make_branching_option_v8(
		"你我之间",
		"你好像……不太爱跟人聊天？",
		[
			["不太爱啦。守城的人没那么多话。", "茶给你倒了。坐吧嘛。"],
			["不太爱。不过你来了倒也习惯呀。", "……每次你来城里鸟都叫得欢。才不是我说的！是他们说的啦。"],
			["不太爱。但跟你说话……不烦呗。你倒是来得勤。", "才不是赶你！是说你来得勤。茶给你续了嘛。"],
			["不太爱跟别人聊。但你……不一样。你来了连海风都温柔了些啦。", "别、别得意！是天气暖了。茶温着你那杯加了蜜。"],
			["不太爱跟别人聊。但你来了话就多了啦。……不知道从什么时候开始等你来成了每天的事。", "……别笑！茶温着少叶多蜜。碗在桌上。"],
		],
		_sub_options,
		1.5
	)

func _make_topic_heart() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"你笑起来好看",
		"你笑起来的时候，礁石都不那么冷了。",
		[
			["笑？我哪有笑啦。礁石冷不冷跟我没关系。莫名其妙。", "……不说了。坐吧。"],
			["笑？礁石冷了百年我笑不笑它都冷嘛。你这话说得倒新鲜。", "……海鸥叫了我去看看呀。"],
			["礁石冷不冷你倒操心。……不过这话听着倒不讨厌啦。", "海面有船我去看看。才不是逃！是事情啦。"],
			["……你总说这些。礁石冷不冷我不知道，但你来了海风都温柔了。", "别、别得意！是天气暖了。茶温着嘛。"],
			["……你来了之后礁石好像没那么冷了啦。", "才不是因为你！是天气暖了。……贝壳搁你桌上了，退潮顺手捡的。"],
		],
		[
		_make_branching_option_v8(
			"你总说这种话",
			"我说的都是实话。",
			[
			["实话？……算了你爱说什么说什么啦。", "……不说了。坐吧。"],
			["实话……你这人嘴倒是甜呀。不过听着不讨厌。", "……海鸥叫了。喝茶嘛。"],
			["实话……你总说这些耳朵都快起茧了啦。不过……不讨厌。", "茶温着。不说啦。"],
			["……你总说这些。我哪有笑。是海风吹得眼睛痒嘛。", "别、别得意！茶给你续了。"],
			["……你说了我就信啦。不是信你，是……你说的话我记着。", "……哼。门没锁你随时来嘛。"],
		],
			[],
			2.0
		),

		_make_branching_option_v8(
			"别这么说",
			"好吧，那我不说就是了。",
			[
			["嗯。不说就不说啦。", "……不说了。坐吧。"],
			["……也不是不让你说呀。就是……算了。喝茶。", "海风大了进屋嘛。"],
			["……谁说不让你说了啦。就是别老说这些。", "喝茶。不说啦。"],
			["……我不是不让你说！就是……你说了我不知道怎么回嘛。", "别、别得意！茶温着。"],
			["……我没说不让你说。你说了我……听着啦。", "……哼。灯亮着你多坐会儿。门没锁嘛。"],
		],
			[],
			1.0
		),

		],
		3.0
	))

	_sub_options.append(_make_branching_option_v8(
		"我会回来",
		"不管走多远，我都会回来的。",
		[
			["回来？你是旅客来去自由嘛。不过这话我听着啦。", "……不说了。坐吧。"],
			["回来……老军士走的时候也这么说呀。他没回来。不过……你不一样。", "不说啦。喝茶。"],
			["回来……你若真要回来灯塔亮着。潮汐每天来灯每晚亮嘛。", "才不是特意为你亮的！本来就该亮啦。"],
			["……你每次来的脚步声我都在听。别笑！是你踩石板太重嘛。", "灯亮着你随时能回来。门没锁。……才不是特意不锁的！"],
			["灯油又添了一壶啦。你回来的时候不会黑。", "……哼，不是特意添的！就是怕不够。粥温着够两个人。路记得吧？灯亮着。"],
		],
		[
		_make_branching_option_v8(
			"灯塔等你",
			"灯塔会一直亮着等我吗？",
			[
			["灯塔一直亮着，守着就是了啦。不为谁。问这个干嘛。", "……不说了。坐吧。"],
			["灯塔一直亮着十年没灭过呀。你晚上迷路看灯就行嘛。", "才不是特意为你亮的！本来就该亮啦。"],
			["灯塔一直亮着。你来的路不会变呗。", "才不是特意为你亮的！本来就该亮。你若来灯亮着嘛。"],
			["灯每晚亮着不管你在不在。但你在的时候我添油添得格外勤啦。", "才、才不是因为你来才亮的！门没锁你来了灯就亮。"],
			["灯塔的灯今天擦过了啦。亮得能照到码头。", "……哼，才不是特意擦的！就是顺手。你回来的时候隔着海也能看到。……茶温着回来喝。"],
		],
			[],
			3.0
		),

		_make_branching_option_v8(
			"别走太久",
			"你希望我别走太久吗？",
			[
			["走多久是你的事啦。灯塔亮着你来了就行嘛。", "……不说了。坐吧。"],
			["走多久随你呀。不过灯塔亮着你来了就好。", "才不是催你！是灯亮着啦。"],
			["走多久是你的事。不过你来了茶温着嘛。", "才不是特意温的！就是顺手。……别走太久，我说的是茶会凉啦。"],
			["……你来的日子灯油添了双份。够烧到你回来。", "才、才不是特意添的！就是怕不够。……脚步声我听着。别走太久嘛。"],
			["……你走也好留也好灯都亮着啦。粥温着够两个人。", "……哼，不是特意等你的。就是灯添了双份油。路记得吧？"],
		],
			[],
			3.0
		),

		],
		3.0
	))

	_sub_options.append(_make_branching_option_v8(
		"不用一个人扛",
		"以后有我在，你不用一个人扛了。",
		[
			["扛什么扛守城是我的事啦。你别操心。", "……不说了。坐吧。"],
			["一个人扛了十年也就习惯了呗。不过你来了倒是可以坐坐呀。", "才不是需要你！是多个人说话嘛。"],
			["一个人扛了十年……你、你来了之后好像……轻了些啦。", "别得意！是多个人手。海面起雾了我去看看。"],
			["……你若真要帮忙就站我旁边。近一点嘛。", "才、才不是我需要你在旁边！是城墙窄你摔下去我还得捞你。……手给我这里滑。"],
			["……你来的脚步声我现在一耳朵就能认出来啦。门没落锁你随时能来。", "……今晚粥熬多了。碗在桌上自己盛。才不是给你熬的！就是米下多了。"],
		],
		[
		_make_branching_option_v8(
			"站你旁边",
			"那我就站在你旁边。",
			[
			["站就站啦。城墙够宽不挤嘛。", "……不说了。坐吧。"],
			["站就站。不过城墙风大穿厚些呀。", "才不是我关心你冷不冷！是打喷嚏太吵啦。"],
			["站就站。近一点呗。", "才不是我需要你在旁边！是城墙窄。……手给我这里滑嘛。"],
			["……你若真要站旁边就站近点。", "才、才不是让你站近！是风大你声音太小。……肩并着肩看海不行吗？"],
			["……你站这儿我转转的时候就不想走了啦。", "少臭美！是你走路太慢。……手伸过来暖一下。"],
		],
			[],
			3.0
		),

		_make_branching_option_v8(
			"后背交给我",
			"战场上的后背，交给我。",
			[
			["后背？你能守住自己就不错啦。", "……不说了。坐吧。"],
			["后背是命门呀。你守得住？不过这话我记着嘛。", "你剑术练得怎样了？真上战场可不一样啦。"],
			["后背交给你了。不过你剑术得再练练呗。", "别让我回头。……才不是信你！"],
			["……后背交给你了。别让我回头嘛。", "才、才不是信你！是碰巧你的位置在那里。"],
			["……后背交给你了。前路也一起走。别让我回头啦。", "……剑在手里你在身后就够了。"],
		],
			[],
			5.0
		),

		],
		3.0
	))

	return _make_branching_option_v8(
		"心意",
		"我每次来，你都特意备了茶。",
		[
			["备茶？茶本来就要喝啦。不是特意为你备的嘛。", "你来了就坐。……茶还热着。"],
			["茶？顺手多煮了一壶呗。不是特意为你，壶大倒掉浪费呀。", "你来了正好。坐吧嘛。"],
			["茶是顺手煮的。不过你来了我煮得勤了些啦。", "才不是特意！是……手顺手。别得意。茶温着。"],
			["茶是为你煮的。少叶多蜜跟上次一样嘛。", "才、才不是特意记的！就是记性好。……你来了茶也多煮了一壶。门没锁。"],
			["茶是为你煮的啦。少叶多蜜碗在桌上。粥也温着够两个人。", "……哼，才不是特意煮的！就是……你来的日子总得多煮些。门没锁。"],
		],
		_sub_options,
		2.0
	)

func _get_mod_chat_topics_v8() -> Array:
	var _topics: Array = []
	var _rel: int = SoldierUtils.get_player_relation_value_int(HERO_UID)
	var _pool: int = DialogueCustomUtils.get_mod_chat_pool_index()

	match _pool:
		0:
			# Pool A: 斯卡城近况 / 海与灯塔 / 守城岁月 / 你我之间 / 心意
			if _rel >= 0:
				_topics.append(_make_topic_city())
			if _rel >= 0:
				_topics.append(_make_topic_sea())
			if _rel >= 10:
				_topics.append(_make_topic_guard())
			if _rel >= 30:
				_topics.append(_make_topic_us())
			if _rel >= 60:
				_topics.append(_make_topic_heart())
		1:
			# Pool B: 天气与季节 / 渔港见闻 / 茶与闲话 / 剑与往事 / 灯下心事
			if _rel >= 0:
				_topics.append(_make_topic_weather())
			if _rel >= 0:
				_topics.append(_make_topic_harbor())
			if _rel >= 0:
				_topics.append(_make_topic_tea())
			if _rel >= 15:
				_topics.append(_make_topic_sword())
			if _rel >= 45:
				_topics.append(_make_topic_lantern())
		2:
			# Pool C: 城墙夜话 / 海鸥与信 / 节庆与日常 / 你眼中的我 / 未说出口
			if _rel >= 0:
				_topics.append(_make_topic_nightwall())
			if _rel >= 5:
				_topics.append(_make_topic_seagull())
			if _rel >= 0:
				_topics.append(_make_topic_festival())
			if _rel >= 30:
				_topics.append(_make_topic_mirror())
			if _rel >= 60:
				_topics.append(_make_topic_unsaid())

	_topics.append({
		"otype": OPTION_TYPE_ENUM.LEAVE,
		"oname": "告辞",
		"turn": DialogueConstants.SPEAKER_ENUM.A,
		"content": [{"clist": ["今天就到这里吧。改日再来。"]}],
		"next": {
			"step_type": STEP_TYPE_ENUM.DIALOG,
			"turn": DialogueConstants.SPEAKER_ENUM.B,
			"content": [{
				"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,
				"clist": _get_chat_followup_clist_by_relation()
			}]
		}
	})
	return _topics

func _get_mod_help_option() -> Dictionary:

	# FIX-B: 弩车进度改从 WSData 读，原 static var 已移除（不参与存档导致读档归零）
	var _quest_state: int = DialogueCustomUtils.get_mod_crossbow_quest_state()

	var _can_receive: bool = DialogueCustomUtils.mod_can_receive_crossbow()


	if _quest_state == 0:

		return _get_mod_help_option_start()

	elif _can_receive:

		return _get_mod_help_option_receive()

	else:

		return _get_mod_help_option_waiting()


# 状态0: 提出制作请求

func _get_mod_help_option_start() -> Dictionary:

	var _has_materials: bool = DialogueCustomUtils.mod_check_crossbow_materials()


	var _intro_clist: Array = [

		"[" + SoldierUtils.get_player_nickname() + "], 你有什么事需要帮忙? ...哼, 看你支支吾吾的样子, 不像是来喝茶的。",

	]

	var _agree_clist: Array

	var _reject_clist: Array


	if _has_materials:

		# 材料足够, 可以开始制作

		_intro_clist.append("床弩? 你想让我帮忙找人制作床弩? ...这不是件容易的事。不过...")

		_intro_clist.append("斯卡城确实有位老工匠会制作床弩。但他需要材料 — 30块木板、2块铜矿、2块铁矿, 还要一个二星正规军士兵来协助, 加上800德里的手工费。")

		_intro_clist.append("你都带来了? ...好吧, 既然你有心, 我就帮你去问问。十天后再来找我。")

		_agree_clist = [

			"材料我收下了。老工匠已经开始了, 十天后你来找我拿。...哼, 别催我, 这种精细活急不来, 像好茶得慢慢泡!",

		]

		_reject_clist = [

			"不想现在做? 也行。材料你先留着, 想好了再来, 海风不急。",

		]

	else:

		# 材料不足

		_intro_clist.append("床弩? 你想让我帮忙找人制作床弩? ...这不是件容易的事。")

		_intro_clist.append("斯卡城有位老工匠会制作, 但需要: 30块木板、2块铜矿、2块铁矿、一个二星正规军士兵协助, 还有800德里手工费。你凑齐了再来。")

		_agree_clist = [

			"材料不够就别来了。凑齐了再来找我, 别让我白等。",

		]

		_reject_clist = [

			"不想做? 也行。以后想做了再来, 斯卡城又不会跑。",

		]


	# "交出材料"选项: 使用custom_func在玩家点击时才扣除材料

	var _submit_option: Dictionary = {

		"otype": OPTION_TYPE_ENUM.TALK,

		"oname": "交出材料" if _has_materials else "我知道了",

		"turn": DialogueConstants.SPEAKER_ENUM.A,

		"content": [{"clist": [

			"材料都在这了, 麻烦你了。" if _has_materials else "我知道了, 我去准备材料。"

		]}],

		"next": {

			"step_type": STEP_TYPE_ENUM.DIALOG,

			"turn": DialogueConstants.SPEAKER_ENUM.B,

			"content": [

				{

					"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,

					"clist": _agree_clist

				}

			]

		}

	}


	# 只有材料足够时才挂载custom_func, 点击时扣除材料并启动任务

	if _has_materials:

		_submit_option.custom_func = {

			"func_name": "mod_submit_crossbow_quest",

		}


	var _option = {

		"otype": OPTION_TYPE_ENUM.TALK,

		"oname": "帮忙",

		"turn": DialogueConstants.SPEAKER_ENUM.B,

		"content": [

			{

				"clist": _intro_clist

			}

		],

		"next": {

			"step_type": STEP_TYPE_ENUM.OPTION,

			"option_content": DialogueConstants.DIALOGUE_NARRATOR.WHAT_ARE_MY_NEXT_STEPS,

			"option_list": [

				_submit_option,

				{

					"otype": OPTION_TYPE_ENUM.LEAVE,

					"oname": "以后再说",

					"turn": DialogueConstants.SPEAKER_ENUM.A,

					"content": [{"clist": ["我再考虑考虑。"]}],

					"next": {

						"step_type": STEP_TYPE_ENUM.DIALOG,

						"turn": DialogueConstants.SPEAKER_ENUM.B,

						"content": [

							{

								"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,

								"clist": _reject_clist

							}

						]

					}

				}

			]

		}

	}


	return _option


# 状态1, 未到10天: 告知还在制作

func _get_mod_help_option_waiting() -> Dictionary:

	# FIX-B: 同上，开始日改走 getter
	var _remaining: int = int(DialogueCustomUtils.MOD_CROSSBOW_QUEST_NEED_DAY - (WSData.system_counter - DialogueCustomUtils.get_mod_crossbow_quest_start_day()))

	if _remaining < 1:

		_remaining = 1

	var _option = {

		"otype": OPTION_TYPE_ENUM.TALK,

		"oname": "帮忙",

		"turn": DialogueConstants.SPEAKER_ENUM.B,

		"content": [

			{

				"clist": [

					"床弩还在制作中。老工匠说还需要大概" + str(_remaining) + "天。...你别急, 催也没用, 精细活急不来, 像好茶得慢慢泡!",

				]

			}

		],

		"next": {

			"step_type": STEP_TYPE_ENUM.DIALOG,

			"turn": DialogueConstants.SPEAKER_ENUM.B,

			"content": [

				{

					"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,

					"clist": [

						"过几天再来吧。不许催!",

					]

				}

			]

		}

	}

	return _option


# 状态1, 已到10天: 领取床弩兵

func _get_mod_help_option_receive() -> Dictionary:

	# 使用custom_func在玩家点击时发放床弩兵

	var _option = {

		"otype": OPTION_TYPE_ENUM.TALK,

		"oname": "帮忙",

		"turn": DialogueConstants.SPEAKER_ENUM.B,

		"content": [

			{

				"clist": [

					"床弩做好了! 老工匠的手艺果然没让我失望。...哼, 别那副表情, 这可是我帮你盯着做出来的, 像守着茶炉一样守着!",

					"给你, 拿去吧。这个床弩兵已经装备好了, 直接就能上战场。...你可别让他白白牺牲了, 我可是花了心思的!",

				]

			}

		],

		"next": {

			"step_type": STEP_TYPE_ENUM.DIALOG,

			"turn": DialogueConstants.SPEAKER_ENUM.B,

			"content": [

				{

					"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,

					"clist": [

						"去吧。...以后有什么需要帮忙的, 尽管来。反正斯卡城也闲着没事。(已获得床弩兵)",

					]

				}

			]

		},

		"custom_func": {

			"func_name": "mod_claim_crossbow_soldier",

		}

	}

	return _option


func _get_mod_flee_attack_option(_original_option: Dictionary, _is_attendant: bool) -> Dictionary:

	var _flee_clist: Array

	if _is_attendant:

		_flee_clist = [

			"昙大人已经率队撤离了! 你来晚了一步, 像潮水退去后扑了个空。",

			"昙大人预判到了你的来意, 已经先行撤退, 海风不会告诉你她去了哪里。",

			"抱歉, 昙大人不在此处。她已经离开了, 像海鸟飞过了浪尖。",

		]

	else:

		_flee_clist = [

			"你想对我动手? ...抱歉, 我不能在这里倒下。斯卡城的百姓还需要我, 像海岸还需要灯塔。",

			"兵戎相见? 不, 我还有更重要的事要做。告辞了, 海风送我上路。",

			"你的杀意我能感受到。但我今天不能与你一战, 像船避开了风暴。先走一步。",

		]


	var _option = {

		# 保持BATTLE类型, 按钮自然显示攻击图标和"进攻"文字

		"otype": OPTION_TYPE_ENUM.BATTLE,

		"oname": "进攻",

		"turn": DialogueConstants.SPEAKER_ENUM.B,

		# 点击时触发领主逃跑

		"custom_func": {

			"func_name": "handle_mod_lord_flee_from_player",

		},

		"content": [

			{

				"clist": _flee_clist

			}

		],

		# 对话结束后, 把结果类型改成LEAVE, 防止MWorldScene进入战斗场景

		"next": {

			"step_type": STEP_TYPE_ENUM.DIALOG,

			"turn": DialogueConstants.SPEAKER_ENUM.B,

			"content": [

				{

					"change_result_option_type": OPTION_TYPE_ENUM.LEAVE,

					"clist": [

						"(昙率队迅速撤离, 消失在海风与潮雾中, 踪迹全无。)",

					]

				}

			]

		}

	}

	# 保留原选项的显示条件

	if _original_option.has("custom_choose_func"):

		_option.custom_choose_func = _original_option.custom_choose_func

	return _option

func _make_topic_weather() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"季节变化",
		"你说四季在这里有什么不同？",
		[
			["春天雾大，夏天浪高……就这些，有什么好聊的。", "……茶在那边，自己倒。问完了没？"],
			["春天的海雾最烦啦，连灯塔都看不清呢。", "在城里倒不至于迷路……大概吧。又问什么。"],
			["夏、夏天海风是舒服，可日头毒得要命！", "怕晒就别正午出来乱晃啦，掉水里我可不捞你……才、才不是担心你！"],
			["秋天的海……挺温柔的，像在哄人似的。这话只说一次。", "想看就傍晚来码头，才、才不是特意等你。"],
			["冬天的海凶归凶，我倒觉得安心。", "灯塔一直亮着……就像某个赶都赶不走的人。哼，少臭美。"],
		],
		[
			_make_branching_option_v8(
				"春雾",
				"春天的雾真有那么大？",
				[
					["大得连门口都看不清，少见多怪。", "不信自己春天来试，迷路了别赖我……哼。"],
					["大得能把灯塔的光都吞了，烦死了。", "那会儿还在外面晃就贴着城墙走嘛，别怪我没提醒你。"],
					["哼，怕雾就直说！我可以让巡逻的顺路捎你一程。", "……顺路而已，别、别多想！"],
					["春雾起的时候，我会在塔上多看几眼海面。", "……该做的而已！你、你别自作多情。"],
					["雾里的灯塔，隔着白茫茫一片还能看到光。", "……就像某个人，怎么躲都会冒出来。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"冬浪",
				"冬天的浪有多凶？",
				[
					["凶到能拍碎石墩，谁问这个干嘛。", "冬天别靠海太近啦，掉下去没人捞你。"],
					["冬浪拍岸整夜不停，刚来的人肯定睡不着嘛。", "习惯就好啦……塞点棉花也行。"],
					["怕冷就直说嘛，我又不会笑你！", "……喏，手炉拿去，多出来的一个而已！"],
					["冬夜去看海，浪花溅脸上跟刀割似的。", "……你要是在……才、才不会觉得暖点，当我没说。"],
					["浪再凶也有退的时候。", "礁石一直都在……就像你赖在这赶都赶不走。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"台风天",
		"台风天你们怎么应对？",
		[
			["封港加固呗。你又帮不上忙，别出来添乱就行。", "问这么多干嘛啦，又帮不上……啧。"],
			["台风前码头忙死了啦。你要帮忙就去搬沙袋，别杵在这问东问西的。", "又来了，问个没完。"],
			["上次搬沙袋累成那样还逞能……笨蛋！回头请你喝茶，不是感谢，就是茶多了。", "……才、才不是心疼你！"],
			["台风夜我要通宵守灯塔的！才、才不是让你来陪……你要是不放心就来看看，反正灯塔也亮着。", "……来了也别乱跑。"],
			["台风过后的海面特别平静。就像你闹完脾气之后一样……咳！我什么都没说！", "……你、你别笑！"],
		],
		[
			_make_branching_option_v8(
				"灯塔的作用",
				"台风天灯塔还亮着吗？",
				[
					["当然亮着，灭了就出大事啦。", "这是规矩……关你什么事。哼。"],
					["灯塔在风暴里就是定海针嘛。", "怕风暴就盯着灯塔的光，撑得过去。"],
					["灯塔亮着，船就不会迷路。", "……人也一样，有个亮着的等着，心里踏实点。才不是说你！"],
					["我在塔上守灯时，偶尔会想城里的人在干嘛。", "……才、才没特意想你，随便想想而已！"],
					["灯塔亮着，是让迷路的船找到回家的方向。", "……你大概就是那盏灯吧——咳！当我没说，别得意！"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"风暴记忆",
				"经历过最猛的台风是什么样的？",
				[
					["淹了半条渔船街那次最大啦。", "具体问老兵去……我没空跟你啰嗦。"],
					["浪头打过城墙，三天才退呢。", "你算走运，没赶上那场面。"],
					["大台风过后满地狼藉，收拾起来要命！", "想帮忙就搭把手……算了，怕你越帮越忙啦。"],
					["最猛那次我在塔上守了两天两夜没合眼。", "……你要是在，准会念叨我休息，烦死了。"],
					["风暴再大也有过去的时候，灯塔还亮着就行。", "……只要有人在等，风浪就不算什么。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"海雾",
		"海上的雾会持续多久？",
		[
			["短则半天，长则三五天呗，看老天爷心情。", "雾大别出海啦，听不懂吗……哼。"],
			["有时候一雾就好几天，闷死人啦。", "无聊就去数码头缆绳嘛，正好缺人手。"],
			["雾天最烦了，跟瞎子摸鱼似的！", "非要跟着转就别走丢，我可不想派人找你。"],
			["雾起的时候，整座城安静得像被海吞了。", "……你在的话，就没那么静得发慌了。"],
			["海雾再浓，灯塔的光也能透过去一丝。", "……就像某个人，怎么都挡不住，总会找过来。"],
		],
		[
			_make_branching_option_v8(
				"雾中的灯塔",
				"雾里能看到灯塔吗？",
				[
					["近处能看见个光晕，远处就一团黄呗。", "雾天靠耳朵听啦，看不远……别傻站着。"],
					["雾里灯塔的光模模糊糊的，看到就安心嘛。", "海上遇雾就盯着那方向走。"],
					["雾里的灯塔不声不响地亮着。", "……你别说，有时候还挺安心的，哼。"],
					["雾再大，我也会让灯一直亮着。", "……迷路了就循着光走，我在塔上等着。"],
					["雾里的光是冷的，但我知道它照的地方是暖的。", "……就像你站的地方，我才不说第二次。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"迷雾与方向",
				"在雾里怎么辨别方向？",
				[
					["听浪声、看潮往哪边流、记礁石在哪呗。", "记不住就别乱走啦，原地等雾散。"],
					["老渔民闭着眼都能走，靠的是几十年记性嘛。", "你这种生手，雾天老实待着别动。"],
					["哼，上次你雾天乱跑差点掉沟里，还好我派人盯着你！", "……下次再乱跑我可不管——才怪。"],
					["雾里找不到方向，就找最高的地方。", "……灯塔就是最高的，你懂吧？"],
					["迷雾里最怕的不是找不到路，是找不到人。", "……你待在我看得到的地方，我就不慌。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"天气与季节",
		"今天海风似乎小了些。",
		[
			["海风哪天真正停过，今天算收敛的了。", "问完天气了？……那边的凳子没坐过，你随意。"],
			["嗯，风是小了点……你观察得倒是仔细嘛。", "别高兴太早，傍晚可能还起来呢。"],
			["哼，总算学会看天色了，不算太笨。", "……别误会，随口一说，没在夸你。"],
			["风停的时候，连灯塔都显得孤零零的……跟你说这些干嘛。", "想留下避风就留下，反正也不是第一次了。"],
			["风平浪静的时候，我反倒想起不平静的日子。", "……大概是因为，现在有人陪我看这片海了。哼，别笑。"],
		],
		_sub_options,
		0.5
	)



func _make_topic_harbor() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"渔民日常",
		"渔民们每天都几点出海？",
		[
			["天没亮就出海，太阳偏西才回来，看潮水呗。", "好奇就自己问渔民去，少来烦我。"],
			["靠天吃饭嘛，起得比鸡早睡得比狗晚。", "想体验就跟船出一次海，别吐就行。"],
			["哼，你上次跟船出海吐得脸都绿了！", "……我让人备了姜汤，不是为你，怕你弄脏船。"],
			["渔民回来时，码头上都是等着的女人孩子。", "……你要是也站那等着，倒也不算丢人。"],
			["每天看船出去又回来，日子就踏实。", "……大概我也习惯了看某个人来来去去。"],
		],
		[
			_make_branching_option_v8(
				"出海的风险",
				"出海危险吗？",
				[
					["当然危险啦，风浪又不认人。", "别以为出海好玩啊，那是拿命换钱的。"],
					["每年都有船回不来的，命嘛。", "惜命就别往危险地方凑啦。"],
					["哼，你倒是挺操心那些渔民。", "……别光顾着操心别人，自己也当心点。"],
					["出海的人最怕回来看不到岸上的灯。", "……灯塔一直亮着，你放心啦。"],
					["每次有船出海，岸上总有人惦记。", "……你每次出门我也会多看一眼海面，才、才怪。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"渔民的谚语",
				"渔民有什么行话吗？",
				[
					["翻船不说翻之类的忌讳多了去了呗。", "不懂规矩就少开口啦，免得犯讳。"],
					["渔民忌讳多嘛，吃鱼不翻面，出海不说空字。", "记住了，别在人前露怯。"],
					["哼，学了点行话就来显摆？", "……学得还挺像，不算太蠢。"],
					["渔民有句话叫潮涨潮落，人心不变。", "……我觉得这话挺好就记下了，跟你没关系。"],
					["老渔民说海再大也大不过人心。", "……心里装着人的时候，海就不算什么了。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"商船来往",
		"商船都从哪些地方来？",
		[
			["南边的东边的，远的有千里之外呢。", "好奇货物去市集看嘛，别堵着码头。"],
			["商船带来不少外面的人，鱼龙混杂的。", "买东西可以，别跟来路不明的走太近啦。"],
			["哼，你看商船两眼放光，想跑？", "……我又没拦你，别被人骗了还帮人数钱。"],
			["商船来来去去，带走斯卡城的东西，也带来外面的消息。", "……你哪天想走，我最多替你备条好船，哼。"],
			["船来船往，码头从来留不住人。", "……你倒不一样，来了就不走，真麻烦。"],
		],
		[
			_make_branching_option_v8(
				"外来的消息",
				"商船会带来什么消息？",
				[
					["战事灾情行情，什么都有啦。", "听消息去茶馆嘛，那最灵。"],
					["有时能听到远方趣事，也不算全没用呢。", "感兴趣我让人给你留几份通报。"],
					["哼，你倒是消息灵通，什么都懂一点。", "……不是夸你，就是觉得你话多。"],
					["消息里也有坏的，我一般不让你听那些。", "……不是特意瞒你，不想你瞎操心。"],
					["外面的消息再多，也不及你在我耳边说的一句废话。", "……听过就忘，我没说过。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"异域货物",
				"商船上有什么稀罕东西？",
				[
					["香料丝绸药材奇珍，应有尽有啦。", "看可以，别乱摸嘛，摔了你赔不起。"],
					["上次来了批南洋香料，味道怪得很呢。", "喜欢的话我让人留一小包……就当样品。"],
					["哼，你看那琉璃瓶子看了半天，以为我没注意？", "……买给你就是了，别眼巴巴的。"],
					["异域的东西再好，也就新鲜一阵。", "……你倒是新鲜了好一阵，也没见腻。"],
					["商船带来的再珍贵也只是物件。", "……比起那些，我更在意送东西的人会不会留下。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"渔获",
		"今天的鱼看起来很新鲜。",
		[
			["鱼汛期的鱼当然新鲜啦，少见多怪。", "想吃去市集买嘛……别在这碍事。"],
			["今天的黄花鱼还真不错，个头也大呢。", "会挑就去早市，晚了只剩挑剩的。"],
			["哼，你连鱼都不认识几样，还好意思说新鲜！", "……喏，这条我帮你挑的，别说是我挑的。"],
			["今天的鱼好，让厨房给你做份清蒸的。", "……别误会，鱼太多，不吃浪费。"],
			["你看鱼的眼神跟看什么似的，至于吗。", "……算了，你喜欢就好，明天让人给你留条最大的。"],
		],
		[
			_make_branching_option_v8(
				"挑鱼的门道",
				"怎么挑鱼才新鲜？",
				[
					["看眼、看鳃、看鳞呗，自己学着分辨。", "问我做什么啦，我又不是卖鱼的。"],
					["鱼眼要亮，鱼鳃要红，鱼身要硬实嘛。", "记住了，别被死鱼糊弄。"],
					["哼，你上次买的鱼眼睛都浑了还当好鱼！", "……以后买鱼带上我的人，省得被骗。"],
					["挑鱼跟看人一样，要细看才知道好坏。", "……你看人的眼光不行，看鱼倒还凑合。"],
					["最新鲜的鱼是刚出水的，鳞片还亮着。", "……就像有些人，总让人多看两眼，才怪。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"海边的吃食",
				"你们平时吃什么鱼？",
				[
					["什么鱼多就吃什么呗，哪有那么多讲究。", "嘴刁就自己去买啦……哼。"],
					["清蒸红烧做汤，花样也不少嘛。", "不忌口的话，厨房做什么你吃什么。"],
					["哼，你不是不吃带鱼吗，今天又夹了？", "……我让人换一道就是了，别委屈自己。"],
					["海边人吃饭简单，有你在的时候会多做两道。", "……不是特意为你，怕你吃不饱闹脾气。"],
					["吃什么不重要，跟谁一起吃才重要。", "……这话我只说一次，别得意。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"渔港见闻",
		"码头今天挺热闹的。",
		[
			["渔港哪天不热闹，鱼汛时更挤啦。", "看热闹站远点嘛，别挡着卸货……哼。"],
			["今天到的是南边商船，带了不少稀罕货呢。", "有兴趣就去看，别给我惹事就行。"],
			["哼，你一有空就往码头跑。", "……不是不让你来，别老跟渔民混一起学粗话。"],
			["码头忙的时候我帮不上什么，就站旁边看着。", "……你要是在，倒是能帮我挡挡那些献殷勤的商贩……算了，当我没说。"],
			["码头的喧嚣有时候让人觉得安心，至少日子还在过。", "……你在人群里的时候，海风都暖了几分。哼，别得意。"],
		],
		_sub_options,
		0.5
	)



func _make_topic_tea() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"茶叶",
		"这是什么茶？",
		[
			["本地海雾茶啦，涩中带甘。", "不懂茶就别装嘛，喝什么都是牛饮……茶给你倒好了。"],
			["城南山上种的，沾了海雾气，味道特别呢。", "喜欢走的时候带一包去。"],
			["哼，你上次说苦，今天又喝个没完。", "……我加了点蜜，不是为你，是这批茶涩。"],
			["好茶要配对的人喝，不然暴殄天物。", "……你勉强算个对的人，别得意。"],
			["这茶入口苦，回甘却长。", "……像有些事，刚开始不觉得好，后来才品出味。"],
		],
		[
			_make_branching_option_v8(
				"泡茶的方法",
				"泡茶有什么讲究？",
				[
					["水温茶量泡多久，都有讲究呗。", "学不会就别自己泡啦，糟蹋茶叶。"],
					["海雾茶要用刚沸的水冲，闷三息就倒出来嘛。", "记住了，泡老了发苦别怪茶。"],
					["哼，你泡的茶跟药汤似的，谁敢喝！", "……算了，我教你一遍，看仔细。"],
					["泡茶急不得，心静了茶才好。", "……你倒是让我心静不下来，烦人。"],
					["同一壶茶，自己喝和与人喝，味道不一样。", "……你泡的茶再难喝我也喝得下去，才、才怪。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"茶与心境",
				"喝茶能静心吗？",
				[
					["心静不静看个人啦，跟茶有什么关系。", "心浮气躁的话，喝什么都不管用嘛。"],
					["喝茶讲究一个慢字，慢下来自然就静了呗。", "你整天急吼吼的，该学学了。"],
					["哼，你倒是越来越会端架子了。", "……不过你喝茶时还真安静不少，难得。"],
					["茶能静心，但有些心结茶解不了。", "……你在的时候，心倒不那么乱了，奇怪。"],
					["最静的时候，是茶凉了都没人说话。", "……你在的时候不说话也不觉得静，大概习惯了。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"海边食物",
		"你们平时吃什么？",
		[
			["鱼虾贝藻，海边人就吃这些啦。", "吃不惯城里也有馆子嘛……厨房今儿做了鱼粥，多了。"],
			["鱼粥咸鱼饼海带汤，都是家常东西呢。", "不嫌弃的话，厨房给你留一份。"],
			["哼，你不是说受不了腥味吗，今天鱼粥倒喝了两碗！", "……我让人少放了鱼，不是为你，是今天鱼多。"],
			["海边的东西粗糙，比不上城里讲究。", "……不嫌弃的话以后就在我这吃，省得你到处跑。"],
			["吃什么不重要，有人在对面坐着就行。", "……你吃饭磨磨蹭蹭的，我倒不介意多坐一会儿。"],
		],
		[
			_make_branching_option_v8(
				"鱼粥的做法",
				"鱼粥怎么做？",
				[
					["米煮开花，下鱼片，姜丝去腥，就这么简单啦。", "连这个都不会就别进厨房了嘛。"],
					["鱼要先用盐腌一下，粥才不腥呢。", "记住了，别嫌麻烦，麻烦才出好味道。"],
					["哼，你上次煮的粥跟浆糊似的！", "……我让厨子给你写了步骤，照着做，别瞎来。"],
					["鱼粥要趁热喝，凉了就腥了。", "……所以你快点来吃，别让粥凉了，我又不是特意等你。"],
					["最简单的粥，要用最耐心的人来熬。", "……你大概就是那种会让粥慢慢熬好的人吧。哼，少臭美。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"海边的零食",
				"海边有什么零嘴？",
				[
					["烤鱼片海苔饼腌梅子，都是小孩子的东西啦。", "嘴馋自己去街上买嘛……柜台上有包海苔饼，随便。"],
					["码头边有卖烤鱼干的，味道还行呢。", "路过可以尝尝，别吃太多上火。"],
					["哼，你偷吃我的海苔饼以为我不知道？", "……算了，下次要吃直接说，别鬼鬼祟祟的。"],
					["海边零嘴粗糙，但你好像挺喜欢。", "……我让人多做了一份放你房里了，别说是我放的。"],
					["最简单的零嘴配一壶茶，就是一下午。", "……你要是在，一下午就这么过去了，挺好。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"日常作息",
		"你平时几点歇息？",
		[
			["该忙就忙，该歇就歇呗，没定数。", "问这个做什么……又不是你的管家。茶给你温着呢。"],
			["一般大半夜才歇，有时更晚呢。", "你也晚睡就别在我门口晃嘛，影响我做事。"],
			["哼，你又来催我早睡？", "……知道了知道了，看完这份东西就歇，别念了。"],
			["我歇得晚是习惯了，不用你操心。", "……你实在不放心就在外间看书等着，别碍事就行。"],
			["以前一个人晚睡不觉得什么，现在倒是有人惦记了。", "……你以后早些睡，别学我熬夜，伤身。笨蛋。"],
		],
		[
			_make_branching_option_v8(
				"晚上的安排",
				"晚上一般做什么？",
				[
					["忙手头的活儿、转转城墙、看看海图，事多着呢。", "没事就别来打扰啦……灯给你留着了。"],
					["有时会去灯塔坐会儿，看看夜海嘛。", "想看夜海就去东城墙，那视野好。"],
					["哼，你大半夜不睡觉跑来问我在干嘛？", "……不是嫌你烦，怕你着凉，带件披风。"],
					["晚上偶尔去码头走走，吹吹海风。", "……想一起去就跟上，别走丢。"],
					["夜晚的海很安静，安静得能听见潮汐。", "……大概身边有人，潮声也不那么空旷了。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"早起的好处",
				"你一般几点起？",
				[
					["大清早就起，雷打不动。", "睡到日上三竿就别来跟我说早起的好处啦。"],
					["早起能看到海上日出，算唯一的好处嘛。", "起得来就去码头看，值得一看。"],
					["哼，你难得起这么早，太阳打西边出来了？", "……既然起了，就一起去看日出吧，反正你都来了。"],
					["日出时海面会变颜色，很短暂，错过就没了。", "……幸好今天你在，没错过。"],
					["海上日出每天都有，有人一起看的时候最好看。", "……以后你也早起，我等你，就这一次。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"茶与闲话",
		"有空喝杯茶吗？",
		[
			["我很忙啦，没空喝茶闲聊。", "有正事就说嘛……没正事的话，茶也给你倒了。"],
			["茶倒是有，没那个闲工夫陪你磨牙呢。", "不介意站着喝，倒可以坐一会儿。"],
			["哼，你倒是自来熟，一有空就往我这钻。", "……茶都泡了，不喝就浪费了，坐吧。"],
			["今天正好新到一批茶叶，你运气不错。", "……不是特意给你留的，顺手多泡了一壶而已。"],
			["一个人的茶越喝越凉，两个人倒是正好。", "……你以后别老让我等，茶凉了不好喝。笨蛋。"],
		],
		_sub_options,
		0.5
	)



func _make_topic_sword() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"旧伤",
		"你身上的伤……是怎么来的？",
		[
			["打仗留的，大惊小怪什么嘛。", "看不得就别盯着看啦……药在桌上，顺手拿的。"],
			["大多是早年出海受的，有几道是跟海盗拼的呢。", "不碍事，都好了，别一副担心的样子。"],
			["哼，你盯着那道疤看了半天，至于吗！", "……早好了不疼了，你别皱眉头。"],
			["这道是三年前挡海盗头子那一刀留的。", "……你那时要在，我也许就不用硬扛，算你走运没赶上。"],
			["伤疤多了就不觉得疼了，倒是有人看着比我还疼。", "……你以后别再为我担惊受怕了，我皮糙肉厚的。笨蛋。"],
		],
		[
			_make_branching_option_v8(
				"最深的一道伤",
				"最严重的那次是什么时候？",
				[
					["五年前那场海战，差点没回来啦。", "别问了……不想提。茶给你续了，喝吧。"],
					["那次伤了肋骨，养了三个月才下地呢。", "怕血腥就别听，不是什么好故事。"],
					["哼，你听个故事都要红了眼眶！", "……又不是没挺过来，别这副表情，我又没倒下。"],
					["那次醒来的时候，身边一个人都没有。", "……现在不一样了，至少有人会在意我回不回来。"],
					["离危险最近的时候，我想的不是怕，是遗憾。", "……现在没什么遗憾了，大概该在的人都在。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"伤疤的意义",
				"你不觉得这些伤疤碍眼吗？",
				[
					["碍什么眼，跟勋章似的啦。", "嫌丑就别看嘛……哼。"],
					["伤疤是活下来的证明，没什么好嫌弃的呢。", "你倒是多管闲事，关心起我的疤来了。"],
					["哼，你以为我会因为几道疤就自卑？", "……你说了不难看，我就当真了，别反悔。"],
					["伤疤不碍眼，倒是有人为它皱眉让我分心。", "……你别老盯着看了，我做事呢。"],
					["每道疤都是一个故事，有悲有喜。", "……以后的故事里，希望少几道疤，多几个你在旁边。哼，少臭美。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"练剑",
		"你平时还练剑吗？",
		[
			["每天必练啦，手不能生。", "闲着就别在练武场乱晃嘛，小心伤着……水给你备着了。"],
			["大清早练半个时辰，风雨无阻呢。", "想看就站远点看，别靠太近。"],
			["哼，你每次看我练剑都一脸傻样！", "……不是不让你看，别站逆光的地方，晃眼。"],
			["练剑最烦有人打扰，但你来了就算了。", "……帮我递把毛巾，别光站着看。"],
			["剑练得再好，不如有人在旁边看着有劲。", "……你以后别缺席，我习惯了你在旁边。"],
		],
		[
			_make_branching_option_v8(
				"剑法的来历",
				"你的剑法是谁教的？",
				[
					["我父亲教的，他自己也是粗人一个啦。", "好奇就这些……没别的了。要不要喝水？那边有。"],
					["父亲说那套剑法是从一个老水手那学的嘛。", "实用就行，花架子在海上不管用。"],
					["哼，你以为我会学什么名门正派的剑法？", "……管用就行，你又不是来拜师的。"],
					["这套剑法没名字，父亲说活着回来就是好剑法。", "……你要学我可以教你几招防身，别指望我收徒弟。"],
					["剑法是死的，人是活的。", "……教你的时候我会留手，怕你磕着，别跟别人说。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"切磋",
				"能跟我比试一下吗？",
				[
					["你那三脚猫功夫？算了，别自讨没趣啦。", "练好了再来嘛……别浪费我时间。水给你倒好了。"],
					["可以，但我不会留手，自己掂量呗。", "受伤了别怪我，是你自己要来的。"],
					["哼，你那点本事还想跟我比？", "……好吧，让你三招，别得寸进尺。"],
					["你要切磋可以，别硬撑，累了就喊停。", "……我不是怕伤你，懒得给你敷药。"],
					["跟你切磋不算比试，算陪你玩。", "……别真当我在玩，我每招都收了七分力。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"往昔战役",
		"打过最险的一仗是什么？",
		[
			["海战没有不险的，每次出海迎敌都是赌命啦。", "听故事找老兵去嘛……他们讲得比我好。坐吧。"],
			["最险的是十年前那场海盗围城呢。", "那会儿整座城差点沦陷，好在挺过来了。"],
			["哼，你听了那些故事晚上还睡得着吗？", "……不吓你，那些事没什么好惦记的。"],
			["那一仗打完，我三天没合眼。", "……你要是在，大概会逼我去睡，虽然我大概也不会听。"],
			["最险的仗都挺过来了，往后没什么好怕的了。", "……除了怕某些人不知轻重往危险里凑。笨蛋。"],
		],
		[
			_make_branching_option_v8(
				"海盗围城",
				"海盗围城那次是怎么回事？",
				[
					["海盗联合了好几股势力，趁台风天偷袭啦。", "具体的不说了……反正最后赢了。凳子搬来了，坐。"],
					["那一次守了七天七夜，城墙都轰塌了一段呢。", "后来援军到了才解围，差点没守住。"],
					["哼，你要听这些做什么，又不是写话本！", "……真想听的话，改天我慢慢说给你，现在不行。"],
					["围城的时候最怕的不是海盗，是城里人心惶惶。", "……那时你要在，也许我能少操心些。"],
					["那七天我几乎没想过能赢，只是不肯认输。", "……现在想来，大概是因为还有想守住的东西和人。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"战友",
				"你有过并肩作战的战友吗？",
				[
					["有，有些走了，有些还在啦。", "问名字我也未必记得全嘛……别站门口，进来坐。"],
					["老张头、阿海、还有几个，都是过命的交情呢。", "有些退伍了，有些还在城里，想认识改天引荐。"],
					["哼，你倒是挺会套近乎！", "……他们人都不错，你认识认识也好，省得你整天赖着我。"],
					["战友就是那种不说话也懂彼此的人。", "……你以后也会变成那样的人吧，虽然现在还差得远。"],
					["最铁的战友，是那种把后背交给对方的人。", "……你大概也算一个，虽然你的后背总让我不放心。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"剑与往事",
		"你的剑看起来很旧了。",
		[
			["这把剑跟了我很多年啦，旧是旧了点，还好用。", "问这个做什么嘛……又不是要送我新的。茶在那边。"],
			["它是我守这城时父亲留给我的，比我还老呢。", "想看就看一眼，别乱碰。"],
			["哼，你倒是好眼力，一眼就看出来旧了！", "……不是嫌它旧，用久了有感情了，你不懂。"],
			["这把剑砍过的东西比你见过的都多。", "……你要是心疼我，就别让我再拔它了，虽然不太可能。"],
			["剑刃上的缺口每一个都有来历，有些我自己都记不清了。", "……但最近添的那道，是为了挡住冲你飞来的东西。哼，别得意。"],
		],
		_sub_options,
		0.5
	)



func _make_topic_lantern() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"夜巡",
		"你晚上还巡城吗？",
		[
			["城墙那边的事不能松，夜里也得转转啦。", "睡不着就在城里走走嘛……别出城门。灯给你留着了。"],
			["半夜一次，天没亮一次，雷打不动呢。", "想跟着就穿暖和点，夜里凉。"],
			["哼，你大半夜不睡觉非要跟着转？", "……行吧，跟紧点别掉队，我可不想满城找你。"],
			["夜里转的时候海面很静，静得能听到自己的脚步声。", "……你在旁边，脚步声就不是一个人的了，挺好。"],
			["转这一圈是为了让城里的人安心睡个好觉。", "……现在有人等我转完回去，这路走起来就不那么长了。"],
		],
		[
			_make_branching_option_v8(
				"夜里的海",
				"夜里的海是什么样子？",
				[
					["黑的，深的，看不见底啦。", "想看自己去城墙上望一眼嘛……别下海。小心着凉。"],
					["夜里的海像一块巨大的黑布，只有浪花是白的呢。", "看着吓人，听久了倒也习惯。"],
					["哼，你怕黑还非要看夜海？", "……牵着我的袖子吧，别掉下去了，我才不是怕你怕黑。"],
					["夜里的海虽然看不见，但能感觉到它在呼吸。", "……你在我旁边的时候，我倒觉得海没那么空了。"],
					["夜海无边，但灯塔的光划出一道边界。", "……你就像那道光，让我知道哪里是岸。哼，少臭美。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"夜巡的危险",
				"夜巡会遇到危险吗？",
				[
					["偶尔有，但不常见啦。", "怕就别大半夜乱跑嘛……哼。"],
					["有几次遇到摸上来的探子，都处理了呢。", "你不用担心，城里比你想的安全。"],
					["哼，你一听有危险就紧张成这样！", "……我又不是头一天干这个，放心，没事。"],
					["夜里转转再危险也是该做的，没什么好怕的。", "……你要是在，我会多留个心眼，不想让你看到不好的场面。"],
					["危险不可怕，可怕的是身后没人。", "……现在有人在身后了，再危险的事也不那么怕了。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"孤独",
		"你一个人……会孤单吗？",
		[
			["孤单是常态啦，习惯就好。", "你不必操心这些嘛……我自有分寸。茶温着呢。"],
			["有时候会，但我又不能撒手不管嘛。", "闲着就偶尔来坐坐呗，不用刻意。"],
			["哼，你以为我是那种因为孤单就掉眼泪的人？", "……不过你来的日子，还真不那么闲。"],
			["孤单这种东西，忙的时候不觉得，闲了就冒出来。", "……你在的时候，它冒出来的机会就少了。"],
			["灯塔一个人守着的时候最孤单，但灯必须亮着。", "……现在有人在灯下陪着，孤单也就散了。"],
		],
		[
			_make_branching_option_v8(
				"独处的时光",
				"你平时怎么打发独处的时间？",
				[
					["看海图、磨剑、发呆，随便什么啦。", "好奇就这些嘛……没什么特别的。坐吧。"],
					["有时会去灯塔坐会儿，看看海面发呆呢。", "想一起发呆可以来，不用说话。"],
					["哼，你来了以后我独处的时间都少了！", "……也不是坏事，就是不太习惯了。"],
					["独处的时候会想很多乱七八糟的事。", "……你在的时候，脑子反而清净了，奇怪。"],
					["以前独处是享受，现在独处会想你在做什么。", "……大概这就是习惯了一个人的坏处。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"习惯与改变",
				"习惯了一个人的生活，会怕改变吗？",
				[
					["改变？没什么好怕的，该来的总会来啦。", "问这个做什么嘛……又不是要给我添麻烦。坐着说。"],
					["一个人过惯了，突然多了个人不太适应呢。", "但也不是坏事，慢慢来吧。"],
					["哼，你倒是想给我添麻烦？", "……也不是不行，就是别太突然，我反应不过来。"],
					["改变这种事，怕也没用，该变的总会变。", "……你来了以后变了不少，但我不讨厌这些变化。"],
					["礁石在海里待久了也会被浪磨圆，何况是人。", "……被你磨圆了也不算坏事，至少不那么硌手了。"],
				],
				[],
				1.0
			),
		],
		1.0
	))
	_sub_options.append(_make_branching_option_v8(
		"灯塔守夜",
		"灯塔晚上也是你守吗？",
		[
			["有人轮着看，但大事我得盯着啦。", "想参观灯塔白天来嘛……晚上不行。灯给你留了。"],
			["守夜是轮班的，但风暴天我亲自守呢。", "好奇的话改天带你去塔顶看看。"],
			["哼，你一听我要守夜就一脸不高兴！", "……又不是天天守，偶尔而已，你别皱眉头。"],
			["守夜的时候最安静，整座城都睡了，只有灯还醒着。", "……你要是也在，我倒不觉得那么长了。"],
			["灯塔守的是航向，也是等待。", "……等你的时候，灯比平时亮，大概是有心事了。"],
		],
		[
			_make_branching_option_v8(
				"守夜的心情",
				"守夜的时候在想什么？",
				[
					["想手头的活儿、想海况、想明天的事啦。", "你以为我会想什么嘛，发呆罢了。坐。"],
					["有时会想海上的船，不知道它们到了没有呢。", "你要是也在，大概会想些别的，但现在只有活儿。"],
					["哼，你问这些做什么，又不是写日记！", "……偶尔会想你在做什么，就偶尔。"],
					["守夜的时候会数海面上的灯，远处的，近处的。", "……你房里的灯灭了没，我也会看一眼，别多想。"],
					["守夜想的最多的，是灯灭之前能不能等到该等的人。", "……现在等到了，灯也可以放心灭了。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"灯塔的意义",
				"灯塔对你来说意味着什么？",
				[
					["灯塔是航标啦，灭了就有船回不了家。", "就这么简单嘛……别想太多。坐近点。"],
					["灯塔是这城的眼，也是最后一道防线呢。", "它不能灭，就像城墙不能破一样。"],
					["哼，你以为我会说什么煽情的话？", "……灯塔就是灯塔，亮着就行，别追问了。"],
					["灯塔是等船回来的地方，也是等人回来的地方。", "……我现在等的人不多，就那么一个。"],
					["灯塔亮着，是因为有人需要它亮着。", "……我守着灯塔，你守着我，大概就是这样了。哼。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"灯下心事",
		"这么晚了，你还没睡？",
		[
			["灯下有心事的人多了，不差我一个啦。", "你也睡不着就坐那边嘛……别出声。茶给你倒了。"],
			["夜里风声大，睡不着罢了呗。", "你也睡不着就坐会儿，反正灯还亮着。"],
			["哼，你倒是不嫌晚，一叫就来！", "……既然来了就别走了，坐那边，别着凉。"],
			["有时夜里会想很多，想多了就睡不着了。", "……你来了倒好，至少有人说话，不用自己想东想西。"],
			["以前灯下只有影子，现在多了个人。", "……你要是不在，这灯亮不亮也没什么区别了。哼，才不是想你。"],
		],
		_sub_options,
		0.5
	)

# ==================== Pool C: 城墙夜话 / 海鸥与信 / 节庆与日常 / 你眼中的我 / 未说出口 ====================

func _make_topic_nightwall() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"夜风与火",
		"夜里巡查不冷吗？要不要生个火？",
		[
			["冷？嘁，我一个守夜的还没嫌冷呢。……火盆在那边，自己烤去。", "……问完就走吧。茶……在那儿，自己倒。哼，我又不是专门给你备的。"],
			["哼，谁像你那么娇气啦。火盆在灯塔那边，烤烤手就过了嘛。非要跟就跟上呗，摔了可别赖我。", "……不是我让你跟的哦。城墙黑，你摔了我……也嫌麻烦。"],
			["冷、冷是冷啦！……火盆在那边，自己站过去！才、才不是怕你冻着，是你挡在那儿碍事！哎呀烦死了！", "……站、站近点啦！啧，是火盆旺了而已，少、少自作多情！笨蛋。"],
			["夜里是冷……不过你来了好像没那么冷啦。火盆在那边，站过去嘛。", "……靠过来点。哼，又不是让你靠我，是怕你冻坏了麻烦。"],
			["夜里冷……你来了好像就不冷了。火盆我添了双份炭，站旁边。", "……手伸过来。唔，凉死了。下次多穿点啦，笨蛋。"],
		],
		[
			_make_branching_option_v8(
				"星空与海",
				"城墙上看星星，好像格外亮。",
				[
					["星星？城墙上没灯，看得清楚些罢了。要看自己上去。", "……少管闲事。茶自己倒。哼。"],
					["城墙上嘛，看星星是清楚些啦。非要上去就扶着墙，摔了我可不扶你。", "……不是我想让你去的哦，灯塔那边视野好。啧。"],
					["星星！……你来了之后，好像一起看的次数多了。才、才不是特意等你的！是正好在转转！", "……站、站近点啦，别掉下去！啰嗦死了。"],
					["星星啊……城墙上看得清楚。你来了正好一起看看嘛。不是特意等你的。", "……靠着墙啦，风大。哼，别误会，是怕你掉下去。"],
					["星星亮，灯塔也亮……你在旁边，夜好像没那么长啦。", "……别笑。手给我，台阶黑。唔，手好凉。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"海夜声音",
				"夜里能听到海的声音吗？",
				[
					["能啊。浪打礁石，风过城墙。守夜的人听惯了。", "……问完了？茶自己倒。哼。"],
					["能听到啦。浪声风声，海鸥偶尔叫两声。想听自己去城墙嘛。", "……不是我让你去的哦，是那儿听得清。啧。"],
					["夜里的声音？浪声风声海鸥叫，吵死了！……你来了之后好像没那么吵了。才、才不是说喜欢你来！", "……坐、坐吧！不是我让你坐的，是站着累！笨蛋。"],
					["夜里的海……你来了之后，好像不那么空啦。多个人说话而已。", "……别得意。靠着墙坐嘛，笨蛋。"],
					["……夜里的海，你在的时候浪声都温柔了些。是……潮汐小了啦。哼。", "……别笑。灯亮着，多坐会儿。唔。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"灯塔夜景",
		"灯塔晚上是什么样子？",
		[
			["灯塔晚上亮着，照得很远。给夜航的船指路呗。你要看自己上去。", "……问完就走吧。哼。"],
			["灯塔晚上亮着，照到海面上啦。想看的话，傍晚来城墙嘛。", "……不是我让你来的哦，是那时候灯塔最亮。啧。"],
			["灯塔晚上好看！光照到海面上像铺了条路……你来了正好看看。才、才不是特意让你看的！", "……是正好在转转！哼，少自作多情。"],
			["灯塔晚上亮着……你来了之后好像灯更亮啦。不是你点的！是我添油勤了嘛。", "……别得意。上去看看？台阶扫过了……顺手扫的。"],
			["灯塔晚上亮着……你来了之后，灯好像更暖了。唔，不是你点的，是……你来了，灯也亮着。", "……别笑。上去看看？灯油刚添。"],
		],
		[
			_make_branching_option_v8(
				"灯油谁添",
				"灯塔的灯油，都是你每天添的吗？",
				[
					["嗯。每天添，没断过。问这个做什么？", "……茶自己倒。不说这个啦。"],
					["每天添，没断过啦。想看就跟我上去嘛……不是我想让你去的，是正好要添油。", "啧，问这么多。"],
					["每天添，没断过！你来了之后添油多了个人说话。才、才不是因为你！是你来得勤！", "……哼，别得意！"],
					["每天添，没断过啦。你来了添油的时候多了个人说话嘛。", "……上去帮我添？笨蛋，别添多了。"],
					["每天添……你来了之后，添油的时候好像不那么枯燥啦。唔。", "……别笑。灯油刚添，亮着。你上去看看？"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"灯灭过吗",
				"灯塔有灭过吗？",
				[
					["没灭过。暴风雨也没灭过。问这个做什么？", "……哼，操心真多。茶自己倒。"],
					["没灭过啦。暴风雨的时候也亮着。担心什么嘛，大可不必。", "……不是我安慰你哦，是真没灭过。"],
					["没灭过！暴风雨也亮着！你来了之后好像灯更不会灭了……才、才不是因为你！是我添油勤了！", "……啧，别得意！"],
					["没灭过啦。暴风雨也没灭过。你来了之后灯好像更稳了嘛。", "……别得意。灯亮着，多坐会儿啦。"],
					["没灭过。有你在的时候，灯好像都不会灭……唔，不是因为你，是你来了添油添得勤。", "……别笑。灯亮着，门没锁。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"夜巡孤独",
		"一个人夜巡，不害怕吗？",
		[
			["怕？嘁，守夜的人怕什么。灯塔亮着呢。你问这个做什么？", "……哼，少管闲事。茶自己倒。"],
			["怕什么啦。夜巡习惯了。灯塔亮着，城也安静。", "……你倒是有心。坐吧，茶温着。"],
			["不怕！夜里的声音都认得。不过你来了之后夜巡好像不那么静了……才、才不是因为你！是多个人说话！", "……哼，啰嗦死了！"],
			["不怕啦。你来了之后夜巡好像想回头看看你在不在……不是担心你！是习惯。", "……别得意。茶温着啦。"],
			["不怕。你在的时候夜里好像没那么长啦……唔，不是因为你，是你来了灯也亮着。", "……别笑。手给我，台阶黑。"],
		],
		[
			_make_branching_option_v8(
				"陪你夜巡",
				"以后夜巡我陪你好不好？",
				[
					["陪我？你守得住自己就行啦。夜巡又不是闲逛。", "……哼，不说这个啦。"],
					["陪我？行吧。不过城墙黑，你跟上别摔了嘛。", "……不是我让你来的哦，是人手不够。啧。"],
					["行！你来了夜巡多个搭手的。才、才不是特意让你来的！是正好缺人！", "……别得意！靠着墙走啦！"],
					["行、行吧！你来了夜巡好像不那么长啦……不是因为你！是多个人说话嘛。", "……别得意。手给我，这里滑。笨蛋。"],
					["行。你来了夜也没那么长啦。灯塔亮着，你在旁边……唔。", "……别笑。靠着墙，风大。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"夜里早睡",
				"你夜里不睡，身体撑得住吗？",
				[
					["守夜的人睡不沉啦。灯塔要添油，城墙要看看。你操心这个做什么？", "……哼，茶自己倒。"],
					["还行吧。习惯了啦。你倒是有心。茶温着。", "……不是我说的哦，是真习惯了。"],
					["习惯了！不过你来了之后好像不那么累了……才、才不是因为你！是多个人搭手！", "……别得意！坐吧，歇会儿！"],
					["习惯了啦。你来了之后好像不那么累了嘛……不是因为你，是多个人搭手。", "……别得意。坐吧，歇会儿。"],
					["习惯了。但你在的时候好像不那么累啦……你来了茶也温着。唔，不是特意备的，是……你来的日子总得多煮些。", "……别笑。门没锁，你随时来。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"城墙夜话",
		"夜里城墙上风大吧？",
		[
			["风是大了点啦。守夜的人习惯了。不急的话坐下说。", "……茶在灶上，自己倒。哼。"],
			["风大了点啦。不过城墙上夜里风景还行，灯塔照得远。想看傍晚来嘛。", "……不是我让你来的哦，是那时候风小些。"],
			["夜里风大！不过你来了之后城墙上好像不那么冷了……才、才不是因为你！是天气暖了！", "……别得意！靠着墙坐啦！"],
			["夜里风大。不过你来了好像风也没那么大啦……不是因为你！是季节的关系嘛。", "……别得意。茶温着，你那杯加了蜜。"],
			["夜里风大。但你在的时候连风都温柔了些……唔，不是因为你，是天气暖了。", "……别笑。靠着墙，我挡风。"],
		],
		_sub_options,
		0.5
	)


func _make_topic_seagull() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"那只海鸥",
		"灯塔上那只海鸥，它常来吗？",
		[
			["常来。总在灯塔落脚，三年了。要看自己上去。", "……哼，不说这个啦。"],
			["常来啦。叫老白，来了三年了。每年春天来秋天走。比有些人靠谱多了。", "……不是说你的啦，是说旅人。啧。"],
			["老白来了三年了！每年春天来秋天走。你来了之后它好像也认识你了……才、才不是因为我！是你来得勤！", "……哼，别得意！"],
			["老白今年来得早，可能是暖了啦。你来了它也不怕生……才不是我让它不怕的嘛。", "……啧，笨蛋。"],
			["老白带了三只来了。今年你说是不是一家子。灯塔那边它们做了窝，我没赶……唔。", "……你来看看？轻点，别吓着它们。"],
		],
		[
			_make_branching_option_v8(
				"给它取名字",
				"你给它取名字了吗？",
				[
					["取了。叫老白。三年了。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["叫老白啦。来了三年，总在灯塔落脚。你对这些倒是上心嘛。", "……不是我说的哦，是顺嘴叫的。"],
					["叫老白！来了三年了。你来了之后它好像也认得你了……才、才不是我让它认的！是你来得勤！", "……哼，别得意！"],
					["叫老白！它今年带了伴来，两只了。你来了它也不怕嘛……才不是我让它不怕的。", "……是你来得勤。笨蛋，别笑。"],
					["叫老白。它今年带了三只来，一家子啦。你来看看？", "……别得意。鱼干我多晒了一条，你若喂来这边。唔。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"海鸥归途",
				"海鸥每年都回来，你不觉得它们比人靠谱？",
				[
					["比有些人靠谱啦。每年都回来，从不爽约。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["比有些人靠谱啦。每年春天来秋天走，从不爽约。", "……不是说你的啦，你来了也不算少。"],
					["比有些人靠谱！你来了之后好像也不比海鸥差……才、才不是夸你！是……还行吧。", "……哼，别得意！"],
					["比有些人靠谱啦。你来了之后好像也不比它们差嘛……才不是夸你。", "……茶温着。笨蛋，少臭美了。"],
					["海鸥每年都回来，你也是。灯塔亮着，海鸥和你就都回来了……唔。", "……别得意。鱼干多晒了一条，你一条它们一条。"],
				],
				[],
				2.0
			),
		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"海的来信",
		"老军士说贝壳是海的来信，你信吗？",
		[
			["信不信的，老军士说的啦。不过贝壳好看。要捡自己去礁石那边。", "……哼，茶自己倒。不说这个啦。"],
			["老军士说的，每个贝壳都是海的来信。我不信啦，但他说了我就记着。", "……你若捡到好看的，放着嘛。"],
			["他说每个贝壳都是海的来信！我不信……但你来了之后好像也想捡几个了。才、才不是特意捡的！是退潮顺手！", "……哼！"],
			["贝壳……你上次捡的那个我挂灯塔上了啦。才不是特意挂的！是风一吹会响嘛。", "……你若再来，带个不一样的。笨蛋。"],
			["贝壳挂在灯塔上，风一吹就响。我每天添油都能看到……唔，不是特意挂的，是……好看。", "……你来看看？"],
		],
		[
			_make_branching_option_v8(
				"捡贝壳给你",
				"我下次捡个好看的贝壳给你。",
				[
					["给我？我要你的贝壳做什么。放着吧。", "……哼，不说这个啦。"],
					["给我？为什么给我嘛。算了放着吧。你今天路上顺不顺？", "……茶给你倒啦。啧。"],
					["给、给我？……搁在窗台上吧。才、才不是我让你放的！是……放着好看！", "……海鸥别叼走了！哼。"],
					["给、给我？……贝壳我串起来挂灯塔门口了啦。才不是特意挂的！是风一吹会响嘛。", "……你若再来，带个不一样的。笨蛋。"],
					["贝壳又多了两个。你上次捡的和这次的，都挂灯塔上了，风一吹就响……唔。", "……不是特意数的，就是顺手。你听到了吗？"],
				],
				[],
				2.0
			),
			_make_branching_option_v8(
				"海写了什么",
				"如果贝壳是信，海写了什么？",
				[
					["写了什么……老军士说是问候。我不信啦。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["写了什么……老军士说是问候。我不信啦，但他信了那么久。", "……想知道的话，自己捡个贝壳看看嘛。"],
					["写了什么……你来了之后好像觉得海在写什么。才、才不是信你！是……多想了！", "……不说这个啦！喝茶！哼。"],
					["海写了什么……你来了之后好像觉得海在写你嘛。才、才不是信你！是多想了。", "……别得意。茶温着。笨蛋。"],
					["海写了什么……大概写的是你来了。唔，不是信你，是……贝壳都在灯塔上。", "……别笑。你来看看？"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"候鸟归期",
		"海鸥每年什么时候回来？",
		[
			["春天来，秋天走。三年了。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
			["春天来，秋天走啦。三年了。想看春天来嘛。", "……不是我让你来的哦，是那时候它们在。啧。"],
			["春天来，秋天走！你来了之后好像每年都数着它们回来的日子……才、才不是我数的！是顺手！", "……哼！"],
			["春天来秋天走！今年早回来了三天啦。才不是我数的嘛！是……顺手。", "……鱼干晒了两条，你一条它们一条。笨蛋。"],
			["春天来，秋天走。今年早回来了三天。你来了它们也回来了……唔，不是因为你，是暖了。", "……别笑。鱼干多晒了一条。"],
		],
		[
			_make_branching_option_v8(
				"比人准时",
				"海鸥比人准时，你说是不是？",
				[
					["比有些人准时啦。每年都回来。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["比有些人准时啦。每年都回来。你倒是不差，来得也算勤。", "……才不是夸你哦，是……还行吧。"],
					["比有些人准时！你来了之后好像也不比它们差……才、才不是夸你！", "……茶温着！哼。"],
					["比有些人准时啦。你来了之后好像也不比它们差嘛……才不是夸你。", "……茶给你续了。笨蛋，少臭美了。"],
					["海鸥每年都回来，你也是。灯塔亮着，海鸥和你就都回来了……唔。", "……别得意。鱼干多晒了一条。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"它们不回来呢",
				"如果哪天海鸥不回来了呢？",
				[
					["不回来就不回来嘛。海鸥有海鸥的去处。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["不回来……那也没办法啦。不过它们来了三年，应该还会来嘛。", "……你倒是操心。茶温着。"],
					["不回来……你来了之后好像不那么怕它们不回来了。才、才不是因为你！是多个人说话！", "……不说这个啦！喝茶！哼。"],
					["不、不回来……灯塔还亮着嘛。它们看得到就会回来。你也是。才不是我让你看灯的。", "……本来就该亮。笨蛋。"],
					["不回来？灯塔亮着它们就回来。你也是……灯亮着你随时能回来。唔。", "……门没锁。别得意。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"海鸥与信",
		"灯塔上那只海鸥，好像又来了。",
		[
			["来啦。总在灯塔落脚，三年了。你倒是观察仔细。", "……坐吧。哼。"],
			["来啦。叫老白，三年了。想看灯塔那边嘛。", "……不是我让你去的哦，是正好在转转。"],
			["老白来了三年了！你来了之后它好像也认识你了……才、才不是我让它认的！是你来得勤！", "……哼！"],
			["老白今年带了伴来，两只啦。你来了它也不怕生……才不是我让它不怕的嘛。", "……是你来得勤。笨蛋。"],
			["老白带了三只来了。今年你说是不是一家子。你来看看？", "……别得意。鱼干多晒了一条，你一条它们一条。唔。"],
		],
		_sub_options,
		0.5
	)


func _make_topic_festival() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"城里节庆",
		"斯卡城有节庆吗？",
		[
			["有啊。秋天丰收节，冬天灯节。城里的人热闹几天。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
			["有啦。秋天丰收节，冬天灯节。城里的人热闹几天。想看秋天来嘛。", "……不是我让你来的哦，是那时候热闹。"],
			["有！丰收节和灯节！你来了之后城里好像更热闹了……才、才不是因为你！是他们觉得你不错！", "……哼！"],
			["丰收节和灯节啦。你来了之后节庆好像更有意思嘛……才不是我说的！是他们说的。", "……笨蛋，别得意。"],
			["丰收节和灯节。你来了之后连节庆都暖了……唔，不是因为你，是天气好。", "……别得意。茶温着。"],
		],
		[
			_make_branching_option_v8(
				"丰收节",
				"丰收节怎么过的？",
				[
					["丰收节？城里的人摆摊卖粮，喝酒跳舞。我转一圈就回灯塔了。", "……哼，茶自己倒。不说这个啦。"],
					["丰收节城里的人热闹啦。摆摊喝酒跳舞。我转一圈就回了。想看秋天来嘛。", "……不是我让你来的哦，是那时候热闹。"],
					["丰收节城里的人热闹！你来了之后转转的时候多了个人说话。才、才不是特意让你来的！是正好你来了！", "……哼！"],
					["丰收节城里的人热闹啦！你来了之后我好像也多逛了两圈……不是因为你！是……顺便嘛。", "……别得意。茶温着。笨蛋。"],
					["丰收节城里的人热闹。你来了之后连转转都变得有意思了……唔，不是因为你，是节庆好。", "……别笑。茶温着，你那杯加了蜜。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"灯节",
				"灯节是什么样的？",
				[
					["灯节？冬天最暗的时候城里点满灯笼。灯塔也额外添油。", "……问这个做什么？茶自己倒。"],
					["灯节冬天最暗的时候城里点满灯笼啦。灯塔也额外添油。想看冬天来嘛。", "……不是我让你来的哦，是那时候好看。"],
					["灯节城里点满灯笼！你来了之后好像灯更亮了……不是你点的！是你来了我添油勤了！", "……哼，别得意！"],
					["灯节城里点满灯笼啦！你来了之后连灯塔都格外亮……才不是你点的嘛！是你来了我添油勤了。", "……别得意。茶温着。笨蛋。"],
					["灯节城里点满灯笼。你来了之后好像灯都不灭了……唔，不是你点的，是你来了灯就亮着。", "……别笑。门没锁，你随时来。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"普通一天",
		"你平时不节庆的日子怎么过？",
		[
			["转转、修墙、添灯油、看海。守城的人一天就这些。", "……问这个做什么？茶自己倒。哼。"],
			["转转、修墙、添灯油啦。守城的人日子就这样。你来了倒多了个说话的。", "……茶刚煮的，喝不喝嘛？"],
			["转转、修墙、添灯油！不过你来了之后看海的时候多了个人……才、才不是特意等你！是正好有空！", "……哼！"],
			["转转、修墙、添灯油啦。你来了之后转转多走了一趟……不是因为在！是想……多看看嘛。", "……别得意。"],
			["转转、点灯、煮茶。你来了之后茶多煮了一壶……唔，不是特意多煮的，是壶底的水刚好够两杯。", "……哼。"],
		],
		[
			_make_branching_option_v8(
				"早饭吃什么",
				"你早上一般吃什么？",
				[
					["什么有什么啦。鱼是今早船带回的，新鲜。粥也煮了。要吃自己盛。", "……哼，茶自己倒。不说这个啦。"],
					["鱼粥啦。守城的人不挑嘴。没吃的话灶上有嘛。", "……不是我让你吃的哦，是煮多了。啧。"],
					["鱼粥！你来了之后粥多煮了一碗……才、才不是特意煮的！是……米下多了！", "……别得意！碗在桌上！哼。"],
					["鱼、鱼粥啦！你来了之后早饭好像也多了个人……才不是特意煮的嘛！是你来的日子总得多煮些。", "……别得意。茶热着。笨蛋。"],
					["鱼粥。你来了之后早饭也温着……唔，不是特意煮的，是你来的日子总得多煮些。碗在桌上。", "……别笑。粥温着，够两个人。"],
				],
				[],
				0.5
			),
			_make_branching_option_v8(
				"有没有休息日",
				"你没有休息日吗？",
				[
					["休息日？守城的人没有休息日啦。灯塔每天要添油，城墙每天要看看。", "……问这个做什么？茶自己倒。哼。"],
					["没有休息日啦。守城的人天天如此。你倒是有心。茶温着。", "……不是我说的哦，是真习惯了。"],
					["没有休息日！不过你来了之后好像也有歇的时候了……才、才不是因为你！是多个人搭手！", "……别得意！坐吧！哼。"],
					["没有休息日啦。不过你来了之后转一圈回来有杯热茶等着……才不是特意备的嘛！是顺手。", "……别得意。茶温着。笨蛋。"],
					["没有休息日。但你在的时候好像也不需要休息啦……唔，不是因为你，是你来了就够了。", "……别笑。门没锁，你随时来。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"百姓送礼",
		"百姓们会给你送礼吗？",
		[
			["送啊。丰收节送鱼干送茶。我领了心意，东西让他们拿回去。", "……问这个做什么？茶自己倒。哼。"],
			["送啦。丰收节城里的人送鱼干送茶。我领了心意，东西让他们拿回去。", "……你倒是有心。坐吧，茶温着。"],
			["送！丰收节城里的人送鱼干送茶。你来了之后他们好像也往你那送了……才、才不是我说的！是他们自己送的！", "……哼！"],
			["送啦！丰收节城里的人送鱼干送茶。你来了之后他们好像也往你那送了嘛……才不是我说的！是他们自己送的。", "……别得意。茶温着。笨蛋。"],
			["送。丰收节城里的人送鱼干送茶。你来了之后他们好像也往你那送了……唔，不是我说的，是他们自己送的。", "……别得意。茶温着，你那杯加了蜜。"],
		],
		[
			_make_branching_option_v8(
				"你收什么",
				"什么礼物你会收？",
				[
					["心意领了。东西不必啦。守着就是了。", "……哼，茶自己倒。不说这个啦。"],
					["心意领了啦。东西不必。不过……你上次捡的贝壳我收了。", "……才不是我特意收的哦！是好看。"],
					["心意领了！不过你捡的贝壳我收了……才、才不是特意收的！是好看！", "……搁在窗台上了！哼。"],
					["心、心意领了啦！不过你给的东西我都收着……才不是特意收的嘛！是……顺手放着。", "……别得意。茶温着。笨蛋。"],
					["你给的东西我都收着。贝壳在灯塔上，茶叶在柜子里……唔，不是特意收的，是……你给的。", "……别笑。门没锁。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"送你什么好",
				"我想送你点什么，你想要什么？",
				[
					["送什么？守城的人不缺什么啦。你若有心，茶叶子就行。", "……哼，茶自己倒。不说这个啦。"],
					["送什么……茶叶子就行啦。你若有心，秋天商船来的时候带一包嘛。", "……才不是我想要的哦！是茶不够了。"],
					["送什么……茶叶子就行！不过你上次捡的贝壳我也收了……才、才不是特意收的！是好看！", "……搁在窗台上了！哼。"],
					["送、送什么……你给的东西我都收着啦……才不是特意收的嘛！是……你给的！", "……别得意。茶温着。笨蛋。"],
					["送什么……你来了就够了。唔，不是想要什么，是……你来了灯塔都亮了。", "……别笑。门没锁，你随时来。"],
				],
				[],
				2.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"节庆与日常",
		"斯卡城平时有什么热闹的吗？",
		[
			["热闹？守城的人不讲究这些啦。丰收节城里的人热闹几天，平时就转转修墙。", "……茶在灶上，坐吧。哼。"],
			["热闹……丰收节和灯节还算热闹啦。想看秋天来嘛。", "……不是我让你来的哦，是那时候热闹。"],
			["热闹？你来了之后好像天天都热闹了……才、才不是因为你！是……他们觉得你不错！", "……别得意！坐吧！哼。"],
			["热、热闹？你来了之后连转转都变得有意思啦……才不是因为你嘛！是……你来了我多走两圈！", "……别得意。茶温着。笨蛋。"],
			["热闹？你来了之后连灯塔都不孤单了……唔，不是因为你，是你来了灯也亮着。", "……别笑。门没锁，你随时来。"],
		],
		_sub_options,
		0.5
	)


func _make_topic_mirror() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"你觉得自己怎样",
		"你觉得自己是个什么样的人？",
		[
			["什么样的人……守城的人呗。你问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
			["什么样的人……守城的人，就这样啦。你倒是有心。茶温着。", "……才不是我说的哦，是真没想过。"],
			["什么样的人……守城的人。不过你来了之后好像也不只是守城了……哼。", "……不说这个啦！喝茶！"],
			["什、什么样的人……你来了之后好像也不只是守城的了，多了些别的事……才不是因为你啦！", "……别多想。茶温着。笨蛋。"],
			["什么样的人……你来了之后觉得自己好像不只是守城的了。是什么，你自己想……唔。", "……别得意。茶温着。"],
		],
		[
			_make_branching_option_v8(
				"太固执了",
				"我觉得你太固执了，一个人扛了十年。",
				[
					["固执就固执吧啦。守城的人不固执早塌了。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["固执……老军士也这么说过。可这城不一根筋守着早没啦。", "……你不懂。不说这个了。"],
					["固执就固执吧！不过你来了之后好像没那么固执了……才、才不是因为你！是多个人说话！", "……别得意！茶给你续了！哼。"],
					["固、固执……你说得对啦。你来了之后好像不那么硬了……才不是因为你嘛！是……有人说话！", "……别得意。茶温着。笨蛋。"],
					["固执……你来了之后觉得自己也可以不那么固执啦……唔，不是因为你，是你来了够了。", "……别笑。粥温着，够两个人。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"你很了不起",
				"我觉得你守了十年，很了不起。",
				[
					["了不起？守着就是啦。谈不上什么了不起。", "……哼，茶自己倒。不说这个啦。"],
					["了不起……你倒是头个这么说的啦。守着是本分，谈不上了不起。", "……不过你说的我记着了。"],
					["了不起……你每次来都说这话！耳朵都快起茧了。不过……不讨厌。才不是喜欢你夸我！", "……哼，别得意！茶温着。"],
					["了、了不起？你每次来都说！耳朵都起茧了啦……不过不讨厌。才不是喜欢你夸我嘛。", "……别得意。茶温着。笨蛋。"],
					["了不起……有你在的时候好像守城也没那么难了……唔，不是因为你，是你来了够了。", "……别笑。门没锁，你随时来。"],
				],
				[],
				2.0
			),
		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"别人怎么看你",
		"城里百姓怎么看你？",
		[
			["他们？觉得我严厉吧。守城的人不跟人嘻嘻哈哈。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
			["他们觉得我严厉啦。不过说我是好领……咳，说我会守城。你倒是有心。", "……才不是我说的哦，是他们说的。"],
			["他们觉得我严厉！不过你来了之后他们说我好像笑了……谁笑了！是海风吹得眼睛痒！", "……哼！"],
			["他们觉得我严厉啦！不过你来了之后他们说我最近总笑……谁、谁笑了嘛！是海风吹得眼睛痒！别信！", "……哼。"],
			["他们说我最近总笑……还不是因为你来了。唔，不是我笑的，是……海风。对，海风。", "……别得意。茶温着。"],
		],
		[
			_make_branching_option_v8(
				"他们说你笑",
				"百姓说你最近总在笑，是吗？",
				[
					["笑？我哪有笑。守城的人不笑。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["笑？我哪有笑啦。是海风吹得眼睛痒。你别听他们胡说。", "……才不是我笑的哦！是风。"],
					["笑？……也许吧。你来了之后好像笑了几次。才、才不是因为你！是……天气好！", "……别得意！茶温着！哼。"],
					["笑、笑？……你来了之后好像还真笑了几次啦！才不是因为你嘛！是……天气好！对，天气好！", "……别得意。茶给你续了。笨蛋。"],
					["笑？……你来了之后好像还真笑得多了。唔，不是因为你，是……你来了灯塔都暖了。", "……别笑。门没锁。"],
				],
				[],
				1.0
			),
			_make_branching_option_v8(
				"他们叫你什么",
				"百姓们怎么称呼你？",
				[
					["叫我昙大人。都这么叫。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["叫我昙大人啦。都这么叫。你倒是有心。茶温着。", "……才不是我说的哦，是他们叫的。"],
					["叫我昙大人！不过你来了之后他们好像也叫你了什么……才、才不是我让他们叫的！", "……哼，别得意！"],
					["叫我昙大人啦！不过你来了之后他们好像也叫你领主夫人……谁让他们乱叫的嘛！", "……我没允许！也没反对就是了。笨蛋。"],
					["叫我昙大人。他们叫你领主夫人……谁让他们这么叫的！我没允许！……也没反对就是了。", "……唔，别得意。茶温着。"],
				],
				[],
				2.0
			),
		],
		1.0
	))

	_sub_options.append(_make_branching_option_v8(
		"我想了解你",
		"我想多了解你一些。",
		[
			["了解？守城的人没什么好了解的啦。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
			["了解……你倒是有心。守城的人也就这样啦。想了解什么？", "……不说这个了。喝茶。"],
			["了解……你来了之后好像也想让你了解。才、才不是特意让你了解的！是……你来了。", "……别得意！茶温着！哼。"],
			["了、了解……你来了之后好像也不那么怕被了解啦……才不是因为你嘛！是……习惯了！", "……别得意。茶给你续了。笨蛋。"],
			["了解……你想了解什么我都说。唔，不是特意说的，是……你来了想说。", "……别笑。门没锁，你随时来。"],
		],
		[
			_make_branching_option_v8(
				"你的过去",
				"你愿意跟我说说你以前的事吗？",
				[
					["以前的事……没什么好说的啦。守城就是以前的事。问别的吧。", "……哼，茶自己倒。不说这个啦。"],
					["以前的事……家乡在海那边，被灭了。海把我冲到这儿，老军士捡了我。就这些。", "……不说这个了。你呢，你以前做什么？"],
					["以前……家乡在海那边，被灭了。海把我冲到这儿。你来了之后好像不那么想以前了……才、才不是因为你！是多个人说话！", "……哼！"],
					["以、以前……家乡没了，老军士走了。现在……你来了啦。不说这个了！退潮了去看礁石嘛？", "……才不是我让你去的哦！是退潮时好看。笨蛋。"],
					["以前的事……你来了之后好像不那么想了。你在的时候不想以前……唔。", "……别得意。茶温着。门没锁。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"你的未来",
				"你对未来有什么打算？",
				[
					["打算？守好斯卡城就是打算啦。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["打算……守好这座城啦。灯塔每晚亮着，城墙每天转转。这就是打算。", "……你呢？你有什么打算？不说也无妨嘛。"],
					["打算？守城！不过……你来了之后偶尔也会想些别的。才不说这个啦！", "……潮汐要涨了，去看看海面嘛？哼。"],
					["以、以后……守城，点灯。你若来茶给你备着……才不是特意备的嘛！是顺手！", "……你若不来，茶也煮着。笨蛋。"],
					["以后？灯塔亮着，城守着，你在。就够了。唔，不是特意说的，是……顺嘴。", "……别得意。粥温着，够两个人。碗在桌上。"],
				],
				[],
				1.0
			),
		],
		1.0
	))

	return _make_branching_option_v8(
		"你眼中的我",
		"你觉得……我了解你吗？",
		[
			["了解？你来这么几次就想了解我？守城的人没什么好了解的啦。", "……哼，茶自己倒。不说这个啦。"],
			["了解……你倒是有心。来了这么多次，也许了解一些吧。茶温着。", "……才不是我说的哦！是真……还行吧。"],
			["了解……你来了之后好像也了解了一些。才、才不是特意让你了解的！是……你来了。", "……别得意！坐吧！哼。"],
			["了、了解……你来了之后好像也不那么怕被了解啦……才不是因为你嘛！是……习惯了！", "……别得意。茶温着。笨蛋。"],
			["了解……你想了解什么我都说。唔，不是特意说的，是……你来了想说。", "……别笑。门没锁，你随时来。"],
		],
		_sub_options,
		1.5
	)


func _make_topic_unsaid() -> Dictionary:
	var _sub_options: Array = []

	_sub_options.append(_make_branching_option_v8(
		"你有没有想说的话",
		"你有没有什么想跟我说，但一直没说出口的话？",
		[
			["想说的？守城的人没什么好说的啦。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
			["想说的……没有啦。你来了就坐吧，喝茶。不说这个了。", "……才不是我不说哦！是没什么好说的。"],
			["想说的……也许有。不过……你来了之后好像也不急着说了。哼。", "……不说这个啦！喝茶！"],
			["想、想说的……也许有！不过你来了之后好像也不那么怕说了……才不是因为你啦！不说这个了！", "……别得意。茶温着。笨蛋。"],
			["想说的……你来了之后好像什么都不怕说了。唔，不是特意说的，是……你来了。", "……别笑。门没锁，你随时来。"],
		],
		[
			_make_branching_option_v8(
				"现在可以说",
				"如果你现在想说，我听着。",
				[
					["说什么……守城的人没什么好说的啦。有事坐下说。", "……哼，茶自己倒。不说这个啦。"],
					["说什么……没有啦。你来了就坐吧，喝茶。才不是不说，是没什么好说的。", "……不说这个了。"],
					["说什么……也许有！不过现在不急。你来了就好。才、才不是特意让你来的！是正好你来了！", "……别说这个啦！喝茶！哼。"],
					["说、说什么……你来了之后好像也不那么怕说了啦！不过现在不急……你来了就好。才不是因为你嘛！", "……别得意。茶温着。笨蛋。"],
					["说什么……你来了之后好像什么都不怕说了。不过现在不急……你来了就好。门没锁，你随时来。", "……唔，别笑。灯亮着。"],
				],
				[],
				2.0
			),
			_make_branching_option_v8(
				"不勉强你",
				"不勉强你说，等你想说的时候再说。",
				[
					["勉强？我有什么好勉强的啦。守城的人不藏着掖着。", "……哼，茶自己倒。不说这个啦。"],
					["勉强？没有的事啦。你来了就坐吧，喝茶。才不是不说，是没什么好说的。", "……不说这个了。"],
					["……你倒是有心。好吧，等我想说的时候再说。才、才不是特意说的！是……你来了。", "……别得意！茶温着！哼。"],
					["……你、你倒是有心！好吧，等我想说的时候再说啦。你来了就好。才不是特意让你来的嘛！", "……别得意。茶温着。笨蛋。"],
					["……你倒是有心。好吧，等我想说的时候再说。你来了就好。门没锁，你随时来。", "……唔，别笑。灯亮着。"],
				],
				[],
				2.0
			),
		],
		2.0
	))

	_sub_options.append(_make_branching_option_v8(
		"灯塔的话",
		"如果灯塔能说话，你觉得它想说什么？",
		[
			["灯塔不会说话啦。它只会亮着。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
			["灯塔……它只会亮着啦。不过老军士说，灯亮着就是它说的话。", "……你倒是好奇。坐吧。"],
			["灯塔……老军士说灯亮着就是它说的话！你来了之后好像灯更亮了……才、才不是你点的！是你来了我添油勤了！", "……哼，别得意！"],
			["灯塔……它说的大概是'我在'啦。你来了之后好像也变成它在说的话了……才不是你点的嘛！", "……别得意。茶温着。笨蛋。"],
			["灯塔……它说的大概是'我在等你'。唔，不是灯塔说的，是……我说的。算了，当我没说。", "……别笑。门没锁。"],
		],
		[
			_make_branching_option_v8(
				"灯塔在等谁",
				"灯塔在等谁呢？",
				[
					["等谁？为夜航的船指路啦。不为谁。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
					["等谁……为船，为城啦。不为谁。你倒是有心。茶温着。", "……才不是我说的哦！是老军士说的。"],
					["等谁……你说呢。灯塔每晚亮着，有些事不需要理由啦。我去添灯油了。", "……你……要不要一起去？哼。"],
					["等、等谁……你来了之后好像灯塔也不只是等船了……才不是为你嘛！是灯塔本来就该亮！", "……别得意。茶温着。笨蛋。"],
					["等谁……灯塔亮着，你来了就好。唔，不是灯塔在等，是……算了。门没锁，你随时来。", "……别笑。灯油刚添。"],
				],
				[],
				3.0
			),
			_make_branching_option_v8(
				"你想说什么",
				"如果换你来说，你想说什么？",
				[
					["说什么……守城的人没什么好说的啦。", "……哼，茶自己倒。不说这个啦。"],
					["说什么……你来了就好啦。才不是特意说的哦！是……你来了。", "……不说这个了。喝茶。"],
					["说什么……你来了之后好像也不那么怕说了！不过……现在不急。哼。", "……别说这个啦！茶温着！"],
					["说、说什么……你来了之后好像什么都不怕说了啦！不过现在不急……你来了就好。才不是因为你嘛！", "……别得意。茶温着。笨蛋。"],
					["说什么……你来了之后好像什么都不怕说了。你来了就好。门没锁，你随时来。", "……唔，别笑。灯亮着。"],
				],
				[],
				3.0
			),
		],
		2.0
	))

	_sub_options.append(_make_branching_option_v8(
		"我也有话",
		"其实我也有话想跟你说，但一直没说。",
		[
			["你有话？什么话？守城的人不爱猜啦。", "……哼，茶自己倒。不说这个啦。"],
			["你有话……那就说嘛。守城的人不藏着掖着。有话坐下说。", "……才不是我催你哦！是茶要凉了。"],
			["你有话……你来了之后好像也有话想说！那就说吧，我听着。才、才不是特意听的！是正好有空！", "……哼！"],
			["你、你有话……你来了之后我好像也想听你说……才不是特意想听的嘛！是……你来了！", "……别得意。茶温着。笨蛋。"],
			["你有话……你来了之后我好像也想听你说。唔，不是特意想听的，是……你来了，灯也亮着。门没锁。", "……别笑。我听着。"],
		],
		[
			_make_branching_option_v8(
				"以后再说",
				"等我准备好了再说吧。",
				[
					["行。你准备好了再说啦。", "……哼，茶自己倒。不说这个啦。"],
					["行。你准备好了再说嘛。我等着。……才不是特意等的哦！是正好在。", "……茶温着。"],
					["行。你准备好了再说。我等着。才、才不是特意等的！是……你来了我就在！", "……别得意！茶温着！哼。"],
					["行、行吧！你准备好了再说啦。我等着……才不是特意等的嘛！是……你来了灯也亮着！", "……别得意。门没锁。笨蛋。"],
					["行。你准备好了再说。我等着。唔，不是特意等的，是……你来了灯也亮着。门没锁。", "……别笑。我等着。"],
				],
				[],
				0.0
			),
			_make_branching_option_v8(
				"你先说",
				"你先说你的，我听着。",
				[
					["我先说？守城的人没什么好说的啦。", "……哼，茶自己倒。不说这个啦。"],
					["我先说……你来了就好啦。才不是特意说的哦！是……你来了。", "……不说这个了。喝茶。"],
					["我先说……你来了之后好像也不那么怕说了！不过……你先说。我听着。才不是特意听的！", "……是正好有空！哼。"],
					["我、我先说？……你来了之后好像什么都不怕说了啦！不过你先说。我听着……才不是特意听的嘛！是……你来了。", "……别得意。茶温着。笨蛋。"],
					["我先说……你来了之后好像什么都不怕说了。不过你先说。我听着。唔，不是特意听的，是……你来了，灯也亮着。门没锁。", "……别笑。我听着。"],
				],
				[],
				3.0
			),
		],
		3.0
	))

	return _make_branching_option_v8(
		"未说出口",
		"有些话，好像一直没说出口。",
		[
			["没说出口？守城的人有什么好说的啦。问这个做什么？", "……哼，茶自己倒。不说这个啦。"],
			["没说出口……也许有啦。不过你来了就坐吧，喝茶。不说这个了。", "……才不是我不说哦！是没什么好说的。"],
			["没说出口……你来了之后好像也不那么怕说了！不过……现在不急。哼。", "……别说这个啦！喝茶！"],
			["没、没说出口……你来了之后好像什么都不怕说了啦！不过现在不急……你来了就好。才不是因为你嘛！", "……别得意。茶温着。笨蛋。"],
			["没说出口……你来了之后好像什么都不怕说了。你来了就好。门没锁，你随时来。", "……唔，别笑。灯亮着。"],
		],
		_sub_options,
		2.0
	)
