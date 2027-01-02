# 04　源码接线、存档和界面生命周期

[回到任务书](README.md) · [成就定义](03-achievements.md) · [验收](05-acceptance.md)　｜　2027-01-03 02:35 北京时间

本文件为实施约定。路径与函数对应 [85e74f77](https://github.com/qq416423-eng/rodri-5.0-remake/tree/85e74f774168ebb28a69632adda2ec2a9e3e7591)，行号只供定位。新字段、事件、目录分工均为拟议。接手时核对目标分支的调用者、按钮文字、保存时机和异常返回。若版本已经改过，按现有结构接，交付时给出差异表。不要把整套旧工程复制回去。

## 数据流和责任

```text
玩家使用原入口 → 原业务检查并完成一次结算 → 同步记录成功事实和首次成就
                                                ↓
                       当下可见的世界状态 + 本档已记录的选择与事实
                                                ↓
                         计算一条建议、卡片进度、回访台词、标记
                                                ↓
                   玩家主动查看方法 → 定位原入口 → 玩家自行确认
```

- 成就登记增加在现有目录。给教程一个集中保管存读及进度的轻量模块，一个仅根据输入快照算建议的模块。剧情内容用表维护触发、优先级、人物、选择、恢复和文本，UI 负责显示。允许沿用项目已有组织，避免在 `MWorldScene` 里再堆一套独立大循环。
- 交易、队伍、战斗各自是结果的权威来源。结算回调只报“刚才发生了什么”。不能为了让成就进度好看而再调用一遍原业务。同一个按钮可有多个入口，落到同一业务结果只记一次。跨场景记录无需等待成就窗打开。
- **业务事实与通知分开**。钱货、兵粮或战果提交成功后，在同一同步流程、下一次可能保存或切场景之前写入本档记录。UI 未就绪仍可记。通知排队到地图安全空闲时再显示。余款、在途、已取消等显示状态每次取当前值，不能拿昨天的缓存下令。
- 失败、回滚或仅预览只影响提示，不产生成就事实。故事里主动说“我不买”可留下选择，不得写成交易。关闭教学后保留正常成就与最小取证，后续可用已有事实恢复。
- 不走周期性全局扫描。首次初始化、玩家主动开页、原事实提交、到达／离开、日结完成、权限变化时才更新相关数据。批量日结先记录必要的每趟结果，一批结束合并刷新一次。不要每帧遍历全地图、人物、货品和节点。

## 首次进入及读档顺序

| 时点 | 现有位置 | 要做到的事 |
|---|---|---|
| 新角色创建 | `gd/game/interface/CreateCharacterInterface.gd` 的 `save`，`gd/data/wsInfo/WSData.gd` 的 `init_player`，`gd/constant/CreateCharacterConstants.gd` 的 `INIT_TEAM_JSON` | 复用现有问答和初始队伍，只读实际钱粮，不增加角色类型，不假定每个人身上正好相同物品 |
| 选择新建或继续 | `tscn/game/GameRoot2.gd` 的 `_enter_world`，以及新建和读档信号 | 已完成快照恢复后按明确的新建标志初始化本档或迁移。`add_child` 会先触发世界的 `_ready`，随后才 `init`，新档还要 `GlobalSave.save_new()`。在首次保存之前写好新档标志，禁止凭“少个键”推断新档 |
| 世界就绪 | `gd/game/MWorldScene.gd` 的 `_ready`、`init`、`_sync_management_hud`，`gd/game/mw/MWorldLeftInfoArea.gd` 的 `refresh` | 成就管理器动态加载时只绑视图。玩家、地点和队伍都注册后再解析第一步。等待入场动画结束与地图可操作。禁止首帧抢暂停或覆盖已有弹窗 |
| 到达城村 | `MWorldScene.gd` 的 `_player_enter_location`、`_player_in_location`、`_player_exit_location_begin` | 城市访问继续原计数。入城页开始显示时当前地点字段可能还未更新，按实际落点确认后再算入口。原短雇队长和重要对话优先。离开后撤掉本地可成交操作 |
| 日结 | `MWorldScene.gd` 的 `_on_mw_clock_and_day_light_controller_to_day_sign`，`gd/game/mw/MWTopBox.gd` 的 `update_day` | 按各业务自己的刷新点与截止判定排序。内部日序用于去重，显示沿用相应界面日历。顶栏以计数加一显示，不能对所有业务期限再统一加一，禁止拿老成就的除百公式换算 |
| 返回标题／换档 | `WSData.gd` 的 `clear_data`、`get_save_data`、`load_save_data`，世界退出树 | 已完成事实由正式快照保存。断开旧信号、清通知、标记、按钮引用、旧场景延迟回调与未落笔报价。新档和第二个槽不能继承前一档高亮、短雇或车号 |

**时序自检。** 入口随当前可交互界面建立，开场话只认这次由「新的冒险」真正进入世界的过程。创建时自动保存的快照可能早于首次显示。立刻重读也从「玩法帮助」手查，不补播，不能只看档中 `intro` 尚未处理就再播一次。关掉或错过一句话不触发额外存档。旧档即使只有一名角色、经过零天、没打开过成就，也按旧档处理。场景重建、战后重回地图不重置。没有玩家数据就暂缓档内判断，不创建空经济世界。

## 建议的档内结构

沿用 `WSData.achievement_meta_data`，保留 `ach_unlocked`、胜场、击败领主、加入退出记录、访问集和任何未知键。只在其下新增 `onboarding_v1`。V1 指整份制作任务。下述 `schema` 只用于辨别数据结构，不能拆作多轮交付。以下字段展示含义与边界，存入普通可序列化值，不要求照抄变量名。

| 字段 | 最少内容与约束 |
|---|---|
| `schema`、`origin`、`migrated` | 本稿结构版本 2，明确 new／legacy／successor。按角色和目标结构迁移一次。遇到更高版本保留原值，降级为只读说明，不能用空模板覆盖 |
| `intro`、`mode`、`preference` | 未处理／已收起／已选择。沿用旧值，开场话已展示或被操作跳过就结束本次机会，不推断已会。适量／只看新玩法／仅我追踪／关闭，标明玩家明确选择或默认值。随意／经商／带兵仅影响排序。旧档默认不播开场 |
| `focus`、`snooze` | 单一稳定目标键、关联对象、是否手选。本日忽略和最近主动建议日。只保留有效候选与当前日期，日结后清过期项 |
| `lineage`、`current_actor` | 记录本次接续已处理的身份、前代留存荣誉集合。新角色已完成过的动作另以本人的事实标明，不重复发既有荣誉 |
| `topics`、`routes`、`seen_features` | 按稳定主题号记已介绍、我会了、真实决定和结束。另分开保存入门结束、全面静默及本人随后明确重启的选择。选过哪些路线、是否收尾、收尾时的主题范围、玩家临时请教的一项及返回模式。按 [03](03-achievements.md) 区分选择路线、询问和操作结果，不能从一次打开页面推断本人已作决定。改名不清除 |
| `last_offer`、`return_seen` | 上一次主动提示的主题、业务状态和内部日序。另记上次展示过“看近况”的有效存档时间。禁止拿更新时间作游戏进度 |
| `people` | 三个新增人物各一个首次绑定地点、见面标志与最后有依据的提法。原人物状态归原故事管理 |
| `lessons` | 每个 S 编号一条。未见、已知、跟随、等待、已作决定、已略过。另记最后选择、对象键、下一步、最后已读回执编号。变更追踪不清除其他场景 |
| `facts`、`first_receipts` | 情报两来源位、需要跨动作取证的最小记录、每项最多一条首次凭据。解锁与否唯一看同级的 `ach_unlocked`，避免两份互相覆盖 |
| `price_note` | 小穗最近一次本人主动留下的公开报价，含地点、货号、报价类型、单位、币种、当时价格和日序。只留这一次，跨城不能后台更新，玩家下次亲自问同类价格才显示差额。与情报册分开，不作 A01 凭证 |
| `standing` | 每组地点／本人／货号的未知待提量、已确认留价来源量、关联未闭单号和现场交付依据。只随仍有关联的余额或待提货存在 |
| `trips` | 每辆活动车仅保留当前趟序号、起点、已出发、目的地正成交、正常归来、召回或中断原因及对账所需差额。回程完成即折叠到收据。另只保留本角色最近两趟可对账的已结束摘要，含车、路线、货物单位、售出、余货及同一口径的费用。不可比就不报差额 |
| `orders` | 本人从布告栏接下且仍有效的悬赏号。另存本人发出的有效送粮单号、发送队、接收队、原命令身份与下达序号。替换、取消、过期或结清时清掉 |
| `recent`、`sequence` | 最近八次有意义的选择或结果，按正式业务身份去重。保留各场景最近回访摘要，不复制整份账本。递增号只在真实发起新动作时分配 |

### 几条不可破坏的存档规则

1. **第一次接触老档**。先检查外层值和每个子段类型。字段缺失逐个补，坏段只恢复该段，未知段不删，异常记一次。旧 `visited_cities` 读取能遇到数组，`gd/util/AchievementMetaDataUtils.gd` 的 `add_visited_city` 写入前需兼容原数组和字典，留住合法城市编号并去重。迁移先保全旧解锁，不能凭坏数据伪造全城。
2. **旧档只核查一次**。仅 A05、A06、A09、A11 按下表静默核证。等本档已恢复、玩家和队伍注册稳定，取首次可用快照，不等会改变世界的下一次日结。检查前状态尚未就绪应延后，核查后证据缺失则保留未知。写入本次结果和完成标记后，读回同一存档不得再从后来补齐的字段追认。实际新动作随时正常达成。
3. **只存标识**。场景节点、对话对象、闭包、报价字典引用、贴图和渲染状态不得进档。读档按地点、队伍、委托和车号重新查。对象死亡、货已取或权限消失就提供原因和替代路径。下一次确实重用业务编号时同时核对所属档与创建序号。
4. **按业务身份去重**。原生订单号、合同号、悬赏号、交易号优先。无唯一号的按“本档序号＋来源＋发起对象”附在一次真实动作上。重绘、重入和同一回调重播沿用原号。同日两笔不同买卖不能互相吞掉。已终结事件不能因为通知重放再次改变回访或累计量。
5. **保存和读回以原世界为准**。不得另造全账户总表、写入玩家个人目录的第二份进度或以引擎配置替代存档。不能用教程强制自动保存掩盖时序错误。读回旧时点保持那时的世界，不从其他槽或未来记录灌入成就。通知可以延后，读档不重弹历史奖励。


### 四项历史认定要能拿出哪笔账

先证明来源属于本角色当前存档。不采信补写的默认值、负数、未来日序、无法识别的字段版本和只在测试／预览中存在的对象。数字 0 可以是真实开局日，缺日期不得补 0。对应的业务若在目标分支改过，应证明等价来源或停止这一项追认。

| 见闻 | 从哪读、必须同时成立的条件 | 必须拒绝的例子 |
|---|---|---|
| A05 | [跑商小结](../../gd/util/EconomyTripUtils.gd#L108) 的 `trade_trip_summary`。`buy_location_code`、`sell_location_code` 均有对应地点且不同，`buy_cost`、`sell_income` 皆正，`0 ≤ start_day ≤ end_day ≤ 当前内部日序`，来自同一趟本人结算 | 缺地点、仅有名称、只有进行中账、两笔零散钱包变化。亏本本身不构成拒绝原因 |
| A06 | [原雇车成功返回前](../../gd/util/EconomySelfCaravanUtils.gd#L470) 才会在实扣后补全的记录。`player_self_caravans.list` 中键与 `caravan_id` 一致、`origin_loc` 有效、`carts` 和 `purchase_cost` 为正、`created_day` 合法且 `accounted_live` 为真，能追到原付费建车路径 | 单有 `accounted_live` 不能算。`on_day_pass` 也会给旧车补此标志。只有周转金、换领队或缺车马费也不算 |
| A09 | [短雇](../../gd/util/EconomyHireUtils.gd#L113) 中仍有效的本人原约。`id`、`soldier_uid`、`count_at_sign`、`start_day`、`expire_day` 合法，实际队员的 `econ_hire_id`、兵种与签约人数吻合。旧约按原版确认已付的 `deposit_total` 为正。新版按 [v2 签约](../../gd/util/EconomyStage4MercenaryUtils.gd#L378) 验 `contract_version=2`、正 `sign_fee_total` 和 `member_uids` 与队员 `econ_hire_member_uid` 逐一对应 | 已结清、缺员无法核实、仅有报价、混用两版金额、重复队员、只剩买断成员均不追认。正常签约时已达成者不因后来减员失去荣誉 |
| A11 | [原任命](../../gd/util/DialogueCustomUtils.gd#L2745) 的本人英雄 `is_appointed_leader` 成立，`appointed_team_code` 对应现存本方分队 `json.uid`，该队 `appointed_leader_uid` 指回此英雄，主队名册已没有该人 | 注册尚未完成时先等，完成后只有残留名牌、队号被复用、主队也有同一人或所属不明均拒绝 |

若存在按前一稿实现的结构 1，原样保留解锁、选择、收据、已绑定人物和未知字段。旧「仅追踪」映射为「仅我追踪」，明确关闭或原“自行探索”保持安静。保留已经核查的 A05，仅对尚未查过的三项各核一次。写回结果之前不置迁移完成。重复加载已写回的结构 2 不重新播报。**没有任何旧教学字段也能加载。**

### 玩家为什么会在这个时刻看到它

| 顺序 | 处理规则 |
|---|---|
| 1　恢复 | 原始读取先保住本档玩家和成就，再识别接续、明确新建或普通续玩。已存模式优先。普通旧档无设置时默认只看新玩法，旧 15/15 默认仅我追踪。接续档优先沿用明确偏好，无偏好则仅我追踪并提供手动起步。没有跨档推断 |
| 2　记事实 | 每次成功仍按真实结果登记。主动拒绝只写决定，阅读只写看过。见过、做过、说自己会、已有徽章分开。已收尾不屏蔽正式任务或成就 |
| 3　确认能否显示 | 结算、遇敌、强制剧情、签约和已有弹窗先完成。原警告不受教学开关控制。关闭时无跟随，手动请求需明确同意切换。仅我追踪只更新手选项。全面静默时只响应手查。仅入门结束的角色仍按原模式判断独立的新选择 |
| 4　筛选 | 先按 [03 的规则](03-achievements.md) 排除再排序。对照 [08](08-feature-catalog.md)，只有 [07](07-feature-learning.md) 所述「旧入口」类中确有陌生替代做法、需求和可行入口的动作，才参加额外推荐。其余在原决定前、结果处或主动查询时解释，只讲本次业务。S、H、D 多处涉及同一动作时共用记录，不按章节判定熟练 |
| 5　控频 | 开场话、陌生做法、久别提醒和重复失败的额外邀请共用当日一个主动位。真正展示才消耗。过日不产生新理由。手动求助、本人点选的跟随和正常预警、后果、回执不占名额，不夹带新推介 |
| 6　失败 | 第一次就给原原因和能做的一步。「玩法帮助」从一开始就能问。只在本次交互内存地点、业务对象、动作、失败原因、真实尝试号、次数和是否已邀请。连续两次独立且同因的正式失败，才允许额外邀请一次「指给我看」。重绘、重复回调和无动作点击不计。受模式与总上限约束，失效按 [01](01-experience.md#提示出现和退出)，不存档，不另弹窗 |

**久别回归**　在恢复本槽且还未覆盖摘要时读 [GlobalSave](../../gd/global/GlobalSave.gd) 的 `save_summary_dic[current_save_code].update_time`。用 [CommonUtils.get_system_timestamp](../../gd/util/CommonUtils.gd#L418) 同单位毫秒相减。有效间隔至少 `604800000`，且此前未针对该时间提示过，才具备一次“看近况”的资格。已占用推荐位或有更紧急事项就让位。时间缺失、异常、不可信、导入重建无法判定或时钟倒退一律只给手动入口。摘要只读**当前**可见的状态，不倒推离线损益，不改 `system_counter` 或触发结算。

### 接续档要换人

- [经营谢幕](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2126) 的「另存接续档」经 [GlobalSave.save_economy_successor](../../gd/global/GlobalSave.gd#L75) 创建世界副本。[build_legacy_successor_world_copy](../../gd/util/EconomyStage6StateFinanceWarUtils.gd#L1577) 会重置部分财产并保留地方变化。不能假设快照中的成就、历史小结、车或合同都已清空。
- **创建时**只改待写副本中的教学记录。新身份清除旧目标、人物私交、私价、车单引用、决定、提示、收据、个人经验和收尾状态。可继承玩家明确的显示偏好，不能继承一条正在追踪的军令。原存档和当前角色保持原样。失败回原界面，不落半份记录。
- **首次读既有接续档**时，查 `economy_data[EconomyMarketBgConstants.DATA_KEY].legacy_predecessor` 的 `branched_day` 等有效来源，优先于普通旧档判断。不能凭“后来人”、开局钱数或时间相近认人。来源不清的旧记录不用于回填、私人回话或自动导航。接续识别只处理一次，随后保存的新行动再次读档仍在。二次接续用新的分支身份，即便同一天也不能通用。
- **留荣誉，换经历**。原机制保留的徽章照常计数，标明「前代留存」。前代 12/12 不触发本角色的自动收尾，旧徽章不代替本人行动。新角色完成同一件事可写自己的经历，不弹第二枚。原合同、财产、人物和世界的继承逻辑不由教学系统改写。

### 人物怎样知道上次发生的事

[09 的演出](09-threads.md)使用上面的同一份数据。先查**这是谁的事，谁亲眼见过，人此刻在哪儿**。再选一句能接住它的话。没有可用的原地入口或人物，就保留原玩法和本人能查的结果。严禁为了演成对话提高可见范围。

| 时刻 | 允许留下的最小记录 | 不能顺手做的事 |
|---|---|---|
| 玩家只看了一眼旧票 | S01 记看过开头，足以阻止换村重复开场 | 不绑定地点、不认熟人、不追踪、不代选职业。没开过对白只见「问路」，连见过开头也不算 |
| 明确请人帮忙 | `people` 写本人与角色、初次所在地点、见面方式。小穗按 S01 接下路单，另外两人按首次当面请教。已有地点不改 | 不能用当前地图位置重新安放人物。城市失陷、人不在或原界面暂不可用，给「自己查」 |
| 他当面帮忙写下过，或玩家给他看了 | `lessons[S]` 留一个可继续的小故事。保存人物、物件状态、本人、原地点、当时日序、当时选法、原业务键和当时确实看见的几项值。旧话用句子编号和当时参数，不能回头套今日数字 | 只给看价签就不记余额。出示一笔不等于能看全部账。不得为表现物件在世界里增减一文钱、一只碗 |
| 人走后事实变了 | 原业务照常结算。只用可信的同单、同车同趟、同次交接或同批修理证据更新待核的结果摘要。公开消息和本人私账分开 | 后台换日不替 NPC 读账，不使本人自动到场。无法证明因果时只说地方现状 |
| 再次当面或本人手查 | 先查人、权限、地点和证据。主动当面点开且实际显示后才记这句已说。异地只读当时旧话并标日期，当下状态用本人的原单 | 重绘、被打断、填充模板、读档、成就解锁和定位不消耗当面回访。不把旧话当新的消息通知 |

**同一人物不会攒一串待播对白。** 每个 S 只保留最近一件明确请教过、可相认的小事。玩家没有主动换一笔，普通买卖不能冲掉先前给人看过的纸。换了题，用最近一次有证据的印象接续。已读标识用「本角色、人物、场景、原业务键、所见结局」去重。已读可手查，未播不倒计时。不依靠 `recent` 恰好还留着某条旧账。D39 失约后又履约这类跨两次行动的例外，在同一条里保留先前经本人出示的失约摘要，另记后一次不同合约的有效结果。两次任选一条缺失就只讲这一次。无业务编号的“只问价”只比本人保留的同口径 `price_note`。旧结构缺字段时保持未知。接续换人清掉包括纸、钱、碗在内的私人痕迹。

**同一件事只让最了解它的人开口。** 先走原危机和原剧情，再办玩家的操作。原界面能说清就用原话。另有当面回访只在玩家主动找那个人时出现。操作帮助可以跟着原控件走，人物不跟。以下是落地时容易误接的地方。

- [原见闻按地点取话](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L1075)，[市集原「细听」](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1187)在展开时会写入 `mark_told(..., "player", "market_ribbon")`。保留原操作。教学预览、滚动经过、换页恢复不写这条，也不得为探测条件创建[会记录拜访的织户对话](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L1165)。
- [普通城镇行商也会用 alan 的头像类型](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L1150)。德拉的 `dela_hint_canopy` 是当地一条线索，不能代替与阿岚当面谈过合作。翼村的 `apprentice` 也可能是老木匠说话。姓名、出场与关系以正式角色、地点和对白条件为准。判断谁知道，先核有无公开记录、`known_by`、实到证明或本人曾出示的那一笔。未知就不借人名说话。
- [原事实与讲述记录](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L30)各有上限，当前为 24 和 40。[车场事实编号](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L648)只带日序。日期相同不能认作同一张单，原记录被淘汰也不算故事重新开始。没有确凿连接时，宁可只保留“那天交了料”“今天车修好了”两条分别带日期的事实。不要扩大原记录上限来掩盖串单。
- [原合交和独交](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1253)可能立即成交。[阿岚再会](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L1201)读近期结果，[亲自作答](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L1248)才会改伙伴倾向。故事链接只引到安全位置，旧账和回忆不能重放原按钮。
- [广场选人](../../gd/game/interface/soldier/RecruitInterface.gd#L54)改变待招名单。[有变化时关窗](../../gd/game/interface/soldier/RecruitInterface.gd#L65)可能出现确认框，[选确认也会走保存](../../gd/game/interface/soldier/RecruitInterface.gd#L137)。只在实际付款入队后更新碗和 A08，放弃和扣款失败都不算。把此处的保存与整局存档分开说明。

## 接入点逐条对照

除特别标注外，表中路径相对 `gd/`。同一行先找到可点入口，再查真正执行的位置。列出的业务函数用于**挂接结果**。展示“方法”时不得调用执行函数。

| 目标 | 当前正常调用链或定位点 | 接手时应拿到的结果 |
|---|---|---|
| S00、S01 | `game/interface/ws/LocationEnterInterface.gd` 的布告栏入口 → `game/interface/ws/EconomyBountyBoardInterface.gd` 的入口、页签、`_build_market_guide_strip` 和 `_show_local_management` | 人物条普通城村都能打开，原默认页仍为悬赏。只有市场真实可用才出现购买、卖货和发车定位。斯卡的岛内采购按原例外处理 |
| A01 | `game/dialogue/TempDialogue.gd` 的村民、`game/dialogue/MerchantConvoyDialogue.gd` 的商队 → `game/interface/DialogueOptionInterface.gd` 的 `_choose` → `util/MarketDialogueMenu.gd`、`util/DialogueCustomUtils.gd` 的 `_econ_intel_ask_convoy_text` 与 `_econ_intel_ask_villager_text` | 两种消息给出非空结构化结果且该次玩家请求的正文实际呈现，再记来源。`util/EconomyIntelUtils.gd` 的 `add_intel` 有覆盖和保护逻辑，不能比较列表长度，不能从字符串生成次数判断。方向条目允许 `price = -1` |
| A02、A03 | `util/MarketDialogueMenu.gd` 的 `_bulk_detail` → `_bulk_confirm` → `_bulk_execute`。`util/EconomyLocalPurchaseUtils.gd` 的 `preview`、`place`、`collect`、`cancel`、`settle_day`。`util/EconomyStage2MarketUtils.gd` 的 `pickup_standing_bid_goods` | 现买看 `one/four/spot` 及 `ok/paid/filled/taken` 和入包差额。留价看 `small/standard/express` 的单号，区分 `held/refund` 和货物交接。只有玩家主动的 `bulk_collect` 提走有依据的留价实物才算 A03 |
| A04 | 布告栏快速直卖和原对话最后走 `MarketDialogueMenu.sell_quote` → `util/EconomyLocalDirectTradeUtils.gd` 的 `commit_direct_sell` | 本人 `sync_ws_player` 为真、非内部、当地点和包内数量通过、真实扣货到账、成功更新原流水号。用地点＋原流水号去重。车队内部交付不用这项 |
| A05 | `game/interface/ws/GoodsExchangeInterface.gd` 的 `_save` → `util/EconomyTripUtils.gd` 的 `on_trade_saved` → `MWorldScene._player_exit_location_begin` → `on_player_leave_location`、`settle_trip_if_needed` | 只在正式离开产生新小结时记，读 `buy_location_code`、`sell_location_code` 及原金额字段。保留 `EconomyTrade2Utils.on_trip_settled` 的原返点与反馈，不主动调用第二次 |
| A06 | `MarketDialogueMenu` 的 `_self_caravan_page`、`_hire_self_caravan`、`_contract_page`、`_sign_contract` → `util/EconomySelfCaravanUtils.gd` 的 `create_hired_caravan_from_ws` | 两种签车都要核对创建、实扣、原点和登记。底层 `create_hired_caravan` 可以只操作模拟状态，扣款失败还有回滚，不能提前解锁。只读报价不能消耗 next_id |
| A07 | 同文件 `on_day_pass`、`_step_live_caravan`、`_at_waypoint`、`_finish_backhaul`、`finish_encounter`、`recall_all_caravans_to_ws`、`_collect_caravan` | 记录真正装车、去程交付、实际返程到达和结回四件事。雇员车和英雄车按各自到达条件。后两件可能隔好几天。监测同车同趟，不用状态名或成功次数单独判定 |
| A08 | `game/MWorldScene.gd` 的广场分派 → `game/interface/soldier/RecruitInterface.gd` 的 `_on_save_button_pressed`。另一路 `MarketDialogueMenu._commit_village_recruit` → `util/EconomySquadSupplyUtils.gd` 的 `recruit_from_village_pool_to_ws` | 普通保存扣款、实加、招募列表和人口更新后记。村池看实际 `recruited/spent` 和新增成员。军械场、私卫和其他 `add_soldier` 来源排除，不对普通兵模板 UID 当成唯一实例 |
| A09 | `game/dialogue/MercenaryCommonDialogue.gd` → `DialogueCustomUtils.econ_hire_do_short_hire` → `util/EconomyHireUtils.gd` 的 `sign_at_tavern`，分流 `hire` 或 `util/EconomyStage4MercenaryUtils.gd` 的 `hire_v2` | 复用同一份报价，抓新合同号、实际定钱和入队人数。成功签约的正式路径完成后只报一次。原临期对话 `_econ_maybe_show_captain_talk` 先于教学 |
| A10 | `util/EconomyBountyUtils.gd` 的 `accept_bounty` → `game/BattleScene.gd` 的 `_goto_battle_end` → 回世界 `game/MWorldScene.gd` 调用 `on_player_battle_victory` → `_complete_bounty` | 接取时记录本人主动选择的悬赏号，按原敌队、悬赏身份、付款和状态完成确认。排除 `is_join_quest` 等非手动接榜来源。原战斗胜场另走 `AchievementMetaDataUtils.plus_battle_win_count`，不可因悬赏再加一次。保留预览和特殊对决的胜场排除 |
| A11 | `MWorldScene._open_squad_roster` → `_appoint_from_map` 及其他原对话入口 → `DialogueCustomUtils._do_appoint_hero` | 任命确实返回成功，`appointed_team_code` 与 `appointed_leader_uid` 能对上，节点和英雄都已正确登记。若原场景注册延后，用同一次创建的待核凭据等注册完成。随行兵的数量另取实际结果 |
| A12 | `MWorldScene._mod_moyan_confirm` → `game/soldier/MWTeamVillager.gd` 的 `diagnose_field_order`、`issue_field_order`、`_field_step` 的 `supply` 分支 → `FoodUtils.take_squad_rations` 及双方重建 | 下令时绑定来源为玩家主动、两队 UID 和命令号。到达并写回双方粮值和明细后验证正数转移。自动调度也可能走同一执行函数，仅凭 `action == supply` 不够。用原粮值精度比对，不能用浮点字面相等或按日推断 |
| S05、S09 | `util/EconomyMoyanCommandUtils.gd` 的 `sync_moyan_unlock_from_ws`、`handle_map_tap_in_command_mode`，商队的 `can_take_over_here`、`assign_hero_uid_to_caravan`、`nearby_escort_power`、`finish_encounter` | 保留墨言 `mod_hero_0002` 在队或 `ARRIVED/CHATTING` 等已有解锁逻辑和已有状态。教学只读已有权限，不擅改出勤。已接管、被护送、真在附近和遇袭结果分开。敌队与路线关联必须来自原事件 |
| S03–S05 | `game/mwBuild/specialBuild/SpecialBuildInterface.gd`、`util/EconomyCrystalRiverStoryUtils.gd` 的 `get_story_readonly`、`get_location_live_story`、`get_weaver_npc_dialogue_template`、`get_alan_reunion_brief`、`record_alan_reunion_choice` | 只在地点和入口成立时显示角色。查看指路不调用会推进剧情的模板，不算一次织户访问，不记一次阿岚选择，不改竞争结果 |

### 两条最容易做成假进度的链

**柜上货**。原 `pickup_ready` 按地点、买方和货号合并。建议记录各次入柜的可归因数量，标明本人留价、其他或未知。下单立即撮合也要捕获，不能等次日日结才建关联。按同组先入先出消费教学凭据，先封存旧档的未知存量，真实提货后以本次实际领取量抵扣。撤单和到期只结束未交付部分。若待提量与历史对不上，优先保守归未知并保留有效游戏库存，绝不改正账。例，原有未知 2 件，新增可核留价 3 件，若先提 2 件就只消耗未知部分。一次全提 5 件才有 3 件可认。原界面不支持分批取时，分次仅作为底层限量测试。

**一辆车的一趟**。车号下的本趟序号在真正装货出发时递增。记录起点、目的地、策略、出发时周转款和当时已付费用。去程成交用本趟目的地交货回执更新。实际返回原地且未走召回、中断收回、空回例外才确认合格。若原车下一天自动再跑，上一趟必须已封存。`total_profit` 在这段代码中会累加销售回款，`compute_caravan_net_profit` 还会写车字段，展示只能用副本并注明口径。展示净现金要以真实交出、收回和其他资金变动核对。货没有变现就单列。


## 界面怎样接，不抢原有交互

### 一个入口跟着当前页面走

先对照[在哪里学](01-experience.md#玩家从哪里学)和[原界面实测](06-baseline.md#标题和地图上的帮助)。下面是接入方案。现有代码没有这套直达入口。

| 落点 | 实现边界 | 验证时故意做的事 |
|---|---|---|
| 标题与创角 | [标题列表](../../tscn/game/StartInterface.tscn#L895)与[按钮初始化](../../gd/game/StartInterface.gd#L204)同查。新按钮在原列排版，保持标题切页、焦点、禁用与返回逻辑。创角页独立接本步 | 无存档、已有存档、名字编辑中、末题未确认。开关帮助不新建、不中断输入、不切换答案 |
| 普通地图 | 参照[右上原菜单](../../tscn/game/MWorldScene.tscn#L2217)和[停用与恢复](../../gd/game/MWorldScene.gd#L3550)。同组显隐、禁用和输入拦截都要接。地图可控时显示文字。查看时能安全问就只讲查看，军师点选等独占操作不抢输入 | 移动中打开，手动暂停后打开，再试菜单、查看、选目标、遭遇、读档。开场短句区域不能挡住地名或拖图。当事人撤销后不复现 |
| 城村和原操作页 | [城内显隐](../../gd/game/MWorldScene.gd#L1914)有自己的规则。独立操作页接手入口，原详情在同一页内更新所选对象，关闭后归还。不能根据某个父节点的 `visible` 就断定按钮没被遮住 | 同名两件货、两个英雄、同线两辆车。保留滚动、未提交列表、当前单价和选中项。再试原确认框、满追踪和来源被释放 |
| 原操作手册与成就 | 抽出共用说明，单独按当前页面读取。[设置打开](../../gd/game/SettingsInterface.gd#L31)会选第一项，退出会保存配置。[原成就按钮](../../gd/global/AchievementManager.gd#L161)打开的[成就页刷新](../../gd/game/interface/AchievementInterface.gd#L176)会检查解锁。新增帮助不得模拟这两次点击，原按钮继续走原逻辑 | 对照进入前后设置写入次数、存档次数、成就判定次数和待结对象。单独打开帮助不能额外触发其中任何一种。主动改提示模式才更新本人偏好 |
| 暂停中的战斗 | 只在原有可用的暂停界面接方法。进入者对自己新增的暂停负责，不能解除用户或原菜单的暂停，关闭时不重放输入 | 包括后排已选、全军已选、开启框选、战斗结束。返回后原选中范围不丢。不能在读法时发令 |

**一屏一处。** 当前能安全处理求助的最上层页面持有入口。子页打开撤掉父页的热区，退回时重新核对。上层是原确认、强制剧情或场景过渡就暂时都不接手。手查先解析「所在页 → 选中对象 → 当前能做或为何不能做 → 一句按法与后果」。不按推荐资格、日数、是否见过人、是否已有成就筛掉方法。另查「这次多了什么」只列当前可公开的内容。标题、无档和创建期不读角色详情。

**短程带路。** 仅本人选「带我走一趟」才占一个手选位。已有跟随时先保留旧目标，明确换目标才替换，取消留在原处。关闭模式先按 [01](01-experience.md#提示出现和退出) 询问。只凭本次实际落点、店页和本人看到的实价更新。离开改办别的事就撤下画面，原位手查可接着看，切槽不保留节点引用。读档后不主动接管。看到报价后空手离开也收尾。不得把临时带路写成已接故事、职业、订单、购买、认识人物或已经学会。

### 只指眼前这一步

把[10 操作引导](10-actions.md)接回已有界面。G 编号只供设计、定位和验证，不进任务列表，不增加角色等级、额外存档目录或十八个完成标记。沿用原按钮说明、手册图和真实反馈。人物可以引到同一件事的详情。

1. **先判环境。** 标题和创角期只读静态方法、当前平台和可见选项，不能访问上一局经济与角色。进入世界后按本槽、本场景、当前弹窗、实际控件和权限取数据。战斗走 [原平台判定](../../gd/global/GlobalApplication.gd#L8) 及实际输入分支，不能按屏幕宽度或电脑模拟触摸猜平台。
2. **给一条可用的下一步。** 记录这次询问的来源页、对象、想做的动作、当前停走状态、选项与滚动位置。只在该控件仍在原页、可见、可操作、没被挡住时标出。列表外给翻页或滚动方向，隐藏或禁用给原因。原页没有这个动作就只给路径，不能自动退页、切英雄、换模式、代选或执行。
3. **本人点，业务先走。** 「指给我看」只指当下这一步。本人另点原按钮再按结果重新判断。原提示已能回答，立即撤去多余说明。若同页还有问题，允许从原帮助位再问。数值来自实际选中对象，不复用刚才那一行的报价或名单。不会因点错一次、站着不动、放弃交易就自动开始一堂课。
4. **收起和失效分开。** 关闭自己的说明时只恢复仍有效的来源。玩家自己暂停则保持暂停。发生遇敌、替换报价、改选队伍、界面重建、进入确认框、切槽或目标消失，立刻撤旧高亮并丢弃临时引用。不能用旧位置复原已变的世界，不能排队等玩家回来替他点第二下。这些临时信息只在当前界面内存中存在。
5. **保持输入干净。** 高亮层不吃业务点击。点帮助和返回的整次按下、滑动、松开都由帮助处理，不能穿到下层变成走路、付费、删除或双击的第一下。已有手指在拖框、长按读条、镜头缩放、拖动列表时先让原手势走完。不清空玩家原来的队伍选择，不自动恢复战速。
6. **讲过不等于已办。** 实际业务结果才更新原事实、S 或 A。关闭教学时「指给我看」仍可临时指一次，不能变成跟随或新建议。若用户明确要持续跟随，走既有模式确认。标题手册不依赖世界记录。按 [01](01-experience.md#提示出现和退出) 执行次数限制。

| 使用地点 | 只读时允许做什么 | 哪一步起可能真改东西 |
|---|---|---|
| 标题、设置、存档摘要 | [手册](../../gd/game/SettingsInterface.gd#L67)读本页，存档只读本人选中行的现有摘要 | 不借切选项演示开关。创建最终确认、保存、载入、删除均交还原页。摘要更新失败仍要保留原失败提醒 |
| 物品、商店、战利品 | 对比英雄、物品和合计，识别当前是自己的物品、店、仓库还是战利品 | 左右移、试穿会改当前草稿。保存、保存并关闭、保存并切换或确认丢弃要认对应路径。查询不能调用 [交易复核](../../gd/game/interface/ws/GoodsExchangeInterface.gd#L1313) 或保存 |
| 队伍与分队 | 读实际选择、剩余属性点、合格数和位置。忙碌者、已满级、无兵可分分别处理 | 英雄加点与分堆需原保存。士兵升级逐人执行。学习项、吃法、编队号直接变更。「单独出发」和兵种行直接尝试任命。实派不足时区分已建队和实际随兵 |
| 市集、商贸与旧对话 | 看当前公开报价与本人收据。按所在地和进入来源找对应按钮 | [点买家报价会卖出](../../gd/util/MarketDialogueMenu.gd#L265)。提货、撤余、改续期、常跑、召回全部都可能立即生效。绝不能借点击真实选项“演示”，也不能承诺下一步还有确认 |
| 目标、战斗与回访 | 展开目标读状态，战斗认当前选中名单、权限、输入和设置，当面回访只用已知事实 | 点标题有原折叠偏好，帮助不代点。框选、点地、号角、远程开关都交给本人。选中数取发令前实际名单，执行与送达另查 |

**同行人的身份。** [新建加入队伍时](../../gd/data/wsInfo/WSData.gd#L576)取本次实际加入的英雄身份，与当前角色关联，供 S00 和 S09 共用。别依赖事后已清理的出身选项，也不凭同名或任一同模板英雄补认旧档。在 `lessons` 里保留必要的本人、同行人和当面见过的那只碗。沿用 `orders` 核实送粮。没有人或没有证据就用普通指引，接续不继承。收据页与回忆不作为人在场的证据。

### 五个基础问题的入口

- 地图点击看 `gd/game/MWorldScene.gd` 的 `_choose_location`、`_player_move_land` 和 `_on_m_world_left_info_area_stop_or_run_sign`。军师点选、查看模式和隔海限制要先判断。提示只能说明退出方式，不能在本人未授权的情况下自动撤令。
- 右下角图标位置见 [原地图按钮](../../tscn/game/MWorldScene.tscn#L2176)。`ItemsButton` 走 `_on_items_button_pressed` 打开 `GoodsExchangeInterface`。`TeamMenuButton` 走 `_on_team_menu_button_pressed`，`gd/game/interface/TeamManageInterface.gd` 的 `_on_upgrade_button_pressed` 按成员类型进入不同页面。
- `TeamInfoButton` 打开 `PlayerRelInfoInterface` 的队伍信息页。`TroopOverviewPanel` 的[税收详情按钮](../../tscn/game/interface/ws/TroopOverviewPanel.tscn#L182)经 `TeamInfoInterface` 显示 `gd/game/interface/ws/IncomeDetailInterface.gd`，标题为「经营账本」。总军饷取值含欠饷。税率仅在原允许的村庄税务官处调整，按 `gd/util/EconomyTaxUtils.gd` 检查权限。
- 普通地图的 `MainMenuButton` 走 [保存游戏](../../tscn/game/mw/MWorldMainMenu.tscn#L169)，`MWorldScene._on_m_world_main_menu_save_game_sign` 调 `GlobalSave.save(true)`。以后从[继续旅程](../../tscn/game/StartInterface.tscn#L909)选择存档。[读取最近存档](../../tscn/game/mw/MWorldMainMenu.tscn#L231)属于失败菜单，提示层不能自行调用 `load_recent_save`。

### 成就和通知

- `gd/global/AchievementManager.gd` 顶部内联 `ACHIEVEMENTS` 是现有目录，`gd/util/AchievementData.gd` 只有占位。`gd/game/interface/AchievementInterface.gd` 的 `refresh_display` 会调用现有 `check_achievements`。`_process` 目前只处理通知。新增成就应在事实到达时落盘，不能等玩家手动开窗。经典 15 项和见闻 12 项分别按目录与解锁键的交集统计，筛选、折叠或陌生键均不改变分母。原 [get_unlocked_count](../../gd/global/AchievementManager.gd#L198) 直接取全部键数，[refresh_display](../../gd/game/interface/AchievementInterface.gd#L199) 用全目录作分母。两组统计须移除界面上这个合计口径，并检查原有调用方，防止只改卡片却还在顶栏显示总百分比。
- 建议把解锁判定和写入抽成一个共用入口，沿用原 `unlock` 的一次性语义。已有 `lu_bu` 直接写、赌局调用管理器、其余开页检测，兼容三条路径。读取建议不能为刷新成就而额外执行原特殊剧情。持久化成功和显示通知分开，场景被释放也不能漏记。
- `_create_button` 赋值 80 × 24，实跑该主题下控件为 80 × 56，仍要实测遮挡和命中，`_create_card` 现有忽略鼠标的卡片。保留滚动手感，只给明确动作增加触摸目标。原窗 820 × 620 要能适应可用区域。城内从人物条复用详情数据和布局，关掉回原布告栏，禁止强开被 `_sync_management_hud` 隐藏的地图按钮。
- 新窗口记录进入源、原页签、滚动位置、折叠和暂停状态。返回只恢复仍存在的来源。遇敌、读档等导致原节点失效时清栈，不能穿透点击到地图，也不能替有更高暂停权的窗口解除暂停。

### 原有说明怎样共用

- 市集[顶部简报](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1038)、[操作栏](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L977)、[快速直卖](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1105)、[抽屉提示](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2227)要一起改文案取值和显示时机。当前原抽屉正在看的动作优先，其次是本人明确选的内容，最后才是中性概况。连续买、卖、换车、收折、返回时只留当前处境的一句。不得为了读取当前动作调用 `navigate` 重放行为。原默认悬赏页、折叠和快捷入口保留。
- [报价列表](../../gd/util/MarketDialogueMenu.gd#L274)对同一货号可产生合收、按户卖、留一件。`options.size()` 是选项数。卖法只数当前有效的直卖报价，货种按原货号去重，持有量只读同一时刻真实可见背包，待结、配置、余量不足分别说。不同卖法不相加。卖出一次立即按原结果刷新所有相关报价。见[两块面包的四种卖法](07-feature-learning.md#先看面包到底有几块)。
- [杂货铺原说明](../../gd/game/interface/ws/GoodsExchangeInterface.gd#L487)显示团队交易加成，战利品页还会换成掠夺加成。保留原功能、位置关系和开关。不能把当前物品页、地点交易与战利品归成同一个答案。当前状态按原[待保存判定](../../gd/game/interface/ws/GoodsExchangeInterface.gd#L1216)、实际选择与合价读取，不调用保存或复核来试。
- [伐木场面板](../../gd/game/mwBuild/specialBuild/ModLumberMillInterface.gd#L419)和[矿场面板](../../gd/game/mwBuild/specialBuild/ModMineInterface.gd#L434)都有「找管事」。管理员给出的选项看[林场](../../gd/game/MWorldScene.gd#L7506)与[矿场](../../gd/game/MWorldScene.gd#L9779)的实际状态。已有[林场讲解](../../gd/game/MWorldScene.gd#L7659)与[矿场讲解](../../gd/game/MWorldScene.gd#L9927)按[玩家想问的事](07-feature-learning.md#管事先答这一件事)分题复用。只从自己的来源页返回，未租、管理中、已托管三种情况都能查。正常生产、领取、自动化不依赖听完故事。

### 布告栏和地图

1. 市集已有 `_build_market_guide_strip`。其 `_open_at` 会取该地**全部人**的开放单，`ensure_caravans_store(state).values()` 遍历的是含 `next_id` 和 `list` 的外壳，空的内层字典也可能被默认 `idle` 当成活车。这里必须以玩家真正的待办驱动。先取自己的留价／待提数量，再取 `player_self_caravans.list` 内有合法车号、未结清的车辆。区分暂歇、在途、回程、遇袭、待结与已结。没有车的空市场能正确进入第一步。
2. 原 `_show_local_management` 有可恢复的浏览动作白名单。保留这层防护，重新打开页面仅恢复浏览与新报价，不重放当时的 `bulk_collect`、签约、撤单、召回或快捷直卖。对话里选过的目标要保留该地点、车号、英雄和原按钮参数。玩家离开、过日或目标改变后要重新验证。
3. `gd/util/EconomyTrackUtils.gd` 的 `get_visible_targets` 限制普通显示行，`gd/game/map/EconomyTrackMarkerRoot.gd` 的 `refresh` 却读取活动目标。`gd/game/interface/ws/EconomyTrackPanel.gd` 另有短雇、派遣和店铺行。不要往普通追踪列表反复 `add_target`。教学占独立的**一条可选显示位**，不写悬赏、订单或调试目标，不参与过期、历史和最近截止日计算。
4. `gd/config/iconfig/EconomyConfig.gd` 的 `TRACK_MAX_SHOW` 当前为 3。正文能放则显示教学，三行原目标已满或纵向空间不足就只从「玩法帮助 → 正在跟随」查。地图通过原标记层提供独立的一枚可清理指引标记，显式使用教学图标，避免 `gd/game/map/EconomyTrackMarker.gd` 把它画成普通敌队图标。同点与现有标记合并显示，原命中区优先。没有位置依据时完全不画。
5. 战场在 `gd/game/BattleScene.gd` 复用 `_on_battle_start_button_pressed_sign`、`_on_box_select_button_change_value_sign`、`_on_move_mode_button_change_value_sign`、`_on_charge_button_cpressed` 的现成提示时机。判断开战阶段、`GlobalPlayerConfig.is_show_box_select_button` 和控件实际可见性。教学不模拟按键、不改战斗时间倍率或覆盖单位选择。 号角按钮现有“全军冲锋”需在原提示位置按 [实际受控名单](../../gd/game/BattleScene.gd#L1678) 校正。用 [G14–G15](10-actions.md#只让后排撤回来) 验证发令范围、取消冲锋和空选。教学开关关掉也要保留准确的业务提示。

### 机会表的源码去处

| 机会 | 现有文件与核对点 |
|---|---|
| H01、H02 | `gd/game/interface/ws/LocationEnterInterface.gd` 根据杂货铺决定「行情」按钮，城市订单和村庄悬赏由 `EconomyBountyBoardInterface.gd` 分页。`gd/game/interface/ws/EconomyShopInterface.gd`、`gd/constant/EconomyShopTextConstants.gd` 区分租货铺、钱箱与掌柜 |
| H03、H04 | `EconomyBountyBoardInterface.gd` 的 `_partner_trip`、`_show_local_management`，`gd/util/MarketDialogueMenu.gd` 的 `_local_evolution_page`、`_forge_page`。各自查本人的合伙单、当地委托和城市排产，市集的行会按钮在「商队与托管」下与「地方生计与托管」同级 |
| H05、H06 | 同一布告栏的 `_append_stage5_industry_card`、`_append_stage6_fiscal_card`，`gd/util/EconomyJoinUtils.gd`、`gd/game/dialogue/LordDialogueBase.gd` 的 `player_join_b_kingdom` 调用，`gd/game/interface/ws/EconomyIndustryInterface.gd`。入伙任务与实际加入、授封分开 |
| H07、H08 | `MWorldScene.gd` 的 `_mod_lumber_mill_show_tutorial_dialog`、`_mod_mine_show_tutorial_dialog`、`_mod_open_mint_interface`，`gd/game/mwBuild/specialBuild/ModMintInterface.gd` 的「委托」和 `_refresh_story`，`gd/util/EconomyMintMarket.gd`。只读当前章节、已签模式、全部厂业绩与本厂原料 |
| H09、H10 | `MWorldScene.gd` 的 `_open_squad_roster`、`_open_moyan_advisor_modal`、`_open_commerce_overview_modal`，`EconomyCrystalRiverStoryUtils.gd`、原现场见闻与地方账。不能借指路打开本来无权限的功能 |

## 如何把功能教学接回原操作

### 同一动作只定义一次

把 [08](08-feature-catalog.md) 的每组拆到可以独立选择的动作。下列键名仅供实施，沿用现有业务编号也可。`caravan.hire`、`caravan.repeat`、`caravan.handover` 分别表示建车、让原车常跑、换领队。地图循环和原地常跑若改的是同一个开关，就共用 `caravan.repeat`。`bid.renew`、`delegate.renew`、`branch.auto_dispatch` 影响不同的单据，不能因都带“自动”二字就一起消失。

| 信息属于哪里 | 要存或读取什么 | 何时改变 |
|---|---|---|
| 构建自带的内容定义 | 稳定动作、入口别名、D 组、公开条件、看得见的触发事实、优先位置、代价来源、业务结果位置、可撤回范围、变更记录 | 随构建发布。旧版改名用别名，已撤销动作禁用导航。不要给每个档存一份文案 |
| 当前角色的 `seen_features` | 发生相关事实时才建一条记录。区分已展示、主动查看、稍后、我会了、已作决定、真实用过、已看到结果。允许任意缺项 | 原位置真正可见才算展示。被盖住、滚动范围外、只算出候选都不算。读取明细不等于使用。设置成功也不等于产生了实际效果 |
| 旧习惯的短记录 | 仅对确实按重复操作触发的少数动作，记最近三笔本人正式操作的业务号和对象或方向一致的路线键 | 有明确困难或出现新资格时无需凑次数。纯重复场景按 [07](07-feature-learning.md) 的同对象两次判断。合并同笔重放。禁止记录鼠标轨迹或每帧扫描 |
| 当前对象与最近回执 | 活车、单、队、厂以现有账为准。确需补证时存生效日、对象身份、业务号、原因、必要金额及来源，区分手动、受托和自主 | 从正式结算暂存前后值，提交成功才入账。对象结束后并入最近八条或原有历史，沿用两趟比较上限。不能每城每天新增一条永久记录 |
| 更新目录 | 版本内人工核过的新增、改规则、撤销和日期。按已有可靠上次游玩版本计算差异。目录的上次查看位置单列 | 存档若无法证实跨过哪些版本，就给当前公开目录和有日期的更新记录。不得用本机日期、首次加载或看过一次列表将所有动作标懂 |

这些都是 `onboarding_v1` 内结构版本 2 的兼容可选项。旧结构若只有整体结束字段，保留其静默意图。本人既往操作比推断优先。不知道就保留未知。读到更高版本时保留原值。接续只延续明确的显示偏好，清空上述个人动作、展示、历史和版本阅读位置。读档以后重新用本人可见事实判断。无需联网或上传玩家行为。

### 一条推荐的先后顺序

1. 先保住原交易、警告、剧情、手选目标和必要的费用告知。只在原位置能放得下时考虑额外一句。未初始化、换档、遮挡、地点离开、过场中，只保留已经发生的业务事实。
2. 取此次动作可见的对象及其只读结果。按权限、可行性、经验、模式、当日额度和已结束的基础路线排除。已有车只证明车存在，不能证明做过交班。过往无记录也不能证明对方是新手。
3. 同一屏只渲染一个最合适的建议。去重键为本人、独立动作与有效展示记录。展示一次后默认不再推。明确点「稍后」容许在另一天遇到新的相同需求再提一次，二次搁置转手查。同一次建议换页面不多计。点击前按当前选择重新核目标、余额和可用性，不拿教学快照结算。
4. 对同一个动作至少核四组顺序。先用再问，先看后拒绝，已开启仍在等，首次生效后关闭再读。任何一步都不可从“浏览过”推导“已经受益”。主动关闭只影响之后的推荐，不吞真实收据或代停原业务。

### 最易接错的原位置

| 从哪里接住玩家 | 有哪些现成信息 | 制作时的边界 |
|---|---|---|
| [杂货铺交易保存](../../gd/game/interface/ws/GoodsExchangeInterface.gd#L578) | 地点交易有店方可付款、预计和实际货款、买卖金额与背包变化 | 区分地点、仓库、物品栏、战利品。货架缺口在原页观察或由本人点「还想多买」表明。成功收据等钱、背包与地点货物落定。不能为看市集调用 `_save` |
| [市集原指引条](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1038) | 原来按可直卖选项、开放单及车辆分支给“点金色买家”“去买第一批货” | 改成同一个推荐位，保留原折叠与操作。选项数不能直接当成可卖的不同货物数。玩家要留的口粮、本人有待提货或有未处理车时不能统一催卖买。静默时只留中性业务信息与手查 |
| [收购单到期](../../gd/util/EconomyLocalPurchaseUtils.gd#L272) | 原单、价、余押、已到、原期限与新期限 | 比较同一单到期结算后的实际状态。开启不改数量，部分成交、续期、到期退款与提货逐次记录。地方面板与地图不得重复记 |
| [地方托管结转](../../gd/util/EconomyLocalEvolutionUtils.gd#L567) | 本期预算、结前余额、真实补款或实退、结后天数 | 原代码续签会清本期收支。重置前取快照，成功后写结果。原有提示不再复制。补资为零、钱不够、主动停用分别验 |
| [分号自动续发](../../gd/util/EconomyPartnershipUtils.gd#L363) | 卖完旧货后可能先收款，另一步重新选线、出资 | 分别取旧、新行程的地点和金额。成功收旧款不保证原城或别城今天又出发。不能把同一日钱包净差当新投资额 |
| [原车日结](../../gd/util/EconomySelfCaravanUtils.gd#L708)、[出发](../../gd/util/EconomySelfCaravanUtils.gd#L869)、[回程](../../gd/util/EconomySelfCaravanUtils.gd#L1158) | 是否常跑、实际装货、当趟策略、当趟费用 | 同车新趟确实出发才报续跑。结算会抹去当趟字段，先取本趟锁费，再对实扣。无历史锁价只报实际值，别把当前策略倒填上一趟 |

**怎样写“你的选择改变了这里”**　只有同一笔交易的分货记录、来源与工资结算都对得上，才写这单谁交了几件、工人实领多少。只知道本地今天发过工钱，就写当天见闻，和本人交易分开。只能预测下次费用时，标明“按现在条件预计”。完全不知就省略，禁止为生成对比模拟另一条会消耗随机数的世界线。

## 读页面绝不能改变世界

`gd/util/EconomyMarketBgUtils.gd` 的 `get_state` 可能创建、补齐乃至迁移状态。许多 `ensure_*` 会写默认值，生成对话模板可能记拜访或情报，重新选随机货物会改变随机序列。**不得让推荐刷新调用这些带副作用的路径**。优先直接读取已有字典和只读结果。确需复用会写缓存的估算函数时，用与世界彻底隔离的最小副本，确认它不会触达全局、随机数、存档或通知。未启用市场时只讲仍可用的广场、杂货铺等入口。

核对方法为同一份档、同一日、同一操作序列做两次。一份只用现有玩法，一份在每步额外开合、翻页、回看、切换追踪。两份在原玩法提交点的现金、货物、快照、价格、账、NPC 记忆、军令、战果、合同、随机结果和原任务状态必须一致。只允许已明确说明的教学选择、进度和正常解锁差异。原有界面已知的写入要先取基线，不能把差异直接从报告抹去。
