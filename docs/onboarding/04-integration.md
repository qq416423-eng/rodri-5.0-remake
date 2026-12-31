# 04　源码接线、存档和界面生命周期

[回到任务书](README.md) · [成就定义](03-achievements.md) · [验收](05-acceptance.md)　｜　2027-01-01 03:30 北京时间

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

**时序自检**。刚建档未手动保存就退出，重读该档仍能看到尚未处理的开场。旧档即使只有一名角色、经过零天、没打开过成就，也走旧档的轻提示。城内重新实例化界面、加载战后地图都不重置开场。没有玩家数据就暂缓，不创建空经济世界。

## 建议的档内结构

沿用 `WSData.achievement_meta_data`，保留 `ach_unlocked`、胜场、击败领主、加入退出记录、访问集和任何未知键。仅在其下新增 `onboarding_v1`。以下字段展示含义与边界，存入普通可序列化值，不要求照抄变量名。

| 字段 | 最少内容与约束 |
|---|---|
| `schema`、`origin`、`migrated` | 版本 1，明确 new／legacy，迁移一次。遇到更高版本保留原值，降级为只读说明，不能用空模板覆盖 |
| `intro`、`mode`、`preference` | 未看／已看／自行探索，适量／仅追踪／关闭，随意／经商／带兵。旧档默认不播开场 |
| `focus`、`snooze` | 单一稳定目标键、关联对象、是否手选。本日忽略和最近主动建议日。只保留有效候选与当前日期，日结后清过期项 |
| `people` | 三个新增人物各一个首次绑定地点、见面标志与最后有依据的提法。原人物状态归原故事管理 |
| `lessons` | 每个 S 编号一条。未见、已知、跟随、等待、已作决定、已略过。另记最后选择、对象键、下一步、最后已读回执编号。变更追踪不清除其他场景 |
| `facts`、`first_receipts` | 情报两来源位、需要跨动作取证的最小记录、每项最多一条首次凭据。解锁与否唯一看同级的 `ach_unlocked`，避免两份互相覆盖 |
| `price_note` | 小穗最近一次本人主动留下的公开报价，含地点、货号、报价类型、单位、币种、当时价格和日序。只留这一次，跨城不能后台更新，玩家下次亲自问同类价格才显示差额。与情报册分开，不作 A01 凭证 |
| `standing` | 每组地点／本人／货号的未知待提量、已确认留价来源量、关联未闭单号和现场交付依据。只随仍有关联的余额或待提货存在 |
| `trips` | 每辆活动车仅保留当前趟序号、起点、已出发、目的地正成交、正常归来、召回或中断原因及对账所需差额。回程完成即折叠到收据 |
| `orders` | 本人从布告栏接下且仍有效的悬赏号。另存本人发出的有效送粮单号、发送队、接收队、原命令身份与下达序号。替换、取消、过期或结清时清掉 |
| `recent`、`sequence` | 最近八次有意义的选择或结果，按正式业务身份去重。保留各场景最近回访摘要，不复制整份账本。递增号只在真实发起新动作时分配 |

### 几条不可破坏的存档规则

1. **第一次接触老档**。先检查外层值和每个子段类型。字段缺失逐个补，坏段只恢复该段，未知段不删，异常记一次。旧 `visited_cities` 读取能遇到数组，`gd/util/AchievementMetaDataUtils.gd` 的 `add_visited_city` 写入前需兼容原数组和字典，留住合法城市编号并去重。迁移先保全旧解锁，不能凭坏数据伪造全城。
2. 旧 A05 只在首次迁移读取可验证小结一次。其他旧记录按 [旧档表](03-achievements.md) 只用于跳过无意义的推荐。已略过的故事仍允许后续真实成就达成。无足够信息就显示“当时未记录”。
3. **只存标识**。场景节点、对话对象、闭包、报价字典引用、贴图和渲染状态不得进档。读档按地点、队伍、委托和车号重新查。对象死亡、货已取或权限消失就提供原因和替代路径。下一次确实重用业务编号时同时核对所属档与创建序号。
4. **按业务身份去重**。原生订单号、合同号、悬赏号、交易号优先。无唯一号的按“本档序号＋来源＋发起对象”附在一次真实动作上。重绘、重入和同一回调重播沿用原号。同日两笔不同买卖不能互相吞掉。已终结事件不能因为通知重放再次改变回访或累计量。
5. **保存和读回以原世界为准**。不得另造全账户总表、写入玩家个人目录的第二份进度或以引擎配置替代存档。不能用教程强制自动保存掩盖时序错误。读回旧时点保持那时的世界，不从其他槽或未来记录灌入成就。通知可以延后，读档不重弹历史奖励。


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

### 五个基础问题的入口

- 地图点击看 `gd/game/MWorldScene.gd` 的 `_choose_location`、`_player_move_land` 和 `_on_m_world_left_info_area_stop_or_run_sign`。军师点选、查看模式和隔海限制要先判断。提示只能说明退出方式，不能在本人未授权的情况下自动撤令。
- 右下角图标位置见 [原地图按钮](../../tscn/game/MWorldScene.tscn#L2176)。`ItemsButton` 走 `_on_items_button_pressed` 打开 `GoodsExchangeInterface`。`TeamMenuButton` 走 `_on_team_menu_button_pressed`，`gd/game/interface/TeamManageInterface.gd` 的 `_on_upgrade_button_pressed` 按成员类型进入不同页面。
- `TeamInfoButton` 打开 `PlayerRelInfoInterface` 的队伍信息页。`TroopOverviewPanel` 的[税收详情按钮](../../tscn/game/interface/ws/TroopOverviewPanel.tscn#L182)经 `TeamInfoInterface` 显示 `gd/game/interface/ws/IncomeDetailInterface.gd`，标题为「经营账本」。总军饷取值含欠饷。税率仅在原允许的村庄税务官处调整，按 `gd/util/EconomyTaxUtils.gd` 检查权限。
- 普通地图的 `MainMenuButton` 走 [保存游戏](../../tscn/game/mw/MWorldMainMenu.tscn#L169)，`MWorldScene._on_m_world_main_menu_save_game_sign` 调 `GlobalSave.save(true)`。以后从[继续旅程](../../tscn/game/StartInterface.tscn#L909)选择存档。[读取最近存档](../../tscn/game/mw/MWorldMainMenu.tscn#L231)属于失败菜单，提示层不能自行调用 `load_recent_save`。

### 成就和通知

- `gd/global/AchievementManager.gd` 顶部内联 `ACHIEVEMENTS` 是现有目录，`gd/util/AchievementData.gd` 只有占位。`gd/game/interface/AchievementInterface.gd` 的 `refresh_display` 会调用现有 `check_achievements`。`_process` 目前只处理通知。新增成就应在事实到达时落盘，不能等玩家手动开窗。
- 建议把解锁判定和写入抽成一个共用入口，沿用原 `unlock` 的一次性语义。已有 `lu_bu` 直接写、赌局调用管理器、其余开页检测，兼容三条路径。读取建议不能为刷新成就而额外执行原特殊剧情。持久化成功和显示通知分开，场景被释放也不能漏记。
- `_create_button` 现为 80 × 24，`_create_card` 现有忽略鼠标的卡片。保留滚动手感，只给明确动作增加触摸目标。原窗 820 × 620 要能适应可用区域。城内从人物条复用详情数据和布局，关掉回原布告栏，禁止强开被 `_sync_management_hud` 隐藏的地图按钮。
- 新窗口记录进入源、原页签、滚动位置、折叠和暂停状态。返回只恢复仍存在的来源。遇敌、读档等导致原节点失效时清栈，不能穿透点击到地图，也不能替有更高暂停权的窗口解除暂停。

### 布告栏和地图

1. 市集已有 `_build_market_guide_strip`。其 `_open_at` 会取该地**全部人**的开放单，`ensure_caravans_store(state).values()` 遍历的是含 `next_id` 和 `list` 的外壳，空的内层字典也可能被默认 `idle` 当成活车。这里必须以玩家真正的待办驱动。先取自己的留价／待提数量，再取 `player_self_caravans.list` 内有合法车号、未结清的车辆。区分暂歇、在途、回程、遇袭、待结与已结。没有车的空市场能正确进入第一步。
2. 原 `_show_local_management` 有可恢复的浏览动作白名单。保留这层防护，重新打开页面仅恢复浏览与新报价，不重放当时的 `bulk_collect`、签约、撤单、召回或快捷直卖。对话里选过的目标要保留该地点、车号、英雄和原按钮参数。玩家离开、过日或目标改变后要重新验证。
3. `gd/util/EconomyTrackUtils.gd` 的 `get_visible_targets` 限制普通显示行，`gd/game/map/EconomyTrackMarkerRoot.gd` 的 `refresh` 却读取活动目标。`gd/game/interface/ws/EconomyTrackPanel.gd` 另有短雇、派遣和店铺行。不要往普通追踪列表反复 `add_target`。教学占独立的**一条可选显示位**，不写悬赏、订单或调试目标，不参与过期、历史和最近截止日计算。
4. `gd/config/iconfig/EconomyConfig.gd` 的 `TRACK_MAX_SHOW` 当前为 3。正文能放则显示教学，三行原目标已满或纵向空间不足就缩为页头入口。地图通过原标记层提供独立的一枚可清理指引标记，显式使用教学图标，避免 `gd/game/map/EconomyTrackMarker.gd` 把它画成普通敌队图标。同点与现有标记合并显示，原命中区优先。没有位置依据时完全不画。
5. 战场在 `gd/game/BattleScene.gd` 复用 `_on_battle_start_button_pressed_sign`、`_on_box_select_button_change_value_sign`、`_on_move_mode_button_change_value_sign`、`_on_charge_button_cpressed` 的现成提示时机。判断开战阶段、`GlobalPlayerConfig.is_show_box_select_button` 和控件实际可见性。教学不模拟按键、不改战斗时间倍率或覆盖单位选择。

### 机会表的源码去处

| 机会 | 现有文件与核对点 |
|---|---|
| H01、H02 | `gd/game/interface/ws/LocationEnterInterface.gd` 根据杂货铺决定「行情」按钮，城市订单和村庄悬赏由 `EconomyBountyBoardInterface.gd` 分页。`gd/game/interface/ws/EconomyShopInterface.gd`、`gd/constant/EconomyShopTextConstants.gd` 区分租货铺、钱箱与掌柜 |
| H03、H04 | `EconomyBountyBoardInterface.gd` 的 `_partner_trip`、`_show_local_management`，`gd/util/MarketDialogueMenu.gd` 的 `_local_evolution_page`、`_forge_page`。各自查本人的合伙单、当地委托和城市排产，市集的行会按钮在「商队与托管」下与「地方生计与托管」同级 |
| H05、H06 | 同一布告栏的 `_append_stage5_industry_card`、`_append_stage6_fiscal_card`，`gd/util/EconomyJoinUtils.gd`、`gd/game/dialogue/LordDialogueBase.gd` 的 `player_join_b_kingdom` 调用，`gd/game/interface/ws/EconomyIndustryInterface.gd`。入伙任务与实际加入、授封分开 |
| H07、H08 | `MWorldScene.gd` 的 `_mod_lumber_mill_show_tutorial_dialog`、`_mod_mine_show_tutorial_dialog`、`_mod_open_mint_interface`，`gd/game/mwBuild/specialBuild/ModMintInterface.gd` 的「委托」和 `_refresh_story`，`gd/util/EconomyMintMarket.gd`。只读当前章节、已签模式、全部厂业绩与本厂原料 |
| H09、H10 | `MWorldScene.gd` 的 `_open_squad_roster`、`_open_moyan_advisor_modal`、`_open_commerce_overview_modal`，`EconomyCrystalRiverStoryUtils.gd`、原现场见闻与地方账。不能借指路打开本来无权限的功能 |

## 读页面绝不能改变世界

`gd/util/EconomyMarketBgUtils.gd` 的 `get_state` 可能创建、补齐乃至迁移状态。许多 `ensure_*` 会写默认值，生成对话模板可能记拜访或情报，重新选随机货物会改变随机序列。**不得让推荐刷新调用这些带副作用的路径**。优先直接读取已有字典和只读结果。确需复用会写缓存的估算函数时，用与世界彻底隔离的最小副本，确认它不会触达全局、随机数、存档或通知。未启用市场时只讲仍可用的广场、杂货铺等入口。

核对方法为同一份档、同一日、同一操作序列做两次。一份只用现有玩法，一份在每步额外开合、翻页、回看、切换追踪。两份在原玩法提交点的现金、货物、快照、价格、账、NPC 记忆、军令、战果、合同、随机结果和原任务状态必须一致。只允许已明确说明的教学选择、进度和正常解锁差异。原有界面已知的写入要先取基线，不能把差异直接从报告抹去。
