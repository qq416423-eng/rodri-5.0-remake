# 08　新功能怎样被发现，又怎样让玩家看见效果

[任务书](README.md) · [实际演法](07-feature-learning.md) · [功能逐项回填](feature-verification.tsv) · [总体验收](05-acceptance.md)　｜　2027-01-02 16:01 北京时间　｜　制作清单，未实装教学

这张表供制作和复核。D01–D60 是按玩家问题归在一起的 60 组场景，既有新做法，也包含玩家原本熟悉的入口。它们不代表同一个版本新增了六十项功能。每行把玩家的老习惯、可用的新做法、实际后果和反例连在一起。右列指向当前玩法的实现或原测试，不能证明新教程已经接入。引号内可能是**拟写台词**。按钮、数值、权限和事件要在目标版本重新核实。

- **旧入口**优先让原本不会去翻新功能的人发现另一条路。**决定前**优先说清会花什么、失去什么。**结果处**在本人已经遇到变化时讲原因。**主动查**只在询问或本来就已接触相关人物时解释。每项只选最有用的一处先出现，后续结果留在原对象。
- 同行列出的不同动作都要验。建车、换路线、开循环属于不同决定。已有入口和已有反馈足够好的地方，给证据即可复用。S、H、A 是故事、玩法入口和成就，D 是同一功能怎样在游戏中被玩家发现，不能各做一套引导。
- 每条至少看一次适用和一次不适用的情形，实际效果要能回到同一笔账、同一对象或可验证的世界状态。遇到无证据、权限不足或尚未找到正式入口的功能，按文末处理。**不得把这张表做成玩家打勾清单。**

**哪几处值得接人物。** [09 分路剧本](09-threads.md)里，D07 让小穗犯一次难，D09、D52 让同行记得上次跟谁做成生意，D28 留给摊主、木匠和酒馆，D39 的失约有机会在下一趟得到另一种结局。D29–D32 等委托先让原故事说完。其余各行都先看原入口能否自己讲清，能用一个摆在眼前的事实说明白，就不要再请人来讲一段。

## 买货、卖货和离开后的村子

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D01 本地直卖 · 旧入口 | 带余货进杂货铺，发现店里吃不下。问「附近还有谁要？」 | 市集「随身货品快速直卖」或买卖对话。比较合收、指定买主和有条件的「留一件」。写清点买家就会卖 | 原回执列各家实收数量、合计到账和剩货。全都卖不完时不显示虚假的保留选项，失效重询 | [分单](../../gd/util/MarketDialogueMenu.gd#L274) · [快捷](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1105) |
| D02 多户现买 · 旧入口 | 店里不够，玩家还想多买。先说「问问这里谁手上还有」 | 市集「本地收购与提货」。分清可供货户、本地货量、别人排在前面的量和本人可买量。少量可选原有一件按钮 | 当次收据列实付、提走和入包。缺货不把母城库存、口粮储备或承诺给别人的货算进来 | [报价](../../gd/util/EconomyLocalPurchaseUtils.gd#L120) · [数量](../../gd/util/MarketDialogueMenu.gd#L569) |
| D03 留价和抢货 · 决定前 | 柜上凑不齐，或上次同一种货被别人先买。问「你最晚什么时候用？」 | 在有效货品详情比现买、按市价凑和加价凑。按实际可选批量算整笔押款。出价高优先，同价按先后 | 原单列本次收了多少、还等多少。只在可核时说为何落后，不许诺加价就能买齐。已够用可不留价 | [选法](../../gd/util/MarketDialogueMenu.gd#L661) · [竞价](../../gd/test/EconLocalPurchaseTest.gd#L93) |
| D04 查单、提货、续期 · 决定前 | 离村后包里没有刚买的货，或原单快到期 | 「我的收购单」异地可查。回原地才可提货或撤余单。大地图「商贸」可按单设自动续期，说明继续等的条件 | 看柜上实物、未用押款、到期或新期限。退余款不退已交货，不能靠翻页续，续期也不自动取货 | [期限](../../gd/util/EconomyLocalPurchaseUtils.gd#L249) · [原地办理](../../gd/util/MarketDialogueMenu.gd#L637) · [开关](../../gd/game/MWorldScene.gd#L12896) |
| D05 村里留货与本地生产 · 结果处 | 普通村可预订当地特产。玩家下次回来想知道货从哪儿来 | 在收货记录认出是当地新产、在场商队还是本地余货。只有来源明确才说「这一件留在了村里」 | 确实分货才讲分到村里会少运一件进城，不推断全城一定涨价。铁锚村盐户须看实有余粮与生产条件 | [分货](../../gd/util/EconomyLocalPurchaseUtils.gd#L44) · [总量](../../gd/test/EconLocalPurchaseTest.gd#L159) |
| D06 织棚、货栈与夜市 · 结果处 | 卖蜡、反复来买布或运货返乡后，街上有了变化 | 市集「驻地见闻与兴衰 → 细听」和「地方生计与托管」。织机缺料、仓满、缺钱分开。夜市要灯匠领蜡，货栈要看实际到站和回货 | 见闻记日期、实际支付工钱、工作或停复工。前后两条消息无可核关联时并列，不抢同行功劳。单次卖蜡不保证开市 | [日结](../../gd/util/EconomyLocalDirectTradeUtils.gd#L785) · [复工](../../gd/util/EconomyLocalEvolutionUtils.gd#L243) · [见闻](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1137) |

## 情报、报价和老跑商路线

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D07 打听与核实 · 旧入口 | 见村民或商队想问价，连续听见同名货，或者想指定品种 | 「打听行情」有多种候选才指「问指定货」，另有问这一路、最近缺什么。村民多报方向，商队有买卖价。分清免费、付费核实范围与实扣。没消息可离开 | 情报册区分时间、来源、方向或报价。两人说同货可以成立。不把问来的收货价当进货价，不给真假印章，不将过期消息当现价 | [选项](../../gd/util/MarketDialogueMenu.gd#L232) · [入册](../../gd/util/DialogueCustomUtils.gd#L6906) |
| D08 行情与行情变化 · 旧入口 | 带货到陌生地方，看到箭头却不知道该看谁的价 | 据点或杂货铺「行情」看已知信息。本地市集「今日货品行情」点货看缘由。对照同一地、货号、买卖方向和日期 | 展示实际能以何价买卖及数量。看涨、旧价、风声都不等于有人愿意全收。没亲见的异地不透底 | [行情](../../gd/game/interface/ws/EconomyMarketInterface.gd#L125) · [本地](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1126) |
| D09 紧缺合交、同行、清仓 · 决定前 | 市集缺一件自己手上没有的货，或正好有人清仓、压货、缺周转钱 | 车场要两匹亚麻布和一块蜡，按原单比较独交、同行实际补哪件及各自分成。清仓看批价。商号周转另查折价接盘、转介邻城、垫资周转 | 同单核收据、先交者和本人实收。无压货不教接盘，转介要亲自交货。垫资本金可能延后归还，到期不等于入账 | [报价卡](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1232) · [办理](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1318) · [周转](../../gd/util/EconomyMarketBgUtils.gd#L1983) · [还款](../../gd/util/EconomyMarketBgUtils.gd#L434) |
| D10 断路急收 · 结果处 | 快速直卖见到「急」，或某趟商队受阻 | 说清缺的是哪地哪种货和当前可交量。只有受影响的未补份额、买家有余款时才按实际报价解释加价 | 回执单列原实收里已经包含的急收加价。缺口补完或撤牌后复查，不能承诺所有卖家、全地图或永久加价 | [缺口](../../gd/util/EconomyLocalDirectTradeUtils.gd#L376) · [上限](../../gd/util/EconomyLocalDirectTradeUtils.gd#L498) · [实收](../../gd/util/MarketDialogueMenu.gd#L330) |
| D11 订单、执照与急单 · 旧入口 | 玩家继续从杂货铺往别城卖货，想「这一路还有谁付赏钱」 | 有订单的城市布告栏看目的地、期限、件数、押金和执照。原接单条件不够就显示还差哪项。急单单看剩余日数 | 按原目标杂货铺实际交货看进度、返押和赏金。放弃或过期查真实损失。市集急收、普通直卖都不能冒充完成这张订单 | [订单](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L516) · [条件](../../gd/util/EconomyOrderUtils.gd#L374) · [急单](../../gd/util/EconomyOrderUtils.gd#L836) |
| D12 商队捎货 · 旧入口 | 有余货却不愿绕路，刚好遇到可托货的商队 | 在该队对话看捎哪批、几件、去哪里、抽成和丢货风险。不能让玩家误以为能自选任意货和路线 | 按该单查看是否已经移出背包、是否结款。旧按日结的单与绑定实车的单分开，实车只到站或确认损毁才结 | [报价](../../gd/util/EconomyConsignUtils.gd#L222) · [结算](../../gd/util/EconomyConsignUtils.gd#L317) |

## 商队、商路和自动化

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D13 雇车或指定路线 · 旧入口 | 亲自跑完一趟还想再跑，或第一次打开商贸总览发现没有车 | 小结给「下趟谁跑」。市集「商队与托管 → 自建商队」比较雇领队和指定货物与路线。列车马费、周转金、底价、出发地和剩余现金 | 按车号核对登记和付款。车成立却没发车时在本车报告看缺货、无可行路线或钱不足，不能触发假回程 | [入口](../../gd/util/MarketDialogueMenu.gd#L334) · [指定](../../gd/util/MarketDialogueMenu.gd#L739) · [实扣](../../gd/util/EconomySelfCaravanUtils.gd#L470) |
| D14 常跑与停止 · 旧入口 | 车回原点待命，又去看雇领队。先问「要让这辆再跑吗？」 | 原地符合条件显示「常跑」。地图「商贸」的自动循环管同一辆车。解释关循环、返航、召回全部与结回的区别 | 实际新一趟装货出发才记续跑。查本车货和钱，无利可等。核对另一辆仍在外时召回影响范围与待领款 | [常跑](../../gd/util/EconomySelfCaravanUtils.gd#L607) · [循环](../../gd/game/MWorldScene.gd#L12819) · [召回](../../gd/util/EconomySelfCaravanUtils.gd#L624) |
| D15 策略、调度费与改路 · 决定前 | 商队受阻，或扩张后相同一趟带回的钱少了 | 市集原车或「商贸」看稳健、急行和重甲策略，解释实际费用和风险。列在役车数与有效托管、分号。当前趟与下趟分开 | 出发锁费，回家核本次实扣。自动选线可因拥堵、断路和无利改变，固定合同不宣称自动改线。无事故不能证明省下战损 | [锁定](../../gd/util/EconomySelfCaravanUtils.gd#L869) · [收取](../../gd/util/EconomySelfCaravanUtils.gd#L1158) · [换线](../../gd/util/EconomySelfCaravanUtils.gd#L1276) |
| D16 英雄接管与交班 · 旧入口 | 已有车和空闲的分队，或本人想把带车的英雄调回来 | 查原车、起点、空闲、巡逻和接战条件。可用时从原车或分队对话接管或交给普通领队。先讲占用和交班后会开常跑 | 核同车原货、领队变更、队伍恢复状态。检查同车循环状态和停用位置。带车与随车护送分开。接战或在途受限时不能借交班脱战、跳过路程或复制英雄 | [对话](../../gd/game/dialogue/AppointedHeroDialogue.gd#L968) · [交班](../../gd/util/EconomySelfCaravanUtils.gd#L242) · [接管](../../gd/util/EconomySelfCaravanUtils.gd#L536) |
| D17 回程货和周转款 · 结果处 | 卖出后钱包没涨，车却又显示有货 | 看同车同趟报告。去程已卖、没卖掉的旧货、返程新买的货分列。钱在车上仍要留返程金和应付费 | 实际回货交割或结回后才写到账。返程货没人收就显示原处理地点，不把整车现金、累计售款或货值当作净赚 | [到站](../../gd/util/EconomySelfCaravanUtils.gd#L772) · [保留](../../gd/util/EconomySelfCaravanUtils.gd#L887) · [回货](../../gd/util/EconomySelfCaravanUtils.gd#L952) |
| D18 合伙出资与压货 · 旧入口 | 看到有人愿意带货远行，自己不想买车 | 布告栏「合伙商路」说明出资、运费、消息日期、同行先后。压货时只列当下可选的等、改道、去目的地提或赠余货 | 看投入、实售、压货和结单实收。转卖旧价是估算。余货去向和再次运费要核，不能写成已购自建车 | [出资](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1954) · [余货](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1980) · [结清](../../gd/util/EconomyPartnershipUtils.gd#L289) |
| D19 留资开分号、补缺与续发 · 旧入口 | 合伙已售清且当前可开分号。先问「这次拿走多少，留下多少？」 | 对比全收和留资。已有分号看本城优先顺序及实际补缺，再看「商贸 → 自动续发」。先讲自动收回和随后可能再出资 | 实售次序、补缺次数、领取旧款和新支出分列。分号不等于自建车。多分号共享可发的行程，不能承诺一城一趟同时走 | [留资](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1992) · [补缺](../../gd/util/EconomyPartnershipUtils.gd#L160) · [续发](../../gd/util/EconomyPartnershipUtils.gd#L363) |
| D20 地方托管 · 旧入口 | 经常回同地周转，或以为托管会替自己搬走柜台货 | 市集「商队与托管 → 地方生计与托管」。说明本地代做有条件的买卖，先交预算。可看 30 天、续签与主动停用 | 查已用额度、实际买卖、账面款和退回。没找到合适交易不编造收益。不代提私人物品，不把续签按钮当本期退款 | [入口](../../gd/util/MarketDialogueMenu.gd#L479) · [续签](../../gd/util/EconomyLocalEvolutionUtils.gd#L567) · [交易](../../gd/util/EconomyLocalEvolutionUtils.gd#L600) |

## 店铺、批货和生产

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D21 货铺与杂货铺 · 旧入口 | 来同一座城反复卖货，想有个地方留货 | 原地点卡「货铺」看租金、货架和钱箱。摆货、取回、扩容和压货清理都看实际件数。卖不动时说明原亏本清理条件 | 看货架数量、已售、钱箱和亲自取回的钱。摆上架不算收入，开清理计划不等于全部已售 | [开店](../../gd/game/interface/ws/EconomyShopInterface.gd#L230) · [货架](../../gd/game/interface/ws/EconomyShopInterface.gd#L1196) · [清理](../../gd/game/interface/ws/EconomyShopInterface.gd#L1351) |
| D22 开张、掌柜与特殊买主 · 决定前 | 铺子已摆货，第一次看见顾客在等，或疑惑人走后谁照看 | 「开张」前说明世界时间会走。有无掌柜时谁成交、工钱从哪扣。只在实际出现时说明押价和包圆的风险与分账 | 原收场查卖掉的件数、钱箱前后差和掌柜进货。关铺、重开、日结不重复入账。特殊客人不能预告必来 | [时钟](../../gd/game/interface/ws/EconomyShopInterface.gd#L644) · [开张](../../gd/game/interface/ws/EconomyShopInterface.gd#L812) · [结算](../../gd/util/EconomyShopKeepUtils.gd#L151) |
| D23 铁匠行会批购 · 旧入口 | 老玩家在大陆城市寻找多把同款武器 | 在原装备买卖处提示有批次可查。退回布告栏 → 本地市集 → 商队与托管 → 铁匠行会批购。讲本城本旬档期、三把单手剑整批价和农具预留 | 核本城实交、收款和本旬已满。没有对应行会、钱不够、村庄和岛上不许诺批货，不把单一批次扩写成任意装备定制 | [地点](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2210) · [批购](../../gd/util/MarketDialogueMenu.gd#L786) · [跨旬](../../gd/test/EconLocalPurchaseTest.gd#L256) |
| D24 领地产业、风口与快售 · 决定前 | 自有产业出现短期机会，或成品积压 | 原产业界面比较继续生产、可选的赶工或追风动作、商队快售。按实际场所分别讲工资、维护、耗材、折价和可售量 | 核生产日结、实际卖出量与实收。快售看买方承接力，不把全库存估值当到账。领地产业和主矿场、主伐木场不能借用对方按钮 | [产业](../../gd/game/interface/ws/EconomyIndustryInterface.gd#L249) · [结果](../../gd/game/interface/ws/EconomyIndustryInterface.gd#L1087) · [场站](../../gd/util/EconomyFacilityAutoUtils.gd#L349) |
| D25 矿场与伐木场减负 · 旧入口 | 反复补粮修工具，或者到现场才知道停产 | 在原场地管理处按可用等级比较自己管、允许紧急补给、工头与全权托管。先列解锁差距、每天费用、抽成、何时暂停与怎样接管 | 核实际支付、补给、库存、销售与剩下的工作。缺钱、积水、缺支撑或矿脉条件等分别说，托管不保证不停工 | [资格](../../gd/util/EconomyFacilityAutoUtils.gd#L505) · [伐木日结](../../gd/game/MWorldScene.gd#L8771) · [矿场日结](../../gd/game/MWorldScene.gd#L10972) |
| D26 本城工坊、常单与管家限额 · 旧入口 | 手里有原料，或完工后迟迟没有收到钱 | 「合伙商路 → 本城工坊」按实际工艺看原料、燃料、买家和工钱。比较常单、工匠单、管家限额、停续与回收条件 | 区分已收料、在制、待付款、租用中、归还、销售。停续不取消已开工的批次。限额会保护留用物资，也可能挡住新单 | [工坊](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1702) · [限额](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2157) · [阶段](../../gd/test/EconLiveSettlementTest.gd#L179) |

## 本地项目、铸钱和通商

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D27 工程、材料与修缮 · 结果处 | 路线耗时、当地项目暂停或原有工程出现修缮需要 | 布告栏「合伙商路 → 产业与工程」。先看现有建议及低成本试法，再核出资、实木、有效状态与修缮条件 | 建设、投入使用、维护分别报。新桥缩短的天数只认实际受益路线报价。既有借款按本债务看余额、到期和实还，不创建贷款按钮 | [项目](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1627) · [执行](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2080) · [路线](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1971) |
| D28 四户拼棚、灯火与养村 · 主动查 | 德拉当地居民有实际需求，或玩家已到翼村看见缺口 | 「合伙商路」看裁布、四户出资拼棚、翼村担保工钱。德拉赶过一次集才可能托车送两支香薰蜡烛，另付运费。蜡块不行 | 集日零销量也算办过。送达前不演酒馆回话，到店要看谁在。翼村撤回未用担保和撤保后连续两趟合格分开，撤保前已上路那趟不算 | [地方卡](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1822) · [原结果](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2105) |
| D29 炉火传人 · 旧入口 | 原铸钱厂再次收锭、取钱或添料。老厂满足业绩却仍手动 | 「委托」对比手动、自备料回炉汇款、全托管。按当前业绩逐步生效，签一次影响全部自有厂，先说明工钱与保底 | 本厂上次日结列实际调料、成锭、工钱、实汇和停炉原因。跨厂累计业绩不能当成本厂有木。取回印信只改后续操作 | [章节](../../gd/game/mwBuild/specialBuild/ModMintInterface.gd#L855) · [业绩](../../gd/game/MWorldScene.gd#L4401) · [汇款](../../gd/game/MWorldScene.gd#L4525) |
| D30 铸额与下一炉急铸 · 决定前 | 有铜锭却等铸额，或手头缺现钱 | 「委托 → 市场与铸额」仅在可用城市比较足色与下一炉急铸。显示当前铸额、价格压力、恢复和撤回条件 | 看本城真正铸出的量和之后的恢复变化，实际本地成交才解释补额。发令不算已经铸出，不能教成无限加价 | [说明](../../gd/game/mwBuild/specialBuild/ModMintInterface.gd#L815) · [急铸](../../gd/util/EconomyMintMarket.gd#L60) · [恢复](../../gd/util/EconomyMintMarket.gd#L176) |
| D31 缺木代购 · 结果处 | 全托管已生效，却因缺燃料停下 | 先看场内可调余量和保底，再问是否「允许缺木时买木」。核本城可售木、钱包留款、价格上限与当天已购量 | 报告这次买到几份、谁付钱、哪间厂用了。缺铜、无可售木、留款或限价挡住时不许诺复工。关闭不撤已买木料 | [开关](../../gd/game/mwBuild/specialBuild/ModMintInterface.gd#L860) · [买木](../../gd/util/EconomyMintMarket.gd#L190) · [使用](../../gd/game/MWorldScene.gd#L4483) |
| D32 家户赊购和坏账 · 决定前 | 收到的铸款比新铸额扣工钱后还少，或当地家户差钱买货 | 「市场与铸额」看允许家户赊购的范围。解释暂留、实际动用、退余款、可能收息和坏账。要停请看停止新垫款 | 按本城账列未用款、欠款和实偿。授权、暂留、买到货、偿还分开。关新垫款不等于收清旧债。城库垫资另算 | [暂留](../../gd/util/EconomyMintMarket.gd#L96) · [实际赊购](../../gd/util/EconomyMintMarket.gd#L124) · [回款](../../gd/util/EconomyMintMarket.gd#L150) |
| D33 城库与盟商垫款 · 决定前 | 看财政时发现城库有钱却不够用，或手中有到期垫款 | 「合伙商路 → 财政与通商」分清账面和可用。核查立账不造钱。垫款先列对象、当场支出和约定日，再说明收回要看余款 | 到期申请后写实际收到和债务余额。城库余额不归玩家，不承诺到日全偿，不与工程借款、赊购混算 | [财政](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1527) · [实付](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2136) |
| D34 通商、证件与管制 · 决定前 | 一趟亚麻布生意遇限行、报价有关税，或在谈通商 | 只按眼前路线比较通商证能否放行、协议能否减免及有效期。报价同时列仍需承担的费用。按原两地商誉和控制状态判断 | 标哪一段、哪种货、哪天生效。核实际通行、应税项与已收税额。免税不代表所有口岸开放或所有商品免税 | [资格](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1607) · [线路](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1971) · [条款](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2166) |

## 领地、征募和合约

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D35 钱粮、税率与幸福 · 结果处 | 工资日钱包变少，或自己村庄的收入不合预期 | 原队伍信息 → 税收详情 → 经营账本，看欠款是否已经算入。自有村按实际入口找税务官，比较各档税率和幸福变化 | 选择后回村看当前档位，下期看实收。账本不能直接改税，预测不能当已入账。不要向无领地者推税务操作 | [账本](../../gd/game/interface/ws/IncomeDetailInterface.gd#L1) · [税务官](../../gd/game/dialogue/ModTaxOfficerDialogue.gd#L33) · [权限](../../gd/util/EconomyTaxUtils.gd#L65) |
| D36 加入王国、授封与买村 · 主动查 | 领主拒见、入伙任务进行中，或已有身份想经营一块土地 | 找有资格的原领主或国王看真实条件。分开讲入伙、授封、买村及退国会失去什么。付款前看总价与保留款 | 核实际归属和权限才指出产业入口。宣誓后可能无地可封，不能把加入写成必得村庄或替人退出势力 | [加入](../../gd/game/dialogue/LordDialogueBase.gd#L158) · [买村](../../gd/game/dialogue/LordDialogueBase.gd#L874) |
| D37 村庄募兵与匀粮 · 旧入口 | 广场人手不足或分队也在当地补员。断粮的人在村里看到匀粮 | 本地市集 → 商队与托管 → 本地募兵池。主队与分队共用名额，按原可招数量计。匀粮是把自己的粮交给村庄 | 列实际新兵、付款、本地剩余。重读不刷新额度。匀粮分列口粮减少、地方变化和关系，自己没粮绝不当救济推荐 | [村募](../../gd/util/MarketDialogueMenu.gd#L447) · [入口](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2219) · [匀粮](../../gd/util/EconomyDistressUtils.gd#L59) |
| D38 普通兵、短雇、买断 · 旧入口 | 广场招人太慢，或酒馆有可签佣兵。老队长带来临期合同 | 在同等人数与相同周期下列能立即到位的人、当场费、下次应付、后续养兵及到期安排。比较买断、短雇和慢慢培养 | 续雇、当场放人、自然到期、转买断分开。新版提前放人也要算尾款。用本份合同实价和实到人数，不给固定倍数 | [报价](../../gd/util/EconomyHireUtils.gd#L103) · [签约](../../gd/util/EconomyStage4MercenaryUtils.gd#L378) · [对话](../../gd/util/DialogueCustomUtils.gd#L6323) |
| D39 接别人的护运 · 旧入口 | 玩家习惯找悬赏却暂不想追敌，有真实可接的护运 | 合伙商路「佣兵护运」看自己要去哪集合、跟哪一队、计酬、改道和放弃后果。和雇护卫、派自家分队护车分别解释 | 按同车同货批记录集合、同行、到站和实付。只在终点附近可能领不到钱。绕路看减费和时限，缺委托不画空目标 | [护运](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1869) · [选择](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L2015) · [到站](../../gd/util/EconomyStage4MercenaryUtils.gd#L1249) |

## 英雄分队、军师与战场

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D40 原生分队与名单 · 旧入口 | 老玩家又去找墨言任命，或以为候选只有第一屏八人 | 安全大地图「分队」先看能独立带队的随行英雄，提示名单可以滚动。分清主队内部分组、单独出发与带兵离队。进阶军令另验权限 | 实际新分队、主队减少的英雄和随兵、原岗与口粮可查。能点到第 9 名以后。没有墨言也能任命，不能承诺无限队伍 | [任命](../../gd/game/MWorldScene.gd#L12543) · [登记](../../gd/util/DialogueCustomUtils.gd#L2745) · [长列表](../../gd/game/interface/DialogueOptionInterface.gd#L35) |
| D41 分队差事与战利品 · 旧入口 | 有空闲分队却仍亲自跑差事，或队伍获胜准备回来 | 点己方分队的「派遣」或「差事」。按原条件看押运、守店、清剿的时长、收入上限及占用。已有战利品时才解释收缴 | 看该差事进度、实付、取消或恢复。检查同一英雄不能同时带车做差事。收缴按实交物品记录，不重复造战利品 | [收缴](../../gd/game/dialogue/AppointedHeroDialogue.gd#L31) · [差事](../../gd/game/dialogue/AppointedHeroDialogue.gd#L694) · [选择](../../gd/game/dialogue/AppointedHeroDialogue.gd#L757) |
| D42 军师令与点选目标 · 旧入口 | 有墨言，玩家反复叫整队跟自己走，其实只想派一队接应 | 地图「军师令」先选己方，再点真实目标。友队支援、敌队追击或原地巡逻、城村休整或避领主巡逻。只列此目标可执行的动作 | 标谁去、去哪里、何时到。点空地、目标离场、视野外或取消不补发旧令。巡逻当前位置不等于一直追敌 | [实机动作](../../gd/util/EconomyMoyanCommandUtils.gd#L567) · [目标](../../gd/game/MWorldScene.gd#L12454) · [条件](../../gd/game/soldier/MWTeamVillager.gd#L707) |
| D43 送粮与就地补给 · 旧入口 | 名册里某队快断粮，玩家想亲自赶去 | 有余粮的队给另一队送粮，或让缺粮队去休整。先看方向、自留量、距离、余额及本地库存。自动调度和手令分开 | 同一命令对两边实交前后粮。被挡的命令、已取消或未会合不报交付。补给地买粮看真实费用，不能据粮值上涨推断收到玩家指令 | [交接](../../gd/game/soldier/MWTeamVillager.gd#L955) · [中途变化](../../gd/test/EconMoyanMapTest.gd#L239) · [协同](../../gd/util/EconomyMoyanCommandUtils.gd#L737) |
| D44 接防、轮换、借还兵 · 决定前 | 一块巡区有人受伤，又不能一直空着 | 点目标友队分别比较「接防该队巡区」「替岗 → 养伤 → 换回」「借出至多五兵 · 留五兵」和原队归还。解释谁暂离、谁留下 | 按会合、接防、休整、返回逐步报告。借兵核来源和实际归还，缺粮或改令须解释哪一步中止。不能冒充从矿洞征新兵 | [友队](../../gd/util/EconomyMoyanCommandUtils.gd#L584) · [轮换](../../gd/game/soldier/MWTeamVillager.gd#L974) · [中断](../../gd/test/EconMoyanMapTest.gd#L283) |
| D45 随车护送和道路救援 · 旧入口 | 刚见自己一条商路受阻，或前车发出求援 | 自建商队页有合格另一支分队才介绍随车护送。军师令按可见目标接应。说明这会占用队伍及其自己的粮，带车英雄不能兼作自己的护卫 | 分开写出发、实际会合、护卫是否参战、威胁解除与恢复原岗。普通胜场不改写无关路线。结束护送回原名册确认 | [随车](../../gd/util/MarketDialogueMenu.gd#L386) · [资格](../../gd/game/soldier/MWTeamVillager.gd#L605) · [遇袭](../../gd/util/EconomySelfCaravanUtils.gd#L1037) · [结束](../../gd/game/MWorldScene.gd#L12625) |
| D46 姿态、锁定与一键调度 · 决定前 | 多支队分散，逐个操作太慢，有一支必须守原岗 | 原「军情」比较全军姿态与仅本次批量调度。按可用按钮区分补粮休整、护航、附近合围、归拢。先看可动与跳过对象，名册锁定另列 | 回到名册查这次实际派出、跳过原因及到达。锁定能保护安排，不因看提示清锁。不同命令各有筛选，不能默认人人到场 | [军情](../../gd/game/MWorldScene.gd#L12648) · [姿态](../../gd/util/EconomyMoyanCommandUtils.gd#L667) · [批量](../../gd/util/EconomyMoyanCommandUtils.gd#L915) |
| D47 分队自己做的事 · 结果处 | 没有手动下令，巡逻队却转向、暂退或有人补位 | 在真实分队任务旁标来源和当时已知原因。只在原逻辑触发时说明自主援护、伤退、补给、军师协调与复位 | 对照原任务和真实返回。兵少不一定是受伤。粮不足、被占用或敌队离开时不宣称已救到，也不泄露侦察外目标 | [巡逻](../../gd/game/soldier/MWTeamVillager.gd#L489) · [伤退](../../gd/game/soldier/MWTeamVillager.gd#L820) · [护商](../../gd/util/EconomyMoyanCommandUtils.gd#L823) |
| D48 悬赏、布阵与手机操作 · 决定前 | 从普通遭遇转去揭榜，或战斗中不清楚刚才控制了谁 | 领奖先核本人主动接的目标和期限。布阵到开战、手指框选、强制移动和移动攻击都用原控件反馈。点号角前讲清是全军冲锋 | 战场看真实选中对象和命令。复盘把胜负、伤亡、领赏分开。隐藏控件、观战或特殊战斗不教不可执行操作 | [悬赏](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L278) · [作战](../../gd/game/BattleScene.gd#L2766) · [结赏](../../gd/util/EconomyBountyUtils.gd#L1) |

## 变化不在新按钮上的玩法

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D49 跑商小结与本城关系 · 结果处 | 刚做完原杂货铺跨地交易。明明货赚了，钱包却少了 | 小结把买入、卖出、商品差额、期间其他收支分开。跨城盈利时只在原规则实际改变后提示目的城关系，同城当日重复有上限 | 到有杂货铺的城市看「行商」档位。亏本也可完成一趟。同日另一笔不能虚报又加关系，更不能把关系变化说成发现金 | [小结](../../gd/game/interface/ws/EconomyTripSummaryInterface.gd#L4) · [关系](../../gd/util/EconomyTrade2Utils.gd#L346) · [城市](../../gd/game/mwBuild/LocationInfoPanel.gd#L230) |
| D50 熟客到底便宜在哪 · 结果处 | 本城关系变动后再次租铺、问价、托货或看高阶订单 | 先看当前原报价是否使用了相应城市档位。能证实同条件差额才写「本次按熟客条款」。解释履约、违约和久未往来的影响 | 租金、抽成、核实费和接单资格各查实际适用城市。只变关系没变档，就说关系变化，不说全部东西打折 | [报价](../../gd/game/interface/ws/EconomyShopInterface.gd#L1168) · [实扣](../../gd/util/EconomyShopUtils.gd#L1001) · [待遇](../../gd/util/EconomyTrade2Utils.gd#L306) · [租金](../../gd/util/EconomyShopUtils.gd#L380) · [抽成](../../gd/util/EconomyConsignUtils.gd#L218) · [消息费](../../gd/util/DialogueCustomUtils.gd#L6546) |
| D51 货性、载具和路上遭遇 · 结果处 | 交易页负重条变色，或携带易坏、沉重货品时路上出现抉择 | 比较马市载具、减货与继续走。看本队负重及移速明细。遇到事件才列当前可选项、所需代价、可否稍后。说明怎样回到原事件 | 载重增加不保证提速，徽章不代表新商队。核本次实扣、货损、士气和情报。不得展示隐藏概率、强行触发事故或保证有兵一定躲过 | [负重](../../gd/game/interface/ws/GoodsExchangeInterface.gd#L239) · [速度](../../gd/game/soldier/TeamInfo.gd#L478) · [物品](../../gd/game/interface/soldier/EquipmentDetailInterface.gd#L83) · [事件](../../gd/game/interface/ws/EconomyRoadEventInterface.gd#L240) · [结果](../../gd/util/EconomyTrade2Utils.gd#L833) |
| D52 同行竞争与人物记忆 · 结果处 | 织户或车场已有交易，或在相应地点真的遇到蓝旗阿岚 | 从原人物或「细听」查看上次谁交了什么。独交、分交、另找搭档、拒绝各按原事实接话。没有这段经历就从陌生人开始 | 核收据、分成、修篷完工。蓝旗补货也可能来自当地现购。其他搭手者不能冒名。本人选择影响倾向，未保证下一次伙伴或报价 | [分交](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L715) · [酒馆](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L1273) |
| D53 熟悉的英雄换了招法 · 主动查 | 只有征伐骑士原对话已满足相应剧情、选项真实出现时，才帮老玩家认出新入口 | 在原对话承接「有人想了解你」。不提醒去旧地点等队伍刷新，不在版本摘要提前剧透人物、结局或坐标 | 看当前本人选择、实际入队和旧档兼容。人在队时不重复招，未满足时不出现隐藏提示 | [真实入口](../../gd/game/MWorldScene.gd#L3288) · [条件](../../gd/game/dialogue/ModHero0003Dialogue.gd#L289) · [旧档](../../gd/data/wsInfo/WSData.gd#L854) |
| D54 目标追踪与过期 · 旧入口 | 有接过的事却找不回，或队伍、商队、合同塞满屏幕 | 首次明确追踪后在原面板短说「点标题收起，点一行看详情」。关窗回原滚动位置。已满时只在页头提供主动查看 | 同一目标在路单与原追踪区不重复占位。核失效、过日、读档和已折叠情形。展开不重做订单、不改截止时间 | [行详情](../../gd/game/interface/ws/EconomyTrackPanel.gd#L322) · [折叠](../../gd/game/interface/ws/EconomyTrackPanel.gd#L342) · [目标](../../gd/util/EconomyTrackUtils.gd#L1) |

## 装备、队伍和老档的收尾

| 主题与首选位置 | 玩家在原来哪里遇到什么 | 新办法和决定前的取舍 | 效果在哪里，什么不算 | 来源举例 |
|---|---|---|---|---|
| D55 村庄锻造与城里批购 · 旧入口 | 玩家想照着手中已有的装备再做几件，或找不到村庄里的铁匠 | 确有权限时从原村庄铁匠对话查锻造。原可用背包装备、数量、合价与 D23 的固定剑批次分开 | 核最终实扣和对应装备增量。锁定、无可用样品或财力不足不造成功。不能在所有城市显示村庄锻造 | [对话](../../gd/game/MWorldScene.gd#L4765) · [合价](../../gd/game/mwBuild/specialBuild/ModForgeInterface.gd#L224) |
| D56 给随行私卫分发装备 · 旧入口 | 背包有装备，玩家在逐一查看私卫 | 原分发页先说当前槽位、适用私卫、可分件数和未锁定物品。没有私卫或没有对应装备时不推销 | 核背包减少、实际分配件数与接收对象，不能把私卫总人数当成全部换装人数。相同名称和不同品质分别验证 | [打开](../../gd/game/MWorldScene.gd#L5750) · [筛选](../../gd/game/mwBuild/specialBuild/ModEquipDistributeInterface.gd#L206) · [确认](../../gd/game/mwBuild/specialBuild/ModEquipDistributeInterface.gd#L309) |
| D57 队内分组、排序与成长 · 旧入口 | 玩家想调整主队，却点进大地图分队，或换英雄后没看清当前对象 | 队伍管理的排序、分组、升级和原有重置入口按当前对象说明。重置前只标原代价与确认路径，不能代点 | 保存后核名单、选中的人和实际技能变化。预选或取消不算已调整。主队排序不产生地图分队 | [成长](../../gd/game/interface/TeamManageInterface.gd#L353) · [排序](../../gd/game/interface/TeamManageInterface.gd#L490) · [分组](../../gd/game/interface/TeamManageInterface.gd#L522) · [重置](../../gd/game/interface/TeamManageInterface.gd#L570) |
| D58 俘虏与场地用工 · 决定前 | 想腾出队伍空间，或派完人不明白工资和人数去哪了 | 在有权限的监狱看存入、带回。矿场与伐木场看可派人员、容量、口粮、工具和召回。分开说普通工人、兵员和不能派的对象 | 核随队、关押、在场名单和实际工资扣款。派出不代表免饷，伤亡和走失按真实结算，不承诺都能原样带回 | [监狱](../../gd/game/MWorldScene.gd#L3767) · [伐木](../../gd/game/MWorldScene.gd#L8196) · [矿场](../../gd/game/MWorldScene.gd#L10533) · [工钱](../../gd/game/mwBuild/specialBuild/ModWageSystem.gd#L163) |
| D59 经营谢幕与继续 · 主动查 | 已有长期经营实绩，想知道可以怎样收尾 | 在「合伙商路 → 经营谢幕」按实际可见的经营记录说明达成条件和未结事项，仍可正常经营。未达条件时只讲公开条件 | 仅有巨额财富不算完成。达成也不强行卸任、清空资产、结束游戏、增加教程成就或自动另存 | [入口](../../gd/game/interface/ws/EconomyBountyBoardInterface.gd#L1483) · [对照](../../gd/test/EconDelivery456MasterAcceptanceTest.gd#L253) |
| D60 另存接续档 · 决定前 | 符合原谢幕条件，主动想看看世界在自己之后会怎样 | 点击原「另存接续档」前须看保留的地方变化、仍需结清的事、角色会失去的内容和原档去向。拒绝回原档，不自动退国交地 | 成功后核两个独立槽。接续角色能看到有依据的公共变化，不继承原人的教程私账。写入失败、同名角色和再次接续走 V52 | [另存](../../gd/global/GlobalSave.gd#L75) · [世界副本](../../gd/util/EconomyStage6StateFinanceWarUtils.gd#L1577) |

## 哪些内容现在不能写给玩家

下面是查到的常见误判。接手者若在更新的游戏里找到完整入口，附上“玩家从哪里点、业务实际做了什么、回来如何确认”再调整。不能为凑齐 D 行改玩法。

| 容易写错的地方 | 这版能确认什么 | 在玩家面前怎样处理 |
|---|---|---|
| 从矿洞临时征兵、跨来源归还 | 有[预览](../../gd/util/EconomyMoyanCommandUtils.gd#L341)、[执行](../../gd/util/EconomyMoyanCommandUtils.gd#L391)和[归还](../../gd/util/EconomyMoyanCommandUtils.gd#L455)方法，当前没查到正式交互调用。大地图会再按[实体目标筛选动作](../../gd/util/EconomyMoyanCommandUtils.gd#L567) | D44 只教真实友队之间借还兵。没有可用的矿洞点兵指令就不在目录里占一格 |
| 任命副将就能扩大搜索范围 | [协同计算](../../gd/util/EconomyMoyanCommandUtils.gd#L1000)会读 `deputy_hero_uid`。能找到[巡逻取值](../../gd/game/soldier/MWTeamVillager.gd#L485)，尚未核到任命界面如何写入该身份 | 不把另一位随行英雄、护送分队或带车人叫副将，不向玩家许诺额外范围 |
| 抽调牧马、护卫与巡逻必然冲突 | [地方逻辑](../../gd/util/EconomyLocalEvolutionUtils.gd#L60)中有独立方法，当前没找到从正式动作到这两项结算的完整路径 | 不能靠方法名推断雇人就会令当地停产。仍可说明确实查到的人员占用、实付和原岗位变化 |
| 一点就能腾仓复工 | [原选项](../../gd/util/MarketDialogueMenu.gd#L498)在当地有误工原因时打开亚麻布详情，尚未付款或复工 | D06 先问“看看积布和停工缘由”。按 [07 例乙](07-feature-learning.md) 分清仓位、买家没钱和织户缺货。有可能不适合继续买 |
| 自有村去哪找税务官 | 数据名是村庄厅，当前[地点按钮](../../gd/constant/LocationConstants.gd#L136)显示「铁匠铺」 | D35 用本人可见的按钮名，不指向后台名。不可进就查身份和地点 |
| 能看见全世界的库存 | [全量盘点](../../gd/util/EconomyInventoryUtils.gd#L1)面向制作者和测试 | 不作为全知地图或玩家查询入口。只列正式对话、调查、订单和本人报告有权知道的信息 |

### 另有原故事时怎样取舍

[水晶之河的原剧本](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L15)里还有宴席分烛、徒弟开铺等写法。**先找玩家在这个版本真正能点的动作。** 只有辅助方法或测试能走的情节不能当作正常教学路径。特别是[六支烛的分配](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L829)与[德拉托车送两支](../../gd/util/EconomyCrystalRiverStoryUtils.gd#L787)分别取证，不能要求先选宴席才能送酒馆。已接入的地方一律保留原人物、条件和结算。本次不要求补做未接入的经济玩法。

## 每次更新都要逐项核对

从上次交付版本到本次构建，列出玩家能察觉或应当察觉的变化，连同负责变化的正式入口和实际结算一起复核。给每一项变化写一个去向，**已被某一行覆盖、需要补一个动作、需要新增一行、已经下线、只影响内部实现**。一项改动可以关联多行，写明理由。只动后台但会让玩家的钱、时间、队伍或选择变动，也要列入核对。玩家完全无感的内部维护无需添加界面。

| 交接时回答 | 做到什么程度 |
|---|---|
| 谁会错过它 | 写下老习惯、最可能停下来的原页面、当下什么事实使另一种选择值得看，以及不该出现的反例 |
| 这次改了什么 | 标明构建、旧规则与新规则、稳定动作名、可用条件、受影响的已有存档。按钮改名或搬家保留原动作记录 |
| 谁付出什么 | 给出选择时的代价、占用、预计时点、停用范围、能否撤回，以及一个旧做法更合适的例子 |
| 如何确认有用 | 做一遍成功和一次落空。主动操作看原对象，自动执行看首次生效和最近一次结果，后台变化用可见的来源和日期。没有直接证据就只说可验证的事实 |
| 拆掉旧功能怎么办 | 移除旧入口和失效跳转，保留历史事实、旧奖励与已付费用。未结事项走原业务处置。主动查旧账时解释目前能做什么 |
| 测过没有 | 同步改本表、[功能记录](feature-verification.tsv) 和受影响的 [验收行](05-acceptance.md)。附上时间段、正反例和结果出处。下次变更沿用编号，不复用已撤销动作的编号 |

**举例**　若下一版把某种经营的续签从“补够余额”改为“收足一笔”，既有使用者也需要在下次付款**之前**知道金额变化。在对应合同的可见原位置说明新旧金额和停用路径，保留原历史收据，不给旧玩家重播第一次办委托。这里是假设的规则变化，不代表本版已改收费。
