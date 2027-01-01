# 06　接手前的游戏调查与回归基线

[回到任务书](README.md) · [接线说明](04-integration.md) · [新功能验收](05-acceptance.md)　｜　2027-01-02 04:15 北京时间

**范围**　本次只读现有游戏、运行现有测试并写策划文件。没有新增游戏逻辑、改测试、改存档格式或制作安装包。以下为源码调查和旧场景实测，不代表新功能已经存在。

## 读的是哪一版

初稿于 2027-01-01 02:59 北京时间起核对当时远端的 49 个分支，03:30 提交。仓库为 [qq416423-eng/rodri-5.0-remake](https://github.com/qq416423-eng/rodri-5.0-remake)，采用 `fix/market-squad-audit` 的 [85e74f774168ebb28a69632adda2ec2a9e3e7591](https://github.com/qq416423-eng/rodri-5.0-remake/tree/85e74f774168ebb28a69632adda2ec2a9e3e7591)，代码提交时间 2026-12-29 23:34:16 北京时间。它在 `0b09438a` 之后包含以下三次更新。

| 提交 | 与指路直接有关的变动 |
|---|---|
| [6e3e41b5](https://github.com/qq416423-eng/rodri-5.0-remake/commit/6e3e41b5) | 重复签约、城村竞价、遇袭、分队换岗和伤退 |
| [dc89d914](https://github.com/qq416423-eng/rodri-5.0-remake/commit/dc89d914) | 返程金、待付策略费、分队改派和缺粮循环 |
| [85e74f77](https://github.com/qq416423-eng/rodri-5.0-remake/commit/85e74f77) | 产业快售、分号跨日续发、墨言批量护航、选线和存档开销 |

**上一稿复核**　远端现有 50 个分支。[初稿](https://github.com/qq416423-eng/rodri-5.0-remake/commit/76eb686ec6113a005e03fbdea529bab609032310) 后还有 [03556af1](https://github.com/qq416423-eng/rodri-5.0-remake/commit/03556af1f57e41728eadbab2da09c0734ea5d265)（`fix/playable-economy-29`，2027-01-01 03:34:55 北京时间）和 [127a9831](https://github.com/qq416423-eng/rodri-5.0-remake/commit/127a98319a656b554f5f978d9aba2469b425fba3)（APK 分发）。前者和经营分支的共同祖先为 `0b09438a`，此后该支仅变更了启动页、压力测试和两张食物贴图等 5 个文件，没有上述三次经营修复。后者只用于核对发布信息。本稿继续在原任务书所在的 `fix/market-squad-audit` 更新，对照源码仍为 `85e74f77`，没有合并另一条分支。

**本次复核**　2027-01-02 北京时间复核 50 个分支。此前的[任务书重构稿](https://github.com/qq416423-eng/rodri-5.0-remake/commit/e661b9bee10799c7805394ccc3ccb56abaf3fbf2) 后未见更新的游戏源码。沿用同一游戏基线，补查原操作入口、无人值守的结算和地方变化，见 [07](07-feature-learning.md)、[08](08-feature-catalog.md)。所有功能名按这条游戏分支核对，尚未验证公开 APK 是否包含对应实现。

接手时用 `git log -1 --format="%h %ci %s"` 记录工作基线，并查看这之后的游戏代码变更。安装包时间、根目录旧里程碑、文档提交日期都不能替代游戏源码版本。实现前应确认当前分支包含这份修复或相应的新实现。

## 这些地方会改变设计

| 亲自查过的入口 | 当前版本实际做法 | 方案据此如何取舍 |
|---|---|---|
| [工程配置](../../project.godot#L15) 与 [GameRoot2](../../tscn/game/GameRoot2.gd#L197) | Godot 4.3、横屏 1408 × 704、canvas_items、expand。世界节点先加入树，再初始化，新档随后首次保存 | 新旧档由入场路径识别。不能只在世界 ready 时抓玩家或只在点开成就后补初始化 |
| [初始队伍](../../gd/constant/CreateCharacterConstants.gd#L414) 与 [地点场景](../../tscn/game/MWorldScene.tscn#L501) | 基础出生点约 (1000,800)，基础现金 3000，另有出身差异。奥林塔尔村约 (1100,788)，阿尔塔利斯约 (1154,1166)，光村约 (1588,2788) | 首站优先可达的近处。坐标仅用于解释距离，不据此断定可通行或固定出生教程 |
| [成就管理器](../../gd/global/AchievementManager.gd#L8) 和 [界面](../../gd/game/interface/AchievementInterface.gd#L176) | 实际 15 项内联，五个分类，一项隐藏。常规检测依赖开页。管理器动态加载，成就按钮在部分城内界面隐藏 | 沿用入口和存储，补指路详情及结果触发，城内从人物条进入。原计数口径看 [03](03-achievements.md) |
| [地点入口](../../gd/game/interface/ws/LocationEnterInterface.gd#L156) 和 [布告栏页签](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L415) | 城市有悬赏、订单、本地市集、合伙商路，普通村庄无城市订单。独立「行情」按钮有杂货铺条件 | 在既有页内安排小穗，取消再加一个常驻页签的必要性。保留原按钮和页签排序 |
| [市集已有指引](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1038)、[抓单方式](../../gd/util/EconomyLocalPurchaseUtils.gd#L26)、[车辆存储](../../gd/util/EconomySelfCaravanUtils.gd#L20) | 指引的取单逻辑含其他买方，取车处把外层集合当车遍历。空列表字典被默认当成 idle 的风险可由源码推出 | V36 专测空市场、别人的单与自己的待提货。这两点为静态风险，本次没有为它们改游戏或声称已经在手机复现 |
| [村庄入口限制](../../gd/util/LocationUtils.gd#L637)、[按钮名](../../gd/constant/LocationConstants.gd#L136)、[特殊 NPC](../../gd/game/mwBuild/specialBuild/SpecialBuildInterface.gd#L76) | 光村织户挂在 `MOD_VILLAGE_HALL`，该入口需玩家拥有并符合阵营，按钮文案为「铁匠铺」。阿岚走指定两城的酒馆 | 普通城村提供完整开局。特殊人物保留原前提。不能因[旧测试直接初始化厅堂](../../gd/test/EconCrystalRiverPolishTest.gd#L336)成功就说新手从城村能点到 |
| [现买与留价](../../gd/util/EconomyLocalPurchaseUtils.gd#L210)、[直卖](../../gd/util/MarketDialogueMenu.gd#L317)、[传统跑商](../../gd/util/EconomyTripUtils.gd#L91) | 现买内部会自动提货，直卖有自己的报价与流水，普通跑商按异地买卖小结结算 | 每类行为分别取证。不能用玩家钱包变化统一解锁，更不能把一次现买算成两项成就 |
| [自建商队](../../gd/util/EconomySelfCaravanUtils.gd#L742)、[分队任命](../../gd/game/MWorldScene.gd#L12543)、[送粮](../../gd/game/soldier/MWTeamVillager.gd#L955) | 商队有等待、去程、回程、结回。分队可自己任命，墨言提供军令。粮在两队会合时才实际划拨 | 老档优先查已有车、队和委托。下令与执行、卖货与回款拆开说明 |
| [矿场原说明](../../gd/game/MWorldScene.gd#L9927)、[伐木场原说明](../../gd/game/MWorldScene.gd#L7659)、[铸钱厂剧情](../../gd/game/mwBuild/specialBuild/ModMintInterface.gd#L856) | 已有局部操作说明和「炉火传人」的渐进委托 | 指向原管事、委托和当前章节，解释停工与未解锁原因，不重复造一条铸钱厂剧情 |
| [村庄匀粮](../../gd/util/EconomyDistressUtils.gd#L59) 与 [佣兵护运](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1869) | 前者成功时扣玩家 5 份粮。后者有承接、同行和结算条件 | 用户自己断粮不能推荐匀粮。护运只能作为有机会时的差事，预留款不能显示为已到手 |
| [另存接续](../../gd/global/GlobalSave.gd#L75)、[前代记录](../../gd/util/EconomyStage6StateFinanceWarUtils.gd#L1622)、[时间来源](../../gd/util/CommonUtils.gd#L418) | 同一世界可换角色。另存副本部分字段被清除，不能假定所有历史均属于新人。存档更新时间是毫秒时间 | 回归看当前事实，接续须隔离私人经历和追踪。不能以离线时间推动世界 |
| [车马费](../../gd/util/EconomySelfCaravanUtils.gd#L399)、[成功扣款](../../gd/util/EconomySelfCaravanUtils.gd#L470) 和 [旧车日结](../../gd/util/EconomySelfCaravanUtils.gd#L728) | 创建扣款失败会回滚。旧车也可能被补上 `accounted_live` | A06 必须核对整份付费创建记录，只有在途车可供查账，不据此发成就 |

**如何复核 S03 的数字**　[亚麻布参考价](../../gd/constant/EconomyMarketBgConstants.gd#L101) 为 160 德里。[实际报价](../../gd/util/EconomyLocalPurchaseUtils.gd#L18) 取参考价九成与当时市场单价的较大值，没有对应节点时用参考价。[原菜单](../../gd/util/MarketDialogueMenu.gd#L661) 决定当时可选的数量。故事采用当时报价恰为 160 的例子。验收用实价 P 算 2P 和 4P，不需要把市场调成示例价。

## 初稿实跑记录

**37 个不同的测试场景，合计 41 次进程运行**。34 个场景最后一次退出码为 0 且没有失败断言，3 个场景最后一次退出码为 1，共 5 条失败断言。下表每个场景只列一次。含失败的三组已复跑。所有测试均在新增功能实装之前，不能用作 V01–V72 已通过的证据。

- 使用 Linux 上的 Godot `4.3.stable.official.77dcf97d8`，无头、固定 60 帧步进。测试用独立临时工程目录，`gd`、`tscn` 和 `project.godot` 来自上述提交，资源、插件和原生库指向该版本工作树。导入缓存复用了已有工程缓存。每场独立用户数据目录，未在用户的游戏档上试验。
- 日志中存在资源 UID 回退至文本路径的警告，缓存复用是环境限制之一。`EconBountyTest`、`EconHireTest`、`EconJoinQuestTest` 退出还出现实例泄漏警告及两项资源仍在使用的错误。列为“断言无失败”的条目不等于引擎日志干净。正式验收用干净导入再核。
- 没有在这一轮完成真人盲玩、真机交互、安装包验证或新剧情运行。`EconLiveDirectSaleTest` 只打印 fail，表内通过数留作破折号，不凭空补数。


| 原测试场景 | 通过断言 | 失败断言 | 退出码 | 运行次数 |
|---|---:|---:|---:|---:|
| [EconBountyTest](../../tscn/test/EconBountyTest.tscn) | 254 | 0 | 0 | 1 |
| [EconCaravanRouteTest](../../tscn/test/EconCaravanRouteTest.tscn) | 21 | 0 | 0 | 1 |
| [EconCrystalRiverPolishTest](../../tscn/test/EconCrystalRiverPolishTest.tscn) | 33 | 0 | 0 | 1 |
| [EconDelivery1DirectTradeTest](../../tscn/test/EconDelivery1DirectTradeTest.tscn) | 18 | 0 | 0 | 1 |
| [EconDelivery2LiveWiringTest](../../tscn/test/EconDelivery2LiveWiringTest.tscn) | 16 | 0 | 0 | 1 |
| [EconDelivery3LiveWiringTest](../../tscn/test/EconDelivery3LiveWiringTest.tscn) | 22 | 0 | 0 | 1 |
| [EconDispatchDialogueTest](../../tscn/test/EconDispatchDialogueTest.tscn) | 70 | 2 | 1 | 2 |
| [EconDispatchTrackTest](../../tscn/test/EconDispatchTrackTest.tscn) | 45 | 0 | 0 | 1 |
| [EconEscortMapTest](../../tscn/test/EconEscortMapTest.tscn) | 5 | 0 | 0 | 1 |
| [EconFacilityAutoTest](../../tscn/test/EconFacilityAutoTest.tscn) | 104 | 0 | 0 | 1 |
| [EconHireTest](../../tscn/test/EconHireTest.tscn) | 152 | 0 | 0 | 1 |
| [EconIntelBookTest](../../tscn/test/EconIntelBookTest.tscn) | 78 | 0 | 0 | 1 |
| [EconIntelSourceTest](../../tscn/test/EconIntelSourceTest.tscn) | 224 | 0 | 0 | 1 |
| [EconJoinQuestTest](../../tscn/test/EconJoinQuestTest.tscn) | 145 | 1 | 1 | 3 |
| [EconLedgerUITest](../../tscn/test/EconLedgerUITest.tscn) | 61 | 0 | 0 | 1 |
| [EconLiveDirectSaleTest](../../tscn/test/EconLiveDirectSaleTest.tscn) | — | 0 | 0 | 1 |
| [EconLocalPurchaseTest](../../tscn/test/EconLocalPurchaseTest.tscn) | 45 | 0 | 0 | 1 |
| [EconMarketBgSaveBridgeTest](../../tscn/test/EconMarketBgSaveBridgeTest.tscn) | 15 | 0 | 0 | 1 |
| [EconMarketFollowupTest](../../tscn/test/EconMarketFollowupTest.tscn) | 19 | 0 | 0 | 1 |
| [EconMintContractTest](../../tscn/test/EconMintContractTest.tscn) | 16 | 0 | 0 | 1 |
| [EconMintMarketTest](../../tscn/test/EconMintMarketTest.tscn) | 27 | 0 | 0 | 1 |
| [EconMoyanMapTest](../../tscn/test/EconMoyanMapTest.tscn) | 66 | 0 | 0 | 1 |
| [EconOrderBoardUiTest](../../tscn/test/EconOrderBoardUiTest.tscn) | 31 | 0 | 0 | 1 |
| [EconOrderTest](../../tscn/test/EconOrderTest.tscn) | 427 | 2 | 1 | 2 |
| [EconPartnershipTest](../../tscn/test/EconPartnershipTest.tscn) | 181 | 0 | 0 | 1 |
| [EconRoadDefenseTest](../../tscn/test/EconRoadDefenseTest.tscn) | 46 | 0 | 0 | 1 |
| [EconSelfCaravanSettlementTest](../../tscn/test/EconSelfCaravanSettlementTest.tscn) | 37 | 0 | 0 | 1 |
| [EconShopTest](../../tscn/test/EconShopTest.tscn) | 488 | 0 | 0 | 1 |
| [EconShopTrackRowTest](../../tscn/test/EconShopTrackRowTest.tscn) | 44 | 0 | 0 | 1 |
| [EconSquadLifecycleTest](../../tscn/test/EconSquadLifecycleTest.tscn) | 20 | 0 | 0 | 1 |
| [EconTrackTest](../../tscn/test/EconTrackTest.tscn) | 145 | 0 | 0 | 1 |
| [EconTrade2E2ETest](../../tscn/test/EconTrade2E2ETest.tscn) | 51 | 0 | 0 | 1 |
| [EconTrade2Test](../../tscn/test/EconTrade2Test.tscn) | 117 | 0 | 0 | 1 |
| [EconTradeE2ETest](../../tscn/test/EconTradeE2ETest.tscn) | 133 | 0 | 0 | 1 |
| [EconTradeTest](../../tscn/test/EconTradeTest.tscn) | 163 | 0 | 0 | 1 |
| [SaveIoTest](../../tscn/test/SaveIoTest.tscn) | 32 | 0 | 0 | 1 |
| [SquadContactTest](../../tscn/test/SquadContactTest.tscn) | 36 | 0 | 0 | 1 |

### 三组失败要分开理解

| 场景 | 复跑观察 | 接手时怎样处理 |
|---|---|---|
| `EconJoinQuestTest` | 连跑三次相同断言失败。[第 216 行](../../gd/test/EconJoinQuestTest.gd#L216)要求第 1 条赏金至少 300。实测首条 18 人为 250，后两条 25 人为 300、32 人为 550 | [入伙生成](../../gd/util/EconomyJoinUtils.gd#L219)按兵力调用[赏金公式](../../gd/util/EconomyBountyUtils.gd#L165)，[当前下限](../../gd/config/iconfig/EconomyConfig.gd#L133)为 200。先分清测试门槛和设计意图。教学读出票面与实付，不替系统补到 300 |
| `EconOrderTest` | 两次都在[城市](../../gd/test/EconOrderTest.gd#L1869)和[村庄](../../gd/test/EconOrderTest.gd#L1987)页签数失败。分别预期 3／2，实际 4／3 | 原界面另有「合伙商路」，与差一页的结果吻合。独立的 `EconOrderBoardUiTest` 本次 31 条通过。应核对实际可见内容和操作，不能为绿灯删合伙页，也不要为教程再加常驻页签 |
| `EconDispatchDialogueTest` | 两次都缺“分队正在打仗，现在派不了”的说明及返回顶层选项。测试把[分队切到 ATTACK](../../gd/test/EconDispatchDialogueTest.gd#L637)后返回空结果 | [原分队对话](../../gd/game/dialogue/AppointedHeroDialogue.gd#L22)、[派遣条件](../../gd/util/EconomyDispatchUtils.gd#L169)和真实交战时序须同场复核。单凭此测试不能断定实机在战斗中一定能或不能派遣。教学不可绕开原限制 |

## 上一稿补跑的四个场景

沿用上面的同版本 Godot 4.3 和隔离目录做法。另核 `gd`、`tscn` 与目标源码一致。四场各运行一次。下面只报告已有游戏断言，教程仍未制作。尤其是接续存档场景只有一个通过断言，不能据此推断角色隔离已经覆盖。

| 原测试场景 | 通过断言 | 失败断言 | 退出码 | 运行次数 |
|---|---:|---:|---:|---:|
| [EconSuccessorSaveTest](../../tscn/test/EconSuccessorSaveTest.tscn) | 1 | 0 | 0 | 1 |
| [EconDistressTest](../../tscn/test/EconDistressTest.tscn) | 81 | 0 | 0 | 1 |
| [EconStage6StateFinanceWarTest](../../tscn/test/EconStage6StateFinanceWarTest.tscn) | 27 | 0 | 0 | 1 |
| [EconHireE2ETest](../../tscn/test/EconHireE2ETest.tscn) | 65 | 4 | 1 | 1 |

**短雇同一笔报价如何核对**　这次酒馆出现 3 名雇佣护卫，正文买断 1728 德里，短雇 60 天，定钱 1296，每 20 天 75，满员合计 1521。实际当场扣 1296，测试期望 123。四项失败为“对话正文有买断价”“对话正文有定钱”“短雇当场扣定钱”“回话里写着定钱”。退出还出现对象泄漏警告及两项资源仍占用的错误。

- [旧测试的对话断言](../../gd/test/EconHireE2ETest.gd#L206) 与 [扣款断言](../../gd/test/EconHireE2ETest.gd#L274) 使用 `get_offer` 预期值。实际 [对话入口](../../gd/util/DialogueCustomUtils.gd#L6281) 和 [签约入口](../../gd/util/DialogueCustomUtils.gd#L6323) 分别走 [tavern_offer 和 sign_at_tavern](../../gd/util/EconomyHireUtils.gd#L103)，按兵种与启用状况选价。
- 本例可核实的是当场报价与实扣一致，测试预期值来自另一套公式。仅凭这四条失败不能断言多扣钱，也不能宣布回话完全正确。V19、V59 仍须取同一份合同的报价、实扣、入队、回话和后续费用逐项重核。示例值不得写死进任何教程。
- 前两次调查合计 **41 个不同场景、45 次进程运行**。按各场景末次运行计，37 个未报失败断言，4 个合计 9 条失败断言。回归时分清既有失败和新增失败。这里没有任何一条新教程的通过记录。

## 本次新功能教学调查

**37 个不同的原游戏场景，38 次进程运行。** 26 个补查场景，另复核前稿的 11 个场景。36 个场景无失败断言，1 个两次运行均有失败断言。数据取各场景最后一次输出，运行次数单列。沿用隔离的 Godot 4.3 工程及下方命令，核对了 `gd`、`tscn` 与 `project.godot`。本轮不重复计入前两次的运行次数。

- [全年结算场景](../../gd/test/EconLiveSettlementTest.gd#L143) 的合并条件要求守恒检查通过、自动成交至少 48 次且没有残留活动前线。365 日模拟两次结果一致。和平组 `sales=53`，状态峰值 20,072 字节。战时条件组 `sales=27`，峰值 18,968 字节。战时组仅成交次数一项就已不足。不能由这条失败推断守恒也失败、真实玩家年收入，或所有差额都是战争造成的。模拟的前线条件限第 61 至 240 天。
- 对 D26 的影响很具体。原料交付、开始生产、工坊完工、买家付款是不同节点。不能在开启常单后许诺“以后每月都能收到钱”。若目标版本仍有旧场景失败，保留原失败报告，另查是否妨碍 V67。不要为了让教学通过去放宽原测试门槛。
- `EconTaxTest` 114 条断言通过、退出码 0，退出另报对象泄漏及 2 个资源仍在使用。`EconLiveRoutesTest` 只给 `profitable=3 traded=9 fail=0`，没有通过断言数。此次仍见资源 UID 回退警告。测试只说明场景内发生的事，不能证明玩家从正式界面能到达、能理解或愿意采用。
- [本地收购](../../gd/test/EconLocalPurchaseTest.gd#L61)与[铸钱合同](../../gd/test/EconMintContractTest.gd#L9)提供可核算的两份样本，已转为 [07](07-feature-learning.md) 里的甲、己。新教学还需从正式页面走 V66、V70，不能直接拿下表填通过。

| 原测试场景 | 通过断言 | 失败断言 | 退出码 | 运行次数 |
|---|---:|---:|---:|---:|
| [EconCarrierAvailabilityTest](../../tscn/test/EconCarrierAvailabilityTest.tscn) | 18 | 0 | 0 | 1 |
| [EconChecklistSettlementTest](../../tscn/test/EconChecklistSettlementTest.tscn) | 32 | 0 | 0 | 1 |
| [EconConsignTest](../../tscn/test/EconConsignTest.tscn) | 64 | 0 | 0 | 1 |
| [EconDelivery1SecondDealTest](../../tscn/test/EconDelivery1SecondDealTest.tscn) | 27 | 0 | 0 | 1 |
| [EconDelivery2LiveWiringTest](../../tscn/test/EconDelivery2LiveWiringTest.tscn) | 16 | 0 | 0 | 1 |
| [EconDelivery2MarketCompetitionTest](../../tscn/test/EconDelivery2MarketCompetitionTest.tscn) | 8 | 0 | 0 | 1 |
| [EconDelivery2UltimateTest](../../tscn/test/EconDelivery2UltimateTest.tscn) | 20 | 0 | 0 | 1 |
| [EconDelivery3IndustriesProjectsTest](../../tscn/test/EconDelivery3IndustriesProjectsTest.tscn) | 4 | 0 | 0 | 1 |
| [EconDelivery3LiveWiringTest](../../tscn/test/EconDelivery3LiveWiringTest.tscn) | 22 | 0 | 0 | 1 |
| [EconDelivery3UltimateTest](../../tscn/test/EconDelivery3UltimateTest.tscn) | 21 | 0 | 0 | 1 |
| [EconDelivery456MasterAcceptanceTest](../../tscn/test/EconDelivery456MasterAcceptanceTest.tscn) | 16 | 0 | 0 | 1 |
| [EconDispatchE2ETest](../../tscn/test/EconDispatchE2ETest.tscn) | 77 | 0 | 0 | 1 |
| [EconDispatchRaidTest](../../tscn/test/EconDispatchRaidTest.tscn) | 97 | 0 | 0 | 1 |
| [EconFacilityAutoTest](../../tscn/test/EconFacilityAutoTest.tscn) | 104 | 0 | 0 | 1 |
| [EconIndustryTest](../../tscn/test/EconIndustryTest.tscn) | 80 | 0 | 0 | 1 |
| [EconLedgerE2ETest](../../tscn/test/EconLedgerE2ETest.tscn) | 34 | 0 | 0 | 1 |
| [EconLiveRoutesTest](../../tscn/test/EconLiveRoutesTest.tscn) | — | 0 | 0 | 1 |
| [EconLiveSettlementTest](../../tscn/test/EconLiveSettlementTest.tscn) | 94 | 1 | 1 | 2 |
| [EconLivingMarketTest](../../tscn/test/EconLivingMarketTest.tscn) | 27 | 0 | 0 | 1 |
| [EconLocalPurchaseTest](../../tscn/test/EconLocalPurchaseTest.tscn) | 45 | 0 | 0 | 1 |
| [EconMarketBgPlayerAndWorldTest](../../tscn/test/EconMarketBgPlayerAndWorldTest.tscn) | 19 | 0 | 0 | 1 |
| [EconMarketBoundaryTest](../../tscn/test/EconMarketBoundaryTest.tscn) | 1816 | 0 | 0 | 1 |
| [EconMintContractTest](../../tscn/test/EconMintContractTest.tscn) | 16 | 0 | 0 | 1 |
| [EconMoyanMapTest](../../tscn/test/EconMoyanMapTest.tscn) | 66 | 0 | 0 | 1 |
| [EconOrderBoardUiTest](../../tscn/test/EconOrderBoardUiTest.tscn) | 31 | 0 | 0 | 1 |
| [EconPartnershipTest](../../tscn/test/EconPartnershipTest.tscn) | 181 | 0 | 0 | 1 |
| [EconRoadEconomyTest](../../tscn/test/EconRoadEconomyTest.tscn) | 31 | 0 | 0 | 1 |
| [EconRoadMarchTest](../../tscn/test/EconRoadMarchTest.tscn) | 12 | 0 | 0 | 1 |
| [EconRouteSettlementTest](../../tscn/test/EconRouteSettlementTest.tscn) | 34 | 0 | 0 | 1 |
| [EconSelfCaravanSettlementTest](../../tscn/test/EconSelfCaravanSettlementTest.tscn) | 37 | 0 | 0 | 1 |
| [EconShopKeepFlowTest](../../tscn/test/EconShopKeepFlowTest.tscn) | 23 | 0 | 0 | 1 |
| [EconShopOpenTest](../../tscn/test/EconShopOpenTest.tscn) | 96 | 0 | 0 | 1 |
| [EconSquadLifecycleTest](../../tscn/test/EconSquadLifecycleTest.tscn) | 20 | 0 | 0 | 1 |
| [EconStage4WorldE2ETest](../../tscn/test/EconStage4WorldE2ETest.tscn) | 45 | 0 | 0 | 1 |
| [EconStage5IndustryProjectsTest](../../tscn/test/EconStage5IndustryProjectsTest.tscn) | 32 | 0 | 0 | 1 |
| [EconTaxTest](../../tscn/test/EconTaxTest.tscn) | 114 | 0 | 0 | 1 |
| [EconTrade2E2ETest](../../tscn/test/EconTrade2E2ETest.tscn) | 51 | 0 | 0 | 1 |

三轮按场景名去重共 67 个原游戏场景、83 次进程运行。**本轮没有重跑前两轮里所有失败的场景**，不能以本轮只有一项失败声称旧问题已经修复。三份教学回填表都从未验开始。

## 可重跑的最短命令

以下为 Linux 示例，先在隔离的目标工程根目录设置 `GODOT43` 为 Godot 4.3 可执行文件的完整路径，确保原生扩展、资源和对应导入缓存可用。无缓存先在临时副本做一次完整导入。用同一份干净前置状态分别跑修改前后版本和所有新增测试。若所用版本支持比 4.3 更新的语法，仍需按项目实际支持的引擎回归。

```bash
"$GODOT43" --version
git rev-parse HEAD
name=EconLiveSettlementTest
run_dir=$(mktemp -d)
XDG_DATA_HOME="$run_dir/data" XDG_CONFIG_HOME="$run_dir/config" XDG_CACHE_HOME="$run_dir/cache" \
  timeout 230 "$GODOT43" --headless --path "$PWD" --fixed-fps 60 --quit-after 12000 \
  "res://tscn/test/$name.tscn" >"$run_dir/test.log" 2>&1
result=$?
printf 'exit=%s log=%s\n' "$result" "$run_dir/test.log"
grep -Ei 'pass=|fail=|^ *FAIL |^ERROR:|^SCRIPT ERROR|leaked at exit|^QA war=|^QA invariant' "$run_dir/test.log"
```

将 `name` 换成表中任一场景名即可复跑。批量复核时，每个场景用新的隔离目录和日志。仅进程退出码为零仍不足够，要找到该场景的结束标记和失败数，排查超时、脚本错误、资源回退和泄漏。新增测试也要逐个有真实路径，不得在这份旧表里改成已通过。
