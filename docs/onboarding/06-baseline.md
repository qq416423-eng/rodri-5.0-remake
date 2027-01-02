# 06　接手前的游戏调查与回归基线

[回到任务书](README.md) · [接线说明](04-integration.md) · [新功能验收](05-acceptance.md)　｜　2027-01-03 02:35 北京时间

**本次核对。** 从 [806b7ad7](https://github.com/qq416423-eng/rodri-5.0-remake/commit/806b7ad7716f4918e2c7e5594c7a1d8f555d0713) 继续。[源码基线至这次修改前](https://github.com/qq416423-eng/rodri-5.0-remake/compare/85e74f774168ebb28a69632adda2ec2a9e3e7591...806b7ad7716f4918e2c7e5594c7a1d8f555d0713)有五次文档提交，涉及 16 个不同文件，只有说明和验收模板。原版调查与拟做方案分开。没修改游戏、制作安装包或完成真人验证。

## 标题和地图上的帮助

**2027-01-03 02 时段，北京时间。** 沿用下节 Godot 4.3 隔离条件。通过临时场景加载 [GameRoot2](../../tscn/game/GameRoot2.tscn)，使用原控件信号、处理方法和实际游戏对象。先检查默认无头运行，再指定 1408 × 704 的逻辑范围读取原控件矩形。第二次仅用来量布局，不能据此推断手机的安全区、手指命中或美术读感。

| 原版动作 | 实测 | 对设计的约束 |
|---|---|---|
| 从标题和普通地图各开一次游戏设置 | 两次初始都是设置页，操作手册均未显示。选第四项才看见。地图原本暂停，关闭手册回原菜单，再关菜单回地图，仍暂停，世界计数仍为 0 | 习惯去设置的人保留旧路。给新玩家独立的首屏「玩法帮助」。直达不能借关闭设置顺带写配置 |
| 阅读标题按钮边界 | 原四键 x 为 80，宽 256、高 56，顶边 y 分别 266、356、446、536。设置右边 x 为 352、y 为 446 已有测试按钮。下方提示从 y 为 608 开始 | 在原列重排五键。以顶边 266、336、406、476、546 试排，最后一键下边 602。不能往设置旁平塞一个按钮 |
| 普通地图、菜单、查看、物品 | 普通地图原菜单矩形为 (1304,16,88,108)，右上饰线从 x 为 1280 开始。墨言按钮在 (1260,220,132,38)。成就键在 (8,48) 实测 80 × 56。进其他页时节点可能仍报告可见 | 试排文字键 (1164,28,104,48)，随右上锚点和安全边移动。字号增大向左扩展。成就键的存在不能证明当前页能点到它 |
| 进村、杂货铺、布告栏 | 村里下排依次是「广场」「杂货铺」「货铺」。店内右侧说明、行情、批量操作、还原、保存和关闭已经排至 y 为 699。布告栏关闭键在 (1084,28,120,48) | 看价先指「杂货铺」。店铺不要往右侧再堆一格。用页头空位，避开货名、资金和确认。布告栏压缩标题空白，保留关闭键 |

**上表中所有试排坐标只用作初稿参考。** 新入口没有实装。制作者还要按 [01 的横屏要求](01-experience.md#横屏手机的版式和操作)测同屏文字、行高、缺口、滚动、焦点和触控边界。不能以坐标没相交替代设备验证。

## 先看再付的原版试跑

在新的隔离数据目录里从标题建角，四页均选首项，最后确认。自 (1000,800) 走[原选地点与寻路](../../gd/game/MWorldScene.gd#L3385)去[奥林塔尔村](../../gd/global/WSLocationData.gd#L1219)。出发前暂停，选村后恢复，实际到村再停。选「杂货铺」卡，找右边一种确有货、能买得起的物品。样本是苹果，标 32，店有 5。价格和品种都不能写成开局保底。

| 动作 | 结果 |
|---|---|
| 查看苹果，关详情再关店 | 显示详情，原待结算判定为否。直接回村，无交易确认，主队粮值仍为 104 |
| 重开店，选苹果、向左移一件 | 钱包仍 3000，原背包数据与移动前相同。合价变动为 −32，待结算为是。关店出现「直接关闭」「保存并关闭」 |
| 选择「直接关闭」 | 回到村里。钱包 3000，原背包未变 |
| 重开店，选同价苹果，再移一件，选择「保存并关闭」 | 回到村里。钱包 2968，背包内容改变，差额与合价相同 |

读法和操作不要混淆。看价能在这里独立完成。左移有了**待结的选择**，成交还要等原保存成功。核对[左右移动](../../gd/game/interface/ws/GoodsExchangeInterface.gd#L939)、[关窗](../../gd/game/interface/ws/GoodsExchangeInterface.gd#L1054)、[两种选择](../../gd/game/interface/ws/GoodsExchangeInterface.gd#L1256)和[确认文字](../../tscn/game/interface/ws/GoodsExchangeInterface.tscn#L311)。这一轮不包含混合买卖、换价或店钱不足。

## 市集里同时出现了什么

另一次隔离开局只查价，回村开「布告栏」。默认悬赏，当时可见悬赏、本地市集和合伙商路。进「本地市集」时钱包 3000、粮值 104。原上栏写“新手 · 卖货”“随身有 4 批货本地正收”，下方写“可卖 4 笔”。这次四个按钮分别是合收黑面包两块 205、本地家户一块 110、村里公仓一块 95、留一件卖一块 110。指向同一份面包。**有四种选法不能推出有四批货。** 本次没有按卖价。

继续点「本地收购与提货」，原上栏仍显示卖货，下方出现另一条【新手说明】教现买与留价，钱包仍 3000。查[上栏生成](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1058)与[报价构成](../../gd/util/MarketDialogueMenu.gd#L274)可见同一货号有多个方案。「新手 1/2」是另一个代码分支，本次实跑没有命中。矿场与伐木场讲解只核查了源码。改稿见[旧说明的取舍](07-feature-learning.md#原来已经有人在教的地方)。

**验证范围。** 本次各条原版路径均走到记录终点，进程退出码为 0，未见脚本错误。仍有资源 UID 回退以及退出时 RID、对象或资源未释放等诊断。这里用原信号和方法驱动，没有做真机触控、真人找路或新界面验收。三张表继续标未验。重做 [V93–V96](05-acceptance.md#看得见也让得开) 和 [P23–P26](05-acceptance.md#两种相反的失误) 时必须另交证据。

## 开局和指挥的实跑记录

**2027-01-02 17 时段，北京时间。** 使用 Godot `4.3.stable.official.77dcf97d8`，无头模式、固定 60 帧。游戏脚本与场景取上述分支，使用配套资源和导入缓存。每次用独立的 XDG 数据、配置、缓存目录。在仓库外用临时脚本实例化原场景，驱动原信号或调用处理方法，等界面和世界初始化后读取实际对象。临时脚本没有随方案提交。下表给出复现条件和观察量，可按同样步骤写正式测试。

| 原版验证 | 怎样重复 | 实际观察与设计结论 |
|---|---|---|
| 标题与创建 | 从空目录开 [GameRoot2](../../tscn/game/GameRoot2.tscn)。进设置切第四项，回标题开「继续旅程」。再进「新的冒险」，清空姓名、按完成，用骰子补名再按 | 原「操作手册」可切入。空档不显示详情按钮。空名留在编辑。第一次完成进入出身，四页选项为 5、5、2、2。首题未答时下一步禁用，末页再按完成出现确认框，确认前槽数仍为 0 |
| 两位同行人 | 前三题都取第一项，最后一题两次分取第一和第二项，确认。取 [初始队伍](../../gd/constant/CreateCharacterConstants.gd#L414)、随队身份、物品明细、粮值和暂停状态 | 两次各一槽。主角加 `wild_hero_0001` 或 `wild_hero_0002`，各两人、无伤员、3,000 德里。[黑面包](../../gd/data/bsPart/BSFoodData.gd#L23)和[腌制卷心菜](../../gd/data/bsPart/BSFoodData.gd#L218)各两件，粮值 104。此时地图暂停，左栏和野外休息区可见。不能把这组数写为全部出身 |
| 查看与存读 | 触发查看和退出。开队伍信息，看当前吃法，选普通，关闭页。用与地图菜单相同的 `GlobalSave.save(true)`，回标题，开存档列表并载入原槽 | 进入与退出查看，查看标志真、假切换，仍暂停。两次都从节俭变为普通，两项均显示 +14，未走时间时粮值 104。保存返回真，列表有选中行。重新载入仍为普通、粮值 104、一槽。这里测的是同进程读回，不代表测了系统杀进程、断电和坏档 |
| 号角和移动 | [原测试战场](../../tscn/test/TestBattleScene.tscn) 两方各 6 名 `regular_soldier_0006` 配 `horse_0001`，无英雄。正常进入可控阶段。用 `_choose_soldier` 选首名，触发号角按钮 `cpressed`，用编队卡 `choose_all()` 全选后再触发号角，再单选首名并向横向偏移 130 的目标下 `_team_move(..., false)` | 初始六人受控，零人冲锋。三次操作后 `is_charge` 为真的数量依次 1、6、5，最后首名为假、其余五人为真。空选号角隐藏。[现有提示](../../gd/game/BattleScene.gd#L2765)和[执行名单](../../gd/game/BattleScene.gd#L1678)有出入，故按 G14–G15 校正文案，保留战斗规则 |

**证据边界。** 默认战场初次只有一名可用者，不能辨别全选和部分选择，改用六人。早期存读检查的临时脚本写错返回菜单的方法名，用正确的 `_on_m_world_main_menu_back_main_menu_sign` 重跑两条路线后都读到了目标值。最后两次开局与六人场景退出码均为 0。运行日志仍有资源 UID 回退、退出时 RID、ObjectDB 或资源未释放等消息，未认定成因或断言原游戏无问题。这些检查不计入下文 67 个原回归场景。

**这一轮的边界**　1 月 2 日没有用手机手指或桌面鼠标走完输入，没有验证点击范围和排版。当时的交易、训练、战后、跨槽等说明以源码及既有测试为依据。1 月 3 日另补了上文的店铺与市集路径。下一位制作者须在真实构建重做 [V81–V92](05-acceptance.md#操作引导的验收) 和 P17–P22。三份表均保持未验。

## 读的是哪一版

初稿于 2027-01-01 02:59 北京时间起核对当时远端的 49 个分支，03:30 提交。仓库为 [qq416423-eng/rodri-5.0-remake](https://github.com/qq416423-eng/rodri-5.0-remake)，采用 `fix/market-squad-audit` 的 [85e74f774168ebb28a69632adda2ec2a9e3e7591](https://github.com/qq416423-eng/rodri-5.0-remake/tree/85e74f774168ebb28a69632adda2ec2a9e3e7591)，代码提交时间 2026-12-29 23:34:16 北京时间。它在 `0b09438a` 之后包含以下三次更新。

| 提交 | 与指路直接有关的变动 |
|---|---|
| [6e3e41b5](https://github.com/qq416423-eng/rodri-5.0-remake/commit/6e3e41b5) | 重复签约、城村竞价、遇袭、分队换岗和伤退 |
| [dc89d914](https://github.com/qq416423-eng/rodri-5.0-remake/commit/dc89d914) | 返程金、待付策略费、分队改派和缺粮循环 |
| [85e74f77](https://github.com/qq416423-eng/rodri-5.0-remake/commit/85e74f77) | 产业快售、分号跨日续发、墨言批量护航、选线和存档开销 |

**第二稿复核**　当时远端有 50 个分支。[初稿](https://github.com/qq416423-eng/rodri-5.0-remake/commit/76eb686ec6113a005e03fbdea529bab609032310) 后还有 [03556af1](https://github.com/qq416423-eng/rodri-5.0-remake/commit/03556af1f57e41728eadbab2da09c0734ea5d265)（`fix/playable-economy-29`，2027-01-01 03:34:55 北京时间）和 [127a9831](https://github.com/qq416423-eng/rodri-5.0-remake/commit/127a98319a656b554f5f978d9aba2469b425fba3)（APK 分发）。前者和经营分支的共同祖先为 `0b09438a`，此后该支仅变更了启动页、压力测试和两张食物贴图等 5 个文件，没有上述三次经营修复。后者只用于核对发布信息。本稿继续在原任务书所在的 `fix/market-squad-audit` 更新，对照源码仍为 `85e74f77`，没有合并另一条分支。

**新功能稿复核**　2027-01-02 04:15 北京时间的文档记录了对 50 个分支的复核。此前的[任务书重构稿](https://github.com/qq416423-eng/rodri-5.0-remake/commit/e661b9bee10799c7805394ccc3ccb56abaf3fbf2) 后未见更新的游戏源码。沿用同一游戏基线，补查原操作入口、无人值守的结算和地方变化，见 [07](07-feature-learning.md)、[08](08-feature-catalog.md)。所有功能名按这条游戏分支核对，尚未验证公开 APK 是否包含对应实现。

接手时用 `git log -1 --format="%h %ci %s"` 记录工作基线，并查看这之后的游戏代码变更。安装包时间、根目录旧里程碑、文档提交日期都不能替代游戏源码版本。实现前应确认当前分支包含这份修复或相应的新实现。

## 支线落在哪里才不会说错话

**怎样读这张表。** 中间列为已有逻辑，右列为[09 的演出提案](09-threads.md)。游戏里能从原入口走到哪一步，接手者按 [V73–V80](05-acceptance.md) 再实测。脚本存在、人物模板存在和玩家实际看见各是不同的证据。

| 对照位置 | 这条分支能查到的事实 | 写进剧本时怎样处理 |
|---|---|---|
| [打听选项](../../gd/util/MarketDialogueMenu.gd#L232)、[村民](../../gd/util/DialogueCustomUtils.gd#L7035)、[商队](../../gd/util/DialogueCustomUtils.gd#L6896)、[费用](../../gd/util/DialogueCustomUtils.gd#L6774) | 选别的货有候选数条件。村民消息可只给方向，商队价分进货和出手。生成回复会触及情报或报价状态 | 「两个豆字」只接玩家已得到的原话。货、来源、方向与时效分开。查教学不重新生成回答 |
| [车场需求](../../gd/util/EconomyMarketBgUtils.gd#L1292)、[同行出料](../../gd/util/EconomyMarketBgUtils.gd#L1535)、[真实成交](../../gd/util/EconomyMarketBgUtils.gd#L1744)、[车场用料](../../gd/util/EconomyMarketBgUtils.gd#L529) | 两匹布和一块蜡。搭档、补的货和实际供货者不一定相同，蓝旗可以本地现购。完工另有消耗 | 原构思中的两匹布只是起因。界面要照当前整副料和分账写。交货、完工、另买蜡分开，不保证后续买卖 |
| [周转选择](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1288)、[垫资原文](../../gd/util/EconomyMarketBgUtils.gd#L2055)、[偿付](../../gd/util/EconomyMarketBgUtils.gd#L434) | 原文说三天后奉还。实际到期还要求对方有足够现金，还后能留 120。达不到就继续等待 | 到期与收钱分开验。注明原文冲突。玩家看本人实收，不能从中读出别家钱箱或额外利息 |
| [当地见闻](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L1075)、[「细听」](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1187)、[角色入口](../../gd/game/mwBuild/specialBuild/SpecialBuildInterface.gd#L76) | 同一位置会按地点、剧情和动态条件给不同说话人。原对话展开可能记已听。特殊人物有自己的地点和权限 | 已有织户、摊主、车场或原角色能说的事，不再加一位带路人复述。详见 [04](04-integration.md) |
| [四户筹资](../../gd/util/EconomyStage5IndustryProjectsUtils.gd#L779)、[下一集](../../gd/util/EconomyStage5IndustryProjectsUtils.gd#L888)、[原卡片](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1822) | 居民有自己的钱料。棚好以后才有集日记录。上次成交可以为零 | 看见棚不等于有人买。没卖出去也可接住下一场戏，玩家在光村看进度不能就地发烛 |
| [起运](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L787)、[交付](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L811)、[留灯](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L880)、[原有场景](../../gd/test/EconCrystalRiverPolishTest.gd#L357) | 还要两支香薰蜡烛、运费、可用商路。送到且未用时才按伊莎贝拉状态分话 | 出发、在途与到站分别叙述。保留原角色对白。有没有看过托运剧情都不能代替真正交烛 |
| [工位](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1850)、[担保余额](../../gd/util/EconomyStage5IndustryProjectsUtils.gd#L1170)、[出车](../../gd/util/EconomyStage5IndustryProjectsUtils.gd#L1251)、[核算](../../gd/util/EconomyStage5IndustryProjectsUtils.gd#L1264) | 翼村出发时就决定该趟是否独立。看是否损失、卖出量、回款及带回口粮成本与工钱、下次可用款，连续两趟满足才算自立 | 撤保不追改在途车。用真实累计与当前标志说话。老木匠收回账本只是文案，村里不另付红利 |
| [队长进场](../../gd/game/MWorldScene.gd#L3841)、[三个原操作](../../gd/game/dialogue/MercenaryCommonDialogue.gd#L137)、[选「放人」](../../gd/util/DialogueCustomUtils.gd#L6392)、[按合同分流](../../gd/util/EconomyHireUtils.gd#L406)、[新版尾款](../../gd/util/EconomyStage4MercenaryUtils.gd#L680) | 临期选择放人，立即解除合同、移除对应士兵。新版尾款按结算日付，缺额仍可挂欠。续期与转买断走各自处理 | 纠正旧稿含混的“到期放人”。不把队长提到的潜在雇主当作已经签下的工作，也不把[后端候选](../../gd/util/EconomyStage4MercenaryUtils.gd#L1310)当作当前三个按钮 |
| [集合与同行](../../gd/util/EconomyStage4MercenaryUtils.gd#L1196)、[到站](../../gd/util/EconomyStage4MercenaryUtils.gd#L1249)、[分队职责](../../gd/game/soldier/MWTeamVillager.gd#L707)、[交粮](../../gd/game/soldier/MWTeamVillager.gd#L954) | 主队护运要同车同货批，途中与到站都有要求。派自己的分队护送或送粮各有原状态 | 玩家需要知道跟哪辆车、哪里算交接。失败据实说明，不能把一次跟错车写成背叛。交粮看同一趟真实转移 |
| [原剧情](../../gd/game/mwBuild/specialBuild/ModMintInterface.gd#L864)、[委托阶段](../../gd/game/MWorldScene.gd#L4401)、[日结](../../gd/game/MWorldScene.gd#L4545) | 已有委托故事，进度与逐厂结果分开，已有合并消息 | 阿洛接班后让人看哪间厂哪一炉确实运转。旧厂直接接当前结果，别重演拜师或叠第二个通知 |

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

## 第二稿补跑的四个场景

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

## 新功能稿的原游戏调查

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

三轮按场景名去重共 67 个原游戏场景、83 次进程运行。**第三轮没有重跑前两轮里所有失败的场景**，不能以本轮只有一项失败声称旧问题已经修复。三份教学回填表都从未验开始。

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
